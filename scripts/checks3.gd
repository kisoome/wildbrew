extends Node
## Two copies of the game on one computer. "part=neth_X port=N" hosts and leads, "part=netc_X port=N" joins and obeys.
signal back(v)
var c
var M
var spot := Vector3(22, 0, -20)
var hit_ := false
var T:
	get:
		return G.terrain


@rpc("any_peer", "call_remote", "reliable", 1)
func ask_(k: String, a: Array) -> void:
	var from := multiplayer.get_remote_sender_id()
	var v = await call("c_" + k, a)
	if multiplayer.multiplayer_peer != null and from in multiplayer.get_peers():
		ans_.rpc_id(from, [v])


@rpc("any_peer", "call_remote", "reliable", 1)
func ans_(v: Array) -> void:
	back.emit(v[0])


func ask(k: String, a := []):
	ask_.rpc_id(G.net.other, k, a)
	return await back


func ask_to(id: int, k: String, a := []):
	ask_.rpc_id(id, k, a)
	return await back


func ok(b: bool, m: String) -> void:
	c.ok(b, m)


func go(c_, M_, part: String) -> void:
	c = c_
	M = M_
	G.net.port = int(c.opt("port", "24680"))
	if part.begins_with("netc"):   # a bad line can sit in between
		G.net.port = int(c.opt("via", str(G.net.port)))
	var kind := part.get_slice("_", 1)
	await G.wait(.3)
	if part.begins_with("netc"):
		G.net.nick = "Guest"
		await G.wait(float(c.opt("late", "0")))
		for i in 140:
			if G.net.live:
				break
			if not G.net.joining:
				G.net.join(c.opt("ip", "127.0.0.1"))
			await G.wait(.4)
		c.ok(G.net.live and G.net.client, "guest got in")
		while not has_meta("done"):
			await G.wait(.2)
		c.finish(M)
		return
	G.net.nick = "Host"
	if kind == "loop" and c.opt("pics", "0") == "1":
		G.ui.show_panel("title")
		await G.wait(1.5)
		await c.snap(M, "l_title")
		G.ui.pick_.times = 0
	if kind == "photo":
		await G.wait(1.0)
		await c.snap(M, "net_title")
		G.ui.show_panel("friend")
		await G.wait(.3)
		await c.snap(M, "net_menu")
	G.ui._open_door("new" if kind in ["story", "saga", "match", "flee", "update25", "wires26"] else "arena" if kind == "loop" else "sandbox")   # the same buttons a player presses
	if kind in ["story", "saga", "update25", "wires26"]:   # nothing wanders into the test
		G.rules.mobs = false
	ok(G.net.hosting and M.playing, "door opens")
	if kind == "luna":
		G.day_t = .0
		G.main.sky.lost(true)
	if kind == "cuts":   # one that was there before the guest came
		put(Vector3(671, 0, -135))
		c_stroke([-.42, .16, .36, .20])
	for i in 200:
		if G.net.live:
			break
		await G.wait(.2)
	ok(G.net.live and not G.net.client, "a guest arrives")
	if G.net.live:
		await G.wait(1.5)
		await call(kind)
		if G.net.live:
			for id in G.net.pals:
				ask_.rpc_id(id, "bye", [])
			await G.wait(.6)
	c.finish(M)


# ------------------------------------------------------------ what the guest does when asked
func c_bye(_a): set_meta("done", 1)


func c_who(_a) -> Dictionary:
	return {"client": G.net.client, "sandbox": G.sandbox, "rules": G.rules, "day": G.day, "day_t": G.day_t, "n": G.creatures.filter(func(q): return q.kind != "player").size(), "folk": G.life.folk.size(), "pal": G.net.pal_name, "p": G.player.global_position, "pal_p": G.net.pal.global_position, "hp": G.player.hp, "max": G.max_hp(), "dead": G.player.dead, "open": G.ui.open, "score": G.net.score, "st": G.player.st.keys(), "vel": G.player.vel, "own_day": G.net.own_day}


func c_land(_a) -> Dictionary:
	return land()


func c_mobs(_a) -> Dictionary:
	return mobs()


func c_put(a) -> void:
	put(a[0])


func c_heal(_a) -> void:
	fix()


func c_cast(a):
	return await cast(a[0], a[1], a[2] if a.size() > 2 else 1)


func c_hurt_near(a):
	var q = G.magic.nearest(a[0], 40, 0, [])
	if q == null:
		return 0.0
	return q.damage(float(a[1]), "fire")


func c_tame(a):
	var q = G.net.who(a[0])
	if q == null:
		return false
	q.befriend(60.0)
	return true


func c_rules(a) -> void:
	var r: Dictionary = G.rules.duplicate()
	for k in a[0]:
		r[k] = a[0][k]
	G.net.set_rules(r)
	await G.wait(.3)


func c_panel(a) -> void:
	G.ui.show_panel(a[0])
	await G.wait(.2)
	G.ui.close()


func c_up(_a) -> void:
	M.respawn(true)
	await G.wait(.3)


## walk out, find the door still open, walk back in
func c_leave(_a) -> void:
	G.net.stop()
	M.to_title()
	await G.wait(2.0)
	G.net.join("127.0.0.1")
	for i in 60:
		await G.wait(.2)
		if G.net.live:
			break
	c.ok(G.net.live, "guest gets back in")
	for i in 100:   # until the host closes up
		await G.wait(.2)
		if not G.net.live:
			break
	c.ok(not G.net.live and not G.net.client and not M.playing, "host closed: back at the title")
	c.ok(G.day == G.net.own_day or not M.playing, "own calendar kept")
	set_meta("done", 1)


func c_dealt(_a):
	return [G.magic.dealt, G.net.hits, G.net.pal.hp, G.net.pal.global_position, G.player.global_position]


# ------------------------------------------------------------ helpers for both
func put(p: Vector3) -> void:
	G.player.global_position = G.terrain.at(p) + Vector3(0, .2, 0)
	G.player.vel = Vector3.ZERO


func fix() -> void:
	var P = G.player
	if P.dead:
		P.revive()
	P.hp = G.max_hp()
	P.shield = 0
	P.st.clear(); P.states.clear(); P.buffs.clear(); P.cds.clear()
	P.free_t = -9.0
	P.ghost_t = 0


## cast the way a player does, through the hotbar
func cast(s: Dictionary, at_: Vector3, times := 1):
	var P = G.player
	G.bar[0] = s
	P.sel = 0
	P.cds.clear()
	P.st.clear()
	var to_: Vector3 = at_ - P.mid()   # look at them, as anyone would
	P.yaw = atan2(-to_.x, -to_.z)
	P.pitch = 0.0
	await M.get_tree().physics_frame
	await M.get_tree().physics_frame
	for i in 4:   # the crosshair on them, not just the nose
		look(at_)
		await M.get_tree().physics_frame
	for i in times:
		P.mana = 9999
		P.cds.clear()
		P.aim = at_
		P.try_cast(true)
		await G.wait(.1 if s.form == "beam" else .25)
	if s.get("leg", "") in P.CHARGED:   # you float up while it grows: keep them in sight until it goes
		var t := 0.0
		while t < 1.6:
			look(at_)
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
	return true


func look(at_: Vector3) -> void:
	var d: Vector3 = at_ - G.player.cam.global_position
	if Vector2(d.x, d.z).length() > 1.0:
		G.player.yaw = atan2(-d.x, -d.z)
		G.player.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 1.2)


func land() -> Dictionary:
	var h := PackedFloat32Array()
	for z in range(-60, 61, 2):
		for x in range(-60, 61, 2):
			h.append(G.terrain.h(spot.x + x, spot.z + z))
	var off := PackedInt32Array()
	for e in G.world.props:
		if not e.on and not e.has("gone"):
			off.append(e.id)
	off.sort()
	var al := PackedInt32Array()
	for b in G.world.B.list:
		al.append(b.alive)
	var cv := {}   # everything with a roof: what is left of every block of rock
	var V = G.terrain.caves
	for k in V.bl:
		var s := 0.0
		for v in V.bl[k]:
			s += v
		cv[k] = s
	return {"h": h, "off": off, "al": al, "cv": cv, "gaps": G.terrain.slabs.seams.map(func(q): return Vector3(q.K.e + q.K.n).snapped(Vector3.ONE * .1))}


func mobs() -> Dictionary:
	var o := {}
	for q in G.creatures:
		if q.kind != "player" and not q.dead:
			o[q.nid] = [q.kind, q.global_position, q.hp, q.team, q.own_, q.friend, q.visible]
	return o


func same_land(what: String) -> void:
	await G.wait(1.2)
	var a := land()
	var b: Dictionary = await ask("land")
	var worst := 0.0
	var n := 0
	for i in a.h.size():
		var d: float = absf(a.h[i] - b.h[i])
		worst = maxf(worst, d)
		n += int(d > .3)
	ok(n < 12, "%s: ground differs in %d of %d places, worst %.2f m" % [what, n, a.h.size(), worst])
	var c := 0
	for k in a.cv:
		c += int(not b.cv.has(k) or absf(b.cv[k] - a.cv[k]) > 40.0)
	for k in b.cv:
		c += int(not a.cv.has(k))
	ok(c == 0, "%s: %d of %d hollow blocks differ" % [what, c, a.cv.size()])
	var x := 0
	for i in a.off:
		x += int(not b.off.has(i))
	for i in b.off:
		x += int(not a.off.has(i))
	ok(x <= 1 + a.off.size() / 25, "%s: trees and rocks differ by %d (host %d gone, guest %d)" % [what, x, a.off.size(), b.off.size()])
	var y := 0
	for i in a.al.size():
		y += absi(a.al[i] - b.al[i])
	ok(y <= 6, "%s: house pieces differ by %d" % [what, y])
	ok(a.gaps == b.gaps, "%s: the same gaps on both: %d and %d" % [what, a.gaps.size(), b.gaps.size()])
	print(what, ": gaps ", a.gaps.size(), ", worst ground ", worst, ", props off ", a.off.size(), "/", b.off.size(), ", houses differ ", y)


func same_mobs(what: String) -> void:
	await G.wait(.6)
	var a := mobs()
	var b: Dictionary = await ask("mobs")
	var miss := 0
	var far := 0.0
	var near := 0
	for k in a:
		if not b.has(k):
			miss += 1
		elif G.net.gap(a[k][1]) < 90:
			near += 1
			far = maxf(far, a[k][1].distance_to(b[k][1]))
			if a[k][1].distance_to(b[k][1]) > 1.5:
				var z = G.net.who(k)
				print(what, ": off: ", a[k], " there ", b[k], " now ", z.global_position if z != null else null, " v ", z.vel if z != null else null)
	var extra := 0
	for k in b:
		extra += int(not a.has(k))
	ok(miss == 0 and extra == 0, "%s: %d creatures missing over there, %d too many" % [what, miss, extra])
	ok(far < 2.5, "%s: a creature is %.1f m off" % [what, far])
	print(what, ": ", a.size(), " creatures, ", near, " near, furthest off ", far)


# ------------------------------------------------------------ the adventure
func story() -> void:
	var P = G.player
	var w: Dictionary = await ask("who")
	ok(w.client and not w.sandbox and w.day == G.day and absf(w.day_t - G.day_t) < .01, "guest shares day and mode")
	ok(w.rules.ff and w.rules.hurt and not w.rules.mana and not w.rules.cool, "adventure rules: friendly fire on, real damage, real mana")
	ok(w.pal == "Host" and G.net.pal_name == "Guest", "names %s %s" % [w.pal, G.net.pal_name])
	ok(w.folk == G.life.folk.size() and w.folk > 3, "villagers over there: %d of %d" % [w.folk, G.life.folk.size()])
	ok(P.global_position.distance_to(w.p) < 8, "guest appears next to the host")
	await same_mobs("arrival")
	M.clear_mobs()
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -10)])
	await G.wait(.8)
	w = await ask("who")
	ok(G.net.pal.global_position.distance_to(w.p) < .5 and P.global_position.distance_to(w.pal_p) < .5, "each sees the other in place: %s %s, %s %s" % [G.net.pal.global_position, w.p, P.global_position, w.pal_p])
	await chat()
	# creatures
	for i in 4:
		M.spawn("gloop", G.terrain.at(spot + Vector3(-9 + i * 2, 0, -5)))
	await G.wait(1.0)
	await same_mobs("four gloops")
	var hp0: float = G.creatures.filter(func(q): return q.kind == "gloop").map(func(q): return q.hp).min()
	var d: float = await ask("hurt_near", [spot + Vector3(-6, 0, -5), 5.0])
	await G.wait(.3)
	var hp1: float = G.creatures.filter(func(q): return q.kind == "gloop").map(func(q): return q.hp).min()
	ok(d > 0 and hp1 < hp0, "guest hurts the host's creature %.1f: %.1f to %.1f" % [d, hp0, hp1])
	await ask("hurt_near", [spot + Vector3(-6, 0, -5), 9999.0])
	await G.wait(.4)
	ok(G.creatures.filter(func(q): return q.kind == "gloop").size() == 3, "guest can kill")
	await same_mobs("after a kill")
	# monsters go for the guest too
	await ask("heal")
	fix()
	put(spot + Vector3(60, 0, 0))
	for i in 14:
		await G.wait(.5)
		w = await ask("who")
		if w.hp < w.max:
			break
	ok(w.hp < w.max, "monsters hurt the guest")
	M.clear_mobs()
	await G.wait(.3)
	ok((await ask("mobs")).size() == 0, "cleared over there too")
	# the duel
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -9)])
	await ask("heal")
	await G.wait(.5)
	for f in ["bolt", "bomb", "beam"]:
		if not D.FORM.has(f):
			continue
		await ask("heal")
		fix()
		await ask("put", [spot + Vector3(0, 0, -9)])
		await G.wait(.4)
		await cast(D.from_parts("fire", f, "swift", ""), G.net.rival.mid(), 8 if f == "beam" else 1)
		await G.wait(1.6)
		w = await ask("who")
		ok(w.hp < w.max and w.hp > 0, "host's %s hurts the guest: %.0f of %.0f" % [f, w.hp, w.max])
		await ask("put", [spot + Vector3(0, 0, -9)])
		fix()
		put(spot)
		await G.wait(.4)
		await ask("cast", [D.from_parts("ice", f, "swift", ""), P.mid(), 8 if f == "beam" else 1])
		await G.wait(1.6)
		ok(P.hp < G.max_hp() and P.hp > 0, "guest's %s hurts the host: %.0f of %.0f" % [f, P.hp, G.max_hp()])
	ok(G.net.at_war(), "it counts as a duel")
	# statuses
	for s in ["frozen", "gold", "poly", "dance", "bubble", "root"]:
		await ask("heal")
		G.net.rival.put(s, 5.0)
		await G.wait(.35)
		w = await ask("who")
		ok(s in w.st, "guest is hit by %s: %s" % [s, w.st])
		await G.wait(.35)
		ok(G.net.pal.has(s), "and it shows here: %s" % s)
	await ask("heal")
	G.net.rival.vel = Vector3(0, 18, 0)
	await G.wait(.35)
	w = await ask("who")
	ok(w.p.y > G.terrain.h(w.p.x, w.p.z) + 1.5, "guest can be thrown in the air")
	# friendly fire off protects both
	var r: Dictionary = G.rules.duplicate()
	r.ff = false
	G.net.set_rules(r)
	await G.wait(.4)
	await ask("heal")
	fix()
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -9)])
	await G.wait(.6)
	await cast(D.from_parts("earth", "bolt", "giant", ""), G.net.rival.mid())
	await ask("cast", [D.from_parts("earth", "bolt", "giant", ""), P.mid()])
	await G.wait(1.5)
	w = await ask("who")
	ok(w.hp == w.max and P.hp == G.max_hp(), "friendly fire off: nobody is hurt")
	r.ff = true
	G.net.set_rules(r)
	await G.wait(.3)
	# pets take sides
	M.spawn("gloop", G.terrain.at(spot + Vector3(-5, 0, -8)))
	await G.wait(.6)
	var id := 0
	for q in G.creatures:
		if q.kind == "gloop":
			id = q.nid
	ok(await ask("tame", [id]), "guest finds the gloop")
	await G.wait(.4)
	var pet = G.net.who(id)
	ok(pet != null and pet.team == 3 and pet.own_ == G.net.other, "guest's pet is the guest's")
	var om: Dictionary = await ask("mobs")
	ok(om.has(id) and om[id][3] == 1, "and a friend over there")
	fix()
	await ask("put", [spot + Vector3(0, 0, -5)])
	G.net._war()
	for i in 24:
		await G.wait(.5)
		G.net._war()
		if P.hp < G.max_hp():
			break
	ok(P.hp < G.max_hp(), "the pet joins the duel")
	M.clear_mobs()
	# the land
	fix()
	for i in 3:
		await cast(D.from_parts("earth", "bomb", "giant", ""), G.terrain.at(spot + Vector3(-14 + i * 9, 0, 14)))
		await G.wait(1.0)
	await ask("cast", [D.from_parts("fire", "bomb", "giant", ""), G.terrain.at(spot + Vector3(12, 0, -24))])
	await G.wait(2.5)
	await same_land("bombs from both")
	var deep: Vector3 = G.terrain.at(spot + Vector3(-20, 0, 30)) - Vector3(0, 9, 0)
	for i in 4:
		G.terrain.bore(deep + Vector3(i * 8, 0, 0), deep + Vector3(i * 8 + 8, 0, 2), 3.0, 3.0)
	G.terrain.cut(deep + Vector3(0, 0, 14), deep + Vector3(20, 0, 14), 2, 2, 8.0)
	G.terrain.pour(G.terrain.at(spot), 6, 2)
	ok(G.terrain.caves.bl.size() > 0, "a tunnel under the field")
	await same_land("a tunnel")
	await blades(spot)
	var home: Vector3 = G.world.B.list[0].p
	for b in G.world.B.list:
		if b.p.distance_to(spot) < home.distance_to(spot):
			home = b.p
	put(home + Vector3(0, 0, 14))
	await ask("put", [home + Vector3(13, 0, 4)])
	await G.wait(.4)
	await cast(D.from_parts("earth", "bomb", "giant", ""), home + Vector3(0, 2, 0))
	await G.wait(1.5)
	await ask("cast", [D.from_parts("metal", "bomb", "giant", ""), home + Vector3(0, 2, 0)])
	await G.wait(5.0)
	await same_land("a wrecked house")
	await cast(D.from_parts("fire", "bomb", "giant", ""), home + Vector3(6, 1, 0))
	await G.wait(9.0)
	await same_land("a burning house")
	# somebody loses, somebody gets up
	put(spot)
	fix()
	await ask("put", [spot + Vector3(0, 0, -9)])
	await ask("heal")
	await G.wait(.4)
	G.net.tell("hit", [1.0, "", Vector3.ZERO, "", false])
	await G.wait(.2)
	for i in 30:
		G.net.tell("hit", [4000.0, "", Vector3.ZERO, "", false])
		await G.wait(.45)
		w = await ask("who")
		if w.dead:
			break
	ok(w.dead, "a duel can be won")
	await G.wait(.4)
	ok(G.net.score[1] == [1, 0] and G.net.score[G.net.other] == [0, 1] and w.score == G.net.score, "score %s here, %s there" % [G.net.score, w.score])
	ok(G.net.pal.dead, "the guest falls over here")
	await G.wait(3.0)
	w = await ask("who")
	ok(w.open == "death", "guest sees the end screen")
	await ask("up")
	await G.wait(.4)
	w = await ask("who")
	ok(not w.dead and not G.net.pal.dead, "and gets up again")
	await duel()
	# hearts and days
	M.cleanse(G.world.hearts[0])
	await G.wait(.4)
	G.day_t = .2499
	await G.wait(2.0)
	w = await ask("who")
	ok(w.day == G.day, "the morning comes for both: %d %d" % [w.day, G.day])
	for p in ["friend", "pause", "map", "book"]:
		G.ui.show_panel(p)
		await ask("panel", [p])
	G.ui.close()
	# leaving and coming back
	ask_.rpc_id(G.net.other, "leave", [])
	await G.wait(1.0)
	ok(not G.net.live and G.net.hosting and G.net.pal == null and G.creatures.all(func(q): return q.kind != "player"), "guest left, door still open")
	for i in 60:
		await G.wait(.2)
		if G.net.live:
			break
	ok(G.net.live, "guest came back")
	await G.wait(2.0)
	await same_mobs("second visit")
	await same_land("second visit")
	M.to_title()
	ok(not G.net.live and not G.net.hosting, "title closes the door")
	await G.wait(.5)


# ------------------------------------------------------------ every spell, in both directions
func sandbox() -> void:
	ok(G.rules.hurt and G.rules.mana and G.rules.cool, "a visitor turns damage on")
	await each(D.FORM.keys(), 0)


## the seals, the door and stopped time, with two people in the room
func c_saga(_a) -> Dictionary:
	var S = M.saga
	var bo := G.creatures.filter(func(q): return q.kind != "player" and q.boss and not q.dead)
	return {"lit": S.lit.keys(), "mine": G.seals.keys(), "gate": S.gate_goal, "boss": bo.map(func(q): return [q.kind, q.asleep, q.global_position]), "bar": G.ui.boss_c != null and is_instance_valid(G.ui.boss_c), "open": G.ui.open, "held": M.stop_held, "stopped": M.stopped(), "p": G.player.global_position, "hp": G.player.hp, "joss": S.sellers.joss.t, "quests": G.done.keys()}


func c_kill(a):
	var l := []
	for q in G.creatures.duplicate():
		if q.kind == a[0]:
			G.by = G.net.me
			l.append([q.nid, q.dead, q.ghost, q.damage(1e8, "fire"), G.net.who(q.nid) == q])
			G.by = 0
	return l


func c_knock(_a) -> void:
	M.saga.knock()


func c_walk(_a):
	var p0: Vector3 = G.player.global_position
	M.auto_in = Vector2(0, -1)
	await G.wait(.8)
	M.auto_in = Vector2.ZERO
	return p0.distance_to(G.player.global_position)


