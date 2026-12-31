# Meshes do Vermelho RP

Todos os arquivos `.obj` desta pasta são **gerados por script Python**
(`scripts/build/gen_*.py`). Não edite os `.obj` na mão: mexa no script e rode
de novo. A vantagem é que dá para ajustar medidas de jogo (uma rua mais larga,
um carro mais baixo) trocando um número e regerando tudo em um segundo.

## Convenções (valem para todos os arquivos)

| Item | Valor |
|---|---|
| Escala | **1 unidade = 1 stud** |
| Eixo vertical | **Y para cima** |
| Frente do objeto | **-Z** (o "nariz" do carro aponta para -Z) |
| Direita | **+X** |
| Origem | Centro em X e Z, **base em y = 0** (exceto as peças R6 soltas, que usam o centro do rig) |
| Faces | Triângulos e quadriláteros, índices a partir de 1 |
| Grupos | linhas `g` separando cada parte (carroceria, rodas, vidros…) |
| Normais / UV | **não incluídas** de propósito — o Roblox recalcula na importação |

Isso significa que, no Studio, uma peça gerada com base em y = 0 pode ser
posicionada direto em `Position.Y = altura do chão`. Nada de offset.

## Como gerar e conferir

```bash
cd work/vermelho-rp
python3 scripts/build/gen_vehicles.py      # carro, moto, van
python3 scripts/build/gen_city_props.py    # postes, placas, bancos, lixeiras…
python3 scripts/build/gen_buildings.py     # prédio, casa, loja
python3 scripts/build/gen_characters.py    # peças R6 + conjunto montado
python3 scripts/build/validate_meshes.py   # confere os 19 arquivos
python3 scripts/build/gen_all.py           # roda tudo de uma vez
```

O validador checa índice fora da faixa, vértice órfão, triângulo de área zero
e **volume negativo** (face virada para dentro). Hoje: 19 arquivos, 0 problemas.

Para ver o modelo sem abrir o Studio:

```bash
python3 scripts/build/preview_ascii.py assets/meshes/veiculo_carro_popular.obj
python3 scripts/build/render_obj.py assets/meshes/veiculo_carro_popular.obj /tmp/carro.png
```

---

## 1. Veículos

### `veiculo_carro_popular.obj` — carro popular (hatchback)
- **Dimensões:** 6,02 × 4,28 × 14,26 studs (L × A × C)
- **Malha:** 454 vértices · 768 triângulos · 11 grupos
- **Grupos:** `carroceria`, `cabine`, `vidros`, `roda_dianteira_esq`,
  `roda_traseira_esq`, `roda_dianteira_dir`, `roda_traseira_dir`, `farol`,
  `lanterna`, `detalhes`, `placa`
- **Para que serve:** carro civil de rua. Vira táxi, viatura e carro de entrega
  só repintando a `carroceria`.
- **No Roblox:** **MeshPart**, com as rodas substituídas por Parts cilíndricas
  com `HingeConstraint` (mesh não gira em torno de eixo). Colisão: `Box`.
  Custo: 768 triângulos é barato; um carro desses custa menos que um avatar.
- **Rigidez:** 4,28 studs de altura é coerente com o jogador de 5 studs.

### `veiculo_moto.obj` — moto de rua
- **Dimensões:** 2,07 × 3,20 × 6,90 studs
- **Malha:** 424 vértices · 732 triângulos · 10 grupos
- **Grupos:** `roda_dianteira`, `roda_traseira`, `quadro`, `tanque`, `banco`,
  `motor`, `farol`, `lanterna`, `para-lama`, `detalhes`
- **Para que serve:** veículo barato e rápido — motoboy, entrega, fuga.
- **No Roblox:** **MeshPart** + 2 Parts cilíndricas de roda. `Box` collision.
  Cuidado: 3,20 studs de altura já encosta no teto de um carro; a moto é alta
  de propósito, é o que dá a leitura de "moto" de longe.

### `veiculo_van.obj` — van de carga
- **Dimensões:** 8,06 × 7,45 × 17,92 studs
- **Malha:** 556 vértices · 920 triângulos · 10 grupos
- **Grupos:** `carroceria`, `vidros`, 4 rodas, `farol`, `lanterna`,
  `detalhes`, `placa`
- **Para que serve:** trabalho de entrega, transporte de caixa, van escolar.
- **No Roblox:** **MeshPart** com `Box` collision — o volume é grande e
  retangular, então a caixa de colisão resolve bem. Se for van dirigível,
  as rodas viram Parts com `HingeConstraint` como no carro.
