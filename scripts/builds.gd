extends Node3D
## Houses, towers, bridges and ruins, all made of loose pieces that hold each other up.
const DCAP := 800
const WOODY := ["p_beam", "p_door", "p_window", "p_shingle", "p_tband", "p_twall", "p_troof", "p_ttop", "p_thead", "p_thorn",
	"t_panel", "t_win", "t_gable", "w_gable", "t_thatch", "l_log", "l_win", "b_wall", "b_roof", "w_plank", "w_win", "t_awning", "m_hedge", "m_rack"]
const KINDS := ["p_stone0", "p_stone1", "p_stone2", "p_beam", "p_shingle", "p_plaster", "p_door", "p_window", "p_tband", "p_twall", "p_troof", "p_ttop", "p_thead", "p_thorn",
	"t_panel", "t_win", "t_gable", "t_stone", "t_roof", "s_roof", "s_roofb", "s_roofp", "s_rooft", "s_roofr", "t_thatch", "t_awning", "a_wall", "a_win", "a_top", "a_flat", "q_dome", "q_onion", "q_cone", "l_log", "l_win", "w_gable", "b_wall", "b_roof", "w_plank", "w_win", "r_wall", "r_top", "m_hedge", "m_rack", "m_jar", "wd_block", "wd_top", "wd_arch", "wd_crest"]
## from further off a house is one set of painted boxes: [what is painted on, colour underneath or "" for that of the real thing]
const PAINT := {"t_panel": [1, "f4e3c4"], "t_win": [2, "f4e3c4"], "p_window": [8, ""], "t_stone": [3, ""], "r_wall": [3, ""], "t_roof": [4, ""], "l_log": [5, ""], "l_win": [8, ""], "w_plank": [6, ""], "w_win": [8, ""], "b_wall": [6, ""], "a_win": [7, "e6b27e"], "t_gable": [9, "f4e3c4"], "w_gable": [10, ""], "m_hedge": [0, "5c9142"], "m_rack": [0, "6e4c3c"], "m_jar": [0, "c08a62"]}
const WHOLE := ["q_dome", "q_onion", "q_cone", "p_thead", "p_thorn", "p_troof", "p_ttop", "p_twall", "p_tband", "wd_block", "wd_top", "wd_arch", "wd_crest"]      # never boxes: too round
const CLOSE := 46.0      # how near you have to be for the real pieces
var list := []
var debris := []
var dmm := {}
var shapes := {}
var spin: Node3D
var thinking := 0
var tones := {}
var row                  # streets of houses that are only there when you look closely (rows.gd)


var plots := {}              # which buildings stand where, in squares of 40 m
var huge := []               # and the ones too big for a square

func setup() -> void:
	row = load("res://scripts/rows.gd").new()
	add_child(row)
	row.B = self
	for k in KINDS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = G.mesh(k)
		mm.instance_count = DCAP
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.add_to_group("wide")
		add_child(n)
		dmm[k] = mm


func _new(p: Vector3, kind := "", lim := 2) -> Dictionary:
	var b := {"p": p, "pc": [], "r": 0.0, "body": RID(), "mm": {}, "alive": 0, "kind": kind, "lim": lim, "burn": {}}
	list.append(b)
	var k := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0))
	if not plots.has(k):
		plots[k] = []
	plots[k].append(b)
	return b


## what a blow at p could reach. There are thousands of buildings, and a beam asks hundreds of times a second
func by(p: Vector3, r: float) -> Array:
	if r > 400.0:
		return list
	var out := huge.duplicate()
	var r_ := r + 40.0
	for z in range(floori((p.z - r_) / 40.0), floori((p.z + r_) / 40.0) + 1):
		for x in range(floori((p.x - r_) / 40.0), floori((p.x + r_) / 40.0) + 1):
			for b in plots.get(Vector2i(x, z), []):
				if not b.has("huge") and b.p.distance_squared_to(p) < (b.r + r) * (b.r + r):
					out.append(b)
	return out


func grown(b: Dictionary) -> void:
	if b.r > 40.0 and not b.has("huge"):
		b["huge"] = true
		huge.append(b)


func _pc(b: Dictionary, k: String, xf: Transform3D, half: Vector3, col := Color.WHITE) -> void:
	var m := xf.basis.orthonormalized()
	var e := Vector3(absf(m.x.x) * half.x + absf(m.y.x) * half.y + absf(m.z.x) * half.z, absf(m.x.y) * half.x + absf(m.y.y) * half.y + absf(m.z.y) * half.z, absf(m.x.z) * half.x + absf(m.y.z) * half.y + absf(m.z.z) * half.z)
	b.pc.append({"k": k, "x": xf, "half": half, "e": e, "on": true, "col": col, "ch": 0.0})
	b.r = maxf(b.r, (xf.origin - b.p).length() + maxf(1.0, half.x))
	grown(b)


## the colour of a whole piece at once
func _tone(k: String) -> Color:
	if tones.has(k):
		return tones[k]
	var c := Color(1, 1, 1)
	if PAINT.has(k) and PAINT[k][1] != "":
		c = Color(PAINT[k][1]).srgb_to_linear()
	else:
		var sum := Vector3.ZERO
		var n := 0
		var m: Mesh = G.mesh(k)
		for i in m.get_surface_count():
			if m.surface_get_material(i) == G.kind_mat("glow"):
				continue
			for q: Color in m.surface_get_arrays(i)[Mesh.ARRAY_COLOR]:
				sum += Vector3(q.r, q.g, q.b)
				n += 1
		if n > 0:
			c = Color(sum.x / n, sum.y / n, sum.z / n)
	tones[k] = c
	return c


## charred, glowing: on the piece and on its painted box
func char_(b: Dictionary, q: Dictionary, ember := 0.0) -> void:
	b.mm[q.k].multimesh.set_instance_custom_data(q.mi, Color(q.ch, ember, 0, 0))
	if b.has("pic") and q.ch > .2:
		G.world.flats.worn(b)
	if q.has("fi"):
		b.fm.set_instance_custom_data(q.fi, Color(q.ch, ember, q.fk, 1))


func _box(q: Dictionary) -> Transform3D:
	return Transform3D(q.x.basis.orthonormalized() * Basis.from_scale((q.get("fh", q.half) as Vector3) * 2.0), q.x * (q.get("fo", Vector3.ZERO) as Vector3))


