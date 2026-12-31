# 01 — Pesquisa: tipos de RP no Roblox

Documento de apoio ao **Vermelho RP**. Objetivo: mapear os subgêneros de roleplay que funcionam
no Roblox, comparar custo e retorno, e justificar a escolha feita em `CONCEITO.md`.

Todo número de visitas/jogadores aqui é **(estimativa)** de memória — não houve consulta à web
neste documento. Ordens de grandeza servem para comparação, não para relatório.

---

## 1. Panorama dos subgêneros de RP

### 1.1 Cidade / vida real (city RP / life sim)

- **O que é**: um mapa de cidade aberto onde o jogador tem casa (ou spawn), carro, dinheiro e
  empregos. Não há objetivo imposto: o jogo é o sandbox social. É o "chão" sobre o qual os outros
  subgêneros se montam.
- **Exemplos**: Brookhaven RP, Welcome to Bloxburg, VIDA, Cidade Alta (BR), Life in Prison? (não).
- **Escala**: Brookhaven é o maior jogo de RP do Roblox, com mais de 50 bilhões de visitas e picos
  de 400 mil jogadores simultâneos **(estimativa)**. Bloxburg passou de 10 bilhões antes de virar
  gratuito **(estimativa)**.
- **Loop**: entra → escolhe roupa/casa → pega um carro → encontra amigos → faz um emprego curto →
  compra algo cosmético → anda pela cidade → sai.
- **O que traz de volta**: progressão lenta de dinheiro e casa, atualizações de mapa, e
  principalmente **os amigos** — o jogador volta porque a turma está lá, não pelo jogo em si.
- **Dificuldade técnica**: **média**. O mapa é a maior parte do trabalho (a construção de 6 quadras
  com fachadas leva mais tempo que o código). Os sistemas são simples: dinheiro, inventário,
  veículo, porta de casa.
- **Aviso**: cidade pura é o subgênero mais **saturado** do Roblox. Sem um diferencial, um jogo
  novo disso morre com 3 jogadores na primeira semana.

### 1.2 Facção — polícia x ladrão (cops and robbers)

- **O que é**: dois times permanentes no mesmo mapa: um lado comete crime (assalto, roubo, fuga) e
  o outro persegue, prende e recebe bônus. O conflito é o conteúdo.
- **Exemplos**: Jailbreak, Mad City, Da Hood, Cidade Alta (BR), Emergency Response: Liberty County
  (versão mais séria, com bombeiro e EMS).
- **Escala**: Jailbreak e Mad City acumulam bilhões de visitas cada **(estimativa)**; Da Hood é o
  referencial do "street RP" e mantém dezenas de milhares de simultâneos **(estimativa)**.
- **Loop**: escolhe lado → pega arma/ferramenta → comete crime ou patrulha → foge ou persegue →
  morre, é preso ou escapa → recebe dinheiro/reputação → compra arma/carro melhor.
- **O que traz de volta**: **conflito com outras pessoas**. Cada rodada é diferente porque o
  adversário é humano. É o subgênero com maior retenção por sessão: partidas de 20 a 40 minutos
  emendadas.
- **Dificuldade técnica**: **média-alta**. Precisa de mapa com rotas (becos, atalhos), sistema de
  procurado, veículo que persegue, combate simples e balanceamento — mas o combate pode ser
  deliberadamente fraco (pistola de dano baixo + bastão) e continuar divertido.
- **Aviso**: é onde o **griefing** e o exploit aparecem primeiro. Toda regra de dinheiro e de dano
  tem que viver no servidor.

### 1.3 Escola / colégio (school RP)

- **O que é**: colégio com sala de aula, professor, aluno, intervalo, diretoria. O RP é
  adolescentes interpretando adolescentes.
- **Exemplos**: School RP (vários com esse nome), Roblox High School (clássico, hoje legado),
  e a escola dentro do Brookhaven.
- **Loop**: entra → pega aula (mini-game de espera) → ganha mesada → compra roupa → brinca no
  intervalo → briga → vai para a detenção → sai.
