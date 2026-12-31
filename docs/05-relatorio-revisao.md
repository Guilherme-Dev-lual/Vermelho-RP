# Relatório de revisão de código — Vermelho RP (MVP)

**Revisado por:** agente 5 (Testador/QA)
**Data:** 30/12/2026, revisão fechada às 22:45
**Escopo revisado:** 21 arquivos `.lua` (7 cliente, 9 servidor, 5 shared) — 5.465 linhas
**Ferramenta:** `scripts/build/check_luau.py` (verificador estático próprio, sem dependências)
**Aviso de concorrência:** o agente 4 estava escrevendo durante esta revisão. Os arquivos
mudaram 6 vezes no intervalo (22:33–22:40). Os números de linha abaixo se referem ao
**snapshot congelado às 22:41** (cópia em `/tmp/fin`). Se o arquivo mudou depois disso, o
achado pode já ter sido corrigido — mas cada um foi verificado no texto, não inferido.

---

## 1. Resultado do verificador estático

Comando:

```
python3 scripts/build/check_luau.py
```

Saída real (última execução no estado final):

```
RESUMO: 21 arquivo(s), 0 erro(s), 9 aviso(s)
EXIT=0
```

Os 9 avisos são todos do mesmo tipo — `print(` sobrando em código de cliente:

| Arquivo | Linha | Achado |
|---|---|---|
| `src/client/CommandClient.client.lua` | 230 | `print("[CommandClient] pronto — /ajuda…")` |
| `src/client/Hud.client.lua` | 259 | `print("[Hud] pronto")` |
| `src/client/JobClient.client.lua` | 73 | `print("[JobClient] %d pontos…")` |
| `src/client/JobClient.client.lua` | 197 | `print("[JobClient] pronto")` |
| `src/client/PoliceClient.client.lua` | 196 | `print("[PoliceClient] pronto")` |
| `src/client/RobClient.client.lua` | 88 | `print("[RobClient] pontos de assalto…")` |
| `src/client/RobClient.client.lua` | 156 | `print("[RobClient] pronto")` |
| `src/client/SidePicker.client.lua` | 240 | `print("[SidePicker] pronto")` |
| `src/client/VehicleClient.client.lua` | 361 | `print("[VehicleClient] pronto")` |

**O que isso significa.** Estruturalmente o código está **limpo**: nenhum `wait()` puro,
nenhum `while true do` sem espera (os dois `while true` — `DataService:431` e
`WantedService:99` — têm `task.wait` na primeira linha), nenhum `game.Players.LocalPlayer`
em servidor, nenhum parêntese/chave/bloco desbalanceado, nenhum `require(:GetService())` em
cliente, nenhum RemoteEvent criado em runtime (todos vêm do `Remotes.lua`), nenhuma `Part`
sem `Anchored` (o `VehicleService` marca `Anchored = false` de propósito e o
`BuildMap.server.lua` usa `Anchored = true` no helper `part()` na linha 84).

Os `print(` de boot são inofensivos e servem de diagnóstico — mas o BRIEF pede para limpar
antes de publicar, então entram como **baixo** na tabela.

> **Nota de honestidade sobre a ferramenta:** durante a revisão o verificador acusou
> "bloco `function` aberto nunca fechado" no `VehicleService`. Era **falso positivo do meu
> script**: o código usa `if`-expression do Luau (`local groundY = if result then … else …`),
> que não leva `end`. Corrigido no próprio `check_luau.py` (`IF_EXPR_PREV`). Registro isso
> porque o relatório não pode esconder que a ferramenta errou uma vez.

**Coerência de configuração (checagem extra, script ad-hoc).** Comparei toda referência
`GameConfig.X.Y` do projeto contra as 163 chaves realmente definidas em `GameConfig.lua`:
**nenhuma referência ausente**. Mesma checagem para as 16 chaves `geo.*` e 3 `spawnCfg.*`
usadas no `VehicleService`: todas existem. Ou seja, nenhum `nil` silencioso por nome de
config errado — o que é raro e vale registrar como ponto forte.

---

## 2. Achados

