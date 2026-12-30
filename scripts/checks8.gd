extends RefCounted
const LOOK := preload("res://scripts/look.gd")
## Pictures of the rooms and the people: "--shot rooms=sb,mir,race,arena,pace"
var C
var M
var sh: Image
var at_ := 0


func go(c, m, l: Array) -> void:
	C = c
	M = m
	G.rules.mana = true
	G.rules.cool = true
	for k in l:
		await call("_" + k)


func _grid(cols: int, rows: int, w: int, h: int) -> void:
	sh = Image.create(cols * w, rows * h, false, Image.FORMAT_RGB8)
	at_ = 0


func _put(cols: int, w: int, h: int, cut := Rect2i()) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var im: Image = M.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	if cut.size.x > 0:
		im = im.get_region(cut)
	im.resize(w, h, Image.INTERPOLATE_LANCZOS)
	sh.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(at_ % cols * w, at_ / cols * h))
	at_ += 1


func _save(k: String) -> void:
	sh.save_png("user://rooms_%s.png" % k)
	print("rooms ", k)


func _sb() -> void:
	G.sandbox = true
	G.ui.hud.visible = true
	_grid(3, 2, 746, 420)
	for q in [["Legendary", "name", ""], ["Legendary", "el", ""], ["Legendary", "saga", ""], ["Legendary", "name", "fist"], ["Mix your own", "name", ""], ["World and rules", "name", ""]]:
		G.ui.sb.tab = q[0]
		G.ui.sb.by = q[1]
		G.ui.sb.at = 0
		G.ui.sb["find"] = q[2]
		G.ui.show_panel("sandbox")
		await G.wait(.5)
		await _put(3, 746, 420)
	_save("sb")
	G.ui.close()


func _mir() -> void:
	_grid(3, 3, 746, 420)
	G.look = {"v": 2, "race": 5, "hair": 5}
	for i in 7:
		G.ui.tab = i
		G.ui.mirror_ok = true
		G.ui.show_panel("style")
		await G.wait(.6)
		await _put(3, 746, 420)
	_save("mir")
	G.ui.close()


func _of(r: int) -> Dictionary:   # as the mirror does it, bareheaded
	var l := {"v": 2, "hat": 5, "cape": 1, "held": 8}
	LOOK.be(l, r)
	return l


func _front(d := 3.0) -> void:
	var P = G.player
	M.photo = true
	var f: Vector3 = P.facing()
	P.cam.global_position = P.mid() + f * d + f.cross(Vector3.UP) * d * .4 + Vector3(0, .3, 0)
	P.cam.look_at(P.mid() + Vector3(0, .1, 0))


func _race() -> void:
	var P = G.player
	G.ui.hud.visible = false
	_grid(6, 4, 373, 210)
	G.day_t = .36
	await C.view(M, Vector3(318, 0, -172), -.85, -.1)
	for r in 15:
		G.look = _of(r)
		P.restyle()
		await G.wait(.35)
		_front(2.1)
		await G.wait(.1)
		await _put(6, 373, 210)
	for q in [[1, "wolf"], [2, "bat"], [3, "heap"], [8, "puddle"]]:
		M.photo = false
		G.look = _of(q[0])
		P.restyle()
		P.kin.cds.clear()
		P.kin.do_(q[1])
		await G.wait(.9)
		_front(4.0)
		await G.wait(.1)
		await _put(6, 373, 210)
		P.states.clear()
		await G.wait(.3)
	# night: nobody asked the wolf
	G.look = _of(1)
	P.restyle()
	G.day_t = .92
	await G.wait(1.2)
	_front(4.0)
	await _put(6, 373, 210)
	print("rooms wolf at night: ", P.form, " night ", P.kin.night)
	G.day_t = .36
	M.photo = false
	G.look = _of(3)
	P.restyle()
	await G.wait(1.0)
	G.ui.hud.visible = true
	G.rules.hurt = true
	P.ghost_t = 0
	P.damage(9999, "fire")
	await G.wait(.8)
	await _put(6, 373, 210)
	print("rooms wisp: ", P.has_state("wisp"), " dead ", P.dead, " hp ", P.hp)
	M.auto_in = Vector2(0, -1)
	await G.wait(2.6)
	M.auto_in = Vector2.ZERO
	P.yaw += PI
	await G.wait(.4)
	await _put(6, 373, 210)
	await G.wait(3.5)
	P.global_position = P.kin.bones + Vector3(.5, .3, 0)
	await G.wait(.7)
	await _put(6, 373, 210)
	print("rooms back: ", not P.has_state("wisp"), " dead ", P.dead, " hp ", P.hp)
	_save("race")


func _arena() -> void:
	var P = G.player
	G.ui.hud.visible = false
	_grid(3, 2, 746, 420)
	var o: Vector3 = G.duel.ring()
	var t0 := Time.get_ticks_msec()
	G.terrain.plaza(o, 65.0, 77.0)
	var t1 := Time.get_ticks_msec()
	G.world.B.colosseum(o)
	print("rooms arena built: ground ", t1 - t0, " ms, stones ", Time.get_ticks_msec() - t1, " ms")
	G.day_t = .36
	o = G.terrain.at(o)
	for q in [[Vector3(0, 0, 0), 0.0, .12], [Vector3(0, 0, 40), 0.0, .05], [Vector3(30, 0, 0), 1.2, .1]]:
		await C.view(M, o + q[0], q[1], q[2])
		await G.wait(.6)
		await _put(3, 746, 420)
	await C.fps(M, "arena inside")
	M.photo = true
	for q in [[Vector3(0, 70, 120), Vector3.ZERO], [Vector3(130, 24, 60), Vector3(0, 6, 0)], [Vector3(46, 13, 10), Vector3(0, 0, 0)]]:
		P.cam.global_position = o + q[0]
		P.cam.look_at(o + q[1])
		await G.wait(.3)
		await _put(3, 746, 420)
	M.photo = false
	_save("arena")


func _pace() -> void:
	await _race_on(["treasury", "moonmake", "everyone", "oneaday", "golden"])


func _pace3() -> void:
	await _race_on(["golden", "windstar", "finalflash"])


func _pace2() -> void:
	await _race_on(["skyfist", "gatling", "domain", "lightrain", "ridedragon", "zeus"])


func _race_on(l: Array) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var how: Dictionary = load("res://scripts/checks7.gd").HOW
	for id in l:
		C.wipe(M)
		M.reset_world()
		var P = G.player
		P.states.clear(); P.cds.clear(); P.st.clear()
		P.steed.off()
		await C.view(M, Vector3(318, 0, -172), -.85, -.05)
		C.herd(M, G.terrain.at(P.global_position + P.facing() * 20), "skeleton", 6)
		await G.wait(.6)
		G.bar[P.sel] = D.leg_spell(id)
		P.try_cast(true)
		var k: Array = how[id]
		var t := 0.0
		var n := 0
		var worst := 0.0
		var slow := 0
		var last := Time.get_ticks_usec()
		var t0 := last
		while t < float(k[2][4]) + .5:
			if t < float(k[1]):
				P.try_cast(false)
			elif k[1] > 0 and G.main.legends.hold.has("id"):
				G.main.legends._release()
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			n += 1
			worst = maxf(worst, ms)
			if ms > 25:
				slow += 1
		print("rooms pace %s: %.0f fps on average, worst frame %.0f ms, %d slow of %d" % [id, n / ((last - t0) / 1e6), worst, slow, n])


## each famous pose, held, from the front
func _pose1() -> void:
	await _poses(0)


func _pose2() -> void:
	await _poses(1)


func _poses(h: int) -> void:
	var P = G.player
	var KT = load("res://scripts/kata.gd").K
	G.ui.hud.visible = false
	var ks: Array = KT.keys()
	ks = ks.slice(0, 20) if h == 0 else ks.slice(20)
	_grid(6, 4, 330, 330)
	G.day_t = .36
	await C.view(M, Vector3(318, 0, -172), -.85, -.02)
	G.look = {"v": 2, "hat": 5, "cape": 1, "held": 1, "hair": 29, "top": 8, "pants": 7, "topc": "f4f4f8", "pantsc": "3a4a80", "neck": 1}
	P.restyle()
	for k in ks:
		P.pose_u = 0.0
		var up: bool = k.begins_with("gear")
		for i in 26:
			P.cast_k = k
			P.cast_n = .56
			P.cast_t = .37
			P.aim = P.mid() + P.facing() * 20
			if up:
				P.hover_y = P.global_position.y
				P.hover_t = .2
				P.air = true
			await M.get_tree().process_frame
		_front(1.9)
		P.cast_t = .37
		await _put(6, 330, 330, Rect2i(556, 215, 620, 620))
		print("rooms pose ", k)
		M.photo = false
	_save("pose%d" % (h + 1))


func _pace4() -> void:
	await _race_on(["ridecloud"])


## where the old way of aiming would have pointed, for comparison
func _old_aim() -> Vector3:
	var P = G.player
	var dv: Vector3 = -P.eye.basis.z
	var o: Vector3 = P.eye.origin + dv * P.zoom_d * .95
	return G.terrain.ray(o, dv, 220.0)


func _steep() -> Array:      # places with a cliff close behind: [where, which way is out]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var L := []
	for i in 60000:
		var p := Vector2(rng.randf_range(-700, 700), rng.randf_range(-700, 700))
		var h: float = G.terrain.h(p.x, p.y)
		if h < 3 or G.terrain.water.level(p.x, p.y) > h:
			continue
		var a := rng.randf() * TAU
		var d := Vector2(cos(a), sin(a))
		if G.terrain.h(p.x - d.x * 1.6, p.y - d.y * 1.6) > h + 3.2 and G.terrain.h(p.x + d.x * 3, p.y + d.y * 3) < h + .8 and absf(G.terrain.h(p.x + d.x * 14, p.y + d.y * 14) - h) < 5:
			L.append([Vector3(p.x, h, p.y), Vector3(d.x, 0, d.y)])
			if L.size() >= 14:
				break
	return L


func _back() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	var L := _steep()
	print("rooms back: ", L.size(), " cliffs")
	var n := 0
	var bad := [0, 0]
	var off := [0, 0]
	var worst := []
	for q in L:
		for turn in [-1.2, -.7, -.3, 0.0, .3, .7, 1.2]:
			for pitch in [-.35, 0.0, .3]:
				P.global_position = q[0] + Vector3(0, .1, 0)
				P.vel = Vector3.ZERO
				var d: Vector3 = q[1].rotated(Vector3.UP, turn)
				P.yaw = atan2(-d.x, -d.z)
				P.pitch = pitch
				P.cam_r = P.cam_d
				for i in 3:
					await M.get_tree().process_frame
				n += 1
				var look: Vector3 = -P.eye.basis.z
				var a := [(_old_aim() - P.mid()).normalized().angle_to(look), (P.aim - P.mid()).normalized().angle_to(look)]
				for k in 2:
					bad[k] += int(a[k] > PI / 2)
					off[k] += int(a[k] > .6 and (P.aim if k == 1 else _old_aim()).distance_to(P.mid()) > 3.0)
				if a[0] > PI / 2:
					worst.append([a[0], q, turn, pitch])
	print("rooms back: %d views. Pointing backwards: before %d, now %d. More than 35 degrees off, at anything over 3 m away: before %d, now %d" % [n, bad[0], bad[1], off[0], off[1]])
	# and now for real: something in front, from the places that used to go wrong
	worst.sort_custom(func(a, b): return a[0] > b[0])
	if worst.is_empty():
		worst = [[0, L[0], .7, 0.0]]
	var miss := []
	var ids: Array = C.opt("which", "drill+plainmagic+judge+hellblaze+oneline+finalflash+bigbang+saw+spiral+windstar+hailstone+blackfire+repulse+cutter+furnace+hollow+cometstream+firefist+gatling+elephant+treasury+reversal+blackflash+kame+promise+bloodline+lightrain+quake").split("+")
	var part := int(C.opt("part", "0"))
	for i in ids.size():
		if i % 3 != part:
			continue
		var w: Array = worst[i % worst.size()]
		M.clear_mobs()
		var at2: Vector3 = w[1][0]
		var d: Vector3 = w[1][1].rotated(Vector3.UP, w[2])
		P.revive() if P.dead else null
		P.global_position = at2 + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = w[3]
		P.cam_r = P.cam_d
		await G.wait(.25)
		var goal: Vector3 = P.mid() + (P.aim - P.mid()).normalized() * minf(7.0, maxf(3.0, P.aim.distance_to(P.mid()) - 1.0))
		var c = M.spawn("golem", goal - Vector3(0, .8, 0))
		c.hp = 99999.0
		c.set_physics_process(false)
		var h0: float = c.hp
		var from: Vector3 = P.mid()
		var hill: float = G.terrain.h(at2.x - w[1][1].x * 3, at2.z - w[1][1].z * 3)
		G.magic.cast(D.leg_spell(ids[i]), P.hand(), P.aim)
		await _keep(1.6)
		G.magic.legs.hold = {}
		await G.wait(2.4)
		var hurt: float = h0 - c.hp if is_instance_valid(c) else 99999.0
		print("rooms back spell %s: hurt %d in front, rock behind %.1f lower" % [ids[i], hurt, hill - G.terrain.h(at2.x - w[1][1].x * 3, at2.z - w[1][1].z * 3)])
		if hurt <= 0:
			miss.append(ids[i])
		await G.wait(.6)
	print("rooms back: did not reach what was in front: ", miss)


## every spell and every power, one after the other: what was heard, and was there such a sound?
func _hear() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	var part := int(C.opt("part", "0"))
	var of := int(C.opt("of", "3"))
	var ids: Array = D.LEG.keys()
	var lost := {}
	var quiet := []
	var home: Vector3 = P.global_position
	for i in ids.size():
		if i % of != part:
			continue
		var id: String = ids[i]
		P.global_position = home
		P.vel = Vector3.ZERO
		for q in P.states.keys():
			P.states.erase(q)
		P.revive() if P.dead else null
		await G.wait(.12)
		var before: Array = Sfx.hums.keys()
		Sfx.heard = []
		G.magic.legs.cast(D.leg_spell(id), P.hand(), P.aim)
		await G.wait(.75)
		G.magic.legs.hold = {}
		await G.wait(.55)
		var l := {}
		for n in Sfx.heard:
			l[n] = l.get(n, 0) + 1
			if not Sfx.lib.has(n):
				lost[n] = id
		if l.is_empty():
			quiet.append(id)
		print("rooms hear %s: %s" % [id, ", ".join(l.keys())])
	print("rooms hear: silent ", quiet, "  sounds that do not exist ", lost)
	Sfx.heard = null
	await G.wait(6.0)
	print("rooms hear: still humming a while later: ", Sfx.hums.keys())


## the great fireball: held, let go, and what stops it
func _ball() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	var L := _steep()
	var shots = C.opt("pic", "0") == "1"
	if shots:
		_grid(5, 3, 448, 252)
	var row := 0
	for q in L.slice(0, 3 if shots else 8):
		var foot: Vector3 = q[0]
		var d: Vector3 = -q[1]             # facing the cliff this time
		var from: Vector3 = foot - d * 16
		from.y = G.terrain.h(from.x, from.z) + .1
		P.global_position = from
		P.vel = Vector3.ZERO
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = .02
		P.cam_r = P.cam_d
		await G.wait(.3)
		var top: float = G.terrain.h(foot.x + d.x * 5, foot.z + d.z * 5)
		G.magic.legs.cast(D.leg_spell("greatball"), P.hand(), P.aim)
		var ball = null
		var far0 := 0.0
		for k in 5:
			await _keep(.35)
			for c in G.magic.legs.get_children():
				if c.has_meta("great"):
					ball = c
			if ball and is_instance_valid(ball):
				far0 = maxf(far0, ball.global_position.distance_to(P.mid()))
			if shots and k in [1, 4]:
				await _put(5, 448, 252)
		G.magic.legs.hold = {}
		var hi := -99.0
		var last := Vector3.ZERO
		var t := 0.0
		var snap := 0
		while ball and is_instance_valid(ball) and t < 4.0:
			last = ball.global_position
			hi = maxf(hi, last.y)
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			if shots and snap == 0 and t > .22:
				snap = 1
				await _put(5, 448, 252)
		if shots:
			await G.wait(.12)
			await _put(5, 448, 252)
			await G.wait(1.6)
			await _put(5, 448, 252)
		else:
			await G.wait(.8)
		var hole := 0
		for k in 8:
			if G.terrain.open(last + d * (1.0 + k)) > .3:
				hole += 1
		print("rooms ball %d: cliff %.1f high. Held %.1f away, flew %.1f, rose %.1f, stopped %.1f past the foot, open rock behind it %d m" % [row, top - foot.y, far0, last.distance_to(from), hi - from.y, (last - foot).dot(d), hole])
		row += 1
	if shots:
		_save("ball")


