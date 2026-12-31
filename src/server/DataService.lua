--!nonstrict
--[[
	DataService — Vermelho RP
	Dono único do dado do jogador (dinheiro, reputação, procurado, lado, garagem).

	Regras:
	* Sessão em memória: depois de carregado, o jogo lê/escreve da tabela em
	  memória. O DataStore só é tocado em carregar/salvar.
	* pcall + retry com backoff em toda chamada de DataStore.
	* Se o DataStore falhar no load, o jogador entra com o dado padrão e o
	  servidor avisa no log. Jogador NUNCA é barrado por falha de storage.
	* Save é serializado por jogador (nunca dois saves simultâneos do mesmo
	  jogador) e tem throttle para não estourar o limite do DataStore.

	Este módulo é o ÚNICO que escreve em `data.money` / `data.rep` / etc. Os
	outros serviços chamam os métodos daqui.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local DataService = {}

local store: DataStore? = nil
local sessions: { [number]: any } = {}
local saving: { [number]: boolean } = {}
local lastSaveAt: { [number]: number } = {}

-- =========================================================
-- Criação segura do DataStore
-- =========================================================
local function getStore(): DataStore?
	if store then
		return store
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.Data.StoreName)
	end)
	if not ok then
		warn("[DataService] DataStore indisponível: " .. tostring(result))
		return nil
	end
	store = result
	return store
end

-- =========================================================
-- Dado padrão
-- =========================================================
local function defaultData(): any
	return {
		version = GameConfig.Data.SchemaVersion,
		money = GameConfig.Money.StartCash,
		rep = GameConfig.Rep.Start,
		wanted = 0,
		side = nil, -- escolhido a cada sessão (persistir lado é opção de produção)
		dirty = GameConfig.Money.StartDirty, -- dinheiro sujo ainda não entregue
		garage = {}, -- lista de VehicleId comprados
		activeVehicle = nil, -- VehicleId que estava puxado ao sair
		jobCooldowns = {}, -- JobId -> os.time() do fim do cooldown
	}
end

-- Garante que o que veio do DataStore tem todos os campos e tipos certos.
-- Dado corrompido NUNCA derruba o jogador: o campo volta ao padrão.
local function sanitize(saved: any): any
	local data = defaultData()
	if typeof(saved) ~= "table" then
		return data
	end

	if type(saved.money) == "number" then
		data.money = Util.clamp(saved.money, 0, GameConfig.Money.MaxCash)
	end
	if type(saved.rep) == "number" then
		data.rep = Util.clamp(saved.rep, 0, GameConfig.Rep.Max)
	end
	if type(saved.dirty) == "number" then
		data.dirty = math.max(0, saved.dirty)
	end
	if type(saved.garage) == "table" then
		for _, id in ipairs(saved.garage) do
			if type(id) == "string" then
				table.insert(data.garage, id)
			end
		end
	end
	if type(saved.activeVehicle) == "string" then
		data.activeVehicle = saved.activeVehicle
	end
	if type(saved.jobCooldowns) == "table" then
		for id, stamp in pairs(saved.jobCooldowns) do
			if type(id) == "string" and type(stamp) == "number" then
				data.jobCooldowns[id] = stamp
			end
		end
	end

	return data
end

-- =========================================================
-- Retry com backoff
-- =========================================================
local function withRetry(label: string, fn: () -> any): (boolean, any)
	local attempts = GameConfig.Data.MaxRetries
	local lastErr = nil

	for attempt = 1, attempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		if attempt < attempts then
			local backoff = GameConfig.Data.RetryBaseSeconds * (2 ^ (attempt - 1))
			warn(("[DataService] %s falhou (tentativa %d/%d): %s — retry em %ds")
				:format(label, attempt, attempts, tostring(result), backoff))
			task.wait(backoff)
		end
	end

	return false, lastErr
end

-- =========================================================
-- Carregar / salvar
-- =========================================================
--[[
	Carrega o dado do jogador para a memória. Sempre devolve uma sessão válida;
	se o storage falhar, devolve o dado padrão e marca `defaulted = true`.
]]
function DataService.Load(player: Player): any
	local userId = player.UserId
	local existing = sessions[userId]
	if existing then
		return existing
	end

	local ds = getStore()
	local data = nil
	local defaulted = false

	if ds then
		local ok, result = withRetry(("Load(%d)"):format(userId), function()
			return ds:GetAsync(GameConfig.getDataKey(userId))
		end)
		if ok then
			data = sanitize(result)
		else
			defaulted = true
			warn(("[DataService] Load falhou para %s (%d) — entrando com dado padrão. %s")
				:format(player.Name, userId, tostring(result)))
		end
	else
		defaulted = true
		warn(("[DataService] Sem DataStore — %s joga com dado padrão nesta sessão."):format(player.Name))
	end

	if not data then
		data = defaultData()
		defaulted = true
	end

	local session = {
		data = data,
		player = player,
		loadedAt = os.time(),
		defaulted = defaulted, -- sessão sem persistência real (só log/aviso)
	}
	sessions[userId] = session

	return session
