
-- ===================== STUBS DO ROBLOX =====================
local __saved = {}
local __store = {
  GetAsync = function(_, k) return __saved[k] end,
  SetAsync = function(_, k, v) __saved[k] = v return true end,
}
local __players = {}
local __svc = {
  DataStoreService = { GetDataStore = function() return __store end },
  Players = setmetatable({ GetPlayers = function() return {} end }, {__index=function() return function() end end}),
  RunService = { IsServer = function() return true end, IsStudio = function() return false end },
  ReplicatedStorage = { WaitForChild = function(_, n) return {} end },
}
game = {
  GetService = function(_, n) if __svc[n] then return __svc[n] end error("servico nao stubado: "..n) end,
  BindToClose = function(_, f) __bindClose = f end,
}
function __bindClose() end

Vector3 = { new = function(x,y,z) return {X=x or 0,Y=y or 0,Z=z or 0,__t="Vector3"} end }
typeof = function(v) if type(v)=="table" and v.__t then return v.__t end return type(v) end
Color3 = { fromRGB = function(r,g,b) return {R=r,G=g,B=b,__t="Color3"} end }
UDim = { new = function(s,o) return {S=s,O=o} end }
Enum = setmetatable({}, {__index=function(t,k) return setmetatable({},{__index=function() return k end}) end})
workspace = { FindFirstChild = function() return nil end }
task = { wait = function(t) return t or 0 end, spawn = function(f, ...) f(...) end, delay = function(_, f) f() end }
local __warns = {}
warn = function(...) local t={...} local parts={} for i,v in ipairs(t) do parts[#parts+1]=tostring(v) end __warns[#__warns+1]=table.concat(parts," ") end

-- remote falso: registra o que o servidor mandou para o cliente
local __fire = {}
local function fakeRemote(name)
  return setmetatable({__name=name}, {
    __index = function(t, k)
      if k == "FireClient" then
        return function(_, player, a, b) __fire[#__fire+1] = {remote=name, a=a, b=b} end
      elseif k == "OnServerEvent" then
        return setmetatable({Connect=function() end}, {__index=function() return function() end end})
      elseif k == "Name" then return name
      else return function() end end
    end,
  })
end
local GameConfig = (function()
--!nonstrict
--[[
	GameConfig — Vermelho RP
	TODOS os números do jogo vivem aqui. Se aparecer um número de gameplay
	(preço, salário, tempo, velocidade, distância) em outro arquivo, é bug.

	Pontos do mapa: o Builder (agente 3) expõe as posições como ATRIBUTOS na
	Model `Workspace.Mapa` (ex.: Mapa:SetAttribute("Galpao", Vector3.new(...))).
	Se o atributo não existir, `GameConfig.getPoint` devolve a coordenada
	padrão da tabela `GameConfig.Points` abaixo — assim o jogo roda mesmo sem
	o mapa pronto (é assim que o Tester do agente 5 pode testar).
]]

local GameConfig = {}

-- =========================================================
-- DataStore — persistência
-- =========================================================
GameConfig.Data = {
	StoreName = "VermelhoRP_v1", -- nome do DataStore
	KeyPrefix = "player_", -- chave final = KeyPrefix .. UserId
	SchemaVersion = 1, -- versão do schema salvo (para migração futura)
	AutosaveSeconds = 120, -- autosave completo de todos os jogadores
	MaxRetries = 3, -- tentativas por operação de DataStore
	RetryBaseSeconds = 1, -- backoff: RetryBaseSeconds * 2^(tentativa-1)
	SaveThrottleSeconds = 6, -- intervalo mínimo entre dois saves do mesmo jogador
	-- O dado padrão é montado em DataService.defaultData() a partir de
	-- Money.StartCash / Rep.Start. Ver docs/04-arquitetura.md.
}

-- =========================================================
-- Jogador
-- =========================================================
GameConfig.Player = {
	WalkSpeed = 16, -- velocidade normal de caminhada
	JumpPower = 50,
}

-- =========================================================
-- Dinheiro e reputação
-- =========================================================
GameConfig.Money = {
	StartCash = 250, -- dinheiro inicial de quem entra pela primeira vez
	StartDirty = 0, -- dinheiro sujo inicial
	MaxCash = 1000000, -- teto de segurança contra overflow/exploit
}

GameConfig.Rep = {
	Start = 0,
	Max = 10000,
	PorEmprego = 2, -- reputação por trabalho concluído
	PorAssaltoEntregue = 4, -- reputação por levar o dinheiro sujo ao galpão
	PorPrisao = 5, -- reputação do policial por prender alguém
	PorAssaltoFeito = 1, -- reputação por roubar o ponto (mesmo sem entregar)
}

-- =========================================================
-- Empregos (MVP: 3)
-- =========================================================
-- Salario          = R$ pagos ao concluir
-- DuracaoSegundos  = tempo parado no ponto com barra de progresso (validado no servidor)
-- CooldownSegundos = espera antes de poder trabalhar de novo
-- Ponto            = nome do atributo em Workspace.Mapa (GameConfig.getPoint)
GameConfig.Jobs = {
	Entregador = {
		Nome = "Entregador",
		Descricao = "Fique na central e separe as encomendas.",
		Salario = 120,
		DuracaoSegundos = 60,
		CooldownSegundos = 20,
		Ponto = "JobEntregador",
	},
	Mecanico = {
		Nome = "Mecânico",
		Descricao = "Conserte os carros da oficina.",
		Salario = 160,
		DuracaoSegundos = 60,
		CooldownSegundos = 25,
		Ponto = "JobMecanico",
	},
	Caixa = {
		Nome = "Caixa de loja",
		Descricao = "Atenda o caixa do mercado.",
		Salario = 90,
		DuracaoSegundos = 60,
		CooldownSegundos = 15,
		Ponto = "JobCaixa",
	},
}

-- =========================================================
-- Veículos (MVP: 3)
-- =========================================================
-- Velocidade = studs/segundo no eixo do carro
-- Torque     = MotorMaxTorque do HingeConstraint das rodas
GameConfig.Vehicles = {
	Popular = {
		Nome = "Fusquinha",
		Descricao = "Barato, lento e não morre. O primeiro carro de todo mundo.",
		Preco = 600,
		Velocidade = 45,
		Torque = 18000,
		Cor = Color3.fromRGB(200, 30, 30), -- vermelho da identidade
		Assentos = 2,
	},
	Esportivo = {
		Nome = "Vermelho GT",
		Descricao = "Rápido e caro. Para quem já subiu de patente.",
		Preco = 4500,
		Velocidade = 85,
		Torque = 42000,
		Cor = Color3.fromRGB(150, 15, 15),
		Assentos = 2,
	},
	Van = {
		Nome = "Van de carga",
		Descricao = "Leva o time inteiro. Devagar, mas cabe todo mundo.",
		Preco = 3000,
		Velocidade = 38,
		Torque = 26000,
		Cor = Color3.fromRGB(237, 237, 237), -- branco sujo
		Assentos = 4,
	},
}

-- Geometria do carro montado por código (VehicleService)
GameConfig.VehicleModel = {
	ChassiSize = Vector3.new(5, 1, 10), -- largura, altura, comprimento
	ChassiCor = Color3.fromRGB(58, 58, 58), -- cinza asfalto
	RodaRaio = 1.6, -- raio da roda (studs) — usado no cálculo de velocidade angular
	RodaLargura = 1.1,
	RodaCor = Color3.fromRGB(25, 25, 25),
	CockpitSize = Vector3.new(4.4, 1.4, 4), -- cabine onde vai o VehicleSeat
	SeatSize = Vector3.new(2, 0.4, 2), -- tamanho do VehicleSeat
	DensidadeChassi = 0.7, -- CustomPhysicalProperties (leve = mais estável)
	DensidadeRoda = 1,
	FriccaoRoda = 1.2,
	ElasticidadeRoda = 0.1,
	-- Direção arcade (ver VehicleService.stepDrive)
	ForcaTracao = 60000, -- MaxForce do LinearVelocity de tração
	TorqueDirecao = 40000, -- MaxTorque do AngularVelocity de direção
	VelocidadeGuinadaGraus = 75, -- graus/segundo de guinada com esterço máximo
	VelocidadeMinimaDirecao = 4, -- abaixo disso o carro não esterça (parado)
	ZonaMortaControle = 0.08, -- abaixo disso o controle é considerado solto
	SpawnOffsetY = 3, -- altura extra ao nascer o carro (evita nascer no chão)
}

-- Despawn: o carro é removido quando o dono sai ou puxa outro.
GameConfig.VehicleSpawn = {
	Ponto = "Garagem", -- atributo do mapa
	RaioBusca = 30, -- procura o chão por raycast nesse raio
	Espacamento = 14, -- distância entre carros na garagem (eixo X)
	EspacamentoZ = 18, -- distância entre fileiras (eixo Z)
	Colunas = 3, -- carros por fileira
}


-- =========================================================
-- Assaltos (MVP: 3 pontos)
-- =========================================================
-- DinheiroSujo = valor que só pode ser convertido no galpão
-- Estrelas     = quanto sobe o procurado ao concluir
GameConfig.Rob = {
	DuracaoSegundos = 8, -- tempo parado no ponto para concluir o assalto
	CooldownSegundos = 90, -- cooldown por ponto (global, não por jogador)
	PontoEntrega = "Galpao", -- onde o dinheiro sujo vira dinheiro limpo
	Pontos = {
		Banco = {
			Nome = "Banco Vermelho",
			DinheiroSujo = 350,
			Estrelas = 3,
			Ponto = "RobBanco",
		},
		Mercado = {
			Nome = "Mercado da esquina",
			DinheiroSujo = 180,
			Estrelas = 2,
			Ponto = "RobMercado",
		},
		Joalheria = {
			Nome = "Joalheria Ouro",
			DinheiroSujo = 260,
			Estrelas = 3,
			Ponto = "RobJoalheria",
		},
	},
}

-- =========================================================
-- Procurado (wanted) — 1 a 5 estrelas
-- =========================================================
GameConfig.Wanted = {
	MaxEstrelas = 5,
	-- Segundos que uma estrela leva para cair (índice = estrela atual).
	-- 5 estrelas é o crime mais grave e demora mais para esfriar.
	SegundosPorEstrela = { 25, 40, 55, 75, 100 },
	TickSegundos = 1, -- frequência do relógio de queda
	DistanciaVistoPolicia = 120, -- policial mais perto que isso impede a queda
	EstrelasBloqueiamLoja = 4, -- 4+ estrelas: não compra carro nem trabalha
	EstrelasParaPrisao = 1, -- policial só algema com 1+ estrela
	-- Crimes avulsos (o assalto tem estrela própria em GameConfig.Rob.Pontos)
	Crimes = {
		Assalto = 3,
		DirigirSemCarteira = 1, -- reservado para produção
	},
}

-- =========================================================
-- Polícia
-- =========================================================
GameConfig.Police = {
	DistanciaAlgema = 12, -- studs — validado no servidor
	BonusPorEstrela = 150, -- R$ por estrela do preso
	CadeiaSegundos = 20, -- tempo preso antes de voltar ao spawn do lado
	VelocidadePreso = 0, -- WalkSpeed enquanto preso
	PontoCadeia = "Cadeia",
}

-- =========================================================
-- Distâncias de interação
-- =========================================================
GameConfig.Interaction = {
	DistanciaPonto = 14, -- prompt de emprego / assalto
	DistanciaEntrega = 18, -- galpão é maior
	DistanciaNpc = 14,
	AlturaPrompt = 2.5, -- altura do ProximityPrompt acima do ponto
}

-- =========================================================
-- UI — paleta e medidas (CONCEITO.md)
-- =========================================================
GameConfig.UI = {
	Vermelho = Color3.fromRGB(200, 30, 30), -- #C81E1E
	Asfalto = Color3.fromRGB(58, 58, 58), -- #3A3A3A
	BrancoSujo = Color3.fromRGB(237, 237, 237), -- #EDEDED
	VerdeNeon = Color3.fromRGB(38, 208, 124), -- #26D07C
	Fundo = Color3.fromRGB(17, 17, 17), -- #111
	FundoOpacidade = 0.85, -- 85%
	Fonte = Enum.Font.Gotham,
	FonteNegrito = Enum.Font.GothamBold,
	RaioCanto = UDim.new(0, 8), -- 8px
	ToastSegundos = 4, -- tempo que a notificação fica na tela
	ToastFadeSegundos = 0.25, -- animação de fade
	EstrelaCheia = "★",
	EstrelaVazia = "☆",
}

-- =========================================================
-- Pontos do mapa
-- =========================================================
--[[
	O Builder (agente 3) publica cada ponto de interesse como TRÊS atributos
	na Model `Workspace.Mapa`: `<Nome>X`, `<Nome>Y`, `<Nome>Z` (ver a seção
	"ATRIBUTOS" de BuildMap.server.lua). Ele NÃO publica Vector3.

	Esta tabela traduz o nome lógico do jogo (usado pelos serviços) para o
	nome do POI do mapa. `Aliases` é a primeira tentativa; se o mapa não tiver
	o atributo, cai no valor padrão abaixo (o jogo funciona sem o mapa).
]]
GameConfig.PointAliases = {
	Spawn = { "SpawnNeutro" },
	SpawnCivil = { "SpawnCivil" },
	SpawnPolicia = { "SpawnPolicia" },
	SpawnFaccao = { "SpawnFaccao" },
	Delegacia = { "DelegaciaPorta", "Delegacia" },
	Cadeia = { "Delegacia" }, -- preso fica no pátio da delegacia (sem cela no mapa)
	Galpao = { "GalpaoPortao", "Galpao" },
	Garagem = { "LojaCarros" },
	JobEntregador = { "EmpregoEntregador" },
	JobMecanico = { "EmpregoMecanico" },
	JobCaixa = { "EmpregoCaixa" },
	RobBanco = { "Assalto1" },
	RobMercado = { "Assalto2" },
	RobJoalheria = { "Assalto3" },
}

-- Valores de fallback (mapa de 1200x1200 centrado na origem, como o Builder)
GameConfig.Points = {
	Spawn = Vector3.new(0, 1, -40),
	SpawnCivil = Vector3.new(-36, 1, 6),
	SpawnPolicia = Vector3.new(36, 1, 6),
	SpawnFaccao = Vector3.new(0, 1, 40),
	Delegacia = Vector3.new(-420, 1, 358), -- porta da delegacia
	Cadeia = Vector3.new(-420, 1, 358), -- pátio da delegacia
	Galpao = Vector3.new(250, 1, 355), -- portão do galpão
	Garagem = Vector3.new(-150, 1, 352), -- pátio da loja de carros
	JobEntregador = Vector3.new(180, 1, 460),
	JobMecanico = Vector3.new(-150, 1, 360),
	JobCaixa = Vector3.new(-180, 1, -460),
	RobBanco = Vector3.new(-46, 1, 460),
	RobMercado = Vector3.new(120, 1, -440),
	RobJoalheria = Vector3.new(-400, 1, -440),
}


-- =========================================================
-- Resolução de pontos
-- =========================================================
-- Lê <nome>X/Y/Z do Mapa. Devolve nil se os três não existirem.
local function readMapPoint(map: Instance, name: string): Vector3?
	local ok, x = pcall(function()
		return map:GetAttribute(name .. "X")
	end)
	if not ok or type(x) ~= "number" then
		return nil
	end
	local y = map:GetAttribute(name .. "Y")
	local z = map:GetAttribute(name .. "Z")
	if type(y) ~= "number" or type(z) ~= "number" then
		return nil
	end
	return Vector3.new(x, y, z)
end

--[[
	Devolve um Vector3 para o nome de ponto lógico pedido.
	Ordem: alias no Mapa (atributos X/Y/Z) -> atributo Vector3 de mesmo nome
	-> BasePart com esse nome dentro do Mapa -> GameConfig.Points -> aviso.
]]
function GameConfig.getPoint(name: string): Vector3
	local map = workspace:FindFirstChild("Mapa")

	if map then
		-- 1) aliases: nome lógico -> POIs reais do Builder
		local aliases = GameConfig.PointAliases[name]
		if aliases then
			for _, poiName in ipairs(aliases) do
				local pos = readMapPoint(map, poiName)
				if pos then
					return pos
				end
			end
		end

		-- 2) atributo Vector3 com o próprio nome (mapa alternativo)
		local ok, value = pcall(function()
			return map:GetAttribute(name)
		end)
		if ok and typeof(value) == "Vector3" then
			return value
		end

		-- 3) Part solta com esse nome no mapa (última tentativa no mapa)
		local part = map:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			return part.Position
		end
	end

	local fallback = GameConfig.Points[name]
	if fallback then
		return fallback
	end

	warn(("[GameConfig] Ponto desconhecido: %s — usando o spawn."):format(tostring(name)))
	return GameConfig.Points.Spawn
