# Lista de meshes e modelos do mapa — Vermelho RP

Este documento responde uma pergunta só: **para cada coisa que o mapa precisa,
faço com mesh, com Part do Studio, ou preciso modelar no Blender?**

A regra do projeto vale em cima de tudo: **a maior parte do mapa deve ser
Part**. Part é mais leve, colide melhor, abre porta, aceita `SurfaceGui`,
aceita `ClickDetector` e qualquer pessoa do time consegue editar. Mesh entra
onde ela **economiza peças** (grade de 13 barras → 1 mesh) ou onde a forma é
**impossível de fazer bem com caixa** (carro, hidrante, moto).

Legenda das colunas:

| Símbolo | Significado |
|---|---|
| **GERADO** | já existe `.obj` em `assets/meshes/` (caminho na tabela) |
| **PARTES** | fazer com Parts do Studio, **não precisa de mesh** |
| **BLENDER** | precisa de modelagem externa (malha orgânica/curva) |
| **HÍBRIDO** | casco em Part + pedaço em mesh (o mais comum) |

---

## 1. Rua e circulação

A rua é onde o jogador passa 80% do tempo. Aqui Part ganha quase sempre: calçada,
meio-fio e asfalto são caixas. O que vale mesh é o que se repete muito (poste,
placa, grade) ou o que tem forma impossível (veículo, hidrante).

| Item | Quantos | Decisão | Caminho / como fazer |
|---|---|---|---|
| Asfalto / pista | ~40 blocos | **PARTES** | `Part` com `Material = Asphalt`. Use `Terrain` só se precisar de relevo |
| Faixa de pedestre (zebrada) | 8 | **PARTES** | `Part` branca fina (0,05 de altura) sobre o asfalto, ou `Texture` |
| Meio-fio / guia | 60 | **PARTES** | `Part` cinza 1 stud de altura |
| Calçada | 40 | **PARTES** | `Part` `Concrete`, 0,5 acima da pista |
| Bueiro / ralo | 15 | **PARTES** | `Part` cilíndrica achatada + `Texture` de grade |
| Tampa de bueiro redonda | 15 | **PARTES** | `Cylinder` achatado, 1 Part cada |
| Poste de luz | 30 | **GERADO** | `prop_poste_luz.obj` |
| Poste de energia (com fios) | 12 | **PARTES** | 1 `Part` cilíndrica; os fios são `RopeConstraint`/`Beam`, não mesh |
| Placa "PARE" | 10 | **GERADO** | `prop_placa_pare.obj` + `SurfaceGui` com o texto |
| Placa de nome de rua | 10 | **PARTES** | `Part` pequena na esquina + `SurfaceGui`. Não vale mesh |
| Semáforo | 6 | **PARTES** | 3 `Part`s (poste, caixa, lente) + `PointLight`/`SurfaceGui`. Mesh aqui é exagero |
| Hidrante | 10 | **GERADO** | `prop_hidrante.obj` (4 cilindros em eixos diferentes: mesh vale) |
| Lixeira pública | 20 | **GERADO** | `prop_lixeira.obj` |
| Cone de obra | 25 | **GERADO** / PARTES | `prop_cone.obj`. Se passar de 100 no mapa, troque por `Part` cone |
| Cavalete de obra (barreira) | 8 | **PARTES** | 2 `Part`s + 1 `Part` listrada (textura) |
| Faixa de isolamento | 6 | **PARTES** | `Part` fina amarela/preto, ou `Texture` |
| Cerca / grade de terreno | 200 studs | **GERADO** | `prop_cerca.obj` (módulo de 8 studs, encaixa) |
| Muro de terreno vazio | 200 studs | **PARTES** | `Part` alta 6 studs, `Material = Brick` |
| Boca de lobo / sarjeta | 10 | **PARTES** | `Part` afundada |
| Ponto de ônibus (abrigo) | 3 | **HÍBRIDO** | Estrutura em `Part`s (4 postes + teto); só o banco interno pode ser `prop_banco_praca` |
| Placa de ponto de ônibus | 3 | **PARTES** | `Part` + `SurfaceGui` com a linha |
| Quebra-muda | 4 | **PARTES** | `Part` amarela listrada |
| Radar / lombada eletrônica | 2 | **PARTES** | Caixa + `SurfaceGui`. Pode virar mecânica de multa |
| **Carro popular** | 20+ | **GERADO** | `veiculo_carro_popular.obj` |
| **Moto** | 15+ | **GERADO** | `veiculo_moto.obj` |
| **Van** | 8 | **GERADO** | `veiculo_van.obj` |
| Ônibus urbano | 2 | **BLENDER** | Corpo precisa de janelas contínuas e curva de teto; ou monte com 8 `Part`s + `WedgePart` (aceitável) |
| Caminhão de lixo | 1 | **BLENDER** | Mesmo caso: 10 `Part`s resolve, mas fica "de blocos" |
| Caminhão de bombeiro | 1 | **BLENDER** | Idem, com escada (mesh de escada vale) |
| Viatura de polícia | 4 | **GERADO** (repintura) | Clone do `veiculo_carro_popular` com cor branca + faixa vermelha |
| Ambulância | 2 | **GERADO** (repintura) | Clone da `veiculo_van` |
| Táxi | 5 | **GERADO** (repintura) | Clone do `veiculo_carro_popular` amarelo + letreiro em `SurfaceGui` |
| Bicicleta | 3 | **BLENDER** | Quadro tubular é caro em Part; mesh vale muito |
| Placa de publicidade / outdoor | 4 | **PARTES** | Painel `Part` + `Decal` com a arte. **Nunca** mesh |

