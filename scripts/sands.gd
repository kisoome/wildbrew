extends "res://scripts/eyes.gd"
## The desert, on a string: it goes where you look, holds what you want held, and stands between you and everybody else.
const SAND := preload("res://scripts/sand.gd")
const GRIT := [Color("e6bd76"), Color("d8ac62"), Color("c4934f")]
const HAZE := Color(.90, .76, .53)


## whoever you mean: under the cross, near it, or on the way there
func _whom(aim: Vector3, r: float):
	var c = _hot()
	if c == null:
		c = mag.mark(aim, r)
	if c == null:
		var o: Vector3 = own.mid()
		var d := (aim - o).normalized()
		for i in 5:
			c = mag.mark(o + d * (6.0 + i * 6.0), 3.5 + i * .6)
			if c:
				break
	return c


func _flow(a: Vector3) -> Node3D:
	var s: Node3D = SAND.new()
	add_child(s)
	s.start(a)
	return s


## a lump of it, crawling
func _lump(p: Vector3, r: float) -> MeshInstance3D:
	var m := _ball(G.shader_mat("sand", {"mode": 1.0}), p)
	m.scale = Vector3.ONE * r
	m.extra_cull_margin = 8
	return m


## where it comes up out of the ground, by your heel
func _well() -> Vector3:
	return ground(pp() - own.facing() * .9 * own.size + _right(own.facing()) * .8 * own.size)


