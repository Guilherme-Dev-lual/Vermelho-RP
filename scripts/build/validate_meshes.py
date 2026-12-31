"""validate_meshes.py — confere se cada .obj em assets/meshes/ e valido.

Checa, para cada arquivo:
  * tem pelo menos um vertice e uma face;
  * todo indice de face esta dentro de 1..N (base 1, o .obj comeca em 1);
  * nao existe vertice orfao (todo vertice aparece em alguma face);
  * nenhuma face tem area zero (degenerada);
  * todo solido tem volume positivo (faces para fora) — quando o arquivo
    tem grupos, o teste e por grupo;
  * os grupos estao nomeados.

Sai com codigo 1 se algum arquivo falhar, para servir de teste de CI.

Uso:  python3 scripts/build/validate_meshes.py [pasta]
"""

import glob
import os
import sys

DEFAULT = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..", "assets", "meshes")
)


def volume(verts, faces, off=0):
    total = 0.0
    for f in faces:
        for k in range(1, len(f) - 1):
            a = verts[f[0] - 1 - off]
            b = verts[f[k] - 1 - off]
            c = verts[f[k + 1] - 1 - off]
            total += (a[0] * (b[1] * c[2] - b[2] * c[1])
                      - a[1] * (b[0] * c[2] - b[2] * c[0])
                      + a[2] * (b[0] * c[1] - b[1] * c[0]))
    return total / 6.0


def area(a, b, c):
    u = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    v = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
    cx = u[1] * v[2] - u[2] * v[1]
    cy = u[2] * v[0] - u[0] * v[2]
    cz = u[0] * v[1] - u[1] * v[0]
    return 0.5 * (cx * cx + cy * cy + cz * cz) ** 0.5


def check(path):
    verts, groups = [], []
    cur = None
    for ln, line in enumerate(open(path, encoding="utf-8"), 1):
        p = line.split()
        if not p or p[0] == "#":
            continue
        if p[0] == "v":
            verts.append((float(p[1]), float(p[2]), float(p[3])))
        elif p[0] == "g":
            cur = {"name": p[1] if len(p) > 1 else "", "faces": []}
            groups.append(cur)
        elif p[0] == "f":
            if cur is None:
                cur = {"name": "(sem grupo)", "faces": []}
                groups.append(cur)
            cur["faces"].append([int(x.split("/")[0]) for x in p[1:]])

    erros = []
    n = len(verts)
    if n == 0:
        return ["arquivo sem vertices"]
    if not groups:
        return ["arquivo sem faces"]

    all_faces = []
    for g in groups:
        if not g["faces"]:
            continue
        if not g["name"]:
            erros.append("grupo sem nome")
        all_faces.extend(g["faces"])
        # indices + volume por grupo
        for f in g["faces"]:
            if len(f) < 3:
                erros.append("face com menos de 3 vertices")
            if min(f) < 1 or max(f) > n:
                erros.append("indice fora da faixa 1..%d" % n)
                break
        v = volume(verts, g["faces"])
        if v <= 0:
            erros.append("grupo '%s' com volume %.4f (faces para dentro?)"
                         % (g["name"], v))

    # vertices orfaos
    usados = set()
    for f in all_faces:
        usados.update(f)
    orfaos = n - len(usados)
    if orfaos:
        erros.append("%d vertice(s) sem face" % orfaos)

    # faces degeneradas
    deg = 0
    for f in all_faces:
        for k in range(1, len(f) - 1):
            if area(verts[f[0] - 1], verts[f[k] - 1], verts[f[k + 1] - 1]) < 1e-9:
                deg += 1
    if deg:
        erros.append("%d triangulo(s) de area zero" % deg)

    tris = sum(len(f) - 2 for f in all_faces)
    return erros, {"verts": n, "faces": len(all_faces), "tris": tris,
                   "grupos": len([g for g in groups if g["faces"]])}


def main():
    pasta = sys.argv[1] if len(sys.argv) > 1 else DEFAULT
    arquivos = sorted(glob.glob(os.path.join(pasta, "*.obj")))
    if not arquivos:
        print("nenhum .obj em %s" % pasta)
        return 1
    falhas = 0
    print("%-30s %6s %6s %6s %4s  %s" % ("arquivo", "verts", "faces", "tris", "grup", "status"))
    print("-" * 78)
    for a in arquivos:
        r = check(a)
        if isinstance(r, list):
            print("%-30s %s" % (os.path.basename(a), "FALHOU: " + "; ".join(r)))
            falhas += 1
            continue
        erros, st = r
        status = "ok" if not erros else "FALHOU: " + "; ".join(erros)
        print("%-30s %6d %6d %6d %4d  %s"
              % (os.path.basename(a), st["verts"], st["faces"], st["tris"],
                 st["grupos"], status))
        if erros:
            falhas += 1
    print("-" * 78)
    print("%d arquivo(s), %d com problema" % (len(arquivos), falhas))
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())
