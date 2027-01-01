extends Node3D
## Puts the world together and runs the adventure (and the sandbox).
var playing := false
var auto_in := Vector2.ZERO
var hot = null
var photo := false
var horde              # everybody's shadows
var clash              # what happens when two great beams meet
var legends: Node3D
var slow := 1.0
var stop_until := -1.0
var stop_held := false     # somebody else stopped it: you are part of the scenery
var stop_tick := 0
var owed := []             # blows struck in stopped time, delivered when it starts again
var biome_name := ""
var offer_cache := []
var offer_day := -1
var sun: DirectionalLight3D
var sun_v := Vector3.UP      # towards it, whether it is up or not
var env: Environment
var sky_m: ShaderMaterial
var sky: Node3D
var saga: Node3D
var mobs: Node3D
var spawn_t := 3.0
var slow_t := 0.0
var save_t := 30.0
var title_t := 0.0
var sea: MeshInstance3D
var foot := Vector3(1, 0, 6)      # where the grass is
var base_paint := {}      # the rot as it was in the beginning, tile by tile
var guards_up := {}
var boss_day := -1
var kills0 := 0
var beams := {}
var fight_t := 0.0
var calm := []           # places that were just cleared: [where, until]
var checks = null
var lost_duel := false
const DAY := 720.0
const BED := {"meadow": "amb_day", "autumn": "amb_day", "lake": "amb_day", "forest": "amb_forest", "peaks": "amb_wind", "volcano": "amb_volcano", "canyon": "amb_canyon", "desert": "amb_desert", "swamp": "amb_swamp", "jungle": "amb_jungle"}
const BN := {"meadow": "Sunmeadow", "forest": "Rootwood", "peaks": "Frostcrown", "volcano": "Mount Cinder", "canyon": "Rust Mesa", "lake": "Mirrormere", "swamp": "Hollowbog", "autumn": "Emberleaf Hills", "desert": "The Singing Dunes", "jungle": "Tanglewild"}


func _ready() -> void:
	DisplayServer.window_set_title.call_deferred("Wildbrew")
	G.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	G.ui = load("res://scripts/board.gd").new()
	add_child(G.ui)
	G.ui.setup()
	var cr := ColorRect.new()
	cr.color = Color("21173a")
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	G.ui.root.add_child(cr)
	var l: Label = G.ui.lab("Growing the world...", 34, Color("ffe07a"), true)
	cr.add_child(G.ui.place(l, .5, .5, Vector2.ZERO, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH))
	await get_tree().process_frame
	await get_tree().process_frame
	_build()
	await get_tree().process_frame
	await get_tree().process_frame
	cr.queue_free()
	if G.test:
		checks = load("res://scripts/checks.gd").new()
		checks.run(self)
	elif G.shot:
		checks = load("res://scripts/checks.gd").new()
		checks.shots(self)
	else:
		to_title()


func _node(p: String, n: String) -> Node3D:
	var q: Node3D = load("res://scripts/%s.gd" % p).new()
	q.name = n
	add_child(q)
	return q


func _build() -> void:
	G.fx = _node("fx", "Fx")
	G.fx.setup()
	G.terrain = _node("terrain", "Terrain")
	G.terrain.setup()
	_lap("terrain")
	G.magic = _node("magic", "Magic")
	legends = _node("gear", "Legends")
	G.magic.mag = G.magic
	G.magic.legs = legends
	legends.mag = G.magic
	legends.legs = legends
	mobs = Node3D.new()
	add_child(mobs)
	_sky()
	G.world = _node("world", "World")
	G.world.setup()
	_lap("world")
	G.terrain.begin(Vector3(1, 0, 6))
	for h in G.world.hearts:
		var p: Vector3 = h.global_position + Vector3(4096, 0, 4096)
		for z in range(int(p.z - 52) >> 6, (int(p.z + 52) >> 6) + 1):
			for x in range(int(p.x - 52) >> 6, (int(p.x + 52) >> 6) + 1):
				base_paint[z * 128 + x] = G.terrain._tile4(z * 128 + x)
	sky = _node("sky", "Weather")
	sky.setup()
	horde = _node("horde", "Horde")
	clash = _node("clash", "Clash")
	G.life = load("res://scripts/life.gd").new()
	add_child(G.life)
	saga = _node("saga", "Saga")
	_node("march", "March")
	G.duel = load("res://scripts/waves.gd").new()
	add_child(G.duel)
	_water()
	_grass()
	_far()
	_lap("grass")
	G.player = load("res://scripts/player.gd").new()
	add_child(G.player)
	G.player.setup()
	G.luna = load("res://scripts/luna.gd").new()
	add_child(G.luna)
	G.luna.setup()
	_lap("player")
	G.player.global_position = G.terrain.at(Vector3(1, 0, 6))
	for h in G.world.hearts:
		var f := func(t): return .35 + t * .9
		var b: MeshInstance3D = G.fx.mi(G.fx.lathe("hbeam", f, 1.0, 20, 14), G.fx.swirl_mat([Color("ffd0f4"), Color("ff5ac8"), Color("7a1a8a")], {"rep": Vector2(2, 3), "scroll": Vector2(.15, -.5), "cut": .40, "fade_a": .02, "fade_b": .75, "power": 1.7}), h.global_position + Vector3(0, 3, 0))
		b.scale = Vector3(1.4, 95, 1.4)
		beams[h.get_meta("id")] = b
	var cl := CanvasLayer.new()
	cl.layer = 5
	var pr := ColorRect.new()
	pr.set_anchors_preset(Control.PRESET_FULL_RECT)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.material = G.shader_mat("post")
	cl.add_child(pr)
	add_child(cl)
	G.fx.post = pr.material
	G.world.flats.bake()


func _lap(s: String) -> void:
	if G.test or G.shot:
		print("built ", s, " ", Time.get_ticks_msec(), " ms")


func _sky() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var s := Sky.new()
	sky_m = G.shader_mat("sky")
	s.sky_material = sky_m
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.4, .43, .6)
	env.ambient_light_energy = .5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = .42
	env.glow_strength = .95
	env.glow_bloom = .02
	env.glow_hdr_threshold = 1.05
	env.glow_hdr_scale = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_density = .0004
	env.fog_sky_affect = 0.0
	env.fog_height = 5.0
	env.fog_height_density = .002
	env.fog_sun_scatter = .15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.10
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	G.fx.env = env
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 130
	sun.directional_shadow_split_1 = .07
	sun.directional_shadow_split_2 = .2
	sun.directional_shadow_split_3 = .5
	sun.shadow_bias = .04
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = .6
	add_child(sun)


