extends "res://scripts/tomes.gd"
## Hand signs, and curses: what the ninjas do, and what the sorcerers do about it.
const WIND := [Color(1.7, 1.85, 1.95), Color("a8e4ff"), Color("4a9aff")]
const DARK := [Color(.50, .10, .62), Color(.10, .01, .16), Color(.015, .0, .03)]
const CURSE := [Color(1.6, .5, .5), Color("ff2a3a"), Color("7a0418")]


## the ball of wind you hold in one hand
func _spiral_n(c := WIND) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	_ball(_plain(c[0]), Vector3.ZERO, n).scale = Vector3.ONE * .50
	for i in 3:
		var s := _shell(c, .50 + i * .06, Vector2(4 + i, 2), Vector2(2.2 - i * 1.7, .5 * i))
		s.reparent(n)
		s.position = Vector3.ZERO
		s.rotation = Vector3(i * 1.1, 0, i * .8)
		s.scale = Vector3.ONE * (.80 + i * .10)
	_glow(c[2], 1.3, 1.8, n).scale = Vector3.ONE * 1.9
	return n


func _palm() -> Vector3:
	return own.mid() + (own.facing() * .75 + _right(own.facing()) * .42 + Vector3(0, .02, 0)) * own.size


func _spiral(_f: Vector3, _a: Vector3) -> void:
	var n := _spiral_n()
	_snd("wind", 0, 1.5)
	var t := 0.0
	while t < .55 and not own.dead:
		await frame()
		_hum("swirl", "swirl", 1, .8 + t * .9)
		var dt := mine()
		t += dt
		own.cast_k = "swirl"
		own.cast_n = .56
		own.cast_t = .35
		n.global_position = (_hand_of("R") + _hand_of("L")) * .5 + own.facing() * .12
		n.rotation.y += dt * 24
		n.scale = Vector3.ONE * (.05 + t * .62)
		if randf() < .5:
			_glints(n, 1.7, 2, Color(1.0, 1.5, 1.8), .2, .010)
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	own.vel = d * 40 + Vector3(0, 2, 0)
	own.air = true
	own.push_t = own.t + .42
	own.ghost_t = maxf(own.ghost_t, .35)
	_snd("whoosh_big", 3, 1.4)
	var got = null
	t = 0.0
	while t < .55 and got == null and not own.dead:   # run it into somebody
		await frame()
		_hum("swirl", "swirl", 3, 1.4)
		t += mine()
		own.cast_k = "thrust"
		own.cast_t = .4
		n.global_position = own.mid() + d * 1.15 * own.size
		n.rotation.y += mine() * 30
		n.scale = Vector3.ONE * .42 * own.size
		for c in foes(n.global_position, 1.9):
			got = c
			break
		if t > .12 and n.global_position.distance_to(ter.surf(n.global_position)) < .5 or wor.push_out(n.global_position, .3).distance_to(n.global_position) > .4:
			break
	own.vel *= .12
	var p := n.global_position
	for i in 7:   # it grinds before it lets go
		n.global_position = p + G.rv(.05)
		n.scale = Vector3.ONE * (.5 + i * .13)
		n.rotation.y += 1.1
		G.fx.streaks(p, "wind", 8, 15, .4, .25)
		_shake(.15 + i * .04, p)
		_hum("swirl", "swirl", 4, 1.5 + i * .1)
		for c in foes(p, 2.4):
			mag.strike(c, S("wind", 30), 1, Vector3.ZERO, true)
			if not ghost:
				c.put("stag", .3)
		await G.wait(.05)
	n.queue_free()
	_hoop(p, d, .6, 8.0, .5, Color("a8e4ff"), 14.0, .16)
	_hoop(p, d, .4, 5.0, .4, Color.WHITE, 22.0, .12)
	G.fx.boom(p, 4.5, "wind", "water")
	Sfx.at("boom_m", p, 6, 1.1)
	_shake(.6, p)
	ter.crater(p + d * 1.2, 4.0, 1.6)
	wor.hurt(p + d * 2, 4.5, 420, "wind", d * 24)
	for c in foes(p, 4.2):
		mag.strike(c, S("wind", 290), 1, d * 44 + Vector3(0, 10, 0))
		_twirl(c, d)


func _twirl(c, d: Vector3) -> void:
	for i in 8:
		if not is_instance_valid(c):
			return
		_hoop(c.mid(), d, .3, 1.8, .25, Color("a8e4ff"), 0.0, .2)
		await G.wait(.05)


## the same, with blades on. This one you had better throw
func _windstar(_f: Vector3, _a: Vector3) -> void:
	var n := _spiral_n()
	var bl := []
	for i in 4:
		var m: MeshInstance3D = G.fx.mi(G.fx.crescent(), _plain(Color(1.6, 1.8, 1.9)), Vector3.ZERO, n)
		var a := i * TAU / 4
		m.position = Vector3(cos(a), 0, sin(a)) * 1.5
		m.rotation.y = -a + .5
		m.scale = Vector3(1.5, .5, 1.5)
		bl.append(m)
	var disc: MeshInstance3D = G.fx.mi(G.fx.lathe("saw", func(u): return .55 + u * .62, .05, 48, 4), G.fx.swirl_mat(WIND, {"rep": Vector2(4, 1), "scroll": Vector2(3.4, 0), "twist": 1.8, "cut": .46, "fade_a": .1, "fade_b": .5, "power": 2.2}), Vector3.ZERO, n)
	disc.scale = Vector3(2.6, 1, 2.6)
	var at_ := func() -> Vector3: return _hand_of() + Vector3(0, .95, 0) * own.size
	var each := func(u: float, dt: float) -> void:
		n.rotation.y += dt * (10 + 26 * u)
		_hum("star", "screech", lerpf(-12, 0, u), .7 + .35 * u)
		_back_off(1.4 * u, .3)
		_mood(Color(.14, .24, .38), .4 * u, .4)
		if randf() < .25:
			G.fx.ring(pp(), 4, "wind", .4, .1)
	var z: float = await _gather("windstar", 1.6, "disc", n, at_, .85, Color("a8e4ff"), each)
	if z < 0:
		return
	z = maxf(.35, z)
	own.cast_k = "throw"
	own.cast_n = .5
	own.cast_t = .5
	_snd("whoosh_big", 6, 1.5)
	_snd("slash", 2, .7)
	var d: Vector3 = (own.aim_pos() - n.global_position).normalized()
	var t := 0.0
	var ck := 0.0
	while t < 3.0:
		await frame()
		var dt := tick()
		t += dt; ck -= dt
		if t < .8:
			d = d.slerp((own.aim_pos() - n.global_position).normalized(), minf(1, dt * 2.0)).normalized()
		n.global_position += d * 58 * dt
		n.rotation.y += dt * 40
		Sfx.hum("star%d" % n.get_instance_id(), "screech", 4, 1.1, n.global_position)
		var p := n.global_position
		if ck <= 0:
			ck = .05
			wor.swipe(wor.halves.plane(p, Vector3.UP), p, 3.0 * z, 420, d * 5, true)
			G.fx.light(p, Color("a8e4ff"), 14, 5, .15)
		if t > .06 and (foes(p, 1.4).size() > 0 or p.y < ter.h(p.x, p.z) + .3 or wor.push_out(p, .3).distance_to(p) > .5):
			break
	var o := n.global_position
	n.queue_free()
	await _needles(o, 5.0 + 9.0 * z, z)