end

--[[
	Salva um jogador. `force` ignora o throttle (usar no PlayerRemoving/BindToClose).
	Retorna true se gravou de verdade.
]]
function DataService.Save(player: Player, force: boolean?): boolean
	local session = sessions[player.UserId]
	if not session then
		return false
	end

	-- Sessão que entrou com dado padrão por falha de storage NUNCA salva,
	-- nem com force. Gravar o padrão apagaria o progresso real que ainda
	-- está no DataStore. A sessão simplesmente perde o que jogou agora.
	if session.defaulted then
		warn(("[DataService] %s está com dado padrão; save ignorado (proteção de progresso)."):format(player.Name))
		return false
	end

	-- Serializa: nunca dois saves do mesmo jogador ao mesmo tempo
	if saving[player.UserId] then
		return false
	end

	-- Throttle: saves do mesmo jogador respeitam um intervalo mínimo
	local now = os.clock()
	if not force then
		local last = lastSaveAt[player.UserId] or 0
		if (now - last) < GameConfig.Data.SaveThrottleSeconds then
			return false
		end
	end

	local ds = getStore()
	if not ds then
		return false
	end

	saving[player.UserId] = true
	local ok = withRetry(("Save(%d)"):format(player.UserId), function()
		if GameConfig.Data.UseUpdateAsync then
			-- UpdateAsync: lê o valor atual antes de gravar. Se o que está no
			-- DataStore for mais NOVO que a nossa sessão (outro servidor salvou
			-- depois de nós carregarmos), não sobrescreve — devolve o nosso e
			-- loga, para não apagar progresso de outra sessão.
			ds:UpdateAsync(GameConfig.getDataKey(player.UserId), function(old: any)
				local oldStamp = type(old) == "table" and tonumber(old.savedAt) or nil
				local myStamp = session.loadedAt
				if oldStamp and myStamp and oldStamp > myStamp then
					warn(("[DataService] Save de %s recusado: DataStore é mais novo (outra sessão).")
						:format(player.Name))
					return nil -- nil = não altera
				end
				session.data.savedAt = os.time()
				return session.data
			end)
		else
			session.data.savedAt = os.time()
			ds:SetAsync(GameConfig.getDataKey(player.UserId), session.data)
		end
		return true
	end)
	saving[player.UserId] = nil
	lastSaveAt[player.UserId] = os.clock()

	if not ok then
		warn(("[DataService] Save falhou para %s (%d)."):format(player.Name, player.UserId))
	end

	return ok == true
end

-- Remove a sessão da memória (chamar DEPOIS do save final)
function DataService.Release(player: Player)
	local userId = player.UserId
	sessions[userId] = nil
	saving[userId] = nil
	lastSaveAt[userId] = nil
end

-- =========================================================
-- Leitura
-- =========================================================
--[[
	Devolve a tabela de dado do jogador (referência viva — não copie).
	Devolve nil se ainda não carregou.
]]
function DataService.Get(player: Player): any?
	local session = sessions[player.UserId]
	return session and session.data or nil
end

function DataService.IsLoaded(player: Player): boolean
	return sessions[player.UserId] ~= nil
end

--[[
	Espera o dado do jogador carregar (o Load do DataStore cede a thread, então
	um remote pode chegar antes do Load terminar). Todo handler de remote deve
	chamar isto antes de ler o dado — devolve nil se estourar o timeout.
]]
function DataService.WaitFor(player: Player, timeout: number?): any?
	local deadline = os.clock() + (timeout or GameConfig.Timeouts.DataLoadSegundos)
	while os.clock() < deadline do
		local session = sessions[player.UserId]
		if session then
			return session.data
		end
		if not player.Parent then
			return nil
		end
		task.wait(0.1)
	end
	warn(("[DataService] Timeout esperando o dado de %s."):format(player.Name))
	return nil
end

