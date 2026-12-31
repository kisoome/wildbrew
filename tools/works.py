"""Outcrops, landmarks and the bits and pieces of old places."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
import nature
C, S = lambda a: math.cos(math.radians(a)), lambda a: math.sin(math.radians(a))
STONE, SHADE, MOSS, MOSS2 = "#b4b0ac", "#77728a", "#8cc650", "#4f8f3c"


def crag(n):
    """bones of the hill: leaning slabs with turf on top"""
    rng = random.Random(n + 5)
    g = Group(STONE, SHADE, h=.13, tris=3400)
    m = Group(MOSS, MOSS2, h=.11, tris=900)
    if n == 0:      # a stepped ledge
        for i, (x, y, z, a, b, c) in enumerate(((0, 0, .5, 2.7, 1.7, 1.5), (1.5, .35, .9, 1.7, 1.5, 1.7), (-1.7, .3, .3, 1.5, 1.4, 1.1), (.3, .8, 1.7, 1.7, 1.2, 1.5))):
            g.rock((x, y, z), (a, b, c), seed=310 + i, cuts=13, depth=.66, k=.05)
        m.ell((.3, .8, 3.0), (1.25, .85, .16), k=.1).ell((1.8, .3, 2.35), (.9, .8, .14), k=.1).ell((-1.6, .2, 1.2), (.9, .8, .14), k=.1)
    elif n == 1:    # a tall leaning tooth with two small ones
        for i, (x, y, z, a, b, c, e) in enumerate(((0, 0, 2.2, 1.7, 1.35, 4.0, 8), (1.5, .2, 1.0, 1.25, 1.1, 2.4, -7), (-1.45, .1, .7, 1.2, 1.0, 1.7, 12))):
            q = Group(STONE)
            g.rock((x, y, z), (a, b, c), seed=330 + i, cuts=15, depth=.62, k=.05)
        m.ell((.0, .0, 5.55), (.75, .6, .14), k=.1).ell((1.5, .2, 3.0), (.6, .55, .12), k=.1)
    else:           # a broad flat table
        for i, (x, y, z, a, b, c) in enumerate(((0, 0, .5, 2.6, 2.3, 2.0), (1.9, .7, .2, 1.8, 1.6, 1.4), (-1.8, -.6, .1, 1.9, 1.5, 1.2), (.2, 1.6, .2, 1.9, 1.3, 1.3))):
            g.rock((x, y, z), (a, b, c), seed=350 + i, cuts=12, depth=.62, k=.05)
        m.ell((0, 0, 1.95), (1.8, 1.6, .15), k=.1).ell((2.0, .7, 1.25), (1.0, .9, .12), k=.1)
    build(f"crag_{n}", [g])


def colossus():
    """A stone giant that sat down in the sand and never got up: head and shoulders, and one hand"""
    g = Group("#c8b08c", "#8a7060", h=.16, tris=7000)
    g.rock((0, .6, 1.2), (4.6, 2.6, 2.6), 401, cuts=14, depth=.72, k=.4)            # shoulders
    g.rock((0, .1, 5.0), (1.9, 1.9, 2.7), 402, cuts=10, depth=.80, k=.5)              # head
    g.box((0, -1.55, 6.15), (1.55, .45, .34), .12, k=.3)                             # brow
    g.box((0, -1.95, 5.2), (.36, .45, .95), .14, (12, 0, 0), k=.25)                 # nose
    g.box((0, -1.65, 3.9), (.75, .28, .15), .1, k=.2)                                # lip
    for s in (1, -1):
        g.ell((s * .82, -1.75, 5.55), (.44, .4, .22), op="s", k=.12)
        g.box((s * 2.0, .1, 5.1), (.22, .7, 1.0), .15, k=.15)
        g.box((s * 1.25, .3, 7.4), (.35, 1.2, .7), .15, (0, s * -14, 0), k=.2)
    g.box((0, .4, 7.8), (.5, 1.5, .9), .2, k=.2)
    g.rock((1.7, -1.5, 7.2), (1.1, 1.0, 1.1), 407, op="s", k=.1)                     # a piece is missing
    e = Group("#8ff0e0", "#3ab0c8", kind="glow", h=.08, tris=300)
    e.ell((.82, -1.62, 5.55), (.2, .16, .12)).ell((-.82, -1.62, 5.55), (.2, .16, .12))
    m = Group(MOSS, MOSS2, h=.13, tris=900).ell((-2.6, .5, 2.45), (1.1, 1.2, .5), k=.1).ell((2.3, .8, 2.6), (1.2, 1.0, .5), k=.1).ell((0, .8, 8.5), (.45, 1.0, .2), k=.1)
    build("colossus", [g, e, m])
    reset()
    h = Group("#c8b08c", "#8a7060", h=.12, tris=4200)
    h.rock((0, 0, .8), (1.5, 1.0, 1.9), 411, cuts=12, depth=.78, k=.3)
    for i in range(4):
        x = -1.05 + i * .7
        h.tube([(x * .9, 0, 2.0), (x * 1.15, -.1, 3.3 + (.3 if i in (1, 2) else 0)), (x * 1.2, -.75, 4.1 + (.35 if i in (1, 2) else 0))], [.38, .33, .26], n=5, k=.12)
    h.tube([(1.3, -.1, 1.1), (2.1, -.5, 1.9), (2.2, -1.0, 2.7)], [.42, .36, .27], n=5, k=.15)
    build("colossus_hand", [h])


def beast_tent():
    """Travellers' rest: a great round tent under a carved beast head with lanterns in its horns"""
    c = Group("#e8d3a4", "#c08a58", h=.12, tris=4200).lathe((0, 0, 0), [(6.2, 0), (6.0, 1.9), (5.4, 2.3), (3.2, 4.0), (1.3, 5.4), (.7, 6.0)], folds=14, amp=.025, k=.1)
    c.lathe((0, 0, 0), [(5.8, -.4), (5.6, 1.8), (5.0, 2.1), (2.9, 3.8), (1.0, 5.2), (.3, 5.7)], op="s", k=.05)
    c.box((0, -6.0, .9), (1.7, 1.4, 1.7), .3, op="s", k=.05)
    b = Group("#c8503c", "#8a3040", h=.12, tris=2200)
    b.lathe((0, 0, 0), [(6.3, 1.75), (6.3, 2.1), (5.6, 2.5), (5.5, 2.35)], folds=14, amp=.025, k=.05)
    for i in range(14):
        a = i * 360 / 14
        b.ell((C(a) * 6.25, S(a) * 6.25, 1.72), (.55, .55, .5), (0, 0, a), k=.05)
    b.lathe((0, 0, 0), [(3.35, 3.95), (3.25, 4.2), (2.7, 4.6), (2.7, 4.4)], k=.05)
    w = Group("#a06a3e", "#6a4028", h=.10, tris=3600)
    w.ell((0, -.6, 7.4), (1.15, 1.7, 1.15), (-12, 0, 0), k=.3).ell((0, -2.1, 6.9), (.75, 1.0, .65), (-12, 0, 0), k=.4).cap((0, 0, 5.4), (0, 0, 7.2), .8, .9, k=.4)
    for s in (1, -1):
        w.tube([(s * .8, -.2, 8.0), (s * 2.3, 0, 8.4), (s * 3.3, -.3, 9.5), (s * 3.0, -.6, 10.8)], [.42, .38, .28, .06], n=12, k=.1)
        w.ell((s * 1.25, .1, 7.5), (.75, .2, .35), (0, s * 25, 0), k=.1)
        w.ell((s * .3, -2.95, 6.8), (.12, .12, .1), op="s", k=.05)
        for a in (200, 340):
            pass
        w.cap((s * 1.75, -5.95, 0), (s * 1.75, -5.95, 3.0), .16, .13)
    w.cap((-1.95, -5.95, 2.75), (1.95, -5.95, 2.75), .14)
    e = Group("#ffe9a0", "#ffb03a", kind="glow", h=.06, tris=700)
    for s in (1, -1):
        e.ell((s * .88, -1.35, 7.75), (.16, .2, .2)).ell((s * 3.05, -.55, 9.0), (.26, .26, .34)).ell((s * 1.75, -6.2, 2.4), (.18, .18, .24))
    f = Group("#7a4a34", "#543024", h=.09, tris=1400)
    for i in range(9):
        f.ell((-0.9 + .225 * i, .5 - abs(i - 4) * .12, 8.15 + .25 * S(i * 70)), (.3, .8, .42), k=.12)
    build("beast_tent", [c, b, w, f, e])


