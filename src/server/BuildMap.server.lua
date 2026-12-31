--!nonstrict
-- =====================================================================================
--  BuildMap.server.lua  —  Vermelho RP
--  Constroi a cidade inteira por codigo (builder procedural).  Agente 3 (Builder).
--
--  COMO FUNCIONA
--    Um Script no ServerScriptService. Quando o jogo roda, o servidor apaga o que existir
--    em Workspace/Mapa e constroi a cidade de 1200 x 1200 studs do zero.
--    Arquivo idempotente: rodar duas vezes nao duplica nada (o container e apagado antes).
--
--  CONVENCOES
--    * plot(x, z, y) converte coordenada do mundo em Vector3 pronto para Part.
--    * Eixo X: cresce para a direita.  Eixo Z: cresce para o "sul" do mapa.
--    * Y: rua em 0, calcada em 1, predios de 20 a 60 studs.
--    * Toda geometria nasce Ancorada. Sem Union, sem MeshPart no MVP.
--    * PartCount fica abaixo de CONFIG.MAX_PARTS (4000). Onde da para economizar,
--      o comentario diz "ECONOMIA:".
-- =====================================================================================

-- ==== 1. CONFIG (consulta obrigatoria do Agente 4 e do Agente 5) ====
-- Todas as medidas do mapa. Se mudar um numero aqui, mude tambem docs/03-planta-do-mapa.md.
local CONFIG = {
	MAP_SIZE       = 1200, -- lado do terreno em studs
	MARGIN         = 60,   -- faixa de grama/calcada entre o muro e a primeira quadra
	SIDEWALK       = 8,    -- largura da calcada (e altura do meio-fio)
	AVENUE_WIDTH   = 40,   -- avenida principal (norte-sul, em X = 0)
	STREET_WIDTH   = 26,   -- ruas internas (leste-oeste)

	ROAD_Y         = 0,    -- altura do asfalto (nao usado em calculo; so documentacao)
	SIDEWALK_Y     = 1,    -- altura da calcada (topo)
	BUILDING_Y     = 1,    -- predios nascem em cima da calcada
	BUILDING_MIN_H = 20,   -- altura minima de predio
	BUILDING_MAX_H = 60,   -- altura maxima de predio
	HOUSE_H        = 12,   -- altura da parede das casas
	BOUNDARY_H     = 14,   -- altura do muro do perimetro

	SEED           = 20261230, -- semente do Random: o mapa sai sempre igual
	MAX_PARTS      = 4000,     -- teto de Parts do BRIEF
}

-- Derivados (saem da conta acima; nao mexer)
CONFIG.HALF   = CONFIG.MAP_SIZE / 2
-- 512: largura de uma quadra oeste/leste (2 colunas de quadra, 1 avenida, 2 calcadas, 2 margens)
CONFIG.PLOT_X = (CONFIG.MAP_SIZE - 2 * CONFIG.MARGIN - CONFIG.AVENUE_WIDTH - 2 * CONFIG.SIDEWALK) / 2
-- 332: profundidade de uma linha de quadra (3 linhas, 2 ruas internas, 4 calcadas, 2 margens)
CONFIG.PLOT_Z = (CONFIG.MAP_SIZE - 2 * CONFIG.MARGIN - 2 * (CONFIG.STREET_WIDTH + 2 * CONFIG.SIDEWALK)) / 3
-- Z do eixo das 2 ruas internas (+/- 187 com os valores padrao). Usado em varias secoes.
CONFIG.Z_RUAS = {
	-(CONFIG.PLOT_Z / 2 + CONFIG.STREET_WIDTH / 2 + CONFIG.SIDEWALK),
	(CONFIG.PLOT_Z / 2 + CONFIG.STREET_WIDTH / 2 + CONFIG.SIDEWALK),
}

-- ==== 2. PALETA (CONCEITO.md — nao invente cor) ====
local function hex(s)
	return Color3.fromRGB(tonumber(s:sub(2, 3), 16), tonumber(s:sub(4, 5), 16), tonumber(s:sub(6, 7), 16))
end

local COR = {
	vermelho = hex("#C81E1E"), -- identidade (faccao, telhado, placa)
	terra    = hex("#7A1414"), -- baseplate (vermelho escurecido)
	asfalto  = hex("#3A3A3A"), -- asfalto / metal
	branco   = hex("#EDEDED"), -- branco sujo (calcada, faixa, casa)
	neon     = hex("#26D07C"), -- verde neon, SO em sinalizacao
	policia  = hex("#1E5AC8"), -- azul da plataforma/delegacia (unica cor fora da paleta)
	grama    = hex("#2F6B3A"), -- grama do parque
	tronco   = hex("#5A3B22"), -- tronco de arvore
}

-- ==== 3. ESTADO E HELPERS ====
local Mapa            -- container de tudo (Workspace/Mapa)
local partCount  = 0
local modelCount = 0
local POI        = {} -- pontos de interesse; viram atributos no fim
local rng = Random.new(CONFIG.SEED)
local t0  = os.clock()

-- Cria uma Part com os padroes do mapa. 'parent' por ultimo, como manda o BRIEF.
local function part(props)
	local p = Instance.new("Part")
	p.Name       = props.name or "Part"
	p.Size       = props.size or Vector3.new(1, 1, 1)
	if props.cframe then
		p.CFrame = props.cframe
	else
		p.Position = props.pos or Vector3.zero
	end
	p.Color         = props.color or COR.branco
	p.Material      = props.material or Enum.Material.Concrete
	p.Anchored      = true
	p.CanCollide    = props.canCollide ~= false -- nil -> true
	p.CastShadow    = props.castShadow ~= false
	p.TopSurface    = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.transparency then p.Transparency = props.transparency end
	if props.shape then p.Shape = props.shape end
	if props.reflectance then p.Reflectance = props.reflectance end
	p.Parent = props.parent or Mapa
	partCount += 1
	return p
end

-- Cria um Model (agrupamento: ajuda o StreamingEnabled e o Agente 4 a achar as coisas).
local function model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or Mapa
	modelCount += 1
	return m
end

-- Converte coordenada do mapa no mundo. y padrao = topo da calcada.
local function plot(x, z, y)
	return Vector3.new(x, y or CONFIG.SIDEWALK_Y, z)
end

-- Atalho: caixa centrada em (x, y, z).
-- 'extra' aceita qualquer chave de 'part' (transparency, canCollide, shape...).
local function box(parent, name, x, y, z, sx, sy, sz, color, material, extra)
	local props = {
		name = name, parent = parent,
		size = Vector3.new(sx, sy, sz),
		pos  = Vector3.new(x, y, z),
		color = color, material = material,
	}
	if extra then
		for k, v in pairs(extra) do props[k] = v end
	end
	return part(props)
end