- **Atenção:** 17,92 studs de comprimento pede rua com pelo menos 24 studs de
  largura livre para manobrar. Ver `docs/02-lista-de-meshes.md`.

---

## 2. Props urbanos

Todos com a base em y = 0 e origem centrada. Em todos, `CollisionFidelity = Box`
resolve — são sólidos compactos.

### `prop_poste_luz.obj` — poste de luz
- **Dimensões:** 1,30 × 14,78 × 4,35 studs
- **Malha:** 164 vértices · 288 triângulos · 5 grupos
- `base`, `poste`, `braco`, `luminaria`, `detalhes`
- **Roblox:** MeshPart. A `PointLight` **não** vem no mesh — crie uma Part
  invisível com PointLight no ponto da luminária (a lâmpada fica em
  y ≈ 14,1 / z ≈ -3,05).
- **Custo:** 288 triângulos. Colocar 40 desses numa rua = 11,5 mil triângulos,
  irrelevante.
- **Alternativa mais leve:** se a cidade tiver 100+ postes, use Part cilíndrica
  simples em vez de mesh — a diferença visual a 30 studs é nula.

### `prop_placa_pare.obj` — placa "PARE"
- **Dimensões:** 2,68 × 8,20 × 0,90 studs
- **Malha:** 68 vértices · 116 triângulos · 3 grupos
- `poste`, `placa` (octógono extrudado), `detalhes`
- **Roblox:** MeshPart. O texto "PARE" vai numa **SurfaceGui** na Part, não no
  mesh (mesh não carrega texto e assim dá para traduzir/repintar).
- **Mais leve ainda:** 116 triângulos já é tão pouco que mesh vs Part empata.
  Aqui a mesh ganha por já ter o octógono e o friso prontos.

### `prop_banco_praca.obj` — banco de praça
- **Dimensões:** 6,20 × 3,15 × 2,23 studs
- **Malha:** 160 vértices · 240 triângulos · 2 grupos
- `ripas` (madeira), `ferro` (estrutura)
- **Roblox:** MeshPart. Duas cores resolvem (`ripas` marrom, `ferro` escuro) se
  você separar em 2 MeshParts; numa só, use uma textura simples.
- **Uso no jogo:** ponto de descanso, spawn social, "sentar" via
  `Seat` invisível sobre o assento (y ≈ 1,6).

### `prop_lixeira.obj` — lixeira pública
- **Dimensões:** 1,79 × 3,15 × 1,84 studs
- **Malha:** 128 vértices · 232 triângulos · 3 grupos
- `corpo`, `tampa`, `detalhes`
- **Roblox:** MeshPart, `Box`. Ótimo gatilho para o emprego de gari.

### `prop_hidrante.obj` — hidrante
- **Dimensões:** 1,48 × 2,15 × 1,20 studs
- **Malha:** 248 vértices · 448 triângulos · 4 grupos
- `base`, `corpo`, `saidas`, `detalhes`
- **Roblox:** MeshPart, `Box`. **Não** faça com Parts: são 4 cilindros em eixos
  diferentes, e no Studio isso vira 5-6 peças para economizar 300 triângulos.
  Aqui a mesh vale a pena.

### `prop_caixa_correio.obj` — caixa de coleta dos Correios
- **Dimensões:** 1,35 × 2,91 × 1,20 studs
- **Malha:** 88 vértices · 132 triângulos · 4 grupos
- `base`, `corpo`, `detalhes`, `placa`
- **Roblox:** MeshPart, `Box`. Ponto de missão de entrega (carteiro).

### `prop_cone.obj` — cone de sinalização
- **Dimensões:** 1,90 × 2,42 × 1,90 studs
- **Malha:** 72 vértices · 128 triângulos · 3 grupos
- `base`, `corpo` (cone), `faixa` (anel refletivo)
- **Roblox:** MeshPart — ou **Part** em forma de `Cone` se o cone for só
  decoração de obra. 128 triângulos é barato, mas se o mapa tiver 200 cones,
  Part ganha.
- **Detalhe:** 2,42 studs é alto para cone de verdade (0,75 m real ≈ 1,7 studs
  na escala de 1 stud ≈ 0,44 m). Mantive alto porque no Roblox cone pequeno
  some na tela do celular.

