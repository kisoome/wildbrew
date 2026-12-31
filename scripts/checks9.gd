extends RefCounted
## One film strip of anything: "--shot only=rooms rooms=film spell=golden hold=2 at=1,2,3 from=side dist=4 ..."
## do: what else happens (see _do), run by name before the camera starts
var C
var M
var B
var O := {}


var job := {}


func _o(k: String, d := "") -> String:
	return job.get(k, d)


## jobs=file: a film on every line
func go(b) -> void:
	B = b
	C = b.C
	M = b.M
	for l in FileAccess.get_file_as_string(C.opt("jobs")).split("\n", false):
		job = {}
		for q in l.strip_edges().split(" ", false):
			job[q.get_slice("=", 0)] = q.substr(q.find("=") + 1)
		press = []
		driving += 1
		for k in O:
			if O[k] is Node and is_instance_valid(O[k]):
				O[k].queue_free()
				G.creatures.erase(O[k])
		O = {}
		await _one()


func _one() -> void:
	var P = G.player
	G.sandbox = true
	G.god = true
	G.ui.hud.visible = _o("hud", "0") == "1"
	G.day_t = float(_o("day", ".36"))
	G.look = {"v": 2, "hat": 0, "cape": 0, "held": int(_o("held", "1")), "hair": 29, "top": 8, "pants": 7, "topc": "f4f4f8", "pantsc": "3a4a80", "neck": 1, "race": int(_o("race", "0"))}
	if _o("look", "") == "mine":      # whoever plays here
		G.look = JSON.parse_string(FileAccess.get_file_as_string("user://look.json"))
		job.erase("look")
	for q in _o("look", "").split("+", false):
		var kv: PackedStringArray = q.split(":")
		G.look[kv[0]] = kv[1].to_int() if kv[1].is_valid_int() else kv[1]
	P.restyle()
	var at := Array(_o("when", ".5,1,1.5,2,3").split(",")).map(func(x): return float(x))
	var sides = _o("from", "side").split("+")
	var hold := float(_o("hold", "0"))
	var ids = _o("spell", "").split("+")
	var w := int(_o("w", "480"))
	var h := w * 9 / 16
	var cols := mini(at.size(), 5)
	B._grid(cols, int(ceil(at.size() / float(cols))) * sides.size() * ids.size(), w, h)
	for id in ids:
		for side in sides:
			var pl = _o("pos", "318,-172").split(",")
			await C.view(M, Vector3(float(pl[0]), 0, float(pl[1])), float(_o("yaw", "-.85")), float(_o("pitch", ".02")))
			P.states.clear()
			P.cds.clear()
			await G.wait(.6)
			if _o("do") != "":
				for q in _o("do").split("+"):
					await _do(q)
			var d: Vector3 = P.facing()
			var to_ := _o("to", "40,0").split(",")      # how far ahead and how high they look
			P.aim = P.mid() + d * float(to_[0]) + Vector3(0, float(to_[1]), 0)
			var aim_: Vector3 = P.aim
			var A = G.magic.legs
			if id != "":
				G.bar[0] = D.leg_spell(id)
				P.sel = 0
				P.mana = 9999
				P.try_cast(true)
			var t := 0.0
			var k := 0
			while k < at.size():
				if A.hold.has("id"):
					if t < hold:
						A.hold["seen"] = Time.get_ticks_msec()
					else:
						A._release()
				_each(t)
				if _o("to") != "":
					P.aim = aim_
				if side != "me":
					var s := Vector3(-d.z, 0, d.x)
					var far := float(_o("dist", "3.5"))
					M.photo = true
					var o: Vector3 = {"side": s + d * .5, "front": d + s * .35, "back": -d + s * .25, "top": s * .4 + Vector3(0, 1, 0), "quarter": d * .8 + s * .8, "left": -s + d * .5}[side].normalized()
					var tg: Vector3 = P.mid() + d * float(_o("ahead", "0")) + Vector3(0, float(_o("lift", ".1")), 0)
					if O.has("eye") and is_instance_valid(O.eye):
						tg = O.eye.global_position + Vector3(0, float(_o("lift", ".1")), 0)
					P.cam.global_position = tg + o * far + Vector3(0, .05 + far * float(_o("up", ".06")), 0)
					P.cam.look_at(tg)
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
				if t >= at[k]:
					await B._put(cols, w, h)
					k += 1
			B.at_ = int(ceil(B.at_ / float(cols))) * cols
			M.photo = false
			Engine.time_scale = 1.0
			P.paws = [false, false]
			M.auto_in = Vector2.ZERO
			await G.wait(float(_o("rest", "1.0")))
	B._save("film_" + _o("name", _o("spell", "x").replace("+", "_")))


