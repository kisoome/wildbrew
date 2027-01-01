extends "res://scripts/grand.gd"
## The five that shake the country: a small sun, a dying star, a face in the storm, a hungry shrine, and an old man's wave.
const SUN := [Color(1, .93, .50), Color(1, .42, .06), Color(.20, .11, .10)]
const NOVA := [[Color(1, .95, 1), Color(1, .34, .72), Color(.15, .05, .27)], [Color(.93, 1, 1), Color(.26, .66, 1), Color(.07, .08, .30)], [Color(1, .97, .9), Color(.78, .40, 1), Color(.11, .06, .29)]]
const WAVE := [Color(1.5, 1.75, 1.85), Color(.36, .84, 1.0), Color(.03, .20, .85)]
const RED := [Color(1, .55, .48), Color(.86, .03, .09), Color(.16, .01, .04)]


# ------------------------------------------------------------ the little sun
## it starts as a spark over your hand. It grows for as long as you hold on
func _nuke(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("nuke"):
		return
	var H := hold
	_snd("legend", -6, .7)
	var sn := _star([Color(1, .97, .78), Color(1, .70, .16), Color(1, .34, .06)])
	var n: Node3D = sn[0]
	const BIG := 9.0
	const FULL := 2.6
	var R := .3
	n.global_position = own.mid() + Vector3(0, 2, 0)
	n.scale = Vector3.ONE * R
	own.hover(4.5, .4)
	var rings := []
	for i in 3:
		rings.append(_seal(1.0, [Color(1, 1, .8), Color(1, .72, .12)], .9 - i * .6, 1.0 if i == 0 else 0.0))
	var t := 0.0
	var tk := 0.0
	var told := false
	while not own.dead and t < 14.0 and (_held(H) or t < .8):   # "who decided that?"
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		var u := clampf(t / FULL, 0, 1)
		R = lerpf(.35, BIG, pow(u, 1.5))
		n.global_position = own.mid() + Vector3(0, 1.4 + R * 1.14, 0)
		n.scale = Vector3.ONE * R
		own.hover_t = .3
		own.cast_k = "raise"
		own.cast_t = .4
		_back_off(3.0 + 13.0 * u, .4)
		_mood(Color(1.0, .48, .10), .40 * u, .5)
		_tone(Color(1.22, .88, .42), .38 * u, .5)
		for i in 3:
			_face(rings[i], own.mid() + Vector3(0, -.7 + i * .9 + sin(t * 2 + i) * .1, 0), Vector3(sin(t * 1.3 + i * 2) * .25, 1, cos(t * 1.1 + i) * .25), (2.2 + i * 1.1) * smoothstep(0, .5, t - i * .22))
			rings[i].material_override.set_shader_parameter("amt", clampf((t - i * .22) * 2, 0, 1))
		_shake(.03 + R * .015, n.global_position)
		if u >= 1.0 and not told:
			told = true
			_full(n.global_position, Color(1, .8, .4))
		if tk <= 0:
			tk = .22
			_glints(n, R + 5.0, 5, Color(1.6, 1.2, .5), .5, .03 + R * .006)
			G.fx.light(n.global_position, Color(1, .72, .32), 24 + R * 9, 5 + R * .5, .4)
			Sfx.at("fire", n.global_position, -4 + R * .6, .75 - R * .025)
			if R > 3:
				ter.daub(pp(), R * 1.6, 0, .35)
				for c in foes(n.global_position, R + 5):
					mag.strike(c, S("fire", 40), 1, (c.global_position - pp()).normalized() * 6, true)
	if own.dead:
		for m in rings + [n]:
			m.queue_free()
		return
	var z := clampf(R / BIG, .25, 1)
	_back_off(9.0 * z, 5.0)
	_mood(Color(1.0, .48, .10), .40, 5)
	_tone(Color(1.22, .88, .42), .34, 4)
	_snd("whoosh_big", 6, .45)
	own.cast_k = "slam"
	own.cast_n = .7
	own.cast_t = .7
	var goal: Vector3 = own.aim_pos()
	var high := aloft(goal, 4.0 + R)      # at the sky, or at somebody up there
	if not high:
		goal = ground(goal)
	var fl: Vector3 = goal - pp()
	var least := 5.0 + 37.0 * z   # a small one may land close by, a full one had better not
	if high:
		if fl.length() < least:
			goal = pp() + fl.normalized() * least
	elif Vector2(fl.x, fl.z).length() < least:
		fl.y = 0
		goal = ground(pp() + (fl.normalized() if fl.length() > 1 else own.facing()) * least)
	var v := 22.0
	t = 0.0
	while t < 9.0:   # slow, enormous, and not in the least interested in what is in the way
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var mt := _met(n, R, (goal - n.global_position).normalized(), 1.25 * (.6 + .6 * z), SUN, dt)
		if mt == 1:
			t -= dt
			continue
		if mt == 2:
			for m in rings + [n]:
				m.queue_free()
			return
		if met_to != Vector3.INF:
			goal = met_to
		v = minf(75.0, v + dt * 80)
		var q := n.global_position.move_toward(goal, dt * v)
		n.global_position = q
		for m in rings:
			m.material_override.set_shader_parameter("amt", clampf(1.0 - t * 3, 0, 1))
		_shake(.25, q)
		var g := ground(q)
		if tk <= 0:
			tk = .10
			G.fx.light(q, Color(1, .72, .32), 90, 11, .3)
			var gap := q.y - R - g.y
			if gap < 5:
				ter.daub(g, R * 1.3, 0, 1.0)
				wor.hurt(g + Vector3(0, 1, 0), R * .95, 400, "fire")
				G.fx.puffs(g + _disc(R), 2.2, "fire", 4, .9)
				if gap < 0:
					ter.crater(g, sqrt(maxf(1.0, R * R - pow(q.y - g.y, 2))) * .9, minf(2.0, -gap * .3), .1)
			for c in foes(q, R + 1.5):
				mag.strike(c, S("fire", 160), 1, (c.global_position - q).normalized() * 9 + Vector3(0, 7, 0), true)
		if q.distance_to(goal) < R * .55 or q.distance_to(g) < R * .5:
			break
	for m in rings:
		m.queue_free()
	var p := ground(n.global_position) if not aloft(n.global_position, R * 1.6) else n.global_position - Vector3(0, 2.4, 0)
	var o0 := n.global_position
	t = 0.0
	_snd("void", 5, .6)
	while t < .30:   # everything it is, in a space the size of a cart
		await frame()
		t += tick()
		var u := smoothstep(0.0, .26, t)
		n.scale = Vector3.ONE * lerpf(R, 1.5, u)
		n.global_position = o0.lerp(p + Vector3(0, 2.4, 0), u)
	_ink(p, [[1, Color(1, .98, .92), Color(.05, .03, .02), .08], [3, Color(1, .52, .05), Color(.10, .04, .02), .09]])
	await G.wait(.13)
	n.queue_free()
	_sunburst(p, z)


func _sunburst(p: Vector3, z := 1.0) -> void:
	_snd("nuke", 3)
	_flash(Color(1, .98, .9), 1.0)
	G.fx.ripple = .01
	_shake(1.0)
	_mood(Color(1, .38, .08), .9, 7)
	_tone(Color(1.30, .74, .40), .55, 4)
	for i in 3:
		G.fx.light(p + Vector3(0, 6 + i * 9, 0), Color(1, .6, .2), 130, 15, 3.5)
	ter.crater(p, 29 * z, 13 * z, .3)
	ter.daub(p, 52 * z, 0, 1.0)
	for c in foes(p, 50 * z):
		mag.strike(c, S("fire", 1700 * z), clampf(1.1 - c.global_position.distance_to(p) / (62 * z), .2, 1), (c.global_position - p).normalized() * 40 + Vector3(0, 18, 0))
	wor.hurt(p, 41 * z, 900, "fire")
	G.fx.ring(p, 80 * z, "fire", 2.2, .10)
	G.fx.dome(p, 74 * z, Color(1, .7, .4), 1.6)
	_hoop(p + Vector3(0, 3, 0), Vector3.UP, 10, 120 * z, 1.4, Color(1, .75, .45), 0.0, .2)
	var high := aloft(p, 12.0)
	_inferno(p, 24 * z, SUN, 6.0, not high)
	_fling(p + Vector3(0, 6, 0), 16, 46, "fire", .8, 3.0)
	if high:
		return
	wor.scatter("p_stone0", p + Vector3(0, 3, 0), 60, 34, Vector3(0, 16, 0), 1.6, Color("a08070"))
	for i in 12:
		var a := i * TAU / 12
		G.fx.puffs(ground(p + Vector3(cos(a), 0, sin(a)) * 34 * z) + Vector3(0, 1.5, 0), 6 * z, "fire", 6, 3.4, Color(.45, .36, .34), .4, .05)
	await G.wait(.9)
	for i in 26:
		await G.wait(.12)
		var q := p + _disc(32 * z)
		G.fx.burst(ground(q) + Vector3(0, 1, 0), "fire", 10, 4, .5, 1.6)
		if i % 6 == 0:
			G.fx.decal(q, 6, 5, "fire", 3)


# ------------------------------------------------------------ a star, all of it at once
func _supernova(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("supernova"):
		return
	var H := hold
	G.main.sky.starry(24.0)
	_snd("legend", -4, .45)
	var sn := _star([Color(1, .95, .7), Color(1, .72, .25), Color(1, .40, .10)])
	var n: Node3D = sn[0]
	var r := .1
	n.global_position = own.mid() + Vector3(0, 2, 0)
	n.scale = Vector3.ONE * r
	own.hover(4.5, .4)
	const FULL := 2.4
	var t := 0.0
	var tk := 0.0
	var told := false
	while not own.dead and t < 14.0 and (_held(H) or t < .9):   # it swells: yellow, orange, red
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		var u := clampf(t / FULL, 0, 1)
		r = lerpf(.12, 4.0, pow(u, 1.5))
		n.global_position = own.mid() + Vector3(0, 1.4 + r * 1.2, 0)
		n.scale = Vector3.ONE * r
		_heat(sn, u)
		own.hover_t = .3
		own.cast_k = "raise"
		own.cast_t = .4
		_back_off(2.0 + 9.0 * u, .4)
		_mood(Color(.06, .03, .16), .75 * u, .5)
		_shake(.03 + u * .12)
		if u >= 1.0 and not told:
			told = true
			_full(n.global_position, Color(1, .5, .3))
		if tk <= 0:
			tk = .12
			_glints(n, r + 3.5, 5, [Color(1.6, 1.1, .5), Color(1.2, .9, 1.7), Color(.8, 1.3, 1.7)].pick_random(), .45, .02 + r * .008)
			G.fx.light(n.global_position, Color(1, .55, .25), 14 + r * 6, 5, .3)
	if own.dead:
		n.queue_free()
		return
	var z := lerpf(.5, 1.0, clampf(t / FULL, 0, 1))
	var fl2: Vector3 = own.aim_pos() - pp()
	fl2.y = 0
	fl2 = fl2.normalized() * clampf(fl2.length(), 105.0, 150.0) if fl2.length() > 1 else own.facing() * 105.0
	var p := ground(pp() + fl2)
	var o := p + Vector3(0, 52, 0)
	_snd("whoosh_big", 5, .5)
	own.cast_k = "throw"
	own.cast_n = .56
	own.cast_t = .56
	_back_off(5.0, 9.0)
	_mood(Color(.06, .03, .16), .75, 4)
	var from := n.global_position
	t = 0.0
	while t < 1.3:   # up and away, bigger the further it gets
		await frame()
		t += tick()
		var u := clampf(t / 1.3, 0, 1)
		n.global_position = from.lerp(o, smoothstep(0, 1, u)) + Vector3(0, sin(u * PI) * 12.0, 0)
		n.scale = Vector3.ONE * lerpf(r, 28.0, pow(u, 1.8))
		_heat(sn, lerpf(.6, 1.0, u))
	t = 0.0
	_snd("void", 4, .5)
	_mood(Color(.015, .01, .05), .95, 2.0)
	_tone(Color(.30, .26, .50), .85, 1.0)
	while t < .75:   # and then the fire in the middle goes out
		await frame()
		t += tick()
		n.scale = Vector3.ONE * maxf(1.1, 28.0 * (1.0 - pow(minf(1, t / .55), 3.0)))
	for q in [1, 2]:
		sn[q].set_shader_parameter("hot", Color(1, 1, 1))
		sn[q].set_shader_parameter("mid", Color(.70, .88, 1))
		sn[q].set_shader_parameter("edge", Color(.35, .5, 1))
		sn[q].set_shader_parameter("power", 2.4)
	_ink(o, [[1, Color(1, 1, 1), Color(.02, .02, .06), .09], [3, Color(.35, .55, 1), Color(.04, .02, .16), .10]])
	await G.wait(.16)
	if not ghost:
		own.shield = maxf(own.shield, 60.0)
	n.scale = Vector3.ONE * 2.4
	_snd("nuke", 6, .55)
	_snd("boom_l", 4, .4)
	_flash(Color(1, 1, 1), 1.1)
	G.fx.ripple = .01
	_shake(1.0)
	_mood(Color(.42, .50, .95), .75, 3.2)
	var sh := []
	for q in [[Color(1, 1, 1), Color(.35, .62, 1), 2.2], [Color(1, .85, 1), Color(.85, .25, 1), 3.4], [Color(1, .9, .6), Color(1, .42, .12), 5.0]]:
		var m := _ball(G.shader_mat("blast", {"hot": q[0], "col": q[1], "pw": q[2]}), o)
		m.extra_cull_margin = 900
		sh.append(m)
	_remnant(o)
	for i in 3:
		_hoop(o, Vector3(.25 - i * .25, 1, .2 * i), 20, 260, 2.2 + i * .4, [Color(.6, .8, 1), Color(.9, .5, 1), Color(1, .7, .5)][i], 0.0, .12)
	ter.crater(p, 46 * z, 19 * z, .2)
	var far := 430.0 * z
	var hs: Array = [] if ghost else wor.builds.filter(func(b): return b.alive > 0 and b.p.distance_to(p) < far)
	hs.sort_custom(func(a, b): return a.p.distance_to(p) < b.p.distance_to(p))
	var done := []
	var R := 0.0
	var i := 0
	var there := false
	t = 0.0
	while R < far:   # the edge of it rolls across the country
		await frame()
		var dt := minf(.05, tick())
		t += dt
		var r0 := R
		R += dt * (70.0 + t * 34.0)
		for q in 3:
			sh[q].scale = Vector3.ONE * R * (1.0 - q * .10)
			sh[q].material_override.set_shader_parameter("amt", 1.5 - R / far * 1.4)
		if not ghost:
			wor.wipe(p, r0, R)
			while hs.size() > 0 and hs[0].p.distance_to(p) < R:
				var b: Dictionary = hs.pop_front()
				wor.hit_builds(b.p, b.r + 2.0, 400, (b.p - p).normalized() * 16 + Vector3(0, 9, 0))
		for q in 5:   # glass and ash
			i += 1
			var a := i * 2.399
			ter.daub(p + Vector3(cos(a), 0, sin(a)) * R, 15 + R * .06, 0, 1.0)
		if i % 25 == 0 and R < 260 * z:
			ter.crater(ground(p + _disc(R)), randf_range(5, 11), randf_range(2, 4), .25)
		for c in foes(p, R):
			if not done.has(c):
				done.append(c)
				mag.strike(c, S("light", 6000), clampf(1.2 - c.global_position.distance_to(p) / 480.0, .25, 1), (c.global_position - p).normalized() * 45 + Vector3(0, 26, 0))
		var me: Vector3 = G.player.global_position   # the part of the wall you can see coming
		var to_me := Vector3(me.x - p.x, 0, me.z - p.z)
		var a0 := atan2(to_me.z, to_me.x)
		for q in 3:
			var a := a0 + G.to(minf(PI, 60.0 / maxf(R, 8.0)))
			var g := ground(p + Vector3(cos(a), 0, sin(a)) * R)
			if g.distance_to(me) < 190 and g.distance_to(me) > 14:
				G.fx.puffs(g + Vector3(0, 2, 0), 4.5, "fire" if randf() < .5 else "light", 4, 1.6, Color(.55, .48, .55), 1.0, .3)
		if not there and R > to_me.length() - 46.0:   # and here it comes
			there = true
			_hold_out(1.7)
		if there and absf(R - to_me.length()) < 14.0:
			_flash(Color(.92, .96, 1), .10)
		_shake(clampf(1.1 - absf(R - to_me.length()) / 120.0, .1, .9), me)
	for q in sh:
		q.queue_free()
	t = 0.0
	while t < 14.0:   # a small, very dense thing stays behind for a while
		await frame()
		var dt := tick()
		t += dt
		n.scale = Vector3.ONE * (1.7 + .5 * sin(t * 26)) * (1.0 if t < 12 else maxf(.02, (14 - t) * .5))
	n.queue_free()


func _heat(sn: Array, u: float) -> void:
	for q in [1, 2]:
		sn[q].set_shader_parameter("mid", Color(1, .72, .25).lerp(Color(1, .24, .10), u))
		sn[q].set_shader_parameter("edge", Color(1, .40, .10).lerp(Color(.60, .04, .08), u))
		sn[q].set_shader_parameter("hot", Color(1, .95, .7).lerp(Color(1, .66, .3), u))


## a bubble that does not break, drawn round you while the rest of the world goes past
func _hold_out(secs: float) -> void:
	var b := _ball(G.shader_mat("hole", {"mode": 1.0, "col": Color(.75, .88, 1), "strength": 1.4}), own.mid())
	var t := 0.0
	while t < secs:
		await frame()
		t += mine()
		b.global_position = own.mid()
		b.scale = Vector3.ONE * 1.9 * smoothstep(0, .15, t)
		b.material_override.set_shader_parameter("strength", 1.4 * smoothstep(secs, secs - .4, t))
	b.queue_free()


## what is left of a star is prettier than the star: a shell of coloured gas you could walk around
func _remnant(o: Vector3) -> void:
	_fling(o, 18, 62, "light", 1.8, 2.6)
	for i in 34:
		var y := 1.0 - 2.0 * (i + .5) / 34
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1 - y * y), y * .8, sin(a) * sqrt(1 - y * y))
		_lobe(o + d * 14, randf_range(7, 14), NOVA[i % 3], randf_range(5.0, 8.0), d * randf_range(38, 62), .10 + i % 5 * .05, randf_range(.6, .9))
	for i in 6:   # a lighthouse with no sea
		G.fx.ring(ground(o), 60 + i * 12, "arcane", 1.6, .02)
		await G.wait(1.2)


