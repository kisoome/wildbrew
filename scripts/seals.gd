extends "res://scripts/tomes.gd"
## Hand signs, and curses: what the ninjas do, and what the sorcerers do about it.
const WIND := [Color(1.7, 1.85, 1.95), Color("a8e4ff"), Color("4a9aff")]
const DARK := [Color(.50, .10, .62), Color(.10, .01, .16), Color(.015, .0, .03)]
const CURSE := [Color(1.6, .5, .5), Color("ff2a3a"), Color("7a0418")]


## the ball of wind you hold in one hand
## the ball of wind you hold in one hand: streams racing round every which way inside something like glass
func _spiral_n(c := WIND) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var cols := {"hot": Color.WHITE, "mid": Color(.42, .82, 1.0), "deep": Color(.07, .38, .98)}
	cols["body"] = .86
	_ball(G.shader_mat("rasen", cols), Vector3.ZERO, n)
	var o := cols.duplicate()      # and a few that got away
	o.merge({"body": 0.0, "core": 0.0, "thick": .42, "rows": 2.2, "speed": .8, "amt": .65}, true)
	_ball(G.shader_mat("rasen", o), Vector3.ZERO, n).scale = Vector3.ONE * 1.13
	_glow(c[2], .42, 1.6, n).scale = Vector3.ONE * 1.9
	return n


var RN := .4             # and how big it is now
var aid := 0.0           # 1: there is help, so it is held out to the side
var R_ := 0.0            # how big the ball is getting, when that changes on the way


## whoever is standing right there comes and puts their hands round it too
func _helpers(A: Array, go: bool) -> void:
	for i in range(A.size() - 1, -1, -1):
		if not is_instance_valid(A[i]) or A[i].dead:
			A.remove_at(i)
	if not go and A.size() < 2:
		var me: int = own.id if own.get("id") != null else G.net.me
		for c in G.creatures:
			if c.kind == "clone" and not c.dead and c.help == null and c.busy.is_empty() and c.body != own and (c.own_ if c.own_ != 0 else G.net.me) == me and c.global_position.distance_to(own.global_position) < 9.0:
				c.assist(own, A.size())
				A.append(c)
				if A.size() == 2:
					break
	for i in A.size():
		A[i].help_i = i
		A[i].help_r = RN
		A[i].help_go = go


func _thanks(A: Array) -> void:
	for c in A:
		if is_instance_valid(c) and not c.dead:
			c.puff()


## just past the fingers of that hand, whatever the arm is doing
func _grip(r: float, s := "R") -> Vector3:
	var h := _hand_of(s)
	var e: Vector3 = (own.sk.global_transform * own.sk.get_bone_global_pose(own.sk.find_bone("fore" + s))).origin
	return h + (h - e).normalized() * (r * .85 + .05 * own.size)


## charge it standing, then run with it at whatever you look at, for as long as you hold on. Letting go sets it off, and so does
## running into somebody. How full it was, and who it was; or nothing, if there is nobody left to hold it
func _run_with(id: String, secs: float, b: Node3D, R: float, poses: Array, each: Callable, cols := []) -> Dictionary:
	if not _keep_hold(id):
		b.queue_free()
		return {}
	var H := hold
	var t := 0.0
	var got = null
	var told := false
	var push := {}      # somebody met it with one of their own
	var R0 := R
	var ran := 0.0
	RN = R
	aid = 0.0
	var CL = G.main.clash
	while not own.dead and got == null and (_held(H) or t < .22 or push.has("at")):
		await frame()
		var dt := mine()
		t += dt
		var u := clampf(t / secs, 0, 1)
		var go: bool = u >= 1.0
		if go and cols.size() > 0:
			push = CL.meet(self, own.mid(), b.global_position, own.facing(), .9, 1.0, cols, .5, true)
			if push.has("lost"):
				if _held(H):
					hold = {}
				own.rush_t = -9.0
				b.queue_free()
				if not ghost and not own.dead:
					own.shoved(-own.facing() * 24 + Vector3(0, 9, 0))
				return {}
			if push.has("to"):
				got = CL.against(self)
				break
			if push.has("at"):      # nose to nose, and neither will take a step back
				var l: Vector3 = push.line
				own.cast_k = "thrust"
				own.cast_n = .56
				own.cast_t = .3
				own.strike_y = atan2(l.x, l.z)
				own.strike_t = own.t + .2
				if not ghost:
					own.rush_t = -9.0
					own.vel = Vector3.ZERO
					own.hover_t = .2
					var to: Vector3 = push.at - l * 1.45 * own.size - (own.mid() - own.global_position)
					to.y = maxf(to.y, ground(to).y)
					own.global_position = own.global_position.lerp(to, 1.0 - exp(-dt * 14.0))
					own.hover_y = own.global_position.y
				b.global_position = _grip(R * own.size)
				b.scale = Vector3.ONE * R * own.size
				each.call(1.0, dt, false)
				continue
		own.cast_k = poses[1 if go else 0]
		own.cast_n = .56
		own.cast_t = .3
		if R_ > 0:
			if go:      # its own size between the hands; it fills out on the way there, in two seconds
				ran += dt
				R = lerpf(R0, R_, smoothstep(0.0, 2.0, ran))
				if R_ > .5:
					own.cast_k = poses[2]
			elif R_ > .5:
				own.cast_k = "offer"
		RN = R
		aid = move_toward(aid, float(go or own.cast_k == "offer"), dt * 5.0)
		b.global_position = _grip(R * own.size) if poses[0] != "swirl" else ((_hand_of("R") + _hand_of("L")) * .5 + own.facing() * .12).lerp(_grip(R * own.size), aid)
		b.scale = Vector3.ONE * R * own.size * lerpf(.12, 1.0, u * u * (3 - 2 * u))
		if go and not told:
			told = true
			_full(b.global_position, Color("a8e4ff"))
			_snd("whoosh_big", 1, 1.4)
		if go and (not ghost or own.fake):
			own.rush_t = own.t + .1
			var v: Vector3 = own.vel.normalized() if own.vel.length() > 2 else own.facing()
			for c in foes(own.mid() + v * (.9 + maxf(R, R_) - .4) * own.size, (.9 + maxf(0.0, maxf(R, R_) - .4) * .7) * own.size):
				if c.kind != "chicken" and not CL.parry(c, self):
					got = c
					break
		each.call(u, dt, go)
	if _held(H):
		hold = {}
	own.rush_t = -9.0
	if own.dead:
		b.queue_free()
		return {}
	if got:
		var to: Vector3 = got.mid() - own.mid()
		own.strike_y = atan2(to.x, to.z)
		own.strike_t = own.t + .9
	own.cast_k = "thrust"      # and there you stand, arm out
	own.cast_n = .7
	own.cast_t = .7
	if not ghost:
		own.vel = Vector3.ZERO
		own.push_t = own.t + .45
		own.hover_y = own.global_position.y
		own.hover_t = .45
		own.ghost_t = maxf(own.ghost_t, .35)
	return {"z": maxf(.3, clampf(t / secs, 0, 1)), "c": got}


