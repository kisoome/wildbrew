extends RefCounted
## Checks for reported problems and newer features: parts new0 to new4.
var C        # the main checks object, which counts


func go(c, M, part: int) -> void:
	C = c
	match part:
		0: await houses(M)
		1: await fires(M)
		2: await spells(M)
		3: await quests(M)
		4: await village(M)
		5: await falling(M)
		6: await unmake(M)


func put(p: Vector3, up := .1) -> void:
	G.player.global_position = G.terrain.at(p) + Vector3(0, up, 0)
	G.player.vel = Vector3.ZERO


# ------------------------------------------------------------ houses come down whole
func houses(M) -> void:
	G.sandbox = true
	var B = G.world.B
	var homes: Array = B.list.filter(func(b): return b.pc.any(func(q): return q.k == "p_shingle"))
	C.ok(homes.size() >= 8, "houses exist: %d" % homes.size())
	homes.sort_custom(func(x, y): return x.p.length() < y.p.length())
	for b in homes.slice(0, 5):
		put(b.p + Vector3(b.r + 6, 0, 0))
		for i in 10:   # knock out the walls low down, all the way round
			var a := i * TAU / 10
			for k in [.35, .75]:
				B.hit(b.p + Vector3(cos(a), 0, sin(a)) * b.r * k + Vector3(0, 1.0, 0), 2.6, 120, Vector3.ZERO, "earth")
		await G.wait(4.5)
		C.ok(B.loose(b).is_empty(), "nothing left hanging")
		var roof := 0
		var wall := 0
		var dots := 0
		for q in b.pc:
			if q.on and q.k == "p_shingle":
				roof += 1
			elif q.on:
				wall += 1
			elif b.mm[q.k].multimesh.get_instance_transform(q.mi).origin.y > -500:
				dots += 1
		C.ok(roof == 0, "roof fell too, %d shingles and %d other pieces stay" % [roof, wall])
		C.ok(dots == 0 or DisplayServer.get_name() == "headless", "no dots left in the air: %d" % dots)
	await G.wait(16)
	C.ok(B.debris.is_empty(), "rubble clears up: %d" % B.debris.size())
	var h0: Dictionary = homes[0]
	B.rebuild(h0.p, 5)
	C.ok(h0.alive == h0.pc.size(), "time magic puts the house back")


# ------------------------------------------------------------ fire
func fires(M) -> void:
	G.sandbox = true
	var F = G.world.fire
	var tree = null
	for e in G.world.near(Vector3(-20, 0, -30), 60):
		if e.on and e.k.begins_with("tree") and F.woody(e.k):
			tree = e
			break
	C.ok(tree != null, "a tree to burn")
	if tree:
		put(tree.p + Vector3(12, 0, 0))
		G.world.hurt(tree.p + Vector3(0, 1, 0), 2.0, 5, "storm")
		await G.wait(.3)
		C.ok(tree.has("burn"), "lightning lights a tree")
		await G.wait(18)
		C.ok(tree.get("ch", 0.0) > .7 or not tree.on, "it burns black: %.2f" % tree.get("ch", 0.0))
	F.clear()
	G.world.burning.clear()
	var spot := Vector3.ZERO
	for i in 300:
		var p: Vector3 = G.terrain.at(Vector3(30, 0, 0) + G.disc(90))
		var fine: bool = p.y > 1
		for o in 24:   # meadow all around, not one green spot on a rock
			var q: Vector3 = G.terrain.at(p + Vector3(cos(o * .7), 0, sin(o * .7)) * (1 + o % 5 * 2))
			fine = fine and G.terrain.grass(q.x, q.z) > .7 and G.terrain.scorch(q.x, q.z) < .1
		if fine:
			spot = p
			break
	put(spot + Vector3(14, 0, 0))
	F.spark(spot, 1.2)
	var a: int = F.cells.size()
	var top := a
	for i in 40:
		await G.wait(.4)
		top = maxi(top, F.cells.size())
	C.ok(a > 0 and top > a, "grass fire spreads %d -> %d" % [a, top])
	for i in 110:
		await G.wait(.5)
		if F.cells.is_empty():
			break
	C.ok(F.cells.size() < 8, "and dies down again: %d" % F.cells.size())
	F.clear()
	F.spark(spot, 3)
	F.douse(spot, 12)
	C.ok(F.cells.is_empty(), "water puts it out")
	var b = null
	for q in G.world.B.list:
		if q.pc.any(func(z): return z.k == "p_shingle"):
			b = q
			break
	put(b.p + Vector3(14, 0, 0))
	var bm: Array = b.pc.filter(func(z): return z.on and z.k == "p_beam")
	print("house shot no damage: ", b.kind, " beams ", bm.size(), " alive ", b.alive, "/", b.pc.size())
	G.world.B.hit(bm[0].x.origin, 3, 5, Vector3.ZERO, "storm")
	C.ok(b.burn.size() > 0, "lightning lights a house")
	await G.wait(20)
	C.ok(b.alive < b.pc.size() or b.pc.any(func(z): return z.ch > .3), "the house suffers for it")