## a dome in which the wind has edges, too many to count
func _needles(o: Vector3, R: float, z: float) -> void:
	_ink(o, [[1, Color(.95, 1, 1), Color(.02, .10, .22), .07], [2, Color(.02, .06, .16), Color(.7, .95, 1), .07]])
	_flash(Color(.8, .95, 1), .4)
	_snd("boom_l", 2, 1.2)
	var sh := []
	for i in 3:
		var s := _shell([WIND, [Color(1.9, 2.0, 2.0), Color("d8f4ff"), Color("7ac0ff")]][i % 2], .46 + i * .05, Vector2(8 + i * 3, 3), Vector2(1.6 - i * 1.4, .4))
		s.global_position = o
		sh.append(s)
	var hz: MeshInstance3D = _ball(G.shader_mat("hole", {"mode": 1.0, "col": Color("a8e4ff"), "strength": 1.2}), o)
	var g := _glow(Color("6ac0ff"), 1.2, 1.7)
	g.global_position = o
	ter.crater(o, R * .95, R * .5, .06)
	var t := 0.0
	var tk := 0.0
	while t < 1.7:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var k := R * (1.0 - pow(1.0 - minf(1, t / .25), 3.0)) * (1.0 - smoothstep(1.45, 1.7, t))
		for i in 3:
			sh[i].scale = Vector3.ONE * maxf(.01, k * (1.0 - i * .12))
			sh[i].rotate_y(dt * (9 - i * 7))
		hz.scale = Vector3.ONE * maxf(.01, k * 1.05)
		g.scale = Vector3.ONE * maxf(.01, k * 1.5)
		for i in 3 if k > .5 else 0:
			_cut(o + G.rv(k * .7), G.rv().normalized(), k * randf_range(.7, 1.4), .05, .12, Color("8ad8ff"))
		_shake(.35, o)
		if tk <= 0:
			tk = .11
			Sfx.at("slash", o, -2, randf_range(1.5, 2.2))
			wor.hurt(o, R, 160, "wind")
			for c in foes(o, R):
				mag.strike(c, S("wind", 28 + 34 * z), 1, (o - c.mid()) * .8, true)
				if not ghost:
					c.put("stag", .2)
	for m in sh + [hz, g]:
		m.queue_free()
	G.fx.ring(ground(o), R * 2, "wind", .8, .14)
	for c in foes(o, R * 1.2):
		mag.strike(c, S("wind", 160 * z), 1, (c.mid() - o).normalized() * 24 + Vector3(0, 12, 0))


## signs, a deep breath, and out it comes, bigger than a house
## is something solid in the way of a ball of size R at p that is going d? Grass, bumps and gentle slopes are not
func _wall(p: Vector3, d: Vector3, R: float) -> bool:
	var flat := Vector3(d.x, 0, d.z).normalized()
	# stone ahead as high as its middle: that is a wall, and nothing climbs walls
	if ter.open(p + flat * R * .85) < .1 or d.y > -.1 and ter.open(p + d * R * .6) < .1:
		return true
	for q in wor.near(p, R * .5):
		if q.r > 1.4 and p.y < q.p.y + 3.0 * q.s + q.r and Vector2(p.x - q.p.x, p.z - q.p.z).length() < q.r + R * .5:
			return true
	return false


## and this is what is left of the wall
func _breach(p: Vector3, d: Vector3, R: float, deep := 5.0) -> void:
	ter.bore(p, p + d * (R + deep), R * .95, R * .7)
	_shake(.9, p)


