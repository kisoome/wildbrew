extends Node3D
## What the whole adventure is about: four sealed terrors, the Last Door, and who is sitting behind it.
## Also everybody who is always on the way somewhere: merchants, birds, and one very large whale.
const FOUR := ["thornmother", "hoar", "wyrm", "murk"]
# where they sleep: [place, off to the side of it, what their seal is made of, a hint of where]
const LAIR := {
	"thornmother": ["elderstone", Vector3(0, 0, 2), "nature", "The Elder Ring, deep in Rootwood"],
	"hoar": ["observatory", Vector3(0, 0, 25), "ice", "The Frozen Observatory, on top of the Frostcrown"],
	"wyrm": ["colossus", Vector3(-46, 0, -14), "fire", "The Sitting Giant, out in the Singing Dunes"],
	"murk": ["sunkenhall", Vector3(-4, 0, 30), "poison", "The Drowned Hall, under the Hollowbog"],
	"vesper": ["arena", Vector3.ZERO, "light", "The Ring of Oaths"],
	"rooster": ["nest", Vector3.ZERO, "light", "The Weathercock's Nest, west of Thistledown"],
	"kettle": ["kitchen", Vector3.ZERO, "fire", "The Boiled-Over Kitchen, at the edge of the Hollowbog"],
	"mothqueen": ["candles", Vector3.ZERO, "light", "The Candle Wood, deep in Rootwood"],
	"puppet": ["theatre", Vector3.ZERO, "arcane", "The Empty Stage, up in the red woods"],
	"captain": ["wreck", Vector3.ZERO, "water", "The Marigold's Berth, on the marsh shore"],
	"clock": ["stopped", Vector3.ZERO, "time", "The Stopped Hour, in the red canyon"],
}
const RELICS := {"thornmother": "phoenixplume paradisebloom", "hoar": "starshard phoenixplume", "wyrm": "dragonscale voidpearl", "murk": "voidpearl starshard", "vesper": "starshard goldleaf goldleaf", "rooster": "phoenixplume starshard", "kettle": "dragonscale starshard", "mothqueen": "paradisebloom phoenixplume", "puppet": "voidpearl paradisebloom", "captain": "voidpearl goldleaf goldleaf", "clock": "starshard voidpearl"}
# what people say about it afterwards
const AFTER := {"rooster": ["Cocorico has been silenced", "The whole valley sleeps in"], "kettle": ["Old Bellybroth has gone off the boil", "Nobody asks what was in the soup"], "mothqueen": ["The last candle is out", "Lady Tallow can rest"], "puppet": ["Pantalette has cut her strings", "Wild applause from nobody at all"], "captain": ["The Admiral has gone down with his ship", "Again"], "clock": ["Grandmother Tock has moved on", "By about a second"]}
var lit := {}            # who has fallen in this world
var up := {}             # who is awake or asleep near a player: kind -> creature
var again := {}          # kind -> the day it may come back
var lamps := []
var gate: Node3D         # what is behind the door
var gate_k := 0.0
var gate_goal := 0.0
var master = null        # Orrin Nocturne, while he is out
var slow_t := 0.0
# ---- people on the road
const ROUTES := {      # where they stop. They keep to the roads in between
	"joss": ["village", "stable", "capital"],
	"quill": ["mill", "battlefield", "abbey"],
}
const PORTS := [["windgate", -14, 14], ["lighthouse", 12, 24], ["campfire7", 6, 18], ["saltmarrow", -26, 26], ["campfire5", 8, 12], ["igloos", -12, 18], ["windwhistle", 26, 26], ["campfire6", -12, 18]]
const HAUNTS := [["circle", Vector3(5, 0, 6)], ["aqueduct", Vector3(8, 0, 4)], ["campfire5", Vector3(-5, 0, 5)], ["shellcove", Vector3(6, 0, 4)], ["abbey", Vector3(-3, 0, 23)]]
# id: [name, what is painted on the cart, look, magic, chatter]
const SELLER := {
	"joss": ["Dromedary Joss", "Goods from Places You Haven't Ruined Yet", {"skin": 3, "hair": 3, "hairc": 1, "robe": 4, "cape": 2, "scarf": 7, "hat": 4, "hatc": 4, "beard": 2, "eye": 5}, "fire", ["The camel sets the prices. I only shout them.", "I have walked every road in this land. Some of them were rivers.", "Rare, exotic, only slightly chewed."]],
	"quill": ["Madame Quill", "Recipes, Rumours and Regret", {"skin": 1, "hair": 1, "hairc": 4, "robe": 5, "cape": 10, "scarf": 8, "hat": 1, "hatc": 5, "specs": 1, "eye": 4}, "arcane", ["The tortoise is called Hurry. He's heard all the jokes.", "Everything in these scrolls is true, except the parts that are helpful.", "I sell secrets, dear. Whose? That's extra."]],
	"pomme": ["Captain Pomme", "Bottles, Ballast and Balloon Rides", {"skin": 5, "hair": 4, "hairc": 6, "robe": 2, "cape": 9, "scarf": 7, "hat": 5, "eye": 1}, "wind", ["Up is easy. It's the other one I'm still practising.", "Mind the basket. It bites. No, really, something lives in it.", "Anywhere on the map, dearie. Landing costs extra."]],
	"hush": ["Hush", "The Night Stall", {"skin": 7, "hair": 0, "hairc": 8, "robe": 6, "cape": 10, "scarf": 6, "hat": 2, "hatc": 6, "eye": 6}, "shadow", ["You are awake. Good. So is everything else.", "I buy what you do not need. I sell what you should not have.", "Do not look at the rug for too long. It gets shy."]],
}
## who minds a balloon that stands about waiting for somebody. Laid out like SELLER
const CREW := {
	"tilly": ["Tilly Updraft", "", {"skin": 2, "hair": 4, "hairc": 5, "robe": 9, "cape": 2, "scarf": 2, "hat": 5, "eye": 2}, "wind", ["Take her up, go on! Hold on to a rope, not to the fire.", "Space for up. Ctrl for down. Screaming is optional.", "She comes home by herself. Usually."]],
	"hob": ["Hob Ballast", "", {"skin": 4, "hair": 2, "hairc": 1, "robe": 11, "cape": 7, "scarf": 4, "hat": 5, "beard": 1, "eye": 5}, "earth", ["I only stand in it. I don't like heights.", "Bring her back in one piece. Or bring me the pieces.", "Mind the chimneys."]],
	"faye": ["Faye Fairweather", "", {"skin": 1, "hair": 1, "hairc": 3, "robe": 7, "cape": 4, "scarf": 7, "hat": 5, "specs": 1, "eye": 1}, "light", ["Lovely day for it. They all are, from up there.", "There's room for two, if you breathe in turns.", "Wave to the whales. They like that."]],
	"gus": ["Gus Tether", "", {"skin": 6, "hair": 3, "hairc": 7, "robe": 6, "cape": 9, "scarf": 3, "hat": 5, "beard": 2, "eye": 6}, "fire", ["The fire goes up, the balloon goes up. That's the whole lesson.", "Forty years, and only three trees.", "If you hear a hiss, that's either a snake or the balloon."]],
}
const LOON := preload("res://scripts/balloon.gd")
var loons := []          # the balloons anybody may take: {n, id, home, ry, at, who, hp, idle, back}
var riding := -1         # the one you are in
var popped := false
var sellers := {}        # id -> its people, beasts and carts
var men := {}            # id -> the merchant in person, Mogwort ("mog") too. Not in here: dead
var whale: Node3D
const WHALE := preload("res://scripts/whale.gd")
var pod := {}            # which whale -> the whale
var high := []           # and how high each of them swims
var clk := 0.0           # the hour in seconds, as smooth as the frames come: what flies hangs on this
var flocks := []


