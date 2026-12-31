--!nonstrict
--[[
	CommandClient.client.lua — Vermelho RP
	Chat de comando por texto: /emprego, /carro, /ajuda, /lado.

	Usa o TextChatService moderno: escuta o comando pelo ChatService do
	Roblox quando disponível. Como o TextChatService não expõe um evento
	simples de "comando" em todas as versões, criamos também um campo de
	texto próprio (tecla /), que funciona em qualquer versão e no celular.

	Nenhum comando executa regra de jogo aqui: eles só chamam remotes e
	abrem painéis. O servidor valida tudo.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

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
-- Campo de comando (tecla /)
-- =========================================================
local screen = Instance.new("ScreenGui")
screen.Name = "ComandoChat"
screen.IgnoreGuiInset = true
screen.ResetOnSpawn = false
screen.DisplayOrder = 20

local box = Instance.new("Frame")
box.Name = "Caixa"
box.Size = UDim2.new(0, 420, 0, 36)
box.Position = UDim2.new(0.5, -210, 1, -190)
box.BackgroundColor3 = UI.Fundo
box.BackgroundTransparency = 0.1
box.BorderSizePixel = 0
box.Visible = false
box.Parent = screen

local boxCorner = Instance.new("UICorner")
boxCorner.CornerRadius = UI.RaioCanto
boxCorner.Parent = box

local boxStroke = Instance.new("UIStroke")
boxStroke.Color = UI.Vermelho
boxStroke.Thickness = 1
boxStroke.Parent = box

local input = Instance.new("TextBox")
input.Name = "Entrada"
input.Size = UDim2.new(1, -20, 1, 0)
input.Position = UDim2.new(0, 10, 0, 0)
input.BackgroundTransparency = 1
input.Font = UI.Fonte
input.TextSize = 15
input.TextColor3 = UI.BrancoSujo
input.PlaceholderText = "/ajuda"
input.PlaceholderColor3 = UI.Asfalto
input.Text = ""
input.ClearTextOnFocus = false
input.Parent = box

screen.Parent = playerGui

local function openBox(prefix: string?)
	box.Visible = true
	input.Text = prefix or "/"
	local ok = pcall(function()
		input:CaptureFocus()
	end)
	if not ok then
		-- Em alguns clientes CaptureFocus falha fora de input; ignora
	end
end

local function closeBox()
	box.Visible = false
	input.Text = ""
	pcall(function()
		input:ReleaseFocus()
	end)
end

-- =========================================================
-- Comandos
-- =========================================================
local function notify(text: string)
	-- Aviso LOCAL de ajuda: não precisa ir ao servidor.
	local toast = Instance.new("TextLabel")
	toast.Name = "AjudaLocal"
	toast.Text = text
	toast.Size = UDim2.new(0, 460, 0, 0)
	toast.AutomaticSize = Enum.AutomaticSize.Y
	toast.Position = UDim2.new(0.5, -230, 0.5, -100)
	toast.BackgroundColor3 = UI.Fundo
	toast.BackgroundTransparency = 0.1
	toast.BorderSizePixel = 0
	toast.Font = UI.Fonte
	toast.TextSize = 13
	toast.TextColor3 = UI.BrancoSujo
	toast.TextWrapped = true
	toast.Parent = screen

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UI.RaioCanto
	corner.Parent = toast

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = toast

	task.delay(6, function()
		if toast.Parent then
			TweenService:Create(toast, TweenInfo.new(0.3), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.35)
			toast:Destroy()
		end
	end)
end

local HELP_TEXT = table.concat({
	"COMANDOS — Vermelho RP",
	"/emprego — lista os 3 empregos e onde ficam",
	"/carro — abre a concessionária",
	"/lado — mostra seu lado atual",
	"/ajuda — esta lista",
	"",
	"Dica: ande até o ponto com a placa vermelha e aperte E.",
}, "\n")

local function listJobs()
	local lines = { "EMPREGOS" }
	for _, jobId in ipairs(Enums.JobList) do
		local cfg = GameConfig.Jobs[jobId]
		lines[#lines + 1] = ("%s — %s (%s)"):format(cfg.Nome, Util.formatMoney(cfg.Salario), cfg.Descricao)
	end
	lines[#lines + 1] = "Vá até o ponto e aperte E para começar."
	notify(table.concat(lines, "\n"))
end

local function showSide()
	local initial = SharedState.get(5)
	if type(initial) == "table" and initial.side then
		notify(("Seu lado: %s"):format(Enums.SideTeamName[initial.side] or initial.side))
	else
		notify("Você ainda não escolheu um lado.")
	end
end

local function openStore()
	if _G.VermelhoLoja and _G.VermelhoLoja.abrir then
		_G.VermelhoLoja.abrir()
	else
		notify("A loja ainda está abrindo, tente de novo em um segundo.")
	end
end

local function runCommand(raw: string)
	local text = raw:lower():gsub("^%s+", ""):gsub("%s+$", "")
	local cmd = text:match("^/(%a+)") or text:match("^(%a+)")

	if cmd == "ajuda" or cmd == "help" then
		notify(HELP_TEXT)
	elseif cmd == "emprego" or cmd == "empregos" or cmd == "trabalho" then
		listJobs()
	elseif cmd == "carro" or cmd == "carros" or cmd == "loja" then
		openStore()
	elseif cmd == "lado" then
		showSide()
	else
		notify(("Comando desconhecido: %s\nDigite /ajuda."):format(raw))
	end
end

-- =========================================================
-- Entrada
-- =========================================================
input.FocusLost:Connect(function(enterPressed)
	if not enterPressed then
		closeBox()
		return
	end
	local text = input.Text
	closeBox()
	if text ~= "" then
		runCommand(text)
	end
end)

-- Abre o campo ao apertar /
UserInputService.InputBegan:Connect(function(key, processed)
	if processed then
		return
	end
	if key.KeyCode == Enum.KeyCode.Slash then
		openBox("/")
	end
end)

-- Sobre o chat nativo: commands do TextChatService entram em
-- TextChatService:GetChildren()/TextChatCommands, não num evento de texto.
-- Fazer um comando com barra funcionar nos dois canais exigiria registrar
-- um TextChatCommand por comando E manter o campo de texto acima — duas
-- implementações de teclado brigando pela mesma tecla. Ficou só o campo
-- próprio (tecla /), que é determinístico e funciona no celular.

print("[CommandClient] pronto — /ajuda para ver os comandos")
