extends "res://scripts/legends.gd"
## The spectacular half of the legends: sky, sea, storms, drawn lines and things that wake up.
const SELF := ["overdue", "barge", "walkoff", "fly", "titan", "giant", "haste", "invis", "phoenix", "mist", "blink", "timestop", "rewind", "turnsky", "fairsky", "clones", "keep", "moon", "feather", "rainbow", "cleave", "tidebind", "stonecall", "telek", "nuke", "supernova", "zeus", "shrine", "kame", "sparrow", "punch", "flurry", "blackhole", "furnace", "hollow"]
const Line := preload("res://scripts/line.gd")
var free := false        # the last cast was only the first half of a spell
var rb = null            # first end of a rainbow, waiting for the second
var rb_n: Node3D
var roads := []
var ink_n: MeshInstance3D
var moon_busy := false


## a clone does what you just did, in its own way
func mimic(s: Dictionary, n: Node3D, i: int, aim: Vector3) -> void:
	var o: Dictionary = s.duplicate()
	o.dmg *= .5
	var a := i * TAU / 3 + G.now
	if s.leg == "":
		mag.cast(o, n.global_position + Vector3(0, 1.4, 0), aim, true, n)
		return
	G.fx.burst(n.global_position + Vector3(0, 1.4, 0), s.el, 10, 4, .22, .4)
	if s.leg in SELF:
		return
	if s.leg == "breath":
		var from: Vector3 = n.global_position + Vector3(0, 1.4, 0)
		var d := (aim - from).normalized()
		G.fx.streaks(from, "fire", 6, 34, 1.0, .4, d)
		G.fx.puffs(from + d * 4, 1.0, "fire", 4, .45)
		for c in foes(from + d * 6, 5):
			mag.strike(c, S("fire", 8), 1, d * 3, true)
		return
	await G.wait(.3 + .35 * i)
	if is_instance_valid(n):
		copy = true
		call("_" + s.leg, n.global_position + Vector3(0, 1.4, 0), aim + Vector3(cos(a), 0, sin(a)) * 9.0)
		copy = false


## keeps a held spell alive while its slot is cooling down
func touch(id: String) -> void:
	if hold.get("id", "") == id:
		hold["seen"] = Time.get_ticks_msec()


func _portal(r: float, el: String, hole := 1.0, spin := .5) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2
	q.orientation = PlaneMesh.FACE_Y
	var c: Array = G.fx.pal(el)
	var m: ShaderMaterial = G.shader_mat("portal", {"hot": c[0], "mid": c[1], "deep": Color(c[2]).lerp(Color(.04, .02, .16), .75), "hole": hole, "spin": spin, "open": .02})
	var n: MeshInstance3D = G.fx.mi(q, m)
	n.scale = Vector3.ONE * r
	G.fx.tween_mat(m, "open", .02, 1.0, .55)
	return n


