extends RefCounted
## Rooms for 2.9: the moon, and what else came with it. "--shot only=rooms rooms=moon part=seams"
var B
var C
var M


func go(b) -> void:
	B = b
	C = b.C
	M = b.M
	G.sandbox = true
	G.god = true
	G.rules.mana = false
	G.rules.mobs = false
	G.day_t = .40
	G.ui.close()
	M.clear_mobs()
	M.saga.begin()
	await G.wait(.5)
	for p in C.opt("part", "seams").split("+"):
		await call("_" + p)


## the sky is far too bright for the moment and the ground is dark. Whatever of it shows in the ground comes through a seam
var top_ := 0
var edge_ := 0
var spots := []


func _specks(im: Image) -> int:
	im.convert(Image.FORMAT_RGB8)
	var l := im.get_data()
	var n := 0
	var w := im.get_width()
	var hi := im.get_height()
	for i in range(0, l.size(), 3):
		if l[i] < 120 or l[i + 1] < 120 or l[i + 2] < l[i] - 12:      # (dust is yellow)
			continue
		var x := i / 3 % w
		var y := i / 3 / w
		if x < 6 or y < 6 or x > w - 7 or y > hi - 7:
			continue
		# alone: dark on both sides of it, one way or the other
		var d := int(l[i]) - 55
		if l[i - 12] < d and l[i + 12] < d and l[i - 9] < d and l[i + 9] < d or l[i - 12 * w] < d and l[i + 12 * w] < d and l[i - 9 * w] < d and l[i + 9 * w] < d:
			n += 1
			if spots.size() < 6000:
				var s: Vector2 = Vector2(x, y) * G.player.cam.get_viewport().get_visible_rect().size / Vector2(w, hi)
				var o: Vector3 = G.player.cam.project_ray_origin(s)
				var r: Vector3 = G.player.cam.project_ray_normal(s)
				var t := .5
				while t < 300.0 and o.y + r.y * t > G.terrain.h(o.x + r.x * t, o.z + r.z * t):
					t += .05 + t * .002
				if t < 300.0:
					spots.append(o + r * t)
	return n


func _seams() -> void:
	var T = G.terrain
	var P = G.player
	var n := 0
	B._grid(3, 2, 746, 420)
	var env: Environment = G.fx.env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1, 1, 1)
	env.background_energy_multiplier = 30.0
	env.glow_enabled = false
	env.ambient_light_energy = 0.0
	G.day_t = .97
	M.sun.visible = false
	G.world.visible = false
	var coast: bool = C.opt("coast") != ""
	M.sea.visible = coast
	T.water.visible = coast
	var far := []      # far out, where numbers are coarser
	for i in range(3968, 1000, -64):
		for s in [Vector2(i, 192), Vector2(-i, -320), Vector2(-i + 640, i - 640), Vector2(128, -i), Vector2(-256, i), Vector2(i - 640, i - 640)]:
			if not coast and far.size() < 6 and T.h(s.x, s.y) > 24 and T.h(s.x, s.y) < 90 and far.all(func(z): return z.distance_to(s) > 300):
				far.append(s)
	if coast:
		for z in range(-3200, 3264, 64):
			for x in range(-3200, 3264, 64):
				var s := Vector2(x, z)
				if far.size() < 6 and T.h(x, z) > 5 and T.h(x, z) < 12 and far.all(func(q): return q.distance_to(s) > 900) and [Vector2(75, 0), Vector2(-75, 0), Vector2(0, 75), Vector2(0, -75)].any(func(o): return T.h(x + o.x, z + o.y) < -2 and absf(T.pond(x + o.x, z + o.y)) < .1):
					far.append(s)
	print("rooms craters at ", far)
	for k in far.size():
		var c: Vector3 = T.at(Vector3(far[k].x, 0, far[k].y))
		M.photo = false
		P.global_position = c + Vector3(3, 60, 3)
		P.vel = Vector3.ZERO
		await G.wait(.6)
		T.crater(c, 44, 24)
		T.crater(T.at(c + Vector3(30, 0, 20)), 26, 14)
		await G.wait(1.6)
		M.photo = true
		G.ui.hud.visible = false
		P.visible = false
		var g: Vector3 = T.at(c)
		var a := k * 1.1
		P.cam.global_position = g + Vector3(cos(a) * 14, 20, sin(a) * 14)
		P.cam.look_at(g + Vector3(0, -4, 0))
		await G.wait(2.6)
		for j in 16:
			a = k * 1.1 + j * .37
			P.cam.global_position = g + Vector3(cos(a) * (6 + j), 3.0 + j * 1.3, sin(a) * (6 + j))
			P.cam.look_at(g + Vector3(sin(a * 2.0) * 6, 2.0, cos(a) * 6))
			P.vel = Vector3.ZERO
			G.fx.post.set_shader_parameter("speed", 0.0)
			env.fog_enabled = false
			await M.get_tree().process_frame
			if DisplayServer.get_name() != "headless" and j % 2 == 1:
				var im: Image = M.get_viewport().get_texture().get_image()
				var was := n
				n += _specks(im)
				var at_edge := spots.filter(func(q): return minf(absf(fposmod(q.x + 32.0, 64.0) - 32.0), absf(fposmod(q.z + 32.0, 64.0) - 32.0)) < .25).size() - edge_
				edge_ += at_edge
				if at_edge > top_:
					top_ = at_edge
					im.save_png("user://rooms_seam1.png")
		await B._put(3, 746, 420)
	print("rooms specks ", n, ", the most in one picture ", top_)
	var on_ := 0
	for q in spots:
		var e := Vector2(absf(fposmod(q.x + 32.0, 64.0) - 32.0), absf(fposmod(q.z + 32.0, 64.0) - 32.0))
		if minf(e.x, e.y) < .35:
			on_ += 1
	print("rooms on a border: %d of %d" % [on_, spots.size()])
	for i in mini(14, spots.size()):
		var q: Vector3 = spots[i * spots.size() / mini(14, spots.size())]
		print("rooms   %.2f %.2f %.2f, normal %.2f" % [q.x, q.y, q.z, G.terrain.normal(q.x, q.z).y])
	B._save("seams")
	M.photo = false
	P.visible = true


func _snap(i: int) -> void:
	await G.wait(.35)
	await B._put(3, 960, 540)


func _from(p: Vector3, to: Vector3) -> void:
	var c: Camera3D = G.player.cam
	c.global_position = p
	c.look_at(to, Vector3.UP if absf((to - p).normalized().y) < .99 else Vector3.BACK)


## the moon from every side
func _sights() -> void:
	var P = G.player
	var L = G.luna
	B._grid(3, 4, 960, 540)
	M.sky.wx.force = "clear"
	G.ui.hud.visible = false
	P.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	P.yaw = atan2(.35, .6); P.pitch = .5
	G.day_t = .97
	P.yaw = atan2(-L.dir().x, -L.dir().z); P.pitch = .62
	await G.wait(1.5)
	await _snap(0)
	G.day_t = .40
	await _snap(1)
	M.photo = true
	P.visible = false
	var h: Vector3 = P.global_position
	var k := 2
	for y in [1150.0, 1500.0, 1900.0, 2400.0]:
		var p: Vector3 = h + L.dir() * y / .633
		_from(p, h)
		await _snap(k)
		k += 1
	_from(L.centre() - L.dir() * 1500.0, L.centre())
	await _snap(k); k += 1
	_from(L.centre() - L.dir() * 700.0 + Vector3(160, 0, 0), L.centre())
	await _snap(k); k += 1
	M.photo = false
	P.visible = true
	P.global_position = Vector3(2560, 6000, -3584)
	L._there(true)
	P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
	P.yaw = 2.0; P.pitch = .08
	await G.wait(1.5)
	await _snap(k); k += 1
	for i in 400:
		L._sky_turns(.1, P.cam.global_position)
	var e: Vector3 = L.b.transposed() * (L.home - L.eye_down()).normalized()
	P.yaw = atan2(-e.x, -e.z); P.pitch = .24
	await _snap(k); k += 1
	P.pitch = -.15
	T_crater()
	await G.wait(1.0)
	await _snap(k); k += 1
	M.photo = true
	_from(P.global_position + Vector3(0, 260, 0), P.global_position + Vector3(120, 0, 60))
	await _snap(k); k += 1
	B._save("sights")


func T_crater() -> void:
	var P = G.player
	var f: Vector3 = P.facing()
	G.terrain.crater(G.terrain.at(P.global_position + f * 26), 11, 5)
	G.terrain.crater(G.terrain.at(P.global_position + f * 48 + f.cross(Vector3.UP) * 20), 7, 3)


## hold(u): what the winding up is worth. Flies all the way, looking at the moon, lands, digs, walks over the edge, and comes home
func _trip() -> void:
	G.day_t = .97
	var P = G.player
	var L = G.luna
	var T = G.terrain
	P.global_position = T.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.5)
	var h0: Vector3 = P.global_position
	_look(L.dir())
	var p0: Vector3 = P.global_position
	L.leap(.5)
	var top := 0.0
	var t := 0.0
	while (P.air or t < .3) and t < 12:
		await M.get_tree().physics_frame
		t += 1.0 / 60
		top = maxf(top, P.global_position.y - p0.y)
	_ok(top > 30 and top < 260 and not L.on, "half wound up: %.0f m high, %.0f m far, %.1f s" % [top, P.global_position.distance_to(p0), t])
	P.global_position = h0
	P.hp = G.max_hp()
	await G.wait(.4)
	_look(L.dir())
	L.leap(1.0)
	t = 0.0
	var jump_ := 0.0
	var last: Vector3 = P.cam.global_position
	while not (L.on and not P.air) and t < 45:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		if not L.on:
			_look((L.centre() - P.global_position).normalized())
		var was: bool = last.y > 5000.0
		if was == (P.cam.global_position.y > 5000.0):
			jump_ = maxf(jump_, last.distance_to(P.cam.global_position))
		last = P.cam.global_position
	_ok(L.on and not P.air, "on the moon after %.1f s, at %s, home %s" % [t, P.global_position, L.home])
	_ok(absf(P.global_position.y - T.h(P.global_position.x, P.global_position.z)) < .3, "standing on its ground")
	_ok(T.was.keys().any(func(k): return T.lunar(k)), "and it left a crater there")
	# over the edge
	P.global_position = Vector3(3072 + 58, 0, -3584)
	P.global_position.y = T.h(P.global_position.x, P.global_position.z) + .1
	var a: float = T.h(3072 + 30, -3600)
	_ok(absf(a - T.h(2048 + 30, -3600)) < .01, "it joins up with itself: %.2f %.2f" % [a, T.h(2048 + 30, -3600)])
	var edge := 0.0
	for i in 200:
		var z := -4000.0 + i * 4.0
		edge = maxf(edge, absf(T.h(3071.5, z) - T.h(3072.5, z)))
	_ok(edge < 3.5, "no step at the edge (%.2f)" % edge)
	T.crater(T.at(Vector3(3072 + 4, 6000, -3700)), 12, 6)
	var i0: float = T.hs[int(-3700 + 4096) * 8192 + 6144 + 2]
	var i1: float = T.hs[int(-3700 + 4096) * 8192 + 7167 - 2]
	_ok(T.was.has(6 * 128 + 96) and T.was.has(6 * 128 + 111), "a crater on the edge is dug on both sides (%.1f %.1f)" % [i0 - T.first(int(396) * 8192 + 6146), i1 - T.first(int(396) * 8192 + 7165)])
	P.last_cast = -99.0
	P.global_position.x = 3072 + 64
	await G.wait(.3)
	_ok(P.global_position.x < 2048 + 80, "walking on brings you round (%.0f)" % P.global_position.x)


## the long jump home, from a moon you were simply put on
func _home() -> void:
	var P = G.player
	var L = G.luna
	var T = G.terrain
	P.global_position = T.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.4)
	var h0: Vector3 = P.global_position
	var t := 0.0
	L.home = h0
	L.q = Vector2(2560, -3584)
	L._there(true)
	P.global_position = T.at(Vector3(2560, 6000, -3584)) + Vector3(0, .1, 0)
	await G.wait(.5)
	P.pitch = .5
	P.air = false
	L.leap(1.0)
	t = 0.0
	while (L.on or P.air) and t < 50:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		if int(t) != int(t - M.get_process_delta_time()):
			print("rooms   at %.0f s: %s, speed %.0f, on the moon %s" % [t, P.global_position.snapped(Vector3.ONE), P.vel.length(), L.on])
	_ok(not L.on and not P.air, "home after %.1f s, %.0f m from where it began, %d health left" % [t, Vector2(P.global_position.x - h0.x, P.global_position.z - h0.z).length(), P.hp])
	_ok(T.h(0, 0) < 1000 and T.h(2560, -3584) < 0, "the sea is the sea again")


func _look(d: Vector3) -> void:
	var P = G.player
	P.pitch = asin(clampf(d.y, -1, 1))
	P.yaw = atan2(-d.x, -d.z)
	P.tilt = Basis()
	P._camera(.016)


func _ok(c: bool, m: String) -> void:
	C.ok(c, m)
	print("rooms ", "ok   " if c else "FAIL ", m)


## somebody shoots at it while you are on it; the leaping spell; and dying up there
func _doom() -> void:
	G.day_t = .97
	var P = G.player
	var L = G.luna
	var T = G.terrain
	var S = M.sky
	G.rules.hurt = true
	P.global_position = T.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.4)
	# the spell, half and whole
	var s: Dictionary = D.leg_spell("giantleap")
	_look(Vector3(0, .8, -.6).normalized())
	P.lg.cast(s, P.hand(), P.aim_pos())
	await G.wait(.3)
	_ok(P.lg.hold.get("id", "") == "giantleap", "the leap is held")
	await G.wait(.8)
	P.lg._release()
	var top := 0.0
	var t := 0.0
	while t < 4.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
		top = maxf(top, P.global_position.y)
	_ok(top > 25.0 and not L.going, "let go too early: a big jump, %.0f m" % top)
	# dying up there
	P.vel = Vector3.ZERO
	L.home = Vector3(1, 0, 30)
	P.global_position = Vector3(2560, T._h_up(2560, -3584) + 1.0, -3584)
	await G.wait(.6)
	_ok(L.on and T.aloft, "put on the moon")
	P.hp = G.max_hp()
	P.ghost_t = 0.0
	P.damage(99999.0)
	await G.wait(.6)
	_ok(P.dead, "you can die there")
	M.respawn()
	await G.wait(.4)
	_ok(not L.on and not T.aloft and not P.dead and P.global_position.y < 300, "and wake up at home, at %s" % P.global_position.snapped(Vector3.ONE))
	# shot at, close by and far away
	for far in ([300.0] if C.opt("far") else [25.0, 300.0]):
		S.moon_back()
		S.mt = 0.0
		S.moon_dead = false
		S.moon_gone = 0.0
		P.vel = Vector3.ZERO
		P.ghost_t = 0.0
		P.hp = G.max_hp()
		L.home = Vector3(1, 0, 30)
		P.global_position = Vector3(2560 + far, T._h_up(2560 + far, -3584) + .3, -3584)
		await G.wait(.5)
		_ok(L.on, "on the moon again")
		P.hp = G.max_hp()
		P.ghost_t = 0.0
		var d: Vector3 = L.dir()
		S.smash(d, true)
		L.dig_hit(d)
		_ok(Vector2(L.hit.x - 2560, L.hit.z + 3584).length() < 2.0, "it lands in the middle when they aim at the middle (%s)" % L.hit.snapped(Vector3.ONE))
		var h0: float = T.h(2560, -3584)
		var hp0: float = P.hp
		t = 0.0
		var when := -1.0
		var out := -1.0
		var low := hp0
		var dug := 0.0
		var died := false
		while t < 30.0 and (L.on or P.air) and not died:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			low = minf(low, P.hp)
			died = P.dead
			if when < 0 and P.hp < hp0 - 1:
				when = t
			if out < 0 and not L.on:
				out = t
			if L.on:
				dug = maxf(dug, h0 - T.h(2560, -3584))
		_ok(dug > 6.0 if far > 100 else true, "%d m away: first hurt after %.1f s, hole %.1f m deep, thrown off after %.1f s, lowest health %.0f of %.0f, dead %s" % [far, when, dug, out, low, hp0, died])
		_ok(died if far < 100 else out > 4.0 and not died, "close is deadly, far is survivable")
		if died:
			await G.wait(.5)
			M.respawn()
			await G.wait(.3)
	_ok(S.moon_dead and not T.mod.keys().any(func(k): return T.lunar(k)), "the moon is gone, and its holes with it")


## standing about up there, from all sides; and after some digging
func _stand() -> void:
	var P = G.player
	var L = G.luna
	B._grid(3, 2, 960, 540)
	G.ui.hud.visible = false
	P.global_position = Vector3(2560, 6000, -3584)
	L._there(true)
	P.global_position = G.terrain.at(Vector3(2600, 6000, -3560)) + Vector3(0, .1, 0)
	for a in [0.0, 1.6, 3.2, 4.7]:
		P.yaw = a
		P.pitch = -.22
		await G.wait(.8)
		await _snap(0)
	T_crater()
	G.terrain.crater(G.terrain.at(P.global_position + P.facing() * 90), 46, 20)
	P.pitch = -.1
	await G.wait(1.5)
	await _snap(0)
	M.sky.smash(L.dir(), true)
	L.hit = G.terrain.at(P.global_position + P.facing() * 90)
	G.rules.hurt = false
	await G.wait(3.4)
	await _snap(0)
	B._save("stand")


