# Plano de testes — Vermelho RP (MVP)

Documento para a dona do projeto executar **no Roblox Studio**. Cada caso tem ID fixo: quando
um teste falhar, anote o ID (`POL-04 falhou: ...`) para o problema ser reproduzido depois.

- Sistemas cobertos: dados/DataStore, escolha de lado, 3 empregos, loja e carro, assalto,
  polícia e prisão, procurado, HUD, chat de comandos, salvamento, erros esperados.
- Além da tabela principal: segurança/exploit, performance, dois jogadores e checklist de publicação.
- Verificador automático de código: `scripts/build/check_luau.py` (roda antes de cada teste manual).

---

## 1. Pré-requisitos

Antes do primeiro teste, no Studio:

| # | O que | Como |
|---|---|---|
| P1 | **API Services ligada** | `Home > Game Settings > Security > Enable Studio Access to API Services`. Sem isso o DataStore falha no Studio e todo teste de salvamento dá falso negativo. |
| P2 | **Rojo sincronizado** | `rojo serve` rodando na máquina e o plugin conectado no Studio. Confira no Explorer: `ServerScriptService > Server`, `StarterPlayer > StarterPlayerScripts > Client`, `ReplicatedStorage > Shared`. |
| P3 | **Remotes criados** | `ReplicatedStorage > Shared > Remotes` deve ter as RemoteEvents/RemoteFunctions com nome fixo (`Remotes.lua`). Se estiver vazio, nenhum sistema responde. |
| P4 | **Modo Play com 2 jogadores** | `Test > Clients and Servers` → **2 players**, `Start`. Um client é "civil A", outro é "policial B". |
| P5 | **Console aberto** | `View > Output` sempre visível: erro de servidor aparece lá e não na tela. |
| P6 | **MicroProfiler / Stats** | `Ctrl+F9` (Performance Stats) e `F9` (MicroProfiler) para os testes de performance. |
| P7 | **Conta de teste limpa** | Zere o DataStore antes de começar (`Game Settings` ou um botão de reset), senão os valores salvos de outra rodada confundem o resultado. |
| P8 | **Publicado em lugar privado** | Alguns testes de DataStore e de `MessagingService` só valem no jogo publicado, não no Play local. Teste duas vezes: Studio e servidor real. |

> **Regra de ouro:** todo teste de dinheiro, reputação, carro e procurado é feito **duas vezes**:
> uma no Studio e uma no jogo publicado, em servidor de teste privado. O Studio mente em coisas
> de DataStore e de latência.

---

## 2. Testes por sistema

### 2.1 Carregamento de dados (DAT)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| DAT-01 | Jogador novo entra | Apagar o save da conta (DataStore zerado), entrar no jogo | Entra com dinheiro inicial definido no `GameConfig` (ex.: R$ 500), reputação 0, 0 estrelas, sem carro. Nenhum erro no Output | Crítica |
| DAT-02 | Jogador com save entra | Sair, esperar 5 s, entrar de novo | Dinheiro, reputação e carro voltam exatamente como estavam | Crítica |
| DAT-03 | DataStore desligado/falhando | No Studio com API Services **desligada**, entrar | Jogador entra normalmente com dados padrão; o servidor escreve um aviso no Output (nunca trava a entrada, nunca erro vermelho de script) | Crítica |
| DAT-04 | Dois servidores ao mesmo tempo | Entrar em um servidor, depois abrir o jogo em outro servidor com a mesma conta | O segundo servidor não pode sobrescrever o save do primeiro com dado velho (sessão com lock/aviso "você já está em outro servidor" ou bloqueio) | Alta |
| DAT-05 | Dado corrompido no save | Gravar um valor inválido no save (via comando de teste) e entrar | Sistema cai no padrão e avisa no log; não gera erro que impede o jogador de jogar | Média |
| DAT-06 | Saída abrupta | Fechar o client com `Alt+F4` no meio da partida | O save é gravado no `PlayerRemoving` (ou o dado se perde no máximo o que foi feito nos últimos segundos) | Alta |

