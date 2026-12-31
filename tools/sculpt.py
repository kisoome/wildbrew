"""Tiny SDF sculpting kit for Blender: smooth-blended shapes -> clean meshes -> rigged GLB.
Models are Z-up and face -Y in here (that becomes +Z forward in Godot)."""
import bpy, math, os, random
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "models")
os.makedirs(OUT, exist_ok=True)
A = lambda *v: np.array(v, dtype=np.float32)


def lin(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        c = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return np.array([x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], dtype=np.float32)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def smax(a, b, k):
    return -smin(-a, -b, k)


def rot(e):
    x, y, z = [math.radians(v) for v in e]
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (rz @ ry @ rx).astype(np.float32)


def spline(pts, n):
    p = np.array(pts, dtype=np.float32)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    segs = len(p) - 3
    out = []
    for i in range(n + 1):
        t = i / n * segs
        s = min(int(t), segs - 1)
        t -= s
        a, b, c, d = p[s:s + 4]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out, dtype=np.float32)


class Prim:
    def __init__(s, fn, lo, hi, bone=None, col=None, k=.03, op="u"):
        s.fn, s.lo, s.hi, s.bone, s.col, s.k, s.op = fn, np.array(lo, np.float32), np.array(hi, np.float32), bone, None if col is None else lin(col), k, op