func saga() -> void:
	var S = M.saga
	G.rules.mobs = true
	G.rules.hurt = false
	M.spawn_t = 9e9
	await ask("rules", [{"mobs": true, "hurt": false}])
	var q: Dictionary = await ask("saga")
	ok(absf(q.joss - S.sellers.joss.t) < 3.0, "the merchant is in the same place for both (%.1f s apart)" % absf(q.joss - S.sellers.joss.t))
	var n := 0
	for k in ["thornmother", "hoar", "wyrm", "murk"]:
		var at_: Vector3 = S.lair(k)
		put(at_ + Vector3(50, 0, 0))
		await ask("put", [at_ + Vector3(44, 0, 4)])
		await G.wait(1.6)
		q = await ask("saga")
		ok(q.boss.size() == 1 and q.boss[0][0] == k and q.boss[0][1], "%s sleeps on both screens (%s)" % [k, str(q.boss)])
		if k == "thornmother":
			await ask("put", [at_ + Vector3(16, 0, 0)])
			await G.wait(2.0)
			q = await ask("saga")
			ok(q.boss.size() == 1 and not q.boss[0][1] and q.bar, "the guest wakes it, both see it wake")
			ok(S.up.has(k) and not S.up[k].asleep, "awake for the host too")
		if k in ["thornmother", "murk"]:   # (the wyrm sleeps deep under the sand, where no spell reaches it)
			print("guest strikes ", k, ": ", await ask("kill", [k]), " / host sees hp ", S.up[k].hp if S.up.has(k) and is_instance_valid(S.up[k]) else -1.0)
		else:
			S.up[k].take(1e8, "fire", "", Vector3.ZERO, G.net.me)
		await G.wait(1.0)
		n += 1
		q = await ask("saga")
		ok(S.count() == n and q.lit.size() == n and k in q.mine and G.seals.has(k), "%s: both get the seal (%d, %s)" % [k, S.count(), str(q.lit)])
	put(S.door_at() + Vector3(3, 0, 9))
	await ask("put", [S.door_at() + Vector3(-3, 0, 8)])
	await G.wait(.6)
	await ask("knock")
	await G.wait(5.6)
	q = await ask("saga")
	ok(S.master != null and q.gate == 1.0 and q.boss.any(func(z): return z[0] == "nocturne" and not z[1]), "the guest opens the door, he comes out on both sides (%s)" % str(q.boss))
	await ask("kill", ["nocturne"])
	await G.wait(9.6)
	q = await ask("saga")
	ok("nocturne" in q.mine and G.seals.has("nocturne") and q.gate == 0.0, "both have finished the story")
	ok(q.open == "ending" and G.ui.open == "ending", "both get a letter (%s, %s)" % [G.ui.open, q.open])
	G.ui.close()
	await ask("panel", ["book"])
	# stopped time
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 5.0}])
	M.clear_mobs()
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -8)])
	await G.wait(.6)
	fix()
	await ask("heal")
	var free_: float = await ask("walk")
	ok(free_ > 1.5, "the guest can walk (%.1f m)" % free_)
	G.sandbox = true
	await cast(D.leg_spell("timestop"), G.net.rival.mid())
	await G.wait(1.2)
	q = await ask("saga")
	ok(q.held and q.stopped, "time stops for the guest")
	var stuck: float = await ask("walk")
	ok(stuck < .3, "and the guest cannot move (%.2f m)" % stuck)
	var bolt: Dictionary = D.from_parts("fire", "bolt", "giant")
	var hp0: float = q.hp
	await cast(bolt, G.net.rival.mid(), 3)
	await G.wait(1.0)
	q = await ask("saga")
	print("in stopped time: guest hp ", hp0, " -> ", q.hp)
	var low: float = q.hp
	var h0: int = (await ask("dealt"))[1]
	for i in 30:   # it heals by itself, so watch closely
		await G.wait(.25)
		q = await ask("saga")
		low = minf(low, q.hp)
	ok(not q.held and not q.stopped, "time starts again")
	var h1: int = (await ask("dealt"))[1]
	ok(low < hp0 and h1 > h0, "everything thrown lands when time returns (%d -> %d, %d hits)" % [int(hp0), int(low), h1 - h0])
	fix()
	await ask("heal")
	free_ = await ask("walk")
	ok(free_ > 1.5, "and the guest can walk again (%.1f m)" % free_)
	G.sandbox = false


func legends0() -> void:
	await each(D.LEG.keys().slice(0, 13), 1)


func legends1() -> void:
	await each(D.LEG.keys().slice(13, 26), 1)


func legends2() -> void:
	await each(D.LEG.keys().slice(26, 39), 1)


func legends3() -> void:
	await each(D.LEG.keys().slice(39, 46), 1)


func legends4() -> void:
	await each(D.LEG.keys().slice(46), 1)


func legends5() -> void:
	await each(["sparrow", "punch", "flurry", "supernova", "shrine", "hollow", "furnace", "zeus", "moon"], 1)


func each(l: Array, leg: int) -> void:
	await ask("rules", [{"mobs": false, "hp": 5.0}])
	ok(G.rules.hp == 5.0 and not G.rules.mobs, "guest changes the rules for both")
	M.clear_mobs()
	var els: Array = D.EL.keys()
	var dull := []
	var n := 0
	for id in l:
		var s: Dictionary = D.leg_spell(id) if leg else D.from_parts(els[n % els.size()], id, ["homing", "split", "linger", "chain", "volatile", "wild", "pull"][n % 7], els[(n + 4) % els.size()])
		for turn in 4:   # each way, and once more if it missed
			var side := turn / 2
			var tries := turn % 2
			if tries == 1 and hit_:
				continue
			fix()
			await ask("heal")
			put(spot)
			await ask("put", [spot + Vector3(0, 0, -5 if id == "nova" else -8)])
			await G.wait(.45)
			var times := 8 if s.form == "beam" else (4 if id in ["tidebind", "telek", "stonecall", "breath"] else 1)
			var w: Dictionary
			var got := false
			if tries > 0:
				await G.wait(.5)
			if side == 0:
				await cast(s, G.net.rival.mid(), times)
			else:
				await ask("cast", [s, G.player.mid(), times])
			for i in (32 if id in ["moon", "supernova", "nuke", "zeus", "shrine", "hollow", "furnace", "punch", "sparrow", "volcano", "starfall"] else 7):
				await G.wait(.3)
				if side == 0:
					w = await ask("who")
					got = w.hp < w.max or w.dead
				else:
					got = G.player.hp < G.max_hp() or G.player.dead
				if got:
					break
			hit_ = got
			if not got and tries == 0:
				print("first try missed: ", id, " side ", side, " el ", s.el, " / ", s.el2, " host ", c_dealt([]), " guest ", await ask("dealt"))
			if not got and tries == 1:
				dull.append(id + (" from host" if side == 0 else " from guest"))
		n += 1
		print("both ways ", id, " fps ", Engine.get_frames_per_second())
	print("no harm done by: ", dull)
	if not leg:
		ok(dull.is_empty(), "forms that never hurt the other: %s" % str(dull))
	await G.wait(4.0)
	await same_mobs("afterwards")
	await same_land("afterwards")
	# both digging in the same place at the same time
	var hole: Dictionary = D.from_parts("earth", "bomb", "giant", "")
	for i in 6:
		var q: Vector3 = G.terrain.at(spot + Vector3(G.to(4), 0, 16 + G.to(4)))
		ask_.rpc_id(G.net.other, "cast", [hole, G.terrain.at(q + Vector3(2, 0, 1))])
		await cast(hole, q)
		await G.wait(.25)
	await G.wait(4.0)
	await same_land("digging together")
	G.net.reset_land()
	await G.wait(1.5)
	await same_land("put back")


# ------------------------------------------------------------ pictures of two wizards
func photo() -> void:
	var P = G.player
	G.day_t = .42
	await ask("rules", [{"mobs": false}])
	M.clear_mobs()
	put(spot)
	P.yaw = 0.0
	P.pitch = -.08
	await ask("put", [spot + Vector3(0, 0, -6)])
	await ask("face", [PI])
	await G.wait(1.2)
	await duel(true)
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -6)])
	await ask("face", [PI])
	await G.wait(.6)
	await ask("say", ["prepare to be composted"])
	G.net.say("big words for someone in a borrowed hat")
	await G.wait(.3)
	press(KEY_ENTER)
	for ch in "en garde":
		press(ch.to_upper().unicode_at(0), ch.unicode_at(0))
	await G.wait(.2)
	await c.snap(M, "net_meet")
	press(KEY_ESCAPE)
	ask_.rpc_id(G.net.other, "cast", [D.from_parts("fire", "beam", "swift", ""), P.mid() + Vector3(1.2, .4, 0), 14])
	await G.wait(.9)
	await c.snap(M, "net_beam")
	await G.wait(1.5)
	fix()
	ask_.rpc_id(G.net.other, "cast", [D.leg_spell("dragon"), G.terrain.at(spot + Vector3(5, 0, 3))])
	await G.wait(1.6)
	await c.snap(M, "net_dragon")
	await G.wait(2.5)
	fix()
	put(spot)
	G.net.rival.put("poly", 4.0)
	await G.wait(.6)
	await c.snap(M, "net_hen")
	await ask("heal")
	G.net.rival.put("frozen", 2.0)
	await G.wait(.4)
	await c.snap(M, "net_ice")
	for q in [["sandbox", "net_rules"], ["friend", "net_open"], ["map", "net_map"], ["pause", "net_pause"]]:
		G.ui.show_panel(q[0])
		await G.wait(.5)
		await c.snap(M, q[1])
	G.ui.close()
	put(spot)
	await c.fps(M, "two players")
	ask_.rpc_id(G.net.other, "bye", [])
	await G.wait(.4)
	G.net.stop()
	await G.wait(.6)
	await c.fps(M, "same place alone")


func c_face(a) -> void:
	G.player.yaw = a[0]


# ------------------------------------------------------------ chat
func press(k: int, ch := 0) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.unicode = ch
	e.pressed = true
	if not G.ui.chat_key(e):   # the same order the game uses
		M.get_viewport().push_input(e)


func said() -> Array:
	return G.ui.chat_log.get_children().filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return l.get_parsed_text())


func c_said(_a) -> Dictionary:
	return {"log": said(), "bub": G.net.pal.bub.text, "busy": G.net.pal.busy}


func c_say(a) -> void:
	G.net.say(a[0])


func chat() -> void:
	press(KEY_ENTER)
	ok(G.ui.typing and G.ui.chat_in.has_focus(), "Enter opens the chat")
	for ch in "wasd hi":
		press(ch.to_upper().unicode_at(0), ch.unicode_at(0))
	await G.wait(.4)
	ok(G.ui.chat_in.text == "wasd hi", "letters go in the line: '%s'" % G.ui.chat_in.text)
	var w: Dictionary = await ask("said")
	ok(w.busy, "guest sees dots while the host types")
	press(KEY_ENTER)
	await G.wait(.3)
	w = await ask("said")
	ok(not G.ui.typing and w.log == ["Host  wasd hi"] and w.bub == "wasd hi" and said() == ["Host  wasd hi"], "message arrives: %s" % w)
	press(KEY_ENTER)
	press(KEY_X, 120)
	press(KEY_ESCAPE)
	await G.wait(.2)
	ok(not G.ui.typing and G.ui.open == "" and said().size() == 1, "Esc cancels without sending")
	press(KEY_ENTER)
	press(KEY_ENTER)
	ok(not G.ui.typing and said().size() == 1, "an empty line is not sent")
	await ask("say", ["[b]olá[/b] ação\nline " + "x".repeat(300)])
	await G.wait(.3)
	var l: String = said()[-1]
	ok(l.begins_with("Guest  [b]olá[/b] ação") and l.length() <= 170 and not "\n" in l, "odd text arrives as plain text: %s" % l)
	for i in 12:
		await ask("say", ["spam %d" % i])
	await G.wait(.3)
	ok(said().size() == 7 and said()[-1] == "Guest  spam 11", "only the latest lines stay")


func c_halves(_a) -> Array:
	var H = G.world.halves
	return [H.bits.size() + H.lying.size(), H.tops.size(), G.terrain.slabs.live.size()]


func c_slash(a) -> void:
	G.world.fell(G.world.by_id(a[0]), Vector3.RIGHT, G.world.halves.plane(a[1], a[2]))


## what one of us cuts falls in two for both
func blades(spot: Vector3) -> void:
	var T = G.terrain
	var W = G.world
	W.halves.clear()
	var l: Array = W.near(spot, 60.0).filter(func(e): return e.k.begins_with("tree") and not e.has("solid"))
	ok(l.size() > 1, "trees to cut")
	var was: Array = await ask("halves")
	W.fell(l[0], Vector3.RIGHT, W.halves.plane(l[0].p + Vector3(0, 1.5, 0), Vector3(.3, 1, 0)))
	await G.wait(.8)
	var now: Array = await ask("halves")
	ok(W.halves.bits.size() + W.halves.lying.size() == 2 and now[0] == was[0] + 2, "a tree in two on both screens: %s" % [now])
	await ask("slash", [l[1].id, l[1].p + Vector3(0, 1.5, 0), Vector3(0, 1, .3)])
	await G.wait(.8)
	ok(W.halves.bits.size() + W.halves.lying.size() == 4, "and when the guest does it")
	var b = null
	for q in W.B.list:
		if q.kind == "house" and q.alive == q.pc.size() and (b == null or q.p.distance_to(spot) < b.p.distance_to(spot)):
			b = q
	W.storey(b, W.halves.plane(b.p + Vector3(0, 2.2, 0), Vector3(.4, 1, 0)))
	await G.wait(.7)
	now = await ask("halves")
	ok(now[1] == 1 and W.halves.tops.size() == 1, "a house loses its top on both")
	await G.wait(5.0)
	var wolf = M.spawn("wolf", T.at(spot + Vector3(4, 0, -6)))
	await G.wait(1.0)
	W.halves.clear()
	was = await ask("halves")
	W.edge = W.halves.plane(wolf.mid(), Vector3(.2, 1, 0))
	wolf.damage(9999, "metal")
	W.edge = null
	await G.wait(.7)
	now = await ask("halves")
	ok(W.halves.bits.size() == 2 and now[0] == was[0] + 2, "a wolf as well")
	# a mountain
	var P0 := Vector3(654, 0, 631)
	var f := Vector3(-sin(1.889), 0, -cos(1.889))
	var top := P0
	for i in 60:
		var q := P0 + f * i * 3
		if T.h(q.x, q.z) > T.h(top.x, top.z):
			top = q
	var y: float = lerpf(T.h(P0.x, P0.z), T.h(top.x, top.z), .55)
	var S = T.slice(P0 + Vector3(0, T.h(P0.x, P0.z) + 1.5, 0), Vector3(top.x, y, top.z), Vector2(.2, .1), PackedVector2Array([Vector2(top.x, top.z)]))
	ok(S != null and not S.still, "a peak comes loose")
	await G.wait(.6)
	now = await ask("halves")
	ok(now[2] == 1, "over there too")
	for i in 60:
		await G.wait(.5)
		if T.slabs.live.is_empty():
			break
	ok(T.slabs.live.is_empty(), "it has come down")
	await same_land("a mountain cut in two")
	await G.wait(1.0)
	var mine: PackedFloat32Array = c_peak([top])
	var other: PackedFloat32Array = await ask("peak", [top])
	var far := 0
	for i in mine.size():
		far += int(absf(mine[i] - other[i]) > .3)
	ok(far < mine.size() / 200, "the peak itself: %d of %d places differ" % [far, mine.size()])
	ok(T.h(top.x, top.z) < y + 1.0 or absf(T.h(top.x, top.z) - y) < 8.0, "and it is lower: cut at %.0f, now %.0f" % [y, T.h(top.x, top.z)])
	W.halves.clear()


func c_peak(a) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for z in range(-120, 121, 3):
		for x in range(-120, 121, 3):
			o.append(G.terrain.h(a[0].x + x, a[0].z + z))
	return o


func c_twos(_a) -> Array:
	var l: Array = G.world.halves.bits.filter(func(q): return q.has("who"))
	return [l.size(), G.player.cut_, G.player.mdl.visible, G.net.pal.cut_, G.net.pal.mdl.visible]


## the last blow of a duel, off a blade
func duel(pics := false) -> void:
	var W = G.world
	fix()
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -5)])
	await ask("heal")
	if pics:
		await ask("put", [spot + Vector3(1.3, 0, -2.6)])
		G.player.pitch = -.22
	await G.wait(1.0)
	var hit := func(k: float, blade: bool) -> void:
		var pal = G.net.pal
		W.edge = W.halves.plane(pal.mid() + Vector3(0, .15, 0), Vector3(.35, 1, 0)) if blade else null
		W.blunt = not blade
		G.net.rival.damage(k, "metal", Vector3(2, 0, 0))
		W.edge = null
		W.blunt = false
	hit.call(30.0, true)
	await G.wait(.6)
	var mine := c_twos(null)
	var other: Array = await ask("twos")
	ok(mine[0] == 0 and other[0] == 0 and other[2], "a cut that does not end it only hurts")
	for blade in [true, false]:
		var w: Dictionary = {}
		for i in 30:
			hit.call(4000.0, blade)
			if pics and blade and i > 0:
				for k in 12:
					await M.get_tree().process_frame
					if G.net.pal.cut_:
						break
				if G.net.pal.cut_:
					w = {"dead": true}
					break
			await G.wait(.45)
			w = await ask("who")
			if w.dead:
				break
		if pics and blade:
			for i in 4:
				await G.wait([.0, .2, .4, 1.5][i])
				await c.snap(M, "net_two_%d" % i)
		await G.wait(.5)
		mine = c_twos(null)
		other = await ask("twos")
		if blade:
			ok(w.dead and mine[0] == 2 and mine[3] and not mine[4], "the last blow splits the guest here %s" % [mine])
			ok(other[0] == 2 and other[1] and not other[2], "and on their own screen %s" % [other])
			await G.wait(4.5)
			ok(c_twos(null)[0] == 2, "both halves stay while they are down")
		else:
			ok(w.dead and mine[0] == 0 and other[0] == 0 and mine[4], "a fist leaves them whole")
		await G.wait(1.0)
		await ask("up")
		await G.wait(.6)
		mine = c_twos(null)
		other = await ask("twos")
		ok(mine[0] == 0 and mine[4] and other[0] == 0 and other[2] and not G.net.pal.dead, "up again and in one piece %s %s" % [mine, other])
	# and the other way round
	await ask("put", [spot + Vector3(0, 0, -5)])
	put(spot)
	fix()
	await G.wait(.5)
	for i in 30:
		await ask("slay")
		await G.wait(.45)
		if G.player.dead:
			break
	await G.wait(.5)
	mine = c_twos(null)
	other = await ask("twos")
	ok(G.player.dead and mine[0] == 2 and mine[1] and other[0] == 2 and other[3], "the guest can do it to the host %s %s" % [mine, other])
	M.respawn(true)
	await G.wait(.6)
	mine = c_twos(null)
	other = await ask("twos")
	ok(not G.player.dead and mine[0] == 0 and mine[2] and other[0] == 0 and other[4], "who is whole again too")
	put(spot)
	fix()


func c_slay(_a) -> void:
	var W = G.world
	W.edge = W.halves.plane(G.net.pal.mid(), Vector3(-.3, 1, .2))
	G.net.rival.damage(4000.0, "metal", Vector3(0, 0, 2))
	W.edge = null


# ------------------------------------------------------------ Sever, from both sides
func c_stroke(a) -> int:
	var A = G.main.legends
	var l := []
	var e: Vector3 = G.terrain.at(Vector3(671, 0, -135)) + Vector3(0, 2.6, 0)
	for i in 50:
		var q := Vector2(a[0], a[1]).lerp(Vector2(a[2], a[3]), i / 49.0)
		l.append(Vector3(sin(q.x - 4.59) * cos(q.y), sin(q.y), -cos(q.x - 4.59) * cos(q.y)))
	A._stroke(A.Line.read(e, l, 5.0))
	return 0


func c_gaps(_a) -> Array:
	var T = G.terrain
	return [T.slabs.seams.size(), T.slabs.live.size()]


func cuts() -> void:
	var T = G.terrain
	await ask("rules", [{"mobs": false}])
	put(Vector3(671, 0, -135))
	await ask("put", [T.at(Vector3(668, 0, -138))])
	await G.wait(1.0)
	var q: Array = await ask("gaps")
	ok(T.slabs.seams.size() == 1 and q[0] == 1, "a gap from before is there for whoever joins: %s" % [q])
	c_stroke([-.28, -.2, -.28, 1.0])
	await G.wait(1.5)
	ask_.rpc_id(G.net.other, "stroke", [-.02, -.2, -.02, 1.0])   # the guest makes the one that sets it free
	var most := 0
	var there := 0
	for i in 12:
		await G.wait(.4)
		most = maxi(most, T.slabs.live.size())
		q = await ask("gaps")
		there = maxi(there, q[1])
	ok(most > 0 and there > 0, "the block comes loose on both: %d and %d" % [most, there])
	for i in 50:
		await G.wait(.4)
		q = await ask("gaps")
		if T.slabs.live.is_empty() and q[1] == 0:
			break
	ok(T.slabs.live.is_empty() and q[1] == 0, "and comes to rest on both")
	await G.wait(1.5)
	await same_land("after the block")
	var at_: Vector3 = T.at(Vector3(671, 0, -135))
	var far := 0
	var n := 0
	for k in 5:
		var p := at_ + Vector3(-sin(4.59), 0, -cos(4.59)) * k * 25.0
		var mine: PackedFloat32Array = c_peak([p])
		var other: PackedFloat32Array = await ask("peak", [p])
		for i in mine.size():
			far += int(absf(mine[i] - other[i]) > .3)
			n += 1
	ok(far < n / 200, "the land there: %d of %d places differ" % [far, n])
	G.main.legends._rewind(at_, at_)
	await G.wait(.5)


# ------------------------------------------------------------ lava, from both sides
func c_lava(_a) -> Array:
	var L = G.terrain.lava
	return [L.lakes.size(), L.rest.size(), L.live.size()]


func c_melt(a) -> int:
	G.terrain.pour(a[0], 4, 2.0, Vector3.ZERO, 0.0, true)
	return 0


func magma() -> void:
	var T = G.terrain
	await ask("rules", [{"mobs": false}])
	put(spot)
	var q: Array = await ask("lava")
	ok(q == c_lava([]) and q[0] == 5 and q[2] == 0, "the same lakes on both: %s" % [q])
	await ask("melt", [T.at(spot + Vector3(0, 0, -20))])
	await G.wait(.6)
	ok(T.lava.live.size() == 1, "what the guest pours is here too")
	T.pour(T.at(spot + Vector3(200, 0, 0)), 4, 2.0, Vector3.ZERO, 0.0, true)
	await G.wait(.6)
	q = await ask("lava")
	ok(q[2] == 2, "and the other way: %s" % [q])
	# the guest steps into a lake
	await ask("heal")
	var l: Array = T.lava.lakes[2]
	await ask("put", [Vector3(l[0] + 3, l[3] - .4, l[1])])
	await G.wait(.5)
	q = [await ask("who")]
	ok(q[0].hp < q[0].max or q[0].dead, "it burns a guest: %s" % [q[0].hp])


# ------------------------------------------------------------ the moon, from both sides
func c_moon(_a) -> Array:
	var K = G.main.sky
	return [K.moon_dead, K.moon_gone, K.mt, K.shine]


func c_shoot(_a) -> int:
	_shoot()
	return 0


func _shoot() -> void:
	var P = G.player
	var m: Vector3 = G.main.sky.moon_pos()
	P.yaw = atan2(-m.x, -m.z)
	P.pitch = asin(m.y)
	await G.wait(.5)
	var L: Dictionary = D.leg_spell("kame")
	var t := 0.0
	while t < 1.4:
		P.sel = 0
		P.cds.clear()
		P.mana = 9999
		if t == 0.0:
			var s: Dictionary = P.mg.resolve(L)
			s.id = L.id
			G.net.cast(s, P.hand(), P.aim, 1)
		P.mg.cast(L, P.hand(), P.aim)
		await M.get_tree().process_frame
		t += M.get_process_delta_time()


func luna() -> void:
	var K = G.main.sky
	await ask("rules", [{"mobs": false}])
	put(spot)
	await ask("put", [G.terrain.at(spot + Vector3(12, 0, 0))])
	var q: Array = await ask("moon")
	ok(q[0] == true, "whoever joins later finds no moon either: %s" % [q])
	G.main.legends._rewind(Vector3.ZERO, Vector3.ZERO)
	await ask("unmake")
	for i in 40:
		await G.wait(.3)
		q = await ask("moon")
		if K.mt == 0 and q[2] == 0 and not K.moon_dead and not q[0]:
			break
	ok(K.moon_up() and not q[0] and q[1] == 0, "back on both")
	await ask("shoot")
	for i in 40:
		await G.wait(.3)
		if K.moon_dead:
			break
	await G.wait(3.5)
	q = await ask("moon")
	ok(K.moon_dead and q[0] and K.mt > K.BURST and q[2] > K.BURST, "the guest shoots it down for both: %s, here %.1f" % [q, K.mt])


func c_unmake(_a) -> int:
	G.main.legends._rewind(Vector3.ZERO, Vector3.ZERO)
	return 0


# ------------------------------------------------------------ more than two
func c_seen(_a) -> Dictionary:
	var o := {}
	for id in G.net.pals:
		var q: Dictionary = G.net.pals[id]
		o[id] = [q.name, q.node.global_position, q.spells.size(), q.node.dead]
	return o


