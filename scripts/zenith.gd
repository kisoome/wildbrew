extends "res://scripts/epics.gd"
## The top shelf: spells that end the argument. Suns, storms with faces, shrines with teeth.
var dark_m: StandardMaterial3D


# ------------------------------------------------------------ shared tricks
func _shell(c: Array, cut := .5, rep := Vector2(6, 3), scroll := Vector2(.3, .2)) -> MeshInstance3D:
	var m: MeshInstance3D = _ball(G.fx.swirl_mat(c, {"rep": rep, "scroll": scroll, "twist": .8, "cut": cut, "fade_a": .02, "fade_b": .02, "power": 2.4}))
	m.extra_cull_margin = 400
	return m


# ------------------------------------------------------------ two fingers
## a flick of two fingers. Nothing seems to happen; then it has
func _cutter(from: Vector3, aim: Vector3) -> void:
	var d := aim - from
	d.y *= .6
	d = d.normalized()
	_snd("shing", 3, .9)
	_snd("slash", 2, .7)
	var hit := []
	for i in 13:
		var L := 3.0 + i * 4.6
		var q := from + d * L
		q.y = maxf(q.y, ground(q).y + 1.2)
		var side := d.cross(Vector3.UP).normalized()
		var w := 5.0 + i * .8
		var tilt := 0.0
		for j in 2:
			tilt = randf_range(.2, .9) * (1 if randf() < .5 else -1)
			_cut(q + G.rv(w * .22), side * cos(tilt) + Vector3.UP * sin(tilt), w * 2.2, .16 + i * .012, .24)
		var pl: Vector4 = wor.halves.plane(q + Vector3(0, .4, 0), (side * cos(tilt) + Vector3.UP * sin(tilt)).cross(d))
		for c in foes(q, w * .8):
			if not hit.has(c):
				hit.append(c)
				wor.edge = pl
				mag.strike(c, S("metal", 340), 1, d * 9 + Vector3(0, 7, 0))
				wor.edge = null
				G.fx.burst(c.mid(), "blood", 18, 9, .28, .6)
		wor.swipe(pl, q, w * .7, 420, d * 9, true)
		if i % 2 == 0:
			var g := ground(q)
			ter.carve([ground(g - side * w), g, ground(g + side * w)], .7, 2.0)
			Sfx.at("slash", q, 2, 1.0 + i * .05)
		if i % 3 == 2:
			await frame()
	_shake(.5)


