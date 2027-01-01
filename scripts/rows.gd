extends Node3D
## A thousand houses, built from two dozen. The first of every kind is a real one; the others are copies of it, and only as real as they need to be:
## far off a photograph (flats.gd), nearer one mesh of painted boxes, close by the same pieces the first one is made of,
## and the moment somebody breaks it or wants to go in, loose pieces like any other house.
const SIDES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
const NEAR := 46.0
const INNER := ["t_panel", "t_win", "t_stone"]
const TILES := ["t_roof", "t_thatch", "s_roof"]
var B
var kinds := {}          # kind -> {x, pc, mm, mesh, l, mmi, from, c}
var all := []
var at_ := Vector3(1e9, 0, 0)
var t := 0.0
var shown := []          # those with their real pieces out
var queue := []
var look := {}
var from := 1e9
var away := false


func learn(b: Dictionary, by: Dictionary) -> void:
	var f: Dictionary = b.first
	var K := {"x": f.x, "f": f, "pc": [], "mm": {}, "l": [], "mmi": null, "from": 1e9, "b": b, "r": b.r, "inv": (f.x as Transform3D).affine_inverse()}
	for q in b.pc:
		K.pc.append(q.duplicate())
	for k in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = G.prop_mesh(k, 0.0)
		mm.instance_count = by[k].size()
		for i in by[k].size():
			mm.set_instance_transform(i, K.inv * by[k][i].x)
			mm.set_instance_color(i, by[k][i].col)
			mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
		K.mm[k] = mm
	K["mesh"] = _mesh(K)
	K["shapes"] = _solid(K)
	kinds[f.k] = K


## all its boxes in one
func _mesh(K: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var ix := PackedInt32Array()
	var num := 0
	for q in K.pc:
		if q.k in B.WHOLE:
			continue
		var X: Transform3D = K.inv * B._box(q)
		var s := X.basis.get_scale()
		var col: Color = B._tone(q.k) * q.col
		num += 1
		var what := float(B.PAINT[q.k][0]) if B.PAINT.has(q.k) else 0.0
		for f in 6:
			if q.k in INNER and f != 4 or q.k in TILES and (f < 2 or f == 5):      # sides nobody can see
				continue
			var nn: Vector3 = SIDES[f]
			var u: Vector3 = Vector3.UP if absf(nn.y) < .5 else Vector3.RIGHT
			var w := nn.cross(u)
			var o := v.size()
			var wn := (X.basis.orthonormalized() * nn).normalized()
			for e in [Vector2(-.5, -.5), Vector2(.5, -.5), Vector2(.5, .5), Vector2(-.5, .5)]:
				var p: Vector3 = nn * .5 + u * e.x + w * e.y
				v.append(X * p)
				n.append(wn)
				c.append(col)
				c0.append_array([s.x, s.y, s.z, what])
				c1.append_array([p.x, p.y, p.z, float(f + (num % 4096) * 8)])
			ix.append_array([o, o + 2, o + 1, o, o + 3, o + 2])      # (the side that is looked at is the outer one)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	m.surface_set_material(0, G.shader_mat("town_row", {"rim": 0.0}))
	return m


## what one runs into, as long as nobody has broken it: a block and a roof
func _solid(K: Dictionary) -> Array:
	var f: Dictionary = K.f
	if f.ruin:      # not much of a shape left: piece by piece
		var l := []
		for q in K.pc:
			var sh := BoxShape3D.new()
			sh.size = q.half * 2.0
			var X: Transform3D = K.inv * q.x
			l.append([sh, Transform3D(X.basis.orthonormalized(), X.origin)])
		return l
	var w: float = f.w * .5 + f.out + .12
	var d: float = f.d * .5 + f.out + .12
	var bx := BoxShape3D.new()
	bx.size = Vector3(w * 2, f.top + 2.0, d * 2)
	var r := ConvexPolygonShape3D.new()
	var e := .45
	var y: float = f.top - e * f.rise / d + .12
	r.points = PackedVector3Array([Vector3(-w - .5, y, -d - e), Vector3(w + .5, y, -d - e), Vector3(-w - .5, y, d + e), Vector3(w + .5, y, d + e), Vector3(-w - .5, f.top + f.rise + .3, 0), Vector3(w + .5, f.top + f.rise + .3, 0)])
	return [[bx, Transform3D(Basis(), Vector3(0, f.top * .5 - 1.0, 0))], [r, Transform3D()]]


func copy(k: String, p: Vector3, ry: float) -> Dictionary:
	var K: Dictionary = kinds[k]
	var b: Dictionary = B._new(p, "house", 3)
	b["nap"] = k
	b["X"] = Transform3D(Basis(Vector3.UP, ry), p)
	b.r = K.r
	G.world.B.grown(b)
	_lie(b)
	K.l.append(b)
	all.append(b)
	G.world.homes.append([b.X * Vector3(0, 0, K.f.d * .5 + 1.5), ry])
	return b


func _lie(b: Dictionary) -> void:
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	for q in kinds[b.nap].shapes:
		PhysicsServer3D.body_add_shape(body, q[0].get_rid(), q[1])
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, b.X)
	PhysicsServer3D.body_set_space(body, get_world_3d().space)
	PhysicsServer3D.body_set_collision_layer(body, 1)
	PhysicsServer3D.body_set_collision_mask(body, 0)
	b.body = body


