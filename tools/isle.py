"""Grows Wardholm, the walled island south of the mainland, and hangs it under the map: 4 km more of rows, the same 8 km wide.
The mainland is not touched: everything land.py wrote stays as it is, and what this writes comes after it. May be run as often as you like.
Run inside Blender's Python, then tools/wood.py.

How it is laid out: three rings of wall, one inside the other, with a half-round town in front of every gate; a river from north to south
and one from west to east; snow in the north, woods with trees as high as the walls in the west and east, a marsh and a bit of desert in the south."""
import numpy as np, os, gzip, zlib, struct, time, json, sys
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")
T0 = time.time()
log = lambda *a: print("[isle] %.1fs" % (time.time() - T0), *a, flush=True)
HW = 4096.0
Z0 = 4096                          # the first new row
n, ST = 1024, 4                    # worked out every 4 m for x -2048..2048 first, then every metre
XO = -2048
ax = np.arange(n, dtype=np.float32) * ST
X, Z = np.meshgrid(ax + XO, ax + Z0)
CX, CZ = -60.0, 6330.0             # the middle of everything
RING = [(900., 118.), (560., 118.), (250., 80.)]      # how wide the walls are, and the towns in front of them
YW = 4.0                           # the level ground that walls and towns stand on
OFF = 34.0                         # the river keeps so far beside the road
DIRS = [(0, -1), (1, 0), (0, 1), (-1, 0)]             # north, east, south, west
SEA = -16.0


def gn(x, z, seed):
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


def ridged(size, seed, oct=5):
    o, a, w, s = 0, 1, 1, 0
    for i in range(oct):
        q = (1 - np.abs(gn(X / size * 2 ** i + 5 * i, Z / size * 2 ** i + 3 * i, seed + i))) ** 2
        o = o + q * a * w
        w = np.clip(q * 1.4, 0, 1)
        s += a
        a *= .5
    return (o / s).astype(np.float32)


ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
mix = lambda a, b, t: a + (b - a) * t


def line_dist(x, z, pts, near=1e9):
    """how far it is to a broken line"""
    d = np.full(x.shape, near, np.float32)
    for (ax_, az_), (bx, bz) in zip(pts[:-1], pts[1:]):
        vx, vz = bx - ax_, bz - az_
        t = np.clip(((x - ax_) * vx + (z - az_) * vz) / max(vx * vx + vz * vz, 1e-6), 0, 1)
        d = np.minimum(d, np.hypot(x - ax_ - vx * t, z - az_ - vz * t))
    return d


def smooth(p, k=3):
    p = [tuple(map(float, q)) for q in p]
    for _ in range(k):
        o = [p[0]]
        for a, b in zip(p[:-1], p[1:]):
            o += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = o + [p[-1]]
    return p


# ---------------------------------------------------------------- what goes where
rx, rz = X - CX, Z - CZ
rr = np.hypot(rx, rz)
def at_(i, r, side=0.):
    """a place r out along one of the four ways, and so far to the side of it. The side is always the same one: east, or south"""
    d = DIRS[i]
    return (CX + d[0] * r + (side if d[0] == 0 else 0), CZ + d[1] * r + (side if d[1] == 0 else 0))


O = OFF
# the river keeps beside the road wherever there is a gate, and wanders in between
def sway(a, b, by, side_, n_=14):
    """from a to b in one long bend, straight at both ends"""
    o = []
    for k in range(n_ + 1):
        t = k / n_
        q = by * np.sin(np.pi * t) ** 2
        o.append((a[0] + (b[0] - a[0]) * t + (q if side_ == 0 else 0), a[1] + (b[1] - a[1]) * t + (q if side_ == 1 else 0)))
    return o


NS = smooth([(CX + 90, 4470), (CX + 60, 4620), (CX + 130, 4820), (CX + 30, 5040), (CX + O, 5240)], 3) + sway((CX + O, CZ - 880), (CX + O, CZ - 690), 46, 0) + sway((CX + O, CZ - 540), (CX + O, CZ - 345), 52, 0) + sway((CX + O, CZ + 345), (CX + O, CZ + 540), 44, 0) + sway((CX + O, CZ + 690), (CX + O, CZ + 880), 50, 0) + [(CX + O, 7400)] + smooth([(CX + O, 7400), (CX + 90, 7560), (CX + 190, 7700), (CX + 260, 7900), (CX + 300, 8110)], 3)[1:]
WE = smooth([(-1990, CZ - 60), (-1700, CZ + 80), (-1400, CZ - 20), (-1160, CZ + O), (-1080, CZ + O)], 3)
WE += sway((CX - 880, CZ + O), (CX - 690, CZ + O), 50, 1) + sway((CX - 540, CZ + O), (CX - 345, CZ + O), 42, 1) + sway((CX + 345, CZ + O), (CX + 540, CZ + O), 54, 1) + sway((CX + 690, CZ + O), (CX + 880, CZ + O), 46, 1)
WE += [(CX + 1040, CZ + O)] + smooth([(CX + 1040, CZ + O), (1180, CZ + 100), (1420, CZ - 40), (1640, CZ + 90), (1990, CZ + 40)], 3)[1:]
ARMS = [smooth([(CX + 190, 7700), (CX + 60, 7800), (CX + 20, 7960), (CX - 60, 8110)], 3), smooth([(CX + 150, 7640), (CX + 420, 7740), (CX + 560, 7900), (CX + 640, 8080)], 3)]
road_ns = [[(CX - 6, 4700), (CX + 30, 4830), (CX - 50, 5040), (CX, 5240)], [(CX, 5240), (CX, CZ - 66)], [(CX, CZ + 66), (CX, 7420)], [(CX, 7420), (CX - 60, 7560), (CX - 240, 7700), (CX - 420, 7820)]]
road_we = [[(-1560, CZ - 90), (-1420, CZ - 130), (-1240, CZ - 40), (CX - 1040, CZ)], [(CX - 1040, CZ), (CX - 66, CZ)], [(CX + 66, CZ), (CX + 1040, CZ)], [(CX + 1040, CZ), (1180, CZ - 60), (1380, CZ - 150), (1520, CZ - 120)]]
ROADS = [smooth(p, 2) if len(p) > 2 else p for p in road_ns + road_we]
# ---- small places out in the country: name, x, z, how wide, what they are
HAM = []
def ham(name, ring_a, ring_b, a, r, what):
    rad = (ring_a + ring_b) / 2
    HAM.append([name, round(CX + np.cos(np.radians(a)) * rad, 1), round(CZ + np.sin(np.radians(a)) * rad, 1), r, what])


for i, a in enumerate((38, 62, 128, 152, 214, 240, 304, 328)):      # farms between the second wall and the third
    ham("ward_farm%d" % (i + 1), 560, 250 + 30, a, 30 + 4 * (i % 3), "farm")
for i, a in enumerate((28, 58, 122, 152, 208, 236, 302, 330)):      # and beyond it, where nobody lives any more
    ham("lost_farm%d" % (i + 1), 900, 560, a, 30 + 3 * (i % 3), "lost")
