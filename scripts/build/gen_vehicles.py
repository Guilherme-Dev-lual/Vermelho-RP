"""gen_vehicles.py — gera os veiculos do Vermelho RP em .obj

Saida (em assets/meshes/):
  veiculo_carro_popular.obj   hatchback popular, 14 studs de comprimento
  veiculo_moto.obj            moto de rua, 6.5 studs
  veiculo_van.obj             van de carga / kombi-like, 17.6 studs

Convencao: 1 unidade = 1 stud, Y para cima, FRENTE apontando para -Z.
Cada veiculo e dividido em grupos para o Studio conseguir separar as partes:
carroceria, cabine, vidros, 4 rodas, farois, lanternas, retrovisores, placa.
O grupo das rodas existe para dar para animar/destacar as rodas depois —
no jogo elas vao ser Parts cilindricas (HingeConstraint), nao mesh.

Uso:  python3 scripts/build/gen_vehicles.py
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import objlib as O  # noqa: E402


# ---------------------------------------------------------------------------
# auxiliares
# ---------------------------------------------------------------------------


def wheel(m, group, center, radius=1.15, width=0.95, hub=0.52):
    """Roda: pneu (cilindro no eixo X) + calota (cilindro menor, mais larga)."""
    cx, cy, cz = center
    O.cylinder(m, group,
               (cx - width / 2.0, cy, cz),
               (cx + width / 2.0, cy, cz),
               radius, segs=16)
    O.cylinder(m, group,
               (cx - width / 2.0 - 0.02, cy, cz),
               (cx + width / 2.0 + 0.02, cy, cz),
               hub, segs=12)


def slab(m, group, zy_a, zy_b, thick, x0, x1):
    """Chapa fina inclinada no plano (z, y), extrudada de x0 ate x1.

    Serve para para-brisa, vidro traseiro e qualquer painel inclinado.
    """
    z1, y1 = zy_a
    z2, y2 = zy_b
    dz, dy = z2 - z1, y2 - y1
    ln = (dz * dz + dy * dy) ** 0.5 or 1.0
    nz, ny = -dy / ln, dz / ln           # normal no plano (z, y)
    h = thick / 2.0
    quad = [
        (z1 - nz * h, y1 - ny * h),
        (z1 + nz * h, y1 + ny * h),
        (z2 + nz * h, y2 + ny * h),
        (z2 - nz * h, y2 - ny * h),
    ]
    O.prism(m, group, quad, "x", x0, x1)


def side_profile(m, group, profile, half_x):
    """Extruda um perfil lateral (z, y) de -half_x ate +half_x."""
    O.prism(m, group, profile, "x", -half_x, half_x)


# ---------------------------------------------------------------------------
# 1. carro popular (hatchback)
# ---------------------------------------------------------------------------


def build_carro():
    m = O.Mesh("veiculo_carro_popular")
    HALF_W = 2.60          # meia-largura da carroceria (5.2) — rodas chegam a 6.2
    WHEEL_R = 1.12
    WHEEL_W = 0.98
    FRONT_AXLE = -4.40
    REAR_AXLE = 4.20

    # --- carroceria: um unico perfil lateral, do parachoque dianteiro ao traseiro
    corpo = [
        (-6.70, 1.08),   # canto inferior do parachoque dianteiro
        (-6.98, 1.62),   # topo do parachoque
        (-6.62, 2.28),   # quina do capo
        (-5.10, 2.48),   # capo
        (-3.40, 2.66),   # base do para-brisa (linha de cintura)
        (4.60, 2.70),    # linha de cintura traseira
        (6.56, 2.52),    # topo da tampa do porta-malas
        (6.96, 1.98),    # canto traseiro
        (6.90, 1.14),    # parachoque traseiro inferior
        (5.80, 1.02),    # assoalho
    ]
    side_profile(m, "carroceria", corpo, HALF_W)

    # saia lateral (plastico escuro) — da volume ao perfil
    for s in (-1, 1):
        O.box(m, "carroceria", (s * (HALF_W - 0.01), 1.24, 0.50), (0.12, 0.40, 9.80))

    # --- cabine: perfil mais estreito, apoiado na linha de cintura
    cab = [
        (-3.44, 2.62),
        (-1.20, 4.14),   # topo do para-brisa
        (2.74, 4.22),    # teto
        (4.82, 3.06),    # topo do vidro traseiro
        (4.82, 2.62),
    ]
    side_profile(m, "cabine", cab, 2.24)

    # --- vidros
    slab(m, "vidros", (-3.50, 2.60), (-1.14, 4.18), 0.10, -2.10, 2.10)      # para-brisa
    slab(m, "vidros", (4.88, 3.00), (2.70, 4.24), 0.10, -1.98, 1.98)        # vidro traseiro
    lado = [(-1.58, 2.82), (3.94, 2.82), (3.60, 3.92), (-0.86, 3.94)]       # vidro lateral
    for s in (-1, 1):
        x0, x1 = sorted((s * 2.215, s * 2.275))
        O.prism(m, "vidros", lado, "x", x0, x1)

    # --- rodas
    for nome, z in (("dianteira_esq", FRONT_AXLE), ("traseira_esq", REAR_AXLE)):
        wheel(m, "roda_" + nome, (-2.42, WHEEL_R, z), WHEEL_R, WHEEL_W)
    for nome, z in (("dianteira_dir", FRONT_AXLE), ("traseira_dir", REAR_AXLE)):
        wheel(m, "roda_" + nome, (2.42, WHEEL_R, z), WHEEL_R, WHEEL_W)

    # --- caixas de roda (ombreira sobre cada pneu)
    for s in (-1, 1):
        for z in (FRONT_AXLE, REAR_AXLE):
            O.box(m, "carroceria",
                  (s * (HALF_W + 0.03), WHEEL_R + 0.66, z), (0.14, 0.34, 3.20))

    # --- farois (dianteiro) e lanternas (traseiro)
    for s in (-1, 1):
        O.box(m, "farol", (s * 1.66, 2.02, -7.00), (1.28, 0.44, 0.24))
        O.box(m, "farol", (s * 1.66, 2.02, -7.06), (1.12, 0.30, 0.10))   # lente
        O.box(m, "lanterna", (s * 2.18, 2.02, 7.00), (0.80, 0.92, 0.22))
        O.box(m, "lanterna", (s * 2.18, 2.02, 7.06), (0.64, 0.76, 0.10))

    # --- grade, parachoque, placa
    O.box(m, "detalhes", (0.0, 1.48, -7.02), (2.30, 0.44, 0.20))    # grade
    O.box(m, "detalhes", (0.0, 1.22, -6.98), (4.70, 0.34, 0.26))    # parachoque dianteiro
    O.box(m, "detalhes", (0.0, 1.26, 6.96), (4.60, 0.34, 0.26))     # parachoque traseiro
    O.box(m, "placa", (0.0, 1.52, -7.10), (1.30, 0.40, 0.08))
    O.box(m, "placa", (0.0, 1.56, 7.08), (1.30, 0.40, 0.08))

    # --- retrovisores
    for s in (-1, 1):
        O.box(m, "detalhes", (s * 2.80, 2.94, -2.86), (0.42, 0.26, 0.50))

    return m, {
        "arquivo": "veiculo_carro_popular.obj",
        "nome": "Carro popular (hatchback)",
        "uso": "Carro civil de rua. Base para taxi, viatura e carro de entrega (repintura).",
        "nota": "Rodas em grupos proprios: no jogo trocar por Parts cilindricas com HingeConstraint.",
    }


# ---------------------------------------------------------------------------
# 2. moto
# ---------------------------------------------------------------------------


def build_moto():
    m = O.Mesh("veiculo_moto")
    R = 1.05
    W = 0.46

    # --- rodas
    wheel(m, "roda_dianteira", (0.0, R, -2.45), R, W, hub=0.40)
    wheel(m, "roda_traseira", (0.0, R, 2.35), R, W, hub=0.40)

    # --- quadro: viga central que liga as duas rodas
    O.box(m, "quadro", (0.0, 1.52, 0.10), (0.42, 0.44, 3.30))
    O.box(m, "quadro", (0.0, 1.16, -0.35), (0.30, 0.60, 1.60))   # berco do motor
    O.box(m, "quadro", (0.0, 1.28, 1.95), (0.34, 0.52, 1.30))    # balanca traseira

    # --- tanque: perfil lateral arredondado no topo
    tanque = [(-1.28, 1.72), (0.18, 1.72), (0.36, 2.28), (-1.02, 2.34)]
    O.prism(m, "tanque", tanque, "x", -0.56, 0.56)

    # --- banco
    banco = [(0.30, 2.42), (1.72, 2.38), (1.80, 2.14), (0.30, 2.16)]
    O.prism(m, "banco", banco, "x", -0.46, 0.46)
    O.box(m, "banco", (0.0, 2.72, 1.86), (0.86, 0.62, 0.30))     # encosto baixo

    # --- motor (bloco a mostra, estilo CG/Titan)
    O.box(m, "motor", (0.0, 1.30, -0.42), (0.62, 0.72, 0.90))
    O.box(m, "motor", (0.0, 1.02, -0.10), (0.48, 0.34, 0.60))

    # --- garfo dianteiro (dois tubos inclinados)
    for s in (-1, 1):
        O.cylinder(m, "quadro",
                   (s * 0.26, 2.92, -2.02), (s * 0.26, R, -2.45), 0.11, segs=10)
    # mesa / guidon
    O.box(m, "quadro", (0.0, 3.02, -2.00), (0.52, 0.26, 0.34))
    O.cylinder(m, "quadro", (-0.92, 3.10, -1.94), (0.92, 3.10, -1.94), 0.10, segs=10)
    for s in (-1, 1):   # manetes
        O.cylinder(m, "quadro", (s * 0.86, 3.10, -1.94), (s * 1.02, 3.10, -1.90), 0.07, segs=8)

    # --- farol dianteiro
    O.cylinder(m, "farol", (0.0, 2.86, -2.12), (0.0, 2.86, -2.36), 0.30, segs=14)
    O.cylinder(m, "farol", (0.0, 2.86, -2.34), (0.0, 2.86, -2.42), 0.24, segs=14)

    # --- lanterna traseira
    O.box(m, "lanterna", (0.0, 2.42, 2.30), (0.46, 0.26, 0.14))

    # --- para-lamas (chapas curvas sobre as rodas, feitas de 3 blocos)
    for (zc, yy, g) in ((-2.45, 1.98, "para-lama"), (2.35, 1.98, "para-lama")):
        O.box(m, g, (0.0, yy, zc - 0.34), (0.40, 0.16, 0.90))
        O.box(m, g, (0.0, yy - 0.06, zc + 0.30), (0.40, 0.16, 0.86))

    # --- escapamento
    O.cylinder(m, "motor", (0.30, 0.86, 0.30), (0.62, 1.02, 2.10), 0.09, segs=8)
    O.cylinder(m, "motor", (0.62, 1.02, 2.10), (0.70, 1.04, 2.66), 0.14, segs=10)

    # --- pedaleiras e descanso lateral
    for s in (-1, 1):
        O.box(m, "detalhes", (s * 0.62, 1.05, 0.25), (0.40, 0.10, 0.34))

    return m, {
        "arquivo": "veiculo_moto.obj",
        "nome": "Moto de rua",
        "uso": "Veiculo barato e rapido; motoboy/entrega e fuga da policia.",
        "nota": "So 2 rodas: usar Part cilindrica; a mesh serve de corpo visual.",
    }


# ---------------------------------------------------------------------------
# 3. van
# ---------------------------------------------------------------------------


def build_van():
    m = O.Mesh("veiculo_van")
    HALF_W = 3.30
    R = 1.30
    W = 1.02
    FRONT = -5.55
    REAR = 5.55

    corpo = [
        (-8.55, 1.22),
        (-8.82, 2.05),
        (-8.55, 2.95),
        (-7.30, 3.42),    # capo curto
        (-6.05, 4.02),    # base do para-brisa
        (-5.70, 7.02),    # topo do para-brisa
        (8.00, 7.22),     # teto
        (8.72, 6.86),
        (8.78, 1.85),
        (8.50, 1.18),
    ]
    side_profile(m, "carroceria", corpo, HALF_W)

    # saia lateral
    for s in (-1, 1):
        O.box(m, "carroceria", (s * (HALF_W - 0.01), 1.50, 0.0), (0.12, 0.44, 14.2))

    # --- vidros: para-brisa, vidros laterais dianteiros e traseiros
    slab(m, "vidros", (-6.14, 3.96), (-5.70, 7.04), 0.12, -2.80, 2.80)
    lat_diant = [(0.30, 4.30), (2.70, 4.30), (2.70, 6.30), (0.40, 6.30)]
    lat_tras = [(3.10, 4.30), (7.30, 4.30), (7.30, 6.30), (3.10, 6.30)]
    for s in (-1, 1):
        for p in (lat_diant, lat_tras):
            x0, x1 = sorted((s * 3.24, s * 3.38))
            O.prism(m, "vidros", p, "x", x0, x1)

    # --- rodas
    for nome, z, s in (("dianteira_esq", FRONT, -1), ("traseira_esq", REAR, -1),
                       ("dianteira_dir", FRONT, 1), ("traseira_dir", REAR, 1)):
        wheel(m, "roda_" + nome, (s * 2.95, R, z), R, W, hub=0.56)

    # --- caixas de roda
    for s in (-1, 1):
        for z in (FRONT, REAR):
            O.box(m, "carroceria", (s * (HALF_W + 0.03), R + 0.74, z), (0.14, 0.36, 3.20))

    # --- farois, lanternas, grade, parachoque
    for s in (-1, 1):
        O.box(m, "farol", (s * 2.06, 2.62, -8.84), (1.32, 0.62, 0.24))
        O.box(m, "farol", (s * 2.06, 2.62, -8.90), (1.16, 0.46, 0.10))
        O.box(m, "lanterna", (s * 2.72, 2.86, 8.80), (0.74, 1.34, 0.22))
        O.box(m, "lanterna", (s * 2.72, 2.86, 8.86), (0.60, 1.18, 0.10))

    O.box(m, "detalhes", (0.0, 1.86, -8.84), (3.00, 0.54, 0.20))     # grade
    O.box(m, "detalhes", (0.0, 1.48, -8.82), (6.30, 0.38, 0.26))     # parachoque
    O.box(m, "detalhes", (0.0, 1.60, 8.78), (6.30, 0.42, 0.26))
    O.box(m, "placa", (0.0, 1.96, -8.94), (1.40, 0.44, 0.08))
    O.box(m, "placa", (0.0, 2.02, 8.90), (1.40, 0.44, 0.08))

    # --- porta corredica: vinco vertical + puxador
    for s in (-1, 1):
        O.box(m, "detalhes", (s * (HALF_W + 0.01), 3.60, 3.10), (0.08, 5.10, 0.10))
        O.box(m, "detalhes", (s * (HALF_W + 0.05), 3.40, 2.40), (0.14, 0.16, 0.92))

    # --- retrovisores grandes de van
    for s in (-1, 1):
        O.box(m, "detalhes", (s * 3.58, 4.86, -6.20), (0.30, 0.24, 0.36))   # haste
        O.box(m, "detalhes", (s * 3.86, 4.80, -6.14), (0.34, 1.10, 0.62))   # espelho

    # --- bagageiro no teto
    O.box(m, "detalhes", (0.0, 7.36, 0.60), (4.90, 0.16, 8.60))
    for z in (-3.4, 0.6, 4.6):
        for s in (-1, 1):
            O.box(m, "detalhes", (s * 2.15, 7.30, z), (0.24, 0.30, 0.24))

    return m, {
        "arquivo": "veiculo_van.obj",
        "nome": "Van de carga",
        "uso": "Trabalho de entrega, transporte de caixa; versao branca de fabrica.",
        "nota": "Volume grande: bom candidato a MeshPart unica sem rodas viradas.",
    }


# ---------------------------------------------------------------------------
# execucao
# ---------------------------------------------------------------------------


def main():
    O.start("gen_vehicles.py — veiculos")
    total = 0
    for builder in (build_carro, build_moto, build_van):
        mesh, meta = builder()
        mesh.center_on_base()
        st = mesh.write(O.out_path(meta["arquivo"]), meta["nome"] + " — " + meta["uso"])
        total += st["tris"]
        print("     dims (X, Y, Z) = %s studs" % (mesh.size(),))
    print("  total de triangulos nos veiculos: %d" % total)


if __name__ == "__main__":
    main()
