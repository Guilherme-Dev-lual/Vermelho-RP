"""preview_ascii.py — previa ASCII de um .obj (checagem rapida de forma no terminal)."""
import sys
import math
import numpy as np
sys.path.insert(0, "/home/ethos/.assistant/workspace/work/vermelho-rp/scripts/build")
from render_obj import load  # noqa: E402

CH = " .:-=+*#%@"


def ascii_render(path, W=78, H=34, az=38.0, el=16.0, title=""):
    V, F, G = load(path)
    lo, hi = V.min(0), V.max(0)
    c = (lo + hi) / 2.0
    size = float(np.max(hi - lo))
    Vc = V - c
    a, e = math.radians(az), math.radians(el)
    eye = np.array([math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)])
    dist = size * 1.9
    fwd = -eye / np.linalg.norm(eye)
    right = np.cross(fwd, [0, 1, 0]); right /= np.linalg.norm(right)
    up = np.cross(right, fwd)
    P = Vc @ np.stack([right, up, fwd], axis=1)
    z = P[:, 2] + dist
    sx = P[:, 0] / z
    sy = P[:, 1] / z
    # enquadra
    m = max(sx.max() - sx.min(), sy.max() - sy.min()) * 1.12
    px = (sx - (sx.max() + sx.min()) / 2) / m
    py = (sy - (sy.max() + sy.min()) / 2) / m
    zbf = np.full((H, W), 1e18)
    sh = np.zeros((H, W))
    light = np.array([-0.4, 0.6, -0.7]); light /= np.linalg.norm(light)
    for (i0, i1, i2) in F:
        x = (px[[i0, i1, i2]] + 0.5) * W
        y = (0.5 - py[[i0, i1, i2]]) * H
        n = np.cross(Vc[i1] - Vc[i0], Vc[i2] - Vc[i0])
        ln = np.linalg.norm(n)
        if ln < 1e-12:
            continue
        dif = 0.25 + 0.75 * max(0.0, float(n / ln @ light))
        x0, x1 = int(max(0, x.min())), int(min(W - 1, math.ceil(x.max())))
        y0, y1 = int(max(0, y.min())), int(min(H - 1, math.ceil(y.max())))
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
        d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        if abs(d) < 1e-12:
            continue
        w0 = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / d
        w1 = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / d
        w2 = 1 - w0 - w1
        ins = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
        zz = w0 * z[i0] + w1 * z[i1] + w2 * z[i2]
        sub = zbf[y0:y1 + 1, x0:x1 + 1]
        mm = ins & (zz < sub)
        sub[mm] = zz[mm]
        sh[y0:y1 + 1, x0:x1 + 1][mm] = dif
    print("\n--- %s  (az=%.0f el=%.0f) ---" % (title or path.split('/')[-1], az, el))
    for row in range(H):
        line = "".join(CH[min(9, int(sh[row, col] * 9.99))] if zbf[row, col] < 1e17 else " "
                       for col in range(W))
        print("|" + line + "|")


if __name__ == "__main__":
    p = sys.argv[1]
    for az in (38, 90, 0):
        ascii_render(p, az=az)
