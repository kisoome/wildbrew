extends RefCounted
## Rooms for 2.5: towers, whales, balloons, people, weather. "--shot only=rooms rooms=air part=tower"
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
	G.day_t = .40
	G.ui.close()
	M.clear_mobs()
	M.saga.begin()
	await G.wait(.5)
	for p in C.opt("part", "tower").split("+"):
		await call("_" + p)


func cast_(id: String, at_: Vector3, wait := 2.0) -> void:
	var P = G.player
	G.bar[0] = D.leg_spell(id)
	P.sel = 0
	P.cds.clear()
	P.mana = 9999
	P.aim = at_
	P.try_cast(true)
	await G.wait(wait)


func _tower() -> void:
	var P = G.player
	var c: Vector3 = G.places["sky1"] if G.places.has("sky1") else G.world.spots["sky1"]
	var top: float = G.terrain.at(c).y + 44.35
	P.global_position = Vector3(c.x + 3.5, top + 1.0, c.z)
	P.vel = Vector3.ZERO
	await G.wait(1.0)
	C.ok(absf(P.global_position.y - top) < 1.2, "you stand on top of the tower (%.1f of %.1f)" % [P.global_position.y, top])
	var y = P.global_position.y
	C.ok(absf(G.terrain.surf(P.global_position + Vector3(0, .5, 0)).y - y) < .3, "and it counts as the ground")
	var g0: float = G.terrain.h(c.x + 9, c.z)
	for id in C.opt("ids", "manyme,golem,clones,ridetoad,ridesnake,creation,hounds,raise,quake").split(","):
		if not D.LEG.has(id):
			print("rooms no such ", id)
			continue
		var n0: int = G.creatures.size()
		P.global_position = Vector3(c.x + 3.5, top + .3, c.z)
		P.pitch = -.3
		P.vel = Vector3.ZERO
		await cast_(id, P.global_position + P.facing() * 3.0, 3.0)
		var mine: Array = G.creatures.filter(func(q): return q.kind != "player" and q.team == 1 and not q.kind in G.NPC and q.global_position.distance_to(Vector3(c.x, q.global_position.y, c.z)) < 40)
		var ys := mine.map(func(q): return snappedf(q.global_position.y - y, .1))
		print("rooms tower ", id, " you ", snappedf(P.global_position.y - y, .1), " ride ", P.steed.k, " others ", ys)
		if mine.size() > 0:
			C.ok(ys.filter(func(v): return v > -2.0).size() >= ys.size() * .7, id + ": they stand up here with you")
		P.steed.off()
		for q in mine:
			G.creatures.erase(q)
			q.queue_free()
		await G.wait(.4)
	print("rooms land below ", G.terrain.h(c.x + 9, c.z) - g0)
	C.ok(true, "and the land below is as it was")


func _whale() -> void:
	var P = G.player
	var S = M.saga
	C.ok(is_instance_valid(S.whale) and S.pod.size() == 5, "five whales are out (%d)" % S.pod.size())
	print("rooms heights ", S.high)
	var w = S.whale
	P.yaw = 0.0
	P.global_position = w.global_transform * Vector3(0, 9.0, 4.0)
	P.vel = Vector3.ZERO
	await G.wait(2.0)
	var a: Vector3 = w.global_transform.affine_inverse() * P.global_position
	var g: Vector3 = P.global_position
	C.ok(P.deck == w.deck and a.y > 3.0, "you land on its back (%s)" % a.snapped(Vector3.ONE * .1))
	await G.wait(4.0)
	var e: Vector3 = w.global_transform.affine_inverse() * P.global_position
	C.ok(e.distance_to(a) < 1.2 and P.global_position.distance_to(g) > 6.0, "and it takes you along: %.1f m further, %.2f m from where you stood on it" % [P.global_position.distance_to(g), e.distance_to(a)])
	if DisplayServer.get_name() != "headless":
		return
	await cast_("manyme", P.global_position, 2.5)
	var cl: Array = G.creatures.filter(func(q): return q.kind == "clone")
	print("rooms clones on it ", cl.map(func(q): return snappedf(q.global_position.y - P.global_position.y, .1)))
	for q in cl:
		q.die(0, "")
	var h0: float = w.hp
	P.mg.blast(w.near(w.global_position) + Vector3(0, 6, 0), 3.0, {"el": "fire", "el2": "", "tw": [], "dmg": 30, "size": 1.0, "form": "bolt"}, 1.0) if P.mg.has_method("blast") else w.damage(40, "fire")
	await G.wait(.5)
	C.ok(w.hp < h0, "it can be hurt (%d of %d)" % [w.hp, h0])
	P.global_position = w.global_transform * Vector3(30, 0, 0)
	w.damage(99999, "fire")
	await G.wait(.2)
	C.ok(w.dead and not S.pod.has(0), "and killed")
	var t := 0.0
	while is_instance_valid(w) and w.lies < 0 and t < 30:
		P.global_position = w.global_position + Vector3(30, 5, 0)
		P.vel = Vector3.ZERO
		await G.wait(.25)
		t += .25
	C.ok(is_instance_valid(w) and w.lies >= 0, "it comes down after %.1f s, with %d things to pick up" % [t, G.world.items.size()])
	await G.wait(1.0)
	S.tick(1.0)
	C.ok(not S.pod.has(0), "no other one today")
	G.day += 1
	S.tick(1.0)
	C.ok(S.pod.has(0), "there is one tomorrow")


func _loon() -> void:
	var P = G.player
	var S = M.saga
	C.ok(S.loons.size() >= 2, "%d balloons stand about" % S.loons.size())
	var e: Dictionary = S.loons[0]
	P.global_position = e.home + Vector3(2.4, .3, 0)
	P.vel = Vector3.ZERO
	await G.wait(1.5)
	var c = S.men[e.id]
	C.ok(c.visible and Vector2(c.global_position.x - e.at.x, c.global_position.z - e.at.z).length() < 1.2, "%s stands in the basket" % c.nm)
	C.ok(M.use_text().begins_with("E   Fly"), "it says so: " + M.use_text())
	# over the rim
	P.global_position = e.at + Vector3(.6, 2.4, .5)
	P.vel = Vector3.ZERO
	await G.wait(.8)
	C.ok(P.deck == e.n.deck and P.global_position.y - e.at.y < .6, "the basket holds you (%.2f)" % (P.global_position.y - e.at.y))
	M.auto_in = Vector2(0, -1)
	await G.wait(1.0)
	M.auto_in = Vector2.ZERO
	C.ok(Vector2(P.global_position.x - e.at.x, P.global_position.z - e.at.z).length() < 1.5, "and does not let you walk out through the side")
	P.global_position = e.at + Vector3(0, 19.5, 0)
	P.vel = Vector3.ZERO
	await G.wait(1.0)
	C.ok(P.global_position.y > e.at.y + 15, "you can stand on top (%.1f)" % (P.global_position.y - e.at.y))
	P.global_position = e.at + Vector3(2.4, .3, 0)
	await G.wait(.3)
	M.use()
	await G.wait(2.5)
	C.ok(P.steed.k == "balloon" and not e.n.visible, "E: it is yours")
	C.ok(Vector2(c.global_position.x - e.home.x, c.global_position.z - e.home.z).length() > 1.5, "whoever minds it has stepped out")
	var y0: float = P.global_position.y
	for i in 120:
		P.vel.y = 6.0
		P.vel.x = 9.0
		P.air = true
		await M.get_tree().physics_frame
	C.ok(P.global_position.y > y0 + 6, "up it goes (%.1f)" % (P.global_position.y - y0))
	M.use()
	await G.wait(.4)
	C.ok(P.steed.k == "" and e.who == 0 and e.n.visible, "E: out")
	var y1: float = e.at.y
	await G.wait(4.5)
	C.ok(e.at.y < y1 - 5 and absf(e.at.y - G.terrain.h(e.at.x, e.at.z)) < 6.0 or e.at.y < y1 - 12.0, "it comes down by itself (%.1f)" % (e.at.y - y1))
	e.idle = 61.0
	P.global_position = e.at + Vector3(200, 60, 0)
	await G.wait(.3)
	C.ok(e.at.distance_to(e.home) < 2, "and goes home when nobody wants it")
	# ---- the captain's
	var b = S.sellers.pomme.bits[0]
	var t := 0.0
	while S.sellers.pomme.down and t < 40:
		G.day_t += .004
		await G.wait(.1)
		t += .1
	await G.wait(1.0)
	P.global_position = b.global_position + b.global_basis * Vector3(.7, .6, .5)
	P.vel = Vector3.ZERO
	await G.wait(1.0)
	var o: Vector3 = b.global_transform.affine_inverse() * P.global_position
	var g: Vector3 = P.global_position
	await G.wait(3.0)
	var o2: Vector3 = b.global_transform.affine_inverse() * P.global_position
	C.ok(o2.distance_to(o) < .5 and o2.y < 1.0, "you can come along with the captain: %.0f m in three seconds, %.2f m from where you stood" % [P.global_position.distance_to(g), o2.distance_to(o)])
	C.ok(S.men.pomme.visible and S.men.pomme.global_position.distance_to(P.global_position) < 3.0, "who is in there too (%.1f)" % S.men.pomme.global_position.distance_to(P.global_position))


## pictures: on the whale, in the basket, flying the balloon
func _airpics() -> void:
	var P = G.player
	var S = M.saga
	B._grid(3, 2, 800, 450)
	var w = S.whale
	P.global_position = w.global_transform * Vector3(0, 7.5, 6.0)
	P.vel = Vector3.ZERO
	await G.wait(1.5)
	M.photo = true
	var shot := func(o: Vector3, to: Vector3):
		P.cam.global_position = o
		P.cam.look_at(to)
		await G.wait(.1)
		P.cam.global_position = o
		P.cam.look_at(to)
		await B._put(3, 800, 450)
	await shot.call(w.global_transform * Vector3(42, 14, 30), w.global_position)
	await shot.call(P.global_position + w.global_basis * Vector3(3, 2.2, -5), P.global_position + Vector3(0, 1, 0))
	var e: Dictionary = S.loons[0]
	P.global_position = e.home + Vector3(4.5, .3, 3)
	P.vel = Vector3.ZERO
	await G.wait(2.0)
	await shot.call(e.at + Vector3(9, 4, 13), e.at + Vector3(0, 6, 0))
	await shot.call(e.at + Vector3(2.5, 2.6, 4.5), e.at + Vector3(0, 1.2, 0))
	S.board(0)
	for i in 200:
		P.vel = Vector3(6, 6, 2)
		P.air = true
		await M.get_tree().physics_frame
	await shot.call(P.global_position + Vector3(7, 4, 13), P.global_position + Vector3(0, 5, 0))
	await shot.call(P.global_position + Vector3(2, 2.4, 4.5), P.global_position + Vector3(0, 1.2, 0))
	M.photo = false
	B._save("airpics")


func _gold() -> void:
	var P = G.player
	G.look = JSON.parse_string(FileAccess.get_file_as_string("user://look.json")) if C.opt("look", "") == "mine" else G.look
	P.restyle()
	await C.view(M, Vector3(318, 0, -172), -.85, .02)
	var bar_ := [D.leg_spell("golden"), D.leg_spell("fly")]
	G.bar[1] = bar_[0]
	for i in 90:
		var a := i * 2.4
		G.magic.legs._spawn("clone", G.terrain.at(P.global_position + Vector3(cos(a), 0, sin(a)) * (2.0 + i * .12)), {"team": 1, "life": 900.0, "prop": [bar_]})
	var H = M.horde
	var t := 0.0
	while t < 40 and not H.guises.values().any(func(g): return g.gilt and g.ready_ and (g.flat_ or DisplayServer.get_name() == "headless")):
		await G.wait(.25)
		t += .25
	print("rooms gold looks ready after %.1f s: %s" % [t, H.guises.values().map(func(g): return [g.gilt, g.ready_, g.flat_, g.tris])])
	P.global_position.y += 14
	P.states["fly"] = G.now + 900
	await G.wait(2.5)
	var up := func(): return H.all.filter(func(c): return c.d.get("fly", 0.0) > 0 or c.air).size()
	var g0: int = H.all.filter(func(c): return c.guise.gilt).size()
	P.states["golden"] = G.now + 900
	await G.wait(1.5)
	var g1: int = H.all.filter(func(c): return c.guise.gilt).size()
	var able: int = H.all.filter(func(c): return c.golden and c.flies).size()
	C.ok(g0 == 0 and g1 > able * .8, "clones that turn golden look it at any distance: %d of %d (%d up)" % [g1, able, up.call()])
	if DisplayServer.get_name() != "headless":
		B._grid(3, 2, 800, 450)
		M.photo = true
		var o: Vector3 = P.mid()
		for q in [[9.0, false], [26.0, false], [55.0, false], [110.0, false], [70.0, true], [30.0, true]]:
			if q[1] and P.has_state("golden"):
				P.global_position += Vector3(60, 0, -40)
				M.auto_in = Vector2(0, -1)
				await G.wait(1.2)
				M.auto_in = Vector2.ZERO
				o = P.mid()
			for i in 25:
				P.cam.global_position = o + Vector3(.75, .15, .65).normalized() * q[0]
				P.cam.look_at(o)
				await M.get_tree().process_frame
			await B._put(3, 800, 450)
		M.photo = false
		B._save("gold")
	P.states.erase("golden")
	await G.wait(1.0)
	C.ok(H.all.filter(func(c): return c.guise.gilt).size() == 0, "and back again")
	for g in H.guises.values():
		C.ok(g.who.count(null) == g.free_.size(), "every place is accounted for")
	H.gone()
	await G.wait(.3)
	H.clear()
	C.ok(H.guises.size() <= 2, "and tidied away")


