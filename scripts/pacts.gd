extends "res://scripts/sands.gd"
## A thumb, a drop of blood, a hand on the ground. How long the hand stays there decides who answers.
const PALS := preload("res://scripts/pals.gd")
const RANKS := {
	"ridetoad": [[0.0, ""], [.55, "kichi"], [1.4, "tatsu"], [2.4, "ken"], [3.4, "hiro"], [4.6, "bunta"]],
	"ridesnake": [[0.0, ""], [.7, "asp"], [3.6, "manda"]],
	"rideslug": [[0.0, ""], [.7, "slug"], [3.6, "katsuyu"]]}
const TELL := {"ridetoad": ["croak", 1.5], "ridesnake": ["hiss", 1.2], "rideslug": ["squelch", 1.1]}


func _pact(id: String) -> void:
	if not _keep_hold(id):
		return
	var H := hold
	var R: Array = RANKS[id]
	var full: float = R[-1][0]
	var g := ground(pp() + own.facing() * .7 * own.size)
	var s := []
	for i in 2:      # the writing goes out over the ground from under your palm
		var q := _seal(.1, [Color(.10, .05, .12), Color(.16, .07, .16)], [.25, -.12][i], [0.0, 1.0][i])
		q.global_position = g + Vector3(0, .10 + .03 * i, 0)
		q.rotation.x = -PI / 2
		s.append(q)
	_snd("slap", 2, .8)
	G.fx.puffs(g + Vector3(0, .2, 0), .6, "wind", 6, .5, Color.WHITE)
	var t := 0.0
	var at := 0
	var tk := 0.0
	while not own.dead and (_held(H) or t < .12) and t < 20.0:
		await frame()
		var dt := minf(.05, mine())
		t += dt; tk -= dt
		own.cast_k = "slam"
		own.cast_n = .56
		own.cast_t = .22
		var u := clampf(t / full, 0, 1)
		var r := 1.0 + 6.5 * u + .10 * sin(t * 9.0)
		for i in 2:
			s[i].scale = Vector3.ONE * r * [1.0, .62][i]
			s[i].material_override.set_shader_parameter("amt", minf(1.0, t * 4.0))
		while at + 1 < R.size() and t >= R[at + 1][0]:      # somebody bigger is listening
			at += 1
			_snd(TELL[id][0], 1.0 + at, TELL[id][1] * pow(.80, at))
			_hoop(g + Vector3(0, .15, 0), Vector3.UP, r * .5, r * 1.25, .35, Color(1, 1, 1, .8), 0.0, .10)
			_shake(.08 * at, g)
		if tk <= 0:
			tk = .07
			var a := randf() * TAU
			G.fx.puffs(g + Vector3(cos(a), 0, sin(a)) * r * .9 + Vector3(0, .2, 0), .4 + .8 * u, "wind", 1, .7, Color.WHITE, .3, .6)
			if u > .5 and randf() < .3:
				G.fx.dust(g + _disc(r), .8 + u)
	if _held(H):
		hold = {}
	for q in s:
		var tw: Tween = q.create_tween()
		tw.tween_method(func(x): q.material_override.set_shader_parameter("amt", x), 1.0, 0.0, .5)
		tw.tween_callback(q.queue_free)
	if own.dead:
		return
	_snd("pop", 5, lerpf(1.2, .45, clampf(t / full, 0, 1)))
	if at == 0:
		match id:
			"ridetoad": _tadpole(g)
			"ridesnake": _sleeve()
			_: _slugs(g)
		return
	if not ghost:
		own.steed.call_up(R[at][1], 150)


func _ridetoad(_f: Vector3, _a: Vector3) -> void:
	_pact("ridetoad")


func _ridesnake(_f: Vector3, _a: Vector3) -> void:
	_pact("ridesnake")


func _rideslug(_f: Vector3, _a: Vector3) -> void:
	_pact("rideslug")


