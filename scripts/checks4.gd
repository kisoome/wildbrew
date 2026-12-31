extends RefCounted
## Checks for the second big update: creatures, bosses, the story of the Last Door, and the new legends.
var C
var M


func go(c, m, part: int) -> void:
	C = c
	M = m
	match part:
		0: await foes()
		1: await bosses(["thornmother", "hoar", "vesper"])
		2: await bosses(["wyrm", "murk", "nocturne"])
		3: await calm()
		4: await story()
		5: await old()
		6: await circles()


func moves_of(k: String) -> Array:
	return {"grub": ["club", "hop", "rock"], "shaman": ["hex", "mend"], "troll": ["log", "sweep", "boulder"], "snapper": ["bite", "spit"], "sprite": ["shards", "nova"], "snail": ["mortar", "nova"], "bat": ["swoop"], "weaver": ["bite", "pounce", "web"], "lurker": ["gulp", "tongue"], "sentry": ["laser", "stamp"], "squire": ["slash", "lunge"], "ram": ["charge"],
		"thornmother": ["lash", "roots", "spores", "petals", "brood", "devour"], "hoar": ["smash", "quake", "icicles", "breath", "berg", "vault"], "murk": ["flop", "tongue", "belch", "croak", "bubbles"], "vesper": ["three", "dive", "spin", "swords"], "nocturne": ["fan", "stars", "blades", "blink", "wheel", "volley", "eclipse"], "wyrm": []}.get(k, [])


func foes() -> void:
	var P = G.player
	var K: Dictionary = load("res://scripts/creature.gd").K
	for k in K:
		if not K[k].has("x") or K[k].has("big"):
			continue
		C.wipe(M)
		P.global_position = G.terrain.at(Vector3(1, 0, 6))
		var tame: bool = K[k].has("wild") and k != "ram"
		var c = M.spawn(k, G.terrain.at(P.global_position + Vector3(0, 0, -5)), {"team": 2 if tame else 0})
		await G.wait(.5)
		C.ok(is_instance_valid(c) and c.global_position.is_finite(), k + " stands")
		if not tame:
			G.god = false
			G.rules.hurt = true
			var hurt := false
			for m in moves_of(k):
				for go_ in 3:
					P.hp = G.max_hp()
					P.dead = false
					P.ghost_t = 0
					if m not in ["bite", "club", "slash", "stamp", "log", "sweep", "gulp", "nova"]:
						c.global_position = G.terrain.at(P.global_position + Vector3(0, 0, -6))
					else:
						c.global_position = G.terrain.at(P.global_position + Vector3(0, 0, -1.6 - c.rad))
					c.rotation.y = 0
					c.tgt = P
					c._start(m, P.global_position)
					await G.wait(c.MOVES[m][0] + c.MOVES[m][1] + .7)
					if P.hp < G.max_hp() - .5:
						hurt = true
						break
			if k == "shark":
				for i in 20:
					P.hp = G.max_hp()
					c.tgt = P; c.cd = 0; c.home = c.global_position
					c._shark(.02, 1.0, false)
					c.air = true
					c.global_position = P.global_position + Vector3(.3, .5, .3)
					c.bit = 0
					c._shark(.02, 1.0, false)
					hurt = hurt or P.hp < G.max_hp()
			C.ok(hurt, k + " can hurt you")
		for st in ["burn", "wet", "chill", "frozen", "shock", "root", "dazzle", "dance", "gold", "bubble", "float", "shrink"]:
			c.put(st, .2)
			await G.wait(.03)
		c.poly(.3)
		await G.wait(.5)
		if not is_instance_valid(c) or c.dead:
			continue
		c.hp = 1
		c.damage(1e7, "wind")
		C.ok(c.dead, k + " dies")
		await G.wait(.1)


