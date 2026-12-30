extends "res://scripts/vows.gd"
## Weather, taken personally: the beast in the thundercloud, a dragon on a very short leash, and birdsong sharpened into a blade.
var volt := {}      # the lightning along what you are holding, while there is any


func _lit(amt := 1.0) -> ShaderMaterial:
	return G.shader_mat("spirit", {"col": Color("5f9dff"), "hot": Color(1.7, 1.9, 2.1), "amt": amt, "foot": -99.0, "soft": .1, "power": 1.5})


## a model made of light, all of it
func _bright(k: String, sc: float, amt := 1.0) -> Node3D:
	var n: Node3D = G.model(k)
	add_child(n)
	n.scale = Vector3.ONE * sc
	var mt := _lit(amt)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var sm: Material = m.mesh.surface_get_material(i)
			m.set_surface_override_material(i, _plain(Color(2.4, 2.3, 1.7)) if sm and String(sm.resource_name).begins_with("glow") else mt)
		m.extra_cull_margin = 200
	n.set_meta("mt", mt)
	return n


## a rope of lightning along a line of points: strands that cross and part, and spit sideways
func _cable(l: PackedVector3Array, r: float, w: float, n: int, life: float, thin := .0) -> void:
	if l.size() < 3:
		return
	var ps := []
	var L := l.size()
	for s in n:
		var q := PackedVector3Array()
		var ph := randf() * TAU
		for i in L:
			var d := (l[mini(i + 1, L - 1)] - l[maxi(i - 1, 0)]).normalized()
			var x := d.cross(Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT).normalized()
			var y := x.cross(d)
			var k := lerpf(1.0, thin, float(i) / (L - 1))
			q.append(l[i] + (x * cos(ph + i * .9) + y * sin(ph + i * .9)) * r * k * randf_range(.45, 1.15))
		ps.append([q, 1.0, 0.0, 1.0])
		if s % 2 == 0:
			var i := randi() % (L - 1)
			ps.append([G.fx.crook(q[i], q[i] + G.rv(1.0).normalized() * r * randf_range(1.6, 3.4), .22), .5, 0.0, 1.0])
	G.fx.arc(ps, w, BOLT, life, 0.0, r * .30)


