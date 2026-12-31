extends MeshInstance3D
## A stream of gas that hangs where it was let out, widens and comes apart. One thing from end to end, whatever the speed.
const LIFE := 1.7
const N := 9
const GAP := .7
var pts := []            # [where, age, how far along, is there gas between this one and the one before it]
var along := 0.0
var on := false
var im := ArrayMesh.new()


func _ready() -> void:
	mesh = im
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 200
	material_override = G.shader_mat("plume", {})


## the nozzle is here now. open: is anything coming out
func at(p: Vector3, open: bool, dt: float) -> void:
	for q in pts:
		q[1] += dt
		q[0] += Vector3(sin(q[2] * .31) * .25, .30, cos(q[2] * .23) * .25) * dt
	while pts.size() > 0 and pts[-1][1] > LIFE:
		pts.pop_back()
	if open:
		if not on or pts.is_empty():      # a new one
			pts.push_front([p, 0.0, along, false])
			pts.push_front([p, 0.0, along, true])
		else:
			var step: float = pts[1][0].distance_to(p) if pts.size() > 1 else 9.0
			pts[0] = [p, 0.0, pts[1][2] + step if pts.size() > 1 else along, true]
			if step > GAP or pts.size() > 1 and pts[1][1] > .09:
				along = pts[0][2]
				pts.push_front([p, 0.0, along, true])
	on = open
	_draw_it()


func _draw_it() -> void:
	im.clear_surfaces()
	var n := pts.size()
	if n < 2:
		return
	var V := PackedVector3Array()
	var M := PackedVector3Array()
	var U := PackedVector2Array()
	var W := PackedVector2Array()
	var I := PackedInt32Array()
	var up := Vector3.UP
	for i in n:
		var d: Vector3 = pts[maxi(i - 1, 0)][0] - pts[mini(i + 1, n - 1)][0]
		d = d.normalized() if d.length() > .01 else Vector3.FORWARD
		var x := d.cross(up)
		x = x.normalized() if x.length() > .05 else d.cross(Vector3.RIGHT).normalized()
		var y := x.cross(d)
		var u: float = pts[i][1] / LIFE
		var r := .06 + .40 * sqrt(u)
		for k in N + 1:
			var a := k * TAU / N
			var o := x * cos(a) + y * sin(a)
			V.append(pts[i][0] + o * r)
			M.append(o)
			U.append(Vector2(float(k) / N, u))
			W.append(Vector2(pts[i][2], 0))
		if i > 0 and pts[i - 1][3]:
			for k in N:
				var a: int = (i - 1) * (N + 1) + k
				var b := i * (N + 1) + k
				I.append_array([a, a + 1, b, a + 1, b + 1, b])
	if I.is_empty():
		return
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = M; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = W; A[Mesh.ARRAY_INDEX] = I
	im.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)


## nobody is wearing it any more: what is out there goes its own way
func let_go() -> void:
	set_process(true)
	on = false
	var tw := create_tween()
	tw.tween_method(func(_v): at(Vector3.ZERO, false, get_process_delta_time() * G.ts), 0.0, 1.0, LIFE + .1)
	tw.tween_callback(queue_free)