- **O que traz de volta**: grupo social fechado, "turma". Muito forte para 10 a 13 anos.
- **Dificuldade técnica**: **baixa**. Salas retangulares, um sistema de aula por timer, mochila,
  loja de roupa. Provavelmente o MVP mais barato de todos.
- **Aviso**: público muito jovem, moderação de chat é obrigatória e o teto de monetização é baixo —
  quase ninguém paga por item de escola.

### 1.4 Família (family RP)

- **O que é**: adoção, casa, filhos, pais, tarefas domésticas. O vínculo familiar é o conteúdo.
- **Exemplos**: Adopt Me! (o gigante do nicho, mais de 30 bilhões de visitas — **estimativa**),
  famílias dentro de Brookhaven e Bloxburg.
- **Loop**: entra → escolhe ser pai ou filho → cuida de casa/bicho → ganha dinheiro por tarefa →
  compra móvel/pet → cresce e adota.
- **O que traz de volta**: colecionismo (pets, móveis) e o vínculo criado com outros jogadores.
- **Dificuldade técnica**: **média**. Casa com posse de móveis exige sistema de placement (encostar
  objeto em parede/grade), que é chato de fazer bem.
- **Aviso**: o sucesso do Adopt Me! vem do **colecionável**, não do RP familiar. Copiar o RP sem o
  colecionável entrega um jogo sem motivo para voltar.

### 1.5 Hospital / médico (medical RP)

- **O que é**: hospital com médico, enfermeiro, paciente, ambulância. Em geral vive acoplado a um
  jogo de emergência/polícia.
- **Exemplos**: Emergency Response: Liberty County (o EMS é o melhor executado), Hospital RP
  (título genérico, vários). No Brasil, o tema aparece dentro de Cidade Alta/VIDA.
- **Loop**: entra → recebe chamado → dirige a ambulância → atende → leva ao hospital → recebe
  salário → sobe de cargo.
- **O que traz de volta**: a sensação de "ser útil" e a corrida contra o tempo do chamado.
- **Dificuldade técnica**: **média**. Precisa de sistema de chamado (fila com distância), maca,
  cura, e integração com o sistema de dano do resto do jogo.
- **Aviso**: sozinho não sustenta um jogo. Só funciona como **terceiro lado** de um jogo de
  facção que já tem jogadores feridos.

### 1.6 Corrida / street racing

- **O que é**: carros customizados, racha noturno, drift, aposta. O RP aqui é "a cultura da rua".
- **Exemplos**: Midnight Racing: Tokyo, Drift Paradise, Car Crushers 2 (não é RP, mas é o
  referencial de carro), e o modo corrida dentro de Mad City.
- **Escala**: Midnight Racing: Tokyo passou de 1 bilhão de visitas e picos de 30 a 40 mil
  simultâneos **(estimativa)**.
- **Loop**: compra/grita carro → tune (motor, turbo, pintura) → entra na fila de corrida → corre →
  ganha dinheiro → compra peça melhor → corre de novo.
- **O que traz de volta**: **progressão de garagem**. É o subgênero com a progressão mais viciante,
  porque cada peça muda um número que o jogador sente na mão.
- **Dificuldade técnica**: **alta**. Física de carro boa no Roblox é difícil: `VectorForce`,
  `AlignOrientation`, suspensão por raycast. Errar aí deixa o carro "de sabão" e o jogador sai.
- **Aviso**: exige mapa longo (pista de 3 a 5 mil studs) e tuning — duas coisas caras.

### 1.7 Milícia / exército (military RP)

- **O que é**: base militar, patente, treinamento, tiro ao alvo, operação contra outro time.
- **Exemplos**: Military Roleplay e variantes ("US Military RP", "Marines RP"); no Brasil, o tema
  aparece em jogos de "exército brasileiro" de nicho.
- **Escala**: nicho. Não existe um hit de massa comparável a Brookhaven; os maiores ficam na casa
  de centenas a poucos milhares de simultâneos **(estimativa)**.
- **Loop**: entra → faz treinamento → ganha patente → pega arma melhor → participa de operação →
  sobe de cargo.
