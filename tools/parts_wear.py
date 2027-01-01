"""Clothes, hats and everything else that is hung on a person. See parts.py."""
from sculpt import *
from parts import SIDES, P1, P1D, P2, P2D, SK, TAU, torso, sleeve, hand, fy, draw, rig, wrap


def over(g, base, shape, lift, lo, hi, k=.0015, **kw):
    """painted on: the skin of base, a little higher, wherever shape (a flat drawing) says so"""
    g.weigh = base
    return g.add(lambda p: smax(base.eval(p) - lift, shape(p), k), lo, hi, **kw)


def seat(g, c, n):
    """from c outwards along n, to where the cloth really is"""
    n = A(*n) / np.linalg.norm(A(*n))
    P_ = np.stack([A(*c) + n * t for t in np.linspace(.12, -.10, 221)]).astype(np.float32)
    d = g.eval(P_)
    i = np.argmax(d <= 0)
    return tuple(P_[i]) if d[i] <= 0 else c


def cloud(c, n, w, grow=0., flip=1):
    """a cloud as tattooed on a robe: a flat drawing at c, looking along n, w from the middle to the side"""
    c, n = A(*c), A(*n)
    n = n / np.linalg.norm(n)
    u = np.cross(A(0, 0, 1), n)
    u = u / np.linalg.norm(u) * flip
    v = np.cross(n, u) * flip

    def fn(p):
        q = p - c
        x, y, d = (q @ u) / w, (q @ v) / w, np.abs(q @ n) / w
        r = lambda a, b, s: np.sqrt((x - a) ** 2 + (y - b) ** 2) - s
        o = r(0, .16, .36)
        for a, b, s in ((-.17, .46, .27), (.24, .40, .25), (-.52, .14, .27), (.56, .12, .27), (.80, -.06, .15), (-.78, -.06, .15)):
            o = np.minimum(o, r(a, b, s))
        o = np.maximum(o, -y - .16 - .05 * np.cos(x * 7))         # nearly flat underneath
        t = np.clip((x + .30) / .75, 0, 1)                       # and a wisp under it
        o = np.minimum(o, np.sqrt((x - (-.30 + .75 * t)) ** 2 + (y + .33 - .04 * np.sin(t * 3.1)) ** 2) - .075 * np.sin(.4 + t * 2.5))
        return np.maximum(o - grow, d - .9).astype(np.float32) * w
    return fn


