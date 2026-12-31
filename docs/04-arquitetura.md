# 04 — Arquitetura dos sistemas (Scripter)

Documento técnico do que foi implementado em `src/shared`, `src/server` e `src/client`.
Todos os números citados vivem em `src/shared/GameConfig.lua` — se aparecer um número de
gameplay em outro arquivo, é bug.

---

## 1. Visão geral

| Camada | Pasta Rojo | Papel |
|---|---|---|
| Compartilhado | `ReplicatedStorage.Shared` | `GameConfig` (números), `Remotes` (eventos), `Enums` (ids), `Util` (texto), `SharedState` (cache do cliente) |
| Servidor | `ServerScriptService.Server` | autoridade total: dinheiro, posse, procurado, permissão, tempo |
| Cliente | `StarterPlayerScripts.Client` | desenha e pede; nunca decide |

Regra única que sustenta tudo: **o cliente manda uma intenção ("quero trabalhar"), o servidor
decide se a intenção é válida e qual é o resultado ("você ganhou R$ 120").** Nenhum
`RemoteEvent` carrega valor de dinheiro, posição ou permissão vindo do cliente.

### Ordem de inicialização (`src/server/init.server.lua`)

```
Remotes.init()            cria ReplicatedStorage/Remotes (idempotente)
DataService               módulo, sem thread própria até StartAutosave()
WantedService.start       loop de queda de estrelas (1 s)
JobService.start          handlers de emprego
VehicleService.start      handlers de veículo + loop de direção (Heartbeat)
RobService.start          handlers de assalto
PoliceService.start       handler de prisão
SideService.start         handler de escolha de lado (por último: depende dos outros)
DataService.StartAutosave 120 s
DataService.BindClose     salva todos no shutdown
```

`Players.PlayerAdded` → `DataService.Load` → `DataService.Sync` (dois remotes: estado e estrelas).
`Players.PlayerRemoving` → `VehicleService.despawn` → `DataService.Save(force)` → `Release`.

---

## 2. Fluxo de cada sistema

### 2.1 Dados (`DataService`)

```
PlayerAdded
  └─ Load(player)
       ├─ DataStore:GetAsync  (pcall + 3 tentativas, backoff 1s/2s/4s)
       ├─ sanitize()  → todo campo com tipo errado volta ao padrão
       └─ session = { data, defaulted }
  └─ Sync(player)  → MoneyChanged + WantedChanged

mutação (AddMoney / SpendMoney / AddDirty / DeliverDirty / AddRep / SetWanted)
  └─ altera session.data  →  Sync(player)  →  cliente redesenha

autosave (120 s)  → Save(player, force=false)   [throttle 6 s por jogador]
PlayerRemoving    → Save(player, force=true)    [ignora throttle]
BindToClose       → Save(force=true) para todos, espera até 25 s
```

**Proteção contra perda de progresso:** uma sessão que entrou com `defaulted = true` (DataStore
falhou no load) **nunca salva**, nem com `force`. Gravar o dado padrão apagaria o progresso real
que continua no DataStore; a sessão perde só o que jogou naquele servidor. O jogador é avisado
por `Notify` 2 s depois de entrar.

`SetWanted` também espelha as estrelas em `player:SetAttribute("Procurado", n)`. É o único dado
público, e serve para o cliente dos outros jogadores (painel do policial) sem vazar dinheiro.

### 2.2 Lado (`SideService`)

```
ChooseSide(side)                      [cliente → servidor]
  ├─ type(side) == "string"?                       não → return
  ├─ Enums.isValidSide(side)?                      não → return
  ├─ já escolheu nesta sessão?                     sim → Notify + return
  ├─ player.Team = Teams[nome do lado]
  ├─ SetWanted(0)
  └─ teleporta HumanoidRootPart para GameConfig.getPoint(Spawn do lado)
```

O lado **não é persistido**: é escolhido a cada sessão, como manda o CONCEITO (item 1 do loop).
`applySide` usa `GameConfig.Player.WalkSpeed` / `JumpPower`, não literais.

### 2.3 Empregos (`JobService`)

