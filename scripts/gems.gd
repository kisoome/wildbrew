extends Node3D
## Mana crystals grow inside a certain kind of stone: dark, round, split open, with something blue looking out of the crack.
## Hit one until it breaks. Where they stand is worked out from the map itself, so everybody finds the same ones, and a
## stone that is broken has grown back a day later. Spells are brewed with crystals, legends with scrolls: both lie in here.
const CELL := 128.0
const SEEN := 200.0
const RICH := ["peaks", "canyon", "volcano", "desert"]
var NEXT := []
var W
var cells := {}      # square -> the numbers of the stones in it
var at := {}         # number -> {p, ry, s, n, hp, e, amt}
var back := {}       # number -> when it is whole again
var tick := 0.0


func setup(w) -> void:
	W = w
	for z in range(-2, 3):
		for x in range(-2, 3):
			NEXT.append(Vector2i(x, z))
	NEXT.sort_custom(func(a, b): return a.length_squared() < b.length_squared())


## --------------------------------------------------------- where they are
func _square(c: Vector2i) -> void:
	if cells.has(c):
		return
	cells[c] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c) ^ 90721
	var T = G.terrain
	var mid := Vector2((c.x + .5) * CELL, (c.y + .5) * CELL)
	if absf(mid.x) > 4000 or mid.y < -4000 or mid.y > 8180:
		return
	var n: int = (1 if rng.randf() < .7 else 0) + (1 if T.biome_at(mid.x, mid.y) in RICH and rng.randf() < .6 else 0)
	for k in n:
		for t in 8:
			var p: Vector3 = T.at(Vector3(mid.x + rng.randf_range(-.5, .5) * CELL, 0, mid.y + rng.randf_range(-.5, .5) * CELL))
			var ry := rng.randf() * TAU
			var big := rng.randf() < .22
			if p.y < 1.0 or T.normal(p.x, p.z).y < .8 or T.pond(p.x, p.z) > p.y + .05 or W.in_lava(p) or T.dist_path(p) < 3.0 or W.push_out(p, 1.4).distance_to(p) > .1:
				continue
			if W.B.list.any(func(b): return b.p.distance_to(p) < b.r + 3.0) or W.chests.any(func(q): return q.p.distance_to(p) < 3.0):
				continue
			var id := (c.x + 40) * 1000 + (c.y + 40) * 10 + k
			_add(id, p, ry, 1.7 if big else rng.randf_range(.85, 1.1), 3 if big else 1)
			cells[c].append(id)
			break


func _add(id: int, p: Vector3, ry: float, s: float, amt: int) -> void:
	at[id] = {"p": p, "ry": ry, "s": s, "n": null, "hp": 46.0 * s * s, "e": W.solid(p, .8 * s, 1.1 * s), "amt": amt}


## a match puts its own ones down. Their numbers are below nought
func put(i: int, p: Vector3) -> void:
	_add(-1 - i, p, i * 2.3, 1.15, 1)
	_show(-1 - i)


func take_away(i: int) -> void:
	var id := -1 - i
	if at.has(id):
		at[id].e.on = false
		if at[id].n:
			at[id].n.queue_free()
		at.erase(id)


func _show(id: int) -> void:
	var q: Dictionary = at[id]
	q.p.y = G.terrain.h(q.p.x, q.p.z)
	q.e.p = q.p
	q.n = G.model("manastone")
	add_child(q.n)
	q.n.position = q.p - Vector3(0, .06 * q.s, 0)
	q.n.rotation.y = q.ry
	q.n.scale = Vector3.ONE * q.s
	G.fx.glint(q.n, 3)


func _process(dt: float) -> void:
	if G.player == null:
		return
	tick -= dt
	if tick > 0:
		return
	tick = .3
	var p: Vector3 = G.player.global_position
	var c := Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))
	var made := 0
	for q in NEXT:      # the one you stand in first
		if made < 3 and not cells.has(c + q):
			_square(c + q)
			made += 1
	for id in at:
		var q: Dictionary = at[id]
		var d: float = Vector2(q.p.x - p.x, q.p.z - p.z).length()
		if back.has(id):
			if back[id] > G.now or d < 45.0 or id < 0:
				continue
			back.erase(id)
			q.hp = 46.0 * q.s * q.s
			q.e.on = true
		if q.n == null and d < SEEN:
			_show(id)
		elif q.n != null and d > SEEN + 25.0 and id >= 0:
			q.n.queue_free()
			q.n = null
		elif q.n != null and d < 90.0:      # the ground went from under it
			var y: float = G.terrain.h(q.p.x, q.p.z)
			if absf(y - q.p.y) > .12:
				q.p.y = y
				q.e.p = q.p
				q.n.create_tween().tween_property(q.n, "position:y", y - .06 * q.s, .25).set_ease(Tween.EASE_IN)