# ------------------------------------------------------------ the sky
func _starfall(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	G.main.sky.starry(16.0)
	_mood(Color(.08, .06, .26), .45, 14)
	_snd("legend", -9, .55)
	await G.wait(1.5)
	G.fx.decal(p, 18, 0, "arcane", 8, .9, 1.5)
	for i in 44:
		await G.wait(lerpf(.36, .11, minf(1, i / 12.0)))
		if i % 2 == 0:   # and all across the sky, more of them, just for the sight of it
			_streak_star(own.cam.global_position + Vector3(G.to(650), randf_range(260, 480), G.to(650)))
		var q := p + _disc(17)
		var c = mag.mark(q, 8)
		if c:
			q = c.global_position
		var d := Vector3(-.34 + G.to(.07), -1.0, .26 + G.to(.07)).normalized()
		var b: Node3D = mag.shoot(ground(q) - d * 190, d * 105, S(["light", "arcane"][i % 2], 85), 1, 3.6, .7)
		b.life = 4
		G.fx.trail(b, ["light", "arcane"][i % 2], .55, 46, .5)
		Sfx.at("light", q, -5, 1.0 + (i % 9) * .06)


func _streak_star(a: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = a
	G.fx.trail(n, "light", 1.5, 26, .55)
	var tw := create_tween()
	tw.tween_property(n, "global_position", a + Vector3(-130, -90, 100) * randf_range(.8, 1.7), .9)
	tw.tween_callback(n.queue_free)


func _lance(_f: Vector3, aim: Vector3) -> void:
	_mood(Color(.26, .17, .06), .7, 7.5)
	var p := ground(aim)
	# the gate opens ahead of you, low enough to watch, and the needle comes down at a slant
	var ahead: Vector3 = p - pp()
	ahead.y = 0
	ahead = ahead.normalized() if ahead.length() > 1.0 else own.facing()
	var off := ahead * 46.0 + Vector3(0, 35, 0)
	var tilt := Basis(Quaternion(Vector3.UP, off.normalized()))
	_snd("legend", -8, 1.25)
	G.fx.decal(p, 8, 0, "light", 1.7, 1.1, 2.0)
	var gates := []
	for i in 4:   # rings of runes line up like a gun barrel
		var g := _portal([17.0, 12.0, 8.5, 6.0][i], "light", 1.0 if i == 0 else 0.0, .5 * (1 if i % 2 == 0 else -1.6))
		g.global_position = p + off * (1.0 - i * .155)
		g.global_basis = tilt * Basis.from_scale(Vector3.ONE * [17.0, 12.0, 8.5, 6.0][i])
		gates.append(g)
		Sfx.at("time", p + Vector3(0, 20, 0), 4, 1.0 + i * .25)
		await G.wait(.24)
	await G.wait(.45)
	var pil := []
	for i in 3:
		var f := func(t): return 1.0 + .5 * pow(1.0 - t, 14.0)
		var m: MeshInstance3D = G.fx.mi(G.fx.lathe("lance", f, 1.0, 32, 24), G.fx.swirl_mat(G.fx.pal("light"), {"rep": Vector2(3, 7), "scroll": Vector2(.6, 3.5 + i * 2), "twist": 2.0 - i * 3, "cut": [.16, .40, .58][i], "fade_a": 0.0, "fade_b": .02, "power": 3.0 - i * .8}), p)
		m.extra_cull_margin = 200
		pil.append(m)
	_snd("ray", 2, .7)
	Sfx.at("boom_l", p, 5, 1.2)
	_ink(p, [[1, Color(1, .99, .92), Color(.16, .09, .0), .09], [3, Color(1, .74, .16), Color(0.10, 0.07, 0.03), .07]])
	_flash(Color(1, .95, .75), .5)
	G.fx.boom(p, 8, "light")
	_shake(.8, p)
	var top := p + off
	var t := 0.0
	var tk := 0.0
	var rk := 0.0
	while t < 5.5:
		await frame()
		var dt := tick()
		t += dt; tk -= dt; rk -= dt
		p = ground(p.move_toward(ground(own.aim_pos()), dt * 16))
		top = top.lerp(p + off, minf(1, dt * 1.6))
		var d := top - p
		var lean := Basis(Quaternion(Vector3.UP, d.normalized()))
		for i in 3:
			var w: float = [1.7, 2.7, 4.2][i] * minf(1, t * 7) * (1.0 + .10 * sin(t * 40 + i))
			pil[i].global_position = p - Vector3(0, 1, 0)
			pil[i].global_basis = lean * Basis.from_scale(Vector3(w, d.length() + 1, w))
		for i in 4:
			gates[i].global_position = p.lerp(top, 1.0 - i * .155)
			gates[i].global_basis = lean * Basis.from_scale(Vector3.ONE * [17.0, 12.0, 8.5, 6.0][i] * (1.0 + .02 * sin(t * 30 + i)))
		_shake(.22, p)
		if rk <= 0:
			rk = .5
			G.fx.ring(p, 11, "light", .55, .3)
			G.fx.decal(p, 5.5, 5, "fire", 7)
		if tk <= 0:
			tk = .12
			G.fx.light(p + Vector3(0, 3, 0), Color("ffe6a0"), 32, 8, .2)
			ter.crater(p, 3.4, .9, .2)
			ter.daub(p, 4.4, 0, 1.0)
			G.fx.burst(p + Vector3(0, .5, 0), "light", 12, 16, .5, .6)
			G.fx.puffs(p + Vector3(0, .5, 0), 2.6, "light", 4, .6, Color(.6, .5, .4))
			wor.hurt(p + Vector3(0, 1, 0), 4.5, 130, "light")
			wor.fire.spark(p, 4)
			wor.scatter("p_stone0", p + Vector3(0, 1, 0), 2, 12, Vector3(0, 9, 0), .5)
			for c in foes(p + Vector3(0, 1, 0), 4.2):
				mag.strike(c, S("light", 42), 1, Vector3(0, 6, 0), true)
	for m in pil:
		var tw := create_tween()
		tw.tween_property(m, "scale", Vector3(.02, m.scale.y, .02), .25)
		tw.tween_callback(m.queue_free)
	G.fx.boom(p, 10, "light")
	for i in 4:
		G.fx.tween_mat(gates[i].material_override, "open", 1.0, .02, .5, .1 * (3 - i))
		G.fx.free_later(gates[i], .62 + .1 * (3 - i))


## the moon that hangs in the sky is the one that comes down, as large as it is, and whoever is standing on it comes along
func _moon(_f: Vector3, aim: Vector3) -> void:
	const FALL := 8.0
	var sky = G.main.sky
	var L = G.luna
	if sky.moon_dead or sky.mt > 0:
		_toast("There is no moon left to pull down. Unmake the Hour would bring it back", Color("c8d4ff"))
		if not ghost:
			Sfx.ui("deny", -8)
		free = true
		return
	if moon_busy or L.fell != null:
		_toast("The moon is already on its way", Color("c8d4ff"))
		free = true
		return
	if not ghost and not L.risen():
		_toast("The moon is not up. It rises when the sun goes down" if not L.on else "The land you came from is turned away right now. It comes round again", Color("c8d4ff"))
		Sfx.ui("deny", -8)
		free = true
		return
	moon_busy = true
	var p := ground(L.down(aim))
	sky.starry(30.0)
	_snd("horn", 0, .5)
	_back_off(5.0, 11.0, 0.0, 1.0)
	if L.on:
		G.ui.banner("The moon is falling", "And you are standing on it", Color("ffb080"))
	await G.wait(1.25)
	if sky.moon_dead or L.fell != null:
		moon_busy = false
		return
	L.pull(p)
	# it works itself loose first
	var t := 0.0
	Sfx.ui("rubble", 4, .45)
	while t < 1.2:
		await frame()
		t += tick()
		L.fell = L.fell_from + G.rv(1.0) * 14.0 * t
		G.fx.shake(.10 + t * .12)
	G.fx.flash(Color(1, .80, .62), .3)
	Sfx.ui("boom_l", 0, .6)
	Sfx.ui("whoosh_big", 4, .4)
	t = 0.0
	var off := Vector3.ZERO
	var kept := false
	var pulls := false
	var bits := 0.0
	const UPW := Vector3.UP
	while t < FALL:
		await frame()
		var dt := tick()
		if L.fell == null:      # the world began again
			moon_busy = false
			return
		if sky.moon_dead:       # shot out of the sky on its way. It stays where it is while it breaks
			moon_busy = false
			return
		var under: Vector3 = L.fell - UPW * L.R
		var mt := _borne(under - L.nose * 20.0, L.nose, 20.0, 1.3, [Color(1.8, 1.3, .7), Color("ffa050")], dt) if t > FALL * .55 else 0
		if mt == 1:      # four hands on it, and it does not get any further
			var was_: Vector3 = L.fell
			L.fell = held_at + L.nose * 20.0 + UPW * L.R
			off = L.fell - L.lower(_left(t / FALL))
			L.heat = lerpf(L.heat, .8, minf(1.0, dt * 2.0))
			if was_.distance_to(L.fell) > 60.0:
				L.fell = was_.move_toward(L.fell, 60.0)
			continue
		if mt == 2:
			kept = true
			break
		t += dt
		off = off.lerp(Vector3.ZERO, 1.0 - exp(-dt * 6.0))
		var u := minf(t / FALL, 1.0)
		L.fell = L.lower(_left(u)) + off
		L.heat = smoothstep(.16, .70, u)
		Sfx.hum("moonfall", "amb_volcano", lerpf(-16.0, 5.0, u), lerpf(.45, .8, u))
		G.fx.shake(.05 + u * u * .42)
		if not pulls and t > FALL - 3.6:
			pulls = true
			mag.field(p + Vector3(0, 14, 0), 36, 26, 0, 24, 3.6)
		bits -= dt
		if bits < 0 and u > .42 and not L.on:      # what it loses on the way comes down before it
			bits = lerpf(.45, .14, u)
			_bit(G.player.cam.global_position if G.player.cam.global_position.distance_to(p) < 500.0 else p)
	if kept:      # back where it belongs, a good deal faster than it came
		Sfx.ui("whoosh_big", 8, .5)
		G.fx.flash(Color(.85, .9, 1), .5)
		var s0: Vector3 = L.fell
		var h0: float = L.heat
		t = 0.0
		while t < 1.9 and L.fell != null:
			await frame()
			t += tick()
			var u := 1.0 - pow(1.0 - minf(t / 1.9, 1.0), 2.4)
			L.fell = s0.lerp(L.home + L.dir() * L.DIST, u)
			L.heat = h0 * (1.0 - smoothstep(0.0, .5, u))
		L.let_go()
		moon_busy = false
		return
	Sfx.ui("nuke", 4, .8)
	Sfx.ui("boom_l", 6, .4)
	G.fx.comic(p, [[1, Color(1, .96, .84), Color(.16, .02, .02), .10], [2, Color(.10, .01, .02), Color(1, .62, .20), .09], [3, Color(.95, .32, .08), Color(0.10, 0.01, 0.02), .07]])
	G.fx.flash(Color(1, .95, .85), 1.3)
	G.fx.ripple = .01
	G.fx.shake(1)
	G.fx.hitstop = .14
	L.crashed(G.net.me if not ghost and G.net.live else 0 if not ghost else G.main.clash.number(self))
	await frame()      # one thing at a time: it is a lot of work, and the flash covers it
	_inferno(p, 125, [Color(1, .93, .66), Color(1, .42, .09), Color(.20, .07, .09)], 6.5, true)
	G.fx.mood(Color(.40, .10, .04), .55, 4.5)
	_fling(p, 22, 74, "fire", 1.5, 3.2)
	await frame()
	if not ghost:
		ter.impact(p, 235.0, 52.0)
	await frame()
	for i in 4:
		G.fx.ring(p, 160 + i * 130, "fire", 1.7 + i * .5, .16 - i * .03)
	G.fx.boom(p + Vector3(0, 3, 0), 16, "fire")
	for i in 20:
		var q := i * TAU / 20
		G.fx.puffs(ground(p + Vector3(cos(q), 0, sin(q)) * 190) + Vector3(0, 4, 0), 30, "earth", 5, 4.6, Color(.46, .30, .28), .5, -.4)
	for c in foes(p, 250):
		var l: float = c.global_position.distance_to(p)
		mag.strike(c, S("fire", 1200), clampf(1.15 - l / 100, .25, 1) if l < 84 else lerpf(.05, .02, (l - 84) / 166), (c.global_position - p).normalized() * 36 + Vector3(0, 17, 0))
	var pl := pp().distance_to(p)
	if pl < 260 and not L.on and pp().y < 5000:      # the ground goes, and you go with it
		own.vel += ((pp() - p) * Vector3(1, 0, 1)).normalized() * lerpf(46.0, 14.0, pl / 260.0) + Vector3(0, lerpf(34.0, 9.0, pl / 260.0), 0)
		own.air = true
		own.states["leapt"] = G.now + 9.0
	wor.scatter("p_stone0", p + Vector3(0, 3, 0), 60, 70, Vector3(0, 24, 0), 3.4, Color("a89aa4"))
	# outwards, ring by ring: most of it is simply gone
	if not ghost:
		for i in 12:
			await frame()
			G.net.op(1, "wipe_", [p, i * 21.0, (i + 1) * 21.0, Vector3.ZERO, -2.0])
		await frame()
		wor.hurt(p, 225, 900, "earth")
	moon_busy = false
	if ghost or actor != null:
		return
	# and what flew furthest comes down last
	for i in 9:
		await G.wait(randf_range(.12, .5))
		var o := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(290.0, 430.0)
		_late(p + o, randf_range(7.0, 15.0))


func _late(c: Vector3, r: float) -> void:
	var to := ground(c)
	var v := (to - (to + Vector3(G.to(60.0), 190.0, G.to(60.0)))) / 1.6
	_scrap(to - v * 1.6, v, "fire", r * .22, 1.7)
	await G.wait(1.6)
	G.fx.boom(to + Vector3(0, 1, 0), r * .7, "fire")
	G.fx.ring(to, r * 2.4, "earth", .7, .15)
	G.fx.shake(.25, to)
	ter.crater(to, r, r * .42)
	wor.hurt(to, r * 1.3, 500, "earth")


## how far it still has to go. Something that size never seems to hurry
func _left(u: float) -> float:
	return (1.0 - u) * .45 + (1.0 - u) * (1.0 - u) * .55


func _bit(c: Vector3) -> void:
	var to := ground(c + _disc(95.0))
	var v := Vector3(G.to(16.0), -92.0, G.to(16.0))
	_scrap(to - v * 1.5, v, "fire", randf_range(.5, 1.3), 1.5)
	await G.wait(1.5)
	G.fx.boom(to + Vector3(0, .6, 0), randf_range(1.6, 3.4), "fire")
	G.fx.shake(.12, to)


# ------------------------------------------------------------ storms and seas
func _tornado(_f: Vector3, aim: Vector3) -> void:
	var p := aim - pp()   # never right on top of you
	p.y = 0
	p = ground(pp() + p.normalized() * maxf(p.length(), 26.0))
	var H := 82.0
	var R := 11.0
	var LIFE := 13.0
	_mood(Color(.24, .25, .34), .85, LIFE + 1)
	var el := "wind"
	var cols := [Color("fffaf0"), Color("cdbfb0"), Color("857a8e")]
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	var shells := []
	for i in 5:
		var k: float = [.40, .72, 1.0, 1.28, 1.0][i]
		var f: Callable
		if i < 4:
			f = func(t): return (.11 + .15 * t + .52 * pow(t, 2.6) + .75 * smoothstep(.82, 1.0, t)) * k
		else:
			f = func(t): return .25 + 1.15 * pow(1.0 - t, 1.6) + .25 * t   # the skirt of dust
		var m: ShaderMaterial = G.fx.swirl_mat(cols, {"rep": Vector2(2.0 + i % 2, 1.6 + i * .5), "scroll": Vector2(-1.9 - i * .35, -.45), "twist": 3.6 - i * .5, "cut": [.22, .44, .53, .63, .60][i], "fade_a": .01, "fade_b": .10 if i < 4 else .55, "power": [1.0, 1.4, 1.7, 1.9, 1.4][i], "wob": 1.15})
		var q: MeshInstance3D = G.fx.mi(G.fx.lathe("bigtor%d" % i, f, 1.0, 48, 40), m, Vector3.ZERO, n)
		q.scale = Vector3(R, H, R) if i < 4 else Vector3(R * .62, 6.5, R * .62)
		q.extra_cull_margin = 100
		shells.append(m)
	# the cloud it hangs from
	var lid := Node3D.new()
	n.add_child(lid)
	lid.position.y = H
	var cm: ShaderMaterial = G.shader_mat("puff", {"hot": Color("6a6478"), "mid": Color("8a8296"), "smoke": Color("4a4560"), "hot_t": -1.0, "smoke_t": -.35, "power": 1.0})
	for i in 30:
		var a := i * 2.4
		var rr := 34.0 * sqrt((i + .5) / 30.0)
		var s: MeshInstance3D = G.fx.mi(G.fx.sphere(), cm, Vector3(cos(a) * rr, G.to(1.5) + rr * .10, sin(a) * rr), lid)
		s.scale = Vector3(9, 4.6, 9) * randf_range(.7, 1.2)
	for i in 3:
		var st: GPUParticles3D = G.fx.stream(n, ["wind", "nature", "earth"][i], 60, [.6, .4, .5][i], 1.3, 16.0, R * .7)
		st.position.y = 2.0 + i * 5
	# everything it has picked up so far
	var junk := []
	for i in 30:
		junk.append(_junk(n, ["rock_0", "log", "barrel", "crate", "bush", "fence", "haybale", "sign", "bush_dry"][i % 9], randf_range(.7, 1.5), randf()))
	var fl: Dictionary = mag.field(p, 38, 60, 74, 42, LIFE)
	var t := 0.0
	var tk := 0.0
	var s1 := 0.0
	var zap := 1.2
	while t < LIFE:
		await frame()
		var dt := tick()
		t += dt; tk -= dt; s1 -= dt; zap -= dt
		var c = mag.nearest(p, 50)
		var w: Vector3 = c.global_position if c else p + Vector3(cos(t * .6), 0, sin(t * .6)) * 12
		p = ground(p.move_toward(w, dt * 8.5))
		n.global_position = p
		fl.p = p
		var grow := minf(1, t * .9) * minf(1, (LIFE - t) * 1.1)
		n.scale = Vector3(grow, 1.0, grow).max(Vector3.ONE * .02)
		lid.scale = Vector3.ONE * maxf(.05, minf(1, t * 1.6) * minf(1, (LIFE - t) * .9))
		lid.rotation.y -= dt * 1.1
		_shake(.16, p)
		for q in junk:
			q.y = fmod(q.y + dt * q.up, 1.0)
			q.a -= dt * (7.5 - q.y * 4.0)
			var sway = Vector3(sin(q.y * 3.6 - G.now * 1.7), 0, cos(q.y * 3.13 - G.now * 1.7)) * 1.15 * q.y * R
			var rr: float = R * (.30 + .15 * q.y + .60 * pow(q.y, 2.6)) + q.off
			q.n.position = sway + Vector3(cos(q.a) * rr, q.y * H * .8, sin(q.a) * rr)
			q.n.rotation += Vector3(3.1, 2.3, 1.7) * dt
		if s1 <= 0:
			s1 = 1.2
			Sfx.at("whoosh_big", p, 10, randf_range(.5, .7))
		if zap <= 0:
			zap = randf_range(.5, 1.3)
			var g := ground(p + _disc(17))
			G.fx.bolt(p + Vector3(G.to(12), H - 4, G.to(12)), g, "storm", .5, .28, 5, .12)
			mag.impact(g + Vector3(0, .5, 0), S("storm", 70), 1, 2.6)
			Sfx.at("storm", g, 3, .8)
			_flash(Color(.85, .85, 1), .12)
		if tk <= 0:
			tk = .2
			var was := el
			if ter.h(p.x, p.z) < .1:
				el = "water"
			for e in wor.burning:
				if e.p.distance_to(p) < 14:
					el = "fire"
			for z in mag.zones:
				if z.p.distance_to(p) < 10:
					el = z.s.el
			if el != was:
				var c2: Array = G.fx.pal(el)
				for m in shells:
					m.set_shader_parameter("hot", c2[0]); m.set_shader_parameter("mid", c2[1]); m.set_shader_parameter("edge", c2[2])
				_shout({"fire": "Firenado!", "water": "Waterspout!", "ice": "Blizzard!", "storm": "Thundercone!"}.get(el, "It ate your spell!"), D.EL[el].mid)
			for e in wor.near(p, 9.0):   # roots and all
				if e.r > 0 and not e.has("solid") and e.k != "tree_ancient" and not e.k.begins_with("redrock") and randf() < .28 and junk.size() < 46:
					wor.vanish(e)
					G.fx.dust(e.p, 2.0)
					Sfx.at("treefall", e.p, 0, 1.2)
					junk.append(_junk(n, e.k, e.s, .02))
			wor.hurt(p + Vector3(0, 2, 0), 7.5, 45, el, Vector3(0, 16, 0))
			wor.hurt(p + Vector3(0, 7, 0), 9, 55, el, Vector3(0, 18, 0))
			ter.daub(p, 6.5, 2, .85)
			ter.crater(p, 6, .22, .1)
			mag.ground(p, 2.4, el)
			wor.scatter("p_stone0", p + _disc(6) + Vector3(0, 1, 0), 2, 8, Vector3(0, 13, 0), .7, Color("a08a78"))
			for q in foes(p + Vector3(0, 6, 0), 12):
				mag.strike(q, S(el, 26), 1, Vector3.ZERO, true)
	for i in mini(10, junk.size()):   # it lets go of everything at once
		var q: Vector3 = junk[i].n.global_position
		var c = mag.nearest(p + _disc(20), 26)
		var to: Vector3 = c.global_position if c else ground(p + _disc(32))
		var b: Node3D = mag.shoot(q, (to - q).normalized() * 38, S("earth", 70), 1, 3.4, .8)
		b.grav = 9
	G.fx.boom(p + Vector3(0, 3, 0), 9, "wind")
	n.queue_free()


func _junk(n: Node3D, k: String, s: float, y: float) -> Dictionary:
	var m := MeshInstance3D.new()
	m.mesh = G.mesh(k)
	m.scale = Vector3.ONE * s
	n.add_child(m)
	return {"n": m, "a": randf() * TAU, "y": y, "up": randf_range(.10, .24), "off": randf_range(-1.0, 4.0)}


## one grid the sea shader bends into a breaking wave
func _sea_mesh() -> Mesh:
	if G.fx.meshes.has("sea"):
		return G.fx.meshes["sea"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 73:
		for i in 97:
			st.set_uv(Vector2(i / 96.0, r / 72.0))
			st.add_vertex(Vector3(i / 48.0 - 1.0, 0, 0))
	for r in 72:
		for i in 96:
			var j := r * 97 + i
			for q in [j, j + 1, j + 97, j + 1, j + 98, j + 97]:
				st.add_index(q)
	G.fx.meshes["sea"] = st.commit()
	return G.fx.meshes["sea"]


func _tsunami(from: Vector3, aim: Vector3) -> void:
	var d := aim - from
	d.y = 0
	var far := clampf(d.length(), 24.0, 60.0)
	d = d.normalized()
	var side := d.cross(Vector3.UP)
	var mid_ := from + d * far
	_mood(Color(.05, .20, .42), .7, 5.5)
	_snd("whoosh_big", 4, .45)
	_snd("water", 3, .5)
	var W := 27.0
	var away := 33.0
	# two walls of sea, one from each side, closing on whatever is between them
	var walls := []
	for s in [-1.0, 1.0]:
		var n := Node3D.new()
		add_child(n)
		n.global_position = mid_ + side * s * away
		n.look_at(n.global_position - side * s)
		var ms := []
		for i in 2:
			var m: ShaderMaterial = G.shader_mat("sea", {"half_w": W * (1.0 - i * .12), "tall": .1, "curl": .1, "seed": i * .37 + randf()})
			var q: MeshInstance3D = G.fx.mi(_sea_mesh(), m, Vector3(0, 0, i * 13.0), n)
			q.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 120, 80))
			ms.append(m)
		var spray := []
		for i in 5:
			var st: GPUParticles3D = G.fx.stream(n, "water", 40, .55, .9, 7.0, 3.2)
			spray.append(st)
		walls.append({"n": n, "m": ms, "s": s, "spray": spray})
	var fish := []
	for i in 6:
		var f: Node3D = G.model("fish")
		add_child(f)
		f.scale = Vector3.ONE * 5.0
		f.visible = false
		fish.append([f, (i - 2.5) * W * .30 + G.to(2), randf() * 2.0, -1.0 if i % 2 else 1.0])
	var T := 3.1
	var t := 0.0
	var tk := 0.0
	var hit := {}
	while t < T:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var up := smoothstep(0.0, .9, t)
		away = 33.0 - 32.0 * pow(smoothstep(.55, T, t), 1.35)
		for w in walls:
			var c0: Vector3 = mid_ + side * w.s * away
			w.n.global_position = Vector3(c0.x, 0, c0.z)
			for i in 2:
				w.m[i].set_shader_parameter("tall", [17.0, 8.5][i] * up + .05)
				w.m[i].set_shader_parameter("curl", smoothstep(.6, T - .15, t) * [1.0, .7][i])
			for i in 5:
				var x: float = (i - 2) * W * .36
				w.spray[i].global_position = ground(c0 + d * x) + Vector3(0, 15.0 * up * (1.0 - pow(absf(x) / W, 3)), 0) - side * w.s * 3.0
				w.spray[i].emitting = up > .3
			for c in foes(c0, W + 4):
				var l: Vector3 = c.global_position - c0
				if absf(l.dot(side)) < 6.5 and absf(l.dot(d)) < W * .95 and l.y < 17:
					c.air = true
					c.vel = c.vel.lerp(-side * w.s * 24 + Vector3(0, 5, 0), minf(1, dt * 7))
					if hit.get(c, 0.0) < t:
						hit[c] = t + .6
						mag.strike(c, S("water", 130), 1, Vector3(0, 7, 0))
		for f in fish:
			var ph: float = fmod(t * .8 + f[2], 1.6)
			var g: Vector3 = ground(mid_ + side * f[3] * away + d * f[1])
			f[0].visible = ph < 1.0 and up > .7
			f[0].global_position = g + Vector3(0, 11.0 + sin(ph * PI) * 6.5, 0) - side * f[3] * (ph * 9.0 - 3.0)
			f[0].rotation = Vector3(ph * 3.0 - 1.4, atan2(-side.x * f[3], -side.z * f[3]), 0)
		_shake(.22 * up, mid_)
		if tk <= 0 and up > .4:
			tk = .18
			for w in walls:
				for i in range(-3, 4):
					var q := ground(mid_ + side * w.s * away + d * i * W * .27)
					wor.hurt(q + Vector3(0, 1.5, 0), 4.2, 60, "water", -side * w.s * 11)
					if i % 2 == 0:
						ter.pour(q - side * w.s * 2.0, 9.0, .55, -side * w.s * 6.0)
						ter.daub(q, 4.6, 0, -1.0)
						ter.daub(q, 4.0, 2, .28)
						G.fx.puffs(q - side * w.s * 5 + Vector3(0, .6, 0), 2.2, "water", 2, .8, Color(.85, .96, 1.0), .6, -1.0)
	# and shut
	for w in walls:
		w.n.queue_free()
	for f in fish:
		f[0].queue_free()
	_ink(mid_, [[1, Color(.94, 1, 1), Color(.02, .10, .24), .09]])
	_flash(Color(.75, .95, 1), .35)
	_shake(1.0, mid_)
	Sfx.at("splash", mid_, 9, .45)
	Sfx.at("boom_l", mid_, 5, .8)
	G.fx.ring(ground(mid_), 34, "water", 1.1, .3)
	for i in 7:   # and all of it has to go somewhere
		ter.pour(mid_ + d * (i - 3) * W * .30, 15.0, 6.5, side * (4.0 if i % 2 else -4.0), 9.0)
	for i in 9:
		var q := ground(mid_ + d * (i - 4) * W * .23)
		G.fx.puffs(q + Vector3(0, 2, 0), 5, "water", 7, 1.5, Color(.88, .97, 1.0), 1.4, -1.0)
		G.fx.burst(q + Vector3(0, 1, 0), "water", 34, 22, .6, 1.6)
		var f := func(k): return .55 + .45 * k + .5 * k * k
		var m: ShaderMaterial = G.fx.swirl_mat([Color.WHITE, Color("6ad8f0"), Color("1a6ab0")], {"rep": Vector2(2, 1.2), "scroll": Vector2(.2, -1.4), "cut": .36, "fade_b": .55, "power": 1.2})
		var jet: MeshInstance3D = G.fx.mi(G.fx.lathe("jet", f, 1.0, 20, 14), m, q)
		var hh := 22.0 - absf(i - 4) * 3.4
		jet.scale = Vector3(2.4, .5, 2.4)
		var tw := create_tween()
		tw.tween_property(jet, "scale", Vector3(3.4, hh, 3.4), .35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(jet, "scale", Vector3(4.6, hh * .25, 4.6), .75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_method(func(v): m.set_shader_parameter("prog", v), 0.0, .8, .75)
		tw.tween_callback(jet.queue_free)
		wor.hurt(q + Vector3(0, 2, 0), 6, 120, "water", Vector3(0, 14, 0))
		G.fx.decal(q, 7, 7, "water", 4.0, 0, 1.0)
	for c in foes(mid_, W):
		if absf((c.global_position - mid_).dot(side)) < 11:
			mag.strike(c, S("water", 220), 1, Vector3(0, 24, 0))


# ------------------------------------------------------------ drawn and built lines
func _cleave(_f: Vector3, _aim: Vector3) -> void:
	if _keep_hold("cleave"):
		_slowmo(.16)
		_mood(Color(.3, .36, .5), .6, 5)
		_snd("time", -4, 1.6)
		_toast("Keep holding and draw the cut. Let go to slice", Color("d8e4ff"))
		ink_n = Pin.new()
		ink_n.who = own
		ink_n.mesh = ImmediateMesh.new()
		ink_n.material_override = G.fx.swirl_mat([Color(2.4, 2.4, 2.4), Color("c8dcff"), Color("7a9aff")], {"rep": Vector2(1, 1), "scroll": Vector2(.4, .2), "cut": .12, "fade_a": .0, "fade_b": .0, "power": 2.6})
		ink_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ink_n)
		ink_n.extra_cull_margin = 400
		hold["air"] = []
		hold["raw"] = []
		hold["far"] = 0.0


## The stroke is drawn on your view, not on the world: a list of directions.
## The eye swings round you while you draw, so each of them is kept as a point at the distance of what you are drawing on:
## that way the beginning of the line is still over the same rock when you get to the end of it
func _trace() -> void:
	var l: Array = hold.raw
	var e: Vector3 = own.eye.origin
	var d: Vector3 = -own.eye.basis.z
	if l.size() < 700 and not hold.has("done") and (l.is_empty() or l[-1][1].angle_to(d) > .004):
		var near := _near()
		var q: Vector3 = ter.ray(e + d * near, d, 420.0, false)
		var far := q.distance_to(e)
		l.append([e, d, far if far < 415.0 else -1.0, ter.normal(q.x, q.z).y < .72])
		if l.size() % 5 == 0:
			_snd("hover", -16, 1.2 + l.size() * .008)
	var want: float = _depth(l)
	hold.far = want if hold.far <= 0 else lerpf(hold.far, want, .2)
	hold.air = l.map(func(v): return (v[0] + v[1] * hold.far - e).normalized())


## how far off the thing is that you are drawing on: cliffs if there are any, or else the ground
func _depth(l: Array) -> float:
	for cliff in [true, false]:
		var a := []
		for q in l:
			if q[2] > 0 and (q[3] or not cliff):
				a.append(q[2])
		if a.size() > (l.size() * .12 if cliff else 0.0):
			a.sort()
			return maxf(a[a.size() / 2], 8.0)
	return 150.0


## from the eye to just past you
func _near() -> float:
	return clampf(own.eye.origin.distance_to(own.mid()) + 1.0, 1.0, 40.0)


## The ways to carry a stroke through the land, the truest one first.
## Straight outwards from the eye is what you drew. But drawn from above that runs down into the ground, and nothing can ever come off;
## so then it goes in exactly where the line is and gets more level behind that
func _plans(K: Dictionary) -> Array:
	var H: Dictionary = Line.high(K)
	if H.is_empty():
		return []
	var e: Vector3 = K.e
	var f := Vector2(sin(H.yaw), -cos(H.yaw))
	var rt := Vector2(-f.y, f.x)
	var view := Vector2(H.yaw, H.half + .08)
	var hits := []
	var cliffs := []
	for i in 65:
		var d: Vector3 = Line.dir(K, i / 32.0 - 1.0)
		var q: Vector3 = ter.ray(e + d * K.near, d, 420.0, false)
		if q.distance_to(e) < 415.0:
			hits.append(q)
			if ter.normal(q.x, q.z).y < .72:
				cliffs.append(q)
	if hits.is_empty():
		return []
	var on := cliffs if cliffs.size() > 2 else hits
	var m := Vector3.ZERO
	for q in on:
		m += q / on.size()
	var none := PackedFloat32Array()
	none.resize(Line.N)
	var o := [{"p": Vector3(m.x, e.y + (m.x - e.x) * H.g.x + (m.z - e.z) * H.g.y, m.z), "g": H.g, "view": view, "bend": Line.bent(e, H.yaw, H.half, H.w, none)}]
	var down: float = H.g.dot(f)
	if down < -.02 and cliffs.size() > 2:
		for part in [.5, 1.0]:
			var s = down * (1.0 - part)
			var szz := 0.0
			var szy := 0.0
			for q in on:
				var z := Vector2(q.x - m.x, q.z - m.z)
				szz += z.dot(rt) * z.dot(rt)
				szy += z.dot(rt) * (q.y - m.y - z.dot(f) * s)
			var g = (f * s + rt * clampf(szy / maxf(szz, 1.0), -2.5, 2.5)).limit_length(3.2)
			var k := []
			for q in on:
				k.append([angle_difference(H.yaw, atan2(q.x - e.x, e.z - q.z)) / H.half, clampf(q.y - m.y - (q.x - m.x) * g.x - (q.z - m.z) * g.y, -18.0, 18.0)])
			k.sort_custom(func(a, b): return a[0] < b[0])
			o.append({"p": m, "g": g, "view": view, "bend": Line.bent(e, H.yaw, H.half, none, Line._table(k))})
	return o


## the middle of what a stroke runs over
func _amid(K: Dictionary) -> Vector2:
	var m := Vector2.ZERO
	var n := 0
	for i in 17:
		var d: Vector3 = Line.dir(K, i / 8.0 - 1.0)
		var q: Vector3 = ter.ray(K.e + d * K.near, d, 420.0, false)
		if q.distance_to(K.e) < 415.0:
			m += Vector2(q.x, q.z)
			n += 1
	return m / n if n > 0 else Vector2(K.e.x + K.c.x * 60, K.e.z + K.c.z * 60)


## the line leaves your view and flies outwards, looking the same all the way until it goes into something
func _throw(l: Array) -> void:
	var m: MeshInstance3D = G.fx.mi(ImmediateMesh.new(), G.fx.swirl_mat([Color(2.6, 2.6, 2.6), Color("d6e4ff"), Color("86a4ff")], {"rep": Vector2(1, 1), "scroll": Vector2(.4, .2), "cut": .10, "fade_a": .0, "fade_b": .0, "power": 2.6}))
	m.extra_cull_margin = 2000
	_strip(m.mesh, l, .010)
	m.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 2.6), own.eye.origin)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * 420.0, .30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(m.queue_free)