func _ready() -> void:
	process_physics_priority = -6
	_lights()
	_company()
	_skies()
	_yards()


func begin() -> void:
	lit = {}
	for k in (G.net.info.get("seals", []) if G.net.client else G.seals.keys()):
		lit[k] = true
	up.clear()
	again.clear()
	master = null
	gate_goal = 0.0
	gate_k = 0.0
	_show_lights()
	men.clear()
	pod.clear()
	clk = moment() * 720.0
	for id in sellers:
		sellers[id].cart = 160.0
	G.world.stand = G.world.stand0
	if not G.net.client:
		_pod()
		for id in ["mog"] + sellers.keys() + loons.map(func(e): return e.id):
			hire(id)
	for e in loons:
		e.merge({"at": e.home, "who": 0, "hp": 220.0, "back": 0.0}, true)
	riding = -1


func count() -> int:
	if G.sandbox:
		return 4
	return FOUR.filter(func(k): return lit.has(k)).size()


func lair(k: String) -> Vector3:
	return G.terrain.at(G.world.spots[LAIR[k][0]] + LAIR[k][1])


# ------------------------------------------------------------ the four, and the knight
## host only, a few times a second
func tick(dt: float) -> void:
	slow_t -= dt
	if slow_t > 0:
		return
	slow_t = .4
	_pod()
	for k in up.keys():
		var c = up[k]
		if not is_instance_valid(c) or c.dead:
			up.erase(k)
		elif G.net.gap(c.global_position) > 185:   # it goes back to sleep when nobody is looking
			up.erase(k)
			G.creatures.erase(c)
			c.queue_free()
	if master != null and (not is_instance_valid(master) or not master.dead and G.net.gap(master.global_position) > 150):
		if is_instance_valid(master):
			G.creatures.erase(master)
			master.queue_free()
		master = null
		gate_goal = 0.0
		G.net.tell("saga", ["shut"])
	if G.sandbox or not G.rules.mobs:
		return
	for k in LAIR:
		if up.has(k):
			continue
		if lit.has(k):   # beaten: it may want a rematch in a few days
			if not again.has(k):
				again[k] = G.day + 2
			if G.day < again[k]:
				continue
		var p := lair(k)
		if G.net.gap(p) < 115:
			var c: Node3D = G.main.spawn(k, p, {"boss": true, "asleep": true})
			c.keep = true
			c.rotation.y = 0.0
			up[k] = c


## something with a name died. Runs on both computers.
func fell(c) -> void:
	var k: String = c.kind
	if k == "nocturne" and not G.duel.on:
		_over(c.mid())
		return
	if not LAIR.has(k) or G.sandbox or G.duel.on:   # (the one in the ring was only a guest)
		return
	var first: bool = not G.seals.has(k)
	lit[k] = true
	again[k] = G.day + 3
	G.seals[k] = true
	_show_lights()
	if first and k in FOUR:
		G.quest_tick("seal", k)
	if first:
		for i in RELICS[k].split(" "):
			G.add_ing(i)
	var p: Vector3 = G.terrain.surf(c.global_position)
	G.save()
	await G.wait(1.6)
	if k in FOUR and first:
		G.fx.pillar(p, 2.4, 160, LAIR[k][2], 3.2, 1.8)
		Sfx.ui("legend", -3)
		if count() < 4:
			G.ui.banner("A seal is broken", "%d of 4. The Last Door leans a little" % count(), D.EL[LAIR[k][2]].mid.lightened(.2))
		else:
			G.ui.banner("The last seal is broken", "The Last Door stands north of the Fallen Keep. It is awake", Color("ffe07a"))
	elif k == "vesper" and first:
		G.ui.banner("Sir Vesper has been relieved", "Two hundred years late, but politely", Color("ffe6a0"))
	elif AFTER.has(k) and first:
		G.ui.banner(AFTER[k][0], AFTER[k][1], D.EL[LAIR[k][2]].mid.lightened(.3))


# ------------------------------------------------------------ the door
func door_at() -> Vector3:
	return G.world.door.p


func at_door(p: Vector3) -> bool:
	return master == null and gate_goal == 0 and Vector2(p.x - door_at().x, p.z - door_at().z).length() < 11.0


func door_text() -> String:
	return "E   Open the Last Door" if count() == 4 else "E   Listen at the door"


func knock() -> void:
	if count() < 4:
		var left := FOUR.filter(func(k): return not lit.has(k))
		Sfx.ui("time", -4, .6)
		G.ui.banner("%d of 4 seals are broken" % count(), "Still holding: " + LAIR[left[0]][3], Color("c8b0ff"))
		G.fx.shake(.15, door_at())
		return
	if G.net.client:
		G.net.tell_to(1, "saga", ["knock"])
	else:
		open()