## the toad: standing, crawling, hopping, and how high for how long a press
func _toad() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	var home: Vector3 = P.global_position
	P.steed.call_up("toad", 200)
	await G.wait(1.2)
	for hold in [.03, .12, .25, .8]:
		var y0: float = P.global_position.y
		var top := 0.0
		P.steed.key_down = true
		P.jump()
		var t := 0.0
		while t < 2.6:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			if t > hold:
				P.steed.key_down = false
			top = maxf(top, P.global_position.y - y0)
		print("rooms toad: key held %.2f s, jumped %.1f m" % [hold, top])
	P.steed.key_down = null
	if C.opt("pic", "0") != "1":
		return
	G.ui.hud.visible = false
	_grid(6, 3, 420, 300)
	P.set_physics_process(false)
	for sp in [2.0, 8.0, 12.0]:
		P.global_position = home
		P.air = false
		P.yaw = PI
		var d := Vector3(0, 0, 1)
		await G.wait(.4)
		var cam := Camera3D.new()
		M.add_child(cam)
		cam.fov = 42
		cam.make_current()
		var t := 0.0
		var n := 0
		while n < 6:
			await M.get_tree().process_frame
			var dt: float = M.get_process_delta_time()
			t += dt
			P.vel = d * sp
			P.global_position += d * sp * dt
			P.global_position.y = G.terrain.h(P.global_position.x, P.global_position.z)
			cam.global_position = P.global_position + Vector3(9.5, 3.2, 3.0)
			cam.look_at(P.global_position + Vector3(0, 1.9, 0))
			if t > .8 + n * (.125 if sp > 5 else .2):
				n += 1
				await _put(6, 420, 300)
		cam.queue_free()
	P.set_physics_process(true)
	_save("toad")


## the giant in different clothes, from where you stand
func _huge() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	_grid(3, 2, 746, 420)
	for l in [{"topc": "f4d02a", "pantsc": "f4d02a", "capec": "f4f0ea", "top": 18, "cape": 9, "hair": 29, "hat": 5, "shoesc": "b8283a"}, {"topc": "e8602a", "pantsc": "e8602a", "top": 1, "cape": 1, "hat": 5, "hairc": "1c1820", "neck": 1}, {"topc": "17151f", "pantsc": "17151f", "top": 2, "cape": 1, "hat": 5, "hairc": "f4f2f8", "neck": 1},
			{"topc": "5a9a3a", "pantsc": "4a7a3a", "cape": 1, "hat": 5, "neck": 1}, {"topc": "2a4ab0", "pantsc": "1e2850", "capec": "2a4ab0", "hat": 5, "hairc": "1c1820", "neck": 1}, {}]:
		var L: Dictionary = {"v": 2}
		L.merge(l, true)
		G.look = L
		P.restyle()
		P.states.erase("susanoo")
		await G.wait(.8)
		G.magic.legs.cast(D.leg_spell("giantself"), P.hand(), P.aim)
		await G.wait(2.6)
		await _put(3, 746, 420)
		print("rooms huge ", LOOK.tone(L).to_html(false))
	P.states.erase("susanoo")
	_save("huge")


## the dragon in each of your colours, and the cloud from every side
func _hues() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	G.ui.hud.visible = false
	G.look = LOOK.full({"v": 2, "hat": 4, "hatc": "f0dc6a", "hairc": "1c1820", "topc": "2a4ab0", "topc2": "f4f0ea", "pantsc": "5a9a3a", "shoesc": "b8283a", "cape": 9, "capec": "f4f0ea", "neck": 1})
	P.restyle()
	var L: Array = LOOK.palette(G.look)
	print("rooms hues: ", L)
	_grid(3, 2, 746, 420)
	var cam := Camera3D.new()
	M.add_child(cam)
	cam.fov = 45
	for i in 6:
		P.steed.call_up("dragon", 100)
		P.steed._forget_hue()
		P.states["hue_%d" % (i % L.size())] = G.now + 100
		await G.wait(1.8)
		cam.make_current()
		cam.global_position = P.global_position + Basis(Vector3.UP, P.yaw) * Vector3(9, 4.5, -11)
		cam.look_at(P.global_position + Vector3(0, 2.2, 0))
		await _put(3, 746, 420)
	cam.queue_free()
	P.steed.off()
	_save("hues")


func _nimbus() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	G.ui.hud.visible = false
	G.look = LOOK.full({"v": 2, "hat": 5, "hair": 5, "hairc": "1c1820", "top": 1, "topc": "e8602a", "pants": 7, "pantsc": "e8602a", "cape": 1, "neck": 1, "held": 8})
	P.restyle()
	_grid(3, 3, 746, 420)
	P.steed.call_up("cloud", 100)
	await G.wait(1.0)
	P.set_physics_process(false)
	var cam := Camera3D.new()
	M.add_child(cam)
	cam.fov = 45
	var home: Vector3 = P.global_position + Vector3(0, 3, 0)
	for q in [[0.0, Vector3(4.5, 1.6, -3.5)], [0.0, Vector3(-3.0, 3.6, 4.5)], [0.0, Vector3(1.8, .4, -2.6)], [9.0, Vector3(6, 1.8, 2)], [28.0, Vector3(8, 2.2, 3)], [28.0, Vector3(1.0, 2.6, 7.5)], [28.0, Vector3(13, 1, 6)], [16.0, Vector3(5, -1.4, 3)], [28.0, Vector3(-4, 1.2, -8)]]:
		P.global_position = home
		P.air = true
		P.yaw = 0.0
		var t := 0.0
		cam.make_current()
		while t < 1.3:
			await M.get_tree().process_frame
			var dt: float = M.get_process_delta_time()
			t += dt
			P.vel = Vector3(0, 0, -q[0])
			P.global_position += P.vel * dt
			cam.global_position = P.global_position + q[1]
			cam.look_at(P.global_position + Vector3(0, .7, .35 * minf(q[0], 6)))
		await _put(3, 746, 420)
	cam.queue_free()
	P.set_physics_process(true)
	P.steed.off()
	_save("nimbus")


## keep the button down for a while
func _keep(secs: float) -> void:
	var t := 0.0
	while t < secs:
		if G.magic.legs.hold.has("id"):
			G.magic.legs.hold["seen"] = Time.get_ticks_msec()
		await M.get_tree().process_frame
		t += M.get_process_delta_time()


## the furnace arrow: straight up, over the hills, and at things near and far
func _arrow() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	var home: Vector3 = P.global_position
	for q in [[1.45, "straight up"], [.7, "into the sky"], [.02, "level"], [-.12, "at the ground near you"], [-.05, "at the ground further off"]]:
		P.global_position = home
		P.vel = Vector3.ZERO
		P.pitch = q[0]
		P.yaw = 0.9
		await G.wait(.4)
		G.magic.legs.cast(D.leg_spell("furnace"), P.hand(), P.aim)
		await _keep(.9)
		var aim: Vector3 = P.aim
		var old = G.magic.get_children()
		G.magic.legs.hold = {}
		var a = null
		var t := 0.0
		var top := -99.0
		var last := Vector3.ZERO
		var dn := 0.0
		while t < 9.0:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			if a == null:
				for c in G.magic.get_children():
					if not c in old and "grav" in c and c.grav > 40:
						a = c
						t = 0.0
			elif is_instance_valid(a) and a.is_processing():
				last = a.global_position
				top = maxf(top, last.y - home.y)
				dn = a.vel.normalized().y
			else:
				break
		print("rooms arrow %s: flew %.1f s, highest %.0f m, came down %.0f m away, %.1f m from the cursor, %.1f above the ground, nose %.0f degrees down" % [q[1], t, top, Vector2(last.x - home.x, last.z - home.z).length(), last.distance_to(aim), G.terrain.open(last), rad_to_deg(asin(-dn))])
		await G.wait(.5)


## do the things that roll and fly stop at a cliff?
func _cliffs() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	var L := _steep()
	for id in ["firefist", "riverwyrm", "greatball"]:
		for q in L.slice(0, 5):
			var d: Vector3 = -q[1]
			var from: Vector3 = q[0] - d * 15
			from.y = G.terrain.h(from.x, from.z) + .1
			P.global_position = from
			P.vel = Vector3.ZERO
			P.yaw = atan2(-d.x, -d.z)
			P.pitch = .02
			await G.wait(.25)
			var old: Array = G.magic.legs.get_children()
			G.magic.legs.cast(D.leg_spell(id), P.hand(), P.aim)
			var hi := 0.0
			var t := 0.0
			var last := from
			while t < 4.6:
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
				for c in G.magic.legs.get_children():
					if c is Node3D and not c in old and c.get_class() == "Node3D" and c.global_position.length() > 1 and c.global_position.distance_to(from) < 90 and c.get_child_count() > 0:
						hi = maxf(hi, c.global_position.y - from.y)
						last = c.global_position
				if t > 1.2 and id != "riverwyrm" and t > 2.4:
					break
			print("rooms cliffs %s: rose %.1f m, ended %.1f m from the cliff's foot (cliff %.1f high)" % [id, hi, (q[0] - last).dot(d), G.terrain.h(q[0].x + d.x * 6, q[0].z + d.z * 6) - q[0].y])


func _mir2() -> void:
	_grid(4, 4, 560, 315)
	G.look = {"v": 2, "race": 0, "hair": 7, "hat": 5}
	var worst := 0.0
	var all_ := 0.0
	for q in [[3, 1], [3, 2], [3, 3], [3, 4], [3, 5], [3, 6], [3, 7], [3, 8], [4, 1], [4, 2], [4, 3], [4, 4], [2, 2], [2, 3], [2, 4], [2, 5]]:
		G.ui.tab = q[0]
		G.ui.at_[q[0]] = q[1]
		G.ui.mirror_ok = true
		G.ui.show_panel("style")
		var t := 0.0
		while t < .9:
			var u := Time.get_ticks_usec()
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			worst = maxf(worst, (Time.get_ticks_usec() - u) / 1000.0)
			if t > .85 and G.ui.jobs.size() > 0 and t < 6.0:
				t = .8
		print("rooms mir2 page %s: slowest frame %.0f ms" % [q, worst])
		all_ = maxf(all_, worst)
		worst = 0.0
		await _put(4, 560, 315)
	print("rooms mir2: slowest frame while the pictures are taken %.0f ms" % all_)
	_save("mir2")
	G.ui.close()


## the island punch from the ground, from mid-air, and a fall right after it
func _leap() -> void:
	var P = G.player
	G.sandbox = true
	G.god = false
	var home: Vector3 = P.global_position
	for how in ["on the ground", "in mid-air", "after landing, a second fall"]:
		P.revive() if P.dead else null
		P.states.clear()
		P.hp = G.max_hp()
		P.vel = Vector3.ZERO
		P.global_position = home
		P.pitch = -.05
		await G.wait(.6)
		if how == "in mid-air":
			P.global_position.y += 12
			P.air = true
			await G.wait(.1)
		M.clear_mobs()
		var h0: float = P.hp
		if how.begins_with("after"):
			P.global_position.y += 30
			P.air = true
		else:
			G.magic.legs.cast(D.leg_spell("skyfist"), P.hand(), P.aim)
		var t := 0.0
		var top := 0.0
		while t < 9.0:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			top = maxf(top, P.global_position.y - home.y)
			if t > 1.0 and not P.air and t > 4.0:
				break
		print("rooms leap %s: went up %.1f m, lost %.0f of %.0f health" % [how, top, h0 - P.hp, h0])


## open ground and village streets: what does the fireball think is a wall?
func _walls() -> void:
	var W = G.magic.legs
	var P = G.player
	var spots := {"village": Vector3(22, 0, -27), "home": P.global_position, "road": Vector3(0, 0, 60)}
	for k in spots:
		for a in 8:
			var from: Vector3 = spots[k]
			from.y = G.terrain.h(from.x, from.z) + 1.4
			var d := Vector3(cos(a * TAU / 8), .30, sin(a * TAU / 8)).normalized()
			var why := "nothing in 40 m"
			for i in range(4, 40):
				var p := from + d * float(i)
				var R := minf(4.8, 2.7 + i * .2)
				if W._wall(p, d, R):
					var L := []
					for q in G.world.near(p, R * .5):
						if q.r > 1.4:
							L.append("%s r%.1f s%.1f at %.1f, %.1f up" % [q.get("m", q.get("k", "?")), q.r, q.s, Vector2(p.x - q.p.x, p.z - q.p.z).length(), p.y - q.p.y])
					why = "%d m, open %.2f, %s" % [i, G.terrain.open(p + Vector3(d.x, 0, d.z).normalized() * R * .85), L]
					break
			print("rooms walls %s %d: %s" % [k, a, why])


## the same flight at full speed, with and without the cloud under you
func _cloudpace() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var P = G.player
	G.sandbox = true
	G.god = true
	var home: Vector3 = P.global_position + Vector3(0, 6, 0)
	for how in ["warm-up", "without", "cloud", "without", "cloud", "cloud, looking down at it"]:
		P.steed.off()
		P.states.clear()
		P.set_physics_process(true)
		if how.begins_with("cloud") or how == "warm-up":
			P.steed.call_up("cloud", 100)
			await G.wait(.8)
		P.set_physics_process(false)
		P.global_position = home
		P.air = true
		P.yaw = 0.0
		P.pitch = -.9 if "down" in how else -.1
		await G.wait(1.0)
		var t := 0.0
		var L := []
		var last := Time.get_ticks_usec()
		while t < 6.0:
			await M.get_tree().process_frame
			var dt: float = M.get_process_delta_time()
			t += dt
			P.vel = Vector3(0, 0, -28 if t < 3.0 else 28)
			P.yaw = 0.0 if t < 3.0 else PI
			P.global_position += P.vel * dt
			var now := Time.get_ticks_usec()
			L.append((now - last) / 1000.0)
			last = now
		L.sort()
		print("rooms cloudpace %s: %.0f fps on average, slowest 1 in 100 frames %.1f ms, worst %.1f ms" % [how, L.size() / t, L[int(L.size() * .99)], L[-1]])
	P.set_physics_process(true)
	P.steed.off()


## picking clothes one after the other, slowly and then faster than they can be made
func _clicks() -> void:
	G.look = LOOK.full({"v": 2, "race": 0, "hat": 5, "hair": 29})
	G.ui.tab = 3
	G.ui.mirror_ok = true
	G.ui.show_panel("style")
	await G.wait(2.0)
	var worst := 0.0
	for turn in 2:
		for i in [1, 4, 5, 9, 12, 15, 18, 3]:
			G.ui._set_look("top", i)
			G.ui._set_look("pants", [7, 1, 2, 9][i % 4])
			var t := 0.0
			while t < (.6 if turn == 0 else .05):
				var u := Time.get_ticks_usec()
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
				worst = maxf(worst, (Time.get_ticks_usec() - u) / 1000.0)
			if turn == 0 or i == 3:
				await G.wait(0.0 if turn == 0 else .8)
				for who in [G.ui.mdl_view, G.player.mdl]:
					var on: Array = who.find_child("w_wear", true, false).get_meta("parts")
					if not "top%d" % i in on:
						print("rooms clicks WRONG: wanted top%d, has %s" % [i, on])
	print("rooms clicks done, slowest frame %.0f ms, jobs left %d" % [worst, G.ui.jobs.size()])
	G.ui.close()