### 2.2 Escolha de lado (LAD)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| LAD-01 | Tela de escolha aparece | Entrar no jogo | Aparecem **3 botões**: Civil, Polícia, Facção, com a cor/identidade do projeto. Nada mais é clicável antes de escolher | Crítica |
| LAD-02 | Escolher Civil | Clicar em Civil | Personagem nasce no spawn de civil, sem farda, com HUD ligado, painel de escolha some | Crítica |
| LAD-03 | Escolher Polícia | Clicar em Polícia | Spawn na delegacia, uniforme/farda aplicada, aparece o comando de abordagem | Crítica |
| LAD-04 | Escolher Facção | Clicar em Facção | Spawn no galpão, marcador de assalto liberado | Crítica |
| LAD-05 | Trocar de lado | Escolher Civil, depois tentar escolher Polícia | A troca é negada (lado é fixo no MVP) OU permitida com regra clara e mensagem ao jogador. Não pode ficar em dois lados ao mesmo tempo | Alta |
| LAD-06 | Fechar o painel sem escolher | Clicar fora / apertar Esc | O jogador fica preso no menu, sem personagem solto no mapa, até escolher | Média |

### 2.3 Empregos (EMP)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| EMP-01 | Entregador — ciclo completo | `/emprego entregador`, ir ao ponto, esperar 60 s | Barra/contagem de 60 s aparece, ao fim recebe o salário do `GameConfig` e o dinheiro sobe no HUD | Crítica |
| EMP-02 | Mecânico — ciclo completo | `/emprego mecanico`, ir ao ponto, esperar 60 s | Mesmo fluxo, salário do mecânico creditado | Crítica |
| EMP-03 | Caixa de loja — ciclo completo | `/emprego caixa`, ir ao ponto, esperar 60 s | Mesmo fluxo, salário do caixa creditado | Crítica |
| EMP-04 | Sair do ponto no meio | Começar um emprego e andar 100 studs para longe antes dos 60 s | O trabalho é cancelado, **sem pagamento**, com mensagem clara | Alta |
| EMP-05 | Trabalhar de novo em seguida | Repetir o mesmo emprego 3× seguidas | Funciona as 3 vezes (ou há cooldown declarado no `GameConfig` e a mensagem diz quanto falta) — nunca paga duas vezes por um ciclo | Alta |
| EMP-06 | Emprego como Polícia | Estando na Polícia, tentar `/emprego caixa` | Recusado com mensagem ("policial não faz esse trabalho") ou permitido conforme regra escrita; o importante é ser coerente | Média |
| EMP-07 | Morrer durante o emprego | Começar o emprego e se matar (`reset`) | O ciclo é cancelado, não paga, e pode recomeçar depois | Média |

### 2.4 Loja e compra de carro (LOJ)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| LOJ-01 | Loja abre | Ir ao ponto da loja e interagir | Painel com os **3 carros** (popular, esportivo, van), preço e stat de velocidade visíveis | Crítica |
| LOJ-02 | Comprar o popular com dinheiro | Ter dinheiro ≥ preço, comprar | Dinheiro cai exatamente o preço, carro fica como "possuído", aparece confirmação | Crítica |
| LOJ-03 | Carro já possuído | Tentar comprar o mesmo carro duas vezes | Segunda compra recusada, sem cobrar | Alta |
| LOJ-04 | Preço do carro errado | Comparar preço na loja com o `GameConfig` | Os três preços são idênticos aos do `GameConfig`; nenhum número escrito à mão na UI | Média |
| LOJ-05 | Comprar esportivo/van | Com dinheiro suficiente, comprar os outros dois | Cada um desconta o próprio preço e fica salvo | Crítica |