func c_zap(a) -> void:
	G.net.pals[a[0]].shape.damage(float(a[1]), "fire", Vector3.ZERO)


func c_state(_a) -> Dictionary:
	var P = G.player
	return {"hp": P.hp, "dead": P.dead, "foe": P.foe, "at": P.global_position, "score": G.net.score, "n": G.creatures.filter(func(q): return q.kind != "player").size(), "open": G.ui.open}


func c_nids(_a) -> Array:
	var l = G.net.mobs.keys().filter(func(i): return G.net.who(i) != null)
	l.sort()
	return l


func c_owner(a) -> int:
	var q = G.net.who(a[0])
	return q.own_ if q != null else -99


func c_dig(a) -> void:
	for i in 6:
		G.terrain.crater(a[0] + Vector3(i * 2.0, 0, i), 4.0, 1.2)
		await G.wait(.15)


func c_quit(_a) -> void:
	set_meta("done", 1)


func _all_in(n: int) -> Array:
	for i in 100:
		if G.net.pals.size() >= n:
			break
		await G.wait(.2)
	await G.wait(1.5)
	return G.net.pals.keys()


## the host and three guests, the third one late
func crowd() -> void:
	var l: Array = await _all_in(2)
	ok(l.size() == 2, "two guests at once")
	await ask_to(l[0], "dig", [T.at(Vector3(60, 0, -60))])
	ask_.rpc_id(l[1], "dig", [T.at(Vector3(66, 0, -60))])
	c_dig([T.at(Vector3(63, 0, -57))])
	await back
	await G.wait(.5)
	l = await _all_in(3)
	ok(l.size() == 3, "and one who comes late")
	await G.wait(4.0)
	put(spot)
	for i in 3:
		await ask_to(l[i], "put", [spot + Vector3(4 + i * 3, 0, -4)])
	await G.wait(1.0)
	var names := {}
	for id in l:
		names[G.net.pals[id].name] = 1
		var w: Dictionary = await ask_to(id, "seen")
		var good := w.size() == 3
		for j in w:
			var at: Vector3 = G.player.global_position if j == 1 else G.net.pals[j].node.global_position
			good = good and w[j][1].distance_to(at) < 1.0 and (j == 1 or w[j][0] == G.net.pals[j].name)
		ok(good, "%s sees the other three where they stand" % G.net.pals[id].name)
		var m: Dictionary = await ask_to(id, "land")
		ok(m == land(), "%s has the same land" % G.net.pals[id].name)
		var n: Array = await ask_to(id, "nids")
		var mine := c_nids(null)
		ok(n == mine, "%s has the same creatures: %d, %d here" % [G.net.pals[id].name, n.size(), mine.size()])
	ok(names.size() == 3, "nobody shares a name: %s" % [names.keys()])
	# one guest hurts another
	await c_rules([{"ff": true, "hurt": true, "hp": 1.0}])
	for id in l:
		await ask_to(id, "heal")
	fix()
	await G.wait(.4)
	var was: Dictionary = await ask_to(l[1], "state")
	var third: Dictionary = await ask_to(l[2], "state")
	await ask_to(l[0], "zap", [l[1], 60.0])
	await G.wait(.5)
	var now: Dictionary = await ask_to(l[1], "state")
	var other3: Dictionary = await ask_to(l[2], "state")
	ok(now.hp < was.hp and now.foe == l[0] and other3.hp >= third.hp - .1 and G.player.hp >= G.max_hp() - .1, "a guest hurts another guest and nobody else: %.0f to %.0f" % [was.hp, now.hp])
	for i in 40:
		await ask_to(l[0], "zap", [l[1], 4000.0])
		await G.wait(.2)
		now = await ask_to(l[1], "state")
		if now.dead:
			break
	await G.wait(.6)
	var same := true
	for id in l:
		var w: Dictionary = await ask_to(id, "state")
		same = same and w.score == G.net.score
	ok(now.dead and G.net.score[l[0]] == [1, 0] and G.net.score[l[1]] == [0, 1] and same, "the same score everywhere: %s" % [G.net.score])
	# spells cross over to everyone
	await ask_to(l[2], "cast", [D.from_parts("fire", "bolt", "homing"), T.at(spot + Vector3(0, 0, -30))])
	await G.wait(.8)
	var w0: Dictionary = await ask_to(l[0], "seen")
	ok(w0[l[2]][2] > 0 and G.net.pals[l[2]].spells.size() > 0, "a spell of the third is known to the first and to the host")
	# a pet knows whose it is
	var wolf = M.spawn("wolf", T.at(spot + Vector3(2, 0, -9)))
	await G.wait(.5)
	await ask_to(l[1], "tame", [wolf.nid])
	await G.wait(.6)
	var own: int = await ask_to(l[2], "owner", [wolf.nid])
	ok(wolf.own_ == l[1] and own == l[1], "a pet belongs to the same person everywhere")
	# one goes home
	ask_.rpc_id(l[0], "quit", [])
	for i in 40:
		if G.net.pals.size() == 2:
			break
		await G.wait(.25)
	await G.wait(.5)
	var left_: Dictionary = await ask_to(l[1], "seen")
	ok(G.net.live and G.net.pals.size() == 2 and left_.size() == 2, "one leaves, the rest stay")


# ------------------------------------------------------------ the duel
func c_mark(_a) -> String:
	G.gold = 77
	G.bag = {"starshard": 3, "oldbone": 5}
	G.level = 3
	G.xp = 12
	G.hints = {"kame": true}
	G.book[0]["rank"] = 2
	return _life()


func _life() -> String:
	return JSON.stringify([G.gold, G.bag, G.level, G.xp, G.hints, G.book, G.found.keys(), G.sandbox, G.rules, G.known, G.potions, G.quests, G.stats, G.seals, G.places])


func c_life(_a) -> String:
	return _life()


func c_duel(_a) -> Dictionary:
	var U = G.duel
	var P = G.player
	return {"on": U.on, "phase": U.phase, "shards": U.shards, "scrolls": U.scrolls, "things": U.things.size(), "wins": U.wins, "champ": U.champ, "at": P.global_position, "bag": G.bag.size(), "book": G.book.size(), "hp": P.hp, "top": G.max_hp(), "dead": P.dead, "open": G.ui.open,
		"hurt": G.rules.hurt, "cast": U.casting(), "stones": _stones(), "gold": G.gold, "score": G.net.score, "left": U.left, "builds": G.world.B.list.size(), "won": G.net.won}


func _stones() -> int:
	var n := 0
	for b in G.world.B.list.slice(G.duel.n0):
		n += b.alive
	return n


func c_go_to(a) -> void:
	G.player.global_position = a[0]
	G.player.vel = Vector3.ZERO


func c_open(a) -> void:
	G.duel.want(int(a[0]))


## what brewing costs, tried on the guest
func c_brewing(_a) -> Array:
	var U = G.duel
	var o := []
	G.bag = {"embercap": 9, "sunpetal": 9, "skyfeather": 9, "dewbell": 9, "oakheart": 9, "jestercap": 1}
	G.ui.show_panel("cauldron")
	G.ui.rec = ["embercap", "embercap", "skyfeather"]
	G.ui.brew()
	if U.shards != 2 or not G.world.kettles.set_down():      # not without a cauldron
		return ["brewed on nothing", U.shards]
	G.ui.show_panel("cauldron")
	G.ui.rec = ["embercap", "embercap", "skyfeather"]
	G.ui.brew()
	o.append([U.shards, G.book.size()])
	G.ui.rec = ["dewbell", "skyfeather", "oakheart"]
	G.ui.brew()
	o.append([U.shards, G.book.size()])
	G.ui.rec = ["oakheart", "skyfeather", "embercap"]
	G.ui.brew()   # no shard left
	o.append([U.shards, G.book.size()])
	G.ui.pot_mode = true
	G.ui.rec = ["oakheart", "sunpetal", "embercap"]
	G.ui.brew()
	o.append([U.shards, G.potions.size()])
	G.ui.pot_mode = false
	U.scrolls = 1
	G.ui.brew_leg("poly")   # that one takes two
	G.ui.rec = ["oddegg", "jestercap", "skyfeather"]
	o.append([U.scrolls - (1 if U.short_of(G.ui.rec, false) != "" else 9), G.book.size()])
	U.scrolls = 2
	G.ui.brew_leg("poly")   # lacks the odd egg: the scroll fills in
	o.append([U.scrolls, G.book.size(), G.bag.get("jestercap", 0), G.bag.get("oddegg", 0)])
	G.ui.close()
	return o


## a potion in a duel: knocked away once, then drunk
func c_sip(_a) -> Array:
	var P = G.player
	var o := []
	P.drink()
	await G.wait(.3)
	P.damage(4.0, "fire")
	await G.wait(1.2)
	o.append(G.potions[0].n if G.potions.size() > 0 else 0)
	P.drink()
	await G.wait(1.4)
	o.append(G.potions[0].n if G.potions.size() > 0 else 0)
	return o


func c_die(_a) -> void:
	for i in 20:
		G.player.ghost_t = 0.0
		G.player.shield = 0.0
		G.player.damage(9999.0, "fire")
		if G.player.dead:
			return
		await G.wait(.1)


func _till(ph: String, secs := 12.0) -> bool:
	var t0: float = G.net.clock
	while G.net.clock - t0 < secs:
		if G.duel.phase == ph:
			await G.wait(.6)
			return true
		await G.wait(.1)
	return false


## one duel from the first minute to the last, on short clocks
func match() -> void:
	var pics: bool = c.opt("pics", "0") == "1"
	var U = G.duel
	var l: Array = await _all_in(int(c.opt("n", "2")))
	var ids: Array = [1] + l
	var lives := {1: c_mark(null)}
	for id in l:
		lives[id] = await ask_to(id, "mark")
	var before := land()
	var builds: int = G.world.B.list.size()
	G.terrain.crater(T.at(Vector3(40, 0, -40)), 6.0, 2.0)
	await G.wait(1.0)
	if pics:
		G.ui.show_panel("duel")
		await G.wait(.5)
		await c.snap(M, "d_setup")
		G.ui.close()
	var t0 := Time.get_ticks_msec()
	ok(U.start({"mins": 1.0, "wins": 2, "wild": true}) == "", "it starts")
	print("start took ", Time.get_ticks_msec() - t0, " ms, stones ", _stones())
	await G.wait(2.0)
	var st := {1: c_duel(null)}
	for id in l:
		st[id] = await ask_to(id, "duel")
	var good := true
	for id in ids:
		var w: Dictionary = st[id]
		good = good and w.on and w.phase == "wilds" and w.shards == 2 and w.scrolls == 0 and w.bag == 0 and w.book == 1 and w.top == st[1].top and w.things == U.things.size() and w.stones == st[1].stones and w.at.distance_to(U.homes[id]) < 2.0
	ok(good, "everyone starts alike, %d things lie about" % U.things.size())
	var far := []
	for i in ids.size():
		far.append(snappedf(U.homes[ids[i]].distance_to(U.homes[ids[(i + 1) % ids.size()]]), 1.0))
	print("homes apart ", far, "  middle ", U.homes[1])
	var each := {}
	for i in U.things:
		var q: Dictionary = U.things[i]
		each[[q.whose, q.kind]] = each.get([q.whose, q.kind], 0) + 1
	print("things ", each)
	ok(land().h == before.h, "the land is whole again")
	if pics:
		G.player.pitch = -.05
		for i in U.things:
			var q: Dictionary = U.things[i]
			if q.kind == 0 and q.whose == 1:
				put(G.terrain.at(q.p + Vector3(1.6, 0, 3.8)))
				G.player.yaw = .785
				break
		await G.wait(1.0)
		G.ui.shout("Triple!")
		G.ui.shout("Rampage!", Color("ff9a3a"))
		await G.wait(.4)
		await c.snap(M, "d_shard")
		for i in U.things:
			var q: Dictionary = U.things[i]
			if q.kind == 1 and q.whose == 0:
				put(G.terrain.at(q.p + Vector3(4, 0, 4)))
				G.player.yaw = .785
				break
		await G.wait(3.0)
		await c.snap(M, "d_scroll")
		G.bag = {"embercap": 3, "sunpetal": 4, "jestercap": 1, "skyfeather": 2}
		U.scrolls = 3
		G.ui.rec = ["embercap", "sunpetal", "skyfeather"]
		G.ui.show_panel("cauldron")
		await G.wait(.5)
		await c.snap(M, "d_brew")
		G.bag.merge({"voidpearl": 1, "nightshade": 2, "wanderingeye": 1, "dewbell": 2, "rumblestone": 1})
		G.ui.rec = ["voidpearl", "nightshade", "wanderingeye"]
		G.ui.show_panel("cauldron")
		await G.wait(.5)
		await c.snap(M, "d_brew2")
		G.ui.show_panel("map")
		await G.wait(.5)
		await c.snap(M, "d_map")
		G.ui.close()
		U.scrolls = 0
	var b: Array = await ask_to(l[0], "brewing")
	ok(b == [[1, 2], [0, 3], [0, 3], [0, 1], [0, 3], [0, 4, 0, 0]], "shards and scrolls are paid, potions are free of them: %s" % [b])
	b = await ask_to(l[0], "sip")
	ok(b == [2, 1], "a potion can be knocked away, or takes a second: %s" % [b])
	# two hands on one scroll
	for i in U.things.keys():
		if U.things[i].kind == 1 and U.things[i].whose == 0:
			var p: Vector3 = U.things[i].p
			for id in l:
				ask_.rpc_id(id, "go_to", [p])
			c_go_to([p])
			for id in l:
				await back
			for id in l:
				ask_.rpc_id(id, "open", [i])
			c_open([i])
			for id in l:
				await back
			break
	await G.wait(1.5)
	var sum: int = U.scrolls
	var left_ := []
	for id in l:
		var w: Dictionary = await ask_to(id, "duel")
		sum += w.scrolls
		left_.append(w.things)
	ok(sum == 1 and left_.all(func(n): return n == U.things.size()), "one scroll, one owner: %d, left %s of %d" % [sum, left_, U.things.size()])
	# falling out there
	await ask_to(l[0], "die")
	await G.wait(1.0)
	var w1: Dictionary = await ask_to(l[0], "duel")
	await G.wait(6.0)
	var w2: Dictionary = await ask_to(l[0], "duel")
	ok(w1.dead and w1.open == "" and not w2.dead and w2.at.distance_to(U.homes[l[0]]) < 3.0, "whoever falls in the wilds gets up at their start")
	U.left = .5
	ok(await _till("ready"), "the bell")
	await G.wait(1.0)
	good = true
	for id in l:
		var w: Dictionary = await ask_to(id, "duel")
		good = good and w.phase == "ready" and w.at.distance_to(U.ring()) < 24.0 and not w.cast and not w.hurt and w.hp == w.top and w.stones == _stones()
	ok(good and _stones() > 500, "everyone stands in the ring, whole and waiting. %d stones" % _stones())
	if pics:
		await G.wait(2.5)
		await c.snap(M, "d_ready")
		var at: Vector3 = G.player.global_position
		G.player.global_position = U.ring() + Vector3(0, 26, 62)
		var cam := Camera3D.new()
		M.add_child(cam)
		cam.fov = 60
		cam.look_at_from_position(U.ring() + Vector3(40, 46, 74), U.ring() + Vector3(0, 0, 0))
		G.player.global_position = at
		cam.current = true
		await G.wait(1.0)
		await c.snap(M, "d_ring")
		G.player.cam.current = true
		cam.queue_free()
	var round1 := 0
	for k in 2:
		U.left = minf(U.left, .5)
		ok(await _till("fight"), "round %d" % U.round_)
		await G.wait(1.0)
		if pics and k == 0:
			G.magic.cast(G.book[0], G.player.hand(), U.ring() + Vector3(0, 1, 0))
			for q in G.world.B.list.slice(U.n0, U.n0 + 3):
				G.world.B.hit(q.p + Vector3(0, 3, 0), 7.0, 90.0, Vector3.ZERO)
			G.terrain.crater(U.ring(), 8.0, 3.0)
			await G.wait(.7)
			await c.snap(M, "d_fight")
		elif k == 0:
			for q in G.world.B.list.slice(U.n0, U.n0 + 3):
				G.world.B.hit(q.p + Vector3(0, 3, 0), 7.0, 90.0, Vector3.ZERO)
			await G.wait(.8)
		round1 = _stones()
		for id in l:   # the host takes them down one after another
			for i in 40:
				G.net.pals[id].shape.damage(4000.0, "metal", Vector3.ZERO)
				await G.wait(.25)
				if G.net.pals[id].node.dead:
					break
			if U.phase == "fight" and id != l[-1]:
				await G.wait(3.0)
				ok(U.phase == "fight", "it goes on until one is left")
		ok(await _till("pause"), "round over")
		if pics and k == 0:
			await G.wait(.5)
			await c.snap(M, "d_pause")
		if k == 0:
			ok(U.wins[1] == 1 and U.last_win == 1, "one round to the host %s" % [U.wins])
			U.left = .5
			ok(await _till("ready"), "again")
			await G.wait(.6)
			ok(_stones() > round1, "the ring is repaired between rounds: %d, then %d" % [round1, _stones()])
			good = true
			for id in l:
				var w: Dictionary = await ask_to(id, "duel")
				good = good and not w.dead and w.hp == w.top and w.book == (4 if id == l[0] else 1) and w.wins == U.wins
			ok(good, "everyone is back up with the same spells")
	U.left = .3
	ok(await _till("over"), "the duel is decided")
	await G.wait(1.0)
	if pics:
		await c.snap(M, "d_over")
	good = U.champ == 1
	for id in l:
		var w: Dictionary = await ask_to(id, "duel")
		good = good and w.champ == 1 and w.open == "duel_end" and w.score == G.net.score
	ok(good, "every screen says the same, %s" % [G.net.score])
	U.finish()
	await G.wait(2.0)
	var ok_ := true
	for id in ids:
		var w: Dictionary = c_duel(null) if id == 1 else await ask_to(id, "duel")
		var t: String = _life() if id == 1 else await ask_to(id, "life")
		var paid: int = 150 if id == 1 else 40
		ok_ = ok_ and not w.on and w.gold == 77 + paid and w.builds == builds and w.won == (1 if id == 1 else 0)
		var a: Array = JSON.parse_string(lives[id])
		var z: Array = JSON.parse_string(t)
		z[0] -= paid
		if JSON.stringify(a) != JSON.stringify(z):
			ok_ = false
			for i in a.size():
				if JSON.stringify(a[i]) != JSON.stringify(z[i]):
					print("changed for %d: item %d  %s  ->  %s" % [id, i, str(a[i]).left(300), str(z[i]).left(300)])
	ok(ok_, "everyone has their own life back, and the prize")
	ok(land().h == before.h and land().off == before.off, "no trace of it on the land")
	if pics:
		G.look = {"hat": 6}
		G.ui.mirror_ok = true
		G.ui.show_panel("style")
		await G.wait(1.0)
		await c.snap(M, "d_crown")
		G.ui.close()
		await G.wait(.3)


## remembers its own life, and looks again once the line is gone
func c_alone(_a) -> void:
	var was := c_mark(null)
	set_meta("was", was)
	while G.net.live:
		await G.wait(.2)
	await G.wait(1.5)
	c.ok(not G.duel.on and _life() == was, "the host is gone, and the guest has their own life back")
	c.ok(G.world.B.list.size() == G.duel.n0, "and the ring is gone")
	set_meta("done", 1)


## people who walk out of a duel
func flee() -> void:
	var l: Array = await _all_in(2)
	var mine := c_mark(null)
	ask_.rpc_id(l[1], "alone", [])
	await G.wait(.6)
	ok(G.duel.start({"mins": 1.0, "wins": 1, "wild": false}) == "", "it starts")
	await G.wait(2.0)
	ok(G.rules.ff == false, "no fighting out there when that is switched off")
	ok(G.duel.start({"mins": 1.0, "wins": 1, "wild": false}) != "", "not twice")
	ask_.rpc_id(l[0], "quit", [])
	for i in 60:
		if G.net.pals.size() == 1:
			break
		await G.wait(.2)
	await G.wait(.5)
	ok(G.duel.on and G.duel.phase == "wilds" and G.duel.homes.size() == 2, "one leaves, two go on")
	G.duel.left = .3
	ok(await _till("ready"), "the bell")
	G.main.to_title()   # the host has had enough
	await G.wait(1.5)
	ok(not G.duel.on and _life() == mine, "the host has their own life back as well")
	await G.wait(3.0)


func c_loop(_a) -> Dictionary:
	var o := c_duel(null)
	var U = G.duel
	o.merge({"trip": U.trip, "points": U.points, "lead": U.lead, "earned": U.earned, "mine": U.mine, "lobby": U.lobby, "sandbox": G.sandbox, "day": G.day, "file": _bank()})
	return o


## a small adventure of their own, on disk
func c_own(_a) -> int:
	G.sandbox = false
	G.gold = 500
	G.save()
	G.sandbox = true
	return _bank()


func _bank() -> int:
	return int(JSON.parse_string(FileAccess.get_file_as_string("user://test_save_%d.json" % OS.get_process_id())).gold)


func _takes(who: int, l: Array) -> void:   # who wins this fight
	for id in [1] + l:
		if id == who:
			continue
		if id == 1:
			c_die(null)
		else:
			await ask_to(id, "die")
		await G.wait(.3)


## the mode of its own: wilds, fight, prize, and again
func loop() -> void:
	var pics: bool = c.opt("pics", "0") == "1"
	var U = G.duel
	var l: Array = await _all_in(int(c.opt("n", "2")))
	ok(U.lobby and G.sandbox and G.ui.open == "duel" and not G.rules.hurt, "the host waits in its own room")
	if pics:
		await G.wait(1.5)
		await c.snap(M, "l_room")
	var all: Array = [1] + l
	c_own(null)
	for id in l:
		await ask_to(id, "own")
	ok((await ask_to(l[0], "loop")).lobby, "the guests know what they have joined")
	var builds: int = G.world.B.list.size()
	var before := land()
	G.ui.pick_ = {"mins": 1, "wins": 1, "wild": true, "times": 3, "keep": true}
	U.start(G.ui.pick_)
	await G.wait(1.0)
	G.day = 9
	var old: Dictionary = U.homes.duplicate()
	var b: Array = await ask_to(l[0], "brewing")
	ok(b[0] == [1, 2], "brewing works in here")
	var winners := [1, l[0], 1]
	for k in 3:
		if k == 1:
			var here: Dictionary = await ask_to(l[0], "loop")
			ok(here.trip == 2 and here.phase == "wilds" and here.book == 4 and here.shards == 1 and not here.dead, "back in the wilds with the spells still there, and one more shard: %d" % here.shards)
			ok(here.things == U.things.size() and here.things >= 14 and U.homes[l[0]].distance_to(old[l[0]]) > 5.0 and here.at.distance_to(U.homes[l[0]]) < 4.0, "new things to find, in a new place")
			ok(G.day == 1 and here.day == 1, "nothing out there gets stronger")
			ok(_stones() == here.stones and _stones() > 2000, "the ring stands again")
			if pics:
				await G.wait(.5)
				await c.snap(M, "l_wilds")
		U.left = .3
		ok(await _till("ready"), "%s: the bell" % U.called())
		U.left = .3
		ok(await _till("fight"), "fight")
		await G.wait(.8)
		await _takes(winners[k], l)
		ok(await _till("pause"), "somebody won")
		ok(U.champ == winners[k], "the right one")
		if k < 2:
			U.left = .2
			ok(await _till("prize"), "the prize")
			await G.wait(.6)
			if pics:
				await c.snap(M, "l_prize%d" % k)
			for id in l:
				var w: Dictionary = await ask_to(id, "loop")
				ok(w.phase == "prize" and w.points == U.points and not w.dead, "the same table everywhere %s" % [w.points])
			U.left = .2
			ok(await _till("wilds"), "and out again")
			await G.wait(1.0)
	U.left = .2
	ok(await _till("over"), "three rounds and it is over")
	await G.wait(.8)
	if pics:
		await c.snap(M, "l_over")
	ok(U.lead == 1 and U.points[1] == 2 and U.points[l[0]] == 1, "most rounds won wins the match")
	var paid := true
	for id in all:
		var w: Dictionary = c_loop(null) if id == 1 else await ask_to(id, "loop")
		var due: int = 340 if id == 1 else (230 if id == l[0] else 120)
		print("gold %d: %d in the file, %d earned" % [id, w.file, w.earned])
		paid = paid and w.file == 500 + due and w.earned == due and w.lead == 1
	ok(paid, "the gold went to everybody's own adventure")
	U.finish()
	await G.wait(1.5)
	ok(not U.on and G.sandbox and U.lobby and G.ui.open == "duel" and G.world.B.list.size() == builds and land().h == before.h, "back in the waiting room, ready for another")
	# once more: endless, from nothing each time
	U.start({"mins": 1, "wins": 1, "wild": true, "times": 0, "keep": false})
	await G.wait(.8)
	await ask_to(l[0], "brewing")
	for k in 4:
		U.left = .2
		await _till("ready")
		U.left = .2
		await _till("fight")
		await G.wait(.5)
		await _takes(1, l)
		await _till("pause")
		U.left = .2
		await _till("prize")
		U.left = .2
		await _till("wilds")
	var z: Dictionary = await ask_to(l[0], "loop")
	ok(U.trip == 5 and z.trip == 5 and z.book == 1 and z.shards == 2 and z.scrolls == 0, "round 5 and still going, from nothing each time")
	U.enough()
	await G.wait(1.0)
	z = await ask_to(l[0], "loop")
	ok(U.phase == "over" and z.phase == "over" and z.lead == 1 and z.open == "duel_end", "until the host ends it")
	U.finish()
	await G.wait(1.0)