- **O que traz de volta**: **hierarquia e status**. Patente visível no nome é um ímã poderoso.
- **Dificuldade técnica**: **média**. Mapa fechado (base), farda, arma, formação. O difícil é a
  organização humana (escalas de oficial), não o código.
- **Aviso**: público pequeno no Brasil e muito dependente de staff. Não é primeiro projeto.

### 1.8 Restaurante / trabalho (job RP / tycoon de serviço)

- **O que é**: o jogador executa uma tarefa de trabalho curta e repetível (servir pizza, cozinhar,
  lavar prato, entregar) para ganhar dinheiro.
- **Exemplos**: Work at a Pizza Place (clássico, bilhões de visitas — **estimativa**),
  Restaurant Tycoon 2, e os empregos dentro de Bloxburg.
- **Loop**: escolhe emprego → vai ao ponto → executa um mini-game de 20 a 60 segundos → recebe
  salário → compra item → troca de emprego.
- **O que traz de volta**: é o **motor de dinheiro** de qualquer jogo de cidade. Sozinho é raso,
  mas é o que dá sentido econômico ao resto.
- **Dificuldade técnica**: **baixa**. Um ponto no mapa, um `ProximityPrompt`, um timer, um
  pagamento validado no servidor. É a peça mais barata e mais importante do MVP.
- **Aviso**: sem progressão depois do salário, o jogador faz 3 vezes e nunca mais.

### 1.9 Fantasia / medieval (fantasy / medieval RP)

- **O que é**: reino, taverna, guilda, classe (guerreiro, mago), missão. RP com camada de RPG.
- **Exemplos**: Vesteria, Deepwoken (RPG, não RP puro), e vários "Kingdom RP" menores.
- **Loop**: cria personagem → escolhe classe → faz missão → sobe nível → compra equipamento →
  entra em guilda → PvP.
- **O que traz de volta**: progressão de nível e loot. Retenção altíssima quando funciona.
- **Dificuldade técnica**: **alta**. Precisa de combate com hitbox e habilidade, IA de inimigo,
  balanceamento e muito conteúdo (missão, item, inimigo) — conteúdo é o custo que mata projeto
  pequeno.
- **Aviso**: totalmente fora do escopo do Vermelho RP. Citado para constar.

### 1.10 Prisão (prison RP) — bônus

- **O que é**: presos e guardas dentro de uma penitenciária. Fugir é o objetivo do preso.
- **Exemplos**: Prison Life, Redwood Prison, e o modo prisão do Jailbreak.
- **Loop**: preso → trabalha ou cava túnel → foge → guarda persegue → recaptura ou fuga.
- **Dificuldade técnica**: **baixa-média** (mapa pequeno, dois times, uma saída secreta).
- **Uso no Vermelho RP**: o **modo preso** é um sistema, não um jogo. Cabe como destino da
  abordagem policial, e é barato: uma sala, um portão, um timer.

---

## 2. Comparação dos subgêneros

Mapa = tamanho aproximado da área jogável no MVP. Sistemas = quantos sistemas distintos precisam
existir para o jogo ser jogável (não "completo"). Tempo = 1 dev iniciante, meio período, já
sabendo o básico de Luau e Rojo.

| Subgênero | Mapa (studs) | Sistemas no MVP | Tempo p/ 1 dev iniciante | Monetização | Concorrência |
|---|---|---|---|---|---|
| Cidade / vida real | 1.000 x 1.000 a 2.000 x 2.000 | 6 a 8 | 6 a 10 semanas | **Alta** (casa, carro, roupa) | **Saturada** |
| Facção polícia x ladrão | 1.200 x 1.200 (o mesmo da cidade) | 7 a 9 | 5 a 8 semanas | Alta (arma skin, carro, boost) | Alta, mas com espaço BR |
| Escola / colégio | 400 x 400 (prédio) | 4 a 5 | 3 a 5 semanas | Baixa | Média |
| Família | 600 x 600 + casas | 5 a 7 | 4 a 7 semanas | Média (pet, móvel) | Alta (Adopt Me!) |
| Hospital / médico | 500 x 500 + ambulância | 5 a 6 | 4 a 6 semanas | Baixa | Baixa sozinho |
| Corrida / street racing | 3.000 a 5.000 de pista | 7 a 10 | 8 a 14 semanas | **Alta** (tuning) | Média-alta |
| Milícia / exército | 800 x 800 (base) | 5 a 7 | 4 a 7 semanas | Baixa-média | Baixa |
| Restaurante / trabalho | 0 (ponto no mapa) | 2 a 3 | 1 a 2 semanas | Baixa | Baixa (é peça, não jogo) |
| Fantasia / medieval | 2.000 x 2.000+ | 10 a 14 | 16+ semanas | Alta | Alta |
| Prisão | 500 x 500 | 3 a 4 | 2 a 3 semanas | Baixa | Média (legado) |

