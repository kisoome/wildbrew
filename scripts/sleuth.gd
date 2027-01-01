extends "res://scripts/hands.gd"
## A detective with horns, a large book that was due back a long time ago, and no patience with doors.
const SAP := [Color(1.9, .9, 1.7), Color("d8408a"), Color("5a1a78")]      # what the book takes out of people
const BRASS := Color("ffca6a")


## whoever is hit properly stands there for a moment and sees stars
func _daze(c, secs: float) -> void:
	c.put("stag", secs)
	if c is RefCounted:      # somebody you know
		c.put("root", minf(1.2, secs))
	_stars(c, secs)


func _stars(c, secs: float) -> void:
	var l := []
	for i in 4:
		var s := _glow(BRASS, 1.9, 1.6)
		s.scale = Vector3.ONE * .30
		l.append(s)
	var t := 0.0
	while t < secs and is_instance_valid(c) and not c.dead:
		await frame()
		t += mine()
		if not is_instance_valid(c):
			break
		for i in 4:
			var a := t * 6.5 + i * TAU / 4
			var w: float = .30 + c.rad * .7
			l[i].global_position = c.mid() + Vector3(cos(a) * w, .55 + c.rad * 1.1 + sin(a * 2.0) * .05, sin(a) * w)
	for s in l:
		s.queue_free()


## is there something in the way that does not give? A house, a rock face, a tree
func _stopped(p: Vector3, d: Vector3, n: float) -> bool:
	if not is_inside_tree():
		return false
	var q := PhysicsRayQueryParameters3D.create(p, p + d * n, 1)
	var o: Dictionary = own.get_world_3d().direct_space_state.intersect_ray(q)
	if not o.is_empty() and absf(o.normal.y) < .6:
		return true
	if ter.walk(p.x + d.x * n, p.z + d.z * n, p.y) > p.y + .9:
		return true
	for e in wor.near(p + d * n * .7, .8):
		if e.has("solid") or wor.WIDE.has(e.k) or str(e.k).begins_with("tree"):
			return true
	return false


# ------------------------------------------------------------ the book
func _overdue(_f: Vector3, _a: Vector3) -> void:
	if copy:
		return
	const R := 8.0
	const LONG := 4.0
	var b := Node3D.new()
	add_child(b)
	var m: Node3D = G.model("opentome")
	b.add_child(m)
	var gl := _glow(SAP[1], .35, 2.2, b)
	gl.scale = Vector3.ONE * 1.5
	gl.position.y = .18
	var s1 := _seal(R, SAP, .35)
	var s2 := _seal(R * .42, SAP, -.8, 5.0)
	_snd("page", 5, .7)
	_snd("shadow", 0, .8)
	_mood(Color(.34, .08, .30), .22, LONG)
	_back_off(1.6, LONG)
	var t := 0.0
	var tk := 0.0
	var leaf := 0.0
	var at := b.global_position
	while t < LONG and not own.dead:
		await frame()
		var dt := mine()
		t += dt; tk -= dt; leaf -= dt
		var u := smoothstep(0.0, .35, t) * (1.0 - smoothstep(LONG - .4, LONG, t))
		own.cast_k = "read"
		own.cast_n = .56
		own.cast_t = .34
		at = _hand_of("L") + Vector3(0, .20 + sin(t * 3.0) * .03, 0) * own.size + own.facing() * .10
		b.global_position = at
		var fc: Vector3 = own.facing()
		b.rotation = Vector3(.45, atan2(-fc.x, -fc.z), sin(t * 2.2) * .05)
		b.scale = Vector3.ONE * maxf(.01, .62 * u) * own.size
		var g := ground(pp()) + Vector3(0, .12, 0)
		_face(s1, g, Vector3.UP, R * (.6 + .4 * u))
		_face(s2, g + Vector3(0, .05, 0), Vector3.UP, R * .42 * u)
		s1.material_override.set_shader_parameter("amt", .45 * u)
		s2.material_override.set_shader_parameter("amt", .40 * u)
		_hum("sap", "swirl", lerpf(-22.0, -7.0, u), .62 + .05 * sin(t * 5.0))
		if leaf <= 0:
			leaf = .55
			_snd("page", -6, randf_range(.9, 1.2))
		if tk <= 0:
			tk += .25
			var had: float = mag.dealt
			var l := foes(own.mid(), R)
			for c in l:
				mag.strike(c, S("shadow", 10), 1, (own.mid() - c.mid()).normalized() * 1.2, true)
				_sap(c, b)
				_sap(c, b)
			if l.size() > 0:
				_snd("gulp", -12, randf_range(.7, .9))
				own.heal((mag.dealt - had) * .7, false)
				if not ghost:
					G.fx.burst(own.mid(), "blood", 3, 1.6, .16, .4)
	if not own.dead:
		_snd("page", 4, .5)
		Sfx.at("slap", at, 2, .6)      # shut
		_hoop(at, Vector3.UP, .2, 2.2, .35, SAP[1], 0.0, .14)
	for q in [b, s1, s2]:
		q.queue_free()