```
RequestJob(jobId)                     [cliente → servidor]
  ├─ type(jobId)=="string" e Enums.isValidJob?
  ├─ isNearPoint(player, jobCfg.Ponto) distância ≤ Interaction.DistanciaPonto   ← servidor mede
  ├─ canWork(): dado carregado? lado escolhido? wanted < EstrelasBloqueiamLoja?
  │              um trabalho por vez? cooldown (gravado em os.time())?
  └─ task.spawn(runJob)

runJob  (thread do SERVIDOR)
  loop de TICK=0.25 s até DuracaoSegundos:
    ├─ jogador saiu/morreu?        → cancela
    ├─ saiu do ponto?              → cancela
    └─ JobProgress("tick", ratio)  → cliente move a barra
  revalidação final (distância + estado)   ← sem isso, daria para sair no último tick
  AddMoney(Salario) + AddRep(PorEmprego)
  jobCooldowns[jobId] = os.time() + CooldownSegundos
  JobProgress("done", Salario)
```

O cliente **nunca** avisa que terminou: o fim é um `task.wait` no servidor. Um cliente que
mentir "acabei" não tem remote para chamar.

### 2.4 Veículos (`VehicleService`)

```
BuyVehicle(vehicleId)                 [cliente → servidor]
  ├─ type + Enums.isValidVehicle
  ├─ já possui (garage)?            → Notify + return
  ├─ wanted < EstrelasBloqueiamLoja?
  ├─ SpendMoney(Preco)              ← valida saldo no servidor, atômico
  ├─ garage[] += vehicleId ; Sync ; Save(force=false)
  └─ Notify

SpawnVehicle(vehicleId)
  ├─ type + id válido
  ├─ posse conferida na garage[] do SERVIDOR
  ├─ wanted < limite
  ├─ despawn do carro anterior (1 carro ativo por jogador)
  ├─ buildCar() + findSpawnCFrame() com raycast no chão
  └─ joga o jogador para o lado do carro se ele estiver longe
```

**Como o carro anda.** O carro é **um corpo rígido**: chassi, cabine, banco e rodas em
`WeldConstraint`? Não — as rodas ficam em `HingeConstraint` **sem atuador** (giram livres pelo
chão, só visual). A direção é **arcade**, calculada no servidor a cada `Heartbeat` em
`stepDrive`:

- `VehicleSeat.ThrottleFloat` → `LinearVelocity.VectorVelocity = (0, 0, -velocidade)`, no espaço
  do attachment do chassi (`RelativeTo = Attachment0`), com `MaxForce = ForcaTracao`.
- `VehicleSeat.SteerFloat` → `AngularVelocity = (0, ±rad(VelocidadeGuinadaGraus), 0)` com
  `MaxTorque = TorqueDirecao`; só esterça acima de `VelocidadeMinimaDirecao` (carro parado não gira).
- Ré (`throttle < 0`) inverte o sentido da direção, como num carro de verdade.

Por que não HingeConstraint com motor nas rodas traseiras e Servo nas dianteiras: um hinge no eixo
X **rola**, não esterça; esterçar de verdade exigiria um munhão extra por roda dianteira
(mais 2 parts + 2 constraints por roda), instável e caro para celular fraco. Está registrado como
simplificação na seção 6.

`ThrottleFloat`/`SteerFloat` são replicados pelo próprio Roblox: o cliente não consegue forjar
velocidade por remote nenhum — só segurar o controle, que é o que ele já pode fazer.

### 2.5 Assalto (`RobService`)

```
RequestRob(robId)
  ├─ type + Enums.isValidRobPoint
  ├─ lado == Enums.Side.Faccao            ← permissão
  ├─ ponto não ocupado (busy[robId])
  ├─ cooldown do ponto (global, por relógio do servidor)
  ├─ distância ≤ DistanciaPonto
  └─ task.spawn(runRob): espera DuracaoSegundos conferindo distância
       ├─ AddDirty(DinheiroSujo)  ← dinheiro SUJO, não gastável
       ├─ AddRep(PorAssaltoFeito)
       └─ WantedService.addStars(Estrelas)

DeliverRob()                          ← sem argumentos
  ├─ dirty > 0?
  ├─ distância ≤ DistanciaEntrega do Galpão
  └─ DeliverDirty(tudo) → vira dinheiro limpo + AddRep(PorAssaltoEntregue)
```

O dinheiro sujo é a razão do loop existir: roubar sozinho não paga, é preciso voltar ao galpão.
Se o jogador for preso antes, `RobService.seizeDirty` zera o valor (ver 2.7).

### 2.6 Procurado (`WantedService`)

