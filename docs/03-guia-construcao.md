# 03 — Guia de construção do mapa

Para a **dona do projeto** (Aline) e para quem for mexer no mapa depois. Sem jargão: cada passo é
o que clicar e o que deve aparecer.

O mapa **não é desenhado à mão no Studio**. Ele é um `Script` que ergue a cidade inteira quando
o jogo roda. Isso quer dizer: você não precisa posicionar 1.000 peças — só colocar o script no
lugar certo e dar Play.

---

## 1. O que você precisa antes

1. **Roblox Studio** instalado (grátis, no site do Roblox).
2. O repositório `Vermelho-RP` no seu computador (o `git clone` que você já usa).
3. **Rojo** — é o que liga as pastas do projeto (`src/server`, `src/client`...) ao Studio.
   - Instale o plugin: no Studio, `Plugins` → `Manage Plugins` → procure **Rojo** → instalar.
   - No terminal, dentro da pasta do projeto: `rojo serve`.
   - No Studio: clique em **Connect** na janelinha do Rojo.

> Se você **não** quiser usar Rojo agora, dá para fazer na mão: abra o Studio, crie um `Script`
> dentro de `ServerScriptService` e cole o conteúdo do arquivo `BuildMap.server.lua`. Funciona
> igual. O Rojo só evita ter que copiar e colar a cada mudança.

## 2. Como colocar o script no lugar certo

O arquivo é:

```
src/server/BuildMap.server.lua
```

Com o Rojo rodando, ele já vai aparecer no Studio como:

```
ServerScriptService
└── Server            (a pasta src/server)
    └── BuildMap      (o seu Script)
```

Se ele **não** aparecer, confira:

- O `default.project.json` na raiz do projeto mapeia `src/server` → `ServerScriptService > Server`.
- O Rojo está mesmo rodando? (`rojo serve` no terminal, sem erro na tela)
- Você clicou **Connect** no plugin **depois** de subir o `rojo serve`?

## 3. Rodar e ver a cidade

1. Aperte **Play** (F5) no Studio.
2. Espere 1 ou 2 segundos. A cidade aparece.
3. Olhe a aba **Output** (View → Output). Você deve ver exatamente esta linha:

```
[Vermelho RP] Mapa gerado: 1011 Parts, 19 Models, 0.00s (teto 4000)
```

- **1011 Parts** é o número esperado. Se vier algo perto disso, está certo.
- **0.00s** é o tempo de construção. No Studio o relógio mede rápido; num servidor real fica
  entre 1 e 3 segundos. Se passar de 10 segundos, veja a seção "Se o mapa ficar pesado".
- Se aparecer um `warn` vermelho dizendo que passou do teto de Parts, alguém adicionou coisa
  demais — leia a dica na seção 5.

> **Importante:** o mapa vive só enquanto o jogo roda. Se você fechar o Play, ele some. Para
> guardar a cidade no arquivo `.rbxl` (por exemplo, para editar detalhe à mão depois), rode o
> Play, pare, e no Studio use `File` → `Save to File As`. Só faça isso quando o mapa já estiver
> do jeito que você quer — depois disso o script e o arquivo salvo brigam.

## 4. "O mapa não gerou" — o que checar, em ordem

Vá descendo a lista e parando no primeiro item que resolver.

**1. A aba Output tem erro vermelho?**
Leia a linha. As três mais comuns:

| Erro no Output | O que significa | Como resolver |
|---|---|---|
| `BuildMap:12: attempt to index nil with 'Technology'` | O script está rodando num lugar errado ou o `Lighting` não existe | Confirme que o Script está em `ServerScriptService` |
| `attempt to call a nil value (global 'Random')` | Alguém trocou `Random.new` por outra coisa | Volte o arquivo do git: `git checkout src/server/BuildMap.server.lua` |
| `Unable to cast value to Object` | Um `Instance.new` recebeu `parent` antes da hora | Mesma coisa: `git checkout` no arquivo |

**2. O Output está limpo mas não tem cidade?**
- Aperte **Play** de novo. Às vezes o primeiro Play carrega o Rojo e o script ainda não chegou.
- No Explorer, procure `Workspace` → `Mapa`. Se existir mas estiver vazio, o script parou no
  meio por um erro — volte ao item 1.

