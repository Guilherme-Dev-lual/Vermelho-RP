"""objlib — biblioteca minima para escrever arquivos .obj (Wavefront) em Python puro.

Convencoes do projeto Vermelho RP:
  * 1 unidade do .obj = 1 stud do Roblox;
  * Y para cima, frente do objeto apontando para -Z, X para a direita;
  * a origem fica no centro da base da peca (y = 0 e o chao), entao basta
    posicionar a peca em Y = altura do chao no Studio.

Nao usamos nenhuma dependencia externa: os vertices sao escritos como texto.
Cada solido adicionado passa por uma checagem de volume assinado
(teorema da divergencia); se as faces ficarem viradas para dentro, a
biblioteca inverte a ordem delas automaticamente. Assim toda malha sai com
as normais para fora sem eu precisar acertar o winding na mao.

Sem normais e sem UVs de proposito: o Roblox (3D Importer) e o Blender
recalculam as normais na importacao, e UV automatica serve para as cores
chapadas que este projeto usa.
"""

import math
import os

# ---------------------------------------------------------------------------
# malha
# ---------------------------------------------------------------------------


class Mesh:
    """Acumula vertices e faces separados por grupos (linhas 'g' do .obj)."""

    def __init__(self, name="mesh"):
        self.name = name
        self.verts = []          # [(x, y, z), ...]
        self.groups = []         # [[nome, [face, face, ...]], ...]
        self._cur = None

    # -- grupos ------------------------------------------------------------
    def group(self, name):
        for g in self.groups:
            if g[0] == name:
                self._cur = g
                return g
        g = [name, []]
        self.groups.append(g)
        self._cur = g
        return g

    # -- primitivas de armazenamento --------------------------------------
    def v(self, x, y, z, group=None):
        """Adiciona um vertice e devolve o indice 1-based do .obj."""
        self.verts.append((float(x), float(y), float(z)))
        return len(self.verts)

    def _grp(self, group):
        """Aceita o nome do grupo (str) ou a propria lista do grupo."""
        if group is None:
            if self._cur is None:
                raise ValueError("nenhum grupo ativo")
            return self._cur
        if isinstance(group, str):
            return self.group(group)
        return group

    def face(self, idx, group=None):
        g = self._grp(group)
        g[1].append([int(i) for i in idx])

    def solid(self, verts, faces, group=None):
        """Adiciona um solido fechado de uma vez, corrigindo a orientacao.

        verts: lista de (x, y, z); faces: lista de listas de indices 0-based
        locais a esta lista.
        """
        g = self._grp(group)
        if g is None:
            raise ValueError("Mesh.solid() chamado sem grupo ativo")

        vol = _signed_volume(verts, faces)
        if vol < 0:
            faces = [list(reversed(f)) for f in faces]

        base = len(self.verts)
        for (x, y, z) in verts:
            self.verts.append((float(x), float(y), float(z)))
        for f in faces:
            g[1].append([base + i + 1 for i in f])
        return base

    # -- estatisticas ------------------------------------------------------
    def stats(self):
        tris = 0
        quads = 0
        for _name, faces in self.groups:
            for f in faces:
                n = len(f)
                if n == 3:
                    tris += 1
                elif n == 4:
                    quads += 1
                    tris += 2
                else:
                    tris += n - 2
        return {
            "verts": len(self.verts),
            "faces": sum(len(f) for _n, f in self.groups),
            "tris": tris,
            "quads": quads,
            "groups": len(self.groups),
        }

    def bbox(self):
        if not self.verts:
            return (0, 0, 0), (0, 0, 0)
        xs = [v[0] for v in self.verts]
        ys = [v[1] for v in self.verts]
        zs = [v[2] for v in self.verts]
        return (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))

    def size(self):
        lo, hi = self.bbox()
        return (round(hi[0] - lo[0], 3),
                round(hi[1] - lo[1], 3),
                round(hi[2] - lo[2], 3))

    def translate(self, dx, dy, dz):
        self.verts = [(x + dx, y + dy, z + dz) for (x, y, z) in self.verts]
        return self

    def center_on_base(self):
        """Centraliza em X e Z e poe a base em y = 0."""
        lo, hi = self.bbox()
        return self.translate(-(lo[0] + hi[0]) / 2.0, -lo[1], -(lo[2] + hi[2]) / 2.0)

    # -- saida -------------------------------------------------------------
    def write(self, path, comment=""):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        st = self.stats()
        lines = []
        lines.append("# %s" % self.name)
        lines.append("# Vermelho RP - gerado por scripts/build (Python puro)")
        lines.append("# 1 unidade = 1 stud | Y para cima | frente = -Z | base em y=0")
        if comment:
            for ln in comment.splitlines():
                lines.append("# %s" % ln)
        lines.append("# vertices: %d | faces: %d | triangulos: %d | grupos: %d"
                     % (st["verts"], st["faces"], st["tris"], st["groups"]))
        lines.append("")
        for (x, y, z) in self.verts:
            lines.append("v %s %s %s" % (_n(x), _n(y), _n(z)))
        lines.append("")
        for name, faces in self.groups:
            if not faces:
                continue
            lines.append("g %s" % name)
            for f in faces:
                lines.append("f " + " ".join(str(i) for i in f))
            lines.append("")
        with open(path, "w", encoding="utf-8") as fh:
            fh.write("\n".join(lines))
        print("  %-42s %5d v  %5d f  %5d tri  (%d grupos)"
              % (os.path.basename(path), st["verts"], st["faces"], st["tris"], st["groups"]))
        return st