var press := []      # [from, to, what]


func _each(t: float) -> void:
	var P = G.player
	var on := {}
	for q in press:
		if t >= q[0] and t < q[1]:
			on[q[2]] = true
	P.paws = [on.has("l"), on.has("r")]
	if on.has("go"):
		M.auto_in = Vector2(0, -1)
	elif press.any(func(q): return q[2] == "go"):
		M.auto_in = Vector2.ZERO


## "gold", "gates", "foe:kind:how far", "l:from:to", "r:from:to", "go:from:to", "air:how high"
func _do(q: String) -> void:
	var P = G.player
	var a := q.split(":")
	var d: Vector3 = P.facing()
	match a[0]:
		"gold": P.states["golden"] = G.now + 60; P.states["fly"] = G.now + 60
		"gates":
			P.states["gates"] = G.now + 60
			G.bar[0] = D.leg_spell("gates")
			P.sel = 0
		"foe":
			var c = M.spawn(a[1], G.terrain.at(P.global_position + d * float(a[2])), {"team": 0})
			c.maxhp = 99999.0
			c.hp = c.maxhp
			c.st["frozen"] = 0.0
			O["foe"] = c
		"stuck": O.foe.put("root", 60)
		"l", "r", "go": press.append([float(a[1]), float(a[2]), a[0]])
		"air":
			P.global_position.y += float(a[1])
			P.states["fly"] = G.now + 60
		"speed": P.gold_v = float(a[1])
		"flying": P.states["fly"] = G.now + 60
		"golden": P.states["golden"] = G.now + 60
		"vel": _keep_vel(float(a[1]), float(a[2]))      # how fast ahead, how fast up
		"taps": _taps(a[1], float(a[2]), int(a[3]) if a.size() > 3 else 0)      # d: skin, k: rim, b: both
		"soar": _soar(float(a[1]), float(a[2]), float(a[3]))      # looking how far up, turning how fast, for how long
		"state": P.states[a[1]] = G.now + 60
		"perish": _perish(float(a[1]))
		"armed": P.armed_t = P.t; P.calm_t = 0.0
		"swing": _later(float(a[1]))
		"stroll": await _stroll()
		"clones": await _crowd(a[1])
		"ride": P.steed.call_up(a[1], 150)
		"act": _act_later(a[1], float(a[2]))
		"slow": Engine.time_scale = float(a[1])
		"calm": P.calm_t = 99.0; P.armed_t = -99.0; P.stow = 1.0; P.age_ = 99.0
		"idle":
			P.idle_k = a[1]
			P.idle_c = 0.0
			P.calm_t = 99.0
			P.still = 1.0
		"moon":      # moon:how long:how many
			for i in int(a[2]):
				G.bar[0] = D.leg_spell("moonmake")
				P.sel = 0
				P.mana = 9999
				P.cds.clear()
				P.aim = P.mid() + d * 60
				P.try_cast(true)
				var A = G.magic.legs
				var u := 0.0
				while u < float(a[1]):
					if A.hold.has("id"):
						A.hold["seen"] = Time.get_ticks_msec()
					await M.get_tree().process_frame
					u += M.get_process_delta_time()
				A._release()
				await G.wait(7.0)
		"scan": _scan(P.global_position + d * 60, float(a[1]))
		"wait": await G.wait(float(a[1]))
		"cliff": _cliff(float(a[1]))
		"off": _off(float(a[1]))
		"palm": await _palm()
		"team": await _team(int(a[1]), float(a[2]))
		"blink": await _blink(int(a[1]))
		"bye": await _bye()
		"levels": await _levels()
		"hop": _hop(float(a[1]))
		"face": P.face_y = P.yaw + PI + float(a[1])
		"facing": _facing()
		"twice": await _twice(float(a[1]))


