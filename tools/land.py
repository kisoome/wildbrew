"""Grows the whole island offline: mountains, rivers, erosion, colours, forests and the map picture.
Run inside Blender's Python (it has numpy). Writes Wildbrew/data/*."""
import numpy as np, os, gzip, zlib, struct, time, json
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
os.makedirs(OUT, exist_ok=True)
T0 = time.time()
n, WS = 1024, 2048.0
ax = (np.arange(n, dtype=np.float32) + .5) * (WS / n) - WS / 2
X, Z = np.meshgrid(ax, ax)  # row = z, col = x
rng = np.random.default_rng(20)
log = lambda *a: print("[land] %.1fs" % (time.time() - T0), *a, flush=True)


def gn(x, z, seed):
    """gradient noise, roughly -1..1"""
    r = np.random.default_rng(seed)
    a = r.uniform(0, 2 * np.pi, (256, 256)).astype(np.float32)
    gx, gz = np.cos(a), np.sin(a)
    x0, z0 = np.floor(x), np.floor(z)
    fx, fz = x - x0, z - z0
    xi, zi = x0.astype(np.int32) & 255, z0.astype(np.int32) & 255
    x1, z1 = (xi + 1) & 255, (zi + 1) & 255
    u, v = fx ** 3 * (fx * (fx * 6 - 15) + 10), fz ** 3 * (fz * (fz * 6 - 15) + 10)
    g = lambda zz, xx, dx, dz: gx[zz, xx] * dx + gz[zz, xx] * dz
    a0 = g(zi, xi, fx, fz) * (1 - u) + g(zi, x1, fx - 1, fz) * u
    a1 = g(z1, xi, fx, fz - 1) * (1 - u) + g(z1, x1, fx - 1, fz - 1) * u
    return (a0 * (1 - v) + a1 * v) * 1.5


def fbm(size, seed, oct=4, x=None, z=None, gain=.5):
    x, z = X if x is None else x, Z if z is None else z
    o, a, s = 0, 1, 0
    for i in range(oct):
        o = o + gn(x / size * 2 ** i + 17.3 * i, z / size * 2 ** i - 9.1 * i, seed + i) * a
        s += a
        a *= gain
    return (o / s).astype(np.float32)


def ridged(size, seed, oct=5, x=None, z=None):
    x, z = X if x is None else x, Z if z is None else z
    o, a, w, s = 0, 1, 1, 0
    for i in range(oct):
        q = (1 - np.abs(gn(x / size * 2 ** i + 5 * i, z / size * 2 ** i + 3 * i, seed + i))) ** 2
        o = o + q * a * w
        w = np.clip(q * 1.4, 0, 1)
        s += a
        a *= .5
    return (o / s).astype(np.float32)


ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * t
smin = lambda a, b, k: np.minimum(a, b) - np.maximum(k - np.abs(a - b), 0) ** 2 / (4 * k)
smax = lambda a, b, k: -smin(-a, -b, k)


def terr(h, step, sharp=.7):
    q = h / step
    f = np.floor(q)
    return (f + ss(sharp, 1, q - f)) * step


BIO = ["meadow", "forest", "peaks", "volcano", "canyon", "lake", "swamp", "autumn", "desert", "jungle"]
CEN = {"meadow": (0, 0, 150), "forest": (-430, -130, 70), "peaks": (-130, -700, 110), "volcano": (660, -640, 110), "canyon": (720, -60, 80), "lake": (80, 590, 90),
       "swamp": (-430, 500, 50), "autumn": (360, -370, 50), "desert": (650, 540, 90), "jungle": (-790, 180, 70)}
LAVA = (660., -640., 27., 140.)
POOLS = [(560., -520., 15.), (770., -560., 13.), (700., -790., 14.), (600., -740., 11.)]
wx, wz = X + fbm(330, 1) * 120 + fbm(70, 5, 3) * 22, Z + fbm(330, 9) * 120 + fbm(70, 13, 3) * 22
D = np.stack([np.hypot(wx - CEN[b][0], wz - CEN[b][1]) - CEN[b][2] for b in BIO])
mn = D.min(0)
W = np.exp(-(D - mn) / 30) ** 1.5
W /= W.sum(0)
Wc = np.exp(-(D - mn) / 7)
Wc /= Wc.sum(0)
biome = D.argmin(0)
n1, n2, n3 = fbm(420, 21), fbm(130, 31), fbm(44, 41, 3)
rid = ridged(300, 51)

H = {}
H["meadow"] = 11 + n1 * 15 + n2 * 6 + ss(.10, .17, fbm(210, 61)) * 10
H["forest"] = 27 + n1 * 24 + n2 * 13 - ridged(170, 71, 3) ** 5 * 16
H["autumn"] = mix(terr(34 + n1 * 34 + n2 * 12, 13, .62), 34 + n1 * 34 + n2 * 12, .3)
dp = np.hypot(X + 130, Z + 700)
H["peaks"] = 44 + rid ** 1.25 * 175 * ss(430, 60, dp) + 70 * np.exp(-(np.hypot(X + 60, Z + 790) / 130) ** 2) + n2 * 12
dv = np.hypot(X - LAVA[0], Z - LAVA[1])
an = np.arctan2(Z - LAVA[1], X - LAVA[0])
fl = np.abs(np.sin(an * 7 + n2 * 2.5)) * 11 * ss(45, 110, dv) * ss(360, 200, dv)
cone = 168 * np.exp(-np.maximum(dv - 38, 0) / 150) + 10 - fl
H["volcano"] = np.where(dv < 38, 176 - (38 - dv) * 2.3, cone) + n2 * 7 * ss(30, 90, dv) + n3 * 2.5 * ss(38, 60, dv)
cn = np.abs(fbm(300, 81, 3, X + n2 * 40, Z + n2 * 40))
k = ss(.03, .15, cn + n3 * .02)
H["canyon"] = 11 + terr(k * 66 + n1 * 5, 13, .80) + n3 * .8 + ss(.30, .40, fbm(95, 87, 2)) * 27 * k + ss(.44, .5, fbm(60, 88, 2)) * 18 * k
q = (X * .8 + Z * .62 + fbm(160, 91, 3) * 70) / 74
f = q - np.floor(q)
dune = np.where(f < .74, ss(0, 1, f / .74), ss(0, 1, (1 - f) / .26))
H["desert"] = 9 + n1 * 9 + dune * (6 + 7 * ss(-.3, .5, fbm(230, 95, 2))) + ss(.32, .40, fbm(120, 97, 3)) * 17
H["lake"] = -9 + np.maximum(n2 + n1 * .4 - .12, 0) * 58
H["swamp"] = .55 + n2 * 4.2 + n3 * 1.4
kn = fbm(115, 101, 3)
H["jungle"] = 13 + n1 * 14 + n3 * 2.5 + ss(.20, .30, kn) * 38 + ss(.40, .46, kn) * 16
h = sum(H[b] * W[i] for i, b in enumerate(BIO)).astype(np.float32)
e = np.maximum(np.abs(X), np.abs(Z)) * .5 + np.hypot(X, Z) * .5
h = mix(h, -16, ss(880, 985, e + fbm(190, 111, 4) * 120))