func _palm() -> Vector3:
	return own.mid() + (own.facing() * .75 + _right(own.facing()) * .42 + Vector3(0, .02, 0)) * own.size


## it comes undone: the same ball, all at once much too big, and then only the streams are left
func _swell(n: Node3D, p: Vector3, a: float, b: float) -> void:
	var t := 0.0
	var p0 := n.global_position
	while t < .42:
		await frame()
		var dt := tick()
		t += dt
		var u := t / .42
		n.global_position = p0.lerp(p, minf(1.0, u * 3.0))
		n.scale = Vector3.ONE * lerpf(a, b, 1.0 - pow(1.0 - u, 3.0))
		n.rotation.y += dt * 14
		for i in 3:
			var m: ShaderMaterial = (n.get_child(i) as MeshInstance3D).material_override
			if i == 0:
				m.set_shader_parameter("body", .86 * pow(1.0 - minf(1.0, u * 1.5), 1.5))
				m.set_shader_parameter("core", 1.0 - minf(1.0, u * 1.8))
				m.set_shader_parameter("thick", 1.0 - .5 * u)
			m.set_shader_parameter("amt", (1.0 if i == 0 else .65) * (1.0 - smoothstep(.55, 1.0, u)))
	n.queue_free()


func _spiral(_f: Vector3, _a: Vector3) -> void:
	var R := .40
	var n := _spiral_n()
	var A := []      # shadows of yours with nothing better to do
	var tell = own.global_position
	_snd("wind", 0, 1.5)
	var K := {"k": 0.0}
	var each := func(u: float, dt: float, go: bool) -> void:
		if not go or A.size() > 0:
			_helpers(A, go)
		R_ = R * (1.0 + A.size())
		n.rotation.y += dt * 5
		_hum("swirl", "swirl", 1.0 + float(go) * 2.0, .8 + u * .6)
		K.k -= dt
		if K.k <= 0:
			K.k = .05
			_glints(n, 1.0 + .6 * u, 1, Color(1.2, 1.6, 1.8), .2, .008)
			G.fx.light(n.global_position, Color("7ad0ff"), 8, 3.4 * u, .12)
			if go and own.vel.length() > .5:      # the air it leaves behind
				_hoop(n.global_position, -own.vel.normalized(), .30 * own.size, .75 * own.size, .28, Color("a8e4ff"), 1.0, .07)
				G.fx.streaks(n.global_position, "water", 2, 5, .22, .2, -own.vel.normalized())
	var q: Dictionary = await _run_with("spiral", .75, n, R, ["swirl", "ninja", "carryR"], each, [Color.WHITE, Color("5ac8ff"), Color("1a6aff")])
	R_ = 0.0
	if q.is_empty():
		_thanks(A)
		return
	var z: float = q.z * (1.0 + A.size())      # twice the hands, twice the ball
	var c = q.c
	var d: Vector3 = (c.mid() - own.mid()).normalized() if c else (own.aim_pos() - own.mid()).normalized()
	var p: Vector3 = n.global_position
	var t := 0.0
	var tk := 0.0
	var s0: float = n.scale.x
	while t < .38 and not own.dead:   # it grinds before it lets go, in your hand
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		own.cast_t = maxf(own.cast_t, .3)
		var s1: float = lerpf(s0, R * own.size * z * 1.9, minf(1.0, t / .38))
		p = _grip(s1)
		n.global_position = p + G.rv(.03)
		n.scale = Vector3.ONE * s1
		n.rotation.y += dt * 20
		for e in A:
			if is_instance_valid(e):
				e.help_ball = p
				e.help_r = s1 / own.size
		_hum("swirl", "swirl", 4, 1.5 + t * 2)
		if tk <= 0:
			tk = .05
			G.fx.streaks(p, "wind", 8, 15, .4, .25)
			_shake(.15 + t * .6, p)
			for e in foes(p, 1.0 + 1.6 * z):
				mag.strike(e, S("wind", 30 * z), 1, Vector3.ZERO, true)
				if not ghost:
					e.put("stag", .3)
	for e in A:
		if is_instance_valid(e):
			e.thrown(d)
	if A.size() > 0:
		_snd("boom_l", 3, 1.0)
		_ink(p, [[2, Color(.02, .10, .22), Color(.8, .95, 1), .06]])
	_hoop(p, d, .6, 8.0 * z, .5, Color("a8e4ff"), 14.0, .12)
	_hoop(p, d, .4, 5.0 * z, .4, Color.WHITE, 22.0, .09)
	_swell(n, p + d * .8, R * own.size * z * 1.9, 4.2 * z)
	G.fx.streaks(p, "water", int(26 * z), 24, .6, .4)
	G.fx.light(p, Color("7ad0ff"), 24 * z, 8, .35)
	_flash(Color(.7, .9, 1), .16 * z)
	Sfx.at("boom_m", p, 6, 1.1)
	_shake(.6 * z, p)
	ter.crater(p + d * 1.2, 4.0 * z, 1.6 * z)
	wor.hurt(p + d * 2 * z, 4.5 * z, 420 * z, "wind", d * 24)
	for e in foes(p + d, 1.2 + 3.4 * z):
		mag.strike(e, S("wind", 290 * z), 1, (d * 44 + Vector3(0, 10, 0)) * z)
		_twirl(e, d)


