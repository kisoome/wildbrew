extends Node3D
## Clouds you can fly through, weather that belongs to each land, and spells that rearrange the heavens.
const CELLS := preload("res://scripts/cells.gd")
const TILE := 7600.0     # the same clouds again after so many metres
const PER := 640.0       # and so long, from the first wisp to the last
const AIR := {  # fog colour, fog thickness, what drifts in the air
	"meadow": [Color(.70, .83, .96), .00022, "seeds"], "forest": [Color(.62, .80, .78), .00036, "seeds"], "peaks": [Color(.84, .91, 1.0), .00040, "snow"], "volcano": [Color(.50, .34, .33), .00075, "embers"], "canyon": [Color(.96, .80, .68), .00026, "sand"],
	"lake": [Color(.70, .87, .98), .00022, "seeds"], "swamp": [Color(.50, .64, .54), .0016, "spores"], "autumn": [Color(.98, .84, .68), .00028, "leaves"], "desert": [Color(.98, .85, .66), .00038, "sand"], "jungle": [Color(.62, .84, .74), .00060, "spores"]}
var mats := []
var mms := []
var puffs := []          # [where, half its size, when its turn is, its time]: to know whether one is in it
var dens := .62
var soak := -1.0
var fog_c := Color(.7, .83, .96)
var fog_d := .001
var night_k := 0.0       # 0..1 forced night
var night_goal := 0.0
var night_until := -1.0
var clear_k := 0.0       # 0..1 clouds swept away
var clear_goal := 0.0
var moon_gone := 0.0
var moon_dead := false   # somebody shot it
var shine := 0.0         # how much of the moon there is to see: none by day
var glare := 0.0         # its end lights up the country
var gloom := 0.0         # and nights without it are darker
var mt := 0.0            # seconds since it was hit. Unmaking runs it backwards
var back_v := 1.0
var pace := 1.0         # how fast it goes: slower when there is somebody on it
var wreck: Node3D
var plates: Mesh
var hole := 0.0          # how far the clouds have been pushed aside, as an angle
var hole_most := 9.0
var warm_t := 0          # the card sees all of it once, very small, so that nothing stutters later
var air := {}
var storm := 0.0         # 0..1: weather to stay indoors for
var wx                   # weather.gd
var cur := ""


func setup() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for v in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = G.mesh("cloud_%d" % v).duplicate()
		var m: ShaderMaterial = CELLS.lined({"tile": TILE, "fray": 14.0}, mm.mesh.get_aabb())
		for i in mm.mesh.get_surface_count():
			mm.mesh.surface_set_material(i, m)
		mats.append(m)
		var n := 46
		mm.instance_count = n
		var box: AABB = mm.mesh.get_aabb()
		var unit := 1.0 / maxf(box.size.x, box.size.z)
		var tm := mm.mesh.generate_triangle_mesh()
		for i in n:
			var w := rng.randf_range(130, 330) * (1.3 if v == 0 else 1.0)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, w * rng.randf_range(.8, 1.15), w) * unit)
			var at := Vector3(rng.randf_range(-.5, .5) * TILE, rng.randf_range(300, 470), rng.randf_range(-.5, .5) * TILE)
			var turn := (i + rng.randf()) / n
			var hour := rng.randf()
			mm.set_instance_transform(i, Transform3D(b, at))
			mm.set_instance_custom_data(i, Color(turn, hour, 0, 0))
			puffs.append([at, Transform3D(b, Vector3.ZERO).affine_inverse(), box, turn, hour, tm, b])
		var q := MultiMeshInstance3D.new()
		q.multimesh = mm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.custom_aabb = AABB(Vector3(-2600, 150, -2600), Vector3(5200, 500, 5200))
		add_child(q)
		mms.append(q)
	plates = _plates()
	wx = load("res://scripts/weather.gd").new()
	add_child(wx)
	wx.setup()
	mats.append(wx.cells.mat)
	for m in mats.duplicate():      # and what is inside them
		mats.append(m.next_pass)
	_drift("snow", 260, 6.0, 0, Color(1, 1, 1), .055, Vector3(1.2, -2.2, .5), .5)
	_drift("leaves", 60, 8.0, 2, Color(1.0, .52, .14), .17, Vector3(1.6, -.9, .8), .8)
	_drift("embers", 110, 4.0, 0, Color(1.6, .62, .14), .06, Vector3(.4, 1.8, .2), 1.0)
	_drift("sand", 90, 3.5, 2, Color(1.0, .88, .62), .12, Vector3(6.5, .15, 2.6), 1.2)
	_drift("spores", 80, 8.0, 0, Color(.85, 1.2, .55), .045, Vector3(.2, .25, .1), .5)
	_drift("seeds", 34, 9.0, 0, Color(1.0, 1.0, .92), .035, Vector3(.9, .10, .4), .4)


