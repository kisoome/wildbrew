extends "res://scripts/crews.gd"
## Kings, knights and heroes who were promised one wish each, and what they brought along to get it.
const GRUDGE := [Color(1.5, .10, .16), Color("d8102a"), Color("5a0a4a")]
const FIRST_ := [Color(2.0, 1.7, 1.2), Color("ff3020"), Color("7a0410")]
const THORN := [Color(1.9, .45, .5), Color("ff2038"), Color("8a0418")]
const DAWN := [Color(2.0, 1.95, 1.5), Color("ffe88a"), Color("ffb82a")]


# ------------------------------------------------------------ the smithy
## a flat long thing with an edge on both sides. rows: [y, half its width, half its thickness, how far off to the side]
func _prism(key: String, rows: Array) -> Mesh:
	if G.fx.meshes.has(key):
		return G.fx.meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at_ := func(r: Array, k: int) -> Vector3:
		return Vector3([1, 0, -1, 0][k] * r[1] + (r[3] if r.size() > 3 else 0.0), r[0], [0, 1, 0, -1][k] * r[2])
	for i in rows.size() - 1:
		for k in 4:
			var a: Vector3 = at_.call(rows[i], k)
			var b: Vector3 = at_.call(rows[i], (k + 1) % 4)
			var c: Vector3 = at_.call(rows[i + 1], (k + 1) % 4)
			var d: Vector3 = at_.call(rows[i + 1], k)
			var n := (c - a).cross(b - a)
			if n.length() < .0000001:
				n = (d - a).cross(b - a)
			n = n.normalized()
			if n.dot((a + b + c + d) * .25 - Vector3((rows[i][3] if rows[i].size() > 3 else 0.0), (rows[i][0] + rows[i + 1][0]) * .5, 0)) < 0:
				n = -n
			for v in [a, b, c, a, c, d]:
				st.set_normal(n)
				st.set_uv(Vector2(.5, .5))
				st.add_vertex(v)
	G.fx.meshes[key] = st.commit()
	return G.fx.meshes[key]


## anything made on a lathe. rows: [y, r]
func _turned(key: String, rows: Array, n := 20) -> Mesh:
	if G.fx.meshes.has(key):
		return G.fx.meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		var r0: float = rows[i][1]
		var r1: float = rows[i + 1][1]
		var y0: float = rows[i][0]
		var y1: float = rows[i + 1][0]
		var s := Vector2(y1 - y0, r0 - r1).normalized()
		for k in n:
			var a0 := k * TAU / n
			var a1 := (k + 1) * TAU / n
			var c0 := Vector3(cos(a0), 0, sin(a0))
			var c1 := Vector3(cos(a1), 0, sin(a1))
			var q := [c0 * r0 + Vector3(0, y0, 0), c1 * r0 + Vector3(0, y0, 0), c1 * r1 + Vector3(0, y1, 0), c0 * r1 + Vector3(0, y1, 0)]
			var nn := [c0 * s.x + Vector3(0, s.y, 0), c1 * s.x + Vector3(0, s.y, 0), c1 * s.x + Vector3(0, s.y, 0), c0 * s.x + Vector3(0, s.y, 0)]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_normal(nn[j])
				st.set_uv(Vector2(.5, .5))
				st.add_vertex(q[j])
	G.fx.meshes[key] = st.commit()
	return G.fx.meshes[key]


func _paint(c: Color, spec := 1.0, emit := 0.0) -> Material:
	var k := "vow_%s_%.1f_%.1f" % [c.to_html(), spec, emit]
	if not G.fx.smats.has(k):
		var m: ShaderMaterial = G.shader_mat("toon", {"tint": c, "spec_amt": spec, "rim": .6, "emit": emit}).duplicate()
		m.next_pass = G.outline()
		G.fx.smats[k] = m
	return G.fx.smats[k]


func _part(n: Node3D, m: Mesh, mat: Material, p := Vector3.ZERO, rot := Vector3.ZERO, s := Vector3.ONE) -> MeshInstance3D:
	var q: MeshInstance3D = G.fx.mi(m, mat, Vector3.ZERO, n)
	q.position = p
	q.rotation = rot
	q.scale = s
	q.extra_cull_margin = 4
	return q