## host only
func open() -> void:
	if master != null or gate_goal > 0 or count() < 4:
		return
	G.net.tell("saga", ["open"])
	_open_show()
	await G.wait(4.2)
	if not G.main.playing or gate_goal == 0 or master != null:
		return
	var p: Vector3 = G.terrain.at(G.world.spots["lastdoor"] + Vector3(0, 0, -6))
	master = G.main.spawn("nocturne", p, {"boss": true})
	master.keep = true
	master._start("wake", p)


func _open_show() -> void:
	gate_goal = 1.0
	Sfx.at("rubble", door_at(), 10, .5)
	Sfx.at("horn", door_at(), 6, .6)
	G.fx.shake(.8, door_at())
	G.fx.mood(Color(.30, .16, .55), .55, 6.0)
	for i in 5:
		G.fx.dust(door_at() + Vector3(-8 + i * 4, 1, 2), 3.0)
		G.fx.puffs(door_at() + Vector3(-8 + i * 4, 2, 2), 1.4, "arcane", 6, 1.4, Color("9a8ac8"))
	for s in ["\"Somebody is letting the cold in.\"", "\"Two hundred years. I had just finished the marking.\"", "\"Oh. It's the soup one.\""]:
		await G.wait(1.25)
		if gate_goal == 0:
			return
		G.ui.toast(s, Color("d8b8ff"), "voice")


func _on_net(a: Array) -> void:
	if str(a[0]) == "go":   # time again
		if G.main.stop_held:
			G.main.start_time()
		return
	match str(a[0]):
		"knock":
			if not G.net.client:
				open()
		"open": _open_show()
		"shut": gate_goal = 0.0
		"buggy": G.luna.post.gone(a.slice(1))
		"loon":
			if int(a[1]) < loons.size():
				_loon(a.slice(1))


## the First Headmaster is no longer in office
func _over(p: Vector3) -> void:
	master = null
	gate_goal = 0.0
	var first: bool = not G.seals.has("nocturne")
	if not G.sandbox:
		lit["nocturne"] = true
		G.seals["nocturne"] = true
	G.fx.flash(Color(1, .95, 1), 1.0)
	G.fx.wave_go()
	G.fx.shake(1.0, p)
	G.fx.dome(p, 60, Color("ffe6b0"), 1.8)
	G.fx.boom(p, 12, "light", "arcane")
	G.main.sky.starry(26.0)
	Sfx.ui("nuke", -4, 1.2)
	if first and not G.sandbox:
		for i in ["phoenixplume", "starshard", "voidpearl"]:
			G.add_ing(i, 2)
		G.hints["supernova"] = true
		G.gold += 1000
		G.save()
	await G.wait(1.6)
	Sfx.ui("legend", 0)
	G.ui.shout("Class dismissed", Color("ffe07a"))
	await G.wait(1.4)
	_party(G.terrain.at(G.world.spots["lastdoor"]))
	if G.sandbox or not first:
		return
	await G.wait(5.0)
	if G.main.playing and not G.player.dead:
		G.ui.show_panel("ending")


func _party(c: Vector3) -> void:
	for i in 34:
		var p: Vector3 = c + G.disc(46) + Vector3(0, randf_range(26, 52), 0)
		var col := Color.from_hsv(fmod(i * .17, 1.0), .7, 1)
		var from: Vector3 = G.terrain.surf(Vector3(p.x * .7 + c.x * .3, 0, p.z * .7 + c.z * .3))
		G.fx.streaks(from + Vector3(0, 1, 0), "light", 8, 34, .7, .5, p - from)
		await G.wait(.22)
		G.fx.burst(p, "arcane", 90, 17, .55, 1.7, [0, 1, 8][i % 3], [Color.WHITE, col, col])
		G.fx.streaks(p, ["fire", "arcane", "water", "nature", "light"][i % 5], 34, 26, 1.0, .7)
		G.fx.light(p, col, 50, 5, .5)
		Sfx.at("boom_m", p, 4, randf_range(1.1, 1.4))
		await G.wait(randf_range(.15, .5))


func _lights() -> void:
	var dr: Dictionary = G.world.door
	var bs := Basis(Vector3.UP, dr.ry)
	for i in 4:
		var c: Array = G.fx.pal(LAIR[FOUR[i]][2])
		var n := Node3D.new()
		add_child(n)
		var a := deg_to_rad(45 + i * 90)
		var hung: Vector3 = dr.p + bs * Vector3(cos(a) * 2.5, 5.2 + sin(a) * 2.5, .28) * dr.s
		for q in [[G.world.seals[i], Vector3.ONE * .62], [hung, Vector3(1, 1, .34) * .95]]:
			var m: MeshInstance3D = G.fx.mi(G.fx.sphere(), G.fx.orb_mat(c, 0.0, .10, 2.0), Vector3.ZERO, n)
			m.transform = Transform3D(bs.scaled_local(q[1]), q[0])
		var l := OmniLight3D.new()
		l.light_color = c[1]
		l.omni_range = 13
		l.light_energy = 2.2
		l.position = G.world.seals[i] + Vector3(0, .4, .8)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 90
		n.add_child(l)
		lamps.append(n)
	gate = Node3D.new()
	add_child(gate)
	gate.transform = Transform3D(bs, dr.p + bs * Vector3(0, 5.0, .85) * dr.s)
	var qd := QuadMesh.new()
	qd.size = Vector2(7.6, 9.4) * dr.s
	G.fx.mi(qd, G.shader_mat("gate"), Vector3.ZERO, gate)
	gate.visible = false


func _show_lights() -> void:
	for i in 4:
		lamps[i].visible = lit.has(FOUR[i]) or G.sandbox


# ------------------------------------------------------------ merchants
## days since the beginning, without the jump at midnight. Both computers agree on it, so nobody has to send carts about.
func moment() -> float:
	return G.day + G.day_t + (1.0 if G.day_t < .25 else 0.0)


func _bones(m: Node3D) -> Dictionary:
	var o := {}
	var s := m.find_children("*", "Skeleton3D", true, false)
	if s.size() > 0:
		o["sk"] = s[0]
		for i in s[0].get_bone_count():
			o[s[0].get_bone_name(i)] = i
	return o