## a band along some directions, one metre from the eye
class Pin extends MeshInstance3D:
	var who   # stays exactly on their view, after everything else has moved
	func _init() -> void:
		process_priority = 999
	func _process(_dt: float) -> void:
		global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 2.6), who.eye.origin)


func _strip(im: ImmediateMesh, l: Array, w: float) -> void:
	im.clear_surfaces()
	if l.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in l.size():
		var d: Vector3 = l[i]
		var go: Vector3 = l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]
		var s := d.cross(go).normalized() * w * minf(1.0, minf(i, l.size() - 1 - i) * .12 + .04)
		var v := .1 + .8 * i / (l.size() - 1)   # past 1 there is nothing to see
		im.surface_set_uv(Vector2(0, v)); im.surface_add_vertex(d + s)
		im.surface_set_uv(Vector2(1, v)); im.surface_add_vertex(d - s)
	im.surface_end()


## off with its head
func _behead(L: Dictionary, o: Vector3, again := false) -> bool:
	var me := Vector2(o.x, o.z)
	var sl = T_slabs()
	var W: Dictionary = sl.weigh(L.p, L.g, PackedVector2Array(), 260.0, me, L.view, L.bend)
	if not W.parts.any(_worth):
		return false
	var id: int = ter.slice(o + Vector3(0, 1, 0), L.p, L.g, PackedVector2Array(), 260.0, L.view, true, L.bend, again)
	_shout("Clean through", Color("d8e4ff"))
	var hit := {}
	var level := true
	for k in sl.live.keys():
		var S: Dictionary = sl.live[k]
		if S.cut != id:
			continue
		level = level and S.still
		S.boss = _landed.bind(S)
		for c in foes(S.mid, S.r):
			if hit.has(c):
				continue
			var q: Vector3 = c.mid()
			if absf(q.y - sl.flat(S, q.x, q.z)) < 2.5:
				hit[c] = true
				wor.edge = wor.halves.plane(q, Vector3(-L.g.x, 1, -L.g.y))
				mag.strike(c, self.S("metal", 480), 1, G.rv(6) + Vector3(0, 9, 0))
				wor.edge = null
	if level:
		_toast("Too level to slide: it sits right where it was. Slant the cut and gravity does the rest", Color("d8e4ff"))
	return true