```
loop de 1 s (TickSegundos):
  para cada jogador com wanted > 0 e não congelado:
    ├─ policial a ≤ DistanciaVistoPolicia?  → reinicia o relógio, não esfria
    └─ (agora - última mudança) ≥ SegundosPorEstrela[wanted]?
         → SetWanted(wanted - 1) + Notify
```

`SegundosPorEstrela` é uma tabela indexada pela estrela atual: `{25, 40, 55, 75, 100}`. Quanto
mais procurado, mais tempo para esfriar. `setFrozen(true)` pausa o relógio enquanto o jogador
está preso.

Consequência leve (4+ estrelas) não é aplicada aqui: `JobService.canWork` e
`VehicleService`/`BuyVehicle` consultam `GameConfig.Wanted.EstrelasBloqueiamLoja`. Um lugar só
decide o número, N lugares o respeitam.

### 2.7 Polícia (`PoliceService`)

```
ArrestPlayer(alvo)                    [cliente manda a referência do Player]
  ├─ typeof(alvo)=="Instance" e alvo:IsA("Player")?   ← tipo validado, não confiado
  ├─ alvo.Parent existe?
  ├─ quem chama é Enums.Side.Policia?                ← permissão
  ├─ alvo não é o próprio, e não está preso
  ├─ WantedService.getStars(alvo) ≥ EstrelasParaPrisao   ← estrela REAL do servidor
  ├─ distância entre as duas HumanoidRootPart ≤ DistanciaAlgema  ← servidor mede
  ├─ RobService.seizeDirty(alvo)   ← apreende o dinheiro sujo
  ├─ WantedService.clear(alvo) + jail(alvo, CadeiaSegundos)
  └─ AddMoney(estrelas * BonusPorEstrela) + AddRep(PorPrisao) para o policial
```

`jail` põe `WalkSpeed = VelocidadePreso` (0) e teleporta para `PontoCadeia`; a soltura é um
`task.delay` no servidor, não um pedido do cliente.

### 2.8 Cliente

| Script | Responsabilidade | Remotes que usa |
|---|---|---|
| `Hud.client.lua` | dinheiro (inferior esq.), reputação + estrelas (superior dir.), toasts no topo | `MoneyChanged`, `WantedChanged`, `Notify` |
| `SidePicker.client.lua` | 3 botões grandes de lado, esconde ao escolher | `ChooseSide`, estado inicial |
| `JobClient.client.lua` | ProximityPrompt nos 3 pontos + barra de progresso | `RequestJob`, `JobProgress` |
| `VehicleClient.client.lua` | lista de carros, comprar/puxar, tecla B | `BuyVehicle`, `SpawnVehicle`, `MoneyChanged` |
| `RobClient.client.lua` | prompts de assalto + galpão, chip de dinheiro sujo | `RequestRob`, `DeliverRob`, `MoneyChanged` |
| `PoliceClient.client.lua` | painel de procurados por perto + botão algemar (só para Polícia) | `ArrestPlayer` |
| `CommandClient.client.lua` | `/emprego`, `/carro`, `/ajuda`, `/lado` | só `Notify` local |

`SharedState.lua` é um cache no cliente: um único `RequestState` para os cinco scripts (o primeiro
dispara, os outros esperam a mesma resposta). Sem ele seriam 5 `InvokeServer` em fila segurando a
thread do servidor, e a UI abriria vazia.

Prompts (`ProximityPrompt`) são criados no **cliente** em Parts invisíveis (`Anchored = true`) na
posição de `GameConfig.getPoint`. O servidor não confia no prompt: ele mede a distância de novo.

---

## 3. Tabela de remotes

Pasta: `ReplicatedStorage/Remotes` (criada por `Remotes.init()`).

