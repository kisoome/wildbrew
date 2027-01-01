extends Node
## Shared state, saving, model loading and material setup.
signal changed
var main: Node3D
var terrain
var world
var player
var fx
var magic
var ui
var life
var luna = null         # the moon, and the way there
var net: Node            # whoever is at the other end, if anyone
var duel                # the duel, when there is one
var by := 0              # whose hand is behind the damage being dealt: 0 yours, -1 nobody's, else a player number
var npc := false        # damage being dealt by a villager
var creatures := []
var fields := []        # force fields: {pos, r, pull, spin, lift, until, team}
var ts := 1.0           # world time scale (time stop, slow motion)
var now := 0.0          # scaled world clock
var sandbox := false
var god: bool:          # nothing can hurt you
	get:
		return not rules.hurt
	set(v):
		rules.hurt = not v
## how the two of you play. In the adventure these stay as they are; in the sandbox they are switches.
const EDGE := 7000.0      # nobody gets further out to sea than this
const STORY := {"hurt": true, "mana": false, "cool": false, "ff": true, "mobs": true, "hp": 1.0, "duel": 1.0}
const FREE := {"hurt": false, "mana": true, "cool": true, "ff": true, "mobs": true, "hp": 1.0, "duel": 1.0}
const DUEL := {"hurt": true, "mana": false, "cool": false, "ff": true, "mobs": false, "hp": 2.0, "duel": 1.0}
var rules: Dictionary = FREE.duplicate()
var rules_set := false
var test := false
var folk_on := false         # a test that wants people in the streets
var shot := false
var mats := {}
const NPC := ["wizard", "trader", "local"]
const TALL := ["whale", "gawker", "bolter", "leaper", "pitcher", "creeper"]      # so big that it matters where


## the giant somebody has turned into, if they have. A friend is only the shape of one here: see rival.gd
func tall_one(c):
	var w = c if c is Node else c.get("n")
	if w == null or not is_instance_valid(w) or w.get("steed") == null or w.steed.k != "colossus":
		return null
	return w.steed


## the part of c that is closest to p. For everybody of a sensible size that is simply their middle
func body(c, p: Vector3) -> Vector3:
	if c.kind == "player":
		var w = tall_one(c)
		if w != null:
			return w.near(p)
	return c.near(p) if c.kind in TALL else c.mid()


## can a spell of yours touch this one? Everybody but you and yours, and that includes people who only wanted to sell you a frog
func prey(c) -> bool:
	return c.team != 1 or c.kind in NPC


var scenes := {}
var icons := {}

# saved progress
var bag := {}
var known := {}         # ingredient -> [soul known, shape known, twist known]
var book := []          # all crafted spells, newest first
var found := {}         # spell ids
var bar := [null, null, null, null, null, null, null, null]
var potions := []       # [{spell, n}]
var gold := 0
var level := 1
var xp := 0
var points := 0
var stats := {"hp": 0, "mana": 0, "power": 0, "luck": 0}
var hearts := {}        # cleansed blight hearts
var hints := {}
var quests := []
var tally := {"kills": 0, "crafted": 0, "picked": 0, "best": 0}
var tut := 0
var day_t := .30
var day := 1
var seen_ing := {}
var done := {}          # finished quests
var seals := {}         # the named terrors you have beaten
var places := {}        # named places you have been to
var look := {}          # what you wear


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	test = "--selftest" in a
	shot = "--shot" in a
	process_mode = Node.PROCESS_MODE_ALWAYS
	net = load("res://scripts/net.gd").new()
	net.name = "Net"
	add_child.call_deferred(net)
	if FileAccess.file_exists("user://look.json") and not test and not shot:
		var l = JSON.parse_string(FileAccess.get_file_as_string("user://look.json"))
		if l is Dictionary:
			look = l
	reset()


var crystals := 3     # a spell takes one
var scrolls := 0      # a legend takes some
var kettles := 1      # cauldrons you carry
var spots := []       # and those you have set down


func reset() -> void:
	bag = {"embercap": 2, "dewbell": 2, "sunpetal": 2, "skyfeather": 2, "oakheart": 2}
	known = {}
	book = []
	found = {}
	bar = [null, null, null, null, null, null, null, null]
	potions = []
	gold = 0; level = 1; xp = 0; points = 0; tut = 0; day = 1; day_t = .30
	crystals = 3; scrolls = 0; kettles = 1; spots = []
	stats = {"hp": 0, "mana": 0, "power": 0, "luck": 0}
	hearts = {}; hints = {}; quests = []; seen_ing = {}; done = {}; seals = {}; places = {"home": true}
	tally = {"kills": 0, "crafted": 0, "picked": 0, "best": 0}
	var s: Dictionary = D.brew(["embercap", "nightshade", "sunpetal"])
	s.name = "Apprentice's Spark"
	s.rar = 0
	s.desc = "Your first spell. Everyone has to start somewhere."
	_spark(s)
	book.append(s)
	found[s.id] = true
	bar[0] = s


## the rules changed: sort out who is on whose side again
func retune() -> void:
	for c in creatures:
		if not is_instance_valid(c):
			continue
		if c.kind == "player":
			c.team = 3 if rules.ff else 1
		elif c.team in [1, 3]:
			c.team = net.side_of(c.own_)
	if player:
		player.hp = minf(player.hp, max_hp())
	changed.emit()


## the starter spell is a starter spell
func _spark(s: Dictionary) -> void:
	s.dmg = 11.0; s.mana = 9.0; s.cd = .45; s.size = .7
	s.tw = []
	s["weak"] = true


func path() -> String:
	return "user://test_save_%d.json" % OS.get_process_id() if test or shot else ("user://sandbox.json" if sandbox else "user://wildbrew.json")


func save() -> void:
	if sandbox or duel and duel.on:
		return
	var ids := []
	for b in bar:
		ids.append(null if b == null else b.rec + ["*" + b.name])
	var bk := []
	for b in book:
		bk.append([b.rec, b.name, b.rar, b.desc, b.get("rank", 0)])
	var ps := []
	for p in potions:
		ps.append([p.spell.rec, p.n])
	if world and world.kettles:
		world.kettles.keep()
	var d := {"v": 1, "crystals": crystals, "scrolls": scrolls, "kettles": kettles, "spots": spots, "bag": bag, "known": known, "book": bk, "bar": ids, "pots": ps, "gold": gold, "level": level, "xp": xp, "points": points, "stats": stats, "hearts": hearts, "hints": hints, "tally": tally, "tut": tut, "day": net.own_day if net.client else day, "day_t": day_t, "seen": seen_ing, "quests": quests, "done": done, "places": places, "seals": seals}
	var f := FileAccess.open(path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


# ------------------------------------------------------------ favorites
var favs := {}        # what it is -> what it was brewed from. Kept apart from the adventure: they count in the sandbox and in duels too
var favs_in := false


func _fkey(s: Dictionary) -> String:
	return ("p" if s.get("pot", false) else "") + str(s.leg if s.get("leg", "") != "" else s.id)


func is_fave(s: Dictionary) -> bool:
	_favs()
	return favs.has(_fkey(s))


## true if it is one now
func fave(s: Dictionary) -> bool:
	_favs()
	var k := _fkey(s)
	if favs.has(k):
		favs.erase(k)
	else:
		favs[k] = [s.rec, s.get("pot", false), s.get("leg", "")]
	if not test and not shot:
		var f := FileAccess.open("user://favorites.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(favs))
	return favs.has(k)


func faves(pot: bool) -> Array:
	_favs()
	var l := []
	for k in favs:
		var q: Array = favs[k]
		if q[1] != pot or q[2] != "" and not D.LEG.has(q[2]) or not Array(q[0]).all(func(i): return D.ING.has(i)):
			continue
		l.append(D.leg_spell(q[2]) if q[2] != "" else D.brew(q[0], pot, true))
	return l


func _favs() -> void:
	if favs_in or test or shot:
		return
	favs_in = true
	if FileAccess.file_exists("user://favorites.json"):
		var q = JSON.parse_string(FileAccess.get_file_as_string("user://favorites.json"))
		if q is Dictionary:
			favs = q


## looks you have put by
func wardrobe() -> Array:
	if FileAccess.file_exists("user://wardrobe.json"):
		var l = JSON.parse_string(FileAccess.get_file_as_string("user://wardrobe.json"))
		if l is Array:
			return l
	return []


func keep_wardrobe(l: Array) -> void:
	if test or shot:
		return
	var f := FileAccess.open("user://wardrobe.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(l))


func save_look() -> void:
	if test or shot:
		return
	var f := FileAccess.open("user://look.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(look))
	net.tell("look", [look])


## gold for your own adventure while you are somewhere else. True if there is one
func bank(n: int) -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(path()))
	if not d is Dictionary or not d.has("gold"):
		return false
	d.gold = int(d.gold) + n
	var f := FileAccess.open(path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
	return f != null


func has_save() -> bool:
	return FileAccess.file_exists(path())


func load_save() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(path()))
	if not d is Dictionary or not d.has("book"):
		return false
	bag = {}
	for k in d.bag:
		bag[k] = int(d.bag[k])
	known = d.known
	book = []
	found = {}
	for b in d.book:
		var s: Dictionary = D.brew(b[0])
		s.name = b[1]; s.rar = int(b[2]); s.desc = b[3]
		s["rank"] = int(b[4])
		if s.name == "Apprentice's Spark":
			_spark(s)
		s.dmg *= 1.0 + .12 * s.rank
		book.append(s)
		found[s.id] = true
	bar = []
	for b in d.bar:
		var hit = null
		if b != null:
			var nm: String = b.pop_back().substr(1)
			for s in book:
				if s.name == nm and s.rec == b:
					hit = s
		bar.append(hit)
	potions = []
	for p in d.pots:
		potions.append({"spell": D.brew(p[0], true), "n": int(p[1])})
	gold = int(d.gold); level = int(d.level); xp = int(d.xp); points = int(d.points); tut = int(d.tut); day = int(d.day); day_t = d.day_t
	for k in d.stats:
		stats[k] = int(d.stats[k])
	hearts = d.hearts; hints = d.hints; seen_ing = d.get("seen", {}); quests = d.get("quests", [])
	seals = d.get("seals", {})
	crystals = int(d.get("crystals", 5)); scrolls = int(d.get("scrolls", 2)); kettles = int(d.get("kettles", 1)); spots = d.get("spots", [])   # (older adventures get a little to begin with)
	done = d.get("done", {}); places = d.get("places", {"home": true})
	for k in d.tally:
		tally[k] = int(d.tally[k])
	return true


# ------------------------------------------------------------ progress
func need_xp() -> int:
	return int(60 * pow(level, 1.45))


func add_xp(n: int) -> void:
	if sandbox or duel and duel.on:
		return
	xp += n
	while xp >= need_xp():
		xp -= need_xp()
		level += 1
		points += 1
		if player:
			player.hp = max_hp()
			player.mana = max_mana()
		if fx and player:
			fx.levelup(player.global_position)
		if ui:
			ui.banner("Level %d" % level, "Spend your new talent point in the Book (Tab)", Color("ffe07a"))
		Sfx.ui("levelup", -4)
	changed.emit()


func max_hp() -> float:
	return (100.0 + level * 6 + stats.hp * 25) * float(rules.hp)


func max_mana() -> float:
	return 100.0 + level * 5 + stats.mana * 25


func power() -> float:
	return 1.0 + (level - 1) * .06 + stats.power * .12


func slots() -> int:
	if sandbox or duel and duel.on:
		return 5
	return mini(5, 3 + hearts.size())


func add_ing(id: String, n := 1) -> void:
	bag[id] = bag.get(id, 0) + n
	tally.picked += n
	if not seen_ing.has(id):
		seen_ing[id] = true
		if ui:
			ui.found_ing(id)
		add_xp(12 + 10 * int(D.ING[id][1]))
	quest_tick("gather", id, n)
	if ui:
		ui.loot(id, n)
	changed.emit()


func quest_tick(kind: String, what: String, n := 1) -> void:
	var fin := []
	for q in quests:
		if q.kind == kind and (q.what == what or q.what == "any") and q.got < q.need:
			q.got = mini(int(q.need), int(q.got) + n)
			if q.got >= q.need:
				q["done"] = true
				fin.append(q)
			elif ui:
				ui.quest_step(q)
	if fin.is_empty():
		return
	quests = quests.filter(func(q): return not q.get("done", false))
	for q in fin:
		gold += int(q.gold)
		if q.get("hint", false):
			give_hint()
		add_xp(int(q.gold))
		life.finish(q)
	if not test:
		save()


func give_hint() -> bool:
	if duel and duel.on:   # you know them all
		return false
	var left := []
	for id in D.LEG:
		if not hints.has(id) and not found.has("L" + id):
			left.append(id)
	if left.is_empty():
		return false
	var id: String = left.pick_random()
	hints[id] = true
	if ui:
		ui.banner("Legend heard: %s" % D.LEG[id][0], "\"%s\"" % D.LEG[id][6], Color("ff9ad0"))
	Sfx.ui("pickup_rare")
	return true


# ------------------------------------------------------------ helpers
func wait(t: float) -> Signal:
	return get_tree().create_timer(t, false).timeout


func to(d := .1) -> float:
	return randf_range(-d, d)


func rv(s := 1.0) -> Vector3:
	return Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))


func disc(r: float) -> Vector3:
	var a := randf() * TAU
	return Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * r


func shader_mat(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % n)
	for k in p:
		m.set_shader_parameter(k, p[k])
	return m


func kind_mat(kind: String) -> Material:
	if mats.has(kind):
		return mats[kind]
	var m: ShaderMaterial
	match kind:
		"shiny": m = shader_mat("toon", {"spec_amt": 2.2, "spec_pow": 24.0, "rim": .7})
		"glow": m = shader_mat("toon", {"emit": 1.7, "pulse": .22, "rim": 0.0})
		"crystal": m = shader_mat("crystal")
		"lens": m = shader_mat("lens")
		"jelly": m = shader_mat("crystal", {"jelly": 1.0, "emit": .22, "spec_amt": 1.6})
		"goo": m = shader_mat("toon", {"spec_amt": 1.6, "spec_pow": 16.0, "rim": 1.0, "emit": .12})
		"leaf": m = shader_mat("leaf")
		"leafcore", "paint": m = shader_mat("toon", {"rim": 0.0})
		_: m = shader_mat("toon")
	if kind not in ["leaf", "leafcore", "glow", "paint", "lens"]:
		m.next_pass = outline()
	mats[kind] = m
	return m


func outline() -> ShaderMaterial:
	if not mats.has("_ol"):
		mats["_ol"] = shader_mat("outline")
	return mats["_ol"]


func model(n: String) -> Node3D:
	if not scenes.has(n):
		scenes[n] = load("res://models/%s.glb" % n)
	var s: Node3D = scenes[n].instantiate()
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		dress(mi)
	return s


func dress(mi: MeshInstance3D) -> void:
	for i in mi.mesh.get_surface_count():
		var om: Material = mi.mesh.surface_get_material(i)
		var k := om.resource_name if om else "toon"
		mi.set_surface_override_material(i, kind_mat(k.split(".")[0]))


## raw mesh with toon materials baked in, for MultiMeshes
func mesh(n: String) -> Mesh:
	var k := "mesh_" + n
	if mats.has(k):
		return mats[k]
	var s: Node3D = load("res://models/%s.glb" % n).instantiate()
	var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var m: Mesh = mi.mesh.duplicate()
	for i in m.get_surface_count():
		var om: Material = m.surface_get_material(i)
		m.surface_set_material(i, kind_mat((om.resource_name if om else "toon").split(".")[0]))
	mats[k] = m
	s.free()
	return m


## forest and house meshes: one draw call per clump, with a cheap copy for the distance
const FINE := ["t_roof", "s_roof", "s_roofb", "s_roofp", "s_rooft", "s_roofr", "t_thatch", "b_roof", "b_wall", "t_stone", "r_wall", "l_log", "w_plank", "p_shingle", "c_wheat", "c_corn", "c_cabbage", "c_pumpkin"]
func prop_mesh(n: String, lod: float) -> Mesh:
	var k := "prop_%s_%d" % [n, int(lod)]
	if mats.has(k):
		return mats[k]
	var s: Node3D = load("res://models/%s.glb" % n).instantiate()
	var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var m: Mesh = mi.mesh.duplicate()
	for i in m.get_surface_count():
		var om: Material = m.surface_get_material(i)
		var kd := (om.resource_name if om else "toon").split(".")[0]
		var bare := n.trim_prefix("far_")
		if bare.begins_with("redrock") and kd in ["toon", "far"]:
			kd = "mesa" if kd == "toon" else "mesa_far"
		elif (bare.begins_with("rock_") or bare.begins_with("crag")) and kd in ["toon", "far"]:
			kd = "rock" if kd == "toon" else "rock_far"
		elif kd == "toon" and n in FINE:
			kd = "fine"
		m.surface_set_material(i, _prop_mat(kd, lod))
	m = _one(m)
	mats[k] = m
	s.free()
	return m


## surfaces that wear the same thing become one: every surface is drawn for itself, with its outline and in each shadow
func _one(m: Mesh) -> Mesh:
	var by := {}
	for i in m.get_surface_count():
		var q: Material = m.surface_get_material(i)
		if not by.has(q):
			by[q] = []
		by[q].append(i)
	if by.size() == m.get_surface_count():
		return m
	var im := ImporterMesh.new()
	for q in by:
		var st := SurfaceTool.new()
		for i in by[q]:
			st.append_from(m, i, Transform3D.IDENTITY)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, q)
	im.generate_lods(25, 60, [])
	return im.get_mesh()


func _prop_mat(kind: String, lod: float) -> Material:
	var k := "pm_%s_%d" % [kind, int(lod)]
	if mats.has(k):
		return mats[k]
	var m: Material
	match kind:
		"leaf": m = shader_mat("leaf", {"lod": lod})
		"leafcore": m = shader_mat("prop", {"lod": lod, "leafy": 1.0, "rim": 0.0})
		"glow": m = shader_mat("prop", {"lod": lod, "emit": 1.7, "rim": 0.0})
		"far": m = shader_mat("prop", {"lod": lod, "rim": 0.0})
		"rock_far": m = shader_mat("prop", {"lod": lod, "rim": 0.0, "rocky": 1.0})
		"ward": m = shader_mat("prop", {"lod": lod, "rim": 0.0, "rocky": 3.0})
		"mesa_far": m = shader_mat("prop", {"lod": lod, "rim": 0.0, "rocky": 2.0})
		"rock", "mesa":
			m = shader_mat("prop", {"lod": lod, "rim": .12, "rocky": 1.0 if kind == "rock" else 2.0})
			m.next_pass = outline()
		"toon":
			m = shader_mat("prop", {"lod": lod})
			m.next_pass = outline()
		"fine":
			m = shader_mat("prop", {"lod": lod})
			m.next_pass = shader_mat("outline", {"thin": 30.0})
		_: m = kind_mat(kind)
	mats[k] = m
	if world != null and world.flats != null and world.flats.ready_ and m is ShaderMaterial:
		m.set_shader_parameter("till", absf(lod) + world.flats.TILL)
	return m


func prop_aabb(n: String) -> AABB:
	var k := "box_" + n
	if not mats.has(k):
		mats[k] = mesh(n).get_aabb()
	return mats[k]


## where a face would go on a tree or a rock: [height, how far the front sticks out, half width]
func prop_front(n: String, y: float, _x := 0.0) -> Array:
	var k := "front_%s_%.1f" % [n, y]
	if mats.has(k):
		return mats[k]
	var m := mesh(n)
	var out := []
	for only_solid in [true, false]:
		for band in [.25, .5, 1.0, 2.5]:
			var front := -9.0
			var side := 0.0
			var c := 0
			for i in m.get_surface_count():
				if only_solid and m.surface_get_material(i) in [mats.get("leaf"), mats.get("leafcore")]:
					continue
				for v in m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					if absf(v.y - y) < band:
						c += 1
						side = maxf(side, absf(v.x))
						front = maxf(front, v.z)
			if c > 12 and front > .02:
				out = [y, front, side]
				break
		if out.size() > 0:
			break
	if out.is_empty():
		var b: AABB = m.get_aabb()
		out = [y, b.end.z, b.size.x * .5]
	mats[k] = out
	return out


func icon(n: String) -> Texture2D:
	if not icons.has(n):
		icons[n] = load("res://icons/%s.png" % n)
	return icons[n]