def _n(x):
    """Formata um numero e evita o '-0.0000'."""
    s = "%.4f" % x
    if s == "-0.0000":
        s = "0.0000"
    return s


def _signed_volume(verts, faces):
    """Volume assinado do solido (positivo quando as faces apontam para fora)."""
    total = 0.0
    for f in faces:
        for k in range(1, len(f) - 1):
            a = verts[f[0]]
            b = verts[f[k]]
            c = verts[f[k + 1]]
            total += (a[0] * (b[1] * c[2] - b[2] * c[1])
                      - a[1] * (b[0] * c[2] - b[2] * c[0])
                      + a[2] * (b[0] * c[1] - b[1] * c[0]))
    return total / 6.0


# ---------------------------------------------------------------------------
# geometria 2D auxiliar
# ---------------------------------------------------------------------------


def _cross2(a, b, c):
    return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def _point_in_tri(p, a, b, c):
    d1 = _cross2(a, b, p)
    d2 = _cross2(b, c, p)
    d3 = _cross2(c, a, p)
    neg = (d1 < -1e-9) or (d2 < -1e-9) or (d3 < -1e-9)
    pos = (d1 > 1e-9) or (d2 > 1e-9) or (d3 > 1e-9)
    return not (neg and pos)


def triangulate(poly):
    """Ear clipping simples: devolve triangulos (indices da lista) de um poligono.

    Aceita poligonos convexos ou concavos, horario ou anti-horario. Se algo
    der errado, cai num leque a partir do primeiro vertice.
    """
    n = len(poly)
    if n < 3:
        return []
    area = 0.0
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        area += x1 * y2 - x2 * y1
    idx = list(range(n))
    if area < 0:
        idx.reverse()

    tris = []
    guard = 0
    while len(idx) > 3 and guard < 8 * n * n:
        guard += 1
        clipped = False
        for k in range(len(idx)):
            i0 = idx[k - 1]
            i1 = idx[k]
            i2 = idx[(k + 1) % len(idx)]
            a, b, c = poly[i0], poly[i1], poly[i2]
            if _cross2(a, b, c) <= 1e-12:
                continue
            clear = True
            for j in idx:
                if j in (i0, i1, i2):
                    continue
                if _point_in_tri(poly[j], a, b, c):
                    clear = False
                    break
            if clear:
                tris.append((i0, i1, i2))
                idx.pop(k)
                clipped = True
                break
        if not clipped:
            break
    if len(idx) == 3:
        tris.append(tuple(idx))
    else:  # fallback: leque
        tris = [(0, i, i + 1) for i in range(1, n - 1)]
    return tris


# ---------------------------------------------------------------------------
# solidos
# ---------------------------------------------------------------------------

_BOX_FACES = [
    (0, 1, 3, 2),  # -Z
    (4, 6, 7, 5),  # +Z
    (0, 4, 5, 1),  # -Y
    (2, 3, 7, 6),  # +Y
    (0, 2, 6, 4),  # -X
    (1, 5, 7, 3),  # +X
]


def box(m, group, center, size):
    """Caixa alinhada aos eixos. center = centro, size = (x, y, z)."""
    cx, cy, cz = center
    hx, hy, hz = size[0] / 2.0, size[1] / 2.0, size[2] / 2.0
    verts = []
    for dz in (-1, 1):
        for dy in (-1, 1):
            for dx in (-1, 1):
                verts.append((cx + dx * hx, cy + dy * hy, cz + dz * hz))
    m.solid(verts, _BOX_FACES, group)


def box_minmax(m, group, lo, hi):
    """Caixa por dois cantos opostos."""
    box(m, group,
        ((lo[0] + hi[0]) / 2.0, (lo[1] + hi[1]) / 2.0, (lo[2] + hi[2]) / 2.0),
        (abs(hi[0] - lo[0]), abs(hi[1] - lo[1]), abs(hi[2] - lo[2])))


