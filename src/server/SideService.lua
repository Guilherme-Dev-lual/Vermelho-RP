--!nonstrict
--[[
	SideService — Vermelho RP
	Escolha de lado no spawn. Regras:
	* Só uma vez por sessão (o servidor recusa um segundo ChooseSide).
	* Aplica Team, TeamColor, WalkSpeed e teleporta para o ponto do lado.
	* Zera procurado ao escolher.
]]

local Players = game:GetService("Players")
local Teams = game:GetService("Teams")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local SideService = {}

-- Injetado no start() pelo bootstrap (evita require circular)
local DataService: any = nil

local sidesChosen: { [number]: string } = {}
local teams: { [string]: Team } = {}

local function ensureTeams()
	for sideName, teamName in pairs(Enums.SideTeamName) do
		local team = Teams:FindFirstChild(teamName)
		if not team then
			team = Instance.new("Team")
			team.Name = teamName
			-- TeamColor é BrickColor; SideColor é Color3 (paleta do CONCEITO).
			-- BrickColor.new(Color3) aceita Color3 e faz a conversão.
			team.TeamColor = BrickColor.new(Enums.SideColor[sideName])
			team.AutoAssignable = false -- ninguém entra em time sem escolher
			team.Parent = Teams
		end
		teams[sideName] = team
	end
end

local function teleportToSide(player: Player, side: string)
	local character = player.Character
	if not character then
		return
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end

	local pointName = Enums.SideSpawnPoint[side]
	local position = GameConfig.getPoint(pointName)
	-- Teleporte decidido no SERVIDOR: o cliente não escolhe onde nasce
	root.CFrame = CFrame.new(position + Vector3.new(0, GameConfig.VehicleModel.SpawnOffsetY, 0))
end

local function applySide(player: Player, side: string)
	local team = teams[side]
	if team then
		player.Team = team
		player.TeamColor = team.TeamColor
	end

	if DataService then
		DataService.SetWanted(player, 0) -- começa limpo
	end

	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = GameConfig.Player.WalkSpeed
			humanoid.JumpPower = GameConfig.Player.JumpPower
		end
	end

	teleportToSide(player, side)
end

--[[
	Liga o serviço. `dataService` é injetado pelo bootstrap.
]]
function SideService.start(dataService)
	DataService = dataService
	ensureTeams()

	--[[
		ChooseSide(player, side)
		Validação no servidor:
		1) tipo string + valor dentro de Enums.Side
		2) ainda não escolheu nesta sessão
	]]
	Remotes.get("ChooseSide").OnServerEvent:Connect(function(player: Player, side: any)
		if type(side) ~= "string" or not Enums.isValidSide(side) then
			warn(("[SideService] Lado inválido de %s: %s"):format(player.Name, tostring(side)))
			return
		end

		if sidesChosen[player.UserId] then
			DataService.Notify(player, "Você já escolheu seu lado nesta sessão.", "bad")
			return
		end

		sidesChosen[player.UserId] = side
		applySide(player, side)
		DataService.Notify(player, ("Lado escolhido: %s"):format(Enums.SideTeamName[side]), "good")
		print(("[SideService] %s escolheu %s"):format(player.Name, side))
	end)

	Players.PlayerRemoving:Connect(function(player)
		sidesChosen[player.UserId] = nil
	end)

	print("[SideService] pronto")
end

--[[
	Chamado pelo bootstrap em CharacterAdded: reaplica time/cor no respawn.
]]
function SideService.onCharacterAdded(player: Player, _character: Model)
	local side = sidesChosen[player.UserId]
	if not side then
		return
	end

	local team = teams[side]
	if team and player.Team ~= team then
		player.Team = team
		player.TeamColor = team.TeamColor
	end
end

function SideService.getSide(player: Player): string?
	return sidesChosen[player.UserId]
end

function SideService.hasChosen(player: Player): boolean
	return sidesChosen[player.UserId] ~= nil
end

return SideService
