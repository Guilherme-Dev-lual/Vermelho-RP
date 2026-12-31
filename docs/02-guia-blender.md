# Guia do Blender para o Vermelho RP

Guia curto e prático para modelar no Blender os 12 itens que ficaram
pendentes (a lista está em `docs/02-lista-de-meshes.md`, seção 7). Escrito para
quem **está começando no Blender** — sem atalho escondido, sem "é só fazer".

Se você nunca abriu o Blender: leia só as seções 1, 2 e 6 primeiro, faça uma
palmeira, e depois volte para o resto.

---

## 0. Setup do Blender (uma vez só)

1. Baixe em **blender.org** (versão 4.x). Instalação normal, next-next-finish.
2. Abra. Você vê o cubo padrão, a câmera e a luz. Não precisa deles.
3. Vá em **Edit → Preferences → Add-ons** e ative **"Import-Export: Wavefront OBJ"**
   (já vem instalado, só precisa ligar). É o formato que o Roblox importa melhor.
4. **Unidades** — este passo é o que mais gente esquece:
   - Painel direito, aba **Scene Properties** (o ícone de cone/câmera) →
     **Units**.
   - `Unit System: Metric`, `Unit Scale: 1.0`, `Length: Meters`.
   - Não mude para "None". Deixe Metric, e a gente acerta a escala na hora de
     exportar (seção 5).
5. Salve esse arquivo vazio como `vermelho-rp-template.blend` — você vai
   reutilizar.

---

## 1. A regra de escala: 1 stud = 1 unidade

No Vermelho RP, **1 stud = 1 unidade** do arquivo exportado. Nossos `.obj`
seguem isso e o mapa inteiro foi pensado assim.

Referências para não errar:

| Objeto | Tamanho em studs | Em metros (Blender) |
|---|---|---|
| Jogador R6 | 5 de altura | 5 |
| Porta | 3,4 × 6,2 | 3,4 × 6,2 |
| Carro popular | 6 × 4,3 × 14,3 | 6 × 4,3 × 14,3 |
| Palmeira | 18 a 24 de altura | 18 a 24 |
| Poste de luz | 14,8 | 14,8 |
| Prédio de 4 andares | 29 × 32 × 23 | 29 × 32 × 23 |

Ou seja: **trabalhe em "metros" como se fossem studs**. Uma palmeira de 20 m
no Blender vai virar uma palmeira de 20 studs no Roblox, que é o certo
(comparada ao jogador de 5, ela fica 4× mais alta — como uma palmeira real).

### Como conferir a altura no Blender

Com o objeto selecionado, aperte **N** (painel lateral) → aba **Item** →
`Dimensions`. Ali você lê X, Y, Z em metros. Use isso o tempo todo.

---

## 2. Orientação: frente para -Z, Y para cima

Isso é o que faz o objeto nascer "de pé e olhando para o lado certo".

| Eixo | No Blender | No Roblox depois da exportação |
|---|---|---|
| Y | para cima | para cima |
| **-Z** | **frente do objeto** | frente do objeto |
| +X | direita | direita |

No Blender, a vista de frente (**Numpad 1**) olha para **-Y**. A frente do seu
objeto deve apontar para **-Z**, que é a direção "para dentro da tela" quando
você olha de cima (**Numpad 7** mostra o plano XZ).

**Na prática:** modele com o "nariz" do objeto apontando para onde o eixo
**-Z** aponta. No carro, o capô fica em -Z e o porta-malas em +Z.

> Se ficar confuso: modele do jeito que for mais confortável e, no final,
> selecione tudo e aperte **R**, **Z**, **90** para girar no eixo vertical.
> Só confira com `N → Dimensions` que não deformou.

---

## 3. Modelando a palmeira (primeiro exercício)

Este é o item mais importante (20 cópias) e o melhor para aprender, porque
usa as três técnicas que você vai repetir: extrusão, `Subdivision` e curva.

### Tronco

1. Apague o cubo padrão (**X** → Delete).
2. **Add → Mesh → Cylinder** (`Shift+A`). No canto inferior esquerdo, abra
   o painel que aparece e ponha `Vertices: 12`.
3. Aperte **N** e ponha em `Dimensions`: **0,9 × 0,9 × 18** (tronco fino e
   alto, 18 studs).
4. **Tab** (entra no Edit Mode). Selecione o anel de cima (**Alt+clique** no
   anel, ou **B** para caixa de seleção).
5. Aperte **S** e digite `0.55`, **Enter** — o topo afina. Isso já dá cara de
   palmeira.
6. Segure **Ctrl+Shift+clique**... não. Para dar a curva: saia do Edit Mode
   (**Tab**), adicione **Simple Deform**:
   **Modifiers → Add Modifier → Deform → Simple Deform**.
   `Method: Bend`, `Axis: X`, `Angle: 12°`.