## a hand full of lightning, dragged along the ground until it meets somebody
func _sparrow(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(1.7, 1.9, 2.0)), Vector3.ZERO, b).scale = Vector3.ONE * .62
	_glow(Color("6ab0ff"), 1.7, 1.7, b).scale = Vector3.ONE * 3.0
	_glow(Color("3a6aff"), .7, 2.4, b).scale = Vector3.ONE * 6.5
	_mood(Color(.10, .16, .34), .5, 1.6)
	var K := {"k": 0.0, "g": Vector3.INF, "far": 9.0}
	var each := func(u: float, dt: float, go: bool) -> void:
		_hum("birds", "birds", 1.0 + float(go), .9 + u * .3)
		if go:
			_mood(Color(.10, .16, .34), .35, .4)
		var h: Vector3 = b.global_position
		var g: Vector3 = own.global_position + (h - own.global_position).slide(own.wn) if own.wn.y < .9 else ground(h)
		if go and own.air:
			K.g = Vector3.INF
		elif go:      # a burning line where the hand has been, and little sparks jumping out of it
			var L: float = 99.0 if K.g == Vector3.INF else g.distance_to(K.g)
			if L > .45:
				var up: Vector3 = own.wn
				if L < 6.0:
					var l: PackedVector3Array = G.fx.crook(K.g + up * .06, g + up * .06, .10)
					G.fx.arc([[l, 1.0, 0.0, 1.0]], .10, BOLT, 1.5, 0.0, .05)
					K.far += L
				G.fx.arc(G.fx.fork(g, g + (G.rv(1.0).slide(up) * 1.2 + up * randf_range(.3, 1.1)) * randf_range(.5, 1.1), 2, .3), .035, BOLT, .3, 0.0, .2)
				if up.y > .9:
					ter.daub(g, .9, 0, 1.0)
					if K.far > 1.6:
						K.far = 0.0
						ter.crater(g, .95, .22)
				K.g = g
		K.k -= dt
		if K.k <= 0:
			K.k = .045
			for i in 3:
				G.fx.arc(G.fx.fork(h, h + G.rv().normalized() * randf_range(.6, 1.2 + 1.6 * u), 3, .26), .05, BOLT, .14, 0.0, .12)
			G.fx.arc(G.fx.fork(h, g + _disc(.5 if go else 2.6), 3, .22), .05, BOLT, .15, 0.0, .1)
			G.fx.light(h, Color("a8c8ff"), 11, 5, .1)
			_shake(.05)
	var q: Dictionary = await _run_with("sparrow", .8, b, .20, ["clutch", "sparks"], each, [Color.WHITE, Color("9ab8ff"), Color("4a5aff")])
	if q.is_empty():
		return
	var z: float = q.z
	var c = q.c
	var d: Vector3 = (c.mid() - own.mid()).normalized() if c else (own.aim_pos() - own.mid()).normalized()
	await G.wait(.07)      # the arm goes out
	var p := _grip(.2)
	_snd("zaphit", 4, .8)
	_snd("storm", 1, 1.35)
	_snd("boom_m", -4, 1.5)
	_ink(p, [[2, Color(.02, .04, .14), Color(.75, .90, 1), .06]])
	_flash(Color(.8, .9, 1), .25)
	_shake(.7 * z, p)
	_hoop(p, d, .3, 6.0 * z, .35, Color("9ac8ff"), 10.0, .10)
	var dirs := []
	for i in 7:
		dirs.append(i * TAU / 7 + G.to(.3))
	if p.y - ground(p).y < 4.0:
		_roots(ground(p), dirs, 6, 3.4 * z, .07)
	for w in 7:   # it cracks outwards from the hand, over and over
		p = _grip(.2)
		b.global_position = p
		b.scale = Vector3.ONE * .20 * own.size * (2.2 - w * .25)
		own.cast_t = maxf(own.cast_t, .25)
		var ps := []
		for i in (9 if w < 4 else 5):
			ps.append_array(G.fx.fork(p, p + (G.rv(1.0) + d * .7).normalized() * randf_range(3.0, 9.5) * z, 4, .24))
		G.fx.arc(ps, .13 if w < 2 else .08, BOLT, .20, 0.0, .15)
		G.fx.light(p, Color("a8c8ff"), 26 * z, 9, .12)
		if w == 0:
			ter.crater(p + d * 1.4, 3.2 * z, 1.3 * z)
			wor.hurt(p + d * 1.6, 5.0 * z, 340 * z, "arcane", d * 14)      # (thunder would set the grass on fire)
			for e in foes(p + d, 1.4 + 3.4 * z):
				mag.strike(e, S("storm", 480 * z, .8, ["chain", "pierce"], "arcane"), 1, d * 12 + Vector3(0, 6, 0))
		else:
			for e in foes(p + d, 1.4 + 3.0 * z):
				mag.strike(e, S("storm", 45 * z, .8, [], "arcane"), 1, d * 2, true)
		await G.wait(.055)
	b.queue_free()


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
	var disc: MeshInstance3D = _ball(G.shader_mat("rasen", {"hot": Color.WHITE, "mid": Color(.55, .86, 1.0), "deep": Color(.12, .45, 1.0), "flat_": true, "body": .10, "core": 0.0, "rows": 9.0, "thick": 1.5, "speed": 1.2}), Vector3.ZERO, n)
	disc.scale = Vector3(2.7, .05, 2.7)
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
	G.fx.ring(o, R * 2, "wind", .8, .14)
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
## drawn fire: [the node, its materials]. Nothing like a star
func _blaze() -> Array:
	var n := Node3D.new()
	add_child(n)
	var ms := []
	for i in 2:
		var mt: ShaderMaterial = G.shader_mat("blaze", {"veil": float(i), "seed": randf() * 5.0})
		var m := _ball(mt, Vector3.ZERO, n)
		m.scale = Vector3.ONE * [1.0, 1.24][i]
		m.extra_cull_margin = 40
		ms.append(mt)
	return [n, ms]