def tent_bits():
    """the same tent in loose pieces, so that it can come apart: one slice of cloth out of fourteen, the head, a horn"""
    ha = 180 / 14.
    def slice_(g, c):      # keep one slice, facing the front, and put its middle at the origin
        n1, n2 = A(C(-90 + ha + 90), S(-90 + ha + 90), 0), A(C(-90 - ha - 90), S(-90 - ha - 90), 0)
        o = A(0, c, 0)
        g.add(lambda p: np.maximum((p + o) @ n1, (p + o) @ n2) - .012, A(-3, -3, -3), A(3, 3, 3), op="i", k=.02)
        return g
    def bit(name, col, col2, prof, y, z, trim, tris):
        g = Group(col, col2, h=.05, tris=tris)
        g.lathe((0, -y, -z), prof, folds=14, amp=.025, k=.04, wall=.17)
        r = Group("#c8503c", "#8a3040", h=.05, tris=700)
        for q in trim:
            r.lathe((0, -y, -z), q, folds=14, amp=.025, k=.04)
        if name == "p_twall":
            r.ell((0, -6.25 - y, 1.72 - z), (.55, .5, .5), k=.05)
        inner = [(q[0] - .28, q[1] + (-.4 if i == 0 else .4 if i == len(prof) - 1 else 0)) for i, q in enumerate(prof)]
        r.lathe((0, -y, -z), inner, folds=14, amp=.025, op="s", k=.03)
        for q in g.prims + r.prims:      # only this slice is worth working out
            q.lo, q.hi = np.maximum(q.lo, A(-2, -2, -2)), np.minimum(q.hi, A(2, 2, 2))
        build(name, [slice_(g, y)] + ([slice_(r, y)] if trim else []))
        reset()
    bit("p_twall", "#e8d3a4", "#c08a58", [(6.2, 0), (6.05, 1.9), (5.75, 2.15)], -6.1, 1.05, [[(6.3, 1.75), (6.34, 2.0), (5.75, 2.4)]], 700)
    bit("p_tband", "#e8d3a4", "#c08a58", [(6.1, 1.75), (6.05, 1.9), (5.75, 2.15)], -6.0, 2.0, [[(6.3, 1.75), (6.34, 2.0), (5.75, 2.4)]], 300)
    bit("p_troof", "#e8d3a4", "#cc9c66", [(5.75, 2.1), (4.3, 3.15), (3.2, 4.05)], -4.45, 3.1, [], 420)
    bit("p_ttop", "#e8d3a4", "#cc9c66", [(3.25, 4.0), (1.3, 5.4), (.7, 6.0)], -2.0, 4.9, [[(3.42, 3.9), (3.38, 4.15), (2.75, 4.6)]], 420)
    w = Group("#a06a3e", "#6a4028", h=.08, tris=3000)
    w.ell((0, -.0, 0), (1.15, 1.7, 1.15), (-12, 0, 0), k=.3).ell((0, -1.5, -.5), (.75, 1.0, .65), (-12, 0, 0), k=.4).cap((0, .6, -1.9), (0, .6, -.2), .85, .9, k=.4)
    e = Group("#ffe9a0", "#ffb03a", kind="glow", h=.06, tris=300)
    for s in (1, -1):
        w.ell((s * 1.25, .7, .1), (.75, .2, .35), (0, s * 25, 0), k=.1).ell((s * .3, -2.35, -.6), (.12, .12, .1), op="s", k=.05)
        e.ell((s * .88, -.75, .35), (.16, .2, .2))
    f = Group("#7a4a34", "#543024", h=.09, tris=1000)
    for i in range(9):
        f.ell((-0.9 + .225 * i, 1.1 - abs(i - 4) * .12, .75 + .25 * S(i * 70)), (.3, .8, .42), k=.12)
    build("p_thead", [w, e, f])
    reset()
    h = Group("#e2c9a0", "#8a6040", h=.06, tris=900).tube([(-1.35, 0, -1.3), (.15, 0, -.9), (1.15, 0, .2), (.85, 0, 1.5)], [.44, .38, .28, .06], n=12, k=.1)
    build("p_thorn", [h, Group("#ffe9a0", "#ffb03a", kind="glow", h=.06, tris=160).ell((.9, 0, -.3), (.26, .26, .34))])