## one sip: a round thread out of them, in a bow, and into the pages
func _sap(c, b: Node3D) -> void:
	var a: Vector3 = c.mid() + G.rv() * .25
	var side := (b.global_position - a).cross(Vector3.UP).normalized() * randf_range(-1.6, 1.6) + Vector3(0, randf_range(.4, 1.5), 0)
	var n := Node3D.new()
	add_child(n)
	n.global_position = a
	var tr = G.fx.trail(n, "blood", randf_range(.035, .06), 20, .22, true, SAP)
	var t := 0.0
	var time := randf_range(.38, .55)
	while t < 1.0:
		await frame()
		t += mine() / time
		if not is_instance_valid(b):
			break
		var u := minf(1.0, t) * minf(1.0, t) * .6 + minf(1.0, t) * .4
		n.global_position = a.lerp(b.global_position, u) + side * sin(u * PI)
	if is_instance_valid(tr):
		tr.dead = true
	n.queue_free()


# ------------------------------------------------------------ the shoulder
func _barge(_f: Vector3, _a: Vector3) -> void:
	if copy:
		return
	const LONG := 1.35
	var d: Vector3 = own.facing()
	var g := ground(pp())
	_snd("whoosh_big", 2, .8)
	Sfx.at("boom_s", g, 2, .8)
	G.fx.dust(g, 2.4)
	_shake(.25, g)
	_back_off(1.8, LONG + .3)
	var body := Node3D.new()
	add_child(body)
	body.global_position = own.mid()
	var tr = G.fx.trail(body, "wind", .16, 20, .30, true, [Color(1.3, 1.2, 1.0), Color("ffe2b0"), BRASS])
	var nose := _ball(G.shader_mat("glow", {"col": Color("ffe2b0"), "power": .20, "soft": 1.3}))
	var t := 0.0
	var beat := 0.0
	var with := []      # who is coming along
	var fast := 19.0
	var wham := false
	while t < LONG and not own.dead and not wham:
		await frame()
		var dt := mine()
		t += dt; beat -= dt
		var v: Vector3 = own.vel * Vector3(1, 0, 1)
		d = v.normalized() if v.length() > 4.0 else own.facing()
		own.cast_k = "barge"
		own.cast_n = .56
		own.cast_t = .34
		own.strike_y = atan2(d.x, d.z)
		own.strike_t = own.t + .1
		if not ghost:
			own.rush_v = fast
			own.rush_t = own.t + .1
		var p: Vector3 = own.mid()
		body.global_position = p
		nose.global_transform = Transform3D(Basis(Quaternion(Vector3.BACK, d)) * Basis.from_scale(Vector3(1.3, 1.6, .45) * own.size), p + d * .75 * own.size)
		var front = p + d * 1.15 * own.size
		for c in foes(front, 1.1 * own.size):
			if c in with or c.kind == "chicken":
				continue
			var big: bool = c.boss or c.rad > 1.7
			mag.strike(c, S("earth", 90 if not big else 150), 1, d * (6.0 if big else 18.0) + Vector3(0, 2.5, 0))
			Sfx.at("hit", front, 6, .6)
			Sfx.at("boom_s", front, 3, 1.1)
			_hoop(front, d, .3, 2.6, .25, BRASS, 2.0, .2)
			G.fx.streaks(front, "earth", 8, 18, .45, .25, d)
			_shake(.35, front)
			if big:      # that was not a door
				_daze(c, .8)
				wham = true
				break
			with.append(c)
			fast = 25.0
		if beat <= 0:
			beat = .07
			G.fx.dust(ground(p), .7)
			_hoop(p + d * .9, d, .35, 1.25, .20, Color("ffe2b0"), -5.0, .10)
			G.fx.streaks(p - d * .5, "wind", 2, 9, .35, .25, -d)
			for c in with.duplicate():
				if not is_instance_valid(c) or c.dead:
					with.erase(c)
					continue
				if _stopped(c.mid(), d, 1.1 + c.rad):
					with.erase(c)
					_against(c, d)
					wham = true
				elif not ghost:      # in front of the shoulder, wherever that goes
					var to: Vector3 = p + d * (1.0 + c.rad) * own.size - c.mid()
					c.vel = d * fast * 1.02 + to * Vector3(1, .6, 1) * 6.0 + Vector3(0, .8, 0)
			if not ghost and with.is_empty():
				wor.hurt(p + d * 1.3, 1.5, 130, "earth", d * 9.0)
	own.rush_t = -9.0
	if is_instance_valid(tr):
		tr.dead = true
	body.queue_free()
	nose.queue_free()
	own.rush_v = 17.0
	if own.dead:
		return
	if wham:
		if not ghost:
			own.vel = -d * 5.0 + Vector3(0, 3.0, 0)
	elif with.size() > 0:      # off they go
		_snd("whoosh", 2, .8)
		for c in with:
			if is_instance_valid(c) and not c.dead:
				mag.strike(c, S("earth", 40), 1, d * 17.0 + Vector3(0, 7, 0))


