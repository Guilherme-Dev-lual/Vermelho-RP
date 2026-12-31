--!nonstrict
--[[
	Hud.client.lua — Vermelho RP
	HUD do MVP:
	* canto inferior esquerdo: dinheiro (e dinheiro sujo, se tiver)
	* canto superior direito: reputação e estrelas de procurado
	* topo: notificações toast com fade

	Tudo escala com UDim2 relativa + UIAspectRatioConstraint onde precisa,
	para funcionar em celular fraco e em tela grande.
	A UI só desenha: nenhum valor é calculado aqui, tudo chega por remote.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local SharedState = require(Shared:WaitForChild("SharedState"))

local UI = GameConfig.UI

-- =========================================================
-- Tela base
-- =========================================================
local screen = Instance.new("ScreenGui")
screen.Name = "VermelhoHud"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false -- o HUD sobrevive à morte/respawn
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function baseFrame(name: string, size: UDim2, position: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = UI.Fundo
	frame.BackgroundTransparency = 1 - UI.FundoOpacidade
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UI.RaioCanto
	corner.Parent = frame
	frame.Parent = screen
	return frame
end

local function label(parent: InstanceType, name: string, text: string, size: UDim2, position: UDim2, font: Enum.Font): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Text = text
	l.Size = size
	l.Position = position
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextColor3 = UI.BrancoSujo
	l.TextSize = 20
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextScaled = false
	l.RichText = true
	l.Parent = parent
	return l
end

-- =========================================================
-- Dinheiro (inferior esquerdo)
-- =========================================================
local moneyFrame = baseFrame("Dinheiro", UDim2.fromOffset(240, 62), UDim2.new(0, 16, 1, -78))
label(moneyFrame, "Titulo", "DINHEIRO", UDim2.new(1, -20, 0, 18), UDim2.new(0, 12, 0, 8), UI.Fonte).TextSize = 12
local moneyLabel = label(moneyFrame, "Valor", "R$ 0", UDim2.new(1, -20, 0, 30), UDim2.new(0, 12, 0, 26), UI.FonteNegrito)
moneyLabel.TextColor3 = UI.VerdeNeon
moneyLabel.TextSize = 26

local dirtyLabel = label(moneyFrame, "Sujo", "", UDim2.new(1, -20, 0, 14), UDim2.new(0, 12, 0, 46), UI.Fonte)
dirtyLabel.TextColor3 = UI.Vermelho
dirtyLabel.TextSize = 11

-- =========================================================
-- Reputação + estrelas (superior direito)
-- =========================================================
local repFrame = baseFrame("Reputacao", UDim2.fromOffset(210, 74), UDim2.new(1, -226, 0, 16))
label(repFrame, "Titulo", "REPUTAÇÃO", UDim2.new(1, -20, 0, 16), UDim2.new(0, 12, 0, 8), UI.Fonte).TextSize = 11
local repLabel = label(repFrame, "Valor", "0", UDim2.new(1, -20, 0, 24), UDim2.new(0, 12, 0, 24), UI.FonteNegrito)
repLabel.TextSize = 22
local starsLabel = label(repFrame, "Estrelas", "", UDim2.new(1, -20, 0, 22), UDim2.new(0, 12, 0, 48), UI.FonteNegrito)
starsLabel.TextColor3 = UI.Vermelho
starsLabel.TextSize = 18

-- =========================================================
-- Notificações toast (topo, empilhadas)
-- =========================================================
local toastHolder = Instance.new("Frame")
toastHolder.Name = "Toasts"
toastHolder.Size = UDim2.new(0, 420, 0, 200)
toastHolder.Position = UDim2.new(0.5, -210, 0, 14)
toastHolder.BackgroundTransparency = 1
toastHolder.Parent = screen

local toastLayout = Instance.new("UIListLayout")
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
toastLayout.Padding = UDim.new(0, 6)
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toastLayout.Parent = toastHolder

local toastOrder = 0

local function toast(text: string, kind: string?)
	toastOrder += 1
	local color = UI.BrancoSujo
	if kind == "good" then
		color = UI.VerdeNeon
	elseif kind == "bad" then
		color = UI.Vermelho
	end

	local box = Instance.new("Frame")
	box.Name = "Toast"
	box.Size = UDim2.new(1, 0, 0, 34)
	box.BackgroundColor3 = UI.Fundo
	box.BackgroundTransparency = 0.15
	box.BorderSizePixel = 0
	box.LayoutOrder = toastOrder
	box.Parent = toastHolder

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UI.RaioCanto
	corner.Parent = box

	local bar = Instance.new("Frame")
	bar.Name = "Barra"
	bar.Size = UDim2.new(0, 4, 1, -8)
	bar.Position = UDim2.new(0, 4, 0, 4)
	bar.BackgroundColor3 = color
	bar.BorderSizePixel = 0
	bar.Parent = box

	local txt = Instance.new("TextLabel")
	txt.Name = "Texto"
	txt.Text = text
	txt.Size = UDim2.new(1, -22, 1, 0)
	txt.Position = UDim2.new(0, 16, 0, 0)
	txt.BackgroundTransparency = 1
	txt.Font = UI.Fonte
	txt.TextSize = 15
	txt.TextColor3 = color
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.TextWrapped = true
	txt.Parent = box

	box.BackgroundTransparency = 1
	txt.TextTransparency = 1
	bar.BackgroundTransparency = 1

	local fadeIn = TweenService:Create(box, TweenInfo.new(UI.ToastFadeSegundos), { BackgroundTransparency = 0.15 })
	fadeIn:Play()
	TweenService:Create(txt, TweenInfo.new(UI.ToastFadeSegundos), { TextTransparency = 0 }):Play()
	TweenService:Create(bar, TweenInfo.new(UI.ToastFadeSegundos), { BackgroundTransparency = 0 }):Play()

	task.delay(UI.ToastSegundos, function()
		if not box.Parent then
			return
		end
		local fadeOut = TweenService:Create(box, TweenInfo.new(UI.ToastFadeSegundos), { BackgroundTransparency = 1 })
		fadeOut:Play()
		TweenService:Create(txt, TweenInfo.new(UI.ToastFadeSegundos), { TextTransparency = 1 }):Play()
		TweenService:Create(bar, TweenInfo.new(UI.ToastFadeSegundos), { BackgroundTransparency = 1 }):Play()
		fadeOut.Completed:Wait()
		box:Destroy()
	end)
end

-- =========================================================
-- Estado local (só espelho do servidor)
-- =========================================================
local state = {
	money = 0,
	dirty = 0,
	rep = 0,
	wanted = 0,
}

local function refreshMoney()
	moneyLabel.Text = Util.formatMoney(state.money)
	if state.dirty > 0 then
		dirtyLabel.Text = ("sujo: %s"):format(Util.formatMoney(state.dirty))
	else
		dirtyLabel.Text = ""
	end
end

local function refreshWanted()
	starsLabel.Text = Util.formatStars(state.wanted, GameConfig.Wanted.MaxEstrelas, UI.EstrelaCheia, UI.EstrelaVazia)
end

-- Animação de "pulso" no dinheiro quando entra valor
local lastMoney = 0
local function pulseMoney()
	if state.money <= lastMoney then
		return
	end
	lastMoney = state.money
	moneyLabel.TextColor3 = UI.Vermelho
	TweenService:Create(moneyLabel, TweenInfo.new(0.6), { TextColor3 = UI.VerdeNeon }):Play()
end

-- =========================================================
-- Ligações com o servidor
-- =========================================================
Remotes.waitFor("MoneyChanged").OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	SharedState.applyMoney(payload)
	state.money = tonumber(payload.money) or state.money
	state.dirty = tonumber(payload.dirty) or state.dirty
	state.rep = tonumber(payload.rep) or state.rep
	repLabel.Text = tostring(state.rep)
	refreshMoney()
	pulseMoney()
end)

Remotes.waitFor("WantedChanged").OnClientEvent:Connect(function(stars)
	if type(stars) ~= "number" then
		return
	end
	SharedState.applyWanted(stars)
	state.wanted = math.clamp(math.floor(stars), 0, GameConfig.Wanted.MaxEstrelas)
	refreshWanted()
end)

Remotes.waitFor("Notify").OnClientEvent:Connect(function(text, kind)
	if type(text) ~= "string" then
		return
	end
	toast(text, kind)
end)

-- Estado inicial: vem do cache compartilhado (um único pedido ao servidor
-- para todos os scripts de cliente)
local initial = SharedState.get(GameConfig.Timeouts.RequestStateSegundos)
if type(initial) == "table" then
	state.money = tonumber(initial.money) or 0
	state.dirty = tonumber(initial.dirty) or 0
	state.rep = tonumber(initial.rep) or 0
	state.wanted = tonumber(initial.wanted) or 0
end
lastMoney = state.money
repLabel.Text = tostring(state.rep)
refreshMoney()
refreshWanted()

screen.Parent = playerGui
print("[Hud] pronto")