| Nome | Classe | Assinatura (servidor → cliente = FireClient) | Retorno |
|---|---|---|---|
| `RequestState` | RemoteFunction | `OnServerInvoke(player)` | `{money, dirty, rep, wanted, garage, activeVehicle, side, jobs, vehicles, robPoints}` ou `nil` |
| `ChooseSide` | RemoteEvent | `(side: string)` — `"Civil"` \| `"Policia"` \| `"Faccao"` | — |
| `RequestJob` | RemoteEvent | `(jobId: string)` — `"Entregador"` \| `"Mecanico"` \| `"Caixa"` | — |
| `JobProgress` | RemoteEvent | **servidor→cliente** `(phase, jobId?, payload?)` — `phase` = `"start"` (payload = duração) \| `"tick"` (payload = 0..1) \| `"done"` (payload = salário) \| `"cancel"` (payload = motivo) | — |
| `BuyVehicle` | RemoteEvent | `(vehicleId: string)` — `"Popular"` \| `"Esportivo"` \| `"Van"` | — |
| `SpawnVehicle` | RemoteEvent | `(vehicleId: string)` | — |
| `RequestRob` | RemoteEvent | `(robId: string)` — `"Banco"` \| `"Mercado"` \| `"Joalheria"` | — |
| `DeliverRob` | RemoteEvent | `()` — sem argumentos, valor vem do servidor | — |
| `ArrestPlayer` | RemoteEvent | `(target: Player)` — referência da instância | — |
| `MoneyChanged` | RemoteEvent | **servidor→cliente** `({money, dirty, rep, garage, activeVehicle})` | — |
| `WantedChanged` | RemoteEvent | **servidor→cliente** `(stars: number)` 0..5 | — |
| `Notify` | RemoteEvent | **servidor→cliente** `(text: string, kind: "info"\|"good"\|"bad")` | — |

Todo evento que vem do cliente tem handler no servidor que começa por `type(x)` / `Enums.isValid*`
e, quando faz sentido, mede distância. `Remotes.get(name)` estoura com mensagem clara (listando os
nomes válidos) se o nome não existir; `Remotes.waitFor(name)` faz o mesmo esperando o remote.

---

## 4. Esquema do dado salvo

Chave: `player_<UserId>` no DataStore `VermelhoRP_v1` (`GameConfig.Data`).

```json
{
  "version": 1,
  "money": 1150,
  "rep": 14,
  "wanted": 0,
  "side": null,
  "dirty": 180,
  "garage": ["Popular", "Van"],
  "activeVehicle": "Popular",
  "jobCooldowns": { "Entregador": 1735670400, "Caixa": 1735669980 }
}
```

| Campo | Tipo | Regra |
|---|---|---|
| `version` | number | esquema; migração futura lê isto antes de tudo |
| `money` | number | 0..`Money.MaxCash` (clamp no `sanitize`) |
| `rep` | number | 0..`Rep.Max` |
| `wanted` | number | 0..5; **não** persiste punição entre sessões (zera ao escolher lado) |
| `side` | nil | sempre `nil` — escolha é por sessão |
| `dirty` | number | dinheiro sujo não entregue; sobrevive ao logout de propósito |
| `garage` | string[] | ids de `Enums.VehicleId`, sem duplicata |
| `activeVehicle` | string \| nil | último carro puxado |
| `jobCooldowns` | {[jobId]: number} | `os.time()` do fim do cooldown; sobrevive a reconectar |

`sanitize` roda em tudo que vem do DataStore: campo com tipo errado ou valor fora de faixa volta
ao padrão, e um valor que não é tabela vira o dado padrão inteiro. Dado corrompido nunca derruba
a entrada do jogador.

---

## 5. Onde cada número vem

Tudo em `src/shared/GameConfig.lua`, em tabelas nomeadas e comentadas:

| Tabela | O que tem |
|---|---|
| `Data` | nome do store, prefixo de chave, versão, autosave (120 s), retries, backoff, throttle |
| `Player` | `WalkSpeed`, `JumpPower` |
| `Money` | dinheiro inicial, teto |
| `Rep` | rep inicial/máxima e ganho por ação (emprego, assalto, entrega, prisão) |
| `Jobs` | por emprego: nome, descrição, salário, duração, cooldown, ponto do mapa |
| `Vehicles` | por carro: nome, preço, velocidade, torque, cor, assentos |
| `VehicleModel` | geometria e física do carro montado por código (inclui tração/direção arcade) |
| `VehicleSpawn` | ponto da garagem, raio de raycast, espaçamento entre carros |
| `Rob` | duração, cooldown, ponto de entrega, 3 pontos com valor e estrelas |
| `Wanted` | máximo de estrelas, `SegundosPorEstrela`, raio de vista da polícia, limites |
| `Police` | distância de algema, bônus por estrela, tempo de cadeia, ponto da cadeia |
| `Interaction` | distâncias de prompt, entrega, altura do prompt |
| `UI` | paleta (`#C81E1E` etc.), fonte Gotham, raio 8 px, tempos de toast |
| `PointAliases` / `Points` | tradução nome lógico → POI do mapa, e fallback de coordenadas |