## The sea has no end. A disc that comes along with you: small steps where you are, ever larger ones as far as anybody could see
func _water() -> void:
	sea = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	const SEG := 72
	var rs := [0.0]
	var r := 60.0
	while r < 400000.0:
		rs.append(r)
		r *= 1.42
	for i in rs.size():
		for j in SEG:
			st.add_vertex(Vector3(cos(j * TAU / SEG) * rs[i], 0, sin(j * TAU / SEG) * rs[i]))
	for i in rs.size() - 1:
		for j in SEG:
			var a := i * SEG + j
			var b := i * SEG + (j + 1) % SEG
			for q in [a, a + SEG, b, b, a + SEG, b + SEG]:
				st.add_index(q)
	sea.mesh = st.commit()
	sea.custom_aabb = AABB(Vector3(-14000, -2, -14000), Vector3(28000, 4, 28000))
	sea.material_override = G.shader_mat("water")
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	# lakes and streams up in the hills, as long as they are too far away to really run
	var T = G.terrain
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for q in T.info.lakes:
		var c := Vector3(q[0], q[3], q[1])
		for j in 32:
			for v in [Vector3.ZERO, Vector3(cos(j * TAU / 32), 0, sin(j * TAU / 32)), Vector3(cos((j + 1) * TAU / 32), 0, sin((j + 1) * TAU / 32))]:
				st.add_vertex(c + v * q[2] * 1.9)
	for q in T.info.rills:
		var was := []
		for i in range(1, q.size() - 1):
			var a := Vector2(q[i][0], q[i][1])
			var b := Vector2(q[i + 1][0], q[i + 1][1])
			var n := maxi(1, int(a.distance_to(b) / 8.0))
			var s = (b - a).normalized().orthogonal() * (q[0] + 7.0)
			for k in n + 1:
				var p := a.lerp(b, k / float(n))
				var y := -999.0
				for z in [-3.0, 0.0, 3.0]:
					for x in [-3.0, 0.0, 3.0]:
						var l: float = T.water.stands(p.x + x, p.y + z)
						if l > .01:
							y = l if y < -900 else minf(y, l)
				if y < -900:
					was = []
					continue
				var now := [Vector3(p.x - s.x, y, p.y - s.y), Vector3(p.x + s.x, y, p.y + s.y)]
				if was.size() > 0:
					for v in [was[0], was[1], now[0], was[1], now[1], now[0]]:
						st.add_vertex(v)
				was = now
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = G.shader_mat("water", {"high": 1.0})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _tuft(blades: int, w: float, hh: float, spread: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in blades:
		var a := i * TAU / blades + rng.randf() * .8
		var o := Vector3(cos(a), 0, sin(a)) * spread * sqrt(rng.randf())
		var lean := Vector3(cos(a), 0, sin(a)) * rng.randf_range(.10, .42) * hh
		var sd := Vector3(-sin(a + .5), 0, cos(a + .5)) * w * rng.randf_range(.75, 1.25)
		var h2 := hh * rng.randf_range(.62, 1.15)
		var pts := []
		for k in 3:
			var t: float = [0.0, .5, 1.0][k]
			pts.append([o + lean * t * t + Vector3(0, h2 * t, 0), sd * [1.0, .72, 0.0][k], t])
		for k in 2:
			var p0: Array = pts[k]; var p1: Array = pts[k + 1]
			var q := [[p0[0] - p0[1], p0[2]], [p0[0] + p0[1], p0[2]], [p1[0] + p1[1], p1[2]], [p0[0] - p0[1], p0[2]], [p1[0] + p1[1], p1[2]], [p1[0] - p1[1], p1[2]]]
			for z in (6 if k == 0 else 3):
				st.set_color(Color.WHITE)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0, q[z][1]))
				st.add_vertex(q[z][0])
	st.index()
	return st.commit()


func _bloom_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := func(p: Vector3, u: float, c: Color):
		st.set_color(c)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, u))
		st.add_vertex(p)
	for q in [[Vector3(0, 0, 0), .62, 1.0], [Vector3(.28, 0, .12), .46, .75], [Vector3(-.16, 0, .26), .54, .85]]:
		var o: Vector3 = q[0]
		var top := o + Vector3(.02, q[1], .02)
		for d in [Vector3(.014, 0, 0), Vector3(0, 0, .014)]:
			v.call(o - d, 0.0, Color.WHITE); v.call(o + d, 0.0, Color.WHITE); v.call(top, .45, Color.WHITE)
		var n := 5
		for i in n:
			var a := i * TAU / n
			var r: float = .085 * q[2]
			var c0 := top
			var l := top + Vector3(cos(a - .5) * .85, .75, sin(a - .5) * .85) * r
			var m := top + Vector3(cos(a) * 1.1, .85, sin(a) * 1.1) * r
			var rr := top + Vector3(cos(a + .5) * .85, .75, sin(a + .5) * .85) * r
			v.call(c0, .9, Color(.85, .85, .85)); v.call(l, .95, Color.WHITE); v.call(m, 1.0, Color.WHITE)
			v.call(c0, .9, Color(.85, .85, .85)); v.call(m, 1.0, Color.WHITE); v.call(rr, .95, Color.WHITE)
		for i in 6:
			var a := i * TAU / 6
			var b2 := (i + 1) * TAU / 6
			var y := Color(1.0, .72, .08)
			v.call(top + Vector3(0, .05, 0), .9, y); v.call(top + Vector3(cos(a), .55, sin(a)) * .04 * q[2], .9, y); v.call(top + Vector3(cos(b2), .55, sin(b2)) * .04 * q[2], .9, y)
	st.index()
	return st.commit()


## arching fronds for the forest floor
func _fern_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := func(p: Vector3, u: float):
		st.set_color(Color.WHITE)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, u))
		st.add_vertex(p)
	for i in 7:
		var a := i * TAU / 7 + sin(i * 9.0) * .3
		var f := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-sin(a), 0, cos(a))
		var L := .85 + .25 * sin(i * 5.0)
		var at_ := func(t: float) -> Vector3: return f * L * t * (1.0 - .18 * t) + Vector3(0, L * (1.05 * t - .95 * t * t), 0)
		for k in 6:
			var t := .12 + k * .145
			var w := .27 * sin(PI * pow(t, .75)) + .03
			var p0: Vector3 = at_.call(t - .06)
			var p1: Vector3 = at_.call(t + .10)
			for e in [-1.0, 1.0]:
				v.call(p0, t); v.call(p1, t + .1); v.call(at_.call(t + .13) + s * e * w - Vector3(0, w * .25, 0), minf(1.0, t + .3))
	st.index()
	return st.commit()


## grass is planted in patches that come along with you. What is behind you, out of reach or on bare rock costs nothing
func _layer(m: Mesh, n: int, span: float, cells: int, inner: float, outer: float, tall: float, flower := 0.0, fern := 0.0) -> void:
	var st := span / cells
	var each := n / (cells * cells)
	var mat: ShaderMaterial = G.shader_mat("grass", {"inner": inner, "outer": outer, "tall": tall, "flower": flower, "fern": fern})
	var side := int(ceil(sqrt(float(each))))
	for c in cells * cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = each
		for i in each:
			var p := Vector3((i % side + randf()) * st / side, 0, (i / side + randf()) * st / side)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU), p))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		turf.append({"n": mi, "o": Vector2(c % cells, c / cells) * st, "s": span, "c": st, "in": inner - 3.0, "out": outer, "fern": fern > 0, "at": Vector2(1e9, 0), "any": false})


var turf := []
var turf_i := 0
var turf_p := Vector2(1e9, 0)
func _turf() -> void:
	var p := Vector2(foot.x, foot.z)
	var move := p.distance_squared_to(turf_p) > .2
	if move:
		turf_p = p
	turf_i += 1
	for i in turf.size():
		var q: Dictionary = turf[i]
		if not move and (i + turf_i) % 48 != 0:
			continue
		var o: Vector2 = q.o + ((p - q.o - Vector2.ONE * q.c * .5) / q.s).round() * q.s
		if o != q.at or (i + turf_i) % 48 == 0:      # moved, or somebody may have been digging
			_patch(q, o)
		var dx := absf(p.x - o.x - q.c * .5)
		var dz := absf(p.y - o.y - q.c * .5)
		var h: float = q.c * .5
		var near := Vector2(maxf(dx - h, 0), maxf(dz - h, 0)).length()
		q.n.visible = q.any and near < q.out and Vector2(dx + h, dz + h).length() > q["in"]


func _patch(q: Dictionary, o: Vector2) -> void:
	var T = G.terrain
	q.at = o
	q.any = false
	var lo := 1e9
	var hi := -1e9
	for z in 4:
		for x in 4:
			var a: float = o.x + q.c * x / 3.0
			var b: float = o.y + q.c * z / 3.0
			var y: float = T.h(a, b)
			lo = minf(lo, y)
			hi = maxf(hi, y)
			if y > .2 and (q.fern or T.grass(a, b) > .04):
				q.any = true
	q.n.position = Vector3(o.x, 0, o.y)
	q.n.custom_aabb = AABB(Vector3(-1, lo - 4.0, -1), Vector3(q.c + 2.0, hi - lo + 9.0, q.c + 2.0))


