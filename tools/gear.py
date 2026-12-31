"""What you wear when the ground is no longer good enough: two long blades, and a box of wire and gas for each hip."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *


def hookblade():
    """held at the origin, pointing up; the edge looks along -y"""
    g = Group("#3a3440", "#211d28", h=.0065, tris=520).cap((0, .004, -.085), (0, -.004, .075), .021, .023, k=.01)
    g.torus((0, -.045, .0), .052, .0085, (0, 90, 0), sq=(1, 1, 1), k=.006)
    m = Group("#c9a24a", "#8a6420", kind="metal", h=.0065, tris=420).box((0, -.004, .092), (.017, .044, .014), r=.010)
    m.cap((0, .0, -.092), (0, .0, -.080), .024, .024, k=.004)
    b = Group("#f0f6ff", "#b4c4dc", kind="metal", h=.0075, tris=760)
    Z0, Z1 = .10, .98

    def steel(p):
        z = np.clip((p[..., 2] - Z0) / (Z1 - Z0), 0, 1)
        tip = p[..., 1] + .030 - (Z1 - p[..., 2]) * .62       # cut off at a slant
        w = .031
        y = np.abs(p[..., 1]) - w
        th = .0062 * (1 - .55 * np.clip((-p[..., 1] + w * .1) / w, 0, 1))
        x = np.abs(p[..., 0]) - th
        e = np.maximum(Z0 - p[..., 2], p[..., 2] - Z1)
        return np.maximum(np.maximum(np.maximum(x, y * .8), e), tip * .8)
    b.add(steel, A(-.02, -.05, Z0 - .02), A(.02, .05, Z1 + .02), k=.001)
    for i in range(7):      # where it is meant to break
        z = Z0 + .10 + i * .105
        b.add(lambda p, z=z: np.maximum(np.abs((p[..., 2] - z) + p[..., 1] * .55) - .0026, .0040 - np.abs(p[..., 0])), A(-.02, -.05, z - .06), A(.02, .05, z + .06), op="s", k=.001)
    build("hookblade", [g, m, b])


def hookbox():
    """for the left hip: +x is away from the leg, +z up, and it points back and down along +y"""
    c = Group("#4a4654", "#2c2834", kind="metal", h=.012, tris=900)
    c.box((.0, .10, .0), (.036, .235, .058), r=.022).box((.0, -.12, .004), (.041, .030, .066), r=.016)
    s = Group("#cfd6e2", "#8a93a6", kind="metal", h=.011, tris=900)
    s.cap((.004, -.10, .098), (.004, .235, .098), .036, .036, k=.004).cap((.004, .235, .098), (.004, .285, .098), .036, .016, k=.02)
    s.torus((.004, -.02, .098), .037, .006, (90, 0, 0), k=.002).torus((.004, .16, .098), .037, .006, (90, 0, 0), k=.002)
    g = Group("#c9a24a", "#8a6420", kind="metal", h=.010, tris=700)
    g.cap((.0, -.150, .010), (.0, -.205, .016), .030, .020, k=.01).cap((.0, -.205, .016), (.0, -.245, .020), .010, .007, k=.004)
    g.lathe((.040, -.02, .0), [(0, -.012), (.040, -.012), (.044, .0), (.040, .012), (0, .012)], e=(0, 90, 0), k=.004)
    for i in range(3):
        g.box((.037, .10 + i * .075, .0), (.004, .010, .044), r=.004)
    build("hookbox", [c, s, g])


if __name__ == "__main__":
    for n in sys.argv[sys.argv.index("--") + 1:]:
        if "=" in n or n.endswith(".png"): continue
        reset()
        globals()[n]()