-- Registra um ponto de interesse (vira atributo no fim do script).
local function poi(name, x, y, z)
	POI[name] = Vector3.new(x, y, z)
end

-- ==== 4. ILUMINACAO E ATMOSFERA ====
-- Tarde de sol (14:30), ambiente escuro para o Neon aparecer.
local function setupLighting()
	local L = game:GetService("Lighting")
	L.ClockTime    = 14.5
	L.Brightness   = 2.2
	L.Ambient      = Color3.fromRGB(58, 58, 58)
	L.OutdoorAmbient = Color3.fromRGB(96, 92, 88)
	L.EnvironmentDiffuseScale  = 0.35
	L.EnvironmentSpecularScale = 0.40
	L.GlobalShadows   = true
	L.ShadowSoftness  = 0.2
	L.FogEnd          = 4000

	-- Technology e somente-leitura em runtime: pcall para nao derrubar o script.
	pcall(function()
		L.Technology = Enum.Technology.Future
	end)

	-- Atmosfera sutil: neblina quente de fim de tarde.
	local oldAtm = L:FindFirstChildOfClass("Atmosphere")
	if oldAtm then oldAtm:Destroy() end
	local atm      = Instance.new("Atmosphere")
	atm.Density    = 0.28
	atm.Offset     = 0.10
	atm.Color      = Color3.fromRGB(199, 178, 160)
	atm.Decay      = Color3.fromRGB(106, 112, 125)
	atm.Glare      = 0.15
	atm.Haze       = 1.2
	atm.Parent     = L
end

-- ==== 5. CONTAINER (idempotencia) ====
local function resetMap()
	local old = workspace:FindFirstChild("Mapa")
	if old then old:Destroy() end

	-- Se o lugar ainda tiver a Baseplate padrao do Roblox, tira do caminho.
	local base = workspace:FindFirstChild("Baseplate")
	if base then base:Destroy() end

	Mapa = Instance.new("Model")
	Mapa.Name = "Mapa"
	Mapa.Parent = workspace

	-- Streaming: o cliente so carrega o que esta perto. Essencial numa cidade grande.
	-- (Propriedade e somente-leitura em runtime; no Studio, ligue em Workspace > StreamingEnabled.)
	pcall(function()
		workspace.StreamingEnabled = true
	end)
end

-- ==== 6. TERRENO ====
-- Baseplate vermelho escuro + grama na margem do mapa.
local function buildTerrain()
	local terr = model("Terreno")

	-- Baseplate: topo em -1, para o asfalto (0) ficar por cima.
	box(terr, "Baseplate", 0, -11, 0, CONFIG.MAP_SIZE, 20, CONFIG.MAP_SIZE, COR.terra, Enum.Material.Ground)

	-- Grama nas 4 margens (fora das quadras, dentro do muro).
	local M   = CONFIG.MARGIN
	local half = CONFIG.HALF
	local inner = CONFIG.MAP_SIZE - 2 * M
	for _, s in ipairs({ -1, 1 }) do
		box(terr, "Grama", 0, -0.55, s * (half - M / 2), CONFIG.MAP_SIZE, 0.7, M, COR.grama, Enum.Material.Grass,
			{ canCollide = false })
		box(terr, "Grama", s * (half - M / 2), -0.55, 0, M, 0.7, inner, COR.grama, Enum.Material.Grass,
			{ canCollide = false })
	end
end

-- ==== 7. ASFALTO, FAIXAS E CALCADAS ====
local function buildRoads()
	local roads = model("Asfalto")

	local avenueLen = CONFIG.MAP_SIZE - 16 -- para nascer/terminar dentro do muro
	-- Avenida principal: 40 de largura, no eixo Z.
	-- Construida em 2 metades: o trecho z -30..210 e ocupado pela praca do spawn.
	local Z_PRACA_N, Z_PRACA_S = -30, 210
	box(roads, "Avenida", 0, -0.5, (Z_PRACA_N + (-avenueLen / 2)) / 2, CONFIG.AVENUE_WIDTH, 1,
		Z_PRACA_N + avenueLen / 2, COR.asfalto, Enum.Material.Asphalt)
	box(roads, "Avenida", 0, -0.5, (Z_PRACA_S + avenueLen / 2) / 2, CONFIG.AVENUE_WIDTH, 1,
		avenueLen / 2 - Z_PRACA_S, COR.asfalto, Enum.Material.Asphalt)

	-- Ruas internas nas duas fronteiras entre as linhas de quadra.
	-- Construidas em 2 metades (oeste/leste) para NAO sobrepor a avenida (evita z-fighting).
	local zRuas = CONFIG.Z_RUAS
	local edgeW = CONFIG.HALF - 4
	local halfAv = CONFIG.AVENUE_WIDTH / 2
	for _, z in ipairs(zRuas) do
		for _, s in ipairs({ -1, 1 }) do
			local w = edgeW - halfAv
			box(roads, "RuaInterna", s * (halfAv + w / 2), -0.5, z, w, 1, CONFIG.STREET_WIDTH,
				COR.asfalto, Enum.Material.Asphalt)
		end
	end

	-- --- Faixas pintadas (Parts finas, 0.04 de altura, sem colisao) ---
	local faixas = model("Faixas", roads)
	local FAIXA = { canCollide = false, castShadow = false }

	-- Linha central tracejada da avenida.
	-- A praca do spawn ocupa z -30..210 em x -20..20: nenhuma faixa pode cair ali
	-- (o Piso da praca tem topo em y=1 e engoliria a faixa pintada em y=0.02).
	local Z_PRACA_N, Z_PRACA_S = -30, 210
	for z = -570, 570, 26 do
		local longeZebra = true
		for _, zr in ipairs(zRuas) do
			if math.abs(z - zr) < 14 then longeZebra = false end
		end
		if longeZebra and (z < Z_PRACA_N - 6 or z > Z_PRACA_S + 6) then
			box(faixas, "FaixaAvenida", 0, 0.02, z, 1.2, 0.04, 10, COR.branco, Enum.Material.SmoothPlastic, FAIXA)
		end
	end

	-- Faixa de eixo das ruas internas.
	for _, z in ipairs(zRuas) do
		for x = -500, 500, 34 do
			if math.abs(x) > 40 then
				box(faixas, "FaixaRua", x, 0.02, z, 12, 0.04, 1.2, COR.branco, Enum.Material.SmoothPlastic, FAIXA)
			end
		end
	end

	-- Faixas de pedestre nas 2 travessias da avenida com as ruas internas.
	-- O zebrado atravessa a avenida de lado a lado (x -20..20), em faixas de 1,6 studs.
	for _, z in ipairs(zRuas) do
		-- a travessia sul (z=+187) esta dentro da praca do spawn: la nao tem carro,
		-- entao nao tem faixa (o piso da praca ja cobre a avenida).
		if z < 0 then
		for i = 0, 9 do
			local zz = z - 9 + i * 2
			box(faixas, "Zebra", 0, 0.02, zz, CONFIG.AVENUE_WIDTH - 4, 0.04, 1.2,
				COR.branco, Enum.Material.SmoothPlastic, FAIXA)
		end
		end
	end
