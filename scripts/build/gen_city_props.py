"""gen_city_props.py — props urbanos do Vermelho RP em .obj

Saida (em assets/meshes/):
  prop_poste_luz.obj        poste de iluminacao publica (14 studs)
  prop_placa_pare.obj       placa de transito octogonal "PARE"
  prop_banco_praca.obj      banco de praca de ripas
  prop_lixeira.obj          lixeira publica cilindrica
  prop_hidrante.obj         hidrante de calcada
  prop_caixa_correio.obj    caixa de coleta dos Correios
  prop_cone.obj             cone de sinalizacao
  prop_cerca.obj            modulo de grade (8 studs), encaixa lado a lado

Convencao: 1 unidade = 1 stud, Y para cima, frente = -Z, base em y = 0.
Todos os props ficam com a origem no centro da base: no Studio basta posicionar
em Y = altura do chao.

Dica de jogo: quase todos esses props sao pequenos o bastante para virar
uma MeshPart unica com CollisionFidelity = Box. A peca NAO precisa de
CanCollide em cada detalhe — o colisor da mesh ja resolve.

Uso:  python3 scripts/build/gen_city_props.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import objlib as O  # noqa: E402


# ---------------------------------------------------------------------------
# 1. poste de luz
# ---------------------------------------------------------------------------


def build_poste():
    m = O.Mesh("prop_poste_luz")
    H = 14.0

    # base de concreto
    O.cylinder(m, "base", (0, 0, 0), (0, 0.55, 0), 0.62, r2=0.46, segs=12)
    O.box(m, "base", (0, 0.16, 0), (1.30, 0.32, 1.30))

    # fuste: tronco de cone levemente afinado
    O.cylinder(m, "poste", (0, 0.5, 0), (0, H, 0), 0.34, r2=0.20, segs=12)

    # anel de reforco a meia altura
    O.cylinder(m, "poste", (0, 7.0, 0), (0, 7.30, 0), 0.28, r2=0.28, segs=12)

    # braco curvo para a frente (-Z) feito de 3 segmentos
    O.cylinder(m, "braco", (0, H - 0.1, 0), (0, H + 0.55, -0.85), 0.18, segs=10)
    O.cylinder(m, "braco", (0, H + 0.55, -0.85), (0, H + 0.62, -1.95), 0.17, segs=10)
    O.cylinder(m, "braco", (0, H + 0.62, -1.95), (0, H + 0.30, -2.85), 0.16, segs=10)

    # luminaria (corpo + lente)
    O.box(m, "luminaria", (0, H + 0.10, -3.05), (0.90, 0.44, 1.30))
    O.box(m, "luminaria", (0, H - 0.18, -3.05), (0.76, 0.14, 1.10))

    # placa de identificacao no fuste
    O.box(m, "detalhes", (0, 6.10, -0.30), (0.42, 0.60, 0.08))

    return m, {
        "arquivo": "prop_poste_luz.obj",
        "nome": "Poste de luz",
        "uso": "Iluminacao da rua. PointLight presa na peca no Studio (nao vem no mesh).",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 2. placa de transito "PARE"
# ---------------------------------------------------------------------------


def build_placa():
    m = O.Mesh("prop_placa_pare")
    H = 8.20

    # poste galvanizado + base
    O.box(m, "poste", (0, 0.08, 0), (0.90, 0.16, 0.90))
    O.cylinder(m, "poste", (0, 0.1, 0), (0, H, 0), 0.14, segs=10)

    # placa octogonal (poligono no plano XY, extrudado no Z)
    r_out = 1.45
    octo = []
    for i in range(8):
        a = math.pi / 8.0 + i * math.pi / 4.0
        octo.append((r_out * math.cos(a), 6.55 + r_out * math.sin(a)))
    O.prism(m, "placa", octo, "z", -0.10, 0.10)

    # aro/friso por tras (dá espessura visivel de longe)
    friso = [(x * 0.86, 6.55 + (y - 6.55) * 0.86) for (x, y) in octo]
    O.prism(m, "placa", friso, "z", 0.10, 0.22)

    # abracadeira do poste
    O.box(m, "detalhes", (0, 6.55, 0.16), (0.46, 0.40, 0.14))

    return m, {
        "arquivo": "prop_placa_pare.obj",
        "nome": "Placa de transito PARE",
        "uso": "Cruzamento e rotatoria. Serve de gatilho para o sistema de transito.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 3. banco de praca
# ---------------------------------------------------------------------------


def build_banco():
    m = O.Mesh("prop_banco_praca")
    L = 6.20          # comprimento (X)
    SEAT_Y = 1.52

    # 4 ripas do assento
    for i, dz in enumerate((-0.52, -0.17, 0.18, 0.53)):
        O.box(m, "ripas", (0, SEAT_Y, dz), (L, 0.14, 0.30))

    # 3 ripas do encosto, levemente inclinadas (feitas em blocos)
    for i, dy in enumerate((1.98, 2.42, 2.86)):
        zin = 0.92 + i * 0.11
        O.box(m, "ripas", (0, dy, zin), (L, 0.16, 0.28))

    # quadro de ferro: 2 pes + 2 bracos + travessa
    for s in (-1, 1):
        x = s * (L / 2.0 - 0.35)
        O.box(m, "ferro", (x, 0.72, -0.62), (0.16, 1.44, 0.16))   # pe dianteiro
        O.box(m, "ferro", (x, 0.62, 1.05), (0.16, 1.24, 0.16))    # pe traseiro
        O.box(m, "ferro", (x, SEAT_Y - 0.10, 0.18), (0.14, 0.14, 1.60))  # longarina
        O.box(m, "ferro", (x, 2.30, 1.10), (0.14, 1.70, 0.14))    # montante do encosto
        O.box(m, "ferro", (x, 3.06, 0.96), (0.14, 0.14, 0.44))    # topo do encosto
        # braco de descanso
        O.box(m, "ferro", (x, 1.95, -0.30), (0.14, 0.12, 1.30))

    # travessa inferior entre os pes
    O.box(m, "ferro", (0, 0.30, 0.20), (L - 0.90, 0.12, 0.14))

    return m, {
        "arquivo": "prop_banco_praca.obj",
        "nome": "Banco de praca",
        "uso": "Praca e calcada. Ponto de descanso/sala de espera e spawn social.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 4. lixeira
# ---------------------------------------------------------------------------


def build_lixeira():
    m = O.Mesh("prop_lixeira")
    H = 2.80

    # corpo cilindrico vazado (parede externa + aro do fundo)
    O.cylinder(m, "corpo", (0, 0.18, 0), (0, H, 0), 0.82, r2=0.86, segs=14)
    O.cylinder(m, "corpo", (0, 0.04, 0), (0, 0.20, 0), 0.90, segs=14)

    # tampa com aba e abertura
    O.cylinder(m, "tampa", (0, H, 0), (0, H + 0.22, 0), 0.92, segs=14)
    O.box(m, "tampa", (0, H + 0.30, 0), (0.90, 0.18, 1.30))

    # anel de fixacao no meio
    O.cylinder(m, "detalhes", (0, 1.45, 0), (0, 1.58, 0), 0.88, segs=14)

    # placa "LIXO" na frente
    O.box(m, "detalhes", (0, 1.95, -0.86), (0.70, 0.44, 0.06))

    return m, {
        "arquivo": "prop_lixeira.obj",
        "nome": "Lixeira publica",
        "uso": "Props de rua. Pode virar gatilho de sistema de limpeza (emprego).",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 5. hidrante
# ---------------------------------------------------------------------------


def build_hidrante():
    m = O.Mesh("prop_hidrante")

    # flange + corpo
    O.cylinder(m, "base", (0, 0, 0), (0, 0.22, 0), 0.50, segs=12)
    O.cylinder(m, "corpo", (0, 0.22, 0), (0, 1.55, 0), 0.34, segs=12)

    # cupula
    O.cylinder(m, "corpo", (0, 1.55, 0), (0, 1.85, 0), 0.36, r2=0.24, segs=12)
    O.cylinder(m, "corpo", (0, 1.85, 0), (0, 1.98, 0), 0.20, segs=12)
    O.box(m, "corpo", (0, 2.06, 0), (0.20, 0.18, 0.20))       # castelo de manobra

    # duas saidas laterais (eixo X) com tampao
    for s in (-1, 1):
        O.cylinder(m, "saidas", (s * 0.30, 1.10, 0), (s * 0.66, 1.10, 0), 0.20, segs=10)
        O.cylinder(m, "saidas", (s * 0.66, 1.10, 0), (s * 0.74, 1.10, 0), 0.24, segs=10)

    # saida frontal para mangueira
    O.cylinder(m, "saidas", (0, 1.10, -0.30), (0, 1.10, -0.62), 0.24, segs=10)
    O.cylinder(m, "saidas", (0, 1.10, -0.62), (0, 1.10, -0.70), 0.28, segs=10)

    # anel de identificacao
    O.cylinder(m, "detalhes", (0, 0.30, 0), (0, 0.42, 0), 0.40, segs=12)

    return m, {
        "arquivo": "prop_hidrante.obj",
        "nome": "Hidrante",
        "uso": "Calcada. Enfeite + possivel ponto de recarga do caminhao de bombeiro.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 6. caixa de correio (Correios)
# ---------------------------------------------------------------------------


def build_caixa_correio():
    m = O.Mesh("prop_caixa_correio")
    BASE_Y = 1.05

    # pe e sapata
    O.box(m, "base", (0, 0.08, 0), (0.80, 0.16, 0.80))
    O.box(m, "base", (0, 0.54, 0), (0.34, 0.92, 0.34))

    # corpo da caixa
    O.box(m, "corpo", (0, BASE_Y + 0.85, 0), (1.35, 1.70, 1.05))
    # topo levemente arredondado (bloco de canto vivo, estilo brasileiro)
    O.box(m, "corpo", (0, BASE_Y + 1.76, 0), (1.20, 0.20, 0.90))

    # fenda de postagem + soleira
    O.box(m, "detalhes", (0, BASE_Y + 1.32, -0.56), (0.90, 0.16, 0.10))
    O.box(m, "detalhes", (0, BASE_Y + 1.20, -0.58), (1.00, 0.06, 0.14))

    # porta de coleta com fechadura
    O.box(m, "detalhes", (0, BASE_Y + 0.55, -0.56), (1.05, 1.00, 0.08))
    O.box(m, "detalhes", (0.36, BASE_Y + 0.55, -0.62), (0.16, 0.16, 0.10))

    # placa amarela de identificacao
    O.box(m, "placa", (0, BASE_Y + 1.52, -0.56), (0.80, 0.30, 0.06))

    # pés de apoio
    for s in (-1, 1):
        O.box(m, "base", (s * 0.50, 0.12, 0.40), (0.20, 0.24, 0.20))

    return m, {
        "arquivo": "prop_caixa_correio.obj",
        "nome": "Caixa de correio",
        "uso": "Ponto de missao de entrega (emprego de carteiro).",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 7. cone de sinalizacao
# ---------------------------------------------------------------------------


def build_cone():
    m = O.Mesh("prop_cone")

    # base quadrada
    O.box(m, "base", (0, 0.09, 0), (1.90, 0.18, 1.90))
    O.box(m, "base", (0, 0.20, 0), (1.50, 0.10, 1.50))

    # corpo conico
    O.cylinder(m, "corpo", (0, 0.22, 0), (0, 2.42, 0), 0.72, r2=0.11, segs=14)

    # faixa refletiva branca (dois aneis ligeiramente maiores)
    O.cylinder(m, "faixa", (0, 1.06, 0), (0, 1.42, 0), 0.485, r2=0.375, segs=14)

    return m, {
        "arquivo": "prop_cone.obj",
        "nome": "Cone de sinalizacao",
        "uso": "Obras, blitz e bloqueio de rua. Item barato de spawn.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------
# 8. cerca / grade modular
# ---------------------------------------------------------------------------


def build_cerca():
    m = O.Mesh("prop_cerca")
    L = 8.0          # comprimento do modulo
    H = 3.60

    # postes (nas duas pontas + um no meio)
    for x in (-L / 2.0 + 0.14, 0.0, L / 2.0 - 0.14):
        O.box(m, "poste", (x, H / 2.0, 0), (0.28, H, 0.28))
        O.box(m, "poste", (x, H + 0.08, 0), (0.36, 0.16, 0.36))

    # travessas horizontais
    for y in (0.55, H - 0.35):
        O.box(m, "travessa", (0, y, 0), (L, 0.16, 0.12))

    # barras verticais
    n = 11
    for i in range(n):
        x = -L / 2.0 + 0.55 + i * (L - 1.10) / (n - 1)
        O.box(m, "barra", (x, H / 2.0, 0), (0.10, H - 0.35, 0.10))

    # pontas em seta no topo das barras (visual de grade de escola)
    for i in range(n):
        x = -L / 2.0 + 0.55 + i * (L - 1.10) / (n - 1)
        O.box(m, "barra", (x, H + 0.10, 0), (0.16, 0.14, 0.16))

    return m, {
        "arquivo": "prop_cerca.obj",
        "nome": "Cerca/grade modular",
        "uso": "Muro de escola, terreno vazio e quadra. Encaixa lado a lado a cada 8 studs.",
        "colisor": "Box",
    }


# ---------------------------------------------------------------------------


def main():
    O.start("gen_city_props.py — props urbanos")
    total = 0
    for b in (build_poste, build_placa, build_banco, build_lixeira,
              build_hidrante, build_caixa_correio, build_cone, build_cerca):
        mesh, meta = b()
        mesh.center_on_base()
        st = mesh.write(O.out_path(meta["arquivo"]), meta["nome"] + " — " + meta["uso"])
        total += st["tris"]
        print("     dims (X, Y, Z) = %s studs" % (mesh.size(),))
    print("  total de triangulos nos props: %d" % total)


if __name__ == "__main__":
    main()
