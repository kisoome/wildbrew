extends Node3D
## A labyrinth is for walking. Something is woven over the top of each: nobody flies in, hops out over the walls or lands on them,
## and nobody is suddenly standing in the middle. Out is always allowed, by whatever door or spell you like.
const LID := 7.7          # above its floor: as high as you get in there. The walls go on a little further
const TOP := 9.3          # and this is where it hangs, over the tops of the walls, so that nobody reads the way from the air
const LOOK := {"maze_snow": [Color("8fd4ff"), Color("f4fdff"), Color("35548f")], "maze_sand": [Color("ffc266"), Color("fff6d0"), Color("8a4a30")], "maze_isle": [Color("8ae6a0"), Color("f2ffd8"), Color("23655a")]}
var all := []             # {n, box, y, gates, mat, node, hits}
var was = null            # where you were a moment ago, if that was all right
var say_t := 0.0
var on := true


func setup() -> void:
	for m in G.terrain.info.mazes:
		var rows: Array = m[6]
		var N := rows.size()
		var mid := func(q: int) -> float: return floorf(q / 2.0) * (m[3] + m[4]) + (m[3] + m[4] * .5 if q % 2 else m[3] * .5)
		var L: float = mid.call(N - 1) + m[3] * .5
		var z := {"n": m[0], "box": Rect2(m[1], m[2], L, L), "y": float(m[5]), "gates": [], "way": float(m[4]), "hits": [], "heat": 0.0}
		for i in N:
			for q in [[i, 0, Vector3(0, 0, -1)], [i, N - 1, Vector3(0, 0, 1)], [0, i, Vector3(-1, 0, 0)], [N - 1, i, Vector3(1, 0, 0)]]:
				if rows[q[1]][q[0]] != "#":
					z.gates.append([Vector3(m[1] + mid.call(q[0]), m[5], m[2] + mid.call(q[1])), q[2]])
		var c: Array = LOOK[m[0]]
		z["mat"] = G.shader_mat("lid", {"col": c[0], "hot": c[1], "deep": c[2], "span": L})
		var n := MeshInstance3D.new()
		n.mesh = _cloth(L)
		n.material_override = z.mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = Vector3(m[1] + L * .5, m[5] + TOP, m[2] + L * .5)
		n.custom_aabb = AABB(Vector3(-L * .5 - 3, -7, -L * .5 - 3), Vector3(L + 6, 9, L + 6))
		add_child(n)
		z["node"] = n
		all.append(z)
		_shown(z)