# ------------------------------------------------------------ something in the storm has a face
func _zeus(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("zeus"):
		return
	var H := hold
	var spot := func() -> Vector3:   # wherever you look, but not on your own head
		var q: Vector3 = own.aim_pos() - pp()
		q.y = 0
		var l := q.length()
		return ground(pp() + (q / l if l > 1 else own.facing()) * clampf(l, 24.0, 110.0))
	var p: Vector3 = spot.call()
	var back := _toward(p)
	_mood(Color(.07, .08, .22), .95, 7.0)
	_tone(Color(.60, .62, 1.12), .66, 7.0)
	_snd("storm", 2, .4)
	_snd("legend", -6, .5)
	var top := p + back * 52 + Vector3(0, 5, 0)      # far enough away to see all of him
	var k: Node3D = G.model("stormking")
	add_child(k)
	k.scale = Vector3.ONE * 12.0
	var mat: ShaderMaterial = G.shader_mat("spirit", {"col": Color("6a86ff"), "hot": Color(1.5, 1.5, 1.2), "amt": 0.0, "foot": .7, "soft": 1.6})
	var gold: ShaderMaterial = G.shader_mat("spirit", {"col": Color(1.5, 1.25, .6), "hot": Color(2.2, 2.0, 1.4), "amt": 0.0, "foot": -9.0, "soft": .1})
	for m in k.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var sm: Material = m.mesh.surface_get_material(i)
			m.set_surface_override_material(i, gold if sm and String(sm.resource_name).begins_with("glow") else mat)
		m.extra_cull_margin = 100
	var him = load("res://scripts/king.gd").new(k)
	var hand := func() -> Vector3: return him.hand()
	var ice := [Color(.92, 1, 1), Color(.30, .78, 1), Color(.1, .3, .9)]
	var seals := []
	for i in 6:
		seals.append(_seal(1.0, ice, .8 * (1 - 2 * (i % 2)), 1.0 if i % 2 == 0 else 0.0))
	var mark := _seal(1.0, ice, .4, 1.0)
	own.hover(4.0, .4)
	var t := 0.0
	var tk := 0.0
	var told := false
	while not own.dead and t < 14.0 and (_held(H) or t < 1.5):   # he looks where you look. He finds it interesting
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		p = ground(p.lerp(spot.call(), 1.0 - exp(-dt * 7.0)))
		back = back.slerp(_toward(p), 1.0 - exp(-dt * 3.0)).normalized()
		top = p + back * 52 + Vector3(0, 5, 0)
		k.global_position = top
		k.scale = Vector3.ONE * clampf(p.distance_to(pp()) * .11 + 10.0, 13.0, 21.0)
		k.rotation.y = atan2(-back.x, -back.z)
		own.hover_t = .3
		own.cast_k = "raise"
		own.cast_t = .4
		_back_off(10.0 * smoothstep(0, 1.2, t), .4, 2.4, 1.2)
		_mood(Color(.07, .08, .22), .95, 1.0)
		_tone(Color(.60, .62, 1.12), .66, 1.0)
		mat.set_shader_parameter("amt", smoothstep(0.0, .6, t))
		gold.set_shader_parameter("amt", smoothstep(.2, .8, t))
		var u := smoothstep(.2, 1.1, t)
		him.pose(clampf((t - .15) / 1.0, 0, 1), 0.0, dt)
		_shake(.05 + u * .06)
		_face(mark, p + Vector3(0, .5, 0), G.terrain.normal(p.x, p.z), 9.0 * smoothstep(0, .4, t))
		mark.material_override.set_shader_parameter("amt", smoothstep(0, .4, t))
		var h: Vector3 = hand.call()
		var d := (h - p).normalized()
		for i in 6:   # the barrel it will be thrown down
			var a := smoothstep(0, .25, t - .65 - i * .12)
			_face(seals[i], h.lerp(p, .10 + i * .115), d, (15.5 - i * 2.35) * lerpf(1.5, 1.0, a))
			seals[i].material_override.set_shader_parameter("amt", a)
			if a > 0 and a < 1 and a - dt * 5 <= 0:
				Sfx.at("time", h, 6, .8 + i * .16)
		if t > 1.6 and not told:
			told = true
			_full(own.mid(), Color("a8c8ff"))
		if tk <= 0:
			tk = .07
			if u > .1:
				G.fx.arc(G.fx.fork(h - d * 13 * u, h + d * 15 * u, 3, .07) + G.fx.fork(h - d * 13 * u, h + d * 15 * u, 1, .05), .34 * u, BOLT, .16)
				G.fx.light(h, Color("cfe0ff"), 60, 8, .12)
			if randf() < .3:
				G.fx.arc(G.fx.fork(top + Vector3(G.to(34), 40, G.to(34)), top + Vector3(G.to(26), 12, G.to(20)), 3), .12, BOLT, .25)
	mark.queue_free()
	if own.dead:
		for m in seals + [k]:
			m.queue_free()
		return
	_back_off(6.0, 3.0)
	_snd("whoosh_big", 7, .8)
	own.cast_k = "slam"
	own.cast_n = .5
	own.cast_t = .5
	t = 0.0
	while t < .26:   # hips, chest, shoulder, elbow, hand: and it is gone just before the arm is straight
		await frame()
		t += tick()
		him.pose(1.0, .74 * pow(clampf(t / .26, 0, 1), 1.5), 0.0)
	var h: Vector3 = hand.call()
	G.fx.arc(G.fx.fork(h, p, 5, .06) + G.fx.fork(h, p, 2, .09), .7, BOLT, .28)
	for i in 6:   # through every ring
		G.fx.tween_mat(seals[i].material_override, "amt", 1.0, 0.0, .3, i * .03)
		G.fx.free_later(seals[i], .6)
	Sfx.at("storm", p, 6, 1.5)
	G.fx.burst(p + Vector3(0, 1, 0), "storm", 30, 20, .5, .6)
	_roots(p, [0.0, 1.3, 2.5, 3.8, 5.1], 4, 3.5, .06, .5)
	_mood(Color(.02, .02, .09), 1.0, 4)
	_tone(Color(.34, .36, .78), .85, .6)
	await G.wait(.42)   # and nothing happens
	_ink(p, [[1, Color(1, 1, 1), Color(.03, .03, .12), .08], [2, Color(.03, .03, .14), Color(.75, .88, 1), .08]])
	await G.wait(.14)
	_flash(Color(1, 1, 1), 1.1)
	G.fx.ripple = .01
	_shake(1.0)
	_tone(Color(.66, .62, 1.15), .70, 3.5)
	_snd("storm", 8, .55)
	_snd("boom_l", 3, .5)
	Sfx.at("boom_l", p, 10, .55)
	for i in 4:
		G.fx.arc(G.fx.fork(p + Vector3(G.to(14), 130, G.to(14)), p + Vector3(G.to(2), 0, G.to(2)), 5, .05 + i * .03), [2.4, 1.2, .7, .5][i], BOLT, .8 + i * .25, 0.0, .8)
	var husk := []
	for i in 44:   # a chestnut made of lightning
		var a := i * 2.39996 + G.to(.1)
		var e := randf_range(.05, 1.2)
		var q := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
		husk.append_array(G.fx.fork(p + Vector3(0, 2, 0), p + q * randf_range(24, 60), 2, .09))
	G.fx.arc(husk, .24, BOLT, .9, .10, .6)
	_hoop(p + Vector3(0, 2, 0), Vector3.UP, 4, 80, .9, Color(.6, .75, 1), 0.0, .22)
	G.fx.boom(p + Vector3(0, 2, 0), 7, "water", "ice")
	_inferno(p, 11, [Color(.96, .97, 1), Color(.42, .50, 1), Color(.13, .11, .27)], 3.6, false)
	G.fx.dome(p, 46, Color("c8d0ff"), .9)
	ter.crater(p, 17, 8, .3)
	ter.daub(p, 28, 0, 1.0)
	for c in foes(p, 34):
		mag.strike(c, S("storm", 1500), clampf(1.15 - c.global_position.distance_to(p) / 45, .3, 1), (c.global_position - p).normalized() * 26 + Vector3(0, 17, 0))
	wor.hurt(p, 24, 700, "storm")
	wor.scatter("p_stone0", p + Vector3(0, 2, 0), 40, 26, Vector3(0, 13, 0), 1.3, Color("8a8098"))
	_roots(p, range(15).map(func(i): return i * TAU / 15 + G.to(.15)), 11, 6.5, .30, 2.6)   # in every direction, yours included
	for i in 14:
		await G.wait(randf_range(.09, .22))
		var c = mag.nearest(p + _disc(30), 26)
		var q: Vector3 = c.global_position if c else ground(p + _disc(40))
		G.fx.arc(G.fx.fork(q + Vector3(G.to(14), 80, G.to(14)), q, 4, .10), .36, BOLT, .45, 0.0, .6)
		_roots(q, [randf() * TAU, randf() * TAU, randf() * TAU], 5, 3.5, .10, .6)
		Sfx.at("storm", q, 4, .8)
		_flash(Color(.85, .88, 1), .16)
		mag.impact(q + Vector3(0, .5, 0), S("storm", 160), 1, 4.0)
		for mm in [mat, gold]:
			mm.set_shader_parameter("amt", clampf(1.0 - i / 10.0, 0, 1))
	k.queue_free()


# ------------------------------------------------------------ the shrine that eats
func _shrine(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("shrine"):
		return
	var H := hold
	_snd("legend", -5, .4)
	const FULL := 1.4
	var ring := _seal(3.0, [Color(1, .6, .45), Color(.95, .10, .10)], .7, 1.0)
	var t := 0.0
	var told := false
	while not own.dead and t < 14.0 and (_held(H) or t < .7):   # two hands, one sign. The longer, the wider
		await frame()
		t += mine()
		var u := clampf(t / FULL, 0, 1)
		own.cast_k = "pray"
		own.cast_n = .56
		own.cast_t = .45
		_face(ring, ground(pp()) + Vector3(0, .16, 0), G.terrain.normal(pp().x, pp().z), lerpf(1.6, 4.2, smoothstep(0, 1, u)))
		ring.material_override.set_shader_parameter("amt", smoothstep(0, .4, t))
		_back_off(3.5 * u, .4, 0.0, 1.0 * u)
		_mood(Color(.30, .02, .05), .7 * u, .5)
		_shake(.03 + u * .05)
		if u >= 1.0 and not told:
			told = true
			_full(own.mid(), Color(1, .25, .25))
		if randf() < .3:
			G.fx.light(own.mid() + own.facing(), Color(1, .15, .15), 9, 5, .2)
	if own.dead:
		ring.queue_free()
		return
	var full := lerpf(42.0, 68.0, clampf(t / FULL, 0, 1))
	var c: Vector3 = ground(pp())
	var f: Vector3 = own.facing()
	var here := not ghost or _near_me()
	_mood(Color(.30, .02, .05), .9, 8.5)
	_back_off(5.0, 7.5, 0.0, 2.2)
	_ink(own.mid(), [[2, Color(.02, 0, .01), Color(.92, .03, .07), .13]])
	_snd("slash", 6, .4)
	_snd("domain", 5, .8)
	var h := MeshInstance3D.new()
	h.mesh = G.mesh("hungershrine")
	add_child(h)
	var at_ := ground(c + f * 27)   # on the best ground in front of you
	for a in [.35, -.35, .7, -.7]:
		var q := ground(c + f.rotated(Vector3.UP, a) * 27)
		if q.y > at_.y + 1.5 and q.y < c.y + 5.0:
			at_ = q
	h.rotation.y = atan2(c.x - at_.x, c.z - at_.z)
	h.scale = Vector3.ONE * 2.1
	h.global_position = at_ - Vector3(0, 19, 0)
	h.extra_cull_margin = 20
	G.fx.dome(c, full + 10, Color("ff3a4a"), 1.1)
	t = 0.0
	while t < .75:   # it comes out of the ground, and it brings its own weather
		await frame()
		t += tick()
		var u := clampf(t / .7, 0, 1)
		if here:
			G.fx.place(c, full * (1.0 - pow(1.0 - u, 2.2)))
		h.global_position = at_ - Vector3(0, 19.0 * (1.0 - ease(u, .25)), 0)
		_shake(.35)
		if randf() < .4:
			G.fx.puffs(at_ + _disc(7), 2.0, "shadow", 4, .9, Color(.25, .06, .10))
	ring.queue_free()
	var pr: Array = wor.near(c, full).filter(func(e): return e.on and not e.has("solid"))
	pr.shuffle()
	var hs: Array = [] if ghost else wor.builds.filter(func(b): return b.alive > 0 and b.p.distance_to(c) < full + b.r)
	var n := 0
	var cuts := 0
	var lumps := 0
	const LEN := 5.4
	t = 0.0
	var tk := 0.0
	while t < LEN:   # everything inside is cut, and then what is left is cut
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		if here:
			G.fx.place(c, full)
		if t > .5 + cuts * 1.6 and cuts < 3:   # black. A seal. And the country has come apart in blocks
			cuts += 1
			_ink(c + Vector3(0, 6, 0), [[4, Color(.015, 0, .008), Color(.95, .06, .10), .17]])
			_snd("slash", 7, .45)
			_snd("rubble", 6, .7)
			_shake(.8)
			ter.dice(c, full, [9.0, 6.5, 5.0][cuts - 1], [3.6, 3.4, 3.0][cuts - 1], rng.randf() * TAU, rng.randi() % 9999, pp())
			for i in 26:
				if lumps < 170:
					lumps += int(_heave(c, full, at_, LEN - t))
			for i in 5:
				var a := i * TAU / 5 + G.to(.4)
				G.fx.dust(ground(c + Vector3(cos(a), 0, sin(a)) * randf_range(26, full * .9)), 3.5)
		if tk > 0:
			continue
		tk = .05
		n += 1
		_shake(.20)
		if n % 3 == 0:
			Sfx.at("slash", pp() + _disc(22), 0, randf_range(.8, 1.5))
		if n % 5 == 1 and here:   # right across the lens
			var cam: Vector3 = G.player.cam.global_position
			var look: Vector3 = -G.player.cam.global_basis.z
			_cut(cam + look * randf_range(3, 4.5) + G.rv(1.6), G.rv(1.0).slide(look).normalized(), randf_range(6, 13), randf_range(.02, .05), .12, Color(.92, .04, .08))
		var l := foes(c, full)
		l.shuffle()
		for e in l.slice(0, 5):
			_cut(e.mid(), G.rv().normalized(), 5.0 + e.rad * 2, .20)
			mag.strike(e, S("metal", 125), 1, G.rv(3) + Vector3(0, 2, 0), true)
			if n % 4 == 0:
				G.fx.burst(e.mid(), "blood", 10, 7, .25, .5)
		for i in 7:
			var q := ground(c + _disc(full)) + Vector3(0, randf_range(.5, 14), 0)
			if q.distance_to(G.player.cam.global_position) > 11.0:
				_cut(q, G.rv().normalized(), randf_range(9, 28), randf_range(.06, .15), .24)
		if n % 2 == 0:   # one long cut, through the ground and whatever stands on it
			_rend(c, full)
			if lumps < 170:
				lumps += int(_heave(c, full, at_, LEN - t))
		if here:   # a storm of little ones, wherever you look
			_storm(46)
		var left := maxf(1.0, (LEN - .5 - t) / .05)
		for i in ceili(pr.size() / left):
			if pr.is_empty():
				break
			var e: Dictionary = pr.pop_back()
			if i < 2:
				_cut(e.p + Vector3(0, 1.8 * e.s, 0), Vector3(G.to(1), G.to(.5), G.to(1)).normalized(), 9, .16)
			wor.hurt(e.p + Vector3(0, .5, 0), .8, 2500, "metal", G.rv(4))
		if hs.size() > 0:
			var b: Dictionary = hs.pick_random()
			if t > LEN * .7:   # nothing is left standing
				hs.erase(b)
				wor.hit_builds(b.p, b.r + 2.0, 400, G.rv(7) + Vector3(0, 5, 0))
			elif n % 2 == 0:
				var z: Vector3 = b.pc.pick_random().x.origin
				var u := Vector3(cos(n * 1.7), randf_range(-.6, .6), sin(n * 1.7)).normalized()
				_cut(z, u, 14, .24)
				if n % 4 == 0:
					wor.storey(b, wor.halves.plane(z, Vector3(G.to(.8), 1, G.to(.8)).slide(u)))
				else:
					wor.hit_builds(z, 3.4, 200, G.rv(8))
	# one last one, for the horizon
	_ink(c + Vector3(0, 6, 0), [[4, Color(.02, 0, .01), Color(.95, .06, .10), .13], [2, Color(.95, .05, .09), Color(.02, 0, .01), .06]])
	_snd("slash", 8, .35)
	t = 0.0
	while t < .17:
		await frame()
		t += tick()
		if here:
			G.fx.place(c, full)
	for b in hs:
		wor.hit_builds(b.p, b.r + 2.0, 400, G.rv(7) + Vector3(0, 5, 0))
	wor.wipe(c, 0.0, full)
	_flash(Color(1, .5, .5), .45)
	_snd("glass" if Sfx.lib.has("glass") else "ice", 8, .6)
	_snd("boom_m", 3, .7)
	_shake(.9)
	if here:
		G.fx.place(c, -1)
		_mood(Color(.30, .02, .05), .0, .1)
		_panes(pp(), 30, 70, RED)
	for i in 9:
		_cut(pp() + Vector3(0, 3 + i * .5, 0) + f * 12, Vector3(cos(i * .7), G.to(.3), sin(i * .7)), 90, .5, .4)
	for e in foes(c, full):
		mag.strike(e, S("metal", 500), 1, Vector3(0, 9, 0))
	t = 0.0
	while t < 1.3:
		await frame()
		t += tick()
		h.global_position = at_ - Vector3(0, 20.0 * pow(t / 1.3, 2.0), 0)
	h.queue_free()


## a handful of cuts all over the picture, thin as hairs, in one mesh
func _storm(n: int) -> void:
	var cam: Vector3 = G.player.cam.global_position
	var fw: Vector3 = -G.player.cam.global_basis.z
	fw.y *= .35
	fw = fw.normalized()
	var rt := fw.cross(Vector3.UP).normalized()
	for k in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n / 2:
			var far := randf_range(9.0, 52.0)
			var p := cam + fw * far + rt * G.to(far * .95)
			p.y = G.terrain.h(p.x, p.z) + randf_range(.3, 3.0 + far * .28)
			var z := (cam - p).normalized()
			var x := G.rv(1.0).slide(z).normalized() * far * randf_range(.03, .14)
			var y := z.cross(x).normalized() * far * randf_range(.0009, .0026)
			for v in [-x, y, x, -x, x, -y]:
				st.add_vertex(p + v)
		var m: MeshInstance3D = G.fx.mi(st.commit(), _plain([Color(1.9, 1.75, 1.7), Color(1.5, .16, .16)][k]))
		m.extra_cull_margin = 50
		G.fx.free_later(m, randf_range(.06, .13))


## a piece of the country, thrown in the air
func _heave(c: Vector3, full: float, at_: Vector3, rest: float) -> bool:
	var q := ground(c + _disc(full * .92))
	if q.distance_to(pp()) < 7 or q.distance_to(at_) < 10 or q.y < .4:
		return false
	var r := randf_range(1.6, 5.4)
	var m := _slab(q + Vector3(0, .3, 0), r, r * randf_range(.4, .8))
	_toss(m, Vector3(G.to(2.5), randf_range(6, 15), G.to(2.5)), maxf(.2, rest + .3 + randf() * .3))
	return true


## one long cut
func _rend(c: Vector3, full: float) -> void:
	var a := rng.randf() * TAU
	var d := Vector3(cos(a), 0, sin(a))
	var m := c + _disc(full * .75)
	var hl := rng.randf_range(12.0, 30.0)
	if Geometry3D.get_closest_point_to_segment(pp(), m - d * hl, m + d * hl).distance_to(pp()) < 5.0:
		m += d.cross(Vector3.UP) * 11.0
	hl = minf(hl, full - Vector2(m.x - c.x, m.z - c.z).length() + 6.0)
	if hl < 6.0:
		return
	var g := ground(m)
	if g.y > 3.0:
		ter.carve([m - d * hl, m, m + d * hl], rng.randf_range(.8, 1.5), rng.randf_range(2.0, 4.0))
	_cut(g + Vector3(0, 1.4, 0), (d + Vector3(0, G.to(.18), 0)).normalized(), hl * 1.2, .34, .30, Color(1, .10, .10))
	for i in range(-1, 2):
		var q := ground(m + d * hl * .7 * i)
		if q.distance_to(G.player.cam.global_position) > 24:
			G.fx.dust(q, 1.6)
		wor.swipe(wor.halves.plane(q + Vector3(0, 1.4, 0), Vector3(G.to(.5), 1, G.to(.5)).slide(d)), q + Vector3(0, 1, 0), 3.0, 900, d.cross(Vector3.UP) * 7)


# ------------------------------------------------------------ hold it. hold it. now.
const SYL := ["Ka...", "me...", "ha...", "me..."]


func _kame(_from: Vector3, _aim: Vector3) -> void:
	if not _keep_hold("kame"):
		return
	var n := Node3D.new()
	add_child(n)
	n.global_position = _cup()
	_ball(_plain(Color(1.5, 1.75, 1.85)), Vector3.ZERO, n)
	hold["halo"] = _glow(Color(.22, .66, 1), 1.5, 2.2, n)
	hold["haze"] = _glow(Color(.10, .38, 1), .55, 1.6, n)
	hold.halo.scale = Vector3.ONE * 3.2
	hold.haze.scale = Vector3.ONE * 7.5
	n.scale = Vector3.ONE * .02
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
	b.scale = Vector3.ONE * (.05 + u * .13) * (1.0 + .06 * sin(own.t * 34)) * own.size
	own.cast_k = "cup"
	own.cast_n = .56
	own.cast_t = .3
	_hum("charge", "charge", lerpf(-12.0, 0.0, u), lerpf(.55, 1.25, u * u))
	_back_off(-1.3 * u, .3, .25 * u, .1 * u)   # a step closer, over the shoulder
	if hold.say < 4 and hold.t > hold.say * .55:
		_say(SYL[hold.say], .8 + hold.say * .10)
		_snd("arcane", -6, .7 + hold.say * .12)
		hold.say += 1
		if hold.say == 4:
			G.fx.dome(b.global_position, 3.0, Color(.6, .9, 1), .3)
	_tone(Color(.42, .60, 1.05), .55 * u, .3)
	_mood(Color(.05, .12, .34), .50 * u, .4)
	hold.fx -= dt
	if hold.fx <= 0:
		hold.fx = .06
		G.fx.light(b.global_position, Color("7ad0ff"), 7 + u * 12, 2.5 + u * 4, .2)
		_glints(b, .9 + u * .8, 1 + int(u * 2.5), Color(1.1, 1.6, 1.8), .26, .007 + u * .006)
		if u > .4:
			_shake(.06 * u)
			if randf() < .3:
				wor.scatter("p_stone0", ground(pp() + _disc(3)) + Vector3(0, .2, 0), 1, 1, Vector3(0, 5, 0), .25, Color("a8a090"))


func _say(s: String, k := 1.0) -> void:
	G.fx.text(own.mid() + Vector3(0, 1.45 * own.size, 0), s, Color("c8f0ff"), k)


func _release() -> void:
	if hold.get("id", "") != "kame":
		super()
		return
	var H := hold
	hold = {}
	var z := clampf(H.t / 2.4, .15, 1.0)
	if H.has("ball") and is_instance_valid(H.ball):
		H.ball.queue_free()
	if not own.dead:
		_haaa(z)


## where you look, without the shaking
func _steady() -> Vector3:
	return -(Basis.from_euler(Vector3(own.pitch, own.yaw, 0)) * own.tilt).z


## is the moon what you are pointing at, with nothing in between?
func _at_moon() -> bool:
	var m: Vector3 = G.main.sky.moon_pos()
	if G.luna.space > .05:      # from too close it would be a different shot altogether
		return false
	var w: float = .080 if G.luna.fell == null else G.luna.wide()
	if ghost:
		return (own.aim_pos() - own.mid()).normalized().angle_to(m) < w + .06
	return _steady().angle_to(m) < w + .008 and own.aim_pos().distance_to(own.eye.origin) > 190.0


func _haaa(z: float) -> void:
	_snd("ray", 6, .8)
	_snd("whoosh_big", 4, .6)
	_mood(Color(.05, .16, .50), .65, 2.0 + z)
	_tone(Color(.40, .60, 1.12), .45, 1.6 + z)
	var R := .45 + z * 1.15
	var big: float = own.size
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var life := .9 + z * 2.3
	_back_off(1.0 + z * 1.6, life + .5, .6 + z * 1.5, .3 + z * .9)   # over the shoulder, so that you see it go
	if z > .55:
		_ink(own.mid() + d * 1.4, [[1, Color(.93, .99, 1), Color(.02, .06, .25), .07], [3, Color(.12, .55, 1), Color(.01, .04, .20), .06]])
	_flash(Color(.75, .93, 1), .25 + z * .2)
	_say("HAAAAA!" if z > .6 else "HA!", 1.0 + z * .4)
	# one bright river, and the shine around it
	var tube: Mesh = G.fx.lathe("kame", func(_u): return 1.0, 1.0, 36, 40)
	var ls := []
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(tube, G.shader_mat("beam", {"veil": float(i), "hot": Color(1, 1, 1), "mid": Color(.30, .80, 1), "edge": Color(.04, .30, 1)}))
		m.extra_cull_margin = 200
		ls.append(m)
	var fan := _fan(tube, [Color(1, 1, 1), Color(.30, .80, 1), Color(.04, .30, 1)])
	var core := _ball(_plain(Color(1.6, 1.8, 1.9)))      # at the hands
	var halo := _glow(Color(.25, .70, 1), 1.0, 2.4)
	var head := _ball(_plain(Color(1.6, 1.8, 1.9)))      # at the far end
	var hh := _glow(Color(.20, .62, 1), 1.6, 1.8)
	var curls := []                                          # what it drags round with it
	for i in 5:
		var m: MeshInstance3D = G.fx.mi(_curl_mesh(), _plain([Color(.75, 1.4, 1.7), Color(.25, .70, 1.2)][i % 2]))
		m.extra_cull_margin = 60
		curls.append(m)
	var L := 0.0
	var t := 0.0
	var tk := 0.0
	var gk := 0.0
	var dug := 0
	var e := Vector3.ZERO
	var sky = G.main.sky
	var beaten := false
	var touch := false      # the moon is a long way off, but not too far
	while t < life and not own.dead:
		await frame()
		var dt := tick()
		t += dt; tk -= dt; gk -= dt
		own.cast_k = "blast"
		own.cast_n = .56
		own.cast_t = .42
		var f: Vector3 = own.facing()
		var o: Vector3 = own.mid() + (f * 1.05 + Vector3(0, -.04, 0)) * big
		d = d.slerp((own.aim_pos() - o).normalized(), minf(1, dt * 9)).normalized()
		var up_there: bool = sky.moon_there() and _at_moon()
		if up_there:
			var m: Vector3 = G.player.cam.global_position + sky.moon_pos() * sky.FAR
			var k: Vector3 = own.eye.origin + _steady() * m.distance_to(own.eye.origin) if not ghost else m
			d = (k - o).normalized()
			L = minf(L + dt * 1100, m.distance_to(o) - sky.SIZE * .9)
			e = o + d * L
			if L >= m.distance_to(o) - sky.SIZE and sky.moon_up() and not ghost:
				var busy: bool = G.luna.crowd()      # somebody is up there, and ought to have a moment to take it in
				sky.smash((k - own.eye.origin).normalized(), busy)
				G.net.tell("moon", [(k - own.eye.origin).normalized(), busy, G.luna.hit])
				if busy:
					G.luna.dig_hit((k - own.eye.origin).normalized())
			if sky.moon_dead:
				touch = true
				life = maxf(life, t + maxf(.3, (sky.BURST - sky.mt) / sky.pace + .3))   # and it holds until the job is done
		else:
			L = minf(L + dt * 190, 190)
			e = ter.ray(o, d, L, false)
		var at_end := not up_there and e.distance_to(o) < L - .5
		if not up_there:
			var cl: Dictionary = G.main.clash.meet(self, o, e, d, R, 1.0 * (.6 + .6 * z), [Color(1.6, 1.8, 1.9), Color(.30, .80, 1)])
			if cl.has("lost"):
				beaten = true
				break
			if cl.has("at"):      # something as strong is coming the other way: it holds until one of them gives in
				life += dt
				d = cl.d
				e = cl.at
				L = o.distance_to(e)
				at_end = false
			elif cl.has("to"):
				d = cl.d
				life = maxf(life, t + .9)
		if at_end:
			L = e.distance_to(o)
		var ln := maxf(1.0, o.distance_to(e))
		var b := Basis(Quaternion(Vector3.UP, d))
		var w := R * minf(1.0, t * 9) * (1.0 if t < life - .25 else maxf(.02, (life - t) * 4)) * (1.0 + .04 * sin(t * 60))
		for i in 2:
			var ww: float = w * (1.0 + i * 1.5)
			ls[i].global_transform = Transform3D(b * Basis.from_scale(Vector3(ww, ln, ww)), o)
			ls[i].material_override.set_shader_parameter("len", ln)
			ls[i].material_override.set_shader_parameter("noz", 3.0 * big + z * 2.0)
			ls[i].material_override.set_shader_parameter("thin", .42)
		var cs := (.17 + z * .15) * big * minf(1.0, t * 12) * (1.0 + .06 * sin(t * 55)) * smoothstep(life, life - .2, t)
		_fan_lay(fan, e, d, w, R)
		core.global_position = o
		core.scale = Vector3.ONE * maxf(cs, .01)
		halo.global_position = o
		halo.scale = Vector3.ONE * maxf(cs, .01) * 2.5
		head.global_position = e
		head.scale = Vector3.ONE * w * (1.25 if not touch or not up_there else 5.0)
		hh.global_position = e
		hh.scale = Vector3.ONE * w * (4.6 if not touch or not up_there else 20.0)
		for i in 5:
			var run := minf(ln, 90.0)
			var x := fmod(t * 70.0 + i * 18.0, 90.0)
			curls[i].visible = x + 9.0 < run
			var cw := w * (1.35 + .35 * sin(i * 2.4))
			curls[i].global_transform = Transform3D(b * Basis(Vector3.UP, i * 1.9 + t * 7.0) * Basis.from_scale(Vector3(cw, 9.0, cw)), o + d * x)
		_shake(.14 + z * .16)
		if gk <= 0:
			gk = .22
			_hoop(o + d * 1.5, d, w * .9, w * 2.3, .30, Color(.6, .92, 1), 9.0, .10)
			G.fx.dust(ground(pp()) - f * .8, .8)
		if tk > 0:
			continue
		tk = .08
		if not ghost and not own.air:
			own.vel -= d * Vector3(1, 0, 1) * 1.0 * z
		G.fx.light(o + d * .8, Color("a8e4ff"), 12, 7, .15)
		G.fx.light(o + d * 9, Color("8ad8ff"), 30, 8, .15)
		G.fx.light(e, Color("8ad8ff"), 34, 8, .15)
		G.fx.streaks(o, "water", 5, 30, .22, .3, -d + G.rv(.5))
		G.fx.burst(e, "water", 14, 18, .4, .5)
		_fan_hit(fan, o, e, R, "light", 70 + 70 * z, d)
		wor.scatter("p_stone0", ground(pp() + _disc(3.6)) + Vector3(0, .2, 0), 1, 2, Vector3(0, 7, 0), .3, Color("a8a090"))
		for q in foes(o + d * ln * .5, ln * .5 + 4):
			if Geometry3D.get_closest_point_to_segment(q.mid(), o, e).distance_to(q.mid()) < R * 1.35 + q.rad:
				mag.strike(q, S("light", 70 + 70 * z, 1, [], "water"), 1, d * 11 + Vector3(0, 2, 0), true)
		var x := 5.0
		while x < minf(ln, 190.0):
			var q := o + d * x
			var gap = q.y - ter.h(q.x, q.z)
			if gap < R + 5:
				wor.hurt(q, R + .8, 200, "light", d * 10)
			if gap < R * 1.8:
				ter.crater(q, R * 1.4, .6, .04)
				ter.daub(q, R * 2.0, 0, 1.0)
			x += R * 1.9 + 1.0
		if at_end:
			dug += 1
			if dug % 2 == 0:   # and on through
				ter.bore(e - d * 1.5, e + d * (5.0 + z * 4.0), R * 1.5 + 1.0, R * 1.5 + .6, .10)
			ter.daub(e, 5 + z * 4, 0, 1.0)
			wor.hurt(e, 4 + z * 4, 260, "light", d * 12)
			G.fx.puffs(e, 2.4 + z * 2, "water", 4, .7, Color(.55, .7, .85))
			for q in foes(e, 5 + z * 4):
				mag.strike(q, S("light", 60), 1, d * 9 + Vector3(0, 6, 0), true)
			wor.scatter("p_stone0", e, 2, 14, Vector3(0, 9, 0), .8, Color("a8a090"))
	for q in ls + fan + curls + [head, hh, core, halo]:
		q.queue_free()
	if touch or beaten:   # it has gone off up there, not down here
		return
	var k := 6.0 + z * 13.0
	_flash(Color(.85, .96, 1), .2 + z * .3)
	G.fx.boom(e, k * (.42 if z > .55 else 1.0), "water", "ice")
	if z > .55:
		_inferno(e, k * .85, [Color(.95, 1, 1), Color(.22, .68, 1), Color(.08, .13, .36)], 4.2, false)
		_fling(e, 8, 26, "water", .35, 1.8)
	for i in 2:
		_hoop(e + Vector3(0, 1, 0), Vector3(G.to(.3), 1, G.to(.3)), 3, k * (3.4 + i), .8 + i * .3, Color(.5, .85, 1), 0.0, .16)
	G.fx.ring(e, k * 2.4, "water", .9, .14)
	G.fx.dome(e, k * 1.8, Color("a8e8ff"), .6)
	Sfx.at("boom_l", e, 7, .8)
	ter.crater(e, k * .9, k * .4, .25)
	ter.daub(e, k * 1.4, 0, 1.0)
	wor.hurt(e, k * 1.2, 700, "light")
	for q in foes(e, k * 1.4):
		mag.strike(q, S("light", 300 + 700 * z), 1, (q.global_position - e).normalized() * 22 + Vector3(0, 13, 0))


## one thin curl of water round a pipe, a turn and a bit, pointed at both ends
func _curl_mesh() -> Mesh:
	if G.fx.meshes.has("curl"):
		return G.fx.meshes["curl"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var u := i / 48.0
		var a := u * TAU * 1.2
		var h := sin(u * PI) * .075
		var c := Vector3(cos(a), 0, sin(a))
		st.add_vertex(c * (1.0 - h) + Vector3(0, u, 0))
		st.add_vertex(c * (1.0 + h) + Vector3(0, u, 0))
	G.fx.meshes["curl"] = st.commit()
	return G.fx.meshes["curl"]