## mixing your own colour and clicking away; a ride on the dragon and then the wardrobe; the way out of the wardrobe
func _mix() -> void:
	var P = G.player
	_grid(3, 1, 746, 420)
	G.look = LOOK.full(LOOK.IDEAS["Bald hero"].merged({"v": 2}))
	P.restyle()
	P.steed.call_up("dragon", 100)
	await G.wait(1.5)
	P.steed.off()
	await G.wait(.5)
	G.ui.tab = 3
	G.ui.at_[3] = 1
	G.ui.mirror_ok = true
	G.ui.show_panel("style")
	await G.wait(1.5)
	await _put(3, 746, 420)
	for turn in 4:
		var cp = G.ui.under.find_children("*", "ColorPickerButton", true, false)[turn % 2]
		var at: Vector2 = cp.get_global_rect().get_center()
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = at
			e.global_position = at
			M.get_viewport().push_input(e, true)
			await M.get_tree().process_frame
		await G.wait(.3)
		var pop = cp.get_popup()
		print("rooms mix popup open: ", pop.visible)
		if not pop.visible:
			pop.popup()
		cp.get_picker().color = [Color.HOT_PINK, Color.LIME_GREEN][turn % 2]
		cp.color_changed.emit([Color.HOT_PINK, Color.LIME_GREEN][turn % 2])
		await G.wait(.2)
		print("rooms mix clicking away ", turn)
		pop.hide()
		await G.wait(.7)
		print("rooms mix still here ", G.look.topc, " ", G.look.topc2)
	await _put(3, 746, 420)
	var was: bool = G.main.playing
	G.main.playing = false
	for b in G.ui.panel.find_children("*", "Button", true, false):
		if b.text == "Close":
			b.pressed.emit()
			break
	await G.wait(.3)
	print("rooms mix after Close the menu is: '%s'" % G.ui.open)
	await _put(3, 746, 420)
	G.main.playing = was
	_save("mix")


## the great tent: whole, hit, dug away. And a gate of stone, hit at its side
func _tent() -> void:
	var P = G.player
	var W = G.world
	_grid(4, 2, 480, 300)
	var b: Dictionary = W.B.list.filter(func(x): return x.kind == "tent")[0]
	var c: Vector3 = b.p
	var see := func(d: float, up: float) -> void:
		var f: Vector3 = (W.spots["stable"] - c) * Vector3(1, 0, 1)
		_look_at(c + f.normalized().rotated(Vector3.UP, .5) * d + Vector3(0, up, 0), c + Vector3(0, 6, 0))
	P.global_position = W.spots["stable"] + Vector3(6, 1, 0)
	await G.wait(1.0)
	see.call(34.0, 9.0)
	await _put(4, 480, 300)
	print("rooms tent pieces ", b.alive, " loose at rest ", W.B.loose(b).size())
	W.hurt(c + Vector3(0, 2, 0) + (c - P.global_position).normalized().rotated(Vector3.UP, 1.2) * 9.0, 3.5, 200, "earth", Vector3(4, 0, 0))
	await G.wait(.35)
	await _put(4, 480, 300)
	await G.wait(2.0)
	await _put(4, 480, 300)
	print("rooms tent after one hit ", b.alive)
	W.rebuild(c, 40)
	await G.wait(.4)
	G.terrain.crater(c, 14, 8)
	await G.wait(1.0)
	await _put(4, 480, 300)
	await G.wait(2.5)
	print("rooms tent after digging ", b.alive)
	await _put(4, 480, 300)
	W.rebuild(c, 40)
	for k in ["moon_gate", "wind_gate", "dragon_rib"]:
		var e: Dictionary = W.wide.filter(func(x): return x.k == k)[0]
		P.global_position = e.p + Vector3(20, 3, 20)
		await G.wait(1.0)
		_look_at(e.p + Vector3(cos(-e.ry + PI / 2), 0, sin(-e.ry + PI / 2)).rotated(Vector3.UP, .5) * 30 + Vector3(0, 9, 0), e.p + Vector3(0, 6, 0))
		if k == "moon_gate":
			await _put(4, 480, 300)
		var sp: PhysicsDirectSpaceState3D = W.get_world_3d().direct_space_state
		var side := Basis(Vector3.UP, e.ry).x
		var far := sp.intersect_ray(PhysicsRayQueryParameters3D.create(e.p + side * 25 + Vector3(0, 4, 0), e.p + Vector3(0, 4, 0), 1))
		print("rooms tent ", k, " is solid at the side: ", not far.is_empty(), " ", (far.position - e.p).length() if far else 0.0)
		var at: Vector3 = far.position if far else e.p + side * 6
		var n := 0
		while e.on and n < 12:
			n += 1
			W.hurt(at, 2.0, 150, "metal", -side)
		print("rooms tent ", k, " fell after hits of 150: ", n, " ", not e.on, " still in the way: ", e.has("body"))
		if k == "moon_gate":
			await G.wait(.5)
			await _put(4, 480, 300)
	_save("tent")



var eye_: Camera3D


func _look_at(from: Vector3, to: Vector3) -> void:
	if eye_ == null:
		eye_ = Camera3D.new()
		eye_.fov = 60
		eye_.far = 2000
		M.add_child(eye_)
	eye_.make_current()
	eye_.global_position = from
	eye_.look_at(to)


## a house right in front, and the fist aimed past it; the thin beam swept across a wood
func _reach() -> void:
	var P = G.player
	var W = G.world
	G.sandbox = true
	G.god = true
	_grid(4, 2, 480, 300)
	G.look = LOOK.full(LOOK.IDEAS["Bald hero"].merged({"v": 2, "hair": 29}))
	P.restyle()
	var hs: Array = W.B.list.filter(func(x): return x.kind == "house" and x.pc.size() < 400 and x.p.y > 3)
	for q in [["elephant", 0, 7.5]]:
		var b: Dictionary = hs[q[1]]
		var d := Vector3(0, 0, -1).rotated(Vector3.UP, 1.0 + q[1])
		var from: Vector3 = b.p - d * (b.r * .55 + q[2])
		from.y = G.terrain.h(from.x, from.z) + .2
		P.global_position = from
		P.vel = Vector3.ZERO
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = .12 if q[0] != "skyfist" else -.1
		await G.wait(.8)
		var was: int = b.alive
		var pet = M.spawn("golem", from + d * 4.0, {"team": 0}) if q[0] == "elephant" else null
		var hp: float = pet.hp if pet else 0.0
		P.states.erase("cd")
		G.magic.legs.cast(D.leg_spell(q[0]), P.hand(), P.aim)
		for i in 60:
			await G.wait(.1)
			if b.alive < was - 6:
				break
		await _put(4, 480, 300)
		await G.wait(2.0)
		print("rooms reach %s: pieces of the house %d -> %d, the one standing in between lost %.0f" % [q[0], was, b.alive, hp - (pet.hp if is_instance_valid(pet) and not pet.dead else 0.0)])
	W.rebuild(P.global_position, 5000)
	# a wood
	var best := Vector3.ZERO
	var bn := 0
	for e in W.props.slice(0, 6000, 40):
		var l: int = W.near(e.p, 22).filter(func(x): return W.fire.woody(x.k) and W.TREE[x.k][4] == 1).size()
		if l > bn and e.p.y > 3:
			bn = l
			best = e.p
	for sp in [.6, 5.0]:
		var o := best + Vector3(30, 0, 0)
		o.y = G.terrain.h(o.x, o.z) + .2
		P.global_position = o
		P.vel = Vector3.ZERO
		P.yaw = PI / 2 - .7
		P.pitch = -.03
		await G.wait(1.0)
		var trees := func() -> int: return W.near(best, 24).filter(func(x): return W.fire.woody(x.k) and W.TREE[x.k][4] == 1).size()
		var was: int = trees.call()
		G.magic.legs.cast(D.leg_spell("bloodline"), P.hand(), P.aim)
		for i in 26:
			await _keep(.05)
		await _put(4, 480, 300)
		await G.wait(.45)
		var f: Vector3 = P.facing()
		_look_at(P.mid() + f * 1.6 + f.cross(Vector3.UP) * 2.2 + Vector3(0, .4, 0), P.mid() + f * .4)
		await _put(4, 480, 300)
		P.cam.make_current()
		var t := 0.0
		var shot := true
		while t < 1.3:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			P.yaw = PI / 2 - .7 + minf(1.4, t * sp)
			if t > .25 and not shot:
				shot = true
				await _put(4, 480, 300)
		print("rooms reach thin line, turning %.1f a second: trees standing %d -> %d" % [sp, was, trees.call()])
		await _put(4, 480, 300)
		W.rebuild(best, 80)
		await G.wait(1.2)
	_save("reach")


## animals, villagers and the merchants: can they be hit, swapped and killed, and who comes back, and where to
func _people() -> void:
	var P = G.player
	var W = G.world
	var S = M.saga
	var L = G.life
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	_grid(4, 2, 480, 300)
	for c in G.creatures.duplicate():
		if c.kind != "player" and not c.kind in G.NPC:
			G.creatures.erase(c)
			c.queue_free()
	var field: Vector3 = G.terrain.at(W.spots["stable"] + Vector3(-30, 0, 24))
	var fresh := func(k: String):
		var o: Vector3 = field
		var c = M.spawn(k, o, {"team": 2})
		return c
	var face := func(c) -> void:
		var d: Vector3 = c.mid() - P.mid()
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	print("rooms people merchants there: ", S.men.keys())
	for q in [["deer", null], ["villager", L.folk.pippa], ["Mogwort", S.men.mog]]:
		var c = q[1] if q[1] else fresh.call("deer")
		P.global_position = G.terrain.at(c.global_position + Vector3(9, 0, 3)) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		c.put("root", 9.0)
		await G.wait(.6)
		face.call(c)
		await G.wait(.15)
		face.call(c)
		await G.wait(.05)
		var a: Vector3 = P.global_position
		var b: Vector3 = c.global_position
		A.cast(D.leg_spell("clap"), P.hand(), P.aim)
		await G.wait(.12)
		print("rooms people clap on the %s: you moved %.1f m from where it stood, it is %.1f m from where you stood" % [q[0], P.global_position.distance_to(b), c.global_position.distance_to(a)])
	# every spell that picks somebody out
	for id in ["sandgrip", "telek", "spears", "lightrain", "treasury", "drill", "scales", "hailstone"]:
		var row := []
		for q in ["deer", "villager"]:
			var c = fresh.call("deer") if q == "deer" else L.folk.cog
			c.hp = c.maxhp
			c.global_position = field
			c.post = field
			c.scared = -1.0
			c.st.clear()
			c.put("root", 9.0)
			P.global_position = G.terrain.at(c.global_position + Vector3(6, 0, 2)) + Vector3(0, .1, 0)
			await G.wait(.25)
			face.call(c)
			await G.wait(.05)
			var h0: float = c.hp
			A.cast(D.leg_spell(id), P.hand(), P.aim)
			var got := false
			var t := 0.0
			while t < 4.0 and not got:
				if A.hold.has("id") and (t < 1.2 or id == "telek"):
					A.hold["seen"] = Time.get_ticks_msec()
				if is_instance_valid(c) and not c.dead:
					face.call(c)
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
				got = not is_instance_valid(c) or c.dead or c.hp < h0 - 1 or id == "telek" and c.global_position.y > G.terrain.h(c.global_position.x, c.global_position.z) + .5
			if not got:
				var mk = G.magic.mark(P.aim, 8.0)
				print("rooms people %s missed the %s: aim %.1f m off, marks %s, dead %s hp %.0f of %.0f, states %s" % [id, q, P.aim.distance_to(c.mid()), mk.nm if mk else null, c.dead, c.hp, h0, c.st])
			row.append("%s %s" % [q, "yes" if got else "NO"])
			A.hold = {}
			if L.gone.has("cog"):
				L.revive("cog")
		print("rooms people %s reaches: %s" % [id, row])
	_save("people")


## the merchant's stand, before and after; the hole he must not come back over; and Unmake the Hour
func _stand() -> void:
	var P = G.player
	var W = G.world
	var S = M.saga
	var L = G.life
	G.sandbox = true
	G.god = true
	_grid(4, 2, 480, 300)
	var s: Vector3 = W.stand.p
	var f := Basis(Vector3.UP, W.stand.ry).z
	P.global_position = G.terrain.at(s + f * 3.0) + Vector3(0, .1, 0)
	await G.wait(1.0)
	print("rooms stand you can trade: ", M.use_text())
	_look_at(s + f * 6 + Vector3(3, 3, 0), s + Vector3(0, 1.2, 0))
	await _put(4, 480, 300)
	W.hurt(s + Vector3(0, 1, 0) + f, 3.0, 300, "earth", -f * 9)
	await G.wait(.3)
	await _put(4, 480, 300)
	await G.wait(1.0)
	print("rooms stand broken: ", not W.stand.on, ", Mogwort alive: ", S.here("mog"), ", still trades: ", M.use_text())
	G.magic.strike(S.men.mog, G.magic.legs.S("fire", 5000), 1)
	await G.wait(.2)
	await _put(4, 480, 300)
	print("rooms stand after killing him: ", S.here("mog"), " use: '", M.use_text(), "' dead: ", L.gone.keys())
	G.terrain.crater(s, 16, 12)
	await G.wait(1.5)
	_look_at(s + f * 26 + Vector3(6, 14, 0), s)
	await _put(4, 480, 300)
	for id in ["pippa", "moss"]:
		if L.folk.has(id):
			G.magic.strike(L.folk[id], G.magic.legs.S("fire", 5000), 1)
	for id in L.FOLK:
		if not L.ASK.has(id):
			print("rooms stand nobody needs: ", id)
	P.cam.make_current()
	P.global_position = G.terrain.at(Vector3(620, 0, -420)) + Vector3(0, .1, 0)
	for id in L.gone:
		L.gone[id].t = -100.0
	await G.wait(2.0)
	var q: Dictionary = W.stand
	print("rooms stand back while you were away: ", q.on, " Mogwort ", S.men.has("mog"), ", %.1f m from the old place, ground is %.2f below it, dug %.2f, still dead: %s" % [q.p.distance_to(s), q.p.y - G.terrain.h(q.p.x, q.p.z), G.terrain.dug_at(q.p), L.gone.keys()])
	for c in [S.men.get("mog"), L.folk.get("pippa"), L.folk.get("moss")]:
		if c:
			print("rooms stand %s stands %.2f above the ground, dug %.2f there" % [c.nm, c.global_position.y - G.terrain.h(c.global_position.x, c.global_position.z), G.terrain.dug_at(c.global_position)])
	f = Basis(Vector3.UP, q.ry).z
	P.global_position = G.terrain.at(q.p + f * 3.2) + Vector3(0, .1, 0)
	await G.wait(1.5)
	print("rooms stand you can trade again: ", M.use_text())
	_look_at(q.p + f * 7 + Vector3(4, 4, 0), q.p + Vector3(0, 1.2, 0))
	await _put(4, 480, 300)
	# monsters only knock them over
	var b = L.folk.bess
	G.npc = true
	b.take(9999, "", "", Vector3.ZERO, -1)
	G.npc = false
	print("rooms stand knocked over by a monster: will get up by itself ", L.back.has("bess"))
	G.magic.strike(S.men.mog, G.magic.legs.S("fire", 5000), 1)
	G.magic.strike(L.folk.cog, G.magic.legs.S("fire", 5000), 1)
	W.hurt(q.p + Vector3(0, 1, 0), 3.0, 300, "earth", -f * 9)
	var gl = M.spawn("golem", G.terrain.at(P.global_position + Vector3(9, 0, 9)))
	gl.damage(99999)
	await G.wait(.5)
	print("rooms stand dead before Unmake: ", L.gone.keys())
	G.magic.legs.cast(D.leg_spell("rewind"), P.hand(), P.aim)
	await G.wait(7.5)
	print("rooms stand after Unmake: dead ", L.gone.keys(), " Mogwort ", S.here("mog"), " stand ", W.stand.on, " at the old place ", W.stand.p.distance_to(s) < .1, ", golem ", G.creatures.any(func(c): return c.kind == "golem"))
	P.global_position = G.terrain.at(s + Basis(Vector3.UP, W.stand.ry).z * 3.0) + Vector3(0, .1, 0)
	await G.wait(.8)
	f = Basis(Vector3.UP, W.stand.ry).z
	_look_at(s + f * 6 + Vector3(3, 3, 0), s + Vector3(0, 1.2, 0))
	await _put(4, 480, 300)
	_save("stand")


