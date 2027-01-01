"""The moon: a square kilometre that joins up with itself on every side. Heights in metres over its own sea level, and how pale it is.
Run: python tools/luna.py [folder]"""
import numpy as np, os, sys, zlib, struct, gzip
N = 1024
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
rng = np.random.default_rng(41)
fx = np.fft.fftfreq(N)[:, None]; fy = np.fft.fftfreq(N)[None, :]; F = np.hypot(fx, fy)


def noise(size, rough=2.4, seed=0):
    """periodic hills about `size` metres across, -1 to 1"""
    r = np.random.default_rng(seed)
    a = np.fft.fft2(r.normal(size=(N, N)))
    a *= 1 / (1 + (F * size) ** rough) * (F > 0)
    q = np.fft.ifft2(a).real
    return q / np.abs(q).max()


yy, xx = np.mgrid[0:N, 0:N]
away = lambda x, z: (((xx - x + N / 2) % N) - N / 2, ((yy - z + N / 2) % N) - N / 2)
s = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
sea = s(-.06, .16, noise(330, 3.2, 5) + noise(90, 2.6, 6) * .16)      # the dark plains, lower and smoother
h = noise(260, 2.6, 1) * 15 + noise(70, 2.4, 2) * 5 * (1 - sea * .75) - sea * 9
_w = (np.round(noise(120, 2.4, 21) * 190).astype(int), np.round(noise(120, 2.4, 22) * 190).astype(int))      # no straight shores
sea_ = sea[(yy + _w[0]) % N, (xx + _w[1]) % N]
pale = 1 - sea_ * .46 + noise(60, 2.2, 3) * .10
wob = noise(26, 2.3, 9)

L = [(700, 330, 92, 1.), (300, 700, 74, 1.), (420, 300, 52, .9), (820, 720, 60, .8), (150, 380, 46, .8)]
for r0, r1, n in ((26, 44, 11), (13, 25, 40), (6.5, 12, 130), (3.2, 6, 420)):
    for i in range(n):
        L.append((rng.uniform(0, N), rng.uniform(0, N), r0 * (r1 / r0) ** rng.random() ** 1.6, rng.uniform(.35, 1.)))
L = L[:5] + sorted(L[5:], key=lambda q: -q[2])
for x, z, r, new in L:
    m = int(r * 2.6) + 2
    ix = np.arange(int(x) - m, int(x) + m + 1); iz = np.arange(int(z) - m, int(z) + m + 1)
    g = np.ix_(iz % N, ix % N)
    X, Z = np.meshgrid(ix - x, iz - z)
    d = np.hypot(X, Z) / r * (1 + wob[g] * .22)
    big = s(22, 60, r)
    deep = r * (.30 - .13 * big) * new
    bowl = np.where(d < 1, (d * d - 1) * (1 - big) + (np.clip((d - .52) / .48, 0, 1) ** 1.7 - 1) * big, 0)
    rim = np.exp(-((d - 1.04) / np.where(d < 1.04, .16, .34)) ** 2) * .22
    mid = h[g].mean() if r > 20 else 0
    if r > 20:      # a big one levels what was there
        k = s(1.25, .85, d) * .7
        h[g] = h[g] * (1 - k) + mid * k
    h[g] += deep * (bowl + rim)
    if big > 0:
        h[g] += big * r * .16 * np.exp(-(d / .17) ** 2) * (1 + wob[g] * .8)      # the peak in the middle
    pale[g] += new * np.where(d < 1.0, -.10 * s(1., .6, d), .13 * np.exp(-(d - 1) * 2.6)) * min(1, r / 9)
for x, z, r, n in ((700, 330, 92, 17), (420, 300, 52, 13), (610, 860, 24, 15)):      # young ones have rays
    X, Z = away(x, z); d = np.hypot(X, Z) / r; a = np.arctan2(Z, X)
    ray = np.clip(np.cos(a * n + noise(120, 2.4, int(x)) * 5) * .5 + np.cos(a * (n * 2 + 1) + 2 + noise(60, 2.4, int(z)) * 4) * .5 - .25, 0, 1)
    pale += ray * np.exp(-np.maximum(d - 1, 0) * .75) * s(.95, 1.25, d) * .30
h += noise(9, 2.0, 12) * .55 * (1 - sea * .5) + noise(3.5, 2.0, 13) * .12
h -= np.median(h)
sl = np.hypot(np.roll(h, -1, 1) - np.roll(h, 1, 1), np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
print("heights %.1f to %.1f, steepest %.2f, 99%% under %.2f" % (h.min(), h.max(), sl.max(), np.percentile(sl, 99)))


def png(path, a):
    a = np.ascontiguousarray(a); H, W, C = a.shape
    d = a.reshape(H, W * C); up = d.copy(); up[1:] = d[1:] - d[:-1]
    raw = np.concatenate([np.full((H, 1), 2, np.uint8), up], 1).tobytes()
    ch = lambda t, b: struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b""))


hh = (np.round(h * 128) / 128 + 6000).astype(np.float32)
png(os.path.join(OUT, "luna.tile"), np.frombuffer(hh.tobytes(), np.uint8).reshape(N, N, 4))
c = (np.clip(pale, 0.2, 1.25) / 1.25 * 255).astype(np.uint8)
open(os.path.join(OUT, "luna_c.gz"), "wb").write(gzip.compress(c.tobytes(), 9))
# the same sums as in terrain.gd, _face()
j = np.arange(256) * 4 + 2
sx = (hh[np.ix_(j, (j + 3) % N)] - hh[np.ix_(j, j - 3)]) / 6; sz = (hh[np.ix_((j + 3) % N, j)] - hh[np.ix_(j - 3, j)]) / 6
lit = s(-.02, .30, (-sx * .594 + .670 - sz * .443) / np.sqrt(sx ** 2 + sz ** 2 + 1) - .30)
tone = c[np.ix_(j, j)] / 255 * (.34 + .66 * lit)
open(os.path.join(OUT, "luna_f.gz"), "wb").write(gzip.compress((np.clip(tone, 0, 1) * 255).astype(np.uint8).tobytes(), 9))
if len(sys.argv) > 2:      # a look at it
    L_ = np.array([.55, .62, .45]); L_ /= np.linalg.norm(L_)
    nx = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) / 2; nz = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) / 2
    lit = (nx * L_[0] + L_[1] + nz * L_[2]) / np.sqrt(nx ** 2 + nz ** 2 + 1)
    v = (np.clip(pale * (.25 + .75 * s(.1, .7, lit)), 0, 1.2) / 1.2 * 255).astype(np.uint8)
    png(sys.argv[2], np.stack([v, v, v, np.full_like(v, 255)], -1))
