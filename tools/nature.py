"""More trees, desert plants, rocks, camp and ruin pieces, plus light far-away versions of every tree."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from props import branchy, C, S


def crown(name, t, blobs, cols, n, size, seed=1, k=.4, shrink=.82, h=.2, core_t=900, more=(), **kw):
    core = Group(cols[0], h=h, kind="leafcore", tris=core_t)
    for c, r in blobs:
        core.ell(c, [q * shrink for q in r], k=k)
    build(name, [t, core] + list(more), extra=[leaves(name + "L", blobs, n, size, cols, seed, **kw)])


def tree_oak2():
    t = Group("#7d5a40", "#4e3428", h=.08, tris=2400)
    tips = branchy(t, 0, 2.1, .34, 14, n=8, twist=.5, spread=2.3, root=7)
    rng = random.Random(3)
    blobs = [((x, y, z + .3), (1.15 * rng.uniform(.85, 1.2), 1.15 * rng.uniform(.85, 1.2), .62)) for x, y, z in tips] + [((0, 0, 3.5), (1.5, 1.5, .75))]
    crown("tree_oak2", t, blobs, ("#2a6e3e", "#4c9e42", "#a4d65c"), 640, .52, 2)


def birch(name="birch", cols=("#4f9440", "#8ec64a", "#dcee7c"), seed=3):
    t = Group("#efe8dc", "#c9c0b8", h=.05, tris=1500)
    p = [(0, 0, -.3), (.06, .02, 1.6), (-.05, .05, 3.3), (.08, 0, 5.2)]
    t.tube(p, [.17, .13, .10, .03], n=12)
    rng = random.Random(seed)
    q = spline(p, 60)
    for i in range(16):
        c = q[3 + i * 2]
        a = rng.uniform(0, 360)
        t.ell((c[0] + C(a) * .11, c[1] + S(a) * .11, c[2]), (.07, .07, .022), col="#3c3438", k=.005)
    blobs = []
    for i in range(9):
        c = q[min(len(q) - 1, 24 + i * 4)]
        a = i * 137
        L = .75 - i * .045
        e = (c[0] + C(a) * L, c[1] + S(a) * L, c[2] + .38)
        t.cap(tuple(c), e, .035, .012, k=.03)
        blobs.append((e, (.62 - i * .02, .62 - i * .02, .55)))
    blobs.append(((.08, 0, 5.4), (.5, .5, .7)))
    crown(name, t, blobs, cols, 560, .30, seed, k=.25, h=.13, core_t=700, shrink=.72, droop=.7)


def maple():
    t = Group("#6e4a40", "#3e2a2c", h=.075, tris=2400)
    tips = branchy(t, 0, 2.7, .29, 27, n=8, twist=.42, spread=1.7)
    rng = random.Random(5)
    blobs = [((x, y, z + .35), (1.0 * rng.uniform(.85, 1.2), 1.0 * rng.uniform(.85, 1.2), .8)) for x, y, z in tips] + [((0, 0, 4.0), (1.4, 1.4, 1.0))]
    crown("maple", t, blobs, ("#8e1e2a", "#d8412e", "#ff9a4a"), 660, .46, 6)


def tree_tall():
    t = Group("#7a5440", "#4a3028", h=.10, tris=2200)
    t.tube([(0, 0, -.4), (.1, 0, 3), (0, .12, 6.5), (.05, 0, 9.6)], [.55, .36, .28, .10], n=14)
    for i in range(7):
        a = i * 360 / 7
        t.tube([(0, 0, 1.4), (C(a) * .45, S(a) * .45, .4), (C(a) * 1.15, S(a) * 1.15, -.15)], [.24, .22, .06], n=6, k=.25)
    rng = random.Random(8)
    blobs = []
    for i in range(12):
        z = 4.6 + i * .5
        a, L = i * 137.5, 1.75 - i * .11
        e = (C(a) * L, S(a) * L, z + .3)
        t.tube([(0, 0, z), (C(a) * L * .6, S(a) * L * .6, z), e], [.10, .07, .03], n=5, k=.06)
        blobs.append((e, (1.0 - i * .03, 1.0 - i * .03, .42)))
    blobs.append(((0, 0, 10.2), (.6, .6, .8)))
    crown("tree_tall", t, blobs, ("#1f5c3e", "#3d8a44", "#8cc65a"), 620, .50, 9, droop=.5)


def great_oak(name="great_oak", cols=("#1f5f34", "#469a3c", "#a6da5a"), bark=("#7a5a44", "#483228"), seed=12):
    """an old one: 24 m high, and as wide. One sees it from three valleys away"""
    t = Group(*bark, h=.21, tris=3600)
    tips = branchy(t, 0, 12.5, 1.35, seed, n=12, twist=1.5, spread=7.4, lean=.8, root=9, bark_k=.5)
    for i in range(6):      # old bark runs up it in ropes
        a = i * 60
        t.tube([(C(a + q * 26) * (1.62 - q * .13), S(a + q * 26) * (1.62 - q * .13), -.2 + q * 1.7) for q in range(6)], [.46, .36, .32, .28, .20, .10], n=12, k=.4)
    rng = random.Random(seed)
    blobs = [((x, y, z + 1.0), (3.9 * rng.uniform(.8, 1.15), 3.9 * rng.uniform(.8, 1.15), 2.0)) for x, y, z in tips]
    blobs += [((x * .5, y * .5, z + 2.6), (3.4, 3.4, 1.9)) for x, y, z in tips[3::2]] + [((tips[0][0], tips[0][1], tips[0][2] + 3.6), (4.6, 4.4, 2.6))]
    m = Group("#8fb04a", "#567238", h=.16, tris=500)
    for i in range(7):
        a, z = i * 51 + 20, 1.0 + (i * 3 % 7) * .8
        m.ell((C(a) * 1.42, S(a) * 1.42, z), (.62, .62, .20), k=.1)
    crown(name, t, blobs, cols, 2500, 1.15, seed, k=1.1, h=.62, core_t=1500, more=[m], droop=.4)


def great_pine(name="great_pine", cols=("#17503f", "#2a7f52", "#7cc070"), seed=5):
    """32 m of it"""
    t = Group("#7a5238", "#472e24", h=.22, tris=1900)
    t.tube([(0, 0, -.8), (.15, 0, 9), (-.1, .2, 19), (0, 0, 31)], [1.25, .86, .52, .08], n=22)
    for i in range(7):
        a = i * 51.4
        t.tube([(0, 0, 2.6), (C(a) * 1.05, S(a) * 1.05, .9), (C(a) * 2.7, S(a) * 2.7, -.35)], [.60, .50, .14], n=6, k=.5)
    for i in range(9):      # dead stubs below the green
        a, z = i * 137, 4.2 + i * .62
        t.cap((0, 0, z), (C(a) * 1.9, S(a) * 1.9, z + .35), .15, .05, k=.1)
    core = Group(cols[0], h=.46, kind="leafcore", tris=2200)
    blobs = []
    for i in range(11):
        z, r = 7.6 + i * 2.15, 6.1 - i * .52
        core.lathe((0, 0, z), [(r * .96, 0), (r * .70, 1.0), (r * .34, 2.3), (.10, 3.5)], folds=11, amp=.10, phase=i * 1.3, k=.12)
        n = 13 if i < 5 else 9
        for a in range(n):
            q = a * 360 / n + i * 23
            blobs.append(((C(q) * r * .76, S(q) * r * .76, z + .45), (1.35, 1.35, .60)))
    build(name, [t, core], extra=[leaves(name + "L", blobs, 2300, 1.15, cols, seed, droop=1.1)])


def titanwood(i=0):
    """the giants' wood: seventy metres, and boughs as broad as a road, high enough that nothing on the ground can reach you. The hull_ of it is what one stands on"""
    name = "titanwood_%d" % i
    rng = random.Random(50 + i * 7)
    bend_ = [(0, 0, -1.5), (.5, -.3, 14), (-.4, .5, 30), (.3, .2, 46), (0, 0, 63)]
    line = spline(bend_, 65)
    def wood(h, tris, hull=False):
        t = Group("#8a6446", "#4e3630", h=h, tris=tris)
        t.tube(bend_, [3.5, 2.75, 2.25, 1.6, .5], n=30)
        for a in range(7):      # roots one can hide behind
            q = a * 360 / 7 + i * 20
            L = 6.0 + rng.uniform(-.8, 1.4)
            t.tube([(C(q) * 1.6, S(q) * 1.6, 6.5), (C(q) * 3.4, S(q) * 3.4, 2.4), (C(q) * L, S(q) * L, -.9)], [.9, 1.15, .45], n=7, k=1.1)
        if not hull:
            for a in range(11):      # the bark hangs in ropes
                q = a * 360 / 11
                t.tube([(line[min(64, z)][0] + C(q + z * .8) * (3.05 - z * .026), line[min(64, z)][1] + S(q + z * .8) * (3.05 - z * .026), z) for z in (1, 10, 20, 30, 40, 50)], [.62, .5, .46, .40, .30, .15], n=24, k=.5)
        return t
    boughs = []
    for b in range(11):
        z = 17.5 + b * 3.9 + rng.uniform(-.6, .6)
        q = b * 137.5 + i * 60
        L = (13.5 - b * .55) * rng.uniform(.88, 1.1)
        c = line[int(z) + 1]
        up = 1.0 + b * .18
        boughs.append((c, q, L, z, up))
    t, hull = wood(.30, 3000), wood(.5, 420, True)
    tips = []
    for c, q, L, z, up in boughs:
        pts = [(c[0], c[1], z - .8), (c[0] + C(q) * L * .45, c[1] + S(q) * L * .45, z + up * .2), (c[0] + C(q + 7) * L, c[1] + S(q + 7) * L, z + up)]
        for g in (t, hull):
            g.tube(pts, [1.5, .95, .42], n=9, k=.8)
        f = (c[0] + C(q + 34) * L * .86, c[1] + S(q + 34) * L * .86, z + up + 1.2)
        t.tube([pts[1], f], [.55, .22], n=5, k=.4)
        tips += [pts[2], f, tuple((A(*pts[1]) * .35 + A(*pts[2]) * .65).tolist())]
    blobs = []
    for j, (x, y, z) in enumerate(tips):
        s = rng.uniform(.85, 1.15) * (1 if j % 3 < 2 else .8)
        blobs.append(((x, y, z + 2.0 + (j % 3 == 2) * .9), (4.0 * s, 4.0 * s, 1.5 * s)))
    blobs += [((0, 0, 62), (6.4, 6.4, 3.2)), ((3.6, 1, 58.5), (4.8, 4.8, 2.3)), ((-3, -2.4, 57), (4.8, 4.8, 2.3)), ((-.5, 3.6, 59.5), (4.2, 4.2, 2.2))]
    m = Group("#7fa04a", "#4e7038", h=.2, tris=200)
    for j in range(9):
        a, z = j * 51 + 20, 1.5 + (j * 5 % 11) * 1.0
        m.ell((C(a) * 3.0, S(a) * 3.0, z), (1.1, 1.1, .35), k=.15)
    crown(name, t, blobs, (("#1a4f34", "#37803a", "#8ec252"), ("#22543a", "#4a8a3c", "#a8cc58"))[i], 1250, 2.35, 21 + i, k=1.2, h=.8, core_t=900, more=[m], droop=.5)
    reset()
    build("hull_" + name, [hull])