func bosses(l: Array) -> void:
	var P = G.player
	for k in l:
		C.wipe(M)
		G.rules.hurt = true
		P.global_position = G.terrain.at(Vector3(-60, 0, -14))
		var c = M.spawn(k, G.terrain.at(P.global_position + Vector3(0, 0, -30)), {"boss": true, "asleep": true})
		var h0: float = G.terrain.h(P.global_position.x, P.global_position.z)
		await G.wait(.4)
		C.ok(c.asleep, k + " sleeps")
		P.global_position = G.terrain.at(P.global_position + Vector3(0, 0, -16))
		await G.wait(2.6)
		C.ok(not c.asleep, k + " wakes when you come close")
		var least: float = G.max_hp()
		var used := {}
		for s in 3:
			c.stage = s
			for m in moves_of(k):
				P.hp = G.max_hp(); P.dead = false; P.ghost_t = 0; P.vel = Vector3.ZERO
				c.tgt = P
				if c.rooted() or m in ["smash", "three", "spin", "devour", "lash", "tongue"]:
					P.global_position = G.terrain.at(c.global_position + c.fwd() * (c.rad + 3.0))
				c._start(m, P.global_position)
				used[m] = true
				var w: float = c.MOVES[m][0] + c.MOVES[m][1] * .7
				for i in 6:
					await G.wait(w / 6)
					least = minf(least, P.hp)
				if s < 2 and m in ["volley", "wheel"]: break
		if k == "wyrm":
			var was := {}
			for i in 90:
				P.hp = G.max_hp(); P.dead = false; P.ghost_t = 0
				c.stage = 2
				await G.wait(.25)
				was[c.wst] = true
				least = minf(least, P.hp)
			C.ok(was.size() >= 3, "the wyrm comes up in different ways: %s" % str(was.keys()))
			C.ok(c.segs.size() == 13 and c.segs[5].global_position.is_finite(), "it has a body")
		C.ok(least < G.max_hp(), k + " is dangerous")
		C.ok(c.global_position.is_finite() and c.global_position.distance_to(P.global_position) < 160, k + " stays in reach (%d m)" % int(c.global_position.distance_to(P.global_position)))
		P.hp = G.max_hp(); P.dead = false
		c.ghost = false
		c.stage = 0
		c.hp = c.maxhp * .7
		c.take(c.maxhp * .1, "", "", Vector3.ZERO, G.net.me)
		C.ok(c.stage >= 1 and c.mv == "rage", k + " changes when hurt")
		await G.wait(1)
		c.take(1e8, "fire", "", Vector3.ZERO, G.net.me)
		C.ok(c.dead, k + " falls")
		await G.wait(.8)


## nothing appears on top of you, and a cleared place stays clear
func calm() -> void:
	var P = G.player
	G.sandbox = false
	G.rules.mobs = true
	G.rules.hurt = false
	C.wipe(M)
	P.global_position = G.terrain.at(Vector3(-150, 0, -120))
	var near := 999.0
	var seen := {}
	for i in 220:
		M.spawn_t = 0
		var had: Array = G.creatures.duplicate()
		M._director(.02)
		for c in G.creatures:
			if not c in had and c.team == 0 and c.guard == null and not c.keep:   # (guards wait at their hearts and camps, and we jump about)
				near = minf(near, c.global_position.distance_to(P.global_position))
				seen[c.kind] = true
		if i % 20 == 0:
			for c in G.creatures.duplicate():
				if c.team == 0:
					G.creatures.erase(c); c.queue_free()
			P.yaw = randf() * TAU
			P.global_position = G.terrain.at(P.global_position + G.disc(120).limit_length(150))
			await M.get_tree().process_frame
	var cp: Dictionary = G.world.camps[0]   # morning comes while you are standing in the camp you cleared
	C.wipe(M)
	G.life.camp_up.clear()
	cp.day = G.day - 1 if G.day > 0 else 99
	P.global_position = G.terrain.at(cp.p + Vector3(4, 0, 0))
	G.life._camps()
	C.ok(not G.life.camp_up.has(0), "a cleared camp does not fill up around you")
	P.global_position = G.terrain.at(cp.p + Vector3(56, 0, 0))
	G.life._camps()
	C.ok(G.life.camp_up.has(0), "but it does once you have been away")
	G.life.camp_up.clear()
	C.ok(near > 50, "nothing appears within 50 m (closest %d m; %s)" % [int(near), str(seen.keys())])
	C.wipe(M)
	M.calm.clear()
	for i in 12:
		M.calmed(P.global_position + Vector3(cos(i * .52), 0, sin(i * .52)) * 80)
	var n := 0
	for i in 60:
		M.spawn_t = 0
		var had: int = G.creatures.filter(func(c): return c.team == 0).size()
		M._director(.02)
		n += G.creatures.filter(func(c): return c.team == 0).size() - had
	C.ok(n == 0, "a cleared place stays quiet (%d came)" % n)