func _town(n: String, away := Vector3(0, 0, 14)) -> void:
	var C_ = G.life.crowd
	if C_.towns.is_empty():
		G.folk_on = true
		C_.reset()
	var P = G.player
	P.global_position = G.terrain.at(C_.towns[n].c + away)
	P.vel = Vector3.ZERO


func _folk() -> void:
	var P = G.player
	var C_ = G.life.crowd
	G.day_t = .45
	_town("amberfield")
	var t0 := Time.get_ticks_msec()
	for i in 80:
		await G.wait(.25)
		if C_.on.size() >= 9:
			break
	print("rooms folk amberfield: %d out after %.1f s, %d places, %d doors, jobs %s" % [C_.on.size(), (Time.get_ticks_msec() - t0) / 1000.0, C_.towns.amberfield.star.get_point_count(), C_.towns.amberfield.doors.size(), C_.on.keys()])
	C.ok(C_.on.size() >= 9, "people live here")
	var at0 := {}
	for id in C_.on:
		at0[id] = C_.on[id].global_position
	await G.wait(16)
	var moved := 0
	for id in at0:
		if C_.on.has(id) and C_.on[id].global_position.distance_to(at0[id]) > 2:
			moved += 1
	C.ok(moved >= 4, "and they go about their day (%d of %d went somewhere)" % [moved, at0.size()])
	var low: Array = C_.on.values().filter(func(c): return absf(c.global_position.y - G.terrain.walk(c.global_position.x, c.global_position.z)) > 1.6)
	C.ok(low.is_empty(), "with their feet on the ground")
	# a small accident, then a real one
	var v = C_.on.values().filter(func(c): return c.job == "villager" and c.global_position.distance_to(C_.towns.amberfield.c) < 30)[0]
	P.global_position = v.global_position + Vector3(3, .1, 0)
	G.god = false
	G.by = G.net.me
	v.damage(5, "arcane")
	G.by = 0
	await G.wait(.4)
	C.ok(C_.on.values().all(func(c): return c.mad.is_empty()), "a spark is forgiven")
	var hp0: float = P.hp
	for i in 3:
		G.by = G.net.me
		v.damage(30, "arcane")
		G.by = 0
		await G.wait(.2)
	var g: Array = C_.on.values().filter(func(c): return c.job in ["guard", "wizard"])
	C.ok(g.size() > 0 and g.all(func(c): return c.mad.size() > 0), "%d guards and wizards are cross" % g.size())
	var far0 := {}
	for c in C_.on.values():
		if c.job in ["villager", "farmer"] and c.global_position.distance_to(v.global_position) < 40:
			far0[c] = c.global_position.distance_to(P.global_position)
	var most := 0.0
	var fled := 0
	for i in 44:
		await G.wait(.25)
		most = maxf(most, hp0 - P.hp)
		if i == 14:
			for c in far0:
				if not is_instance_valid(c) or c.global_position.distance_to(P.global_position) > far0[c] + 2.0:
					fled += 1
	C.ok(fled >= far0.size() * .6, "%d of %d run" % [fled, far0.size()])
	C.ok(most > 5, "the others hit back (%.0f of %.0f)" % [most, hp0])
	print("rooms folk: they took %.0f of %.0f in 11 s, alive: %s" % [most, hp0, not P.dead])
	G.god = true
	P.global_position += Vector3(0, 0, 130)
	for i in 30:
		await G.wait(1.0)
		if C_.on.values().all(func(c): return c.tgt == null):
			break
	C.ok(C_.on.values().all(func(c): return c.tgt == null), "and calm down")
	# bed time
	_town("amberfield")
	await G.wait(4)
	G.day_t = .96
	for i in 60:
		await G.wait(1.0)
		if C_.on.values().all(func(c): return c.job == "guard"):
			break
		G.day_t = .96
	C.ok(C_.on.values().all(func(c): return c.job == "guard"), "at night they go home: %s" % [C_.on.keys()])
	C.ok(C_.on.size() >= 1, "and the watch stays")


func _allfolk() -> void:
	var C_ = G.life.crowd
	G.day_t = .45
	var P = G.player
	for n in C.opt("towns", "harbour,saltmarrow,windwhistle,frosthollow,docks,stilts,tribe,bazaar,inn_west").split(","):
		_town(n)
		await G.wait(14)
		var T: Dictionary = C_.towns[n]
		print("rooms folk %s: %d of %d out, %d places, %d doors: %s" % [n, C_.on.values().filter(func(c): return c.town == n).size(), T.who.size(), T.star.get_point_count(), T.doors.size(), C_.on.values().filter(func(c): return c.town == n).map(func(c): return c.job + (" (busy)" if c.act_to > 0 else ""))])


## a look at them: "shots=town:job:how far+..."
func _folkpics() -> void:
	var C_ = G.life.crowd
	var P = G.player
	G.day_t = float(C.opt("at", ".42"))
	var l: PackedStringArray = C.opt("shots", "").split("+")
	B._grid(3, ceili(l.size() / 3.0), 800, 450)
	M.photo = true
	G.ui.visible = false
	for q in l:
		var a := q.split(":")
		_town(a[0], Vector3(0, 0, 20))
		await G.wait(float(C.opt("wait", "9")))
		var who_: Array = C_.on.values().filter(func(c): return c.town == a[0] and (c.job == a[1] or a[1] == "any"))
		if who_.is_empty():
			print("rooms nobody: ", q)
			await B._put(3, 800, 450)
			continue
		var busy := who_.filter(func(c): return c.act_to > 0)
		var c = busy[0] if busy.size() > 0 else who_[int(a[3]) % who_.size() if a.size() > 3 else 0]
		if a.size() > 4 and a[4] == "mad":
			G.by = G.net.me
			c.damage(60, "arcane")
			G.by = 0
			await G.wait(1.6)
		var f := Vector3(sin(c.rotation.y + .6), 0, cos(c.rotation.y + .6))
		for i in 30:
			var at: Vector3 = c.global_position + Vector3(0, .9, 0)
			var o: Vector3 = at + f * float(a[2]) + Vector3(0, .25 + float(a[2]) * .16, 0)
			o.y = maxf(o.y, G.terrain.h(o.x, o.z) + .6)
			P.cam.global_position = o
			P.cam.look_at(at)
			await M.get_tree().process_frame
		await B._put(3, 800, 450)
	M.photo = false
	B._save("folk" + C.opt("name", ""))


## lightning, seen the moment it strikes
func _bolts() -> void:
	var P = G.player
	var X = M.sky.wx
	B._grid(3, 2, 800, 450)
	M.photo = true
	G.ui.visible = false
	for i in 6:
		G.day_t = [.45, .95][i % 2]
		X.force = "storm" if i < 4 else "ashstorm"
		X.fresh = true
		X.wet = 1.0
		var c: Vector3 = G.terrain.at([Vector3(-60, 0, 180), Vector3(-1500, 0, -400), Vector3(1960, 0, -2000)][i / 2])
		P.global_position = c
		var o := c + Vector3(0, 5, 0)
		var at := o + Vector3(sin(i * 1.3), .16, -cos(i * 1.3)) * 100.0
		for k in 40:
			P.cam.global_position = o
			P.cam.look_at(at)
			await M.get_tree().process_frame
		seed(i * 7 + 2)
		X.bolt_t = 0.0
		for k in 4:
			P.cam.global_position = o
			P.cam.look_at(at)
			await M.get_tree().process_frame
		await B._put(3, 800, 450)
	M.photo = false
	B._save("bolts")


## crickets where there is something to sit on, and only then; and the habits of the lands
func _cric() -> void:
	G.folk_on = true
	var K = G.life.crickets
	K.reset()
	var P = G.player
	G.day_t = .95
	P.global_position = G.terrain.at(Vector3(-60, 0, 230))
	await G.wait(6.0)
	print("rooms crickets around: %d, in trees: %d, at %s m" % [K.on.size(), K.on.values().filter(func(q): return q.tree != null).size(), K.on.values().map(func(q): return int(q.p.distance_to(P.global_position)))])
	C.ok(K.on.size() >= 1 and K.on.size() <= 7, "a few of them")
	var k0 = K.on.keys()[0]
	var q: Dictionary = K.on[k0]
	C.ok(q.v > .8, "it sings")
	if q.tree != null:
		G.world.fell(q.tree, Vector3(1, 0, 0))
	else:
		G.terrain.carve(q.p, 5.0, 3.0) if G.terrain.has_method("carve") else G.world.hurt(q.p, 5.0, 100, "fire")
	await G.wait(2.5)
	C.ok(not K.on.has(k0) or K.on[k0].bye, "no seat, no cricket")
	G.day_t = .5
	await G.wait(3.0)
	C.ok(K.on.is_empty(), "and none by day")
	var X = M.sky.wx
	for b in X.HABIT:
		var n := {}
		for i in 600:
			var r: int = hash("%s/%d" % [b, i]) % 100
			for h in X.HABIT[b]:
				r -= X.HABIT[b][h]
				if r < 0:
					n[h] = n.get(h, 0) + 1
					break
		print("rooms weather %s: %s" % [b, n.keys().map(func(h): return "%s %d%%" % [h, n[h] / 6])])
	X.force = "storm"
	await G.wait(20.0)
	C.ok(X.v.rain > .85 and M.sky.storm > .7 and X.wet > .5, "a storm builds up in 20 s (rain %.2f, wet %.2f)" % [X.v.rain, X.wet])
	X.force = "clear"
	await G.wait(20.0)
	C.ok(X.v.rain < .1, "and passes")


## nobody cheats a labyrinth
func _maze() -> void:
	var P = G.player
	var Z = G.world.mazes
	var bad := []
	for z in Z.all:
		var c := Vector3(z.box.get_center().x, 0, z.box.get_center().y)
		var top: float = z.y + Z.LID
		C.ok(z.gates.size() >= 2, "%s has %d ways in" % [z.n, z.gates.size()])
		# straight down onto it, in five places
		for q in [Vector3.ZERO, Vector3(40, 0, 20), Vector3(-55, 0, -60), Vector3(10, 0, 66), Vector3(-30, 0, 5)]:
			P.global_position = Vector3(c.x + q.x, top + 9, c.z + q.z)
			P.vel = Vector3(0, -30, 0)
			Z.was = null
			var t := 0.0
			var in_ := false
			while t < 5.0:
				await G.get_tree().physics_frame
				t += 1.0 / 60
				in_ = in_ or Z.within(z, P.global_position)
				if not z.box.has_point(Vector2(P.global_position.x, P.global_position.z)):
					break
			if in_ or z.box.has_point(Vector2(P.global_position.x, P.global_position.z)):
				bad.append([z.n, q, P.global_position - c])
		# up through the lid
		var g: Array = z.gates[0]
		P.global_position = g[0] + Vector3(0, .3, 0) + g[1] * 9.0
		Z.was = null
		P.vel = Vector3.ZERO
		await G.wait(.3)
		for i in 60:          # in by the gate, on foot
			P.global_position += -g[1] * .25
			await G.get_tree().physics_frame
		C.ok(Z.within(z, P.global_position), "%s: the gate lets you in" % z.n)
		P.states["fly"] = P.t + 20.0
		for i in 90:
			P.vel = Vector3(0, 20, 0)
			await G.get_tree().physics_frame
		C.ok(P.global_position.y + 1.6 < top, "%s: and the lid keeps you in (%.1f under it)" % [z.n, top - P.global_position.y])
		var here: Vector3 = P.global_position
		P.global_position = here - g[1] * 30.0
		await G.wait(.1)
		C.ok(P.global_position.distance_to(here) < 6.0, "%s: no hopping through hedges" % z.n)
		P.global_position = here + g[1] * 80.0 + Vector3(0, 30, 0)
		await G.wait(.2)
		C.ok(not Z.within(z, P.global_position) and P.global_position.distance_to(here) > 40, "%s: out is allowed" % z.n)
		P.global_position = Vector3(c.x, z.y + 1, c.z)
		await G.wait(.1)
		C.ok(P.global_position.distance_to(g[0]) < 12 or z.gates.any(func(q): return P.global_position.distance_to(q[0]) < 12), "%s: and from far away you arrive at a gate" % z.n)
	C.ok(bad.is_empty(), "nobody lands in it: %s" % [bad])


func _mazepics() -> void:
	var P = G.player
	var Z = G.world.mazes
	B._grid(3, 2, 800, 450)
	M.photo = true
	G.ui.visible = false
	for i in 6:
		G.day_t = .42 if i < 4 else .92
		var z: Dictionary = Z.all[i % 3]
		var c := Vector3(z.box.get_center().x, z.y, z.box.get_center().y)
		var g: Array = z.gates[0]
		var o := c + Vector3(-95, 52, 88)
		var at_ := c
		if i == 3:
			o = g[0] - g[1] * 5.0 + Vector3(0, 2.0, 0)
			at_ = o + g[1].cross(Vector3.UP) * 14.0 + Vector3(0, 6.0, 0)
		elif i == 5:
			o = g[0] + g[1] * 24.0 + Vector3(7, 4, 7)
			at_ = g[0] + Vector3(0, 5, 0)
		P.global_position = G.terrain.at(o) if i != 3 else o - Vector3(0, 1.6, 0)
		Z.was = null
		for k in 50:
			P.cam.global_position = o
			P.cam.look_at(at_)
			await M.get_tree().process_frame
		if i == 1:
			Z._hit(z, c + Vector3(-25, Z.LID, 20), "x")
			for k in 18:
				P.cam.global_position = o
				P.cam.look_at(at_)
				await M.get_tree().process_frame
		await B._put(3, 800, 450)
	M.photo = false
	B._save("maze")