func _paint(b: Dictionary, box: AABB, see: float) -> void:
	var l: Array = b.pc.filter(func(q): return not q.k in WHOLE)
	if l.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	if not G.mats.has("town_box"):
		var bm := BoxMesh.new()
		bm.material = G.shader_mat("town", {"rim": 0.0})
		G.mats["town_box"] = bm
	mm.mesh = G.mats["town_box"]
	mm.instance_count = l.size()
	for i in l.size():
		var q: Dictionary = l[i]
		q["fi"] = i
		q["fk"] = float(PAINT[q.k][0]) if PAINT.has(q.k) else 0.0
		mm.set_instance_transform(i, _box(q))
		mm.set_instance_color(i, _tone(q.k) * q.col)
		mm.set_instance_custom_data(i, Color(0, 0, q.fk, 1))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = box
	n.visibility_range_begin = CLOSE + box.get_longest_axis_size() * .5
	n.visibility_range_end = see
	add_child(n)
	b["fm"] = mm
	b["fn"] = n
	# close by it is not seen, but it still throws the shadow: a tenth of the work
	if not G.mats.has("town_dark"):
		G.mats["town_dark"] = G.shader_mat("town", {"rim": 0.0, "slim": .15})
	var sh := MultiMeshInstance3D.new()
	sh.multimesh = mm
	sh.custom_aabb = box
	sh.material_override = G.mats["town_dark"]
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sh.visibility_range_end = n.visibility_range_begin
	n.add_child(sh)


func _finish(b: Dictionary, see := 0.0) -> void:
	var by := {}
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_space(body, get_world_3d().space)
	PhysicsServer3D.body_set_collision_layer(body, 1)
	PhysicsServer3D.body_set_collision_mask(body, 0)
	b.body = body
	var box := AABB(b.p, Vector3.ZERO)
	var lay := {}
	for i in b.pc.size():
		var q: Dictionary = b.pc[i]
		if not by.has(q.k):
			by[q.k] = []
		q["mi"] = by[q.k].size()
		by[q.k].append(q)
		var key := Vector3i(q.half * 200.0)
		if not shapes.has(key):
			var sh := BoxShape3D.new()
			sh.size = q.half * 2.0
			shapes[key] = sh
		PhysicsServer3D.body_add_shape(body, shapes[key].get_rid(), Transform3D(q.x.basis.orthonormalized(), q.x.origin))
		box = box.expand(q.x.origin)
		var y := int((q.x.origin.y - b.p.y) / .5)
		q["ly"] = y
		lay[y] = lay.get(y, 0) + 1
	b["lay"] = lay
	b["box"] = box.grow(3.0)
	if b.kind in ["ward", "rubble"]:
		box = box.grow(7.0)
	if b.has("first"):      # the first of its kind in a street: the others are copies of it
		row.learn(b, by)
	for k in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = G.prop_mesh(k, 0.0)
		mm.instance_count = by[k].size()
		for i in by[k].size():
			mm.set_instance_transform(i, by[k][i].x)
			mm.set_instance_color(i, by[k][i].col)
			mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.custom_aabb = box.grow(2.5)
		if k in ["t_stone", "r_wall"]:
			n.lod_bias = 3.0      # simplified, its stones turn into splinters
		if not k in WHOLE:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = see if k in WHOLE else CLOSE + box.grow(2.5).get_longest_axis_size() * .5
		add_child(n)
		b.mm[k] = n
	_paint(b, box.grow(2.5), see)
	b.alive = b.pc.size()


## as long as nobody has broken anything off it, a wall is drawn as columns from top to bottom: a fifth of the work
func whole(b: Dictionary, l: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = G.prop_mesh("wd_block", 0.0)
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i][0])
		mm.set_instance_color(i, l[i][1])
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = b.mm["wd_block"].custom_aabb
	add_child(n)
	b.mm["wd_block"].visible = false
	b["tall"] = n


# ------------------------------------------------------------ architects
func cottage(p: Vector3, ry: float, w: int, d: int, tint := Color(0, 0, 0, 0), up := 0.0, floors := 1) -> Dictionary:
	var b := _new(p, "house")
	var base := p + Vector3(0, up, 0)
	var R := Transform3D(Basis(Vector3.UP, ry), base)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 7 + p.z * 13)
	var hw := w * .5 + .2
	var hd := d * .5 + .2
	var roof: Color = [Color(1, 1, 1), Color(.55, .75, 1.25), Color(.75, 1.1, .7), Color(1.2, .9, .5)][rng.randi() % 4]
	if tint.a > 0:
		roof = tint
	if up > 0:  # on stilts above the water
		for x in [-1.0, 0.0, 1.0]:
			for z in [-1.0, 0.0, 1.0]:
				_pc(b, "p_beam", R * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(up + 3.0, 2, 2)), Vector3(x * hw * .92, -up * .5 - 1.4, z * hd * .92)), Vector3((up + 3.0) * .5, .2, .2))
		for i in int(hw * 2 + 3):
			_pc(b, "p_beam", R * Transform3D(Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3(hd * 2 + 4, .9, 4.4)), Vector3(i - hw - 1, -.05, 1.0)), Vector3(hd + 2, .1, .5), Color(1, .95, .85))
	for fl in floors:
		var fy := fl * 3.1
		var ow := .28 * fl   # upper storeys lean out over the street
		for s in 4:  # four walls
			var L := ((hw if s % 2 == 0 else hd) + ow) * 2.0
			var off := (hd if s % 2 == 0 else hw) + ow
			var B := Basis(Vector3.UP, s * PI / 2)
			var n := int(round(L))
			for c in 6:
				var stone := c < 2 and fl == 0
				for i in n:
					var x := (i + .5) * L / n - L / 2
					if s == 0 and fl == 0 and absf(x) < .72 and c < 4:
						continue
					if (s != 0 or fl > 0) and c in [2, 3] and absf(x) < .6:
						continue
					var o := B * Vector3(x, fy + .25 + c * .5, off)
					_pc(b, "p_stone%d" % (rng.randi() % 3) if stone else "p_plaster", R * Transform3D(B * Basis.from_scale(Vector3(L / n, 1, 1)), o), Vector3(L / n * .5, .25, .25 if stone else .12))
			if s != 0 or fl > 0:
				_pc(b, "p_window", R * Transform3D(B * Basis(Vector3.UP, PI), B * Vector3(0, fy + 1.5, off)), Vector3(.5, .5, .1))
			for e in [-1, 1]:
				_pc(b, "p_beam", R * Transform3D(B * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(3.2, 1.5, 1.5)), B * Vector3(e * L / 2, fy + 1.6, off)), Vector3(1.6, .16, .16))
			if fl > 0:   # braces
				for e in [-1, 1]:
					_pc(b, "p_beam", R * Transform3D(B * Basis(Vector3.BACK, e * -.95) * Basis.from_scale(Vector3(1.7, 1.0, 1.0)), B * Vector3(e * (L * .5 - .75), fy + .75, off + .08)), Vector3(.85, .11, .11))
			_pc(b, "p_beam", R * Transform3D(B * Basis.from_scale(Vector3(L + .4, 1.5, 1.5)), B * Vector3(0, fy + 3.1, off)), Vector3(L * .5, .16, .16))
	_pc(b, "p_door", R * Transform3D(Basis(Vector3.UP, PI + .9), Vector3(-.62, .02, hd + .30)), Vector3(.5, 1.0, .06))
	if floors > 1:
		R = R * Transform3D(Basis(), Vector3(0, (floors - 1) * 3.1, 0))
		hw += .28 * (floors - 1)
		hd += .28 * (floors - 1)
	# gables and shingles; ridge runs along X
	var rise := hd * 1.05
	var sl := atan2(rise, hd + .45)
	var len := sqrt(rise * rise + (hd + .45) * (hd + .45))
	for e in [-1, 1]:
		for c in int(rise / .5):
			var hwid := hd * (1.0 - (c + .6) * .5 / rise)
			var m := maxi(1, int(round(hwid * 2)))
			for i in m:
				_pc(b, "p_plaster", R * Transform3D(Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3(hwid * 2 / m, 1, 1)), Vector3(e * hw, 3.45 + c * .5, (i + .5) * hwid * 2 / m - hwid)), Vector3(hwid / m, .25, .12))
	var rows := int(ceil(len / .55))
	var cols := int(ceil((hw * 2 + .9) / .62))
	for e in [-1, 1]:
		for r in rows:
			var t := (r + .5) / rows
			for i in cols:
				var x := (i + .5) * (hw * 2 + .9) / cols - hw - .45 + (.15 if r % 2 == 0 else -.15)
				var o := Vector3(x, 3.18 + rise * t + .12, e * (hd + .45) * (1.0 - t))
				var B2 := Basis(Vector3.UP, 0.0 if e < 0 else PI) * Basis(Vector3.RIGHT, -sl + .10)
				var v := rng.randf_range(.85, 1.12)
				_pc(b, "p_shingle", R * Transform3D(B2, o), Vector3(.32, .06, .38), Color(roof.r * v, roof.g * v, roof.b * v))
	_pc(b, "p_beam", R * Transform3D(Basis.from_scale(Vector3(hw * 2 + 1.1, 1.7, 1.7)), Vector3(0, 3.3 + rise, 0)), Vector3(hw + .5, .18, .18))
	for c in 5:  # chimney
		for i in 2:
			_pc(b, "p_stone%d" % (c % 3), R * Transform3D(Basis(Vector3.UP, PI / 2 * (c % 2)) * Basis.from_scale(Vector3(.85, 1, .85)), Vector3(hw - .7, 3.4 + rise * .4 + c * .48, -.8) + Basis(Vector3.UP, PI / 2 * (c % 2)) * Vector3(0, 0, (i - .5) * .42)), Vector3(.42, .24, .22))
	b["smoke"] = R * Vector3(hw - .7, 3.4 + rise * .4 + 2.5, -.8)
	G.world.homes.append([p + Vector3(0, up, 0) + Basis(Vector3.UP, ry) * Vector3(0, 0, d * .5 + 1.7), ry])
	_finish(b, 520.0)
	return b