## the grip is the middle of it, the point is up
func _forge(kind: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var gold: Material = G.fx.gold_mat()
	match kind:
		"dawn", "dusk":
			var dark := kind == "dusk"
			var hilt := _paint(Color("2a4ab8") if not dark else Color("241420"), 1.6)
			var trim: Material = gold if not dark else _paint(Color("7a1420"), 1.4, .3)
			_part(n, _prism("vow_blade", [[.13, .056, .015], [.30, .058, .016], [1.18, .050, .013], [1.34, .034, .010], [1.46, .0, .0]]), _paint(Color("eef4ff") if not dark else Color("16121c"), 3.0, .15 if not dark else .0))
			_part(n, _prism("vow_inlay", [[.14, .020, .0185], [.72, .017, .0185], [1.02, .0, .012]]), trim if not dark else _paint(Color("ff1a30"), 1.0, 1.6))
			for s in [-1, 1]:
				_part(n, _prism("vow_wing", [[-.02, .040, .026, .0], [.10, .030, .022, .012], [.20, .022, .018, .040], [.255, .0, .0, .075]]), hilt, Vector3(0, .115, 0), Vector3(0, 0, -s * PI / 2), Vector3(-s, 1, 1))
				_part(n, G.fx.sphere(), trim, Vector3(s * .235, .165, 0), Vector3.ZERO, Vector3.ONE * .026)
			_part(n, _prism("vow_gem", [[.05, .0, .0], [.125, .052, .034], [.215, .0, .0]]), trim)
			_part(n, _turned("vow_grip", [[-.15, .018], [-.12, .023], [.0, .020], [.10, .024]], 14), hilt)
			for i in 3:
				_part(n, _turned("vow_band", [[-.008, .0], [-.008, .027], [.008, .027], [.008, .0]], 14), trim, Vector3(0, -.10 + i * .08, 0))
			_part(n, G.fx.sphere(), trim, Vector3(0, -.175, 0), Vector3.ZERO, Vector3.ONE * .036)
			n.set_meta("L", 1.4)
		"nodachi":
			var rows := []
			for i in 13:
				var u := i / 12.0
				rows.append([.17 + u * 1.75, .026 * (1.0 if i < 11 else (12 - i) * .55), .007 * (1.0 if i < 12 else 0.0), -.13 * u * u])
			_part(n, _prism("vow_long", rows), _paint(Color("eef2fa"), 3.4, .12))
			_part(n, _turned("vow_tsuba", [[.150, .0], [.150, .055], [.166, .055], [.166, .0]], 16), _paint(Color("3a3038"), 2.0))
			_part(n, _turned("vow_long_grip", [[-.24, .0], [-.24, .021], [.15, .021]], 14), _paint(Color("4a3a8a"), .8))
			n.set_meta("L", 1.8)
		"thorn":
			var red := _paint(Color("a80a24"), 1.8, .35)
			_part(n, _turned("vow_shaft", [[-1.05, .0], [-1.0, .016], [.95, .014], [1.0, .010]], 12), red)
			_part(n, _prism("vow_head", [[.92, .012, .010], [1.02, .050, .015], [1.12, .030, .013], [1.55, .0, .0]]), _paint(Color("e0142e"), 2.6, .7))
			for i in 7:
				var a := i * 2.4
				var y := .30 + i * .095
				_part(n, _prism("vow_barb", [[.0, .013, .010], [.05, .009, .007], [.15, .0, .0]]), red, Vector3(cos(a) * .010, y, sin(a) * .010), Vector3(-sin(a) * .75, 0, cos(a) * .75) * -1.0)
			_part(n, _prism("vow_foot", [[-1.22, .0, .0], [-1.10, .024, .018], [-1.0, .010, .010]]), red)
			n.set_meta("L", 1.5)
		"first":
			_part(n, _turned("vow_f_grip", [[-.20, .0], [-.20, .030], [-.17, .020], [.08, .022]], 16), gold)
			_part(n, _turned("vow_f_guard", [[.07, .0], [.07, .10], [.10, .115], [.13, .075], [.17, .085], [.19, .060], [.19, .0]], 24), gold)
			var turn := []
			for i in 3:
				var s := Node3D.new()
				n.add_child(s)
				s.position.y = .20 + i * .36
				var r: float = [.080, .072, .062][i]
				var black := _paint(Color("15101a"), 2.4)
				if i < 2:
					_part(s, _turned("vow_f_%d" % i, [[.0, .0], [.0, r * .92], [.03, r], [.32, r * .97], [.345, r * .86], [.345, .0]], 24), black)
				else:
					_part(s, _turned("vow_f_2", [[.0, .0], [.0, r * .92], [.03, r], [.24, r * .90], [.36, r * .45], [.40, .0]], 24), black)
				var lit := _paint(Color("ff2418"), 1.0, 2.2)
				for k in 3:      # writing older than writing
					var a := k * TAU / 3
					_part(s, _prism("vow_f_mark", [[.05, .0, .0], [.09, .011, .006], [.24, .011, .006], [.28, .0, .0]]), lit, Vector3(cos(a), 0, sin(a)) * r * .97, Vector3(0, -a + PI / 2, 0))
					var b := a + PI / 3
					_part(s, _prism("vow_f_mark2", [[-.075, .0, .0], [-.05, .009, .006], [.05, .009, .006], [.075, .0, .0]]), lit, Vector3(cos(b) * r * .96, .17, sin(b) * r * .96), Vector3(0, -b + PI / 2, .6))
				_part(s, _turned("vow_f_ring", [[-.012, .0], [-.012, 1.05], [.012, 1.05], [.012, .0]], 24), gold, Vector3.ZERO, Vector3.ZERO, Vector3(r, 1, r))
				turn.append(s)
			n.set_meta("turn", turn)
			n.set_meta("L", 1.35)
	return n


## in both hands, or one of them, pointing along d
func _hold_it(n: Node3D, d: Vector3, both := true, roll := 0.0) -> void:
	var p := (_hand_of("R") + _hand_of("L")) * .5 if both else _hand_of("R")
	var b := Basis(Quaternion(Vector3.UP, d)) if d.y > -.999 else Basis(Vector3.RIGHT, PI)
	n.global_transform = Transform3D(b * Basis(Vector3.UP, roll) * Basis.from_scale(Vector3.ONE * own.size * 1.12), p)


## the flat of the blade to whoever is watching from behind
func _flat_to(d: Vector3) -> float:
	var b := Basis(Quaternion(Vector3.UP, d)) if d.y > -.999 else Basis(Vector3.RIGHT, PI)
	var s := b.inverse() * _right(own.facing())
	return atan2(-s.z, s.x)


## it was only ever light
func _let_go(n: Node3D, cols: Array, el := "light") -> void:
	if not is_instance_valid(n):
		return
	var up := n.global_basis.y.normalized()
	for i in 6:
		G.fx.burst(n.global_position + up * (.1 + i * .22) * own.size, el, 5, 1.6, .12, .9, -1, cols)
	n.queue_free()


# ------------------------------------------------------------ the light at the end
## a tower of light where it landed, with smoke rings round it
func _spire(p: Vector3, r: float, cols: Array, core := Color(1, 1, 1), rings := Color(1.0, .98, .92)) -> void:
	if aloft(p, r * 1.6):
		for i in 2:
			_hoop(p, flow_d, r * .5, r * (2.6 + i), .9, cols[1], 0.0, .10)
		return
	p = ground(p)
	var tube: Mesh = G.fx.lathe("kame", func(_u): return 1.0, 1.0, 36, 40)
	var ls := []
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(tube, G.shader_mat("beam", {"veil": float(i), "hot": core, "mid": cols[1], "edge": cols[2], "noz": .5, "thin": 1.0}))
		m.extra_cull_margin = 200
		ls.append(m)
	var hs := []
	for i in 3:
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.albedo_color = Color(rings, 0)
		var m: MeshInstance3D = G.fx.mi(_halo_mesh(), mt)
		m.extra_cull_margin = 60
		m.rotation = Vector3(G.to(.13), randf() * TAU, G.to(.13))
		hs.append(m)
	Sfx.at("legend", p, 3, .8)
	var life := 2.4
	var t := 0.0
	var tk := 0.0
	while t < life:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var w := r * .42 * minf(1.0, t * 5.0) * (1.0 + .05 * sin(t * 50)) * (1.0 - smoothstep(life - .7, life, t))
		var h := 150.0 * minf(1.0, t * 3.4)
		for i in 2:
			ls[i].global_transform = Transform3D(Basis.from_scale(Vector3(w * (1.0 + i * 1.3), h, w * (1.0 + i * 1.3))), p - Vector3(0, 3, 0))
			ls[i].material_override.set_shader_parameter("len", h)
		for i in 3:
			var u := clampf((t - .18 - i * .22) / 1.7, 0, 1)
			var z := r * (.55 + (1.0 - pow(1.0 - u, 3.0)) * (1.5 + i * .35))
			hs[i].global_position = p + Vector3(0, r * (.7 + i * 1.05) + u * r * .7, 0)
			hs[i].scale = Vector3(z, z * .55 * (1.0 - u * .6), z)
			hs[i].material_override.albedo_color = Color(rings, .95 * smoothstep(0, .08, u) * (1.0 - smoothstep(.45, 1.0, u)))
		if tk <= 0:
			tk = .12
			_shake(.28 * (1.0 - t / life), p)
			G.fx.light(p + Vector3(0, 6, 0), cols[1], 40 + r * 5, 9, .2)
			G.fx.burst(p + _disc(r * .8) + Vector3(0, 1, 0), "light", 8, 9, .24, 1.1, -1, cols)
	for m in ls + hs:
		m.queue_free()


## a ring of cloud, one unit wide, uneven like the real thing
func _halo_mesh() -> Mesh:
	if G.fx.meshes.has("halo"):
		return G.fx.meshes["halo"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 72
	const K := 8
	var at_ := func(i: int, k: int) -> Vector3:
		var a := (i % N) * TAU / N
		var b := (k % K) * TAU / K
		var w := .030 * (1.0 + .55 * sin(a * 3.0 + .7) + .30 * sin(a * 7.0))
		var c := Vector3(cos(a), .03 * sin(a * 2.0), sin(a)) * (1.0 + .025 * sin(a * 5.0))
		return c + Vector3(cos(a), 0, sin(a)) * cos(b) * w * 1.5 + Vector3(0, sin(b) * w, 0)
	for i in N:
		for k in K:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.add_vertex(at_.call(i + q[0], k + q[1]))
	G.fx.meshes["halo"] = st.commit()
	return G.fx.meshes["halo"]


## the sheet of light a big blade leaves behind when it comes down
func _sheet(o: Vector3, a: Vector3, b: Vector3, r: float, c: Color, life := .34) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 24
	for i in N:
		var u0 := float(i) / N
		var u1 := float(i + 1) / N
		var p0 := a.slerp(b, u0)
		var p1 := a.slerp(b, u1)
		for v in [[p0 * r * .16, u0, 0.0], [p0 * r, u0, 1.0], [p1 * r, u1, 1.0], [p0 * r * .16, u0, 0.0], [p1 * r, u1, 1.0], [p1 * r * .16, u1, 0.0]]:
			st.set_color(Color(1, 1, 1, v[1] * v[1] * (.25 + .75 * v[2])))
			st.add_vertex(v[0])
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.vertex_color_use_as_albedo = true
	mt.albedo_color = c
	var m: MeshInstance3D = G.fx.mi(st.commit(), mt, o)
	var tw := m.create_tween()
	tw.tween_property(mt, "albedo_color", Color(c, 0), life).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)


## up it goes in both hands, the light gathers on it, and it comes down. What the two swords have in common
func _vow(id: String, kind: String, secs: float, cols: Array, each: Callable, thick: Vector2) -> Array:
	var sw := _forge(kind)
	sw.scale = Vector3.ONE * .01
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(cols[0]), Vector3.ZERO, b).scale = Vector3.ONE * .4
	_glow(cols[1], 1.3, 1.9, b).scale = Vector3.ONE * 2.2
	var bl := _blade_of_light() if kind == "dawn" else _blade_of_dark()
	var at_ := func() -> Vector3: return (_hand_of("R") + _hand_of("L")) * .5 + Vector3(0, .55 * own.size, 0)
	var more := func(u: float, dt: float) -> void:
		_hold_it(sw, Vector3.UP, true, _flat_to(Vector3.UP))
		b.visible = u > .28
		var g := smoothstep(.28, 1.0, u)      # the blade first, plain; then it catches
		for m in bl:
			m.visible = g > 0
		_lay(bl, (_hand_of("R") + _hand_of("L")) * .5 + Vector3(0, .45 * own.size, 0), Vector3.UP, 1.2 + 38.0 * g * g, (.05 + .42 * g * g) * own.size)
		each.call(u, dt)
	var z: float = await _gather(id, secs, "vowup", b, at_, .26, cols[1], more)
	if z < 0:
		_unlay(bl)
		if is_instance_valid(sw):
			_let_go(sw, cols)
		return []
	b.queue_free()
	for m in bl:
		m.visible = true
	own.cast_k = "vowcut"
	own.cast_n = .56
	own.cast_t = .56
	_snd("ray", 8, .75)
	_snd("whoosh_big", 7, .6)
	var L := 14.0 + 26.0 * z
	var w0: float = (.05 + .42 * pow(smoothstep(.28, 1.0, z), 2.0)) * own.size
	var R: float = (thick.x + thick.y * z) * own.kin.girth()      # as wide as the river by the time it is down: pointing away from you a thin one hides behind you
	var w := w0
	var mouth := _ball(_plain(cols[0]))      # looking down it from behind it is hollow, so there is always a light at this end
	var halo := _glow(cols[1], 1.7, 1.9)
	var m1 = (.14 + R * .12) * own.size
	var t := 0.0
	var d: Vector3 = Vector3.UP
	var o := Vector3.ZERO
	while t < 1.0 and not own.dead:
		await frame()
		t += tick() / .24
		var to: Vector3 = (own.aim_pos() - own.mid()).normalized()
		var u := minf(1.0, t)
		d = Vector3.UP.slerp(to, u * u * u).normalized() if to.y < .98 else to
		_hold_it(sw, d, true, _flat_to(d))
		o = sw.global_position
		var g := smoothstep(.15, .95, u)
		w = lerpf(w0, R, g)
		var at := (o + d * .2).lerp(own.mid() + (d * 2.25 + Vector3(0, .02, 0)) * own.size, u * u * u)
		_lay(bl, at, d, L, w)
		mouth.global_position = at
		mouth.scale = Vector3.ONE * lerpf(w * .5, m1, smoothstep(.6, 1.0, u))
		halo.global_position = at
		halo.scale = Vector3.ONE * m1 * 3.6 * g
		for m in bl:
			m.material_override.set_shader_parameter("noz", lerpf(1.0, 3.0 * own.size + R * 1.4, g))
			m.material_override.set_shader_parameter("thin", lerpf(.5, .42, g))
	_sheet(o, Vector3.UP, d, L * .8, Color(cols[1], .55))
	flow_d = d
	return [sw, z, [bl + [mouth, halo], L, w]]