## the four seals, the door, the end, and the people on the road
func story() -> void:
	var P = G.player
	var S = M.saga
	M.begin("new")
	await G.wait(.3)
	G.rules.hurt = false
	G.rules.mobs = true
	M.spawn_t = 9e9
	for n in G.life.PLACES:
		C.ok(G.world.spots.has(n), "place exists: " + n)
	for id in G.life.FOLK:
		C.ok(G.life.folk.has(id), id + " lives somewhere")
		if G.life.folk.has(id):
			var c = G.life.folk[id]
			C.ok(c.post.y > .2 and G.world.push_out(c.post, .4).distance_to(c.post) < .3, id + " has room to stand (%s)" % str(c.post.snappedf(1)))
		for q in G.life.ASK.get(id, []):
			C.ok(q.kind in ["reach", "boss", "gather", "catch", "slay", "brew", "element", "wake", "friend", "cleanse", "camp", "seal"], q.id + " can be done")
			if q.kind == "gather" or q.kind == "slay" or q.kind == "catch" or q.kind == "boss":
				C.ok(D.ING.has(q.what) or load("res://scripts/creature.gd").K.has(q.what), q.id + " asks for a real thing")
			for i in q.get("gives", "").split(" ", false):
				C.ok(D.ING.has(i), q.id + " gives " + i)
			if q.has("hint_id"):
				C.ok(D.LEG.has(q.hint_id), q.id + " hints at " + q.hint_id)
			if q.has("at"):
				C.ok(q.at == "volcano" or G.world.spots.has(q.at), q.id + " points somewhere")
	for q in G.life.ASK.moss:
		if q.id < "m6":
			G.done[q.id] = true
	G.life.accept("moss")
	C.ok(G.life.active("m6") != null, "Elder Moss asks for the seals")
	C.ok(G.life.spot_of(G.life.active("m6")) != null, "the seals can be tracked")
	C.ok(S.count() == 0 and S.door_text().contains("Listen"), "the door is shut")
	S.knock()
	var n := 0
	for k in ["thornmother", "hoar", "wyrm", "murk", "vesper"]:
		var at_: Vector3 = S.lair(k)
		C.ok(at_.y > -.8 and G.terrain.normal(at_.x, at_.z).y > .8, "%s lies on flat ground (%.1f, %.2f)" % [k, at_.y, G.terrain.normal(at_.x, at_.z).y])
		P.global_position = G.terrain.at(at_ + Vector3(60, 0, 0))
		S.slow_t = 0
		S.tick(.1)
		C.ok(S.up.has(k), k + " is home")
		if not S.up.has(k):
			continue
		var c = S.up[k]
		await G.wait(.3)
		C.ok(c.asleep, k + " is asleep")
		P.global_position = G.terrain.at(at_ + Vector3(400 if at_.x < 0 else -400, 0, 0))
		S.slow_t = 0
		S.tick(.1)
		C.ok(not S.up.has(k), k + " is put away when you leave")
		P.global_position = G.terrain.at(at_ + Vector3(60, 0, 0))
		S.slow_t = 0
		S.tick(.1)
		c = S.up[k]
		c.asleep = false
		c.take(1e8, "fire", "", Vector3.ZERO, G.net.me)
		n += 1 if k != "vesper" else 0
		C.ok(S.count() == n, "%d seals are broken" % n)
		await G.wait(.2)
		S.slow_t = 0
		S.tick(.1)
		C.ok(not S.up.has(k), k + " stays gone")
		M.travel({"thornmother": "elderstone", "hoar": "observatory", "wyrm": "colossus", "murk": "sunkenhall", "vesper": "arena"}[k])
		await G.wait(.25)
		C.ok(P.global_position.distance_to(at_) > 24, "travelling there does not land on it (%d m)" % int(P.global_position.distance_to(at_)))
	C.ok(G.done.has("m6"), "breaking all four finishes the quest")
	G.life.accept("moss")
	G.day += 3
	P.global_position = G.terrain.at(S.lair("murk") + Vector3(60, 0, 0))
	S.slow_t = 0
	S.tick(.1)
	C.ok(S.up.has("murk"), "a rematch after a few days")
	G.save()
	G.seals = {}
	C.ok(G.load_save() and G.seals.size() == 5, "the seals are remembered")
	S.begin()
	C.ok(S.count() == 4 and S.lamps[0].visible, "and the lamps are lit")
	G.life.begin()
	M.clear_mobs()
	S.up.clear()
	P.global_position = G.terrain.at(S.door_at() + Vector3(0, 0, 8))
	await G.wait(.2)
	var u: Array = M._near_use()
	C.ok(u.size() > 0 and u[0] == "door", "you can open the door")
	M.use()
	await G.wait(5.6)
	C.ok(S.master != null and not S.master.asleep, "the Headmaster comes out")
	C.ok(S.gate.visible, "the door stands open")
	if S.master != null:
		P.global_position = G.terrain.at(S.door_at() + Vector3(0, 0, 400))
		S.slow_t = 0
		S.tick(.1)
		C.ok(S.master == null and S.gate_goal == 0, "he goes back in if you leave")
		P.global_position = G.terrain.at(S.door_at() + Vector3(0, 0, 8))
		S.open()
		await G.wait(5.0)
		S.master.take(1e9, "light", "", Vector3.ZERO, G.net.me)
		await G.wait(8.8)
		C.ok(G.seals.has("nocturne") and G.hints.has("supernova"), "beating him ends the story")
		C.ok(G.ui.open == "ending", "a letter arrives (%s)" % G.ui.open)
		C.ok(G.done.has("m7"), "the last quest is done")
		G.ui.close()
	for id in S.sellers:         # the fights above cleared everybody away
		if not S.men.has(id) or not is_instance_valid(S.men[id]):
			S.hire(id)
	# the road
	for id in ["joss", "quill"]:
		var e: Dictionary = S.sellers[id]
		var worst := 0.0
		var deep := 9e9
		var flat := 1.0
		var last: Vector2 = S._along(e, 0)[0]
		for i in 400:
			var q: Vector2 = S._along(e, i * e.loop / 400.0)[0]
			deep = minf(deep, S._road(q).y)
			var nn: float = G.terrain.normal(q.x, q.y).y
			flat = minf(flat, nn)
			if nn < .72: print("steep ", id, " ", q.round(), " ", snappedf(nn, .01))
			worst = maxf(worst, q.distance_to(last))
			last = q
		C.ok(e.spd < 4.5 and worst < e.loop / 400.0 * e.spd * 1.1, "%s walks the whole way (%.1f m/s, lowest %.1f, steepest %.2f)" % [id, e.spd, deep, flat])
		C.ok(flat > .6, id + " never climbs a wall (%.2f)" % flat)
		for z in e.tt:
			if z[2] == z[3]:
				var p := G.terrain.at(Vector3(z[2].x, 0, z[2].y)) as Vector3
				C.ok(p.y > .4 and G.world.push_out(p, 1.6).distance_to(p) < .4, "%s has room to stop at %d, %d" % [id, int(p.x), int(p.z)])
		var rest: Array = e.tt.filter(func(q): return q[2] == q[3])[0]
		var a: Vector2 = rest[2]
		G.day_t = fposmod((rest[0] + rest[1]) * .5 / 720.0, 1.0)
		G.day = 6
		while fposmod(S.moment() * 720.0, e.loop) < rest[0] or fposmod(S.moment() * 720.0, e.loop) > rest[1]:
			G.day += 1
			if G.day > 40:
				break
		P.global_position = G.terrain.at(Vector3(a.x + 9, 0, a.y + 9))
		await G.wait(.6)
		P.global_position = G.terrain.at(e.fig.global_position + Vector3(1.5, 0, 1.5))
		await G.wait(.3)
		print("stall gone ", G.life.gone, " men ", S.men.keys(), " all ", G.creatures.size())
		print("stall ", id, " at ", e.fig.global_position, " me ", P.global_position, " here ", S.here(id), " shown ", e.fig.visible, " down ", e.down, " man ", S.men[id].global_position if S.men.has(id) and is_instance_valid(S.men[id]) else null, " t ", fposmod(S.moment() * 720.0, e.loop), " of ", e.loop, " stop ", e.tt[0])
		C.ok(S.seller(P.global_position) == id, id + " is open for business")
	G.day_t = .5
	for i in S.PORTS.size():
		G.day = i + 1
		await M.get_tree().process_frame
		var p: Vector3 = S.sellers.pomme.legs[i][0]
		C.ok(p.y > .5 and G.world.push_out(p, 2.0).distance_to(p) < .6, "the balloon can land at %s" % str(S.PORTS[i]))
	G.day_t = .95
	await G.wait(.2)
	C.ok(S.sellers.hush.fig.visible, "Hush comes out at night")
	G.gold = 5000
	for id in S.SELLER:
		for k in ["embercap", "dewbell", "sunpetal"]:
			G.bag[k] = 9
		G.ui.vendor = id
		G.ui.show_panel("stall")
		await G.wait(.1)
		var gold0: int = G.gold
		var bs: Array = G.ui.panel.find_children("*", "Button", true, false)
		C.ok(bs.size() > 3, id + " has things to sell (%d)" % bs.size())
		for i in range(1, bs.size()):
			G.ui.vendor = id
			G.ui.show_panel("stall")
			var l: Array = G.ui.panel.find_children("*", "Button", true, false)
			if i < l.size():
				l[i].pressed.emit()
		await G.wait(.3)
		C.ok(G.gold != gold0, id + " takes money (%d)" % (G.gold - gold0))
		G.ui.close()
	G.ui.show_panel("map")
	await G.wait(.1)
	G.ui.close()


