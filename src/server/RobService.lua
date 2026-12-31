--!nonstrict
--[[
	RobService — Vermelho RP
	Assalto nos 3 pontos do mapa + entrega do dinheiro sujo no galpão.

	Fluxo:
		RequestRob(player, robPointId)
			-> valida lado Faccao, distância do ponto, cooldown do ponto
			-> espera DuracaoSegundos (servidor) conferindo distância
			-> credita DINHEIRO SUJO e sobe o procurado
		DeliverRob(player)
			-> valida distância do galpão
			-> converte todo o dinheiro sujo em dinheiro limpo + reputação

	O dinheiro sujo não pode ser gasto: só vira dinheiro no galpão. Se o
	jogador for preso antes de entregar, ele perde o dinheiro sujo
	(ver PoliceService).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local RobService = {}

local DataService: any = nil
local SideService: any = nil
local WantedService: any = nil

-- Pontos em andamento: robPointId -> true (evita dois jogadores no mesmo ponto)
local busy: { [string]: boolean } = {}
-- Cooldown global por ponto: robPointId -> os.clock() até quando
local cooldownUntil: { [string]: number } = {}

local TICK = 0.25

local function isNearPoint(player: Player, pointName: string, distance: number): boolean
	local character = player.Character
	if not character then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return Util.distance2D(root.Position, GameConfig.getPoint(pointName)) <= distance
end

local function remainingCooldown(robId: string): number
	local untilClock = cooldownUntil[robId]
	if not untilClock then
		return 0
	end
	local rest = untilClock - os.clock()
	return rest > 0 and rest or 0
end

-- =========================================================
-- Execução do assalto
-- =========================================================
local function runRob(player: Player, robId: string)
	local cfg = GameConfig.Rob.Pontos[robId]
	local duration = GameConfig.Rob.DuracaoSegundos

	busy[robId] = true
	local elapsed = 0

	while elapsed < duration do
		task.wait(TICK)
		elapsed += TICK

		-- Saiu do ponto? cancela (medido no servidor)
		if not player.Parent or not player.Character then
			busy[robId] = nil
			return
		end
		if not isNearPoint(player, cfg.Ponto, GameConfig.Interaction.DistanciaPonto) then
			busy[robId] = nil
			DataService.Notify(player, "Você saiu do ponto e o assalto falhou.", "bad")
			return
		end
	end

	busy[robId] = nil
	cooldownUntil[robId] = os.clock() + GameConfig.Rob.CooldownSegundos

	-- CRÉDITO no servidor: valor fixo do config
	DataService.AddDirty(player, cfg.DinheiroSujo)
	DataService.AddRep(player, GameConfig.Rep.PorAssaltoFeito)

	-- CONSEQUÊNCIA: sobe o procurado
	WantedService.addStars(player, cfg.Estrelas, ("Assalto em %s"):format(cfg.Nome))

	DataService.Notify(player,
		("%s roubado! +%s sujos. Leve ao galpão."):format(cfg.Nome, Util.formatMoney(cfg.DinheiroSujo)),
		"good")

	print(("[RobService] %s roubou %s"):format(player.Name, robId))
end

-- =========================================================
-- API pública
-- =========================================================
function RobService.start(dataService, sideService, wantedService)
	DataService = dataService
	SideService = sideService
	WantedService = wantedService

	--[[
		RequestRob(player, robId)
		Validação no servidor:
		1) tipo string + id de ponto válido
		2) lado == Faccao (permissão)
		3) ninguém já assaltando esse ponto
		4) cooldown do ponto
		5) distância do ponto
	]]
	Remotes.get("RequestRob").OnServerEvent:Connect(function(player: Player, robId: any)
		if type(robId) ~= "string" or not Enums.isValidRobPoint(robId) then
			warn(("[RobService] robId inválido de %s: %s"):format(player.Name, tostring(robId)))
			return
		end

		local cfg = GameConfig.Rob.Pontos[robId]
		if not cfg then
			return
		end

		-- PERMISSÃO: só facção rouba
		if SideService.getSide(player) ~= Enums.Side.Faccao then
			DataService.Notify(player, "Só a facção faz assalto.", "bad")
			return
		end

		if busy[robId] then
			DataService.Notify(player, "Alguém já está nesse ponto.", "bad")
			return
		end

		local rest = remainingCooldown(robId)
		if rest > 0 then
			DataService.Notify(player, ("Esse ponto está em cooldown: %s."):format(Util.formatTime(rest)), "bad")
			return
		end

		-- DISTÂNCIA: validada no servidor, o cliente não informa posição
		if not isNearPoint(player, cfg.Ponto, GameConfig.Interaction.DistanciaPonto) then
			DataService.Notify(player, "Chegue mais perto do ponto.", "bad")
			return
		end

		task.spawn(runRob, player, robId)
	end)

	--[[
		DeliverRob(player)
		Sem argumentos: o valor vem do dado do servidor, nunca do cliente.
		Valida distância do galpão e converte todo o dinheiro sujo.
	]]
	Remotes.get("DeliverRob").OnServerEvent:Connect(function(player: Player)
		local data = DataService.Get(player)
		if not data then
			return
		end

		if data.dirty <= 0 then
			DataService.Notify(player, "Você não tem dinheiro sujo para entregar.", "bad")
			return
		end

		-- LADO: só a facção lava o próprio dinheiro. Sem esta checagem, um
		-- jogador que roubou como facção e depois virou civil (ou ainda tem
		-- dinheiro sujo de outra sessão) entrega normalmente — e o galpão
		-- fica no mesmo ponto do spawn da facção, então qualquer civil que
		-- passasse por lá lavava o dinheiro.
		if SideService.getSide(player) ~= Enums.Side.Faccao then
			DataService.Notify(player, "Só a facção lava dinheiro no galpão.", "bad")
			return
		end

		-- DISTÂNCIA: precisa estar no galpão
		if not isNearPoint(player, GameConfig.Rob.PontoEntrega, GameConfig.Interaction.DistanciaEntrega) then
			DataService.Notify(player, "Leve o dinheiro ao galpão da facção.", "bad")
			return
		end

		local delivered = DataService.DeliverDirty(player, nil)
		if delivered <= 0 then
			return
		end

		DataService.AddRep(player, GameConfig.Rep.PorAssaltoEntregue)
		DataService.Notify(player, ("Dinheiro lavado: +%s"):format(Util.formatMoney(delivered)), "good")
		print(("[RobService] %s entregou %d"):format(player.Name, delivered))
	end)

	Players.PlayerRemoving:Connect(function(_player)
		-- O assalto é um loop no servidor que checa player.Parent a cada
		-- TICK e libera busy[robId] sozinho. Nada a fazer aqui: varrer
		-- busy em PlayerRemoving não sabia DE QUEM era o ponto e podia
		-- liberar o ponto de outro jogador.
	end)

	print("[RobService] pronto")
end

-- Usado por PoliceService ao prender: o dinheiro sujo é apreendido
function RobService.seizeDirty(player: Player): number
	local data = DataService.Get(player)
	if not data then
		return 0
	end
	local value = data.dirty
	data.dirty = 0
	DataService.Sync(player)
	return value
end

function RobService.getCooldown(robId: string): number
	return remainingCooldown(robId)
end

return RobService