func tower(p: Vector3, rad: float, courses: int, mill := false, cap := false, tint := Color(.92, .95, 1.06), roof := Color(.55, .7, 1.25), stripe := Color(0, 0, 0, 0)) -> Dictionary:
	var b := _new(p, "tower")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 3 + p.z * 5)
	var tall := courses
	for c in tall:
		var rr := rad * (1.0 - c * (.022 if mill else .006))
		if not mill and c >= tall - 2:
			rr += .38
		var n := int(round(TAU * rr / 1.12))
		for i in n:
			var a := (i + (.5 if c % 2 == 0 else 0.0)) * TAU / n
			if c < 5 and absf(wrapf(a - PI / 2, -PI, PI)) * rr < .95:
				continue
			if c == tall - 1 and i % 2 == 0 and not mill and not cap:
				continue
			if not mill and not cap and tall < 15 and c > tall - 5 and sin(a + p.x) > .1 + (tall - c) * .25:
				continue  # broken crown
			if c % 9 in [7, 8] and i % 5 == 0:
				continue
			var v := rng.randf_range(.86, 1.08)
			var col := Color(1.15 * v, 1.1 * v, .98 * v) if mill else Color(tint.r * v, tint.g * v, tint.b * v)
			if stripe.a > 0 and (c / 6) % 2 == 1:
				col = Color(stripe.r * v, stripe.g * v, stripe.b * v)
			_pc(b, "p_stone%d" % (rng.randi() % 3), Transform3D(Basis(Vector3.UP, -a + PI / 2) * Basis.from_scale(Vector3(TAU * rr / n * 1.02, 1.0, 1.2)), p + Vector3(cos(a) * rr, .22 + c * .5, sin(a) * rr)), Vector3(.52, .25, .3), col)
	if mill or cap:
		var top := tall * .5
		var rn := 7 if mill else 11
		for r in rn:
			var rr := (rad * (.72 if mill else 1.0) + (.5 if mill else .85)) * (1.0 - r / (rn + .5))
			var n := maxi(4, int(TAU * rr / .6))
			var pit := -.95 if mill else -1.12
			for i in n:
				var a := (i + r * .5) * TAU / n
				_pc(b, "p_shingle", Transform3D(Basis(Vector3.UP, -a - PI / 2) * Basis(Vector3.RIGHT, pit), p + Vector3(cos(a) * rr, top + .15 + r * .48, sin(a) * rr)), Vector3(.32, .1, .36), Color(1.1, .8, .55) if mill else roof)
	if mill:
		b["mill"] = p + Vector3(0, tall * .5 - .6, rad * .85 + .4)
		b["spin_y"] = tall * .5 - 2.0
		_sail(b)
	_finish(b)
	return b


func _sail(b: Dictionary) -> void:
	spin = G.model("sail")
	add_child(spin)
	spin.position = b.mill
	spin.scale = Vector3.ONE * 1.15
	b["spin"] = spin


func wall(a: Vector3, c: Vector3, courses: int, tint := Color(.92, .95, 1.06)) -> void:
	var b := _new((a + c) * .5, "wall")
	var d := c - a
	d.y = 0
	var L := d.length()
	var n := int(L / 1.05)
	var ry := atan2(-d.z, d.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x + c.z * 9)
	for i in n:
		var q := a + d * ((i + .5) / n)
		var y0: float = G.terrain.h(q.x, q.z) - .3
		var hh := courses + int(round(G.terrain.nz[4].get_noise_2d(q.x * 3, q.z * 3) * 7.0))
		for k in hh:
			if k == hh - 1 and i % 2 == 0:
				continue
			var v := rng.randf_range(.86, 1.08)
			_pc(b, "p_stone%d" % (rng.randi() % 3), Transform3D(Basis(Vector3.UP, ry) * Basis.from_scale(Vector3(1.05, 1, 1.5)), Vector3(q.x, y0 + .25 + k * .5, q.z) + d.normalized() * (.26 if k % 2 == 0 else -.26)), Vector3(.52, .25, .38), Color(tint.r * v, tint.g * v, tint.b * v))
	_finish(b)


func _st(b: Dictionary, xf: Transform3D, size: Vector3, col: Color, v := 1.0) -> void:
	_pc(b, "p_stone%d" % (b.pc.size() % 3), xf * Transform3D(Basis.from_scale(size * Vector3(1, 2, 2)), Vector3.ZERO), size * .5, Color(col.r * v, col.g * v, col.b * v))