end

-- Calcada em volta de uma quadra: 4 tiras + meio-fio.
-- O padrao 8/26/8 faz as calcadas de duas quadras vizinhas fecharem a rua exatamente.
local function sidewalkRing(parent, minX, maxX, minZ, maxZ)
	local S = CONFIG.SIDEWALK
	local w  = maxX - minX
	local d  = maxZ - minZ
	-- As tiras vao de Y = -1 (topo da baseplate) ate Y = 1 (topo da calcada): altura 2,
	-- centro em 0. Assim nao fica vao embaixo e o meio-fio tem 1 stud de desnivel da rua.
	local cy = 0

	box(parent, "Calcada", (minX + maxX) / 2, cy, minZ - S / 2, w + S * 2, 2, S, COR.branco, Enum.Material.Concrete)
	box(parent, "Calcada", (minX + maxX) / 2, cy, maxZ + S / 2, w + S * 2, 2, S, COR.branco, Enum.Material.Concrete)
	box(parent, "Calcada", minX - S / 2, cy, (minZ + maxZ) / 2, S, 2, d, COR.branco, Enum.Material.Concrete)
	box(parent, "Calcada", maxX + S / 2, cy, (minZ + maxZ) / 2, S, 2, d, COR.branco, Enum.Material.Concrete)

	-- Piso do lote: fecha o miolo da quadra no mesmo nivel, para predio/casa nao "flutuar".
	box(parent, "Lote", (minX + maxX) / 2, cy, (minZ + maxZ) / 2, w, 2, d, COR.branco, Enum.Material.Concrete)

	-- Meio-fio: fita fina na testa da calcada, so aparencia.
	local k = { canCollide = false, castShadow = false }
	box(parent, "MeioFio", (minX + maxX) / 2, 1.02, minZ - S + 0.25, w + S * 2, 0.15, 0.5, COR.branco, Enum.Material.SmoothPlastic, k)
	box(parent, "MeioFio", (minX + maxX) / 2, 1.02, maxZ + S - 0.25, w + S * 2, 0.15, 0.5, COR.branco, Enum.Material.SmoothPlastic, k)
	box(parent, "MeioFio", minX - S + 0.25, 1.02, (minZ + maxZ) / 2, 0.5, 0.15, d, COR.branco, Enum.Material.SmoothPlastic, k)
	box(parent, "MeioFio", maxX + S - 0.25, 1.02, (minZ + maxZ) / 2, 0.5, 0.15, d, COR.branco, Enum.Material.SmoothPlastic, k)
end

-- ==== 8. PLACA COM SURFACEGUI ====
-- face: Enum.NormalId. Front = -Z, Back = +Z, Right = +X, Left = -X.
-- ATENCAO: o MinusZ e a face "Front" de uma Part — por isso o padrao e Back (+Z).
local function placa(parent, x, y, z, sx, sy, texto, corFundo, corTexto, face)
	local p = box(parent, "Placa", x, y, z, sx, sy, 0.6, corFundo, Enum.Material.SmoothPlastic,
		{ canCollide = false })

	local sg = Instance.new("SurfaceGui")
	sg.Name       = "Texto"
	sg.Face       = face or Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(sx * 20, sy * 20) -- 20 px por stud, mantem a proporcao
	sg.LightInfluence = 0
	sg.Parent     = p

	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Text = texto or ""
	tl.TextScaled = true
	tl.TextWrapped = true
	tl.Font = Enum.Font.GothamBold
	tl.TextColor3 = corTexto or COR.branco
	tl.Parent = sg

	return p
end

-- ==== 9. PREDIO COMERCIAL (procedural) ====
-- Corpo + rodape + grade de janelas Neon + porta + platibanda.
local function predio(parent, cx, cz, w, d, h)
	local y = CONFIG.BUILDING_Y

	box(parent, "Corpo", cx, y + h / 2, cz, w, h, d, COR.branco, Enum.Material.Concrete)
	box(parent, "Rodape", cx, y + 2, cz, w + 1.5, 4, d + 1.5, COR.asfalto, Enum.Material.Concrete)
	box(parent, "Platibanda", cx, y + h + 0.8, cz, w + 1.5, 1.6, d + 1.5, COR.branco, Enum.Material.Concrete)

	-- Janelas: grade nas 2 faces maiores (frente e fundo), um andar a cada 9 studs.
	local andares = math.max(1, math.floor((h - 10) / 9))
	local colunas = math.max(2, math.floor(w / 30))
	local wJanela = math.min(12, (w / colunas) * 0.6)

	for a = 1, andares do
		for c = 1, colunas do
			local jx = cx - w / 2 + (w / (colunas + 1)) * c
			local jy = y + 8 + (a - 1) * 9
			for _, side in ipairs({ -1, 1 }) do
				box(parent, "Janela", jx, jy, cz + side * (d / 2 + 0.35), wJanela, 5, 0.7,
					COR.branco, Enum.Material.Neon, { transparency = 0.35, canCollide = false, castShadow = false })
			end
		end
	end

	-- Porta de entrada (face +Z) e luminaria verde em cima dela.
	box(parent, "Porta", cx, y + 5, cz + d / 2 + 0.4, 10, 10, 0.8, COR.asfalto, Enum.Material.SmoothPlastic,
		{ canCollide = false })
	box(parent, "Luminaria", cx, y + 11, cz + d / 2 + 0.6, 4, 0.8, 0.8, COR.neon, Enum.Material.Neon,
		{ canCollide = false, castShadow = false })
end