**3. A cidade aparece mas você está caindo no vazio?**
- Procure `Workspace.Mapa.Spawn.SpawnNeutro`. Se não existir, o script não chegou na seção 21.
- Como paliativo: crie um `SpawnLocation` à mão em `(0, 3, 26)` e dê Play de novo.

**4. A cidade aparece no meio do nada, toda branca?**
- O `Lighting` não foi configurado. Rode no **Command Bar** (View → Command Bar):
  `game.Lighting.ClockTime = 14.5` e dê Enter. Se a cor voltar, o script parou antes da
  seção 4 — volte ao item 1.

**5. Tudo certo mas o mapa está com peças "piscando" (duas cores brigando)?**
- São duas Parts no mesmo lugar. As conhecidas e propositais são: a cumeeira do telhado, o pilar
  do posto atravessando o piso e o rodapé dentro do corpo do prédio. Fora essas, procure no
  Explorer uma Part duplicada e apague.

## 5. Ajustar as medidas (a tabela `CONFIG`)

No topo do `BuildMap.server.lua` existe um bloco assim:

```lua
local CONFIG = {
	MAP_SIZE       = 1200, -- lado do terreno em studs
	MARGIN         = 60,
	SIDEWALK       = 8,
	AVENUE_WIDTH   = 40,
	STREET_WIDTH   = 26,
	...
}
```

**Mexa só nos números, nunca nos nomes.** Salve, o Rojo manda pro Studio, dê Play de novo.

### Receitas prontas

| Você quer... | Mude | De | Para | Efeito |
|---|---|---|---|---|
| Rua mais larga para os carros passarem | `AVENUE_WIDTH` | 40 | 56 | avenida mais gorda; as quadras encolhem sozinhas |
| Calçada mais alta (meio-fio mais visível) | `SIDEWALK` | 8 | 10 | calçada mais larga **e** meio-fio mais alto |
| Prédios mais baixos (cidade menos opressiva) | `BUILDING_MAX_H` | 60 | 40 | teto de altura cai; os de Q1 são fixos e não mudam |
| Mapa menor (mais leve pra celular) | `MAP_SIZE` | 1200 | 900 | ⚠️ **não faça isso sozinho** — veja o aviso abaixo |
| Menos Parts (mapa mais leve) | `MAX_PARTS` | 4000 | 2500 | só muda o aviso do Output, não apaga nada |

### ⚠️ O que NÃO mexer sem recalcular

Três números são **derivados** e o script calcula sozinho:

```lua
CONFIG.PLOT_X  = (MAP_SIZE - 2*MARGIN - AVENUE_WIDTH - 2*SIDEWALK) / 2   -- dá 512
CONFIG.PLOT_Z  = (MAP_SIZE - 2*MARGIN - 2*(STREET_WIDTH + 2*SIDEWALK)) / 3 -- dá 332
CONFIG.Z_RUAS  = ±(PLOT_Z/2 + STREET_WIDTH/2 + SIDEWALK)                  -- dá ±187
```

Como eles saem de conta, mudar `AVENUE_WIDTH` ou `SIDEWALK` **já reposiciona tudo** sozinho. Bom.

**Mas** as posições de detalhe (as lojas, os pontos de emprego, a delegacia) usam números fixos
em studs. Se você mudar `MAP_SIZE`, o grid inteiro encolhe e essas peças ficam **fora** das
quadras — delegacia no meio da rua, loja dentro da avenida. Para encolher o mapa de verdade é
preciso revisar a seção 20 e a seção 25 do script. Se for fazer isso, chame alguém que mexa com
código: é meia hora de trabalho, não um clique.

**Regra de bolso:** pode mudar `AVENUE_WIDTH`, `STREET_WIDTH`, `SIDEWALK`, `BUILDING_MIN_H`,
`BUILDING_MAX_H`, `HOUSE_H` e `BOUNDARY_H`. Não mexa em `MAP_SIZE` nem em `MARGIN` sem revisar.

### Onde está cada coisa no script

O arquivo tem cabeçalhos `-- ==== N. NOME ====`. Use `Ctrl+F` para pular:

| Seção | O que constrói |
|---|---|
| 1 | `CONFIG` (as medidas) |
| 2 | a paleta de cores |
| 3 | os ajudantes `part`, `model`, `plot` |
| 4 | `Lighting` e `Atmosphere` |
| 5 | apaga e recria `Workspace/Mapa` |
| 6–7 | baseplate, asfalto, faixas, calçadas |
| 9–11 | prédio, casa e loja procedurais |
| 12–16 | árvore, poste, placa, semáforo, pad |
| 18–19 | quadras comerciais e residenciais |
| 20 | delegacia, galpão, loja de carros, 12 lojas, 2 postos |
| 21 | praça do spawn |
| 23–26 | postes, placas, pontos de emprego/assalto, muro |
| 27 | grava os atributos que o Agente 4 usa |

## 6. Cinco dicas de otimização para mapa de RP no Roblox

Estas cinco são as que mais mudam a vida num mapa de cidade. Estão em ordem de impacto.

### 1. `StreamingEnabled` — a mais importante de todas

Faz o cliente **só carregar o que está perto do jogador**. Numa cidade de 1.200 studs isso é a
diferença entre o jogo abrir em 8 segundos ou em 40 no celular.

O script já tenta ligar (`pcall(function() workspace.StreamingEnabled = true end)`), mas em
runtime a propriedade costuma ser somente-leitura. **Ligue na mão uma vez, no Studio:**

`Workspace` → propriedade `StreamingEnabled` → marque. Depois salve o lugar.

Ajuste fino, em `Workspace`:

- `StreamingMinRadius` = **256** (o que sempre carrega perto)
- `StreamingTargetRadius` = **1024** (o que ele vai puxando conforme você anda)
- `StreamingPauseMode` = `ClientPhysicsPause` (para o carro parado longe)

> Sem Streaming, um jogador no spawn carrega as 1.011 Parts de uma vez: CPU e memória do celular
> vão embora antes de ele dar o primeiro passo.

### 2. Part → MeshPart (só onde vale)

Uma Part comum custa pouco, mas 1.011 delas custam. Trocar por **MeshPart** só compensa quando a
peça é **complexa e repetida** — e aí a economia é enorme.

- **Vale:** o tronco e a copa da árvore (28 de cada), o poste inteiro (40), a bomba de gasolina.
  Se o Agente 2 fizer a mesh da árvore, 56 Parts viram 56 MeshParts **e** o cliente desenha um
  objeto em vez de dois.
- **Não vale:** calçada, asfalto, faixa de pista, janela. Uma Part de 40 mil studs é *mais*
  barata que qualquer mesh equivalente. Mesh serve para forma, não para área.
- **Nunca:** trocar a baseplate. Uma mesh gigante de chão estoura o limite de tamanho e some.

Regra prática: **se a peça aparece mais de 20 vezes e tem mais de 3 Parts cada, vire mesh.**

### 3. Union só onde realmente vale (e quase nunca vale)

`Union` junta várias Parts numa só. Parece economia, mas:

- A operação é **assíncrona**: se você fizer 50 Unions num laço, a construção trava e o servidor
  engasga. (É o motivo de o script **não** ter nenhuma.)
- Uma Union de 20 peças custa mais para carregar que 20 Parts simples.
- Depois de unida, você não mexe mais em nada — nem cor, nem tamanho de um pedaço.

**Use Union só em:** peça decorativa única, forma irregular, que aparece uma vez. Ex.: o
monumento da praça, se um dia ele tiver relevo.
**Não use em:** parede, chão, grade de janela, telhado. Nunca.

### 4. Distância de render — cortar o que não se vê

Três alavancas, todas no Studio e todas reversíveis:

- **`Lighting.FogEnd`** (o script põe em 4000): baixe para **1500** e a cidade "fecha" na neblina
  antes de desenhar o perímetro. Em RP isso é bom: esconde que o mapa acaba.
- **`Lighting.FogStart`** em **300**: a neblina começa perto, e o horizonte fica suave.
- **`Model.LevelOfDetail`** / `StreamingEnabled` já cobrem o resto. Não desligue sombra global
  (`Lighting.GlobalShadows = false`) — a cidade fica chapada e o jogador reclama.

Um truque que economiza muito: as **árvores do perímetro** (as 24 de fora) podem ir para um
`Model` com `ModelStreamingMode = Atomic` — elas carregam todas juntas e só quando o jogador
chega perto. Já estão agrupadas em `Mapa/Parque`, então é só marcar.