### `prop_cerca.obj` — cerca/grade modular
- **Dimensões:** 8,08 × 3,77 × 0,36 studs (módulo de **8 studs**)
- **Malha:** 240 vértices · 360 triângulos · 3 grupos
- `poste`, `travessa`, `barra`
- **Roblox:** MeshPart. Encaixa lado a lado a cada 8 studs em X.
  **Esta é a que mais economiza trabalho**: uma escola com 200 studs de muro
  são 25 clones de um MeshPart, em vez de 25 × 13 barras = 325 Parts.

---

## 3. Construções

> **Leia antes de usar.** Estas três são **módulos de referência**, não a
> construção final do mapa. A regra do projeto é: a maior parte do mapa em
> **Parts**; mesh só onde ela economiza peças ou onde o prédio é de fundo e
> o jogador não entra. Ver a coluna "mesh / Partes" em
> `docs/02-lista-de-meshes.md` — eu recomendo Partes para casa e loja.

### `predio_bloco.obj` — prédio de 4 andares
- **Dimensões:** 28,93 × 32,20 × 22,90 studs
- **Malha:** 2400 vértices · 3600 triângulos · 8 grupos
- `estrutura`, `janela`, `moldura`, `detalhes`, `porta`, `marquise`,
  `degraus`, `letreiro`
- **Roblox:** **MeshPart**, `CollisionFidelity = Box` (ou `Hull`), **sem
  `CanQuery` fina**. Serve como prédio de fundo / skyline. 3600 triângulos num
  prédio é barato, e ele substitui ~250 Parts (6 janelas × 4 andares × 6 peças
  de moldura + lajes…).
- **Não use** este mesh para o prédio onde o jogador vai entrar: porta e
  janelas são geometria fixa, não abrem.
- Tem escada de incêndio lateral — bom para leitura urbana de longe.

### `casa_simples.obj` — casa de bairro com telhado
- **Dimensões:** 20,40 × 14,20 × 19,30 studs
- **Malha:** 422 vértices · 656 triângulos · 10 grupos
- `paredes`, `base`, `telhado`, `porta`, `moldura`, `janela`, `varanda`,
  `detalhes`, `muro`, `caixa_agua`
- **Roblox:** **prefira Partes** para a casa onde o jogador mora/aluga — precisa
  de porta que abre (`ProximityPrompt` + Part com `CanCollide` que some),
  interior mobiliado, e o telhado de duas águas em Part é 3 peças com `WedgePart`.
  Use o mesh para as casas **de fundo** do bairro (não entráveis).
- **Detalhe brasileiro:** caixa d'água no telhado — é o que faz a rua parecer
  Brasil e não subúrbio americano.

### `loja_fachada.obj` — loja de rua com vitrine
- **Dimensões:** 23,00 × 11,40 × 20,50 studs
- **Malha:** 264 vértices · 404 triângulos · 9 grupos
- `paredes`, `base`, `fachada`, `vitrine`, `moldura`, `detalhes`, `toldo`,
  `letreiro`, `calcada`
- **Roblox:** híbrido. A **fachada** (toldo, letreiro, vitrine, molduras) vale
  como MeshPart colada na frente de um prédio de Partes — é onde está o
  detalhe. O interior da loja e as paredes: Partes.
- O `letreiro` é uma placa lisa de propósito: o nome da loja vai em
  `SurfaceGui` e você reaproveita o mesmo mesh para 10 lojas diferentes.

---

## 4. Personagem R6

### Escala — medidas canônicas do rig R6 (para encaixar nas juntas)

| Peça | Tamanho (L × A × C) | Centro no rig |
|---|---|---|
| Cabeça | 2,0 × 1,0 × 1,0 | y = 4,5 |
| Torso | 2,0 × 2,0 × 1,0 | y = 3,0 |
| Braço | 1,0 × 2,0 × 1,0 | y = 3,0, x = ±1,5 |
| Perna | 1,0 × 2,0 × 1,0 | y = 1,0, x = ±0,5 |

Altura total: **5,0 studs**, exatamente o R6 clássico. É essa medida que o
carro (4,28) e a casa (porta de 6,2) foram desenhados para acomodar.

### `r6_cabeca.obj`
- **Dimensões:** 2,00 × 1,00 × 1,01 · 206 vértices · 396 triângulos
- Grupos: `cabeca`, `olhos`, `boca`. Origem no centro.
- Bloco de cantos arredondados (superelipsoide n = 5): silhueta de Blockhead,
  mas com quina suave — não fica "cubo de Minecraft".