def seg_dist(px, pz, pts):
    d = np.full(px.shape, 1e9, np.float32)
    for a, b in zip(pts[:-1], pts[1:]):
        ab = (b[0] - a[0], b[1] - a[1])
        t = np.clip(((px - a[0]) * ab[0] + (pz - a[1]) * ab[1]) / (ab[0] ** 2 + ab[1] ** 2), 0, 1)
        d = np.minimum(d, np.hypot(px - a[0] - ab[0] * t, pz - a[1] - ab[1] * t))
    return d


def smooth_line(p, k=3):
    for _ in range(k):
        q = [p[0]]
        for a, b in zip(p[:-1], p[1:]):
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = q + [p[-1]]
    return p


CITY = (128., 222.)      # the capital, between the two rivers


RIV = [[(-190, -500), (-225, -380), (-150, -260), (-190, -150), (-140, -40), (-128, 75), (-62, 175), (-20, 290), (45, 410), (80, 540)],
       [(700, -60), (600, -110), (500, -30), (410, 80), (310, 190), (210, 320), (120, 470)],
       [(-430, 480), (-560, 610), (-660, 760), (-720, 980)], [(-640, 90), (-740, 200), (-870, 230), (-1000, 260)]]
rd = np.full(X.shape, 1e9, np.float32)
rx, rz = X + n3 * 14, Z + fbm(44, 141, 3) * 14
for r in RIV:
    rd = np.minimum(rd, seg_dist(rx, rz, smooth_line(r)))
PADS = [("home", 0, 0, 24, 8.0), ("village", 44, 34, 42, 8.6), ("mill", -62, 34, 14, 10.0), ("castle", 74, -92, 34, 24.0), ("grove", -480, -210, 18, None), ("peak", -40, -560, 24, None), ("mesa", 780, 10, 24, None),
        ("bog", -470, 560, 18, 2.2), ("temple", 360, -430, 30, None), ("pyramid", 690, 600, 46, 13.0), ("camp1", 210, 90, 15, None), ("camp2", -250, 60, 15, None), ("camp3", 480, -300, 15, None), ("camp4", 560, 330, 15, None), ("hermit", 520, 520, 16, 10.0),
        ("jungleruin", -800, 130, 26, 17.0), ("circle", -240, -330, 17, None), ("igloos", -260, -640, 20, None), ("docks", 10, 430, 18, 2.4), ("stilts", -350, 430, 18, 2.0), ("watch1", 250, -170, 9, None), ("watch2", -560, 250, 9, None), ("forge", 500, -560, 20, None),
        ("tree", -34, -34, 12, 15.0), ("bosslip", 610, -590, 1, None),
        # places added when the land woke up
        ("stable", 150, 20, 22, None), ("colossus", 800, 660, 26, None), ("abbey", -330, -20, 26, None), ("aqueduct", 180, 250, 16, None), ("lighthouse", 250, 640, 14, None), ("bazaar", 560, 110, 26, None), ("observatory", 60, -640, 18, None), ("elderstone", -620, -330, 24, None),
        ("sunkenhall", -560, 420, 22, 1.6), ("drakespine", 470, -720, 24, None), ("arena", 330, -190, 30, None), ("windgate", -90, 260, 14, None), ("shellcove", -470, 720, 16, 2.0), ("tribe", -700, 60, 22, None), ("lastdoor", 20, -300, 22, None), ("campfire5", 120, -330, 14, None), ("campfire6", -500, 60, 14, None), ("campfire7", 800, 380, 15, None)]


def pads(h):
    for name, x, z, r, y in PADS:
        if r < 2:
            continue
        if name == "capital":      # a whole city: level right up to its wall, and then quickly back to the land as it was
            d = np.hypot(X - x, Z - z) + n3 * 4
            h = mix(h, y + n3 * .12, 1 - ss(r * 1.06, r * 1.06 + 34, d))
            continue
        d = np.hypot(X - x, Z - z) + (n2 * .30 + n3 * .16) * r   # nobody levels ground in a perfect circle
        if y is None:
            y = float(np.median(h[d < r * .8]))
            y = max(y, 3.0)
        h = mix(h, y + n3 * .25, 1 - ss(r * .85, r * 2.0 + 6, d))
    return h


def carve(h):
    bank = -2.6 + np.maximum(rd - 7.5, 0) * .30 + np.maximum(rd - 60, 0) * 1.5
    return np.where(rd < 200, smin(h, np.maximum(bank, -2.6), 7), h)


h = pads(h)
h = carve(h)
log("shaped")

# ---------------------------------------------------------------- rain: droplets cut gullies and lay down fans
hard = np.clip(W[BIO.index("peaks")] * 1.0 + W[BIO.index("volcano")] * .8 + W[BIO.index("forest")] * .6 + W[BIO.index("autumn")] * .5 + W[BIO.index("jungle")] * .5 + W[BIO.index("meadow")] * .35 + W[BIO.index("canyon")] * .25, 0, 1)
h = h.astype(np.float64)


