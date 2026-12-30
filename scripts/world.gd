extends Node3D
## Trees, rocks, growing ingredients, chests and everything that stands in the land.
## kind: [toughness, scale, trunk radius, detail distance, has a light far version]
const TREE := {
	"tree_oak": [70, 1.0, .5, 85, 1], "tree_oak2": [80, 1.0, .55, 85, 1], "birch": [50, 1.0, .3, 85, 1], "birch_gold": [50, 1.0, .3, 85, 1], "maple": [70, 1.0, .5, 85, 1], "tree_tall": [110, 1.15, .6, 95, 1], "tree_blossom": [60, .95, .5, 85, 1], "tree_autumn": [70, 1.0, .5, 85, 1],
	"tree_pine": [80, 1.15, .45, 85, 1], "tree_snow": [80, 1.15, .45, 85, 1], "tree_dead": [60, 1.0, .5, 85, 1], "tree_ash": [50, 1.0, .45, 85, 1], "palm": [50, 1.0, .4, 85, 1], "mushtree": [55, 1.1, .5, 85, 1], "willow": [80, 1.1, .6, 85, 1], "mangrove": [70, 1.0, .8, 85, 1],
	"kapok": [200, 1.1, 1.0, 120, 1], "fernpalm": [40, 1.0, .3, 85, 1], "acacia": [60, 1.15, .45, 85, 1], "cactus": [50, .85, .45, 85, 1], "cactus_b": [40, .9, .7, 110, 0],
	"bush": [18, 1.0, .0, 110, 0], "bush_red": [18, 1.0, .0, 110, 0], "bush_dry": [12, 1.0, .0, 110, 0], "reeds": [6, 1.0, .0, 75, 0], "log": [40, 1.0, .5, 120, 0], "stump": [40, 1.0, .45, 110, 0], "bones": [120, 1.2, .0, 220, 0],
	"rock_0": [110, 1.1, .9, 170, 0], "rock_1": [130, 1.2, 1.1, 170, 0], "rock_2": [120, 1.0, 1.0, 170, 0], "mushrock": [110, 1.0, 1.0, 130, 0], "basalt": [160, 1.3, 1.3, 200, 0], "icerock": [90, 1.1, 1.0, 170, 0],
	"colossus": [2600, 1.6, 3.3, 520, 0], "colossus_hand": [900, 1.6, 1.4, 420, 0], "beast_tent": [900, 1.0, 0.0, 420, 0], "dragon_skull": [1400, 1.0, 1.9, 420, 0], "dragon_rib": [500, 1.0, 0.0, 420, 0], "moon_gate": [900, 1.0, 0.0, 420, 0], "seal_door": [99999, 1.0, 0.0, 700, 0],
	"mush_house": [500, 1.0, 1.9, 320, 0], "wagon": [160, 1.0, 1.4, 200, 0], "stall_0": [70, 1.0, .8, 190, 0], "stall_1": [70, 1.0, .8, 190, 0], "rug": [10, 1.0, 0.0, 90, 0], "pots": [14, 1.0, .5, 120, 0], "banner": [24, 1.0, .1, 190, 0], "brazier": [60, 1.0, .5, 200, 0], "toro": [120, 1.0, .5, 190, 0],
	"wind_gate": [320, 1.0, 0.0, 380, 0], "orrery": [500, 1.0, 1.0, 380, 0], "fountain": [500, 1.0, 2.9, 260, 0], "owl": [300, 1.0, .8, 260, 0], "knight": [900, 1.0, 1.7, 420, 0], "balloon": [140, 1.0, .8, 520, 0],
	"crag_0": [520, 1.0, 1.9, 190, 1], "crag_1": [560, 1.0, 2.0, 210, 1], "crag_2": [480, 1.0, 2.3, 190, 1],
	"stall": [150, 1.0, 0.0, 220, 0],
	"c_wheat": [5, 1.0, .0, 85, 0], "c_cabbage": [5, 1.0, .0, 70, 0], "c_pumpkin": [8, 1.0, .0, 80, 0], "c_corn": [5, 1.0, .0, 90, 0], "scarecrow": [18, 1.0, .1, 110, 0], "trough": [30, 1.0, .5, 100, 0],
	"planter": [40, 1.0, .5, 110, 0], "bench": [24, 1.0, .4, 90, 0], "flagpole": [60, 1.0, .12, 260, 0], "ship": [420, 1.0, 2.2, 520, 0],
	"redrock_0": [420, 1.0, 2.6, 190, 1], "redrock_1": [420, 1.0, 3.2, 190, 1], "redrock_arch": [600, 1.0, 0.0, 230, 1], "tree_ancient": [900, 1.35, 1.6, 260, 1],
	"fence": [15, 1.0, .0, 110, 0], "tomb": [40, 1.0, .4, 110, 0], "lantern": [30, 1.0, .12, 130, 0], "tent": [30, 1.1, .0, 170, 0], "campfire": [40, 1.0, .5, 90, 0], "barrel": [16, 1.0, .4, 100, 0], "crate": [16, 1.0, .5, 100, 0], "sign": [18, 1.0, .1, 110, 0],
	"statue": [200, 1.2, .8, 220, 0], "pillar": [180, 1.1, .6, 240, 0], "pillar_b": [140, 1.1, .6, 200, 0], "menhir": [220, 1.4, .8, 240, 0], "obelisk": [240, 1.4, .8, 300, 0], "totem": [70, 1.1, .4, 180, 0], "boat": [40, 1.2, .0, 170, 0], "haybale": [24, 1.0, .7, 120, 0], "well": [120, 1.0, .95, 160, 0],
}
## how each ingredient grows: [how many together, size, where it sits]
const GROW := {
	"embercap": [3, 1.5, ""], "dewbell": [3, 1.6, ""], "sunpetal": [4, 1.6, ""], "skyfeather": [1, 1.7, ""], "oakheart": [3, .9, "nest"], "rumblestone": [2, 1.7, "rock"], "frostfern": [3, 1.7, ""], "stormquartz": [3, 1.7, "rock"], "nightshade": [3, 1.6, ""], "moonflower": [3, 1.7, ""],
	"ironroot": [2, 1.8, ""], "bloodberry": [4, 1.0, "bush"], "voidpearl": [1, 1.9, ""], "clocksnail": [2, 1.5, ""], "honeycomb": [1, 1.7, "tree"], "pixiestool": [3, 1.6, ""], "dragonscale": [2, 1.8, "nest"], "magmabloom": [2, 2.0, ""], "starshard": [1, 2.3, "rock"], "ghostlily": [2, 1.8, ""],
	"tidecoral": [2, 1.8, ""], "cloudpuff": [3, 1.6, ""], "goldleaf": [3, 1.4, ""], "wanderingeye": [1, 1.9, ""], "oldamber": [2, 1.6, "rock"], "jestercap": [1, 1.9, ""], "phoenixplume": [1, 2.0, "nest"], "oddegg": [2, 1.4, "nest"], "heartwood": [2, 1.7, ""], "emberleaf": [3, 1.6, ""], "cactusfruit": [3, 1.4, ""], "desertrose": [2, 1.7, ""], "paradisebloom": [2, 1.9, ""], "oldbone": [2, 1.6, ""],
}
const FAR := 256.0
## things with room to walk through: they are hit wherever they really are, not at the middle of the hole
const WIDE := ["stall", "moon_gate", "wind_gate", "dragon_rib", "redrock_arch"]
## and things you can stand in. Solid wherever there is wood, and nowhere else
const HULL := ["boat", "ship"]
var wide := []
var hulls := []
var kinds := []
var props := []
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
var shrines := []
var camps := []
var hearts := []
var pools := []
var pens := []             # where a village keeps its animals
var city := Vector3.INF    # the middle of the capital
var spots := {}          # named places for people, quests and camps
var B                    # buildings
var fire
var halves                # whatever a blade went through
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
var beacon: Node3D         # the lighthouse lamp
var door := {}             # the Last Door
var seals := []            # where the four seals light up
var fall_t := 0.0
var falls := []            # the foot of every waterfall
var first_n := 0           # everything below this number was here from the start
var late := {}           # number -> things planted while playing
var debris: Array:
	get: return B.debris