Severidades: **crítico** = quebra o jogo ou perde dado · **alto** = quebra um sistema do MVP
· **médio** = funciona mas erra em situação real · **baixo** = higiene.

### 2.1 Críticos

| ID | Arquivo:linha | Sev. | Problema | Correção sugerida |
|---|---|---|---|---|
| C-02 | `src/server/VehicleService.lua:248-258` e `:322` | **crítico** | Carro **nunca** desspawna ao sair do assento. Em `stepDrive`, quando `seat.Occupant` é `nil`, o código só desliga tração e direção (`c.traction.Enabled = false`) e retorna. `VehicleService.despawn` só é chamado em `PlayerRemoving` (`:495`), ao puxar outro carro (`:380`) e no bootstrap (`init.server.lua:149`). `GameConfig.VehicleModel.VidaUtilSegundos` existe no config mas **não é lido em lugar nenhum** (`grep` = 0 resultados). O veículo fica para sempre na pasta `Veiculos` e o espaçamento de spawn (`findSpawnCFrame(count + 1)`) empurra cada carro novo mais longe da garagem — em 30 min de jogo o carro nasce longe do ponto | No `stepDrive`, ao detectar `seat.Occupant == nil`, armar `task.delay(despawnSegundos, ...)` que destrói o modelo se ninguém voltou ao assento (cancelar o delay em `Occupant` novo). Aproveitar `VidaUtilSegundos`, que já está no config |
| B-01 | `src/server/init.server.lua:23-32` | **crítico** | `local serverFolder = script.Parent` (linha 25) e daí `require(serverFolder:WaitForChild("DataService"))` até a linha 32. No Rojo, um `init.server.lua` dentro de `src/server/` faz a **pasta** se tornar o `Script` e todos os outros `.lua` virarem **filhos** desse Script — então `script.Parent` é `ServerScriptService`, não a pasta. O `WaitForChild("DataService")` espera para sempre: **o servidor não sobe** e o jogo fica travado no primeiro `require`, com `Infinite yield possible` no Output. É o primeiro erro que a dona vai ver ao rodar. Ver observação no fim desta seção: o texto do `default.project.json` faz a pasta `Server` ser um `Folder`, o que muda a leitura — daí a ambiguidade | Confirmar no Studio, com o Rojo conectado, se `ServerScriptService > Server` é um **Script** (caso em que `script` é o certo) ou um **Folder** (caso em que `script.Parent` está certo). Fixar de forma que funcione nos dois: `local serverFolder = script:FindFirstChild("DataService") and script or script.Parent` |

### 2.2 Altos

