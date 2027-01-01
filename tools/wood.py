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
    for x, z, r in json.load(open(f)) + land.get("isle", {}).get("clear", []):
        keep &= np.hypot(rows[:, 1] - x, rows[:, 3] - z) > r
    print("cleared", int((~keep).sum()))
    rows = rows[keep]
GREAT = ["great_oak", "great_gold", "great_pine", "great_snow"]
was = json.load(open(os.path.join(D, "wood.json"))) if os.path.exists(os.path.join(D, "wood.json")) else {}
if not was.get("grown") and "great_oak" in TREE:
    # what land.py plants is a young wood. Most of it grows a little, some a lot, and here and there stands one that was old when the map was young
    KIND += [q for q in GREAT if q not in KIND]
    r_ = np.random.default_rng(77)
    nm = np.array(KIND)[rows[:, 0].astype(int)]
    woody = np.char.startswith(nm, "tree") | np.isin(nm, ["birch", "birch_gold", "maple", "kapok", "palm", "willow", "mangrove", "mushtree", "acacia", "fernpalm"])
    pads = np.array([q[:3] for q in land["pads"].values()], float)
    room = np.min(np.hypot(rows[:, 1, None] - pads[None, :, 0], rows[:, 3, None] - pads[None, :, 1]) - pads[None, :, 2], 1)      # not into anybody's kitchen
    u = r_.random(len(rows))
    rows[:, 4] *= np.where(woody, np.interp(u, [0, .55, .85, .97, 1], [1.0, 1.35, 1.75, 2.2, 2.7]) * np.where(room < 14, np.interp(room, [2, 14], [.8, 1]), 1), 1)
    bio = np.frombuffer(gzip.open(os.path.join(D, "biome.gz")).read(), np.uint8).reshape(1024, 1024)
    into = {"tree_oak": 0, "tree_oak2": 0, "tree_tall": 0, "tree_blossom": 0, "tree_autumn": 1, "maple": 1, "tree_pine": 2, "tree_snow": 3}
    lvl_x, lvl_z = rows[:, 1], rows[:, 3]
    taken, dead = [], np.zeros(len(rows), bool)
    for i in r_.permutation(np.flatnonzero(np.isin(nm, list(into)) & (room > 26))):
        if len(taken) >= 760:
            break
        p = rows[i, [1, 3]]
        forest = bio[int((p[1] + 4096) / 8), int((p[0] + 4096) / 8)]
        gap = 54 if nm[i] in ("tree_oak2", "tree_tall", "tree_pine") else 88
        if taken and np.min(np.hypot(*(np.array(taken) - p).T)) < gap:
            continue
        taken.append(p)
        rows[i, 0] = KIND.index(GREAT[into[nm[i]]])
        rows[i, 4] = r_.uniform(.72, 1.22)
        rows[i, 2] -= .35
        d_ = np.hypot(rows[:, 1] - p[0], rows[:, 3] - p[1])
        dead |= (d_ < 6.5) & (d_ > .01)
    rows = rows[~dead]
    land["kinds"] = KIND
    json.dump(land, open(os.path.join(D, "land.json"), "w"))
    print("great ones", len(taken), "made room", int(dead.sum()))
k = rows[:, 0].astype(int)
big = np.isin(k, [i for i, q in enumerate(KIND) if q.startswith("titanwood")])      # the giants come in three sizes: one can stand on them, and every size needs a shape of its own
rows[big, 4] = np.round(rows[big, 4] * 5) / 5
cell = lambda s: ((rows[:, 3] + 4096) // s).astype(int) * (8192 // s) + ((rows[:, 1] + 4096) // s).astype(int)
o = np.lexsort((k, cell(64)))
rows = rows[o]; k = k[o]
c = cell(64)
first = np.searchsorted(c, np.arange(128 * 192 + 1)).astype("<i4")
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
out = ~np.isin(k, [KIND.index(q) for q in ("reeds", "bones", "c_wheat", "c_cabbage", "c_pumpkin", "c_corn", "scarecrow") if q in KIND])      # bushes and rocks too: those are pictures out there
i, r, at = runs(cell(256), k, out)
wr("mid", mat(sc, sc, np.c_[np.zeros((len(rows), 2)), k, np.full(len(rows), 2)])[i]); wr("mid_runs", r); wr("mid_at", at)
# the horizon, in blocks of 512 m, in no order at all: so that half of them will do further out
rng = np.random.default_rng(4)
i, r, at = runs(cell(512), np.zeros(len(rows), int), far, rng)
wr("rim", mat(sc, sc, np.c_[np.zeros((len(rows), 2)), k, np.zeros(len(rows))])[i]); wr("rim_runs", r); wr("rim_at", at)
json.dump({"arches": arches, "grown": 1}, open(os.path.join(D, "wood.json"), "w"))
print("wood", len(rows), "light", len(i), "arches", len(arches), {q: os.path.getsize(os.path.join(D, q + ".gz")) // 1024 for q in ("props", "near", "mid", "rim", "mid_runs", "rim_runs")})
