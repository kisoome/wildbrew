extends Node
## A match for everyone in the world. A round is a trip to the wilds, where you start with nothing but the spark, find
## mana shards and legendary scrolls and brew, and then the colosseum, where you fight with whatever you made. The
## winner gets the prize and the next round begins, as often as the host chose or until the host has had enough.
## Your own bag, book and level are put away for as long as it lasts. The host keeps the clock.
const RULES := {"hurt": true, "mana": false, "cool": false, "ff": true, "mobs": true, "hp": 2.0, "duel": 1.0}
const KEEP := ["bag", "known", "book", "found", "bar", "potions", "gold", "level", "xp", "points", "stats", "hearts", "hints", "quests", "tally", "tut", "seen_ing", "done", "seals", "places", "sandbox", "rules", "rules_set", "crystals", "scrolls", "kettles", "spots"]
const WALL := 72.0       # nobody leaves the ring further than this
var on := false
var phase := ""          # wilds, ready, fight, pause, prize, over
var left := 0.0          # seconds to the next one
const DEF := {"mins": 8, "wins": 1, "wild": true, "times": 1, "keep": true}   # times 0: until somebody stops it
var opt := DEF.duplicate()
var lobby := false       # this world was opened just for this
var trip := 0            # which round this is
var points := {}         # player -> rounds won
var lead := 0            # who won the whole match
var earned := 0          # gold so far
var mine := 0            # rounds you won
var guards := []
var shards: int:         # the same purse as in your adventure, and that one is put away meanwhile
	get: return G.crystals
	set(v): G.crystals = v
var scrolls: int:
	get: return G.scrolls
	set(v): G.scrolls = v
var things := {}         # what lies in the wilds: number -> {kind, p, whose, n}
var wins := {}           # player -> fights won in this round
var homes := {}          # player -> where they start in the wilds
var champ := 0
var round_ := 0
var last_win := 0
var kept := {}
var back_to := Vector3.ZERO
var n0 := -1
var alone_t := 0.0
var wake_t := 0.0
var asked := {}
var tick_ := 0
var warned := false
var out_t := 0.0


func ring() -> Vector3:
	return G.world.spots["arena"]


func host() -> bool:
	return not G.net.client


# ------------------------------------------------------------ the host starts it
func start(o: Dictionary) -> String:
	if on or not host():
		return "Only the host can start a duel."
	if not G.net.live:
		return "Nobody is here to duel with yet."
	opt = DEF.duplicate()
	opt.merge(o, true)
	G.net._flush()
	G.net.epoch += 1
	G.net._put_back()
	var m := _plan([G.net.me] + G.net.pals.keys())
	var w := ["start", opt, m[0], m[1], G.net.epoch]
	G.net.tell("duel", w)
	_start(w)
	_guard(m[1])
	_go("wilds", opt.mins * 60.0)
	return ""


## the host: everyone out into the wilds once more
func _again() -> void:
	G.net._flush()
	G.net.epoch += 1
	G.net._put_back()
	_stands()
	var m := _plan(homes.keys())
	var w := ["next", m[0], m[1], G.net.epoch, trip + 1]
	G.net.tell("duel", w)
	_next(w)
	_guard(m[1])
	_go("wilds", opt.mins * 60.0)


## who starts where, and what lies about
func _plan(ids: Array) -> Array:
	ids.shuffle()
	var c := _middle(ids.size())
	var h := {}
	var l := []
	for i in ids.size():
		h[ids[i]] = c[1][i]
	# everyone finds the same things at the same distances, only the directions differ
	for id in ids:
		var a := randf() * TAU
		for k in 6:
			var r: float = [40.0, 65.0, 90.0, 115.0, 140.0, 105.0][k]
			l.append([l.size(), 1 if k == 5 else 0, _place(h[id], a + k * TAU / 6.0 + G.to(.35), r), id])
		l.append([l.size(), 2, _place(h[id], a, 9.0), id])
	var many := maxi(3, 1 + ceili(ids.size() / 2.0))   # for whoever gets there first. Three at least: with your own that buys anything
	for k in many:
		l.append([l.size(), 1, _place(c[0], k * TAU / many, 24.0), 0])
	return [h, l]


