--!nonstrict
--[[
	SidePicker.client.lua — Vermelho RP
	Tela de escolha de lado no spawn: 3 botões grandes (Civil, Polícia, Facção).

	O cliente só envia QUAL lado (string do Enums). Quem valida se pode
	escolher, aplica time, cor e teleporte é o SideService no servidor.
	A tela esconde ao escolher e não volta (ResetOnSpawn = false).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SharedState = require(Shared:WaitForChild("SharedState"))

local UI = GameConfig.UI

local screen = Instance.new("ScreenGui")
screen.Name = "EscolhaDeLado"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
screen.DisplayOrder = 10 -- acima do HUD
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Fundo escuro
local backdrop = Instance.new("Frame")
backdrop.Name = "Fundo"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
backdrop.BackgroundTransparency = 0.35
backdrop.BorderSizePixel = 0
backdrop.Parent = screen

-- Cartão central
local card = Instance.new("Frame")
card.Name = "Cartao"
card.Size = UDim2.new(0, 560, 0, 320)
card.Position = UDim2.new(0.5, -280, 0.5, -160)
card.BackgroundColor3 = UI.Fundo
card.BackgroundTransparency = 1 - UI.FundoOpacidade
card.BorderSizePixel = 0
card.Parent = screen

local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UI.RaioCanto
cardCorner.Parent = card

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = UI.Vermelho
cardStroke.Thickness = 2
cardStroke.Transparency = 0.3
cardStroke.Parent = card

-- Título
local title = Instance.new("TextLabel")
title.Name = "Titulo"
title.Text = "VERMELHO RP"
title.Size = UDim2.new(1, -40, 0, 40)
title.Position = UDim2.new(0, 20, 0, 18)
title.BackgroundTransparency = 1
title.Font = UI.FonteNegrito
title.TextColor3 = UI.Vermelho
title.TextSize = 30
title.Parent = card

local subtitle = Instance.new("TextLabel")
subtitle.Name = "Subtitulo"
subtitle.Text = "Cidade vermelha, duas escolhas: farda ou máscara."
subtitle.Size = UDim2.new(1, -40, 0, 22)
subtitle.Position = UDim2.new(0, 20, 0, 56)
subtitle.BackgroundTransparency = 1
subtitle.Font = UI.Fonte
subtitle.TextColor3 = UI.BrancoSujo
subtitle.TextSize = 15
subtitle.Parent = card

-- Container dos botões
local row = Instance.new("Frame")
row.Name = "Botoes"
row.Size = UDim2.new(1, -40, 0, 190)
row.Position = UDim2.new(0, 20, 0, 96)
row.BackgroundTransparency = 1
row.Parent = card

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.Padding = UDim.new(0, 12)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Parent = row

-- Ordem e textos de cada lado
local SIDE_INFO = {
	{
		side = Enums.Side.Civil,
		titulo = "CIVIL",
		desc = "Trabalhe, dirija e viva a cidade em paz.",
	},
	{
		side = Enums.Side.Policia,
		titulo = "POLÍCIA",
		desc = "Persiga e prenda quem é procurado.",
	},
	{
		side = Enums.Side.Faccao,
		titulo = "FACÇÃO",
		desc = "Roube os pontos e lave o dinheiro no galpão.",
	},
}

local chosen = false

local function makeButton(info: table)
	local color = Enums.SideColor[info.side]

	local btn = Instance.new("TextButton")
	btn.Name = info.side
	btn.Size = UDim2.new(0, 165, 0, 170)
	btn.BackgroundColor3 = UI.Asfalto
	btn.BackgroundTransparency = 0.15
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.Parent = row

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UI.RaioCanto
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 2
	stroke.Transparency = 0.25
	stroke.Parent = btn

	-- Barra de cor no topo
	local bar = Instance.new("Frame")
	bar.Name = "Barra"
	bar.Size = UDim2.new(1, 0, 0, 8)
	bar.BackgroundColor3 = color
	bar.BorderSizePixel = 0
	bar.Parent = btn
	-- arredonda só o topo: aplica o mesmo corner e cobre a base
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UI.RaioCanto
	barCorner.Parent = bar
	local barMask = Instance.new("Frame")
	barMask.Size = UDim2.new(1, 0, 0.5, 0)
	barMask.Position = UDim2.new(0, 0, 0.5, 0)
	barMask.BackgroundColor3 = color
	barMask.BorderSizePixel = 0
	barMask.Parent = bar

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Nome"
	nameLabel.Text = info.titulo
	nameLabel.Size = UDim2.new(1, -16, 0, 26)
	nameLabel.Position = UDim2.new(0, 8, 0, 22)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = UI.FonteNegrito
	nameLabel.TextColor3 = color
	nameLabel.TextSize = 20
	nameLabel.Parent = btn

	local descLabel = Instance.new("TextLabel")
	descLabel.Name = "Descricao"
	descLabel.Text = info.desc
	descLabel.Size = UDim2.new(1, -20, 0, 90)
	descLabel.Position = UDim2.new(0, 10, 0, 54)
	descLabel.BackgroundTransparency = 1
	descLabel.Font = UI.Fonte
	descLabel.TextColor3 = UI.BrancoSujo
	descLabel.TextSize = 13
	descLabel.TextWrapped = true
	descLabel.TextYAlignment = Enum.TextYAlignment.Top
	descLabel.Parent = btn

	-- Hover/entrada
	btn.MouseEnter:Connect(function()
		if chosen then
			return
		end
		TweenService:Create(btn, TweenInfo.new(0.15), {
			BackgroundTransparency = 0,
			Size = UDim2.new(0, 170, 0, 176),
		}):Play()
	end)
	btn.MouseLeave:Connect(function()
		if chosen then
			return
		end
		TweenService:Create(btn, TweenInfo.new(0.15), {
			BackgroundTransparency = 0.15,
			Size = UDim2.new(0, 165, 0, 170),
		}):Play()
	end)

	btn.Activated:Connect(function()
		if chosen then
			return
		end
		chosen = true

		-- O servidor valida o lado; o cliente só avisa qual foi clicado
		Remotes.waitFor("ChooseSide"):FireServer(info.side)
		SharedState.setSide(info.side)

		-- Esconde a tela com fade
		local fade = TweenService:Create(backdrop, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
		fade:Play()
		TweenService:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		task.delay(0.35, function()
			screen.Enabled = false
		end)
	end)

	return btn
end

for _, info in ipairs(SIDE_INFO) do
	makeButton(info)
end

screen.Parent = playerGui

-- Se o jogador já escolheu (reconectou com a sessão viva), esconde
local initial = SharedState.get(GameConfig.Timeouts.RequestStateSegundos)
if type(initial) == "table" and initial.side then
	screen.Enabled = false
end

-- Se o servidor recusar (ex.: já escolheu por outro caminho), a tela volta.
-- Se o jogador morrer antes de escolher, a tela continua visível no respawn
-- porque ResetOnSpawn = false — ele escolhe depois de nascer.
Players.LocalPlayer.CharacterAdded:Connect(function()
	if chosen then
		screen.Enabled = false
	end
end)

print("[SidePicker] pronto")
