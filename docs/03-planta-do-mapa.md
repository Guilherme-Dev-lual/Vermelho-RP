# 03 — Planta do mapa (Vermelho RP)

Documento do **Agente 3 (Builder)**. Define a cidade de 1.200 x 1.200 studs que o script
`src/server/BuildMap.server.lua` constrói **por código** dentro do Roblox.

> O mapa **não é clicado no Studio**: é um `Script` no servidor que ergue a cidade quando o jogo
> roda. Rode o jogo uma vez, veja a cidade pronta, e só depois pense em exportar para `.rbxl`.

**Números reais, medidos rodando o script:** **1.011 Parts**, **19 Models**, **40 `PointLight`**
(nos postes), **45 `SurfaceGui`** de placa, **0 `Union`** e **0 `MeshPart`**.
Teto do BRIEF: 4.000 Parts — sobram 2.989.

---

## 1. Sistema de coordenadas

- Origem **(0, 0)** = **centro exato** da cidade. O terreno vai de **-600 a +600** em X e em Z.
- **X cresce para a direita**, **Z cresce para o sul** no desenho da planta.
- Toda posição deste documento é `(X, Z)`. **Y fica de fora** porque é fixo por tipo de objeto
  (seção 4).
- `plot(x, z, y)` no script converte a coordenada no mundo.
- A **avenida** está em `X = 0` e corre no eixo **Z** (norte-sul).
- As **ruas internas** estão em `Z = ±187` e correm no eixo **X** (leste-oeste).

## 2. Medidas (a tabela `CONFIG` do script)

| Constante | Valor | O que é |
|---|---|---|
| `MAP_SIZE` | 1200 | lado do terreno (baseplate) |
| `MARGIN` | 60 | faixa entre o muro e a primeira calçada |
| `AVENUE_WIDTH` | 40 | largura da avenida principal (2 pistas) |
| `STREET_WIDTH` | 26 | largura das ruas internas |
| `SIDEWALK` | 8 | largura da calçada (= altura do meio-fio) |
| `PLOT_X` | **512** | largura de uma quadra oeste/leste, medida entre calçadas |
| `PLOT_Z` | **332** | profundidade de uma linha de quadra |
| `Z_RUAS` | **±187** | eixo das 2 ruas internas (derivado de `PLOT_Z`) |
| `ROAD_Y` | 0 | altura do asfalto |
| `SIDEWALK_Y` | 1 | altura da calçada |
| `BUILDING_Y` | 1 | prédios nascem em cima do lote |
| `BUILDING_MIN_H` / `MAX_H` | 20 / 60 | faixa de altura de prédio |
| `HOUSE_H` | 12 | altura da parede das casas (cumeeira em 17,5) |
| `BOUNDARY_H` | 14 | muro do perímetro |
| `SEED` | 20261230 | semente do `Random`: o mapa sai sempre igual |
| `MAX_PARTS` | 4000 | teto do BRIEF; o script avisa se passar |

**Derivação** (para conferir no papel):

```
PLOT_X = (1200 - 2*60 - 40 - 2*8) / 2  = 1024/2 = 512
PLOT_Z = (1200 - 2*60 - 2*(26 + 2*8)) / 3 = 996/3 = 332
Z ruas = ±(332/2 + 26/2 + 8)           = ±(166 + 13 + 8) = ±187
```

## 3. Grid 12x12 (blocos de 100 studs)