def erode(h, drops, steps, sd):
    r = np.random.default_rng(sd)
    p = r.uniform(2, n - 3, (drops, 2))
    p = p[r.random(drops) < hard[p[:, 0].astype(int), p[:, 1].astype(int)]]
    v = np.zeros_like(p)
    m = len(p)
    sed, wat, spd = np.zeros(m), np.ones(m), np.ones(m)
    for _ in range(steps):
        i, j = p[:, 0].astype(int), p[:, 1].astype(int)
        fi, fj = p[:, 0] - i, p[:, 1] - j
        a, b, c, d = h[i, j], h[i, j + 1], h[i + 1, j], h[i + 1, j + 1]
        gx, gz = (b - a) * (1 - fi) + (d - c) * fi, (c - a) * (1 - fj) + (d - b) * fj
        v = v * .25 - np.stack([gz, gx], 1) * .75
        v /= np.linalg.norm(v, axis=1, keepdims=True) + 1e-9
        h0 = a * (1 - fi) * (1 - fj) + b * (1 - fi) * fj + c * fi * (1 - fj) + d * fi * fj
        q = np.clip(p + v, 1, n - 3)
        i2, j2 = q[:, 0].astype(int), q[:, 1].astype(int)
        f2, g2 = q[:, 0] - i2, q[:, 1] - j2
        h1 = h[i2, j2] * (1 - f2) * (1 - g2) + h[i2, j2 + 1] * (1 - f2) * g2 + h[i2 + 1, j2] * f2 * (1 - g2) + h[i2 + 1, j2 + 1] * f2 * g2
        dh = h1 - h0
        cap = np.maximum(-dh, .02) * spd * wat * 5
        dep = np.where((sed > cap) | (dh > 0), np.where(dh > 0, np.minimum(dh, sed), (sed - cap) * .25), -np.minimum((cap - sed) * .22, np.maximum(-dh, 0) * .7))
        dep = np.where((h0 < .2) & (dep < 0), 0, dep)
        sed -= dep
        k = i * n + j
        acc = np.bincount(np.concatenate([k, k + 1, k + n, k + n + 1]), np.concatenate([dep * (1 - fi) * (1 - fj), dep * (1 - fi) * fj, dep * fi * (1 - fj), dep * fi * fj]), n * n)
        h += np.clip(acc.reshape(n, n), -1.2, 1.2)
        spd = np.sqrt(np.maximum(spd ** 2 - dh * .6, .05))
        wat *= .975
        p = q
    return h


def blur(a, s):
    k = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.rfftfreq(n)[None] ** 2
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * np.pi ** 2 * s * s * k), (n, n))


for i in range(7):
    h = erode(h, 60000, 60, i)
h = mix(h, blur(h, 1.1), .55)
for _ in range(14):  # loose scree slides off anything too steep except in the red canyon
    for dz, dx in ((0, 1), (1, 0)):
        d = np.roll(h, (-dz, -dx), (0, 1)) - h
        t = np.sign(d) * np.maximum(np.abs(d) - 3.0, 0) * .22 * (1 - W[BIO.index("canyon")])
        h += t
        h -= np.roll(t, (dz, dx), (0, 1))
# what was settled later. Only from here on, so that every mountain stays where it was
OLD = PADS
PADS = [q for q in PADS if q[0] != "aqueduct"] + [("aqueduct", 268, 146, 6, None), ("harbour", CITY[0], CITY[1] + 128, 26, 2.3),
        ("amberfield", 285, -320, 38, None), ("mossbeck", -400, -130, 30, None), ("oasis", 650, 450, 32, 4.2), ("frosthollow", 30, -470, 28, None), ("farm1", -34, 114, 34, None), ("farm2", 2, 180, 30, None), ("capital", CITY[0], CITY[1], 100, 8.0)]
h = carve(pads(h.astype(np.float32)))
h = mix(8.0 + n3 * .12, h, ss(103, 116, np.hypot(X - CITY[0], Z - CITY[1])))      # the river may not wash the wall away
dc = np.hypot(X - LAVA[0], Z - LAVA[1])
h = mix(h, H["volcano"], ss(70, 40, dc))  # keep the crater crisp
for x, z, r in POOLS:
    d = np.hypot(X - x, Z - z) + n3 * 2
    y = float(np.median(h[d < r * 2]))
    h = np.where(d < r * 2.2, mix(y - 3.5 + 4.5 * ss(r * .7, r * 1.25, d), h, ss(r * 1.3, r * 2.2, d)), h)
h = h.astype(np.float32)
log("eroded, range", h.min(), h.max())


# ---------------------------------------------------------------- cliffs and stone stacks. Worked out at both resolutions so that edges stay sharp
PATHS = [[(4, 6), (20, 20), (44, 34)], [(4, 6), (-30, 22), (-62, 34)], [(44, 34), (64, -20), (74, -92)], [(44, 34), (130, 60), (210, 90), (330, 40), (460, 40), (620, 60), (780, 10)], [(-62, 34), (-122, 20), (-250, 60), (-330, -60), (-480, -210)],
         [(74, -92), (160, -140), (250, -170), (330, -300), (360, -430)], [(360, -430), (480, -300), (500, -560)], [(500, -560), (560, -590), (600, -610)], [(4, 6), (-10, -60), (-70, -200), (-60, -330), (-40, -560)], [(-40, -560), (-140, -610), (-260, -640)],
         [(44, 34), (50, 140), (20, 300), (10, 430)], [(-250, 60), (-330, 240), (-350, 430), (-470, 560)], [(-250, 60), (-430, 150), (-560, 250), (-700, 170), (-800, 130)], [(210, 90), (330, 220), (450, 300), (560, 330), (560, 440), (520, 520), (690, 600)], [(-70, -200), (-170, -290), (-240, -330)],
         # tracks to the newer places
         [(130, 60), (150, 20)], [(690, 600), (760, 640), (800, 660)], [(-250, 60), (-290, 20), (-330, -20)], [(460, 40), (520, 80), (560, 110)], [(-40, -560), (10, -620), (60, -640)], [(-480, -210), (-560, -280), (-620, -330)], [(250, -170), (330, -190)], [(-70, -200), (-20, -260), (20, -300)], [(-430, 150), (-500, 60)], [(-560, 250), (-640, 130), (-700, 60)], [(10, 430), (120, 540), (250, 640)]]