## the old landing place: what it looks like, who is there, and what happens if you blow it up
func _post() -> void:
	var P = G.player
	var L = G.luna
	var T = G.terrain
	var O = L.post
	var pics: bool = C.opt("quick", "") == ""
	if pics:
		B._grid(3, 4, 960, 540)
	G.ui.hud.visible = not pics
	G.rules.hurt = false
	P.global_position = Vector3(2560, 6000, -3584)
	L._there(true)
	P.global_position = T.at(P.global_position) + Vector3(0, .1, 0)
	await G.wait(.6)
	var w: Vector3 = O.where()
	print("rooms landing place %.0f m from where you come down" % Vector2(w.x - P.global_position.x, w.z - P.global_position.z).length())
	for e in O.bits:
		print("rooms %s: leans %.1f degrees, feet off the ground by %.2f m at most" % [e.k, rad_to_deg(e.B.y.angle_to(Vector3.UP)), _feet(e)])
	_look((w + Vector3(0, 2, 0) - P.cam.global_position).normalized())
	if pics:
		await G.wait(.4)
		await _snap(0)
		M.photo = true
		P.visible = false
		for z in [[Vector3(-10, 3.2, 15), Vector3(-1, 2, 2)], [Vector3(-3.6, 2.0, 11.5), Vector3(-.5, 2.6, 0)], [Vector3(-16.5, 2.0, -7.5), Vector3(-11, .9, -2.6)], [Vector3(10.4, 1.7, 10.2), Vector3(7.8, .6, 6.9)], [Vector3(6, 14, 20), Vector3(-3, 0, 2)], [Vector3(40, 30, 60), Vector3(0, 0, 0)]]:
			_from(w + z[0], w + z[1])
			await _snap(0)
		M.photo = false
		P.visible = true
	# up to whoever lives there
	var m: Vector3 = O._here()
	var side := (m - w) * Vector3(1, 0, 1)
	P.global_position = T.at(m + side.normalized() * 2.6) + Vector3(0, .1, 0)
	_look((m - P.global_position).normalized())
	P.yaw += .5
	await G.wait(1.2)
	var u: Array = M._near_use()
	print("rooms near him it says: ", u[2] if u.size() else "nothing")
	var had: int = G.bag.get("starshard", 0)
	for i in 6:
		M.use()
		await G.wait(.25)
		if i == 1 and pics:
			await _snap(0)
	print("rooms present given once: ", G.bag.get("starshard", 0) - had == 1, ", he said: ", O.say_n.text)
	# into the lander
	var d := Vector3(-.95, 0, -.3).normalized()
	P.global_position = T.at(w + d * 9.0) + Vector3(0, .1, 0)
	_look(-d)
	_hold(KEY_W, true)
	var least := 99.0
	for i in 150:
		await M.get_tree().physics_frame
		var q: Vector3 = P.global_position - w
		if q.y < 1.0:
			least = minf(least, Vector2(q.x, q.z).length())
	_hold(KEY_W, false)
	print("rooms walking into the lander you get as far as %.2f m from its middle" % least)
	# and now somebody does what somebody always does
	P.global_position = T.at(w + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	_look((w - P.global_position).normalized())
	await G.wait(.4)
	T.crater(T.at(w + Vector3(3, 0, 3)), 12.0, 6.0)
	if pics:
		for i in 2:
			await G.wait(.7)
			await _snap(0)
	await G.wait(9.0)
	for e in O.bits:
		print("rooms %s after the blast: %s, %.0f m from home, %.2f m over the ground" % [e.k, "flying" if e.fly else "lying" if e.lie else "standing", Vector2(e.p.x, e.p.z).distance_to(e.home), e.p.y - O._g(Vector2(e.p.x, e.p.z))])
	print("rooms he is %s, and said: %s" % ["up" if O.man.up else "down", O.say_n.text])
	if pics:
		await _snap(0)
	T.whole_moon()
	await G.wait(2.5)
	print("rooms ground back: %s" % str(O.bits.all(func(e): return not e.lie and not e.fly and absf(e.p.y - e.y0) < 1.0)))
	if pics:
		await _snap(0)
		B._save("post")
	# down here there is nothing of it
	L._there(false)
	P.global_position = T.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.5)
	print("rooms on the ground down here: shown %s, solid %s" % [O.visible, O.bits.any(func(e): return e.body.collision_layer != 0)])


func _feet(e: Dictionary) -> float:
	var o := 0.0
	for i in 4:
		var q: Vector3 = e.p + e.B * (Vector3.BACK.rotated(Vector3.UP, i * PI / 2) * e.r)
		o = maxf(o, absf(q.y - G.luna.post._g(Vector2(q.x, q.z))))
	return o


## a real jump, a picture every now and then: there, and home again
func _flight() -> void:
	G.day_t = .97
	var P = G.player
	var L = G.luna
	B._grid(4, 5, 720, 405)
	G.ui.hud.visible = false
	M.sky.wx.force = "clear"
	P.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(1.0)
	_look(L.dir())
	await G.wait(.3)
	L.leap(1.0)
	var t := 0.0
	var next := .4
	var n := 0
	while n < 18 and t < 45:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		if not L.on and n < 10:
			_look((L.centre() - P.global_position).normalized().rotated(Vector3.UP, .22))
		if L.on and not P.air and n < 12:
			B.at_ = 9
			for w in [.15, .5, 1.5]:
				await G.wait(w)
				await B._put(4, 720, 405)
				print("rooms landed: eye %.1f m from the wizard, %.1f m over the ground, looking %.2f down" % [P.cam.global_position.distance_to(P.global_position), P.cam.global_position.y - G.terrain.h(P.cam.global_position.x, P.cam.global_position.z), P.pitch])
			n = 12
			P.pitch = .6
			P.air = false
			L.leap(1.0)
			next = t + 1.5
		elif t > next:
			next = t + (1.3 if n < 12 else 2.1)
			if n == 9 or n > 12 and not P.air:
				continue
			await B._put(4, 720, 405)
			n += 1
			print("rooms at %.1f s: %s, %.0f m/s" % [t, P.global_position.snapped(Vector3.ONE), P.vel.length()])
	B._save("flight")


## what you see when somebody holds the sun up in front of you
func _blind() -> void:
	B._grid(3, 1, 960, 540)
	G.player.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.8)
	G.fx.blinded(G.player.global_position + G.player.facing() * 10.0 + Vector3(0, 1.5, 0), 3.5)
	for i in 3:
		await G.wait([.12, 1.2, 1.5][i])
		await B._put(3, 960, 540)
	B._save("blind")


## what Little Sun leaves behind, looked at from all over the place. The same holes every time, black ground, blinding sky
func _burn() -> void:
	var P = G.player
	var T = G.terrain
	var env: Environment = G.fx.env
	B._grid(3, 2, 746, 420)
	G.rules.hurt = false
	G.ui.hud.visible = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1, 1, 1)
	env.background_energy_multiplier = 30.0
	env.glow_enabled = false
	env.ambient_light_energy = 0.0
	G.day_t = .97
	M.sun.visible = false
	G.world.visible = false
	M.sea.visible = false
	T.water.visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	M.photo = true
	P.visible = false
	var all := [0, 0, 0, 0]
	for w in [Vector2(40, -60), Vector2(-1344, -3200)]:
		var p: Vector3 = T.at(Vector3(w.x, 0, w.y))
		P.global_position = p + Vector3(0, 40, 0)
		P.cam.global_position = p + Vector3(0, 40, 0)
		await G.wait(1.0)
		T.crater(p, 46, 19, .2)
		for i in 26:
			var a := rng.randf() * TAU
			T.crater(T.at(p + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 150.0), rng.randf_range(5, 11), rng.randf_range(2, 4), .25)
		for x in range(-4, 5):
			for z in range(-4, 5):
				T.daub(p + Vector3(x, 0, z) * 46.0, 46, 0, 1.0)
		await G.wait(3.0)
		for i in 34:
			var a := i * 2.4
			var c: Vector3 = T.at(p + Vector3(cos(a), 0, sin(a)) * (8.0 + i * 3.4))
			P.cam.global_position = c + Vector3(0, 2.5 + i % 4 * 5.0, 0)
			P.cam.look_at(T.at(p + Vector3(cos(a + 2.2), 0, sin(a + 2.2)) * 20.0))
			P.vel = Vector3.ZERO
			env.fog_enabled = false
			G.fx.post.set_shader_parameter("speed", 0.0)
			await M.get_tree().process_frame
			await M.get_tree().process_frame
			await M.get_tree().process_frame
			var im: Image = M.get_viewport().get_texture().get_image()
			var k := spots.size()
			all[0] += _specks(im)
			var at16 := 0
			for q in spots.slice(k):
				if minf(absf(fposmod(q.x + 8.0, 16.0) - 8.0), absf(fposmod(q.z + 8.0, 16.0) - 8.0)) < .12: at16 += 1
				if minf(absf(fposmod(q.x + 32.0, 64.0) - 32.0), absf(fposmod(q.z + 32.0, 64.0) - 32.0)) < .12: all[2] += 1
			all[1] += at16
			if at16 > all[3]:
				all[3] = at16
				im.save_png("user://rooms_burn1.png")
			if i % 12 == 5:
				await B._put(3, 746, 420)
	print("rooms burnt: %d lone bright points, %d on land, %d on the 16 m grid, %d on the 64 m one, most in one picture %d; %d cave squares" % [all[0], spots.size(), all[1], all[2], all[3], T.caves.bl.size()])
	B._save("burn")
	M.photo = false
	P.visible = true


## looking into the sun: from the grass, past a tree, at dusk, from behind a hill, on the way up, and from the moon
func _glare() -> void:
	var P = G.player
	var L = G.luna
	var F = G.fx
	B._grid(3, 3, 960, 540)
	M.sky.wx.force = "clear"
	G.ui.hud.visible = false
	G.day_t = .40
	var h: Vector3 = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	P.global_position = h
	var k := 0
	for t in [.40, .33, .285, .262]:
		G.day_t = t
		await G.wait(.3)
		G.day_t = t
		_look(M.sun_v.rotated(Vector3.UP, .22 if k != 2 else -.5))
		await G.wait(1.2)
		print("rooms sun %.2f up: open %.2f, goal %.2f, in the lens %.2f" % [M.sun_v.y, F.sun_open, F.sun_goal, F.post.get_shader_parameter("flare")])
		await _snap(k)
		k += 1
	G.day_t = .36
	await G.wait(.3)
	M.photo = true
	P.visible = false
	var tr = null      # a tree before it
	for e in G.world.near(h, 120.0):
		if e.on and e.k.begins_with("tree") and e.s > .8:
			tr = e
			break
	if tr:
		var top: Vector3 = tr.p + Vector3(0, G.prop_aabb(tr.k).size.y * tr.s * .68, 0)
		var s: Vector3 = M.sun_v
		P.cam.global_position = top - s * 7.0
		if P.cam.global_position.y < G.terrain.h(P.cam.global_position.x, P.cam.global_position.z) + .5:
			P.cam.global_position.y = G.terrain.h(P.cam.global_position.x, P.cam.global_position.z) + .5
		P.cam.look_at(P.cam.global_position + s.rotated(Vector3.UP, .15))
		await G.wait(.8)
		print("rooms behind a tree: open %.2f" % F.sun_open)
		await _snap(k)
	k += 1
	G.day_t = .275      # low, over the whole country
	P.cam.global_position = h + Vector3(0, 70, 0)
	await G.wait(.3)
	P.cam.look_at(P.cam.global_position + M.sun_v.rotated(Vector3.UP, .25))
	await G.wait(1.0)
	print("rooms low sun: %.2f up, open %.2f" % [M.sun_v.y, F.sun_open])
	await _snap(k)
	k += 1
	G.day_t = .36
	await G.wait(.3)
	# high over the clouds, and far out
	for y in [2300.0, 5200.0]:
		var p: Vector3 = h + L.dir() * (y - 0.0) * .72
		_from(p, p + M.sun_v)
		await G.wait(.5)
		P.cam.look_at(p + L.sun_dir().rotated(Vector3.UP, .25) + Vector3(0, -.12, 0))
		await G.wait(.8)
		print("rooms out there: space %.2f, sun %s, open %.2f" % [L.space, L.sun_dir(), F.sun_open])
		await _snap(k)
		k += 1
	M.photo = false
	P.visible = true
	P.global_position = Vector3(2560, 6000, -3584)
	L._there(true)
	P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
	await G.wait(1.0)
	_look(L.LIGHT.normalized().rotated(Vector3.UP, .2) + Vector3(0, -.25, 0))
	await G.wait(1.2)
	print("rooms on the moon: open %.2f" % F.sun_open)
	await _snap(k)
	k += 1
	_look(Vector3(-L.LIGHT.x, .2, -L.LIGHT.z))
	await G.wait(1.2)
	print("rooms with your back to it: open %.2f" % F.sun_open)
	var t0 := Time.get_ticks_usec()
	for i in 50:
		F._sun_way(P.cam.global_position, L.LIGHT.normalized(), 1.0)
	print("rooms one look for the sun: %.2f ms" % ((Time.get_ticks_usec() - t0) / 50000.0))
	B._save("glare")


## in a duel nobody jumps out of the arena
func _arena() -> void:
	G.day_t = .97
	var P = G.player
	P.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.4)
	G.duel.on = true
	_look(Vector3(0, .8, -.6).normalized())
	P.lg.cast(D.leg_spell("giantleap"), P.hand(), P.aim_pos())
	await G.wait(2.6)
	P.lg._release()
	await G.wait(.1)
	_ok(not G.luna.going, "wound up all the way in a duel: no flight to the moon")
	var top := 0.0
	var t := 0.0
	while t < 5.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
		top = maxf(top, P.global_position.y)
	G.duel.on = false
	_ok(top > 25.0 and not G.luna.on, "only a big jump, %.0f m" % top)


## what it all costs: on the grass, into the sun, on the way, beside the moon and on it
func _cost() -> void:
	var P = G.player
	var L = G.luna
	M.sky.wx.force = "clear"
	G.ui.hud.visible = false
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp: RID = P.cam.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var time := func(what: String):
		await G.wait(1.2)
		var l := []
		var gp := 0.0
		for i in 120:
			var t0 := Time.get_ticks_usec()
			await M.get_tree().process_frame
			l.append((Time.get_ticks_usec() - t0) / 1000.0)
			gp += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		l.sort()
		print("rooms cost %s: %.1f ms a frame in the middle, slow ones %.1f; card %.1f; %s" % [what, l[60], l[114], gp / 120, M.get_viewport().get_visible_rect().size])
	if C.opt("why", "0") == "1":      # what is it that costs so much up there?
		P.global_position = Vector3(2560, 6000, -3584)
		L._there(true)
		P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
		await G.wait(1.0)
		_look(Vector3(-.85, .10, -.42).normalized())
		await time.call("everything")
		var off := func(l: Array, what: String):
			for x in l: x.layers = 0
			await time.call("without " + what)
			for x in l: x.layers = 1
		await off.call(L.rocks, "rocks")
		await off.call(L.moon, "ground")
		await off.call(L.globe, "world")
		for x in L.rocks: x.cast_shadow = 0
		await time.call("without shadows of rocks")
		M.sun.shadow_enabled = false
		await time.call("without any shadows")
		M.sun.shadow_enabled = true
		var bm: int = M.env.background_mode
		M.env.background_mode = Environment.BG_COLOR
		await time.call("without sky")
		M.env.background_mode = bm
		G.terrain.visible = false
		await time.call("without the land below")
		M.env.glow_enabled = false
		await time.call("without glow")
		M.get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		await time.call("without msaa")
		return
	G.day_t = .33
	var h: Vector3 = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	P.global_position = h
	_look(M.sun_v.rotated(Vector3.UP, .22))
	await G.wait(3.0)
	await time.call("grass, into the sun")
	_look(Vector3(-M.sun_v.x, .05, -M.sun_v.z))
	await time.call("grass, away from it")
	M.photo = true
	P.visible = false
	for y in [700.0, 1400.0, 2300.0, 4200.0]:
		var p: Vector3 = h + L.dir() * y / .62
		_from(p, h)
		await time.call("%d m up, looking down" % y)
	_from(L.centre() - L.dir() * 800.0, L.centre())
	await time.call("beside the moon")
	M.photo = false
	P.visible = true
	P.global_position = Vector3(2560, 6000, -3584)
	L._there(true)
	P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
	await G.wait(1.0)
	_look(L.LIGHT.normalized().rotated(Vector3.UP, .2) + Vector3(0, -.3, 0))
	await time.call("on the moon, into the sun")
	var e: Vector3 = L.b.transposed() * (L.home - L.eye_down()).normalized()
	_look(Vector3(e.x, .24, e.z))
	await time.call("on the moon, the world above")
	for i in 12:
		G.terrain.crater(G.terrain.at(P.global_position + Vector3(cos(i * 1.1), 0, sin(i * 1.1)) * (16 + i * 5.0)), 9, 4)
	await time.call("on the moon, twelve craters")