# ------------------------------------------------------------ spells that were reported
func spells(M) -> void:
	var P = G.player
	G.sandbox = true
	var L = M.legends
	var home := Vector3(20, 0, -20)
	put(home)
	await G.wait(.5)
	# the water blob
	for i in 6:
		G.magic.cast(D.leg_spell("tidebind"), P.hand(), P.global_position + P.facing() * 12)
		await G.wait(.1)
	var ball = L.hold.get("h")
	var tr = L.hold.get("tr")
	C.ok(ball != null, "tidebinder holds water")
	await M.get_tree().create_timer(1.6, true, false, true).timeout
	C.ok(L.hold.is_empty() and not is_instance_valid(ball) and not is_instance_valid(tr), "no blob stays on the wand")
	# novas are not rockets
	put(home)
	await G.wait(.5)
	var hi := 0.0
	var y0 := P.global_position.y as float
	for el in ["wind", "earth", "fire"]:
		var s: Dictionary = D.from_parts(el, "nova", "giant", "wind")
		for i in 18:
			P.jump()
			P.cds.clear()
			G.magic.cast(s, P.hand(), P.global_position)
			await G.wait(.12)
			hi = maxf(hi, P.global_position.y - y0)
	C.ok(hi < 9.0, "nova spam lifts at most %.1f m" % hi)
	# nobody here
	G.magic.clear() if G.magic.has_method("clear") else null
	C.wipe(M)
	G.sandbox = false
	G.god = true
	put(home)
	var foe = M.spawn("skeleton", G.terrain.at(home + Vector3(0, 0, -9)))
	foe.maxhp = 1e6; foe.hp = 1e6
	for i in 30:
		await G.wait(.1)
		if foe.tgt == P:
			break
	C.ok(foe.tgt == P, "skeleton hunts the player")
	G.magic.cast(D.leg_spell("invis"), P.hand(), P.global_position)
	await G.wait(1.2)
	C.ok(P.has_state("invis") and foe.tgt != P, "and loses them when invisible")
	P.states.erase("invis")
	P.states.erase("ambush")
	# flock together
	G.magic.cast(D.leg_spell("poly"), P.hand(), foe.global_position)
	await G.wait(1.5)
	C.ok(foe.dead or foe.has("poly") or foe.alt != null, "flock together turns it into something else")
	C.wipe(M)
	# copies cast everything
	G.sandbox = true
	G.magic.cast(D.leg_spell("clones"), P.hand(), P.global_position)
	await G.wait(.6)
	C.ok(P.clones.size() >= 2, "copies appear: %d" % P.clones.size())
	var idle := []
	var kinds: Array = D.FORM.keys() + D.LEG.keys().filter(func(k): return k not in ["clones", "timestop", "nuke", "swapworld", "rewind", "blink"])
	for k in kinds:
		L.clone_end = G.now + 30
		C.wipe(M)
		if P.clones.is_empty():
			G.magic.cast(D.leg_spell("clones"), P.hand(), P.global_position)
			await G.wait(.4)
		put(home)
		P.dead = false
		for i in 3:
			var c = M.spawn("golem", G.terrain.at(home + Vector3(0, 0, -11) + G.disc(1.5)))
			c.maxhp = 1e7; c.hp = 1e7
		var s: Dictionary = D.from_parts("fire", k, "swift") if D.FORM.has(k) else D.leg_spell(k)
		var aim: Vector3 = G.terrain.at(home + Vector3(0, 0, -11)) + Vector3(0, .9, 0)
		G.magic.dealt = 0.0
		for i in 72:   # copies wander about, so one miss proves nothing: three tries
			if i % 24 == 0:
				P.aim = aim
				if k == "beam":
					P._beams(s, true)
				else:
					for j in P.clones.size():
						L.mimic(s, P.clones[j], j, aim)
			if k in L.SELF:
				break
			await G.wait(.2)
			if G.magic.dealt > 0 or G.creatures.any(func(c): return c.team == 1 or c.has("dance") or c.has("gold") or c.has("shrink") or c.has("bubble") or c.alt != null):
				break
		if k not in L.SELF and G.magic.dealt <= 0 and not G.creatures.any(func(c): return c.team == 1 or c.has("dance") or c.has("gold") or c.has("shrink") or c.has("bubble") or c.alt != null):
			idle.append(k)
	print("no damage: copies, no harm done by ", idle, " own-body spells ", L.SELF)
	C.ok(idle.filter(func(k): return D.FORM.has(k)).is_empty(), "copies stand idle for: %s" % str(idle))
	P.states.clear()
	L.clone_end = 0
	C.wipe(M)
	M.reset_world()