func _guard(l: Array) -> void:
	for g in guards:
		if is_instance_valid(g) and G.creatures.has(g):
			G.creatures.erase(g)
			g.queue_free()
	guards.clear()
	for q in l:
		if q[1] == 1:   # guarded, and the ones in the middle properly
			for i in (4 if q[3] == 0 else 2):
				var g = G.main.spawn("squire" if i == 0 else "skeleton", G.terrain.at(q[2] + G.disc(5)), {"elite": i == 0 and q[3] == 0})
				g.keep = true
				guards.append(g)


## a stretch of country where everybody can start equally far from the middle
func _middle(n: int) -> Array:
	var best := []
	var top := -1
	for t in 60:
		var c: Vector3 = G.terrain.at(Vector3(randf_range(-430, 430), 0, randf_range(-430, 430)))
		if not _good(c):
			continue
		var a0 := randf() * TAU
		var l := []
		var kinds := {}
		for i in n:
			var a := a0 + i * TAU / n
			var p := Vector3.ZERO
			for k in 8:
				var q: Vector3 = G.terrain.at(c + Vector3(cos(a), 0, sin(a)) * (170.0 if n < 5 else 220.0) + (G.disc(30) if k > 0 else Vector3.ZERO))
				if _good(q):
					p = q
					break
			if p == Vector3.ZERO:
				break
			l.append(p)
		if l.size() < n:
			continue
		for i in 24:
			var q := c + Vector3(cos(i * 1.7), 0, sin(i * 1.7)) * (60.0 + i * 8.0)
			kinds[G.terrain.biome_at(q.x, q.z)] = true
		if kinds.size() > top:
			top = kinds.size()
			best = [c, l]
	if best.is_empty():   # (never seen it happen)
		var c: Vector3 = G.terrain.at(Vector3(0, 0, 40))
		best = [c, range(n).map(func(i): return _place(c, i * TAU / n, 60.0))]
	return best


func _good(p: Vector3) -> bool:
	return p.y > 1.2 and absf(p.x) < 4040 and absf(p.z) < 4040 and G.terrain.normal(p.x, p.z).y > .82 and not G.world.in_lava(p) and p.distance_to(ring()) > 100.0 and G.world.push_out(p, .8).distance_to(p) < .1


func _place(c: Vector3, a: float, r: float) -> Vector3:
	for k in 30:
		var q: Vector3 = G.terrain.at(c + Vector3(cos(a), 0, sin(a)) * r + (G.disc(6.0 + k * 1.2) if k > 0 else Vector3.ZERO))
		if _good(q):
			return q
	return G.terrain.at(c + Vector3(cos(a), 0, sin(a)) * r * .5)


# ------------------------------------------------------------ on every computer
func hear(a: Array, from: int) -> void:
	if str(a[0]) == "want":
		if host() and on:
			_take(int(a[1]), from)
		return
	if from != 1:
		return
	match str(a[0]):
		"start":
			if not on:
				G.net.epoch = int(a[4])
				G.net._put_back()
				_start(a)
		"next":
			if on:
				G.net.epoch = int(a[3])
				G.net._put_back()
				_stands()
				_next(a)
		"phase":
			if on:
				_apply(a)
		"took":
			_took(int(a[1]), int(a[2]))
		"end":
			if on:
				G.net.epoch = int(a[1])
				_end()


func _start(a: Array) -> void:
	G.save()
	G.ui.close()
	kept = {}
	for k in KEEP:
		kept[k] = G.get(k)
	back_to = G.luna.down(G.player.global_position)
	on = true
	opt = a[1]
	points = {}
	for id in a[2]:
		points[id] = 0
		G.net.score[id] = [0, 0]
	lead = 0
	earned = 0
	mine = 0
	_blank()
	G.net.war_t = -99.0
	_pets()
	if host():
		for c in G.creatures.duplicate():
			if c.kind != "player" and c.boss:
				G.creatures.erase(c)
				c.queue_free()
		G.main.saga.up.clear()
	n0 = G.world.B.list.size()
	G.terrain.plaza(ring(), 65.0, 77.0)
	G.world.B.colosseum(ring())
	_stands()
	_next(["next", a[2], a[3], a[4], 1])