-- ==== 10. CASA (procedural) ====
-- Caixa + telhado de duas aguas (duas Parts inclinadas) + porta + 2 janelas.
local function casa(parent, cx, cz, dirFrente)
	local H   = CONFIG.HOUSE_H
	local w   = 40 -- largura (X)
	local d   = 44 -- profundidade (Z)
	local y   = CONFIG.BUILDING_Y
	local dir = dirFrente or 1 -- +1 = porta na face +Z; -1 = porta na face -Z

	box(parent, "Casa", cx, y + H / 2, cz, w, H, d, COR.branco, Enum.Material.Concrete)

	-- Telhado de duas aguas: duas Parts inclinadas que se encontram na cumeeira.
	local rise  = 6.5
	local angle = math.atan2(rise, w / 2)
	local slope = math.sqrt((w / 2) ^ 2 + rise ^ 2) + 1.5 -- +1.5 de beiral
	for _, s in ipairs({ -1, 1 }) do
		local tel = box(parent, "Telhado", cx + s * (w / 4), y + H + rise / 2, cz,
			slope, 0.7, d + 3, COR.vermelho, Enum.Material.Slate)
		-- inclina a agua do telhado: sobe para o centro, desce para fora
		tel.CFrame = CFrame.new(cx + s * (w / 4), y + H + rise / 2, cz) * CFrame.Angles(0, 0, -s * angle)
	end

	-- Porta e duas janelas na fachada.
	box(parent, "Porta", cx, y + 4.5, cz + dir * (d / 2 + 0.35), 8, 9, 0.7, COR.asfalto,
		Enum.Material.SmoothPlastic, { canCollide = false })
	for _, s in ipairs({ -1, 1 }) do
		box(parent, "Janela", cx + s * 12, y + 7, cz + dir * (d / 2 + 0.35), 8, 4, 0.6, COR.branco,
			Enum.Material.Neon, { transparency = 0.35, canCollide = false, castShadow = false })
	end
end

-- ==== 11. LOJA COM VITRINE ====
local function loja(parent, cx, cz, nome)
	local w, d, h = 44, 34, 14
	local y = CONFIG.BUILDING_Y

	box(parent, "Loja", cx, y + h / 2, cz, w, h, d, COR.branco, Enum.Material.Concrete)
	-- vitrine: Part transparente na frente (+Z)
	box(parent, "Vitrine", cx, y + 7, cz + d / 2 + 0.3, w - 8, 9, 0.4, COR.branco, Enum.Material.Glass,
		{ transparency = 0.55, canCollide = false, castShadow = false })
	box(parent, "Porta", cx + w / 2 - 6, y + 4.5, cz + d / 2 + 0.5, 7, 9, 0.6, COR.asfalto,
		Enum.Material.SmoothPlastic, { canCollide = false })
	-- toldo: 1 Part inclinada
	local toldo = box(parent, "Toldo", cx, y + 13.5, cz + d / 2 + 3, w + 2, 0.5, 7, COR.vermelho,
		Enum.Material.Fabric, { canCollide = false })
	toldo.CFrame = CFrame.new(cx, y + 13.5, cz + d / 2 + 3) * CFrame.Angles(math.rad(-12), 0, 0)
	-- placa com o nome da loja
	placa(parent, cx, y + 16, cz + d / 2 + 0.5, 26, 3.5, nome, COR.vermelho, COR.branco, Enum.NormalId.Back)
end

