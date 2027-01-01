"""Walls, roofs and everything else that towns are put together from. One piece is two metres wide and half a storey (1.5 m) high,
its outside looks towards -y. Fields, carts and a ship as well."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
C, S = lambda a: math.cos(math.radians(a)), lambda a: math.sin(math.radians(a))
WOOD, WOOD2 = "#7a4c32", "#54342a"


def t_panel():
    g = Group("#f8ead0", "#ecd6ae", h=.045, tris=60).box((0, .02, 0), (1.0, .09, .75), .02)
    w = Group(WOOD, WOOD2, h=.03, tris=300)
    for z in (-.67, .67):
        w.box((0, -.05, z), (1.0, .10, .085), .03, k=.01)
    for x in (-.92, .92):
        w.box((x, -.05, 0), (.085, .10, .74), .03, k=.01)
    w.box((0, -.045, 0), (.065, .085, .98), .03, (0, 52, 0), k=.01)
    build("t_panel", [g, w])


def t_win():
    g = Group("#f8ead0", "#ecd6ae", h=.04, tris=120).box((0, .02, 0), (1.0, .09, .75), .02).box((0, 0, .06), (.36, .3, .46), .02, op="s", k=.01)
    w = Group(WOOD, WOOD2, h=.03, tris=620)
    for z in (-.67, .67):
        w.box((0, -.05, z), (1.0, .10, .085), .03, k=.01)
    for x in (-.92, .92):
        w.box((x, -.05, 0), (.085, .10, .74), .03, k=.01)
    for x in (-.38, .38):
        w.box((x, -.05, .06), (.05, .10, .50), .02, k=.01)
    for z in (-.42, .54):
        w.box((0, -.06, z), (.44, .12, .05), .02, k=.01)
    w.box((0, -.02, .06), (.022, .05, .46), .01, k=.0).box((0, -.02, .10), (.36, .05, .022), .01, k=.0)
    s = Group("#4f8f86", "#35666a", h=.03, tris=240)      # shutters, folded back
    for x in (-.62, .62):
        s.box((x, -.14, .06), (.18, .025, .44), .015)
        for i in range(4):
            s.box((x, -.17, -.26 + i * .21), (.13, .012, .05), .01, k=.005)
    b = Group("#8a5236", "#5e3628", h=.03, tris=80).box((0, -.27, -.50), (.42, .12, .09), .03)
    f = Group("#58a848", "#3a7a3a", h=.035, tris=200)
    for i in range(6):
        f.ell((-.34 + i * .136, -.28 - .04 * (i % 2), -.38 + .03 * (i % 3)), (.09, .09, .08), k=.02)
    r = Group("#ff6a7a", "#ffb03a", h=.028, tris=150)
    for i in range(5):
        r.ell((-.30 + i * .15, -.33 - .03 * (i % 2), -.31 + .025 * (i % 3)), .04, k=.002)
    build("t_win", [g, w, s, b, f, r, Group("#ffe9a0", "#ffc05a", kind="glow", h=.04, tris=12).box((0, .05, .06), (.36, .05, .46), .005)])


def shift(g, by):
    """so that the middle of a piece is where its middle is"""
    by = A(*by)
    for q in g.prims:
        q.fn, q.lo, q.hi = (lambda p, f=q.fn: f(p - by)), q.lo + by, q.hi + by
    return g


def wedge(g, b, h, th, y=0., **kw):
    """an upright triangle: 2b wide, h high, standing on z = 0"""
    b, h = float(b), float(h)
    L = math.hypot(b, h)

    def fn(p):
        x = np.abs(p[..., 0])
        d = np.maximum((x * h + p[..., 2] * b - b * h) / L, -p[..., 2])
        return np.maximum(d, np.abs(p[..., 1] - y) - th)
    return g.add(fn, A(-b, y - th, 0), A(b, y + th, h), **kw)


def t_gable():
    g = wedge(Group("#f8ead0", "#ecd6ae", h=.06, tris=60), 3.4, 3.6, .09, .02)
    w = Group(WOOD, WOOD2, h=.045, tris=520)
    w.box((0, -.05, .09), (3.3, .10, .09), .03).box((0, -.05, 1.7), (.09, .10, 1.7), .03, k=.01).box((0, -.05, 1.45), (1.9, .10, .08), .03, k=.01)
    a = math.degrees(math.atan2(3.6, 3.4))
    for s in (-1, 1):
        w.box((s * 1.66, -.05, 1.72), (2.42, .10, .09), .03, (0, s * a, 0), k=.01).box((s * 1.0, -.045, .78), (.92, .085, .07), .03, (0, s * -42, 0), k=.01)
    b = Group("#ffe9a0", "#ffc05a", kind="glow", h=.05, tris=40).ell((0, -.10, 2.1), (.27, .08, .27))
    w.torus((0, -.12, 2.1), .29, .07, (90, 0, 0), k=.01)
    build("t_gable", [shift(q, (0, 0, -1.3)) for q in (g, w, b)])


def w_gable():
    g = Group("#b98a5e", "#7c5642", h=.05, tris=420)
    for i in range(13):
        x = -3.0 + i * .5
        g.box((x, 0, (3.6 - abs(x) * 3.6 / 3.4) / 2 - .04), (.24, .08, max(.12, (3.6 - (abs(x) + .1) * 3.6 / 3.4) / 2)), .03, k=.0)
    a = math.degrees(math.atan2(3.6, 3.4))
    for s in (-1, 1):
        g.box((s * 1.66, -.05, 1.70), (2.42, .12, .10), .03, (0, s * a, 0), k=.0)
    build("w_gable", [shift(g, (0, 0, -1.3))])


def ashlar(name, deep, rows, per, tris, cols=("#d8d0c2", "#a89ea2"), seed=1, r=.05):
    rng = random.Random(seed)
    g = Group(cols[0], cols[1], h=.035, tris=tris)
    g.box((0, .02, 0), (1.0, deep - .05, .75), .01)
    H = 1.5 / rows
    for y in range(rows):
        cuts = [-1.0] + [-1 + 2 * (i + (.5 if y % 2 else 0) + rng.uniform(-.1, .1)) / per for i in range(1 - y % 2, per) if -.85 < -1 + 2 * (i + (.5 if y % 2 else 0)) / per < .85] + [1.0]
        for a, b in zip(cuts[:-1], cuts[1:]):
            v = rng.uniform(.93, 1.05)
            g.box(((a + b) / 2, 0, -.75 + (y + .5) * H), ((b - a) / 2 - .012, deep + rng.uniform(-.012, .02), H / 2 - .012), r, k=.004)
    build(name, [g])


def t_stone():
    ashlar("t_stone", .17, 4, 4, 520)


def r_wall():
    ashlar("r_wall", .70, 3, 3, 440, ("#cfc8be", "#9a929c"), 5, .07)


def r_top():
    g = Group("#cfc8be", "#9a929c", h=.045, tris=260).box((0, 0, -.42), (1.0, .78, .13), .05).box((0, .0, -.22), (1.0, .26, .16), .05)
    for x in (-.5, .5):
        g.box((x, 0, .16), (.31, .27, .36), .06, k=.01)
        g.box((x, 0, .52), (.35, .31, .07), .04, k=.01)
    build("r_top", [g])


def tiles(name, c1, c2, snow=False, tris=560, slid=False):
    """a piece of roof: 2 wide, 1.7 up the slope (y), its upper side is +z and its foot is at -y"""
    g = Group(c1, c2, h=.032, tris=tris)
    g.box((0, 0, -.03), (1.0, .85, .035), .02)
    for r in range(4):
        y = -.85 + r * .425 + .20
        for i in range(5):
            x = -1.0 + (i + (.5 if r % 2 == 0 else .0)) * .4
            if x < -.95 or x > .99:
                continue
            w = .19 if abs(x) < .85 else .15
            g.box((x if abs(x) < .85 else x - .04 * (1 if x > 0 else -1), y, .055), (w, .255, .035), .03, (6, 0, 0), k=.004).ell((x if abs(x) < .85 else x - .04 * (1 if x > 0 else -1), y - .22, .07), (w * .96, .11, .042), (6, 0, 0), k=.02)
    G = [g]
    if snow:
        s = Group("#ffffff", "#c8dcf4", h=.045, tris=260 if not slid else 420)
        if slid:      # half of it has come off the eaves, in tongues
            s.box((0, .52, .15), (1.0, .36, .12), .10)
            for i, (x, y, r) in enumerate(((-.84, .10, .20), (-.46, -.12, .24), (-.06, .16, .22), (.36, -.26, .22), (.78, .02, .24))):
                s.cap((x, .5, .13), (x, y, .115), r, r * .86, k=.10)
            return build(name, [g, shift(s, (0, 0, .01))])
        s.box((0, .06, .16), (1.0, .80, .11), .09)
        for i in range(5):
            s.ell((-.82 + i * .41, -.72 - .05 * (i % 2), .10), (.23, .17, .13), k=.08)
        G.append(s)
    build(name, G)


def t_roof():
    tiles("t_roof", "#ffffff", "#c2aebc")      # white: the game gives every roof its own colour


def s_roof():
    tiles("s_roof", "#6a5a60", "#453c48", True, 200)


def s_roofb():
    tiles("s_roofb", "#4a78d8", "#2c4a9a", True, 260, True)


def s_roofp():
    tiles("s_roofp", "#9a5a90", "#643a68", True, 260, True)


def s_rooft():
    tiles("s_rooft", "#48a0a0", "#2c686e", True, 260, True)


def s_roofr():
    tiles("s_roofr", "#b4563e", "#74342c", True, 260, True)


def woodpile():
    w = Group("#9a6a42", "#5e3c28", h=.03, tris=900)
    e = Group("#e8c48c", "#c89a62", h=.026, tris=700)
    rng = random.Random(3)
    for r in range(4):
        for i in range(7 - r % 2):
            x, z, q = -.84 + (r % 2) * .14 + i * .28, .15 + r * .245, rng.uniform(.115, .14)
            w.cap((x, -.36, z), (x, .36, z), q, q * .96, k=.01)
            for s in (-1, 1):
                e.ell((x, s * (.36 + q * .62), z), (q * .72, .055, q * .72), k=.0)
    p = Group(WOOD, WOOD2, h=.03, tris=160)
    for x in (-1.06, 1.06):
        for y in (-.3, .3):
            p.box((x, y, .52), (.05, .05, .62), .02, k=.0)
    build("woodpile", [w, e, p])


def snowman():
    s = Group("#ffffff", "#bcd2f0", h=.04, tris=520).ell((0, 0, .36), (.46, .44, .40)).ell((0, 0, .92), (.33, .32, .31), k=.05).ell((0, 0, 1.36), (.235, .23, .225), k=.04)
    k = Group("#2a2430", h=.024, tris=260)
    for x in (-.085, .085):
        k.ell((x, -.205, 1.42), (.03, .03, .034), k=.0)
    for z in (.80, .94, 1.07):
        k.ell((0, -.325 if z < 1.0 else -.29, z), .034, k=.0)
    o = Group("#ff8a30", "#d85a1c", h=.02, tris=80).cap((0, -.21, 1.35), (.02, -.46, 1.33), .042, .012)
    a = Group(WOOD, WOOD2, h=.022, tris=240)
    for x in (-1, 1):
        a.tube([(x * .26, 0, 1.0), (x * .56, -.05, 1.14), (x * .74, -.08, 1.32)], [.026, .022, .014], n=5, k=.0).cap((x * .60, -.06, 1.17), (x * .78, -.10, 1.16), .015, .010, k=.0)
    c = Group("#d8434e", "#93283a", h=.026, tris=260).torus((0, 0, 1.15), .235, .062).box((.13, -.27, .98), (.062, .034, .17), .03, (4, 0, 6), k=.01)
    h = Group("#4a5ab0", "#2f3a78", h=.03, tris=200).lathe((0, 0, 1.50), [(.25, 0), (.24, .07), (.18, .20), (.05, .30)], k=.01).ell((0, 0, 1.82), .075, k=.0)
    build("snowman", [s, k, o, a, c, h])


def washline():
    p = Group(WOOD, WOOD2, h=.03, tris=260)
    for x in (-1.7, 1.7):
        p.cap((x, 0, -.3), (x, 0, 1.95), .055, .045).cap((x, -.28, 1.82), (x, .28, 1.82), .032, .032, k=.0)
    r = Group("#e8dcc0", "#a8987c", h=.024, tris=200).tube([(-1.7, 0, 1.86), (0, 0, 1.70), (1.7, 0, 1.86)], [.014, .014, .014], n=8, k=.0)
    G = [p, r]
    for i, (x, w, h, c1, c2) in enumerate(((-1.12, .30, .42, "#f4f0ea", "#c4c0d0"), (-.38, .26, .30, "#d8545e", "#96303e"), (.30, .32, .46, "#5a88d8", "#38549a"), (1.08, .28, .34, "#f2c85a", "#c08a34"))):
        z = 1.72 + .10 * (abs(x) / 1.7) ** 2
        G.append(Group(c1, c2, h=.03, tris=120).box((x, 0, z - h), (w, .022, h), .02, (3 - 2 * i, 0, 2 * (i % 2) - 1)))
    build("washline", G)


def fishrack():
    p = Group(WOOD, WOOD2, h=.03, tris=420)
    for x in (-1.1, 1.1):
        for y in (-.42, .42):
            p.cap((x, y, -.15), (x, -y * .12, 1.75), .045, .04, k=.0)
    for z in (1.62, 1.14):
        p.cap((-1.25, 0, z), (1.25, 0, z), .035, .035, k=.0)
    f = Group("#b8c8d8", "#6a7c98", h=.026, tris=800)
    for r, z in enumerate((1.60, 1.12)):
        for i in range(6):
            x = -.9 + i * .36 + r * .1
            f.ell((x, 0, z - .22), (.065, .035, .17), k=.0).ell((x, 0, z - .42), (.085, .018, .055), k=.02)
    build("fishrack", [p, f])


def t_thatch():
    g = Group("#e0b860", "#a87c3a", h=.04, tris=420)
    g.box((0, 0, .06), (1.0, .85, .13), .08)
    rng = random.Random(4)
    for r in range(3):
        for i in range(9):
            x = -.92 + i * .23 + rng.uniform(-.03, .03)
            g.tube([(x, -.28 + r * .56, .20), (x, -.60 + r * .56, .19), (x + rng.uniform(-.04, .04), -.90 + r * .50, .10)], [.07, .085, .03], n=4, k=.03)
    build("t_thatch", [g])


def a_wall():
    build("a_wall", [Group("#f0c08a", "#c88a5c", h=.05, tris=130).box((0, 0, 0), (1.02, .22, .77), .12, k=.02).ell((.4, -.16, .2), (.5, .10, .35), k=.1).ell((-.5, -.15, -.3), (.4, .10, .3), k=.1)])


def a_win():
    g = Group("#f0c08a", "#c88a5c", h=.04, tris=260).box((0, 0, 0), (1.02, .22, .77), .12).box((0, 0, -.02), (.27, .5, .30), .05, op="s", k=.05).ell((0, 0, .27), (.27, .5, .2), op="s", k=.05)
    w = Group(WOOD, WOOD2, h=.03, tris=280)
    for i in range(4):      # roof beams stick out
        w.cap((-.75 + i * .5, .1, .64), (-.75 + i * .5, -.46, .64), .062, .056, k=.0)
    for x in (-.12, .12):
        w.box((x, -.08, 0), (.02, .02, .42), .01, k=.0)
    w.box((0, -.08, .02), (.26, .02, .02), .01, k=.0)
    build("a_win", [g, w, Group("#ffdf90", "#ffae4a", kind="glow", h=.04, tris=12).box((0, .12, .05), (.28, .05, .40), .005)])


def a_top():
    """the rim of a flat roof"""
    g = Group("#f0c08a", "#c88a5c", h=.05, tris=150).box((0, 0, -.12), (1.02, .22, .24), .10)
    for x in (-.66, 0, .66):
        g.box((x, 0, .14), (.20, .21, .20), .10, k=.10)
    build("a_top", [g])


def a_flat():
    build("a_flat", [Group("#e2ac78", "#b87c54", h=.06, tris=90).box((0, 0, 0), (1.02, 1.02, .11), .05)])


def quarter(name, prof, c1, c2, folds, tris, extra=None, wall=.10):
    """a quarter of something round: radius 1, height 1"""
    g = Group(c1, c2, h=.026, tris=tris).lathe((0, 0, 0), prof, wall=wall)
    if extra:
        extra(g)
    g.box((0, 1.2, .5), (3, 1.2, 3), .0, op="s", k=.001).box((-1.2, 0, .5), (1.2, 3, 3), .0, op="s", k=.001)
    build(name, [shift(g, (-.42, .42, -.4))])


def q_dome():
    quarter("q_dome", [(1.0, 0), (1.0, .06), (.96, .30), (.84, .56), (.62, .79), (.33, .94), (.03, 1.0)], "#ffffff", "#c4b4b8", 0, 260)


def q_onion():
    quarter("q_onion", [(.80, 0), (.92, .06), (1.0, .20), (.95, .36), (.70, .54), (.36, .70), (.14, .84), (.02, 1.0)], "#ffffff", "#b4a8c0", 0, 340)


def q_cone():
    g = Group("#ffffff", "#bcaab8", h=.022, tris=640)
    for r in range(7):      # skirts of tiles, one over the other
        z = r / 7.6
        g.lathe((0, 0, 0), [(1.08 * (1 - z), z - .012), (1.02 * (1 - z), z + .05), (max(.02, 1.0 * (1 - z) - .17), min(1.0, z + .19))], k=.004)
    g.box((0, 1.2, .5), (3, 1.2, 3), .0, op="s", k=.001).box((-1.2, 0, .5), (1.2, 3, 3), .0, op="s", k=.001)
    build("q_cone", [shift(g, (-.42, .42, -.4))])


def l_log():
    g = Group("#a8703f", "#6e4630", h=.032, tris=420)
    for i in range(5):
        g.cap((-1.06, 0, -.6 + i * .3), (1.06, 0, -.6 + i * .3), .165, .165, k=.012)
    e = Group("#e8c08a", "#c89a66", h=.03, tris=160)
    for i in range(5):
        for s in (-1, 1):
            e.ell((s * 1.215, 0, -.6 + i * .3), (.02, .12, .12), k=.0)
    m = Group("#7fae4a", "#567f3c", h=.035, tris=80).ell((.45, -.10, -.42), (.30, .08, .06), k=.03).ell((-.5, -.10, .18), (.24, .08, .05), k=.03)
    build("l_log", [g, e, m])


def l_win():
    g = Group("#a8703f", "#6e4630", h=.032, tris=460)
    for i in range(5):
        g.cap((-1.06, 0, -.6 + i * .3), (1.06, 0, -.6 + i * .3), .165, .165, k=.012)
    g.box((0, 0, .02), (.42, .6, .42), .01, op="s", k=.01)
    w = Group("#6a4030", "#4a2c28", h=.03, tris=300)
    for x in (-.44, .44):
        w.box((x, -.04, .02), (.06, .19, .48), .02, k=.0)
    for z in (-.44, .48):
        w.box((0, -.05, z), (.54, .21, .06), .02, k=.0)
    w.box((0, -.02, .02), (.022, .05, .42), .01, k=.0).box((0, -.02, .02), (.42, .05, .022), .01, k=.0)
    build("l_win", [g, w, Group("#ffe9a0", "#ffb84a", kind="glow", h=.04, tris=12).box((0, .06, .02), (.42, .05, .42), .005)])


def b_wall():
    g = Group("#d8c06a", "#8f9a4a", h=.028, tris=620)
    rng = random.Random(3)
    for i in range(13):
        x = -.93 + i * .155
        g.cap((x, 0, -.76), (x, 0, .76 + rng.uniform(-.0, .05)), .078, .074, k=.004)
        for z in (-.35 + (i % 3) * .1, .30 + (i % 2) * .12):
            g.torus((x, 0, z), .072, .016, k=.004)
    r = Group("#8a5a38", "#5e3a28", h=.026, tris=140)
    for z in (-.55, .55):
        r.cap((-1.0, -.10, z), (1.0, -.10, z), .034, .034, k=.0)
    build("b_wall", [g, r])


def b_roof():
    g = Group("#6fae46", "#3c7440", h=.03, tris=620)
    g.box((0, 0, .0), (1.0, .85, .04), .03)
    for r in range(3):
        for i in range(5):
            x = -.84 + i * .42 + (.12 if r % 2 else -.04)
            y = .62 - (2 - r) * .56
            g.tube([(x, y + .28, .10), (x + .02, y - .10, .15), (x + .05, y - .46, .02)], [.05, .20, .02], n=6, flat=(1, 1, 2.6), k=.012)
    build("b_roof", [g])


def w_plank():
    g = Group("#b98a5e", "#7c5642", h=.03, tris=420)
    rng = random.Random(8)
    for i in range(8):
        g.box((-.875 + i * .25, rng.uniform(-.02, .02), 0), (.118, .07, .75), .025, (0, 0, 0), k=.0)
    for z in (-.5, .5):
        g.box((0, .08, z), (1.0, .05, .08), .02, k=.0)
    build("w_plank", [g])


def w_win():
    g = Group("#b98a5e", "#7c5642", h=.03, tris=420)
    for i in range(8):
        g.box((-.875 + i * .25, 0, 0), (.118, .07, .75), .025, k=.0)
    g.box((0, 0, .04), (.30, .4, .30), .01, op="s", k=.005)
    t = Group("#f4ecdc", "#c8bcb4", h=.03, tris=300).torus((0, -.06, .04), .36, .065, (90, 0, 0))
    t.box((0, -.03, .04), (.02, .03, .33), .01, k=.0).box((0, -.03, .04), (.33, .03, .02), .01, k=.0)
    build("w_win", [g, t, Group("#ffe9a0", "#ffb84a", kind="glow", h=.04, tris=12).box((0, .05, .04), (.31, .05, .31), .005)])


def t_awning():
    G = [Group("#fff4e0", "#e8d4c0", h=.03, tris=200), Group("#e0506a", "#a83454", h=.03, tris=200)]
    for i in range(6):
        x = -.833 + i * .333
        G[i % 2].box((x, .02, .08), (.165, .60, .045), .03, (24, 0, 0), k=.0).ell((x, -.55, -.20), (.155, .055, .13), k=.01)
    build("t_awning", G)


# ------------------------------------------------------------------ fields
def crop(name, G):
    build(name, G)


def c_wheat():
    g = Group("#f0c850", "#a8963a", h=.026, tris=900)
    rng = random.Random(2)
    for i in range(34):
        x, y = -.95 + (i % 17) * .118 + rng.uniform(-.04, .04), (-.2 if i < 17 else .2) + rng.uniform(-.1, .1)
        a, H = rng.uniform(0, 360), rng.uniform(.72, .95)
        t = (x + C(a) * .10, y + S(a) * .10, H)
        g.tube([(x, y, -.1), (x, y, H * .6), t], [.02, .02, .022], n=3, k=.0)
        g.ell((t[0] + C(a) * .02, t[1] + S(a) * .02, H + .07), (.042, .042, .115), k=.01)
    build("c_wheat", [g])


def c_cabbage():
    g = Group("#8fd06a", "#3f8a56", h=.026, tris=900)
    for j in range(3):
        x = -.68 + j * .68
        g.ell((x, 0, .17), (.16, .16, .15))
        for k in range(8):
            a = k * 45 + j * 20
            g.ell((x + C(a) * .19, S(a) * .19, .13), (.15, .13, .028), (0, -38, a), k=.012)
    build("c_cabbage", [g])


def c_pumpkin():
    o = Group("#ff9a2e", "#d0541e", h=.028, tris=700)
    v = Group("#5fa444", "#366e38", h=.026, tris=620)
    for j, (x, y, s) in enumerate(((-.62, .05, 1.0), (.10, -.12, .72), (.72, .10, .9))):
        for k in range(7):
            a = k * 51.4
            o.ell((x + C(a) * .13 * s, y + S(a) * .13 * s, .19 * s), (.13 * s, .13 * s, .20 * s), k=.02)
        v.tube([(x, y, .34 * s), (x + .02, y, .46 * s), (x + .08, y - .03, .50 * s)], [.04, .03, .025], n=4, k=.0)
        for k in range(3):
            a = k * 120 + j * 47
            v.ell((x + C(a) * .34, y + S(a) * .30, .13), (.15, .13, .022), (0, -14, a), k=.0)
    v.tube([(-1, .1, .03), (-.4, -.2, .05), (.2, .2, .05), (1, -.1, .03)], [.022, .025, .025, .02], n=12, k=.0)
    build("c_pumpkin", [o, v])


def c_corn():
    g = Group("#7cc04a", "#3c7a3c", h=.03, tris=1000)
    y_ = Group("#ffd84a", "#e8a02a", h=.026, tris=200)
    rng = random.Random(6)
    for j in range(4):
        x, H = -.75 + j * .5, rng.uniform(1.55, 1.85)
        g.tube([(x, 0, -.1), (x + .02, 0, H * .5), (x, 0, H)], [.036, .032, .016], n=4, k=.0)
        for k in range(6):
            a, z = k * 137 + j * 40, .3 + k * .22
            g.tube([(x, 0, z), (x + C(a) * .22, S(a) * .22, z + .22), (x + C(a) * .44, S(a) * .44, z + .02)], [.03, .062, .008], n=5, flat=(1, 1, 2.2), k=.0)
        y_.ell((x + .07, -.05, H * .56), (.06, .06, .15), (0, 18, 0), k=.0)
    build("c_corn", [g, y_])


def scarecrow():
    w = Group(WOOD, WOOD2, h=.03, tris=200).cap((0, 0, -.2), (0, 0, 1.75), .05, .045).cap((-.72, 0, 1.32), (.72, 0, 1.32), .04, .04, k=.0)
    c = Group("#5a7ad0", "#3a4a94", h=.03, tris=500).lathe((0, 0, .55), [(.30, 0), (.24, .4), (.20, .75), (.10, .92)], folds=6, amp=.10)
    for s in (-1, 1):
        c.cap((s * .12, 0, 1.33), (s * .58, 0, 1.30), .10, .13, k=.05)
    s_ = Group("#e8c060", "#b08838", h=.028, tris=700).ell((0, 0, 1.68), (.19, .19, .20))
    for s in (-1, 1):
        for k in range(4):
            s_.cap((s * .60, 0, 1.30), (s * .80, S(k * 90) * .08, 1.30 + C(k * 90) * .08), .03, .012, k=.0)
    s_.lathe((0, 0, 1.78), [(.36, 0), (.20, .05), (.15, .22), (.05, .34)], k=.01)
    r = Group("#e0506a", "#a83454", h=.025, tris=120).torus((0, 0, 1.47), .13, .05)
    b = Group("#2a2030", h=.02, tris=80).ell((.07, -.175, 1.70), .026).ell((-.07, -.175, 1.70), .026).tube([(-.07, -.178, 1.60), (0, -.19, 1.575), (.07, -.178, 1.60)], [.01, .012, .01], n=5, k=.0)
    build("scarecrow", [w, c, s_, r, b])


def trough():
    g = Group("#a87848", "#6e4a34", h=.03, tris=420).box((0, 0, .34), (.95, .32, .22), .04).box((0, 0, .46), (.86, .23, .22), .03, op="s", k=.01)
    for x in (-.7, .7):
        g.box((x, 0, .10), (.07, .30, .16), .03, k=.0)
    build("trough", [g, Group("#6ac8e0", "#3a8ac0", h=.05, tris=40).box((0, 0, .44), (.86, .23, .03), .01)])


def planter():
    g = Group("#d8d0c2", "#a89ea2", h=.03, tris=260).box((0, 0, .26), (.85, .38, .26), .06).box((0, 0, .50), (.90, .43, .05), .03, k=.01)
    b = Group("#4f9a48", "#2f6e3c", h=.05, tris=400)
    f = Group("#ffd25a", "#ff7a9a", h=.032, tris=300)
    rng = random.Random(5)
    for i in range(9):
        x, y = -.68 + i * .17, rng.uniform(-.16, .16)
        b.ell((x, y, .66), (.18, .20, .19), k=.05)
        f.ell((x + .03, y - .13, .78 + rng.uniform(-.04, .06)), .055, k=.0)
    build("planter", [g, b, f])


def bench():
    g = Group("#a87848", "#6e4a34", h=.028, tris=300)
    for y in (-.16, .02, .20):
        g.box((0, y, .46), (.90, .075, .03), .02, k=.0)
    for z in (.68, .86):
        g.box((0, .33, z), (.90, .03, .07), .02, k=.0)
    i = Group("#4a4658", "#302c40", h=.026, tris=300)
    for x in (-.68, .68):
        i.tube([(x, -.22, 0), (x, -.20, .42), (x, .24, .42), (x, .36, .95)], [.04, .035, .035, .03], n=9, k=.0).cap((x, .24, .42), (x, .30, 0), .035, .04, k=.0)
    build("bench", [g, i])


def flagpole():
    g = Group("#e8dcc8", "#a89a9a", h=.05, tris=260).tube([(0, 0, -.3), (0, 0, 7.4)], [.11, .06], n=1).ell((0, 0, .1), (.32, .32, .22))
    y = Group("#ffd25a", "#d8903a", h=.04, tris=120).ell((0, 0, 7.5), .15)
    f = Group("#3f62c8", "#2c3f94", h=.05, tris=420)
    for i in range(12):
        f.box((.12 + i * .2, .13 * math.sin(i * .62), 6.6 - i * .012), (.125, .06, .55 - i * .008), .05, (0, 0, 32 * math.cos(i * .62)), k=.03)
    build("flagpole", [g, y, f])


def ship():
    """a merchant ship, 15 m long, keel at 0, bow towards -y"""
    h = Group("#9a5f3c", "#5c3830", h=.13, tris=3000)
    h.ell((0, 0, 2.6), (2.3, 7.4, 2.7)).box((0, 0, 4.6), (4, 9, 1.6), .1, op="s", k=.15)
    h.box((0, 5.0, 3.3), (1.75, 1.9, 1.25), .3, k=.4).tube([(0, -6.2, 2.6), (0, -7.6, 3.6), (0, -9.4, 4.7)], [.36, .24, .10], n=6, k=.4)
    h.ell((0, -.6, 3.4), (1.75, 5.0, .85), op="s", k=.12)
    t = Group("#f0dcb0", "#c8a070", h=.10, tris=900)
    for s in (-1, 1):
        t.tube([(s * .5, -6.7, 3.15), (s * 1.75, -4, 3.0), (s * 2.28, 0, 2.95), (s * 1.9, 4, 3.05), (s * 1.4, 6.5, 3.3)], [.13, .14, .14, .14, .13], n=16, k=.02)
    m = Group("#c89a66", "#8a6040", h=.09, tris=600).cap((0, -.8, 1.4), (0, -.8, 12.6), .24, .12).cap((0, 3.4, 1.4), (0, 3.4, 9.6), .20, .10, k=.0)
    m.cap((-3.1, -.95, 10.7), (3.1, -.95, 10.7), .11, .11, k=.0).cap((-3.4, -.95, 5.4), (3.4, -.95, 5.4), .11, .11, k=.0).cap((-2.1, 3.3, 8.4), (2.1, 3.3, 8.4), .09, .09, k=.0)
    s_ = Group("#fff4e2", "#e0cab4", h=.12, tris=1200)
    s_.box((0, -1.7, 8.05), (3.0, 1.0, 2.55), .3).box((0, -.55, 8.05), (3.6, 1.35, 3), .4, op="s", k=.25)
    s_.box((0, 2.75, 6.9), (2.0, .7, 1.45), .3, k=.0).box((0, 3.55, 6.9), (2.6, 1.0, 1.9), .3, op="s", k=.2)
    r = Group("#d8485e", "#8a2a4a", h=.09, tris=260).tube([(.1, -.8, 12.4), (.9, -.7, 12.3), (1.9, -.95, 12.2)], [.34, .24, .04], n=8, flat=(1, 6, 1))
    y = Group("#ffe9a0", "#ffb84a", kind="glow", h=.07, tris=160).box((-.8, 6.86, 3.5), (.32, .1, .3), .05).box((.8, 6.86, 3.5), (.32, .1, .3), .05, k=.0)
    build("ship", [h, t, m, s_, r, y])


PALE = "#dccfb8"


def hard(name, parts, kind="ward"):
    """straight edges and flat sides. parts: (outline in a plane, which way it is drawn out, from, to, colour)"""
    V, F, K = [], [], []
    for pts, ax, lo, hi, col in parts:
        o, n = len(V), len(pts)
        put = {"z": lambda p, h: (p[0], p[1], h), "y": lambda p, h: (p[0], h, p[1])}[ax]
        V += [put(p, lo) for p in pts] + [put(p, hi) for p in pts]
        fs = [(o + i, o + (i + 1) % n, o + n + (i + 1) % n, o + n + i) for i in range(n)]
        fs += [tuple(o + n - 1 - i for i in range(n)), tuple(o + n + i for i in range(n))]
        area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
        if (area < 0) != (ax == "y"):
            fs = [f[::-1] for f in fs]
        F += fs
        K += [col] * (2 * n)
    me = bpy.data.meshes.new(name)
    me.from_pydata(V, [], F)
    me.update()
    at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, c in enumerate(K):
        at.data[i].color = (*lin(c), 1)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(bpy.data.materials.get(kind) or bpy.data.materials.new(kind))
    return ob


def quad(x0, x1, y0, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


RIBS = (-5.25, -1.75, 1.75, 5.25)


def wd_block():
    """a piece of the great walls: 14 m wide, 10 high, 10 thick. Smooth, with upright ribs, as if it had been poured and not built"""
    o = [(-7, -4.4)]
    for x in RIBS:
        o += [(x - .85, -4.4), (x - .55, -5.0), (x + .55, -5.0), (x + .85, -4.4)]
    o += [(7, -4.4)]
    o += [(-x, -y) for x, y in o]
    build("wd_block", [], extra=[hard("a", [(o, "z", -5, 5, PALE)])])


def wd_top():
    """the low wall along its edge, seen from outside. One walks .65 below the middle"""
    p = [(quad(-7, 7, -.40, .40), "z", -1.2, .45, PALE), (quad(-7, 7, -.58, -.20), "z", -.72, -.30, "#cbbba2")]
    for x in RIBS:
        p.append((quad(x - 1.0, x + 1.0, -.40, .40), "z", .45, 1.2, PALE))
        p.append((quad(x - .75, x + .75, -.50, -.3), "z", -1.2, -.72, "#bfad94"))
    build("wd_top", [], extra=[hard("a", p)])


def wd_arch():
    """a way through, 20 m high with everything. Its middle is the middle of the solid part above the curve, 16 m up"""
    R, top, low = 6.3, 4.0, -24.0
    an = [180 - i * 15 for i in range(13)]
    an = sorted(set(an + [63.435, 116.565]), reverse=True)
    inn = [(-R, low)] + [(C(a) * R, -10 + S(a) * R) for a in an] + [(R, low)]
    out = [(-7, low)] + [(lambda t: (C(a) * t, -10 + S(a) * t))(min(7 / max(abs(C(a)), 1e-6), 14 / max(S(a), 1e-6))) for a in an] + [(7, low)]
    p = [([inn[i], out[i], out[i + 1], inn[i + 1]], "y", -4.4, 4.4, PALE) for i in range(len(inn) - 1)]
    for s in (-1, 1):
        for x in RIBS:
            p.append((quad(x - .55, x + .55, -2.2 if abs(x) < 3 else -4.0, top), "y", *sorted((s * 4.4, s * 5.0)), PALE))
        for i in range(12):
            a, b = 180 - i * 15 - .8, 180 - (i + 1) * 15 + .8
            p.append(([(C(a) * (R - .12), -10 + S(a) * (R - .12)), (C(a) * (R + 1.0), -10 + S(a) * (R + 1.0)), (C(b) * (R + 1.0), -10 + S(b) * (R + 1.0)), (C(b) * (R - .12), -10 + S(b) * (R - .12))], "y", *sorted((s * 4.3, s * 4.85)), "#b3a08a" if i % 2 else "#bfad96"))
    w = []                              # the gate, pulled up
    for x in range(-5, 6):
        h = -10 + (R ** 2 - (x * 1.05) ** 2) ** .5
        w.append((quad(x * 1.05 - .16, x * 1.05 + .16, -6.6, h + .1), "y", -.16, .16, "#4a3a34"))
        w.append(([(x * 1.05 - .16, -6.6), (x * 1.05, -7.3), (x * 1.05 + .16, -6.6)][::-1], "y", -.16, .16, "#2f2a30"))
    for z in (-6.2, -5.0):
        h = (R ** 2 - (z + 10) ** 2) ** .5
        w.append((quad(-h, h, z - .15, z + .15), "y", -.24, .24, "#57443a"))
    build("wd_arch", [], extra=[hard("a", p), hard("b", w, "toon")])


def wd_crest():
    """the sign of the walls: a heron in a ring of stars, over every gate"""
    ring = lambda r: [(C(i * 11.25) * r, S(i * 11.25) * r) for i in range(32)]
    f = Group("#f7ead0", "#e0c894", h=.045, tris=900)
    f.ell((.15, -.40, -.25), (.95, .22, .52)).tube([(-.55, -.42, .0), (-1.0, -.42, .65), (-.45, -.42, 1.15), (-.75, -.42, 1.55)], [.26, .15, .12, .19], n=16, k=.08)
    f.cap((-.80, -.42, 1.55), (-1.55, -.42, 1.38), .11, .02, k=.03)
    f.cap((.1, -.40, -.6), (.05, -.40, -1.95), .07, .06, k=.03).cap((.45, -.40, -.55), (.75, -.40, -1.25), .07, .06, k=.03).cap((.75, -.40, -1.25), (.35, -.40, -1.5), .06, .05, k=.03)
    f.cap((.9, -.40, -.25), (1.65, -.40, -.55), .25, .05, k=.1)
    for i in range(9):
        a = i * 40 + 10
        f.ell((C(a) * 2.25, -.36, S(a) * 2.25), (.13, .1, .13), k=.0)
    build("wd_crest", [f], extra=[hard("a", [(ring(2.95), "y", -.25, .3, "#bda98c"), (ring(2.6), "y", -.32, .2, "#3b6a8c")], "toon")])


ALL = dict(wd_block=wd_block, wd_top=wd_top, wd_arch=wd_arch, wd_crest=wd_crest, t_gable=t_gable, w_gable=w_gable, t_panel=t_panel, t_win=t_win, t_stone=t_stone, r_wall=r_wall, r_top=r_top, t_roof=t_roof, s_roof=s_roof, t_thatch=t_thatch, a_wall=a_wall, a_win=a_win, a_top=a_top, a_flat=a_flat, q_dome=q_dome, q_onion=q_onion, q_cone=q_cone,
           l_log=l_log, l_win=l_win, b_wall=b_wall, b_roof=b_roof, w_plank=w_plank, w_win=w_win, t_awning=t_awning, c_wheat=c_wheat, c_cabbage=c_cabbage, c_pumpkin=c_pumpkin, c_corn=c_corn, scarecrow=scarecrow, trough=trough, planter=planter,
           bench=bench, flagpole=flagpole, ship=ship, s_roofb=s_roofb, s_roofp=s_roofp, s_rooft=s_rooft, s_roofr=s_roofr, woodpile=woodpile, snowman=snowman, washline=washline, fishrack=fishrack)
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if a and a[0].startswith("view="):
        from characters import preview
        preview(a[1], a[0][5:].split(","))
        sys.exit()
    for q in (",".join(a).split(",") if a else ALL):
        reset()
        ALL[q]()