## how much a spell takes from another player who is running about. Never falls: what is lost is filled up and added up
var lost_ := 0.0
var stuck_ := 0.0


func c_meter(a) -> void:
	_meter(a[0])


func _meter(secs: float) -> void:
	var P = G.player
	lost_ = 0.0
	stuck_ = 0.0
	var t := 0.0
	var turn := 0.0
	var way := 1.0
	fix()
	while t < secs:
		var dt: float = M.get_process_delta_time()
		t += dt
		turn -= dt
		if turn < 0:
			turn = randf_range(.5, 1.1)
			way = -way
		M.auto_in = Vector2.ZERO if c.opt("still", "") else Vector2(way, randf_range(-.4, .4))
		if P.stuck():
			stuck_ += dt
		var top: float = G.max_hp()
		if P.dead:
			lost_ += 1.0
			P.revive()
		elif P.hp < top:
			lost_ += (top - P.hp) / top
		P.hp = top
		await M.get_tree().process_frame
	M.auto_in = Vector2.ZERO


func c_metered(_a) -> Array:
	return [lost_, stuck_]


func weigh() -> void:
	var k := int(c.opt("k", "0"))
	var of := int(c.opt("of", "3"))
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	var skip := ["fly", "rewind", "feather", "turnsky", "fairsky", "blink", "rainbow", "wildwood", "bouncy", "keep", "swapworld", "phoenix", "invis", "haste"]
	var l: Array = D.LEG.keys().filter(func(q): return not q in skip)
	for i in l.size():
		if i % of != k:
			continue
		var id: String = l[i]
		var s: Dictionary = D.leg_spell(id)
		var got := []
		for turn in 2:
			fix()
			G.net.reset_land()
			put(spot)
			await ask("put", [spot + Vector3(0, 0, -15)])
			await G.wait(.5)
			await ask("meter", [8.5])
			await cast(s, G.net.rival.mid(), 16 if id in ["tidebind", "telek", "stonecall", "breath"] else (3 if id in ["titan", "giant"] else 1))
			await G.wait(9.0 - (4.0 if id in ["tidebind", "telek", "stonecall", "breath"] else .3) - (1.6 if id in G.player.CHARGED else 0.0))
			var w: Array = await ask("metered")
			got.append("%.2f" % w[0])
			if turn == 1:
				got.append("held %.1f" % w[1])
		print("WEIGH %s %s" % [id, " ".join(PackedStringArray(got))])


## hold the barrier up for so long and see what gets through
func c_shield(a) -> void:
	_shield(a[0], a[1])


func _shield(secs: float, walk: bool) -> void:
	var P = G.player
	set_meta("sh", {})
	fix()
	P.ward = 0.0
	G.bar[0] = D.leg_spell("ward")
	P.sel = 0
	P.mana = 9999
	P.try_cast(true)
	var from: Vector3 = P.global_position
	var top: float = G.max_hp()
	var o := {"lost": 0.0, "ail": [], "broke": 0.0, "moved": 0.0, "left": 1.0}
	var t := 0.0
	if walk:
		M.auto_in = Vector2(0, 1)
	while t < secs:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		if P.lg.hold.get("id", "") != "ward":
			o.broke = t
			break
		P.try_cast(false)
		o.lost = maxf(o.lost, (top - P.hp) / top)
		o.left = P.ward
		if P.vel.length() > 12.0 and not o.has("pushed"):
			o["pushed"] = [snappedf(t, .1), P.vel.snapped(Vector3.ONE), P.global_position.snapped(Vector3.ONE), snappedf(P.ward, .01), "%.0f" % G.terrain.walk(P.global_position.x, P.global_position.z, P.global_position.y)]
		for k in P.st:
			if not k in o.ail:
				o.ail.append(k)
	o.moved = from.distance_to(P.global_position)
	o["cd"] = 0.0
	if o.broke == 0:
		P.lg._release()
		await G.wait(.3)
	else:
		await G.wait(.1)
	o.cd = P.cds.get("Lward", 0.0) - P.t
	M.auto_in = Vector2.ZERO
	set_meta("sh", o)


func c_shielded(_a) -> Dictionary:
	return get_meta("sh", {})


func ward() -> void:
	var pics: bool = c.opt("pics", "0") == "1"
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "cool": false}])
	M.clear_mobs()
	var way := Vector3(0, 0, -10)
	if pics:   # yours, and somebody else's
		put(spot)
		await ask("put", [spot + Vector3(1.5, 0, -7)])
		await G.wait(.6)
		look(G.net.rival.mid())
		_shield(1.6, false)
		await G.wait(.08)
		await c.snap(M, "w_rise")
		await G.wait(.6)
		G.player.struck(500, "fire", Vector3(0, 0, 9), "", false)
		await G.wait(.14)
		await c.snap(M, "w_own")
		await G.wait(2.0)
	await ask("put", [spot + way])
	put(spot)
	await G.wait(.5)
	await ask("shield", [2.0, false])
	await G.wait(1.0)
	ok(G.net.pal.has_state("ward"), "the other sees it stand")
	if pics:
		look(G.net.rival.mid())
		await c.snap(M, "w_pal")
	await G.wait(1.6)
	var w: Dictionary = await ask("shielded")
	print("held for nothing: ", w)
	ok(w.broke == 0 and w.left > .8 and w.cd < 6.0 and not G.net.pal.has_state("ward"), "let go early: back soon")
	for id in Array((c.opt("of", "meteor,hollow,punch,cutter,poly,bubble,tornado,nuke,cleave,shrine,bees,thunder,blackhole") as String).split(",")):
		fix()
		G.net.reset_land()
		put(spot)
		await ask("put", [spot + way])
		await G.wait(.5)
		var s: Dictionary = D.leg_spell(id)
		if id == "blackhole":   # run for it, under cover
			await cast(s, G.net.rival.mid())
			await G.wait(.8)
			await ask("shield", [5.0, true])
		else:
			await ask("shield", [5.0, false])
			await G.wait(.1)
			if id == "cleave":
				await cast(D.from_parts("fire", "bomb", "giant"), G.net.rival.mid(), 3)
			else:
				await cast(s, G.net.rival.mid())
		if pics and id in ["nuke", "shrine", "blackhole"]:
			for k in 3:
				await G.wait(.7)
				await c.snap(M, "w_%s%d" % [id, k])
		for k in 40:
			await G.wait(.2)
			w = await ask("shielded")
			if not w.is_empty():
				break
		print("WARD %s lost %.2f ails %s left %.2f broke at %.1f moved %.1f cd %.1f %s" % [id, w.lost, w.ail, w.left, w.broke, w.moved, w.cd, w.get("pushed", "")])
		ok(w.lost < .01 and w.ail.is_empty(), "nothing of %s gets through while it stands" % id)
		await G.wait(.4)



# ------------------------------------------------------------ 1.8: other kinds of people, their animals, and what nobody can see
func c_be(a) -> void:
	G.look = a[0]
	G.player.restyle()
	G.net.tell("look", [G.look])


func c_day(a) -> void:
	G.day_t = a[0]


func c_kin(_a) -> Dictionary:
	var P = G.player
	return {"wisp": P.has_state("wisp"), "dead": P.dead, "bones": P.kin.bones, "p": P.global_position, "form": P.form, "steed": P.steed.k if P.steed.on() else "", "hp": P.hp / G.max_hp()}


func c_step(a) -> void:
	G.player.global_position = a[0]


func c_fresh(_a) -> void:
	G.player.kin.anew()


func c_blow(_a) -> void:      # one, and only one
	G.player.ghost_t = 0.0
	G.player.shield = 0.0
	G.player.damage(9999.0, "fire")


## the wardrobe: before you set out, not after
func locked() -> void:
	G.ui.show_panel("pause")
	await G.wait(.3)
	G.ui.show_panel("style")
	await G.wait(.2)
	ok(G.ui.open == "style", "open for the host, in the sandbox")
	ok(not await ask("try_mirror"), "and for the guest")
	var was: int = G.player.race
	for i in [5, 8, 6, 0]:      # somebody else altogether, while the others watch
		G.look["race"] = i
		G.net.tell("look", [G.look])
		G.player.restyle()
		await G.wait(.5)
		ok(G.player.race == i and await ask("their_race") == i, "race %d, here and there" % i)
	G.look["race"] = was
	G.player.restyle()
	G.ui.close()
	G.sandbox = false
	G.ui.show_panel("pause")
	G.ui.show_panel("style")
	await G.wait(.2)
	ok(G.ui.open == "pause", "shut outside of it")
	G.sandbox = true
	G.ui.close()
	G.main.to_title()
	await G.wait(1.0)
	ok(not G.main.playing and G.ui.open == "title", "back at the title")
	ok(G.ui.panel.find_children("*", "Button", true, false).any(func(b): return b.text == "Wardrobe"), "the wardrobe is there")
	G.ui.show_panel("style")
	await G.wait(.5)
	ok(G.ui.open == "style", "and it opens")


func c_their_race(_a) -> int:
	return G.net.pal.race


func c_try_mirror(_a) -> bool:
	G.ui.show_panel("style")
	await G.wait(.2)
	return G.ui.open != "style" and G.main.playing


func folk() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	var pics: bool = c.opt("pics", "0") == "1"
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -8)])
	await G.wait(1.2)
	var pal = G.net.pal
	for i in 6:
		look(G.net.rival.mid())
		await G.wait(.1)
	# nobody here
	look(G.net.rival.mid())
	await G.wait(.4)
	ok(pal.plate.is_visible_in_tree() and pal.mdl.is_visible_in_tree() and M.hot == G.net.rival, "they stand there for all to see")
	if pics: await c.snap(M, "u_before")
	await ask("cast", [D.leg_spell("invis"), G.player.mid()])
	await G.wait(1.6)
	look(G.net.rival.mid())
	await G.wait(.4)
	ok(pal.has_state("invis") and not pal.mdl.is_visible_in_tree() and not pal.plate.is_visible_in_tree() and not pal.bar.is_visible_in_tree(), "invisible: no body, no name, no bar")
	ok(M.hot != G.net.rival and G.magic.nearest(G.net.rival.mid(), 4.0) != G.net.rival, "and nothing aims at them")
	if pics: await c.snap(M, "u_gone")
	await ask("cast", [D.from_parts("fire", "bolt", "swift"), spot + Vector3(20, 3, 0)])
	await G.wait(.8)
	ok(pal.mdl.is_visible_in_tree() and pal.plate.is_visible_in_tree(), "a spell gives them away")
	# skeleton
	await ask("be", [{"v": 2, "race": 3, "skin": "f2ead8", "hat": 5}])
	await G.wait(.6)
	ok(int(pal.looks.get("race", 0)) == 3, "they are a skeleton now")
	await ask("heal")
	await ask("blow")
	await G.wait(.8)
	var w: Dictionary = await ask("kin")
	ok(w.wisp and not w.dead and pal.has_state("wisp") and not pal.dead, "beaten once: a wisp, not a loss")
	print("folk: ", w, " bones here ", pal.kin.bones)
	ok(pal.kin.bones.distance_to(w.bones) < 1.0, "both know where the bones lie")
	if pics: await c.snap(M, "u_wisp")
	await G.wait(6.5)
	await ask("step", [w.bones + Vector3(.3, .2, 0)])
	await G.wait(1.2)
	w = await ask("kin")
	ok(not w.wisp and not w.dead and not pal.has_state("wisp"), "back in the bones, back in one piece")
	await ask("heal")
	await ask("step", [spot + Vector3(0, 0, -8)])
	await ask("fresh")
	await ask("blow")
	await G.wait(3.6)
	await ask("blow")
	await G.wait(1.4)
	w = await ask("kin")
	ok(pal.kin.bones_n == null and pal.kin.bones == Vector3.INF, "and the bones are not left lying about")
	ok(w.dead and pal.dead, "a wisp that is hit is gone for good")
	await ask("heal")
	await G.wait(.5)
	# wolf by night, golden, a dragon to sit on
	await ask("be", [{"v": 2, "race": 1}])
	G.day_t = .92
	await ask("day", [.92])
	await G.wait(1.6)
	w = await ask("kin")
	ok(w.form == "wolf" and pal.form == "wolf", "a wolf by night, on both screens")
	if pics: await c.snap(M, "u_wolf")
	G.day_t = .36
	await ask("day", [.36])
	await ask("be", [{"v": 2, "race": 0}])
	await G.wait(3.0)      # (no casting while the wolf is still coming or going)
	await ask("cast", [D.leg_spell("golden"), G.player.mid()])
	await G.wait(1.6)
	ok(pal.has_state("golden") and pal.form == "golden", "golden, on both screens")
	await ask("heal")
	await ask("cast", [D.leg_spell("ridedragon"), spot + Vector3(0, 0, -30)])
	await G.wait(2.2)
	w = await ask("kin")
	print("folk: riding ", w.steed, " ", pal.steed.k)
	ok(w.steed == "dragon" and pal.steed.on() and pal.steed.k == "dragon", "a dragon under them, on both screens")
	if pics: await c.snap(M, "u_ride")
	await ask("heal")


## each of the new spells, thrown both ways: does it land, does anything trip
func newer() -> void:
	var k := int(c.opt("k", "0"))
	var of := int(c.opt("of", "4"))
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	var l: Array = "plainmagic hexwall judge hellblaze lightrain flowers oneline spears bindsight scales hailstone golden kicharge vanish finalflash bigbang drill saw everyone dazzler spiral windstar greatball blackfire giantself repulse moonmake sandgrip gates lapse reversal domain blackflash hounds wheel bloodline clap elephant skyfist gatling oni firefist quake room conqueror crescent promise treasury gear oneaday riverwyrm cometstream invis cutter furnace hollow sparrow shrine punch".split(" ")
	if c.opt("only", ""):
		l = c.opt("only", "").split("+")
	var soft := ["hexwall", "flowers", "golden", "kicharge", "vanish", "gates", "wheel", "clap", "room", "gear", "giantself", "invis", "dazzler", "bindsight", "sandshell", "birdblade", "mirroreye"]
	for i in l.size():
		if i % of != k:
			continue
		var id: String = l[i]
		var got := []
		for side in 2:
			fix()
			await ask("heal")
			G.net.reset_land()
			put(spot)
			await ask("put", [spot + Vector3(0, 0, -11)])
			await G.wait(.4)
			if side == 0:
				await ask("meter", [float(c.opt("len", "3.2"))])
				await cast(D.leg_spell(id), G.net.rival.mid())
				await G.wait(float(c.opt("len", "3.2")) - .2)
				got.append((await ask("metered"))[0])
			else:
				_meter(float(c.opt("len", "3.2")))
				await ask("cast", [D.leg_spell(id), G.player.mid()])
				await G.wait(float(c.opt("len", "3.2")) - .2)
				got.append(lost_)
		print("NEWER %s %.2f %.2f" % [id, got[0], got[1]])
		if not id in soft:
			ok(got[0] > 0 or got[1] > 0, "%s reaches the other one" % id)


## how the big moves look on somebody else's screen
func posed() -> void:
	await ask("rules", [{"mobs": false, "hurt": false, "ff": false, "hp": 1.0}])
	M.clear_mobs()
	put(spot)
	await ask("be", [{"v": 2, "hat": 5, "cape": 1, "hair": 29, "top": 8, "pants": 7, "topc": "f4f4f8", "pantsc": "3a4a80", "neck": 1}])
	for q in [["elephant", .75], ["skyfist", .9], ["treasury", 1.4], ["quake", .30], ["golden", 2.2]]:
		G.net.reset_land()
		await ask("put", [spot + Vector3(0, 0, -7)])
		await G.wait(.8)
		look(G.net.rival.mid() + Vector3(0, .8, 0))
		c.snap(M, "v_%s_" % q[0])
		var t0 := G.now as float
		ask("cast", [D.leg_spell(q[0]), spot + Vector3(26, 1.5, -7)])
		while G.net.pal.cast_t <= 0 and G.now - t0 < 4.0:
			await M.get_tree().process_frame
		await G.wait(q[1])
		await c.snap(M, "v_" + q[0])
		ok(G.net.pal.cast_t > 0 or q[0] == "golden", "%s: the friend strikes the pose" % q[0])
		await G.wait(4.0)
		await ask("heal")


## the friend breathes the great fireball, holds it, and lets go
func c_breath(a) -> void:
	var P = G.player
	G.bar[0] = D.leg_spell("greatball")
	P.sel = 0
	P.cds.clear()
	P.mana = 9999
	look(a[0])
	await M.get_tree().physics_frame
	P.aim = a[0]
	P.try_cast(true)
	var t := 0.0
	while t < float(a[1]):
		if G.magic.legs.hold.has("id"):
			G.magic.legs.hold["seen"] = Time.get_ticks_msec()
		await M.get_tree().process_frame
		t += M.get_process_delta_time()


func c_tint(_a) -> Array:
	var S = G.player.steed
	return [S.hue, str(G.player.LOOK.tone(G.player.my_look()).to_html(false)), _dye(S.n)]


func _dye(n) -> String:
	if is_instance_valid(n):
		for m in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var q = m.get_active_material(i)
				if q is ShaderMaterial and q.get_shader_parameter("dye_red") != null:
					var v: Vector4 = q.get_shader_parameter("dye")
					return "%.2f %.2f %.2f" % [v.x, v.y, v.z]
	return ""


func _ball():
	for w in [G.magic.legs, G.net.pal.lg]:
		for q in w.get_children():
			if q.has_meta("great"):
				return q
	return null


## what the friend conjures looks the same from over here
func same() -> void:
	await ask("rules", [{"mobs": false, "hurt": false, "ff": false, "hp": 1.0}])
	M.clear_mobs()
	put(spot)
	await ask("be", [{"v": 2, "hat": 5, "cape": 1, "hair": 29, "top": 18, "pants": 7, "topc": "3a62d8", "pantsc": "e0a020", "neck": 1, "belt": 1}])
	await ask("put", [spot + Vector3(0, 0, -7)])
	await G.wait(1.0)
	var from: Vector3 = G.net.pal.global_position
	ask("breath", [spot + Vector3(-30, 10, -7), 2.2])
	var held := 0.0
	var far := 0.0
	var t := 0.0
	var out := 0.0
	while t < 6.0:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		var b = _ball()
		if b and b.global_position.length() > .1:      # (made this very frame)
			var d: float = b.global_position.distance_to(from)
			if t < 1.9:
				held = maxf(held, d)
			out = maxf(out, d)
	print("SAME fireball: while held it was at most %.1f m away, afterwards %.1f m" % [held, out])
	ok(held > .5 and held < 7.0, "the friend's fireball waits in front of them while they hold it")
	ok(out > 14.0, "and flies when they let go")
	await ask("cast", [D.leg_spell("ridedragon"), spot + Vector3(0, 0, -10)])
	await G.wait(3.0)
	var a: Array = await ask("tint")
	var S = G.net.pal.steed
	var mine_ := [S.hue, str(G.net.pal.LOOK.tone(G.net.pal.my_look()).to_html(false)), _dye(S.n)]
	print("SAME there ", a, " here ", mine_)
	ok(a[0] != "" and a[2] != "" and a == mine_, "dragon and giant are the same colours on both screens")


# ------------------------------------------------------------ the reworked moves, done over there and watched from here
func c_does(a) -> Dictionary:
	var P = G.player
	var A = G.magic.legs
	fix()
	P.states.clear()
	G.bar[0] = D.leg_spell(a[0])
	P.sel = 0
	P.cds.clear()
	P.st.clear()
	P.mana = 9999
	look(a[1])
	await M.get_tree().physics_frame
	P.aim = a[1]
	P.try_cast(true)
	var t := 0.0
	var poses := {}
	while t < float(a[2]):
		if A.hold.has("id"):
			A.hold["seen"] = Time.get_ticks_msec()
		P.gas2 = a[0] == a[3] and (fmod(t, 1.0) < .1 if t < 2.2 else t < 4.6)
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
		if P.cast_t > 0:
			poses[P.cast_k] = 1
	P.gas2 = false
	P.calm_t = 30.0
	return {"poses": poses.keys(), "form": P.form, "ry": P.mdl.rotation.y}


## charge it, point it at them, let go, and say how it went
func _fire(id: String, charge: float, wait: float, clicks: float, off := Vector3.ZERO) -> Dictionary:
	var P = G.player
	var A = G.magic.legs
	var K = M.clash
	fix()
	P.states.clear(); P.cds.clear(); P.st.clear()
	P.mana = 9999
	P.hp = G.max_hp()
	G.bar[0] = D.leg_spell(id)
	P.sel = 0
	K.bot = clicks
	K.last = ""
	var foe = G.net.pals.values()[0].shape
	var aim := func() -> void:
		var q: Vector3 = foe.mid() + off
		look(q)
		P.aim = q
	aim.call()
	await M.get_tree().physics_frame
	aim.call()
	P.try_cast(true)
	var t := 0.0
	var met := 0.0
	var at0 := Vector3.INF
	var x := 0.0
	var res := "no clash"
	var kb := 0
	var end := 0          # and they go on clicking after it
	var again := -1
	while t < wait:
		if K.last != "" and again < 0 and not P.dead:
			if end == 0:
				end = Time.get_ticks_msec()
				G.bar[0] = D.from_parts("fire", "bolt", "")
				P.last_cast = -99.0
			P.cds.clear()
			P.try_cast(true)
			P.melee()
			if P.last_cast > -50.0 or P.melee_t > 0:
				again = Time.get_ticks_msec() - end
		if t < charge and A.hold.has("id"):
			A.hold["seen"] = Time.get_ticks_msec()
		elif t >= charge and A.hold.has("id"):
			A._release()
		if id in ["spiral", "sparrow"]:      # these have to be carried there
			M.auto_in = Vector2(0, -1) if not K.on_me() and K.last == "" and t < charge + 1.5 else Vector2.ZERO
		await M.get_tree().process_frame
		aim.call()
		t += M.get_process_delta_time()
		if K.on_me():
			met += M.get_process_delta_time()
			var b = K.bouts[0]
			if at0 == Vector3.INF:
				at0 = b.at
			x = b.x
			kb = K.bouts.size()
		if K.last != "":
			res = K.last
	K.bot = 0.0
	M.auto_in = Vector2.ZERO
	return {"res": res, "met": snappedf(met, .1), "x": snappedf(x, .01), "hp": snappedf(P.hp / G.max_hp(), .01), "left": K.shots.size() + K.bouts.size(), "again": again, "dead": P.dead, "n": kb, "gap": snappedf(P.global_position.distance_to(foe.global_position), .1)}