## --------------------------------------------------------- breaking one
func hurt(p: Vector3, r: float, dmg: float) -> void:
	for id in at.keys():
		var q: Dictionary = at[id]
		if back.has(id) or q.n == null:
			continue
		var d: float = (q.p + Vector3(0, .55 * q.s, 0)).distance_to(p)
		if d > r + .95 * q.s:
			continue
		q.hp -= dmg
		if q.hp > 0:
			G.fx.burst(q.p + Vector3(0, .8 * q.s, 0), "ice", 10, 4, .16, .5, 1)
			Sfx.at("block_hi", q.p, -8, .8)
			var tw: Tween = q.n.create_tween()
			tw.tween_property(q.n, "scale", Vector3(1.08, .92, 1.08) * q.s, .05)
			tw.tween_property(q.n, "scale", Vector3.ONE * q.s, .16).set_trans(Tween.TRANS_BACK)
		elif id < 0:
			G.duel.want(-1 - id)
		else:
			G.net.note(1, "gem_", [id], not G.net.applying)
			broke(id)
			for i in q.amt:
				W.drop("crystal", q.p + Vector3(0, .9 * q.s, 0))


## and on every computer it comes apart
func broke(id: int) -> void:
	if id < 0 and at.has(id):
		_shatter(at[id])
		return
	var c := Vector2i(id / 1000 - 40, (id % 1000) / 10 - 40)
	_square(c)
	if not at.has(id) or back.has(id):
		return
	var q: Dictionary = at[id]
	back[id] = G.now + 720.0
	q.e.on = false
	if q.n:
		_shatter(q)
		q.n.queue_free()
		q.n = null


func _shatter(q: Dictionary) -> void:
	var p: Vector3 = q.p + Vector3(0, .5 * q.s, 0)
	G.fx.burst(p, "ice", 40, 8, .3, 1.0, 1)
	G.fx.puffs(p, .7 * q.s, "ice", 8, .9, Color(.46, .46, .60), 1.0, .05)
	G.fx.ring(q.p, 2.6 * q.s, "ice")
	G.fx.light(p, Color("6ae0ff"), 9, 4, .4)
	W.scatter("p_stone0", p, 5, 5.0, Vector3(0, 3, 0), .7 * q.s, Color("7a7694"))
	W.scatter("p_stone2", p, 4, 5.0, Vector3(0, 3, 0), .6 * q.s, Color("7a7694"))
	Sfx.at("rubble", p, 0, 1.2)
	Sfx.at("chime", p, -4, 1.3)


## the land is put back
func reset() -> void:
	for id in back:
		if at.has(id):
			at[id].hp = 46.0 * at[id].s * at[id].s
			at[id].e.on = true
	back.clear()


## --------------------------------------------------------- what they look like in the hand
func crystal() -> Node3D:
	var m := MeshInstance3D.new()
	if not G.mats.has("shard_mesh"):
		G.mats["shard_mesh"] = G.duel._crystal()
	m.mesh = G.mats["shard_mesh"]
	m.material_override = G.kind_mat("crystal")
	m.scale = Vector3.ONE * .8
	var n := Node3D.new()
	n.add_child(m)
	return n


func scroll() -> Node3D:
	var n := Node3D.new()
	var paper: Material = G.shader_mat("toon", {"rim": .3})
	for z in [[.13, .80, Color("f2e2b4"), 0.0], [.16, .06, Color("e8b84a"), .42], [.16, .06, Color("e8b84a"), -.42], [.145, .14, Color("c8384a"), 0.0]]:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = z[0]; cm.bottom_radius = z[0]; cm.height = z[1]; cm.radial_segments = 18
		var st := SurfaceTool.new()
		st.create_from(cm, 0)
		var arr := st.commit_to_arrays()
		var cs := PackedColorArray()
		cs.resize(arr[Mesh.ARRAY_VERTEX].size())
		cs.fill(z[2].srgb_to_linear())
		arr[Mesh.ARRAY_COLOR] = cs
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.mesh = am
		m.material_override = paper
		m.position.y = z[3]
		n.add_child(m)
	n.rotation.z = .5
	n.scale = Vector3.ONE * 1.25
	return n
