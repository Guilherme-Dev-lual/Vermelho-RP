--!nonstrict
--[[
	init.server.lua — Vermelho RP
	Bootstrap do servidor. Ordem importa:

	1. Remotes.init()      cria ReplicatedStorage/Remotes antes de qualquer uso
	2. DataService.Load    carrega o jogador (com pcall/retry/fallback)
	3. Sincroniza o estado para o cliente
	4. Serviços de jogo    side -> job -> vehicle -> wanted -> rob -> police

	Tudo que é estado do jogador vive no servidor. O cliente só recebe e desenha.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local START = os.clock()

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))

-- Os módulos ficam AO LADO deste script, dentro da pasta "Server".
-- Antes o arquivo se chamava init.server.lua: aí o Rojo transformava a PASTA
-- inteira neste Script e os módulos viravam filhos dele. Renomeado para
-- Bootstrap.server.lua, então `script.Parent` é a pasta "Server" (correto)
-- e `script` continua válido como reserva, caso alguém instale o arquivo
-- solto no ServerScriptService.
local serverFolder = script:FindFirstChild("DataService") and script or script.Parent
local DataService = require(serverFolder:WaitForChild("DataService"))
local SideService = require(serverFolder:WaitForChild("SideService"))
local JobService = require(serverFolder:WaitForChild("JobService"))
local VehicleService = require(serverFolder:WaitForChild("VehicleService"))
local WantedService = require(serverFolder:WaitForChild("WantedService"))
local RobService = require(serverFolder:WaitForChild("RobService"))
local PoliceService = require(serverFolder:WaitForChild("PoliceService"))

-- =========================================================
-- 1. Remotes (antes de qualquer OnServerEvent)
-- =========================================================
Remotes.init()
print(("[Bootstrap] Remotes criados: %s"):format(Remotes.listNames()))

-- =========================================================
-- 2. Serviços (dependências em ordem)
-- =========================================================
WantedService.start(DataService)
JobService.start(DataService, SideService)
VehicleService.start(DataService)
RobService.start(DataService, SideService, WantedService)
PoliceService.start(DataService, SideService, WantedService, RobService)
SideService.start(DataService) -- por último: depende de tudo acima estar pronto

DataService.StartAutosave()
DataService.BindClose()

-- =========================================================
-- 3. Estado do jogador
-- =========================================================
--[[
	RequestState: o cliente pergunta uma vez ao entrar e recebe tudo.
	RemoteFunction: devolve a tabela para o cliente.
]]
Remotes.get("RequestState").OnServerInvoke = function(player: Player)
	-- O remote pode chegar antes do Load terminar: espera o dado existir
	local data = DataService.WaitFor(player, GameConfig.Timeouts.DataLoadSegundos)
	if not data then
		return nil
	end

	return {
		money = data.money,
		dirty = data.dirty,
		rep = data.rep,
		wanted = data.wanted,
		garage = data.garage,
		activeVehicle = data.activeVehicle,
		side = SideService.getSide(player),
		jobs = GameConfig.Jobs,
		vehicles = GameConfig.Vehicles,
		robPoints = GameConfig.Rob.Pontos,
	}
end

local function setupPlayer(player: Player)
	--[[
		Carrega o dado. Se falhar, DataService devolve o padrão — o jogador
		entra de qualquer jeito.
	]]
	local session = DataService.Load(player)

	-- Sincroniza o estado para o cliente (2 remotes: dinheiro e procurado)
	DataService.Sync(player)

	-- Avisa se a sessão entrou sem persistência (bom para o teste do agente 5)
	if session.defaulted then
		task.delay(2, function()
			if player.Parent then
				DataService.Notify(player, "Aviso: progresso não será salvo nesta sessão (storage offline).", "bad")
			end
		end)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	-- Reaplica lado no respawn (Team/cor)
	SideService.onCharacterAdded(player, character)

	local humanoid = character:FindFirstChildOfClass("Humanoid")

	-- Preso que morreu/respawn durante a cadeia: o respawn criava um
	-- personagem novo com WalkSpeed normal, e o preso andava livre pela
	-- cadeia até o task.delay tirá-lo de lá. Reaplicamos a pena.
	if PoliceService.isJailed(player) then
		if humanoid then
			humanoid.WalkSpeed = GameConfig.Police.VelocidadePreso
			humanoid.JumpPower = 0
		end

		-- Leva de volta ao ponto da cadeia, no próximo frame (o personagem
		-- ainda está sendo montado neste instante)
		task.defer(function()
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and character.Parent then
				root.CFrame = GameConfig.getPoint(GameConfig.Police.PontoCadeia) + Vector3.new(0, 4, 0)
			end
		end)
	elseif humanoid then
		-- Garante WalkSpeed/JumpPower base ao nascer
		humanoid.WalkSpeed = GameConfig.Player.WalkSpeed
		humanoid.JumpPower = GameConfig.Player.JumpPower
	end

	-- Sempre resincroniza ao nascer (o cliente pode ter reiniciado a UI)
	task.delay(1, function()
		if player.Parent then
			DataService.Sync(player)
		end
	end)
end

local function onPlayerAdded(player: Player)
	print(("[Bootstrap] Entrou: %s (%d)"):format(player.Name, player.UserId))
	setupPlayer(player)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)

-- Jogadores que já estavam no servidor (ex.: rodar no meio da sessão)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

-- =========================================================
-- 4. Saída
-- =========================================================
Players.PlayerRemoving:Connect(function(player)
	print(("[Bootstrap] Saindo: %s (%d)"):format(player.Name, player.UserId))

	-- Desspawn do carro do jogador (libera a física)
	VehicleService.despawn(player)

	-- Salva ANTES de liberar a sessão (dado vivo = dado correto).
	-- force=true porque o jogador está indo embora: throttle não vale aqui.
	DataService.Save(player, true)
	DataService.Release(player)
end)


-- =========================================================
-- 5. Log de inicialização
-- =========================================================
print("========================================")
print(("[Vermelho RP] Servidor inicializado em %.2fs"):format(os.clock() - START))
print(("[Vermelho RP] Empregos: %d | Veiculos: %d | Assaltos: %d"):format(
	#Enums.JobList,
	#Enums.VehicleList,
	#Enums.RobPointList
))
print("========================================")