end


-- Nome da chave do DataStore de um jogador
function GameConfig.getDataKey(userId: number): string
	return GameConfig.Data.KeyPrefix .. tostring(userId)
end

return table.freeze(GameConfig)

end)()
local Enums = (function()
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

end)()
local Util = (function()
--!nonstrict
--[[
	Util — Vermelho RP
	Formatação e matemática auxiliar. Nada de regra de jogo aqui: só texto e
	números (regra do GameConfig continua valendo).
]]

local Util = {}

-- R$ 1.234 / R$ 1.234.567
function Util.formatMoney(value: number): string
	local n = math.floor(tonumber(value) or 0)
	local negative = n < 0
	n = math.abs(n)

	local s = tostring(n)
	local out = ""
	local count = 0
	for i = #s, 1, -1 do
		out = s:sub(i, i) .. out
		count += 1
		if count % 3 == 0 and i > 1 then
			out = "." .. out
		end
	end

	return (negative and "-R$ " or "R$ ") .. out
end

-- 01:05 / 12:34 / 1:02:03
function Util.formatTime(seconds: number): string
	local total = math.max(0, math.floor(tonumber(seconds) or 0))
	local h = math.floor(total / 3600)
	local m = math.floor((total % 3600) / 60)
	local s = total % 60

	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%02d:%02d", m, s)
end

-- 1,4 km / 320 m
function Util.formatDistance(studs: number): string
	local value = math.max(0, tonumber(studs) or 0)
	if value >= 1000 then
		return string.format("%.1f km", value / 1000)
	end
	return string.format("%d m", math.floor(value))
end

-- Estrelas de procurado: "★★★☆☆"
function Util.formatStars(stars: number, max: number, full: string, empty: string): string
	local s = math.clamp(math.floor(tonumber(stars) or 0), 0, max)
	local parts = {}
	for i = 1, max do
		table.insert(parts, i <= s and full or empty)
	end
	return table.concat(parts)
end

function Util.clamp(value: number, min: number, max: number): number
	return math.clamp(tonumber(value) or min, min, max)
end

function Util.round(value: number): number
	return math.floor((tonumber(value) or 0) + 0.5)
end

-- Distância horizontal (ignora Y) entre duas posições — mais justo para
-- checar se o jogador está "no ponto" (ele pode estar no telhado ou no chão).
function Util.distance2D(a: Vector3, b: Vector3): number
	return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

-- Trunca uma string para caber na UI
function Util.truncate(text: string, maxChars: number): string
	if #text <= maxChars then
		return text
	end
	return text:sub(1, maxChars - 1) .. "…"
end

return table.freeze(Util)

end)()