func _vary(i: int) -> float:
	return .88 + .2 * absf(sin(i * 12.9898) * .9)


## a round arch on two legs. w is the opening, h the height where the curve begins
func arch(p: Vector3, ry: float, w: float, h: float, col := Color(.92, .95, 1.06), deep := 1.3, b = null) -> void:
	var own: bool = b == null
	if own:
		b = _new(p, "bridge", 60)
	var R := Transform3D(Basis(Vector3.UP, ry), p)
	var i := 0
	for e in [-1, 1]:
		var y := -.9
		while y < h:
			_st(b, R * Transform3D(Basis(), Vector3(e * (w * .5 + .55), y + .3, 0)), Vector3(1.12 + (.25 if y > h - .7 or y < 0 else 0.0), .62, deep + (.25 if y > h - .7 or y < 0 else 0.0)), col, _vary(i))
			y += .6
			i += 1
	var rr := w * .5 + .5
	var n := maxi(5, int(PI * rr / .85) | 1)
	for k in n:
		var a := (k + .5) * PI / n
		var key: bool = k == n / 2
		_st(b, R * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * rr, h + sin(a) * rr, 0)), Vector3(1.05 + (.4 if key else 0.0), PI * rr / n * 1.06, deep * (1.12 if key else 1.0)), col, _vary(i + k * 3))
	if own:
		_finish(b, 620.0)


## a line of arches carrying a channel of water. Returns where it breaks off
func aqueduct(a: Vector3, c: Vector3, top: float, col: Color) -> Vector3:
	var d := Vector3(c.x - a.x, 0, c.z - a.z)
	var n := int(d.length() / 7.4)
	var ry := atan2(-d.z, d.x)
	var end := a
	for i in n:
		var q := a + d * ((i + .5) / n)
		var g: float = G.terrain.h(q.x, q.z)
		var b := _new(Vector3(q.x, g, q.z), "bridge", 60)
		var wd := d.length() / n
		if top - g > 4.2:
			var R := Vector3(q.x, g - .8, q.z)
			arch(R, ry, wd - 1.12, maxf(.6, top - g + .8 - wd * .5 - .3), col, 1.6, b)
		var B := Basis(Vector3.UP, ry)
		for k in 6:
			var x := (k + .5) * wd / 6.0 - wd * .5
			if i == n - 1 and k > 3:
				continue
			_st(b, Transform3D(B, Vector3(q.x, top + .35, q.z) + B * Vector3(x, 0, 0)), Vector3(wd / 6.0 * 1.02, .5, 2.7), col, _vary(k + i * 7))
			for e in [-1, 1]:
				if (k + i * 3) % 7 != 5:
					_st(b, Transform3D(B, Vector3(q.x, top + .9, q.z) + B * Vector3(x, 0, e * 1.15)), Vector3(wd / 6.0, .7, .42), col, _vary(k * 5 + i))
			end = Vector3(q.x, top + .75, q.z) + B * Vector3(x + .5, 0, 0)
		_finish(b, 620.0)
	return end


## columns all round, a lintel on top and what is left of a roof
func hall(p: Vector3, ry: float, nx: int, nz: int, gap: float, high: float, col: Color, broken := .25, roof := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 5 + p.z * 11)
	var R := Transform3D(Basis(Vector3.UP, ry), p)
	var hx := (nx - 1) * gap * .5
	var hz := (nz - 1) * gap * .5
	var fl := _new(p, "bridge", 60)
	for s in 2:   # two steps up
		var ex := hx + 2.4 - s * .8
		var ez := hz + 2.4 - s * .8
		for x in int(ex * 2 / 2.2):
			for z in int(ez * 2 / 2.2):
				var q := Vector3((x + .5) * ex * 2 / int(ex * 2 / 2.2) - ex, -.25 + s * .38, (z + .5) * ez * 2 / int(ez * 2 / 2.2) - ez)
				if s == 0 and absf(q.x) < ex - 2.4 and absf(q.z) < ez - 2.4 or rng.randf() < broken * .22:
					continue
				_st(fl, R * Transform3D(Basis(), q), Vector3(ex * 2 / int(ex * 2 / 2.2) * 1.01, .55, ez * 2 / int(ez * 2 / 2.2) * 1.01), col, rng.randf_range(.88, 1.04))
	_finish(fl, 620.0)
	var b := _new(p, "bridge", 60)
	var up := {}
	for x in nx:
		for z in nz:
			if x != 0 and x != nx - 1 and z != 0 and z != nz - 1:
				continue
			var c := Vector3(x * gap - hx, 0, z * gap - hz)
			var tall := high if rng.randf() > broken else high * rng.randf_range(.15, .75)
			var y := .4
			_st(b, R * Transform3D(Basis(), c + Vector3(0, y + .2, 0)), Vector3(1.5, .4, 1.5), col, .9)
			y += .4
			var k := 0
			while y < tall:
				var w := 1.05 - .22 * y / high
				_st(b, R * Transform3D(Basis(Vector3.UP, (PI / 4 if k % 2 == 1 else 0.0)), c + Vector3(0, y + .4, 0)), Vector3(w, .82, w), col, rng.randf_range(.88, 1.05))
				y += .8
				k += 1
			if tall == high:
				_st(b, R * Transform3D(Basis(), c + Vector3(0, y + .2, 0)), Vector3(1.5, .42, 1.5), col, 1.05)
				up[Vector2i(x, z)] = y + .4
	for q in up:
		for s in [Vector2i(1, 0), Vector2i(0, 1)]:
			if up.has(q + s) and (q.x in [0, nx - 1] and s.y == 1 or q.y in [0, nz - 1] and s.x == 1):
				var m := Vector3((q.x + s.x * .5) * gap - hx, up[q] + .36, (q.y + s.y * .5) * gap - hz)
				_st(b, R * Transform3D(Basis(Vector3.UP, 0.0 if s.x == 1 else PI / 2), m), Vector3(gap * 1.01, .74, 1.2), col, rng.randf_range(.9, 1.05))
	if roof and up.size() > 3:
		var top := high + 1.5
		var n := int(ceil((hz + 1.0) / .5))
		for e in [-1, 1]:
			for r_ in int(hz + 1.2):
				for x in int(hx * 2 / 1.6) + 1:
					if rng.randf() < broken * .8:
						continue
					_st(b, R * Transform3D(Basis(Vector3.RIGHT, e * .5), Vector3(x * 1.62 - hx, top + .5 * (hz + 1.0 - r_) , e * (r_ + .5))), Vector3(1.62, .3, 1.24), Color(.55, .75, .95) * (.9 + .2 * float((x + r_) % 3) / 2.0))
	_finish(b, 620.0)


