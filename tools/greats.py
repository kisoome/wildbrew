"""The two that have to look the part: a dragon with a spine, and the king of the storm.
Dragon after bats and big lizards (wing = arm, forearm, four long fingers with skin between), king after the old bronzes."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

sides = lambda: ((1, "L"), (-1, "R"))
C = lambda a: math.cos(math.radians(a))
S = lambda a: math.sin(math.radians(a))


def lerp(a, b, t):
    return A(*a) * (1 - t) + A(*b) * t


# ---------------------------------------------------------------- the dragon
SP = [(0, 4.55, 1.62, "tail6"), (0, 3.95, 1.42, "tail5"), (0, 3.35, 1.30, "tail4"), (0, 2.75, 1.26, "tail3"), (0, 2.15, 1.28, "tail2"), (0, 1.55, 1.36, "tail1"), (0, .95, 1.48, "body"), (0, .30, 1.60, "body"), (0, -.40, 1.70, "chest"),
      (0, -.95, 1.86, "neck1"), (0, -1.32, 2.12, "neck2"), (0, -1.56, 2.45, "neck3"), (0, -1.74, 2.78, "neck4"), (0, -2.0, 3.02, "head")]
RAD = [.02, .07, .115, .16, .21, .275, .37, .46, .52, .38, .285, .235, .205, .19]
WR, EL, SH = (2.25, -1.05, 2.62), (1.20, .02, 2.30), (.36, -.55, 2.02)
TIP = [(5.75, .10, 2.55), (5.00, 1.62, 2.38), (3.70, 2.50, 2.22), (2.20, 2.72, 2.06)]


def spar(i, v):
    """along a finger: out of the wrist, then bending back"""
    a, b = A(*WR), A(*TIP[i])
    m = (a + b) / 2 + A(.22 - .05 * i, -.42 + .06 * i, .16)
    return a * (1 - v) ** 2 + m * 2 * v * (1 - v) + b * v * v


def dragon():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, .45, 1.55)), "chest": ("body", (0, -.15, 1.66)),
         "neck1": ("chest", (0, -.78, 1.80)), "neck2": ("neck1", (0, -1.18, 2.02)), "neck3": ("neck2", (0, -1.46, 2.32)), "neck4": ("neck3", (0, -1.66, 2.64)), "head": ("neck4", (0, -1.88, 2.94)), "jaw": ("head", (0, -2.02, 2.90))}
    p = "body"
    for i, y in enumerate((1.05, 1.75, 2.40, 3.02, 3.62, 4.20)):
        B[f"tail{i + 1}"] = (p, (0, y, [1.46, 1.33, 1.27, 1.28, 1.35, 1.50][i]))
        p = f"tail{i + 1}"
    mir = lambda q, s: (q[0] * s, q[1], q[2])
    for s, n in sides():
        B["wing" + n] = ("chest", mir(SH, s))
        B["arm" + n] = ("wing" + n, mir(EL, s))
        B["hand" + n] = ("arm" + n, mir(WR, s))
        for i in range(4):
            B[f"f{i}{n}"] = ("hand" + n, mir(spar(i, .03), s))
            B[f"t{i}{n}"] = (f"f{i}{n}", mir(spar(i, .5), s))
        B["fleg" + n] = ("chest", (.40 * s, -.48, 1.42))
        B["fshin" + n] = ("fleg" + n, (.58 * s, -.22, .88))
        B["ffoot" + n] = ("fshin" + n, (.60 * s, -.52, .30))
        B["leg" + n] = ("body", (.34 * s, .72, 1.42))
        B["shin" + n] = ("leg" + n, (.60 * s, .42, .86))
        B["foot" + n] = ("shin" + n, (.60 * s, .92, .40))
    names = list(B)
    b = Group("#d23a2a", "#6e1734", h=.040, grad=(.2, 2.9), tris=15000)
    pts = [q[:3] for q in SP]
    fine = spline(pts, 52)
    rr = np.interp(np.linspace(0, 1, 53), np.linspace(0, 1, len(RAD)), RAD)
    for i in range(52):
        bn = SP[min(int((i + .5) / 4 + .5), len(SP) - 1)][3]
        b.tube([fine[i], fine[i + 1]], [rr[i], rr[i + 1]], n=1, bone=bn, k=.10 * min(1, rr[i] / .2))
    b.ell((0, -.42, 1.58), (.50, .66, .56), bone="chest", k=.22).ell((0, -.80, 1.60), (.25, .34, .42), (-25, 0, 0), bone="chest", k=.2)          # a keel, to hang flight muscle on
    b.ell((0, .72, 1.48), (.42, .50, .40), bone="body", k=.2)
    # head: a long wedge with brows
    b.ell((0, -2.02, 3.06), (.215, .30, .185), (12, 0, 0), bone="head", k=.10)
    b.tube([(0, -2.12, 3.06), (0, -2.45, 2.985), (0, -2.78, 2.93), (0, -2.93, 2.91)], [.185, .135, .115, .095], n=8, bone="head", k=.07, flat=(.86, 1, 1.18))
    b.tube([(0, -2.02, 2.90), (0, -2.38, 2.80), (0, -2.70, 2.785), (0, -2.86, 2.80)], [.135, .095, .075, .055], n=8, bone="jaw", k=.012, flat=(.80, 1, 1.15))
    for s, n in sides():
        b.tube([(.10 * s, -2.42, 3.10), (.185 * s, -2.20, 3.175), (.20 * s, -1.96, 3.21)], [.035, .062, .05], n=6, bone="head", k=.05)      # brow
        b.ell((.17 * s, -2.02, 2.96), (.085, .19, .11), bone="head", k=.06)                                                             # cheek
        b.ell((.062 * s, -2.90, 2.99), (.040, .055, .036), bone="head", k=.035).ell((.075 * s, -2.945, 3.0), (.016, .02, .013), bone="head", op="s", k=.01)
        # front leg, folded elbow, hand
        b.ell((.36 * s, -.45, 1.50), (.22, .30, .32), bone="chest", k=.14).cap((.42 * s, -.46, 1.36), (.58 * s, -.22, .88), .20, .125, bone="fleg" + n, k=.1)
        b.cap((.58 * s, -.22, .88), (.60 * s, -.52, .32), .125, .085, bone="fshin" + n, k=.05).ell((.585 * s, -.27, .76), (.11, .13, .20), bone="fshin" + n, k=.06)
        b.ell((.60 * s, -.60, .22), (.13, .17, .085), bone="ffoot" + n, k=.07)
        # hind leg: thigh, shin, long foot
        b.ell((.38 * s, .66, 1.32), (.25, .40, .42), (25, 0, 0), bone="leg" + n, k=.14).cap((.48 * s, .56, 1.14), (.60 * s, .42, .86), .24, .15, bone="leg" + n, k=.1)
        b.cap((.60 * s, .42, .86), (.60 * s, .92, .42), .15, .085, bone="shin" + n, k=.05).cap((.60 * s, .92, .42), (.60 * s, .62, .18), .085, .075, bone="foot" + n, k=.05).ell((.60 * s, .52, .14), (.13, .19, .08), bone="foot" + n, k=.07)
        for dx in (-.10, 0, .10):
            b.cap((.60 * s + dx * .7, -.68, .20), (.60 * s + dx * 1.35, -.86, .13), .055, .042, bone="ffoot" + n, k=.03).cap((.60 * s + dx * .7, .42, .13), (.60 * s + dx * 1.35, .22, .09), .058, .045, bone="foot" + n, k=.03)
        # wing arm
        b.ell((.36 * s, -.45, 1.94), (.26, .34, .24), bone="chest", k=.16)
        b.tube([mir(SH, s), tuple(lerp(mir(SH, s), mir(EL, s), .45) + A(0, 0, .05)), mir(EL, s)], [.20, .15, .095], n=6, bone="wing" + n, k=.10)
        b.tube([mir(EL, s), tuple(lerp(mir(EL, s), mir(WR, s), .4) + A(0, 0, .03)), mir(WR, s)], [.10, .095, .065], n=6, bone="arm" + n, k=.04)
        b.ell(mir(WR, s), (.10, .10, .08), bone="hand" + n, k=.04)
    f = Group("#8e2036", "#6e1734", h=.026, tris=3600)
    for s, n in sides():
        for i in range(4):
            q = [mir(spar(i, v), s) for v in np.linspace(0, 1, 11)]
            r = np.linspace(.056, .010, 11)
            for j in range(10):
                f.tube([q[j], q[j + 1]], [r[j], r[j + 1]], n=1, bone=(f"f{i}{n}" if j < 5 else f"t{i}{n}"), k=.012)
    be = Group("#ffd48a", "#e0863c", h=.032, tris=5200)          # belly plates, throat to tail
    U = spline(pts, 200)
    for i in range(30):
        t = 1 - (i + 1.3) / 34.5 * .80
        q = U[int(t * 200)]
        d = U[min(200, int(t * 200) + 2)] - U[max(0, int(t * 200) - 2)]
        d /= np.linalg.norm(d)
        r = float(np.interp(t, np.linspace(0, 1, len(RAD)), RAD))
        bulge = .14 * math.exp(-((q[1] + .55) / .5) ** 2)
        dn = np.cross(A(1, 0, 0), d)
        dn = dn if dn[2] < 0 else -dn
        c = q + dn * (r * .86 + bulge)
        be.ell(tuple(c), (r * .74 + .015, .085 + r * .13, r * .36), (math.degrees(math.atan2(d[2], -d[1])) * -1, 0, 0), bone=SP[min(int(t * 13 + .5), 13)][3], k=.012)
    h = Group("#ffe9c4", "#7a4a48", h=.022, tris=6500)
    for s, n in sides():
        h.tube([(.13 * s, -1.96, 3.18), (.24 * s, -1.68, 3.33), (.30 * s, -1.34, 3.36), (.25 * s, -1.02, 3.52)], [.070, .058, .038, .005], n=12, bone="head")                                             # swept back, tips up
        h.tube([(.20 * s, -1.92, 3.02), (.33 * s, -1.70, 3.06), (.40 * s, -1.50, 3.16)], [.045, .032, .004], n=8, bone="head")
        h.tube([(.17 * s, -1.98, 2.86), (.27 * s, -1.80, 2.80), (.32 * s, -1.62, 2.82)], [.036, .026, .004], n=7, bone="head")
        for i in range(7):       # teeth, uneven
            y = -2.30 - i * .088
            w = .108 - .009 * i
            L = [.075, .055, .10, .06, .075, .05, .11][i]
            h.cap((w * s, y, 2.905 - i * .003), (w * s * 1.02, y - .012, 2.905 - L), .019, .003, bone="head")
            if i % 2 == 0:
                h.cap((w * .86 * s, y - .04, 2.84), (w * .92 * s, y - .045, 2.84 + L * .8), .016, .003, bone="jaw")
        for dx in (-.10, 0, .10):
            h.tube([(.60 * s + dx * 1.35, -.85, .14), (.60 * s + dx * 1.5, -.96, .12), (.60 * s + dx * 1.55, -1.02, .04)], [.036, .026, .003], n=5, bone="ffoot" + n)
            h.tube([(.60 * s + dx * 1.35, .23, .10), (.60 * s + dx * 1.5, .11, .09), (.60 * s + dx * 1.55, .05, .02)], [.040, .028, .003], n=5, bone="foot" + n)
        h.tube([mir(WR, s), (WR[0] * s + .05 * s, WR[1] - .17, WR[2] + .06), (WR[0] * s - .02 * s, WR[1] - .30, WR[2] - .02)], [.045, .033, .004], n=6, bone="hand" + n)
    for i in range(26):          # the ridge
        t = .035 + i / 25 * .90
        q = U[int(t * 200)]
        r = float(np.interp(t, np.linspace(0, 1, len(RAD)), RAD))
        d = U[min(200, int(t * 200) + 2)] - U[max(0, int(t * 200) - 2)]
        d /= np.linalg.norm(d)
        up = np.cross(d, A(1, 0, 0))
        up = up if up[2] > 0 else -up
        z = (.10 + .30 * r) * (1.0 if i % 2 else .74)
        a = q + up * (r * .86)
        h.tube([tuple(a), tuple(a + up * z * .6 - d * z * .35), tuple(a + up * z - d * z * 1.0)], [z * .34, z * .20, .004], n=4, bone=SP[min(int(t * 13 + .5), 13)][3], flat=(1.7, 1, 1))
    e = Group("#fff6a0", "#ffb020", kind="glow", h=.014, bone="head")
    pu = Group("#1c0810", h=.010, bone="head")
    for s in (1, -1):
        q, n = skin(b, (0, -2.24, 3.075), (s, 0, 0))      # on the skin, wherever that is: under it nobody sees them
        yaw = math.degrees(math.atan2(n[1] * s, abs(n[0])))
        c = q - n * .010
        e.ell(tuple(c), (.040, .092, .058), (18, 0, yaw))
        pu.ell(tuple(c + n * .032), (.016, .022, .050), (0, 0, yaw))
    reset()
    build("dragon", [b, f, be, h, e, pu], B, extra=[skin_of(s, n, names) for s, n in sides()] + [fan(names)])


def sheet(name, V, W, col, nu, nv, names, th=.012, kind="toon"):
    """grid(s) of points -> a closed, very thin sheet"""
    V, W, col = np.array(V, np.float32), np.array(W, np.float32), np.array(col, np.float32)
    P = V.reshape(-1, nu, nv, 3)
    F, NN = [], []
    for g in range(len(P)):
        o = g * nu * nv
        du, dv = np.gradient(P[g], axis=0), np.gradient(P[g], axis=1)
        nn = np.cross(du, dv)
        nn /= np.linalg.norm(nn, axis=-1, keepdims=True) + 1e-6
        NN.append(nn.reshape(-1, 3))
        for i in range(nu - 1):
            for j in range(nv - 1):
                F.append((o + i * nv + j, o + (i + 1) * nv + j, o + (i + 1) * nv + j + 1, o + i * nv + j + 1))
    NN = np.vstack(NN)
    n0 = len(V)
    top, bot = V + NN * th, V - NN * th
    F2 = F + [tuple(n0 + q for q in f[::-1]) for f in F]
    return to_object(name, np.vstack([top, bot]), np.array(F2), np.vstack([col, col * .72]), np.vstack([W, W]), names, kind)


def skin_of(s, n, names):
    ix = {b: i for i, b in enumerate(names)}
    nu, nv = 13, 15
    V, W, K = [], [], []
    hot, deep, edge = lin("#ff9a3a"), lin("#c43a2c"), lin("#7a1c36")

    def put(p, w, c):
        V.append((p[0] * s, p[1], p[2]))
        r = np.zeros(len(names), np.float32)
        for b, x in w:
            r[ix[b]] += x
        W.append(r / max(r.sum(), 1e-6))
        K.append(c)

    def shade(u, v):
        m = math.sin(u * math.pi) ** .8
        c = deep * (1 - m * v) + hot * (m * v)
        return c * (1 - .55 * max(0, v - .82) / .18) + edge * (.55 * max(0, v - .82) / .18)

    fing = lambda i, v, k: [(f"f{i}{n}", k * (1 - np.clip((v - .32) / .36, 0, 1))), (f"t{i}{n}", k * np.clip((v - .32) / .36, 0, 1))]
    for i in range(3):
        for a in range(nu):
            u = a / (nu - 1)
            for c in range(nv):
                v = c / (nv - 1)
                q = v * (1 - .27 * math.sin(u * math.pi))
                p = spar(i, q) * (1 - u) + spar(i + 1, q) * u - A(0, 0, .16 * math.sin(u * math.pi) * math.sin(q * 2.4))
                put(p, fing(i, q, 1 - u) + fing(i + 1, q, u), shade(u, v))
    hip = A(.34, 1.05, 1.62)
    for a in range(nu):           # last finger to the flank
        u = a / (nu - 1)
        lead = lerp(WR, EL, u / .55) if u < .55 else lerp(EL, SH, (u - .55) / .45)
        lb = [("hand" + n, max(0, 1 - u / .3)), ("arm" + n, max(0, 1 - abs(u - .4) / .3)), ("wing" + n, max(0, min(1, (u - .5) / .3)))]
        tr = A(*TIP[3]) * (1 - u) + hip * u
        for c in range(nv):
            v = c / (nv - 1)
            q = v * (1 - .24 * math.sin(u * math.pi))
            st = lead * (1 - q) + tr * q
            cv = spar(3, q)
            p = st + (cv - lerp(WR, TIP[3], q)) * (1 - u) - A(0, 0, .20 * math.sin(u * math.pi) * math.sin(q * math.pi * .8))
            tb = fing(3, q, 1 - u) + [("chest" , u * (1 - q)), ("body", u * q)]
            put(p, [(b, x * (1 - q)) for b, x in lb] + [(b, x * q) for b, x in tb], shade(u, v))
    for a in range(nu):           # and the bit in front of the elbow
        u = a / (nu - 1)
        fr = lerp(SH, WR, u) + A(0, -.16 * math.sin(u * math.pi), .02)
        bk = lerp(SH, EL, u / .45) if u < .45 else lerp(EL, WR, (u - .45) / .55)
        for c in range(nv):
            v = c / (nv - 1)
            p = fr * (1 - v) + bk * v
            put(p, [("wing" + n, max(0, 1 - u * 1.4)), ("arm" + n, max(0, 1 - abs(u - .7) / .4)), ("hand" + n, max(0, u - .75) * 2)], deep)
    return sheet("skin" + n, V, W, K, nu, nv, names, kind="skin")


def fan(names):
    """the leaf on the end of the tail"""
    ix = {b: i for i, b in enumerate(names)}
    nu, nv = 9, 15
    V, W, K = [], [], []
    for a in range(nu):
        u = a / (nu - 1) * 2 - 1
        for c in range(nv):
            v = c / (nv - 1)
            w = .30 * math.sin(v ** .75 * math.pi) ** .9
            V.append((u * w, 4.02 + v * .86 - abs(u) * .12 * (1 - v), 1.45 + v * .30 + .05 * abs(u)))
            r = np.zeros(len(names), np.float32)
            r[ix["tail6"]] = 1
            W.append(r)
            K.append(lin("#ff9a3a") * (1 - abs(u)) + lin("#a02a34") * abs(u))
    return sheet("fan", V, W, K, nu, nv, names, .02)


# ---------------------------------------------------------------- the king of the storm
def stormking():
    B = {"root": (None, (0, 0, 0)), "chest": ("root", (0, 0, 1.2)), "head": ("chest", (0, -.12, 3.30)), "armR": ("chest", (-1.22, .02, 2.84)), "foreR": ("armR", (-2.26, .02, 2.84)), "armL": ("chest", (1.22, .02, 2.84)), "foreL": ("armL", (1.84, -.05, 1.94))}
    b = Group("#ffffff", "#8fa6ff", h=.046, tris=26000)
    # trunk: rib cage, waist, hips
    b.ell((0, .06, 2.30), (.90, .56, .86), bone="chest").ell((0, .06, 1.35), (.66, .44, .70), bone="chest", k=.25).ell((0, .08, .55), (.74, .50, .60), bone="chest", k=.25)
    b.cap((0, .02, 2.95), (0, -.12, 3.45), .30, .27, bone="chest", k=.12)
    for s, n in sides():
        b.ell((.40 * s, -.40, 2.55), (.45, .20, .32), (0, 12 * s, 14 * s), bone="chest", k=.07)                                  # chest
        b.ell((.76 * s, .14, 2.12), (.24, .32, .62), (0, -14 * s, 0), bone="chest", k=.20)                                      # back muscle seen from in front
        b.tube([(.10 * s, .10, 3.34), (.50 * s, .10, 3.12), (1.08 * s, .06, 2.98)], [.20, .24, .20], n=6, bone="chest", k=.12)          # neck to shoulder
        b.cap((.05 * s, -.34, 2.95), (.95 * s, -.18, 3.02), .055, .06, bone="chest", k=.06)                                      # collar bone
        b.cap((.10 * s, -.30, 3.05), (.20 * s, -.06, 3.50), .07, .08, bone="chest", k=.06)
        for i, (z, w) in enumerate(((1.92, .20), (1.62, .19), (1.33, .18), (1.02, .17))):
            b.ell((.165 * s, -.40 + .03 * abs(i - 1), z), (w, .10, .150), bone="chest", k=.075)
        for i in range(4):
            b.ell((.62 * s, -.24 + .05 * i, 2.04 - i * .19), (.12, .17, .10), (0, 30 * s, 25 * s), bone="chest", k=.10)       # the ribs' side
        b.ell((1.24 * s, .02, 2.86), (.38, .40, .42), bone="arm" + n, k=.10)                                                    # shoulder
    b.ell((-1.72, -.06, 2.92), (.40, .25, .24), bone="armR", k=.06).ell((-1.74, .10, 2.72), (.42, .22, .21), bone="armR", k=.06).cap((-1.3, .02, 2.84), (-2.26, .02, 2.84), .25, .20, bone="armR", k=.08)
    b.tube([(-2.26, .02, 2.84), (-2.55, 0, 2.86), (-2.95, -.02, 2.84), (-3.28, -.02, 2.84)], [.20, .245, .17, .13], n=8, bone="foreR", k=.05)
    b.ell((-3.50, -.02, 2.86), (.20, .15, .19), bone="foreR", k=.05)
    b.cap((1.3, .02, 2.76), (1.84, -.05, 1.94), .27, .20, bone="armL", k=.08).ell((1.54, -.14, 2.42), (.24, .22, .36), (0, -33, 0), bone="armL", k=.06)
    b.tube([(1.84, -.05, 1.94), (1.96, -.30, 1.80), (2.10, -.68, 1.62), (2.18, -.96, 1.52)], [.20, .24, .17, .13], n=8, bone="foreL", k=.05).ell((2.23, -1.16, 1.47), (.15, .20, .17), bone="foreL", k=.05)
    for i in range(4):           # hands with fingers: one round a bolt, one open to the ground
        x = -3.42 - i * .095
        b.tube([(x, -.10, 3.00), (x, -.25, 2.94), (x, -.24, 2.78), (x, -.10, 2.76)], [.052, .050, .048, .042], n=7, bone="foreR", k=.012)
        o = (i - 1.5) * .085
        b.tube([(2.24 + o * .9, -1.28, 1.50), (2.28 + o * 1.5, -1.46, 1.46), (2.29 + o * 1.7, -1.60, 1.34)], [.050, .044, .030], n=6, bone="foreL", k=.012)
    b.tube([(-3.42, -.10, 2.72), (-3.52, -.26, 2.70), (-3.66, -.30, 2.82)], [.062, .055, .045], n=5, bone="foreR", k=.02).tube([(2.12, -1.10, 1.44), (1.98, -1.26, 1.36), (1.95, -1.38, 1.30)], [.06, .05, .034], n=5, bone="foreL", k=.03)
    # head
    H = dict(bone="head")
    b.ell((0, -.16, 3.98), (.325, .40, .37), k=.05, **H).ell((0, -.34, 3.68), (.235, .24, .25), k=.12, **H)
    b.tube([(-.27, -.44, 4.02), (-.12, -.555, 4.00), (0, -.555, 3.985), (.12, -.555, 4.00), (.27, -.44, 4.02)], [.050, .062, .050, .062, .050], n=12, k=.045, **H)         # a brow to frown with
    b.tube([(0, -.555, 3.99), (0, -.625, 3.86), (0, -.665, 3.775)], [.040, .046, .062], n=6, k=.035, **H).ell((.05, -.60, 3.765), (.040, .05, .035), k=.02, **H).ell((-.05, -.60, 3.765), (.040, .05, .035), k=.02, **H)
    for s in (1, -1):
        b.ell((.135 * s, -.575, 3.900), (.085, .075, .050), (0, 8 * s, 0), op="s", k=.03, **H)
        b.ell((.205 * s, -.445, 3.80), (.10, .09, .065), (0, 20 * s, 0), k=.05, **H).ell((.33 * s, -.14, 3.88), (.05, .09, .11), k=.03, **H)
    b.tube([(-.085, -.575, 3.605), (0, -.600, 3.600), (.085, -.575, 3.605)], [.022, .030, .022], n=6, k=.02, **H)
    # hair and beard: long locks that turn over at the end, thrown back by his own wind
    h = Group("#ffffff", "#b8c8ff", h=.036, tris=26000, bone="head")
    rng = random.Random(4)
    for lay, (n_, len_, w0, y0) in enumerate(((11, 1.15, .30, -.36), (9, .92, .25, -.47), (7, .66, .19, -.55))):
        for i in range(n_):
            u = i / (n_ - 1) * 2 - 1
            x0, L = u * w0, len_ * (1 - .42 * u * u) * rng.uniform(.9, 1.08)
            c = (1 if i % 2 else -1) * .055
            y1 = y0 + .20 * u * u
            h.tube([(x0, y1, 3.62 + .16 * abs(u)), (x0 * 1.35 + c, y1 - .15, 3.40 + .10 * abs(u)), (x0 * 1.30 - c, y1 - .17, 3.52 - L * .62), (x0 * .95 + c * 1.4, y1 - .10, 3.50 - L * .92), (x0 * .80 + c * 3.0, y1 - .13, 3.50 - L)], [.075, .098, .085, .050, .008], n=16, k=.022)
    for s in (1, -1):            # moustache
        h.tube([(.02 * s, -.650, 3.690), (.13 * s, -.660, 3.655), (.25 * s, -.600, 3.540), (.33 * s, -.565, 3.40), (.41 * s, -.575, 3.36)], [.050, .062, .052, .032, .006], n=14, k=.015)
        h.tube([(.10 * s, -.590, 4.045), (.21 * s, -.560, 4.085), (.34 * s, -.440, 4.075)], [.030, .038, .006], n=7, k=.01)          # eyebrows
    h.ell((0, -.06, 4.10), (.375, .42, .32), k=.05)
    for lay, (n_, el, L, sp) in enumerate(((13, 8, 1.25, 118), (13, 32, 1.15, 128), (13, 58, 1.0, 158))):
        for i in range(n_):
            a = -sp + i * sp * 2 / (n_ - 1)          # 0 = straight back
            sx, sy = S(a), C(a)
            r0, zz = .36 * C(el * .8), 4.06 + .34 * S(el)
            q = rng.uniform(-.10, .10)
            w = .10 * (1 if i % 2 else -1)
            h.tube([(sx * r0, -.06 + sy * r0, zz), (sx * (r0 + .15), .05 + max(sy, -.45) * (r0 + .16), zz + .05 - .01 * lay), (sx * (r0 + .32) + w * .7, .26 + max(sy, -.1) * (r0 + .30), zz - .24 * L + q), (sx * (r0 + .46) - w * .6, .46 + sy * (r0 + .40), zz - .72 * L + q), (sx * (r0 + .66) + w, .74 + sy * (r0 + .50), zz - .98 * L + q)], [.085, .105, .105, .070, .008], n=16, k=.028)
    # cloth: over the left shoulder, across, and out behind
    d = Group("#eaf0ff", "#6f8cf0", h=.050, tris=16000, bone="chest")
    for i in range(11):
        o = i * .095
        d.tube([(1.02 - o * 1.1, .42, 3.02 - o * .1), (.86 - o * .95, .02, 3.30 - o * .26), (.62 - o * .75, -.44, 2.86 - o * .55), (.10 - o * .55, -.62, 2.10 - o * .62), (-.55 - o * .25, -.42, 1.42 - o * .62), (-.80 - o * .02, .05, 1.10 - o * .55), (-.62, .46, 1.05 - o * .5)], [.080, .092, .088, .085, .086, .088, .07], n=22, k=.045)
    for i in range(15):          # skirts, going to mist
        a = -160 + i * 320 / 14
        d.tube([(S(a) * .72, .06 - C(a) * .50, .98), (S(a) * .86, .06 - C(a) * .62, .50), (S(a) * (1.02 + .10 * (i % 2)), .08 - C(a) * .78, -.25)], [.13, .15, .12], n=8, k=.05)
    d.torus((0, .06, .98), .69, .10, sq=(1, .74, 1), k=.04)
    for i in range(13):          # the rest of it hangs down his back and lifts in the wind
        u = i / 12 * 2 - 1
        r = .035 * (1 if i % 2 else -1)
        d.tube([(.35 + u * .72, .46 - .10 * u * u, 3.02 + .06 * u), (.42 + u * .95, .82 + r, 2.35), (.62 + u * 1.10, 1.02 + r * 1.6, 1.55), (.95 + u * 1.22, 1.35 + r * 2.2, .75 + .12 * u), (1.35 + u * 1.28, 1.75 + r * 2.6, .15 + .22 * u)], [.10, .115, .125, .130, .110], n=16, k=.07)
    # gold: laurel, bracers, a pin
    g = Group("#fff0a0", "#ffc83a", kind="glow", h=.026, tris=7000)
    for s in (1, -1):
        for i in range(9):
            a = 12 + i * 17
            x, y = S(a) * .40 * s, -.08 - C(a) * .455
            tx, ty = C(a) * s, S(a)
            for q in (1, -1):
                g.tube([(x, y, 4.17), (x + tx * .09 + x * .10, y + ty * .09 - C(a) * .04, 4.17 + .075 * q + .03), (x + tx * .19 + x * .16, y + ty * .19 - C(a) * .06, 4.17 + .10 * q + .05)], [.020, .046, .005], n=6, bone="head", k=.01)
    for z, r in ((-2.98, .20), (-3.18, .165)):
        g.torus((z, -.02, 2.84), r, .034, (0, 90, 0), bone="foreR")
    g.torus((2.10, -.70, 1.61), .19, .034, (70, 0, -14), bone="foreL").ell((.80, -.20, 3.20), (.095, .06, .095), bone="chest")
    e = Group("#ffffff", "#fff6b0", kind="glow", h=.014, bone="head")
    for s in (1, -1):
        e.ell((.135 * s, -.535, 3.898), (.062, .030, .026), (0, 12 * s, 0))
    reset()
    build("stormking", [b, h, d, g, e], B)


def knuckle(stub=False):
    """a fist on a forearm, knuckles forward (-y), thumb across; no jewellery"""
    reset()
    g = Group("#ffffff", "#d8d4e4", h=.030, tris=5200)
    g.ell((0, .02, .02), (.56, .52, .44)).cap((0, .40, .02), (0, .62 if stub else 1.15, .02), .36, .37 if stub else .42, k=.18)
    if not stub:
        g.cap((0, 1.15, .02), (0, 2.6, .02), .42, .34, k=.14)
    for i in range(4):
        x = -.42 + i * .28
        z = [.02, .05, .03, -.02][i]
        g.cap((x, -.28, .26 + z), (x * 1.02, -.58, .16 + z), .165, .160, k=.05)          # back of the hand to the knuckle
        g.cap((x * 1.02, -.60, .10 + z), (x, -.56, -.20 + z), .150, .140, k=.028)          # knuckle to the middle joint
        g.cap((x, -.52, -.24 + z), (x * .96, -.22, -.34 + z), .130, .115, k=.03)          # curled under
    g.cap((.52, .10, -.06), (.50, -.34, -.32), .175, .160, k=.06).cap((.50, -.36, -.34), (.10, -.52, -.42), .150, .125, k=.03)          # thumb over them
    build("balled" if stub else "knuckle", [g])


def opentome():
    """a book that lies open in the air: read from the front (-y), chains hanging off it"""
    reset()
    c = Group("#8a5230", "#5a2f1c", h=.014, tris=900)
    p = Group("#fff4da", "#e6cfa0", h=.014, tris=1300)
    g = Group("#f0c868", "#a86a3a", kind="shiny", h=.010, tris=700)
    k = Group("#8a90a8", "#4a4e66", kind="shiny", h=.009, tris=1100)
    r = Group("#e85aa0", "#8a2a7a", kind="glow", h=.010, tris=700)
    c.cap((0, -.34, -.03), (0, .34, -.03), .045, k=.02)
    for s in (1, -1):
        c.box((.27 * s, 0, .035), (.27, .37, .018), .012, (0, -14 * s, 0), k=.02)
        p.box((.245 * s, 0, .085), (.225, .33, .036), .03, (0, -14 * s, 0), k=.03).ell((.12 * s, 0, .075), (.12, .32, .055), k=.05)
        for i in range(4):
            p.box((.245 * s, -.325, .070 + i * .012), (.20, .012, .0025), .002, (0, -14 * s, 0), op="s", k=.003)
        for y in (-.34, .34):
            g.ell((.52 * s, y, .10), (.04, .045, .03))
        for i in range(5):
            r.box((.25 * s, .20 - i * .095, .124), (.15 - .03 * (i % 2), .014, .006), .004, (0, -14 * s, 0))
        for i in range(6):
            k.torus((.54 * s + .012 * i * s, -.05 + .02 * i, .03 - i * .062), .030, .009, (90 if i % 2 else 0, 90, 20), k=.003)
    build("opentome", [c, p, g, k, r])


def balled():
    """the same fist with nothing behind the wrist: the arm is somebody's own"""
    knuckle(True)