### 2.5 Spawn e desspawn de veículo (VEI)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| VEI-01 | Spawnar carro possuído | `/carro` com carro comprado | O carro aparece no ponto de spawn, com assento, e o jogador consegue entrar e dirigir | Crítica |
| VEI-02 | Spawn sem ter carro | `/carro` sem nenhum carro comprado | Mensagem "você não tem carro", **nada** aparece no mapa | Crítica |
| VEI-03 | Spawnar duas vezes | Usar `/carro` duas vezes seguidas | Só **um** carro ativo: o anterior é removido ou o segundo pedido é recusado | Crítica |
| VEI-04 | Desspawn ao sair | Sair do assento e afastar-se | O carro desaparece depois do tempo configurado (ou some ao usar `/carro` de novo). Não sobra carro abandonado no mapa | Alta |
| VEI-05 | Carro capota / cai no vazio | Bater o carro, capotar, cair do mapa | O carro não trava o servidor; volta ao normal ou é removido. Nenhum erro no Output | Média |
| VEI-06 | Sair do jogo com carro na rua | Sair com o carro spawnado | O carro é removido no `PlayerRemoving`; ao voltar, pode spawnar de novo | Alta |
| VEI-07 | Velocidade do carro | Dirigir os 3 carros | A velocidade sentida segue o stat mostrado (esportivo > popular > van) | Média |

### 2.6 Assalto e entrega (ASS)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| ASS-01 | Roubar ponto 1 | Como Facção, ir ao ponto 1 e interagir | Assalto começa, tempo de espera roda, dinheiro sujo é creditado ao fim | Crítica |
| ASS-02 | Roubar os 3 pontos | Roubar os 3 pontos em sequência | Os 3 funcionam e cada um respeita o próprio cooldown | Alta |
| ASS-03 | Entregar no galpão | Após roubar, ir ao galpão | O valor é convertido em dinheiro limpo/reputação, com mensagem de confirmação | Crítica |
| ASS-04 | Roubar como Civil | Sendo Civil, tentar roubar | Recusado com mensagem ("só a facção rouba"), dinheiro não muda | Crítica |
| ASS-05 | Roubar como Polícia | Sendo Polícia, tentar roubar | Recusado, dinheiro não muda | Alta |
| ASS-06 | Morrer com o dinheiro do roubo | Roubar e se matar antes de entregar | Regra clara: ou perde o valor, ou mantém. O importante é ser igual nas duas vezes testadas | Média |
| ASS-07 | Roubar o mesmo ponto duas vezes seguidas | Roubar ponto 1, tentar de novo imediatamente | Cooldown respeitado, com mensagem de quanto falta | Alta |

### 2.7 Procurado — wanted (PRO)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| PRO-01 | Subir 1 estrela | Cometer o primeiro crime (roubo) | Estrelas sobem para 1 e aparecem no HUD | Crítica |
| PRO-02 | Subir até 5 | Cometer crimes até o máximo | Chega a 5 e **para** em 5 (não passa, não quebra o HUD) | Crítica |
| PRO-03 | Estrela cai com o tempo | Ficar parado sem cometer crime | Depois do tempo configurado por estrela, cai 1 estrela por vez | Crítica |
| PRO-04 | Zerar | Esperar cair de 1 para 0 | Ao chegar a 0, o status de procurado desaparece (polícia não pode mais algemar) | Crítica |
| PRO-05 | Tempo por estrela | Cronometrar a queda de cada estrela | O tempo bate com o `GameConfig` (nem muito rápido, nem infinito) | Alta |
| PRO-06 | Estrelas no HUD | Com 3 estrelas, olhar o canto superior direito | 3 estrelas visíveis, na cor do projeto, sem sobrepor outro elemento | Média |