## it hangs in front of your mouth while you keep breathing into it, and goes when you stop
func _greatball(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("greatball"):
		return
	var H := hold
	for i in 3:
		own.cast_k = "seal"
		own.cast_n = .56
		own.cast_t = .4
		_snd("click", -2, .9 + i * .15)
		await G.wait(.10)
	if own.dead:
		return
	_snd("fire", 7, .6)
	var n: Node3D = _star([Color(1, .96, .70), Color(1, .62, .12), Color(.95, .22, .04)])[0]
	n.set_meta("great", true)
	var t := 0.0
	var tk := 0.0
	var ck := 0.0
	var R := .2
	var d: Vector3 = own.facing()
	while not own.dead and t < 14.0 and (_held(H) or t < .28):
		await frame()
		var dt := mine()
		t += dt; tk -= dt; ck -= dt
		own.cast_k = "breathe"
		own.cast_n = .8
		own.cast_t = .4
		var o: Vector3 = own.mid() + Vector3(0, .5, 0) * own.size
		d = (own.aim_pos() - o).normalized()
		R = lerpf(R, 2.7, 1.0 - exp(-dt * 1.8))
		var p = o + d * (1.0 + R * 1.15) * own.size
		p.y = maxf(p.y, ter.walk(p.x, p.z, p.y) + R * .8)
		n.global_position = p
		n.scale = Vector3.ONE * R * (1.0 + .05 * sin(t * 25))
		var u := R / 2.7
		_hum("breath", "fire_loop", lerpf(-4, 5, u), 1.25 - .35 * u)
		_mood(Color(.42, .14, .02), .5 * u, .4)
		_back_off(2.2 * u, .3, .5 * u)
		if tk <= 0:
			tk = .06
			G.fx.streaks(o, "fire", 6, 16 + R * 6, .7, .22, d)
			_lobe(p + G.rv(R * .6), R * randf_range(.3, .5), BURN, randf_range(.5, .8), Vector3(0, 3.5, 0), 0, .5)
			G.fx.light(p, Color("ff9a3a"), 12 + R * 6, 6, .2)
			_shake(.05 * u)
		if ck <= 0:
			ck = .25
			for c in foes(p, R + .4):
				mag.strike(c, S("fire", 64), 1, d * 9 + Vector3(0, 4, 0), true)
	if _held(H):
		hold = {}
	if own.dead:
		n.queue_free()
		return
	own.cast_k = "breathe"
	own.cast_n = .5
	own.cast_t = .5
	_snd("whoosh_big", 6, .7)
	_snd("fire", 5, .5)
	var end := 4.2 + 1.3 * clampf(t / 2.0, 0, 1)
	t = 0.0
	while t < 2.8:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		R = lerpf(R, end, 1.0 - exp(-dt * 4.0))
		var p := n.global_position + d * dt * 27
		if _wall(p, d, R):
			_breach(p, d, R)
			break
		p.y = maxf(p.y, ter.walk(p.x, p.z, p.y) + R * .55)   # over grass and pebbles it rolls
		n.global_position = p
		n.scale = Vector3.ONE * R * (1.0 + .04 * sin(t * 25))
		Sfx.hum("ball%d" % n.get_instance_id(), "fire_loop", 5, .75, p)
		if tk <= 0:
			tk = .06
			var g := ground(p)
			_lobe(p - d * R * .5 + G.rv(R * .4), R * randf_range(.4, .6), BURN, randf_range(.7, 1.0), Vector3(0, 3, 0) - d * 2, 0, .6)
			G.fx.light(p, Color("ff9a3a"), 28, 8, .2)
			if p.y - g.y < R:
				ter.daub(g, R * 1.1, 0, 1.0)
				ter.crater(g, R * .8, .35, .1)
				if randf() < .3:
					G.fx.decal(g, R, 5, "fire", 4)
			wor.hurt(p, R + .5, 120, "fire", d * 8)
			for c in foes(p, R + .6):
				mag.strike(c, S("fire", 64), 1, d * 13 + Vector3(0, 5, 0), true)
	_flash(Color(1, .8, .4), .2)
	Sfx.at("boom_l", n.global_position, 5, 1.0)
	var e := n.global_position
	n.queue_free()
	if e.y - ground(e).y < 9.0:      # up in the sky, it only bursts in the sky
		_inferno(ground(e), 7, BURN, 3.0, false)
		ter.crater(ground(e), 5, 2)
	G.fx.boom(e, 5, "fire")
	G.fx.boom(e + d * 2, 8, "fire", "earth")
	Sfx.at("boom_m", e, 6, .8)
	wor.hurt(e, 7, 300, "fire")
	for c in foes(e, 7.5):
		mag.strike(c, S("fire", 220), 1, (c.mid() - e).normalized() * 16 + Vector3(0, 10, 0))


## black, and it does not go out
func _blackfire(_f: Vector3, aim: Vector3) -> void:
	_mood(Color(.10, .0, .08), .8, 4)
	_tone(Color(.85, .55, .72), .45, 3)
	own.cast_k = "eye"
	own.cast_n = .9
	own.cast_t = .9
	_snd("shadow", 5, .6)
	_snd("fire", 0, .4)
	await G.wait(.14)
	var on := []
	for c in foes(aim, 6.5):
		on.append(c)
	var c0 = _hot()
	if c0 and not on.has(c0):
		on.append(c0)
	if on.is_empty() or aim.distance_to(ground(aim)) < 2.0:
		_blacken(null, ground(aim), 2.6)
		for i in 5:
			_blacken(null, ground(aim + _disc(5)), 1.6)
	for c in on:
		_blacken(c, c.global_position, 1.0 + c.rad)
		mag.strike(c, S("shadow", 90, 1, [], "fire"), 1, Vector3.ZERO)
	wor.hurt(aim, 4, 200, "fire")


## a bush of cartoon flames, a metre across. c: heart, body, rim
func _flame_m(c: Array, many := 22) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = many
	for i in many:
		var u := sqrt((i + .5) / many)
		var a := i * 2.4
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cos(a) * u * .85, 0, sin(a) * u * .85)))
		mm.set_instance_custom_data(i, Color(randf(), lerpf(1.35, .62, u) * randf_range(.85, 1.15), 0, 0))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = G.shader_mat("flame", {"hot": c[0], "mid": c[1], "edge": c[2]})
	m.extra_cull_margin = 6
	n.add_child(m)
	return n


func _blacken(c, p: Vector3, r: float) -> void:
	var n := _flame_m([Color(.012, .0, .02), Color(.05, .01, .09), Color(.42, .12, .75)])   # black, with a rim you can see it by
	n.global_position = p
	n.scale = Vector3.ONE * .05
	var t := 0.0
	var tk := .2
	var life := 9.0
	while t < life:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		if c != null:
			if not is_instance_valid(c) or c.dead:
				if t < life - 1.0:
					life = t + 1.0
				c = null
			else:
				p = c.global_position
		n.global_position = p - Vector3(0, .15, 0)
		n.rotation.y += dt * .8
		n.scale = Vector3.ONE * r * minf(1.0, t * 4) * (1.0 - smoothstep(life - .8, life, t) * .95) * (1.0 + .05 * sin(t * 11 + r))
		if tk <= 0:
			tk = .45
			G.fx.burst(p + Vector3(0, r, 0), "shadow", 4, 2.4, .3, 1.0, -1, DARK)
			if ghost:
				continue
			ter.daub(p, r * 1.2, 0, .6)
			for q in foes(p + Vector3(0, .8, 0), r * 1.1 + (.3 if c == null else 0.0)):
				mag.strike(q, S("shadow", 27, 1, [], "fire"), 1, Vector3.ZERO, true)
	n.queue_free()


## half a giant, made of nothing but temper, with you inside
func _giantself(_f: Vector3, _a: Vector3) -> void:
	var c: Color = own.LOOK.tone(own.my_look())      # it is made of you, so it is your colour
	var hot := Color(lerpf(c.r, 1.0, .62), lerpf(c.g, 1.0, .62), lerpf(c.b, 1.0, .62)) * 1.6
	_mood(Color(c.r * .28, c.g * .28, c.b * .28), .55, 3)
	_snd("legend", 0, .5)
	_snd("fire", 2, .5)
	_flash(c.lightened(.35), .3)
	_shake(.7)
	G.fx.ring(pp(), 14, "arcane", .8, .2)
	if not ghost:
		own.shield = maxf(own.shield, 170.0)
	own.states["susanoo"] = G.now + 18.0
	var n := Node3D.new()
	add_child(n)
	var m: Node3D = G.model("stormking")
	n.add_child(m)
	var mat: ShaderMaterial = G.shader_mat("spirit", {"col": c, "hot": hot, "see": 0.0 if ghost else 1.0, "amt": 0.0, "foot": .7, "soft": 1.6})
	for q in m.find_children("*", "MeshInstance3D", true, false):
		q.extra_cull_margin = 12
		for i in q.mesh.get_surface_count():
			q.set_surface_override_material(i, mat)
	var k = load("res://scripts/king.gd").new(m)
	var fire := _flame_m([hot, c, c.darkened(.45)])   # it burns at the hem
	var blade: MeshInstance3D = G.fx.mi(G.fx.sphere(), G.shader_mat("spirit", {"col": c.lightened(.2), "hot": hot * 1.1, "foot": -99.0}))
	blade.extra_cull_margin = 8
	const Z := 1.55
	var t := 0.0
	var sw := 9.0       # since the last swing
	var hit := true
	while is_instance_valid(own) and own.has_state("susanoo") and not own.dead:
		await frame()
		var dt := tick()
		if not is_instance_valid(own):
			break
		t += dt; sw += dt
		_back_off(8.5, .4, 0.0, 2.6)      # far enough to see past it
		var f: Vector3 = own.facing()
		var up := smoothstep(0, .6, t) * (1.0 - smoothstep(0, .5, .5 - minf(.5, float(own.states.get("susanoo", 0.0)) - G.now)))
		mat.set_shader_parameter("amt", up * .82)
		n.global_position = own.global_position - f * .6 + Vector3(0, -1.0 + up * .1, 0)
		n.rotation.y = atan2(f.x, f.z)
		n.scale = Vector3.ONE * Z * (.7 + .3 * up)
		fire.global_position = own.global_position - Vector3(0, .3, 0)
		fire.scale = Vector3(2.0, 1.1, 2.0) * maxf(.05, up)
		var near = mag.nearest(own.mid() + f * 5.0, 6.5)
		if sw > 1.15 and near != null and t > .7:
			sw = 0.0
			hit = false
			Sfx.at("whoosh_big", own.mid(), 5, .6)
		k.pose(smoothstep(0, .30, sw) * (1.0 - smoothstep(.62, 1.0, sw)), smoothstep(.30, .46, sw) * (1.0 - smoothstep(.62, 1.0, sw)), dt)
		var h: Vector3 = k.hand()
		var bd := (f * lerpf(.15, 1.0, smoothstep(.30, .44, sw) * (1.0 - smoothstep(.62, 1.0, sw))) + Vector3(0, lerpf(1.0, -.25, smoothstep(.30, .46, sw) * (1.0 - smoothstep(.62, 1.0, sw))), 0)).normalized()
		blade.global_position = h + bd * 3.4
		blade.look_at(h + bd * 9.0, Vector3.UP if absf(bd.y) < .98 else Vector3.RIGHT)
		blade.scale = Vector3(.10, .42, 3.8) * maxf(.05, up)
		if not hit and sw > .40:
			hit = true
			var p: Vector3 = own.mid() + f * 5.0
			_cut(p, (_right(f) + Vector3(0, -.8, 0)).normalized(), 15, .22, .3, c)
			_shake(.35, p)
			Sfx.at("slash", p, 6, .5)
			var g := ground(p)
			ter.carve([ground(g - f * 4), g, ground(g + f * 5)], .8, 1.8)
			wor.hurt(p, 4.5, 260, "metal", f * 14)
			for q in foes(p, 6.0):
				mag.strike(q, S("metal", 130, 1, [], "arcane"), 1, f * 18 + Vector3(0, 8, 0))
	G.fx.puffs(n.global_position + Vector3(0, 3, 0), 3.0, "arcane", 14, .8, c.darkened(.4))
	for q in [n, fire, blade]:
		q.queue_free()