### `r6_torso.obj`
- **Dimensões:** 2,02 × 2,18 × 1,07 · 194 vértices · 352 triângulos
- Grupos: `torso`, `pescoco`, `detalhes` (gola, cinto, fivela, bolsos).
- Base pronta para uniforme: os bolsos do colete já estão modelados.

### `r6_braco.obj`
- **Dimensões:** 1,04 × 2,02 × 1,04 · 236 vértices · 456 triângulos
- Grupos: `braco`, `mao`, `detalhes` (manga, vinco do punho).
- Mesma peça para os dois lados (espelhe no rig).

### `r6_perna.obj`
- **Dimensões:** 1,00 × 2,05 × 1,27 · 256 vértices · 496 triângulos
- Grupos: `perna`, `pe`, `detalhes`.
- O pé aponta para -Z (frente), com 1,27 de profundidade.

### `r6_conjunto.obj`
- **Dimensões:** 4,04 × 5,05 × 1,29 · 1328 vértices · 2548 triângulos
- Grupos: `cabeca`, `olhos`, `boca`, `torso`, `pescoco`, `detalhes`, `braco`,
  `mao`, `perna`, `pe`
- As 10 peças já montadas, base em y = 0. **É o arquivo para usar como
  manequim, estátua, NPC parado ou referência de escala** — não como avatar.

### Como usar as peças R6 no jogo (honestamente)

Trocar as peças de um avatar R6 por mesh **funciona**, mas é trabalhoso:
você precisa importar cada peça, substituir o `MeshPart` da peça no rig
(`Rig["RightUpperArm"]` etc.), refazer os `Motor6D` e ajustar as `Attachment`s.
Para um projeto que quer ser leve e simples, o caminho recomendado é:

1. **Avatar do jogador:** deixe o R6 padrão do Roblox. O jogador usa as roupas
   do catálogo; isso é grátis e todo mundo já entende.
2. **NPCs e manequins:** use `r6_conjunto.obj` como MeshPart único com
   `Anchored = true`. Um NPC parado não precisa de rig.
3. **Uniformes:** faça com `Shirt`/`Pants` (2D) em vez de mesh 3D. É o padrão
   do Roblox e custa zero.

---

## 5. Custo no Roblox — resumo

Um **Part** custa ~0 em termos de malha (é uma caixa otimizada). Um
**MeshPart** custa os triângulos da malha. A referência prática:

| Faixa | Triângulos | O que dá para fazer |
|---|---|---|
| Trivial | < 500 | props pequenos, dezenas de cópias |
| Leve | 500 – 2.000 | veículos, móveis, 5-10 cópias |
| Médio | 2.000 – 5.000 | personagem, prédio de fundo, 1-3 cópias |
| Pesado | > 10.000 | evitar em celular fraco (o alvo do projeto) |

Nossas meshes: **13.272 triângulos no total**, a maior com 3.600. Como você
nunca carrega todas ao mesmo tempo (e `StreamingEnabled` resolve o resto),
o orçamento está folgado. O gargalo real do Vermelho RP vai ser **número de
Parts com script**, não malha.

Estimate por item — a coluna "custo" no Roblox:

| Arquivo | Tri | Custo estimado |
|---|---|---|
| `veiculo_carro_popular.obj` | 768 | leve, mas multiplica por carro na rua |
| `veiculo_moto.obj` | 732 | leve |
| `veiculo_van.obj` | 920 | leve |
| `prop_poste_luz.obj` | 288 | trivial |
| `prop_placa_pare.obj` | 116 | trivial |
| `prop_banco_praca.obj` | 240 | trivial |
| `prop_lixeira.obj` | 232 | trivial |
| `prop_hidrante.obj` | 448 | trivial |
| `prop_caixa_correio.obj` | 132 | trivial |
| `prop_cone.obj` | 128 | trivial (mas 200 cones = Part) |
| `prop_cerca.obj` | 360 | trivial (ótima troca por 13 Parts) |
| `predio_bloco.obj` | 3.600 | médio — só 1-3 por quarteirão |
| `casa_simples.obj` | 656 | leve — use nas de fundo |
| `loja_fachada.obj` | 404 | leve — só a fachada |
| `r6_cabeca.obj` | 396 | leve (avatar/NPC) |
| `r6_torso.obj` | 352 | leve |
| `r6_braco.obj` | 456 | leve (×2) |
| `r6_perna.obj` | 496 | leve (×2) |
| `r6_conjunto.obj` | 2.548 | médio — 1 MeshPart por NPC parado |

