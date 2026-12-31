extends Node3D
## A desert on a string. Six ropes of sand from one place to another; whoever has it says where they start and where they want to
## go, and they get there the way anything poured does: the front first, the middle late, all of it swaying past and back.
const PER := 16
const MANY := 9
static var mesh_: ArrayMesh
var p := PackedVector3Array()      # where every bit is
var v := PackedVector3Array()
var w := PackedVector4Array()
var from := Vector3.ZERO
var to := Vector3.ZERO
var bow := Vector3(0, 1.6, 0)      # which way they arch on the way
var spread := 1.0                  # how far apart they run
var fat := .22
var coil := 0.0                    # turns round the line between the two
var hug := Callable()              # hug.call(rope, u) -> Vector3: somewhere else entirely
var stiff := 1.0
var amt := 0.0
var goal := 1.0
var t := 0.0
var m: MeshInstance3D
var mt: ShaderMaterial
var grains: GPUParticles3D
var dying := false
var seen := Vector3.ZERO


static func _grid() -> ArrayMesh:
	if mesh_ != null:
		return mesh_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 10
	const L := 54
	var k := 0
	for s in MANY:
		for i in L + 1:
			for j in A + 1:
				st.set_uv(Vector2(float(j) / A, float(i) / L))
				st.set_uv2(Vector2(s, 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(j, i, s) * .001)
		for i in L:
			for j in A:
				var a := k + i * (A + 1) + j
				for q in [a, a + A + 1, a + 1, a + 1, a + A + 1, a + A + 2]:
					st.add_index(q)
		k += (L + 1) * (A + 1)
	mesh_ = st.commit()
	return mesh_


func start(a: Vector3) -> void:
	from = a
	to = a
	p.resize(PER * MANY)
	v.resize(PER * MANY)
	w.resize(PER * MANY)
	p.fill(a)
	mt = G.shader_mat("sand", {})
	m = MeshInstance3D.new()
	m.mesh = _grid()
	m.material_override = mt
	add_child(m)
	m.top_level = true
	m.global_transform = Transform3D.IDENTITY
	grains = GPUParticles3D.new()
	grains.amount = 1100
	grains.lifetime = .9
	grains.local_coords = false
	grains.emitting = false
	grains.top_level = true
	grains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3(0, -8, 0)
	pm.scale_min = .35
	pm.scale_max = 1.5
	var c := Curve.new()
	c.add_point(Vector2(0, 1)); c.add_point(Vector2(.6, .8)); c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	pm.scale_curve = ct
	grains.process_material = pm
	var b := SphereMesh.new()
	b.radius = .035; b.height = .07; b.radial_segments = 5; b.rings = 3
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("e9cc94")
	b.material = sm
	grains.draw_pass_1 = b
	add_child(grains)
	_step(.001)


## and that is the last of it: it falls where it is
func let_go() -> void:
	dying = true
	goal = 0.0


func _process(dt: float) -> void:
	if p.is_empty():
		return
	dt = minf(.05, dt * G.ts)
	if dt <= 0:
		return
	_step(dt)
	if dying and amt < .02:
		queue_free()


func head(i := 0) -> Vector3:
	return p[i * PER + PER - 1]


func _step(dt: float) -> void:
	t += dt
	amt = move_toward(amt, goal, dt * (3.2 if not dying else 1.5))
	var d := to - from
	var L := maxf(d.length(), .01)
	d /= L
	var x := d.cross(Vector3.UP if absf(d.y) < .94 else Vector3.RIGHT).normalized()
	var y := x.cross(d)
	for s in MANY:
		var ph := s * TAU / MANY
		for i in PER:
			var u := float(i) / (PER - 1)
			var k := s * PER + i
			if dying:
				v[k].y -= 15.0 * dt
				v[k] *= 1.0 - .6 * dt
			else:
				var g: Vector3
				if hug.is_valid():
					g = hug.call(s, u)
				else:
					var a := ph + coil * TAU * u + t * .9 + sin(t * 1.3 + s) * .4
					var r := spread * (sin(u * PI) * .85 + .15) * (.7 + .3 * sin(t * 1.7 + s * 2.1 + u * 5.0))
					g = from + d * L * u + bow * 4.0 * u * (1.0 - u) + (x * cos(a) + y * sin(a)) * r
				var q := (26.0 + 90.0 * u * u + (60.0 if i == 0 else 0.0)) * stiff
				v[k] += ((g - p[k]) * q - v[k] * 2.0 * sqrt(q) * .62) * dt
			p[k] += v[k] * dt
			if i % 3 == 0 or dying:
				var gy: float = G.terrain.under(p[k].x, p[k].z, p[k].y + 1.0) + .05
				if p[k].y < gy:
					p[k].y = gy
					v[k].y = maxf(0.0, v[k].y)
					if dying:
						v[k] *= .7
			w[k] = Vector4(p[k].x, p[k].y, p[k].z, fat * (.35 + .65 * sin(pow(u, .8) * PI * .93 + .12)))
	var box := AABB(p[0], Vector3.ZERO)      # it is wherever its points are, and is looked for there. (Not somewhere round the middle of the map)
	for s in MANY:
		for i in [0, PER / 3, PER * 2 / 3, PER - 1]:
			box = box.expand(p[s * PER + i])
	m.custom_aabb = box.grow(4.0 + fat * 4.0 + box.get_longest_axis_size() * .15)
	grains.custom_aabb = m.custom_aabb.grow(8.0)
	mt.set_shader_parameter("pts", w)
	mt.set_shader_parameter("amt", amt)
	for i in int(2 + 15 * amt):
		var k := randi() % p.size()
		var e := G.rv(fat * 1.7)
		grains.emit_particle(Transform3D(Basis(), p[k] + e), v[k] * .5 + G.rv(1.2), Color.WHITE, Color.WHITE, GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