# ------------------------------------------------------------ pictures
## beasts=name:kind[:move[:when[:distance[:x:z]]]]
func beasts(c_, m_, q: String) -> void:
	C = c_
	M = m_
	var P = G.player
	var KK: Dictionary = load("res://scripts/creature.gd").K
	for e in q.split(","):
		var w := e.split(":")
		var k := w[1]
		var x := float(w[5]) if w.size() > 6 else -8.0
		var z := float(w[6]) if w.size() > 6 else -8.0
		C.wipe(M)
		await C.view(M, Vector3(x, 0, z), .9, -.04)
		var big: bool = KK[k].has("big")
		var dist := float(w[4]) if w.size() > 4 else (15.0 if big else 4.5)
		var c = M.spawn(k, G.terrain.at(P.global_position + P.facing() * dist), {"boss": big, "team": 0})
		c.tgt = P
		c.think = 99
		c.cd = 99
		c.rotation.y = P.yaw + (.35 if not big else .1)
		P.mdl.visible = false
		M.photo = true
		var f: Vector3 = P.facing()
		P.cam.global_position = G.terrain.surf(P.global_position) + Vector3(0, 1.3 + c.hgt * .5, 0) + f.cross(Vector3.UP) * dist * .25
		P.cam.look_at(c.global_position + Vector3(0, c.hgt * (1.0 if not c.d.has("fly") else 1.0), 0))
		P.cam.fov = 55
		if k == "wyrm":
			c.cd = 0
			c.think = 0
			await G.wait(float(w[3]) if w.size() > 3 else 5.0)
			P.cam.look_at(c.global_position)
		else:
			await G.wait(.7)
			if w.size() > 2 and w[2] != "":
				c._start(w[2], P.global_position)
			await G.wait(float(w[3]) if w.size() > 3 else .5)
		if c.bar: c.bar.visible = false
		await C.snap(M, w[0])
		M.photo = false
		P.mdl.visible = true

