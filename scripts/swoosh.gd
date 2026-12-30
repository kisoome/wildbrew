extends MeshInstance3D
## The air a weapon has just been through: exactly where it was, and nowhere else.
const LIFE := .15
var own
var l := []      # [hand, point, age], the newest first, counted from where the body is
var im := ImmediateMesh.new()
var sd := randf()


func _ready() -> void:
	mesh = im
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 60
	material_override = G.shader_mat("swoosh", {})


func add(a: Vector3, b: Vector3) -> void:
	var o: Vector3 = own.global_position
	l.push_front([a - o, b - o, 0.0])


func step(dt: float) -> bool:      # false: nothing left of it
	for q in l:
		q[2] += dt
	while l.size() > 0 and l[-1][2] > LIFE:
		l.pop_back()
	im.clear_surfaces()
	if l.size() < 2:
		return l.size() > 0
	global_transform = Transform3D(Basis(), own.global_position)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	im.surface_set_uv2(Vector2(sd, 0))
	for i in l.size() - 1:
		var p0: Array = l[maxi(i - 1, 0)]
		var p1: Array = l[i]
		var p2: Array = l[i + 1]
		var p3: Array = l[mini(i + 2, l.size() - 1)]
		for j in (6 if i < l.size() - 2 else 7):      # round between one frame and the next, not cut straight across
			var u := j / 6.0
			var ag := clampf(lerpf(p1[2], p2[2], u) / LIFE, 0, 1)
			for k in 2:
				im.surface_set_uv(Vector2(ag, k))
				im.surface_add_vertex((p1[k] as Vector3).cubic_interpolate(p2[k], p0[k], p3[k], u))
	im.surface_end()
	return true
