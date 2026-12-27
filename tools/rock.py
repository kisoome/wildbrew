"""Paints the stone texture used on cliffs, boulders and ruins: chiselled blocks, cracks and strata. Tileable.
R, G: which way each facet leans.  B: tone.  A: cracks and ledge lines."""
import numpy as np, os, gzip
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
N = 1024
rng = np.random.default_rng(5)
u, v = np.meshgrid((np.arange(N) + .5) / N, (np.arange(N) + .5) / N)


def noise(f, seed, oc=4):
    r = np.random.default_rng(seed)
    o, a = 0, 1.
    for i in range(oc):
        k = f * 2 ** i
        g = r.uniform(0, 2 * np.pi, (k, k))
        x, y = u * k, v * k
        x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
        fx, fy = x - x0, y - y0
        s = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
        d = lambda i_, j_: np.cos(g[(y0 + j_) % k, (x0 + i_) % k]) * (fx - i_) + np.sin(g[(y0 + j_) % k, (x0 + i_) % k]) * (fy - j_)
        o = o + a * ((d(0, 0) * (1 - s(fx)) + d(1, 0) * s(fx)) * (1 - s(fy)) + (d(0, 1) * (1 - s(fx)) + d(1, 1) * s(fx)) * s(fy))
        a *= .5
    return o * 1.4


def cells(nx, ny, seed, warp, jit=.8):
    """nearest and second nearest block, blocks wider than tall, laid in rough courses"""
    r = np.random.default_rng(seed)
    px, py = r.uniform(-.5, .5, (2, ny, nx)) * jit
    a, b = (u + warp[0]) * nx, (v + warp[1]) * ny
    i, j = np.floor(a).astype(int), np.floor(b).astype(int)
    d1, d2, id1 = np.full(u.shape, 9.), np.full(u.shape, 9.), np.zeros(u.shape, int)
    ox, oy = np.zeros(u.shape), np.zeros(u.shape)
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1):
            jj, ii = j + dj, i + di
            qx = ii + .5 + (jj % 2) * .5 + px[jj % ny, ii % nx] - a
            qy = jj + .5 + py[jj % ny, ii % nx] - b
            d = np.maximum(np.abs(qx) * .92, np.abs(qy)) * .6 + np.hypot(qx, qy) * .4
            m = d < d1
            d2 = np.where(m, d1, np.minimum(d2, d))
            id1 = np.where(m, (jj % ny) * nx + ii % nx, id1)
            ox, oy = np.where(m, qx, ox), np.where(m, qy, oy)
            d1 = np.where(m, d, d1)
    return d1, d2, id1, ox, oy


warp = (noise(5, 1) * .035, noise(4, 2) * .05)
big, sml = cells(6, 8, 3, warp), cells(17, 22, 4, (warp[0] * 1.3, warp[1]))
t1, t2 = rng.uniform(-1, 1, (2, 3, 64 * 64))[:, :, :]
lean = lambda c, t: (t[0][c[2]] + c[3] * .9, t[1][c[2]] + c[4] * 1.1)
bx, by = lean(big, t1)
sx, sy = lean(sml, t2)
grain = noise(30, 9, 3)
sel = np.clip(noise(4, 11) * 3 + .5, 0, 1)          # some faces are broken into small chips, others stay whole
nx = bx * .75 + sx * .5 * sel
ny = by * .55 + sy * .45 * sel
tone = .5 + t1[2][big[2]] * .16 + t2[2][sml[2]] * .13 * sel + grain * .10
edge = lambda c, w: 1 - np.clip((c[1] - c[0]) / w, 0, 1)
crack = np.maximum(edge(big, .10) * np.clip(noise(7, 21) * 3 + .75, 0, 1), edge(sml, .10) * sel * np.clip(noise(9, 23) * 3 + .35, 0, 1) * .8)
strata = np.abs(((v * 6 + warp[1] * 9 + noise(3, 31, 2) * .22) % 1) - .5)
crack = np.maximum(crack, (1 - np.clip(strata / .035, 0, 1)) * np.clip(noise(6, 33) * 3 + .4, 0, 1) * .9)
q = lambda a: (np.clip(a, 0, 1) * 255).astype(np.uint8)
im = np.dstack([q(nx * .5 + .5), q(ny * .5 + .5), q(tone), q(crack)])
open(os.path.join(OUT, "rock.gz"), "wb").write(gzip.compress(im.tobytes(), 6))
print("rock texture", os.path.getsize(os.path.join(OUT, "rock.gz")) // 1024, "KB")
import sys
if "preview" in sys.argv:
    import bpy
    I = bpy.data.images.new("p", N, N)
    L = np.clip(.45 + nx * .35 - ny * .25, .2, 1) * (.6 + tone * .7) * (1 - crack * .55)
    px = np.ones((N, N, 4), np.float32); px[..., :3] = L[::-1, :, None]
    I.pixels = px.ravel(); I.filepath_raw = sys.argv[-1]; I.file_format = "PNG"; I.save()