# ------------------------------------------------------------ not quite what you had in mind
## it does its best
func _tadpole(g: Vector3) -> void:
	G.fx.puffs(g + Vector3(0, .5, 0), 1.0, "wind", 14, .8, Color.WHITE)
	var n := Node3D.new()
	add_child(n)
	var m: Node3D = G.model("tadpole")
	n.add_child(m)
	m.scale = Vector3.ONE * 2.6
	n.global_position = g
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var t := 0.0
	var v := Vector3.ZERO
	var y := 0.0
	var lay := 0.0
	var face = own.yaw + PI
	var nx := .5
	while t < 9.0 and not own.dead:
		await frame()
		var dt := tick()
		t += dt
		var p := n.global_position
		var gr := ground(p)
		v.y -= 17.0 * dt
		p += v * dt
		if p.y <= gr.y:
			p.y = gr.y
			if v.y < -3:
				Sfx.at("squish", p, -5, 1.5)
				G.fx.puffs(p + Vector3(0, .1, 0), .3, "wind", 2, .4, Color.WHITE)
			v = Vector3.ZERO
			nx -= dt
			if nx <= 0:      # flop
				nx = randf_range(.12, .5)
				var c = mag.mark(p, 7.0)
				var d = (c.mid() - p) if c else (pp() - p) + _disc(2.0)
				d.y = 0
				v = d.limit_length(2.6) + Vector3(0, randf_range(3.2, 5.2), 0)
				face = atan2(d.x, d.z)
				lay = [-1.0, 1.0][randi() % 2]
				if c and p.distance_to(c.mid()) < 2.2 + c.rad:      # brave of it
					mag.strike(c, S("water", 9), 1, d.normalized() * 3 + Vector3(0, 2, 0))
					Sfx.at("slap", p, -2, 1.5)
		n.global_position = p
		y = lerp_angle(y, face, minf(1, dt * 9))
		m.rotation = Vector3(clampf(-v.y * .12, -.7, .7), y, lay * (.9 if v == Vector3.ZERO else .3))
		var w := sin(t * (26.0 if v != Vector3.ZERO else 13.0))
		for i in 3:
			sk.set_bone_pose_rotation(sk.find_bone("t%d" % i), Quaternion.from_euler(Vector3(0, w * (.28 + .16 * i), 0)))
	G.fx.puffs(n.global_position + Vector3(0, .4, 0), .8, "wind", 10, .6, Color.WHITE)
	Sfx.at("pop", n.global_position, 0, 1.4)
	n.queue_free()


## four of them, straight out of the sleeve, and back up it
func _sleeve() -> void:
	own.cast_k = "steady"
	own.cast_n = .9
	own.cast_t = .9
	_snd("hiss", 5, 1.2)
	var l := []
	var tg := []
	for c in foes(own.mid(), 17.0):
		tg.append(c)
	tg.sort_custom(func(x, y): return x.mid().distance_to(own.aim) < y.mid().distance_to(own.aim))
	var aim: Vector3 = own.mid() + (own.aim_pos() - own.mid()).limit_length(12.0)
	for i in 4:
		var s = PALS.SERPENT.new()
		add_child(s)
		s.start(.26, [Color("8fa05a"), Color("3a4426"), Color("ece4bc")])
		l.append([s, tg[i % tg.size()] if tg.size() > 0 else null, randf() * TAU, false, aim + G.rv(1.2)])
	var t := 0.0
	const T := .95
	while t < T:
		await frame()
		t += tick()
		var h = own.hand()
		for i in 4:
			var q: Array = l[i]
			var e: Vector3 = q[4]
			if is_instance_valid(q[1]) and not q[1].dead:
				e = q[1].mid() + Vector3(0, .2, 0)
				q[4] = e
			var go := smoothstep(.0, .32 + i * .03, t) * (1.0 - smoothstep(.60, T, t))
			var d = e - h
			var L = d.length()
			var x = d.normalized().cross(Vector3.UP).normalized()
			var y = x.cross(d.normalized())
			var P := PackedVector3Array()
			P.resize(PALS.SERPENT.N)
			for k in PALS.SERPENT.N:
				var u := (1.0 - float(k) / (PALS.SERPENT.N - 1)) * go
				var w = sin(u * PI) * L * .10
				var an: float = q[2] + u * 7.0 - t * 9.0
				P[k] = h + d * u + (x * cos(an) + y * sin(an)) * w + y * sin(u * PI) * L * .10 * (i - 1.5)
			q[0].jaw = .95 * smoothstep(.10, .28, t) * (1.0 - smoothstep(.33, .38, t))
			var lk = (P[0] - P[2]).normalized() * signf(.45 - t) if go > .02 else d.normalized()
			q[0].lay(P, lk if t < .45 else d.normalized())
			q[0].visible = go > .04
			if t > .34 and not q[3]:
				q[3] = true
				if is_instance_valid(q[1]) and not q[1].dead:
					mag.strike(q[1], S("poison", 34), 1, -d.normalized() * 5)
					Sfx.at("claw", e, -3, 1.3)
	for q in l:
		q[0].queue_free()