def leviathan():
    """what is left of a dragon the size of a hill"""
    b = Group("#efe4c8", "#b09a86", h=.13, tris=6000)
    b.ell((0, -.3, 2.0), (2.0, 2.4, 1.5), k=.4).ell((0, -3.0, 1.35), (1.25, 2.2, .85), k=.5).ell((0, -4.7, 1.45), (.85, .8, .6), k=.4)
    for s in (1, -1):
        b.ell((s * 1.0, -1.5, 2.35), (.62, .7, .55), op="s", k=.12).ell((s * .38, -5.0, 1.85), (.17, .3, .2), op="s", k=.06)
        b.tube([(s * 1.4, .7, 2.9), (s * 2.6, 2.2, 3.9), (s * 2.7, 4.2, 4.3), (s * 2.2, 5.7, 3.7)], [.55, .42, .28, .05], n=12, k=.2)
        b.tube([(s * 1.7, -.6, 1.4), (s * 2.6, .1, 1.8), (s * 3.3, 1.0, 1.6)], [.34, .24, .05], n=7, k=.15)
        for i in range(6):
            b.cap((s * (.98 - i * .05), -2.2 - i * .5, .95), (s * (.98 - i * .05), -2.35 - i * .5, .1 + .1 * (i % 2)), .17, .03, k=.03)
    b.ell((0, -2.7, .55), (.75, 2.5, .5), op="s", k=.2)
    build("dragon_skull", [b])
    reset()
    r = Group("#efe4c8", "#b09a86", h=.13, tris=2600)
    r.ell((0, 0, 0.1), (.75, .7, .55), k=.2).cap((0, 0, .4), (0, .5, 1.5), .3, .08, k=.2)
    for s in (1, -1):
        r.tube([(0, 0, .1), (s * 2.2, .1, 1.3), (s * 3.4, .3, 4.0), (s * 2.6, .4, 6.6), (s * .9, .3, 8.0)], [.42, .38, .33, .24, .06], n=16, k=.2)
    build("dragon_rib", [r])