# ------------------------------------------------------------ red, blue, and what they make together
func _hollow(_from: Vector3, _a: Vector3) -> void:
	if not _keep_hold("hollow"):
		return
	var H := hold
	_mood(Color(.22, .04, .34), .7, 5)
	_tone(Color(.62, .46, .95), .6, 5)
	_snd("void", 2, .8)
	var pr := []
	for i in 2:
		var n := Node3D.new()
		add_child(n)
		var c: Array = [[Color("ffe0d8"), Color("ff3a3a"), Color("a80a2a")], [Color("e0f4ff"), Color("3a8aff"), Color("1a2ad0")]][i]
		_ball(_plain(Color(c[0]) * 1.6), Vector3.ZERO, n).scale = Vector3.ONE * .55
		_glow(c[1], 1.7, 1.9, n).scale = Vector3.ONE * 1.9
		G.fx.trail(n, ["blood", "water"][i], .10, 26, .25, false, [Color(c[0]) * 1.4, c[1], c[1]])
		pr.append(n)
	var o := Vector3.ZERO
	var t := 0.0
	while not own.dead and t < 14.0 and (_held(H) or t < 1.0):   # they do not want to touch
		await frame()
		var dt := mine()
		t += dt
		var u := clampf(t / 1.35, 0, 1)
		_back_off(2.0 * u, .4)
		_mood(Color(.22, .04, .34), .7, 1.0)
		var f: Vector3 = own.facing()
		var side := f.cross(Vector3.UP)
		o = own.mid() + (f * (1.4 + u) + Vector3(0, .5, 0)) * own.size
		for i in 2:
			var a := u * u * 9.0 + t * 5.0 + i * PI
			pr[i].global_position = o + (side * cos(a) + Vector3.UP * sin(a)) * lerpf(2.2, .42, smoothstep(.35, 1.0, u))
			pr[i].scale = Vector3.ONE * lerpf(.15, .55, minf(1, u * 2))
		own.cast_k = "two"
		own.cast_n = .56
		own.pose_u = smoothstep(.35, 1.0, u)
		own.cast_t = .4
		_shake(.04 + u * .08)
		if u > .7:
			G.fx.bolt(pr[0].global_position, pr[1].global_position, "arcane", .06, .08, 2, .3)
	for n in pr:
		n.queue_free()
	if own.dead:
		return
	_back_off(4.0, 2.5)
	_ink(o, [[1, Color(1, 1, 1), Color(.08, .0, .16), .06], [2, Color(.06, .0, .14), Color(.80, .50, 1), .07]])
	_flash(Color(.85, .6, 1), .5)
	_snd("void", 4, .6)
	_snd("ray", 4, .55)
	_snd("boom_l", 2, .7)
	own.cast_k = "flick"
	own.cast_t = .5
	var b := Node3D.new()
	add_child(b)
	b.global_position = o
	var vc: Array = [Color(2.2, 1.7, 2.5), Color("b04aff"), Color("4a0ab8")]
	_ball(G.shader_mat("hole", {"mode": 1.0, "col": Color("c88aff"), "strength": 1.6}), Vector3.ZERO, b).scale = Vector3.ONE * 1.7
	_ball(_plain(Color(2.0, 1.7, 2.3)), Vector3.ZERO, b).scale = Vector3.ONE * .62
	_ball(G.fx.orb_mat(vc, 0.0, .04, 2.8), Vector3.ZERO, b).scale = Vector3.ONE * .60
	_glow(Color("8a2aff"), 1.7, 1.5, b).scale = Vector3.ONE * 1.5
	var sw: MeshInstance3D = _ball(G.fx.swirl_mat(vc, {"rep": Vector2(4, 2), "scroll": Vector2(1.6, .9), "twist": 2.4, "cut": .66, "fade_a": .02, "fade_b": .02, "power": 2.6}), Vector3.ZERO, b)
	sw.scale = Vector3.ONE * 1.18
	G.fx.trail(b, "arcane", .8, 60, .35, true, [Color(2.0, 1.7, 2.3), Color("b04aff"), Color("8a2aff")])
	var d: Vector3 = (own.aim_pos() - o).normalized()
	var hit := []
	var bored := b.global_position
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
		if q.distance_to(bored) > 5.0:
			ter.bore(bored, q, R * 1.12, R * 1.12, .03)   # as smooth as if it had been drawn with a compass
			bored = q
	var e := b.global_position
	G.fx.boom(e, 9, "void", "arcane")
	G.fx.dome(e, 26, Color("c88aff"), .8)
	Sfx.at("boom_l", e, 6, .6)
	b.queue_free()


# ------------------------------------------------------------ a handful of lightning, and a run-up
func _sparrow(_from: Vector3, _aim: Vector3) -> void:
	_mood(Color(.10, .16, .34), .6, 1.6)
	_tone(Color(.55, .66, 1.1), .6, 1.4)
	var t := 0.0
	var tk := 0.0
	while t < .7:
		await frame()
		_hum("birds", "birds", 1, .9 + t * .35)
		var dt := mine()
		t += dt; tk -= dt
		own.cast_k = "clutch"
		own.cast_n = .56
		own.cast_t = .35
		if tk <= 0:
			tk = .045
			var h: Vector3 = own.hand_at.global_position if own.hand_at else own.hand()
			for i in 3:
				G.fx.arc(G.fx.fork(h, h + G.rv().normalized() * randf_range(1.2, 3.8), 4, .22), .065, BOLT, .15, 0.0, .1)
			G.fx.arc(G.fx.fork(h, ground(h + G.disc(3.6)), 4, .22), .08, BOLT, .16, 0.0, .1)
			G.fx.light(h, Color("a8c8ff"), 12, 6, .1)
			_shake(.08)
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var from: Vector3 = own.mid()
	_snd("storm", 4, 1.4)
	_ink(from, [[2, Color(.02, .04, .14), Color(.75, .90, 1), .08]])
	_flash(Color(.8, .9, 1), .25)
	own.cast_k = "thrust"
	own.cast_n = .56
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
		_root(ground(e), i * TAU / 6, 6, 4.5, .07)
	wor.hurt(e, 6, 300, "storm", d * 12)