| ID | Arquivo:linha | Sev. | Problema | Correção sugerida |
|---|---|---|---|---|
| C-01 | `src/client/VehicleClient.client.lua` (todo) e `src/server/VehicleService.lua:482` | **alto** | O servidor manda o `Notify` "Aperte E no banco", mas **nenhum script cria `ProximityPrompt` no `Banco`** do veículo (`grep ProximityPrompt src/client` acha só os de emprego e assalto). Para entrar no carro o jogador tem que descobrir sozinho que basta **andar em cima do `VehicleSeat`** (comportamento de `Seat`), e no celular esse toque não é óbvio. `docs/04-arquitetura.md` descreve o carro como jogável, mas a única porta de entrada é implícita. **Ressalva importante:** eu tinha escrito antes que o carro não acelera; reexaminando, o Roblox popula `ThrottleFloat`/`SteerFloat` sozinho quando o jogador está sentado num `VehicleSeat` (é o controlador padrão do cliente), então a aceleração **provavelmente funciona** — o que falta é só a entrada. Não consigo confirmar sem Studio | Criar `ProximityPrompt` (`ActionText = "Dirigir"`, `MaxActivationDistance` do config) no `Banco` de cada modelo em `Veiculos`, via cliente (já existe `Workspace.Veiculos`) ou no `buildCar` do servidor. Testar `VEI-01` no Studio para confirmar se `ThrottleFloat` chega ao servidor |
| A-01 | `src/server/PoliceService.lua:66-67` | **alto** | `humanoid.WalkSpeed = GameConfig.Police.VelocidadePreso` (0) e `JumpPower = 0` são aplicados **uma vez**, no instante da prisão. Se o preso morrer (ou usar `reset`) durante os 20 s de cadeia, o `CharacterAdded` do `init.server.lua:105` checa `isJailed` e **pula** a reaplicação — o personagem novo nasce com `WalkSpeed 16` e **anda livre pela cadeia**, e a libertação por `task.delay` teleporta ele depois como se nada tivesse acontecido | No `CharacterAdded`, quando `isJailed(player)` for true, aplicar `WalkSpeed 0`/`JumpPower 0` e reteleportar para `PontoCadeia` em vez de só ignorar |
| A-02 | `src/server/RobService.lua:165` | **alto** | `DeliverRob` valida distância e `dirty > 0`, mas **não valida o lado**. Um jogador que roubou como Facção e depois foi preso (ou que teve o `dirty` vindo de outra sessão) entrega normalmente se for Civil. Pior: o galpão é o mesmo ponto de spawn da facção, então qualquer civil que passe por lá e tenha `dirty > 0` lava o dinheiro | Adicionar `if SideService.getSide(player) ~= Enums.Side.Faccao then return end` no começo do handler, com `Notify` |
| A-03 | `src/server/JobService.lua:169-171` | **alto** | O cooldown do emprego é escrito em `data.jobCooldowns`, mas **nunca há `DataService.Save`** depois disso. O autosave é a cada 120 s (`GameConfig.Data.AutosaveSeconds`) e o throttle de save é 6 s. Um jogador que trabalha, sai e volta em menos de 2 min tem o cooldown **perdido** e pode farmar o salário de 60 s em loop reconectando | `DataService.Save(player, false)` logo após gravar o cooldown (é evento raro, o custo é baixo), ou marcar a sessão como "suja" e forçar save no `PlayerRemoving` |
| A-04 | `src/server/DataService.lua:222` | **alto** | Risco de perda de progresso por concorrência de servidor. `SetAsync` sobrescreve o valor inteiro, sem `UpdateAsync` e sem lock de sessão: dois servidores com o mesmo jogador (reconexão rápida, ou o Roblox abrindo a mesma pessoa em dois servidores) fazem o último save vencer e apagar o progresso do outro. O próprio plano de testes (`DAT-04`) pede esse comportamento | Usar `UpdateAsync` com comparação de `version`, ou gravar `sessionId` + timestamp no save e recusar sobrescrever se o save no DataStore for mais novo |
| A-05 | `src/server/VehicleService.lua:222` | **alto** | `traction.MaxForce = geo.ForcaTracao` (60000) e `turn.MaxTorque = geo.TorqueDirecao` (40000) ficam ligados/desligados a cada `Heartbeat` sem rampa. Com `VectorVelocity` fixado na velocidade máxima (`cfg.Velocidade`), o carro **não acelera nem freia**: vai de 0 a 45/85 studs/s instantaneamente, e ao soltar o acelerador só desacelera pelo atrito. O stat de velocidade do carro (`Vehicles.Velocidade`) deixa de diferenciar aceleração — só muda o teto | Guardar a velocidade atual por modelo e interpolar (`velocidade += (alvo - velocidade) * dt * aceleração`) antes de escrever em `VectorVelocity` |

### 2.3 Médios