## Moonfall: from the ground, and for whoever is standing on it. ride=1
func _fall() -> void:
	var P = G.player
	var L = G.luna
	var S = M.sky
	var ride: bool = C.opt("ride", "0") == "1"
	var pic: bool = DisplayServer.get_name() != "headless" and C.opt("quick", "0") == "0"
	B._grid(3, 5, 960, 540)
	M.sky.wx.force = "clear"
	G.ui.hud.visible = false
	G.day_t = .97
	P.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.6)
	var p: Vector3
	if ride:
		L.home = P.global_position + Vector3(0, 2, 0)
		p = G.terrain.at(L.home)
		P.global_position = Vector3(2560, 6000, -3584)
		L._there(true)
		P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
		await G.wait(1.2)
		for i in 400:
			L._sky_turns(.1, P.cam.global_position)
		var e: Vector3 = L.b.transposed() * (L.home - L.eye_down()).normalized()
		P.yaw = atan2(-e.x, -e.z); P.pitch = .24
	else:
		var d: Vector3 = L.dir()
		p = G.terrain.at(P.global_position + Vector3(d.x, 0, d.z).normalized() * float(C.opt("off", "170")))
		P.yaw = atan2(-d.x, -d.z); P.pitch = .30
		G.terrain.aloft = true      # somebody has been up there before
		G.terrain.crater(Vector3(2560, 6009, -3584), 30, 12)
		G.terrain.aloft = false
	await G.wait(.8)
	if pic:
		await B._put(3, 960, 540)
	var h0: float = G.terrain.h(p.x, p.z)
	G.rules.hurt = true
	G.god = false
	P.hp = G.max_hp()
	if not pic:
		await G.wait(6.0)
		if C.opt("first", "0") == "1":      # everything in it has been seen once
			for k in 3:
				var big := 0.0
				if k == 0: P.lg._bit(P.global_position)
				if k == 1: P.lg._inferno(p, 58, [Color(1, .93, .66), Color(1, .42, .09), Color(.20, .07, .09)], 2.0, true)
				if k == 2: P.lg._fling(p, 22, 74, "fire", 1.5, 3.2)
				var s0 := G.now
				while G.now - s0 < 3.5:
					await M.get_tree().process_frame
					if M.get_process_delta_time() > .03:
						print("rooms cost second part %d: hitch %.0f ms after %.2f s" % [k, M.get_process_delta_time() * 1000, G.now - s0])
	if C.opt("under", "0") == "1":      # right where it comes down
		p = G.terrain.at(P.global_position + Vector3(2, 0, 0))
		h0 = G.terrain.h(p.x, p.z)
		G.god = true
		P.pitch = 1.1
	P.lg.cast(D.leg_spell("moon"), P.hand(), p)
	_ok(P.lg.moon_busy and not P.lg.free, "it can be cast%s" % (" from up there" if ride else ""))
	var t := 0.0
	var n := 0
	var at_ := [2.0, 5.0, 6.5, 7.8, 8.7, 9.3, 9.8, 10.15, 10.6, 11.4, 12.6, 15.0, 22.0, 30.0]
	var left := -1.0
	var slow := 0.0
	var sums := {}
	var shot: bool = C.opt("shot", "0") == "1"
	if shot:
		at_ = [5.0, 7.4, 8.0, 8.6, 9.2, 9.7, 10.2, 11.0, 12.0, 14.0, 17.0, 20.0, 24.0]
	if not pic:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	while t < 30.5 and n < at_.size():
		await M.get_tree().process_frame
		var dt: float = M.get_process_delta_time()
		t += dt
		if shot and t > 7.0 and not S.moon_dead and L.fell != null:
			_ok(S.moon_there() and S.moon_up(), "it can be shot while it falls")
			S.smash(S.moon_pos(), ride)
		if not ride and L.on:
			_ok(false, "you are on the moon, and nobody asked you")
			return
		if left < 0 and L.fell == null and S.moon_gone > .5:
			left = t
			print("rooms   down after %.1f s, you are at %s, going %s, health %d" % [t, P.global_position.snapped(Vector3.ONE), P.vel.snapped(Vector3.ONE), P.hp])
		if t > at_[n]:
			print("rooms   %.1f s: gap %.0f m, heat %.2f, height of the eye over the land %.0f, moon gone %.2f" % [t, (L.fell.y - L.R - h0) if L.fell != null else -1.0, L.heat, L.eye_down().y, S.moon_gone])
			if pic:
				await B._put(3, 960, 540)
			n += 1
		elif not pic or n > 0:
			slow = maxf(slow, dt)
			if not pic:
				sums[int(t * 4) / 4.0] = sums.get(int(t * 4) / 4.0, []) + [dt * 1000.0]
	if shot:
		_ok(S.moon_dead and L.fell == null and L.heat == 0 and not P.lg.moon_busy, "shot down on its way, and nothing is left hanging: dead %s, fell %s, busy %s" % [S.moon_dead, L.fell, P.lg.moon_busy])
		_ok(absf(G.terrain.h(p.x, p.z) - h0) < 1.0, "the land is whole")
		_ok(not L.on, "nobody is left up there")
		if pic:
			B._save("fall_shot")
		return
	_ok(left > 8.0 and left < 14.0, "it came down after %.1f s" % left)
	_ok(G.terrain.h(p.x, p.z) < h0 - 12.0, "and left a hole %.0f m deep" % (h0 - G.terrain.h(p.x, p.z)))
	_ok(not L.on and P.global_position.y < 2000, "everybody is back on the land")
	_ok(not G.terrain.mod.keys().any(func(k): return G.terrain.lunar(k)), "the new moon has no old holes")
	_ok(S.moon_dead and not L.there() and not P.lg.moon_busy, "it does not come back by itself")
	P.lg.free = false
	P.lg._moon(P.facing(), p)
	_ok(P.lg.free and L.fell == null, "and there is none to pull down a second time")
	P.lg._rewind(P.facing(), P.global_position)
	var t2 := 0.0
	while (S.moon_dead or S.mt > 0) and t2 < 16:
		await M.get_tree().process_frame
		t2 += M.get_process_delta_time()
	_ok(L.there(), "Unmake the Hour brings it back (%.1f s)" % t2)
	print("rooms   slowest frame %.0f ms, health %d of %d, dead %s" % [slow * 1000, P.hp, G.max_hp(), P.dead])
	if pic:
		B._save("fall_ride" if ride else "fall")
	for k in sums:
		var l: Array = sums[k]
		l.sort()
		print("rooms cost second %.2f: %.1f ms in the middle, slow %.1f, worst %.1f (%d frames)" % [k, l[l.size() / 2], l[int(l.size() * .95)], l[-1], l.size()])


## only the hole, from all sides
func _hole() -> void:
	var P = G.player
	var T = G.terrain
	B._grid(3, 2, 960, 540)
	G.ui.hud.visible = false
	G.god = true
	M.sky.wx.force = "clear"
	P.global_position = T.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.6)
	var p: Vector3 = T.at(Vector3(float(C.opt("x", "0")), 0, float(C.opt("z", "-120"))))
	T.impact(p, 235.0, 52.0)
	var slow := 0.0
	var t := 0.0
	while t < 2.5:
		await M.get_tree().process_frame
		slow = maxf(slow, M.get_process_delta_time())
		t += M.get_process_delta_time()
	for o in [Vector3(0, 260, 330), Vector3(210, 40, 90), Vector3(-90, 6, 60), Vector3(0, 1.0, 60), Vector3(-250, 30, 0), Vector3(20, 3, 20)]:
		var q: Vector3 = p + o
		q.y = T.h(q.x, q.z) + o.y if o.y < 100 else p.y + o.y
		P.vel = Vector3.ZERO
		P.global_position = q
		P.cam.global_position = q
		_look((Vector3(p.x, T.h(p.x, p.z) + 6.0, p.z) - q).normalized())
		for i in 30:
			await M.get_tree().process_frame
			P.global_position = q
			P.vel = Vector3.ZERO
		print("rooms hole: you %.1f, ground %.1f, water %.1f, eye %.1f" % [P.global_position.y, T.h(q.x, q.z), T.pond(q.x, q.z), P.cam.global_position.y])
		await B._put(3, 960, 540)
	print("rooms hole slowest frame %.0f ms, cauldron %.1f over the ground" % [slow * 1000, G.world.cauldron.position.y - T.h(G.world.cauldron.position.x, G.world.cauldron.position.z)])
	B._save("hole")


## it is on its way down, and you jump at it. when=: so many seconds after the spell
func _meet() -> void:
	var P = G.player
	var L = G.luna
	G.ui.hud.visible = false
	M.sky.wx.force = "clear"
	G.god = true
	for late in [2.5, 6.5, 8.5, 9.4]:
		G.day_t = .97
		M.sky.reset()
		P.lg.moon_busy = false
		P.states.clear()
		P.vel = Vector3.ZERO
		P.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
		await G.wait(1.5)
		P.lg.free = false
		P.lg.cast(D.leg_spell("moon"), P.hand(), G.terrain.at(P.global_position + Vector3(170, 0, -60)))
		var t := 0.0
		while t < late:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		_look((L.centre() - P.cam.global_position).normalized())
		await M.get_tree().physics_frame
		await M.get_tree().process_frame
		L.leap(1.0)
		var aimed: bool = L.going
		var on_ := -1.0
		var stood := false
		var down := -1.0
		var high := 0.0
		var far := 0.0
		while t < 26.0 and (down < 0 or t < down + 2.0 or P.air and t < down + 14.0):
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			if L.on and on_ < 0:
				on_ = t
				high = L.fell.y - L.R if L.fell != null else -1.0
			stood = stood or L.on and not P.air
			if down < 0 and M.sky.moon_dead:
				down = t
			if down > 0:
				far = maxf(far, P.global_position.y)
		_ok(aimed and on_ > 0 and on_ < down, "jumped after %.1f s, on it after %.1f s with its foot %.0f m up, stood on it %s" % [late, on_, high, stood])
		_ok(not L.on and not P.air and P.global_position.y < 500.0 and not L.going, "it hit after %.1f s and you are on the land again at %s (thrown to %.0f m)" % [down, P.global_position.snapped(Vector3.ONE), far])


## where the time goes when it hits. skip=ground+hurt+fire+late leaves something out
func _price() -> void:
	var P = G.player
	var L = G.luna
	G.ui.hud.visible = false
	M.sky.wx.force = "clear"
	G.god = true
	G.day_t = .97
	P.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	_look(L.dir())
	P.pitch = .3
	var vp: RID = M.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	G.set_meta("skip", C.opt("skip", "").split("+"))
	await G.wait(6.0)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var d: Vector3 = L.dir()
	P.lg.cast(D.leg_spell("moon"), P.hand(), G.terrain.at(P.global_position + Vector3(d.x, 0, d.z).normalized() * 170.0))
	while not M.sky.moon_dead:
		await M.get_tree().process_frame
	G.set_meta("price", {})
	var t0 := Time.get_ticks_usec()
	var was := t0
	var n := 0
	while Time.get_ticks_usec() - t0 < 4000000:
		await M.get_tree().process_frame
		var now_ := Time.get_ticks_usec()
		n += 1
		if now_ - was > 14000 or n % 20 == 0:
			var s := ""
			var q: Dictionary = G.get_meta("price")
			for k in q:
				if q[k] > 300:
					s += " %s %.1f" % [k, q[k] / 1000.0]
			print("rooms price %.2f s: frame %.1f, scripts %.1f, physics %.1f, card %.1f, draw calls %d, tris %dk |%s" % [(now_ - t0) / 1e6, (now_ - was) / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, RenderingServer.viewport_get_measured_render_time_gpu(vp), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, s])
		G.set_meta("price", {})
		was = now_
	var left_over := {}
	for q in M.find_children("*", "", true, false):
		if q.is_processing() or q.is_physics_processing() or q is RigidBody3D:
			var k: String = q.get_class() + ":" + (q.get_script().resource_path.get_file() if q.get_script() else "")
			left_over[k] = left_over.get(k, 0) + 1
	print("rooms price nodes at work: ", left_over)


## nothing but the leap goes from one to the other
func _lid() -> void:
	var P = G.player
	var L = G.luna
	var T = G.terrain
	G.day_t = .97
	G.god = true
	P.global_position = T.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(.5)
	var fly_ := func(on: bool) -> void:
		P.gold_v = 0.0
		for k in ["fly", "golden"]:
			P.states.erase(k)
			if on: P.states[k] = G.now + 999.0
	var up_ := func(secs: float) -> Array:      # as hard as it goes, straight up
		var top := -1e9
		var t := 0.0
		_hold(KEY_W, true); _hold(KEY_SHIFT, true); _hold(KEY_SPACE, true)
		while t < secs:
			await M.get_tree().physics_frame
			t += 1.0 / 60
			P.pitch = 1.45
			top = maxf(top, P.global_position.y)
		_hold(KEY_W, false); _hold(KEY_SHIFT, false); _hold(KEY_SPACE, false)
		return [top, P.global_position.y, L.on, L.space]
	fly_.call(true)
	var a: Array = await up_.call(14.0)
	_ok(a[0] < 805.0 and a[0] > 600.0 and not a[2] and a[3] < .05, "flying as high as it goes on earth: %.0f m, space %.3f" % [a[0], a[3]])
	# from there, and still flying, the leap works all the same
	_look((L.centre() - P.cam.global_position).normalized())
	await M.get_tree().physics_frame
	L.leap(1.0)
	var t := 0.0
	while not L.on and t < 9.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
	_ok(L.on, "the leap goes on to the moon from up here (%.1f s)" % t)
	fly_.call(false)
	t = 0.0
	while P.air and t < 12.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
	_ok(L.on and not P.air, "and lands on it")
	fly_.call(true)
	a = await up_.call(14.0)
	_ok(a[2] and a[0] < L.UP + 335.0 and a[0] > L.UP + 200.0, "flying as high as it goes on the moon: %.0f m, still there %s" % [a[0] - L.UP, a[2]])
	fly_.call(false)
	t = 0.0
	while P.air and t < 40.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
	# Space wound up, and then you take off; and Space still held when it wears off
	P.pitch = .3
	P.vel = Vector3.ZERO
	_hold(KEY_SPACE, true)
	await G.wait(2.0)
	var wound: float = L.wind_t
	fly_.call(true)
	await G.wait(.4)
	_ok(wound > 1.5 and L.wind_t == 0.0 and not L.shot and P.vel.y < 40.0, "wound up for %.1f s and then flying: no jump, climbing at %.0f m/s" % [wound, P.vel.y])
	await G.wait(.6)
	fly_.call(false)
	t = 0.0
	while P.air and t < 20.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
	await G.wait(1.0)
	_ok(not P.air and L.wind_t == 0.0, "back on the ground with the key still down: nothing winds up")
	_hold(KEY_SPACE, false)
	await G.wait(.4)
	_ok(not P.air and not L.shot, "and nothing goes off when you let go")
	# a jump with everything the legs have
	P.pitch = .3
	L.wind_t = 2.0
	L.crouch(.016, false)
	var top := 0.0
	t = 0.0
	while (P.air or t < .3) and t < 40.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
		top = maxf(top, P.global_position.y - L.UP)
	_ok(L.on and not P.air and top > 60.0, "the longest jump with Space: %.0f m high, %.0f s, and down on the moon again" % [top, t])
	fly_.call(true)
	await G.wait(.3)
	L.leap(1.0)
	t = 0.0
	while L.on and t < 9.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
	_ok(not L.on, "the leap takes you off it, flying or not (%.1f s)" % t)
	fly_.call(false)
	while P.air and t < 20.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
	_ok(not P.air and not L.on and P.global_position.y < 400.0, "and home after %.1f s, at %s" % [t, P.global_position.snapped(Vector3.ONE)])
	# falling back from up there, flying: not stuck in between
	P.global_position.y = 1500.0
	fly_.call(true)
	a = await up_.call(9.0)
	_ok(a[1] < 830.0, "left hanging at 1500 m, you sink to %.0f even if you push up" % a[1])
	# somebody without the leap
	fly_.call(false)
	G.sandbox = false
	var keep := [G.bar.duplicate(), G.book.duplicate()]
	G.bar = [null, null, null, null, null, null, null, null]
	G.book = []
	P.vel = Vector3.ZERO
	P.global_position = Vector3(2560, 6000, -3584)
	L._there(true)
	P.global_position = T.at(P.global_position) + Vector3(0, .1, 0)
	await G.wait(1.0)
	P.air = false
	L.wind_t = 2.0
	L.crouch(.016, false)
	t = 0.0
	while L.on and t < 8.0:
		await M.get_tree().physics_frame
		t += 1.0 / 60
	_ok(not L.on, "without the spell nobody is left up there (%.1f s)" % t)
	G.bar = keep[0]
	G.book = keep[1]
	G.sandbox = true