## a piece of land that is loose, and enough of one to bother
func _worth(q: Dictionary) -> bool:
	return not q.held and q.peak >= 3.0 and q.cells >= 8


func T_slabs():
	return G.terrain.slabs


## so much of a mountain, on so little
func _landed(c: Dictionary, p: Vector3, S: Dictionary) -> void:
	wor.hit_builds(p, c.r * .9, 700, c.v * .6 + Vector3(0, 5, 0))
	for e in foes(p, c.r * 1.5 + 4):
		var q: Vector3 = e.global_position
		var out := Vector3(q.x - p.x, 0, q.z - p.z).normalized()
		if Vector2(q.x - p.x, q.z - p.z).length() < c.r * 1.1:
			mag.strike(e, self.S("earth", 900), 1, out * 20 + Vector3(0, 12, 0))
		else:
			mag.strike(e, self.S("earth", 60), 1, out * 12 + Vector3(0, 9, 0))


func _draw_ink() -> void:
	_trace()
	_strip(ink_n.mesh, hold.air, .007)


## the same line on the ground, for shapes that a flat cut cannot follow
func _on_ground(l: Array) -> Array:
	var e: Vector3 = own.eye.origin
	var near := _near()
	var o := []
	var long := 0.0
	for d in l:
		var q: Vector3 = ter.ray(e + d * near, d, 160.0, false)
		if q.distance_to(e) > near + 158.0:
			continue
		if o.is_empty():
			o.append(ter.at(q))
		while long < 260 and Vector2(o[-1].x - q.x, o[-1].z - q.z).length() > 1.2:
			var s := Vector2(q.x - o[-1].x, q.z - o[-1].z).normalized() * 1.2
			o.append(ter.at(o[-1] + Vector3(s.x, 0, s.y)))
			long += 1.2
	return o