func _blade_of_dark() -> Array:
	var tube: Mesh = G.fx.lathe("kame", func(_u): return 1.0, 1.0, 36, 40)
	var l := []
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(tube, G.shader_mat("beam", {"veil": float(i), "hot": Color(.02, .0, .02), "mid": GRUDGE[1], "edge": GRUDGE[2]}))
		m.extra_cull_margin = 80
		l.append(m)
	return l


## as long as the river runs, the sword points down it
func _steer(sw: Node3D, both: bool, more := Callable()) -> void:
	await frame()
	var t := 0.0
	while flowing and not own.dead and is_instance_valid(sw):
		var dt := mine()
		t += dt
		_hold_it(sw, flow_d, both, _flat_to(flow_d) if both else t * 3.0)
		if more.is_valid():
			more.call(t, dt)
		await frame()


# ------------------------------------------------------------ the sword everybody has heard of
func _promise(_f: Vector3, _a: Vector3) -> void:
	var mk := [0.0, 0.0]
	var each := func(u: float, dt: float) -> void:
		mk[0] -= dt; mk[1] -= dt
		_mood(Color(.30, .26, .10), .6 * u, .4)
		_tone(Color(1.05, .98, .72), .4 * u, .3)
		_back_off(5.0 * u, .3)
		if mk[0] <= 0:
			mk[0] = .05
			for i in 5:      # every little light in the meadow, slowly at first
				var p := ground(pp() + _disc(6 + 20 * u))
				G.fx.burst(p + Vector3(0, .3, 0), "light", 2, 1.0 + 1.6 * u, .15, 2.2, -1, [Color(1.9, 1.8, 1.2), Color("ffe88a"), Color("ffc83a")])
			var q := ground(pp() + _disc(12))
			_dart(q, q + Vector3(G.to(3), 5 + 6 * u, G.to(3)), own.mid() + Vector3(0, (1.6 + 5.0 * u * randf()) * own.size, 0), randf_range(.6, 1.0), "light", .07, DAWN)
		if mk[1] <= 0:
			mk[1] = .55 - .25 * u
			_hoop(ground(pp()) + Vector3(0, .25, 0), Vector3.UP, 1.0, 9 + 14 * u, .9, Color("ffe07a"), 0.0, .07)
	var l: Array = await _vow("promise", "dawn", 2.2, DAWN, each, Vector2(1.4, 2.0))
	if l.is_empty() or own.dead:
		if not l.is_empty():
			_unlay(l[2][0])
			_let_go(l[0], DAWN)
		return
	var sw: Node3D = l[0]
	var z: float = l[1]
	_snd("choir", 4, 1.0)
	_flash(Color(1, .96, .75), .35)
	if z > .5:
		_ink(own.mid() + own.facing() * 3, [[1, Color(1, .99, .88), Color(.25, .16, .0), .08], [3, Color(1, .85, .3), Color(.22, .12, .0), .07]])
	_back_off(5.0, 2.6, 1.0, 1.0)
	_shake(1.0)
	_mood(Color(.50, .42, .14), .6, 3)
	var sk := [0.0]
	var surf_ := func(_t: float, dt: float) -> void:      # it runs over the ground like a flood, and throws the ground up on both sides
		sk[0] -= dt
		if sk[0] > 0:
			return
		sk[0] = .07
		var side := _right(flow_d)
		for i in 3:
			var x := randf_range(8, 70)
			var p: Vector3 = sw.global_position + flow_d * x
			var g := ground(p)
			if p.y - g.y > 7.0:
				continue
			var s := 1.0 if i % 2 == 0 else -1.0
			var a := g + side * s * (1.6 + 2.2 * z)
			_dart(a, a + side * s * 3.0 + Vector3(0, 5.5, 0) + flow_d * 4, a + side * s * 7.0 + flow_d * 9, .55, "light", .55, [Color(1.9, 1.85, 1.6), Color("fff0b8"), Color("ffc84a")])
	_steer(sw, true, surf_)
	var P := {"was": l[2], "R": 1.4 + z * 2.0, "life": 1.0 + z * 1.2, "cols": DAWN, "el": "light", "dot": 80 + 90 * z, "end": 300 + 700 * z, "k": 6.0 + 11.0 * z, "turn": 3.0, "pose": "vowhold", "pw": 1.15 * (.6 + .6 * z),
		"from": func() -> Vector3: return own.mid() + (flow_d * 2.25 + Vector3(0, .02, 0)) * own.size}
	await _torrent(P)
	_let_go(sw, DAWN)
	if P.has("hit"):
		_spire(P.hit, P.k, DAWN)