## road=name:who[:day time]   a merchant, the whale, the door ("door:3" = with three lamps, "gate" = open), or a panel ("ui:map")
func road(c_, m_, q: String) -> void:
	C = c_
	M = m_
	var P = G.player
	var S = M.saga
	for e in q.split(","):
		var w := e.split(":")
		var P0: Vector3 = P.global_position
		if w[1] in ["joss", "quill"]:
			var z: Dictionary = S.sellers[w[1]]
			var t := float(w[2]) if w.size() > 2 else 60.0
			var best := 0
			for i in 4000:
				if absf(fposmod(i * .25 * 720.0, z.loop) - t) < 91 and fmod(i * .25, 1.0) == .5:
					best = i
					break
			var m := best * .25 + (t - fposmod(best * .25 * 720.0, z.loop)) / 720.0
			G.day = int(m)
			G.day_t = fmod(m, 1.0)
			var a: Vector2 = S._along(z, S.moment() * 720.0)[0]
			var b: Vector2 = S._behind(z, S.moment() * 720.0, 9.0)
			var d := Vector3(a.x - b.x, 0, a.y - b.y).normalized()
			await C.view(M, Vector3(a.x, 0, a.y) + d.rotated(Vector3.UP, -.7) * 9.5, atan2(d.x, d.z) - .55, .0)
			await G.wait(.8)
		elif w[1] in ["pomme", "whale", "quillup", "jossup"]:   # the camera goes to them
			G.day = int(float(w[2])); G.day_t = fmod(float(w[2]), 1.0)
			M.sky.night_until = 0.0
			if w[1] in ["quillup", "jossup"]:   # the same bend of the road, but in daylight
				var sl: Dictionary = S.sellers[w[1].trim_suffix("up")]
				var want: Vector2 = S._along(sl, float(w[2]))[0]
				var best := 9e9
				var md := 1.4
				for z in 6000:
					var x := 1.3 + z * .01
					if fmod(x, 1.0) > .32 and fmod(x, 1.0) < .66:
						var dd: float = S._along(sl, x * 720.0)[0].distance_to(want)
						if dd < best - .5:
							best = dd
							md = x
				G.day = int(md); G.day_t = fmod(md, 1.0)
				var at2: Vector2 = S._along(sl, md * 720.0)[0]
				P.global_position = G.terrain.at(Vector3(at2.x + 9, 0, at2.y + 9))
				await G.wait(1.0)
			await M.get_tree().process_frame
			await M.get_tree().process_frame
			var o: Node3D = S.whale if w[1] == "whale" else S.sellers[w[1].trim_suffix("up")].bits[-1 if w[1] == "jossup" else 0]
			var h := 0.0 if w[1] == "whale" else (8.0 if w[1] == "pomme" else 3.0)
			P.global_position = G.terrain.at(o.global_position + Vector3(20, 0, 20))
			await G.wait(1.2)
			M.photo = true
			P.mdl.visible = false
			var k := 62.0 if w[1] == "whale" else (24.0 if w[1] == "pomme" else 13.0)
			var eye: Vector3 = o.global_position + Vector3(k * .8, h * .5 + k * (-.25 if w[1] == "whale" else .06), k * .6)
			eye.y = maxf(eye.y, G.terrain.h(eye.x, eye.z) + 1.6)
			P.cam.global_position = eye
			P.cam.look_at(o.global_position + Vector3(0, h * .8, 0))
			P.cam.fov = 58
			await M.get_tree().process_frame
			await M.get_tree().process_frame
			P.cam.global_position = eye
			P.cam.look_at(o.global_position + Vector3(0, h * .8, 0))
			await C.snap(M, w[0])
			M.photo = false
			P.mdl.visible = true
			continue
		elif w[1] == "hush":
			G.day_t = .93
			await G.wait(.5)
			await C.view(M, S.where("hush") + Vector3(1, 0, 7.5), 0.05, -.05)
			await G.wait(.5)
		elif w[1] in ["door", "gate"]:
			G.sandbox = false
			S.lit = {}
			for i in int(w[2]):
				S.lit[S.FOUR[i]] = true
			S._show_lights()
			if w[1] == "gate":
				S.gate_goal = 1.0
			await C.view(M, S.door_at() + Vector3(0, 0, 27), 0.0, .12)
			await G.wait(3.0)
			if w[1] == "gate":
				S.gate_goal = 0.0
			G.sandbox = true
		elif w[1] == "ui":
			G.sandbox = false
			G.gold = 640
			for i in ["embercap", "dewbell", "sunpetal", "oldbone", "starshard"]:
				G.bag[i] = 5
			G.ui.vendor = w[3] if w.size() > 3 else "joss"
			if w[2] == "book" and w.size() > 3:
				G.ui.book_tab = w[3].replace("_", " ")
			S.lit = {"hoar": true, "murk": true}
			G.ui.show_panel(w[2])
			await G.wait(.5)
			await C.snap(M, w[0])
			G.ui.close()
			G.sandbox = true
			continue
		await C.snap(M, w[0])


