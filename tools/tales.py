"""Things out of stories: what comes when a scroll is opened. Faces -Y in here (+Z in the game)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

TAU = math.tau
W, D = "#ffffff", "#8ac0ff"


def sides():
    return ((1, "L"), (-1, "R"))


def tigerhead():
    """a tiger made of nothing but air: the game paints it"""
    g = Group(W, D, h=.030)
    g.ell((0, .10, .10), (.62, .62, .58)).ell((0, -.42, .02), (.36, .34, .26), k=.14).ell((0, -.40, -.34), (.27, .34, .11), (-16, 0, 0), k=.08)
    g.ell((0, -.72, .12), (.13, .08, .085), k=.05)
    for s in (1, -1):
        g.ell((.42 * s, -.12, -.10), (.26, .30, .30), k=.10).ell((.155 * s, -.66, -.02), (.17, .15, .13), k=.06)
        g.tube([(.10 * s, -.60, .22), (.24 * s, -.52, .33), (.42 * s, -.36, .40)], [.05, .075, .02], n=8, k=.05)
        g.ell((.44 * s, .10, .60), (.18, .10, .19), k=.06).ell((.44 * s, .02, .60), (.10, .07, .11), op="s", k=.03)
        g.ell((.235 * s, -.50, .205), (.085, .075, .038), (0, 22 * s, 0), op="s", k=.03)
        g.cap((.14 * s, -.68, -.08), (.125 * s, -.71, -.30), .046, .004, k=.02).cap((.12 * s, -.62, -.31), (.11 * s, -.64, -.15), .038, .004, k=.02)
        for i in range(5):
            a = math.radians(-50 + i * 32)
            x, z = math.cos(a), math.sin(a)
            g.cap((.52 * s * x, .16, .10 + .52 * z), (.88 * s * x, .72, .10 + .82 * z), .16, .01, k=.10)
        for i, (z0, y0) in enumerate(((.42, -.22), (.28, -.06), (-.02, -.12))):
            g.tube([(.60 * s, y0 + .20, z0 * .7), (.46 * s, y0 - .06, z0 * .9), (.26 * s, y0 - .20, z0 + .06)], [.05, .035, .004], n=6, op="s", k=.02)
    g.ell((0, -.52, -.17), (.20, .34, .115), op="s", k=.05)
    for x in (0, .16, -.16):
        g.tube([(x * 1.8, .10, .74), (x * 1.3, -.14, .62), (x * .9, -.32, .42)], [.05, .035, .004], n=6, op="s", k=.02)
    e = Group(W, W, h=.014)
    for s in (1, -1):
        e.ell((.235 * s, -.49, .20), (.060, .060, .026), (0, 22 * s, 0))
    build("tigerhead", [g, e])


def _toad(name, c1, c2, belly, mark, fat=1.0, eye=1.0, coat=None, trim="#f4f0e6", sash=None, leg=1.0, scar=False, pipe=False, band=None, h=.0125):
    """the talking kind: sits upright, all mouth, dressed better than most people"""
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, .20, .30)), "head": ("body", (0, -.12, .62))}
    for s, n in sides():
        B["legF" + n] = ("body", (.33 * s * fat, -.20, .48))
        B["legB" + n] = ("body", (.34 * s * fat, .34, .28))
    g = Group(c1, c2, h=h, bone="body", tris=9000)
    g.ell((0, .20, .40), (.44 * fat, .50, .35 * (.7 + .3 * fat)), (26, 0, 0)).ell((0, -.02, .56), (.38 * fat, .34, .30), k=.12)
    g.ell((0, -.26, .74), (.43 * (.6 + .4 * fat), .33, .225), bone="head", k=.10).ell((0, -.40, .665), (.41 * (.6 + .4 * fat), .24, .115), bone="head", k=.05)
    for s, n in sides():
        g.ell((.235 * s, -.27, .925), (.135 * eye, .135 * eye, .125 * eye), bone="head", k=.06)
        g.ell((.055 * s, -.575, .80), (.020, .02, .014), op="s", k=.012, bone="head")
        g.tube([(.30 * s * fat, .34, .30), (.60 * s * fat, .02, .46 * leg), (.60 * s * fat, .34, .13), (.62 * s * fat, .06, .055)], [.19, .165, .100, .070], n=14, bone="legB" + n, k=.05)
        for j in (-1, 0, 1):
            g.cap((.62 * s * fat, .06, .045), ((.62 + .11 * j) * s * fat, -.20 + .03 * abs(j), .035), .050, .036, bone="legB" + n, k=.025).ell(((.62 + .115 * j) * s * fat, -.225 + .03 * abs(j), .042), (.052, .052, .036), bone="legB" + n, k=.02)
        g.tube([(.31 * s * fat, -.18, .50), (.47 * s * fat, -.22, .30), (.42 * s * fat, -.42, .08)], [.125, .098, .078], n=10, bone="legF" + n, k=.05)
        for j in (-1, 0, 1):
            g.cap((.42 * s * fat, -.42, .055), ((.42 + .085 * j) * s * fat, -.575 + .03 * abs(j), .038), .046, .034, bone="legF" + n, k=.02).ell(((.42 + .09 * j) * s * fat, -.59 + .03 * abs(j), .042), (.046, .046, .036), bone="legF" + n, k=.02)
    for i in range(20):      # warts: where a toad keeps them
        a = i * 2.4
        r = .12 + .30 * ((i * 7) % 10) / 10
        x, y = math.cos(a) * r * fat, .26 + math.sin(a) * r * 1.05
        z = .40 + .35 * (.7 + .3 * fat) * math.sqrt(max(0, 1 - (x / (.46 * fat)) ** 2 - ((y - .20) / .54) ** 2)) - (y - .20) * .46
        g.ell((x, y, z), (.040, .040, .026), k=.022, col=c2)
    for s in (1, -1):      # what it has painted round its eyes and down its cheeks
        g.tube([(.10 * s, -.47, .87), (.24 * s, -.44, .80), (.38 * s * (.6 + .4 * fat), -.30, .79)], [.030, .040, .012], n=8, bone="head", k=.008, col=mark)
        g.tube([(.36 * s * (.6 + .4 * fat), -.36, .73), (.40 * s * (.6 + .4 * fat), -.22, .68)], [.026, .010], n=5, bone="head", k=.008, col=mark)
    gs = [g]
    b = Group(belly, h=h, bone="body", tris=1600).ell((0, -.02, .37), (.335 * fat, .33, .265 * (.7 + .3 * fat)), (24, 0, 0))
    b.ell((0, -.355, .600), (.36 * (.6 + .4 * fat), .245, .085), bone="head", k=.05)
    gs.append(b)
    m = Group("#4a1c22", h=.0085, bone="head", tris=700)      # the mouth, from ear to ear, if it had ears
    W = .425 * (.6 + .4 * fat)
    m.tube([(math.sin(a) * W * 1.01, -.335 - math.cos(a) * .305, .672 + .030 * abs(math.sin(a)) ** 3) for a in [(-1.35 + 2.7 * i / 10) for i in range(11)]], [.010] + [.017] * 9 + [.010], n=26)
    gs.append(m)
    e = Group("#ffe9a0", h=.0085, bone="head", tris=700)
    p = Group("#17121f", h=.007, bone="head", tris=500)
    for s in (1, -1):
        e.ell((.248 * s, -.320, .938), (.098 * eye, .100 * eye, .092 * eye))
        p.ell((.262 * s, -.412 - .012 * eye, .938), (.056 * eye, .020, .024 * eye), (0, 0, 16 * s))
    gs += [e, p]
    if scar:
        k = Group("#e8b49a", h=.0085, bone="head", tris=300).tube([(.235, -.425, 1.055), (.262, -.445, .95), (.285, -.475, .80)], [.012, .019, .010], n=8)
        gs.append(k)
    if coat:
        v = Group(coat, h=h, bone="body", tris=3000)
        v.ell((0, .20, .40), (.465 * fat, .53, .375 * (.7 + .3 * fat)), (26, 0, 0)).ell((0, .0, .56), (.405 * fat, .36, .322), k=.12)
        for s, n in sides():
            v.ell((.375 * s * fat, -.19, .44), (.140, .155, .150), bone="legF" + n, k=.05)
        v.box((0, -.42, .36), (.175 * fat, .42, .62), op="s", k=.03).box((0, -.32, .93), (.60, .36, .17), e=(18, 0, 0), op="s", k=.03).box((0, .2, -.02), (.9, .9, .16), op="s", k=.02)
        for s in (1, -1):
            v.ell((.42 * s * fat, .36, .27), (.23, .28, .25), op="s", k=.02)
        gs.append(v)
        w = Group(trim, h=.0085, bone="body", tris=900)      # the hem, and the crest on the back
        w.torus((0, .425, .705), .115, .016, (-52, 0, 0))
        w.cap((-.05, .40, .728), (.05, .45, .700), .014).cap((.045, .38, .742), (-.045, .47, .686), .014)
        for s in (1, -1):
            w.tube([(.170 * s * fat, -.345, .66), (.178 * s * fat, -.330, .50), (.180 * s * fat, -.245, .32), (.185 * s * fat, -.10, .17)], [.022] * 4, n=12)
        gs.append(w)
    if sash:
        w = Group(sash, h=.0095, bone="body", tris=900)
        w.tube([(math.sin(a) * .455 * fat, .13 - math.cos(a) * .455, .285 + math.cos(a) * -.035) for a in [i * math.tau / 16 for i in range(17)]], [.036] * 17, n=40)
        gs.append(w)
    if pipe:
        w = Group("#5a3524", h=.007, bone="head", tris=500).cap((-.20, -.585, .672), (-.30, -.86, .70), .017, .014)
        x = Group("#d8b24a", h=.007, bone="head", tris=500).cap((-.300, -.86, .70), (-.308, -.885, .735), .020, .034).cap((-.20, -.58, .672), (-.212, -.625, .673), .021, .020)
        gs += [w, x]
    if band:
        w = Group(band, h=.0085, bone="head", tris=700).tube([(math.sin(a) * .40 * (.6 + .4 * fat), -.27 - math.cos(a) * .28, .855 - .02 * math.cos(a)) for a in [math.pi * .5 + i * math.pi / 12 for i in range(13)]], [.03] * 13, n=24)
        gs.append(w)
    build(name, gs, B)


def toadling():
    _toad("toadling", "#f0883a", "#c45c22", "#fbe6b8", "#4a3a8c", fat=.90, eye=1.14, coat="#3f6fc0", leg=.94, h=.0115)


def toadtub():
    _toad("toadtub", "#f3c944", "#d89a26", "#fff2c8", "#e0762a", fat=1.24, eye=1.05, band="#d8483c", h=.0135)


def toadguard():
    _toad("toadguard", "#c65577", "#8c3056", "#f3d0c0", "#241a30", fat=1.10, coat="#2c2a3a", sash="#d8c8a0")


def toadblades():
    _toad("toadblades", "#6fa86a", "#4a7a58", "#e6dcae", "#7a4a2a", fat=1.04, coat="#23242e", trim="#b8452e", sash="#b8452e")


def toadboss():
    _toad("toadboss", "#b0452f", "#7c2a22", "#ecd2a4", "#f0c48a", fat=1.10, coat="#2f57a8", sash="#f4f0e6", scar=True, pipe=True, h=.0105)


def tadpole():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .12)), "t0": ("body", (0, .16, .12)), "t1": ("t0", (0, .36, .12)), "t2": ("t1", (0, .56, .12))}
    g = Group("#4a4f8a", "#2e2f5c", h=.0075, bone="body", tris=3000).ell((0, 0, .13), (.150, .185, .130))
    g.tube([(0, .12, .13), (0, .30, .12)], [.085, .046], n=5, bone="t0", k=.05).tube([(0, .30, .12), (0, .50, .12)], [.046, .026], n=5, bone="t1", k=.02).tube([(0, .50, .12), (0, .74, .12)], [.026, .006], n=5, bone="t2", k=.02)
    g.ell((0, .30, .12), (.012, .16, .075), bone="t0", k=.02).ell((0, .50, .12), (.010, .17, .070), bone="t1", k=.02).ell((0, .66, .12), (.008, .11, .048), bone="t2", k=.02)
    for s, n in sides():
        g.ell((.080 * s, -.105, .215), (.046, .046, .046), k=.02)
        g.tube([(.10 * s, .10, .07), (.175 * s, .13, .06), (.170 * s, .06, .022)], [.030, .024, .018], n=6, k=.02)
    b = Group("#d8d4f0", h=.0075, bone="body").ell((0, -.03, .098), (.122, .145, .092))
    e = Group("#fff6d8", h=.0055, bone="body")
    p = Group("#17121f", h=.0045, bone="body")
    for s in (1, -1):
        e.ell((.086 * s, -.128, .222), (.034, .030, .034))
        p.ell((.092 * s, -.155, .222), (.016, .008, .018))
    m = Group("#2a1a3a", h=.0045, bone="body").tube([(-.045, -.172, .120), (0, -.184, .108), (.045, -.172, .120)], [.005, .007, .005], n=8)
    build("tadpole", [g, b, e, p, m], B)


def dosu():
    """a knife for something forty feet tall. The grip is at the origin and it points straight ahead"""
    a = Group("#e8edf4", "#aab4c4", kind="metal", h=.010, tris=700).box((0, -.60, 0), (.012, .50, .046), .006).box((0, -1.12, .052), (.03, .11, .046), .004, (28, 0, 0), op="s", k=.004)
    b = Group("#efe3c4", h=.0085, tris=600).cap((0, -.09, 0), (0, .20, 0), .036, .036).cap((0, -.085, 0), (0, -.105, 0), .045, .045, k=.01)
    c = Group("#8c2f28", h=.0085, tris=300).cap((0, .20, 0), (0, .215, 0), .040, .040)
    build("dosu", [a, b, c])


def sakazuki():
    """a lacquered cup, for when the party is bigger than the table. Also a shield"""
    a = Group("#b8282c", "#8c1a22", h=.016, tris=1500).ell((0, 0, 0), (.60, .17, .60)).ell((0, -.13, 0), (.58, .17, .58), op="s", k=.02).cap((0, .14, 0), (0, .21, 0), .22, .20, k=.03)
    b = Group("#e8c052", h=.013, tris=700).torus((0, .015, 0), .585, .020, (90, 0, 0)).ell((0, .185, 0), (.13, .035, .13))
    build("sakazuki", [a, b])


def serpent():
    """the head of a very large snake with a very low opinion of you. The neck runs off towards the back"""
    B = {"root": (None, (0, 0, 0)), "jaw": ("root", (0, .24, -.10))}
    g = Group("#7a4a9c", "#4c2a6e", h=.019, bone="root", tris=9000)
    g.ell((0, .06, .13), (.40, .52, .27)).ell((0, -.46, .06), (.29, .40, .175), k=.16).cap((0, .30, .05), (0, .74, .0), .34, .315, k=.14)
    for s in (1, -1):
        g.ell((.24 * s, -.12, .29), (.155, .26, .07), (0, 22 * s, 12 * s), k=.05)      # brows
        g.tube([(.21 * s, .10, .34), (.27 * s, .42, .62), (.24 * s, .84, .80)], [.105, .075, .004], n=12, k=.05, col="#d8ccb4")      # four horns
        g.tube([(.35 * s, .22, .14), (.55 * s, .50, .24), (.60 * s, .86, .30)], [.095, .065, .004], n=12, k=.05, col="#d8ccb4")
        g.ell((.10 * s, -.835, .115), (.030, .03, .020), op="s", k=.015)
    for i in range(5):      # dark bands
        g.ell((0, .02 + i * .17, .30 - i * .012), (.30 - .02 * i, .032, .09), k=.02, col="#2c1840")
    j = Group("#6a3f8c", "#4c2a6e", h=.017, bone="jaw", tris=2600).ell((0, -.40, -.10), (.265, .43, .085)).ell((0, .06, -.10), (.34, .34, .13), k=.10)
    b = Group("#e8d6b0", h=.017, bone="jaw", tris=900).ell((0, -.36, -.140), (.225, .39, .075)).ell((0, .14, -.150), (.275, .32, .115), k=.06)
    r = Group("#a83048", h=.015, bone="jaw", tris=700).ell((0, -.38, -.040), (.215, .37, .045))
    f = Group("#fbf6e4", h=.010, bone="root", tris=900)
    for s in (1, -1):
        f.tube([(.150 * s, -.68, .0), (.158 * s, -.70, -.13), (.150 * s, -.63, -.25)], [.034, .025, .002], n=8)
        f.tube([(.120 * s, -.60, -.04), (.124 * s, -.61, .06), (.120 * s, -.585, .11)], [.024, .018, .002], n=6, bone="jaw")
    e = Group("#f4d63c", kind="glow", h=.010, tris=400)
    p = Group("#140c1c", h=.008, tris=300)
    for s in (1, -1):
        e.ell((.310 * s, -.165, .205), (.062, .098, .062), (0, 20 * s, 12 * s))
        p.ell((.362 * s, -.190, .212), (.018, .022, .058), (0, 20 * s, 12 * s))
    e.bone = p.bone = "root"
    build("serpent", [g, j, b, r, f, e, p], B)


def slug():
    """white, damp, extremely polite. Three blue stripes from the horns to the tail"""
    B = {"root": (None, (0, 0, 0)), "b0": ("root", (0, -.36, .20)), "head": ("b0", (0, -.66, .34)), "b1": ("root", (0, .04, .20)), "b2": ("root", (0, .46, .18)), "b3": ("b2", (0, .86, .10))}
    for s, n in sides():
        B["eye" + n] = ("head", (.115 * s, -.86, .60))
        B["feel" + n] = ("head", (.085 * s, -1.02, .34))
    W, S = "#f2f3f0", "#c9d2dc"
    g = Group(W, S, h=.0165, tris=8000)
    g.tube([(0, -.92, .44), (0, -.70, .40), (0, -.44, .27)], [.185, .225, .265], n=10, bone="head", k=.08).ell((0, -.95, .455), (.185, .165, .165), bone="head", k=.08)
    g.tube([(0, -.44, .27), (0, -.12, .285)], [.265, .305], n=6, bone="b0", k=.10).tube([(0, -.12, .285), (0, .28, .27)], [.305, .285], n=6, bone="b1", k=.10)
    g.tube([(0, .28, .27), (0, .70, .19)], [.285, .185], n=6, bone="b2", k=.10).tube([(0, .70, .19), (0, 1.22, .035)], [.185, .015], n=8, bone="b3", k=.08)
    for i, (y, w, b) in enumerate([(-.52, .27, "b0"), (-.26, .33, "b0"), (.02, .355, "b1"), (.30, .335, "b1"), (.56, .27, "b2"), (.82, .18, "b3")]):      # the skirt it walks on
        g.ell((0, y, .045), (w, .22, .050), bone=b, k=.06)
    for s, n in sides():
        g.tube([(.105 * s, -.93, .56), (.165 * s, -1.00, .76), (.215 * s, -1.05, .93)], [.055, .036, .030], n=9, bone="eye" + n, k=.04).ell((.219 * s, -1.054, .945), (.054, .054, .054), bone="eye" + n, k=.02, col="#b8bfc8")
        g.tube([(.085 * s, -1.05, .41), (.135 * s, -1.20, .38), (.165 * s, -1.28, .43)], [.040, .026, .022], n=7, bone="feel" + n, k=.03)
    t = Group("#6f9fd8", "#4a78b8", h=.0145, tris=3000)
    for x in (-1, 0, 1):
        def P(y, r, z):      # sits just proud of the back
            a = x * .85
            return (math.sin(a) * r * 1.0, y, z + math.cos(a) * r)
        t.tube([P(-1.00, .165, .455), P(-.70, .218, .405), P(-.44, .258, .275)], [.018, .036, .040], n=10, bone="head")
        t.tube([P(-.44, .258, .275), P(-.12, .298, .285)], [.040, .044], n=6, bone="b0", k=.01).tube([P(-.12, .298, .285), P(.28, .278, .27)], [.044, .042], n=6, bone="b1", k=.01)
        t.tube([P(.28, .278, .27), P(.70, .178, .19)], [.042, .030], n=6, bone="b2", k=.01).tube([P(.70, .178, .19), P(1.10, .050, .06)], [.030, .008], n=8, bone="b3", k=.01)
    m = Group("#5a6a80", h=.0095, bone="head", tris=300).tube([(-.075, -1.095, .395), (0, -1.115, .380), (.075, -1.095, .395)], [.007, .011, .007], n=8)
    build("slug", [g, t, m], B)


def kirin():
    """the head and neck of the beast that lives in a thundercloud: long open jaws, a mane of bolts, one crest of horns swept back"""
    g = Group(W, D, h=.034, tris=11000)
    g.ell((0, .15, .12), (.44, .60, .44)).cap((0, -.20, .12), (0, -1.18, .10), .31, .22, k=.14).ell((0, -1.30, .12), (.24, .17, .17), k=.08)      # skull, snout, nose
    g.cap((0, .02, -.26), (0, -.96, -.66), .21, .125, k=.06).ell((0, -1.02, -.66), (.15, .13, .09), k=.05)      # the jaw, wide open
    g.cap((0, .40, .02), (0, 1.70, -.10), .44, .62, k=.18)      # neck
    for s in (1, -1):
        g.tube([(.14 * s, -.62, .36), (.29 * s, -.30, .46), (.46 * s, .10, .44), (.60 * s, .44, .60)], [.06, .10, .09, .01], n=10, k=.05)      # brow, drawn out into a spike
        g.ell((.13 * s, -1.38, .19), (.075, .08, .055), k=.04)
        g.ell((.26 * s, -.36, .28), (.115, .15, .055), (0, 24 * s, 0), op="s", k=.03)
        g.tube([(.20 * s, .06, .48), (.36 * s, .62, .98), (.34 * s, 1.30, 1.18), (.46 * s, 2.05, 1.62)], [.125, .100, .070, .004], n=14, k=.05)      # horns
        g.tube([(.36 * s, .80, 1.05), (.62 * s, 1.12, 1.30), (.66 * s, 1.55, 1.66)], [.060, .045, .004], n=8, k=.03)
        for i in range(7):      # upper fangs, the front ones long
            y = -1.26 + i * .155
            L = (.34, .20, .15, .22, .14, .12, .10)[i]
            g.cap((.165 * s + .010 * i * s, y, -.02), (.160 * s + .010 * i * s, y - .03, -.05 - L), .046, .004, k=.015)
        for i in range(6):      # and lower ones
            y = -1.00 + i * .15
            L = (.30, .15, .13, .17, .12, .10)[i]
            z = -.58 + i * .055
            g.cap((.095 * s + .012 * i * s, y, z), (.105 * s + .012 * i * s, y - .06, z + L), .040, .004, k=.015)
        for i in range(8):      # the mane: jagged, like something drawn with a ruler in a temper
            a = -.95 + i * .36
            x, z = math.cos(a) * .44 * s, math.sin(a) * .44
            for j in range(3):
                y0 = .22 + j * .46 + (i % 2) * .16
                L = .62 + .30 * ((i * 3 + j * 5) % 4) / 3
                p0 = (x * (1 + j * .12), y0, z * (1 + j * .12))
                p1 = (x * (1.45 + j * .10), y0 + L * .42, z * (1.42 + j * .10) + .05)
                p2 = (x * (1.40 + j * .10), y0 + L * .60, z * (1.36 + j * .10))
                p3 = (x * (2.05 + j * .10), y0 + L * 1.35, z * (1.95 + j * .10) + .10)
                g.tube([p0, p1, p2, p3], [.135, .085, .080, .004], n=9, k=.04)
        g.tube([(.18 * s, -1.24, .02), (.52 * s, -1.02, .10), (.60 * s, -.66, -.10), (1.02 * s, -.22, .12), (1.12 * s, .30, -.05)], [.040, .034, .030, .022, .004], n=16, k=.02)
    g.ell((0, -.62, -.24), (.155, .52, .14), (22, 0, 0), op="s", k=.05)
    e = Group(W, "#fff2c0", kind="glow", h=.016)
    for s in (1, -1):
        e.ell((.262 * s, -.37, .285), (.060, .125, .038), (0, 24 * s, 14 * s))
    build("kirin", [g, e])


def lycan():
    """what was underneath the whole time: no neck to speak of, shoulders like a barn door, hands that reach the knees, a dog's hind legs.
    Bones have the names a person's have, so it moves the way whoever is inside moves"""
    B = {"root": (None, (0, 0, 0)), "hips": ("root", (0, .06, .60)), "chest": ("hips", (0, .05, .76)), "head": ("chest", (0, -.17, 1.06)), "snout": ("head", (0, -.27, 1.045)), "jaw": ("snout", (0, -.27, 1.00)),
         "mane1": ("head", (0, -.12, 1.15)), "mane2": ("mane1", (0, -.10, 1.13)), "tail1": ("hips", (0, .15, .60)), "tail2": ("tail1", (0, .34, .46)), "tail3": ("tail2", (0, .47, .27))}
    for s, n in sides():
        B["ear" + n] = ("head", (.085 * s, -.15, 1.17))
        B["arm" + n] = ("chest", (.205 * s, -.01, .985))
        B["fore" + n] = ("arm" + n, (.345 * s, .02, .775))
        B["hand" + n] = ("fore" + n, (.440 * s, -.045, .525))
        B["leg" + n] = ("hips", (.090 * s, .05, .57))
        B["shin" + n] = ("leg" + n, (.130 * s, -.085, .355))
        B["foot" + n] = ("shin" + n, (.135 * s, .105, .165))
    W, G2, K = "#ece4d8", "#8c8288", "#2e2a34"
    a = Group(W, G2, kind="toon.body", h=.0125, bone="chest", tris=6500, grad=(.42, .72))      # the body
    a.ell((0, .06, .62), (.125, .105, .10), bone="hips", k=.05).ell((0, .045, .72), (.130, .105, .10), bone="hips", k=.06)      # waist: narrow
    a.ell((0, .03, .87), (.205, .150, .150), (18, 0, 0), k=.09).ell((0, .06, .985), (.215, .150, .115), (24, 0, 0), k=.08)      # ribs, and the hump of the back
    for s, n in sides():
        a.ell((.085 * s, -.095, .915), (.092, .055, .070), (0, 0, 10 * s), k=.030)      # chest
        a.ell((.165 * s, .055, 1.030), (.110, .100, .085), k=.06)      # the slope from the neck to the arm
        a.ell((.150 * s, .06, .855), (.060, .090, .110), k=.05)
        for i in range(3):
            a.ell((.040 * s, -.070 + .008 * i, .800 - i * .055), (.036, .026, .024), k=.012, bone="chest" if i == 0 else "hips")
        for i in range(4):      # fur down the sides
            a.tube([(.150 * s, .05, .84 - i * .055), (.180 * s, .085, .80 - i * .055), (.178 * s, .11, .745 - i * .055)], [.040, .028, .003], n=5, k=.016)
    a.tube([(0, .0, 1.00), (0, -.10, 1.07), (0, -.17, 1.09)], [.145, .125, .115], n=6, k=.07)      # neck
    a.ell((0, -.175, 1.105), (.108, .115, .098), bone="head", k=.05)      # skull
    for s, n in sides():
        a.tube([(.022 * s, -.262, 1.128), (.058 * s, -.255, 1.142), (.098 * s, -.215, 1.150)], [.016, .021, .012], n=6, bone="head", k=.012)      # a frown it cannot get rid of
        for i in range(4):      # cheeks
            z = 1.115 - i * .036
            a.tube([(.080 * s, -.185, z), (.130 * s, -.155, z - .012), (.195 * s, -.090, z - .060)], [.040, .035, .003], n=6, bone="head", k=.014)
        a.tube([(.080 * s, -.150, 1.165), (.114 * s, -.138, 1.255), (.138 * s, -.110, 1.360)], [.048, .040, .004], n=7, bone="ear" + n, k=.014)
        a.ell((.115 * s, -.174, 1.248), (.019, .020, .058), (0, 16 * s, 0), op="s", k=.010, bone="ear" + n)
    a.tube([(0, -.235, 1.085), (0, -.330, 1.066), (0, -.425, 1.056)], [.062, .046, .034], n=8, bone="snout", k=.030)
    j = Group(W, G2, kind="toon.jaw", h=.0095, bone="jaw", tris=900).tube([(0, -.235, 1.022), (0, -.330, 1.006), (0, -.402, 1.003)], [.040, .030, .020], n=6)
    # no mane. If whoever it is has hair, the wolf has some of the same sort, on its head and nowhere else
    def wig(kind, tris=2200):
        q = Group(W, "#d8ccc0", kind="toon." + kind, h=.0100, bone="mane1", tris=tris)
        q.ell((0, -.140, 1.140), (.088, .102, .078), bone="head", k=.02)
        return q
    hs = wig("hairs")      # short: combed back off the brow, a tuft that will not
    for x in (-2, -1, 0, 1, 2):
        hs.tube([(.020 * x, -.225, 1.170), (.028 * x, -.165, 1.232 - .006 * abs(x)), (.030 * x, -.070, 1.205 - .010 * abs(x)), (.032 * x, -.020, 1.150 - .012 * abs(x))], [.018, .032, .032, .003], n=9, k=.012)
    for s in (1, -1):
        hs.tube([(.088 * s, -.115, 1.150), (.102 * s, -.060, 1.110), (.086 * s, -.010, 1.060)], [.034, .032, .003], n=7, k=.012)
        hs.tube([(.040 * s, -.075, 1.140), (.046 * s, -.022, 1.105), (.040 * s, .015, 1.065)], [.036, .030, .003], n=7, k=.012)
    hs.tube([(.012, -.205, 1.195), (.030, -.262, 1.225), (.062, -.296, 1.180)], [.028, .024, .003], n=8, k=.012)
    hl = wig("hairl", 3000)      # long: parted, down both sides of the neck and in front of the shoulders
    for s in (1, -1):
        hl.tube([(.004 * s, -.215, 1.200), (.050 * s, -.225, 1.205), (.098 * s, -.215, 1.150), (.128 * s, -.200, 1.060)], [.022, .030, .028, .003], n=9, k=.012)
        hl.tube([(.006 * s, -.150, 1.215), (.052 * s, -.120, 1.215), (.108 * s, -.085, 1.140)], [.030, .042, .044], n=7, k=.018)
        for i in range(3):
            y = -.150 + i * .045
            hl.tube([(.104 * s, y + .035, 1.140), (.150 * s, y - .005, 1.045), (.168 * s, y - .050, .945), (.150 * s, y - .085, .850 + .022 * i)], [.036, .038, .030, .003], n=10, k=.014, bone="mane2")
        hl.tube([(.040 * s, -.075, 1.160), (.052 * s, -.012, 1.115), (.056 * s, .028, 1.050)], [.044, .040, .004], n=7, k=.014)
    hc = wig("hairc", 3200)      # curly: a cloud with ears coming out of it
    for i in range(46):
        h = 1 - (i + .5) / 46 * 1.25
        an = i * 2.39996
        w = math.sqrt(max(0, 1 - h * h))
        x, y, z = math.cos(an) * w, math.sin(an) * w, h
        if y < -.45 and z < .55:      # it has to see something
            continue
        hc.ell((x * .112, -.132 + y * .108, 1.150 + z * .092), .034 + .007 * ((i * 7) % 3), bone="mane1", k=.006)
    hp = wig("hairp")      # spiky: every which way, mostly up
    for x, y, z, dx, dy, dz, r in [(0, -.215, 1.190, .015, -.060, .120, .036), (.040, -.190, 1.200, .050, -.020, .135, .036), (-.040, -.190, 1.200, -.055, -.015, .125, .036), (0, -.140, 1.215, -.010, .045, .165, .042), (.045, -.115, 1.200, .050, .070, .130, .040), (-.045, -.115, 1.200, -.045, .080, .135, .040),
                                   (0, -.080, 1.185, .010, .120, .100, .042), (.050, -.065, 1.150, .045, .115, .045, .038), (-.050, -.065, 1.150, -.050, .110, .040, .038), (0, -.050, 1.130, 0, .110, .010, .038), (.090, -.100, 1.140, .065, .080, .015, .034), (-.090, -.100, 1.140, -.065, .080, .010, .034)]:
        hp.tube([(x, y, z), (x + dx * .45, y + dy * .30, z + dz * .55), (x + dx, y + dy, z + dz)], [r, r * .72, .002], n=7, k=.010)
    r = Group(W, K, kind="toon.arms", h=.0125, tris=6000, grad=(.60, .86))      # arms: pale at the shoulder, black by the wrist
    for s, n in sides():
        A_, F, H = "arm" + n, "fore" + n, "hand" + n
        r.ell((.225 * s, -.005, .985), (.098, .092, .092), (0, 30 * s, 0), bone=A_, k=.04)
        r.tube([(.235 * s, 0, .955), (.290 * s, .012, .870), (.345 * s, .02, .780)], [.078, .078, .054], n=7, bone=A_, k=.04).ell((.300 * s, -.030, .870), (.052, .048, .070), (0, 30 * s, 0), bone=A_, k=.03)
        r.tube([(.345 * s, .02, .780), (.400 * s, -.002, .665), (.440 * s, -.040, .545)], [.056, .072, .044], n=8, bone=F, k=.03)
        for i in range(6):      # feathering behind the elbow
            u = i / 5
            p = (.345 * s + .085 * u * s, .045 - .045 * u, .785 - .20 * u)
            r.tube([p, (p[0] + .026 * s, p[1] + .050, p[2] + .008), (p[0] + .050 * s, p[1] + .098, p[2] - .035)], [.042, .031, .003], n=6, bone=F, k=.014)
        r.ell((.452 * s, -.060, .495), (.044, .062, .056), (0, -20 * s, 0), bone=H, k=.025)
        for i in range(3):      # four fingers, as a cartoon has: three and a thumb
            y = -.105 + i * .045
            r.tube([(.462 * s, y, .465), (.486 * s, y - .012, .408), (.468 * s, y - .026, .352)], [.027, .024, .018], n=7, bone=H, k=.012)
        r.tube([(.430 * s, -.105, .495), (.408 * s, -.150, .455), (.418 * s, -.168, .410)], [.026, .022, .017], n=6, bone=H, k=.012)
    l = Group(W, K, kind="toon.legs", h=.0125, tris=5200, grad=(.24, .60))      # and legs
    for s, n in sides():
        U, S_, F = "leg" + n, "shin" + n, "foot" + n
        l.tube([(.080 * s, .055, .590), (.115 * s, -.005, .470), (.130 * s, -.075, .365)], [.098, .092, .060], n=8, bone=U, k=.04)
        l.tube([(.130 * s, -.080, .360), (.135 * s, .020, .265), (.135 * s, .100, .175)], [.062, .055, .034], n=8, bone=S_, k=.03)
        l.tube([(.135 * s, .110, .180), (.135 * s, .125, .205)], [.036, .012], n=3, bone=S_, k=.02)
        l.tube([(.135 * s, .102, .165), (.137 * s, .050, .085), (.138 * s, .005, .042)], [.036, .036, .040], n=6, bone=F, k=.02)
        for i in range(3):
            l.tube([(.138 * s + (i - 1) * .030, .0, .040), (.138 * s + (i - 1) * .044, -.060, .036), (.138 * s + (i - 1) * .048, -.098, .022)], [.030, .028, .020], n=5, bone=F, k=.010)
        for i in range(3):
            l.tube([(.165 * s, .03, .50 - i * .05), (.185 * s, .075, .47 - i * .05), (.178 * s, .11, .415 - i * .05)], [.040, .028, .003], n=5, bone=U, k=.014)
    t = Group(W, "#d8bcae", kind="toon.tail", h=.0125, tris=3600, bone="tail1")      # a tail you could hide behind
    t.tube([(0, .13, .605), (0, .22, .575), (0, .34, .465)], [.046, .062, .088], n=8).tube([(0, .34, .465), (0, .42, .36), (0, .475, .27)], [.088, .108, .104], n=7, bone="tail2", k=.03).tube([(0, .475, .27), (0, .56, .155), (0, .70, .085)], [.104, .078, .004], n=9, bone="tail3", k=.03)
    for i in range(10):
        an = i * 2.4
        u = .2 + .07 * i
        p = (math.cos(an) * .062, .24 + u * .30, .53 - u * .34 + math.sin(an) * .062)
        t.tube([p, (p[0] * 1.55, p[1] + .055, p[2] - .035), (p[0] * 1.6, p[1] + .12, p[2] - .105)], [.044, .032, .003], n=6, bone="tail2" if i > 3 else "tail1", k=.014)
    d = Group("#1c1822", kind="shiny.claws", h=.0075, bone="hips", tris=2200)      # nose, lips, claws
    d.ell((0, -.455, 1.070), (.027, .021, .021), bone="snout").tube([(-.046, -.290, 1.036), (-.026, -.400, 1.030), (0, -.436, 1.032), (.026, -.400, 1.030), (.046, -.290, 1.036)], [.004, .006, .006, .006, .004], n=14, bone="snout")
    for s, n in sides():
        for i in range(3):
            y = -.105 + i * .045
            d.tube([(.470 * s, y - .024, .358), (.462 * s, y - .036, .312), (.440 * s, y - .048, .278)], [.0165, .012, .002], n=6, bone="hand" + n)
            d.tube([(.138 * s + (i - 1) * .048, -.094, .026), (.138 * s + (i - 1) * .050, -.128, .022), (.138 * s + (i - 1) * .050, -.150, .004)], [.015, .011, .002], n=5, bone="foot" + n)
        d.tube([(.418 * s, -.166, .416), (.412 * s, -.182, .380), (.396 * s, -.190, .352)], [.015, .011, .002], n=5, bone="hand" + n)
    f = Group("#fffaf0", kind="toon.teeth", h=.0062, bone="snout", tris=900)
    for s in (1, -1):
        f.cap((.024 * s, -.415, 1.040), (.025 * s, -.421, .992), .0095, .0015).cap((.036 * s, -.355, 1.040), (.037 * s, -.358, 1.012), .0080, .0015).cap((.041 * s, -.315, 1.040), (.042 * s, -.317, 1.016), .0075, .0015)
        f.cap((.020 * s, -.392, 1.008), (.021 * s, -.397, 1.044), .0080, .0015, bone="jaw").cap((.028 * s, -.335, 1.012), (.029 * s, -.337, 1.036), .0070, .0015, bone="jaw")
    g = Group("#8c2f3c", kind="toon.mouth", h=.0075, bone="jaw", tris=400).tube([(0, -.245, 1.034), (0, -.380, 1.018)], [.028, .017], n=3)
    e = Group("#ffc23a", kind="glow.eyes", h=.0060, bone="head", tris=400)
    for s in (1, -1):
        q, n = skin(a, (.056 * s, -.16, 1.106), (0, -1, 0))      # on the skin, wherever that is: under it nobody sees them
        c = q - n * .003
        e.ell(tuple(c), (.027, .0125, .0145), (0, -18 * s, math.degrees(math.atan2(n[0], -n[1]))))
        d.ell(tuple(c - n * .0015), (.0350, .0115, .0205), (0, -18 * s, math.degrees(math.atan2(n[0], -n[1]))), bone="head", k=.001)      # lids: dark, or yellow on white is nothing
    p = Group("#8a8a8a", "#6a6a6a", kind="toon.pants", h=.0115, bone="hips", tris=2600)      # what is left of the trousers
    p.ell((0, .06, .635), (.142, .124, .072), k=.03).ell((0, .06, .585), (.140, .122, .072), k=.03)
    for s, n in sides():
        p.tube([(.082 * s, .052, .580), (.112 * s, .0, .485), (.124 * s, -.035, .435)], [.114, .116, .100], n=7, bone="leg" + n, k=.03)
        for i in range(7):
            an = i * TAU / 7
            p.tube([(.120 * s + math.cos(an) * .085, -.030 + math.sin(an) * .075, .450), (.126 * s + math.cos(an) * .092, -.040 + math.sin(an) * .082, .385 + .030 * (i % 2))], [.034, .003], n=4, bone="leg" + n, k=.012)
    build("lycan", [a, j, hs, hl, hc, hp, r, l, t, d, f, g, e, p], B)


if __name__ == "__main__":
    for n in sys.argv[sys.argv.index("--") + 1:]:
        reset()
        globals()[n]()
