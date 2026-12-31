extends "res://scripts/drums.gd"
## Taught by somebody who told him never to use it. Both hands make a window; whatever is in it gets pushed, very hard,
## and the ground behind it keeps the shape of the window.
const CRANE := [Color(2.0, 1.9, 1.5), Color("ffe070"), Color("ffb020")]
const TOLL := .16        # of your own health, for every one there is no mana for
const AGAIN := 15.0      # and the mana for every one after the first


func _tri_mesh() -> Mesh:
	if G.fx.meshes.has("tribeam"):
		return G.fx.meshes["tribeam"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 4:
		var a := Vector3(1, 0, 1).rotated(Vector3.UP, s * PI / 2)
		var b := Vector3(1, 0, 1).rotated(Vector3.UP, (s + 1) * PI / 2)
		for r in 12:
			var y0 := pow(r / 12.0, 1.6)
			var y1 := pow((r + 1) / 12.0, 1.6)
			var q := [[a, 0.0, y0], [b, 1.0, y0], [a, 0.0, y1], [b, 1.0, y0], [b, 1.0, y1], [a, 0.0, y1]]
			for v in q:
				st.set_uv(Vector2(v[1], v[2]))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0] + Vector3(0, v[2], 0))
	G.fx.meshes["tribeam"] = st.commit()
	return G.fx.meshes["tribeam"]


## the middle of the window
func _window() -> Vector3:
	return (_hand_of("R") + _hand_of("L")) * .5 + own.facing() * .10 * own.size


func _tribeam(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("tribeam"):
		return
	var H := hold
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(CRANE[0]), Vector3.ZERO, b).scale = Vector3.ONE * .5
	_glow(CRANE[1], 1.6, 1.9, b).scale = Vector3.ONE * 2.2
	var t := 0.0
	var gk := 0.0
	while not own.dead and (t < .8 and (_held(H) or t < .4)):      # the first one takes a breath
		await frame()
		var dt := mine()
		t += dt; gk -= dt
		var u := minf(1.0, t / .8)
		own.cast_k = "window"
		own.cast_n = .56
		own.cast_t = .4
		_hum("charge", "charge", lerpf(-9.0, 1.0, u), lerpf(.7, 1.6, u * u))
		b.global_position = _window()
		b.scale = Vector3.ONE * (.03 + .07 * u) * own.size * (1.0 + .08 * sin(t * 40))
		_mood(Color(.45, .36, .10), .45 * u, .4)
		if gk <= 0:
			gk = .06
			_glints(b, 1.6, 3, Color(2.0, 1.8, 1.0), .22, .014)
			_shake(.06 * u)
	var z := clampf(t / .8, .5, 1.0)
	var n := 0
	while not own.dead and n < 40:
		var owe := 0.0
		if n > 0 and own == G.player and not ghost and actor == null:
			own.pay_t = own.t + .7      # (nothing comes back while it goes on)
			var fee: float = 0.0 if G.rules.mana else AGAIN * (.5 if own.has_buff("arcane") else 1.0) * (.9 if own.race == 0 else 1.0)
			if own.mana >= fee:
				own.mana -= fee
			elif G.rules.hurt:      # no mana left: then it is you, to the end
				owe = G.max_hp() * TOLL
			else:
				Sfx.ui("deny", -8)
				G.ui.shake_mana()
				break
		_shot(z if n == 0 else .9, n)
		n += 1
		if owe > 0:
			own.give_life(owe)
		var w := 0.0
		var gap := maxf(.34, .62 - n * .04)      # and he gets faster, the angrier it makes him
		while w < gap and not own.dead:
			await frame()
			w += mine()
			own.cast_k = "windowback" if w < .13 else "window"
			own.cast_n = .56
			own.cast_t = .4
			b.global_position = _window()
			b.scale = Vector3.ONE * own.size * (.03 + .07 * smoothstep(.2, 1.0, w / gap))
		if not _held(H):
			break
	if _held(H):
		hold = {}
	b.queue_free()


