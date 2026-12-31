"""What the old brewers left behind: they were large, they were thirsty, and they never washed up."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
C, S = lambda a: math.cos(math.radians(a)), lambda a: math.sin(math.radians(a))
CLAY, CLAY2 = "#c8794f", "#7e4038"
CREAM, CREAM2 = "#ead9b8", "#a8896a"
BLUE, BLUE2 = "#5f9ab0", "#35586e"
COP, COP2 = "#e08a4a", "#8f4527"
OLD, OLD2 = "#c98a58", "#4f8c7e"      # copper that has stood in the rain
WOOD, WOOD2 = "#a8714a", "#5e3a2c"
MOSS, MOSS2 = "#7fa650", "#4c7a3e"
GLOW, GLOW2 = "#ffc060", "#ff7a2a"


def jar(g, z, r, h, k=.06, lean=(0, 0), **kw):
    """a belly, a neck and a lip"""
    return g.lathe((lean[0], lean[1], z), [(r * .62, 0), (r * .92, h * .16), (r, h * .40), (r * .86, h * .66), (r * .58, h * .84), (r * .56, h * .90), (r * .70, h * .97), (r * .68, h)], k=k, **kw)


def moss(g, spots, t=.10, h=.13, tris=400):
    """grows on what is there, with a ragged edge: spots are x, y, z and how far it got"""
    def fn(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        n = np.sin(x * 2.9 + z * 1.7) * .5 + np.sin(y * 3.7 - x * 1.3 + 1.0) * .3 + np.sin(z * 5.1 + y * 2.2) * .2
        d = np.full(p.shape[:-1], 1e3, np.float32)
        for a, b, c, r in spots:
            d = np.minimum(d, np.sqrt((x - a) ** 2 + (y - b) ** 2 + (z - c) ** 2) - r * (1 + .32 * n))
        return smax(g.eval(p) - t, d, t * 1.6)
    lo = np.min([[a - r * 1.4, b - r * 1.4, c - r * 1.4] for a, b, c, r in spots], 0)
    hi = np.max([[a + r * 1.4, b + r * 1.4, c + r * 1.4] for a, b, c, r in spots], 0)
    return Group(MOSS, MOSS2, h=h, tris=tris).add(fn, lo, hi)


def skytower():
    """Five jars stacked by somebody showing off, planks wound round them two and a half times, and the kettle on top"""
    UP, TOP, TURN = 44.35, 44.4, 2.5
    G = []
    cols = [(CLAY, CLAY2), (CREAM, CREAM2), (BLUE, BLUE2), (CLAY, CLAY2), (CREAM, CREAM2)]
    zs = [-2.2, 8.0, 17.6, 26.8, 35.4, 43.4]
    rr = [4.1, 3.35, 3.45, 3.1, 3.3]
    for i, (c, d) in enumerate(cols):
        g = Group(c, d, h=.26, tris=620)
        jar(g, zs[i], rr[i], zs[i + 1] - zs[i] + .5, k=.2)
        if i % 2 == 0:      # a pattern pressed into the wet clay
            for q in range(11):
                a = q * 360 / 11
                R = rr[i] * .99
                g.ell((C(a) * R, S(a) * R, zs[i] + (zs[i + 1] - zs[i]) * .42), (.34, .34, .60), op="s", k=.12)
        G.append(g)
    band = Group(OLD, OLD2, h=.20, tris=700)
    for i in range(1, 5):
        band.torus((0, 0, zs[i] + .15), rr[i - 1] * .66 + .12, .26)
    G.append(band)

    def spiral(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        r = np.sqrt(x * x + y * y); a = np.arctan2(y, x)
        t = (z + .45) / UP * TURN - a / (2 * np.pi)
        n = np.clip(np.round(t), 0, TURN - 1e-3)
        n = np.where(n + a / (2 * np.pi) > TURN, n - 1, n); n = np.where(n + a / (2 * np.pi) < 0, n + 1, n)
        return r, z - ((n + a / (2 * np.pi)) / TURN * UP - .45)

    def road(p):
        r, d = spiral(p)
        return np.maximum(np.abs(d) * .86 - .42, np.abs(r - 4.1) - 1.55)

    def way(p):      # room for the head of whoever comes up
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        r = np.sqrt(x * x + y * y); a = np.mod(np.arctan2(y, x), 2 * np.pi)
        end = np.pi * (TURN * 2 % 2)
        d = np.abs(np.mod(a - end + 1.0 + np.pi, 2 * np.pi) - np.pi) - 1.0
        return np.maximum(np.maximum(d * 4.0, np.abs(r - 4.35) - 1.75), np.abs(z - 43.5) - 3.2)
    w = Group(WOOD, WOOD2, h=.24, tris=4600)
    w.lathe((0, 0, 0), [(7.4, 43.6), (7.7, 43.95), (7.5, TOP), (0.02, TOP)], k=.05)
    w.add(way, A(-7, -7, 40), A(7, 7, 47), op="s", k=.05)
    w.add(road, A(-6, -6, -1), A(6, 6, 45), k=.05)
    for i in range(24):      # struts under it, into the jars
        a = (i + .5) / 24 * TURN * 360
        z = (i + .5) / 24 * UP - 1.0
        w.cap((C(a) * 5.0, S(a) * 5.0, z), (C(a) * 2.6, S(a) * 2.6, z - 2.0), .17, k=.05)
    G.append(w)
    pole = Group(WOOD2, "#3a2420", h=.13, tris=1500)
    lamp = Group(GLOW, GLOW2, kind="glow", h=.14, tris=900)
    for i in range(20):      # a post now and then, and a lamp on it
        a = (i + .3) / 20 * TURN * 360
        z = (i + .3) / 20 * UP
        if z > 41.5:
            continue
        x, y = C(a) * 5.5, S(a) * 5.5
        pole.cap((x, y, z - .6), (x, y, z + 1.9), .10)
        lamp.ell((x, y, z + 2.15), (.24, .24, .30))
    for i in range(5):       # and round the top, where there is a rail of rope between them
        a = i * 72 + 58
        x, y = C(a) * 7.1, S(a) * 7.1
        pole.tube([(x, y, 43.6), (x * 1.03, y * 1.03, 46.4), (x * .93, y * .93, 48.6)], [.20, .16, .11], n=5)
        lamp.ell((x * .93, y * .93, 48.3), (.34, .34, .46))
    G += [pole, lamp]
    # ---- the kettle
    k = Group(OLD, OLD2, h=.20, tris=2600)
    k.lathe((0, 0, 0), [(1.6, TOP + .9), (2.55, TOP + 1.7), (2.75, TOP + 2.7), (2.15, TOP + 3.9), (1.25, TOP + 4.5), (1.15, TOP + 4.65)], k=.1)
    k.tube([(2.2, 0, TOP + 2.1), (3.6, 0, TOP + 2.9), (4.0, 0, TOP + 4.3), (4.8, 0, TOP + 4.9)], [.75, .50, .34, .40], n=10, k=.3)
    k.tube([(-1.9, 0, TOP + 3.8), (-1.7, 0, TOP + 6.2), (0, 0, TOP + 7.0), (1.7, 0, TOP + 6.2), (1.9, 0, TOP + 3.8)], [.20, .22, .26, .22, .20], n=16, k=.1)
    f = Group("#5d5664", "#38303f", h=.18, tris=500)      # three stones, and the fire that never went out
    for i in range(3):
        f.rock((C(i * 120 + 60) * 1.75, S(i * 120 + 60) * 1.75, TOP + .45), (.62, .62, .72), seed=900 + i, cuts=8)
    lid = Group(CREAM, CREAM2, h=.16, tris=420)
    lid.lathe((0, 0, 0), [(1.35, TOP + 4.6), (1.2, TOP + 4.95), (.5, TOP + 5.2), (.02, TOP + 5.25)], k=.05).ell((0, 0, TOP + 5.45), (.34, .34, .32), k=.05)
    e = Group(GLOW, GLOW2, kind="glow", h=.14, tris=260).ell((0, 0, TOP + .45), (1.05, 1.05, .55))
    G += [k, f, lid, e]
    build("skytower", G)


def teapot():
    """as big as a barn, tipped over on the hillside, and still pouring"""
    g = Group(CREAM, CREAM2, h=.16, tris=2600)
    T = (0, 14, 0)     # it leans the way it pours (-y)
    g.ell((0, 0, 3.4), (3.7, 3.7, 3.1), T).torus((0, -.9, 6.1), 1.75, .32, (-14, 0, 0), k=.2)
    g.tube([(0, -3.0, 2.9), (0, -4.7, 3.5), (0, -5.5, 4.7), (0, -6.5, 5.1)], [1.05, .74, .52, .60], n=10, k=.45)
    g.tube([(0, -5.8, 4.9), (0, -6.9, 5.4)], [.36, .40], n=2, op="s", k=.05)
    g.tube([(0, 3.1, 5.0), (0, 5.4, 5.3), (0, 5.7, 3.2), (0, 3.3, 1.7)], [.46, .42, .42, .46], n=12, k=.3)
    b = Group(BLUE, BLUE2, h=.13, tris=1500)
    b.torus((0, 0, 3.0), 3.62, .17, sq=(1, 1, 1.6)).torus((0, .1, 4.9), 3.17, .14)
    for i in range(12):
        a = i * 30 + 15
        b.ell((C(a) * 3.6, S(a) * 3.6, 3.95), (.30, .30, .46))
    lid = Group(BLUE, BLUE2, h=.13, tris=600)
    lid.lathe((0, 0, 0), [(1.75, 0), (1.6, .32), (.8, .72), (.02, .82)], e=(0, 0, 0)).ell((0, 0, 1.05), (.36, .36, .34), k=.05)
    for p in lid.prims:      # the lid has slid off and leans against it
        p.lo, p.hi = p.lo - 9, p.hi + 9
        fn, M = p.fn, rot((58, 0, 24))
        p.fn = (lambda fn: lambda q: fn((q - A(3.4, -2.1, .9)) @ M))(fn)
    m = moss(g, [(.9, 1.4, 6.3, 1.9), (-2.6, 1.2, 5.0, 1.3), (0, 5.2, 5.6, 1.0), (3.0, 1.5, 1.6, 1.4)], .11, .15, 620)
    build("teapot", [g, b, lid, m])


def crockery():
    """what a table that size had on it"""
    # ---- a cup on its side, one wall gone
    g = Group(CREAM, CREAM2, h=.16, tris=2200)
    g.lathe((0, 0, 0), [(1.6, 0), (1.7, .35), (2.6, .9), (3.3, 2.6), (3.45, 4.7)], wall=.42, k=.08)
    g.ell((0, 0, .75), (2.3, 2.3, .35), k=.1)
    g.tube([(3.0, 0, 3.9), (4.9, 0, 4.0), (5.0, 0, 2.0), (3.0, 0, 1.6)], [.34, .32, .32, .34], n=12, k=.2)
    g.rock((-2.6, -2.2, 4.6), (2.0, 1.8, 1.9), seed=71, cuts=9, op="s", k=.05)
    b = Group(CLAY, CLAY2, h=.13, tris=700).lathe((0, 0, 0), [(3.42, 3.5), (3.52, 3.9)], wall=.16)
    b.rock((-2.6, -2.2, 4.6), (2.0, 1.8, 1.9), seed=71, cuts=9, op="s", k=.02)
    m = moss(g, [(0, 0, 1.0, 1.9), (2.2, 2.1, 4.9, 1.3), (-.5, 3.3, 4.6, .8), (-2.4, 1.0, .9, 1.2)], .10, .14, 480)
    build("giant_cup", [g, b, m])
    reset()
    # ---- a spoon, long enough to walk up
    g = Group("#c4c8d4", "#7c8298", kind="shiny", h=.13, tris=1700)
    g.ell((0, -4.4, .55), (1.85, 2.6, .95)).ell((0, -4.4, 1.25), (1.55, 2.3, .95), op="s", k=.1)
    g.tube([(0, -2.2, .75), (0, .4, 1.7), (0, 4.0, 2.1), (0, 7.6, 1.6)], [.34, .30, .34, .62], n=14, flat=(1.7, 1, .8), k=.3)
    m = moss(g, [(0, 6.8, 1.9, 1.1), (.5, -5.9, .9, 1.3)], .07, .11, 240)
    build("giant_spoon", [g, m])
    reset()
    # ---- a jar taller than a house, with a crack in it
    g = jar(Group(CLAY, CLAY2, h=.17, tris=1500), 0, 1.9, 4.6, k=.08)
    for q in range(9):
        a = q * 40
        g.ell((C(a) * 1.9, S(a) * 1.9, 1.95), (.24, .24, .40), op="s", k=.08)
    for s in (1, -1):
        g.tube([(1.45 * s, 0, 3.35), (2.35 * s, 0, 3.6), (1.35 * s, 0, 4.2)], [.18, .17, .18], n=9, k=.1)
    m = moss(g, [(.3, .5, 4.6, 1.0), (-1.5, .8, .4, 1.1), (1.3, -1.0, 2.9, .7)], .08, .13, 260)
    build("jar_big", [g, m])
    reset()
    # ---- a tray with cups' rings on it, stood on end like a wall
    g = Group(OLD, OLD2, h=.14, tris=1300)
    g.torus((0, 0, 3.6), 4.0, .24, (90, 0, 0)).lathe((0, 0, 3.6), [(4.0, -.10), (4.0, .10), (.02, .10)], e=(90, 0, 0), k=.05)
    g.torus((0, -.16, 3.6), 2.6, .10, (90, 0, 0), k=.05).torus((1.6, -.16, 5.3), .8, .07, (90, 0, 0), k=.05)
    g.rock((3.4, 0, 6.6), (1.7, 1.5, 1.8), seed=77, cuts=8, op="s", k=.05)
    m = moss(g, [(-1.4, 0, 7.4, 1.7), (0, 0, -.2, 2.4), (-3.9, 0, 4.0, 1.0)], .10, .13, 300)
    build("giant_tray", [g, m])


def bells():
    """for calling them all to table"""
    g = Group(OLD, OLD2, h=.13, tris=1900)
    M = rot((0, 22, 0))
    g.lathe((0, 0, 0), [(3.0, 0), (2.85, .5), (2.15, 2.0), (1.85, 3.4), (1.45, 4.3), (.02, 4.7)], wall=.0, k=.08).torus((0, 0, .45), 2.86, .17, k=.08).torus((0, 0, 3.3), 1.93, .12, k=.08).torus((0, 0, 5.0), .52, .17, (90, 0, 0), k=.1)
    g.lathe((0, 0, -.6), [(2.5, 0), (1.85, 2.2), (1.5, 3.8), (.02, 4.3)], op="s", k=.05)
    for p in g.prims:
        p.lo, p.hi = p.lo - 2.5, p.hi + 2.5
        p.fn = (lambda fn: lambda q: fn((q - A(0, 0, .9)) @ M))(p.fn)
    m = moss(g, [(1.2, 0, 5.0, 1.3), (-2.6, .4, .8, 1.5), (.6, 2.0, 2.6, .9)], .10, .13, 360)
    build("great_bell", [g, m])
    reset()
    w = Group(WOOD, WOOD2, h=.09, tris=800)
    w.tube([(0, 0, -.6), (.05, 0, 2.2), (-.10, 0, 4.4)], [.20, .17, .14], n=6).tube([(-.12, 0, 4.2), (.7, 0, 4.75), (1.5, 0, 4.45)], [.14, .12, .08], n=8)
    c = Group(OLD, OLD2, h=.06, tris=700)
    for x, z, r in ((.72, 4.62, .30), (1.34, 4.42, .22), (.10, 4.45, .18)):
        c.lathe((x, 0, z - .25 - r * 2.2), [(r, 0), (r * .92, r * .4), (r * .62, r * 1.5), (.02, r * 2.0)], k=.02).cap((x, 0, z - .3), (x, 0, z), .02)
    r = Group("#d8503a", "#8a2a2a", h=.06, tris=260)
    r.tube([(-.02, .0, 3.9), (-.55, .1, 3.5), (-.75, .15, 2.8), (-1.15, .2, 2.5)], [.05, .16, .17, .05], n=8, flat=(1, .3, 1))
    build("chime_post", [w, c, r])


def pipes():
    g = Group(OLD, OLD2, h=.10, tris=1500)
    g.cap((0, 0, -.6), (0, 0, 3.4), .42).torus((0, 0, .7), .46, .12, k=.05).torus((0, 0, 2.6), .46, .12, k=.05)
    g.tube([(0, 0, 3.2), (0, 0, 4.3), (.9, 0, 4.6), (1.5, 0, 3.9), (1.5, 0, 3.4)], [.42, .40, .38, .36, .44], n=14, k=.05)
    g.torus((-.55, 0, 1.6), .36, .07, (0, 90, 0)).cap((-.6, 0, 1.6), (-.2, 0, 1.6), .07)
    m = moss(g, [(.5, 0, 4.7, .8), (0, 0, .1, .9), (.2, .3, 2.7, .5)], .07, .10, 240)
    build("pipe_col", [g, m])


def cask():
    """The way in: a barrel laid in the hill, big enough for a cart. It lies along y, its mouth at -y"""
    g = Group(WOOD, WOOD2, h=.17, tris=3000)
    N = 20
    for i in range(N):
        a = (i + .5) * 360 / N
        if 240 < a < 300:
            continue
        pts = [(C(a) * r, y, S(a) * r + 2.2) for y, r in ((-3.0, 3.25), (0, 3.62), (3.0, 3.25))]
        g.tube(pts, [.30, .32, .30], n=6, flat=(1, 1, 1), k=.0)
    # staves lie side by side: fill what is left between them
    def shell(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2] - 2.2
        r = np.sqrt(x * x + z * z)
        R = 3.40 - (y / 3.0) ** 2 * .37
        return np.maximum(np.maximum(np.abs(r - R) - .17, np.abs(y) - 3.0), -.1 - (z + 2.35))
    g.add(shell, A(-4, -3.2, -1.6), A(4, 3.2, 6.4), k=.02)
    h = Group(COP, COP2, kind="shiny", h=.13, tris=1100)
    for y, R in ((-2.75, 3.62), (-1.1, 3.90), (1.1, 3.90), (2.75, 3.62)):
        h.torus((0, y, 2.2), R, .15, (90, 0, 0), sq=(1, 1, 1.9))
    h.box((0, 0, -2.2), (6, 4, 1.7), op="s")
    # the lid stands open beside it
    d = Group(WOOD, WOOD2, h=.15, tris=700)
    d.lathe((5.3, -3.7, 2.35), [(2.9, -.16), (2.9, .16), (.02, .16)], e=(78, 0, 18), k=.03)
    d.lathe((5.3, -3.7, 2.35), [(.02, -.16), (2.9, -.16)], e=(78, 0, 18), k=.03)
    i = Group(COP, COP2, kind="shiny", h=.12, tris=500).torus((5.3, -3.7, 2.35), 2.85, .18, (78, 0, 18)).ell((5.2, -4.05, 2.4), (.5, .3, .5))
    m = moss(g, [(0, .3, 6.0, 2.4), (-3.2, 1.2, 4.4, 1.5), (3.3, 1.0, 4.0, 1.3)], .16, .16, 600)
    build("cask_door", [g, h, d, i, m])


def walls():
    """what the three mazes are made of. Each fills 3 by 3.3 by 3, standing on its own middle"""
    rng = random.Random(4)
    g = Group("#7fae4a", "#4c7c3a", h=.13, tris=900)
    g.box((0, 0, 0), (1.46, 1.46, 1.66), .06)
    shade = ["#8dbb52", "#5f9440", "#79aa48", "#4f8439"]
    for i in range(44):      # leaves, clipped by somebody who has other things to do
        s = [(1, 0), (-1, 0), (0, 1), (0, -1)][i % 4]
        t, z = (rng.uniform(-1.5, 1.5), rng.uniform(-1.6, 1.6)) if i > 11 else ((-1.45, 0, 1.45)[i // 4], (-1.6, 1.5, .2)[(i // 4 + i) % 3])
        g.ell((s[0] * 1.36 + s[1] * t, s[1] * 1.36 + s[0] * t, z), (.62, .62, .50) if i % 3 else (.46, .46, .40), k=.12, col=shade[i % 4 if i > 11 else (i // 4) % 4])
    for i in range(7):
        g.ell((rng.uniform(-1.2, 1.2), rng.uniform(-1.2, 1.2), 1.52), (.75, .75, .34), k=.15, col=shade[i % 3])
    f = Group("#ffd0dc", "#e87a9a", h=.075, tris=300)
    for i in range(12):
        s = [(1, 0), (-1, 0), (0, 1), (0, -1)][i % 4]
        t = rng.uniform(-1.2, 1.2)
        f.ell((s[0] * 1.84 + s[1] * t, s[1] * 1.84 + s[0] * t, rng.uniform(-1.2, 1.4)), (.15, .15, .15))
    build("m_hedge", [g, f])
    reset()
    w = Group("#8a6048", "#4a3030", h=.12, tris=700)
    w.box((0, 0, 0), (1.40, 1.40, 1.64), .04)
    for a in range(4):
        q = rot((0, 0, a * 90))
        for x in (-.70, .70):
            for z in (-.80, .80):
                c = q @ A(x, -1.42, z)
                w.ell(tuple(c), (.55, .55, .62), op="s", k=.05)
        for e in (-1.42, 0, 1.42):
            c = q @ A(e, -1.42, 0)
            w.box(tuple(c), (.09, .09, 1.65), .02, k=.02)
        for z in (-1.60, 0, 1.60):
            c = q @ A(0, -1.42, z)
            w.box(tuple(c), (1.45, .09, .08) if a % 2 == 0 else (.09, 1.45, .08), .02, k=.02)
    b = [Group(c, d, kind="glow", h=.09, tris=300) for c, d in (("#8ae0ff", "#3a8ad0"), ("#ffd27a", "#e0803a"), ("#b8a0ff", "#6a4ad0"))]
    for a in range(4):
        q = rot((0, 0, a * 90))
        for i, (x, z) in enumerate(((-.70, -.80), (.70, -.80), (-.70, .80), (.70, .80))):
            if (i + a * 3) % 5 == 4:
                continue
            c = q @ A(x, -1.16, z - .12)      # a round flask with a neck
            b[(i + a) % 3].ell(tuple(c), (.36, .36, .36)).cap(tuple(c), (c[0], c[1], c[2] + .58), .11, .13, k=.10)
    build("m_rack", [w] + b)
    reset()
    m = Group("#d8b080", "#9a6f50", h=.17, tris=420)
    m.box((0, 0, 0), (1.36, 1.36, 1.66), .12)
    j = Group(CLAY, CLAY2, h=.10, tris=1200)
    k = Group(CREAM, CREAM2, h=.10, tris=900)
    for a in range(4):
        q = rot((0, 0, a * 90))
        for i, x in enumerate((-.72, .72)):
            c = q @ A(x, -1.20, 0)
            for z in (-1.60, .05):
                (j if (i + a + (z > 0)) % 2 else k).lathe((c[0], c[1], z), [(.34, 0), (.60, .34), (.64, .72), (.44, 1.16), (.40, 1.30), (.52, 1.42), (.50, 1.50)], k=.03)
    build("m_jar", [m, j, k])


def riddle():
    """everything a cellar needs to keep out people who cannot think"""
    # ---- the stopper
    g = Group("#d8a874", "#94643f", h=.17, tris=1300)
    g.lathe((0, 0, 0), [(3.05, -1.5), (3.2, -1.2), (3.45, 1.2), (3.35, 1.5), (.02, 1.52)], e=(90, 0, 0), k=.05).lathe((0, 0, 0), [(.02, -1.52), (3.05, -1.5)], e=(90, 0, 0), k=.05)
    rng = random.Random(9)
    for i in range(26):
        a, r = rng.uniform(0, 360), rng.uniform(.4, 2.9)
        g.ell((C(a) * r, 1.52 * (-1) ** i, S(a) * r), (.20, .12, .16), op="s", k=.05)
    c = Group(COP, COP2, kind="shiny", h=.12, tris=700)
    for s in (1, -1):
        c.torus((0, 1.55 * s, 0), 1.25, .16, (90, 0, 0)).ell((0, 1.5 * s, 1.35), (.22, .16, .22))
    build("cork", [g, c])
    reset()
    # ---- a pot to brew in, open, on three feet
    g = Group("#5a5468", "#332c40", kind="shiny", h=.075, tris=1300)
    g.lathe((0, 0, 0), [(.55, .30), (1.02, .55), (1.14, .98), (.98, 1.34), (1.12, 1.48)], wall=.13, k=.03).ell((0, 0, .42), (.8, .8, .14), k=.05)
    for i in range(3):
        g.cap((C(i * 120 + 30) * .75, S(i * 120 + 30) * .75, .5), (C(i * 120 + 30) * .95, S(i * 120 + 30) * .95, -.02), .10, k=.05)
    build("brewpot", [g])
    reset()
    # ---- a barrel with a tap
    g = Group(WOOD, WOOD2, h=.075, tris=900)
    g.lathe((0, 0, .95), [(.58, -.82), (.72, 0), (.58, .82)], e=(90, 0, 0), k=.02).lathe((0, 0, .95), [(.02, -.76), (.58, -.76)], e=(90, 0, 0)).lathe((0, 0, .95), [(.58, .76), (.02, .76)], e=(90, 0, 0))
    for s in (1, -1):
        g.box((0, .45 * s, .18), (.62, .10, .18), .03, k=.02)
    c = Group(COP, COP2, kind="shiny", h=.05, tris=700)
    for y, r in ((-.62, .66), (-.22, .75), (.22, .75), (.62, .66)):
        c.torus((0, y, .95), r, .035, (90, 0, 0), sq=(1, 1, 1.6))
    c.cap((0, -.75, .62), (0, -1.16, .62), .075).cap((0, -1.08, .62), (0, -1.08, .40), .07).box((0, -1.0, .78), (.20, .045, .05), .02)
    build("tapcask", [g, c])
    reset()
    # ---- a bell on a stand
    w = Group(WOOD, WOOD2, h=.07, tris=500)
    for s in (1, -1):
        w.cap((.78 * s, 0, -.1), (.62 * s, 0, 2.0), .085)
    w.cap((-.85, 0, 1.98), (.85, 0, 1.98), .095)
    build("bellstand", [w])
    reset()
    g = Group("#f0e8dc", "#b0a498", kind="shiny", h=.05, tris=700)
    g.lathe((0, 0, -1.0), [(.52, 0), (.48, .12), (.36, .50), (.28, .78), (.02, .92)], k=.02).torus((0, 0, -.90), .50, .04, k=.02).cap((0, 0, -.1), (0, 0, .02), .04).ell((0, 0, -1.02), (.11, .11, .13))
    build("bell", [g])
    reset()
    # ---- a glass on a turning foot
    g = Group(COP, COP2, kind="shiny", h=.055, tris=900)
    g.lathe((0, 0, 0), [(.55, -.05), (.52, .14), (.20, .26), (.12, .80), (.16, .98)], k=.02).torus((0, 0, 1.42), .46, .055, (90, 0, 0), k=.02).cap((0, -.46, 1.42), (0, -.80, 1.42), .06, .02)
    l = Group("#bfe8ff", "#7ac0f0", kind="glow", h=.05, tris=320).ell((0, 0, 1.42), (.42, .13, .42))
    build("glassfoot", [g, l])
    reset()
    # ---- scales: what stands, what tips, and what hangs
    w = Group(WOOD, WOOD2, h=.075, tris=600)
    w.lathe((0, 0, 0), [(.75, -.05), (.70, .16), (.24, .34), (.15, 1.2), (.13, 2.45)], k=.03)
    build("scale_post", [w])
    reset()
    c = Group(COP, COP2, kind="shiny", h=.055, tris=700)
    c.cap((-1.75, 0, 0), (1.75, 0, 0), .075).ell((0, 0, 0), (.20, .16, .20), k=.03).cap((0, 0, 0), (0, 0, .5), .05, .02)
    build("scale_beam", [c])
    reset()
    c = Group(COP, COP2, kind="shiny", h=.036, tris=900)
    c.lathe((0, 0, -1.55), [(.50, 0), (.78, .10), (.84, .26)], wall=.07, k=.02).lathe((0, 0, -1.55), [(.52, .0), (.02, .02)], wall=.06, k=.02)
    for i in range(3):
        c.cap((C(i * 120 + 90) * .80, S(i * 120 + 90) * .80, -1.30), (0, 0, 0), .032)
    build("scale_pan", [c])
    reset()
    # ---- a jug
    g = Group(CLAY, CLAY2, h=.045, tris=600)
    g.lathe((0, 0, 0), [(.20, 0), (.32, .14), (.35, .32), (.24, .54), (.17, .64), (.22, .72)], k=.02).tube([(.30, 0, .30), (.52, 0, .42), (.20, 0, .62)], [.045, .042, .045], n=8, k=.02)
    build("jug", [g])
    reset()
    # ---- a slab to step on
    g = Group("#b8b4c4", "#77728a", h=.09, tris=220)
    g.box((0, 0, 0), (.88, .88, .12), .07)
    build("slab", [g])
    reset()
    # ---- a lamp with a chimney
    g = Group(COP, COP2, kind="shiny", h=.055, tris=800)
    g.lathe((0, 0, 0), [(.42, -.05), (.40, .10), (.16, .22), (.14, .55), (.34, .68), (.36, .80)], k=.02).lathe((0, 0, 1.50), [(.36, 0), (.30, .12), (.12, .30), (.02, .34)], k=.02)
    for i in range(4):
        g.cap((C(i * 90 + 45) * .32, S(i * 90 + 45) * .32, .75), (C(i * 90 + 45) * .32, S(i * 90 + 45) * .32, 1.55), .03)
    build("oillamp", [g])


FUN = dict(skytower=skytower, teapot=teapot, crockery=crockery, bells=bells, pipes=pipes, cask=cask, walls=walls, riddle=riddle)
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    for n in a:
        if n.startswith("view="):
            p, l = n[5:].split("|")
            preview(p, l.split(","))
        else:
            reset()
            FUN[n]()