| ID | Arquivo:linha | Sev. | Problema | Correção sugerida |
|---|---|---|---|---|
| C-03 | `src/server/RobService.lua:70` vs `:192-203` | **médio** | O `PlayerRemoving` **não libera** o ponto de assalto: `busy[robId]` guarda só `true`, não tem dono, e por isso o laço de limpeza é inútil (dentro de `PlayerRemoving` o `Player` ainda tem `Parent`, então o `if not player.Parent` nunca é verdadeiro) — ver o comentário da linha 194, que assumiu que o loop do `runRob` resolve. **Ele resolve, mas com atraso:** se o ladrão cair, o `runRob` só percebe no próximo `TICK` (0,25 s) e sai limpando. O buraco real é outro: se o `runRob` estiver em `task.wait` quando o servidor remove o personagem, a checagem `not player.Character` sai `true` e limpa — então o travamento permanente **não acontece**. O problema que sobra é o ponto ficar "ocupado" por até 0,25 s para os outros jogadores e, pior, o cooldown **não** ser aplicado nesse caso (o assalto interrompido não gera cooldown, então dá para spammar `RequestRob` entrando e saindo do raio de distância) | Trocar por `busy[robId] = player.UserId` (permite diagnóstico e limpeza no `PlayerRemoving`) e aplicar um cooldown curto (`~10 s`) no caminho de cancelamento, para o spam de entrar/sair do raio não render tentativa infinita |
| M-01 | `src/server/VehicleService.lua:407` | **médio** | O spawn **teleporta o jogador** para o lado do carro se ele estiver a mais de `Interaction.DistanciaEntrega` (18 studs) da garagem. Um jogador pode usar `/carro` de qualquer lugar do mapa como teleporte instantâneo para a garagem — e para escapar de uma perseguição de polícia. Não é exploit de dinheiro, mas é fuga de RP | Não teleportar: notificar "vá até a garagem" e recusar o spawn, ou spawnar o carro no jogador (com checagem de chão) em vez de mover o jogador |
| M-02 | `src/client/PoliceClient.client.lua:33-38` | **médio** | O painel da polícia decide se existe **uma única vez**, no carregamento, com `SharedState.get(15)`. Quem entra, escolhe **Polícia** e não recarrega nunca ganha o painel de abordagem nessa sessão; quem era polícia e a UI carregou antes da escolha fica sem a ferramenta principal do lado. Não há escuta de `ChooseSide`/`MoneyChanged` para recriar a UI | Trocar o `return` por um estado reativo: criar a UI escondida e mostrar quando `SharedState.side == Policia` (o `SharedState.setSide` já existe para isso) |
| M-03 | `src/client/VehicleClient.client.lua:322,329` | **médio** | O botão `CARROS` é criado com `Parent = screen` (ScreenGui da loja, `Enabled = false`) e **depois** reparentado para `openGui`. Funciona, mas cria a UI no `screen` desabilitado primeiro — em versões de cliente com `ResetOnSpawn`/`Enabled` agressivo isso deixa o botão invisível no celular, que é o único jeito de abrir a loja sem teclado | Criar o `openGui` antes e parentear o botão direto nele. Remover a linha `322` |
| M-04 | `src/client/CommandClient.client.lua:206-213` | **médio** | `UserInputService.InputBegan` com `Enum.KeyCode.Slash` não abre o campo quando o jogador já está com o chat do Roblox em foco (`processed = true`), e o `TextChatService.OnIncomingMessage` intercepta **todo** texto começando com `/`. Comandos nativos do Roblox que começam com `/` (por exemplo `/e`, que é excluído, mas variações como `/emote` caem) são engolidos e não chegam ao chat | Filtrar só a lista branca de comandos do jogo (`/emprego`, `/carro`, `/ajuda`, `/lado`) e devolver `nil` para o resto |
| M-05 | `src/client/Hud.client.lua:73,86` | **médio** | O HUD usa tamanho fixo em pixels (`UDim2.fromOffset(240, 62)` para dinheiro, `210x74` para reputação) com posição por offset (`UDim2.new(0, 16, 1, -78)`, `UDim2.new(1, -226, 0, 16)`). Em tela de celular estreita (320–375 px de largura lógica, o alvo do projeto) os dois painéis somam 450 px e se sobrepõem no meio; o de reputação encosta na borda direita | Usar `UDim2.fromScale` com `UIScale`/`UIAspectRatioConstraint`, ou `Scale` com mínimo por `UISizeConstraint`. Testar em `HUD-04` |
| M-06 | `src/server/DataService.lua:342` e `:358` | **médio** | `AddDirty` e `DeliverDirty` usam `math.clamp` direto em vez de `Util.clamp`. Funciona (é Luau), mas o projeto padronizou `Util.clamp` (usado nas linhas 81, 84, 300, 378) — mistura de padrão em dinheiro, que é justamente onde não se quer divergência | Trocar por `Util.clamp` nos dois pontos |
| M-07 | `src/server/DataService.lua:222` (`withRetry`) | **médio** | `SetAsync` roda dentro de `pcall` com 3 tentativas e backoff de 1 s e 2 s — mas `SetAsync` tem limite de **6 s por chave** no Roblox. Em retry de save o `DataStoreService` já devolve erro de throttle, e o `withRetry` engole o erro e tenta de novo, gastando as 3 tentativas em 3 s. O save falha e o progresso é perdido sem retry útil | Detectar erro de throttle na mensagem e não retentar imediatamente; usar `task.wait(6)` ou gravar numa fila e tentar no próximo autosave |

