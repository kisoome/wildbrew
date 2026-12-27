extends "res://scripts/grand.gd"
## The top shelf: spells that end the argument. Suns, storms with faces, shrines with teeth.
var cut_m: Mesh
var fine_m: SphereMesh
var white_m: StandardMaterial3D
var dark_m: StandardMaterial3D


# ------------------------------------------------------------ shared tricks
## time as your own hands feel it: stopped clocks do not stop the one who stopped them
func mine() -> float:
	return get_process_delta_time() if G.main.stopped() else tick()


func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _show_up(p: Vector3, far := 170.0) -> bool:
	return G.player.global_position.distance_to(p) < far


## motes that spiral in from all around and vanish into `to`
func _infall(to: Node3D, r: float, n: int, el: String, time: float, w := .3) -> void:
	for i in n:
		_mote(to, G.rv().normalized() * r * randf_range(.6, 1.2), el, time * randf_range(.6, 1.1), w)


func _mote(to: Node3D, off: Vector3, el: String, time: float, w: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = to.global_position + off
	var tr = G.fx.trail(n, el, w, 16, .32)
	var ax := off.cross(Vector3(.3, 1, .2)).normalized()
	var t := 0.0
	while t < 1.0:
		await frame()
		t += mine() / time
		if not is_instance_valid(to):
			break
		n.global_position = to.global_position + off.rotated(ax, t * t * 3.2) * (1.0 - t * t)
	if is_instance_valid(tr):
		tr.dead = true
	n.queue_free()


## one clean cut hanging in the air: white, thin, gone
func _cut(p: Vector3, dir: Vector3, L: float, w := .22, life := .20, col := Color(.75, .05, .12)) -> void:
	if not _show_up(p):
		return
	if cut_m == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 17:
			var x := i / 8.0 - 1.0
			var h := (1.0 - x * x) * (1.0 - .25 * x)
			st.add_vertex(Vector3(x, h, 0)); st.add_vertex(Vector3(x, -h * .8, 0))
		cut_m = st.commit()
	var cam: Vector3 = G.player.cam.global_position
	var z := (cam - p).normalized()
	var x_ := dir.slide(z).normalized()
	if x_.length() < .5:
		x_ = Vector3.UP.slide(z).normalized()
	var b := Basis(x_, z.cross(x_).normalized(), z)
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(cut_m, _plain(col if i == 0 else Color(1.9, 1.9, 1.9)), p + z * (.05 + i * .06))
		var ww := w * (2.6 if i == 0 else 1.0)
		m.global_basis = b * Basis.from_scale(Vector3(L * .15, ww, 1))
		var tw := m.create_tween()
		tw.tween_property(m, "global_basis", b * Basis.from_scale(Vector3(L * .5, ww, 1)), life * .3).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "global_basis", b * Basis.from_scale(Vector3(L * .56, .01, 1)), life * .7).set_ease(Tween.EASE_IN)
		tw.tween_callback(m.queue_free)


func _shell(c: Array, cut := .5, rep := Vector2(6, 3), scroll := Vector2(.3, .2)) -> MeshInstance3D:
	var m: MeshInstance3D = _ball(G.fx.swirl_mat(c, {"rep": rep, "scroll": scroll, "twist": .8, "cut": cut, "fade_a": .02, "fade_b": .02, "power": 2.4}))
	m.extra_cull_margin = 400
	return m


