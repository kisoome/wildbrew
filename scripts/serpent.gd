extends Node3D
## Something long. Give it a row of places from the head to the tail and it lies along them.
const N := 48
static var mesh_: ArrayMesh
var m: MeshInstance3D
var mt: ShaderMaterial
var head: Node3D
var sk: Skeleton3D
var jaw := 0.0
var fat := 1.0
var P := PackedVector3Array()
var R := PackedFloat32Array()


static func _tube() -> ArrayMesh:
	if mesh_ != null:
		return mesh_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const A := 18
	const L := 190
	for i in L + 1:
		for j in A + 1:
			st.set_uv(Vector2(float(j) / A, float(i) / L))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(j, i, 0) * .001)
	for i in L:
		for j in A:
			var a := i * (A + 1) + j
			for q in [a, a + A + 1, a + 1, a + 1, a + A + 1, a + A + 2]:
				st.add_index(q)
	mesh_ = st.commit()
	return mesh_


## size: of the head, in models
func start(size: float, cols := []) -> void:
	fat = size
	top_level = true
	global_transform = Transform3D.IDENTITY
	var o := {}
	if cols.size() == 3:
		o = {"back": cols[0], "dark": cols[1], "belly": cols[2]}
	mt = G.shader_mat("serpent", o).duplicate()
	m = MeshInstance3D.new()
	m.mesh = _tube()
	m.material_override = mt
	add_child(m)
	head = G.model("serpent")
	add_child(head)
	head.scale = Vector3.ONE * size
	sk = head.find_children("*", "Skeleton3D", true, false)[0]
	if cols.size() == 3:
		for q in head.find_children("*", "MeshInstance3D", true, false):
			for i in mini(2, q.mesh.get_surface_count()):
				var a = q.get_active_material(i)
				if a is ShaderMaterial:
					a = a.duplicate()
					a.set_shader_parameter("tint", cols[0] * 1.6)
					q.set_surface_override_material(i, a)


## how thick a snake is, u of the way down it
static func girth(u: float) -> float:
	return lerpf(.315, .44, smoothstep(.0, .30, u)) * (1.0 - pow(smoothstep(.45, 1.0, u), 1.5) * .97)


## p: N places, head first; look: the way the head looks; r: how thick, if not like a snake
func lay(p: PackedVector3Array, look: Vector3, thick := 1.0) -> void:
	P = p
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(N)
	b.resize(N)
	var L := 0.0
	var up := Vector3.UP
	for i in range(N - 1, -1, -1):      # the back stays the back, all the way up the neck
		var d := (p[maxi(i - 1, 0)] - p[mini(i + 1, N - 1)]).normalized()
		if absf(d.y) < .75:
			up = up.lerp(Vector3.UP, .35)
		if d != Vector3.ZERO:
			up = up.slide(d)
		up = up.normalized() if up.length() > .01 else Vector3.UP
		a[i] = Vector4(p[i].x, p[i].y, p[i].z, girth(float(i) / (N - 1)) * fat * thick)
		b[i] = Vector4(up.x, up.y, up.z, 0)
		if i > 0:
			L += p[i].distance_to(p[i - 1])
	var box := AABB(p[0], Vector3.ZERO)
	for i in range(0, N, 3):
		box = box.expand(p[i])
	m.custom_aabb = box.expand(p[N - 1]).grow(fat * thick * 2.0 + 2.0)
	mt.set_shader_parameter("pts", a)
	mt.set_shader_parameter("ups", b)
	mt.set_shader_parameter("len", L / maxf(fat, .01))
	var hu := Vector3(b[0].x, b[0].y, b[0].z)
	if look.normalized().cross(Vector3.UP).length() > .1:
		hu = Vector3.UP
	head.global_basis = Basis.looking_at(-look, hu).scaled(Vector3.ONE * fat * thick)
	head.global_position = p[0] + look.normalized() * .72 * fat * thick
	sk.set_bone_pose_rotation(sk.find_bone("jaw"), Quaternion.from_euler(Vector3(jaw, 0, 0)))


## what it leaves lying about when it changes its mind about being hurt
func shed(life := 7.0) -> void:
	var o: MeshInstance3D = m.duplicate()
	o.material_override = mt.duplicate()
	o.material_override.set_shader_parameter("husk", .01)
	G.fx.add_child(o)
	o.global_transform = Transform3D.IDENTITY
	var tw := o.create_tween()
	tw.tween_interval(life * .6)
	tw.tween_method(func(x): o.material_override.set_shader_parameter("husk", x), .01, 1.1, life * .4)
	tw.tween_callback(o.queue_free)