## everybody the same: no spells but the spark, nothing in the bag, every recipe known
func _blank() -> void:
	var d := G.day
	var dt_ := G.day_t
	G.reset()   # makes new ones of everything, so what was put away stays as it is
	G.day = d
	G.day_t = dt_
	G.sandbox = false
	G.bag = {}
	G.places = {}
	G.tut = 99
	G.level = 6
	G.hearts = {}
	for id in D.ING:   # nobody wins because they have read more
		G.known[id] = [true, true, true]
		G.seen_ing[id] = true
	for id in D.LEG:
		G.hints[id] = true
	shards = 2
	scrolls = 0
	G.kettles = 2
	G.spots = []


## a new round
func _next(a: Array) -> void:
	homes = a[1]
	trip = int(a[4])
	champ = 0
	round_ = 0
	last_win = 0
	warned = false
	asked = {}
	wins = {}
	for id in homes:
		wins[id] = 0
	if lobby:   # it can go on for days, and nothing out there gets any stronger
		G.day = 1
	if trip > 1:
		if opt.keep:
			shards += 1
			G.kettles = maxi(G.kettles, 2)
		else:
			_blank()
		G.changed.emit()
	G.ui.rec = []; G.ui.last_made = null; G.ui.last_rec = []; G.ui.pot_mode = false
	_clear_things()
	for it in G.world.wild:
		it.on = true
		it.re = 0.0
	for q in a[2]:
		_lay(q)


## no trees between the seats
func _stands() -> void:
	for e in G.world.near(ring(), 80.0):
		if e.on and Vector2(e.p.x - ring().x, e.p.z - ring().z).length() > 26.0:
			G.world.vanish_(e)


## the ones that follow you around stay at home
func _pets() -> void:
	G.magic.pets.clear()
	if not host():
		return
	for c in G.creatures:
		if c.kind != "player" and c.team in [1, 3] and not c.kind in G.NPC:
			c.life = .1


## prize: who has just won the round, if it ends here
func _go(p: String, secs: float, again := false, prize := 0) -> void:
	if again:
		G.net._flush()
		G.net.epoch += 1
	if p == "ready":
		round_ += 1
	var w := ["phase", p, secs, round_, wins, last_win, champ, G.net.epoch, again, points, lead, prize]
	G.net.tell("duel", w)
	_apply(w)


func _apply(a: Array) -> void:
	phase = str(a[1])
	left = float(a[2])
	round_ = int(a[3])
	wins = a[4]
	last_win = int(a[5])
	champ = int(a[6])
	points = a[9]
	lead = int(a[10])
	if int(a[11]) != 0:
		_prize(int(a[11]))
	alone_t = 0.0
	tick_ = 0
	G.ui.hush()
	if a[8]:
		G.net.epoch = int(a[7])
		G.net._put_back()
		_stands()
	var P = G.player
	var me: int = G.net.me
	P.mg.stop_beam()
	G.main.legends.hold.clear()
	G.rules = RULES.duplicate()
	match phase:
		"wilds":
			G.rules.ff = opt.wild
			_stand(homes[me])
			G.ui.banner(called() if opt.times != 1 else "Into the wilds", "Break the blue stones, find the chests, and brew. You have %d minute%s" % [opt.mins, "" if opt.mins == 1 else "s"] if trip == 1 else ("Your spells are still yours. Find more" if opt.keep else "From nothing again"), Color("ffe07a"))
			Sfx.ui("horn", 2)
		"ready":
			G.rules.hurt = false
			G.rules.mobs = false
			_clear_things()
			_quiet()
			_stand(seat(me))
			G.fx.flash(Color(1, .95, .85), .7)
			G.ui.banner("Fight %d" % round_ if opt.wins > 1 else "The colosseum", "Set up your spells. It starts in %d seconds" % int(left), Color("ffe07a"))
			Sfx.ui("discover", -2)
		"fight":
			G.rules.mobs = false
			_quiet()
			_stand(seat(me))
			if G.ui.open != "":
				G.ui.close()
			G.ui.banner("Fight!", "", Color("ff9a7a"))
			Sfx.ui("horn", 4, 1.15)
		"pause":
			G.rules.hurt = false
			G.rules.mobs = false
			G.ui.banner("Nobody won that one" if last_win == 0 else "You win the fight" if last_win == me else "%s wins the fight" % G.net.name_by(last_win), "", Color("ffd23a"))
			Sfx.ui("levelup" if last_win == me else "quest", -3)
		"prize":
			G.rules.hurt = false
			G.rules.mobs = false
			if P.dead:
				P.revive()
			G.ui.banner("You win the round" if champ == me else "%s wins the round" % G.net.name_by(champ), "%d gold. Back to the wilds in a moment" % (WIN if champ == me else LOSE), Color("ffd23a"))
			Sfx.ui("legend" if champ == me else "quest", -2)
			_cheer()
		"over":
			G.rules.hurt = false
			G.rules.mobs = false
			if P.dead:
				P.revive()
			G.ui.show_panel("duel_end")
			Sfx.ui("legend", 0)
			_cheer()
	G.retune()