## a real key, held or let go
func _hold(k: int, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## swimming, going under, looking round down there, and up again
func _dive() -> void:
	var P = G.player
	var T = G.terrain
	B._grid(3, 4, 960, 540)
	G.ui.hud.visible = false
	M.sky.wx.force = "clear"
	G.day_t = float(C.opt("hour", ".42"))
	# the deepest untouched water there is, not too far from a shore
	var c := Vector3.ZERO
	var best := 0.0
	var la: Array = T.info.lakes
	var l: Array = la[int(C.opt("lake", "0")) % la.size()]
	var b0 := Vector3(l[0], 0, l[1])
	for i in 1600:
		var q: Vector3 = b0 + Vector3(sqrt(i) * 5.0 * cos(i * 2.4), 0, sqrt(i) * 5.0 * sin(i * 2.4))
		var d: float = T.pond(q.x, q.z) - T.h(q.x, q.z)
		if T.pond(q.x, q.z) > -50.0 and d > best and d < 30.0:
			best = d
			c = q
	if C.opt("sea", "") != "":
		c = Vector3(0, 0, 0)
		for i in range(0, 4000, 10):
			if T.h(float(i), 3900.0) < -9.0:
				c = Vector3(i, 0, 3900)
				break
		best = -T.h(c.x, c.z)
	var w: float = T.pond(c.x, c.z)
	print("rooms dive at ", c, " water ", w, " deep ", best)
	P.global_position = Vector3(c.x, w + 1.0, c.z)
	P.vel = Vector3.ZERO
	P.yaw = .8
	P.pitch = -.12
	await G.wait(2.5)
	w = T.pond(P.global_position.x, P.global_position.z)
	var cost_ := func() -> float:
		var n := 0
		var t0 := Time.get_ticks_usec()
		while n < 50:
			await M.get_tree().process_frame
			n += 1
		return (Time.get_ticks_usec() - t0) / 50000.0
	var dear: float = await cost_.call()
	var eye := func() -> float: return P.cam.global_position.y - T.pond(P.cam.global_position.x, P.cam.global_position.z)
	_ok(P.wet and not P.under and eye.call() > .2, "swimming on top: %.2f m below the surface, the eye %.2f above it" % [w - P.global_position.y, eye.call()])
	await B._put(3, 960, 540)
	_hold(KEY_CTRL, true)
	await G.wait(1.0)
	_ok(P.under and w - P.global_position.y > 2.0, "Ctrl takes you under: %.2f m after a second" % (w - P.global_position.y))
	await G.wait(.6)
	_hold(KEY_CTRL, false)
	await G.wait(.8)
	var y: float = P.global_position.y
	await G.wait(1.2)
	_ok(P.under and absf(P.global_position.y - y) < .4, "let go, and you stay where you are (%.2f m)" % (P.global_position.y - y))
	print("rooms a frame takes %.1f ms above, %.1f below" % [dear, await cost_.call()])
	_ok(eye.call() < -.2 and G.fx.sea.in_, "the eye is down there as well: %.2f" % eye.call())
	await B._put(3, 960, 540)
	for v in [[.8, .55], [2.6, -.5], [4.2, 1.1], [5.4, .05]]:
		P.yaw = v[0]
		P.pitch = v[1]
		await G.wait(.7)
		await B._put(3, 960, 540)
	# forwards, where you look
	P.pitch = 0.0
	var a: Vector3 = P.global_position
	_hold(KEY_W, true)
	await G.wait(.5)
	await B._put(3, 960, 540)
	await G.wait(.9)
	_hold(KEY_W, false)
	_ok(a.distance_to(P.global_position) > 2.0, "and swim: %.1f m in 1.4 s, %.1f of it up or down" % [a.distance_to(P.global_position), P.global_position.y - a.y])
	# a spell goes off where it is aimed at and not in your hand
	P.pitch = .1
	await G.wait(.4)
	var dry: float = P.mid().distance_to(T.ray(P.mid(), -P.eye.basis.z, 200.0, false))
	_ok(P.mid().distance_to(P.aim) > dry * .6 - 1.0, "aiming %.1f m ahead, and %.1f m is what there is room for" % [P.mid().distance_to(P.aim), dry])
	var q_ = P.mg.shoot(P.mid() + Vector3(0, .5, 0), Vector3(0, 9, 0), {"el": "fire", "el2": "", "tw": [], "size": 1.0, "form": "orb", "dmg": 1, "id": "x"})
	await G.wait(.35)
	_ok(is_instance_valid(q_) and q_.is_processing(), "a thrown spell flies on under water")
	if is_instance_valid(q_): q_.queue_free()
	_hold(KEY_CTRL, true)
	await G.wait(best / 3.0 + 1.0)
	_hold(KEY_CTRL, false)
	var bed: float = T.h(P.global_position.x, P.global_position.z)
	_ok(P.global_position.y < bed + 1.2 and P.global_position.y > bed - .3, "the bottom stops you: %.2f m over it, %.1f m down" % [P.global_position.y - bed, w - P.global_position.y])
	P.pitch = -.1
	await G.wait(.6)
	await B._put(3, 960, 540)
	P.pitch = .5
	await G.wait(.5)
	await B._put(3, 960, 540)
	var hop := -99.0
	_hold(KEY_SPACE, true)
	for i in 900:
		await M.get_tree().process_frame
		hop = maxf(hop, P.global_position.y - w)
		if not P.under:
			break
	_hold(KEY_SPACE, false)
	await G.wait(1.5)
	_ok(not P.under and P.wet and eye.call() > .2, "Space brings you up again, %.2f m below the surface, eye %.2f" % [w - P.global_position.y, eye.call()])
	P.pitch = -.1
	await B._put(3, 960, 540)
	# Ctrl with the hooks on must not fire them from in here
	_ok(G.fx.sea.k < .05, "and it looks as it always did")
	G.day_t = .97
	await G.wait(1.0)
	_hold(KEY_CTRL, true)
	await G.wait(1.3)
	_hold(KEY_CTRL, false)
	P.pitch = .15
	await G.wait(.8)
	await B._put(3, 960, 540)
	B._save("dive" + C.opt("nr", ""))


## down in it: is there ground everywhere, and does the eye come along?
func _deep() -> void:
	var P = G.player
	var T = G.terrain
	B._grid(4, 2, 720, 405)
	G.ui.hud.visible = false
	G.god = true
	M.sky.wx.force = "clear"
	var c := Vector3(float(C.opt("x", "-197")), 0, float(C.opt("z", "400")))
	P.global_position = T.at(c + Vector3(0, 0, 20)) + Vector3(0, .1, 0)
	await G.wait(2.0)
	for i in int(C.opt("n", "1")):
		T.impact(T.at(c), 235.0, 52.0)
		await G.wait(3.5)
	await G.wait(float(C.opt("late", "0")))
	var worst := 0.0
	var k_ := 0
	for i in 8:
		var a := i * TAU / 8
		var q: Vector3 = T.at(c + Vector3(cos(a), 0, sin(a)) * (70.0 if i % 2 else 130.0))
		P.vel = Vector3.ZERO
		P.global_position = q + Vector3(0, .1, 0)
		P.yaw = a + PI * (.5 if i % 2 else 1.1)
		P.pitch = -.05 if i % 4 < 2 else .25
		await G.wait(1.3)
		var e: Vector3 = P.cam.global_position
		var off: float = e.y - P.global_position.y
		worst = maxf(worst, absf(off - 1.6))
		print("rooms deep %d: you %.1f, ground %.1f, water %.1f, eye %.1f above you, %.1f over its ground" % [i, P.global_position.y, T.h(P.global_position.x, P.global_position.z), T.pond(P.global_position.x, P.global_position.z), off, e.y - T.h(e.x, e.z)])
		await B._put(4, 720, 405)
	P.global_position = T.at(c + Vector3(0, 0, 60)) + Vector3(0, .1, 0)
	await G.wait(.5)
	var q_ = P.mg.shoot(P.mid() + Vector3(0, .5, 0), Vector3(0, 6, 0), {"el": "fire", "el2": "", "tw": [], "size": 1.0, "form": "orb", "dmg": 1, "id": "x"})
	await G.wait(.4)
	_ok(is_instance_valid(q_) and q_.is_processing(), "a thrown spell flies, %.1f m below the sea" % -P.global_position.y)
	if is_instance_valid(q_): q_.queue_free()
	_ok(worst < 4.5, "the eye comes along everywhere (%.1f m off at most)" % worst)
	# every square that is drawn has to know how deep it goes
	var bad := 0
	var most := 0.0
	for k in T.nodes:
		var m: MeshInstance3D = T.nodes[k]
		if not m.visible or (k >> 20) > 2:
			continue
		var box: AABB = m.custom_aabb
		var lo := 1e9
		for z in range(0, int(box.size.z), 4):
			for x in range(0, int(box.size.x), 4):
				lo = minf(lo, T.h(m.position.x + x, m.position.z + z))
		k_ += 1
		if lo < box.position.y:
			bad += 1
			most = maxf(most, box.position.y - lo)
	_ok(bad == 0, "%d of %d squares reach lower than the card is told, by up to %.1f m" % [bad, k_, most])
	B._save("deep" + C.opt("nr", ""))


## spells that colour the sky: up there is no air to be coloured
func _stain() -> void:
	var P = G.player
	var L = G.luna
	B._grid(4, 3, 720, 405)
	G.ui.hud.visible = false
	G.god = true
	G.day_t = .97
	L.home = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, 2, 0)
	var ids: Array = Array(C.opt("ids", "nuke,thunder,starfall,zeus,furnace,kirin,below,supernova,everyone,cheese,blackvow,domain").split(","))
	for id in ids:
		P.global_position = Vector3(2560, 6000, -3584)
		L._there(true)
		P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
		P.hp = G.max_hp()
		P.cds.clear()
		await G.wait(.3)
		P.pitch = .16
		var aim: Vector3 = G.terrain.at(P.global_position + P.facing() * 42.0)
		P.lg.cast(D.leg_spell(id), P.hand(), aim)
		var t := 0.0
		var most := 0.0
		while t < 4.0 + float(C.opt("late", "0")):
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			most = maxf(most, G.fx.mood_a)
			if t > 1.2 and G.fx.mood_a > .55 and C.opt("late", "0") == "0":
				break
		await B._put(4, 720, 405)
		var pi_: int = G.terrain._ix(P.global_position.x, P.global_position.z) * 4
		print("rooms ground paint %s, lamp %.2f, night %.2f, clear %.2f, cover %.2f" % [G.terrain.paint.slice(pi_, pi_ + 4), M.sun.light_energy, M.sky.night_k, M.sky.clear_k, M.sky.wx.v.cover])
		print("rooms stain %s: sky colour %.2f after %.1f s, on %s" % [id, most, t, L.on])
		P.lg.hold = {}
		while G.fx.mood_a > .02 and t < 9.0:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
	B._save("stain" + C.opt("nr", ""))


## a rock from close by
func _rock() -> void:
	var P = G.player
	var L = G.luna
	B._grid(2, 1, 960, 540)
	G.ui.hud.visible = false
	P.global_position = Vector3(2560, 6000, -3584)
	L._there(true)
	P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
	await G.wait(1.0)
	for r in L.rocks:
		var best := Vector3.ZERO
		var b_ := 0.0
		for i in r.multimesh.instance_count:
			var T: Transform3D = r.multimesh.get_instance_transform(i)
			if T.basis.get_scale().x > b_:
				b_ = T.basis.get_scale().x
				best = T.origin
		var w := Vector3(2560 + wrapf(best.x - 2560, -512, 512), 0, -3584 + wrapf(best.z + 3584, -512, 512))
		P.visible = false
		P.global_position = G.terrain.at(w + Vector3(b_ * 2.4, 0, b_ * 1.2)) + Vector3(0, .1, 0)
		_look((G.terrain.at(w) + Vector3(0, b_ * .1, 0) - P.global_position).normalized())
		await G.wait(1.2)
		print("rooms rock size %.1f at %s" % [b_, w])
		await B._put(2, 960, 540)
	B._save("rock")


## does anything in the sky jump? How large and where the moon and the world are, frame by frame. way=up, fall, home
## what there is to see once everybody has had their turn, just before the frame is drawn
class Last extends Node:
	signal done
	func _ready() -> void:
		process_priority = 1000000
	func _process(_dt: float) -> void:
		done.emit()


func _smooth() -> void:
	var P = G.player
	var L = G.luna
	M.sky.wx.force = "clear"
	G.god = true
	G.ui.hud.visible = false
	G.day_t = .97
	var way: String = C.opt("way", "up")
	P.global_position = G.terrain.at(Vector3(1, 0, 30)) + Vector3(0, .1, 0)
	await G.wait(1.5)
	if way == "up":
		_look(L.dir())
		await G.wait(.3)
		L.leap(1.0)
	else:
		L.home = P.global_position + Vector3(0, 2, 0)
		var p: Vector3 = G.terrain.at(L.home)
		P.global_position = Vector3(2560, 6000, -3584)
		L._there(true)
		P.global_position = G.terrain.at(P.global_position) + Vector3(0, .1, 0)
		await G.wait(1.5)
		if way == "fall":
			P.lg.cast(D.leg_spell("moon"), P.hand(), p)
		else:
			P.pitch = .5
			P.air = false
			L.leap(1.0)
	var was := {}
	var worst := {}
	var t := 0.0
	var said := 0.0
	var eye_ := Last.new()
	M.add_child(eye_)
	while t < 25.0:
		await eye_.done
		var dt: float = M.get_process_delta_time()
		t += dt
		var now_: Dictionary = L.looks()
		now_["on"] = L.on
		for k in ["moon", "world"]:
			if not now_.has(k) or not was.has(k):
				continue
			var a: Array = was[k]
			var c_: Array = now_[k]
			var grow: float = absf(log(c_[0] / a[0])) * 100.0      # percent
			var turn: float = rad_to_deg(a[1].angle_to(c_[1])) / maxf(dt * 60.0, 1.0)
			grow /= maxf(dt * 60.0, 1.0)
			if not worst.has(k):
				worst[k] = []
			worst[k].append([grow, turn, t, c_[0], c_[2], L.on != was.on])
		was = now_
		if t > said:
			said += .5
			var s := ""
			for k in ["moon", "world"]:
				if now_.has(k):
					s += "  %s %.1f deg wide (%s)" % [k, rad_to_deg(now_[k][0]) * 2, now_[k][2]]
			print("rooms   %.1f s: eye %.0f, speed %.0f, on %s%s" % [t, L.eye_down().y, P.vel.length(), L.on, s])
		if way == "up" and L.on and not P.air or way == "fall" and L.fell == null and t > 5 or way == "home" and not L.on and not P.air:
			break
	print("rooms   done after %.1f s" % t)
	for k in worst:
		for i in 2:
			worst[k].sort_custom(func(x, y): return x[i] > y[i])
			for w in worst[k].slice(0, 5):
				print("rooms   %s biggest %s: %.1f %% and %.2f deg in one frame at %.2f s, %.1f deg wide, %s%s" % [k, ["growth", "turn"][i], w[0], w[1], w[2], rad_to_deg(w[3]) * 2, w[4], ", at the hand-over" if w[5] else ""])