### 2.4 Baixos

| ID | Arquivo:linha | Sev. | Problema | Correção sugerida |
|---|---|---|---|---|
| B-02 | `scripts/build/` (ausente) | **baixo** | O BRIEF nomeia como entrega do testador `scripts/build/test_map.py`, mas o pedido detalhado do projeto pede `check_luau.py`. Entreguei o `check_luau.py` (pedido explícito) e **não** criei o `test_map.py` para não inventar arquivo fora do escopo pedido. Fica registrada a divergência | Se a dona quiser, o `test_map.py` vira um wrapper que roda `check_luau.py` + conta `Parts` no `BuildMap.server.lua` estaticamente |
| B-03 | `src/client/*.client.lua` | **baixo** | 9 `print()` de boot em código de cliente (lista na seção 1). Não quebram nada, mas aparecem no DevConsole do jogador em produção e são o único ruído que o verificador encontrou | Trocar por `warn` com prefixo, ou remover antes de publicar |
| B-04 | `src/client/Hud.client.lua:44-48` | **baixo** | `if screen.Parent == nil then frame.Parent = screen else frame.Parent = screen end` — os dois ramos são idênticos. Código morto que sugere refatoração inacabada | Simplificar para `frame.Parent = screen` |
| B-05 | `src/server/RobService.lua:83` | **baixo** | No caminho "saiu do ponto", `busy[robId] = nil` é feito **antes** de checar se o estado ainda pertence a este jogador. Com dois assaltos no mesmo ponto (impossível hoje porque `busy` bloqueia, mas a checagem some se `busy` virar contador) o `nil` derrubaria o outro | Amarrar em token como o `JobService` já faz (`local token = {}` + `current ~= state`) |
| B-06 | `src/server/WantedService.lua:45` | **baixo** | `policeNear` considera só jogador policial com `Team`, não o carro de polícia parado (o próprio comentário admite). E conta **qualquer** policial a 120 studs, inclusive um dentro de casa, o que pode segurar a estrela para sempre se um policial ficar AFK no spawn | Opcional: exigir linha de visão (`workspace:Raycast`) ou reduzir a distância |
| B-07 | `src/client/JobClient.client.lua:73` | **baixo** | Imprime a contagem de pontos usando `#Enums.JobList` (3) em vez do número real de prompts criados. Se o `GameConfig.Jobs` ganhar um 4º emprego e o `Enums` não, a UI loga 3 pontos e cria 4 | Contar o que foi criado, não o enum |

**Total: 2 críticos (C-02, B-01) · 6 altos (C-01, A-01 a A-05) · 8 médios (C-03, M-01 a M-07) · 6 baixos (B-02 a B-07) = 22 achados.**

**Duas correções que eu mesmo fiz neste relatório** (registradas para a dona poder confiar no
resto):
- **C-03 desceu de crítico para médio:** eu tinha escrito que o ponto de assalto travava para
  sempre; ao reler o `runRob`, o laço percebe a queda do jogador no `TICK` seguinte e limpa o
  `busy`. O problema real é menor (cooldown não aplicado no cancelamento).
- **B-01 subiu de baixo para crítico:** eu tinha classificado como higiene; é o que impede o
  servidor de subir. E o `default.project.json` mapeia `src/server` para uma pasta chamada
  `Server`, o que torna `script.Parent` **correto** num Rojo normal — a ambiguidade só se
  resolve olhando o Explorer. Por isso a correção sugerida é a que funciona nos dois casos.

---

## 3. O que foi verificado e está correto

Vale registrar porque é a maior parte do código: o agente 4 acertou o que era mais difícil.

