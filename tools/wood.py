"""Sorts what tools/land.py planted so that the game can hand it to the graphics card without looking at it:
   everything close by 64 m squares, the light copies by 256 m squares, and a few plain shapes for the horizon by 512 m squares.
   Run it after land.py, with Blender's python (it needs numpy)."""
import numpy as np, os, gzip, json, re, struct
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
MD = os.path.join(D, "..", "models")
rd = lambda n, t: np.frombuffer(gzip.open(os.path.join(D, n + ".gz")).read(), t)
def wr(n, a):
    open(os.path.join(D, n + ".gz"), "wb").write(gzip.compress(np.ascontiguousarray(a).tobytes(), 6))
land = json.load(open(os.path.join(D, "land.json")))
KIND = land["kinds"]
src = open(os.path.join(D, "..", "scripts", "world.gd"), encoding="utf8").read()
TREE = {k: (float(s), int(f)) for k, s, f in re.findall(r'"(\w+)": \[[\d.]+, ([\d.]+), [\d.]+, \d+, (\d)\]', src[src.index("const TREE"):src.index("const GROW")])}
rows = rd("props", "<f4").reshape(-1, 6).copy()
arch = np.array([KIND[int(k)] == "redrock_arch" for k in rows[:, 0]])
arches = [[round(float(v), 3) for v in q] for q in rows[arch]]
old = {}
if os.path.exists(os.path.join(D, "wood.json")) and not arches:      # run twice over the same land
    arches = json.load(open(os.path.join(D, "wood.json")))["arches"]
rows = rows[~arch]
f = os.path.join(D, "clear.json")       # nothing grows in front of a door (checks8.gd _holes writes this)
if os.path.exists(f):
    keep = np.ones(len(rows), bool)
    for x, z, r in json.load(open(f)):
        keep &= np.hypot(rows[:, 1] - x, rows[:, 3] - z) > r
    print("cleared", int((~keep).sum()))
    rows = rows[keep]
k = rows[:, 0].astype(int)
cell = lambda s: ((rows[:, 3] + 4096) // s).astype(int) * (8192 // s) + ((rows[:, 1] + 4096) // s).astype(int)
o = np.lexsort((k, cell(64)))
rows = rows[o]; k = k[o]
c = cell(64)
first = np.searchsorted(c, np.arange(128 * 128 + 1)).astype("<i4")
sc = np.array([TREE[q][0] for q in KIND])[k] * rows[:, 4]
def mat(sx, sy, custom):
    a = np.zeros((len(rows), 16), "<f4")
    co, si = np.cos(rows[:, 5]), np.sin(rows[:, 5])
    a[:, 0] = co * sx; a[:, 2] = si * sx; a[:, 3] = rows[:, 1]
    a[:, 5] = sy; a[:, 7] = rows[:, 2]
    a[:, 8] = -si * sx; a[:, 10] = co * sx; a[:, 11] = rows[:, 3]
    a[:, 12:] = custom
    return a
wr("props", rows); wr("first", first)
wr("near", mat(sc, sc, (0, 0, 0, 0)))
far = np.array([TREE[q][1] == 1 for q in KIND])[k]
def runs(b, s, sel, rng=None):
    """in which order, which stretch belongs to whom, and where everybody ended up"""
    i = np.flatnonzero(sel)
    i = i[np.lexsort((rng.random(len(i)) if rng else i, s[i], b[i]))]
    key = b[i].astype(np.int64) * 1000 + s[i]
    st = np.flatnonzero(np.r_[True, key[1:] != key[:-1]])
    n = np.diff(np.r_[st, len(key)])
    at = np.full(len(rows), -1, "<i4")
    at[i] = np.arange(len(i)) - np.repeat(st, n)
    return i, np.stack([b[i][st], s[i][st], st, n], 1).astype("<i4"), at
i, r, at = runs(cell(256), k, far)
wr("mid", mat(sc, sc, (0, 0, 0, 2))[i]); wr("mid_runs", r); wr("mid_at", at)
# the horizon: a ball, a cone, an umbrella or a lump, as large as the real thing
SHAPE = {"tree_pine": 1, "tree_snow": 1, "palm": 2, "acacia": 2, "fernpalm": 2, "mushtree": 2, "cactus": 3, "crag_0": 3, "crag_1": 3, "crag_2": 3, "redrock_0": 3, "redrock_1": 3}
COL = {"tree_oak": (.16, .36, .09), "tree_oak2": (.13, .33, .09), "birch": (.30, .47, .12), "birch_gold": (.74, .48, .06), "maple": (.66, .17, .06), "tree_tall": (.10, .29, .10), "tree_blossom": (.80, .42, .55), "tree_autumn": (.70, .28, .05),
       "tree_pine": (.06, .22, .13), "tree_snow": (.62, .74, .84), "tree_dead": (.20, .15, .14), "tree_ash": (.10, .09, .11), "palm": (.20, .42, .10), "mushtree": (.45, .16, .40), "willow": (.24, .40, .14), "mangrove": (.12, .30, .13),
       "kapok": (.09, .31, .10), "fernpalm": (.16, .42, .13), "acacia": (.32, .38, .10), "cactus": (.18, .36, .14), "crag_0": (.30, .29, .31), "crag_1": (.32, .31, .32), "crag_2": (.27, .26, .29), "redrock_0": (.62, .27, .11), "redrock_1": (.62, .27, .11)}
def size(n):
    b = open(os.path.join(MD, n + ".glb"), "rb").read()
    j = json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])
    lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    for m in j["meshes"]:
        for p in m["primitives"]:
            a = j["accessors"][p["attributes"]["POSITION"]]
            lo = np.minimum(lo, a["min"]); hi = np.maximum(hi, a["max"])
    return (hi[0] - lo[0] + hi[2] - lo[2]) * .25, hi[1]
box = {q: size(q) for q in KIND if TREE[q][1] == 1}
wd = np.array([box.get(q, (1, 1))[0] for q in KIND])[k]
ht = np.array([box.get(q, (1, 1))[1] for q in KIND])[k]
rng = np.random.default_rng(4)
tint = np.array([COL.get(q, (.3, .3, .3)) for q in KIND])[k] * rng.uniform(.82, 1.15, (len(rows), 1))
i, r, at = runs(cell(512), np.array([SHAPE.get(q, 0) for q in KIND])[k], far, rng)
wr("rim", mat(sc * wd, sc * ht, np.c_[tint, rng.random(len(rows))])[i]); wr("rim_runs", r); wr("rim_at", at)
json.dump({"arches": arches}, open(os.path.join(D, "wood.json"), "w"))
print("wood", len(rows), "light", len(i), "arches", len(arches), {q: os.path.getsize(os.path.join(D, q + ".gz")) // 1024 for q in ("props", "near", "mid", "rim", "mid_runs", "rim_runs")})