def moon_gate():
    g = Group(STONE, SHADE, h=.09, tris=5200)
    for i in range(15):
        a = -58 + i * 296 / 14
        g.box((C(a) * 2.75, 0, 3.0 + S(a) * 2.75), (.52, .55, .62), .12, (0, -a, 0), k=.02)
    g.rock((0, 0, .1), (3.0, 1.6, .5), 421, k=.05).box((0, 0, 6.15), (.6, .7, .55), .12, k=.03)
    for s in (1, -1):
        g.box((s * 3.6, 0, 1.0), (.4, .4, 1.3), .1, k=.03).rock((s * 3.6, 0, 2.6), (.5, .5, .5), 422, k=.05)
    r = Group("#b8f4ff", "#6a8cff", kind="glow", h=.05, tris=1500)
    for i in range(15):
        a = -58 + i * 296 / 14
        r.box((C(a) * 2.75, -.56, 3.0 + S(a) * 2.75), (.10, .04, .22 if i % 2 else .12), .03, (0, -a, 0))
    for s in (1, -1):
        r.ell((s * 3.6, 0, 3.25), (.2, .2, .3))
    m = Group(MOSS, MOSS2, h=.08, tris=700).ell((.4, 0, 6.75), (.55, .5, .12), k=.1).ell((-1.8, 0, 5.55), (.5, .45, .14), (0, -40, 0), k=.1).ell((1.9, .3, .55), (.8, .7, .12), k=.1)
    build("moon_gate", [g, r, m])


def seal_door():
    """The Last Door"""
    g = Group("#8e8aa2", "#544f70", h=.11, tris=7000)
    for i in range(3):
        a = 180 - i * 0
    for s in (1, -1):
        g.box((s * 4.7, 0, 3.6), (.95, 1.3, 4.0), .15, k=.05).rock((s * 4.7, 0, 8.2), (1.35, 1.5, .9), 431 + s, k=.1).box((s * 4.7, 0, .2), (1.35, 1.7, .5), .12, k=.05)
        g.box((s * 6.6, .5, 1.8), (1.0, .7, 2.0), .15, k=.05)
    for i in range(13):
        a = 8 + i * 164 / 12
        g.box((C(a) * 4.6, 0, 6.3 + S(a) * 4.0), (.62, 1.1, .75), .14, (0, -a, 0), k=.03)
    g.box((0, 0, 10.7), (.9, 1.35, 1.0), .16, k=.05)
    d = Group("#5e5878", "#3a3452", h=.10, tris=4200)
    d.box((0, .3, 4.4), (3.9, .45, 4.6), .1).ell((0, .3, 7.4), (3.9, .5, 2.6), k=.2)
    d.torus((0, -.18, 5.2), 2.5, .16, (90, 0, 0), k=.03).torus((0, -.18, 5.2), 1.15, .13, (90, 0, 0), k=.03).box((0, -.2, 4.4), (.05, .12, 4.8), .02, op="s", k=.02)
    for i in range(4):
        a = 45 + i * 90
        d.lathe((C(a) * 2.5, -.12, 5.2 + S(a) * 2.5), [(.62, 0), (.55, .18), (.3, .2)], e=(90, 0, 0), k=.03)
    m = Group(MOSS, MOSS2, h=.10, tris=900).ell((-4.7, -.3, 9.0), (1.0, 1.0, .18), k=.1).ell((0, 0, 11.7), (.7, 1.0, .16), k=.1).ell((6.6, .4, 3.75), (.8, .6, .16), k=.1)
    build("seal_door", [g, d, m])


def mush_house():
    s = Group("#f4e6cc", "#c8a888", h=.09, tris=3400).lathe((0, 0, 0), [(2.0, -.3), (1.75, .5), (1.55, 1.8), (1.75, 3.0), (1.6, 3.3)], k=.1).ell((0, -1.75, .95), (.6, .6, 1.1), op="s", k=.05)
    s.tube([(-2.1, 0, -.2), (-2.2, .1, .5), (-2.0, 0, 1.3)], [.55, .4, .35], n=5, k=.2)
    c = Group("#d8483c", "#8a2440", h=.12, tris=3200).lathe((0, 0, 0), [(3.4, 2.7), (3.55, 2.95), (3.1, 3.9), (1.9, 4.9), (.6, 5.4), (.02, 5.5)], folds=7, amp=.03, k=.1).ell((0, 0, 2.4), (3.0, 3.0, .75), op="s", k=.15)
    c.lathe((-2.05, 0, 0), [(.95, 1.2), (.9, 1.5), (.5, 1.95), (.02, 2.1)], k=.08)
    p = Group("#fff4dc", "#f0d8b8", h=.09, tris=1300)
    for a, z, q in ((250, 3.7, .5), (310, 4.2, .4), (200, 4.2, .42), (20, 3.8, .5), (100, 4.0, .46), (270, 4.75, .36), (150, 3.5, .3), (60, 4.85, .3)):
        rr = 3.35 * math.sqrt(max(0, 1 - ((z - 2.9) / 2.65) ** 2)) + .02
        p.ell((C(a) * rr, S(a) * rr, z), (q, q, q * .55), (0, 50, a), k=.03)
    d = Group("#9a5f36", "#6e4028", h=.06, tris=900).box((0, -1.58, .85), (.5, .07, .9), .05).ell((0, -1.58, 1.75), (.5, .08, .35), k=.05).cap((1.1, -1.15, 3.6), (1.35, -1.3, 5.9), .22, .2)
    w = Group("#ffe9a0", "#ffb84a", kind="glow", h=.05, tris=500).ell((1.25, -1.15, 1.9), (.3, .14, .32), (0, 0, 47)).ell((-1.2, -1.2, 2.0), (.28, .14, .3), (0, 0, -45)).ell((.32, -1.68, .95), (.06, .05, .06))
    build("mush_house", [s, c, p, d, w])