func c_clash(a) -> Dictionary:
	return await _fire(a[0], a[1], a[2], a[3], a[4])


func clashes() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "mana": true, "cool": true}])
	M.clear_mobs()
	G.god = false
	var here := spot
	var to := spot
	for i in 40:      # somewhere with a clear view across
		var o: Vector3 = G.terrain.at(spot + Vector3(G.to(60), 0, G.to(60)))
		var a := randf() * TAU
		var q: Vector3 = G.terrain.at(o + Vector3(cos(a), 0, sin(a)) * 42)
		var m := o + Vector3(0, 1.2, 0)
		if o.y > 1 and q.y > 1 and G.terrain.ray(m, (q + Vector3(0, 1.2, 0) - m).normalized(), 42.0).distance_to(q) < 3.0 and G.world.near(o.lerp(q, .5), 6).size() < 3:
			here = o
			to = q
			break
	for s in c.opt("pairs", "kame,1.6,6*kame,1.6,0").split("+"):
		var l: PackedStringArray = s.split("*")
		var A := l[0].split(",")
		var B := l[1].split(",")
		var off := Vector3(0, 14, 0) if l.size() > 2 else Vector3.ZERO
		G.net.reset_land()
		put(here)
		await ask("put", [to])
		await G.wait(1.3)
		var got := []
		var f := func() -> void:
			got.append(await ask("clash", [B[0], float(B[1]), 14.0, float(B[2]), off]))
		f.call()
		var mine := await _fire(A[0], float(A[1]), 14.0, float(A[2]), off)
		while got.is_empty():
			await M.get_tree().process_frame
		var r: Dictionary = got[0]
		print("MOVES clash %s against %s: here %s, there %s" % [l[0], l[1], mine, r])
		var opp := {"won": "lost", "lost": "won", "nobody": "nobody", "no clash": "no clash"}
		ok(opp[mine.res] == r.res, "%s: both computers agree who won" % s)
		ok(mine.left == 0 and r.left == 0, "%s: nothing is left over" % s)
		for q in [mine, r]:
			if q.res != "no clash":
				ok(q.again > 1000 and q.again < 2200 or q.dead and q.again < 0, "%s: no casting until everybody has stopped clicking (%d ms)" % [s, q.again])


func moves() -> void:
	await ask("rules", [{"mobs": false, "hurt": false, "ff": false, "hp": 1.0, "mana": true}])
	M.clear_mobs()
	put(spot)
	await ask("be", [{"v": 2, "hat": 5, "cape": 1, "hair": 29, "top": 18, "pants": 7, "neck": 1, "belt": 1, "tail": 6}])
	var sus: String = c.opt("sus", "")
	for id in c.opt("spells", "spiral").split("+"):
		await ask("put", [spot + Vector3(0, 0, -9)])
		await G.wait(.7)
		look(G.net.pal.mid())
		var P = G.net.pal
		var seen := {}
		var got := []
		var f := func() -> void:
			got.append(await ask("does", [id, spot + Vector3(-26, 3, -9), 5.4 if id == sus else 2.8, sus]))
		f.call()
		var t := 0.0
		while got.is_empty() and t < 12.0:
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			if P.cast_t > 0:
				seen[P.cast_k] = 1
			for k in ["sus_bow", "sus_cut"]:
				if P.has_state(k):
					seen[k] = 1
			if P.form != "":
				seen["form " + P.form] = 1
		await G.wait(1.6)
		print("MOVES ", id, ": there ", got, "  seen here ", seen.keys())
		ok(not got.is_empty() and not seen.is_empty(), id + ": the friend is seen doing it")
	await G.wait(.5)
	var r = G.net.pal.sk.get_node_or_null("TailRig")
	ok(r != null, "the friend has a monkey tail")



func c_faces(_a) -> Array:
	return [G.net.pal.mdl.rotation.y if G.net.pal else 0.0, G.player.hp]


## the wishes, and what changed next to them: the blue dome's cut, a shield that has to hold, looking round while shouting
func wishes() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "mana": true, "cool": true}])
	M.clear_mobs()
	G.god = false
	for q in str(c.opt("of", "room,swallow,petals,creation,bladehill,golden")).split(","):
		fix()
		await ask("heal")
		G.net.reset_land()
		var far := 6.0 if q in ["room", "swallow"] else 12.0
		put(spot)
		await ask("put", [spot + Vector3(0, 0, -far)])
		await G.wait(.6)
		var R = G.net.rival
		if q == "golden":
			look(R.mid())
			G.bar[0] = D.leg_spell("golden")
			G.player.sel = 0
			G.player.mana = 9999
			await M.get_tree().physics_frame
			G.player.try_cast(true)
			var y0 := 0.0
			var t := 0.0
			var turned := 0.0
			var p1 := 0.0
			var on := false
			while t < 1.7:
				if G.magic.legs.hold.has("id"):
					G.magic.legs.hold["seen"] = Time.get_ticks_msec()
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
				if t > .8 and not on:
					on = true
					y0 = G.player.mdl.rotation.y
					p1 = (await ask("faces"))[0]
				if on:
					G.player.yaw += M.get_process_delta_time() * 2.0
					turned += M.get_process_delta_time() * 2.0
			var p2: float = (await ask("faces"))[0]
			var mine := absf(angle_difference(y0, G.player.mdl.rotation.y))
			print("MOVES golden: looked round by %.2f, body turned %.2f here and %.2f on the other screen, pose %s" % [turned, mine, absf(angle_difference(p1, p2)), G.player.cast_k])
			ok(turned > 1.0 and mine < .15, "you can look round while charging and the body stays put")
			ok(absf(angle_difference(p1, p2)) < .15, "the friend sees the same")
			continue
		if q == "petals":
			var got := []
			for up in 2:
				fix()
				await ask("heal")
				if up:
					await ask("cast", [D.leg_spell("petals"), G.player.mid()])
				await ask("meter0")
				await cast(D.leg_spell("crescent"), R.mid())
				await G.wait(1.6)
				got.append((await ask("lost0"))[0])
			print("MOVES petals: a black crescent costs %.2f without and %.2f behind the petals" % got)
			ok(got[0] > .1 and got[1] < .02, "the petals hold")
			continue
		if q == "room":
			await cast(D.leg_spell("room"), R.mid())
			await G.wait(1.4)
		await ask("meter0")
		var a: Vector3 = G.player.global_position
		await cast(D.leg_spell(q), R.mid())
		var secs := 2.0 if q in ["room", "swallow"] else 7.5
		var t := 0.0
		while t < secs:
			if t < 3.0 and G.magic.legs.hold.has("id"):
				G.magic.legs.hold["seen"] = Time.get_ticks_msec()
			elif G.magic.legs.hold.has("id"):
				G.magic.legs._release()
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		var w: Array = await ask("lost0")
		print("MOVES %s: takes %.2f of their health, I moved %.1f m" % [q, w[0], a.distance_to(G.player.global_position)])
		ok(w[0] > .1, "%s hurts the other player" % q)


func c_meter0(_a) -> void:
	lost_ = 0.0
	_lose()


## adds up what they lose until somebody asks
func _lose() -> void:
	var was: float = G.player.hp + G.player.shield
	stuck_ = 1.0
	while stuck_ > 0:
		await M.get_tree().process_frame
		var h: float = G.player.hp + G.player.shield
		lost_ += maxf(0.0, was - h) / G.max_hp()
		was = h


func c_lost0(_a) -> Array:
	stuck_ = 0.0
	return [lost_]


## those who come when you call: do they hurt the other player as well? Both ways round
func callers() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "mana": false}])
	M.clear_mobs()
	for id in c.opt("only", "manyme+ken").split("+"):
		var got := []
		for side in 2:
			fix()
			await ask("heal")
			G.net.reset_land()
			put(spot)
			await ask("put", [spot + Vector3(0, 0, -10)])
			await G.wait(.4)
			if side == 0:
				await ask("meter", [8.0])
				await _call_one(id, G.net.rival.mid())
				await G.wait(8.0)
				got.append((await ask("metered"))[0])
			else:
				_meter(8.0)
				ask("call_one", [id, G.player.mid()])
				await G.wait(8.2)
				got.append(lost_)
		print("CALLERS %s %.2f %.2f" % [id, got[0], got[1]])
		ok(got[0] > 0 and got[1] > 0, "%s hurts the other one, both ways" % id)


## a thousand of you, seen by the other one: do they arrive, keep up, and go again?
func thousand() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": false, "hp": 1.0, "mana": false}])
	M.clear_mobs()
	fix()
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -30)])
	var N := int(c.opt("n", "600"))
	var k := 0
	while k < N:
		for i in 8:
			k += 1
			var a := k * 2.4
			G.magic.legs._spawn("clone", G.terrain.at(spot + Vector3(cos(a), 0, sin(a)) * sqrt(float(k))), {"team": 1, "life": 60.0, "prop": [[]]})
		await M.get_tree().process_frame
	await G.wait(6.0)
	var r = await ask("crowd_is")
	print("CROWD here %d, over there %s" % [M.horde.all.size(), r])
	ok(r[0] >= N * .97 and r[1] >= N * .97, "everybody arrived, and is in sight")
	for i in 25:      # and now they walk
		G.player.global_position += Vector3(1.2, 0, 0)
		await G.wait(.1)
	var q := []
	for z in M.horde.all:
		q.append([z.nid, z.global_position])
	r = await ask("crowd_near", [q])
	print("CROWD off by %s" % [r])
	ok(r[0] < 3.0, "and they are about where they should be (%.2f m on the whole)" % r[0])
	for z in M.horde.all.duplicate():
		z.die(0, "")
	await G.wait(3.0)
	r = await ask("crowd_is")
	ok(r[0] == 0, "and gone again (%s)" % [r])


func c_crowd_is(_a) -> Array:
	return [M.horde.all.size(), M.horde.all.filter(func(z): return z.visible).size()]


func c_crowd_near(a) -> Array:
	var s := 0.0
	var w := 0.0
	for q in a[0]:
		var z = G.net.who(q[0])
		var d: float = z.global_position.distance_to(q[1]) if z else 50.0
		s += d
		w = maxf(w, d)
	return [s / a[0].size(), w]


func c_call_one(a) -> void:
	await _call_one(a[0], a[1])


func _call_one(id: String, at_: Vector3) -> void:
	var P = G.player
	if id == "manyme":
		await cast(D.leg_spell("manyme"), at_)
		await G.wait(1.0)
		for i in 6:      # they know who it is about
			G.net.angered(G.net.rival)
			await G.wait(1.0)
		return
	P.states.clear()
	P.steed.call_up(id, 20)
	await G.wait(1.2)
	for i in 3:
		look(at_)
		await M.get_tree().physics_frame
		P.aim = at_
		P.kin.do_(preload("res://scripts/pals.gd").MOVE[id])
		await G.wait(1.8)
	P.states.clear()


## what becomes of a friend who is drawn into something: pictures of them all the way, and what they are made of meanwhile
func pulled() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 60.0, "mana": true, "cool": true}])
	M.clear_mobs()
	var H: Vector3 = Vector3(180, 0, -60)
	for q in str(c.opt("of", "moonmake,blackhole")).split(","):
		fix()
		await ask("heal")
		G.net.reset_land()
		put(H)
		await ask("put", [H + Vector3(0, 0, -24)])
		await G.wait(1.0)
		var R = G.net.pal
		var lens := Camera3D.new()
		M.add_child(lens)
		lens.fov = 50
		await cast(D.leg_spell(q), R.global_position + Vector3(0, 0, -4))
		if c.opt("in", "") == "1":      # and somebody in there to look at
			G.magic.legs.hold["seen"] = Time.get_ticks_msec() + 5000
		lens.make_current()
		var im := []
		var t := 0.0
		var next := 0.0
		while t < float(c.opt("t", "9.6")):
			if t < 8.0 and G.magic.legs.hold.has("id"):
				G.magic.legs.hold["seen"] = Time.get_ticks_msec()
			var m: Vector3 = R.mid()
			lens.look_at_from_position(m + Vector3(3.2, 1.0, 3.2), m)
			if c.opt("in", "") == "1" and G.fields.size() > 0:      # from the very middle of it
				lens.look_at_from_position(G.fields[0].p + Vector3(2.2, .6, 0), G.fields[0].p + Vector3(-2.0, -.4, 0))
			await RenderingServer.frame_post_draw
			t += M.get_process_delta_time()
			if t >= next:
				next += float(c.opt("each", ".8"))
				var mt = R.mats[0]
				print("PULLED %s %.1f at %s up %.1f dead %s st %s states %s buffs %s | seen %s dis %.2f flash %.2f size %.2f sk %s" % [q, t, R.global_position.snappedf(.1), R.global_position.y - T.h(R.global_position.x, R.global_position.z), R.dead, R.st.keys(), R.states.keys(), R.buffs.keys(), R.mdl.is_visible_in_tree(), mt.get_shader_parameter("dissolve"), mt.get_shader_parameter("flash").a, R.size, R.sk.transform.basis.determinant()])
				if DisplayServer.get_name() != "headless":
					var g: Image = M.get_viewport().get_texture().get_image()
					g.resize(480, 270)
					im.append(g)
		lens.queue_free()
		if im.size() > 0:
			var all := Image.create(480 * 4, 270 * ceili(im.size() / 4.0), false, im[0].get_format())
			for i in im.size():
				all.blit_rect(im[i], Rect2i(0, 0, 480, 270), Vector2i(480 * (i % 4), 270 * (i / 4)))
			all.save_png("user://pulled_%s.png" % q)
		await G.wait(1.0)


func c_ride(a) -> void:
	G.player.states.clear()
	G.player.steed.call_up(a[0], 200)


func c_steed(_a) -> Array:
	var P = G.player
	return [P.steed.k, P.steed.share(), T.h(P.global_position.x, P.global_position.z), P.hp / G.max_hp(), P.global_position]


func c_leap(_a) -> void:
	G.player.jump()


## a friend on something large: it can be hit, it says how much is left of it, and it dies on both screens
func summons() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 5.0, "mana": true, "cool": true}])
	M.clear_mobs()
	var H := Vector3(180, 0, -60)
	var lens := Camera3D.new()
	M.add_child(lens)
	lens.fov = 55
	var im := []
	var snap := func() -> void:
		if DisplayServer.get_name() == "headless":
			return
		await RenderingServer.frame_post_draw
		var g: Image = M.get_viewport().get_texture().get_image()
		g.resize(640, 360)
		im.append(g)
	for q in str(c.opt("of", "bunta,manda,wolf")).split(","):
		fix()
		await ask("heal")
		G.net.reset_land()
		put(H)
		await ask("put", [H + Vector3(0, 0, -34)])
		await ask("ride", [q])
		await G.wait(1.8)
		var R = G.net.pal
		var S = G.net.rival
		ok(R.steed.k == q, "%s: they are on it here as well" % q)
		var h: float = R.steed.height()
		lens.make_current()
		var film := func(far := 1.0) -> void:
			var m: Vector3 = R.global_position + Vector3(0, h * .6 + .8, 0)
			lens.look_at_from_position(m + Vector3(h + 3, h * .3 + .5, h * 1.3 + 4) * far, m)
		film.call()
		var y0: float = T.h(R.global_position.x, R.global_position.z)
		await ask("leap")
		await G.wait(4.2)
		var d: Array = await ask("steed")
		print("PULLED %s: one landing, the ground went down %.2f here and %.2f there" % [q, y0 - T.h(R.global_position.x, R.global_position.z), y0 - d[2]])
		ok(absf(T.h(d[4].x, d[4].z) - d[2]) < .15, "%s: the same hole on both sides (%.2f, %.2f)" % [q, T.h(d[4].x, d[4].z), d[2]])
		var belly: Vector3 = R.global_position + Vector3(0, h * .3 + .3, 0)
		look(belly)
		await cast(D.from_parts("fire", "bolt", ""), belly)
		await G.wait(1.6)
		var e: Array = await ask("steed")
		print("PULLED %s: a bolt in the belly: %.3f left there, %.3f here, rider %.2f" % [q, e[1], R.steed.share(), e[3]])
		ok(e[1] < 1.0, "%s: hitting the body hurts it" % q)
		ok(absf(e[1] - R.steed.share()) < .06, "%s: both know how much is left" % q)
		film.call()
		await snap.call()
		var n := 0
		var half := false
		while R.steed.on() and n < 60:
			n += 1
			fix()
			S.damage(900.0, "fire")
			await G.wait(.45)
			if not half and R.steed.share() < .5:
				half = true
				film.call()
				await snap.call()
		film.call()
		for i in 5:
			await snap.call()
			await G.wait(.3)
		var f: Array = await ask("steed")
		print("PULLED %s: %d hard hits and it was dead; there on '%s', rider %.2f" % [q, n, f[0], f[3]])
		ok(f[0] == "" and not R.steed.on(), "%s: dead on both sides" % q)
		await G.wait(5.0)
		ok(not R.steed.on(), "%s: and it does not come back" % q)
		var lie: Array = G.fx.get_children().filter(func(x): return x.get_script() != null and String(x.get_script().resource_path).ends_with("fallen.gd") and not x.is_queued_for_deletion())
		for x in lie:
			print("PULLED still there: %s t %.2f down %.2f at %s floor %.2f v %s" % [x.k, x.t, x.down, x.p, x._floor(x.p), x.v])
		ok(lie.is_empty(), "%s: and nothing left lying about" % q)
	lens.queue_free()
	G.player.cam.make_current()
	put(H)
	fix()
	G.player.steed.call_up("ken", 60)
	await G.wait(1.5)
	G.player.steed.pool *= .4
	await G.wait(.8)
	await snap.call()
	if im.size() > 0:
		var all := Image.create(640 * 4, 360 * ceili(im.size() / 4.0), false, im[0].get_format())
		for i in im.size():
			all.blit_rect(im[i], Rect2i(0, 0, 640, 360), Vector2i(640 * (i % 4), 360 * (i / 4)))
		all.save_png("user://pulled_summons.png")


func c_farm(a) -> Array:
	var l := []
	for q in G.creatures:
		if q.kind in ["horse", "cow", "pig", "goat", "bear", "icebear", "monkey", "elephant", "camel", "packcamel", "sheep"] and q.global_position.distance_to(a[0]) < 30:
			l.append([q.nid, q.kind, snappedf(q.sc, .001), q.mk[1], q.global_position])
	l.sort_custom(func(x, y): return x[0] < y[0])
	return l


func c_houses(_a) -> Array:
	return [G.world.B.list.size(), G.world.B.list.reduce(func(n, b): return n + b.alive, 0), G.world.props.size()]


func c_folks(_a) -> Array:
	var l: Array = G.creatures.filter(func(q): return q.kind == "wizard").map(func(q): return q.nm)
	l.sort()
	return l


## the capital, its houses and the animals are the same for both, and a friend's health bar looks at you from every side
func city() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "mana": true, "cool": true}])
	var o: Vector3 = G.world.city + Vector3(0, 0, 40)
	put(o)
	await ask("put", [o + Vector3(0, 0, -7)])
	await G.wait(1.0)
	var a: Array = c_houses(0)
	var b: Array = await ask("houses", [0])
	ok(a == b, "the same city on both sides: %s, %s" % [a, b])
	var fa: Array = c_folks(0)
	var fb: Array = await ask("folks", [0])
	ok(fa.size() > 25 and fa == fb, "the same people live in it (%d, %d)" % [fa.size(), fb.size()])
	var lens := Camera3D.new()
	M.add_child(lens)
	lens.fov = 40
	var im := []
	if DisplayServer.get_name() != "headless":
		await ask("heal")
		G.ui.visible = false
		for i in 8:
			var m: Vector3 = G.net.pal.global_position + Vector3(0, 1.7, 0)
			var an := i * PI / 4
			lens.look_at_from_position(m + Vector3(cos(an) * 4, 0 if i % 2 else 2.2, sin(an) * 4), m)
			lens.make_current()
			await G.wait(.15)
			lens.look_at_from_position(m + Vector3(cos(an) * 4, 0 if i % 2 else 2.2, sin(an) * 4), m)
			await RenderingServer.frame_post_draw
			var g: Image = M.get_viewport().get_texture().get_image()
			g.resize(480, 270)
			im.append(g)
		var all := Image.create(480 * 4, 270 * 2, false, im[0].get_format())
		for i in 8:
			all.blit_rect(im[i], Rect2i(0, 0, 480, 270), Vector2i(480 * (i % 4), 270 * (i / 4)))
		all.save_png("user://pulled_city.png")
		G.player.cam.make_current()
	# a blast in a street
	var hs: Array = G.world.B.list.filter(func(q): return q.kind == "house" and q.p.distance_to(o) < 45)
	var h: Dictionary = hs[0]
	var i0: int = G.world.B.list.find(h)
	var n0: int = h.alive
	for i in 6:
		G.world.hurt(h.p + Vector3(0, 1.0, 0), 4.0, 300, "fire")
		await G.wait(.4)
	await G.wait(4.0)
	a = c_houses(0)
	b = await ask("houses", [0])
	print("PULLED a house of %d pieces has %d left; the city %s here, %s there" % [n0, h.alive, a, b])
	ok(h.alive < n0, "a blast takes pieces off house %d" % i0)
	ok(absi(a[1] - b[1]) <= 2, "and the same is standing on both sides")
	# the farms
	for q in G.world.pens:
		put(q.p + Vector3(3, 0, 3))
		await ask("put", [q.p + Vector3(-3, 0, 3)])
		G.life._farms()
		await G.wait(1.5)
		var x: Array = c_farm([q.p])
		var y: Array = await ask("farm", [q.p])
		var same = x.size() == y.size() and x.size() >= q.k.size()
		for i in mini(x.size(), y.size()):
			same = same and x[i][0] == y[i][0] and x[i][1] == y[i][1] and absf(x[i][2] - y[i][2]) < .01 and x[i][3].is_equal_approx(y[i][3])
		if not same: print("PULLED pen ", q.k, " ", q.p, " wait ", q.get("wait", 0.0) - G.now, " on ", q.get("on", []).size(), " gap ", G.net.gap(q.p), " wet ", G.terrain.h(q.p.x, q.p.z))
		ok(same, "the animals in the pen at %s are the same for both: %s | %s" % [q.p, x.map(func(z): return z[1]), y.map(func(z): return z[1])])
	var p: Dictionary = G.world.pens[0]
	put(p.p + Vector3(0, 0, 40))
	await G.wait(20.0)
	var out: Array = p.on.filter(func(q): return is_instance_valid(q) and Vector2(q.global_position.x - p.p.x, q.global_position.z - p.p.z).length() > p.r + 2.5)
	ok(out.is_empty() and p.on.size() == p.k.size(), "after a while they are all still in their pen")
	# a bear that is hit, and one that is dead
	put(Vector3(-30, 0, 20))
	await ask("put", [Vector3(-26, 0, 20)])
	for k in ["bear", "icebear", "elephant", "horse", "monkey", "goat"]:
		var m = M.spawn(k, T.at(Vector3(-28, 0, 27)), {"team": 2, "tint": G.life.coat(k)})
		await G.wait(.5)
		var had: int = m.team
		m.take(5.0, "fire", "", Vector3.ZERO, 1)
		await G.wait(.4)
		var want: int = 0 if k in ["bear", "icebear", "elephant"] else 2
		ok(m.team == want, "%s, once hit: %s" % [k, "fights back" if want == 0 else "runs"])
		await G.wait(1.6 if want == 0 else .4)
		m.take(99999.0, "fire", "", Vector3.ZERO, 1)
		await G.wait(.8)
		var left: Array = await ask("farm", [Vector3(-28, m.global_position.y if is_instance_valid(m) else 0.0, 27)])
		ok(not left.any(func(z): return z[1] == k), "%s: gone on both sides" % k)
		fix()