def willow():
    t = Group("#7c6a4e", "#4a3c34", h=.08, tris=2200)
    tips = branchy(t, 0, 2.7, .36, 41, n=8, twist=.6, spread=1.5, lean=.3)
    blobs = [((x, y, z + .2), (1.0, 1.0, .5)) for x, y, z in tips] + [((0, 0, 3.7), (1.5, 1.5, .7))]
    hang = []
    for i in range(20):
        a, L = i * 137.5, 1.5 + .85 * ((i * 7) % 10) / 10
        hang.append(((C(a) * L, S(a) * L, 2.5 - .25 * (i % 3)), (.26, .26, 1.15)))
    core = Group("#5a8a3a", h=.2, kind="leafcore", tris=900)
    for c, r in blobs:
        core.ell(c, [q * .8 for q in r], k=.4)
    for c, r in hang:
        core.ell((c[0], c[1], c[2] + .3), [q * .5 for q in r], k=.2)
    build("willow", [t, core], extra=[leaves("wl", blobs, 260, .5, ("#5a8f3c", "#93bf4e", "#dcec86"), 3), leaves("wh", hang, 420, .62, ("#5a8f3c", "#8cb84a", "#cfe478"), 4, droop=4.0)])


def mangrove():
    t = Group("#6e6048", "#2e2a2c", h=.075, tris=3000)
    t.tube([(0, 0, 1.1), (.2, .1, 2.2), (.1, 0, 3.4)], [.30, .24, .12], n=8)
    for i in range(9):
        a, L = i * 40 + (i % 3) * 9, 1.1 + .4 * (i % 2)
        t.tube([(0, 0, 1.5), (C(a) * L * .5, S(a) * L * .5, 1.15), (C(a) * L * .9, S(a) * L * .9, .4), (C(a) * L, S(a) * L, -.8)], [.15, .11, .085, .06], n=8, k=.12)
    blobs = []
    for i in range(7):
        a, L = i * 137, 1.1 + .4 * (i % 3) * .5
        e = (.1 + C(a) * L, S(a) * L, 3.2 + .3 * (i % 3))
        t.tube([(.15, .05, 2.4 + i * .1), (C(a) * L * .5, S(a) * L * .5, 3.0), e], [.12, .08, .03], n=5, k=.06)
        blobs.append((e, (.95, .95, .5)))
    m = Group("#8aa858", "#5c7a3c", h=.06, tris=500)
    for i in range(5):
        a = i * 72
        m.cap((C(a) * .8, S(a) * .8, 2.95), (C(a) * .84, S(a) * .84, 1.7 + .2 * (i % 2)), .045, .012, k=.02)
    crown("mangrove", t, blobs, ("#33553a", "#5c7f42", "#a3b964"), 480, .44, 12, more=[m])