func _shot(z: float, n: int) -> void:
	var o := _window()
	var d: Vector3 = (own.aim_pos() - o).normalized()
	var e: Vector3 = ter.ray(o, d, 130.0, false)
	var there: bool = e.distance_to(o) < 128.0
	for c in foes(o + d * 65.0, 70.0):      # or somebody is in the way, up in the air
		var l: float = (c.mid() - o).dot(d)
		if l > 1.0 and l < e.distance_to(o) and (o + d * l).distance_to(c.mid()) < 1.4 + c.rad and aloft(c.mid(), 7.0):
			e = o + d * l
			there = false
	var L := maxf(2.0, o.distance_to(e))
	var R = (4.5 + 3.0 * z) * own.kin.girth()
	var side := own.facing() as Vector3
	var yaw := atan2(side.x, side.z)
	_snd("ray", 5, 1.25)
	_snd("boom_l", 3, 1.05 + .05 * (n % 3))
	_flash(Color(1, .96, .72), .30 if n == 0 else .14)
	_mood(Color(.55, .45, .12), .5, .5)
	_back_off(1.6 * z, .25, 1.0, .35)
	if n == 0:
		_ink(own.mid() + own.facing() * 2, [[1, Color(1, .98, .82), Color(.20, .12, .0), .06]])
	# ---- the light, with corners
	var up := Vector3.UP if absf(d.y) < .97 else side
	var x := d.cross(up).normalized()
	var B := Basis(x, d, x.cross(d))
	var ls := []
	for i in 2:
		var w = R * (1.0 if i == 0 else 1.35)
		var m: MeshInstance3D = G.fx.mi(_tri_mesh(), G.shader_mat("tribeam", {"hot": CRANE[0], "mid": CRANE[1 + i], "len": L, "small": .10 * own.size / w, "veil": float(i)}))
		m.extra_cull_margin = 60
		m.global_transform = Transform3D(B * Basis.from_scale(Vector3(w, L, w)), o)
		ls.append(m)
	for m in ls:
		G.fx.tween_mat(m.material_override, "u", .04, 1.0, .46, .0)
		G.fx.free_later(m, .5)
	for i in 3:
		_hoop(o + d * L * (.12 + .22 * i), d, .3 + i * .5, 1.8 + i * 1.6, .28 + i * .05, CRANE[1], 10.0, .10)
	G.fx.light(o, CRANE[1], 60, 12, .3)
	for c in foes(o + d * L * .5, L * .5 + R):      # everybody inside it, all the way down
		var l: float = clampf((c.mid() - o).dot(d), 0.0, L)
		var wide: float = R * lerpf(.12, 1.0, pow(l / L, .85)) + c.rad
		if l > .5 and (o + d * l).distance_to(c.mid()) < wide * 1.2:
			mag.strike(c, S("light", 250.0 * z), 1, d * 30.0)
			if not ghost and c.kind != "player":
				c.put("stag", .4)
	if not there:
		G.fx.boom(e, 5, "light")
		_shake(.4, e)
		return
	# ---- and what it does to the ground
	_shake(.75, e)
	if R > 5.5:
		G.fx.ripple = maxf(G.fx.ripple, .01)
	Sfx.at("boom_l", e, 6, .62)
	Sfx.at("earth", e, 5, .7)
	G.fx.light(e + Vector3(0, 2, 0), CRANE[1], 110, R * 3.5, .35)
	wor.hurt(e, R * 1.25, 460, "light", d * 24)
	ter.stamp(e, R, yaw, 5.0 * z)
	var q := Basis(Vector3.UP, yaw)
	for i in 28:      # dust comes up along the four edges, not in a ring
		var s := i % 4
		var v := q * Vector3(R, 0, randf_range(-R, R)).rotated(Vector3.UP, s * PI / 2)
		var p := ground(e + v * 1.04)
		if i % 2:
			G.fx.dust(p, R * .30)
		wor.scatter("p_stone0", p + Vector3(0, .3, 0), 1, 1, v.normalized() * 3 + Vector3(0, randf_range(7, 15), 0), randf_range(.4, 1.0), Color("a8a090"))
		if i % 3 == 0:
			_beamlet(p, p + Vector3(0, randf_range(4, 11), 0) + v * .1, .07, [CRANE[0], CRANE[1]], .32)
	for c in foes(e, R * 1.9):      # the ones next to it only get shaken off their feet
		if c.mid().distance_to(e) > R * 1.2:
			mag.strike(c, S("earth", 70.0 * z), 1, (c.mid() - e).normalized() * 8 + Vector3(0, 8, 0))
