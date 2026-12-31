extends "res://scripts/pacts.gd"
## What the people with headbands get up to: eight locks, a thousand copies, somebody else's eyes, and a very large frog.
## (And one more proud prince.)
const PRIDE := [Color(1.85, 1.45, 2.0), Color("b452ff"), Color("5a12c8")]
const PEACOCK := [Color(2.0, 1.75, 1.0), Color("ff9a2a"), Color("e8340a")]
var gside := false      # which fist is next


## no locks left: a proud prince's own wave, both hands turned back by the chest
func _galick(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(PRIDE[0]), Vector3.ZERO, b)
	_glow(PRIDE[1], 1.6, 1.9, b).scale = Vector3.ONE * 3.0
	_glow(PRIDE[2], .7, 2.2, b).scale = Vector3.ONE * 6.0
	var K := {"k": 0.0}
	var at_ := func() -> Vector3: return (_hand_of("R") + _hand_of("L")) * .5 + own.facing() * .16 * own.size
	var each := func(u: float, dt: float) -> void:
		own.states["charge"] = G.now + .2
		_mood(Color(.26, .10, .42), .55 * u, .4)
		_back_off(1.4 * u, .3)
		K.k -= dt
		if K.k <= 0:
			K.k = .06
			G.fx.arc(G.fx.fork(b.global_position, b.global_position + G.rv().normalized() * randf_range(.5, .9 + 1.4 * u), 3, .26), .045, PRIDE, .14, 0.0, .12)
			if u > .4 and randf() < .3:
				_hoop(ground(pp()) + Vector3(0, .15, 0), Vector3.UP, .4, 2.6 + 2.0 * u, .4, PRIDE[1], 0.0, .10)
	var z: float = await _gather("galick", 1.7, "galick", b, at_, .26, PRIDE[1], each)
	if z < 0:
		return
	b.queue_free()
	_snd("ray", 6, .62)
	_snd("boom_l", 0, .9)
	_flash(Color(.85, .6, 1), .2 + z * .3)
	if z > .6:
		_ink(own.mid() + own.facing() * 2, [[2, Color(.10, .02, .22), Color(.92, .72, 1), .07]])
	_mood(Color(.30, .12, .5), .6, 2.6)
	_back_off(1.6 + z * 1.8, 1.0 + z * 1.8, .9, .5)
	_torrent({"R": .55 + z * 1.35, "life": .8 + z * 1.5, "cols": PRIDE, "core": Color(1.0, .92, 1.0), "coil": Color("e08aff"), "el": "arcane", "dot": 58 + 66 * z, "end": 260 + 560 * z, "k": 5.0 + z * 9.0, "turn": 6.0, "pose": "blast", "pw": 1.0 * (.6 + .6 * z)})


# ------------------------------------------------------------ every lock at once: what your hands and feet do while it lasts
func _wham(p: Vector3, d: Vector3, r: float, dmg: float, push: float, up := 6.0, el := "wind") -> int:
	var n := 0
	for c in foes(p, r):
		n += 1
		mag.strike(c, S(el, dmg), 1, d * push + Vector3(0, up, 0))
		G.fx.streaks(c.mid(), "light", 10, 20, .5, .25, d)
		_hoop(c.mid(), d, .3, 3.2, .26, Color(1, .92, .86), 6.0, .16)
		if not ghost:
			G.fx.hitstop = maxf(G.fx.hitstop, .05)
	return n


## one punch. The air in front of it goes as well
func _k_gpunch(_f: Vector3, _a: Vector3) -> void:
	gside = not gside
	own.cast_k = "jabR" if gside else "jabL"
	own.cast_n = .34
	own.cast_t = .34
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	_snd("whoosh_big", -4, 1.7)
	if not ghost and own.vel.length() < 14:
		own.vel += d * Vector3(1, .3, 1) * 7.0
	await G.wait(.07)
	if not is_instance_valid(own) or own.dead:
		return
	var p: Vector3 = own.mid() + d * 1.1 * own.size
	for i in 3:
		_hoop(p + d * i * 1.5, d, .25, 1.5 + i * .8, .22 + i * .05, Color(1, .95, .9) if i != 1 else Color("ff8a6a"), 9.0, .15)
	G.fx.streaks(p, "wind", 10, 34, .5, .2, d)
	var n := _wham(p + d * 1.6, d, 2.5 * own.size, 190, 34)
	Sfx.at("boom_s" if n > 0 else "whoosh", p, 5 if n > 0 else -2, 1.1)
	_shake(.34 if n > 0 else .12, p)
	wor.hurt(p + d * 2.0, 2.6, 260, "wind", d * 26)
	if ter.surf(p + d * 2.0).distance_to(p + d * 2.0) < 2.0:
		ter.crater(ground(p + d * 2.4), 1.8, .6)
		G.fx.dust(ground(p + d * 2.4), 1.6)


