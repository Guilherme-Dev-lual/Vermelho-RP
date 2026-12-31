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
	-- Comparação de versão no save: UpdateAsync lê o que está gravado e só
	-- sobrescreve se for mais antigo. Evita o "último save vence" quando dois
	-- servidores têm o mesmo jogador (reconexão rápida) e apagam o progresso.
	UseUpdateAsync = true,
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
		Aceleracao = 18, -- studs/s por segundo até a velocidade máxima
		Torque = 18000,
		Cor = Color3.fromRGB(200, 30, 30), -- vermelho da identidade
		Assentos = 2,
	},
	Esportivo = {
		Nome = "Vermelho GT",
		Descricao = "Rápido e caro. Para quem já subiu de patente.",
		Preco = 4500,
		Velocidade = 85,
		Aceleracao = 32, -- sobe mais rápido, é o esportivo
		Torque = 42000,
		Cor = Color3.fromRGB(150, 15, 15),
		Assentos = 2,
	},
	Van = {
		Nome = "Van de carga",
		Descricao = "Leva o time inteiro. Devagar, mas cabe todo mundo.",
		Preco = 3000,
		Velocidade = 38,
		Aceleracao = 12, -- pesada: demora a pegar velocidade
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
	-- Recolhimento automático: segundos que o carro fica sem ninguém sentado
	-- antes de ser destruído. Sem isso o carro ocupa a garagem para sempre.
	VidaUtilSegundos = 45,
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
-- Timeouts de infraestrutura (não são regra de jogo)
-- =========================================================
GameConfig.Timeouts = {
	RequestStateSegundos = 15, -- cliente espera o estado inicial do servidor
	DataLoadSegundos = 10, -- RequestState espera o Load do DataStore terminar
	BindToCloseSegundos = 25, -- teto para salvar todo mundo no shutdown
	RaycastMargemY = 10, -- folga acima do chão ao procurar onde nascer o carro
	RemoteWaitSegundos = 30, -- espera de um Remote existir no cliente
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
	-- Patio NA FRENTE da delegacia. Apontar para "Delegacia" colocava o preso
	-- DENTRO do predio (o POI Delegacia é o centro da construção). O mapa
	-- publica "Cadeia" explicitamente para resolver isso.
	Cadeia = { "Cadeia", "DelegaciaPorta" },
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