## running with a ball of wind (or lightning): along the ground, up a cliff, up a house, and into somebody
func _dashes() -> void:
	var P = G.player
	var W = G.world
	var A = G.magic.legs
	var id := "spiral"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("spell="):
			id = a.get_slice("=", 1)
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(5, 2, 400, 260)
	for c in G.creatures.duplicate():
		if c.kind != "player" and not c.kind in G.NPC:
			G.creatures.erase(c)
			c.queue_free()
	var hold := func(secs: float, each := Callable()) -> void:
		var t := 0.0
		while t < secs:
			if A.hold.has("id"):
				A.hold["seen"] = Time.get_ticks_msec()
			if each.is_valid():
				each.call()
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
	# along open ground
	var o: Vector3 = G.terrain.at(W.spots["stable"] + Vector3(-34, 0, 26))
	P.global_position = o + Vector3(0, .1, 0)
	P.yaw = 0.0
	P.pitch = -.05
	P.vel = Vector3.ZERO
	await G.wait(.6)
	A.cast(D.leg_spell(id), P.hand(), P.aim)
	await hold.call(.6)
	var f: Vector3 = P.facing()
	_look_at(P.global_position + f * 3.2 + Vector3(2.0, 1.6, 0), P.mid())
	await M.get_tree().process_frame
	await _put(5, 400, 260)
	P.cam.make_current()
	var a: Vector3 = P.global_position
	await hold.call(.7)
	_look_at(P.global_position + Vector3(4.5, 1.6, -4), P.mid() + f * 3)
	await hold.call(.07)
	await _put(5, 400, 260)
	P.cam.make_current()
	print("rooms dashes %s ran %.1f m in .77 s, held: %s, pose %s" % [id, P.global_position.distance_to(a), A.hold.has("id"), P.cast_k])
	await hold.call(.3)
	await _put(5, 400, 260)
	P.jump()
	await hold.call(.2)
	print("rooms dashes jumps: ", P.air, " %.1f up" % (P.global_position.y - G.terrain.h(P.global_position.x, P.global_position.z)))
	await hold.call(.5)
	# into somebody
	var c = M.spawn("golem", G.terrain.at(P.global_position + f * 12.0), {"team": 2})
	var h0: float = c.hp
	var seen_ := [false]
	await hold.call(1.0, func(): seen_[0] = seen_[0] or A.hold.has("id"))
	var b: Vector3 = P.global_position
	_look_at(P.mid() + Vector3(5, 1.2, 1), P.mid() + f)
	await _put(5, 400, 260)
	await G.wait(.5)
	print("rooms dashes met a golem: held after that: %s, it lost %.0f, you slid %.1f m" % [A.hold.has("id"), h0 - (c.hp if is_instance_valid(c) else 0.0), P.global_position.distance_to(b)])
	P.cam.make_current()
	await G.wait(.6)
	# up a house
	var hs = null
	for q in W.B.list:
		if q.p.distance_to(W.spots["village"]) < 90 and hs == null:
			hs = q
	var hp_: Vector3 = hs.p if hs else W.spots["village"]
	for ang in 8:      # a side with room in front of it
		var dd := Vector3(sin(ang * TAU / 8), 0, cos(ang * TAU / 8))
		var st: Vector3 = G.terrain.at(hp_ + dd * 13.0)
		var hit = P.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(st + Vector3(0, 1, 0), st + Vector3(0, 1, 0) - dd * 13.0, 1))
		if hit and absf(hit.normal.y) < .2 and hit.normal.dot(dd) > .85 and st.distance_to(hit.position) > 5:
			P.global_position = hit.position + dd * 6.0
			P.global_position.y = G.terrain.h(P.global_position.x, P.global_position.z) + .1
			P.yaw = atan2(dd.x, dd.z)
			break
	P.vel = Vector3.ZERO
	await G.wait(.4)
	A.cast(D.leg_spell(id), P.hand(), P.aim)
	var top := [0.0, false]
	var y0: float = P.global_position.y
	f = P.facing()
	var watch := func() -> void:
		top[0] = maxf(top[0], P.global_position.y - y0)
		top[1] = top[1] or P.wall_on
		if P.wall_on and top.size() == 2:
			top.append(1)
	await hold.call(1.0, watch)
	_look_at(P.global_position - f * 5 + _side(f) * 5 + Vector3(0, 2.5, 0), P.mid() + f * 3 + Vector3(0, 1.5, 0))
	for i in 3:
		await hold.call(.16 if i == 0 else .13, watch)
		await _put(5, 400, 260)
	await hold.call(1.0, watch)
	print("rooms dashes house: was on the wall: %s, got %.1f m up, now %.1f up" % [top[1], top[0], P.global_position.y - y0])
	P.cam.make_current()
	A.hold = {}
	await G.wait(1.2)
	# up a cliff
	var best := Vector3.ZERO
	var dir := Vector3.FORWARD
	for i in 6000:
		var q := Vector3(G.to(700), 0, G.to(700))
		q.y = G.terrain.h(q.x, q.z)
		var e := Vector3(sin(i * 1.7), 0, cos(i * 1.7))
		if q.y > 2 and G.terrain.normal(q.x, q.z).y > .95 and G.terrain.h(q.x + e.x * 9, q.z + e.z * 9) - q.y < 1.0 and G.terrain.h(q.x + e.x * 17, q.z + e.z * 17) - q.y > 14:
			best = q
			dir = e
			break
	P.global_position = best + Vector3(0, .1, 0)
	P.yaw = atan2(-dir.x, -dir.z)
	P.pitch = .1
	P.vel = Vector3.ZERO
	await G.wait(1.0)
	y0 = P.global_position.y
	A.cast(D.leg_spell(id), P.hand(), P.aim)
	await hold.call(1.35)
	_look_at(P.global_position - dir * 7 + _side(dir) * 6 + Vector3(0, 3, 0), P.mid() + dir * 2 + Vector3(0, 2, 0))
	await hold.call(.05)
	await _put(5, 400, 260)
	P.cam.make_current()
	await hold.call(.4)
	print("rooms dashes cliff at %s: %.1f m up after 1.8 s" % [best.round(), P.global_position.y - y0])
	A.hold = {}
	await G.wait(.18)
	await _put(5, 400, 260)
	await G.wait(.8)
	# standing still, looking at your own face
	P.global_position = o + Vector3(0, .1, 0)
	P.yaw = 0.0
	await G.wait(.5)
	M.auto_in = Vector2(0, 1)
	await G.wait(.8)
	M.auto_in = Vector2.ZERO
	await G.wait(.8)
	var tw: float = absf(wrapf(P.mdl.rotation.y - (P.yaw + PI), -PI, PI))
	G.magic.legs.cast(D.leg_spell("spears"), P.hand(), P.aim)
	P.gesture(D.leg_spell("spears"))
	await G.wait(.3)
	print("rooms dashes body turned away from the cursor by %.0f degrees after walking at the camera, %.0f once you cast" % [rad_to_deg(tw), rad_to_deg(absf(wrapf(P.mdl.rotation.y - (P.yaw + PI), -PI, PI)))])
	_save("dashes_" + id if id != "spiral" else "dashes")


func _side(f: Vector3) -> Vector3:
	return Vector3(-f.z, 0, f.x).normalized()


## the same two from close by: charging, running past, and letting go
func _palms() -> void:
	var P = G.player
	var A = G.magic.legs
	var ids := ["spiral", "sparrow"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("spell="):
			ids = Array(a.get_slice("=", 1).split(","))
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(6, ids.size() * 2, 380, 280)
	for c in G.creatures.duplicate():
		if c.kind != "player" and not c.kind in G.NPC:
			G.creatures.erase(c)
			c.queue_free()
	for id in ids:
		P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
		P.yaw = 0.0
		P.pitch = -.02
		P.vel = Vector3.ZERO
		await G.wait(1.2)
		A.cast(D.leg_spell(id), P.hand(), P.aim)
		var f: Vector3 = P.facing()
		_look_at(P.mid() + f * 1.7 + Vector3(.5, .1, 0), P.mid() - Vector3(0, .1, 0))
		eye_.fov = 50
		await _keep(.45)
		await _put(6, 380, 280)
		await _keep(.22)
		await _put(6, 380, 280)
		for i in 4:
			await _keep(.10)
			_look_at(P.mid() + [Vector3(2.4, .5, -1.6), Vector3(-2.4, .6, 1.8), Vector3(.4, 1.0, 3.4), Vector3(3.0, .4, .3)][i] + P.vel * .02, P.mid() + P.vel * .02)
			await M.get_tree().process_frame
			await _put(6, 380, 280)
		if id == "windstar":
			await _keep(.8)
			_look_at(P.mid() + f * 4.0 + Vector3(1.0, 2.4, 0), P.mid() + Vector3(0, 1.0, 0))
			await M.get_tree().process_frame
			await _put(6, 380, 280)
		A.hold = {}
		await G.wait(.03)
		_look_at(P.mid() + _side(f) * 4.5 + f * 1.0 + Vector3(0, .8, 0), P.mid() + f * 1.2)
		for i in 6:
			await G.wait([.05, .10, .12, .14, .16, .4][i])
			await _put(6, 380, 280)
		await G.wait(.6)
	_save("palms")


## breathing a ball while looking about, and letting it go
func _yoyo() -> void:
	var P = G.player
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(5, 2, 460, 300)
	P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	P.yaw = 0.0
	P.pitch = .02
	await G.wait(.8)
	A.cast(D.leg_spell("greatball"), P.hand(), P.aim)
	A.hold["seen"] = 1 << 60      # (taking pictures takes longer than a finger may slip)
	await _keep_(.7)
	await _put(5, 460, 300)
	await _keep_(1.3)
	await _put(5, 460, 300)
	_look_at(P.mid() + _side(P.facing()) * 11.0 + P.facing() * 3.0 + Vector3(0, 2.0, 0), P.mid() + P.facing() * 3.0 + Vector3(0, .5, 0))
	await _keep_(.05)
	await _put(5, 460, 300)
	P.cam.make_current()
	var ball: Node3D = null
	for q in A.get_children():
		if q.has_meta("great"):
			ball = q
	var lag := []
	for i in 40:      # a quick turn of the head: a quarter to the left in .25 s
		if i < 15:
			P.yaw += PI * .5 / 15.0
		await _keep_(.02)
		var to: Vector3 = (ball.global_position - P.mid()) * Vector3(1, 0, 1)
		var a := rad_to_deg(absf(wrapf(atan2(-to.x, -to.z) - P.yaw, -PI, PI)))
		if i % 5 == 0:
			lag.append(int(a))
		if i in [10, 16, 24]:
			await _put(5, 460, 300)
	print("rooms yoyo degrees behind the look, every .1 s: ", lag)
	await _keep_(.8)
	A.hold = {}
	for i in 4:
		await G.wait([.08, .2, .35, .6][i])
		await _put(5, 460, 300)
	_save("yoyo")


## a moon as big as you like: how round, how fast, how deep
func _keep_(s_: float) -> void:
	await G.wait(s_)


func _bigmoon() -> void:
	var P = G.player
	var A = G.magic.legs
	var secs := 12.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hold="):
			secs = float(a.get_slice("=", 1))
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(4, 2, 480, 300)
	P.global_position = G.terrain.at(Vector3(-40, 0, 90)) + Vector3(0, .1, 0)
	P.yaw = 0.0
	P.pitch = .10
	await G.wait(.8)
	var o: Vector3 = G.terrain.at(P.global_position + P.facing() * 60)
	A.cast(D.leg_spell("moonmake"), P.hand(), o)
	var t := 0.0
	var fr := []
	var next := 0
	while t < secs:
		if A.hold.has("id"):
			A.hold["seen"] = Time.get_ticks_msec()
		await M.get_tree().process_frame
		var dt: float = M.get_process_delta_time()
		t += dt
		fr.append(dt)
		if t > secs * (next + 1) / 5.0 and next < 4:
			next += 1
			var l := fr.slice(-40)
			l.sort()
			print("rooms bigmoon %.1f s: middle frame %.1f ms, worst of 40 %.1f ms" % [t, l[l.size() / 2] * 1000, l[-1] * 1000])
			await _put(4, 480, 300)
	fr.clear()
	A.hold = {}
	for i in 4:
		var u := 0.0
		while u < [.8, .5, .7, 2.6][i]:
			await M.get_tree().process_frame
			u += M.get_process_delta_time()
			fr.append(M.get_process_delta_time())
		await _put(4, 480, 300)
	fr.sort()
	print("rooms bigmoon falling: middle %.1f ms, worst %.1f %.1f %.1f ms, hole %.1f m deep" % [fr[fr.size() / 2] * 1000, fr[-1] * 1000, fr[-2] * 1000, fr[-3] * 1000, o.y - G.terrain.h(o.x, o.z)])
	_save("bigmoon")


## the guardian: standing about, running, three swings, and the bow
func _guard() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(6, 5, 380, 300)
	for c in G.creatures.duplicate():
		if c.kind != "player" and not c.kind in G.NPC:
			G.creatures.erase(c)
			c.queue_free()
	P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	P.yaw = 0.0
	P.pitch = .0
	await G.wait(.6)
	G.magic.legs.cast(D.leg_spell("giantself"), P.hand(), P.aim)
	var front := func() -> void:
		_look_at(P.mid() + P.facing() * 11.0 + _side(P.facing()) * 6.0 + Vector3(0, 2.5, 0), P.mid() + Vector3(0, 2.0, 0))
	await G.wait(1.4)
	front.call()
	for i in 3:
		await _put(6, 380, 300)
		await G.wait(.9)
	M.auto_in = Vector2(0, -1)
	await G.wait(.7)
	front.call()
	await _put(6, 380, 300)
	M.auto_in = Vector2(1, 0)
	await G.wait(.6)
	front.call()
	await _put(6, 380, 300)
	M.auto_in = Vector2.ZERO
	await G.wait(.5)
	P.cam.make_current()
	await G.wait(.2)
	await _put(6, 380, 300)
	front.call()
	for k in 3:      # slowly, to see how it goes
		P.gas2 = true
		await M.get_tree().create_timer(.05).timeout
		P.gas2 = false
		Engine.time_scale = .02
		for q in 6:
			var u := 0.0
			while u < [.13, .13, .06, .05, .10, .20][q]:
				await M.get_tree().process_frame
				u += M.get_process_delta_time()
				Engine.time_scale = .25
			Engine.time_scale = .004
			await _put(6, 380, 300)
		Engine.time_scale = 1.0
		await G.wait(1.0)
	var tgt = M.spawn("golem", G.terrain.at(P.global_position + P.facing() * 45.0), {"team": 2})
	var h0: float = tgt.hp
	P.gas2 = true
	await G.wait(.9)
	front.call()
	await _put(6, 380, 300)
	await G.wait(1.2)
	_look_at(P.mid() + _side(P.facing()) * 13.0 + Vector3(0, 2.0, 0), P.mid() + Vector3(0, 2.0, 0) + P.facing() * 1.0)
	await _put(6, 380, 300)
	P.cam.make_current()
	var to: Vector3 = tgt.mid() - P.cam.global_position
	P.yaw = atan2(-to.x, -to.z)
	P.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await G.wait(.3)
	await _put(6, 380, 300)
	P.gas2 = false
	await G.wait(.08)
	await _put(6, 380, 300)
	await G.wait(.2)
	await _put(6, 380, 300)
	await G.wait(.5)
	await _put(6, 380, 300)
	print("rooms guard arrow at a golem 45 m away: it had %.0f, lost %.0f" % [h0, h0 - (tgt.hp if is_instance_valid(tgt) and not tgt.dead else 0.0)])
	_save("guard")


## angry for a tap, and angry for a good while
func _anger() -> void:
	var P = G.player
	var A = P.lg
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(5, 2, 440, 330)
	P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	await G.wait(.6)
	A.cast(D.leg_spell("golden"), P.hand(), P.aim)      # let go at once
	var t0: float = G.now
	while not P.has_state("golden") and G.now - t0 < 6:
		await M.get_tree().process_frame
	print("rooms anger a tap: gold after %.2f s" % (G.now - t0))
	await G.wait(.5)
	await _put(5, 440, 330)
	P.states.erase("golden")
	P.states.erase("fly")
	await G.wait(2.0)
	A.cast(D.leg_spell("golden"), P.hand(), P.aim)
	A.hold["seen"] = 1 << 60
	t0 = G.now
	var early := false
	for k in [.5, 1.5, 3.0, 5.0, 8.0, 12.0]:
		while G.now - t0 < k:
			await M.get_tree().process_frame
			early = early or P.has_state("golden")
		await _put(5, 440, 330)
	var held: float = G.now - t0
	A.hold["seen"] = 0
	var t1: float = G.now
	while not P.has_state("golden") and G.now - t1 < 6:
		await M.get_tree().process_frame
	print("rooms anger held %.1f s, gold too early: %s, gold %.2f s after letting go" % [held, early, G.now - t1])
	await G.wait(.06)
	await _put(5, 440, 330)
	await G.wait(.4)
	await _put(5, 440, 330)
	_save("anger")


## through a mountain, down under the sea and out again, looking about. The camera is never in the rock and never jumps
func _tunnel() -> void:
	var P = G.player
	var T = G.terrain
	G.sandbox = true
	G.god = true
	_grid(6, 3, 380, 300)
	# a hillside with something behind it
	var best := Vector3.ZERO
	var way := Vector3.ZERO
	var most := 0.0
	for i in 3000:
		var a := i * 2.4
		var c := Vector3(cos(a), 0, sin(a)) * (60 + i * .22)
		var y: float = T.h(c.x, c.z)
		if y < 3 or y > 16:
			continue
		for k in 8:
			var d := Vector3(cos(k * PI / 4 + .3), 0, sin(k * PI / 4 + .3))
			var m := 99.0
			for u in [30, 45, 60, 75, 90, 105]:
				m = minf(m, T.h(c.x + d.x * u, c.z + d.z * u) - y)
			if m > most and T.h(c.x + d.x * 15, c.z + d.z * 15) > y + 2:
				most = m; best = Vector3(c.x, y, c.z); way = d
	print("rooms tunnel hill %.0f m of rock over it, mouth at %.1f" % [most, best.y])
	var side := way.cross(Vector3.UP)
	var pts := [best + Vector3(0, 1.6, 0) - way * 6]
	for q in [[22, 0.0, 1.8], [45, 9.0, -2.0], [70, 0.0, -6.0], [95, -9.0, -5.0], [118, 0.0, 2.0]]:
		pts.append(Vector3(best.x, 0, best.z) + way * q[0] + side * q[1] + Vector3(0, q[2] if q[0] > 40 else best.y + q[2], 0))
	for i in pts.size() - 1:
		T.bore(pts[i], pts[i + 1], 3.0, 3.0)
	P.global_position = pts[0] + Vector3(0, -1.0, 0)
	P.states["fly"] = G.now + 999
	await G.wait(2.5)
	for i in range(2, 5):
		T.pour(pts[i], 5, 6.0)
	await G.wait(1.0)
	var bad := 0
	var over := 0
	var n := 0
	var jump := 0.0
	var near := 0.0
	var was := Vector3.INF
	var t0: float = G.now
	var secs := 22.0
	var shots := 0
	var cost := 0
	while G.now - t0 < secs:
		var u: float = (G.now - t0) / secs * (pts.size() - 1)
		if u > pts.size() - 1:
			break
		var i := mini(int(u), pts.size() - 2)
		var p: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], u - i)
		P.global_position = p - Vector3(0, 1.2, 0)
		P.vel = Vector3.ZERO
		var d: Vector3 = pts[i + 1] - pts[i]
		P.yaw = atan2(-d.x, -d.z) + 1.3 * sin(G.now * .9)
		P.pitch = -.15 + .5 * sin(G.now * 1.3)
		await M.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var c: Vector3 = P.cam.global_position
		var rel: Vector3 = c - P.global_position
		n += 1
		if T.open(c) < .05:
			bad += 1
		if T.roofed(P.mid()) and c.y > T.h(c.x, c.z) - .1:
			over += 1
		if was != Vector3.INF:
			jump = maxf(jump, rel.distance_to(was))
			if rel.distance_to(was) > .9:
				print("rooms tunnel hop %.2f at %.2f of the way, under a roof: %s, free round the camera %.2f, water %.1f, back %.1f of %.1f" % [rel.distance_to(was), u, P.in_t > 0, T.open(c), T.pond(c.x, c.z), P.cam_r, P.cam_d])
		was = rel
		near += rel.length()
		if G.now - t0 > shots * secs / 18.0 and shots < 18:
			shots += 1
			await _put(6, 380, 300)
			was = Vector3.INF
			t0 += .0
	print("rooms tunnel %d frames: in the rock %d, on top of the hill %d, biggest jump in a frame %.2f m, usually %.1f m away" % [n, bad, over, jump, near / maxi(1, n)])
	var t1 := Time.get_ticks_usec()
	P.global_position = pts[2] - Vector3(0, 1.2, 0)
	for i in 200:
		P._camera(.016)
	print("rooms tunnel one look costs %.3f ms" % ((Time.get_ticks_usec() - t1) / 200000.0))
	_save("tunnel")


