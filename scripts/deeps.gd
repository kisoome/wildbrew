extends Node3D
## With your eye under water: the look of it, the sound of it, and a few bubbles.

var sheet: MeshInstance3D
var motes: GPUParticles3D
var bub: GPUParticles3D
var k := 0.0           # how far in
var in_ := false
var top := 0.0
var told := false


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	sheet = MeshInstance3D.new()
	sheet.mesh = q
	sheet.material_override = G.shader_mat("under")
	sheet.material_override.render_priority = -90      # before the spells: those shine through
	sheet.extra_cull_margin = 16384
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visible = false
	add_child(sheet)
	motes = _specks(70, 7.0, Vector3(11, 7, 11), .018, .05, Color(.80, 1.0, .96, .34), Vector3(.05, .05, .02))
	bub = _specks(14, 1.7, Vector3(.10, .05, .10), .03, .10, Color(.86, 1.0, 1.0, .75), Vector3(0, 1.5, 0))


func _specks(n: int, life: float, box: Vector3, a: float, b: float, c: Color, g: Vector3) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.direction = Vector3.UP
	m.spread = 60.0
	m.initial_velocity_min = .03
	m.initial_velocity_max = .25
	m.gravity = g
	m.damping_min = .5
	m.damping_max = .9
	m.scale_min = a
	m.scale_max = b
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .35
	m.turbulence_noise_scale = 2.0
	m.turbulence_influence_min = .03
	m.turbulence_influence_max = .08
	var fade := Curve.new()
	for p in [Vector2(0, 0), Vector2(.15, 1), Vector2(.85, 1), Vector2(1, 0)]:
		fade.add_point(p)
	var ft := CurveTexture.new()
	ft.curve = fade
	m.scale_curve = ft
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, .55, .80, 1.0])      # a round drop with a brighter rim
	gr.colors = PackedColorArray([Color(1, 1, 1, .45), Color(1, 1, 1, .55), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tx := GradientTexture2D.new()
	tx.gradient = gr
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(.5, .5)
	tx.fill_to = Vector2(1.0, .5)
	tx.width = 32
	tx.height = 32
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.disable_fog = true
	sm.albedo_texture = tx
	sm.albedo_color = c
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = sm
	var o := GPUParticles3D.new()
	o.process_material = m
	o.draw_pass_1 = q
	o.amount = n
	o.lifetime = life
	o.local_coords = false
	o.emitting = false
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3.ONE * -30, Vector3.ONE * 60)
	add_child(o)
	return o


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or G.terrain == null or G.player == null:
		return
	var e := cam.global_position
	var l: float = G.terrain.pond(e.x, e.z, e.y)
	var now_: bool = l > -50.0 and e.y < l and not G.luna.on
	if now_ != in_:
		in_ = now_
		RenderingServer.global_shader_parameter_set("drowned", 1.0 if in_ else 0.0)
		G.terrain.seen_from = Vector3(1e9, 0, 0)      # (there is more of the bottom to be seen from here)
		if in_:
			motes.restart()
	if in_:
		top = l if absf(l - top) > 1.0 else lerpf(top, l, minf(1.0, dt * 6.0))
	k = move_toward(k, 1.0 if in_ else 0.0, dt * (7.0 if in_ else 12.0))
	sheet.visible = k > .01
	motes.emitting = in_
	motes.global_position = e - cam.global_basis.z * 5.0
	var P = G.player
	if P.wet and not told and not G.luna.on and G.ui.open == "":
		told = true
		G.ui.toast("Ctrl: dive   Space: up", Color("a8f0ff"))
	var head: Vector3 = P.global_position + Vector3(0, 1.35 * P.size, 0)
	bub.emitting = P.under and not P.dead and fmod(G.now, 2.6) < .55
	bub.global_position = head + Vector3(sin(P.mdl.rotation.y), 0, cos(P.mdl.rotation.y)) * .25 * P.size
	if sheet.visible:
		sheet.global_position = e
		var m: ShaderMaterial = sheet.material_override
		m.set_shader_parameter("top", top)
		m.set_shader_parameter("amt", k)
	G.fx.post.set_shader_parameter("sea", k)