def wagon():
    """A travelling shop on four wheels"""
    w = Group("#a8683c", "#6e4028", h=.055, tris=4200)
    w.box((0, 0, 1.0), (1.05, 1.75, .12), .05).box((0, .1, 1.55), (1.0, 1.6, .5), .08, k=.03).box((0, .1, 1.9), (.9, 1.45, .6), .05, op="s", k=.03)
    for x in (-1.15, 1.15):
        for y in (-1.05, 1.15):
            w.torus((x, y, .62), .52, .075, (0, 90, 0), k=.02).ell((x, y, .62), (.14, .13, .13))
            for i in range(6):
                w.cap((x, y, .62), (x, y + C(i * 60) * .5, .62 + S(i * 60) * .5), .04)
        w.cap((x * .55, -1.6, .85), (x * .62, -3.3, .75), .055, .045)
    for y in (-1.4, 1.6):
        for x in (-.95, .95):
            w.cap((x, y, 1.4), (x, y, 2.6), .06)
    r = Group("#6a4ab8", "#3a2870", h=.07, tris=2200).tube([(0, -1.85, 2.55), (0, 0, 2.8), (0, 2.0, 2.55)], [1.25, 1.3, 1.25], n=6, flat=(1, 1, 1.9)).box((0, 0, 1.75), (2, 3, .72), .02, op="s", k=.03)
    st = Group("#ffd65a", "#e8a03a", h=.05, tris=1100)
    for x in (-1.25, 1.25):
        for y in range(8):
            st.ell((x * .98, -1.75 + y * .52, 2.42), (.1, .27, .2), k=.02)
    e = Group("#ffe9a0", "#ffb03a", kind="glow", h=.035, tris=600)
    for x, y in ((-1.2, -1.8), (1.2, -1.8), (1.15, 1.95)):
        e.ell((x, y, 2.05), (.13, .13, .18))
    g = Group("#58b8a8", "#2a6a70", h=.045, tris=1500)
    for x, y, q in ((-.55, -.9, .24), (.1, -.7, .28), (.6, -1.0, .2), (-.4, .1, .26), (.45, .2, .3)):
        g.ell((x, y, 2.05), (q, q, q * 1.1)).cap((x, y, 2.2), (x, y, 2.05 + q * 1.5), q * .35)
    build("wagon", [w, r, st, g, e])