**Resumo da rua:** ~90% Part. Mesh só em veículo, poste, placa, hidrante,
lixeira, cone e grade — e todos já estão gerados.

---

## 2. Comércio (quarteirão central)

Aqui o detalhe importa: é onde o jogador entra, compra, interage. Mas *entrar*
exige porta que abre, e porta que abre é `Part` com `CanCollide` alternado —
não mesh.

| Item | Quantos | Decisão | Caminho / como fazer |
|---|---|---|---|
| Loja de rua (fachada com toldo) | 8 | **HÍBRIDO** | `loja_fachada.obj` só como **fachada colada** num prédio de `Part`s |
| Interior de loja (balcão, prateleira) | 8 | **PARTES** | `Part`s. Cliente precisa andar dentro: colisão em Part é previsível |
| Porta de vidro automática | 8 | **PARTES** | 2 `Part`s de vidro + `TweenService`. **Nunca mesh** |
| Vitrine | 8 | **PARTES** | `Part` de vidro (`Transparency 0.5`) + moldura em `Part`. Já vem na fachada |
| Letreiro de loja (texto) | 8 | **PARTES** | `Part` + `SurfaceGui` com `TextLabel`. Repintável e traduzível |
| Toldo | 8 | **GERADO** (dentro da loja) | Já está no `loja_fachada.obj` |
| Prateleira / expositor | 20 | **PARTES** | 3-4 `Part`s cada |
| Balcão de atendimento | 8 | **PARTES** | 2 `Part`s + `ProximityPrompt` |
| Caixa registradora | 8 | **PARTES** | 1 `Part` + `SurfaceGui`. Mesh = 1 peça, não compensa |
| Carrinho de supermercado | 6 | **BLENDER** | Grade de arame: só mesh resolve bem (ou 20 Parts, não vale) |
| Banco de praça (espera) | 12 | **GERADO** | `prop_banco_praca.obj` |
| Lixeira | 12 | **GERADO** | `prop_lixeira.obj` |
| Placa "ABERTO/FECHADO" | 8 | **PARTES** | `Part` + `SurfaceGui` |
| Sacada / marquise de loja | 8 | **PARTES** | `Part` laje |
| Ar-condicionado de parede | 10 | **GERADO** (dentro do prédio) | Já vem nas janelas do `predio_bloco.obj` |
| Predio comercial (3-4 andares) | 6 | **HÍBRIDO** | `predio_bloco.obj` para os **de fundo**; os entráveis, em Part |
| Escada rolante | 0 | — | Fora de escopo (cidade pequena) |
| Caixa eletrônico | 3 | **PARTES** | 2 `Part`s + `SurfaceGui`. Vira mecânica de banco |
| Placa de "aluga-se" | 5 | **PARTES** | `Part` + `SurfaceGui` |

**Resumo do comércio:** fachada em mesh (1 por loja, reaproveitada), interior
100% Part. Isso deixa o jogador andar, abrir porta e comprar sem colisão
estranha.

---

## 3. Residencial (bairro)

Casas são o item mais numeroso do mapa. Se cada casa for mesh, você paga
malha e perde a capacidade de mobiliar. Recomendação firme: **casa entrável
= Part; casa de fundo = mesh**.