## know pain. A moment of nothing, and then everything leaves
func _repulse(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "cross"
	own.cast_n = .7
	own.cast_t = .7
	_snd("time", 0, .5)
	_tone(Color(.55, .55, .62), .8, .5)
	own.vel = Vector3.ZERO
	await G.wait(.34)
	if own.dead:
		return
	var o: Vector3 = own.mid()
	_snd("nuke", -4, 1.3)
	_snd("whoosh_big", 7, .5)
	_ink(o, [[1, Color(1, 1, 1), Color(.05, .05, .08), .07]])
	_shake(1.0)
	G.fx.ripple = .012
	var b: MeshInstance3D = _ball(G.shader_mat("hole", {"mode": 1.0, "col": Color(.85, .9, 1), "strength": 1.8}), o)
	b.extra_cull_margin = 90
	for i in 3:
		_hoop(o - Vector3(0, .5, 0), Vector3.UP, 2, 40 + i * 9, .8 + i * .15, Color(.85, .9, 1), 0.0, .10)
	const R := 34.0
	var done := []
	var r := 1.0
	var wk := 0.0
	ter.crater(o, 15, 3.4, .04)
	while r < R:
		await frame()
		var dt := minf(.05, tick())
		r = minf(R, r + dt * (150.0 - r * 2.2))
		wk -= dt
		b.scale = Vector3.ONE * r
		b.material_override.set_shader_parameter("strength", 1.8 * (1.0 - r / R) + .15)
		for c in foes(o, r + 1):
			if not done.has(c):
				done.append(c)
				var v: Vector3 = (c.mid() - o).normalized()
				mag.strike(c, S("wind", 210, 1, [], "earth"), clampf(1.25 - r / R * .7, .4, 1), v * 48 + Vector3(0, 14, 0))
		if wk <= 0:
			wk = .03
			var a := randf() * TAU
			for i in 5:
				a += TAU / 5
				var q := ground(o + Vector3(cos(a), 0, sin(a)) * r)
				if r > 9:   # not in your own face
					G.fx.dust(q, 1.6)
				if i % 2 == 0:
					wor.scatter("p_stone0", q, 2, 12, Vector3(cos(a), .7, sin(a)) * 13, .7, Color("a8a090"))
			if not ghost:
				wor.wipe(Vector3(o.x, o.y, o.z), maxf(0.0, r - 5), r)
				wor.hit_builds(o, r, 160, Vector3(0, 9, 0))
	b.queue_free()


## a small black ball goes up. The ground follows it
func _moonmake(_f: Vector3, aim: Vector3) -> void:
	var g0 := ground(aim)
	var top := g0 + Vector3(0, 25, 0)
	_back_off(8.0, 6.5, 0.0, 3.0)
	_mood(Color(.12, .08, .16), .8, 8)
	_snd("void", 4, .5)
	own.cast_k = "pray"
	own.cast_n = 1.2
	own.cast_t = 1.2
	var core := Node3D.new()
	add_child(core)
	core.global_position = own.mid() + Vector3(0, 1, 0)
	_ball(_plain(Color(.02, .01, .04)), Vector3.ZERO, core).scale = Vector3.ONE * .5
	_glow(Color("a06aff"), 1.0, 2.0, core).scale = Vector3.ONE * 1.3
	var t := 0.0
	var a: Vector3 = core.global_position
	while t < .8:
		await frame()
		t += tick()
		core.global_position = a.lerp(top, smoothstep(0, 1, t / .8))
	G.fx.dome(top, 10, Color("b08aff"), .5)
	var fl: Dictionary = mag.field(top, 40, 70, 0, 14, 4.2)
	var l := []      # lumps on their way, and lumps that have arrived
	var R := 1.0
	var tk := 0.0
	var dk := 0.0
	t = 0.0
	while t < 4.0:
		await frame()
		var dt := minf(.05, tick())
		t += dt; tk -= dt; dk -= dt
		R = lerpf(1.0, 8.0, smoothstep(0, 1, t / 3.8))
		core.rotation.y += dt * .35
		_shake(.22, g0)
		if tk <= 0 and l.size() < 84:
			tk = .045
			var q := ground(g0 + _disc(17))
			var m := MeshInstance3D.new()
			m.mesh = G.mesh(["rock_0", "rock_1", "rock_2"][rng.randi() % 3])
			core.add_child(m)
			m.global_position = q
			var z := rng.randf_range(1.2, 2.6)
			m.scale = Vector3.ONE * z
			l.append({"n": m, "a": m.position, "d": G.rv().normalized(), "t": 0.0, "w": G.rv(3.0)})
			if l.size() % 4 == 0:
				ter.crater(q, 4.0, .9, .3)
				G.fx.dust(q, 2.2)
				Sfx.at("rubble", q, 2, .6)
		for q in l:
			q.t = minf(1.0, q.t + dt * 1.2)
			var u: float = q.t * q.t
			q.n.position = (q.a as Vector3).lerp((q.d as Vector3) * R * .80, u)
			if q.t < 1.0:
				q.n.rotation += (q.w as Vector3) * dt
		if dk <= 0:
			dk = .25
			wor.hit_builds(g0 + Vector3(0, 2, 0), 14, 120, Vector3(0, 12, 0))
			wor.hurt(g0, 12, 120, "void", Vector3(0, 14, 0))
			for c in foes(g0 + Vector3(0, 8, 0), 24):
				mag.strike(c, S("void", 14), 1, (top - c.mid()).normalized() * 17, true)
				if not ghost:
					c.put("float", .5)
			for i in 2:
				_mote(core, G.rv().normalized() * (R + 9), "earth", .7, .3)
	fl.until = 0
	_snd("rubble", 6, .4)
	await G.wait(.35)
	var v := 4.0
	while core.global_position.y > ground(g0).y + R * .4:   # and then it is just a very big rock
		await frame()
		var dt := minf(.05, tick())
		v += dt * 60
		core.global_position.y -= v * dt
		for c in foes(core.global_position, R + 1):
			mag.strike(c, S("earth", 120), 1, Vector3(0, -8, 0), true)
	var p := ground(g0)
	core.queue_free()
	_ink(p, [[2, Color(.08, .04, .02), Color(1, .86, .6), .09]])
	_snd("nuke", 0, .8)
	_shake(1.0, p)
	G.fx.ripple = .01
	G.fx.boom(p + Vector3(0, 2, 0), 8, "earth")
	G.fx.ring(p, 40, "earth", 1.1, .14)
	ter.crater(p, 15, 7, .3)
	wor.hurt(p, 18, 700, "earth")
	wor.scatter("p_stone0", p + Vector3(0, 3, 0), 60, 26, Vector3(0, 14, 0), 1.7, Color("9a8a78"))
	for i in 14:
		var h := i * TAU / 14
		G.fx.puffs(ground(p + Vector3(cos(h), 0, sin(h)) * 14) + Vector3(0, 1.5, 0), 4.5, "earth", 6, 2.2, Color(.55, .48, .40), .5, .0)
	for c in foes(p, 20):
		mag.strike(c, S("earth", 620), clampf(1.2 - c.global_position.distance_to(p) / 26, .3, 1), (c.global_position - p).normalized() * 26 + Vector3(0, 16, 0))


## the desert puts its arms round you
func _sandgrip(_f: Vector3, aim: Vector3) -> void:
	var c = mag.nearest(aim, 8.0)
	var p: Vector3 = c.global_position if c else ground(aim)
	var col := [Color("e6bd76"), Color("d8ac62"), Color("c4934f")]
	_snd("wind", 4, .6)
	_snd("rubble", 2, 1.3)
	var sh := []
	for i in 3:
		var m := _shell(col, .30 + i * .08, Vector2(5 + i, 5), Vector2(.8 - i * .7, -.7))
		sh.append(m)
	var hard: MeshInstance3D = _ball(G.shader_mat("toon", {"tint": Color("d8b06a"), "rim": .2}), p)
	hard.scale = Vector3.ONE * .01
	var r0: float = 1.1 + (c.rad if c else .8)
	var t := 0.0
	var tk := 0.0
	own.cast_k = "palm"
	while t < 1.0:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		own.cast_n = .56
		own.cast_t = maxf(own.cast_t, .3)
		if is_instance_valid(c) and not c.dead:
			p = c.global_position
			if not ghost:
				c.put("root", .4)
				c.put("heavy", .4)
		var u := smoothstep(0, .7, t)
		for i in 3:
			sh[i].global_position = p + Vector3(0, r0 * .8, 0)
			sh[i].scale = Vector3(1.0, 1.25, 1.0) * r0 * lerpf(3.4 - i * .5, 1.02 + i * .05, u)
			sh[i].rotate_y(dt * (5 - i * 2))
		hard.global_position = p + Vector3(0, r0 * .8, 0)
		hard.scale = Vector3(1.0, 1.25, 1.0) * r0 * lerpf(3.0, .98, u) * smoothstep(0, .12, t)
		if tk <= 0:
			tk = .05
			var a := t * 9.0
			for i in 3:
				var q := ground(p + Vector3(cos(a + i * 2.1), 0, sin(a + i * 2.1)) * (6.0 - u * 4.5))
				G.fx.puffs(q + Vector3(0, .5, 0), 1.0, "earth", 3, .6, Color(.80, .62, .36), 1.6, .0)
			ter.daub(p, 3.5, 2, .4)
	own.cast_k = "grip"   # the fist closes
	own.cast_n = .4
	own.cast_t = .4
	for m in sh + [hard]:
		var tw := create_tween()
		tw.tween_property(m, "scale", m.scale * .62, .07)
		tw.tween_callback(m.queue_free)
	await G.wait(.07)
	var e := p + Vector3(0, r0 * .8, 0)
	Sfx.at("boom_m", e, 7, .7)
	_shake(.6, e)
	G.fx.burst(e, "earth", 70, 15, .4, .9, -1, col)
	G.fx.boom(e, 3.4, "earth")
	G.fx.puffs(e, 2.6, "earth", 16, 1.4, Color(.80, .62, .36), .6, .0)
	wor.hurt(e, 3.0, 300, "earth")
	for q in foes(e, r0 + 1.6):
		mag.strike(q, S("earth", 330), 1, Vector3(0, 9, 0))


## every lock the body has, opened at once. You will pay for it, but later
func _gates(_f: Vector3, _a: Vector3) -> void:
	own.states["charge"] = G.now + .7
	_snd("burst", 5, 1.15)
	for i in 6:
		_shake(.12 + i * .08)
		_hoop(own.mid(), Vector3.UP, .5, 3.5 + i, .35, Color("ff4a3a") if i > 2 else Color("5aff9a"), 0.0, .16)
		G.fx.ring(pp(), 3 + i, "fire" if i > 2 else "nature", .3)
		wor.scatter("p_stone0", ground(pp() + _disc(4)) + Vector3(0, .2, 0), 2, 2, Vector3(0, 8, 0), .35, Color("c8a890"))
		own.cast_k = "guard" if i < 4 else "power"
		own.cast_n = .56
		own.cast_t = .4
		await G.wait(.11)
	if own.dead:
		return
	own.states["gates"] = G.now + 15.0
	_flash(Color(1, .4, .3), .4)
	_snd("boom_m", 5, 1.2)
	ter.crater(pp(), 4, 1.2)
	G.fx.dome(own.mid(), 7, Color("ff5a4a"), .45)
	G.fx.streaks(own.mid(), "blood", 26, 20, .5, .5)
	G.fx.burst(own.mid(), "blood", 34, 12, .35, .7)
	var h := Node3D.new()
	add_child(h)
	G.fx.stream(h, "blood", 26, .28, .8, 2.4, .6)
	while is_instance_valid(own) and own.has_state("gates") and not own.dead:
		await frame()
		if not is_instance_valid(own):
			break
		h.global_position = own.mid()
		h.visible = not (ghost and own.hidden())
		if not ghost and G.rules.hurt:
			own.hp = maxf(8.0, own.hp - mine() * 1.6)
	h.queue_free()
	if not ghost and not own.dead:
		own.put("slow", 2.0)
		_toast("Everything hurts", Color("ffb0a0"))


# ------------------------------------------------------------ the sorcerers
func _lapse(_f: Vector3, _aim: Vector3) -> void:
	var c := [Color(1.3, 1.6, 2.0), Color("3a8aff"), Color("0a2ae0")]
	var b := Node3D.new()
	add_child(b)
	b.global_position = own.aim_pos()
	_ball(G.shader_mat("hole", {"mode": 1.0, "col": Color("6ab0ff"), "strength": 2.0}), Vector3.ZERO, b).scale = Vector3.ONE * 3.2
	_ball(_plain(c[0]), Vector3.ZERO, b).scale = Vector3.ONE * .55
	_glow(c[1], 1.8, 1.7, b).scale = Vector3.ONE * 2.6
	var ds := []
	for i in 3:
		var m: MeshInstance3D = G.fx.mi(G.fx.lathe("acc", func(u_): return .62 + u_ * 1.5, .06, 56, 8), G.fx.swirl_mat(c, {"rep": Vector2(3, 1.2), "scroll": Vector2(2.4 + i, 1.6), "twist": 2.8, "cut": .50, "fade_a": .06, "fade_b": .5, "power": 2.6}), Vector3.ZERO, b)
		m.rotation = Vector3(i * 1.05, 0, i * .7)
		ds.append(m)
	_mood(Color(.03, .10, .36), .7, 3.4)
	_snd("suck", 3, 1.1)
	var fl: Dictionary = mag.field(b.global_position, 20, 120, 0, 6, 3.2)
	var t := 0.0
	var tk := 0.0
	while t < 2.8 and not own.dead:
		await frame()
		_hum("lapse", "charge", -5, .55 + .1 * sin(t * 9))
		var dt := tick()
		t += dt; tk -= dt
		var u := smoothstep(0, .3, t) * (1.0 - smoothstep(2.6, 2.8, t))
		var to: Vector3 = own.aim_pos()
		to.y = maxf(to.y, ter.h(to.x, to.z) + 1.6)
		b.global_position = b.global_position.lerp(to, minf(1, dt * 3.0))
		b.scale = Vector3.ONE * maxf(.01, u * (1.0 + .05 * sin(t * 40)))
		for i in 3:
			ds[i].rotate_object_local(Vector3.UP, dt * (6 - i))
		var p := b.global_position
		fl.p = p
		own.cast_k = "point"
		own.cast_n = .56
		own.cast_t = .35
		_shake(.18, p)
		if tk <= 0:
			tk = .10
			for i in 2:
				_mote(b, G.rv().normalized() * randf_range(5, 12), "water", .45, .16)
			ter.crater(ground(p), 5.0, .5, .04)
			wor.hurt(p, 5.5, 130, "void", G.rv(4))
			wor.scatter("p_stone0", ground(p + _disc(6)) + Vector3(0, .3, 0), 2, 3, Vector3(0, 9, 0), .6, Color("8a90a8"))
			for q in foes(p, 14):
				var v: Vector3 = p - q.mid()
				mag.strike(q, S("void", 25 if v.length() < 4.0 else 5), 1, v.normalized() * minf(24.0, 9 + v.length() * 2.0), true)
	fl.until = 0
	var e := b.global_position
	b.queue_free()
	G.fx.dome(e, 8, Color("5aa0ff"), .4)
	G.fx.boom(e, 4, "water", "void")
	Sfx.at("boom_m", e, 5, 1.2)
	for q in foes(e, 5.5):
		mag.strike(q, S("void", 180), 1, G.rv(6) + Vector3(0, 8, 0))


func _reversal(_f: Vector3, _aim: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(2.0, 1.3, 1.2)), Vector3.ZERO, b)
	_glow(Color("ff2030"), 1.8, 1.8, b).scale = Vector3.ONE * 3.6
	_mood(Color(.42, .02, .05), .6, 1.4)
	_snd("suck", 0, 2.6)
	var t := 0.0
	while t < .45 and not own.dead:
		await frame()
		_hum("red", "charge", lerpf(-8, 1, t / .45), 1.0 + t * 1.6)
		t += mine()
		own.cast_k = "point"
		own.cast_n = .56
		own.cast_t = .45
		b.global_position = own.mid() + (own.aim_pos() - own.mid()).normalized() * 1.25 * own.size + Vector3(0, .15, 0)
		b.scale = Vector3.ONE * (.06 + t * .62) * (1.0 + .1 * sin(t * 90))
		if randf() < .6:
			_glints(b, 2.0, 2, Color(1.8, .5, .4), .16, .012)
	var o := b.global_position
	b.queue_free()
	if own.dead:
		return
	var d: Vector3 = (own.aim_pos() - o).normalized()
	_ink(o, [[2, Color(.16, .0, .02), Color(1, .25, .25), .06]])
	_flash(Color(1, .35, .35), .35)
	_snd("boom_l", 5, 1.3)
	_snd("whoosh_big", 6, .8)
	_shake(.8)
	G.fx.ripple = .008
	var hit := []
	var r := .5
	var x := 0.0
	var q0: MeshInstance3D = _ball(G.shader_mat("blast", {"hot": CURSE[0], "col": CURSE[1], "pw": 1.8}), o)
	q0.extra_cull_margin = 40
	var q1: MeshInstance3D = _ball(G.shader_mat("hole", {"mode": 1.0, "col": Color("ff6a6a"), "strength": 1.8}), o)
	var hk := 0
	while x < 46.0:   # everything in front of the finger is somewhere else now
		await frame()
		var dt := minf(.04, tick())
		x += dt * 90
		r = 1.3 + x * .17
		var p := o + d * x
		q0.global_position = p
		q0.scale = Vector3.ONE * r
		q0.material_override.set_shader_parameter("amt", 2.6 * (1.0 - x / 50.0))
		q1.global_position = p
		q1.scale = Vector3.ONE * r * 1.15
		hk += 1
		if hk % 2 == 0:
			_hoop(p, d, r * .5, r * 2.0, .3, Color("ff5a5a"), 8.0, .12)
		G.fx.light(p, Color("ff3a3a"), 20, 8, .15)
		wor.hurt(p, r + .6, 420, "blood", d * 30)
		if p.y - ter.h(p.x, p.z) < r:
			ter.crater(p, r * 1.05, r * .7, .05)
		for c in foes(p, r + .8):
			if not hit.has(c):
				hit.append(c)
				mag.strike(c, S("blood", 330), 1, d * 52 + Vector3(0, 12, 0))
	q0.queue_free()
	q1.queue_free()