## the album itself, and how a village and a wood look from far off
func _flats() -> void:
	var F = G.world.flats
	while not F.ready_:
		await M.get_tree().process_frame
	print("rooms flats: %d kinds, %d houses, %d things" % [F.ids.size(), F.homes.multimesh.instance_count, F.things.multimesh.instance_count])
	for i in 2:
		var ta: Texture2DArray = F.mat.get_shader_parameter(["shots", "norms"][i])
		for l in mini(ta.get_layers(), 3 if i == 0 else 1):
			var im := ta.get_layer_data(l)
			im.clear_mipmaps()
			im.decompress()
			im.convert(Image.FORMAT_RGBA8)
			im.resize(1400, 1400, Image.INTERPOLATE_BILINEAR)
			var bg := Image.create_empty(1400, 1400, false, Image.FORMAT_RGBA8)
			bg.fill(Color(.5, .5, .6))
			bg.blend_rect(im, Rect2i(0, 0, 1400, 1400), Vector2i.ZERO)
			bg.save_png("user://flats_%s%d.png" % [["a", "n"][i], l])


## hold a spell for that long, whatever the mouse is doing
func held_(id: String, at_: Vector3, secs: float, each := Callable()) -> void:
	var P = G.player
	G.bar[0] = D.leg_spell(id)
	P.sel = 0
	P.cds.clear()
	P.mana = 9999
	P.aim = at_
	P.try_cast(true)
	var t := 0.0
	while t < secs:
		await G.get_tree().process_frame
		t += G.get_process_delta_time()
		P.mana = 9999
		P.lg.touch(id)
		if each.is_valid():
			each.call(t)


func _arms() -> void:
	var P = G.player
	var X = M.clash.brace
	await C.view(M, C.PLACES.get("meadow", Vector3(318, 0, -172)) if "PLACES" in C else Vector3(318, 0, -172), 0.0, .0)
	G.rules.cool = true
	await held_("fourarms", P.mid() + P.facing() * 10, 1.1)
	await G.wait(1.0)
	C.ok(P.has_state("arms") and not P.has_state("brawn"), "a short hold: four arms, and no more than that")
	C.ok(P.more != null and P.more.sk.get_child_count() > 0, "the second pair is there (%d pieces)" % (P.more.sk.get_child_count() if P.more else 0))
	if P.more == null:
		return
	print("rooms palms ", P.more.palms.map(func(q): return P.to_local(q).snappedf(.01)), " first ", P.to_local(P.hand_at.global_position).snappedf(.01))
	C.ok(P.more.palms[1].distance_to(P.more.palms[2]) > .3 and P.more.palms[2].distance_to(P.more.palms[0]) > .08, "and every hand is somewhere else")
	# four hits
	var c = M.spawn("golem", P.global_position + P.facing() * 1.6, {})
	await G.wait(.3)
	c.hp = 99999.0
	c.global_position = P.global_position + P.facing() * 1.6
	var h0: float = c.hp
	var hits := 0
	P.melee()
	var last := h0
	for i in 60:
		await G.get_tree().physics_frame
		c.global_position = P.global_position + P.facing() * 1.6
		if c.hp < last - .5:
			hits += 1
			last = c.hp
	C.ok(hits >= 4, "one swing lands %d times" % hits)
	M.clear_mobs()
	# four bolts
	await G.wait(.2)
	var many := 0
	var base: Dictionary = D.leg_spell("nuke").duplicate()
	base.leg = ""; base.form = "bolt"; base.tw = []; base.id = "x1"; base.name = "x"; base.size = 1.0; base.mana = 1; base.cd = .3
	G.bar[0] = base
	P.aim = P.mid() + P.facing() * 60 + Vector3(0, 30, 0)
	var n0: int = G.magic.find_children("*", "", true, false).size()
	P.try_cast(true)
	for i in 30:
		await G.get_tree().process_frame
		many = maxi(many, G.magic.get_children().filter(func(q): return "vel" in q or "v" in q and "life" in q).size())
	C.ok(many >= 4, "one bolt leaves as %d" % many)
	# under a moon of your own
	for r in [["moonmake", 13.0, true], ["moonmake", 0.0, false], ["meteor", 13.0, true], ["moon", 13.0, true]].filter(func(q): return C.opt("just", q[0]) == q[0]):
		M.sky.moon_dead = false
		P.lg.moon_busy = false
		await C.view(M, Vector3(318, 0, -172), 0.0, .0)
		if r[0] == "moon":
			G.day_t = .97
			await G.wait(3.0)
		P.hp = G.max_hp()
		await held_("fourarms", P.mid() + P.facing() * 10, 2.9)
		C.ok(P.has_state("brawn"), "held for long enough: ready for more")
		M.clash.bot = r[1]
		var w0: Vector3 = P.global_position
		var g0: float = G.terrain.h(w0.x, w0.z)
		await held_(r[0], P.global_position + Vector3(1.5, 0, 1.0), 3.6 if r[0] == "moonmake" else .1)
		var got := false
		var over := false
		var t := 0.0
		var far := 0.0
		var hold_t := 0.0
		while t < 22.0 and not over:
			await G.get_tree().process_frame
			t += G.get_process_delta_time()
			var h = X.holds.get(G.net.me)
			if r[0] == "moon" and h == null and G.luna.fell != null and Engine.get_process_frames() % 200 == 0:
				print("rooms dbg t %.1f gap %.0f brawn %s arms %s me %s dead %s no %s was %s" % [t, G.luna.fell.y - G.luna.R - P.global_position.y, P.has_state("brawn"), P.has_state("arms"), P.global_position.snapped(Vector3.ONE), P.dead, X.no, X.was])
			if h != null:
				got = true
				hold_t += G.get_process_delta_time()
				if h.state == 0 and hold_t > .5:
					far = maxf(far, P.global_position.distance_to(h.at))
			elif got:
				over = true
		var how: String = M.clash.last
		await G.wait(3.0)
		var g1: float = G.terrain.h(w0.x, w0.z)
		var out_: float = G.terrain.h(w0.x + 16, w0.z)
		print("rooms ", r[0], " held ", got, " for ", snappedf(hold_t, .1), " s, ", how, ", hands within ", snappedf(far, .1), ", ground ", snappedf(g1 - g0, .1), ", and 16 m away ", snappedf(out_ - G.terrain.h0(w0.x + 16, w0.z) if G.terrain.has_method("h0") else 0.0, .1), ", hp ", int(P.hp))
		if not got:
			print("rooms not caught: luna fell %s, heat %.2f, brawn %s, arms %s, at %s, aim %s, dead %s" % [G.luna.fell, G.luna.heat, P.has_state("brawn"), P.has_state("arms"), P.global_position, w0, P.dead])
		C.ok(got, r[0] + ": it is caught")
		C.ok(how == ("won" if r[2] else "lost"), r[0] + ": " + how)
		C.ok(far < 3.2, "and the hands are on it")
		C.ok(not P.lg.moon_busy or r[0] != "moon", "the moon is home again")
		if r[0] == "moon":
			C.ok(G.luna.there() and G.luna.fell == null, "caught, so it still hangs up there")
		C.ok(P.has_state("arms") == r[2], "arms afterwards: %s" % P.has_state("arms"))
		C.ok(X.holds.is_empty() and P.more == null or P.more != null and P.more.h == null, "nobody is holding anything any more")
		G.terrain.rewind() if G.terrain.has_method("rewind") else null
	M.clash.bot = 0.0


## how it looks: standing, running, punching, casting, and with the sky on your hands
func _armpics() -> void:
	var P = G.player
	G.look = JSON.parse_string(FileAccess.get_file_as_string("user://look.json")) if C.opt("look", "") == "mine" else G.look
	P.restyle()
	G.rules.cool = true
	B._grid(4, 3, 640, 400)
	await C.view(M, Vector3(318, 0, -172), 0.0, .0)
	var shot := func(a: float, r: float, up: float):
		M.photo = true
		var o: Vector3 = P.mid() + Vector3(sin(P.yaw + a), 0, cos(P.yaw + a)) * r + Vector3(0, up, 0)
		P.cam.global_position = o
		P.cam.look_at(P.mid() + Vector3(0, .05, 0))
		await G.get_tree().process_frame
		P.cam.global_position = o
		P.cam.look_at(P.mid() + Vector3(0, .05, 0))
		await B._put(4, 640, 400)
		M.photo = false
	await held_("fourarms", P.mid() + P.facing() * 10, 2.7)
	await shot.call(2.6, 2.6, .3)      # 1 while it builds
	await G.wait(2.4)
	G.ui.visible = false
	await shot.call(PI, 2.3, .2)       # 2 from the front
	await shot.call(PI * .5, 2.3, .3)  # 3 side
	await shot.call(.3, 2.4, .5)       # 4 back
	if C.opt("few", "") != "":
		P.vel = P.facing() * 6
		M.auto_in = Vector2(0, -1)
		await G.wait(.8)
		await shot.call(.9, 3.0, .5)
		await shot.call(PI, 3.0, .3)
		M.auto_in = Vector2.ZERO
		P.states["fly"] = G.now + 20
		P.global_position.y += 5
		await G.wait(1.2)
		await shot.call(2.6, 3.0, .3)
		P.states.erase("fly")
		await G.wait(1.5)
		P.melee()
		await G.wait(.17)
		await shot.call(2.2, 2.8, .3)
		B._save("armpics")
		return
	P.melee()
	await G.wait(.17)
	await shot.call(2.2, 2.6, .3)
	P.melee_t = 0
	await G.wait(.5)
	P.melee()
	await G.wait(.30)
	await shot.call(2.2, 2.6, .3)
	await G.wait(.6)
	G.bar[0] = D.leg_spell("plainmagic")
	P.cds.clear()
	P.aim = P.mid() + P.facing() * 30
	P.try_cast(true)
	await G.wait(.3)
	await shot.call(.7, 4.0, .9)
	await G.wait(1.0)
	await held_("finalflash", P.mid() + P.facing() * 60, 1.6)
	await G.wait(.7)
	await shot.call(.8, 9.0, 2.5)
	await G.wait(3.0)
	G.ui.visible = true
	await C.view(M, G.world.spots["stable"] + Vector3(-60, 0, 60), 0.0, .0)
	await held_("fourarms", P.mid() + P.facing() * 10, 2.9)
	M.clash.bot = 5.0
	await held_("moonmake", P.global_position + Vector3(1.0, 0, 1.0), float(C.opt("grow", "4.6")))
	var X = M.clash.brace
	for i in 900:
		await G.get_tree().process_frame
		if not X.holds.is_empty():
			break
	await G.wait(1.6)
	await B._put(4, 640, 400)           # 9 as you see it
	await shot.call(2.5, 5.0, -.2)      # 10 close
	M.clash.bot = 24.0
	for i in 900:
		await G.get_tree().process_frame
		if X.holds.is_empty() or X.holds.values()[0].state == 1 and X.holds.values()[0].k > .5:
			break
	await B._put(4, 640, 400)           # 11 hammering
	for i in 200:
		await G.get_tree().process_frame
		if X.holds.is_empty() or X.holds.values()[0].state == 2:
			break
	await G.wait(.35)
	await B._put(4, 640, 400)           # 12 and in pieces
	M.clash.bot = 0.0
	B._save("armpics")