def tidehead():
    """the head of a river dragon: long snout, stag horns, whiskers, a mane that streams back"""
    reset()
    g = Group("#ffffff", "#b8d8ff", h=.034, tris=9000)
    g.ell((0, .10, .10), (.46, .56, .42), k=.12).cap((0, -.25, .10), (0, -1.10, -.02), .34, .24, k=.14).ell((0, -1.18, .02), (.27, .20, .19), k=.10)          # skull, snout, nose
    g.cap((0, -.05, -.34), (0, -.95, -.46), .22, .15, k=.06)          # jaw, a little open
    g.cap((0, .25, -.02), (0, 1.10, -.02), .42, .46, k=.16)
    for s in (1, -1):
        g.ell((.15 * s, -1.26, .12), (.085, .10, .08), k=.04)          # nostril
        g.tube([(.16 * s, -.42, .40), (.32 * s, -.22, .50), (.44 * s, .06, .46)], [.075, .095, .02], n=8, k=.05)          # brow
        g.tube([(.18 * s, .10, .42), (.32 * s, .55, .82), (.40 * s, 1.10, .98), (.36 * s, 1.55, 1.22)], [.085, .070, .050, .008], n=12, k=.04)          # horn, and its branch
        g.tube([(.33 * s, .62, .84), (.54 * s, .80, 1.12), (.60 * s, 1.02, 1.32)], [.050, .036, .006], n=7, k=.03)
        g.tube([(.22 * s, -1.12, .02), (.62 * s, -1.05, -.10), (.98 * s, -.55, .02), (1.20 * s, .15, -.12), (1.55 * s, .80, .06)], [.040, .036, .030, .022, .004], n=18, k=.02)          # whisker
        for i in range(5):          # mane
            a = i * .62 - .2
            x, z = math.sin(a) * .44 * s, math.cos(a) * .42
            g.tube([(x, .30, z), (x * 1.55, .85, z * 1.45 + .06), (x * 1.75, 1.45, z * 1.50 + (.12 if i % 2 else -.05)), (x * 1.6, 2.05, z * 1.35)], [.12, .11, .075, .006], n=9, k=.05)
        for i in range(5):          # teeth
            g.cap((.19 * s, -.45 - i * .14, -.14), (.18 * s, -.47 - i * .14, -.29), .034, .006, k=.01)
        g.tube([(.26 * s, .20, -.38), (.36 * s, .62, -.62), (.30 * s, 1.05, -.70)], [.09, .06, .005], n=7, k=.04)          # beard
    e = Group("#ffffff", "#fff2a0", kind="glow", h=.016)
    for s in (1, -1):
        e.ell((.315 * s, -.24, .285), (.050, .100, .060), (0, 0, 14 * s))
    build("tidehead", [g, e])


ALL = {f.__name__: f for f in (dragon, stormking, knuckle, balled, tidehead, opentome)}
if __name__ == "__main__":
    for q in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or ALL:
        ALL[q]()
