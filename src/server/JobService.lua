--!nonstrict
--[[
	JobService — Vermelho RP
	Os 3 empregos do MVP: entregador, mecânico, caixa de loja.

	Fluxo (todo decidido no servidor):
		cliente pede emprego -> servidor valida -> servidor inicia a contagem
		-> servidor espera DuracaoSegundos e confere de novo -> paga salário.

	O cliente só desenha a barra. Ele NUNCA informa "terminei": o fim do
	trabalho é um task.wait no servidor. Se o jogador sair do ponto, morrer,
	ficar procurado ou desconectar, o trabalho é cancelado.

	Remote: RequestJob(player, jobId)  /  JobProgress(player, phase, jobId, data)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local JobService = {}

local DataService: any = nil
local SideService: any = nil

-- Jogador -> estado do trabalho em andamento
-- { jobId, startedAt, token, cancelled, reason }
local active: { [number]: any } = {}

local TICK = 0.25 -- frequência de checagem do trabalho (não é regra de jogo, é loop interno)

local function sendProgress(player: Player, phase: string, jobId: string?, payload: any?)
	Remotes.get("JobProgress"):FireClient(player, phase, jobId, payload)
end

--[[
	Confere se o jogador está fisicamente perto do ponto do emprego.
	Usa distância horizontal: ele pode estar em cima de um telhado.
]]
local function isNearPoint(player: Player, pointName: string): boolean
	local character = player.Character
	if not character then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local dist = Util.distance2D(root.Position, GameConfig.getPoint(pointName))
	return dist <= GameConfig.Interaction.DistanciaPonto
end

local function cancel(player: Player, reason: string)
	local state = active[player.UserId]
	if not state then
		return
	end
	state.cancelled = true
	state.reason = reason
	active[player.UserId] = nil
	sendProgress(player, "cancel", state.jobId, reason)
end

-- Pode trabalhar? Devolve ok, motivo
local function canWork(player: Player, jobId: string): (boolean, string?)
	local data = DataService.Get(player)
	if not data then
		return false, "Seu dado ainda está carregando, tente em instantes."
	end

	if not SideService.hasChosen(player) then
		return false, "Escolha um lado primeiro."
	end

	-- Procurado alto: ninguém contrata alguém com a polícia na cola
	local wanted = DataService.GetWanted(player)
	if wanted >= GameConfig.Wanted.EstrelasBloqueiamLoja then
		return false, ("Procurado demais (%d estrelas) para trabalhar."):format(wanted)
	end

	if active[player.UserId] then
		return false, "Você já está trabalhando."
	end

	-- Cooldown: gravado no dado (sobrevive a reconectar/reentrar)
	local jobCfg = GameConfig.Jobs[jobId]
	local cooldownUntil = data.jobCooldowns[jobId]
	if cooldownUntil and os.time() < cooldownUntil then
		local rest = cooldownUntil - os.time()
		return false, ("Espere %s para trabalhar de novo."):format(Util.formatTime(rest))
	end

	if not jobCfg then
		return false, "Emprego inválido."
	end

	return true, nil
end

-- =========================================================
-- Execução do trabalho (roda inteiro no servidor)
-- =========================================================
local function runJob(player: Player, jobId: string)
	local jobCfg = GameConfig.Jobs[jobId]
	local token = {}
	local duration = jobCfg.DuracaoSegundos

	local state = {
		jobId = jobId,
		startedAt = os.clock(),
		token = token,
		cancelled = false,
	}
	active[player.UserId] = state

	sendProgress(player, "start", jobId, duration)

	-- Loop de espera: cada TICK confere se o jogador continua válido no ponto
	local elapsed = 0
	while elapsed < duration do
		task.wait(TICK)
		elapsed += TICK

		-- Válvula de segurança: se o estado foi trocado, este loop morre
		local current = active[player.UserId]
		if current ~= state or state.cancelled then
			return
		end

		if not player.Parent or not player.Character then
			active[player.UserId] = nil
			return
		end

		-- Cancelou por sair do ponto (o servidor mede, não o cliente)
		if not isNearPoint(player, jobCfg.Ponto) then
			cancel(player, "Você saiu do ponto de trabalho.")
			return
		end

		sendProgress(player, "tick", jobId, math.clamp(elapsed / duration, 0, 1))
	end

	-- Revalidação final antes de pagar
	local current = active[player.UserId]
	if current ~= state or state.cancelled then
		return
	end
	if not player.Parent or not player.Character then
		active[player.UserId] = nil
		return
	end
	if not isNearPoint(player, jobCfg.Ponto) then
		cancel(player, "Você saiu do ponto de trabalho.")
		return
	end

	active[player.UserId] = nil

	-- PAGAMENTO: valor vem do GameConfig, nunca do cliente
	DataService.AddMoney(player, jobCfg.Salario)
	DataService.AddRep(player, GameConfig.Rep.PorEmprego)

	local data = DataService.Get(player)
	if data then
		data.jobCooldowns[jobId] = os.time() + jobCfg.CooldownSegundos
		-- Salva agora: sem isso o cooldown só sairia no autosave de 120 s,
		-- e um jogador que trabalha, sai e volta em menos de 2 min perdia o
		-- cooldown e farmava o salário em loop reconectando.
		-- É evento raro (fim de emprego), então o custo de gravar é baixo.
		DataService.Save(player, false)
	end

	sendProgress(player, "done", jobId, jobCfg.Salario)
	DataService.Notify(player, ("Trabalho concluído! +%s"):format(Util.formatMoney(jobCfg.Salario)), "good")

	print(("[JobService] %s concluiu %s (+%d)"):format(player.Name, jobId, jobCfg.Salario))
end

-- =========================================================
-- API pública
-- =========================================================
function JobService.start(dataService, sideService)
	DataService = dataService
	SideService = sideService

	--[[
		RequestJob(player, jobId)
		Validações: tipo string, id conhecido, perto do ponto, sem procurado
		alto, sem cooldown, um trabalho por vez.
	]]
	Remotes.get("RequestJob").OnServerEvent:Connect(function(player: Player, jobId: any)
		-- 1) tipo e valor
		if type(jobId) ~= "string" or not Enums.isValidJob(jobId) then
			warn(("[JobService] jobId inválido de %s: %s"):format(player.Name, tostring(jobId)))
			return
		end

		local jobCfg = GameConfig.Jobs[jobId]
		if not jobCfg then
			return
		end

		-- 2) distância: só trabalha quem está no ponto (validado no servidor)
		if not isNearPoint(player, jobCfg.Ponto) then
			DataService.Notify(player, "Vá até o ponto de trabalho primeiro.", "bad")
			sendProgress(player, "cancel", jobId, "Longe do ponto.")
			return
		end

		-- 3) regras de negócio
		local ok, reason = canWork(player, jobId)
		if not ok then
			DataService.Notify(player, reason or "Não é possível trabalhar agora.", "bad")
			sendProgress(player, "cancel", jobId, reason)
			return
		end

		-- 4) inicia (task.spawn porque runJob espera 60s)
		task.spawn(runJob, player, jobId)
	end)

	-- Cancela o trabalho se o jogador morrer
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			local state = active[player.UserId]
			if state then
				cancel(player, "Você morreu.")
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		active[player.UserId] = nil
	end)

	print("[JobService] pronto")
end

-- Para outros serviços (PoliceService bloqueia trabalho de quem é preso)
function JobService.cancelJob(player: Player, reason: string)
	cancel(player, reason)
end

function JobService.isWorking(player: Player): boolean
	return active[player.UserId] ~= nil
end

return JobService