func _soar(up: float, turn: float, secs: float) -> void:
	var P = G.player
	var u := 0.0
	while u < secs:
		await M.get_tree().process_frame
		u += M.get_process_delta_time()
		P.pitch = up
		P.yaw += turn * M.get_process_delta_time()
		M.auto_in = Vector2(0, -1)
	M.auto_in = Vector2.ZERO


var driving := 0
func _keep_vel(v: float, up: float) -> void:
	driving += 1
	var me := driving
	var t := 0.0
	while t < 12.0 and me == driving:
		await M.get_tree().physics_frame
		t += 1.0 / 60
		G.player.vel = G.player.facing() * v + Vector3(0, up, 0)


func _taps(s: String, gap: float, voice: int) -> void:
	await G.wait(.5)
	var A = G.magic.legs
	A.voice = voice
	for q in s:
		if q == "d" or q == "b":
			A.tap(false)
		if q == "k" or q == "b":
			A.tap(true)
		await G.wait(gap)


func _act_later(id: String, s: float) -> void:
	await G.wait(s)
	G.player.kin.do_(id)


## do they come, stay, and let you walk up to them? Prints where the nearest one is, five times a second
func _stroll() -> void:
	var P = G.player
	var c = G.creatures.filter(func(q): return q.kind == "clone")[0]
	for leg in [[0.0, 1.0, "stand"], [1.0, 2.0, "away"], [0.0, 3.0, "stand"], [-1.0, 1.2, "at them"], [0.0, 1.0, "stand"]]:
		var t := 0.0
		var stops := 0
		var was := false
		var line := ""
		var k := 0.0
		while t < leg[1]:
			var d: Vector3 = (P.global_position - c.global_position) * Vector3(1, 0, 1)
			if leg[0] < 0 and d.length() > 1.3 or leg[0] > 0:
				P.global_position += d.normalized() * leg[0] * 6.0 * M.get_process_delta_time()
				P.vel = d.normalized() * leg[0] * 6.0
			else:
				P.vel = Vector3.ZERO
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			k -= M.get_process_delta_time()
			var on: bool = c.vel.length() > .8
			if on != was:
				stops += 1
			was = on
			if k <= 0:
				k = .2
				line += " %.1f" % d.length()
		print("STROLL %s: %s   (starts and stops %d)" % [leg[2], line, stops])