| Item | Quantos | Decisão | Caminho / como fazer |
|---|---|---|---|
| Casa entrável (alugável) | 12 | **PARTES** | 6 `Part`s de parede + 2 `WedgePart` de telhado + porta `Part`. Modelo em `ReplicatedStorage` |
| Casa de fundo (não entra) | 25 | **GERADO** | `casa_simples.obj` |
| Telhado de duas águas | 12 | **PARTES** | 2 `WedgePart`s (ou 4 `Part`s rotacionadas). **Não** use mesh: é 2 peças |
| Porta de casa | 12 | **PARTES** | `Part` + `ProximityPrompt` + hinge por `TweenService` |
| Janela com vidro | 60 | **PARTES** | `Part` com `Transparency` + moldura em `Part` |
| Grade de janela | 20 | **PARTES** | 5 `Part`s finas. Mesh de grade só vale a partir de 10 barras |
| Muro de quintal | 150 studs | **PARTES** | `Part` `Brick`. Ou `prop_cerca.obj` se for grade |
| Portão de garagem | 8 | **PARTES** | `Part` + `TweenService` |
| Caixa d'água | 15 | **GERADO** (dentro da casa) | Já está no `casa_simples.obj`. Em casa entrável: 1 `Part` cilíndrica |
| Caixa de correio | 12 | **GERADO** | `prop_caixa_correio.obj` (ou `Part` se for 1 por casa) |
| Poste de luz | 20 | **GERADO** | `prop_poste_luz.obj` |
| Árvore de quintal | 20 | **BLENDER** | Tronco + copa retorcida. Alternativa aceitável: `Part` cilíndrica + 3 esferas (`Part` `Ball`) |
| Cerca viva (arbusto) | 30 | **PARTES** | `Part` verde com `Material = Grass`. **Não** mesh: 2000 triângulos por arbusto é desperdício |
| Varanda / alpendre | 12 | **GERADO** (dentro da casa) | Já no `casa_simples.obj` |
| Escada externa | 6 | **PARTES** | 5-8 `Part`s degrau. Uma `Part` inclinada também resolve |
| Placa de número da casa | 12 | **PARTES** | `Part` pequena + `SurfaceGui` |
| Cachorro (NPC) | 4 | **BLENDER** | Malha orgânica + rig. Ou um `Part` com `Decal` (feio) |
| Bicicleta na calçada | 4 | **BLENDER** | Mesma peça da rua |
| Saco de lixo na calçada | 20 | **PARTES** | `Part` `Ball` com `Material = Fabric`. Ou `BLENDER` se quiser sacola amarrotada |

**Resumo do residencial:** só a casa de fundo, a caixa de correio e o poste
viram mesh. O resto é Part. Isso é o que mantém o jogo leve em celular.

---

## 4. Posto / Quartel (área institucional)

Área com menos repetição e mais identidade — aqui vale investir em mesh porque
são poucos objetos vistos de perto.

| Item | Quantos | Decisão | Caminho / como fazer |
|---|---|---|---|
| Quartel: portão de entrada | 1 | **PARTES** | Grade em `Part` + `TweenService` para abrir. Mesh de portão que abre é problema |
| Quartel: guarita | 1 | **PARTES** | 5 `Part`s + vidro. Ou mesh se for só cenário |
| Quartel: mastro de bandeira | 1 | **PARTES** | 1 `Part` cilíndrica alta + `Part` fina para a bandeira. **Bandeira = `Decal`**, não mesh |
| Quartel: pátio de formatura | 1 | **PARTES** | `Part` grande com `Texture` de piso |
| Quartel: alojamento (prédio) | 1 | **HÍBRIDO** | `predio_bloco.obj` como casco; beliches e armários em Part |
| Quartel: beliche | 20 | **PARTES** | 4 `Part`s. Mesh não compensa |
| Quartel: armário / locker | 30 | **PARTES** | 1 `Part` + `SurfaceGui`. Ou `BLENDER` se quiser porta que abre |
| Posto de combustível: bomba | 4 | **BLENDER** | Forma orgânica com visor, mangueira, bico. É o clássico "vale mesh" |
| Posto: cobertura / toldo | 1 | **PARTES** | 1 `Part` laje + 4 `Part`s pilar |
| Posto: loja de conveniência | 1 | **HÍBRIDO** | `loja_fachada.obj` reaproveitada |
| Posto: tanque subterrâneo (tampa) | 4 | **PARTES** | `Cylinder` achatado. Não precisa mesh |
| Posto: calibrador de pneu | 2 | **PARTES** | 1 `Part` + `SurfaceGui` |
| Viatura de polícia | 4 | **GERADO** (repintura) | Clone do carro popular |
| Caminhão de bombeiro | 1 | **BLENDER** | Ver seção rua |
| Barreira de blitz (cavalete) | 6 | **GERADO** / PARTES | `prop_cone.obj` + 2 `Part`s |
| Placa de "PROIBIDO ESTACIONAR" | 8 | **PARTES** | `Part` + `SurfaceGui`. Já coberto pela placa PARE em mesh, se quiser |
| Cerca de alambrado | 100 studs | **GERADO** | `prop_cerca.obj` (módulo de 8 studs) |
| Torre de vigia | 1 | **PARTES** | 4 `Part`s + plataforma. Mesh só se for peça de destaque |
| Bandeira do Brasil (tecido) | 1 | **PARTES** | `Part` fina + `Decal` com a imagem. **Nunca** mesh: 1 imagem resolve |
| Placa de identificação do quartel | 1 | **PARTES** | `Part` + `SurfaceGui` com o brasão |

