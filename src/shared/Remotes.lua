--!nonstrict
--[[
	Remotes — Vermelho RP
	Cria (idempotente) todos os RemoteEvent/RemoteFunction em
	ReplicatedStorage/Remotes. Roda no servidor (bootstrap) e no cliente
	(espera os remotes aparecerem).

	Nunca use `Instance.new("RemoteEvent")` solto em outro arquivo: se o nome
	não estiver na tabela REMOTES abaixo, ele não existe no jogo.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local IS_SERVER = RunService:IsServer()

-- Teto de espera de um remote aparecer. Não é regra de jogo: é tolerância de
-- boot (o servidor cria os remotes em Remotes.init(), antes de qualquer uso).
local DEFAULT_TIMEOUT = 30

-- Nome -> classe. Ordem de criação fixa e documentada em docs/04-arquitetura.md.
local REMOTES: { [string]: string } = {
	-- função: cliente pergunta o estado dele ao entrar
	RequestState = "RemoteFunction",
	-- evento: estado sincronizado (dinheiro, rep, estrelas, lado, carro ativo)
	MoneyChanged = "RemoteEvent",
	WantedChanged = "RemoteEvent",
	Notify = "RemoteEvent",
	-- lado
	ChooseSide = "RemoteEvent",
	-- empregos
	RequestJob = "RemoteEvent",
	JobProgress = "RemoteEvent",
	-- veículos
	BuyVehicle = "RemoteEvent",
	SpawnVehicle = "RemoteEvent",
	-- assaltos
	RequestRob = "RemoteEvent",
	DeliverRob = "RemoteEvent",
	-- polícia
	ArrestPlayer = "RemoteEvent",
}

local FOLDER_NAME = "Remotes"

--[[
	Garante a pasta Remotes e devolve todos os remotes prontos.
	Seguro para chamar várias vezes e em ambos os lados.
]]
function Remotes.init(): Folder
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		if IS_SERVER then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		else
			-- cliente espera o servidor criar (com timeout de cortesia)
			folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, DEFAULT_TIMEOUT) -- 30s: teto de cortesia
			if not folder then
				error("[Remotes] Pasta 'Remotes' não apareceu em 30s. O servidor rodou init.server.lua?")
			end
		end
	end

	for name, className in pairs(REMOTES) do
		local existing = folder:FindFirstChild(name)
		if not existing then
			if not IS_SERVER then
				continue -- cliente não cria, só espera
			end
			local remote = Instance.new(className)
			remote.Name = name
			remote.Parent = folder
		elseif existing.ClassName ~= className then
			warn(("[Remotes] %s existe como %s, esperado %s."):format(name, existing.ClassName, className))
		end
	end

	return folder :: Folder
end

--[[
	Devolve o remote pelo nome. Erro claro se não existir (pega typo cedo).
]]
function Remotes.get(name: string): Instance
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		error(("[Remotes] Pasta 'Remotes' não existe ainda. Chame Remotes.init() antes (pediu: %s)."):format(name))
	end

	local remote = folder:FindFirstChild(name)
	if not remote then
		error(("[Remotes] Remote '%s' não existe. Nomes válidos: %s"):format(name, Remotes.listNames()))
	end

	return remote
end

--[[
	Igual a get, mas espera o remote existir (use no cliente, no topo do script).
]]
function Remotes.waitFor(name: string, timeout: number?): Instance
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, timeout or DEFAULT_TIMEOUT)
		if not folder then
			error(("[Remotes] Pasta 'Remotes' não apareceu. Pediu: %s"):format(name))
		end
	end

	local remote = folder:WaitForChild(name, timeout or DEFAULT_TIMEOUT)
	if not remote then
		error(("[Remotes] Remote '%s' não apareceu. Nomes válidos: %s"):format(name, Remotes.listNames()))
	end

	return remote
end

-- Lista ordenada dos nomes (para mensagens de erro e documentação)
function Remotes.listNames(): string
	local names = {}
	for name in pairs(REMOTES) do
		table.insert(names, name)
	end
	table.sort(names)
	return table.concat(names, ", ")
end

return Remotes