Leitura rápida da tabela:

- **Melhor retorno por semana de trabalho**: cidade + trabalho + facção, nessa ordem de construção.
- **Pior retorno para iniciante**: fantasia e corrida — o custo está na física e no conteúdo, não
  no código de rede.
- **Mais barato de terminar**: trabalho e prisão. Ambos são *sistemas* que entram dentro de um
  jogo maior, e é exatamente assim que o Vermelho RP vai usá-los.
- **Mais saturado**: cidade pura. É por isso que o Vermelho RP não é "só cidade".

---

## 3. Recomendação para o Vermelho RP

**Combinação: cidade/vida real (base) + facção polícia x ladrão (diferencial).**

Já está fixada em `CONCEITO.md`, e a pesquisa confirma a escolha por três motivos.

**3.1 Menor custo técnico por unidade de diversão.**
Os dois subgêneros compartilham o mesmo mapa, o mesmo sistema de veículo e o mesmo sistema de
dinheiro. A facção **não adiciona um segundo jogo**: ela reusa a cidade e acrescenta três sistemas
(procurado, assalto, abordagem). O custo real da facção sobre a cidade é da ordem de 30 a 40%,
enquanto o da corrida sobre a cidade seria de 80% (física nova, pista nova, tuning novo). Escola
seria mais barata que a facção, mas entrega um jogo de teto baixo.

**3.2 Maior retenção.**
Cidade sozinha retém pelo social; facção retém pelo **conflito**. Um jogo com dois lados gera
história ("o cara roubou o posto e a polícia não pegou"), e história é o que faz o jogador voltar
e trazer o amigo. Nenhum outro subgênero combina retenção social com retenção de progressão tão
bem com tão pouco sistema.

**3.3 Público brasileiro.**
O imaginário de "farda ou máscara" é forte aqui: favela, viatura, abordagem, fuga de moto. Os
concorrentes brasileiros já provaram o apetite (Cidade Alta, VIDA), mas atendem um público mais
velho com regras e whitelist. Existe uma faixa de 10 a 16 anos querendo o mesmo tema **sem**
burocracia de entrada — e essa faixa é a maioria do Roblox brasileiro.

**O que fica de fora, e por quê**: escola (teto baixo), família (exige colecionável para
funcionar), hospital (precisa de jogadores feridos — só faz sentido depois, como terceiro lado),
corrida (física cara), militar (público pequeno), fantasia (fora de escopo).

---

## 4. Concorrentes brasileiros: o que fazem bem e o que fazem mal

Referências: **Cidade Alta** (o RP brasileiro mais conhecido), **VIDA**, e a fatia brasileira de
**Brookhaven** e **Bloxburg**. Números exatos de cada um não estão disponíveis aqui; a leitura
abaixo é qualitativa, baseada no que esses jogos oferecem ao jogador **(estimativa)**.

### 4.1 O que fazem bem

- **Imersão de cenário**: mapa com cara de cidade brasileira de verdade — laje, muro, banca,
  placa escrita em português. Isso o jogador americano não faz.
- **Seriedade do RP**: regras de conduta, whitelist, punição por "quebrar o personagem". Cria
  comunidade comprometida.