## the same sword on a very bad day
func _blackvow(_f: Vector3, _a: Vector3) -> void:
	var mk := [0.0]
	var curls := []
	for i in 7:      # black and red, and it does not like being held
		var m: MeshInstance3D = G.fx.mi(_curl_mesh(), _plain([Color(.03, .0, .03), Color(1.3, .05, .12), Color(.45, .04, .60)][i % 3]))
		m.extra_cull_margin = 20
		m.scale = Vector3.ONE * .01
		curls.append(m)
	var each := func(u: float, dt: float) -> void:
		mk[0] -= dt
		_mood(Color(.20, .0, .10), .8 * u, .4)
		_tone(Color(.95, .50, .62), .5 * u, .3)
		_back_off(5.0 * u, .3)
		var o: Vector3 = (_hand_of("R") + _hand_of("L")) * .5
		for i in 7:
			var w = (.16 + .10 * i) * (.4 + 1.6 * u) * own.size
			curls[i].global_transform = Transform3D(Basis(Vector3.UP, own.t * (9.0 - i) + i * 1.3) * Basis.from_scale(Vector3(w, (1.6 + 5.0 * u) * own.size, w)), o + Vector3(0, .1 + fmod(own.t * 2.0 + i * .37, 1.0) * 1.2 * u, 0))
		if mk[0] <= 0:
			mk[0] = .07
			G.fx.bolt(o + Vector3(0, 1.0 + 3 * u, 0), own.mid() + G.rv(2.5 + 3 * u), "arcane", .05, .12, 2, .35)
			wor.scatter("p_stone0", ground(pp() + _disc(6)) + Vector3(0, .2, 0), 1, 2, Vector3(0, 6, 0), .4, Color("3a2a34"))
			G.fx.burst(ground(pp() + _disc(9)) + Vector3(0, .3, 0), "blood", 3, 2.4, .16, 1.4, -1, [Color(1.6, .2, .25), Color("d8102a"), Color("3a0420")])
	var l: Array = await _vow("blackvow", "dusk", 1.7, GRUDGE, each, Vector2(1.2, 1.9))
	for m in curls:
		m.queue_free()
	if l.is_empty() or own.dead:
		if not l.is_empty():
			_unlay(l[2][0])
			_let_go(l[0], GRUDGE, "blood")
		return
	var sw: Node3D = l[0]
	var z: float = l[1]
	_snd("shadow", 5, .6)
	_snd("boom_l", 3, .7)
	_flash(Color(.8, .05, .12), .3)
	if z > .5:
		_ink(own.mid() + own.facing() * 3, [[2, Color(.08, .0, .03), Color(1, .10, .16), .08], [3, Color(.9, .05, .12), Color(.04, .0, .03), .07]])
	_back_off(5.0, 2.6, 1.0, 1.0)
	_shake(1.0)
	_mood(Color(.30, .0, .08), .8, 3)
	var sk := [0.0]
	var spit := func(_t: float, dt: float) -> void:
		sk[0] -= dt
		if sk[0] > 0:
			return
		sk[0] = .09
		var x := randf_range(4, 60)
		var p: Vector3 = sw.global_position + flow_d * x
		G.fx.bolt(p + G.rv(1.5), p + flow_d * 12 + G.rv(3.5), "arcane", .10, .16, 3, .3)
	_steer(sw, true, spit)
	var P := {"was": l[2], "R": 1.2 + z * 1.9, "life": .9 + z * 1.1, "cols": [Color(1.5, .16, .22), Color("e8142c"), Color("5a0a5a")], "core": Color(.02, .0, .02), "coil": Color(.10, .0, .05), "el": "shadow", "dot": 80 + 95 * z, "end": 280 + 700 * z, "k": 6.0 + 10.0 * z, "turn": 3.0, "pose": "vowhold", "pw": 1.12 * (.6 + .6 * z),
		"from": func() -> Vector3: return own.mid() + (flow_d * 2.25 + Vector3(0, .02, 0)) * own.size}
	await _torrent(P)
	_let_go(sw, GRUDGE, "blood")
	if P.has("hit"):
		_spire(P.hit, P.k, [Color(1.6, .3, .5), Color("e8243c"), Color("6a1a9a")], Color(1.0, .75, .95), Color(.96, .92, .98))