func stairs(p: Vector3, ry: float, w: float, n: int, col: Color) -> void:
	var b := _new(p, "bridge", 60)
	var R := Transform3D(Basis(Vector3.UP, ry), p)
	var m := maxi(1, int(w / 1.5))
	for i in n:
		for k in m:
			_st(b, R * Transform3D(Basis(), Vector3((k + .5) * w / m - w * .5, i * .26 - .3, -i * .62)), Vector3(w / m * 1.01, .75, .8), col, _vary(i * 3 + k))
	_finish(b, 420.0)


## great sand-coloured blocks, hollow, with a doorway
func pyramid(p: Vector3, side: float, levels: int, col: Color, step := 2.0) -> void:
	var b := _new(p, "tower")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for l in levels:
		var L := side - l * step * 1.25
		if L < 2.0:
			break
		for s in 4:
			var B := Basis(Vector3.UP, s * PI / 2)
			var n := maxi(1, int(round(L / 2.2)))
			for i in n:
				var x := (i + .5) * L / n - L / 2
				if s == 0 and l < 2 and absf(x) < 1.7:
					continue
				var v := rng.randf_range(.9, 1.08)
				_pc(b, "p_stone%d" % (rng.randi() % 3), Transform3D(B * Basis.from_scale(Vector3(L / n, step * 2, 5.2)), p + B * Vector3(x, step * (l + .5) - .4, L / 2 - 1.0)), Vector3(L / n * .5, step * .5, 1.3), Color(col.r * v, col.g * v, col.b * v))
	_pc(b, "p_stone0", Transform3D(Basis.from_scale(Vector3(3, 4, 6)), p + Vector3(0, step * (levels + .3), 0)), Vector3(1.5, 1, 1.5), Color(1.5, 1.15, .5))
	_finish(b)


## snow house
func dome(p: Vector3, r: float, ry: float, col: Color) -> void:
	var b := _new(p, "tower")
	var R := Basis(Vector3.UP, ry)
	for l in 8:
		var a := l * PI / 2 / 8.0
		var rr := r * cos(a)
		var n := maxi(3, int(TAU * rr / .95))
		for i in n:
			var q := (i + l * .5) * TAU / n
			if l < 4 and absf(wrapf(q - PI / 2, -PI, PI)) * rr < .75:
				continue
			_pc(b, "p_stone%d" % (i % 3), Transform3D(R * Basis(Vector3.UP, -q + PI / 2) * Basis(Vector3.RIGHT, -a - .1), p + R * Vector3(cos(q) * rr, r * sin(a) * 1.05 + .2, sin(q) * rr)) * Transform3D(Basis.from_scale(Vector3(TAU * rr / n * 1.03, 1.08, 1.0)), Vector3.ZERO), Vector3(TAU * rr / n * .5, .26, .25), col)
	for k in 3:  # tunnel
		for i in 7:
			var a := i * PI / 6
			_pc(b, "p_stone%d" % (i % 3), Transform3D(R * Basis(Vector3.BACK, a - PI / 2), p + R * Vector3(cos(a) * .95, sin(a) * 1.25 + .1, r + .1 + k * .55)), Vector3(.5, .25, .25), col)
	_finish(b, 520.0)


## the travellers' great tent: cloth all round, a carved beast on top
func big_top(p: Vector3, ry: float, s: float) -> Dictionary:
	var b := _new(p, "tent")
	var R := Transform3D(Basis(Vector3.UP, ry), p)
	for q in [["p_twall", 6.1, 1.05, Vector3(1.4, 1.1, .3)], ["p_troof", 4.45, 3.1, Vector3(1.2, .95, 1.2)], ["p_ttop", 2.0, 4.9, Vector3(.7, .95, 1.2)]]:
		for i in 14:
			if i == 0 and q[0] == "p_twall":      # the way in
				_pc(b, "p_tband", R * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(0, 2.0, 6.0) * s), Vector3(1.4, .3, .3) * s)
				continue
			var B := Basis(Vector3.UP, TAU * i / 14.0)
			_pc(b, q[0], R * Transform3D(B.scaled(Vector3.ONE * s), B * Vector3(0, q[2], q[1]) * s), q[3] * s)
	for e in [-1, 1]:
		_pc(b, "p_beam", R * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(3.3 * s, 1.6 * s, 1.6 * s)), Vector3(e * 1.36, 1.35, 6.0) * s), Vector3(1.65, .16, .16) * s)
	_pc(b, "p_beam", R * Transform3D(Basis.from_scale(Vector3(3.1, 1.5, 1.5) * s), Vector3(0, 2.75, 6.0) * s), Vector3(1.55, .16, .16) * s)
	_pc(b, "p_thead", R * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(0, 7.4, .6) * s), Vector3(.9, 1.6, 1.4) * s)
	for e in [0, 1]:
		_pc(b, "p_thorn", R * Transform3D(Basis(Vector3.UP, PI * e).scaled(Vector3.ONE * s), Vector3(2.15 * (1 - 2 * e), 9.3, .3) * s), Vector3(1.3, 1.45, .3) * s)
	_finish(b, 460.0)
	return b


func bridge(a: Vector3, c: Vector3, wood: bool) -> void:
	var b := _new((a + c) * .5, "bridge", 60)
	var d := c - a
	var L := Vector2(d.x, d.z).length()
	var f := Vector3(d.x, 0, d.z).normalized()
	var sd := f.cross(Vector3.UP)
	var B := Basis(sd, Vector3.UP, -f) if false else Basis(Vector3.UP, atan2(-f.z, f.x))
	var n := int(L / (.62 if wood else .52))
	for i in n:
		var t := (i + .5) / n
		var o := a + d * t + Vector3(0, sin(t * PI) * (1.0 if wood else 1.7) + .05, 0)
		if wood:
			_pc(b, "p_beam", Transform3D(B * Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3(3.4, 1.1, 2.7)), o), Vector3(1.7, .13, .32), Color(1, .95, .85) * (.9 + .2 * float(i % 3) / 2.0))
			if i % 5 == 2:
				for e in [-1, 1]:
					var g: float = G.terrain.h(o.x + sd.x * e * 1.5, o.z + sd.z * e * 1.5) - .6
					var top := o.y + 1.1
					if top < g + .4:
						continue
					_pc(b, "p_beam", Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(top - g, 1.4, 1.4)), Vector3(o.x + sd.x * e * 1.6, (top + g) * .5, o.z + sd.z * e * 1.6)), Vector3((top - g) * .5, .15, .15))
		else:
			for e in [-1, 0, 1]:
				_pc(b, "p_stone%d" % ((i + e + 3) % 3), Transform3D(B * Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3(1.25, 1.1, 1.15)), o + sd * e * 1.22 - Vector3(0, .1, 0)), Vector3(.62, .27, .29), Color(.95, .95, 1.0))
			if i % 2 == 0:
				for e in [-1, 1]:
					_pc(b, "p_stone%d" % (i % 3), Transform3D(B * Basis.from_scale(Vector3(1.05, 1.1, .8)), o + sd * e * 1.75 + Vector3(0, .42, 0)), Vector3(.52, .27, .2), Color(.88, .88, .95))
			if i % 6 == 3:
				var g: float = G.terrain.h(o.x, o.z) - .5
				var y := o.y - .6
				while y > g:
					for e in [-1, 1]:
						_pc(b, "p_stone1", Transform3D(B * Basis.from_scale(Vector3(1.3, 1, 2.4)), Vector3(o.x, y, o.z) + sd * e * .85), Vector3(.65, .25, .6), Color(.8, .82, .9))
					y -= .5
	_finish(b)


