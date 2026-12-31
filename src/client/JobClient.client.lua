--!nonstrict
--[[
	JobClient.client.lua — Vermelho RP
	Interação com os pontos de emprego:
	* cria os ProximityPrompt no cliente apontando para a posição do atributo
	  do mapa (GameConfig.getPoint)
	* ao acionar, pede o emprego ao servidor (RequestJob)
	* desenha a barra de progresso a partir do que o SERVIDOR manda (JobProgress)

	O cliente nunca decide quando o trabalho acaba: quem conta o tempo e paga
	é o JobService.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local UI = GameConfig.UI

-- =========================================================
-- Âncoras dos pontos (invisíveis, só para pendurar o ProximityPrompt)
-- =========================================================
local anchorFolder = Instance.new("Folder")
anchorFolder.Name = "PontosDeEmprego"
anchorFolder.Parent = Workspace

local prompts: { [string]: ProximityPrompt } = {}

local function makeAnchor(jobId: string, jobCfg: table)
	local anchor = Instance.new("Part")
	anchor.Name = "Ponto_" .. jobId
	anchor.Anchored = true -- obrigatório: nunca criar Part solta sem Anchored
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.Position = GameConfig.getPoint(jobCfg.Ponto) + Vector3.new(0, GameConfig.Interaction.AlturaPrompt, 0)
	anchor.Parent = anchorFolder

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt_" .. jobId
	prompt.ActionText = "Trabalhar"
	prompt.ObjectText = jobCfg.Nome
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = GameConfig.Interaction.DistanciaPonto
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor

	prompts[jobId] = prompt

	prompt.Triggered:Connect(function()
		-- Pedido ao servidor; ele valida distância, lado, cooldown e procurado
		Remotes.waitFor("RequestJob"):FireServer(jobId)
	end)

	return anchor
end

for jobId, jobCfg in pairs(GameConfig.Jobs) do
	makeAnchor(jobId, jobCfg)
end
print(("[JobClient] %d pontos de emprego criados"):format(#Enums.JobList))

-- =========================================================
-- Barra de progresso
-- =========================================================
local screen = Instance.new("ScreenGui")
screen.Name = "BarraDeTrabalho"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
screen.DisplayOrder = 5

local barFrame = Instance.new("Frame")
barFrame.Name = "Barra"
barFrame.Size = UDim2.new(0, 320, 0, 56)
barFrame.Position = UDim2.new(0.5, -160, 1, -150)
barFrame.BackgroundColor3 = UI.Fundo
barFrame.BackgroundTransparency = 1 - UI.FundoOpacidade
barFrame.BorderSizePixel = 0
barFrame.Visible = false
barFrame.Parent = screen

local corner = Instance.new("UICorner")
corner.CornerRadius = UI.RaioCanto
corner.Parent = barFrame

local barTitle = Instance.new("TextLabel")
barTitle.Name = "Titulo"
barTitle.Text = "Trabalhando…"
barTitle.Size = UDim2.new(1, -20, 0, 18)
barTitle.Position = UDim2.new(0, 12, 0, 6)
barTitle.BackgroundTransparency = 1
barTitle.Font = UI.Fonte
barTitle.TextColor3 = UI.BrancoSujo
barTitle.TextSize = 13
barTitle.TextXAlignment = Enum.TextXAlignment.Left
barTitle.Parent = barFrame

local track = Instance.new("Frame")
track.Name = "Trilha"
track.Size = UDim2.new(1, -24, 0, 10)
track.Position = UDim2.new(0, 12, 0, 30)
track.BackgroundColor3 = UI.Asfalto
track.BorderSizePixel = 0
track.Parent = barFrame

local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(0, 5)
trackCorner.Parent = track

local fill = Instance.new("Frame")
fill.Name = "Preenchimento"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = UI.Vermelho
fill.BorderSizePixel = 0
fill.Parent = track

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 5)
fillCorner.Parent = fill

local timeLabel = Instance.new("TextLabel")
timeLabel.Name = "Tempo"
timeLabel.Text = ""
timeLabel.Size = UDim2.new(1, -24, 0, 18)
timeLabel.Position = UDim2.new(0, 12, 0, 40)
timeLabel.BackgroundTransparency = 1
timeLabel.Font = UI.Fonte
timeLabel.TextColor3 = UI.Vermelho
timeLabel.TextSize = 12
timeLabel.TextXAlignment = Enum.TextXAlignment.Right
timeLabel.Parent = barFrame

screen.Parent = playerGui

local function showBar(jobId: string?, duration: number?)
	if jobId and GameConfig.Jobs[jobId] then
		barTitle.Text = ("Trabalhando: %s"):format(GameConfig.Jobs[jobId].Nome)
	else
		barTitle.Text = "Trabalhando…"
	end
	barFrame.Visible = true
	fill.Size = UDim2.fromScale(0, 1)
	if duration then
		timeLabel.Text = Util.formatTime(duration)
	end
end

local function hideBar()
	barFrame.Visible = false
	fill.Size = UDim2.fromScale(0, 1)
	timeLabel.Text = ""
end

-- =========================================================
-- Resposta do servidor
-- =========================================================
Remotes.waitFor("JobProgress").OnClientEvent:Connect(function(phase, jobId, payload)
	-- Toda validação de estado é do servidor; aqui só desenhamos
	if phase == "start" then
		showBar(jobId, tonumber(payload))
	elseif phase == "tick" then
		local ratio = tonumber(payload) or 0
		local duration = jobId and GameConfig.Jobs[jobId] and GameConfig.Jobs[jobId].DuracaoSegundos or 0
		-- tween curto = barra suave sem calcular o tempo no cliente
		TweenService:Create(fill, TweenInfo.new(0.22), { Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1) }):Play()
		if duration > 0 then
			timeLabel.Text = Util.formatTime(math.floor(duration * (1 - ratio)))
		end
	elseif phase == "done" then
		fill.Size = UDim2.fromScale(1, 1)
		task.delay(0.6, hideBar)
	elseif phase == "cancel" then
		hideBar()
		if type(payload) == "string" and payload ~= "" then
			-- o aviso principal vem pelo Notify; aqui só a barra desaparece
		end
	end
end)

-- Se morrer, a barra some
player.CharacterAdded:Connect(function()
	hideBar()
end)

print("[JobClient] pronto")