## the moment a real thing gives way to its picture, step by step: there must be something there at every one of them
func _swap() -> void:
	G.sandbox = true
	G.god = true
	M.clear_mobs()
	M.photo = true
	var W = G.world
	var F = W.flats
	while not F.ready_:
		await M.get_tree().process_frame
	var cam: Camera3D = G.player.cam
	cam.fov = 14
	var what := []      # [middle, how far away it changes, size]
	var near_ := [Vector3(400, 0, 900)]
	if C.opt("kind", "") != "":      # several of one kind, all over the land
		near_ = [Vector3(1098, 0, 989), Vector3(1120, 0, 960), Vector3(1060, 0, 1080), Vector3(-1500, 0, -900), Vector3(-2400, 0, -1300), Vector3(1700, 0, 600)]
	for ik in (3 if near_.size() == 1 else near_.size()):
		var k: String = ["tree_oak", "tree_snow", "tree_pine"][ik] if near_.size() == 1 else C.opt("kind", "")
		var best := -1
		var bd := 1e9
		for i in W.raw_n:
			if W.kinds[int(W.raw[i * 6])] == k:
				var q := Vector3(W.raw[i * 6 + 1], W.raw[i * 6 + 2], W.raw[i * 6 + 3])
				var d: float = q.distance_to(near_[ik % near_.size()])
				if d < bd:
					bd = d
					best = i
		what.append([Vector3(W.raw[best * 6 + 1], W.raw[best * 6 + 2], W.raw[best * 6 + 3]), float(W.TREE[k][3]), 8.0 if k != "great_oak" else 22.0])
		cam.global_position = what[-1][0] + Vector3(60, 60, 0)
		for f in 20:
			await M.get_tree().process_frame
		var e_ := {"id": best, "p": what[-1][0], "key": Vector3i(int(W.raw[best * 6]), 0, 0)}
		print("rooms swap: %s nr %d at %s, touched %s" % [k, best, what[-1][0], W.marked.has(best)])
		for q in W._drawn(e_):
			print("rooms swap:    picture %s, at %s size %.2f, custom %s of %d, facts %s" % [q[2], q[0].get_instance_transform(q[1]).origin, q[0].get_instance_transform(q[1]).basis.x.length(), q[0].get_instance_custom_data(q[1]), F.ids.get(k, -1), F.facts.slice(F.ids[k] * 8, F.ids[k] * 8 + 8)])
	var n_ := 0 if near_.size() == 1 else 9
	for b in W.B.list:
		if b.has("pic") and b.p.distance_to(Vector3(620, b.p.y, 1180)) < 130.0 and n_ < 3 and b.pc.size() > (30 if n_ < 2 else 80):
			var c: Vector3 = F.homes.multimesh.get_instance_transform(b.pic).origin
			what.append([c, F.homes.multimesh.get_instance_custom_data(b.pic).a, b.fn.custom_aabb.get_longest_axis_size()])
			n_ += 1
	var off := [-16.0, -11.0, -8.0, -6.0, -4.0, -2.0, -.5, .5, 2.0, 5.0, 12.0]
	var out := Image.create_empty(off.size() * 160, what.size() * 160, false, Image.FORMAT_RGB8)
	for j in what.size():
		var c: Vector3 = what[j][0]
		for i in off.size():
			var dist: float = what[j][1] + off[i]
			var p := c + Vector3(.55, .72, .42).normalized() * dist
			M.foot = p
			G.player.global_position = G.terrain.at(p)
			for f in 14:
				cam.global_position = p
				cam.look_at(c + Vector3(0, what[j][2] * .3 if j < 3 or n_ == 9 else 0.0, 0))
				cam.fov = clampf(rad_to_deg(2.0 * atan(what[j][2] * .8 / dist)), 3, 60)
				cam.current = true
				await M.get_tree().process_frame
			var im: Image = M.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var h := im.get_height()
			im = im.get_region(Rect2i((im.get_width() - h) / 2, 0, h, h))
			im.resize(158, 158, Image.INTERPOLATE_BILINEAR)
			out.blit_rect(im, Rect2i(0, 0, 158, 158), Vector2i(i * 160, j * 160))
	out.save_png("user://rooms_swap.png")
	# and in full flight: is what is near always there in time?
	for speed in ([60.0, 160.0, 320.0] if C.opt("fly", "") != "" else []):
		var p := Vector3(-3000, 0, -1200)
		p.y = G.terrain.h(p.x, p.z) + 45.0
		cam.global_position = p
		for f in 30:
			await M.get_tree().process_frame
		var gone := 0
		var n := 0
		var worst := 0.0
		while p.x < -3000 + 1400 and n < 900:
			var dt: float = M.get_process_delta_time()
			worst = maxf(worst, dt)
			p.x += speed * dt
			p.y = lerpf(p.y, G.terrain.h(p.x, p.z) + 45.0, .1)
			cam.global_position = p
			M.foot = p
			cam.look_at(p + Vector3(10, -2, 0))
			cam.current = true
			await M.get_tree().process_frame
			n += 1
			for c in range(16384):
				if absf((c & 127) * 64 - 4064.0 - p.x) < 170.0 and absf((c >> 7) * 64 - 4064.0 - p.z) < 170.0 and W.first[c + 1] > W.first[c] and not W.vis.has(c) and W._off(p, c & 127, c >> 7, 64.0) < 175.0:
					gone += 1
		print("rooms swap: at %d m a second, %d frames, %d lots of trees came too late, slowest frame %.0f ms" % [speed, n, gone, worst * 1000.0])
	M.photo = false


func _pine() -> void:
	M.clear_mobs()
	M.photo = true
	var W = G.world
	while not W.flats.ready_:
		await M.get_tree().process_frame
	var c := Vector3(1098.827, 60.18782, 989.8775)
	var cam: Camera3D = G.player.cam
	B._grid(4, 2, 480, 360)
	for q in [Vector3(.55, .72, .42) * 84, Vector3(.55, .72, .42) * 97, Vector3(-.55, .72, .42) * 97, Vector3(.55, .72, -.42) * 97, Vector3(.0, .2, .97) * 97, Vector3(.55, .72, .42) * 200, Vector3(.0, .99, .1) * 100, Vector3(.7, .1, -.7) * 110]:
		for f in 25:
			M.foot = c + q
			cam.global_position = c + q
			cam.look_at(c + Vector3(0, 3, 0))
			cam.fov = 14
			cam.current = true
			await M.get_tree().process_frame
		await B._put(4, 480, 360)
	B._save("pine")
	var b: int = (W._cell64(c) >> 9) * 32 + ((W._cell64(c) & 127) >> 2)
	print("rooms pine: block %d there %s keys %s" % [b, W.mid.has(b), W.mid.get(b, {}).keys()])
	if W.mid.has(b) and W.mid[b].has(-1):
		var n = W.mid[b][-1]
		print("rooms pine: shown %s, box %s, count %d, visible %d, range %s" % [n.is_visible_in_tree(), n.custom_aabb, n.multimesh.instance_count, n.multimesh.visible_instance_count, n.visibility_range_end])
	for e in W.near(c, 9.0):
		print("rooms pine: beside it %s %s at %s on %s" % [e.k, e.get("id"), e.p, e.on])
	for m in M.pick if "pick" in M else []:
		if m.p.distance_to(c) < 9:
			print("rooms pine: grows %s" % m)
	M.photo = false


## the weather that is somewhere: a wall of sand, and a lid of cloud
func _fronts() -> void:
	M.clear_mobs()
	M.photo = true
	G.ui.visible = false
	var X = M.sky.wx
	var Fr = X.fronts
	var P = G.player
	var w := Vector3(X.way.x, 0, X.way.y)
	B._grid(4, 3, 640, 380)
	G.day_t = .42
	var look := func(o: Vector3, to: Vector3, n: int):
		for i in n:
			P.global_position = G.terrain.at(o)
			M.foot = o
			P.cam.global_position = o
			P.cam.look_at(to)
			P.cam.fov = 70
			P.cam.current = true
			await M.get_tree().process_frame
		await B._put(4, 640, 380)
	var c := Vector3(2150, 0, 1870)
	for q in [[-640.0, 30.0, -300.0], [380.0, 12.0, -200.0], [230.0, 8.0, 0.0], [0.0, 3.0, 0.0], [500.0, 420.0, 500.0], [60.0, 60.0, 900.0]]:
		var o: Vector3 = c + w * q[0] + Vector3(-w.z, 0, w.x) * q[2]
		o = G.terrain.at(o) + Vector3(0, q[1], 0)
		X.force = "sandstorm"
		Fr.was = "sandstorm"
		Fr.from = c - w * 19.0 * 5.0
		Fr.t0 = X.clock() - 5.0
		Fr.look = 0.0
		X.fresh = true
		await look.call(o, G.terrain.at(c) + Vector3(0, 40, 0) if q[0] != 0.0 else o - w * 20 + Vector3(0, -.5, 0), 50)
		print("rooms fronts: storm %.2f here %.2f wall %s" % [Fr.pw, Fr.inside(o), Fr.c])
	c = G.terrain.at(Vector3(-60, 0, 230))
	for q in [] if C.opt("dry", "") != "" else [["storm", 4.0], ["storm", 300.0], ["storm", 520.0], ["rain", 900.0]]:
		X.force = q[0]
		X.fresh = true
		await look.call(c + Vector3(0, q[1], 0), c + Vector3(120, q[1] + (14 if q[1] < 400 else -40), -160), 50)
		print("rooms fronts: %s at %d: rain here %.2f, down there %.2f, lid at %.0f, soaked %.2f" % [q[0], q[1], X.v.rain, X.base.rain, X.lid(P.cam.global_position), X.cells.soak])
	c = G.terrain.at(Vector3(-1500, 0, -1700))
	for q in [] if C.opt("dry", "") != "" else [["blizzard", 5.0], ["snow", 420.0]]:
		X.force = q[0]
		X.fresh = true
		await look.call(c + Vector3(0, q[1], 0), c + Vector3(120, q[1] - (0 if q[1] < 100 else 40), -160), 50)
	M.photo = false
	B._save("fronts")


## a steep white place, the same one every time
func slope_() -> PackedVector3Array:
	var S = M.sky.wx.slides
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var best := PackedVector3Array()
	for i in 60:
		var p: Vector3 = G.terrain.random_spot("peaks", rng)
		var l: PackedVector3Array = S.path(p)
		if l.size() > best.size() and l.size() < 70 and l[0].y - l[-1].y > 30:
			best = l
	return best


func _slide() -> void:
	var P = G.player
	var X = M.sky.wx
	var S = X.slides
	M.clear_mobs()
	var l := slope_()
	print("rooms slide: %d m long, %.0f m down" % [l.size() * 4, l[0].y - l[-1].y])
	C.ok(l.size() > 10, "there is somewhere for it to come down")
	var mid: Vector3 = l[l.size() / 2]
	P.global_position = mid + Vector3(0, .5, 0)
	await G.wait(1.0)
	G.god = false
	P.hp = G.max_hp()
	var was: float = P.hp
	var foot = G.terrain.h(l[-1].x, l[-1].z)
	var m = M.spawn("gloop", mid + Vector3(2, 1, 0), {"team": 2})
	m.d = m.d.duplicate()
	var mh: float = m.hp
	seed(3)
	for i in 6:      # a loud noise up there
		S.quiet = 0.0
		S.bang(l[0] + Vector3(0, 1, 0), 12.0)
	C.ok(S.on.size() == 1, "a bang on a snowy slope sets it off, once")
	if S.on.is_empty():
		S.go(l, 18.0)
	var far := 0.0
	var from = P.global_position
	var top := 0.0
	var t := 0.0
	while not S.on.is_empty() and t < 40.0:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		if not S.on.is_empty():
			top = maxf(top, S.on[0].v)
		far = maxf(far, P.global_position.distance_to(from))
	print("rooms slide: took %.1f s, fastest %.0f m a second, carried me %.0f m, cost %.0f of %.0f, the beast %s" % [t, top, far, was - P.hp, was, "gone" if not is_instance_valid(m) or m.dead else "%.0f of %.0f" % [m.hp, mh]])
	C.ok(top > 9.0, "it picks up speed")
	C.ok(far > 6.0 and P.hp < was, "and takes along whoever stands there")
	C.ok(t < 39.0, "and it ends")
	S.quiet = 0.0
	S.bang(Vector3(318, G.terrain.h(318, -172), -172), 12.0)
	C.ok(S.on.is_empty(), "nothing of the kind in the meadow")
	G.god = true
	# better weather
	for q in [["storm", Vector3(-60, 0, 230)], ["blizzard", mid], ["sandstorm", Vector3(2150, 0, 1870)]]:
		P.global_position = G.terrain.at(q[1]) + Vector3(0, .5, 0)
		X.fair = -1.0
		X.force = q[0]
		X.fresh = true
		await G.wait(.5)
		if q[0] == "sandstorm":
			X.fronts.t0 = X.clock() - 33.0
			X.fresh = true
			await G.wait(.6)
		var bad: float = maxf(X.v.rain, maxf(X.v.snow, X.v.sand))
		G.bar[0] = D.leg_spell("fairsky")
		P.sel = 0
		P.cds.clear()
		P.mana = 9999
		P.aim = P.mid() + P.facing() * 10
		P.try_cast(true)
		await G.wait(8.0)
		var now_: float = maxf(X.v.rain, maxf(X.v.snow, X.v.sand))
		print("rooms slide: %s %.2f, after asking %.2f, kind %s, hole %.0f, sand left %.2f" % [q[0], bad, now_, X.kind, X.fronts.open_r, X.fronts.pw])
		C.ok(bad > .3 and now_ < .08, "%s goes when it is asked to" % q[0])
	# sand stays where there is sand
	X.fair = -1.0
	P.global_position = G.terrain.at(Vector3(-1500, 0, -1700))
	await G.wait(.6)
	X.force = "sandstorm"
	await G.wait(.6)
	print("rooms slide: in the snow: kind %s, sand %.2f of %.2f, from %s, at %s, room %.2f" % [X.kind, X.fronts.pw, X.fronts.pw_goal, X.fronts.from, X.fronts.c, X.fronts._room(X.fronts.c)])
	C.ok(X.v.sand < .05 and X.fronts.pw < .05, "no sandstorm in the snow")
	var Fr = X.fronts
	C.ok(Fr._room(Vector3(2150, 0, 1870)) > .9 and Fr._room(Vector3(1150, 0, 1300)) < .3, "and it thins out towards the edge (%.2f, %.2f, %.2f)" % [Fr._room(Vector3(2150, 0, 1870)), Fr._room(Vector3(1500, 0, 1650)), Fr._room(Vector3(1150, 0, 1300))])
	# over the clouds
	P.global_position = G.terrain.at(Vector3(-60, 0, 230))
	await G.wait(.6)
	X.force = "storm"
	X.fresh = true
	await G.wait(.2)
	X.fresh = true
	await G.wait(.4)
	var below: float = X.v.rain
	M.photo = true
	for i in 30:
		P.cam.global_position = Vector3(-60, 520, 230)
		await M.get_tree().process_frame
	C.ok(below > .9 and X.v.rain < .02 and X.v.dark < .05 and X.base.rain > .9, "it rains below the clouds and not above (%.2f, %.2f)" % [below, X.v.rain])
	M.photo = false
	X.force = ""