## into deep dry holes: nobody swims where there is no water, and everybody does where there is
func _dry() -> void:
	var P = G.player
	var T = G.terrain
	G.sandbox = true
	G.god = true
	_grid(6, 2, 380, 300)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var spots := []
	while spots.size() < 6:
		var p := Vector3(r.randf_range(-700, 700), 0, r.randf_range(-700, 700))
		p.y = T.h(p.x, p.z)
		var low := 99.0
		for i in 12:
			low = minf(low, T.h(p.x + cos(i * TAU / 12) * 40, p.z + sin(i * TAU / 12) * 40))
		if p.y > 1.5 and p.y < 9 and low > .8:
			spots.append(p)
	for i in 6:
		var p: Vector3 = spots[i]
		P.global_position = p + Vector3(0, 1, 0)
		P.vel = Vector3.ZERO
		await G.wait(1.2)
		for k in 1 + i % 3:
			T.crater(p, 12, 9.0)
		await G.wait(.8)
		P.global_position = Vector3(p.x, p.y + 2, p.z)
		var wet := 0
		var n := 0
		var t0: float = G.now
		while G.now - t0 < 2.5:
			await M.get_tree().physics_frame
			n += 1
			var w: float = T.pond(P.global_position.x, P.global_position.z)
			if w > P.global_position.y + .35:
				wet += 1
		var q: Vector3 = P.global_position
		var o: int = T.water._at(q.x, q.z)
		print("rooms dry %d: ground was %.1f now %.1f, feet at %.1f, water at %.1f (depth %.2f), under water %d of %d ticks, race %d" % [i, p.y, T.h(q.x, q.z), q.y, T.pond(q.x, q.z), T.water.got.decode_half(o + 6) if o >= 0 else -1.0, wet, n, P.race])
		await _put(6, 380, 300)
		if i == 5:
			T.pour(q, 8, 8.0)
			await G.wait(1.5)
			q = P.global_position
			print("rooms dry and with water in it: feet at %.1f, water at %.1f" % [q.y, T.pond(q.x, q.z)])
			await _put(6, 380, 300)
	_save("dry")


## a tunnel in from the sea, under a meadow; then a crater above it, below sea level but dry
func _under() -> void:
	var P = G.player
	var T = G.terrain
	G.sandbox = true
	G.god = true
	_grid(4, 1, 480, 360)
	var best := Vector3.ZERO
	var way := Vector3.ZERO
	for i in 4000:
		var a := i * 2.4
		var c := Vector3(cos(a), 0, sin(a)) * (40 + i * .2)
		if T.h0[int(c.z + T.H) * T.N + int(c.x + T.H)] > -2.5:
			continue
		for k in 8:
			var d := Vector3(cos(k * PI / 4), 0, sin(k * PI / 4))
			var ok := true
			for u in [30, 40, 50, 60, 70]:
				var y: float = T.h(c.x + d.x * u, c.z + d.z * u)
				ok = ok and y > 3 and y < 9
			if ok:
				best = c; way = d
		if way != Vector3.ZERO:
			break
	var a := best + Vector3(0, -9, 0)
	T.bore(a + Vector3(0, 6, 0), a + way * 24, 3.0, 3.0)
	T.bore(a + way * 24, a + way * 75, 3.0, 3.0)
	var m := best + way * 55
	P.global_position = T.at(m + Vector3(0, 40, 0)) + Vector3(0, 1, 0)
	await G.wait(14.0)
	print("rooms under water in the tunnel stands at %.1f, its floor at %.1f, the meadow at %.1f" % [T.pond(m.x, m.z), T.caves.floor_(m.x, m.z), T.h(m.x, m.z)])
	T.crater(Vector3(m.x, T.h(m.x, m.z), m.z), 9, T.h(m.x, m.z) + 2.6)
	await G.wait(1.2)
	P.global_position = Vector3(m.x, T.h(m.x, m.z) + 5, m.z)
	P.vel = Vector3.ZERO
	await G.wait(2.0)
	var q: Vector3 = P.global_position
	for z in range(-14, 15, 4):
		var line := ""
		for x in range(-14, 15, 4):
			var a_: float = T.h(q.x + x, q.z + z)
			line += "%6.1f/%5.1f/%s" % [a_, T.pond(q.x + x, q.z + z), "h" if T.caves.floor_(q.x + x, q.z + z) < a_ - 1.2 else "."]
		print("rooms under | " + line)
	_look_at(q + Vector3(13, 22, 13), q)
	await G.wait(.2)
	await _put(4, 480, 360)
	P.cam.make_current()
	print("rooms under crater floor %.1f, feet at %.1f, old rule says water at %.1f, new rule %.1f" % [T.h(q.x, q.z), q.y, T.pond(q.x, q.z), T.pond(q.x, q.z, q.y)])
	await _put(4, 480, 360)
	P.global_position = Vector3(m.x, T.caves.floor_(m.x, m.z) + 1, m.z)      # and down there you do swim
	await G.wait(1.5)
	q = P.global_position
	print("rooms under down in the tunnel: feet at %.1f, water at %.1f" % [q.y, T.pond(q.x, q.z, q.y)])
	await _put(4, 480, 360)
	_save("under")


## real attacks on low land by the sea. Then every spot of ground around is asked: would one swim here, and is that water one can see?
func _swimline() -> void:
	var P = G.player
	var T = G.terrain
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	var ids := ["nuke", "kame", "punch", "digs", "supernova"]
	_grid(5, 2, 440, 330)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for id in ids:
		var c := Vector3.ZERO
		for i in 4000:
			var q := Vector3(r.randf_range(-800, 800), 0, r.randf_range(-800, 800))
			q.y = T.h(q.x, q.z)
			var wet := 0
			for k in 12:
				wet += int(T.h(q.x + cos(k * TAU / 12) * 55, q.z + sin(k * TAU / 12) * 55) < -.5)
			if q.y > 2.0 and q.y < 8 and wet > 0 and wet < 6 and T.h(q.x, q.z + 22) > 1.5:
				c = q
				break
		P.global_position = c + Vector3(0, 1, 0)
		P.yaw = 0.0 if T.h(c.x, c.z - 25) > T.h(c.x, c.z + 25) else PI
		P.pitch = -.35
		P.vel = Vector3.ZERO
		await G.wait(1.5)
		var aim: Vector3 = T.at(c + P.facing() * 34)
		if id == "digs":
			T.crater(aim, 40, 18)
		else:
			A.cast(D.leg_spell(id), P.hand(), aim)
		await _keep(2.0)
		await G.wait(7.0)
		var a: Vector3 = aim
		var low := a
		for z in range(-60, 61, 2):
			for x in range(-60, 61, 2):
				var y: float = T.h(a.x + x, a.z + z)
				if y < low.y and T.h0[int(a.z + z + T.H) * T.N + int(a.x + x + T.H)] > .5:
					low = Vector3(a.x + x, y, a.z + z)
		P.global_position = low + Vector3(0, 4, 0)
		P.vel = Vector3.ZERO
		await G.wait(2.0)
		var n := 0
		var old := 0
		var now := 0
		var odd := 0
		for z in range(-60, 61, 2):
			for x in range(-60, 61, 2):
				var q := Vector3(low.x + x, 0, low.z + z)
				if T.h0[clampi(int(q.z + T.H), 0, 2047) * T.N + clampi(int(q.x + T.H), 0, 2047)] < .5:
					continue
				q.y = T.h(q.x, q.z)
				n += 1
				var w0: float = T.pond(q.x, q.z)
				var w1: float = T.pond(q.x, q.z, q.y)
				old += int(w0 > q.y + .95)
				now += int(w1 > q.y + .95)
				var o: int = T.water._at(q.x, q.z)
				if o >= 0 and w1 > q.y + .95 and absf(q.y + T.water.got.decode_half(o + 6) - w1) > .6:
					odd += 1
		var at: Vector3 = P.global_position
		print("rooms swimline %s: lowest dug ground %.1f, feet %.1f, water %.1f, hollow here %s; of %d dry-land spots one would swim at %d by the old rule, %d now, %d of them over water nobody can see" % [id, low.y, at.y, T.pond(at.x, at.z, at.y), T.caves.hollow(at.x, at.z), n, old, now, odd])
		await _put(5, 440, 330)
		_look_at(low + Vector3(26, 30, 26), low)
		await G.wait(.2)
		await _put(5, 440, 330)
		P.cam.make_current()
	_save("swimline")


## the water's idea of the ground has to be the ground, after everything one can do to it
func _beds() -> void:
	var P = G.player
	var T = G.terrain
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	var c := Vector3.ZERO
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 6000:
		var q := Vector3(r.randf_range(-700, 700), 0, r.randf_range(-700, 700))
		q.y = T.h(q.x, q.z)
		if q.y > 14 and q.y < 40 and T.h(q.x + 45, q.z) < -1.0:
			c = q
			break
	P.global_position = c + Vector3(0, 1, 0)
	await G.wait(2.0)
	await _bed_say("untouched")
	var sea := c + Vector3(45, 0, 0)
	T.bore(Vector3(sea.x, -4, sea.z), Vector3(c.x - 30, -5, c.z), 4.0, 4.0)
	await G.wait(6.0)
	await _bed_say("a tunnel in from the water")
	T.bore(Vector3(c.x, c.y + 4, c.z - 40), Vector3(c.x, -6, c.z + 10), 5.0, 3.0)
	await G.wait(3.0)
	await _bed_say("a shaft down to it")
	T.crater(T.at(c + Vector3(-12, 60, 0)), 22, 16)
	await G.wait(4.0)
	await _bed_say("a crater over the tunnel")
	T.crater(T.at(c + Vector3(-40, 60, 20)), 34, 26)
	await G.wait(4.0)
	await _bed_say("a big one beside it")
	T.slice(c + Vector3(-60, 3, -30), c + Vector3(-20, 1, 0), Vector2(0, 0), PackedVector2Array())
	await G.wait(4.0)
	await _bed_say("a cut")
	T.heal(c, 40, .5)
	await G.wait(3.0)
	await _bed_say("half healed")
	T.heal(c, 60, 1.0)
	await G.wait(4.0)
	await _bed_say("healed")
	T.crater(c, 30, c.y + 8)
	await G.wait(3.0)
	await _bed_say("and a deep crater there again")
	T.restore()
	await G.wait(2.0)
	await _bed_say("a new day")
	T.crater(c, 30, c.y + 8)
	await G.wait(3.0)
	await _bed_say("a deep crater on the new day")
	_grid(2, 1, 640, 360)
	_look_at(c + Vector3(30, 45, 30), c + Vector3(0, -c.y, 0))
	await G.wait(.2)
	await _put(2, 640, 360)
	await G.wait(6.0)
	await _put(2, 640, 360)
	_save("beds")