# ------------------------------------------------------------ one punch, seriously
func _punch(_from: Vector3, _aim: Vector3) -> void:
	if not _keep_hold("punch"):
		return
	var H := hold
	_mood(Color(.62, .60, .64), .7, 2.0)
	_slowmo(.45)
	_snd("time", -4, .5)
	var t := 0.0
	var tip_ := Node3D.new()
	add_child(tip_)
	tip_.global_position = own.mid()
	var gk := 0.0
	while not own.dead and t < 10.0 and (_held(H) or t < .6):
		await frame()
		t += get_process_delta_time()
		gk -= get_process_delta_time()
		if gk <= 0:
			gk = .08
			_glints(tip_, 2.6, 3, Color(1.5, 1.5, 1.5), .3, .012)
		if t > .8:
			_shake(minf(.12, t * .05))
		_back_off(1.5, .4)
		tip_.global_position = own.mid() - own.facing() * .4
		own.cast_k = "wind"
		own.cast_n = .56
		own.cast_t = .35
	tip_.queue_free()
	_slowmo(1.0)
	if own.dead:
		return
	_back_off(6.0, 2.2)
	var d: Vector3 = own.facing()
	d.y = 0
	d = d.normalized()
	var p := pp()
	own.cast_k = "thrust"
	own.cast_n = .7
	own.cast_t = .48
	_ink(own.mid() + d * 2, [[1, Color(1, 1, 1), Color(.02, .02, .02), .07], [2, Color(.0, .0, .0), Color(1, 1, 1), .07]])
	for i in 3:
		_hoop(own.mid() + d * (2 + i * 4), d, 1.0, 9 + i * 6, .5 + i * .15, Color(.75, .85, 1), 16.0, .11)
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
	var base := Vector3(p.x, maxf(p.y, .6), p.z)
	var sd := randi() % 1000
	var cut_r := 5.0
	var hs: Array = [] if ghost else wor.builds.filter(func(b): return b.alive > 0 and (b.p - p).slide(Vector3.UP).normalized().dot(d) > .84 and b.p.distance_to(p) < 260)
	while R < 380:
		await frame()
		var dt := minf(.05, tick())
		var r0 := R
		R += dt * 320
		n += 1
		fist.global_position = ground(p + d * R) + Vector3(0, 3 + R * .05, 0)
		fist.scale = Vector3.ONE * (1.5 + R * .06)
		fist.material_override.set_shader_parameter("amt", clampf(2.4 - R / 110.0, 0, 1))
		for i in 5:
			var q := maxf(1.0, R - i * 13)
			rs[i].global_position = p + d * q + Vector3(0, 1.5 + q * .05, 0)
			rs[i].global_basis = face_ * Basis.from_scale(Vector3(q * .46, 8 + q * .1, q * .46))
			rs[i].material_override.set_shader_parameter("prog", smoothstep(240.0, 380.0, R))
		if not ghost:
			wor.wipe(p, r0, R, d, .86)
			for b in hs:
				if b.alive > 0 and b.p.distance_to(p) < R:
					wor.hit_builds(b.p, b.r + 2, 400, d * 34 + Vector3(0, 12, 0))
			hs = hs.filter(func(b): return b.p.distance_to(p) >= R)
		if R - cut_r > 9.0 or R >= 380:   # everything in front of the fist, down to where you stand, all the way to the horizon
			var wide := func(x: float) -> float: return (3.0 + x * .15) * smoothstep(382.0, 330.0, x) + .5
			ter.cut(base + d * cut_r, base + d * R, wide.call(cut_r), wide.call(R), 2.3, sd)
			cut_r = R
		var g := ground(p + d * R)
		for i in 3:
			var a := G.to(.5)
			var q := ground(p + d.rotated(Vector3.UP, a) * R)
			ter.daub(q, 3 + R * .08, 2, .9)
			if _show_up(q, 200):
				G.fx.puffs(q + Vector3(0, 2, 0), 2.4 + R * .055, "wind", 4, 1.3, Color(.82, .78, .72), 1.0, .0)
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
				wor.blunt = true
				mag.strike(c, S("metal", 48), 1, d * 2.0 + Vector3(0, 1.5, 0), true)
			wor.blunt = true
			wor.hurt(q, 3.4, 70, "metal", d * 9)
			wor.blunt = false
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
	if not ghost:
		_ink(e, [[1, Color(1, .98, .90), Color(.10, .02, .16), .08], [2, Color(.10, .0, .18), Color(1, .82, .36), .07]])
	_flash(Color(1, .92, .75), .4)
	G.fx.boom(e, 8, "light", "arcane")
	G.fx.ring(e, 18, "light", .6, .2)
	Sfx.at("boom_l", e, 5, .9)
	_shake(.9)
	ter.crater(ground(e), 6, 3)
	wor.blunt = true
	wor.hurt(e, 8, 500, "metal", d * 20)
	for c in foes(e, 9):
		mag.strike(c, S("metal", 620), 1, d * 48 + Vector3(0, 18, 0))
	wor.blunt = false


