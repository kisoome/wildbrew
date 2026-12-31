"""Fewer triangles, same look. Run it on models as the other tools leave them:
   blender -b --factory-startup --python tools/slim.py -- <from> <to> name1 name2 ...
Every surface loses triangles only as long as its shape, its shading and its colours stay where they were;
what is left gets the old surface's normals, colours and weights back, so the light falls on it as before."""
import bpy, sys, os, json, struct, math
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector

SKIP = ("far", "leaf", "leafcore", "lens")      # already bare, or made of single leaves
TYPES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
STEPS = [.18, .24, .31, .39, .48, .58, .69, .82]


def load(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def get(j, B, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    k = TYPES[a["type"]]
    x = np.frombuffer(B, CT[a["componentType"]], a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0))
    x = x.reshape(-1, k) if k > 1 else x
    if a.get("normalized"):
        return x.astype(np.float32) / np.iinfo(x.dtype).max
    return x


def closest(tree, T, V, q):
    """for each point: how far the surface is, which triangle, and where in it"""
    D, I, H = np.empty(len(q)), np.empty(len(q), int), np.empty((len(q), 3))
    f = tree.find_nearest
    for k, p in enumerate(q.tolist()):
        h, _, i, d = f(Vector(p))
        D[k], I[k], H[k] = d, i, h
    a, b, c = V[T[I, 0]], V[T[I, 1]], V[T[I, 2]]
    e, g, w = b - a, c - a, H - a
    d00, d01, d11, d20, d21 = (e * e).sum(1), (e * g).sum(1), (g * g).sum(1), (w * e).sum(1), (w * g).sum(1)
    n = np.maximum(d00 * d11 - d01 * d01, 1e-20)
    y, z = (d11 * d20 - d01 * d21) / n, (d00 * d21 - d01 * d20) / n
    uv = np.clip(np.stack([1 - y - z, y, z], 1), 0, 1)
    return D, I, uv / uv.sum(1, keepdims=True)


def mix(X, T, I, uv):
    return (X[T[I]] * uv[:, :, None]).sum(1)


def unit(n):
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def slim(V, T, N, C, W, tol, deg, ink):
    V = V.astype(np.float64)
    tree = BVHTree.FromPolygons(V.tolist(), T.tolist())
    me = bpy.data.meshes.new("a")
    me.from_pydata(V.tolist(), [], T.tolist())
    ob = bpy.data.objects.new("a", me)
    bpy.context.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE")
    pick = np.arange(len(V)) if len(V) < 2500 else np.random.default_rng(1).choice(len(V), 2500, False)
    e = np.concatenate([T[:, :2], T[:, 1:], T[:, ::2]])
    e = np.unique(e[np.abs(C[e[:, 0]] - C[e[:, 1]]).max(1) > .12])
    spots = e if len(e) < 1500 else np.random.default_rng(2).choice(e, 1500, False)

    def at(r):
        m.ratio = r
        o = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        x = o.to_mesh()
        x.calc_loop_triangles()
        v = np.empty(len(x.vertices) * 3)
        x.vertices.foreach_get("co", v)
        t = np.empty(len(x.loop_triangles) * 3, int)
        x.loop_triangles.foreach_get("vertices", t)
        o.to_mesh_clear()
        v, t = v.reshape(-1, 3), t.reshape(-1, 3)
        if len(t) < 4:
            return None
        D, I, uv = closest(tree, T, V, v)
        n, c = unit(mix(N, T, I, uv)), mix(C, T, I, uv)
        # a corner that landed on the far side of something thin
        own = np.zeros_like(v)
        fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        for k in range(3):
            np.add.at(own, t[:, k], fn)
        own = unit(own)
        bad = (own * n).sum(1) < .2
        n[bad] = own[bad]
        back = BVHTree.FromPolygons(v.tolist(), t.tolist())
        d, i, u = closest(back, t, v, V[pick])
        turn = np.degrees(np.arccos(np.clip((unit(mix(n, t, i, u)) * N[pick]).sum(1), -1, 1)))
        tint = np.abs(mix(c, t, i, u) - C[pick]).max(1)
        if len(spots):
            _, i, u = closest(back, t, v, V[spots])
            smear = np.abs(mix(c, t, i, u) - C[spots]).max(1).mean() / .085
        else:
            smear = 0
        off = max(smear, np.percentile(np.concatenate([d, D]), 98.5) / tol, np.max(d) / (tol * 4), np.percentile(turn, 92) / deg, np.percentile(tint, 96) / ink, np.percentile(tint, 99.6) / .22)
        return off, v, t, n, c, None if W is None else mix(W, T, I, uv)
    best, a, b = None, 0, len(STEPS) - 1
    while a <= b:
        k = (a + b) // 2
        q = at(STEPS[k])
        if q and q[0] <= 1:
            best, b = q, k - 1
        else:
            a = k + 1
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return best


def run(src, dst, name, part=1.):
    j, B = load(os.path.join(src, name + ".glb"))
    out, views, was, now = bytearray(), [], 0, 0

    def put(x, target=None):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": x.nbytes, **({"target": target} if target else {})})
        out.extend(x.tobytes())
        return len(views) - 1
    prims = [p for m in j["meshes"] for p in m["primitives"]]
    lo = np.min([j["accessors"][p["attributes"]["POSITION"]]["min"] for p in prims], 0)
    hi = np.max([j["accessors"][p["attributes"]["POSITION"]]["max"] for p in prims], 0)
    size = float(np.sort(hi - lo)[1:].mean())      # (long thin things are not big)
    seen = {}
    # everything else in the file stays as it is
    mine = set()
    for p in prims:
        mine |= {p["indices"], *p["attributes"].values()}
    for i, a in enumerate(j["accessors"]):
        if i not in mine and "bufferView" in a:
            a["bufferView"] = put(np.array(get(j, B, i) if not a.get("normalized") else None))
            a.pop("byteOffset", None)
            seen[i] = 1
    for p in prims:
        A_ = p["attributes"]
        kind = j["materials"][p["material"]]["name"] if "material" in p else ""
        V, N, T = get(j, B, A_["POSITION"]), get(j, B, A_["NORMAL"]), get(j, B, p["indices"]).reshape(-1, 3).astype(int)
        C = get(j, B, A_["COLOR_0"]).astype(np.float64)
        J = W = None
        if "JOINTS_0" in A_:
            J, W = get(j, B, A_["JOINTS_0"]), get(j, B, A_["WEIGHTS_0"]).astype(np.float64)
        was += len(T)
        r = None
        tight = kind.startswith(("paint", "glow")) or ".top20" in kind or ".top21" in kind      # (drawn on cloth: must bend as it does)
        if len(T) > 60 and not kind.split(".")[0] in SKIP:
            # one corner that was written down twice is one corner; a sharp edge stays two
            key = np.concatenate([V, np.round(N * 50), np.round(C[:, :3] * 60)], 1)
            _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
            if len(first) < len(V):
                V, N, C, T = V[first], N[first], C[first], inv.ravel()[T]
                T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
                if J is not None:
                    J, W = J[first], W[first]
            if len(np.unique(V, axis=0)) > len(V) * .97:
                full = None
                if J is not None:
                    full = np.zeros((len(V), J.max() + 1))
                    for k in range(4):
                        np.add.at(full, (np.arange(len(V)), J[:, k]), W[:, k])
                tol = PART.get(name, .0032 * size) * (.6 if tight else 1) * part
                r = slim(V, T, N.astype(np.float64), C, full, tol, 15, .06)
        if r:
            _, V, T, N, C, full = r
            if full is not None:
                o = np.argsort(-full, 1)[:, :4]
                if o.shape[1] < 4:
                    o = np.pad(o, ((0, 0), (0, 4 - o.shape[1])))
                W = np.take_along_axis(full, o, 1)
                if full.shape[1] < 4:
                    W[:, full.shape[1]:] = 0
                W = W / W.sum(1, keepdims=True)
                J = np.where(W > 0, o, 0)
        now += len(T)
        def acc(x, t, c, target, **kw):
            j["accessors"].append({"bufferView": put(x, target), "componentType": c, "count": len(x) if t != "SCALAR" else x.size, "type": t, **kw})
            return len(j["accessors"]) - 1
        V = V.astype(np.float32)
        A_["POSITION"] = acc(V, "VEC3", 5126, 34962, min=V.min(0).tolist(), max=V.max(0).tolist())
        A_["NORMAL"] = acc(N.astype(np.float32), "VEC3", 5126, 34962)
        k = C.shape[1]
        A_["COLOR_0"] = acc(np.round(np.clip(C, 0, 1) * 65535).astype(np.uint16), "VEC%d" % k, 5123, 34962, normalized=True)
        if J is not None:
            A_["JOINTS_0"] = acc(J.astype(np.uint8), "VEC4", 5121, 34962)
            A_["WEIGHTS_0"] = acc(W.astype(np.float32), "VEC4", 5126, 34962)
        big = len(V) > 65535
        p["indices"] = acc(T.astype(np.uint32 if big else np.uint16).ravel(), "SCALAR", 5125 if big else 5123, 34963)
    # leave the old lists out
    keep = [i for i in range(len(j["accessors"])) if i not in mine]
    at = {o: n for n, o in enumerate(keep)}
    j["accessors"] = [j["accessors"][i] for i in keep]
    for p in prims:
        p["indices"] = at[p["indices"]]
        p["attributes"] = {k: at[v] for k, v in p["attributes"].items()}
    for s in j.get("skins", []):
        s["inverseBindMatrices"] = at[s["inverseBindMatrices"]]
    j["bufferViews"] = views
    while len(out) % 4:
        out.append(0)
    j["buffers"] = [{"byteLength": len(out)}]
    h = json.dumps(j, separators=(",", ":")).encode()
    h += b" " * (-len(h) % 4)
    with open(os.path.join(dst, name + ".glb"), "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(h) + len(out)) + struct.pack("<I4s", len(h), b"JSON") + h + struct.pack("<I4s", len(out), b"BIN\0") + out)
    print(f"[slim] {name} {was} {now}", flush=True)


# what people wear is layered a few millimetres apart
PART = {"w_wear": .0020, "w_body": .0020, "w_face": .0013, "w_face1": .0013, "w_back": .0024, "w_hats": .0024, "w_hair": .0016, "hero": .0020}

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(a[1], exist_ok=True)
    for n in a[2:]:
        try:
            run(a[0], a[1], n)
        except Exception as e:
            import traceback
            traceback.print_exc()
            print(f"[slim] {n} Error {e}", flush=True)