# ------------------------------------------------------------ on a string
## it goes where you look, as thick as you like, and picks up whoever it runs into. Let go, and it lets go: in the direction it was going
func _sandstream(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("sandstream"):
		return
	var H := hold
	var s := _flow(_well())
	s.fat = .24
	s.spread = .62
	s.coil = .6
	_snd("sandrush", -7, 1.1)
	var goal: Vector3 = own.mid() + own.facing() * 3.0
	var tip_ := goal
	var last := goal
	var v := Vector3.ZERO
	var t := 0.0
	var tk := 0.0
	var gk := 0.0
	var on := []      # who is in it
	var hit := {}
	while not own.dead and (_held(H) or t < .5) and t < 40.0:
		await frame()
		var dt := minf(.05, mine())
		t += dt; tk -= dt; gk -= dt
		own.cast_k = "steady" if on.is_empty() else "grip"
		own.cast_n = .56
		own.cast_t = .35
		own.pose_u = 0.0
		_hum("sand%d" % get_instance_id(), "sand", clampf(-20.0 + v.length() * .35, -20.0, -10.0), .85 + clampf(v.length() * .012, 0.0, .5))
		var o: Vector3 = own.mid()
		var a: Vector3 = own.aim_pos()
		var far := clampf(o.distance_to(a), 3.0, 34.0)
		if on.size() > 0:
			far = clampf(far, 6.0, 24.0)
		goal = o + (a - o).normalized() * far
		if on.size() > 0:
			goal.y = maxf(goal.y, ground(goal).y + 1.6)
		v = v.lerp((goal - tip_) * 7.0, 1.0 - exp(-dt * 9.0)).limit_length(62.0)
		tip_ += v * dt
		s.from = _well()
		s.to = tip_
		s.bow = Vector3(0, 1.4 + far * .06, 0) - v * .035
		s.fat = lerpf(s.fat, .24 + .08 * float(on.size() > 0) + clampf(v.length() * .002, 0.0, .1), minf(1.0, dt * 6.0))
		for c in on.duplicate():
			if not is_instance_valid(c) or c.dead:
				on.erase(c)
				continue
			if not ghost:
				if c.kind == "player":      # they can still wriggle; they are only pulled along
					c.vel = (tip_ - c.mid()) * 4.0
				else:
					c.put("heavy", .3)
					c.put("root", .3)
					c.vel = (tip_ - c.mid()) * 9.0
					c.air = true
		if on.size() > 0:
			var c = on[0]
			if is_instance_valid(c):
				var r: float = c.rad + .45
				var cc: Vector3 = c.mid()
				var tt := t
				var fr: Vector3 = s.from
				var up_: Vector3 = s.bow
				s.hug = func(i: int, u: float) -> Vector3:      # most of the way there it is a rope; after that it is round them
					if u < .62:
						var k := u / .62
						return fr.lerp(cc, k) + up_ * 4.0 * k * (1.0 - k) + Vector3(cos(i * .70 + tt), sin(i * .70 + tt * .8), sin(i * .70 + tt)) * .5 * sin(k * PI)
					var q := (u - .62) / .38
					var an := i * TAU / 9 + q * TAU * 1.1 + tt * 3.0
					return cc + Vector3(cos(an) * r, (q - .5) * r * 2.2 + sin(i * 2.0 + tt * 2.0) * .15, sin(an) * r)
		else:
			s.hug = Callable()
		var sp := v.length()
		if on.size() < 2:
			for c in foes(tip_, 1.7):
				if on.has(c) or c.rad > 1.5 or c.get("boss") == true:
					if sp > 14.0 and G.now - hit.get(c, -9.0) > .5:      # too big to carry: it gets sandblasted
						hit[c] = G.now
						mag.strike(c, S("earth", 40 + sp * 1.3), 1, v * .3 + Vector3(0, 3, 0))
						G.fx.puffs(c.mid(), 1.3, "earth", 8, .7, HAZE, .6, -1.0)
					continue
				if c.get("boss") == true:
					continue
				on.append(c)
				mag.strike(c, S("earth", 30), 1, Vector3.ZERO, true)
				Sfx.at("rubble", c.mid(), -9, 1.5)
				G.fx.puffs(c.mid(), 1.2, "earth", 8, .7, HAZE, .6, -1.0)
		if tk <= 0:
			tk = .25
			for c in on:      # it is not comfortable in there, and less so against a wall
				if is_instance_valid(c):
					mag.strike(c, S("earth", 16 + clampf(sp - 12.0, 0, 40) * 1.6), 1, Vector3.ZERO, true)
			if sp > 10:
				wor.hurt(tip_, 1.6, 20 + sp * 2.0, "earth", v * .5)
		if gk <= 0:
			gk = .09
			var g := ground(tip_)
			if tip_.y - g.y < 1.6:      # it scours
				ter.daub(g, 1.6, 2, .30)
				if sp > 8:
					G.fx.puffs(g + Vector3(0, .4, 0), .9, "earth", 2, .7, HAZE, .5, -1.0)
			if on.size() > 0 and sp > 26 and tip_.y - g.y < 1.3:
				G.fx.dust(g, 1.8)
				ter.crater(g, 1.7, .4)
				Sfx.at("boom_s", g, 0, .9)
				for c in on:
					mag.strike(c, S("earth", sp * 2.2), 1, Vector3.ZERO)
	if _held(H):
		hold = {}
	s.hug = Callable()
	s.let_go()
	_snd("rubble", -12, 1.5)
	for c in on:
		if is_instance_valid(c) and not c.dead:
			c.st.erase("root") if "st" in c else null
			mag.strike(c, S("earth", 40 + v.length() * 1.6), 1, v.limit_length(44.0) * .8 + Vector3(0, 5, 0))


# ------------------------------------------------------------ shaking hands
## it runs along the ground to them, goes up them in coils, shuts; and then so does your fist
func _sandgrip(_f: Vector3, aim: Vector3) -> void:
	var c = _whom(aim, 8.0)
	var p: Vector3 = c.global_position if c else ground(own.mid() + (aim - own.mid()).limit_length(45.0))
	var a := _well()
	var s := _flow(a)
	s.stiff = 1.4
	_snd("sandrush", -5, 1.0)
	var r: float = 1.0 + (c.rad if c else .8)
	var hgt: float = maxf(1.9, c.hgt * 1.1 if c and "hgt" in c else 1.9)
	var hard := _lump(p, .01)
	var K := {"p": p, "u": 0.0, "k": 1.0, "t": 0.0}
	s.hug = func(i: int, u: float) -> Vector3:
		var q: Vector3 = K.p
		var g: float = K.u      # how far along the whole thing is
		var reach := clampf(g * 2.6, 0.0, 1.0)
		var wrap := smoothstep(.30, .75, g)
		var side := (i - 4.0) * .34 * sin(minf(1.0, u * 1.2) * PI)
		var d := (q - a) * Vector3(1, 0, 1)
		var x := d.normalized().cross(Vector3.UP)
		var run := a.lerp(q, u * reach) + x * (side + sin(u * 9.0 - K.t * 7.0 + i) * .35)      # along the ground
		run = ground(run + Vector3(0, 1.5, 0)) + Vector3(0, .22 + .25 * absf(sin(u * 7.0 - K.t * 8.0 + i * 1.3)), 0)
		var an = i * TAU / 9 + u * TAU * 1.5 + K.t * 4.5      # and up
		var rr: float = r * (1.35 - .30 * u) * K.k
		var up_ := q + Vector3(cos(an) * rr, u * hgt * 1.15, sin(an) * rr)
		return run.lerp(up_, wrap)
	var t := 0.0
	var tk := 0.0
	const T := 1.15
	own.cast_k = "palm"
	while t < T:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		own.cast_n = .56
		own.cast_t = maxf(own.cast_t, .3)
		if is_instance_valid(c) and not c.dead:
			p = c.global_position
			if not ghost and t > .4:
				c.put("root", .4)
				c.put("heavy", .4)
		K.p = p
		K.u = t / T
		K.t = t
		s.fat = lerpf(.16, .30, K.u)
		var u := smoothstep(.62, 1.0, K.u)
		hard.global_position = p + Vector3(0, hgt * .5, 0)
		hard.scale = Vector3(r, hgt * .62, r) * maxf(.01, u)
		if tk <= 0:
			tk = .08
			var g := ground(a.lerp(p, clampf(K.u * 2.6, 0, 1)) + _disc(1.0))
			G.fx.puffs(g + Vector3(0, .4, 0), .9, "earth", 2, .6, HAZE, .8, -1.0)
			ter.daub(g, 1.6, 2, .4)
	own.cast_k = "grip"   # the fist closes
	own.cast_n = .4
	own.cast_t = .4
	K.k = .45
	var tw := create_tween()
	tw.tween_property(hard, "scale", hard.scale * .60, .08)
	await G.wait(.08)
	hard.queue_free()
	s.let_go()
	var e := p + Vector3(0, hgt * .5, 0)
	Sfx.at("boom_m", e, -3, .7)
	_shake(.6, e)
	G.fx.burst(e, "earth", 70, 15, .4, .9, -1, GRIT)
	G.fx.puffs(e, 2.6, "earth", 16, 1.4, HAZE, .6, .0)
	_hoop(e, Vector3.UP, .4, 6.5, .4, Color("f0cf90"), 0.0, .12)
	wor.hurt(e, 3.0, 300, "earth")
	for q in foes(e, r + 1.6):
		mag.strike(q, S("earth", 330), 1, Vector3(0, 9, 0))


# ------------------------------------------------------------ in between
## it stands round you for as long as you hold, takes what is thrown at you, and slaps whoever comes near. Then all of it goes outwards
func _sandshell(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("sandshell"):
		return
	var H := hold
	var s := _flow(_well())
	s.stiff = 1.6
	s.fat = .27
	_snd("sandrush", -9, .9)
	_snd("rubble", -15, 1.4)
	var K := {"t": 0.0, "o": pp(), "out": 0.0, "lash": 0.0, "at": Vector3.ZERO}
	s.hug = func(i: int, u: float) -> Vector3:      # a shell woven out of itself
		var an: float = i * TAU / 9 + u * TAU * .9 + K.t * (2.2 if i % 2 == 0 else -1.8)
		var el := -.35 + u * 1.75 + sin(K.t * 1.3 + i) * .10
		var r: float = 1.75 * own.size + K.out * (3.0 + 5.0 * u)
		var q: Vector3 = K.o + Vector3(0, .85 * own.size, 0) + Vector3(cos(an) * cos(el), sin(el), sin(an) * cos(el)) * r
		if i == 0 and K.lash > 0.0:
			q = q.lerp(K.at, u * u * K.lash)
		return q
	var t := 0.0
	var tk := .3
	var left := 170.0 + G.level * 6
	var was: float = own.shield
	if not ghost:
		own.shield = maxf(own.shield, left)
	var had: float = own.shield
	while not own.dead and (_held(H) or t < .4) and t < 12.0 and (ghost or own.shield > 0.0):
		await frame()
		var dt := minf(.05, mine())
		t += dt; tk -= dt
		K.t = t
		K.o = pp()
		K.lash = move_toward(K.lash, 0.0, dt * 3.0)
		own.cast_k = "folded"
		own.cast_n = .56
		own.cast_t = .3
		_hum("shell%d" % get_instance_id(), "sand", -21.0, .8)
		if not ghost and own.shield < had - .5:      # something hit it
			had = own.shield
			G.fx.burst(own.mid() + G.rv(1.5), "earth", 14, 6, .22, .5, -1, GRIT)
			_snd("rubble", -15, 1.7)
		if tk <= 0:
			tk = .12
			G.fx.puffs(ground(pp() + _disc(1.8)) + Vector3(0, .2, 0), .7, "earth", 1, .7, HAZE, .6, -1.0)
			ter.daub(pp(), 2.4, 2, .15)
			if K.lash <= 0.0:
				for c in foes(own.mid(), 5.5):
					K.lash = 1.0
					K.at = c.mid()
					mag.strike(c, S("earth", 48), 1, (c.mid() - own.mid()).normalized() * 13 + Vector3(0, 5, 0))
					Sfx.at("slap", c.mid(), -12, .8)
					G.fx.puffs(c.mid(), 1.0, "earth", 5, .6, HAZE, .6, -1.0)
					tk = .4
					break
	if _held(H):
		hold = {}
	if not ghost:
		own.shield = minf(own.shield, was)
	if own.dead:
		s.let_go()
		return
	own.cast_k = "spread"
	own.cast_n = .5
	own.cast_t = .5
	_snd("whoosh_big", -9, .8)
	_snd("boom_m", -13, .8)
	var o: Vector3 = own.mid()
	_hoop(pp() + Vector3(0, .4, 0), Vector3.UP, 1.2, 9.0, .45, Color("f0cf90"), 0.0, .16)
	for q in foes(o, 8.0):
		mag.strike(q, S("earth", 110 + 14 * minf(t, 8.0)), 1, (q.mid() - o).normalized() * 19 + Vector3(0, 7, 0))
	for i in 10:
		var g := ground(pp() + Vector3(cos(i * .628), 0, sin(i * .628)) * 5.0)
		G.fx.puffs(g + Vector3(0, .8, 0), 1.6, "earth", 4, .9, HAZE, .6, -1.0)
		ter.daub(g, 2.6, 2, .5)
	wor.hurt(o, 6.0, 160, "earth")
	var b := 0.0
	while b < .22:
		await frame()
		b += tick()
		K.out = b / .22
	s.let_go()


# ------------------------------------------------------------ all of it
## a wave with no water in it. What it rolls over stays under it for a while
func _sandsea(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "raise"
	own.cast_n = .9
	own.cast_t = .9
	var d := _toward(own.aim_pos())
	var side := d.cross(Vector3.UP)
	_mood(Color(.42, .28, .12), .55, 5.0)
	_snd("sandrush", -4, .6)
	_snd("whoosh_big", -6, .42)
	_back_off(4.0, 3.0, 0.0, 1.5)
	const W := 23.0
	var o := pp() + d * 5.0
	var n := Node3D.new()
	add_child(n)
	var ms := []
	for i in 2:
		var m: ShaderMaterial = G.shader_mat("dune", {"half_w": W * (1.0 - i * .1), "tall": .1, "curl": .1, "seed": i * .43 + randf()})
		var q: MeshInstance3D = G.fx.mi(_sea_mesh(), m, Vector3(0, 0, i * 9.0), n)
		q.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 120, 80))
		ms.append(m)
	const T := 3.6
	const L := 66.0
	var t := 0.0
	var tk := 0.0
	var hit := {}
	var under := []
	var c0 := o
	while t < T:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		if t > .5 and own.cast_k == "raise":
			own.cast_k = "push"
			own.cast_n = .56
			own.cast_t = .56
		var up := smoothstep(0.0, .75, t) * (1.0 - smoothstep(T - .55, T, t))
		c0 = o + d * L * pow(smoothstep(.25, T, t), 1.15)
		n.global_position = Vector3(c0.x, 0, c0.z)
		n.look_at(n.global_position + d)
		for i in 2:
			ms[i].set_shader_parameter("tall", [10.5, 5.5][i] * up + .05)
			ms[i].set_shader_parameter("curl", smoothstep(.8, T - .3, t) * [.85, .6][i])
		_shake(.20 * up, c0)
		_hum("dune", "sand", 9.0 * up - 20.0, .55)
		if t < .3:
			continue
		for c in foes(c0, W + 4):
			var l: Vector3 = c.global_position - c0
			if absf(l.dot(d)) < 5.5 and absf(l.dot(side)) < W * .95 and l.y < 11:
				if not ghost:
					if c.kind != "player":
						c.air = true
						c.vel = c.vel.lerp(d * 21 + Vector3(0, 3, 0), minf(1, dt * 7))
					elif hit.get(c, 0.0) < t:
						c.vel = d * 17 + Vector3(0, 6, 0)
				if hit.get(c, 0.0) < t:
					hit[c] = t + .6
					if not under.has(c):
						under.append(c)
					mag.strike(c, S("earth", 105), 1, Vector3(0, 5, 0))
		if tk <= 0 and up > .3:
			tk = .16
			for i in range(-3, 4):
				var q := ground(c0 + side * i * W * .27)
				wor.hurt(q + Vector3(0, 1.5, 0), 3.8, 55, "earth", d * 11)
				ter.daub(q, 4.6, 2, .7)
				if i % 2 == 0:
					G.fx.puffs(q + d * 4 + Vector3(0, .5, 0), 1.7, "earth", 2, 1.0, HAZE, .6, -1.0)
	n.queue_free()
	# it settles where it stopped, over whoever it brought along
	var e := ground(c0)
	ter.raise(e, 9.0, 1.3, .6)
	ter.daub(e, 11.0, 2, .9)
	for c in under:
		if is_instance_valid(c) and not c.dead:
			var b := _lump(c.global_position + Vector3(0, .3, 0), c.rad + .9)
			b.scale.y *= .8
			G.fx.free_later(b, 2.0)
			mag.strike(c, S("earth", 150), 1, Vector3.ZERO)
			if not ghost:
				c.put("root", 2.0)
				c.put("heavy", 2.0)
	_snd("boom_l", -5, .7)
	_shake(.5, e)