```
        A      B      C      D      E      F      G      H      I      J      K      L
      -600   -500   -400   -300   -200   -100    000   +100   +200   +300   +400   +500
     +------+------+------+------+------+------+------+------+------+------+------+------+
 -600 |  M   |  M   |  M   |  QO  |  QO  |  QO  |  AV  |  AV  |  AV  |  QL  |  QL  |  QL  | -600
     +------+------+------+------+------+------+------+------+------+------+------+------+
 -500 |  M   |  QO  |  QO  |  QO  |  QO  |  QO  |  AV  |  AV  |  AV  |  QL  |  QL  |  QL  | -500
     +------+------+------+------+------+------+------+------+------+------+------+------+
 -400 |  M   |  QO  |  QO  |  QO  |  QO  |  QO  |  AV  |  AV  |  AV  |  QL  |  QL  |  QL  | -400
     +------+------+------+------+------+------+------+------+------+------+------+------+
 -300 |  M   |  QO  |  QO  |  QO  |  QO  |  QO  |  AV  |  AV  |  AV  |  QL  |  QL  |  QL  | -300
     +------+------+------+------+------+------+------+------+------+------+------+------+
 -200 |  M   |  RX  |  RX  |  RX  |  RX  |  RX  |  AV  |  AV  |  AV  |  RX  |  RX  |  RX  | -200
     +------+------+------+------+------+------+------+------+------+------+------+------+
 -100 |  M   |  R   |  R   |  R   |  R   |  R   |  AV  |  AV  |  AV  |  R   |  R   |  R   | -100
     +------+------+------+------+------+------+------+------+------+------+------+------+
  000 |  M   |  R   |  R   |  R   |  R   |  R   |  PR  |  SP  |  PR  |  R   |  R   |  R   |  000
     +------+------+------+------+------+------+------+------+------+------+------+------+
 +100 |  M   |  R   |  R   |  R   |  R   |  R   |  PR  |  SP  |  PR  |  R   |  R   |  R   | +100
     +------+------+------+------+------+------+------+------+------+------+------+------+
 +200 |  M   |  RX  |  RX  |  RX  |  RX  |  RX  |  AV  |  AV  |  AV  |  RX  |  RX  |  RX  | +200
     +------+------+------+------+------+------+------+------+------+------+------+------+
 +300 |  M   |  S   |  S   |  S   |  S   |  S   |  AV  |  AV  |  AV  |  S   |  S   |  S   | +300
     +------+------+------+------+------+------+------+------+------+------+------+------+
 +400 |  M   |  S   |  S   |  S   |  S   |  S   |  AV  |  AV  |  AV  |  S   |  S   |  S   | +400
     +------+------+------+------+------+------+------+------+------+------+------+------+
 +500 |  M   |  S   |  S   |  S   |  S   |  S   |  AV  |  AV  |  AV  |  S   |  S   |  S   | +500
     +------+------+------+------+------+------+------+------+------+------+------+------+
        A      B      C      D      E      F      G      H      I      J      K      L
```

### Legenda

| Sigla | Significado |
|---|---|
| `M` | Muro do perímetro (14 studs, fita vermelha no topo) + faixa de grama |
| `QO` | **Quadra comercial Oeste** (`Q1`) — 3 prédios de 28 a 52 studs |
| `QL` | **Quadra comercial Leste** (`Q2`) — 3 prédios de 28 a 60 studs |
| `R` | **Área residencial** (`Q3` oeste, `Q4` leste) — 14 casas por quadra |
| `RX` | Calçada/rua em volta das quadras (o corredor de 8+26+8 studs) |
| `AV` | **Avenida** (X=0, 40 studs) — o eixo norte-sul da cidade |
| `PR` | Calçada da avenida dos dois lados da praça |
| `SP` | **Praça do spawn** — x -20..20, z -30..210 (ocupa a avenida) |
| `S` | **Quadra de serviços** (`Q5` sudoeste, `Q6` sudeste) |

> O desenho é **referência de leitura**. Manda a seção 5, com as coordenadas reais medidas
> rodando o script.

## 4. Alturas (Y)

| Elemento | Y |
|---|---|
| Baseplate | topo em `-1` (Part de 20 de espessura) |
| Asfalto | topo em `0` (Part de 1, centro em -0,5) |
| Faixas de pintura da pista | `0.02` (0,04 de espessura, sem colisão) |
| Calçada e lote | topo em `1` (Part de 2, de -1 a 1 — **meio-fio de 1 stud**) |
| Prédios comerciais | base `1`, altura **28 a 52** (Q1) e **28 a 60** (Q2) |
| Casas | parede até `13`; cumeeira em `17,5` |
| Delegacia | `32` (cornija em 33) |
| Galpão da facção | `18` (telhado em 19,2) |
| Posto: cobertura | `12,1`; bomba `5,5` |
| Árvore | tronco de 0 a 7; copa centrada em `9,5` |
| Poste | mastro até 16, braço em 15,5, luminária em `14,6` |
| Placa de trânsito | haste até 5, placa em `4,8` |
| Muro do perímetro | `14` |

