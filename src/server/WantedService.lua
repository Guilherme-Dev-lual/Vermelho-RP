--!nonstrict
--[[
	WantedService — Vermelho RP
	Sistema de procurado (1 a 5 estrelas).

	Regras:
	* Sober estrelas: crime (assalto) chama addStars. O valor de cada crime
	  vem do GameConfig, nunca do cliente.
	* Cair estrelas: um "relógio" no servidor desconta 1 estrela a cada
	  GameConfig.Wanted.SegundosPorEstrela[estrelaAtual] segundos — mas só se
	  nenhum policial estiver perto (DistanciaVistoPolicia). É a "perseguição".
	* A consequência leve (não usar loja/trabalhar com 4+) é aplicada pelos
	  outros serviços consultando GetWanted, não aqui.
	* Dispara WantedChanged para o cliente sempre que muda.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local WantedService = {}

local DataService: any = nil

-- userId -> os.clock() da última mudança de estrela
local lastChange: { [number]: number } = {}
-- userId -> true enquanto preso (o relógio pausa)
local frozen: { [number]: boolean } = {}

local function policeNear(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Team and other.Team.Name == Enums.SideTeamName[Enums.Side.Policia] then
			local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot and otherRoot:IsA("BasePart") then
				if (otherRoot.Position - root.Position).Magnitude <= GameConfig.Wanted.DistanciaVistoPolicia then
					return true
				end
			end
		end
	end

	-- Carro de polícia perto também conta (o motorista já está no laço acima,
	-- mas o carro parado não — simplificação: só conta jogador policial)
	return false
end

-- =========================================================
-- Relógio de queda
-- =========================================================
local function tickWanted()
	for _, player in ipairs(Players:GetPlayers()) do
		local data = DataService.Get(player)
		if not data or data.wanted <= 0 or frozen[player.UserId] then
			continue
		end

		-- Visto pela polícia? não esfria
		if policeNear(player) then
			lastChange[player.UserId] = os.clock()
			continue
		end

		local stars = data.wanted
		local needed = GameConfig.Wanted.SegundosPorEstrela[math.min(stars, GameConfig.Wanted.MaxEstrelas)]
			or GameConfig.Wanted.SegundosPorEstrela[1]

		local now = os.clock()
		local last = lastChange[player.UserId] or now
		if (now - last) >= needed then
			DataService.SetWanted(player, stars - 1)
			lastChange[player.UserId] = now
			if stars - 1 > 0 then
				DataService.Notify(player, ("Sua procurado caiu para %d estrela(s)."):format(stars - 1), "info")
			else
				DataService.Notify(player, "Você não é mais procurado.", "good")
			end
			print(("[WantedService] %s caiu para %d estrela(s)"):format(player.Name, stars - 1))
		end
	end
end

-- =========================================================
-- API pública
-- =========================================================
function WantedService.start(dataService)
	DataService = dataService

	task.spawn(function()
		while true do
			task.wait(GameConfig.Wanted.TickSegundos)
			tickWanted()
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastChange[player.UserId] = nil
		frozen[player.UserId] = nil
	end)

	print("[WantedService] pronto")
end

--[[
	Sobe o procurado. `stars` e `reason` são decididos pelo SERVIDOR (o cliente
	nunca informa estrela). Clamp no MaxEstrelas dentro do DataService.
]]
function WantedService.addStars(player: Player, stars: number, reason: string?)
	local data = DataService.Get(player)
	if not data then
		return
	end
	if type(stars) ~= "number" or stars <= 0 then
		return
	end

	local novo = math.min(data.wanted + math.floor(stars), GameConfig.Wanted.MaxEstrelas)
	lastChange[player.UserId] = os.clock()
	DataService.SetWanted(player, novo)

	local msg = ("Procura subiu: %d estrela(s)"):format(novo)
	if reason then
		msg = ("%s (%d★)"):format(reason, novo)
	end
	DataService.Notify(player, msg, "bad")
end

-- Zera o procurado (prisão, escolha de lado, morte limpa)
function WantedService.clear(player: Player)
	lastChange[player.UserId] = os.clock()
	DataService.SetWanted(player, 0)
end

-- Congela o relógio (enquanto preso); despausa ao sair
function WantedService.setFrozen(player: Player, value: boolean)
	frozen[player.UserId] = value or nil
	lastChange[player.UserId] = os.clock()
end

function WantedService.getStars(player: Player): number
	return DataService.GetWanted(player)
end

function WantedService.isBlocked(player: Player): boolean
	return DataService.GetWanted(player) >= GameConfig.Wanted.EstrelasBloqueiamLoja
end

return WantedService