## very small, very concerned
func _slugs(g: Vector3) -> void:
	G.fx.puffs(g + Vector3(0, .5, 0), 1.0, "wind", 14, .8, Color.WHITE)
	var l := []
	for i in 5:
		var n: Node3D = G.model("slug")
		add_child(n)
		n.global_position = g + _disc(.8)
		l.append([n, i * TAU / 5, randf_range(.28, .42)])
	var t := 0.0
	var tk := .8
	while t < 8.0:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		for q in l:
			var n: Node3D = q[0]
			var to: Vector3 = pp() + Vector3(cos(q[1] + t * .3), 0, sin(q[1] + t * .3)) * 1.1
			var d := (to - n.global_position) * Vector3(1, 0, 1)
			var p := n.global_position + d.limit_length(3.2 * dt)
			p.y = ter.foot(p + Vector3(0, 1, 0), 6.0)
			n.global_position = p
			if d.length() > .05:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), minf(1, dt * 7))
			var w := sin(t * 8.0 + q[1] * 3) * .10
			n.scale = Vector3(1 - w, 1 + w * .5, 1 + w) * q[2] * smoothstep(0, .3, t) * (1.0 - smoothstep(7.7, 8.0, t))
		if tk <= 0:
			tk = 1.0
			_bless(own.mid(), 4.0, 5)
			G.fx.burst(own.mid(), "light", 5, 2, .18, .7)
	for q in l:
		G.fx.puffs(q[0].global_position + Vector3(0, .2, 0), .4, "wind", 4, .5, Color.WHITE)
		q[0].queue_free()


# ------------------------------------------------------------ what they do about it
func _pal():
	return own.steed.pal if is_instance_valid(own.steed.pal) else null