func dock(p: Vector3, f: Vector3, L: float) -> void:
	bridge(p, p + f * L, true)
	G.world.piers.append([p, f, L])


## rows of seats all the way round, an arcade on top and four gates. Only there while a duel is on
func colosseum(c: Vector3) -> void:
	var col := Color(1.10, .99, .82)
	var N := 36
	const R0 := 50.0         # from the middle to the first row
	for s in N:
		var mid := (s + .5) * TAU / N
		var foot := c + Vector3(cos(mid), 0, sin(mid)) * (R0 + 5.0)
		var b := _new(Vector3(foot.x, c.y, foot.z), "wall", 60)
		b["n"] = list.size() - 1
		var at_ := func(a: float, r: float, y: float) -> Transform3D:
			var d := Vector3(cos(a), 0, sin(a))
			return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), c + d * r + Vector3(0, y, 0))
		if s % 9 == 0:   # a gate
			arch((at_.call(mid, R0 + 2.4, -.2) as Transform3D).origin, atan2(cos(mid), sin(mid)), 5.8, 6.0, col, 2.6, b)
			for e in [-1, 1]:
				for k in 6:
					_st(b, at_.call(mid + e * .0755, R0 + 2.4, .7 + k * 1.5) , Vector3(1.6, 1.5, 2.8), col, _vary(s + k))
		else:
			for t in 5:
				var r := R0 + t * 2.5
				var n := 3
				var wide := TAU * (r + 1.2) / N / n
				for k in n:
					for y in t + 2:
						_st(b, at_.call((s + (k + .5) / n) * TAU / N, r, -.75 + y * 1.5), Vector3(wide, 1.5, 2.5), col, _vary(s * 7 + k * 3 + y + t * 5))
			for k in 2:
				var a := (s + .25 + k * .5) * TAU / N
				arch((at_.call(a, R0 + 10.1, 8.1) as Transform3D).origin, atan2(cos(a), sin(a)), TAU * (R0 + 10.1) / N / 2 - 1.12, 3.2, col, 1.2, b)
		_finish(b, 700.0)


## take away everything that was built after the first n
func tear_down(n: int) -> void:
	if n < 0:
		return
	var l := list.slice(n)
	list.resize(mini(n, list.size()))
	for b in l:
		b.alive = 0
		for k in b.mm:
			b.mm[k].visible = false
		if b.has("fn"):
			b.fn.visible = false
		PhysicsServer3D.body_set_space(b.body, RID())
		G.world.fire.forget(b.n)
	await G.wait(1.0)   # something may still be falling out of it
	for b in l:
		for k in b.mm:
			b.mm[k].queue_free()
		if b.has("fn"):
			b.fn.queue_free()
		PhysicsServer3D.free_rid(b.body)


# ------------------------------------------------------------ breaking
func hit(p: Vector3, r: float, dmg: float, push: Vector3, el := "") -> void:
	if dmg < 12 and el != "fire" and el != "storm":
		return
	var rr := r * clampf(dmg / 42.0, .25, 1.0)
	for b in by(p, r):
		if b.has("nap") and b.p.distance_to(p) < b.r + r:
			row.open(b)
		if b.alive <= 0 or b.p.distance_to(p) > b.r + r or G.now - b.get("cut_at", -9.0) < .7:
			continue
		if b.has("box") and not b.box.grow(r).has_point(p):      # round it, and still nowhere near a wall
			continue
		if el == "fire" or el == "storm":
			G.world.fire.ignite_build(b, p, r)
		if dmg < 12:
			continue
		var out := []
		for i in b.pc.size():
			var q: Dictionary = b.pc[i]
			if b.kind == "ward":      # it takes more than a spark to get through this
				if q.on and rr > 2.0 and not G.world.soft:
					var v: Vector3 = (q.x.basis.orthonormalized().inverse() * (p - q.x.origin)).abs() - q.half
					if v.max(Vector3.ZERO).length() < rr * .5 - .6:
						out.append(i)
			elif q.on and q.x.origin.distance_to(p) < rr + (q.half.x * .8 if b.kind == "tent" else (.6 if q.k[0] != "p" else 0.0)):
				out.append(i)
		if out.is_empty():
			continue
		if out.size() > 6:   # out of the physics while it breaks: otherwise every stone makes it think the whole house over again
			PhysicsServer3D.body_set_space(b.body, RID())
		for i in out:
			break_piece(b, i, p, rr, push)
		if out.size() > 6:
			PhysicsServer3D.body_set_space(b.body, get_world_3d().space)
		Sfx.at("rubble", p, 4)
		G.fx.dust(p, minf(4.0, rr * .7))
		settle(b)


## something so large that nobody counts the bricks. Part of a bigger thing that everybody runs for themselves
func raze(p: Vector3, r: float) -> void:
	row.raze(p, r)
	var l := list.filter(func(b): return b.alive > 0 and b.p.distance_to(p) < r)
	l.sort_custom(func(a, b): return a.p.distance_to(p) < b.p.distance_to(p))
	await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for b in l:
		if b.alive <= 0:
			continue
		PhysicsServer3D.body_set_space(b.body, RID())
		var n := 0
		for i in b.pc.size():
			if b.pc[i].on:
				n += 1
				var was: bool = G.net.applying
				G.net.applying = true      # (no need to tell)
				if n % 12 == 0 and n < 60:
					break_piece(b, i, p, 30.0, Vector3(0, 6, 0))
				else:
					_hide(b, i)
				G.net.applying = was
			if i % 8 == 7 and Time.get_ticks_usec() - t0 > 3500:      # so much of every frame, and no more
				await get_tree().process_frame
				t0 = Time.get_ticks_usec()
		PhysicsServer3D.body_set_space(b.body, get_world_3d().space)
		G.fx.dust(b.p + Vector3(0, 1.5, 0), 4.0)
		if b.has("spin") and is_instance_valid(b.spin):
			_mill(b, {"x": Transform3D(Basis(), b.p + Vector3(0, 99, 0))})


## has the ground under this house gone down since anyone last looked?
func sunk(b: Dictionary) -> bool:
	var now := PackedFloat32Array()
	for i in 5:
		var q: Vector3 = b.p + (Vector3(cos(i * PI / 2), 0, sin(i * PI / 2)) * b.r * .45 if i < 4 else Vector3.ZERO)
		now.append(G.terrain.h(q.x, q.z))
	if not b.has("gy"):   # its first time: it was built on level ground
		b["gy"] = PackedFloat32Array([b.p.y, b.p.y, b.p.y, b.p.y, b.p.y])
	var yes := false
	for i in 5:
		yes = yes or now[i] < b.gy[i] - .6
	b["gy"] = now
	return yes