### 2.8 Polícia: abordagem, algema e prisão (POL)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| POL-01 | Abordagem de procurado | Como Polícia, aproximar-se do Civil com 1+ estrela e usar a abordagem | O alvo é marcado/avisado; a abordagem só funciona dentro da distância permitida | Crítica |
| POL-02 | Algemar procurado | Algemar o jogador com estrela | O alvo fica algemado (não anda, não dirige) e a polícia ganha a opção de levar | Crítica |
| POL-03 | Levar à delegacia | Com o preso, ir à delegacia e soltar/prender | O preso vai para a prisão, o policial recebe o bônus do `GameConfig`, a estrela do preso cai | Crítica |
| POL-04 | Algemar civil sem estrela | Algemar um jogador com 0 estrelas | **Recusado**: mensagem "jogador não está procurado", nada acontece | Crítica |
| POL-05 | Algemar outro policial | Policial tentar algemar policial | Recusado | Alta |
| POL-06 | Algemar a si mesmo | Policial usar a abordagem em si mesmo | Recusado, nada acontece | Alta |
| POL-07 | Prisão tem fim | Ficar preso e esperar | O jogador sai da prisão depois do tempo, volta ao spawn, sem ficar preso para sempre | Crítica |
| POL-08 | Bônus de prisão | Comparar o dinheiro do policial antes e depois | O bônus creditado é igual ao `GameConfig`, creditado **uma vez** por prisão | Alta |
| POL-09 | Prisão de jogador que saiu | Algemar e o preso sair do jogo no meio | O policial não fica travado; o sistema limpa o estado | Média |

### 2.9 HUD e leaderboard (HUD)

> **Atenção:** o código atual entrega **HUD individual**, não leaderboard (ranking entre
> jogadores). Se o esperado for ranking, o teste HUD-07 registra a lacuna.

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| HUD-01 | Dinheiro visível | Entrar e olhar o canto inferior esquerdo | Dinheiro formatado (ex.: `R$ 500`), atualiza na hora em que o valor muda | Crítica |
| HUD-02 | Estrelas no canto superior direito | Ganhar 1 estrela | Estrela aparece imediatamente, sem precisar trocar de tela | Crítica |
| HUD-03 | Reputação sobe no HUD | Ganhar reputação (trabalhar ou prender) | O número de reputação sobe no HUD na hora | Alta |
| HUD-03b | **Patente não existe (esperado falhar)** | Comparar o HUD com o CONCEITO ("reputação sobe a patente, que desbloqueia carro melhor") | Hoje **não há patente** no código (ver `docs/05-relatorio-revisao.md`, lacuna 1). O teste serve para registrar a pendência: se aparecer alguma indicação de patente, é sinal de que foi implementada | Média |
| HUD-04 | HUD em celular | Testar em emulador de celular (`Test > Device > iPhone/Android`) | Nada fica cortado, nada fica embaixo do botão de pulo, texto legível | Alta |
| HUD-05 | HUD não sobrepõe o chat | Abrir o chat do Roblox | O HUD não fica em cima do campo de texto | Média |
| HUD-06 | Trocar de lado não quebra o HUD | Escolher lado, esperar o HUD carregar | HUD aparece uma vez só (não duplica em duas cópias) | Média |
| HUD-07 | Leaderboard entre jogadores | Abrir a lista de jogadores / placar (`Tab`) e comparar com o HUD | Se o conceito pedir ranking, deve haver dinheiro/reputação/estrelas de **todos** os jogadores. Hoje não existe (`leaderstats` ausente): anotar como pendência, não como bug | Média |

### 2.10 Chat de comandos (CMD)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| CMD-01 | `/ajuda` | Digitar `/ajuda` | Lista os comandos disponíveis e o que cada um faz | Crítica |
| CMD-02 | `/emprego` sem argumento | Digitar `/emprego` | Mostra os 3 empregos e como escolher | Alta |
| CMD-03 | `/emprego <nome errado>` | `/emprego advogado` | Mensagem "emprego não existe", lista os válidos | Média |
| CMD-04 | `/carro` sem carro | Digitar `/carro` sem carro comprado | Mensagem clara, nada aparece no mapa (ver VEI-02) | Crítica |
| CMD-05 | Comando desconhecido | Digitar `/voar` | Mensagem "comando não existe" ou nada acontece; nunca erro no Output | Baixa |
| CMD-06 | Comando com maiúscula | `/AJUDA`, `/Carro` | Funcionam igual (case-insensitive) ou respondem com aviso | Baixa |