func _exit_tree() -> void:
	for b in all:
		if b.has("nap") and b.body.is_valid():
			PhysicsServer3D.free_rid(b.body)


## is there a house to hit?
func up(b: Dictionary) -> bool:
	return b.alive > 0 or b.has("nap") and not b.has("gone")


## from now on it is made of pieces
func open(b: Dictionary) -> void:
	if not b.has("nap"):
		return
	var K: Dictionary = kinds[b.nap]
	var M: Transform3D = b.X * K.inv
	var R := M.basis
	var gone: bool = b.has("gone")
	PhysicsServer3D.free_rid(b.body)
	b.body = RID()
	b.erase("nap")
	b.erase("gone")
	b["was"] = K
	_bare(b)
	shown.erase(b)
	for q in K.pc:
		var z: Dictionary = q.duplicate()
		z.x = M * q.x
		var m: Basis = z.x.basis.orthonormalized()
		var h: Vector3 = q.half
		z.e = (m.x * h.x).abs() + (m.y * h.y).abs() + (m.z * h.z).abs()
		b.pc.append(z)
	B._finish(b, 900.0)
	if b.has("pic"):      # its picture is taken down when something comes off it
		b["far"] = 900.0
		for n in G.world.flats._whole(b):
			n.visibility_range_end = K.from + 3.0
	at_ = Vector3(1e9, 0, 0)
	if gone:
		for i in b.pc.size():
			B._hide(b, i)


## one that flattens whole quarters: nobody counts the bricks of a house he has never been to
func raze(p: Vector3, r: float) -> void:
	var near_ := 0
	for b in all:
		if b.has("nap") and not b.has("gone") and b.p.distance_to(p) < r:
			if near_ < 5 and G.net.gap(b.p) < 160.0:
				near_ += 1
				open(b)
				continue
			flat(b)
			if G.net.gap(b.p) < 500.0:
				G.fx.dust(b.p + Vector3(0, 2, 0), 5.0)
	at_ = Vector3(1e9, 0, 0)


func flat(b: Dictionary) -> void:
	if not b.has("nap") or b.has("gone"):
		return
	b["gone"] = true
	PhysicsServer3D.body_set_space(b.body, RID())
	_bare(b)
	shown.erase(b)
	_picture(b, false)
	at_ = Vector3(1e9, 0, 0)


func rebuild(p: Vector3, r: float) -> void:
	for b in all:
		if b.has("gone") and b.p.distance_to(p) < r + b.r:
			b.erase("gone")
			PhysicsServer3D.body_set_space(b.body, get_world_3d().space)
			_picture(b, true)
	at_ = Vector3(1e9, 0, 0)