def kapok():
    t = Group("#a09078", "#5e5148", h=.14, tris=3000)
    t.tube([(0, 0, -.5), (.2, 0, 4), (0, .2, 8), (.1, 0, 11.5)], [.75, .55, .46, .22], n=12)
    for i in range(6):  # buttress fins
        a = i * 60
        t.tube([(C(a) * .3, S(a) * .3, 3.2), (C(a) * .9, S(a) * .9, 1.1), (C(a) * 2.1, S(a) * 2.1, -.25)], [.18, .26, .14], n=7, k=.3)
    rng = random.Random(6)
    blobs = []
    for i in range(12):
        a, L, z = i * 137.5, 2.0 + 1.6 * ((i * 5) % 12) / 12, 8.4 + (i % 4) * 1.05
        e = (C(a) * L, S(a) * L, z + .8)
        t.tube([(.1, 0, z - 1.2), (C(a) * L * .5, S(a) * L * .5, z), e], [.24, .16, .06], n=6, k=.15)
        blobs.append((e, (1.75, 1.75, .75)))
    blobs.append(((0, 0, 12.2), (2.1, 2.1, .9)))
    v = Group("#5c9a44", "#2f6a38", h=.09, tris=900)
    for i in range(9):
        a, L = i * 40, 1.9 + (i % 3) * .55
        v.tube([(C(a) * L, S(a) * L, 9.2), (C(a + 8) * L, S(a + 8) * L, 6.8), (C(a + 3) * L * .96, S(a + 3) * L * .96, 3.4 + (i % 4) * .8)], [.05, .06, .03], n=6, k=.02)
    crown("kapok", t, blobs, ("#14583a", "#2f9a3e", "#9ade50"), 720, .72, 7, k=.5, h=.32, core_t=1100, more=[v])


def fernpalm():
    t = Group("#6a5038", "#3c2c26", h=.055, tris=900)
    for i in range(9):
        t.cap((.02 * i, 0, i * .2 - .2), (.02 * i + .02, 0, i * .2 + .03), .16 - i * .006, .12, k=.015)
    l = Group("#3fae44", "#1c6a3c", h=.055, kind="toon", tris=4200)
    for r_, nn, z, up_ in ((1.9, 9, 1.65, .75), (1.35, 7, 1.75, 1.1)):
        for i in range(nn):
            a = i * 360 / nn + z * 40
            x, y = C(a), S(a)
            l.tube([(.18, 0, z), (.18 + x * r_ * .45, y * r_ * .45, z + up_ * .75), (.18 + x * r_ * .85, y * r_ * .85, z + up_ * .45), (.18 + x * r_ * 1.05, y * r_ * 1.05, z - .25)], [.05, .24, .16, .015], n=8, flat=(1, 1, 3.4), k=.04)
    c = Group("#a8d858", h=.04, tris=300).torus((.36, .1, 1.95), .10, .035, (90, 0, 20)).torus((.05, -.12, 2.0), .08, .03, (90, 0, 80))
    build("fernpalm", [t, l, c])


def acacia():
    t = Group("#8a6a4c", "#543c34", h=.075, tris=2200)
    t.tube([(0, 0, -.3), (.25, 0, 1.2), (.05, .1, 2.4)], [.30, .21, .17], n=9)
    blobs = []
    for i in range(7):
        a, L = i * 51.4, 1.9 + .5 * (i % 2)
        e = (C(a) * L, S(a) * L, 4.0 + .16 * (i % 3))
        t.tube([(.08, .08, 2.3), (C(a) * L * .45, S(a) * L * .45, 3.1), e], [.15, .10, .04], n=7, k=.1)
        blobs.append((e, (1.15, 1.15, .30)))
    blobs.append(((0, 0, 4.3), (1.5, 1.5, .36)))
    crown("acacia", t, blobs, ("#5a7434", "#8ea544", "#d6d272"), 520, .36, 8, k=.3, h=.16)


def cactus():
    g = Group("#4fa060", "#2c6a56", h=.05, tris=2600)
    pr = lambda c, r, H: g.lathe(c, [(r * .85, 0), (r, H * .3), (r * .98, H * .8), (r * .6, H * .96), (.03, H)], folds=10, amp=.13, k=.05)
    pr((0, 0, -.2), .34, 3.6)
    for s, z, H, x in ((1, 1.2, 1.35, .95), (-1, 1.75, 1.05, .85)):
        g.tube([(0, 0, z), (x * .7 * s, 0, z + .02), (x * s, 0, z + .4)], [.17, .19, .20], n=7, k=.08)
        pr((x * s, 0, z + .3), .21, H)
    f = Group("#ff6aa0", "#ffc05a", h=.035, tris=500)
    for x, z in ((0, 3.42), (.95, 2.87), (-.85, 3.13)):
        for i in range(5):
            f.ell((x + C(i * 72) * .09, S(i * 72) * .09, z + .03), (.09, .045, .03), (0, -30, i * 72), k=.01)
    build("cactus", [g, f])