## where you stand when a round begins
func seat(id: int) -> Vector3:
	var l: Array = homes.keys()
	l.sort()
	var a := maxi(0, l.find(id)) * TAU / maxi(1, l.size()) + round_ * .8
	return G.terrain.at(ring() + Vector3(cos(a), 0, sin(a)) * 19.0)


func _stand(p: Vector3) -> void:
	var P = G.player
	P.revive()
	P.global_position = p + Vector3(0, .15, 0)
	P.buffs.clear(); P.sides.clear(); P.cds.clear()
	P.shield = 0.0
	P.gulp_t = 0.0
	P.hp = G.max_hp()
	P.mana = G.max_mana()
	P.ghost_t = 1.0
	if phase != "wilds":
		var d := ring() - p
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = -.08


## no beasts in the ring
func _quiet() -> void:
	_pets()
	if host():
		for c in G.creatures.duplicate():
			if c.kind != "player" and c.global_position.distance_to(ring()) < 115.0:
				G.creatures.erase(c)
				c.queue_free()


func _cheer() -> void:
	for i in 10:
		var p: Vector3 = ring() + G.disc(36) + Vector3(0, randf_range(12, 22), 0)
		var el: String = ["light", "fire", "arcane", "nature", "water"][i % 5]
		G.fx.burst(p, el, 60, 12, .35, 1.4)
		G.fx.light(p, D.EL[el].mid, 25, 6, .4)
		Sfx.at("boom_s", p, 0, randf_range(1.1, 1.5))
		await G.wait(.35)


func gone(id: int) -> void:
	if not on:
		return
	homes.erase(id)
	wins.erase(id)
	points.erase(id)
	if host() and homes.size() < 2 and phase != "over":   # nobody left to fight: the round is yours
		var p: int = 0 if phase == "prize" else G.net.me
		if p != 0 and champ != p:
			champ = p
			points[p] += 1
		lead = p if p != 0 else _leader()
		_go("over", 12.0, false, p)


## back to your own life
func _end() -> void:
	G.net._put_back()
	home(true)
	G.changed.emit()
	if lobby and host():   # another?
		G.ui.show_panel("duel")
	else:
		G.ui.banner("Until the next one" if lobby else "Home again", "%d gold for your trouble" % earned if earned > 0 else "", Color("ffe07a"))


const WIN := 150
const LOSE := 40


## the round is decided. The gold goes to your own adventure at once, so nothing is lost if the line drops
func _prize(who: int) -> void:
	var won: bool = who == G.net.me
	var n := WIN if won else LOSE
	if not kept.sandbox:
		kept.gold += n
		earned += n
	if G.bank(n) and kept.sandbox:
		earned += n
	if won:
		mine += 1
		G.net.won += 1
		G.net.remember()


func called() -> String:
	return "Round %d of %d" % [trip, opt.times] if opt.times > 1 and trip <= opt.times else "Round %d" % trip


## who is ahead, or 0 when nobody is
func _leader() -> int:
	var b := 0
	var top := 0
	for id in points:
		if points[id] > top:
			top = points[id]
			b = id
		elif points[id] == top:
			b = 0
	return b