# ------------------------------------------------------------ open the furnace
func _furnace(_from: Vector3, _aim: Vector3) -> void:
	if not _keep_hold("furnace"):
		return
	var H := hold
	_mood(Color(.75, .16, .02), .75, 4)
	_tone(Color(1.2, .72, .45), .6, 5)
	_snd("fire", 4, .5)
	var n := Node3D.new()
	add_child(n)
	var c: Array = [Color(2.4, 2.1, 1.3), Color("ff9a2a"), Color("e02a12")]
	var bow: MeshInstance3D = G.fx.mi(G.fx.crescent(), G.fx.swirl_mat(c, {"rep": Vector2(.8, 1.8), "scroll": Vector2(0, 1.8), "cut": .2, "fade_a": .08, "fade_b": .08, "power": 2.6}), Vector3(0, 0, -.6), n)
	bow.scale = Vector3.ONE * 1.6
	bow.rotation.z = PI / 2
	var arrow: MeshInstance3D = _ball(_plain(Color(2.0, 1.7, 1.1)), Vector3.ZERO, n)
	_glow(Color(1, .45, .08), 1.7, 1.6, arrow).scale = Vector3(4.0, 4.0, 1.15)
	arrow.scale = Vector3(.05, .05, .5)
	var t := 0.0
	var gk := 0.0
	while not own.dead and t < 14.0 and (_held(H) or t < .8):   # draw it back, take your time
		await frame()
		t += mine()
		gk -= mine()
		if gk <= 0:
			gk = .08
			_glints(n, 2.0, 3, Color(1.7, 1.1, .4), .3, .012)
		_back_off(1.8, .4)
		_mood(Color(.75, .16, .02), .6, 1.0)
		var o: Vector3 = own.mid() + Vector3(0, .35, 0)
		var d: Vector3 = (own.aim_pos() - o).normalized()
		n.global_position = o + d * .9
		n.look_at(n.global_position + d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
		arrow.position.z = lerpf(-.5, .15, smoothstep(0, .9, t))
		arrow.scale = Vector3(.032, .032, .62) * (1 + minf(t, 1.2) * .3)
		own.cast_k = "bow"
		own.cast_n = .56
		own.cast_t = .35
		if randf() < .35:
			G.fx.light(n.global_position, Color(1, .6, .2), 12, 5, .2)
	var o: Vector3 = n.global_position
	var d: Vector3 = (own.aim_pos() - o).normalized()
	n.queue_free()
	if own.dead:
		return
	own.cast_k = "loose"
	own.cast_n = .8
	own.cast_t = .8
	_back_off(4.0, 2.5)
	_snd("whoosh_big", 5, 1.2)
	_ink(o, [[2, Color(.12, .0, .0), Color(1, .40, .06), .10]])
	_hoop(o + d * 1.2, d, .4, 3.4, .34, Color(1, .62, .2), 5.0, .16)
	_hoop(o + d * 3.5, d, .3, 2.2, .40, Color(1, .35, .08), 9.0, .12)
	G.fx.light(o, Color(1, .6, .2), 22, 7, .25)
	# it flies like an arrow: up, over, and down again nose first. Loosed high enough to come down where you point
	const FALL := 45.0
	var L: float = (own.aim_pos() - o).length()
	var up := .5 * FALL * L / 115.0 * (1.0 - smoothstep(120.0, 210.0, L))
	var q: Node3D = mag.shoot(o + d * 2.0, d * 115 + Vector3(0, up, 0), S("fire", 500, 1.6), 1, 5, .8)
	q.grav = FALL
	q.life = 16
	G.fx.trail(q, "fire", .32, 46, .28, true, [Color(2.0, 1.7, 1.1), Color(1.6, .85, .2), Color("ff6a1a")])
	q.on_end = func(hp: Vector3, _c):
		if q.life > 0:      # it hit something. If it never does, nothing happens
			_pyre(hp)
	while is_instance_valid(q) and q.is_processing():
		Sfx.hum("arrow%d" % q.get_instance_id(), "swirl", 3, 1.6, q.global_position)
		await get_tree().process_frame


func _pyre(at_: Vector3) -> void:
	var p := ground(at_)
	var high := at_.y - p.y > 9.0      # it met somebody up in the air: then that is where it goes off
	if high:
		p = at_
	_ink(p, [[1, Color(1, .96, .86), Color(.10, .02, .0), .09], [3, Color(1, .42, .05), Color(0.10, 0.04, 0.01), .09]])
	if high:
		G.fx.boom(p, 14, "fire")
	else:
		_inferno(p, 14, BURN, 5.0, false)
	_flash(Color(1, .82, .5), .7)
	_snd("nuke", -2, 1.2)
	G.fx.ripple = .01
	_shake(1.0, p)
	G.fx.boom(p + Vector3(0, 2, 0), 7, "fire")
	G.fx.ring(p, 42, "fire", 1.1, .16)
	if not high:
		ter.crater(p, 13, 5.5, .25)
		ter.daub(p, 26, 0, 1.0)
	wor.hurt(p, 21, 700, "fire")
	for c in foes(p, 23):
		mag.strike(c, S("fire", 1100), 1, (c.global_position - p).normalized() * 18 + Vector3(0, 20, 0))
	if high:
		return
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
	_tone(Color(.66, .52, 1.0), .5, 9)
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
	var k := minf(46.0, 10.0 + R * 1.7)   # everything it ate, back at once
	await tw.finished
	core.queue_free()
	_ink(p, [[2, Color(.05, .0, .12), Color(.86, .62, 1), .10], [3, Color(.40, .10, .85), Color(0.04, 0.01, 0.14), .08]])
	_inferno(ground(p), k * .62, DUSK, 5.0, false)
	_flash(Color(.85, .75, 1), .5 + minf(.5, R * .03))
	G.fx.ripple = .01
	_shake(1.0, p)
	_snd("nuke", -6 + R * .4, 1.1)
	G.fx.boom(p, minf(8, k * .3), "void", "arcane")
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
		G.ui.toast("%s has stopped time. You can only watch" % own.called, Color("fff0a0"))
	else:
		_toast("Nine seconds. What you throw will hang there until time returns", Color("a8fff0"))


# ------------------------------------------------------------ nothing gets in
func _ward(_from: Vector3, _aim: Vector3) -> void:
	if not _keep_hold("ward"):
		return
	var H := hold
	own.ward = 1.0
	own.ward_hits.clear()
	own.states["ward"] = G.now + .3
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 64
	ball.rings = 32
	var m: ShaderMaterial = G.shader_mat("ward", {"open": 0.0, "seen": 1.0 if ghost else 0.0})
	var n: MeshInstance3D = G.fx.mi(ball, m, own.mid())
	n.scale = Vector3.ONE * 2.1 * own.size
	G.fx.ring(ground(pp()), 3.2, "light", .4, .2)
	_snd("light", 0, .8)
	_snd("ice", -8, 1.5)
	var t := 0.0
	while is_instance_valid(own) and not own.dead and own.ward > 0 and (_held(H) or t < .25):
		await frame()
		if not is_instance_valid(own):
			break
		var dt := get_process_delta_time()
		t += dt
		own.states["ward"] = G.now + .3
		if not ghost:   # nobody can stand in it for ever
			own.ward -= dt * .07
			own.cast_k = "spread"
			own.cast_n = .56
			own.cast_t = .35
		_ward_look(n, m, t)
	if not is_instance_valid(own):
		n.queue_free()
		return
	if _held(H):
		hold = {}
	own.states.erase("ward")
	var broke: bool = own.ward <= 0
	var p: Vector3 = own.mid()
	if not ghost:
		if broke:
			_toast("Your barrier broke", Color("ffb0a0"))
		if own.cds.has("Lward") and not G.rules.cool:
			own.cds["Lward"] = own.t + (3.0 + 9.0 * (1.0 - clampf(own.ward, 0, 1))) * (.5 if own.has_buff("storm") else 1.0)
	if broke:
		G.fx.burst(p, "ice", 46, 11, .3, .8)
		G.fx.dome(p, 5.0, Color("ffd8b0"), .4)
	var o := 0.0
	while o < 1.0:
		await frame()
		o += get_process_delta_time() / (.45 if broke else .22)
		m.set_shader_parameter("gone", o)
		n.scale = Vector3.ONE * 2.1 * own.size * (1.0 + (.35 if broke else -.1) * o) if is_instance_valid(own) else n.scale
	n.queue_free()


func _ward_look(n: Node3D, m: ShaderMaterial, t: float) -> void:
	n.global_position = own.mid()
	m.set_shader_parameter("open", minf(1.0, t / .16))
	m.set_shader_parameter("left", clampf(own.ward, 0, 1))
	var l := []
	for i in 4:
		var h = own.ward_hits[i] if i < own.ward_hits.size() else null
		l.append(Vector4(h[0].x, h[0].y, h[0].z, own.t - h[1]) if h else Vector4(0, 1, 0, 9))
	m.set_shader_parameter("hits", l)