func _bed_say(what: String) -> void:
	var T = G.terrain
	var i := 0
	while (T.hd.size() > 0 or T.caves.busy()) and i < 300:
		i += 1
		await M.get_tree().process_frame
	await M.get_tree().process_frame
	var b: PackedByteArray = T.rd.texture_get_data(T.water.bed, 0)
	var p: Vector3 = G.player.global_position
	var bad := 0
	var worst := 0.0
	var at := Vector3.ZERO
	var swim := 0
	var deep := 0
	for z in range(int(p.z) - 100, int(p.z) + 100):
		for x in range(int(p.x) - 100, int(p.x) + 100):
			var k: int = (z + 1024) * 2048 + x + 1024
			var f: float = T.caves.floor_(x, z)
			var d := absf(b.decode_float(k * 4) - f)
			if d > .05:
				bad += 1
			if d > worst:
				worst = d
				at = Vector3(x, f, z)
			var y: float = T.h(x, z)
			if T.h0[k] > .5:
				deep += int(y < -1.0)
				swim += int(T.pond(x, z, y) > y + .95)
	print("rooms beds %s: %d of 40000 columns differ, the worst by %.1f m at (%.0f, %.0f) hollow %s; dry-land ground below the sea %d, one swims at %d" % [what, bad, worst, at.x - p.x, at.z - p.z, T.caves.hollow(at.x, at.z), deep, swim])


## only what a player can do: waves through the hills by the river, craters on top, and then into them
func _dive() -> void:
	var P = G.player
	var T = G.terrain
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(4, 2, 480, 300)
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var done := 0
	for i in 20000:
		if done > 3:
			break
		var c := Vector3(r.randf_range(-800, 800), 0, r.randf_range(-800, 800))
		if T.h(c.x, c.z) > -.3 or T.h(c.x, c.z) < -1.6:
			continue
		var d := Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU)
		var ok := true
		for u in [18, 28, 40, 52]:
			var y: float = T.h(c.x + d.x * u, c.z + d.z * u)
			ok = ok and y > 4 and y < 14
		if not ok:
			continue
		done += 1
		P.global_position = Vector3(c.x, .2, c.z)
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = -.10
		P.vel = Vector3.ZERO
		await G.wait(1.0)
		A.cast(D.leg_spell("kame"), P.hand(), c + d * 60 + Vector3(0, -5, 0))
		await _keep(2.2)
		await G.wait(3.5)
		var m := c + d * 34
		T.crater(T.at(Vector3(m.x, 90, m.z)), 10, T.h(m.x, m.z) + 2.5)
		await G.wait(2.0)
		P.global_position = Vector3(m.x, T.h(m.x, m.z) + 5, m.z)
		P.vel = Vector3.ZERO
		await G.wait(1.6)
		var old := 0
		var now := 0
		var hol := 0
		for z in range(-40, 41):
			for x in range(-40, 41):
				var q := Vector3(m.x + x, 0, m.z + z)
				q.y = T.h(q.x, q.z)
				hol += int(T.caves.floor_(q.x, q.z) < q.y - 1.2)
				if T.caves.floor_(q.x, q.z) < q.y - 1.2:
					old += int(T.pond(q.x, q.z) > q.y + .95)
					now += int(T.pond(q.x, q.z, q.y) > q.y + .95)
		var f: Vector3 = P.global_position
		print("rooms dive %d: ground %.1f, feet %.1f, columns with a tunnel under them %d, swimming on top of its roof at %d by the old rule, %d now. Water by the old rule %.1f, now %.1f" % [done, T.h(f.x, f.z), f.y, hol, old, now, T.pond(f.x, f.z), T.pond(f.x, f.z, f.y)])
		await _put(4, 480, 300)
		_look_at(m + Vector3(16, 24, 16), m)
		await G.wait(.2)
		await _put(4, 480, 300)
		P.cam.make_current()
	_save("dive")


## the same drop again and again: does anything hold people up where the ground used to be?
func _drops() -> void:
	var P = G.player
	var T = G.terrain
	G.sandbox = true
	G.god = true
	var r := RandomNumberGenerator.new()
	r.seed = 3 if not "seed=" in " ".join(OS.get_cmdline_user_args()) else 77
	var held := 0
	var n := 0
	while n < 22:
		var p := Vector3(r.randf_range(-700, 700), 0, r.randf_range(-700, 700))
		p.y = T.h(p.x, p.z)
		if p.y < 1.5 or p.y > 12:
			continue
		n += 1
		P.global_position = p + Vector3(0, 1, 0)
		P.vel = Vector3.ZERO
		await G.wait(.7)
		T.crater(p, 12, 9.0)
		await G.wait(.4)
		P.global_position = Vector3(p.x, p.y + 2, p.z)
		P.vel = Vector3.ZERO
		await G.wait(1.5)
		var q: Vector3 = P.global_position
		var g: float = T.h(q.x, q.z)
		if q.y > g + .6:
			held += 1
			var who := ""
			for i in P.get_slide_collision_count():
				var c = P.get_slide_collision(i).get_collider()
				who += "%s (%s) at %s; " % [c.name, c.get_parent().name, c.global_position]
				for e in G.world.near(q, 14.0):
					if e.get("body") == c or c is Node and e.get("body") != null and e.body.is_ancestor_of(c):
						who += "thing %s on=%s p=%s r=%s; " % [e.k, e.on, e.p, e.r]
			print("rooms drops %d: HELD UP, was %.1f, ground %.1f, feet %.1f, walk %.1f, under %.1f, on floor %s, vel %s, slabs %d, by %s; states %s ail %s" % [n, p.y, g, q.y, T.walk(q.x, q.z, q.y), T.under(q.x, q.z, q.y), P.is_on_floor(), P.vel, T.slabs.live.size(), who, P.states, P.st])
	print("rooms drops: %d of %d held up" % [held, n])


## walking in circles, stopping, running: how far does the tail jump from one tick to the next?
func _tails() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	_grid(6, 3, 380, 280)
	var home: Vector3 = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	P.t = 700.0      # as after a good while of playing
	for k in [6, 5, 1]:
		G.look = {"v": 2, "hair": 29, "top": 8, "pants": 7, "cape": 1, "neck": 1, "hat": 5, "held": 8, "tail": k, "tailc": "6a4028"}
		P.restyle()
		P.global_position = home
		P.vel = Vector3.ZERO
		await G.wait(.8)
		var i3: int = P.sk.find_bone("tail3")
		var i1: int = P.sk.find_bone("tail1")
		var pq = null
		var p1 = null
		var worst := 0.0
		var flips := 0
		var last := 0.0
		var n := 0
		var t0: float = G.now
		var shot := 0
		while G.now - t0 < 5.0:
			var u: float = G.now - t0
			M.auto_in = Vector2(0, -1) if u < 3.6 or u > 4.2 else Vector2.ZERO
			P.yaw += .035 * (1.0 if u < 2.2 else -1.6)
			await M.get_tree().physics_frame
			var q: Quaternion = P.sk.get_bone_pose_rotation(i3)
			var q1: Quaternion = P.sk.get_bone_pose_rotation(i1)
			if pq != null:
				var a := rad_to_deg(q.angle_to(pq)) + rad_to_deg(q1.angle_to(p1))
				worst = maxf(worst, a)
				var y := q.get_euler().y - (pq as Quaternion).get_euler().y
				if y * last < 0:
					flips += 1
				last = y
				n += 1
			pq = q
			p1 = q1
			if u > .5 + shot * .12 and shot < 6:
				shot += 1
				var b: Vector3 = -Vector3(sin(P.mdl.rotation.y), 0, cos(P.mdl.rotation.y))
				_look_at(P.mid() + b * 2.6 + Vector3(0, .5, 0), P.mid())
				await M.get_tree().process_frame
				await _put(6, 380, 280)
				pq = null
		M.auto_in = Vector2.ZERO
		print("rooms tails %s: worst jump in a tick %.1f degrees, turned round %d times in %d ticks" % [LOOK.TAILS[k], worst, flips, n])
	_save("tails")


## nothing to do for a while: the monkey tail goes round the waist, over anything worn, and off again for a blow
func _waist() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	_grid(8, 3, 300, 330)
	P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	G.look = {"v": 2, "hair": 29, "top": 8, "pants": 7, "cape": 1, "neck": 1, "hat": 5, "held": 8, "tail": 6, "tailc": "6a4028"}
	P.restyle()
	await G.wait(1.0)
	var see := func(a: float) -> void:
		var y: float = P.mdl.rotation.y + a
		_look_at(P.global_position + Vector3(sin(y) * 1.9, 1.3, cos(y) * 1.9), P.global_position + Vector3(0, .75, 0))
	P.calm_t = 19.9
	for i in 8:
		see.call(2.4)
		await G.wait(.26)
		await _put(8, 300, 330)
	var rope = P.sk.get_node("TailRig")
	print("rooms waist wound up: %.2f" % rope.wind)
	for q in [["shirt", {}, .5], ["shirt back", {}, 3.4], ["Proud prince", LOOK.IDEAS["Proud prince"], .5], ["Proud prince back", LOOK.IDEAS["Proud prince"], 3.4], ["Bald general", LOOK.IDEAS["Bald general"], .5], ["gi", LOOK.IDEAS["Orange-gi fighter"], .5], ["robe", {"top": 0, "pants": 0, "belt": 1}, .5], ["coat", {"top": 15}, 3.4]]:
		if not String(q[0]).ends_with("back"):
			G.look = {"v": 2, "hair": 29, "top": 8, "pants": 7, "cape": 1, "neck": 1, "hat": 5, "held": 8, "tail": 6, "tailc": "6a4028"}.merged(q[1], true)
			P.restyle()
		P.calm_t = 30.0
		await G.wait(.4)
		see.call(q[2])
		await M.get_tree().process_frame
		await _put(8, 300, 330)
	M.auto_in = Vector2(0, -1)
	await G.wait(.7)
	see.call(.6)
	await M.get_tree().process_frame
	await _put(8, 300, 330)
	M.auto_in = Vector2.ZERO
	await G.wait(.4)
	P.melee()
	for i in 5:
		await G.wait(.09)
		see.call(2.4)
		await M.get_tree().process_frame
		await _put(8, 300, 330)
	print("rooms waist after a blow: %.2f, goal %.0f" % [P.sk.get_node("TailRig").wind, P.sk.get_node("TailRig").goal])
	_save("waist")


## a body with a monkey tail cut in two, tail and all; and the long arm that must not take the tail for an arm
func _tailcut() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	_grid(4, 2, 420, 330)
	P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	G.look = {"v": 2, "hair": 29, "top": 8, "pants": 7, "cape": 1, "neck": 1, "hat": 5, "held": 8, "tail": 6, "tailc": "6a4028"}
	P.restyle()
	for wound in [0, 1]:
		P.calm_t = 30.0 * wound
		await G.wait(2.2 if wound else .6)
		var y: float = P.mdl.rotation.y + 2.4
		_look_at(P.global_position + Vector3(sin(y) * 2.6, 1.3, cos(y) * 2.6), P.global_position + Vector3(0, .6, 0))
		var ok: bool = G.world.halves.wizard(P, Vector4(0, 1, 0, P.global_position.y + (.75 if wound else .55)), P.facing() * .2)
		for i in 3:
			await G.wait(.12 + i * .2)
			await _put(4, 420, 330)
		G.world.halves.whole(P)
		await G.wait(.2)
		await _put(4, 420, 330)
		print("rooms tailcut wound %d: cut %s, whole again %s, tail there %s" % [wound, ok, P.mdl.visible, P.sk.get_node_or_null("TailRig") != null])
	var arms: Array = G.magic.legs._own_arms()
	for a in arms:
		print("rooms tailcut arm pieces: ", a.limb.size(), " and ", a.fist.size())
	_save("tailcut")


## running with the ball while strafing: the body goes the way the feet go, the camera stays where you look
func _strafe() -> void:
	var P = G.player
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(5, 3, 420, 300)
	for c in G.creatures.duplicate():
		if c.kind != "player" and not c.kind in G.NPC:
			G.creatures.erase(c)
			c.queue_free()
	for id in ["spiral", "sparrow"]:
		P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
		P.yaw = 0.0
		P.vel = Vector3.ZERO
		await G.wait(.6)
		A.cast(D.leg_spell(id), P.hand(), P.aim)
		await _keep(1.0)
		P.cam.make_current()
		for x in [0.0, 1.0, -1.0, 0.0]:
			M.auto_in = Vector2(x, 0)
			await _keep(.45)
			var way := atan2(P.vel.x, P.vel.z)
			print("rooms strafe %s %+.0f: body %.0f degrees off the way it runs, that is %.0f off where you look" % [id, x, rad_to_deg(absf(wrapf(P.mdl.rotation.y - way, -PI, PI))), rad_to_deg(wrapf(P.mdl.rotation.y - P.yaw - PI, -PI, PI))])
			await _put(5, 420, 300)
		M.auto_in = Vector2(1, 0)
		await _keep(.3)
		var foe = M.spawn("deer", G.terrain.at(P.global_position + Vector3(P.vel.x, 0, P.vel.z).normalized() * 3.0), {"team": 2})
		await _keep(.35)
		var to: Vector3 = foe.mid() - P.mid() if is_instance_valid(foe) else Vector3.ZERO
		print("rooms strafe %s struck: %s, body %.0f degrees off it" % [id, P.cast_k, rad_to_deg(absf(wrapf(P.mdl.rotation.y - atan2(to.x, to.z), -PI, PI)))])
		await _put(5, 420, 300)
		M.auto_in = Vector2.ZERO
		await G.wait(1.6)
	P.yaw = 0.0
	A.cast(D.leg_spell("windstar"), P.hand(), P.aim)
	await _keep(.5)
	for w in [Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(1, -1)]:
		M.auto_in = w
		await _keep(.55)
		print("rooms strafe windstar %s: body %.0f off where you look, speed %.1f" % [w, rad_to_deg(wrapf(P.mdl.rotation.y - P.yaw - PI, -PI, PI)), P.vel.length()])
		await _put(5, 420, 300)
	M.auto_in = Vector2.ZERO
	_save("strafe")