## put everything back the way it was before. done: the land has been seen to already
func home(done: bool) -> void:
	if not on:
		return
	on = false
	phase = ""
	G.terrain.unplaza()
	_clear_things()
	for k in KEEP:
		G.set(k, kept[k])
	kept = {}
	if G.ui.open in ["duel_end", "cauldron", "book"]:
		G.ui.close()
	G.ui.rec = []; G.ui.last_made = null; G.ui.last_rec = []
	var P = G.player
	P.gulp_t = 0.0
	P.mg.stop_beam()
	P.revive()
	P.buffs.clear(); P.sides.clear(); P.cds.clear()
	P.shield = 0.0
	P.hp = G.max_hp()
	P.mana = G.max_mana()
	if not done:
		G.main.reset_world()
	P.global_position = G.terrain.at(back_to) + Vector3(0, .15, 0)
	G.world.B.tear_down(n0)
	G.retune()
	G.world.kettles.restore()
	G.save()


# ------------------------------------------------------------ what lies about
func _crystal() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(.42, .86, 1.0))
	for z in [[Vector3.ZERO, 1.0], [Vector3(.30, -.12, .10), .55], [Vector3(-.22, -.16, .20), .42]]:
		var o: Vector3 = z[0]
		var s: float = z[1]
		for i in 6:
			var a := i * TAU / 6.0
			var b := (i + 1) * TAU / 6.0
			var p := o + Vector3(cos(a) * .24, .18, sin(a) * .24) * s
			var q := o + Vector3(cos(b) * .24, .18, sin(b) * .24) * s
			var p1 := o + Vector3(cos(a) * .17, -.42, sin(a) * .17) * s
			var q1 := o + Vector3(cos(b) * .17, -.42, sin(b) * .17) * s
			for t in [[o + Vector3(0, .72, 0) * s, q, p], [p, q, q1], [p, q1, p1], [o + Vector3(0, -.6, 0) * s, p1, q1]]:
				var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
				if n.dot((t[0] + t[1] + t[2]) / 3.0 - o) < 0:   # (the front of a face goes clockwise)
					n = -n
					t.reverse()
				for v in t:
					st.set_normal(n)
					st.add_vertex(v)
	return st.commit()


## 0: a stone with a crystal in it. 1: a chest with a legendary scroll in it, and somebody who would rather you left it
## alone. 2: a stand with a tin box for the money
func _lay(q: Array) -> void:
	var W = G.world
	var kind := int(q[1])
	var n := Node3D.new()
	add_child(n)
	n.global_position = q[2]
	var d := {"kind": kind, "p": q[2], "whose": int(q[3]), "n": n}
	if kind == 0:
		W.gems.put(int(q[0]), q[2])
	elif kind == 1:
		var c: Node3D = G.model("chest")
		n.add_child(c)
		c.scale = Vector3.ONE * 1.25
		c.rotation.y = float(q[0]) * 1.7
		var l: Node3D = G.model("chest_lid")
		l.position = Vector3(0, .48, -.28)
		for z in l.get_children():
			z.position += Vector3(0, -.48, .28)
		c.add_child(l)
		d["lid"] = l
	else:
		var c: Node3D = G.model("stall")
		n.add_child(c)
		var f: Vector3 = homes.get(int(q[3]), Vector3.ZERO) - q[2]
		c.rotation.y = atan2(f.x, f.z)
		d["e"] = W.solid(q[2], 1.1, 2.0)
	var col: Color = [Color("8af0ff"), Color("ffd23a"), Color("a8f08a")][kind]
	var big: bool = kind == 1
	var f_ := func(t): return .35 + t * .5
	var beam: MeshInstance3D = G.fx.mi(G.fx.lathe("hbeam", f_, 1.0, 20, 14), G.fx.swirl_mat([Color(1, 1, 1), col, col.darkened(.4)], {"rep": Vector2(2, 3), "scroll": Vector2(.1, -.35), "cut": .45, "fade_a": .02, "fade_b": .8}), Vector3.ZERO, n)
	beam.position.y = 0.0 if kind != 2 else 2.6
	beam.scale = Vector3(.55, 60, .55) if big and int(q[3]) == 0 else Vector3(.38, 26, .38) if big else Vector3(.26, 11, .26)
	d["beam"] = beam
	things[int(q[0])] = d