func _k_spark(_f: Vector3, aim: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	P.do_act("spit", .62)
	await G.wait(.28)
	if not is_instance_valid(P):
		return
	for i in 3:
		var o: Vector3 = P.mouth()
		var d := (aim - o).normalized()
		Sfx.at("fire", o, 0, 1.4)
		mag.shoot(o, (d + G.rv(.05)) * 30.0, S("fire", 34), 1, 1.8, .34)
		G.fx.puffs(o, .5, "fire", 4, .3)
		await G.wait(.07)


## all of a pond, in one go
func _k_gush(_f: Vector3, aim: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	P.do_act("spit", .95)
	Sfx.at("gulp", own.mid(), 4, .6)
	await G.wait(.42)
	if not is_instance_valid(P):
		return
	var o: Vector3 = P.mouth()
	var v := (aim - o).limit_length(46.0)
	v = v.normalized() * 34.0
	v.y += clampf(o.distance_to(aim) * .16, 0, 7)
	var b := _ball(G.fx.orb_mat([Color(1.3, 1.6, 1.8), Color("5ac0f4"), Color("1e6ac8")], .6, .30, 1.3), o)
	Sfx.at("splash", o, 5, .7)
	var t := 0.0
	var p := o
	while t < 2.4:
		await frame()
		var dt := tick()
		t += dt
		v.y -= 11.0 * dt
		p += v * dt
		b.global_position = p
		b.look_at(p + v)
		b.scale = Vector3(1.25, 1.25, 1.9) * minf(1.0, .3 + t * 6.0)
		G.fx.burst(p, "water", 5, 3, .25, .5)
		if p.y < ground(p).y + .5 or foes(p, 1.6).size() > 0:
			break
	b.queue_free()
	G.fx.boom(p, 4.2, "water")
	G.fx.burst(p, "water", 60, 13, .4, .9)
	Sfx.at("splash", p, 8, .55)
	wor.hurt(p, 4.0, 110, "water", v * .3)
	for c in foes(p, 5.0):
		mag.strike(c, S("water", 120), 1, (c.mid() - p).normalized() * 16 + v * .2 + Vector3(0, 7, 0))


## the cup, face first
func _k_bash(_f: Vector3, aim: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	P.do_act("bash", .72)
	var d := _toward(aim)
	await G.wait(.24)
	if not ghost:
		own.vel = d * 19 + Vector3(0, 4, 0)
		own.air = true
	Sfx.at("whoosh_big", own.global_position, 4, .7)
	await G.wait(.10)
	var p := pp() + d * 4.6 + Vector3(0, 1.8, 0)
	Sfx.at("gong", p, 4, .7)
	_shake(.35, p)
	_hoop(p, d, .8, 4.6, .3, Color("ffe0a0"), 0.0, .12)
	G.fx.puffs(p, 1.6, "wind", 8, .5, Color.WHITE)
	wor.hurt(p, 3.4, 190, "", d * 26)
	for c in foes(p, 4.4):
		mag.strike(c, S("metal", 130, 1, ["stun"]), 1, d * 30 + Vector3(0, 9, 0))


## one from each shoulder, and they meet in the middle, which is where you are
func _k_cross(_f: Vector3, aim: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	P.do_act("cross", .85)
	var d := _toward(aim)
	Sfx.at("shing", own.mid(), 4, .7)
	await G.wait(.30)
	var p := pp() + d * 6.0 + Vector3(0, 2.6, 0)
	var x := d.cross(Vector3.UP)
	Sfx.at("slash", p, 6, .5)
	for s in [1.0, -1.0]:
		_cut(p, (x * s + Vector3(0, -.75, 0)).normalized(), 7.0, .16, .22, Color("f4fbff"))
	_shake(.3, p)
	wor.hurt(p, 4.6, 260, "", d * 14)
	for c in foes(p, 5.6):
		mag.strike(c, S("metal", 120), 1, d * 12 + Vector3(0, 6, 0))
		mag.strike(c, S("metal", 70), 1, Vector3.ZERO, true)


## up close, forty feet of knife. Further off: oil, and then a light
func _k_blade(_f: Vector3, aim: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	var d := _toward(aim)
	if pp().distance_to(aim) > 21.0:
		await _oilfire(P, aim)
		return
	P.do_act("blade", 1.15)
	Sfx.at("shing", own.mid(), 7, .42)
	await G.wait(.30)
	Sfx.at("slash", own.mid(), 9, .32)
	Sfx.at("whoosh_big", own.mid(), 7, .6)
	await G.wait(.10)
	var o := pp()
	_shake(.55, o)
	_ink(o + d * 9, [[2, Color(1, 1, 1), Color(.08, .06, .12), .045]])
	for c in foes(o, 15.2):      # everybody in the arc, whether they stand uphill or down
		var to_: Vector3 = c.mid() - o
		if absf(to_.y) < 9.0 and (absf(d.signed_angle_to(to_ * Vector3(1, 0, 1), Vector3.UP)) < 1.65 or Vector2(to_.x, to_.z).length() < 4.0):
			mag.strike(c, S("metal", 270), 1, to_.normalized() * 22 + Vector3(0, 10, 0))
	for r in [7.0, 12.0]:
		for i in 7:
			var a := -1.35 + i * .45
			var p: Vector3 = o + d.rotated(Vector3.UP, a) * r + Vector3(0, 2.4, 0)
			wor.hurt(p, 3.0, 420, "", d.rotated(Vector3.UP, a + .9) * 22)
			if i % 2 == 0:
				G.fx.dust(ground(p), 2.2)


func _oilfire(P, aim: Vector3) -> void:
	P.do_act("spit", 1.9)
	Sfx.at("gulp", own.mid(), 6, .42)
	await G.wait(.72)
	var t := 0.0
	var tk := 0.0
	var pools := []
	while t < 1.05 and is_instance_valid(P):
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		if tk > 0:
			continue
		tk = .06
		var o: Vector3 = P.mouth()
		var to = own.aim_pos() if not ghost else own.aim
		var d = (to - o).normalized()
		var L := minf(o.distance_to(to), 52.0)
		if t < .30:      # the oil
			G.fx.streaks(o, "metal", 10, L * 1.9, 1.2, .5, d)
			G.fx.burst(o + d * 2.0, "earth", 10, 8, .35, .6, -1, [Color("e8c878"), Color("a87a2a"), Color("5a3c14")])
			var e := ground(o + d * L)
			if pools.size() < 4:
				pools.append(e)
				G.fx.decal(e + _disc(2.5), 4.5, 0, "earth", 2.0, .2, 1.0, [Color("c89a3a"), Color("6a4818")])
			Sfx.at("splash", o, 0, .6)
		else:
			own.lg._flame(o, d, L, 3.4)
			G.fx.puffs(o + d * L * .8, 3.4, "fire", 5, .8)
			_shake(.25, o)
	for e in pools:
		G.fx.boom(e + Vector3(0, 1, 0), 5.0, "fire")
		wor.hurt(e, 5.0, 160, "fire")
		for c in foes(e, 6.0):
			mag.strike(c, S("fire", 90), 1, Vector3(0, 9, 0))


## whatever is in reach. The big one, for things out of reach, goes round by the cellar
func _k_snap(_f: Vector3, aim: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	var big: bool = P.k == "manda"
	var c = _whom(aim, 6.0)
	var e: Vector3 = c.mid() if c else aim
	if big and pp().distance_to(e) > 26.0:
		await _under(P, ground(own.mid() + (e - own.mid()).limit_length(70.0)))
		return
	P.do_act("snap", .62, e)
	Sfx.at("hiss", own.mid(), 5, .7 if big else 1.2)
	await G.wait(.24)
	if is_instance_valid(c):
		e = c.mid()
	var r := 3.6 if big else 1.8
	Sfx.at("claw", e, 5, .5 if big else 1.0)
	_shake(.35 if big else .1, e)
	G.fx.burst(e, "blood", 20, 9, .3, .6)
	wor.hurt(e, r, 260 if big else 70, "", (e - own.mid()).normalized() * 14)
	for q in foes(e, r):
		mag.strike(q, S("poison", 210 if big else 78), 1, (own.mid() - q.mid()).normalized() * (14 if big else 9) + Vector3(0, 6, 0))


func _under(P, e: Vector3) -> void:
	P.do_act("under", 1.75)
	var a := pp()
	Sfx.at("rubble", a, 7, .6)
	Sfx.at("hiss", a, 5, .55)
	ter.crater(a, 3.4, 1.0)
	G.fx.boom(a, 3.0, "earth")
	_shake(.4, a)
	var t := 0.0
	if not ghost:
		own.ghost_t = maxf(own.ghost_t, 1.4)
	own.states["under"] = G.now + 1.4
	while t < 1.38 and is_instance_valid(P):
		await frame()
		t += tick()
		if not ghost:
			var u := smoothstep(.25, 1.3, t)
			var q := a.lerp(e, u)
			q.y = ter.foot(Vector3(q.x, maxf(a.y, e.y) + 3.0, q.z), 9.0)
			own.global_position = q
			own.vel = Vector3.ZERO
	if not is_instance_valid(P):
		return
	Sfx.at("boom_l", e, 5, .7)
	Sfx.at("hiss", e, 8, .5)
	ter.crater(e, 5.2, 1.6)
	G.fx.boom(e, 6.0, "earth")
	G.fx.dust(e, 6.0)
	_shake(.8, e)
	wor.hurt(e, 6.0, 380, "earth", Vector3(0, 24, 0))
	for q in foes(e, 7.5):
		mag.strike(q, S("earth", 260), 1, Vector3(0, 25, 0))


## it eats through what you are standing on, too
func _k_acid(_f: Vector3, aim: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	var big: bool = P.k == "katsuyu"
	P.do_act("spit", 1.0)
	Sfx.at("gulp", own.mid(), 3, .5 if big else .9)
	await G.wait(.40)
	if not is_instance_valid(P):
		return
	var o: Vector3 = P.mouth()
	var n := 9 if big else 4
	Sfx.at("squelch", o, 6, .7)
	for i in n:
		_glob(o, aim + _disc(4.5 if big else 1.8), .55 if big else .32, 78.0 if big else 40.0)
		if i % 2 == 0:
			await G.wait(.05)


func _glob(o: Vector3, e: Vector3, r: float, dmg: float) -> void:
	var T := clampf(o.distance_to(e) / 30.0, .35, 1.4)
	var v := (e - o) / T + Vector3(0, 9.0 * T, 0)
	var m := _ball(G.fx.orb_mat([Color(1.4, 1.5, 1.2), Color("c8e88a"), Color("7fae3a")], .5, .25, 1.2), o)
	var p := o
	var t := 0.0
	while t < 3.0:
		await frame()
		var dt := tick()
		t += dt
		v.y -= 18.0 * dt
		p += v * dt
		m.global_position = p
		m.look_at(p + v)
		m.scale = Vector3(r, r, r * 1.6)
		if p.y < ground(p).y + .2 or foes(p, r + .4).size() > 0:
			break
	m.queue_free()
	var g := ground(p)
	Sfx.at("squelch", p, 0, 1.3)
	G.fx.burst(p, "poison", 14, 6, .3, .7)
	G.fx.puffs(p, r * 2.0, "wind", 4, 1.1, Color(.90, .96, .80))
	G.fx.decal(g, r * 4.0, 0, "poison", 3.0, .1, 1.0, [Color("e6f4b0"), Color("8fbe48")])
	ter.crater(g, r * 3.6, r * .8)
	wor.hurt(p, r * 3.4, dmg * 1.4, "poison")
	for i in 5:
		for c in foes(g + Vector3(0, .5, 0), r * 4.4):
			mag.strike(c, S("poison", dmg if i == 0 else dmg * .22), 1, Vector3.ZERO, i > 0)
		await G.wait(.5)


func _k_apart(_f: Vector3, _a: Vector3) -> void:
	var P = _pal()
	if P == null:
		return
	P.do_act("apart", 2.6)
	if not ghost:
		own.ghost_t = maxf(own.ghost_t, 1.9)
	for i in 5:
		await G.wait(.45)
		_bless(own.mid(), P.sz * 1.8 + 3.0 if is_instance_valid(P) else 5.0, 9)