HAM += [["wardport", CX - 66, 4816, 62, "port"], ["ruinkeep", -1330.0, 5660.0, 42, "keep"], ["woodcamp", 1120.0, 6790.0, 26, "camp"], ["lookhill", CX - 420, 7560.0, 34, "hill"], ["saltpans", CX - 420, 7820.0, 26, "camp"]]
for q in HAM:
    if q[4] in ("farm", "lost"):      # a lane to the nearest big road
        d = min(range(4), key=lambda k: -(DIRS[k][0] * (q[1] - CX) + DIRS[k][1] * (q[2] - CZ)))
        al = DIRS[d][0] * (q[1] - CX) + DIRS[d][1] * (q[2] - CZ)
        a_, b_ = np.array([q[1], q[2]]), np.array(at_(d, al + 26))
        k_ = np.array([-(b_ - a_)[1], (b_ - a_)[0]]) * (.13 if len(ROADS) % 2 else -.10)
        ROADS.append(smooth([tuple(a_), tuple(a_ * .66 + b_ * .34 + k_), tuple(a_ * .33 + b_ * .67 - k_ * .8), tuple(b_)], 2))
ROADS += [smooth([(CX - 1040 - 60, CZ - 20), (-1290, CZ - 300), (-1330, 5660)], 2), smooth([(1060, CZ - 20), (1160, CZ + 260), (1120, 6790)], 2), smooth([(CX - 60, 7560), (CX - 240, 7540), (CX - 420, 7560)], 2)]
# woods with trees as high as the walls
WOODS = [(-1400., 6010., 300., 330.), (-1310., 6740., 230., 250.), (1290., 6060., 260., 330.), (980., 7330., 210., 170.), (CX - 640, 5570., 105., 85.), (CX + 540, 6960., 95., 90.)]

# ---------------------------------------------------------------- height, coarsely
ang = np.arctan2(rz, rx)
edge = 1700 + 90 * np.cos(ang * 2 + .3) + 110 * np.sin(ang * 3 + 1.1) + fbm(520, 901, 4) * 560 - 90 * np.abs(np.cos(ang)) ** 4 - 130 * np.sin(2 * ang) ** 2
edge = np.minimum(edge, np.minimum(1745 / np.maximum(np.abs(np.sin(ang)), .35), 1830 / np.maximum(np.abs(np.cos(ang)), .35)))
coast = rr - edge                  # below zero: land
wall_d = np.full(X.shape, 1e9, np.float32)      # how far it is to the nearest wall, and into the nearest town
town = np.full(X.shape, 1e9, np.float32)
for R, r in RING:
    wall_d = np.minimum(wall_d, np.abs(rr - R))
    for i in range(4):
        px, pz = at_(i, R)
        q = np.hypot(X - px, Z - pz)
        wall_d = np.minimum(wall_d, np.where(rr > R, np.abs(q - r), 1e9))
        town = np.minimum(town, np.maximum(q - r, R - rr))
town = np.minimum(town, rr - RING[2][0])
ham_d = np.full(X.shape, 1e9, np.float32)
for q in HAM:
    ham_d = np.minimum(ham_d, np.hypot(X - q[1], Z - q[2]) - q[3])
riv = np.minimum(line_dist(X, Z, NS), line_dist(X, Z, WE))
for a in ARMS:
    riv = np.minimum(riv, line_dist(X, Z, a) + 2)
road = np.full(X.shape, 1e9, np.float32)
for p in ROADS:
    road = np.minimum(road, line_dist(X, Z, p))
log("lines")
north = ss(5330, 4990, Z + fbm(260, 911, 3) * 130)
outside = ss(RING[0][0] + 30, RING[0][0] + 260, rr)
desert = ss(.0, .35, 1 - np.hypot((X + 790) / 400, (Z - 7690) / 300) + fbm(150, 921, 3) * .5) * outside * ss(120, 210, np.hypot(X + 480, Z - 7560))
marsh = ss(.0, .35, 1 - np.hypot((X - 360) / 680, (Z - 7800) / 330) + fbm(170, 931, 3) * .5) * outside
wood = np.zeros_like(X)
for x, z, a, b in WOODS:
    wood = np.maximum(wood, ss(.0, .22, 1 - np.hypot((X - x) / a, (Z - z) / b) + fbm(210, 941, 4) * .95))
autumn = ss(.0, .3, 1 - np.hypot((X - 1250) / 480, (Z - 5480) / 330) + fbm(150, 951, 3) * .5) * (1 - north)
h = 8 + fbm(330, 961, 4) * 15 + ss(.05, .5, fbm(420, 971, 3)) * 26 * outside + fbm(70, 981, 3) * 2.2
h = np.maximum(h, 3.2 + fbm(120, 991, 3) * 1.6)
hill = lambda x, z, r, H: H * ss(1, 0, np.hypot(X - x, Z - z) / r)
h += hill(CX - 420, 7560, 190, 34) + hill(-1500, 5520, 300, 45) + hill(-1330, 5660, 120, 20) + hill(1480, 6600, 240, 46) + hill(1180, 5560, 330, 40)
mount = ridged(430, 1001, 5) ** 1.4 * 250 + fbm(150, 1011, 4) * 24 + 8
valley = ss(95, 330, np.minimum(line_dist(X, Z, NS[:34], 1e9), np.hypot(X - CX + 30, Z - 4730) - 30) + fbm(120, 1021, 3) * 50)
h = mix(h, mix(6, np.maximum(mount, 7), valley), north)
h = mix(h, 3.6 + np.maximum(fbm(60, 1031, 3), 0) * 20 * ss(.1, .5, fbm(200, 1041, 2) + .2), desert)
h = mix(h, .45 + fbm(46, 1051, 3) * 1.5, marsh)
h = mix(h, np.clip(h, 5, 40) * .8 + 2, wood)
# the coast: a beach here, a cliff there
cliffy = ss(.05, .3, fbm(300, 1061, 2)) * (1 - marsh) * (1 - desert) * ss(60, 160, ham_d)
land_ = mix(ss(0, -130, coast) ** .8, ss(-2, -16, coast), cliffy)
h = mix(SEA, h, 0) + (np.maximum(h, 2.) + 1.) * land_ * (coast < 0) + (-1. - SEA) * (coast < 0) + np.where(coast >= 0, 15 * ss(115, 0, coast), 0)
# level ground for what stands on it
flat = np.minimum(ss(16, 64, wall_d), ss(0, 46, town))
h = mix(YW, h, flat)
hy = {}
for q in HAM:
    i, j = int((q[2] - Z0) / ST), int((q[1] - XO) / ST)
    y = {"port": 2.6, "hill": 38.}.get(q[4], float(np.clip(np.median(h[i - 4:i + 5, j - 4:j + 5]), 3.5, 60)))
    d = np.hypot(X - q[1], Z - q[2])
    k = ss(q[3], q[3] + (40 if q[4] != "hill" else 120), d)
    h = np.where(coast < -4, mix(y, h, k), h)
    hy[q[0]] = y