# ------------------------------------------------------------ from before anybody had thought of swords
func _creation(_f: Vector3, _a: Vector3) -> void:
	var sw := _forge("first")
	sw.scale = Vector3.ONE * .01
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(2.0, 1.6, 1.1)), Vector3.ZERO, b).scale = Vector3.ONE * .5
	_glow(Color("ff3a20"), 1.7, 1.8, b).scale = Vector3.ONE * 3.0
	var wind := []
	for i in 12:
		var m: MeshInstance3D = G.fx.mi(_curl_mesh(), _plain([Color(1.5, .10, .08), Color(.05, .0, .02), Color(1.0, .04, .10)][i % 3]))
		m.extra_cull_margin = 60
		m.scale = Vector3.ONE * .01
		wind.append(m)
	var mk := [0.0]
	var spin_ := func(k: float) -> void:
		for i in 3:
			sw.get_meta("turn")[i].rotation.y += k * [1.0, -1.35, 1.8][i]
	var blow := func(u: float) -> void:      # the air itself is being ground up
		for i in 12:
			var w: float = (.5 + i * .42) * (.25 + .95 * u) * own.size
			var y: float = -.9 + fmod(own.t * (.7 + .05 * i) + i * .31, 1.0) * 3.4 * (.3 + u)
			wind[i].global_transform = Transform3D(Basis(Vector3(sin(i * 1.7) * .28, 1, cos(i * 2.3) * .28).normalized(), own.t * (7.5 - i * .38) + i * 1.1) * Basis.from_scale(Vector3(w, (.8 + 1.3 * u) * own.size, w)), own.mid() + Vector3(0, y, 0))
	var at_ := func() -> Vector3: return _hand_of("R") + Vector3(0, 1.62 * own.size, 0)
	var each := func(u: float, dt: float) -> void:
		mk[0] -= dt
		_hold_it(sw, Vector3.UP, false, 0.0)
		spin_.call(dt * (3.0 + 34.0 * u * u))
		blow.call(u)
		_hum("grind", "disc", lerpf(-8, 3, u), .35 + .55 * u)
		_mood(Color(.34, .02, .03), .85 * u, .4)
		_tone(Color(1.12, .56, .50), .55 * u, .3)
		_back_off(6.0 * u, .3)
		if mk[0] <= 0:
			mk[0] = .06
			G.fx.bolt(sw.global_position + Vector3(0, 1.2, 0), own.mid() + G.rv(3.0 + 4 * u), "blood", .06, .12, 3, .4)
			wor.scatter("p_stone0", ground(pp() + _disc(4 + 7 * u)) + Vector3(0, .2, 0), 1 + int(2 * u), 3, Vector3(0, 9, 0), .5, Color("5a4048"))
			for c in foes(own.mid(), 3.0 + 3.0 * u):
				mag.strike(c, S("wind", 26), 1, (c.mid() - own.mid()).normalized() * 9 + Vector3(0, 4, 0), true)
	var z: float = await _gather("creation", 2.8, "skyhold", b, at_, .55, Color("ff5a30"), each)
	if z < 0:
		for m in wind + [sw]:
			if is_instance_valid(m):
				m.queue_free()
		return
	b.queue_free()
	own.cast_k = "skycut"
	own.cast_n = .56
	own.cast_t = .56
	_snd("whoosh_big", 7, .5)
	_snd("void", 5, .7)
	var t := 0.0
	var d := Vector3.UP
	while t < 1.0 and not own.dead:
		await frame()
		var dt := tick()
		t += dt / .24
		var to: Vector3 = (own.aim_pos() - own.mid()).normalized()
		var u := minf(1.0, t)
		d = Vector3.UP.slerp(to, u * u * u).normalized() if to.y < .98 else to
		_hold_it(sw, d, false)
		spin_.call(dt * 40)
		blow.call(1.0)
	if own.dead:
		for m in wind + [sw]:
			m.queue_free()
		return
	flow_d = d
	_flash(Color(1, .35, .2), .45)
	_snd("nuke", 0, 1.1)
	if z > .5:
		_ink(own.mid() + d * 3, [[1, Color(1, .95, .85), Color(.25, .0, .0), .08], [2, Color(.06, .0, .0), Color(1, .12, .08), .08]])
	_back_off(6.0, 3.0, 1.2, 1.2)
	_shake(1.0)
	_mood(Color(.45, .02, .02), .9, 3)
	var sk := [0.0]
	var tear := func(_t: float, dt: float) -> void:
		for s in 3:
			sw.get_meta("turn")[s].rotation.y += dt * [44.0, -52.0, 60.0][s]
		var o: Vector3 = sw.global_position
		var bs := Basis(Quaternion(Vector3.UP, flow_d)) if flow_d.y > -.999 else Basis(Vector3.RIGHT, PI)
		for i in 12:      # and now all of it goes the same way
			var x := fmod(own.t * 95.0 + i * 11.0, 132.0)
			var w := (1.8 + 2.6 * z) * (1.0 + .5 * sin(i * 2.1)) * minf(1.0, .3 + x / 14.0)
			wind[i].global_transform = Transform3D(bs * Basis(Vector3.UP, own.t * (8.0 if i % 2 else -6.0) + i) * Basis.from_scale(Vector3(w, 16.0, w)), o + flow_d * x)
			wind[i].visible = x + 12.0 < flow_l
		sk[0] -= dt
		if sk[0] <= 0:
			sk[0] = .08
			var x := randf_range(6, 60)
			G.fx.streaks(o + flow_d * x, "blood", 4, 26, .5, .3, flow_d)
			wor.scatter("p_stone0", o + flow_d * x + G.rv(3), 2, 6, flow_d * 26, .7, Color("2a1a20"))
	_steer(sw, false, tear)
	var P := {"R": 1.5 + z * 2.3, "life": 1.1 + z * 1.4, "cols": [Color(2.0, 1.75, 1.2), Color("ff4a20"), Color("b00414")], "coil": Color(1.3, .06, .08), "el": "fire", "dot": 88 + 100 * z, "end": 340 + 800 * z, "k": 7.0 + 12.0 * z, "turn": 2.6, "pose": "skyout", "pw": 1.3 * (.6 + .6 * z),
		"from": func() -> Vector3: return _hand_of("R") + flow_d * 1.35 * own.size}
	await _torrent(P)
	for m in wind:
		m.queue_free()
	_let_go(sw, FIRST_, "fire")
	if not P.has("hit"):
		return
	var e: Vector3 = P.hit
	_spire(e, P.k, [Color(2.0, 1.4, .9), Color("ff4a20"), Color("a00414")], Color(1, .92, .8), Color(1.0, .55, .45))
	var a: Vector3 = own.mid() + flow_d * 9
	if z > .5 and not aloft(a, 7.0) and not aloft(e, 9.0):      # heaven over there, earth down there, and a line between them
		var g0 := ground(a) - Vector3(0, 2.5, 0)
		var g1 := ground(e.move_toward(a, maxf(0.0, a.distance_to(e) - 110.0))) - Vector3(0, 3.5, 0)
		ter.cut(g0, g1, 1.2, 1.5 + 2.5 * z, 2.6, randi() % 1000)
		Sfx.at("rubble", (g0 + g1) * .5, 7, .5)