## a flat or standing strip that follows points on the ground
func _ribbon(im: ImmediateMesh, pts: Array, w: float, y: float, tall: float) -> void:
	im.clear_surfaces()
	if pts.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var d: Vector3 = pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
		d.y = 0
		var s := d.cross(Vector3.UP).normalized() * w
		var e := minf(1.0, minf(i, pts.size() - 1 - i) * .4 + .1)
		var p: Vector3 = pts[i] + Vector3(0, y, 0)
		if tall > 0:
			im.surface_set_uv(Vector2(i * .16, 0)); im.surface_add_vertex(p)
			im.surface_set_uv(Vector2(i * .16, 1)); im.surface_add_vertex(p + Vector3(0, tall * e, 0))
		else:
			im.surface_set_uv(Vector2(0, .1 + i * .2)); im.surface_add_vertex(p + s * e)
			im.surface_set_uv(Vector2(1, .1 + i * .2)); im.surface_add_vertex(p - s * e)
	im.surface_end()


## a slit along the line, as thin as the land allows
func _sever(pts: Array) -> void:
	var from: Vector3 = pts[0]
	for i in range(1, pts.size()):
		var to: Vector3 = pts[i]
		if Vector2(to.x - from.x, to.z - from.z).length() < 4.0 and i < pts.size() - 1:
			continue
		var deep := minf(from.y, to.y) - 5.0
		ter.cut(Vector3(from.x, deep, from.z), Vector3(to.x, deep, to.z), .5, .5, 40.0, 5)
		from = to


## the upright plane through a line on the ground
func _along(pts: Array, i: int) -> Vector4:
	var d: Vector3 = pts[mini(i + 2, pts.size() - 1)] - pts[maxi(i - 2, 0)]
	d.y = 0
	return wor.halves.plane(pts[i], d.cross(Vector3.UP))