**Resumo do posto/quartel:** quase tudo Part; só a bomba de combustível e o
caminhão realmente pedem Blender. Alambrado reaproveita `prop_cerca.obj`.

---

## 5. Praia / Parque (área de lazer)

Área onde a malha orgânica aparece — e é onde eu **não** consigo entregar bem
com geometria procedural. Aqui o Blender é honestamente necessário.

| Item | Quantos | Decisão | Caminho / como fazer |
|---|---|---|---|
| Areia da praia | 1 | **PARTES** | `Part` grande `Material = Sand`, ou `Terrain` |
| Água do mar | 1 | **PARTES** | `Terrain` water ou `Part` com `Transparency 0.3` |
| Calçadão | 1 | **PARTES** | `Part` + `Texture` de mosaico |
| Banco de praça | 15 | **GERADO** | `prop_banco_praca.obj` |
| Lixeira | 15 | **GERADO** | `prop_lixeira.obj` |
| Poste de luz | 12 | **GERADO** | `prop_poste_luz.obj` |
| **Palmeira** | 20 | **BLENDER** | Tronco curvo + folhas em leque. **Impossível** com caixa. Alternativa barata: `Part` cilíndrica curva (3 `Part`s) + 6 `Part`s folha achatadas |
| Árvore comum | 25 | **BLENDER** | Igual à árvore do quintal |
| Arbusto / moita | 30 | **PARTES** | `Part` `Ball` verde achatada com `Material = Grass` |
| Grama do parque | 1 | **PARTES** | `Part` `Material = Grass` ou `Terrain` |
| Quiosque / barraca de praia | 4 | **PARTES** | 4 `Part`s + teto `Part` + `SurfaceGui` no cardápio |
| Guarda-sol | 8 | **BLENDER** | Copa cônica com 8 gomos. Alternativa: `Part` cone achatada (aceitável de longe) |
| Cadeira de praia | 12 | **PARTES** | 3 `Part`s. Ou `BLENDER` se quiser tecido |
| Caminhão de sorvete | 1 | **GERADO** (repintura) | Clone da `veiculo_van` |
| Píer de madeira | 1 | **PARTES** | `Part`s de tábua. **Não** mesh: são 30 caixas |
| Boia / salva-vidas | 4 | **PARTES** | `Part` toro (torus não existe em Part → 8 `Part`s curtos, ou `BLENDER`) |
| Placa "PERIGO: AFOGAMENTO" | 4 | **GERADO** | `prop_placa_pare.obj` com `SurfaceGui` diferente |
| Coreto / palco do parque | 1 | **PARTES** | 8 `Part`s + telhado. Mesh vale se for peça de destaque da praça |
| Fonte de água | 1 | **BLENDER** + Part | Bacia em `Part` cilíndrica; bica e estátua em mesh. Água = `ParticleEmitter` |
| Churrasqueira pública | 3 | **PARTES** | 3 `Part`s |
| Campo de futebol de várzea | 1 | **PARTES** | `Part` verde + `Texture` de linha. Trave = 6 `Part`s |
| Trave de gol | 2 | **PARTES** | 3 `Part`s cilíndricas. Mesh não compensa |
| Placa de trânsito de praia | 6 | **GERADO** | `prop_placa_pare.obj` recolorida |
| Sorveteiro (carrinho) | 2 | **BLENDER** | Forma com curva e rodinha; ou `Part`s |

**Resumo da praia/parque:** é a área com mais itens em Blender (palmeira, árvore,
guarda-sol, boia). Mas dá para lançar o mapa com alternativas em `Part` e
substituir depois — o jogador não deixa de jogar porque a palmeira é de blocos.

---

## 6. Itens para preencher o mapa (não por área)