func _grass() -> void:
	_layer(_tuft(7, .040, .62, .22), 36400, 56, 8, 0, 24.5, 1.0)
	_layer(_tuft(5, .092, .66, .46), 32850, 150, 10, 21, 67, 1.12)
	_layer(_bloom_mesh(), 4960, 96, 7, 0, 41, 1.0, 1.0)
	_layer(_fern_mesh(), 4090, 114, 8, 0, 50, 1.0, 0.0, 1.0)


func _far() -> void:
	# the academy that expelled you, on its rock out at sea. Nobody gets there
	var c0 := Vector3(900, 0, -8300)
	var stone: ShaderMaterial = G.shader_mat("far", {"col": Color(.62, .66, .82), "haze": .10, "top": 900.0})
	var roof: ShaderMaterial = G.shader_mat("far", {"col": Color(.26, .30, .62), "haze": .08, "top": 900.0})
	var cyl := func(p: Vector3, r0: float, r1: float, h: float, m: Material):
		var c := CylinderMesh.new()
		c.bottom_radius = r0; c.top_radius = r1; c.height = h; c.radial_segments = 20
		var q := MeshInstance3D.new()
		q.mesh = c
		q.material_override = m
		q.position = p + Vector3(0, h * .5, 0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
	cyl.call(c0 - Vector3(0, 10, 0), 190.0, 96.0, 130.0, G.shader_mat("far", {"col": Color(.38, .46, .62), "haze": .12, "top": 900.0}))
	for q in [[0, 0, 13, 95], [26, 10, 8, 62], [-24, 12, 8, 70], [10, -22, 7, 78], [-14, -18, 6, 56], [38, -12, 6, 44], [-38, -6, 6, 48]]:
		var p := c0 + Vector3(q[0] * 2, 105, q[1] * 2)
		cyl.call(p, q[2] * 2.0, q[2] * 1.84, q[3] * 2.0, stone)
		cyl.call(p + Vector3(0, q[3] * 2, 0), q[2] * 2.5, q[2] * 2.3, 8.0, stone)
		cyl.call(p + Vector3(0, q[3] * 2 + 8, 0), q[2] * 2.4, .1, q[2] * 6.0, roof)


# ------------------------------------------------------------ starting & stopping
func to_title() -> void:
	G.net.stop()
	playing = false
	G.player.drop_all()
	Sfx.hush(true)
	photo = true
	slow = 1.0
	start_time()
	clear_mobs()
	G.ui.hud.visible = false
	G.sandbox = false
	G.day_t = .34
	G.ui.show_panel("title")
	Sfx.play_music("music_day")


func begin(mode: String) -> void:
	var guest := mode == "join"   # a friend's world, your own hat, bag and book
	G.duel.lobby = G.net.info.lobby if guest else mode == "arena"
	if mode == "arena":   # the waiting room: any spell you like until it starts
		mode = "sandbox"
	G.sandbox = G.net.info.sandbox if guest else mode == "sandbox"
	G.rules_set = guest
	if not guest:
		G.rules = (G.FREE if G.sandbox else G.STORY).duplicate()
	G.reset()
	if (mode == "load" or guest and not G.sandbox) and not G.load_save():
		G.reset()
	if guest:
		G.net.own_day = G.day
		G.day = int(G.net.info.day)
		G.day_t = float(G.net.info.day_t)
	if G.sandbox:
		G.tut = 9
		var set_ := [D.from_parts("fire", "bomb", "giant"), D.from_parts("water", "serpent", "homing", "ice"), D.from_parts("storm", "beam", "chain"), D.leg_spell("nuke"), D.leg_spell("tornado"), D.leg_spell("tidebind"), D.leg_spell("fly"), D.leg_spell("raise")]
		for i in 8:
			G.bar[i] = set_[i]
	apply_world()
	var p = G.player
	p.restyle()
	p.hp = G.max_hp(); p.mana = G.max_mana()
	p.revive()
	p.buffs.clear(); p.sides.clear(); p.cds.clear()
	p.sel = 0
	p.global_position = G.terrain.at(Vector3(1, 0, 6))
	p.vel = Vector3.ZERO
	p.yaw = .55; p.pitch = -.16
	photo = false
	playing = true
	kills0 = G.tally.kills
	offer_day = -1
	G.ui.stock_day = -1
	G.ui.rec = []; G.ui.last_made = null; G.ui.last_rec = []
	G.ui.hud.get_node("keys").text = "C cauldron   Tab book   M map   Q potion   E use\nX sandbox   N random spell   [ ] step" if G.sandbox else "C cauldron   K set one down   Tab book\nM map   Q potion   E use"
	G.ui.hud.visible = true
	G.ui.close()
	saga.begin()
	G.life.begin()
	if G.duel.lobby:
		G.ui.banner("The Colosseum", "Warm up with any spell you like until it starts. X opens the workbench", Color("ffe07a"))
	if guest:
		var at: Vector3 = G.net.info.at   # step out next to your friend
		if at.y > 600.0 and at.y < 5000.0:      # who is on the way to the moon just now
			at = G.terrain.at(Vector3(1, 0, 6))
		var to: Vector3 = G.terrain.at(at + Vector3(2.5, 0, 1.0))
		p.global_position = to if absf(to.y - at.y) < 3.0 and to.y > .3 else at
		return
	for i in 5:
		spawn("chicken", G.terrain.at(Vector3(36, 0, 30) + G.disc(9)), {"team": 2})
	if G.sandbox:
		if not G.duel.lobby: G.ui.banner("Sandbox", "Press X to build any spell. Nothing costs anything", Color("8af0b0"))
		for i in 6:
			spawn(["gloop", "shroom", "skeleton"][i % 3], G.terrain.at(Vector3(-8, 0, -24) + G.disc(7)))
	elif mode == "load":
		G.ui.banner("Welcome back", "Day %d" % G.day, Color("ffe07a"))
	else:
		G.ui.banner("Wildbrew", "You were expelled for \"unlicensed soup\". The First Headmaster signed it himself", Color("ffe07a"))
		G.ui.banner("He sits behind the Last Door", "Break its four seals, open it, and ask for your place back", Color("d8b8ff"))


func clear_mobs() -> void:
	for c in G.creatures.duplicate():
		if c.kind != "player":
			c.queue_free()
			G.creatures.erase(c)
	guards_up.clear()
	horde.gone()
	G.ui.boss_c = null


func reset_world() -> void:
	var T = G.terrain
	T.restore()
	sky.reset()
	legends.reset()
	var W = G.world
	W.debris.clear()
	W.fire.clear()
	W.burning.clear()
	W.halves.clear()
	W.rebuild_(Vector3.ZERO, 20000)
	W.riddles.restore()
	W.gems.reset()
	W.kettles.restore()
	for c in W.chests:
		if not c.on:
			c.on = true
			c.lid.rotation.x = 0
			c.n.position = T.at(c.p)
		if c.ground:
			c.p.y = T.h(c.p.x, c.p.z)
			c.n.position.y = c.p.y
	for it in W.wild:
		if it.n != null and it.on:
			W._come_down(it)
		elif it.n == null:
			W._foot(it)


func apply_world() -> void:
	_blight_back()
	clear_mobs()
	G.world.gems.reset()
	G.world.kettles.restore()
	for id in G.world.late:   # nothing planted in another game
		if G.world.late[id].on:
			G.world.vanish_(G.world.late[id])
		G.world.late[id]["gone"] = true
	for h in G.world.hearts:
		var id: String = h.get_meta("id")
		var gone: bool = id in G.net.info.hearts if G.net.client else G.hearts.has(id)
		h.visible = not gone
		h.set_meta("hp", 900.0)
		beams[id].visible = not gone
		if gone:
			_purge0(h.global_position)
	reset_world()


## which hearts of this world are already broken
func world_hearts() -> Array:
	return G.world.hearts.filter(func(h): return not h.visible).map(func(h): return h.get_meta("id"))


## the rot round a heart belongs to the land for as long as the heart beats
func _purge0(p: Vector3) -> void:
	var T = G.terrain
	T._rect(p, 50)
	for z in range(-50, 51):
		for x in range(-50, 51):
			var a := int(p.z + T.H) + z
			var b := int(p.x + T.H) + x
			T.was_p[(a >> 6) * T.TN + (b >> 6)][((a & 63) << 6 | (b & 63)) * 4 + 3] = 0


## and is there again in another game
func _blight_back() -> void:
	for k in base_paint:
		G.terrain.hold_tile(k)
		G.terrain.was_p[k] = base_paint[k].duplicate()


# ------------------------------------------------------------ creatures
func spawn(k: String, p: Vector3, o := {}) -> Node3D:
	var c = load("res://scripts/creature.gd").make(k)
	c.team = o.get("team", 0)
	c.own_ = G.net.me if c.team == 1 and not k in G.NPC else 0
	c.elite = o.get("elite", false)
	c.boss = o.get("boss", false)
	c.guard = o.get("guard", null)
	c.life = o.get("life", -1.0)
	c.prop = o.get("prop", [])
	c.home = p
	if o.get("asleep", false):
		c.asleep = true
	mobs.add_child(c)
	c.global_position = p
	c.setup(k, o.get("scale", 1.0) * (1.4 if c.elite else 1.0), o.get("tint", Color(1, .55, .2, .22) if c.elite else Color(1, 1, 1, 0)), 1 if G.sandbox or c.team != 0 else 1 + int(G.level * .5) + G.hearts.size())
	return c


func folk_down(c) -> void:
	G.life.folk_down(c)


func _director(dt: float) -> void:
	G.life.tick(dt)
	if G.net.client:
		return
	if not G.duel.on:
		saga.tick(dt)
	var both: Array = G.net.folk()
	var pl: Vector3 = both.pick_random().global_position
	for h in G.world.hearts:
		var id: String = h.get_meta("id")
		if h.visible and not guards_up.has(id) and G.net.gap(h.global_position) < 62 and G.rules.mobs and not G.duel.on:
			guards_up[id] = true
			var k: String = {"grove": "shroom", "peak": "wraith", "mesa": "golem", "bog": "skeleton"}[id]
			for i in (3 if k == "golem" else 5):
				var a := i * TAU / 5
				spawn(k, G.terrain.at(h.global_position + Vector3(cos(a), 0, sin(a)) * 8), {"guard": h, "elite": i == 0})
			G.ui.banner(h.get_meta("name"), "Defeat its guardians, then break it", Color("ff8ad8"))
			G.net.tell("news", [h.get_meta("name"), "Defeat its guardians, then break it", Color("ff8ad8")])
	if boss_day != G.day and Vector2(pl.x, pl.z).distance_to(G.world.LAVA_P) < 85 and not G.sandbox and not G.duel.on:
		boss_day = G.day
		var b := spawn("dragon", G.world.crater(12), {"boss": true})
		G.ui.boss(b)
		G.ui.banner("Cindermaw, the Old Flame", "It would like its mountain back", Color("ff8a5a"))
		Sfx.ui("roar", 2, .7)
	if G.sandbox or not G.rules.mobs:
		return
	spawn_t -= dt
	if spawn_t > 0:
		return
	spawn_t = 3.5
	var night := is_night()
	var n := 0
	for c in G.creatures.duplicate():
		if c.team != 0:
			continue
		var far: float = G.net.gap(c.global_position)
		if far > 155 and not c.boss and not c.keep:
			if c.guard:
				guards_up.erase(c.guard.get_meta("id"))
			G.creatures.erase(c)
			c.queue_free()
		elif not c.guard and not c.keep and not c.boss:
			n += 1
	calm = calm.filter(func(q): return q[1] > G.now)
	if pl.y > 900.0:
		return
	if n >= (13 if night else 9) * (1.0 + .6 * mini(4, both.size() - 1)):
		return
	var a := randf() * TAU
	var p: Vector3 = G.terrain.at(pl + Vector3(cos(a), 0, sin(a)) * randf_range(62, 105))
	if not unseen(p):
		return
	for q in calm:
		if p.distance_to(q[0]) < 75:
			return
	if absf(p.x) > 4070 or absf(p.z) > 4070 or p.y < .5 or G.terrain.normal(p.x, p.z).y < .75:
		return
	if Vector2(p.x, p.z).length() < 27 or Vector2(p.x - 44, p.z - 34).length() < 55:
		return
	if G.life.in_town(p, false):
		return
	var t: Array = {
		"meadow": ["gloop", "gloop", "shroom", "grub", "grub"] if not night else ["skeleton", "skeleton", "gloop", "wraith", "bat", "bat"],
		"forest": ["shroom", "snapper", "grub", "weaver", "skeleton", "troll"] if not night else ["shroom", "wraith", "wolf", "bat", "weaver", "troll"],
		"peaks": ["golem", "sprite", "sprite", "wolf", "ram"] if not night else ["wraith", "wolf", "wolf", "sprite", "squire"],
		"volcano": ["imp", "imp", "golem", "snail", "snail"], "canyon": ["golem", "skeleton", "scorpion", "sentry", "grub"] if not night else ["golem", "skeleton", "bat", "sentry", "squire"],
		"lake": ["gloop", "gloop", "lurker", "chicken"] if not night else ["lurker", "wraith", "bat", "gloop"], "swamp": ["wraith", "skeleton", "lurker", "lurker", "snapper", "gloop"],
		"autumn": ["shroom", "skeleton", "grub", "troll", "weaver"] if not night else ["skeleton", "bat", "wraith", "squire"], "desert": ["skeleton", "scorpion", "scorpion", "shark", "shark"] if not night else ["scorpion", "shark", "skeleton", "imp"],
		"jungle": ["snapper", "snapper", "weaver", "gloop", "troll"] if not night else ["weaver", "wraith", "bat", "snapper"]}[G.terrain.biome_at(p.x, p.z)]
	var k: String = t.pick_random()
	if k == "chicken":
		spawn(k, p, {"team": 2})
		return
	var el := randf() < .08 + G.level * .004
	for i in (1 if k in ["golem", "troll", "sentry", "snail"] or el else randi_range(4, 6) if k == "bat" else randi_range(1, 2) if k in ["lurker", "squire", "shark", "ram"] else randi_range(2, 4)):
		spawn("shaman" if k == "grub" and i == 1 else k, G.terrain.at(p + G.disc(3.5)), {"elite": el and i == 0})

## far from everyone, and either behind them or behind a hill
func unseen(p: Vector3) -> bool:
	if G.net.gap(p) < 58:
		return false
	for f in G.net.folk():
		var eye: Vector3 = f.global_position + Vector3(0, 2.5, 0)
		var to: Vector3 = p + Vector3(0, 1.5, 0) - eye
		if to.normalized().dot(f.facing()) < .35:
			continue
		var hid := false
		for i in range(1, 12):
			var q: Vector3 = eye + to * (i / 12.0)
			if G.terrain.h(q.x, q.z) > q.y:
				hid = true
				break
		if not hid and to.length() < 95:
			return false
	return true


## a creature fell here: the rest keep away for a few minutes
func calmed(p: Vector3) -> void:
	for q in calm:
		if q[0].distance_to(p) < 14:
			q[1] = G.now + 240.0
			return
	calm.append([p, G.now + 240.0])


func cleanse(h: Node3D) -> void:
	if not h.visible:
		return
	G.net.tell("cleanse", [h.get_meta("id")])
	cleanse_(h)


func cleanse_(h: Node3D) -> void:
	var id: String = h.get_meta("id")
	var mine: bool = not G.hearts.has(id)   # a guest may have broken this one at home already
	G.hearts[id] = true
	h.visible = false
	beams[id].visible = false
	var p := h.global_position
	if G.net.gap(p) < 150:
		G.fx.flash(Color(1, .95, .85), .8)
	G.fx.boom(p + Vector3(0, 2, 0), 12, "light", "nature")
	G.fx.ring(p, 46, "light", 1.6, .2)
	G.fx.pillar(p, 4, 60, "light", 2.0)
	Sfx.ui("legend")
	_purge0(p)
	for i in 6:
		G.world.drop(G.world.rare_ing(.6), p + Vector3(0, 2, 0))
	G.world.drop_gold(60, p + Vector3(0, 2, 0))
	if not G.sandbox:
		G.world.drop("scroll", p + Vector3(0, 2, 0))
	var n: int = G.hearts.size()
	if mine:
		if n == 1:
			G.ui.banner("Fourth slot unlocked", "Add a fourth ingredient to fuse a second element", Color("ffe07a"))
		elif n == 2:
			G.ui.banner("Fifth slot unlocked", "Add a fifth ingredient for a second twist", Color("ffe07a"))
		else:
			G.ui.banner("The land breathes again", "%d of 4 hearts cleansed" % n, Color("a8ffb0"))
		if n == 4:
			G.ui.banner("The blight is gone", "Only Cindermaw remains, up on Mount Cinder", Color("ff9a5a"))
		G.add_xp(220)
		G.give_hint()
	G.quest_tick("cleanse", id)
	G.save()
	for i in 12:
		if not G.net.client:
			G.terrain.daub(p, 8 + i * 4, 3, -1.0)
		G.magic.sprout(p, 6 + i * 3, 6)
		await G.wait(.08)


func boss_down(c) -> void:
	var nm_: String = str(c.d.n).split(", ")[0]
	G.ui.shout("%s falls!" % nm_, Color("ffb03a"))
	G.fx.flash(Color(1, .8, .5), .8)
	G.fx.boom(c.mid(), 14, c.d.get("el", "fire"), "light")
	for i in 8:
		G.world.drop(G.world.rare_ing(.9), c.mid())
	for i in (3 if c.kind == "dragon" else 1):
		G.give_hint()
		if not G.sandbox:
			G.world.drop("scroll", c.mid())
	if c.kind == "dragon":
		G.hints["dragon"] = true
	G.quest_tick("boss", c.kind)
	G.save()


# ------------------------------------------------------------ crafting
func craft(rec: Array, pot: bool) -> Dictionary:
	if not G.sandbox:
		for id in rec:
			G.bag[id] = G.bag.get(id, 0) - 1
			if G.bag[id] <= 0:
				G.bag.erase(id)
	for i in rec.size():
		if not G.known.has(rec[i]):
			G.known[rec[i]] = [false, false, false]
		G.known[rec[i]][[0, 1, 2, 0, 2][i]] = true
	G.tally.crafted += 1
	var s: Dictionary = D.brew(rec, pot)
	G.duel.pay(s, pot)
	Sfx.ui("brew", -4)
	if pot:
		var hit := false
		for q in G.potions:
			if q.spell.id == s.id:
				q.n += 2
				hit = true
		if not hit:
			G.potions.push_front({"spell": s, "n": 2})
			G.player.psel = 0
		if not G.found.has(s.id):
			G.found[s.id] = true
			G.add_xp(14 + s.rar * 12)
			G.ui.banner(s.name, "New potion, two bottles. Q to drink", D.RCOL[s.rar])
	else:
		for b in G.book:
			if b.id == s.id:
				var r: int = b.get("rank", 0)
				if r < 5:
					b["rank"] = r + 1
					b.dmg *= (1.0 + .12 * (r + 1)) / (1.0 + .12 * r)
					G.ui.toast("%s: mastery %d" % [b.name, r + 1], D.RCOL[b.rar], "levelup")
				else:
					G.ui.toast("Already mastered", Color("d8c8f0"))
				G.add_xp(8)
				tut_next(3)
				G.save()
				return b
		G.book.push_front(s)
		G.found[s.id] = true
		var put := false
		for i in 8:
			if G.bar[i] == null and not put:
				G.bar[i] = s
				G.player.sel = i
				put = true
		var c: Color = D.RCOL[s.rar]
		G.ui.banner(s.name, "%s spell discovered!" % D.RAR[s.rar] if s.leg == "" else "A legendary spell! " + s.desc, c)
		Sfx.ui("legend" if s.rar >= 4 else "discover", -2)
		G.fx.flash(c, .25 + s.rar * .08)
		G.fx.burst(G.world.kettles.spot(G.player.global_position) + Vector3(0, 1.4, 0), s.el, 40 + s.rar * 15, 7, .35, 1.4)
		G.add_xp(20 + s.rar * 25)
		G.quest_tick("brew", "legend" if s.leg != "" else s.el)
	tut_next(3)
	G.changed.emit()
	G.save()
	return s


# ------------------------------------------------------------ goals
func tut_next(n: int) -> void:
	if G.tut == n - 1:
		G.tut = n
		Sfx.ui("pickup", -6)
		if n == 3:
			kills0 = G.tally.kills
		if n == 4:
			G.give_hint()


func _dir(p: Vector3) -> String:
	var d: Vector3 = p - G.player.global_position
	var a := wrapf(atan2(-d.x, -d.z) - G.player.yaw, -PI, PI)
	var w := "ahead" if absf(a) < .4 else ("behind you" if absf(a) > 2.5 else ("to your left" if a > 0 else "to your right"))
	return "%d m, %s" % [int(Vector2(d.x, d.z).length()), w]


func goal_text() -> String:
	if G.sandbox or G.duel.on:
		return ""
	match G.tut:
		0:
			if G.tally.picked >= 3:
				tut_next(1)
			return "Pick flowers, mushrooms and other odd things (E)  %d/3" % mini(3, G.tally.picked)
		1: return "Left-click to cast your first spell"
		2: return "Go up to a cauldron, press E, and throw three ingredients in"
		3:
			var k: int = G.tally.kills - kills0
			if k >= 3:
				tut_next(4)
			return "Defeat creatures for rarer parts  %d/3" % mini(3, k)
	if G.quests.is_empty() and G.life.ready("moss"):
		return "Elder Moss in Thistledown would like a word"
	if G.quests.is_empty() and not G.seals.has("nocturne"):
		var n: int = saga.count()
		return "Open the Last Door: north, past the Fallen Keep" if n == 4 else "The Last Door: %d of 4 seals broken" % n
	return ""


func offers() -> Array:
	if offer_day != G.day:
		offer_day = G.day
		offer_cache = []
		var ing: String = D.ING.keys().filter(func(i): return D.ING[i][1] <= 2 and D.ING[i][2] != "").pick_random()
		var n := randi_range(3, 5)
		offer_cache.append({"kind": "gather", "what": ing, "need": n, "got": 0, "gold": 18 + n * 6 * (1 + int(D.ING[ing][1])), "text": "Bring in %d %s" % [n, D.ING[ing][0]], "hint": false})
		var k: String = ["gloop", "shroom", "skeleton", "wraith", "imp"].pick_random()
		offer_cache.append({"kind": "slay", "what": k, "need": 6, "got": 0, "gold": 45, "text": "Defeat 6 %ss" % {"gloop": "Gloop", "shroom": "Shroomkin", "skeleton": "Rattlebones", "wraith": "Wraith", "imp": "Cinder Imp"}[k].trim_suffix("s"), "hint": false})
		var e: String = ["fire", "ice", "storm", "water", "wind", "nature", "earth"].pick_random()
		offer_cache.append({"kind": "element", "what": e, "need": 5, "got": 0, "gold": 40, "text": "Finish 5 creatures with %s magic, and hear a rumour" % D.EL[e].n, "hint": true})
	return offer_cache


# ------------------------------------------------------------ using things
func _near_use() -> Array:
	var p: Vector3 = G.player.global_position
	if saga.here("mog") and saga.where("mog").distance_to(p) < 4.2:
		return ["shop", null, "E   Trade with Mogwort"]
	if G.luna.on and G.luna.post.at_buggy(p):
		return ["buggy", null, "E   Drive the buggy"]
	if G.luna.on and G.luna.post.near(p):
		return ["spaceman", null, "E   Talk to " + G.luna.post.NAME]
	if G.duel.on and G.duel.phase == "wilds":
		for i in G.duel.things:
			var z: Dictionary = G.duel.things[i]
			if z.kind == 1 and z.p.distance_to(p) < 3.2:
				return ["prize", i, "E   Open"]
		if G.duel.stand(p):
			return ["shop", null, "E   See what the toad left here for sale"]
	var pot: int = G.world.kettles.near(p, 3.4)
	if pot > 0:
		return ["cauldron", null, "E   Brew" if pot == 2 or G.sandbox else "The fire is out. A fire spell lights it again"]
	var lo: int = saga.at_loon(p)
	if lo >= 0:
		return ["loon", lo, "E   Fly the balloon"]
	var sl = saga.seller(p)
	if sl != null:
		return ["stall", sl, "E   Trade with " + saga.SELLER[sl][0]]
	if saga.at_door(p):
		return ["door", null, saga.door_text()]
	for c in G.world.chests:
		if c.on and c.p.distance_to(p) < 3.0:
			return ["chest", c, "E   Open"]
	var rd: Array = G.world.riddles.near(p)
	if not rd.is_empty():
		return rd
	for s in G.world.shrines:
		if s.global_position.distance_to(p) < 3.8 and G.now - float(s.get_meta("used")) > 240.0:
			return ["shrine", s, "E   Listen to the shrine"]
	var cr = null
	var cd_ := 3.2
	for c in G.creatures:
		if c.dead or c.team == 0 or c.kind == "player" or not c.visible:
			continue
		if c.kind == "horse" and c.team == 2 and c.sc > c.d.s * .85 and c.global_position.distance_to(p) < 3.6 and not G.duel.on:
			return ["ride", c, "E   Ride"]
		var dd: float = c.global_position.distance_to(p)
		if c.cross():      # not in the mood
			continue
		if (c.kind in ["wizard", "local"] or c.team == 2 and c.d.has("catch") and dd < 2.5) and dd < cd_:
			cr = c
			cd_ = dd
	if cr:
		if cr.kind == "local":
			return ["chat", cr, "E   Talk to " + cr.nm]
		return ["talk", cr, "E   Talk to " + cr.nm] if cr.kind == "wizard" else ["catch", cr, "E   Catch " + cr.d.n]
	var w = G.world.pickable(p)
	if w:
		return ["pick", w, "E   Pick " + D.ING[w.id][0]]
	return []


func use_text() -> String:
	if G.ui.open != "":
		return ""
	var u := _near_use()
	return u[2] if u.size() > 0 else ""


func use() -> void:
	if G.player.steed.on():
		G.player.steed.off()
		return
	var u := _near_use()
	if u.is_empty():
		return
	match u[0]:
		"shop", "cauldron": G.ui.show_panel(u[0])
		"stall":
			G.ui.vendor = u[1]
			Sfx.at("voice", saga.where(u[1]), -2, {"joss": .8, "quill": 1.1, "pomme": 1.25, "hush": .6}[u[1]])
			G.ui.show_panel("stall")
		"door": saga.knock()
		"spaceman": G.luna.post.talk()
		"buggy": G.luna.post.drive()
		"ride": G.player.steed.mount(u[1])
		"loon": saga.board(u[1])
		"chest": G.world.open_chest(u[1])
		"prize": G.duel.want(u[1])
		"riddle": G.world.riddles.use(u[1])
		"pick": G.world.pluck(u[1])
		"catch": G.life.catch_it(u[1])
		"talk": G.life.talk(u[1])
		"chat": G.life.crowd.chat(u[1])
		"shrine":
			var s: Node3D = u[1]
			s.set_meta("used", G.now)
			var e: String = D.EL.keys().pick_random()
			G.fx.pillar(s.global_position, 1.6, 20, e, 1.4)
			G.fx.burst(s.global_position + Vector3(0, 2, 0), e, 50, 6, .3, 1.3)
			G.player.buffs[e] = G.now + 60.0
			G.player.heal(200)
			if not G.give_hint():
				G.ui.banner("Shrine of " + D.EL[e].n, D.BUFF[e][1], D.EL[e].mid)
			else:
				G.ui.toast("Blessing: %s for a minute" % D.BUFF[e][0], D.EL[e].mid)


func on_death(duel := false) -> void:
	if G.duel.on:
		G.duel.fell()
		return
	lost_duel = duel
	if not duel:   # a friend does not rob you
		G.gold = int(G.gold * .67)
	await G.wait(3.2 if not duel else 2.2)
	if playing and G.player.dead:
		G.ui.show_panel("death")


## step from one place you know to another
func travel(n: String) -> void:
	if G.duel.on:
		G.ui.toast("No shortcuts in a duel", Color("ffb0a0"), "deny")
		return
	if fight_t > 0 and not G.sandbox:
		G.ui.toast("Not while something is chasing you", Color("ffb0a0"), "deny")
		return
	var c: Vector3 = G.world.spots[n]
	var p := c
	var off := 36.0 if saga.LAIR.values().any(func(z): return z[0] == n) else 5.0   # not into anyone's lap
	for k in 24:
		var q: Vector3 = c + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * (off + k * .8)
		if off > 5.0 and saga.LAIR.keys().any(func(z): return saga.lair(z).distance_to(q) < 32.0):
			continue
		if G.life._clear(q) and G.world.push_out(q, .6).distance_to(q) < .1:
			p = q
			break
	G.ui.close()
	G.fx.puffs(G.player.mid(), 1.2, "arcane", 10, .7, Color("ffe0ff"))
	G.fx.flash(Color(.9, .85, 1), .7)
	Sfx.ui("whoosh_big", -4, 1.2)
	G.player.vel = Vector3.ZERO
	G.player.global_position = G.terrain.at(p) + Vector3(0, .1, 0)
	G.player.yaw = atan2(-(c.x - p.x), -(c.z - p.z))
	await G.wait(.15)
	G.fx.puffs(G.player.mid(), 1.2, "arcane", 10, .7, Color("ffe0ff"))
	G.fx.ring(G.player.global_position, 4, "arcane", .5)


func respawn(here := false) -> void:
	var p = G.player
	p.revive()
	if here:
		p.global_position = G.terrain.surf(p.global_position) + Vector3(0, .2, 0)
	else:
		p.global_position = G.terrain.at(Vector3(1, 0, 6))
	p.ghost_t = 2.0
	G.ui.close()


# ------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	if not playing or G.player == null or G.test or G.shot:
		return
	var o: String = G.ui.open
	if G.ui.chat_key(e):
		get_viewport().set_input_as_handled()
		return
	if G.ui.typing and not e is InputEventMouseMotion:
		return
	if e is InputEventKey and o in ["sandbox", "cauldron"] and get_viewport().gui_get_focus_owner() is LineEdit and e.physical_keycode != KEY_ESCAPE:   # looking for a spell by name
		return
	if e is InputEventMouseButton and e.pressed and o != "":      # a click anywhere else, and you are done writing
		var w := get_viewport().gui_get_focus_owner()
		if w is LineEdit and not w.get_global_rect().has_point(w.get_global_mouse_position()):
			w.release_focus()
	if e is InputEventMouseMotion and o == "" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		G.player.look(e)
	elif e is InputEventMouseButton and e.pressed and o == "" and not G.player.dead:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				else:
					G.player.try_cast(true)
			MOUSE_BUTTON_RIGHT:
				var s_ = G.bar[G.player.sel]
				if s_ == null or s_.leg != "manyme" or not horde.dismiss(G.net.me):
					G.player.melee()
			MOUSE_BUTTON_WHEEL_UP:
				if not legends.reel(1.0): _sel(posmod(G.player.sel - 1, 8))
			MOUSE_BUTTON_WHEEL_DOWN:
				if not legends.reel(-1.0): _sel(posmod(G.player.sel + 1, 8))
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if o in ["death", "duel_end"]:
			return
		if k == KEY_ESCAPE:
			if o != "":
				G.ui.close()
			else:
				G.ui.show_panel("pause")
		elif k == KEY_C and o in ["", "cauldron", "book"]:
			G.ui.toggle("cauldron")
		elif k in [KEY_TAB, KEY_B] and o in ["", "cauldron", "book"]:
			G.ui.toggle("book")
			get_viewport().set_input_as_handled()
		elif k in [KEY_M, KEY_J] and o in ["", "map"]:
			G.ui.toggle("map")
		elif k == KEY_X and G.sandbox and o in ["", "sandbox"]:
			G.ui.toggle("sandbox")
		elif k == KEY_SPACE and o != "" and G.ui.walks() and not G.player.dead:
			G.player.jump()
		elif o != "" or G.player.dead:
			return
		elif k >= KEY_1 and k <= KEY_8:
			_sel(k - KEY_1)
		else:
			match k:
				KEY_SPACE: G.player.jump()
				KEY_Q:
					if not G.player.has_state("gear"): G.player.drink()
				KEY_R: G.player.unmake()
				KEY_Z:
					if G.potions.size() > 0:
						G.player.psel = posmod(G.player.psel + 1, G.potions.size())
						G.ui.toast(G.potions[G.player.psel].spell.name, Color("ffe07a"))
				KEY_E: use()
				KEY_K: G.world.kettles.set_down()
				KEY_F: G.player.kin.use(0)
				KEY_V: G.player.kin.use(1)
				KEY_G: G.player.kin.use(2)
				KEY_H: G.ui.hud.visible = not G.ui.hud.visible
				KEY_N:
					if G.sandbox: G.ui.sb_random()
				KEY_BRACKETRIGHT:
					if G.sandbox: G.ui.sb_step(1)
				KEY_BRACKETLEFT:
					if G.sandbox: G.ui.sb_step(-1)


func _sel(i: int) -> void:
	G.player.sel = i
	Sfx.ui("hover", -14)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and playing:
		G.save()


# ------------------------------------------------------------ time
func stopped() -> bool:
	return G.player != null and G.player.t < stop_until


## held: this player was caught in it
func stop_time(sec: float, held: bool) -> void:
	stop_until = G.player.t + sec + (1.5 if held else 0.0)   # (whoever stopped it says when it is over)
	stop_held = held
	stop_tick = int(sec)
	owed.clear()
	for b in ["Nature", "Music"]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(b), true)