func settle(b: Dictionary) -> void:
	if not b.has("chk"):
		b["chk"] = true
		_collapse(b)


func _hide(b: Dictionary, i: int) -> void:
	var q: Dictionary = b.pc[i]
	q.on = false
	b.alive -= 1
	if b.has("tall"):
		b.tall.queue_free()
		b.erase("tall")
		b.mm["wd_block"].visible = true
	if b.has("pic"):
		G.world.flats.worn(b)
	G.net.broke(b.n, i)
	b.burn.erase(i)
	# parked far underground: at zero size the ink outline alone would still draw a black dot
	b.mm[q.k].multimesh.set_instance_transform(q.mi, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(q.x.origin.x, -900, q.x.origin.z)))
	if q.has("fi"):
		b.fm.set_instance_transform(q.fi, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(q.x.origin.x, -900, q.x.origin.z)))
	PhysicsServer3D.body_set_shape_disabled(b.body, i, true)


func break_piece(b: Dictionary, i: int, p: Vector3, r: float, push: Vector3) -> void:
	var q: Dictionary = b.pc[i]
	_hide(b, i)
	var d: Vector3 = q.x.origin - p
	var f := clampf(1.3 - d.length() / maxf(r, .5), .2, 1.2)
	if q.k.begins_with("wd_"):
		_chunks(q, d.normalized() * f * (5.0 + r * .8) + push * .4)
		return
	add_debris(q.k, q.x, d.normalized() * f * (5.0 + r * 1.3) + push * .5 + Vector3(0, 3.0 * f + randf() * 2, 0), q.col.lerp(Color(.09, .07, .08), q.ch))
	_mill(b, q)


## a block of the great wall does not fly away in one piece
func _chunks(q: Dictionary, v: Vector3) -> void:
	var big: bool = q.half.x > 2.0
	for i in (7 if big else 2):
		var s := randf_range(.12, .42) if big else randf_range(.08, .16)
		var o: Vector3 = q.x * (Vector3(randf_range(-.8, .8), randf_range(-.8, .8), randf_range(-.8, .8)) * (q.half / q.x.basis.get_scale()))
		add_debris("wd_block", Transform3D(Basis.from_euler(G.rv(3.0)).scaled(Vector3(s, s * randf_range(.6, 1.1), s)), o), v + G.rv(3.0) + Vector3(0, randf() * 3.0, 0), q.col.lerp(Color(.09, .07, .08), q.ch))


## no longer held up: comes straight down
func drop_piece(b: Dictionary, i: int) -> void:
	var q: Dictionary = b.pc[i]
	_hide(b, i)
	if q.k.begins_with("wd_"):
		_chunks(q, Vector3(0, -2, 0))
		return
	add_debris(q.k, q.x, Vector3(G.to(.9), -1.5 - randf(), G.to(.9)), q.col.lerp(Color(.09, .07, .08), q.ch))
	_mill(b, q)