- **Economia com peso**: carro e casa são caros, então conquistar dói e vale.
- **Organização por facção**: hierarquia, corporação, farda com patente. Gera pertencimento.
- **Evento ao vivo**: ação da polícia em horário marcado junta todo mundo no mesmo lugar.

### 4.2 O que fazem mal

- **Entrada burocrática**: formulário, entrevista, Discord obrigatório, espera. Para um jogador de
  12 anos, isso é o fim antes do começo.
- **Mapa vazio fora do horário de pico**: sem jogador por perto não há RP, e a cidade vira deserto.
- **Peso técnico**: mapas grandes e muitos assets travam celular fraco — e a maioria do público
  brasileiro joga no celular.
- **Pay-to-win disfarçado**: carro exclusivo pago que é mais rápido que qualquer coisa do jogo.
- **Nada para fazer sozinho**: se os amigos não estão online, não existe loop.
- **Sem progressão visível**: RP puro, sem patente ou nível, dá ao novato a sensação de que nada
  avança.

### 4.3 Cinco oportunidades concretas para o Vermelho RP

1. **Entrada em 30 segundos, sem whitelist.** Spawn com três botões (Civil / Polícia / Facção) e
   já está jogando. Zero formulário, zero Discord. É a maior brecha do mercado brasileiro.
2. **Mobile-first de verdade.** Mapa de 1.200 x 1.200 (contra mapas bem maiores dos concorrentes),
   menos de 15 mil triângulos visíveis por quadra, UI de 3 elementos, alvo de carregar em menos de
   20 segundos e rodar a 30 FPS em celular de entrada. Isso vira argumento de venda.
3. **Loop que funciona sozinho.** Emprego de 60 segundos disponível sempre, e um assalto de NPC
   (não de jogador) como alternativa. O jogador nunca fica sem o que fazer esperando alguém entrar.
4. **Patente visível no nome.** Reputação que sobe a cada assalto/abordagem vira tag no personagem
   (`[03]`, `[CAP]`). Status público é o motor de retenção mais barato que existe — nenhum
   concorrente brasileiro mostra isso de forma legível no mapa.
5. **Monetização só cosmética + assinatura.** Roupa, pintura de carro e passe de temporada. Nunca
   vender carro mais rápido. Em troca, o jogo ganha a reputação de "não é pay-to-win", que é
   justamente a crítica que derruba os concorrentes.

Oportunidade extra, se sobrar fôlego: **horário de rush**. Entre 19h e 22h, salário x2 e assalto
com bônus. Concentra jogadores e resolve o problema do mapa vazio — o defeito número 1 do gênero.

---

## 5. Loop central recomendado (5 passos)

1. **Entra** e escolhe o lado no spawn: **Civil**, **Polícia** ou **Facção** (3 botões, 5 segundos).
2. **Trabalha** num emprego de 60 segundos (entregador, mecânico, caixa) e **ganha** dinheiro.
3. **Gasta** em carro, roupa ou item na loja — escolha visível para os outros jogadores.
4. **Arrisca**: facção rouba 3 pontos do mapa e leva ao galpão; polícia algema o procurado e leva
   à delegacia. Isso **gera** dinheiro alto e **reputação**.
5. **Sobe de patente** com a reputação, o que **desbloqueia** carro melhor e arma melhor — e volta
   amanhã porque a patente seguinte está a dois assaltos de distância.

Ponto de equilíbrio do loop (números do MVP, todos em `GameConfig.lua`):

- Emprego: R$ 60 a R$ 120 por ciclo de 60 s.
- Assalto: R$ 250 a R$ 600, com 5 estrelas de procurado.
- Patente: 5 níveis, 100 de reputação por nível **(estimativa de ritmo)** — cerca de 2 sessões de
  20 minutos para o nível 2.
- Primeiro carro comprável: R$ 800. Ou seja, ~10 empregos ou 2 assaltos. Curto o bastante para o
  novato ver progresso no primeiro dia.

---

## 6. Sistemas necessários, em ordem de prioridade

`MVP` = sem isso o jogo não é jogável. `v1.1` / `v1.2` = depois do primeiro teste com jogadores.
A ordem abaixo é também a ordem de construção sugerida para o Scripter.