def cactus_b():
    g = Group("#6ab058", "#33735a", h=.045, tris=2000)
    for x, y, r, i in ((0, 0, .52, 0), (.72, .15, .36, 1), (-.45, .55, .30, 2)):
        g.lathe((x, y, -.08), [(r * .7, 0), (r, r * .75), (r * .75, r * 1.45), (.03, r * 1.6)], folds=12, amp=.12, k=.03)
    for i, (x, y, z, a) in enumerate(((-.62, -.35, .35, 20), (-.72, -.30, .85, 50), (-.42, -.42, .88, -25))):  # prickly pear pads
        g.ell((x, y, z), (.27, .09, .33), (0, 0, a), k=.02)
    f = Group("#ffd23a", "#ff7a3a", h=.03, tris=600)
    for x, y, z in ((0, 0, .77), (.72, .15, .53), (-.72, -.30, 1.2), (-.42, -.42, 1.22), (-.45, .55, .44)):
        for i in range(5):
            f.ell((x + C(i * 72) * .07, y + S(i * 72) * .07, z + .02), (.07, .035, .025), (0, -35, i * 72), k=.01)
    build("cactus_b", [g, f])


def tree_ash():
    t = Group("#2c2426", "#15101a", h=.07, tris=3600)
    branchy(t, 0, 3.4, .3, 71, n=9, twist=.55, spread=1.5, lean=.4)
    g = Group("#ffc04a", "#ff5a1a", kind="glow", h=.045, tris=900)
    p = spline([(.02, -.20, .1), (.16, -.19, .8), (-.02, -.24, 1.4), (.1, -.2, 2.0)], 16)
    for a in (0, 130, 240):
        R = rot((0, 0, a))
        g.tube([tuple(R @ q) for q in p], [.03, .045, .035, .012], n=1, k=.01)
    build("tree_ash", [t, g])


def basalt():
    g = Group("#4c4454", "#221c2a", h=.08, tris=2200)
    rng = random.Random(12)
    for i in range(13):
        a, L = i * 137.5, .42 * math.sqrt(i)
        x, y, H = C(a) * L, S(a) * L, 2.7 - L * 1.05 + rng.uniform(-.4, .4)
        c0 = A(x, y, 0)

        def fn(p, c0=c0, H=H):
            q = p - c0
            d = np.max(np.stack([q[..., 0] * C(k * 60) + q[..., 1] * S(k * 60) for k in range(6)], -1), -1) - .33
            return smax(d, np.maximum(q[..., 2] - H, -.6 - q[..., 2]), .04)
        g.add(fn, c0 + A(-.4, -.4, -.6), c0 + A(.4, .4, H), k=.005)
    build("basalt", [g])


def icerock():
    g = Group("#e8fbff", "#4aa0ec", kind="crystal", h=.075, tris=1600)
    for x, y, z, r, H, i in ((0, 0, .9, .5, 2.0, 1), (.7, .2, .5, .36, 1.2, 2), (-.6, .3, .55, .38, 1.35, 3), (.1, -.65, .3, .32, .85, 4), (-.45, -.45, .25, .3, .7, 5)):
        g.rock((x, y, z), (r, r, H), 30 + i, cuts=11, depth=.55, k=.01)
    s = Group("#ffffff", "#c8dcf4", h=.08, tris=500).ell((0, 0, 0), (1.35, 1.25, .32)).ell((.7, -.5, .02), (.6, .5, .22), k=.2)
    build("icerock", [g, s])


def manastone():
    """a dark round boulder that split open, with blue crystal growing out of it on every side"""
    g = Group("#6e6a86", "#3a3650", h=.055, tris=1300).rock((0, 0, .26), (.74, .66, .48), 61, k=.02, cuts=12, depth=.7).rock((-.6, .34, .12), (.36, .34, .28), 62, k=.01).rock((.58, -.40, .10), (.32, .30, .22), 63, k=.01)
    c = Group("#a8f0ff", "#1a8ce8", kind="crystal", h=.05, tris=1100)
    for i in range(9):
        a, t = i * 137.5, (i / 8.) ** .8
        r = .10 + t * .58
        lean = t * .75
        H = (1.0 - t * .55) * (1.0 if i % 3 else .78)
        p0 = A(C(a) * r * .8, S(a) * r * .72, .34 - t * .14)
        d = A(C(a) * lean, S(a) * lean, 1.0)
        d = d / np.linalg.norm(d)
        p1 = p0 + d * H
        w = .22 - t * .07
        c.tube([tuple(p0), tuple(p0 + d * H * .72), tuple(p1)], [w, w * .92, .012], n=1, k=.004)
    build("manastone", [g, c])


def mushrock():
    g = Group("#8d8f9c", "#565a70", h=.06, tris=1600).rock((0, 0, .5), (1.15, .9, .95), 21, k=.03).rock((.85, .3, .25), (.6, .55, .5), 22, k=.02)
    c = Group("#5ad8e0", "#2a6ad0", kind="glow", h=.04, tris=1400)
    st = Group("#e8f0e8", h=.03, tris=500)
    for x, y, z, r in ((-.55, -.5, .95, .26), (-.2, -.72, .62, .20), (.35, -.62, .95, .22), (.95, -.1, .72, .24), (.05, -.1, 1.45, .28), (-.8, 0, .7, .18)):
        st.cap((x * .85, y * .85, z - .3), (x, y, z), r * .28, r * .2)
        c.lathe((x, y, z), [(r, -.02), (r * .9, .06), (r * .5, r * .65), (.01, r * .85)], k=.01)
    build("mushrock", [g, st, c])


