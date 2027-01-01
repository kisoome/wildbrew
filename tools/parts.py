"""Everything you can put on a person. Same bones as the hero, one file per drawer; the game picks one thing out of each.
Material names: kind.slot<number><layer>. Layers: '' first colour, b second colour, s skin, h hair, r right eye, x as painted."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

TAU = math.tau
P1, P1D = "#9a9a9a", "#666672"   # painted grey: the game dyes them
P2, P2D = "#9a9a9a", "#707078"
SK, SKD = "#f6c9a0", "#e0a47c"
HC, HD = "#e06a2c", "#a83c1c"
SIDES = ((1, "L"), (-1, "R"))


def rig():
    B = {"root": (None, (0, 0, 0)), "hips": ("root", (0, 0, .42)), "chest": ("hips", (0, 0, .56)), "head": ("chest", (0, 0, .77)),
         "hat1": ("head", (0, .03, 1.16)), "hat2": ("hat1", (0, .07, 1.32)), "hat3": ("hat2", (0, .16, 1.42)),
         "cape1": ("chest", (0, .09, .70)), "cape2": ("cape1", (0, .15, .48))}
    for s, n in SIDES:
        B["arm" + n] = ("chest", (.115 * s, 0, .69))
        B["fore" + n] = ("arm" + n, (.215 * s, .005, .58))
        B["hand" + n] = ("fore" + n, (.30 * s, -.01, .48))
        B["leg" + n] = ("hips", (.065 * s, 0, .38))
        B["shin" + n] = ("leg" + n, (.07 * s, 0, .21))
        B["foot" + n] = ("shin" + n, (.072 * s, 0, .07))
    B["mane1"] = ("head", (0, .17, .98))
    B["mane2"] = ("mane1", (0, .20, .72))
    B["tail1"] = ("hips", (0, .09, .43))
    B["tail2"] = ("tail1", (0, .22, .36))
    B["tail3"] = ("tail2", (0, .36, .36))
    for s, n in SIDES:
        B["wing" + n] = ("chest", (.05 * s, .10, .64))
    return B


def head_shape(g):
    g.ell((0, 0, .93), (.172, .158, .168)).ell((0, -.045, .855), (.118, .105, .078), k=.07)
    return g


_f = None


def fy(x, z):
    """where the face is, straight ahead of (x, z)"""
    global _f
    if _f is None:
        _f = head_shape(Group(SK, h=.01, bone="head"))
    lo, hi = -.30, 0.0
    if _f.eval(A(x, 0, z)[None])[0] > 0:
        return -.02
    for _ in range(22):
        m = (lo + hi) / 2
        if _f.eval(A(x, m, z)[None])[0] > 0:
            lo = m
        else:
            hi = m
    return hi


def draw(g, pts, r, off=.0, n=8, **kw):
    """a stroke on the face"""
    q = spline([(a, 0, b) for a, b in pts], n) if len(pts) > 2 else np.array([(a, 0, b) for a, b in pts], np.float32)
    q = [(float(p[0]), fy(float(p[0]), float(p[2])) - off, float(p[2])) for p in q]
    g.tube(q, r, n=len(q) - 1, **kw)
    return g


# ------------------------------------------------------------------ paint: flat on the skin, crisp at the edge, nothing standing up
def line(pts, r, n=10):
    q = spline([(a, 0, b) for a, b in pts], n) if len(pts) > 2 else np.array([(a, 0, b) for a, b in pts], np.float32)
    rr = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, len(r)), r)

    def fn(x, z):
        d = None
        for i in range(len(q) - 1):
            ax, az, bx, bz = q[i][0], q[i][2], q[i + 1][0] - q[i][0], q[i + 1][2] - q[i][2]
            t = np.clip(((x - ax) * bx + (z - az) * bz) / (bx * bx + bz * bz + 1e-12), 0, 1)
            v = np.hypot(x - ax - bx * t, z - az - bz * t) - (rr[i] + (rr[i + 1] - rr[i]) * t)
            d = v if d is None else np.minimum(d, v)
        return d
    m = max(r)
    return fn, (q[:, 0].min() - m, q[:, 2].min() - m), (q[:, 0].max() + m, q[:, 2].max() + m)


def poly(pts):
    """a filled shape without dents"""
    c = np.mean(pts, 0)

    def fn(x, z):
        d = None
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            nx, nz = b[1] - a[1], a[0] - b[0]
            ln = math.hypot(nx, nz)
            sg = -1 if (c[0] - a[0]) * nx + (c[1] - a[1]) * nz > 0 else 1
            v = ((x - a[0]) * nx + (z - a[1]) * nz) / ln * sg
            d = v if d is None else np.maximum(d, v)
        return d
    return fn, tuple(np.min(pts, 0)), tuple(np.max(pts, 0))


def spot(x0, z0, rx, rz=None, top=9., bottom=-9.):
    rz = rz or rx
    fn = lambda x, z: np.maximum(np.maximum((np.hypot((x - x0) / rx, (z - z0) / rz) - 1) * min(rx, rz), z - top), bottom - z)
    return fn, (x0 - rx, max(z0 - rz, bottom)), (x0 + rx, min(z0 + rz, top))


def flip(q):
    f, lo, hi = q
    return (lambda x, z: f(-x, z)), (-hi[0], lo[1]), (-lo[0], hi[1])


_n = None


def face_():
    """the bare head with its nose"""
    global _n
    if _n is None:
        _n = head_shape(Group(SK, h=.01, bone="head")).ell((0, -.163, .888), (.018, .02, .016), k=.02)
    return _n


def paint(kind, shapes, c=P1, lift=.0030, h=.0024, round_=False):
    """round_: x is how far round the head, not how far across, so nothing smears at the temples"""
    _f = face_()
    g = Group(c, h=h, bone="head", kind=kind)
    lo, hi = np.min([q[1] for q in shapes], 0), np.max([q[2] for q in shapes], 0)

    def fn(p):
        x, z = (np.arctan2(p[..., 0], -p[..., 1]) * .165 if round_ else p[..., 0]), p[..., 2]
        d = None
        for q in shapes:
            v = q[0](x, z)
            d = v if d is None else np.minimum(d, v)
        return np.maximum(np.maximum(_f.eval(p) - lift, d), p[..., 1] - (.06 if round_ else -.01)).astype(np.float32)
    if round_:
        return g.add(fn, (-.185, -.180, lo[1]), (.185, .06, hi[1]))
    return g.add(fn, (lo[0], -.192, lo[1]), (hi[0], 0, hi[1]))


def wrap(g, bands, lift):
    """cloth wound tight round the head: (height, half its width, tilt sideways, tilt to the front)"""
    f = face_()

    def fn(p):
        d = None
        for z, w, a, b in bands:
            q = np.abs(p[..., 2] - z - p[..., 0] * a - p[..., 1] * b) - w
            u = f.eval(p) - lift
            m = .005      # a soft edge
            v = np.maximum(q, u) + np.maximum(m - np.abs(q - u), 0) ** 2 / (4 * m)
            d = v if d is None else np.minimum(d, v)
        return d.astype(np.float32)
    zs = [b[0] for b in bands]
    r = max(b[1] + .2 * (abs(b[2]) + abs(b[3])) for b in bands) + .01
    return g.add(fn, (-.20, -.20, min(zs) - r), (.20, .20, max(zs) + r))


# ------------------------------------------------------------------ heads and bodies
def bodies():
    G = []
    # 0: people
    a = head_shape(Group(SK, h=.0095, bone="head", kind="toon.body0s"))
    a.ell((0, -.163, .888), (.018, .02, .016), k=.02).cap((0, .01, .74), (0, .01, .85), .042, bone="chest")
    for s, n in SIDES:
        a.ell((.1 * s, -.112, .868), (.044, .050, .028), (0, 0, 32 * s), col="#f29d84", k=.014, op="p")
        hand(a, s, n)
    G.append(a)
    a = Group(SK, SKD, h=.0105, kind="toon.torso0s", grad=(.42, .72))
    torso(a, -.004)
    G.append(a)
    a = Group(SK, h=.0095, kind="toon.arms0s")
    for s, n in SIDES:
        a.ell((.112 * s, 0, .682), (.050, .046, .044), (0, 30 * s, 0), bone="arm" + n).tube([(.11 * s, 0, .68), (.165 * s, .002, .632), (.215 * s, .005, .58)], [.040, .041, .032], n=5, bone="arm" + n, k=.02)
        a.tube([(.215 * s, .005, .58), (.255 * s, 0, .535), (.300 * s, -.01, .478)], [.034, .035, .026], n=5, bone="fore" + n, k=.02)
    G.append(a)
    a = Group(SK, SKD, h=.0105, kind="toon.legs0s")
    for s, n in SIDES:
        a.cap((.060 * s, 0, .41), (.068 * s, 0, .22), .054, .042, bone="leg" + n).tube([(.068 * s, 0, .22), (.071 * s, .008, .155), (.072 * s, 0, .07)], [.042, .043, .031], n=5, bone="shin" + n, k=.02)
    a.ell((0, 0, .425), (.112, .092, .055), bone="hips", k=.03)
    G.append(a)
    a = Group(SK, SKD, h=.0085, kind="toon.feet0s")
    for s, n in SIDES:
        a.ell((.075 * s, -.02, .036), (.038, .066, .034), bone="foot" + n).cap((.072 * s, .0, .05), (.072 * s, 0, .09), .032, bone="foot" + n, k=.03)
        for i in range(5):
            a.ell((.075 * s + (i - 2) * .0155, -.088 + abs(i - 1.6) * .006, .020), (.0095 if i != (1 if s > 0 else 3) else .0105, .016, .012), bone="foot" + n, k=.006)
    G.append(a)
    # 1: bones
    a = Group("#f6c9a0", "#d09c70", h=.0085, bone="head", kind="toon.body1s", grad=(.78, 1.05))
    a.ell((0, .015, .955), (.170, .165, .150)).ell((0, -.085, .845), (.092, .070, .055), k=.045).ell((0, -.06, .805), (.075, .07, .028), k=.02)
    for s, n in SIDES:
        a.ell((.098 * s, -.10, .868), (.035, .035, .020), (0, 0, 30 * s), k=.02)
        a.ell((.066 * s, -.150, .925), (.046, .060, .046), (0, 12 * s, 0), op="s", k=.012)
        a.ell((.012 * s, -.168, .872), (.011, .03, .020), (0, 14 * s, 0), op="s", k=.006)
    for i in range(7):
        a.cap(((i - 3) * .021, -.158 + abs(i - 3) ** 1.7 * .0035, .846), ((i - 3) * .021, -.156 + abs(i - 3) ** 1.7 * .0035, .800), .0042, op="s", k=.004)
    a.tube([(-.08, -.125, .825), (0, -.165, .820), (.08, -.125, .825)], [.004, .005, .004], n=8, op="s", k=.004)
    a.tube([(0, .02, .72), (0, .02, .85)], [.022, .024], n=1, bone="chest")
    for s, n in SIDES:
        h = "hand" + n
        a.ell((.310 * s, -.012, .462), (.020, .026, .022), bone=h, k=.004)
        for i in range(4):
            y = -.042 + i * .019
            a.cap((.318 * s, y * .8, .448), (.332 * s, y, .418), .0075, .0065, bone=h, k=.003).ell((.333 * s, y, .417), .0085, bone=h, k=.002).cap((.333 * s, y, .415), (.346 * s, y - .004, .385), .0068, .0045, bone=h, k=.002)
        a.cap((.305 * s, -.040, .462), (.300 * s, -.070, .428), .0085, .006, bone=h, k=.004)
    G.append(a)
    a = Group("#120c22", h=.012, bone="head", kind="toon.body1x").ell((0, -.06, .925), (.125, .085, .052)).ell((0, -.10, .870), (.03, .05, .025), k=.02)
    G.append(a)
    a = Group("#f6c9a0", "#d09c70", h=.0085, kind="toon.torso1s", grad=(.42, .72))
    a.tube([(0, .03, .42), (0, .045, .52), (0, .035, .64), (0, .02, .76)], [.022, .020, .020, .020], n=10, bone="chest", k=.006)
    for i in range(7):
        a.ell((0, .047, .45 + i * .042), (.026, .026, .012), bone="chest" if i > 2 else "hips", k=.006)
    for i, z in enumerate((.690, .650, .610, .570)):
        w = (.088, .104, .106, .092)[i]
        for s in (1, -1):
            a.tube([(0, .045, z + .012), (w * .8 * s, .045, z + .008), (w * s, -.012, z - .012), (w * .62 * s, -.074, z - .026), (.012 * s, -.090, z - .018)], [.011, .0125, .0125, .012, .010], n=9, bone="chest", k=.005)
    a.cap((0, -.090, .690), (0, -.088, .555), .013, bone="chest", k=.006)
    a.ell((0, .01, .430), (.092, .062, .040), bone="hips", k=.02).ell((0, -.02, .445), (.055, .05, .030), bone="hips", op="s", k=.02)
    for s, n in SIDES:
        a.tube([(.015 * s, -.075, .715), (.06 * s, -.055, .728), (.115 * s, 0, .712)], [.010, .010, .013], n=5, bone="chest", k=.006)
    G.append(a)
    a = Group("#f6c9a0", "#d09c70", h=.0080, kind="toon.arms1s", grad=(.45, .72))
    for s, n in SIDES:
        a.ell((.118 * s, 0, .690), (.026, .026, .026), bone="arm" + n).cap((.118 * s, 0, .688), (.212 * s, .005, .585), .0150, .0130, bone="arm" + n, k=.008).ell((.215 * s, .005, .58), (.022, .022, .022), bone="arm" + n, k=.006)
        for q in (.009, -.009):
            a.cap((.218 * s, .005 + q, .575), (.300 * s, -.010 + q, .482), .0088, .0088, bone="fore" + n, k=.004)
        a.ell((.300 * s, -.01, .480), (.018, .022, .016), bone="fore" + n, k=.006)
    G.append(a)
    a = Group("#f6c9a0", "#d09c70", h=.0085, kind="toon.legs1s", grad=(.07, .42))
    for s, n in SIDES:
        a.ell((.062 * s, 0, .395), (.026, .026, .026), bone="leg" + n).cap((.062 * s, 0, .39), (.069 * s, 0, .225), .0175, .015, bone="leg" + n, k=.008).ell((.069 * s, -.004, .215), (.027, .029, .024), bone="leg" + n, k=.008)
        a.cap((.066 * s, 0, .205), (.070 * s, 0, .075), .0135, .012, bone="shin" + n, k=.004).cap((.086 * s, .004, .200), (.082 * s, .004, .075), .0075, .0075, bone="shin" + n, k=.004)
    G.append(a)
    a = Group("#f6c9a0", "#d09c70", h=.0080, kind="toon.feet1s", grad=(.0, .08))
    for s, n in SIDES:
        a.ell((.074 * s, .012, .040), (.022, .032, .030), bone="foot" + n)
        for i in range(4):
            a.tube([(.074 * s + (i - 1.5) * .010, -.006, .040), (.074 * s + (i - 1.5) * .0165, -.050, .026), (.074 * s + (i - 1.5) * .019, -.092, .012)], [.010, .0088, .006], n=4, bone="foot" + n, k=.004)
    G.append(a)
    # 2: the wolf. Fur is hair coloured
    a = Group(HC, HD, h=.0105, bone="head", kind="toon.body2h", grad=(.76, 1.05))
    a.ell((0, .01, .945), (.176, .162, .160)).tube([(0, -.09, .895), (0, -.20, .868), (0, -.310, .860)], [.080, .055, .036], n=8, k=.035).ell((0, -.13, .826), (.070, .11, .030), k=.025)
    for s, n in SIDES:
        a.tube([(.020 * s, -.150, .975), (.070 * s, -.155, 1.004), (.135 * s, -.105, 1.018)], [.018, .020, .012], n=6, k=.012)
        for i in range(5):   # cheeks
            z = .97 - i * .045
            a.tube([(.135 * s, -.03, z), (.185 * s, .0, z - .015), (.225 * s, .045, z - .055)], [.050, .040, .005], n=5, k=.016)
    for i in range(17):   # ruff
        t = i * TAU / 17
        a.tube([(math.sin(t) * .10, .02 - math.cos(t) * .085, .80), (math.sin(t) * .150, .02 - math.cos(t) * .125, .745), (math.sin(t) * .165, .02 - math.cos(t) * .145, .665 + .02 * (i % 2))], [.050, .044, .005], n=5, k=.016, bone="chest")
    for i in range(9):   # mane
        a.tube([((i % 3 - 1) * .06, .10 + .012 * i, 1.10 - i * .032), ((i % 3 - 1) * .085, .185, 1.09 - i * .036), ((i % 3 - 1) * .10, .245, 1.00 - i * .040)], [.055, .044, .005], n=5, k=.018)
    for s, n in SIDES:
        h = "hand" + n
        a.ell((.320 * s, -.015, .450), (.044, .048, .052), (0, -35 * s, 0), bone=h, k=.012)
        for i in range(4):
            y = -.054 + i * .026
            a.cap((.336 * s, y, .425), (.356 * s, y - .006, .378), .0185, .015, bone=h, k=.008)
        a.cap((.305 * s, -.055, .460), (.300 * s, -.088, .420), .018, .014, bone=h, k=.01)
    G.append(a)
    a = Group("#f2e2cc", "#d8bfa0", h=.0095, bone="head", kind="toon.body2x").tube([(0, -.150, .828), (0, -.235, .832), (0, -.316, .846)], [.048, .038, .027], n=6)
    G.append(a)
    a = Group("#241a2c", h=.007, bone="head", kind="shiny.body2x").ell((0, -.345, .880), (.030, .022, .022)).tube([(-.047, -.235, .838), (0, -.340, .848), (.047, -.235, .838)], [.004, .006, .004], n=8)
    for s, n in SIDES:
        for i in range(4):
            y = -.054 + i * .026
            a.tube([(.356 * s, y - .006, .380), (.366 * s, y - .014, .354), (.362 * s, y - .026, .334)], [.011, .008, .002], n=4, bone="hand" + n)
        for i in range(3):
            a.tube([(.080 * s + (i - 1) * .030, -.112, .040), (.080 * s + (i - 1) * .032, -.142, .030), (.080 * s + (i - 1) * .032, -.158, .010)], [.011, .009, .002], n=4, bone="foot" + n)
    G.append(a)
    a = Group("#fffaf0", h=.006, bone="head", kind="toon.body2x")
    for s in (1, -1):
        a.cap((.030 * s, -.306, .850), (.031 * s, -.314, .806), .010, .002).cap((.042 * s, -.245, .846), (.044 * s, -.248, .820), .008, .002)
    G.append(a)
    a = Group(HC, HD, h=.0115, kind="toon.torso2h", grad=(.40, .74))
    torso(a, .014)
    for i in range(14):
        x, z = ((i * .37) % 1 - .5) * .15, .70 - (i % 7) * .030
        a.tube([(x, -.080, z), (x * 1.1, -.118, z - .02), (x * 1.1, -.126, z - .055)], [.034, .026, .004], n=4, bone="chest", k=.016)
    G.append(a)
    a = Group(HC, HD, h=.0110, kind="toon.arms2h", grad=(.44, .74))
    for s, n in SIDES:
        a.ell((.120 * s, 0, .690), (.068, .062, .058), (0, 30 * s, 0), bone="arm" + n).tube([(.12 * s, 0, .68), (.17 * s, .002, .635), (.215 * s, .005, .58)], [.055, .056, .044], n=5, bone="arm" + n, k=.02)
        a.tube([(.215 * s, .005, .58), (.258 * s, 0, .53), (.304 * s, -.01, .474)], [.048, .056, .044], n=5, bone="fore" + n, k=.02)
        for i in range(5):
            u = i / 4
            p = (.215 * s + .09 * u * s, .03, .585 - .11 * u)
            a.tube([p, (p[0] + .03 * s, .062, p[2] + .012), (p[0] + .055 * s, .095, p[2] - .018)], [.036, .026, .004], n=4, bone="fore" + n, k=.014)
    G.append(a)
    a = Group(HC, HD, h=.0110, kind="toon.legs2h", grad=(.05, .42))
    for s, n in SIDES:
        a.cap((.063 * s, 0, .41), (.070 * s, 0, .23), .055, .049, bone="leg" + n).tube([(.070 * s, 0, .22), (.074 * s, .026, .15), (.076 * s, .010, .07)], [.049, .043, .038], n=5, bone="shin" + n, k=.02)
        for i in range(3):
            a.tube([(.076 * s, .03, .20 - i * .035), (.082 * s, .072, .19 - i * .035), (.084 * s, .098, .155 - i * .035)], [.034, .024, .004], n=4, bone="shin" + n, k=.014)
    G.append(a)
    a = Group(HC, HD, h=.0105, kind="toon.feet2h", grad=(.0, .08))
    for s, n in SIDES:
        a.ell((.078 * s, -.03, .042), (.050, .078, .040), bone="foot" + n)
        for i in range(3):
            a.ell((.080 * s + (i - 1) * .030, -.096, .034), (.019, .026, .024), bone="foot" + n, k=.008)
    G.append(a)
    # 3: stone, over ordinary skin
    a = Group("#9a9a9a", "#62626e", h=.0110, kind="toon.stone0s")
    for i, (x, y, z, r, b) in enumerate([(.10, .02, 1.055, .062, "head"), (-.06, .06, 1.075, .070, "head"), (.02, .13, 1.03, .062, "head"), (-.14, .02, 1.00, .046, "head"), (.150, .0, .955, .040, "head"),
                                         (.05, .09, .70, .058, "chest"), (-.05, .095, .66, .058, "chest")]):
        a.rock((x, y, z), (r, r, r * .8), i, bone=b, k=.004)
    for s, n in SIDES:
        a.rock((.130 * s, .0, .705), (.062, .058, .044), 11 + s, bone="arm" + n, k=.004).rock((.258 * s, .012, .550), (.044, .042, .050), 14 + s, bone="fore" + n, k=.004).rock((.150 * s, .012, .650), (.044, .044, .040), 17 + s, bone="arm" + n, k=.004)
    G.append(a)
    drum(G)
    return G


def hand(g, s, n):
    h = "hand" + n
    g.ell((.317 * s, -.015, .455), (.030, .036, .042), (0, -35 * s, 0), bone=h, k=.012)
    for i in range(4):
        y = -.042 + i * .019
        g.cap((.330 * s, y, .43), (.345 * s, y - .004, .392 + abs(i - 1.4) * .006), .0125, .0105, bone=h, k=.008)
    g.cap((.305 * s, -.045, .462), (.300 * s, -.068, .428), .013, .011, bone=h, k=.01)


def torso(g, w=0., lo=.40, hi=.755, neck=None, **kw):
    """a body, w thicker than skin"""
    n = .05 if neck is None else neck
    g.lathe((0, 0, 0), [(.112 + w, lo), (.108 + w, .48), (.110 + w, .56)], sq=(1, .84), bone="hips", **kw)
    g.lathe((0, 0, 0), [(.108 + w, .50), (.112 + w, .56), (.120 + w, .635), (.098 + w, .70), (n + w, hi)], sq=(1, .84), bone="chest", k=.03)
    return g


def sleeve(g, w=0., to="long", flare=0., k=.03):
    for s, n in SIDES:
        g.ell((.112 * s, 0, .682), (.052 + w, .048 + w, .046 + w), (0, 30 * s, 0), bone="arm" + n, k=k)
        if to == "cap":
            g.cap((.11 * s, 0, .68), (.150 * s, .002, .645), .044 + w, .046 + w + flare, bone="arm" + n, k=.02)
            continue
        if to == "short":
            g.cap((.11 * s, 0, .68), (.185 * s, .003, .612), .042 + w, .043 + w + flare, bone="arm" + n, k=.02)
            continue
        g.tube([(.11 * s, 0, .68), (.165 * s, .002, .632), (.215 * s, .005, .58)], [.043 + w, .043 + w, .038 + w], n=5, bone="arm" + n, k=.02)
        e = (.300 * s, -.01, .478) if to == "long" else (.255 * s, 0, .535)
        g.tube([(.215 * s, .005, .58), ((.215 * s + e[0]) / 2, .002, (.58 + e[2]) / 2), e], [.038 + w, .038 + w + flare * .5, .034 + w + flare], n=4, bone="fore" + n, k=.02)
        if flare > .02:
            g.ell((e[0] + .018 * s, -.012, e[2] - .024), (.026 + flare, .030 + flare, .030), (0, -38 * s, 0), bone="fore" + n, op="s", k=.01)
    return g


# ------------------------------------------------------------------ faces
def faces():
    G = []
    ink = "#1b1430"

    def eye(n, white=None, iris=(.0235, .034), pup=(.0135, .021), glint=1, lash=None, slit=False, kind="toon", iz=.918, ring=False):
        for s, l in ((1, ""), (-1, "r")):
            if iris:
                a = Group("#2fa39a", "#8ff0d8" if kind == "toon" else "#2fa39a", h=.0055, bone="head", kind=f"{kind if kind != 'toon' else 'paint'}.eyes{n}{l}").ell((.062 * s, -.1505, iz), (iris[0], .0115, iris[1]), (0, 0, 18 * s))
                if ring:
                    for r in (.45, .75):
                        a.torus((.062 * s, -.162, iz), iris[1] * r, .0022, (90, 0, 18 * s), op="s", k=.001)
                G.append(a)
        w, p, g = Group("#ffffff", h=.0065, bone="head", kind=f"paint.eyes{n}x"), Group(ink, h=.0050, bone="head", kind=f"paint.eyes{n}x"), Group("#ffffff", kind=f"glow.eyes{n}x", h=.004, bone="head")
        la = Group("#2a1626", h=.0040, bone="head", kind=f"paint.eyes{n}x")
        for s in (1, -1):
            if white:
                w.ell((.066 * s, -.139, white[2] if len(white) > 2 else .92), (white[0], .018, white[1]), (0, 0, 20 * s))
            if pup:
                p.ell((.061 * s, -.1575, iz + .001), (pup[0], .0075, pup[1]), (0, 0, 18 * s))
            if glint:
                g.ell((.061 * s + .009, -.1655, iz + .014), (.0068, .004, .0085)).ell((.061 * s - .008, -.1645, iz - .012), (.004, .003, .005))
            if glint > 1:
                g.ell((.061 * s + .002, -.1660, iz - .020), (.0075, .003, .0045)).ell((.061 * s - .012, -.1650, iz + .016), (.004, .003, .005))
            for pts, r in (lash or []):
                la.tube([(x * s, y, z) for x, y, z in pts], r, n=7)
        for q in (w, p, g, la):
            for o in q.prims:
                o.k = .0015
            if q.prims:
                G.append(q)
    top = lambda lift=0., out=0.: [(.031, -.153, .950 + lift), (.068, -.153, .968 + lift), (.107, -.126, .943 + lift + out)]
    eye(0, (.036, .045), lash=[(top(), [.003, .0065, .003])])
    sharp = [([(.026, -.158, .932), (.064, -.157, .948), (.115, -.122, .956)], [.005, .0085, .003]), ([(.045, -.155, .892), (.080, -.146, .893), (.100, -.133, .905)], [.0015, .003, .0015])]
    eye(1, (.037, .029), iris=(.0185, .0245), pup=(.0095, .0135), lash=sharp)
    half = [([(.026, -.158, .922), (.066, -.158, .931), (.110, -.126, .922)], [.004, .0095, .003]), ([(.045, -.154, .950), (.075, -.150, .953), (.098, -.135, .946)], [.0015, .0028, .0015])]
    eye(2, (.036, .024, .908), iris=(.0225, .0225), pup=(.0125, .0150), lash=half, iz=.907)
    eye(3, (.037, .031), iris=(.0205, .0275), pup=(.0040, .0235), lash=sharp)
    eye(4, None, None, None, 0, lash=[([(.026, -.158, .912), (.066, -.160, .937), (.106, -.130, .910)], [.0045, .0085, .0045])])
    eye(5, (.037, .036), iris=(.0225, .0290), pup=None, kind="glow", glint=1, lash=[(top(-.008, .006), [.004, .0075, .0035])])
    eye(6, None, None, (.0145, .0220), 1)
    eye(7, (.042, .052), iris=(.0300, .0420), pup=(.0165, .0250), glint=2, lash=[([(.026, -.155, .956), (.068, -.155, .979), (.112, -.122, .950)], [.004, .0095, .005]), ([(.100, -.132, .960), (.118, -.118, .974)], [.004, .001]), ([(.050, -.155, .872), (.085, -.142, .876)], [.002, .003])], iz=.917)
    eye(8, None, None, None, 0, lash=sharp)
    a = Group("#ffffff", h=.0055, bone="head", kind="glow.eyes8")
    b = Group("#ffffff", h=.0055, bone="head", kind="glow.eyes8r")
    a.ell((.066, -.145, .918), (.036, .016, .028), (0, 0, 20))
    b.ell((-.066, -.145, .918), (.036, .016, .028), (0, 0, -20))
    G.extend([a, b])
    eye(9, (.038, .042), iris=(.0340, .0400), pup=(.0055, .0070), ring=True, glint=0, lash=[(top(), [.003, .0075, .003])])
    eye(10, (.044, .050), iris=(.0125, .0155), pup=(.0055, .0070), glint=0, lash=[(top(.006), [.003, .006, .003]), ([(.045, -.155, .872), (.085, -.142, .876)], [.002, .003])])
    a = Group(ink, h=.0050, bone="head", kind="paint.eyes11x")
    for s in (1, -1):
        for q in (1, -1):
            a.cap((.040 * s, -.158, .918 - .024 * q), (.088 * s, -.146, .918 + .024 * q), .0065, k=.0015)
    G.append(a)
    a, b = Group("#2fa39a", kind="glow.eyes12", h=.0075, bone="head"), Group("#2fa39a", kind="glow.eyes12r", h=.0075, bone="head")   # embers in a skull
    a.ell((.066, -.135, .925), (.022, .018, .024))
    b.ell((-.066, -.135, .925), (.022, .018, .024))
    G.extend([a, b])
    a, b, c = Group("#2fa39a", kind="glow.eyes13", h=.0055, bone="head"), Group("#2fa39a", kind="glow.eyes13r", h=.0055, bone="head"), Group("#120c18", h=.005, bone="head", kind="paint.eyes13x")   # a wolf's
    a.ell((.072, -.156, .958), (.030, .014, .019), (0, -20, 28))
    b.ell((-.072, -.156, .958), (.030, .014, .019), (0, 20, -28))
    for s in (1, -1):
        c.ell((.066 * s, -.172, .957), (.0065, .006, .014)).ell((.074 * s, -.146, .958), (.038, .014, .026), (0, -20 * s, 28 * s))
    G.extend([c, a, b])
    grim = [([(.022, -.158, .918), (.062, -.159, .934), (.118, -.120, .944)], [.006, .0115, .004]), ([(.040, -.156, .888), (.078, -.147, .886), (.102, -.132, .897)], [.0015, .0032, .0015]), ([(.048, -.153, .872), (.084, -.142, .874)], [.001, .0022])]
    eye(14, (.036, .023, .911), iris=(.0170, .0195), pup=(.0078, .0098), glint=0, lash=grim, iz=.910)   # has seen things
    eye(15, (.037, .037), iris=(.0290, .0335), pup=(.0062, .0072), glint=0, lash=sharp)   # three commas chasing each other
    a = Group(ink, h=.0038, bone="head", kind="paint.eyes15x")
    for s in (1, -1):
        c18, s18 = math.cos(math.radians(18)), math.sin(math.radians(18))
        at = lambda t, r: (s * .062 + math.cos(t) * r * c18, -.1612 + s * math.cos(t) * r * s18, .918 + math.sin(t) * r * 1.15)
        for i in range(3):
            t = math.radians(90 + 120 * i)
            a.ell(at(t, .0170), (.0062, .0045, .0062), k=.0015).tube([at(t, .0195), at(t + .45, .0225), at(t + .85, .0215)], [.0045, .0032, .0010], n=6, k=.0015)
    G.append(a)
    eye(16, (.037, .046), iris=(.0280, .0370), pup=None, glint=0, lash=[(top(), [.003, .0075, .003])])   # nobody home
    eye(17, (.037, .048), iris=(.0262, .0375), pup=(.0145, .0225), glint=2, lash=[([(.026, -.155, .950), (.068, -.155, .973), (.112, -.122, .946)], [.003, .0090, .005])] + [([(.092 + .009 * i, -.138 + .010 * i, .963 - .008 * i), (.112 + .010 * i, -.126 + .012 * i, .980 - .012 * i)], [.0042, .0008]) for i in range(3)])
    # one colour from lid to lid, and what can be drawn on that
    for n in (19, 20, 21):
        for s, l in ((1, ""), (-1, "r")):
            a = Group("#2fa39a", h=.0050, bone="head", kind=f"paint.eyes{n}{l}").ell((.066 * s, -.1395, .918), (.037, .0185, .043), (0, 0, 20 * s), k=.001)
            G.append(a)
        q = Group(ink, h=.0032, bone="head", kind=f"paint.eyes{n}x")
        for s in (1, -1):
            c20, s20 = math.cos(math.radians(20)), math.sin(math.radians(20))

            def on_(u, v):      # a point on that ball, seen from the front
                y = -.0185 * math.sqrt(max(0, 1 - (u / .037) ** 2 - (v / .043) ** 2)) - .0006
                return (.066 * s + u * c20 - y * s20 * s, -.1395 + u * s20 * s + y * c20, .918 + v)
            if n == 20:   # a spiral
                q.tube([on_(s * math.cos(t) * r * .92, math.sin(t) * r * 1.06) for t, r in ((i * TAU / 14, .0010 + .032 * i / 40) for i in range(41))], [.0026] * 41, n=80, k=.0008)
            if n == 21:   # rings, all the way out
                q.ell(on_(0, 0), (.0042, .0030, .0046), k=.0008)
                for r in (.0135, .0232, .0325):
                    q.tube([on_(math.cos(i * TAU / 24) * r * .94, math.sin(i * TAU / 24) * r * 1.08) for i in range(25)], [.0021] * 25, n=48, k=.0008)
            q.tube([(x * s, y, z) for x, y, z in ((.029, -.152, .948), (.068, -.153, .968), (.107, -.126, .945))], [.003, .0075, .003], n=7, k=.0015)
        G.append(q)
    eye(18, (.036, .040), None, None, 0, lash=sharp)   # white
    for i, s in ((1, 1), (2, -1)):   # one eye shut
        a = Group("#2a1626", h=.0040, bone="head", kind=f"paint.wink{i}x")
        a.tube([(.024 * s, -.157, .916), (.066 * s, -.160, .900), (.110 * s, -.128, .915)], [.0040, .0082, .0040], n=10, k=.0015)
        for x, y, z, dx in ((.050, -.158, .900, -.002), (.074, -.156, .899, .004), (.094, -.143, .905, .009)):
            a.cap((x * s, y, z), ((x + dx) * s, y - .001, z - .013), .0034, .0010, k=.0015)
        G.append(a)
    # brows
    BR = [([(.034, .982), (.070, .999), (.108, .985)], [.006, .0095, .004]), ([(.026, .976), (.066, 1.000), (.116, .988)], [.0100, .0150, .0070]), ([(.036, .986), (.070, 1.002), (.106, .992)], [.0030, .0045, .0020]),
          ([(.024, .966), (.064, .986), (.114, 1.006)], [.0105, .0120, .0040]), ([(.030, 1.004), (.066, 1.000), (.108, .972)], [.0055, .0085, .0040]), None, ([(.030, .990), (.052, 1.000)], [.0095, .0080]),
          ([(.034, 1.000), (.052, 1.008)], [.0110, .0110])]
    for n, q in enumerate(BR):
        if q:
            l = [line(*q, 6)] + ([line([(.070, 1.002), (.110, .986)], [.0085, .0040])] if n == 6 else [])
            G.append(paint(f"paint.brows{n}h", l + [flip(o) for o in l], "#a8431f", .0042))
    # mouths
    M = "#7a2c2c"
    m = lambda n, l, c=M, lift=.0030, h=.0024: G.append(paint(f"paint.mouth{n}x", l, c, lift, h))
    m(0, [line([(-.032, .838), (0, .831), (.032, .838)], [.0022, .0050, .0022])])
    m(1, [line([(-.030, .834), (0, .834), (.030, .834)], [.0022, .0040, .0022])])
    m(2, [line([(-.052, .847), (0, .826), (.052, .847)], [.0040, .0135, .0040])])
    m(2, [line([(-.042, .845), (0, .829), (.042, .845)], [.0016, .0088, .0016])], "#ffffff", .0042)
    m(3, [spot(0, .847, .040, .036, top=.847)])
    m(3, [spot(0, .819, .021, .0105)], "#ff8a8a", .0042)
    m(3, [spot(0, .847, .034, .030, top=.8445, bottom=.8365)], "#ffffff", .0042)
    m(4, [line([(-.032, .826), (0, .837), (.032, .826)], [.0022, .0048, .0022])])
    m(5, [line([(-.036, .842), (-.018, .829), (0, .841)], [.0020, .0036, .0030]), line([(.036, .842), (.018, .829), (0, .841)], [.0020, .0036, .0030])])
    m(6, [line([(-.040, .842), (0, .831), (.040, .842)], [.0022, .0058, .0022])])
    m(6, [poly([(.014, .839), (.027, .841), (.0205, .815)]), poly([(-.014, .839), (-.027, .841), (-.0205, .815)])], "#ffffff", .0044)
    m(7, [line([(-.022, .831), (.010, .833), (.042, .849)], [.0022, .0052, .0022])])
    q = lambda x: .831 + x * x * 3.0
    m(8, [line([(-.055, q(.055)), (0, q(0)), (.055, q(.055))], [.0022, .0026, .0022])] + [line([(x, q(x) - .0095), (x, q(x) + .0095)], [.0021, .0021]) for x in np.linspace(-.048, .048, 7)], "#3a2430", h=.0020)
    m(9, [spot(0, .832, .0125, .0150)])
    # 13: lips, and plenty of them
    def on_face(x, z, out):
        return (x, fy(x, z) - out, z)
    a = Group("#c83a50", "#a82840", h=.0034, bone="head", kind="toon.mouth13")
    a.tube([on_face(x, z, o) for x, z, o in ((-.047, .840, .000), (-.021, .8535, .006), (0, .8475, .0065), (.021, .8535, .006), (.047, .840, .000))], [.0030, .0105, .0090, .0105, .0030], n=22, k=.003)
    G.append(a)
    a = Group("#c83a50", "#a82840", h=.0034, bone="head", kind="toon.mouth13").tube([on_face(x, z, o) for x, z, o in ((-.044, .837, .000), (-.018, .8205, .007), (.018, .8205, .007), (.044, .837, .000))], [.0030, .0135, .0135, .0030], n=22, k=.003)
    G.append(a)
    G.append(Group("#4a1420", h=.0020, bone="head", kind="paint.mouth13x").tube([on_face(x, z, o) for x, z, o in ((-.050, .841, .002), (-.020, .8365, .0145), (0, .8350, .0150), (.020, .8365, .0145), (.050, .841, .002))], [.0016, .0024, .0026, .0024, .0016], n=20))
    G.append(Group("#ffffff", h=.0018, bone="head", kind="paint.mouth13x").tube([on_face(x, z, .0205) for x, z in ((-.018, .8245), (-.010, .8225), (-.004, .8225))], [.0018, .0028, .0016], n=6))
    # 14: shut, with a match in the corner of it
    m(14, [line([(-.034, .836), (0, .832), (.030, .836)], [.0022, .0046, .0026])])
    G.append(Group("#ecd9a8", "#b89a68", h=.0026, bone="head", kind="toon.mouth14x").tube([(.020, fy(.020, .834) + .006, .834), (.058, fy(.020, .834) - .056, .826)], [.0050, .0044], n=2))
    G.append(Group("#e0402a", "#8a1c18", h=.0024, bone="head", kind="toon.mouth14x").ell((.060, fy(.020, .834) - .059, .8256), (.0078, .0084, .0078)))
    m(10, [line([(-.020, .829), (-.006, .838), (.012, .836), (.024, .827)], [.0022, .0050, .0046, .0022])])
    q = lambda x: .834 + x * x * 6.5
    m(11, [line([(-.066, q(.066)), (0, q(0)), (.066, q(.066))], [.0045, .0195, .0045])])
    m(11, [line([(-.058, q(.058)), (0, q(0)), (.058, q(.058))], [.0025, .0150, .0025])], "#ffffff", .0042)
    z = [(x, q(x) + (.0055 if i % 2 else -.0055) * (1 - abs(x) / .075)) for i, x in enumerate(np.linspace(-.056, .056, 15))]
    m(11, [line([a, b], [.0017, .0017]) for a, b in zip(z, z[1:])], M, .0054, .0020)
    # beards 1 and 2, round glasses: the old ones
    from characters import wardrobe
    for q in wardrobe():
        if ".beard" in q.kind:
            q.kind += "h"
            G.append(q)
    # beards 3 to 5
    a = Group("#e8e2da", "#b8b0a8", h=.0085, bone="head", kind="toon.beard3h").tube([(0, -.150, .808), (0, -.160, .785), (0, -.150, .742)], [.026, .024, .004], n=5).ell((0, -.148, .812), (.03, .014, .012), k=.01)
    G.append(a)
    a = Group("#e8e2da", "#b8b0a8", h=.0075, bone="head", kind="toon.beard4h")
    for s in (1, -1):
        a.tube([(.004 * s, -.166, .856), (.040 * s, -.168, .848), (.080 * s, -.158, .852), (.100 * s, -.146, .874)], [.011, .013, .008, .002], n=8)
    G.append(a)
    a = Group("#e8e2da", "#b8b0a8", h=.0050, bone="head", kind="toon.beard6h")   # a thin one
    for s in (1, -1):
        draw(a, [(.006 * s, .858), (.030 * s, .855), (.052 * s, .843)], [.0042, .0050, .0012], .003, n=8)
    G.append(a)
    l = []      # 7: two days without a razor
    for j, z in enumerate((.868, .851, .834, .817, .800, .784)):
        for i in range(-6, 7):
            x = (i + .5 * (j % 2)) * .0195
            if abs(x) > .122 or abs(x) < .052 and .822 < z < .860 or abs(x) < .030 and z > .855 or z > .855 and abs(x) < .075:
                continue
            l.append(line([(x, z + .0045), (x * 1.01, z - .0045)], [.0030, .0016]))
    G.append(paint("paint.beard7h", l, "#e8e2da", .0026, .0026))
    a = Group("#e8e2da", "#b8b0a8", h=.0080, bone="head", kind="toon.beard5h")   # along the jaw
    a.ell((0, -.048, .836), (.126, .108, .076)).ell((0, -.06, .895), (.20, .20, .050), op="s", k=.02).ell((0, -.13, .855), (.052, .08, .030), op="s", k=.01)
    G.append(a)
    # marks. The colour is yours
    K = lambda n, l, two=True, lift=.0030, h=.0024: G.append(paint(f"paint.marks{n}", l + ([flip(o) for o in l] if two else []), P1, lift, h))
    K(1, [line([(.074, .878 - i * .019), (.106, .880 - i * .024), (.142, .888 - i * .031)], [.0020, .0044, .0020]) for i in range(3)])   # whiskers
    K(2, [line(*q) for q in (([(.012, 1.045), (.014, 1.012), (.004, .985)], [.003, .0052, .002]), ([(.034, 1.040), (.044, 1.020), (.064, 1.016)], [.003, .0050, .002]), ([(.030, .884), (.060, .872), (.098, .884)], [.002, .0048, .002]),
                              ([(.150, .900), (.120, .866), (.088, .848)], [.002, .0050, .002]), ([(.142, .868), (.112, .838), (.070, .826)], [.002, .0046, .002]), ([(.006, .905), (.022, .896), (.030, .880)], [.002, .0032, .002]), ([(0, .800), (0, .782)], [.0045, .002]))])   # a king's
    a = Group(P1, h=.0045, bone="head", kind="toon.marks2")
    for s, n in SIDES:
        for u in (.10, .24):
            a.torus((.215 * s + .085 * u * s + .03 * s, .002, .58 - .1 * u - .036), .0345, .0045, (0, -40 * s, 0), bone="fore" + n, k=.002)
        a.torus((.160 * s, .002, .636), .0425, .0045, (0, -43 * s, 0), bone="arm" + n, k=.002)
        a.tube([(.020 * s, -.106, .690), (.050 * s, -.114, .670), (.090 * s, -.092, .690)], [.002, .0050, .002], n=6, bone="chest", k=.002)
        a.tube([(.012 * s, -.110, .640), (.046 * s, -.118, .622), (.092 * s, -.088, .640)], [.002, .0050, .002], n=6, bone="chest", k=.002)
    G.append(a)
    K(3, [line([(.052, 1.026), (.064, .968)], [.0022, .0046]), line([(.080, .878), (.090, .838)], [.0046, .0018])], False)   # a scar down one eye
    K(4, [line([(-.126, .892), (-.076, .842)], [.0046, .0034]), line([(-.124, .844), (-.080, .890)], [.0040, .0034])], False)
    K(5, [spot(x, z, r) for x, z, r in ((.050, .880, .0040), (.068, .870, .0034), (.087, .881, .0042), (.060, .857, .0034), (.079, .856, .0040), (.102, .867, .0036))])   # freckles
    K(6, [line([(x, .882), (x * 1.04, .882 - l * .6), (x * 1.02, .882 - l)], [.0052, .0042, .0010]) for x, l in ((.036, .036), (.058, .056), (.082, .060), (.106, .040))] + [line([(.026, .884), (.066, .874), (.118, .888)], [.002, .0052, .002])])   # torn lines under the eyes
    K(7, [line([(-.120, .884), (-.05, .884), (0, .889), (.05, .884), (.120, .884)], [.002, .0075, .0095, .0075, .002], 16)], False)   # one stripe across the nose
    K(8, [poly([(.074, .884), (.112, .888), (.092, .830)])])   # triangles
    K(9, [poly([(0, 1.036), (.0135, 1.012), (0, .988), (-.0135, 1.012)])], False)   # a diamond
    K(10, [line([(.062, .880), (.066, .850), (.074, .816)], [.0050, .0072, .0015])])   # tears
    G.append(paint("paint.marks11", [line([(-.262, .914), (0, .920), (.262, .914)], [.023, .023, .023], 4)], P1, .0026, .0032, True))   # painted band, behind the eyes
    q = spline([(-.142, 0, .884), (-.070, 0, .868), (0, 0, .886), (.070, 0, .868), (.142, 0, .884)], 14)   # stitches from cheek to cheek
    l = [line([(-.142, .884), (-.070, .868), (0, .886), (.070, .868), (.142, .884)], [.0024] * 3, 20)]
    for i in range(1, 14):
        t = q[i + 1] - q[i - 1]
        t /= np.linalg.norm(t)
        l.append(line([(q[i][0] - t[2] * .0105, q[i][2] + t[0] * .0105), (q[i][0] + t[2] * .0105, q[i][2] - t[0] * .0105)], [.0021, .0021]))
    K(12, l, False, h=.0021)
    K(18, [line([(.027, .893), (.050, .872), (.076, .848), (.093, .824)], [.0026, .0052, .0048, .0010])])   # from the inner corners of the eyes, down over the cheeks
    fl = [line([(.232 - i * .003, .835 + i * .034), (.196 - i * .008, .846 + i * .040), (.158 - i * .004, .858 + i * .046)], [.0105, .0080, .0008]) for i in range(4)]
    G.append(paint("paint.marks13", fl + [flip(o) for o in fl], P1, .0040, .0030, True))   # flames up the temples
    l = []
    for i in range(5):   # a star on the cheek
        t = math.radians(90 + 72 * i)
        l.append(poly([(.100 + math.cos(t) * .024, .862 + math.sin(t) * .024), (.100 + math.cos(t + .628) * .0095, .862 + math.sin(t + .628) * .0095), (.100, .862), (.100 + math.cos(t - .628) * .0095, .862 + math.sin(t - .628) * .0095)]))
    K(14, l, False)
    K(15, [line([(-.028, 1.018), (0, 1.034), (.028, 1.018)], [.0018, .0034, .0018]), line([(-.028, 1.018), (0, 1.003), (.028, 1.018)], [.0018, .0026, .0018]), spot(0, 1.018, .0085, .0105)], False)   # a third eye
    K(16, [line([(-.078, .896), (-.02, .908), (.030, .903), (.072, .890)], [.0018, .0052, .0046, .0016])], False)   # a scar across the nose
    K(17, [line([(.050, 1.050), (.062, .960), (.066, .900), (.076, .812)], [.0012, .0044, .0044, .0012])], False)   # a long one down an eye
    # what goes over a face
    F = lambda n, l="", c=P1, c2=None, h=.0060, kind="toon": G.append(Group(c, c2, h=h, bone="head", kind=f"{kind}.mask{n}{l}")) or G[-1]
    for n in (1, 2):   # glasses, round and square
        a = F(n, kind="shiny", h=.0036)
        for s in (1, -1):
            f = lambda x: -.176 + max(0, x - .03) * .34
            if n == 1:
                l = [(.066 + math.cos(t) * .044, .916 + math.sin(t) * .044) for t in np.linspace(0, TAU, 25)]
            else:
                l = [(.022, .944), (.108, .946), (.103, .888), (.029, .886), (.022, .944)]
            for p, q in zip(l, l[1:]):
                a.cap((p[0] * s, f(p[0]), p[1]), (q[0] * s, f(q[0]), q[1]), .0050, k=.001)
            a.tube([(.108 * s, f(.108), .930), (.150 * s, -.105, .934), (.180 * s, -.030, .936), (.184 * s, .015, .930)], [.0046] * 4, n=8, k=.001)
        a.tube([(-.024, -.178, .926), (0, -.184, .932), (.024, -.178, .926)], [.0046] * 3, n=5, k=.001)
    a = F(3, kind="shiny", h=.0042)   # round and black
    for s in (1, -1):
        a.ell((.066 * s, -.163, .916), (.046, .013, .044), (0, 0, 17 * s), k=.001).tube([(.106 * s, -.150, .930), (.150 * s, -.105, .934), (.180 * s, -.030, .936), (.184 * s, .015, .930)], [.0046] * 4, n=8, k=.001)
    a.tube([(-.026, -.172, .926), (0, -.180, .932), (.026, -.172, .926)], [.0048] * 3, n=5, k=.001)
    a = F(4, h=.0085, c2=P1D)   # blindfold
    wrap(a, [(.927, .043, 0, 0)], .013)
    a.tube([(.02, .165, .93), (.05, .205, .90), (.06, .215, .82)], [.020, .020, .012], n=6, flat=(1, 1.8, 1), k=.01).tube([(-.01, .165, .93), (-.04, .205, .90), (-.05, .220, .79)], [.020, .020, .012], n=6, flat=(1, 1.8, 1), k=.01)
    a = F(5, h=.0065)   # eyepatch
    a.ell((.066, -.156, .915), (.043, .021, .044), (0, 0, 18), k=.004)
    wrap(a, [(.950, .0065, -.44, -.05)], .0065)
    a = F(6, h=.0085, c2=P1D)   # cloth over nose and mouth
    a.ell((0, -.004, .930), (.180, .166, .176)).ell((0, -.049, .853), (.126, .114, .085), k=.07).ell((0, -.160, .885), (.026, .024, .024), k=.02).box((0, 0, 1.05), (.3, .3, .150), .01, op="s", k=.01).box((0, .20, .86), (.3, .16, .2), .01, op="s", k=.01)
    a = F(7, c="#fff8ec", c2="#e8dcc8", l="x", h=.0080)   # fox, worn on the side
    fx = lambda x, y, z: (.092 + x * .72 - y * .60, -.070 + x * .62 + y * .72, 1.055 + z)
    a.ell(fx(0, -.05, 0), (.080, .034, .078), (12, 0, 40)).ell(fx(0, -.085, -.035), (.034, .040, .026), (0, 0, 40), k=.03)
    for s in (1, -1):
        a.cap(fx(.045 * s, -.05, .05), fx(.062 * s, -.045, .118), .026, .004, k=.01)
    b = F(7, h=.0050)
    for s in (1, -1):
        b.ell(fx(.030 * s, -.087, .010), (.020, .008, .008), (0, -24 * s, 40)).cap(fx(.047 * s, -.074, .062), fx(.059 * s, -.066, .100), .010, .002)
        b.cap(fx(.030 * s, -.094, -.030), fx(.055 * s, -.074, -.018), .004, .002)
    b.ell(fx(0, -.128, -.034), (.011, .009, .009))
    a = F(8, c2=P1D, h=.0080)   # a demon's jaw
    a.ell((0, -.049, .848), (.128, .118, .080)).box((0, 0, 1.03), (.3, .3, .155), .01, op="s", k=.012).box((0, .20, .86), (.3, .17, .2), .01, op="s", k=.01)
    b = F(8, "x", "#fffaf0", h=.0060)
    for i in range(6):
        x = (i - 2.5) * .026
        b.cap((x, -.165 + abs(x) * .32, .836), (x, -.172 + abs(x) * .32, .862 if i in (0, 5) else .850), .010, .0015)
    a = F(9, kind="shiny", h=.0036).torus((.066, -.168, .918), .043, .0052, (90, 0, 18), k=.001).tube([(.108, -.150, .905), (.146, -.122, .850), (.138, -.108, .775)], [.0032] * 3, n=10, k=.001)   # monocle
    a, b = F(13, "x", "#e8ecf4", "#9aa2b4", .0050, "shiny"), F(13, h=.0036, c="#5ad86a", kind="lens")   # reads your strength: a pod on the ear, a pane before the eye
    a.ell((.190, .006, .918), (.024, .040, .044), k=.004).ell((.206, .006, .918), (.014, .025, .028), k=.003)
    a.tube([(.192, -.034, .932), (.176, -.092, .938), (.134, -.156, .942)], [.0100, .0085, .0062], n=8, k=.002)
    a.cap((.196, .020, .958), (.200, .030, 1.000), .0075, .0040, k=.003)
    b.box((.076, -.182, .915), (.052, .0035, .037), .0035, (0, 0, 24), k=.001)
    a = F(10, "x", "#f6ead2", h=.0055)   # plaster on the nose
    draw(a, [(-.040, .890), (0, .892), (.040, .890)], [.009, .012, .009], .004, n=8)
    for i in range(1):
        draw(F(10, "x", "#d8b48a", h=.0050), [(-.010, .892), (.010, .892)], [.0085, .0085], .0075, n=4)
    a = F(11, c2=P1D, h=.0085)   # bandages round the head
    for i, (z, t) in enumerate(((1.000, .12), (1.018, -.10), (.984, -.24))):
        wrap(a, [(z, .013, t, -.06 * t)], .0085 + .0035 * i)
    a = F(12, c="#fffaf2", c2="#d8ccc0", h=.0080, l="x")   # blank half mask
    a.ell((0, .0, .930), (.182, .170, .178)).box((0, .19, .93), (.3, .19, .3), .01, op="s", k=.01).box((-.20, 0, .93), (.20, .3, .3), .01, op="s", k=.008).box((0, 0, .72), (.3, .3, .125), .01, op="s", k=.01).ell((.066, -.17, .920), (.030, .06, .028), (0, 0, 18), op="s", k=.006)
    a = F(14, h=.0090)      # one eye, and everything turns round it
    a.ell((0, .0, .930), (.186, .175, .184)).ell((0, -.045, .855), (.133, .121, .094), k=.07).box((0, .19, .93), (.3, .185, .3), .01, op="s", k=.01).ell((-.062, -.17, .920), (.024, .08, .024), op="s", k=.006)
    b = F(14, "x", c="#2a2028", h=.0062)

    def turn(p):
        x, z = p[..., 0] + .062, p[..., 2] - .920
        r, t = np.sqrt(x * x + z * z), np.arctan2(z, x)
        q = np.mod(r / .080 - t / TAU, 1)
        return np.maximum((np.abs(q - .5) - .13) * .080, .036 - r)
    b.add(lambda p, a=a: smax(a.eval(p) - .0055, turn(p), .001), (-.20, -.20, .73), (.20, .02, 1.12))
    # ears, horns
    E_ = lambda n, l="s", c=SK, c2=None, h=.0080, kind="toon", b="head", w="ears": G.append(Group(c, c2, h=h, bone=b, kind=f"{kind}.{w}{n}{l}")) or G[-1]
    a, b, c, d = E_(0), E_(1), E_(2), E_(3, "h", HC, HD)
    d2, e, e2, f, f2 = E_(3, "x", "#f2b8a0", h=.0070), E_(4, "h", HC, HD), E_(4, "x", "#f6b0b0", h=.0070), E_(5, "s", SK, SKD), E_(7, "x", "#5aa04a", "#357a3a")
    bu, bu2 = E_(8, "h", HC, HD), E_(8, "x", "#f6b0b0", h=.0070)
    fo, fo2 = E_(9, "h", HC, HD), E_(9, "x", "#fff4e4", h=.0070)
    for s in (1, -1):
        a.ell((.172 * s, .012, .905), (.020, .034, .046), (0, 0, 20 * s))
        b.tube([(.155 * s, .005, .905), (.215 * s, .030, .930), (.285 * s, .062, .966), (.335 * s, .088, .985)], [.040, .036, .020, .003], n=9, flat=(1, 1.5, 1)).ell((.196 * s, -.018, .918), (.034, .016, .016), (0, -20 * s, 24 * s), op="s", k=.01)
        c.tube([(.158 * s, .005, .895), (.190 * s, .022, .925), (.222 * s, .040, .985)], [.036, .032, .003], n=6, flat=(1, 1.5, 1))
        d.tube([(.095 * s, .02, 1.07), (.118 * s, .018, 1.150), (.130 * s, .022, 1.245)], [.060, .046, .005], n=7, flat=(1, 1.35, 1)).ell((.118 * s, -.030, 1.140), (.026, .026, .055), (0, 8 * s, 0), op="s", k=.012)
        d2.ell((.117 * s, -.004, 1.140), (.026, .012, .052), (0, 8 * s, 0))
        e.tube([(.098 * s, .015, 1.07), (.116 * s, .012, 1.130), (.140 * s, .012, 1.200)], [.062, .046, .008], n=6, flat=(1, 1.5, 1)).ell((.116 * s, -.032, 1.125), (.030, .024, .046), (0, 16 * s, 0), op="s", k=.012)
        e2.ell((.116 * s, -.008, 1.125), (.030, .012, .044), (0, 16 * s, 0))
        for i in range(3):
            f.tube([(.160 * s, .008, .905 + (i - 1) * .022), (.215 * s, .040, .915 + (i - 1) * .050), (.268 * s, .070, .925 + (i - 1) * .078)], [.024, .016, .003], n=6, flat=(1, 1.7, 1), k=.030)
        f2.tube([(.155 * s, .005, .910), (.205 * s, .025, .945), (.275 * s, .050, .985)], [.018, .044, .003], n=8, flat=(1, 1.9, 1)).tube([(.150 * s, .010, .890), (.195 * s, .035, .885), (.245 * s, .060, .890)], [.014, .030, .003], n=7, flat=(1, 1.9, 1), k=.01)
        bu.tube([(.060 * s, .03, 1.08), (.078 * s, .035, 1.21), (.095 * s, .06, 1.33), (.105 * s, .09, 1.415)], [.040, .048, .044, .010], n=9, flat=(1, 1.5, 1)).tube([(.074 * s, -.008, 1.16), (.088 * s, .010, 1.26), (.098 * s, .040, 1.35)], [.018, .026, .010], n=6, op="s", k=.012)
        bu2.tube([(.074 * s, .012, 1.15), (.086 * s, .022, 1.25), (.098 * s, .052, 1.35)], [.020, .028, .010], n=6, flat=(1, 1.9, 1))
        fo.tube([(.092 * s, .02, 1.07), (.125 * s, .018, 1.165), (.150 * s, .022, 1.290)], [.068, .054, .005], n=7, flat=(1, 1.35, 1)).ell((.124 * s, -.034, 1.150), (.032, .026, .064), (0, 14 * s, 0), op="s", k=.012)
        fo2.ell((.123 * s, -.006, 1.150), (.032, .012, .062), (0, 14 * s, 0))
    H = lambda n, l="", **kw: E_(n, l, P1, P1D, h=.0080, w="horns", **kw)
    a, b, c, d, e, f = H(1), H(2), H(3), H(4), H(5), H(6)
    for s in (1, -1):
        a.tube([(.075 * s, -.075, 1.055), (.092 * s, -.098, 1.110), (.098 * s, -.098, 1.180)], [.030, .023, .003], n=7)
        b.tube([(.090 * s, -.02, 1.08), (.150 * s, -.02, 1.150), (.185 * s, -.03, 1.240), (.160 * s, -.055, 1.330)], [.034, .031, .022, .003], n=11)
        for i in range(5):
            q = spline([(.090 * s, -.02, 1.08), (.150 * s, -.02, 1.150), (.185 * s, -.03, 1.240), (.160 * s, -.055, 1.330)], 12)[i * 2 + 1]
            b.ell(tuple(q), (.036 - i * .004,) * 2 + (.007,), (0, 38 - i * 11 if s > 0 else -38 + i * 11, 0), k=.006)
        t = np.linspace(-.3, 4.7, 9)
        c.tube([(.128 * s + (.012 + .012 * u) * s, .055 + math.cos(u) * -.072 + .02, 1.04 + math.sin(u) * .072) for u in t], [.040, .036, .030, .022, .004], n=22)
        d.tube([(.075 * s, .0, 1.09), (.095 * s, .085, 1.150), (.110 * s, .190, 1.170), (.118 * s, .290, 1.225)], [.034, .029, .019, .003], n=10)
        f.tube([(.070 * s, .02, 1.09), (.115 * s, .045, 1.19), (.190 * s, .055, 1.27), (.215 * s, .040, 1.38)], [.018, .016, .013, .003], n=10)
        f.tube([(.125 * s, .047, 1.20), (.110 * s, .000, 1.27), (.115 * s, -.02, 1.32)], [.013, .010, .003], n=6, k=.01).tube([(.190 * s, .055, 1.27), (.250 * s, .060, 1.31), (.275 * s, .055, 1.36)], [.012, .010, .003], n=6, k=.01)
    e.tube([(0, -.105, 1.070), (0, -.155, 1.170), (0, -.185, 1.300)], [.030, .021, .002], n=8)
    a = H(8)      # two short ones, straight up, and one of them has met a door
    a.tube([(.098, -.062, 1.050), (.118, -.074, 1.115), (.122, -.076, 1.190)], [.040, .033, .012], n=8).torus((.112, -.071, 1.095), .035, .0065, (4, 10, 0), k=.004)
    a.tube([(-.098, -.062, 1.050), (-.118, -.074, 1.115), (-.122, -.076, 1.165)], [.040, .033, .025], n=8).torus((-.112, -.071, 1.095), .035, .0065, (4, -10, 0), k=.004).box((-.146, -.076, 1.176), (.044, .06, .022), .002, (0, -34, 0), op="s", k=.002)
    a = E_(7, "", "#ffd766", h=.0070, kind="glow", w="horns", b="hat1").torus((0, .03, 1.275), .125, .011, (-8, 0, 0))   # halo
    return G


# ------------------------------------------------------------------ hair
C0, R0 = np.array([0, .03, .965]), np.array([.182, .165, .165])


def on(az, el, s=1.):
    a, e = math.radians(az), math.radians(el)
    return C0 + np.array([math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)]) * R0 * s


def hairs():
    from characters import hero_hair, wardrobe
    G = [hero_hair()] + [g for g in wardrobe() if ".hair" in g.kind]   # 0 to 4: what there always was
    for g in G:
        g.kind += "h"

    def H(n, l="h", c=HC, d=HD, h=.0105, cap=True):
        g = Group(c, d, h=h, bone="head", kind=f"toon.hair{n}{l}")
        if cap:
            g.ell(tuple(C0), tuple(R0)).ell((0, -.1, .92), (.15, .09, .125), op="s", k=.02)
        G.append(g)
        return g

    def lock(g, pts, r, bone="head", n=7, k=.014, end=.004, **kw):
        g.tube([tuple(p) for p in pts], [r * .85, r, r * .72, end], n=n, bone=bone, k=k, **kw)

    def spike(g, az, el, ln, r, up=0., side=0., k=.016):
        p = on(az, el, .80)
        d = (p - C0) / np.linalg.norm(p - C0)
        a = math.radians(az)
        t = np.array([math.cos(a), math.sin(a), 0])
        m = p + d * (ln * .55 + .02) + np.array([0, 0, up * .35]) + t * side * .3
        q = p + d * (ln + .03) + np.array([0, 0, up]) + t * side
        g.tube([tuple(p), tuple(m), tuple(q)], [r, r * .80, .003], n=6, k=k)

    def fringe(g, xs, z0=1.10, z1=.985, r=.032, sway=0., y=-.150):
        for i, x in enumerate(xs):
            a = math.asin(max(-1, min(1, x / .150)))
            X, Y = math.sin(a) * .165, -math.cos(a) * .150
            g.tube([(X * .62, Y * .60, 1.090), (X * .95, Y * .98, 1.055), (X * 1.05 + sway * .5, Y * 1.09, 1.015), (X * 1.08 + sway, Y * 1.11, z1 - .012 + .016 * (i % 2))], [r * .8, r * .95, r * .82, .003], n=8, k=.007)

    def scatter(n, lo, hi):
        """evenly over the skull, from this height up"""
        for i in range(n):
            s0, s1 = math.sin(math.radians(lo)), math.sin(math.radians(hi))
            yield i, (i * 137.508) % 360 - 180, math.degrees(math.asin(s0 + (s1 - s0) * (i + .5) / n))

    # 5: wild spikes to both sides, a handful falling over the brow
    g = H(5)
    for az, el, ln, r, up, sd in [(62, 60, .21, .078, .03, .05), (82, 34, .25, .080, .06, .02), (98, 8, .21, .068, .05, .0), (112, -16, .13, .052, .02, .0), (-58, 62, .16, .074, .05, -.03), (-80, 36, .20, .076, .07, .0), (-98, 10, .18, .066, .06, .0),
                                  (-112, -14, .12, .050, .02, .0), (20, 82, .20, .080, .02, .10), (150, 55, .17, .078, .06, .0), (-150, 52, .17, .076, .06, .0), (180, 22, .14, .074, .03, .0), (140, 12, .14, .066, .02, .0), (-140, 12, .14, .066, .02, .0), (165, -14, .11, .060, -.01, .0), (-160, -14, .11, .060, -.01, .0)]:
        spike(g, az, el, ln, r, up, sd)
    for x, x2, z in ((-.070, -.105, .985), (-.030, -.050, .955), (.012, .020, .985), (.050, .085, .970)):
        lock(g, [(x * .5, -.08, 1.115), (x, -.172, 1.085), (x2, -.176, z)], .036)
    # 6: the same, standing straight up and shining
    g = H(6)
    for az, el, ln, r in [(0, 74, .20, .070), (35, 66, .27, .078), (-35, 66, .25, .078), (80, 52, .28, .078), (-80, 52, .27, .078), (110, 28, .23, .070), (-110, 28, .22, .070), (180, 78, .33, .085), (150, 45, .27, .080), (-150, 45, .27, .080), (180, 18, .20, .074), (60, 18, .13, .046), (-60, 18, .13, .046), (130, 0, .16, .06), (-130, 0, .16, .06)]:
        spike(g, az, el, ln, r, .11)
    lock(g, [(.015, -.09, 1.12), (.030, -.185, 1.110), (.062, -.180, .995)], .032)
    lock(g, [(-.02, -.09, 1.12), (-.040, -.175, 1.100), (-.070, -.170, 1.030)], .026)
    # 7: short on top, shaved round the sides
    g = H(7)
    rng = random.Random(7)
    for i, az, el in scatter(46, 30, 88):
        spike(g, az, el, .040 + .030 * rng.random(), .032, .030, k=.008)
    for i, x in enumerate((-.10, -.062, -.022, .018, .058, .096)):   # and forward over the brow
        a = math.asin(x / .15)
        g.tube([(x * .7, -.085, 1.095), (x * 1.02, -math.cos(a) * .158, 1.085), (x * 1.15 + .010, -math.cos(a) * .184, 1.045 + .012 * (i % 2))], [.026, .026, .003], n=6, k=.007)
    a = Group(P2, P2D, h=.0100, bone="head", kind="toon.hair7b").ell(tuple(C0 - A(0, 0, .006)), tuple(R0 * 1.022)).ell((0, -.1, .92), (.152, .10, .125), op="s", k=.02).box((0, 0, 1.17), (.3, .3, .165), .01, op="s", k=.01)
    G.append(a)
    # 8: a tall soft brush
    g = H(8)
    for i, az, el in scatter(52, 14, 88):
        spike(g, az, el, .065 + .075 * math.sin(el / 57.3) + .02 * math.sin(i * 2.3), .036, .055 + .035 * math.sin(el / 57.3), k=.008)
    # 9: the same, let down
    g = H(9)
    for lay, (n, top, drop, r) in enumerate(((16, 48, 1.0, .034), (13, 66, .62, .034), (8, 80, .30, .036))):
        for i in range(n):
            az = i * 360 / n - 180 + lay * 11
            fr = abs(az) < 58
            p, q = on(az * .9, top, .92), on(az, top * .45, 1.10 + .05 * lay)
            e = on(az + 9 * math.sin(i * 2.1), lerp_(top * .45, 10 if fr else -30, drop) + 7 * math.sin(i * 1.7), 1.17 + .05 * lay)
            lock(g, [p, q, e], r, n=6, k=.007)
    # 10: neat, a braided ring behind and one hair that will not lie down
    g = H(10)
    fringe(g, [-.115, -.075, -.035, .010, .050, .090, .125], z1=.985, r=.034)
    for s in (1, -1):
        lock(g, [(.12 * s, -.10, 1.05), (.178 * s, -.115, .95), (.170 * s, -.125, .80)], .034)
    for i in range(16):
        t = i * TAU / 16
        g.ell((math.cos(t) * .068, .222, .955 + math.sin(t) * .068), (.026, .026, .026), k=.008)
    g.ell((0, .205, .955), (.052, .045, .052), k=.01).tube([(0, .0, 1.12), (.0, -.03, 1.215), (.045, -.10, 1.235), (.085, -.135, 1.190)], [.014, .014, .011, .002], n=10, k=.01)
    a = H(10, "b", P2, P2D, h=.0085, cap=False)
    for s in (1, -1):
        a.ell((.052 * s, .262, .905), (.050, .015, .030), (0, 22 * s, 0)).tube([(.01 * s, .262, .90), (.035 * s, .270, .84), (.045 * s, .262, .78)], [.012, .016, .012], n=5, flat=(1, 2.0, 1), k=.006)
    a.ell((0, .266, .905), (.016, .016, .016), k=.004)
    # 11: a yellow sun
    g = H(11)
    for i, az, el in scatter(40, -16, 86):
        if abs(az) < 62 and el < 38:
            continue
        spike(g, az, el, .105 + .040 * math.sin(i * 1.9), .046, .030, k=.009)
    for i, x in enumerate((-.110, -.066, -.020, .026, .072, .112)):
        a = math.asin(x / .15)
        g.tube([(x * .6, -.085, 1.10), (x * 1.08, -math.cos(a) * .165, 1.085), (x * 1.45 + .008, -math.cos(a) * .205, 1.035 + .018 * (i % 2))], [.032, .032, .003], n=6, k=.008)
    # 12: chin length, parted in the middle
    g = H(12)
    for s in (1, -1):
        for i in range(5):
            a = 12 + i * 21
            lock(g, [on(a * s * .3, 74, .96), on((a + 14) * s, 36, 1.12), on((a + 26) * s, -14, 1.20), on((a + 24) * s, -46 - 5 * (i % 2), 1.24)], .036, n=9)
    for i in range(9):
        a = 118 + i * 15.5
        lock(g, [on(a, 40, .95), on(a, -4, 1.12), on(a, -50 - 6 * (i % 2), 1.22)], .044)
    # 13: tied back, a few strands loose
    g = H(13)
    g.ell((0, .215, 1.045), (.058, .056, .056), k=.010).torus((0, .180, 1.025), .030, .012, (60, 0, 0), k=.006)
    for s in (1, -1):
        lock(g, [(.02 * s, -.08, 1.120), (.075 * s, -.172, 1.050), (.128 * s, -.158, .940), (.120 * s, -.150, .850)], .022, n=9)
        lock(g, [(.05 * s, -.05, 1.120), (.130 * s, -.125, 1.040), (.180 * s, -.085, .920), (.172 * s, -.085, .820)], .024, n=9)
    for i in range(5):
        lock(g, [(.02 * (i - 2), .245, 1.075), (.034 * (i - 2), .290, 1.075), (.044 * (i - 2), .312, 1.035 + .02 * (i % 2))], .016, n=5)
    # 30: parted in the middle, two long strands down the face, the rest tied low at the neck
    g = H(30)
    for s in (1, -1):
        lock(g, [(.012 * s, -.07, 1.118), (.066 * s, -.160, 1.078), (.128 * s, -.168, .985), (.138 * s, -.158, .870), (.122 * s, -.150, .760)], .030, n=12)
        lock(g, [(.03 * s, -.05, 1.125), (.115 * s, -.128, 1.070), (.180 * s, -.092, .960), (.186 * s, -.090, .850), (.172 * s, -.098, .775)], .033, n=12)
        lock(g, [(.04 * s, -.02, 1.125), (.150 * s, -.050, 1.060), (.192 * s, -.020, .950), (.180 * s, .030, .850)], .040, n=9)
        lock(g, [(.02 * s, .06, 1.130), (.120 * s, .110, 1.060), (.140 * s, .130, .930), (.060 * s, .185, .815)], .052, n=9)
    lock(g, [(0, .10, 1.120), (0, .185, 1.030), (0, .195, .900), (0, .190, .790)], .060, n=9)
    g.torus((0, .192, .790), .028, .011, (76, 0, 0), k=.004)
    lock(g, [(0, .185, .800), (0, .215, .720), (0, .205, .600), (0, .185, .450)], .040, bone="chest", n=12, k=.006)
    # 14: long and perfectly straight, cut square over the eyes
    g = H(14)
    fringe(g, [-.128, -.098, -.066, -.033, 0, .033, .066, .098, .128], z1=.972, r=.030)
    straight(g, lock, 74, 286, 13, .40, .040)
    for s in (1, -1):
        g.tube([(.140 * s, -.085, 1.03), (.186 * s, -.090, .93), (.186 * s, -.096, .80)], [.034, .034, .026], n=6, k=.012)
    # 15: two long tails, high up
    g = H(15)
    fringe(g, [-.120, -.078, -.036, .010, .052, .092, .126], z1=.980, r=.034)
    for s in (1, -1):
        lock(g, [(.125 * s, -.09, 1.05), (.182 * s, -.105, .94), (.176 * s, -.110, .82)], .030)
        g.ell((.165 * s, .06, 1.075), (.040, .040, .040), k=.01)
        for i in range(4):
            o = (i - 1.5) * .022
            g.tube([(.175 * s, .06 + o, 1.08), (.262 * s, .075 + o, 1.02), (.300 * s, .090 + o * 1.4, .82)], [.034, .042, .040], n=7, k=.020, bone="mane1")
            g.tube([(.300 * s, .090 + o * 1.4, .82), (.292 * s, .105 + o * 1.8, .62), (.268 * s, .130 + o * 1.6, .40 + .03 * (i % 2))], [.040, .036, .004], n=7, k=.020, bone="mane2")
    a = H(15, "b", P2, P2D, h=.0085, cap=False)
    for s in (1, -1):
        a.torus((.190 * s, .062, 1.075), .038, .012, (0, 70 * s, 0))
    # 16: high ponytail
    g = H(16)
    for s in (1, -1):
        lock(g, [(.02 * s, -.08, 1.120), (.085 * s, -.165, 1.060), (.140 * s, -.140, .930)], .028)
    lock(g, [(.01, -.08, 1.120), (.02, -.180, 1.070), (-.022, -.180, .975)], .026)
    g.ell((0, .150, 1.120), (.045, .045, .040), k=.01)
    for i in range(6):
        o = (i - 2.5) * .024
        g.tube([(o * .5, .150, 1.130), (o, .250, 1.170), (o * 1.4, .310, 1.06), (o * 1.5, .315, .90)], [.034, .042, .042, .038], n=9, k=.018, bone="mane1")
        g.tube([(o * 1.5, .315, .90), (o * 1.4, .290, .74), (o * .9, .260, .56 + .03 * (i % 2))], [.038, .032, .004], n=6, k=.018, bone="mane2")
    a = H(16, "b", P2, P2D, h=.0085, cap=False).torus((0, .175, 1.135), .040, .013, (-62, 0, 0))
    # 17: bob
    g = H(17)
    fringe(g, [-.120, -.082, -.044, -.004, .036, .078, .118], z1=.975, r=.034, sway=.010)
    for i in range(15):
        a = 58 + i * 17.4
        lock(g, [on(a, 40, .95), on(a, -2, 1.16), on(a, -36, 1.24), on(a - 4 * (1 if a < 180 else -1), -52, 1.10)], .044, n=8, end=.016)
    # 18: a cloud
    g = H(18, h=.0125)
    g.ell((0, .045, 1.030), (.255, .225, .205)).ell((0, -.19, .90), (.17, .12, .14), op="s", k=.04)
    for i in range(110):
        z = 1 - 2 * (i + .5) / 110
        t = i * 2.39996
        v = np.array([math.sqrt(1 - z * z) * math.cos(t), math.sqrt(1 - z * z) * math.sin(t), z])
        if v[1] < -.45 and v[2] < .25 or v[2] < -.8:
            continue
        g.ell(tuple(np.array([0, .045, 1.030]) + v * np.array([.250, .220, .200])), (.030,) * 3, k=.014)
    # 19: mohawk
    g = H(19, cap=False)
    for i in range(12):
        el = 24 + i * 14
        e = math.radians(el)
        d = np.array([0, -math.cos(e), math.sin(e)])
        p = C0 + d * R0 * .86
        q = C0 + d * (R0 + .155 * math.sin(math.radians(20 + i * 12)) ** .5) + np.array([0, .035, .015])
        g.tube([tuple(p), tuple((p + q) / 2), tuple(q)], [.042, .038, .004], n=5, k=.016, flat=(1.35, 1, 1))
    a = Group(P2, P2D, h=.0100, bone="head", kind="toon.hair19b").ell(tuple(C0 - A(0, 0, .004)), tuple(R0 * .985)).ell((0, -.1, .92), (.15, .09, .125), op="s", k=.02)
    G.append(a)
    # 20: locks
    g = H(20)
    rng = random.Random(3)
    for i, az, el in scatter(44, 14, 84):
        fr = abs(az) < 50
        e = -12 if fr else -58 - 22 * rng.random()
        if fr:
            az = az + (62 if az > 0 else -62)
        pts = [on(az, el, .95), on(az, max(el - 40, 10), 1.17), on(az, -20, 1.24), on(az, e, 1.30)]
        g.tube([tuple(p) for p in pts], [.022, .023, .022, .015], n=10, k=.006)
    a = H(20, "b", P2, P2D, h=.0080, cap=False)
    for i, az, el in list(scatter(44, 14, 84))[::5]:
        if abs(az) < 50:
            az += 62 if az > 0 else -62
        a.torus(tuple(on(az, -28, 1.255)), .020, .008)
    # 21: swept across, over one eye
    g = H(21)
    for i in range(6):
        lock(g, [(-.085 + i * .012, -.06, 1.115), (-.030 + i * .020, -.178, 1.085 - i * .010), (.055 + i * .016, -.186, .985 - i * .012), (.092 + i * .012, -.172 + i * .008, .875 - i * .010)], .036, n=9)
    for i in range(3):
        lock(g, [(-.09, -.06, 1.10), (-.140 - i * .012, -.115 + i * .03, 1.04), (-.178, -.075 + i * .035, .94 - i * .01)], .032)
    for i in range(10):
        a = 80 + i * 22
        lock(g, [on(a, 40, .95), on(a, -4, 1.12), on(a, -36 - 6 * (i % 2), 1.20)], .044)
    # 22: a mane, down to the waist
    g = H(22)
    for az, el, ln, r, up in [(0, 80, .10, .07, .02), (50, 60, .13, .07, .02), (-50, 60, .13, .07, .02), (90, 38, .15, .07, 0), (-90, 38, .15, .07, 0), (180, 62, .15, .08, 0), (130, 45, .15, .07, 0), (-130, 45, .15, .07, 0)]:
        spike(g, az, el, ln, r, up)
    for x, x2 in ((-.05, -.090), (.0, .020), (.05, .100)):
        lock(g, [(x * .5, -.08, 1.12), (x, -.178, 1.090), (x2, -.176, .990)], .034)
    for i in range(21):
        a = math.radians(74 + i * 10.6)
        x, y = math.sin(a), -math.cos(a)
        r = .92 + .22 * (i % 2)
        g.tube([(x * .14, .03 + y * .13, 1.04), (x * .220 * r, .05 + y * .20 * r, .93), (x * .235 * r, .07 + y * .22 * r, .76)], [.040, .044, .042], n=7, k=.007, bone="mane1")
        g.tube([(x * .235 * r, .07 + y * .22 * r, .76), (x * .225 * r, .08 + y * .235 * r, .60), (x * .285 * r, .10 + y * .30 * r, .44 + .05 * (i % 3))], [.042, .036, .003], n=6, k=.007, bone="mane2")
    # 23: a flame, with a high brow
    g = H(23, cap=False)
    g.ell(tuple(C0), tuple(R0)).ell((0, -.12, .955), (.150, .11, .140), op="s", k=.02).tube([(0, -.10, 1.12), (0, -.148, 1.075), (0, -.162, 1.035)], [.040, .030, .004], n=5, k=.02)
    for az, el, ln, r in [(0, 66, .25, .070), (40, 58, .23, .068), (-40, 58, .23, .068), (82, 46, .21, .066), (-82, 46, .21, .066), (180, 72, .29, .082), (128, 44, .22, .074), (-128, 44, .22, .074), (180, 24, .16, .072), (105, 14, .13, .056), (-105, 14, .13, .056)]:
        spike(g, az, el, ln, r, .13)
    # 24: drills
    g = H(24)
    fringe(g, [-.120, -.080, -.040, .005, .045, .085, .124], z1=.982, r=.034)
    for s in (1, -1):
        for j, (x, y) in enumerate(((.185, -.03), (.175, .09))):
            pts = [(x * s + math.cos(u * 1.05) * .020 * s, y + math.sin(u * 1.05) * .020, 1.02 - u * .0215) for u in range(24)]
            g.tube(pts, [.034, .046, .044, .036, .008], n=34, k=.004)
    straight(g, lock, 130, 230, 6, .72, .044)
    # 25: under a bowl
    g = H(25, cap=False)
    g.lathe((0, .03, 0), [(.196, .962), (.198, .985), (.190, 1.04), (.155, 1.10), (.09, 1.135), (.01, 1.145)], folds=34, amp=.012, sq=(1, .93)).ell((0, .03, .93), (.17, .155, .11), op="s", k=.01)
    # 26: long and loose, parted
    g = H(26)
    for s in (1, -1):
        for i in range(4):
            a = 10 + i * 20
            lock(g, [on(a * s * .3, 74, .96), on((a + 14) * s, 38, 1.11), on((a + 32) * s, -6, 1.17), ((.165 + .006 * i) * s, -.100 + i * .025, .66)], .034, n=10)
    straight(g, lock, 82, 278, 12, .36, .046, wave=.014)
    # 27: two braids
    g = H(27)
    fringe(g, [-.118, -.078, -.038, .005, .045, .085, .122], z1=.985, r=.034)
    for s in (1, -1):
        for i in range(9):
            g.ell(((.150 + .008 * math.sin(i * 1.9)) * s, -.020 - .006 * i, .855 - i * .045), (.036 - .0018 * i, .032 - .0014 * i, .032), (0, 24 * (-1) ** i, 0), k=.010, bone="head" if i < 1 else "chest")
        g.cap((.150 * s, -.075, .46), (.150 * s, -.080, .405), .018, .003, bone="chest").tube([(.12 * s, .02, .99), (.160 * s, .0, .92), (.152 * s, -.018, .87)], [.06, .05, .036], n=5, k=.02)
    a = H(27, "b", P2, P2D, h=.0085, cap=False)
    for s in (1, -1):
        a.torus((.150 * s, -.074, .468), .017, .010, bone="chest")
    # 28: slicked back
    g = H(28)
    for i in range(13):
        a = -72 + i * 12
        g.tube([tuple(on(a, 28, 1.0)), tuple(on(a * .8, 62, 1.08)), tuple(on(180 - a * .6, 52, 1.12)), tuple(on(180 - a * .5, 8, 1.16)), tuple(on(180 - a * .5, -24, 1.24))], [.018, .030, .032, .030, .004], n=12, k=.012)
    # 31: short at the sides, a wave combed up and back, and one curl that came down again
    g = H(31)
    for i in range(9):
        a = -58 + i * 14.5
        up = .038 - .024 * (abs(a) / 58) ** 2
        p0, p1, p2, p3 = on(a, 34, .99), on(a * .92, 46, 1.10), on(a * .8 + 6, 70, 1.10), on(180 - a * .7, 62, 1.10)
        g.tube([tuple(p0), tuple(p1 + A(0, -.014, up * .7)), tuple(p2 + A(.008, .0, up)), tuple(p3 + A(0, 0, .012 + .008 * (i % 2))), tuple(on(180 - a * .6, 26, 1.07))], [.018, .029, .031, .029, .006], n=14, k=.009)
    for s in (1, -1):
        for i in range(3):
            g.tube([tuple(on((62 + i * 17) * s, 34, 1.0)), tuple(on((78 + i * 20) * s, 20, 1.07)), tuple(on((92 + i * 22) * s, 2, 1.05))], [.022, .028, .004], n=7, k=.010)
    t = np.linspace(0, 5.4, 11)
    g.tube([(.012, -.120, 1.105), (.020, -.176, 1.086)] + [(.030 + math.sin(u) * (.027 - .0032 * u), -.182 - .004 * math.sin(u), 1.046 + math.cos(u) * (.030 - .0034 * u)) for u in t], [.015] + [.0150 - .0008 * i for i in range(11)] + [.004], n=40, k=.0035)
    return G


def straight(g, lock, a0, a1, n, z, r, wave=0.):
    """a curtain down the back"""
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n - 1))
        x, y = math.sin(a), -math.cos(a)
        w = wave * math.sin(i * 2.4)
        g.tube([(x * .13, .03 + y * .12, 1.06), (x * .190, .035 + y * .182, .97), (x * .190, .045 + y * .190, .78)], [r, r, r * .95], n=6, k=.018, bone="mane1" if y > .1 else "head")
        if z < .70:
            g.tube([(x * .190, .045 + y * .190, .78), (x * .182 + w, .055 + y * .195, .62), (x * .165 - w, .060 + y * .205, z + .012 * (i % 2))], [r * .95, r * .86, r * .42], n=6, k=.018, bone="mane2" if y > .1 else "chest")


def flat_faces():
    """every face there is, painted on something flat: a drum's (see drum())"""
    global _f, _n
    keep = _f, _n
    _f = Group(SK, h=.01, bone="head").box((0, -.050, .93), (.40, .108, .40), .004)
    _n = _f
    G = [g for g in faces() if not g.kind.split(".")[1].rstrip("rlbxsh0123456789") in ("ears", "horns")]
    _f, _n = keep
    return G


