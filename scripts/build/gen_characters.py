"""gen_characters.py — pecas de personagem estilo R6 do Vermelho RP em .obj

Saida (em assets/meshes/):
  r6_cabeca.obj    bloco de cantos arredondados, 2 x 1 x 1 studs
  r6_torso.obj     tronco com gola, cinto e bolsos, 2 x 2 x 1 studs
  r6_braco.obj     braco com mao, 1 x 2 x 1 studs
  r6_perna.obj     perna com pe, 1 x 2 x 1 studs
  r6_conjunto.obj  as pecas montadas no rig: 5.0 studs de altura total

Escala — medidas canonicas do rig R6 do Roblox, para as pecas encaixarem
nas juntas (Motor6D) sem ajuste manual. A posicao e o CENTRO da peca:

  cabeca .......... 2.0 x 1.0 x 1.0   centro y = 4.5  (topo 5.0)
  torso ........... 2.0 x 2.0 x 1.0   centro y = 3.0  (2.0 a 4.0)
  braco ........... 1.0 x 2.0 x 1.0   centro y = 3.0  (2.0 a 4.0), x = +-1.5
  perna ........... 1.0 x 2.0 x 1.0   centro y = 1.0  (0.0 a 2.0), x = +-0.5

  altura total = 5.0 studs (exatamente o R6 classico).
  A cabeca usa cantos arredondados, entao a caixa de contorno e 2 x 1 x 1
  mas a silhueta arredonda como a cabeca Blockhead do Roblox.

Convencao: 1 unidade = 1 stud, Y para cima, frente = -Z.
As 4 pecas soltas saem com a origem no CENTRO (padrao do rig R6). O
r6_conjunto.obj e o unico com a base no chao (y = 0), para usar como
manequim ou referencia de escala.

Uso no Studio: importar cada peca e trocar o MeshPart correspondente do rig
R6, refazendo o Motor6D. O caminho mais simples e usar r6_conjunto como
manequim/NPC parado, nao como avatar jogavel.

Uso:  python3 scripts/build/gen_characters.py
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import objlib as O  # noqa: E402

# medidas canonicas do rig R6 (largura, altura, profundidade)
CABECA = (2.0, 1.0, 1.0)
TORSO = (2.0, 2.0, 1.0)
MEMBRO = (1.0, 2.0, 1.0)

# centros no rig
Y_CABECA = 4.50
Y_TORSO = 3.00
Y_MEMBRO = 3.00
Y_PERNA = 1.00
X_BRACO = 1.50
X_PERNA = 0.50


def _super(m, group, center, size, n=6.0, segs=16, rings=8):
    O.superellipsoid(m, group, center, size, n=n, segs=segs, rings=rings)


# ---------------------------------------------------------------------------
# 1. cabeca
# ---------------------------------------------------------------------------


def build_cabeca():
    m = O.Mesh("r6_cabeca")

    # bloco de cantos arredondados (a cabeca Blockhead do Roblox)
    _super(m, "cabeca", (0, 0, 0), CABECA, n=5.0, segs=20, rings=10)

    # olhos e boca, levemente afundados na face da frente (-Z)
    for s in (-1, 1):
        O.box(m, "olhos", (s * 0.36, 0.06, -0.47), (0.30, 0.26, 0.08))
    O.box(m, "boca", (0, -0.22, -0.47), (0.46, 0.11, 0.07))

    return m, {
        "arquivo": "r6_cabeca.obj",
        "nome": "Cabeca R6",
        "uso": "Cabeca de NPC/avatar. Origem no centro (y = 4.5 no rig).",
    }


# ---------------------------------------------------------------------------
# 2. torso
# ---------------------------------------------------------------------------


def build_torso():
    m = O.Mesh("r6_torso")

    # tronco (origem = centro do torso no rig)
    _super(m, "torso", (0, 0, 0), TORSO, n=7.0, segs=16, rings=8)

    # pescoco: sobe 0.2 para dentro da cabeca
    O.cylinder(m, "pescoco", (0, 0.98, 0), (0, 1.18, 0), 0.30, segs=12)

    # gola da camisa
    O.box(m, "detalhes", (0, 0.94, 0), (1.86, 0.14, 0.94))

    # cinto e fivela
    O.box(m, "detalhes", (0, -0.82, 0), (2.02, 0.20, 1.02))
    O.box(m, "detalhes", (0, -0.82, -0.53), (0.40, 0.26, 0.06))

    # bolsos (uniforme / colete) e gola polo
    for s in (-1, 1):
        O.box(m, "detalhes", (s * 0.58, 0.18, -0.50), (0.54, 0.48, 0.08))
        O.box(m, "detalhes", (s * 0.30, 0.76, -0.44), (0.50, 0.32, 0.10))

    return m, {
        "arquivo": "r6_torso.obj",
        "nome": "Torso R6",
        "uso": "Tronco de NPC/avatar. Origem no centro (y = 3.0 no rig).",
    }


# ---------------------------------------------------------------------------
# 3. braco
# ---------------------------------------------------------------------------


def build_braco():
    m = O.Mesh("r6_braco")

    # braco: do ombro (y = +1) ao punho (y = -0.5)
    _super(m, "braco", (0, 0.25, 0), (1.0, 1.50, 1.0), n=7.0, segs=14, rings=8)
    # mao
    _super(m, "mao", (0, -0.72, 0), (0.92, 0.60, 0.92), n=5.0, segs=14, rings=8)
    # vinco do punho
    O.cylinder(m, "detalhes", (0, -0.44, 0), (0, -0.38, 0), 0.47, segs=14)
    # manga da camisa no ombro
    O.box(m, "detalhes", (0, 0.84, 0), (1.04, 0.20, 1.04))

    return m, {
        "arquivo": "r6_braco.obj",
        "nome": "Braco R6",
        "uso": "Braco esquerdo e direito (mesma peca; espelhar no rig).",
    }


# ---------------------------------------------------------------------------
# 4. perna
# ---------------------------------------------------------------------------


def build_perna():
    m = O.Mesh("r6_perna")

    # coxa + canela
    _super(m, "perna", (0, 0.25, 0), (1.0, 1.50, 1.0), n=7.0, segs=14, rings=8)
    # pe, apontando para a frente (-Z)
    _super(m, "pe", (0, -0.76, -0.14), (0.92, 0.58, 1.28), n=6.0, segs=14, rings=8)
    # barra da calca
    O.cylinder(m, "detalhes", (0, -0.44, 0), (0, -0.38, 0), 0.49, segs=14)
    # elastico/cinto no topo
    O.cylinder(m, "detalhes", (0, 0.90, 0), (0, 0.98, 0), 0.47, segs=14)

    return m, {
        "arquivo": "r6_perna.obj",
        "nome": "Perna R6",
        "uso": "Perna esquerda e direita (mesma peca; espelhar no rig).",
    }


# ---------------------------------------------------------------------------
# 5. conjunto montado no rig
# ---------------------------------------------------------------------------


def build_conjunto():
    m = O.Mesh("r6_conjunto")

    # --- cabeca
    _super(m, "cabeca", (0, Y_CABECA, 0), CABECA, n=5.0, segs=20, rings=10)
    for s in (-1, 1):
        O.box(m, "olhos", (s * 0.36, Y_CABECA + 0.06, -0.47), (0.30, 0.26, 0.08))
    O.box(m, "boca", (0, Y_CABECA - 0.22, -0.47), (0.46, 0.11, 0.07))

    # --- torso
    _super(m, "torso", (0, Y_TORSO, 0), TORSO, n=7.0, segs=16, rings=8)
    O.cylinder(m, "pescoco", (0, Y_TORSO + 0.98, 0), (0, Y_TORSO + 1.18, 0), 0.30, segs=12)
    O.box(m, "detalhes", (0, Y_TORSO + 0.94, 0), (1.86, 0.14, 0.94))
    O.box(m, "detalhes", (0, Y_TORSO - 0.82, 0), (2.02, 0.20, 1.02))
    O.box(m, "detalhes", (0, Y_TORSO - 0.82, -0.53), (0.40, 0.26, 0.06))
    for s in (-1, 1):
        O.box(m, "detalhes", (s * 0.58, Y_TORSO + 0.18, -0.50), (0.54, 0.48, 0.08))
        O.box(m, "detalhes", (s * 0.30, Y_TORSO + 0.76, -0.44), (0.50, 0.32, 0.10))

    # --- bracos
    for s in (-1, 1):
        x = s * X_BRACO
        _super(m, "braco", (x, Y_MEMBRO + 0.25, 0), (1.0, 1.50, 1.0), n=7.0, segs=14, rings=8)
        _super(m, "mao", (x, Y_MEMBRO - 0.72, 0), (0.92, 0.60, 0.92), n=5.0, segs=14, rings=8)
        O.cylinder(m, "detalhes", (x, Y_MEMBRO - 0.44, 0), (x, Y_MEMBRO - 0.38, 0), 0.47, segs=14)
        O.box(m, "detalhes", (x, Y_MEMBRO + 0.84, 0), (1.04, 0.20, 1.04))

    # --- pernas
    for s in (-1, 1):
        x = s * X_PERNA
        _super(m, "perna", (x, Y_PERNA + 0.25, 0), (1.0, 1.50, 1.0), n=7.0, segs=14, rings=8)
        _super(m, "pe", (x, Y_PERNA - 0.76, -0.14), (0.92, 0.58, 1.28), n=6.0, segs=14, rings=8)
        O.cylinder(m, "detalhes", (x, Y_PERNA - 0.44, 0), (x, Y_PERNA - 0.38, 0), 0.49, segs=14)

    return m, {
        "arquivo": "r6_conjunto.obj",
        "nome": "Personagem R6 montado",
        "uso": "Manequim/NPC parado e referencia de escala. Base no chao (y = 0).",
    }


# ---------------------------------------------------------------------------


def main():
    O.start("gen_characters.py — pecas R6")
    total = 0
    for b in (build_cabeca, build_torso, build_braco, build_perna):
        mesh, meta = b()
        st = mesh.write(O.out_path(meta["arquivo"]), meta["nome"] + " — " + meta["uso"])
        total += st["tris"]
        print("     dims (X, Y, Z) = %s studs | origem no centro" % (mesh.size(),))

    mesh, meta = build_conjunto()
    mesh.center_on_base()      # base exatamente em y = 0
    st = mesh.write(O.out_path(meta["arquivo"]), meta["nome"] + " — " + meta["uso"])
    total += st["tris"]
    lo, hi = mesh.bbox()
    print("     dims (X, Y, Z) = %s studs | altura total = %.2f studs, base em y = %.2f"
          % (mesh.size(), hi[1] - lo[1], lo[1]))
    print("  total de triangulos nos personagens: %d" % total)


if __name__ == "__main__":
    main()
