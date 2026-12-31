--!nonstrict
--[[
	RobClient.client.lua — Vermelho RP
	Pontos de assalto + galpão de entrega.

	* Cria ProximityPrompt nos 3 pontos de assalto e no galpão (posição vinda
	  do atributo do mapa ou de GameConfig.getPoint).
	* Ao acionar, pede RequestRob / DeliverRob ao servidor.
	* Mostra um contador de "dinheiro sujo para entregar" enquanto o jogador
	  carrega valor (feedback do loop: roubar -> levar ao galpão).

	O cliente não decide sucesso, valor nem cooldown: só desenha o Notify que
	o servidor manda.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local SharedState = require(Shared:WaitForChild("SharedState"))

local UI = GameConfig.UI

-- =========================================================
-- Âncoras + prompts
-- =========================================================
local anchorFolder = Instance.new("Folder")
anchorFolder.Name = "PontosDeAssalto"
anchorFolder.Parent = Workspace

local function makeAnchor(name: string, position: Vector3, actionText: string, objectText: string, onTrigger: () -> ())
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Anchored = true -- nunca criar Part sem Anchored
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.Position = position + Vector3.new(0, GameConfig.Interaction.AlturaPrompt, 0)
	anchor.Parent = anchorFolder

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = GameConfig.Interaction.DistanciaPonto
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor

	prompt.Triggered:Connect(onTrigger)
	return prompt
end

-- 3 pontos de assalto
for _, robId in ipairs(Enums.RobPointList) do
	local cfg = GameConfig.Rob.Pontos[robId]
	makeAnchor(
		"Assalto_" .. robId,
		GameConfig.getPoint(cfg.Ponto),
		"Assaltar",
		cfg.Nome,
		function()
			Remotes.waitFor("RequestRob"):FireServer(robId)
		end
	)
end

-- Galpão de entrega (usa a distância de entrega, que é maior)
local galpaoPrompt = makeAnchor(
	"Entrega_Galpao",
	GameConfig.getPoint(GameConfig.Rob.PontoEntrega),
	"Entregar",
	"Galpão da facção",
	function()
		Remotes.waitFor("DeliverRob"):FireServer()
	end
)
galpaoPrompt.MaxActivationDistance = GameConfig.Interaction.DistanciaEntrega

print("[RobClient] pontos de assalto e galpão criados")

-- =========================================================
-- Contador de dinheiro sujo na tela
-- =========================================================
local screen = Instance.new("ScreenGui")
screen.Name = "DinheiroSujo"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
screen.DisplayOrder = 4

local chip = Instance.new("Frame")
chip.Name = "Chip"
chip.Size = UDim2.fromOffset(200, 30)
chip.Position = UDim2.new(0, 16, 1, -114)
chip.BackgroundColor3 = UI.Vermelho
chip.BackgroundTransparency = 0.15
chip.BorderSizePixel = 0
chip.Visible = false
chip.Parent = screen

local chipCorner = Instance.new("UICorner")
chipCorner.CornerRadius = UI.RaioCanto
chipCorner.Parent = chip

local chipLabel = Instance.new("TextLabel")
chipLabel.Name = "Texto"
chipLabel.Text = ""
chipLabel.Size = UDim2.new(1, -16, 1, 0)
chipLabel.Position = UDim2.new(0, 8, 0, 0)
chipLabel.BackgroundTransparency = 1
chipLabel.Font = UI.FonteNegrito
chipLabel.TextColor3 = UI.BrancoSujo
chipLabel.TextSize = 13
chipLabel.Parent = chip

screen.Parent = playerGui

local dirty = 0

local function refreshChip()
	if dirty > 0 then
		chip.Visible = true
		chipLabel.Text = ("Sujo: %s (leve ao galpão)"):format(Util.formatMoney(dirty))
	else
		chip.Visible = false
	end
end

Remotes.waitFor("MoneyChanged").OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	SharedState.applyMoney(payload)
	local value = tonumber(payload.dirty)
	if value then
		dirty = value
		refreshChip()
	end
end)

local initial = SharedState.get(GameConfig.Timeouts.RequestStateSegundos)
if type(initial) == "table" then
	dirty = tonumber(initial.dirty) or 0
	refreshChip()
end

print("[RobClient] pronto")