## The line goes on outwards for as far as you can see. Everything standing in it is taken off where it passes
func _through(K: Dictionary, k := 1.0) -> int:
	var e: Vector3 = K.e
	var n: Vector3 = K.n
	var most := .05
	for v in K.tab:
		most = maxf(most, absf(v) + .02)
	var a := Line.dir(K, -1.0)
	var b := Line.dir(K, 1.0)
	var y0 := atan2(K.c.x, -K.c.z)
	var ya := angle_difference(y0, atan2(a.x, -a.z))
	var yb := angle_difference(y0, atan2(b.x, -b.z))
	var yaw := y0 + (ya + yb) * .5
	var wide := absf(ya - yb) * .5 + .04
	var f := Vector3(sin(yaw), 0, -cos(yaw))
	# where a standing thing meets the surface: how far up, or -1
	var meets := func(p: Vector3, tall: float, r: float) -> float:
		var h0 := n.dot(p - e)
		var reach := most * p.distance_to(e) + r
		if minf(h0, h0 + n.y * tall) > reach or maxf(h0, h0 + n.y * tall) < -reach:
			return -1.0
		var s0: Vector2 = Line.off(K, p + Vector3(0, .1, 0))
		var s1: Vector2 = Line.off(K, p + Vector3(0, tall, 0))
		var at := -1.0
		if s0.x * s1.x < 0:
			at = s0.x / (s0.x - s1.x)
		elif minf(absf(s0.x), absf(s1.x)) < r:
			at = .5 if absf(n.y) < .5 else 0.0 if absf(s0.x) < absf(s1.x) else 1.0
		if at < 0 or absf(Line.off(K, p + Vector3(0, .1 + (tall - .1) * at, 0)).y) > 1.0:
			return -1.0
		return .1 + (tall - .1) * at
	var blade := func(p: Vector3) -> Vector4: return wor.halves.plane(p - n * Line.off(K, p).x, n)
	var hit := []
	var t0 := Time.get_ticks_usec()
	var narrow := cos(minf(wide, 1.5))
	var o0 := pp()
	G.world.need(o0, 268.0)
	for gz in range(-33, 34):
		for gx in range(-33, 34):
			var mx := gx * 8.0
			var mz := gz * 8.0
			var ml := sqrt(mx * mx + mz * mz)
			if ml > 262.0 or ml > 30.0 and mx * f.x + mz * f.z < ml * narrow - 14.0:
				continue
			for o in G.world.grid.get(G.world._cell(o0 + Vector3(mx, 0, mz)), []):
				if o.on and not o.has("solid") and (o.p - o0).dot(f) > .8:
					var box: AABB = G.prop_aabb(o.k)
					var y: float = meets.call(o.p, box.end.y * o.s * .98, minf(box.size.x, box.size.z) * .2 * o.s)
					if y > 0:
						hit.append([Vector2(o.p.x - e.x, o.p.z - e.z).length(), 0, o, blade.call(o.p + Vector3(0, y, 0))])
		if Time.get_ticks_usec() - t0 > 3000:
			await frame()
			t0 = Time.get_ticks_usec()
	for h in G.world.builds:
		if G.world.B.row.up(h) and h.p.distance_to(e) < 320 and (h.p - o0).dot(f) > -h.r * .5:
			var y: float = meets.call(h.p, h.r * 1.4, h.r * .8)
			if y > 0:
				hit.append([maxf(1.0, h.p.distance_to(e) - h.r), 1, h, blade.call(h.p + Vector3(0, y, 0))])
	for c in mag.crowd():
		if G.prey(c) and not c.dead and (c.global_position - o0).dot(f) > .2 and c.global_position.distance_to(e) < 280:
			var y: float = meets.call(c.global_position - Vector3(0, .2, 0), c.hgt * 1.6 + .6, c.rad)
			if y > 0:
				hit.append([c.global_position.distance_to(e), 2, c, blade.call(c.global_position + Vector3(0, y, 0))])
	hit.sort_custom(func(x, y): return x[0] < y[0])
	_carry(hit, f, k)
	return hit.size()


func _carry(hit: Array, f: Vector3, k: float) -> void:
	var out := 10.0
	var i := 0
	while i < hit.size():
		var t0 := Time.get_ticks_usec()
		while i < hit.size() and hit[i][0] < out and Time.get_ticks_usec() - t0 < 3500:
			var q: Array = hit[i]
			i += 1
			match q[1]:
				0:
					if q[2].on:
						q[2].hp -= 2500.0
						if q[2].hp <= 0:
							wor.fell(q[2], f.rotated(Vector3.UP, G.to(1.1)), q[3])
				1: wor.storey(q[2], q[3])
				2:
					if is_instance_valid(q[2]) and not q[2].dead:
						wor.edge = q[3]
						mag.strike(q[2], S("metal", 480 * k), 1, f * 5 + Vector3(0, 4, 0))
						wor.edge = null
		await frame()
		out += 210.0 * tick()


## the whole stroke, through the land and all that stands on it
func _stroke(K: Dictionary) -> void:
	var plans := _plans(K)
	var o := pp()
	var sl = T_slabs()
	var pick := [{}, {}]   # the one to use, and the biggest thing that would not come loose
	if plans.size() > 0:   # a whole mountain takes a moment to weigh; the line is still on its way there
		var job := WorkerThreadPool.add_task(func():
			for q in plans:
				var w: Dictionary = sl.weigh(q.p, q.g, PackedVector2Array(), 260.0, Vector2(o.x, o.z), q.view, q.bend)
				if w.parts.any(_worth):
					if pick[0].is_empty() or q.g.length() > sl.GRIP and pick[0].g.length() <= sl.GRIP:
						pick[0] = q
						for v in w.parts:
							if not v.held:
								sl.shape(v, q.p, q.g)
					if q.g.length() > sl.GRIP:   # it will slide: nothing better to look for
						return
				if pick[1].is_empty():
					for v in w.parts:
						if v.held and v.peak >= 6.0 and v.cells >= 16:
							pick[1] = v
							break)
		while not WorkerThreadPool.is_task_completed(job):
			await frame()
		WorkerThreadPool.wait_for_task_completion(job)
	_snd("slash", 5, .5)
	_flash(Color.WHITE, .45)
	_shake(.7)
	if pick[0].is_empty() or not _behead(pick[0], o):
		ter.slit(Line.pack(K), _amid(K))   # it leaves its line, and everything stays where it is
		if not pick[1].is_empty():
			var side: float = pick[1].side
			if K.n.y >= .31:
				_toast("It is still holding on %s. Cut right across, out into the open on both sides, and it comes loose" % ("the right" if side > .5 else "the left" if side < -.5 else "the far side"), Color("d8e4ff"))
	_through(K)
	if K.n.y < .31:
		_loosen()


## An upright cut may be the last thing that held on to what was cut before: all of that is weighed again, from the top down,
## and whatever is free on every side now goes
func _loosen() -> void:
	var sl = T_slabs()
	var l := []
	for q in sl.seams:
		if q.wall:
			continue
		var o := []
		var at := pp()
		if q.how.is_empty():
			var d := Vector3(q.K.c.x, 0, q.K.c.z).normalized()
			at = ter.at(q.K.e + d * (q.K.near - 1.0))
			o = _plans(q.K)
		elif not l.any(func(v): return v[2][0].get("bend") == q.how.bend and v[2][0].p == q.how.p):
			at = q.how.at
			o = [q.how]
		o = o.filter(func(v): return v.g.length() > sl.GRIP)
		if o.size() > 0:
			l.append([o[0].p.y, at, o])
		await frame()
	l.sort_custom(func(a, b): return a[0] > b[0])
	for q in l:
		var pick := [{}]
		var job := WorkerThreadPool.add_task(func():
			for v in q[2]:
				var w: Dictionary = sl.weigh(v.p, v.g, PackedVector2Array(), 260.0, Vector2(q[1].x, q[1].z), v.view, v.bend)
				if w.parts.any(_worth):
					pick[0] = v
					for z in w.parts:
						if not z.held:
							sl.shape(z, v.p, v.g)
					return)
		while not WorkerThreadPool.is_task_completed(job):
			await frame()
		WorkerThreadPool.wait_for_task_completion(job)
		if not pick[0].is_empty() and _behead(pick[0], q[1], true):
			_snd("slash", 0, .6)
			await G.wait(.35)