# roads: soft ground under them
def blur(a, k):
    for _ in range(k):
        b = np.pad(a, 1, mode="edge")
        a = (b[1:-1, 1:-1] * 2 + b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:]) / 6
    return a


hs_ = np.maximum(blur(h, 40), 2.4)
h = np.where(coast < -20, mix(hs_, h, ss(5, 46, road)), h)
# the middle of the capital: a hill with room for a castle
cas = np.hypot(rx, rz + 14)
h = np.where(rr < 200, np.maximum(h, YW + 13 * ss(74, 46, cas)), h)
# rivers run at the height of the sea, so nothing has to flow downhill: a bank, and then the bed
wide = np.where(rr < RING[0][0] + 160, 8.0, 12.0) + np.where(Z > 7500, 10 * ss(7500, 7900, Z), 0)
bank = mix(np.minimum(h, 1.1 + np.maximum(riv - wide, 0) * .55), h, ss(wide + 6, wide + 40, riv))
bank = np.where(rr < RING[0][0] + 130, h, bank)
h = np.where(h > -1, np.minimum(h, np.maximum(bank, .9)), h)
log("height", float(h.max()))


# ---------------------------------------------------------------- every metre
def up(a, zs=None):
    """a coarse array at every metre, smoothly"""
    N_ = n * ST
    c = np.clip(np.arange(N_, dtype=np.float32) / ST, 0, n - 1.001)
    i = np.floor(c).astype(int)
    f = c - i
    w = [((-f + 2) * f - 1) * f / 2, (((3 * f - 5) * f) * f + 2) / 2, ((-3 * f + 4) * f + 1) * f / 2, ((f - 1) * f * f) / 2]
    a = a.astype(np.float32)
    r = sum(a[np.clip(i + o - 1, 0, n - 1)] * w[o][:, None].astype(np.float32) for o in range(4))
    return sum(r[:, np.clip(i + o - 1, 0, n - 1)] * w[o][None].astype(np.float32) for o in range(4)).astype(np.float32)


M = n * ST
fx = np.arange(M, dtype=np.float32) + XO
fz = np.arange(M, dtype=np.float32) + Z0
big = np.full((M, M), SEA, np.float32)
H1 = up(h)
slope = (np.hypot(*np.gradient(h)) / ST).astype(np.float32)
quiet = np.minimum.reduce([ss(18, 60, wall_d), ss(4, 50, town), ss(8, 40, ham_d), ss(5, 20, road), ss(14, 40, riv)]).astype(np.float32)
Q1, S1 = up(quiet), up(slope)
for z in range(0, M, 512):
    x_, z_ = np.meshgrid(fx, fz[z:z + 512])
    s = slice(z, z + 512)
    a = H1[s] + fbm(11, 1101, 3, x_, z_) * (.30 + ss(.4, 1.1, S1[s]) * 1.6) * Q1[s]
    # the bed of the rivers, with steep sides where a town has walled them in
    d = np.full(x_.shape, 1e9, np.float32)
    for p in [NS, WE] + ARMS:
        x0, x1, zz0, zz1 = min(q[0] for q in p), max(q[0] for q in p), min(q[1] for q in p), max(q[1] for q in p)
        if zz1 < fz[z] - 60 or zz0 > fz[z] + 572:
            continue
        seg = [(a_, b_) for a_, b_ in zip(p[:-1], p[1:]) if min(a_[1], b_[1]) < fz[z] + 572 and max(a_[1], b_[1]) > fz[z] - 60]
        for a_, b_ in seg:
            j0, j1 = int(np.clip(min(a_[0], b_[0]) - 50 - XO, 0, M)), int(np.clip(max(a_[0], b_[0]) + 50 - XO, 0, M))
            d[:, j0:j1] = np.minimum(d[:, j0:j1], line_dist(x_[:, j0:j1], z_[:, j0:j1], [a_, b_]))
    R_ = np.hypot(x_ - CX, z_ - CZ)
    w = np.where(R_ < RING[0][0] + 160, 7.2, 11.) + np.where(z_ > 7500, 10 * ss(7500, 7900, z_), 0) + np.where(R_ < RING[0][0] + 130, 0, fbm(40, 1111, 2, x_, z_) * 4)
    bed = -3.4 * ss(w + .6, w - 2.0, d) + (1 - ss(w + 1.0, w, d)) * 999
    bed = np.where(d < w + .5, -3.4 * ss(w + .5, w - 1.8, d), 999.)
    big[s] = np.where((d < w + .5) & (a > -3.4), np.minimum(a, bed), a)
big = np.clip(big, SEA, 430)
log("every metre", float(big.max()))
hat = lambda x, z: float(big[int(np.clip(round(z - Z0), 0, M - 1)), int(np.clip(round(x - XO), 0, M - 1))])

