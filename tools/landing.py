"""Somebody was on the moon before you: what they came in, drove about in, planted and left behind, and the one who never went home.
Faces -Y in here (+Z in the game)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

TAU = math.tau
FOIL, FOIL2 = "#ffb938", "#b8601c"
HULL, HULL2 = "#dfe0ea", "#8b8fa8"
DARK, DARK2 = "#4a4860", "#2b2938"


def sides():
    return ((1, "L"), (-1, "R"))


def octo(g, c, r, half, round_=.06, crumple=0., sq=(1, 1), **kw):
    """an eight-sided box, and if it is foil, a crumpled one"""
    c = A(*c)

    def fn(p):
        q = p - c
        x, y, z = np.abs(q[..., 0]) / sq[0], np.abs(q[..., 1]) / sq[1], np.abs(q[..., 2])
        d = np.maximum(np.maximum(x, y), (x + y) * .7071) - r + round_
        e = z - half + round_
        o = np.hypot(np.maximum(d, 0), np.maximum(e, 0)) + np.minimum(np.maximum(d, e), 0) - round_
        if crumple:
            a, b, w = p[..., 0], p[..., 1], p[..., 2]
            o = o + crumple * (np.abs(np.sin(a * 5.1 + w * 3.3 + np.sin(b * 4.)) * np.sin(b * 4.7 - w * 4.1 + np.sin(a * 3.))) - .5)
        return o
    m = A(r * sq[0], r * sq[1], half) + .1
    return g.add(fn, c - m, c + m, **kw)


def drum(g, a, b, r, round_=.06, **kw):
    """a tin: flat at both ends"""
    a, b = A(*a), A(*b)
    L = float(np.linalg.norm(b - a)); u = (b - a) / L

    def fn(p):
        q = p - a
        t = q @ u
        d = np.linalg.norm(q - t[..., None] * u, axis=-1) - r + round_
        e = np.abs(t - L / 2) - L / 2 + round_
        return np.hypot(np.maximum(d, 0), np.maximum(e, 0)) + np.minimum(np.maximum(d, e), 0) - round_
    return g.add(fn, np.minimum(a, b) - r, np.maximum(a, b) + r, **kw)


def pane(g, s, y0, y1, grow=0., **kw):
    """a window with three corners, the long side on top"""
    T = [(.20, 4.34), (.86, 4.34), (.28, 3.84)]

    def fn(p):
        x, z = p[..., 0] * s, p[..., 2]
        d = np.maximum(z - T[0][1], np.maximum(T[0][0] + (T[0][1] - z) * .16 - x, ((x - T[1][0]) * .50 - (z - T[1][1]) * .58) / .766))
        return np.maximum(d - grow, np.maximum(p[..., 1] - y1, y0 - p[..., 1]))
    return g.add(fn, A(min(.1 * s, .95 * s), y0, 3.70) - .05, A(max(.1 * s, .95 * s), y1, 4.46) + .05, **kw)


def dish(g, c, r, e, th=.045, **kw):
    c = A(*c); R = rot(e)

    def fn(p):
        q = (p - c) @ R
        d = np.abs(np.linalg.norm(q - A(0, 0, r * 1.25), axis=-1) - r * 1.25) - th
        return np.maximum(d, q[..., 2] - r * .46)
    return g.add(fn, c - r * 1.3, c + r * 1.3, **kw)


def lander():
    f = Group(FOIL, FOIL2, kind="shiny", h=.045, tris=5200)
    octo(f, (0, 0, 2.15), 1.95, .62, .07, .09)
    l = Group(HULL, HULL2, h=.035, tris=5200)
    k = Group(DARK, DARK2, h=.035, tris=3600)
    w = Group(FOIL, FOIL2, kind="shiny", h=.035, tris=3000)
    for i in range(4):
        a = i * TAU / 4
        c, s = math.cos(a), math.sin(a)
        P = lambda r, t, z: (c * r - s * t, s * r + c * t, z)
        w.cap(P(1.85, 0, 2.62), P(3.10, 0, 1.15), .115, .105, k=.02)
        l.cap(P(3.05, 0, 1.22), P(3.62, 0, .30), .065, k=.02)
        for t in (-.95, .95):
            l.cap(P(1.75, t, 1.68), P(3.12, 0, 1.12), .050, k=.02)
            l.cap(P(1.80, t * .9, 2.60), P(2.55, 0, 1.78), .040, k=.02)
        w.lathe(P(3.66, 0, .03), [(.02, .0), (.44, .0), (.56, .10), (.50, .16), (.30, .12), (.12, .24), (.02, .28)], k=.02)
    # the way down: a ladder on the leg in front, and a little porch on top
    for t in (-.20, .20):
        l.cap((t, -2.02, 2.52), (t, -3.20, 1.02), .030, k=.01)
    for i in range(7):
        q = i / 6
        l.cap((-.20, -2.06 - 1.10 * q, 2.46 - 1.40 * q), (.20, -2.06 - 1.10 * q, 2.46 - 1.40 * q), .024, k=.01)
    l.box((0, -1.95, 2.80), (.42, .36, .035), .02, k=.01)
    for t in (-.42, .42):
        l.tube([(t, -1.66, 2.80), (t, -1.70, 3.20), (t, -2.24, 3.20), (t, -2.28, 2.80)], [.022] * 4, n=10, k=.01)
    k.lathe((0, 0, .62), [(.62, .0), (.52, .36), (.34, .70), (.28, .95), (.02, .95)], wall=.05, k=.02)      # what it stands over
    # the part with people in it: nothing is round and nothing is square
    b = Group(HULL, HULL2, h=.035, tris=6000)
    octo(b, (0, .10, 3.72), 1.28, .86, .10, sq=(1.0, .95))
    drum(b, (0, -1.72, 3.74), (0, .9, 3.74), 1.08, .09, k=.06)
    b.box((0, -1.02, 4.20), (.95, .34, .50), .12, (-24, 0, 0), k=.10)
    b.box((0, .98, 3.72), (.88, .36, .66), .07, k=.05)
    b.ell((1.30, .05, 3.40), (.58, .66, .62), k=.08).ell((-1.30, .05, 3.52), (.50, .58, .56), k=.08)
    b.lathe((0, .12, 4.50), [(.52, .0), (.52, .24), (.44, .30), (.44, .40), (.02, .40)], k=.04)
    for s in (1, -1):      # two windows, three corners each. It always looks a little worried
        pane(b, s, -2.2, -1.64, op="s", k=.02)
        pane(k, s, -1.70, -1.60, .01, k=.01)
        for y in (-.78, .98):      # small jets at the corners
            x = 1.52 if y > 0 else 1.42
            l.cap((1.0 * s, y * .9, 3.98), (x * s, y * 1.1, 3.98), .045, k=.01)
            k.box((x * s, y * 1.1, 3.98), (.085, .085, .085), .02, k=.01)
            for d in ((0, 0, 1), (0, 0, -1), (s, 0, 0), (0, 1 if y > 0 else -1, 0)):
                k.cap((x * s + d[0] * .08, y * 1.1 + d[1] * .08, 3.98 + d[2] * .08), (x * s + d[0] * .26, y * 1.1 + d[1] * .26, 3.98 + d[2] * .26), .03, .085, k=.01)
    k.box((0, -1.72, 3.24), (.34, .05, .36), .05, k=.01)      # the hatch
    k.box((.94, .98, 3.72), (.03, .26, .46), .01, k=.01).box((-.94, .98, 3.72), (.03, .26, .46), .01, k=.01)
    l.cap((.72, .60, 4.50), (1.05, .78, 5.18), .035, k=.01)      # one ear for home, one for everything else
    dish(l, (1.05, .74, 5.20), .56, (58, 0, 20), k=.01)
    l.cap((1.05, .74, 5.20), (1.17, .38, 5.43), .030, k=.01).ell((1.17, .38, 5.43), .065, k=.01)
    l.cap((-.66, .66, 4.50), (-.78, .74, 5.75), .040, .032, k=.01).ell((-.78, .74, 5.76), .070, k=.01)
    r = Group("#e8503a", "#a82c2c", h=.03, tris=700)
    r.box((0, 1.33, 3.98), (.62, .03, .07), .015)
    for s in (1, -1):
        r.cap((.78 * s, -1.86, 2.30), (.78 * s, -1.90, 2.30), .15)
    build("lander", [f, l, k, w, b, r])


def moonbuggy(part=""):
    l = Group(HULL, HULL2, h=.018, tris=3600)
    l.box((0, 0, .58), (.52, 1.25, .045), .02)
    for s in (1, -1):
        l.cap((.50 * s, -1.25, .60), (.50 * s, 1.25, .60), .045, k=.02)
        for y in (-1.05, 1.05):
            l.cap((.45 * s, y, .58), (.86 * s, y, .46), .045, k=.02)
        l.tube([(.28 * s - .22, .48, .62), (.28 * s - .22, .50, 1.24)], [.022, .022]).tube([(.28 * s + .22, .48, .62), (.28 * s + .22, .50, 1.24)], [.022, .022])
    l.cap((0, -.55, .60), (0, -.42, 1.04), .035, k=.02).box((0, -.40, 1.06), (.17, .10, .035), .02, (22, 0, 0), k=.02)
    l.cap((0, -.22, .80), (0, -.24, 1.00), .018).cap((-.10, -.24, 1.0), (.10, -.24, 1.0), .022)
    l.cap((-.30, -1.18, .60), (-.30, -1.22, 1.55), .024, k=.01)
    k = Group("#70708a", DARK, h=.016, tris=6400)      # wheels of wire
    for s in (1, -1):
        for y in (-1.05, 1.05):
            for t in (-.085, .085):
                k.torus((( .92) * s + t, y, .42), .36, .032, (0, 90, 0), k=.01)
            k.cap((.84 * s, y, .42), (1.00 * s, y, .42), .11, k=.01)
            for i in range(12):
                a = i * TAU / 12
                c, z = math.cos(a), math.sin(a)
                k.cap((.92 * s - .085, y + c * .37, .42 + z * .37), (.92 * s + .085, y + math.cos(a + .26) * .37, .42 + math.sin(a + .26) * .37), .020, k=.006)
                if i % 2 == 0:
                    k.cap((.92 * s, y + c * .08, .42 + z * .08), (.92 * s, y + c * .36, .42 + z * .36), .016, k=.006)
    o = Group("#ff8a3c", "#c04c20", h=.018, tris=2200)      # mudguards. One is mended with a map
    for s in (1, -1):
        for y in (-1.05, 1.05):
            o.tube([(.92 * s, y + math.cos(a) * .50, .42 + math.sin(a) * .50) for a in [.5 + i * .36 for i in range(7)]], [.14] * 7, n=10, flat=(1.0, 2.6, 2.6))
        o.box((.28 * s, .22, .78), (.21, .24, .035), .03).box((.28 * s, .49, 1.06), (.21, .03, .22), .03)
    f = Group(FOIL, FOIL2, kind="shiny", h=.018, tris=2400)
    dish(f, (-.30, -1.22, 1.56), .48, (28, 0, 0), .024)
    f.cap((-.30, -1.22, 1.56), (-.30, -1.34, 1.78), .016, k=.01).ell((-.30, -1.34, 1.78), .035, k=.01)
    f.box((0, 1.0, .76), (.40, .24, .15), .04).box((.22, -.92, .72), (.20, .17, .10), .03)
    build("moonbuggy" + part, [l, o, f] if part else [l, k, o, f])


def moonbuggy_b():
    """the same without its wheels, to drive"""
    moonbuggy("_b")


def moonwheel():
    k = Group("#70708a", DARK, h=.016, tris=1600)
    for t in (-.085, .085):
        k.torus((t, 0, 0), .36, .032, (0, 90, 0), k=.01)
    k.cap((-.08, 0, 0), (.08, 0, 0), .11, k=.01)
    for i in range(12):
        a = i * TAU / 12
        c, z = math.cos(a), math.sin(a)
        k.cap((-.085, c * .37, z * .37), (.085, math.cos(a + .26) * .37, math.sin(a + .26) * .37), .020, k=.006)
        if i % 2 == 0:
            k.cap((0, c * .08, z * .08), (0, c * .36, z * .36), .016, k=.006)
    build("moonwheel", [k])


def moonflag():
    l = Group(HULL, HULL2, h=.014, tris=900)
    l.cap((0, 0, -.25), (0, 0, 2.35), .026).cap((0, 0, 2.31), (1.28, 0, 2.31), .020).ell((0, 0, 2.38), .045)

    def cloth(x0, x1, z0, z1, th, lift=0.):
        """held up by a rod, and still creased from the journey"""
        def fn(p):
            x, y, z = p[..., 0], p[..., 1], p[..., 2]
            wave = .050 * np.sin(x * 9.5 + z * 1.6) * (.35 + .65 * np.clip((2.3 - z) / .9, 0, 1)) + .014 * np.sin(x * 23. - z * 4.)
            d = np.stack([np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2, np.abs(y - wave) - th, np.abs(z - (z0 + z1) / 2) - (z1 - z0) / 2], -1) + .008
            return (np.linalg.norm(np.maximum(d, 0), axis=-1) + np.minimum(d.max(-1), 0) - .008) * .8
        return fn
    b = Group("#4a4fc4", "#2c2f86", h=.014, tris=2600).add(cloth(.03, 1.26, 1.50, 2.30, .012), A(-.05, -.12, 1.42), A(1.34, .12, 2.38))
    s = Group("#f6efe0", "#cfc4d8", h=.012, tris=1600)
    for z in (1.60, 1.76):
        s.add(cloth(.03, 1.255, z - .035, z + .035, .019), A(-.05, -.12, z - .08), A(1.34, .12, z + .08))
    g = Group("#ffd24a", "#f0952c", h=.012, tris=1600)      # a cauldron under a star. Nobody remembers whose
    cl = cloth(.03, 1.255, 1.5, 2.3, .020)

    def star(p):
        x, z = p[..., 0] - .64, p[..., 2] - 2.14
        a = np.arctan2(x, z); r = np.hypot(x, z)
        k = np.abs((a / TAU * 5 + .5) % 1 - .5) * 2
        return np.maximum((r - (.120 - .070 * k)) * .8, cl(p))

    def pot(p):
        x, z = p[..., 0] - .64, p[..., 2] - 1.95
        bowl = np.maximum(np.hypot(x / 1.25, z) - .085, z - .02)
        rim = np.maximum(np.abs(x) - .135, np.abs(z - .022) - .016)
        return np.maximum(np.minimum(bowl, rim) * .8, cl(p))
    g.add(star, A(.42, -.12, 1.86), A(.86, .12, 2.28), k=.001).add(pot, A(.42, -.12, 1.78), A(.86, .12, 1.95), k=.001)
    build("moonflag", [l, b, s, g])


def moonkit():
    """things one only takes along if somebody else pays for the luggage"""
    l = Group(HULL, HULL2, h=.014, tris=2400)
    for i in range(3):      # the camera everybody at home was watching
        a = i * TAU / 3 + .5
        l.cap((math.cos(a) * .42, math.sin(a) * .42, -.04), (0, 0, 1.12), .022, k=.01)
    l.box((0, .02, 1.22), (.11, .17, .10), .03)
    k = Group(DARK, DARK2, h=.014, tris=1400)
    k.cap((0, -.15, 1.22), (0, -.30, 1.22), .055, .075).cap((0, .05, 1.33), (0, .05, 1.46), .03).box((0, .05, 1.47), (.05, .08, .03), .015)
    w = Group("#ffffff", "#d8d8e8", h=.008, tris=300).ell((.50, -.45, .035), .045)      # two balls, and a club that used to be a shovel
    w.ell((.62, -.60, .035), .045)
    l.cap((.30, -.30, .03), (.10, -.10, 1.02), .014, k=.01).box((.32, -.34, .04), (.03, .09, .05), .012, k=.01)
    r = Group("#e8503a", "#a82c2c", h=.012, tris=500).cap((.125, -.125, .90), (.085, -.085, 1.10), .022)
    build("moonkit", [l, k, w, r])


def moonbox():
    """it still listens for moonquakes. Lately there have been a lot"""
    l = Group(HULL, HULL2, h=.014, tris=1400)
    k = Group(DARK, DARK2, h=.014, tris=1400)
    f = Group(FOIL, FOIL2, kind="shiny", h=.018, tris=2200)
    f.box((0, 0, .17), (.34, .26, .21), .04)
    octo(f, (0, 0, .41), .16, .07, .02)
    for i in range(3):
        a = i * 2.1 + .4
        k.tube([(math.cos(a) * .3, math.sin(a) * .25, .05), (math.cos(a) * .55, math.sin(a + .3) * .55, .01), (math.cos(a + .25) * .85, math.sin(a + .1) * .85, .0)], [.018] * 3, n=8, k=.01)
        l.lathe((math.cos(a + .25) * .90, math.sin(a + .1) * .90, -.04), [(.11, .0), (.11, .07), (.05, .11), (.02, .17)], k=.005)
    build("moonbox", [l, k, f])


def moonmirror():
    """a mirror that looks home"""
    l = Group(HULL, HULL2, h=.014, tris=1200)
    c = Group("#8fe6ff", "#4a86e0", kind="shiny", h=.014, tris=1800)
    l.box((0, 0, .26), (.40, .30, .03), .02, (38, 0, 0), k=.01).cap((0, .23, -.06), (0, .15, .40), .03).cap((-.30, -.25, -.06), (-.30, -.19, .12), .03).cap((.30, -.25, -.06), (.30, -.19, .12), .03)
    R = rot((38, 0, 0))
    for i in range(5):
        for j in range(4):
            q = R @ A((i - 2) * .145, (j - 1.5) * .135, .045)
            c.ell((q[0], q[1], .26 + q[2]), (.055, .055, .035), k=.004)
    build("moonmirror", [l, c])


def moonplate():
    l = Group(HULL, HULL2, h=.014, tris=900).cap((0, 0, -.2), (0, .02, .78), .035)
    f = Group(FOIL, FOIL2, kind="shiny", h=.012, tris=1400).box((0, -.02, .90), (.36, .025, .22), .02, (-28, 0, 0))
    k = Group(DARK, DARK2, h=.009, tris=1600)
    R = rot((-28, 0, 0))
    for j, (a, b) in enumerate(((-.16, .16), (-.25, .25), (-.22, .24), (-.25, .10))):
        p, q = R @ A(a, -.028, .12 - j * .075), R @ A(b, -.028, .12 - j * .075)
        k.cap(tuple(p + A(0, -.02, .90)), tuple(q + A(0, -.02, .90)), .012, k=.002)
    build("moonplate", [l, f, k])


def spaceman():
    B = {"hips": (None, (0, 0, .64)), "chest": ("hips", (0, 0, .78)), "head": ("chest", (0, .01, 1.20))}
    for s, n in sides():
        B["arm" + n] = ("chest", (.27 * s, .01, 1.06)); B["fore" + n] = ("arm" + n, (.37 * s, 0, .85))
        B["leg" + n] = ("hips", (.13 * s, 0, .60)); B["shin" + n] = ("leg" + n, (.15 * s, -.01, .34)); B["foot" + n] = ("shin" + n, (.155 * s, 0, .10))
    w = Group("#f8f5ee", "#aab0cc", h=.0125, tris=7600, bone="chest")
    w.ell((0, 0, .68), (.255, .21, .17), bone="hips", k=.06).ell((0, .0, .96), (.285, .225, .26), k=.07)
    for s, n in sides():
        w.tube([(.13 * s, 0, .62), (.15 * s, -.01, .36)], [.145, .130], bone="leg" + n, k=.05).tube([(.15 * s, -.01, .34), (.155 * s, .0, .13)], [.135, .125], bone="shin" + n, k=.04)
        w.tube([(.25 * s, .01, 1.07), (.37 * s, 0, .87)], [.125, .108], bone="arm" + n, k=.06).tube([(.37 * s, 0, .86), (.40 * s, -.05, .66)], [.110, .096], bone="fore" + n, k=.04)
        for z, b, c in ((.34, "shin", .150 ), (.86, "fore", .37)):      # creases where it bends
            w.torus((c * s, 0, z), .118 if b == "shin" else .098, .030, (0, 24 * s if b == "fore" else 0, 0), bone=b + n, k=.02)
    w.ell((0, .0, 1.45), (.305, .30, .295), bone="head", k=.02).ell((0, -.27, 1.45), (.245, .20, .205), op="s", k=.03, bone="head")
    p = Group("#d5d8e6", "#7f86a6", h=.0125, tris=3000, bone="chest")      # what one breathes out of
    p.box((0, .30, .98), (.235, .125, .285), .05).box((0, .30, 1.30), (.20, .10, .055), .03).box((0, -.225, .97), (.135, .055, .085), .025)
    p.torus((0, 0, 1.205), .205, .036, k=.01)
    for s, n in sides():
        p.ell((.155 * s, -.045, .060), (.125, .185, .080), bone="foot" + n, k=.03).box((.155 * s, -.04, .018), (.120, .180, .022), .015, bone="foot" + n, k=.02)
        p.ell((.408 * s, -.062, .585), (.075, .085, .090), bone="fore" + n, k=.03).ell((.355 * s, -.110, .600), (.032, .045, .035), bone="fore" + n, k=.02)
        p.tube([(.09 * s, -.255, .92), (.20 * s, -.300, .82), (.265 * s, -.10, .80), (.19 * s, .22, .84)], [.022] * 4, n=12, k=.005)
        p.cap((.29 * s, .0, 1.45), (.335 * s, .0, 1.45), .085, .070, bone="head", k=.01)
    v = Group("#ffc24a", "#d2691e", kind="shiny", h=.0115, tris=1600, bone="head").ell((0, -.095, 1.45), (.240, .225, .200))
    r = Group("#e8503a", "#a82c2c", h=.010, tris=1700, bone="chest")      # stripes, so one can tell who is in charge
    for s, n in sides():
        r.torus((.315 * s, .004, .965), .122, .020, (0, 30 * s, 0), sq=(1, 1, 1.6), bone="arm" + n).torus((.141 * s, -.005, .48), .133, .018, sq=(1, 1, 1.6), bone="leg" + n)
    r.ell((.07, -.283, 1.0), (.020, .014, .020)).box((-.02, -.283, .935), (.035, .010, .013), .006)
    b = Group("#4a6cf0", "#2c3aa0", h=.010, tris=700, bone="chest").ell((-.07, -.283, 1.0), (.020, .014, .020)).ell((.02, -.283, 1.0), (.020, .014, .020))
    b.ell((.155, -.185, 1.105), (.055, .035, .055), (20, 0, 30))
    y = Group("#ffd24a", "#f0952c", h=.008, tris=300, bone="chest").ell((.160, -.214, 1.112), (.026, .016, .026))
    build("spaceman", [w, p, v, r, b, y], B)


FUN = dict(lander=lander, moonbuggy_b=moonbuggy_b, moonwheel=moonwheel, moonbuggy=moonbuggy, moonflag=moonflag, moonkit=moonkit, moonbox=moonbox, moonmirror=moonmirror, moonplate=moonplate, spaceman=spaceman)
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    for n in args[1:]:
        if n.startswith("view="):
            preview(args[0], n[5:].split(","))
        else:
            reset()
            FUN[n]()