def cylinder(m, group, p1, p2, r1, r2=None, segs=16, caps=True):
    """Cilindro (ou tronco de cone) entre dois pontos.

    r2 = None significa cilindro reto de raio r1.
    """
    if r2 is None:
        r2 = r1
    a = _vec(p1)
    b = _vec(p2)
    axis = _sub(b, a)
    length = _len(axis)
    if length < 1e-9:
        return
    axis = _scale(axis, 1.0 / length)
    ref = (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (1.0, 0.0, 0.0)
    u = _norm(_cross(axis, ref))
    w = _cross(axis, u)

    verts = []
    for i in range(segs):
        ang = 2.0 * math.pi * i / segs
        ca, sa = math.cos(ang), math.sin(ang)
        d = _add(_scale(u, ca), _scale(w, sa))
        verts.append(_add(a, _scale(d, r1)))
    for i in range(segs):
        ang = 2.0 * math.pi * i / segs
        ca, sa = math.cos(ang), math.sin(ang)
        d = _add(_scale(u, ca), _scale(w, sa))
        verts.append(_add(b, _scale(d, r2)))

    faces = []
    for i in range(segs):
        j = (i + 1) % segs
        faces.append((i, j, segs + j, segs + i))
    if caps:
        faces.append(tuple(range(segs)))
        faces.append(tuple(range(2 * segs - 1, segs - 1, -1)))
    m.solid(verts, faces, group)


def prism(m, group, poly, axis, a, b):
    """Extruda um poligono 2D ao longo de um eixo.

    axis = 'x'  -> poly no plano (z, y), vai de x=a ate x=b
    axis = 'y'  -> poly no plano (x, z), vai de y=a ate y=b
    axis = 'z'  -> poly no plano (x, y), vai de z=a ate z=b
    """
    poly = [(float(p[0]), float(p[1])) for p in poly]
    if len(poly) < 3:
        return

    def to3(u, v, d):
        if axis == "x":
            return (d, v, u)
        if axis == "y":
            return (u, d, v)
        return (u, v, d)

    n = len(poly)
    verts = [to3(u, v, a) for (u, v) in poly] + [to3(u, v, b) for (u, v) in poly]

    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    tris = triangulate(poly)
    for (i0, i1, i2) in tris:
        faces.append((i0, i1, i2))
        faces.append((n + i2, n + i1, n + i0))
    m.solid(verts, faces, group)


def superellipsoid(m, group, center, size, n=6.0, segs=20, rings=10):
    """Bloco de cantos arredondados (superelipsoide).

    n grande = mais cubico, n ~ 2 = mais esferico. Usado na cabeca R6.
    """
    ax, ay, az = size[0] / 2.0, size[1] / 2.0, size[2] / 2.0
    cx, cy, cz = center
    e = 2.0 / n

    def sgnpow(v, p):
        return math.copysign(abs(v) ** p, v) if v != 0 else 0.0

    verts = []
    # anel do topo (polo norte) e do fundo (polo sul) sao vertices unicos
    verts.append((cx, cy + ay, cz))          # 0 = topo
    for r in range(1, rings):
        lat = math.pi / 2.0 - math.pi * r / rings
        cy_lat = sgnpow(math.sin(lat), e)
        cr = sgnpow(math.cos(lat), e)
        for s in range(segs):
            lon = 2.0 * math.pi * s / segs
            cx_l = sgnpow(math.cos(lon), e) * cr * ax
            cz_l = sgnpow(math.sin(lon), e) * cr * az
            verts.append((cx + cx_l, cy + cy_lat * ay, cz + cz_l))
    verts.append((cx, cy - ay, cz))          # ultimo = fundo
    bottom = len(verts) - 1

    faces = []
    ring = lambda r, s: 1 + (r - 1) * segs + (s % segs)  # noqa: E731
    # calota de cima
    for s in range(segs):
        faces.append((0, ring(1, s), ring(1, s + 1)))
    # aneis intermediarios
    for r in range(1, rings - 1):
        for s in range(segs):
            faces.append((ring(r, s), ring(r, s + 1), ring(r + 1, s + 1), ring(r + 1, s)))
    # calota de baixo
    for s in range(segs):
        faces.append((bottom, ring(rings - 1, s + 1), ring(rings - 1, s)))
    m.solid(verts, faces, group)


def plane(m, group, corners):
    """Face solta (nao fecha solido) — usada em vidro e detalhes planos."""
    idx = [m.v(x, y, z, group) for (x, y, z) in corners]
    m.face(idx, group)


# ---------------------------------------------------------------------------
# vetores
# ---------------------------------------------------------------------------


def _vec(p):
    return (float(p[0]), float(p[1]), float(p[2]))


def _add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def _sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _scale(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def _cross(a, b):
    return (a[1] * b[2] - a[2] * b[1],
            a[2] * b[0] - a[0] * b[2],
            a[0] * b[1] - a[1] * b[0])


def _len(a):
    return math.sqrt(a[0] ** 2 + a[1] ** 2 + a[2] ** 2)


def _norm(a):
    ln = _len(a)
    if ln < 1e-9:
        return (1.0, 0.0, 0.0)
    return _scale(a, 1.0 / ln)


# ---------------------------------------------------------------------------
# utilidades de projeto
# ---------------------------------------------------------------------------

MESH_DIR = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..", "assets", "meshes")
)


def out_path(name):
    return os.path.join(MESH_DIR, name)


def start(titulo):
    print("\n== %s ==" % titulo)
    os.makedirs(MESH_DIR, exist_ok=True)