## round however close you stand
func _ball(mat: Material, p := Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	if fine_m == null:
		fine_m = SphereMesh.new()
		fine_m.radius = 1.0; fine_m.height = 2.0; fine_m.radial_segments = 72; fine_m.rings = 36
	return G.fx.mi(fine_m, mat, p, parent)


## a star one unit wide: [the node, its skin, its flames]
func _star(cols: Array) -> Array:
	var n := Node3D.new()
	add_child(n)
	var skin := _ball(G.shader_mat("sun", {"hot": cols[0], "mid": cols[1], "edge": cols[2]}), Vector3.ZERO, n)
	var q := QuadMesh.new()
	q.size = Vector2(4, 4)
	var fl: MeshInstance3D = G.fx.mi(q, G.shader_mat("corona", {"hot": cols[0], "mid": cols[1], "edge": cols[2]}), Vector3.ZERO, n)
	for m in [skin, fl]:
		m.extra_cull_margin = 300
	return [n, skin.material_override, fl.material_override]


func _drop(m: Node, prop: String, to: Variant, t: float) -> void:
	var tw := m.create_tween()
	tw.tween_property(m, prop, to, t)
	tw.tween_callback(m.queue_free)


# ------------------------------------------------------------ the little sun
## it starts as a spark over your hand. It does not stay one.
func _nuke(_f: Vector3, aim: Vector3) -> void:
	_mood(Color(1.0, .52, .14), .55, 8)
	_snd("legend", -6, .7)
	var sn := _star([Color(1, .97, .78), Color(1, .70, .16), Color(1, .34, .06)])
	var n: Node3D = sn[0]
	var over := func(rr: float) -> Vector3: return own.mid() + Vector3(0, 1.6 + rr * 1.16, 0)
	n.global_position = over.call(.3)
	_infall(n, 13, 30, "fire", 2.2, .12)
	var t := 0.0
	var tk := 0.0
	var R := .3
	while t < 2.8:   # "who decided that?"
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		R = lerpf(.35, 9.5, pow(clampf(t / 2.8, 0, 1), 2.2))
		n.global_position = over.call(R)
		n.scale = Vector3.ONE * R
		own.cast_k = "raise"
		own.cast_t = .4
		_shake(.05 + R * .025, n.global_position)
		if tk <= 0:
			tk = .22
			G.fx.light(n.global_position, Color(1, .72, .32), 24 + R * 9, 5 + R * .5, .4)
			Sfx.at("fire", n.global_position, -4 + R * .7, .75 - R * .03)
			if R > 3:
				ter.daub(pp(), R * 1.8, 0, .35)
				G.fx.ring(pp(), R * 2.2, "fire", .7, .12)
				for c in foes(n.global_position, R + 5):
					mag.strike(c, S("fire", 40), 1, (c.global_position - pp()).normalized() * 6, true)
	_snd("whoosh_big", 6, .45)
	own.cast_k = "slam"
	own.cast_n = .7
	own.cast_t = .7
	var goal: Vector3 = ground(own.aim_pos())
	var v := 5.0
	t = 0.0
	while t < 9.0:   # slow, enormous, and not in the least interested in what is in the way
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		v = minf(46.0, v + dt * 30)
		goal = ground(goal.move_toward(ground(own.aim_pos()), dt * 12))
		var q := n.global_position.move_toward(goal, dt * v)
		n.global_position = q
		_shake(.3, q)
		var g := ground(q)
		if tk <= 0:
			tk = .10
			G.fx.light(q, Color(1, .72, .32), 90, 11, .3)
			var gap := q.y - R - g.y
			if gap < 5:
				ter.daub(g, R * 1.3, 0, 1.0)
				wor.hurt(g + Vector3(0, 1, 0), R * 1.05, 400, "fire")
				G.fx.puffs(g + _disc(R), 2.2, "fire", 4, .9)
				if gap < 0:
					ter.crater(g, sqrt(maxf(1.0, R * R - pow(q.y - g.y, 2))) * 1.05, minf(2.2, -gap * .4), .1)
			for c in foes(q, R + 1.5):
				mag.strike(c, S("fire", 160), 1, (c.global_position - q).normalized() * 9 + Vector3(0, 7, 0), true)
		if q.distance_to(goal) < R * .35 or q.distance_to(g) < R * .3:
			break
	var p := ground(n.global_position)
	t = 0.0
	Sfx.at("boom_l", p, 8, .5)
	while t < .75:   # it settles in
		await frame()
		var dt := tick()
		t += dt
		n.scale = Vector3.ONE * R * (1.0 + t * .5 + .05 * sin(t * 60))
		n.global_position = n.global_position.lerp(p + Vector3(0, R * .2, 0), minf(1, dt * 4))
		_shake(.5, p)
	n.queue_free()
	_sunburst(p)


func _sunburst(p: Vector3) -> void:
	_snd("nuke", 3)
	_flash(Color(1, .98, .9), 1.0)
	G.fx.ripple = .01
	_shake(1.0)
	G.fx.hitstop = .12
	_mood(Color(1, .38, .08), .95, 9)
	for i in 3:
		G.fx.light(p + Vector3(0, 6 + i * 9, 0), Color(1, .6, .2), 130, 15, 3.5)
	ter.crater(p, 29, 13, .3)
	ter.daub(p, 52, 0, 1.0)
	for c in foes(p, 50):
		mag.strike(c, S("fire", 1700), clampf(1.1 - c.global_position.distance_to(p) / 62, .2, 1), (c.global_position - p).normalized() * 40 + Vector3(0, 18, 0))
	wor.hurt(p, 41, 900, "fire")
	if pp().distance_to(p) < 55:
		own.vel += (pp() - p).normalized() * 22 + Vector3(0, 11, 0)
		own.air = true
	G.fx.ring(p, 80, "fire", 2.2, .10)
	G.fx.ring(p, 52, "light", 1.4, .16)
	G.fx.dome(p, 66, Color(1, .7, .4), 1.0)
	G.fx.flash_ball(p + Vector3(0, 6, 0), 30, G.fx.pal("fire"))
	wor.scatter("p_stone0", p + Vector3(0, 3, 0), 60, 34, Vector3(0, 16, 0), 1.6, Color("a08070"))
	for i in 14:
		var a := i * TAU / 14
		G.fx.puffs(ground(p + Vector3(cos(a), 0, sin(a)) * 25) + Vector3(0, 1.5, 0), 7, "fire", 7, 3.4, Color(.45, .36, .34), .4, .05)
	for i in 9:   # the stem
		G.fx.puffs(p + Vector3(0, 2 + i * 4.2, 0), 7.5 - absf(i - 4) * .4, "fire", 9, 5.5 - i * .1, Color(.30, .22, .24), 1.6, .16)
		await G.wait(.07)
	for k in 2:   # the cap
		for i in 11:
			var a := i * TAU / 11 + k * .3
			G.fx.puffs(p + Vector3(cos(a) * (12 - k * 5), 37 + k * 6, sin(a) * (12 - k * 5)), 9.5, "fire", 9, 5.8, Color(.32, .23, .25), 1.2, .20)
		await G.wait(.1)
	for i in 26:
		await G.wait(.12)
		var q := p + _disc(32)
		G.fx.burst(ground(q) + Vector3(0, 1, 0), "fire", 10, 4, .5, 1.6)
		if i % 6 == 0:
			G.fx.decal(q, 6, 5, "fire", 3)


# ------------------------------------------------------------ a star, all of it at once
func _supernova(_f: Vector3, aim: Vector3) -> void:
	var fl2: Vector3 = aim - pp()
	fl2.y = 0
	fl2 = fl2.normalized() * clampf(fl2.length(), 95.0, 150.0) if fl2.length() > 1 else own.facing() * 95.0
	var p := ground(pp() + fl2)
	var o := p + Vector3(0, 52, 0)
	G.main.sky.starry(24.0)
	_mood(Color(.06, .03, .16), .75, 6)
	_snd("legend", -4, .45)
	var sn := _star([Color(1, .95, .7), Color(1, .72, .25), Color(1, .40, .10)])
	var n: Node3D = sn[0]
	n.global_position = own.hand()
	var from := n.global_position
	var t := 0.0
	var tk := 0.0
	while t < 3.2:   # it swells: yellow, orange, red
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		var u := clampf(t / 3.2, 0, 1)
		n.global_position = from.lerp(o, smoothstep(0, .5, u))
		n.scale = Vector3.ONE * lerpf(.3, 24.0, pow(u, 1.6) )
		for k in [1, 2]:   # yellow, orange, red
			sn[k].set_shader_parameter("mid", Color(1, .72, .25).lerp(Color(1, .24, .10), u))
			sn[k].set_shader_parameter("edge", Color(1, .40, .10).lerp(Color(.60, .04, .08), u))
			sn[k].set_shader_parameter("hot", Color(1, .95, .7).lerp(Color(1, .66, .3), u))
		_shake(.05 + u * .2, p)
		if own.cast_t < .2 and u < .4:
			own.cast_k = "raise"
			own.cast_t = .4
		if tk <= 0:
			tk = .16
			_infall(n, 75, 5, ["fire", "light", "arcane"].pick_random(), 1.3, .55)
			G.fx.light(p + Vector3(0, 12, 0), Color(1, .45, .2), 80, 4 * u, .5)
	var was := n.scale.x
	t = 0.0
	_snd("void", 4, .5)
	while t < .85:   # and then the fire in the middle goes out
		await frame()
		t += mine()
		n.scale = Vector3.ONE * maxf(.35, was * (1.0 - pow(minf(1, t / .6), 3.0)))
	for k in [1, 2]:
		sn[k].set_shader_parameter("hot", Color(1, 1, 1))
		sn[k].set_shader_parameter("mid", Color(.70, .88, 1))
		sn[k].set_shader_parameter("edge", Color(.35, .5, 1))
		sn[k].set_shader_parameter("power", 2.4)
	if not ghost:
		own.shield = maxf(own.shield, 60.0)
	n.scale = Vector3.ONE * 2.4
	_snd("nuke", 6, .55)
	_snd("boom_l", 4, .4)
	_flash(Color(1, 1, 1), 1.0)
	G.fx.ripple = .01
	_shake(1.0)
	_mood(Color(.75, .85, 1.0), .8, 5)
	var sh := []
	for q in [[Color(1, 1, 1), Color(.35, .62, 1), 2.2], [Color(1, .85, 1), Color(.85, .25, 1), 3.4], [Color(1, .9, .6), Color(1, .42, .12), 5.0]]:
		var m := _ball(G.shader_mat("blast", {"hot": q[0], "col": q[1], "pw": q[2]}), o)
		m.extra_cull_margin = 900
		sh.append(m)
	var flat: MeshInstance3D = G.fx.mi(G.fx.lathe("halo_ring", func(u_): return .45 + u_ * .55, .02, 72, 4), G.fx.swirl_mat([Color(2.4, 2.4, 2.4), Color("bfe4ff"), Color("7a6aff")], {"rep": Vector2(9, 1), "scroll": Vector2(.2, -1.2), "twist": .6, "cut": .36, "fade_a": .5, "fade_b": .05, "power": 2.8}), o)
	flat.rotation = Vector3(.32, 0, .2)
	flat.extra_cull_margin = 900
	ter.crater(p, 46, 19, .2)
	var hs: Array = [] if ghost else wor.builds.filter(func(b): return b.alive > 0 and b.p.distance_to(p) < 430)
	hs.sort_custom(func(a, b): return a.p.distance_to(p) < b.p.distance_to(p))
	var done := []
	var R := 0.0
	var i := 0
	t = 0.0
	while R < 430.0:   # the edge of it rolls across the country
		await frame()
		var dt := minf(.05, tick())
		t += dt
		var r0 := R
		R += dt * (95.0 + t * 26.0)
		for k in 3:
			sh[k].scale = Vector3.ONE * R * (1.0 - k * .10)
			sh[k].material_override.set_shader_parameter("amt", 1.5 - R / 430.0 * 1.4)
		flat.scale = Vector3(R * 1.9, 1, R * 1.9)
		flat.material_override.set_shader_parameter("prog", clampf(R / 400.0, 0, 1))
		if not ghost:
			wor.wipe(p, r0, R)
			while hs.size() > 0 and hs[0].p.distance_to(p) < R:
				var b: Dictionary = hs.pop_front()
				wor.hit_builds(b.p, b.r + 2.0, 400, (b.p - p).normalized() * 16 + Vector3(0, 9, 0))
		for k in 5:   # glass and ash
			i += 1
			var a := i * 2.399
			ter.daub(p + Vector3(cos(a), 0, sin(a)) * R, 15 + R * .06, 0, 1.0)
		if i % 25 == 0 and R < 260:
			ter.crater(ground(p + _disc(R)), randf_range(5, 11), randf_range(2, 4), .25)
		for c in foes(p, R):
			if not done.has(c):
				done.append(c)
				mag.strike(c, S("light", 6000), clampf(1.2 - c.global_position.distance_to(p) / 480.0, .25, 1), (c.global_position - p).normalized() * 45 + Vector3(0, 26, 0))
		var me: Vector3 = G.player.global_position   # the part of the wall you can see coming
		var to_me := Vector3(me.x - p.x, 0, me.z - p.z)
		var a0 := atan2(to_me.z, to_me.x)
		for k in 2:
			var a := a0 + G.to(minf(PI, 60.0 / maxf(R, 8.0)))
			var q := ground(p + Vector3(cos(a), 0, sin(a)) * R)
			if q.distance_to(me) < 190 and q.distance_to(me) > 22:
				G.fx.puffs(q + Vector3(0, 2, 0), 4.0, "fire" if randf() < .5 else "light", 4, 1.6, Color(.55, .48, .55), 1.0, .3)
		_shake(clampf(1.1 - absf(R - to_me.length()) / 120.0, .1, .9), me)
	for k in 3:
		sh[k].queue_free()
	flat.queue_free()
	_nebula(o)
	t = 0.0
	while t < 16.0:   # a small, very dense thing stays behind for a while
		await frame()
		var dt := tick()
		t += dt
		n.scale = Vector3.ONE * (1.5 + .5 * sin(t * 26)) * (1.0 if t < 14 else maxf(.02, (16 - t) * .5))
	n.queue_free()


## what is left of a star is prettier than the star
func _nebula(o: Vector3) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	for i in 2:
		var mt: ShaderMaterial = G.shader_mat("nebula", {"a": [Color(1, .32, .66), Color(.45, .3, 1)][i], "b": [Color(.12, .70, 1), Color(.15, 1, .75)][i], "c": [Color(1, .62, .25), Color(1, .4, .7)][i], "seed": 1.7 + i * 3.1 + rng.randf(), "amt": 0.0})
		var m: MeshInstance3D = G.fx.mi(q, mt, o + Vector3(0, 12 + i * 6, 0))
		m.extra_cull_margin = 400
		m.scale = Vector3.ONE * 30
		var set_ := func(v: float): mt.set_shader_parameter("amt", v)
		var tw := m.create_tween()
		tw.tween_property(m, "scale", Vector3.ONE * (118 + i * 40), 4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_method(set_, 0.0, 1.15 - i * .35, 2.5)
		tw.tween_property(m, "scale", Vector3.ONE * (150 + i * 50), 14.0)
		tw.parallel().tween_method(set_, 1.15 - i * .35, 0.0, 14.0)
		tw.tween_callback(m.queue_free)

# ------------------------------------------------------------ something in the storm has a face
func _zeus(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	var back: Vector3 = p - pp()
	back.y = 0
	back = back.normalized() if back.length() > 1 else own.facing()
	_mood(Color(.07, .08, .22), .95, 7.5)
	_snd("storm", 2, .4)
	_snd("legend", -6, .5)
	var top := p + back * 30 + Vector3(0, 8, 0)
	mag.cloud(top + back * 26 + Vector3(0, 44, 0), 34, "storm", 7.0)
	G.fx.decal(p, 20, 0, "storm", 3.4, 2.2, 2.4)
	var k: Node3D = G.model("stormking")
	add_child(k)
	k.global_position = top
	k.rotation.y = atan2(-back.x, -back.z)
	k.scale = Vector3.ONE * 12.0
	var mat: ShaderMaterial = G.shader_mat("spirit", {"col": Color("6a86ff"), "hot": Color(1.5, 1.5, 1.2), "amt": 0.0, "foot": .7, "soft": 1.6})
	for m in k.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, mat)
		m.extra_cull_margin = 100
	var sk: Skeleton3D = k.find_children("*", "Skeleton3D", true, false)[0]
	var arm := sk.find_bone("armR")
	var fore := sk.find_bone("foreR")
	var hd := sk.find_bone("head")
	var ch := sk.find_bone("chest")
	var up := Quaternion(Vector3.LEFT, Vector3(-.42, .88, -.30).normalized())
	var down := Quaternion(Vector3.LEFT, Vector3(.15, -.62, .80).normalized())
	var hand := func() -> Vector3: return sk.global_transform * sk.get_bone_global_pose(fore) * Vector3(-1.35, 0, .15)
	var t := 0.0
	var tk := 0.0
	while t < 1.9:   # he looks down. He finds you interesting
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		mat.set_shader_parameter("amt", smoothstep(0.0, .8, t))
		var u := smoothstep(.5, 1.4, t)
		sk.set_bone_pose_rotation(arm, Quaternion.IDENTITY.slerp(up, u))
		sk.set_bone_pose_rotation(fore, Quaternion(Vector3.UP, -.55 * u))
		sk.set_bone_pose_rotation(hd, Quaternion(Vector3.RIGHT, .42 * u))
		sk.set_bone_pose_rotation(ch, Quaternion(Vector3.UP, -.35 * u))
		_shake(.12 + u * .15, p)
		if tk <= 0:
			tk = .07
			var h: Vector3 = hand.call()
			if u > .1:
				var d := (h - p).normalized()
				G.fx.bolt(h - d * 13 * u, h + d * 15 * u, "storm", .55 * u, .12, 2, .10)
				G.fx.light(h, Color("fff2a0"), 60, 8, .12)
			if randf() < .4:
				G.fx.bolt(top + Vector3(G.to(34), 38, G.to(34)), top + Vector3(G.to(26), 14, G.to(20)), "storm", .3, .16, 3)
				_flash(Color(.8, .85, 1), .12)
	t = 0.0
	while t < .16:
		await frame()
		t += mine()
		var u := smoothstep(0.0, .16, t)
		sk.set_bone_pose_rotation(arm, up.slerp(down, u))
		sk.set_bone_pose_rotation(ch, Quaternion(Vector3.UP, lerpf(-.35, .45, u)) * Quaternion(Vector3.RIGHT, .3 * u))
	var h: Vector3 = hand.call()
	for i in 3:
		G.fx.bolt(h, p, "storm", [2.6, 1.5, .9][i], .55 + i * .1, 7, .09 + i * .05)
	_flash(Color(1, 1, .92), 1.0)
	G.fx.ripple = .01
	_shake(1.0)
	_snd("storm", 8, .55)
	Sfx.at("boom_l", p, 10, .55)
	G.fx.pillar(p, 6, 90, "storm", 1.0, 3.0)
	G.fx.boom(p + Vector3(0, 2, 0), 17, "storm", "light")
	G.fx.dome(p, 40, Color("c8d0ff"), .7)
	G.fx.ring(p, 44, "storm", 1.0, .14)
	ter.crater(p, 17, 8, .3)
	ter.daub(p, 28, 0, 1.0)
	for c in foes(p, 34):
		mag.strike(c, S("storm", 1500), clampf(1.15 - c.global_position.distance_to(p) / 45, .3, 1), (c.global_position - p).normalized() * 26 + Vector3(0, 17, 0))
	wor.hurt(p, 24, 700, "storm")
	wor.scatter("p_stone0", p + Vector3(0, 2, 0), 40, 26, Vector3(0, 13, 0), 1.3, Color("8a8098"))
	for i in 14:   # it runs away along the ground in every direction
		_crawl(p, i * TAU / 14 + G.to(.15))
	for i in 12:
		await G.wait(randf_range(.09, .22))
		var c = mag.nearest(p + _disc(30), 26)
		var q: Vector3 = c.global_position if c else ground(p + _disc(40))
		G.fx.bolt(q + Vector3(G.to(10), 50, G.to(10)), q, "storm", .6, .3, 5, .10)
		Sfx.at("storm", q, 4, .8)
		_flash(Color(.85, .88, 1), .18)
		mag.impact(q + Vector3(0, .5, 0), S("storm", 160), 1, 4.0)
		mat.set_shader_parameter("amt", clampf(1.0 - i / 10.0, 0, 1))
	k.queue_free()


func _crawl(p: Vector3, a: float) -> void:
	var q := p
	for i in 7:
		a += G.to(.35)
		var z := ground(q + Vector3(cos(a), 0, sin(a)) * 5.5) + Vector3(0, .4, 0)
		G.fx.bolt(q, z, "storm", .28 - i * .02, .3, 1, .16)
		ter.daub(z, 2.0, 0, 1.0)
		q = z
		await G.wait(.05)


# ------------------------------------------------------------ the shrine that eats
func _shrine(_f: Vector3, _a: Vector3) -> void:
	var f: Vector3 = own.facing()
	var c: Vector3 = ground(pp() + f * 17)
	_mood(Color(.36, .02, .06), .85, 8.5)
	_snd("void", 4, .45)
	_snd("legend", -5, .4)
	var h := MeshInstance3D.new()
	h.mesh = G.mesh("hungershrine")
	add_child(h)
	var at_ := ground(c + f * 12)
	h.rotation.y = atan2(-f.x, -f.z)
	h.scale = Vector3.ONE * 1.5
	h.global_position = at_ - Vector3(0, 13, 0)
	var red := [Color("ff7a6a"), Color("b80a2a"), Color("2a0410")]
	G.fx.decal(c, 48, 0, "blood", 8.2, 1.0, 1.6, red)
	G.fx.decal(c, 47, 1, "blood", 2.0, 1.0, 2.0, red)
	G.fx.dome(c, 48, Color("ff3a4a"), 1.1)
	var t := 0.0
	while t < 1.1:
		await frame()
		t += mine()
		h.global_position = at_ - Vector3(0, 13.0 * (1.0 - ease(clampf(t / 1.0, 0, 1), .25)), 0)
		_shake(.35, at_)
		if randf() < .4:
			G.fx.puffs(at_ + _disc(5), 1.6, "shadow", 4, .9, Color(.25, .06, .10))
	_snd("slash", 5, .5)
	var pr: Array = wor.near(c, 46).filter(func(e): return e.on and not e.has("solid"))
	pr.shuffle()
	var hs: Array = [] if ghost else wor.builds.filter(func(b): return b.alive > 0 and b.p.distance_to(c) < 44 + b.r)
	var n := 0
	t = 0.0
	var tk := 0.0
	while t < 6.4:   # everything inside is cut, and then what is left is cut
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		if tk > 0:
			continue
		tk = .055
		n += 1
		_shake(.22, c)
		if n % 3 == 0:
			Sfx.at("slash", c + _disc(22), 0, randf_range(.8, 1.5))
		var l := foes(c, 47)
		l.shuffle()
		for e in l.slice(0, 4):
			_cut(e.mid(), G.rv().normalized(), 5.0 + e.rad * 2, .20)
			mag.strike(e, S("metal", 105), 1, G.rv(3) + Vector3(0, 2, 0), true)
			if n % 4 == 0:
				G.fx.burst(e.mid(), "blood", 10, 7, .25, .5)
		for i in 3:
			var q := ground(c + _disc(46)) + Vector3(0, randf_range(.5, 7), 0)
			_cut(q, G.rv().normalized(), randf_range(9, 22), .16)
		for i in 3:
			if pr.is_empty():
				break
			var e: Dictionary = pr.pop_back()
			_cut(e.p + Vector3(0, 1.8 * e.s, 0), Vector3(G.to(1), G.to(.5), G.to(1)).normalized(), 9, .20)
			wor.hurt(e.p + Vector3(0, .5, 0), .8, 2500, "metal", G.rv(4))
		if hs.size() > 0 and n % 2 == 0:
			var b: Dictionary = hs.pick_random()
			var z: Vector3 = b.pc.pick_random().x.origin
			_cut(z, G.rv().normalized(), 12, .24)
			wor.hit_builds(z, 2.4, 200, G.rv(6))
		if n % 4 == 0:
			var a := randf() * TAU
			var m := ground(c + _disc(40))
			if m.distance_to(pp()) > 7 and m.distance_to(at_) > 9:
				var s := Vector3(cos(a), 0, sin(a)) * randf_range(4, 8)
				ter.carve([ground(m - s), m, ground(m + s)], .7, 1.5)
	_flash(Color(1, .5, .5), .35)
	_snd("slash", 7, .35)
	for i in 9:   # one last one, for the horizon
		_cut(c + Vector3(0, 3 + i * .5, 0) + f * 10, Vector3(cos(i * .7), G.to(.3), sin(i * .7)), 90, .5, .4)
	for e in foes(c, 47):
		mag.strike(e, S("metal", 500), 1, Vector3(0, 9, 0))
	t = 0.0
	while t < .9:
		await frame()
		t += mine()
		h.global_position = at_ - Vector3(0, 14.0 * t * t, 0)
	h.queue_free()


## a flick of two fingers. Nothing seems to happen; then it has
func _cutter(from: Vector3, aim: Vector3) -> void:
	var d := aim - from
	d.y *= .6
	d = d.normalized()
	_snd("slash", 4, .7)
	var hit := []
	for i in 13:
		var L := 3.0 + i * 4.6
		var q := from + d * L
		q.y = maxf(q.y, ground(q).y + 1.2)
		var side := d.cross(Vector3.UP).normalized()
		var w := 5.0 + i * .8
		for j in 2:
			var tilt := G.to(.9)
			_cut(q + G.rv(w * .22), side * cos(tilt) + Vector3.UP * sin(tilt), w * 2.2, .16 + i * .012, .24)
		for c in foes(q, w * .8):
			if not hit.has(c):
				hit.append(c)
				mag.strike(c, S("metal", 340), 1, d * 9 + Vector3(0, 7, 0))
				G.fx.burst(c.mid(), "blood", 18, 9, .28, .6)
		wor.hurt(q, w * .7, 420, "metal", d * 9)
		if i % 2 == 0:
			var g := ground(q)
			ter.carve([ground(g - side * w), g, ground(g + side * w)], .7, 2.0)
			Sfx.at("slash", q, 2, 1.0 + i * .05)
		if i % 3 == 2:
			await frame()
	_shake(.5)


# ------------------------------------------------------------ hold it. hold it. now.
const SYL := ["Ka...", "me...", "ha...", "me..."]


func _kame(_from: Vector3, _aim: Vector3) -> void:
	if not _keep_hold("kame"):
		return
	var n := Node3D.new()
	add_child(n)
	n.global_position = _cup()
	var c: Array = [Color(2.4, 2.5, 2.6), Color("8ae4ff"), Color("2a7aff")]
	_ball(G.fx.orb_mat(c, 0.0, .08, 2.6), Vector3.ZERO, n)
	var m: MeshInstance3D = _ball(G.fx.swirl_mat(c, {"rep": Vector2(3, 2), "scroll": Vector2(1.2, .8), "twist": 2.0, "cut": .52, "fade_a": .02, "fade_b": .02, "power": 2.4}), Vector3.ZERO, n)
	m.scale = Vector3.ONE * 1.3
	n.scale = Vector3.ONE * .1
	hold["ball"] = n
	hold["say"] = 0
	hold["fx"] = 0.0
	_snd("water", 0, .6)


## between the palms, back at the hip
func _cup() -> Vector3:
	var f: Vector3 = own.facing()
	return own.mid() + (f * .30 + f.cross(Vector3.UP) * .48 - Vector3(0, .22, 0)) * own.size


func _process(dt: float) -> void:
	super(dt)
	if own == null or hold.get("id", "") != "kame" or not hold.has("ball"):
		return
	var b: Node3D = hold.ball
	var u := minf(1.0, hold.t / 2.4)
	b.global_position = _cup()
	b.scale = Vector3.ONE * (.10 + u * .36) * (1.0 + .08 * sin(own.t * 30)) * own.size
	b.rotate_y(dt * 9)
	own.cast_k = "cup"
	own.cast_n = .56
	own.cast_t = .3
	if hold.say < 4 and hold.t > hold.say * .55:
		_say(SYL[hold.say], 1.0 + hold.say * .12)
		_snd("arcane", -6, .7 + hold.say * .12)
		hold.say += 1
	hold.fx -= dt
	if hold.fx <= 0:
		hold.fx = .12
		G.fx.light(b.global_position, Color("7ad0ff"), 8 + u * 16, 3 + u * 5, .2)
		_infall(b, 1.6 + u * 1.8, 3 + int(u * 5), "water", .4, .035 + u * .03)
		if u > .5:
			_shake(.12 * u)
			G.fx.ring(pp(), 2.0 + u * 3, "water", .5, .12)
			wor.scatter("p_stone0", ground(pp() + _disc(3)) + Vector3(0, .2, 0), 1, 1, Vector3(0, 6, 0), .3, Color("a8a090"))


func _say(s: String, k := 1.0) -> void:
	G.fx.text(own.mid() + Vector3(0, 1.5 * own.size, 0), s, Color("c8f0ff"), k * 1.3)


func _release() -> void:
	if hold.get("id", "") != "kame":
		super()
		return
	var H := hold
	hold = {}
	var z := clampf(H.t / 2.4, .15, 1.0)
	if H.has("ball") and is_instance_valid(H.ball):
		H.ball.queue_free()
	_haaa(z)


func _haaa(z: float) -> void:
	_say("HAAAA!" if z > .6 else "HA!", 1.2 + z)
	_snd("beam", 6, .5)
	_snd("whoosh_big", 4, .6)
	_flash(Color(.75, .93, 1), .35 + z * .3)
	_mood(Color(.14, .34, .75), .5, 2.5 + z)
	var R := .55 + z * 1.55
	var c: Array = [Color(2.3, 2.5, 2.6), Color("8ae4ff"), Color("2a7aff")]
	var f := func(u_): return .45 + .55 * smoothstep(0.0, .22, u_)
	var tube: Mesh = G.fx.lathe("kame", f, 1.0, 28, 30)
	var ls := []
	for i in 3:
		var m: MeshInstance3D = G.fx.mi(tube, _plain(Color(1.6, 1.95, 2.1)) if i == 0 else G.fx.swirl_mat(c, {"rep": Vector2(3, 9), "scroll": Vector2(.5 * (i * 2 - 3), -4.0 - i), "twist": 2.0 * (i * 2 - 3), "cut": .40 + i * .06, "fade_a": .0, "fade_b": .0, "power": 2.6}))
		m.extra_cull_margin = 200
		ls.append(m)
	var head: MeshInstance3D = _ball(G.fx.orb_mat(c, 0.0, .16, 2.6))
	var root: MeshInstance3D = _ball(G.fx.orb_mat(c, 0.0, .07, 2.6))
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var L := 0.0
	var t := 0.0
	var tk := 0.0
	var life := .9 + z * 2.1
	var e := Vector3.ZERO
	while t < life and not own.dead:
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		own.cast_k = "push"
		own.cast_n = .56
		own.cast_t = .42
		var o: Vector3 = own.mid() + own.facing() * .8 * own.size
		d = d.slerp((own.aim_pos() - o).normalized(), minf(1, dt * 5)).normalized()
		L = minf(L + dt * 190, 190)
		e = ter.ray(o, d, L, false)
		var at_end := e.distance_to(o) < L - .5
		if at_end:
			L = e.distance_to(o)
		var ln := maxf(.5, o.distance_to(e))
		var b := Basis(Quaternion(Vector3.UP, d))
		var w := R * minf(1.0, t * 9) * (1.0 if t < life - .25 else maxf(.02, (life - t) * 4)) * (1.0 + .07 * sin(t * 70))
		for i in 3:
			ls[i].global_position = o
			ls[i].global_basis = b * Basis.from_scale(Vector3(w * [.62, .86, 1.12][i], ln, w * [.62, .86, 1.12][i]))
		head.global_position = e
		head.scale = Vector3.ONE * w * 1.5
		root.global_position = o
		root.scale = Vector3.ONE * w * .62
		_shake(.25 + z * .3)
		if tk > 0:
			continue
		tk = .08
		if not ghost and not own.air:
			own.vel -= d * Vector3(1, 0, 1) * 1.2 * z
		G.fx.light(o + d * 3, Color("8ad8ff"), 26, 7, .15)
		G.fx.light(e, Color("8ad8ff"), 34, 8, .15)
		G.fx.streaks(o, "water", 8, 30, .8, .4, d)
		G.fx.burst(e, "water", 14, 18, .4, .5)
		for q in foes(o + d * ln * .5, ln * .5 + 4):
			if Geometry3D.get_closest_point_to_segment(q.mid(), o, e).distance_to(q.mid()) < R * 1.1 + q.rad:
				mag.strike(q, S("light", 70 + 70 * z, 1, [], "water"), 1, d * 11 + Vector3(0, 2, 0), true)
		var s := 4.0
		while s < ln:
			var q := o + d * s
			var gap = q.y - ter.h(q.x, q.z)
			if gap < R + 5:
				wor.hurt(q, R + .8, 200, "light", d * 10)
			if gap < R * 1.4:
				ter.crater(q, R * 1.15, .55, .04)
				ter.daub(q, R * 1.6, 0, 1.0)
			s += R * 1.7 + 1.0
		if at_end:
			ter.crater(e, 3.0 + z * 3.0, 1.0 + z, .15)
			ter.daub(e, 5 + z * 4, 0, 1.0)
			wor.hurt(e, 4 + z * 4, 260, "light", d * 12)
			G.fx.puffs(e, 2.4 + z * 2, "water", 4, .7, Color(.55, .7, .85))
			for q in foes(e, 5 + z * 4):
				mag.strike(q, S("light", 60), 1, d * 9 + Vector3(0, 6, 0), true)
			wor.scatter("p_stone0", e, 2, 14, Vector3(0, 9, 0), .8, Color("a8a090"))
	for q in ls + [head, root]:
		q.queue_free()
	var k := 6.0 + z * 13.0
	G.fx.boom(e, k, "light", "water")
	G.fx.ring(e, k * 2.4, "water", .9, .14)
	G.fx.dome(e, k * 1.8, Color("a8e8ff"), .6)
	Sfx.at("boom_l", e, 7, .8)
	ter.crater(e, k * .9, k * .4, .25)
	ter.daub(e, k * 1.4, 0, 1.0)
	wor.hurt(e, k * 1.2, 700, "light")
	for q in foes(e, k * 1.4):
		mag.strike(q, S("light", 300 + 700 * z), 1, (q.global_position - e).normalized() * 22 + Vector3(0, 13, 0))


# ------------------------------------------------------------ red, blue, and what they make together
func _hollow(_from: Vector3, aim: Vector3) -> void:
	_mood(Color(.22, .04, .34), .7, 5)
	_snd("void", 2, .8)
	var pr := []
	for i in 2:
		var n := Node3D.new()
		add_child(n)
		var c: Array = [[Color("ffe0d8"), Color("ff3a3a"), Color("a80a2a")], [Color("e0f4ff"), Color("3a8aff"), Color("1a2ad0")]][i]
		_ball(G.fx.orb_mat(c, 0.0, .12, 2.6), Vector3.ZERO, n)
		G.fx.trail(n, ["blood", "water"][i], .35, 26, .4, false, c)
		pr.append(n)
	var o := Vector3.ZERO
	var t := 0.0
	while t < 1.35:   # they do not want to touch
		await frame()
		var dt := mine()
		t += dt
		var u := clampf(t / 1.35, 0, 1)
		var f: Vector3 = own.facing()
		var side := f.cross(Vector3.UP)
		o = own.mid() + (f * (1.4 + u) + Vector3(0, .5, 0)) * own.size
		for i in 2:
			var a := u * u * 15.0 + i * PI
			pr[i].global_position = o + (side * cos(a) + Vector3.UP * sin(a)) * lerpf(2.2, .12, smoothstep(.35, 1.0, u))
			pr[i].scale = Vector3.ONE * lerpf(.15, .55, minf(1, u * 2))
		own.cast_k = "sign"
		own.cast_t = .4
		_shake(.1 + u * .2)
		if u > .7:
			G.fx.bolt(pr[0].global_position, pr[1].global_position, "arcane", .06, .08, 2, .3)
	for n in pr:
		n.queue_free()
	_flash(Color(.85, .6, 1), .5)
	_snd("void", 6, .6)
	_snd("boom_l", 2, .7)
	own.cast_k = "point"
	own.cast_t = .5
	var b := Node3D.new()
	add_child(b)
	b.global_position = o
	var vc: Array = [Color(2.2, 1.7, 2.5), Color("b04aff"), Color("4a0ab8")]
	_ball(G.shader_mat("hole", {"mode": 1.0, "col": Color("c88aff"), "strength": 1.6}), Vector3.ZERO, b).scale = Vector3.ONE * 1.7
	_ball(G.fx.orb_mat(vc, .25, .10, 2.8), Vector3.ZERO, b)
	var sw: MeshInstance3D = _ball(G.fx.swirl_mat(vc, {"rep": Vector2(4, 2), "scroll": Vector2(1.6, .9), "twist": 2.4, "cut": .5, "fade_a": .02, "fade_b": .02, "power": 2.6}), Vector3.ZERO, b)
	sw.scale = Vector3.ONE * 1.18
	G.fx.trail(b, "arcane", 2.4, 60, .8, true, vc)
	var d := (aim - o).normalized()
	var hit := []
	var gone := 0.0
	while gone < 170.0:   # not an explosion. A subtraction
		await frame()
		var dt := tick()
		var st := minf(3.0, 58.0 * dt)
		gone += st
		var R := minf(4.2, .8 + gone * .12)
		b.scale = Vector3.ONE * R
		b.global_position += d * st
		b.look_at(b.global_position + d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
		var q := b.global_position
		_shake(.3, q)
		for c in foes(q, R + .6):
			if not hit.has(c):
				hit.append(c)
				mag.strike(c, S("void", 2600), 1, d * 4)
				G.fx.dome(c.mid(), 3, Color("c88aff"), .4)
		if ghost:
			continue
		for e in wor.near(q, R + .5):
			if not e.has("solid") and q.y - R < e.p.y + 5.0 * e.s and q.y + R > e.p.y:
				wor.vanish(e)
				G.fx.burst(e.p + Vector3(0, 1.5, 0), "arcane", 14, 5, .25, .7)
		wor.hit_builds(q, R + .4, 999, d * 3)
		var g: float = ter.h(q.x, q.z)
		if q.y - R < g:
			ter.crater(q, R * 1.15, minf(g - (q.y - R), R * 1.6) * .55 + .1, 0.0)
	var e := b.global_position
	G.fx.boom(e, 9, "void", "arcane")
	G.fx.dome(e, 26, Color("c88aff"), .8)
	Sfx.at("boom_l", e, 6, .6)
	b.queue_free()


# ------------------------------------------------------------ a handful of lightning, and a run-up
func _sparrow(_from: Vector3, _aim: Vector3) -> void:
	_mood(Color(.10, .16, .34), .6, 1.6)
	var t := 0.0
	var tk := 0.0
	while t < .7:
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		own.cast_k = "low"
		own.cast_n = .56
		own.cast_t = .35
		if tk <= 0:
			tk = .045
			var h: Vector3 = own.hand() if ghost or not own.sk else own.mid() - own.facing() * .2 - own.facing().cross(Vector3.UP) * .55 - Vector3(0, .45, 0)
			G.fx.bolt(h, h + G.rv().normalized() * randf_range(.8, 2.4), "storm", .05, .09, 2, .3)
			G.fx.bolt(h, ground(h + G.disc(2.4)), "storm", .05, .10, 1, .3)
			G.fx.light(h, Color("a8c8ff"), 12, 6, .1)
			Sfx.at("chirp", h, 2, randf_range(1.6, 2.3))
			_shake(.08)
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var from: Vector3 = own.mid()
	_snd("storm", 4, 1.4)
	_flash(Color(.8, .9, 1), .25)
	own.cast_k = "point"
	own.cast_t = .5
	own.dash(d, S("storm", 420, .8, ["chain", "pierce"]), 1.0)
	var last := from
	for i in 10:
		await G.wait(.034)
		var q: Vector3 = own.mid()
		G.fx.bolt(last, q, "storm", .22, .35, 3, .2)
		G.fx.bolt(q, ground(q + G.disc(4)), "storm", .10, .2, 2, .2)
		ter.daub(q, 1.6, 0, 1.0)
		ter.crater(ground(q), 1.4, .35)
		last = q
	var e := last + d * 1.5
	G.fx.boom(e, 6, "storm", "light")
	G.fx.ring(e, 15, "storm", .6, .2)
	_shake(.7)
	for i in 6:
		_crawl(ground(e), i * TAU / 6)
	wor.hurt(e, 6, 300, "storm", d * 12)


# ------------------------------------------------------------ one punch, seriously
func _punch(_from: Vector3, _aim: Vector3) -> void:
	_mood(Color(.62, .60, .64), .7, 2.0)
	_slowmo(.45)
	_snd("time", -4, .5)
	var t := 0.0
	var tip_ := Node3D.new()
	add_child(tip_)
	tip_.global_position = own.mid()
	_infall(tip_, 3.6, 22, "wind", .6, .04)
	while t < .75:
		await frame()
		t += get_process_delta_time()
		tip_.global_position = own.mid() - own.facing() * .4
		own.cast_k = "wind"
		own.cast_n = .56
		own.cast_t = .35
	tip_.queue_free()
	_slowmo(1.0)
	var d: Vector3 = own.facing()
	d.y = 0
	d = d.normalized()
	var p := pp()
	own.cast_k = "throw"
	own.cast_n = .7
	own.cast_t = .48
	_snd("nuke", 4, .9)
	_snd("boom_l", 6, .5)
	_flash(Color(1, 1, 1), .8)
	G.fx.ripple = .01
	_shake(1.0)
	G.main.sky.part(16.0)
	var fist: MeshInstance3D = G.fx.mi(G.mesh("fist"), G.shader_mat("spirit", {"col": Color("dfe8ff"), "hot": Color(1.6, 1.6, 1.6), "foot": -20.0}), own.mid() + d * 2)
	fist.rotation.y = atan2(d.x, d.z)
	var rs := []
	for i in 5:
		var m: MeshInstance3D = G.fx.mi(G.fx.lathe("cone_ring", func(u_): return .55 + u_ * .45, .5, 48, 6), G.fx.swirl_mat([Color(2, 2, 2), Color("e8f4ff"), Color("9ab8d8")], {"rep": Vector2(7, 1), "scroll": Vector2(.6, -1.0), "twist": .5, "cut": .42, "fade_a": .3, "fade_b": .1, "power": 2.0}))
		m.extra_cull_margin = 300
		rs.append(m)
	var face_ := Basis(Quaternion(Vector3.UP, d))
	var R := 2.0
	var hit := []
	var n := 0
	var hs: Array = [] if ghost else wor.builds.filter(func(b): return b.alive > 0 and (b.p - p).slide(Vector3.UP).normalized().dot(d) > .84 and b.p.distance_to(p) < 260)
	while R < 250:
		await frame()
		var dt := minf(.05, tick())
		var r0 := R
		R += dt * 230
		n += 1
		fist.global_position = ground(p + d * R) + Vector3(0, 3 + R * .05, 0)
		fist.scale = Vector3.ONE * (1.5 + R * .06)
		fist.material_override.set_shader_parameter("amt", clampf(1.4 - R / 110.0, 0, 1))
		for i in 5:
			var q := maxf(1.0, R - i * 13)
			rs[i].global_position = p + d * q + Vector3(0, 1.5 + q * .05, 0)
			rs[i].global_basis = face_ * Basis.from_scale(Vector3(q * .46, 8 + q * .1, q * .46))
			rs[i].material_override.set_shader_parameter("prog", clampf(R / 250.0, 0, 1))
		if not ghost:
			wor.wipe(p, r0, R, d, .86)
			for b in hs:
				if b.alive > 0 and b.p.distance_to(p) < R:
					wor.hit_builds(b.p, b.r + 2, 400, d * 34 + Vector3(0, 12, 0))
			hs = hs.filter(func(b): return b.p.distance_to(p) >= R)
		var g := ground(p + d * R)
		ter.crater(g, 3.5 + R * .10, 1.6, .15)
		for i in 3:
			var a := G.to(.5)
			var q := ground(p + d.rotated(Vector3.UP, a) * R)
			ter.daub(q, 3 + R * .08, 2, .9)
			if _show_up(q, 200):
				G.fx.puffs(q + Vector3(0, 2, 0), 2 + R * .03, "wind", 4, 1.3, Color(.82, .78, .72), 1.0, .0)
		for c in foes(p + d * R * .5, R * .6 + 4):
			var v: Vector3 = c.global_position - p
			v.y = 0
			if not hit.has(c) and v.normalized().dot(d) > .84:
				hit.append(c)
				mag.strike(c, S("earth", 9999), 1, d * 75 + Vector3(0, 28, 0))
		_shake(.6, G.player.global_position)
	fist.queue_free()
	for m in rs:
		m.queue_free()
	_toast("That was a normal punch", Color("fff0d8"))


# ------------------------------------------------------------ and again, and again, and again
func _flurry(_from: Vector3, _aim: Vector3) -> void:
	_mood(Color(.34, .10, .44), .5, 3.4)
	var t := 0.0
	var tk := 0.0
	var hk := 0.0
	var n := 0
	var mats := [G.shader_mat("spirit", {"col": Color("b87aff"), "hot": Color(1.7, 1.5, 1.9), "foot": -20.0}), G.shader_mat("spirit", {"col": Color("ffb84a"), "hot": Color(1.9, 1.7, 1.2), "foot": -20.0})]
	var o := Vector3.ZERO
	var d := Vector3.FORWARD
	while t < 3.0 and not own.dead:
		await frame()
		var dt := mine()
		t += dt; tk -= dt; hk -= dt
		o = own.mid() + Vector3(0, .3, 0)
		d = (own.aim_pos() - o).normalized()
		own.cast_k = "push"
		own.cast_n = .56
		own.cast_t = .40
		var side := d.cross(Vector3.UP).normalized()
		var up := side.cross(d)
		while tk <= 0:
			tk += .022
			n += 1
			var off = (side * G.to(2.6) + up * G.to(1.6)) * own.size
			var m: MeshInstance3D = G.fx.mi(G.mesh("fist"), mats[n % 2], o + off * .4 + d * 1.2)
			m.global_basis = Basis.looking_at(-d) * Basis.from_scale(Vector3.ONE * randf_range(.55, 1.0) * own.size)
			var e = o + off + d * randf_range(5.5, 9.5) * own.size
			var tw := m.create_tween()
			tw.tween_property(m, "global_position", e, .09)
			tw.tween_callback(m.queue_free)
			if n % 4 == 0:
				G.fx.burst(e, "arcane" if n % 8 == 0 else "light", 5, 9, .2, .25)
			if n % 9 == 0:
				_say(["ORA!", "ORA!", "DA!", "ORA ORA!"].pick_random(), randf_range(.7, 1.1))
		if hk <= 0:
			hk = .09
			Sfx.at("hit", o + d * 6, 0, randf_range(.8, 1.3))
			_shake(.25, o)
			var q := o + d * 6
			for c in foes(q, 5.0 * own.size):
				mag.strike(c, S("metal", 48), 1, d * 2.0 + Vector3(0, 1.5, 0), true)
			wor.hurt(q, 3.4, 70, "metal", d * 9)
	if own.dead:
		return
	_say("ORAAA!", 2.0)
	await G.wait(.18)
	var m: MeshInstance3D = G.fx.mi(G.mesh("fist"), mats[1], o)
	m.global_basis = Basis.looking_at(-d) * Basis.from_scale(Vector3.ONE * 3.4 * own.size)
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", o + d * 11, .12)
	tw.tween_interval(.12)
	tw.tween_callback(m.queue_free)
	await G.wait(.10)
	var e := o + d * 9
	_flash(Color(1, .92, .75), .4)
	G.fx.boom(e, 8, "light", "arcane")
	G.fx.ring(e, 18, "light", .6, .2)
	Sfx.at("boom_l", e, 5, .9)
	_shake(.9)
	ter.crater(ground(e), 6, 3)
	wor.hurt(e, 8, 500, "metal", d * 20)
	for c in foes(e, 9):
		mag.strike(c, S("metal", 620), 1, d * 48 + Vector3(0, 18, 0))


# ------------------------------------------------------------ open the furnace
func _furnace(_from: Vector3, _aim: Vector3) -> void:
	_mood(Color(.75, .16, .02), .75, 4)
	_snd("fire", 4, .5)
	var n := Node3D.new()
	add_child(n)
	var c: Array = [Color(2.4, 2.1, 1.3), Color("ff9a2a"), Color("e02a12")]
	var bow: MeshInstance3D = G.fx.mi(G.fx.crescent(), G.fx.swirl_mat(c, {"rep": Vector2(.8, 1.8), "scroll": Vector2(0, 1.8), "cut": .2, "fade_a": .08, "fade_b": .08, "power": 2.6}), Vector3(0, 0, -.6), n)
	bow.scale = Vector3.ONE * 1.6
	bow.rotation.z = PI / 2
	var arrow: MeshInstance3D = _ball(G.fx.orb_mat(c, 2.0, .35, 2.6), Vector3.ZERO, n)
	arrow.scale = Vector3(.12, .12, .5)
	_infall(n, 2.6, 22, "fire", .8, .05)
	var t := 0.0
	while t < .95:
		await frame()
		t += mine()
		var o: Vector3 = own.mid() + Vector3(0, .35, 0)
		var d: Vector3 = (own.aim_pos() - o).normalized()
		n.global_position = o + d * .9
		n.look_at(n.global_position + d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
		arrow.position.z = lerpf(-.4, .9, smoothstep(0, .9, t))
		arrow.scale = Vector3(.16, .16, .9) * (1 + t * .5)
		own.cast_k = "push"
		own.cast_t = .35
		if randf() < .35:
			G.fx.light(n.global_position, Color(1, .6, .2), 12, 5, .2)
	var o: Vector3 = n.global_position
	var d: Vector3 = (own.aim_pos() - o).normalized()
	n.queue_free()
	_snd("whoosh_big", 5, 1.2)
	G.fx.boom(o, 2.6, "fire")
	var q: Node3D = mag.shoot(o, d * 115, S("fire", 500, 1.6), 1, 5, .8)
	q.life = 3
	G.fx.trail(q, "fire", 1.6, 46, .5, true)
	q.on_end = func(hp: Vector3, _c): _pyre(hp)


func _pyre(at_: Vector3) -> void:
	var p := ground(at_)
	_flash(Color(1, .82, .5), .7)
	_snd("nuke", -2, 1.2)
	G.fx.ripple = .01
	_shake(1.0, p)
	G.fx.boom(p + Vector3(0, 2, 0), 15, "fire")
	G.fx.ring(p, 42, "fire", 1.1, .16)
	ter.crater(p, 13, 5.5, .25)
	ter.daub(p, 26, 0, 1.0)
	wor.hurt(p, 21, 700, "fire")
	for c in foes(p, 23):
		mag.strike(c, S("fire", 1100), 1, (c.global_position - p).normalized() * 18 + Vector3(0, 20, 0))
	var ms := []
	for i in 3:   # a pillar you could see from the next kingdom
		var f := func(u_): return 1.0 - u_ * .35 + .5 * pow(1.0 - u_, 8.0)
		var m: MeshInstance3D = G.fx.mi(G.fx.lathe("pyre", f, 1.0, 36, 24), G.fx.swirl_mat(G.fx.pal("fire"), {"rep": Vector2(3, 3), "scroll": Vector2(.7, -2.4 - i), "twist": 1.6 - i, "cut": .28 + i * .12, "fade_a": .0, "fade_b": .4, "power": 2.6}), p - Vector3(0, 6, 0))
		m.extra_cull_margin = 200
		m.scale = Vector3(1, 4, 1)
		ms.append(m)
	var t := 0.0
	var tk := 0.0
	while t < 2.6:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var w := 11.0 * minf(1, t * 5) * (1.0 if t < 2.0 else maxf(.02, (2.6 - t) / .6))
		for i in 3:
			ms[i].scale = Vector3(w * (.6 + i * .22), 95 * minf(1, t * 3.5), w * (.6 + i * .22))
			ms[i].rotate_y(dt * (2 - i))
		_shake(.35, p)
		if tk <= 0:
			tk = .16
			G.fx.light(p + Vector3(0, 8, 0), Color(1, .55, .2), 80, 10, .3)
			G.fx.puffs(p + _disc(12), 2.6, "fire", 4, 1.0)
			for c in foes(p + Vector3(0, 4, 0), 12):
				mag.strike(c, S("fire", 60), 1, Vector3(0, 5, 0), true)
	for m in ms:
		m.queue_free()
	for i in 5:
		G.fx.decal(p + _disc(9), 8, 5, "fire", 7)


# ------------------------------------------------------------ it is hungry, and it grows
const FOOD := {"rock_0": 1.2, "rock_1": 1.4, "rock_2": 1.6, "crate": .4, "barrel": .4, "fence": .3, "reeds": .1, "bush": .3, "lantern": .3}


func _blackhole(_f: Vector3, aim: Vector3) -> void:
	var g0 := ground(aim)
	var p := g0 + Vector3(0, 6, 0)
	_mood(Color(.06, .02, .16), .9, 9)
	var core: MeshInstance3D = _ball(G.shader_mat("hole", {"mode": 0.0, "col": Color("ffb06a"), "strength": 1.0}), p)
	core.scale = Vector3.ONE * .1
	core.extra_cull_margin = 60
	var disks := []
	for i in 4:
		var f := func(u_): return .62 + u_ * 1.5
		var m: MeshInstance3D = G.fx.mi(G.fx.lathe("acc", f, .06, 56, 8), G.fx.swirl_mat([Color(2.2, 2.0, 1.8), [Color("ffb45a"), Color("ff7a4a"), Color("a86aff"), Color("5a8aff")][i], [Color("d8401a"), Color("8a1a5a"), Color("3a0a7a"), Color("1a0a5e")][i]], {"rep": Vector2(2, 1.4), "scroll": Vector2(1.7 + i * .4, .6), "twist": 2.6, "fade_a": .06, "fade_b": .5, "cut": .34 + i * .04, "power": 2.8}), p)
		m.rotation = Vector3(.30 - i * .06, 0, .16 - i * .05)
		m.scale = Vector3.ONE * .1
		m.extra_cull_margin = 100
		disks.append(m)
	var fl: Dictionary = mag.field(p, 24, 90, 0, 8, 99.0)
	_snd("void", 4, .5)
	var mass := 4.0
	var R := .3
	var t := 0.0
	var tk := 0.0
	var ek := 0.0
	var sk_ := 0.0
	var fly := []
	var ate := {}
	var end := 6.5
	while t < end:
		await frame()
		var dt := minf(.05, tick())
		t += dt; tk -= dt; ek -= dt; sk_ -= dt
		end = minf(19.0, 6.5 + mass * .035)
		R = lerpf(R, minf(26.0, 1.0 + 1.05 * sqrt(mass)), minf(1, dt * 1.7))
		var reach := 13.0 + R * 3.1
		p = p.lerp(ground(g0) + Vector3(0, maxf(5.0, R * 1.15), 0), minf(1, dt * 1.2))
		fl.p = p
		fl.r = reach * 1.15
		fl.pull = 85.0 + R * 6
		core.global_position = p
		core.scale = Vector3.ONE * R * 1.45 * (1.0 + .015 * sin(t * 40))
		for i in 4:
			disks[i].global_position = p
			disks[i].scale = Vector3.ONE * R * (1.35 + i * .22)
			disks[i].rotate_y(dt * (3.2 - i * .4))
		_shake(minf(.5, .14 + R * .02), p)
		if sk_ <= 0:
			sk_ = 1.4
			Sfx.at("void", p, 6, maxf(.28, .62 - R * .015))
			_mood(Color(.06, .02, .16), minf(.97, .8 + R * .02), 3)
		for q in wor.debris:   # rubble, roof tiles, whole walls
			if q.p.distance_to(p) < R + 1.0 and q.t > 0:
				q.t = 0
				mass += .10
		if ek <= 0:   # trees and rocks come out by the roots
			ek = .10
			var l: Array = wor.near(p, reach)
			var n := 0
			for e in l:
				if e.has("solid") or ate.has(e.id):
					continue
				if n > 2 + R * .5:
					break
				var far: float = Vector2(e.p.x - p.x, e.p.z - p.z).length()
				if randf() > 1.2 - far / reach:
					continue
				n += 1
				ate[e.id] = true
				var m := MeshInstance3D.new()
				if fly.size() < 44:
					m.mesh = G.mesh(e.k)
					add_child(m)
					m.global_position = e.p
					m.rotation.y = e.ry
					m.scale = Vector3.ONE * e.s
					fly.append({"n": m, "o": e.p - p, "t": 0.0, "s": e.s, "w": G.rv(4), "m": FOOD.get(e.k, 2.2) * e.s, "z": randf_range(1.0, 1.7)})
				else:
					m.free()
					mass += FOOD.get(e.k, 2.2) * e.s
				wor.vanish(e)
				if n < 3:
					G.fx.dust(e.p, 1.6)
		for q in fly:
			q.t += dt / q.z
			var u: float = q.t
			q.n.global_position = p + (q.o as Vector3).rotated(Vector3.UP, u * u * 4.5) * (1.0 - u * u) + Vector3(0, sin(u * PI) * 3.0, 0)
			q.n.rotation += (q.w as Vector3) * dt
			q.n.scale = Vector3.ONE * q.s * maxf(.05, 1.0 - u * u * .9)
			if u >= 1.0 or q.n.global_position.distance_to(p) < R * .7:
				mass += q.m
				q.n.queue_free()
				q["gone"] = true
				if randf() < .3:
					G.fx.light(p, Color("ffb06a"), R * 5, 4, .15)
		fly = fly.filter(func(q): return not q.has("gone"))
		if tk <= 0:
			tk = .22
			ter.crater(ground(p), 5 + R * 1.5, .55, .02)
			mass += .5 + R * .06
			wor.hit_builds(ground(p) + Vector3(0, 2, 0), reach * .62, 120, Vector3(0, 7, 0))
			wor.scatter("p_stone0", ground(p + _disc(reach * .6)) + Vector3(0, .5, 0), 3, 4, Vector3(0, 9, 0), .7 + R * .03, Color("a08a78"))
			for i in 2:
				_mote(core, G.rv().normalized() * R * 3.4, ["fire", "void", "arcane"].pick_random(), .7, .3 + R * .04)
			for c in foes(p, R + 1.5):
				var hp0: float = c.maxhp
				mag.strike(c, S("void", 260), 1, Vector3.ZERO, true)
				if c.dead:
					mass += 2.0 + minf(30.0, hp0 * .03)
	fl.until = 0
	for q in fly:
		q.n.queue_free()
	for m in disks:
		m.queue_free()
	_snd("void", 6, .35)
	var tw := create_tween()
	tw.tween_property(core, "scale", Vector3.ONE * .05, .35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	await tw.finished
	core.queue_free()
	var k := minf(46.0, 10.0 + R * 1.7)   # everything it ate, back at once
	_flash(Color(.85, .75, 1), .5 + minf(.5, R * .03))
	G.fx.ripple = .01
	_shake(1.0, p)
	_snd("nuke", -6 + R * .4, 1.1)
	G.fx.boom(p, minf(26, k * .7), "void", "arcane")
	G.fx.dome(p, k * 1.8, Color("d8b8ff"), .8)
	G.fx.ring(p, k * 1.6, "void", 1.0, .16)
	wor.scatter("p_stone0", p, int(k * 1.6), k * .8, Vector3(0, 8, 0), 1.2, Color("7a6a88"))
	for c in foes(p, k):
		mag.strike(c, S("void", 320 + R * 60), 1, (c.global_position - p).normalized() * 30 + Vector3(0, 12, 0))


# ------------------------------------------------------------ the world, held
func _timestop(_f: Vector3, _a: Vector3) -> void:
	var held: bool = ghost and G.rules.ff
	_snd("time", 6, .5)
	_snd("void", 2, .7)
	_snd("boom_l", -2, .45)
	G.fx.text(own.mid() + Vector3(0, 1.7 * own.size, 0), "TIME! HOLD STILL!", Color("fff0a0"), 1.7)
	_shake(.5)
	G.fx.dome(own.mid(), 120, Color("fff0a0"), 1.0)
	G.fx.wave_go()
	await G.wait(.45)
	G.fx.grey = 1.0
	G.fx.grey_goal = 1.0
	G.fx.ripple = .01
	G.main.stop_time(9.0, held)
	if held:
		G.ui.toast("%s has stopped time. You can only watch" % G.net.pal_name, Color("fff0a0"))
	else:
		_toast("Nine seconds. What you throw will hang there until time returns", Color("a8fff0"))