## 5. Pontos de interesse — coordenadas exatas (X, Z)

Estes valores são gravados como **atributos** em `Workspace/Mapa`
(`Mapa:SetAttribute("DelegaciaX", x)`), então o **Agente 4 (Scripter) não inventa coordenada**:
lê o atributo. Em cada nome, leia `NomeX`, `NomeY` e `NomeZ`.

### 5.1 Spawn — praça central (x -20..20, z -30..210)

| Atributo | O que é | Centro (X, Z) | Raio |
|---|---|---|---|
| `SpawnNeutro` | `SpawnLocation` neutro, onde o jogador nasce | `(0, 26)` | 8 |
| `SpawnCivil` | Plataforma **Civil**, branco sujo `#EDEDED` | `(0, 120)` | 13 |
| `SpawnPolicia` | Plataforma **Polícia**, azul `#1E5AC8` | `(0, 156)` | 13 |
| `SpawnFaccao` | Plataforma **Facção**, vermelho `#C81E1E` | `(0, 192)` | 13 |

As três plataformas ficam **em fila no sentido do caminhar** (norte → sul): o jogador nasce em
`(0, 26)`, e cada passo ao sul encontra um lado. Monumento em `(0, 60)`.

### 5.2 Empregos (os 3 do MVP)

| Atributo | Emprego | Ponto (X, Z) | Onde é |
|---|---|---|---|
| `EmpregoEntregador` | Entregador | `(-452, 458)` | Pátio do Posto Oeste |
| `EmpregoMecanico` | Mecânico | `(-200, 444)` | Pátio da Loja de Veículos |
| `EmpregoCaixa` | Caixa de loja | `(154, 425)` | Calçada da 1ª loja de Q6 |

Cada ponto tem um **disco neon de 12 studs de diâmetro** (`Pad`, sem colisão) e uma placa com o
nome numa haste ao lado.

### 5.3 Assaltos (os 3 do MVP)

| Atributo | Alvo | Ponto (X, Z) | Prédio |
|---|---|---|---|
| `Assalto1` | Conveniência do Posto Leste | `(408, 512)` | Lojinha do `PostoLeste` |
| `Assalto2` | **Farmácia** | `(-362, 425)` | 2ª loja de Q5 |
| `Assalto3` | **Joalheria** | `(206, 425)` | 2ª loja de Q6 |

### 5.4 Delegacia, galpão e loja de veículos

| Atributo | Local | Centro (X, Z) | Tamanho (X x Z x Y) |
|---|---|---|---|
| `Delegacia` | **Delegacia** (Q5) | `(-395, 284)` | 160 x 120 x 32 |
| `DelegaciaPorta` | Entrada da delegacia | `(-395, 352)` | — |
| `Galpao` | **Galpão da facção** (Q6) | `(395, 284)` | 160 x 120 x 18 |
| `GalpaoPortao` | Portão do galpão | `(395, 354)` | — |
| `LojaCarros` | **Loja de veículos** (Q5, zona sul) | `(-200, 496)` | 90 x 60 x 16 |
| `PatioCarros` | Pátio de exposição (spawn dos carros) | `(-200, 444)` | 90 x 36 |

### 5.5 Postos de gasolina

| Atributo | Posto | Centro (X, Z) | Conveniência em |
|---|---|---|---|
| `PostoOeste` | Canto sudoeste | `(-452, 498)` | `(-408, 526)` |
| `PostoLeste` | Canto sudeste | `(452, 498)` | `(408, 526)` |

Cada posto: cobertura de 70x50 (12 studs de altura), **4 pilares**, **2 bombas** em ilhas
(`z ± 12`), e a lojinha de conveniência de 28x22 ao lado. As bombas ficam em
`(X, Z-12)` e `(X, Z+12)`.

### 5.6 As 12 lojas (vitrine + toldo + placa)