## poses=name:kind:when   the wizard from in front, mid gesture ("jump" and "run" too)
func poses(c_, m_, q: String) -> void:
	C = c_
	M = m_
	var P = G.player
	for e in q.split(","):
		var w := e.split(":")
		C.wipe(M)
		await C.view(M, Vector3(-8, 0, -8), .9, -.04)
		M.photo = true
		var f: Vector3 = P.facing()
		P.mdl.rotation.y = P.yaw + PI
		P.aim = P.mid() + f * 20
		var eye: Vector3 = P.global_position + f * 2.6 + f.cross(Vector3.UP) * 2.2 + Vector3(0, 1.7, 0)
		P.cam.global_position = eye
		P.cam.look_at(P.global_position + Vector3(0, 1.0, 0))
		P.cam.fov = 58
		if w[1] == "jump":
			P.jump()
			await G.wait(.35)
			P.jumps = 1
			P.jump()
		elif w[1] == "melee":
			P.melee()
		elif w[1] == "fidget":
			P.still = 12.8
		else:
			P.cast_k = w[1]
			P.cast_n = .56
			P.cast_t = .56
		await G.wait(float(w[2]))
		if w[1] == "jump":
			P.cam.look_at(P.global_position + Vector3(0, 1.0, 0))
		await C.snap(M, w[0])
		M.photo = false
		await G.wait(.8)