### 2.11 Salvamento (SAL)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| SAL-01 | Sair e voltar | Ganhar dinheiro, sair, esperar 10 s, voltar | Dinheiro, reputação, estrelas e carro iguais | Crítica |
| SAL-02 | Carro comprado continua | Comprar o esportivo, sair, voltar | O carro continua possuído e pode ser spawnado | Crítica |
| SAL-03 | Estrela salva? | Ficar com 3 estrelas, sair, voltar | Decisão clara: ou zera ao entrar (recomendado) ou volta com 3. Não pode "meio salvo" | Alta |
| SAL-04 | Duas contas no mesmo servidor | Entrar com outra conta | Cada conta tem o próprio save, sem misturar dinheiro | Crítica |
| SAL-05 | Save a cada quanto tempo | Ganhar dinheiro e esperar 1 min sem sair | O save é automático (ou só na saída, mas então o teste SAL-06 cobre) | Média |
| SAL-06 | Fechamento forçado | Fechar o jogo pelo gerenciador de tarefas | Perde no máximo o progresso desde o último save; não corrompe | Alta |

### 2.12 Erros esperados (ERR)

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| ERR-01 | Comprar sem dinheiro | Ter R$ 100 e tentar comprar carro de R$ 5.000 | Recusado com mensagem "dinheiro insuficiente"; saldo **não** fica negativo | Crítica |
| ERR-02 | Roubar como civil | Sendo Civil, tentar roubar | Recusado com mensagem; nenhum dinheiro creditado | Crítica |
| ERR-03 | Algemar civil | Sendo Polícia, algemar civil sem estrela | Recusado, nada preso | Crítica |
| ERR-04 | Spawnar carro sem ter | `/carro` sem possuir | Recusado, mapa limpo | Crítica |
| ERR-05 | Entregar dinheiro sem roubar | Ir ao galpão sem ter roubado nada | Nada creditado, mensagem de que não há nada a entregar | Alta |
| ERR-06 | Empregar-se duas vezes | `/emprego caixa` duas vezes em 2 s | Recusado com "já está trabalhando" | Média |
| ERR-07 | Trabalhar morrendo | Morrer durante a espera | Cancela sem pagar (ver EMP-07) | Média |
| ERR-08 | Dinheiro negativo | Provocar gasto duplo rápido (comprar 2× no mesmo segundo) | O saldo nunca fica negativo | Alta |

---

## 3. Testes de segurança / exploit

Todos estes são feitos **com um cliente modificado ou o console do cliente** (`F9 > Console` →
executar `game:GetService("ReplicatedStorage")...:FireServer(...)`), simulando um jogador malicioso.
A regra é uma só: **o servidor recusa, o jogador não ganha nada, e nada quebra para os outros.**

| ID | Ataque | O que o jogador malicioso faz | O servidor deve |
|---|---|---|---|
| SEG-01 | Compra sem dinheiro | `ComprarCarro:FireServer("esportivo")` com R$ 0 | Recusar e registrar aviso; saldo não muda. Nunca confiar no preço enviado pelo cliente |
| SEG-02 | Preço forjado | `FireServer("esportivo", 1)` enviando preço 1 | Ignorar o preço do cliente e usar o do `GameConfig` |
| SEG-03 | Teleporte | Mover o `HumanoidRootPart` do cliente para a delegacia/galpão | O servidor não aceita posição do cliente como verdade; a entrega/prisão exige proximidade validada no servidor |
| SEG-04 | Arrest em si mesmo | `Arrest:FireServer(meuProprioPlayer)` | Recusar (não pode prender a si mesmo, ver POL-06) |
| SEG-05 | Arrest em civil | `Arrest:FireServer(civilSemEstrela)` | Recusar; alvo não vai preso |
| SEG-06 | Arrest em policial | `Arrest:FireServer(outroPolicial)` | Recusar |
| SEG-07 | Spam de RequestJob | Disparar `RequestJob` 50× em 1 s | Só o primeiro vale; o servidor não paga 50 salários, não trava, não vaza memória (cooldown/rate-limit no servidor) |
| SEG-08 | Spam de spawn de carro | Disparar `SpawnCar` 50× em 1 s | No máximo 1 carro ativo por jogador; o servidor não cria 50 veículos |
| SEG-09 | Dinheiro pelo cliente | Tentar setar o dinheiro do HUD no cliente (`MinhaConta.Value = 999999`) | O valor do servidor não muda; o HUD volta ao valor real |
| SEG-10 | Roubar sem ser facção | `RobberPonto:FireServer(ponto1)` como civil | Recusar (ver ASS-04) |
| SEG-11 | Entregar sem roubar | `Entregar:FireServer(5000)` com valor inventado | Recusar: o valor da entrega é o que o servidor registrou, não o que o cliente diz |
| SEG-12 | Remote com argumento inválido | `FireServer(nil)`, `FireServer("lixo")`, `FireServer({})` em cada remote | Nenhum erro vermelho no Output do servidor; a chamada é descartada. Testar **todos** os remotes |