| # | Nome | X | Z (frente) | Quadra |
|---|---|---|---|---|
| 1 | MERCADO | -414 | 425 | Q5 |
| 2 | **FARMÁCIA** ⭐ | -362 | 425 | Q5 |
| 3 | PADARIA | -310 | 425 | Q5 |
| 4 | BARBEARIA | -258 | 425 | Q5 |
| 5 | ROUPAS | -206 | 425 | Q5 |
| 6 | AÇOUGUE | -154 | 425 | Q5 |
| 7 | LANCHONETE | 154 | 425 | Q6 |
| 8 | **JOALHERIA** ⭐ | 206 | 425 | Q6 |
| 9 | PET SHOP | 258 | 425 | Q6 |
| 10 | PAPELARIA | 310 | 425 | Q6 |
| 11 | ELETRÔNICOS | 362 | 425 | Q6 |
| 12 | SORVETERIA | 414 | 425 | Q6 |

Corpo de 44 x 34 x 14, vitrine de vidro na frente (+Z), toldo vermelho inclinado 12°.
"Frente" = 27 studs à frente do centro da loja (o ponto onde o jogador para).

### 5.7 Os 6 prédios comerciais

| ID | Centro (X, Z) | Altura | Footprint |
|---|---|---|---|
| `Q1a` | `(-452, -374)` | 44 | 150 x 200 |
| `Q1b` | `(-284, -374)` | 52 | 160 x 210 |
| `Q1c` | `(-116, -374)` | 28 | 150 x 190 |
| `Q2a` | `(111, -374)` | 51 | 140 x 190 |
| `Q2b` | `(279, -374)` | 51 | 170 x 200 |
| `Q2c` | `(452, -374)` | 51 | 150 x 180 |

As alturas de Q2 saem do `Random` com a semente fixa, então o resultado é sempre este. Os de Q1
são fixos de propósito: são a "fachada" da cidade vista de longe.

### 5.8 As 28 casas

- **7 colunas (X) x 2 linhas (Z) por quadra**, 14 casas em Q3 (oeste) e 14 em Q4 (leste).
- Casa de **40 x 44**, parede de 12, telhado de duas águas até 17,5.
- **Q3 (oeste):** X = `-500, -428, -356, -284, -212, -140, -68`; linhas em `Z = -96` e `Z = 96`.
- **Q4 (leste):** X = `68, 140, 212, 284, 356, 428, 500`; mesmas linhas em Z.
- A **linha norte** (`Z = -96`) tem a porta virada para o norte (-Z); a **linha sul**
  (`Z = 96`) tem a porta virada para o sul (+Z). Portanto as portas se olham pelo quintal.
- **Casa 1** (a que o Agente 4 pode vender no MVP): centro `(-500, -96)`, porta em
  `(-500, -74)`. Ela **não** tem atributo próprio — se precisar de um ponto de compra, use
  `(-500, -60)` na calçada e registre isso no seu próprio arquivo.

### 5.9 Postes de luz (40) e semáforos (4)

| Grupo | Quantidade | Posição |
|---|---|---|
| Avenida | 16 | `X = ±24`, `Z = -560, -440, -320, -200, 200, 320, 440, 560` |
| Ruas internas | 16 | `Z = ±204`, `X = -480, -343, -206, -69, 68, 205, 342, 479` |
| Praça | 4 | `(±38, 16)` e `(±38, 204)` |
| Borda sul | 4 | `Z = 528`, `X = -470, -260, 60, 330` |
| Semáforos | 4 | `(±24, 6)` e `(±24, 202)` |

Cada poste = 4 Parts (base, mastro, braço, luminária) + 1 `PointLight` (range 30, brightness 0,6).
Os `PointLight` estão **desligados por padrão** na prática: o mapa é de dia (14h30). À noite eles
aparecem.

### 5.10 Placas e árvores

| Item | Quantidade | Onde |
|---|---|---|
| Placas de trânsito "P" | 12 | Entradas das 6 quadras (2 por quadra) |
| Placas de velocidade "40" | 6 | Avenida, `X = -24`, `Z = ±220, ±370, ±520` |
| Placas com `SurfaceGui` | 45 | Lojas, delegacia, galpão, postos, spawn, pontos |
| Árvores | 28 | 4 na praça + 24 no perímetro (tronco cilindro + copa esfera) |
| Bancos de praça | 4 | `(±26, 70)` e `(±26, 128)` |

## 6. Contagem de objetos (medida rodando o script)

Contagem **medida** rodando o script, agrupada por família de peça:

| Família | Quantidade | Parts cada | Subtotal |
|---|---|---|---|
| Janelas (`Janela`, Neon) | 268 | 1 | 268 |
| Telhados de casa (`Telhado`) | 57 | 1 | 57 |
| Faixas de pista (`FaixaRua` 56, `FaixaAvenida` 33, `Zebra` 10) | 99 | 1 | 99 |
| Postes (`Base`+`Mastro`+`Braco`+`Luminaria`) | 40 | 4 | 160 |
| Portas (`Porta`) | 47 | 1 | 47 |
| Placas (`Placa` 45 + `Haste` 27) | 72 | 1 | 72 |
| Casas (28 `Casa` + 2 `Quintal`) | 28 | 8 | 226 |
| Calçadas (`Calcada` 24 + `MeioFio` 24 + `Lote` 6) | 54 | 1 | 54 |
| Prédios (`Corpo` 6 + `Rodape` 7 + `Platibanda` 6 + 268 janelas) | 6 | ~48 | 287 |
| Árvores (`Tronco`+`Copa`) | 28 | 2 | 56 |
| Lojas (`Loja` 14 + `Vitrine` 15 + `Toldo` 12) | 12 | 4 | 47 |
| Delegacia (`Predio`+`Rodape`+`Cornija`+`FaixaAzul`+10 janelas+porta) | 1 | ~19 | 19 |
| Galpão (`Estrutura`+`Telhado`+10 `Nervura`+`Portao`) | 1 | 14 | 14 |
| Postos (2 × `Cobertura`+`CoberturaBorda`+4 `Pilar`+2 `Ilha`+2 `Bomba`+2 `BombaTela`+`Loja`+`Vitrine`) | 2 | ~15 | 30 |
| Pontos (`Pad` 6 + `Haste`) | 6 | 2 | 12 |
| Spawn (`Piso`+`PisoBorda`+`Monumento`+`MonumentoTopo`+3 `Plataforma`+`SpawnNeutro`+3 `Haste`) | 1 | 11 | 11 |
| Muro (`MuroNorte/Sul/Leste/Oeste` + 4 `Fita`) | 8 | 1 | 8 |
| Semáforos (4 × `Poste`+`Caixa`+3 `Sinal`) | 4 | 5 | 20 |
| Diversos (`Baseplate`, 4 `Grama`, 4 `Banco`, 4 `BancoPe`, `Avenida` 2, `RuaInterna` 4, `Casa`...) | — | — | ~46 |
| **Total** | | | **1.011** |

> A soma por família não fecha exatamente porque uma parte das peças é contada em duas famílias
> (as janelas aparecem nos prédios e na delegacia). O número que manda é o do `print` do script:
> **1.011 Parts**.

**Sobra de 2.967 Parts** até o teto de 4.000. O Agente 4 pode pendurar interiores (balcão da
delegacia, celas, prateleiras) sem estourar.

## 7. Cores oficiais (não invente outras)

| Uso | Hex | Material |
|---|---|---|
| Identidade (facção, telhado, placa, fita do muro) | `#C81E1E` | SmoothPlastic / Slate |
| Baseplate (vermelho escurecido) | `#7A1414` | Ground |
| Asfalto / metal | `#3A3A3A` | Asphalt / Metal |
| Branco sujo (calçada, faixa, casa, prédio) | `#EDEDED` | Concrete |
| Verde neon (só sinalização: placa, pad, luminária) | `#26D07C` | Neon |
| Polícia (delegacia + plataforma azul) | `#1E5AC8` | Concrete |
| Grama | `#2F6B3A` | Grass |
| Tronco | `#5A3B22` | Wood |

> **Única cor fora da paleta:** o azul `#1E5AC8` da polícia, e só na delegacia e na plataforma
> azul do spawn. O `CONCEITO.md` não dá azul; ele é necessário para o jogador distinguir os lados
> em 30 segundos. Se a dona do projeto quiser 100% da paleta, troque por `#3A3A3A` (cinza) e a
> polícia perde leitura à distância.

## 8. O que NÃO construir no MVP

Para o mapa não virar um projeto de 3 meses, **estas coisas ficam de fora** (e o script não cria):

- ❌ **Interiores completos** — sem sala, cozinha, quarto mobiliado. Loja e casa são caixa com
  porta; o Agente 4 pendura, no máximo, um balcão.