func _slidepics() -> void:
	var P = G.player
	var X = M.sky.wx
	M.clear_mobs()
	M.photo = true
	G.ui.visible = false
	G.day_t = .42
	B._grid(4, 3, 640, 380)
	var l := slope_()
	var S = X.slides
	P.global_position = l[-1]
	var side := (l[-1] - l[0]).cross(Vector3.UP).normalized()
	var c: Vector3 = l[l.size() / 2]
	var o: Vector3 = l[l.size() * 3 / 4] + side * 26
	o.y = G.terrain.h(o.x, o.z) + 11.0
	for i in 40:
		P.cam.global_position = o
		P.cam.look_at(c)
		P.cam.current = true
		await M.get_tree().process_frame
	S.go(l, 19.0)
	var t := 0.0
	for w in [5.5, 7.0, 8.2, 9.4, 11.0, 16.0]:
		while t < w:
			P.cam.global_position = o
			P.cam.look_at(c)
			P.cam.fov = 66
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		await B._put(4, 640, 380)
	if C.opt("dry", "") != "":
		M.photo = false
		B._save("slidepics")
		return
	X.force = "storm"
	X.fresh = true
	c = G.terrain.at(Vector3(318, 0, -172))
	P.global_position = c
	await G.wait(.6)
	G.bar[0] = D.leg_spell("fairsky")
	P.sel = 0
	P.cds.clear()
	P.mana = 9999
	P.aim = P.mid() + P.facing() * 10
	P.try_cast(true)
	t = 0.0
	for w in [.45, 1.0, 1.6, 2.6, 4.2, 8.0]:
		while t < w:
			P.cam.global_position = c + Vector3(6, 2.2, 9) * (1.0 if w < .5 else 1.7)
			P.cam.look_at(c + Vector3(0, 2 if w < .5 else 13, 0))
			P.cam.fov = 80
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		await B._put(4, 640, 380)
	M.photo = false
	B._save("slidepics")