def sheet(g, prof, half=60., z0=None, th=.0150, folds=3.5, amp=.013, hem=None, off=0., bones=("cape1", "cape2"), k=.03, mid=0.):
    """cloth in one piece, hung round the back. prof: (height, half its width, how far behind) from the top down;
    half: how far round it reaches, in degrees; it falls in a few soft folds that open towards the hem"""
    P = np.array(sorted(prof), np.float32)
    zz = np.linspace(P[0, 0], P[-1, 0], 160)
    if len(P) > 2:
        # (no corners where it changes direction)
        S_ = spline([tuple(q) for q in P], 200)
        X_, Y_ = np.interp(zz, S_[:, 0], S_[:, 1]), np.interp(zz, S_[:, 0], S_[:, 2])
    else:
        X_, Y_ = np.interp(zz, P[:, 0], P[:, 1]), np.interp(zz, P[:, 0], P[:, 2])
    top, low = float(P[-1, 0]), float(P[0, 0])
    H = math.radians(half)
    hem = hem or (lambda a: 0 * a)

    def fn(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        rx, ry = np.interp(z, zz, X_), np.interp(z, zz, Y_)
        a = np.arctan2(x / rx, (y - mid) / ry) - math.radians(off)
        a = np.mod(a + math.pi, 2 * math.pi) - math.pi
        rr = np.sqrt((x / rx) ** 2 + ((y - mid) / ry) ** 2)
        R = np.sqrt(x * x + (y - mid) ** 2) / np.maximum(rr, 1e-3)
        t = a / H
        f = np.clip((top - z) / (top - low), 0, 1)
        w = amp * f ** 1.2 * (np.cos(t * math.pi * folds) + .30 * np.cos(t * math.pi * folds * 2.0 + 1.0)) * np.clip(1.25 - t * t, 0, 1)
        d = np.abs((rr - 1) * R - w) * .93 - th * (1 - .30 * f)
        d = smax(d, (np.abs(a) - H) * R, .012)
        return smax(smax(d, low + hem(t) - z, .012), z - top, .02).astype(np.float32)
    m = float(X_.max()) + .05
    b = float(Y_.max()) + .05
    g.add(fn, (-m, -b, low - .02), (m, b, top + .02), bone=bones[0], k=k)
    if bones[1] == "cape2":
        g.prims[-1].bone = bones[0]
        g.flow = (.66, .30)
    return g


def tops():
    G = []

    def T(n, l="", c=P1, d=P1D, h=.0115, kind="toon", **kw):
        g = Group(c, d, h=h, kind=f"{kind}.top{n}{l}", **kw)
        G.append(g)
        return g
    X = lambda n, c, d=None, h=.0085, kind="toon", **kw: T(n, "x", c, d, h, kind, **kw)

    def belt(g, z=.492, r=.114, t=.018):
        return g.torus((0, 0, z), r, t, sq=(1, .86, 1), bone="hips")

    def lapels(g, w=.012, z0=.500, r=.015, lap=1):
        for s in (lap, -lap):
            g.tube([(.066 * s, .045, .752), (.074 * s, -.036, .742), (.040 * s, -.100 - w, .672), (-.030 * s, -.103 - w, .580), (-.050 * s, -.096 - w, z0)], [r] * 5, n=10, bone="chest", k=.004, flat=(1, 1.6, 1))
        return g
    # 1 fighting gi
    a = T(1, "b", P2, P2D)
    torso(a, .005, lo=.46, neck=.052)
    sleeve(a, .006, "short")
    a = T(1)
    torso(a, .013)
    for s, n in SIDES:
        a.ell((.100 * s, 0, .700), (.040, .060, .042), (0, 30 * s, 0), bone="chest", k=.03)
    a.ell((0, -.125, .760), (.050, .080, .105), bone="chest", op="s", k=.015).lathe((0, 0, 0), [(.142, .345), (.130, .42), (.121, .49)], folds=8, amp=.05, sq=(1, .86), bone="hips", k=.02)
    b = T(1, "b", P2, P2D, h=.0090)
    belt(b, .488, .121, .021).ell((.030, -.120, .488), (.026, .022, .024), bone="hips", k=.008).tube([(.034, -.122, .482), (.050, -.142, .420), (.046, -.138, .350)], [.013, .018, .016], n=6, flat=(1, 1.9, 1), bone="hips", k=.006).tube([(.028, -.122, .482), (.012, -.142, .430), (.006, -.138, .372)], [.013, .018, .016], n=6, flat=(1, 1.9, 1), bone="hips", k=.006)
    # 2 hooded school jacket
    a = T(2)
    torso(a, .014, lo=.385)
    sleeve(a, .012)
    b = T(2, "b", P2, P2D, h=.0105)
    b.torus((0, .012, .752), .086, .034, (16, 0, 0), sq=(1.05, 1, 1), bone="chest").ell((0, .120, .700), (.098, .056, .078), bone="chest", k=.03).ell((0, .100, .765), (.070, .055, .045), bone="chest", op="s", k=.02)
    c = X(2, "#f0c85a", kind="shiny", h=.0055)
    for i in range(4):
        z = .665 - i * .062
        c.ell((.020, -.107 - (.010 if i < 2 else .004) - .012 * (1 - abs(i - .8) / 3), z), (.0095, .006, .0095), bone="chest" if i < 2 else "hips")
    # 3 high collar, plain and dark
    a = T(3)
    torso(a, .015, lo=.36)
    sleeve(a, .013)
    a.lathe((0, .002, 0), [(.092, .735), (.094, .770), (.100, .835)], sq=(1.05, 1), wall=.018, bone="chest", k=.02)
    draw_line(T(3, "b", P2, P2D, h=.0055), .75, .007)
    # 4 loose kimono
    a = T(4)
    torso(a, .017, lo=.44)
    a.ell((0, -.13, .735), (.040, .090, .105), bone="chest", op="s", k=.015)
    sleeve(a, .014, flare=.034)
    for s, n in SIDES:
        a.tube([(.225 * s, .012, .560), (.255 * s, .020, .490), (.285 * s, .018, .410)], [.030, .038, .034], n=6, bone="fore" + n, k=.04)
    a.lathe((0, 0, 0), [(.180, .20), (.160, .32), (.128, .46)], folds=6, amp=.07, sq=(1, .88), bone="hips", k=.02)
    b = T(4, "b", P2, P2D, h=.0090)
    lapels(b, .016)
    b.lathe((0, 0, 0), [(.129, .455), (.131, .49), (.129, .535)], sq=(1, .86), bone="hips").ell((0, .118, .497), (.050, .026, .040), bone="hips", k=.01)
    # 5 armour over a dress
    a = T(5)
    torso(a, .008, lo=.45)
    sleeve(a, .010, flare=.006)
    for s, n in SIDES:
        a.ell((.125 * s, 0, .690), (.062, .058, .054), (0, 30 * s, 0), bone="arm" + n, k=.02)
    a.lathe((0, 0, 0), [(.250, .185), (.225, .27), (.170, .39), (.118, .49)], folds=11, amp=.08, sq=(1, .92), bone="hips", k=.02)
    b = T(5, "b", P2, P2D, h=.0090)
    b.lathe((0, 0, 0), [(.257, .180), (.248, .205)], folds=11, amp=.08, sq=(1, .92), wall=.014, bone="hips").tube([(0, -.108, .728), (0, -.125, .64), (0, -.120, .52)], [.012, .014, .012], n=6, bone="chest")
    m = X(5, "#d8e0f0", "#8a96b8", h=.0095, kind="shiny")
    m.lathe((0, 0, 0), [(.124, .485), (.122, .54), (.136, .635), (.126, .690)], sq=(1, .87), wall=.018, bone="chest").ell((0, 0, .765), (.075, .14, .085), bone="chest", op="s", k=.01)
    for i, a_ in enumerate((-62, -22, 22, 62)):
        t = math.radians(a_)
        m.box((math.sin(t) * .176, -math.cos(t) * .158, .385), (.040, .010, .085), .012, (-20 * math.cos(t), -20 * math.sin(t), a_), bone="hips", k=.002)
    # 6 zip jacket in two colours
    a = T(6)
    torso(a, .017, lo=.395)
    sleeve(a, .015, "elbow")
    for s, n in SIDES:
        a.tube([(.250 * s, 0, .540), (.302 * s, -.01, .476)], [.050, .048], n=1, bone="fore" + n, k=.02)
    b = T(6, "b", P2, P2D)
    b.lathe((0, 0, 0), [(.134, .625), (.142, .650), (.124, .712), (.070, .752)], sq=(1, .87), bone="chest").torus((0, .004, .756), .078, .029, (8, 0, 0), sq=(1.05, 1, 1.2), bone="chest", k=.02)
    for s, n in SIDES:
        b.ell((.118 * s, 0, .688), (.070, .066, .062), (0, 30 * s, 0), bone="arm" + n, k=.02).torus((.299 * s, -.011, .480), .042, .013, (0, -38 * s, 0), bone="fore" + n)
    b.torus((0, 0, .398), .122, .015, sq=(1, .87, 1), bone="hips")
    draw_line(X(6, "#e8e4dc", h=.0055, kind="shiny"), 1, .004)
    # 7 short jacket, straps and a shirt
    a = T(7, "b", P2, P2D)
    torso(a, .006, lo=.42)
    a.lathe((0, .002, 0), [(.062, .735), (.066, .775)], wall=.012, bone="chest", k=.01)
    a = T(7)
    a.lathe((0, 0, 0), [(.128, .575), (.140, .640), (.120, .705), (.066, .755)], sq=(1, .88), wall=.022, bone="chest").box((0, -.14, .66), (.030, .10, .13), .01, (0, 0, 0), bone="chest", op="s", k=.02)
    sleeve(a, .013)
    for s in (1, -1):
        a.box((.066 * s, -.118, .690), (.022, .008, .018), .006, (0, 0, 24 * s), bone="chest", k=.004)
    b = X(7, "#6b3f23", h=.0075)
    for s, n in SIDES:
        b.tube([(.062 * s, -.050, .745), (.075 * s, -.104, .660), (.070 * s, -.112, .560), (.075 * s, -.104, .470)], [.009] * 4, n=9, bone="chest")
        b.torus((.066 * s, 0, .330), .058, .0085, bone="leg" + n).torus((.068 * s, 0, .285), .054, .0085, bone="leg" + n).cap((.110 * s, -.02, .47), (.124 * s, -.01, .30), .008, bone="leg" + n)
    b.torus((0, 0, .600), .122, .009, sq=(1, .88, 1), bone="chest")
    belt(b, .455, .114, .014)
    # 8 t-shirt
    a = T(8)
    torso(a, .010, lo=.40)
    sleeve(a, .009, "short", flare=.006)
    T(8, "b", P2, P2D, h=.0075).torus((0, .0, .744), .060, .010, (8, 0, 0), bone="chest")
    # 9 hoodie
    a = T(9)
    torso(a, .020, lo=.385)
    sleeve(a, .017)
    a.torus((0, .012, .752), .090, .036, (16, 0, 0), sq=(1.05, 1, 1), bone="chest", k=.02).ell((0, .122, .695), (.105, .060, .085), bone="chest", k=.03).ell((0, .100, .768), (.072, .055, .045), bone="chest", op="s", k=.02)
    a.ell((0, -.112, .475), (.080, .026, .045), bone="hips", k=.012)
    b = T(9, "b", P2, P2D, h=.0065)
    for s in (1, -1):
        b.tube([(.030 * s, -.112, .735), (.036 * s, -.132, .680), (.034 * s, -.134, .620)], [.0055, .0055, .0075], n=6, bone="chest")
    b.torus((0, 0, .390), .126, .014, sq=(1, .87, 1), bone="hips")
    # 10 vest
    a = T(10)
    torso(a, .007, lo=.40, hi=.715, neck=.080)
    a.ell((0, -.10, .745), (.055, .075, .060), bone="chest", op="s", k=.02)
    for s in (1, -1):
        a.cap((.066 * s, -.065, .690), (.068 * s, .055, .700), .018, bone="chest", k=.02).cap((.068 * s, -.040, .715), (.070 * s, .030, .720), .016, bone="chest", k=.02)
    belt(T(10, "b", P2, P2D, h=.0085), .425, .116, .015)
    # 11 waistcoat
    a = T(11, "b", P2, P2D)
    torso(a, .006, lo=.42)
    sleeve(a, .011, flare=.004)
    a.lathe((0, .002, 0), [(.064, .735), (.070, .770)], wall=.014, bone="chest", k=.01)
    a = T(11)
    torso(a, .013, lo=.395, hi=.735, neck=.075)
    a.ell((0, -.125, .725), (.036, .08, .095), bone="chest", op="s", k=.015)
    b = X(11, "#f0c85a", kind="shiny", h=.0055)
    for i in range(4):
        b.ell((0, -.112 - .010 * (i < 2), .600 - i * .048), (.0085, .006, .0085), bone="chest" if i < 1 else "hips")
    b.tube([(.004, -.120, .552), (.050, -.124, .515), (.085, -.098, .535)], [.0035] * 3, n=8, bone="hips")
    # 12 plate
    a = T(12, "", P1, P1D, h=.0100, kind="shiny")
    torso(a, .017, lo=.45)
    a.ell((0, -.095, .635), (.105, .045, .070), bone="chest", k=.03)
    for i in range(3):
        a.lathe((0, 0, 0), [(.140 + i * .010, .435 - i * .038), (.128 + i * .010, .480 - i * .038)], sq=(1, .88), wall=.014, bone="hips", k=.003)
    a.torus((0, .0, .752), .072, .022, (6, 0, 0), bone="chest", k=.01)
    sleeve(a, .012)
    for s, n in SIDES:
        a.ell((.135 * s, 0, .708), (.080, .074, .058), (0, 34 * s, 0), bone="arm" + n, k=.004).ell((.150 * s, 0, .672), (.070, .066, .046), (0, 40 * s, 0), bone="arm" + n, k=.003).ell((.217 * s, .010, .580), (.046, .050, .046), bone="arm" + n, k=.004)
    b = T(12, "b", P2, P2D, h=.0070, kind="shiny")
    for s, n in SIDES:
        b.torus((.150 * s, 0, .688), .073, .0085, (0, 38 * s, 0), sq=(1, .95, 1), bone="arm" + n)
    b.tube([(0, -.152, .690), (0, -.158, .630), (0, -.140, .550)], [.008, .012, .006], n=6, bone="chest").cap((-.040, -.150, .652), (.040, -.150, .652), .008, bone="chest")
    # 13 mage's dress with a short cape
    a = T(13)
    torso(a, .010, lo=.45)
    sleeve(a, .012, flare=.018)
    a.lathe((0, 0, 0), [(.215, .20), (.185, .30), (.145, .41), (.118, .49)], folds=10, amp=.07, sq=(1, .9), bone="hips", k=.02)
    a.lathe((0, 0, 0), [(.196, .560), (.186, .600), (.150, .680), (.075, .755)], folds=10, amp=.05, sq=(1, .86), wall=.018, bone="chest", k=.006).torus((0, .0, .756), .070, .018, (6, 0, 0), bone="chest", k=.01)
    b = T(13, "b", P2, P2D, h=.0075)
    b.lathe((0, 0, 0), [(.202, .553), (.197, .575)], folds=10, amp=.05, sq=(1, .86), wall=.013, bone="chest").lathe((0, 0, 0), [(.221, .196), (.214, .222)], folds=10, amp=.07, sq=(1, .9), wall=.013, bone="hips").torus((0, .0, .772), .068, .0075, (6, 0, 0), bone="chest")
    belt(b, .490, .117, .012)
    X(13, "#ff5a5a", "#a81a3a", h=.0055, kind="shiny").ell((0, -.095, .742), (.014, .010, .016), bone="chest")
    # 14 bare: nothing at all
    # 15 long coat, open
    a = T(15, "b", P2, P2D)
    torso(a, .005, lo=.42)
    a = T(15)
    a.lathe((0, .004, 0), [(.205, .155), (.182, .28), (.146, .42), (.128, .50), (.134, .60), (.120, .70), (.068, .755)], folds=6, amp=.05, sq=(1, .9), wall=.020, bone="hips")
    a.prims[-1].bone = "chest"
    a.lathe((0, .004, 0), [(.206, .150), (.184, .28), (.148, .42), (.131, .48)], folds=6, amp=.05, sq=(1, .9), wall=.022, bone="hips", k=.01)
    a.box((0, -.19, .30), (.045, .14, .25), .02, bone="hips", op="s", k=.02).box((0, -.17, .63), (.032, .10, .14), .02, bone="chest", op="s", k=.02)
    sleeve(a, .016, flare=.008)
    for s in (1, -1):
        a.tube([(.060 * s, .050, .770), (.082 * s, -.020, .775), (.070 * s, -.095, .715), (.050 * s, -.128, .620)], [.018, .022, .024, .010], n=8, bone="chest", flat=(1, 1.4, 1), k=.008)
    c = X(15, "#f0c85a", kind="shiny", h=.0055)
    for s in (1, -1):
        for i in range(3):
            c.ell((.062 * s, -.121 + .002 * i, .600 - i * .055), (.0085, .006, .0085), bone="chest" if i < 1 else "hips")
    # 16 field vest over a long shirt
    a = T(16, "b", P2, P2D)
    torso(a, .006, lo=.40)
    sleeve(a, .009)
    a.torus((0, .0, .750), .062, .020, (6, 0, 0), bone="chest", k=.01)
    a = T(16)
    torso(a, .019, lo=.43, hi=.735, neck=.080)
    a.torus((0, .006, .752), .080, .023, (10, 0, 0), sq=(1.05, 1, 1.2), bone="chest", k=.01)
    for s in (1, -1):
        for i in range(3):
            a.cap(((.036 + i * .0) * s, -.128 + .006 * i, .690 - i * .034), (.085 * s, -.108 + .004 * i, .690 - i * .034), .016, bone="chest", k=.004)
        a.box((.055 * s, -.118, .475), (.036, .016, .028), .008, (0, 0, 14 * s), bone="hips", k=.004)
    # 17 blouse and tie
    a = T(17)
    torso(a, .008, lo=.42)
    sleeve(a, .012, flare=.004)
    for s in (1, -1):
        a.tube([(.052 * s, .040, .762), (.066 * s, -.040, .765), (.030 * s, -.092, .728)], [.013, .015, .008], n=6, bone="chest", flat=(1, 1.4, 1), k=.004)
    b = T(17, "b", P2, P2D, h=.0070)
    b.ell((0, -.098, .728), (.014, .012, .014), bone="chest").tube([(0, -.100, .725), (0, -.128, .640), (0, -.128, .560)], [.010, .018, .020], n=7, flat=(1, 2.2, 1), bone="chest", k=.004).cap((0, -.127, .555), (0, -.126, .530), .019, .003, flat=(1, 2.2, 1), bone="chest", k=.004)
    # 18 a hero's suit: one tight piece, a zip and a low collar
    a = T(18)
    torso(a, .007, lo=.395)
    sleeve(a, .006)
    a.lathe((0, .002, 0), [(.066, .738), (.068, .770)], sq=(1.05, 1), wall=.014, bone="chest", k=.012)
    a.ell((0, -.092, .770), (.016, .040, .050), bone="chest", op="s", k=.006)
    b = T(18, "b", P2, P2D, h=.0055)
    b.tube([(0, -.086, .735), (0, -.101, .700), (0, -.110, .650), (0, -.107, .600)], [.0050] * 4, n=8, bone="chest", k=.002).box((0, -.1105, .598), (.0065, .004, .011), .002, bone="chest", k=.001)
    # 19 the same without sleeves, a shield on the chest
    a = T(19)
    torso(a, .007, lo=.395, hi=.735, neck=.070)
    for s, n in SIDES:
        a.ell((.108 * s, 0, .695), (.048, .056, .042), (0, 30 * s, 0), bone="chest", k=.02)
    b = T(19, "b", P2, P2D, h=.0060)
    b.ell((0, -.098, .655), (.046, .018, .040), bone="chest").torus((0, 0, .742), .066, .009, (6, 0, 0), bone="chest")
    # 20 a robe with clouds on it: wide, long, a collar to hide a chin behind
    a = T(20, "", "#1e1c2a", "#12101a")
    a.lathe((0, .002, 0), [(.212, .105), (.196, .20), (.172, .32), (.150, .43), (.134, .53), (.134, .62), (.116, .70), (.066, .757)], folds=5, amp=.035, sq=(1, .90), wall=.022, bone="hips")
    a.prims[-1].bone = "chest"
    a.lathe((0, .002, 0), [(.213, .100), (.197, .20), (.173, .32), (.151, .43), (.137, .50)], folds=5, amp=.035, sq=(1, .90), wall=.024, bone="hips", k=.01)
    a.lathe((0, -.004, 0), [(.080, .735), (.134, .772), (.176, .824), (.190, .884)], sq=(1.02, 1), wall=.017, bone="chest", k=.02)
    a.ell((0, -.185, .905), (.050, .080, .100), bone="chest", op="s", k=.02)
    sleeve(a, .017, flare=.032)
    for s, n in SIDES:
        a.tube([(.225 * s, .010, .565), (.258 * s, .016, .505), (.285 * s, .014, .440)], [.034, .042, .040], n=6, bone="fore" + n, k=.04)
    at = [((.085, -.155, .225), (.45, -1, 0), .078, 1), ((-.095, -.125, .345), (-.55, -1, 0), .060, -1), ((-.115, -.160, .150), (-.6, -1, 0), .056, 1), ((.062, -.100, .600), (.40, -1, 0), .054, -1),
          ((.02, .185, .235), (0, 1, 0), .098, 1), ((-.045, .118, .590), (-.18, 1, 0), .070, -1), ((.185, .02, .300), (1, .1, 0), .060, 1), ((-.195, .03, .250), (-1, .1, 0), .062, 1), ((.110, .135, .400), (.6, 1, 0), .050, -1)]
    w, b = T(20, "x", "#f4f0ea", "#d8d2cc", .0062), T(20, "b", "#c8202c", "#a01824", .0058)
    for c, n, r, f in at:
        c = seat(a, c, n)
        for g, l, o in ((w, .0060, .13), (b, .0125, 0.)):
            over(g, a, cloud(c, n, r, o, f), l, A(*c) - r * 1.6, A(*c) + r * 1.6, bone="hips" if c[2] < .5 else "chest")
    for s, n in SIDES:
        m = (.75 * s, -1, .25)
        c = seat(a, (.250 * s, .010, .520), m)
        for g, l, o in ((w, .0060, .13), (b, .0125, 0.)):
            over(g, a, cloud(c, m, .044, o, s), l, A(*c) - .07, A(*c) + .07, bone="fore" + n)
    # 21 a long open coat with flames round the hem
    x = X(21, "#2a3250", "#1c2238", h=.0110)
    torso(x, .006, lo=.41)
    a = T(21)
    a.lathe((0, .004, 0), [(.226, .110), (.200, .24), (.160, .40), (.136, .50), (.140, .60), (.126, .70), (.078, .757)], folds=6, amp=.04, sq=(1, .9), wall=.020, bone="hips")
    a.prims[-1].bone = "chest"
    a.lathe((0, .004, 0), [(.227, .105), (.201, .24), (.162, .40), (.139, .48)], folds=6, amp=.04, sq=(1, .9), wall=.022, bone="hips", k=.01)
    a.box((0, -.20, .28), (.062, .16, .27), .02, bone="hips", op="s", k=.02).box((0, -.18, .64), (.046, .10, .16), .02, bone="chest", op="s", k=.02)
    sleeve(a, .017, "short", flare=.012)
    a.torus((0, .010, .756), .082, .016, (12, 0, 0), sq=(1.05, 1, 1.2), bone="chest", k=.01).ell((0, -.115, .74), (.050, .060, .06), bone="chest", op="s", k=.01)

    def fire(p):
        t = np.arctan2(p[..., 0], -p[..., 1] * 1.1)
        u = np.abs(np.mod(t * 14 / TAU + .10 * np.sin(p[..., 2] * 60), 1) - .5) * 2
        v = np.abs(np.mod(t * 14 / TAU + .5 + .10 * np.sin(p[..., 2] * 52), 1) - .5) * 2
        return (p[..., 2] - np.maximum(.158 + .105 * np.clip(1 - u * 1.25, 0, 1) ** .8, .158 + .055 * np.clip(1 - v * 1.5, 0, 1))) * .55
    over(T(21, "b", "#e0502a", "#c83020", .0075), a, fire, .0085, (-.27, -.25, .09), (.27, .25, .30), bone="hips")
    for s, n in SIDES:      # and round the arms
        G[-1].torus((.186 * s, .003, .611), .060, .0085, (0, 48 * s, 0), bone="arm" + n)
    # 22 a sailor's collar and a ribbon
    a = T(22)
    torso(a, .010, lo=.435)
    sleeve(a, .012, "short", flare=.014)
    a.ell((0, -.115, .752), (.036, .060, .060), bone="chest", op="s", k=.01)

    def collar(p, e=0.):
        x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
        back = np.maximum(np.maximum(x - .096, .628 - z), -y - .0)
        m = np.clip((z - .632) * .62, 0, 1)
        front = np.maximum(np.maximum(x - m - .040, m - .006 - x), np.maximum(.632 - z, y - .004))
        return np.minimum(back, front) - e
    b = T(22, "b", P2, P2D, h=.0070)
    over(b, a, collar, .0095, (-.15, -.14, .62), (.15, .14, .775), bone="chest")
    for s, n in SIDES:
        b.torus((.184 * s, .003, .613), .060, .0085, (0, 48 * s, 0), bone="arm" + n)
    w = X(22, "#f8f4ee", h=.0050)      # one white line on the collar
    over(w, a, lambda p: np.abs(collar(p) + .013) - .0032, .0125, (-.15, -.14, .635), (.15, .14, .775), bone="chest")
    r = X(22, "#d8303a", "#a82030", h=.0060)
    r.ell((0, -.123, .634), (.013, .011, .013), bone="chest")
    for s in (1, -1):
        r.tube([(.004 * s, -.123, .635), (.034 * s, -.130, .652), (.056 * s, -.122, .632), (.030 * s, -.126, .622), (.004 * s, -.123, .632)], [.006, .012, .013, .010, .005], n=12, bone="chest", k=.003).tube([(.004 * s, -.124, .628), (.018 * s, -.130, .590), (.030 * s, -.127, .548)], [.007, .011, .014], n=6, flat=(1, 1.8, 1), bone="chest", k=.003)
    # 23 a wide collar, open down to the ribs
    a = T(23)
    torso(a, .013, lo=.43, neck=.070)
    sleeve(a, .012, "short", flare=.012)
    a.lathe((0, .002, 0), [(.082, .730), (.132, .772), (.172, .838)], sq=(1.02, 1), wall=.016, bone="chest", k=.02)
    a.ell((0, -.150, .775), (.066, .105, .150), bone="chest", op="s", k=.015)
    b = T(23, "b", P2, P2D, h=.0075)
    for s, n in SIDES:
        b.torus((.184 * s, .003, .613), .059, .0085, (0, 48 * s, 0), bone="arm" + n)
    b.lathe((0, .002, 0), [(.160, .818), (.173, .841)], sq=(1.02, 1), wall=.021, bone="chest").ell((0, -.150, .775), (.070, .105, .150), bone="chest", op="s", k=.01)
    # 25 a trench coat, open, over a shirt and tie
    a = T(25, "x", "#f6f2ea", "#b8b2c4")
    torso(a, .005, lo=.42)
    a.lathe((0, .002, 0), [(.062, .735), (.066, .772)], wall=.013, bone="chest", k=.01)
    b = T(25, "b", P2, P2D, h=.0070)
    b.ell((0, -.094, .730), (.014, .012, .014), bone="chest").tube([(0, -.097, .725), (0, -.122, .640), (0, -.118, .560)], [.010, .018, .020], n=7, flat=(1, 2.2, 1), bone="chest", k=.004).cap((0, -.118, .555), (0, -.116, .520), .019, .003, flat=(1, 2.2, 1), bone="chest", k=.004)
    a = T(25)
    a.lathe((0, .004, 0), [(.216, .135), (.192, .26), (.156, .40), (.138, .50), (.140, .60), (.124, .70), (.072, .755)], folds=6, amp=.05, sq=(1, .9), wall=.020, bone="hips")
    a.prims[-1].bone = "chest"
    a.lathe((0, .004, 0), [(.217, .130), (.194, .26), (.158, .40), (.141, .48)], folds=6, amp=.05, sq=(1, .9), wall=.022, bone="hips", k=.01)
    a.box((0, -.20, .26), (.088, .15, .25), .02, bone="hips", op="s", k=.02).box((0, -.18, .60), (.058, .10, .17), .02, bone="chest", op="s", k=.02)
    sleeve(a, .017, flare=.008)
    a.lathe((0, .004, 0), [(.090, .735), (.112, .770), (.136, .836)], sq=(1.05, 1), wall=.017, bone="chest", k=.016).ell((0, -.140, .815), (.088, .100, .100), bone="chest", op="s", k=.02)
    for s, n in SIDES:
        # turned back in front, and a strap on each shoulder
        a.tube([(.098 * s, -.030, .782), (.088 * s, -.092, .728), (.082 * s, -.126, .655), (.066 * s, -.128, .560)], [.016, .026, .025, .008], n=9, bone="chest", flat=(1, 1.5, 1), k=.006)
        a.tube([(.088 * s, .0, .756), (.128 * s, .0, .738), (.166 * s, .002, .700)], [.022, .022, .020], n=6, flat=(1, 1, 2.2), bone="arm" + n, k=.003)
        a.torus((.262 * s, -.003, .524), .050, .0095, (0, 42 * s, 0), bone="fore" + n, k=.003)
        # its belt hangs open at the sides
        a.tube([(.086 * s, -.116, .498), (.140 * s, -.040, .500), (.132 * s, .068, .500), (.0, .138, .500)], [.014] * 4, n=12, flat=(1, 1.5, .8), bone="hips", k=.003)
        a.tube([(.088 * s, -.120, .498), (.096 * s, -.146, .440), (.094 * s, -.150, .372)], [.012, .013, .013], n=6, flat=(1, 1.8, 1), bone="hips", k=.003)
    c = X(25, "#f0c85a", "#b8862a", kind="shiny", h=.0052)
    c.cap((-.017, -.1275, .604), (.017, -.1275, .604), .0042, bone="chest")
    for s, n in SIDES:
        c.ell((.112 * s, -.003, .768), (.0085, .0085, .006), (0, 20 * s, 0), bone="arm" + n)
        for i in range(3):
            c.ell((.104 * s, -.112 - .004 * i, .600 - i * .052), (.0090, .0065, .0090), bone="chest" if i < 1 else "hips")
    # belts, made for a slim waist; the game lets them out to whatever is under them
    W = lambda n, l="", c=P1, d=P1D, h=.0070, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.belt{n}{l}", bone="hips")) or G[-1]
    band = lambda g, z=.480, w=.017, r=.116, t=.012: g.lathe((0, 0, 0), [(r + t / 2, z - w), (r + t, z - w * .8), (r + t, z + w * .8), (r + t / 2, z + w)], sq=(1, .86), wall=t)
    band(W(1))   # plain, a square buckle
    W(1, "b", P2, P2D, .0050, "shiny").box((0, -.1115, .480), (.026, .005, .021), .004).box((0, -.1115, .480), (.016, .02, .011), .002, op="s", k=.002).cap((0, -.114, .480), (.018, -.112, .480), .0035)
    band(W(2), w=.026)   # a champion's
    b = W(2, "b", P2, P2D, .0055, "shiny")
    b.ell((0, -.110, .480), (.046, .011, .036)).torus((0, -.118, .480), .027, .0040, (90, 0, 0), k=.002)
    for s in (1, -1):
        b.ell((.074 * s, -.092, .480), (.020, .010, .021), (0, 0, 42 * s))
    a = band(W(3, h=.0080), w=.030, t=.014)   # a sash, tied at the side
    a.ell((.098, -.074, .480), (.024, .022, .024), k=.008)
    for q in (0, 1):
        a.tube([(.100 + .012 * q, -.082, .470), (.116 + .026 * q, -.100, .385), (.112 + .040 * q, -.104, .270 + .045 * q)], [.014, .021, .022], n=7, flat=(1, 1.7, 1), k=.005)
    b = W(3, "b", P2, P2D, .0060)
    for q in (0, 1):
        b.cap((.094 + .040 * q, -.106, .268 + .045 * q), (.130 + .040 * q, -.102, .268 + .045 * q), .010)
    a = band(W(4), w=.015)   # a fighter's, knotted in front
    a.ell((0, -.122, .480), (.019, .014, .017), k=.004)
    for s in (1, -1):
        a.tube([(.008 * s, -.122, .474), (.034 * s, -.134, .425), (.044 * s, -.132, .365)], [.010, .013, .013], n=7, flat=(1, 1.7, 1), k=.003)
    b = W(4, "b", P2, P2D, .0055)
    for s in (1, -1):
        b.cap((.0335 * s, -.1325, .377), (.0535 * s, -.1325, .377), .0078)
    a = band(W(5), w=.014)   # pouches all round
    for t in (-62, -28, 28, 62, 118, -118):
        q = math.radians(t)
        a.box((math.sin(q) * .134, -math.cos(q) * .117, .462), (.021, .013, .026), .007, (0, 0, t), k=.003)
    b = W(5, "b", P2, P2D, .0050, "shiny")
    b.box((0, -.1115, .480), (.018, .005, .016), .003)
    for t in (-62, -28, 28, 62, 118, -118):
        q = math.radians(t)
        b.ell((math.sin(q) * .1475, -math.cos(q) * .1300, .468), (.0055, .0055, .0055))
    a = band(W(6), w=.012)   # two, one slung low
    a.torus((0, 0, .455), .124, .0095, (0, 13, 0), sq=(1, .88, 1.5), k=.003)
    b = W(6, "b", P2, P2D, .0050, "shiny")
    b.box((0, -.1115, .480), (.017, .005, .015), .003).box((-.040, -.118, .465), (.015, .006, .016), .003, (0, 13, -18))
    a = W(7, h=.0060)   # rope
    for q in (0, 1):
        a.tube([(math.sin(t) * (.121 + .007 * math.cos(t * 13 + q * math.pi)), -math.cos(t) * (.105 + .007 * math.cos(t * 13 + q * math.pi)), .480 + .008 * math.sin(t * 13 + q * math.pi)) for t in np.linspace(0, TAU, 105)], [.0085] * 5, n=104, k=.001)
    a.ell((.030, -.119, .478), (.018, .014, .016), k=.003).tube([(.030, -.122, .470), (.036, -.134, .410), (.032, -.130, .350)], [.0080] * 3, n=7, k=.002).tube([(.036, -.122, .470), (.056, -.130, .425), (.058, -.126, .385)], [.0080] * 3, n=7, k=.002)
    # trousers and skirts
    P = lambda n, l="", c=P1, d=P1D, h=.0110, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.pants{n}{l}", grad=(.05, .45))) or G[-1]
    hip = lambda g, w=.0: g.ell((0, 0, .425), (.116 + w, .096 + w, .058 + w), bone="hips", k=.03).lathe((0, 0, 0), [(.114 + w, .405), (.1185 + w, .430), (.1180 + w, .474)], sq=(1, .875), bone="hips", k=.012)      # all the way up to the waistband, or the skin wins

    def legs(g, a, b, c, w=0.):
        for s, n in SIDES:
            g.cap((.062 * s, 0, .41), (.069 * s, 0, .22), a, b, bone="leg" + n, k=.02).tube([(.069 * s, 0, .22), (.071 * s, .003, .16), (.072 * s, 0, .095)], [b, (b + c) / 2 + w, c], n=4, bone="shin" + n, k=.02)
        return hip(g)
    a = P(1)   # baggy, gathered at the ankle
    for s, n in SIDES:
        a.tube([(.062 * s, 0, .41), (.073 * s, 0, .30), (.076 * s, -.004, .215)], [.062, .068, .064], n=5, bone="leg" + n).tube([(.076 * s, -.004, .215), (.078 * s, 0, .150), (.074 * s, 0, .105)], [.064, .062, .044], n=4, bone="shin" + n, k=.02)
        for i in range(3):
            a.torus((.076 * s, 0, .185 - i * .028), .058, .008, (6 * (-1) ** i, 0, 0), bone="shin" + n, k=.012)
    hip(a, .004)
    a = P(2)   # wide pleated
    for s, n in SIDES:
        a.lathe((.075 * s, 0, 0), [(.105, .062), (.096, .16), (.080, .28), (.058, .42)], folds=8, amp=.08, sq=(1, 1), bone="leg" + n)
        a.lathe((.075 * s, 0, 0), [(.106, .058), (.098, .15), (.090, .20)], folds=8, amp=.08, bone="shin" + n, k=.01)
    hip(a, .006)
    P(2, "b", P2, P2D, .0085).torus((0, 0, .478), .116, .013, sq=(1, .86, 1), bone="hips")
    a = P(3)   # shorts
    for s, n in SIDES:
        a.cap((.063 * s, 0, .41), (.071 * s, 0, .265), .060, .063, bone="leg" + n)
    hip(a, .003).ell((0, .004, .374), (.048, .082, .046), bone="hips", k=.03)      # (and what is between the legs)
    P(3, "b", P2, P2D, .0085).torus((0, 0, .468), .114, .012, sq=(1, .86, 1), bone="hips")
    a = P(12)   # trousers bound round the shins
    legs(a, .058, .050, .038)
    b = P(12, "b", "#f0ece2", "#c8c0b4", .0062)
    for s, n in SIDES:
        for i in range(6):
            b.torus((.0705 * s, .001, .205 - i * .020), .046 - i * .0016, .0110, (9 * (-1) ** i, 7 * (-1) ** i, 0), sq=(1, 1, 1.15), bone="shin" + n, k=.002)
        b.torus((.067 * s, 0, .285), .054, .0095, (6, 8 * s, 0), bone="leg" + n)
    a = P(4)   # pleated skirt
    a.lathe((0, 0, 0), [(.186, .275), (.160, .36), (.118, .475)], folds=16, amp=.06, sq=(1, .9), bone="hips")
    P(4, "b", P2, P2D, .0085).lathe((0, 0, 0), [(.190, .288), (.185, .302)], folds=16, amp=.06, sq=(1, .9), wall=.012, bone="hips").torus((0, 0, .478), .112, .011, sq=(1, .86, 1), bone="hips")
    a = P(5)   # long skirt
    a.lathe((0, 0, 0), [(.215, .085), (.200, .20), (.160, .36), (.116, .475)], folds=9, amp=.09, sq=(1, .92), bone="hips")
    P(5, "b", P2, P2D, .0085).lathe((0, 0, 0), [(.221, .080), (.216, .105)], folds=9, amp=.09, sq=(1, .92), wall=.014, bone="hips")
    a = P(6, "", P1, P1D, .0100, "shiny")   # plate
    legs(a, .062, .050, .046)
    for s, n in SIDES:
        a.ell((.070 * s, -.018, .215), (.042, .048, .040), bone="leg" + n, k=.004).cap((.060 * s, -.012, .385), (.066 * s, -.012, .275), .056, .052, bone="leg" + n, k=.004)
    b = P(6, "b", P2, P2D, .0070, "shiny")
    for s, n in SIDES:
        b.torus((.069 * s, -.008, .252), .054, .007, bone="leg" + n).ell((.071 * s, -.066, .215), (.014, .008, .016), bone="leg" + n)
    a = P(7)   # straight trousers
    legs(a, .058, .050, .050, .001)
    b = P(7, "b", P2, P2D, .0085)
    b.torus((0, 0, .468), .113, .013, sq=(1, .86, 1), bone="hips").box((0, -.100, .468), (.018, .008, .015), .004, bone="hips")
    a = P(11)   # next to nothing
    for s, n in SIDES:
        a.cap((.060 * s, 0, .412), (.066 * s, 0, .380), .0610, .0585, bone="leg" + n, k=.02)
    hip(a, .003).ell((0, 0, .388), (.040, .070, .040), bone="hips", k=.03)
    P(11, "b", P2, P2D, .0080).torus((0, 0, .470), .113, .0125, sq=(1, .86, 1.2), bone="hips")
    a = P(8)   # torn off below the knee
    for s, n in SIDES:
        a.cap((.063 * s, 0, .41), (.070 * s, 0, .22), .060, .054, bone="leg" + n)
        for i in range(8):
            t = i * TAU / 8 + .3 * s
            a.tube([(.070 * s + math.cos(t) * .038, math.sin(t) * .038, .215), (.071 * s + math.cos(t) * .042, math.sin(t) * .042, .175 - .018 * (i % 3))], [.022, .003], n=1, bone="shin" + n, k=.012)
    hip(a, .003)
    a = P(9)   # balloons
    for s, n in SIDES:
        a.ell((.082 * s, 0, .315), (.092, .092, .098), bone="leg" + n).cap((.070 * s, 0, .25), (.070 * s, 0, .20), .046, .040, bone="leg" + n, k=.03)
    hip(a, .012)
    b = P(9, "b", P2, P2D, .0080)
    for s, n in SIDES:
        b.torus((.070 * s, 0, .205), .043, .012, bone="shin" + n)
    a = P(10)   # a long front cloth over tight trousers
    legs(a, .055, .045, .040)
    b = P(10, "b", P2, P2D, .0095)
    for y, r in ((-.112, 1), (.112, -1)):
        b.box((0, y * 1.06, .33), (.056, .008, .145), .008, (5 * r, 0, 0), bone="hips")
    b.torus((0, 0, .476), .116, .015, sq=(1, .87, 1), bone="hips")
    # shoes
    S = lambda n, l="", c=P1, d=P1D, h=.0100, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.shoes{n}{l}", grad=(0, .2))) or G[-1]

    def shoe(g, w=.0, top=.09):
        for s, n in SIDES:
            g.cap((.072 * s, 0, top), (.073 * s, .002, .055), .040 + w, .042 + w, bone="shin" + n).ell((.075 * s, -.008, .042), (.044 + w, .060 + w, .040 + w), bone="foot" + n, k=.03).ell((.078 * s, -.066, .036), (.042 + w, .050 + w, .034 + w), bone="foot" + n, k=.03)
        return g

    def sole(g, w=.0, z=.009, t=.010):
        for s, n in SIDES:
            g.box((.077 * s, -.036, z), (.047 + w, .086 + w, t), .009, (0, 0, 3 * s), bone="foot" + n)
        return g
    a = S(1)   # sandals, wound to the shin
    sole(a, .0, .008, .009)
    for s, n in SIDES:
        a.tube([(.036 * s, -.045, .020), (.076 * s, -.055, .072), (.118 * s, -.045, .020)], [.011] * 3, n=8, bone="foot" + n, k=.004).tube([(.040 * s, .0, .025), (.076 * s, -.020, .084), (.112 * s, .0, .025)], [.010] * 3, n=8, bone="foot" + n, k=.004).torus((.073 * s, .010, .060), .042, .009, (24, 0, 0), bone="foot" + n, k=.004)
    b = S(1, "b", P2, P2D, .0080)
    for s, n in SIDES:
        for i in range(4):
            b.torus((.071 * s, .003, .100 + i * .020), .034 + i * .002, .0110, (8 * (-1) ** i, 0, 0), bone="shin" + n, k=.004)
    shoe(S(2), .002, .085)   # trainers
    b = sole(S(2, "b", P2, P2D, .0075), .003, .011, .012)
    for s, n in SIDES:
        for i in range(3):
            b.cap((.058 * s, -.040 - i * .016, .078 - i * .009), (.096 * s, -.040 - i * .016, .078 - i * .009), .0055, bone="foot" + n)
        b.ell((.080 * s, -.112, .026), (.030, .014, .016), bone="foot" + n)
    a = shoe(S(3), .004, .11)   # boots to the knee
    for s, n in SIDES:
        a.cap((.070 * s, 0, .200), (.072 * s, 0, .095), .056, .046, bone="shin" + n, k=.02)
    b = sole(S(3, "b", P2, P2D, .0080), .005)
    for s, n in SIDES:
        b.torus((.070 * s, 0, .212), .054, .011, bone="shin" + n)
    a = shoe(S(4), .003, .12)   # soft boots, tied
    for s, n in SIDES:
        a.cap((.071 * s, 0, .165), (.072 * s, 0, .10), .050, .046, bone="shin" + n, k=.02)
    b = S(4, "b", P2, P2D, .0075)
    for s, n in SIDES:
        b.torus((.071 * s, 0, .172), .048, .010, bone="shin" + n).torus((.071 * s, 0, .108), .046, .008, bone="shin" + n).tube([(.074 * s, -.052, .165), (.076 * s, -.062, .110), (.080 * s, -.092, .060)], [.008] * 3, n=6, bone="shin" + n)
    a = shoe(S(6, "", P1, P1D, .0095, "shiny"), .005, .12)   # plate
    for s, n in SIDES:
        a.cap((.071 * s, -.004, .195), (.072 * s, -.002, .10), .054, .046, bone="shin" + n, k=.004).cap((.078 * s, -.085, .045), (.082 * s, -.150, .024), .036, .008, bone="foot" + n, k=.02)
        for i in range(3):
            a.torus((.076 * s, -.020 - i * .030, .050 - i * .004), .040, .012, (72, 0, 0), sq=(1.1, 1, 1), bone="foot" + n, k=.004)
    sole(S(6, "b", P2, P2D, .0080), .004)
    a = S(7)   # wooden, on two teeth
    for s, n in SIDES:
        a.box((.077 * s, -.036, .004), (.045, .086, .008), .006, (0, 0, 3 * s), bone="foot" + n)
        for y in (-.070, .010):
            a.box((.077 * s, y, -.012), (.040, .011, .018), .004, bone="foot" + n, k=.004)
    b = S(7, "b", P2, P2D, .0070)
    for s, n in SIDES:
        for q in (.040, .112):
            b.tube([(.077 * s, -.082, .032), ((.077 * .4 + q * .6) * s, -.045, .066), (q * s, -.002, .018)], [.0080] * 3, n=7, bone="foot" + n)
    a = S(8)   # black shoes, long socks
    for s, n in SIDES:
        a.ell((.075 * s, -.002, .038), (.043, .056, .036), bone="foot" + n).ell((.078 * s, -.066, .034), (.041, .050, .032), bone="foot" + n, k=.03)
    b = S(8, "b", P2, P2D, .0085)
    for s, n in SIDES:
        b.tube([(.069 * s, 0, .195), (.071 * s, .006, .150), (.073 * s, 0, .060)], [.046, .046, .036], n=5, bone="shin" + n).torus((.069 * s, 0, .195), .042, .008, bone="shin" + n, k=.006)
    a = S(10, kind="shiny")   # low and polished, in two colours
    for s, n in SIDES:
        a.ell((.075 * s, .004, .044), (.045, .058, .040), bone="foot" + n).ell((.078 * s, -.058, .036), (.042, .050, .033), bone="foot" + n, k=.03).cap((.072 * s, .002, .110), (.074 * s, .002, .060), .038, .040, bone="shin" + n, k=.012)
    b = S(10, "b", P2, P2D, .0080, "shiny")
    for s, n in SIDES:
        b.ell((.080 * s, -.098, .031), (.040, .034, .031), bone="foot" + n).box((.077 * s, -.036, .008), (.047, .092, .009), .008, (0, 0, 3 * s), bone="foot" + n, k=.006).box((.075 * s, .034, .016), (.040, .024, .016), .008, bone="foot" + n, k=.006)
        b.ell((.075 * s, .050, .052), (.036, .020, .036), bone="foot" + n, k=.008)
        for i in range(3):
            b.cap((.062 * s, -.026 - i * .015, .083 - i * .009), (.090 * s, -.026 - i * .015, .083 - i * .009), .0050, bone="foot" + n)
    # hands
    H = lambda n, l="", c=P1, d=P1D, h=.0080, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.gloves{n}{l}", grad=(.38, .58))) or G[-1]
    along = lambda s, u: (.215 * s + .085 * u * s, .005 - .015 * u, .58 - .10 * u)

    def glove(g, w=.0045, fing=True):
        for s, n in SIDES:
            h = "hand" + n
            g.ell((.317 * s, -.015, .455), (.030 + w, .036 + w, .042 + w), (0, -35 * s, 0), bone=h, k=.012)
            for i in range(4):
                y = -.042 + i * .019
                e = (.345 * s, y - .004, .392 + abs(i - 1.4) * .006) if fing else (.336 * s, y - .001, .418)
                g.cap((.330 * s, y, .43), e, .0125 + w, .0105 + w, bone=h, k=.006)
            g.cap((.305 * s, -.045, .462), (.300 * s, -.068, .428) if fing else (.303 * s, -.055, .448), .013 + w, .011 + w, bone=h, k=.01)
        return g
    a = H(1)
    for s, n in SIDES:
        a.cap(along(s, .62), along(s, 1.0), .046, .044, bone="fore" + n)
    glove(H(2))
    b = H(2, "b", P2, P2D, .0070)
    for s, n in SIDES:
        b.torus(along(s, .98), .038, .012, (0, -40 * s, 0), bone="fore" + n)
    glove(H(3), fing=False)
    b = H(3, "b", P2, P2D, .0065)
    for s, n in SIDES:
        b.box((.338 * s, -.016, .462), (.006, .026, .014), .004, (0, -35 * s, 0), bone="hand" + n).torus(along(s, 1.0), .036, .009, (0, -40 * s, 0), bone="fore" + n)
    a = glove(H(4, "", P1, P1D, .0080, "shiny"), .007)
    for s, n in SIDES:
        a.cap(along(s, .15), along(s, 1.0), .054, .044, bone="fore" + n, k=.01)
        for i in range(3):
            a.torus(along(s, .30 + i * .28), .052 - i * .004, .008, (0, -40 * s, 0), bone="fore" + n, k=.004)
    b = H(4, "b", P2, P2D, .0065, "shiny")
    for s, n in SIDES:
        b.torus(along(s, .10), .054, .009, (0, -40 * s, 0), bone="fore" + n)
    a = H(5)
    for s, n in SIDES:
        for i in range(8):
            a.torus(along(s, .02 + i * .14), .0395 - i * .0008, .0100, (10 * (-1) ** i, -40 * s, 0), bone="fore" + n, k=.004)
        a.ell((.314 * s, -.013, .462), (.033, .040, .030), (0, -35 * s, 0), bone="hand" + n, k=.006)
    a = glove(H(6))
    for s, n in SIDES:
        a.cap(along(s, .0), along(s, 1.0), .044, .038, bone="fore" + n, k=.02).cap((.175 * s, .002, .625), (.215 * s, .005, .58), .049, .046, bone="arm" + n, k=.02)
    a = H(7, "", "#ffd766", "#c8962e", .0060, "shiny")
    for s, n in SIDES:
        for i in range(3):
            a.torus(along(s, .62 + i * .14), .038, .0060, (6 * i, -40 * s, 0), bone="fore" + n)
    a = glove(H(8), .0055)   # smooth, with a wide cuff: worn over the sleeve
    for s, n in SIDES:
        a.tube([along(s, .22), along(s, .60), along(s, 1.02)], [.054, .046, .041], n=6, bone="fore" + n, k=.012)
    b = H(8, "b", P2, P2D, .0070)
    for s, n in SIDES:
        b.torus(along(s, .20), .050, .0085, (0, -40 * s, 0), bone="fore" + n)
    spacesuit(T, P, S, H, shoe, glove, along)
    boilerhand(T, P, S, H, glove, along)
    scrapper(T, P, H, glove, along)
    for i, who in ((12, (1,)), (13, (-1,)), (14, (1, -1))):
        seamine(H, i, who, glove, along)
    tyre_shoulder(lambda l="", c=P1, d=P1D, h=.0095, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.armour5{l}")) or G[-1])
    boiler_shoulder(lambda l="", c=P1, d=P1D, h=.0095, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.armour4{l}")) or G[-1])
    G += armour()
    G += base_clothes()
    side = {s: n for s, n in SIDES}
    for g in G:
        if g.kind.split(".")[1].rstrip("bx") in ("top0", "top1", "top4", "top5", "top13", "top15", "top20", "top21", "pants4", "pants5", "pants10", "guard1", "guard2"):
            g.skirt = (side[1], side[-1])
    return G


def armour():
    """worn over anything, or over nothing"""
    G = []
    N = lambda n, l="", c=P1, d=P1D, h=.0095, kind="toon", w="armour": G.append(Group(c, d, h=h, kind=f"{kind}.{w}{n}{l}")) or G[-1]

    def shell(g, pec=.0, ridge=0., belly=0.):
        g.lathe((0, 0, 0), [(.138, .498), (.139, .545), (.142, .585)], sq=(1, .90), bone="hips")
        g.lathe((0, 0, 0), [(.139, .525), (.143, .570), (.154, .640), (.142, .700), (.088, .772)], sq=(1, .90), bone="chest", k=.02)
        for s in (1, -1):
            g.ell((.052 * s, -.108, .652), (.056, .034 + pec, .046), (8, 0, 14 * s), bone="chest", k=.016)
            g.ell((.050 * s, .108, .668), (.052, .028, .050), (0, 0, -12 * s), bone="chest", k=.02)
        if ridge:
            g.tube([(0, -.128, .700), (0, -.142, .640), (0, -.128, .560)], [ridge * .6, ridge, ridge * .5], n=6, bone="chest", k=.02)
        g.lathe((0, 0, 0), [(.122, .44), (.122, .56), (.134, .635), (.122, .692), (.072, .748), (.02, .765)], sq=(1, .87), op="s", k=.004)
        g.ell((0, -.018, .790), (.084, .098, .078), op="s", k=.010)
        if belly:      # room for the soft part, in front and behind
            for y in (-.20, .20):
                g.box((0, y, .49), (belly, .16, .120), .030, op="s", k=.006)
        for s in (1, -1):
            g.ell((.176 * s, 0, .672), (.062, .080, .090), (0, 16 * s, 0), op="s", k=.010)
        return g

    def ribs(g, top=.612, w=.064, n=3):
        """the soft part over the belly, in rolls"""
        dz = (top - .500) / n
        for i in range(n):
            z = .500 + dz * i
            r = .1395 + .0050 * i
            g.lathe((0, 0, 0), [(r - .004, z + .0005), (r + .0085, z + dz * .28), (r + .0085, z + dz * .72), (r - .004, z + dz - .0005)], sq=(1, .905), wall=.022, bone="hips" if i < 2 else "chest", k=.0008)
        for s in (1, -1):
            g.box(((.30 + w) * s, 0, .55), (.30, .3, .3), .006, (0, 7 * s, 0), op="s", k=.004)
        return g
    for n in (1, 2):   # stretchy battle armour, with and without shoulder guards
        shell(N(n), .010, belly=.074)
        ribs(N(n, "b", P2, P2D, .0060), w=.072)
        b = N(n, "b", P2, P2D, .0085)
        for s, q in SIDES:
            if n == 2:
                b.tube([(.084 * s, -.112, .690), (.092 * s, -.076, .738), (.094 * s, 0, .762), (.092 * s, .068, .742), (.084 * s, .104, .694)], [.021, .025, .026, .025, .021], n=10, bone="chest", k=.004)
                continue
            for i, (x, z, rx, ry, rz) in enumerate(((.118, .757, .066, .088, .030), (.166, .752, .070, .094, .030), (.216, .734, .070, .090, .027))):
                b.ell((x * s, .004, z), (rx, ry, rz), (0, (8 + 9 * i) * s, 0), bone="chest" if i == 0 else "arm" + q, k=.003)
        if n == 1:
            for s in (1, -1):
                b.ell((.150 * s, .004, .690), (.108, .076, .056), (0, 16 * s, 0), op="s", k=.006)
            b.ell((0, -.010, .790), (.080, .096, .075), op="s", k=.008)
    a = shell(N(3, "", P1, P1D, .0090, "shiny"), .006, .012)   # steel, buckled on with leather
    for s, q in SIDES:
        for i, (x, z, r) in enumerate(((.142, .722, .080), (.166, .690, .074), (.188, .656, .066))):
            a.ell((x * s, .002, z), (r, r * .96, .040), (0, (30 + 5 * i) * s, 0), bone="arm" + q, k=.003)
    b = N(3, "b", P2, P2D, .0070)
    b.lathe((0, 0, 0), [(.1425, .500), (.1445, .522)], sq=(1, .905), wall=.013, bone="hips")
    for s, q in SIDES:
        b.tube([(.066 * s, -.100, .716), (.072 * s, -.050, .752), (.074 * s, .010, .760), (.070 * s, .080, .728)], [.0125] * 4, n=8, bone="chest", k=.003)
        b.torus((.150 * s, .002, .708), .078, .0070, (0, 32 * s, 0), sq=(1, .96, 1), bone="arm" + q)
    # what hangs from the hips
    a = N(1, w="guard", h=.0085)
    for y, t, w_, z0, dz in ((-1, 0, .050, .478, .058), (0, 1, .066, .478, .054), (0, -1, .066, .478, .054), (1, 0, .054, .478, .050)):
        for i in range(3):   # three plates, each a little further out and a little narrower than the one above
            r = (.132 if y else .146) + .0125 * i
            tilt = 20
            z = z0 - dz * (i + .5)
            half = (w_ - .007 * i, .0095, dz * .54) if y else (.0095, w_ - .007 * i, dz * .54)
            a.box((t * r, y * r, z), half, .0075, (tilt * y, -tilt * t, 0), bone="hips", k=.0006)
    b = N(1, "b", P2, P2D, .0075, w="guard").torus((0, 0, .488), .124, .0175, sq=(1, .87, 1.15), bone="hips")
    b.ell((0, -.128, .488), (.030, .012, .020), bone="hips", k=.004)
    a = N(2, "", P1, P1D, .0085, "shiny", "guard")   # steel plates
    for t in (-98, -38, 38, 98):
        c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
        for i in range(2):
            r = .144 + .016 * i
            a.box((s * r, -c * r * .95, .444 - .056 * i), (.046 - .003 * i, .0085, .036), .008, (-18 * c, -18 * s, t), bone="hips", k=.0006)
    b = N(2, "b", P2, P2D, .0075, w="guard").torus((0, 0, .488), .124, .0135, sq=(1, .87, 1.2), bone="hips")
    return G


def spacesuit(T, P, S, H, shoe, glove, along):
    """what one wears on the moon, a piece at a time. The same one as in landing.py"""
    grey, dark, red, rust = "#d5d8e6", "#7f86a6", "#e8503a", "#a82c2c"
    a = T(24)
    torso(a, .024, lo=.415, hi=.745, neck=.082)
    sleeve(a, .014)
    for s, n in SIDES:      # creases where it bends, and air in between
        a.ell((.166 * s, .002, .630), (.066, .066, .062), bone="arm" + n, k=.03).ell(along(s, .45), (.058, .058, .060), bone="fore" + n, k=.03)
        for u in (-.06, .06):
            a.torus(along(s, u), .046, .014, (0, -40 * s, 0), bone=("arm" if u < 0 else "fore") + n, k=.012)
    a.torus((0, 0, .470), .128, .016, sq=(1, .86, 1), bone="hips", k=.012)
    x = T(24, "x", grey, dark, .0090)
    x.torus((0, -.002, .762), .118, .021, sq=(1, .96, 1), bone="chest", k=.004)      # the helmet goes on here
    x.box((0, -.136, .615), (.062, .026, .042), .012, bone="chest")
    for s, n in SIDES:
        x.tube([(.045 * s, -.150, .590), (.090 * s, -.150, .535), (.128 * s, -.085, .520), (.120 * s, .075, .530)], [.011] * 4, n=12, bone="chest", k=.003)
    b = T(24, "b", red, rust, .0075)
    for s, n in SIDES:
        b.torus((.176 * s, .002, .621), .060, .0105, (0, 42 * s, 0), sq=(1, 1, 1.6), bone="arm" + n)
    b.ell((.034, -.163, .628), (.010, .007, .010), bone="chest").box((-.012, -.163, .598), (.020, .005, .007), .003, bone="chest")
    a = P(13)
    for s, n in SIDES:
        a.tube([(.064 * s, 0, .41), (.075 * s, 0, .31), (.077 * s, 0, .225)], [.066, .074, .066], n=5, bone="leg" + n).tube([(.077 * s, 0, .225), (.079 * s, .002, .160), (.076 * s, 0, .095)], [.066, .070, .058], n=5, bone="shin" + n, k=.02)
        for z, bn in ((.240, "leg"), (.208, "shin")):
            a.torus((.077 * s, 0, z), .058, .014, bone=bn + n, k=.012)
    a.ell((0, 0, .425), (.128, .108, .062), bone="hips", k=.03).lathe((0, 0, 0), [(.126, .405), (.1300, .430), (.1290, .474)], sq=(1, .875), bone="hips", k=.012)
    b = P(13, "b", red, rust, .0080)
    for s, n in SIDES:
        b.torus((.075 * s, 0, .318), .071, .0115, sq=(1, 1, 1.6), bone="leg" + n)
    a = shoe(S(9), .013, .125)
    for s, n in SIDES:
        a.cap((.073 * s, 0, .160), (.073 * s, 0, .10), .064, .056, bone="shin" + n, k=.02)
    b = S(9, "b", grey, dark, .0090)
    for s, n in SIDES:
        b.box((.077 * s, -.036, .010), (.060, .104, .014), .010, (0, 0, 3 * s), bone="foot" + n)
        for i in range(5):
            b.box((.077 * s, -.120 + i * .042, .002), (.062, .008, .012), .003, (0, 0, 3 * s), bone="foot" + n, k=.003)
        b.torus((.073 * s, 0, .170), .060, .013, bone="shin" + n).box((.076 * s, -.058, .088), (.046, .012, .009), .005, (-35, 0, 0), bone="foot" + n)
    a = glove(H(9), .0125)
    for s, n in SIDES:
        a.tube([along(s, .45), along(s, .75), along(s, 1.04)], [.060, .055, .050], n=6, bone="fore" + n, k=.012)
    b = H(9, "b", red, rust, .0070)
    for s, n in SIDES:
        b.torus(along(s, .50), .059, .0095, (0, -40 * s, 0), bone="fore" + n)


IRON, IROND = "#4c4a5c", "#2c2a3a"
LAMP, LAMPD = "#ffd27a", "#ff8a2a"


def boilerhand(T, P, S, H, glove, along):
    """whoever kept the boilers warm down there, a piece at a time: enamel, copper, and a light on inside"""
    a = T(26)      # a stove to live in
    a.lathe((0, 0, 0), [(.118, .425), (.150, .470), (.168, .545), (.170, .625), (.150, .700), (.096, .752)], sq=(1, .88), bone="chest")
    a.ell((0, -.168, .588), (.074, .060, .074), bone="chest", op="s", k=.006)
    b = T(26, "b", P2, P2D, .0075, "shiny")
    for z, r in ((.478, .156), (.682, .158)):
        b.torus((0, 0, z), r, .0100, sq=(1, .88, 1.3), bone="chest")
    b.torus((0, -.143, .588), .075, .0115, (90, 0, 0), bone="chest").torus((0, 0, .752), .092, .0125, sq=(1, .90, 1), bone="chest")
    for i in range(7):
        t = -1.25 + i * 2.5 / 6
        b.ell((.158 * math.sin(t), -.139 * math.cos(t), .682), (.0080, .0080, .0080), bone="chest", k=.002)
    for s, n in SIDES:
        b.ell((.215 * s, .005, .580), (.053, .053, .053), bone="fore" + n)
    x = T(26, "x", IRON, IROND, .0085)
    for i in (-1, 0, 1):      # the bars in front of the fire
        x.cap((.030 * i, -.146, .530), (.030 * i, -.146, .646), .0065, bone="chest", k=.002)
    for s, n in SIDES:      # arms of ribbed hose
        x.ell((.128 * s, 0, .682), (.064, .062, .060), bone="arm" + n)
        for i in range(4):
            u = i / 3
            x.torus(((.148 + .050 * u) * s, .001 + .003 * u, .652 - .050 * u), .044, .0125, (0, -44 * s, 0), bone="arm" + n, k=.010)
        x.cap((.130 * s, 0, .672), (.215 * s, .005, .58), .046, .043, bone="arm" + n)
        for i in range(4):
            x.torus(along(s, .30 + i * .20), .039, .0110, (0, -40 * s, 0), bone="fore" + n, k=.010)
        x.cap(along(s, .05), along(s, 1.0), .042, .040, bone="fore" + n)
    T(26, "x", LAMP, LAMPD, .0100, "glow").ell((0, -.104, .588), (.068, .034, .068), bone="chest")
    a = P(14)      # legs of plate, with a bowl to sit in
    a.ell((0, 0, .440), (.132, .114, .062), bone="hips").box((0, 0, .530), (.3, .3, .050), .01, bone="hips", op="s", k=.006)
    for s, n in SIDES:
        a.cap((.066 * s, 0, .375), (.070 * s, 0, .265), .063, .050, bone="leg" + n).cap((.072 * s, 0, .170), (.073 * s, 0, .095), .048, .058, bone="shin" + n)
    b = P(14, "b", P2, P2D, .0080, "shiny")
    for s, n in SIDES:
        b.ell((.071 * s, -.004, .215), (.055, .056, .050), bone="shin" + n).ell((.071 * s, -.056, .215), (.018, .010, .018), bone="shin" + n, k=.004)
        b.torus((.066 * s, 0, .345), .062, .0085, bone="leg" + n)
    a = S(11)      # a pair of flat-irons
    for s, n in SIDES:
        a.tube([(.076 * s, .040, .050), (.077 * s, -.040, .046), (.079 * s, -.125, .034)], [.050, .052, .016], n=7, bone="foot" + n).box((.077 * s, -.04, -.005), (.10, .16, .022), .002, bone="foot" + n, op="s", k=.003)
        a.cap((.073 * s, 0, .130), (.074 * s, .006, .070), .054, .052, bone="shin" + n, k=.01)
    b = S(11, "b", P2, P2D, .0080, "shiny")
    for s, n in SIDES:
        b.tube([(.076 * s, .046, .010), (.077 * s, -.030, .010), (.080 * s, -.150, .010)], [.056, .058, .010], n=7, flat=(1, 1, 4.2), bone="foot" + n)
        b.torus((.073 * s, 0, .136), .054, .0100, bone="shin" + n)
    # one arm for the cups, one for the piles
    a = glove(H(10, "b", P2, P2D, .0075, "shiny"), .010)
    c, tilt = along(1, .62), (0, -40, 0)
    m = H(10, h=.0095)
    m.lathe(c, [(.064, -.078), (.096, -.056), (.103, .000), (.096, .052), (.058, .078)], e=tilt, bone="foreL")
    m.cap(along(-1, .48), along(-1, .98), .056, .050, bone="foreR")
    for u in (-.030, .030):
        a.lathe(c, [(.096, u - .011), (.109, u - .008), (.109, u + .008), (.096, u + .011)], e=tilt, bone="foreL", k=.002)
    a.torus(along(-1, .98), .049, .0100, (0, 40, 0), bone="foreR").torus(along(-1, .46), .055, .0090, (0, 40, 0), bone="foreR")
    x = H(10, "x", IRON, IROND, .0100)
    x.cap(along(1, .9), along(1, 2.0), .040, bone="foreL")      # the rod, and what it drives
    x.lathe(c, [(.060, -.262), (.128, -.254), (.142, -.234), (.142, -.180), (.126, -.158), (.050, -.142)], e=tilt, bone="foreL", k=.004)
    for i in range(3):
        t = i * TAU / 3 + .5
        R = np.array([math.cos(t) * .070, math.sin(t) * .070])
        w = math.radians(-40)
        q = lambda z: tuple(A(*c) + A(R[0] * math.cos(w) + z * math.sin(w), R[1], -R[0] * math.sin(w) + z * math.cos(w)))
        a.cap(q(-.050), q(-.155), .0125, bone="foreL", k=.002)
    a.lathe(c, [(.138, -.220), (.151, -.216), (.151, -.198), (.138, -.194)], e=tilt, bone="foreL", k=.002)


def boiler_shoulder(N):
    """half a boiler on the one side, a saucer on the other"""
    a, b, x = N(), N("b", P2, P2D, .0080, "shiny"), N("x", IRON, IROND, .0085)
    a.ell((.205, .004, .705), (.122, .124, .112), (0, 24, 0), bone="armL").box((.170, 0, .575), (.3, .3, .095), .004, (0, 24, 0), bone="armL", op="s", k=.006)
    a.ell((-.158, 0, .705), (.070, .076, .042), (0, -28, 0), bone="armR")
    b.torus((.186, .004, .668), .120, .0125, (0, 24, 0), bone="armL").torus((-.160, 0, .692), .068, .0085, (0, -28, 0), bone="armR")
    b.torus((.262, -.092, .742), .031, .0085, (62, 0, 34), bone="armL")      # how hot it is in there
    for i in range(5):
        t = -.9 + i * .9
        b.ell((.186 + .118 * math.cos(t) * .93, .004 + .124 * math.sin(t), .668 - .118 * math.cos(t) * .40), (.0095,) * 3, bone="armL", k=.002)
    x.cap((.236, .030, .795), (.258, .036, .870), .026, .022, bone="armL").torus((.260, .037, .872), .024, .0075, (0, 16, 0), bone="armL", k=.003)
    x.tube([(.155, .105, .735), (.095, .150, .700), (.030, .140, .630)], [.016] * 3, n=8, bone="chest", k=.004)
    N("x", "#fff6dc", "#e8d2a0", .0070).ell((.258, -.088, .740), (.030, .012, .030), (-28, 0, 34), bone="armL")


def scrapper(T, P, H, glove, along):
    """put together from what was lying about: no two pieces were ever meant for each other"""
    a = T(27)      # the drum of a washing machine, standing a little crooked
    a.lathe((0, 0, 0), [(.128, .425), (.146, .455), (.148, .560), (.120, .600)], sq=(1, .90), bone="hips")
    a.box((.066, .004, .664), (.088, .108, .072), .030, (0, 7, 0), bone="chest", k=.006)
    b = T(27, "b", P2, P2D, .0090)
    b.ell((-.062, -.002, .668), (.104, .122, .088), (0, -12, 0), bone="chest").box((.240, 0, .67), (.2, .3, .3), .004, (0, 7, 0), bone="chest", op="s", k=.004)
    b.torus((0, -.126, .512), .060, .0120, (90, 0, 0), bone="hips")
    x = T(27, "x", "#b9b4c8", "#77718c", .0080, "shiny")
    x.torus((0, 0, .588), .122, .0130, sq=(1, .92, 1), bone="chest").torus((0, 0, .750), .066, .0150, bone="chest")
    for z in (.630, .665, .700):      # big stitches of wire down the front, where the two halves meet
        x.cap((-.008, -.118, z - .008), (.040, -.116, z + .008), .0060, bone="chest", k=.002)
    for s, n in SIDES:
        x.cap((.115 * s, 0, .690), (.135 * s, 0, .668), .050, .046, bone="arm" + n)
    x.cap((-.140, .001, .662), (-.215, .005, .580), .033, .030, bone="armR").cap(along(-1, .0), along(-1, .95), .036, .034, bone="foreR").ell((-.215, .005, .580), (.046, .046, .046), bone="foreR")
    x.cap((.140, .001, .662), (.215, .005, .580), .044, .042, bone="armL").ell((.215, .005, .580), (.056, .056, .056), bone="foreL").cap(along(1, 0), along(1, .9), .044, .042, bone="foreL")
    T(27, "x", "#bff4e4", "#58b8b4", .0085, "shiny").ell((0, -.112, .512), (.056, .030, .056), bone="hips")      # the door of it
    a = P(15)      # a pan to sit in, and springs
    a.ell((0, 0, .435), (.134, .116, .056), bone="hips").box((0, 0, .530), (.3, .3, .054), .01, bone="hips", op="s", k=.006)
    for s, n in SIDES:
        a.cap((.066 * s, 0, .385), (.067 * s, 0, .350), .060, .054, bone="leg" + n).cap((.072 * s, 0, .130), (.073 * s, 0, .085), .050, .058, bone="shin" + n)
    b = P(15, "b", P2, P2D, .0070, "shiny")
    for s, n in SIDES:
        for i in range(4):
            b.torus((.068 * s, 0, .318 - .032 * i), .046, .0100, (9, 0, 0), bone=("leg" if i < 3 else "shin") + n, k=.002)
        for i in range(2):
            b.torus((.071 * s, 0, .188 - .032 * i), .046, .0100, (9, 0, 0), bone="shin" + n, k=.002)
    x = P(15, "x", IRON, IROND, .0080)
    for s, n in SIDES:
        x.cap((.067 * s, 0, .36), (.070 * s, 0, .215), .029, bone="leg" + n).cap((.070 * s, 0, .215), (.073 * s, 0, .09), .029, bone="shin" + n)
    # the magnet off a crane
    c, w = along(1, 1.05), math.radians(-40)
    at = lambda u, z: tuple(A(*c) + A(u * math.cos(w) + z * math.sin(w), 0, -u * math.sin(w) + z * math.cos(w)))
    m = H(11, h=.0110)
    R = [(-.120 * math.cos(t), -.135 + .120 * math.sin(t)) for t in np.linspace(0, math.pi, 7)]
    m.tube([at(-.120, -.185)] + [at(*q) for q in R] + [at(.120, -.185)], [.056] * 9, n=20, bone="foreL")
    m.cap(along(-1, .55), along(-1, .98), .048, .046, bone="foreR")
    b = H(11, "b", P2, P2D, .0080, "shiny")
    for k in (-1, 1):
        b.box(at(.120 * k, -.218), (.060, .060, .036), .014, (0, -40, 0), bone="foreL", k=.002)
    glove(b, .008).ell((.325, -.02, .43), (.085, .10, .085), op="s", k=.004)
    x = H(11, "x", IRON, IROND, .0085)
    x.cap(along(1, .25), at(0, -.014), .056, .050, bone="foreL").ell(at(0, -.014), (.064, .064, .064), bone="foreL")
    for k in (-1, 1):      # a clamp on both halves
        x.torus(at(.120 * k, -.165), .055, .0115, (0, -40, 0), bone="foreL", k=.004)
    x.tube([(.190, .050, .640), (.262, .085, .560), at(.02, .02)], [.0115] * 3, n=9, bone="foreL", k=.003)


def seamine(H, n, who, glove, along):
    """something round out of the harbour, on the left, the right, or both"""
    a, b, x = H(n, h=.0105), H(n, "b", P2, P2D, .0080, "shiny"), H(n, "x", IRON, IROND, .0085)
    for s, q in SIDES:
        bone, tilt = "fore" + q, (0, -40 * s, 0)
        if s not in who:      # an ordinary mitten for the other one
            x.cap(along(s, .60), along(s, .98), .046, .044, bone=bone)
            b.torus(along(s, .58), .046, .0090, tilt, bone=bone)
            continue
        c, w = along(s, 1.95), math.radians(-40 * s)
        at = lambda d, r: tuple(A(*c) + r * A(d[0] * math.cos(w) + d[2] * math.sin(w), d[1], -d[0] * math.sin(w) + d[2] * math.cos(w)))
        a.ell(c, .138, bone=bone)
        x.cap(along(s, .35), along(s, .95), .054, .062, bone=bone).torus(at((0, 0, 1), .118), .070, .0170, tilt, bone=bone, k=.004)
        x.torus(c, .137, .0085, tilt, bone=bone)      # where the two halves were bolted together
        for i in range(8):
            t = i * TAU / 8 + .2
            b.ell(at((math.cos(t), math.sin(t), 0), .145), .0100, bone=bone, k=.002)
        for el, k, o in ((-90, 1, 0), (-38, 5, .3), (36, 4, .8)):      # short, blunt, and not to be touched
            for i in range(k):
                t, e = o + i * TAU / k, math.radians(el)
                d = (math.cos(t) * math.cos(e), math.sin(t) * math.cos(e), math.sin(e))
                x.cap(at(d, .120), at(d, .147), .034, .030, bone=bone, k=.003)
                b.cap(at(d, .140), at(d, .176), .0200, .0165, bone=bone, k=.002)
    if len(who) < 2:
        s = -who[0]
        m = "hand" + dict(SIDES)[s]
        x.ell((.317 * s, -.015, .455), (.040, .046, .050), (0, -35 * s, 0), bone=m, k=.012)
        for i in range(4):
            y = -.042 + i * .019
            x.cap((.330 * s, y, .43), (.345 * s, y - .004, .392 + abs(i - 1.4) * .006), .0205, .0185, bone=m, k=.006)
        x.cap((.305 * s, -.045, .462), (.300 * s, -.068, .428), .021, .019, bone=m, k=.01)


def tyre_shoulder(N):
    """a wheel nobody had come back for"""
    a, b, x = N(), N("b", P2, P2D, .0080, "shiny"), N("x", "#34303f", "#1e1b28", .0100)
    x.torus((.205, 0, .712), .092, .0400, (0, 62, 0), bone="armL", k=.004)
    for i in range(12):
        t = i * TAU / 12
        w = math.radians(62)
        q = A(.128 * math.cos(t), .128 * math.sin(t), 0)
        x.ell((.205 + q[0] * math.cos(w), q[1], .712 - q[0] * math.sin(w)), (.017, .017, .017), bone="armL", k=.006)
    a.ell((.212, 0, .716), (.070, .070, .030), (0, 62, 0), bone="armL").box((-.150, 0, .708), (.058, .074, .014), .010, (0, -24, 0), bone="armR")
    b.ell((.236, 0, .729), (.026, .026, .018), (0, 62, 0), bone="armL", k=.003)
    for i in range(5):
        t = i * TAU / 5
        w = math.radians(62)
        q = A(.046 * math.cos(t), .046 * math.sin(t), .022)
        b.ell((.212 + q[0] * math.cos(w) + q[2] * math.sin(w), q[1], .716 - q[0] * math.sin(w) + q[2] * math.cos(w)), (.0100,) * 3, bone="armL", k=.002)
    for y in (-.045, .045):
        b.ell((-.160, y, .722), (.0105,) * 3, bone="armR", k=.002)


def draw_line(g, w=1., o=.0):
    """a seam down the front"""
    g.tube([(0, -.096, .745), (0, -.114 - o, .690), (0, -.124 - o, .630), (0, -.112 - o, .540), (0, -.114 - o, .470), (0, -.118 - o, .400)], [.0060 * w] * 6, n=14, bone="chest", k=.002)


def base_clothes():
    """what the apprentice came in"""
    G = []
    robe = Group("#2f8f8a", "#1b5a66", h=.0125, grad=(.26, .72), kind="toon.top0")
    robe.lathe((0, 0, 0), [(.205, .255), (.19, .30), (.155, .40), (.112, .50)], folds=9, amp=.09, sq=(1, .88), bone="hips")
    robe.lathe((0, 0, 0), [(.112, .47), (.112, .55), (.122, .63), (.098, .70), (.05, .755)], sq=(1, .84), bone="chest", k=.05)
    trim = Group("#f2c14e", h=.0085, kind="toon.top0b").lathe((0, 0, 0), [(.211, .252), (.207, .278)], folds=9, amp=.09, sq=(1, .88), wall=.016, bone="hips")
    for s, n in SIDES:
        robe.cap((.085 * s, 0, .69), (.215 * s, .005, .58), .052, .046, bone="arm" + n, k=.04)
        robe.tube([(.215 * s, .005, .58), (.262 * s, -.003, .525), (.298 * s, -.01, .482)], [.046, .056, .070], n=4, bone="fore" + n, k=.03)
        robe.ell((.318 * s, -.012, .455), (.05, .055, .035), (0, -38 * s, 0), bone="fore" + n, op="s", k=.01).ell((.10 * s, -.05, .27), (.03, .03, .03), bone="leg" + n, k=.06)
        trim.torus((.301 * s, -.011, .478), .061, .0095, (0, -38 * s, 0), bone="fore" + n)
    b = Group("#6b3f23", h=.0095, bone="hips", kind="toon.top0x").torus((0, 0, .492), .108, .019, sq=(1, .86, 1))
    b.box((.150, -.045, .425), (.040, .034, .046), .016, (0, 8, 40)).box((.153, -.055, .447), (.043, .037, .022), .012, (0, 8, 40), col="#8a5530")
    b.tube([(-.10, -.055, .70), (0, -.108, .60), (.115, -.06, .49)], [.012, .012, .012], n=8, bone="chest", k=.005).tube([(-.09, .06, .70), (0, .108, .60), (.115, .06, .49)], [.012, .012, .012], n=8, bone="chest", k=.005)
    g = Group("#ffd766", kind="shiny.top0x", h=.006, bone="hips").torus((0, -.108, .492), .020, .0065, (90, 0, 0)).ell((.176, -.092, .437), (.009, .009, .009))
    v = Group("#ff6ad5", "#8a3cff", kind="glow.top0x", h=.006, bone="hips").ell((-.118, -.075, .432), (.021, .021, .024)).cap((-.118, -.075, .45), (-.118, -.075, .468), .008)
    G += [robe, trim, b, g, v]
    l, bo, c = Group("#4b3a5e", h=.012, kind="toon.pants0"), Group("#7a4a2a", "#5a3220", h=.0115, kind="toon.shoes0"), Group("#c98d52", h=.009, kind="toon.shoes0b")
    for s, n in SIDES:
        l.cap((.062 * s, 0, .40), (.07 * s, 0, .21), .056, .046, bone="leg" + n).cap((.07 * s, 0, .21), (.072 * s, 0, .10), .046, .04, bone="shin" + n)
        bo.cap((.071 * s, 0, .165), (.073 * s, .004, .06), .052, .050, bone="shin" + n).ell((.075 * s, -.012, .046), (.050, .066, .046), bone="foot" + n, k=.03).ell((.079 * s, -.075, .040), (.050, .056, .040), bone="foot" + n, k=.03)
        c.torus((.071 * s, 0, .172), .046, .017, bone="shin" + n).box((.077 * s, -.040, .009), (.052, .092, .010), .009, (0, 0, 3 * s), bone="foot" + n, col="#3a2418")
    l.ell((0, 0, .425), (.112, .092, .052), bone="hips", k=.03)
    return G + [l, bo, c]


# ------------------------------------------------------------------ capes, things on the back, round the neck, tails, wings
def backs():
    G = []
    N = lambda w, n, l="", c=P1, d=P1D, h=.0115, kind="toon", **kw: G.append(Group(c, d, h=h, kind=f"{kind}.{w}{n}{l}", **kw)) or G[-1]

    def cape(g, w=.125, z1=.25, n=9, torn=0., top=.757):
        """one piece of cloth from the shoulders down, a bit longer in the middle"""
        q = (w / .125) ** .5
        low = 1.0 + (.25 - z1) * .55
        hem = lambda t: .030 * t * t
        if torn:
            def hem(t):      # a few long tears, clean between them
                o = .030 * t * t + .02 * np.sin(t * 5 + 1)
                for c, d, b in ((-.72, .13, .10), (-.30, .24, .085), (.12, .11, .075), (.46, .30, .10), (.83, .15, .09)):
                    o = np.maximum(o, d * np.clip(1 - np.abs(t - c) / b, 0, 1) ** .7)
                return o
        return sheet(g, [(top, .098 + (.757 - top) * .5, .080 + (.757 - top) * .4), (.700, .134, .108), (.620, .158 * q, .134), (.480, .176 * q, .160), ((.48 + z1) / 2, .200 * q, .188), (z1, .226 * q * low, .216 * low)], 55 + (w - .125) * 260, hem=hem, folds=3.0 if n < 10 else 4.0)
    cape(N("cape", 0, "", "#6a3a86", "#42235e", .0095, grad=(.26, .74)))
    a = cape(N("cape", 2, h=.0095, grad=(.08, .76)), .155, .085, 11)   # long, hood down
    a.lathe((0, .004, 0), [(.176, .545), (.168, .60), (.140, .685), (.082, .752)], folds=7, amp=.05, sq=(1, .88), wall=.020, bone="chest", k=.01)
    a.tube([(0, -.19, .752), (0, -.19, .690), (0, -.19, .600), (0, -.19, .500)], [.050, .115, .185, .205], n=8, bone="chest", op="s", k=.02)      # open in front, from the collar outwards
    a.ell((0, .125, .735), (.115, .068, .080), bone="chest", k=.03).ell((0, .098, .790), (.080, .060, .050), bone="chest", op="s", k=.02).torus((0, .015, .758), .092, .026, (16, 0, 0), bone="chest", k=.02)
    b = N("cape", 2, "b", P2, P2D, .0070)   # two feathers
    for s in (1, -1):
        for i in range(4):
            b.tube([(.004 * s, .168 + .004 * i, .560 - i * .012), (.040 * s, .170 + .004 * i, .600 - i * .022), (.074 * s, .158 + .004 * i, .618 - i * .034)], [.008, .012, .003], n=6, bone="cape1", k=.003)
    a = N("cape", 3)   # shoulders only
    a.lathe((0, .004, 0), [(.215, .520), (.196, .575), (.152, .675), (.080, .752)], folds=9, amp=.06, sq=(1, .90), wall=.020, bone="chest")
    N("cape", 3, "b", P2, P2D, .0080).lathe((0, .004, 0), [(.221, .512), (.214, .536)], folds=9, amp=.06, sq=(1, .90), wall=.014, bone="chest").torus((0, .0, .754), .074, .012, (6, 0, 0), bone="chest")
    cape(N("cape", 4, h=.0095, grad=(.1, .74)), .150, .16, 11, .22)   # torn
    a = cape(N("cape", 5, h=.0095, grad=(.12, .8)), .160, .11, 11)   # with a collar like wings
    a.lathe((0, .012, 0), [(.090, .735), (.110, .800), (.165, .905)], sq=(1.1, 1), wall=.018, bone="chest", k=.02).box((0, -.17, .83), (.22, .150, .14), .02, (0, 0, 0), bone="chest", op="s", k=.02)
    b = N("cape", 5, "b", P2, P2D, .0095)
    b.lathe((0, .012, 0), [(.080, .745), (.100, .800), (.150, .895)], sq=(1.1, 1), wall=.014, bone="chest").box((0, -.17, .83), (.22, .150, .14), .02, bone="chest", op="s", k=.02)
    b.ell((0, -.095, .735), (.018, .012, .018), bone="chest")
    a = cape(N("cape", 6, h=.0095, grad=(.1, .74)), .155, .12, 11)   # fur round the shoulders
    b = N("cape", 6, "b", P2, P2D, .0110)
    for i in range(30):
        t = i * TAU / 30
        x, y = math.sin(t), -math.cos(t)
        if y < -.88:
            continue
        b.tube([(x * .085, y * .075, .755), (x * .150, y * .120, .735), (x * .190, y * .155, .665 + .02 * (i % 2))], [.036, .038, .005], n=5, bone="chest", k=.014)
    a = N("cape", 7, h=.0095, grad=(.15, .74))   # one shoulder
    sheet(a, [(.757, .100, .082), (.700, .146, .112), (.620, .182, .140), (.480, .206, .168), (.360, .224, .190), (.235, .246, .214)], 52, off=44, folds=2.4, hem=lambda t: .035 * (t - .3) ** 2)
    a.tube([(.12, .03, .745), (.13, -.05, .725), (.05, -.098, .690), (-.06, -.080, .725)], [.030, .026, .018, .014], n=9, bone="chest", k=.02)
    N("cape", 7, "b", P2, P2D, .0070, "shiny").ell((.055, -.110, .694), (.022, .012, .022), bone="chest")
    a = N("cape", 8, h=.0105)   # two long tails of a scarf
    a.torus((0, .0, .752), .082, .034, (6, 0, 0), sq=(1.05, 1, .95), bone="chest")
    for s in (1, -1):
        a.tube([(.03 * s, .085, .745), (.055 * s, .150, .690), (.075 * s, .205, .560)], [.030, .036, .038], n=7, flat=(1, 2.0, 1), bone="cape1", k=.02).tube([(.075 * s, .205, .560), (.085 * s, .260, .42), (.105 * s, .340, .27 + .03 * s)], [.038, .040, .036], n=7, flat=(1, 2.0, 1), bone="cape2", k=.02)
    a = N("cape", 9, h=.0095, grad=(.12, .78))   # pinned at both shoulders
    cape(a, .150, .10, 11)
    for s in (1, -1):
        a.tube([(.040 * s, .085, .752), (.098 * s, .040, .752), (.100 * s, -.030, .738), (.078 * s, -.082, .716)], [.026, .028, .024, .014], n=9, bone="chest", flat=(1, 1.25, 1), k=.02)
    b = N("cape", 9, "b", P2, P2D, .0060)
    for s in (1, -1):
        b.ell((.076 * s, -.094, .712), (.022, .012, .022), (0, 0, 24 * s), bone="chest")
    a = N("cape", 10, h=.0095, grad=(.10, .80))   # shoulders like a wardrobe
    cape(a, .165, .10, 11, top=.728)
    a.lathe((0, .004, 0), [(.246, .672), (.250, .706), (.222, .752), (.150, .786), (.078, .800)], sq=(1, .74), wall=.026, bone="chest", k=.02)
    a.ell((0, 0, .815), (.074, .080, .080), bone="chest", op="s", k=.012)
    N("cape", 10, "b", P2, P2D, .0085).torus((0, .0, .817), .080, .014, sq=(1, .98, 1), bone="chest")
    a = N("cape", 11, h=.0095, grad=(.10, .80))   # a coat, worn on the shoulders with nobody in the sleeves
    sheet(a, [(.768, .104, .088), (.720, .172, .112), (.640, .196, .140), (.480, .208, .166), (.300, .228, .198), (.125, .250, .226)], 78, folds=3.4, amp=.010, hem=lambda t: .012 * t * t)
    a.lathe((0, .012, 0), [(.092, .742), (.112, .800), (.128, .822)], sq=(1.06, 1), wall=.018, bone="chest", k=.02).ell((0, -.13, .80), (.085, .110, .09), bone="chest", op="s", k=.02)
    for s in (1, -1):
        a.tube([(.150 * s, .030, .722), (.205 * s, .050, .640), (.226 * s, .072, .500), (.232 * s, .086, .375)], [.044, .044, .040, .040], n=9, bone="cape1", k=.03)
        a.ell((.232 * s, .087, .345), (.032, .032, .030), bone="cape1", op="s", k=.006)
    b = N("cape", 11, "b", P2, P2D, .0070)
    for s in (1, -1):
        b.ell((.148 * s, .014, .772), (.056, .050, .017), (0, 28 * s, 0), bone="chest").torus((.2315 * s, .0855, .392), .042, .0085, (6, 0, 0), bone="cape1")
        for i in range(9):
            t = (i - 4) * .30
            b.cap((.148 * s + math.cos(t) * .050 * s, .014 + math.sin(t) * .050, .758), (.148 * s + math.cos(t) * .060 * s, .014 + math.sin(t) * .058, .712), .0088, .0070, bone="chest", k=.002)
    # on the back
    a, b = N("back", 8, "", "#d8b88a", "#a07a50", .0110, bone="cape1"), N("back", 8, "b", "#2a2430", "#1a1620", .0085, bone="cape1")   # a war fan taller than you
    F_ = rot((0, 24, 0))

    def fan(p, e=0.):      # its outline, flat
        q = (p - A(0, .180, .56)) @ F_
        x, z = np.abs(q[..., 0]), q[..., 2]
        o = np.sqrt((x - .085) ** 2 + (z - .315) ** 2) - .115
        o = smin(o, np.sqrt((x - .045) ** 2 + ((z - .185) * .9) ** 2) - .100, .06)
        o = smax(o, -(np.sqrt(x ** 2 + (z - .47) ** 2) - .062), .03)
        return o - e, q
    lo, hi = A(-.15, .13, .45), A(.45, .24, 1.12)
    a.add(lambda p: (lambda o: smax(o[0], np.abs(o[1][..., 1]) - .012, .01))(fan(p)), lo, hi)
    b.add(lambda p: (lambda o: smax(np.abs(o[0] + .002) - .013, np.abs(o[1][..., 1]) - .017, .006))(fan(p)), lo, hi)

    def eyes(p):      # three commas on each side of it
        o, q = fan(p)
        d = 1e3
        for c in ((-.075, .33), (.075, .33), (0, .20)):
            x, z = q[..., 0] - c[0], q[..., 2] - c[1]
            t = np.clip(np.arctan2(z, x) / 2.4, 0, 1)
            d = np.minimum(d, np.sqrt(x * x + z * z) - .025)
            d = np.minimum(d, np.sqrt((x - .026 * np.cos(t * 2.4)) ** 2 + (z - .034 * np.sin(t * 2.4) - .004) ** 2) - .014 * (1 - t) - .002)
        return smax(d, np.abs(q[..., 1]) - .0165, .002)
    b.add(eyes, lo, hi, k=.002)
    f = lambda x, z, y=.180: tuple(float(q) for q in (F_ @ A(x, 0, z - .56)) + A(0, y, .56))
    b.cap(f(0, .66), f(0, .06), .017, k=.004).ell(f(0, .04), (.026, .026, .026)).torus(f(0, .10), .020, .006, k=.003)
    # on the back
    a = N("back", 1, "", "#c8d0e0", "#6a7490", .0110, "shiny", bone="cape1")   # a slab of iron
    R = lambda u, v, w=0.: (.62 * u * .70 + .72 * v * .70, .150 + w, .58 + .72 * u * .70 - .62 * v * .70)
    a.tube([R(-.78, 0), R(.20, 0), R(.55, 0)], [.085, .085, .080], n=2, flat=(1, 3.6, 1)).cap(R(-.78, 0), R(-.95, .02), .080, .01, flat=(1, 3.6, 1), k=.01)
    b = N("back", 1, "b", P2, P2D, .0085, bone="cape1").cap(R(.55, -.15), R(.55, .15), .022).cap(R(.55, 0), R(.95, 0), .018)
    b.ell(R(.97, 0), .028)
    a, b, c = N("back", 2, h=.0080, bone="cape1"), N("back", 2, "b", P2, P2D, .0070, bone="cape1"), N("back", 2, "x", "#ffd766", "#c8962e", .0060, "shiny", bone="cape1")   # crossed blades
    for s in (1, -1):
        Q = lambda u: (.30 * u * s, .135 + .022 * (s > 0) + .03 * u * u, .60 + .34 * u)
        a.tube([Q(-1.05), Q(0), Q(.62)], [.012, .018, .019], n=8, flat=(1, 1.3, 1))
        b.tube([Q(.68), Q(.9), Q(1.12)], [.014, .014, .015], n=5)
        c.torus(Q(.65), .030, .007, (0, 41 * s, 0))
    a, b = N("back", 3, h=.0105, bone="cape1"), N("back", 3, "b", P2, P2D, .0085, bone="cape1")   # a scroll as big as you
    a.cap((-.20, .185, .60), (.20, .185, .60), .078)
    for x in (-.215, .215):
        b.cap((x, .185, .60), (x + math.copysign(.040, x), .185, .60), .040, .034).torus((x * .92, .185, .60), .078, .010, (0, 90, 0))
    b.tube([(-.10, .110, .61), (-.110, .05, .72), (-.03, -.110, .66), (.09, -.105, .56), (.12, .05, .50), (.08, .115, .54)], [.011] * 6, n=16, flat=(1, 1, 1))
    a, b = N("back", 4, "", P1, P1D, .0110, bone="cape1"), N("back", 4, "b", P2, P2D, .0085, "shiny", bone="cape1")   # shield
    a.ell((0, .160, .56), (.185, .040, .205)).ell((0, .130, .56), (.170, .040, .190), op="s", k=.01)
    b.torus((0, .158, .56), .186, .014, (90, 0, 0), sq=(1, 1.10, 1)).ell((0, .200, .56), (.045, .022, .050))
    for i in range(4):
        t = i * TAU / 4
        b.cap((math.cos(t) * .05, .200, .56 + math.sin(t) * .05), (math.cos(t) * .165, .172, .56 + math.sin(t) * .178), .010)
    a, b, c = N("back", 5, "", "#8a5530", "#5a3220", .0095, bone="cape1"), N("back", 5, "b", P2, P2D, .0070, bone="cape1"), N("back", 5, "x", "#e8d8b8", h=.0065, bone="cape1")   # arrows
    a.cap((-.085, .150, .43), (.070, .165, .70), .048, .056).ell((.090, .167, .735), (.050, .05, .05), op="s", k=.01).tube([(.06, .115, .70), (.09, .02, .735), (.03, -.108, .66), (-.09, -.085, .53), (-.10, .08, .46)], [.010] * 5, n=14, k=.004)
    for i in range(5):
        o = (i - 2) * .017
        c.cap((.070 + o, .165 + .012 * (i % 2), .70), (.122 + o, .170 + .012 * (i % 2), .800 + .012 * (i % 3)), .0055)
        b.tube([(.108 + o, .169 + .012 * (i % 2), .775 + .012 * (i % 3)), (.140 + o, .172 + .012 * (i % 2), .838 + .012 * (i % 3))], [.013, .007], n=1, flat=(1, 2.2, 1))
    a, b = N("back", 6, "", "#d8b07a", "#9a6a3a", .0125, bone="cape1"), N("back", 6, "b", P2, P2D, .0085, bone="cape1")   # gourd
    a.ell((.02, .215, .50), (.120, .110, .120)).ell((-.03, .205, .69), (.078, .074, .078), k=.05).cap((-.048, .20, .75), (-.060, .195, .800), .026, .022, k=.02)
    b.torus((-.006, .210, .605), .072, .014, (0, -14, 0)).ell((-.063, .194, .815), (.026, .026, .018)).tube([(-.06, .13, .62), (-.10, .0, .725), (0, -.112, .62), (.11, -.03, .50), (.09, .12, .52)], [.012] * 5, n=14)
    a, b = N("back", 7, h=.0110, bone="cape1"), N("back", 7, "b", P2, P2D, .0085, bone="cape1")   # satchel for the road
    a.box((0, .165, .57), (.105, .058, .125), .040).ell((0, .165, .685), (.108, .066, .038), k=.02).box((0, .232, .52), (.066, .022, .050), .018, k=.006)
    b.cap((-.135, .165, .740), (.135, .165, .740), .036)
    for s in (1, -1):
        b.tube([(.066 * s, .10, .70), (.080 * s, .0, .755), (.088 * s, -.092, .670), (.105 * s, -.03, .52), (.08 * s, .11, .47)], [.011] * 5, n=12, bone="chest")
        b.torus((.078 * s, .165, .740), .038, .007, (0, 90, 0))
    a, b, c = N("back", 9, "", "#f4f4fa", "#a8aecb", .0110, bone="cape1"), N("back", 9, "b", "#e8503a", "#a82c2c", .0075, bone="cape1"), N("back", 9, "x", "#a8aec4", "#6c7390", .0085, bone="cape1")   # what one breathes out of
    a.box((0, .190, .570), (.118, .070, .152), .034).box((0, .185, .742), (.098, .054, .030), .018)
    for s in (1, -1):
        c.cap((.066 * s, .262, .500), (.066 * s, .262, .640), .026).tube([(.095 * s, .17, .700), (.118 * s, .06, .765), (.108 * s, -.070, .715), (.062 * s, -.140, .640)], [.0115] * 4, n=12, bone="chest")
    b.box((0, .262, .675), (.050, .006, .016), .004).torus((0, .190, .470), .1, .008, sq=(1.18, .72, 1))
    c.cap((.080, .20, .760), (.080, .20, .860), .0055).ell((.080, .20, .868), (.013, .013, .013))
    # 10 a book too heavy to carry and too bad to put down: chained up, on a harness with a flask
    # a boiler with its own chimney
    a, b, c = N("back", 11, h=.0110, bone="cape1"), N("back", 11, "b", P2, P2D, .0080, "shiny", bone="cape1"), N("back", 11, "x", "#4c4a5c", "#2c2a3a", .0085, bone="cape1")
    a.lathe((0, .215, 0), [(.040, .440), (.092, .465), (.104, .520), (.104, .660), (.088, .715), (.040, .738)], sq=(1.08, .86))
    for z in (.505, .675):
        b.torus((0, .215, z), .104, .0095, sq=(1.08, .86, 1.3))
    b.torus((0, .306, .590), .040, .0095, (90, 0, 0)).ell((0, .215, .742), (.036, .030, .020))
    c.tube([(-.060, .215, .715), (-.074, .222, .820), (-.078, .226, .960)], [.030, .028, .027], n=7).torus((-.078, .226, .960), .030, .0095, k=.003)
    c.tube([(.070, .190, .700), (.120, .150, .745), (.120, .060, .740)], [.014] * 3, n=8).tube([(.095, .215, .500), (.150, .190, .440), (.120, .110, .450)], [.014] * 3, n=8)
    N("back", 11, "x", "#fff6dc", "#e8d2a0", .0070, bone="cape1").ell((0, .300, .590), (.038, .012, .038))
    a, b, c, e = N("back", 10, "", "#7a4a2e", "#452618", .0100, bone="cape1"), N("back", 10, "b", "#d8b45a", "#96702a", .0070, "shiny", bone="cape1"), N("back", 10, "x", "#f2e6c8", "#bfa884", .0085, bone="cape1"), N("back", 10, "x", "#8a92ac", "#4c5268", .0055, "shiny", bone="cape1")
    U = lambda x, y, z: tuple(float(q) for q in A(math.cos(.30) * x - math.sin(.30) * z, .182 + y, .580 + math.sin(.30) * x + math.cos(.30) * z))
    R_ = (0, -math.degrees(.30), 0)
    for y in (-.040, .040):
        a.box(U(0, y, 0), (.108, .0085, .146), .008, R_, k=.002)
    a.cap(U(-.106, 0, -.136), U(-.106, 0, .136), .046, k=.004)
    c.box(U(.006, 0, 0), (.096, .034, .134), .006, R_)
    b.torus(U(.008, .050, 0), .046, .0055, (90, 0, 0), k=.002).torus(U(.008, .050, 0), .026, .0040, (90, 0, 0), k=.002).ell(U(.008, .050, 0), (.011, .008, .011), k=.001)
    for x in (-.072, .090):
        for z in (-.128, .128):
            b.box(U(x, .046, z), (.022, .008, .022), .006, R_, k=.002)
    for z in (-.062, .062):
        b.box(U(.104, 0, z), (.012, .050, .013), .005, R_, k=.002)
        a.torus(U(-.106, 0, z), .046, .008, R_, k=.003)
    for i in range(13):      # the chain, twice across it
        u = (i - 6) / 6
        for s in (1, -1):
            e.torus(U(u * .100, .060 - .006 * u * u, s * u * .118), .0135, .0038, (90 if i % 2 else 20, 50 * s, 0), sq=(1.25, 1, 1), k=.001)
    for s in (1, -1):
        a.tube([(.070 * s, .125, .700), (.086 * s, .0, .768), (.094 * s, -.106, .690), (.116 * s, -.050, .545), (.085 * s, .115, .470)], [.0115] * 5, n=14, bone="chest", flat=(1, 1, 1))
        b.box((.0985 * s, -.118, .660), (.013, .005, .012), .003, (0, 0, 26 * s), bone="chest")
    a.tube([(.098, -.120, .640), (0, -.142, .630), (-.098, -.120, .640)], [.0095] * 3, n=10, bone="chest")
    a.box((-.138, -.050, .545), (.022, .034, .040), .010, (0, 0, -12), bone="chest")      # and the flask, on the left
    b.cap((-.140, -.050, .580), (-.140, -.050, .612), .013, .011, bone="chest")
    # round the neck
    a = N("neck", 0, "", "#f0b23a", "#cf7a22", .0105, bone="chest")
    a.torus((0, -.004, .748), .080, .036, (6, 0, 0), sq=(1.05, 1, .95)).torus((0, .0, .722), .088, .028, (-5, 0, 8), k=.015).tube([(.05, -.085, .735), (.075, -.128, .675), (.072, -.128, .59)], [.028, .032, .036], n=6, flat=(1, 1.9, 1), k=.02)
    a = N("neck", 2, h=.0110, bone="chest")   # wound high
    a.torus((0, -.004, .790), .096, .040, (4, 0, 6), sq=(1.06, 1, .95)).torus((0, .0, .750), .100, .040, (-4, 0, -6), sq=(1.05, 1, .95), k=.012).torus((0, .0, .716), .100, .030, (6, 0, 8), k=.012).tube([(-.03, .105, .755), (-.045, .165, .69), (-.050, .185, .560)], [.034, .038, .040], n=7, flat=(1, 1.9, 1), k=.02)
    N("neck", 3, h=.0065, bone="chest").torus((0, .008, .768), .049, .010)
    a = N("neck", 4, h=.0080, bone="chest")   # bow
    for s in (1, -1):
        a.ell((.044 * s, -.108, .728), (.042, .017, .028), (0, 18 * s, 0)).tube([(.008 * s, -.112, .722), (.028 * s, -.132, .670), (.034 * s, -.134, .620)], [.012, .017, .013], n=6, flat=(1, 1.9, 1), k=.006)
    a.ell((0, -.116, .727), (.016, .015, .018), k=.003)
    a = N("neck", 5, h=.0085, bone="chest")   # beads
    for i in range(15):
        t = i * TAU / 15
        x, y = math.sin(t), -math.cos(t)
        a.ell((x * .098, y * .098 - .008, .735 - .040 * max(0, -y) - .010 * abs(x)), (.021,) * 3, k=.001)
    a, b = N("neck", 6, "", "#ffd766", "#c8962e", .0050, "shiny", bone="chest"), N("neck", 6, "b", P2, P2D, .0055, "shiny", bone="chest")
    a.tube([(-.060, .03, .752), (-.058, -.062, .725), (0, -.122, .650), (.058, -.062, .725), (.060, .03, .752)], [.0040] * 5, n=16).torus((0, -.130, .632), .019, .0045, (90, 0, 0))
    b.ell((0, -.132, .632), (.015, .009, .018))
    a, b = N("neck", 7, h=.0065, bone="chest"), N("neck", 7, "x", "#ffd766", "#c8962e", .0055, "shiny", bone="chest")   # a bell
    a.torus((0, .006, .762), .052, .011)
    b.ell((0, -.066, .742), (.021, .021, .021)).box((0, -.072, .730), (.024, .024, .003), .001, op="s", k=.001)
    a = N("neck", 8, "", "#fff8ec", "#d8d0c8", .0085, bone="chest")   # ruff
    a.lathe((0, .0, 0), [(.142, .728), (.150, .748), (.142, .768)], folds=17, amp=.09).cap((0, 0, .70), (0, 0, .80), .046, op="s", k=.01)
    # tails
    T = lambda n, l="h", c="#e06a2c", d="#a83c1c", h=.0110, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.tail{n}{l}")) or G[-1]
    a = T(1)
    a.tube([(0, .085, .43), (0, .160, .40), (0, .225, .355)], [.034, .052, .066], n=5, bone="tail1").tube([(0, .225, .355), (0, .300, .315), (0, .365, .330)], [.066, .076, .070], n=5, bone="tail2", k=.03).tube([(0, .365, .330), (0, .430, .360), (0, .490, .430)], [.070, .050, .005], n=5, bone="tail3", k=.03)
    for i in range(8):
        t = i * TAU / 8
        a.tube([(math.sin(t) * .045, .30, .325 + math.cos(t) * .045), (math.sin(t) * .080, .37, .335 + math.cos(t) * .078), (math.sin(t) * .062, .435, .365 + math.cos(t) * .060)], [.034, .028, .004], n=4, bone="tail2", k=.014)
    a = T(2)
    a.tube([(0, .085, .43), (0, .165, .375), (0, .230, .320)], [.024, .024, .023], n=6, bone="tail1").tube([(0, .230, .320), (0, .310, .295), (0, .380, .330)], [.023, .022, .022], n=6, bone="tail2", k=.02).tube([(0, .380, .330), (0, .435, .400), (.02, .430, .490)], [.022, .022, .012], n=7, bone="tail3", k=.02)
    a, b = T(3, "s", "#f6c9a0", "#c08a60"), T(3, "", P1, P1D, .0090)
    a.tube([(0, .080, .43), (0, .170, .345), (0, .250, .265)], [.066, .060, .052], n=6, bone="tail1").tube([(0, .250, .265), (0, .350, .190), (0, .440, .175)], [.052, .044, .034], n=6, bone="tail2", k=.03).tube([(0, .440, .175), (0, .540, .190), (0, .620, .255)], [.034, .024, .005], n=6, bone="tail3", k=.03)
    for i, (y, z, r, bn) in enumerate([(.125, .455, .040, "tail1"), (.200, .378, .038, "tail1"), (.270, .305, .034, "tail2"), (.345, .245, .030, "tail2"), (.420, .215, .026, "tail3"), (.500, .215, .020, "tail3")]):
        b.tube([(0, y - .01, z - .035), (0, y + .012, z + r)], [r * .62, .003], n=1, bone=bn, flat=(1.8, 1, 1))
    a = T(4, "s", "#f6c9a0", "#c08a60", .0090)
    a.tube([(0, .085, .43), (0, .175, .350), (0, .260, .290)], [.018, .016, .015], n=6, bone="tail1").tube([(0, .260, .290), (.02, .350, .285), (.0, .420, .345)], [.015, .014, .013], n=6, bone="tail2", k=.01).tube([(.0, .420, .345), (-.02, .450, .430), (.0, .480, .500)], [.013, .012, .012], n=6, bone="tail3", k=.01)
    a.cap((0, .478, .495), (0, .505, .585), .034, .003, bone="tail3", k=.006, flat=(1, 1.8, 1))
    a, b = T(5), T(5, "x", "#fff4e4", "#e8d8c8")
    a.tube([(0, .085, .43), (0, .170, .385), (0, .250, .335)], [.032, .062, .086], n=5, bone="tail1").tube([(0, .250, .335), (0, .345, .315), (0, .430, .365)], [.086, .104, .100], n=6, bone="tail2", k=.03).tube([(0, .430, .365), (0, .480, .420), (0, .515, .490)], [.100, .080, .055], n=5, bone="tail3", k=.03)
    b.tube([(0, .490, .440), (0, .522, .515), (0, .520, .600)], [.074, .056, .004], n=5, bone="tail3")
    a = T(6)
    a.tube([(0, .085, .43), (0, .190, .345), (0, .285, .330)], [.028, .027, .026], n=6, bone="tail1").tube([(0, .285, .330), (.03, .380, .370), (.05, .400, .480)], [.026, .025, .024], n=7, bone="tail2", k=.02).tube([(.05, .400, .480), (.04, .360, .570), (-.02, .390, .640)], [.024, .023, .014], n=7, bone="tail3", k=.02)
    a = T(9, h=.0100)      # long and smooth, no end to it
    a.tube([(0, .080, .43), (0, .175, .335), (0, .260, .235)], [.050, .045, .038], n=6, bone="tail1").tube([(0, .260, .235), (0, .350, .150), (0, .450, .135)], [.038, .031, .025], n=6, bone="tail2", k=.03).tube([(0, .450, .135), (.02, .560, .165), (.0, .650, .270), (-.03, .665, .380)], [.025, .020, .015, .004], n=9, bone="tail3", k=.03)
    a, b = T(7, "s", "#f6c9a0", "#c08a60"), T(7, "", P1, P1D, .0080)
    a.tube([(0, .080, .43), (0, .170, .345), (0, .250, .285)], [.060, .052, .040], n=6, bone="tail1").tube([(0, .250, .285), (0, .340, .250), (0, .420, .265)], [.040, .028, .020], n=6, bone="tail2", k=.03)
    for s in (1, -1):
        for i in range(4):
            b.tube([(.004 * s, .400, .262), (.060 * s, .455 + i * .014, .285 + i * .018), ((.130 - i * .024) * s, .500 + i * .032, .315 + i * .036)], [.016, .022, .004], n=6, bone="tail3", k=.010, flat=(1, 1, 1.7))
    a, b = T(8), T(8, "x", "#fff4e4", "#e8d8c8")   # nine
    for i in range(9):
        t = (i - 4) / 4
        x, z = t * .34, .62 - abs(t) * .20 + .03 * (i % 2)
        a.tube([(x * .05, .085, .43), (x * .35, .20, .40), (x * .75, .34, .48)], [.022, .040, .056], n=6, bone="tail1", k=.01).tube([(x * .75, .34, .48), (x * 1.05, .41, .56), (x * 1.2, .43, z + .02)], [.056, .058, .044], n=6, bone="tail2", k=.01)
        b.tube([(x * 1.18, .43, z), (x * 1.32, .42, z + .10)], [.042, .003], n=1, bone="tail2")
    # wings
    W = lambda n, l="", c=P1, d=P1D, h=.0100, kind="toon": G.append(Group(c, d, h=h, kind=f"{kind}.wings{n}{l}")) or G[-1]
    a, b = W(1, "", "#d8f4ff", "#9ac8ff", .0085, "jelly"), W(1, "b", P2, P2D, .0070)
    for s, n in SIDES:
        a.tube([(.03 * s, .10, .65), (.17 * s, .19, .80), (.31 * s, .25, .95)], [.03, .085, .040], n=8, flat=(1, 6.0, 1), bone="wing" + n).tube([(.03 * s, .10, .62), (.15 * s, .18, .53), (.24 * s, .24, .42)], [.025, .062, .030], n=8, flat=(1, 6.0, 1), bone="wing" + n, k=.004)
        b.tube([(.03 * s, .10, .655), (.15 * s, .175, .860), (.31 * s, .245, .985)], [.009, .007, .003], n=8, bone="wing" + n).tube([(.03 * s, .10, .615), (.16 * s, .175, .500), (.25 * s, .238, .400)], [.008, .006, .003], n=8, bone="wing" + n)

    def webbed(n, k):
        a, b = W(n, "", P1, P1D, .0085), W(n, "s", "#f6c9a0", "#c08a60", .0085)
        for s, bn in SIDES:
            root, knee, tips = np.array([.03 * s, .10, .66]), np.array([.17 * k * s, .19 * k, .66 + .23 * k]), [np.array([(.17 + x) * k * s, (.19 + y) * k, .66 + z * k]) for x, y, z in ((.27, .11, .16), (.29, .12, -.04), (.20, .10, -.20), (.07, .06, -.26))]
            b.tube([tuple(root), tuple((root + knee) / 2 + A(0, 0, .03)), tuple(knee)], [.018 * k, .015 * k, .015 * k], n=6, bone="wing" + bn).tube([tuple(knee), tuple(knee + A(.004 * s, 0, .05 * k))], [.012 * k, .002], n=1, bone="wing" + bn, k=.005)
            for t in tips:
                b.tube([tuple(knee), tuple((knee + t) / 2 + A(.012 * s, .02, .015)), tuple(t)], [.011 * k, .009 * k, .003], n=6, bone="wing" + bn, k=.004)
            pts = [knee + A(.0, 0, 0)] + tips + [root + A(0, .01, -.10)]
            for i in range(1, len(pts) - 1):
                for u in np.linspace(0, 1, 9):
                    p = pts[i] * (1 - u) + pts[i + 1] * u
                    sag = .16 * math.sin(u * math.pi)
                    p = p * (1 - sag) + knee * sag
                    a.tube([tuple(knee), tuple((knee + p) / 2 + A(0, .012, 0)), tuple(p)], [.006, .012, .010], n=4, bone="wing" + bn, k=.012)
    webbed(2, .85)
    webbed(3, 1.35)
    a, b = W(4, "", "#ffffff", "#d0d4e8", .0095), W(4, "b", P2, P2D, .0095)
    for s, n in SIDES:
        for r, (cnt, ln, g) in enumerate(((9, .34, a), (8, .23, a), (6, .13, b))):
            for i in range(cnt):
                u = i / (cnt - 1)
                p = np.array([(.04 + .22 * u) * s, .11 + .09 * u - r * .008, .68 + .19 * math.sin(u * 2.0)])
                t = math.radians(-84 + 100 * u)
                d = np.array([math.cos(t) * s, .20, math.sin(t)])
                g.tube([tuple(p), tuple(p + d * ln * .5), tuple(p + d * ln * (.85 + .3 * u))], [.020, .030, .006], n=5, flat=(1, 2.2, 1), bone="wing" + n, k=.006)
    return G


def hats():
    from characters import hero_hats
    G = hero_hats()
    N = lambda n, l="", c=P1, d=P1D, h=.0110, kind="toon", bone="head": G.append(Group(c, d, h=h, kind=f"{kind}.hat{n}{l}", bone=bone)) or G[-1]
    hollow = lambda g, z=1.0, r=(.185, .175, .11): g.ell((0, .02, z), r, op="s", k=.02)
    dome = lambda g, w=.0, z=1.0: g.ell((0, .006, .938), (.197 + w, .186 + w, .194 + w)).box((0, 0, z - .3), (.4, .4, .3), .01, op="s", k=.01)   # room for a head and what grows on it
    # 7 cloth band with a metal plate
    a, b = N(7, h=.0085), N(7, "x", "#c8d0dc", "#8a94a8", .0065, "shiny")
    a.lathe((0, .02, 0), [(.180, 1.000), (.186, 1.022), (.176, 1.048)], sq=(1, .95), wall=.020)
    for q in (.03, -.03):
        a.tube([(q * .4, .185, 1.02), (q * 1.8, .240, .99), (q * 3.0, .285, .90 + q)], [.020, .024, .014], n=6, flat=(1, 1.8, 1), k=.01)
    b.lathe((0, .02, 0), [(.187, .998), (.193, 1.022), (.184, 1.048)], sq=(1, .95), wall=.014).box((0, .20, 1.02), (.3, .27, .2), .004, op="s", k=.004)
    for x in (-.078, .078):
        b.ell((x, -.146, 1.024), (.007, .008, .007), k=.002)
    # 23 the same, pulled down over one eye
    a, b = N(23, h=.0080), N(23, "x", "#c8d0dc", "#8a94a8", .0060, "shiny")
    wrap(a, [(.990, .034, -.50, .0)], .0145)
    for q in (.03, -.03):
        a.tube([(q * .4, .180, .990), (q * 1.8, .235, .955), (q * 3.0, .275, .86 + q)], [.020, .024, .014], n=6, flat=(1, 1.8, 1), k=.01)
    wrap(b, [(.990, .026, -.50, .0)], .0205)
    b.box((0, .20, 1.0), (.3, .27, .3), .004, op="s", k=.004).box((.330, 0, 1.0), (.30, .3, .3), .008, (0, 26, 0), op="s", k=.006).box((-.405, 0, 1.0), (.30, .3, .3), .008, (0, 26, 0), op="s", k=.006)
    for x in (-.088, .012):
        b.ell((x, -.166 + abs(x + .02) * .16, .990 - x * .50), (.007, .008, .007), k=.002)
    # 8 hood
    a = N(8)
    a.ell((0, .040, .955), (.222, .212, .226)).tube([(0, .12, 1.12), (0, .22, 1.10), (0, .29, 1.00)], [.10, .06, .012], n=6, k=.08).ell((0, -.13, .925), (.168, .20, .190), op="s", k=.03).ell((0, .010, .935), (.190, .180, .188), op="s", k=.01).lathe((0, .01, 0), [(.170, .690), (.150, .760), (.165, .82)], sq=(1, .95), wall=.022, bone="chest", k=.03)
    # 9 top hat
    a = N(9)
    a.lathe((0, .02, 0), [(.255, 1.052), (.258, 1.068), (.178, 1.080), (.160, 1.12), (.158, 1.24), (.172, 1.345), (.165, 1.36)])
    hollow(a)
    N(9, "b", P2, P2D, .0090).torus((0, .02, 1.100), .166, .016, sq=(1, 1, 1.5))
    # 10 beret
    a = N(10)
    a.ell((.035, .035, 1.100), (.215, .200, .070), (6, 10, 0)).cap((.045, .035, 1.16), (.050, .035, 1.20), .010, .007, k=.01)
    hollow(a)
    N(10, "b", P2, P2D, .0085).torus((0, .025, 1.052), .172, .014, (-4, 0, 0))
    # 11 horned helm
    a, b = N(11, h=.0100, kind="shiny"), N(11, "b", "#e8dcc0", "#a89878", .0095)
    dome(a, .004, 1.000).torus((0, .006, 1.008), .194, .014, sq=(1, .945, 1.2), k=.006).cap((0, -.176, 1.03), (0, -.188, .925), .016, .012, k=.01)
    for s in (1, -1):
        b.tube([(.185 * s, .03, 1.055), (.270 * s, .02, 1.085), (.320 * s, .0, 1.180), (.300 * s, -.02, 1.290)], [.045, .040, .028, .003], n=10)
    # 12 helmet with the visor up
    a, b = N(12, h=.0100, kind="shiny"), N(12, "b", P2, P2D, .0100)
    a.ell((0, .015, .950), (.208, .204, .208)).ell((0, .004, .935), (.184, .172, .180), op="s", k=.01).ell((0, -.16, .915), (.135, .14, .110), op="s", k=.02).lathe((0, .01, 0), [(.165, .735), (.140, .775), (.165, .82)], wall=.018, sq=(1, .95), k=.02).ell((0, -.055, 1.105), (.190, .160, .062), (-18, 0, 0), k=.006)
    for i in range(3):
        a.box((0, -.215, 1.105 + i * .022), (.10, .04, .004), .002, op="s", k=.002)
    b.tube([(0, .02, 1.150), (0, .16, 1.200), (0, .27, 1.110), (0, .31, .960)], [.026, .045, .045, .006], n=10, flat=(1.5, 1, 1))
    # 13 cap
    a = N(13)
    dome(a, .0, 1.008).ell((0, -.172, 1.016), (.132, .125, .016), (8, 0, 0), k=.01).ell((0, .006, 1.133), (.014, .014, .010), k=.004)
    b = N(13, "b", P2, P2D, .0070).ell((0, -.133, 1.072), (.050, .014, .032), (-42, 0, 0))
    # 14 three corners
    a, b = N(14), N(14, "b", P2, P2D, .0085)
    a.lathe((0, .02, 0), [(.180, 1.040), (.172, 1.10), (.150, 1.17), (.02, 1.195)])
    for i in range(3):
        t = math.radians(-90 + 120 * i)
        t2 = math.radians(-90 + 120 * (i + 1))
        p, q = np.array([math.cos(t) * .315, .02 + math.sin(t) * .30, 1.070]), np.array([math.cos(t2) * .315, .02 + math.sin(t2) * .30, 1.070])
        m = np.array([math.cos((t + t2) / 2) * .190, .02 + math.sin((t + t2) / 2) * .185, 1.155])
        a.tube([tuple(p), tuple(m), tuple(q)], [.020, .062, .020], n=12, k=.02, flat=(1, 1, 1))
        b.tube([tuple(p + A(0, 0, .022)), tuple(m + A(0, 0, .062)), tuple(q + A(0, 0, .022))], [.009, .011, .009], n=12)
    hollow(a)
    # 15 bandana
    a = dome(N(15, h=.0100), -.008, .996)
    a.ell((0, .186, 1.005), (.028, .024, .024), k=.01)
    for q in (.035, -.030):
        a.tube([(q * .3, .188, 1.005), (q * 1.4, .245, .965), (q * 2.2, .275, .885)], [.018, .026, .010], n=6, flat=(1, 1.7, 1), k=.008)
    b = N(15, "b", P2, P2D, .0075)
    for i in range(16):
        t, e = i * 2.4, .42 + .95 * ((i * .73) % 1)
        b.ell((math.cos(t) * .184 * math.cos(e), .006 + math.sin(t) * .173 * math.cos(e), .938 + .181 * math.sin(e)), (.012, .012, .012), k=.001)
    # 16 knitted
    a, b = dome(N(16), .012, 1.020), N(16, "b", P2, P2D, .0100)
    b.lathe((0, .006, 0), [(.206, .992), (.214, 1.022), (.202, 1.054)], folds=26, amp=.018, sq=(1, .95), wall=.026).ell((0, .006, 1.176), (.046, .046, .046))
    # 17 turban
    a, b = N(17), N(17, "x", "#ffd766", "#c8962e", .0060, "shiny")
    for i in range(6):
        a.torus((0, .03, 1.045 + i * .022), .176 - i * .018, .038, ((-1) ** i * 9, (-1) ** i * 7, 0), k=.006)
    a.ell((0, .03, 1.135), (.12, .115, .060), k=.02)
    hollow(a, .985)
    b.ell((0, -.180, 1.085), (.020, .012, .026)).torus((0, -.182, 1.085), .024, .006, (90, 0, 0), sq=(1, 1.2, 1))
    # 18 tiara
    a, b = N(18, "", "#ffd766", "#c8962e", .0055, "shiny"), N(18, "b", P2, P2D, .0055, "shiny")
    a.tube([(-.178, .02, 1.035), (-.13, -.115, 1.050), (0, -.172, 1.062), (.13, -.115, 1.050), (.178, .02, 1.035)], [.007] * 5, n=20, k=.003)
    for i, x in enumerate((-.09, -.045, 0, .045, .09)):
        y = -.172 + x * x * 5.2
        hh = (.034, .050, .082, .050, .034)[i]
        a.tube([(x - .020, y, 1.058), (x, y - .004, 1.062 + hh), (x + .020, y, 1.058)], [.0055, .006, .0055], n=8, k=.003)
        b.ell((x, y - .006, 1.066 + hh * .30), (.0085, .007, .012), k=.001)
    # 19 headphones
    a, b = N(19, h=.0095), N(19, "b", P2, P2D, .0085)
    a.tube([(math.cos(t) * .205, .02, .945 + math.sin(t) * .225) for t in np.linspace(0, math.pi, 9)], [.015] * 9, n=20, flat=(1, .7, 1))
    for s in (1, -1):
        a.cap((.180 * s, .02, .925), (.215 * s, .02, .925), .062, .054)
        b.ell((.226 * s, .02, .925), (.014, .038, .038)).torus((.180 * s, .02, .925), .048, .018, (0, 90, 0))
    # 20 cone of straw
    a = N(20, "", "#d8b878", "#a8884a")
    a.lathe((0, .02, 0), [(.375, 1.000), (.365, 1.022), (.20, 1.115), (.02, 1.215)], folds=30, amp=.008).lathe((0, .02, 0), [(.355, .96), (.350, 1.000), (.19, 1.092), (.0, 1.17)], op="s", k=.01)
    b = N(20, "b", P2, P2D, .0075)
    for s in (1, -1):
        b.tube([(.185 * s, .0, 1.03), (.172 * s, -.05, .88), (.085 * s, -.115, .775), (0, -.10, .752)], [.0065] * 4, n=10)
    # 24 the same, with strips of paper all round and a bell
    a = N(24, "", "#d8b878", "#a8884a")
    a.lathe((0, .02, 0), [(.360, .985), (.350, 1.007), (.20, 1.110), (.02, 1.225)], folds=30, amp=.008).lathe((0, .02, 0), [(.340, .945), (.335, .985), (.19, 1.085), (.0, 1.17)], op="s", k=.01)
    b = N(24, "b", "#f8f4ea", "#d8d0c4", .0070)
    for i in range(26):
        t = i * TAU / 26
        if abs(math.sin(t)) < .34 and math.cos(t) > 0:      # (one wants to see something)
            continue
        c, e = math.sin(t), -math.cos(t)
        l = .20 + .025 * (i % 3)
        b.box((c * .335, .02 + e * .335, .985 - l / 2), (.026, .0045, l / 2), .003, (0, 0, math.degrees(math.atan2(e, c)) + 90), k=.001)
    c = N(24, "x", "#ffd766", "#c8962e", .0060, "shiny")
    c.ell((.17, -.265, .905), (.024, .024, .026)).cap((.17, -.265, .985), (.17, -.265, .92), .0045)
    # 21 officer's
    a, b, c = N(21), N(21, "b", P2, P2D, .0090), N(21, "x", "#ffd766", "#c8962e", .0060, "shiny")
    a.lathe((0, .02, 0), [(.178, 1.075), (.200, 1.120), (.232, 1.165), (.225, 1.185), (.10, 1.200), (.01, 1.202)], sq=(1, .97))
    a.prims[-1].k = .01
    b.lathe((0, .02, 0), [(.182, 1.030), (.182, 1.082)], wall=.014, sq=(1, .97)).ell((0, -.140, 1.018), (.130, .100, .014), (18, 0, 0), k=.01)
    hollow(a)
    c.ell((0, -.182, 1.105), (.020, .010, .022)).cap((-.05, -.172, 1.105), (.05, -.172, 1.105), .0065)
    # 25 what one wears up there, and 26 the same with the visor pushed up
    for n in (25, 26):
        a, b, c = N(n, "", "#f8f5ee", "#aab0cc", .0110), N(n, "b", "#ffc24a", "#d2691e", .0100, "shiny"), N(n, "x", "#a8aec4", "#6c7390", .0085)
        a.ell((0, .006, .948), (.238, .230, .232)).ell((0, .004, .940), (.208, .200, .204), op="s", k=.01).ell((0, -.205, .935), (.186, .170, .152), op="s", k=.025).box((0, 0, .560), (.4, .4, .205), .01, op="s", k=.01)
        c.torus((0, 0, .775), .134, .020, sq=(1, .97, 1))
        for s in (1, -1):
            c.cap((.215 * s, .006, .945), (.258 * s, .006, .945), .062, .050, k=.01)
        if n == 25:
            b.ell((0, -.012, .940), (.214, .222, .186))
        else:
            b.ell((0, .006, .948), (.254, .246, .248)).ell((0, .006, .948), (.238, .230, .232), op="s", k=.003).box((0, .262, .95), (.4, .25, .4), .01, (18, 0, 0), op="s", k=.008).box((0, 0, .70), (.4, .4, .372), .01, (-8, 0, 0), op="s", k=.008)
            for s in (1, -1):
                b.box((.30 * s, 0, 1.0), (.115, .4, .4), .01, op="s", k=.01)
    # 27 a kettle with somebody in it: one round window, a lid and a whistle
    a, b, x = N(27, h=.0105), N(27, "b", P2, P2D, .0085, "shiny"), N(27, "x", IRON, IROND, .0085)
    a.lathe((0, .004, 0), [(.120, .775), (.186, .800), (.212, .870), (.214, .960), (.196, 1.040), (.150, 1.075)], sq=(1, .95)).ell((0, -.205, .925), (.104, .066, .104), op="s", k=.006)
    b.lathe((0, .004, 0), [(.204, 1.030), (.206, 1.048), (.160, 1.098), (.080, 1.128), (.030, 1.134)], sq=(1, .95)).ell((0, .004, 1.150), (.030, .030, .026), k=.004)
    b.torus((0, -.184, .925), .104, .0155, (90, 0, 0)).torus((0, .004, .792), .166, .0130, sq=(1, .95, 1))
    for i in range(6):
        t = i * TAU / 6 + .52
        b.ell((.104 * math.sin(t), -.198, .925 + .104 * math.cos(t)), (.0105, .0080, .0105), k=.002)
    b.tube([(.120, .030, 1.080), (.160, .034, 1.130), (.160, .034, 1.205)], [.020, .018, .018], n=6).torus((.160, .034, 1.205), .020, .0075, k=.002).cap((.160, .034, 1.222), (.160, .034, 1.250), .025, .012)
    for s in (1, -1):
        b.cap((.196 * s, .010, .925), (.226 * s, .010, .925), .046, .038, k=.002)
        x.cap((.214 * s, .010, .925), (.240 * s, .010, .925), .024, .020)
    x.lathe((0, .004, 0), [(.118, .745), (.126, .775), (.118, .800)], sq=(1, .95))
    for i in range(3):
        x.box((0, .206 - .004 * i, .880 + .040 * i), (.085 - .010 * i, .012, .0085), .006, k=.002)
    N(27, "x", LAMP, LAMPD, .0095, "glow").ell((0, -.150, .925), (.094, .048, .094))
    # 28 an old wireless: what it thinks of you can be read off the dial
    a, b, x = N(28, h=.0110), N(28, "b", P2, P2D, .0085, "shiny"), N(28, "x", IRON, IROND, .0085)
    a.box((0, .004, .945), (.222, .186, .168), .062).box((0, -.205, .945), (.176, .034, .122), .030, op="s", k=.005)
    b.box((0, .004, 1.108), (.120, .050, .010), .009).cap((-.110, .004, 1.100), (-.110, .004, 1.136), .011).cap((.110, .004, 1.100), (.110, .004, 1.136), .011)
    b.tube([(-.110, .004, 1.134), (0, .004, 1.160), (.110, .004, 1.134)], [.0135] * 3, n=8, k=.003)
    for s in (1, -1):
        b.cap((.216 * s, .010, .940), (.252 * s, .010, .940), .046, .040, k=.002).box((.252 * s, .010, .940), (.008, .010, .036), .004, k=.002)
    for q in (-.120, .120):
        b.cap((q, -.170, .858), (q, -.196, .858), .021, .018)
    x.box((0, -.168, .945), (.172, .010, .118), .024)
    for i in range(4):      # the cloth it talks through
        b.cap((-.070, -.180, .838 + .015 * i), (.070, -.180, .838 + .015 * i), .0050, k=.001)
    x.cap((.165, .100, 1.085), (.215, .120, 1.340), .0085, .0060).ell((.215, .120, 1.345), (.016, .016, .016))
    x.cap((0, 0, .745), (0, 0, .800), .078, .078)
    l = N(28, "x", "#bff4e4", "#3ec8b8", .0095, "glow")
    l.ell((-.082, -.172, .965), (.056, .020, .056)).ell((.088, -.172, .965), (.040, .020, .040))      # two valves, not the same make
    # 22 cat's hood
    a, b = dome(N(22), .012, .965), N(22, "b", P2, P2D, .0080)
    a.ell((0, .0, .93), (.184, .171, .180), op="s", k=.01).box((0, -.2, .90), (.15, .16, .115), .05, op="s", k=.02)
    for s in (1, -1):
        a.tube([(.115 * s, .02, 1.085), (.140 * s, .02, 1.150), (.160 * s, .02, 1.225)], [.060, .044, .006], n=6, flat=(1, 1.5, 1), k=.02)
        b.ell((.140 * s, -.022, 1.140), (.026, .010, .040), (0, 16 * s, 0)).tube([(.195 * s, .0, .97), (.205 * s, -.02, .87), (.200 * s, -.03, .77)], [.010, .010, .010], n=6).ell((.200 * s, -.03, .752), (.024, .024, .024))
    return G


# ------------------------------------------------------------------ in the hand
def held():
    """all of these stand like the staff: grip at the origin, business end up at .7"""
    st = Group("#9a9a9a", "#666672", h=.008, kind="toon.held")
    CR = lambda c, r, sd=3: Group("#ffffff", kind="crystal", h=.008).rock(c, r, seed=sd, cuts=12, depth=.62)
    gold = lambda h=.0065: Group("#ffd766", "#c8962e", h=h, kind="shiny")
    # 1 broadsword
    b = Group("#eef4ff", "#a8b8d8", h=.0075, kind="shiny").tube([(.012, 0, .02), (.012, 0, .55), (.012, 0, .74)], [.034, .031, .003], n=10, flat=(1, 3.0, 1)).tube([(.012, -.012, .04), (.012, -.012, .56)], [.006, .004], n=1, op="s", k=.004)
    g = gold().tube([(-.090, 0, .020), (-.045, 0, -.004), (.012, 0, -.006), (.069, 0, -.004), (.114, 0, .020)], [.014, .013, .018, .013, .014], n=12).ell((.012, 0, -.200), (.020, .020, .020))
    w = Group("#2f4f9a", "#1a2f6a", h=.007).cap((.012, 0, -.185), (.012, 0, -.01), .0135)
    _b("held1", [b, g, w, CR((.012, -.014, -.004), (.013, .013, .015))])
    # 2 curved single edge
    b = Group("#f0f4ff", "#a8b4d0", h=.0065, kind="shiny").tube([(.012, 0, .02), (.020, 0, .30), (.046, 0, .58), (.072, 0, .74)], [.0165, .0165, .015, .002], n=14, flat=(1, 2.6, 1))
    g = gold().torus((.012, 0, .008), .026, .0065).ell((.012, 0, -.205), (.014, .012, .012))
    w = Group("#2a2438", "#16121f", h=.0062).cap((.012, 0, -.20), (.012, 0, .0), .0125)
    for i in range(7):
        w.ell((.012, 0, -.18 + i * .026), (.0150, .0150, .006), col="#e8e0d0", k=.002)
    _b("held2", [b, g, w, CR((.012, 0, -.215), (.012, .012, .014))])
    # 3 mage's long staff
    w = Group("#b8483a", "#7a2420", h=.0085).tube([(.012, 0, -.62), (.012, 0, .0), (.012, 0, .52)], [.013, .014, .015], n=6)
    g = gold(.007).tube([(.012, 0, .50), (.075, 0, .555), (.100, 0, .650), (.055, 0, .745), (-.010, 0, .765)], [.015, .017, .017, .014, .003], n=16).tube([(.012, 0, .50), (-.045, 0, .550), (-.068, 0, .620)], [.014, .013, .003], n=9, k=.01).torus((.012, 0, .47), .019, .007).torus((.012, 0, .43), .017, .005).ell((.012, 0, -.63), (.018, .018, .03))
    _b("held3", [w, g, CR((.016, 0, .655), (.040, .040, .046))])
    # 4 wand
    w = Group("#6a4028", "#3a2018", h=.0055).tube([(.012, 0, -.10), (.012, 0, .10), (.016, 0, .34)], [.0125, .0105, .0055], n=8)
    g = gold(.0055).torus((.012, 0, .02), .014, .005).torus((.012, 0, -.085), .014, .005)
    _b("held4", [w, g, CR((.016, 0, .355), (.012, .012, .022))])
    # 9 the stage kind: black, white at both ends
    w = Group("#1c1822", "#0e0c14", h=.0055, kind="shiny").cap((.012, 0, -.10), (.012, 0, .30), .0115, .0105)
    t = Group("#fffdf6", "#d8d4e0", h=.0050).cap((.012, 0, .30), (.012, 0, .37), .0118, .0112).cap((.012, 0, -.15), (.012, 0, -.10), .0122, .0120)
    _b("held9", [w, t, gold(.0050).torus((.012, 0, .298), .0125, .0035).torus((.012, 0, -.100), .013, .0035)])
    # 10 two short barrels and a grip worn smooth
    w = Group("#7a4428", "#442214", h=.0065).tube([(.012, .034, -.165), (.012, .012, -.095), (.012, 0, -.010), (.012, 0, .070)], [.0235, .0185, .0165, .0190], n=10, flat=(1, .82, 1)).tube([(.012, -.024, .150), (.012, -.026, .255)], [.0215, .0185], n=5, k=.004)
    b = Group("#6a7288", "#343a4c", h=.0060, kind="shiny").box((.012, .002, .095), (.029, .028, .042), .010)
    for s in (1, -1):
        b.cap((.012 + .0155 * s, .004, .110), (.012 + .0155 * s, .004, .400), .0165, .0155, k=.003).cap((.012 + .0155 * s, .004, .370), (.012 + .0155 * s, .004, .46), .0095, op="s", k=.001)
    b.torus((.012, -.040, .058), .021, .0040, (0, 90, 0), k=.002).tube([(.012, .030, .066), (.012, .050, .050)], [.0080, .0055], n=3, k=.003)
    _b("held10", [w, b, gold(.0050).torus((.012, .004, .385), .026, .0050, sq=(1.35, .85, 1)).torus((.012, .004, .150), .027, .0050, sq=(1.35, 1, 1)).ell((.012, .010, .420), (.0055,) * 3), CR((.012, -.029, .100), (.012, .008, .014))])
    # 5 scythe
    w = Group("#4a3a50", "#2a2030", h=.0085).tube([(0, 0, -.62), (.02, 0, -.1), (-.005, 0, .35), (.012, 0, .70)], [.015, .016, .016, .017], n=12)
    b = Group("#e8f0ff", "#8a9ac0", h=.0080, kind="shiny").tube([(.0, 0, .69), (-.14, 0, .735), (-.30, 0, .660), (-.39, 0, .500)], [.034, .040, .030, .003], n=14, flat=(1, 3.2, 1))
    _b("held5", [w, b, gold().torus((.012, 0, .64), .021, .007).torus((.012, 0, .72), .019, .007), CR((.014, 0, .755), (.018, .018, .032))])
    # 6 spear
    w = Group("#7a3a30", "#4a2020", h=.0080).tube([(.012, 0, -.66), (.012, 0, .54)], [.0135, .0135], n=1)
    b = Group("#eef4ff", "#a8b8d8", h=.0070, kind="shiny").tube([(.012, 0, .54), (.012, 0, .615), (.012, 0, .80)], [.014, .034, .002], n=8, flat=(1, 2.4, 1))
    t = Group("#c8303a", "#8a1a2a", h=.0070)
    for i in range(6):
        a = i * TAU / 6
        t.tube([(.012, 0, .535), (.012 + math.cos(a) * .026, math.sin(a) * .026, .505), (.012 + math.cos(a) * .034, math.sin(a) * .034, .435)], [.012, .013, .003], n=5)
    _b("held6", [w, b, t, gold().torus((.012, 0, .545), .017, .006), CR((.012, 0, .62), (.011, .017, .018))])
    # 7 slab of a sword
    b = Group("#8a90a4", "#3a3e50", h=.0110, kind="shiny").tube([(.012, 0, .04), (.012, 0, .72)], [.085, .085], n=1, flat=(1, 4.4, 1)).cap((.012, 0, .72), (.040, 0, .86), .080, .006, flat=(1, 4.4, 1), k=.01).ell((.012, -.05, .62), (.018, .1, .018), op="s", k=.004)
    w = Group("#4a3a34", "#2a201c", h=.0080).cap((.012, 0, -.26), (.012, 0, .02), .017)
    _b("held7", [b, w, Group("#5a5e70", h=.008, kind="shiny").cap((-.085, 0, .025), (.109, 0, .025), .018).ell((.012, 0, -.27), .024), CR((.012, -.020, .10), (.018, .014, .022))])
    # and where 1 and 2 live: same place as the blade, only thicker
    s = Group("#2f4f9a", "#1a2f6a", h=.0080).tube([(.012, 0, .025), (.012, 0, .55), (.012, 0, .775)], [.041, .038, .016], n=10, flat=(1, 2.6, 1)).cap((.012, 0, .0), (.012, 0, .024), .06, op="s")
    g = gold(.0065).tube([(.012, 0, .020), (.012, 0, .075)], [.044, .043], n=2, flat=(1, 2.5, 1)).tube([(.012, 0, .70), (.012, 0, .775)], [.028, .016], n=3, flat=(1, 2.0, 1)).torus((.012, 0, .30), .040, .006, sq=(1, .42, 1))
    _b("sheath1", [s, g])
    s = Group("#23202e", "#100e18", h=.0065, kind="shiny").tube([(.012, 0, .02), (.020, 0, .30), (.046, 0, .58), (.076, 0, .77)], [.0225, .0225, .021, .017], n=16, flat=(1, 1.7, 1))
    g = gold(.0055).tube([(.012, 0, .015), (.0125, 0, .045)], [.025, .025], n=2, flat=(1, 1.6, 1)).tube([(.071, 0, .74), (.077, 0, .775)], [.019, .017], n=2, flat=(1, 1.6, 1))
    c = Group("#c8303a", "#8a1a2a", h=.0055).torus((.014, 0, .13), .024, .007).torus((.0145, 0, .150), .024, .007).tube([(.030, 0, .14), (.062, .010, .11), (.070, .014, .02)], [.007, .007, .005], n=8)
    _b("sheath2", [s, g, c])


def lamp():
    """what ships used to talk with at night, sawn off its stand: a drum, a hood, two shutters and a very good lens"""
    brass = Group("#d9a441", "#8f5f22", h=.0065, kind="shiny")
    brass.torus((.012, 0, .372), .062, .0095).torus((.012, 0, .215), .058, .0080).lathe((.012, 0, 0), [(.018, .068), (.030, .085), (.046, .108), (.052, .122)], k=.003)
    for i in range(6):
        t = i * TAU / 6
        brass.ell((.012 + .066 * math.cos(t), .066 * math.sin(t), .372), (.0062, .0062, .0062), k=.001)
    brass.tube([(.012, .060, .150), (.012, .098, .185), (.012, .098, .290), (.012, .062, .330)], [.0085] * 4, n=10, k=.002)      # a second handle on top
    drum = Group("#2f8f86", "#1b5a5c", h=.0080)
    drum.lathe((.012, 0, 0), [(.050, .118), (.060, .135), (.060, .340), (.066, .378), (.072, .420)]).ell((.012, 0, .425), (.058, .058, .058), op="s", k=.004)
    dark = Group("#4c4a5c", "#2c2a3a", h=.0060)
    dark.tube([(.012, .030, -.150), (.012, .010, -.080), (.012, 0, .000), (.012, 0, .080)], [.0220, .0185, .0170, .0200], n=9).torus((.012, -.040, .045), .020, .0042, (0, 90, 0), k=.002)
    for i in range(3):      # where the heat gets out
        dark.torus((.012, 0, .160 + .018 * i), .0595, .0045, k=.001)
    for s in (1, -1):
        dark.box((.012 + .030 * s, 0, .398), (.0030, .046, .006), .002, (0, 24 * s, 0))
    _b("held11", [brass, drum, dark, Group("#fff2c8", "#ffb040", h=.0060, kind="glow").ell((.012, 0, .378), (.052, .052, .020))])


def _b(name, G):
    reset()
    for g in G:
        g.tris = 1500
    build(name, G)


DRAWERS = dict(wear=tops, back=backs, hats=hats, held=held, lamp=lamp)
CAP = dict(wear=3000, back=2600, hats=2600, held=1500)
