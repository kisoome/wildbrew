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