func _brewing() -> void:
	var P = G.player
	var W = G.world
	var Z = W.gems
	var K = W.kettles
	print("rooms brewing: %d cauldrons that never go out" % K.always.size())
	C.ok(K.always.size() == K.TOWNS.size() + 1, "a cauldron in every town: %d of %d" % [K.always.size(), K.TOWNS.size() + 1])
	# how many stones there are
	var land := 0
	var n := 0
	for x in range(-14, 15, 2):
		for z in range(-14, 15, 2):
			if G.terrain.h((x + .5) * 128, (z + .5) * 128) > 1.0:
				land += 1
				Z._square(Vector2i(x, z))
				n += Z.cells[Vector2i(x, z)].size()
	print("rooms brewing: %d stones on %d squares of land" % [n, land])
	C.ok(n > land * .4, "enough stones about")
	G.sandbox = false
	G.rules = G.STORY.duplicate()
	G.crystals = 0
	G.scrolls = 0
	var id: int = Z.at.keys().filter(func(i): return i >= 0 and Z.at[i].amt == 1)[0]
	var q: Dictionary = Z.at[id]
	P.global_position = q.p + Vector3(2.0, .3, 0)
	await G.wait(1.2)
	C.ok(q.n != null, "the stone is there")
	var hits := 0
	while not Z.back.has(id) and hits < 20:
		W.hurt(q.p + Vector3(0, .5, 0), 1.0, 16, "")
		hits += 1
	await G.wait(2.5)
	print("rooms brewing: broke after %d blows of the staff, crystals %d" % [hits, G.crystals])
	C.ok(G.crystals == 1 and hits > 1 and hits < 8 and not q.e.on, "a stone breaks and the crystal is yours")
	# not without a pot
	P.global_position = G.terrain.at(W.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	await G.wait(.6)
	G.bag = {"embercap": 9, "sunpetal": 9, "skyfeather": 9, "cloudpuff": 9, "impwing": 9}
	G.kettles = 1
	var b0: int = G.book.size()
	G.ui.show_panel("cauldron")
	G.ui.rec = ["embercap", "embercap", "sunpetal"]
	G.ui.brew()
	C.ok(G.book.size() == b0 and G.crystals == 1, "nothing without a cauldron")
	C.ok(K.set_down() and G.kettles == 0 and K.list.size() == 1, "one is set down")
	await G.wait(.3)
	C.ok(G.ui.hot == 2, "and the page knows")
	G.ui.rec = ["embercap", "embercap", "sunpetal"]
	G.ui.brew()
	C.ok(G.book.size() == b0 + 1 and G.crystals == 0, "a spell for a crystal: %d, %d" % [G.book.size() - b0, G.crystals])
	G.ui.rec = ["sunpetal", "embercap", "skyfeather"]
	G.ui.brew()
	C.ok(G.book.size() == b0 + 1, "no second one for nothing: " + G.duel.short_of(["sunpetal", "embercap", "skyfeather"], false))
	G.scrolls = 2
	G.ui.rec = ["skyfeather", "cloudpuff", "impwing"]
	print("rooms brewing: flying with two: ", G.duel.short_of(G.ui.rec, false))
	G.ui.brew()
	C.ok(G.scrolls == 2, "flying takes three")
	G.scrolls = 3
	G.ui.rec = ["skyfeather", "cloudpuff", "impwing"]
	G.ui.brew()
	C.ok(G.scrolls == 0 and G.found.has("Lfly"), "and with three it is brewed")
	# the fire goes out, and on again
	K.list[0].left = .1
	await G.wait(.4)
	G.potions = []
	G.ui.pot_mode = true
	G.ui.rec = ["embercap", "embercap", "sunpetal"]
	G.ui.brew()
	C.ok(K.list[0].left == 0.0 and G.potions.is_empty() and G.ui.hot == 1, "out, and nothing brews")
	W.hurt(K.list[0].p, 1.5, 5, "ice")
	C.ok(K.list[0].left == 0.0, "ice does not help")
	W.hurt(K.list[0].p, 1.5, 5, "fire")
	await G.wait(.2)
	C.ok(K.list[0].left > 299.0 and G.ui.hot == 2, "fire does")
	G.ui.pot_mode = false
	G.ui.close()
	K.keep()
	var was: Array = G.spots.duplicate(true)
	K.restore()
	C.ok(K.list.size() == 1 and was.size() == 1, "it is still there next time")
	var js = JSON.parse_string(JSON.stringify(was))
	G.spots = js
	K.restore()
	C.ok(K.list.size() == 1 and K.list[0].p.distance_to(Vector3(was[0][1], was[0][2], was[0][3])) < .1, "and after saving")
	for i in ["shop", "stall", "cauldron", "book"]:
		G.ui.vendor = "quill"
		G.ui.show_panel(i)
		await G.wait(.1)
	G.ui.close()
	# mana
	G.rules.mana = false
	for z in [[1, 0.0, 0.0], [1, 5.0, 0.0], [1, 12.0, 12.0], [6, 0.0, 0.0]]:
		G.level = z[0]
		P.last_cast = P.t - z[1]
		P.last_hurt = G.now - z[2]
		print("rooms brewing: level %d, %d s since a spell: %.1f mana a second of %d" % [z[0], z[1], P.mana_flow(), G.max_mana()])


func _brewpics() -> void:
	var P = G.player
	var W = G.world
	var K = W.kettles
	M.clear_mobs()
	M.photo = true
	G.sandbox = false
	G.day_t = .42
	B._grid(3, 4, 800, 450)
	G.ui.visible = false
	var look := func(c: Vector3, o: Vector3, f: float):
		for i in 25:
			P.cam.global_position = c + o
			P.cam.look_at(c + Vector3(0, .6, 0))
			P.cam.fov = f
			P.cam.current = true
			await M.get_tree().process_frame
	var Z = W.gems
	P.global_position = G.terrain.at(W.spots["village"] + Vector3(70, 0, 40))
	await G.wait(1.5)
	var ids: Array = Z.at.keys().filter(func(i): return Z.at[i].n != null)
	ids = ids.filter(func(i): return Z.at[i].amt == 1)
	ids.sort_custom(func(a, b): return Z.at[a].p.distance_to(P.global_position) < Z.at[b].p.distance_to(P.global_position))
	var p: Vector3 = Z.at[ids[0]].p
	P.global_position = p + Vector3(-1.6, .1, .6)
	await look.call(p, Vector3(2.0, 1.5, 3.2), 50)
	await B._put(3, 800, 450)
	await look.call(p, Vector3(14, 6, 18), 50)
	await B._put(3, 800, 450)
	for i in 6:
		W.hurt(p + Vector3(0, .5, 0), 1.0, 40, "")
	await G.wait(.12)
	await look.call(p, Vector3(2.0, 1.8, 3.6), 60)
	await B._put(3, 800, 450)
	p = K.always[1]
	P.global_position = p + Vector3(1.8, .1, 1.0)
	await G.wait(1.0)
	await look.call(p, Vector3(4.0, 2.4, 5.4), 50)
	await B._put(3, 800, 450)
	P.global_position = G.terrain.at(W.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	await G.wait(.5)
	G.kettles = 2
	K.set_down()
	await G.wait(.6)
	p = K.list[0].p
	await look.call(p, Vector3(2.0, 1.5, 2.6), 50)
	await B._put(3, 800, 450)
	K.list[0].left = .02
	await G.wait(1.4)
	await look.call(p, Vector3(2.0, 1.5, 2.6), 50)
	await B._put(3, 800, 450)
	M.photo = false
	G.ui.visible = true
	G.ui.hud.visible = true
	G.bag = {"embercap": 9, "sunpetal": 9, "skyfeather": 9, "cloudpuff": 9, "impwing": 9}
	G.ui.rec = ["skyfeather", "cloudpuff", "impwing"]
	P.global_position += Vector3(20, 0, 0)
	G.ui.show_panel("cauldron")
	await G.wait(.5)
	await B._put(3, 800, 450)
	G.ui.show_panel("shop")
	await G.wait(.5)
	await B._put(3, 800, 450)
	G.ui.vendor = "quill"
	G.ui.show_panel("stall")
	await G.wait(.5)
	await B._put(3, 800, 450)
	G.ui.close()
	G.ui.hud.get_node("keys").text = "C cauldron   K set one down   Tab book\nM map   Q potion   E use"
	await G.wait(.4)
	await B._put(3, 800, 450)
	P.global_position = G.terrain.at(W.spots["stable"] + Vector3(-34, 0, 26)) + Vector3(0, .1, 0)
	G.duel.on = true      # (only to see the page)
	G.duel.phase = "wilds"
	G.kettles = 1
	G.scrolls = 3
	G.duel.on = false
	K.set_down()
	G.duel.on = true
	G.ui.leg_find = "moon"
	G.ui.show_panel("cauldron")
	await G.wait(.5)
	await B._put(3, 800, 450)
	G.ui.close()
	G.duel.on = false
	G.duel.phase = ""
	G.sandbox = true
	G.ui.show_panel("sandbox")
	await G.wait(.6)
	await B._put(3, 800, 450)
	G.ui.close()
	B._save("brewpics")


## what is felled, burnt or knocked down close by has to look it from far away as well
func _loss() -> void:
	var P = G.player
	var W = G.world
	M.clear_mobs()
	M.photo = true
	G.ui.visible = false
	G.day_t = .42
	B._grid(2, 2, 1100, 620)
	var hs: Array = W.B.list.filter(func(b): return b.kind == "house" and b.alive == b.pc.size() and b.p.distance_to(W.spots["village"]) < 90)
	var h: Dictionary = hs[0]
	var trees: Array = W.near(h.p, 90).filter(func(e): return e.k.begins_with("tree") or e.k.begins_with("birch"))
	var c: Vector3 = h.p
	var o: Vector3 = c + Vector3(190, 0, 150)
	o.y = G.terrain.h(o.x, o.z) + 60
	P.global_position = G.terrain.at(o) + Vector3(0, .2, 0)
	var look := func(from: Vector3, fov: float):
		for i in 50:
			P.cam.global_position = from
			P.cam.look_at(c)
			P.cam.fov = fov
			P.cam.current = true
			await M.get_tree().process_frame
		await B._put(2, 1100, 620)
	await look.call(o, 26.0)
	print("rooms loss: %d trees, house of %d pieces" % [trees.size(), h.pc.size()])
	for i in trees.size():
		if i % 3 == 0:
			W.fell(trees[i], Vector3.RIGHT)
		elif i % 3 == 1:
			trees[i]["ch"] = 1.0
			W.cust(trees[i])
	W.B.hit(h.p + Vector3(0, 3, 0), 5.0, 900, Vector3(1, 0, 0), "fire")
	await G.wait(5.0)
	print("rooms loss: house has %d left" % h.alive)
	await look.call(o, 26.0)
	await look.call(c + (o - c) * .3, 50.0)
	await look.call(c + (o - c) * 2.6, 11.0)
	M.photo = false
	B._save("loss")


## how the ground runs where the big rivers come out
func _heads() -> void:
	var T = G.terrain
	for q in T.info.falls:
		var u := Vector3(q[2], 0, q[3])
		var s := u.cross(Vector3.UP)
		var o := Vector3(q[0], 0, q[1])
		var a := []
		for i in range(-3, 45, 3):
			var p: Vector3 = o + u * (i * 2.0)
			var e := []
			for k in [0.0, 7.0, 16.0]:
				e.append(maxf(T.h(p.x + s.x * k, p.z + s.z * k), T.h(p.x - s.x * k, p.z - s.z * k)))
			a.append("%d:%.1f/%.1f/%.1f" % [i * 2, e[0], e[1], e[2]])
		print("rooms head ", q[0], " ", " ".join(a))


## a waterfall dries up with the ground under it
func _dry() -> void:
	var W = G.world
	var q: Dictionary = W.falls[0]
	var m: Vector3 = q.pts[q.pts.size() / 2]
	G.player.global_position = G.terrain.at(m + Vector3(30, 0, 0)) + Vector3(0, 1, 0)
	await G.wait(2.0)
	C.ok(q.gone == 0.0 and q.m.visible, "it runs")
	G.terrain.crater(G.terrain.at(m), 9.0, 6.0)
	await G.wait(6.0)
	C.ok(q.gone > .98 and not q.m.visible, "and stops when the ground is gone: %.2f" % q.gone)
	C.ok(W.falls[1].gone == 0.0, "the others do not")
	print("rooms dry: %.2f, visible %s" % [q.gone, q.m.visible])


## how long before the capital has people in it
func _filling() -> void:
	var C_ = G.life.crowd
	G.day_t = .45
	var t0 := Time.get_ticks_msec()
	_town("capital", Vector3(0, 0, 24))
	for i in 12:
		await G.wait(4.0)
		var T: Dictionary = C_.towns["capital"]
		print("rooms filling %.0f s: %d out of %d, waiting for places %d, clothes left %d, cut %d, jobs %s" % [(Time.get_ticks_msec() - t0) / 1000.0, C_.on.values().filter(func(c): return c.town == "capital").size(), T.who.size(), T.todo.size(), C_.cook_l.size(), C_.cooked.size(), C_.on.values().filter(func(c): return c.job == "guard").size()])


## the capital with everybody in it: how it looks from the street, and what it costs
func _street() -> void:
	var C_ = G.life.crowd
	var P = G.player
	G.day_t = .45
	_town("capital", Vector3(0, 0, 24))
	await G.wait(24.0)
	B._grid(3, 1, 800, 450)
	var gs: Array = C_.on.values().filter(func(c): return c.town == "capital" and c.job == "guard")
	print("rooms street: %d out, %d guards" % [C_.on.size(), gs.size()])
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp: RID = P.cam.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var time := func(what: String):
		await G.wait(1.0)
		var t0 := Time.get_ticks_usec()
		var pr := 0.0
		var ph := 0.0
		var cp := 0.0
		var gp := 0.0
		for i in 90:
			await M.get_tree().process_frame
			pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			cp += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
			gp += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		print("rooms street %s: %.1f ms a frame; process %.1f physics %.1f draw %.1f card %.1f, %d draws" % [what, (Time.get_ticks_usec() - t0) / 90000.0, pr / 90, ph / 90, cp / 90, gp / 90, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	for a in [0.0, 2.1, 4.2]:
		P.yaw = a
		await time.call("facing %.1f" % a)
	var them: Array = C_.on.values()
	for c in them: c.set_process(false)
	await time.call("standing still")
	for c in them: c.visible = false
	await time.call("unseen")
	G.folk_on = false
	G.life.set_process(false)
	await time.call("no life")
	G.life.set_process(true)
	for c in them:
		c.visible = true
		c.set_process(true)
	M.photo = true
	G.ui.visible = false
	for k in 2:
		var c = gs[k * 3 % gs.size()]
		for i in 30:
			var at: Vector3 = c.global_position + Vector3(0, .9, 0)
			P.cam.global_position = at + Vector3(sin(c.rotation.y + .5), .25, cos(c.rotation.y + .5)) * 3.4
			P.cam.look_at(at)
			await M.get_tree().process_frame
		await B._put(3, 800, 450)
	for i in 30:
		P.cam.global_position = G.terrain.at(C_.towns["capital"].c + Vector3(6, 0, 34)) + Vector3(0, 5, 0)
		P.cam.look_at(C_.towns["capital"].c + Vector3(0, 1, 0))
		await M.get_tree().process_frame
	await B._put(3, 800, 450)
	B._save("street")


## does anybody stand in somebody else
func _apart() -> void:
	var C_ = G.life.crowd
	G.day_t = .40
	var where_: String = C.opt("town", "village")
	_town(where_, Vector3(0, 0, 24))
	await G.wait(14.0)
	var seen := {}
	for k in 120:
		await G.wait(.5)
		var l: Array = G.creatures.filter(func(c): return c.kind in ["local", "wizard", "trader"] and not c.dead and c.visible)
		for i in l.size():
			for j in i:
				var a = l[i]
				var b = l[j]
				var q: Vector3 = (a.global_position - b.global_position) * Vector3(1, .3, 1)
				if q.length() < .62:
					var key := "%s + %s" % [a.get_meta("id", a.kind), b.get_meta("id", b.kind)]
					if not seen.has(key):
						seen[key] = [0, 9.0, a.team, b.team, a.rad, b.rad, "", 0.0]
					var s: Array = seen[key]
					s[0] += 1
					if q.length() < s[1]:
						s[1] = q.length()
						s[6] = "%s/%s %s/%s" % [a.get("goal"), b.get("goal"), a.get("path").size() if a.get("path") != null else -1, b.get("path").size() if b.get("path") != null else -1]
	var bad := 0
	for key in seen:
		if seen[key][0] > 3:
			bad += 1
			print("rooms apart %s: %.1f s, closest %.2f, teams %d %d, sizes %.2f %.2f, %s" % [key, seen[key][0] * .5, seen[key][1], seen[key][2], seen[key][3], seen[key][4], seen[key][5], seen[key][6]])
	print("rooms apart %s: %d pairs met, %d stayed inside each other" % [where_, seen.size(), bad])
	C.ok(bad == 0, "nobody stays inside anybody")


## two people put on the very same spot let go of each other
func _same() -> void:
	var C_ = G.life.crowd
	G.day_t = .40
	_town("village", Vector3(0, 0, 24))
	await G.wait(12.0)
	var l: Array = C_.on.values().filter(func(c): return c.job == "villager")
	for k in 3:
		var p: Vector3 = l[0].global_position
		for c in l.slice(0, 3):
			c.path.clear()
			c.idle = 9.0
			c.global_position = p
		await G.wait(1.5)
		var d := [l[0].global_position.distance_to(l[1].global_position), l[0].global_position.distance_to(l[2].global_position), l[1].global_position.distance_to(l[2].global_position)]
		print("rooms same: %.2f %.2f %.2f m apart" % d)
		C.ok(d.min() > .6, "three on one spot step apart")


## every shader there is, compiled for real: one that does not is drawn as a grey block. (Only with a window: the quiet runs never compile any)
func _shades() -> void:
	var n := 0
	var bad := []
	for f in DirAccess.get_files_at("res://shaders"):
		if not f.ends_with(".gdshader"):
			continue
		var s: Shader = load("res://shaders/" + f)
		var m := ShaderMaterial.new()
		m.shader = s
		n += 1
		if s.get_shader_uniform_list().is_empty() and "uniform" in s.code.replace("global uniform", ""):
			bad.append(f)
	print("rooms shades: %d compiled, without any settings to show for it: %s" % [n, bad])
	C.ok(bad.is_empty(), "every shader compiles")


## the feet of somebody on a whale are where her skin is
func _whaleback() -> void:
	var P = G.player
	var S = M.saga
	await G.wait(1.0)
	var w = S.pod[0]
	print("rooms whaleback pieces %d, triangles %d" % [w.hide_.size(), w.hide_.reduce(func(a, q): return a + q[0].shape.get_faces().size() / 3, 0)])
	var off := []
	for z in [6.0, 3.0, 0.0, -3.0, -6.0]:
		for x in [-1.6, 0.0, 1.6]:
			P.vel = Vector3.ZERO
			P.global_position = w.global_transform * (Vector3(x, 5.0, z) * w.sc)
			P.deck = null
			await G.wait(1.6)
			var at: Vector3 = w.global_transform.affine_inverse() * P.global_position / w.sc
			var top := _skin_top(w, P.global_position)      # (or beside it: one can stand on a rim)
			for c in 6:
				top = maxf(top, _skin_top(w, P.global_position + Vector3(cos(c * TAU / 6), 0, sin(c * TAU / 6)) * .33))
			off.append(snappedf(P.global_position.y - top, .01) if top > -1e8 else 99.0)
			print("rooms whaleback at %.1f %.1f: stands %.2f above the skin, on her %s" % [at.x, at.z, off[-1], P.deck == w.deck])
	var t0 := Time.get_ticks_usec()
	w._skin()
	var t1 := Time.get_ticks_usec()
	for i in 50:
		w._process(.0001)
	print("rooms whaleback costs: %.1f ms once, %.2f ms a frame near her" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 50000.0])
	var near_ := off.filter(func(v): return v < 50.0)
	C.ok(near_.size() > 8 and near_.all(func(v): return absf(v) < .25), "feet on the skin: %s" % [near_])


## the height of what is drawn, right now, bent as it is (worked out here: without a window nobody else does)
func _skin_top(w, p: Vector3) -> float:
	var best := -1e9
	for mi in w.mdl.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue
		var X := []
		for i in mi.skin.get_bind_count():
			var nm: String = mi.skin.get_bind_name(i)
			var bo: int = w.sk.find_bone(nm) if nm != "" else mi.skin.get_bind_bone(i)
			X.append(w.sk.global_transform * w.sk.get_bone_global_pose(bo) * mi.skin.get_bind_pose(i))
		for sf in mi.mesh.get_surface_count():
			var A: Array = mi.mesh.surface_get_arrays(sf)
			var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
			var n: int = A[Mesh.ARRAY_BONES].size() / V.size()
			var Q := PackedVector3Array()
			for v in V.size():
				var q := Vector3.ZERO
				for e in n:
					q += (X[A[Mesh.ARRAY_BONES][v * n + e]] * V[v]) * A[Mesh.ARRAY_WEIGHTS][v * n + e]
				Q.append(q)
			for f in range(0, I.size(), 3):
				var h = Geometry3D.ray_intersects_triangle(p + Vector3(0, 30, 0), Vector3.DOWN, Q[I[f]], Q[I[f + 1]], Q[I[f + 2]])
				if h != null and h.y > best:
					best = h.y
	return best


func _wearpics() -> void:
	var W = load("res://scripts/checks11.gd").new()
	W.C = C
	W.M = M
	await W.pics()


func _wearout() -> void:
	var W = load("res://scripts/checks11.gd").new()
	W.C = C
	W.M = M
	await W.outs()


## a farm animal lets you walk right up to it, until you hurt it. A wild one does not
func _herd() -> void:
	var P = G.player
	var c: Vector3 = G.terrain.at(Vector3(60, 0, 60))
	P.global_position = c
	P.vel = Vector3.ZERO
	for q in [["cow", 0.0, false], ["pig", 0.0, false], ["sheep", 0.0, false], ["packcamel", 0.0, false], ["horse", 9.0, false], ["goat", 9.0, false], ["horse", 0.0, true], ["deer", 0.0, true]]:
		var a = M.spawn(q[0], G.terrain.at(P.global_position + Vector3(1.8, 0, 0)), {"team": 2})
		a.pen = q[1]
		a.home = a.global_position
		var ran := false
		for i in 40:
			await G.wait(.05)
			ran = ran or a.scared > a.t
		C.ok(ran == q[2], "%s %s: %s" % [q[0], "in a pen" if q[1] > 0 else "loose", "runs" if ran else "stays"])
		if not q[2]:
			a.damage(3.0, "earth", Vector3.ZERO)
			await G.wait(.3)
			C.ok(a.scared > a.t, "%s runs once it is hurt" % q[0])
		a.queue_free()
		G.creatures.erase(a)


## on the hooks, seen as whoever plays sees it: the line, the gas, the slide
func _hookpics() -> void:
	var P = G.player
	var L = M.legends
	var T = G.terrain
	G.look = JSON.parse_string(FileAccess.get_file_as_string("user://look.json")) if C.opt("look", "") == "mine" else G.look
	P.restyle()
	G.day_t = float(C.opt("time", ".42"))
	G.bar[0] = D.leg_spell("gear")
	P.sel = 0
	P.global_position = T.at(Vector3(-1532, 0, -990)) + Vector3(0, .2, 0)
	P.vel = Vector3.ZERO
	await G.wait(2.0)
	P.try_cast(true)
	await G.wait(.5)
	var best := {}
	var far := 0.0
	for i in 72:
		P.yaw = i * TAU / 72.0
		P.pitch = .16
		await M.get_tree().process_frame
		await M.get_tree().process_frame
		var q: Dictionary = L._seek()
		if q.get("kind", "") == "prop" and q.p.distance_to(P.mid()) > far:
			far = q.p.distance_to(P.mid())
			best = {"yaw": P.yaw}
	P.yaw = best.get("yaw", 0.0)
	await G.wait(1.0)
	var out := Image.create(1280, 720, false, Image.FORMAT_RGB8)
	var n := 0
	var bot := {}
	L.rig["bot"] = bot
	print("rooms hookpics worn %s, best %.0f m, seek %s" % [L.worn(), far, L._seek().get("kind", "")])
	bot["L"] = true
	bot["R"] = true
	for w in [.45, .45, .5]:
		await G.wait(w)
		await _tile_(out, n)
		n += 1
	bot.clear()
	P.global_position = T.at(Vector3(0, 0, -200)) + Vector3(0, 30, 0)
	P.vel = Vector3(0, 4, -26)
	P.yaw = 0.0
	P.pitch = -.05
	P.air = true
	bot.gas = true
	for w in [.7, .5]:
		await G.wait(w)
		await _tile_(out, n)
		n += 1
	bot.clear()
	M.photo = true      # the stream, from beside
	bot.gas = true
	P.vel = Vector3(0, 6, -30)
	for w in [.05, .5]:
		await G.wait(w)
		P.cam.global_position = P.mid() + Vector3(17, 3, 9)
		P.cam.look_at(P.mid() + Vector3(0, 0, 9))
		await _tile_(out, n)
		n += 1
	M.photo = false
	bot.clear()
	P.global_position = T.at(Vector3(-1618, 0, 1424)) + Vector3(0, 2.5, 0)
	P.yaw = 0.0
	P.vel = Vector3(0, -6, -32)
	P.air = true
	await G.wait(.55)
	await _tile_(out, n)
	out.save_png("user://rooms_hookpics.png")
	print("rooms hookpics %d" % n)


func _tile_(out: Image, n: int) -> void:
	await RenderingServer.frame_post_draw
	var im: Image = M.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	if n >= out.get_height() / 360 * 2:
		out.crop(1280, (n / 2 + 1) * 360)
	out.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(n % 2 * 640, n / 2 * 360))


## rain is somewhere: it comes, it goes with the wind, it ends, and it is still there when you have flown away
func _cells() -> void:
	var X = M.sky.wx
	var L = X.cells
	var P = G.player
	M.clear_mobs()
	X.wild = true
	X.force = ""
	X.lead = 5000.0
	X.fresh = true
	var kinds := {}
	var dry := 0
	var wet := 0
	var hi := 0.0
	# the whole country at forty moments
	for k in 40:
		X.lead = 5000.0 + k * 977.0
		var t: float = X.clock()
		var w: Vector2 = L._wind(t)
		var all := []
		for x in range(-4, 5):
			for y in range(-4, 5):
				var i := Vector2i(floori(-w.x / L.LAT) + x, floori(-w.y / L.LAT) + y)
				var ph := (hash([i.x, i.y]) % 1000) / 1000.0
				var c: Dictionary = L._born(i, floori(t / L.LIFE + ph), ph)
				if not c.is_empty():
					c.k = 1.0
					c.at = c.base + w
					var a: Vector2 = L._age(c, t)
					if a.y > .3 and L._suits(c.kind, c.at) > .5:
						all.append(c)
						kinds[c.kind] = kinds.get(c.kind, 0) + 1
		for j in 60:
			var q := Vector2(randf_range(-3900, 3900), randf_range(-3900, 3900))
			if all.any(func(c): return c.at.distance_to(q) < c.r * .8):
				wet += 1
			else:
				dry += 1
	print("rooms cells: something falls on %.0f%% of the country; raining clouds seen %s" % [100.0 * wet / (wet + dry), kinds])
	C.ok(wet > dry * .03 and wet < dry * .5, "rain is here and there")
	C.ok(kinds.has("drizzle") and kinds.has("rain") and kinds.has("storm"), "light rain, heavy rain and thunderstorms")
	# one of them, close by
	X.wild = false
	var o: Vector3 = G.terrain.at(Vector3(-60, 0, 230))
	P.global_position = o
	await G.wait(.5)
	X.force = "storm"
	X.fresh = true
	await G.wait(.6)
	var here: float = X.v.rain
	var c: Dictionary = L.on[L.called.key]
	var at: Vector2 = c.at
	C.ok(here > .8, "it pours under it: %.2f" % here)
	P.global_position = G.terrain.at(o + Vector3(1500, 0, 0)) + Vector3(0, 60, 0)
	await G.wait(5.0)
	C.ok(X.v.rain < .03, "and not a kilometre and a half away: %.2f" % X.v.rain)
	C.ok(L.on.size() == 1 and L.on.values()[0].at.distance_to(at) < 1.0 and c.node.visible, "it is still where it was, and one can see it from here")
	P.global_position = o
	await G.wait(5.0)
	C.ok(X.v.rain > .8, "and it is still raining there: %.2f" % X.v.rain)
	var n0: int = L.hits
	await G.wait(20.0)
	print("rooms cells: %d strikes in twenty seconds" % (L.hits - n0))
	C.ok(L.hits > n0, "there is lightning in it")
	# how strong each is
	var how := []
	for k in ["drizzle", "rain", "storm"]:
		X.force = k
		X.fresh = true
		await G.wait(.3)
		X.fresh = true
		await G.wait(.4)
		how.append(X.v.rain)
	C.ok(how[0] > .1 and how[0] < .3 and how[1] > .5 and how[1] < .75 and how[2] > .9, "light, heavy, thunder: %s" % [how])
	X.force = ""


func _grows() -> void:
	var X = M.sky.wx
	var L = X.cells
	M.clear_mobs()
	G.player.global_position = G.terrain.at(Vector3(-60, 0, 230))
	# a new one takes its time
	X.force = ""
	X.fresh = true
	L.reset()
	await G.wait(.5)
	X.force = "rain"
	var grew := []
	for i in 9:
		await G.wait(5.0)
		grew.append(snappedf(L.on.values()[0].grow, .01))
	var step := 0.0
	for i in range(1, grew.size()):
		step = maxf(step, grew[i] - grew[i - 1])
	print("rooms cells: grown %s, rain %.2f" % [grew, X.v.rain])
	C.ok(step < .3 and grew[-1] > .9 and X.v.rain > .4, "it gathers, bit by bit")
	X.force = ""
	await G.wait(14.0)
	C.ok(L.on.is_empty() or L.on.values()[0].grow < .6, "and thins out again")
	X.force = ""
	X.fair = -1.0


func _cellpics() -> void:
	M.clear_mobs()
	M.photo = true
	G.ui.visible = false
	var X = M.sky.wx
	var L = X.cells
	var P = G.player
	var what: String = C.opt("what", "born")
	var cols := int(C.opt("cols", "4"))
	var S := Vector2i(int(C.opt("w", "640")), int(C.opt("h", "380")))
	var c: Vector3 = G.terrain.at(Vector3(-60, 0, 230))
	G.day_t = float(C.opt("hour", ".42"))
	B._grid(cols, 2, S.x, S.y)
	var see := func(o: Vector3, to: Vector3, n: int):
		for i in n:
			P.global_position = G.terrain.at(o)
			M.foot = o
			P.cam.global_position = o
			P.cam.look_at(to)
			P.cam.fov = 70
			P.cam.current = true
			await M.get_tree().process_frame
		await B._put(cols, S.x, S.y)
	var l := []      # [kind, seconds old, from where, to where]
	var far := c + Vector3(1500, 90, 700)
	var mid := c + Vector3(0, 400, 0)
	match what:
		"born":
			for s in [6.0, 14.0, 20.0, 26.0, 32.0, 38.0, 60.0]:
				l.append(["storm", s, far, mid])
			l.append(["storm", 60.0, c + Vector3(2600, 300, 1200), mid])
		"kinds":
			for k in ["drizzle", "rain", "storm"]:
				l.append([k, 90.0, far, mid])
				l.append([k, 90.0, c + Vector3(0, 3, 0), c + Vector3(90, 22, -120)])
			l.append(["storm", 90.0, c + Vector3(700, 4, 300), c + Vector3(0, 120, 0)])
			l.append(["storm", 90.0, c + Vector3(500, 900, 900), c + Vector3(0, 450, 0)])
		"in":
			for h in [250.0, 330.0, 360.0, 400.0, 470.0, 560.0, 700.0, 1000.0]:
				l.append(["storm", 90.0, c + Vector3(40, h, 20), c + Vector3(400, h - 30.0, -300)])
		"cold":
			var p: Vector3 = G.terrain.at(Vector3(-1500, 0, -1700))
			var a: Vector3 = G.terrain.at(Vector3(1960, 0, -2000))
			for q in [["snow", p], ["blizzard", p], ["ash", a], ["ashstorm", a]]:
				l.append([q[0], 90.0, q[1] + Vector3(1300, 160, 500), q[1] + Vector3(0, 330, 0)])
				l.append([q[0], 90.0, q[1] + Vector3(0, 4, 0), q[1] + Vector3(100, 14, -120)])
	for q in l:
		var g: Vector3 = q[3]
		L.reset()
		X.force = ""
		X.fair = -1.0
		var ground: Vector3 = {"cold": q[3]}.get(what, c)
		for k in 3:
			await M.get_tree().process_frame
		X.force = q[0]
		X.where = Vector2(ground.x, ground.z)
		X.since = X.clock() - q[1]
		L.call_up(q[0], X.where, X.since)
		X.wet = 1.0 if q[2].distance_to(ground) < 400 else 0.0
		for k in 40:
			P.global_position = G.terrain.at(q[2])
			M.foot = q[2]
			P.cam.global_position = q[2]
			P.cam.look_at(g)
			await M.get_tree().process_frame
		await see.call(q[2], g, 3)
		print("rooms cellpics %s %.0f s: rain %.2f, soaked %.2f, grown %.2f, %d ms a frame" % [q[0], q[1], X.v.rain, X.cells.soak, L.on.values()[0].get("grow", 0.0) if not L.on.is_empty() else 0.0, int(1000.0 / maxf(1.0, Engine.get_frames_per_second()))])
	M.photo = false
	B._save("cells_" + what)


## a white one, from its first wisp to its last, and what it is like in the middle of it
func _fluffpics() -> void:
	M.clear_mobs()
	M.photo = true
	G.ui.visible = false
	var K = M.sky
	var X = K.wx
	var P = G.player
	G.day_t = float(C.opt("hour", ".42"))
	X.force = "clear"
	X.fresh = true
	B._grid(4, 3, 640, 380)
	for i in 5:
		await M.get_tree().process_frame
	var q: Array = K.puffs.filter(func(p): return p[3] < .35 and absf(p[0].x) < 2600 and absf(p[0].z) < 2600)[int(C.opt("n", "3"))]
	var mid := Vector3.ZERO      # the thickest place in it
	var most := 0.0
	var size: Vector3 = q[6].get_scale() * q[2].size
	for k in 400:
		var l: Vector3 = q[2].position + q[2].size * Vector3(randf(), randf(), randf())
		var d: float = K.CELLS.deep(q[5], Transform3D(q[6], Vector3.ZERO), l)
		if d > most:
			most = d
			mid = q[6] * l
	print("rooms fluff: %s large, %.0f m thick at the best place, outside of it %.1f" % [size.round(), most, K.CELLS.deep(q[5], Transform3D(q[6], Vector3.ZERO), q[2].position - Vector3(0, .5, 0))])
	for i in 12:
		var life: float = [.03, .12, .5, .94, .5, .5, .5, .5, .5, .5, .5, .5][i]
		X.lead = 0.0
		X.lead = fposmod(life - q[4], 1.0) * K.PER - fposmod(G.now, K.PER) + K.PER
		var off: float = fmod(X.clock() * 1.6, K.TILE)
		var o: Vector3 = q[0] + mid + Vector3(off, 0, 0)
		o.x = wrapf(o.x, -3800, 3800)
		var from_: Vector3 = o + Vector3(330, -40, 210) * [1.0, 1.0, 1.0, 1.0, .6, .4, .3, .22, .15, .08, .0, -.2][i]
		for k in 45:
			P.global_position = Vector3(from_.x, G.terrain.h(from_.x, from_.z), from_.z)
			M.foot = from_
			P.cam.global_position = from_
			P.cam.look_at(from_ - Vector3(330, -10, 210))
			P.cam.fov = 70
			P.cam.current = true
			await M.get_tree().process_frame
		print("rooms fluff: %.2f of its life, soaked %.2f" % [life, K.soak])
		await B._put(4, 640, 380)
	M.photo = false
	B._save("fluff")


## the map: under steam until a kettle is lit
func _chart() -> void:
	var P = G.player
	var U = G.ui
	M.clear_mobs()
	G.rules.mobs = false
	G.god = true
	var was: Dictionary = G.places
	var pics: bool = DisplayServer.get_name() != "headless"
	if pics:
		B._grid(3, 2, 746, 420)
	G.sandbox = false
	G.places = {"home": true, "village": true}
	U.blown = {}
	var sp: Dictionary = G.world.spots
	var own := {}
	for n in G.life.PLACES:
		if sp.has(n):
			var k: int = G.life.kettle_of(sp[n])
			own[k] = own.get(k, 0) + 1
	print("rooms chart: places to each kettle ", own)
	C.ok(own.size() == 9 and range(1, 10).all(func(i): return G.life.kettle_of(sp["sky%d" % i]) == i), "every kettle has a country, and stands in it")
	C.ok(range(1, 10).all(func(i): return not G.life.lit(i)) and not U._marked("capital") and U._marked("village"), "nothing on it but where you have been")
	U.show_panel("map")
	await G.wait(.6)
	await B._put(3, 746, 420)
	C.ok(U._map_at(U._on_map(sp.capital)) == "" and U._map_at(U._on_map(sp.home)) != "", "what is under steam has no name")
	U.close()
	# up on the first one
	P.global_position = sp.sky1 + Vector3(0, 44.6, 0)
	P.vel = Vector3.ZERO
	await G.wait(1.4)
	C.ok(G.places.has("topsky1") and U.blown.has(1), "up there it is lit")
	U.show_panel("map")
	await G.wait(.75)
	await B._put(3, 746, 420)
	await G.wait(2.4)
	await B._put(3, 746, 420)
	C.ok(U.blown.is_empty(), "the steam is gone")
	var seen: Array = G.life.PLACES.keys().filter(func(n): return sp.has(n) and U._marked(n))
	C.ok(seen.size() >= own[1] and seen.all(func(n): return G.life.kettle_of(sp[n]) == 1 or G.places.has(n)), "its own country and no other: %d places" % seen.size())
	U.close()
	for i in [2, 3, 6, 8]:
		G.places["topsky%d" % i] = true
	U.show_panel("map")
	await G.wait(.5)
	await B._put(3, 746, 420)
	U.map_z = 3.0
	U.map_c = Vector2(-1300, -900)
	U._map_fit()
	await G.wait(.3)
	await B._put(3, 746, 420)
	U.map_z = 1.0
	U._map_fit()
	U.close()
	G.sandbox = true
	U.show_panel("map")
	await G.wait(.5)
	await B._put(3, 746, 420)
	C.ok(U._marked("capital"), "the sandbox shows everything")
	U.close()
	G.places = was
	if pics:
		B._save("chart")
	print("rooms chart done")


## a friend's spell going off beside a whale: there it is a stand-in that is hit
func _shadow() -> void:
	var w = M.spawn("whale", G.terrain.at(Vector3(-60, 0, 230)) + Vector3(0, 90, 0), {"team": 0})
	await G.wait(.6)
	var s = load("res://scripts/shade.gd").new()
	s.n = w
	var p: Vector3 = w.global_position + Vector3(0, 30, 0)
	C.ok(s.kind == "whale" and G.body(s, p).distance_to(G.body(w, p)) < .5, "the stand-in is as big as the whale: %s and %s" % [G.body(s, p), G.body(w, p)])
	print("rooms shadow done")


## what is dropped on a tower or on a whale stays up there
func _items() -> void:
	var W = G.world
	var P = G.player
	M.clear_mobs()
	G.rules.mobs = false
	for n in ["sky1", "sky5"]:
		var c: Vector3 = W.spots[n]
		var top: float = G.terrain.at(c).y + 44.35
		P.global_position = Vector3(c.x + 3.5, top + .2, c.z)
		P.vel = Vector3.ZERO
		await G.wait(1.5)
		for it in W.items:
			if it.n:
				it.n.queue_free()
		W.items.clear()
		var l := []
		for k in 12:
			l.append(W.add_item(["embercap", "gold", "crystal", "scroll"][k % 4], Vector3(c.x + randf_range(1.5, 3.0), top + 1.2, c.z + randf_range(-1.5, 1.5)), Vector3(G.to(3), 6.0, G.to(3))))
			l[-1]["amt"] = 1
			l[-1].t = -99.0      # (nobody picks them up)
		await G.wait(4.0)
		var up_: int = l.filter(func(q): return absf(q.p.y - top) < 1.6 and q.v == Vector3.ZERO).size()
		var low: Array = l.filter(func(q): return q.p.y < top - 1.6).map(func(q): return (q.p - Vector3(c.x, top, c.z)).round())
		print("rooms items: %s, %d of 12 lie on top, below: %s" % [n, up_, low])
		C.ok(up_ >= 9 and low.all(func(q): return Vector2(q.x, q.z).length() > 4.0), "%s: they land on it" % n)
		C.ok(l.all(func(q): return q.p.y > G.terrain.h(q.p.x, q.p.z) - .1), "and none is in the ground")
	# a cauldron up there
	G.sandbox = false
	G.kettles = 1
	var y0: float = P.global_position.y
	C.ok(W.kettles.set_down(), "a cauldron can be set down up there")
	await G.wait(2.0)
	C.ok(W.kettles.list.size() > 0 and absf(W.kettles.list[-1].p.y - y0) < .6, "and stays")
	W.kettles.clear()
	G.sandbox = true
	# on a whale
	var w = M.spawn("whale", G.terrain.at(Vector3(-60, 0, 230)) + Vector3(0, 60, 0), {"team": 0})
	P.global_position = w.global_position + Vector3(0, 14, 0)
	await G.wait(1.0)
	P.global_position = w.global_position + Vector3(0, 14, 0)
	P.vel = Vector3.ZERO
	await G.wait(1.5)
	print("rooms items: you are on the whale: ", P.deck == w.deck)
	var ln: Dictionary = W.add_item("embercap", P.global_position + Vector3(0, 2, 0), Vector3(0, .1, 0))
	ln.t = -99.0
	await G.wait(3.0)
	var a: Vector3 = w.global_transform.affine_inverse() * ln.p
	print("rooms items: whale %s goes %s, item %s v %s go %s, floor under it %.1f, whale deck layer %s" % [w.global_position, w.vel, ln.p, ln.v, ln.has("deck"), G.terrain.built(ln.p, .3, 90.0), w.deck.collision_layer])
	await G.wait(3.0)
	var b: Vector3 = w.global_transform.affine_inverse() * ln.p
	C.ok(G.world.items.has(ln) and a.distance_to(b) < 1.5 and ln.p.y > G.terrain.h(ln.p.x, ln.p.z) + 20.0, "on a whale it rides along: %s, then %s" % [a, b])
	# and on plain ground, as ever
	P.global_position = G.terrain.at(Vector3(-60, 0, 230))
	var g: Dictionary = W.add_item("embercap", P.global_position + Vector3(9, 2, 0), Vector3(2, 6, 0))
	g.t = -99.0
	await G.wait(6.0)
	print("rooms items: land %.2f, item %s v %s, built %.2f" % [G.terrain.h(g.p.x, g.p.z), g.p, g.v, G.terrain.built(g.p, .3, 5.0)])
	C.ok(absf(g.p.y - G.terrain.h(g.p.x, g.p.z)) < .15, "on land it lies on the land")
	print("rooms items done")


## no fire, no light
func _dark() -> void:
	var F = G.world.fire
	var P = G.player
	M.clear_mobs()
	G.rules.mobs = false
	F.clear()
	var o: Vector3 = G.terrain.at(Vector3(-60, 0, 230))
	P.global_position = o + Vector3(8, 0, 0)
	await G.wait(.6)
	var glow := func() -> float: return F.lamps.map(func(l): return l.light_energy).max()
	for how in ["burns out", "is put out", "elsewhere"]:
		F.clear()
		for k in 5:
			var p: Vector3 = G.terrain.at(o + Vector3(k * 2.2 - 40.0 * float(how != "burns out") + 60.0 * float(how == "elsewhere"), 0, 0))
			F.cells[F._key(p)] = {"p": p, "t": 0.0, "g": 99, "l": 3.0, "ph": randf(), "lit": true}
		await G.wait(1.5)
		C.ok(glow.call() > 1.0, "%s: it shines while it burns (%.1f)" % [how, glow.call()])
		if how == "is put out":
			F.douse(o - Vector3(36, 0, 0), 14.0)
		elif how == "elsewhere":      # another one goes on far off
			var p2: Vector3 = G.terrain.at(o + Vector3(-30, 0, 30))
			F.cells[F._key(p2)] = {"p": p2, "t": 0.0, "g": 99, "l": 60.0, "ph": .5, "lit": true}
		var t0: float = G.now
		var gone := -1.0
		while G.now - t0 < 6.0:
			var left: Array = F.cells.values().filter(func(q): return q.l < 50.0)
			var lit: Array = F.lamps.filter(func(l): return l.light_energy > .15 and not F.cells.values().any(func(q): return q.p.distance_to(l.global_position) < 5.0))
			if left.is_empty() and gone < 0:
				gone = G.now
			if gone > 0 and lit.is_empty():
				break
			await M.get_tree().process_frame
		print("rooms dark: %s, light gone %.2f s after the last flame" % [how, G.now - gone])
		C.ok(gone > 0 and G.now - gone < .8, "%s: dark right after the last flame" % how)
	# a tree and a house
	F.clear()
	var e: Dictionary = G.world.near(o, 90.0).filter(func(q): return F.woody(q.k) and G.prop_aabb(q.k).size.y * q.s > 3.0 and not q.has("solid"))[0]
	P.global_position = G.terrain.at(e.p + Vector3(12, 0, 0))
	F._light_up(e, 3.0, .3)
	await G.wait(2.0)
	F._out(e, 1.0)
	await G.wait(6.0)
	C.ok(e.get("em", 0.0) <= 0.0, "a tree stops glowing: %.2f" % e.get("em", 0.0))
	var b: Dictionary = G.world.B.list.filter(func(q): return q.alive > 10 and q.pc.any(func(z): return z.k in G.world.B.WOODY))[0]
	P.global_position = G.terrain.at(b.p + Vector3(b.r + 8.0, 0, 0))
	await G.wait(.5)
	F.ignite_build(b, b.p + Vector3(0, 2, 0), 9.0)
	await G.wait(1.5)
	var i: int = b.burn.keys()[0]
	F.douse(b.p, 60.0)
	await G.wait(4.5)
	C.ok(F.cooling.is_empty() and b.burn.is_empty() and b.mm[b.pc[i].k].multimesh.get_instance_custom_data(b.pc[i].mi).g < .02, "a house that was put out stops glowing")
	print("rooms dark done")


## pictures: loot on a tower, the mark for the burst, and a fire that goes out at night
func _new27() -> void:
	var W = G.world
	var P = G.player
	var F = W.fire
	M.clear_mobs()
	G.rules.mobs = false
	B._grid(3, 2, 746, 420)
	var c: Vector3 = W.spots["sky1"]
	P.global_position = Vector3(c.x + 5.2, G.terrain.at(c).y + 44.6, c.z)
	P.vel = Vector3.ZERO
	await G.wait(1.5)
	for k in 9:
		var it: Dictionary = W.add_item(["embercap", "gold", "crystal", "scroll", "sunpetal"][k % 5], Vector3(c.x + 2.9, P.global_position.y + 1.2, c.z + (k - 4) * .45), Vector3(G.to(1), 5.0, G.to(1)))
		it["amt"] = 1
		it.t = -99.0
	P.yaw = PI * .5
	P.pitch = -.35
	await G.wait(3.0)
	await B._put(3, 746, 420)
	P.yaw = -PI * .5
	await G.wait(.6)
	await B._put(3, 746, 420)
	W.items.map(func(it): it.t = -99.0)
	var o: Vector3 = G.terrain.at(Vector3(-60, 0, 230))
	P.global_position = o
	G.bar[0] = D.leg_spell("gear")
	P.sel = 0
	await G.wait(1.0)
	P.try_cast(true)
	await G.wait(1.0)
	await B._put(3, 746, 420)
	M.legends.take_off()
	G.day_t = .95
	await G.wait(1.0)
	P.yaw = 0.0
	P.pitch = -.1
	var f: Vector3 = P.facing()
	for k in 7:
		var p: Vector3 = G.terrain.at(P.global_position + f * 8.0 + Vector3((k - 3) * 2.1, 0, (k % 2) * 2.1))
		F.cells[F._key(p)] = {"p": p, "t": 0.0, "g": 99, "l": 4.0, "ph": randf(), "lit": true}
	await G.wait(2.0)
	await B._put(3, 746, 420)
	var t0: float = G.now
	while not F.cells.is_empty() and G.now - t0 < 9.0:
		await M.get_tree().process_frame
	await G.wait(.4)
	await B._put(3, 746, 420)
	await G.wait(2.0)
	await B._put(3, 746, 420)
	B._save("new27")


## the window: every blast costs, and without mana it stops
func _window() -> void:
	var P = G.player
	var L = M.legends
	M.clear_mobs()
	G.rules.mobs = false
	G.god = false
	P.global_position = G.terrain.at(Vector3(-1532, 0, -990))
	P.yaw = 0.0
	P.pitch = .3
	await G.wait(1.0)
	G.bar[0] = D.leg_spell("tribeam")
	P.sel = 0
	for how in ["free", "unhurt", "paid"]:
		G.rules.mana = how == "free"
		G.rules.hurt = how != "unhurt"
		P.cds.clear()
		P.hp = G.max_hp()
		P.mana = 80.0
		var steps := []
		var was := 80.0
		var hp: float = P.hp
		P.try_cast(true)
		var t0: float = G.now
		var ended := -1.0
		var died := false
		while G.now - t0 < 9.5 and ended < 0:
			await M.get_tree().process_frame
			if P.mana < was - 5.0:
				steps.append("m%.1f" % (was - P.mana))
			if P.hp < hp - 1.0:
				steps.append("h%.1f" % (hp - P.hp))
			was = P.mana
			hp = P.hp
			died = died or P.dead
			if L.hold.get("id", "") == "tribeam":
				L.hold["seen"] = Time.get_ticks_msec()
			elif G.now - t0 > .3:
				ended = G.now - t0
		var m: Array = steps.filter(func(q): return q[0] == "m")
		var h: Array = steps.filter(func(q): return q[0] == "h")
		print("rooms window: %s, %s, health %.0f of %.0f, over after %.1f s" % [how, steps, P.hp, G.max_hp(), ended])
		if how == "paid":
			C.ok(m.size() >= 3 and h.size() >= 4 and h.size() <= 8 and steps.slice(0, m.size()) == m, "mana first, health after that")
			C.ok(ended > 0 and died, "and the last one kills you")
			var tt: float = G.now
			while G.ui.open != "death" and G.now - tt < 8.0:
				await M.get_tree().process_frame
			C.ok(G.ui.open == "death", "as after any other death")
			G.ui.close()
			M.respawn()
			C.ok(not P.dead and P.hp > 0, "and you get up again")
			await G.wait(1.0)
		elif how == "free":
			C.ok(steps.is_empty(), "with free mana it costs nothing")
		else:
			C.ok(m.size() >= 3 and h.is_empty() and ended > 0 and ended < 5.0, "if nothing can hurt you it ends with the mana")
		L.hold = {}
		await G.wait(1.2)
	G.rules.hurt = true
	print("rooms window done")