## the island behind the walls. v=name+name: which views
func _isle() -> void:
	var P = G.player
	var T = G.terrain
	var I: Dictionary = T.info.isle
	var X: float = I.at[0]
	var Z: float = I.at[1]
	var V := {"hill": [Vector3(-470, 46, 7575), Vector3(-60, 30, 7390)], "gate": [Vector3(X + 8, 9, Z + 1085), Vector3(X, 26, Z + 1018)], "south": [Vector3(X + 40, 90, Z + 1150), Vector3(X, 20, Z + 900)],
		"town": [Vector3(X - 90, 60, Z - 985), Vector3(X, 8, Z - 930)], "street": [Vector3(X - 2, 6.5, Z - 992), Vector3(X - 6, 12, Z - 930)], "square": [Vector3(X + 14, 9, Z - 905), Vector3(X, 5, Z - 940)], "market": [Vector3(X + 26, 12, Z + 70), Vector3(X, 5, Z + 100)], "capital": [Vector3(X + 120, 95, Z + 300), Vector3(X, 20, Z)],
		"castle": [Vector3(X + 30, 24, Z + 90), Vector3(X, 42, Z - 14)], "high": [Vector3(X + 900, 900, Z + 2100), Vector3(X, 0, Z)], "wood": [Vector3(-1390, 22, 6060), Vector3(-1420, 34, 5980)], "woodtop": [Vector3(-1180, 110, 6180), Vector3(-1420, 30, 6000)],
		"north": [Vector3(X - 300, 140, 4500), Vector3(X, 0, 5400)], "farm": [Vector3(300, 26, 6640), Vector3(271, 12, 6588)], "wall": [Vector3(X + 180, 62, Z + 880), Vector3(X + 20, 52, Z + 900)], "roofs": [Vector3(X + 92, 33, Z + 40), Vector3(X - 60, 22, Z + 130)],
		"sea": [Vector3(300, 60, 3600), Vector3(X, 30, 6000)], "canal": [Vector3(X + 34, 9, Z - 1000), Vector3(X + 34, 7, Z - 930)], "port": [Vector3(-70, 26, 4735), Vector3(-130, 3, 4805)], "keep": [Vector3(-1290, 62, 5720), Vector3(-1330, 38, 5660)], "lost": [Vector3(X - 40, 24, Z + 870), Vector3(X, 20, Z + 985)]}
	G.folk_on = true
	G.ui.hud.visible = false
	M.sky.wx.force = "clear"
	G.day_t = float(C.opt("day", ".40"))
	var l: PackedStringArray = C.opt("v", "hill+gate+town+street+capital+castle").split("+")
	B._grid(3, 2, 960, 540)
	M.photo = true
	for n in l:
		var q: Array = V[n]
		var g: float = T.h(q[0].x, q[0].z)
		var e: Vector3 = q[0] + Vector3(0, maxf(0.0, g + 2.2 - q[0].y), 0)
		P.global_position = Vector3(e.x, maxf(g, 1.0) + .2, e.z)
		P.vel = Vector3.ZERO
		_from(e, q[1])
		await G.wait(2.6)
		_from(e, q[1])
		print("rooms isle ", n, " fps ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		await _snap(0)
	M.photo = false
	B._save("isle" + C.opt("nr", "1"))


## the giants: how they stand, walk, grab and fall. "part=giants v=a+b"
func _giants() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	M.sky.wx.force = "clear"
	M.photo = true
	var V = C.opt("v", "walk").split("+")
	var o: Vector3 = T.at(Vector3(float(C.opt("x", "420")), 0, float(C.opt("z", "7620"))))
	P.global_position = o + Vector3(0, 0, 30)
	await G.wait(2.0)
	B._grid(3, int(ceil(V.size() / 3.0)), 640, 420)
	var i := 0
	for v in V:
		for c in G.creatures.duplicate():
			if c.team == 0:
				G.creatures.erase(c)
				c.queue_free()
		P.dead = false
		P.hp = 400.0
		P.grip = null
		G.god = v != "eat"
		var q = v.split(":")          # kind:move:when:size
		var k: String = q[0]
		var m: String = q[1] if q.size() > 1 else "walk"
		var when := float(q[2]) if q.size() > 2 else .5
		var s := float(q[3]) if q.size() > 3 else 1.0
		var c = M.spawn(k, o, {"scale": s})
		c.rotation.y = 0
		P.global_position = T.at(o + Vector3(.8, 0, 3.6 * s if m != "walk" else 45.0))
		P.vel = Vector3.ZERO
		if m in ["gbite", "gsweep", "gcombo"]:
			P.global_position.y += 7.0 * s
		if m == "gleap":
			P.global_position = o + Vector3(0, 15, 9)
		var back := -1.0 if m in ["gswat", "fall"] else 1.0
		var eye: Vector3 = o + Vector3(13, 6.5, 17) * s * .8
		if m == "walk":
			await G.wait(1.6)
			eye = c.global_position + Vector3(12, 5.5, 14) * s * .9
		elif m == "fall":
			c.part = "nape"
			c.asked_f = Engine.get_process_frames()
			c.damage(4000.0, "metal")
			print("dead ", c.dead, " hp ", c.hp)
			await G.wait(when)
		else:
			c.busy = 0
			c.cd = 9
			c._go(m, P.global_position + Vector3(0, .8, 0), "L", 1.0 if when > 4 else 0.0)
			if m == "ggrab":
				c.mind_t = 9
				c.tgt = P
			var at: float = c.ml * when if when <= 1.0 else c.ml + c.mr * (when - 1.0)
			if when > 4: at = 3.0
			var z := 0.0
			while z < at:
				if m in ["gbite", "gsweep", "gcombo", "gleap"] and P.grip == null:
					P.vel = Vector3.ZERO
				await P.get_tree().process_frame
				z += P.get_process_delta_time()
		_from(eye, (c.global_position if is_instance_valid(c) else o) + Vector3(0, 5.0 * s, 0))
		await P.get_tree().process_frame
		await P.get_tree().process_frame
		await B._put(3, 640, 420)
		print(v, " mv=", c.mv if is_instance_valid(c) else "-", " held=", is_instance_valid(c) and c.held != null, " grip=", P.grip != null, " hp=", int(P.hp), " tall=", snappedf(c._w("head").y - c.global_position.y, .1) if is_instance_valid(c) else 0.0)
		i += 1
	B._save("giants" + C.opt("nr", "1"))


## do they catch you, can you get out, does the neck do it, and do they come by themselves? "part=giantai k=gawker"
func _giantai() -> void:
	var P = G.player
	var T = G.terrain
	var o: Vector3 = T.at(Vector3(420, 0, 7620))
	G.god = false
	P.global_position = o
	await G.wait(1.5)
	for k in C.opt("k", "gawker").split("+"):
		for way in C.opt("way", "eat+wriggle+nape+legs+eyes").split("+"):
			P.dead = false
			P.hp = P.max_hp() if P.has_method("max_hp") else 200.0
			P.grip = null
			P.global_position = o
			var c = M.spawn(k, T.at(o + Vector3(0, 0, -22)), {"scale": .8})
			c.keep = true
			var seen := {}
			var z := 0.0
			var pressed := false
			while z < 16.0 and is_instance_valid(c):
				await P.get_tree().process_frame
				z += P.get_process_delta_time()
				if way != "eat" and way != "wriggle" and z > 1.0 and not seen.has("hit"):
					seen["hit"] = "1.0"
					var p: Vector3 = {"nape": c.nape(), "legs": c._w("shinL"), "eyes": c._w("head", Vector3(0, .95, 1.0))}[way]
					var was: float = c.hp
					for x in G.magic.foes(p, .6):
						G.magic.strike(x, {"el": "metal", "el2": "", "tw": [], "size": 1.0, "dmg": 160.0 if way == "nape" else 90.0, "form": "bolt"}, 1.0, Vector3.ZERO)
					print("   ", way, " touched ", c.part, " took ", int(was - c.hp), " of ", int(c.maxhp), " dead ", c.dead)
				if c.mv != "" and not seen.has(c.mv):
					seen[c.mv] = "%.1f" % z
				if P.grip != null and not seen.has("GRIP"):
					seen["GRIP"] = "%.1f" % z
				if way == "wriggle" and P.grip != null:
					P.grip[2] += .02
				if way == "wriggle" and seen.has("GRIP") and P.grip == null and not seen.has("OUT"):
					seen["OUT"] = "%.1f v %.0f held %s" % [z, P.vel.y, c.held != null]
					break
				if P.dead:
					seen["EATEN"] = "%.1f" % z
					break
				if c.dead and z > 4.0:
					break
			print("rooms giantai ", k, " ", way, " ", seen, " hp ", int(P.hp))
			if is_instance_valid(c):
				G.creatures.erase(c)
				c.queue_free()
			if P.dead:
				M.respawn()
				await G.wait(1.0)
	print("rooms giantai done")


## how many come by themselves, and where
func _march() -> void:
	G.sandbox = false
	G.rules.mobs = true
	G.god = true
	var mr = M.get_node("March")
	for p in [Vector3(300, 0, 7700), Vector3(-60, 0, 7290), Vector3(1050, 0, 5900), Vector3(-60, 0, 6330)]:
		G.player.global_position = G.terrain.at(p)
		for c in mr.all:
			if is_instance_valid(c):
				G.creatures.erase(c); c.queue_free()
		await G.wait(1.0)
		await G.wait(12.0)
		var l := []
		for c in mr.all:
			if is_instance_valid(c):
				l.append("%s %.1f (%d,%d) %s" % [c.kind, c.sc, c.global_position.x, c.global_position.z, c.mv])
		print("rooms march at ", p, " n ", mr.all.size(), " ", l)


## a great hole, and who is left hanging over it. "part=holes"
func _holes() -> void:
	var P = G.player
	var T = G.terrain
	var S = M.saga
	G.god = true
	var e: Dictionary = S.sellers.joss
	P.global_position = T.at(Vector3(S._along(e, S.moment() * 720.0)[0].x, 0, S._along(e, S.moment() * 720.0)[0].y) + Vector3(9, 0, 9))
	await G.wait(3.0)
	var c: Vector3 = e.bits[-1].global_position
	print("rooms holes before ", c, " gap ", c.y - T.h(c.x, c.z))
	G.net.op(0, "crater_", [c, 60.0, 55.0])
	await G.wait(6.0)
	for n in [e.fig] + e.bits:
		var p: Vector3 = n.global_position
		print("rooms holes joss ", p, " over the ground ", snappedf(p.y - T.h(p.x, p.z), .01), " ground ", snappedf(T.h(p.x, p.z), .1))
	var l: Vector3 = T.at(c) + Vector3(0, 30, 0)      # the water is gone from under them
	var fs := []
	for i in 6:
		var f = M.spawn("fish", l + Vector3(i * 2 - 6, 0, 0), {"team": 2})
		f.keep = true
		fs.append(f)
	P.global_position = l + Vector3(12, 0, 0)
	for k in 8:
		await G.wait(.2)
		print("rooms holes first ", fs.map(func(f): return "gone" if not is_instance_valid(f) else "%s hp%.0f y%.0f g%.1f" % ["dead" if f.dead else "alive", f.hp, f.global_position.y, f.gasp]).slice(0, 3))
	for k in 7:
		await G.wait(2.0)
		var o := []
		for f in fs:
			if is_instance_valid(f) and not f.dead:
				o.append("%.1f/%.0f" % [f.global_position.y - T.under(f.global_position.x, f.global_position.z, f.global_position.y), f.gasp])
		print("rooms holes fish over ground/gasping after ", (k + 1) * 2, " s: ", o)
	# and how high
	P.global_position = l + Vector3(0, 300, 0)
	print("rooms holes lid at 2000: ", G.luna.lid(2000.0, 60.0), " at 2599: ", G.luna.lid(2599.0, 60.0))


## a horse, and the buggy. "part=rides"
func _rides() -> void:
	var P = G.player
	var T = G.terrain
	var O = G.luna.post
	G.ui.hud.visible = false
	B._grid(3, 2, 960, 540)
	var o: Vector3 = T.at(Vector3(float(C.opt("x", "420")), 0, float(C.opt("z", "7620"))))
	P.global_position = o
	await G.wait(1.5)
	var h = M.spawn("horse", T.at(o + Vector3(2, 0, 0)), {"team": 2, "tint": Color(1.5, 1.05, .55, .6)})
	await P.get_tree().process_frame
	print("rooms rides offers: ", M._near_use())
	M.use()
	await G.wait(.8)
	print("rooms rides on ", P.steed.k, " horses left ", G.creatures.filter(func(c): return c.kind == "horse").size(), " seat ", P.mdl.global_position.y - P.global_position.y)
	M.photo = true
	for i in 3:
		P.vel = Vector3.ZERO
		M.auto_in = Vector2(0, -1) if i > 0 else Vector2.ZERO
		await G.wait(.3 if i == 0 else 1.4 if i == 1 else .45)
		if i == 2:
			P.vel.y = 9.0
			P.air = true
			await G.wait(.25)
		var f := Vector3(sin(P.steed.dy), 0, cos(P.steed.dy))
		var q: Vector3 = P.global_position
		_from(q + f * 3.2 + f.cross(Vector3.UP) * 5.2 + Vector3(0, 2.2, 0), q + Vector3(0, 1.4, 0))
		await P.get_tree().process_frame
		await B._put(3, 960, 540)
		print("rooms rides speed ", snappedf(Vector2(P.vel.x, P.vel.z).length(), .1))
	M.auto_in = Vector2.ZERO
	await G.wait(1.0)
	M.use()
	await G.wait(.6)
	var l: Array = G.creatures.filter(func(c): return c.kind == "horse")
	print("rooms rides off '", P.steed.k, "' horses ", l.size(), " from you ", l[0].global_position.distance_to(P.global_position) if l.size() > 0 else -1.0, " kept ", l[0].kept() if l.size() > 0 else false, " same coat ", l[0].mk[1] if l.size() > 0 else 0)
	M.photo = false
	P.global_position = Vector3(2560, 6000, -3584)
	G.luna._there(true)
	await G.wait(.6)
	var e: Dictionary = O._car()
	P.global_position = G.luna._near(e.p) + Vector3(1.9, .3, 0)
	await G.wait(.8)
	print("rooms rides offers: ", M._near_use())
	M.use()
	await G.wait(.5)
	M.photo = true
	for i in 3:
		M.auto_in = Vector2(0, -1) if i > 0 else Vector2.ZERO
		await G.wait(.3 if i == 0 else 1.3)
		var f := Vector3(sin(P.steed.dy), 0, cos(P.steed.dy))
		var q: Vector3 = P.global_position
		_from(q + f * 3.0 + f.cross(Vector3.UP) * 4.0 + Vector3(0, 2.0, 0), q + Vector3(0, .8, 0))
		await P.get_tree().process_frame
		await B._put(3, 960, 540)
		print("rooms rides buggy ", P.steed.k, " speed ", snappedf(Vector2(P.vel.x, P.vel.z).length(), .1), " shown at camp ", e.n.visible)
	M.auto_in = Vector2.ZERO
	await G.wait(1.2)
	var at: Vector3 = P.global_position
	M.use()
	await G.wait(.4)
	print("rooms rides left '", P.steed.k, "' buggy from where you got off ", snappedf(G.luna._near(e.p).distance_to(at), .01), " shown ", e.n.visible)
	B._save("rides")


## fifteen metres of you. "part=bigger"
func _bigger() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	G.rules.hurt = false
	B._grid(3, 3, 860, 484)
	var o: Vector3 = T.at(Vector3(float(C.opt("x", "420")), 0, float(C.opt("z", "7620"))))
	P.global_position = o
	await G.wait(1.5)
	G.look = P.LOOK.full({"race": 0, "hair": 14, "hairc": "2a2030", "eye": "5aa04a", "top": 8, "pants": 7, "pantsc": "b8283a", "hat": 5})
	P.restyle()
	P.lg._colossus(Vector3.ZERO, Vector3.ZERO)
	M.photo = true
	var shot := func(tag: String) -> void:
		var f := Vector3(sin(P.steed.dy), 0, cos(P.steed.dy))
		var q: Vector3 = P.global_position
		_from(q + f * 17.0 + f.cross(Vector3.UP) * 17.0 + Vector3(0, 9, 0), q + f * 2.0 + Vector3(0, 7.5, 0))
		await P.get_tree().process_frame
		await B._put(3, 860, 484)
		print("rooms bigger ", tag, " ", P.steed.k, " settled ", P.steed.settled(), " move ", P.steed.mv_, " speed ", snappedf(Vector2(P.vel.x, P.vel.z).length(), .1))
	await G.wait(.35)
	await shot.call("growing")
	await G.wait(1.4)
	await shot.call("standing")
	var f0 := Vector3(sin(P.steed.dy), 0, cos(P.steed.dy))
	_from(P.global_position + f0 * 6.5 + f0.cross(Vector3.UP) * 1.6 + Vector3(0, 13.6, 0), P.global_position + Vector3(0, 13.4, 0))
	await B._put(3, 860, 484)
	var c = M.spawn("golem", T.at(P.global_position + P.facing() * 7.0), {"team": 0})
	await P.get_tree().process_frame
	var h0: float = c.hp
	P.aim = c.mid()
	P.art("gfist", "earth")
	await G.wait(.25)
	G.ts = .02
	await shot.call("fist")
	G.ts = 1.0
	await G.wait(.8)
	print("rooms bigger fist took ", h0 - (c.hp if is_instance_valid(c) else 0.0), " of ", h0)
	P.art("gstamp", "earth")
	await G.wait(.40)
	await shot.call("stamp")
	await G.wait(1.0)
	P.art("gslam", "earth")
	await G.wait(.56)
	await shot.call("slam")
	await G.wait(1.2)
	M.auto_in = Vector2(0, -1)
	await G.wait(1.3)
	await shot.call("walking")
	M.auto_in = Vector2.ZERO
	await G.wait(.8)
	M.use()
	await G.wait(.7)
	await shot.call("climbed out")
	await G.wait(1.2)
	await shot.call("fallen")
	print("rooms bigger over: riding '", P.steed.k, "' you are seen ", P.mdl.visible, " at ", snappedf(P.global_position.y - T.h(P.global_position.x, P.global_position.z), .1), " m")
	M.photo = false
	B._save("bigger")


## the astronaut's things on a person. "part=suit"
func _suit() -> void:
	var P = G.player
	var L = P.LOOK
	G.ui.hud.visible = false
	B._grid(4, 3, 640, 720)
	P.global_position = G.terrain.at(Vector3(420, 0, 7620))
	await G.wait(1.5)
	M.photo = true
	var sets := [L.IDEAS["Moonwalker"], L.IDEAS["Moonwalker"].merged({"hat": 26, "hair": 14, "hairc": "b03a2e"}, true), {"v": 2, "hair": 29, "hat": 5, "top": 8, "pants": 7, "shoes": 9, "gloves": 9, "back": 9, "cape": 1, "neck": 1, "held": 8}]
	if C.opt("idea") != "":
		var d: Dictionary = L.IDEAS[C.opt("idea").replace("_", " ")]
		if C.opt("idea") == "Boilerhand":      # every robot part there is
			var m := {"v": 2, "hair": 29, "hat": 5, "top": 8, "pants": 7, "shoes": 2, "cape": 1, "neck": 1, "held": 0}
			sets = [d, L.IDEAS["Junkyard wireless"], L.IDEAS["Junkyard wireless"].merged({"hat": 27, "hatc": "2f8f86", "gloves": 14, "armour": 4, "back": 11}, true)] if C.opt("v") == "" else [m.merged({"gloves": 12}), m.merged({"gloves": 13}), m.merged({"gloves": 14})]
		else:
			sets = [d, d.merged({"back": 0}, true), {"v": 2, "hair": 31, "hairc": "b03a2e", "hat": 5, "horns": 8, "beard": 7, "mouth": 14, "top": 8, "pants": 7, "shoes": 10, "tail": 9, "tailc": "b83a3a", "back": 10, "cape": 1, "neck": 1, "held": 10}]
	for i in 3:
		G.look = L.full(sets[i])
		P.restyle()
		await G.wait(1.0)
		for k in 4:
			M.auto_in = Vector2(0, -1) if k > 1 else Vector2.ZERO
			await G.wait(.25 if k < 2 else .62)
			var f: Vector3 = P.facing()
			var q: Vector3 = P.global_position + Vector3(0, .95, 0)
			var s := f.cross(Vector3.UP)
			_from(q + [f * 2.0 - s * .7, -f * 1.9 + s * .9, f * 1.4 - s * 1.7, -f * 1.5 - s * 1.5][k] * float(C.opt("near", "1")) + Vector3(0, .35, 0), q)
			await P.get_tree().process_frame
			await B._put(4, 640, 720)
		M.auto_in = Vector2.ZERO
		await G.wait(.4)
	M.photo = false
	B._save("suit")


## how the land lies round a place. "part=lay n=wardport"
func _lay() -> void:
	var T = G.terrain
	var n: String = C.opt("n", "wardport")
	var c := Vector3(float(C.opt("x", "-130")), 0, float(C.opt("z", "4712")))
	print("rooms lay ", n, " ", c, " spots ", G.world.spots.get("ward_pier", 0))
	for z in range(-60, 241, 20):
		print("rooms lay z%d " % (c.z + z), range(-120, 121, 20).map(func(x): return "%.0f" % T.h(c.x + x, c.z + z)))


## how long a picture takes at the heavy places of the island, and with giants about. "part=islepace"
func _islepace() -> void:
	var P = G.player
	var T = G.terrain
	var I: Dictionary = T.info.isle
	var X: float = I.at[0]
	var Z: float = I.at[1]
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp: RID = P.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	M.sky.wx.force = "clear"
	G.rules.hurt = false
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await G.wait(.5)
	print("rooms islepace size ", P.get_viewport().size, " screen ", DisplayServer.screen_get_size())
	var L := {"village": [Vector3(G.world.spots.village) + Vector3(14, 0, 14), 0.0], "gate": [Vector3(X + 8, 0, Z + 1085), 0.0], "street": [Vector3(X - 2, 0, Z - 992), PI], "capital": [Vector3(X + 60, 0, Z + 120), .5], "wood": [Vector3(-1390, 0, 6060), .4], "farm": [Vector3(300, 0, 6640), .5], "giants": [Vector3(X - 300, 0, Z + 800), 0.0]}
	for n in L if C.opt("v", "") == "" else Array(C.opt("v", "").split("+")):
		P.global_position = T.at(L[n][0]) + Vector3(0, .2, 0)
		P.yaw = L[n][1]
		P.pitch = .05
		P.vel = Vector3.ZERO
		if n == "giants":
			for i in 5:
				M.spawn(["gawker", "bolter", "leaper", "pitcher", "creeper"][i], T.at(P.global_position + Vector3(-30 + i * 15, 0, -45)), {"team": 0})
		await G.wait(4.0)
		var t0 := Time.get_ticks_usec()
		var last := t0
		var l := []
		var gpu := 0.0
		var cpu := 0.0
		var rc := 0.0
		while last - t0 < 2500000:
			P.yaw += .004
			await P.get_tree().process_frame
			var q := Time.get_ticks_usec()
			l.append((q - last) / 1000.0)
			last = q
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			rc += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000
		l.sort()
		print("rooms islepace %-8s %3.0f fps, slowest 1%% %.0f ms, card %.1f, scripts %.1f, drawing %.1f, calls %d, tris %.1f M, creatures %d" % [n, l.size() / 2.5, l[int(l.size() * .99)], gpu / l.size(), cpu / l.size(), rc / l.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, G.creatures.size()])


## hooks and heavy hands on the walls and houses of the island. "part=siege"
func _siege() -> void:
	var P = G.player
	var T = G.terrain
	var I: Dictionary = T.info.isle
	var X: float = I.at[0]
	var Z: float = I.at[1]
	G.rules.hurt = false
	var G_ = P.lg.get("gleg") if P.lg.get("gleg") != null else load("res://scripts/gear.gd").new()
	if G_.get_parent() == null:
		G_.own = P
		G_.set("ter", T)
	# a hook on the outer wall, on a house, and on a trunk in the forest
	for w in [["wall", Vector3(X - 300, 0, Z + 760), Vector3(0, .35, -1)], ["house", Vector3(X - 2, 0, Z - 992), Vector3(.9, .25, .4)], ["tree", Vector3(-1390, 0, 6060), Vector3(0, .2, -1)]]:
		P.global_position = T.at(w[1]) + Vector3(0, .2, 0)
		P.vel = Vector3.ZERO
		await G.wait(2.5)
		var got := []
		for a in 12:
			var d: Vector3 = (w[2] as Vector3).normalized().rotated(Vector3.UP, a * TAU / 12)
			var h: Dictionary = G_._touch(P.mid(), P.mid() + d * 150.0)
			if not h.is_empty():
				got.append("%.0f" % P.mid().distance_to(h.position if h.has("position") else h.get("p", P.mid())))
		print("rooms siege hooks at the ", w[0], ": ", got.size(), " of 12 ways find something: ", got)
	# a house in the town, then the wall: hit with something big
	for w in [["house", Vector3(X - 2, 0, Z - 992)], ["outer wall", Vector3(X - 300, 0, Z + 850)]]:
		P.global_position = T.at(w[1]) + Vector3(0, .2, 0)
		P.vel = Vector3.ZERO
		await G.wait(2.0)
		var near := {}
		var sp = P.get_world_3d().direct_space_state
		for a in 24:
			var d := Vector3(sin(a * TAU / 24), .12, cos(a * TAU / 24))
			var h = sp.intersect_ray(PhysicsRayQueryParameters3D.create(P.mid(), P.mid() + d * 120.0, 1))
			if h and h.position.y > T.h(h.position.x, h.position.z) + 1.0 and (near.is_empty() or h.position.distance_to(P.mid()) < near.d):
				near = {"p": h.position, "d": h.position.distance_to(P.mid()), "dir": d}
		if near.is_empty():
			print("rooms siege no ", w[0], " found")
			continue
		var was: float = near.d
		var t0 := Time.get_ticks_usec()
		for k in 4:
			G.world.hurt(near.p + near.dir * k * .8, 5.0, 900, "", near.dir * 20)
			await G.wait(.3)
		var worst := (Time.get_ticks_usec() - t0) / 1000.0 - 1200.0
		await G.wait(1.5)
		var h2 = sp.intersect_ray(PhysicsRayQueryParameters3D.create(P.mid(), P.mid() + near.dir * 120.0, 1))
		print("rooms siege ", w[0], " at ", snappedf(was, .1), " m, after the blows ", snappedf(h2.position.distance_to(P.mid()), .1) if h2 else "nothing in the way", ", over the time by ", int(worst), " ms")
	await _dark()


func _dark() -> void:
	var P = G.player
	var T = G.terrain
	G.rules.hurt = false
	G.day_t = .95
	P.global_position = T.at(Vector3(-360, 0, 7480))
	await G.wait(1.0)
	var c = M.spawn("gawker", T.at(P.global_position + Vector3(0, 0, -60)), {"team": 0})
	c.keep = true
	await G.wait(4.0)
	print("rooms siege giant at night: doze ", c.doze, " moving ", snappedf(c.vel.length(), .1))
	P.global_position = T.at(c.global_position + Vector3(0, 0, 11))
	await G.wait(3.0)
	print("rooms siege somebody at its feet: doze ", c.doze, " does ", c.mv, " after you ", c.tgt != null)


## windows that must not change their size, and the map with the island on it. "part=menus"
func _menus() -> void:
	var U = G.ui
	B._grid(2, 2, 1280, 720)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	G.main.saga.set("seen_all", true)
	await G.wait(1.0)
	var ids: Array = D.LEG.keys()
	ids.sort_custom(func(a, b): return D.leg_spell(a).desc.length() < D.leg_spell(b).desc.length())
	for tab in ["Legendary", "Mix your own", "World and rules"]:
		U.sb.tab = tab
		var seen := {}
		for id in [ids[0], ids[ids.size() / 2], ids[-1], "colossus"]:
			G.bar[G.player.sel] = D.leg_spell(id)
			U.show_panel("sandbox")
			await G.wait(.15)
			var pc: Control = U.panel.find_children("*", "PanelContainer", true, false)[0]
			seen[pc.size.snapped(Vector2.ONE)] = id
		print("rooms menus ", tab, " sizes ", seen)
	print("rooms menus tabs ", U.panel.find_children("*", "Button", true, false).slice(0, 5).map(func(b): return b.text))
	for id in [ids[0], ids[-1]]:
		U.sb.tab = "Mix your own"
		G.bar[G.player.sel] = D.leg_spell(id)
		U.show_panel("sandbox")
		await G.wait(.3)
		await B._put(2, 1280, 720)
	U.map_z = 1.0
	U.show_panel("map")
	await G.wait(.6)
	await B._put(2, 1280, 720)
	G.player.global_position = G.terrain.at(Vector3(-60, 0, 6270))
	U.map_z = 1.5
	U.show_panel("map")
	await G.wait(.6)
	await B._put(2, 1280, 720)
	U.close()
	B._save("menus")


## where the fist goes, frame by frame. "part=fist"
func _fist() -> void:
	var P = G.player
	P.global_position = G.terrain.at(Vector3(420, 0, 7620))
	await G.wait(1.0)
	P.lg._colossus(Vector3.ZERO, Vector3.ZERO)
	await G.wait(2.0)
	for m in ["gcombo", "gcombo", "gsmash"]:
		var aim: Vector3 = P.global_position + P.facing() * 9.0 + Vector3(0, 6, 0)
		var h: String = P.steed.play(m, aim)
		var far := 0.0
		for i in 60:
			await P.get_tree().process_frame
			var l: Vector3 = P.steed.bk.sk.global_transform.affine_inverse() * P.steed.hand_at(h)
			far = maxf(far, l.z)
			if i % 4 == 0 and P.steed.mv_ != "":
				print("rooms fist ", m, " ", h, " t ", snappedf(P.steed.mv_t, .01), " hand ", l.snapped(Vector3.ONE * .1), " aim ", (P.steed.bk.sk.global_transform.affine_inverse() * P.steed.mv_at).snapped(Vector3.ONE * .1))
		print("rooms fist ", m, " furthest forward ", snappedf(far, .1), " body units")
		await G.wait(.6)


## does a foot that is down stay where it is? "part=gait k=colossus,giant_a.."
func _gait() -> void:
	var P = G.player
	var BK = load("res://scripts/bulk.gd")
	var bad := 0
	for q in [["giant_hero", 2, 1.5, [6.0, 11.0, 25.0]], ["giant_a", 0, 1.0, [2.5, 5.0]], ["giant_b", 1, 1.0, [3.0, 8.0, 13.0]], ["giant_c", 2, 1.2, [4.0, 9.0, 16.0]], ["giant_d", 3, 1.0, [4.0, 8.0]]]:
		for sp in q[3]:
			var n := Node3D.new()
			M.add_child(n)
			var m: Node3D = load("res://models/%s.glb" % q[0]).instantiate()
			n.add_child(m)
			m.scale = Vector3.ONE * q[2]
			var b = BK.new(m.find_children("*", "Skeleton3D", true, false)[0])
			b.quick = 10.0
			var dt := 1.0 / 60.0
			var was := {}
			var slip := 0.0
			var num := 0
			var ups := Vector2(99, -99)
			for i in 360:
				var how: int = q[1] if q[0] != "giant_hero" else (2 if sp > 13.0 else 0)
				b.walk(dt, sp / q[2], how)
				b.settle(dt)
				ups = Vector2(minf(ups.x, b.drop), maxf(ups.y, b.drop))
				var l: Vector3 = b.spot("footL") * q[2]
				var r: Vector3 = b.spot("footR") * q[2]
				if i > 90 and minf(l.y, r.y) < .75 * q[2]:
					var s := "L" if l.y < r.y else "R"
					var now: Vector3 = l if s == "L" else r
					if was.has(s):
						slip += absf((now.z - was[s].z) / dt + sp)
						num += 1
				was = {"L": l, "R": r}
			var k = slip / num / sp
			if k > .25:
				bad += 1
			print("rooms gait ", q[0], " at ", sp, " m/s: the foot that is down slides ", snappedf(k * 100, 1), " % of the way, hips move ", snappedf((ups.y - ups.x) * q[2], .01), " m")
			n.queue_free()
	print("rooms gait ", "PASS" if bad == 0 else "FAIL %d" % bad)


## the giant from behind, running, jumping, and left behind. "part=bigrun"
func _bigrun() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	G.rules.hurt = false
	B._grid(4, 4, 640, 480)
	P.global_position = T.at(Vector3(420, 0, 7620))
	await G.wait(1.2)
	G.look = P.LOOK.full({"race": 0, "hair": 14, "hairc": "2a2030", "skin": "a8b8e8", "eye": "d8485a", "top": 8, "pants": 7, "pantsc": "3a5ab8", "hat": 5})
	P.restyle()
	P.lg._colossus(Vector3.ZERO, Vector3.ZERO)
	await G.wait(2.0)
	M.photo = true
	var shot := func(side: float, tag: String) -> void:
		var f := Vector3(sin(P.steed.dy), 0, cos(P.steed.dy))
		var q: Vector3 = P.global_position
		var r := f.cross(Vector3.UP)
		_from(q - f * 15.0 * (1.0 - absf(side)) + r * 21.0 * side + Vector3(0, 11 if side == 0 else 8, 0), q + Vector3(0, 7.5, 0))
		await B._put(4, 640, 480)
		print("rooms bigrun ", tag, " at ", P.global_position.snapped(Vector3.ONE * .1), " air ", P.air)
	M.auto_in = Vector2(0, -1)
	await G.wait(1.0)
	for i in 4:
		await G.wait(.17)
		await shot.call(1.0 if i % 2 else 0.0, "walk")
	P.states["haste_"] = G.now
	for i in 4:
		P.vel = Vector3(P.vel.x, P.vel.y, P.vel.z).normalized() * 25.0
		await G.wait(.13)
		await shot.call(1.0 if i % 2 else 0.0, "run")
	M.auto_in = Vector2.ZERO
	await G.wait(.8)
	P.coyote = .1
	P.vel.y = P.steed.jump_v()
	P.air = true
	for i in 5:
		await G.wait([.08, .30, .45, .40, .30][i])
		await shot.call(1.0, "jump %d vy %.1f" % [i, P.vel.y])
	await G.wait(1.2)
	var g0: Vector3 = P.global_position
	P.steed.perish()
	await P.get_tree().process_frame
	var hk: Array = G.fx.get_children().filter(func(c): return c.get("bk") != null and c.get("sc") != null)
	if not hk.is_empty():
		print("rooms bigrun body left ", snappedf(hk[0].n.global_position.distance_to(g0), .01), " m from where it stood; I am ", snappedf(P.global_position.y - g0.y, .1), " m up")
	_from(g0 + Vector3(22, 10, 12), g0 + Vector3(0, 7, 0))
	await B._put(4, 640, 480)
	await G.wait(.7)
	await B._put(4, 640, 480)
	await G.wait(.9)
	await B._put(4, 640, 480)
	B._save("bigrun")


## the same house near by and as it is further off. "part=rowlook"
func _rowlook() -> void:
	var P = G.player
	var R = G.world.B.row
	G.ui.hud.visible = false
	M.photo = true
	M.sky.wx.force = "clear"
	B._grid(4, 4, 640, 480)
	var n := 0
	for k in R.kinds:
		if R.kinds[k].f.ruin or R.kinds[k].l.is_empty() or n >= 4:
			continue
		n += 1
		var b: Dictionary = R.kinds[k].l[R.kinds[k].l.size() / 2]
		var H: float = R.kinds[k].f.top
		P.global_position = b.p + Vector3(0, H + 40.0, 0)
		P.states["still"] = G.now + 9
		for way in [Vector3(1, .35, 1), Vector3(-1, .35, -1)]:
			var d: Vector3 = (b.X.basis.orthonormalized() * (way as Vector3)).normalized()
			for far_ in [34.0, 90.0]:
				P.cam.fov = rad_to_deg(2.0 * atan(.5 * 34.0 / far_))
				_from(b.p + Vector3(0, H * .6, 0) + d * far_, b.p + Vector3(0, H * .6, 0))
				await G.wait(.7)
				_from(b.p + Vector3(0, H * .6, 0) + d * far_, b.p + Vector3(0, H * .6, 0))
				print("rooms rowlook ", k, " ", far_, " real ", b.has("near"))
				await B._put(4, 640, 480)
	B._save("rowlook")


## fields from high up and further and further off. "part=sown"
func _sown() -> void:
	var P = G.player
	G.ui.hud.visible = false
	M.photo = true
	M.sky.wx.force = "clear"
	B._grid(3, 2, 800, 500)
	var F: Array = G.world.crops
	var i0 := int(C.opt("i", "20"))
	for q in [[F[i0][0], 50.0], [F[i0][0], 90.0], [F[i0][0], 150.0], [F[i0][0], 320.0], [F[0][0], 110.0], [F[3][0], 260.0]]:
		var c: Vector3 = q[0]
		P.global_position = c + Vector3(q[1] * .8, q[1] * .55 + 3.0, 0)
		P.states["still"] = G.now + 9
		await G.wait(1.5)
		_from(c + Vector3(q[1] * .8, q[1] * .55, q[1] * .2), c)
		await G.wait(.6)
		_from(c + Vector3(q[1] * .8, q[1] * .55, q[1] * .2), c)
		await B._put(3, 800, 500)
	B._save("sown")


## the charged fist against everything that is not alive. "part=thump"
func _thump() -> void:
	var P = G.player
	var T = G.terrain
	var D_ = P.LOOK
	G.look = D_.full(D_.IDEAS["Horned detective"])
	P.restyle()
	var W = G.world
	var o: Vector3 = T.at(Vector3(420, 0, 7620))
	W.need(o, 200.0)
	var tree = null
	var rock = null
	for e in W.near(o, 190.0):
		if e.on and e.k.begins_with("tree") and tree == null:
			tree = e
		if e.on and e.k.begins_with("rock") and rock == null:
			rock = e
	var house = null
	for b in W.B.list:
		if b.kind == "house" and b.alive > 0 and not b.has("nap") and b.pc.any(func(q): return q.on and q.k.ends_with("wall")):
			house = b
			break
	var wall = null if house == null else house.pc.filter(func(q): return q.on and q.k.ends_with("wall"))[0]
	for q in [["air", o], ["floor", o], ["tree", tree.p if tree else null], ["rock", rock.p if rock else null], ["house", wall.x.origin if wall else null]]:
		if q[1] == null:
			print("rooms thump ", q[0], ": none about")
			continue
		var out_: Vector3 = Vector3(1, 0, 0) if q[0] != "house" else ((q[1] - house.p) * Vector3(1, 0, 1)).normalized()
		P.global_position = T.at(q[1] + (out_ * 2.1 if q[0] != "air" and q[0] != "floor" else Vector3.ZERO))
		P.vel = Vector3.ZERO
		await G.wait(.7)
		var aim: Vector3 = P.mid() - out_ * 10.0
		if q[0] == "floor":
			aim = P.mid() - out_ * .8 + Vector3(0, -6, 0)
		Sfx.heard = []
		P.lg._tell_("heavy4", "k_heavy", aim, {"k": 4})
		await G.wait(.6)
		print("rooms thump ", q[0], ": ", Sfx.heard.filter(func(n): return n in ["hit", "boom_s", "bones", "rubble", "whoosh_big"]))
	Sfx.heard = null


## whose fault it is, and how often one may. "part=blame"
func _blame() -> void:
	var P = G.player
	var T = G.terrain
	G.rules.hurt = false
	G.rules.mobs = false
	G.folk_on = true
	var K = G.life.crowd
	var look := func() -> Array: return G.creatures.filter(func(c): return c.kind == "local" and not c.dead)
	var near_ := func(job: Array) -> Variant:
		var l: Array = look.call().filter(func(c): return c.job in job)
		l.sort_custom(func(a, b): return a.global_position.distance_to(P.global_position) < b.global_position.distance_to(P.global_position))
		return l[0] if l.size() > 0 else null
	var cross_ := func() -> int: return look.call().filter(func(c): return c.cross()).size()
	var about := func(c) -> int: return look.call().filter(func(o): return o.job in ["guard", "wizard"] and o.global_position.distance_to(c.global_position) < 62.0).size()
	var calm := func() -> void:
		K.wrong.clear()
		for c in G.creatures:
			c.mad.clear()
			c.tgt = null
	K.reset()
	P.global_position = T.at(K.towns["capital"].c + Vector3(0, 0, 14))
	for i in 40:
		await G.wait(.25)
		if i > 16 and near_.call(["guard"]) != null and near_.call(["villager", "farmer"]) != null:
			break
	var v = near_.call(["villager", "farmer"])
	P.global_position = v.global_position + Vector3(3, .2, 0)
	await G.wait(.3)
	# ---- accidents
	v.global_position += Vector3(0, 14, 0)
	v.air = true
	v.vel = Vector3(0, -5, 0)
	var h0: float = v.hp
	await G.wait(1.8)
	C.ok(v.hp < h0 - 5 and cross_.call() == 0 and K.wrong.is_empty(), "a fall (%.0f lost) is nobody's fault" % (h0 - v.hp))
	v.by = G.net.me      # hit by you some time ago
	v.by_t = G.now - 60.0
	h0 = v.hp
	G.world.fire.cells[G.world.fire._key(v.global_position)] = {"p": v.global_position, "t": 0.0, "g": 99, "l": 4.0, "ph": .5, "lit": true}
	G.world.fire._burn_feet()
	C.ok(v.has("burn"), "it does burn")
	await G.wait(2.6)
	C.ok(v.hp < h0 and cross_.call() == 0 and K.wrong.is_empty(), "burning grass (%.0f lost) is nobody's fault" % (h0 - v.hp))
	G.magic.strike(v, {"el": "earth", "el2": "", "tw": [], "size": 1.0, "dmg": 30.0, "form": "bolt", "npc": true})
	G.net.bite(v, 20.0)
	C.ok(cross_.call() == 0 and K.wrong.is_empty(), "nor what a monster does")
	# ---- attacks. Somebody has to be there to mind
	var g = near_.call(["guard"])
	v.global_position = g.global_position + Vector3(4, .2, 0)
	P.global_position = g.global_position + Vector3(4, .2, 3)
	v.st.clear()
	v.hp = v.maxhp
	for i in 3:
		P._deed()
		for k in 6:      # one spell, many blows
			v.hp = v.maxhp
			G.magic.strike(v, P.lg.S("arcane", 9), 1, Vector3.ZERO, true)
			await G.wait(.12)
		print("rooms blame after attack ", i + 1, ": counted ", K.wrong.get(G.net.me, {}).get("n", 0), ", cross ", cross_.call(), " of ", about.call(v), " guards about")
		C.ok((cross_.call() > 0) == (i == 2), "attack %d: %s" % [i + 1, "a fight" if i == 2 else "a warning"])
	calm.call()
	# ---- thrown, and it dies of the fall
	g = near_.call(["guard"])
	v = near_.call(["villager", "farmer"])
	v.global_position = g.global_position + Vector3(4, .2, 0)
	P.global_position = v.global_position + Vector3(3, .2, 0)
	P._deed()
	v.hp = 30.0
	G.magic.strike(v, P.lg.S("wind", 5), 1, Vector3.ZERO, true)
	C.ok(cross_.call() == 0, "sent flying: a warning")
	v.hp = 4.0
	v.global_position += Vector3(0, 9, 0)
	v.air = true
	v.vel = Vector3(0, -14, 0)
	await G.wait(2.0)
	print("rooms blame thrown to death: dead ", not is_instance_valid(v) or v.dead, ", cross ", cross_.call(), " of ", look.call().filter(func(o): return o.job in ["guard", "wizard"] and o.global_position.distance_to(P.global_position) < 62.0).size(), ", checks ", C.n, " failed ", C.bad)
	C.ok(cross_.call() > 0, "died of it: a fight at once (%d cross)" % cross_.call())


## whose health shows, from how far, and for how long. "part=bars"
func _bars() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	G.rules.hurt = false
	B._grid(2, 1, 960, 540)
	var o: Vector3 = T.at(Vector3(420, 0, 7620))
	P.global_position = o + Vector3(0, .2, 0)
	await G.wait(1.0)
	var l := []
	for x in [10.0, 25.0, 40.0, 55.0, 75.0]:
		var c = M.spawn("boar", T.at(o + Vector3(x * .22 - 6.0, 0, -x)), {})
		c.put("root", 20.0)
		c.hp = c.maxhp * .5
		l.append(c)
	M.photo = true
	await G.wait(.6)
	_from(o + Vector3(0, 2.5, 0), o + Vector3(-1, .5, -20))
	for c in l:
		print("rooms bars boar ", int(c.global_position.distance_to(P.cam.global_position)), " m off, shows up to ", c.bar.visibility_range_end)
	await B._put(2, 960, 540)
	l[0].hp = l[0].maxhp
	await G.wait(.3)
	print("rooms bars well again: shown ", l[0].bar.visible)
	for c in l:
		c.queue_free()
		G.creatures.erase(c)
	G.folk_on = true
	var K = G.life.crowd
	K.reset()
	var p: Vector3 = T.at(K.towns["capital"].c + Vector3(0, 0, 14))
	P.global_position = p
	await G.wait(6.0)
	for i in 12:
		for c in G.creatures:
			if c.kind == "local":
				c.hp = c.maxhp * .6
		_from(p + Vector3(0, 7, 8), p + Vector3(0, 0, -16))
		await G.wait(.05)
	var near_: Array = G.creatures.filter(func(c): return c.kind == "local" and c.bar != null)
	print("rooms bars people hurt: ", near_.size(), ", close enough to see: ", near_.filter(func(c): return c.bar.global_position.distance_to(P.cam.global_position) < c.bar.visibility_range_end).size())
	await B._put(2, 960, 540)
	B._save("bars")


## nothing of yours shows on the outside of a giant. "part=tucked"
func _tucked() -> void:
	var P = G.player
	G.ui.hud.visible = false
	P.global_position = G.terrain.at(Vector3(420, 0, 7620))
	B._grid(3, 2, 640, 480)
	for h in [int(C.opt("held", "2"))]:
		G.look = P.LOOK.full(P.LOOK.IDEAS["Horned detective"].merged({"held": h}, true))
		P.restyle()
		await G.wait(1.0)
		print("rooms tucked before, weapon ", h, ": shows ", P.staff.visible, " ", P.sheath != null and P.sheath.visible)
		P.lg._colossus(Vector3.ZERO, Vector3.ZERO)
		await G.wait(3.0)
		var seen := 0
		for i in 60:
			if i == 30:
				P.vel.y = 12.0
				P.air = true
			await G.wait(.03)
			seen += int(P.staff.visible or P.sheath != null and P.sheath.visible)
			if i in [5, 40]:
				M.photo = true
				var c: Vector3 = P.global_position
				_from(c - P.facing() * 13.0 + Vector3(0, 17, 0), c + Vector3(0, 12.0, 0))
				await B._put(3, 640, 480)
				M.photo = false
		P.steed.off()
		await G.wait(4.5)
		print("rooms tucked as a giant: shown in ", seen, " of 60 moments; after: riding '", P.steed.k, "' weapon ", P.staff.visible)
		await B._put(3, 640, 480)
	B._save("tucked")


## every crop around the distance where the painted field takes over. "part=handover"
func _handover() -> void:
	var P = G.player
	G.ui.hud.visible = false
	M.photo = true
	M.sky.wx.force = "clear"
	B._grid(5, 4, 512, 320)
	for k in ["c_cabbage", "c_pumpkin", "c_wheat", "c_corn"]:
		var f: Array = G.world.crops.filter(func(q): return q[4] == k)[0]
		var last: float = G.world.TREE[k][3]
		var c: Vector3 = f[0]
		for far_ in [last - 26.0, last - 12.0, last - 5.0, last, last + 24.0]:
			var at: Vector3 = c + Vector3(.72, .60, .35).normalized() * far_
			P.global_position = at + Vector3(.72, .60, .35) * 9.0
			P.states["still"] = G.now + 9
			_from(at, c)
			await G.wait(1.3 if far_ == last - 26.0 else .5)
			_from(at, c)
			await B._put(5, 512, 320)
	B._save("handover")


## nobody chats with somebody they are trying to hit. "part=cross"
func _cross() -> void:
	var P = G.player
	G.rules.hurt = false
	G.folk_on = true
	var w = null
	G.life.crowd.reset()
	P.global_position = G.world.spots["village"] + Vector3(0, 1, 0)
	for i in 40:
		await G.wait(.25)
		if i > 12 and G.creatures.any(func(c): return c.kind == "local" and c.job in ["guard", "wizard"]):
			break
	for c in G.creatures:
		if c.kind == "local" and c.job in ["guard", "wizard"] and (w == null or c.global_position.distance_to(P.global_position) < w.global_position.distance_to(P.global_position)):
			w = c
	P.global_position = w.global_position + Vector3(1.6, .1, 0)
	await G.wait(.3)
	P.global_position = w.global_position + Vector3(1.6, .1, 0)
	var u: Array = M._near_use()
	print("rooms cross calm: ", u.slice(0, 1), " ", u[2] if u.size() > 2 else "")
	for i_ in 3:
		G.life.crowd.harm(w, G.net.me, 100 + i_)
		await G.wait(.4)
	print("rooms cross after a blow: window ", G.ui.open, " enemy ", w.enemy(P), " cross ", w.cross())
	u = M._near_use()
	print("rooms cross offered: ", u.slice(0, 1))
	w.mad[G.net.me] = G.now - 1.0
	u = M._near_use()
	print("rooms cross calm again: ", u.slice(0, 1))
	for i_ in 3:
		G.life.crowd.harm(w, G.net.me, 100 + i_)
		await G.wait(.4)
	await G.wait(.3)
	print("rooms cross after me: ", w.cross(), " ", w.tgt == P)
	P.dead = true
	await G.wait(.2)
	P.dead = false
	u = M._near_use()
	print("rooms cross died: after me ", w.cross(), " ", w.tgt == P, " offered ", u.slice(0, 1), " ", "PASS" if not w.cross() and w.tgt != P else "FAIL")


## dying on top of something: one stays up there, and gets up there. "part=topple"
func _topple() -> void:
	var P = G.player
	var T = G.terrain
	var I: Dictionary = T.info.isle
	var a := 0.0
	for spot in ["wall", "wall", "roof"]:
		a += 23.0
		var p := Vector3(I.at[0] + sin(deg_to_rad(a)) * I.rings[1][0], 0, I.at[1] + cos(deg_to_rad(a)) * I.rings[1][0])
		if spot == "roof":
			p = G.world.B.row.all[40].p
		P.global_position = T.at(p) + Vector3(0, 90, 0)
		P.vel = Vector3.ZERO
		P.states["still"] = G.now + 1.0
		await G.wait(1.2)
		P.global_position = T.at(p) + Vector3(0, 90, 0)
		var top: float = T.built(P.global_position, 0.0, 200.0)
		P.global_position.y = top + .1
		P.vel = Vector3.ZERO
		await G.wait(.6)
		var y0: float = P.global_position.y
		P.die()
		await G.wait(2.2)
		var y1: float = P.global_position.y
		M.respawn(true)
		await G.wait(.6)
		var y2: float = P.global_position.y
		print("rooms topple ", spot, " ground ", snappedf(T.at(p).y, .1), " top ", snappedf(top, .1), ": stood ", snappedf(y0, .1), " lay ", snappedf(y1, .1), " up again ", snappedf(y2, .1), " ", "PASS" if absf(y1 - y0) < .5 and absf(y2 - y0) < .6 and y0 > T.at(p).y + 2 else "FAIL")


## on a horse, walking, cantering, galloping: when each hoof is heard, and how it looks. "part=canter"
func _canter() -> void:
	var P = G.player
	G.ui.hud.visible = false
	B._grid(4, 2, 640, 480)
	P.global_position = G.terrain.at(Vector3(420, 0, 7620))
	await G.wait(1.2)
	P.steed.call_up("horse", 90000)
	await G.wait(1.5)
	M.photo = true
	M.auto_in = Vector2(0, -1)
	for fast_ in [false, true]:
		P.states["haste_"] = G.now
		await G.wait(1.2)
		Sfx.heard = []
		var at := []
		var t0: float = G.now
		var n := 0
		var V := 0.0
		while G.now - t0 < 2.4:
			if fast_:
				P.vel = Vector3(P.vel.x, 0, P.vel.z).normalized() * 21.0 + Vector3(0, P.vel.y, 0)
			V = Vector2(P.vel.x, P.vel.z).length()
			await P.get_tree().process_frame
			while n < Sfx.heard.size():
				if Sfx.heard[n] in ["hoofbeat", "clop"]:
					at.append(G.now - t0)
				n += 1
		var gaps := []
		for i in range(1, at.size()):
			gaps.append(int((at[i] - at[i - 1]) * 1000))
		print("rooms canter at ", snappedf(V, .1), " m/s: ", at.size(), " beats, gaps in ms ", gaps)
		Sfx.heard = null
		for i in 4:
			var f := Vector3(sin(P.steed.dy), 0, cos(P.steed.dy))
			_from(P.global_position + f.cross(Vector3.UP) * 4.6 + Vector3(0, 1.4, 0), P.global_position + Vector3(0, 1.2, 0))
			await B._put(4, 640, 480)
			if fast_:
				P.vel = Vector3(P.vel.x, 0, P.vel.z).normalized() * 21.0
			await G.wait(.09)
	M.auto_in = Vector2.ZERO
	B._save("canter")


## the buggy as a car: straight, a full circle, the handbrake, backwards, and the mouse. "part=car"
func _car() -> void:
	var P = G.player
	G.ui.hud.visible = false
	B._grid(4, 2, 640, 480)
	P.global_position = Vector3(2560, 6000, -3584)
	G.luna._there(true)
	await G.wait(.6)
	P.global_position = G.luna._near(G.luna.post._car().p) + Vector3(1.9, .3, 0)
	await G.wait(.8)
	M.use()
	await G.wait(.6)
	M.photo = true
	var S = P.steed
	for w in [["straight", Vector2(0, -1), 1.6], ["left", Vector2(-.75, -.75), 1.6], ["right", Vector2(.75, -.75), 1.6], ["hand", Vector2(1, 0), .7], ["roll", Vector2.ZERO, 1.0], ["brake", Vector2(0, 1), .5], ["back", Vector2(.5, .8), 1.6], ["mouse", Vector2.ZERO, 1.2]]:
		M.auto_in = w[1]
		P.gas2 = w[0] == "hand"
		var d0: float = S.dy
		var y0: float = P.yaw
		var p0: Vector3 = P.global_position
		var t0: float = G.now
		var slip := 0.0
		while G.now - t0 < w[2]:
			if w[0] == "mouse":
				P.yaw += .05
			slip = maxf(slip, absf(S.skid))
			await P.get_tree().process_frame
		var F_ := Vector3(sin(S.dy), 0, cos(S.dy))
		print("rooms car ", w[0], ": turned ", snappedf(rad_to_deg(S.dy - d0), 1), " deg, forward ", snappedf(P.vel.dot(F_), .1), " m/s, slip ", snappedf(slip, .1), ", went ", snappedf(p0.distance_to(P.global_position), .1), " m, view turned ", snappedf(rad_to_deg(P.yaw - y0), 1))
		var q: Vector3 = P.global_position
		_from(q - F_ * 4.6 + F_.cross(Vector3.UP) * 3.4 + Vector3(0, 3.2, 0), q + Vector3(0, .8, 0))
		await B._put(4, 640, 480)
	P.gas2 = false
	M.auto_in = Vector2.ZERO
	B._save("car")


## the detective's four: the book, the shoulder (with a wall), walking it off, and the verdict. "part=sleuth"
func _sleuth() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	B._grid(4, 3, 640, 480)
	P.global_position = T.at(Vector3(420, 0, 7620))
	G.look = P.LOOK.full(P.LOOK.IDEAS["Horned detective"])
	P.restyle()
	await G.wait(1.5)
	M.photo = true
	var mob := func(l: Array) -> Array:
		for c in G.creatures.duplicate():
			if c.global_position.distance_to(P.global_position) < 90:
				c.queue_free()
				G.creatures.erase(c)
		var o := []
		for p in l:
			var c = M.spawn("boar", T.at(P.global_position + p), {})
			c.maxhp = 3000.0; c.hp = 3000.0
			o.append(c)
		return o
	var see := func(back: float, side: float, up: float) -> void:
		var f: Vector3 = P.facing()
		_from(P.global_position + f * back + f.cross(Vector3.UP) * side + Vector3(0, up, 0), P.global_position + Vector3(0, .9, 0) + f * 1.0)
	var cast_ := func(id: String) -> void: P.lg.cast(D.leg_spell(id), P.hand(), P.aim_pos())
	# the book
	var l: Array = mob.call([Vector3(6, 0, 3), Vector3(-5, 0, 4)])
	G.rules = G.STORY.duplicate()
	P.hp = G.max_hp() * .2
	var h0: float = P.hp
	cast_.call("overdue")
	for i in 3:
		await G.wait(.8)
		for c in l:
			c.global_position = T.at(P.global_position + (c.global_position - P.global_position).normalized() * 6.0)
		see.call([3.0, 1.9, 6.0][i], [1.2, -.9, 5.0][i], [1.5, 1.3, 4.0][i])
		await B._put(4, 640, 480)
		P.hp = minf(P.hp, G.max_hp() * .6)
	await G.wait(2.2)
	print("rooms sleuth book: took ", l.map(func(c): return int(3000 - c.hp)), ", you ", int(h0), " -> ", int(P.hp), " of ", int(G.max_hp()))
	# the shoulder, against a rock face
	var f: Vector3 = P.facing()
	l = mob.call([f * 5.0, f * 8.0])
	T.raise(P.global_position + f * 26.0, 7.0, 12.0, .8, 4.0)
	await G.wait(.4)
	var p0: Vector3 = P.global_position
	var held_ := false
	cast_.call("barge")
	for i in 3:
		await G.wait([.14, .25, .55][i])
		see.call([2.5, 3.0, 3.0][i], 4.5, 1.6)
		await B._put(4, 640, 480)
		held_ = held_ or l.any(func(c): return c.has("stag"))
	await G.wait(.5)
	held_ = held_ or l.any(func(c): return c.has("stag"))
	print("rooms sleuth shoulder: you went ", snappedf(p0.distance_to(P.global_position), .1), " m, they ", l.map(func(c): return snappedf(c.global_position.distance_to(p0), .1)), " lost ", l.map(func(c): return int(3000 - c.hp)), ", stunned ", held_, ", rush speed back to ", P.rush_v)
	# walking it off
	mob.call([])
	P.hp = G.max_hp()
	P.ghost_t = 0.0
	cast_.call("walkoff")
	await G.wait(.3)
	P.damage(50.0)
	var low: float = P.hp
	await G.wait(.6)
	see.call(2.6, 1.4, 1.3)
	await B._put(4, 640, 480)
	await G.wait(6.0)
	print("rooms sleuth walk: full ", int(G.max_hp()), ", hit down to ", int(low), ", after 7 s ", int(P.hp), ", still owed ", snappedf(P.owed, .1))
	# the verdict
	f = P.facing()
	P.global_position = T.at(P.global_position - f * 70.0)
	P.yaw += PI
	M.photo = false
	P.pitch = -.30
	await G.wait(.8)
	f = P.facing()
	l = mob.call([f * 20.0, f * 24.0 + Vector3(3, 0, 0), f * 22.0])
	l[2].global_position.y += 12.0
	l[2].air = true
	cast_.call("caseclosed")
	for i in 2:
		await G.wait([.2, .8][i])
		M.photo = true
		see.call([5.0, -7.0][i], [5.0, 3.0][i], [2.5, 4.0][i])
		await B._put(4, 640, 480)
		M.photo = false
	await G.wait(.3)
	var tgt: Vector3 = P.lg._spot(55.0)
	print("rooms sleuth spot ", snappedf(tgt.distance_to(P.global_position), .1), " m away")
	for i in 2:
		l[i].global_position = T.at(tgt + Vector3(3 - i * 6, 0, 2))
	l[2].global_position = tgt + Vector3(1, 12, 0)
	var up := P.global_position.y - T.h(P.global_position.x, P.global_position.z) as float
	P.lg._release()
	await G.wait(.14)
	M.photo = true
	see.call(3.0, 5.0, 1.0)
	await B._put(4, 640, 480)
	var n := 0.0
	while n < 1.5 and l[0].hp >= 3000.0:
		await P.get_tree().process_frame
		n += P.get_process_delta_time()
	_from(tgt - f * 11.0 + Vector3(5, 5, 0), tgt + Vector3(0, 1, 0))
	await B._put(4, 640, 480)
	print("rooms sleuth verdict: up ", snappedf(up, .1), " m, landed ", snappedf(P.global_position.distance_to(tgt), .1), " m from the spot, lost ", l.map(func(c): return int(3000 - c.hp)), ", stunned ", l.map(func(c): return c.has("stag")), ", your health ", int(P.hp))
	B._save("sleuth")


## only the jump: how high, how far, where it ends, and what the shoulder does to somebody in front of a house. "part=verdict"
func _verdict() -> void:
	var P = G.player
	var T = G.terrain
	G.rules = G.STORY.duplicate()
	for w in ([[-.30, .9], [-.55, .9], [-.12, 1.5], [-.30, .1], [-.9, 9.0]] if C.opt("only") == "" else []):
		P.global_position = T.at(Vector3(420, 0, 7600))
		P.vel = Vector3.ZERO
		P.yaw = PI * .5
		P.pitch = w[0]
		await G.wait(.6)
		var o: Vector3 = P.global_position
		P.lg.cast(D.leg_spell("caseclosed"), P.hand(), P.aim_pos())
		var t := 0.0
		var top := 0.0
		while t < w[1] and not P.lg.hold.is_empty():
			P.lg.hold["seen"] = Time.get_ticks_msec()
			await M.get_tree().physics_frame
			t += 1.0 / 60
			top = maxf(top, P.global_position.y - o.y)
		await M.get_tree().process_frame
		var spot: Vector3 = P.lg._spot(55.0)
		P.lg._release()
		var n := 0.0
		while n < 2.5 and not (P.land_t > .4):
			await M.get_tree().physics_frame
			n += 1.0 / 60
			top = maxf(top, P.global_position.y - o.y)
		await G.wait(.1)
		var spare: float = P.global_position.distance_to(spot)
		print("rooms verdict look ", w[0], " held ", snappedf(t, .01), ": up ", snappedf(top, .1), ", ", snappedf(o.distance_to(spot), .1), " m away, flew ", snappedf(n, .01), " s, missed by ", snappedf(spare, .1), ", sinking? ", snappedf(P.global_position.y - T.surf(P.global_position).y, .01), " health ", int(P.hp), " dead ", P.dead, " states ", P.st.keys(), " at ", P.global_position.round(), " near ", G.creatures.filter(func(c): return c.global_position.distance_to(P.global_position) < 25).map(func(c): return c.kind))
		await G.wait(.5)
	# a house and a tree
	for k in ["house", "tree"]:
		var at := Vector3.ZERO
		if k == "tree":
			for e in G.world.near(T.at(Vector3(420, 0, 7600)), 60.0):
				if str(e.k).begins_with("tree") and e.on:
					at = e.p
		else:
			for b in G.world.builds:
				if b.alive > 0 and (at == Vector3.ZERO or b.p.distance_to(P.global_position) < at.distance_to(P.global_position)):
					at = b.p
		var f := Vector3(1, 0, 0)
		P.global_position = T.at(at - f * (16.0 if k == "house" else 11.0))
		P.yaw = atan2(-f.x, -f.z)
		P.vel = Vector3.ZERO
		await G.wait(1.5)
		f = P.facing()
		for c in G.creatures.duplicate():
			if c.global_position.distance_to(P.global_position) < 30 and c.kind != "player":
				c.queue_free()
				G.creatures.erase(c)
		var c = M.spawn("boar", T.at(P.global_position + f * 3.0), {})
		c.maxhp = 3000.0; c.hp = 3000.0
		P.lg.cast(D.leg_spell("barge"), P.hand(), P.aim_pos())
		var dazed := 0.0
		var t := 0.0
		var way := []
		while t < 2.6:
			await M.get_tree().physics_frame
			t += 1.0 / 60
			if c.has("stag"):
				dazed += 1.0 / 60
			if int(t * 60) % 12 == 0 and t < 1.7:
				way.append([snappedf((P.global_position - at).dot(f), .1), snappedf((c.global_position - at).dot(f), .1), int(3000 - c.hp)])
		print("rooms verdict into a ", k, " at ", at, ": lost ", int(3000 - c.hp), ", dazed for ", snappedf(dazed, .1), " s, ", snappedf(c.global_position.distance_to(at), .1), " m from it, you ", snappedf(P.global_position.distance_to(at), .1), " on the way ", way, " ", G.world.builds.filter(func(b): return b.p == at).map(func(b): return [b.kind, b.r, b.pc.size()]))


## the giant through a town, seen the way you see it: does the camera jump? "part=bigcam"
func _bigcam() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	B._grid(4, 2, 640, 480)
	var b = null      # whichever house is the nearest to walk through
	for q in G.world.builds:
		if q.kind == "house" and (b == null or q.p.length() < b.p.length()):
			b = q
	var f := Vector3(1, 0, 0)
	P.global_position = T.at(b.p - f * 26.0)
	P.yaw = atan2(-f.x, -f.z)
	P.pitch = -.22
	await G.wait(1.2)
	P.lg._colossus(Vector3.ZERO, Vector3.ZERO)
	await G.wait(2.6)
	print("rooms bigcam house ", b.p, " you face ", P.facing().round())
	M.auto_in = Vector2(0, -1)
	var was := -1.0
	var lo := 99.0
	var hi := 0.0
	var jump := 0.0
	var t := 0.0
	var next := .5
	var k := 0
	while t < 6.0:
		await P.get_tree().process_frame
		var dt: float = P.get_process_delta_time()
		t += dt
		var d: float = P.cam.global_position.distance_to(P.global_position + Vector3(0, 1.5 * P.size, 0))
		if was > 0:
			jump = maxf(jump, absf(d - was) / maxf(dt, .001))
		was = d
		lo = minf(lo, d); hi = maxf(hi, d)
		if t > next and k < 8:
			next += .7
			k += 1
			await B._put(1, 640, 480)
			was = -1.0
	M.auto_in = Vector2.ZERO
	print("rooms bigcam distance ", snappedf(lo, .1), " to ", snappedf(hi, .1), " m, fastest change ", snappedf(jump, .1), " m/s, house left ", b.alive, " of ", b.pc.size(), ", you got ", snappedf((P.global_position - b.p).dot(f), .1), " m past it")
	B._save("bigcam")


## the boiler room's four: up, a parcel, over here, every valve open. "part=boiler"
func _boiler() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	B._grid(4, 3, 640, 480)
	P.global_position = T.at(Vector3(420, 0, 7620))
	G.look = P.LOOK.full(P.LOOK.IDEAS["Boilerhand"])
	P.restyle()
	await G.wait(1.5)
	G.rules = G.STORY.duplicate()
	var clear := func() -> void:
		for c in G.creatures.duplicate():
			if c.global_position.distance_to(P.global_position) < 140:
				c.queue_free()
				G.creatures.erase(c)
		P.hp = G.max_hp()
		P.ghost_t = 0.0
	var mob := func(at: Vector3):
		var c = M.spawn("boar", T.at(at), {})
		c.maxhp = 4000.0; c.hp = 4000.0
		return c
	var see := func(back: float, side: float, up: float, ahead := 2.0) -> void:
		var f: Vector3 = P.facing()
		_from(P.global_position + f * back + f.cross(Vector3.UP) * side + Vector3(0, up, 0), P.global_position + Vector3(0, 1.2, 0) + f * ahead)
	var cast_ := func(id: String) -> void: P.lg.cast(D.leg_spell(id), P.hand(), P.aim_pos())
	var step_ := func() -> void:      # fresh ground
		P.global_position = T.at(P.global_position + Vector3(0, 0, 60))
		P.vel = Vector3.ZERO
		M.photo = false
		P.pitch = 0.0
	clear.call()
	M.photo = true
	var f: Vector3 = P.facing()
	var c = mob.call(P.global_position + f * 2.4)
	var by = mob.call(P.global_position + f * 8.0)
	await G.wait(.2)
	cast_.call("goingup")
	var top := 0.0
	var shots := 0
	var t := 0.0
	var g0: float = T.h(c.global_position.x, c.global_position.z)
	var hp_: float = P.hp
	while t < 4.5:
		await P.get_tree().process_frame
		if P.hp < hp_ - .5:
			print("rooms boiler hurt ", snappedf(t, .01), " by ", int(hp_ - P.hp), " vel ", P.vel, " nearest ", snappedf(c.global_position.distance_to(P.global_position), .1), " ", snappedf(by.global_position.distance_to(P.global_position), .1))
		hp_ = P.hp
		t += P.get_process_delta_time()
		if is_instance_valid(c):
			top = maxf(top, c.global_position.y - g0)
		if shots < 3 and t > [.34, .75, 2.3][shots]:
			see.call([1.0, -1.5, -5.0][shots], [4.5, 7.0, 7.0][shots], [1.4, 1.5, 4.0][shots], [1.0, 2.0, 7.0][shots])
			await B._put(4, 640, 480)
			shots += 1
	print("rooms boiler up: ", snappedf(top, .1), " m, it lost ", int(4000 - c.hp), ", the one beside the landing ", int(4000 - by.hp), ", you ", int(P.hp), "/", int(G.max_hp()))
	# the parcel: five in a row are to grow
	clear.call()
	M.photo = false
	P.pitch = 0.0
	await G.wait(.6)
	f = P.facing()
	var lost := []
	for i in 2:
		step_.call()
		await G.wait(.8)
		f = P.facing()
		c = mob.call(P.global_position + f * 11.0)
		c.put("root", 9.0)
		await G.wait(.3)
		P.aim = c.mid()
		cast_.call("partinggift")
		await G.wait(1.3)
		if i == 0:
			M.photo = true
			_from(c.mid() + Vector3(2.0, 1.0, 2.0), c.mid())
			await B._put(4, 640, 480)
			await G.wait(1.98)
			see.call(1.0, 9.0, 3.0, 9.0)
			await B._put(4, 640, 480)
			M.photo = false
		await G.wait(3.0)
		lost.append(int(4000 - c.hp))
		clear.call()
		await G.wait(.2)
	print("rooms boiler parcel: ", lost, ", gifts ", P.lg.gifts)
	# over here, turning round meanwhile
	step_.call()
	M.photo = false
	await G.wait(.4)
	c = mob.call(P.global_position + P.facing() * 24.0)
	c.put("root", 2.0)
	await G.wait(.3)
	M.photo = true
	P.aim = c.mid()
	var was: float = c.global_position.distance_to(P.global_position)
	cast_.call("comehere")
	await G.wait(.24)
	see.call(4.0, 7.5, 2.6, 6.0)
	await B._put(4, 640, 480)
	await G.wait(.22)
	see.call(3.0, 4.0, 2.0, 5.0)
	await B._put(4, 640, 480)
	await G.wait(1.6)
	print("rooms boiler chain: from ", snappedf(was, .1), " m to ", snappedf(c.global_position.distance_to(P.global_position), .1), " m, lost ", int(4000 - c.hp))
	see.call(3.0, 4.0, 2.0, 1.0)
	await B._put(4, 640, 480)
	# every valve
	clear.call()
	step_.call()
	M.photo = false
	P.pitch = -.06
	await G.wait(.6)
	c = mob.call(P.global_position + P.facing() * 22.0)
	c.put("root", 12.0)
	await G.wait(.3)
	var y0: float = P.global_position.y
	cast_.call("fullsteam")
	top = 0.0
	for i in 4:
		await G.wait([.6, 1.0, 2.0, 2.0][i])
		top = maxf(top, P.global_position.y - y0)
		M.photo = true
		see.call([2.5, -5.0, 3.0, -7.0][i], [2.2, 3.0, 9.0, 4.0][i], [1.0, 3.2, 3.0, 4.0][i], [0.5, 9.0, 8.0, 12.0][i])
		await B._put(4, 640, 480)
		M.photo = false
	await G.wait(4.0)
	print("rooms boiler steam: floated ", snappedf(top, .1), " m, it lost ", int(4000 - c.hp) if is_instance_valid(c) else 4000, ", you ", int(P.hp), "/", int(G.max_hp()), ", beam over ", not P.lg.flowing)
	B._save("boiler")


## what the right button does with a double barrel and with a machine's arms. "part=second"
func _second() -> void:
	var P = G.player
	var T = G.terrain
	G.ui.hud.visible = false
	B._grid(3, 2, 640, 480)
	G.rules = G.STORY.duplicate()
	var c = null
	for w in [["Horned detective", "barrel"], ["Boilerhand", "boiler"]]:
		P.global_position = T.at(Vector3(420, 0, 7620))
		G.look = P.LOOK.full(P.LOOK.IDEAS[w[0]])
		P.restyle()
		P.pitch = 0.0
		await G.wait(1.2)
		print("rooms second ", w[0], " trade '", P.trade(), "' (", w[1], ")")
		for hold_ in [0.0, 1.3]:
			for q in G.creatures.duplicate():
				if q.global_position.distance_to(P.global_position) < 90:
					q.queue_free()
					G.creatures.erase(q)
			P.ghost_t = 0.0
			P.hp = G.max_hp()
			P.mana = 10.0
			await G.wait(.4)
			var f: Vector3 = P.facing()
			c = M.spawn("boar", T.at(P.global_position + f * (7.0 if hold_ == 0 and w[1] == "barrel" or hold_ > 0 and w[1] == "boiler" else 2.0)), {})
			c.maxhp = 3000.0; c.hp = 3000.0
			c.put("root", 9.0)
			await G.wait(.25)
			var p0: Vector3 = P.global_position
			P.paws[1] = true
			if hold_ == 0:
				await G.wait(.06)
				P.paws[1] = false
				await G.wait(.09)
			else:
				await G.wait(hold_ * .8)
				if w[1] == "barrel":
					M.photo = true
					_from(P.global_position + f * 2.0 + f.cross(Vector3.UP) * -2.6 + Vector3(0, 1.2, 0), P.global_position + Vector3(0, .9, 0) + f * .6)
					await B._put(3, 640, 480)
					M.photo = false
				await G.wait(hold_ * .2)
				if w[1] == "boiler":
					P.pitch = -.10
					await G.wait(1.0)
					print("rooms second laser before the picture: lost ", int(3000 - c.hp), " aim off by ", snappedf(P.aim.distance_to(c.mid()), .1))
				if w[1] == "barrel":
					P.paws[1] = false
					await G.wait(.12)
			M.photo = true
			_from(P.global_position + f * 1.5 + f.cross(Vector3.UP) * -4.2 + Vector3(0, 1.4, 0), P.global_position + Vector3(0, .9, 0) + f * 1.8)
			await B._put(3, 640, 480)
			M.photo = false
			P.paws[1] = false
			await G.wait(.9)
			print("rooms second ", w[1], " held ", hold_, ": it lost ", int(3000 - c.hp), ", mana 10 -> ", int(P.mana), ", you moved ", snappedf(p0.distance_to(P.global_position), .1), ", still shining ", P.mg.beams.size())
	# it is to leave the ground and the trees alone
	P.global_position = T.at(Vector3(420, 0, 7560))
	P.pitch = -.45
	await G.wait(.8)
	var e0: Vector3 = P.aim
	var h0: float = T.h(e0.x, e0.z)
	P.paws[1] = true
	await G.wait(2.0)
	P.paws[1] = false
	print("rooms second laser on the ground for 2 s: it is ", snappedf(h0 - T.h(e0.x, e0.z), .01), " m lower, weapon ", P.held_n)
	G.look = P.LOOK.full({"v": 2, "held": 0})
	P.restyle()
	await G.wait(.3)
	c = P.melee_t
	P.melee()
	print("rooms second staff swings as before: ", P.trade() == "" and P.melee_t > .3)
	B._save("second")


## the weapons in the wardrobe, the lamp in your hand. "part=rack"
func _rack() -> void:
	B._grid(1, 1, 1920, 1080)
	G.look = G.player.LOOK.full(G.player.LOOK.IDEAS["Boilerhand"])
	G.player.restyle()
	var mi = load("res://scripts/mirror.gd")
	G.ui.tab = mi.TABS.find("Extras")
	G.ui.at_[G.ui.tab] = mi.MORE_.size() - 1
	G.ui.mirror_ok = true
	G.ui.show_panel("style")
	await G.wait(3.0)
	await B._put(1, 1920, 1080)
	B._save("rack")


## what the long beam costs when it goes through a town. "part=steamlag"
func _steamlag() -> void:
	var P = G.player
	var T = G.terrain
	var C_ = G.life.crowd
	G.folk_on = true
	C_.reset()
	var c: Vector3 = C_.towns["capital"].c
	var far = null
	for b in G.world.B.list:
		if b.alive > 0 and b.p.distance_to(c) < 160 and (far == null or b.pc.size() > far.pc.size()):
			far = b
	print("rooms steamlag buildings in all ", G.world.B.list.size(), " kind ", far.kind)
	print("rooms steamlag aims at a house of ", far.pc.size(), " pieces, ", far.r, " m, houses near ", G.world.B.list.filter(func(b): return b.p.distance_to(far.p) < 60).size())
	var dir: Vector3 = ((far.p - c) * Vector3(1, 0, 1)).normalized()
	P.global_position = T.at(far.p - dir * (far.r + 16.0)) + Vector3(0, .5, 0)
	P.yaw = atan2(-dir.x, -dir.z)
	P.pitch = .05
	G.god = true
	await G.wait(5.0)
	var vp: RID = M.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for run in 2:
		if run == 1:
			P.lg.cast(D.leg_spell("fullsteam"), P.hand(), P.aim_pos())
			await G.wait(1.0)
		var fr := []
		var cpu := 0.0
		var gpu := 0.0
		var pr := 0.0
		var ph := 0.0
		var t0 := Time.get_ticks_usec()
		while Time.get_ticks_usec() - t0 < (3000000 if run == 0 else 6000000):
			var a := Time.get_ticks_usec()
			if run == 1:
				var to: Vector3 = (far.p + Vector3(sin((a - t0) / 1e6 * 1.5) * far.r * .6, 2.5, 0) - P.cam.global_position).normalized()
				P.yaw = atan2(-to.x, -to.z)
				P.pitch = asin(to.y)
			await M.get_tree().process_frame
			fr.append((Time.get_ticks_usec() - a) / 1000.0)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var n := fr.size()
		var all := 0.0
		for x in fr:
			all += x
		fr.sort()
		print("rooms steamlag ", "before" if run == 0 else "beam", " on a house: ", n, " frames, mean ", snappedf(all / n, .1), " ms, worst tenth ", snappedf(fr[int(n * .9)], .1), ", worst ", snappedf(fr[-1], .1), " | scripts ", snappedf(pr / n, .1), " physics ", snappedf(ph / n, .1), " draw ", snappedf(cpu / n, .1), " gpu ", snappedf(gpu / n, .1), " | bodies ", Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if run == 1:
			print("rooms steamlag   pieces left in it ", far.alive)