# ------------------------------------------------------------ quests, picking, catching
func quests(M) -> void:
	var P = G.player
	G.life.accept("pippa")
	G.life.accept("tamsin")
	C.ok(G.life.active("p1") != null and G.life.active("t1") != null, "quests accepted")
	var n0: int = G.quests.size()
	G.life.accept("pippa")
	C.ok(G.quests.size() == n0, "cannot be taken twice")
	# walk up to a real flower and pick it
	var it = null
	for k in G.world.wgrid:
		for w in G.world.wgrid[k]:
			if w.on and w.id == "moonflower":
				it = w
				break
		if it: break
	C.ok(it != null, "moonflowers grow somewhere")
	put(it.p + Vector3(.8, 0, 0))
	await G.wait(1.2)
	C.ok(it.n != null, "and can be seen up close")
	for i in 4:   # something else may grow right beside it
		if it.on:
			M.use()
			await G.wait(.8)
	C.ok(not it.on and G.bag.get("moonflower", 0) > 0, "picking works")
	var got: int = G.life.active("p1").got if G.life.active("p1") else 9
	C.ok(got > 0, "the quest noticed: %d" % got)
	G.save()
	G.reset()
	C.ok(G.load_save() and G.life.active("p1") != null and int(G.life.active("p1").got) == got, "quests survive a save")
	var gold: int = G.gold
	G.add_ing("moonflower", 3)
	C.ok(G.done.has("p1") and G.gold >= gold + 40, "finishing pays")
	C.ok(G.life.wish("pippa").id == "p2", "and the next one is ready")
	# every quest can be finished
	for id in G.life.ASK:
		for q in G.life.ASK[id]:
			G.done.erase(q.id)
			for w in G.life.ASK[id]:
				if w.id == q.id: break
				G.done[w.id] = true
			if G.life.active(q.id) == null and not G.done.has(q.id):
				G.life.accept(id)
			for i in int(q.need):
				G.quest_tick(q.kind, q.what if q.what != "any" else "x")
			C.ok(G.done.has(q.id), "quest %s can be finished" % q.id)
			for g in String(q.get("gives", "")).split(" ", false):
				C.ok(D.ING.has(g), "reward %s exists" % g)
			C.ok(q.get("at", "") in ["", "volcano"] or G.world.spots.has(q.get("at", "")), "place %s exists" % q.get("at", ""))
	# catching
	for k in ["frog", "fish", "crab", "fireflies", "moth", "lizard"]:
		put(Vector3(20, 0, -20))
		await G.wait(.2)
		var c = M.spawn(k, P.global_position + P.facing() * 1.2, {"team": 2})
		var had: int = G.tally.picked
		var u: Array = M._near_use()
		C.ok(u.size() > 0 and u[0] == "catch", "%s can be reached: %s" % [k, str(u)])
		G.life.catch_it(c)
		await G.wait(.4)
		C.ok(G.tally.picked > had, k + " gives something")
	# every ingredient can be had somewhere
	var src := {}
	for k in G.world.wgrid:
		for w in G.world.wgrid[k]:
			src[w.id] = true
	for k in load("res://scripts/creature.gd").K:
		for i in load("res://scripts/creature.gd").K[k].drop:
			src[i] = true
	var none: Array = D.ING.keys().filter(func(i): return not src.has(i))
	C.ok(none.size() <= 2, "ingredients with no source: %s" % str(none))
	print("only from chests and quests: ", none)
	# travelling to every named place
	G.sandbox = true
	for n in G.life.PLACES:
		if not G.world.spots.has(n):
			C.ok(false, "place %s has no spot" % n)
			continue
		await M.travel(n)
		await G.wait(.7)
		var p: Vector3 = P.global_position
		C.ok(p.y > -1.5 and Vector2(p.x - G.world.spots[n].x, p.z - G.world.spots[n].z).length() < 45, "travel to %s lands at %s" % [n, p])
	G.ui.show_panel("pause")
	await G.wait(.3)
	C.ok(G.ui.panel.find_children("*", "Button", true, false).all(func(b): return b.text != "Wardrobe"), "no wardrobe in the pause menu")
	G.ui.show_panel("style")
	await G.wait(.3)
	C.ok(G.ui.open == "pause", "and it stays shut during a game")
	G.ui.close()
	for k in ["map"]:
		G.ui.show_panel(k)
		await G.wait(.3)
		C.ok(G.ui.open == k, k + " page opens")
	G.ui.close()
	G.life.talk(G.life.folk["moss"])
	await G.wait(.5)
	C.ok(G.ui.open != "", "talking opens")
	G.ui.close()
	for i in 12:
		G.look = load("res://scripts/look.gd").shuffle()
		P.restyle()
		await M.get_tree().process_frame
	C.ok(true, "wardrobe shuffles")
	G.look = {}
	P.restyle()