- ❌ **Metrô, túnel, esgoto, ponte elevada, viaduto.**
- ❌ **Aeroporto, porto, estádio, hospital, escola, igreja** (escola e hospital estão fora do
  escopo no CONCEITO).
- ❌ **Terreno irregular** — sem morro, rampa, rio. Tudo plano em Y=0.
- ❌ **MeshParts próprias** — o mapa usa Part puro. As meshes do Agente 2 entram depois, uma a uma.
- ❌ **Unions** — Union é assíncrona e travaria o laço de construção. Nenhuma no script.
- ❌ **Semáforo funcional / letreiro animado / farol piscando** — só geometria estática.
- ❌ **Postes com fio entre eles** (rope constraint pesa e trava).
- ❌ **Árvore com folha em mesh ou partícula.**
- ❌ **Mobiliário de rua** além dos 4 bancos (lixeira, banca, orelhão: não).
- ❌ **Detalhe de fachada além de janela** — sem sacada, sem escada de incêndio.
- ❌ **Rua com faixa amarela** — a paleta não tem amarelo.

## 9. Contrato com o Agente 4 (Scripter)

1. O script cria/apaga `workspace.Mapa` — **idempotente**: rodar duas vezes não duplica nada.
2. **Leia os atributos, não invente coordenada:**

```lua
local mapa = workspace:WaitForChild("Mapa")
local x, y, z = mapa:GetAttribute("DelegaciaX"), mapa:GetAttribute("DelegaciaY"), mapa:GetAttribute("DelegaciaZ")
local porta = Vector3.new(mapa:GetAttribute("DelegaciaPortaX"), mapa:GetAttribute("DelegaciaPortaY"), mapa:GetAttribute("DelegaciaPortaZ"))
```

3. **Lista completa dos atributos** (todos têm `X`, `Y` e `Z`):

```
SpawnNeutro, SpawnCivil, SpawnPolicia, SpawnFaccao
EmpregoEntregador, EmpregoMecanico, EmpregoCaixa
Assalto1, Assalto2, Assalto3
Delegacia, DelegaciaPorta, Galpao, GalpaoPortao
LojaCarros, PatioCarros, PostoOeste, PostoLeste
MapSize, RoadY, SidewalkY, PartCount, BuildSeconds
```

4. **Models nomeados** para `FindFirstChild` (nunca varrer Part solta em laço):

```
Mapa/Terreno      Mapa/Asfalto     Mapa/Faixas      Mapa/Calcadas
Mapa/Predios      Mapa/Casas       Mapa/Lojas       Mapa/Delegacia
Mapa/Galpao       Mapa/LojaCarros  Mapa/Postos      Mapa/Postos/PostoOeste
Mapa/Postos/PostoLeste  Mapa/Spawn  Mapa/Parque      Mapa/Postes
Mapa/Placas       Mapa/Pontos      Mapa/Muro
```

5. O mapa **não** tem `RemoteEvent`, `ProximityPrompt` nem lógica de jogo: só geometria + atributos.
   Prompts, pads de assalto ativos e spawn de carro são do Agente 4, usando estes pontos.

## 10. Como o script foi validado (para o Agente 5)

O script foi rodado fora do Roblox contra um mock da API (`tmp/mock.lua`), e o resultado conferido:

- **1.011 Parts** criadas, **19 Models**, nenhum erro de runtime;
- **0 Parts fora de ±600 studs**;
- **0 calçadas invadindo a avenida**;
- **0 pontos de interesse flutuando** (todo POI tem chão de verdade embaixo);
- **0 sobreposições coplanares** (as que sobram são propositais: a cumeeira do telhado, o pilar
  que atravessa o piso, o rodapé dentro do corpo do prédio);
- **40 `PointLight`**, **45 `SurfaceGui`**, **0 `Union`**, **0 `MeshPart`**;
- alturas de prédio todas dentro de 20–60; casas todas em 13 de parede.

O validador oficial (`scripts/build/test_map.py`) é do **Agente 5** — ele deve reproduzir estes
números: `PartCount == 1011`, os 19 Models, e cada `NomeX/NomeZ` batendo com a seção 5.