# ------------------------------------------------------------ the festival, with company
func c_play(a) -> void:
	G.bar[0] = D.leg_spell(a[0])
	G.player.sel = 0
	G.player.mana = 9999
	G.player.cds.clear()
	if a.size() > 1:
		var to_: Vector3 = (G.net.rival.mid() - G.player.cam.global_position).normalized()
		G.player.yaw = atan2(-to_.x, -to_.z)
		await G.wait(.15)
		to_ = (G.net.rival.mid() - G.player.cam.global_position).normalized()
		G.player.yaw = atan2(-to_.x, -to_.z)
		G.player.pitch = asin(to_.y)
	G.player.aim = G.net.rival.mid() if a.size() > 1 else G.player.mid() + G.player.facing() * 20
	G.player.try_cast(true)
	if a.size() > 2:      # held down for so long
		var A = G.magic.legs
		var t := 0.0
		while t < float(a[2]):
			if A.hold.has("id"): A.hold["seen"] = Time.get_ticks_msec()
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		A._release()


func c_tap(a) -> void:
	for q in a[0]:
		if q == "r":
			G.player.unmake()
			continue
		G.magic.legs.tap(q == "k")
		await G.wait(.12)


func c_drop(_a) -> void:
	G.player.sel = 1


func c_hears(_a) -> void:
	Sfx.heard = []


## [what was heard, is the other one's drum there, their run, my states, my health in tenths]
func c_heard(_a) -> Array:
	var n := {}
	for q in Sfx.heard:
		n[q] = n.get(q, 0) + 1
	var L = G.net.pals[G.net.pals.keys()[0]].gleg
	return [n, not L.kit.is_empty(), L.kit.get("run", 0), ["redbeat", "bluebeat"].filter(func(s): return G.player.has_state(s)), int(10 * G.player.hp / G.max_hp())]


func fest() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "mana": false}])
	M.clear_mobs()
	fix()
	await ask("heal")
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -6)])
	await G.wait(.5)
	# somebody plays, the other one listens; then the other way round
	await ask("hears")
	c_play(["drum"])
	await G.wait(.6)
	await c_tap(["ddkddk"])
	await c_tap(["rdk"])
	await G.wait(.5)
	var r = await ask("heard")
	ok(r[1] and r[2] == 8, "they see my drum, and every beat: %s" % [r])
	ok(r[0].get("taiko_don", 0) >= 4 and r[0].get("taiko_ka", 0) >= 2 and r[0].get("block_lo", 0) == 1 and r[0].get("block_hi", 0) == 1, "and hear which sound it was")
	G.player.sel = 1
	await G.wait(1.0)
	r = await ask("heard")
	ok(not r[1], "and I put it away")
	c_hears(0)
	ask("play", ["drum"])
	await G.wait(.8)
	ask("tap", ["dkdk"])
	await G.wait(1.2)
	r = c_heard(0)
	ok(r[1] and r[2] == 4, "I see theirs: %s" % [r])
	ask("drop")
	await G.wait(1.0)
	# a rhythm is for both, whoever plays it
	for q in [["redbeat", 2.2], ["bluebeat", 2.2]]:
		c_play([q[0]])
		await G.wait(q[1])
		r = await ask("heard")
		ok(G.player.has_state(q[0]) and r[3].has(q[0]), "%s from me: %s" % [q[0], r[3]])
		fix()
		ask("play", [q[0]])
		await G.wait(q[1])
		ok(G.player.has_state(q[0]), "%s from them" % q[0])
		await ask("heal")
		fix()
	G.player.hp = G.max_hp() * .2
	ask("play", ["lullbeat"])
	await G.wait(3.2)
	ok(G.player.hp > G.max_hp() * .75, "their slow song does me good: %.0f %%" % (100 * G.player.hp / G.max_hp()))
	# and the ones that hurt, both ways
	for q in [["bigdon", 1.8, 4.0], ["fever", 3.0, 5.0], ["autobeat", 0.0, 5.0], ["halfbeat", 0.0, 5.0]]:
		fix()
		await ask("heal")
		G.net.reset_land()
		put(spot)
		await ask("put", [spot + Vector3(0, 0, -6)])
		await G.wait(.6)
		await ask("meter", [q[2]])
		c_play([q[0], 1, q[1]])
		await G.wait(q[2] + .2)
		var there: float = (await ask("metered"))[0]
		fix()
		await ask("heal")
		put(spot)
		await ask("put", [spot + Vector3(0, 0, -6)])
		await G.wait(.6)
		_meter(q[2])
		ask("play", [q[0], 1, q[1]])
		await G.wait(q[2] + .2)
		ok(there > 0 and lost_ > 0, "%s: %.0f from me, %.0f from them" % [q[0], there, lost_])


# ------------------------------------------------------------ the boss waves, together
func c_wave(_a) -> Dictionary:
	var U = G.duel
	var P = G.player
	return {"on": U.on, "wv": U.wv, "phase": U.phase, "n": U.n, "who": U.who, "twist": U.twist, "picks": U.picks, "hand": U.hand, "open": G.ui.open, "book": G.book.size(), "dead": P.dead, "hp": P.hp / G.max_hp(), "sums": U.sums, "at": P.global_position, "hurt": G.rules.hurt, "gold": G.gold,
		"foes": G.creatures.filter(func(q): return q.kind != "player" and q.boss and not q.dead).map(func(q): return [q.kind, roundi(q.maxhp), roundi(q.hp), q.global_position])}


func c_take(a) -> void:
	var U = G.duel
	while U.picks[0] > 0 and U.hand[0].size() > 0: U.take_spell(U.hand[0][0])
	while U.picks[1] > 0 and U.hand[1].size() > 0: U.take_boon("mend" if a.size() > 0 and "mend" in U.hand[1] else U.hand[1][0])


func c_fall(_a) -> void:
	G.duel.bless.erase("again")
	G.player.ghost_t = 0.0
	G.player.shield = 0.0
	for i in 40:
		if G.player.dead: return
		G.player.damage(9999.0, "fire")
		await G.wait(.1)


func c_fell_it(_a) -> void:
	for q in G.creatures.duplicate():
		if q.kind != "player" and q.boss and not q.dead:
			q.damage(q.maxhp * 1.01, "arcane")


func bosses() -> void:
	var U = G.duel
	var l: Array = await _all_in(1)
	var id: int = l[0]
	var mine := c_mark(null)
	var theirs: String = await ask_to(id, "mark")
	ok(U.start({"waves": true}) == "", "waves start with a friend")
	await G.wait(1.5)
	var w: Dictionary = await ask_to(id, "wave")
	var m := c_wave(null)
	ok(w.on and w.wv and w.phase == "ready" and w.n == 1 and w.who == m.who and w.open == "cards" and w.picks == [2, 0], "both choose: %s, %s" % [w.phase, w.picks])
	ok(w.hand != m.hand, "each has cards of their own")
	c_take([])
	await G.wait(3.0)
	ok(U.phase == "ready", "nobody is left behind while they choose")
	await ask_to(id, "take", [])
	ok(await _till("fight", 6.0), "both are done: it begins")
	await G.wait(3.0)
	w = await ask_to(id, "wave")
	m = c_wave(null)
	ok(w.phase == "fight" and w.foes.size() == m.foes.size() and w.foes.size() > 0 and w.foes[0][0] == m.foes[0][0] and w.foes[0][1] == m.foes[0][1], "the same boss for both: %s | %s" % [m.foes, w.foes])
	ok(w.book == 3 and m.book == 3 and w.hurt, "two new spells each")
	# the friend goes down, and is helped up
	ask_.rpc_id(id, "fall", [])
	await G.wait(1.6)
	w = await ask_to(id, "wave")
	ok(w.dead and U.phase == "fight", "one down, the fight goes on")
	var t0 := G.now
	while G.now - t0 < 7.0:
		G.player.hp = G.max_hp()
		if G.player.dead: G.player.revive()
		c_go_to([G.net.pals[id].node.global_position + Vector3(1.2, 0, 0)])
		await G.wait(.1)
		if not G.net.pals[id].node.dead: break
	await G.wait(.4)
	w = await ask_to(id, "wave")
	ok(not w.dead and w.hp > .3, "helped back up in %.1f s" % (G.now - t0))
	ok(U.sums[1][2] == 1 and U.sums[id][1] == 1, "and it is remembered: %s" % [U.sums])
	# the guest lands the last blow
	ask_.rpc_id(id, "fell_it", [])
	ok(await _till("pause", 5.0), "beaten")
	w = await ask_to(id, "wave")
	ok(float(U.sums[id][0]) > 0, "the damage is theirs: %s" % [U.sums])
	ok(await _till("ready", 8.0), "and the next one")
	w = await ask_to(id, "wave")
	m = c_wave(null)
	ok(w.n == 2 and w.picks == [1, 1] and w.who == m.who and w.twist == m.twist, "wave 2 for both: %s %s" % [w.who, w.twist])
	c_take([]); await ask_to(id, "take", [])
	await _till("fight", 6.0)
	await G.wait(2.5)
	ask_.rpc_id(id, "fall", [])
	c_fall(null)
	ok(await _till("over", 12.0), "everybody down: over")
	w = await ask_to(id, "wave")
	ok(w.phase == "over" and w.open == "duel_end" and w.sums == U.sums, "the same page for both: %s" % [U.titles()])
	U.once_more()
	await G.wait(1.5)
	w = await ask_to(id, "wave")
	ok(w.phase == "ready" and w.n == 1 and w.book == 1 and w.picks == [2, 0] and w.open == "cards", "again, from the top")
	U.finish()
	await G.wait(1.5)
	var a: Array = JSON.parse_string(mine)
	var z: Array = JSON.parse_string(_life())
	a[0] += 0.0 if G.sandbox else 40.0
	ok(JSON.stringify(a) == JSON.stringify(z), "my own life is back")
	a = JSON.parse_string(theirs)
	z = JSON.parse_string(await ask_to(id, "life"))
	a[0] += 0.0 if G.sandbox else 40.0
	ok(JSON.stringify(a) == JSON.stringify(z), "and theirs")
	# walks out in the middle
	U.start({"waves": true})
	await G.wait(1.0)
	c_take([]); await ask_to(id, "take", [])
	await _till("fight", 6.0)
	await G.wait(2.0)
	ask_.rpc_id(id, "bye", [])
	await G.wait(6.0)
	ok(U.on and U.phase == "fight" and U.homes.size() == 1, "a friend leaves, the fight goes on: %s %s" % [U.phase, U.homes.keys()])
	U.finish()
	await G.wait(1.0)
	ok(not U.on, "and ends well")


# ------------------------------------------------------------ close your eyes
func c_blind(a) -> Array:
	if a and a.size() > 0:
		look(a[0])
		await G.wait(.3)
		G.fx.blind = 0.0
	return [G.fx.blind, G.player.hp / G.max_hp()]


func flared() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -12)])
	await G.wait(.6)
	var s := D.leg_spell("dazzler")
	for q in [["towards", 0.0, true], ["a little beside", 38.0, true], ["sideways", 110.0, false], ["away", 180.0, false]]:
		fix()
		await ask("heal")
		var they: Vector3 = G.net.rival.mid()
		var to: Vector3 = (G.player.mid() - they).rotated(Vector3.UP, deg_to_rad(q[1]))
		await ask("blind", [they + to])
		await cast(s, they)
		await G.wait(.7)
		var r: Array = await ask("blind")
		ok((r[0] > 1.0) == q[2] and r[1] > .99, "looking %s: blind for %.1f s, health %.0f %%" % [q[0], r[0], r[1] * 100])
	ok(G.fx.blind == 0.0, "not whoever did it")
	await ask("blind", [spot + Vector3(0, 1, 0)])
	await ask("rules", [{"mobs": false, "hurt": true, "ff": false, "hp": 1.0}])
	fix()
	await cast(s, G.net.rival.mid())
	await G.wait(.7)
	ok((await ask("blind"))[0] > 2.0, "with friendly fire off you still should not have looked")
	var l := []
	for i in 2:
		var g: Node3D = M.spawn("golem", T.at(spot + Vector3(-8 if i else 8, 0, 3)), {})
		g.set_process(false)
		g.set_physics_process(false)
		g.rotation.y = atan2(spot.x - g.position.x, spot.z - g.position.z) + PI * i
		l.append(g)
	await G.wait(.3)
	fix()
	var hp: float = l[0].hp
	await cast(s, l[0].mid())
	await G.wait(.7)
	ok(l[0].has("dazzle") and not l[1].has("dazzle") and l[0].hp == hp, "a golem that looks is blinded, one that does not is not, nobody is hurt")


# ------------------------------------------------------------ anything you can do. apes: of, k: which part of the list
func apes() -> void:
	var ids: Array = D.LEG.keys().filter(func(i): return i != "mirroreye")
	if c.opt("only", ""):
		ids = c.opt("only", "").split("+")
	var k := int(c.opt("k", "0"))
	var of := int(c.opt("of", "1"))
	await ask("rules", [{"mobs": false, "hurt": false, "ff": true, "hp": 1.0, "mana": false, "cool": true}])
	M.clear_mobs()
	var missed := []
	var P = G.player
	var A = G.magic.legs
	var forms := ["bolt", "barrage", "beam", "nova", "wall", "rain", "orbit", "familiar", "vortex", "trap", "wave", "blade", "bomb", "fangs", "serpent", "dash"]
	var l := []
	for i in ids.size():
		if i % of == k:
			l.append(D.leg_spell(ids[i]))
	if k == 0 and c.opt("only", "") == "":
		for f in forms:
			l.append(D.from_parts("storm", f, ""))
	for s in l:
		fix()
		P.steed.off()
		var K = G.main.clash
		K.bot = 40.0
		var w0 := 0.0
		while w0 < 14.0 and (K.busy() or K.shots.size() > 0 or G.main.stopped() or P.stuck()):      # whatever the last one started has to be over
			await M.get_tree().process_frame
			w0 += M.get_process_delta_time()
		K.bot = 0.0
		await ask("heal")
		G.net.reset_land()
		put(spot)
		await ask("put", [spot + Vector3(0, 0, -20)])
		await G.wait(.35)
		var foe = G.net.pals.values()[0].node
		look(foe.mid())
		P.hp = G.max_hp()
		P.mana = 60.0
		P.quick_s = null
		G.bar[0] = D.leg_spell("mirroreye")
		P.sel = 0
		A.hold = {}
		P.try_cast(true)
		await G.wait(.15)
		if not A.peek.has("H"):
			print("NEWER not open before %s: stuck %s idle %s gulp %s clash %s cd %s mana %s hold %s sts %s st %s dead %s sel %s steed %s bouts %s" % [s.leg, P.stuck(), P.kin.idle_hands(), P.gulp_t, G.main.clash.busy(), P.cds, P.mana, A.hold.get("id"), P.states.keys(), P.st, P.dead, P.spell().leg, P.steed.on(), K.bouts.map(func(b): return [b.a, b.b, b.x, b.t, b.seen, b.fix, K.push, K.shots.keys(), Time.get_ticks_msec()])])
		P.cds.clear()
		if s.form == "beam":
			ask("cast", [s, P.mid(), 8])
		else:
			ask("cast", [s, P.mid()])
		var t := 0.0
		var got := false
		var did := false
		while t < 3.2 and not got:
			did = did or foe.cast_t > 0
			A.touch("mirroreye")
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			look(foe.mid())
			got = P.cds.has(s.id) or G.magic.beams.size() > 0
		if not got:
			missed.append((s.leg if s.leg != "" else s.form) + (" (eyes shut)" if not A.peek.has("H") else "") + ("" if did else " (they never cast it)"))
		await G.wait(.3)
		A._release()
		A.peek = {}
		Input.flush_buffered_events()
	print("NEWER copied %d of %d, missed: %s" % [l.size() - missed.size(), l.size(), missed])
	ok(missed.is_empty(), "everything they do can be copied")
	# holding one thing, and then doing another at once
	for turn in 1:
		fix()
		P.steed.off()
		await ask("heal")
		put(spot)
		await ask("put", [spot + Vector3(0, 0, -20)])
		await G.wait(1.0)
		var foe = G.net.pals.values()[0].node
		look(foe.mid())
		P.mana = 9999.0
		G.bar[0] = D.leg_spell("mirroreye")
		P.try_cast(true)
		var names := {}
		var f := func() -> void:
			await ask("cast", [D.leg_spell("sandshell"), P.mid()])
			for q in ["judge", "nuke", "petals"]:
				await ask("cast", [D.leg_spell(q), P.mid()])
		f.call()
		var t := 0.0
		while t < 9.0:
			A.touch("mirroreye")
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
			look(foe.mid())
			for i in P.cds:
				if not names.has(i):
					print("NEWER line %.1f %s mana %d peek %s hold %s they %s %s" % [t, i, P.mana, A.peek.get("id"), A.hold.get("id"), foe.lg.hold.get("id"), foe.cast_k])
				names[i] = 1
		ok(names.has("Lsandshell") and names.has("Ljudge") and names.has("Lnuke") and names.has("Lpetals"), "one after another: %s" % [names.keys()])


func moons() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "mana": true, "cool": true}])
	M.clear_mobs()
	var P = G.player
	var A = G.magic.legs
	# the red moon: a golem that stares at you, and a wizard who looks away, then looks
	fix()
	A.peek = {}
	A.hold = {}
	await ask("heal")
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -14)])
	await G.wait(.8)
	var g: Node3D = M.spawn("golem", T.at(spot + Vector3(5, 0, -6)), {})
	g.set_process(false)
	g.set_physics_process(false)
	g.rotation.y = atan2(spot.x - g.position.x, spot.z - g.position.z)
	await ask("gaze", [spot + Vector3(0, 1, -60)])
	G.bar[0] = D.leg_spell("redmoon")
	P.mana = 9999
	P.try_cast(true)
	var t2 := 0.0
	while t2 < 1.6:
		A.touch("redmoon")
		await M.get_tree().process_frame
		t2 += M.get_process_delta_time()
	ok(not g.has("redmoon"), "the golem has to wait while there is a wizard about")
	await ask("gaze", [P.mid()])
	t2 = 0.0
	while t2 < 1.2:
		A.touch("redmoon")
		await M.get_tree().process_frame
		t2 += M.get_process_delta_time()
	var r: Array = await ask("red")
	print("NEWER moon hold %s got %s way %s sees %s aim %s" % [A.hold.get("id"), r, foe_().n.aim, A._meets(foe_()), P.mid()])
	ok(r[0] and not g.has("redmoon"), "the wizard gets it as soon as they look")
	await G.wait(5.0)
	fix()
	A.hold = {}
	await ask("put", [spot + Vector3(300, 0, 0)])
	await G.wait(.8)
	G.bar[0] = D.leg_spell("redmoon")
	P.mana = 9999
	P.try_cast(true)
	t2 = 0.0
	while t2 < 1.4 and not g.has("redmoon"):
		A.touch("redmoon")
		await M.get_tree().process_frame
		t2 += M.get_process_delta_time()
	ok(g.has("redmoon"), "and with nobody else near, the golem will do")


func c_gaze(a) -> void:
	look(a[0])
	G.player.aim = a[0]


func c_red(_a) -> Array:
	return [G.player.has("redmoon")]


# ------------------------------------------------------------ last words
func words() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	var U = G.ui
	var key := func(code: int, ch := 0) -> void:
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.unicode = ch if down else 0
			e.pressed = down
			if not U.chat_key(e):
				M.get_viewport().push_input(e)
	var write := func(t: String) -> void:
		for i in t.length():
			key.call(t.to_upper().unicode_at(i) if t[i] != " " else KEY_SPACE, t.unicode_at(i))
			await M.get_tree().process_frame
	for way in ["respawn", "send while dead"]:
		fix()
		put(spot)
		await G.wait(.5)
		key.call(KEY_ENTER)
		await write.call("wait i was")
		G.player.die()
		await write.call(" just")
		await G.wait(4.0)
		ok(U.open == "death", "%s: dead, and the panel is up" % way)
		await write.call(" about")
		ok(U.typing and U.chat_in.text == "wait i was just about", "%s: still writing: '%s'" % [way, U.chat_in.text])
		if way == "respawn":
			M.respawn()
			await write.call(" to win")
			ok(not G.player.dead and U.typing and U.chat_in.text == "wait i was just about to win", "alive again, same sentence: '%s'" % U.chat_in.text)
		key.call(KEY_ENTER)
		await G.wait(.6)
		var last: Array = await ask("heard_")
		ok(not U.typing and str(last[0]).contains("wait i was just about"), "%s: the friend reads: '%s'" % [way, last[0]])
	fix()
	if U.open != "":
		U.close()


func c_heard_(_a) -> Array:
	var l = G.ui.chat_log.get_children()
	return [l[-1].get_parsed_text() if l.size() > 0 else ""]


func foe_():
	return G.net.pals.values()[0].shape


## a skeleton falls apart under a beam that does not stop, and somebody is still hitting it
func slipped() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0, "mana": true, "cool": true}])
	M.clear_mobs()
	var p := Vector3(180, 0, -60)
	put(p)
	await ask("be", [{"v": 2, "race": 3, "skin": "f2ead8", "hat": 5}])
	await ask("put", [p + Vector3(0, 0, -12)])
	await G.wait(1.0)
	await ask("fresh")
	await ask("heal")
	var r: Array = await ask("storm")
	print("NEWER storm ", r)
	ok(r[0] and r[1] > 2.7 and r[1] < 3.5, "a wisp under fire lives through its first three seconds: %.2f" % r[1])
	ok(r[2], "and is mortal again afterwards")
	ok(r[3] > 12.0, "time enough to get %.1f m away" % r[3])
	ok(r[4] > 5.0, "and to fly %.1f m up" % r[4])


## everything at once and all the time: single blows, a beam, fire
func c_storm(_a) -> Array:
	var P = G.player
	var was := false
	var t0 := 0.0
	var from: Vector3 = P.global_position
	var far := 0.0
	var high := 0.0
	var t := 0.0
	P.damage(9999.0, "fire")
	while t < 8.0:
		if P.has_state("wisp"):
			was = true
			t0 = t
			far = P.global_position.distance_to(from)
			G.main.auto_in = Vector2(0, -1)
			P.pitch = .7
			high = maxf(high, P.global_position.y - G.terrain.h(P.global_position.x, P.global_position.z))
		if P.dead:
			break
		P.damage(40.0, "light", Vector3.ZERO, true)
		P.damage(40.0, "earth", Vector3(0, 0, 1))
		P.put("frozen", 1.0)
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
	G.main.auto_in = Vector2.ZERO
	return [was, t0, P.dead, far, high]


func c_enter(a) -> Array:
	var h: Vector3 = G.world.deep[a[0]].halls[1][0]
	G.player.global_position = Vector3(h.x, G.terrain.caves.under(h.x, h.z, h.y + 1.0) + .1, h.z)
	G.player.vel = Vector3.ZERO
	return [h]


func c_down(_a) -> Array:
	var P = G.player
	return [P.global_position, G.terrain.h(P.global_position.x, P.global_position.z), G.creatures.filter(func(q): return q.kind != "player" and not q.dead and q.team == 0 and q.global_position.distance_to(P.global_position) < 90.0).size(), P.hp, P.dead]