def quiet(paths, pads_):
    """1 where the land may do as it likes, 0 beside roads, rivers and places"""
    road = np.full(X.shape, 1e9, np.float32)
    for p in paths:
        road = np.minimum(road, seg_dist(X, Z, smooth_line(p)))
    calm = ss(9, 34, road) * ss(16, 40, rd) * ss(2.5, 7, h) * ss(985, 900, e)
    for name, x, z, r, y in pads_:
        calm = np.minimum(calm, ss(r * 1.25 + 3, r * 1.9 + 16, np.hypot(X - x, Z - z)) if name != "capital" else ss(r * 1.12, r * 1.5, np.hypot(X - x, Z - z)))
    return road, np.minimum(calm, ss(75, 140, dc))


road, calm = quiet(PATHS, OLD)
LEDGE = {"meadow": 15, "forest": 20, "peaks": 30, "volcano": 15, "canyon": 0, "lake": 11, "swamp": 2, "autumn": 17, "desert": 13, "jungle": 24}
lift = sum(LEDGE[b] * W[i] for i, b in enumerate(BIO)) * calm
rs = np.random.default_rng(77)
STACK = []
for _ in range(5000):   # (the falls keep their own cliffs)
    x, z = rs.uniform(-880, 880, 2)
    i, j = int((z + 1024) / 2), int((x + 1024) / 2)
    b = BIO[biome[i, j]]
    if calm[i, j] > .97 and h[i, j] > 4 and b not in ("canyon", "swamp") and all(np.hypot(x - q[0], z - q[1]) > (34 if q[4] > .55 else 118) for q in STACK) and rs.random() < {"meadow": .5, "lake": .8, "autumn": .7, "desert": .8, "volcano": .5, "forest": .5, "peaks": .25, "jungle": .8}[b]:
        STACK.append((x, z, rs.uniform(4.5, 11), rs.uniform(9, 27) * (1.25 if b in ("jungle", "desert") else 1), rs.random()))
old_road = [(44, 34), (50, 140), (20, 300), (10, 430)]
assert old_road in PATHS
PATHS = [p for p in PATHS if p != old_road] + [[(44, 34), (74, 92), (CITY[0], CITY[1] - 104)], [(CITY[0] - 104, CITY[1]), (4, 258), (20, 300), (10, 430)], [(CITY[0] + 104, CITY[1]), (262, 186), (262, 146)],
        [(44, 34), (10, 70), (-30, 112)], [(CITY[0] - 104, CITY[1]), (4, 176)], [(328, -298), (285, -320)], [(-43, -480), (30, -470)], [(560, 440), (650, 450)], [(650, 450), (690, 600)]]
road, calm = quiet(PATHS, PADS)
lift = sum(LEDGE[b] * W[i] for i, b in enumerate(BIO)) * calm
log("stone stacks", len(STACK))


FALLS = [(-190., -500., .28, -.96, 34., 34.), (700., -60., .89, .45, 27., 26.), (-640., 90., .67, -.74, 30., 28.)]
pado = np.ones_like(X)
for name, x, z, r, y in PADS:
    pado = np.minimum(pado, ss(r * 1.1, r * 1.7 + 8, np.hypot(X - x, Z - z)))
padonly = lambda up_: up_(pado)


def crags(x, z, up_=lambda a: a):
    """what cliffs add to the height at these points"""
    w1, w2 = fbm(46, 311, 3, x, z), fbm(15, 321, 2, x, z)
    o = np.zeros_like(x)
    lf, cm_ = up_(lift), up_(calm)
    for size, seed, part in ((330, 331, 1.0), (210, 341, .75), (150, 351, .55)):
        f_ = fbm(size, seed, 2, x, z) + w1 * .045 + w2 * .014
        a_ = np.clip(fbm(size * .62, seed + 7, 2, x, z) * 2.6 + .42, 0, 1)      # fades to nothing, which leaves a way up
        s_ = 1.6 / size
        o += lf * part * a_ * (.62 * ss(-s_, s_, f_) + .38 * ss(-s_, s_, f_ - .034 - w1 * .02))
    for sx, sz, r_, H_, _ in STACK:
        a, b_ = max(0, int(np.searchsorted(z[:, 0], sz - 26))), int(np.searchsorted(z[:, 0], sz + 26))
        c_, d_ = max(0, int(np.searchsorted(x[0], sx - 26))), int(np.searchsorted(x[0], sx + 26))
        sl = (slice(a, b_), slice(c_, d_))
        q_ = np.hypot(x[sl] - sx, z[sl] - sz) + w1[sl] * 5 + w2[sl] * 2.2
        o[sl] += H_ * (.55 * ss(r_ + 1.3, r_ - 1.0, q_) + .45 * ss(r_ * .62 + 1.2, r_ * .62 - 1.0, q_)) * cm_[sl]
    # every river starts under a waterfall
    for fx_, fz_, ux, uz, H_, wid in FALLS:
        a_ = (x - fx_) * ux + (z - fz_) * uz
        b__ = np.abs((x - fx_) * -uz + (z - fz_) * ux)
        bend = b__ ** 2 / 95
        m_ = ss(9, 13.5, a_ + bend + w1 * 3) * ss(wid + 34, wid, b__ + w1 * 9) * ss(92, 34, a_ + w1 * 14)
        o += H_ * m_ * padonly(up_) - 2.2 * m_ * ss(3.4, 1.6, b__ + w2) * ss(60, 46, a_)
    # the Split Twins: one mountain that the river cut in half
    for sx, sz, r_, H_ in ((-226, -196, 56, 112), (-124, -192, 52, 98)):
        q_ = np.hypot(x - sx, (z - sz) * .86) + w1 * 13 + w2 * 3
        body = np.clip(1 - q_ / r_, 0, 1)
        side = np.abs(x + 172 + (z + 195) * .22 + w1 * 6) - 17
        o += H_ * (np.floor(body * 6 + w1) / 6 * .5 + body * .5).clip(0) ** .72 * ss(0, 5, side) * ss(8, 26, up_(road))
    return o


h0_ = h.copy()
h = h + crags(X, Z).astype(np.float32)