7. Aplique o modificador (**Ctrl+A** com o mouse sobre o painel, ou o menu
   ▾ → `Apply`).

### Folhas

Fazer 8 folhas na mão é chato. O caminho rápido:

1. **Add → Mesh → Plane**. `Dimensions`: **0,6 × 6 × 0** (uma tira longa).
2. **Tab**, selecione os dois vértices de uma ponta, aperte **S** `0.15` —
   a folha afina na ponta.
3. **Add Modifier → Generate → Subdivision Surface**, `Levels: 1`.
4. Posicione no topo do tronco, com a base da folha no centro e a ponta para
   fora e para baixo (rotacione um pouco: **R**, **X**, `-25`).
5. **Shift+D** para duplicar, **R**, **Z**, `45` para girar. Repita até ter 8
   folhas em volta (8 × 45° = 360°).
6. Para dar aquele "leque" de palmeira: selecione 4 folhas e rotacione mais
   `-15°` em X, criando duas camadas.

### Junte tudo

1. Selecione tronco + folhas.
2. **Ctrl+J** (Join) — vira um objeto só.
3. **Tab**, **A** (seleciona tudo), **Shift+N** (recalcula normais para fora).
   **Isso é obrigatório** — normal invertida = objeto invisível ou preto no
   Roblox.
4. **N → Dimensions**: confira que a altura ficou entre 18 e 24.
5. A base do tronco deve estar **em Z = 0** (o chão). Se não estiver, selecione
   tudo em Object Mode e ponha `Location Z = 0`.

Pronto. Esse é o processo para **qualquer** item orgânico: forma base com
primitiva → `Subdivision` para suavizar → juntar → `Shift+N` → conferir escala.

---

## 4. Modelando os outros 11 itens (receita curta)

| Item | Base | Truque |
|---|---|---|
| **Árvore comum** | Cylinder (tronco) + Icosphere (copa) | `Subdivision` 2 na copa; `Displace` com textura `Clouds` dá a irregularidade |
| **Ônibus urbano** | Cube → extrusões | Molde o perfil lateral com **E** (extrude) e **G** (mover); janelas = `Loop Cut` + extrusão para dentro |
| **Bomba de combustível** | Cube + Cylinder | Corpo em caixa; visor em `Plane` separado; mangueira em curva (`Add → Curve → Path`) |
| **Guarda-sol** | Cylinder `Vertices: 8` | Selecione o topo, **S** `0.05` → cone de 8 gomos. Dê `Solidify` (0,1) para ter espessura |
| **Bicicleta** | Cylinder fino + Curve | Quadro = `Curve → Bezier` com `Bevel Depth 0.15`; rodas = `Torus` |
| **Caminhão de bombeiro** | Cube + extrusão | Mesma técnica do ônibus; escada = 2 `Curve` + 12 `Cube` degrau |
| **Caminhão de lixo** | Cube + extrusão | Caçamba inclinada: selecione face traseira e **G** para dentro |
| **Boia / salva-vidas** | Torus | `Major Radius 1.2`, `Minor Radius 0.25`, `Major Segments 16`. Achate em Z (`S`, `Z`, `0.35`) |
| **Carrinho de supermercado** | Cube → Wireframe | 5 `Cube` finos + `Wireframe` modifier para a grade; ou 30 `Cube` (mais leve no Roblox) |
| **Cachorro (NPC)** | Cube + Subdivision | Comece com 1 cubo para o corpo, 1 para a cabeça, 4 para as patas, junte, `Subdivision` 2. Depois rig |
| **Fonte do parque** | Cylinder (bacia) + Curve (bica) | Bacia = 2 Cylinder (externo oco); água = `Plane` com `Wave` modifier |

### Regra de ouro de contagem de triângulos

No Blender aperte **N → Viewport Overlays → Statistics** (ícone de duas bolinhas,
no canto superior direito da viewport) para ver `Tris` do objeto selecionado.

| Item | Teto de triângulos |
|---|---|
| Prop pequeno (boia, bicicleta, guarda-sol) | até 3.000 |
| Item médio (bomba, carrinho) | até 8.000 |
| Item grande (ônibus, caminhão, árvore) | até 15.000 |
| Palmeira | até 5.000 |

Se passar: **Add Modifier → Generate → Decimate**, `Ratio: 0.5`. Para malha
orgânica, o `Decimate` quase não estraga a forma.

---

## 5. Exportando para o Roblox

### Passo a passo

1. **Selecione só o que quer exportar.** O exportador do Blender exporta a cena
   inteira por padrão, e isso pode levar a câmera e a luz junto.