## what the big ones cost: the same view before, while it is held, and once it has gone off
func _cost() -> void:
	var P = G.player
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	G.rules.mana = true
	_grid(4, 2, 480, 270)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp: RID = M.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var ids := ["giantself", "greatball", "moonmake"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("spell="):
			ids = Array(a.get_slice("=", 1).split(","))
	for id in ids:
		P.global_position = G.terrain.at(G.world.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
		P.yaw = 0.0
		P.pitch = .05
		P.vel = Vector3.ZERO
		await G.wait(1.0)
		for part in ["before", "held", "after"]:
			var secs := 2.0
			if part == "held":
				A.cast(D.leg_spell(id), P.hand(), P.aim)
				secs = 7.0 if id == "moonmake" else 4.0
			elif part == "after":
				secs = 4.0
			var ms := []
			var gpu := []
			var cpu := []
			var t := 0.0
			var last := Time.get_ticks_usec()
			while t < secs:
				if part == "held" and A.hold.has("id"):
					A.hold["seen"] = Time.get_ticks_msec()
				await M.get_tree().process_frame
				var now := Time.get_ticks_usec()
				ms.append((now - last) / 1000.0)
				last = now
				t += ms[-1] / 1000.0
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			var slow: int = ms.filter(func(v): return v > 50.0).size()
			ms.sort(); gpu.sort(); cpu.sort()
			print("rooms cost %s %s: frame middle %.1f ms, one in twenty over %.1f, worst %.0f, %d of %d over 50 ms; graphics card %.1f ms, processor %.1f" % [id, part, ms[ms.size() / 2], ms[int(ms.size() * .95)], ms[-1], slow, ms.size(), gpu[gpu.size() / 2], cpu[cpu.size() / 2]])
			if part != "before":
				await _put(4, 480, 270)
	_save("cost")


## as deep as one can dig, again and again on one spot: does what holds you up agree with what you see?
## fired up into the open sky, nothing may happen down on the grass
func _skyward() -> void:
	var P = G.player
	var T = G.terrain
	var A = G.magic.legs
	G.sandbox = true
	G.god = true
	var ids := ["kame", "finalflash", "bigbang", "hollow", "promise", "drill", "everyone", "nuke", "greatball", "firefist", "windstar", "lapse", "reversal", "furnace", "cometstream", "plainmagic", "oneline", "breath"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("spell="):
			ids = Array(a.get_slice("=", 1).split("+"))
	var c: Vector3 = T.at(G.world.spots["stable"] + Vector3(-60, 0, 60))
	for id in ids:
		if D.leg_spell(id).is_empty():
			print("rooms skyward no spell called ", id)
			continue
		P.global_position = T.at(c)
		P.vel = Vector3.ZERO
		P.states.clear()
		await G.wait(.6)
		var p0: Vector3 = P.global_position
		var was: PackedFloat32Array = T.hs.duplicate()
		var up := Vector3(-.6, .8, 0).normalized()
		P.aim = p0 + up * 160.0
		P.pitch = .92
		P.yaw = PI / 2
		A.cast(D.leg_spell(id), P.hand(), P.aim)
		var low := {}
		var t := 0.0
		while t < 9.0:
			if t < 2.6 and A.hold.has("id"):
				A.hold["seen"] = Time.get_ticks_msec()
			elif t >= 2.6 and A.hold.has("id"):
				A._release()
			P.aim = P.global_position + up * 160.0
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			for root in [A, G.fx]:
				for m in root.get_children():
					if m is MeshInstance3D and m.visible:
						var q: Vector3 = m.global_position
						var far := Vector2(q.x - P.global_position.x, q.z - P.global_position.z).length()
						if far > 14.0 and q.y - T.h(q.x, q.z) < 3.0 and m.global_basis.get_scale().length() > .6:
							var n := ""
							if m.material_override is ShaderMaterial and m.material_override.shader:
								n = m.material_override.shader.resource_path.get_file().get_basename()
							low[n] = maxf(low.get(n, 0.0), m.global_basis.get_scale().x)
		var dug := 0
		var farthest := 0.0
		for i in was.size():
			if absf(was[i] - T.hs[i]) > .05:
				var d := Vector2(i % T.N - T.H - p0.x, i / T.N - T.H - p0.z).length()
				if d > 14.0:
					dug += 1
					farthest = maxf(farthest, d)
		print("rooms skyward %s: far-off ground changed %d m2 (to %.0f m), things low down %s, ended up at %.1f m high" % [id, dug, farthest, low, P.global_position.y - p0.y])
		A.hold = {}


func _pit() -> void:
	var P = G.player
	var T = G.terrain
	G.sandbox = true
	G.god = true
	var c: Vector3 = T.at(G.world.spots["stable"] + Vector3(-60, 0, 60))
	T.bore(c + Vector3(0, 6, 0), c + Vector3(0, -40, 0), 7, 7)
	await G.wait(1.5)
	var bad := 0
	var n := 0
	var worst := 0.0
	for t in T.caves.node:      # is the floor you stand on the floor you see?
		var m = T.caves.node[t]
		var tm: TriangleMesh = m.mesh.generate_triangle_mesh()
		for x in range(1, 16, 3):
			for z in range(1, 16, 3):
				var hit: Dictionary = tm.intersect_ray(Vector3(x + .3, 80, z + .3), Vector3(0, -1, 0))
				if hit.is_empty():
					continue
				var y: float = T.under(m.position.x + x + .3, m.position.z + z + .3, 80.0)
				n += 1
				worst = maxf(worst, absf(y - hit.position.y))
				bad += int(absf(y - hit.position.y) > .8)
	print("rooms pit: ground there %.1f, deepest %.1f; you stand somewhere else than what you see in %d of %d places, worst %.2f m" % [c.y, T.at(c).y, bad, n, worst])
	P.global_position = c + Vector3(0, 8, 0)
	P.vel = Vector3.ZERO
	for i in 14:
		await G.wait(.3)
		var f: Vector3 = P.global_position
		print("rooms pit fall: at %.1f, speed %.1f, floor %.1f, water %.1f, air %s, floating %s, solid thing underfoot %s, x off %.1f" % [f.y, P.vel.y, T.walk(f.x, f.z, f.y), T.pond(f.x, f.z, f.y), P.air, P.hover_t > 0, P.is_on_floor(), f.x - c.x])




## the seven wishes: their own view, and from the side. "spell=a+b"
func _vows() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	G.ui.hud.visible = false
	G.day_t = .36
	G.look = {"v": 2, "hat": 5, "cape": 1, "held": 1, "hair": 29, "top": 8, "pants": 7, "topc": "f4f4f8", "pantsc": "3a4a80", "neck": 1}
	P.restyle()
	var A = G.magic.legs
	var at := {"promise": [.5, 1.5, 3.3, 4.7, 5.8], "blackvow": [.45, 2.3, 2.86, 3.4, 5.2], "creation": [.6, 2.6, 3.0, 3.5, 5.6], "thornspear": [.3, .8, 1.3, 1.62, 1.8], "petals": [.15, .4, .9, 1.6, 3.0], "bladehill": [.3, 1.0, 1.6, 2.4, 4.0], "swallow": [.3, .5, .66, .72, .85]}
	var ids := Array(str(C.opt("spell", "promise")).split("+"))
	var vw: Vector2 = M.get_viewport().get_visible_rect().size
	print("rooms vows on ", RenderingServer.get_video_adapter_name(), " ", vw)
	_grid(5, 2 * ids.size(), 480, 270)
	for id in ids:
		for side in 2:
			await C.view(M, Vector3(318, 0, -172), -.85, .02)
			P.states.clear()
			await G.wait(.8)
			var d: Vector3 = P.facing()
			P.aim = P.mid() + d * 55 + Vector3(0, -1, 0)
			G.bar[0] = D.leg_spell(id)
			P.sel = 0
			P.cds.clear()
			P.mana = 9999
			P.try_cast(true)
			var t := 0.0
			var k := 0
			while k < 5:
				if A.hold.has("id"):
					if t < (2.7 if id != "thornspear" else 1.5):
						A.hold["seen"] = Time.get_ticks_msec()
					else:
						A._release()
				if side:
					var close: float = 3.0 if t < 2.75 or id in ["petals", "swallow"] else 17.0
					var s := Vector3(-d.z, 0, d.x)
					M.photo = true
					P.cam.global_position = P.mid() + s * close + d * close * .55 + Vector3(0, .5 + close * .12, 0)
					P.cam.look_at(P.mid() + Vector3(0, .35, 0) + d * (0.0 if close < 5 else 9.0))
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
				if t >= at[id][k]:
					await _put(5, 480, 270)
					k += 1
					if side and id == "thornspear":
						for q in A.get_children():
							if q is Node3D and q.has_meta("L"):
								print("rooms spear at ", (q.global_position - P.mid()).snapped(Vector3.ONE * .01), " up ", q.global_basis.y.snapped(Vector3.ONE * .01), " seen ", q.is_visible_in_tree(), " facing ", d.snapped(Vector3.ONE * .01), " hand ", (A._hand_of("R") - P.mid()).snapped(Vector3.ONE * .01), " aim ", (P.aim - P.mid()).snapped(Vector3.ONE * .1))
							if k > 3: break
			M.photo = false
			await G.wait(2.0)
	_save("vows_" + str(C.opt("spell", "promise")).replace("+", "_"))


func _film() -> void:
	await load("res://scripts/checks9.gd").new().go(self)


## every legendary, let go and once more: what is still to be heard long after it is over? rooms=quiet part=0..3
func _quiet() -> void:
	var part := int(C.opt("part", "0"))
	var P = G.player
	var ids: Array = D.LEG.keys()
	G.sandbox = true
	G.rules.mana = false
	var base: Vector3 = P.global_position
	var bad := []
	var slow := []
	var n := 0
	for i in ids.size():
		if i % 8 != part:
			continue
		var id: String = ids[i]
		n += 1
		P.states.clear(); P.st.clear(); P.cds.clear()
		P.hp = G.max_hp()
		P.vel = Vector3.ZERO
		P.global_position = G.terrain.at(base + Vector3((n % 5) * 30, 0, (n / 5) * 30)) + Vector3(0, .2, 0)
		await G.wait(.3)
		G.bar[0] = D.leg_spell(id)
		P.sel = 0
		for turn in 2:
			P.mana = 9999
			P.cds.clear()
			P.aim = P.mid() + P.facing() * 30
			P.try_cast(true)
			var A = G.magic.legs
			var u := 0.0
			while u < 1.2:
				if A.hold.has("id"):
					A.hold["seen"] = Time.get_ticks_msec()
				await M.get_tree().process_frame
				u += M.get_process_delta_time()
			A._release()
			await G.wait(.8)
		Engine.time_scale = 5.0
		var w := 0.0
		var on := []
		while w < 45.0:
			await M.get_tree().process_frame
			w += M.get_process_delta_time()
			P.hp = G.max_hp()
			on = Sfx.hums.keys().map(func(k): return str(k))
			if on.is_empty() and w > 2:
				break
		Engine.time_scale = 1.0
		if w >= 45.0:
			slow.append("%s %s states %s" % [id, on, P.states.keys()])
			G.magic.legs.volt = {}
			for k in Sfx.hums:
				Sfx.hums[k][1] = 0
		for k in Sfx.lib:
			if not k.begins_with("music_") and not k.begins_with("amb_"):
				for s in Sfx.lib[k]:
					if s.loop_mode != AudioStreamWAV.LOOP_DISABLED:
						bad.append("%s after %s" % [k, id])
						s.loop_mode = AudioStreamWAV.LOOP_DISABLED
		for p in Sfx.pool + Sfx.pool2:
			if p.playing and p.stream and p.stream.loop_mode != AudioStreamWAV.LOOP_DISABLED:
				bad.append("plays round and round after %s" % id)
				p.stop()
	print("rooms quiet part %d: %d moves, for ever: %s" % [part, n, bad])
	print("rooms quiet still going after 45 s: ", slow)


## what one body weighs, and what one step costs
func _weigh() -> void:
	var P = G.player
	await G.wait(.5)
	var c = G.magic.legs._spawn("clone", G.terrain.at(P.global_position + Vector3(3, 0, 0)), {"team": 1, "life": 900.0, "prop": [[]]})
	await G.wait(.5)
	var tot := 0
	for mi in c.body.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(i)
			var tr: int = a[Mesh.ARRAY_INDEX].size() / 3
			tot += tr
			var mt = mi.get_active_material(i)
			print("rooms w ", mi.name, " ", i, " verts ", a[Mesh.ARRAY_VERTEX].size(), " tris ", tr, " w8 ", a[Mesh.ARRAY_BONES] != null and a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size(), " ", mt.shader.resource_path.get_file() if mt is ShaderMaterial else mt, " emit ", mt.get_shader_parameter("emit") if mt is ShaderMaterial else 0, " next ", mt.next_pass != null if mt else 0)
	print("rooms total tris ", tot, " bones ", c.body.sk.get_bone_count(), " ", range(c.body.sk.get_bone_count()).map(func(i): return c.body.sk.get_bone_name(i)))
	var T = G.terrain
	var p: Vector3 = P.global_position
	var bench := func(n: String, f: Callable):
		var best := 1e9
		for k in 12:
			var u := Time.get_ticks_usec()
			for i in 200:
				f.call()
			best = minf(best, (Time.get_ticks_usec() - u) / 200.0)
		print("rooms cost %s: %.2f us" % [n, best])
	bench.call("nothing", func(): pass)
	bench.call("walk", func(): T.walk(p.x, p.z, p.y))
	bench.call("pond", func(): T.pond(p.x, p.z, p.y))
	bench.call("stop", func(): T.stop(p, p + Vector3(.2, 0, .1), 1.8))
	bench.call("push_out", func(): G.world.push_out(p, .4))
	bench.call("in_lava", func(): G.world.in_lava(p))
	bench.call("creature step", func(): c._process(.0001))
	bench.call("body drive", func(): c.body.drive(.0001, c.global_position, c.vel, 0.0, false))
	bench.call("body wield", func(): c.body._wield(.0001))
	bench.call("kin", func(): c.body.kin._process(.0001))
	bench.call("smoke", func(): c.smoke(p))
	var im := ImporterMesh.new()
	print("rooms lods ", im.has_method("generate_lods"))


## every animal that lands with a bang: one jump and then nothing, then six on the same spot. How far down is it afterwards?
func _sink() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	M.clear_mobs()
	var home: Vector3 = P.global_position
	var i := 0
	for id in C.opt("ids", "bunta+hiro+ken+tatsu+kichi+manda+toad").split("+"):
		i += 1
		var o: Vector3 = G.terrain.at(home + Vector3(i * 45.0 - 160.0, 0, float(C.opt("z", "0"))))
		P.global_position = o + Vector3(0, .3, 0)
		P.vel = Vector3.ZERO
		P.steed.call_up(id, 200)
		await G.wait(1.6)
		var got := []
		for n in [1, 6]:
			var y0: float = G.terrain.h(P.global_position.x, P.global_position.z)
			var lands := 0
			var was := false
			for j in n:
				P.steed.key_down = true
				P.jump()
				if C.opt("say", "") == "1":
					print("rooms sink   jump %d at %s: air %s vel %s coyote %.2f on %s dead %s states %s st %s ground %.1f" % [j, P.global_position, P.air, P.vel, P.coyote, P.steed.k, P.dead, P.states.keys(), P.st.keys(), G.terrain.h(P.global_position.x, P.global_position.z)])
				var t := 0.0
				var still := 0.0
				while t < (9.0 if n == 1 else 5.0) and still < .6:
					await M.get_tree().physics_frame
					t += 1.0 / 60
					still = 0.0 if P.air else still + 1.0 / 60
					if was and not P.air and absf(P.vel.y) < .1:
						lands += 1
					was = P.air
			got.append("%d jumps: %d landings, ground %.1f m lower" % [n, lands, y0 - G.terrain.h(P.global_position.x, P.global_position.z)])
		print("rooms sink %s: %s" % [id, "; ".join(got)])
		P.steed.key_down = null
		P.states.clear()
		await G.wait(.4)


## every house stands by itself, on level ground, and nobody built one into another
func _town() -> void:
	var B = G.world.B
	var T = G.terrain
	print("rooms town: up after %d ms; %d buildings, %d pieces, %d props" % [Time.get_ticks_msec(), B.list.size(), B.list.reduce(func(n, b): return n + b.pc.size(), 0), G.world.props.size()])
	var bad := 0
	for b in B.list:
		if b.kind == "bridge" or C.opt("all", "") == "" and not b.pc.any(func(q): return q.k[0] != "p"):
			continue
		var l: Array = B.loose(b)
		var lo := 1e9
		var hi := -1e9
		for q in b.pc:
			if q.x.origin.y - b.p.y < 1.4:
				var h: float = T.h(q.x.origin.x, q.x.origin.z) - b.p.y
				lo = minf(lo, h)
				hi = maxf(hi, h)
		if l.size() > 0 or lo < -.8 or hi > .8:
			bad += 1
			if bad < 24:
				var ks := {}
				for i in l:
					ks[b.pc[i].k] = ks.get(b.pc[i].k, 0) + 1
				print("rooms town: %s at %s: %d of %d hang in the air %s; ground %.1f to %.1f" % [b.kind, b.p, l.size(), b.pc.size(), ks, lo, hi])
	print("rooms town: %d not right" % bad)
	for n in ["capital", "harbour", "amberfield", "mossbeck", "oasis", "frosthollow", "aqueduct"]:
		print("rooms town: %s at %s, %s" % [n, G.world.spots[n], T.biome_at(G.world.spots[n].x, G.world.spots[n].z)])
	if C.opt("hit", "") != "":
		var b: Dictionary = B.list.filter(func(q): return q.kind == "house" and q.p.distance_to(G.world.city) < 90 and q.p.distance_to(G.world.city) > 40)[int(C.opt("hit", "3"))]
		var n0: int = b.alive
		G.world.hurt(b.p + Vector3(0, 1, 0), 3.5, 200, "arcane")
		await G.wait(4.0)
		print("rooms town: a blast in a house: %d of %d pieces left" % [b.alive, n0])
		G.world.rebuild(b.p, 30)
		await G.wait(.5)
		print("rooms town: put back: %d" % b.alive)


## pictures from anywhere: v=x:y:z>tx:ty:tz+... (y above the ground), and what each costs
func _views() -> void:
	G.sandbox = true
	G.god = true
	M.clear_mobs()
	var cam := Camera3D.new()
	M.add_child(cam)
	cam.far = 4000
	if C.opt("night", "") != "":
		G.day_t = float(C.opt("night", ".75"))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	cam.fov = float(C.opt("fov", "70"))
	var shots := []
	var W := int(C.opt("w", "960"))
	var vp: Viewport = M.get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	for q in C.opt("v", "").split("+"):
		var ab: PackedStringArray = q.split(">")
		var a: PackedStringArray = ab[0].split(":")
		var t: PackedStringArray = ab[1].split(":")
		var p: Vector3 = G.terrain.at(Vector3(float(a[0]), 0, float(a[2]))) + Vector3(0, float(a[1]), 0)
		var to: Vector3 = G.terrain.at(Vector3(float(t[0]), 0, float(t[2]))) + Vector3(0, float(t[1]), 0)
		G.player.global_position = G.terrain.at(p + (p - to).normalized() * 6.0) + Vector3(0, .2, 0)
		G.player.vel = Vector3.ZERO
		G.life._farms()
		if shots.size() < C.opt("row", "").split("/", false).size():      # one of each, side by side, across the first view
			var L = C.opt("row", "").split("/")[shots.size()].split(",")
			var side := (to - p).normalized().cross(Vector3.UP)
			for i in L.size():
				var m = M.spawn(L[i].trim_suffix("!"), G.terrain.at(to + side * (i - (L.size() - 1) * .5) * float(C.opt("gap", "3.4"))), {"team": 2, "tint": G.life.coat(L[i].trim_suffix("!"))})
				m.pop = 1.0
				m.pen = .1
				m.d = m.d.duplicate()
				m.d.see = 0.0
				m.rotation.y = atan2(p.x - to.x, p.z - to.z) + .7
				m.set_process(not L[i].ends_with("!"))
				if L[i].ends_with("!"):
					m.ws = 1.0
					m.wind = 1.0
		if C.opt("hurt", "") != "" and shots.is_empty():
			for e in ["fire", "arcane", "fire"]:
				G.world.hurt(to + Vector3(0, 1.5, 0), 5.0, 260, e)
				await G.wait(1.2)
			await G.wait(5.0)
		var n := 0
		while n < 40:
			cam.global_position = p
			cam.look_at(to)
			cam.current = true
			await M.get_tree().process_frame
			n += 1
		G.ui.visible = false
		var t0 := Time.get_ticks_usec()
		for i in 40:
			cam.global_position = p
			cam.look_at(to)
			cam.current = true
			await M.get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 40000.0
		print("rooms views %s: %.1f ms a frame, %d draws, %.2f M triangles" % [q, ms, RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME) + RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), (RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) + RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)) / 1e6])
		if C.opt("why", "") != "":
			var B = G.world.B
			var sun: DirectionalLight3D = M.sun
			var near := B.list.reduce(func(l, b): return l + b.mm.values(), []) as Array
			var far: Array = B.list.filter(func(b): return b.has("fn")).map(func(b): return b.fn)
			var pr: Array = G.world.mms.values().map(func(g): return g.node) + G.world.fmms.values().map(func(g): return g.node)
			for z in [["as it is", [], 0], ["houses near", near, 1], ["houses far", far, 1], ["trees and things", pr, 1], ["shadows of near houses", near, 2], ["shadows of far houses", far, 2], ["shadows of things", pr, 2], ["all shadows", [], 3]]:
				var old: Array = z[1].map(func(x): return [x.visible, x.cast_shadow])
				for x in z[1]:
					if z[2] == 1: x.visible = false
					else: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if z[2] == 3: sun.shadow_enabled = false
				var u0 := 0
				for i in 60:
					if i == 15: u0 = Time.get_ticks_usec()
					cam.global_position = p
					cam.look_at(to)
					cam.current = true
					await M.get_tree().process_frame
				print("rooms views   without %s: %.1f ms, process %.1f ms, gpu %.1f" % [z[0], (Time.get_ticks_usec() - u0) / 45000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())])
				if z[2] == 3: sun.shadow_enabled = true
				for i in old.size():
					z[1][i].visible = old[i][0]; z[1][i].cast_shadow = old[i][1]
		var im: Image = vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(W, W * im.get_height() / im.get_width(), Image.INTERPOLATE_LANCZOS)
		shots.append(im)
	var cols := int(C.opt("cols", "2"))
	var h: int = shots[0].get_height()
	var all := Image.create(W * cols, h * ((shots.size() + cols - 1) / cols), false, Image.FORMAT_RGB8)
	for i in shots.size():
		all.blit_rect(shots[i], Rect2i(0, 0, W, h), Vector2i((i % cols) * W, (i / cols) * h))
	all.save_png("user://views_%s.png" % C.opt("name", "a"))