func _picture(b: Dictionary, on: bool) -> void:
	if b.has("pic"):
		G.world.flats.homes.multimesh.set_instance_transform(b.pic, b.px if on else Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(b.p.x, -900, b.p.z)))


## the pictures are ready: every copy gets one (flats.gd). Returns what to hang: [house, where, which, from how far]
func pictures(l: Array) -> Array:
	var out := []
	for j in l:
		if not j.b.has("first"):
			continue
		var K: Dictionary = kinds[j.b.first.k]
		K.from = j.from
		for b in K.l:
			out.append([b, b.X * K.inv * Transform3D(Basis(), j.c), j.id, j.from])
	from = 0.0
	at_ = Vector3(1e9, 0, 0)
	return out


# ------------------------------------------------------------ keeping up
func _bare(b: Dictionary) -> void:
	if b.has("near"):
		b.near.queue_free()
		b.erase("near")


func _dress(b: Dictionary) -> void:
	var K: Dictionary = kinds[b.nap]
	var n := Node3D.new()
	add_child(n)
	n.global_transform = b.X
	for k in K.mm:
		var m := MultiMeshInstance3D.new()
		m.multimesh = K.mm[k]
		if k in ["t_stone", "r_wall"]:
			m.lod_bias = 3.0
		if not k in B.WHOLE:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	if not G.mats.has("row_dark"):
		G.mats["row_dark"] = G.shader_mat("town_row", {"rim": 0.0, "slim": .15})
	var s := MeshInstance3D.new()
	s.mesh = K.mesh
	s.material_override = G.mats["row_dark"]
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.add_child(s)
	b["near"] = n


func _process(dt: float) -> void:
	if all.is_empty() or G.player == null or G.player.cam == null:
		return
	var p: Vector3 = G.player.cam.global_position
	var far_ := p.distance_to(all[0].p) > 3600.0
	if far_ and away:
		return
	away = far_
	var me: Vector3 = G.player.global_position
	t -= dt
	if t < 0.0:
		t = .25
		# somebody at the door: it has to open
		for b in all:
			if b.has("nap") and not b.has("gone"):
				if b.p.distance_squared_to(me) < 160.0 and (b.X * Vector3(0, .8, kinds[b.nap].f.d * .5 + .8)).distance_squared_to(me) < 9.0:
					open(b)
					break
	var moved := p.distance_squared_to(at_)
	if moved < 36.0:
		return
	at_ = p
	var out := {}
	var rim := 0.0
	for k in kinds:
		out[k] = []
	var new_ := 0
	for b in all:
		if not b.has("nap") or b.has("gone"):
			continue
		var d: float = b.p.distance_to(p)
		var K: Dictionary = kinds[b.nap]
		if d < NEAR + b.r * .6:
			if not b.has("near") and (new_ < 3 or moved > 2500.0):
				new_ += 1
				_dress(b)
				shown.append(b)
		elif d > NEAR + b.r * .6 + 8.0 and b.has("near"):
			_bare(b)
			shown.erase(b)
		if not b.has("near") and d < minf(K.from, 900.0) + 16.0:
			out[b.nap].append(b)
	if new_ >= 3:
		at_ = Vector3(1e9, 0, 0)      # the rest of them next time
	for k in kinds:
		var K: Dictionary = kinds[k]
		var l: Array = out[k]
		if K.mmi == null:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = K.mesh
			mm.instance_count = maxi(1, K.l.size())
			K.mmi = MultiMeshInstance3D.new()
			K.mmi.multimesh = mm
			add_child(K.mmi)
		var mm: MultiMesh = K.mmi.multimesh
		K.mmi.visible = not l.is_empty()
		mm.visible_instance_count = l.size()
		var box := AABB(l[0].p if not l.is_empty() else Vector3.ZERO, Vector3.ZERO)
		for i in l.size():
			mm.set_instance_transform(i, l[i].X)
			mm.set_instance_custom_data(i, Color(0, 0, 0, minf(K.from, 900.0) + 10.0))
			box = box.expand(l[i].p)
		K.mmi.custom_aabb = box.grow(26.0)
