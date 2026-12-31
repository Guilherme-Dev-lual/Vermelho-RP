"""render_obj.py — renderizador de previa simples para .obj.

Nao e um render bonito: serve para eu (e para você) conferir forma, proporcao
e se as faces estao viradas para fora. Desenha com z-buffer, cor por grupo e
luz difusa.

Uso:
  python3 scripts/build/render_obj.py entrada.obj saida.png [largura] [altura] [az] [el]
"""
import sys
import math
import colorsys
import numpy as np
from PIL import Image

# cores por prefixo do nome do grupo (o grupo vem do .obj)
PAL = [
    ("vidro", (0.26, 0.36, 0.44)),
    ("farol", (0.99, 0.95, 0.70)),
    ("lanterna", (0.88, 0.15, 0.10)),
    ("placa", (0.87, 0.87, 0.85)),
    ("detalhe", (0.20, 0.20, 0.22)),
    ("pneu", (0.10, 0.10, 0.11)),
    ("calota", (0.62, 0.63, 0.66)),
    ("roda", (0.13, 0.13, 0.14)),
    ("janela", (0.26, 0.36, 0.44)),
    ("telhado", (0.34, 0.20, 0.17)),
    ("telha", (0.42, 0.22, 0.18)),
    ("porta", (0.52, 0.36, 0.24)),
    ("vetrine", (0.30, 0.42, 0.50)),
    ("fachada", (0.78, 0.74, 0.68)),
    ("parede", (0.82, 0.79, 0.72)),
    ("piso", (0.45, 0.45, 0.46)),
    ("base", (0.55, 0.55, 0.55)),
    ("metal", (0.66, 0.67, 0.70)),
    ("concreto", (0.58, 0.58, 0.56)),
    ("borracha", (0.12, 0.12, 0.13)),
    ("plastico", (0.24, 0.24, 0.26)),
    ("madeira", (0.50, 0.35, 0.21)),
    ("amarelo", (0.94, 0.76, 0.16)),
    ("branco", (0.90, 0.90, 0.88)),
    ("vermelho", (0.74, 0.13, 0.15)),
    ("verde", (0.18, 0.46, 0.26)),
    ("azul", (0.16, 0.32, 0.62)),
    ("carroceria", (0.74, 0.13, 0.15)),
    ("cabine", (0.66, 0.11, 0.13)),
    ("teto", (0.66, 0.11, 0.13)),
    ("quadro", (0.24, 0.25, 0.27)),
    ("motor", (0.58, 0.59, 0.61)),
    ("tanque", (0.74, 0.13, 0.15)),
    ("banco", (0.14, 0.14, 0.16)),
    ("pele", (0.62, 0.45, 0.34)),
    ("camisa", (0.70, 0.16, 0.18)),
    ("calca", (0.18, 0.22, 0.36)),
    ("sapato", (0.14, 0.12, 0.12)),
    ("cabelo", (0.16, 0.12, 0.10)),
    ("face", (0.16, 0.12, 0.10)),
]


def color_of(group):
    g = group.lower()
    for k, v in PAL:
        if k in g:
            return v
    h = (hash(group) % 97) / 97.0
    return colorsys.hsv_to_rgb(h, 0.35, 0.82)


def load(path):
    verts, tris, groups = [], [], []
    cur = "geral"
    for line in open(path, encoding="utf-8"):
        p = line.split()
        if not p or p[0] == "#":
            continue
        if p[0] == "v":
            verts.append([float(p[1]), float(p[2]), float(p[3])])
        elif p[0] == "g":
            cur = p[1] if len(p) > 1 else cur
        elif p[0] == "f":
            idx = [int(x.split("/")[0]) - 1 for x in p[1:]]
            for k in range(1, len(idx) - 1):
                tris.append((idx[0], idx[k], idx[k + 1]))
                groups.append(cur)
    return np.array(verts, dtype=float), np.array(tris, dtype=int), groups


def project(V, az, el):
    """Devolve (x, y, z) em espaco de camera. z > 0 = na frente do olho."""
    lo, hi = V.min(0), V.max(0)
    c = (lo + hi) / 2.0
    size = float(np.max(hi - lo)) or 1.0
    Vc = V - c
    a, e = math.radians(az), math.radians(el)
    d = np.array([math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)])
    fwd = -d
    right = np.cross(fwd, [0, 1, 0])
    right /= np.linalg.norm(right)
    up = np.cross(right, fwd)
    P = Vc @ np.stack([right, up, fwd], axis=1)
    P[:, 2] += size * 3.0        # distancia do olho (garante z > 0)
    return P


def render(path, out, W=900, H=620, az=38.0, el=18.0, bg=0.06):
    V, F, G = load(path)
    P = project(V, az, el)
    f = 2.4
    sx = P[:, 0] * f / P[:, 2]
    sy = P[:, 1] * f / P[:, 2]

    # ajuste 2D exato do bbox projetado no quadro (margem de 7%)
    mx, my = sx.max() - sx.min(), sy.max() - sy.min()
    s = min(W * 0.93 / mx, H * 0.93 / my)
    ox, oy = (sx.max() + sx.min()) / 2, (sy.max() + sy.min()) / 2
    px = (sx - ox) * s + W / 2.0
    py = -(sy - oy) * s + H / 2.0
    depth = P[:, 2]

    img = np.full((H, W, 3), bg, dtype=float)
    zbf = np.full((H, W), 1e18)
    light = np.array([-0.42, 0.72, -0.55])
    light /= np.linalg.norm(light)

    for (i0, i1, i2), g in zip(F, G):
        if min(depth[i0], depth[i1], depth[i2]) <= 0:
            continue
        x = np.array([px[i0], px[i1], px[i2]])
        y = np.array([py[i0], py[i1], py[i2]])
        x0, x1 = int(max(0, math.floor(x.min()))), int(min(W - 1, math.ceil(x.max())))
        y0, y1 = int(max(0, math.floor(y.min()))), int(min(H - 1, math.ceil(y.max())))
        if x1 < x0 or y1 < y0:
            continue
        d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        if abs(d) < 1e-12:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        w0 = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / d
        w1 = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / d
        w2 = 1.0 - w0 - w1
        ins = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
        if not ins.any():
            continue
        zz = w0 * depth[i0] + w1 * depth[i1] + w2 * depth[i2]
        sub = zbf[y0:y1 + 1, x0:x1 + 1]
        m = ins & (zz < sub)
        if not m.any():
            continue
        sub[m] = zz[m]
        n = np.cross(V[i1] - V[i0], V[i2] - V[i0])
        ln = np.linalg.norm(n)
        dif = 0.28 if ln < 1e-12 else 0.28 + 0.72 * max(0.0, float(n / ln @ light))
        img[y0:y1 + 1, x0:x1 + 1][m] = np.array(color_of(g)) * dif

    img = np.clip(img, 0, 1) ** (1 / 1.5)
    Image.fromarray((img * 255).astype(np.uint8)).save(out)
    print("ok %s  (%d tris)" % (out, len(F)))


if __name__ == "__main__":
    a = sys.argv[1:]
    render(a[0], a[1],
           int(a[2]) if len(a) > 2 else 900,
           int(a[3]) if len(a) > 3 else 620,
           float(a[4]) if len(a) > 4 else 38.0,
           float(a[5]) if len(a) > 5 else 18.0)
