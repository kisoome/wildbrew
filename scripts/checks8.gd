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