2. **File → Export → Wavefront (.obj)**
3. No painel que abre, à direita:

   | Campo | Valor |
   |---|---|
   | `Selected Only` | **marcado** |
   | `Apply Modifiers` | **marcado** (senão a subdivisão vai embora) |
   | `Object Rotation` | **marcado** |
   | `Forward Axis` | **-Z** |
   | `Up Axis` | **Y** |
   | `Scale` | **1.00** |
   | `Triangulate Faces` | marcado (opcional, mas deixa previsível) |
   | `Write Normals` | **marcado** (ajuda no Studio) |
   | `Write Materials` | desmarcado, se só for usar cor sólida |

4. Clique **Export OBJ**. Salve em
   `work/vermelho-rp/assets/meshes/palmeira.obj`.

### A armadilha do eixo (importante)

O Blender exporta com os eixos trocados se você não prestar atenção, e o termo
confunde:

- **`Forward Axis: -Z`** + **`Up Axis: Y`** = "a saída usa Y para cima e -Z para
  frente" — que é exatamente o que o Roblox quer. **É o que você quer.**
- Se você escolher `Forward: -Y` + `Up: Z` (o padrão antigo do Blender), o
  objeto chega deitado no Roblox e você vai ter que girar de volta — o que
  estraga a escala se não tomar cuidado.

> **Teste rápido:** exporte uma caixa de `Dimensions 2 × 4 × 10` (L × A × C).
> Importe no Studio. Ela tem que chegar com `Size = 2, 4, 10` (X, Y, Z).
> Se chegar `10, 2, 4`, os eixos estão trocados — volte e corrija a exportação.
> Faça esse teste **uma vez** e nunca mais.

### Se você errou a escala

Se o objeto chegou 100× maior no Studio (paredes de 3000 studs), é porque a
malha saiu em "metros reais" e não em studs. Duas saídas:

1. No exportador, ponha `Scale: 1.00` e regenere (a escala já está certa se você
   modelou 1 unidade = 1 stud).
2. Ou, no Blender antes de exportar: **A** para selecionar tudo, **S**, `1`,
   **Enter**... não ajuda. O certo: **Object → Apply → Scale** (com o objeto em
   `Scale: 1.0`).

**Nunca** conserte escala no Studio com o `Size`. Isso estica a malha e a
colisão fica errada.

---

## 6. Importando no Studio

### Caminho normal (3D Importer)

1. Studio aberto no seu `Place`.
2. Menu **Home → Import 3D**.
3. **...** → escolha o `.obj`.
4. Na prévia, **`Scale = 1.000`** (não mexa em nada; já está em studs).
5. Confira o eixo: deve aparecer em pé e de frente. Se estiver deitado, o
   problema foi na exportação (seção 5), não aqui.
6. Marque **Upload to Roblox** — sem isso a mesh só existe no seu PC e some
   quando você publicar.
7. **Collision Fidelity:**
   - `Box` — palmeira, guarda-sol, boia, prop compacto
   - `Hull` — árvore, ônibus, caminhão
   - **Nunca** `Precise` em coisa grande: é caro e raramente necessário
8. **Import**. A peça aparece no `Workspace`.

### Depois de importar — checklist de 30 segundos

Para cada mesh importada, confira:

- [ ] **`Size`** bate com o que você modelou? (compare com a tabela da seção 1)
- [ ] **`Anchored = true`**? (mesh solta cai pelo mapa)
- [ ] **`CanCollide`** correto? (props de decoração: `false`; parede/chão: `true`)
- [ ] **`CanQuery`** — deixe `true`. Se a mesh for enorme, `false` melhora o
      raycast do mouse
- [ ] **`DoubleSided = false`** — as malhas são fechadas, double-sided dobra o
      custo sem ganho
- [ ] **`Material`** — `SmoothPlastic` para a maioria; `Wood` para tronco;
      `Grass` para folhagem
- [ ] **`CastShadow`** — desligue em item pequeno e em folhagem (sombra de folha
      é caro e quase não aparece)

### Organizando

Crie uma pasta no `Workspace` por categoria:

```
Workspace
  Map
    Meshes
      Veiculos
      Props
      Predios
      Natureza
    Parts
```

Isso deixa o `StreamingEnabled` eficiente (ele descarrega por distância) e o
time consegue achar as coisas.

### Como usar o mesmo mesh em vários lugares

**Clone** (`Ctrl+D` no Explorer, ou `:Clone()` no script). Clonar custa **zero**
malha adicional na memória — o Roblox guarda uma malha e desenha várias
instâncias. Gerar arquivo novo para cada cópia, sim, custa.

---

## 7. Colisão: o que mais dá problema

| Situação | Faça |
|---|---|
| Palmeira / árvore | `CollisionFidelity = Box`, com uma `Part` invisível fina no tronco se precisar de colisão exata |
| Guarda-sol | `CanCollide = false` (o jogador passa por baixo) |
| Boia | `CanCollide = false` |
| Ônibus / caminhão | `Hull`; a mesh inteira colide, é o que você quer |
| Folhagem (copa de árvore) | `CanCollide = false` na copa, colisão só no tronco |
| Carrinho de supermercado | `Box`; grade fina com colisão precisa é infernal |