func _drift(k: String, n: int, life: float, shape: int, col: Color, size: float, wind: Vector3, wob: float) -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(24, 9, 24)
	m.gravity = Vector3.ZERO
	m.direction = wind.normalized()
	m.spread = 12.0
	m.initial_velocity_min = wind.length() * .7
	m.initial_velocity_max = wind.length() * 1.25
	m.turbulence_enabled = true
	m.turbulence_noise_strength = wob
	m.turbulence_noise_scale = 3.0
	m.turbulence_influence_min = .05
	m.turbulence_influence_max = .16
	m.angle_max = 360
	m.angular_velocity_min = -120
	m.angular_velocity_max = 120
	m.scale_min = size * .6
	m.scale_max = size * 1.4
	m.scale_curve = G.fx._curve([0, 0, .12, 1, .85, 1, 1, 0])
	m.color = col
	var g := GPUParticles3D.new()
	g.process_material = m
	g.draw_pass_1 = G.fx.quad(shape, true, 1.0)
	g.amount = n
	g.lifetime = life
	g.preprocess = life
	g.emitting = false
	g.visibility_aabb = AABB(Vector3(-45, -25, -45), Vector3(90, 50, 90))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	air[k] = g


## sweep the clouds away and pull the night over, for a while
func starry(t: float) -> void:
	night_goal = 1.0
	clear_goal = 1.0
	night_until = G.now + t


## only the clouds: somebody hit the sky very hard
func part(t: float) -> void:
	clear_goal = 1.0
	clear_k = maxf(clear_k, .6)
	night_until = G.now + t


func moon_pos() -> Vector3:
	if G.luna == null:
		return Vector3(0, .8, -.6)
	if not G.luna.on:
		return (G.luna.centre() - G.player.cam.global_position).normalized()
	return G.luna.dir()


## how much nearer it is than it usually is
func _larger() -> float:
	return clampf(G.luna.DIST / maxf(200.0, G.player.cam.global_position.distance_to(G.luna.centre())), 1.0, 9.0) if G.luna != null and not G.luna.on else 1.0


func reset() -> void:
	night_goal = 0.0; clear_goal = 0.0; night_k = 0.0; clear_k = 0.0; moon_gone = 0.0; night_until = -1.0
	if wx:
		wx.reset()
	moon_dead = false; mt = 0.0; glare = 0.0; hole = 0.0
	if G.luna:
		G.luna.let_go()
	if wreck:
		wreck.queue_free()
		wreck = null