func _b(o: Dictionary, n: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	if o.has(n):
		o.sk.set_bone_pose_rotation(o[n], Quaternion.from_euler(Vector3(x, y, z)))


func _thing(m: String, s: float) -> Node3D:
	var n: Node3D = G.model(m)
	n.scale = Vector3.ONE * s
	add_child(n)
	return n


func _company() -> void:
	for id in SELLER:
		var m := Node3D.new()      # only where they ought to be: the person is a trader.gd, and may be somewhere else entirely
		add_child(m)
		var e := {"id": id, "fig": m, "wk": 0.0, "cart": 160.0, "bits": [], "t": -1.0, "go": 0.0, "was": Vector3.ZERO, "on": true, "down": true}
		sellers[id] = e
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc070") if id != "hush" else Color("b08aff")
		lamp.omni_range = 10
		lamp.light_energy = 1.6
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 70
		add_child(lamp)
		e["lamp"] = lamp
		match id:
			"joss":
				var c := _thing("camel", 1.25)
				e["pull"] = _bones(c)
				e.bits = [c, _thing("wagon", 1.0)]
				_track(e, _route(ROUTES.joss), 3.0)
			"quill":
				var c := _thing("tortoise", 1.05)
				e["pull"] = _bones(c)
				e.bits = [c]
				var top: float = G.prop_aabb("tortoise").end.y
				for z in [["tent", Vector3(0, .50, -1.15), .62, PI], ["lantern", Vector3(-1.0, .44, .9), .62, .3], ["pots", Vector3(.95, .47, .55), .8, 1.0], ["crate", Vector3(1.15, .45, -.5), .6, .4]]:   # she lives up there
					var tn: Node3D = G.model(z[0])
					c.add_child(tn)
					tn.position = Vector3(z[1].x, z[1].y * top, z[1].z)
					tn.scale = Vector3.ONE * z[2]
					tn.rotation.y = z[3]
				_track(e, _route(ROUTES.quill), 4.0)
			"pomme":
				e.bits = [LOON.new()]
				add_child(e.bits[0])
				e["legs"] = []
				var pt := PORTS.map(func(z): return _room([G.world.spots[z[0]].x + z[1], G.world.spots[z[0]].z + z[2]]))
				for i in pt.size():
					var a: Vector3 = G.terrain.at(Vector3(pt[i][0], 0, pt[i][1]))
					var q: Array = pt[(i + 1) % pt.size()]
					var b: Vector3 = G.terrain.at(Vector3(q[0], 0, q[1]))
					var hi := 0.0
					for k in 60:
						var w := a.lerp(b, k / 59.0)
						hi = maxf(hi, G.terrain.h(w.x, w.z))
					e.legs.append([a, b, hi + 34.0])
			"hush":
				for z in [["rug", 1.4], ["pots", 1.0], ["lantern", .8]]:
					e.bits.append(_thing(z[0], z[1]))


## the way along the roads from one place to the next, and round again: [x, z, does it stop here]
func _route(l: Array) -> Array:
	var at_ := {}
	var to := {}
	for q in G.terrain.info.paths:
		for i in q.size():
			var k := Vector2i(roundi(q[i][0]), roundi(q[i][1]))
			at_[k] = Vector2(q[i][0], q[i][1])
			if not to.has(k):
				to[k] = []
			if i > 0:
				var j := Vector2i(roundi(q[i - 1][0]), roundi(q[i - 1][1]))
				to[k].append(j)
				to[j].append(k)
	for q in G.terrain.info.paths:      # a road that ends beside another one runs into it
		for e in [q[0], q[-1]]:
			var k := Vector2i(roundi(e[0]), roundi(e[1]))
			var mine := {}
			for v in q:
				mine[Vector2i(roundi(v[0]), roundi(v[1]))] = true
			var best = null
			for j in at_:
				if not mine.has(j) and at_[j].distance_to(at_[k]) < (at_[best].distance_to(at_[k]) if best != null else 110.0):
					best = j
			if best != null:
				to[k].append(best)
				to[best].append(k)
	for n in l:            # and through a town you get from any gate to any other
		var c: Array = G.terrain.info.pads[n]
		var gates := at_.keys().filter(func(k): return at_[k].distance_to(Vector2(c[0], c[1])) < c[2] + 14.0)
		for a in gates:
			for b in gates:
				if a != b:
					to[a].append(b)
	var ends := []
	for n in l:
		var p: Array = G.terrain.info.pads[n]
		var best: Vector2i = at_.keys()[0]
		for k in at_:
			if at_[k].distance_squared_to(Vector2(p[0], p[1])) < at_[best].distance_squared_to(Vector2(p[0], p[1])):
				best = k
		ends.append(best)
	var out := []
	for i in l.size():
		var a: Vector2i = ends[i]
		var b: Vector2i = ends[(i + 1) % l.size()]
		var cost := {b: 0.0}
		var next := {}
		var open := [b]
		while open.size() > 0:       # backwards from the goal, so that the way reads forwards
			var k: Vector2i = open[0]
			for q in open:
				if cost[q] < cost[k]:
					k = q
			open.erase(k)
			if k == a:
				break
			for q in to[k]:
				var c: float = cost[k] + at_[k].distance_to(at_[q])
				if c < cost.get(q, 1e9):
					cost[q] = c
					next[q] = k
					if not q in open:
						open.append(q)
		if not cost.has(a):
			continue
		var pad: Array = G.terrain.info.pads[l[(i + 1) % l.size()]]
		var mid := Vector2(pad[0], pad[1])
		var stop: float = pad[2] + 5.0
		var k := a
		var was := at_[k] as Vector2
		var stood := false
		while next.has(k):
			k = next[k]
			var v: Vector2 = at_[k]
			if not stood and v.distance_to(mid) < stop and was.distance_to(mid) >= stop:
				var u := (was.distance_to(mid) - stop) / maxf(.1, was.distance_to(mid) - v.distance_to(mid))
				var s := was.lerp(v, u)
				out.append([s.x, s.y, 1])
				stood = true
			out.append([v.x, v.y, 0])
			was = v
		if not stood:
			out[-1][2] = 1
	return out


## a timetable: [when it starts, when it ends, from, to], waiting included
func _track(e: Dictionary, r: Array, days: float) -> void:
	r = r.map(func(q): return q if q[2] == 0 else _room(q))
	var walk := 0.0
	var stops := 0
	for i in r.size():
		var z: Array = r[(i + 1) % r.size()]
		walk += Vector2(r[i][0], r[i][1]).distance_to(Vector2(z[0], z[1]))
		stops += r[i][2]
	var total := days * 720.0
	var spd := 3.0 if e.id == "joss" else 2.1
	var rest := (total - walk / spd) / stops
	if rest < 90:
		rest = 90.0
		spd = walk / (total - rest * stops)
	var t := 0.0
	var tt := []
	for i in r.size():
		var z: Array = r[(i + 1) % r.size()]
		var a := Vector2(r[i][0], r[i][1])
		var b := Vector2(z[0], z[1])
		if r[i][2] == 1:
			tt.append([t, t + rest, a, a])
			t += rest
		var w := a.distance_to(b) / spd
		tt.append([t, t + w, a, b])
		t += w
	e["tt"] = tt
	e["loop"] = t
	e["spd"] = spd


## a parking place that is not inside anything
func _room(q: Array) -> Array:
	var c: Vector3 = G.terrain.at(Vector3(q[0], 0, q[1]))
	var p := c
	for k in 40:
		p = G.terrain.at(c + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * k * .5)
		if p.y > .6 and G.world.push_out(p, 2.6).distance_to(p) < .1 and G.terrain.normal(p.x, p.z).y > .9:
			break
	return [p.x, p.z, 1]


## where a cart is after t seconds: [place, is it standing]
func _along(e: Dictionary, t: float) -> Array:
	t = fposmod(t, e.loop)
	for q in e.tt:
		if t <= q[1]:
			if q[2] == q[3]:
				return [q[2], true]
			return [q[2].lerp(q[3], (t - q[0]) / (q[1] - q[0])), false]
	return [e.tt[0][2], true]


## this many metres behind the front of the train, not counting time spent standing about
func _behind(e: Dictionary, t: float, back: float) -> Vector2:
	var at_: Vector2 = _along(e, t)[0]
	var s := t
	for i in 40:
		s -= .5
		var q: Array = _along(e, s)
		if q[1]:   # it was parked here: the rest of the train stands in line
			var u := fposmod(s, e.loop)
			for z in e.tt:
				if u <= z[1]:
					s -= u - z[0] + .01
					break
			continue
		var l: float = at_.distance_to(q[0])
		if l >= back:
			return at_.lerp(q[0], back / l)
		back -= l
		at_ = q[0]
	return at_


## ground, or the bridge over it
func _road(p: Vector2) -> Vector3:
	var h: float = G.terrain.h(p.x, p.y)
	if h < 1.6:
		var rq := PhysicsRayQueryParameters3D.create(Vector3(p.x, h + 16, p.y), Vector3(p.x, h, p.y), 1)
		var hit := get_viewport().world_3d.direct_space_state.intersect_ray(rq)
		if not hit.is_empty():
			return hit.position
		var w: float = G.terrain.pond(p.x, p.y)      # over water they keep their feet dry; down a dry hole they go to the bottom of it
		if w > h - .2:
			h = w + .2
	return Vector3(p.x, h, p.y)


func _put(e: Dictionary, n: Node3D, back: float, tilt: bool, dt: float) -> void:
	var a := _behind(e, e.t, back)
	var b := _behind(e, e.t, back + 1.6)
	var p := _road(a)
	n.global_position = n.global_position.lerp(p, 1.0 if n.global_position.distance_to(p) > 6 else minf(1, dt * 9))
	var l := a.distance_to(b)
	if l > .3:
		var q := _road(b)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(a.x - b.x, a.y - b.y), minf(1, dt * 5))
		n.rotation.x = lerpf(n.rotation.x, -atan2(p.y - q.y, l) if tilt else 0.0, minf(1, dt * 5))


