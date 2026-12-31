--!nonstrict
--[[
	VehicleService — Vermelho RP
	Loja de veículos + spawn + direção.

	O que faz:
	* BuyVehicle: debita no servidor, grava na garagem do dado, sincroniza.
	* SpawnVehicle: monta o carro no ponto Garagem e o coloca na pasta Veiculos.
	* Desspawn: quando o dono sai do jogo ou puxa outro carro.

	COMO O CARRO ANDA (e por que é assim)
	O carro é um CORPO RÍGIDO: chassi, cabine, banco e rodas são Parts unidas
	por WeldConstraint. Nenhuma roda tem motor nem direção por constraint,
	porque um HingeConstraint no eixo X faz a roda ROLAR, não ESTERCAR — para
	esterçar de verdade seria preciso um "munhão" extra por roda dianteira,
	muito mais peça e mais instabilidade para o MVP.

	Em vez disso a direção é ARCADE, calculada no servidor a cada Heartbeat:
	  * tração  -> LinearVelocity no chassi, na direção em que o carro aponta,
	               com módulo = GameConfig.Vehicles[id].Velocidade
	  * direção -> AngularVelocity no eixo Y do chassi
	Os dois só ficam ativos enquanto o jogador está sentado e segurando o
	controle (VehicleSeat.ThrottleFloat / SteerFloat, que o Roblox replica
	para o servidor). Sem controle, o carro desacelera por atrito normal.

	As rodas são HingeConstraint no eixo X, sem atuador (giram livres pela
	ação do chão): giram visualmente mas NÃO esterçam. É simplificação.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Enums = require(Shared:WaitForChild("Enums"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local VehicleService = {}

local DataService: any = nil

-- userId -> Model do carro ativo
local spawned: { [number]: Model } = {}
-- Model -> peças de controle (preenchido em buildCar)
local controls: { [Model]: any } = {}

local MODEL_NAME = "Veiculo"
local FOLDER_NAME = "Veiculos"

local function getFolder(): Folder
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = workspace
	end
	return folder :: Folder
end

-- =========================================================
-- Construção do carro
-- =========================================================
local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		(p :: any)[key] = value
	end
	return p
end

local function weld(a: BasePart, b: BasePart, parent: Instance)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = parent
	return w
end

--[[
	Monta um carro do zero. Devolve o Model (não parentado ainda).
	Estrutura:
		Model (PrimaryPart = Chassi)
		├─ Chassi        — caixa principal, com o Attachment de tração
		├─ Cabine        — soldada em cima do chassi
		├─ Banco         — VehicleSeat soldado na cabine
		├─ RodaFL/FR/BL/BR — soldadas? não: HingeConstraint livre no eixo X
		└─ AttTracao (Attachment), LinearVelocity, AngularVelocity (desligados)
]]
local function buildCar(vehicleId: string): Model
	local cfg = GameConfig.Vehicles[vehicleId]
	local geo = GameConfig.VehicleModel

	local model = Instance.new("Model")
	model.Name = MODEL_NAME

	-- Chassi: peça de referência. Nasce no ar e é posicionado no spawn.
	local chassis = part({
		Name = "Chassi",
		Size = geo.ChassiSize,
		Color = cfg.Cor,
		Material = Enum.Material.SmoothPlastic,
		Position = Vector3.new(0, 500, 0), -- longe de tudo até o posicionamento
	})
	-- Física leve: carro não capota fácil e não afunda no chão
	chassis.CustomPhysicalProperties = PhysicalProperties.new(
		geo.DensidadeChassi, 0.3, 0.5, 1, 1
	)
	chassis.Parent = model

	-- Cabine (visual) soldada no topo do chassi
	local cabine = part({
		Name = "Cabine",
		Size = geo.CockpitSize,
		Color = geo.ChassiCor,
		Material = Enum.Material.SmoothPlastic,
	})
	cabine.CFrame = chassis.CFrame * CFrame.new(0, (geo.ChassiSize.Y + geo.CockpitSize.Y) / 2, 0.5)
	cabine.Parent = model
	weld(chassis, cabine, model)

	-- Banco (VehicleSeat): o jogador senta aqui e assume o controle
	local seat = Instance.new("VehicleSeat")
	seat.Name = "Banco"
	seat.Size = geo.SeatSize
	seat.Transparency = 1
	seat.CanCollide = false
	seat.Anchored = false
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.CFrame = chassis.CFrame
		* CFrame.new(0, (geo.ChassiSize.Y + geo.CockpitSize.Y) / 2 + geo.SeatSize.Y / 2, 0.5)
	seat.Parent = model
	weld(chassis, seat, model)

	-- Rodas: eixo X nas laterais, deslocamento em Z para frente/trás.
	-- Cilindro do Roblox tem o eixo no X, então já nasce no eixo certo.
	local halfW = geo.ChassiSize.X / 2
	local halfL = geo.ChassiSize.Z / 2
	local wheelY = -(geo.ChassiSize.Y / 2)

	local wheelDefs = {
		{ name = "RodaFL", offset = Vector3.new(-halfW, wheelY, -halfL * 0.6) },
		{ name = "RodaFR", offset = Vector3.new(halfW, wheelY, -halfL * 0.6) },
		{ name = "RodaBL", offset = Vector3.new(-halfW, wheelY, halfL * 0.6) },
		{ name = "RodaBR", offset = Vector3.new(halfW, wheelY, halfL * 0.6) },
	}

	for _, def in ipairs(wheelDefs) do
		local wheel = part({
			Name = def.name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(geo.RodaLargura, geo.RodaRaio * 2, geo.RodaRaio * 2),
			Color = geo.RodaCor,
			Material = Enum.Material.Rubber,
		})
		wheel.CustomPhysicalProperties = PhysicalProperties.new(
			geo.DensidadeRoda, geo.FriccaoRoda, geo.ElasticidadeRoda, 1, 1
		)
		wheel.CFrame = chassis.CFrame * CFrame.new(def.offset)
		wheel.Parent = model

		-- Attachments alinhados no eixo X (o eixo do rolamento)
		local attChassi = Instance.new("Attachment")
		attChassi.Name = "Att_" .. def.name
		attChassi.Position = def.offset
		attChassi.Axis = Vector3.new(1, 0, 0)
		attChassi.Parent = chassis

		local attRoda = Instance.new("Attachment")
		attRoda.Name = "AttEixo"
		attRoda.Position = Vector3.zero
		attRoda.Axis = Vector3.new(1, 0, 0)
		attRoda.Parent = wheel

		-- Hinge SEM atuador: a roda gira livre, empurrada pelo chão
		local hinge = Instance.new("HingeConstraint")
		hinge.Name = "Hinge_" .. def.name
		hinge.Attachment0 = attChassi
		hinge.Attachment1 = attRoda
		hinge.ActuatorType = Enum.ActuatorType.None
		hinge.LimitsEnabled = false
		hinge.Parent = chassis
	end

	-- =====================================================
	-- Controle arcade (tração e direção)
	-- =====================================================
	local attTracao = Instance.new("Attachment")
	attTracao.Name = "AttTracao"
	attTracao.Position = Vector3.zero
	attTracao.Parent = chassis

	-- LinearVelocity empurra o chassi na direção em que ele aponta.
	-- LineDirection fixado no LookVector local (0,0,-1) = frente do carro.
	local traction = Instance.new("LinearVelocity")
	traction.Name = "Tracao"
	traction.Attachment0 = attTracao
	traction.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	traction.VectorVelocity = Vector3.zero
	traction.MaxForce = geo.ForcaTracao
	traction.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	traction.Enabled = false
	traction.Parent = chassis

	-- AngularVelocity gira o carro no eixo Y (guinada) para esterçar
	local turn = Instance.new("AngularVelocity")
	turn.Name = "Direcao"
	turn.Attachment0 = attTracao
	turn.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	turn.AngularVelocity = Vector3.zero
	turn.MaxTorque = geo.TorqueDirecao
	turn.Enabled = false
	turn.Parent = chassis

	-- Atributos usados por outros sistemas e pelo agente 5 nos testes
	model:SetAttribute("VehicleId", vehicleId)
	model:SetAttribute("Velocidade", cfg.Velocidade)

	model.PrimaryPart = chassis

	controls[model] = {
		chassis = chassis,
		seat = seat,
		traction = traction,
		turn = turn,
		vehicleId = vehicleId,
		cfg = cfg,
		speedAtual = 0, -- velocidade atual, usada na rampa de aceleração
		despawnAt = nil, -- thread do recolhimento automático, se houver
	}

	return model
end

-- =========================================================
-- Loop de direção (servidor)
-- =========================================================
--[[
	Lê o controle do VehicleSeat e aplica tração/direção.
	Roda no servidor: o cliente só manda o input do controle, o Roblox
	replica para o servidor e é aqui que o movimento é decidido. Um cliente
	malicioso não consegue mandar "estou a 500 studs/s" por remote nenhum.
]]
-- Declarado antes do loop de direção porque o recolhimento automático usa.
local destroyCar: (Model) -> ()

local function stepDrive(model: Model, dt: number)
	local c = controls[model]
	if not c or not model.Parent then
		return
	end

	local seat = c.seat
	local chassis = c.chassis
	if not seat.Occupant or not chassis:IsDescendantOf(workspace) then
		c.traction.Enabled = false
		c.turn.Enabled = false
		-- DESSPAWN AUTOMÁTICO: se o banco ficou vazio, agenda o recolhimento.
		-- Sem isso o carro fica na pasta Veiculos para sempre e empurra o
		-- ponto de spawn de cada carro novo mais longe da garagem.
		-- O delay é cancelado se alguém voltar a sentar (ver o else abaixo).
		if not c.despawnAt and model.Parent then
			c.despawnAt = task.delay(GameConfig.VehicleModel.VidaUtilSegundos, function()
				c.despawnAt = nil
				-- Recheca: pode ter voltado a sentar durante a espera
				if model.Parent and (not seat.Occupant) then
					-- Acha o dono deste modelo para limpar o registro
					for userId, m in pairs(spawned) do
						if m == model then
							spawned[userId] = nil
							break
						end
					end
					destroyCar(model)
				end
			end)
		end
		return
	end

	-- Alguém sentou: cancela um recolhimento pendente
	if c.despawnAt then
		task.cancel(c.despawnAt)
		c.despawnAt = nil
	end

	local throttle = seat.ThrottleFloat -- -1 (ré) a 1 (frente)
	local steer = seat.SteerFloat -- -1 (esquerda) a 1 (direita)
	local geo = GameConfig.VehicleModel
	local cfg = c.cfg

	-- TRAÇÃO: vetor na direção da frente do carro, no espaço do attachment
	--[[
		Rampa de velocidade: fixar VectorVelocity direto na velocidade máxima
		fazia o carro ir de 0 a 45 studs/s instantaneamente — o stat de
		velocidade de cada carro só mudava o teto, nunca a sensação de
		acelerar. Aqui a velocidade atual sobe (ou desce) até o alvo, limitada
		por Aceleracao (studs/s por segundo) de cada modelo.
	]]
	local alvo = 0
	if math.abs(throttle) > geo.ZonaMortaControle then
		alvo = cfg.Velocidade * throttle
	end

	local atual = c.speedAtual or 0
	local accel = cfg.Aceleracao or 18
	-- Aproxima o atual do alvo, sem passar
	local passo = accel * dt
	if math.abs(alvo - atual) <= passo then
		atual = alvo
	elseif alvo > atual then
		atual += passo
	else
		atual -= passo
	end
	c.speedAtual = atual

	if math.abs(atual) > geo.ZonaMortaControle * cfg.Velocidade then
		c.traction.VectorVelocity = Vector3.new(0, 0, -atual)
		c.traction.Enabled = true
	else
		-- Parado ou soltou o acelerador: deixa desacelerar pelo atrito normal
		c.traction.Enabled = false
	end

	-- DIREÇÃO: só esterça com o carro em movimento (evita girar parado)
	local speedNow = chassis.AssemblyLinearVelocity.Magnitude
	if math.abs(steer) > geo.ZonaMortaControle and speedNow > geo.VelocidadeMinimaDirecao then
		local rate = math.rad(geo.VelocidadeGuinadaGraus) * steer
		-- Ré inverte o sentido da direção, como num carro de verdade
		if throttle < -geo.ZonaMortaControle then
			rate = -rate
		end
		c.turn.AngularVelocity = Vector3.new(0, rate, 0)
		c.turn.Enabled = true
	else
		c.turn.Enabled = false
	end
end

-- =========================================================
-- Ponto de spawn seguro
-- =========================================================
--[[
	Acha o chão abaixo do ponto da garagem com raycast. Se o mapa não existir,
	usa o próprio ponto. `SpawnOffsetY` levanta o carro para não nascer preso.
]]
local function findSpawnCFrame(index: number): CFrame
	local base = GameConfig.getPoint(GameConfig.VehicleSpawn.Ponto)
	local spawnCfg = GameConfig.VehicleSpawn
	-- Espaça os carros para não nascerem um dentro do outro
	local col = (index - 1) % spawnCfg.Colunas
	local row = math.floor((index - 1) / spawnCfg.Colunas)
	local offset = Vector3.new(col * spawnCfg.Espacamento, 0, row * spawnCfg.EspacamentoZ)
	local origin = base + offset + Vector3.new(0, GameConfig.VehicleModel.SpawnOffsetY + GameConfig.Timeouts.RaycastMargemY, 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { getFolder() }
	params.IgnoreWater = true

	local result = workspace:Raycast(origin, Vector3.new(0, -GameConfig.VehicleSpawn.RaioBusca, 0), params)
	local groundY = if result then result.Position.Y else base.Y
	local target = Vector3.new(origin.X, groundY + GameConfig.VehicleModel.SpawnOffsetY, origin.Z)

	return CFrame.new(target)
end

-- =========================================================
-- Desspawn
-- =========================================================
--[[
	Destrói um modelo de carro com segurança: tira quem estiver sentado (senão
	o humanóide fica preso na física do assento) e limpa o registro de controle.
	Usado tanto pelo despawn normal quanto pelo recolhimento automático.
]]
function destroyCar(model: Model)
	local seat = model:FindFirstChild("Banco")
	if seat and seat:IsA("VehicleSeat") then
		local occupant = seat.Occupant
		if occupant then
			local char = occupant.Parent
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Sit = false
			end
		end
	end

	controls[model] = nil
	model:Destroy()
end

function VehicleService.despawn(player: Player)
	local userId = player.UserId
	local model = spawned[userId]
	if not model then
		return
	end

	spawned[userId] = nil
	destroyCar(model)
end

-- =========================================================
-- Spawn
-- =========================================================
local function spawnVehicle(player: Player, vehicleId: string): (boolean, string?)
	local data = DataService.Get(player)
	if not data then
		return false, "Seu dado ainda está carregando."
	end

	local cfg = GameConfig.Vehicles[vehicleId]
	if not cfg then
		return false, "Veículo inválido."
	end

	-- POSSE: validada no servidor contra a lista salva, nunca contra o cliente
	local owned = false
	for _, id in ipairs(data.garage) do
		if id == vehicleId then
			owned = true
			break
		end
	end
	if not owned then
		return false, "Você não tem esse carro."
	end

	-- Procurado alto: a polícia apreendeu a chave
	if DataService.GetWanted(player) >= GameConfig.Wanted.EstrelasBloqueiamLoja then
		return false, "Você está procurado demais para dirigir."
	end

	-- Um carro ativo por jogador: o anterior é destruído antes
	VehicleService.despawn(player)

	-- Espaçamento: conta os carros da pasta (nunca o workspace inteiro,
	-- senão o mapa mudaria o índice e os carros nasceriam longe)
	local folder = getFolder()
	local count = 0
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") then
			count += 1
		end
	end

	local model = buildCar(vehicleId)
	local cframe = findSpawnCFrame(count + 1)
	model:PivotTo(cframe)

	model:SetAttribute("Dono", player.UserId)
	model.Parent = folder

	spawned[player.UserId] = model

	-- Se o jogador estiver muito longe da garagem, o servidor o traz para o
	-- lado do carro (evita "puxei o carro e fiquei do outro lado do mapa").
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		if (root.Position - cframe.Position).Magnitude > GameConfig.Interaction.DistanciaEntrega then
			root.CFrame = cframe * CFrame.new(0, 0, GameConfig.VehicleModel.ChassiSize.Z / 2 + 4)
		end
	end

	-- Salva o carro ativo
	data.activeVehicle = vehicleId

	return true, nil
end

-- =========================================================
-- API pública
-- =========================================================
function VehicleService.start(dataService)
	DataService = dataService

	--[[
		BuyVehicle(player, vehicleId)
		Validação no servidor: tipo, id conhecido, já possui?, procurado,
		saldo. Preço vem do GameConfig.
	]]
	Remotes.get("BuyVehicle").OnServerEvent:Connect(function(player: Player, vehicleId: any)
		if type(vehicleId) ~= "string" or not Enums.isValidVehicle(vehicleId) then
			warn(("[VehicleService] vehicleId inválido de %s: %s"):format(player.Name, tostring(vehicleId)))
			return
		end

		local cfg = GameConfig.Vehicles[vehicleId]
		local data = DataService.Get(player)
		if not cfg or not data then
			return
		end

		-- Já possui? (posse checada no servidor)
		for _, id in ipairs(data.garage) do
			if id == vehicleId then
				DataService.Notify(player, "Você já tem esse carro.", "bad")
				return
			end
		end

		-- Procurado alto bloqueia compra
		if DataService.GetWanted(player) >= GameConfig.Wanted.EstrelasBloqueiamLoja then
			DataService.Notify(player, "Procurado demais para comprar veículo.", "bad")
			return
		end

		-- Cobrança: SpendMoney valida o saldo no servidor e é atômico
		if not DataService.SpendMoney(player, cfg.Preco) then
			DataService.Notify(player, ("Dinheiro insuficiente. Falta %s.")
				:format(Util.formatMoney(cfg.Preco - data.money)), "bad")
			return
		end

		table.insert(data.garage, vehicleId)
		DataService.Sync(player)
		DataService.Save(player, false) -- compra é evento raro: salva já
		DataService.Notify(player, ("Comprou %s por %s!"):format(cfg.Nome, Util.formatMoney(cfg.Preco)), "good")
		print(("[VehicleService] %s comprou %s"):format(player.Name, vehicleId))
	end)

	--[[
		SpawnVehicle(player, vehicleId)
		Valida posse e monta o carro. Nenhuma posição vem do cliente.
	]]
	Remotes.get("SpawnVehicle").OnServerEvent:Connect(function(player: Player, vehicleId: any)
		if type(vehicleId) ~= "string" or not Enums.isValidVehicle(vehicleId) then
			warn(("[VehicleService] vehicleId inválido de %s: %s"):format(player.Name, tostring(vehicleId)))
			return
		end

		local ok, reason = spawnVehicle(player, vehicleId)
		if not ok then
			DataService.Notify(player, reason or "Não foi possível puxar o carro.", "bad")
		else
			DataService.Notify(player, ("%s na garagem. Aperte E no banco."):format(
				GameConfig.Vehicles[vehicleId].Nome), "good")
		end
	end)

	-- Loop de direção: só mexe nos carros que existem
	RunService.Heartbeat:Connect(function(dt)
		for model in pairs(controls) do
			stepDrive(model, dt)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		VehicleService.despawn(player)
	end)

	print("[VehicleService] pronto")
end

function VehicleService.getActiveVehicle(player: Player): Model?
	return spawned[player.UserId]
end

function VehicleService.owns(player: Player, vehicleId: string): boolean
	local data = DataService.Get(player)
	if not data then
		return false
	end
	for _, id in ipairs(data.garage) do
		if id == vehicleId then
			return true
		end
	end
	return false
end

return VehicleService