def odds():
    """market and temple furniture"""
    reset()
    for i, (a, b) in enumerate((("#3aa8b8", "#fff2d8"), ("#e8a03a", "#c8503c"))):
        reset()
        w = Group("#a8683c", "#6e4028", h=.05, tris=1500).box((0, -.1, .8), (1.35, .5, .08), .04).box((0, -.4, .4), (1.3, .06, .4), .03)
        for x in (-1.3, 1.3):
            w.cap((x, -.6, 0), (x, -.6, 2.2), .06).cap((x, .7, 0), (x, .7, 2.7), .06)
        c = Group(a, h=.06, tris=900).tube([(0, -1.2, 2.1), (0, -.2, 2.55), (0, .9, 2.8)], [1.5, 1.5, 1.5], n=6, flat=(1, 7, 14))
        q = Group(b, h=.05, tris=700)
        for k in range(7):
            q.ell((-1.35 + k * .45, -1.32, 1.95), (.21, .05, .2), k=.02)
        rng = random.Random(i)
        f = Group(("#ff9a4a", "#7ac85a")[i], ("#c8503c", "#d8b04a")[i], h=.04, tris=1500)
        for k in range(11):
            f.ell((-1.1 + k * .22, -.1 + rng.uniform(-.25, .25), .96), (.13, .13, .13), k=.0)
        build(f"stall_{i}", [w, c, q, f])
    reset()
    build("rug", [Group("#b83a4a", h=.05, tris=300).box((0, 0, .03), (1.5, 1.0, .035), .03), Group("#ffd65a", h=.05, tris=700).torus((0, 0, .06), .55, .06, sq=(1.5, 1, .5)).box((1.35, 0, .06), (.06, .9, .02), .01).box((-1.35, 0, .06), (.06, .9, .02), .01)])
    reset()
    build("pots", [Group("#d08858", "#8a4a38", h=.04, tris=2200).lathe((0, 0, 0), [(.2, 0), (.42, .3), (.38, .65), (.18, .85), (.25, .95)], k=.03).lathe((.75, .2, 0), [(.15, 0), (.3, .2), (.26, .45), (.14, .58), (.19, .65)], k=.03).lathe((.2, -.65, 0), [(.12, 0), (.26, .16), (.24, .3), (.2, .36)], k=.03),
                   Group("#3aa8b8", h=.03, tris=700).torus((0, 0, .48), .41, .035).torus((.75, .2, .32), .29, .03)])
    reset()
    b = Group("#8a5a38", "#5e3a28", h=.05, tris=600).cap((0, 0, -.3), (0, 0, 5.2), .09, .06).cap((-.65, 0, 4.9), (.65, 0, 4.9), .05)
    build("banner", [b, Group("#5a3ab0", "#36207a", h=.05, tris=700).box((0, -.02, 3.7), (.55, .035, 1.15), .03).box((0, 0, 2.45), (.3, .2, .3), .01, (0, 45, 0), op="s", k=.02), Group("#ffd65a", h=.04, tris=500).torus((0, -.07, 3.9), .28, .05, (90, 0, 0)).ell((0, -.07, 3.9), (.1, .04, .1))])
    reset()
    build("brazier", [Group("#4a4660", "#26223a", h=.045, tris=1400).lathe((0, 0, 0), [(.5, 1.0), (.62, 1.3), (.55, 1.35)], wall=.1).cap((0, 0, 0), (0, 0, 1.0), .12, .1).box((0, 0, .06), (.35, .35, .08), .04), Group("#ffd040", "#ff6a20", kind="glow", h=.06, tris=700).ell((0, 0, 1.35), (.42, .42, .25)).cap((0, 0, 1.4), (.05, 0, 2.05), .26, .03, k=.15).cap((.2, .1, 1.4), (.28, .1, 1.75), .16, .02, k=.1)])
    reset()
    t = Group(STONE, SHADE, h=.05, tris=2400).box((0, 0, .15), (.6, .6, .18), .06).cap((0, 0, .3), (0, 0, 1.2), .24, .2, k=.05).box((0, 0, 1.35), (.5, .5, .1), .05).lathe((0, 0, 0), [(.85, 2.0), (.8, 2.08), (.35, 2.4), (.12, 2.6)], k=.03).ell((0, 0, 2.7), (.14, .14, .18))
    for a in range(4):
        t.box((C(a * 90 + 45) * .42, S(a * 90 + 45) * .42, 1.7), (.07, .07, .3), .02)
    build("toro", [t, Group("#ffe9a0", "#ffb03a", kind="glow", h=.05, tris=300).ell((0, 0, 1.68), (.24, .24, .24))])
    reset()
    g = Group("#d8503c", "#8a2838", h=.09, tris=3400)      # red wind gate with bells
    for s in (1, -1):
        g.cap((s * 2.9, 0, -.4), (s * 2.55, 0, 5.9), .34, .28)
    g.tube([(-4.3, 0, 6.65), (-2, 0, 6.2), (2, 0, 6.2), (4.3, 0, 6.65)], [.26, .32, .32, .26], n=10, flat=(1, .8, 1.2)).cap((-3.3, 0, 4.9), (3.3, 0, 4.9), .2).box((0, 0, 5.5), (.3, .16, .5), .05)
    k = Group("#4a4660", "#2a2640", h=.08, tris=900).tube([(-4.6, 0, 7.05), (-2, 0, 6.55), (2, 0, 6.55), (4.6, 0, 7.05)], [.2, .26, .26, .2], n=10, flat=(1, .5, 1.4)).cap((2.9, 0, -.3), (2.86, 0, .5), .46, .42).cap((-2.9, 0, -.3), (-2.86, 0, .5), .46, .42)
    y = Group("#ffd65a", "#c98a2e", kind="shiny", h=.05, tris=1500)
    for x in (-1.6, 0, 1.6):
        y.lathe((x, 0, 0), [(.3, 3.75), (.26, 3.95), (.2, 4.3), (.04, 4.45)], k=.02).cap((x, 0, 4.4), (x, 0, 4.9), .025)
    build("wind_gate", [g, k, y])
    reset()
    o = Group("#f2c14e", "#a8702e", kind="shiny", h=.075, tris=5200)   # the star machine
    o.torus((0, 0, 3.4), 2.6, .12, (90, 0, 0)).torus((0, 0, 3.4), 2.2, .10, (60, 0, 40)).torus((0, 0, 3.4), 1.75, .09, (20, 0, 80)).cap((0, 0, .3), (0, 0, .95), .5, .22).lathe((0, 0, 0), [(1.3, 0), (1.2, .3), (.6, .45)], k=.05).cap((2.35, 0, 4.5), (2.35, 0, 4.5), .3).ell((-1.9, 0, 2.3), (.36, .36, .36)).ell((.6, 1.4, 4.7), (.24, .24, .24))
    build("orrery", [o, Group("#fff2b0", "#ffb84a", kind="glow", h=.07, tris=500).ell((0, 0, 3.4), (.7, .7, .7)), Group("#6ad0ff", "#3a6ae0", kind="glow", h=.05, tris=300).ell((1.5, -.6, 4.2), (.22, .22, .22))])
    reset()
    f = Group(STONE, SHADE, h=.08, tris=4600).lathe((0, 0, 0), [(3.0, -.2), (3.1, .7), (2.95, .8), (2.7, .8), (2.65, .3), (.8, .25), (.55, 1.5), (.7, 1.8)], k=.05).lathe((0, 0, 0), [(1.25, 1.85), (1.35, 2.05), (1.2, 2.1), (.4, 2.0), (.28, 2.9), (.35, 3.1)], k=.05).ell((0, 0, 3.3), (.3, .3, .35), k=.05)
    for i in range(6):
        f.ell((C(i * 60) * 3.0, S(i * 60) * 3.0, .85), (.28, .28, .22), k=.05)
    wa = Group("#7ad8f0", "#3a98d0", h=.08, tris=700, kind="jelly").lathe((0, 0, 0), [(2.7, .45), (2.7, .58), (.02, .6)]).lathe((0, 0, 0), [(1.2, 1.95), (1.2, 2.06), (.02, 2.08)])
    build("fountain", [f, wa])
    reset()
    s = Group(STONE, SHADE, h=.06, tris=4200)                       # an owl of stone, watching the crossroads
    s.box((0, 0, .3), (.85, .85, .35), .08).ell((0, 0, 1.75), (.8, .7, 1.25), k=.1).ell((0, -.05, 3.0), (.78, .7, .68), k=.2).cap((.45, -.1, 3.45), (.62, -.15, 3.95), .2, .04, k=.1).cap((-.45, -.1, 3.45), (-.62, -.15, 3.95), .2, .04, k=.1).cap((0, -.65, 2.95), (0, -.9, 2.7), .13, .03, k=.04)
    for q in (1, -1):
        s.ell((q * .78, .05, 1.7), (.2, .55, 1.0), (0, q * -8, 0), k=.05).torus((q * .32, -.62, 3.1), .24, .05, (80, 0, q * 12), k=.03).ell((q * .3, -.5, .72), (.2, .3, .14), k=.04)
    build("owl", [s, Group("#ffe07a", "#e8a03a", kind="glow", h=.04, tris=300).ell((.32, -.62, 3.1), (.13, .06, .13)).ell((-.32, -.62, 3.1), (.13, .06, .13)), Group(MOSS, MOSS2, h=.06, tris=300).ell((.15, .1, 3.66), (.42, .4, .08), k=.05)])
    reset()
    k = Group(STONE, SHADE, h=.09, tris=6000)                       # a kneeling knight as tall as a house
    k.box((0, 0, .4), (2.0, 2.4, .5), .15).cap((.8, -.6, 1.0), (.85, -1.4, 2.6), .55, .6, k=.15).cap((.85, -1.4, 2.6), (.8, .5, 3.0), .62, .7, k=.2).cap((-.8, .9, 1.3), (-.85, -.6, 1.3), .5, .5, k=.2).cap((-.85, .2, 1.4), (-.75, .5, 3.0), .6, .7, k=.2)
    k.ell((0, .4, 4.4), (1.35, .95, 1.6), k=.25).ell((0, .1, 6.4), (.72, .8, .9), k=.15).box((0, -.68, 6.35), (.55, .12, .07), .03, op="s", k=.03).box((0, -.2, 7.2), (.1, .9, .4), .08, k=.08)
    for q in (1, -1):
        k.ell((q * 1.35, .35, 5.35), (.72, .75, .6), k=.1).tube([(q * 1.45, .3, 5.1), (q * 1.5, -.7, 4.2), (q * .25, -1.9, 4.3)], [.42, .38, .34], n=7, k=.12)
    k.cap((0, -2.0, .9), (0, -2.0, 4.9), .16, .2).box((0, -2.0, 3.8), (.95, .18, .17), .06).box((0, -2.0, 2.2), (.28, .09, 1.5), .04)
    k.lathe((0, .75, 0), [(1.9, .8), (1.7, 2.5), (1.2, 5.0), (.8, 5.6)], folds=8, amp=.07, sq=(1, .75), k=.15)
    build("knight", [k, Group(MOSS, MOSS2, h=.09, tris=900).ell((1.4, .4, 5.95), (.6, .6, .13), k=.1).ell((0, .2, 7.35), (.35, .45, .1), k=.1).ell((-1.0, 1.2, .95), (.9, 1.0, .12), k=.1)])
    reset()
    l = Group("#8ed0f0", "#ffffff", kind="jelly", h=.09, tris=300)
    build("lens", [Group("#fff2b0", "#ffd65a", kind="glow", h=.09, tris=500).ell((0, 0, 0), (.6, .6, .75))])


