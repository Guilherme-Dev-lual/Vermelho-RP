--!nonstrict
--[[
	Enums — Vermelho RP
	Tabelas congeladas com os identificadores fixos do jogo. Qualquer Remote
	que recebe uma string do cliente deve validar contra estas tabelas antes de
	usar (é a primeira barreira contra cliente malicioso).
]]

local Enums = {}

-- Lado escolhido no spawn. Só pode ser escolhido uma vez por sessão.
Enums.Side = table.freeze({
	Civil = "Civil",
	Policia = "Policia",
	Faccao = "Faccao",
})

-- Ordem usada pela UI (SidePicker) e para validação rápida
Enums.SideList = table.freeze({
	Enums.Side.Civil,
	Enums.Side.Policia,
	Enums.Side.Faccao,
})

-- Nome do Team do Roblox para cada lado (criado por SideService)
Enums.SideTeamName = table.freeze({
	[Enums.Side.Civil] = "Civis",
	[Enums.Side.Policia] = "Polícia",
	[Enums.Side.Faccao] = "Facção",
})

-- Cor de cada lado (UI e TeamColor)
Enums.SideColor = table.freeze({
	[Enums.Side.Civil] = Color3.fromRGB(237, 237, 237),
	[Enums.Side.Policia] = Color3.fromRGB(38, 88, 208),
	[Enums.Side.Faccao] = Color3.fromRGB(200, 30, 30),
})

-- Atributo do mapa onde cada lado nasce
Enums.SideSpawnPoint = table.freeze({
	[Enums.Side.Civil] = "SpawnCivil",
	[Enums.Side.Policia] = "SpawnPolicia",
	[Enums.Side.Faccao] = "SpawnFaccao",
})

-- Empregos do MVP
Enums.JobId = table.freeze({
	Entregador = "Entregador",
	Mecanico = "Mecanico",
	Caixa = "Caixa",
})

Enums.JobList = table.freeze({
	Enums.JobId.Entregador,
	Enums.JobId.Mecanico,
	Enums.JobId.Caixa,
})

-- Veículos do MVP
Enums.VehicleId = table.freeze({
	Popular = "Popular",
	Esportivo = "Esportivo",
	Van = "Van",
})

Enums.VehicleList = table.freeze({
	Enums.VehicleId.Popular,
	Enums.VehicleId.Esportivo,
	Enums.VehicleId.Van,
})

-- Pontos de assalto do MVP
Enums.RobPointId = table.freeze({
	Banco = "Banco",
	Mercado = "Mercado",
	Joalheria = "Joalheria",
})

Enums.RobPointList = table.freeze({
	Enums.RobPointId.Banco,
	Enums.RobPointId.Mercado,
	Enums.RobPointId.Joalheria,
})

-- Helpers de validação -------------------------------------------------------

function Enums.isValidSide(value: any): boolean
	for _, side in ipairs(Enums.SideList) do
		if side == value then
			return true
		end
	end
	return false
end

-- Aceita JobId (mantido por compatibilidade com o nome antigo)
function Enums.isValidJob(value: any): boolean
	return value == Enums.JobId.Entregador
		or value == Enums.JobId.Mecanico
		or value == Enums.JobId.Caixa
end

function Enums.isValidVehicle(value: any): boolean
	return value == Enums.VehicleId.Popular
		or value == Enums.VehicleId.Esportivo
		or value == Enums.VehicleId.Van
end

function Enums.isValidRobPoint(value: any): boolean
	return value == Enums.RobPointId.Banco
		or value == Enums.RobPointId.Mercado
		or value == Enums.RobPointId.Joalheria
end

return table.freeze(Enums)