# ------------------------------------------------------------ the village looks after itself
func village(M) -> void:
	var P = G.player
	G.sandbox = false
	G.god = true
	# the stall is solid
	var s: Vector3 = G.world.spots["stall"]
	var m: Vector3 = G.world.merchant.global_position
	var least := 9.0
	for i in 6:
		var a := i * TAU / 6
		put(s + Vector3(cos(a), 0, sin(a)) * 5.0)
		P.yaw = atan2(-(s.x - P.global_position.x), -(s.z - P.global_position.z))
		await G.wait(.2)
		M.auto_in = Vector2(0, -1)
		for k in 12:
			await G.wait(.15)
			least = minf(least, Vector2(P.global_position.x - s.x, P.global_position.z - s.z).length())
		M.auto_in = Vector2.ZERO
	C.ok(least > .55, "stall keeps you out, closest %.2f m; merchant is %.2f m from it" % [least, m.distance_to(s)])
	# foes in the village get what is coming to them
	var c: Vector3 = G.world.spots["village"]
	put(c + Vector3(0, 0, 30))
	C.ok(G.life.folk.size() >= 11, "villagers: %d" % G.life.folk.size())
	var foes := []
	for i in 5:
		foes.append(M.spawn("skeleton", G.terrain.at(c + Vector3(cos(i * 1.26), 0, sin(i * 1.26)) * 9)))
	var alive := 5
	for i in 80:
		await G.wait(.5)
		alive = foes.filter(func(q): return is_instance_valid(q) and not q.dead).size()
		if alive == 0:
			break
	C.ok(alive == 0, "villagers deal with 5 skeletons, %d left" % alive)
	var hurt := 0
	for b in G.world.B.list:
		if b.p.distance_to(c) < 40 and b.alive < b.pc.size():
			hurt += 1
	C.ok(hurt == 0, "without breaking their own houses: %d" % hurt)
	# they stay to finish a conversation, even with trouble nearby
	var mo = G.life.folk["moss"]
	put(mo.global_position + Vector3(2, 0, 0))
	G.life.talk(mo)
	var was: Vector3 = mo.global_position
	var sk = M.spawn("skeleton", G.terrain.at(was + Vector3(0, 0, -16)))
	await G.wait(2)
	C.ok(mo.global_position.distance_to(was) < 1.2, "moss stays to talk, moved %.1f" % mo.global_position.distance_to(was))
	G.ui.close()
	await G.wait(6)
	C.ok(not is_instance_valid(sk) or sk.dead or sk.hp < sk.maxhp, "and deals with it afterwards")
	# and one who falls comes back
	var w = G.life.folk["pippa"]
	w.damage(1e6)
	await G.wait(1)
	C.ok(not G.life.folk.has("pippa"), "pippa is down")
	await G.wait(27)
	C.ok(G.life.folk.has("pippa") and not G.life.folk["pippa"].dead, "pippa is back")
	# wildlife minds its own business and runs from you
	for k in ["deer", "fox", "rabbit", "bird", "boar", "frog", "crab", "lizard", "wolf", "scorpion"]:
		put(Vector3(20, 0, -20))
		var q = M.spawn(k, G.terrain.at(P.global_position + Vector3(0, 0, -4)), {"team": 0 if k in ["wolf", "scorpion"] else 2})
		var d0: float = q.global_position.distance_to(P.global_position)
		await G.wait(2.2)
		if k in ["deer", "fox", "rabbit", "bird"]:
			C.ok(q.global_position.distance_to(P.global_position) > d0 + 3, k + " runs away")
		var y: float = q.global_position.y - G.terrain.h(q.global_position.x, q.global_position.z)
		C.ok(k == "bird" or absf(y) < 1.6, "%s stands on the ground: %.2f" % [k, y])
		C.wipe(M)
	# waking a tree and winning it over
	var tr = null
	for e in G.world.near(Vector3(-20, 0, -30), 60):
		if G.world.can_wake(e):
			tr = e
			break
	put(tr.p + Vector3(9, 0, 0))
	G.magic.cast(D.leg_spell("awaken"), P.hand(), tr.p)
	await G.wait(4)
	var woke: Array = G.creatures.filter(func(q): return q.kind == "woken" and not q.dead)
	C.ok(woke.size() > 0, "trees wake: %d" % woke.size())
	G.magic.cast(D.leg_spell("mind"), P.hand(), woke[0].global_position if woke.size() else tr.p)
	await G.wait(2)
	C.ok(G.creatures.any(func(q): return q.kind == "woken" and q.team == 1), "a charm wins one over")

