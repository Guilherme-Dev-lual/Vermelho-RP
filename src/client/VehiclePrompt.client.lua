--!nonstrict
--[[
	VehiclePrompt.client.lua — Vermelho RP

	O que resolve: o carro só podia ser usado andando EM CIMA do VehicleSeat —
	a única porta de entrada era implícita, e no celular isso não é nada óbvio.
	Aqui cada carro da pasta Workspace/Veiculos ganha um ProximityPrompt
	"Drigir" no banco, que aparece quando o jogador chega perto.

	Por que no cliente e não no servidor: o ProximityPrompt só afeta o jogador
	local. Criado no servidor, cada carro carregaria um objeto replicado para
	todos. Como ele não guarda estado nenhum (só chama humanoid.Sit, que o
	Roblox valida), o cliente é o lugar certo.

	Seguro contra abuso: sentar num VehicleSeat é uma ação do próprio Roblox,
	não passa por remote. Quem senta num carro que não é seu continua sem
	conseguir dirigir — o VehicleService só dá tração a quem está no banco e
	o carro é desspawnado se outro jogador puxar o dele.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local PASTA = "Veiculos"

-- Distância do prompt: um pouco maior que a de interação, para o botão
-- aparecer antes de o jogador encostar no carro.
local DISTANCIA = GameConfig.Interaction.DistanciaPonto or 12

-- Evita criar dois prompts no mesmo banco (o script pode rodar em respawn)
local function jaTemPrompt(seat: BasePart): boolean
	return seat:FindFirstChild("PromptDirigir") ~= nil
end

local function montarPrompt(seat: BasePart)
	if jaTemPrompt(seat) then
		return
	end

	-- O prompt vive no banco. Nome fixo para o `jaTemPrompt` reconhecer.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptDirigir"
	prompt.ActionText = "Dirigir"
	prompt.ObjectText = "Veículo"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = DISTANCIA
	-- Sem segurar: um toque/botão e o jogador já está sentado
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false -- o carro pode estar de lado na parede
	prompt.Parent = seat

	prompt.Triggered:Connect(function()
		-- Sentar: única coisa que o prompt faz.
		-- O Roblox já cuida de tirar do assento anterior, se houver.
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			seat:Sit(humanoid)
		end
	end)
end

local function aoEntrarNoModelo(model: Instance)
	if not model:IsA("Model") then
		return
	end

	local seat = model:FindFirstChild("Banco")
	if seat and seat:IsA("VehicleSeat") then
		montarPrompt(seat)
	end
end

-- =========================================================
-- Ligação
-- =========================================================
local function ligar()
	local pasta = workspace:WaitForChild(PASTA, 30)
	if not pasta then
		warn("[VehiclePrompt] pasta " .. PASTA .. " não apareceu em 30s")
		return
	end

	-- Carros que já existem
	for _, model in ipairs(pasta:GetChildren()) do
		aoEntrarNoModelo(model)
	end

	-- Carros que o jogador puxar depois
	pasta.ChildAdded:Connect(aoEntrarNoModelo)

	-- Se o banco for recriado dentro de um carro existente (o servidor monta
	-- o carro inteiro de uma vez, mas o evento abaixo cobre uma troca futura)
	pasta.DescendantAdded:Connect(function(desc)
		if desc:IsA("VehicleSeat") and desc.Name == "Banco" then
			montarPrompt(desc)
		end
	end)

	print("[VehiclePrompt] pronto — prompts de direção ligados")
end

task.spawn(ligar)