# ------------------------------------------------------------ first the heart is hit, and then it is thrown
func _thornspear(_f: Vector3, _a: Vector3) -> void:
	var sp := _forge("thorn")
	sp.scale = Vector3.ONE * .01
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(THORN[0]), Vector3.ZERO, b).scale = Vector3.ONE * .3
	_glow(THORN[1], 1.6, 1.9, b).scale = Vector3.ONE * 2.4
	_snd("whoosh_big", 3, 1.3)
	own.hover(6.5, .5)      # he always jumps
	own.vel.y = maxf(own.vel.y, 13.0)
	G.fx.dust(pp(), 1.6)
	G.fx.ring(pp(), 5, "blood", .4)
	var aim_ := func() -> Vector3: return (own.aim_pos() - own.mid()).normalized()
	var at_ := func() -> Vector3: return _hand_of("R") + (aim_.call() as Vector3) * 1.5 * own.size
	var each := func(u: float, _dt: float) -> void:
		own.hover_t = .25
		var d: Vector3 = aim_.call()
		_hold_it(sp, d, false, own.t * 2.0)
		_mood(Color(.30, .0, .04), .7 * u, .4)
		_tone(Color(1.05, .60, .62), .35 * u, .3)
		_back_off(3.0 * u, .3)
		if randf() < .5:
			G.fx.bolt(sp.global_position + d * randf_range(-1, 1.4), sp.global_position + G.rv(1.6), "blood", .04, .10, 2, .35)
		if randf() < .3:
			G.fx.burst(sp.global_position + d * randf_range(-1, 1.4), "blood", 2, 1.5, .10, .7, -1, THORN)
	var z: float = await _gather("thornspear", 1.1, "spearup", b, at_, .20, THORN[1], each)
	if z < 0:
		if is_instance_valid(sp):
			sp.queue_free()
		return
	b.queue_free()
	z = maxf(.3, z)
	own.cast_k = "spearout"
	own.cast_n = .5
	own.cast_t = .5
	_snd("whoosh_big", 7, 1.5)
	_snd("shing", 3, .7)
	_ink(own.mid(), [[2, Color(.12, .0, .02), Color(1, .10, .16), .07]])
	_shake(.5)
	_back_off(4.0, 1.4)
	var o := sp.global_position
	var goal: Vector3 = own.aim_pos()
	var c = _hot()
	if c == null:
		c = mag.mark(goal, 9.0)
	var tr = G.fx.trail(sp, "blood", .5, 26, .32, true, THORN)
	_hoop(o, goal - o, .3, 4.0, .35, THORN[1], 6.0, .14)
	var T := clampf(o.distance_to(goal) / 105.0, .16, 1.1)
	var n := 6 + int(12 * z)
	var t := 0.0
	var split := false
	var last := o
	while t < 1.0:
		await frame()
		t += tick() / T
		if c != null and is_instance_valid(c) and not c.dead:      # it does not miss. That is the unfair part
			goal = c.mid()
		var p := o.lerp(goal, minf(1.0, t))
		var d := (goal - last).normalized()
		if d.length() > .5:
			sp.global_transform = Transform3D((Basis(Quaternion(Vector3.UP, d)) if d.y > -.999 else Basis(Vector3.RIGHT, PI)) * Basis(Vector3.UP, t * 30) * Basis.from_scale(Vector3.ONE * 1.5 * own.size), p)
		last = p
		if t > .35 and not split:      # one goes in, a great many come out
			split = true
			Sfx.at("shing", p, 4, 1.4)
			_hoop(p, d, .4, 7.0, .4, THORN[1], 4.0, .12)
			for i in n:
				var k := _forge("thorn")
				k.global_position = p
				for m in k.get_children():      # point first
					(m as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO) * (m as Node3D).transform
				var e := goal + _disc(3.0 + 5.0 * z) if not aloft(goal, 6.0) else goal + G.rv(4.0)
				if not aloft(goal, 6.0):
					e = ground(e)
				_dart(p, (p + e) * .5 + G.rv(9.0) + Vector3(0, 6, 0), e, T * randf_range(.75, 1.15) + .12, "blood", .16, THORN, _thorned, k)
	if is_instance_valid(tr):
		tr.dead = true
	sp.queue_free()
	_ink(goal, [[3, Color(1, .08, .14), Color(.06, .0, .01), .07]])
	_flash(Color(.9, .1, .15), .18)
	Sfx.at("boom_m", goal, 6, 1.1)
	Sfx.at("slash", goal, 5, .5)
	_shake(.7, goal)
	_bristle(goal, 1.0 + 1.2 * z)
	ter.crater(goal, 3.0 + 2 * z, 1.4)
	wor.hurt(goal, 3.0 + 2 * z, 380, "blood")
	for q in foes(goal, 2.4 + z):
		mag.strike(q, S("blood", 180 + 340 * z, 1, ["pierce"]), 1, (q.mid() - o).normalized() * 14 + Vector3(0, 6, 0))
		if not ghost:
			q.put("bleed", 4.0)


func _thorned(p: Vector3) -> void:
	G.fx.burst(p, "blood", 12, 8, .26, .5, -1, THORN)
	Sfx.at("slash", p, -6, randf_range(1.2, 1.7))
	_bristle(p, .55)
	ter.crater(p, 1.4, .5)
	wor.hurt(p, 1.8, 120, "blood")
	for q in foes(p, 2.0):
		mag.strike(q, S("blood", 46), 1, Vector3(0, 4, 0), true)


## thorns, from the inside out
func _bristle(p: Vector3, s: float) -> void:
	var l := []
	var mt := _paint(Color("d8102a"), 2.0, .8)
	for i in 9 if s < .8 else 16:
		var d := G.rv().normalized()
		if d.y < -.2:
			d.y = -d.y
		var m: MeshInstance3D = G.fx.mi(_prism("vow_spike", [[.0, .06, .05], [.35, .045, .036], [1.0, .0, .0]]), mt, p)
		m.global_basis = Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(s, .01, s))
		l.append([m, d, randf_range(1.2, 2.6) * s])
	var t := 0.0
	while t < .85:
		await frame()
		t += tick()
		var u := (1.0 - pow(1.0 - minf(1.0, t / .13), 3.0)) * (1.0 - smoothstep(.55, .85, t))
		for q in l:
			q[0].global_basis = Basis(Quaternion(Vector3.UP, q[1])) * Basis.from_scale(Vector3(s * (.3 + .7 * u), maxf(.01, q[2] * u), s * (.3 + .7 * u)))
	for q in l:
		q[0].queue_free()


# ------------------------------------------------------------ seven walls, one of them always holds
func _petal_mesh() -> Mesh:
	if G.fx.meshes.has("petal"):
		return G.fx.meshes["petal"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 8
	const B := 14
	var at_ := func(i: int, k: int) -> Vector3:
		var x := i / float(A) * 2.0 - 1.0
		var y := k / float(B)
		var w := .46 * pow(sin(minf(1.0, y * .93 + .07) * PI * .5), .8) * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, y - .62) / .38, 2.2)))
		var notch := .05 * (1.0 - smoothstep(.0, .35, absf(x))) * smoothstep(.8, 1.0, y)
		return Vector3(x * w, .10 + y * .95 - notch, .20 * y * y + .10 * x * x * (1.0 - y * .5))      # cupped, like a hand
	for i in A:
		for k in B:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_uv(Vector2((i + q[0]) / float(A), (k + q[1]) / float(B)))
				st.add_vertex(at_.call(i + q[0], k + q[1]))
	G.fx.meshes["petal"] = st.commit()
	return G.fx.meshes["petal"]