# ------------------------------------------------------------ the one in the cloud
## hold: the sky gathers over wherever you look, and something in it wakes up. Bring your hand down and so does it
func _kirin(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("kirin"):
		return
	var H := hold
	var spot := func() -> Vector3:
		var q: Vector3 = own.aim_pos() - pp()
		q.y = 0
		return ground(pp() + q.limit_length(150.0))
	var p: Vector3 = spot.call()
	var hand_ := Node3D.new()
	add_child(hand_)
	_ball(_plain(Color(1.7, 1.9, 2.0)), Vector3.ZERO, hand_).scale = Vector3.ONE * .7
	_glow(Color("6ab0ff"), 1.6, 1.8, hand_).scale = Vector3.ONE * 3.2
	hand_.scale = Vector3.ONE * .16
	const UP := 62.0
	var pile := Node3D.new()      # the cloud
	add_child(pile)
	pile.global_position = p + Vector3(0, UP, 0)
	var cm: ShaderMaterial = G.shader_mat("puff", {"hot": Color("6a76a4"), "mid": Color("454f7a"), "smoke": Color("2c335a"), "hot_t": -1.0, "smoke_t": -.35, "power": 1.0})
	var lumps := []
	for i in 46:
		var a := i * 2.4
		var k := sqrt((i + .5) / 46.0)
		var m := _ball(cm, Vector3(cos(a) * k * 70, G.to(5) + 13.0 * (1.0 - k), sin(a) * k * 70), pile)
		var z := randf_range(12, 20) * (1.15 - .4 * k)
		m.set_meta("z", Vector3(z, z * .62, z))
		m.scale = Vector3.ONE * .01
		m.extra_cull_margin = 200
		lumps.append(m)
	var beast := _bright("kirin", 13.0, 0.0)
	var bm: ShaderMaterial = beast.get_meta("mt")
	beast.visible = false
	var t := 0.0
	var tk := 0.0
	var fk := 0.0
	var told := false
	var way := _toward(p)
	var head := pile.global_position
	_snd("storm", 0, .5)
	while not own.dead and (_held(H) or t < .9):
		await frame()
		var dt := mine()
		t += dt; tk -= dt; fk -= dt
		var u := clampf(t / 2.4, 0, 1)
		p = p.lerp(spot.call(), 1.0 - exp(-dt * 5.0))
		way = way.slerp(_toward(p), 1.0 - exp(-dt * 3.0)).normalized()
		pile.global_position = p + Vector3(0, UP, 0)
		pile.rotate_y(dt * .05)
		for i in lumps.size():
			lumps[i].scale = (lumps[i].get_meta("z") as Vector3) * smoothstep(0.0, 1.0, clampf(t * 1.6 - i * .03, 0.0, 1.0))
		own.cast_k = "raise"
		own.cast_n = .8
		own.cast_t = .4
		hand_.global_position = _grip(.14)
		_mood(Color(.07, .08, .17), .95 * minf(1.0, t), .6)
		_tone(Color(.62, .68, 1.05), .55 * u, .4)
		_back_off(4.0 + 8.0 * u, .5, 0.0, 1.5)
		_hum("birds", "birds", -3.0, .8)
		_hum("sky", "storm", -8.0 + 8.0 * u, .4)
		if tk <= 0:
			tk = .06
			G.fx.arc(G.fx.fork(hand_.global_position, hand_.global_position + (G.rv(1.0) + Vector3(0, .8, 0)) * randf_range(.6, 1.6), 3, .26), .045, BOLT, .14, 0.0, .12)
			if randf() < .25:      # it answers
				G.fx.arc(G.fx.fork(hand_.global_position, hand_.global_position + Vector3(G.to(5), randf_range(9, 18), G.to(5)), 4, .16), .06, BOLT, .22, .05, .15)
		if fk <= 0:
			fk = randf_range(.05, .22) * (1.4 - u)
			var a: Vector3 = pile.global_position + _disc(46) + Vector3(0, -5, 0)
			G.fx.arc(G.fx.fork(a, a + Vector3(G.to(34), G.to(5) - 3, G.to(34)), 5, .16), .34, BOLT, .26, .05, .4)
			G.fx.light(a, Color("8ab4ff"), 60, 7, .14)
			if randf() < .3:
				_snd("storm", -7, randf_range(.6, .9))
		if u > .45:      # there is a face in it
			if not beast.visible:
				beast.visible = true
				_snd("roar", 1, .55)
			var o := smoothstep(.45, 1.0, u)
			bm.set_shader_parameter("amt", o * (.75 + .25 * sin(t * 31.0) * sin(t * 13.0)))
			var w := Vector3(sin(t * 1.3) * .5, 0, cos(t * 1.1) * .4)
			head = pile.global_position - way * 10.0 + Vector3(0, 4.0 - 27.0 * o, 0) + w * 4.0
			beast.global_position = head
			var d := (p + (pp() - p) * .25 - head + w * 9.0).normalized()
			beast.look_at(head - d, Vector3.UP if absf(d.y) < .97 else way)
			if int(t * 24.0) % 2 == 0:
				_cable(_neck(pile.global_position + way * 12.0, head, d, 14), 7.0, .26, 4, .12)
		if u >= 1.0 and not told:
			told = true
			_full(hand_.global_position, Color("a8d0ff"))
			_snd("roar", 6, .42)
			_shake(.3)
	if _held(H):
		hold = {}
	var z := clampf(t / 2.4, .35, 1.0)
	if own.dead:
		for m in lumps:
			m.queue_free()
		beast.queue_free(); hand_.queue_free(); pile.queue_free()
		return
	beast.visible = true
	bm.set_shader_parameter("amt", 1.0)
	var c = mag.mark(p, 14.0)
	if c:
		p = ground(c.global_position)
	own.cast_k = "sweep"      # the arm comes down
	own.cast_n = .46
	own.cast_t = .46
	_ink(own.mid(), [[2, Color(.03, .05, .16), Color(.78, .90, 1), .07]])
	_snd("storm", 8, .75)
	hand_.queue_free()
	var a0 := head
	var c0 := pile.global_position + Vector3(0, 6, 0)
	var lead := Node3D.new()
	add_child(lead)
	lead.global_position = a0
	var tr = G.fx.trail(lead, "storm", 6.5 * z, 40, .5, true, [Color(1.6, 1.8, 2.0), Color("7ab0ff"), Color("3a5cff")])
	t = 0.0
	while t < 1.0:      # quicker than anybody could get out of the way of
		await frame()
		t = minf(1.0, t + mine() / .17)
		var u := t * t
		var side := way.cross(Vector3.UP) * sin(u * PI) * 9.0
		var q := a0.lerp(p + Vector3(0, 2, 0), u) + side
		var d := (q - lead.global_position)
		lead.global_position = q
		beast.global_position = q
		if d.length() > .05:
			d = d.normalized()
			beast.look_at(q - d, Vector3.UP if absf(d.y) < .97 else way)
		beast.scale = Vector3.ONE * lerpf(13.0, 15.0, u)
		_cable(_neck(c0, q, (p - a0).normalized(), 18), 4.0 * z, .30, 4, .14)
	beast.queue_free()
	if is_instance_valid(tr):
		tr.dead = true
	G.fx.free_later(lead, 1.0)
	var e := p + Vector3(0, 1, 0)
	_ink(e, [[0, Color(.02, .02, .08), Color(.85, .95, 1), .06], [2, Color(.02, .05, .20), Color(.80, .92, 1), .07]])
	_flash(Color(.85, .93, 1), .6)
	_snd("nuke", 3, 1.25)
	Sfx.at("storm", e, 10, .5)
	_shake(1.0, e)
	G.fx.ripple = .012
	G.fx.boom(e, 11 * z, "storm")
	G.fx.dome(e, 26 * z, Color("9cc4ff"), .5)
	for i in 3:
		_hoop(e + Vector3(0, .4 + i * 5.0, 0), Vector3.UP, 2.0, (34 - i * 8) * z, .5 + i * .12, Color("a8ccff"), 0.0, .10)
	ter.crater(p, 11 * z, 4.6 * z)
	wor.hurt(e, 15 * z, 1500 * z, "arcane", Vector3(0, 12, 0))
	for q in foes(e, 17 * z):
		var k := clampf(1.25 - q.mid().distance_to(e) / (20 * z), .35, 1.0)
		mag.strike(q, S("storm", 980 * z * k, 1.0, ["chain", "pierce"], "arcane"), 1, (q.mid() - e).normalized() * 22 + Vector3(0, 13, 0))
		if not ghost:
			q.put("shock", 1.6)
	var dirs := []
	for i in 11:
		dirs.append(i * TAU / 11 + G.to(.2))
	_roots(p, dirs, 9, 3.6 * z, .14, 1.5)
	for i in 14:      # and it goes on finding its way down for a moment
		var u := i / 14.0
		_cable(_neck(c0 + _disc(8), p + _disc(3.0 + 7.0 * u), Vector3.DOWN, 16), 3.2 * z * (1.0 - u), .22 * (1.1 - u), 2, .16)
		var g := ground(p + _disc(16 * z))
		G.fx.arc(G.fx.fork(e + G.rv(3), g, 4, .22), .10, BOLT, .22, 0.0, .2)
		G.fx.light(e, Color("a8c8ff"), 60 * (1.0 - u), 10, .1)
		if i % 3 == 0:
			_mood(Color(.07, .08, .17), .9 * (1.0 - u), .5)
			for q in foes(e, 13 * z):
				mag.strike(q, S("storm", 40, .8, [], "arcane"), 1, Vector3.ZERO, true)
		await G.wait(.05)
	for m in lumps:
		var tw := create_tween()
		tw.tween_property(m, "scale", Vector3.ONE * .02, randf_range(.6, 1.4))
	G.fx.free_later(pile, 1.6)


## a curve from up there to the back of a head that looks along d
func _neck(a: Vector3, b: Vector3, d: Vector3, n: int) -> PackedVector3Array:
	var l := PackedVector3Array()
	var c := b - d * a.distance_to(b) * .45 + Vector3(0, a.distance_to(b) * .12, 0)
	for i in n:
		var u := float(i) / (n - 1)
		l.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
	return l


# ------------------------------------------------------------ on a leash
## it comes up round you out of your own hand, and then goes for whoever you look at in straight lines and sharp corners
func _thunderwyrm(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "raise"
	own.cast_n = .7
	own.cast_t = .7
	_snd("storm", 4, 1.2)
	_snd("roar", 2, .95)
	_mood(Color(.09, .12, .28), .6, 3.6)
	var n := _bright("tidehead", 1.7)
	var lead := Node3D.new()
	n.add_child(lead)
	lead.position = Vector3(0, 0, -1.3)
	var tr = G.fx.trail(lead, "storm", .62, 30, .42, true, [Color(1.1, 1.25, 1.4), Color("6aa4ff"), Color("3a5cff")])
	var past := PackedVector3Array()
	var t := 0.0
	var tk := 0.0
	var turn := 0.0
	var hit := {}
	var got := 0
	var d: Vector3 = Vector3.UP
	var last = null
	var p := _grip(.2)
	var gk := 0.0
	while t < 3.6 and got < 7 and not own.dead:
		await frame()
		var dt := tick()
		t += dt; tk -= dt; turn -= dt; gk -= dt
		if t < .55:      # twice round, and up
			var a: float = t / .55 * TAU * 1.6 + atan2(own.facing().z, own.facing().x)
			var q = pp() + Vector3(cos(a), 0, sin(a)) * (1.3 + t * 2.2) * own.size + Vector3(0, .5 + t * 6.5, 0)
			if q.distance_to(p) > .01:
				d = (q - p).normalized()
			p = q
		else:
			if turn <= 0:
				turn = randf_range(.10, .17)
				var g: Vector3 = own.aim_pos()
				var c = _next_for(p, g, last)
				if c:
					g = c.mid()
				var w := (g - p).normalized()
				var off := G.rv(1.0).slide(w).normalized() * clampf(p.distance_to(g) / 14.0, .0, .75)
				d = (w + off).normalized()
				G.fx.arc(G.fx.fork(p, p + G.rv().normalized() * randf_range(2, 4), 3, .24), .07, BOLT, .2, 0.0, .15)
			p += d * dt * 46.0
			if ter.open(p + d * 1.2) < .1:
				if ter.h(p.x, p.z) < p.y + 3.0:      # it skips off the ground, it does not dig
					d = Vector3(d.x, absf(d.y) + .25, d.z).normalized()
					p.y = maxf(p.y, ter.walk(p.x, p.z, p.y) + 1.0)
				else:
					break
			for e in foes(p, 2.6):
				if G.now - hit.get(e, -9.0) > .8:
					hit[e] = G.now
					got += 1
					last = e
					turn = .12
					mag.strike(e, S("storm", 165, .9, ["chain"], "arcane"), 1, d * 9 + Vector3(0, 6, 0))
					if not ghost:
						e.put("shock", .8)
					G.fx.boom(e.mid(), 2.4, "storm")
					Sfx.at("storm", e.mid(), 5, 1.4)
					G.fx.light(e.mid(), Color("a8c8ff"), 20, 8, .12)
		n.global_position = p
		var fd := -n.global_basis.z.normalized()      # (look_at has the face at the back)
		fd = fd.slerp(-d, 1.0 - exp(-dt * 26.0)).normalized() if absf(fd.dot(d)) < .999 else -d
		n.look_at(p + fd, Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT)
		n.scale = Vector3.ONE * 1.7 * smoothstep(0, .3, t)
		past.append(p - d * .8)
		if past.size() > 22:
			past.remove_at(0)
		if tk <= 0:
			tk = .035
			var back := past.duplicate()
			back.reverse()
			_cable(back, .80, .055, 4, .11, .15)
			if t > .6 and randf() < .5:
				var g := ground(p)
				if p.y - g.y < 9:
					G.fx.arc(G.fx.fork(p, g + _disc(2), 3, .22), .06, BOLT, .16, 0.0, .15)
					ter.daub(g, 1.0, 0, .8)
			wor.hurt(p, 2.0, 60, "arcane", d * 10)
		_hum("wyrm", "birds", -4, .6)
	if is_instance_valid(tr):
		tr.dead = true
	n.queue_free()
	G.fx.boom(p, 5, "storm")
	Sfx.at("storm", p, 8, .8)
	_shake(.4, p)
	_roots(ground(p), [0.0, 1.05, 2.1, 3.14, 4.2, 5.2], 6, 1.7, .07)
	for q in foes(p, 6):
		mag.strike(q, S("storm", 210, 1, [], "arcane"), 1, (q.mid() - p).normalized() * 12 + Vector3(0, 9, 0))


## whoever you mean; or whoever is nearest to the last one it bit
func _next_for(p: Vector3, g: Vector3, last):
	var c = mag.mark(g, 6.0)
	if c and c != last:
		return c
	if last != null and is_instance_valid(last):
		var best = null
		var bd := 20.0
		for e in foes(p, 20.0):
			if e != last and e.mid().distance_to(p) < bd:
				bd = e.mid().distance_to(p)
				best = e
		if best:
			return best
	return c


# ------------------------------------------------------------ sharpened
## lightning in the shape of whatever you hold. Every swing reaches further than it should; again while it lasts: all of it at once, forwards
func _birdblade(_f: Vector3, _a: Vector3) -> void:
	if volt.get("till", 0.0) > G.now and volt.get("on", false):
		free = true
		_long_edge()
		return
	volt = {"till": G.now + 18.0, "on": true, "next": 0.0}
	var V := volt
	own.cast_k = "raise"
	own.cast_n = .5
	own.cast_t = .5
	_snd("ignite", 1, 1.0)
	_snd("zap", -6, .8)
	var skins := []
	var bare: bool = own.WIELD.KIND[own.held_n] == "fists"
	if not bare:
		for m in own.staff.find_children("*", "MeshInstance3D", true, false):
			if m.has_meta("volt"):
				continue
			var k := MeshInstance3D.new()
			k.mesh = m.mesh
			k.skeleton = NodePath("")
			k.set_meta("volt", true)
			m.add_child(k)
			for i in k.mesh.get_surface_count():
				k.set_surface_override_material(i, G.shader_mat("volt", {"grow": .014}))
			k.extra_cull_margin = 5
			skins.append(k)
	# all of it hangs on the arm (or on what is held) and goes wherever that goes, however fast
	var arm: Node3D = own.staff
	var h0 := Vector3.ZERO
	if bare:
		arm = BoneAttachment3D.new()
		arm.bone_name = "foreR"
		own.sk.add_child(arm)
		h0 = own.sk.get_bone_pose_position(own.sk.find_bone("handR"))      # elbow to wrist
		var core = G.fx.arc([[_straight(h0 * .2, h0 + h0.normalized() * .95, 9), 1.9, 0.0, 1.0], [_straight(h0 * .5, h0 + h0.normalized() * .80, 7), 2.6, 0.0, 1.0]], .040, BOLT, 60.0, 0.0, .045)
		core.reparent(arm, false)
	var was := 0.0
	var tk := 0.0
	var side := 1.0
	var t := 0.0
	while V.on and V.till > G.now and not own.dead and is_same(volt, V):
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		if not bare:
			own.armed_t = own.t
		_hum("birds", "birds", -9.0, 1.15)
		var a := _hand_of("R")
		var b := _edge_tip(bare)
		var amt := smoothstep(0, .3, t) * smoothstep(0.0, .6, V.till - G.now) * (.8 + .4 * randf())
		for k in skins:
			if is_instance_valid(k):
				for i in k.mesh.get_surface_count():
					k.get_surface_override_material(i).set_shader_parameter("amt", amt)
		if tk <= 0:
			tk = .045
			if bare:      # nothing to run along: it comes straight out of the arm
				var up := h0.normalized()
				var ps := []
				for i in 2:
					ps.append([G.fx.crook(h0 * .1, h0 + up * .95 + G.rv(.04), .07), 1.1, 0.0, 1.0])
				for i in 3:
					var q := (h0 * .3).lerp(h0 + up * .95, randf_range(.1, .8))
					ps.append([G.fx.crook(q, q + (up + G.rv(.8)) * randf_range(.12, .34), .2), .7, 0.0, 1.0])
				G.fx.arc(ps, .030, BOLT, .11, 0.0, .04).reparent(arm, false)
			else:
				var q := a.lerp(b, randf())
				if is_instance_valid(arm):
					G.fx.arc([[G.fx.crook(a, b, .07), 1.0, 0.0, 1.0], [G.fx.crook(q, q + G.rv(.45) * own.size, .22), .8, 0.0, 1.0]], .024, BOLT, .11, 0.0, .04).reparent(arm)
			if randf() < .12:
				G.fx.arc(G.fx.fork(b, ground(b) + _disc(.8), 2, .22), .03, BOLT, .13, 0.0, .1)
			if randf() < .3:
				G.fx.light(b, Color("a8c8ff"), 4, 1.2, .1)
		if own.melee_t > was + .1:      # a swing
			side = -side
			_edge_cut(side)
		was = own.melee_t
	for k in skins:
		if is_instance_valid(k):
			k.queue_free()
	V.on = false
	if bare and is_instance_valid(arm):
		arm.queue_free()


func _straight(a: Vector3, b: Vector3, n: int) -> PackedVector3Array:
	var l := PackedVector3Array()
	for i in n:
		l.append(a.lerp(b, i / (n - 1.0)))
	return l


func _edge_tip(bare: bool) -> Vector3:
	var h := _hand_of("R")
	if bare:
		var e: Vector3 = (own.sk.global_transform * own.sk.get_bone_global_pose(own.sk.find_bone("foreR"))).origin
		return h + (h - e).normalized() * .95 * own.size
	return own.hand()


func _edge_cut(side: float) -> void:
	await G.wait(.08)
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var o: Vector3 = own.mid() + d * .4
	_snd("zap", 1, 1.0)
	_snd("slash", -7, 1.25)
	var R = 4.6 * own.size
	var x = _right(d) if absf(d.y) < .95 else own.global_basis.x
	var y = x.cross(d) + x * .35 * side
	var ps := []
	for k in 3:      # the swing itself, drawn in lightning
		var l := PackedVector3Array()
		for i in 15:
			var a := lerpf(-1.25, 1.25, i / 14.0) * side
			l.append(o + (d * cos(a) + (x + y * .25).normalized() * sin(a)) * R * (.86 + .09 * k + randf_range(-.03, .03)))
		ps.append([l, 1.5 - .4 * k, 0.0, 1.0])
	for i in 5:
		var q: Vector3 = ps[0][0][2 + i * 2]
		ps.append_array(G.fx.fork(q, q + (q - o).normalized() * randf_range(.8, 2.2), 2, .24))
	G.fx.arc(ps, .085, BOLT, .26, .05, .10)
	G.fx.light(o + d * 2, Color("a8c8ff"), 14, 6, .12)
	for e in foes(o + d * R * .55, R * .62):
		mag.strike(e, S("storm", 96, .7, ["chain"], "arcane"), 1, d * 9 + Vector3(0, 3.5, 0))
		_roots(ground(e.global_position), [randf() * TAU, randf() * TAU], 4, .8, .04, .5)
		Sfx.at("zaphit", e.mid(), 2, 1.05)
	wor.hurt(o + d * R * .5, 2.2, 120, "arcane", d * 8)


## it grows. Quite a lot, and all at once
func _long_edge() -> void:
	if volt.next > G.now:
		return
	volt.next = G.now + .9
	own.cast_k = "lunge"
	own.cast_n = .5
	own.cast_t = .5
	var a: Vector3 = own.mid()
	var d: Vector3 = (own.aim_pos() - a).normalized()
	own.strike_y = atan2(d.x, d.z)
	own.strike_t = own.t + .5
	_snd("zaphit", 0, 1.25); _snd("slash", -5, .6)      # its own crack, and nothing that goes on after it
	await G.wait(.07)
	a = _edge_tip(own.WIELD.KIND[own.held_n] == "fists")
	var L := 17.0
	var e: Vector3 = ter.ray(a, d, L, false)
	L = a.distance_to(e)
	var m: MeshInstance3D = G.fx.mi(_rod(), _plain(Color(1.6, 1.8, 2.1)), Vector3.ZERO)
	m.extra_cull_margin = 60
	var got := {}
	for w in 7:
		a = _hand_of("R")
		var u := 1.0 - w / 7.0
		var k := minf(1.0, (w + 1) / 2.0)
		var b := a + (e - a) * k
		m.global_position = (a + b) * .5
		m.look_at(b, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
		m.scale = Vector3(.10 * u + .02, .10 * u + .02, a.distance_to(b))
		var ps := []
		for i in 4:
			ps.append([G.fx.crook(a, b, .05), 1.0, 0.0, 1.0])
		if w > 0:      # once it is through, it branches
			for i in 5:
				var q := a.lerp(b, randf_range(.35, 1.0))
				ps.append_array(G.fx.fork(q, q + (d * 1.4 + G.rv(1.0)) * randf_range(.8, 2.2), 2, .2))
		G.fx.arc(ps, .08 * u + .02, BOLT, .13, 0.0, .08)
		G.fx.light(b, Color("a8c8ff"), 18, 6, .1)
		for i in int(L / 1.4) + 1:
			for c in foes(a + d * minf(i * 1.4, a.distance_to(b)), 1.1):
				if not got.has(c):
					got[c] = true
					mag.strike(c, S("storm", 230, .8, ["pierce"], "arcane"), 1, d * 13 + Vector3(0, 4, 0))
					Sfx.at("zaphit", c.mid(), 2, .9)
					if not ghost:
						c.put("shock", .7)
		if w == 1:
			wor.hurt(e, 1.8, 240, "arcane", d * 12)
			if ter.open(e) < .3:
				ter.crater(e, 1.5, .5)
				_roots(ground(e), [0.0, 2.0, 4.0], 4, .9, .05, .6)
		await G.wait(.045)
	m.queue_free()