## and time starts to move again: everything that was struck finds out
func start_time() -> void:
	var was := stop_until > 0
	if was and not stop_held:
		G.net.tell("saga", ["go"])
	stop_until = -1.0
	stop_held = false
	if was:
		G.ts = 1.0   # at once: what is about to land has to count
	G.fx.grey_goal = 0.0
	for b in ["Nature", "Music"]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(b), false)
	if not was or not playing:
		owed.clear()
		return
	Sfx.ui("time", 3, 1.3)
	G.fx.ripple = .01
	var l := owed
	owed = []
	for i in l.size():
		var q: Array = l[i]
		if is_instance_valid(q[0]) and not q[0].dead:
			G.magic.strike(q[0], q[1], q[2], q[3], i % 3 != 0)
		if i % 5 == 4:
			await G.wait(.04)


func is_night() -> bool:
	return G.day_t < .23 or G.day_t > .78


func _process(dt: float) -> void:
	if G.player == null:
		return
	# time stop, hit-stop and slow motion
	var goal := slow
	if G.player.t < stop_until:
		goal = .015
	elif stop_until > 0:
		start_time()
	if stopped() and int(stop_until - G.player.t) != stop_tick:   # tick, tick, tick
		stop_tick = int(stop_until - G.player.t)
		Sfx.ui("click", 2, .55 if stop_tick % 2 == 0 else .7)
	if G.net.live and goal > .1:   # a friend is not slowed down with you
		goal = 1.0
	if G.fx.hitstop > 0 and not G.net.live:
		goal = minf(goal, .06)
	var paused: bool = playing and G.ui.open in ["pause", "shop", "style", "stall", "ending", "duel", "cards"] and not G.test and not G.net.live
	G.ts = 0.0001 if paused else goal
	var d := dt * G.ts
	G.now += d
	RenderingServer.global_shader_parameter_set("fx_time", fmod(G.now, 3600.0))
	G.day_t += d / DAY
	if G.day_t >= 1.0:
		G.day_t -= 1.0
	if playing and G.day_t > .25 and G.day_t - d / DAY <= .25 and not G.net.client:
		G.day += 1
		G.net.tell("day", [G.day])
		dawn()
	_light()
	G.fields = G.fields.filter(func(f): return f.until > G.now)
	if photo and not playing and not G.shot:
		title_t += dt
		var a := sin(title_t * .05) * .5 + .75
		var c := Vector3(-34, 0, -34)
		var p := c + Vector3(cos(a) * 25, 0, sin(a) * 25)
		p.y = G.terrain.h(p.x, p.z) + 3.0
		var cam: Camera3D = G.player.cam
		cam.global_position = p
		cam.look_at(G.terrain.at(c) + Vector3(0, 6.5, 0) + (p - c).cross(Vector3.UP).normalized() * 7.0)
		cam.fov = 58
		foot = p + (c - p).normalized() * 12.0
		RenderingServer.global_shader_parameter_set("player_pos", foot)
	var eye: Vector3 = G.player.cam.global_position
	RenderingServer.global_shader_parameter_set("cam_pos", eye)
	G.terrain.roam(G.luna.ground_eye(eye))
	if not G.luna.hid:
		_turf()
	sea.position = Vector3(snappedf(eye.x, 32.0), 0, snappedf(eye.z, 32.0))
	slow_t -= dt
	if slow_t <= 0:
		slow_t = .25
		if not G.luna.hid:
			G.terrain.lod(G.player.cam.global_position)
		var c = (G.player.cam.global_position / 64.0).round() * 64.0
		for n in get_tree().get_nodes_in_group("wide"):      # what is strewn about wherever you happen to be
			n.custom_aabb = AABB(c - Vector3(960, 500, 960), Vector3(1920, 1000, 1920))
		if playing:
			_slow()
	if playing and G.player.dead:      # (the towns stand still meanwhile, but this they notice)
		G.life.crowd.even()
	if playing and not paused and not G.player.dead:
		_director(d)
		save_t -= dt
		if save_t < 0:
			save_t = 30
			G.save()