# ---------------------------------------------------------------- full resolution
def up(a, m=2048):
    c = np.clip((np.arange(m) + .5) * n / m - .5, 0, n - 1.001)
    i = np.floor(c).astype(int)
    f = (c - i).astype(np.float32)
    idx = lambda o: np.clip(i + o, 0, n - 1)
    w = [((-f + 2) * f - 1) * f / 2, (((3 * f - 5) * f) * f + 2) / 2, ((-3 * f + 4) * f + 1) * f / 2, ((f - 1) * f * f) / 2]
    r = sum(a[idx(o - 1)] * w[o][:, None] for o in range(4))
    return sum(r[:, idx(o - 1)] * w[o][None] for o in range(4))


N = 2048
fx = np.arange(N, dtype=np.float32) - 1024
FX, FZ = np.meshgrid(fx, fx)
big = up(h0_).astype(np.float32) + crags(FX, FZ, lambda a: up(a.astype(np.float32))).astype(np.float32)
# the mesa steps once more at full sharpness
mw = up((np.clip(W[BIO.index("canyon")] * 1.4 - .2, 0, 1) * calm).astype(np.float32))
q_ = big + fbm(40, 361, 3, FX, FZ) * 2.0
big = mix(big, terr(q_, 6.5, .72), np.clip(mw, 0, 1)).astype(np.float32)
slope = np.hypot(*np.gradient(h)) / (WS / n)
S = up(slope.astype(np.float32))
detail = fbm(11, 151, 3, FX, FZ)
rough = up((W[1] * .5 + W[2] * .8 + W[3] * 1.0 + W[4] * .6 + W[0] * .18 + W[7] * .4 + W[6] * .3 + W[9] * .5 + W[8] * .06).astype(np.float32))
padk = np.ones_like(X)
for name, x, z, r, y in PADS:
    padk = np.minimum(padk, ss(r * .9, r * 1.6, np.hypot(X - x, Z - z)) if name != "capital" else ss(r * 1.05, r * 1.3, np.hypot(X - x, Z - z)))
big += detail * (.35 + ss(.5, 1.1, S) * 1.5) * rough * up(padk.astype(np.float32))
big = np.maximum(big, -16)
# roads: nothing steeper than a cart can manage. Cut into the hill or banked up beside it, whichever is less
def soft(a, k):
    a = a.astype(np.float32)
    for _ in range(k):
        b = np.pad(a, 1, mode="edge")
        a = (b[1:-1, 1:-1] * 2 + b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:]) / 6
    return a


def grade(p, gmax):
    global big
    l = np.array(smooth_line(p), float)
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(l, axis=0).T))]
    m = int(s[-1]) + 1
    t = np.linspace(0, s[-1], m)
    x, z = np.interp(t, s, l[:, 0]), np.interp(t, s, l[:, 1])
    at = lambda: big[np.clip(np.rint(z + 1024).astype(int), 0, N - 1), np.clip(np.rint(x + 1024).astype(int), 0, N - 1)].astype(float)
    raw = at()
    wet = raw < .9
    dry_ = np.maximum(raw, 1.8)
    dist = np.abs(t[:, None] - t[None])
    y = ((dry_[None] + gmax * dist).min(1) + (dry_[None] - gmax * dist).max(1)) / 2
    pin = np.zeros(m, bool)
    pin[[0, -1]] = True
    for name, qx, qz, r, _ in PADS:
        pin |= np.hypot(x - qx, z - qz) < r * .85
    pin |= wet
    if pin.any():
        y = np.clip(y, (dry_[pin][None] - gmax * dist[:, pin]).max(1), (dry_[pin][None] + gmax * dist[:, pin]).min(1))
    k = np.ones(9) / 9
    y = np.where(pin, y, np.convolve(np.pad(y, 4, mode="edge"), k, "valid"))
    if np.abs(raw - y)[~wet].max(initial=0) < .4:
        return
    R = 40
    x0, x1, z0, z1 = [int(np.clip(v, 0, N)) for v in (x.min() + 1024 - R, x.max() + 1025 + R, z.min() + 1024 - R, z.max() + 1025 + R)]
    D2 = np.full((z1 - z0, x1 - x0), 1e9)
    Y = np.zeros_like(D2)
    F = np.zeros_like(D2)
    for i in range(m):
        a0, a1, b0, b1 = max(int(x[i]) + 1024 - R, x0), min(int(x[i]) + 1025 + R, x1), max(int(z[i]) + 1024 - R, z0), min(int(z[i]) + 1025 + R, z1)
        if a1 <= a0 or b1 <= b0:
            continue
        sl = (slice(b0 - z0, b1 - z0), slice(a0 - x0, a1 - x0))
        q = (FX[b0:b1, a0:a1] - x[i]) ** 2 + (FZ[b0:b1, a0:a1] - z[i]) ** 2
        c_ = q < D2[sl]
        D2[sl] = np.where(c_, q, D2[sl])
        Y[sl] = np.where(c_, y[i], Y[sl])
        F[sl] = np.where(c_, float(not wet[i]), F[sl])
    d = np.sqrt(D2)
    old = big[z0:z1, x0:x1]
    reach = np.clip(np.abs(old - Y) * .95, 3, R - 5)
    w = ss(1, 0, np.clip((d - 3.4) / reach, 0, 1)) * soft(F, 1)
    big[z0:z1, x0:x1] = (old * (1 - w) + Y * w).astype(np.float32)
    log("road", p[0], p[-1], "moved", round(float(np.abs(raw - y)[~wet].max()), 1), "steepest now", round(float(np.abs(np.diff(at()))[~(wet[1:] | wet[:-1])].max(initial=0)), 2))


before_ = big.copy()
for p in PATHS:
    if p[0] != (500, -560):      # the way up the volcano is meant to be a climb
        grade(p, .50)
st_ = N // n
h = (h + (big - before_)[::st_, ::st_]).astype(np.float32)
slope = np.hypot(*np.gradient(h)) / (WS / n)
log("full resolution")
# ---------------------------------------------------------------- colours (linear) : ground, grass amount, cliff, lushness
G = {"meadow": (.235, .40, .065), "forest": (.075, .235, .055), "peaks": (.82, .89, 1.0), "volcano": (.115, .080, .078), "canyon": (.72, .36, .16), "lake": (.21, .46, .09), "swamp": (.13, .20, .07), "autumn": (.52, .33, .055), "desert": (.88, .62, .33), "jungle": (.06, .30, .045)}
K = {"meadow": (.43, .40, .37), "forest": (.31, .31, .30), "peaks": (.36, .41, .53), "volcano": (.062, .044, .050), "canyon": (.66, .22, .10), "lake": (.52, .47, .39), "swamp": (.20, .19, .20), "autumn": (.44, .33, .27), "desert": (.74, .42, .22), "jungle": (.27, .30, .24)}
gr = {"meadow": 1., "forest": .85, "peaks": 0., "volcano": 0., "canyon": .10, "lake": .95, "swamp": .85, "autumn": .95, "desert": .0, "jungle": .95}
fe = {"meadow": .12, "forest": .85, "peaks": 0., "volcano": 0., "canyon": .06, "lake": .25, "swamp": .6, "autumn": .35, "desert": 0., "jungle": 1.}
c = sum(np.array(G[b], np.float32) * Wc[i][..., None] for i, b in enumerate(BIO))
cl = sum(np.array(K[b], np.float32) * Wc[i][..., None] for i, b in enumerate(BIO))
g = sum(gr[b] * Wc[i] for i, b in enumerate(BIO))
fern = sum(fe[b] * Wc[i] for i, b in enumerate(BIO))
L = lambda *v: np.array(v, np.float32)
wi = lambda b: Wc[BIO.index(b)]


def put(col, w, grass=None):
    global c, g
    w = np.clip(w, 0, 1)
    c = c * (1 - w[..., None]) + L(*col) * w[..., None]
    if grass is not None:
        g = g * (1 - w) + grass * w


big_n = fbm(90, 161, 4)
fin = fbm(24, 171, 3)
line = ss(62, 92, h + big_n * 34 - slope * 14)                      # snow line in the mountains
put((.15, .33, .09), wi("peaks") * (1 - line), .8)
put((.40, .43, .40), wi("peaks") * (1 - line) * ss(.5, .75, slope), .1)
put((.70, .80, .95), wi("peaks") * line * ss(.05, .35, big_n))
put((.36, .45, .085), wi("meadow") * ss(-.05, .35, big_n) * .85)
dry = fbm(150, 371, 3)
put((.47, .44, .12), wi("meadow") * ss(.16, .34, dry) * .75)
put((.10, .30, .085), wi("meadow") * ss(.10, .30, -dry) * ss(-.1, .2, fin) * .7)
put((.13, .33, .06), wi("forest") * ss(.0, .3, dry) * .6)
put((.70, .45, .07), wi("autumn") * ss(.12, .34, dry) * .6)
put((.79, .50, .20), wi("desert") * ss(.12, .3, dry) * .55)
put((.13, .36, .07), wi("meadow") * ss(.05, .4, -big_n) * .7)
put((.62, .22, .04), wi("autumn") * ss(.02, .32, big_n) * .85)
put((.34, .38, .06), wi("autumn") * ss(.10, .4, -big_n) * .8)
put((.42, .43, .11), wi("canyon") * ss(.05, .3, big_n) * ss(.5, .2, slope), .62)       # dry scrub
put((.80, .47, .24), wi("canyon") * ss(.1, .35, -big_n) * .8)
put((.95, .74, .45), wi("desert") * ss(-.1, .3, fin + big_n) * .7)
put((.20, .35, .08), wi("desert") * ss(3.4, 2.0, h), .9)            # oasis edges
put((.19, .125, .105), wi("volcano") * ss(0, .35, big_n) * .8)
put((.30, .27, .13), wi("volcano") * ss(40, 14, h) * ss(0, .3, fin) * .7, .35)
put((.20, .13, .07), wi("swamp") * ss(.05, .3, fin), .25)
put((.03, .17, .05), wi("jungle") * ss(0, .35, big_n) * .7)
put((.17, .13, .06), wi("forest") * ss(.12, .35, fin) * .55, .35)   # leaf litter
sand = ss(2.6, 1.5, h + fin * .8) * (1 - wi("swamp") * .8) * (1 - wi("volcano")) * (1 - wi("peaks") * .6)
put((.78, .62, .38), sand * ss(16, 40, rd + 40 * wi("lake") + 60 * ss(800, 900, e)) * .95, .05)
pd = np.full(X.shape, 1e9, np.float32)
px, pz = X + n3 * 9 + fin * 2, Z + fbm(44, 181, 3) * 9
for p in PATHS:
    pd = np.minimum(pd, seg_dist(px, pz, smooth_line(p)))
onp = ss(3.4, 1.7, pd + fin * 1.1) * (h > .9)
put((.56, .40, .23), onp * .92 * (1 - wi("peaks") * line * .7), 0.)
cr = np.hypot(X - CITY[0], Z - CITY[1])
cx, cz = X - CITY[0], Z - CITY[1]
street = np.maximum.reduce([ss(4.6, 3.2, np.abs(cr - 57)), ss(4.0, 2.8, np.abs(cr - 73.5)), ss(3.4, 2.4, np.abs(cr - 90.5)), ss(6.2, 4.8, np.minimum(np.abs(cx), np.abs(cz))) * ss(118, 108, cr), ss(45, 43, cr)])
put((.46, .40, .34), street * .95, 0.)
put((.30, .36, .10), (1 - street) * ss(100, 97, cr) * .5)
hb = np.hypot(X - CITY[0], Z - CITY[1] - 128)
put((.50, .42, .33), ss(28, 25, hb) * .9, .0)
FIELDS = [(-41, 104, 20, 15, .15), (-18, 122, 18, 14, .15), (-3, 168, 18, 13, -.2), (13, 186, 17, 12, -.2), (306, -340, 18, 13, .35), (262, -343, 17, 12, .35)]      # x, z, wide, deep, turned
for fx_, fz_, fw, fd, fr in FIELDS:
    a_, b_ = (X - fx_) * np.cos(fr) - (Z - fz_) * np.sin(fr), (X - fx_) * np.sin(fr) + (Z - fz_) * np.cos(fr)
    put((.24, .135, .07), ss(1.2, -.6, np.maximum(np.abs(a_) - fw / 2, np.abs(b_) - fd / 2)), 0.)
g = np.where(h < 1.7, g * ss(.6, 1.7, h), g) * ss(1.25, .85, slope)
g *= 1 - ss(0, 1, 1 - padk) * 0
fern = fern * ss(.12, -.25, fin) * ss(.8, .5, slope) * (1 - onp) * (h > 1)
c = np.clip(c * (1 + big_n[..., None] * .10), 0, 1)
u8 = lambda a: (np.clip(a, 0, 1) * 255).astype(np.uint8)
cmap = np.dstack([u8(c), u8(g)[..., None]])
kmap = np.dstack([u8(np.clip(cl * (1 + big_n[..., None] * .12), 0, 1)), u8(fern)[..., None]])
log("coloured")

# ---------------------------------------------------------------- forests. kinds must match world.gd TREE
P = {  # biome: [(kind, per hectare)...], grove noise strength
    "meadow": ([("tree_oak", 7), ("tree_oak2", 5), ("birch", 5), ("tree_blossom", 3), ("bush", 14), ("rock_1", 3), ("rock_0", 2), ("log", .6), ("stump", .6)], 1.),
    "forest": ([("tree_oak", 26), ("tree_oak2", 24), ("birch", 14), ("tree_tall", 26), ("tree_pine", 18), ("bush", 26), ("rock_1", 5), ("rock_2", 5), ("log", 4), ("stump", 4), ("mushrock", 2)], .5),
    "autumn": ([("tree_autumn", 22), ("maple", 26), ("birch_gold", 22), ("bush_red", 18), ("rock_2", 5), ("log", 2), ("stump", 2)], .7),
    "peaks": ([("tree_snow", 34), ("tree_pine", 16), ("rock_0", 6), ("rock_2", 6), ("icerock", 7)], .9),
    "volcano": ([("tree_ash", 9), ("basalt", 9), ("rock_0", 9), ("rock_2", 7)], .6),
    "canyon": ([("acacia", 7), ("cactus", 6), ("bush_dry", 16), ("rock_1", 7), ("tree_dead", 2)], .6),
    "desert": ([("cactus", 7), ("cactus_b", 7), ("bush_dry", 7), ("bones", .8), ("rock_1", 3)], .7),
    "lake": ([("palm", 14), ("willow", 14), ("tree_blossom", 12), ("bush", 18), ("reeds", 22), ("rock_1", 4)], .5),
    "swamp": ([("mangrove", 26), ("mushtree", 16), ("tree_dead", 10), ("willow", 7), ("reeds", 34), ("bush", 12), ("log", 5), ("rock_2", 3)], .5),
    "jungle": ([("kapok", 14), ("palm", 14), ("fernpalm", 34), ("bush", 40), ("rock_2", 6), ("log", 4)], .4)}
KIND = []
for b in P:
    for q in P[b][0]:
        if q[0] not in KIND:
            KIND.append(q[0])
KIND += ["crag_0", "crag_1", "crag_2", "redrock_0", "redrock_1", "redrock_arch"]
near_pad = np.full(X.shape, 1e9, np.float32)
for name, x, z, r, y in PADS:
    near_pad = np.minimum(near_pad, np.hypot(X - x, Z - z) - r - (6 if name == "capital" else 0))
at = lambda a, x, z: a[np.clip(((z + 1024) / 2).astype(int), 0, n - 1), np.clip(((x + 1024) / 2).astype(int), 0, n - 1)]
hat = lambda x, z: big[np.clip(np.round(z + 1024).astype(int), 0, N - 1), np.clip(np.round(x + 1024).astype(int), 0, N - 1)]
rows = []
occ = np.zeros((n, n), bool)
sp = 34.  # towering red rocks first
gx = np.arange(-980, 980, sp)
qx, qz = [a.ravel() + rng.uniform(-13, 13, a.size) for a in np.meshgrid(gx, gx)]
ok = ((at(biome, qx, qz) == 4) | ((at(biome, qx, qz) == 8) & (rng.random(len(qx)) < .25))) & (at(near_pad, qx, qz) > 14) & (at(pd, qx, qz) > 12) & (at(slope, qx, qz) < .45) & (at(rd, qx, qz) > 20) & (rng.random(len(qx)) < .5)
for x, z in zip(qx[ok], qz[ok]):
    k = KIND.index("redrock_arch" if rng.random() < .06 else rng.choice(["redrock_0", "redrock_1"]))
    rows.append((k, x, hat(np.array(x), np.array(z)) - .6, z, rng.uniform(.8, 1.9), rng.uniform(0, 6.28)))
    occ |= np.hypot(X - x, Z - z) < 8
steep_near = np.maximum.reduce([np.roll(slope, (a, b), (0, 1)) for a in (-3, 0, 3) for b in (-3, 0, 3)])
gx = np.arange(-960, 960, 9.)
qx, qz = [a.ravel() + rng.uniform(-3.6, 3.6, a.size) for a in np.meshgrid(gx, gx)]
sl_, bi_ = at(slope, qx, qz), at(biome, qx, qz)
ok = (at(steep_near, qx, qz) > 1.25) & (sl_ < 1.0) & (at(near_pad, qx, qz) > 8) & (at(pd, qx, qz) > 7) & (hat(qx, qz) > 1) & ~at(occ, qx, qz) & (rng.random(len(qx)) < .42) & (np.hypot(qx - LAVA[0], qz - LAVA[1]) > 80)
for x, z, b, s_ in zip(qx[ok], qz[ok], bi_[ok], sl_[ok]):
    k = rng.choice(["crag_0", "crag_1", "crag_2"], p=[.42, .2, .38])
    s = rng.uniform(.55, 1.25)
    rows.append((KIND.index(k), x, hat(np.array(x), np.array(z)) - .5 * s - s_ * .8, z, s, rng.uniform(0, 6.28)))
    occ |= np.hypot(X - x, Z - z) < 3.2 * s
sp = 4.6
gx = np.arange(-985, 985, sp)
qx, qz = [a.ravel() + rng.uniform(-1.25, 1.25, a.size) for a in np.meshgrid(gx, gx)]
bi, yy, sl = at(biome, qx, qz), hat(qx, qz), at(slope, qx, qz)
grove = at(fbm(75, 191, 3), qx, qz)
base = (at(near_pad, qx, qz) > 3) & (at(pd, qx, qz) > 4.5) & ~at(occ, qx, qz)
ln = at(line, qx, qz)
u = rng.random(len(qx))
for i, b in enumerate(BIO):
    lst, gs = P[b]
    m = np.where((bi == i) & base)[0]
    acc = np.zeros(len(m))
    dens = np.clip(1 + gs * grove[m] * 3.2, .08, 2.6)
    for kd, per in lst:
        soft = kd in ("bush", "reeds", "bush_dry", "bush_red", "log", "stump", "bones")
        d_ = per * sp * sp / 1e4 * (np.sqrt(dens) if soft else dens)
        wetk = kd in ("reeds", "mangrove")
        lo, hi = (-.5, 1.4) if kd == "reeds" else ((-.7, 6) if kd == "mangrove" else (1.3, 400))
        okh = (yy[m] > lo) & (yy[m] < hi) & (sl[m] < (.85 if kd.startswith(("rock", "ice", "basalt")) else .62))
        if kd == "tree_snow": okh &= ln[m] > .35
        if kd == "tree_pine" and b == "peaks": okh &= ln[m] <= .5
        if b == "volcano": okh &= np.hypot(qx[m] - LAVA[0], qz[m] - LAVA[1]) > 60
        if kd == "reeds": d_ = d_ * 9
        hit = okh & (u[m] >= acc) & (u[m] < acc + d_)
        acc = acc + np.where(okh, d_, 0)
        kk = KIND.index(kd)
        for j in m[hit]:
            rows.append((kk, qx[j], yy[j] - .12, qz[j], rng.uniform(.78, 1.35), rng.uniform(0, 6.28)))
rows = np.array(rows, np.float32)
log("props", len(rows), {k: int((rows[:, 0] == i).sum()) for i, k in enumerate(KIND)})

# ---------------------------------------------------------------- the parchment map
sh = np.gradient(h)
lit = np.clip(.75 + (sh[1] * -.5 + sh[0] * -.7) * .22, .35, 1.25)
pc = np.clip(c, 0, 1) ** (1 / 2.2)
pc = pc * .72 + np.array([.93, .84, .66]) * .28
pc = np.where((slope > .75)[..., None], np.clip(cl, 0, 1) ** (1 / 2.2) * .8 + .12, pc) * lit[..., None]
tr = np.zeros((n, n), np.float32)
for r in rows[rows[:, 0] < KIND.index("crag_0")]:
    if KIND[int(r[0])].startswith(("tree", "birch", "maple", "kapok", "palm", "willow", "mang", "mush", "acacia")):
        tr[min(n - 1, int((r[3] + 1024) / 2)), min(n - 1, int((r[1] + 1024) / 2))] = 1
tr = np.clip(blur(tr, 1.1) * 5, 0, 1)
pc = pc * (1 - tr[..., None] * .38)
dep = ss(-1, -9, h)[..., None]
sea = np.array([.38, .68, .72]) * (1 - dep) + np.array([.22, .45, .62]) * dep
pc = np.where((h < .1)[..., None], sea, pc)
edge = (np.abs(h) < .25 + slope * 1.0) & (h > -1)
pc = np.where(edge[..., None], np.array([.25, .19, .16]), pc)
pc = np.where((dc < LAVA[2])[..., None], np.array([1., .5, .15]), pc)
rs = np.random.default_rng(9)
def dot(x, z, a, b, col):
    q = np.maximum(np.abs(X - x) / a, np.abs(Z - z) / b)
    pc[q < 1.35] = np.array([.25, .19, .16])
    pc[q < 1] = np.array(col)
for rr_, cnt in ((50, 20), (65, 26), (82, 33)):
    for k_ in range(cnt):
        t_ = (k_ + .5) / cnt * 2 * np.pi
        if min(abs(np.cos(t_)), abs(np.sin(t_))) * rr_ > 7:
            dot(CITY[0] + np.cos(t_) * rr_, CITY[1] + np.sin(t_) * rr_, 4.2, 4.2, [(.80, .36, .26), (.36, .46, .70), (.84, .58, .28)][rs.integers(3)])
wall_ = (np.abs(cr - 98) < 2.4) & (np.minimum(np.abs(cx), np.abs(cz)) > 6)
pc[np.abs(cr - 98) < 3.8] = np.where(wall_[np.abs(cr - 98) < 3.8][:, None], np.array([.80, .76, .70]), pc[np.abs(cr - 98) < 3.8])
dot(CITY[0], CITY[1] - 24, 14, 10, (.93, .90, .82)); dot(CITY[0], CITY[1] - 24, 5, 5, (.30, .42, .74))
for x_, z_ in ((285, -320), (-400, -130), (650, 450), (30, -470)):
    for k_ in range(5):
        dot(x_ + np.cos(k_ * 1.26) * 15, z_ + np.sin(k_ * 1.26) * 15, 4, 4, (.80, .50, .26))
img = u8(pc)


def png(path, a):
    raw = b"".join(b"\0" + a[i].tobytes() for i in range(a.shape[0]))
    ck = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", a.shape[1], a.shape[0], 8, 2, 0, 0, 0)) + ck(b"IDAT", zlib.compress(raw, 6)) + ck(b"IEND", b""))


png(os.path.join(OUT, "map.png"), img)
big = np.round(big * 100) / 100
for nm, a in (("height", big.astype("<f4")), ("cmap", cmap), ("kmap", kmap), ("biome", biome[::2, ::2].astype(np.uint8)), ("props", rows.astype("<f4"))):
    b = a.tobytes()
    open(os.path.join(OUT, nm + ".gz"), "wb").write(gzip.compress(b, 5))
json.dump({"kinds": KIND, "biomes": BIO, "count": len(rows), "centres": {b: CEN[b][:2] for b in BIO}, "pads": {q[0]: [q[1], q[2], q[3]] for q in PADS}, "fields": FIELDS, "city": CITY, "lava": LAVA, "pools": [[x, z, r, float(np.median(big[int(z) + 1024 - 2:int(z) + 1026, int(x) + 1022:int(x) + 1026])) + 1.6] for x, z, r in POOLS], "rivers": RIV, "falls": FALLS, "paths": PATHS},
          open(os.path.join(OUT, "land.json"), "w"))
log("saved", {f: os.path.getsize(os.path.join(OUT, f)) // 1024 for f in os.listdir(OUT)})