func _slice(pts: Array, k := 1.0) -> void:
	_snd("slash", 5, .5)
	var h := Node3D.new()
	add_child(h)
	h.global_position = pts[0]
	var tr = G.fx.trail(h, "metal", 2.4, 60, .5)
	var hit := []
	var n := pts.size()
	var per := maxi(1, n / 16)
	for i in n:   # the blade runs along the line
		h.global_position = pts[i] + Vector3(0, 1.6, 0)
		if i % per == 0:
			await frame()
		if i % 2 == 0:
			for c in foes(pts[i] + Vector3(0, 1.5, 0), 2.6):
				if not hit.has(c):
					hit.append(c)
					wor.edge = _along(pts, i)
					mag.strike(c, S("metal", 480 * k), 1, G.rv(8) + Vector3(0, 11, 0))
					wor.edge = null
			G.fx.streaks(pts[i] + Vector3(0, 1, 0), "metal", 5, 20, .8, .4, Vector3.UP)
	tr.dead = true
	h.queue_free()
	await G.wait(.12)
	_flash(Color.WHITE, .45)
	_shake(.8)
	Sfx.at("boom_l", pts[n / 2], 4, 1.2)
	_sever(pts)
	var wall: MeshInstance3D = G.fx.mi(ImmediateMesh.new(), G.fx.swirl_mat([Color(2.2, 2.2, 2.2), Color("bcd4ff"), Color("5a7ae8")], {"rep": Vector2(1.4, .5), "scroll": Vector2(.1, -1.6), "cut": .34, "fade_a": .0, "fade_b": .7, "power": 2.4}))
	wall.extra_cull_margin = 400
	_ribbon(wall.mesh, pts, 0, -1.0, 13.0)
	G.fx.tween_mat(wall.material_override, "prog", 0.0, 1.0, .75, .12)
	G.fx.free_later(wall, .9)
	for i in range(0, n, 2):
		var q: Vector3 = pts[i]
		var dv: Vector3 = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		var sd := dv.cross(Vector3.UP).normalized() * (8 if i % 4 == 0 else -8)
		wor.swipe(_along(pts, i), q + Vector3(0, 2, 0), 2.6, 900 * k, sd, k > .9)
		wor.swipe(_along(pts, i), q + Vector3(0, 6, 0), 2.4, 900 * k, sd)
		if i % 6 == 0:
			G.fx.dust(q, 2.4)
			wor.scatter("p_stone0", q + Vector3(0, .5, 0), 2, 6, Vector3(0, 6, 0), .6, Color("a08a78"))
		if i % 16 == 0:
			G.fx.light(q + Vector3(0, 2, 0), Color("a8c8ff"), 16, 5, .5)
	# close the shape and the piece you cut out comes loose
	if n > 18 and Vector2(pts[0].x - pts[-1].x, pts[0].z - pts[-1].z).length() < 7.0:
		var poly := PackedVector2Array()
		var mid := Vector3.ZERO
		for q in pts:
			poly.append(Vector2(q.x, q.z))
			mid += q / n
		_shout("Cut out!", Color("d8e4ff"))
		for i in 10:
			ter.lift(poly, .75)
			_shake(.4, mid)
			if i % 3 == 0:
				Sfx.at("rubble", mid, 4, .6)
			await G.wait(.05)
		for c in foes(mid, 40):
			if Geometry2D.is_point_in_polygon(Vector2(c.global_position.x, c.global_position.z), poly):
				mag.strike(c, S("earth", 160 * k), 1, Vector3(0, 24, 0))
				c.air = true


## first click plants one end, second click builds the road
func _rainbow(_f: Vector3, aim: Vector3) -> void:
	var p := aim if aim.y > ter.surf(aim).y + .5 else ground(aim)
	if rb == null:
		rb = p
		free = true
		rb_n = Node3D.new()
		add_child(rb_n)
		rb_n.global_position = p
		var cols := [Color("ff5a5a"), Color("ffc24a"), Color("6ae07a"), Color("5ab0ff"), Color("b07aff")]
		for i in 5:
			var f := func(t): return 1.0 - t * .25
			var m: MeshInstance3D = G.fx.mi(G.fx.lathe("rbm", f, 1.0, 24, 8), G.fx.swirl_mat([Color.WHITE, cols[i], cols[i].darkened(.2)], {"rep": Vector2(2, 1.0), "scroll": Vector2(.4 * (1 if i % 2 else -1), -.8), "cut": .42, "fade_b": .8, "fade_a": .0}), Vector3.ZERO, rb_n)
			m.scale = Vector3(.5 + i * .32, 4.4 - i * .7, .5 + i * .32)
		rb_n.set_meta("end", G.now + 25.0)
		_snd("light", -4, 1.2)
		_toast("One end planted. Click where the other end goes", Color("ffd8f0"))
		return
	var a: Vector3 = rb
	rb = null
	rb_n.queue_free()
	if a.distance_to(p) < 4.0:
		_toast("Too close together. Try again", Color("ffb0a0"))
		free = true
		return
	_road(a, p)


func _road(a: Vector3, b: Vector3) -> void:
	var L := minf(a.distance_to(b), 240.0)
	b = a + (b - a).normalized() * L
	var n := int(L / 1.6) + 8
	var up := clampf(L * .15, 1.5, 24)
	for i in range(1, n):   # tall enough to clear whatever is between
		var t := float(i) / n
		var s := a.lerp(b, t)
		if sin(t * PI) > .12:
			up = maxf(up, (ter.walk(s.x, s.z) + 1.4 - s.y) / sin(t * PI))
	up = minf(up, 70)
	var side := (b - a).cross(Vector3.UP).normalized()
	var pts := []
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(b, t) + Vector3(0, sin(t * PI) * up + .06, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := [Color("ff4a4a"), Color("ff9a3a"), Color("ffe24a"), Color("5ae06a"), Color("4ab8ff"), Color("9a6aff")]
	var W := 2.5
	for i in n:
		for k in 6:
			var col: Color = cols[k].srgb_to_linear()
			for v in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
				var u: float = (k + v[0]) / 6.0
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(u, float(i + v[1]) / n))
				st.set_uv2(Vector2(float(i + v[1]) / n * L, 0))
				st.add_vertex(pts[i + v[1]] + side * (u * 2.0 - 1.0) * W)
	var m: ShaderMaterial = G.shader_mat("rainbow", {"grow": 0.0})
	var mi: MeshInstance3D = G.fx.mi(st.commit(), m)
	mi.global_transform = Transform3D.IDENTITY
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var secs := clampf(L / 90.0, .35, 1.6)
	G.fx.tween_mat(m, "grow", 0.0, 1.0, secs)
	_snd("legend", -8, 1.5)
	for i in n:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(W * 2, .3, pts[i].distance_to(pts[i + 1]) + .2)
		cs.shape = bx
		body.add_child(cs)
		cs.look_at_from_position((pts[i] + pts[i + 1]) * .5 - Vector3(0, .15, 0), pts[i + 1])
		if i % 3 == 0:
			G.fx.burst(pts[i], ["light", "arcane", "water", "nature"][i / 3 % 4], 7, 4, .3, .8, 1)
			await G.wait(secs / n * 3.0)
	roads.append({"m": mi, "b": body, "end": G.now + 120.0})
	if roads.size() > 3:
		roads[0].end = 0.0


func _release() -> void:
	var a: Vector3 = own.aim_pos()
	match hold.get("id", ""):
		"cleave":
			if not ghost:
				_trace()   # up to the very end
			var air: Array = hold.get("air", [])
			var near := _near()
			hold = {}
			_slowmo(1.0)
			if is_instance_valid(ink_n):
				ink_n.queue_free()
			if ghost:   # what it cuts comes from their computer
				return
			var K: Dictionary = Line.read(own.eye.origin, air, near)
			if K.way == "":   # just a click: one clean line, straight up from the ground in front of you
				var v: Vector3 = -own.eye.basis.z
				var yaw := atan2(v.x, -v.z)
				air = []
				for i in 40:
					var t := lerpf(-.9, 1.1, i / 39.0)
					air.append(Vector3(sin(yaw) * cos(t), sin(t), -cos(yaw) * cos(t)))
				K = Line.read(own.eye.origin, air, near)
			_throw(air)
			if K.way == "line":
				_stroke(K)
			else:
				var pts := _on_ground(air)
				if pts.size() > 4:
					_slice(pts)
			for c in own.clones.duplicate():
				await G.wait(.25)
				if is_instance_valid(c) and K.way == "line":
					var Q: Dictionary = K.duplicate()
					Q.e = K.e + c.global_position - pp()
					ter.slit(Line.pack(Q), _amid(Q))
					_through(Q, .5)
		"tidebind", "stonecall", "telek":
			var id: String = hold.id
			var el: String = {"tidebind": "water", "stonecall": "earth", "telek": "arcane"}[id]
			super()
			for c in own.clones:
				if is_instance_valid(c):
					var p: Vector3 = c.global_position + Vector3(0, 2.2, 0)
					var q: Node3D = mag.shoot(p, (a - p).normalized() * 42, S(el, 45), 1, 3.0, .6)
					q.grav = 4 if el == "earth" else 0
		_:
			super()


# ------------------------------------------------------------ on yourself
func _haste(_f: Vector3, _a: Vector3) -> void:
	var P = own
	P.qs = maxf(P.qs, 15.0)
	P.states["quick"] = G.now + 26
	_aura("storm", "haste", 26)
	G.fx.bolt(pp() + Vector3(0, 40, 0), pp(), "storm", .5, .3)
	G.fx.ring(pp(), 7, "storm", .5)
	_toast("Quicksilver: hold left to go faster, hold right to brake", Color("a8e8ff"))
	var tr: Node = G.fx.trail(P.tip, "storm", .5, 44, .7)
	var body := Node3D.new()
	add_child(body)
	var tr2: Node = G.fx.trail(body, "storm", .1, 40, .55, true)
	var boom := false
	while P.has_state("quick") and not P.dead:
		await G.wait(.05)
		var sp: float = Vector2(P.vel.x, P.vel.z).length()
		body.global_position = P.mid()
		tr2.width = clampf((sp - 18) * .02, 0.02, .95)
		if sp > 9:
			var wet: bool = ter.pond(pp().x, pp().z, pp().y) > pp().y - .3
			G.fx.burst(pp() + Vector3(0, .1, 0), "water" if wet else "storm", 5 + int(sp * .2), 4 + sp * .12, .24, .4)
			if wet and sp > 25:
				G.fx.puffs(pp() - P.vel.normalized() * 2, 1.4, "water", 4, .7, Color(.9, .97, 1), .8, -1.0)
			for c in foes(pp(), 1.5 + sp * .03):
				c.damage((8 + sp * 1.6) * G.power(), "storm", P.vel * .7 + Vector3(0, 6 + sp * .1, 0))
			if sp > 30:   # fast enough to go through things rather than round them
				wor.hurt(P.mid(), 1.8, sp * 4.0, "wind", P.vel * .4)
		if sp > 48 and not boom:
			boom = true
			G.fx.ring(pp(), 16, "storm", .7, .5)
			G.fx.dome(P.mid(), 12, Color("c8f0ff"), .5)
			_shake(.5)
			G.fx.ripple = .01
			_snd("boom_l", 0, 1.5)
		elif sp < 36:
			boom = false
	P.states.erase("haste")
	P.qs = 0.0
	tr.dead = true
	tr2.dead = true
	body.queue_free()