class Group:
    """One material region. Shapes inside a group melt together; groups meet with crisp borders."""

    def __init__(s, col, col2=None, kind="toon", h=.02, bone=None, tris=None, smooth=1, grad=None):
        s.col, s.col2 = lin(col), lin(col2) if col2 else None
        s.kind, s.h, s.bone, s.prims, s.tris, s.smooth, s.grad = kind, h, bone, [], tris, smooth, grad

    def add(s, fn, lo, hi, bone=None, col=None, k=.03, op="u"):
        s.prims.append(Prim(fn, lo, hi, bone or s.bone, col, k, op))
        return s

    def ell(s, c, r, e=(0, 0, 0), **kw):
        c = A(*c)
        r = A(*(r if hasattr(r, "__len__") else (r, r, r)))
        R = rot(e)
        m = np.abs(R) @ r

        def fn(p):
            q = (p - c) @ R
            k0 = np.linalg.norm(q / r, axis=-1)
            k1 = np.linalg.norm(q / (r * r), axis=-1) + 1e-6
            return k0 * (k0 - 1) / k1
        return s.add(fn, c - m, c + m, **kw)

    def cap(s, a, b, r1, r2=None, **kw):
        return s.tube([a, b], [r1, r1 if r2 is None else r2], n=1, **kw)

    def tube(s, pts, rad, n=10, flat=None, **kw):
        q = spline(pts, n) if len(pts) > 2 else np.array(pts, np.float32)
        n = len(q) - 1
        rr = np.interp(np.linspace(0, 1, n + 1), np.linspace(0, 1, len(rad)), rad).astype(np.float32)
        bones = kw.pop("bones", None)
        if bones:  # one primitive per segment so each follows its own bone
            for i in range(n):
                b = bones[min(int(i / n * len(bones)), len(bones) - 1)]
                s.tube([q[i], q[i + 1]], [rr[i], rr[i + 1]], n=1, bone=b, flat=flat, **kw)
            return s
        fl = None if flat is None else A(*flat)

        def fn(p):
            d = None
            for i in range(n):
                a, ba = q[i], q[i + 1] - q[i]
                pa = p - a
                t = np.clip((pa @ ba) / (ba @ ba + 1e-9), 0, 1)
                v = pa - t[..., None] * ba
                if fl is not None:
                    v = v * fl
                dd = np.linalg.norm(v, axis=-1) - (rr[i] + (rr[i + 1] - rr[i]) * t)
                d = dd if d is None else smin(d, dd, .4 * min(rr[i], rr[i + 1]))
            return d
        m = rr.max() * (1.0 if fl is None else 1 / min(fl.min(), 1.0))
        return s.add(fn, q.min(0) - m, q.max(0) + m, **kw)

    def box(s, c, half, r=.02, e=(0, 0, 0), **kw):
        c, half, R = A(*c), A(*half), rot(e)
        m = np.abs(R) @ half

        def fn(p):
            q = np.abs((p - c) @ R) - half + r
            return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
        return s.add(fn, c - m, c + m, **kw)

    def torus(s, c, R0, r0, e=(0, 0, 0), sq=(1, 1, 1), **kw):
        c, R, sq = A(*c), rot(e), A(*sq)
        m = A(*[(R0 + r0) * 1.05 * max(sq)] * 3)

        def fn(p):
            q = ((p - c) @ R) / sq
            a = np.linalg.norm(q[..., :2], axis=-1) - R0
            return np.sqrt(a * a + q[..., 2] ** 2) - r0
        return s.add(fn, c - m, c + m, **kw)

    def lathe(s, c, prof, folds=0, amp=.05, e=(0, 0, 0), sq=(1, 1), phase=0., wall=None, twist=0., **kw):
        """Revolved profile [(radius, z)...] with optional cloth folds; wall=thickness makes it hollow."""
        c, R = A(*c), rot(e)
        z = np.array([q[1] for q in prof], np.float32)
        r = np.array([q[0] for q in prof], np.float32)
        zz = np.linspace(z[0], z[-1], 80)
        rr = np.interp(zz, z, r)
        for _ in range(3):
            rr[1:-1] = (rr[:-2] + rr[1:-1] * 2 + rr[2:]) / 4
        mr = r.max() * (1 + amp) * max(sq)
        m = max(mr, abs(z[0]), abs(z[-1]))
        sqa = A(*sq)

        def fn(p):
            q = (p - c) @ R
            xy = q[..., :2] / sqa
            rho = np.linalg.norm(xy, axis=-1)
            rad = np.interp(q[..., 2], zz, rr)
            if folds:
                t = np.clip((q[..., 2] - z[0]) / (z[-1] - z[0]), 0, 1)
                rad = rad * (1 + amp * (1 - t) * np.sin(folds * np.arctan2(xy[..., 1], xy[..., 0]) + phase + twist * q[..., 2]))
            d = (rho - rad) * .75
            if wall:
                d = np.abs(d + wall * .5) - wall * .5
            return smax(d, np.maximum(z[0] - q[..., 2], q[..., 2] - z[-1]), .5 * (wall or .02))
        lo, hi = (c - m, c + m) if any(e) else (A(c[0] - mr, c[1] - mr, c[2] + z[0]), A(c[0] + mr, c[1] + mr, c[2] + z[-1]))
        return s.add(fn, lo, hi, **kw)

    def rock(s, c, r, seed=0, cuts=16, depth=.72, k=None, **kw):
        """Chiselled boulder: ellipsoid shaved by random soft planes."""
        c, r = A(*c), A(*(r if hasattr(r, "__len__") else (r, r, r)))
        rng = np.random.default_rng(seed)
        nn = rng.normal(size=(cuts, 3)).astype(np.float32)
        nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        off = rng.uniform(depth, .95, cuts).astype(np.float32)
        kk = .06

        def fn(p):
            q = (p - c) / r
            d = np.linalg.norm(q, axis=-1) - 1
            for n_, o in zip(nn, off):
                d = smax(d, q @ n_ - o, kk)
            return d * r.min()
        return s.add(fn, c - r, c + r, **({"k": k} if k is not None else {}), **kw)

    def eval(s, p):
        d = np.full(p.shape[:-1], 1e3, np.float32)
        for q in s.prims:
            if q.op == "p":   # only paint
                continue
            pad = .15 * max(1, float((q.hi - q.lo).max()))
            v = q.fn(p)
            if q.op == "u":
                d = smin(d, v, q.k) if q is not s.prims[0] else v
            elif q.op == "s":
                d = smax(d, -v, q.k)
            else:
                d = smax(d, v, q.k)
        return d


def skin(g, p, d, far=.6):
    """from inside a shape at p, going along d: where its skin is, and which way it faces. For things that sit on it, like eyes"""
    p, d = A(*p), A(*d)
    d = d / np.linalg.norm(d)
    t = np.linspace(0, far, 1200, dtype=np.float32)
    v = g.eval(p + t[:, None] * d)
    q = p + d * t[max(1, int(np.argmax(v > 0)))]
    e = .004
    n = np.array([float(g.eval((q + A(*(e * (i == j) for j in range(3))))[None])[0] - g.eval((q - A(*(e * (i == j) for j in range(3))))[None])[0]) for i in range(3)])
    return q, n / np.linalg.norm(n)