def drum(G):
    """3: a drum lying on its side, which gets about. The skin is the face; arms, legs, ring and rope are whatever colour its own skin is"""
    Z, R = .645, .280
    a = Group(P1, P1D, h=.0105, bone="head", kind="toon.build1")
    a.lathe((0, 0, Z), [(R * .90, -.212), (R * 1.0, -.122), (R * 1.035, .0), (R * 1.0, .122), (R * .90, .212)], e=(90, 0, 0))
    G.append(a)
    a = Group(P1D, h=.0085, bone="head", kind="toon.build1c")      # hoops round it, darker than the rest
    for y in (-.112, .112):
        a.torus((0, y, Z), R * 1.008, .0095, (90, 0, 0), sq=(1, 1, 1.5))
    G.append(a)
    a = Group(SK, h=.0085, bone="head", kind="toon.body3s")      # rims, tacked down
    for y in (-.206, .206):
        a.torus((0, y, Z), R * .915, .0200, (90, 0, 0), sq=(1, 1, 1.25))
    a.lathe((0, 0, Z), [(R * .90, -.223), (R * .90, -.196)], e=(90, 0, 0)).lathe((0, 0, Z), [(R * .90, .196), (R * .90, .223)], e=(90, 0, 0))
    G.append(a)
    a = Group(SK, h=.0085, bone="head", kind="toon.loop1s")
    t0 = [math.radians(q) for q in range(0, 361, 24)]      # a loop of rope on top
    a.tube([(math.sin(q) * .062, .02, Z + R + .070 - math.cos(q) * .062) for q in t0], [.0165] * 5, n=60, k=.003)
    a.ell((0, .02, Z + R + .006), (.034, .030, .022), k=.01)
    G.append(a)
    a = Group(SK, h=.0070, bone="head", kind="toon.loop1s")      # the twist in it
    for i in range(22):
        q = i * TAU / 22
        a.ell((math.sin(q) * .062, .02, Z + R + .070 - math.cos(q) * .062), (.0215, .0215, .0100), (0, -math.degrees(q) + 62, 0), k=.002)
    G.append(a)
    a = Group("#1b1430", h=.0055, bone="head", kind="toon.body3x")
    for i in range(22):
        q = i * TAU / 22
        for y in (-.206, .206):
            a.ell((math.sin(q) * (R * .915 + .0195), y, Z + math.cos(q) * (R * .915 + .0195)), (.0078, .0078, .0078))
    G.append(a)
    a = Group("#e8602a", h=.0080, bone="head", kind="toon.build1b")      # the skin you hit
    a.lathe((0, 0, Z), [(R * .775, -.2290), (R * .775, -.188)], e=(90, 0, 0)).lathe((0, 0, Z), [(R * .775, .188), (R * .775, .2290)], e=(90, 0, 0))
    G.append(a)
    a = Group(SK, h=.0090, kind="toon.arms3s")
    for s, n in SIDES:
        a.tube([(.100 * s, 0, .715), (.165 * s, .002, .632), (.215 * s, .005, .58)], [.030, .031, .030], n=5, bone="arm" + n, k=.02)
        a.tube([(.215 * s, .005, .58), (.255 * s, 0, .535), (.300 * s, -.01, .478)], [.030, .030, .028], n=5, bone="fore" + n, k=.02)
    G.append(a)
    a = Group(SK, h=.0090, kind="toon.body3s")
    for s, n in SIDES:
        a.ell((.318 * s, -.014, .452), (.070, .068, .070), bone="hand" + n)
    G.append(a)
    a = Group(SK, h=.0090, kind="toon.legs3s")
    for s, n in SIDES:
        a.tube([(.090 * s, 0, .46), (.100 * s, 0, .22)], [.044, .038], n=3, bone="leg" + n).tube([(.100 * s, 0, .22), (.100 * s, 0, .08)], [.038, .036], n=3, bone="shin" + n, k=.02)
    G.append(a)
    a = Group(SK, h=.0090, kind="toon.feet3s")
    for s, n in SIDES:
        a.ell((.100 * s, -.022, .060), (.076, .094, .062), bone="foot" + n)
    G.append(a)


DRAWERS = dict(body=bodies, face=faces, face1=flat_faces, hair=hairs)
CAP = dict(body=4200, face=2200, face1=2200, hair=3600)


def lerp_(a, b, t):
    return a + (b - a) * t


def main(args):
    import parts_wear
    DRAWERS.update(parts_wear.DRAWERS)
    CAP.update(parts_wear.CAP)
    for n in args or DRAWERS:
        reset()
        if n in ("held", "lamp"):
            DRAWERS[n]()
            continue
        G = DRAWERS[n]()
        for g in G:
            g.tris = CAP[n]
        build("w_" + n, G, rig())


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