## an adventure saved by an older version: "part=live5 save=<a copy of the file>"
func old() -> void:
	var src: String = C.opt("save", "")
	C.ok(src != "", "a file to try was given")
	if src == "":
		return
	var raw := FileAccess.get_file_as_string(src)
	var d: Dictionary = JSON.parse_string(raw)
	G.sandbox = false
	var f := FileAccess.open(G.path(), FileAccess.WRITE)
	f.store_string(raw)
	f.close()
	M.begin("load")
	await G.wait(3.0)
	C.ok(M.playing, "it starts")
	C.ok(G.level == int(d.level) and G.gold == int(d.gold) and G.book.size() == d.book.size(), "level %d, gold %d, %d spells kept (was %d, %d, %d)" % [G.level, G.gold, G.book.size(), int(d.level), int(d.gold), d.book.size()])
	C.ok(G.bag.size() == d.bag.size() and G.hearts.size() == d.hearts.size() and G.places.size() >= d.places.size() and G.known.size() >= d.known.size(), "bag, hearts, places and recipes kept")
	C.ok(M.saga.count() == 0 and G.seals.is_empty(), "no seals yet, and the goal is on the screen: " + M.goal_text())
	for p in ["map", "book", "cauldron", "shop"]:
		G.ui.show_panel(p)
		await G.wait(.3)
	G.ui.close()
	G.save()
	C.ok(G.load_save() and G.level == int(d.level) and G.quests.size() >= d.quests.size(), "and it can be saved and loaded again")