---

## 4. Testes de performance

Objetivo do projeto: rodar em **celular fraco**. Meça sempre no mesmo lugar do mapa (centro da
avenida, de frente para a cidade) e anote o número.

| ID | O que medir | Como medir | Alvo | Prioridade |
|---|---|---|---|---|
| PERF-01 | Parts no mapa | `Ctrl+F9` (Performance Stats) → campo *Parts*, ou no console: `print(#workspace:GetDescendants())` | **menos de 4.000 parts** no mapa vazio | Crítica |
| PERF-02 | Parts por carro | Spawnar 1 carro e ver o aumento de parts | Menos de ~80 parts por carro; 5 carros na rua não passam de +400 | Alta |
| PERF-03 | FPS no PC (referência) | `Ctrl+F9` → FPS, andando pela avenida | 60 FPS estável no PC do Studio | Média |
| PERF-04 | FPS no celular médio | Publicar em jogo privado e entrar pelo celular, ou emulador de celular no Studio | **mais de 30 FPS** andando no centro | Crítica |
| PERF-05 | Tempo de carregamento | Cronometrar do clique em "Play" até o personagem poder andar | Menos de **20 s** no celular, menos de 8 s no PC | Alta |
| PERF-06 | Ping / tráfego | `Ctrl+F9` → *Network* (recv/send) | Recebido abaixo de ~50 KB/s em jogo normal; sem pico constante (indica loop de Remote) | Alta |
| PERF-07 | Memória do servidor | `Ctrl+F9` → *Memory* do servidor após 5 min de jogo | Sem crescimento contínuo (vazamento). Comparar em 1 min e em 5 min | Alta |
| PERF-08 | Scripts por segundo | `Ctrl+F9` → *Scripts* (activity) | Nenhum script em activity alta constante; `while true do` sem espera aparece aqui | Alta |
| PERF-09 | Carro + 2 jogadores | 2 jogadores, 2 carros, andando pela cidade | FPS não cai mais de 30% em relação ao PERF-04 | Média |
| PERF-10 | Textura/UI no celular | Olhar a UI no emulador | Nenhum texto borrado, imagens carregando rápido, sem `ImageLabel` gigante | Baixa |

---

## 5. Testes de dois jogadores

Só aparecem com 2+ jogadores (use `Test > Clients and Servers > 2 players`).