## and one kick: all the way round, and everybody who was standing there leaves
func _k_gkick(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "kick"
	own.cast_n = .46
	own.cast_t = .46
	own.whirl_t = .40
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	_snd("whoosh_big", 0, 1.35)
	await G.wait(.10)
	if not is_instance_valid(own) or own.dead:
		return
	var p: Vector3 = own.mid()
	var side := _right(d)
	var m: MeshInstance3D = G.fx.mi(G.fx.crescent(), G.fx.swirl_mat([Color.WHITE, Color("d8ffe0"), Color("6ae08a")], {"rep": Vector2(1.5, 1), "cut": .18, "fade_a": .08, "fade_b": .2, "power": 1.6}), p + d * .4)
	m.global_basis = Basis(side, Vector3.UP, -d).orthonormalized() * Basis(Vector3.UP, 1.2) * Basis.from_scale(Vector3(3.4, 1.0, 3.4))
	var tw := m.create_tween()
	tw.tween_property(m, "rotation:y", m.rotation.y - 2.6, .20)
	tw.tween_callback(m.queue_free)
	_hoop(p, Vector3.UP, .6, 5.2, .32, Color("d8ffe4"), 0.0, .12)
	var n := _wham(p + d * 1.6, d, 3.3 * own.size, 260, 52, 13)
	if n > 0:
		Sfx.at("boom_m", p + d, 4, 1.25)
		_ink(p + d * 2, [[1, Color(1, .98, .92), Color(.10, .12, .10), .05]])
	_shake(.5 if n > 0 else .18, p)
	wor.hurt(p + d * 2.0, 3.6, 380, "wind", d * 34 + Vector3(0, 6, 0))
	if not own.air:
		ter.crater(ground(pp() + d * 1.6), 2.4, .5)
		G.fx.dust(ground(pp()), 2.0)


## fists so quick that the air catches fire, and a tail of flames opens behind them
func _k_peacock(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("peacock"):
		return
	var H := hold
	var t := 0.0
	var hk := 0.0
	var fk := 0.0
	var i := 0
	var d: Vector3 = own.facing()
	_snd("fire", 2, 1.4)
	while not own.dead and own.has_state("gates") and (_held(H) or t < .4):
		await frame()
		if not is_instance_valid(own):
			return
		var dt := mine()
		t += dt; hk -= dt; fk -= dt
		var o: Vector3 = own.mid()
		d = (own.aim_pos() - o).normalized()
		own.cast_k = "jabR" if int(t / .055) % 2 == 0 else "jabL"
		own.cast_n = .30
		own.cast_t = .20
		own.hover_y = own.global_position.y if own.air else own.hover_y
		if own.air and not ghost:
			own.hover_t = .12
		_hum("peacock", "torrent", -4.0, 1.5)
		_mood(Color(.45, .16, .04), .45, .3)
		var side := _right(d)
		var up := side.cross(d)
		while fk <= 0:      # feather after feather, side to side, all of them bending in on the same place
			fk += .021
			i += 1
			var a := PI * fposmod(i * .381966, 1.0)
			var out := side * cos(a) + up * sin(a)
			var far := randf_range(9.0, 13.0)
			var a0 := o + d * .7 + side * (.22 if i % 2 == 0 else -.22)
			_dart(a0, a0 + out * randf_range(3.6, 5.2) + d * 2.2, o + d * far + out * randf_range(.2, 1.6), randf_range(.20, .27), "fire", .20, PEACOCK)
		if hk <= 0:
			hk = .085
			_hoop(o + d * 1.0, d, .2, 1.4, .14, PEACOCK[1], 8.0, .2)
			G.fx.light(o + d * 5, PEACOCK[1], 16, 6, .12)
			G.fx.burst(o + d * randf_range(6, 11) + G.rv(1.2), "fire", 8, 7, .34, .35)
			Sfx.at("hit", o + d * 6, 0, randf_range(1.0, 1.5))
			_shake(.14, o)
			for c in foes(o + d * 6.0, 7.0):
				var to: Vector3 = c.mid() - o
				if to.normalized().dot(d) > .70:
					mag.strike(c, S("fire", 42), 1, d * 3.0 + Vector3(0, 1.4, 0), true)
			for k in 3:
				wor.hurt(o + d * (3.0 + k * 3.5), 2.4, 55, "fire", d * 9)
	if _held(H):
		hold = {}
	if own.dead or t < .5:
		return
	gside = not gside      # the last one is the one with your weight behind it
	own.cast_k = "jabR"
	own.cast_n = .5
	own.cast_t = .5
	var o2: Vector3 = own.mid()
	var z := minf(1.0, t / 1.6)
	for k in 26:
		var a := PI * (k + .5) / 26.0
		var out := _right(d) * cos(a) + _right(d).cross(d) * sin(a)
		_dart(o2 + d * .6, o2 + out * 7.0 + d * 3.0, o2 + d * 14.0 + out * 1.0, .30, "fire", .34, PEACOCK)
	await G.wait(.22)
	var e := o2 + d * 11.0
	_snd("boom_l", 2, 1.15)
	_flash(Color(1, .7, .4), .25)
	G.fx.boom(e, 4.0 + 3.0 * z, "fire")
	_shake(.7, e)
	wor.hurt(e, 6, 420 * z, "fire", d * 26)
	ter.crater(ground(e), 4.0 * z, 1.4 * z)
	_wham(o2 + d * 8.0, d, 6.5, 330 * z, 46, 12, "fire")


## five steps up an elephant's leg: cannon after cannon of plain air, each worse than the one before
func _k_evening(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("evening"):
		return
	var H := hold
	var n := 0
	while n < 5 and not own.dead and own.has_state("gates") and (_held(H) or n == 0):
		var u := n / 4.0
		var t := 0.0
		own.whirl_t = .30      # round once, for the swing
		_snd("whoosh_big", 0, 1.1 - n * .08)
		while t < .27 and not own.dead:
			await frame()
			t += mine()
			own.cast_k = "gearwind"
			own.cast_n = .56
			own.cast_t = .3
			if not ghost:
				own.hover_y = own.global_position.y + (.35 if n < 4 else .0)
				own.hover_t = .3
		if own.dead:
			break
		own.cast_k = "gearhit"
		own.cast_n = .56
		own.cast_t = .34
		var o: Vector3 = own.mid()
		var d: Vector3 = (own.aim_pos() - o).normalized()
		var R := 1.7 + 1.0 * u + n * .35
		var L := 16.0 + 7.0 * n
		if not ghost:
			own.vel = d * (5.0 if n < 4 else -12.0)
		_snd("boom_l" if n > 2 else "boom_m", 3 + n, 1.25 - n * .12)
		_shake(.40 + .13 * n, o)
		_flash(Color(1, .96, .9), .06 + .06 * n)
		if n == 4:
			_ink(o + d * 2, [[1, Color(1, .98, .92), Color(.12, .03, .02), .06], [2, Color(.20, .02, .02), Color(1, .86, .74), .06]])
			G.fx.ripple = .008
		_column(o, d, R, L, u)
		n += 1
		t = 0.0
		while t < .16 and not own.dead:
			await frame()
			t += mine()
	if _held(H):
		hold = {}
	own.set("fist_cd", 1.1)


## the shape of the air that a fist like that sends away
func _column(o: Vector3, d: Vector3, R: float, L: float, u: float) -> void:
	var m: MeshInstance3D = G.fx.mi(G.fx.lathe("aircannon", func(v): return .45 + .55 * sqrt(v), 1.0, 40, 14), G.fx.swirl_mat([Color.WHITE, Color("ffe8dc"), Color("ff9a7a")], {"rep": Vector2(3, 1.2), "scroll": Vector2(.4, -3.2), "twist": 1.2, "cut": .42, "fade_a": .05, "fade_b": .35, "power": 1.5}), o)
	m.extra_cull_margin = 60
	var B := Basis(Quaternion(Vector3.UP, d))
	var t := 0.0
	var hit := {}
	var rk := 0.0
	var gone := 0.0
	while t < .42:
		await frame()
		var dt := tick()
		t += dt; rk -= dt
		var x := L * minf(1.0, t / .20)
		m.global_transform = Transform3D(B * Basis.from_scale(Vector3(R, maxf(.1, x), R) * Vector3(1.0 + t, 1, 1.0 + t)), o)
		m.material_override.set_shader_parameter("cut", lerpf(.36, 1.0, smoothstep(.18, .42, t)))
		if rk <= 0 and t < .25:
			rk = .03
			_hoop(o + d * x, d, R * .7, R * 1.9, .3, Color(1, .95, .92), 10.0, .12)
		for c in foes(o + d * x * .5, x * .5 + R + 1.0):
			if not hit.has(c) and Geometry3D.get_closest_point_to_segment(c.mid(), o, o + d * x).distance_to(c.mid()) < R + c.rad:
				hit[c] = true
				mag.strike(c, S("wind", 130 + 190 * u), 1, d * (16 + 44 * u) + Vector3(0, 3 + 7 * u, 0))
				if not ghost:
					c.put("stag", .45)
				G.fx.boom(c.mid(), 1.5 + u * 2, "wind")
		while gone < x and t < .3:      # and a ditch where it passed
			var q := o + d * gone
			gone += R * 1.3
			wor.hurt(q, R + .8, 240 + 200 * u, "wind", d * 30)
			if q.y - ter.h(q.x, q.z) < R * 1.6 and gone > 3.0:
				ter.crater(ground(q), R * 1.2, .5 + .5 * u, .05)
				G.fx.dust(ground(q), 1.4 + u)
	m.queue_free()
	var e: Vector3 = ter.ray(o, d, L, false)
	if e.distance_to(o) < L - .5:
		ter.crater(e, 2.5 + 4.0 * u, 1.2 + 2.2 * u)
		G.fx.boom(e, 2.5 + 3.5 * u, "earth")


## a hand sign, a very deep breath, and one punch that comes out with a face on
func _k_noon(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("noon"):
		return
	var H := hold
	var t := 0.0
	var k := 0.0
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(1.8, 1.95, 2.0)), Vector3.ZERO, b)
	_glow(Color("9adcff"), 1.4, 2.0, b).scale = Vector3.ONE * 3.4
	if not ghost:
		own.hover_y = own.global_position.y + .5
	while not own.dead and own.has_state("gates") and (_held(H) and t < 3.0 or t < .7):
		await frame()
		if not is_instance_valid(own):
			b.queue_free()
			return
		t += mine(); k -= mine()
		var u := minf(1.0, t / 1.8)
		own.cast_k = "tigersign"
		own.cast_n = .56
		own.cast_t = .3
		if not ghost:
			own.hover_t = .2
			own.vel *= Vector3(.9, 1, .9)
		b.global_position = (_hand_of("R") + _hand_of("L")) * .5 + own.facing() * .1
		b.scale = Vector3.ONE * (.05 + .16 * u)
		_hum("charge", "charge", -4 + 5 * u, .5 + .5 * u)
		_mood(Color(.20, .34, .48), .6 * u, .4)
		_back_off(1.0 + 2.5 * u, .4)
		if k <= 0:
			k = .07
			_shake(.08 + .10 * u)
			_glints(b, 3.0 + 3.0 * u, 4, Color(1.6, 1.8, 2.0), .26, .014)
			_hoop(b.global_position, own.facing(), 2.6 + 2.0 * u, .3, .3, Color("cfeeff"), 0.0, .12)
	if _held(H):
		hold = {}
	b.queue_free()
	if own.dead:
		return
	var z := clampf(t / 1.8, .35, 1.0)
	own.cast_k = "jabR"
	own.cast_n = .7
	own.cast_t = .7
	var o: Vector3 = own.mid()
	var d: Vector3 = (own.aim_pos() - o).normalized()
	if not ghost:
		own.vel = -d * 10.0
	_snd("roar", 7, .75)
	_snd("boom_l", 4, 1.3)
	_flash(Color(.85, .95, 1), .3)
	_ink(o + d * 2, [[2, Color(.02, .08, .20), Color(.85, .95, 1), .07]])
	_shake(.8, o)
	_hoop(o + d, d, .5, 9.0, .45, Color.WHITE, 14.0, .1)
	var head: Node3D = G.model("tigerhead")
	add_child(head)
	var mats_ := []
	for mi in head.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 60
		for s in mi.mesh.get_surface_count():
			var mt: ShaderMaterial = G.shader_mat("spirit", {"hot": Color("ffffff"), "col": Color("7ac8ff"), "power": 1.5})
			mi.set_surface_override_material(s, mt)
			mats_.append(mt)
	head.global_basis = Basis.looking_at(-d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
	var p := o + d * 2.0
	var R := (2.6 + 3.4 * z)
	var far := 34.0 + 24.0 * z
	var gone := 2.0
	var tk := 0.0
	var hit := {}
	var end := false
	while gone < far and not end:
		await frame()
		var dt := tick()
		var st := 58.0 * dt
		gone += st; tk -= dt
		p += d * st
		var g := R * minf(1.0, .25 + gone / 14.0)
		head.global_position = p
		head.scale = Vector3.ONE * g
		if ter.ray(p, d, 2.0 + g * .5, false).distance_to(p) < 1.5 + g * .4:
			end = true
		for c in foes(p, g + .6):
			if not hit.has(c):
				hit[c] = true
				mag.strike(c, S("wind", 260 * z), 1, d * 50 + Vector3(0, 6, 0))
			elif not ghost:
				c.vel = d * 46      # it takes them along
		if tk <= 0:
			tk = .035
			_hoop(p - d * g * .4, d, g * 1.0, g * 2.0, .35, Color("cfeeff"), -4.0, .10)
			wor.hurt(p, g + 1.0, 420 * z, "wind", d * 34)
			if p.y - ter.h(p.x, p.z) < g * 1.3:
				ter.crater(ground(p), g * .9, .9, .05)
				G.fx.dust(ground(p), 2.4)
	head.queue_free()
	_snd("nuke", -2, 1.4)
	G.fx.dome(p, 20 * z, Color("dff4ff"), .5)
	for i in 3:
		_hoop(p, d if i == 0 else G.rv().normalized(), 1.0, (18.0 + i * 6) * z, .6, Color("dff4ff"), 0.0, .10)
	G.fx.boom(p, 9 * z, "wind", "light")
	if not aloft(p, 12 * z):
		ter.crater(p, 11 * z, 5 * z)
	wor.hurt(p, 14 * z, 700 * z, "wind", d * 20)
	_shake(1.0, p)
	for c in foes(p, 14 * z):
		mag.strike(c, S("wind", 420 * z), clampf(1.25 - c.mid().distance_to(p) / (18 * z), .35, 1), (c.mid() - p).normalized() * 34 + Vector3(0, 12, 0))


# ------------------------------------------------------------ a crowd of one
const DOUBLE := preload("res://scripts/double.gd")


## one for a click; for as long as the fingers stay crossed, more and more of them
func _manyme(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("manyme"):
		return
	var H := hold
	var n := 0
	var t := 0.0
	var next := .10
	var free: bool = G.rules.mana or ghost
	var bar_ := []
	var had: int = G.main.horde.all.filter(func(c): return (c.own_ if c.own_ != 0 else G.net.me) == G.net.me).size()      # those stand somewhere already
	if not ghost:
		for s in G.bar:
			if s != null and s.leg != "manyme":
				bar_.append(s.duplicate())
	_snd("click", 0, .8)
	while not own.dead and (_held(H) or n == 0):
		await frame()
		var dt := mine()
		t += dt
		own.cast_k = "crossed"
		own.cast_n = .56
		own.cast_t = .35
		for one in 8:      # that many a frame at the most
			if t < next or not (_held(H) or n == 0):
				break
			if n > 0 and not free:
				if own.mana < 12.0:
					hold = {}
					if own == G.player:
						G.ui.shake_mana()
					break
				own.mana -= 12.0
			next = maxf(next + maxf(.0025, .20 * pow(.80, n)), t - .02)      # a click is still just one; after that they pour out
			n += 1
			if ghost:
				continue
			var a := (n + had) * 2.39996 + rng.randf() * .2      # like seeds in a sunflower, so nobody stands on anybody
			var r := 1.5 + 1.05 * sqrt(float(n + had))
			var p: Vector3 = own.global_position + (Vector3(-own.facing().z, 0, own.facing().x) * 1.9 if n + had == 1 else Vector3(cos(a), 0, sin(a)) * r)
			p = footing(p)
			var g: float = p.y
			p.y = maxf(g, own.global_position.y if own.has_state("fly") else g)
			var c = _spawn("clone", p, {"team": 1, "life": 150.0, "prop": [bar_]})
			c.rotation.y = own.mdl.rotation.y
			DOUBLE.smoke(p + Vector3(0, .85, 0), own.size)
	own.pay_t = own.t + .4
	if _held(H):
		hold = {}