## between a shoulder and a wall
func _against(c, d: Vector3) -> void:
	var p: Vector3 = c.mid() + d * (.3 + c.rad)
	mag.strike(c, S("earth", 150), 1, Vector3.ZERO)
	_daze(c, 1.5)
	_ink(p, [[1, Color(1, .96, .86), Color(.12, .06, .02), .05]])
	Sfx.at("boom_m", p, 5, .9)
	Sfx.at("rubble", p, 4, .9)
	_hoop(p, d, .4, 4.5, .35, BRASS, -1.5, .2)
	wor.scatter("p_stone0", p, 7, 5, -d * 5.0 + Vector3(0, 4, 0), .45, Color("c8bca8"))
	G.fx.puffs(p, 1.3, "wind", 7, .9, Color("d8ccb8"), 1.0, -1.0)
	_shake(.7, p)


# ------------------------------------------------------------ nothing a short walk does not cure
func _walkoff(_f: Vector3, _a: Vector3) -> void:
	if copy:
		return
	const LONG := 15.0
	var again: bool = own.has_state("walkoff")
	own.states["walkoff"] = G.now + LONG
	_snd("ignite", 0, 1.5)
	_snd("light", -2, .8)
	G.fx.burst(own.mid() + Vector3(0, .45, 0) * own.size + own.facing() * .3, "fire", 8, 1.6, .12, .4)
	G.fx.dome(own.mid(), 1.7, SAP[1], .45)
	_hoop(ground(pp()) + Vector3(0, .15, 0), Vector3.UP, .3, 3.0, .5, SAP[1], 0.0, .14)
	if again:
		return
	own.owed = 0.0
	var tk := 0.0
	var beat := 0.0
	while not own.dead and (own.has_state("walkoff") or own.owed > .5):
		await frame()
		var dt := mine()
		tk -= dt; beat -= dt
		if tk <= 0:
			tk = .2
			var n := minf(own.owed, maxf(1.0, own.owed * .09))
			if n > 0 and not ghost:
				own.owed -= n
				own.heal(n, false)
		if beat <= 0:
			beat = .75 if own.owed > 1.0 or ghost else 1.6
			var p: Vector3 = own.mid()
			G.fx.burst(p, "blood", 5 if own.owed > 1.0 else 2, 1.1, .13, .8)
			if own.owed > 1.0:
				_hoop(p, Vector3.UP, .9, .25, .45, SAP[1], .6, .12)
				_snd("block_lo", -14, .6)
	own.owed = 0.0