func _walkers(dt: float) -> void:
	var P: Vector3 = G.player.global_position
	for id in ["joss", "quill"]:
		var e: Dictionary = sellers[id]
		var goal := moment() * 720.0
		var near: bool = e.fig.visible and e.fig.global_position.distance_to(P) < 7.0
		if e.t < 0 or absf(goal - e.t) > 90.0:
			e.t = goal
		elif not near:   # they stop for customers, and hurry after
			e.t = move_toward(e.t, goal, dt * (1.0 if absf(goal - e.t) < .5 else 1.7))
		var head: Array = _along(e, e.t)
		var on: bool = Vector2(P.x, P.z).distance_to(head[0]) < 330
		for n in [e.fig, e.lamp] + e.bits:
			n.visible = on
		if not on:        # out of sight they are still on their way, just without the walking
			if Vector2(e.fig.global_position.x, e.fig.global_position.z).distance_to(head[0]) > 8.0:
				e.fig.global_position = G.terrain.at(Vector3(head[0].x, 0, head[0].y))
			continue
		var moving: bool = not head[1] and not near
		e.go = lerpf(e.go, 1.0 if moving else 0.0, minf(1, dt * 4))
		for i in e.bits.size():
			_put(e, e.bits[i], [[3.6, 8.2], [6.0]][0 if id == "joss" else 1][i], true, dt)
		var cart: Node3D = e.bits[-1]
		var wk: float = e.go
		if head[1]:   # standing: beside the goods, looking at whoever comes
			var s := cart.global_position + cart.global_basis.x.normalized() * (2.6 if id == "joss" else 4.4)
			s = _road(Vector2(s.x, s.z))
			var gap_: float = e.fig.global_position.distance_to(s)
			e.fig.global_position = s if gap_ > 14 else e.fig.global_position.move_toward(s, dt * 2.0)
			wk = 1.0 if gap_ > .1 and gap_ < 14 else 0.0
			_face(e, s + (s - e.fig.global_position) * 3.0 if wk > 0 else P, cart.rotation.y + PI / 2, dt)
		else:
			_put(e, e.fig, 0.0, false, dt)
			if near:
				_face(e, P, e.fig.rotation.y, dt)
		e.lamp.global_position = e.fig.global_position + Vector3(0, 2.4, 0)
		e.wk = wk
		_plod(e.pull, e.go, 4.2 if id == "joss" else 2.4)


func _face(e: Dictionary, P: Vector3, rest: float, dt: float) -> void:
	var d: Vector3 = P - e.fig.global_position
	e.fig.rotation.y = lerp_angle(e.fig.rotation.y, atan2(d.x, d.z) if d.length() < 12 else rest, minf(1, dt * 4))


func _stride(o: Dictionary, go: float, rate: float) -> void:
	var t: float = G.now
	var p := t * rate
	_b(o, "legL", sin(p) * .7 * go); _b(o, "legR", -sin(p) * .7 * go); _b(o, "shinL", maxf(0, -cos(p)) * .9 * go); _b(o, "shinR", maxf(0, cos(p)) * .9 * go)
	_b(o, "armL", -sin(p) * .6 * go - .1, 0, .12); _b(o, "foreL", -.4); _b(o, "armR", sin(p) * .5 * go - .2 - .3 * maxf(0, sin(t * .7)) * (1 - go), 0, -.15); _b(o, "foreR", -.6)
	_b(o, "chest", go * .08 + sin(t * 1.8) * .02); _b(o, "head", sin(t * .7) * .06, sin(t * .5) * .25); _b(o, "cape1", go * .25 + sin(t * 3) * .05); _b(o, "cape2", go * .2 + sin(t * 3 - .6) * .07); _b(o, "hat2", sin(t * 2) * .04); _b(o, "hat3", sin(t * 2 - .8) * .10)


func _plod(o: Dictionary, go: float, rate: float) -> void:
	var p: float = G.now * rate
	for s in [["L", 0.0], ["R", PI]]:
		_b(o, "legF" + s[0], sin(p + s[1]) * .40 * go); _b(o, "shinF" + s[0], maxf(0, -cos(p + s[1])) * .7 * go)
		_b(o, "legB" + s[0], sin(p + s[1] + PI * .5) * .40 * go); _b(o, "shinB" + s[0], -maxf(0, cos(p + s[1] + PI * .5)) * .5 * go)
	_b(o, "neck", .06 + sin(p * 2) * .05 * go + sin(G.now * .5) * .08); _b(o, "head", sin(G.now * .6) * .08, sin(G.now * .35) * .25); _b(o, "tail", 0, sin(G.now * 2.0) * .3)


## two hops a day, and a good long rest before each
func person(id: String) -> Array:
	return SELLER[id] if SELLER.has(id) else CREW[id]


## balloons that stand about: sites.gd and lands.gd say where
func _yards() -> void:
	for q in G.world.yards:
		var n := LOON.new()
		add_child(n)
		var p: Vector3 = G.terrain.at(q[0])
		loons.append({"n": n, "id": CREW.keys()[loons.size() % CREW.size()], "home": p, "ry": q[1], "at": p, "who": 0, "hp": 220.0, "idle": 0.0, "back": 0.0, "word": 0.0})


func at_loon(p: Vector3) -> int:
	for i in loons.size():
		var e: Dictionary = loons[i]
		if e.who == 0 and e.n.visible and Vector2(p.x - e.at.x, p.z - e.at.z).length() < 3.1 and absf(p.y - e.at.y - .5) < 2.6:
			return i
	return -1


func board(i: int) -> void:
	var e: Dictionary = loons[i]
	var P = G.player
	riding = i
	popped = false
	P.global_position = e.at + Vector3(0, .25, 0)
	P.vel = Vector3.ZERO
	P.steed.call_up("balloon", 90000)
	_loon([i, G.net.me, e.at, false])
	G.net.tell("saga", ["loon", i, G.net.me, e.at, false])
	if e.at.distance_to(e.home) < 5.0 and men.has(e.id) and is_instance_valid(men[e.id]):
		men[e.id].say(CREW[e.id][4].pick_random(), 5.0)


func _loon(a: Array) -> void:
	var e: Dictionary = loons[int(a[0])]
	e.who = int(a[1])
	e.at = a[2]
	e.idle = 0.0
	if a[3]:
		e.back = G.now + 200.0


## you got out, or it was shot from under you
func loon_left(p: Vector3) -> void:
	if riding < 0:
		return
	var q := [riding, 0, p, popped]
	riding = -1
	popped = false
	_loon(q)
	G.net.tell("saga", ["loon"] + q)


func loon_pop(p: Vector3) -> void:
	G.world.scatter("p_beam", p + Vector3(0, 1, 0), 14, 6.0, Vector3.ZERO, 1.0)
	G.world.scatter("p_twall", p + Vector3(0, 9, 0), 9, 9.0, Vector3.ZERO, 1.1, Color(1.2, .45, .35))
	G.fx.puffs(p + Vector3(0, 10, 0), 4.0, "fire", 14, 1.0, Color("ffd8b0"))
	Sfx.at("pop", p + Vector3(0, 9, 0), 10, .4)


func _loons(dt: float) -> void:
	var P = G.player
	for i in loons.size():
		var e: Dictionary = loons[i]
		var n = e.n
		var home: bool = Vector2(e.at.x - e.home.x, e.at.z - e.home.z).length() < 4.0
		if e.who == G.net.me and riding == i:      # say so now and then: somebody may have come in late
			e.word -= dt
			if e.word < 0:
				e.word = 4.0
				G.net.tell("saga", ["loon", i, e.who, P.global_position, false])
		elif e.who != 0 and not G.net.pals.has(e.who):
			e.who = 0
			e.at = e.home
			home = true
		if e.back > 0 and G.now > e.back:
			e.back = 0.0
			e.hp = 220.0
			e.at = e.home
			home = true
		n.visible = e.who == 0 and e.back <= 0 and e.at.distance_to(P.global_position) < 900.0
		if e.who == 0 and e.back <= 0:
			var g: float = maxf(G.terrain.walk(e.at.x, e.at.z, e.at.y + 1.0), G.terrain.built(e.at, -.35, 2.0)) if home or e.at.distance_to(P.global_position) < 400 else e.at.y
			g = maxf(g, G.terrain.pond(e.at.x, e.at.z, e.at.y + 1.0) - .1) + .22
			e.at.y = move_toward(e.at.y, g, dt * (5.0 if e.at.y > g + 1.0 else 1.2)) if e.at.y > g else g
			if not home:
				e.idle = e.idle + dt if G.net.gap(e.at) > 45 else 0.0
				if e.idle > 60.0:
					e.at = e.home
			var a: float = G.now * .5 + i
			n.up = clampf(sin(G.now * .37 + i * 2.0) * 4.0 - 2.6, 0, 1)
			n.to(Transform3D(Basis.from_euler(Vector3(sin(a) * .012, e.ry, cos(a * .8) * .012)), e.at + Vector3(0, sin(a * 1.3) * .03, 0)), dt, n.visible)
		else:
			n.deck.shut(false)
		if men.has(e.id) and is_instance_valid(men[e.id]):
			var in_: bool = home and e.who == 0 and e.back <= 0
			var s: Vector3 = n.place(0) if in_ else G.terrain.at(e.home + Basis(Vector3.UP, e.ry) * Vector3(2.9, 0, .6))
			var d: Vector3 = P.global_position - s
			men[e.id].due(s, atan2(d.x, d.z) if d.length() < 12 else e.ry, true, in_, 0.0)


func _physics_process(dt: float) -> void:
	if G.player == null or not G.main.playing or G.main.stopped():
		return
	var want := moment() * 720.0
	clk = want if absf(want - clk) > 4.0 else lerpf(clk + dt * G.ts, want, minf(1, dt * .8))
	_flyer(dt)
	_loons(dt)


func _flyer(dt: float) -> void:
	var P: Vector3 = G.player.global_position
	var e: Dictionary = sellers.pomme
	var m := clk / 360.0
	var i := posmod(int(floor(m)), PORTS.size())
	var u := clampf((m - floorf(m) - .45) / .55, 0, 1)
	var L: Array = e.legs[i]
	var p: Vector3 = L[0].lerp(L[1], smoothstep(.06, .94, u))
	var up_ := smoothstep(0.0, .22, u) * smoothstep(1.0, .78, u)
	var y0: float = minf(L[0].y, maxf(G.terrain.h(L[0].x, L[0].z), G.terrain.pond(L[0].x, L[0].z)))      # somebody may have dug there
	var y1: float = minf(L[1].y, maxf(G.terrain.h(L[1].x, L[1].z), G.terrain.pond(L[1].x, L[1].z)))
	p.y = lerpf(lerpf(y0, y1, u), L[2], up_)
	var b: Node3D = e.bits[0]
	var t: float = G.now
	b.visible = Vector2(p.x - P.x, p.z - P.z).length() < 1800
	e.down = up_ < .01
	b.up = clampf(up_ * 3.0, 0, 1) * (1.0 - up_ * .5)
	b.to(Transform3D(Basis.from_euler(Vector3(sin(t * .5) * .03 * (.2 + up_), .4, cos(t * .43) * .03 * (.2 + up_))), p + Vector3(sin(t * .4) * 1.2, sin(t * .7) * .8, cos(t * .33) * 1.2) * up_ + Vector3(0, .25, 0)), dt, b.visible and e.cart > 0 and men.has("pomme"))
	e.fig.visible = b.visible and p.distance_to(P) < 900
	e.lamp.visible = e.fig.visible
	var s: Vector3 = b.place(0)
	if e.down:
		s = G.terrain.at(b.global_position + Vector3(2.9, 0, .8))
	e.fig.global_position = s
	if not e.down and men.has("pomme") and is_instance_valid(men.pomme) and not men.pomme.dead:
		men.pomme.anchor = s
	_face(e, P, 1.2, dt)
	e.lamp.global_position = b.global_position + Vector3(0, 4.2, 0)


## only after dark, somewhere different every night
func _hush(dt: float) -> void:
	var e: Dictionary = sellers.hush
	var q: Array = HAUNTS[posmod(int(moment() + .4) * 7 + 2, HAUNTS.size())]
	var p: Vector3 = G.terrain.at(G.world.spots[q[0]] + q[1])
	var on: bool = G.main.is_night() and G.main.playing
	if on != e.on:
		e.on = on
		if p.distance_to(G.player.global_position) < 150:
			G.fx.puffs(p + Vector3(0, 1, 0), 1.6, "shadow", 14, 1.4, Color("4a3a7a"))
			Sfx.at("shadow", p, -6, .8)
	for n in [e.fig, e.lamp] + e.bits:
		n.visible = on
	if not on:
		return
	e.bits[0].global_position = p + Vector3(0, .03, 0)
	e.bits[1].global_position = G.terrain.at(p + Vector3(1.5, 0, -.6))
	e.bits[2].global_position = G.terrain.at(p + Vector3(-1.6, 0, -.8))
	e.fig.global_position = G.terrain.at(p + Vector3(0, 0, -1.5)) + Vector3(0, .12 + sin(G.now * 1.3) * .08, 0)
	e.lamp.global_position = p + Vector3(-1.6, 1.8, -.8)
	_face(e, G.player.global_position, 0.0, dt)


## whoever is selling within reach
func seller(p: Vector3):
	for id in sellers:
		var e: Dictionary = sellers[id]
		if here(id) and e.fig.visible and e.down and men[id].global_position.distance_to(p) < 4.2:
			return id
	return null


func here(id: String) -> bool:
	return men.has(id) and is_instance_valid(men[id]) and not men[id].dead and men[id].visible


func where(id: String) -> Vector3:
	return men[id].global_position if men.has(id) and is_instance_valid(men[id]) else sellers[id].fig.global_position if sellers.has(id) else G.world.stand.p if id == "mog" else _crew_at(id)


## a merchant steps into the world
func hire(id: String) -> void:
	var c: Node3D = G.main.spawn("trader", _post(id), {"team": 1})
	c.dress(id)
	men[id] = c


func _crew_at(id: String):
	for e in loons:
		if e.id == id:
			return e.home
	return null


## behind the table, or wherever the timetable says
func _post(id: String) -> Vector3:
	if id == "mog":
		var s: Dictionary = G.world.stand
		return G.terrain.at(s.p + Basis(Vector3.UP, s.ry) * Vector3(0, 0, -1.05))
	return sellers[id].fig.global_position if sellers.has(id) else _crew_at(id)