func c_holes(a) -> Array:
	var l := []
	for i in 60:
		var p: Vector3 = a[0] + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * i * .35 + Vector3(0, 1.0 + i % 11, 0)
		l.append(snappedf(G.terrain.caves.dens(p), .01))
	return l


func c_boreit(a) -> void:
	G.terrain.bore(a[0], a[1], 6.0, 6.0, .1)


func c_heights(a) -> PackedFloat32Array:
	var l := PackedFloat32Array()
	for z in range(-24, 25, 3):
		for x in range(-24, 25, 3):
			l.append(G.terrain.h(a[0].x + x, a[0].z + z))
	return l


func _same(x, y, by: float) -> int:
	var n := 0
	for i in x.size():
		n += int(absf(x[i] - y[i]) > by)
	return n


## one of you at home, the other three kilometres off and under a hill
func faraway() -> void:
	var T = G.terrain
	await ask("rules", [{"mobs": true, "hurt": false}])
	put(Vector3(0, 0, -30))
	var h: Vector3 = (await ask("enter", ["mine"]))[0]
	await G.wait(6.0)
	var d: Array = await ask("down")
	ok(d[0].distance_to(G.player.global_position) > 1500.0 and d[0].y < d[1] - 4.0, "your friend is %.0f m away and %.0f m under the grass" % [d[0].distance_to(G.player.global_position), d[1] - d[0].y])
	# they dig there; you were never there
	var a: Array = [h + Vector3(0, 3, 0), h + Vector3(9, 12, 4)]
	var was := c_holes([h])
	await ask("boreit", a)
	await G.wait(2.0)
	var x := c_holes([h])
	var y: Array = await ask("holes", [h])
	ok(_same(x, was, .3) > 5 and _same(x, y, .06) == 0, "what they dig out far away is dug out for you too (%d of 60 changed, %d differ)" % [_same(x, was, .3), _same(x, y, .06)])
	# a crater of yours, back home, and one at the far end of the world
	for p in [Vector3(-60, 0, -70), Vector3(-3400, 0, -1500), Vector3(3600, 0, 3300)]:
		var q: Vector3 = T.at(p)
		var h0 := c_heights([q])
		T.crater(q, 9, 5)
		await G.wait(1.5)
		var h1 := c_heights([q])
		var h2: PackedFloat32Array = await ask("heights", [q])
		ok(_same(h0, h1, .3) > 4 and _same(h1, h2, .06) == 0, "a crater at %s is the same for both (%d places changed, %d differ)" % [p, _same(h0, h1, .3), _same(h1, h2, .06)])
	# and then you go and see
	put(h)
	c_enter(["mine"])
	await G.wait(3.0)
	d = c_down(0)
	ok(d[0].y < d[1] - 4.0, "you can walk in after them")
	await same_mobs("together")
	for i in 3:
		T.heal(h, 60, 1.0)
		await G.wait(.6)
	await G.wait(1.5)
	x = c_holes([h])
	y = await ask("holes", [h])
	ok(_same(x, was, .06) == 0 and _same(y, was, .06) == 0, "put back, the dungeon is whole for both (%d, %d wrong)" % [_same(x, was, .06), _same(y, was, .06)])


func c_gear(_a) -> Dictionary:
	var n = G.net.pals.values()[0].node
	var L = n.lg
	if not L.worn():
		return {"on": false}
	return {"on": true, "R": L.rig.R.state, "L": L.rig.L.state, "p": L._end(L.rig.R), "who": L.rig.R.who != null, "slash": L.rig.slash, "mode": n.wire.get("mode", "-"), "at": n.global_position}


## somebody else on two wires
func wires() -> void:
	var P = G.player
	var L = M.legends
	await ask("rules", [{"mobs": false}])
	M.clear_mobs()
	var spot_ := Vector3(-1532, 0, -990)
	put(spot_)
	await ask("put", [spot_ + Vector3(6, 0, 6)])
	await G.wait(1.5)
	G.bar[0] = D.leg_spell("gear")
	P.sel = 0
	P.try_cast(true)
	await G.wait(.6)
	var q: Dictionary = await ask("gear")
	ok(q.on, "your friend sees you put it on")
	P.yaw = 0.0
	P.pitch = .12
	await G.wait(.2)
	L.rig["bot"] = {"R": true}
	var got := {}
	for i in 14:
		await G.wait(.08)
		if L.rig.R.state == 2:
			got = await ask("gear")
			break
	ok(got.get("R", 0) == 2 and got.p.distance_to(L._end(L.rig.R)) < .5, "and where your hook holds: %s, you say %s" % [got.get("p"), L._end(L.rig.R)])
	await G.wait(.35)
	got = await ask("gear")
	ok(got.mode == "air" and got.at.distance_to(P.global_position) < 6.0, "and you flying about (%s, %.1f m off)" % [got.mode, got.at.distance_to(P.global_position)])
	L.rig.bot = {}
	await G.wait(.5)
	got = await ask("gear")
	ok(got.R in [0, 3], "and letting go")
	L.rig.cd = 0.0
	P.try_cast(true)
	await G.wait(.12)
	got = await ask("gear")
	ok(got.slash < 1.0, "and the blades (%.2f s ago)" % got.slash)
	# a creature: the hook goes where it goes
	var c = M.spawn("troll", T_at(P.global_position + Vector3(0, 0, -22)), {"team": 0})
	c.maxhp = 99999.0
	c.hp = 99999.0
	await G.wait(1.0)
	P.vel = Vector3.ZERO
	L._tell_("hookR1", "k_hook", c.mid(), {"side": "R", "go": 1})
	L.rig.bot = {"R": true}
	L.rig.was["R"] = true
	await G.wait(.45)
	got = await ask("gear")
	ok(L.rig.R.who == c and got.who, "a hook in a giant is in the giant for both")
	L.rig.bot = {}
	P.unmake()
	await G.wait(.7)
	q = await ask("gear")
	ok(not q.on and not L.worn(), "and off again on both sides")


func T_at(p: Vector3) -> Vector3:
	return G.terrain.at(p)


# ------------------------------------------------- riddles below ground, and square holes
func c_cork(a) -> Array:
	var r: Dictionary = G.world.riddles.list[a[0]]
	return [r.st, r.done]


func c_floor(a) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for p: Vector3 in a[0]:
		o.append(G.terrain.h(p.x, p.z))
	return o


func corks() -> void:
	var P = G.player
	var R = G.world.riddles
	await ask("rules", [{"mobs": false}])
	M.clear_mobs()
	var a = null
	for i in R.list.size():
		if R.list[i].kind == "scales":
			a = i
			break
	var r: Dictionary = R.list[a]
	P.global_position = r.o + Vector3(0, .3, 0)
	await ask("put", [r.o + Vector3(1, .3, 0)])
	R.act(r, ["move", 0])
	await G.wait(.4)
	var q: Array = await ask("cork", [a])
	ok(q[0] == r.st and not q[1], "a jug you put on the scale is on your friend's too (%s, %s)" % [q[0], r.st])
	R.solve(r)
	G.net.tell("riddle", [r.i, r.st, ["move", 0], false, true])
	await G.wait(1.2)
	q = await ask("cork", [a])
	ok(q[1], "and the cork is out for both")
	# ---- square holes
	var s := Vector3(-1532, 0, -990)
	put(s)
	await ask("put", [s + Vector3(8, 0, -8)])
	await G.wait(1.5)
	fix()
	G.bar[0] = D.leg_spell("tribeam")
	P.sel = 0
	P.yaw = 0.0
	P.pitch = -.55
	await G.wait(.3)
	var o: Vector3 = G.terrain.at(P.global_position)
	var pts := []
	for x in range(-10, 11, 4):
		for z in range(0, 25, 3):
			pts.append(o + Vector3(x, 0, -z))
	var was: PackedFloat32Array = c_floor([pts])
	P.try_cast(true)
	for i in 30:
		await G.wait(.1)
		var A = G.magic.legs
		if i < 20 and A.hold.has("id"):
			A.hold["seen"] = Time.get_ticks_msec()
	await G.wait(2.0)
	var mine: PackedFloat32Array = c_floor([pts])
	var theirs: PackedFloat32Array = await ask("floor", [pts])
	var dug := 0
	var off := 0.0
	for i in pts.size():
		dug += int(was[i] - mine[i] > 1.0)
		off = maxf(off, absf(mine[i] - theirs[i]))
	ok(dug > 2 and off < .3, "the window's hole is the same for both (%d places dug, %.2f m apart at most)" % [dug, off])


func c_all25(_a) -> Dictionary:
	var X = M.sky.wx
	var P = G.player
	var other = G.net.rival.n
	var K = G.world.kettles
	return {"back": G.world.gems.back.keys(), "crystals": G.crystals, "pots": K.list.map(func(q): return [q.p, q.left]), "hot": K.near(P.global_position), "force": X.force, "fair": X.fair > G.now, "slides": X.slides.on.size(),
		"whales": G.creatures.filter(func(w): return w.kind == "whale").map(func(w): return w.global_position), "arms": other != null and other.has_state("arms") and other.more != null, "folk": G.creatures.filter(func(w): return w.kind == "local" and not w.dead).size(), "p": P.global_position, "hp": P.hp, "clock": X.clock(), "cloud": [X.cells.called.at, X.cells.on[X.cells.called.key].get("grow", 0.0)] if X.cells.called != null else null}


func c_hit25(a) -> void:
	G.world.hurt(a[0], a[1], a[2], a[3])


func c_pot25(_a) -> bool:
	G.kettles += 1
	return G.world.kettles.set_down()


func c_cold25(_a) -> void:
	for q in G.world.kettles.list:
		q.left = minf(q.left, .1)


func c_leg25(a) -> void:
	G.bar[0] = D.leg_spell(a[0])
	G.player.sel = 0
	G.player.cds.clear()
	G.player.mana = 9999
	G.player.aim = G.player.mid() + G.player.facing() * 10
	G.player.try_cast(true)
	for i in 20:
		G.player.lg.touch(a[0])
		await M.get_tree().process_frame


## stones, cauldrons, weather, avalanches, four arms, whales and townspeople, as both of them see it
func update25() -> void:
	var W = G.world
	var Z = W.gems
	var K = W.kettles
	var X = M.sky.wx
	for x in range(-3, 4):
		for z in range(-3, 4):
			Z._square(Vector2i(x, z))
	var ids: Array = Z.at.keys().filter(func(i): return i >= 0 and Z.at[i].amt == 1)
	for k in 2:
		var q: Dictionary = Z.at[ids[k]]
		put(q.p + Vector3(2.2, .2, 0))
		await ask("put", [q.p + Vector3(-2.2, .2, 0)])
		await G.wait(1.5)
		var mine: int = G.crystals
		var theirs: int = (await ask("all25")).crystals
		if k == 0:
			for i in 4: W.hurt(q.p + Vector3(0, .5, 0), 1.0, 30, "")
		else:
			for i in 4: await ask("hit25", [q.p + Vector3(0, .5, 0), 1.0, 30.0, ""])
		await G.wait(3.0)
		var w: Dictionary = await ask("all25")
		ok(ids[k] in w.back and Z.back.has(ids[k]) and G.crystals + w.crystals == mine + theirs + 1, "stone %d breaks for both, one crystal: mine %d to %d, theirs %d to %d. Broken here %s, there %s, %.1f m away, %d things about" % [k, mine, G.crystals, theirs, w.crystals, Z.back.has(ids[k]), ids[k] in w.back, q.p.distance_to(G.player.global_position), W.items.size()])
	# cauldrons
	var c0: Vector3 = T.at(W.spots["stable"] + Vector3(-34, 0, 26))
	put(c0)
	await ask("put", [c0 + Vector3(5, 0, 0)])
	await G.wait(.6)
	G.kettles = 1
	ok(K.set_down(), "one of mine")
	await G.wait(.5)
	var u: Dictionary = await ask("all25")
	ok(u.pots.size() == 1 and u.pots[0][0].distance_to(K.list[0].p) < .2 and absf(u.pots[0][1] - K.list[0].left) < 3.0, "is there for the other one")
	ok(await ask("pot25"), "and one of theirs")
	await G.wait(.5)
	ok(K.list.size() == 2, "for me")
	await ask("cold25")
	c_cold25(null)
	await G.wait(.6)
	ok(K.list.all(func(z): return z.left == 0.0), "both cold")
	await ask("hit25", [K.list[0].p, 2.0, 10.0, "fire"])
	await G.wait(.6)
	u = await ask("all25")
	ok(K.list[0].left > 290.0 and u.pots[0][1] > 290.0, "the other one's fire lights mine, here and there: %.0f %.0f" % [K.list[0].left, u.pots[0][1]])
	# weather
	X.force = "storm"
	await G.wait(9.5)
	u = await ask("all25")
	ok(u.force == "storm" and absf(u.clock - X.clock()) < 1.5, "the same weather: %s, clocks %.1f %.1f" % [u.force, u.clock, X.clock()])
	var mine_ = c_all25(null).cloud
	ok(mine_ != null and u.cloud != null and mine_[0].distance_to(u.cloud[0]) < 1.0 and absf(mine_[1] - u.cloud[1]) < .08, "the same cloud in the same place, as far along: %s %s" % [mine_, u.cloud])
	await ask("leg25", ["fairsky"])
	await G.wait(3.0)
	u = await ask("all25")
	ok(X.fair > G.now and u.fair, "and the spell clears it for both")
	# four arms
	await ask("put", [c0 + Vector3(4, 0, 0)])
	await ask("leg25", ["fourarms"])
	await G.wait(4.0)
	ok(G.net.rival.n.has_state("arms") and G.net.rival.n.more != null, "I see their four arms")
	# people and whales
	G.folk_on = true
	G.life.crowd.reset()
	G.rules.mobs = true
	G.net.tell("rules", [G.rules])
	put(T.at(W.spots["village"] + Vector3(4, 0, 6)))
	await ask("put", [T.at(W.spots["village"] + Vector3(8, 0, 6))])
	await G.wait(7.0)
	u = await ask("all25")
	var n0: Dictionary = c_all25(null)
	var CR = G.life.crowd
	print("UPDATE25 crowd: %d towns, village %s, cooked %d, day %.2f, moment %.2f, dead %d, wait %d" % [CR.towns.size(), CR.towns.village.who.size() if CR.towns.has("village") else -1, CR.cooked.size(), G.day_t, M.saga.moment(), CR.dead.size(), CR.wait.size()])
	print("UPDATE25 people %d and %d, whales %s and %s" % [n0.folk, u.folk, n0.whales, u.whales])
	ok(n0.folk > 3 and absi(n0.folk - u.folk) <= 2, "the same townspeople: %d %d" % [n0.folk, u.folk])
	if n0.whales.size() > 0 and u.whales.size() > 0:
		ok(n0.whales[0].distance_to(u.whales[0]) < 12.0, "the whale is in the same place")
	# snow
	var S = X.slides
	var way := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for t in 60:
		var l: PackedVector3Array = S.path(T.random_spot("peaks", rng))
		if l.size() > way.size() and l.size() < 70 and l[0].y - l[-1].y > 30:
			way = l
	ok(way.size() > 12, "a slope")
	if way.size() > 12:
		put(way[way.size() / 2] + Vector3(0, .3, 0))
		await ask("put", [way[way.size() / 2] + Vector3(3, .3, 0)])
		await ask("heal")
		await G.wait(1.5)
		var h0: float = (await ask("all25")).hp
		S.go(way, 18.0)
		await G.wait(1.0)
		u = await ask("all25")
		ok(u.slides == 1 and S.on.size() == 1, "it comes down for both")
		await G.wait(12.0)
		u = await ask("all25")
		print("UPDATE25 avalanche: guest %.0f to %.0f, I have %.0f" % [h0, u.hp, G.player.hp])
		ok(u.hp > h0 * .3, "and spares half of them")


## the friend sees my copies turn golden as well
func gold25() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": false, "hp": 1.0, "mana": false}])
	M.clear_mobs()
	fix()
	put(spot)
	await ask("put", [spot + Vector3(0, 0, -30)])
	for i in 60:
		var a := i * 2.4
		G.magic.legs._spawn("clone", G.terrain.at(spot + Vector3(cos(a), 0, sin(a)) * (2.0 + i * .12)), {"team": 1, "life": 120.0, "prop": [[D.leg_spell("golden"), D.leg_spell("fly")]]})
	await G.wait(14.0)
	var r0 = await ask("gold_is")
	G.player.states["golden"] = G.now + 60
	G.player.states["fly"] = G.now + 60
	G.player.global_position.y += 12
	await G.wait(5.0)
	var r = await ask("gold_is")
	await G.wait(4.0)
	print("GOLD later ", (await ask("gold_is"))[1])
	var mine: Array = c_gold_is(null)
	var A: Array = await ask("gold_why")
	var B_: Array = c_gold_why(null)
	for z in B_:
		for y in A:
			if y[0] == z[0] and str(y) != str(z):
				print("GOLDWHY here %s there %s" % [z, y])
	print("GOLD before %s, after %s, here %s" % [r0, r, mine])
	ok(r0[0] == 60 and r0[1] == 0 and r[1] > 25 and absi(r[1] - mine[1]) < 3, "golden copies here %d and over there %d" % [mine[1], r[1]])


func c_gold_is(_a) -> Array:
	return [M.horde.all.size(), M.horde.all.filter(func(z): return z.guise != null and z.guise.gilt or z.whole and z.body.has_state("golden")).size(), M.horde.guises.values().map(func(g): return [g.gilt, g.ready_]), M.horde.all.filter(func(z): return z.golden and z.flies).size(), M.horde.all.filter(func(z): return z.d.get("fly", 0.0) > 0).size(), M.horde.all.filter(func(z): return z.air).size(), M.horde.all[0].own_, M.horde.head(M.horde.all[0].own_).get("gold"), M.horde.head(M.horde.all[0].own_).get("can")]


func c_gold_why(_a) -> Array:
	var o := []
	for z in M.horde.all:
		o.append([z.nid, snappedf(z.phase, .001), z.flies, z.golden, z.whole, z.d.get("fly", 0.0) > 0, z.guise.gilt, z.visible, z.cloud])
	return o


## the hooks: whatever I do, the other one sees me do it
func wires26() -> void:
	var P = G.player
	put(G.terrain.at(Vector3(0, 0, -200)))
	await ask("put", [G.terrain.at(Vector3(6, 0, -200))])
	await G.wait(1.0)
	c_leg25(["gear"])
	await G.wait(1.5)
	var L = M.legends
	ok(L.worn(), "mine are on")
	var bot := {}
	L.rig["bot"] = bot
	# wound up, for as long as it is held
	for i in 40:
		L.wind()
		await M.get_tree().process_frame
	var u: Dictionary = await wind_ask_(L)
	ok(u.get("wind", false), "they see me wind up: %s" % [u])
	await G.wait(.7)
	u = await ask("wire26")
	ok(not u.get("wind", true), "and let go")
	# up there: a burst
	for q in [["d", "right"], ["s", "back"]]:
		P.global_position = G.terrain.at(Vector3(0, 0, -200)) + Vector3(0, 60, 0)
		P.vel = Vector3(0, 0, -25)
		P.air = true
		await G.wait(.6)
		bot[q[0]] = true
		await G.wait(.07)
		bot.erase(q[0])
		await G.wait(.07)
		bot[q[0]] = true
		await G.wait(.12)
		bot.clear()
		u = await ask("wire26")
		ok(u.get("ago", 9.0) < .8 and absf(wrapf(u.ba - P.wire.ba, -PI, PI)) < .6 and u.mode == "air", "they see me burst to the %s: %s, here %.2f" % [q[1], u, P.wire.ba])
		await G.wait(.8)


## (while it is still being held)
func wind_ask_(L) -> Dictionary:
	var box := {}
	var go := func(): box["u"] = await ask("wire26")
	go.call()
	for i in 200:
		L.wind()
		await M.get_tree().process_frame
		if box.has("u"):
			break
	return box.get("u", {})


func c_wire26(_a) -> Dictionary:
	var n = G.net.rival.n
	return {"mode": n.wire.get("mode", "?"), "wind": n.wire.get("wind", false), "ago": n.t - float(n.wire.get("burst", -9.0)), "ba": n.wire.get("ba", 9.0)}


# ------------------------------------------------------------ one of you on the moon
func c_diver(_a) -> Dictionary:
	var f = G.net.pals.values()[0].node if G.net.pals.size() > 0 and G.net.pals.values()[0].has("node") else null
	for q in G.creatures:
		if q.kind == "player" and not is_same(q, G.player):
			f = q
	return {"p": f.global_position if f else Vector3.ZERO, "w": T.pond(f.global_position.x, f.global_position.z) if f else 0.0}


## one goes swimming, the other has to see them go under
func ondive() -> void:
	var P = G.player
	var key := func(k: int, on: bool) -> void:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = on
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	G.ui.close()
	var z := 0.0
	for i in range(0, 4000, 10):
		if T.h(float(i), 3900.0) < -9.0:
			z = float(i)
			break
	P.global_position = Vector3(z, .5, 3900)
	P.vel = Vector3.ZERO
	await G.wait(3.0)
	var a: Dictionary = await ask("diver")
	ok(P.wet and a.p.distance_to(P.global_position) < 1.0, "both see the same swimmer: here %s, there %s" % [P.global_position, a.p])
	key.call(KEY_CTRL, true)
	await G.wait(1.5)
	key.call(KEY_CTRL, false)
	await G.wait(1.5)
	a = await ask("diver")
	ok(P.under and P.global_position.y < -3.0 and a.p.distance_to(P.global_position) < 1.0, "and the same diver: here %.1f, there %.1f" % [P.global_position.y, a.p.y])
	key.call(KEY_SPACE, true)
	await G.wait(2.6)
	key.call(KEY_SPACE, false)
	await G.wait(1.5)
	a = await ask("diver")
	ok(not P.under and a.p.y > -1.2, "and up again: here %.1f, there %.1f" % [P.global_position.y, a.p.y])


func c_onmoon(a):
	var P = G.player
	var L = G.luna
	if a.size() > 0:      # put there: how far from the middle
		G.main.sky.moon_dead = false
		G.main.sky.mt = 0.0
		G.main.sky.moon_gone = 0.0
		fix()
		L.home = Vector3(1, 0, 6)
		P.vel = Vector3.ZERO
		P.global_position = Vector3(2560 + a[0], T._h_up(2560 + a[0], -3584) + .3, -3584)
		await G.wait(.8)
	return {"on": L.on, "p": P.global_position, "hp": P.hp, "h": T._h_up(L.hit.x, L.hit.z), "hit": L.hit, "side": T._h_up(2700, -3500), "dead": P.dead, "gone": G.main.sky.moon_dead, "pal_seen": not G.net.pal.away(), "bangs": L.bangs[1].size(), "mt": G.main.sky.mt, "mod": T.mod.keys().filter(func(k): return T.lunar(k)).size()}


