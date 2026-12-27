extends Node3D
## Clouds you can fly through, weather that belongs to each land, and spells that rearrange the heavens.
const MOON := Vector3(-.35, .55, -.6)
const AIR := {  # fog colour, fog thickness, what drifts in the air
	"meadow": [Color(.70, .83, .96), .0009, "seeds"], "forest": [Color(.62, .80, .78), .0018, "seeds"], "peaks": [Color(.84, .91, 1.0), .0022, "snow"], "volcano": [Color(.50, .34, .33), .0036, "embers"], "canyon": [Color(.96, .80, .68), .0013, "sand"],
	"lake": [Color(.70, .87, .98), .0010, "seeds"], "swamp": [Color(.50, .64, .54), .0056, "spores"], "autumn": [Color(.98, .84, .68), .0013, "leaves"], "desert": [Color(.98, .85, .66), .0020, "sand"], "jungle": [Color(.62, .84, .74), .0026, "spores"]}
var mats := []
var mms := []
var fog_c := Color(.7, .83, .96)
var fog_d := .001
var night_k := 0.0       # 0..1 forced night
var night_goal := 0.0
var night_until := -1.0
var clear_k := 0.0       # 0..1 clouds swept away
var clear_goal := 0.0
var moon_gone := 0.0
var air := {}
var cur := ""


func setup() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for v in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = G.mesh("cloud_%d" % v).duplicate()
		var m: ShaderMaterial = G.shader_mat("cloud")
		for i in mm.mesh.get_surface_count():
			mm.mesh.surface_set_material(i, m)
		mats.append(m)
		var n := 15
		mm.instance_count = n
		var box: AABB = mm.mesh.get_aabb()
		var unit := 1.0 / maxf(box.size.x, box.size.z)
		for i in n:
			var w := rng.randf_range(130, 330) * (1.3 if v == 0 else 1.0)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, w * rng.randf_range(.8, 1.15), w) * unit)
			mm.set_instance_transform(i, Transform3D(b, Vector3(rng.randf_range(-1700, 1700), rng.randf_range(265, 400), rng.randf_range(-1700, 1700))))
		var q := MultiMeshInstance3D.new()
		q.multimesh = mm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.custom_aabb = AABB(Vector3(-2600, 150, -2600), Vector3(5200, 500, 5200))
		add_child(q)
		mms.append(q)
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
	return MOON.normalized()


func reset() -> void:
	night_goal = 0.0; clear_goal = 0.0; night_k = 0.0; clear_k = 0.0; moon_gone = 0.0; night_until = -1.0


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
	for q in mms:
		q.visible = clear_k < .98
		q.position.x = fmod(G.now * 1.6 + 700.0, 1400.0) - 700.0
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
	air[cur].global_position = c + G.player.vel * .7