func _petals(_f: Vector3, _a: Vector3) -> void:
	var me := int(own.get_meta("bloom", 0)) + 1
	own.set_meta("bloom", me)
	own.states["hexes"] = G.now + 9.0
	own.states["petals"] = G.now + 9.0
	own.hexes = 1.0
	own.hex_hits.clear()
	own.cast_k = "petal"
	own.cast_n = .9
	own.cast_t = .9
	_snd("chime", 4, .7)
	_snd("light", 2, .8)
	_snd("ice", -4, 1.3)
	var n := Node3D.new()
	add_child(n)
	var l := []
	for i in 14:      # seven, and seven smaller ones behind them that only look on
		var m: MeshInstance3D = G.fx.mi(_petal_mesh(), G.shader_mat("petal", {"open": 0.0, "col": Color("ff5aa8") if i < 7 else Color("c84aff")}), Vector3.ZERO, n)
		m.rotation.z = -i * TAU / 7 + (0.0 if i < 7 else TAU / 14)
		m.scale = Vector3.ONE * (1.35 if i < 7 else .74)
		m.position.z = 0.0 if i < 7 else .12
		m.extra_cull_margin = 4
		l.append(m)
	var hub := _glow(Color("ff8ac8"), 2.4, 1.2, n)
	hub.scale = Vector3.ONE * .34
	_hoop(own.mid() + own.facing() * 1.3, own.facing(), .2, 4.5, .4, Color("ff9ad8"), 0.0, .12)
	var t := 0.0
	var left := 7
	var fell := [9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0]
	var hits0 := 0.0
	while is_instance_valid(own) and own.has_state("petals") and own.has_state("hexes") and int(own.get_meta("bloom")) == me and not own.dead:
		await frame()
		var dt := mine()
		t += dt
		var f: Vector3 = own.facing()
		n.visible = not (ghost and own.hidden())
		n.global_position = own.mid() + (f * 1.25 + Vector3(0, .15, 0)) * own.size
		n.global_basis = Basis.looking_at(-f, Vector3.UP) * Basis(Vector3.FORWARD, t * .10) * Basis.from_scale(Vector3.ONE * own.size)
		var now := ceili(own.hexes * 7.0 - .001)
		while left > now and left > 0:      # there goes one
			left -= 1
			fell[left] = 0.0
			var p: Vector3 = l[left].global_position + l[left].global_basis.y * .8
			G.fx.burst(p, "light", 26, 7, .22, .8, -1, [Color(1.8, 1.4, 1.7), Color("ff7ac0"), Color("c03a9a")])
			Sfx.at("ice", p, 3, 1.1 + left * .06)
		var last: float = own.t - own.hex_hits[0][1] if own.hex_hits.size() > 0 else 9.0
		if last < hits0:      # the arm behind it feels that
			own.cast_k = "petal"
			own.cast_n = .5
			own.cast_t = .5
		hits0 = last
		for i in 14:
			var mt: ShaderMaterial = l[i].material_override
			mt.set_shader_parameter("open", clampf(t * 4.5 - (i % 7) * .16, 0, 1))
			mt.set_shader_parameter("hit", last)
			fell[i % 7] += dt * .5
			mt.set_shader_parameter("gone", 0.0 if i % 7 < left else clampf(fell[i % 7] / .35, 0, 1))
			l[i].visible = i % 7 < left or fell[i % 7] < .35
	if is_instance_valid(own) and int(own.get_meta("bloom")) == me:
		own.states.erase("petals")
	var o := 0.0
	while o < 1.0:
		await frame()
		o += mine() / .4
		for i in 14:
			if i % 7 < left:
				l[i].material_override.set_shader_parameter("gone", o)
		hub.scale = Vector3.ONE * maxf(.01, .34 * (1.0 - o))
	n.queue_free()


# ------------------------------------------------------------ a hill at sunset, and nothing on it but swords
func _gear_mesh() -> Mesh:
	if G.fx.meshes.has("cog"):
		return G.fx.meshes["cog"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 144
	var quad := func(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
		for v in [a, b, c, a, c, d]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(v.x, v.y, 0))
	for i in N:
		var a0 := i * TAU / N
		var a1 := (i + 1) * TAU / N
		var u0 := Vector2(cos(a0), sin(a0))
		var u1 := Vector2(cos(a1), sin(a1))
		var tooth := 1.0 if (i / 4) % 2 == 0 else .88
		quad.call(u0 * .70, u1 * .70, u1 * tooth, u0 * tooth)
		quad.call(u0 * .16, u1 * .16, u1 * .27, u0 * .27)
	for i in 6:
		var u := Vector2.from_angle(i * TAU / 6)
		var s := u.orthogonal() * .05
		quad.call(u * .25 - s, u * .25 + s, u * .72 + s * 1.5, u * .72 - s * 1.5)
	G.fx.meshes["cog"] = st.commit()
	return G.fx.meshes["cog"]


func _bladehill(_f: Vector3, _a: Vector3) -> void:
	const R := 42.0
	const SECS := 13.0
	const N := 110
	var o := pp()
	own.cast_k = "vow"
	own.cast_n = .9
	own.cast_t = .9
	_snd("fire", 4, .5)
	_snd("domain", 4, .9)
	_mood(Color(.62, .26, .06), .75, SECS)
	_tone(Color(1.28, .84, .52), .60, SECS)
	await G.wait(.45)
	if own.dead:
		return
	_snd("legend", 3, .7)
	_snd("whoosh_big", 5, .5)
	_flash(Color(1, .7, .35), .3)
	G.fx.ring(o, R, "fire", 1.2, .05)
	_hoop(o + Vector3(0, .6, 0), Vector3.UP, 2, R * 1.1, 1.1, Color("ffa04a"), 0.0, .05)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = G.mesh("sword")
	mm.instance_count = N
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-R, -60, -R), Vector3(R * 2, 160, R * 2))
	add_child(mi)
	mi.global_position = o
	var sw := []      # where, how far away, which way it leans, when it was last pulled out
	for i in N:
		var a := i * 2.39996
		var r := 3.0 + (R - 4.0) * sqrt((i + .5) / N)
		var p := ground(o + Vector3(cos(a) * r, 0, sin(a) * r))
		var z := randf_range(1.15, 1.75)      # hilt up, a third of the blade in the ground
		sw.append([p, r, Basis.from_euler(Vector3(PI + G.to(.38), randf() * TAU, G.to(.38))) * Basis.from_scale(Vector3.ONE * z), -9.0, 1.1 * z])
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * .001), p - o - Vector3(0, 3, 0)))
	var cogs := []
	for i in 4:      # and wheels turning in the sky, slowly, for no reason anybody will tell you
		var mt := _plain(Color(.23, .11, .07).lerp(Color(.75, .36, .15), .20 * i))
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		var m: MeshInstance3D = G.fx.mi(_gear_mesh(), mt)
		m.extra_cull_margin = 100
		var a := atan2(own.facing().z, own.facing().x) + (i - 1.5) * .62
		m.global_position = o + Vector3(cos(a) * (150 + i * 18), 74 + (i * 37) % 52, sin(a) * (150 + i * 18))
		m.scale = Vector3.ONE * .01
		cogs.append([m, [34.0, 52.0, 42.0, 27.0][i], [.10, -.06, .08, -.14][i], 0.0])
	var t := 0.0
	var tk := .75
	var ek := 0.0
	var k := 0
	while t < SECS and not own.dead:
		await frame()
		var dt := mine()
		t += dt; tk -= dt; ek -= dt
		var out := smoothstep(SECS - .8, SECS, t)
		for i in N:
			var q: Array = sw[i]
			var up := smoothstep(0.0, .35, t * 40.0 / R - q[1] / R) if t < 2.4 else 1.0
			up *= smoothstep(1.0, 1.5, t - q[3]) * (1.0 - out)
			mm.set_instance_transform(i, Transform3D(q[2] * Basis.from_scale(Vector3.ONE * maxf(.001, up)), q[0] - o + Vector3(0, q[4] - (1.0 - up) * 1.6, 0)))
		for q in cogs:
			q[3] += dt * q[2]
			var m: MeshInstance3D = q[0]
			var to: Vector3 = (o - m.global_position).normalized()
			m.global_basis = Basis.looking_at(to, Vector3.UP) * Basis(Vector3.BACK, q[3]) * Basis.from_scale(Vector3.ONE * maxf(.01, q[1] * smoothstep(.2, 1.4, t) * (1.0 - out)))
		if ek <= 0:
			ek = .12
			_mood(Color(.62, .26, .06), .75 * (1.0 - out), .6)
			for i in 3:
				G.fx.burst(ground(o + _disc(R * .8)) + Vector3(0, .5, 0), "fire", 2, 1.4, .12, 2.2, -1, [Color(1.9, 1.3, .6), Color("ff9a3a"), Color("c8401a")])
		if tk > 0 or t > SECS - 1.0:
			continue
		tk = .085
		k += 1
		var best := -1
		for i in 4:      # whichever happens to stand well for it
			var j := randi() % N
			if t - sw[j][3] > 1.6 and (best < 0 or sw[j][0].distance_to(own.mid()) < sw[best][0].distance_to(own.mid())):
				best = j
		if best < 0:
			continue
		var g: Vector3 = own.aim_pos()
		var c = mag.mark(g, 7.0) if k % 4 != 0 else null
		var others: Array = foes(o, R) if k % 4 == 0 else []
		if others.size() > 0:
			c = others[randi() % others.size()]
		var e: Vector3 = c.mid() + G.rv(.5) if c else (g + _disc(3.0) if aloft(g, 6.0) else ground(g + _disc(3.5)))
		sw[best][3] = t
		var a: Vector3 = sw[best][0] + Vector3(0, .8, 0)
		_loose_blade(a, e, k)
		if own.cast_t <= .05 and k % 3 == 0:
			own.cast_k = "petal"
			own.cast_n = .4
			own.cast_t = .4
	for q in cogs:
		q[0].queue_free()
	mi.queue_free()