var builds: Array:
	get: return B.list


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
	# the forests, planted offline
	var f: PackedFloat32Array = T._gz("props").to_float32_array()
	for i in f.size() / 6:
		var o := i * 6
		var k: String = kinds[int(f[o])]
		add_prop(k, Vector3(f[o + 1], f[o + 2], f[o + 3]), f[o + 4] * TREE[k][1], f[o + 5])
	load("res://scripts/sites.gd").new().build(self)
	_flush()
	first_n = props.size()
	for i in B.list.size():
		B.list[i]["n"] = i
	T.paint0 = T.paint.duplicate()
	_sow()


func _static(m: String, p: Vector3, ry: float, s: float) -> Node3D:
	var n: Node3D = G.model(m)
	n.position = p
	n.rotation.y = ry
	n.scale = Vector3.ONE * s
	add_child(n)
	return n


## something you cannot walk through and cannot break
func solid(p: Vector3, r: float, h := 2.0) -> void:
	var e := {"k": "solid", "p": p, "s": h / 3.0, "ry": 0.0, "hp": 1e9, "on": true, "r": r, "solid": true, "i": grid.size(), "key": "solid"}
	var c := _cell(p)
	if not grid.has(c):
		grid[c] = []
	grid[c].append(e)


# ------------------------------------------------------------ props (multimesh forests)
func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / 8.0)), int(floor(p.z / 8.0)))