## who turns up where, and nobody wild in the streets. Bears bite, horses bolt
func _herds() -> void:
	G.sandbox = true
	G.god = true
	var P = G.player
	for b in G.terrain.BIO:
		var q: Vector2 = G.terrain.BIO[b]
		P.global_position = G.terrain.at(Vector3(q.x, 0, q.y))
		var got := {}
		for i in 220:
			G.life._herd(false)
			for c in G.creatures.duplicate():
				if c.team == 2 and c.d.has("wild"):
					got[c.kind] = got.get(c.kind, 0) + 1
					G.creatures.erase(c)
					c.queue_free()
			if i % 40 == 0:
				await G.wait(.02)
		print("rooms herds %s: %s" % [b, got])
	P.global_position = G.terrain.at(G.world.city)
	var bad := 0
	for i in 300:
		G.life._herd(true)
	for c in G.creatures:
		if c.team == 2 and c.d.has("wild") and G.life.in_town(c.home) and c.pen == 0:
			bad += 1
	print("rooms herds: wild ones in the streets: %d" % bad)
	M.clear_mobs()
	G.god = false
	P.global_position = G.terrain.at(Vector3(-30, 0, 20))
	for k in ["bear", "elephant"]:
		P.hp = G.max_hp()
		P.dead = false
		P.global_position = G.terrain.at(Vector3(-30, 0, 20))
		var m = M.spawn(k, G.terrain.at(Vector3(-24, 0, 20)), {"team": 2})
		m.take(3, "fire", "", Vector3.ZERO, 1)
		var h0: float = P.hp
		var t := 0.0
		while t < 8.0 and P.hp >= h0:
			await G.wait(.1)
			t += .1
		print("rooms herds: an angry %s takes %.0f of %.0f after %.1f s" % [k, h0 - P.hp, h0, t])
		m.queue_free()
		G.creatures.erase(m)
	var hs = M.spawn("horse", G.terrain.at(Vector3(-22, 0, 20)), {"team": 2})
	await G.wait(.5)
	hs.scared = hs.t + 6.0
	var top := 0.0
	for i in 30:
		await G.wait(.1)
		top = maxf(top, Vector2(hs.vel.x, hs.vel.z).length())
	print("rooms herds: a horse bolts at %.1f" % top)


## the festival: every one of them does what it says, and the drum plays what is played on it
func _fest() -> void:
	G.sandbox = true
	G.god = false
	var P = G.player
	var A = G.magic.legs
	var bad := [0]
	var say := func(ok: bool, s: String):
		print("rooms fest %s %s" % ["ok" if ok else "WRONG", s])
		if not ok: bad[0] += 1
	var go := func(id: String, k := "", n := 1, far := 8.0) -> Array:
		M.clear_mobs()
		A._release()
		P.states.clear()
		P.cds.clear()
		P.global_position = G.terrain.at(Vector3(-30, 0, 20))
		P.hp = G.max_hp()
		P.mana = 9999
		var l := []
		for i in (n if k != "" else 0):
			var c = M.spawn(k, G.terrain.at(P.global_position + P.facing().rotated(Vector3.UP, (i - (n - 1) * .5) * .3) * far), {"team": 0})
			c.maxhp = 99999.0
			c.hp = c.maxhp
			c.put("root", 60)
			l.append(c)
		await G.wait(.4)
		G.bar[0] = D.leg_spell(id)
		P.sel = 0
		P.aim = P.mid() + P.facing() * far
		P.try_cast(true)
		return l
	var eye := [null]
	var keep := func(s: float):
		var t := 0.0
		while t < s:
			if eye[0] != null:
				var to_: Vector3 = (eye[0].mid() - P.cam.global_position).normalized()
				P.yaw = atan2(-to_.x, -to_.z)
				P.pitch = asin(to_.y)
			if A.hold.has("id"): A.hold["seen"] = Time.get_ticks_msec()
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		A._release()
	# the drum
	await go.call("drum")
	await G.wait(.3)
	say.call(P.drumming() and not A.kit.is_empty(), "the drum is on")
	var m0: float = P.mana
	P.try_cast(true); await G.wait(.2); P.melee(); await G.wait(.2)
	say.call(A.kit.get("run", 0) == 2 and P.melee_t <= 0, "two buttons, two beats: %s, sword %.1f" % [A.kit.get("run", 0), P.melee_t])
	P.unmake()
	say.call(A.voice == 1, "another sound: %s" % A.VOICE[A.voice][0])
	A.voice = 0
	for i in 120:      # as fast as anybody can
		P.try_cast(true); P.melee()
		await M.get_tree().process_frame
	say.call(A.flown < 100, "a storm of notes: %d in the air" % A.flown)
	P.sel = 1
	await G.wait(.4)
	say.call(A.kit.is_empty() and not P.has_state("drum") and P.beat.is_empty(), "put away with the slot")
	P.sel = 0
	await G.wait(2.5)
	say.call(A.flown <= 0, "and nothing left over: %d" % A.flown)
	# the big one, each size
	for q in [[.1, 0], [1.0, 1], [1.8, 2], [2.8, 3]]:
		var l: Array = await go.call("bigdon", "gloop", 3, 7.0)
		await keep.call(q[0])
		await G.wait(1.0)
		print("rooms fest    front row, size %d: %s" % [q[1], l.map(func(c): return int(c.maxhp - c.hp))])
		say.call(l.all(func(c): return c.hp < c.maxhp) and A.hold.is_empty(), "front row, size %d" % q[1])
	# the ones for everybody
	var pw: float = P.kin.power()
	await go.call("redbeat")
	await G.wait(2.0)
	say.call(P.kin.power() > pw * 1.3, "louder: %.2f to %.2f" % [pw, P.kin.power()])
	await go.call("bluebeat")
	await G.wait(2.0)
	say.call(P.kin.hurt(100, "arcane") < 70, "steady: 100 becomes %.0f" % P.kin.hurt(100, "arcane"))
	await go.call("lullbeat")
	P.hp = G.max_hp() * .2
	await G.wait(3.4)
	say.call(P.hp > G.max_hp() * .75, "slow song: from a fifth to %.0f %%" % (100 * P.hp / G.max_hp()))
	var l: Array = await go.call("halfbeat", "gloop", 3, 12.0)
	await G.wait(4.6)
	say.call(l.all(func(c): return c.st.has("slow")), "half time: %s" % [l.map(func(c): return snappedf(c.st.get("slow", 0.0), .1))])
	l = await go.call("autobeat", "gloop", 1, 12.0)
	await G.wait(6.0)
	print("rooms fest    by itself, six seconds: %d" % (l[0].maxhp - l[0].hp))
	say.call(l[0].hp < l[0].maxhp - 500, "plays itself")
	P.states.erase("autobeat")
	l = await go.call("fever", "gloop", 1, 7.0)
	eye[0] = l[0]
	await keep.call(5.0)
	eye[0] = null
	await G.wait(1.5)
	print("rooms fest    drumroll, five seconds: %d" % (l[0].maxhp - l[0].hp))
	say.call(l[0].hp < l[0].maxhp - 1500 and A.hold.is_empty() and P.beat.is_empty(), "drumroll")
	await G.wait(1.5)
	say.call(A.flown <= 0, "nothing left in the air: %d" % A.flown)
	# a good wall, and dying in the middle of it
	await go.call("bigdon")
	await G.wait(.3)
	P.damage(99999, "arcane")
	await G.wait(.6)
	say.call(P.beat.is_empty() and P.dead, "falling over mid-roll")
	print("rooms fest: %d wrong" % bad[0])


## standing in a ship, standing in a boat, and not swimming through either
func _boats() -> void:
	G.sandbox = true
	G.god = true
	var P = G.player
	for k in ["ship", "boat"]:
		var n := 0
		var ok := 0
		for e in G.world.props:
			if e.k != k or not e.on: continue
			n += 1
			if n > 4: break
			var b := Basis(Vector3.UP, e.ry)
			P.global_position = e.p + b * Vector3(.0 if k == "ship" else .15, 4.6 if k == "ship" else 2.0, 1.4 if k == "ship" else .25) * e.s
			P.vel = Vector3.ZERO
			await G.wait(1.8)
			var at_: Vector3 = (b.inverse() * (P.global_position - e.p)) / e.s
			var side: Vector3 = b * Vector3(1, 0, 0)
			var o: Vector3 = e.p + side * 5.0 * e.s
			P.global_position = Vector3(o.x, maxf(G.terrain.pond(o.x, o.z, 0) - .5, G.terrain.h(o.x, o.z) + .05), o.z)
			var t := 0.0
			while t < 1.6:
				P.vel = -side * 5.0
				await M.get_tree().physics_frame
				t += 1.0 / 60
			var x: float = (b.inverse() * (P.global_position - e.p)).x / e.s
			var good: bool = at_.y > (2.2 if k == "ship" else .08) and at_.y < (3.6 if k == "ship" else 1.2) and x > (.9 if k == "ship" else .3)
			ok += int(good)
			print("rooms boats %s at %s: stands %.2f above the keel, stopped %.2f from the middle %s" % [k, Vector3i(e.p), at_.y, x, "" if good else "WRONG"])
		print("rooms boats: %s, %d of %d right" % [k, ok, mini(n, 4)])


## the wolf, skimming the ground: one way of moving, not two
func _skim() -> void:
	G.sandbox = true
	G.god = true
	var P = G.player
	P.global_position = G.terrain.at(Vector3(-30, 0, 20))
	P.kin.do_("wolf")
	await G.wait(4.5)
	P.states["fly"] = G.now + 60
	var hi := 0.0
	var flips := 0
	var was: bool = P.air
	for i in 180:
		P.vel = P.facing() * 15.0 + Vector3(0, -1.5, 0)
		await M.get_tree().physics_frame
		hi = maxf(hi, P.kin.lyc.run_)
		if P.air != was:
			flips += 1
			was = P.air
	print("rooms skim: touched the ground %d times; most of it on all fours: %.2f %s" % [flips, hi, "" if hi < .05 else "WRONG"])
	P.states["golden"] = G.now + 20
	await G.wait(1.0)
	print("rooms skim: golden %.2f, aura %s %s" % [P.kin.lyc.gold, P.kin.aura_k, "" if P.kin.lyc.gold > .99 and P.kin.aura_k == "golden" else "WRONG"])
	P.states.erase("golden")
	await G.wait(1.2)
	print("rooms skim: and back %.2f, aura '%s'" % [P.kin.lyc.gold, P.kin.aura_k])