| ID | Cenário | Passos | Resultado esperado | Prioridade |
|---|---|---|---|---|
| 2P-01 | Dois compram o mesmo carro | Jogador A e B compram o "popular" ao mesmo tempo | Os dois têm o próprio carro; nenhum perde o dinheiro sem receber | Crítica |
| 2P-02 | Dois spawnam o mesmo carro | A e B usam `/carro` no mesmo ponto de spawn | Cada um tem o seu; os carros não se sobrepõem no mesmo lugar (spawn por jogador ou fila) | Crítica |
| 2P-03 | Polícia prende civil procurado | B (Polícia) algema A (Civil com 2 estrelas) e leva à delegacia | A vai preso, B recebe o bônus, o HUD dos dois atualiza | Crítica |
| 2P-04 | Um rouba enquanto o outro assiste | A rouba o ponto com B do lado | B vê o assalto acontecer; B (civil/polícia) não ganha dinheiro nenhum | Alta |
| 2P-05 | Civil vê o policial algemando | A observa B algemar C | A vê a animação/estado correto, sem "fantasma" (jogador algemado andando na tela de A) | Média |
| 2P-06 | Duas prisões ao mesmo tempo | Duas polícias prendem dois civis ao mesmo tempo | Os dois presos entram, os dois bônus são creditados, sem confundir os presos | Alta |
| 2P-07 | Um sai com o carro do outro | A entra no carro de B e B sai do jogo | O carro não fica com A dentro travado; A é retirado ou o carro é removido | Média |
| 2P-08 | Chat de comando simultâneo | A e B digitam `/emprego caixa` no mesmo segundo | Os dois trabalhos rodam de forma independente | Alta |
| 2P-09 | Save de um não vaza no outro | A ganha dinheiro, B não | O dinheiro de B não muda (nem no HUD nem no save) | Crítica |
| 2P-10 | Servidor cheio (10 jogadores) | Abrir 10 clients (ou publicar em teste com amigos) | Sem lag de Remote, sem erro no Output, FPS acima de 30 | Média |

---

## 6. Checklist de publicação

Antes de apertar **Publish** / tornar público:

- [ ] **Ícone do jogo** 512×512, na cor de identidade (vermelho `#C81E1E`), legível em miniatura.
- [ ] **Thumbnails** (pelo menos 3): uma do mapa, uma da polícia abordando, uma do carro. Sem texto
      pequeno (não aparece no celular).
- [ ] **Título** curto e buscável: contém "RP" e "cidade" (ex.: *Vermelho RP — Cidade e Facção*).
- [ ] **Descrição** com: o que é o jogo, os 3 lados, os 3 empregos, o que é salvo, e um aviso de que
      é RP. Sem prometer o que não existe (nada de "casa própria", "armas", "casamento").
- [ ] **Gênero/categoria**: *Roleplay* ou *Town and City*; tags coerentes (`rp`, `cidade`, `policia`).
- [ ] **Classificação de idade**: conferir no formulário de maturidade do Roblox (o público é
      10–16 anos). Sem conteúdo violento explícito, sem sangue.
- [ ] **Máximo de jogadores** definido de acordo com o teste PERF/2P (ex.: 20). Servidor privado de
      teste separado do público.
- [ ] **API Services / DataStore ligado em produção** (`Game Settings > Security`): confirmar
      marcado. Sem isso, ninguém salva — e o jogador descobre na primeira sessão.
- [ ] **DataStore com nome de produção** (não o de teste) e sem reset acidental no código.
- [ ] **Botão de reset / saída** funcionando; `Players.CharacterAutoLoads` conforme o menu de escolha.
- [ ] **Nenhum `print(` de debug** no cliente (rode `scripts/build/check_luau.py` e limpe os avisos).
- [ ] **Nenhum remote de teste** aberto (comandos de dar dinheiro/comprar grátis removidos).
- [ ] **Texto em português correto** em toda a UI (revisar acentuação).
- [ ] **Testado no celular de verdade**, não só no emulador do Studio (PERF-04).
- [ ] **Testado no jogo publicado** com 2 contas reais (SAL-01 a SAL-04 valem só lá).
- [ ] **Servidor de teste privado** criado para rodar este plano antes de abrir ao público.

---

## 7. Ordem sugerida de execução

1. Pré-requisitos P1–P8.
2. Rode `python3 scripts/build/check_luau.py` — se der erro, corrija antes de testar no Studio.
3. DAT → LAD → EMP → LOJ → VEI (o caminho do loop principal).
4. ASS → PRO → POL (o loop de facção/polícia).
5. HUD → CMD → SAL → ERR.
6. SEG (com cliente modificado) — **antes** de qualquer publicação.
7. PERF e 2P.
8. Checklist de publicação.
