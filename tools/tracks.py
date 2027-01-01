"""Who walked and drove about at the old landing place, and what the landing blew away. 72 m square, 2048 points.
128: nobody was here. Darker: pressed down. Paler: thrown up.
Run: Blender's python tools/tracks.py   (numpy is all it needs)"""
import numpy as np, os, gzip, sys
N, W = 2048, 72.0
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
rng = np.random.default_rng(1969)
down = np.zeros((N, N), np.float32); up = np.zeros((N, N), np.float32)
px = lambda v: (v / W + .5) * N


def stamp(x, z, yaw, hw, hl, tread, deep):
    """something oblong was pressed in here"""
    r = int((hl + .12) / W * N) + 2
    i, j = int(px(x)), int(px(z))
    if min(i, j) < r or max(i, j) > N - r - 1:
        return
    yy, xx = np.mgrid[j - r:j + r + 1, i - r:i + r + 1]
    X, Z = (xx + .5) / N * W - W / 2 - x, (yy + .5) / N * W - W / 2 - z
    a = X * np.cos(yaw) - Z * np.sin(yaw); b = X * np.sin(yaw) + Z * np.cos(yaw)
    d = (np.sqrt((a / hw) ** 2 + (b / hl) ** 2) - 1) * min(hw, hl)
    k = np.clip(.5 - d / .04, 0, 1) * (1 - .45 * (np.sin(b * tread) > .2))
    g = np.s_[j - r:j + r + 1, i - r:i + r + 1]
    down[g] = np.maximum(down[g], k * deep)
    up[g] = np.maximum(up[g], np.exp(-((d - .05) / .04) ** 2) * deep * .5)


def curve(P, step):
    P = np.array(P, float); q = []
    E = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    for i in range(1, len(E) - 2):
        for t in np.linspace(0, 1, 60, endpoint=False):
            a, b, c, d = E[i - 1:i + 3]
            q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    q = np.array(q); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
    u = np.arange(0, s[-1], step)
    q = np.c_[np.interp(u, s, q[:, 0]), np.interp(u, s, q[:, 1])]
    d = np.gradient(q, axis=0)
    return q, np.arctan2(d[:, 0], d[:, 1])


def walk(P, step=.62):
    q, a = curve(P, step)
    for i, ((x, z), y) in enumerate(zip(q, a)):
        s = 1 if i % 2 else -1
        y += rng.normal() * .12 + s * .10
        stamp(x + np.cos(y) * .15 * s + rng.normal() * .04, z - np.sin(y) * .15 * s + rng.normal() * .04, y, .085, .19, 75., rng.uniform(.75, 1))


def drive(P):
    q, a = curve(P, .09)
    for (x, z), y in zip(q, a):
        for s in (-.92, .92):
            stamp(x + np.cos(y) * s, z - np.sin(y) * s, y, .13, .09, 60., .62 + .18 * (rng.random() < .5))


LAD, FLAG, PLATE, KIT, CAR = (-1.9, 3.6), (-7.2, 6.4), (-.4, 7.4), (8, 7), (-12, -3)
drive([(-5, 10), (-14, 12), (-24, 4), (-26, -10), (-16, -21), (2, -23), (18, -15), (25, 1), (17, 17), (1, 22), (-14, 17), (-19, 5), (-14.7, -.1), CAR])
walk([LAD, (-4, 5), FLAG]); walk([FLAG, (-5, 8), (-3, 7), PLATE]); walk([PLATE, (3, 8), KIT]); walk([KIT, (6, 4), (2, 5), LAD])
walk([LAD, (-6, 2), (-9, 0), (-10.5, -2)]); walk([(-10.5, -4), (-7, -6), (-1, -6), (5, -4), (8, 1), KIT])
walk([FLAG, (-10, 8), (-11, 4), (-10.4, -1)]); walk([KIT, (14, 9), (20, 6), (26, 10), (33, 7)], .95); walk([(33, 5), (25, 7), (17, 11), (9, 8.5)], .95)
walk([PLATE, (-1, 12), (3, 17), (2, 26), (5, 33)], .95); walk([FLAG, (-6, 6), (-6.4, 7.6), (-8, 7.5), (-8.2, 5.6), (-6.6, 5.2), (-5, 6)], .4)
for c, r, n in ((LAD, 1.5, 46), (FLAG, 1.7, 40), (KIT, 2.6, 46), (PLATE, 1.2, 18), (CAR, 2.2, 40)):
    for i in range(n):
        a, d = rng.random() * 7, r * np.sqrt(rng.uniform(.1, 1))
        stamp(c[0] + np.cos(a) * d, c[1] + np.sin(a) * d, rng.random() * 7, .085, .19, 75., rng.uniform(.5, .95))
v = (np.arange(N) + .5) / N * W - W / 2
X, Z = np.meshgrid(v, v); R = np.hypot(X, Z); A = np.arctan2(Z, X)
ray = sum(np.cos(A * k + rng.random() * 7) * w for k, w in ((7, .5), (13, .6), (23, .6), (41, .5), (67, .35), (97, .25)))      # the engine swept the floor
s = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
blast = (.20 + ray * .16) * s(1.2, 4.5, R) * s(17, 5, R) - .30 * s(2.6, .2, R)
o = blast * (1 - down) + up * .55 * (1 - down) - down * .85
o *= s(36, 33, np.maximum(abs(X), abs(Z)))
open(os.path.join(OUT, "tracks.gz"), "wb").write(gzip.compress((np.clip(o, -1, 1) * 127 + 128).astype(np.uint8).tobytes(), 9))
print("tracks: %.2f to %.2f, %d bytes" % (o.min(), o.max(), os.path.getsize(os.path.join(OUT, "tracks.gz"))))