# ---------------------------------------------------------------- towns: who lives where. Kinds of house: see ward.gd, HOUSE
# [how wide, how deep] of each
HOUSE = {"a": (6, 6), "b": (8, 6), "c": (6, 8), "d": (8, 8), "e": (10, 8), "f": (6, 6), "g": (8, 6), "h": (10, 6), "i": (6, 6), "j": (8, 8), "k": (8, 6), "l": (10, 8)}
LUX = {"m": (8, 8), "n": (10, 8), "o": (8, 6), "p": (6, 6), "q": (12, 8)}
LOW = {"r": (8, 6), "s": (6, 6), "t": (10, 6)}
HURT = {"u": (8, 6), "v": (6, 6), "w": (10, 8), "x": (8, 8)}
rg = np.random.default_rng(5150)
homes = []                         # kind, x, z, turn
TOWNS = []                         # name, middle, which way is out, how wide
taken = np.zeros((M // 2, M // 2), bool)      # every 2 m: something stands here, or will be walked on


def block(x, z, r):
    i0, i1, j0, j1 = [int(np.clip(v / 2, 0, M // 2)) for v in (z - Z0 - r, z - Z0 + r + 2, x - XO - r, x - XO + r + 2)]
    a_, b_ = np.meshgrid(np.arange(j0, j1) * 2 + XO - x, np.arange(i0, i1) * 2 + Z0 - z)
    taken[i0:i1, j0:j1] |= np.hypot(a_, b_) < r


def rect(x, z, ry, w, d, mark=True, grow=0.):
    """the cells under a house. mark: nobody else may build there"""
    w, d = w / 2 + grow, d / 2 + grow
    c, s = np.cos(ry), np.sin(ry)
    u, v = np.meshgrid(np.arange(-w, w + .1, 1.), np.arange(-d, d + .1, 1.))
    xx, zz = x + u * c + v * s, z - u * s + v * c
    i, j = ((zz - Z0) / 2).astype(int), ((xx - XO) / 2).astype(int)
    if mark:
        taken[i, j] = True
        return True
    return not taken[i, j].any()


c2x, c2z = np.meshgrid(np.arange(M // 2) * 2 + XO + 1., np.arange(M // 2) * 2 + Z0 + 1.)
riv2, road2 = np.kron(riv, np.ones((2, 2), np.float32)), np.kron(road, np.ones((2, 2), np.float32))
wal2 = np.kron(wall_d, np.ones((2, 2), np.float32))
rr2 = np.hypot(c2x - CX, c2z - CZ)
taken |= (riv2 < 11) | (wal2 < 12) | (big[::2, ::2] < 1.5)
taken |= (road2 < 5.5)


def put(kinds, x, z, ry, jit=.05):
    k = list(kinds)[rg.integers(len(kinds))]
    w, d = kinds[k]
    a = ry + rg.uniform(-jit, jit)
    if not rect(x, z, a, w + .6, d + .2, False):
        return None
    rect(x, z, a, w, d)
    homes.append([k, round(float(x), 2), round(float(z), 2), round(float(a), 3)])
    return w


SPECIAL = []                       # what there is only one of in a town: [what, x, z, turn, which town]
def half_town(name, i, R, r, kinds, hurt):
    d = np.array(DIRS[i], float)
    s = np.array([-d[1], d[0]])
    if (s[0] + s[1]) < 0:
        s = -s                      # the side the river is on
    c = np.array(at_(i, R))
    TOWNS.append([name, round(c[0] + d[0] * r * .42, 1), round(c[1] + d[1] * r * .42, 1), i, R, r, int(hurt)])
    pos = lambda u, v: c + d * u + s * v
    face = lambda w: float(np.arctan2(w[0], w[1]))      # what looks along +z, turned
    def sp(what, u, v, w, rad):
        p = pos(u, v)
        SPECIAL.append([what, round(p[0], 1), round(p[1], 1), round(face(w), 3), name])
        block(p[0], p[1], rad)
    # a square by the road, a church on it, and the barracks by the inner gate
    if r > 100:
        block(*pos(52, -20), 14)
        sp("church", 66, -38, -d, 15)
        sp("fountain", 50, -17, -d, 4)
        sp("barracks", 24, -64, d, 15)
        sp("tower", 30, 62, -d, 5)
        sp("tower", 84, 16.5, -s, 4)
        sp("market", 38, -17, s, 7)
        for v in (-78, 82):
            sp("crane", 20, v, d, 5)
    else:
        block(*pos(36, -17), 10)
        sp("fountain", 36, -16, -d, 4)
        sp("tower", 46, 17, -s, 4)
    for u in ((26, 62, 92) if r > 100 else (30,)):      # over the water
        p = pos(u, OFF)
        SPECIAL.append(["bridge", round(p[0], 1), round(p[1], 1), round(face(s), 3), name])
        for v in np.arange(6, r, 1.5):
            block(*pos(u, v), 2.8)
    warp = rg.uniform(0, 6.28, 4)
    def bent(u, v):
        return pos(u + 3.2 * np.sin(v / 31 + warp[0]) + 1.5 * np.sin(v / 13 + warp[1]), v + 2.8 * np.sin(u / 27 + warp[2]))
    u = 15.
    while u < r - 12:
        for row, (off, sg) in enumerate(((7.4, -1), (16.6, 1))):      # back to back
            v = -r
            while v < r:
                a, b = bent(u + off, v), bent(u + off, v + 1)
                w_ = 8.0
                if np.hypot(*(a - c)) < r - 15:
                    t = b - a
                    nn = np.array([t[1], -t[0]])
                    if nn @ d < 0:
                        nn = -nn
                    got = put(kinds, a[0], a[1], face(nn * sg))
                    w_ = got if got else 1.6
                v += (w_ + 8) / 2 + .7 if w_ > 2 else 1.6
        u += 24.5


NAMES = [["Northwatch", "Eastholm", "Southfall", "Westmere"], ["Alderwick", "Karrow", "Trothe", "Brackwater"], ["Crownhill", "Silverford", "Kingsgate", "Oldmint"]]
KEYS = [["ward_n1", "ward_e1", "ward_s1", "ward_w1"], ["ward_n2", "ward_e2", "ward_s2", "ward_w2"], ["ward_n3", "ward_e3", "ward_s3", "ward_w3"]]
for k, (R, r) in enumerate(RING):
    for i in range(4):
        lost = k == 0 and i == 2
        pool = HURT | {"a": HOUSE["a"], "g": HOUSE["g"]} if lost else (LUX | {"e": HOUSE["e"]} if k == 2 else HOUSE)
        half_town(KEYS[k][i], i, R, r, pool, lost)
log("towns", len(homes))
# the capital, in rings round its castle
R3 = RING[2][0]
block(CX, CZ - 14, 72)
TOWNS.append(["highward", CX, CZ + 92, 2, R3, R3, 0])
def cap(what, a, r_, out, rad):
    a = np.radians(a)
    x, z = CX + np.cos(a) * r_, CZ + np.sin(a) * r_
    SPECIAL.append([what, round(x, 1), round(z, 1), round(float(np.arctan2(np.cos(a) * out, np.sin(a) * out)), 3), "highward"])
    block(x, z, rad)


SPECIAL.append(["castle", CX, CZ - 14, 0.0, "highward"])
for q in (("church", 232, 150, -1, 19), ("opera", 318, 140, -1, 20), ("church", 130, 168, -1, 16), ("barracks", 155, 195, -1, 17), ("tower", 25, 118, -1, 5), ("tower", 200, 205, -1, 5), ("tower", 290, 198, -1, 5), ("tower", 68, 190, -1, 5), ("tower", 250, 108, -1, 5), ("market", 102, 118, -1, 9), ("market", 195, 128, -1, 9), ("fountain", 107, 100, -1, 9), ("fountain", 214, 112, -1, 9), ("garden", 340, 190, -1, 20), ("garden", 222, 214, -1, 16)):
    cap(*q)
for x, z, t in ((CX, CZ + OFF, 0.), (CX + OFF, CZ, np.pi / 2), (CX + OFF, CZ - 120, np.pi / 2), (CX + OFF, CZ + 120, np.pi / 2), (CX - 120, CZ + OFF, 0.), (CX + 120, CZ + OFF, 0.), (CX - 200, CZ + OFF, 0.), (CX + OFF, CZ + 200, np.pi / 2), (CX + OFF, CZ - 200, np.pi / 2), (CX + 200, CZ + OFF, 0.)):
    SPECIAL.append(["bridge", round(x, 1), round(z, 1), round(float(t), 3), "highward"])
    for q in np.arange(-24, 24, 1.5):
        block(x + np.sin(t) * q, z + np.cos(t) * q, 3.)
for a in (45, 135, 225, 315):      # four more streets
    for q in np.arange(60, 240, 2.):
        b = np.radians(a + 7 * np.sin(q / 40))
        block(CX + np.cos(b) * q, CZ + np.sin(b) * q, 3.4)
r_ = 84.
while r_ < R3 - 14:
    for off, sg in ((7.6, -1), (17., 1)):
        a = 0.
        while a < 2 * np.pi:
            q = r_ + off + 2.6 * np.sin(a * 5 + r_) + 1.6 * np.sin(a * 11 + 2)
            x, z = CX + np.cos(a) * q, CZ + np.sin(a) * q
            if q > R3 - 17:
                break
            got = put(LUX if q < 150 or rg.random() < .25 else HOUSE, x, z, float(np.arctan2(np.cos(a) * sg, np.sin(a) * sg)), .06)
            a += ((got + 8) / 2 + .7 if got else 1.6) / q
    r_ += 25.
log("and the capital", len(homes))
# farms
FIELDS = []                        # x, z, wide, deep, turn, what
for q in HAM:
    if q[4] in ("farm", "lost", "port", "camp"):
        cnt = {"farm": 6, "lost": 5, "port": 11, "camp": 3}[q[4]]
        a0 = rg.uniform(0, 6.28)
        for k in range(cnt * 3):
            a = a0 + k * 2.4
            rad = q[3] * (.50 + .36 * (k % 3) / 2)
            x, z = q[1] + np.cos(a) * rad, q[2] + np.sin(a) * rad
            if sum(1 for o in homes if np.hypot(o[1] - q[1], o[2] - q[2]) < q[3] + 4) >= cnt:
                break
            put({"farm": LOW, "lost": {"u": HURT["u"], "v": HURT["v"], "y": (8, 6), "z": (6, 6)}, "port": {"g": HOUSE["g"], "r": LOW["r"], "k": HOUSE["k"], "i": HOUSE["i"]}, "camp": LOW}[q[4]], x, z, float(np.arctan2(q[1] - x, q[2] - z)), .25)
        block(q[1], q[2], 5)
        if q[4] == "farm" or q[4] == "lost":
            for k in range(60):
                if sum(1 for f in FIELDS if np.hypot(f[0] - q[1], f[1] - q[2]) < 120) >= (6 if q[4] == "farm" else 2):
                    break
                a, rad = rg.uniform(0, 6.28), rg.uniform(q[3] + 14, q[3] + 62)
                x, z, w, d, t = q[1] + np.cos(a) * rad, q[2] + np.sin(a) * rad, rg.uniform(22, 40), rg.uniform(16, 26), rg.uniform(-.4, .4)
                i, j = int((z - Z0) / ST), int((x - XO) / ST)
                if wall_d[i, j] < 34 or town[i, j] < 30 or riv[i, j] < 34 or road[i, j] < 20 or slope[i - 2:i + 3, j - 2:j + 3].max() > .22 or not rect(x, z, t, w, d, False, 2):
                    continue
                rect(x, z, t, w, d, True, 1)
                FIELDS.append([round(float(v), 2) for v in (x, z, w, d, t)] + [["c_wheat", "c_wheat", "c_corn", "c_cabbage", "c_pumpkin"][rg.integers(5)]])
            a = rg.uniform(0, 6.28)
            SPECIAL.append(["mill" if q[4] == "farm" else "oldmill", round(q[1] + np.cos(a) * (q[3] + 4), 1), round(q[2] + np.sin(a) * (q[3] + 4), 1), round(float(-a), 3), q[0]])
            block(SPECIAL[-1][1], SPECIAL[-1][2], 6)
for q in HAM:
    if q[4] in ("keep", "hill"):
        block(q[1], q[2], q[3] * (.9 if q[4] == "keep" else .3))
log("farms", len(homes), "fields", len(FIELDS))

# ---------------------------------------------------------------- colours, every two metres
L = lambda *v: np.array(v, np.float32)
C = M // 2
at2 = lambda a: up(a)[::2, ::2]
h2 = big[::2, ::2]
sl2 = (np.hypot(*np.gradient(h2)) / 2).astype(np.float32)
x2, z2 = np.meshgrid(fx[::2], fz[::2])
n_b, n_f, n_d = fbm(90, 1161, 4, x2, z2), fbm(24, 1171, 3, x2, z2), fbm(150, 1181, 3, x2, z2)
no2, de2, ma2, wo2, au2, ro2, ri2 = at2(north), at2(desert), at2(marsh), at2(wood), at2(autumn), at2(road), at2(riv)
c = np.zeros((C, C, 3), np.float32) + L(.235, .40, .065)
cl = np.zeros((C, C, 3), np.float32) + L(.43, .41, .38)
g = np.full((C, C), 1., np.float32)
fern = np.full((C, C), .15, np.float32)
def put_c(col, w, grass=None):
    global c, g
    w = np.clip(w, 0, 1).astype(np.float32)
    c = c * (1 - w[..., None]) + L(*col) * w[..., None]
    if grass is not None:
        g = g * (1 - w) + grass * w


put_c((.36, .45, .085), ss(-.05, .35, n_b) * .8)
put_c((.47, .44, .12), ss(.16, .34, n_d) * .7)
put_c((.12, .33, .08), ss(.08, .30, -n_d) * .7)
put_c((.075, .22, .05), wo2, .7)
put_c((.14, .12, .055), wo2 * ss(-.05, .3, n_f) * .65, .35)
fern = mix(fern, 1., np.clip(wo2, 0, 1))
put_c((.52, .33, .055), au2, .95)
put_c((.62, .22, .04), au2 * ss(.02, .32, n_b) * .8)
line_ = ss(52, 84, h2 + n_b * 34 - sl2 * 14)
put_c((.15, .33, .09), no2 * (1 - line_), .8)
put_c((.40, .43, .40), no2 * (1 - line_) * ss(.5, .75, sl2), .1)
put_c((.84, .90, 1.0), no2 * line_, 0.)
put_c((.70, .80, .95), no2 * line_ * ss(.05, .35, n_b), 0.)
put_c((.88, .62, .33), de2, 0.)
put_c((.95, .74, .45), de2 * ss(-.1, .3, n_f + n_b) * .7, 0.)
put_c((.15, .23, .07), ma2, .9)
put_c((.20, .13, .07), ma2 * ss(.05, .3, n_f), .25)
cl = mix(cl, L(.36, .41, .53), no2[..., None])
cl = mix(cl, L(.74, .42, .22), de2[..., None])
cl = mix(cl, L(.33, .31, .27), wo2[..., None])
inner = rr2 < RING[0][0] + 130
sand = ss(2.4, 1.3, h2 + n_f * .8) * (1 - ma2 * .8) * np.where(inner, 0, 1)
put_c((.78, .62, .38), sand * .95, .05)
# towns: cobbles in the streets, trodden earth behind the houses
tw = at2(np.minimum(town, 1e3))
put_c((.34, .36, .15), ss(6, -4, tw) * .55, .25)
st = np.zeros((C, C), np.float32)
hm = np.zeros((C, C), np.float32)
for k, x, z, t in homes:
    w, d = (HOUSE | LUX | LOW | HURT | {"y": (8, 6), "z": (6, 6)})[k]
    i0, i1, j0, j1 = [int(np.clip(v / 2, 0, C)) for v in (z - Z0 - 14, z - Z0 + 15, x - XO - 14, x - XO + 15)]
    dx, dz = x2[i0:i1, j0:j1] - x, z2[i0:i1, j0:j1] - z
    u, v = np.abs(dx * np.cos(t) - dz * np.sin(t)) - w / 2, dx * np.sin(t) + dz * np.cos(t)
    hm[i0:i1, j0:j1] = np.maximum(hm[i0:i1, j0:j1], ss(3.4, .6, np.maximum(u, np.abs(v - 1.) - d / 2)))
intown = ss(4, -2, tw)
put_c((.43, .385, .33), np.maximum(hm * .9, ss(6.5, 5., ro2)) * intown, 0.)
put_c((.46, .41, .345), intown * .72 * ss(-.35, .1, n_f), 0.)
put_c((.45, .34, .20), hm * (1 - intown) * .8, .1)
cas2 = np.hypot(x2 - CX, z2 - CZ + 14)
put_c((.47, .44, .39), ss(50, 46, cas2), 0.)
for s_ in SPECIAL:
    if s_[0] in ("fountain", "market"):
        put_c((.50, .45, .38), ss(13, 11, np.hypot(x2 - s_[1], z2 - s_[2])) * intown, 0.)
    if s_[0] == "garden":
        put_c((.22, .42, .08), ss(17, 14, np.hypot(x2 - s_[1], z2 - s_[2])), 1.)
put_c((.56, .40, .23), ss(3.6, 1.8, ro2 + n_f * 1.1) * (1 - intown) * (h2 > .9) * .92, 0.)
lost = ss(40, 0, np.hypot(x2 - at_(2, 940)[0], z2 - at_(2, 940)[1]) - 70)
put_c((.30, .24, .17), lost * ss(-.2, .2, n_f) * .6, .15)
for x, z, w, d, t, what in FIELDS:
    a_, b_ = (x2 - x) * np.cos(t) - (z2 - z) * np.sin(t), (x2 - x) * np.sin(t) + (z2 - z) * np.cos(t)
    put_c((.24, .135, .07), ss(1.2, -.6, np.maximum(np.abs(a_) - w / 2, np.abs(b_) - d / 2)), 0.)
put_c((.30, .42, .12), ss(26, 12, ri2) * (1 - intown) * (1 - de2) * (h2 > .6) * .55, .95)
g = np.where(h2 < 1.7, g * ss(.6, 1.7, h2), g) * ss(1.25, .85, sl2)
fern = fern * ss(.20, -.20, n_f) * ss(.8, .5, sl2) * (1 - ss(6, 3, ro2)) * (h2 > 1) * (1 - intown)
u8 = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
sea = h2 < -12
cm = np.dstack([u8(c * (1 + n_b[..., None] * .10)), u8(g)])
km = np.dstack([u8(cl * (1 + n_b[..., None] * .12)), u8(fern)])
cm[sea] = (200, 158, 97, 0)
km[sea] = (133, 120, 100, 0)
log("coloured")

# ---------------------------------------------------------------- what grows
old = json.load(open(os.path.join(OUT, "land.json")))
KIND = old["kinds"]
for k in ("titanwood_0", "titanwood_1", "c_wheat", "c_corn", "c_cabbage", "c_pumpkin", "fence", "haybale", "willow", "reeds"):
    if k not in KIND:
        KIND.append(k)
rows = []
hv = lambda x, z: big[np.clip(np.round(z - Z0).astype(int), 0, M - 1), np.clip(np.round(x - XO).astype(int), 0, M - 1)]
c4 = lambda a, x, z: a[np.clip(((z - Z0) / ST).astype(int), 0, n - 1), np.clip(((x - XO) / ST).astype(int), 0, n - 1)]
free = lambda x, z: ~taken[np.clip(((z - Z0) / 2).astype(int), 0, C - 1), np.clip(((x - XO) / 2).astype(int), 0, C - 1)]
def add(k, x, z, s, t=None, sink=.12):
    x, z = np.atleast_1d(np.asarray(x, np.float64)), np.atleast_1d(np.asarray(z, np.float64))
    if len(x) == 0:
        return
    s = np.broadcast_to(np.asarray(s, np.float64), x.shape)
    t = rg.uniform(0, 6.28, len(x)) if t is None else np.broadcast_to(t, x.shape)
    rows.append(np.stack([np.full(len(x), KIND.index(k)), x, hv(x, z) - sink, z, s, t], 1))


# the giants among the trees: far enough apart to fly between them
big_t = []
for x in np.arange(XO + 20, 2020, 23.):
    for z in np.arange(Z0 + 20, 8170, 23.):
        px, pz = x + rg.uniform(-7, 7), z + rg.uniform(-7, 7)
        w = float(c4(wood, px, pz))
        if w < .55 or hat(px, pz) < 2 or float(c4(riv, px, pz)) < 24 or float(c4(road, px, pz)) < 11 or float(c4(ham_d, px, pz)) < 9 or float(c4(wall_d, px, pz)) < 26 or float(c4(slope, px, pz)) > .6 or not free(np.array(px), np.array(pz)):
            continue
        big_t.append((px, pz))
big_t = np.array(big_t)
half = rg.random(len(big_t)) < .5
sz = rg.uniform(.78, 1.16, len(big_t))
for k in (0, 1):
    m = half == bool(k)
    add("titanwood_%d" % k, big_t[m, 0], big_t[m, 1], sz[m], None, .9)
for x, z in big_t:
    block(x, z, 5.5)
log("giant trees", len(big_t))
GREEN = {"meadow": [("tree_oak", 6), ("tree_oak2", 5), ("birch", 5), ("tree_blossom", 2.4), ("bush", 12), ("rock_1", 2), ("rock_0", 1.4), ("log", .5), ("stump", .5)],
         "wood": [("bush", 26), ("log", 4), ("stump", 2), ("mushrock", 2), ("rock_2", 4), ("tree_pine", 5), ("birch", 2)],
         "autumn": [("tree_autumn", 20), ("maple", 24), ("birch_gold", 18), ("bush_red", 14), ("rock_2", 4), ("log", 2)],
         "peaks": [("tree_snow", 90), ("tree_pine", 15), ("rock_0", 5), ("rock_2", 5), ("icerock", 5)],
         "desert": [("cactus", 5), ("cactus_b", 5), ("bush_dry", 7), ("rock_1", 3)],
         "marsh": [("mangrove", 14), ("willow", 8), ("reeds", 160), ("bush", 10), ("tree_dead", 4), ("log", 3)],
         "outwood": [("tree_oak", 16), ("tree_oak2", 15), ("tree_tall", 15), ("tree_pine", 12), ("birch", 8), ("bush", 18), ("rock_1", 3), ("log", 2)]}
zone = np.full(X.shape, 0)         # the order of GREEN
zone[(fbm(240, 1201, 3) > .10) & (rr > RING[0][0] + 70)] = 6
zone[autumn > .5] = 2
zone[wood > .4] = 1
zone[north > .5] = 3
zone[desert > .5] = 4
zone[marsh > .5] = 5
sp = 4.6
q = [a.ravel() + rg.uniform(-1.3, 1.3, a.size) for a in np.meshgrid(np.arange(XO + 8, 2040, sp), np.arange(Z0 + 8, 8180, sp))]
yy = hv(q[0], q[1])
keep = (yy > -.7) & free(*q) & (c4(road, *q) > 5) & (c4(wall_d, *q) > 15)
q = [a[keep] for a in q]
yy, zo, sl = hv(*q), c4(zone, *q), c4(slope, *q)
grove = c4(fbm(75, 1211, 3) * .8 + fbm(420, 1213, 2) * .5, *q)
ins = c4(rr, *q) < RING[0][0]
tn = c4(town, *q)
snow = c4(ss(52, 84, h + fbm(90, 1161, 4) * 34 - slope * 14), *q)
u = rg.random(len(q[0]))
for i, b in enumerate(GREEN):
    m = np.where((zo == i) & (tn > 6))[0]
    acc = np.zeros(len(m))
    dens = np.clip(1 + grove[m] * 3.0, .05, 2.4) * np.where(ins[m], .42, .9)
    for kd, per in GREEN[b]:
        lo, hi = (-.5, 1.4) if kd == "reeds" else ((-.6, 6) if kd == "mangrove" else (1.3, 900))
        ok = (yy[m] > lo) & (yy[m] < hi) & (sl[m] < (.85 if "rock" in kd else .62))
        if kd == "tree_snow": ok &= snow[m] > .35
        if kd == "tree_pine" and b == "peaks": ok &= snow[m] <= .5
        d_ = per * sp * sp / 1e4 * dens
        hit = ok & (u[m] >= acc) & (u[m] < acc + d_)
        acc = acc + np.where(ok, d_, 0)
        j = m[hit]
        add(kd, q[0][j], q[1][j], rg.uniform(.85, 1.6 if kd.startswith(("tree", "birch", "maple", "willow", "mang")) else 1.3, len(j)))
m = np.where((tn < -6) & (u < .016))[0]      # a tree in a yard
for k, kd in enumerate(("tree_oak", "birch", "tree_blossom")):
    j = m[k::3]
    add(kd, q[0][j], q[1][j], rg.uniform(.6, .9, len(j)))
for x, z, w, d, t, what in FIELDS:
    step = {"c_wheat": 1.15, "c_corn": 1.5, "c_cabbage": 1.5, "c_pumpkin": 1.9}[what]
    a_, b_ = np.meshgrid(np.arange(-w / 2 + 1.2, w / 2 - .9, 2.0), np.arange(-d / 2 + .8, d / 2 - .5, step))
    a_, b_ = a_.ravel(), b_.ravel()
    k = rg.random(len(a_)) > (.04 if np.hypot(x - CX, z - CZ) < RING[1][0] else .55)
    a_, b_ = a_[k], b_[k]
    add(what, x + a_ * np.cos(t) + b_ * np.sin(t), z - a_ * np.sin(t) + b_ * np.cos(t), rg.uniform(.9, 1.1, len(a_)), t, .02)
rows = np.concatenate(rows).astype(np.float32)
log("plants", len(rows), {k: int((rows[:, 0] == i).sum()) for i, k in enumerate(KIND) if (rows[:, 0] == i).any()})


# ---------------------------------------------------------------- writing it all down, behind what is there
def png(path, a, kind=2):
    bpp = a.shape[2]
    z = zlib.compressobj(7)
    out, last = [], np.zeros((1, a.shape[1] * bpp), np.int16)
    for r0 in range(0, a.shape[0], 256):
        q = a[r0:r0 + 256].reshape(-1, a.shape[1] * bpp).astype(np.int16)
        up_ = np.vstack([last, q[:-1]])
        last = q[-1:]
        lf, ul = np.hstack([np.zeros_like(q[:, :bpp]), q[:, :-bpp]]), np.hstack([np.zeros_like(q[:, :bpp]), up_[:, :-bpp]])
        p = lf + up_ - ul
        pa, pb_, pc_ = np.abs(p - lf), np.abs(p - up_), np.abs(p - ul)
        pae = np.where((pa <= pb_) & (pa <= pc_), lf, np.where(pb_ <= pc_, up_, ul))
        cand = [((q - r) & 255).astype(np.uint8) for r in (0, lf, up_, (lf + up_) >> 1, pae)]
        pick = np.stack([np.abs(k.astype(np.int8).astype(np.int32)).sum(1) for k in cand]).argmin(0)
        out.append(z.compress(b"".join(bytes([pick[i]]) + cand[pick[i]][i].tobytes() for i in range(len(q)))))
    out.append(z.flush())
    ck = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + ck(b"IHDR", struct.pack(">IIBBBBB", a.shape[1], a.shape[0], 8, kind, 0, 0, 0)) + ck(b"IDAT", b"".join(out)) + ck(b"IEND", b""))


def unpng(path):
    """our own pictures, read back"""
    b = open(path, "rb").read()
    w, H_, _, kind = struct.unpack(">IIBB", b[16:26])
    bpp = {2: 3, 6: 4}[kind]
    i, data = 8, b""
    while i < len(b):
        ln, t = struct.unpack(">I4s", b[i:i + 8])
        if t == b"IDAT":
            data += b[i + 8:i + 8 + ln]
        i += 12 + ln
    raw = np.frombuffer(zlib.decompress(data), np.uint8).reshape(H_, 1 + w * bpp)
    out = np.zeros((H_, w * bpp), np.uint8)
    prev = np.zeros(w * bpp, np.uint8)
    for r in range(H_):
        f, l = raw[r, 0], raw[r, 1:]
        if f == 0: q = l.copy()
        elif f == 2: q = l + prev
        elif f == 1: q = np.cumsum(l.reshape(w, bpp), 0, dtype=np.uint8).ravel()
        else:
            q = bytearray(l.tobytes()); pv = prev.tobytes()
            if f == 3:
                for k in range(len(q)):
                    q[k] = (q[k] + (((q[k - bpp] if k >= bpp else 0) + pv[k]) >> 1)) & 255
            else:
                for k in range(len(q)):
                    a, b_, c_ = (q[k - bpp] if k >= bpp else 0), pv[k], (pv[k - bpp] if k >= bpp else 0)
                    p = a + b_ - c_
                    pa, pb, pc = abs(p - a), abs(p - b_), abs(p - c_)
                    q[k] = (q[k] + (a if pa <= pb and pa <= pc else (b_ if pb <= pc else c_))) & 255
            q = np.frombuffer(bytes(q), np.uint8)
        out[r] = prev = q
    return out.reshape(H_, w, bpp)


CACHE = os.path.join(OUT, "..", "build", "main")      # what the mainland looked like, so that it is only ever read once
os.makedirs(CACHE, exist_ok=True)
def first_part(name, rows_):
    f = os.path.join(CACHE, name + ".npy")
    if not os.path.exists(f):
        np.save(f, unpng(os.path.join(OUT, name))[:rows_])
    return np.load(f)


def wide_(a, k, fill):
    """from our 4 km across to the 8 of the world"""
    o = np.empty((a.shape[0], 8192 // k) + a.shape[2:], a.dtype)
    o[:] = fill
    o[:, (XO + 4096) // k:(XO + 4096 + M) // k] = a
    return o


four = lambda a: np.frombuffer(np.ascontiguousarray(a).astype("<f4").tobytes(), np.uint8).reshape(a.shape[0], a.shape[1], 4)
if "look" not in sys.argv:
    st_ = np.round(big * 32).astype(np.int32) * 2
    wst = wide_(st_, 1, int(SEA * 64))
    for i in range(4):
        png(os.path.join(OUT, "land_%d.tile" % (8 + i)), four(wst[i * 1024:i * 1024 + 1024] / 64.0), 6)
    log("heights")
    m4 = wst.reshape(1024, 4, 2048, 4)
    far = four(np.round(m4[:, :2, :, :2].mean((1, 3))) / 64.0)
    png(os.path.join(OUT, "far.tile"), np.vstack([first_part("far.tile", 2048), far]), 6)
    lv = first_part("level.tile", 2048)
    png(os.path.join(OUT, "level.tile"), np.vstack([lv, four(np.full((1024, 2048), -999.0))]), 6)
    rdz = lambda nm, t: np.frombuffer(gzip.open(os.path.join(OUT, nm + ".gz")).read(), t)
    def wr(nm, a):
        open(os.path.join(OUT, nm + ".gz"), "wb").write(gzip.compress(np.ascontiguousarray(a).tobytes(), 6))
    t64 = wst.reshape(64, 64, 128, 64)
    wr("span", np.vstack([rdz("span", "<i2").reshape(-1, 2)[:128 * 128], np.stack([t64.min((1, 3)), t64.max((1, 3))], -1).reshape(-1, 2).astype("<i2")]))
    bio = np.full((n, n), 0, np.uint8)
    for i, b in enumerate(("meadow", "forest", "autumn", "peaks", "desert", "swamp", "forest")):
        bio[zone == i] = old["biomes"].index(b)
    wr("biome", np.vstack([rdz("biome", np.uint8).reshape(-1, 1024)[:1024], wide_(bio[::2, ::2], 8, 5)]))
    log("the rest of it")
    wc, wk = wide_(cm, 2, np.array((200, 158, 97, 0), np.uint8)), wide_(km, 2, np.array((133, 120, 100, 0), np.uint8))
    png(os.path.join(OUT, "cmap.png"), np.vstack([first_part("cmap.png", 4096), wc]), 6)
    png(os.path.join(OUT, "kmap.png"), np.vstack([first_part("kmap.png", 4096), wk]), 6)
    wr("cmap4", np.vstack([rdz("cmap4", np.uint8).reshape(-1, 2048, 4)[:2048], wc[::2, ::2]]))
    log("colours")
    pr = rdz("props", "<f4").reshape(-1, 6)
    wr("props", np.vstack([pr[pr[:, 3] < 4096], rows]))
    old["pads"]["sky10"] = [445, 5825, 11]
    old["isle"] = {"clear": [[445, 5825, 15]], "at": [CX, CZ], "rings": RING, "y": YW, "off": OFF, "towns": TOWNS, "names": NAMES, "homes": homes, "special": SPECIAL, "fields": FIELDS, "woods": WOODS, "ham": [q + [round(hy[q[0]], 2)] for q in HAM], "house": {k: list(v) for k, v in (HOUSE | LUX | LOW | HURT | {"y": (8, 6), "z": (6, 6)}).items()}, "rivers": [[list(map(lambda v: round(float(v), 1), q)) for q in p] for p in [NS, WE]], "ways": [[[round(float(q[0]), 1), round(float(q[1]), 1)] for q in p] for p in ROADS]}
    json.dump(old, open(os.path.join(OUT, "land.json"), "w"))

# ---------------------------------------------------------------- the map, in the same hand as the rest of it
sh = np.gradient(h)
lit = np.clip(.78 + (sh[1] * -.5 + sh[0] * -.7) * .11, .35, 1.25)
pc = (cm[::2, ::2, :3] / 255.) ** (1 / 2.2)
pc = pc * .72 + np.array([.93, .84, .66]) * .28
pc = np.where((slope > .75)[..., None], (km[::2, ::2, :3] / 255.) ** (1 / 2.2) * .8 + .12, pc) * lit[..., None]
tr = np.zeros((n, n), np.float32)
isT = np.array([k.startswith(("tree", "birch", "maple", "willow", "mang", "titan")) for k in KIND])[rows[:, 0].astype(int)]
tr[((rows[isT, 3] - Z0) / ST).astype(int), ((rows[isT, 1] - XO) / ST).astype(int)] = 1
bt = np.array([k.startswith("titan") for k in KIND])[rows[:, 0].astype(int)]
tb = np.zeros((n, n), np.float32)
tb[((rows[bt, 3] - Z0) / ST).astype(int), ((rows[bt, 1] - XO) / ST).astype(int)] = 1
tr = np.clip(np.clip(blur(tr, 1) * 3, 0, 1) + np.clip(blur(tb, 6) * 16, 0, 1) * .8, 0, 1.5)
pc = pc * (1 - tr[..., None] * .38)
h4 = big[::4, ::4]
dep = ss(-1, -9, h4)[..., None]
pc = np.where((h4 < .1)[..., None], np.array([.38, .68, .72]) * (1 - dep) + np.array([.22, .45, .62]) * dep, pc)
pc = np.where(((np.abs(h4) < .25 + slope * 1.6) & (h4 > -2))[..., None], np.array([.25, .19, .16]), pc)
pc = np.where((road < 4.5)[..., None] & (h4 > .9)[..., None], pc * .45 + np.array([.93, .80, .55]) * .55, pc)
for k, x, z, t in homes:
    i, j = int((z - Z0) / ST), int((x - XO) / ST)
    pc[i:i + 2, j:j + 2] = [(.74, .36, .24), (.80, .44, .26), (.66, .30, .24)][(i + j) % 3] if k not in "uvwxyz" else (.45, .38, .34)
pc = np.where((wall_d < 11)[..., None], np.array([.25, .19, .16]), pc)
pc = np.where((wall_d < 7)[..., None], np.array([.93, .89, .78]), pc)
img = u8(pc)
if "look" in sys.argv:
    png(sys.argv[sys.argv.index("look") + 1], img)
else:
    m = first_part("map.png", 2048)
    seac = m[1024 // 4, 5].copy() if False else img[0, 0]
    png(os.path.join(OUT, "map.png"), np.vstack([m, wide_(img, 4, img[0, 0])]))
log("done", {k: sum(1 for q in homes if q[0] == k) for k in sorted({q[0] for q in homes})})