## one big sheet, and a hem that hangs down outside
func _cloth(L: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var v := Vector3(clampf(i - 1, 0, 24) / 24.0 - .5, 0, clampf(j - 1, 0, 24) / 24.0 - .5) * L
		var e := Vector2(-1 if i == 0 else (1 if i == 26 else 0), -1 if j == 0 else (1 if j == 26 else 0))
		return v + Vector3(e.x * 1.5, -5.0 if e != Vector2.ZERO else 0.0, e.y * 1.5)
	for i in 26:
		for j in 26:
			for q in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				st.add_vertex(at.call(q[0], q[1]))
	st.index()
	return st.commit()


func _shown(z: Dictionary) -> void:
	var l := []
	for i in 4:
		l.append(z.hits[i] if i < z.hits.size() else Vector4(0, 0, 0, 9))
	z.mat.set_shader_parameter("hits", l)


func _process(dt: float) -> void:
	say_t -= dt
	var p: Vector3 = G.player.global_position
	for z in all:
		z.heat = move_toward(z.heat, 1.0 if within(z, p) else 0.0, dt * 3.0)
		z.mat.set_shader_parameter("mine", z.heat)
		if z.hits.is_empty():
			continue
		for i in z.hits.size():
			z.hits[i].w += dt
		z.hits = z.hits.filter(func(h): return h.w < 1.6)
		_shown(z)


func within(z: Dictionary, p: Vector3) -> bool:
	return z.box.grow(-1.0).has_point(Vector2(p.x, p.z)) and p.y < z.y + TOP - .1 and p.y > z.y - 60.0


## is anybody's way over this place barred? For whoever wants to know from where
func at(p: Vector3):
	for z in all:
		if within(z, p):
			return z
	return null


## where you may really be, if this is where you were going. head: how tall you are
func hold(np: Vector3, head: float) -> Vector3:
	if not on or G.duel.on:
		was = null
		return np
	for z in all:
		if absf(np.x - z.box.get_center().x) > 400 or absf(np.z - z.box.get_center().y) > 400:
			continue
		var top: float = z.y + LID
		var lid: float = z.y + TOP
		var old: Vector3 = np if was == null else was
		var in0 := within(z, old)
		var in1 := within(z, np)
		if in0 and np.distance_to(old) < 3.0:      # walking about in it, or trying to leave by the ceiling
			if z.box.has_point(Vector2(np.x, np.z)) and np.y + head > top - .1:
				var roof := top - .1 - head
				if np.y - roof < 4.0:
					_hit(z, Vector3(np.x, top, np.z), "The weave holds. This one has to be walked")
					np.y = maxf(roof, G.terrain.walk(np.x, np.z, z.y))
					G.player.vel.y = minf(G.player.vel.y, -2.0)
		elif in0 and in1:      # a hop straight through the hedge does not count
			_hit(z, Vector3(np.x, top, np.z), "The maze puts you back where you were")
			np = old
			G.player.vel = Vector3.ZERO
		elif in1 and was != null:
			var g = null
			for q in z.gates:
				if g == null or np.distance_to(q[0]) < np.distance_to(g[0]):
					g = q
			if Vector2(np.x - g[0].x, np.z - g[0].z).length() > z.way * .5 + 3.5 or old.distance_to(np) > 12.0 or old.y > lid - .5:
				_hit(z, Vector3(np.x, top, np.z), "The maze only lets you in by its gates")
				if old.distance_to(np) > 12.0:      # from far away: it sets you down at the door
					np = G.terrain.at(g[0] + g[1] * 7.0) + Vector3(0, .1, 0)
					G.player.vel = Vector3.ZERO
				elif old.y > lid - .5:
					np = _fling(z, np, lid)
				else:
					np = old
					G.player.vel = (g[1] if z.box.grow(-3).has_point(Vector2(np.x, np.z)) else (np - Vector3(z.box.get_center().x, np.y, z.box.get_center().y)).normalized()) * 5.0
		elif z.box.has_point(Vector2(np.x, np.z)) and np.y < lid + .4 and np.y > z.y - 2.0 and old.y >= lid - .5 and np.distance_to(old) < 12.0:
			np = _fling(z, np, lid)
	was = np
	return np


## from above it is a drum
func _fling(z: Dictionary, np: Vector3, top: float) -> Vector3:
	var P = G.player
	_hit(z, Vector3(np.x, top, np.z), "The maze only lets you in by its gates")
	var c: Vector2 = z.box.get_center()
	var o := Vector3(np.x - c.x, 0, np.z - c.y)
	o = Vector3(signf(o.x), 0, 0) if absf(o.x) > absf(o.z) else Vector3(0, 0, signf(o.z) if o.z != 0 else 1.0)
	P.vel = o * 15.0 + Vector3(0, clampf(absf(P.vel.y) * .75, 11.0, 24.0), 0)
	P.push_t = P.t + .35
	P.air = true
	np.y = top + .55
	return np


func _hit(z: Dictionary, p: Vector3, t: String) -> void:
	if z.hits.is_empty() or z.hits[-1].w > .22:
		z.hits.append(Vector4(p.x, p.y, p.z, 0.0))
		if z.hits.size() > 4:
			z.hits.pop_front()
		Sfx.at("chime", p, 2, .62)
		Sfx.at("shing", p, -8, .5)
	if say_t <= 0:
		say_t = 5.0
		G.ui.toast(t, LOOK[z.n][0].lerp(Color.WHITE, .4))