# ------------------------------------------------------------ up, and then very much down
func _caseclosed(_f: Vector3, _a: Vector3) -> void:
	if copy or not _keep_hold("caseclosed"):
		return
	const R := 9.0
	const FAR := 55.0
	var H := hold
	var g := ground(pp())
	_snd("whoosh_big", 3, 1.15)
	Sfx.at("boom_s", g, 4, .9)
	G.fx.dust(g, 3.0)
	G.fx.ring(g, 7.0, "earth", .5)
	ter.crater(g, 2.0, .5)
	for i in 3:
		_hoop(g + Vector3(0, 1.0 + i * 3.0, 0), Vector3.UP, .8, 3.4 - i * .6, .4, BRASS, 2.0, .14)
	var body := Node3D.new()
	add_child(body)
	body.global_position = own.mid()
	var tr = G.fx.trail(body, "wind", .09, 26, .35, true, [Color(1.4, 1.3, 1.1), Color("ffe2b0"), BRASS])
	var s1 := _seal(R, [Color(1.9, 1.5, .9), BRASS, Color("8a4a24")], .5)
	var s2 := _seal(R * .5, [Color(1.9, 1.5, .9), BRASS, Color("8a4a24")], -1.1, 6.0)
	var t := 0.0
	var aim_ := g
	var top: float = own.global_position.y + 15.0
	_back_off(5.0, 3.6, 0.0, 1.0)
	while not own.dead and (t < .45 or _held(H) and t < 3.2):
		await frame()
		var dt := mine()
		t += dt
		if not ghost:      # up like a cork, and then it takes its time
			var up = top - own.global_position.y
			own.vel = own.vel.lerp(Vector3(own.vel.x * .6, clampf(up * 5.5, -2.0, 42.0), own.vel.z * .6), minf(1, dt * 14.0))
			own.push_t = own.t + .1
			own.states["dash"] = G.now + .06
			own.air = true
			own.states["verdict"] = G.now + 3.0
		own.cast_k = "wind"
		own.cast_n = .56
		own.cast_t = .35
		body.global_position = own.mid()
		aim_ = _spot(FAR)
		var u := smoothstep(.1, .4, t)
		_face(s1, aim_ + Vector3(0, .25, 0), Vector3.UP, R * u)
		_face(s2, aim_ + Vector3(0, .32, 0), Vector3.UP, R * .5 * u)
		s1.material_override.set_shader_parameter("amt", u)
		s2.material_override.set_shader_parameter("amt", u * (.7 + .3 * sin(t * 16.0)))
		_hum("case", "charge", lerpf(-16.0, -5.0, minf(1, t / 1.5)), .6 + .3 * minf(1, t / 3.0))
	if _held(H):
		hold = {}
	if not own.dead:
		aim_ = _spot(FAR)
		_snd("whoosh_big", 5, 1.5)
		_back_off(3.0, .9)
		var n := 0.0
		var left = own.global_position.distance_to(aim_)
		while n < 1.6 and not own.dead:      # fist first
			await frame()
			var dt := mine()
			n += dt
			var to: Vector3 = aim_ - own.global_position
			own.cast_k = "hammer"
			own.cast_n = .56
			own.cast_t = .35
			body.global_position = own.mid()
			if not ghost:
				own.vel = to.normalized() * lerpf(50.0, 92.0, minf(1, n * 2.5))
				own.push_t = own.t + .1
				own.states["dash"] = G.now + .08
				own.air = true
			if n > .05 and fmod(n, .06) < dt:
				_hoop(own.mid(), to.normalized(), .4, 2.6, .25, BRASS, -3.0, .12)
			var far := to.length()
			if far < 1.7 or far > left + 1.0 and n > .15 or not ghost and own.global_position.y < ground(own.global_position).y + .7:
				break
			left = minf(left, far)
		if not own.dead:
			_closed(R)
	if is_instance_valid(tr):
		tr.dead = true
	for q in [body, s1, s2]:
		q.queue_free()


## where you look, as far as it reaches
func _spot(far: float) -> Vector3:
	var p: Vector3 = own.aim_pos() if own.has_method("aim_pos") else own.aim
	var o: Vector3 = own.global_position
	var d := (p - o) * Vector3(1, 0, 1)
	return ground(Vector3(o.x, p.y, o.z) + d.limit_length(far))


func _closed(R: float) -> void:
	if not ghost:      # down to the bottom of what it makes
		own.states["verdict"] = G.now + 1.0      # the ground is hurt, not you
		own.vel = Vector3(0, -26.0, 0)
		own.push_t = own.t + .12
	own.land_t = .45
	own.cast_k = "slam"
	own.cast_n = .56
	own.cast_t = .50
	var p := ground(pp())
	_ink(p + Vector3(0, 1, 0), [[1, Color(1, .96, .86), Color(.12, .05, .02), .06], [2, Color(.1, .04, .02), Color(1, .85, .5), .05]])
	Sfx.at("boom_l", p, 7, .9)
	Sfx.at("block_lo", p, 6, .45)      # the gavel
	Sfx.at("rubble", p, 5, .7)
	_flash(Color(1, .9, .7), .35)
	_shake(1.0, p)
	for i in 9:
		var a := i * TAU / 9
		G.fx.puffs(p + Vector3(cos(a), .15, sin(a)) * 4.5, 1.5, "wind", 3, 1.1, Color("d8c8ac"), .6, -1.0)
	G.fx.streaks(p, "earth", 26, 24, .7, .45)
	G.fx.ring(p, R * 1.3, "earth", .6, .5)
	for i in 3:
		_hoop(p + Vector3(0, .5 + i * .5, 0), Vector3.UP, 1.0, R * (1.0 - i * .2), .45 + i * .1, BRASS, 1.0, .14)
	G.fx.dust(p, 2.6)
	ter.crater(p, R * .62, 1.9)
	wor.hurt(p, R, 240, "earth")
	_fling(p, 14, 13.0, "earth")
	for c in foes(p, R):
		mag.strike(c, S("earth", 210), 1, Vector3(0, 6.0, 0))
		_daze(c, 1.6)
	for c in foes(p + Vector3(0, 22, 0), 24.0):      # and everybody up there is invited as well
		var off: Vector3 = c.mid() - p
		if off.y > 4.0 and Vector2(off.x, off.z).length() < R + 2.0 and not c.boss:
			mag.strike(c, S("earth", 110), 1, Vector3(-off.x, -38.0, -off.z))
			G.fx.trail_between(c.mid(), p, "earth")
			_stars(c, 1.6)
