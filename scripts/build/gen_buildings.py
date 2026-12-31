"""gen_buildings.py — construcoes do Vermelho RP em .obj

Saida (em assets/meshes/):
  predio_bloco.obj       predio de 4 andares com janelas, 26 x 20 x 33 studs
  casa_simples.obj       casa de bairro com telhado de duas aguas, 18 x 15 studs
  loja_fachada.obj       loja de rua com vitrine, toldo e letreiro, 22 x 16 studs

IMPORTANTE — leia antes de usar no jogo:
  Estes .obj sao MODULOS DE REFERENCIA. No mapa de verdade, a maior parte
  destes predios deve ser feita com Parts normais no Studio (ou com o plugin
  de construcao), porque:
    * um predio em Partes e mais leve e mais barato de colidir que uma mesh;
    * o jogador vai querer entrar por portas — porta precisa ser peca propria,
      com CanCollide e um ProximityPrompt, e isso se faz com Part, nao com mesh;
    * textura de janela e mais nitida com SurfaceGui numa Part.
  Use as meshes para: predios de fundo (skyline, longe do jogador), fachadas
  repetidas e o que nunca vai ser aberto.

Convencao: 1 unidade = 1 stud, Y para cima, frente = -Z, base em y = 0.

Uso:  python3 scripts/build/gen_buildings.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import objlib as O  # noqa: E402


# ---------------------------------------------------------------------------
# 1. predio bloco (4 andares)
# ---------------------------------------------------------------------------


def build_predio():
    m = O.Mesh("predio_bloco")
    W = 26.0          # largura (X)
    D = 20.0          # profundidade (Z)
    FLOOR = 7.6       # altura do pe-direito
    N = 4             # andares
    WALL = 0.6

    # --- corpo: um bloco por andar, para dar a laje saliente entre eles
    for f in range(N):
        y0 = f * FLOOR
        O.box(m, "estrutura",
              (0, y0 + FLOOR / 2.0, 0), (W, FLOOR, D))
        # laje saliente (1 stud para fora nas quatro faces)
        O.box(m, "estrutura",
              (0, y0 + FLOOR - 0.30, 0), (W + 1.4, 0.60, D + 1.4))

    # --- telhado: platibanda (mureta em volta)
    topo = N * FLOOR
    O.box(m, "estrutura", (0, topo - 0.2, 0), (W + 1.4, 0.4, D + 1.4))
    for s in (-1, 1):
        O.box(m, "estrutura", (s * (W / 2.0 + 0.4), topo + 0.9, 0), (0.8, 1.8, D + 1.4))
        O.box(m, "estrutura", (0, topo + 0.9, s * (D / 2.0 + 0.4)), (W + 1.4, 1.8, 0.8))

    # --- janelas: grade de 6 colunas x 4 andares, nas duas faces maiores
    WIN_W, WIN_H = 2.60, 3.40
    cols = 6
    passo = (W - 3.0) / cols
    for f in range(N):
        yc = f * FLOOR + 3.30
        for i in range(cols):
            xc = -W / 2.0 + 1.5 + passo * (i + 0.5)
            for s in (-1, 1):
                zf = s * (D / 2.0)
                # vao da janela (afundado 0.30 para dentro)
                z_in = zf - s * 0.30
                O.box(m, "janela", (xc, yc, z_in), (WIN_W, WIN_H, 0.12))
                # moldura: 4 pecas finas em volta
                O.box(m, "moldura", (xc, yc + WIN_H / 2.0 + 0.14, zf + s * 0.06),
                      (WIN_W + 0.5, 0.28, 0.24))
                O.box(m, "moldura", (xc, yc - WIN_H / 2.0 - 0.20, zf + s * 0.06),
                      (WIN_W + 0.5, 0.34, 0.32))
                for sx in (-1, 1):
                    O.box(m, "moldura",
                          (xc + sx * (WIN_W / 2.0 + 0.22), yc, zf + s * 0.06),
                          (0.30, WIN_H + 0.5, 0.24))
                # caixa de ar-condicionado em algumas janelas
                if (f + i) % 3 == 0:
                    O.box(m, "detalhes",
                          (xc + 1.05, yc - WIN_H / 2.0 - 0.55, zf + s * 0.45),
                          (1.30, 0.90, 0.90))

    # --- fachada frontal: porta de entrada + marquise
    y_porta = 0.0
    O.box(m, "porta", (0, 2.60, -D / 2.0 - 0.05), (3.60, 5.20, 0.34))
    O.box(m, "moldura", (0, 5.40, -D / 2.0 - 0.10), (4.60, 0.50, 0.50))
    O.box(m, "marquise", (0, 6.10, -D / 2.0 - 0.90), (7.40, 0.40, 2.20))
    # duas colunas da marquise
    for s in (-1, 1):
        O.box(m, "detalhes", (s * 3.40, 3.05, -D / 2.0 - 1.70), (0.50, 6.10, 0.50))

    # --- janelas do terreo afastadas da porta
    for i in (0, 5):
        xc = -W / 2.0 + 1.5 + passo * (i + 0.5)
        for s in (-1, 1):
            O.box(m, "janela", (xc, 3.30, s * (D / 2.0 - 0.30)), (WIN_W, 3.10, 0.12))

    # --- escada de incêndio lateral (visual, do lado -X)
    for f in range(1, N):
        y = f * FLOOR
        O.box(m, "detalhes", (-W / 2.0 - 1.1, y + 0.20, 0), (2.0, 0.24, 7.0))   # patamar
        O.box(m, "detalhes", (-W / 2.0 - 2.05, y + 1.05, 0), (0.16, 1.70, 7.0))  # guarda-corpo
        O.box(m, "detalhes", (-W / 2.0 - 1.10, y + 1.05, -3.50), (2.0, 1.70, 0.14))
    # escada entre andares (bloco inclinado aproximado por degraus)
    for f in range(N - 1):
        for k in range(4):
            y = f * FLOOR + 0.5 + k * 1.7
            O.box(m, "degraus", (-W / 2.0 - 1.1, y, 2.6 - k * 0.55), (1.6, 0.18, 1.0))

    # --- letreiro com o nome do predio (placa vazia, texto vai na Part)
    O.box(m, "letreiro", (0, 6.60, -D / 2.0 - 0.30), (8.0, 1.10, 0.24))

    return m, {
        "arquivo": "predio_bloco.obj",
        "nome": "Predio bloco (4 andares)",
        "uso": "Fundo de rua e quarteirao comercial. Melhor como MeshPart sem colisao fina.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 2. casa simples
# ---------------------------------------------------------------------------


def build_casa():
    m = O.Mesh("casa_simples")
    W = 18.0       # largura (X)
    D = 14.0       # profundidade (Z)
    PAREDE = 9.0   # altura da parede
    BEIRAL = 1.2   # quanto o telhado passa da parede

    # --- paredes (bloco macico; no jogo use Part + porta recortada)
    O.box(m, "paredes", (0, PAREDE / 2.0, 0), (W, PAREDE, D))

    # --- embasamento de concreto (0.5 acima do chao)
    O.box(m, "base", (0, 0.25, 0), (W + 0.8, 0.5, D + 0.8))

    # --- telhado de duas aguas: perfil triangular extrudado em X
    h_tel = 4.4
    tri = [(-D / 2.0 - BEIRAL, PAREDE - 0.30),
           (D / 2.0 + BEIRAL, PAREDE - 0.30),
           (0.0, PAREDE + h_tel)]
    O.prism(m, "telhado", tri, "x", -W / 2.0 - BEIRAL, W / 2.0 + BEIRAL)

    # cumeeira
    O.cylinder(m, "telhado", (-W / 2.0 - BEIRAL, PAREDE + h_tel, 0),
               (W / 2.0 + BEIRAL, PAREDE + h_tel, 0), 0.28, segs=8)

    # --- porta da frente
    O.box(m, "porta", (0, 3.10, -D / 2.0 - 0.06), (3.40, 6.20, 0.28))
    O.box(m, "moldura", (0, 6.35, -D / 2.0 - 0.10), (4.20, 0.40, 0.42))
    for s in (-1, 1):
        O.box(m, "moldura", (s * 1.80, 3.20, -D / 2.0 - 0.10), (0.34, 6.40, 0.42))
    # degrau da entrada
    O.box(m, "base", (0, 0.62, -D / 2.0 - 1.05), (4.60, 0.34, 1.90))

    # --- janelas (2 na frente, 2 no fundo, 1 de cada lado)
    jw, jh = 3.20, 3.20
    for xc in (-5.60, 5.60):
        for s in (-1, 1):
            zf = s * (D / 2.0)
            O.box(m, "janela", (xc, 4.60, zf - s * 0.22), (jw, jh, 0.14))
            O.box(m, "moldura", (xc, 4.60 + jh / 2.0 + 0.18, zf + s * 0.04),
                  (jw + 0.44, 0.28, 0.30))
            O.box(m, "moldura", (xc, 4.60 - jh / 2.0 - 0.30, zf + s * 0.06),
                  (jw + 0.52, 0.44, 0.42))
            for sx in (-1, 1):
                O.box(m, "moldura", (xc + sx * (jw / 2.0 + 0.20), 4.60, zf + s * 0.04),
                      (0.28, jh + 0.4, 0.30))
    for s in (-1, 1):
        O.box(m, "janela", (s * (W / 2.0 - 0.22), 4.60, 0.0), (0.14, jh, jw))
        O.box(m, "moldura", (s * (W / 2.0 + 0.06), 4.60 - jh / 2.0 - 0.30, 0),
              (0.42, 0.44, jw + 0.52))

    # --- varanda / alpendre na frente
    O.box(m, "varanda", (0, 0.55, -D / 2.0 - 1.60), (9.20, 0.30, 3.20))
    for s in (-1, 1):
        O.box(m, "detalhes", (s * 4.30, 2.60, -D / 2.0 - 2.90), (0.32, 5.20, 0.32))
    O.box(m, "varanda", (0, 5.30, -D / 2.0 - 1.70), (9.60, 0.34, 3.60))

    # --- muro baixo com portao (modulo de frente)
    for s in (-1, 1):
        O.box(m, "muro", (s * 5.90, 1.10, -D / 2.0 - 3.90), (6.20, 2.20, 0.40))
    O.box(m, "muro", (0, 0.90, -D / 2.0 - 3.90), (5.60, 1.80, 0.24))   # portao

    # --- caixa d'agua no telhado (classico brasileiro)
    O.cylinder(m, "caixa_agua", (3.60, PAREDE + 1.40, 1.20),
               (3.60, PAREDE + 3.30, 1.20), 1.30, segs=14)
    O.cylinder(m, "caixa_agua", (3.60, PAREDE + 3.30, 1.20),
               (3.60, PAREDE + 3.70, 1.20), 1.36, r2=0.80, segs=14)
    for dx, dz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        O.box(m, "detalhes", (3.60 + dx * 0.80, PAREDE + 0.60, 1.20 + dz * 0.80),
              (0.24, 1.60, 0.24))

    # --- chamine
    O.box(m, "telhado", (-5.40, PAREDE + 2.60, 2.60), (1.10, 5.20, 1.10))

    return m, {
        "arquivo": "casa_simples.obj",
        "nome": "Casa simples com telhado",
        "uso": "Bairro residencial. Bom para casa de fundo (nao entra) ou base de casa alugavel.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 3. loja com vitrine
# ---------------------------------------------------------------------------


def build_loja():
    m = O.Mesh("loja_fachada")
    W = 22.0
    D = 16.0
    H = 10.0

    # --- corpo da loja
    O.box(m, "paredes", (0, H / 2.0, 0), (W, H, D))
    O.box(m, "base", (0, 0.25, 0), (W + 0.6, 0.5, D + 0.6))

    # --- faixa de fachada (cor diferente, 2 studs de altura no topo)
    O.box(m, "fachada", (0, H - 1.0, -D / 2.0 - 0.14), (W, 2.0, 0.30))

    # --- vitrine: 2 vaos grandes de vidro + montantes
    vw, vh = 6.60, 4.60
    vy = 4.10
    for xc in (-6.20, 6.20):
        O.box(m, "vitrine", (xc, vy, -D / 2.0 - 0.04), (vw, vh, 0.16))
        # moldura
        O.box(m, "moldura", (xc, vy + vh / 2.0 + 0.20, -D / 2.0 - 0.18),
              (vw + 0.5, 0.40, 0.30))
        O.box(m, "moldura", (xc, vy - vh / 2.0 - 0.30, -D / 2.0 - 0.22),
              (vw + 0.5, 0.60, 0.40))
        for sx in (-1, 1):
            O.box(m, "moldura", (xc + sx * (vw / 2.0 + 0.22), vy, -D / 2.0 - 0.18),
                  (0.34, vh + 0.5, 0.30))

    # --- porta de vidro central
    O.box(m, "vitrine", (0, 3.60, -D / 2.0 - 0.05), (3.60, 6.40, 0.16))
    for s in (-1, 1):
        O.box(m, "moldura", (s * 1.90, 3.70, -D / 2.0 - 0.18), (0.30, 6.60, 0.30))
    O.box(m, "moldura", (0, 6.95, -D / 2.0 - 0.20), (4.20, 0.36, 0.34))
    # puxador
    O.box(m, "detalhes", (1.20, 3.20, -D / 2.0 - 0.24), (0.16, 1.40, 0.14))

    # --- toldo inclinado sobre a vitrine
    toldo = [(-D / 2.0 - 3.40, 8.90), (-D / 2.0 - 0.10, 9.40),
             (-D / 2.0 - 0.10, 9.10), (-D / 2.0 - 3.20, 8.30)]
    O.prism(m, "toldo", toldo, "x", -W / 2.0 - 0.3, W / 2.0 + 0.3)
    # aba do toldo
    O.box(m, "toldo", (0, 8.20, -D / 2.0 - 3.30), (W + 0.6, 0.70, 0.26))
    # duas hastes de apoio
    for s in (-1, 1):
        O.cylinder(m, "detalhes", (s * (W / 2.0 - 1.0), 6.60, -D / 2.0 - 2.60),
                   (s * (W / 2.0 - 1.0), 8.40, -D / 2.0 - 3.20), 0.12, segs=8)

    # --- letreiro acima do toldo (placa lisa: o texto vai numa Part/SurfaceGui)
    O.box(m, "letreiro", (0, 9.60, -D / 2.0 - 0.30), (11.0, 1.60, 0.34))
    for s in (-1, 1):
        O.box(m, "letreiro", (s * 5.70, 9.60, -D / 2.0 - 0.26), (0.40, 1.90, 0.42))

    # --- luminarias da fachada
    for xc in (-9.0, 9.0):
        O.box(m, "detalhes", (xc, 8.10, -D / 2.0 - 0.40), (0.70, 0.34, 0.70))

    # --- calcada da loja (2 studs)
    O.box(m, "calcada", (0, 0.10, -D / 2.0 - 2.10), (W + 1.0, 0.20, 4.20))

    # --- ar-condicionado e tubulacao no telhado
    O.box(m, "detalhes", (6.40, H + 0.70, 3.00), (2.20, 1.40, 2.20))
    O.box(m, "detalhes", (-6.00, H + 0.55, 2.40), (1.60, 1.10, 1.60))

    # --- ralo e bueiro na calcada
    O.box(m, "detalhes", (-8.60, 0.24, -D / 2.0 - 1.60), (1.00, 0.10, 0.70))

    return m, {
        "arquivo": "loja_fachada.obj",
        "nome": "Loja de rua com vitrine",
        "uso": "Quarteirao comercial. Premiar com MeshPart só a fachada; o interior em Partes.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------


def main():
    O.start("gen_buildings.py — construcoes")
    total = 0
    for b in (build_predio, build_casa, build_loja):
        mesh, meta = b()
        mesh.center_on_base()
        st = mesh.write(O.out_path(meta["arquivo"]), meta["nome"] + " — " + meta["uso"])
        total += st["tris"]
        print("     dims (X, Y, Z) = %s studs" % (mesh.size(),))
    print("  total de triangulos nas construcoes: %d" % total)


if __name__ == "__main__":
    main()