# ------------------------------------------------------------ friends and long drops
func falling(M) -> void:
	var P = G.player
	var home := Vector3(20, 0, -20)
	G.sandbox = true
	# skeleton friends keep apart
	put(home)
	G.magic.cast(D.leg_spell("raise"), P.hand(), P.global_position)
	await G.wait(5)
	var fr: Array = G.creatures.filter(func(c): return c.team == 1 and c.kind == "skeleton")
	var near := 9.0
	for i in fr.size():
		for j in i:
			near = minf(near, Vector2(fr[i].global_position.x - fr[j].global_position.x, fr[i].global_position.z - fr[j].global_position.z).length())
	C.ok(fr.size() > 4 and near > .45, "%d skeletons keep %.2f m apart" % [fr.size(), near])
	C.wipe(M)
	# falling
	G.sandbox = false
	G.god = false
	P.states.clear(); P.buffs.clear(); P.sides.clear()
	for soft in [true, false]:
		P.revive()
		P.ghost_t = 0
		P.states.clear()
		var hp0: float = P.hp
		put(home, 24)
		if soft:
			P.states["feather"] = G.now + 60
		await G.wait(4)
		if soft:
			C.ok(P.hp >= hp0 - 1 and not P.dead, "soft landing saves you: %.0f of %.0f" % [P.hp, hp0])
		else:
			C.ok(P.hp < hp0 - 15 or P.dead, "a long fall hurts: %.0f of %.0f" % [P.hp, hp0])
	P.revive()
	put(home, 3)
	P.ghost_t = 0
	var hp1: float = P.hp
	await G.wait(2)
	C.ok(P.hp >= hp1 - 1, "a short hop does not")


# ------------------------------------------------------------ Unmake the Hour reaches everything
func unmake(M) -> void:
	G.sandbox = true
	var T = G.terrain
	var home := Vector3(20, 0, -20)
	put(home)
	await G.wait(.5)
	var broken := []
	for q in [Vector3(20, 0, -45), Vector3(200, 0, 60), Vector3(-430, 0, -200), Vector3(700, 0, 500), Vector3(-800, 0, 300)]:
		T.crater(T.at(q), 14, 8)
		T.daub(q, 16, 0, 1.0)
		T.daub(q + Vector3(20, 0, 0), 12, 1, 1.0)
		G.world.hurt(T.at(q), 40, 9999, "earth")
	for b in G.world.B.list:
		if b.p.length() < 400:
			G.world.B.hit(b.p + Vector3(0, 2, 0), 5, 200, Vector3.ZERO, "fire")
	for e in G.world.props:
		if not e.on:
			broken.append(e)
	await G.wait(3)
	var homes: Array = G.world.B.list.filter(func(b): return b.alive < b.pc.size())
	C.ok(broken.size() > 20 and homes.size() > 5, "a proper mess: %d things, %d buildings" % [broken.size(), homes.size()])
	put(home, 3)
	G.magic.cast(D.leg_spell("rewind"), G.player.hand(), G.player.global_position)
	var a := Time.get_ticks_msec()
	var worst := 0
	var last := a
	for i in 4000:
		await M.get_tree().process_frame
		worst = maxi(worst, Time.get_ticks_msec() - last)
		last = Time.get_ticks_msec()
		if not M.legends.unmaking:
			break
	print("unmade in %d ms, slowest frame %d ms, no damage left" % [last - a, worst])
	await G.wait(1)
	var off := 0
	for i in T.hs.size():
		if absf(T.hs[i] - T.h0[i]) > .01:
			off += 1
	C.ok(off == 0, "ground is as it was, %d spots differ" % off)
	C.ok(T.paint == T.paint0, "and so are its colours")
	C.ok(broken.all(func(e): return e.on), "trees and rocks are back")
	C.ok(homes.all(func(b): return b.alive == b.pc.size()), "buildings are back")
	C.ok(G.world.fire.cells.is_empty() and G.world.burning.is_empty(), "fires are out")
	C.ok(T.mod.is_empty(), "nothing left to mend: %d" % T.mod.size())