-- ==== 12. ARVORE ====
-- Tronco: Part com Shape = Cylinder gira 90 graus em Z para ficar em pe.
-- (Nunca UNIR tronco + copa: Union e assincrona e travaria o laco de construcao.)
local function arvore(parent, x, z, scale)
	scale = scale or 1
	part({
		name = "Tronco", parent = parent,
		size = Vector3.new(7 * scale, 1.8 * scale, 1.8 * scale),
		cframe = CFrame.new(plot(x, z, 3.5 * scale)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COR.tronco, material = Enum.Material.Wood,
		shape = Enum.PartType.Cylinder,
	})
	box(parent, "Copa", x, 9.5 * scale, z, 12 * scale, 11 * scale, 12 * scale, COR.grama,
		Enum.Material.Grass, { shape = Enum.PartType.Ball, canCollide = false })
end

-- ==== 13. POSTE DE LUZ ====
local function poste(parent, x, z)
	local base = CONFIG.SIDEWALK_Y
	box(parent, "Base", x, base + 0.5, z, 3, 1, 3, COR.asfalto, Enum.Material.Metal)
	box(parent, "Mastro", x, base + 8.5, z, 1, 15, 1, COR.asfalto, Enum.Material.Metal)
	box(parent, "Braco", x, base + 15.5, z, 1, 0.8, 5, COR.asfalto, Enum.Material.Metal)

	local lum = box(parent, "Luminaria", x, base + 14.6, z + 2.5, 2.6, 2, 2.6, COR.neon,
		Enum.Material.Neon, { canCollide = false, castShadow = false })
	local light = Instance.new("PointLight")
	light.Brightness = 0.6
	light.Range      = 30
	light.Color      = Color3.fromRGB(255, 240, 210)
	light.Shadows    = false
	light.Parent     = lum
end

-- ==== 14. PLACA DE TRANSITO ====
local function placaTransito(parent, x, z, texto)
	box(parent, "Haste", x, CONFIG.SIDEWALK_Y + 2.5, z, 0.4, 5, 0.4, COR.asfalto, Enum.Material.Metal)
	-- face Right (+X) aponta para a avenida: quem esta na via le a placa
	placa(parent, x - 0.35, CONFIG.SIDEWALK_Y + 4.8, z, 5, 5, texto or "", COR.neon, COR.asfalto, Enum.NormalId.Right)
end

-- ==== 15. SEMAFORO (so geometria: nao pisca no MVP) ====
local function semaforo(parent, x, z)
	local b = CONFIG.SIDEWALK_Y
	box(parent, "Poste", x, b + 6, z, 0.8, 12, 0.8, COR.asfalto, Enum.Material.Metal)
	box(parent, "Caixa", x, b + 11, z, 1.6, 4.2, 1.6, COR.asfalto, Enum.Material.SmoothPlastic)
	local cores = { COR.vermelho, COR.neon, COR.branco }
	for i = 1, 3 do
		box(parent, "Sinal", x, b + 12.2 - (i - 1) * 1.2, z + 0.9, 1, 1, 0.3, cores[i],
			Enum.Material.Neon, { canCollide = false, castShadow = false })
	end
end

-- ==== 16. PAD (ponto de emprego / assalto) ====
-- Disco neon no chao + placa com o nome em cima de uma haste.
local function pad(parent, x, z, cor, texto)
	local c = part({
		name = "Pad", parent = parent,
		size = Vector3.new(0.4, 12, 12),
		cframe = CFrame.new(x, CONFIG.SIDEWALK_Y + 0.25, z) * CFrame.Angles(0, 0, math.rad(90)),
		color = cor, material = Enum.Material.Neon,
		canCollide = false, castShadow = false, transparency = 0.25,
		shape = Enum.PartType.Cylinder,
	})
	box(parent, "Haste", x + 7, CONFIG.SIDEWALK_Y + 2, z, 0.4, 4, 0.4, COR.asfalto, Enum.Material.Metal,
		{ canCollide = false })
	placa(parent, x + 7, CONFIG.SIDEWALK_Y + 4.6, z, 10, 2.6, texto, COR.asfalto, cor, Enum.NormalId.Back)
	return c
end

-- =====================================================================================
-- ==== 17. CONSTRUCAO DA CIDADE ====
-- =====================================================================================
local function buildCity()
	setupLighting()
	resetMap()
	buildTerrain()
	buildRoads()

	-- ---- Grid de quadras ----
	-- Oeste: x -540..-28 | Leste: x 28..540
	-- Linhas de Z: -540..-208 | -166..166 | 208..540
	local COL_W = { minX = -CONFIG.HALF + CONFIG.MARGIN, maxX = -(CONFIG.AVENUE_WIDTH / 2 + CONFIG.SIDEWALK) }
	local COL_E = { minX = CONFIG.AVENUE_WIDTH / 2 + CONFIG.SIDEWALK, maxX = CONFIG.HALF - CONFIG.MARGIN }

	local rows = {}
	local zTop = -CONFIG.HALF + CONFIG.MARGIN
	for i = 1, 3 do
		rows[i] = { minZ = zTop, maxZ = zTop + CONFIG.PLOT_Z }
		zTop = zTop + CONFIG.PLOT_Z + CONFIG.STREET_WIDTH + 2 * CONFIG.SIDEWALK
	end

	local quadras = {
		{ id = "Q1", col = COL_W, row = rows[1] }, -- noroeste: comercial
		{ id = "Q2", col = COL_E, row = rows[1] }, -- nordeste: comercial
		{ id = "Q3", col = COL_W, row = rows[2] }, -- oeste:    residencial
		{ id = "Q4", col = COL_E, row = rows[2] }, -- leste:    residencial
		{ id = "Q5", col = COL_W, row = rows[3] }, -- sudoeste: servicos
		{ id = "Q6", col = COL_E, row = rows[3] }, -- sudeste:  servicos
	}

	-- ---- Calcadas de todas as quadras ----
	local calcadas = model("Calcadas")
	for _, q in ipairs(quadras) do
		q.minX, q.maxX = q.col.minX, q.col.maxX
		q.minZ, q.maxZ = q.row.minZ, q.row.maxZ
		sidewalkRing(calcadas, q.minX, q.maxX, q.minZ, q.maxZ)
	end

	-- ================================================================================
	-- ==== 18. Q1 e Q2: QUADRAS COMERCIAIS (predios procedurais) ====
	-- ================================================================================
	local predios = model("Predios")
	local PLOTW = CONFIG.PLOT_X

	-- Q1: 3 predios de alturas fixas (a "fachada" da cidade vista de longe)
	local q1 = quadras[1]
	local larguras1 = { 150, 160, 150 }
	local alturas1  = { 44, 52, 28 }
	local prof1     = { 200, 210, 190 }
	local gap = (PLOTW - (larguras1[1] + larguras1[2] + larguras1[3])) / 4 -- 13
	local cx1 = q1.minX + gap
	local cz1 = (q1.minZ + q1.maxZ) / 2
	for i, w in ipairs(larguras1) do
		predio(predios, cx1 + w / 2, cz1, w, prof1[i], alturas1[i])
		cx1 = cx1 + w + gap
	end

	-- Q2: 3 predios com altura sorteada dentro da faixa do CONFIG
	local q2 = quadras[2]
	local larguras2 = { 140, 170, 150 }
	local prof2     = { 190, 200, 180 }
	local gap2 = (PLOTW - (larguras2[1] + larguras2[2] + larguras2[3])) / 4
	local cx2 = q2.minX + gap2
	local cz2 = (q2.minZ + q2.maxZ) / 2
	for i, w in ipairs(larguras2) do
		local h = rng:NextInteger(CONFIG.BUILDING_MIN_H + 8, CONFIG.BUILDING_MAX_H)
		predio(predios, cx2 + w / 2, cz2, w, prof2[i], h)
		cx2 = cx2 + w + gap2
	end

	-- ================================================================================
	-- ==== 19. Q3 e Q4: AREA RESIDENCIAL (28 casas, 14 por quadra) ====
	-- 7 colunas x 2 linhas por quadra. Quintal de grama no meio.
	-- ================================================================================
	local casas = model("Casas")
	local HOUSE_W = 40

	for _, idx in ipairs({ 3, 4 }) do
		local q = quadras[idx]
		local innerW = (q.maxX - q.minX) - 40          -- 20 de recuo de cada lado
		local startX = q.minX + 20 + HOUSE_W / 2
		local stepX  = (innerW - HOUSE_W) / 6          -- 7 colunas
		local zFrente = q.minZ + 70                    -- linha norte, porta para -Z
		local zFundo  = q.maxZ - 70                    -- linha sul, porta para +Z

		for col = 0, 6 do
			local cx = startX + col * stepX
			casa(casas, cx, zFrente, -1)
			casa(casas, cx, zFundo, 1)
		end

		-- quintal: gramado no miolo da quadra (abaixo do piso do lote, so aparencia)
		box(casas, "Quintal", (q.minX + q.maxX) / 2, 0.6, (q.minZ + q.maxZ) / 2,
			(q.maxX - q.minX) - 60, 0.6, 120, COR.grama, Enum.Material.Grass, { canCollide = false })
	end

	-- ================================================================================
	-- ==== 20. Q5 e Q6: SERVICOS ====
	-- Layout da quadra sul (z 208..540), em 3 faixas:
	--   Zona A (z 224..344): PREDIOS GRANDES — delegacia (Q5) e galpao (Q6).
	--   Zona B (z 381..415): 12 LOJAS de rua, vitrine virada para o sul (+Z).
	--   Zona C (z 444..532): loja de carros + patio, e os 2 postos nos cantos.
	-- Nada aqui ocupa a avenida (x -20..20): e o corredor que liga o norte ao sul.
	-- ================================================================================
	local q5, q6 = quadras[5], quadras[6]
	local dy = CONFIG.BUILDING_Y

	-- ---------- DELEGACIA (Q5) ----------
	local delegacia = model("Delegacia")
	local DELX, DELZ, DELW, DELD, DELH = -395, 284, 160, 120, 32
	box(delegacia, "Predio", DELX, dy + DELH / 2, DELZ, DELW, DELH, DELD, COR.branco, Enum.Material.Concrete)
	box(delegacia, "Rodape", DELX, dy + 2, DELZ, DELW + 2, 4, DELD + 2, COR.policia, Enum.Material.Concrete)
	box(delegacia, "Cornija", DELX, dy + DELH + 1, DELZ, DELW + 2, 2, DELD + 2, COR.policia, Enum.Material.Concrete)
	-- faixa azul horizontal (identifica a policia de longe)
	box(delegacia, "FaixaAzul", DELX, dy + 22, DELZ + DELD / 2 + 0.4, DELW - 10, 4, 0.6, COR.policia,
		Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	-- janelas: 2 andares x 5 colunas na frente (+Z)
	for a = 1, 2 do
		for c = 1, 5 do
			box(delegacia, "Janela", DELX - DELW / 2 + (DELW / 6) * c, dy + 8 + (a - 1) * 9,
				DELZ + DELD / 2 + 0.35, 12, 5, 0.7, COR.branco, Enum.Material.Neon,
				{ transparency = 0.4, canCollide = false, castShadow = false })
		end
	end
	-- entrada (porta grande, no nivel da calcada) + placa
	box(delegacia, "Porta", DELX, dy + 6, DELZ + DELD / 2 + 0.5, 18, 12, 1, COR.asfalto,
		Enum.Material.SmoothPlastic, { canCollide = false })
	placa(delegacia, DELX, dy + 17, DELZ + DELD / 2 + 1, 60, 9, "DELEGACIA", COR.policia, COR.branco, Enum.NormalId.Back)
	placa(delegacia, DELX, dy + 40, DELZ + DELD / 2 + 1, 80, 10, "POLICIA", COR.policia, COR.branco, Enum.NormalId.Back)
	poi("Delegacia", DELX, dy, DELZ)
	poi("DelegaciaPorta", DELX, dy, DELZ + DELD / 2 + 8)

	-- ---------- GALPAO DA FACCao (Q6) — estrutura metalica ----------
	local galpao = model("Galpao")
	local GALX, GALZ, GALW, GALD, GALH = 395, 284, 160, 120, 18
	box(galpao, "Estrutura", GALX, dy + GALH / 2, GALZ, GALW, GALH, GALD, COR.asfalto, Enum.Material.Metal)
	box(galpao, "Telhado", GALX, dy + GALH + 0.6, GALZ, GALW + 6, 1.2, GALD + 6, COR.asfalto, Enum.Material.CorrodedMetal)
	-- nervuras verticais (o "ondulado" do metal)
	for i = 0, 9 do
		box(galpao, "Nervura", GALX - GALW / 2 + 8 + i * 16, dy + GALH / 2, GALZ + GALD / 2 + 0.4,
			2, GALH, 0.8, COR.asfalto, Enum.Material.Metal, { canCollide = false })
	end
	-- portao grande vermelho + placa
	box(galpao, "Portao", GALX, dy + 7, GALZ + GALD / 2 + 1, 44, 14, 1, COR.vermelho, Enum.Material.Metal,
		{ canCollide = false })
	placa(galpao, GALX, dy + 16, GALZ + GALD / 2 + 1.2, 48, 6, "GALPAO", COR.vermelho, COR.branco, Enum.NormalId.Back)
	poi("Galpao", GALX, dy, GALZ)
	poi("GalpaoPortao", GALX, dy, GALZ + GALD / 2 + 10)

	-- ---------- LOJA DE VEICULOS (Q5, zona sul) ----------
	-- Fica na zona livre de Q5 (z 460..532), NUNCA sobre a avenida (x -20..20).
	local lojaCarros = model("LojaCarros")
	local LCX, LCZ, LCW, LCD, LCH = -200, 496, 90, 60, 16
	box(lojaCarros, "Predio", LCX, dy + LCH / 2, LCZ, LCW, LCH, LCD, COR.branco, Enum.Material.Concrete)
	box(lojaCarros, "Vitrine", LCX, dy + 7, LCZ - LCD / 2 - 0.3, LCW - 12, 11, 0.5, COR.branco,
		Enum.Material.Glass, { transparency = 0.5, canCollide = false, castShadow = false })
	placa(lojaCarros, LCX, dy + 14, LCZ - LCD / 2 - 0.6, 54, 5, "VEICULOS", COR.vermelho, COR.branco, Enum.NormalId.Front)
	-- patio de exposicao na frente, virado para o norte (o Agente 4 coloca os carros aqui)
	box(lojaCarros, "Patio", LCX, dy + 0.1, LCZ - LCD / 2 - 22, LCW, 0.2, 36,
		COR.asfalto, Enum.Material.Asphalt, { canCollide = false })
	poi("LojaCarros", LCX, dy, LCZ)
	poi("PatioCarros", LCX, dy, LCZ - LCD / 2 - 22)

	-- ---------- 12 LOJAS ----------
	-- Q5: 6 lojas no centro de Q5, fachada virada para o SUL (+Z), longe da delegacia.
	-- Q6: 6 lojas no centro de Q6, fachada virada para o SUL (+Z), sul do galpao.
	local lojas = model("Lojas")
	local nomesLoja = {
		"MERCADO", "FARMACIA", "PADARIA", "BARBEARIA", "ROUPAS", "ACOUGUE",            -- Q5
		"LANCHONETE", "JOALHERIA", "PET SHOP", "PAPELARIA", "ELETRONICOS", "SORVETERIA", -- Q6
	}
	local lojaInfo = {} -- guarda x, z da frente de cada loja (para os pontos de assalto)
	local n = 0
	for _, q in ipairs({ q5, q6 }) do
		-- 6 lojas de 44 studs + 5 vaos de 8 = 264. Sobra 1 stud de cada lado.
		local largura = 6 * 44 + 5 * 8
		local x0 = (q.minX + q.maxX) / 2 - largura / 2 + 22
		for i = 0, 5 do
			n = n + 1
			local lx = x0 + i * 52
			local lz = 398 -- linha das lojas: z 381..415
			loja(lojas, lx, lz, nomesLoja[n] or "LOJA")
			lojaInfo[n] = { x = lx, z = lz + 17 + 10 } -- 10 studs na frente da vitrine
		end
	end

	-- ---------- POSTOS DE GASOLINA (cantos da quadra sul) ----------
	local postos = model("Postos")

	local function posto(x, z, nomeModel, ladoConveniencia)
		local m = model(nomeModel, postos)
		-- cobertura sobre as bombas
		box(m, "Cobertura", x, dy + 11.5, z, 70, 1.2, 50, COR.vermelho, Enum.Material.Metal)
		box(m, "CoberturaBorda", x, dy + 10.6, z, 72, 1, 52, COR.branco, Enum.Material.Metal, { canCollide = false })
		-- 4 pilares
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				box(m, "Pilar", x + sx * 30, dy + 5, z + sz * 20, 3, 12, 3, COR.branco, Enum.Material.Metal)
			end
		end
		-- 2 bombas (ilha + corpo + telinha neon)
		for _, sz in ipairs({ -1, 1 }) do
			local bz = z + sz * 12
			box(m, "Ilha", x, dy + 0.3, bz, 16, 0.6, 6, COR.asfalto, Enum.Material.Concrete, { canCollide = false })
			box(m, "Bomba", x, dy + 3, bz, 3.5, 5, 2.5, COR.branco, Enum.Material.Metal)
			box(m, "BombaTela", x, dy + 4.6, bz + 1.4, 2.5, 1.6, 0.3, COR.neon, Enum.Material.Neon,
				{ canCollide = false, castShadow = false })
		end
		-- lojinha de conveniencia ao lado do posto
		local convX = x + (ladoConveniencia or 1) * 44
		box(m, "Loja", convX, dy + 4, z + 28, 28, 8, 22, COR.branco, Enum.Material.Concrete)
		box(m, "Vitrine", convX, dy + 4, z + 28 - 11.4, 20, 6, 0.4, COR.branco, Enum.Material.Glass,
			{ transparency = 0.55, canCollide = false, castShadow = false })
		placa(m, x, dy + 9.5, z + 25.6, 40, 6, "POSTO", COR.vermelho, COR.branco, Enum.NormalId.Back)
		poi(nomeModel, x, dy, z)
		return convX
	end

	-- Posto Oeste no canto sudoeste (longe da delegacia), conveniencia para o leste.
	posto(-452, 498, "PostoOeste", 1)
	-- Posto Leste no canto sudeste, conveniencia para o oeste.
	local convLesteX = posto(452, 498, "PostoLeste", -1)

	-- ================================================================================
	-- ==== 21. PRACA CENTRAL + SPAWN ====
	-- A praca ocupa a avenida entre as quadras residenciais: x -20..20, z -30..210.
	-- Largura 40 = exatamente a via, entao ela nunca encosta em calcada nem em lote
	-- (encostar daria z-fighting nas faces coplanares).
	-- ================================================================================
	local praca = model("Spawn")
	local PZ = CONFIG.SIDEWALK_Y

	-- piso da praca: de y=0 (asfalto) a y=1, alinhado com as calcadas vizinhas
	box(praca, "Piso", 0, PZ / 2, 90, 40, 1, 240, COR.branco, Enum.Material.Concrete)
	box(praca, "PisoBorda", 0, PZ - 0.25, 90, 42, 0.3, 242, COR.vermelho, Enum.Material.Concrete, { canCollide = false })

	-- monumento no meio da praca
	box(praca, "Monumento", 0, PZ + 3, 60, 10, 6, 10, COR.asfalto, Enum.Material.Concrete)
	box(praca, "MonumentoTopo", 0, PZ + 6.6, 60, 14, 1.2, 14, COR.vermelho, Enum.Material.Concrete)

	-- 3 plataformas de escolha de lado, empilhadas no sentido do caminhar (Z):
	-- Civil (branco) -> Policia (azul) -> Faccao (vermelho)
	local function plataforma(x, z, cor, nome, atributo)
		part({
			name = "Plataforma" .. nome, parent = praca,
			size = Vector3.new(0.8, 26, 26),
			cframe = CFrame.new(x, PZ + 0.4, z) * CFrame.Angles(0, 0, math.rad(90)),
			color = cor, material = Enum.Material.SmoothPlastic, transparency = 0.15,
			shape = Enum.PartType.Cylinder,
		})
		box(praca, "Haste", x, PZ + 2.5, z - 15, 0.4, 5, 0.4, COR.asfalto, Enum.Material.Metal,
			{ canCollide = false })
		placa(praca, x, PZ + 5.4, z - 15, 14, 3, string.upper(nome), cor, COR.asfalto, Enum.NormalId.Back)
		poi(atributo, x, PZ, z)
	end
	plataforma(0, 120, COR.branco, "Civil", "SpawnCivil")
	plataforma(0, 156, COR.policia, "Policia", "SpawnPolicia")
	plataforma(0, 192, COR.vermelho, "Faccao", "SpawnFaccao")

	-- SpawnLocation neutro: o jogador nasce ao norte da praca e caminha para as plataformas
	local sp      = Instance.new("SpawnLocation")
	sp.Name       = "SpawnNeutro"
	sp.Size       = Vector3.new(16, 0.8, 16)
	sp.CFrame     = CFrame.new(0, PZ + 0.4, 26)
	sp.Anchored   = true
	sp.Color      = COR.neon
	sp.Material   = Enum.Material.Neon
	sp.Transparency = 0.35
	sp.Duration   = 0
	sp.Neutral    = true
	sp.Parent     = praca
	partCount += 1
	poi("SpawnNeutro", 0, PZ, 26)

	-- arvores da praca (nas bordas da via, copa invade a calcada so na aparencia)
	for _, v in ipairs({ { -14, 84 }, { 14, 84 }, { -14, 204 }, { 14, 204 } }) do
		arvore(praca, v[1], v[2], 0.85)
	end

	-- ================================================================================
	-- ==== 22. ARVORES DO PERIMETRO + BANCOS ====
	-- ECONOMIA: se o PartCount passar de 3000, corte este laco de -4..4 para -2..2 (20 arvores).
	-- ================================================================================
	local parque = model("Parque")
	local lim = CONFIG.HALF - CONFIG.MARGIN / 2 -- 570
	for i = -4, 4 do
		local p = i * 145
		if math.abs(p) < lim - 60 and math.abs(p) > 120 then
			arvore(parque, p, -lim, 1)
			arvore(parque, p, lim, 1)
			arvore(parque, -lim, p, 1)
			arvore(parque, lim, p, 1)
		end
	end

	-- bancos da praca (2 Parts cada)
	for _, v in ipairs({ { -26, 70 }, { 26, 70 }, { -26, 128 }, { 26, 128 } }) do
		box(parque, "Banco", v[1], PZ + 1.2, v[2], 8, 0.4, 3, COR.tronco, Enum.Material.Wood)
		box(parque, "BancoPe", v[1], PZ + 0.6, v[2], 6, 1.2, 0.6, COR.asfalto, Enum.Material.Metal)
	end

	-- ================================================================================
	-- ==== 23. POSTES (40 no total: 16 avenida + 16 ruas + 4 praca + 4 borda sul) ====
	-- ================================================================================
	local postes = model("Postes")

	-- 16 na avenida (8 pares). Ficam no canteiro de 4 studs entre a via e as calcadas.
	for _, z in ipairs({ -560, -440, -320, -200, 200, 320, 440, 560 }) do
		poste(postes, -24, z)
		poste(postes, 24, z)
	end
	-- 16 nas duas ruas internas (8 por rua), encostados na calcada
	for _, z in ipairs(CONFIG.Z_RUAS) do
		local zPoste = z + CONFIG.STREET_WIDTH / 2 + 4
		for _, x in ipairs({ -480, -343, -206, -69, 68, 205, 342, 479 }) do
			poste(postes, x, zPoste)
		end
	end
	-- 4 nas esquinas da praca
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 16, 204 }) do
			poste(postes, sx * 38, z)
		end
	end
	-- 4 na borda sul
	for _, x in ipairs({ -470, -260, 60, 330 }) do
		poste(postes, x, 528)
	end

	-- ================================================================================
	-- ==== 24. PLACAS DE TRANSITO E SEMAFOROS ====
	-- ================================================================================
	local placas = model("Placas")

	-- placas de "PARE"/perigo nas entradas das quadras (12)
	local kk = 0
	for _, q in ipairs(quadras) do
		if kk < 12 then
			placaTransito(placas, q.minX + 8, q.minZ - 4, "P")
			placaTransito(placas, q.maxX - 8, q.minZ - 4, "P")
			kk = kk + 2
		end
	end
	-- placas de limite/velocidade na avenida (6), no canteiro de 4 studs
	for _, z in ipairs({ -520, -370, -220, 220, 370, 520 }) do
		placaTransito(placas, -24, z, "40")
	end

	-- 4 semaforos nos fins da praca central (cruzamento de pedestres)
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 6, 202 }) do
			semaforo(placas, sx * 24, z)
		end
	end

	-- ================================================================================
	-- ==== 25. PONTOS DE EMPREGO E ASSALTO ====
	-- ATENCAO: estas coordenadas tambem viram atributos (o Agente 4 le de la e nao inventa).
	-- ================================================================================
	local pontos = model("Pontos")

	-- ---------- EMPREGOS ----------
	-- Entregador: patio do posto oeste (pega a caixa e leva aos pontos de assalto).
	local empEntX, empEntZ = -452, 458
	-- Mecanico: patio da loja de veiculos.
	local empMecX, empMecZ = LCX, LCZ - LCD / 2 - 22
	-- Caixa: calcada em frente a primeira loja de Q6 (indice 7).
	local empCaiX, empCaiZ = lojaInfo[7].x, lojaInfo[7].z

	pad(pontos, empEntX, empEntZ, COR.neon, "ENTREGADOR")
	pad(pontos, empMecX, empMecZ, COR.neon, "MECANICO")
	pad(pontos, empCaiX, empCaiZ, COR.neon, "CAIXA")
	poi("EmpregoEntregador", empEntX, CONFIG.SIDEWALK_Y, empEntZ)
	poi("EmpregoMecanico", empMecX, CONFIG.SIDEWALK_Y, empMecZ)
	poi("EmpregoCaixa", empCaiX, CONFIG.SIDEWALK_Y, empCaiZ)

	-- ---------- ASSALTOS ----------
	-- 1) Conveniencia do Posto Leste  2) FARMACIA (loja 2 de Q5)  3) JOALHERIA (loja 8 de Q6)
	local as1X, as1Z = convLesteX, 512
	local as2X, as2Z = lojaInfo[2].x, lojaInfo[2].z
	local as3X, as3Z = lojaInfo[8].x, lojaInfo[8].z

	pad(pontos, as1X, as1Z, COR.vermelho, "ASSALTO 1")
	pad(pontos, as2X, as2Z, COR.vermelho, "ASSALTO 2")
	pad(pontos, as3X, as3Z, COR.vermelho, "ASSALTO 3")
	poi("Assalto1", as1X, CONFIG.SIDEWALK_Y, as1Z)
	poi("Assalto2", as2X, CONFIG.SIDEWALK_Y, as2Z)
	poi("Assalto3", as3X, CONFIG.SIDEWALK_Y, as3Z)

	-- ================================================================================
	-- ==== 26. MURO DO PERIMETRO ====
	-- ================================================================================
	local muro = model("Muro")
	local H = CONFIG.BOUNDARY_H
	local B = CONFIG.HALF - 4
	box(muro, "MuroNorte", 0, H / 2, -B, CONFIG.MAP_SIZE, H, 8, COR.asfalto, Enum.Material.Concrete)
	box(muro, "MuroSul", 0, H / 2, B, CONFIG.MAP_SIZE, H, 8, COR.asfalto, Enum.Material.Concrete)
	box(muro, "MuroOeste", -B, H / 2, 0, 8, H, CONFIG.MAP_SIZE - 16, COR.asfalto, Enum.Material.Concrete)
	box(muro, "MuroLeste", B, H / 2, 0, 8, H, CONFIG.MAP_SIZE - 16, COR.asfalto, Enum.Material.Concrete)
	-- fita vermelha no topo (identidade)
	local fita = { canCollide = false, castShadow = false }
	box(muro, "FitaNorte", 0, H + 0.2, -B, CONFIG.MAP_SIZE, 0.6, 9, COR.vermelho, Enum.Material.SmoothPlastic, fita)
	box(muro, "FitaSul", 0, H + 0.2, B, CONFIG.MAP_SIZE, 0.6, 9, COR.vermelho, Enum.Material.SmoothPlastic, fita)
	box(muro, "FitaOeste", -B, H + 0.2, 0, 9, 0.6, CONFIG.MAP_SIZE - 16, COR.vermelho, Enum.Material.SmoothPlastic, fita)
	box(muro, "FitaLeste", B, H + 0.2, 0, 9, 0.6, CONFIG.MAP_SIZE - 16, COR.vermelho, Enum.Material.SmoothPlastic, fita)

	-- ================================================================================
	-- ==== 27. ATRIBUTOS (o Agente 4 le daqui; nao invente coordenada) ====
	-- ================================================================================
	-- Aliases que o Agente 4 espera em GameConfig.PointAliases. Publicar estes
	-- explicitamente evita que o jogo caia num ponto dentro de parede:
	--   Garagem -> patio da loja de carros (LojaCarros fica DENTRO do predio)
	--   Cadeia  -> patio na frente da delegacia (Delegacia fica DENTRO do predio)
	poi("Garagem", LCX, CONFIG.SIDEWALK_Y, LCZ - LCD / 2 - 22)
	poi("Cadeia", DELX, CONFIG.SIDEWALK_Y, DELZ + DELD / 2 + 14)

	for nome, v in pairs(POI) do
		Mapa:SetAttribute(nome .. "X", v.X)
		Mapa:SetAttribute(nome .. "Y", v.Y)
		Mapa:SetAttribute(nome .. "Z", v.Z)
	end
	Mapa:SetAttribute("MapSize", CONFIG.MAP_SIZE)
	Mapa:SetAttribute("RoadY", CONFIG.ROAD_Y)
	Mapa:SetAttribute("SidewalkY", CONFIG.SIDEWALK_Y)
	Mapa:SetAttribute("PartCount", partCount)
end

-- ==== 28. EXECUCAO E RESUMO ====
buildCity()

local dt = os.clock() - t0
Mapa:SetAttribute("BuildSeconds", dt)

print(string.format(
	"[Vermelho RP] Mapa gerado: %d Parts, %d Models, %.2fs (teto %d)",
	partCount, modelCount, dt, CONFIG.MAX_PARTS
))
if partCount > CONFIG.MAX_PARTS then
	warn(string.format(
		"[Vermelho RP] Passou do teto de Parts (%d > %d). ECONOMIA: janelas dos predios (secao 9), " ..
		"arvores do perimetro (secao 22) ou faixas de pista (secao 7).", partCount, CONFIG.MAX_PARTS))
end