---

## 6. Como importar no Studio (passos reais)

### Opção A — 3D Importer (um arquivo por vez, com ajuste de escala)

1. Abra o Studio no lugar (`Baseplate` ou o seu `Place`).
2. Menu **Home → Import 3D** (ou **Avatar → 3D Importer**, dependendo da versão;
   no Studio atual é `Home ▸ Import 3D`).
3. Clique em **...** e escolha o `.obj` em `work/vermelho-rp/assets/meshes/`.
4. Na tela de pré-visualização, confira a **escala**: o importador assume
   **1 unidade = 1 stud** quando você deixa a escala em `1.000`. Como nossos
   arquivos já estão em studs, **deixe em 1.000** e não mexa.
5. Confira o eixo: o 3D Importer usa Y para cima, igual ao nosso. A frente
   deve olhar para -Z. Se o carro aparecer de lado, é porque o arquivo foi
   girado na exportação — regenere em vez de girar no Studio.
6. Marque **Upload to Roblox** (senão a mesh fica só local e some ao publicar).
7. Ajuste **Collision Fidelity** para `Box` (props e veículos) ou `Hull`
   (prédios). Nunca deixe `Precise` em prédio grande — é caro e inútil.
8. Dê **Import**. A peça cai no `Workspace`; mova para o seu `Folder` de assets.

### Opção B — Asset Manager (vários de uma vez)

1. **View → Asset Manager**.
2. Botão direito em **Meshes → Bulk Import** (ou `Import`).
3. Selecione todos os `.obj` que quer subir.
4. Confirme a escala em 1.000 e o nome de cada asset.
5. Depois arraste de **Inventory → Meshes** para o `Workspace`.

### Opção C — importar via Rojo (só se você já usa o plugin)

MeshPart precisa do asset já enviado (o `MeshId` é `rbxassetid://...`), então
o Rojo **não** envia a mesh — ele só referencia. Faça o upload pela Opção A ou B
e depois escreva no `.model.json`:

```json
{
  "ClassName": "MeshPart",
  "Name": "CarroPopular",
  "Properties": {
    "MeshId": "rbxassetid://0000000000",
    "Size": [6.02, 4.28, 14.26],
    "Anchored": true,
    "CanCollide": true
  }
}
```

O `Size` tem que ser **exatamente** o tamanho em studs da tabela acima, senão a
mesh estica.

### Dicas de importação que economizam dor de cabeça

- **`DoubleSided = false`** sempre. Nossas malhas são fechadas; deixar
  double-sided dobra o custo de render.
- **Não faça `Union`** de mesh com Part. `Union`/`Negate` é para Parts; misturar
  com MeshPart gera geometria ruim.
- **Agrupe por uso:** um `Folder` `Meshes/Veiculos`, um `Meshes/Props`,
  um `Meshes/Predios`. O Studio fica navegável e o `StreamingEnabled` funciona
  melhor.
- **Textura:** as malhas não têm UV. Dá para usar cor sólida (`Color` +
  `Material`) ou `Texture` com UV automática — para uma cidade brasileira de
  cores chapadas, cor sólida é o caminho e é o mais leve.
- **Reaproveite:** o mesmo `MeshPart` clonado 30 vezes custa **uma** malha na
  memória. Clonar é grátis; gerar arquivo novo não é.

---

## 7. O que este conjunto NÃO tem (e por quê)

Sendo honesto sobre o limite: geometria procedural resolve bem o que é
"feito de caixa, cilindro e chapa" — carro, poste, prédio, placa, banco.
Ela **não** resolve:

- **Malha orgânica** (pessoa com roupa caída, animal, árvore com galhos
  retorcidos, folhagem). Para isso é Blender — ver `docs/02-guia-blender.md`.
- **Texto e logo** (nome de loja, placa de rua, outdoor). Vai em `SurfaceGui`,
  não em mesh.
- **Detalhe fino que só aparece de perto** (maçaneta, parafuso, grade de
  bueiro). Em Part, ou nem isso.
- **Animação** — mesh não anima; quem anima é o rig (`Motor6D`) com a peça
  dentro.

A lista completa do que o mapa precisa, item por item, com a decisão
mesh / Partes / Blender, está em **`docs/02-lista-de-meshes.md`**.
