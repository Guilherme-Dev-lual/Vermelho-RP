--!nonstrict
--[[
	SharedState — Vermelho RP
	Pequeno cache do estado do jogador no CLIENTE.

	Por que existe: cinco scripts de cliente precisam saber o mesmo (dinheiro,
	garagem, lado, estrelas). Se cada um chamasse RequestState por conta
	própria seriam cinco InvokeServer em sequência, cada um segurando a thread
	do servidor — e os clientes começariam com UI vazia.

	Aqui: o primeiro pedido dispara, os outros esperam a mesma resposta.
	O servidor continua sendo a única fonte de verdade; isto é só cache.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local SharedState = {}

local cache: any? = nil
local requesting = false

local function fetch()
	requesting = true
	local ok, result = pcall(function()
		return Remotes.waitFor("RequestState"):InvokeServer()
	end)
	requesting = false

	if ok and type(result) == "table" then
		cache = result
	else
		warn("[SharedState] RequestState não devolveu tabela (servidor ainda subindo?)")
	end
end

--[[
	Devolve o estado inicial (cacheado). Espera até `timeout` segundos.
	Devolve nil se o servidor não responder nesse tempo.
]]
function SharedState.get(timeout: number?): any?
	if cache then
		return cache
	end

	local deadline = os.clock() + (timeout or 15)
	local lastAttempt = 0

	while not cache and os.clock() < deadline do
		-- Tenta de novo a cada 1s: o servidor pode não ter ligado ainda o
		-- OnServerInvoke do RequestState quando o cliente entra.
		if not requesting and (os.clock() - lastAttempt) >= 1 then
			lastAttempt = os.clock()
			task.spawn(fetch)
		end
		task.wait(0.1)
	end

	return cache
end

--[[
	Atualiza pedaços do cache quando chega MoneyChanged / WantedChanged,
	para que um /lado ou uma reabertura de loja já mostre o valor certo.
]]
function SharedState.applyMoney(payload: any)
	if not cache or type(payload) ~= "table" then
		return
	end
	if type(payload.money) == "number" then
		cache.money = payload.money
	end
	if type(payload.dirty) == "number" then
		cache.dirty = payload.dirty
	end
	if type(payload.rep) == "number" then
		cache.rep = payload.rep
	end
	if type(payload.garage) == "table" then
		cache.garage = payload.garage
	end
	if type(payload.activeVehicle) == "string" then
		cache.activeVehicle = payload.activeVehicle
	end
end

function SharedState.applyWanted(stars: any)
	if cache and type(stars) == "number" then
		cache.wanted = stars
	end
end

function SharedState.setSide(side: any)
	if cache and type(side) == "string" then
		cache.side = side
	end
end

return SharedState
