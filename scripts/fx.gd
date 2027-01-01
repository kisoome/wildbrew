extends Node3D
## The effects workshop. Everything is cel-shaded: hard-edged colour bands, no soft photo smoke.
var pmats := {}
var smats := {}
var meshes := {}
var lights := []
var trauma := 0.0
var post: ShaderMaterial
var env: Environment
var mood_c := Color.BLACK
var mood_a := 0.0
var mood_goal := 0.0
var mood_until := 0.0
var flash_a := 0.0
var blind := 0.0          # seconds until you can see again
var blind_most := 1.0
var blind_p := Vector3.ZERO      # what you were looking at
var blind_u := Vector2(.5, .5)
var deaf := 0.0
var flash_c := Color.WHITE
var ripple := 0.0
var grey := 0.0
var grey_goal := 0.0
var wave := 0.0
var hurt := 0.0
var hitstop := 0.0
var tone_c := Color.WHITE
var tone_a := 0.0
var tone_goal := 0.0
var tone_until := 0.0
var comics := []          # frames still to be shown: [style, paper, pen, seconds]
var comic_t := 0.0
var comic_p := Vector3.ZERO
var zone: MeshInstance3D  # another place laid over this one
var zone_t := 0.0
var noise_im: Image       # what the sky makes its clouds of
var sun_open := 0.0       # how much of the sun gets through to the eye
var sun_goal := 0.0
var sun_next := 0.0
var texts := []
var glints := {}
const RIB := preload("res://scripts/ribbon.gd")
var sea      # what it looks like down there


func setup() -> void:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = .009
	n.fractal_octaves = 5
	var im := n.get_seamless_image(512, 512)
	im.convert(Image.FORMAT_L8)
	noise_im = im.duplicate()
	im.generate_mipmaps()
	RenderingServer.global_shader_parameter_set("noise_tex", ImageTexture.create_from_image(im))
	sea = preload("res://scripts/deeps.gd").new()
	add_child(sea)
	for i in 10:
		var l := OmniLight3D.new()
		l.visible = false
		l.shadow_enabled = false
		add_child(l)
		lights.append({"n": l, "t": 0.0, "life": 1.0, "e": 0.0})


func pal(el: String) -> Array:
	if D.EL.has(el):
		var e: Dictionary = D.EL[el]
		return [e.hot, e.mid, e.edge]
	return [Color.WHITE, Color(.8, .8, .8), Color(.4, .4, .5)]


func pal2(a: String, b: String) -> Array:
	var p := pal(a)
	if b == "" or b == a:
		return p
	var q := pal(b)
	return [p[0].lerp(q[0], .5), p[1], q[1]]


func orb_mat(c: Array, tail := 1.0, rough := .28, pw := 2.0, gloss := 0.0) -> ShaderMaterial:
	return G.shader_mat("orb", {"hot": c[0], "mid": c[1], "edge": c[2], "tail": tail, "rough": rough, "power": pw, "gloss": gloss})


func swirl_mat(c: Array, p := {}) -> ShaderMaterial:
	var d := {"hot": c[0], "mid": c[1], "edge": c[2]}
	d.merge(p, true)
	return G.shader_mat("swirl", d)


func gold_mat() -> Material:
	if not smats.has("gold"):
		var m: ShaderMaterial = G.shader_mat("toon", {"spec_amt": 3.0, "tint": Color(1, .72, .15, 1), "rim": 1.0, "emit": .4})
		m.next_pass = G.outline()
		smats["gold"] = m
	return smats["gold"]


func sphere() -> Mesh:
	if not meshes.has("sph"):
		var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 32; s.rings = 18
		meshes["sph"] = s
	return meshes["sph"]


func mi(m: Mesh, mat: Material, p := Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(n)
	if parent:
		n.position = p
	else:
		n.global_position = p
	return n


## surface of revolution with UVs, radius given by a callable(t)
func lathe(key: String, f: Callable, hgt: float, seg := 40, rings := 18) -> Mesh:
	if meshes.has(key):
		return meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings + 1:
		var t := float(r) / rings
		for s in seg + 1:
			var a := s * TAU / seg
			st.set_uv(Vector2(float(s) / seg, t))
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(cos(a) * f.call(t), t * hgt, sin(a) * f.call(t)))
	for r in rings:
		for s in seg:
			var i := r * (seg + 1) + s
			for q in [i, i + 1, i + seg + 1, i + 1, i + seg + 2, i + seg + 1]:
				st.add_index(q)
	st.generate_normals()
	meshes[key] = st.commit()
	return meshes[key]