func _feather(_f: Vector3, _a: Vector3) -> void:
	var P = own
	P.states["feather"] = G.now + 75
	P.vel.y = maxf(P.vel.y, 3.0)
	G.fx.puffs(pp(), 1.8, "wind", 10, .8, Color.WHITE)
	G.fx.burst(P.mid(), "wind", 40, 5, .35, 1.6, 2)
	_toast("No fall can hurt you. Hold jump in the air to glide", Color("d8fff0"))
	var w := Node3D.new()
	P.mdl.add_child(w)
	w.position = Vector3(0, 1.75, 0)
	var ms := []
	for s in [-1, 1]:   # two great feathers to hang from
		var m: Node3D = G.model("i_skyfeather")
		w.add_child(m)
		m.rotation = Vector3(0, PI * .5 * s, 1.25 * s)
		ms.append([m, s])
	while P.has_state("feather") and not P.dead:
		await frame()
		var g: float = P.glide
		w.visible = g > .02
		for q in ms:
			q[0].scale = Vector3.ONE * lerpf(.1, 5.2, g)
			q[0].rotation.z = q[1] * (1.35 + sin(P.t * 3.0) * .05)
			q[0].position.x = q[1] * -.05
		if g > .6 and randf() < .2:
			G.fx.burst(P.mid() + Vector3(0, 1, 0), "wind", 2, 2, .2, .9, 2)
	w.queue_free()
	if not P.dead:
		_toast("The softness wears off", Color("d8fff0"))


func _invis(_f: Vector3, _a: Vector3) -> void:
	var P = own
	P.states["invis"] = G.now + 20
	P.states["ambush"] = G.now + 20
	G.fx.puffs(pp() + Vector3(0, .8, 0), 1.8, "shadow", 12, .9, Color("3a2a5a"))
	G.fx.ring(pp(), 14, "shadow", .8, .15)
	_snd("shadow", 0, 1.3)
	var lost := 0
	for c in crowd():   # everyone who was looking at you is suddenly very confused
		if c.team == 0 and not c.dead and c.global_position.distance_to(pp()) < 60:
			if c.tgt == P:
				lost += 1
			c.tgt = null
			c.wind = 0.0
			c.think = 1.2
			c.lost = 6.0
			c.home = c.global_position
			G.fx.text(c.mid() + Vector3(0, c.hgt + .7, 0), "?", Color("d8c8ff"), 1.8)
	_toast("You are invisible%s. Your next spell hits three times as hard" % (", and %d just lost you" % lost if lost > 0 else ""), Color("d8c8ff"))
	while P.has_state("invis") and not P.dead:
		await G.wait(.4)
		if not ghost:
			G.fx.burst(P.mid(), "shadow", 2, 1.2, .16, .8)
		if P.vel.length() > (7.2 if ghost else 2.0) and not P.air:   # only the footprints of somebody running give you away
			G.fx.decal(pp(), .5, 4, "shadow", 1.2, 0, 1.0)
	G.fx.puffs(pp() + Vector3(0, .8, 0), 1.2, "shadow", 8, .6, Color("5a4a8a"))
	_snd("shadow", -6, 1.7)


# ------------------------------------------------------------ minds and lives
func _poly(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	var hit := foes(p, 20)
	for c in foes(pp(), 18):
		if not hit.has(c):
			hit.append(c)
	_flash(Color(1, .9, 1), .25)
	G.fx.boom(p + Vector3(0, 1, 0), 5, "arcane", "light")
	for i in 3:
		G.fx.ring(p, 8 + i * 7, "arcane", .5 + i * .2, .25)
	G.fx.burst(p + Vector3(0, 2, 0), "wind", 90, 13, .45, 2.0, 2)
	Sfx.at("cluck", p, 6, .6)
	var n := 0
	for c in hit:
		if not is_instance_valid(c) or c.dead:
			continue
		if c.boss:
			G.fx.text(c.mid() + Vector3(0, 2, 0), "Too proud!", Color("ff9ae0"))
			continue
		c.poly(16)
		n += 1
		G.fx.text(c.mid() + Vector3(0, 1.4, 0), "Bawk!", Color("ffd8f8"), 1.3)
		await G.wait(.04)
	if n > 0:
		_toast("%d new chicken%s" % [n, "" if n == 1 else "s"], Color("ffc0f0"))
	else:
		_toast("Nobody to transform, so here are some spare chickens", Color("ffc0f0"))
		for i in 6:
			var c = _spawn("chicken", p + _disc(4) + Vector3(0, 9 + i, 0), {"team": 2})
			c.air = true
			c.life = 40.0
			await G.wait(.08)


func _mind(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	for i in 3:
		G.fx.ring(p, 6 + i * 5, "arcane", .5 + i * .18, .2)
	G.fx.burst(p + Vector3(0, 1.5, 0), "arcane", 60, 8, .5, 1.6, 8, [Color.WHITE, Color("ff7ab8"), Color("ff4a90")])
	var n := 0
	var l := []
	for c in crowd():
		if G.prey(c) and not c.dead and (c.mid().distance_to(p) < 16 + c.rad or c == _hot()):
			l.append(c)
	for c in l:
		if not is_instance_valid(c) or c.dead:
			continue
		if c.boss:
			c.put("dazzle", 5)
			G.fx.text(c.mid() + Vector3(0, 3, 0), "Hmm...", Color("ff9ac8"))
			continue
		c.befriend(240.0)
		n += 1
		await G.wait(.05)
	_snd("light", 0, 1.2)
	_toast("%d new friend%s. They will fight for you" % [n, "" if n == 1 else "s"] if n > 0 else "No one close enough to charm", Color("ffb0d8"))


## anything with bark, moss or nails in it can be talked into walking
func _awaken(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	_snd("nature", 2, .55)
	_snd("horn", -6, 1.3)
	_mood(Color(.12, .30, .16), .5, 2.5)
	G.fx.decal(p, 15, 0, "nature", 2.6, .6, 1.8)
	var l: Array = wor.near(p, 16).filter(func(e): return wor.can_wake(e))
	l.sort_custom(func(a, b): return a.p.distance_to(p) < b.p.distance_to(p))
	# a mix is funnier than eight bushes
	var seen := {}
	var pick := []
	for e in l:
		if seen.get(e.k, 0) < 3 and pick.size() < 8:
			seen[e.k] = seen.get(e.k, 0) + 1
			pick.append(e)
	if pick.is_empty():
		_toast("Nothing here to wake. Aim at trees, rocks, crates or fences", Color("b8f0a0"))
		free = true
		return
	for e in pick:
		if not e.on:
			continue
		wor.vanish(e)
		G.fx.dust(e.p, 1.6)
		G.fx.burst(e.p + Vector3(0, 1.5, 0), "nature", 26, 7, .35, 1.0)
		G.fx.pillar(e.p, 1.2, 8, "nature", .6)
		ter.crater(e.p, 1.6, .5)
		Sfx.at("treefall", e.p, 0, 1.5)
		var c = _spawn("woken", e.p, {"prop": [e.k, e.s]})
		_quest("wake", "any")
		c.rotation.y = e.ry
		c.put("dazzle", 2.6)   # everyone is groggy when they first get up
		c.air = true
		c.vel.y = 7
		G.fx.text(c.mid() + Vector3(0, c.hgt + 1.0, 0), ["!", "Huh?", "Who?", "Ow!"].pick_random(), Color("d8ffb0"), 1.4)
		await G.wait(.12)
	_toast("They are awake, and grumpy. Charm them to win them over", Color("b8f0a0"))


# ------------------------------------------------------------ upkeep
func _process(dt: float) -> void:
	super(dt)
	if own == null:
		return
	if hold.get("id", "") == "cleave":
		_draw_ink()
		if hold.t > 5.0:
			_release()
	if rb != null:
		if not is_instance_valid(rb_n) or G.now > rb_n.get_meta("end"):
			rb = null
			if is_instance_valid(rb_n):
				rb_n.queue_free()
	for q in roads:
		if G.now > q.end and not q.has("gone"):
			q["gone"] = true
			G.fx.tween_mat(q.m.material_override, "fade", 0.0, 1.0, 1.2)
			G.fx.free_later(q.m, 1.25)
			G.fx.free_later(q.b, .9)
	roads = roads.filter(func(q): return not q.has("gone"))


func reset() -> void:
	rb = null
	if is_instance_valid(rb_n):
		rb_n.queue_free()
	for q in roads:
		q.end = -1.0
	_slowmo(1.0)
	G.fx.comics = [[0, Color.WHITE, Color.BLACK, .0]]
	G.fx.tone_until = 0.0