### 5. Sombras — o item mais caro por Part

Cada Part com `CastShadow = true` obriga o cliente a calcular sombra. Numa cidade inteira isso é
o maior gasto depois do Streaming. O script já desliga sombra em tudo que é "chapa" (faixa de
pista, janela, placa, luminária, toldo, vitrine).

Se o jogo travar em celular fraco, este é o corte, na ordem:

1. Desligue sombra das **copas das árvores** (28 Parts grandes): árvore no Roblox sombreia muito
   e ninguém repara se a sombra sumir.
2. Depois das **calçadas e lotes** (54 Parts): chão não precisa projetar sombra, só receber.
3. Por último, `Lighting.GlobalShadows = false`. É o corte final e o mais feio — deixe para o fim.

**Onde ficam essas opções no script:** todas as Parts nascem com `CastShadow = true` por padrão e
só desligam quando a chamada passa `{ castShadow = false }`. Os objetos que já estão com sombra
desligada são: faixa de pista, janela, placa, luminária, toldo, vitrine e o pad dos pontos de
emprego/assalto. Todo o resto (parede, calçada, telhado, copa de árvore) projeta sombra.

No script isso é o parâmetro `castShadow` do `box`:

```lua
box(parent, "Copa", x, 9.5, z, 12, 11, 12, COR.grama, Enum.Material.Grass,
    { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })  -- <- aqui
```

## 7. Se o mapa ficar pesado

Sintoma: Play demora mais de 5 segundos para o servidor construir, ou o celular esquenta.

Corte nesta ordem (cada linha é uma coisa só, fácil de desfazer):

1. **Ligue `StreamingEnabled`** (seção 6, dica 1). Só isso resolve 80% dos casos.
2. **Reduza as janelas dos prédios.** Elas são **268 das 1.011 Parts** — um quarto do mapa.
   Na seção 9, `local andares = math.max(1, math.floor((h - 10) / 9))` → troque `9` por `12`:
   um andar de janela a menos em cada prédio.
3. **Corte as árvores do perímetro.** Na seção 22, troque `for i = -4, 4 do` por `for i = -2, 2 do`.
   Economiza 20 árvores = 40 Parts, e o mapa continua com árvore na praça.
4. **Tire as faixas de pista das ruas internas** (56 Parts + 28 zebrados). Seção 7.
5. **Desligue sombra** das copas de árvore e das calçadas (seção 6, dica 5).

Nunca corte: asfalto, calçada, baseplate, delegacia, galpão. Sem eles o mapa não existe.

## 8. O que o Agente 4 (programador) vai precisar saber

O script deixa, no `Workspace/Mapa`, uma **lista de atributos** com as coordenadas que o resto do
jogo usa. Ele lê daí em vez de escrever número na mão:

```lua
local mapa = workspace:WaitForChild("Mapa")
local porta = Vector3.new(
    mapa:GetAttribute("DelegaciaPortaX"),
    mapa:GetAttribute("DelegaciaPortaY"),
    mapa:GetAttribute("DelegaciaPortaZ")
)
```

Os pontos disponíveis estão listados na seção 5 do `03-planta-do-mapa.md`. Se um ponto novo for
preciso, ele pede — não inventa coordenada no meio do código.

**Sobre o `GameConfig`:** o `CONCEITO.md` manda todos os números ficarem em
`ReplicatedStorage.Shared.GameConfig`, que é do Agente 4. O mapa tem a própria tabela `CONFIG`
(medida de geometria, não de jogo) e **não** depende daquele módulo para funcionar — assim o mapa
continua de pé mesmo antes de o Agente 4 entregar o `GameConfig`. Se um dia quiserem unificar,
as chaves a espelhar no `GameConfig` são: `MapSize`, `AvenueWidth`, `StreetWidth`, `Sidewalk`,
`BuildingMinH`, `BuildingMaxH`. Nada disso é obrigatório.

## 9. Resumo em 4 linhas

1. `rojo serve` no terminal, **Connect** no Studio.
2. O `BuildMap` aparece em `ServerScriptService > Server`.
3. **Play**. O Output diz `1011 Parts, 19 Models`.
4. Mexeu em `CONFIG`? Salve e dê Play de novo. Não gostou? `git checkout` no arquivo.