def surface_nets(d, lo, h):
    nx, ny, nz = d.shape
    ins = d < 0
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cut = lambda a, i, j, k: a[i:nx - 1 + i, j:ny - 1 + j, k:nz - 1 + k]
    cnt = sum(cut(ins, *c).astype(np.int8) for c in corners)
    act = (cnt > 0) & (cnt < 8)
    idx = np.argwhere(act)
    vid = np.full(act.shape, -1, np.int32)
    vid[act] = np.arange(len(idx))
    acc = np.zeros((len(idx), 3), np.float32)
    n = np.zeros(len(idx), np.float32)
    get = lambda c: d[idx[:, 0] + c[0], idx[:, 1] + c[1], idx[:, 2] + c[2]]
    for a in corners:
        for ax in range(3):
            if a[ax]:
                continue
            b = list(a)
            b[ax] = 1
            va, vb = get(a), get(b)
            m = (va < 0) != (vb < 0)
            t = np.where(m, va / np.where(m, va - vb, 1), 0)
            pt = np.tile(np.array(a, np.float32), (len(idx), 1))
            pt[:, ax] += t
            acc += pt * m[:, None]
            n += m
    v = (idx + acc / n[:, None]) * h + lo
    F = []
    for ax in range(3):
        u, w = (ax + 1) % 3, (ax + 2) % 3
        sl0, sl1 = [slice(None)] * 3, [slice(None)] * 3
        sl0[ax], sl1[ax] = slice(0, -1), slice(1, None)
        e = ins[tuple(sl0)] != ins[tuple(sl1)]
        q = np.argwhere(e)
        ok = (q[:, u] > 0) & (q[:, w] > 0) & (q[:, u] < d.shape[u] - 1) & (q[:, w] < d.shape[w] - 1)
        q = q[ok]
        inside_first = ins[q[:, 0], q[:, 1], q[:, 2]]
        cs = []
        for du, dw in ((1, 1), (0, 1), (0, 0), (1, 0)):
            c = q.copy()
            c[:, u] -= du
            c[:, w] -= dw
            cs.append(vid[c[:, 0], c[:, 1], c[:, 2]])
        f = np.stack(cs, 1)
        f[~inside_first] = f[~inside_first][:, ::-1]
        F.append(f)
    return v, np.vstack(F)