- **Validação no servidor**: nenhum remote confia no cliente para dinheiro, preço, estrela,
  posse de carro ou permissão. `BuyVehicle` ignora preço vindo do cliente e usa
  `GameConfig.Vehicles[id].Preco`; `ArrestPlayer` recalcula o bônus com as estrelas reais do
  alvo (`PoliceService:140`); `RequestJob` e `RequestRob` medem a distância no servidor com
  `Util.distance2D`; `DeliverRob` não aceita valor do cliente.
- **Um carro ativo por jogador**: `spawnVehicle:380` chama `VehicleService.despawn` antes de
  criar; o `garage` é comparado item a item contra o dado salvo antes de spawnar.
- **Compra atômica**: `SpendMoney` valida o saldo e debita sem ceder a thread — não há janela
  para duas compras passarem com o mesmo saldo.
- **Anti-spam de emprego**: `canWork:87` barra se `active[userId]` já existe; `runJob` usa
  `token` e `state.cancelled` para matar o loop antigo (o padrão mais correto do projeto).
- **`while true` seguro**: os dois únicos `while true do` (`DataService:431`,
  `WantedService:99`) têm `task.wait` como primeira instrução. Nenhum `wait()` puro.
- **DataStore robusto**: `pcall` + retry com backoff exponencial (`withRetry:118`), sanitize
  que descarta campo de tipo errado (`sanitize:75`), fallback para dado padrão sem barrar o
  jogador, `BindToClose` com espera de 25 s e `Save` serializado por jogador.
- **`Procurado` como atributo do `Player`**: solução limpa para o cliente da polícia ver a
  estrela dos outros sem expor dinheiro nem garagem (só o número público da estrela).
- **Cores e números centralizados**: os 3 preços, os 3 salários, os 3 `DinheiroSujo`, o
  `BonusPorEstrela` e os tempos de cadeia/cooldown saem todos do `GameConfig`; a paleta
  (`#C81E1E`, `#3A3A3A`, `#EDEDED`, `#26D07C`) está em `GameConfig.UI` e é usada em toda UI.
  Minha checagem de chaves não achou **nenhuma** referência quebrada.
- **Respawn tratado** em `init.server.lua:100` (reaplica lado, ressincroniza estado, respeita
  o preso — ressalva em A-01).
- **Troca de lado bloqueada** no servidor (`SideService:100`), não só escondendo o botão.

---

## 4. Lacunas de escopo (CONCEITO.md × `src/`)

Comparação item a item do "Escopo do MVP — o que ENTRA".

| Promessa do CONCEITO | Estado em `src/` | Veredito |
|---|---|---|
| Mapa 1.200×1.200 com avenida, 6 quadras, comércio, residencial, delegacia, galpão, posto | `src/server/BuildMap.server.lua` (865 linhas) — existe, com teto de 4.000 parts declarado (`MAX_PARTS`, linha 38) e aviso se passar | **Entregue** (é do agente 3) |
| Spawn com escolha de lado em 3 botões | `SidePicker.client.lua` + `SideService.lua` | **Entregue** |
| Dinheiro e reputação salvos no DataStore (ProfileStore-like próprio) | `DataService.lua` com retry, sanitize, autosave, BindToClose | **Entregue** (com as ressalvas A-04 e M-07) |
| 3 empregos: entregador, mecânico, caixa — ir ao ponto, esperar, receber | `JobService.lua` + `JobClient.client.lua`, 60 s validados no servidor | **Entregue** (ressalva A-03) |
| Loja de 3 carros com preço e stat de velocidade | `VehicleService` (compra) + `VehicleClient` (loja) | **Entregue** |
| Veículo com assento, spawn e **desspawn ao sair**, bens salvos | Assento existe e o `stepDrive` está correto, mas **não há prompt para entrar** (C-01) e o **desspawn ao sair não existe** (C-02); garagem salva ok | **Parcial** |
| Sistema de assalto: roubar 3 pontos, levar ao galpão | `RobService` + `RobClient` | **Entregue** (ressalvas C-03, A-02) |
| Sistema de polícia: algemar procurado, levar à delegacia, receber bônus | `PoliceService` + `PoliceClient` | **Parcial** — não há "levar": o algema teleporta o preso para a cadeia na hora; a "abordagem" é só um painel de lista. E o painel pode nunca aparecer (M-02) |
| Procurado: estrelas 1 a 5, sobe ao cometer crime, cai com o tempo | `WantedService` com queda por estrela e pausa perto de polícia | **Entregue** |
| Chat de comando: `/emprego`, `/carro`, `/ajuda` | `CommandClient.client.lua` + `/lado` de bônus | **Entregue** (ressalva M-04) |
| Leaderboard na tela: dinheiro, reputação, estrelas | `Hud.client.lua` desenha os três | **Parcial** — é HUD individual, **não leaderboard** (não há `leaderstats` nem ranking entre jogadores; `grep leaderstats` = 0 resultados) |
| **Patente** que desbloqueia carro melhor e arma melhor (loop central, item 5) | **Nada.** `grep -ri "patente"` acha só a descrição de um carro. Não existe tabela de patente, nem requisito de patente na compra/arma | **Ausente** |
| Pistola da polícia e bastão (dano baixo) | **Nada.** Nenhuma arma, nenhum Tool, nenhum dano | **Ausente** |
| `GameConfig.lua` com todos os números | Existe e está rigoroso (163 chaves, nenhuma referência quebrada) | **Entregue** |
| `Remotes.lua` com nomes fixos, sem remote em runtime | Existe, `Remotes.init()` idempotente; nenhum `Instance.new("RemoteEvent")` fora dele | **Entregue** |
| Cliente nunca decide dinheiro/dano/permissão | Verdadeiro em todo remote revisado | **Entregue** (o ponto mais forte do código) |