func _process(dt: float) -> void:
	if G.player == null:
		return
	var d: float = dt * G.ts
	if night_until > 0 and G.now > night_until:
		night_until = -1.0
		night_goal = 0.0
		clear_goal = 0.0
	night_k = move_toward(night_k, night_goal, d * (.9 if night_goal > night_k else .3))
	clear_k = move_toward(clear_k, clear_goal, d * (.8 if clear_goal > clear_k else .22))
	for m in mats:
		m.set_shader_parameter("gone", clear_k)
	G.main.sky_m.set_shader_parameter("clear", clear_k)
	G.main.sky_m.set_shader_parameter("moon_gone", moon_gone)
	_parting(d)
	for q in mms:
		q.visible = clear_k < .98 and not G.luna.hid
		q.position.x = fmod(wx.clock() * 1.6, TILE)
		var eye: Vector3 = G.player.cam.global_position
		q.custom_aabb = AABB(Vector3(eye.x - q.position.x - TILE * .52, 150, eye.z - TILE * .52), Vector3(TILE * 1.04, 600, TILE * 1.04))
	var many: float = {"clear": .62, "cloud": 1.0, "mist": .5}.get(wx.kind, .3)
	dens = many if wx.fresh else move_toward(dens, many, d * .02)
	for i in [0, 1, 2, 3, 5, 6, 7, 8]:
		mats[i].set_shader_parameter("dens", dens)
		mats[i].set_shader_parameter("sky_t", fposmod(wx.clock() / PER, 1.0))
	_soaked(G.player.cam.global_position)
	_breaking(d)
	if G.luna.hid:      # no weather out here
		return
	var c: Vector3 = G.player.cam.global_position
	var b: String = G.terrain.biome_at(c.x, c.z)
	var a: Array = AIR[b]
	var k := minf(1.0, dt * .5)
	fog_c = fog_c.lerp(a[0], k)
	fog_d = lerpf(fog_d, a[1] * clampf(1.4 - (c.y - 60.0) / 160.0, .25, 1.0), k)
	var want: String = a[2]
	if b in ["meadow", "lake", "forest"] and G.main.is_night():
		want = "spores"  # fireflies, near enough
	if want != cur:
		if cur != "":
			air[cur].emitting = false
		cur = want
		air[cur].emitting = true
	wx.tick(dt)
	air[cur].emitting = wx.v.rain < .2 and wx.v.sand < .5 and wx.v.snow < .7
	if cur == "sand" and wx.v.sand < .05 or cur == "snow" and wx.v.snow < .05:      # on a clear day nothing comes down
		air[cur].emitting = false
	air[cur].global_position = c + G.player.vel * .7


## how deep in one of the white ones the eye is. The same sums as in cloud.gdshader
func _soaked(eye: Vector3) -> void:
	soak = -1.0
	if eye.y < 200.0 or eye.y > 900.0 or clear_k > .5:
		return
	var off: float = mms[0].position.x
	var now_ := wx.clock() / PER as float
	for q in puffs:
		var o: Vector3 = q[0]
		var x := wrapf(eye.x - o.x - off, -TILE * .5, TILE * .5)
		if absf(x) > 300.0:
			continue
		var z := wrapf(eye.z - o.z, -TILE * .5, TILE * .5)
		if absf(z) > 300.0:
			continue
		var life := fposmod(now_ + q[4], 1.0)
		var form := smoothstep(0.0, .14, life) * smoothstep(1.0, .84, life) * smoothstep(q[3], q[3] + .25, dens * 1.25)
		if wx.fronts.open_t >= 0 and Vector2(eye.x - wx.fronts.open_at.x, eye.z - wx.fronts.open_at.z).length() < wx.fronts.open_r:
			form = 0.0
		var l: Vector3 = q[1] * Vector3(x, eye.y - o.y, z)
		if form > .5 and q[2].has_point(l):
			soak = maxf(soak, CELLS.deep(q[5], Transform3D(q[6], Vector3.ZERO), l))


# ------------------------------------------------------------ the end of the moon
const FAR := 620.0
const SIZE := 47.0
const BURST := 2.4       # the same number as in moon_break.gdshader

## is it up there to be shot at?
func moon_up() -> bool:
	return not moon_dead and mt <= 0 and moon_gone < .5 and not G.luna.on and (wx.v.cover < .7 and G.luna.dir().y > .02 or G.luna.fell != null)


## as long as there is something for a beam to stop at
func moon_there() -> bool:
	return moon_up() or moon_dead and mt < BURST + .15


## d: which way the shot went, so that it cracks from where it was hit
func smash(d: Vector3, busy := false, at_ = null) -> void:
	if moon_dead or moon_gone > .5 and mt <= 0:
		return
	moon_dead = true
	moon_gone = 1.0
	pace = .42 if busy else 1.0
	mt = maxf(mt, .001)
	G.luna.struck(d, at_)
	if wreck == null:
		_wreck()
	var m := moon_pos()
	var o := (d.normalized() - m * d.normalized().dot(m)) / (SIZE / FAR)
	o = o.limit_length(.8)
	wreck.get_child(0).material_override.set_shader_parameter("hit", (o - m * sqrt(1.0 - o.length_squared())).normalized())
	hole_most = 9.0
	if night_until > 0:
		night_until = maxf(night_until, G.now + 12.0)
	Sfx.ui("boom_l", -2, .7)
	Sfx.ui("rubble", 2, .45)


