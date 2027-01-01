extends Node
## Everybody without a story of their own: who lives in which town, what they do all day, where they sleep, and what happens to people who hurt them.
const LOOK := preload("res://scripts/look.gd")
const D := preload("res://scripts/data.gd")
## town -> [how far it reaches, villagers, farmers, fishers, wizards, guards]
const TOWN := {
	"village": [44, 6, 4, 0, 1, 1], "capital": [98, 24, 4, 0, 5, 14], "harbour": [40, 4, 0, 5, 1, 3],
	"amberfield": [32, 5, 3, 0, 1, 1], "mossbeck": [30, 5, 1, 0, 1, 1], "frosthollow": [30, 5, 1, 0, 1, 1], "oasis": [34, 6, 1, 0, 1, 2],
	"saltmarrow": [34, 4, 0, 5, 1, 0], "windwhistle": [32, 6, 2, 0, 2, 1],
	"highward": [96, 20, 0, 1, 4, 8], "ward_n1": [66, 9, 0, 1, 1, 4], "ward_e1": [66, 8, 0, 1, 1, 4], "ward_w1": [66, 8, 0, 1, 1, 4], "ward_n2": [66, 8, 0, 1, 0, 2], "ward_e2": [66, 8, 0, 1, 1, 2], "ward_s2": [66, 8, 0, 1, 0, 4], "ward_w2": [66, 8, 0, 1, 1, 2],
	"ward_n3": [46, 6, 0, 0, 1, 2], "ward_e3": [46, 6, 0, 0, 1, 2], "ward_s3": [46, 6, 0, 0, 1, 2], "ward_w3": [46, 6, 0, 0, 1, 2], "wardport": [56, 4, 0, 4, 0, 1], "woodcamp": [22, 3, 0, 0, 0, 0],
	"ward_farm1": [34, 1, 3, 0, 0, 0], "ward_farm2": [36, 1, 3, 0, 0, 0], "ward_farm3": [40, 1, 4, 0, 0, 0], "ward_farm4": [34, 1, 3, 0, 0, 0], "ward_farm5": [36, 1, 3, 0, 0, 0], "ward_farm6": [40, 1, 4, 0, 0, 0], "ward_farm7": [34, 1, 3, 0, 0, 0], "ward_farm8": [36, 1, 3, 0, 0, 0],
	"docks": [26, 1, 0, 3, 0, 0], "stilts": [26, 3, 0, 2, 0, 0], "igloos": [26, 3, 0, 1, 1, 0], "tribe": [24, 4, 1, 0, 1, 0], "bazaar": [24, 4, 0, 0, 1, 1], "stable": [22, 1, 2, 0, 0, 0], "shellcove": [22, 2, 0, 2, 0, 0],
	"inn_west": [18, 2, 0, 0, 0, 0], "inn_south": [18, 2, 0, 0, 0, 0], "inn_north": [18, 2, 0, 0, 0, 0], "inn_east": [18, 2, 0, 0, 0, 0], "inn_dune": [18, 2, 0, 0, 0, 0]}
const COLD := ["windwhistle", "frosthollow", "igloos", "inn_north"]
const HOT := ["oasis", "bazaar", "inn_dune"]
const JOBS := ["villager", "farmer", "fisher", "wizard", "guard"]
const FIRST := ["Ada", "Bertil", "Cleo", "Dunstan", "Edda", "Florian", "Greta", "Hamish", "Ines", "Jonas", "Kaya", "Lorne", "Mina", "Ned", "Olive", "Perrin", "Quilla", "Rowan", "Sorrel", "Tomas", "Una", "Viggo", "Willa", "Yann", "Zora", "Alder", "Brisa", "Corin", "Dalia", "Emric", "Fern", "Gilda", "Hollis", "Ilse", "Juniper", "Kasper", "Linnea", "Magnus", "Nora", "Otto"]
const LAST := ["Appleby", "Birchwood", "Coldwell", "Drake", "Elmsley", "Fairweather", "Greaves", "Hopkirk", "Inkpen", "Jessop", "Kettle", "Larkin", "Merriweather", "Nettles", "Oakes", "Pickering", "Quince", "Rushmore", "Stubbs", "Thatcher", "Underhill", "Vickers", "Whitlock", "Yarrow"]
const LINES := {
	"villager": ["Lovely weather for not being on fire.", "Did you hear a bang last night? Was that you?", "My neighbour's cat can open doors now.", "The bread's good today. The bread's always good.", "If you're brewing, stand downwind of my washing.", "I had a dream about soup. It had opinions.", "You've got a leaf in your hair. No, other side.", "One day I'll see the sea. Or the other sea.", "I'm on my way to somewhere. I'll remember where.", "Wizards. Always in the middle of the road."],
	"farmer": ["Up before the sun. The sun's getting lazy.", "Mind the rows!", "Rain would be nice. A little. Not wizard rain.", "The scarecrow moved again. I didn't move it.", "Good soil, this. Tastes right.", "If you see a crow, tell it I know its name."],
	"fisher": ["Shh. They can hear you think.", "Caught a boot. Threw it back. It was too small.", "Best spot in the land, this. Don't tell anybody.", "The big one's down there. We nod at each other.", "It's not about the fish. It's a bit about the fish.", "Storms bring them up. Storms bring everything up."],
	"wizard": ["Hold still, I'm counting your aura.", "I only do small spells before lunch.", "Have you tried stirring it the other way?", "I once turned a frog into a slightly better frog.", "Theory's all very well until your eyebrows go.", "Do you smell burnt honey? No? Good. Good."],
	"guard": ["Move along. Or don't. It's a nice spot.", "No explosions inside the walls, please.", "Quiet watch. I like a quiet watch.", "I've got my eye on you. It's a friendly eye.", "Lost? The square's towards the noise.", "Hurt anybody in this town and we'll have words. Pointy words."]}
const NIGHT := ["You're out late.", "Mind how you go, it's dark.", "I should be in bed. So should you.", "Everything's louder at night, isn't it?"]
const WET := ["This is going to ruin my hat.", "Inside, inside, inside!", "You'll catch something standing out in that."]
const AFRAID := ["Help! Guards!", "Stay away from me!", "Somebody do something!", "Not the face!", "Run!"]
const WARN := ["Hey! Watch where you point that!", "Careful! There are people here!", "Oi! Do that again and we'll have words.", "That had better have been an accident."]
const LAST_WORD := ["Last warning. Put it away!", "Once more and you'll regret it!", "I mean it. One more and we fight!"]
const CROSS := ["You there! Stop that!", "That's enough out of you!", "Drop the staff!", "Nobody hurts our people!", "You picked the wrong town!"]
var towns := {}           # what has been worked out about each: ways through it, who lives there
var on := {}              # id -> creature
var dead := {}            # id -> the day they are back
var wait := {}            # id -> not before
var taken := {}           # gate -> whose guards stand there
var wrong := {}           # player -> how many attacks on people lately, when the last one was, and which
var tick_t := 0.0
var cooked := {}
var cook_t: Thread
var cook_l := []


func reset() -> void:
	on.clear()
	dead.clear()
	wait.clear()
	taken.clear()
	wrong.clear()
	towns.clear()
	if G.net.client or G.test and not G.folk_on:
		return
	for n in TOWN:
		if G.world.spots.has(n):
			towns[n] = {"c": G.world.city if n == "capital" else G.world.spots[n], "r": float(TOWN[n][0]), "who": [], "star": null, "pts": [], "todo": []}


func _exit_tree() -> void:
	if cook_t:
		cook_t.wait_to_finish()


# ------------------------------------------------------------ what they look like
## the same person on every computer: everything comes out of the name on their paper
func who(id: String) -> Dictionary:
	var w := id.split("/")
	var rng := RandomNumberGenerator.new()
	rng.seed = id.md5_text().left(12).hex_to_int()
	var town: String = w[0]
	var job: String = w[1]
	var cold := town in COLD
	var hot := town in HOT
	var pick := func(l: Array): return l[rng.randi() % l.size()]
	var l := {"v": 2, "race": 0 if rng.randf() < .82 else pick.call([4, 9, 10, 11]), "tall": rng.randf_range(.92, 1.08), "wide": rng.randf_range(.94, 1.08), "neck": 1, "cape": 1, "hat": 5, "held": 8,
		"hair": pick.call([0, 3, 9, 12, 13, 14, 7, 1]), "hairc": pick.call(["1c1820", "3a2a28", "6a4028", "b06a38", "e06a2c", "f2d070", "a8b0c8", "f4f2f8"]), "eyes": pick.call([0, 0, 7, 2, 6]), "eye": pick.call(["2fa39a", "4a7ae0", "7a4a2a", "5aa04a", "2a1a18"]),
		"mouth": pick.call([0, 0, 1, 2, 7]), "brows": pick.call([0, 1, 2]), "beard": pick.call([0, 0, 0, 0, 1, 2, 4])}
	if l.race == 0:
		l["skin"] = pick.call(["ffe0c4", "f6c9a0", "e8a878", "c88458", "96603e", "6a4230"])
	if l.hair in [12, 13, 14, 1]:
		l.beard = 0
	var dull := ["7a8a5a", "8a5a3a", "5a7a8a", "a8584a", "c8a868", "6a5a7a", "4a6a5a", "b88848", "8a8a94"]
	match job:
		"villager":
			l.merge([{"top": 11, "pants": 7, "shoes": 0}, {"top": 8, "pants": 7, "belt": 1, "shoes": 0}, {"top": 17, "pants": 5, "shoes": 4}, {"top": 9 if cold else 4, "pants": 2 if not cold else 7, "shoes": 1 if hot else 4}][rng.randi() % 4], true)
			l.merge({"topc": pick.call(dull), "topc2": pick.call(["f4f0ea", "e8d8b0", "5a4030"]), "pantsc": pick.call(["5a4a3a", "3a4a5a", "6a5a48", "4a3a4a"]), "shoesc": "5a3a28", "shoesc2": "7a4a2a", "beltc": "4a3024"}, true)
			if hot:
				l.merge({"hat": pick.call([17, 17, 5]), "hatc": pick.call(["f4f0ea", "4aa8a0", "e0a83a"]), "hatc2": "c8a03a"}, true)
			elif cold:
				l.merge({"hat": 16, "hatc": pick.call(["b8384a", "3a6a9a", "e8a83a", "5a8a5a"]), "hatc2": "f4f0ea", "neck": 0, "neckc": pick.call(["b8384a", "e8d8b0", "3a6a9a"]), "gloves": 2, "glovesc": "6a4a34", "cape": pick.call([1, 6, 3]), "capec": pick.call(["6a4a3a", "4a5a7a", "7a5a48"]), "capec2": "f4f0ea"}, true)
			elif rng.randf() < .4:
				l.merge({"hat": pick.call([4, 13, 15, 10]), "hatc": pick.call(["c8a868", "8a4a3a", "4a6a8a"])}, true)
		"farmer":
			l.merge({"hat": 16 if cold else 4, "hatc": "d8b45a" if not cold else "7a8a5a", "hatc2": pick.call(["a83a3a", "3a6a4a"]), "top": 11 if rng.randf() < .5 else 8, "topc": pick.call(["4a6a8a", "8a5a3a", "5a7a4a"]), "topc2": "e8dcc0", "pants": 7, "pantsc": pick.call(["5a6a8a", "6a5038"]), "shoes": 3, "shoesc": "4a3428", "shoesc2": "3a2820", "gloves": 3, "glovesc": "a88a5a", "belt": 7, "beltc": "a88a5a"}, true)
		"fisher":
			l.merge({"hat": pick.call([20, 13, 16]) if not cold else 16, "hatc": pick.call(["d8b878", "3a5a7a", "b8483a"]), "top": pick.call([10, 6, 22]), "topc": pick.call(["e8b03a", "3a6a8a", "f4f0ea"]), "topc2": "2a4a6a", "pants": 7 if cold else 3, "pantsc": "3a4a5a", "pantsc2": "3a4a5a", "shoes": 3 if cold else pick.call([1, 5]), "shoesc": "4a4038", "belt": 5, "beltc": "6a4a34"}, true)
		"wizard":
			l.merge({"hat": pick.call([0, 1, 8]), "top": pick.call([0, 0, 13]), "cape": 0, "held": 0, "beard": 2 if rng.randf() < .4 and l.hair in [0, 3, 7, 9] else 0, "shoes": 0, "belt": 1}, true)
			var c: String = pick.call(["2f5a8a", "6a3a86", "8a2f3a", "2f7a5a", "3a3448", "a8642a"])
			l.merge({"topc": c, "topc2": "f2c14e", "hatc": c, "hatc2": "f2c14e", "capec": c, "capec2": "f2c14e"}, true)
		"guard":
			var c: String = {"capital": "2a4ab0", "harbour": "2a4ab0", "oasis": "2f8f8a", "bazaar": "2f8f8a", "windwhistle": "6a7ab8", "frosthollow": "6a7ab8"}.get(town, "a8483a")
			l.merge({"hat": 12 if rng.randf() < .6 else 11, "hatc": "b8c0d0", "hatc2": "e8dcc0" if rng.randf() < .5 else "f2c14e", "top": 7, "topc": c, "topc2": c, "armour": 3, "armourc": "c8d0e0", "armourc2": c, "pants": 7, "pantsc": "3a3a4a", "guard": 2, "guardc": "a8b0c0", "gloves": 4, "glovesc": "b8c0d0", "glovesc2": c, "shoes": 6, "shoesc": "b8c0d0", "shoesc2": c, "cape": 7, "capec": c, "capec2": "f2c14e", "held": 6, "race": 0, "tall": rng.randf_range(1.02, 1.10)}, true)
			if hot:
				l.merge({"hat": 17, "hatc": "f4f0ea", "hatc2": "2f8f8a", "cape": 1}, true)
			if town.begins_with("ward") or town == "highward":      # the ones who go outside
				l.merge({"hat": 5, "top": 7, "topc": "b8864a", "topc2": "f4f0ea", "armour": 0, "pantsc": "ece6da", "guard": 0, "gloves": 2, "glovesc": "6a4a34", "shoes": 4, "shoesc": "5a3a28", "shoesc2": "7a4a2a", "cape": 2, "capec": "3f7a52", "capec2": "dfe8d8", "hair": pick.call([0, 3, 9, 12, 13, 7])}, true)
	return {"town": town, "job": job, "look": l, "nm": FIRST[rng.randi() % FIRST.size()] + " " + LAST[rng.randi() % LAST.size()], "el": pick.call(["fire", "water", "ice", "wind", "storm", "light", "arcane"]) if job == "wizard" else "metal", "n": rng.randi() % 1000}


# ------------------------------------------------------------ ways through a town
## a net of places one can stand on, a few of them every frame
func _survey(T: Dictionary) -> void:
	if T.star == null:
		T.star = AStar3D.new()
		var c: Vector3 = T.c
		var g := 8.5 if T.r > 60 else 5.5
		T["g"] = g
		var doors := []
		for q in G.world.homes:
			if Vector2(q[0].x - c.x, q[0].z - c.z).length() < T.r + 6.0:
				doors.append(q[0])
		T["doors"] = []
		for q in doors:
			T.todo.append([q, true])
		var m := int(T.r / g)
		for z in range(-m, m + 1):
			for x in range(-m, m + 1):
				var p := c + Vector3(x + .5 * (z & 1), 0, z) * g
				if Vector2(p.x - c.x, p.z - c.z).length() < T.r:
					T.todo.append([p, false])
	var A: AStar3D = T.star
	var sp: PhysicsDirectSpaceState3D = get_viewport().world_3d.direct_space_state
	for k in mini(14, T.todo.size()):
		var e: Array = T.todo.pop_front()
		var p: Vector3 = G.terrain.at(e[0])
		if p.y < .5 or G.terrain.pond(p.x, p.z) > p.y - .15 or G.terrain.normal(p.x, p.z).y < .72:
			continue
		if G.world.push_out(p, .5).distance_to(p) > .06 and not e[1]:
			p = G.terrain.at(G.world.push_out(p, .8))
		var rq := PhysicsRayQueryParameters3D.create(p + Vector3(0, 9, 0), p + Vector3(0, .5, 0), 1)
		if not sp.intersect_ray(rq).is_empty():
			continue
		var i := A.get_available_point_id()
		var near := []
		for j in A.get_point_ids():
			var q: Vector3 = A.get_point_position(j)
			var l := Vector2(q.x - p.x, q.z - p.z).length()
			if l < T.g * 1.75 and l > .1 and absf(q.y - p.y) < l * .7:
				near.append(j)
		A.add_point(i, p)
		for j in near:
			var q: Vector3 = A.get_point_position(j)
			var s := (q - p).cross(Vector3.UP).normalized() * .4
			var free := true
			for f in [-1, 1]:
				for y in [.7, 1.5]:
					if free and not sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + s * f + Vector3(0, y, 0), q + s * f + Vector3(0, y, 0), 1)).is_empty():
						free = false
			if free:
				A.connect_points(i, j)
		if e[1]:
			T.doors.append(i)
	if T.todo.is_empty():
		for i in A.get_point_ids():      # corners nobody can get to
			if A.get_point_connections(i).is_empty():
				A.remove_point(i)
		T.doors = T.doors.filter(func(i): return A.has_point(i))
		_people(T)


## a way from here to there, as places to walk to
func way(town: String, a: Vector3, b: Vector3) -> Array:
	var T = towns.get(town)
	if T == null or T.star == null or T.star.get_point_count() < 4:
		return []
	var l: PackedVector3Array = T.star.get_point_path(T.star.get_closest_point(a), T.star.get_closest_point(b), true)
	return Array(l)


func door(town: String, n: int):
	var T = towns.get(town)
	if T == null or T.get("doors", []).is_empty():
		return null
	return T.star.get_point_position(T.doors[n % T.doors.size()])


func somewhere(town: String, near := Vector3.INF, r := 40.0):
	var T = towns.get(town)
	if T == null or T.star == null or T.star.get_point_count() < 4:
		return null
	var ids: PackedInt64Array = T.star.get_point_ids()
	for k in 12:
		var p: Vector3 = T.star.get_point_position(ids[randi() % ids.size()])
		if near == Vector3.INF or p.distance_to(near) < r:
			return p
	return null


## who has what to do, and where
func _people(T: Dictionary) -> void:
	var town: String = towns.find_key(T)
	var c: Vector3 = T.c
	var q: Array = TOWN[town]
	var W = G.world
	var by := func(a, b): return a[0].distance_squared_to(c) < b[0].distance_squared_to(c)
	var land: Array = W.crops.filter(func(f): return f[0].distance_to(c) < T.r + 95.0)
	land.sort_custom(by)
	for f in W.pens:
		if f.p.distance_to(c) < T.r + 40.0:
			land.append([f.p, 0.0, f.r * 1.3, f.r * 1.3])
	var wet := []
	for f in W.piers:
		if f[0].distance_to(c) < T.r + 30.0:
			for k in 3:
				var e := 1.0 if k % 2 else -1.0
				var u: Vector3 = f[1].cross(Vector3.UP)
				var s: Vector3 = f[0] + f[1] * (f[2] * (.92 - k * .22)) + u * e * .75
				wet.append([s + Vector3(0, .15, 0), u * e if k else f[1]])
	if wet.size() < q[3]:
		for k in 24:
			var a := k * 2.4
			var u := Vector3(cos(a), 0, sin(a))
			for i in range(4, int(T.r) + 22):
				var s := c + u * i
				var w: float = G.terrain.water.stands(s.x, s.z)
				var h: float = G.terrain.h(s.x, s.z)
				if h < w - .5 and h > w - 9.0:
					var b: Vector3 = G.terrain.at(s - u * 2.0)
					if b.y > w - .15 and b.y < w + 1.6 and wet.all(func(e): return e[0].distance_to(b) > 5.0):
						wet.append([b, u])
					break
	var gates: Array = W.gates.filter(func(f): return f[0].distance_to(c) < T.r + 12.0 and not taken.has(f[0]))
	gates.sort_custom(by)
	for f in gates.slice(0, ceili(q[5] / 2.0)):      # a gate between two towns has guards from one of them
		taken[f[0]] = town
	for j in JOBS.size():
		for i in q[1 + j]:
			var e := {"id": "%s/%s/%d" % [town, JOBS[j], i], "job": JOBS[j], "i": i, "town": town, "at": null, "face": 0.0}
			match JOBS[j]:
				"farmer":
					if land.size() > 0:
						e["land"] = land[i % land.size()]
						e.at = G.terrain.at(e.land[0])
				"fisher":
					if i >= wet.size():
						continue
					e.at = wet[i][0]
					e.face = atan2(wet[i][1].x, wet[i][1].z)
				"guard":
					if i < gates.size() * 2:
						var f: Array = gates[i / 2]
						e.at = G.terrain.at(f[0] + Basis(Vector3.UP, f[1]) * Vector3(2.7 if i % 2 else -2.7, 0, 3.4))
						e.face = f[1] + PI
			T.who.append(e)
			_cook(e.id)


## clothes are cut to fit on another thread, before anybody turns up in them
func _cook(id: String) -> void:
	var w := who(id)
	cook_l.append([id, w.look])


func _cooking() -> void:
	if cook_t:
		if cook_t.is_alive():
			return
		cooked[cook_t.wait_to_finish()] = true
		cook_t = null
	if cook_l.size() > 0:
		var q: Array = cook_l.pop_front()
		if LOOK.is_ready(q[1]):
			cooked[q[0]] = true
			return
		cook_t = Thread.new()
		cook_t.start(_cut_out.bind(q[0], q[1]))


static func _cut_out(id: String, l: Dictionary) -> String:
	LOOK.prepare(l)
	return id


# ------------------------------------------------------------ every moment
func awake(job: String) -> bool:
	var h: float = G.day_t * 24.0
	if job == "guard":
		return true
	if G.main.sky.get("storm") != null and G.main.sky.storm > .55 and job != "wizard":
		return false
	return h > {"farmer": 5.5, "fisher": 5.0, "wizard": 7.5}.get(job, 6.5) and h < {"farmer": 19.5, "fisher": 21.0, "wizard": 23.0}.get(job, 21.5)


func tick(dt: float) -> void:
	_cooking()
	if G.net.client:
		return
	even()
	if towns.is_empty():
		return
	for n in towns:
		var T: Dictionary = towns[n]
		if (T.star == null or T.todo.size() > 0) and G.net.gap(T.c) < T.r + 170.0:
			_survey(T)
			break
	tick_t -= dt
	if tick_t > 0:
		return
	tick_t = .3
	for id in on.keys():
		var c = on[id]
		if not is_instance_valid(c) or c.dead:
			on.erase(id)
		elif G.net.gap(c.global_position) > 165.0:
			away(c)
	for n in towns:
		var T: Dictionary = towns[n]
		if T.who.is_empty() or G.net.gap(T.c) > T.r + 125.0:
			continue
		for e in T.who:
			if on.has(e.id) or not cooked.has(e.id) or dead.get(e.id, -1.0) > G.main.saga.moment() or wait.get(e.id, 0.0) > G.now or not awake(e.job):
				continue
			var p = e.at
			if p == null:
				p = somewhere(n) if G.net.gap(T.c) > T.r + 60.0 or randf() < .5 else null
				if p == null or G.net.gap(p) < 34.0:
					p = door(n, hash(e.id))
				if p == null:
					p = G.world.push_out(G.terrain.at(T.c + Vector3(sin(e.i * 2.1), 0, cos(e.i * 2.1)) * 6.0), .7)
			if G.net.gap(p) > 125.0:
				continue
			_enter(e, p)
			return      # one at a time


func _enter(e: Dictionary, p: Vector3) -> void:
	if e.at != null and G.net.gap(p) < 24.0 and wait.has(e.id):      # not out of thin air
		var q = door(e.town, hash(e.id))
		if q != null:
			p = q
	var c = G.main.spawn("local", p, {"team": 1})
	c.set_meta("id", e.id)
	c.post = e.at if e.at != null else p
	c.dress(e.id)
	c.job_at = e
	c.rotation.y = e.face
	on[e.id] = c


## in through a door, or simply out of sight
func away(c) -> void:
	on.erase(c.get_meta("id"))
	G.creatures.erase(c)
	c.queue_free()


func down(c) -> void:
	var id: String = c.get_meta("id", "")
	on.erase(id)
	if c.by == -1:
		wait[id] = G.now + 90.0
	else:
		dead[id] = G.main.saga.moment() + 1.0
		G.ui.toast(c.nm + " is dead", Color("ff9a8a"))


func all_back() -> void:
	dead.clear()
	wait.clear()


# ------------------------------------------------------------ wrongs
func shape(pid: int):
	if pid == G.net.me or pid == 0:
		return G.player
	return G.net.pals[pid].shape if G.net.pals.has(pid) else null


## whoever is after you does not go on talking shop
func hush(o) -> void:
	if o.cross() and G.ui.open == "talk" and G.life.partner == o:
		G.life.partner = null
		G.ui.close()


func _out_loud(o, s: String) -> void:
	if o.has_method("shout"):
		o.shout(s)
	else:
		o.say(s)
		G.net.act(o, "say", [s])


## that evens it out: whoever died has nobody after them any more
func even() -> void:
	if G.net.client or wrong.is_empty():
		return
	for pid in wrong.keys():
		var who_ = shape(pid)
		if who_ != null and who_.dead:
			wrong.erase(pid)
			for o in G.creatures:
				if o.kind in ["wizard", "local"] and o.mad.has(pid):
					o.mad.erase(pid)
					G.net.act(o, "mad", [pid, 0.0])
					if o.tgt != null and is_instance_valid(o.tgt) and is_same(o.tgt, who_):
						o.tgt = null


## somebody hurt one of ours. Twice they are told to stop; the third time, or when somebody dies of it, it is a fight.
## deed: which of their attacks it was. One spell that hits ten times is one
func harm(c, pid: int, deed: int) -> void:
	if pid <= 0:
		return
	var q: Dictionary = wrong.get(pid, {"n": 0, "t": -99.0, "deed": -9})
	if G.now - q.t > 25.0:
		q.n = 0
	var fresh: bool = G.now - q.t > .3 and deed != q.deed if deed >= 0 else G.now - q.t > 1.2
	if fresh:
		q.n += 1
		q.t = G.now
		q.deed = deed
	if c.dead:
		q.n = 3
		q.t = G.now
	wrong[pid] = q
	var bad: bool = q.n >= 3
	var at: Vector3 = c.global_position
	var said := 0
	var near_ = null
	for o in G.creatures:
		if o.dead or not o.kind in ["wizard", "local"] or o.global_position.distance_to(at) > (62.0 if bad else 30.0):
			continue
		var brave: bool = o.kind == "wizard" or o.job in ["guard", "wizard"]
		if brave and bad:
			if o.mad.get(pid, 0.0) < G.now and said < 2 and o != c:
				said += 1
				_out_loud(o, CROSS.pick_random())
			o.mad[pid] = G.now + (45.0 if c.dead else 26.0)
			G.net.act(o, "mad", [pid, 45.0 if c.dead else 26.0])
			hush(o)
			o.scared = 0.0
			o.think = minf(o.think, .15)
		elif brave:
			if near_ == null or o.global_position.distance_to(at) < near_.global_position.distance_to(at):
				near_ = o
		elif bad or o.global_position.distance_to(at) < 9.0:
			if bad and o.scared < o.t and said < 4 and o != c:
				said += 1
				_out_loud(o, AFRAID.pick_random())
			o.scared = o.t + randf_range(5.0, 9.0)
			o.fear = pid
	if fresh and not bad:      # whoever has some say here, or the one it happened to
		_out_loud(near_ if near_ != null else c, (WARN if q.n == 1 else LAST_WORD).pick_random())


# ------------------------------------------------------------ a word with them
func chat(c) -> void:
	var w := who(c.get_meta("id", "village/villager/0"))
	var l: Array = LINES[w.job]
	var s: String = l.pick_random()
	if c.kind == "local" and c.mad.size() > 0 and c.enemy(G.player):
		s = CROSS.pick_random()
	elif G.main.sky.get("storm") != null and G.main.sky.storm > .4:
		s = WET.pick_random()
	elif G.main.is_night() and randf() < .6:
		s = NIGHT.pick_random()
	c.say(s, 4.5)
	c.look_t = 4.5
	Sfx.at("voice", c.global_position, -6, randf_range(.85, 1.2))