### Resumo das lacunas

1. **Patente** é prometida como o motor de progressão ("reputação sobe a patente, que
   desbloqueia carro melhor e arma melhor") e **não existe** — só existe reputação como
   número no HUD. É a maior distância entre o conceito e o código.
2. **Armas** (pistola/bastão) não existem. O conceito as coloca no MVP (mesmo que simples).
3. **Leaderboard** foi implementado como HUD individual. Se a intenção era ranking entre
   jogadores, falta.
4. **"Levar à delegacia"** virou teleporte imediato: não há o trajeto com o preso, que é a
   parte divertida do lado policial.
5. **Desspawn ao sair do veículo** está no conceito explicitamente e não está no código.

---

## 5. O que não pude avaliar

- **Nada ficou sem leitura**: os 21 arquivos `.lua` foram lidos por inteiro.
- **Não avaliado por falta de ambiente**: comportamento em runtime. Não há Roblox Studio aqui,
  e não há `lua`/`luajit`/`luac` no container (`which lua luajit lua5.4 luac` → vazio), então
  **nenhum arquivo foi executado**. Tudo acima é leitura estática + o verificador. Por isso
  os achados de runtime (C-01, C-02, C-03, A-01) precisam de confirmação no Studio — os IDs
  correspondentes do plano de testes estão citados em cada um.
- **`assets/meshes/*.obj`** e os scripts Python do agente 2 (`objlib.py`,
  `gen_vehicles.py`) estão fora do meu escopo de revisão (código Luau).
- **`docs/01-*` e `docs/03-*`** não foram revisados (não é meu escopo; e o BRIEF proíbe editar).

---

## 6. Ordem sugerida de correção

1. **B-01** — descobrir no Explorer se `Server` é Script ou Folder. Sem isso o servidor nem
   sobe, e nada mais pode ser testado no Studio.
2. **C-02** (desspawn ao sair) e **C-01** (prompt para entrar no carro) — o carro é o centro
   do MVP; confirmar no Studio se a aceleração funciona antes de mexer nela.
3. **A-01** (preso andando após respawn) e **A-02** (entrega sem checar lado) — quebram a
   partida de dois jogadores.
4. **A-03** (cooldown de emprego não salvo) e **C-03** (cooldown no cancelamento do assalto).
5. **A-04** e **A-05** (DataStore e aceleração) — A-04 antes de abrir ao público.
6. **M-01** a **M-07**, depois **B-02** a **B-07** (higiene, antes de publicar).
7. Patente e armas: decisão de escopo com a dona do projeto, não é bug.