## what a crowd of yourself costs: clones:0-6-20
func _crowd(ns: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var P = G.player
	var H = M.horde
	var have := 0
	RenderingServer.viewport_set_measure_render_time(M.get_viewport().get_viewport_rid(), true)
	var i_ := 1
	for q in _o("bag").split("+", false):
		G.bar[i_] = D.leg_spell(q)
		i_ += 1
	for s in ns.split("-"):
		var worst := 0.0
		var sum := 0
		var from := have
		while have < int(s):
			var u0 := Time.get_ticks_usec()
			for z in mini(8, int(s) - have):
				have += 1
				var a := have * 2.4
				var p: Vector3 = G.terrain.at(P.global_position + Vector3(cos(a), 0, sin(a)) * (1.5 + sqrt(float(have))))
				G.magic.legs._spawn("clone", p, {"team": 1, "life": 900.0, "prop": [G.bar.filter(func(q): return q != null) if job.has("bag") else []]})
				load("res://scripts/double.gd").smoke(p, 1.0)
			var u := Time.get_ticks_usec() - u0
			sum += u
			worst = maxf(worst, u / 1000.0)
			await M.get_tree().process_frame
		if have > from:
			print("CROWD spawned %d: %.2f ms each, worst frame %.1f" % [have - from, sum / 1000.0 / (have - from), worst])
		await G.wait(float(_o("settle", "2.0")))
		if job.has("fight"):
			for i in int(job.fight):
				var c = M.spawn("golem", G.terrain.at(P.global_position + Vector3(12, 0, i * 4)), {"team": 0})
				c.maxhp = 1e7; c.hp = 1e7; c.tgt = P
				G.net.grudges[G.net.me] = [c, G.net.clock]
			await G.wait(3.0)
		var fr := []
		var pr := []
		var gp := []
		var cp := []
		var hz := []
		var t0 := Time.get_ticks_usec()
		var was := t0
		while Time.get_ticks_usec() - t0 < 2500000:
			var h0 := Time.get_ticks_usec()
			H._process(.0001)
			hz.append((Time.get_ticks_usec() - h0) / 1000.0)
			await M.get_tree().process_frame
			var now := Time.get_ticks_usec()
			fr.append((now - was) / 1000.0)
			was = now
			pr.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			gp.append(RenderingServer.viewport_get_measured_render_time_gpu(M.get_viewport().get_viewport_rid()))
			cp.append(RenderingServer.viewport_get_measured_render_time_cpu(M.get_viewport().get_viewport_rid()))
		for l in [fr, pr, gp, cp, hz]:
			l.sort()
		print("CROWD %s: frame best %.1f mid %.1f | graphics best %.1f mid %.1f | draw list %.1f | thinking best %.2f mid %.2f | round %.3f s | real %d draws %d Mtris %.2f" % [s, fr[2], fr[fr.size() / 2], gp[2], gp[gp.size() / 2], cp[cp.size() / 2], hz[2], hz[hz.size() / 2], H.round_, H.real.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	var twice := 0
	var near := []
	for c in H.all:
		if c.whole and c.guise.buf[c.slot * 20 + 10] > 0.0:
			twice += 1
		for e in H.all:
			if e != c and e.nid < c.nid and e.global_position.distance_to(c.global_position) < .45:
				near.append("%d/%d whole %s %s at %.2f" % [c.seat, e.seat, c.whole, e.whole, e.global_position.distance_to(c.global_position)])
	var vis := 0
	for k in H.guises:
		for b in H.guises[k].get_children():
			if b is Node3D and b.visible and "it" in b and (b.it == null or not is_instance_valid(b.it) or b.it.body != b):
				vis += 1
	print("CROWD drawn twice %d, bodies of nobody in sight %d, on one spot %s, rich %.2f" % [twice, vis, near.slice(0, 5), H.rich])
	for k in H.guises:
		print("CROWD look ready ", H.guises[k].ready_, " triangles ", H.guises[k].tris)


func _later(s: float) -> void:
	await G.wait(s)
	G.player.melee()


## ground that looks one way and walks another
func _scan(p: Vector3, r: float) -> void:
	var T = G.terrain
	var bad := {}
	var worst := []
	var n := 0
	var x := -r
	while x < r:
		var z := -r
		while z < r:
			var a := Vector3(p.x + x, 0, p.z + z)
			a.y = T.h(a.x, a.z)
			n += 1
			for q in [Vector3(.4, 0, 0), Vector3(0, 0, .4)]:
				var b: Vector3 = a + q
				var up: float = T.under(b.x, b.z, a.y) - a.y
				if up > 1.3 and T.h(b.x, b.z) - a.y < .8:
					var k := int(floorf(a.y))
					bad[k] = bad.get(k, 0) + 1
					if worst.size() < 5:
						worst.append([a, up, T.h(b.x, b.z), T.caves.hollow(b.x, b.z)])
			z += .7
		x += .7
	print("SCAN %d points, blocked by height %s, such as %s" % [n, bad, worst])
	if worst.size() > 0:
		O["bad"] = worst[0][0]
		var v: Vector3 = worst[0][0]
		var cx := int(roundf(v.x + T.H))
		var cz := int(roundf(v.z + T.H))
		for yy in range(int(v.y) - 4, int(v.y) + 5):
			var l := "y %d:" % yy
			for i in range(-1, 3):
				l += "  %.2f" % T.caves.cv(cx + i, yy, cz)
			print(l)
		var l2 := "rock/h:"
		for i in range(-1, 3):
			l2 += "  %.2f/%.2f" % [T.caves.rock(cx + i, cz), T.hs[cz * T.N + cx + i]]
		print(l2)


## stand in front of the steepest thing around, looking at it
func _cliff(up: float) -> void:
	var P = G.player
	var T = G.terrain
	var best := 0.0
	var at := Vector3.ZERO
	var to := Vector3.ZERO
	for i in 6000:
		var a := i * 2.39996
		var p: Vector3 = Vector3(P.global_position.x, 0, P.global_position.z) + Vector3(cos(a), 0, sin(a)) * sqrt(float(i)) * 3.4
		for k in 4:
			var d := Vector3(cos(k * PI / 2), 0, sin(k * PI / 2))
			var h0: float = T.h(p.x, p.z)
			var q := p + d * up * .35
			var s: float = minf(T.h(q.x, q.z) - h0, up)
			var flat: Vector3 = p - d * 8.0
			if s > best and h0 > 2.0 and absf(T.h(flat.x, flat.z) - h0) < 2.0:
				best = s
				at = p - d * 9.0
				to = d
	print("CLIFF %.1f up within %.1f at %s" % [best, up * .35, at])
	P.global_position = T.at(at)
	P.yaw = atan2(-to.x, -to.z)
	await G.wait(.1)
	var y0: float = P.global_position.y
	for i in 40:
		await G.wait(.25)
		print("CLIMB %.2f s y %.1f lean %.2f wall %s air %s" % [i * .25, P.global_position.y - y0, P.steed.pal.up_.y if P.steed.pal and "up_" in P.steed.pal else 0.0, P.wall_on, P.air])


func _off(s: float) -> void:
	await G.wait(s)
	var P = G.player
	print("OFF from ", P.steed.k, " seat ", P.mdl.global_position.y - P.global_position.y)
	var y: float = G.terrain.walk(P.global_position.x, P.global_position.z, P.global_position.y)
	P.steed.off()
	for i in 14:
		await G.wait(.1)
		print("OFF +%.1f s: %.2f above the ground, hp %.0f" % [i * .1 + .1, P.global_position.y - y, P.hp])


## does a hand on the ground stay there?
func _palm() -> void:
	var P = G.player
	for id in ["ridetoad", "ridesnake", "rideslug"]:
		P.cds.clear()
		G.bar[0] = D.leg_spell(id)
		P.sel = 0
		P.mana = 9999
		P.try_cast(true)
		var A = G.magic.legs
		await G.wait(.3)
		var o: Vector3 = P.global_position
		var u := 0.0
		M.auto_in = Vector2(0, -1)
		while u < 2.0:
			if A.hold.has("id"):
				A.hold["seen"] = Time.get_ticks_msec()
			P.jump()
			await M.get_tree().process_frame
			u += M.get_process_delta_time()
		print("PALM %s moved %.2f while holding" % [id, P.global_position.distance_to(o)])
		M.auto_in = Vector2.ZERO
		A._release()
		await G.wait(1.5)
		print("PALM %s brought %s" % [id, P.steed.k])
		P.steed.off()
		await G.wait(1.5)


## how the ball is held when frames are few, and what becomes of those who helped. team:frames a second:how long
func _team(fps: int, secs: float) -> void:
	var P = G.player
	for i in 2:
		G.magic.legs._spawn("clone", G.terrain.at(P.global_position + Vector3(2, 0, i * 2 - 1)), {"team": 1, "life": 90.0, "prop": [[]]})
	await G.wait(1.0)
	G.bar[0] = D.leg_spell("spiral")
	P.sel = 0
	P.mana = 9999
	P.cds.clear()
	Engine.max_fps = fps
	P.aim = P.mid() + P.facing() * 60
	P.try_cast(true)
	var A = G.magic.legs
	var l: Array = M.horde.all.duplicate()
	var t := 0.0
	var worst := 0.0
	var from: Vector3 = P.global_position
	while t < secs:
		if A.hold.has("id"):
			A.hold["seen"] = Time.get_ticks_msec()
		M.auto_in = Vector2(0, -1)
		await RenderingServer.frame_post_draw
		t += M.get_process_delta_time()
		if t > 1.6:
			for c in l:
				worst = maxf(worst, c.global_position.distance_to(P.global_position))
	var ran: float = P.global_position.distance_to(from)
	A._release()
	M.auto_in = Vector2.ZERO
	var line := ""
	t = 0.0
	while t < 1.8:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		var c = l[0]
		if is_instance_valid(c) and not c.dead:
			line += " %.1f" % c.global_position.distance_to(P.global_position)
	print("TEAM %d fps: ran %.0f m, furthest a helper was from you %.2f m; after letting go:%s; still here %d" % [fps, ran, worst, line, l.filter(func(c): return is_instance_valid(c) and not c.dead).size()])
	Engine.max_fps = 0


## nobody may be missing from the lists for even one frame while more and more are called, then all of them go: blink:how many
func _blink(n: int) -> void:
	var H = M.horde
	var gaps := 0
	var frames := 0
	var spot: Vector3 = G.player.global_position
	for i in n / 6 + 90:
		if i < n / 6:
			for k in 6:
				var a := (i * 6 + k) * 2.4
				G.magic.legs._spawn("clone", G.terrain.at(spot + Vector3(cos(a), 0, sin(a)) * sqrt(float(i * 6 + k))), {"team": 1, "life": 90.0, "prop": [[]]})
		await M.get_tree().process_frame
		frames += 1
		for k in H.guises:
			var g = H.guises[k]
			if not g.ready_:
				continue
			var seen := {}
			for z in 5:
				for j in g.cnt[z]:
					seen[int(g.ib[z][j * 16 + 12])] = true
			for c in H.all:
				if c.guise == g and not c.whole and (not seen.has(c.slot) or g.buf[c.slot * 20 + 10] <= 0.0):
					gaps += 1
	print("BLINK %d called, %d frames, somebody not drawn %d times" % [n, frames, gaps])


## one button and they are gone; and nobody comes back with you from the menu
func _bye() -> void:
	var H = M.horde
	G.bar[0] = D.leg_spell("manyme")
	G.player.sel = 0
	var had: int = H.all.size()
	var yes: bool = H.dismiss(G.net.me)
	await G.wait(1.0)
	print("BYE %d called off (%s): left %d, drawn %d" % [had, yes, H.all.size(), _drawn()])
	for i in 200:
		G.magic.legs._spawn("clone", G.terrain.at(G.player.global_position + Vector3(i % 14, 0, i / 14)), {"team": 1, "life": 90.0, "prop": [[]]})
	await G.wait(1.5)
	had = H.all.size()
	M.to_title()
	await M.get_tree().create_timer(.5).timeout
	print("BYE menu with %d: left %d, drawn %d" % [had, H.all.size(), _drawn()])


func _drawn() -> int:
	var n := 0
	for k in M.horde.guises:
		var g = M.horde.guises[k]
		for i in g.who.size():
			if g.buf[i * 20 + 10] > 0.0:
				n += 1
	return n


## is anybody on the screen twice for even one frame while you walk among them? twice:seconds
func _twice(secs: float) -> void:
	var H = M.horde
	var P = G.player
	var t := 0.0
	var n := {}
	var frames := 0
	var o: Vector3 = P.global_position
	while t < secs:
		P.global_position = G.terrain.at(o + Vector3(sin(t * .8), 0, sin(t * 1.3)) * 5.0)
		await RenderingServer.frame_post_draw
		frames += 1
		t += M.get_process_delta_time()
		for c in H.all:
			var g = c.guise
			if not g.ready_:
				continue
			var k := ""
			if c.whole and g.buf[c.slot * 20 + 10] > 0.0:
				k = "written while whole"
			elif c.whole and g.dirty:
				k = "hidden too late"
			elif c.whole and not c.body.visible:
				k = "body unseen"
			elif c.whole and c.body.mdl.global_position.distance_to(c.global_position) > .6:
				k = "body elsewhere"
			elif not c.whole and g.buf[c.slot * 20 + 10] <= 0.0:
				k = "nowhere"
			if k != "":
				n[k] = n.get(k, 0) + 1
		for i in H.real.size():
			for e in H.all:
				if e != H.real[i] and e.global_position.distance_to(H.real[i].global_position) < .45:
					n["two on one spot"] = n.get("two on one spot", 0) + 1
		for q in H.guises:
			if H.guises[q].who.count(null) != H.guises[q].free_.size():
				n["places lost"] = n.get("places lost", 0) + 1
			for i in H.guises[q].who.size():
				var z = H.guises[q].who[i]
				if z == null and H.guises[q].buf[i * 20 + 10] != 0.0 or z != null and z.slot != i:
					n["empty place drawn"] = n.get("empty place drawn", 0) + 1
			for b in H.guises[q].bodies:
				if b.visible or b.mdl.is_visible_in_tree():
					n["idle body seen"] = n.get("idle body seen", 0) + 1
	print("TWICE %d frames, %d clones, %d looks, %d bodies used: %s" % [frames, H.all.size(), H.guises.size(), H.real.size(), n])


## every way of drawing one of them, side by side: standing in front, running behind
func _levels() -> void:
	var H = M.horde
	var P = G.player
	var g = H._guise(0, P)
	var t0 := Time.get_ticks_msec()
	while not g.ready_ or not g.flat_:
		await M.get_tree().process_frame
	print("LEVELS ready after %d ms, triangles %s, by itself %s" % [Time.get_ticks_msec() - t0, g.tris, g.get("sizes")])
	var f: Vector3 = P.facing()
	var s := Vector3(-f.z, 0, f.x)
	for k in 5:
		for z in 2:
			var i: int = g.free_[g.free_.size() - 1]
			g.free_.resize(g.free_.size() - 1)
			var at: Vector3 = G.terrain.at(P.global_position + s * ((k - 2) * 1.35 + z * .4) - f * (z * 1.6 - 1.2))
			var y := atan2(f.x, f.z) + (.35 if z == 0 else PI + .5)
			g.write(i, 0.0, at, at, 1.0, y, y, 1.0, 0.0, g.clip.idle if z == 0 else g.clip.run, .3, 0.0, -9.0, 0, 0.0, 0.0, -9.0)
			var q := MultiMeshInstance3D.new()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = g.mms[k].multimesh.mesh
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D.IDENTITY)
			mm.set_instance_custom_data(0, Color(i, 0, 0, 0))
			q.multimesh = mm
			q.custom_aabb = AABB(Vector3(-1100, -300, -1100), Vector3(2200, 900, 2200))
			M.add_child(q)
	g.flush(H.clock, 0.0)
	P.global_position -= f * 1.0
	P.mdl.visible = false


func _hop(s: float) -> void:
	await G.wait(s)
	G.player.jump()


## which way the body looks, next to the camera, before and after a change
func _facing() -> void:
	var P = G.player
	for i in 12:
		await G.wait(.3)
		print("FACING %.2f form %s cast %.2f armR %s" % [wrapf(P.mdl.rotation.y - P.yaw - PI, -PI, PI), P.form, P.cast_t, P.sk.get_bone_pose_rotation(P.bi.armR).get_euler().snappedf(.01)])


func _perish(at: float) -> void:
	var o: Vector3 = G.player.global_position
	var e := Node3D.new()
	M.add_child(e)
	e.global_position = o + Vector3(0, G.player.steed.height() * .5 + .5, 0)
	O["eye"] = e
	await G.wait(at)
	print("FILM before %.2f, hp %.0f" % [G.player.steed.share(), G.player.hp])
	G.player.steed.shield(200.0)
	print("FILM after 200: %.2f on '%s'" % [G.player.steed.share(), G.player.steed.k])
	G.player.steed.shield(99999.0)
	if G.player.steed.k == "manda":      # out of its skin first
		print("FILM shed: %.2f" % G.player.steed.share())
		G.player.steed.shield(99999.0)
	print("FILM after the rest: on '%s', at %s, vel %s" % [G.player.steed.k, G.player.global_position - o, G.player.vel])