-- =========================================================
-- Sincronização cliente <- servidor
-- =========================================================
--[[
	Manda o estado inteiro para o cliente. O cliente NUNCA calcula nada: só
	desenha o que chega aqui.
]]
function DataService.Sync(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end

	Remotes.get("MoneyChanged"):FireClient(player, {
		money = data.money,
		dirty = data.dirty,
		rep = data.rep,
		garage = data.garage,
		activeVehicle = data.activeVehicle,
	})

	Remotes.get("WantedChanged"):FireClient(player, data.wanted)
end

-- =========================================================
-- Mutadores (única porta de escrita)
-- =========================================================
--[[
	Soma dinheiro. `amount` negativo NÃO é aceito aqui (use SpendMoney).
	Devolve o novo saldo, ou nil se não carregou.
]]
function DataService.AddMoney(player: Player, amount: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return data.money
	end

	data.money = Util.clamp(data.money + amount, 0, GameConfig.Money.MaxCash)
	DataService.Sync(player)
	return data.money
end

--[[
	Tenta gastar. Valida saldo NO SERVIDOR (o cliente pode pedir qualquer coisa,
	aqui é onde a compra é aceita ou negada).
	Devolve true se gastou, false se não tinha dinheiro.
]]
function DataService.SpendMoney(player: Player, amount: number): boolean
	local data = DataService.Get(player)
	if not data then
		return false
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return false
	end
	if data.money < amount then
		return false
	end

	data.money -= amount
	DataService.Sync(player)
	return true
end

-- Dinheiro sujo: acumula e só vira dinheiro limpo no galpão (RobService)
function DataService.AddDirty(player: Player, amount: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return data.dirty
	end
	data.dirty = math.clamp(data.dirty + amount, 0, GameConfig.Money.MaxCash)
	DataService.Sync(player)
	return data.dirty
end

--[[
	Converte dinheiro sujo em limpo. `amount` nil = tudo.
	Devolve quanto foi convertido.
]]
function DataService.DeliverDirty(player: Player, amount: number?): number
	local data = DataService.Get(player)
	if not data then
		return 0
	end

	local value = amount and math.floor(amount) or data.dirty
	value = math.clamp(value, 0, data.dirty)
	if value <= 0 then
		return 0
	end

	data.dirty -= value
	data.money = Util.clamp(data.money + value, 0, GameConfig.Money.MaxCash)
	DataService.Sync(player)
	return value
end

function DataService.AddRep(player: Player, amount: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount == 0 then
		return data.rep
	end
	data.rep = Util.clamp(data.rep + amount, 0, GameConfig.Rep.Max)
	DataService.Sync(player)
	return data.rep
end

--[[
	Define as estrelas de procurado (0..MaxEstrelas). O clamp é aqui porque
	WantedService e PoliceService também chamam este método.
]]
function DataService.SetWanted(player: Player, stars: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	stars = Util.clamp(math.floor(tonumber(stars) or 0), 0, GameConfig.Wanted.MaxEstrelas)

	if data.wanted ~= stars then
		data.wanted = stars
		-- Espelha no Player para o cliente dos OUTROS jogadores conseguirem
		-- ver quem está procurado (PoliceClient). Atributo é público, então
		-- só carrega a estrela — nada de dinheiro ou outro dado sensível.
		player:SetAttribute("Procurado", stars)
		Remotes.get("WantedChanged"):FireClient(player, stars)
	end

	return data.wanted
end

function DataService.GetWanted(player: Player): number
	local data = DataService.Get(player)
	return data and data.wanted or 0
end

-- =========================================================
-- Notificação genérica
-- =========================================================
--[[
	Avisa o cliente. `kind` = "info" | "good" | "bad". Usado por todos os serviços.
]]
function DataService.Notify(player: Player, text: string, kind: string?)
	if not player.Parent then
		return
	end
	Remotes.get("Notify"):FireClient(player, text, kind or "info")
end

-- =========================================================
-- Autosave
-- =========================================================
local autosaveThread: thread? = nil

function DataService.StartAutosave()
	if autosaveThread then
		return
	end

	autosaveThread = task.spawn(function()
		while true do
			task.wait(GameConfig.Data.AutosaveSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				if DataService.IsLoaded(player) then
					DataService.Save(player, false)
				end
			end
		end
	end)
end

-- =========================================================
-- BindToClose — salva todo mundo quando o servidor fecha
-- =========================================================
function DataService.BindClose()
	game:BindToClose(function()
		-- Em Studio o shutdown é imediato; salvamos mesmo assim.
		local pending = 0
		for _, player in ipairs(Players:GetPlayers()) do
			if DataService.IsLoaded(player) then
				pending += 1
				task.spawn(function()
					DataService.Save(player, true)
					pending -= 1
				end)
			end
		end

		-- Espera no máximo 25s (o Roblox mata o servidor em 30s)
		local waited = 0
		while pending > 0 and waited < GameConfig.Timeouts.BindToCloseSegundos do
			task.wait(0.2)
			waited += 0.2
		end

		if not RunService:IsStudio() then
			print(("[DataService] BindToClose: %d jogadores salvos."):format(waited >= GameConfig.Timeouts.BindToCloseSegundos and 0 or pending))
		end
	end)
end

return DataService