## the breath between your lips and the ball: leaves along a, arrives at c, thin here and thick there
func _breath_tube(m: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, r0: float, r1: float) -> void:
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in 15:
		var u := i / 14.0
		var p := a.lerp(b, u).lerp(b.lerp(c, u), u)
		var d := (b - a).lerp(c - b, u).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT).normalized()
		rings.append([p, x, x.cross(d), lerpf(r0, r1, pow(u, 1.3)), u])
	for i in 14:
		for k in 12:
			for q in [[i, k], [i, k + 1], [i + 1, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var g: Array = rings[q[0]]
				var h: float = q[1] * TAU / 12.0
				var nn: Vector3 = (g[1] as Vector3) * cos(h) + (g[2] as Vector3) * sin(h)
				m.surface_set_normal(nn)
				m.surface_set_uv(Vector2(q[1] / 12.0, g[4]))
				m.surface_set_color(Color(g[3], 0, 0))
				m.surface_add_vertex((g[0] as Vector3) + nn * float(g[3]))
	m.surface_end()


## you keep breathing into it, and it swings after wherever you look like something heavy on a string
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
	var bz := _blaze()
	var n: Node3D = bz[0]
	n.set_meta("great", true)
	var im := ImmediateMesh.new()
	var bm: ShaderMaterial = G.shader_mat("breath", {})
	var tube: MeshInstance3D = G.fx.mi(im, bm)
	tube.global_transform = Transform3D.IDENTITY
	tube.extra_cull_margin = 60
	var t := 0.0
	var tk := 0.0
	var ck := 0.0
	var R := .2
	var d: Vector3 = own.facing()
	var v := Vector3.ZERO
	var p := Vector3.INF
	var o := Vector3.ZERO
	while not own.dead and t < 14.0 and (_held(H) or t < .28):
		await frame()
		var dt := minf(.05, mine())
		t += dt; tk -= dt; ck -= dt
		own.cast_k = "breathe"
		own.cast_n = .8
		own.cast_t = .4
		d = (own.aim_pos() - own.mid()).normalized()
		o = own.mid() + (Vector3(0, .5, 0) + d * .34) * own.size
		R = lerpf(R, 2.7, 1.0 - exp(-dt * 1.8))
		var far: float = (1.6 + R * 1.25) * own.size
		var want := o + d * far
		if p == Vector3.INF:
			p = want
		v += ((want - p) * 21.0 - v * 5.4) * dt      # it follows. It does not hurry
		p += v * dt
		var off := p - o
		if off.length() < R * 1.05 + .5:      # but never into your face
			p = o + off.normalized() * (R * 1.05 + .5)
		elif off.length() > far * 1.5:
			p = o + off.normalized() * far * 1.5
		p.y = maxf(p.y, ter.walk(p.x, p.z, p.y) + R * .8)
		n.global_position = p
		n.scale = Vector3.ONE * R * (1.0 + .04 * sin(t * 25))
		var drag := (-v * .055).limit_length(1.5) + (o - p).normalized() * .22
		for m in bz[1]:
			m.set_shader_parameter("tail", drag)
		_breath_tube(im, o, o + d * o.distance_to(p) * .62, p + (o - p).normalized() * R * .35, .09 * own.size, R * .52)
		bm.set_shader_parameter("len", o.distance_to(p))
		var u := R / 2.7
		_hum("breath", "fire_loop", lerpf(-4, 5, u), 1.25 - .35 * u)
		_mood(Color(.42, .14, .02), .4 * u, .4)
		_back_off(2.2 * u, .3, .5 * u)
		if tk <= 0:
			tk = .07
			G.fx.streaks(o, "fire", 3, 14 + R * 5, .5, .22, d)
			G.fx.burst(p + G.rv(R), "fire", 3, 3.0, .24, .7)
			G.fx.light(p, Color("ff9a3a"), 12 + R * 6, 4, .2)
			_shake(.05 * u)
		if ck <= 0:
			ck = .25
			for c in foes(p, R + .4):
				mag.strike(c, S("fire", 64), 1, d * 9 + Vector3(0, 4, 0), true)
	if _held(H):
		hold = {}
	if own.dead or p == Vector3.INF:
		n.queue_free()
		tube.queue_free()
		return
	own.cast_k = "breathe"
	own.cast_n = .5
	own.cast_t = .5
	_snd("whoosh_big", 6, .7)
	_snd("fire", 5, .5)
	var end := 4.2 + 1.3 * clampf(t / 2.0, 0, 1)
	var r0 := R
	d = (own.aim_pos() - p).normalized()
	v = d * maxf(8.0, v.dot(d))
	t = 0.0
	while t < 2.8:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var mt := _met(n, R, d, .9 * (.7 + .5 * R / 5.5), [Color(1.9, 1.6, .8), Color("ff9a3a")], dt)
		if mt == 1:
			t = maxf(.35, t) - dt
			continue
		if mt == 2:
			n.queue_free()
			if is_instance_valid(tube):
				tube.queue_free()
			return
		if met_to != Vector3.INF:
			d = (met_to - n.global_position).normalized()
			v = d * maxf(27.0, v.length())
		R = lerpf(R, end, 1.0 - exp(-dt * 4.0))
		v = v.lerp(d * 27.0, 1.0 - exp(-dt * 6.0))
		p = n.global_position + v * dt
		if t < .34:      # the string lets go of your mouth and is swallowed
			_breath_tube(im, o.lerp(p, t / .34), o.lerp(p, .5 + t), p - d * R * .3, .10, r0 * .42 * (1.0 - t / .34) + .05)
			bm.set_shader_parameter("gone", t * 1.6)
		elif is_instance_valid(tube):
			tube.queue_free()
		if _wall(p, d, R):
			_breach(p, d, R)
			break
		p.y = maxf(p.y, ter.walk(p.x, p.z, p.y) + R * .55)   # over grass and pebbles it rolls
		n.global_position = p
		n.scale = Vector3.ONE * R * (1.0 + .04 * sin(t * 25))
		for m in bz[1]:
			m.set_shader_parameter("tail", -v * .042)
		Sfx.hum("ball%d" % n.get_instance_id(), "fire_loop", 5, .75, p)
		if tk <= 0:
			tk = .06
			var g := ground(p)
			G.fx.burst(p - d * R + G.rv(R * .5), "fire", 5, 4.0, .4, .8)
			G.fx.light(p, Color("ff9a3a"), 28, 6, .2)
			if p.y - g.y < R:
				ter.daub(g, R * 1.1, 0, 1.0)
				ter.crater(g, R * .8, .35, .1)
				if randf() < .3:
					G.fx.decal(g, R, 5, "fire", 4)
			wor.hurt(p, R + .5, 120, "fire", d * 8)
			for c in foes(p, R + .6):
				mag.strike(c, S("fire", 64), 1, d * 13 + Vector3(0, 5, 0), true)
	if is_instance_valid(tube):
		tube.queue_free()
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
## a guardian of light stands round you, sword in hand. It swings by itself at whoever comes close, and whenever you tell it to.
## Keep telling it, and it draws a bow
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
	var k = load("res://scripts/guardian.gd").new(m)
	var fire := _flame_m([hot, c, c.darkened(.45)])   # it burns at the hem
	var lit: ShaderMaterial = G.shader_mat("spirit", {"col": c.lightened(.2), "hot": hot * 1.1, "foot": -99.0})
	lit.render_priority = -1      # seen through its owner
	var blade: MeshInstance3D = G.fx.mi(G.fx.sphere(), lit)
	blade.extra_cull_margin = 8
	var bow: MeshInstance3D = G.fx.mi(_bow_mesh(), lit)
	bow.extra_cull_margin = 8
	var line := ImmediateMesh.new()
	var cord: MeshInstance3D = G.fx.mi(line, _plain(hot))
	cord.global_transform = Transform3D.IDENTITY
	cord.extra_cull_margin = 20
	var arrow := _shaft(c, hot)
	const Z := 1.55
	var t := 0.0
	var sw := 9.0       # since the last swing
	var kind := 0
	var hit := true
	var down := 0.0     # how long you have been pressing
	var was := false
	var draw := 0.0     # how far the string is back
	var held := 0.0
	var told := false
	var ry: float = own.yaw + PI
	var bob := Vector3.ZERO
	var bd := Vector3.UP
	while is_instance_valid(own) and own.has_state("susanoo") and not own.dead:
		await frame()
		var dt := tick()
		if not is_instance_valid(own):
			break
		t += dt; sw += dt
		_back_off(8.5, .4, 0.0, 2.6)      # far enough to see past it
		var ask := false
		var pulling := false
		if ghost:
			pulling = own.has_state("sus_bow")
			ask = own.has_state("sus_cut") and sw > .6
		else:
			var on: bool = own.gas2 or G.ui.open == "" and not G.ui.typing and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
			down = down + dt if on else 0.0
			ask = on and not was and sw > .55      # one press, one swing
			was = on
			pulling = down > .30
			if pulling:
				own.states["sus_bow"] = G.now + .12
				own.states["susanoo"] = maxf(own.states.get("susanoo", 0.0), G.now + .7)      # nobody leaves with an arrow on the string
		if draw <= 0 and not pulling and not ask and not ghost and sw > 1.15 and t > .7 and mag.nearest(own.mid() + own.facing() * 5.0, 6.5) != null:
			ask = true
		if ask and draw <= 0 and t > .4:
			sw = 0.0
			hit = false
			kind = (kind + 1) % 3
			Sfx.at("whoosh_big", own.mid(), 5, .6)
			if not ghost:
				own.states["sus_cut"] = G.now + .15
		if sw < .7 or draw > 0:      # you turn with it
			own.cast_k = "drawn" if draw > 0 else "sweep"
			own.cast_n = .7
			own.cast_t = maxf(own.cast_t, .12 if draw > 0 else .7 - sw)
		var busy := sw < .8 or draw > 0
		var f: Vector3 = own.facing()
		var want: float = own.yaw + PI if busy or own.face_y == INF else own.face_y
		ry = lerp_angle(ry, want, 1.0 - exp(-dt * (14.0 if busy else 5.0)))
		bob = bob.lerp(-own.vel.limit_length(20) * .045, 1.0 - exp(-dt * 5.0))      # it comes along a little late
		var up := smoothstep(0, .6, t) * (1.0 - smoothstep(0, .5, .5 - minf(.5, float(own.states.get("susanoo", 0.0)) - G.now)))
		mat.set_shader_parameter("amt", up * .82)
		n.global_position = own.global_position - Vector3(sin(ry), 0, cos(ry)) * .6 + Vector3(0, -1.0 + up * .1 + sin(t * 1.5) * .11, 0) + bob
		n.rotation.y = ry
		n.scale = Vector3.ONE * Z * (.7 + .3 * up)
		fire.global_position = own.global_position - Vector3(0, .3, 0)
		fire.scale = Vector3(2.0, 1.1 + .08 * sin(t * 3.1), 2.0) * maxf(.05, up)
		var inv := Basis(Vector3.UP, -ry)
		var pt: float = asin(clampf((own.aim_pos() - own.mid()).normalized().y, -1, 1))
		var r: Dictionary = k.rest_pose(inv * own.vel, Vector3(wrapf(own.yaw + PI - ry, -PI, PI), sin(pt), 0))
		# ---- the bow
		if pulling and sw > .5 and t > .5:
			held += dt
			draw = minf(1.0, draw + dt / 1.5)
			_hum("bow", "charge", lerpf(-10, 1, draw), .55 + .5 * draw)
		elif draw > 0:
			if draw > .12:
				_loose(arrow, k.left(), draw, c, hot)
				arrow = _shaft(c, hot)
			draw = 0.0
			held = 0.0
			told = false
			sw = .55
			kind = 1
		var at_: Vector3 = k.left()
		var d: Vector3 = (own.aim_pos() - at_).normalized()
		if draw > 0:
			var e := smoothstep(0, 1, draw)
			k.put(k.bow_pose((inv * d).normalized(), e), dt, 13.0)
			if draw >= 1.0 and not told:
				told = true
				_full(at_, c)
			if randf() < .5:
				_glints(arrow, 1.0 + 2.0 * draw, 2, Color(c.r + .6, c.g + .6, c.b + .6), .25, .02)
				G.fx.light(at_, c, 10 + 8 * draw, 4, .12)
			_shake(.05 * draw)
		else:
			k.put(k.swing_pose(kind, sw, r) if sw < 1.05 else r, dt, 26.0 if sw < .62 else 9.0)
		var grow := smoothstep(0, .18, draw)
		bow.visible = grow > .01
		cord.visible = bow.visible
		arrow.visible = bow.visible
		if bow.visible:
			at_ = k.left()
			var side := d.cross(Vector3.UP.rotated(d, .75)).normalized()      # a little askew, or from behind you would never see it
			var bb := Basis(side, side.cross(d), -d).orthonormalized()
			bow.global_transform = Transform3D(bb * Basis.from_scale(Vector3.ONE * grow * 1.15), at_)
			var nock: Vector3 = at_ - d * lerpf(.5, 3.3, draw)
			var tip1: Vector3 = bow.global_transform * Vector3(0, 3.3, 1.15)
			var tip2: Vector3 = bow.global_transform * Vector3(0, -3.3, 1.15)
			line.clear_surfaces()
			line.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			for s in [tip1, tip2]:
				for a in [side * .03, d * .03]:
					for v in [s - a, s + a, nock - a, nock - a, s + a, nock + a]:
						line.surface_add_vertex(v)
			line.surface_end()
			arrow.global_transform = Transform3D(bb * Basis.from_scale(Vector3(.6 + .5 * draw, .6 + .5 * draw, grow)), nock + d * 2.9)
		# ---- the sword
		var h: Vector3 = k.hand()
		var cut_u := smoothstep(.10, .30, sw) * (1.0 - smoothstep(.62, 1.0, sw))
		bd = bd.slerp(((Vector3(0, 1, 0) + f * .30 + Vector3(sin(t * .9) * .12, 0, 0)).normalized()).slerp((k.along() + Vector3(0, .12, 0)).normalized(), cut_u).normalized(), 1.0 - exp(-dt * 22.0)).normalized()
		blade.visible = draw <= 0
		blade.global_position = h + bd * 3.4
		blade.look_at(h + bd * 9.0, Vector3.UP if absf(bd.y) < .98 else Vector3.RIGHT)
		blade.scale = Vector3(.10, .42, 3.8) * maxf(.05, up)
		if not hit and sw > .37:
			hit = true
			var p: Vector3 = own.mid() + f * 5.0
			var rt := _right(f)
			_cut(p, (rt * .5 + Vector3(0, -1.0, 0)).normalized() if kind == 0 else (rt + Vector3(0, .10 if kind == 1 else -.16, 0)).normalized(), 15, .22, .3, c)
			_shake(.35, p)
			Sfx.at("slash", p, 6, .5)
			var g := ground(p)
			if kind == 0:
				ter.carve([ground(g - f * 4), g, ground(g + f * 5)], .8, 1.8)
			else:
				ter.carve([ground(g + rt * 6 - f * 2), ground(g + f * 1.5), ground(g - rt * 6 - f * 2)], .6, .9)
			wor.hurt(p, 4.5, 260, "metal", f * 14)
			for q in foes(p, 6.0):
				mag.strike(q, S("metal", 130, 1, [], "arcane"), 1, f * 18 + Vector3(0, 8, 0))
	G.fx.puffs(n.global_position + Vector3(0, 3, 0), 3.0, "arcane", 14, .8, c.darkened(.4))
	for q in [n, fire, blade, bow, cord, arrow]:
		if is_instance_valid(q):
			q.queue_free()


## two limbs that curl away at the ends, one unit = a metre, grip in the middle, string side +z
func _bow_mesh() -> Mesh:
	if G.fx.meshes.has("bigbow"):
		return G.fx.meshes["bigbow"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 28
	for i in N + 1:
		var u := i / float(N) * 2.0 - 1.0
		var a := absf(u)
		var p := Vector3(0, u * 3.3, 1.15 * pow(a, 1.6) - .35 * sin(a * PI))
		var r := lerpf(.17, .035, pow(a, 1.2)) + .10 * exp(-pow((a - .32) / .10, 2.0))
		for j in 9:
			var h := j * TAU / 8.0
			var nn := Vector3(cos(h) * .7, 0, sin(h))
			st.set_normal(nn.normalized())
			st.set_uv(Vector2(j / 8.0, i / float(N)))
			st.add_vertex(p + nn * r)
	for i in N:
		for j in 8:
			var q := i * 9 + j
			for z in [q, q + 1, q + 9, q + 1, q + 10, q + 9]:
				st.add_index(z)
	G.fx.meshes["bigbow"] = st.commit()
	return G.fx.meshes["bigbow"]


## an arrow the length of a cart. It points along -z
func _shaft(c: Color, hot: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.visible = false
	var body := _ball(_plain(hot), Vector3.ZERO, n)
	body.scale = Vector3(.055, .055, 2.9)
	var tip := _ball(_plain(hot * 1.1), Vector3(0, 0, -2.7), n)
	tip.scale = Vector3(.05, .24, .62)
	var tip2 := _ball(_plain(hot * 1.1), Vector3(0, 0, -2.7), n)
	tip2.scale = Vector3(.24, .05, .62)
	for i in 3:
		var w := _ball(_plain(c.lightened(.3)), Vector3(0, 0, 2.4), n)
		w.scale = Vector3(.02, .30, .55)
		w.rotation.z = i * PI / 3
	_glow(c, 1.2, 1.7, n).scale = Vector3(.9, .9, 3.6)
	return n


## and there it goes
func _loose(arrow: Node3D, o: Vector3, z: float, c: Color, hot: Color) -> void:
	var d: Vector3 = (own.aim_pos() - o).normalized()
	_snd("whoosh_big", 7, 1.2)
	_snd("ray", 2, 1.4)
	_snd("boom_s", 2, 1.5)
	_shake(.3 + .5 * z)
	_flash(c.lightened(.4), .15 * z)
	_hoop(o + d * 2, d, .5, 6.0 * z + 1.0, .4, c.lightened(.3), 16.0, .10)
	var tr = G.fx.trail(arrow, "arcane", .5 + .5 * z, 26, .30, true, [hot, c.lightened(.25), c])
	arrow.visible = true
	var p := o
	var t := 0.0
	var hit := []
	var far := 0.0
	var e := Vector3.INF
	while t < 3.0 and e == Vector3.INF:
		await frame()
		var dt := minf(.05, tick())
		t += dt
		var q := p + d * dt * (120.0 + 130.0 * z)
		var w = ter.ray(p, d, p.distance_to(q) + .5)
		var stop := q
		if w != null and w is Vector3 and (w as Vector3).distance_to(p) < p.distance_to(q) and ter.open(q) < .5:
			stop = w
			e = w
		var L := p.distance_to(stop)
		for u in range(0, int(L / 2.5) + 1):      # nothing it passes is spared
			var s := p + d * minf(L, u * 2.5)
			if far + u * 2.5 > 6.0 and e == Vector3.INF and wor.push_out(s, .3).distance_to(s) > .5:
				e = s
			for x in foes(s, 1.9):
				if not hit.has(x):
					hit.append(x)
					mag.strike(x, S("arcane", 130 + 330 * z, 1, ["pierce"], "light"), 1, d * 30 + Vector3(0, 7, 0))
			if e != Vector3.INF:
				break
		var hw := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, stop, 1))
		if hw and far > 4.0 and e == Vector3.INF:
			e = hw.position
		far += L
		p = stop if e == Vector3.INF else e
		arrow.global_position = p
		arrow.global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT) * Basis.from_scale(Vector3(1.1, 1.1, 1.25))
	if is_instance_valid(tr):
		tr.dead = true
	arrow.queue_free()
	if e == Vector3.INF:
		return
	var R := 3.0 + 5.0 * z
	_flash(c.lightened(.4), .12)
	Sfx.at("boom_l", e, 5, 1.15)
	_shake(.8 * z, e)
	_hoop(e - d, -d, .6, R * 1.5, .5, c.lightened(.3), 8.0, .12)
	var burst := _ball(G.shader_mat("spirit", {"col": c, "hot": hot, "foot": -99.0}), e)
	burst.scale = Vector3.ONE * .5
	var tw := burst.create_tween()
	tw.tween_property(burst, "scale", Vector3.ONE * R, .22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_method(func(v): (burst.material_override as ShaderMaterial).set_shader_parameter("amt", v), 1.0, 0.0, .5)
	tw.tween_callback(burst.queue_free)
	G.fx.streaks(e, "arcane", 30, 26, .6, .5)
	G.fx.dust(e, R * .6)
	if ter.open(e + d * 2.0) < 0.0 and d.y > -.5:
		ter.bore(e, e + d * (4.0 + 8.0 * z), R * .5, R * .35)
	else:
		ter.crater(e, R, R * .45)
	wor.hurt(e, R, 200 + 420 * z, "arcane", d * 22)
	for x in foes(e, R):
		mag.strike(x, S("arcane", 90 + 260 * z, 1, [], "light"), clampf(1.2 - x.mid().distance_to(e) / (R * 1.4), .4, 1), (x.mid() - e).normalized() * 18 + Vector3(0, 9, 0))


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
## a black ball goes up and the country follows it, for as long as you hold on
func _moonmake(_f: Vector3, aim: Vector3) -> void:
	if not _keep_hold("moonmake"):
		return
	var H := hold
	var g0 := ground(aim)
	_mood(Color(.12, .08, .16), .8, 1.2)
	_snd("void", 4, .5)
	var core := Node3D.new()
	add_child(core)
	core.global_position = own.mid() + Vector3(0, 1, 0)
	var heart := _ball(_plain(Color(.02, .01, .04)), Vector3.ZERO, core)
	heart.scale = Vector3.ONE * .5
	var halo := _glow(Color("a06aff"), 1.0, 2.0, core)
	halo.scale = Vector3.ONE * 1.3
	var inside := _ball(G.shader_mat("toon_both", {"tint": Color("6e665e"), "rim": .15}), Vector3.ZERO, core)      # packed earth, under the stones. From inside as well: it closes behind whoever is drawn in
	inside.scale = Vector3.ONE * .01
	inside.extra_cull_margin = 200
	const MANY := 2100
	var mm := []
	for i in 3:
		var q := MultiMesh.new()
		q.transform_format = MultiMesh.TRANSFORM_3D
		q.mesh = G.mesh("rock_%d" % i)
		q.instance_count = MANY / 3
		q.visible_instance_count = 0
		var mn := MultiMeshInstance3D.new()
		mn.multimesh = q
		mn.custom_aabb = AABB(Vector3.ONE * -260, Vector3.ONE * 520)
		core.add_child(mn)
		mm.append(q)
	var t := 0.0
	var a: Vector3 = core.global_position
	var rise := 0.0
	var fl: Dictionary = mag.field(a, 40, 70, 0, 14, 90.0)
	var dirs := PackedVector3Array()      # where each stone sits, in directions
	var turn_ := []                       # and which way up
	var from := {}                        # the ones still on their way: where from, and since when
	var R := .6
	var due_ := 0.0
	var dk := 0.0
	var ck := 0.0
	var at_k := 0
	var top := g0 + Vector3(0, 20, 0)
	while not own.dead and (_held(H) or t < 2.6):
		await frame()
		var dt := minf(.05, tick())
		t += dt; dk -= dt; ck -= dt
		own.cast_k = "pray"
		own.cast_n = .8
		own.cast_t = .4
		rise = minf(1.0, rise + dt / .8)
		R = .6 + maxf(0.0, t - .7) * 2.7 + maxf(0.0, t - 3.0) * maxf(0.0, t - 3.0) * .055      # slowly, then not slowly at all
		top = g0 + Vector3(0, 17.0 + R * 1.45, 0)
		core.global_position = a.lerp(top, smoothstep(0, 1, rise))
		core.rotation.y += dt * .3 / (1.0 + R * .05)
		fl.p = core.global_position
		fl.r = 30.0 + R * 2.0
		_back_off(7.0 + R * 1.35, .5, 0.0, 2.0 + R * .12)
		_mood(Color(.12, .08, .16), .8, .5)
		_hum("moon", "charge", minf(3.0, -8.0 + R * .5), maxf(.35, .9 - R * .012))
		_shake(minf(.4, .14 + R * .006), g0)
		inside.scale = Vector3.ONE * maxf(.01, R * .90 * smoothstep(1.2, 2.6, t))
		heart.visible = t < 2.6
		halo.scale = Vector3.ONE * (1.3 + R * 1.25)
		(halo.material_override as ShaderMaterial).set_shader_parameter("amt", 1.0 - .85 * smoothstep(1.0, 3.2, t))
		var w := 1.0 + R * .062                                  # how big the stones are
		var need := mini(MANY, int(30.0 + 7.4 * R * R / (w * w)))
		while rise > .5 and dirs.size() < need and from.size() < 160:
			var i := dirs.size()
			var y := 1.0 - 2.0 * fposmod(i * .7548776662 + .31, 1.0)      # spread evenly, however many there are
			var h := TAU * fposmod(i * .5698402910, 1.0)
			dirs.append(Vector3(sqrt(1.0 - y * y) * cos(h), y, sqrt(1.0 - y * y) * sin(h)))
			turn_.append(Basis.from_euler(Vector3(i * 1.3, i * 2.1, i * .7)) * Basis.from_scale(Vector3.ONE * (.8 + .5 * fposmod(i * .618, 1.0))))
			from[i] = [ground(g0 + _disc(14.0 + R * 1.1)), t]
			mm[i % 3].visible_instance_count = i / 3 + 1
			if from.size() > 60 and t < 1.6:
				break
		var inv := core.global_transform.affine_inverse()
		for i in from.keys():
			var u := clampf((t - float(from[i][1])) / .85, 0, 1)
			var p1: Vector3 = dirs[i] * R * .95
			var p := (inv * (from[i][0] as Vector3)).lerp(p1, u * u * (3 - 2 * u))
			mm[i % 3].set_instance_transform(i / 3, Transform3D((turn_[i] as Basis).scaled(Vector3.ONE * w).rotated(Vector3.UP, (1.0 - u) * 5.0), p))
			if u >= 1.0:
				from.erase(i)
		for k in mini(260, dirs.size()):      # the rest move out a few at a time
			at_k = (at_k + 1) % dirs.size()
			if not from.has(at_k):
				mm[at_k % 3].set_instance_transform(at_k / 3, Transform3D((turn_[at_k] as Basis).scaled(Vector3.ONE * w), dirs[at_k] * R * .95))
		if ck <= 0 and rise > .5:      # and the land it came from has gone
			ck = .16
			var q := ground(g0 + _disc(10.0 + R * .95))
			ter.crater(q, 3.6 + R * .10, .9 + R * .035, .25)
			G.fx.dust(q, 2.2 + R * .06)
			Sfx.at("rubble", q, 2, .6)
			wor.scatter("p_stone0", q + Vector3(0, 1, 0), 2, 4, Vector3(0, 16 + R * .3, 0), 1.0 + R * .03, Color("9a8a78"))
		if dk <= 0:
			dk = .25
			wor.hit_builds(g0 + Vector3(0, 2, 0), 12 + R, 120, Vector3(0, 12, 0))
			wor.hurt(g0, 10 + R, 120, "void", Vector3(0, 14, 0))
			for c in foes(g0 + Vector3(0, 8, 0), 20 + R * 1.2):
				mag.strike(c, S("void", 14), 1, (top - c.mid()).normalized() * 17, true)
				if not ghost:
					c.put("float", .5)
			for i in 3:
				_mote(core, G.rv().normalized() * (R + 9), "earth", .7, .3 + R * .02)
	if _held(H):
		hold = {}
	fl.until = 0
	for i in dirs.size():      # everybody in their places
		mm[i % 3].set_instance_transform(i / 3, Transform3D((turn_[i] as Basis).scaled(Vector3.ONE * (1.0 + R * .062)), dirs[i] * R * .95))
	inside.scale = Vector3.ONE * R * .92
	_snd("rubble", 6, .4)
	_snd("time", -2, .6)
	own.cast_k = "palm"
	own.cast_n = .7
	own.cast_t = .7
	halo.queue_free()
	await G.wait(.3)
	var v := 4.0
	var z := R / 8.0
	while core.global_position.y > ground(g0).y + R * .35:   # and then it is just a very big rock
		await frame()
		var dt := minf(.05, tick())
		var mt := _borne(core.global_position, Vector3.DOWN, R, .9 + minf(.5, R * .012), [Color(1.6, 1.4, 1.2), Color("c8a888")], dt)
		if mt == 1:      # somebody is holding it up
			core.global_position = held_at
			v = 6.0
			_back_off(7.0 + R * 1.2, 1.6, 0.0, 2.0)
			continue
		if mt == 2:
			_smashed(core.global_position, R, Vector3.UP, Color("7e746a"))
			core.queue_free()
			return
		v += dt * (46.0 + R)
		core.global_position.y -= v * dt
		core.rotation.x += dt * .25 / sqrt(z)
		_back_off(7.0 + R * 1.2, 1.6, 0.0, 2.0)
		for c in foes(core.global_position, R + 1):
			mag.strike(c, S("earth", 120), 1, Vector3(0, -8, 0), true)
	var p := ground(g0)
	core.queue_free()
	_ink(p, [[2, Color(.08, .04, .02), Color(1, .86, .6), .09]])
	_snd("nuke", minf(6.0, z), .8 / pow(z, .15))
	_shake(1.0, p)
	G.fx.ripple = .01
	G.fx.boom(p + Vector3(0, 2, 0), 8 * pow(z, .8), "earth")
	G.fx.ring(p, 40 * z, "earth", 1.1 + z * .15, .14)
	ter.crater(p, 15 * z, 7 * pow(z, .8), .3)
	wor.hurt(p, 18 * z, 700 * z, "earth")
	for i in 3:
		wor.scatter("p_stone0", p + Vector3(0, 3, 0) + _disc(R * .7), 26, 18 + 8 * i + R * .5, Vector3(0, 14 + R * .4, 0), 1.7 + R * .07, Color("9a8a78"))
	for i in 14:
		var h := i * TAU / 14
		G.fx.puffs(ground(p + Vector3(cos(h), 0, sin(h)) * 14 * z) + Vector3(0, 1.5 * z, 0), 4.5 * z, "earth", 6, 2.2 + z * .3, Color(.55, .48, .40), .5, .0)
	for c in foes(p, 20 * z):
		mag.strike(c, S("earth", 620 * maxf(1.0, pow(z, .7))), clampf(1.2 - c.global_position.distance_to(p) / (26 * z), .3, 1), (c.global_position - p).normalized() * 26 + Vector3(0, 16, 0))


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
			wor.hurt(p, 5.5, 130, "void", G.rv(4))
			if not aloft(p, 12.0):
				ter.crater(ground(p), 5.0, .5, .04)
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
	own.push_t = -9.0      # stand still behind it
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
	var at_ := func() -> Vector3: return (_hand_of("R") + _hand_of("L")) * .5 + own.facing() * .10 * own.size      # between the palms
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
	var ld := Vector3.ZERO
	while t < life and not own.dead:
		await frame()
		t += tick(); tk -= tick()
		own.cast_k = "pierce"
		own.cast_n = .56
		own.cast_t = .4
		var o: Vector3 = at_.call()
		var d: Vector3 = (own.aim_pos() - o).normalized()
		var e: Vector3 = ter.ray(o, d, 170.0, false)
		var L := o.distance_to(e)
		n.global_position = (o + e) * .5
		n.look_at(e, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
		var w := (.04 + z * .04) * (1.0 - smoothstep(life - .12, life, t))
		m1.scale = Vector3(w, w, L)
		m2.scale = Vector3(w * 2.0, w * 2.0, L)
		if tk <= 0:
			tk = .05
			G.fx.burst(e, "blood", 9, 9, .22, .4)
			G.fx.streaks(o, "blood", 3, 18, .2, .2, d)
			_draw_line(o, ld, d, last, e, 420, .25, 1.4, S("blood", 34 + 30 * z, 1, ["pierce"]))
			last = e
			ld = d
	n.queue_free()


## a thin beam from o that has moved from one direction to another since last time: everything in between is cut, all along it,
## and it leaves a line on the ground however fast it is swept
func _draw_line(o: Vector3, d0: Vector3, d1: Vector3, e0: Vector3, e1: Vector3, dmg: float, wide: float, deep: float, s: Dictionary) -> void:
	var n := 1
	if d0 != Vector3.ZERO:
		n = clampi(int(ceil(maxf(d0.angle_to(d1) * 60.0, e0.distance_to(e1)) / 2.5)), 1, 26)
	var turn := d1 - d0 if d0 != Vector3.ZERO else Vector3.ZERO
	var nn := d1.cross(turn).normalized() if turn.length() > .004 else _right(d1).cross(d1)
	var line := []
	if e0 != Vector3.INF and ter.h(e0.x, e0.z) > e0.y - 1.0:
		line.append(ground(e0))
	var hit := {}
	for i in n:
		var d := d1 if i == n - 1 else d0.slerp(d1, (i + 1.0) / n)
		var e: Vector3 = e1 if i == n - 1 else ter.ray(o, d, 170.0, false)
		wor.rake(o, e, .15, wor.halves.plane(e, nn), dmg, d * 3)
		for c in foes((o + e) * .5, o.distance_to(e) * .5 + 2):
			if not hit.has(c) and Geometry3D.get_closest_point_to_segment(c.mid(), o, e).distance_to(c.mid()) < .45 + c.rad:
				hit[c] = true
				mag.strike(c, s, 1, d * 6, true)
				G.fx.burst(c.mid(), s.el, 10, 8, .24, .4)
		if ter.h(e.x, e.z) > e.y - 1.0:
			var g := ground(e)
			if line.size() > 0 and line[-1].distance_to(g) > 9.0:      # over an edge: the line goes on further away
				if line.size() > 1:
					ter.carve(line, wide, deep)
				line = []
			line.append(g)
	if line.size() > 1:
		ter.carve(line, wide, deep)
	wor.swipe(wor.halves.plane(e1, nn), e1, 1.6, dmg, d1 * 3, true)


## a clap, and the two of you have changed places
func _clap(_f: Vector3, aim: Vector3) -> void:
	own.cast_k = "clap"
	own.cast_n = .5
	own.cast_t = .5
	_snd("slap", 5, 1.0)
	_snd("zip", -6, .7)
	var h: Vector3 = own.mid() + own.facing() * .6
	_hoop(h, own.facing(), .1, 1.8, .22, Color(1, .95, .8), 0.0, .3)
	var c = _hot()      # exactly whoever you are looking at, if anybody
	if c == null:
		c = mag.mark(aim, 7.0)
	if c == null:
		c = mag.mark(own.mid() + (aim - own.mid()).normalized() * 16.0, 14.0)
	if c == null:
		_toast("Nobody there to change places with", Color("ffd0a0"))
		return
	_swap(c)


func _swap(c, dmg := 20.0, el := "arcane", ax := Vector3.ZERO) -> void:
	var a := pp()
	var b: Vector3 = c.global_position
	for q in [a, b]:
		for i in 7:
			var y: Vector3 = q + Vector3(G.to(.5), .2 + i * .25, G.to(.5))
			_beamlet(y - Vector3(.6, 0, 0), y + Vector3(.6, 0, 0), .03, [Color(1.8, 1.7, 1.4), Color("ffd07a")], .16)
		G.fx.dome(q + Vector3(0, .9, 0), 1.7, Color("ffe0a0"), .2)
	if not ghost:
		_put_at(c, a)
		if ax != Vector3.ZERO:
			wor.edge = wor.halves.plane(a + Vector3(0, .9, 0), ax)
		mag.strike(c, S(el, dmg, 1, [], "arcane" if el != "arcane" else ""), 1, Vector3.ZERO)      # in one go: a second blow right after it would be shrugged off
		wor.edge = null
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
			G.net.tell_to(c.n.id, "kin", ["warp", p, true])
	else:
		c.global_position = p + Vector3(0, .1, 0)
		if "vel" in c:
			c.vel = Vector3.ZERO