| Item | Decisão | Observação |
|---|---|---|
| **Céu / iluminação** | **PARTES** (nada) | `Lighting`: `ClockTime`, `Atmosphere`, `Sky`. Não é modelagem |
| Chão do mundo (baseplate) | **PARTES** | 1 `Part` gigante `Material = Ground` |
| **NPCs (pedestre, policial, caixa)** | **GERADO** | `r6_conjunto.obj` como manequim parado, ou R6 padrão com `Humanoid` |
| **Avatar do jogador** | **PARTES** (nada) | R6 padrão do Roblox + `Shirt`/`Pants`. Não troque por mesh: quebra o catálogo de roupa |
| Placa de rua com nome | **PARTES** | `SurfaceGui`. Texto nunca vai em mesh |
| Outdoor / painel de anúncio | **PARTES** | `Decal`. Nunca mesh |
| Letreiro luminoso (neon) | **PARTES** | `Part` com `Material = Neon` |
| Porta de qualquer tipo | **PARTES** | Sempre. Mesh não abre |
| Janela que abre | **PARTES** | Sempre |
| Escada | **PARTES** | Sempre |
| Corrimão | **PARTES** | 2 `Part`s por trecho |
| Telhado | **PARTES** (WedgePart) | Sempre, exceto onde já vem na casa de fundo |
| Piso interno | **PARTES** | `Part` + `Texture` |
| Tapete | **PARTES** | `Part` fina + `Texture` |
| Quadro na parede | **PARTES** | `Part` + `Decal` |
| Lâmpada / lustre | **PARTES** | `Part` + `PointLight` |
| Vaso de planta | **PARTES** | `Cylinder` + `Part` bola (ou `BLENDER` para planta caída) |
| Planta de vaso (folhagem) | **BLENDER** | Folha não é caixa. Alternativa: 3 `Part`s achatadas |
| Cerca de arame farpado | **PARTES** | `Part`s finas cruzadas, ou `prop_cerca.obj` |
| Fio / cabo elétrico | **PARTES** | `Beam`/`RopeConstraint`. Nunca mesh |
| Tapume de obra | **PARTES** | `Part` + `Texture` |
| Contêiner de obra | **PARTES** | 1 `Part` + `Texture` (ou `BLENDER` se quiser ondulação) |
| Caçamba de entulho | **PARTES** | 1 `Part` + `Texture` |
| Placa de "CUIDADO: CÃO" | **PARTES** | `SurfaceGui` |
| Rede de proteção de quadra | **PARTES** | `Part` com `Transparency` + `Texture` de malha |

---

## 7. Contagem final — o que falta de verdade

Do que o mapa precisa, o balanço honesto:

| Situação | Itens | Comentário |
|---|---|---|
| **Já gerado** | 19 meshes, 13.272 triângulos | veículos, props, construções, R6 |
| **Fazer com Part** | ~70% do mapa | piso, parede, porta, janela, telhado, escada, letreiro, decoração |
| **Precisa de Blender** | 12 itens | palmeira, árvore, arbusto orgânico, guarda-sol, boia, bicicleta, carrinho de supermercado, bomba de gasolina, ônibus, caminhão de lixo, caminhão de bombeiro, cachorro |

### Os 12 itens que precisam de Blender, por prioridade

1. **Palmeira** (praia) — 20 cópias, é a cara da área de lazer
2. **Árvore comum** — 45 cópias (quintal + parque)
3. **Ônibus urbano** — 2 cópias, mas é o veículo mais visível
4. **Bomba de combustível** — 4 cópias, é o objeto-chave do posto
5. **Guarda-sol** — 8 cópias, praia
6. **Bicicleta** — 7 cópias (rua + quintal)
7. **Caminhão de bombeiro** — 1, mas é peça de destaque
8. **Caminhão de lixo** — 1, emprego de gari
9. **Boia / salva-vidas** — 4, praia
10. **Carrinho de supermercado** — 6, comércio
11. **Cachorro (NPC)** — 4, precisa rig para andar
12. **Fonte do parque** — 1, peça de destaque da praça

Qualquer um desses pode ser **substituído por aproximação em Part** e o mapa
funciona. O caminho recomendado: lançar com aproximação em Part, e ir trocando
por mesh conforme o Blender produzir. Ver `docs/02-guia-blender.md`.

---

## 8. Resumo de uma linha por área

- **Rua:** Part para tudo que é plano; mesh para veículo, poste, placa, hidrante.
- **Comércio:** fachada em mesh, interior 100% Part (porta precisa abrir).
- **Residencial:** casa entrável em Part; casa de fundo em mesh.
- **Posto/Quartel:** Part quase total; só bomba e caminhão pedem Blender.
- **Praia/Parque:** a área mais dependente de Blender; dá para lançar com
  aproximação em Part e trocar depois.