func dawn() -> void:
	G.world.new_day()
	G.ui.banner("Day %d" % G.day, "Mogwort has fresh stock and new bounties", Color("ffe0a0"))
	G.save()


func _slow() -> void:
	var p: Vector3 = G.player.global_position
	if G.luna.on or G.luna.space > .55:      # nothing sings out here
		fight_t -= .25
		Sfx.play_music("music_night")
		Sfx.nature({})
		return
	var b: String = BN[G.terrain.biome_at(p.x, p.z)]
	if b != biome_name:
		biome_name = b
		if G.tut > 2 and not G.sandbox:
			G.ui.toast(b, Color("ffe9c0"))
	var fight := false
	for c in G.creatures:
		if c.team == 0 and (c.tgt != null or G.net.client and c.visible and not c.has("poly")) and c.global_position.distance_to(p) < 26:
			fight = true
	if G.net.at_war():
		for i in G.net.pals:
			if G.net.pals[i].node.global_position.distance_to(p) < 70:
				fight = true
	fight_t = 6.0 if fight else fight_t - .25
	var town: bool = p.distance_to(G.world.spots["village"]) < (75.0 if Sfx.cur == "music_village" else 48.0)
	for n in ["capital", "harbour", "amberfield", "mossbeck", "frosthollow", "oasis", "highward", "ward_n1", "ward_e1", "ward_w1", "ward_n2", "ward_e2", "ward_s2", "ward_w2", "ward_n3", "ward_e3", "ward_s3", "ward_w3"]:
		if p.distance_to(G.world.spots[n]) < (105.0 if n == "capital" else 190.0 if n == "highward" else 70.0 if n.begins_with("ward") else 42.0):
			town = true
	Sfx.play_music("music_fight" if fight_t > 0 else ("music_night" if is_night() else ("music_village" if town else "music_day")))
	# the place itself: birds, crickets, surf or wind, whichever is nearest
	var id: String = G.terrain.biome_at(p.x, p.z)
	var wet := 0
	for i in 8:
		var q := p + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * 24.0
		if G.terrain.pond(q.x, q.z) > G.terrain.h(q.x, q.z) + .3:
			wet += 1
	var shore := clampf(wet / 3.0, 0, 1) * clampf(1.0 - (p.y - 6.0) / 25.0, 0, 1)
	var high := clampf((p.y - 70.0) / 50.0, 0, 1)
	var nk: float = sky.night_k if sky else 0.0
	if is_night():
		nk = 1.0
	if id in ["peaks", "volcano"]:   # nothing sings up here, day or night
		nk = 0.0
	var life := (1.0 - high * .8) * (1.0 - shore * .55)
	var goal := {"amb_shore": shore * .8, "amb_night": life * nk * (.55 if id in ["canyon", "desert"] else .9)}
	goal[BED[id]] = life * (1.0 - nk)
	goal["amb_wind"] = maxf(goal.get("amb_wind", 0.0), high * .6)
	var w: Dictionary = sky.wx.v
	var hid := .35 if sky.wx.roof > .5 or p.y < G.terrain.h(p.x, p.z) - 1.5 else 1.0      # indoors it is far away
	for q in goal:
		goal[q] *= 1.0 - clampf(maxf(w.rain, maxf(w.bank, w.sand)) * 1.1, 0, .85)
	goal["amb_rain"] = clampf(w.rain * 1.1, 0, 1) * hid
	goal["amb_gale"] = clampf((w.wind - 1.35) * .5, 0, 1) * hid
	goal["amb_sand"] = clampf(maxf(w.sand - .2, 0.0) * 1.2, 0, 1) * hid
	Sfx.nature(goal)