def balloon():
    b = Group("#e8594a", "#a82a48", h=.16, tris=3600).lathe((0, 0, 0), [(.9, 4.2), (2.4, 5.6), (3.4, 7.6), (3.2, 9.6), (1.9, 11.0), (.02, 11.5)], folds=10, amp=.03, k=.1)
    s = Group("#ffe2a0", "#e8b050", h=.13, tris=2200)
    for i in range(5):
        a = i * 72
        s.tube([(C(a) * .95, S(a) * .95, 4.3), (C(a) * 2.45, S(a) * 2.45, 5.6), (C(a) * 3.45, S(a) * 3.45, 7.6), (C(a) * 3.25, S(a) * 3.25, 9.6), (C(a) * 1.9, S(a) * 1.9, 11.0), (0, 0, 11.55)], [.35, .55, .7, .65, .45, .1], n=14)
    k = Group("#b08050", "#6e4a30", h=.07, tris=2200).lathe((0, 0, 0), [(.85, 0), (1.05, .9), (1.12, 1.0)], wall=.14).lathe((0, 0, 0), [(.85, 0), (.86, .12)], k=.02)
    for i in range(6):
        k.cap((C(i * 60) * 1.02, S(i * 60) * 1.02, .9), (C(i * 60) * .92, S(i * 60) * .92, 4.35), .062)
    build("balloon", [b, s, k, Group("#ffd040", "#ff6a20", kind="glow", h=.07, tris=300).cap((0, 0, 2.6), (0, 0, 3.5), .28, .05)])