## how far from upright the body is, in degrees
func _tilt() -> float:
	var P = G.player
	return rad_to_deg(P.sk.get_bone_global_pose(P.bi.hips).basis.y.angle_to(Vector3.UP))


## round and round, both ways, walking and sprinting: a wizard leans a little and never falls over
func circles() -> void:
	var P = G.player
	G.sandbox = true
	C.wipe(M)
	G.rules.mobs = false
	P.set_process(false)
	P.set_physics_process(false)
	for fps in [30, 60, 144, 240]:   # it must look the same on every screen
		for w in [4.0, -8.0, 12.0]:
			var top := 0.0
			var dt = 1.0 / fps
			for i in fps * 4:
				var an: float = w * i * dt
				P.vel = Vector3(sin(an), 0, cos(an)) * 5.8
				P.t += dt
				P._pose(dt, 5.8, false, false)
				if i > fps:
					top = maxf(top, _tilt())
			print("circle ", w, " at ", fps, " fps: ", top)
			C.ok(top < 32.0, "%d fps, round at %.0f: leans %d degrees at most" % [fps, w, int(top)])
	P.vel = Vector3.ZERO
	P.set_process(true)
	P.set_physics_process(true)
	for w in [[6.0, 0.0], [-6.0, 0.0], [10.0, 0.0], [14.0, 0.0], [8.0, 1.0]]:   # with the keys: the way ahead goes round, the camera stays
		P.global_position = G.terrain.at(Vector3(20, 0, -20))
		var most := 0.0
		var s0: float = P.t
		var fr := 0
		while P.t - s0 < 4.0:
			var an: float = w[0] * (P.t - s0)
			if w[1] > 0:   # eight directions, as keys have
				an = snappedf(an, PI / 4)
			M.auto_in = Vector2(sin(an), -cos(an))
			await M.get_tree().process_frame
			fr += 1
			most = maxf(most, _tilt())
		M.auto_in = Vector2.ZERO
		C.ok(most < 32.0, "keys round at %.0f: leans %d degrees at most" % [w[0], int(most)])
		print("circle by keys ", w, ": ", most, " frames ", fr)
		await G.wait(.8)
		C.ok(_tilt() < 8.0, "and stands up straight afterwards (%d)" % int(_tilt()))
	for turn in [2.0, -2.0, 4.5, -4.5, 8.0]:
		P.global_position = G.terrain.at(Vector3(20, 0, -20))
		M.auto_in = Vector2(0, -1)
		var worst := 0.0
		var t0: float = P.t
		while P.t - t0 < 4.0:
			P.yaw += turn * M.get_process_delta_time()
			await M.get_tree().process_frame
			worst = maxf(worst, _tilt())
		M.auto_in = Vector2.ZERO
		C.ok(worst < 32.0, "circling at %.1f: leans %d degrees at most" % [turn, int(worst)])
		print("circle ", turn, ": ", worst)
		await G.wait(1.0)
		C.ok(_tilt() < 8.0, "and stands up straight afterwards (%d)" % int(_tilt()))