func _light() -> void:
	if G.luna != null and G.luna.on:      # no air, no weather, one hard light
		RenderingServer.global_shader_parameter_set("sun_vec", G.luna.LIGHT)
		RenderingServer.global_shader_parameter_set("night", .45)
		RenderingServer.global_shader_parameter_set("weather", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("in_cloud", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("haze", Vector4(.02, .02, .05, 0))
		RenderingServer.global_shader_parameter_set("wind_amt", .15)
		sun.look_at_from_position(G.luna.LIGHT * 10, Vector3.ZERO)
		sun.light_color = Color(1.0, .9836, .9456)
		sun.light_energy = 1.22
		sun.shadow_opacity = 1.0
		env.adjustment_saturation = 1.10
		env.adjustment_brightness = 1.0
		env.fog_density = 0.0
		sky_m.set_shader_parameter("eclipse", G.fx.mood_a)
		return
	var a := (G.day_t - .25) * TAU
	var nk: float = smoothstep(0.0, 1.0, sky.night_k)
	var el := lerpf(sin(a), minf(sin(a), -.75), nk)
	var sv := Vector3(cos(a) * .9, el * .85 + .06, .52).normalized()
	var night := smoothstep(.06, -.16, el)
	RenderingServer.global_shader_parameter_set("sun_vec", sv)
	sun_v = sv
	RenderingServer.global_shader_parameter_set("night", night)
	sky.shine = night
	var day_e := smoothstep(-.02, .22, el)
	var mv: Vector3 = sky.moon_pos()
	var use_sun := el > -.04
	var v := sv if use_sun else mv
	v.y = maxf(v.y, .20)
	sun.look_at_from_position(v.normalized() * 10, Vector3.ZERO)
	var mc: Color = G.fx.mood_c
	var ma: float = G.fx.mood_a
	if use_sun:
		sun.light_color = Color(1.0, .60, .34).lerp(Color(1.0, .93, .78), smoothstep(.05, .5, el))
		sun.light_energy = 1.18 * day_e
	else:
		sun.light_color = Color(.50, .62, 1.0)
		sun.light_energy = .42 * smoothstep(-.04, -.2, el) * (1.0 - sky.gloom * .4)
		sun.light_color = sun.light_color.lerp(Color(1.0, .56, .22), clampf(sky.glare, 0, 1))
		sun.light_energy += sky.glare * 1.7
	sun.light_energy *= 1.0 - ma * .55
	var dusk := smoothstep(.45, .05, absf(sv.y))
	var fog: Color = sky.fog_c.lerp(Color(.10, .11, .30), night).lerp(Color(1.0, .55, .34), dusk * .6 * (1 - night))
	var w = sky.wx
	var th: float = w.tint_k
	fog = fog.lerp(w.tint.lerp(Color(w.tint.r * .20, w.tint.g * .22, w.tint.b * .34), night), th)
	fog = fog.lerp(Color(.80, .86, 1.0), w.flash * .5)
	sun.light_energy *= 1.0 - w.v.dark
	if G.luna.red > .01:
		var hk: float = smoothstep(.1, .9, G.luna.heat) if G.luna.fell != null else smoothstep(0.0, .8, G.luna.red) * .85      # (and then by what is left of it)
		var md: Vector3 = ((G.luna.fell if G.luna.fell != null else G.luna.fell_p + Vector3(0, 140, 0)) - G.player.cam.global_position).normalized()
		v = v.normalized().slerp(Vector3(md.x, maxf(md.y, .25), md.z).normalized(), hk)
		sun.look_at_from_position(v * 10, Vector3.ZERO)
		sun.light_color = sun.light_color.lerp(Color(1.0, .40, .13), hk)
		sun.light_energy = lerpf(sun.light_energy, 1.25, hk)
	sun.shadow_opacity = 1.0 - .72 * maxf(w.v.cover, w.v.veil)
	env.adjustment_saturation = 1.10 - .30 * w.v.dark
	env.adjustment_brightness = 1.0 - .13 * w.v.dark * (1.0 - night * .6) + w.flash * .10
	env.fog_light_color = fog.lerp(mc * .8, ma * .8)
	var hz: Color = env.fog_light_color.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("haze", Vector4(hz.r, hz.g, hz.b, w.v.add))
	env.fog_light_energy = 1.0
	env.fog_density = 0.0 if G.luna.space > .6 else (1.0 - G.luna.space / .6) * sky.fog_d * lerpf(1.0, 1.5, maxf(night, dusk * .6)) + ma * .0012 + w.v.add
	sky_m.set_shader_parameter("eclipse", ma)
	for l in get_tree().get_nodes_in_group("lamps"):
		l.light_energy = 2.6 * smoothstep(.15, .6, maxf(night, dusk * .7))
	RenderingServer.global_shader_parameter_set("wind_amt", w.v.wind + ma * 1.2)
