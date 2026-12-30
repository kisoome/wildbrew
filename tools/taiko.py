"""A drum with a red coat, what you hit it with, and what comes out of it."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
TAU = math.tau


def _on(r, a, y):
    return (math.cos(a) * r, y, math.sin(a) * r)


def taiko():
    """one unit across the skin, lying on its side: the skin you play looks out along -y. The origin is its middle"""
    L = .50
    w = Group("#c8281f", "#7c1016", kind="shiny", h=.018, tris=2600)
    w.lathe((0, 0, 0), [(.0, -L), (.485, -L), (.560, -L * .66), (.610, -L * .3), (.622, 0), (.610, L * .3), (.560, L * .66), (.485, L), (.0, L)], e=(90, 0, 0), k=.01)
    s = Group("#fff3d8", "#ecd2a2", h=.016, tris=2200)
    for q in (-1, 1):
        s.lathe((0, q * L, 0), [(.0, -.030), (.470, -.030), (.520, -.012), (.528, .045), (.500, .060), (.0, .060)], e=(90 * q, 0, 0), k=.01)
    n = Group("#e9b83c", "#a8741c", kind="metal", h=.012, tris=2600)
    for q in (-1, 1):
        for i in range(22):
            n.ell(_on(.541, i * TAU / 22, q * (L - .075)), (.026, .026, .026), k=.001)
    for q in (-1, 1):      # rings to carry it by
        n.torus((q * .655, 0, -.03), .085, .017, (0, 90, 0), k=.001).ell((q * .622, 0, .055), (.035, .05, .035), k=.01)
    m = Group("#c8281f", "#a81c1c", h=.0085, tris=1500)      # three commas chasing each other
    for i in range(3):
        a = i * TAU / 3 + .5
        P = [_on(.150 - .0 * k, a, 0) for k in (0,)]
        P += [_on(.150 + .085 * u, a + 1.75 * u, 0) for u in (.33, .66, 1.)]
        m.tube([(p[0], -L - .030, p[2]) for p in P], [.070, .056, .034, .006], n=9, k=.004)
    build("taiko", [w, s, n, m])


def bachi():
    """a stick. Held at the origin, pointing up"""
    a = Group("#f2dcae", "#d2a868", h=.0055, tris=420).cap((0, 0, -.075), (0, 0, .285), .0205, .0185)
    r = Group("#d8322a", h=.0055, tris=260).cap((0, 0, -.040), (0, 0, .030), .0245, .0245)
    build("bachi", [a, r])


def beats():
    """one note, the size of a button: red ones are the skin, blue ones are the rim, and gold is for showing off"""
    for n, c, c2 in (("red", "#f2452e", "#c41f24"), ("blue", "#4cc4d8", "#1f86b4"), ("gold", "#ffd040", "#f08a1c")):
        reset()
        a = Group("#fff6e2", "#f2dcb4", h=.045, tris=360).lathe((0, 0, 0), [(.0, -.13), (.42, -.13), (.5, -.05), (.5, .05), (.42, .13), (.0, .13)], e=(90, 0, 0), k=.03)
        b = Group(c, c2, kind="shiny", h=.040, tris=420).ell((0, -.10, 0), (.36, .13, .36)).ell((0, .10, 0), (.36, .13, .36))
        build("beat_" + n, [a, b])


if __name__ == "__main__":
    for n in sys.argv[sys.argv.index("--") + 1:]:
        if "=" in n or n.endswith(".png"): continue
        reset()
        globals()[n]()