| # | Sistema | O que faz | Quando |
|---|---|---|---|
| 1 | **Dados e sessão** | `DataStore` com `pcall`, retry e perfil por jogador: dinheiro, reputação, carro, patente. Falha não trava a entrada. | MVP |
| 2 | **Config central** | `GameConfig.lua` com todos os números: preço, salário, tempo de procurado, velocidade. Nenhum número solto no código. | MVP |
| 3 | **Remotes** | `Remotes.lua` em `ReplicatedStorage` declarando todos os RemoteEvents/Functions com nome fixo. | MVP |
| 4 | **Escolha de lado** | Spawn com 3 botões; grava o lado e a farda; permite trocar só fora de combate. | MVP |
| 5 | **Dinheiro** | Autoridade única no servidor: adiciona, gasta, valida saldo. Cliente só desenha. | MVP |
| 6 | **Empregos** | 3 pontos no mapa, mini-game de 60 s, pagamento validado no servidor, cooldown. | MVP |
| 7 | **Loja e posse** | Compra de carro/roupa/item, verificação de saldo no servidor, item salvo no perfil. | MVP |
| 8 | **Veículo** | Spawn no ponto, assento, física simples, desspawn ao sair, sem duplicar carro. | MVP |
| 9 | **Procurado (wanted)** | Estrelas 1 a 5, sobe por crime, cai com o tempo, visível no nome para a polícia. | MVP |
| 10 | **Assalto** | 3 pontos roubáveis (loja, posto, banco), carregar o dinheiro, entregar no galpão, dividir recompensa. | MVP |
| 11 | **Abordagem policial** | Algemar procurado, transportar, entregar na delegacia, receber bônus e reputação. | MVP |
| 12 | **Reputação e patente** | Pontos de reputação → 5 patentes → desbloqueio de carro e arma; tag no personagem. | MVP |
| 13 | **HUD** | Dinheiro (inferior esquerdo), estrelas (superior direito), patente. 3 elementos, nada mais. | MVP |
| 14 | **Chat de comando** | `/emprego`, `/carro`, `/ajuda` — atalho para quem não acha o botão na tela. | MVP |
| 15 | **Prisão** | Sala, portão, timer de 90 s, saída; destino da abordagem. | v1.1 |
| 16 | **Combate simples** | Pistola de dano baixo e bastão; dano calculado no servidor, nunca no cliente. | v1.1 |
| 17 | **Loja de pintura / cosmético** | Cor de carro, roupa, tag. Base da monetização honesta. | v1.1 |
| 18 | **Missão diária** | 3 tarefas por dia (ex.: "faça 2 entregas"), pagamento em dinheiro e reputação. | v1.2 |
| 19 | **Evento de rush** | 19h–22h: salário x2, assalto com bônus. Concentra jogadores. | v1.2 |
| 20 | **Anti-exploit básico** | Rate limit por remote, checagem de distância, validação de estado no servidor. | v1.2 |
| 21 | **Casa própria** | Compra de casa, móveis, porta com chave. Caro, e não é o diferencial. | v2.0 |
| 22 | **Hospital / EMS** | Terceiro lado: chamado, ambulância, cura. Só faz sentido com base de jogadores. | v2.0 |
| 23 | **Corrida** | Pista, fila, tuning, aposta. Subgênero inteiro dentro do jogo — custo alto. | v2.0 |

Contagem: **14 sistemas no MVP**, o que dá de 5 a 8 semanas de trabalho para um dev iniciante
**(estimativa)** — coerente com a estimativa da tabela do item 2.

### Notas para quem for implementar

- Sistemas 1 a 5 são fundação: se o dinheiro não for 100% servidor desde a primeira linha, os
  sistemas 6 a 12 todos precisam ser reescritos depois.
- Sistemas 6, 9 e 10 formam o núcleo do loop. Se o tempo apertar, corte 11 (abordagem) antes de
  cortar qualquer um desses três — sem assalto e sem procurado, o Vermelho RP vira só cidade.
- Sistema 13 é o menor da lista e o mais visível. Faça cedo, mesmo que feio.
