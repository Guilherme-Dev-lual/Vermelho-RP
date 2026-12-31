--!nonstrict
--[[
	VehicleClient.client.lua — Vermelho RP
	Loja de carros: lista os 3 carros com preço, stat de velocidade e dois
	botões por carro (Comprar / Puxar).

	O cliente só MANDA o pedido. Preço, posse e saldo são validados no
	VehicleService e no DataService.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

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
-- Estado local (espelho do servidor, atualizado por MoneyChanged)
-- =========================================================
local state = {
	money = 0,
	garage = {},
}

-- =========================================================
-- Tela
-- =========================================================
local screen = Instance.new("ScreenGui")
screen.Name = "LojaDeCarros"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
screen.DisplayOrder = 8
screen.Enabled = false

local panel = Instance.new("Frame")
panel.Name = "Painel"
panel.Size = UDim2.new(0, 460, 0, 380)
panel.Position = UDim2.new(0.5, -230, 0.5, -190)
panel.BackgroundColor3 = UI.Fundo
panel.BackgroundTransparency = 1 - UI.FundoOpacidade
panel.BorderSizePixel = 0
panel.Parent = screen

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UI.RaioCanto
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = UI.Vermelho
panelStroke.Thickness = 2
panelStroke.Transparency = 0.4
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Titulo"
title.Text = "CONCESSIONÁRIA"
title.Size = UDim2.new(1, -70, 0, 30)
title.Position = UDim2.new(0, 16, 0, 12)
title.BackgroundTransparency = 1
title.Font = UI.FonteNegrito
title.TextColor3 = UI.Vermelho
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "Fechar"
closeBtn.Text = "✕"
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.Position = UDim2.new(1, -40, 0, 12)
closeBtn.BackgroundColor3 = UI.Asfalto
closeBtn.BorderSizePixel = 0
closeBtn.Font = UI.FonteNegrito
closeBtn.TextColor3 = UI.BrancoSujo
closeBtn.TextSize = 16
closeBtn.Parent = panel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UI.RaioCanto
closeCorner.Parent = closeBtn

local list = Instance.new("ScrollingFrame")
list.Name = "Lista"
list.Size = UDim2.new(1, -24, 1, -58)
list.Position = UDim2.new(0, 12, 0, 48)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.ScrollBarImageColor3 = UI.Vermelho
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local function closePanel()
	screen.Enabled = false
end

closeBtn.Activated:Connect(closePanel)

-- =========================================================
-- Item da lista
-- =========================================================
local cards: { [string]: { button: TextButton, action: TextButton, price: TextLabel } } = {}

local function makeCard(vehicleId: string, order: number)
	local cfg = GameConfig.Vehicles[vehicleId]

	local card = Instance.new("Frame")
	card.Name = vehicleId
	card.Size = UDim2.new(1, -8, 0, 92)
	card.BackgroundColor3 = UI.Asfalto
	card.BackgroundTransparency = 0.25
	card.BorderSizePixel = 0
	card.LayoutOrder = order
	card.Parent = list

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UI.RaioCanto
	cardCorner.Parent = card

	-- Bolinha com a cor do carro
	local swatch = Instance.new("Frame")
	swatch.Name = "Cor"
	swatch.Size = UDim2.fromOffset(10, 60)
	swatch.Position = UDim2.new(0, 8, 0.5, -30)
	swatch.BackgroundColor3 = cfg.Cor
	swatch.BorderSizePixel = 0
	swatch.Parent = card

	local swatchCorner = Instance.new("UICorner")
	swatchCorner.CornerRadius = UDim.new(0, 4)
	swatchCorner.Parent = swatch

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "Nome"
	nameLbl.Text = cfg.Nome
	nameLbl.Size = UDim2.new(1, -180, 0, 20)
	nameLbl.Position = UDim2.new(0, 26, 0, 10)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = UI.FonteNegrito
	nameLbl.TextColor3 = UI.BrancoSujo
	nameLbl.TextSize = 16
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Parent = card

	local descLbl = Instance.new("TextLabel")
	descLbl.Name = "Descricao"
	descLbl.Text = cfg.Descricao
	descLbl.Size = UDim2.new(1, -180, 0, 18)
	descLbl.Position = UDim2.new(0, 26, 0, 30)
	descLbl.BackgroundTransparency = 1
	descLbl.Font = UI.Fonte
	descLbl.TextColor3 = UI.BrancoSujo
	descLbl.TextSize = 11
	descLbl.TextXAlignment = Enum.TextXAlignment.Left
	descLbl.TextTruncate = Enum.TextTruncate.AtEnd
	descLbl.Parent = card

	local statsLbl = Instance.new("TextLabel")
	statsLbl.Name = "Stats"
	statsLbl.Text = ("Velocidade %d  •  %d lugares"):format(cfg.Velocidade, cfg.Assentos)
	statsLbl.Size = UDim2.new(1, -180, 0, 16)
	statsLbl.Position = UDim2.new(0, 26, 0, 50)
	statsLbl.BackgroundTransparency = 1
	statsLbl.Font = UI.Fonte
	statsLbl.TextColor3 = UI.VerdeNeon
	statsLbl.TextSize = 11
	statsLbl.TextXAlignment = Enum.TextXAlignment.Left
	statsLbl.Parent = card

	local priceLbl = Instance.new("TextLabel")
	priceLbl.Name = "Preco"
	priceLbl.Text = Util.formatMoney(cfg.Preco)
	priceLbl.Size = UDim2.new(0, 130, 0, 20)
	priceLbl.Position = UDim2.new(1, -150, 0, 8)
	priceLbl.BackgroundTransparency = 1
	priceLbl.Font = UI.FonteNegrito
	priceLbl.TextColor3 = UI.VerdeNeon
	priceLbl.TextSize = 15
	priceLbl.TextXAlignment = Enum.TextXAlignment.Right
	priceLbl.Parent = card

	local action = Instance.new("TextButton")
	action.Name = "Acao"
	action.Size = UDim2.new(0, 130, 0, 30)
	action.Position = UDim2.new(1, -150, 0, 32)
	action.BackgroundColor3 = UI.Vermelho
	action.BorderSizePixel = 0
	action.Font = UI.FonteNegrito
	action.TextColor3 = UI.BrancoSujo
	action.TextSize = 13
	action.Text = "COMPRAR"
	action.Parent = card

	local actionCorner = Instance.new("UICorner")
	actionCorner.CornerRadius = UI.RaioCanto
	actionCorner.Parent = action

	local spawnBtn = Instance.new("TextButton")
	spawnBtn.Name = "Puxar"
	spawnBtn.Size = UDim2.new(0, 130, 0, 24)
	spawnBtn.Position = UDim2.new(1, -150, 0, 64)
	spawnBtn.BackgroundColor3 = UI.Asfalto
	spawnBtn.BorderSizePixel = 0
	spawnBtn.Font = UI.Fonte
	spawnBtn.TextColor3 = UI.BrancoSujo
	spawnBtn.TextSize = 11
	spawnBtn.Text = "PUXAR CARRO"
	spawnBtn.Visible = false
	spawnBtn.Parent = card

	local spawnCorner = Instance.new("UICorner")
	spawnCorner.CornerRadius = UDim.new(0, 6)
	spawnCorner.Parent = spawnBtn

	-- COMPRAR: manda o id; o servidor confere saldo e posse
	action.Activated:Connect(function()
		Remotes.waitFor("BuyVehicle"):FireServer(vehicleId)
	end)

	-- PUXAR: só aparece se o jogador tem o carro
	spawnBtn.Activated:Connect(function()
		Remotes.waitFor("SpawnVehicle"):FireServer(vehicleId)
		closePanel()
	end)

	cards[vehicleId] = { action = action, price = priceLbl, spawn = spawnBtn }

	return card
end

local order = 0
for _, vehicleId in ipairs(Enums.VehicleList) do
	order += 1
	makeCard(vehicleId, order)
end

screen.Parent = playerGui

-- =========================================================
-- Atualização da UI com o estado do servidor
-- =========================================================
local function owns(vehicleId: string): boolean
	for _, id in ipairs(state.garage) do
		if id == vehicleId then
			return true
		end
	end
	return false
end

local function refresh()
	for vehicleId, parts in pairs(cards) do
		local cfg = GameConfig.Vehicles[vehicleId]
		local has = owns(vehicleId)

		if has then
			parts.action.Text = "COMPRADO"
			parts.action.BackgroundColor3 = UI.Asfalto
			parts.action.TextTransparency = 0.4
			parts.spawn.Visible = true
		else
			parts.spawn.Visible = false
			parts.action.TextTransparency = 0
			if state.money >= cfg.Preco then
				parts.action.Text = "COMPRAR"
				parts.action.BackgroundColor3 = UI.Vermelho
			else
				parts.action.Text = "SEM DINHEIRO"
				parts.action.BackgroundColor3 = UI.Asfalto
			end
		end
	end
end

Remotes.waitFor("MoneyChanged").OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	SharedState.applyMoney(payload)
	state.money = tonumber(payload.money) or state.money
	if type(payload.garage) == "table" then
		state.garage = payload.garage
	end
	refresh()
end)

-- Abre com a tecla B ou com /carro (ver CommandClient)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.B then
		screen.Enabled = not screen.Enabled
	end
end)