def log_():
    t = Group("#7a5a42", "#4a342c", h=.055, tris=1800).cap((-1.7, 0, .32), (1.6, .1, .36), .38, .32).cap((-2.2, 0, .32), (-1.2, 0, .32), .26, .26, op="s", k=.02)
    t.cap((.6, .1, .5), (.9, .4, 1.0), .11, .06, k=.08)
    t.box((2.1, .1, .36), (.5, .8, .8), 0, op="s", k=.01).box((-2.1, 0, .32), (.5, .8, .8), 0, op="s", k=.01).ell((1.58, .1, .36), (.10, .28, .28), col="#e0b888", k=.01).ell((-1.58, 0, .32), (.10, .32, .32), col="#e0b888", k=.01)
    m = Group("#7cc24a", "#4a8a3a", h=.05, tris=700).ell((-.4, 0, .66), (.85, .28, .10)).ell((.9, .05, .66), (.4, .22, .08), k=.1)
    f = Group("#ffb070", "#e0703a", h=.035, tris=500)
    for x, z, r in ((-.9, .42, .17), (-.6, .3, .13), (.3, .45, .15)):
        f.ell((x, -.40, z), (r, .13, .045), k=.01)
    build("log", [t, m, f])


def stump():
    t = Group("#7a5a42", "#4a342c", h=.045, tris=1500).cap((0, 0, -.2), (0, 0, .52), .40, .34)
    t.box((0, 0, 1.05), (.6, .6, .5), 0, op="s", k=.01).ell((0, 0, .55), (.31, .31, .07), col="#e0b888", k=.01)
    for i in range(6):
        a = i * 60
        t.tube([(0, 0, .3), (C(a) * .4, S(a) * .4, .15), (C(a) * .85, S(a) * .85, -.1)], [.16, .13, .04], n=5, k=.12)
    m = Group("#7cc24a", "#4a8a3a", h=.045, tris=400).ell((.25, -.25, .32), (.2, .2, .16)).ell((-.3, .2, .45), (.16, .2, .10), k=.1)
    build("stump", [t, m])


def bush_like(name, cols, size=.27, n=260, sq=1.):
    blobs = [((0, 0, .35), (.62, .6, .45)), ((.5, .1, .25), (.42, .42, .34)), ((-.45, .15, .28), (.45, .42, .36)), ((.05, -.4, .22), (.42, .36, .3))]
    core = Group(cols[0], h=.09, kind="leafcore", tris=400)
    for c, r in blobs:
        core.ell(c, [q * .82 for q in r], k=.2)
    build(name, [core], extra=[leaves(name + "L", blobs, n, size, cols, 5)])


def bush_red():
    bush_like("bush_red", ("#9e3322", "#e0702c", "#ffc860"))


def bush_dry():
    t = Group("#b48c58", "#7a5a42", h=.035, tris=1300)
    rng = random.Random(4)
    for i in range(12):
        a, L = i * 30 + rng.uniform(-9, 9), rng.uniform(.45, .85)
        m = (C(a) * L * .5, S(a) * L * .5, rng.uniform(.25, .45))
        e = (C(a) * L, S(a) * L, rng.uniform(.5, .95))
        t.tube([(0, 0, -.05), m, e], [.035, .027, .010], n=4, k=.01).cap(m, (m[0] + C(a + 60) * .3, m[1] + S(a + 60) * .3, m[2] + .3), .02, .008, k=.01)
    blobs = [((C(i * 60) * .5, S(i * 60) * .5, .65), (.3, .3, .2)) for i in range(6)] + [((0, 0, .75), (.35, .35, .22))]
    build("bush_dry", [t], extra=[leaves("bd", blobs, 90, .2, ("#8c8a40", "#b8ae58", "#e4d890"), 3)])