func onmoon() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	G.day_t = .85
	put(spot)
	await G.wait(.5)
	var a: Dictionary = await ask("onmoon", [0.0])
	ok(a.on, "the friend is up there, at %s" % a.p.snapped(Vector3.ONE))
	await G.wait(.6)
	var F = G.net.rival
	ok(G.net.pal.away() and not a.pal_seen and F.hidden(), "you do not see each other standing about")
	ok(G.luna.crowd() and G.luna.towards(G.net.pal.np).is_finite(), "but know where the other is")
	# a hole dug up there is a hole for me as well
	var h0: float = T._h_up(2700, -3500)
	await ask("hole", [Vector3(2700, h0, -3500), 24.0, 12.0])
	await G.wait(.6)
	var h1: float = T._h_up(2700, -3500)
	a = await ask("onmoon")
	ok(h0 - h1 > 6.0 and absf(a.side - h1) < .05, "a crater dug on the moon is here too: %.1f m deep, there %.1f" % [h0 - h1, h0 - a.side])
	# big things down here flash for whoever looks down
	G.net.op(0, "crater_", [T.at(spot + Vector3(30, 0, -30)), 14.0, 6.0, .2])
	await G.wait(.4)
	a = await ask("onmoon")
	ok(a.on and a.bangs > 0, "a crater down here is a flash from up there (%d)" % a.bangs)
	# and now the real thing
	await ask("onmoon", [170.0])
	fix()
	var P = G.player
	var s := D.leg_spell("kame")
	G.bar[0] = s
	P.sel = 0
	P.cds.clear()
	P.global_position = T.at(spot) + Vector3(0, .2, 0)
	var t := 0.0
	var shot := -1.0
	var hurt := -1.0
	var thrown := -1.0
	var deep := 0.0
	var low := 1e9
	P.mana = 9999
	_at_sky(P)
	P.try_cast(true)
	a = await ask("onmoon")
	var hm := 0.0
	while t < 22.0 and thrown < 0:
		P.mana = 9999
		for i in 6:
			_at_sky(P)
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		if t > 2.8 and P.lg.hold.has("id"):
			P.lg._release()
		a = await ask("onmoon")
		if a.gone and shot < 0:
			shot = t
			hm = a.h
			print("FAIL? it lands at %s, here it says %s, dug from there %s" % [a.hit, G.luna.hit, G.luna.spot(G.main.sky.moon_pos())])
		if shot >= 0:
			if a.on:
				deep = maxf(deep, hm - a.h)
			low = minf(low, a.hp)
			if hurt < 0 and a.hp < G.max_hp() - 2:
				hurt = t - shot
			if not a.on:
				thrown = t - shot
	ok(shot > 0 and G.main.sky.moon_dead, "the wave reached the moon on both sides (%.1f s)" % shot)
	ok(deep > 6.0 and hurt > 0, "it came down up there: %.1f m deep, hurt after %.1f s, lowest %.0f" % [deep, hurt, low])
	ok(thrown > 3.0, "and the moon went, %.1f s later, with the friend thrown off it" % thrown)
	await G.wait(1.0)
	a = await ask("onmoon")
	ok(a.gone and a.mod == 0 and T.mod.keys().filter(func(k): return T.lunar(k)).is_empty(), "no old holes left on either side")


## Moonfall with somebody on it, and then pulled down by the one who stands on it
func onfall() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	G.day_t = .85
	var P = G.player
	var L = G.luna
	var S = M.sky
	for turn in 2:
		G.day_t = .85
		put(spot)
		await G.wait(1.5)
		var a: Dictionary = await ask("onmoon", [0.0])
		ok(a.on, "turn %d: the friend is up there" % turn)
		await ask("hole", [Vector3(2700, T._h_up(2700, -3500), -3500), 20.0, 8.0])
		await G.wait(.5)
		var p: Vector3 = T.at(spot + Vector3(150, 0, 40)) if turn == 0 else T.at(Vector3(1, 0, 6))
		if turn == 1:
			put(T.at(Vector3(160, 0, 60)))
			await G.wait(.3)
		var h0: float = T.h(p.x, p.z)
		var n0 := _stand(p)
		var hp: float = a.hp
		if turn == 0:
			G.bar[0] = D.leg_spell("moon")
			P.sel = 0
			P.cds.clear()
			P.mana = 9999
			P.aim = p
			P.try_cast(true)
		else:
			await ask("pull")
		var t := 0.0
		var here_ := -1.0
		var there_ := -1.0
		var fell_ := false
		var t0 := Time.get_ticks_msec()
		var said := 0.0
		var hp_: float = P.hp
		while t < 17.0 and (here_ < 0 or there_ < 0):
			await M.get_tree().process_frame
			t = (Time.get_ticks_msec() - t0) * .001
			if absf(P.hp - hp_) > .5:
				print("MOVES hurt: %.1f s, %.0f to %.0f, at %s going %s ground %.0f foe %s" % [t, hp_, P.hp, P.global_position.snapped(Vector3.ONE), P.vel.snapped(Vector3.ONE), T.h(P.global_position.x, P.global_position.z), P.foe])
				hp_ = P.hp
			if t > said:
				said += 1.0
				var z_: Dictionary = await ask("fallen", [p])
				print("MOVES turn %d %.1f s: here fell %s busy %s day %.3f, there fell %s busy %s day %.3f on %s home %s fps %d at %s" % [turn, t, L.fell, P.lg.moon_busy, G.day_t, z_.fell, z_.busy, z_.day, z_.on, z_.home, z_.fps, z_.p])
			fell_ = fell_ or L.fell != null
			if here_ < 0 and S.moon_gone > .5:
				here_ = t
			if there_ < 0:
				a = await ask("onmoon")
				if not a.on:
					there_ = t
		ok(fell_ and here_ > 7.0 and there_ > 7.0 and absf(here_ - there_) < 1.0, "it came down on both sides: after %.1f s here, %.1f s there" % [here_, there_])
		for i in 60:
			await M.get_tree().process_frame
			if absf(P.hp - hp_) > .5:
				print("MOVES hurt after: frame %d, %.0f to %.0f, at %s going %s ground %.0f foe %s" % [i, hp_, P.hp, P.global_position.snapped(Vector3.ONE), P.vel.snapped(Vector3.ONE), T.h(P.global_position.x, P.global_position.z), P.foe])
				hp_ = P.hp
		await G.wait(.6)
		a = await ask("onmoon")
		ok(not a.on and a.hp < hp - 40 and not a.dead, "the friend was thrown off it: at %s, health %.0f of %.0f" % [a.p.snapped(Vector3.ONE), a.hp, hp])
		var q: float = (await ask("fallen", [p])).h
		ok(h0 - T.h(p.x, p.z) > 12.0 and absf(q - T.h(p.x, p.z)) < .1, "the same hole on both sides: %.1f m deep, there %.1f" % [h0 - T.h(p.x, p.z), h0 - q])
		var far_: float = T.h(p.x + 120, p.z) - (await ask("fallen", [p + Vector3(120, 0, 0)])).h
		ok(absf(far_) < .1, "and 120 m from the middle as well (%.2f)" % far_)
		ok(a.mod == 0 and T.mod.keys().filter(func(k): return T.lunar(k)).is_empty(), "the next moon is a whole one")
		await G.wait(4.0)
		ok(not P.dead, "whoever stands 170 m away lives (%.0f)" % P.hp)
		var z0: Dictionary = await ask("fallen", [p])
		var n1 := _stand(p)
		ok(n1[0] == z0.homes and n1[1] == z0.trees and n1[1] < n0[1] * .05 + 4 and n1[0] <= n0[0] * .05, "the same is gone on both sides: stones of houses %d to %d, there %d. Trees and such %d to %d, there %d" % [n0[0], n1[0], z0.homes, n0[1], n1[1], z0.trees])
		ok(not L.there() and not (await ask("fallen", [p])).there, "and there is no moon on either side")
		put(spot)
		G.bar[0] = D.leg_spell("rewind")
		P.cds.clear()
		P.mana = 9999
		P.try_cast(true)
		t = 0.0
		while t < 14.0 and not (L.there() and (await ask("fallen", [p])).there):
			await G.wait(.3)
			t += .3
		ok(L.there() and t < 14.0, "until the hour is unmade: back on both sides, after %.0f s" % t)
		await G.wait(2.0)
		q = (await ask("fallen", [p])).h
		ok(absf(T.h(p.x, p.z) - h0) < .1 and absf(q - h0) < .1, "and the land with it")
		await G.wait(1.5)
		z0 = await ask("fallen", [p])
		n1 = _stand(p)
		ok(n1[0] == n0[0] and z0.homes == n0[0] and absi(n1[1] - n0[1]) < 4 and absi(z0.trees - n0[1]) < 4, "and every house and tree: %d and %d stones of %d, %d and %d trees of %d" % [n1[0], z0.homes, n0[0], n1[1], z0.trees, n0[1]])
		G.day_t = .85


func c_fallen(a) -> Dictionary:
	return {"homes": _stand(a[0])[0], "trees": _stand(a[0])[1], "h": T.h(a[0].x, a[0].z), "there": G.luna.there(), "fell": G.luna.fell, "busy": G.player.lg.moon_busy, "day": G.day_t, "on": G.luna.on, "home": G.luna.home, "fps": Engine.get_frames_per_second(), "p": G.player.global_position}


## stones of houses and trees still there, near p
func _stand(p: Vector3) -> Array:
	var n := 0
	for b in G.world.B.list:
		if b.p.distance_to(p) < 220.0:
			n += b.alive
	return [n, G.world.near(p, 200.0).filter(func(e): return not e.has("solid")).size()]


func c_pull(_a) -> void:
	var P = G.player
	G.bar[0] = D.leg_spell("moon")
	P.sel = 0
	P.cds.clear()
	P.mana = 9999
	P.aim = P.mid() + P.facing() * 40
	P.try_cast(true)


func _at_sky(P) -> void:
	var d: Vector3 = M.sky.moon_pos()
	P.yaw = atan2(-d.x, -d.z)
	P.pitch = asin(clampf(d.y, -1, 1))


func c_hole(a) -> void:
	G.net.op(0, "crater_", [a[0], a[1], a[2], .2])


func c_rider(a):
	var P = G.player
	if a.size() > 0:
		match a[0]:
			"at":
				P.global_position = T.at(a[1])
				P.vel = Vector3.ZERO
			"use":
				M.use()
			"big":
				P.lg._colossus(Vector3.ZERO, Vector3.ZERO)
			"fist":
				P.aim = a[1]
				P.art("gslam", "earth")
			"wriggle":
				if P.grip != null:
					P.grip[2] = 1.0
		await G.wait(.5)
	return {"p": P.global_position, "k": P.steed.k, "offer": str(M._near_use()), "all": str(G.creatures.filter(func(q): return q.kind == "horse").map(func(q): return [q.team, q.sc, q.d.s, q.visible, q.dead, q.global_position.distance_to(P.global_position)])), "grip": P.grip != null, "hp": P.hp, "horses": G.creatures.filter(func(c): return c.kind == "horse").size(), "pal": G.net.pal.steed.k}


## a friend on a horse, a friend fifteen metres tall, and a friend in somebody's fist
func rider() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	G.day_t = .4
	put(spot)
	var at_: Vector3 = T.at(spot + Vector3(14, 0, 0))
	await ask("rider", ["at", at_])
	var h = M.spawn("horse", T.at(at_ + Vector3(2, 0, 0)), {"team": 2})
	h.keep = true
	await G.wait(1.0)
	var n0: int = G.creatures.filter(func(c): return c.kind == "horse").size()
	var a: Dictionary = await ask("rider")
	ok("ride" in a.offer, "the friend is offered the horse: %s %s" % [a.offer, a.all])
	a = await ask("rider", ["use"])
	await G.wait(.6)
	var F = G.net.pal
	ok(a.k == "horse" and F.steed.k == "horse", "on it, here and there: there '%s', here '%s'" % [a.k, F.steed.k])
	var n1: int = G.creatures.filter(func(c): return c.kind == "horse").size()
	ok(n1 == n0 - 1, "and it is not standing about as well: %d, before %d" % [n1, n0])
	a = await ask("rider", ["use"])
	await G.wait(.8)
	a = await ask("rider")
	var n2: int = G.creatures.filter(func(c): return c.kind == "horse").size()
	ok(a.k == "" and F.steed.k == "" and n2 == n0 and a.horses > 0, "off it again, and it waits: here %d, there %d" % [n2, a.horses])
	a = await ask("rider", ["big"])
	await G.wait(1.6)
	ok(F.steed.k == "colossus" and F.steed.n != null and not F.mdl.visible, "fifteen metres of friend: '%s', wizard seen %s" % [F.steed.k, F.mdl.visible])
	var g = M.spawn("golem", T.at(F.global_position + Vector3(0, 0, 6)), {"team": 0})
	g.keep = true
	await G.wait(.3)
	var hp: float = g.hp
	await ask("rider", ["at", g.global_position - Vector3(0, 0, 5)])
	a = await ask("rider", ["fist", g.mid()])
	await G.wait(1.0)
	ok(not is_instance_valid(g) or g.dead or g.hp < hp, "its fists hurt: %.0f of %.0f left" % [g.hp if is_instance_valid(g) else 0.0, hp])
	a = await ask("rider", ["use"])
	await G.wait(.6)
	ok(a.k == "" and F.mdl.visible, "and out of it again")
	await G.wait(1.0)
	put(spot + Vector3(-120, 0, 0))
	a = await ask("rider")
	var c = M.spawn("gawker", T.at(a.p + Vector3(0, 0, -14)), {"scale": .8})
	c.keep = true
	var t := 0.0
	while t < 14.0:
		a = await ask("rider")
		if a.grip:
			break
		await G.wait(.25)
		t += .3
	ok(a.grip, "a giant takes the friend, after %.1f s" % t)
	a = await ask("rider", ["wriggle"])
	await G.wait(.5)
	a = await ask("rider")
	ok(not a.grip and c.held == null, "and the friend gets out: there %s, here %s" % [a.grip, c.held != null])


func c_sleuth(a):
	var P = G.player
	match a[0]:
		"at":
			P.global_position = T.at(a[1])
			P.vel = Vector3.ZERO
			var d: Vector3 = (a[2] - P.global_position) * Vector3(1, 0, 1)
			P.yaw = atan2(-d.x, -d.z)
			P.pitch = float(a[3])
			if a.size() > 4:      # look them in the chest
				for i in 30:
					await M.get_tree().process_frame
					var e: Vector3 = (a[2] + Vector3(0, .9, 0) - P.cam.global_position).normalized()
					P.yaw = atan2(-e.x, -e.z)
					P.pitch = asin(e.y)
				print("SEEN boiler aim is off by ", P.aim.distance_to(a[2] + Vector3(0, .9, 0)))
		"cast":
			var s: Dictionary = D.leg_spell(a[1])
			G.net.cast(s, P.hand(), P.aim, 0)
			P.lg.cast(s, P.hand(), P.aim)
			var t := 0.0
			while t < float(a[2]):
				P.lg.hold["seen"] = Time.get_ticks_msec()
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
			if a[1] == "caseclosed":
				P.lg._release()
		"smack":      # the nearest one who lives here
			P._deed()
			var l: Array = G.creatures.filter(func(c): return c.kind == "local" and not c.dead and c.job in ["villager", "farmer"])
			l.sort_custom(func(x, y): return x.global_position.distance_to(P.global_position) < y.global_position.distance_to(P.global_position))
			if l.size() > 0:
				for k in 3:
					l[0].damage(8.0, "arcane", Vector3.ZERO, "", true)
			await G.wait(.5)
			print("SEEN smack ", l.size(), " about, cross with me: ", G.creatures.filter(func(c): return c.kind in G.NPC and c.cross()).size())
		"hp":
			P.hp = float(a[1])
		"button":
			G.look = P.LOOK.full(P.LOOK.IDEAS[a[1]])
			P.restyle()
			await G.wait(.6)
			P.paws[1] = true
			await G.wait(float(a[2]))
			P.paws[1] = false
			await G.wait(.1)
		"car":
			P.global_position = Vector3(2560, 6000, -3584)
			G.luna._there(true)
			await G.wait(.6)
			P.global_position = T.at(P.global_position)
			P.steed.call_up("buggy", 90000)
			await G.wait(.4)
			M.auto_in = a[1]
			await G.wait(float(a[2]))
			a = [P.steed.dy, P.vel]
			M.auto_in = Vector2.ZERO
			return {"dy": a[0], "v": a[1]}
	return {"p": P.global_position, "hp": P.hp, "owed": P.owed, "dy": P.steed.dy}


## a friend sends you up, sticks a parcel on you, fetches you, and opens every valve. "part=boiler"
func boiler() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	G.day_t = .4
	var P = G.player
	put(spot)
	var me: Vector3 = P.global_position
	var F = G.net.pal
	var full: float = G.max_hp()
	var fresh := func(x: float) -> void:
		P.hp = full
		P.ghost_t = 0.0
		P.st.clear()
		P.free_t = -9.0
		P.global_position = T.at(Vector3(spot.x + x, 0, spot.z))
		P.vel = Vector3.ZERO
	fresh.call(0.0)
	me = P.global_position
	await ask("sleuth", ["at", me + Vector3(2.4, 0, 0), me, 0.0, 1])
	await G.wait(.7)
	await ask("sleuth", ["cast", "goingup", .1])
	var top := 0.0
	var t := 0.0
	while t < 3.5:
		await G.wait(.03)
		t += .03
		top = maxf(top, P.global_position.y - me.y)
	ok(top > 3.0 and P.hp < full, "sent up: %.1f m, %.0f of %.0f left" % [top, P.hp, full])
	fresh.call(40.0)
	me = P.global_position
	await ask("sleuth", ["at", me + Vector3(9, 0, 0), me, .02, 1])
	await G.wait(.7)
	await ask("sleuth", ["cast", "partinggift", .1])
	await G.wait(1.6)
	var early: float = P.hp
	await G.wait(3.4)
	ok(early > full - 3 and P.hp < full - 10, "the parcel waits, then goes off: %.0f -> %.0f -> %.0f" % [full, early, P.hp])
	fresh.call(80.0)
	me = P.global_position
	await ask("sleuth", ["at", me + Vector3(20, 0, 0), me, .0, 1])
	await G.wait(.7)
	await ask("sleuth", ["cast", "comehere", .1])
	await G.wait(1.8)
	var a: Dictionary = await ask("sleuth", [""])
	ok(P.global_position.distance_to(a.p) < 6.0, "fetched: from 20 m to %.1f m, %.0f of %.0f left" % [P.global_position.distance_to(a.p), P.hp, full])
	fresh.call(120.0)
	me = P.global_position
	await ask("sleuth", ["at", me + Vector3(16, 0, 0), me, -.05, 1])
	await G.wait(.7)
	await ask("sleuth", ["cast", "fullsteam", .1])
	var low := full
	t = 0.0
	while t < 3.0:
		await G.wait(.1)
		t += .1
		low = minf(low, P.hp)
	ok(low < full - 10 and F.cast_k == "blast", "every valve: %.0f -> %.0f, you see '%s'" % [full, low, F.cast_k])
	await G.wait(5.5)
	for w in [["Horned detective", .06, 6.0, "pellets"], ["Horned detective", 1.1, 2.2, "heavy punch"], ["Boilerhand", .06, 2.0, "jab"], ["Boilerhand", 1.2, 8.0, "laser"]]:
		fresh.call(-40.0)
		me = P.global_position
		await ask("sleuth", ["at", me + Vector3(w[2], 0, 0), me, .0, 1])
		await G.wait(.7)
		await ask("sleuth", ["button", w[0], w[1]])
		await G.wait(.3)
		ok(P.hp < full - 2, "%s: %.0f of %.0f left" % [w[3], P.hp, full])


## a friend reads you, runs into you, walks it off and lands on you; and how their buggy points. "part=sleuth"
func sleuth() -> void:
	await ask("rules", [{"mobs": false, "hurt": true, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	G.day_t = .4
	var P = G.player
	put(spot)
	var me: Vector3 = P.global_position
	var F = G.net.pal
	var full: float = G.max_hp()
	var fresh := func() -> void:
		P.hp = full
		P.ghost_t = 0.0
		P.st.clear()
		P.free_t = -9.0
		put(spot)
	await ask("sleuth", ["at", me + Vector3(5, 0, 0), me, -.1])
	await ask("sleuth", ["hp", 30.0])
	await G.wait(.6)
	fresh.call()
	await ask("sleuth", ["cast", "overdue", .5])
	ok(F.cast_k == "read", "you see them read: '%s'" % F.cast_k)
	await G.wait(4.2)
	var a: Dictionary = await ask("sleuth", [""])
	ok(P.hp < full - 5 and P.hp > 0 and a.hp > 31, "the book: you %.0f -> %.0f, they 30 -> %.0f" % [full, P.hp, a.hp])
	await ask("sleuth", ["at", me + Vector3(6, 0, 0), me, -.1])
	fresh.call()
	await G.wait(.6)
	me = P.global_position
	await ask("sleuth", ["cast", "barge", .1])
	var far := 0.0
	var t := 0.0
	while t < 2.2:
		await G.wait(.05)
		t += .05
		far = maxf(far, me.distance_to(P.global_position))
	print("SEEN sleuth shoulder ", far, " hp ", P.hp)
	ok(far > 6.0 and P.hp < full, "the shoulder: it took you %.1f m, %.0f of %.0f left, back to %.0f m/s" % [far, P.hp, full, F.rush_v])
	a = await ask("sleuth", ["hp", 60.0])
	await ask("sleuth", ["cast", "walkoff", .2])
	G.net.tell_to(G.net.other, "hit", [60.0, "fire", Vector3.ZERO, "", false, 0, null])
	await G.wait(.25)
	var b: Dictionary = await ask("sleuth", [""])
	await G.wait(5.0)
	a = await ask("sleuth", [""])
	ok(b.hp < 60 and a.hp > b.hp + 3, "walked off: 60 -> %.0f -> %.0f" % [b.hp, a.hp])
	fresh.call()
	me = P.global_position
	await ask("sleuth", ["at", me + Vector3(24, 0, 0), me, -.62])
	await G.wait(.8)
	await ask("sleuth", ["cast", "caseclosed", 1.0])
	var top: float = F.global_position.y - me.y
	t = 0.0
	var root := false
	while t < 2.0:
		await G.wait(.05)
		t += .05
		root = root or P.has("root")
	a = await ask("sleuth", [""])
	ok(top > 8.0 and P.hp < full, "the verdict: %.0f m up as seen from here, came down %.1f m from you, %.0f of %.0f left, held %s" % [top, a.p.distance_to(me), P.hp, full, root])
	P.global_position = Vector3(2590, 6000, -3584)
	G.luna._there(true)
	await G.wait(.5)
	var w: Dictionary = await ask("sleuth", ["car", Vector2(.5, 1), 1.6])
	ok(F.steed.k == "buggy" and absf(wrapf(F.steed.dy - w.dy, -PI, PI)) < .35, "backing up in the buggy, it points the same way here: %.2f, there %.2f, going %.1f" % [F.steed.dy, w.dy, w.v.length()])


## a friend hits the people here: it is the friend they warn, and then go after. Not the host
func blame() -> void:
	await ask("rules", [{"mobs": false, "hurt": false, "ff": true, "hp": 1.0}])
	M.clear_mobs()
	G.day_t = .4
	G.folk_on = true
	var K = G.life.crowd
	K.reset()
	var p: Vector3 = T.at(K.towns["capital"].c + Vector3(0, 0, 14))
	put(p)
	await ask("put", [p + Vector3(2, 0, 2)])
	for i in 60:
		await G.wait(.25)
		if i > 20 and G.creatures.any(func(c): return c.kind == "local" and c.job in ["villager", "farmer"]) and G.creatures.any(func(c): return c.kind == "local" and c.job == "guard"):
			break
	await G.wait(1.5)
	var id: int = G.net.pals.keys()[0]
	for i in 3:
		await ask("sleuth", ["smack"])
		await G.wait(.8)
		var m: int = G.creatures.filter(func(c): return c.kind in G.NPC and c.mad.get(id, 0.0) > G.now).size()
		var h: int = G.creatures.filter(func(c): return c.kind in G.NPC and c.cross()).size()
		print("SEEN blame hit %d: counted %s, %d after the friend, %d after the host" % [i + 1, str(K.wrong.get(id, {}).get("n", 0)), m, h])
		ok((m > 0) == (i == 2) and h == 0, "hit %d: counted %s, %d after the friend, %d after the host" % [i + 1, str(K.wrong.get(id, {}).get("n", 0)), m, h])
	ok(not K.wrong.has(G.net.me), "the host has done nothing")