## it was shot before you came
func lost(yes: bool) -> void:
	if yes and not moon_dead:
		moon_dead = true
		moon_gone = 1.0
		mt = BURST + 60.0
		_wreck()


## Unmake the Hour: every piece flies home again
func moon_back() -> void:
	if not moon_dead:
		return
	moon_dead = false
	G.terrain.whole_moon()
	mt = minf(mt, BURST + 5.0)
	back_v = mt / 3.4
	hole_most = hole
	Sfx.ui("time", 2, .7)


func _wreck() -> void:
	wreck = Node3D.new()
	wreck.scale = Vector3.ONE * SIZE
	add_child(wreck)
	var L = G.main.legends
	var q := MeshInstance3D.new()
	q.mesh = plates
	q.material_override = G.shader_mat("moon_break", {})
	q.custom_aabb = AABB(Vector3.ONE * -7, Vector3.ONE * 14)
	wreck.add_child(q)
	var l := [q, L._ball(L._plain(Color(1.7, 1.15, .38)), Vector3.ZERO, wreck), L._glow(Color(1, .42, .10), 1.0, 2.2, wreck), L._glow(Color(1, .80, .45), 1.0, 3.2, wreck)]
	for i in 8:
		var cols := [Color(1, .95, .62), Color(1, .42, .07), Color(.20, .10, .12)]
		l.append(L._ball(G.shader_mat("crust_far", {"hot": cols[0], "mid": cols[1], "dark": cols[2], "seed": i * 1.7, "heat": 1.0}), Vector3.ZERO, wreck))
	if L.quad_m == null:
		L.quad_m = QuadMesh.new()
		L.quad_m.size = Vector2(2, 2)
	for i in 2:
		l.append(G.fx.mi(L.quad_m, G.shader_mat("hoop", {"col": [Color(1, .72, .36), Color(.75, .80, 1)][i], "wide": [.16, .34][i]}), Vector3.ZERO, wreck))
	for m in l:
		m.extra_cull_margin = 600
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wreck.set_meta("l", l)


func _breaking(d: float) -> void:
	gloom = move_toward(gloom, 1.0 if moon_dead and mt > BURST else 0.0, d * .3)
	if mt <= 0:
		if warm_t < 60 and G.main.legends:
			if wreck == null:
				_wreck()
				for o in 2:      # and the fire round a falling one
					var s = G.main.legends._ball(G.shader_mat("doomshell", {"heat": 1.0, "inside": float(o)}), Vector3.ZERO, wreck)
					s.extra_cull_margin = 600
					wreck.get_meta("l").append(s)
			warm_t += 1
			var cam: Camera3D = G.player.cam
			wreck.scale = Vector3.ONE * .002
			wreck.global_position = cam.global_position - cam.global_basis.z * 2.0
			for q in wreck.get_meta("l"):
				q.visible = true
			if warm_t == 60:
				wreck.queue_free()
				wreck = null
		return
	if warm_t < 60:
		warm_t = 60
		wreck.scale = Vector3.ONE * SIZE
	var was := mt
	mt += d * (pace if mt < BURST else 1.0) if moon_dead else -d * back_v
	if mt <= 0:   # whole again
		mt = 0.0
		glare = 0.0
		moon_gone = 0.0
		wreck.queue_free()
		wreck = null
		G.fx.flash(Color(.85, .9, 1), .25)
		return
	wreck.global_position = G.player.cam.global_position + moon_pos() * FAR
	wreck.visible = (mt < BURST + 12.0 or shine > .02) and not G.luna.on
	wreck.scale = Vector3.ONE * SIZE * _larger()
	_pose()
	if moon_dead:
		if mt < BURST:
			G.fx.shake(.05 + .12 * mt / BURST)
			if int(was * 2.5) != int(mt * 2.5):
				Sfx.ui("rubble", -2 + mt * 2, .5 + mt * .12)
		if was < BURST and mt >= BURST:
			G.luna.burst_()
			G.fx.flash(Color(1, .88, .62), .75)
			if shine > .3:
				G.main.legends._ink(wreck.global_position, [[1, Color(1, .97, .88), Color(.12, .02, .02), .08], [2, Color(.10, .02, .03), Color(1, .55, .15), .07]])
			G.fx.shake(.9)
			Sfx.ui("nuke", 4, .8)
			Sfx.ui("boom_l", 4, .5)
			G.ui.banner("There goes the moon", "No more Moonfall until somebody unmakes the hour", Color("ffc890"))


