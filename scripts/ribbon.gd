extends MeshInstance3D
## A trail that remembers where it has been. Drives comets, slashes, water serpents.
var target: Node3D
var width := .4
var length := 22
var pts := []
var life := .5
var taper := true
var dead := false
var im := ImmediateMesh.new()
var tube := false
var even := false     # no lumps in it


func _ready() -> void:
	mesh = im
	top_level = true
	global_transform = Transform3D.IDENTITY
	extra_cull_margin = 400.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(dt: float) -> void:
	dt *= maxf(G.ts, .0)
	if is_instance_valid(target) and target.is_inside_tree() and not dead:
		var p := target.global_position
		if pts.is_empty() or pts[0][0].distance_to(p) > .12:
			pts.push_front([p, 0.0])
		else:
			pts[0][0] = p
	else:
		dead = true
	for q in pts:
		q[1] += dt
	while pts.size() > length or (pts.size() > 0 and pts[-1][1] > life):
		pts.pop_back()
	if dead and pts.size() < 2:
		queue_free()
		return
	draw()


func draw() -> void:
	im.clear_surfaces()
	var n := pts.size()
	if n < 2:
		return
	var cam := get_viewport().get_camera_3d().global_position
	if tube:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := []
		for i in n:
			var a: Vector3 = pts[maxi(i - 1, 0)][0]
			var b: Vector3 = pts[mini(i + 1, n - 1)][0]
			var d := (a - b).normalized()
			if d.length() < .5:
				d = Vector3.FORWARD
			var sx := d.cross(Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT).normalized()
			var sy := sx.cross(d)
			var t := float(i) / (n - 1)
			var w := width * (sin(minf(t * 5.0, 1.0) * PI / 2) * (1.0 - t * t) if taper else 1.0) * (1.0 if even else 1.0 + .16 * sin(t * 26.0 - G.now * 9.0))
			var r := []
			for k in 9:
				var an := k * TAU / 8.0
				r.append([pts[i][0] + (sx * cos(an) + sy * sin(an)) * w, Vector2(k / 8.0, t)])
			rings.append(r)
		for i in n - 1:
			for k in 8:
				for v in [rings[i][k], rings[i][k + 1], rings[i + 1][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]:
					im.surface_set_uv(v[1])
					im.surface_add_vertex(v[0])
		im.surface_end()
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var a: Vector3 = pts[maxi(i - 1, 0)][0]
		var b: Vector3 = pts[mini(i + 1, n - 1)][0]
		var s := (a - b).cross(cam - pts[i][0]).normalized()
		var t := float(i) / (n - 1)
		var w := width * ((1.0 - t) if taper else 1.0)
		im.surface_set_uv(Vector2(0, t))
		im.surface_add_vertex(pts[i][0] + s * w)
		im.surface_set_uv(Vector2(1, t))
		im.surface_add_vertex(pts[i][0] - s * w)
	im.surface_end()