**Pontos do mapa.** O Builder publica cada POI como três atributos em `Workspace.Mapa`:
`<Nome>X`, `<Nome>Y`, `<Nome>Z`. Não existe atributo `Vector3`, então `GameConfig.getPoint(name)`
faz: alias (`PointAliases`) → atributo `X/Y/Z` → atributo `Vector3` de mesmo nome → `BasePart` com
esse nome dentro do Mapa → `GameConfig.Points` (fallback) → aviso + spawn. É por isso que o jogo
roda mesmo sem o mapa pronto.

POIs do Builder usados: `SpawnNeutro`, `SpawnCivil`, `SpawnPolicia`, `SpawnFaccao`,
`Delegacia`/`DelegaciaPorta`, `Galpao`/`GalpaoPortao`, `LojaCarros`, `EmpregoEntregador`,
`EmpregoMecanico`, `EmpregoCaixa`, `Assalto1`, `Assalto2`, `Assalto3`.

---

## 6. O que é simplificação e o que falta para produção

### Simplificações conscientes (funcionam, mas não são "de verdade")

1. **Direção do carro é arcade.** `LinearVelocity` + `AngularVelocity` no chassi, não rodas com
   esterço físico. Um `HingeConstraint` no eixo X rola em vez de esterçar; fazer esterço real
   exigiria munhão por roda dianteira e ficaria instável em celular. Consequência: o carro vira
   no próprio eixo, não faz curva de raio real. Não há suspensão, derrapagem nem colisão com dano.
2. **Cadeia não tem cela no mapa.** O preso é teleportado para o pátio da delegacia
   (`PointCadeia` → `Delegacia`) com `WalkSpeed = 0` por `CadeiaSegundos`. Não há porta, não há
   algemas visuais. Se o Builder criar um POI `Cadeia`, basta apontar o alias.
3. **Procurado cai por tempo, não por "esconder".** O único freio é um policial a menos de
   `DistanciaVistoPolicia`; não existe linha de visão nem "entrar no beco e desaparecer".
4. **Reputação e patente.** Reputação sobe e é salva, mas **não existe tabela de patente** no MVP:
   nenhum carro/arma está travado por reputação (só por dinheiro). O CONCEITO pede patente para
   desbloquear; ficou como gancho, com o número de reputação já coletado.
5. **Assalto é só esperar parado.** Não há minigame, alarme, nem NPC. O ponto fica ocupado
   (`busy`) por um jogador por vez e tem cooldown global.
6. **Compra de roupa/item não existe** no MVP (só veículo), embora o pitch cite "roupa ou item".
7. **Não há anti-cheat de movimento.** O `WalkSpeed` é do servidor, mas o Roblox não valida a
   posição do cliente. Um exploit de speed hack não é detectado; a validação de distância protege
   só contra *pedidos* remotos inválidos, não contra *andar* rápido.
8. **Um veículo ativo por jogador**, sempre na mesma garagem. Não existe garagem espalhada pelo
   mapa nem persistência de "onde o carro ficou".
9. **`SharedState` é cache sem TTL.** Se o servidor mudar o estado sem `MoneyChanged`, o cliente
   fica desatualizado até o próximo evento. `RequestState` é a correção manual.

### Falta para produção

- **ProfileStore / sessão única.** Hoje dois servidores podem abrir a mesma chave e um sobrescrever
  o outro. Produção pede lock por `UserId` (ProfileStore ou `UpdateAsync` com verificação).
- **Migração de esquema.** `version` está gravada, mas não há caminho de migração escrito.
- **Anti-cheat de movimento** (validação de delta de posição, limite de `WalkSpeed` por tick).
- **Patente e desbloqueio** ligados à reputação, como o CONCEITO descreve.
- **Cela, algemas e animação** de prisão; hoje é teleporte + velocidade zero.
- **Múltiplos ocupantes de verdade.** `Vehicles[id].Assentos` (2 e 4) está no config, mas só o
  banco do motorista existe no modelo: os lugares extras precisam de `Seat` soldado.
- **Efeitos de áudio/visual** por evento (sirene, alarme do assalto) — não implementados.
- **Teste automatizado.** Ver `docs/05-plano-de-testes.md` (agente 5). O que precisa de teste
  manual no Studio está listado lá.