func add_prop(k: String, p: Vector3, s := 1.0, ry := 0.0, live := false, id := -1) -> Dictionary:
	if live and id < 0:
		id = first_n + G.net._id()
		G.net.note(1, "plant_id", [k, p, s, ry, id])
	var ki := kinds.find(k)
	var t: Array = TREE[k]
	var e := {"k": k, "p": p, "s": s, "ry": ry, "hp": float(t[0]) * s, "on": true, "r": t[2] * s, "key": Vector3i(ki, int(floor(p.x / 64.0)), int(floor(p.z / 64.0))), "i": -1, "fk": Vector3i.ZERO, "fi": -1, "id": id if live else props.size()}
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
	mms[e.key].node.multimesh.set_instance_transform(e.i, x)
	if e.fi >= 0:
		fmms[e.fk].node.multimesh.set_instance_transform(e.fi, x)


## charred bark and glowing embers
func cust(e: Dictionary) -> void:
	var c := Color(e.get("ch", 0.0), e.get("em", 0.0), 0, 0)
	mms[e.key].node.multimesh.set_instance_custom_data(e.i, c)
	if e.fi >= 0:
		fmms[e.fk].node.multimesh.set_instance_custom_data(e.fi, c)


func _build_mm(key: Vector3i, far: bool) -> void:
	var g: Dictionary = fmms[key] if far else mms[key]
	var k: String = kinds[key.x]
	var near_d: float = TREE[k][3]
	if g.node == null:
		g.node = MultiMeshInstance3D.new()
		if not far:
			g.node.visibility_range_end = near_d + 50.0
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
		mm.set_instance_custom_data(i, Color(e.get("ch", 0.0), e.get("em", 0.0), 0, 0))
		box = box.expand(e.p)
	g.node.multimesh = mm
	var h: float = G.prop_aabb(k).get_longest_axis_size() * 1.7
	g.node.custom_aabb = box.grow(h)


func _flush() -> void:
	for k in mms:
		_build_mm(k, false)
	for k in fmms:
		_build_mm(k, true)
	for e in wide + hulls:
		_frame(e)


func near(p: Vector3, r: float) -> Array:
	var out := []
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
		if e.r > 0 and e.k not in HULL and p.y < e.p.y + 3.0 * e.s + e.r and p.y > e.p.y - 3.0:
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
	return props[id] if id >= 0 else null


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


## a blade: `cut` is the plane it moves in. big ones go through houses too
func swipe(cut: Vector4, p: Vector3, r: float, dmg: float, push := Vector3.ZERO, big := false, el := "metal") -> void:
	edge = cut
	if big:
		for b in B.list:
			if b.alive > 0 and b.p.distance_to(p) < b.r + r and absf(Vector3(cut.x, cut.y, cut.z).dot(b.p + Vector3(0, 2, 0)) - cut.w) < b.r:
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
		if h.alive > 0 and cut is Vector4 and Geometry3D.get_closest_point_to_segment(h.p + Vector3(0, 2, 0), a, b).distance_to(h.p + Vector3(0, 2, 0)) < h.r + r:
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
	if b.alive > 0 and G.now - b.get("cut_at", -9.0) > .7:
		b["cut_at"] = G.now
		var was: int = b.alive
		G.net.op(1, "storey_", [b.n, cut])
		if b.alive < was:
			B.settle(b)


