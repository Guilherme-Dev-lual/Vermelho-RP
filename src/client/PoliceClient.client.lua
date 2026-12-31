--!nonstrict
--[[
	PoliceClient.client.lua — Vermelho RP
	Interface do policial: lista de procurados por perto e botão de algemar.

	Não estava na lista original de entregas, mas sem ele o RemoteEvent
	ArrestPlayer não teria quem o disparasse (o PoliceService ficaria morto).

	O cliente só manda a referência do alvo. O servidor confere lado, estrelas
	e distância — ver PoliceService.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
-- Só aparece para quem é polícia
-- =========================================================
--[[
	Antes, o script desistia aqui quando o jogador não era policial no
	carregamento. Como o painel decide UMA vez, quem entrava, escolhia Polícia
	e não recarregava nunca ganhava o painel — ficava sem a ferramenta
	principal do lado. Agora a UI é criada sempre, escondida, e aparece
	quando o lado vira Polícia.
]]
local initial = SharedState.get(GameConfig.Timeouts.RequestStateSegundos)
local side = type(initial) == "table" and initial.side or nil

-- =========================================================
-- Painel
-- =========================================================
local screen = Instance.new("ScreenGui")
screen.Name = "Policia"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
screen.DisplayOrder = 6
screen.Enabled = (side == Enums.Side.Policia) -- começa escondido se não for polícia

local panel = Instance.new("Frame")
panel.Name = "Painel"
panel.Size = UDim2.fromOffset(240, 150)
panel.Position = UDim2.new(1, -256, 0, 100)
panel.BackgroundColor3 = UI.Fundo
panel.BackgroundTransparency = 1 - UI.FundoOpacidade
panel.BorderSizePixel = 0
panel.Parent = screen

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UI.RaioCanto
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Enums.SideColor[Enums.Side.Policia]
panelStroke.Thickness = 2
panelStroke.Transparency = 0.35
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Titulo"
title.Text = "PROCURADOS POR PERTO"
title.Size = UDim2.new(1, -16, 0, 18)
title.Position = UDim2.new(0, 8, 0, 6)
title.BackgroundTransparency = 1
title.Font = UI.FonteNegrito
title.TextColor3 = Enums.SideColor[Enums.Side.Policia]
title.TextSize = 11
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local list = Instance.new("Frame")
list.Name = "Lista"
list.Size = UDim2.new(1, -16, 1, -30)
list.Position = UDim2.new(0, 8, 0, 24)
list.BackgroundTransparency = 1
list.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = list

local hint = Instance.new("TextLabel")
hint.Name = "Dica"
hint.Text = "Aproxime-se para algemar"
hint.Size = UDim2.new(1, -16, 1, -30)
hint.Position = UDim2.new(0, 8, 0, 24)
hint.BackgroundTransparency = 1
hint.Font = UI.Fonte
hint.TextColor3 = UI.Asfalto
hint.TextSize = 11
hint.TextWrapped = true
hint.Parent = panel

screen.Parent = playerGui

-- =========================================================
-- Distância até os procurados (feedback local; a validação é do servidor)
-- =========================================================
local function getRoot(p: Player): BasePart?
	local char = p.Character
	if not char then
		return nil
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	return root and root:IsA("BasePart") and root or nil
end

local function refreshList()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local myRoot = getRoot(player)
	local shown = 0

	if not myRoot then
		return
	end

	for _, other in ipairs(Players:GetPlayers()) do
		if other == player then
			continue
		end
		local otherRoot = getRoot(other)
		if not otherRoot then
			continue
		end

		-- O cliente não sabe as estrelas dos outros: usa o atributo espelhado
		-- que o servidor mantém no personagem (ver PoliceService/WantedService)
		local starsAttr = other:GetAttribute("Procurado")
		local stars = type(starsAttr) == "number" and starsAttr or 0
		if stars < GameConfig.Wanted.EstrelasParaPrisao then
			continue
		end

		local dist = (myRoot.Position - otherRoot.Position).Magnitude
		if dist > GameConfig.Police.DistanciaAlgema * 2 then
			continue
		end

		local btn = Instance.new("TextButton")
		btn.Name = other.Name
		btn.Size = UDim2.new(1, 0, 0, 26)
		btn.BackgroundColor3 = UI.Asfalto
		btn.BackgroundTransparency = 0.2
		btn.BorderSizePixel = 0
		btn.Font = UI.Fonte
		btn.TextSize = 11
		btn.TextColor3 = dist <= GameConfig.Police.DistanciaAlgema and UI.Vermelho or UI.BrancoSujo
		btn.Text = ("%s  %d★  %s"):format(other.Name, stars, Util.formatDistance(dist))
		btn.Parent = list

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = btn

		btn.Activated:Connect(function()
			-- O servidor valida distância e estrelas de novo
			Remotes.waitFor("ArrestPlayer"):FireServer(other)
		end)

		shown += 1
	end

	hint.Visible = shown == 0
end

-- Atualiza 2x por segundo (leve para celular)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	-- O lado pode mudar depois do carregamento (jogador escolhe Polícia na
	-- tela de spawn). Espelha o estado a cada frame: barato e sem polling.
	local nowPolice = side == Enums.Side.Policia
	local cached = SharedState.get(0.1)
	if cached and type(cached.side) == "string" and cached.side ~= side then
		side = cached.side
		nowPolice = side == Enums.Side.Policia
	end
	if screen.Enabled ~= nowPolice then
		screen.Enabled = nowPolice
	end

	if not nowPolice then
		return
	end

	acc += dt
	if acc < 0.5 then
		return
	end
	acc = 0
	refreshList()
end)

print("[PoliceClient] pronto")