func _clear_things() -> void:
	for i in things:
		if is_instance_valid(things[i].n):
			things[i].n.queue_free()
		if things[i].kind == 0:
			G.world.gems.take_away(i)
		elif things[i].kind == 2:
			things[i].e.on = false
	things.clear()


func _take(i: int, id: int) -> void:
	if phase == "wilds" and things.has(i) and homes.has(id):
		G.net.tell("duel", ["took", i, id])
		_took(i, id)


## you broke that one, or opened it. The host says whose it is
func want(i: int) -> void:
	if phase != "wilds" or not things.has(i) or G.net.clock - asked.get(i, -9.0) < 1.0:
		return
	asked[i] = G.net.clock
	if host():
		_take(i, G.net.me)
	else:
		G.net.tell_to(1, "duel", ["want", i])


## is that one of the stands?
func stand(p: Vector3) -> bool:
	return things.values().any(func(q): return q.kind == 2 and q.p.distance_to(p) < 4.0)


func _took(i: int, id: int) -> void:
	if not things.has(i):
		return
	var q: Dictionary = things[i]
	if q.kind == 2:
		return
	things.erase(i)
	if q.kind == 0:
		G.world.gems.broke(-1 - i)
		G.world.gems.take_away(i)
		q.n.queue_free()
	else:
		q.beam.visible = false
		var tw := create_tween()
		tw.tween_property(q.lid, "rotation:x", -1.9, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(5.0)
		tw.tween_property(q.n, "scale", Vector3.ONE * .01, .4)
		tw.tween_callback(q.n.queue_free)
		Sfx.at("chest", q.p, 2)
		G.fx.burst(q.p + Vector3(0, 1, 0), "light", 40, 6, .3, 1.0, 1)
	if id == G.net.me:
		if q.kind == 0:
			shards += 1
			G.ui.toast("Mana crystal. You have %d" % shards, Color("8af0ff"))
		else:
			scrolls += 1
			G.ui.toast("Legendary scroll! You have %d" % scrolls, Color("ffd23a"))
		Sfx.ui("pickup_rare" if q.kind == 1 else "pickup", -4)
	elif q.kind == 1 and q.whose == 0:
		G.ui.toast("%s took one of the legendary scrolls" % G.net.name_by(id), Color("ffd8a0"))


# ------------------------------------------------------------ brewing costs something here
## why this cannot be brewed, or nothing
func short_of(rec: Array, pot: bool) -> String:
	if G.sandbox or pot:
		return ""
	var leg: String = D.brew(rec, false).leg
	if leg != "":
		var n: int = cost(leg)
		return "" if scrolls >= n else "%s takes %s. You have %d" % [D.LEG[leg][0] if on or G.found.has("L" + leg) or G.hints.has(leg) else "This wants to be something legendary. It", scrolls_(n), scrolls]
	return "" if shards > 0 else "A spell takes a mana crystal. They grow in dark stones with a blue crack, and Mogwort sells them. A potion takes none"


## in your adventure, getting better at a legend you know takes a single scroll
func cost(leg: String) -> int:
	return 1 if not on and G.found.has("L" + leg) else D.price(leg)


func scrolls_(n: int) -> String:
	return "%d legendary scroll%s" % [n, "" if n == 1 else "s"]


## what is missing from the bag for a legendary
func lacks(id: String) -> Array:
	return Array(D.LEG[id][1].split(" ")).filter(func(i): return G.bag.get(i, 0) < 1)


func pay(s: Dictionary, pot: bool) -> void:
	if not G.sandbox and not pot:
		if s.leg != "":
			scrolls = maxi(0, scrolls - cost(s.leg))
		else:
			shards = maxi(0, shards - 1)


# ------------------------------------------------------------ falling
func fell() -> void:
	if phase != "wilds":
		return
	wake_t = 5.0
	var l := []
	for id in G.bag:
		for k in G.bag[id]:
			l.append(id)
	l.shuffle()
	l = l.slice(0, mini(5, ceili(l.size() * .34)))
	for id in l:
		G.bag[id] -= 1
		if G.bag[id] <= 0:
			G.bag.erase(id)
	G.ui.toast("You lost %d ingredients. Back on your feet in a moment" % l.size() if l.size() > 0 else "Back on your feet in a moment", Color("ffb0a0"))


## whoever is still fighting, for those who are not
func watch():
	if not on or phase == "wilds" or not G.player.dead or G.player.die_t < 2.6:
		return null
	for id in G.net.pals:
		if not G.net.pals[id].node.dead:
			return G.net.pals[id].node
	return null


func casting() -> bool:
	return not on or phase in ["wilds", "fight"]


func alive() -> Array:
	return homes.keys().filter(func(id): return not G.player.dead if id == G.net.me else G.net.pals.has(id) and not G.net.pals[id].node.dead)


func _best() -> int:
	var b := 0
	var top := -1.0
	for id in alive():
		var k: float = G.player.hp / G.max_hp() if id == G.net.me else G.net.pals[id].node.hp / G.net.pals[id].node.maxhp_
		if k > top:
			top = k
			b = id
	return b


# ------------------------------------------------------------ the clock
func _process(dt: float) -> void:
	if not on:
		return
	left -= dt
	var P = G.player
	if phase == "wilds":
		for i in things:
			var q: Dictionary = things[i]
			if q.kind != 0:
				q.n.position.y = G.terrain.h(q.p.x, q.p.z)
		if P.dead:
			wake_t -= dt
			if wake_t <= 0:
				_stand(homes[G.net.me])
		if left < 60 and not warned:
			warned = true
			G.ui.banner("One minute left", "Brew what you can", Color("ffb070"))
			Sfx.ui("horn", 0, .8)
	else:
		_hold_in(P, dt)
	if phase in ["wilds", "ready"] and left < 5.5 and ceili(left) != tick_ and left > 0:
		tick_ = ceili(left)
		Sfx.ui("click", 2, .7 if tick_ > 1 else 1.0)
	if host():
		_run(dt)


## the ring has an edge
func _hold_in(P, dt: float) -> void:
	var d: Vector3 = P.global_position - ring()
	var up := d.y
	d.y = 0
	if d.length() > WALL - 8.0 and not P.dead:
		var k := d.normalized()
		out_t += dt
		if out_t > 1.0:
			out_t = -4.0
			G.ui.toast("The fight is in the ring", Color("ffd8a0"))
		P.vel -= k * maxf(0.0, P.vel.dot(k))
		P.vel -= k * 40.0 * dt
		if d.length() > WALL:
			P.global_position = ring() + k * WALL + Vector3(0, up, 0)
			P.global_position.y = maxf(P.global_position.y, G.terrain.h(P.global_position.x, P.global_position.z))
	if up > 70.0:
		P.vel.y = minf(P.vel.y, -4.0)


func _run(dt: float) -> void:
	match phase:
		"wilds":
			if left <= 0:
				_go("ready", 15.0, true)
		"ready":
			if left <= 0:
				_go("fight", 240.0)
		"fight":
			var l := alive()
			alone_t = alone_t + dt if l.size() <= 1 else 0.0   # two can go down together
			if alone_t > 1.0 or left <= 0:
				last_win = _best() if left <= 0 else (l[0] if l.size() == 1 else 0)
				if wins.has(last_win):
					wins[last_win] += 1
					if wins[last_win] >= int(opt.wins):
						champ = last_win
						points[champ] += 1
				_go("pause", 4.0)
		"pause":
			if left <= 0:
				if champ == 0:
					_go("ready", 10.0, true)
				elif opt.times > 0 and trip >= opt.times and _leader() != 0:
					lead = _leader()
					_go("over", 20.0, false, champ)
				else:   # (level after the last one: one more decides it)
					_go("prize", 8.0, false, champ)
		"prize":
			if left <= 0:
				_again()
		"over":
			if left <= 0:
				finish()


## the host has had enough: show how it stands, then home
func enough() -> void:
	if host() and on and phase != "over":
		lead = _leader()
		_go("over", 20.0)


## the host sends everyone home
func finish() -> void:
	if not host() or not on:
		return
	G.net._flush()
	G.net.epoch += 1
	G.net.tell("duel", ["end", G.net.epoch])
	_end()