def reeds():
    """Kept very light: thousands of these line the shores."""
    V, F, Cc = [], [], []
    rng = random.Random(9)
    g0, g1, br = lin("#3f7a3c"), lin("#a8c45a"), lin("#7a4a2c")
    for i in range(13):
        a, r = rng.uniform(0, 360), .55 * math.sqrt(rng.random())
        x, y, H = C(a) * r, S(a) * r, rng.uniform(.9, 1.7)
        lx, ly = C(a) * rng.uniform(.05, .35), S(a) * rng.uniform(.05, .35)
        w = .035
        b = len(V)
        b2 = rng.uniform(0, 180)
        ox, oy = C(b2) * w, S(b2) * w
        V += [(x - ox, y - oy, -.4), (x + ox, y + oy, -.4), (x - ox * .8 + lx * .3, y - oy * .8 + ly * .3, H * .6), (x + ox * .8 + lx * .3, y + oy * .8 + ly * .3, H * .6), (x + lx, y + ly, H)]
        F += [(b, b + 1, b + 3, b + 2), (b + 2, b + 3, b + 4)]
        Cc += [g0, g0, (g0 + g1) / 2, (g0 + g1) / 2, g1]
        if i % 3 == 0:  # cattail
            b = len(V)
            for z, rr in ((H * .72, .0), (H * .76, .045), (H * .98, .045), (H * 1.02, .0)):
                for q in range(5):
                    V.append((x + lx * .6 + C(q * 72) * rr, y + ly * .6 + S(q * 72) * rr, z))
                    Cc.append(br)
            for k in range(3):
                for q in range(5):
                    F.append((b + k * 5 + q, b + k * 5 + (q + 1) % 5, b + k * 5 + 5 + (q + 1) % 5, b + k * 5 + 5 + q))
    me = bpy.data.meshes.new("reeds")
    me.from_pydata([tuple(map(float, q)) for q in V], [], F)
    me.update()
    at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.hstack([np.array(Cc, np.float32), np.ones((len(Cc), 1), np.float32)]).ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set_from_vertices([(0, 0, 1)] * len(V))
    ob = bpy.data.objects.new("reeds", me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(bpy.data.materials.new("leaf"))
    raw_export("reeds", ob)


def raw_export(name, ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True, export_animations=False)
    print(f"[model] {name}: {sum(len(p.vertices) - 2 for p in ob.data.polygons)} tris")


def bones():
    b = Group("#f4e8cc", "#b8a080", h=.075, tris=3400)
    b.tube([(-3, 0, .3), (-1, 0, .75), (1, 0, .8), (3.2, 0, .1)], [.12, .2, .19, .08], n=12)
    for i in range(6):
        x = -1.6 + i * .7
        H = 1.9 - abs(i - 2.4) * .28
        for s in (1, -1):
            b.tube([(x, 0, .7), (x + .1, s * H * .62, H * .95), (x + .15, s * H * .72, H * .3), (x + .05, s * H * .45, -.2)], [.12, .11, .09, .05], n=8, k=.05)
    b.ell((-3.8, 0, .55), (.85, .5, .5), k=.1).ell((-4.6, 0, .35), (.55, .34, .28), k=.15)
    for s in (1, -1):
        b.ell((-3.95, s * .42, .72), (.24, .18, .20), op="s", k=.04).tube([(-3.3, s * .3, .9), (-2.9, s * .6, 1.4), (-3.2, s * .7, 1.8)], [.12, .09, .02], n=6)
    build("bones", [b])


# ------------------------------------------------------------------ made by people (and things that are not people)
def camp():
    reset()
    c = Group("#a8583c", "#6a3030", h=.05, tris=2000)
    c.add(lambda p: smax(np.max(np.stack([(np.abs(p[..., 0]) * .82 + p[..., 2] * .57) - 1.12, np.abs(p[..., 1]) - 1.35], -1), -1), -p[..., 2], .02), A(-1.5, -1.4, 0), A(1.5, 1.4, 2.05))
    c.add(lambda p: smax(np.max(np.stack([(np.abs(p[..., 0]) * .82 + p[..., 2] * .57) - 1.0, np.abs(p[..., 1] + .3) - 1.3], -1), -1), -p[..., 2] - .1, .02), A(-1.5, -1.7, -.1), A(1.5, 1.1, 1.9), op="s", k=.02)
    w = Group("#8a6844", "#5a4030", h=.035, tris=900)
    for y in (-1.35, 1.35):
        w.cap((1.45, y, -.2), (-.25, y, 2.3), .05, .04).cap((-1.45, y, -.2), (.25, y, 2.3), .05, .04)
    w.cap((0, -1.55, 1.98), (0, 1.55, 1.98), .045)
    b = Group("#f0e0c0", h=.03, tris=300).ell((0, -1.42, 1.72), (.13, .06, .14)).ell((0, -1.43, 1.6), (.08, .05, .07), k=.03).ell((.05, -1.48, 1.73), .03, op="s").ell((-.05, -1.48, 1.73), .03, op="s")
    build("tent", [c, w, b])
    reset()
    g = Group("#8e8a98", "#5e5a6c", h=.04, tris=1000)
    for i in range(9):
        a = i * 40
        g.rock((C(a) * .55, S(a) * .55, .08), (.17, .14, .13), i + 3, k=.004)
    w = Group("#5a3a28", "#2a1a18", h=.03, tris=600)
    for i in range(5):
        a = i * 72
        w.cap((C(a) * .42, S(a) * .42, .02), (C(a + 180) * .06, S(a + 180) * .06, .5), .06, .05, k=.01)
    e = Group("#ffcf6a", "#ff5a1a", kind="glow", h=.035, tris=400).ell((0, 0, .10), (.3, .3, .10)).ell((0, 0, .28), (.13, .13, .22), k=.1)
    build("campfire", [g, w, e])
    reset()
    w = Group("#a8743c", "#6e4428", h=.03, tris=900).lathe((0, 0, 0), [(.30, 0), (.37, .3), (.38, .45), (.37, .6), (.30, .9)], folds=14, amp=.03)
    m = Group("#5a5666", h=.025, kind="shiny", tris=500)
    for z in (.16, .74):
        m.torus((0, 0, z), .345, .022)
    build("barrel", [w, m])
    reset()
    w = Group("#b88a54", "#7e5834", h=.03, tris=1100).box((0, 0, .4), (.40, .40, .38), .03)
    for s in (1, -1):
        for z in (.08, .72):
            w.box((0, s * .41, z), (.43, .03, .06), .015, k=.004).box((s * .41, 0, z), (.03, .43, .06), .015, k=.004)
        w.cap((-.34, s * .42, .12), (.34, s * .42, .68), .04, k=.004)
    build("crate", [w])
    reset()
    s = Group("#a39ca8", "#69647c", h=.045, tris=2200).lathe((0, 0, 0), [(.95, -.2), (.92, .4), (.95, .75)], folds=12, amp=.03, wall=.26)
    w = Group("#8a5a38", "#5a3828", h=.04, tris=900).cap((-.95, 0, .3), (-.95, 0, 2.3), .07).cap((.95, 0, .3), (.95, 0, 2.3), .07).cap((-1.1, 0, 1.75), (1.1, 0, 1.75), .08)
    r = Group("#4f74b8", "#2c3f78", h=.05, tris=700)
    for sg in (1, -1):
        r.box((0, sg * .45, 2.4), (1.3, .62, .05), .04, (-sg * 38, 0, 0))
    wt = Group("#5ac0e8", "#2a70c8", kind="shiny", h=.05, tris=100).ell((0, 0, .45), (.74, .74, .06))
    bk = Group("#a8743c", h=.03, tris=300).lathe((.1, 0, 1.0), [(.13, 0), (.18, .3)]).cap((.1, 0, 1.3), (.1, 0, 1.75), .015)
    build("well", [s, w, r, wt, bk])
    reset()
    w = Group("#9a6a40", "#5e3e28", h=.03, tris=1100).cap((0, 0, -.2), (0, 0, 1.9), .07, .055)
    w.box((.22, -.07, 1.55), (.5, .035, .15), .02, (0, -4, 0)).box((-.25, -.07, 1.15), (.45, .035, .14), .02, (0, 5, 0))
    w.box((.72, -.07, 1.6), (.12, .035, .12), .02, (0, 45, 0), k=.01).box((-.70, -.07, 1.19), (.11, .035, .11), .02, (0, 45, 0), k=.01)
    build("sign", [w])
    reset()
    s = Group("#a29fae", "#625e78", h=.06, tris=2400)
    s.box((0, 0, .35), (.75, .75, .35), .08).box((0, 0, .85), (.55, .55, .2), .06, k=.03)
    s.lathe((0, 0, 1.0), [(.44, 0), (.36, .8), (.30, 1.4), (.20, 1.7)], folds=7, amp=.10, k=.05).ell((0, -.02, 2.95), (.22, .21, .25), k=.04)
    s.lathe((0, 0, 3.02), [(.44, .0), (.40, .05), (.18, .14), (.12, .5), (.02, .85)], k=.02)
    s.tube([(.26, 0, 2.5), (.45, -.2, 2.2), (.35, -.5, 2.25)], [.12, .10, .08], n=6, k=.05).tube([(-.26, 0, 2.5), (-.48, -.15, 2.1), (-.42, -.42, 1.9)], [.12, .10, .08], n=6, k=.05)
    s.cap((.36, -.52, 1.05), (.36, -.52, 3.1), .045, k=.02)
    m = Group("#7cc24a", "#4a8a3a", h=.05, tris=500).ell((.1, .1, .74), (.6, .55, .07)).ell((-.2, .1, 2.62), (.2, .2, .08), k=.05)
    gl = Group("#a0f0ff", "#5a8aff", kind="glow", h=.04, tris=200).rock((.36, -.52, 3.25), (.13, .13, .2), 3, cuts=9, depth=.6)
    build("statue", [s, m, gl])


def ruins():
    reset()
    for nm, H in (("pillar", 4.6), ("pillar_b", 2.1)):
        reset()
        s = Group("#d8cdb8", "#928a90", h=.06, tris=1700)
        s.box((0, 0, .15), (.62, .62, .22), .05).lathe((0, 0, .3), [(.44, 0), (.42, H * .5), (.37, H - .3)], folds=12, amp=.05, k=.03)
        if nm == "pillar":
            s.lathe((0, 0, H - .1), [(.40, 0), (.58, .3), (.60, .42)], k=.03).box((0, 0, H + .42), (.68, .68, .13), .04, k=.02)
        else:
            s.box((.3, 0, H + .25), (1, 1, .35), .05, (0, 28, 10), op="s", k=.03).rock((1.0, .3, .1), (.42, .38, .3), 4, k=.01)
        m = Group("#7cb84a", "#4a8a3a", h=.05, tris=500).ell((.2, .3, .36), (.45, .4, .10))
        for a in (20, 200):
            m.tube([(C(a) * .43, S(a) * .43, .3), (C(a + 50) * .45, S(a + 50) * .45, H * .3), (C(a + 90) * .43, S(a + 90) * .43, H * .55)], [.07, .06, .02], n=8, k=.02)
        build(nm, [s, m])
    reset()
    s = Group("#8f98aa", "#545a78", h=.075, tris=1500).rock((0, 0, 1.35), (.72, .42, 1.95), 77, cuts=14, depth=.7, k=.02)
    r = Group("#a0f8ff", "#5a90ff", kind="glow", h=.035, tris=700)
    r.torus((0, -.35, 2.0), .20, .032, (90, 0, 0)).cap((0, -.37, 1.7), (0, -.40, .95), .03).cap((0, -.39, 1.4), (.2, -.36, 1.6), .028).cap((0, -.39, 1.2), (-.2, -.36, 1.42), .028)
    m = Group("#7cc24a", "#4a8a3a", h=.055, tris=400).ell((.1, 0, 2.95), (.4, .3, .13)).ell((0, 0, .05), (.85, .6, .14))
    build("menhir", [s, r, m])
    reset()
    s = Group("#e4b878", "#a8683c", h=.06, tris=900)
    s.add(lambda p: smax(np.maximum(np.abs(p[..., 0]), np.abs(p[..., 1])) - (.62 - p[..., 2] * .055), np.maximum(p[..., 2] - 5.2 + np.maximum(np.abs(p[..., 0]), np.abs(p[..., 1])) * 1.8, -p[..., 2] - .3), .03), A(-.65, -.65, -.3), A(.65, .65, 5.3))
    r = Group("#6af0e0", "#2aa0c8", kind="glow", h=.035, tris=900)
    for a in (0, 90, 180, 270):
        R = rot((0, 0, a))
        for z in (1.2, 2.0, 2.8, 3.6):
            y = -(.62 - z * .055) - .005
            r.ell(tuple(R @ A(0, y, z)), (.16, .03, .16) if z in (1.2, 2.8) else (.05, .03, .24), (0, 0, a))
    g = Group("#ffd766", "#e0982a", kind="shiny", h=.04, tris=200).add(lambda p: smax(np.maximum(np.abs(p[..., 0]), np.abs(p[..., 1])) - (5.42 - p[..., 2]) * .55, 4.75 - p[..., 2], .02), A(-.4, -.4, 4.7), A(.4, .4, 5.45))
    build("obelisk", [s, r, g])
    reset()
    w = Group("#9a5a3c", "#4e3038", h=.055, tris=2400).cap((0, 0, -.3), (0, 0, 3.4), .32, .28)
    for z, sg in ((.9, 1), (1.95, -1), (2.95, 1)):
        w.ell((0, -.1, z), (.48, .42, .46), k=.05).ell((0, -.46, z - .08), (.12, .16, .12), k=.05)
        for s in (1, -1):
            w.ell((.17 * s, -.42, z + .13), (.11, .08, .10), op="s", k=.02)
            w.tube([(.40 * s, 0, z + .1), (.85 * s, 0, z + .3), (.95 * s, 0, z + .65)], [.12, .09, .02], n=6, k=.04)
        w.box((0, -.46, z - .28), (.24, .1, .035), .02, op="s", k=.01)
    e = Group("#9affc0", "#3ae0a0", kind="glow", h=.03, tris=500)
    for z in (.9, 1.95, 2.95):
        for s in (1, -1):
            e.ell((.17 * s, -.39, z + .13), (.055, .035, .055))
    build("totem", [w, e])
    reset()
    w = Group("#a87848", "#5e4030", h=.05, tris=1800)
    w.ell((0, 0, .45), (.72, 1.85, .55)).ell((0, 0, .68), (.60, 1.68, .55), op="s", k=.03).box((0, 0, 1.2), (2, 3, .45), .01, op="s", k=.02)
    w.box((0, .5, .62), (.62, .16, .035), .02).box((0, -.6, .62), (.62, .16, .035), .02)
    w.cap((.2, -1.0, .75), (1.4, .9, .5), .035).ell((1.5, 1.05, .47), (.10, .3, .03), (0, 0, 32), k=.02)
    build("boat", [w])
    reset()
    h_ = Group("#f0cf6a", "#b8843a", h=.055, tris=900).cap((-.55, 0, .55), (.55, 0, .55), .58)
    h_.box((1.2, 0, .5), (.55, 1, 1), .02, op="s").box((-1.2, 0, .5), (.55, 1, 1), .02, op="s")
    for x in (-.35, .35):
        h_.torus((x, 0, .55), .585, .025, (0, 90, 0), col="#a86a34", k=.004)
    build("haybale", [h_])


def clouds():
    """Big solid cartoon cumulus: melted spheres with flat bellies."""
    rng = random.Random(77)
    for i in range(4):
        reset()
        g = Group("#ffffff", "#ffffff", h=.075, tris=2600)
        n = (9, 12, 7, 15)[i]
        L = (1.5, 2.1, 1.1, 2.4)[i]
        for q in range(n):
            t = q / (n - 1) * 2 - 1
            r = (.62 - .30 * abs(t)) * rng.uniform(.8, 1.25)
            g.ell((t * L, rng.uniform(-.45, .45) * (1 - abs(t) * .5), r * .55 + rng.uniform(0, .28) * (1 - abs(t))), (r * 1.1, r, r * .92), k=.10)
        for q in range(n):
            t = rng.uniform(-.55, .55)
            r = rng.uniform(.28, .48)
            g.ell((t * L, rng.uniform(-.4, .4), .85 + rng.uniform(-.1, .35) * (1 - abs(t))), r, k=.08)
        g.box((0, 0, -1.0), (9, 9, 1.0), .1, op="s", k=.14)
        build(f"cloud_{i}", [g])


# ------------------------------------------------------------------ far-away stand-ins
def far(name, tris=170):
    import bmesh
    reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, name + ".glb"))
    ob = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Icosphere")][0]
    me = ob.data
    M = np.array(ob.matrix_world)
    co = np.array([v.co for v in me.vertices], np.float32) @ M[:3, :3].T
    ca = me.color_attributes[0]
    col = np.zeros((len(ca.data), 4), np.float32).ravel()
    ca.data.foreach_get("color", col)
    col = col.reshape(-1, 4)[:, :3]
    if ca.domain == "CORNER":
        vc = np.zeros((len(co), 3), np.float32)
        li = np.zeros(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", li)
        vc[li] = col
        col = vc
    mats = [m.name.split(".")[0] for m in me.materials]
    pm = np.zeros(len(me.polygons), np.int32)
    me.polygons.foreach_get("material_index", pm)
    faces = [tuple(p.vertices) for p in me.polygons]
    leaf = [i for i, m in enumerate(mats) if m == "leaf"]
    core = [i for i, m in enumerate(mats) if m == "leafcore"]
    lv = np.unique([v for f, m in zip(faces, pm) if m in leaf for v in f]).astype(int) if leaf else np.zeros(0, int)
    obs = []
    groups = [[i for i in range(len(mats)) if i not in leaf and i not in core], core]
    for gi, g in enumerate(groups):
        fs = [f for f, m in zip(faces, pm) if m in g]
        if not fs:
            continue
        vi = np.unique([v for f in fs for v in f])
        mp = {int(v): i for i, v in enumerate(vi)}
        p, c = co[vi].copy(), col[vi].copy()
        if gi == 1 and len(lv):
            sub = lv[::max(1, len(lv) // 900)]
            d = ((p[:, None] - co[sub][None]) ** 2).sum(-1)
            near = np.argsort(d, 1)[:, :10]
            c = col[sub][near].mean(1)
            cen = p.mean(0)
            p = p + (p - cen) * .10 + (p - cen) / (np.linalg.norm(p - cen, axis=1, keepdims=True) + 1e-5) * .12
        nm = bpy.data.meshes.new("f")
        nm.from_pydata(p.tolist(), [], [[mp[v] for v in f] for f in fs])
        a = nm.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.hstack([c, np.ones((len(c), 1), np.float32)]).ravel())
        bm = bmesh.new()
        bm.from_mesh(nm)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
        bm.to_mesh(nm)
        bm.free()
        o = bpy.data.objects.new("f", nm)
        bpy.context.collection.objects.link(o)
        want = tris if (gi == 1 or not core) else 46
        nt = sum(len(q.vertices) - 2 for q in nm.polygons)
        if nt > want:
            m = o.modifiers.new("d", "DECIMATE")
            m.ratio = want / nt
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="d")
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
        o.data.materials.clear()
        o.data.materials.append(bpy.data.materials.get("far") or bpy.data.materials.new("far"))
        obs.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    raw_export("far_" + name, bpy.context.view_layer.objects.active)


TREES = ["titanwood_0", "titanwood_1", "great_oak", "great_gold", "great_pine", "great_snow", "tree_oak", "tree_oak2", "birch", "birch_gold", "maple", "tree_tall", "tree_pine", "tree_snow", "tree_autumn", "tree_blossom", "tree_dead", "tree_ash", "palm", "mushtree", "willow", "mangrove", "kapok", "fernpalm", "acacia", "cactus", "redrock_0", "redrock_1", "redrock_arch", "tree_ancient"]
FUN = dict(titanwood_0=titanwood, titanwood_1=lambda: titanwood(1), great_oak=great_oak, great_gold=lambda: great_oak("great_gold", ("#8a2a1c", "#e07a26", "#ffd05a"), ("#6e4a40", "#3e2a2c"), 31), great_pine=great_pine, great_snow=lambda: great_pine("great_snow", ("#336470", "#a2d2de", "#ffffff"), 8), tree_oak2=tree_oak2, birch=birch, birch_gold=lambda: birch("birch_gold", ("#b8781e", "#f0b832", "#fff08a"), 4), maple=maple, tree_tall=tree_tall, willow=willow, mangrove=mangrove, kapok=kapok, fernpalm=fernpalm, acacia=acacia,
           cactus=cactus, cactus_b=cactus_b, tree_ash=tree_ash, basalt=basalt, icerock=icerock, manastone=manastone, mushrock=mushrock, log=log_, stump=stump, bush_red=bush_red, bush_dry=bush_dry, reeds=reeds, bones=bones, camp=camp, ruins=ruins, clouds=clouds)
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    for n in args[1:]:
        if n == "far":
            for t in TREES:
                far(t, 300 if t.startswith(("great", "titan")) else 260 if t.startswith("redrock") or t in ("kapok", "tree_ancient") else 170)
        elif n.startswith("far="):
            for t in n[4:].split(","):
                far(t, 300)
        elif n.startswith("view="):
            preview(args[0], n[5:].split(","))
        else:
            reset()
            FUN[n]()