## out of the ground, a turn in the air to see where it is going, and off
func _loose_blade(a: Vector3, e: Vector3, i: int) -> void:
	var h := Node3D.new()
	add_child(h)
	var m := MeshInstance3D.new()
	m.mesh = G.mesh("sword")
	h.add_child(m)
	m.scale = Vector3.ONE * randf_range(1.2, 1.6)
	var up := a + Vector3(G.to(.6), randf_range(2.0, 4.0), G.to(.6))
	var d := (e - up).normalized()
	var aim_ := Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -PI / 2)
	var t := 0.0
	h.global_position = a
	while t < 1.0:
		await frame()
		t += tick() / .26
		var u := smoothstep(0, 1, t)
		h.global_position = a.lerp(up, u)
		h.global_basis = Basis(Quaternion(Vector3.RIGHT, PI).slerp(aim_.get_rotation_quaternion(), u))
	h.global_basis = Basis.IDENTITY
	m.basis = Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(m.scale)
	if i % 2 == 0:
		Sfx.at("metal", up, -7, randf_range(1.4, 2.0))
	_dart(up, (up + e) * .5, e, clampf(up.distance_to(e) / 100.0, .05, .7), "light", .20, [Color(1.8, 1.5, 1.1), Color("ffb060"), Color("ff6a2a")], _blade_lands, h)


func _blade_lands(p: Vector3) -> void:
	G.fx.burst(p, "metal", 8, 9, .22, .4)
	if randf() < .35:
		G.fx.boom(p, 1.5, "fire", "metal")
		ter.crater(p, 1.4, .4)
		mag.spike("sword", ter.surf(p) - Vector3(0, .5, 0), 1.3, 2.0, Vector3(G.to(.4), 0, G.to(.4)))
	wor.hurt(p, 1.9, 140, "metal")
	for c in foes(p, 2.0):
		mag.strike(c, S("metal", 48), 1, (c.mid() - pp()).normalized() * 5 + Vector3(0, 2, 0), true)


# ------------------------------------------------------------ he had nothing to do but practise on birds
func _swallow(_f: Vector3, _a: Vector3) -> void:
	var sw := _forge("nodachi")
	own.cast_k = "swallow"
	own.cast_n = .9
	own.cast_t = .9
	_snd("shing", 0, .6)
	_mood(Color(.16, .12, .30), .6, 1.6)
	_tone(Color(.78, .76, 1.05), .4, 1.2)
	var t := 0.0
	var side := _right(own.facing())
	while t < .50 and not own.dead:      # the stance is most of it
		await frame()
		t += mine()
		own.cast_k = "swallow"
		own.cast_t = maxf(own.cast_t, .3)
		side = _right(own.facing())
		_hold_it(sw, (own.facing() - side * .12 + Vector3(0, .05, 0)).normalized(), true, PI / 2)
		_back_off(-1.0 * minf(1.0, t * 3), .3, .3)
		if t > .2 and randf() < .3:
			_glint(sw, sw.global_basis.y * randf_range(.5, 1.6), Color(1.6, 1.7, 2.0), .2, .02)
	if own.dead:
		sw.queue_free()
		return
	own.cast_k = "swallowcut"
	own.cast_n = .5
	own.cast_t = .5
	_snd("shing", 5, 1.5)
	_snd("slash", 5, 1.3)
	_snd("whoosh_big", 4, 2.0)
	_back_off(3.0, 1.0)
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	side = _right(d)
	var up := side.cross(d).normalized()
	if up.y < 0:
		up = -up
	var o: Vector3 = own.mid() + d * .6
	const REACH := 8.5
	_ink(o + d * 4, [[2, Color(.03, .02, .10), Color(.80, .82, 1), .07], [1, Color(1, 1, 1), Color(.05, .04, .16), .05]])
	# down over the head, round from the side, and up out of the way back. Not one after another: all three of them now
	var cuts := [[up, deg_to_rad(115), deg_to_rad(-35)], [side, deg_to_rad(110), deg_to_rad(-110)], [(-side * .75 - up * .66).normalized(), deg_to_rad(95), deg_to_rad(-120)]]
	var ps := []
	for q in cuts:
		for ring in 3:
			var pts := PackedVector3Array()
			for i in 29:
				var a := lerpf(q[1], q[2], i / 28.0)
				pts.append(o + (d * cos(a) + (q[0] as Vector3) * sin(a)) * (REACH - ring * .55) * (.86 + .14 * cos(a)))
			ps.append([pts, [1.0, .45, .22][ring], 0.0, 1.0])
	G.fx.arc(ps, .055, [Color(2.0, 2.0, 2.0), Color("a8b4ff")], .42, .07, .0)
	for q in cuts:
		var nrm: Vector3 = d.cross(q[0]).normalized()
		wor.swipe(wor.halves.plane(o + d * 4.5, nrm), o + d * 4.5, REACH * .62, 520, d * 5, true)
	_shake(.5)
	for c in foes(o + d * REACH * .45, REACH * .75):
		if (c.mid() - o).dot(d) > -1.0:
			wor.edge = wor.halves.plane(c.mid(), d.cross(cuts[randi() % 3][0]).normalized())
			mag.strike(c, S("metal", 520), 1, d * 12 + Vector3(0, 6, 0))
			wor.edge = null
			G.fx.burst(c.mid(), "blood", 22, 9, .26, .6)
			for q in cuts:
				_cut(c.mid(), q[0], 6.5, .16, .32, Color("8a90ff"))
	t = 0.0
	while t < .42 and not own.dead:
		await frame()
		t += tick()
		var a := lerpf(deg_to_rad(110), deg_to_rad(-100), 1.0 - pow(1.0 - minf(1.0, t / .10), 2.0))
		_hold_it(sw, (d * cos(a) + side * sin(a)).normalized(), true, PI / 2)
	_let_go(sw, [Color(1.6, 1.7, 2.0), Color("a8b4ff"), Color("5a5ac8")])