Regra: se o jogador **não precisa subir nem esbarrar**, `CanCollide = false`.
Colisão em peça decorativa é a maior fonte de "o jogador travou no meio do mapa".

---

## 8. Ordem recomendada de trabalho

Não tente fazer os 12 de uma vez. Ordem por impacto no mapa:

1. **Palmeira** — 20 cópias, muda a praia inteira. 1 tarde de trabalho.
2. **Árvore** — 45 cópias no total, resolve quintal e parque. Reaproveite o
   tronco da palmeira.
3. **Ônibus** — o veículo mais visto. 1 dia.
4. **Bomba de combustível** — objeto-chave do posto. Meio dia.
5. **Guarda-sol** — rápido, só um cone. 1 hora.
6. **Boia** — 15 minutos (Torus + achatamento).
7. **Bicicleta** — meio dia (a curva do quadro é a parte chata).
8. **Caminhões** (lixo e bombeiro) — 1 dia cada.
9. **Carrinho de supermercado** — 2 horas.
10. **Cachorro** — o mais difícil: precisa de mesh **e** rig. Deixe por último.
11. **Fonte** — só depois que o parque estiver posicionado no mapa.

Enquanto não estiver pronto, use a aproximação em `Part` que está descrita em
`docs/02-lista-de-meshes.md`. **O mapa é jogável sem nenhum desses 12.**

---

## 9. Erros clássicos (e a correção de cada um)

| Sintoma no Studio | Causa | Correção |
|---|---|---|
| Mesh chegou **gigante** (100×) | exportou sem `Scale 1.00` ou com unidades em metros reais | refaça a exportação com `Scale: 1.00` |
| Mesh chegou **deitada** | eixos de exportação trocados | `Forward: -Z`, `Up: Y` |
| Mesh **invisível** ou **preta** | normais invertidas | Blender: **Tab → A → Shift+N**; reexportar |
| Mesh com **furo** | faces faltando / `Apply Modifiers` desmarcado | marque `Apply Modifiers`, refaça |
| Mesh **cai pelo mapa** | `Anchored = false` | marque `Anchored` |
| Jogador **trava** perto da mesh | `CollisionFidelity = Precise` ou `CanCollide` em decoração | troque para `Box`/`Hull` ou desligue `CanCollide` |
| Mesh **desaparece** ao publicar | não marcou `Upload to Roblox` | importe de novo, marcando o upload |
| Mesh **some de longe** | `StreamingEnabled` + `ModelStreamingMode` | é o esperado; ajuste a distância no `Workspace` |
| Perdeu o **material/cor** | exportou sem `Write Materials`, ou mesh sem UV | use `Color` + `Material` do MeshPart (é o padrão do projeto) |
| **Sumiu uma parte** ao exportar | exportou com `Selected Only` e esqueceu de selecionar | selecione tudo antes |

---

## 10. Atalhos que você vai usar toda hora

| Tecla | Faz |
|---|---|
| **Tab** | entra/sai do Edit Mode |
| **1 / 2 / 3** | seleciona vértice / aresta / face |
| **G** | move (arrastar com o mouse) |
| **S** | escala |
| **R** | rotaciona |
| **E** | extrusa (puxa geometria nova) |
| **Ctrl+R** | Loop Cut (corta em anel — faz janela de ônibus em 2 cliques) |
| **Alt+clique** | seleciona um anel inteiro de arestas |
| **Shift+N** | recalcula normais para fora (**o mais importante da lista**) |
| **Ctrl+J** | junta objetos selecionados |
| **Shift+D** | duplica |
| **X** | apaga (com menu: vértice/aresta/face) |
| **N** | painel de medidas |
| **Numpad 1 / 3 / 7** | vista de frente / lado / topo |
| **Numpad 5** | alterna perspectiva/ortográfica |
| **Z** | menu de modo de exibição (wireframe ajuda a ver a malha) |

---

## 11. Resumo em 6 linhas

1. Blender em metros, **1 metro = 1 stud**, e a palmeira tem 18–24.
2. Frente do objeto aponta para **-Z**, Y para cima.
3. Forma base com primitiva → `Subdivision` → juntar (`Ctrl+J`) →
   `Shift+N` para as normais.
4. Exportar: `Selected Only`, `Apply Modifiers`, `Forward -Z`, `Up Y`, `Scale 1.00`.
5. Studio: **Home → Import 3D**, escala 1.000, marque **Upload to Roblox**,
   `Collision Fidelity = Box` ou `Hull`.
6. Depois de importar: `Anchored = true`, `DoubleSided = false`, e
   `CanCollide = false` em decoração.