Remotes = {}
function Remotes.init() return nil end
function Remotes.get(name) return fakeRemote(name) end
function Remotes.waitFor(name) return fakeRemote(name) end
function Remotes.listNames() return "" end
--!nonstrict
--[[
	DataService — Vermelho RP
	Dono único do dado do jogador (dinheiro, reputação, procurado, lado, garagem).

	Regras:
	* Sessão em memória: depois de carregado, o jogo lê/escreve da tabela em
	  memória. O DataStore só é tocado em carregar/salvar.
	* pcall + retry com backoff em toda chamada de DataStore.
	* Se o DataStore falhar no load, o jogador entra com o dado padrão e o
	  servidor avisa no log. Jogador NUNCA é barrado por falha de storage.
	* Save é serializado por jogador (nunca dois saves simultâneos do mesmo
	  jogador) e tem throttle para não estourar o limite do DataStore.

	Este módulo é o ÚNICO que escreve em `data.money` / `data.rep` / etc. Os
	outros serviços chamam os métodos daqui.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = GameConfig
local Remotes = Remotes
local Util = Util

local DataService = (function()
local DataService = {}

local store: DataStore? = nil
local sessions: { [number]: any } = {}
local saving: { [number]: boolean } = {}
local lastSaveAt: { [number]: number } = {}

-- =========================================================
-- Criação segura do DataStore
-- =========================================================
local function getStore(): DataStore?
	if store then
		return store
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.Data.StoreName)
	end)
	if not ok then
		warn("[DataService] DataStore indisponível: " .. tostring(result))
		return nil
	end
	store = result
	return store
end

-- =========================================================
-- Dado padrão
-- =========================================================
local function defaultData(): any
	return {
		version = GameConfig.Data.SchemaVersion,
		money = GameConfig.Money.StartCash,
		rep = GameConfig.Rep.Start,
		wanted = 0,
		side = nil, -- escolhido a cada sessão (persistir lado é opção de produção)
		dirty = GameConfig.Money.StartDirty, -- dinheiro sujo ainda não entregue
		garage = {}, -- lista de VehicleId comprados
		activeVehicle = nil, -- VehicleId que estava puxado ao sair
		jobCooldowns = {}, -- JobId -> os.time() do fim do cooldown
	}
end

-- Garante que o que veio do DataStore tem todos os campos e tipos certos.
-- Dado corrompido NUNCA derruba o jogador: o campo volta ao padrão.
local function sanitize(saved: any): any
	local data = defaultData()
	if typeof(saved) ~= "table" then
		return data
	end

	if type(saved.money) == "number" then
		data.money = Util.clamp(saved.money, 0, GameConfig.Money.MaxCash)
	end
	if type(saved.rep) == "number" then
		data.rep = Util.clamp(saved.rep, 0, GameConfig.Rep.Max)
	end
	if type(saved.dirty) == "number" then
		data.dirty = math.max(0, saved.dirty)
	end
	if type(saved.garage) == "table" then
		for _, id in ipairs(saved.garage) do
			if type(id) == "string" then
				table.insert(data.garage, id)
			end
		end
	end
	if type(saved.activeVehicle) == "string" then
		data.activeVehicle = saved.activeVehicle
	end
	if type(saved.jobCooldowns) == "table" then
		for id, stamp in pairs(saved.jobCooldowns) do
			if type(id) == "string" and type(stamp) == "number" then
				data.jobCooldowns[id] = stamp
			end
		end
	end

	return data
end

-- =========================================================
-- Retry com backoff
-- =========================================================
local function withRetry(label: string, fn: () -> any): (boolean, any)
	local attempts = GameConfig.Data.MaxRetries
	local lastErr = nil

	for attempt = 1, attempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		if attempt < attempts then
			local backoff = GameConfig.Data.RetryBaseSeconds * (2 ^ (attempt - 1))
			warn(("[DataService] %s falhou (tentativa %d/%d): %s — retry em %ds")
				:format(label, attempt, attempts, tostring(result), backoff))
			task.wait(backoff)
		end
	end

	return false, lastErr
end

-- =========================================================
-- Carregar / salvar
-- =========================================================
--[[
	Carrega o dado do jogador para a memória. Sempre devolve uma sessão válida;
	se o storage falhar, devolve o dado padrão e marca `defaulted = true`.
]]
function DataService.Load(player: Player): any
	local userId = player.UserId
	local existing = sessions[userId]
	if existing then
		return existing
	end

	local ds = getStore()
	local data = nil
	local defaulted = false

	if ds then
		local ok, result = withRetry(("Load(%d)"):format(userId), function()
			return ds:GetAsync(GameConfig.getDataKey(userId))
		end)
		if ok then
			data = sanitize(result)
		else
			defaulted = true
			warn(("[DataService] Load falhou para %s (%d) — entrando com dado padrão. %s")
				:format(player.Name, userId, tostring(result)))
		end
	else
		defaulted = true
		warn(("[DataService] Sem DataStore — %s joga com dado padrão nesta sessão."):format(player.Name))
	end

	if not data then
		data = defaultData()
		defaulted = true
	end

	local session = {
		data = data,
		player = player,
		loadedAt = os.time(),
		defaulted = defaulted, -- sessão sem persistência real (só log/aviso)
	}
	sessions[userId] = session

	return session
end

--[[
	Salva um jogador. `force` ignora o throttle (usar no PlayerRemoving/BindToClose).
	Retorna true se gravou de verdade.
]]
function DataService.Save(player: Player, force: boolean?): boolean
	local session = sessions[player.UserId]
	if not session then
		return false
	end

	-- Sessão que entrou com dado padrão por falha de storage NUNCA salva,
	-- nem com force. Gravar o padrão apagaria o progresso real que ainda
	-- está no DataStore. A sessão simplesmente perde o que jogou agora.
	if session.defaulted then
		warn(("[DataService] %s está com dado padrão; save ignorado (proteção de progresso)."):format(player.Name))
		return false
	end

	-- Serializa: nunca dois saves do mesmo jogador ao mesmo tempo
	if saving[player.UserId] then
		return false
	end

	-- Throttle: saves do mesmo jogador respeitam um intervalo mínimo
	local now = os.clock()
	if not force then
		local last = lastSaveAt[player.UserId] or 0
		if (now - last) < GameConfig.Data.SaveThrottleSeconds then
			return false
		end
	end

	local ds = getStore()
	if not ds then
		return false
	end

	saving[player.UserId] = true
	local ok = withRetry(("Save(%d)"):format(player.UserId), function()
		ds:SetAsync(GameConfig.getDataKey(player.UserId), session.data)
		return true
	end)
	saving[player.UserId] = nil
	lastSaveAt[player.UserId] = os.clock()

	if not ok then
		warn(("[DataService] Save falhou para %s (%d)."):format(player.Name, player.UserId))
	end

	return ok == true
end

-- Remove a sessão da memória (chamar DEPOIS do save final)
function DataService.Release(player: Player)
	local userId = player.UserId
	sessions[userId] = nil
	saving[userId] = nil
	lastSaveAt[userId] = nil
end

-- =========================================================
-- Leitura
-- =========================================================
--[[
	Devolve a tabela de dado do jogador (referência viva — não copie).
	Devolve nil se ainda não carregou.
]]
function DataService.Get(player: Player): any?
	local session = sessions[player.UserId]
	return session and session.data or nil
end

function DataService.IsLoaded(player: Player): boolean
	return sessions[player.UserId] ~= nil
end

--[[
	Espera o dado do jogador carregar (o Load do DataStore cede a thread, então
	um remote pode chegar antes do Load terminar). Todo handler de remote deve
	chamar isto antes de ler o dado — devolve nil se estourar o timeout.
]]
function DataService.WaitFor(player: Player, timeout: number?): any?
	local deadline = os.clock() + (timeout or 10)
	while os.clock() < deadline do
		local session = sessions[player.UserId]
		if session then
			return session.data
		end
		if not player.Parent then
			return nil
		end
		task.wait(0.1)
	end
	warn(("[DataService] Timeout esperando o dado de %s."):format(player.Name))
	return nil
end

-- =========================================================
-- Sincronização cliente <- servidor
-- =========================================================
--[[
	Manda o estado inteiro para o cliente. O cliente NUNCA calcula nada: só
	desenha o que chega aqui.
]]
function DataService.Sync(player: Player)
	local data = DataService.Get(player)
	if not data then
		return
	end

	Remotes.get("MoneyChanged"):FireClient(player, {
		money = data.money,
		dirty = data.dirty,
		rep = data.rep,
		garage = data.garage,
		activeVehicle = data.activeVehicle,
	})

	Remotes.get("WantedChanged"):FireClient(player, data.wanted)
end

-- =========================================================
-- Mutadores (única porta de escrita)
-- =========================================================
--[[
	Soma dinheiro. `amount` negativo NÃO é aceito aqui (use SpendMoney).
	Devolve o novo saldo, ou nil se não carregou.
]]
function DataService.AddMoney(player: Player, amount: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return data.money
	end

	data.money = Util.clamp(data.money + amount, 0, GameConfig.Money.MaxCash)
	DataService.Sync(player)
	return data.money
end

--[[
	Tenta gastar. Valida saldo NO SERVIDOR (o cliente pode pedir qualquer coisa,
	aqui é onde a compra é aceita ou negada).
	Devolve true se gastou, false se não tinha dinheiro.
]]
function DataService.SpendMoney(player: Player, amount: number): boolean
	local data = DataService.Get(player)
	if not data then
		return false
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return false
	end
	if data.money < amount then
		return false
	end

	data.money -= amount
	DataService.Sync(player)
	return true
end

-- Dinheiro sujo: acumula e só vira dinheiro limpo no galpão (RobService)
function DataService.AddDirty(player: Player, amount: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return data.dirty
	end
	data.dirty = math.clamp(data.dirty + amount, 0, GameConfig.Money.MaxCash)
	DataService.Sync(player)
	return data.dirty
end

--[[
	Converte dinheiro sujo em limpo. `amount` nil = tudo.
	Devolve quanto foi convertido.
]]
function DataService.DeliverDirty(player: Player, amount: number?): number
	local data = DataService.Get(player)
	if not data then
		return 0
	end

	local value = amount and math.floor(amount) or data.dirty
	value = math.clamp(value, 0, data.dirty)
	if value <= 0 then
		return 0
	end

	data.dirty -= value
	data.money = Util.clamp(data.money + value, 0, GameConfig.Money.MaxCash)
	DataService.Sync(player)
	return value
end

function DataService.AddRep(player: Player, amount: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount == 0 then
		return data.rep
	end
	data.rep = Util.clamp(data.rep + amount, 0, GameConfig.Rep.Max)
	DataService.Sync(player)
	return data.rep
end

--[[
	Define as estrelas de procurado (0..MaxEstrelas). O clamp é aqui porque
	WantedService e PoliceService também chamam este método.
]]
function DataService.SetWanted(player: Player, stars: number): number?
	local data = DataService.Get(player)
	if not data then
		return nil
	end
	stars = Util.clamp(math.floor(tonumber(stars) or 0), 0, GameConfig.Wanted.MaxEstrelas)

	if data.wanted ~= stars then
		data.wanted = stars
		-- Espelha no Player para o cliente dos OUTROS jogadores conseguirem
		-- ver quem está procurado (PoliceClient). Atributo é público, então
		-- só carrega a estrela — nada de dinheiro ou outro dado sensível.
		player:SetAttribute("Procurado", stars)
		Remotes.get("WantedChanged"):FireClient(player, stars)
	end

	return data.wanted
end

function DataService.GetWanted(player: Player): number
	local data = DataService.Get(player)
	return data and data.wanted or 0
end

-- =========================================================
-- Notificação genérica
-- =========================================================
--[[
	Avisa o cliente. `kind` = "info" | "good" | "bad". Usado por todos os serviços.
]]
function DataService.Notify(player: Player, text: string, kind: string?)
	if not player.Parent then
		return
	end
	Remotes.get("Notify"):FireClient(player, text, kind or "info")
end

-- =========================================================
-- Autosave
-- =========================================================
local autosaveThread: thread? = nil

function DataService.StartAutosave()
	if autosaveThread then
		return
	end

	autosaveThread = task.spawn(function()
		while true do
			task.wait(GameConfig.Data.AutosaveSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				if DataService.IsLoaded(player) then
					DataService.Save(player, false)
				end
			end
		end
	end)
end

-- =========================================================
-- BindToClose — salva todo mundo quando o servidor fecha
-- =========================================================
function DataService.BindClose()
	game:BindToClose(function()
		-- Em Studio o shutdown é imediato; salvamos mesmo assim.
		local pending = 0
		for _, player in ipairs(Players:GetPlayers()) do
			if DataService.IsLoaded(player) then
				pending += 1
				task.spawn(function()
					DataService.Save(player, true)
					pending -= 1
				end)
			end
		end

		-- Espera no máximo 25s (o Roblox mata o servidor em 30s)
		local waited = 0
		while pending > 0 and waited < 25 do
			task.wait(0.2)
			waited += 0.2
		end

		if not RunService:IsStudio() then
			print(("[DataService] BindToClose: %d jogadores salvos."):format(waited >= 25 and 0 or pending))
		end
	end)
end

return DataService
end)()
-- ===================== TESTES =====================
print("=== 1. dado padrao de quem entra pela primeira vez ===")
local function mkplayer(id, name) return { UserId=id, Name=name, Parent={}, Character=nil, SetAttribute=function() end } end
local player = mkplayer(111, "Teste")
local s = DataService.Load(player)
print(string.format("  money=%d rep=%d wanted=%d dirty=%d garage=%d defaulted=%s",
  s.data.money, s.data.rep, s.data.wanted, s.data.dirty, #s.data.garage, tostring(s.defaulted)))
assert(s.data.money == 250, "dinheiro inicial errado")
assert(s.data.garage and #s.data.garage == 0, "garagem deveria estar vazia")

print("=== 2. AddMoney / SpendMoney ===")
print("  AddMoney(+500)   ->", DataService.AddMoney(player, 500))
print("  SpendMoney(200)  ->", DataService.SpendMoney(player, 200))
print("  SpendMoney(9999) ->", DataService.SpendMoney(player, 9999), "(deve ser false: sem saldo)")
print("  AddMoney(-100)   ->", DataService.AddMoney(player, -100), "(negativo ignorado)")
print("  AddMoney(0)      ->", DataService.AddMoney(player, 0))
print("  AddMoney('abc')  ->", DataService.AddMoney(player, "abc"))
print("  saldo final      ->", DataService.Get(player).money)
assert(DataService.Get(player).money == 550, "saldo final deveria ser 550")

print("=== 3. teto de dinheiro (clamp) ===")
DataService.AddMoney(player, 99999999)
print("  saldo apos +99999999 ->", DataService.Get(player).money, "(teto =", GameConfig.Money.MaxCash, ")")
assert(DataService.Get(player).money == GameConfig.Money.MaxCash, "clamp do teto falhou")

print("=== 4. dinheiro sujo ===")
local p2 = mkplayer(222, "Ladrao")
DataService.Load(p2)
print("  AddDirty(350)     ->", DataService.AddDirty(p2, 350))
print("  dinheiro limpo    ->", DataService.Get(p2).money, "(nao muda com sujo)")
print("  DeliverDirty(tudo)->", DataService.DeliverDirty(p2, nil))
print("  sujo depois       ->", DataService.Get(p2).dirty)
print("  limpo depois      ->", DataService.Get(p2).money)
assert(DataService.Get(p2).dirty == 0 and DataService.Get(p2).money == 600, "entrega errada")

print("=== 5. procurado: clamp 0..5 ===")
DataService.SetWanted(p2, 3)
print("  SetWanted(3) ->", DataService.GetWanted(p2))
DataService.SetWanted(p2, 99)
print("  SetWanted(99)->", DataService.GetWanted(p2), "(clamp 5)")
DataService.SetWanted(p2, -7)
print("  SetWanted(-7)->", DataService.GetWanted(p2), "(clamp 0)")

print("=== 6. reputacao: clamp ===")
DataService.AddRep(p2, 4)
print("  AddRep(4)        ->", DataService.Get(p2).rep)
DataService.AddRep(p2, 999999)
print("  AddRep(999999)   ->", DataService.Get(p2).rep, "(teto =", GameConfig.Rep.Max, ")")

print("=== 7. save/load: o dado volta igual ===")
DataService.Get(p2).garage = {"Popular","Van"}
DataService.Get(p2).money = 1234
DataService.Get(p2).rep = 42
DataService.Get(p2).dirty = 77
DataService.Get(p2).activeVehicle = "Van"
local ok = DataService.Save(p2, true)
print("  Save(force) ->", ok)
print("  chave gravada:", GameConfig.getDataKey(222))
DataService.Release(p2)

local p3 = mkplayer(222, "Ladrao")
local s3 = DataService.Load(p3)
print(string.format("  recarregado: money=%d rep=%d dirty=%d garage=%s active=%s",
  s3.data.money, s3.data.rep, s3.data.dirty, table.concat(s3.data.garage,","), tostring(s3.data.activeVehicle)))
assert(s3.data.money == 1234 and s3.data.rep == 42 and s3.data.dirty == 77)
assert(#s3.data.garage == 2 and s3.data.garage[1] == "Popular")
assert(s3.data.activeVehicle == "Van")

print("=== 8. dado corrompido nao derruba ===")
__saved[GameConfig.getDataKey(333)] = "isto nao e uma tabela"
local p4 = mkplayer(333, "Corrompido")
local s4 = DataService.Load(p4)
print("  carregou com money =", s4.data.money, " garage tipo =", type(s4.data.garage))
assert(s4.data.money == 250 and type(s4.data.garage) == "table")

print("=== 9. campo com tipo errado volta ao padrao ===")
__saved[GameConfig.getDataKey(444)] = { money = "muito", rep = {}, garage = {1, 2, "Popular", false}, activeVehicle = 42 }
local p5 = mkplayer(444, "Meio")
local s5 = DataService.Load(p5)
print(string.format("  money=%s rep=%s garage=%s active=%s",
  tostring(s5.data.money), tostring(s5.data.rep), table.concat(s5.data.garage,","), tostring(s5.data.activeVehicle)))
assert(s5.data.money == 250, "money invalido deveria voltar ao padrao")
assert(#s5.data.garage == 1 and s5.data.garage[1] == "Popular", "garage deveria filtrar lixo")
assert(s5.data.activeVehicle == nil)

print("=== 10. sessao defaulted NUNCA salva (protege progresso) ===")
local __goodGet = __store.GetAsync
__store.GetAsync = function() error("timeout no datastore") end
local p6 = mkplayer(555, "SemStorage")
local s6 = DataService.Load(p6)
print("  defaulted =", s6.defaulted)
assert(s6.defaulted == true)
DataService.AddMoney(p6, 5000)
local savedOk = DataService.Save(p6, true)
print("  Save(force) numa sessao defaulted ->", savedOk, "(esperado false)")
assert(savedOk == false, "sessao defaulted nao pode salvar")
__store.GetAsync = __goodGet

print("=== 11. pagamento de emprego: valores do GameConfig ===")
for _, jobId in ipairs({"Entregador","Mecanico","Caixa"}) do
  local c = GameConfig.Jobs[jobId]
  print(string.format("  %-10s salario=%d duracao=%ds cooldown=%ds ponto=%s",
    jobId, c.Salario, c.DuracaoSegundos, c.CooldownSegundos, c.Ponto))
end

print("=== 12. precos de veiculo ===")
for _, vid in ipairs({"Popular","Esportivo","Van"}) do
  local v = GameConfig.Vehicles[vid]
  print(string.format("  %-10s preco=%d vel=%d assentos=%d", vid, v.Preco, v.Velocidade, v.Assentos))
end

print("=== 13. economia: quanto tempo para comprar cada carro? ===")
local melhorSalario = math.max(GameConfig.Jobs.Entregador.Salario, GameConfig.Jobs.Mecanico.Salario, GameConfig.Jobs.Caixa.Salario)
local ciclo = GameConfig.Jobs.Mecanico.DuracaoSegundos + GameConfig.Jobs.Mecanico.CooldownSegundos
for _, vid in ipairs({"Popular","Esportivo","Van"}) do
  local v = GameConfig.Vehicles[vid]
  local n = math.ceil(v.Preco / GameConfig.Jobs.Mecanico.Salario)
  print(string.format("  %-10s %d trabalhos de mecanico = %ds (%.1f min)",
    vid, n, n * ciclo, n * ciclo / 60))
end

print("=== 14. procurado: tempo para esfriar de 5 estrelas ===")
local total = 0
for i = 5, 1, -1 do total = total + GameConfig.Wanted.SegundosPorEstrela[i] end
print(string.format("  5 -> 0 estrelas = %ds (%.1f min)", total, total / 60))

print("=== 15. mensagens que o servidor mandou ao cliente ===")
print("  total de FireClient:", #__fire)
local tipos = {}
for _, f in ipairs(__fire) do tipos[f.remote] = (tipos[f.remote] or 0) + 1 end
for k, v in pairs(tipos) do print(string.format("  %-14s %d", k, v)) end

print("")
print("TODOS OS TESTES PASSARAM")