func disc_mesh() -> Mesh:
	if meshes.has("disc"):
		return meshes["disc"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 17:
		for s in 49:
			var a := s * TAU / 48.0
			st.add_vertex(Vector3(cos(a), 0, sin(a)) * (r / 16.0))
	for r in 16:
		for s in 48:
			var i := r * 49 + s
			for q in [i, i + 1, i + 49, i + 1, i + 50, i + 49]:
				st.add_index(q)
	meshes["disc"] = st.commit()
	return meshes["disc"]


func crescent() -> Mesh:
	if meshes.has("cres"):
		return meshes["cres"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		var t := i / 24.0
		var a := lerpf(-1.25, 1.25, t)
		var w := .42 * sin(t * PI)
		st.set_uv(Vector2(0, t)); st.set_color(Color.WHITE); st.add_vertex(Vector3(sin(a), 0, 1.0 - cos(a)) )
		st.set_uv(Vector2(1, t)); st.set_color(Color.WHITE); st.add_vertex(Vector3(sin(a) * (1.0 - w * .55), 0, 1.0 - cos(a) + w))
	for i in 24:
		var j := i * 2
		for q in [j, j + 1, j + 2, j + 1, j + 3, j + 2]:
			st.add_index(q)
	meshes["cres"] = st.commit()
	return meshes["cres"]


func free_later(n: Node, t: float) -> void:
	var w: WeakRef = weakref(n)
	get_tree().create_timer(t, false).timeout.connect(func():
		var q = w.get_ref()
		if q:
			q.queue_free())


# ------------------------------------------------------------ particles
func _pmat(key: String, f: Callable) -> ParticleProcessMaterial:
	if not pmats.has(key):
		var m := ParticleProcessMaterial.new()
		m.gravity = Vector3.ZERO
		f.call(m)
		pmats[key] = m
	return pmats[key]


func _curve(a: Array) -> CurveTexture:
	var k := "c" + str(a)
	if not smats.has(k):
		var c := Curve.new()
		for i in range(0, a.size(), 2):
			c.add_point(Vector2(a[i], a[i + 1]))
		var t := CurveTexture.new()
		t.curve = c
		smats[k] = t
	return smats[k]


func _grad(cols: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, .35, .8, 1.0])
	g.colors = PackedColorArray([cols[0], cols[1], cols[2], Color(cols[2], 0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func quad(shape: int, board := true, pw := 1.7) -> QuadMesh:
	var k := "q%d%s%.1f" % [shape, board, pw]
	if not meshes.has(k):
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.material = G.shader_mat("spark", {"shape": shape, "board": board, "power": pw})
		meshes[k] = q
	return meshes[k]


func _ps(mat: ParticleProcessMaterial, m: Mesh, n: int, life: float, once := true) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.process_material = mat
	g.draw_pass_1 = m
	g.amount = maxi(1, n)
	g.lifetime = life
	g.one_shot = once
	g.explosiveness = .94 if once else 0.0
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3.ONE * -30, Vector3.ONE * 60)
	g.speed_scale = 1.0
	g.add_to_group("ps")
	return g


## pop of elemental sparks
func burst(p: Vector3, el: String, n := 24, speed := 6.0, size := .28, life := .8, shape := -1, cols := []) -> void:
	var sh: int = shape if shape >= 0 else (D.EL[el].part if D.EL.has(el) else 0)
	var c := cols if cols.size() > 0 else pal(el)
	var gv: float = D.EL[el].g if D.EL.has(el) else -6.0
	var key := "b%s%d%.1f%.2f%s" % [el, sh, snappedf(speed, 1.5), snappedf(size, .06), str(cols.size())]
	var m := _pmat(key, func(m):
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = size
		m.direction = Vector3.UP
		m.spread = 180.0 if gv >= -4 else 85.0
		m.initial_velocity_min = speed * .35
		m.initial_velocity_max = speed * 1.15
		m.damping_min = speed * .5
		m.damping_max = speed * 1.0
		m.gravity = Vector3(0, gv, 0)
		m.scale_min = size * .45
		m.scale_max = size * 1.3
		m.angle_min = -180.0
		m.angle_max = 180.0
		m.angular_velocity_min = -220.0
		m.angular_velocity_max = 220.0
		m.scale_curve = _curve([0, .4, .12, 1, 1, 0])
		m.color_ramp = _grad(c))
	var g := _ps(m, quad(sh), n, life)
	add_child(g)
	g.global_position = p
	g.emitting = true
	free_later(g, life + .4)


## fast streaks aligned to velocity
func streaks(p: Vector3, el: String, n := 16, speed := 16.0, size := .5, life := .4, dir := Vector3.ZERO) -> void:
	var key := "s%s%.0f%.1f%s" % [el, speed, size, dir == Vector3.ZERO]
	var m := _pmat(key, func(m):
		m.direction = Vector3.UP
		m.spread = 180.0 if dir == Vector3.ZERO else 35.0
		m.initial_velocity_min = speed * .4
		m.initial_velocity_max = speed
		m.damping_min = speed * 1.6
		m.damping_max = speed * 2.2
		m.scale_min = size * .5
		m.scale_max = size
		m.scale_curve = _curve([0, 1, 1, 0])
		m.color_ramp = _grad(pal(el)))
	var g := _ps(m, quad(2, false, 2.6), n, life)
	g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	add_child(g)
	g.global_position = p
	if dir != Vector3.ZERO:
		g.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	g.emitting = true
	free_later(g, life + .3)


## continuous emitter you attach to something
func stream(parent: Node3D, el: String, rate := 40, size := .3, life := .7, speed := 1.2, radius := .2, shape := -1) -> GPUParticles3D:
	var sh: int = shape if shape >= 0 else D.EL[el].part
	var key := "t%s%d%.2f%.1f%.1f" % [el, sh, size, speed, radius]
	var gv: float = D.EL[el].g
	var m := _pmat(key, func(m):
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = radius
		m.spread = 180.0
		m.initial_velocity_min = speed * .3
		m.initial_velocity_max = speed
		m.gravity = Vector3(0, gv * .45, 0)
		m.scale_min = size * .4
		m.scale_max = size * 1.2
		m.angle_max = 360.0
		m.scale_curve = _curve([0, .5, .15, 1, 1, 0])
		m.color_ramp = _grad(pal(el)))
	var g := _ps(m, quad(sh), int(rate * life) + 1, life, false)
	parent.add_child(g)
	return g


## cel explosion cloud built of melting spheres
func puffs(p: Vector3, r: float, el: String, n := 14, life := 1.1, smoke := Color(.20, .16, .22), up := 1.0, hot := .16) -> void:
	var c := pal(el)
	if hot < 0:   # plain dust: nothing in it ever glowed
		c = [smoke, smoke.darkened(.14), smoke]
	var key := "p%s%.1f%.1f" % [el, snappedf(r, .5), up]
	var m := _pmat(key, func(m):
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = r * .35
		m.direction = Vector3.UP
		m.spread = 95.0
		m.initial_velocity_min = r * .9
		m.initial_velocity_max = r * 2.6
		m.damping_min = r * 2.4
		m.damping_max = r * 3.6
		m.gravity = Vector3(0, up * 1.6, 0)
		m.scale_min = r * .26
		m.scale_max = r * .60
		m.scale_curve = _curve([0, .25, .10, .85, .4, 1.0, 1, .72]))
	var mk := "pm%s%s%s" % [el, smoke.to_html(), "d" if hot < 0 else ""]
	if not meshes.has(mk):
		var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 28; s.rings = 15
		s.material = G.shader_mat("puff", {"hot": c[0], "mid": c[1], "smoke": smoke, "hot_t": hot, "smoke_t": hot + .24})
		meshes[mk] = s
	var g := _ps(m, meshes[mk], n, life)
	add_child(g)
	g.global_position = p
	g.emitting = true
	free_later(g, life + .4)


func dust(p: Vector3, r: float) -> void:
	var g: float = G.terrain.h(p.x, p.z)
	var c := Color(.8, .86, .95) if g > 28 and G.terrain.biome_at(p.x, p.z) == "peaks" else Color(.62, .52, .42)
	var mk := "pmdust%s" % c.to_html()
	var m := _pmat("pdust%.1f" % snappedf(r, .5), func(m):
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = r * .4
		m.direction = Vector3.UP
		m.spread = 88.0
		m.initial_velocity_min = r * .8
		m.initial_velocity_max = r * 2.0
		m.damping_min = r * 2.0
		m.damping_max = r * 3.0
		m.scale_min = r * .18
		m.scale_max = r * .42
		m.scale_curve = _curve([0, .3, .2, 1, 1, .5]))
	if not meshes.has(mk):
		var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 16; s.rings = 9
		s.material = G.shader_mat("puff", {"hot": c, "mid": c, "smoke": c, "hot_t": -1.0, "smoke_t": -.5, "power": 1.0})
		meshes[mk] = s
	var q := _ps(m, meshes[mk], 10, 1.2)
	add_child(q)
	q.global_position = p
	q.emitting = true
	free_later(q, 1.6)


func flames(p: Vector3, r: float) -> GPUParticles3D:
	var m := _pmat("fl%.1f" % snappedf(r, .4), func(m):
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = r
		m.direction = Vector3.UP
		m.spread = 12.0
		m.initial_velocity_min = 1.2
		m.initial_velocity_max = 3.0
		m.gravity = Vector3(0, 2.5, 0)
		m.scale_min = .28 * r
		m.scale_max = .55 * r
		m.scale_curve = _curve([0, .3, .2, 1, 1, .1]))
	if not meshes.has("flm"):
		var s := SphereMesh.new(); s.radius = 1; s.height = 2.6; s.radial_segments = 14; s.rings = 8
		s.material = G.shader_mat("puff", {"hot_t": .28, "smoke_t": .72})
		meshes["flm"] = s
	var g := _ps(m, meshes["flm"], 16, .9, false)
	add_child(g)
	g.global_position = p
	return g


# ------------------------------------------------------------ building blocks
func tween_mat(m: ShaderMaterial, k: String, a: float, b: float, t: float, delay := 0.0) -> void:
	var f := func(v): m.set_shader_parameter(k, v)
	m.set_shader_parameter(k, a)
	var tw := create_tween()
	if delay > 0:
		tw.tween_interval(delay)
	tw.tween_method(f, a, b, t)


func decal(p: Vector3, r: float, pat: int, el: String, life := 1.0, grow := 0.0, pw := 2.0, cols := []) -> MeshInstance3D:
	var c := cols if cols.size() > 0 else pal(el)
	var m: ShaderMaterial = G.shader_mat("decal", {"pat": pat, "col": c[1], "col2": c[0], "power": pw, "thin": minf(.11, 2.6 / maxf(r, 1.0))})
	var n := mi(disc_mesh(), m, Vector3(p.x, 0, p.z))
	n.scale = Vector3(r, 1, r)
	n.custom_aabb = AABB(Vector3(-1, -60, -1), Vector3(2, 180, 2))
	tween_mat(m, "prog", 0.0, 1.0, life)
	if grow > 0:
		tween_mat(m, "grow", .02, 1.0, grow)
	free_later(n, life)
	return n


## ground ripple + standing ring of ribbon
func ring(p: Vector3, r: float, el: String, life := .5, tall := .35) -> void:
	var g: Vector3 = G.terrain.surf(p)
	if p.y - g.y > 5.0 + r * .15:      # up in the air there is no ground to run along
		g = p
	else:
		decal(p, r, 1, el, life)
	var f := func(t): return 1.0 + t * .10
	var c: Array = pal(el)
	var m: ShaderMaterial = G.shader_mat("gust", {"col": c[1], "hot": c[0]})
	var n := mi(lathe("ring", f, 1.0, 56, 5), m, g + Vector3(0, -.2, 0))
	n.scale = Vector3(.2, r * tall, .2)
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(r, r * tall * .35, r), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween_mat(m, "prog", 0.0, 1.0, life * .75, life * .25)
	free_later(n, life)


func pillar(p: Vector3, r: float, hgt: float, el: String, life := .8, pw := 2.2) -> MeshInstance3D:
	var f := func(t): return 1.0 - .12 * sin(t * PI) + .25 * pow(1.0 - t, 6.0)
	var m := swirl_mat(pal(el), {"rep": Vector2(3, 2.0), "scroll": Vector2(.2, -2.2), "twist": .8, "fade_b": .3, "cut": .34, "power": pw})
	var n := mi(lathe("pil", f, 1.0, 32, 10), m, p)
	n.scale = Vector3(r * .1, hgt, r * .1)
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(r, hgt, r), minf(.18, life * .3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(life * .35)
	tw.tween_property(n, "scale", Vector3(r * .05, hgt, r * .05), life * .35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	free_later(n, life)
	return n


func dome(p: Vector3, r: float, col: Color, life := .45, mode := 1.0, st := 1.0) -> MeshInstance3D:
	var m: ShaderMaterial = G.shader_mat("hole", {"mode": mode, "col": col, "strength": st})
	var n := mi(sphere(), m, p)
	n.scale = Vector3.ONE * r * .1
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * r, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween_mat(m, "strength", st, 0.0, life)
	free_later(n, life)
	return n


func bolt(a: Vector3, b: Vector3, el := "storm", w := .16, life := .22, branches := 3, jag := .11) -> void:
	var c := pal(el)
	arc(fork(a, b, branches, jag * 1.2), w * .62, [c[0], Color(.46, .50, 1) if el == "storm" else c[1]], life * 1.3)


## a crooked line from a to b, crooked at every size
func crook(a: Vector3, b: Vector3, jag := .16) -> PackedVector3Array:
	var l := PackedVector3Array([a, b])
	var L := a.distance_to(b)
	var least := maxf(minf(.7, L * .10), L / 34.0)
	while L > least and l.size() < 70:
		var q := PackedVector3Array()
		for i in l.size() - 1:
			var d := l[i + 1] - l[i]
			q.append(l[i])
			q.append(l[i] + d * randf_range(.4, .6) + (G.rv(1.0).slide(d.normalized()) * d.length() * jag if d.length() > .001 else Vector3.ZERO))
		q.append(l[l.size() - 1])
		l = q
		L *= .5
	return l


## the same with branches: a list of [points, thickness, when it starts, when it ends]
func fork(a: Vector3, b: Vector3, branches := 3, jag := .16) -> Array:
	var m := crook(a, b, jag)
	var out := [[m, 1.0, 0.0, 1.0]]
	for i in branches:
		var t := randf_range(.12, .8)
		var s := m[int(t * (m.size() - 1))]
		out.append([crook(s, s + (b - a) * randf_range(.12, .32) + G.rv(a.distance_to(b) * .18), jag), .5, t, minf(1.0, t + .3)])
	return out


## lightning, as many strokes as you like in one go. grow: seconds until the last of it is lit
func arc(paths: Array, w: float, cols: Array, life := .45, grow := .0, jit := .3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for q in paths:
		var l: PackedVector3Array = q[0]
		var c := l.size()
		for i in c:
			var d := (l[mini(i + 1, c - 1)] - l[maxi(i - 1, 0)]).normalized()
			var u := float(i) / (c - 1)
			for s in 2:
				st.set_normal(d)
				st.set_uv(Vector2(s, lerpf(q[2], q[3], u)))
				st.set_uv2(Vector2(q[1] * (1.0 - .72 * u * u), minf(1.0, minf(i, c - 1 - i))))
				st.add_vertex(l[i])
			if i > 0:
				for k in [n - 2, n - 1, n, n - 1, n + 1, n]:
					st.add_index(k)
			n += 2
	var mt: ShaderMaterial = G.shader_mat("arc", {"hot": cols[0], "col": cols[1], "w": w, "jit": jit})
	var m := mi(st.commit(), mt)
	m.global_transform = Transform3D.IDENTITY
	m.extra_cull_margin = 60
	if grow > 0:
		tween_mat(mt, "head", 0.0, 1.05, grow)
	tween_mat(mt, "fade", 0.0, 1.0, life * .6, grow + life * .4)
	free_later(m, grow + life)
	return m


func trail(target: Node3D, el: String, w := .4, n := 20, life := .4, tube := false, cols := []) -> Node:
	var t := RIB.new()
	t.target = target
	t.width = w
	t.length = n
	t.life = life
	t.tube = tube
	var c := cols if cols.size() > 0 else pal(el)
	t.material_override = swirl_mat(c, {"rep": Vector2(1.0 if not tube else 2.0, 1.4), "scroll": Vector2(.1, -1.8), "twist": .4, "fade_a": .0, "fade_b": .6 if not tube else .15, "side": .28 if not tube else 0.0, "cut": .28 if not tube else .20, "power": 1.7})
	add_child(t)
	return t


## a quick arc of stolen life or light between two points
func trail_between(a: Vector3, b: Vector3, el: String) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = a
	trail(n, el, .18, 18, .3)
	var m := (a + b) * .5 + G.rv(1.2) + Vector3(0, .8, 0)
	var f := func(t): n.global_position = a.lerp(m, t).lerp(m.lerp(b, t), t)
	var tw := create_tween()
	tw.tween_method(f, 0.0, 1.0, .3)
	tw.tween_callback(n.queue_free)


func tornado(r: float, hgt: float, el: String, cols := []) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var c := cols if cols.size() > 0 else pal(el)
	for i in 3:
		var k := [1.0, .74, 1.3][i] as float
		var f := func(t): return (.16 + .30 * t + .62 * t * t * t) * k
		var m := swirl_mat(c, {"rep": Vector2(2.0, .8 + i * .3), "scroll": Vector2(-1.5 - i * .5, -.35), "twist": 3.2 - i * .5, "cut": [.52, .46, .60][i], "fade_a": .03, "fade_b": .22, "power": 1.6, "wob": .45})
		var n := mi(lathe("tor%d" % i, f, 1.0, 40, 24), m, Vector3.ZERO, root)
		n.scale = Vector3(r, hgt, r)
	var s := stream(root, el, 60, .35, 1.1, 5.0, r * .5)
	s.position.y = 1.0
	return root


## the all-purpose explosion. r is roughly its reach in metres
func boom(p: Vector3, r: float, el: String, el2 := "") -> void:
	var c := pal2(el, el2)
	light(p + Vector3(0, r * .3, 0), c[1], r * 4.0, 7.0, .45)
	flash_ball(p, r * .42, c)
	burst(p, el, int(14 + r * 7), r * 2.6, .16 + r * .06, .9)
	if el2 != "" and el2 != el:
		burst(p, el2, int(8 + r * 5), r * 2.2, .16 + r * .06, 1.0)
	streaks(p, el, int(10 + r * 3), 8 + r * 3.5, .35 + r * .12, .38)
	var g: Vector3 = G.terrain.surf(p)
	if p.y - g.y < r:
		ring(g, r * 1.5, el, .32 + r * .035)
	if r > 1.6:
		var smoky := el in ["fire", "earth", "metal", "arcane", "blood"]
		puffs(p, r * .8, el, int(10 + r * 1.3), .75 + r * .07, Color(.20, .16, .22) if smoky else c[2].lerp(Color.WHITE, .15))
		dome(p, r * 1.7, c[1], .35 + r * .02)
		shake(minf(.75, r * .065), p)
	if r > 4.0:
		hitstop = maxf(hitstop, .045)
	Sfx.at("boom_l" if r > 8 else ("boom_m" if r > 3.5 else "boom_s"), p, minf(8, r * .9) - 1)


func flash_ball(p: Vector3, r: float, c: Array) -> void:
	var m := orb_mat([Color(1.3, 1.27, 1.15), c[0], c[1]], 0.0, .35, 1.4)
	var n := mi(sphere(), m, p)
	n.scale = Vector3.ONE * r * .3
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * r, .12).set_ease(Tween.EASE_OUT)
	tween_mat(m, "prog", 0.0, 1.0, .20, .05)
	free_later(n, .26)


func wave_go() -> void:
	var tw := create_tween()
	tw.tween_property(self, "wave", 1.0, .45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "wave", 0.0, .5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func light(p: Vector3, c: Color, rng := 10.0, e := 4.0, life := .3) -> void:
	var best = lights[0]
	for l in lights:
		if l.t <= 0:
			best = l
			break
		if l.t < best.t:
			best = l
	best.t = life; best.life = life; best.e = e * .42
	best.n.visible = true
	best.n.global_position = p
	best.n.light_color = c
	best.n.omni_range = rng


func shake(a: float, p := Vector3.INF) -> void:
	if p != Vector3.INF and G.player:
		a *= clampf(1.4 - p.distance_to(G.player.global_position) / 70.0, 0.08, 1.0)
	trauma = minf(1.0, maxf(trauma, a) + a * .25)


func mood(c: Color, a := .8, hold := 2.0) -> void:
	mood_c = c
	mood_goal = a
	mood_until = Time.get_ticks_msec() / 1000.0 + hold


## everything that is not blazing takes this colour
func grade(c: Color, a: float, secs: float) -> void:
	tone_c = c
	tone_goal = a
	tone_until = G.now + secs


## stop on a drawing of the moment, and another, and another
func comic(p: Vector3, l: Array) -> void:
	comics = l.duplicate()
	comic_p = p
	comic_t = 0.0


## repaint the world inside a sphere. r < 0 takes it away again
func place(c: Vector3, r: float, amt := 1.0, moon := Vector3.ZERO) -> void:
	if zone == null:
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		zone = mi(q, G.shader_mat("zone"))
		zone.extra_cull_margin = 16384
		zone.material_override.render_priority = -100
	zone.visible = r > 0
	zone_t = .3   # whoever asked has to keep asking
	if r > 0:
		zone.global_position = get_viewport().get_camera_3d().global_position
		var m: ShaderMaterial = zone.material_override
		m.set_shader_parameter("at", c)
		m.set_shader_parameter("R", r)
		m.set_shader_parameter("amt", amt)
		m.set_shader_parameter("t", fmod(G.now, 600.0))
		m.set_shader_parameter("me", G.player.global_position)
		m.set_shader_parameter("moonlit", 0.0 if moon == Vector3.ZERO else 1.0)
		m.set_shader_parameter("moon_d", moon if moon != Vector3.ZERO else Vector3.UP)


func _comic(dt: float) -> void:
	if comics.is_empty():
		return
	var c: Array = comics[0]
	comic_t += dt
	if comic_t > c[3]:
		comic_t = 0.0
		comics.pop_front()
		if comics.is_empty():
			post.set_shader_parameter("ink", 0)
			return
		c = comics[0]
	var cam := get_viewport().get_camera_3d()
	var at := Vector2(.5, .5)
	if cam and not cam.is_position_behind(comic_p):
		at = (cam.unproject_position(comic_p) / get_viewport().get_visible_rect().size).clamp(Vector2(.12, .12), Vector2(.88, .88))
	post.set_shader_parameter("ink", c[0])
	post.set_shader_parameter("paper", c[1])
	post.set_shader_parameter("pen", c[2])
	post.set_shader_parameter("ink_at", at)
	post.set_shader_parameter("ink_n", float(comics.size() * 31 + int(comic_t * 24.0)))


## you looked straight into something very bright: white, then the shape of it wherever you look, and a ringing in your ears
func blinded(p: Vector3, secs: float) -> void:
	if secs < blind:
		return
	blind = secs
	blind_most = secs
	var cam := get_viewport().get_camera_3d()
	blind_u = Vector2(.5, .5)
	if cam and not cam.is_position_behind(p):
		blind_u = (cam.unproject_position(p) / get_viewport().get_visible_rect().size).clamp(Vector2.ZERO, Vector2.ONE)
	Sfx.ui("earring", 0)
	shake(.5)


## light in the lens when you look towards the sun. The land, the walls and the painted clouds are asked here;
## leaves, people and whatever else stands in the way are seen by the picture itself (post.gdshader)
func _sunlight(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or G.luna == null or G.main.sky == null:
		return
	var L = G.luna
	var d: Vector3 = L.sun_dir()
	var bare: float = 1.0 if L.on else L.space
	var v: Dictionary = G.main.sky.wx.v
	var k := 1.0 if bare > .9 else smoothstep(.0, .07, d.y)
	k *= lerpf(1.0 - smoothstep(.3, .8, maxf(v.cover, v.veil)), 1.0, bare) * (1.0 - mood_a * (1.0 - L.space)) * (1.0 - L.red * (1.0 - L.space))
	var eye := cam.global_position
	var at := Vector2(-9, -9)
	if k > .01 and not cam.is_position_behind(eye + d * 100.0):
		at = cam.unproject_position(eye + d * 100.0) / get_viewport().get_visible_rect().size
	var off := maxf(absf(at.x - .5), absf(at.y - .5)) - .5
	if k <= .01 or off > .0:
		sun_open = move_toward(sun_open, 0.0, dt * 5.0)
	else:
		sun_next -= dt
		if sun_next <= 0:
			sun_next = .08
			sun_goal = _sun_way(eye, d, bare)
		sun_open = move_toward(sun_open, sun_goal, dt * 5.0)
	post.set_shader_parameter("flare", (1.0 - sea.k) * k * sun_open * (1.0 - smoothstep(-.05, .0, off)))
	post.set_shader_parameter("sun_at", at)
	post.set_shader_parameter("wide", get_viewport().get_visible_rect().size.aspect())
	post.set_shader_parameter("sun_r", lerpf(.040, .046, bare) / tan(deg_to_rad(cam.fov) * .5) * .5)
	post.set_shader_parameter("sun_c", Color(1.0, .66, .36).lerp(Color(1.0, .90, .70), smoothstep(.08, .45, d.y)).lerp(Color(1.0, .96, .88), bare))


func _sun_way(eye: Vector3, d: Vector3, bare: float) -> float:
	var on: bool = G.luna.on
	if on or eye.y < 700.0:
		var far := 900.0
		var e: Vector3 = G.terrain.ray(eye, d, far, not on)
		if e.distance_to(eye) < far - 1.0:
			return 0.0
		var q := PhysicsRayQueryParameters3D.create(eye, eye + d * 260.0, 1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return 0.0
	if on or bare > .9:
		return 1.0
	var S = G.main.sky      # (the same sums as in sky.gdshader)
	var cover: float = lerpf(.60, .36, mood_a) + S.clear_k * .5 - G.main.sky.wx.v.cover * .10 * (1.0 - S.clear_k)
	var x := d.cross(Vector3.UP).normalized()
	var y := x.cross(d)
	var hid := 0.0
	for o in [Vector2.ZERO, Vector2(.035, 0), Vector2(-.035, 0), Vector2(0, .035), Vector2(0, -.035)]:
		var e: Vector3 = (d + x * o.x + y * o.y).normalized()
		var p := Vector2(e.x, e.z) / (maxf(e.y, 0.0) + .22) * .12 + Vector2(.0011, .0005) * fmod(G.now, 3600.0)
		var n := _dot(p) * .50 + _dot(p * 2.3 + Vector2(3.1, 3.1)) * .26 + _dot(p * 5.1 + Vector2(1.7, 1.7)) * .15 + _dot(p * 12.7 + Vector2(4.3, 4.3)) * .09
		hid += smoothstep(cover, cover + .014, n) * smoothstep(0.0, .14, e.y) / 5.0
	return lerpf(1.0 - hid, 1.0, bare)


func _dot(p: Vector2) -> float:
	var s := noise_im.get_size()
	var q := p * Vector2(s) - Vector2(.5, .5)
	var i := Vector2i(q.floor())
	var f := q - q.floor()
	var a := []
	for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		a.append(noise_im.get_pixel(posmod(i.x + o.x, s.x), posmod(i.y + o.y, s.y)).r)
	return lerpf(lerpf(a[0], a[1], f.x), lerpf(a[2], a[3], f.x), f.y)


func flash(c: Color, a := .7) -> void:
	flash_c = c
	flash_a = maxf(flash_a, a)


func text(p: Vector3, s: String, c: Color, size := 1.0) -> void:
	if texts.size() > 40:
		var o = texts.pop_front()
		if is_instance_valid(o):
			o.queue_free()
	var l := Label3D.new()
	l.text = s
	l.font = G.ui.f_title if G.ui else null
	l.font_size = 72
	l.outline_size = 18
	l.modulate = c
	l.outline_modulate = Color(.10, .05, .16)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = .0043 * size
	l.render_priority = 5
	add_child(l)
	l.global_position = p + G.rv(.4)
	texts.append(l)
	l.scale = Vector3.ONE * .3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.25, .10).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, .10)
	tw.parallel().tween_property(l, "position:y", l.position.y + 1.3, .7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, .18)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, .18)
	tw.tween_callback(func():
		texts.erase(l)
		l.queue_free())


## sparkle column over collectables, brighter for rarer finds
func glint(n: Node3D, rar: int) -> void:
	var col: Color = D.RCOL[rar]
	var k := "gl%d" % rar
	if not glints.has(k):
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.material = G.shader_mat("glint", {"col": col, "amt": .45 + rar * .16})
		glints[k] = q
	var b := MeshInstance3D.new()
	b.mesh = glints[k]
	b.position = Vector3(0, .22, 0)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.scale = Vector3.ONE * (.95 + rar * .22)
	n.add_child(b)

func levelup(p: Vector3) -> void:
	pillar(p, 1.0, 9, "light", .7, 1.4)
	ring(p, 7, "light", .8)
	burst(p + Vector3(0, 1, 0), "light", 70, 9, .35, 1.5, 1)
	light(p + Vector3(0, 2, 0), Color("ffe07a"), 18, 6, 1.0)


func _process(dt: float) -> void:
	for l in lights:
		if l.t > 0:
			l.t -= dt
			l.n.light_energy = l.e * maxf(0, l.t / l.life)
			if l.t <= 0:
				l.n.visible = false
	trauma = maxf(0, trauma - dt * 1.35)
	flash_a = maxf(0, flash_a - dt * 2.4)
	blind = maxf(0, blind - dt)
	var w := clampf(blind / blind_most, 0.0, 1.0)
	if post:
		post.set_shader_parameter("dazed", w)
		post.set_shader_parameter("burnt", blind_u)
	var wm := maxf(w, sea.k * .62)
	if deaf != wm:
		deaf = wm
		Sfx.muffle(wm)
	hurt = maxf(0, hurt - dt * 1.6)
	if Time.get_ticks_msec() / 1000.0 > mood_until:
		mood_goal = 0.0
	mood_a = move_toward(mood_a, mood_goal, dt * (1.6 if mood_goal > mood_a else .55))
	RenderingServer.global_shader_parameter_set("mood", Vector4(mood_c.r, mood_c.g, mood_c.b, mood_a))
	grey = move_toward(grey, grey_goal, dt * 1.7)
	if ripple > 0:
		ripple += dt * 1.1
		if ripple > 1:
			ripple = 0.0
	if post:
		post.set_shader_parameter("grey", grey)
		post.set_shader_parameter("wave", wave)
		post.set_shader_parameter("hurt", hurt)
		post.set_shader_parameter("flash", Color(flash_c, clampf(flash_a, 0, 1)))
		post.set_shader_parameter("ripple", ripple)
		post.set_shader_parameter("aberr", trauma * .4)
		tone_a = move_toward(tone_a, tone_goal if G.now < tone_until else 0.0, dt * (3.0 if G.now < tone_until else .8))
		post.set_shader_parameter("tone", Color(tone_c, tone_a))
		_comic(dt)
		_sunlight(dt)
	if zone and zone.visible:
		zone_t -= dt
		if zone_t < 0:
			zone.visible = false
	if hitstop > 0:
		hitstop -= dt
	for g in get_tree().get_nodes_in_group("ps"):
		g.speed_scale = maxf(G.ts, .02)


## your own eyes, opening. It stays (a red rim round the picture) until told otherwise
var gaze: ColorRect
var gaze_on := false

func open_eye(kind := 0.0) -> void:
	if gaze == null:
		var l := CanvasLayer.new()
		l.layer = 6
		add_child(l)
		gaze = ColorRect.new()
		gaze.set_anchors_preset(Control.PRESET_FULL_RECT)
		gaze.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gaze.material = G.shader_mat("gaze", {})
		l.add_child(gaze)
	var m: ShaderMaterial = gaze.material
	var id := Time.get_ticks_msec()
	gaze.set_meta("id", id)
	gaze.visible = true
	gaze_on = true
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("amt", 1.0)
	var t := 0.0
	var e := 0.0
	while gaze.get_meta("id") == id and (t < 1.15 or gaze_on or e > .01):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var v := gaze.get_viewport_rect().size
		m.set_shader_parameter("asp", v.x / maxf(1.0, v.y))
		m.set_shader_parameter("strip", smoothstep(0.0, .12, t))
		m.set_shader_parameter("open", smoothstep(.10, .30, t))
		m.set_shader_parameter("turn", -5.5 * (1.0 - smoothstep(.14, .72, t)) - maxf(0.0, t - .72) * 1.5)
		m.set_shader_parameter("deep", smoothstep(.72, 1.12, t))
		e = move_toward(e, 1.0 if gaze_on and t > .8 else 0.0, dt * 4.0)
		m.set_shader_parameter("edge", e)
	if gaze.get_meta("id") == id:
		gaze.visible = false


func shut_eye() -> void:
	gaze_on = false