func _people() -> void:
	for id in men.keys():
		if not is_instance_valid(men[id]) or men[id].dead:
			men.erase(id)
	var P: Vector3 = G.player.global_position
	if men.has("mog"):
		var at_ := _post("mog")
		var d: Vector3 = P - at_
		men.mog.due(at_, atan2(d.x, d.z) if d.length() < 9 else G.world.stand.ry, true, false, 0.0)
	for id in sellers:
		var e: Dictionary = sellers[id]
		if men.has(id):
			men[id].due(e.fig.global_position, e.fig.rotation.y, e.fig.visible or id != "hush", id == "pomme" and not e.down, e.wk)
			if e.cart <= 0 and id in ["joss", "pomme"]:
				e.bits[-1].visible = false
		else:      # nobody to lead the camel
			e.lamp.visible = false
			for n in e.bits:
				n.visible = false


## the wagon and the balloon can be hit, too
func knock_cart(p: Vector3, r: float, dmg: float) -> void:
	for id in ["joss", "pomme"]:
		var e: Dictionary = sellers[id]
		var n: Node3D = e.bits[-1]
		if not n.visible or e.cart <= 0 or id == "pomme" and not e.down:
			continue
		if (n.global_position + Vector3(0, 1.4, 0)).distance_to(p) < r + 2.0:
			e.cart -= dmg
			if e.cart <= 0:
				n.visible = false
				var c: Vector3 = n.global_position + Vector3(0, 1, 0)
				G.world.scatter("p_beam", c, 14, 6.0, (c - p).normalized() * 5.0, 1.4)
				G.world.scatter("p_twall", c + Vector3(0, 1, 0), 4, 5.0, (c - p).normalized() * 5.0, .8, Color(.9, .5, 1.1) if id == "joss" else Color(1.1, .7, .4))
				G.fx.dust(c, 2.6)
				Sfx.at("rubble", c, 3, 1.2)
	for e in loons:
		if e.who == 0 and e.n.visible and (Geometry3D.get_closest_point_to_segment(p, e.at + Vector3(0, 1, 0), e.at + Vector3(0, 13, 0)).distance_to(p) < r + 2.5):
			e.hp -= dmg
			if e.hp <= 0:
				e.back = G.now + 200.0
				loon_pop(e.at)


# ------------------------------------------------------------ the sky has people in it too
func _skies() -> void:
	for w in WHALE.WAY:      # over the highest hill it will ever meet
		var y := 195.0
		for k in 260:
			var q := Vector2(w[0].x + sin(k * 97.0 * w[2].x) * w[1].x, w[0].y + sin(k * 131.0 * w[2].y + 1.0) * w[1].y)
			y = maxf(y, G.terrain.h(q.x, q.y) + 62.0)
		high.append(y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var pts := [[Vector3(0, 0, .5), 0.0], [Vector3(0, 0, -.45), 0.0], [Vector3(.8 * s, 0, .32), .5], [Vector3(.8 * s, 0, -.22), .5], [Vector3(1.7 * s, 0, -.30), 1.0]]
		for tr in [[0, 1, 2], [2, 1, 3], [2, 3, 4]]:
			for k in tr:
				st.set_uv(Vector2(pts[k][1], 0))
				st.add_vertex(pts[k][0])
	var m := st.commit()
	m.surface_set_material(0, G.shader_mat("flock"))
	for i in 7:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = m
		mm.instance_count = 9 + i % 3 * 4
		for k in mm.instance_count:
			var side := (1 if k % 2 == 0 else -1) * ((k + 1) / 2)
			mm.set_instance_transform(k, Transform3D(Basis(), Vector3(side * 2.6 + G.to(.5), G.to(.7), -absf(side) * 2.2 + G.to(.6))))
			mm.set_instance_custom_data(k, Color(randf(), randf(), 0, 0))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 20
		add_child(n)
		flocks.append([n, randf() * TAU, randf_range(60, 150), randf_range(9, 13), 60.0])


## the whales are real (whale.gd). The host sends them out; one that was brought down is replaced the day after
func _pod() -> void:
	for i in WHALE.WAY.size():
		if is_instance_valid(pod.get(i)) and not pod[i].is_queued_for_deletion() or int(again.get("whale%d" % i, -1)) > G.day:
			continue
		if i == 4 and int(again.get("whale3", -1)) > G.day and not pod.has(4):
			continue
		pod[i] = G.main.spawn("whale", WHALE.spot(i, clk, high[i]), {"team": 2, "prop": [i], "scale": WHALE.WAY[i][4]})
	whale = pod[0] if is_instance_valid(pod.get(0)) else null


func whale_down(i: int) -> void:
	again["whale%d" % i] = G.day + 1
	pod.erase(i)


func _sky_life(dt: float) -> void:
	var c: Vector3 = G.player.cam.global_position
	for i in flocks.size():
		var f: Array = flocks[i]
		var turn := 1.0 if i % 2 == 0 else -1.0
		var a: float = f[1] + G.now * f[3] / f[2] * turn
		var o := Vector3(snappedf(c.x, 400.0) + sin(i * 2.4) * 230.0 + cos(a) * f[2], 0, snappedf(c.z, 400.0) + cos(i * 2.4) * 230.0 + sin(a) * f[2] * .7)
		var h: float = maxf(G.terrain.h(clampf(o.x, -4090, 4090), clampf(o.z, -4090, 8180)), 0) + 34.0 + i * 5.0
		f[4] = h if absf(f[4] - h) > 90 else lerpf(f[4], h, minf(1, dt * .6))
		o.y = f[4]
		var dir := Vector3(-sin(a) * f[2], 0, cos(a) * f[2] * .7) * turn
		f[0].global_position = o
		f[0].rotation = Vector3(0, atan2(dir.x, dir.z), 0)
		f[0].visible = not (G.main.is_night() and i % 3 != 0)


func _process(dt: float) -> void:
	if G.player == null or G.main.stopped():
		return
	_walkers(dt)
	_hush(dt)
	_people()
	_sky_life(dt)
	gate_k = move_toward(gate_k, gate_goal, dt * .45)
	gate.visible = gate_k > .01
	gate.scale = Vector3(maxf(.02, smoothstep(.2, 1.0, gate_k)), maxf(.02, smoothstep(0, .35, gate_k)), 1)
	if gate_goal > 0 and G.player.global_position.distance_to(door_at()) < 160:
		G.main.sky.starry(1.5)
