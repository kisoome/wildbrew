"""The giants of the walled island: one skeleton, several bodies, all of them smooth as dolls and dressed in old sailcloth."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from characters import build, sides
C, S = lambda a: math.cos(math.radians(a)), lambda a: math.sin(math.radians(a))
O = (0, 0, 0)


def bones():
    B = {"root": (None, O), "hips": ("root", (0, 0, 4.9)), "chest": ("hips", (0, 0, 5.9)), "neck": ("chest", (0, .05, 7.75)), "head": ("neck", (0, -.05, 8.25)), "jaw": ("head", (0, -.35, 8.62))}
    for s, n in sides():
        B["arm" + n] = ("chest", (1.15 * s, .05, 7.35))
        B["fore" + n] = ("arm" + n, (1.72 * s, .10, 5.75))
        B["hand" + n] = ("fore" + n, (2.05 * s, -.10, 4.25))
        B["grip" + n] = ("hand" + n, (2.10 * s, -.18, 3.72))
        B["leg" + n] = ("hips", (.60 * s, 0, 4.75))
        B["shin" + n] = ("leg" + n, (.66 * s, -.05, 2.55))
        B["foot" + n] = ("shin" + n, (.68 * s, .08, .45))
    return B


def giant(name, skin, skin2, belly=.0, arm=1.0, leg=1.0, chest=1.0, head=1.0, hair=None, hair_c=("#6a4630", "#3a2420"), cloth=("#d8c49a", "#9a7a58"), grin=1.0, eye=.17, iris="#5a7a4a", nose=.17, brow=0., hero=False, mouth_w=.52):
    B = bones()
    sk = "toon.skin" if hero else "toon"
    b = Group(skin, skin2, h=.085, grad=(0, 9), kind=sk)
    b.ell((0, .05, 6.95), (1.05 * chest, .68 * chest, .95), bone="chest").ell((0, .02, 6.10), (.80 * chest + belly * .35, .60 + belly * .45, .62), bone="chest", k=.5)
    b.ell((0, .02, 5.55), (.76 + belly * .33, .57 + belly * .42, .60), bone="hips", k=.5)
    b.ell((0, .04, 5.0), (.70 + belly * .25, .50 + belly * .25, .50), bone="hips", k=.4)
    if belly:
        b.ell((0, -.35 * belly, 5.55), (.85 + belly * .3, .55 + belly * .5, .85), bone="hips", k=.4)
    b.cap((0, .10, 7.5), (0, -.02, 8.4), .42 * chest, .38, bone="neck", k=.22)
    for s, n in sides():
        b.ell((1.05 * s * (.9 + .1 * chest), .05, 7.30), (.48 * arm, .46 * arm, .46 * arm), bone="arm" + n, k=.28)
        b.tube([(1.15 * s, .05, 7.25), (1.48 * s, .09, 6.5), (1.72 * s, .10, 5.75)], [.38 * arm, .40 * arm, .27 * arm], n=4, bone="arm" + n, k=.14)
        b.tube([(1.72 * s, .10, 5.75), (1.90 * s, .02, 5.1), (2.05 * s, -.10, 4.30)], [.27 * arm, .33 * arm, .20 * arm], n=4, bone="fore" + n, k=.10)
        b.ell((2.08 * s, -.13, 3.98), (.20, .36, .38), (0, -6 * s, 0), bone="hand" + n, k=.10)
        b.cap((2.02 * s, -.38, 4.10), (1.92 * s, -.66, 3.72), .13, .10, bone="hand" + n, k=.06)
        for i in range(4):
            y = -.40 + i * .18
            b.tube([(2.10 * s, y, 3.74), (2.13 * s, y - .02, 3.45), (2.06 * s, y - .03, 3.14 + abs(i - 1.3) * .07)], [.115, .105, .085], n=3, bone="grip" + n, k=.03)
        b.tube([(.63 * s, .0, 4.15), (.66 * s, -.02, 3.55), (.66 * s, -.05, 2.55)], [.40 * leg, .50 * leg, .34 * leg], n=5, bone="leg" + n, k=.18)
        b.tube([(.66 * s, -.05, 2.55), (.68 * s, .10, 1.7), (.68 * s, .08, .5)], [.34 * leg, .38 * leg, .22 * leg], n=5, bone="shin" + n, k=.10)
        b.ell((.69 * s, -.28, .20), (.33, .74, .21), bone="foot" + n, k=.14).ell((.68 * s, .16, .28), (.27, .30, .28), bone="foot" + n, k=.14)
        for i in range(5):
            b.ell(((.52 + i * .085) * s, -.96 + abs(i - .8) * .045, .14), (.075 + (.03 if i == 0 else 0),) * 3, bone="foot" + n, k=.05)
    # ---- the head has a skin of its own, finer than the rest
    q = head
    H = lambda x, y, z: (x * q, -.05 + (y + .05) * q, 8.25 + (z - 8.25) * q)
    f = Group(skin, None, h=.052 * q, bone="head", kind=sk)
    f.ell(H(0, -.02, 9.22), (.80 * q, .84 * q, .86 * q)).ell(H(0, -.22, 8.72), (.68 * q, .62 * q, .50 * q), k=.25)
    f.ell(H(0, -.90, 9.02), (nose * .8 * q, nose * 1.2 * q, nose * 1.1 * q), k=.10)
    for s in (1, -1):
        f.ell(H(.80 * s, .05, 9.05), (.10 * q, .20 * q, .26 * q), (0, 0, 20 * s), k=.05)
        f.ell(H(.44 * s, -.62, 8.86), (.24 * q, .16 * q, .16 * q), col=lerp_hex(skin, "#e07a62", .45), k=.14)
        f.ell(H(.30 * s, -.76, 9.24), (eye * 1.35 * q, .16 * q, eye * 1.25 * q), op="s", k=.06)
        f.cap(H(.14 * s, -.84, 9.50 - brow * .10), H(.50 * s, -.70, 9.50 + brow * .06), .07 * q, .05 * q, k=.06)
    mz = 8.62
    f.ell(H(0, -.72, mz), (mouth_w * q, .32 * q, .17 * q * (.6 + .4 * grin)), op="s", k=.05)
    if grin > .9:
        for s in (1, -1):
            f.ell(H(.50 * s, -.58, mz + .10), (.17 * q, .24 * q, .11 * q), (0, -30 * s, 0), op="s", k=.05)
    d = Group("#5a1626", None, h=.06 * q, bone="head").ell(H(0, -.44, mz), (.62 * q, .34 * q, .24 * q))
    t = Group("#fff6e2", "#e8d4b0", h=.036 * q)
    n_t = 9
    for i in range(n_t):
        a = (i - (n_t - 1) / 2) / ((n_t - 1) / 2)
        x, y = a * (mouth_w + .02), -.76 + a * a * .24
        up = .10 * a * a * (1 if grin > .9 else -.3)
        t.box(H(x, y, mz + .085 + up), (.062 * q, .05 * q, .085 * q), .03 * q, (0, 0, a * 34), bone="head", k=.004)
        t.box(H(x * .94, y + .02, mz - .085 + up), (.060 * q, .05 * q, .075 * q), .03 * q, (0, 0, a * 34), bone="jaw", k=.004)
    j = Group(skin, None, h=.055 * q, bone="jaw", kind=sk).ell(H(0, -.40, 8.33), (.58 * q, .46 * q, .20 * q)).ell(H(0, -.72, 8.36), (.28 * q, .20 * q, .16 * q), k=.1)
    w = Group("#ffffff", "#f2e6da", h=.040 * q, bone="head")
    i_ = Group(iris, None, h=.026 * q, bone="head", kind="glow.iris" if hero else "toon")
    p = Group("#1a1020", None, h=.020 * q, bone="head")
    for s in (1, -1):
        w.ell(H(.30 * s, -.66, 9.24), (eye * 1.12 * q, .15 * q, eye * 1.08 * q))
        i_.ell(H(.285 * s, -.785, 9.235), (eye * .56 * q, .045 * q, eye * .56 * q))
        if not hero:
            p.ell(H(.282 * s, -.825, 9.235), (eye * .24 * q, .025 * q, eye * .24 * q))
    G = [b, f, d, t, j, w, i_] + ([] if hero else [p])
    hg = Group(hair_c[0], hair_c[1], h=.07 * q, bone="head", kind="toon.hair" if hero else "toon")
    if hair == "bowl":
        hg.ell(H(0, .10, 9.52), (.90 * q, .88 * q, .66 * q))
        hg.ell(H(0, -.95, 9.15), (.72 * q, .50 * q, .42 * q), op="s", k=.06)
        for i in range(9):
            a = -160 + i * 40
            if abs(((a + 90 + 180) % 360) - 180) > 40:
                hg.tube([H(C(a) * .75, .08 + S(a) * .72, 9.6), H(C(a) * .92, .10 + S(a) * .88, 9.1), H(C(a) * .84, .10 + S(a) * .82, 8.75)], [.22 * q, .20 * q, .05 * q], n=4, k=.08)
    elif hair == "long":
        hg.ell(H(0, .14, 9.50), (.88 * q, .84 * q, .68 * q)).ell(H(0, -1.0, 9.05), (.62 * q, .56 * q, .62 * q), op="s", k=.06)
        for i in range(11):
            a = -35 + i * 25
            hg.tube([H(C(a) * .70, .12 + S(a) * .66, 9.7), H(C(a) * .92, .16 + S(a) * .84, 9.0), H(C(a) * .95, .24 + S(a) * .86, 8.2), H(C(a) * .80, .30 + S(a) * .72, 7.55 + (i % 3) * .18)], [.22 * q, .22 * q, .19 * q, .03 * q], n=6, k=.07)
    elif hair == "crest":
        for i in range(7):
            a = -35 + i * 27
            o = H(0, .08 - C(a) * .66, 9.30 + S(a) * .70)
            e = H(0, .10 - C(a) * 1.02, 9.35 + S(a) * 1.16)
            if a > 5:
                hg.cap(o, e, .24 * q, .10 * q, k=.10)
        for i in range(5):   # and a beard to go with it
            hg.tube([H((i - 2) * .22, -.72 + abs(i - 2) * .07, 8.32), H((i - 2) * .22, -.84 + abs(i - 2) * .08, 7.98), H((i - 2) * .15, -.74, 7.60 + abs(i - 2) * .10)], [.15 * q, .14 * q, .03 * q], n=4, bone="jaw", k=.06)
    elif hair == "tuft":
        for i, (x, y) in enumerate(((0, 0), (.16, .1), (-.15, .06))):
            hg.tube([H(x * .5, y, 9.98), H(x * 1.3, y - .1, 10.3), H(x * 2.6, y - .35, 10.38)], [.12 * q, .09 * q, .02 * q], n=4, k=.05)
    elif hair == "wild":
        hg.ell(H(0, .16, 9.52), (.88 * q, .84 * q, .68 * q)).ell(H(0, -1.0, 9.10), (.60 * q, .54 * q, .56 * q), op="s", k=.06)
        for i in range(13):
            a = -48 + i * 23
            l = .5 + .22 * ((i * 7) % 3)
            hg.tube([H(C(a) * .68, .14 + S(a) * .64, 9.75), H(C(a) * 1.0, .20 + S(a) * .92, 9.2), H(C(a) * 1.05, .34 + S(a) * .95, 9.0 - l), H(C(a) * 1.02, .42 + S(a) * .9, 8.55 - l)], [.24 * q, .24 * q, .17 * q, .02 * q], n=6, k=.06)
        for x, l in ((-.42, .42), (-.12, .30), (.26, .46)):
            hg.tube([H(x * .8, -.35, 10.0), H(x * 1.2, -.86, 9.75), H(x * 1.5, -.90, 9.75 - l)], [.20 * q, .14 * q, .02 * q], n=5, k=.05)
    if hair:
        G.append(hg)
    c = Group(cloth[0], cloth[1], h=.085, kind="toon.cloth" if hero else "toon")
    # baggy shorts: each leg of them belongs to the thigh inside it, so that nothing can come through however it kicks
    c.ell((0, .04, 5.0), (1.00 + belly * .30, .76 + belly * .28, .74), bone="hips")
    if belly:
        c.ell((0, -.35 * belly, 5.30), (.90 + belly * .30, .60 + belly * .50, .52), bone="hips", k=.3)
    c.ell((0, .0, 6.25 + belly * .1), (2.4, 2.4, .66), bone="hips", op="s", k=.06)
    for s, n in sides():
        T = .60 * leg
        c.ell((.60 * s, .02, 4.72), (T + .17, T + .17, .62), bone="leg" + n, k=.24)
        c.lathe((.645 * s, .0, 0), [(T + .24, 2.95), (T + .20, 3.5), (T + .17, 4.1), (T + .13, 4.75)], folds=7, amp=.09, bone="leg" + n, k=.16)
    c.ell((0, .02, 5.50), (.95 + belly * .34, .77 + belly * .32, .15), bone="hips", col=cloth[1], k=.05)
    G.append(c)
    if hero:
        r = Group("#8a3428", "#5a2028", h=.06, kind="toon.sinew")       # bare sinew, where the skin is thin
        for s, n in sides():
            for i in range(3):
                r.tube([(s * (.18 + i * .20), -.60 + i * .05, 6.5 - i * .1), (s * (.42 + i * .2), -.62 + i * .08, 7.0), (s * (.85 + i * .08), -.34 + i * .1, 7.35)], [.03, .09, .03], n=5, bone="chest", k=.02)
            r.tube([(1.40 * s, -.30, 7.0), (1.62 * s, -.32, 6.4), (1.74 * s, -.20, 5.8)], [.03, .11, .03], n=5, bone="arm" + n)
            r.tube([(.50 * s, -.56, 4.2), (.62 * s, -.58, 3.5), (.66 * s, -.40, 2.8)], [.03, .11, .03], n=5, bone="leg" + n)
            r.tube([H(.30 * s, -.80, 9.0), H(.50 * s, -.72, 8.82), H(.58 * s, -.50, 8.55)], [.02, .06, .02], n=5, bone="head")
        G.append(r)
    build(name, G, B, 5200, 700)


def lerp_hex(a, b, t):
    x = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    y = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02x%02x%02x" % tuple(int(u + (v - u) * t) for u, v in zip(x, y))


ALL = {
    "giant_a": dict(skin="#f2b896", skin2="#c98468", belly=.85, arm=.92, leg=.95, head=1.12, hair="bowl", grin=1.0, eye=.19, iris="#6a8a5a"),
    "giant_b": dict(skin="#e8ac8a", skin2="#b87460", arm=.78, leg=.80, chest=.84, head=1.0, hair="long", hair_c=("#d8b070", "#8a6440"), cloth=("#8aa0a8", "#566a80"), grin=.4, eye=.21, iris="#4a6a9a", nose=.13, mouth_w=.40),
    "giant_c": dict(skin="#d89a78", skin2="#a0604c", arm=1.28, leg=1.12, chest=1.18, head=.98, hair="crest", hair_c=("#a8442c", "#5a2024"), cloth=("#a8664a", "#6a3c38"), grin=.5, eye=.14, iris="#c89a3a", brow=-1.0, nose=.21),
    "giant_d": dict(skin="#f8c8a8", skin2="#d09078", belly=.55, arm=.95, leg=.85, chest=.90, head=1.42, hair="tuft", cloth=("#e0d2b0", "#a88a6a"), grin=1.0, eye=.22, iris="#7a5a8a", nose=.12),
    "giant_hero": dict(skin="#d8a080", skin2="#96503f", arm=1.16, leg=1.06, chest=1.12, head=.94, hair="wild", hair_c=("#5a4038", "#2c1c20"), cloth=("#4a5c6a", "#2c3448"), grin=.5, eye=.15, iris="#7affc8", brow=-1.0, hero=True),
}
if __name__ == "__main__":
    for n in sys.argv[sys.argv.index("--") + 1:] or ALL:
        giant(n, **ALL[n])
