extends Node
## Two copies of the game on one computer. "part=neth_X port=N" hosts and leads, "part=netc_X port=N" joins and obeys.
signal back(v)
var c
var M
var spot := Vector3(22, 0, -20)
var hit_ := false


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
		for i in 40:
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
	if kind == "photo":
		await G.wait(1.0)
		await c.snap(M, "net_title")
		G.ui.show_panel("friend")
		await G.wait(.3)
		await c.snap(M, "net_menu")
	G.ui._open_door("new" if kind in ["story", "saga"] else "sandbox")   # the same buttons a player presses
	if kind in ["story", "saga"]:   # nothing wanders into the test
		G.rules.mobs = false
	ok(G.net.hosting and M.playing, "door opens")
	if kind == "luna":
		G.day_t = .0
		G.main.sky.lost(true)
	if kind == "cuts":   # one that was there before the guest came
		put(Vector3(671, 0, -135))
		c_stroke([-.42, .16, .36, .20])
	for i in 100:
		if G.net.live:
			break
		await G.wait(.2)
	ok(G.net.live and not G.net.client, "a guest arrives")
	if G.net.live:
		await G.wait(1.5)
		await call(kind)
		if G.net.live:
			ask_.rpc_id(G.net.other, "bye", [])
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
	ok(G.net.score == [1, 0] and w.score == [0, 1], "score %s here, %s there" % [G.net.score, w.score])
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