## the clouds make way: a hole as wide as the wave, then the blast sweeps them back like a shock front
func _parting(d: float) -> void:
	var b := mt - BURST
	var want := 0.0
	var ring := Vector2.ZERO
	if mt > 0:
		want = .19 * (1.0 - exp(-mt * 4.0))
		ring = Vector2(.08 + .75 * (1.0 - exp(-mt * 1.2)), .55 * exp(-mt * 1.9))
		if b > 0:
			want += .80 * (1.0 - exp(-b * 1.7))
			want *= 1.0 - smoothstep(14.0, 45.0, b)
			ring = Vector2(.10 + 1.7 * (1.0 - exp(-b * .95)), 1.5 * exp(-b * 1.25))
	hole = lerpf(hole, minf(want, hole_most), 1.0 - exp(-d * 10.0))
	if hole < .002:
		hole = 0.0
	for m in mats + [G.main.sky_m]:
		m.set_shader_parameter("punch", moon_pos())
		m.set_shader_parameter("punch_r", hole)
	G.main.sky_m.set_shader_parameter("ring", ring)


## everything about it at one moment
func _pose() -> void:
	var l: Array = wreck.get_meta("l")
	var b := mt - BURST
	l[0].material_override.set_shader_parameter("mt", mt)
	# what glows in the cracks
	l[1].visible = b < .25
	l[1].scale = Vector3.ONE * (.90 + .05 * smoothstep(1.2, BURST, mt))
	var sw := smoothstep(0.0, BURST, mt)
	var gone := exp(-maxf(b, 0.0) * .9)
	l[2].scale = Vector3.ONE * (1.25 + sw * .9 + (0.0 if b < 0 else 5.2 * (1.0 - exp(-b * 2.2))))
	l[2].material_override.set_shader_parameter("amt", (.5 * sw if b < 0 else 1.25 * gone))
	l[3].scale = Vector3.ONE * (.4 + sw * .8 + (0.0 if b < 0 else 2.6 * (1.0 - exp(-b * 6.0))))
	l[3].material_override.set_shader_parameter("amt", (.6 * sw * sw if b < 0 else 1.8 * exp(-b * 1.7)))
	glare = (.35 * sw * sw if b < 0 else 1.6 * exp(-b * .8)) * clampf(shine * 2.0, 0, 1)
	for i in 8:
		var q: MeshInstance3D = l[4 + i]
		var life := 3.3 if i == 0 else 2.5 + fmod(i * .37, .9)
		var t := b - (0.0 if i == 0 else .03 + .03 * (i % 3))
		q.visible = t > 0 and t < life
		if not q.visible:
			continue
		var u := t / life
		var a := i * 2.399
		var y := 1.0 - i / 4.0
		var way := Vector3.ZERO if i == 0 else Vector3(cos(a) * sqrt(maxf(0, 1 - y * y)), y, sin(a) * sqrt(maxf(0, 1 - y * y)))
		q.scale = Vector3.ONE * (1.25 if i == 0 else .72 + fmod(i * .29, .3)) * (.3 + .7 * (1.0 - pow(1.0 - minf(1.0, u / .3), 3.0))) * (1.0 + .16 * u)
		q.position = way * (.35 + 1.55 * (1.0 - pow(1.0 - u, 2.2)))
		q.rotation = Vector3(i, i * 2.0, 0) + Vector3(.1, .14, .06) * t
		q.material_override.set_shader_parameter("heat", clampf(1.0 - (u - .05) / .5, 0, 1))
		q.material_override.set_shader_parameter("gone", smoothstep(.45, 1.0, u))
	for i in 2:
		var q: MeshInstance3D = l[12 + i]
		var u := clampf((b - i * .12) / [2.4, 1.8][i], 0, 1)
		q.visible = u > 0 and u < 1
		var n: Vector3 = [Vector3(.35, .86, .36), Vector3(-.2, .35, .9)][i]
		q.transform = Transform3D(Basis.looking_at(n.normalized(), Vector3.UP) * Basis.from_scale(Vector3.ONE * lerpf(.9, [6.0, 4.2][i], 1.0 - pow(1.0 - u, 3.0))), Vector3.ZERO)
		q.material_override.set_shader_parameter("amt", (1.0 - u) * (1.0 - u) * 1.8)