func storey_(i: int, cut: Vector4) -> void:
	if i < 0 or i >= B.list.size():
		return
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
	for c in chests:
		if not told and c.on and c.p.distance_to(p) < r and dmg > 25:
			open_chest(c)
	for hh in hearts:
		if hh.visible and hh.global_position.distance_to(p) < r + 3.0:
			main_heart(hh, dmg)
	if told:
		G.net.blast = [p, r * 1.3, push, G.net.clock + .5]
		if el == "fire" or el == "storm":
			for b in B.list:
				if b.alive > 0 and b.p.distance_to(p) < b.r + r:
					fire.ignite_build(b, p, r)
	else:
		B.hit(p, r, dmg, push, el)


func hit_builds(p: Vector3, r: float, dmg: float, push: Vector3) -> void:
	B.hit(p, r, dmg, push)


func scatter(k: String, p: Vector3, n: int, sp: float, push := Vector3.ZERO, s := 1.0, col := Color.WHITE) -> void:
	B.scatter(k, p, n, sp, push, s, col)


func rebuild(p: Vector3, r: float) -> void:
	G.net.op(1, "rebuild_", [p, r])


func rebuild_(p: Vector3, r: float) -> void:
	B.rebuild(p, r)
	for e in props:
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
			G.mats[key] = G.mesh(e.k).get_faces()
		var f: PackedVector3Array = Transform3D(Basis.from_scale(Vector3.ONE * e.s), Vector3.ZERO) * G.mats[key]
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(f)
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
	for e in props:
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
			for i in [85, 46, 24, 10, 4][D.ING[id][1]]:
				var p: Vector3 = T.random_spot(b, rng)
				if p != Vector3.ZERO and T.dist_path(p) > 2.0:
					plant(id, p, rng)
	for i in 6:  # starter patch beside the hut
		plant(["embercap", "dewbell", "sunpetal", "skyfeather", "oakheart", "nightshade"][i], T.at(Vector3(9 + i * 2.6, 0, 11 + (i % 2) * 3.4)), rng)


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
				if b.alive > 0 and inside.call(b.p) and B.sunk(b):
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
	var p: Vector3 = G.player.cam.global_position
	var c := Vector2i(int(floor(p.x / 32.0)), int(floor(p.z / 32.0)))
	var made := 0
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
			else:
				it.n = G.model("i_" + it.id)
				if D.ING[it.id][1] >= 1:
					G.fx.glint(it.n, int(D.ING[it.id][1]))
			add_child(it.n)
			it.n.scale = Vector3.ONE * (1.0 if it.id == "gold" else 1.6)
			it.n.rotation = Vector3(G.to(.3), randf() * TAU, G.to(.3))
		it.t += dt
		if it.v == Vector3.ZERO and not it.pull:   # still something under it?
			it["ck"] = it.get("ck", randf() * .2) - dt
			if it.ck < 0:
				it.ck = .2
				var y: float = maxf(G.terrain.under(it.p.x, it.p.z, it.p.y + .3), G.terrain.pond(it.p.x, it.p.z, it.p.y))
				if it.p.y > y + .12:
					it.v.y = -.01
				elif it.p.y < y:
					it.p.y = y
		if it.v != Vector3.ZERO:
			it.v.y -= 20.0 * dt
			it.p += it.v * dt
			it.n.rotate_y(dt * 5.0)
			var g: float = maxf(G.terrain.under(it.p.x, it.p.z, it.p.y), G.terrain.pond(it.p.x, it.p.z, it.p.y))
			if it.p.y < g and it.v.y < 0:
				it.p.y = g
				it.v = Vector3.ZERO if it.v.y > -4 else Vector3(it.v.x * .5, -it.v.y * .4, it.v.z * .5)
		elif d < far and it.t > .7:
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
				else:
					var rar: int = D.ING[it.id][1]
					Sfx.ui("pickup" if rar < 2 else "pickup_rare", -7, 1.0 + G.player.streak() * .05)
					G.fx.burst(it.p, D.ING[it.id][3], 10 + rar * 8, 3.5, .2, .6, 1)
					G.add_ing(it.id, 1)
				continue
		it.n.position = it.p + Vector3(0, .06 if it.id != "gold" else .10, 0)


func _process(dt: float) -> void:
	if G.player == null:
		return
	dt *= G.ts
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
			if q.distance_to(G.player.global_position) < 130:
				G.fx.puffs(q + Vector3(G.to(4), .3, G.to(3)), 2.2, "water", 1, 1.6, Color(.86, .95, 1.0), 1.4, .05)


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