## the inside of somebody's head, without the head
func _domain(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "onesign"
	own.cast_n = .9
	own.cast_t = .9
	_snd("domain", 6, 1.0)
	_snd("time", 2, .4)
	var o := pp() + Vector3(0, 1, 0)
	const R := 26.0
	_ink(own.mid(), [[1, Color(1, 1, 1), Color(.02, .02, .05), .08], [2, Color(.0, .0, .02), Color(.75, .85, 1), .08]])
	var m: ShaderMaterial = G.shader_mat("domain", {"amt": 0.0})
	var inn := _ball(m, o)
	inn.extra_cull_margin = 60
	var out_: MeshInstance3D = _ball(G.shader_mat("hole", {"mode": 0.0, "col": Color("8ab0ff"), "strength": .8}), o)
	out_.extra_cull_margin = 60
	var fl: MeshInstance3D = G.fx.mi(G.fx.disc_mesh() if G.fx.has_method("disc_mesh") else G.fx.sphere(), G.shader_mat("domain", {"amt": 0.0, "deck": 1.0}), o - Vector3(0, .8, 0))
	fl.scale = Vector3.ONE * .01
	var t := 0.0
	var tk := 0.0
	while t < 6.0 and not own.dead:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var u := smoothstep(0, .55, t) * (1.0 - smoothstep(5.7, 6.0, t))
		inn.scale = Vector3.ONE * maxf(.05, R * u)
		out_.scale = Vector3.ONE * maxf(.05, R * u * 1.01)
		var inside: bool = G.player.cam.global_position.distance_to(o) < R * u
		out_.visible = not inside
		inn.visible = inside
		fl.visible = false
		m.set_shader_parameter("amt", u)
		if inside:
			_tone(Color(.62, .74, 1.25), .55, .3)
		if tk <= 0 and t > .5:
			tk = .25
			for c in foes(o, R):   # they can see all of it. That is the trouble
				if not ghost:
					c.put("shock", .45)
					c.put("dazzle", .6)
					c.put("root", .5)
				mag.strike(c, S("void", 20), 1, Vector3.ZERO, true)
				if randf() < .5:
					_glints(c, 2.4, 3, Color(1.2, 1.5, 2.0), .35, .012) if c is Node3D else null
	_snd("ice", 4, .5)
	_panes(o, R * .8, 34, [Color(.8, .9, 1), Color(.03, .04, .12)])
	inn.queue_free()
	out_.queue_free()
	fl.queue_free()


## within a millionth of a second. It is luck, mostly
func _blackflash(_f: Vector3, _a: Vector3) -> void:
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	own.cast_k = "wind"
	own.cast_n = .5
	own.cast_t = .5
	_snd("whoosh", 4, .8)
	var fist_ := Node3D.new()
	add_child(fist_)
	var tr = G.fx.trail(fist_, "water", .5, 16, .22, true, [Color(1.2, 1.5, 1.8), Color("4a9aff"), Color("1a3ae0")])
	own.vel = d * 38 + Vector3(0, 1.5, 0)
	own.air = true
	own.push_t = own.t + .3
	own.ghost_t = maxf(own.ghost_t, .35)
	var got = null
	var t := 0.0
	while t < .34 and got == null and not own.dead:
		await frame()
		t += mine()
		fist_.global_position = own.mid() + d * .7 * own.size
		for c in foes(own.mid() + d * 1.2, 1.9):
			got = c
			break
	own.cast_k = "thrust"
	own.cast_n = .42
	own.cast_t = .34
	var p: Vector3 = got.mid() if got else own.mid() + d * 1.8
	own.vel *= .1
	if is_instance_valid(tr):
		tr.dead = true
	fist_.queue_free()
	if got == null and p.y - ter.h(p.x, p.z) > 2.5 and wor.push_out(p, .8).distance_to(p) < .1:
		_snd("whoosh", 0, 1.4)
		return
	_slowmo(.25)
	_ink(p, [[2, Color(.02, .0, .02), Color(1, .10, .14), .07], [1, Color(1, 1, 1), Color(.55, .0, .06), .05], [2, Color(.55, .0, .05), Color(.02, .0, .02), .07]])
	_flash(Color(1, .1, .15), .25)
	_snd("blackcrack", 7, 1.0)
	_snd("boom_l", 2, 1.2)
	_snd("storm", 4, .6)
	_shake(1.0, p)
	G.fx.ripple = .012
	for w in 3:   # black in the middle, red at the edges
		var ps := []
		for i in 8:
			ps.append_array(G.fx.fork(p, p + (G.rv(1.0) + d * .4).normalized() * randf_range(4, 10), 4, .24))
		G.fx.arc(ps, .30, [Color(1.4, .10, .16), Color("c8041c")], .26, 0.0, .15)
		G.fx.arc(ps, .15, [Color(.01, .0, .01), Color(.02, .0, .02)], .30, 0.0, .15)
		if w == 0:
			_hoop(p, d, .4, 9, .4, Color("ff2a3a"), 14.0, .12)
			wor.hurt(p + d, 4.0, 520, "void", d * 26)
			ter.crater(p + d * 1.4, 3.6, 1.8)
			for c in foes(p, 3.4):
				mag.strike(c, S("void", 520, 1, [], "blood"), 1, d * 42 + Vector3(0, 11, 0))
		await G.wait(.06)
	_slowmo(1.0)


func _hounds(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "seal"
	own.cast_n = .56
	own.cast_t = .56
	_mood(Color(.06, .06, .10), .6, 2)
	_snd("shadow", 0, .6)
	_snd("howl", 1, .9)
	var f: Vector3 = own.facing()
	var side := _right(f)
	for i in 2:
		var p := ground(pp() + f * 2.6 + side * (2.2 if i == 0 else -2.2))
		G.fx.decal(p, 2.4, 0, "shadow", 1.6, .4, 2.0, [Color(.12, .10, .2), Color(.03, .02, .06), Color(.0, .0, .01)])
		G.fx.puffs(p + Vector3(0, .4, 0), 1.6, "shadow", 12, .9, Color(.03, .02, .06))
		await G.wait(.16)
		G.fx.burst(p + Vector3(0, .6, 0), "shadow", 26, 7, .34, .7, -1, DARK)
		var a = ally("wolf", p, 1.55, 45, Color(.95, .97, 1.0, .80) if i == 0 else Color(.05, .04, .09, .86))
		if a and "vel" in a:
			a.vel = f * 9 + Vector3(0, 6, 0)
		Sfx.at("roar", p, 0, 1.7 - i * .3)


## it turns. Whatever hit you just now will do less next time
func _wheel(_f: Vector3, _a: Vector3) -> void:
	own.states["wheel"] = G.now + 30.0
	own.kin.adapt.clear()
	own.cast_k = "vow"
	own.cast_n = 1.3
	own.cast_t = 1.3
	_snd("metal", 4, .45)
	_snd("legend", -2, .6)
	_mood(Color(.30, .26, .12), .5, 2)
	var n := Node3D.new()
	add_child(n)
	var w := Node3D.new()
	n.add_child(w)
	var gold: Material = G.fx.gold_mat()
	var tor := TorusMesh.new()
	tor.inner_radius = .50; tor.outer_radius = .60; tor.rings = 40; tor.ring_segments = 10
	G.fx.mi(tor, gold, Vector3.ZERO, w)
	G.fx.mi(G.fx.sphere(), gold, Vector3.ZERO, w).scale = Vector3(.16, .10, .16)
	for i in 8:
		var a := i * TAU / 8
		var v := Vector3(cos(a), 0, sin(a))
		var sp: MeshInstance3D = G.fx.mi(_rod(), gold, v * .42, w)
		sp.basis = Basis.looking_at(v) * Basis.from_scale(Vector3(.05, .05, .84))
		G.fx.mi(G.fx.sphere(), gold, v * .86, w).scale = Vector3.ONE * .075
	var turned := 0.0
	var was := 0
	while is_instance_valid(own) and own.has_state("wheel") and not own.dead:
		await frame()
		if not is_instance_valid(own):
			break
		n.global_position = own.mid() + Vector3(0, 1.62 * own.size, 0)
		n.visible = not (ghost and own.hidden())
		var wf: Vector3 = own.facing()
		n.basis = Basis(Vector3.UP, atan2(wf.x, wf.z)) * Basis(Vector3.RIGHT, -.72)   # tipped, like a halo
		n.scale = Vector3.ONE * own.size
		if own.kin.clicks != was:
			was = own.kin.clicks
			Sfx.at("metal", n.global_position, 5, .8)
			Sfx.at("chime", n.global_position, 0, .6)
			G.fx.dome(n.global_position, 2.0, Color("ffe08a"), .35)
		turned = move_toward(turned, was * TAU / 8, mine() * 4.0)
		w.rotation.y = turned
	G.fx.burst(n.global_position, "light", 20, 4, .2, .6)
	n.queue_free()


## pressed between two palms until it is thinner than a hair and faster than its own sound
func _bloodline(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(1.3, .06, .10)), Vector3.ZERO, b)
	_glow(Color("ff1a2a"), 1.2, 1.8, b).scale = Vector3.ONE * 2.6
	var at_ := func() -> Vector3: return own.mid() + (own.facing() * .55 + Vector3(0, .12, 0)) * own.size
	var each := func(u: float, _dt: float) -> void:
		if randf() < .4:
			_mote(b, G.rv().normalized() * 1.8, "blood", .3, .12)
		_mood(Color(.30, .0, .03), .4 * u, .4)
	var z: float = await _gather("bloodline", 1.0, "pray", b, at_, .16, Color("ff4a4a"), each)
	if z < 0:
		return
	b.queue_free()
	_snd("ray", 4, 1.9)
	_snd("slash", 6, 1.4)
	_shake(.3)
	var n := Node3D.new()
	add_child(n)
	var m1: MeshInstance3D = G.fx.mi(_rod(), _plain(Color(1.6, .25, .28)), Vector3.ZERO, n)
	var m2: MeshInstance3D = G.fx.mi(_rod(), _plain(Color(.75, .0, .06, .6)), Vector3.ZERO, n)
	for m in [m1, m2]:
		m.extra_cull_margin = 200
	(m2.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var life := .35 + z * .65
	var t := 0.0
	var tk := 0.0
	var last := Vector3.INF
	while t < life and not own.dead:
		await frame()
		t += tick(); tk -= tick()
		own.cast_k = "pierce"
		own.cast_n = .56
		own.cast_t = .4
		var o: Vector3 = at_.call() + own.facing() * .3
		var d: Vector3 = (own.aim_pos() - o).normalized()
		var e: Vector3 = ter.ray(o, d, 170.0, false)
		var L := o.distance_to(e)
		n.global_position = (o + e) * .5
		n.look_at(e, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
		var w := (.07 + z * .05) * (1.0 - smoothstep(life - .12, life, t))
		m1.scale = Vector3(w, w, L)
		m2.scale = Vector3(w * 2.4, w * 2.4, L)
		if tk <= 0:
			tk = .05
			G.fx.burst(e, "blood", 9, 9, .22, .4)
			G.fx.streaks(o, "blood", 3, 18, .2, .2, d)
			if last != Vector3.INF and last.distance_to(e) < 14:   # drawn across a hillside, it leaves a line
				ter.carve([ground(last), ground((last + e) * .5), ground(e)], .25, 1.4)
			last = e
			var pl: Vector4 = wor.halves.plane(e, _right(d).cross(d))
			wor.swipe(pl, e, 1.6, 420, d * 3, true)
			for c in foes((o + e) * .5, L * .5 + 2):
				if Geometry3D.get_closest_point_to_segment(c.mid(), o, e).distance_to(c.mid()) < .45 + c.rad:
					mag.strike(c, S("blood", 34 + 30 * z, 1, ["pierce"]), 1, d * 6, true)
					G.fx.burst(c.mid(), "blood", 10, 8, .24, .4)
	n.queue_free()


## a clap, and the two of you have changed places
func _clap(_f: Vector3, aim: Vector3) -> void:
	own.cast_k = "clap"
	own.cast_n = .5
	own.cast_t = .5
	_snd("slap", 5, 1.0)
	_snd("zip", -6, .7)
	var h: Vector3 = own.mid() + own.facing() * .6
	_hoop(h, own.facing(), .1, 1.8, .22, Color(1, .95, .8), 0.0, .3)
	var c = mag.nearest(aim, 7.0)
	if c == null:
		c = mag.nearest(own.mid() + (aim - own.mid()).normalized() * 16.0, 14.0)
	if c == null:
		_toast("Nobody there to change places with", Color("ffd0a0"))
		return
	_swap(c)


func _swap(c) -> void:
	var a := pp()
	var b: Vector3 = c.global_position
	for q in [a, b]:
		for i in 7:
			var y: Vector3 = q + Vector3(G.to(.5), .2 + i * .25, G.to(.5))
			_beamlet(y - Vector3(.6, 0, 0), y + Vector3(.6, 0, 0), .03, [Color(1.8, 1.7, 1.4), Color("ffd07a")], .16)
		G.fx.dome(q + Vector3(0, .9, 0), 1.7, Color("ffe0a0"), .2)
	if not ghost:
		_put_at(c, a)
		mag.strike(c, S("arcane", 20), 1, Vector3.ZERO)
		c.put("stag", .6)
		own.global_position = b + Vector3(0, .1, 0)
		own.vel = Vector3.ZERO
		own.ghost_t = maxf(own.ghost_t, .4)
		var l := a - b
		own.yaw = atan2(-l.x, -l.z)


## stand over there. Works on people at other computers, too
func _put_at(c, p: Vector3) -> void:
	if c.kind == "player":
		if G.rules.ff:
			G.net.tell_to(c.n.id, "kin", ["warp", p])
	else:
		c.global_position = p + Vector3(0, .1, 0)
		if "vel" in c:
			c.vel = Vector3.ZERO
