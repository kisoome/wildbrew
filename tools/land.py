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
k = ss(.025, .21, cn + n3 * .02)
H["canyon"] = 12 + terr(k * 58 + n1 * 5, 11.5, .74) + n3 * 1.2 + ss(.5, .75, fbm(95, 87, 2)) * 26 * k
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
        ("tree", -34, -34, 12, 15.0), ("bosslip", 610, -590, 1, None)]


def pads(h):
    for name, x, z, r, y in PADS:
        if r < 2:
            continue
        d = np.hypot(X - x, Z - z)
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
h = carve(pads(h.astype(np.float32)))
dc = np.hypot(X - LAVA[0], Z - LAVA[1])
h = mix(h, H["volcano"], ss(70, 40, dc))  # keep the crater crisp
for x, z, r in POOLS:
    d = np.hypot(X - x, Z - z) + n3 * 2
    y = float(np.median(h[d < r * 2]))
    h = np.where(d < r * 2.2, mix(y - 3.5 + 4.5 * ss(r * .7, r * 1.25, d), h, ss(r * 1.3, r * 2.2, d)), h)
h = h.astype(np.float32)
log("eroded, range", h.min(), h.max())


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
big = up(h).astype(np.float32)
slope = np.hypot(*np.gradient(h)) / (WS / n)
S = up(slope.astype(np.float32))
detail = fbm(11, 151, 3, FX, FZ)
rough = up((W[1] * .5 + W[2] * .8 + W[3] * 1.0 + W[4] * .6 + W[0] * .18 + W[7] * .4 + W[6] * .3 + W[9] * .5 + W[8] * .06).astype(np.float32))
padk = np.ones_like(X)
for name, x, z, r, y in PADS:
    padk = np.minimum(padk, ss(r * .9, r * 1.6, np.hypot(X - x, Z - z)))
big += detail * (.35 + ss(.5, 1.1, S) * 1.5) * rough * up(padk.astype(np.float32))
big = np.maximum(big, -16)
log("full resolution")

# ---------------------------------------------------------------- colours (linear) : ground, grass amount, cliff, lushness
G = {"meadow": (.20, .42, .05), "forest": (.07, .24, .05), "peaks": (.82, .89, 1.0), "volcano": (.115, .080, .078), "canyon": (.66, .33, .15), "lake": (.21, .46, .09), "swamp": (.13, .20, .07), "autumn": (.52, .33, .055), "desert": (.88, .62, .33), "jungle": (.06, .30, .045)}
K = {"meadow": (.38, .35, .36), "forest": (.25, .25, .27), "peaks": (.33, .38, .52), "volcano": (.062, .044, .050), "canyon": (.62, .20, .11), "lake": (.48, .42, .35), "swamp": (.20, .19, .20), "autumn": (.44, .33, .27), "desert": (.74, .42, .22), "jungle": (.27, .30, .24)}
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
put((.30, .46, .07), wi("meadow") * ss(-.05, .35, big_n) * .8)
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
PATHS = [[(4, 6), (20, 20), (44, 34)], [(4, 6), (-30, 22), (-62, 34)], [(44, 34), (64, -20), (74, -92)], [(44, 34), (130, 60), (210, 90), (330, 40), (460, 40), (620, 60), (780, 10)], [(-62, 34), (-122, 20), (-250, 60), (-330, -60), (-480, -210)],
         [(74, -92), (160, -140), (250, -170), (330, -300), (360, -430)], [(360, -430), (480, -300), (500, -560)], [(500, -560), (560, -590), (600, -610)], [(4, 6), (-10, -60), (-70, -200), (-60, -330), (-40, -560)], [(-40, -560), (-140, -610), (-260, -640)],
         [(44, 34), (50, 140), (20, 300), (10, 430)], [(-250, 60), (-330, 240), (-350, 430), (-470, 560)], [(-250, 60), (-430, 150), (-560, 250), (-700, 170), (-800, 130)], [(210, 90), (330, 220), (450, 300), (560, 330), (560, 440), (520, 520), (690, 600)], [(-70, -200), (-170, -290), (-240, -330)]]
pd = np.full(X.shape, 1e9, np.float32)
px, pz = X + n3 * 9 + fin * 2, Z + fbm(44, 181, 3) * 9
for p in PATHS:
    pd = np.minimum(pd, seg_dist(px, pz, smooth_line(p)))
onp = ss(3.4, 1.7, pd + fin * 1.1) * (h > .9)
put((.56, .40, .23), onp * .92 * (1 - wi("peaks") * line * .7), 0.)
g = np.where(h < 1.7, g * ss(.6, 1.7, h), g) * ss(.95, .6, slope)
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
KIND += ["redrock_0", "redrock_1", "redrock_arch"]
near_pad = np.full(X.shape, 1e9, np.float32)
for name, x, z, r, y in PADS:
    near_pad = np.minimum(near_pad, np.hypot(X - x, Z - z) - r)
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
for r in rows[rows[:, 0] < KIND.index("redrock_0")]:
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
json.dump({"kinds": KIND, "biomes": BIO, "count": len(rows), "centres": {b: CEN[b][:2] for b in BIO}, "pads": {q[0]: [q[1], q[2], q[3]] for q in PADS}, "lava": LAVA, "pools": [[x, z, r, float(np.median(big[int(z) + 1024 - 2:int(z) + 1026, int(x) + 1022:int(x) + 1026])) + 1.6] for x, z, r in POOLS], "rivers": RIV, "paths": PATHS},
          open(os.path.join(OUT, "land.json"), "w"))
log("saved", {f: os.path.getsize(os.path.join(OUT, f)) // 1024 for f in os.listdir(OUT)})