def mesh_group(g, bones):
    lo = np.min([p.lo for p in g.prims if p.op == "u"], 0) - g.h * 3
    hi = np.max([p.hi for p in g.prims if p.op == "u"], 0) + g.h * 3
    n = np.ceil((hi - lo) / g.h).astype(int) + 1
    ax = [lo[i] + np.arange(n[i], dtype=np.float32) * g.h for i in range(3)]
    P = np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype(np.float32)
    d = g.eval(P)
    v, f = surface_nets(d, lo, g.h)
    v = v.astype(np.float32)

    def grad(q):
        e = g.h * .5
        return np.stack([g.eval(q + A(*(e if i == j else 0 for j in range(3)))) - g.eval(q - A(*(e if i == j else 0 for j in range(3)))) for i in range(3)], -1) / (2 * e)
    for _ in range(2):  # pull vertices exactly onto the surface
        G = grad(v)
        l2 = np.maximum((G * G).sum(-1), .15)
        st = np.clip(g.eval(v) / l2, -g.h, g.h)
        v = v - G * st[:, None]
    # colour: vertical gradient plus per-shape overrides
    C = np.tile(g.col, (len(v), 1))
    if g.col2 is not None:
        z0, z1 = g.grad or (v[:, 2].min(), v[:, 2].max())
        t = np.clip((v[:, 2] - z0) / max(z1 - z0, 1e-5), 0, 1)[:, None]
        C = g.col2 * (1 - t) + g.col * t
    ov = [p for p in g.prims if p.col is not None and p.op == "u"]
    if ov:
        base = np.min([p.fn(v) for p in g.prims if p.col is None and p.op == "u"] or [np.full(len(v), 1e3)], 0)
        for p in ov:
            dd = p.fn(v)
            w = np.clip(.5 + (base - dd) / (g.h * 1.2), 0, 1)[:, None]
            C = C * (1 - w) + p.col * w
            base = np.minimum(base, dd)
    for p in g.prims:   # paint: colour on the surface, no shape of its own
        if p.op == "p":
            w = np.clip(-p.fn(v) / p.k, 0, 1)[:, None]
            w = w * w * (3 - 2 * w)
            C = C * (1 - w) + p.col * w
    W = None
    if bones:
        W = np.zeros((len(v), len(bones)), np.float32)
        of = getattr(g, "weigh", None) or g      # what is drawn on cloth moves as the cloth does
        for p in of.prims:
            if p.op != "u" or p.bone is None:
                continue
            i = bones.index(p.bone)
            W[:, i] = np.maximum(W[:, i], np.exp(-np.maximum(p.fn(v), 0) / (of.h * 1.6)))
        W[W < .05] = 0
        W[W.sum(1) == 0, 0] = 1
        W /= W.sum(1, keepdims=True)
        if getattr(g, "flow", None):    # cloth that hangs from the shoulders bends all along, not at a hinge
            i1, i2 = bones.index("cape1"), bones.index("cape2")
            w = W[:, i1] + W[:, i2]
            t = np.clip((g.flow[0] - v[:, 2]) / (g.flow[0] - g.flow[1]), 0, 1)
            t = t * t * (3 - 2 * t)
            W[:, i1], W[:, i2] = w * (1 - t), w * t
        if getattr(g, "skirt", None):   # cloth that hangs from the hips goes along with the legs under it
            hp = W[:, bones.index("hips")].copy()
            z, x = v[:, 2], v[:, 0]
            sm = lambda t: (lambda q: q * q * (3 - 2 * q))(np.clip(t, 0, 1))
            s = hp * .85 * sm((.44 - z) / .20)
            low = .40 * sm((.23 - z) / .12)
            side = sm(x / .20 + .5)
            W[:, bones.index("hips")] -= s
            for q, n in ((side, g.skirt[0]), (1 - side, g.skirt[1])):
                W[:, bones.index("leg" + n)] += s * q * (1 - low)
                W[:, bones.index("shin" + n)] += s * q * low
    return v, f, C, W


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def to_object(name, v, f, C, W, bones, kind, tris=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], f.tolist())
    me.update()
    at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.hstack([C, np.ones((len(C), 1), np.float32)]).ravel())
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    mat = bpy.data.materials.get(kind) or bpy.data.materials.new(kind)
    me.materials.append(mat)
    if W is not None:
        for i, b in enumerate(bones):
            vg = ob.vertex_groups.new(name=b)
            nz = np.nonzero(W[:, i] > .01)[0]
            for q in range(1, 21):
                sel = nz[np.round(W[nz, i] * 20) == q]
                if len(sel):
                    vg.add(sel.tolist(), q / 20, "REPLACE")
    nt = len(f) * 2
    if tris and nt > tris:
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = tris / nt
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="d")
    me = ob.data
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    return ob


def build(name, groups, bones=None, extra=None, export=True):
    """bones: {name: (parent, (x,y,z))}. All bones share the model's axes, so animation is simple."""
    names = list(bones) if bones else None
    obs = []
    for i, g in enumerate(groups):
        v, f, C, W = mesh_group(g, names)
        obs.append(to_object(f"{name}_{i}", v, f, C, W, names, g.kind, g.tris))
    if extra:
        obs += extra
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    root = ob
    if bones:
        arm = bpy.data.objects.new("rig", bpy.data.armatures.new("rig"))
        bpy.context.collection.objects.link(arm)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        for b, (par, pos) in bones.items():
            e = arm.data.edit_bones.new(b)
            e.head = pos
            e.tail = (pos[0], pos[1], pos[2] + .08)
            if par:
                e.parent = arm.data.edit_bones[par]
        bpy.ops.object.mode_set(mode="OBJECT")
        ob.parent = arm
        ob.modifiers.new("arm", "ARMATURE").object = arm
        root = arm
    if export:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        root.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_yup=True, export_animations=False,
                                  export_materials="EXPORT", export_apply=False, export_skins=bool(bones), export_def_bones=False)
    print(f"[model] {name}: {len(ob.data.vertices)} verts, {sum(len(p.vertices) - 2 for p in ob.data.polygons)} tris")
    return root, ob