## the moon cut into plates that fit together: every place on it belongs to the nearest of a few dozen points
func _plates() -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var at: Array[Vector3] = []
	while at.size() < 64:
		var best := Vector3.ZERO
		var far := -1.0
		for k in 3:
			var p := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var near := 9.0
			for q in at:
				near = minf(near, p.distance_to(q))
			if near > far:
				far = near
				best = p
		at.append(best)
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var X := PackedFloat32Array()
	for s in at:
		var u := s.cross(Vector3.UP if absf(s.y) < .9 else Vector3.RIGHT).normalized()
		var v := s.cross(u)
		var poly := [s + u + v, s - u + v, s - u - v, s + u - v]
		for t in at:
			if t == s or s.dot(t) < .1:
				continue
			var m: Vector3 = s - t
			var o := []
			for i in poly.size():
				var a: Vector3 = poly[i]
				var b: Vector3 = poly[(i + 1) % poly.size()]
				var da := a.dot(m)
				var db := b.dot(m)
				if da >= 0:
					o.append(a)
				if (da >= 0) != (db >= 0):
					o.append(a.lerp(b, da / (da - db)))
			poly = o
		if poly.size() < 3:
			continue
		var mid := Vector3.ZERO
		for p in poly:
			mid += p.normalized()
		mid = mid.normalized()
		var rim := []
		var wide := 0.0
		for i in poly.size():
			for k in 4:
				var p: Vector3 = poly[i].lerp(poly[(i + 1) % poly.size()], k / 4.0).normalized()
				rim.append(p)
				wide = maxf(wide, p.distance_to(mid))
		if (rim[1] - rim[0]).cross(mid - rim[0]).dot(mid) > 0:
			rim.reverse()
		var id := rng.randf()
		var deep := rng.randf_range(.58, .78)
		var n := rim.size()
		var tri := func(l: Array, nn: Array, e: Array, top: float) -> void:
			for i in 3:
				V.append(l[i]); N.append(nn[i]); C.append(Color(top, clampf(wide * 1.3, 0, 1), 0)); U.append(Vector2(e[i], 0))
				X.append_array([mid.x, mid.y, mid.z, id])
		for i in n:
			var a: Vector3 = rim[i]
			var b: Vector3 = rim[(i + 1) % n]
			var rings := [0.0, .4, .75, 1.0]
			for k in 3:
				var a0 := mid.lerp(a, rings[k]).normalized()
				var b0 := mid.lerp(b, rings[k]).normalized()
				var a1 := mid.lerp(a, rings[k + 1]).normalized()
				var b1 := mid.lerp(b, rings[k + 1]).normalized()
				tri.call([a0, a1, b1], [a0, a1, b1], [rings[k], rings[k + 1], rings[k + 1]], 1.0)
				if k > 0:
					tri.call([a0, b1, b0], [a0, b1, b0], [rings[k], rings[k + 1], rings[k]], 1.0)
			var side := (b - a).cross(mid).normalized()
			if side.dot(a - mid) < 0:
				side = -side
			tri.call([a, a * deep, b * deep], [side, side, side], [0.0, 1.0, 1.0], 0.0)
			tri.call([a, b * deep, b], [side, side, side], [0.0, 1.0, 0.0], 0.0)
			tri.call([mid * deep * .95, b * deep, a * deep], [-mid, -mid, -mid], [.4, 1.0, 1.0], 0.0)
	for i in 300:   # and sparks
		var c := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var id := rng.randf()
		var r := rng.randf_range(.012, .04)
		var p := [Vector3(1, .2, 0) * r, Vector3(-.6, .1, .8) * r, Vector3(-.5, 0, -.9) * r, Vector3(0, 1.7, 0) * r]
		for f in [[0, 1, 2], [0, 3, 1], [1, 3, 2], [2, 3, 0]]:
			for k in f:
				V.append(p[k]); N.append(c); C.append(Color(0, 0, 1)); U.append(Vector2.ZERO)
				X.append_array([c.x, c.y, c.z, id])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_TEX_UV] = U
	arr[Mesh.ARRAY_CUSTOM0] = X
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh
