"""Grows the whole world offline: mountains, rivers, erosion, colours, forests and the map picture.
Run inside Blender's Python (it has numpy). Writes Wildbrew/data/*.

8 km from edge to edge. Worked out every 4 m first, then once more every metre, one square kilometre at a time.
How it is laid out: hills are cut like pyramids, so there is always a way over and a way round; every big one hides
something and shows something else; and from any landmark you can see at least two more."""
import numpy as np, os, gzip, zlib, struct, time, json, heapq
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
os.makedirs(OUT, exist_ok=True)
T0 = time.time()
WS, n, ST = 8192, 2048, 4          # metres, coarse points, metres between them
HW = WS / 2
N = WS
ax = np.arange(n, dtype=np.float32) * ST - HW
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
# where each kind of land is at home (the first one is its heart), and how far it reaches
CEN = {"meadow": [(0, 0, 560), (2950, 1050, 260), (-500, 2350, 230)], "forest": [(-1600, -500, 300), (-250, 3050, 200), (2050, 700, 150)], "peaks": [(-480, -2600, 430), (-2550, -1950, 330), (1250, 2900, 130)],
       "volcano": [(2380, -2300, 420)], "canyon": [(2650, -250, 330), (-2350, 1650, 90)], "lake": [(300, 2050, 330), (3150, -1250, 170)], "swamp": [(-1600, 1850, 210)], "autumn": [(1250, -1300, 260), (1050, -3000, 210)],
       "desert": [(2350, 2050, 420)], "jungle": [(-2850, 650, 320), (-2300, 2900, 180)]}
LAVA = (2380., -2300., 36., 262.)
POOLS = [(2030., -1900., 17.), (2790., -2010., 15.), (2560., -2830., 16.), (2120., -2690., 13.)]
CITY = (620., 1180.)      # the capital, between the two rivers
wx, wz = X + fbm(1150, 1) * 380 + fbm(250, 5, 3) * 70, Z + fbm(1150, 9) * 380 + fbm(250, 13, 3) * 70
D = np.stack([np.min([np.hypot(wx - q[0], wz - q[1]) - q[2] for q in CEN[b]], 0) for b in BIO])
mn = D.min(0)
W = np.exp(-(D - mn) / 95) ** 1.5
W /= W.sum(0)
Wc = np.exp(-(D - mn) / 20)
Wc /= Wc.sum(0)
biome = D.argmin(0)
del D
n1, n2, n3 = fbm(1300, 21), fbm(330, 31), fbm(88, 41, 3)
bi_ = lambda b: W[BIO.index(b)]
log("lands")


def pyramid(x, z, r, turn, k, x_=None, z_=None):
    """1 in the middle, 0 at r, with k flat faces"""
    x_, z_ = X if x_ is None else x_, Z if z_ is None else z_
    d = np.zeros(x_.shape, np.float32) - 9
    for i in range(k):
        a = turn + i * 2 * np.pi / k + .25 * np.sin(i * 2.4 + turn * 7)
        d = np.maximum(d, (x_ - x) * np.cos(a) + (z_ - z) * np.sin(a))
    return 1 - d / r


H = {}
H["meadow"] = 13 + n1 * 26 + n2 * 9 + ss(.10, .17, fbm(520, 61)) * 13
H["forest"] = 40 + n1 * 42 + n2 * 22 - ridged(430, 71, 3) ** 5 * 26
au = 58 + n1 * 62 + n2 * 20
H["autumn"] = mix(terr(au, 24, .66), au, .25)
rid = ridged(860, 51)
dp = np.minimum(np.hypot(X + 480, Z + 2600), np.hypot(X + 2550, Z + 1950) * 1.25)
H["peaks"] = 74 + rid ** 1.25 * 300 * ss(1500, 260, dp) + 105 * np.exp(-(np.hypot(X + 260, Z + 2820) / 330) ** 2) + n2 * 24
dv = np.hypot(X - LAVA[0], Z - LAVA[1])
an = np.arctan2(Z - LAVA[1], X - LAVA[0])
fl = np.abs(np.sin(an * 8 + n2 * 2.5)) * 22 * ss(60, 190, dv) * ss(900, 480, dv)
H["volcano"] = np.where(dv < 50, 312 - (50 - dv) * 2.6, 296 * np.exp(-np.maximum(dv - 50, 0) / 390) + 16 - fl) + n2 * 13 * ss(45, 160, dv) + n3 * 4 * ss(50, 80, dv)
cn = np.abs(fbm(820, 81, 3, X + n2 * 90, Z + n2 * 90))
k = ss(.03, .13, cn + n3 * .012)
H["canyon"] = 14 + terr(k * 104 + n1 * 9, 17, .80) + n3 * 1.2 + ss(.30, .40, fbm(240, 87, 2)) * 44 * k + ss(.42, .48, fbm(150, 88, 2)) * 30 * k
q = (X * .8 + Z * .62 + fbm(380, 91, 3) * 160) / 128
f = q - np.floor(q)
dune = np.where(f < .74, ss(0, 1, f / .74), ss(0, 1, (1 - f) / .26))
H["desert"] = 11 + n1 * 11 + dune * (8 + 13 * ss(-.3, .5, fbm(560, 95, 2))) + ss(.34, .41, fbm(330, 97, 3)) * 46
H["lake"] = -10 + np.maximum(n2 + n1 * .4 - .14, 0) * 84
H["swamp"] = .55 + n2 * 4.6 + n3 * 1.6
kn = fbm(300, 101, 3)
H["jungle"] = 17 + n1 * 24 + n3 * 3.0 + ss(.20, .27, kn) * 52 + ss(.38, .43, kn) * 34
h = sum(H[b] * W[i] for i, b in enumerate(BIO)).astype(np.float32)
del H, rid, dune, f, q, k, cn, kn, au, an, fl
# a rim of red rock around the desert: you come in through a gorge, and then it opens up
wd = bi_("desert")
h += 4 * wd * (1 - wd) * 78 * ss(1.2, 2.2, h) * (.55 + .45 * ss(-.2, .2, n2))
# ---- hills like pyramids
OPEN = {"meadow": 1., "forest": .9, "autumn": .9, "lake": .25, "canyon": .3, "desert": .35, "jungle": .7, "swamp": .0, "peaks": .2, "volcano": .2}
hr = np.random.default_rng(404)
HILLS = [(-330, -640, 270, 150, 5, .3), (1500, 640, 320, 175, 4, .9), (-1230, 720, 280, 135, 5, 2.1), (3020, 640, 260, 150, 4, .2), (780, -260, 210, 88, 5, 1.2), (-260, 1500, 240, 96, 4, .5), (2050, -720, 260, 128, 5, 1.9), (1050, 2300, 250, 120, 4, 1.4), (-2050, -80, 260, 140, 5, .1), (-820, 3000, 240, 110, 4, .7), (640, -2050, 300, 150, 5, .4)]
for _ in range(2600):
    x, z = hr.uniform(-3300, 3300, 2)
    b = BIO[biome[int((z + HW) / ST), int((x + HW) / ST)]]
    r = hr.uniform(80, 250)
    if hr.random() > OPEN[b] or np.hypot(x, z) < 330 or np.hypot(x - CITY[0], z - CITY[1]) < 330 or any(np.hypot(x - q[0], z - q[1]) < (r + q[2]) * .62 for q in HILLS):
        continue
    HILLS.append((x, z, r, r * hr.uniform(.26, .50), int(hr.integers(3, 6)), hr.uniform(0, 6.28)))
wob, wob2 = fbm(120, 411, 3) * 26, fbm(120, 421, 3) * 26
for x, z, r, y, k, a in HILLS:
    i0, i1, j0, j1 = [int(np.clip((v + HW) / ST, 0, n)) for v in (z - r * 1.6, z + r * 1.6, x - r * 1.6, x + r * 1.6)]
    sl = (slice(i0, i1), slice(j0, j1))
    p = pyramid(x, z, r, a, k, X[sl] + wob[sl], Z[sl] + wob2[sl])
    h[sl] += (y * np.clip(p, 0, 1) ** 1.12 * ss(0, .10, p)).astype(np.float32)
log("hills", len(HILLS))
# ---- the coast, and what lies off it
e = np.maximum(np.abs(X), np.abs(Z)) * .42 + np.hypot(X, Z) * .58
coast = e + fbm(1000, 111, 4) * 900 + n2 * 60
h = mix(h, -16, ss(3060, 3420, coast))
ISLES = [(3420, 3330, 200, 13), (-3380, -3240, 230, 60), (3480, -3260, 190, 46), (-3340, 3330, 250, 34), (260, 3760, 120, 26), (-3760, 1450, 110, 30), (3790, 1700, 120, 22), (-1450, -3720, 120, 48), (1750, 3760, 90, 18), (3830, -900, 90, 36), (-3850, -650, 100, 40)]
for x, z, r, y in ISLES:
    d = np.hypot(X - x, Z - z) + n2 * r * .55 + n3 * r * .18
    h = np.maximum(h, np.where(d < r * 1.5, -16 + (16 + y * (.35 + .65 * ss(.75, .2, d / r))) * ss(r * 1.28, r * .82, d), -16))
# the Snail: a headland that winds itself up
SNAIL = (3230., -2150.)
an = np.arctan2(Z - SNAIL[1], X - SNAIL[0])
d = np.hypot(X - SNAIL[0], Z - SNAIL[1]) + n3 * 9
arm = np.abs(((d / 78 - an / (2 * np.pi)) + .5) % 1 - .5) * 78
sn = np.where(d < 300, (5 + 40 * ss(300, 30, d)) * ss(27, 17, arm) - 15 * ss(17, 27, arm), -99)
sea_ = ss(430, 300, d)
h = np.where(d < 430, mix(h, np.where(d < 300, np.maximum(sn, -15), -15), sea_), h).astype(np.float32)


def seg_dist(px, pz, pts, d=None, most=1e9):
    d = np.full(px.shape, 1e9, np.float32) if d is None else d
    x0, z0 = px[0, 0], pz[0, 0]
    sx, sz = (px[0, -1] - x0) / max(1, px.shape[1] - 1), (pz[-1, 0] - z0) / max(1, px.shape[0] - 1)
    for a, b in zip(pts[:-1], pts[1:]):
        if most < 1e8:      # only where it can matter
            j0, j1 = int(max(0, (min(a[0], b[0]) - most - x0) // sx)), int(min(px.shape[1], (max(a[0], b[0]) + most - x0) // sx + 2))
            i0, i1 = int(max(0, (min(a[1], b[1]) - most - z0) // sz)), int(min(px.shape[0], (max(a[1], b[1]) + most - z0) // sz + 2))
            if j1 <= j0 or i1 <= i0:
                continue
            sl = (slice(i0, i1), slice(j0, j1))
        else:
            sl = (slice(None), slice(None))
        ab = (b[0] - a[0], b[1] - a[1])
        qx, qz = px[sl], pz[sl]
        t = np.clip(((qx - a[0]) * ab[0] + (qz - a[1]) * ab[1]) / (ab[0] ** 2 + ab[1] ** 2 + 1e-9), 0, 1)
        d[sl] = np.minimum(d[sl], np.hypot(qx - a[0] - ab[0] * t, qz - a[1] - ab[1] * t))
    return d


def smooth_line(p, k=3):
    for _ in range(k):
        q = [p[0]]
        for a, b in zip(p[:-1], p[1:]):
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = q + [p[-1]]
    return p


# sea-level rivers: [half width, points]
RIV = [[13, (-620, -1500), (-780, -1250), (-560, -960), (-700, -560), (-520, -150), (-430, 290), (-220, 640), (120, 960), (370, 1200), (440, 1420), (420, 1700), (380, 1950)],
       [11, (2550, -260), (2200, -420), (1800, -120), (1450, 280), (1080, 680), (880, 1050), (752, 1262), (628, 1368), (470, 1530)],
       [10, (-1600, 1800), (-2050, 2250), (-2400, 2800), (-2620, 3700)], [10, (-2350, 330), (-2700, 740), (-3180, 860), (-3800, 960)],
       [10, (-1900, -1500), (-2400, -1250), (-2900, -900), (-3800, -800)], [10, (2900, -700), (3300, -520), (3900, -420)], [9, (1700, 2300), (1500, 2700), (1650, 3200), (1700, 3800)]]
rd = np.full(X.shape, 1e9, np.float32)
rx, rz = X + n3 * 16, Z + fbm(70, 141, 3) * 16
for r in RIV:
    rd = np.minimum(rd, seg_dist(rx, rz, smooth_line(r[1:]), None, 420) - r[0])
# water that stands higher than the sea. Lakes: x, z, reach, depth. Streams: half width, points, from the hills down to a river
LAKES = [(-1180, -2130, 74, 7), (-1960, -930, 120, 9), (-2620, -1720, 140, 10), (1690, -1420, 95, 8), (-2760, 60, 90, 8), (1230, 2560, 80, 7), (1420, -2520, 64, 6), (-880, 1960, 70, 5)]
RILL = [[5.0, (-1160, -2060), (-1060, -1780), (-1010, -1420), (-800, -1220)], [5.0, (1650, -1340), (1360, -1050), (1480, -720), (1400, -340), (1520, -60), (1470, 250)], [5.0, (-2770, 130), (-2860, 330), (-2790, 520), (-2730, 700)],
        [4.5, (1190, 2510), (900, 2380), (600, 2260)], [5.0, (-1900, -850), (-1700, -300), (-1300, 120), (-960, 240), (-470, 180)], [4.5, (-2560, -1620), (-2480, -1400), (-2380, -1270)]]
# name, x, z, reach, height (None: whatever the land says)
PADS = [("home", 0, 0, 24, 8.0), ("village", 44, 34, 42, 8.6), ("mill", -62, 34, 14, 10.0), ("tree", -34, -34, 12, 15.0), ("farm1", -34, 114, 34, None), ("farm2", 2, 180, 30, None),
        ("castle", 330, -560, 38, None), ("grove", -1720, -760, 20, None), ("peak", -160, -2080, 26, None), ("mesa", 2820, 60, 26, None), ("bog", -1720, 2070, 20, 2.2), ("temple", 1240, -1560, 32, None), ("pyramid", 2480, 2200, 48, 14.0),
        ("camp1", 430, 190, 15, None), ("camp2", -590, 130, 15, None), ("camp3", 1700, -1060, 15, None), ("camp4", 1980, 1160, 15, None), ("hermit", 1850, 1870, 16, None), ("jungleruin", -2920, 470, 28, 19.0), ("circle", -870, -1180, 19, None),
        ("igloos", -940, -2330, 20, None), ("docks", 40, 1412, 18, 2.4), ("stilts", -1250, 1580, 18, 2.0), ("watch1", 880, -640, 9, None), ("watch2", -2030, 900, 9, None), ("forge", 1790, -2020, 20, None), ("bosslip", 2318, -2238, 1, None),
        ("stable", 640, 60, 22, None), ("colossus", 2830, 1745, 28, None), ("abbey", -1190, -80, 28, None), ("aqueduct", CITY[0] + 140, CITY[1] - 76, 6, None), ("lighthouse", 850, 3180, 14, None), ("bazaar", 2050, 400, 28, None), ("observatory", 250, -2380, 20, None),
        ("elderstone", -2260, -1190, 26, None), ("sunkenhall", -2030, 1500, 24, 1.6), ("drakespine", 1700, -2650, 26, None), ("arena", 1190, -690, 32, None), ("windgate", -330, 930, 16, None), ("shellcove", -1690, 2700, 16, None), ("tribe", -2540, 200, 24, None),
        ("lastdoor", 90, -1100, 24, None), ("campfire5", 440, -1190, 14, None), ("campfire6", -1800, 230, 16, None), ("campfire7", 2920, 1370, 15, None),
        ("harbour", CITY[0], CITY[1] + 128, 26, 2.3), ("amberfield", 1010, -1160, 40, None), ("mossbeck", -1450, -480, 32, None), ("oasis", 2330, 1610, 34, 4.2), ("frosthollow", 90, -1690, 30, None), ("capital", CITY[0], CITY[1], 100, 8.0),
        ("nest", -760, 560, 24, None), ("kitchen", -1450, 1140, 24, None), ("candles", -1980, -480, 24, None), ("theatre", 940, -1900, 26, None), ("wreck", -900, 1480, 22, 2.0), ("stopped", 2400, -560, 26, None),
        # since the world grew
        ("inn_west", -900, 860, 20, None), ("inn_south", 1330, 1700, 20, None), ("inn_north", -1480, -1500, 20, None), ("inn_east", 1960, -1360, 20, None), ("inn_dune", 1640, 2330, 20, None),
        ("maze_snow", -2520, -2560, 74, None), ("maze_sand", 2050, 2760, 74, None), ("maze_isle", 3420, 3330, 74, 11.0),
        ("saltmarrow", 3130, -1130, 34, 3.4), ("windwhistle", -2330, -1980, 32, None), ("snailhead", 3230, -2150, 20, None),
        ("battlefield", -560, -360, 44, None), ("springs", -2300, -320, 18, None), ("springs2", 1560, 1010, 18, None), ("springs3", -260, 2700, 18, None),
        ("bones1", -1850, -2600, 30, None), ("bones2", 1500, 2050, 30, None), ("sky1", -330, -640, 11, None), ("sky2", 1500, 640, 11, None), ("sky3", -1230, 720, 11, None), ("sky4", 2050, -720, 11, None), ("sky5", 1050, 2300, 11, None), ("sky6", -2050, -80, 11, None), ("sky7", -2700, -900, 11, None), ("sky8", 640, -2050, 11, None), ("sky9", 2700, 1750, 11, None),
        ("outpost1", 1450, -260, 20, None), ("outpost2", -380, 1960, 20, None), ("outpost3", -2650, 2100, 20, None), ("castaway", -3340, 3300, 22, None), ("frostisle", -3380, -3240, 22, None), ("emberisle", 3480, -3260, 22, None), ("cathedral", 780, 2600, 34, None),
        # ways down
        ("mine", -1290, -1010, 14, None), ("icecave", -600, -3215, 14, None), ("lavatube", 2020, -2430, 14, None), ("crypt", 420, -660, 12, None), ("serpents", -3010, 900, 14, None), ("tomb", 1915, 2485, 12, None)]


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
    bank = -3.0 + np.maximum(rd, 0) * .30 + np.maximum(rd - 60, 0) * 1.1
    return np.where(rd < 300, smin(h, np.maximum(bank, -3.0), 8), h)


h = pads(h)
h = carve(h)
log("shaped")

# ---------------------------------------------------------------- rain: droplets cut gullies and lay down fans
hard = np.clip(bi_("peaks") * 1.0 + bi_("volcano") * .8 + bi_("forest") * .6 + bi_("autumn") * .5 + bi_("jungle") * .5 + bi_("meadow") * .35 + bi_("canyon") * .25, 0, 1)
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
    h = erode(h, 240000, 60, i)
h = mix(h, blur(h, 1.0), .5)
for _ in range(14):  # loose scree slides off anything too steep except in the red canyon
    for dz, dx in ((0, 1), (1, 0)):
        d = np.roll(h, (-dz, -dx), (0, 1)) - h
        t = np.sign(d) * np.maximum(np.abs(d) - 5.4, 0) * .22 * (1 - bi_("canyon"))
        h += t
        h -= np.roll(t, (dz, dx), (0, 1))
h = h.astype(np.float32)
h = carve(pads(h))
h = mix(8.0 + n3 * .12, h, ss(103, 116, np.hypot(X - CITY[0], Z - CITY[1])))      # the river may not wash the wall away
dc = np.hypot(X - LAVA[0], Z - LAVA[1])
lip = np.where(dc < 50, 312 - (50 - dc) * 2.6, 312 - (dc - 50) * .75) + n3 * 2
h = mix(h, lip, ss(105, 62, dc)).astype(np.float32)  # keep the crater crisp
for x, z, r in POOLS:
    d = np.hypot(X - x, Z - z) + n3 * 2
    y = float(np.median(h[d < r * 2]))
    h = np.where(d < r * 2.2, mix(y - 4.5 + 5.5 * ss(r * .7, r * 1.25, d), h, ss(r * 1.3, r * 2.2, d)), h)
# ---- lakes in the hills, and the streams that leave them
lvl = np.zeros(X.shape, np.float32)      # how high the water stands
rai = np.full(X.shape, 1e9, np.float32)      # metres to the nearest raised water
LK, FALLS2 = [], []
for x, z, r, dep_ in LAKES:
    d = np.hypot(X - x, Z - z) + (n2 * .5 + n3 * .35) * r * .7
    ring_ = (d > r) & (d < r * 1.35)
    L_ = float(np.percentile(h[ring_], 22)) if ring_.any() else 10.
    bowl = L_ - dep_ * np.clip(1 - (d / r) ** 2, 0, 1) ** .7
    w = ss(r * 1.9, r * 1.12, d)
    h = np.where(d < r, np.minimum(h, bowl), np.where(d < r * 1.9, np.maximum(h, mix(-50, L_ + .9 + n3 * .5, w)), h))
    h = np.where((d >= r * .9) & (d < r * 1.05), mix(np.minimum(h, L_ + .2), h, ss(r, r * 1.05, d)), h)
    m = d < r * 1.25
    lvl = np.where(m, L_, lvl)
    rai = np.minimum(rai, np.maximum(d - r, 0))
    LK.append([x, z, r, L_])
def runs(pts, w0, lake=None):
    """a stream: level stretches with a fall between them"""
    global h, lvl, rai
    l = np.array(smooth_line(pts, 4), float)
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(l, axis=0).T))]
    m = int(s[-1] / 2) + 1
    t = np.linspace(0, s[-1], m)
    x, z = np.interp(t, s, l[:, 0]), np.interp(t, s, l[:, 1])
    x, z = x + np.sin(t / 37.) * 7, z + np.cos(t / 31.) * 7
    ii, jj = np.clip(((z + HW) / ST).astype(int), 0, n - 1), np.clip(((x + HW) / ST).astype(int), 0, n - 1)
    y = h[ii, jj].astype(float) - 1.2
    top = lake if lake is not None else y[0]
    y = np.minimum.accumulate(np.r_[top, np.minimum(y[1:], top)])
    y = np.maximum(y, 0)
    y[-6:] = 0
    step, out, cur = 11.0, [], y[0]
    for v in y:      # stay level as long as possible, then go down all at once
        if cur - v > step or v <= .01 and cur > .01:
            cur = v
        out.append(cur)
    y = np.array(out)
    for i in range(1, m):
        if y[i - 1] - y[i] > 4:
            dx, dz = x[max(0, i - 4)] - x[min(m - 1, i + 2)], z[max(0, i - 4)] - z[min(m - 1, i + 2)]
            q = np.hypot(dx, dz) + 1e-6
            FALLS2.append([float(x[i]), float(z[i]), float(dx / q), float(dz / q), float(y[i - 1]), float(y[i]), w0 * 2])
    R = 60
    D_, Y_ = np.full(X.shape, 1e9, np.float32), np.zeros(X.shape, np.float32)
    for i in range(m):
        a0, a1, b0, b1 = [int(np.clip(v, 0, n)) for v in ((z[i] - R + HW) // ST, (z[i] + R + HW) // ST + 1, (x[i] - R + HW) // ST, (x[i] + R + HW) // ST + 1)]
        sl = (slice(a0, a1), slice(b0, b1))
        q = np.hypot(X[sl] - x[i], Z[sl] - z[i])
        c_ = q < D_[sl]
        D_[sl], Y_[sl] = np.where(c_, q, D_[sl]), np.where(c_, y[i], Y_[sl])
    m_ = D_ < R
    bed = Y_ - 1.9 + np.maximum(D_ - w0, 0) * .55 + np.maximum(D_ - 24, 0) * 1.2
    h = np.where(m_, np.minimum(h, bed), h)
    lev = Y_ + 1.0      # and its banks hold it
    h = np.where(m_ & (D_ > w0 + 2.5) & (D_ < w0 + 9) & (Y_ > .5), np.maximum(h, lev), h)
    near_ = (D_ < w0 + 6) & (Y_ > .5) & (rai > 3)
    lvl = np.where(near_, Y_, lvl)
    rai = np.where(Y_ > .5, np.minimum(rai, np.maximum(D_ - w0 - 1.5, 0)), rai)
    log("stream from", round(float(y[0]), 1), "falls", int(sum(y[i - 1] - y[i] > 4 for i in range(1, m))))


for q, lk in zip(RILL, (0, 3, 4, 5, 1, 2)):
    runs(q[1:], q[0], LK[lk][3])
h = h.astype(np.float32)
log("eroded, range", h.min(), h.max())

# ---------------------------------------------------------------- roads find their own way: along the valleys, over the passes, by the bridges there are
LINK = [("home", "village"), ("home", "mill"), ("village", "farm1"), ("village", "stable"), ("village", "farm2"), ("village", "castle"), ("castle", "lastdoor"), ("lastdoor", "campfire5"), ("lastdoor", "frosthollow"), ("frosthollow", "peak"), ("peak", "observatory"), ("peak", "igloos"), ("igloos", "icecave"), ("lastdoor", "circle"),
        ("castle", "watch1"), ("watch1", "arena"), ("arena", "amberfield"), ("amberfield", "temple"), ("temple", "theatre"), ("theatre", "drakespine"), ("arena", "camp3"), ("camp3", "inn_east"), ("inn_east", "forge"), ("forge", "bosslip"), ("forge", "drakespine"), ("inn_east", "saltmarrow"), ("saltmarrow", "snailhead"),
        ("stable", "camp1"), ("stable", "outpost1"), ("outpost1", "bazaar"), ("bazaar", "mesa"), ("bazaar", "stopped"), ("stopped", "saltmarrow"), ("camp1", "capital_n"), ("village", "capital_n"), ("capital_e", "springs2"), ("springs2", "bazaar"), ("capital_e", "inn_south"), ("inn_south", "camp4"), ("camp4", "oasis"), ("oasis", "hermit"), ("oasis", "pyramid"), ("pyramid", "colossus"), ("oasis", "campfire7"), ("campfire7", "mesa"), ("inn_south", "inn_dune"), ("inn_dune", "hermit"), ("inn_dune", "maze_sand"),
        ("capital_w", "docks"), ("docks", "outpost2"), ("outpost2", "springs3"), ("springs3", "cathedral"), ("cathedral", "lighthouse"), ("capital_w", "windgate"), ("windgate", "nest"), ("windgate", "inn_west"), ("mill", "camp2"), ("camp2", "battlefield"), ("battlefield", "abbey"), ("camp2", "nest"), ("abbey", "mossbeck"), ("mossbeck", "grove"), ("grove", "mine"), ("mine", "circle"), ("mossbeck", "candles"), ("candles", "springs"), ("grove", "inn_north"), ("inn_north", "elderstone"), ("elderstone", "windwhistle"), ("windwhistle", "maze_snow"), ("inn_north", "bones1"), ("bones1", "igloos"),
        ("abbey", "campfire6"), ("campfire6", "tribe"), ("tribe", "jungleruin"), ("jungleruin", "serpents"), ("inn_west", "kitchen"), ("kitchen", "stilts"), ("kitchen", "watch2"), ("watch2", "tribe"), ("stilts", "bog"), ("stilts", "wreck"), ("bog", "sunkenhall"), ("bog", "shellcove"), ("watch2", "outpost3"), ("springs", "tribe"), ("inn_south", "bones2")]
PT = {q[0]: (q[1], q[2]) for q in PADS}
PT.update(capital_n=(CITY[0], CITY[1] - 104), capital_w=(CITY[0] - 104, CITY[1]), capital_e=(CITY[0] + 104, CITY[1]))
C = 16
gn_ = WS // C
hc = h.reshape(gn_, C // ST, gn_, C // ST).mean((1, 3))
hc_lo = h.reshape(gn_, C // ST, gn_, C // ST).min((1, 3))
gz_, gx_ = np.gradient(hc)
rough_ = np.hypot(gx_, gz_) / C
wet_ = (hc_lo < .3) | (rai.reshape(gn_, C // ST, gn_, C // ST).min((1, 3)) < 3)
base_ = 1 + (rough_ * 5) ** 2 + wet_ * 5.0
for q in PADS:      # round a place, not through the middle of somebody else's
    if q[3] >= 30 and q[0] not in ("village",):
        d = np.hypot((np.arange(gn_) + .5)[None] * C - HW - q[1], (np.arange(gn_) + .5)[:, None] * C - HW - q[2])
        base_ += (d < q[3]) * 4
base_ = base_.tolist()
hc_ = hc.tolist()
done_ = [[False] * gn_ for _ in range(gn_)]
NB = [(1, 0, 1.), (-1, 0, 1.), (0, 1, 1.), (0, -1, 1.), (1, 1, 1.414), (1, -1, 1.414), (-1, 1, 1.414), (-1, -1, 1.414), (2, 1, 2.236), (2, -1, 2.236), (-2, 1, 2.236), (-2, -1, 2.236), (1, 2, 2.236), (1, -2, 2.236), (-1, 2, 2.236), (-1, -2, 2.236)]


def route(a, b):
    s_, g_ = [(int((q[1] + HW) / C), int((q[0] + HW) / C)) for q in (a, b)]
    best, frm, hp = {s_: 0.}, {}, [(0., s_)]
    while hp:
        f_, c_ = heapq.heappop(hp)
        if c_ == g_:
            break
        i, j = c_
        w0 = best[c_]
        if f_ > w0 + 1.0 * np.hypot(i - g_[0], j - g_[1]) + 1e-6:
            continue
        for di, dj, L_ in NB:
            y, x = i + di, j + dj
            if 0 <= y < gn_ and 0 <= x < gn_:
                cl = abs(hc_[y][x] - hc_[i][j]) / (L_ * C)
                c2 = w0 + L_ * (.45 if done_[y][x] and done_[i][j] else base_[y][x] + (cl * 9) ** 2)
                if c2 < best.get((y, x), 1e18):
                    best[(y, x)] = c2
                    frm[(y, x)] = c_
                    heapq.heappush(hp, (c2 + 1.0 * float(np.hypot(y - g_[0], x - g_[1])), (y, x)))
    p = [g_]
    while p[-1] in frm:
        p.append(frm[p[-1]])
    p = p[::-1]
    old = [done_[i][j] for i, j in p]
    for q0, q1 in zip(p[:-1], p[1:]):
        for t in (0, .5, 1):
            done_[int(round(q0[0] + (q1[0] - q0[0]) * t))][int(round(q0[1] + (q1[1] - q0[1]) * t))] = True
    l = [((j + .5) * C - HW, (i + .5) * C - HW) for i, j in p]
    l[0], l[-1] = a, b
    out, cur = [], [l[0]]      # where there is a road already, no second one
    for i in range(1, len(l)):
        cur.append(l[i])
        if old[i] and old[i - 1] and i < len(l) - 1:
            if len(cur) > 2:
                out.append(cur)
            cur = [l[i]]
    if len(cur) > 1:
        out.append(cur)
    return out


def simpler(l, tol):
    if len(l) < 3:
        return l
    a, b = np.array(l[0]), np.array(l[-1])
    p = np.array(l)
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab + 1e-9), 0, 1)
    d = np.hypot(*(p - a - t[:, None] * ab).T)
    i = int(d.argmax())
    return [l[0], l[-1]] if d[i] < tol else simpler(l[:i + 1], tol)[:-1] + simpler(l[i:], tol)


PATHS = []
for a, b in LINK:
    for l in route(PT[a], PT[b]):
        PATHS.append([(round(float(x), 1), round(float(z), 1)) for x, z in simpler(l, 7.)])
log("roads", len(PATHS), "corners", sum(map(len, PATHS)), "km", round(sum(np.hypot(b[0] - a[0], b[1] - a[1]) for p in PATHS for a, b in zip(p[:-1], p[1:])) / 1000, 1))
road = np.full(X.shape, 1e9, np.float32)
for p in PATHS:
    road = seg_dist(X, Z, smooth_line(p, 2), road, 220)

# ---------------------------------------------------------------- cliffs and stone stacks. Worked out at both resolutions so that edges stay sharp
def quiet():
    """1 where the land may do as it likes, 0 beside roads, rivers and places"""
    calm = ss(9, 34, road) * ss(16, 40, rd) * ss(2.5, 7, h) * ss(12, 44, rai)
    for name, x, z, r, y in PADS:
        calm = np.minimum(calm, ss(r * 1.25 + 3, r * 1.9 + 16, np.hypot(X - x, Z - z)) if name != "capital" else ss(r * 1.12, r * 1.5, np.hypot(X - x, Z - z)))
    return np.minimum(calm, ss(75, 140, dc)).astype(np.float32)


calm = quiet()
LEDGE = {"meadow": 15, "forest": 20, "peaks": 30, "volcano": 15, "canyon": 0, "lake": 11, "swamp": 2, "autumn": 17, "desert": 13, "jungle": 24}
lift = (sum(LEDGE[b] * W[i] for i, b in enumerate(BIO)) * calm).astype(np.float32)
rs = np.random.default_rng(77)
STACK = []
cell_ = {}
for _ in range(60000):   # (the falls keep their own cliffs)
    x, z = rs.uniform(-3500, 3500, 2)
    i, j = int((z + HW) / ST), int((x + HW) / ST)
    b = BIO[biome[i, j]]
    if calm[i, j] < .97 or h[i, j] < 4 or b in ("canyon", "swamp") or rs.random() > {"meadow": .5, "lake": .8, "autumn": .7, "desert": .8, "volcano": .5, "forest": .5, "peaks": .25, "jungle": .8}[b]:
        continue
    ci = (int(x // 130), int(z // 130))
    if any(np.hypot(x - q[0], z - q[1]) < (34 if q[4] > .55 else 118) for u in (-1, 0, 1) for v in (-1, 0, 1) for q in cell_.get((ci[0] + u, ci[1] + v), ())):
        continue
    q = (x, z, rs.uniform(4.5, 12), rs.uniform(9, 29) * (1.3 if b in ("jungle", "desert") else 1), rs.random())
    STACK.append(q)
    cell_.setdefault(ci, []).append(q)
log("stone stacks", len(STACK))
# x, z, which way is upstream, how high, how wide: where every river comes out of the hill
FALLS = []
for r in RIV:
    p, q = np.array(r[1], float), np.array(r[2], float)
    u = (p - q) / np.hypot(*(p - q))
    FALLS.append((round(float(p[0] - u[0] * 6), 1), round(float(p[1] - u[1] * 6), 1), round(float(u[0]), 3), round(float(u[1]), 3), 34., 24. + r[0]))
pado = np.ones_like(X)
for name, x, z, r, y in PADS:
    pado = np.minimum(pado, ss(r * 1.1, r * 1.7 + 8, np.hypot(X - x, Z - z)))
TWINS = [(-765, -800, 122, 205), (-498, -735, 110, 176)]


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
    ax_, az_ = x[0], z[:, 0]
    x0, x1, z0, z1 = ax_[0], ax_[-1], az_[0], az_[-1]
    for sx, sz, r_, H_, _ in STACK:
        if sx < x0 - 26 or sx > x1 + 26 or sz < z0 - 26 or sz > z1 + 26:
            continue
        sl = (slice(max(0, int(np.searchsorted(az_, sz - 26))), int(np.searchsorted(az_, sz + 26))), slice(max(0, int(np.searchsorted(ax_, sx - 26))), int(np.searchsorted(ax_, sx + 26))))
        q_ = np.hypot(x[sl] - sx, z[sl] - sz) + w1[sl] * 5 + w2[sl] * 2.2
        o[sl] += H_ * (.55 * ss(r_ + 1.3, r_ - 1.0, q_) + .45 * ss(r_ * .62 + 1.2, r_ * .62 - 1.0, q_)) * cm_[sl]
    for fx_, fz_, ux, uz, H_, wid in FALLS:      # every river starts under a waterfall
        if fx_ < x0 - 150 or fx_ > x1 + 150 or fz_ < z0 - 150 or fz_ > z1 + 150:
            continue
        a_ = (x - fx_) * ux + (z - fz_) * uz
        b__ = np.abs((x - fx_) * -uz + (z - fz_) * ux)
        bend = b__ ** 2 / 95
        m_ = ss(9, 13.5, a_ + bend + w1 * 3) * ss(wid + 34, wid, b__ + w1 * 9) * ss(92, 34, a_ + w1 * 14)
        o += H_ * m_ * up_(pado) - 2.2 * m_ * ss(3.4, 1.6, b__ + w2) * ss(60, 46, a_)
    if x0 < -350 and x1 > -930 and z0 < -560 and z1 > -960:      # the Split Twins: one mountain that the river cut in half
        rc_ = up_(np.clip(road, 0, 60).astype(np.float32))
        for sx, sz, r_, H_ in TWINS:
            q_ = np.hypot(x - sx, (z - sz) * .86) + w1 * 22 + w2 * 3
            body = np.clip(1 - q_ / r_, 0, 1)
            side = np.abs(x + 630 + (z + 760) * .35 + w1 * 6) - 24
            o += H_ * (np.floor(body * 8 + w1) / 8 * .5 + body * .5).clip(0) ** .8 * ss(0, 5, side) * ss(8, 26, rc_)
    return o


h0_ = h.copy()
h = h + crags(X, Z).astype(np.float32)
log("cliffs")


# ---------------------------------------------------------------- full resolution, one square kilometre at a time
def up_at(a, x, z):
    """a coarse array, smoothly, at a grid of points"""
    def side(v):
        c = np.clip((v + HW) / ST, 0, n - 1.001)
        i = np.floor(c).astype(int)
        f = (c - i).astype(np.float32)
        return i, [((-f + 2) * f - 1) * f / 2, (((3 * f - 5) * f) * f + 2) / 2, ((-3 * f + 4) * f + 1) * f / 2, ((f - 1) * f * f) / 2]
    (i, wi_), (j, wj_) = side(z[:, 0]), side(x[0])
    lo, hi = max(0, j[0] - 1), min(n, j[-1] + 3)
    r = sum(a[np.clip(i + o - 1, 0, n - 1)][:, lo:hi] * wi_[o][:, None] for o in range(4))
    return sum(r[:, np.clip(j + o - 1, 0, n - 1) - lo] * wj_[o][None] for o in range(4)).astype(np.float32)


from concurrent.futures import ThreadPoolExecutor
pool = ThreadPoolExecutor(4)
def blocks(f, size, m):
    """f(row, col, x, z) for every block of a map that has a point every m metres"""
    k = WS // (size * m)
    def one(q):
        i, j = q
        x = (np.arange(size, dtype=np.float32) + j * size) * m - HW
        z = (np.arange(size, dtype=np.float32) + i * size) * m - HW
        f(i, j, *np.meshgrid(x, z))
    list(pool.map(one, [(i, j) for i in range(k) for j in range(k)]))


big = np.zeros((N, N), np.float32)
mesa_ = (np.clip(bi_("canyon") * 1.4 - .2, 0, 1) * calm).astype(np.float32)
slope = (np.hypot(*np.gradient(h)) / ST).astype(np.float32)
rough = (W[1] * .5 + W[2] * .8 + W[3] * 1.0 + W[4] * .6 + W[0] * .18 + W[7] * .4 + W[6] * .3 + W[9] * .5 + W[8] * .06).astype(np.float32)
padk = np.ones_like(X)
for name, x, z, r, y in PADS:
    padk = np.minimum(padk, ss(r * .9, r * 1.6, np.hypot(X - x, Z - z)) if name != "capital" else ss(r * 1.05, r * 1.3, np.hypot(X - x, Z - z)))
damp = (rough * padk * ss(6, 16, rai)).astype(np.float32)


def fine(i, j, x, z):
    u = lambda a: up_at(a, x, z)
    hh = u(h0_)
    if hh.max() < -15.9:
        big[i * 1024:i * 1024 + 1024, j * 1024:j * 1024 + 1024] = -16
        return
    b = hh + crags(x, z, u)
    b = mix(b, terr(b + fbm(40, 361, 3, x, z) * 2.0, 6.5, .72), np.clip(u(mesa_), 0, 1))
    b += fbm(11, 151, 3, x, z) * (.35 + ss(.5, 1.1, u(slope)) * 1.5) * u(damp)
    big[i * 1024:i * 1024 + 1024, j * 1024:j * 1024 + 1024] = np.maximum(b, -16)


blocks(fine, 1024, 1)
log("full resolution")
# ---- the labyrinths: a floor somebody made level, and where the walls stand on it
MAZE = []
def maze(name, seed, H_):
    q = next(p for p in PADS if p[0] == name)
    mr = np.random.default_rng(seed)
    k = 15      # rooms along a side
    g_ = np.zeros((k * 2 + 1, k * 2 + 1), bool)      # True: open
    st_ = [(k // 2, k // 2)]
    g_[k // 2 * 2 + 1, k // 2 * 2 + 1] = True
    seen = {st_[0]}
    while st_:
        a_, b_ = st_[-1]
        o_ = [(a_ + d, b_ + e_) for d, e_ in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= a_ + d < k and 0 <= b_ + e_ < k and (a_ + d, b_ + e_) not in seen]
        if not o_:
            st_.pop()
            continue
        c_ = o_[mr.integers(len(o_))]
        g_[a_ + c_[0] + 1, b_ + c_[1] + 1] = True
        g_[c_[0] * 2 + 1, c_[1] * 2 + 1] = True
        seen.add(c_)
        st_.append(c_)
    for _ in range(26):      # and a few short cuts
        a_, b_ = mr.integers(1, k * 2, 2)
        if (a_ + b_) % 2:
            g_[a_, b_] = True
    m0 = k - 2
    g_[m0:m0 + 5, m0:m0 + 5] = True      # the room in the middle
    g_[0, 1 + 2 * mr.integers(k)] = g_[-1, 1 + 2 * mr.integers(k)] = g_[1 + 2 * mr.integers(k), 0] = True
    W_, C_ = 3, 6      # metres of wall, metres of way
    size = k * C_ + (k + 1) * W_
    edge_ = np.cumsum([0] + [W_ if i % 2 == 0 else C_ for i in range(k * 2 + 1)])
    who = np.searchsorted(edge_, np.arange(size), "right") - 1
    m_ = ~g_[who][:, who]
    x0, z0 = int(q[1] + HW - size // 2), int(q[2] + HW - size // 2)
    y = float(np.median(big[z0:z0 + size, x0:x0 + size]))
    xx, zz = np.meshgrid(np.arange(size) + x0 - HW, np.arange(size) + z0 - HW)
    big[z0 - 6:z0 + size + 6, x0 - 6:x0 + size + 6] = mix(big[z0 - 6:z0 + size + 6, x0 - 6:x0 + size + 6], y, 1.0)
    big[z0:z0 + size, x0:x0 + size] = y      # the walls are built, see lands.gd
    MAZE.append([name, x0 - HW, z0 - HW, W_, C_, y, ["".join("." if v else "#" for v in r) for r in g_]])


for q in (("maze_snow", 71, 9.5), ("maze_sand", 72, 8.5), ("maze_isle", 73, 9.0)):
    maze(*q)


# roads: nothing steeper than a cart can manage. Cut into the hill or banked up beside it, whichever is less
def soft(a, k):
    a = a.astype(np.float32)
    for _ in range(k):
        b = np.pad(a, 1, mode="edge")
        a = (b[1:-1, 1:-1] * 2 + b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:]) / 6
    return a


worst = []
def grade(p, gmax):
    l = np.array(smooth_line(p, 2), float)
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(l, axis=0).T))]
    m = int(s[-1]) + 1
    if m < 4:
        return
    t = np.linspace(0, s[-1], m)
    x, z = np.interp(t, s, l[:, 0]), np.interp(t, s, l[:, 1])
    iz, ix = np.clip(np.rint(z + HW).astype(int), 0, N - 1), np.clip(np.rint(x + HW).astype(int), 0, N - 1)
    at = lambda: big[iz, ix].astype(float)
    raw = at()
    ci, cj = np.clip(iz // ST, 0, n - 1), np.clip(ix // ST, 0, n - 1)
    lw = np.where(rai[ci, cj] < 1, lvl[ci, cj], 0.)
    wet = raw < lw + .9
    dry_ = np.maximum(raw, lw + 1.8)
    dist = np.abs(t[:, None] - t[None]).astype(np.float32)
    y = ((dry_[None] + gmax * dist).min(1) + (dry_[None] - gmax * dist).max(1)) / 2
    pin = np.zeros(m, bool)
    pin[[0, -1]] = True
    for name, qx, qz, r, _ in PADS:
        pin |= np.hypot(x - qx, z - qz) < r * .85
    pin |= wet
    y = np.clip(y, (dry_[pin][None] - gmax * dist[:, pin]).max(1), (dry_[pin][None] + gmax * dist[:, pin]).min(1))
    k = np.ones(9) / 9
    y = np.where(pin, y, np.convolve(np.pad(y, 4, mode="edge"), k, "valid"))
    if np.abs(raw - y)[~wet].max(initial=0) < .4:
        return
    R = 34
    x0, x1, z0, z1 = [int(np.clip(v, 0, N)) for v in (x.min() + HW - R, x.max() + HW + 1 + R, z.min() + HW - R, z.max() + HW + 1 + R)]
    D2 = np.full((z1 - z0, x1 - x0), 1e9, np.float32)
    Y, F = np.zeros_like(D2), np.zeros_like(D2)
    ex, ez = np.arange(x0, x1, dtype=np.float32) - HW, np.arange(z0, z1, dtype=np.float32) - HW
    for i in range(m):
        a0, a1, b0, b1 = max(int(x[i] + HW) - R, x0), min(int(x[i] + HW) + 1 + R, x1), max(int(z[i] + HW) - R, z0), min(int(z[i] + HW) + 1 + R, z1)
        if a1 <= a0 or b1 <= b0:
            continue
        sl = (slice(b0 - z0, b1 - z0), slice(a0 - x0, a1 - x0))
        q = (ex[sl[1]][None] - x[i]) ** 2 + (ez[sl[0]][:, None] - z[i]) ** 2
        c_ = q < D2[sl]
        D2[sl] = np.where(c_, q, D2[sl])
        Y[sl] = np.where(c_, y[i], Y[sl])
        F[sl] = np.where(c_, float(not wet[i]), F[sl])
    d = np.sqrt(D2)
    old = big[z0:z1, x0:x1]
    reach = np.clip(np.abs(old - Y) * .95, 3, R - 5)
    w = ss(1, 0, np.clip((d - 3.4) / reach, 0, 1)) * soft(F, 1)
    big[z0:z1, x0:x1] = (old * (1 - w) + Y * w).astype(np.float32)
    ok_ = ~(wet[1:] | wet[:-1])
    worst.append((round(float(np.abs(np.diff(at()))[ok_].max(initial=0)), 2), round(float(np.abs(raw - y)[~wet].max()), 1), p[0], p[-1]))


for p in PATHS:
    if (LAVA[0] - p[-1][0]) ** 2 + (LAVA[1] - p[-1][1]) ** 2 > 200 ** 2:      # the way up the volcano is meant to be a climb
        grade(p, .50)
log("roads graded, steepest and most moved:", sorted(worst)[-3:], sorted(worst, key=lambda q: q[1])[-3:])
h = big[::ST, ::ST].copy()
for q in FALLS2:      # how it stands with every fall now
    q[4], q[5] = round(q[4], 2), round(q[5], 2)
slope = (np.hypot(*np.gradient(h)) / ST).astype(np.float32)
near_pad = np.full(X.shape, 1e9, np.float32)
for name, x, z, r, y in PADS:
    near_pad = np.minimum(near_pad, np.hypot(X - x, Z - z) - r - (6 if name == "capital" else 0))
# ---------------------------------------------------------------- what is left of those who were here before: on level ground, in sight of a road, never two of a kind next to each other
KITS = ["tower", "gate", "hall", "pillars", "bridgehead", "well", "chapel", "wallrun", "giant", "spiral", "graves", "amphi"]
RUIN, CAMPS = [], []
flat_ = blur(slope, 3.0)
rq = np.random.default_rng(606)
far_ = lambda l, x, z: min([np.hypot(x - q[0], z - q[1]) for q in l] or [1e9])
for _ in range(90000):
    x, z = rq.uniform(-3400, 3400, 2)
    i, j = int((z + HW) / ST), int((x + HW) / ST)
    if h[i, j] < 3 or flat_[i, j] > .22 or near_pad[i, j] < 90 or not 16 < road[i, j] < 190 or rai[i, j] < 30 or rd[i, j] < 24 or (fd_ := far_(RUIN + CAMPS, x, z)) < 270:
        continue
    b = int(biome[i, j])
    if len(CAMPS) * 4 < len(RUIN):
        CAMPS.append([round(x, 1), round(z, 1), b])
    else:
        c_ = [k for k in range(len(KITS)) if all(q[3] != k or np.hypot(x - q[0], z - q[1]) > 900 for q in RUIN)]
        if c_:
            RUIN.append([round(x, 1), round(z, 1), b, int(c_[rq.integers(len(c_))]), round(float(rq.uniform(0, 6.28)), 2)])
for x, z, *_ in RUIN + CAMPS:
    near_pad = np.minimum(near_pad, np.hypot(X - x, Z - z) - 13)
log("ruins", len(RUIN), "camps", len(CAMPS))
# ---------------------------------------------------------------- colours (linear) : ground, grass amount, cliff, lushness
G = {"meadow": (.235, .40, .065), "forest": (.075, .235, .055), "peaks": (.82, .89, 1.0), "volcano": (.115, .080, .078), "canyon": (.72, .36, .16), "lake": (.21, .46, .09), "swamp": (.13, .20, .07), "autumn": (.52, .33, .055), "desert": (.88, .62, .33), "jungle": (.06, .30, .045)}
K = {"meadow": (.43, .40, .37), "forest": (.31, .31, .30), "peaks": (.36, .41, .53), "volcano": (.062, .044, .050), "canyon": (.66, .22, .10), "lake": (.52, .47, .39), "swamp": (.20, .19, .20), "autumn": (.44, .33, .27), "desert": (.74, .42, .22), "jungle": (.27, .30, .24)}
gr = {"meadow": 1., "forest": .85, "peaks": 0., "volcano": 0., "canyon": .10, "lake": .95, "swamp": .85, "autumn": .95, "desert": .0, "jungle": .95}
fe = {"meadow": .12, "forest": .85, "peaks": 0., "volcano": 0., "canyon": .06, "lake": .25, "swamp": .6, "autumn": .35, "desert": 0., "jungle": 1.}
FIELDS = [(-41, 104, 20, 15, .15), (-18, 122, 18, 14, .15), (-3, 168, 18, 13, -.2), (13, 186, 17, 12, -.2), (1031, -1180, 18, 13, .35), (987, -1183, 17, 12, .35)]      # x, z, wide, deep, turned
SMOOTH = [smooth_line(p, 2) for p in PATHS]
L = lambda *v: np.array(v, np.float32)
u8 = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
C2 = WS // 2      # colours: a point every two metres
cmap, kmap = np.zeros((C2, C2, 4), np.uint8), np.zeros((C2, C2, 4), np.uint8)
g0_ = sum(gr[b] * Wc[i] for i, b in enumerate(BIO)).astype(np.float32)
f0_ = sum(fe[b] * Wc[i] for i, b in enumerate(BIO)).astype(np.float32)
c0_ = [sum(G[b][k] * Wc[i] for i, b in enumerate(BIO)).astype(np.float32) for k in range(3)]
k0_ = [sum(K[b][k] * Wc[i] for i, b in enumerate(BIO)).astype(np.float32) for k in range(3)]
rd_, coast__ = np.clip(rd, -50, 400).astype(np.float32), coast.astype(np.float32)
rai__ = np.clip(rai, 0, 60).astype(np.float32)


def paint(i_, j_, X, Z):
    up = lambda a: up_at(a, X, Z)
    sl_ = (slice(i_ * 512, i_ * 512 + 512), slice(j_ * 512, j_ * 512 + 512))
    h = big[i_ * 1024:i_ * 1024 + 1024:2, j_ * 1024:j_ * 1024 + 1024:2]
    if h.max() < -12:
        cmap[sl_] = (200, 158, 97, 0)
        kmap[sl_] = (133, 120, 100, 0)
        return
    W2 = {}
    def wi(b):
        if b not in W2:
            W2[b] = np.clip(up(Wc[BIO.index(b)].astype(np.float32)), 0, 1)
        return W2[b]
    slope, rd, n3, rai_, coast_ = up(globals()["slope"]), up(rd_), up(globals()["n3"]), up(rai__), up(coast__)
    lw_ = np.where(rai_ < 14, lvl[np.clip(((Z + HW) / ST).astype(int), 0, n - 1), np.clip(((X + HW) / ST).astype(int), 0, n - 1)], 0.)
    c, cl = np.dstack([up(a) for a in c0_]), np.dstack([up(a) for a in k0_])
    g, fern = up(g0_), up(f0_)

    def put(col, w, grass=None):
        nonlocal c, g
        w = np.clip(w, 0, 1)
        c = c * (1 - w[..., None]) + L(*col) * w[..., None]
        if grass is not None:
            g = g * (1 - w) + grass * w

    big_n = fbm(90, 161, 4, X, Z)
    fin = fbm(24, 171, 3, X, Z)
    line = ss(62, 92, h + big_n * 34 - slope * 14)                      # snow line in the mountains
    put((.15, .33, .09), wi("peaks") * (1 - line), .8)
    put((.40, .43, .40), wi("peaks") * (1 - line) * ss(.5, .75, slope), .1)
    put((.70, .80, .95), wi("peaks") * line * ss(.05, .35, big_n))
    put((.36, .45, .085), wi("meadow") * ss(-.05, .35, big_n) * .85)
    dry = fbm(150, 371, 3, X, Z)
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
    put((.78, .62, .38), sand * ss(16, 40, rd + 40 * wi("lake") + 60 * ss(2900, 3150, coast_)) * .95, .05)
    px, pz = X + n3 * 9 + fin * 2, Z + fbm(44, 181, 3, X, Z) * 9
    pd = np.full(X.shape, 1e9, np.float32)
    for p in SMOOTH:
        pd = seg_dist(px, pz, p, pd, 70)
    onp = ss(3.4, 1.7, pd + fin * 1.1) * (h > lw_ + .9)
    put((.56, .40, .23), onp * .92 * (1 - wi("peaks") * line * .7), 0.)
    cr = np.hypot(X - CITY[0], Z - CITY[1])
    cx, cz = X - CITY[0], Z - CITY[1]
    street = np.maximum.reduce([ss(4.6, 3.2, np.abs(cr - 57)), ss(4.0, 2.8, np.abs(cr - 73.5)), ss(3.4, 2.4, np.abs(cr - 90.5)), ss(6.2, 4.8, np.minimum(np.abs(cx), np.abs(cz))) * ss(118, 108, cr), ss(45, 43, cr)])
    put((.46, .40, .34), street * .95, 0.)
    put((.30, .36, .10), (1 - street) * ss(100, 97, cr) * .5)
    hb = np.hypot(X - CITY[0], Z - CITY[1] - 128)
    put((.50, .42, .33), ss(28, 25, hb) * .9, .0)
    for fx_, fz_, fw, fd, fr in FIELDS:
        a_, b_ = (X - fx_) * np.cos(fr) - (Z - fz_) * np.sin(fr), (X - fx_) * np.sin(fr) + (Z - fz_) * np.cos(fr)
        put((.24, .135, .07), ss(1.2, -.6, np.maximum(np.abs(a_) - fw / 2, np.abs(b_) - fd / 2)), 0.)
    put((.30, .42, .12), ss(9, 3, rai_) * (h > lw_) * (1 - wi("peaks")) * (1 - wi("desert")) * .6, .95)      # it is always greener by the water
    put((.80, .84, .90), ss(5, 1, rai_) * wi("peaks") * .5, 0.)
    g = np.where(h < lw_ + 1.7, g * ss(.6, 1.7, h - lw_), g) * ss(1.25, .85, slope)
    fern = fern * ss(.12, -.25, fin) * ss(.8, .5, slope) * (1 - onp) * (h > 1)
    c = np.clip(c * (1 + big_n[..., None] * .10), 0, 1)
    cmap[sl_] = np.dstack([u8(c), u8(g)[..., None]])
    kmap[sl_] = np.dstack([u8(np.clip(cl * (1 + big_n[..., None] * .12), 0, 1)), u8(fern)[..., None]])


blocks(paint, 512, 2)
c4 = cmap[::2, ::2]
pd = np.full(X.shape, 1e9, np.float32)
for p in SMOOTH:
    pd = seg_dist(X, Z, p, pd, 60)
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
at = lambda a, x, z: a[np.clip(((z + HW) / ST).astype(int), 0, n - 1), np.clip(((x + HW) / ST).astype(int), 0, n - 1)]
hat = lambda x, z: big[np.clip(np.round(z + HW).astype(int), 0, N - 1), np.clip(np.round(x + HW).astype(int), 0, N - 1)]
rows = []
occ = np.zeros((C2, C2), bool)
def fill(x, z, r):
    i0, i1, j0, j1 = [int(np.clip((v + HW) / 2, 0, C2)) for v in (z - r, z + r + 2, x - r, x + r + 2)]
    a_, b_ = np.meshgrid(np.arange(j0, j1) * 2 - HW - x, np.arange(i0, i1) * 2 - HW - z)
    occ[i0:i1, j0:j1] |= np.hypot(a_, b_) < r
free = lambda x, z: ~occ[np.clip(((z + HW) / 2).astype(int), 0, C2 - 1), np.clip(((x + HW) / 2).astype(int), 0, C2 - 1)]
grid = lambda sp, j: [a.ravel() + rng.uniform(-j, j, a.size) for a in np.meshgrid(np.arange(-3960, 3960, sp), np.arange(-3960, 3960, sp))]
line = ss(62, 92, h + fbm(90, 161, 4) * 34 - slope * 14)
qx, qz = grid(38., 14)  # towering red rocks first
ok = ((at(biome, qx, qz) == 4) | ((at(biome, qx, qz) == 8) & (rng.random(len(qx)) < .25))) & (hat(qx, qz) > 1.5) & (at(near_pad, qx, qz) > 14) & (at(pd, qx, qz) > 12) & (at(slope, qx, qz) < .45) & (at(rd, qx, qz) > 20) & (at(rai, qx, qz) > 16) & (rng.random(len(qx)) < .42)
for x, z in zip(qx[ok], qz[ok]):
    k = KIND.index("redrock_arch" if rng.random() < .06 else rng.choice(["redrock_0", "redrock_1"]))
    rows.append(np.array([[k, x, hat(np.array(x), np.array(z)) - .6, z, rng.uniform(.8, 1.9), rng.uniform(0, 6.28)]]))
    fill(x, z, 8)
steep_near = np.maximum.reduce([np.roll(slope, (a, b), (0, 1)) for a in (-2, 0, 2) for b in (-2, 0, 2)])
qx, qz = grid(10., 4)
sl_ = at(slope, qx, qz)
ok = (at(steep_near, qx, qz) > 1.25) & (sl_ < 1.0) & (at(near_pad, qx, qz) > 8) & (at(pd, qx, qz) > 7) & (hat(qx, qz) > 1) & (at(rai, qx, qz) > 7) & free(qx, qz) & (rng.random(len(qx)) < .30) & (np.hypot(qx - LAVA[0], qz - LAVA[1]) > 80)
for x, z, s_ in zip(qx[ok], qz[ok], sl_[ok]):
    k = rng.choice(["crag_0", "crag_1", "crag_2"], p=[.42, .2, .38])
    s = rng.uniform(.55, 1.45)
    rows.append(np.array([[KIND.index(k), x, hat(np.array(x), np.array(z)) - .5 * s - s_ * .8, z, s, rng.uniform(0, 6.28)]]))
    fill(x, z, 3.2 * s)
log("rocks", len(rows))
sp = 4.6
qx, qz = grid(sp, 1.25)
keep = (hat(qx, qz) > -.8)
qx, qz = qx[keep], qz[keep]
bi, yy, sl = at(biome, qx, qz), hat(qx, qz), at(slope, qx, qz)
grove = at(fbm(75, 191, 3) * .75 + fbm(420, 193, 2) * .55, qx, qz)
base = (at(near_pad, qx, qz) > 3) & (at(pd, qx, qz) > 4.5) & free(qx, qz)
wl_, ra_ = at(lvl, qx, qz), at(rai, qx, qz)
ln = at(line, qx, qz)
u = rng.random(len(qx))
for i, b in enumerate(BIO):
    lst, gs = P[b]
    m = np.where((bi == i) & base)[0]
    acc = np.zeros(len(m))
    dens = np.clip(1 + gs * grove[m] * 3.2, .05, 2.6) * .86
    wd_ = yy[m] - np.where(ra_[m] < 14, wl_[m], 0)      # how far above the nearest water
    for kd, per in lst:
        soft_ = kd in ("bush", "reeds", "bush_dry", "bush_red", "log", "stump", "bones")
        d_ = per * sp * sp / 1e4 * (np.sqrt(dens) if soft_ else dens)
        wetk = kd in ("reeds", "mangrove")
        lo, hi = (-.5, 1.4) if kd == "reeds" else ((-.7, 6) if kd == "mangrove" else (1.3, 900))
        okh = (wd_ > lo) & (wd_ < hi) & (sl[m] < (.85 if kd.startswith(("rock", "ice", "basalt")) else .62))
        if kd == "tree_snow": okh &= ln[m] > .35
        if kd == "tree_pine" and b == "peaks": okh &= ln[m] <= .5
        if b == "volcano": okh &= np.hypot(qx[m] - LAVA[0], qz[m] - LAVA[1]) > 90
        if kd == "reeds": d_ = d_ * 9
        hit = okh & (u[m] >= acc) & (u[m] < acc + d_)
        acc = acc + np.where(okh, d_, 0)
        j = m[hit]
        rows.append(np.stack([np.full(len(j), KIND.index(kd)), qx[j], yy[j] - .12, qz[j], rng.uniform(.78, 1.35, len(j)), rng.uniform(0, 6.28, len(j))], 1))
rows = np.concatenate(rows).astype(np.float32)
# in the order in which somebody walking about needs them: by squares of 64 m
cell = (np.clip((rows[:, 3] + HW) // 64, 0, 127) * 128 + np.clip((rows[:, 1] + HW) // 64, 0, 127)).astype(int)
order = np.argsort(cell, kind="stable")
rows, cell = rows[order], cell[order]
first = np.searchsorted(cell, np.arange(128 * 128 + 1)).astype("<i4")
log("props", len(rows), "most in one square", int(np.diff(first).max()), {k: int((rows[:, 0] == i).sum()) for i, k in enumerate(KIND)})

# ---------------------------------------------------------------- the parchment map
sh = np.gradient(h)
lit = np.clip(.78 + (sh[1] * -.5 + sh[0] * -.7) * .11, .35, 1.25)
c, cl = c4[..., :3] / 255., kmap[::2, ::2, :3] / 255.
pc = c ** (1 / 2.2)
pc = pc * .72 + np.array([.93, .84, .66]) * .28
pc = np.where((slope > .75)[..., None], cl ** (1 / 2.2) * .8 + .12, pc) * lit[..., None]
tr = np.zeros((n, n), np.float32)
isT = np.array([k.startswith(("tree", "birch", "maple", "kapok", "palm", "willow", "mang", "mush", "acacia")) for k in KIND])[rows[:, 0].astype(int)]
tr[np.clip(((rows[isT, 3] + HW) / ST).astype(int), 0, n - 1), np.clip(((rows[isT, 1] + HW) / ST).astype(int), 0, n - 1)] = 1
tr = np.clip(blur(tr, 1.0) * 3, 0, 1)
pc = pc * (1 - tr[..., None] * .38)
dep = ss(-1, -9, h)[..., None]
sea = np.array([.38, .68, .72]) * (1 - dep) + np.array([.22, .45, .62]) * dep
pc = np.where((h < .1)[..., None], sea, pc)
wetr = (rai < 8) & (h < lvl)
pc = np.where(wetr[..., None], np.array([.36, .66, .74]), pc)
edge = (np.abs(h) < .25 + slope * 1.6) & (h > -2)
pc = np.where(edge[..., None], np.array([.25, .19, .16]), pc)
pc = np.where((pd < 4.5)[..., None] & (h > .9)[..., None], pc * .45 + np.array([.93, .80, .55]) * .55, pc)
pc = np.where((dc < LAVA[2] + 4)[..., None], np.array([1., .5, .15]), pc)
rs = np.random.default_rng(9)
def dot(x, z, a, b, col):
    sl = (slice(int((z - b * 2 + HW) / ST), int((z + b * 2 + HW) / ST) + 2), slice(int((x - a * 2 + HW) / ST), int((x + a * 2 + HW) / ST) + 2))
    q = np.maximum(np.abs(X[sl] - x) / a, np.abs(Z[sl] - z) / b)
    pc[sl] = np.where((q < 1.5)[..., None], np.array([.25, .19, .16]), pc[sl])
    pc[sl] = np.where((q < 1)[..., None], np.array(col), pc[sl])
cr = np.hypot(X - CITY[0], Z - CITY[1])
pc[cr < 104] = (.62, .58, .52)
for rr_, cnt in ((44, 11), (72, 18)):
    for k_ in range(cnt):
        t_ = (k_ + .5) / cnt * 2 * np.pi
        if min(abs(np.cos(t_)), abs(np.sin(t_))) * rr_ > 7:
            dot(CITY[0] + np.cos(t_) * rr_, CITY[1] + np.sin(t_) * rr_, 7, 7, [(.80, .36, .26), (.36, .46, .70), (.84, .58, .28)][rs.integers(3)])
pc[np.abs(cr - 98) < 6] = (.86, .82, .76)
dot(CITY[0], CITY[1] - 18, 15, 12, (.93, .90, .82))
for q in PADS:
    if q[0] in ("amberfield", "mossbeck", "oasis", "frosthollow", "saltmarrow", "windwhistle", "village"):
        for k_ in range(5):
            dot(q[1] + np.cos(k_ * 1.26) * 21, q[2] + np.sin(k_ * 1.26) * 21, 7, 7, (.80, .50, .26))
img = u8(pc)


# ---------------------------------------------------------------- writing it all down
def png(path, a, kind=2):
    """every row with whichever filter leaves the least behind"""
    bpp = a.shape[2]
    z = zlib.compressobj(7)
    out = []
    last = np.zeros((1, a.shape[1] * bpp), np.int16)
    for r0 in range(0, a.shape[0], 256):
        q = a[r0:r0 + 256].reshape(-1, a.shape[1] * bpp).astype(np.int16)
        up_ = np.vstack([last, q[:-1]])
        last = q[-1:]
        lf = np.hstack([np.zeros_like(q[:, :bpp]), q[:, :-bpp]])
        ul = np.hstack([np.zeros_like(q[:, :bpp]), up_[:, :-bpp]])
        p = lf + up_ - ul
        pa, pb_, pc_ = np.abs(p - lf), np.abs(p - up_), np.abs(p - ul)
        pae = np.where((pa <= pb_) & (pa <= pc_), lf, np.where(pb_ <= pc_, up_, ul))
        cand = [((q - r) & 255).astype(np.uint8) for r in (0, lf, up_, (lf + up_) >> 1, pae)]
        pick = np.stack([np.abs(k.astype(np.int8).astype(np.int32)).sum(1) for k in cand]).argmin(0)
        out.append(z.compress(b"".join(bytes([pick[i]]) + cand[pick[i]][i].tobytes() for i in range(len(q)))))
    out.append(z.flush())
    ck = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    data = b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", a.shape[1], a.shape[0], 8, kind, 0, 0, 0)) + ck(b"IDAT", b"".join(out)) + ck(b"IEND", b"")
    open(path, "wb").write(data)
    return len(data)


four = lambda a: np.frombuffer(np.ascontiguousarray(a).astype("<f4").tobytes(), np.uint8).reshape(a.shape[0], a.shape[1], 4)      # a number in four bytes: a picture as far as anybody can tell, and the game reads it back in one go
steps_ = np.round(big * 32).astype(np.int32) * 2      # in sixty-fourths of a metre, nothing finer than a thirty-second
sizes = list(ThreadPoolExecutor(3).map(lambda i: png(os.path.join(OUT, "land_%d.tile" % i), four(steps_[i * 1024:i * 1024 + 1024] / 64.0), 6), range(8)))
log("heights", sum(sizes) // 1024, "KB")
m4 = steps_.reshape(n, ST, n, ST)
png(os.path.join(OUT, "far.tile"), four(np.round(m4[:, :2, :, :2].mean((1, 3))) / 64.0), 6)
lw = np.where(rai < 14, np.round(lvl * 64) / 64.0, -999.0)
png(os.path.join(OUT, "level.tile"), four(lw), 6)
t64 = steps_.reshape(128, 64, 128, 64)
span = np.stack([t64.min((1, 3)), t64.max((1, 3))], -1).astype("<i2")
png(os.path.join(OUT, "map.png"), img)
png(os.path.join(OUT, "cmap.png"), cmap, 6)
png(os.path.join(OUT, "kmap.png"), kmap, 6)
for nm, a in (("cmap4", c4), ("span", span), ("biome", biome[::2, ::2].astype(np.uint8)), ("first", first), ("props", rows.astype("<f4"))):
    open(os.path.join(OUT, nm + ".gz"), "wb").write(gzip.compress(np.ascontiguousarray(a).tobytes(), 6))
hy = lambda x, z: round(float(np.median(big[int(z + HW) - 2:int(z + HW) + 2, int(x + HW) - 2:int(x + HW) + 2])), 2)
json.dump({"kinds": KIND, "biomes": BIO, "count": len(rows), "centres": {b: [CEN[b][0][0], CEN[b][0][1]] for b in BIO}, "pads": {q[0]: [q[1], q[2], q[3]] for q in PADS}, "fields": FIELDS, "city": CITY, "lava": LAVA, "pools": [[x, z, r, hy(x, z) + 1.6] for x, z, r in POOLS], "rivers": RIV, "falls": FALLS, "paths": PATHS,
           "lakes": [[round(float(v), 2) for v in q] for q in LK], "rills": RILL, "steps": [[round(float(v), 2) for v in q] for q in FALLS2], "mazes": MAZE, "ruins": RUIN, "kits": KITS, "camps": CAMPS, "isles": ISLES, "snail": SNAIL, "hills": [[round(float(v), 2) for v in q[:4]] for q in sorted(HILLS, key=lambda q: -q[3])[:60]]},
          open(os.path.join(OUT, "land.json"), "w"))
log("saved", {f: os.path.getsize(os.path.join(OUT, f)) // 1024 for f in sorted(os.listdir(OUT)) if not f.startswith("h_")})
