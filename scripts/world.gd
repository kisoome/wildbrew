extends Node3D
## Trees, rocks, growing ingredients, chests and everything that stands in the land.
## kind: [toughness, scale, trunk radius, detail distance, has a light far version]
const TREE := {
	"great_oak": [900, 1.0, 1.7, 170, 1], "great_gold": [900, 1.0, 1.7, 170, 1], "great_pine": [900, 1.0, 1.35, 170, 1], "great_snow": [900, 1.0, 1.35, 170, 1],
	"titanwood_0": [2600, 1.0, 2.9, 250, 1], "titanwood_1": [2600, 1.0, 2.9, 250, 1],
	"tree_oak": [70, 1.0, .5, 85, 1], "tree_oak2": [80, 1.0, .55, 85, 1], "birch": [50, 1.0, .3, 85, 1], "birch_gold": [50, 1.0, .3, 85, 1], "maple": [70, 1.0, .5, 85, 1], "tree_tall": [110, 1.15, .6, 95, 1], "tree_blossom": [60, .95, .5, 85, 1], "tree_autumn": [70, 1.0, .5, 85, 1],
	"tree_pine": [80, 1.15, .45, 85, 1], "tree_snow": [80, 1.15, .45, 85, 1], "tree_dead": [60, 1.0, .5, 85, 1], "tree_ash": [50, 1.0, .45, 85, 1], "palm": [50, 1.0, .4, 85, 1], "mushtree": [55, 1.1, .5, 85, 1], "willow": [80, 1.1, .6, 85, 1], "mangrove": [70, 1.0, .8, 85, 1],
	"kapok": [200, 1.1, 1.0, 120, 1], "fernpalm": [40, 1.0, .3, 85, 1], "acacia": [60, 1.15, .45, 85, 1], "cactus": [50, .85, .45, 85, 1], "cactus_b": [40, .9, .7, 110, 0],
	"bush": [18, 1.0, .0, 110, 0], "bush_red": [18, 1.0, .0, 110, 0], "bush_dry": [12, 1.0, .0, 110, 0], "reeds": [6, 1.0, .0, 75, 0], "log": [40, 1.0, .5, 120, 0], "stump": [40, 1.0, .45, 110, 0], "bones": [120, 1.2, .0, 220, 0],
	"rock_0": [110, 1.1, .9, 170, 0], "rock_1": [130, 1.2, 1.1, 170, 0], "rock_2": [120, 1.0, 1.0, 170, 0], "mushrock": [110, 1.0, 1.0, 130, 0], "basalt": [160, 1.3, 1.3, 200, 0], "icerock": [90, 1.1, 1.0, 170, 0],
	"colossus": [2600, 1.6, 3.3, 520, 0], "colossus_hand": [900, 1.6, 1.4, 420, 0], "beast_tent": [900, 1.0, 0.0, 420, 0], "dragon_skull": [1400, 1.0, 1.9, 420, 0], "dragon_rib": [500, 1.0, 0.0, 420, 0], "moon_gate": [900, 1.0, 0.0, 420, 0], "skytower": [6000, 1.0, 0.0, 2600, 0], "seal_door": [99999, 1.0, 0.0, 700, 0],
	"teapot": [2600, 1.0, 3.4, 700, 0], "giant_cup": [1600, 1.0, 0.0, 520, 0], "giant_spoon": [900, 1.0, 0.0, 420, 0], "giant_tray": [900, 1.0, 0.0, 480, 0], "jar_big": [420, 1.0, 1.7, 380, 0], "great_bell": [1800, 1.0, 2.5, 520, 0], "chime_post": [60, 1.0, .2, 220, 0], "pipe_col": [240, 1.0, .45, 260, 0], "cask_door": [6000, 1.0, 0.0, 480, 0], "brewpot": [400, 1.0, 1.05, 200, 0],
	"mush_house": [500, 1.0, 1.9, 320, 0], "wagon": [160, 1.0, 1.4, 200, 0], "stall_0": [70, 1.0, .8, 190, 0], "stall_1": [70, 1.0, .8, 190, 0], "rug": [10, 1.0, 0.0, 90, 0], "pots": [14, 1.0, .5, 120, 0], "banner": [24, 1.0, .1, 190, 0], "brazier": [60, 1.0, .5, 200, 0], "toro": [120, 1.0, .5, 190, 0],
	"wind_gate": [320, 1.0, 0.0, 380, 0], "orrery": [500, 1.0, 1.0, 380, 0], "fountain": [500, 1.0, 2.9, 260, 0], "owl": [300, 1.0, .8, 260, 0], "knight": [900, 1.0, 1.7, 420, 0], "balloon": [140, 1.0, .8, 520, 0],
	"crag_0": [520, 1.0, 1.9, 190, 1], "crag_1": [560, 1.0, 2.0, 210, 1], "crag_2": [480, 1.0, 2.3, 190, 1],
	"stall": [150, 1.0, 0.0, 220, 0],
	"c_wheat": [5, 1.0, .0, 85, 0], "c_cabbage": [5, 1.0, .0, 70, 0], "c_pumpkin": [8, 1.0, .0, 80, 0], "c_corn": [5, 1.0, .0, 90, 0], "scarecrow": [18, 1.0, .1, 110, 0], "trough": [30, 1.0, .5, 100, 0],
	"planter": [40, 1.0, .5, 110, 0], "bench": [24, 1.0, .4, 90, 0], "flagpole": [60, 1.0, .12, 260, 0], "ship": [420, 1.0, 2.2, 520, 0],
	"redrock_0": [420, 1.0, 2.6, 190, 1], "redrock_1": [420, 1.0, 3.2, 190, 1], "redrock_arch": [600, 1.0, 0.0, 230, 1], "tree_ancient": [900, 1.35, 1.6, 260, 1],
	"fence": [15, 1.0, .0, 110, 0], "tomb": [40, 1.0, .4, 110, 0], "lantern": [30, 1.0, .12, 130, 0], "tent": [30, 1.1, .0, 170, 0], "campfire": [40, 1.0, .5, 90, 0], "barrel": [16, 1.0, .4, 100, 0], "crate": [16, 1.0, .5, 100, 0], "sign": [18, 1.0, .1, 110, 0],
	"statue": [200, 1.2, .8, 220, 0], "pillar": [180, 1.1, .6, 240, 0], "pillar_b": [140, 1.1, .6, 200, 0], "menhir": [220, 1.4, .8, 240, 0], "obelisk": [240, 1.4, .8, 300, 0], "totem": [70, 1.1, .4, 180, 0], "boat": [40, 1.2, .0, 170, 0], "haybale": [24, 1.0, .7, 120, 0], "well": [120, 1.0, .95, 160, 0],
	"boss_egg": [60, 1.0, .5, 170, 0],
	"woodpile": [40, 1.0, .75, 100, 0], "snowman": [20, 1.0, .4, 110, 0], "washline": [18, 1.0, .0, 100, 0], "fishrack": [22, 1.0, .5, 100, 0],
}
## how each ingredient grows: [how many together, size, where it sits]
const GROW := {
	"embercap": [3, 1.5, ""], "dewbell": [3, 1.6, ""], "sunpetal": [4, 1.6, ""], "skyfeather": [1, 1.7, ""], "oakheart": [3, .9, "nest"], "rumblestone": [2, 1.7, "rock"], "frostfern": [3, 1.7, ""], "stormquartz": [3, 1.7, "rock"], "nightshade": [3, 1.6, ""], "moonflower": [3, 1.7, ""],
	"ironroot": [2, 1.8, ""], "bloodberry": [4, 1.0, "bush"], "voidpearl": [1, 1.9, ""], "clocksnail": [2, 1.5, ""], "honeycomb": [1, 1.7, "tree"], "pixiestool": [3, 1.6, ""], "dragonscale": [2, 1.8, "nest"], "magmabloom": [2, 2.0, ""], "starshard": [1, 2.3, "rock"], "ghostlily": [2, 1.8, ""],
	"tidecoral": [2, 1.8, ""], "cloudpuff": [3, 1.6, ""], "goldleaf": [3, 1.4, ""], "wanderingeye": [1, 1.9, ""], "oldamber": [2, 1.6, "rock"], "jestercap": [1, 1.9, ""], "phoenixplume": [1, 2.0, "nest"], "oddegg": [2, 1.4, "nest"], "heartwood": [2, 1.7, ""], "emberleaf": [3, 1.6, ""], "cactusfruit": [3, 1.4, ""], "desertrose": [2, 1.7, ""], "paradisebloom": [2, 1.9, ""], "oldbone": [2, 1.6, ""],
}
const FAR := 256.0
## things with room to walk through: they are hit wherever they really are, not at the middle of the hole
const WIDE := ["stall", "moon_gate", "wind_gate", "dragon_rib", "redrock_arch", "skytower", "giant_cup", "giant_spoon", "giant_tray", "cask_door"]
## and things you can stand in. Solid wherever there is wood, and nowhere else
const HULL := ["boat", "ship"]
var wide := []
var riddles              # what the corks in the cellars ask
var hulls := []
var kinds := []
var props := []            # what people put there. The forests are not in here, see below
var raw := PackedFloat32Array()    # kind, place, size and turn of everything that grew by itself, square by square
var raw_n := 0
var first := PackedInt32Array()    # where each 64 m square begins in there
var bufs := {}             # the same, ready for the card: near, mid, rim
var runs := {}             # which stretch of that belongs to which square and kind
var spot_at := {}          # and where each one is in its stretch
var full := {}             # squares whose trees exist one by one, to be bumped into and felled
var vis := {}              # squares that are drawn in detail
var mid := {}              # 256 m squares of light copies
var rim := {}              # 512 m squares of shapes on the horizon
var marked := {}           # whatever is not as it grew
var line_ := []            # squares waiting to be drawn
var from_ := Vector3(1e9, 0, 0)
var tidy_t := 0.0
var sown := {}
var sow_by := {}
var grid := {}
var mms := {}
var fmms := {}
var burning := []
var items := []
var wild := []
var wgrid := {}
var shown := {}
var wild_t := 0.0
var chests := []
var gems                 # stones with mana crystals in them
var kettles              # and what you brew in
var shrines := []
var wells := []              # warm water that does you good
var deep := {}               # the ways down
var camps := []
var hearts := []
var pools := []
var yards := []            # where balloons stand: [place, turn]
var pens := []             # where a village keeps its animals
var homes := []            # in front of every door: [place, turn]
var crops := []            # fields: [middle, turn, wide, deep]
var piers := []            # [from, which way, how far]
var gates := []            # [middle, turn towards the town]
var city := Vector3.INF    # the middle of the capital
var spots := {}          # named places for people, quests and camps
var B                    # buildings
var fire
var halves                # whatever a blade went through
var soft := false        # whoever is hitting things now does not get through the great walls
var edge = null           # the plane of the blade that is hurting things right now
var blunt := false        # iron, but a fist
var loose := []           # where the ground has changed
var loose_t := 0.0
var lava_r := 27.0
var LAVA_Y := 140.0
var LAVA_P := Vector2.ZERO
var stand := {}          # Mogwort's table, wherever it is now
var stand0 := {}         # and where it has always been
var cauldron: Node3D
var hush := false      # the land is still moving
var beacon: Node3D         # the lighthouse lamp
var door := {}             # the Last Door
var seals := []            # where the four seals light up
var fall_t := 0.0
var falls := []            # every waterfall: its foot, the way it goes, what is seen and heard of it
var fall_i := 0
var first_n := 0           # everything below this number was here from the start
var late := {}           # number -> things planted while playing
var debris: Array:
	get: return B.debris
var builds: Array:
	get: return B.list


var flats = null         # photographs of all of it, for far away (flats.gd)
var mazes = null         # what keeps labyrinths honest (mazes.gd)



func setup() -> void:
	B = load("res://scripts/builds.gd").new()
	add_child(B)
	B.setup()
	halves = load("res://scripts/halves.gd").new()
	add_child(halves)
	halves.setup()
	fire = load("res://scripts/fire.gd").new()
	add_child(fire)
	fire.setup()
	var T = G.terrain
	for q in T.info.kinds:
		kinds.append(q)
	for q in TREE:
		if not kinds.has(q):
			kinds.append(q)
	# the forests, planted offline (tools/land.py) and sorted for the card (tools/wood.py)
	raw = T._gz("props").to_float32_array()
	raw_n = raw.size() / 6
	first = T._gz("first").to_int32_array()
	for q in ["near", "mid", "rim"]:
		bufs[q] = T._gz(q).to_float32_array()
	for q in ["mid", "rim"]:
		var by := {}
		var a: PackedInt32Array = T._gz(q + "_runs").to_int32_array()
		for i in a.size() / 4:
			if not by.has(a[i * 4]):
				by[a[i * 4]] = []
			by[a[i * 4]].append([a[i * 4 + 1], a[i * 4 + 2], a[i * 4 + 3]])
		runs[q] = by
		spot_at[q] = T._gz(q + "_at").to_int32_array()
	flats = load("res://scripts/flats.gd").new()
	add_child(flats)
	flats.setup()
	_horizon()
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/wood.json")).arches:
		var k: String = kinds[int(q[0])]
		add_prop(k, Vector3(q[1], q[2], q[3]), q[4] * TREE[k][1], q[5])
	load("res://scripts/sites.gd").new().build(self)
	mazes = load("res://scripts/mazes.gd").new()
	add_child(mazes)
	mazes.setup()
	_flush()
	_sown()
	first_n = raw_n + props.size()
	for i in B.list.size():
		B.list[i]["n"] = i
	_sow()


## the fields from far off, where no single plant is drawn any more (field.gdshader)
func _sown() -> void:
	if crops.is_empty():
		return
	var pl := PlaneMesh.new()
	pl.size = Vector2.ONE
	pl.subdivide_width = 9
	pl.subdivide_depth = 9
	pl.material = G.shader_mat("field")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = pl
	mm.instance_count = crops.size()
	var box := AABB(crops[0][0], Vector3.ZERO)
	for i in crops.size():
		var f: Array = crops[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, f[1]) * Basis.from_scale(Vector3(f[2] + .6, 1, f[3] + .6)), f[0]))
		mm.set_instance_custom_data(i, Color(["c_wheat", "c_corn", "c_cabbage", "c_pumpkin"].find(f[4]), f[5], f[2] + .6, f[3] + .6))
		box = box.expand(f[0])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = box.grow(40.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _static(m: String, p: Vector3, ry: float, s: float) -> Node3D:
	var n: Node3D = G.model(m)
	n.position = p
	n.rotation.y = ry
	n.scale = Vector3.ONE * s
	add_child(n)
	return n


## something you cannot walk through and cannot break
func solid(p: Vector3, r: float, h := 2.0) -> Dictionary:
	var e := {"k": "solid", "p": p, "s": h / 3.0, "ry": 0.0, "hp": 1e9, "on": true, "r": r, "solid": true, "i": grid.size(), "key": "solid"}
	var c := _cell(p)
	if not grid.has(c):
		grid[c] = []
	grid[c].append(e)
	return e


# ------------------------------------------------------------ props (multimesh forests)
func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / 8.0)), int(floor(p.z / 8.0)))


func add_prop(k: String, p: Vector3, s := 1.0, ry := 0.0, live := false, id := -1) -> Dictionary:
	if live and id < 0:
		id = first_n + G.net._id()
		G.net.note(1, "plant_id", [k, p, s, ry, id])
	var ki := kinds.find(k)
	var t: Array = TREE[k]
	var e := {"k": k, "p": p, "s": s, "ry": ry, "hp": float(t[0]) * s, "on": true, "r": t[2] * s, "key": Vector3i(ki, int(floor(p.x / 64.0)), int(floor(p.z / 64.0))), "i": -1, "fk": Vector3i.ZERO, "fi": -1, "id": id if live else raw_n + props.size()}
	props.append(e)
	if live:
		late[id] = e
	if k in WIDE:
		wide.append(e)
	elif k in HULL:
		hulls.append(e)
		if live:
			_frame(e)
	var c := _cell(p)
	if not grid.has(c):
		grid[c] = []
	grid[c].append(e)
	if not mms.has(e.key):
		mms[e.key] = {"list": [], "node": null}
	e.i = mms[e.key].list.size()
	mms[e.key].list.append(e)
	if t[4] == 1:
		e.fk = Vector3i(ki, int(floor(p.x / FAR)), int(floor(p.z / FAR)))
		if not fmms.has(e.fk):
			fmms[e.fk] = {"list": [], "node": null}
		e.fi = fmms[e.fk].list.size()
		fmms[e.fk].list.append(e)
	if live:
		_build_mm(e.key, false)
		if e.fi >= 0:
			_build_mm(e.fk, true)
	return e


func _xf(e: Dictionary) -> Transform3D:
	if not e.on:
		return Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(e.p.x, -900, e.p.z))
	return Transform3D(Basis(Vector3.UP, e.ry).scaled(Vector3.ONE * e.s), e.p)


func upd(e: Dictionary) -> void:
	var x := _xf(e)
	if not e.on:
		marked[e.id] = e
	if e.id < raw_n:
		for q in _drawn(e):
			q[0].set_instance_transform(q[1], x)
		return
	mms[e.key].node.multimesh.set_instance_transform(e.i, x)
	if e.fi >= 0:
		fmms[e.fk].node.multimesh.set_instance_transform(e.fi, x)
	if e.has("pic"):
		flats.thing(e)


## charred bark and glowing embers
func cust(e: Dictionary) -> void:
	var c := Color(e.get("ch", 0.0), e.get("em", 0.0), 0, 0)
	if c.r > 0 or c.g > 0:
		marked[e.id] = e
	if e.id < raw_n:
		for q in _drawn(e):
			q[0].set_instance_custom_data(q[1], Color(c.r, c.g, flats.ids.get(e.k, 0) if q[2] else 0, 2))
		return
	mms[e.key].node.multimesh.set_instance_custom_data(e.i, c)
	if e.fi >= 0:
		fmms[e.fk].node.multimesh.set_instance_custom_data(e.fi, Color(c.r, c.g, 0, 2))
	if e.has("pic"):
		flats.thing(e)


func _build_mm(key: Vector3i, far: bool) -> void:
	var g: Dictionary = fmms[key] if far else mms[key]
	var k: String = kinds[key.x]
	var near_d: float = TREE[k][3]
	if g.node == null:
		g.node = MultiMeshInstance3D.new()
		if not far:
			g.node.set_meta("near", near_d)
		else:
			g.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k in ["reeds", "bush_dry"]:
			g.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g.node)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = G.prop_mesh("far_" + k if far else k, -near_d if far else near_d)
	mm.instance_count = g.list.size()
	var box := AABB(g.list[0].p, Vector3.ZERO)
	for i in g.list.size():
		var e: Dictionary = g.list[i]
		mm.set_instance_transform(i, _xf(e))
		mm.set_instance_custom_data(i, Color(e.get("ch", 0.0), e.get("em", 0.0), 0, 2 if far else 0))
		box = box.expand(e.p)
	g.node.multimesh = mm
	var h: float = G.prop_aabb(k).get_longest_axis_size() * 1.7
	g.node.custom_aabb = box.grow(h)
	if g.node.has_meta("near"):      # measured from the middle of the lot, and the last of them stands at its edge
		g.node.visibility_range_end = near_d + box.size.length() * .5 + 4.0


func _flush() -> void:
	for k in mms:
		_build_mm(k, false)
	for k in fmms:
		_build_mm(k, true)
	for e in wide + hulls:
		_frame(e)


# ---- the forests: 160 000 things, of which only those around somebody exist one by one
func _cell64(p: Vector3) -> int:
	return clampi(int(p.z + 4096.0) >> 6, 0, 191) * 128 + clampi(int(p.x + 4096.0) >> 6, 0, 127)


## everything within r of p can be touched
func need(p: Vector3, r: float) -> void:
	var x0 := clampi(int(p.x - r + 4096.0) >> 6, 0, 127)
	var x1 := clampi(int(p.x + r + 4096.0) >> 6, 0, 127)
	for z in range(clampi(int(p.z - r + 4096.0) >> 6, 0, 191), clampi(int(p.z + r + 4096.0) >> 6, 0, 191) + 1):
		for x in range(x0, x1 + 1):
			if not full.has(z * 128 + x):
				_fill(z * 128 + x)


func _fill(c: int) -> void:
	var l := []
	for i in range(first[c], first[c + 1]):
		var o := i * 6
		var ki := int(raw[o])
		var k: String = kinds[ki]
		var t: Array = TREE[k]
		var p := Vector3(raw[o + 1], raw[o + 2], raw[o + 3])
		var s: float = raw[o + 4] * t[1]
		var e := {"k": k, "p": p, "s": s, "ry": raw[o + 5], "hp": float(t[0]) * s, "on": true, "r": t[2] * s, "key": Vector3i(ki, c & 127, c >> 7), "i": i, "id": i}
		l.append(e)
		var g := _cell(p)
		if not grid.has(g):
			grid[g] = []
		grid[g].append(e)
		if k.begins_with("titanwood"):
			_frame(e)
	full[c] = l


## nobody is near, and nothing has happened to them: numbers in a list again
func _drop_cell(c: int) -> bool:
	for e in full[c]:
		if marked.has(e.id) or e.has("burn") or e.hp < float(TREE[e.k][0]) * e.s - .01:
			return false
	for e in full[c]:
		if e.has("body"):
			e.body.queue_free()
			e.erase("body")
		var g := _cell(e.p)
		if grid.has(g):
			grid[g] = grid[g].filter(func(q): return q.get("id", raw_n) >= raw_n)
			if grid[g].is_empty():
				grid.erase(g)
	full.erase(c)
	return true


## where in a block those of one kind begin
func mid_at(b: int, ki: int) -> int:
	var l: Array = runs.mid[b]
	for q in l:
		if q[0] == ki:
			return q[1] - l[0][1]
	return 0


## every picture of this one there is at the moment: [multimesh, number, is it a mere shape?]
func _drawn(e: Dictionary) -> Array:
	var out := []
	var c := _cell64(e.p)
	if vis.has(c) and vis[c].has(e.key.x):
		out.append([vis[c][e.key.x][0].multimesh, e.id - vis[c][e.key.x][1], false])
	if spot_at.mid[e.id] < 0:
		return out
	var b := (c >> 9) * 32 + ((c & 127) >> 2)
	if mid.has(b) and mid[b].has(e.key.x):
		out.append([mid[b][e.key.x].multimesh, spot_at.mid[e.id], false])
	if mid.has(b) and mid[b].has(-1):
		out.append([mid[b][-1].multimesh, spot_at.mid[e.id] + mid_at(b, e.key.x), true])
	b = (c >> 10) * 16 + ((c & 127) >> 3)
	if rim.has(b):
		for q in rim[b]:
			if spot_at.rim[e.id] >= 0:
				out.append([q[0].multimesh, spot_at.rim[e.id], true])
	return out


func _mmi(mesh: Mesh, buf: PackedFloat32Array, shade: bool, box: AABB) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = buf.size() / 16
	mm.buffer = buf
	n.multimesh = mm
	n.custom_aabb = box
	if not shade:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _box(l: int, x: int, z: int, more: float) -> AABB:
	var s := 64 << l
	var v: Vector2 = G.terrain.spans[l][z * (128 >> l) + x]
	return AABB(Vector3(x * s - 4096.0, v.x - 6.0, z * s - 4096.0), Vector3(s, v.y - v.x + 12.0, s)).grow(more)


func _show_cell(c: int) -> void:
	var d := {}
	var a := first[c]
	var end := first[c + 1]
	while a < end:
		var ki := int(raw[a * 6])
		var b := a
		while b < end and int(raw[b * 6]) == ki:
			b += 1
		var k: String = kinds[ki]
		var nd: float = TREE[k][3]
		var box := _box(0, c & 127, c >> 7, 0.0)
		var n := _mmi(G.prop_mesh(k, nd), bufs.near.slice(a * 16, b * 16), k not in ["reeds", "bush_dry"], box.grow(G.prop_aabb(k).get_longest_axis_size() * 1.7))
		n.visibility_range_end = nd + box.size.length() * .5 + 4.0      # from high up as well
		d[ki] = [n, a]
		a = b
	vis[c] = d
	if full.has(c):
		_as_is(full[c])


func _as_is(l: Array) -> void:
	for e in l:
		if marked.has(e.id):
			upd(e)
			cust(e)


func _show_mid(b: int) -> void:
	var d := {}
	for q in runs.mid.get(b, []):
		var k: String = kinds[q[0]]
		if TREE[k][4] != 1 or flats.ready_:      # there is a picture of it, and that has leaves
			continue
		d[q[0]] = _mmi(G.prop_mesh("far_" + k, -TREE[k][3]), bufs.mid.slice(q[1] * 16, (q[1] + q[2]) * 16), false, _box(2, b & 31, b >> 5, 14.0))
	var l: Array = runs.mid.get(b, [])
	if flats.ready_ and not l.is_empty():
		d[-1] = _mmi(flats.quad, bufs.mid.slice(l[0][1] * 16, (l[-1][1] + l[-1][2]) * 16), false, _box(2, b & 31, b >> 5, 14.0))
	mid[b] = d
	for z in 4:
		for x in 4:
			var c := ((b >> 5) * 4 + z) * 128 + (b & 31) * 4 + x
			if full.has(c):
				_as_is(full[c])


## a wood on the horizon: a picture of each tree
func _horizon() -> void:
	for b in runs.rim:
		rim[b] = []
		for q in runs.rim[b]:
			rim[b].append([_mmi(flats.quad_far, bufs.rim.slice(q[1] * 16, (q[1] + q[2]) * 16), false, _box(3, b & 15, b >> 4, 14.0)), q[1], q[2], q[0]])


## the pictures are ready: every one is told which it is
func flat_now() -> void:
	for w in ["mid", "rim"]:
		var a: PackedFloat32Array = bufs[w]
		for i in range(14, a.size(), 16):
			a[i] = flats.ids.get(kinds[int(a[i])], 0)
		bufs[w] = a
	for b in rim:
		for q in rim[b]:
			q[0].multimesh.buffer = bufs.rim.slice(q[1] * 16, (q[1] + q[2]) * 16)
	for b in mid:
		for k in mid[b]:
			mid[b][k].queue_free()
	mid.clear()
	for id in marked:      # whatever has happened to them in the meantime
		upd(marked[id])
		cust(marked[id])
	from_ = Vector3(1e9, 0, 0)


## what is drawn keeps up with whoever is looking
func _follow(dt: float) -> void:
	var p: Vector3 = G.player.cam.global_position
	if p.distance_squared_to(from_) > 144.0:
		var jump := p.distance_to(from_) > 400.0
		from_ = p
		line_.clear()
		var x0 := (int(p.x + 4096.0) >> 6)
		var z0 := (int(p.z + 4096.0) >> 6)
		for z in range(maxi(0, z0 - 6), mini(191, z0 + 6) + 1):
			for x in range(maxi(0, x0 - 6), mini(127, x0 + 6) + 1):
				var c := z * 128 + x
				var d := _off(p, x, z, 64.0)
				if d < 290.0 and not vis.has(c) and first[c + 1] > first[c]:
					line_.append([d, 0, c])
		for z in range(maxi(0, z0 / 4 - 4), mini(47, z0 / 4 + 4) + 1):
			for x in range(maxi(0, x0 / 4 - 4), mini(31, x0 / 4 + 4) + 1):
				var b := z * 32 + x
				var d := _off(p, x, z, 256.0)
				if d < 840.0 and not mid.has(b):
					line_.append([d * .35, 1, b])
		line_.sort_custom(func(a, b): return a[0] > b[0])
		for c in vis.keys():
			if _off(p, c & 127, c >> 7, 64.0) > 350.0:
				for k in vis[c]:
					vis[c][k][0].queue_free()
				vis.erase(c)
		for b in mid.keys():
			if _off(p, b & 31, b >> 5, 256.0) > 960.0:
				for k in mid[b]:
					mid[b][k].queue_free()
				mid.erase(b)
		for b in rim:      # and far enough away every second tree will do, and then every fourth
			var d := _off(p, b & 15, b >> 4, 512.0)
			for q in rim[b]:
				q[0].visible = d > 60.0 or true
				q[0].multimesh.visible_instance_count = -1 if d < 1700.0 else (maxi(1, q[2] / 2) if d < 3200.0 else maxi(1, q[2] / 4))
		if jump:
			while not line_.is_empty():
				_next()
	var t := Time.get_ticks_usec()
	while not line_.is_empty() and Time.get_ticks_usec() - t < 1200:
		_next()
	tidy_t -= dt
	if tidy_t < 0:
		tidy_t = 4.0
		var n := 0
		for c in full.keys():
			if G.net.gap(Vector3((c & 127) * 64 - 4064.0, 0, (c >> 7) * 64 - 4064.0)) > 420.0 and _drop_cell(c):
				n += 1
				if n > 12:
					break


func _next() -> void:
	var q: Array = line_.pop_back()
	if q[1] == 0 and not vis.has(q[2]):
		_show_cell(q[2])
	elif q[1] == 1 and not mid.has(q[2]):
		_show_mid(q[2])


func _off(p: Vector3, x: int, z: int, s: float) -> float:
	var a := x * s - 4096.0
	var b := z * s - 4096.0
	return maxf(maxf(a - p.x, p.x - a - s), maxf(b - p.z, p.z - b - s))


func near(p: Vector3, r: float) -> Array:
	var out := []
	need(p, r + 3.0)
	var c := _cell(p)
	var n := int(ceil(r / 8.0))
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			for e in grid.get(c + Vector2i(x, z), []):
				if e.on and Vector2(e.p.x - p.x, e.p.z - p.z).length() < r + e.r:
					out.append(e)
	return out


## solid push-out for walkers
func push_out(p: Vector3, r: float) -> Vector3:
	for e in near(p, r):
		if e.r > 0 and e.k not in HULL and p.y < e.p.y + (17.0 if e.r > 2.2 and e.k.begins_with("titan") else 3.0) * e.s + e.r and p.y > e.p.y - 3.0:
			var d := Vector2(p.x - e.p.x, p.z - e.p.z)
			var l := d.length()
			var m: float = e.r + r
			if l < m and l > .001:
				d *= (m - l) / l
				p.x += d.x; p.z += d.y
	return p


# ---- things by number, as a friend's computer names them
func by_id(id: int):
	if id >= first_n:
		return late.get(id)
	if id >= raw_n:
		return props[id - raw_n]
	if id < 0:
		return null
	var c := _cell64(Vector3(raw[id * 6 + 1], 0, raw[id * 6 + 3]))
	if not full.has(c):
		_fill(c)
	return full[c][id - first[c]]


func plant_id(k: String, p: Vector3, s: float, ry: float, id: int) -> void:
	if TREE.has(k) and not late.has(id):
		add_prop(k, p, s, ry, true, id)


func fell_id(id: int, dir: Vector3, cut = null) -> void:
	var e = by_id(id)
	if e != null:
		fell_(e, dir, cut)


func vanish_id(id: int) -> void:
	var e = by_id(id)
	if e != null and e.on:
		vanish_(e)


func regrow_id(id: int, show: bool) -> void:
	var e = by_id(id)
	if e != null:
		regrow_(e, show)


func regrow_all(l: PackedInt32Array) -> void:
	for id in l:
		regrow_id(id, false)


## pieces that came off a house over there. If a blast just went off here, they fly from it.
func pieces(l: PackedInt32Array) -> void:
	var bl: Array = G.net.blast
	for k in l.size() / 2:
		if l[k * 2] < 0 or l[k * 2] >= B.list.size():
			continue
		var b: Dictionary = B.list[l[k * 2]]
		B.row.open(b)
		var i := l[k * 2 + 1]
		if i < 0 or i >= b.pc.size() or not b.pc[i].on:
			continue
		if bl.size() > 0 and G.net.clock < bl[3] and b.pc[i].x.origin.distance_to(bl[0]) < bl[1]:
			B.break_piece(b, i, bl[0], bl[1], bl[2])
		else:
			B.drop_piece(b, i)
		if k % 12 == 0:
			G.fx.dust(b.pc[i].x.origin, 2.0)
			Sfx.at("rubble", b.pc[i].x.origin, 1)


## a friend joining gets the land as it is now
func catch_up(off: PackedInt32Array, burnt: Array, planted: Array) -> void:
	for id in off:
		vanish_id(id)
	for q in burnt:
		var e = by_id(int(q[0]))
		if e != null:
			e["ch"] = float(q[1])
			cust(e)
	for q in planted:
		plant_id(q[0], q[1], q[2], q[3], int(q[4]))


func hurt(p: Vector3, r: float, dmg: float, el: String, push := Vector3.ZERO) -> void:
	G.net.op(1, "hurt_", [p, r, dmg, el, push])
	if dmg > 25.0 and r > 3.0 and el != "ice" and G.main.sky != null and G.main.sky.wx != null and G.main.sky.wx.slides != null:
		G.main.sky.wx.slides.bang(p, r)


## a blade: `cut` is the plane it moves in. big ones go through houses too
func swipe(cut: Vector4, p: Vector3, r: float, dmg: float, push := Vector3.ZERO, big := false, el := "metal") -> void:
	edge = cut
	if big:
		for b in B.list:
			if B.row.up(b) and b.p.distance_to(p) < b.r + r and absf(Vector3(cut.x, cut.y, cut.z).dot(b.p + Vector3(0, 2, 0)) - cut.w) < b.r:
				storey(b, cut)
	hurt(p, r, dmg, el, push)
	edge = null


## a line of light or a thrown blade, all the way from a to b: whatever stands on it is cut, not only what is at the end
func rake(a: Vector3, b: Vector3, r: float, cut, dmg: float, push := Vector3.ZERO) -> void:
	var L := a.distance_to(b)
	var seen := {}
	for i in int(L / 7.0) + 1:
		var q := a.lerp(b, minf(1.0, (i + .5) * 7.0 / maxf(L, .1)))
		for e in near(q, 4.0 + r):
			if e.has("solid") or not e.on or e.k in WIDE or seen.has(e.id):
				continue
			seen[e.id] = true
			_raked(e, a, b, r + maxf(e.r, .25 * e.s), cut, dmg, push)
	for e in wide:
		if e.on and Geometry3D.get_closest_point_to_segment(e.p + Vector3(0, 4, 0), a, b).distance_to(e.p) < 12.0 * e.s:
			_raked(e, a, b, minf(G.prop_aabb(e.k).size.x, G.prop_aabb(e.k).size.z) * .5 * e.s + r, cut, dmg, push)
	for h in B.list:
		if B.row.up(h) and cut is Vector4 and Geometry3D.get_closest_point_to_segment(h.p + Vector3(0, 2, 0), a, b).distance_to(h.p + Vector3(0, 2, 0)) < h.r + r:
			storey(h, cut)


func _raked(e: Dictionary, a: Vector3, b: Vector3, r: float, cut, dmg: float, push: Vector3) -> void:
	var tall: float = maxf(.4, G.prop_aabb(e.k).end.y * e.s)
	var c := Geometry3D.get_closest_points_between_segments(a, b, e.p, e.p + Vector3(0, tall, 0))
	if c[0].distance_to(c[1]) > r:
		return
	e.hp -= dmg
	if e.hp <= 0:
		fell(e, push.normalized() if push != Vector3.ZERO else (b - a).normalized(), cut)


## a house in two, once per stroke
func storey(b: Dictionary, cut: Vector4) -> void:
	B.row.open(b)
	if b.alive > 0 and G.now - b.get("cut_at", -9.0) > .7:
		b["cut_at"] = G.now
		var was: int = b.alive
		G.net.op(1, "storey_", [b.n, cut])
		if b.alive < was:
			B.settle(b)


func storey_(i: int, cut: Vector4) -> void:
	if i < 0 or i >= B.list.size():
		return
	B.row.open(B.list[i])
	var was: bool = G.net.applying   # both computers take the same pieces off; nobody has to list them
	G.net.applying = true
	halves.storey(B.list[i], cut)
	G.net.applying = was


## the way iron goes through a thing when nobody says which
func _slant(p: Vector3, tall: float) -> Vector4:
	return halves.plane(p + Vector3(0, tall * randf_range(.25, .6), 0), Vector3(G.to(.5), 1, G.to(.5)))


func hurt_(p: Vector3, r: float, dmg: float, el: String, push: Vector3) -> void:
	var told: bool = G.net.applying   # a friend's blast: what it broke is listed separately
	if el in ["fire", "storm"]:  # fire and thunder set the land alight
		fire.spark(p, minf(r, 7.0))
	elif el in ["water", "ice"]:
		fire.douse(p, r + 1.0)
	halves.hurt(p, r, dmg, push)
	if el == "fire":
		kettles.hurt(p, r)
	if not told:
		gems.hurt(p, r, dmg)
	var l := near(p, r).filter(func(e): return e.k not in WIDE)
	for e in wide:
		if e.on and e.p.distance_to(p) < r + 12.0 * e.s:
			l.append(e)
	for e in l:
		if e.has("solid") or absf(e.p.y - p.y) > r + 7.0 * e.s and e.k not in WIDE:
			continue
		var d: float = Vector2(e.p.x - p.x, e.p.z - p.z).length()
		if e.k in WIDE and d > r * .6:
			d = _gap(e, p)
			if d > r + .3:
				continue
		var wood: bool = fire.woody(e.k)
		if el in ["fire", "storm"] and wood:
			fire.ignite(e)
		if el in ["nature", "light", "time"] and wood:
			continue
		e.hp -= dmg * (1.2 - .7 * clampf(d / maxf(r, .1), 0, 1)) * (.55 if el == "fire" and wood else (1.0 if wood else .8))
		if e.hp <= 0 and told:
			e.hp = 1.0
		elif e.hp <= 0:
			fell(e, (e.p - p + push).normalized(), edge if edge != null or el != "metal" or blunt else _slant(e.p, G.prop_aabb(e.k).end.y * e.s))
	if G.main and G.main.saga:
		G.main.saga.knock_cart(p, r, dmg)
	if G.luna and G.luna.on and p.y > 5000.0:
		G.luna.post.blast(p, r)
	for c in chests:
		if not told and c.on and c.p.distance_to(p) < r and dmg > 25:
			open_chest(c)
	for hh in hearts:
		if hh.visible and hh.global_position.distance_to(p) < r + 3.0:
			main_heart(hh, dmg)
	if told:
		G.net.blast = [p, r * 1.3, push, G.net.clock + .5]
		if el == "fire" or el == "storm":
			for b in B.by(p, r):
				if b.alive > 0 and b.p.distance_to(p) < b.r + r:
					fire.ignite_build(b, p, r)
	else:
		B.hit(p, r, dmg, push, el)


func gem_(id: int) -> void:
	gems.broke(id)


func hit_builds(p: Vector3, r: float, dmg: float, push: Vector3) -> void:
	B.hit(p, r, dmg, push)


func scatter(k: String, p: Vector3, n: int, sp: float, push := Vector3.ZERO, s := 1.0, col := Color.WHITE) -> void:
	B.scatter(k, p, n, sp, push, s, col)


func rebuild(p: Vector3, r: float) -> void:
	G.net.op(1, "rebuild_", [p, r])


func rebuild_(p: Vector3, r: float) -> void:
	B.rebuild(p, r)
	for e in marked.values():
		if (not e.on or e.get("ch", 0.0) > 0 or e.has("burn")) and Vector2(e.p.x - p.x, e.p.z - p.z).length() < r and not e.has("gone"):
			regrow_(e, r < 500)


## anything with a bit of character can be given legs
func can_wake(e: Dictionary) -> bool:
	return e.on and not e.has("solid") and not e.has("burn") and e.k not in ["tree_ancient", "seal_door", "beast_tent", "moon_gate", "wind_gate", "dragon_rib", "rug", "balloon", "redrock_0", "redrock_1", "redrock_arch", "campfire", "reeds", "lantern", "sign", "fence", "boat", "bones"]


func ignite(e: Dictionary) -> void:
	fire.ignite(e)


## a ring (or a slice of one) in which nothing is left standing. Close by, things fall; far off, they are gone
func wipe(p: Vector3, r0: float, r1: float, dir := Vector3.ZERO, ca := -1.0) -> void:
	G.net.op(1, "wipe_", [p, r0, r1, dir, ca])


func wipe_(p: Vector3, r0: float, r1: float, dir: Vector3, ca: float) -> void:
	var me: Vector3 = G.player.global_position
	var c := _cell(p)
	var n := int(ceil(minf(r1, 460.0) / 8.0)) + 1
	var show := 0
	need(p, minf(r1, 460.0) + 16.0)
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			var l := sqrt(float(x * x + z * z)) * 8.0
			if l > r1 + 12.0 or l < r0 - 12.0:
				continue
			for e in grid.get(c + Vector2i(x, z), []):
				if not e.on or e.has("solid"):
					continue
				var d := Vector3(e.p.x - p.x, 0, e.p.z - p.z)
				var q := d.length()
				if q > r1 or q < r0 - 3.0 or ca > -1.0 and q > 1.0 and (d / q).dot(dir) < ca:
					continue
				if show < 7 and e.p.distance_squared_to(me) < 12000.0:
					show += 1
					fell_(e, d / maxf(q, .1))
				else:
					vanish_(e)


func vanish(e: Dictionary) -> void:
	G.net.note(1, "vanish_id", [e.id])
	vanish_(e)


func vanish_(e: Dictionary) -> void:
	e.on = false
	upd(e)
	if e.k in WIDE or e.k in HULL:
		_frame(e)


## the true shape of a gate or an arch, for walking under and for being hit
func _frame(e: Dictionary) -> void:
	if e.on and not e.has("body"):
		var key = "frame_" + e.k
		if not G.mats.has(key):
			G.mats[key] = G.mesh(("hull_" if e.k.begins_with("titanwood") else "") + e.k).get_faces()
		var ks := "%s_%.2f" % [key, e.s]
		var sh: ConcavePolygonShape3D = G.mats.get(ks)
		if sh == null:
			var f: PackedVector3Array = Transform3D(Basis.from_scale(Vector3.ONE * e.s), Vector3.ZERO) * G.mats[key]
			sh = ConcavePolygonShape3D.new()
			sh.set_faces(f)
			if e.k.begins_with("titanwood"):
				G.mats[ks] = sh
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = sh
		b.add_child(c)
		b.collision_layer = 1
		b.collision_mask = 0
		add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, e.ry), e.p)
		e["body"] = b
	elif not e.on and e.has("body"):
		e.body.queue_free()
		e.erase("body")


## how far the stone of it is from here
func _gap(e: Dictionary, p: Vector3) -> float:
	var x := Transform3D(Basis(Vector3.UP, e.ry).scaled(Vector3.ONE * e.s), e.p)
	var q: Vector3 = x.affine_inverse() * p
	var key = "frame_" + e.k
	if not G.mats.has(key):
		G.mats[key] = G.mesh(e.k).get_faces()
	var best := 1e9
	for v in G.mats[key]:
		best = minf(best, v.distance_squared_to(q))
	return sqrt(best) * e.s


func fell(e: Dictionary, dir: Vector3, cut = null) -> void:
	if e.on and not e.has("solid"):
		G.net.note(1, "fell_id", [e.id, dir, cut], not G.net.applying)
		fell_(e, dir, cut)


func fell_(e: Dictionary, dir: Vector3, cut = null) -> void:
	if not e.on:
		return
	var ch: float = e.get("ch", 0.0)
	vanish_(e)
	var trunk: bool = fire.woody(e.k) and TREE[e.k][4] == 1 or e.k in ["tree_ash", "cactus", "totem", "tree_ancient"]
	var dark := Color.WHITE.lerp(Color(.10, .08, .09), ch)
	if cut is Vector4 and halves.prop(e, cut, dir):
		Sfx.at("treefall" if trunk else "slash", e.p, -4, 1.0 if trunk else 1.4)
		_loot(e, trunk, ch)
		return
	if trunk:
		var n := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = G.prop_mesh(e.k, 0.0)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_custom_data(0, Color(ch, e.get("em", 0.0), 0, 0))
		n.multimesh = mm
		add_child(n)
		n.global_transform = Transform3D(Basis(Vector3.UP, e.ry).scaled(Vector3.ONE * e.s), e.p)
		dir.y = 0
		if dir.length() < .1:
			dir = Vector3.RIGHT
		var ax := Vector3.UP.cross(dir.normalized()).normalized()
		var b0 := n.global_transform.basis
		Sfx.at("treefall", e.p, 2)
		var tall: float = G.prop_aabb(e.k).size.y * e.s
		var tip_f := func(a): n.global_transform.basis = Basis(ax, a) * b0
		var tw := create_tween()
		tw.tween_method(tip_f, 0.0, 1.45, .8 + tall * .06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			var mid: Vector3 = e.p + dir.normalized() * tall * .5
			if ch < .5:
				G.fx.burst(mid, "nature", 26, 5.0, .35, 1.2, 2)
			else:
				G.fx.puffs(mid, 1.6, "fire", 8, 1.4, Color(.16, .14, .16), 1.0, .05)
			G.fx.dust(mid, 1.2 + tall * .2)
			Sfx.at("boom_s", mid, -8, .7)
			scatter("p_beam", e.p + Vector3(0, .6, 0) + dir.normalized() * tall * .3, 5, 4.0, dir * 3.0, e.s, dark)
			n.queue_free())
	elif fire.woody(e.k) or e.k == "cactus_b":
		G.fx.burst(e.p + Vector3(0, .5, 0), "nature", 18, 4.0, .28, .9, 2)
		if e.k in ["stall", "stall_0", "stall_1", "wagon"]:
			var cloth: Color = {"stall": Color(1.3, .95, .5), "stall_0": Color(1.0, .5, .5), "stall_1": Color(.6, .8, 1.3)}.get(e.k, Color(.9, .5, 1.1))
			scatter("p_beam", e.p + Vector3(0, 1, 0), 12, 5.0, dir * 4.0, 1.4, dark)
			scatter("p_twall", e.p + Vector3(0, 2, 0), 3, 4.0, dir * 4.0, .8, cloth * dark)
			scatter("p_shingle", e.p + Vector3(0, 1, 0), 6, 5.0, dir * 4.0, 1.2, cloth * dark)
			G.fx.dust(e.p + Vector3(0, .6, 0), 2.0)
			Sfx.at("rubble", e.p, 2, 1.3)
		if e.k in ["barrel", "crate", "fence", "sign", "log", "stump", "boat", "trough", "bench", "scarecrow", "flagpole", "ship"]:
			scatter("p_beam", e.p + Vector3(0, .5, 0), 30 if e.k == "ship" else 5, 9.0 if e.k == "ship" else 4.0, dir * 3.0, 2.0 if e.k == "ship" else .7, dark)
			Sfx.at("bones", e.p, 2, .7)
	else:
		Sfx.at("rubble", e.p, 2)
		var big: bool = e.k.begins_with("redrock") or e.k.begins_with("crag") or e.k in ["menhir", "obelisk", "statue", "pillar", "basalt", "colossus", "colossus_hand", "dragon_skull", "dragon_rib", "moon_gate", "seal_door", "orrery", "fountain", "owl", "knight", "mush_house", "beast_tent"]
		var ice: bool = e.k == "icerock"
		var col: Color = Color("b85a48") if e.k.begins_with("redrock") else (Color(.5, .9, 1.5) if ice else (Color(.4, .36, .42) if e.k == "basalt" else Color.WHITE))
		scatter("p_stone0", e.p + Vector3(0, 1.5 if big else .5, 0), 22 if big else 8, 8.0 if big else 5.0, dir * 4, 2.0 if big else .8, col)
		G.fx.dust(e.p + Vector3(0, 1, 0), 3.6 if big else 1.6)
	_loot(e, trunk, ch)


func _loot(e: Dictionary, trunk: bool, ch: float) -> void:
	if trunk:
		if ch < .5 and G.player and G.player.global_position.distance_to(e.p) < 90:
			if randf() < .6:
				drop("heartwood", e.p + Vector3(0, 1, 0))
			if randf() < .22:
				drop(["oakheart", "honeycomb", "goldleaf"].pick_random() if e.k != "cactus" else "cactusfruit", e.p + Vector3(0, 1, 0))
	elif fire.woody(e.k) or e.k == "cactus_b":
		if e.k in ["log", "stump"]:
			drop("heartwood", e.p + Vector3(0, 1, 0))
		elif e.k in ["barrel", "crate"] and randf() < .5:
			if randf() < .5: drop_gold(randi_range(4, 12), e.p + Vector3(0, .6, 0))
			else: drop(rare_ing(-.1), e.p + Vector3(0, .8, 0))
	elif randf() < .4:
		drop("frostfern" if e.k == "icerock" else ["rumblestone", "rumblestone", "stormquartz", "ironroot"].pick_random(), e.p + Vector3(0, 1, 0))


func regrow(e: Dictionary, show := true) -> void:
	G.net.note(1, "regrow_id", [e.id, show])
	regrow_(e, show)


func regrow_(e: Dictionary, show := true) -> void:
	e.on = true
	halves.gone(e.id, show)
	e.erase("burn")
	e["ch"] = 0.0
	e["em"] = 0.0
	burning.erase(e)
	marked.erase(e.id)
	e.hp = float(TREE[e.k][0]) * e.s
	cust(e)
	if e.k in WIDE or e.k in HULL:
		_frame(e)
	if not show:
		upd(e)
		return
	var s: float = e.s
	var tw := create_tween()
	var grow_f := func(v):
		e.s = s * v
		upd(e)
	tw.tween_method(grow_f, .05, 1.0, .9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## each morning the land quietly mends itself wherever you are not looking
func new_day() -> void:
	if G.net.client:
		return
	var l := PackedInt32Array()
	for e in marked.values():
		if (not e.on or e.get("ch", 0.0) > .1) and not e.has("gone") and G.net.gap(e.p) > 110 and G.terrain.h(e.p.x, e.p.z) > e.p.y - 1.2:      # (nothing grows back in mid-air)
			regrow_(e, false)
			l.append(e.id)
	if l.size() > 0:
		G.net.note(1, "regrow_all", [l])

func main_heart(hh: Node3D, dmg: float) -> void:
	if G.duel.on:
		return
	var hp: float = hh.get_meta("hp")
	if hp <= 0:
		return
	var guard := 0
	for c in G.creatures:
		if c.guard == hh:
			guard += 1
	if G.net.client:   # the host counts the cracks
		if guard == 0:
			G.fx.text(hh.global_position + Vector3(0, 5, 0), str(int(dmg)), Color("ff8ad8"), 1.0)
			return
	if guard > 0:
		if randf() < .1:
			G.ui.toast("The heart is shielded by its guardians", Color("ff7ac8"))
		return
	hp -= dmg
	hh.set_meta("hp", hp)
	G.fx.text(hh.global_position + Vector3(0, 5, 0), str(int(dmg)), Color("ff8ad8"), 1.0)
	if hp <= 0:
		G.main.cleanse(hh)


# ------------------------------------------------------------ ingredients that really grow
func _sow() -> void:
	var T = G.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for id in D.ING:
		var where: String = D.ING[id][2]
		if where == "" or not GROW.has(id):
			continue
		for b in where.split(" "):
			if not sow_by.has(b):
				sow_by[b] = []
			sow_by[b].append([id, [6.4, 3.4, 1.8, .75, .32][D.ING[id][1]]])
	for i in 6:  # starter patch beside the hut
		plant(["embercap", "dewbell", "sunpetal", "skyfeather", "oakheart", "nightshade"][i], T.at(Vector3(9 + i * 2.6, 0, 11 + (i % 2) * 3.4)), rng)


## 128 m of country gets its flowers and herbs when somebody first comes near. Always the same ones
func _sow_square(x: int, z: int) -> void:
	sown[z * 64 + x] = true
	var T = G.terrain
	var o := Vector3(x * 128 - 4096.0, 0, z * 128 - 4096.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = z * 64 + x + 991
	var bs := {}
	for q in [Vector2(20, 20), Vector2(108, 20), Vector2(64, 64), Vector2(20, 108), Vector2(108, 108)]:
		bs[T.biome_at(o.x + q.x, o.z + q.y)] = true
	for b in bs:
		for q in sow_by.get(b, []):
			var n: float = q[1]
			for i in int(n) + (1 if rng.randf() < n - int(n) else 0):
				var p := o + Vector3(rng.randf() * 128.0, 0, rng.randf() * 128.0)
				if T.biome_at(p.x, p.z) != b:
					continue
				p.y = T.h(p.x, p.z)
				if p.y > .8 and T.water.stands(p.x, p.z) < p.y - .1 and T.normal(p.x, p.z).y > .8 and T.dist_path(p) > 2.0:
					plant(q[0], p, rng)


func plant(id: String, p: Vector3, rng: RandomNumberGenerator) -> void:
	var g: Array = GROW[id]
	var h := 0.0
	var tr = null
	var ry := rng.randf() * TAU
	if g[2] == "tree":  # hives hang on real trunks
		var best = null
		for e in near(p, 14.0):
			if e.k.begins_with("tree") and TREE[e.k][4] == 1 and (best == null or e.p.distance_to(p) < best.p.distance_to(p)):
				best = e
		if best == null:
			return
		p = best.p + Vector3(cos(ry), 0, sin(ry)) * (best.r * .55 + .12)
		h = 1.75
		tr = best
	else:
		for e in near(p, .7):
			if e.r > 0:
				p += Vector3(cos(ry), 0, sin(ry)) * (e.r + 1.2)
				p.y = G.terrain.h(p.x, p.z)
	var it := {"id": id, "u": wild.size(), "p": p, "h": h, "ry": ry, "on": true, "re": 0.0, "n": null, "y0": p.y, "tr": tr, "h0": h, "c": Vector2i(int(floor(p.x / 32.0)), int(floor(p.z / 32.0)))}
	wild.append(it)
	if not wgrid.has(it.c):
		wgrid[it.c] = []
	wgrid[it.c].append(it)


## where a growing thing belongs, as the land is now
func _foot(it: Dictionary) -> void:
	if it.tr != null and it.tr.on:
		it.h = it.h0
		it.p.y = it.y0
		return
	it.h = 0.0
	var y: float = G.terrain.h(it.p.x, it.p.z)
	it.p.y = maxf(y, G.terrain.pond(it.p.x, it.p.z, it.p.y)) if y < it.y0 - .3 else y


## what it stood on is gone: down it goes
func _come_down(it: Dictionary) -> void:
	var y0: float = it.p.y + it.h
	_foot(it)
	var y1: float = it.p.y + it.h
	var node: Node3D = it.n
	var land := func():
		if is_instance_valid(node) and it.n == node and it.on:
			node.queue_free()
			it.n = _wild_node(it)
			shown[it.u] = it
	if y1 > y0 - .2:
		land.call()
		return
	var tw := node.create_tween()
	tw.tween_property(node, "position:y", y1, sqrt((y0 - y1) / 11.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(land)


## the ground changed here. Whatever rested on it is looked at in a moment
func stirred(rc: Rect2i) -> void:
	for q in loose:
		if q.encloses(rc):
			return
	loose.append(rc)


func _unfloat() -> void:
	if hush:
		return
	var l := loose
	loose = []
	var H: int = G.terrain.H
	var inside := func(p: Vector3) -> bool:
		for rc in l:
			if rc.has_point(Vector2i(int(p.x) + H, int(p.z) + H)):
				return true
		return false
	if l.size() > 0:
		for it in shown.values():
			if it.n != null and it.on and inside.call(it.p):
				_come_down(it)
		for c in chests:
			if c.ground and inside.call(c.p):
				var y: float = G.terrain.under(c.p.x, c.p.z, c.p.y + .3)
				var fall: float = c.p.y - y
				c.p.y = y
				if fall > .2:
					var tw := create_tween()
					tw.tween_property(c.n, "position:y", y, sqrt(fall / 11.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				elif fall < -.05:
					c.n.position.y = y
		halves.stir(inside)
		if not G.net.client:   # trees and rocks as well
			for b in B.list:   # a house whose hill has left
				if B.row.up(b) and inside.call(b.p) and B.sunk(b):
					B.row.open(b)
					B.settle(b)
			var n := 0
			for rc in l:
				var m := Vector3(rc.position.x + rc.size.x * .5 - H, 0, rc.position.y + rc.size.y * .5 - H)
				for e in near(m, maxf(rc.size.x, rc.size.y) * .75 + 1.0):
					if not e.has("solid") and G.terrain.h(e.p.x, e.p.z) < e.p.y - 1.5:
						n += 1
						if n < 9:
							fell(e, Vector3(G.to(1), 0, G.to(1)))
						else:
							vanish(e)
	for it in shown.values():   # a hive whose tree fell
		if it.n != null and it.on and it.h > 0 and it.tr != null and not it.tr.on:
			_come_down(it)


func _wild_node(it: Dictionary) -> Node3D:
	var g: Array = GROW[it.id]
	_foot(it)
	var n := Node3D.new()
	add_child(n)
	n.position = it.p + Vector3(0, it.h, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(it.p.x * 31 + it.p.z * 17)
	var host := Node3D.new()
	host.name = "host"
	n.add_child(host)
	match g[2]:
		"rock":
			var r: Node3D = G.model("rock_0")
			r.scale = Vector3(.62, .42, .62)
			r.position.y = -.12
			host.add_child(r)
		"bush":
			var r: Node3D = G.model("bush")
			r.scale = Vector3.ONE * .95
			host.add_child(r)
		"nest":
			for i in 9:
				var r: Node3D = G.model("bush_dry")
				if i > 0:
					r.free()
					break
				r.scale = Vector3(.55, .16, .55)
				host.add_child(r)
	var pick := Node3D.new()
	pick.name = "pick"
	n.add_child(pick)
	for i in g[0]:
		var m: Node3D = G.model("i_" + it.id)
		pick.add_child(m)
		var a: float = it.ry + i * TAU / g[0]
		var rr: float = 0.0 if g[0] == 1 else .30 + rng.randf() * .16
		var y := 0.0
		match g[2]:
			"rock": rr *= .8; y = .22 - rr * .22
			"bush": rr = .52; y = .30 + .22 * (i % 2)
			"nest": rr *= .45; y = .04
			"tree": rr = 0.0
		var q := Vector3(cos(a) * rr, 0, sin(a) * rr)
		if g[2] != "tree":
			q.y = G.terrain.h(it.p.x + q.x, it.p.z + q.z) - it.p.y + y - .03
		m.position = q
		m.rotation = Vector3(rng.randf_range(-.12, .12), rng.randf() * TAU if g[2] != "tree" else -it.ry + PI / 2, rng.randf_range(-.12, .12))
		m.scale = Vector3.ONE * g[1] * rng.randf_range(.8, 1.15)
	if D.ING[it.id][1] >= 2:
		G.fx.glint(pick, int(D.ING[it.id][1]))
	pick.visible = it.on
	return n


## the closest thing to pick within reach
func pickable(p: Vector3, r := 2.3):
	var best = null
	var c := Vector2i(int(floor(p.x / 32.0)), int(floor(p.z / 32.0)))
	for z in range(-1, 2):
		for x in range(-1, 2):
			for it in wgrid.get(c + Vector2i(x, z), []):
				if it.on:
					var d: float = (it.p + Vector3(0, it.h * .5, 0)).distance_to(p)
					if d < r:
						r = d
						best = it
	return best


func pluck(it: Dictionary) -> void:
	if not it.on:
		return
	it.on = false
	it.re = G.now + randf_range(240, 420)
	var rar: int = D.ING[it.id][1]
	var top: Vector3 = it.p + Vector3(0, it.h + .5, 0)
	Sfx.at("pluck", top, 0, randf_range(.92, 1.1))
	Sfx.ui("pickup" if rar < 2 else "pickup_rare", -7, 1.0 + G.player.streak() * .05)
	G.fx.burst(top, D.ING[it.id][3], 10 + rar * 8, 3.0, .2, .7, 2 if rar < 2 else 1)
	if it.n:
		var pk: Node3D = it.n.get_node("pick")
		var k := 0
		for m in pk.get_children():
			if m is GPUParticles3D or not m is Node3D:
				continue
			var tw := create_tween()
			tw.tween_interval(k * .05)
			tw.tween_property(m, "global_position", m.global_position + Vector3(0, .8, 0), .16).set_ease(Tween.EASE_OUT)
			tw.tween_property(m, "global_position", G.player.mid(), .16).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(m, "scale", Vector3.ONE * .1, .16)
			k += 1
		var node: Node3D = it.n
		var tw2 := create_tween()
		tw2.tween_interval(.5)
		tw2.tween_callback(func():
			if is_instance_valid(node):
				node.queue_free()
				if it.n == node:
					it.n = null
					shown.erase(it.u))
	var n := 1 + (1 if randf() < G.stats.luck * .08 else 0)
	if GROW[it.id][0] >= 3:
		n += 1 if randf() < .5 else 0
	G.player.streak_n = mini(12, G.player.streak_n + 1)
	G.player.streak_t = 6.0
	G.player.reach_t = .45
	G.add_ing(it.id, n)


func _wild_tick() -> void:
	if G.luna != null and (G.luna.on or G.luna.hid):
		return
	var p: Vector3 = G.player.cam.global_position
	var c := Vector2i(int(floor(p.x / 32.0)), int(floor(p.z / 32.0)))
	var made := 0
	for q in [Vector2(0, 0), Vector2(100, 0), Vector2(-100, 0), Vector2(0, 100), Vector2(0, -100), Vector2(80, 80), Vector2(-80, 80), Vector2(80, -80), Vector2(-80, -80)]:
		var sx := int(p.x + q.x + 4096.0) >> 7
		var sz := int(p.z + q.y + 4096.0) >> 7
		if sx >= 0 and sz >= 0 and sx < 64 and sz < 96 and not sown.has(sz * 64 + sx):
			_sow_square(sx, sz)
			break
	for z in range(-3, 4):
		for x in range(-3, 4):
			for it in wgrid.get(c + Vector2i(x, z), []):
				if not it.on and it.re < G.now and it.p.distance_to(p) > 45:
					it.on = true
				if it.on and it.n == null and it.p.distance_to(p) < 80 and made < 5:
					it.n = _wild_node(it)
					shown[it.u] = it
					made += 1
	for it in shown.values():
		if it.n == null:
			shown.erase(it.u)
		elif it.p.distance_to(p) > 95:
			it.n.queue_free()
			it.n = null
			shown.erase(it.u)
	if G.player.has_side("vortex"):  # a vortex brew does the picking for you
		var it = pickable(G.player.global_position, 7.0)
		if it:
			pluck(it)


# ------------------------------------------------------------ loose loot
func add_item(id: String, p: Vector3, vel := Vector3.ZERO) -> Dictionary:
	var it := {"id": id, "p": p, "n": null, "v": vel, "t": randf() * 6.0, "pull": false}
	items.append(it)
	if items.size() > 160:
		if items[0].n:
			items[0].n.queue_free()
		items.pop_front()
	return it


func drop(id: String, p: Vector3) -> void:
	add_item(id, p, Vector3(G.to(3), 6.0, G.to(3)))


func drop_gold(n: int, p: Vector3) -> void:
	for i in clampi(n / 4, 1, 12):
		var it := add_item("gold", p, Vector3(G.to(4), randf_range(5, 9), G.to(4)))
		it["amt"] = maxi(1, n / clampi(n / 4, 1, 12))

func add_chest(p: Vector3, tier: int) -> void:
	var n := _static("chest", p, randf() * TAU, 1.1)
	var l: Node3D = G.model("chest_lid")
	l.position = Vector3(0, .48, -.28)
	for c in l.get_children():
		c.position += Vector3(0, -.48, .28)
	n.add_child(l)
	chests.append({"n": n, "lid": l, "p": p, "tier": tier, "on": true, "ground": absf(p.y - G.terrain.h(p.x, p.z)) < .6})


func open_chest(c: Dictionary) -> void:
	if not c.on:
		return
	c.on = false
	var tw := create_tween()
	tw.tween_property(c.n, "scale", Vector3(1.35, .85, 1.35), .12)
	tw.tween_property(c.n, "scale", Vector3.ONE * 1.1, .3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c.lid, "rotation:x", -1.9, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.at("chest", c.p, 2)
	G.fx.burst(c.p + Vector3(0, .8, 0), "light", 40, 7, .3, 1.1, 1)
	G.fx.ring(c.p, 3.0, "light")
	var by := []
	for i in 3 + c.tier:
		by.append(rare_ing(.15 * c.tier + G.stats.luck * .05))
	for id in by:
		drop(id, c.p + Vector3(0, 1, 0))
	drop_gold(12 * c.tier + randi() % 14, c.p + Vector3(0, 1, 0))
	if not G.sandbox and randf() < [0.0, .06, .20, .50][clampi(c.tier, 0, 3)]:      # what a legend is brewed with
		drop("scroll", c.p + Vector3(0, 1, 0))
	if randf() < .35 + .2 * c.tier:
		G.give_hint()


func rare_ing(luck: float) -> String:
	var r := randf() - luck
	var want := 0 if r > .55 else (1 if r > .2 else (2 if r > -.06 else (3 if r > -.35 else 4)))
	var l := []
	for id in D.ING:
		if D.ING[id][1] == want:
			l.append(id)
	return l.pick_random()


func _items(dt: float) -> void:
	var pl: Vector3 = G.player.global_position + Vector3(0, .6, 0)
	var far: float = 9.0 if G.player.has_side("vortex") else 4.0
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]
		var d: float = it.p.distance_to(pl)
		if d > 130.0:
			if it.n:
				it.n.queue_free()
			items.remove_at(i)
			continue
		if it.n == null:
			if it.id == "gold":
				it.n = MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = .16; cm.bottom_radius = .16; cm.height = .05; cm.radial_segments = 14; cm.rings = 0
				it.n.mesh = cm
				it.n.material_override = G.fx.gold_mat()
			elif it.id in ["crystal", "scroll"]:
				it.n = gems.call(it.id)
				G.fx.glint(it.n, 3 if it.id == "crystal" else 4)
			else:
				it.n = G.model("i_" + it.id)
				if D.ING[it.id][1] >= 1:
					G.fx.glint(it.n, int(D.ING[it.id][1]))
			add_child(it.n)
			it.n.scale = Vector3.ONE * (1.0 if it.id in ["gold", "scroll"] else .55 if it.id == "crystal" else 1.6)
			it.n.rotation = Vector3(G.to(.3), randf() * TAU, G.to(.3))
		it.t += dt
		if it.has("deck") and not it.pull:      # on something that flies: it goes where that goes
			if is_instance_valid(it.deck) and it.deck.collision_layer == 1:
				it.p = it.deck.global_transform * it.at
			else:
				it.erase("deck")
		elif it.v == Vector3.ZERO and not it.pull:   # still something under it?
			it["ck"] = it.get("ck", randf() * .2) - dt
			if it.ck < 0:
				it.ck = .2
				var y: float = maxf(G.terrain.under(it.p.x, it.p.z, it.p.y + .3), G.terrain.pond(it.p.x, it.p.z, it.p.y))
				if it.p.y > y + .12:      # a tower, a roof, a bridge
					y = maxf(y, G.terrain.built(it.p, .3, .5))
				if it.p.y > y + .12:
					it.v.y = -.01
				elif it.p.y < y:
					it.p.y = y
		if it.v != Vector3.ZERO:
			it.v.y -= 20.0 * dt
			var hit: Dictionary = G.terrain.struck(it.p, it.p + it.v * dt)
			if hit.is_empty():
				it.p += it.v * dt
			elif hit.normal.y > .45:
				it.p = hit.position + hit.normal * .02
				it.v = Vector3.ZERO if it.v.y > -4 else Vector3(it.v.x * .5, -it.v.y * .4, it.v.z * .5)
				if hit.collider != null and hit.collider.has_meta("deck"):
					it.v = Vector3.ZERO
					it["deck"] = hit.collider
					it["at"] = hit.collider.global_transform.affine_inverse() * it.p
			else:      # a wall, or a ceiling
				it.p = hit.position + hit.normal * .06
				it.v = it.v.bounce(hit.normal) * .35
			it.n.rotate_y(dt * 5.0)
			var g: float = maxf(G.terrain.under(it.p.x, it.p.z, it.p.y), G.terrain.pond(it.p.x, it.p.z, it.p.y))
			if it.p.y < g and it.v.y < 0:
				it.p.y = g
				it.v = Vector3.ZERO if it.v.y > -4 else Vector3(it.v.x * .5, -it.v.y * .4, it.v.z * .5)
		elif d < (14.0 if it.id in ["crystal", "scroll"] else far) and it.t > .7:
			it.pull = true
		if it.pull:
			it.v = Vector3.ZERO
			it["sp"] = it.get("sp", 5.0) + 38.0 * dt
			it.p = it.p.move_toward(pl, it.sp * dt)
			if it.p.distance_to(pl) < .5:
				it.n.queue_free()
				items.remove_at(i)
				if it.id == "gold":
					G.gold += it.amt
					Sfx.ui("coin", -10, randf_range(.95, 1.15))
					G.changed.emit()
				elif it.id == "crystal":
					G.crystals += 1
					G.ui.toast("Mana crystal. You have %d" % G.crystals, Color("8af0ff"))
					Sfx.ui("pickup", -5, 1.2)
					G.changed.emit()
				elif it.id == "scroll":
					G.scrolls += 1
					G.ui.toast("Legendary scroll! You have %d" % G.scrolls, Color("ffd23a"))
					Sfx.ui("pickup_rare", -2)
					G.changed.emit()
				else:
					var rar: int = D.ING[it.id][1]
					Sfx.ui("pickup" if rar < 2 else "pickup_rare", -7, 1.0 + G.player.streak() * .05)
					G.fx.burst(it.p, D.ING[it.id][3], 10 + rar * 8, 3.5, .2, .6, 1)
					G.add_ing(it.id, 1)
				continue
		it.n.position = it.p + Vector3(0, {"gold": .10, "crystal": .45, "scroll": .5}.get(it.id, .06), 0)


func _process(dt: float) -> void:
	if G.player == null:
		return
	dt *= G.ts
	_follow(get_process_delta_time())
	_items(dt if G.ts > .05 else get_process_delta_time())
	wild_t -= get_process_delta_time()
	if wild_t < 0:
		wild_t = .12
		_wild_tick()
	loose_t -= get_process_delta_time()
	if loose_t < 0:
		loose_t = .25
		_unfloat()
	if beacon:
		beacon.rotation.y = G.now * .5
		var sm: StandardMaterial3D = beacon.get_meta("beam")
		sm.albedo_color.a = .10 * smoothstep(.2, .7, G.main.sky.night_k if G.main.sky else 0.0)
	fall_t -= dt
	if fall_t < 0:
		fall_t = .16
		for q in falls:
			var far_: float = q.p.distance_to(G.player.global_position)
			if far_ > 1400.0 and q.gone == q.to:
				continue
			fall_i += 1
			if fall_i % 5 == 0:      # does it still have something to run over?
				q.to = 0.0
				for a in q.pts:
					if G.terrain.dug_at(a) > 2.6:
						q.to = 1.0
			if q.gone != q.to:
				q.gone = move_toward(q.gone, q.to, .16 / 1.6)
				q.m.material_override.set_shader_parameter("gone", q.gone)
				q.m.visible = q.gone < .99
				q.au.volume_db = -7.0 + linear_to_db(maxf(.0001, 1.0 - q.gone))
			if far_ < 130 and q.gone < .3:
				G.fx.puffs(q.p + Vector3(G.to(4), .3, G.to(3)), 2.2, "water", 1, 1.6, Color(.86, .95, 1.0), 1.4, .05)


## the lava p is standing in, if any: [x, z, 1, surface height]. The way out is away from x, z
func lava_at(p: Vector3):
	var T = G.terrain
	var y: float = T.lava.level(p.x, p.z)
	if y < -90 or p.y > y - .06 or p.y < y - 14.0:
		return null
	if T.caves.top.size() > 0 and T.pond(p.x, p.z) > y:
		return null
	var out := T.normal(p.x, p.z) as Vector3
	for r in [1.5, 3.0, 5.0, 8.0, 13.0, 20.0, 30.0]:
		for i in 8:
			var d := Vector3(cos(i * PI / 4), 0, sin(i * PI / 4))
			if T.lava.level(p.x + d.x * r, p.z + d.z * r) < -90:
				return [p.x - d.x, p.z - d.z, 1.0, y]
	return [p.x - out.x, p.z - out.z, 1.0, y]


func crater(up: float) -> Vector3:
	return Vector3(LAVA_P.x, LAVA_Y + up, LAVA_P.y)


func in_lava(p: Vector3) -> bool:
	return lava_at(p) != null