func _mill(b: Dictionary, q: Dictionary) -> void:
	if b.has("spin") and is_instance_valid(b.spin) and q.x.origin.y - b.p.y > b.spin_y:
		var s: Node3D = b.spin
		b.erase("spin")
		spin = null
		var tw := create_tween()
		tw.tween_property(s, "position:y", b.p.y + .5, .9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(s, "rotation:x", 1.4, .9)
		tw.tween_callback(func():
			G.fx.dust(s.global_position, 4)
			scatter("p_beam", s.global_position + Vector3(0, .5, 0), 14, 6.0)
			s.queue_free())


## who touches whom, and how well one carries the other. Worked out once per building, when first hit.
func neighbours(b: Dictionary) -> Array:
	if b.has("nb"):
		return b.nb
	var cells := {}
	var cs := 7.0 if b.kind in ["ward", "rubble"] else 1.0      # how fine the net is
	var nb := []
	for i in b.pc.size():
		var q: Dictionary = b.pc[i]
		var lo: Vector3 = q.x.origin - q.e - Vector3.ONE * .08
		var hi: Vector3 = q.x.origin + q.e + Vector3.ONE * .08
		var seen := {}
		var out := []
		for y in range(int(floor(lo.y / cs)), int(floor(hi.y / cs)) + 1):
			for z in range(int(floor(lo.z / cs)), int(floor(hi.z / cs)) + 1):
				for x in range(int(floor(lo.x / cs)), int(floor(hi.x / cs)) + 1):
					var c := Vector3i(x, y, z)
					if not cells.has(c):
						cells[c] = []
					for j in cells[c]:
						if not seen.has(j):
							seen[j] = true
							var o: Dictionary = b.pc[j]
							var dv: Vector3 = o.x.origin - q.x.origin
							var s: Vector3 = o.e + q.e + Vector3.ONE * .14
							if absf(dv.x) < s.x and absf(dv.y) < s.y and absf(dv.z) < s.z:
								# cost for i to hold up j, and for j to hold up i: 0 resting on top, 1 leaning, 3 hanging
								var ij := 0 if dv.y - o.e.y > -.12 else (1 if absf(dv.y) < maxf(q.e.y, o.e.y) + .05 else 3)
								var ji := 0 if -dv.y - q.e.y > -.12 else (1 if absf(dv.y) < maxf(q.e.y, o.e.y) + .05 else 3)
								out.append([j, ij])
								nb[j].append([i, ji])
					cells[c].append(i)
		nb.append(out)
	b["nb"] = nb
	return nb


## indices of every piece with nothing sound underneath it
func loose(b: Dictionary) -> Array:
	var nb := neighbours(b)
	var n: int = b.pc.size()
	var out := []
	# a storey that has lost most of its walls cannot carry what is above it
	var cut_y := 1e9
	if b.kind in ["house", "tower", "tent"]:
		var cnt := {}
		for q in b.pc:
			if q.on:
				cnt[q.ly] = cnt.get(q.ly, 0) + 1
		for y in b.lay:
			if b.lay[y] >= 6 and cnt.get(y, 0) < b.lay[y] * .40:
				cut_y = minf(cut_y, y)
	var bad := {}
	for round_ in 4:
		var cost := PackedInt32Array()
		cost.resize(n)
		cost.fill(99)
		var lv := [[], [], [], [], []]
		var lim: int = b.lim
		if lim > 4:
			lim = 1
		for i in n:
			var q: Dictionary = b.pc[i]
			if q.on and not bad.has(i) and q.x.origin.y - q.e.y < b.p.y + 6.0 and q.x.origin.y - q.e.y < G.terrain.h(q.x.origin.x, q.x.origin.z) + .42:
				cost[i] = 0
				lv[0].append(i)
		for c in lim + 1:
			var st: Array = lv[c]
			while st.size() > 0:
				var i: int = st.pop_back()
				if cost[i] != c:
					continue
				for e in nb[i]:
					var j: int = e[0]
					if not b.pc[j].on or bad.has(j) or b.pc[j].ly > cut_y:
						continue
					var w: int = 0 if b.lim > 4 else e[1]
					if c + w <= lim and cost[j] > c + w:
						cost[j] = c + w
						lv[c + w].append(j)
		# long beams need holding at both ends, or in the middle
		var again := false
		for i in n:
			var q: Dictionary = b.pc[i]
			if q.on and cost[i] < 99 and not bad.has(i) and q.k == "p_beam" and q.e.y < .45 and q.half.x > 1.2 and b.lim < 5:
				var ax: Vector3 = q.x.basis.x.normalized()
				var lo := 9.0
				var hi := -9.0
				for e in nb[i]:
					var o: Dictionary = b.pc[e[0]]
					if o.on and cost[e[0]] < 99 and o.x.origin.y < q.x.origin.y - .05:
						var t: float = (o.x.origin - q.x.origin).dot(ax) / q.half.x
						lo = minf(lo, t - .1)
						hi = maxf(hi, t + .1)
				if lo > .12 or hi < -.12:
					bad[i] = true
					again = true
		if not again:
			for i in n:
				if b.pc[i].on and cost[i] == 99:
					out.append(i)
			return out
	for i in bad:
		if b.pc[i].on:
			out.append(i)
	return out


func _collapse(b: Dictionary) -> void:
	await G.wait(.12)
	while thinking == Engine.get_process_frames():   # one house a frame
		await get_tree().process_frame
	thinking = Engine.get_process_frames()
	for pass_ in 30:
		var fall := loose(b)
		if fall.is_empty():
			break
		fall.sort_custom(func(x, y): return b.pc[x].x.origin.y < b.pc[y].x.origin.y)
		if fall.size() > 110:
			fall.resize(110)
		if fall.size() > 6:
			PhysicsServer3D.body_set_space(b.body, RID())
		for i in fall:
			drop_piece(b, i)
		if fall.size() > 6:
			PhysicsServer3D.body_set_space(b.body, get_world_3d().space)
		if fall.size() > 4:
			Sfx.at("rubble", b.p, 3)
			G.fx.shake(.12, b.p)
			G.fx.dust(b.pc[fall.pick_random()].x.origin, 2.2)
		await G.wait(.07)
	b.erase("chk")


func rebuild(p: Vector3, r: float) -> void:
	row.rebuild(p, r)
	for b in list:
		if b.p.distance_to(p) > r + b.r:
			continue
		var changed: bool = b.alive < b.pc.size()
		b.burn.clear()
		if changed:
			PhysicsServer3D.body_set_space(b.body, RID())
		for i in b.pc.size():
			var q: Dictionary = b.pc[i]
			if q.ch > 0:
				q.ch = 0.0
				char_(b, q)
			if changed and not q.on:
				q.on = true
				b.mm[q.k].multimesh.set_instance_transform(q.mi, q.x)
				if q.has("fi"):
					b.fm.set_instance_transform(q.fi, _box(q))
				PhysicsServer3D.body_set_shape_disabled(b.body, i, false)
				if i % 9 == 0 and r < 500:
					G.fx.burst(q.x.origin, "time", 3, 1.0, .25, .6)
		b.alive = b.pc.size()
		if changed:
			PhysicsServer3D.body_set_space(b.body, get_world_3d().space)
		if b.has("mill") and not b.has("spin"):
			_sail(b)


## a friend who joins: this house as it stands now
func catch_up(n: int, on: PackedByteArray) -> void:
	if n < 0 or n >= list.size():
		return
	if on.is_empty():      # flattened, and nobody counted
		row.flat(list[n])
		return
	row.open(list[n])
	if on.size() != list[n].pc.size():
		return
	var b: Dictionary = list[n]
	for i in on.size():
		var q: Dictionary = b.pc[i]
		if on[i] & 1 == 0 and q.on:
			_hide(b, i)
		q.ch = (on[i] >> 1) / 100.0
		if q.on and q.ch > 0:
			char_(b, q)


# ------------------------------------------------------------ flying rubble
func add_debris(k: String, xf: Transform3D, v: Vector3, col := Color.WHITE) -> void:
	if debris.size() >= DCAP:
		debris.pop_front()
	debris.append({"k": k, "p": xf.origin, "b": xf.basis, "v": v, "ax": G.rv().normalized(), "w": randf_range(2, 9), "t": randf_range(9, 15), "z": false, "c": col})


func scatter(k: String, p: Vector3, n: int, sp: float, push := Vector3.ZERO, s := 1.0, col := Color.WHITE) -> void:
	for i in n:
		var b := Basis.from_euler(G.rv(3.0)).scaled(Vector3.ONE * s * randf_range(.35, .8))
		var d: Vector3 = G.rv()
		d.y = absf(d.y) + .5
		add_debris(["p_stone0", "p_stone1", "p_stone2"].pick_random() if k == "p_stone0" else k, Transform3D(b, p + G.rv(.6)), d * sp + push, col)


func _process(dt: float) -> void:
	dt *= G.ts
	if spin:
		spin.rotation.z += dt * .5
	var cnt := {}
	for k in dmm:
		cnt[k] = 0
	var T = G.terrain
	var forces: bool = G.fields.size() > 0
	for i in range(debris.size() - 1, -1, -1):
		var q: Dictionary = debris[i]
		q.t -= dt
		if q.t <= 0:
			debris.remove_at(i)
			continue
		var f: Vector3 = G.magic.force(q.p) if forces else Vector3.ZERO
		if q.z and f.length_squared() > 60.0:
			q.z = false
		if not q.z:
			q.v += (f + Vector3(0, -22.0, 0)) * dt
			q.p += q.v * dt
			q.b = Basis(q.ax, q.w * dt) * q.b
			var g: float = T.h(q.p.x, q.p.z) + .14
			if q.p.y < g:
				q.p.y = g
				if q.v.y < -9 and randf() < .12:
					G.fx.burst(q.p, "earth", 4, 2.0, .2, .4)
				q.v = Vector3(q.v.x * .55, -q.v.y * .28, q.v.z * .55)
				q.w *= .6
				if q.v.length_squared() < 1.2:
					q.z = true
		var n: int = cnt[q.k]
		cnt[q.k] = n + 1
		if q.z and q.t >= 1.0 and q.get("n", -1) == n:   # lying still, and drawn already
			continue
		q["n"] = n if q.z and q.t >= 1.0 else -1
		dmm[q.k].set_instance_transform(n, Transform3D(q.b.scaled(Vector3.ONE * minf(1.0, q.t)) if q.t < 1.0 else q.b, q.p))
		dmm[q.k].set_instance_color(n, q.c)
	for k in dmm:
		dmm[k].visible_instance_count = cnt[k]
