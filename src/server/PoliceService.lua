--!nonstrict
--[[
	PoliceService — Vermelho RP
	Prisão: o policial algema um jogador procurado, leva à delegacia,
	recebe bônus proporcional e o preso fica na cadeia por um tempo.

	Fluxo:
		ArrestPlayer(alvo)  (o cliente manda o alvo; o servidor decide se vale)
			-> valida: quem chama é Polícia? (lado)
			-> valida: alvo existe, é outro jogador, tem estrela >= 1
			-> valida: distância <= DistanciaAlgema (medida no servidor)
			-> teleporta o alvo para a cadeia, congela, aplica cadeia
			-> bônus = estrelas * BonusPorEstrela, pago ao policial
			-> zera procurado do preso e apreende o dinheiro sujo dele
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local PoliceService = {}

local DataService: any = nil
local SideService: any = nil
local WantedService: any = nil
local RobService: any = nil

-- jogadores presos agora: userId -> true
local jailed: { [number]: boolean } = {}

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

--[[
	Põe o preso na cadeia. Todo o controle é do servidor:
	WalkSpeed 0, teleporte, e a libertação é um task.delay no servidor.
]]
local function jail(player: Player, seconds: number)
	local root = getRoot(player)
	if not root then
		return
	end

	jailed[player.UserId] = true
	WantedService.setFrozen(player, true)

	local cellPos = GameConfig.getPoint(GameConfig.Police.PontoCadeia)
	root.CFrame = CFrame.new(cellPos + Vector3.new(0, GameConfig.VehicleModel.SpawnOffsetY, 0))

	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = GameConfig.Police.VelocidadePreso
		humanoid.JumpPower = 0
	end

	DataService.Notify(player, ("Você foi preso! %s de cadeia."):format(Util.formatTime(seconds)), "bad")

	-- Libertação decidida no servidor
	task.delay(seconds, function()
		if not player.Parent then
			jailed[player.UserId] = nil
			return
		end

		jailed[player.UserId] = nil
		WantedService.setFrozen(player, false)

		-- Volta ao spawn do lado
		local side = SideService.getSide(player)
		local spawnPoint = side and Enums.SideSpawnPoint[side] or "Spawn"
		local pos = GameConfig.getPoint(spawnPoint)

		local newRoot = getRoot(player)
		if not newRoot then
			-- personagem morreu na cadeia: o respawn cuida disso
			return
		end

		newRoot.CFrame = CFrame.new(pos + Vector3.new(0, GameConfig.VehicleModel.SpawnOffsetY, 0))

		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = GameConfig.Player.WalkSpeed
			hum.JumpPower = GameConfig.Player.JumpPower
		end

		DataService.Notify(player, "Você saiu da cadeia.", "good")
	end)
end

--[[
	Trata a prisão. Devolve ok, motivo.
]]
local function tryArrest(arresting: Player, target: Player): (boolean, string?)
	-- PERMISSÃO: só quem escolheu Polícia
	if SideService.getSide(arresting) ~= Enums.Side.Policia then
		return false, "Só policiais podem prender."
	end

	if arresting == target then
		return false, "Você não pode se prender."
	end

	if jailed[target.UserId] then
		return false, "Esse jogador já está preso."
	end

	-- ALVO válido: tem estrela suficiente
	local stars = WantedService.getStars(target)
	if stars < GameConfig.Wanted.EstrelasParaPrisao then
		return false, "Esse jogador não é procurado."
	end

	-- DISTÂNCIA: medida no servidor entre as duas HumanoidRootPart
	local rootA = getRoot(arresting)
	local rootT = getRoot(target)
	if not rootA or not rootT then
		return false, "Alvo inválido."
	end
	local dist = (rootA.Position - rootT.Position).Magnitude
	if dist > GameConfig.Police.DistanciaAlgema then
		return false, "Chegue mais perto do suspeito."
	end

	-- BÔNUS: calculado a partir das estrelas REAIS do alvo (não do cliente)
	local bonus = stars * GameConfig.Police.BonusPorEstrela

	-- Apreende o dinheiro sujo que o preso carregava
	local seized = 0
	if RobService then
		seized = RobService.seizeDirty(target)
	end

	-- Zera o procurado
	WantedService.clear(target)
	jail(target, GameConfig.Police.CadeiaSegundos)

	DataService.AddMoney(arresting, bonus)
	DataService.AddRep(arresting, GameConfig.Rep.PorPrisao)
	DataService.Notify(arresting,
		("Prisão feita! +%s (%d★)%s"):format(
			Util.formatMoney(bonus),
			stars,
			seized > 0 and (", apreendido " .. Util.formatMoney(seized)) or ""
		), "good")

	print(("[PoliceService] %s prendeu %s (%d★, bonus %d)")
		:format(arresting.Name, target.Name, stars, bonus))

	return true, nil
end

-- =========================================================
-- API pública
-- =========================================================
function PoliceService.start(dataService, sideService, wantedService, robService)
	DataService = dataService
	SideService = sideService
	WantedService = wantedService
	RobService = robService

	--[[
		ArrestPlayer(alvo)
		O cliente manda um Player (referência da instância). O servidor
		confere que é realmente um Player do jogo — nunca confia no tipo
		enviado, valida com typeof.
	]]
	Remotes.get("ArrestPlayer").OnServerEvent:Connect(function(arresting: Player, target: any)
		-- 1) tipo do argumento
		if typeof(target) ~= "Instance" or not target:IsA("Player") then
			warn(("[PoliceService] alvo inválido de %s: %s"):format(arresting.Name, tostring(target)))
			return
		end

		-- 2) alvo precisa estar no jogo agora
		if not target.Parent then
			return
		end

		local ok, reason = tryArrest(arresting, target)
		if not ok then
			DataService.Notify(arresting, reason or "Não foi possível prender.", "bad")
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		jailed[player.UserId] = nil
	end)

	print("[PoliceService] pronto")
end

function PoliceService.isJailed(player: Player): boolean
	return jailed[player.UserId] == true
end

return PoliceService
