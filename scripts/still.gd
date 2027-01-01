extends RefCounted
## The world as a friend's replayed spells see it: solid enough to land on, impossible to change.
## The real changes arrive separately from the computer the spell was cast on.


class Land:
	var hs: PackedFloat32Array:
		get:
			return G.terrain.hs
	var LAVA := 0
	func h(x: float, z: float) -> float: return G.terrain.h(x, z)
	func walk(x: float, z: float, y := 1e9) -> float: return G.terrain.walk(x, z, y)
	func foot(p: Vector3, down := 3.0) -> float: return G.terrain.foot(p, down)
	func built(p: Vector3, up := 1.3, down := 3.0) -> float: return G.terrain.built(p, up, down)
	func under(x: float, z: float, y: float) -> float: return G.terrain.under(x, z, y)
	func open(p: Vector3) -> float: return G.terrain.open(p)
	func clear_way(p: Vector3, dir: Vector3, dist: float, room := .35) -> float: return G.terrain.clear_way(p, dir, dist, room)
	func roofed(p: Vector3) -> bool: return G.terrain.roofed(p)
	func pond(x: float, z: float, y := 1e9) -> float: return G.terrain.pond(x, z, y)
	func pour(_p, _r, _a, _v := Vector3.ZERO, _o := 0.0, _h := false) -> void: pass
	func bore(_a, _b, _r, _s, _n := 0.0) -> void: pass
	func cut(_a, _b, _w, _v, _s, _d := 0) -> void: pass
	func slice(_o, _p, _g, _f, _r := 0.0, _v := Vector2.ZERO, _n := false, _b = null, _a := false): return -1 if _n else null
	func slit(_a, _m) -> void: pass
	func at(p: Vector3) -> Vector3: return G.terrain.at(p)
	func surf(p: Vector3) -> Vector3: return G.terrain.surf(p)
	func normal(x: float, z: float, y := 1e9) -> Vector3: return G.terrain.normal(x, z, y)
	func ray(a: Vector3, b: Vector3, d: float, w := true) -> Vector3: return G.terrain.ray(a, b, d, w)
	func frost(x: float, z: float) -> float: return G.terrain.frost(x, z)
	func scorch(x: float, z: float) -> float: return G.terrain.scorch(x, z)
	func grass(x: float, z: float) -> float: return G.terrain.grass(x, z)
	func blight(x: float, z: float) -> float: return G.terrain.blight(x, z)
	func dist_path(p: Vector3) -> float: return G.terrain.dist_path(p)
	func biome_at(x: float, z: float) -> String: return G.terrain.biome_at(x, z)
	func crater(_p, _r, _d, _m := 0.0) -> void: pass
	func dent(_p, _r, _d) -> void: pass
	func stamp(_p, _h, _y, _d) -> void: pass
	func raise(_p, _r, _a, _d := 0.0, _w := 0.0) -> void: pass
	func trench(_a, _b, _w, _d) -> void: pass
	func carve(_a, _w, _d) -> void: pass
	func lift(_a, _b) -> void: pass
	func dice(_p, _r, _c, _d, _a, _s, _m) -> void: pass
	func daub(_p, _r, _c, _a) -> void: pass
	func heal(_p, _r, _k) -> void: pass


class Embers:
	func spark(_p, _r, _g := 0) -> void: pass
	func ignite(_e) -> void: pass
	func douse(_p, _r) -> void: pass
	func woody(k: String) -> bool: return G.world.fire.woody(k)


class Things:
	var fire := Embers.new()
	var soft := false
	var TREE: Dictionary:
		get:
			return G.world.TREE
	var builds := []
	var items := []
	var LAVA_P: Vector2:
		get:
			return G.world.LAVA_P
	var burning: Array:
		get:
			return G.world.burning
	var debris: Array:
		get:
			return G.world.debris
	var hearts: Array:
		get:
			return G.world.hearts
	func near(p: Vector3, r: float) -> Array: return G.world.near(p, r)
	func can_wake(e: Dictionary) -> bool: return G.world.can_wake(e)
	func scatter(k: String, p: Vector3, n: int, sp: float, push := Vector3.ZERO, s := 1.0, col := Color.WHITE) -> void: G.world.scatter(k, p, n, sp, push, s, col)
	func hurt(_p, _r, _d, _e, _q := Vector3.ZERO) -> void: pass
	func hit_builds(_p, _r, _d, _q) -> void: pass
	func rake(_a, _b, _r, _c, _d, _q := Vector3.ZERO) -> void: pass
	func rebuild(_p, _r) -> void: pass
	func vanish(_e) -> void: pass
	func wipe(_p, _a, _b, _d := Vector3.ZERO, _c := -1.0) -> void: pass
	var edge = null
	var blunt := false
	var halves: Node3D:
		get:
			return G.world.halves
	func fell(_e, _d, _c = null) -> void: pass
	func swipe(_c, _p, _r, _d, _q := Vector3.ZERO, _b := false, _e := "") -> void: pass
	func storey(_b, _c) -> void: pass
	func regrow(_e, _s := true) -> void: pass
	func ignite(_e) -> void: pass
	func drop(_i, _p) -> void: pass
	func drop_gold(_n, _p) -> void: pass
	func lava_at(p: Vector3): return G.world.lava_at(p)
	func in_lava(p: Vector3) -> bool: return G.world.in_lava(p)
	func push_out(p: Vector3, r: float) -> Vector3: return G.world.push_out(p, r)
	func add_prop(k: String, p: Vector3, s := 1.0, ry := 0.0, _l := false) -> Dictionary:
		return {"k": k, "p": p, "s": s, "ry": ry, "on": false, "r": 0.0, "hp": 1.0, "id": -1}