-- Botão flutuante para abrir a loja no celular (sem teclado)
local openBtn = Instance.new("TextButton")
openBtn.Name = "AbrirLoja"
openBtn.Text = "CARROS"
openBtn.Size = UDim2.fromOffset(96, 34)
openBtn.Position = UDim2.new(0, 16, 1, -124)
openBtn.BackgroundColor3 = UI.Vermelho
openBtn.BorderSizePixel = 0
openBtn.Font = UI.FonteNegrito
openBtn.TextColor3 = UI.BrancoSujo
openBtn.TextSize = 13
openBtn.Parent = screen
-- o botão não aparece no ScreenGui desabilitado: fica num gui separado
local openGui = Instance.new("ScreenGui")
openGui.Name = "LojaAbrir"
openGui.IgnoreGuiInset = true
openGui.ResetOnSpawn = false
openGui.DisplayOrder = 7
openBtn.Parent = openGui

local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UI.RaioCanto
openCorner.Parent = openBtn

openBtn.Activated:Connect(function()
	screen.Enabled = true
	refresh()
end)

openGui.Parent = playerGui

-- Estado inicial (cache compartilhado)
local initial = SharedState.get(GameConfig.Timeouts.RequestStateSegundos)
if type(initial) == "table" then
	state.money = tonumber(initial.money) or 0
	state.garage = type(initial.garage) == "table" and initial.garage or {}
end
refresh()

-- Exposto para o CommandClient abrir a loja via /carro
_G.VermelhoLoja = {
	abrir = function()
		screen.Enabled = true
		refresh()
	end,
	fechar = closePanel,
}

print("[VehicleClient] pronto")