def leaves(name, blobs, n, size, cols, seed=0, kind="leaf", droop=.25, shape="leaf"):
    """Foliage: real leaf shapes scattered over blobs, shaded as if the canopy were round."""
    rng = np.random.default_rng(seed)
    V, F, C, N = [], [], [], []
    vol = np.array([b[1][0] * b[1][1] + b[1][1] * b[1][2] for b in blobs])
    pick = rng.choice(len(blobs), n, p=vol / vol.sum())
    cl = [lin(c) for c in cols]
    cen = np.mean([b[0] for b in blobs], 0)
    for i in range(n):
        c, r = A(*blobs[pick[i]][0]), A(*blobs[pick[i]][1])
        d = rng.normal(size=3)
        d /= np.linalg.norm(d)
        p = c + d * r * rng.uniform(.8, 1.08)
        nrm = d * .75 + (p - cen) / (np.linalg.norm(p - cen) + 1e-5) * .35
        nrm /= np.linalg.norm(nrm)
        t = np.cross(nrm, rng.normal(size=3))
        t /= np.linalg.norm(t)
        t = t * .8 + nrm * .45 - A(0, 0, droop)
        t /= np.linalg.norm(t)
        s = np.cross(nrm, t)
        s /= np.linalg.norm(s) + 1e-6
        L = size * rng.uniform(.7, 1.35)
        w = L * (.36 if shape == "leaf" else .1)
        up = np.cross(t, s)
        b = len(V)
        V += [p, p + t * L * .35 + s * w, p + t * L * .35 - s * w, p + t * L * .7 + s * w * .72 + up * -.05 * L, p + t * L * .7 - s * w * .72 - up * .05 * L, p + t * L - up * .15 * L]
        F += [(b, b + 1, b + 2), (b + 1, b + 3, b + 4, b + 2), (b + 3, b + 5, b + 4)]
        hgt = np.clip((d[2] + 1) / 2 + rng.uniform(-.2, .2), 0, 1)
        k = hgt * (len(cl) - 1)
        k0 = min(int(k), len(cl) - 2) if len(cl) > 1 else 0
        cc = cl[k0] * (1 - (k - k0)) + cl[k0 + 1] * (k - k0) if len(cl) > 1 else cl[0]
        C += [cc * .8, cc, cc, cc, cc, cc * 1.15]
        N += [nrm] * 6
    ob = to_object(name, np.array(V, np.float32), np.array([0]), np.array(C, np.float32), None, None, kind) if False else None
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, q)) for q in V], [], F)
    me.update()
    at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.hstack([np.array(C, np.float32), np.ones((len(C), 1), np.float32)]).ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set_from_vertices([tuple(map(float, q)) for q in N])
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    me.materials.append(bpy.data.materials.get(kind) or bpy.data.materials.new(kind))
    return ob


def preview(path, targets, size=(1600, 900)):
    """Quick workbench contact sheet from exported GLBs."""
    reset()
    sc = bpy.context.scene
    cols = math.ceil(math.sqrt(len(targets) * size[0] / size[1]))
    for i, t in enumerate(targets):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, t + ".glb"))
        new = [o for o in bpy.data.objects if o not in before]
        for o in [o for o in new if o.type == "MESH" and o.name.startswith("Icosphere")]:
            bpy.data.objects.remove(o)
            new.remove(o)
        ms = [o for o in new if o.type == "MESH"]
        bpy.context.view_layer.update()
        pts = np.array([o.matrix_world @ v.co for o in ms for v in o.data.vertices])
        lo, hi = pts.min(0), pts.max(0)
        s = .85 / max(hi - lo)
        c = (lo + hi) / 2
        e = bpy.data.objects.new("e", None)
        sc.collection.objects.link(e)
        for o in new:
            if o.parent is None:
                o.parent = e
        import mathutils
        R = mathutils.Matrix.Rotation(math.radians(-28), 4, "Z")
        e.matrix_world = mathutils.Matrix.Translation((i % cols, 0, -(i // cols))) @ R @ mathutils.Matrix.Scale(s, 4) @ mathutils.Matrix.Translation(-mathutils.Vector(c.tolist()))
    rows = math.ceil(len(targets) / cols)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(cols, rows * size[0] / size[1]) * 1.02
    cam.location = ((cols - 1) / 2, -20, -(rows - 1) / 2 + 4)
    cam.rotation_euler = (math.radians(90 - 11.3), 0, 0)
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light, sh.color_type, sh.show_cavity, sh.show_object_outline = "STUDIO", "VERTEX", True, True
    sc.render.resolution_x, sc.render.resolution_y = size
    sc.render.filepath = path
    sc.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True)