FUN = {f"crag_{i}": (lambda i=i: crag(i)) for i in range(3)}
def skytower():
    """A tower to look out from: a leaning-in trunk, a road that winds round it twice and a half, and a round floor under four horns"""
    UP, TOP, TURN = 44.35, 44.4, 2.5
    bone = Group("#b9aea4", "#6d6478", h=.30, tris=5200)
    bone.lathe((0, 0, 0), [(4.6, -2.5), (3.7, 1.0), (2.9, 9), (2.45, 22), (2.6, 34), (3.3, 40), (5.6, 43.4), (6.0, 43.9)], folds=9, amp=.05, k=.3, twist=.0)
    def road(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        r = np.sqrt(x * x + y * y); a = np.arctan2(y, x)
        t = (z + .45) / UP * TURN - a / (2 * np.pi)
        n = np.clip(np.round(t), 0, TURN - 1e-3)
        n = np.where(n + a / (2 * np.pi) > TURN, n - 1, n); n = np.where(n + a / (2 * np.pi) < 0, n + 1, n)
        zc = (n + a / (2 * np.pi)) / TURN * UP - .45
        return np.maximum(np.abs(z - zc) * .86 - .42, np.abs(r - 4.1) - 1.55)
    fl = Group("#cfc4b4", "#7d7488", h=.24, tris=2600)
    fl.lathe((0, 0, 0), [(7.4, 43.7), (7.6, 44.0), (7.4, TOP), (0.02, TOP)], k=.05)
    def way(p):      # room for the head of whoever comes up
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        r = np.sqrt(x * x + y * y); a = np.mod(np.arctan2(y, x), 2 * np.pi)
        end = np.pi * (TURN * 2 % 2)
        d = np.abs(np.mod(a - end + 1.0 + np.pi, 2 * np.pi) - np.pi) - 1.0
        return np.maximum(np.maximum(d * 4.0, np.abs(r - 4.35) - 1.75), np.abs(z - 43.5) - 3.2)
    fl.add(way, A(-7, -7, 40), A(7, 7, 47), op="s", k=.05)
    bone.add(lambda p: np.maximum(way(p), 41.6 - p[..., 2] ), A(-7, -7, 41), A(7, 7, 47), op="s", k=.05)
    bone.add(road, A(-6, -6, -1), A(6, 6, 45), k=.12)
    for i in range(4):
        a = i * 90 + 45
        fl.tube([(C(a) * 6.7, S(a) * 6.7, 43.6), (C(a) * 8.2, S(a) * 8.2, 46.5), (C(a) * 7.6, S(a) * 7.6, 49.6), (C(a) * 5.6, S(a) * 5.6, 52.0)], [.75, .62, .42, .10], n=9, k=.2)
    # a pedestal in the middle, for the light
    fl.lathe((0, 0, 0), [(1.5, TOP - .2), (1.2, TOP + .5), (.7, TOP + 1.3), (.95, TOP + 1.7), (.02, TOP + 1.75)], k=.1)
    g = Group("#ffc060", "#ff7a2a", kind="glow", h=.16, tris=2600)
    for i in range(34):
        a = i / 34 * TURN * 360 + 8
        z = i / 34 * UP + 1.6
        g.box((C(a) * (3.75 - z * .03), S(a) * (3.75 - z * .03), z), (.16, .10 if i % 3 else .10, .55 if i % 3 else 1.0), .05, (0, 0, a))
    for i in range(4):
        a = i * 90 + 45
        g.ell((C(a) * 5.5, S(a) * 5.5, 52.1), (.38, .38, .55))
    build("skytower", [bone, fl, g])


FUN.update(skytower=skytower, colossus=colossus, beast_tent=beast_tent, tent_bits=tent_bits, leviathan=leviathan, moon_gate=moon_gate, seal_door=seal_door, mush_house=mush_house, wagon=wagon, odds=odds, balloon=balloon)
FARS = {"crag_0": 200, "crag_1": 200, "crag_2": 200}
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    for n in args[1:]:
        if n.startswith("view="):
            preview(args[0], n[5:].split(","))
        else:
            reset()
            FUN[n]()
            if n in FARS:
                nature.far(n, FARS[n])