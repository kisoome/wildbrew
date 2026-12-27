"""Shapes that only magic makes: a fist, a storm king, and a very hungry shrine."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from beasts import C, S, O, build as skin


def fist():
    g = Group("#ffffff", "#c8d0ff", h=.045, tris=1500)
    g.ell((0, 0, 0), (.62, .60, .52)).cap((0, .45, 0), (0, 1.9, .05), .36, .26, k=.2)
    for i in range(4):
        x = -.45 + i * .30
        g.cap((x, -.50, .26), (x, -.66, -.10), .175, .165, k=.03).cap((x, -.62, -.16), (x, -.30, -.40), .15, .13, k=.04)
    g.cap((.62, -.05, -.10), (.30, -.62, -.42), .18, .15, k=.05)
    c = Group("#ffe08a", "#ffb03a", h=.045, tris=400).torus((0, 1.0, .02), .36, .10, (90, 0, 0)).torus((0, 1.25, .02), .33, .07, (90, 0, 0))
    build("fist", [g, c])


def stormking():
    """head, beard, shoulders and one throwing arm; the rest is weather"""
    B = {"root": (None, O), "chest": ("root", (0, 0, 1.2)), "head": ("chest", (0, -.25, 3.4)), "armR": ("chest", (-1.35, 0, 2.7)), "foreR": ("armR", (-2.5, 0, 2.6)), "armL": ("chest", (1.35, 0, 2.7)), "foreL": ("armL", (2.35, -.1, 1.8))}
    b = Group("#ffffff", "#9ab0ff", h=.085)
    b.ell((0, .05, 2.0), (1.25, .80, 1.10), bone="chest", k=.2).ell((.42, -.55, 2.25), (.55, .32, .42), bone="chest", k=.15).ell((-.42, -.55, 2.25), (.55, .32, .42), bone="chest", k=.15).cap((0, -.05, 2.8), (0, -.2, 3.4), .42, .36, bone="chest", k=.15)
    for i in range(1):
        for s in (1, -1):
            b.ell((.22 * s, -.62, 1.62 - i * .30), (.22, .16, .16), bone="chest", k=.06)
    b.ell((0, -.30, 3.95), (.52, .58, .66), bone="head", k=.08).ell((0, -.90, 3.88), (.10, .16, .20), bone="head", k=.05).cap((-.32, -.80, 4.12), (.32, -.80, 4.12), .10, .10, bone="head", k=.06)
    for s, n in ((-1, "R"), (1, "L")):
        b.ell((1.38 * s, 0, 2.7), (.56, .54, .54), bone="arm" + n, k=.15)
    b.cap((-1.5, 0, 2.7), (-2.5, 0, 2.6), .40, .32, bone="armR", k=.1).ell((-2.0, -.1, 2.78), (.42, .34, .36), bone="armR", k=.15).cap((-2.5, 0, 2.6), (-3.55, -.15, 2.6), .33, .23, bone="foreR", k=.08).ell((-3.85, -.18, 2.6), (.34, .32, .32), bone="foreR", k=.08)
    b.cap((1.5, 0, 2.6), (2.35, -.1, 1.8), .40, .32, bone="armL", k=.1).cap((2.35, -.1, 1.8), (2.75, -.95, 1.35), .32, .22, bone="foreL", k=.08).ell((2.85, -1.15, 1.28), (.32, .34, .28), bone="foreL", k=.08)
    h = Group("#ffffff", "#c0ccff", h=.075)
    for i in range(13):         # a beard like a waterfall, hair like a squall
        a = (i - 6) * .16
        z = 2.35 + abs(a) * 1.0
        h.tube([(a * .8, -.72 + abs(a) * .3, 3.62), (a * 1.25, -1.02 + abs(a) * .3, 3.0), (a * 1.0 + .10 * (i % 2), -.92, z)], [.15, .17, .012], n=8, bone="head", k=.08)
        q = -110 + i * 18.3
        h.tube([(S(q) * .45, .05 + C(q) * .1, 4.40), (S(q) * .95, .45, 4.25 - abs(S(q)) * .3), (S(q) * 1.35, .95, 3.55 - abs(S(q)) * .5)], [.20, .20, .012], n=8, bone="head", k=.1)
    h.ell((0, -.05, 4.42), (.55, .60, .32), bone="head", k=.1)
    for s in (1, -1):
        h.tube([(.04 * s, -.92, 3.66), (.36 * s, -.90, 3.60), (.66 * s, -.72, 3.36)], [.11, .11, .01], n=6, bone="head", k=.05)
    k = Group("#fff0a0", "#ffc83a", kind="glow", h=.05, bone="head").torus((0, -.10, 4.45), .60, .07)
    for i in range(9):
        a = i * 40
        k.cap((C(a) * .60, -.10 + S(a) * .60, 4.45), (C(a) * .74, -.10 + S(a) * .74, 5.0 if i % 3 else 5.35), .075, .008)
    e = Group("#ffffff", "#fff6b0", kind="glow", h=.03, bone="head")
    for s in (1, -1):
        e.ell((.21 * s, -.83, 3.98), (.11, .06, .055), (0, 12 * s, 0))
    skin("stormking", [b, h, k, e], B, 6500, 2400)


def hungershrine():
    rng = random.Random(9)
    d = Group("#5a2a3c", "#26121f", h=.085, tris=1800)
    d.box((0, 0, 3.0), (1.45, 1.05, 1.6), .1)                       # the body, with a mouth cut into it
    d.ell((0, -1.15, 2.7), (1.05, .75, .85), op="s", k=.08)
    for x in (-1.7, 1.7):
        for y in (-1.25, 1.25):
            d.cap((x, y, .6), (x * .97, y * .97, 5.0), .24, .20)
    d.box((0, 0, 4.85), (2.1, 1.65, .16), .06).box((0, 0, 1.45), (2.2, 1.75, .16), .06)
    rf = Group("#7a2233", "#341020", h=.095, tris=2600)                          # two roofs with horns for corners
    for z, w, l in ((5.2, 1.0, 1.0), (7.0, .62, .62)):
        rf.lathe((0, 0, z), [(3.7 * w, 0), (2.5 * w, .42), (1.55 * w, 1.05), (.9 * w, 1.75)], folds=4, amp=.10, phase=45, sq=(1, .86))
        for sx in (1, -1):
            for sy in (1, -1):
                rf.tube([(1.9 * w * sx, 1.7 * w * sy, z + .25), (3.0 * w * sx, 2.65 * w * sy, z + .22), (3.7 * w * sx, 3.2 * w * sy, z + 1.2 * l)], [.30 * w, .26 * w, .02], n=9, k=.08)
    rf.box((0, 0, 6.85), (1.05, .9, .45), .06)
    b = Group("#f2e4cc", "#a88a80", h=.060, tris=6000)
    for s in (1, -1):                                                     # teeth, above and below
        for i in range(7):
            x = -.78 + i * .26
            q = math.sqrt(max(.0, 1 - (x / 1.02) ** 2)) * .72
            b.cap((x, -1.18, 2.7 + s * q), (x * .92, -1.28, 2.7 + s * (q - .42 - .10 * (i % 2))), .125, .012)
    for i in range(26):                                                   # a hill of skulls to stand on
        a, rr = i * 137.5, .9 + 2.6 * math.sqrt((i + .5) / 26)
        x, y, z = C(a) * rr, S(a) * rr * .9, max(.10, 1.25 - rr * .30)
        q = .36 + rng.random() * .12
        b.ell((x, y, z + .12), (q, q * 1.05, q * .95), k=.02).ell((x + C(a) * q * .55, y + S(a) * q * .55, z - .16), (q * .62, q * .62, q * .42), k=.05)
        for s in (12, -12):
            b.ell((x + C(a + s * 2) * q * .92, y + S(a + s * 2) * q * .92, z + .12), (q * .27,) * 3, op="s", k=.01)
    for s in (1, -1):                                                     # ribs around the sides
        for i in range(4):
            y = -.75 + i * .5
            b.tube([(1.35 * s, y, 4.3), (2.25 * s, y - .05, 3.5), (1.75 * s, y - .1, 2.0)], [.11, .12, .015], n=9)
        b.tube([(.5 * s, -1.4, 6.0), (1.35 * s, -2.3, 6.4), (1.2 * s, -2.7, 7.4)], [.24, .20, .012], n=9)
    b.ell((0, -1.62, 5.95), (.55, .50, .50)).ell((0, -1.86, 5.55), (.36, .34, .26), k=.06)
    for s in (1, -1):
        b.ell((.21 * s, -2.05, 5.98), (.15, .17, .15), op="s", k=.02)
    e = Group("#ffb0a0", "#ff2a2a", kind="glow", h=.05, tris=300).ell((0, -.62, 2.7), (.70, .16, .55))
    for s in (1, -1):
        e.ell((.21 * s, -1.98, 5.98), (.085, .08, .085))
    build("hungershrine", [d, rf, b, e])


ALL = {f.__name__: f for f in (fist, stormking, hungershrine)}
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    for n in args[1:]:
        if n.startswith("view="):
            preview(args[0], n[5:].split(","))
        else:
            reset()
            ALL[n]()