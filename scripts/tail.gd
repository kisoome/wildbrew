extends Skeleton3D
## A long thin tail made of many short pieces. It hangs from the three joints everybody's tail has, and when there is nothing to do it winds itself round the waist
const LOOK := preload("res://scripts/look.gd")
const N := 26
const M := 10
const LINE := [Vector3(0, .43, -.085), Vector3(0, .345, -.190), Vector3(0, .330, -.285), Vector3(.03, .370, -.380), Vector3(.05, .480, -.400), Vector3(.04, .570, -.360), Vector3(-.02, .640, -.390)]
const TURN := TAU * 1.13
var body: Skeleton3D
var goal := 0.0          # 1: round the waist
var wind := 0.0
var still := false       # it is wound, and nothing has to be worked out
var girth := PackedFloat32Array()
var rest_ := PackedVector3Array()
var part := PackedFloat32Array()     # 0 to 2: which joint a piece follows
var jt := []
var hip := 0
var back_ := []          # from the plain pose back to nothing, for the hips and the three joints


func setup(sk: Skeleton3D, o: Dictionary, mat: Material, tint: Color) -> void:
	body = sk
	name = "TailRig"
	hip = sk.find_bone("hips")
	for n in ["hips", "tail1", "tail2", "tail3"]:
		var i := sk.find_bone(n)
		jt.append(i)
		back_.append(sk.get_bone_global_rest(i).affine_inverse())
	girth = LOOK.girth(o)
	# the line it hangs in, in even steps
	var fine := PackedVector3Array()
	var at := PackedFloat32Array()
	for i in LINE.size() - 1:
		for k in 12:
			var u := k / 12.0
			fine.append((LINE[i] as Vector3).cubic_interpolate(LINE[i + 1], LINE[maxi(0, i - 1)], LINE[mini(LINE.size() - 1, i + 2)], u))
			at.append((i + u) * .5)
	fine.append(LINE[-1])
	at.append(3.0)
	var far := PackedFloat32Array([0.0])
	for i in range(1, fine.size()):
		far.append(far[-1] + fine[i].distance_to(fine[i - 1]))
	var j := 0
	for i in N:
		var d := far[-1] * i / (N - 1.0)
		while j < far.size() - 2 and far[j + 1] < d:
			j += 1
		var u := clampf((d - far[j]) / maxf(far[j + 1] - far[j], .0001), 0, 1)
		rest_.append(fine[j].lerp(fine[j + 1], u))
		part.append(lerpf(at[j], at[j + 1], u))
	var skin := Skin.new()
	for i in N:
		add_bone("p%d" % i)
		skin.add_named_bind("p%d" % i, Transform3D.IDENTITY)
	# a tube: every ring lies round its own piece
	var V := PackedVector3Array()
	var Q := PackedVector3Array()
	var C := PackedColorArray()
	var J := PackedInt32Array()
	var W := PackedFloat32Array()
	var I := PackedInt32Array()
	var ring := func(piece: int, r: float, z: float, lean: float) -> void:
		for k in M:
			var a := k * TAU / M
			V.append(Vector3(cos(a) * r, sin(a) * r, z))
			Q.append(Vector3(cos(a), sin(a), lean).normalized())
			C.append(tint)
			J.append_array(PackedInt32Array([piece, 0, 0, 0]))
			W.append_array(PackedFloat32Array([1, 0, 0, 0]))
	for i in N:
		ring.call(i, lerpf(.028, .0225, i / (N - 1.0)), 0.0, 0.0)
	for q in [[.0185, .012, .7], [.0105, .0195, 1.6], [.0005, .0225, 9.0]]:      # a round tip
		ring.call(N - 1, q[0], q[1], q[2])
	for i in N + 2:
		for k in M:
			var a := i * M + k
			var b := i * M + (k + 1) % M
			I.append_array(PackedInt32Array([a, a + M, b, b, a + M, b + M]))
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = Q; A[Mesh.ARRAY_COLOR] = C
	A[Mesh.ARRAY_BONES] = J; A[Mesh.ARRAY_WEIGHTS] = W; A[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	var mi := MeshInstance3D.new()
	mi.name = "w_tail"
	mi.mesh = m
	mi.skin = skin
	add_child(mi)
	mi.skeleton = NodePath("..")
	mi.set_surface_override_material(0, mat)
	mi.set_meta("parts", ["tail6h"])


## where the tail lies once it is wound: u from 0 at the root to 1 at the tip, going round to the left
func _round(u: float) -> Vector3:
	var a := u * TURN
	var g := fposmod(a / TAU, 1.0) * girth.size()
	var i := int(g) % girth.size()
	var r := lerpf(girth[i], girth[(i + 1) % girth.size()], g - floorf(g)) + .020
	r = lerpf(.085, r, smoothstep(0.0, .09, u))
	var y := lerpf(.43, .512, smoothstep(0.0, .16, u)) - .046 * smoothstep(.74, .92, u)
	return Vector3(sin(a) * r, y, -cos(a) * r)


func _process(dt: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	var was := wind
	wind = move_toward(wind, goal, dt / (1.7 if goal > wind else .32))
	var H := body.get_bone_global_pose(hip) * (back_[0] as Transform3D)
	transform = H
	if wind >= 1.0 and was >= 1.0 and still:
		return
	still = wind >= 1.0
	bend()


func bend() -> void:
	var w := smoothstep(0.0, 1.0, wind)
	var Hi := (body.get_bone_global_pose(hip) * (back_[0] as Transform3D)).affine_inverse()
	var T := []
	for k in 3:
		T.append(Hi * body.get_bone_global_pose(jt[k + 1]) * (back_[k + 1] as Transform3D))
	var P := PackedVector3Array()
	for i in N:      # hanging
		var p := rest_[i]
		var g := clampf(part[i] - .5, 0.0, 2.0)
		var k := mini(int(g), 1)
		P.append(((T[k] as Transform3D) * p).lerp((T[k + 1] as Transform3D) * p, smoothstep(.15, .85, g - k)))
	if w > 0:
		var j := w * (N - 1)
		var k := mini(int(j), N - 2)
		var from := P[k].lerp(P[k + 1], j - k)
		var to := _round(w)
		var B := Basis(Vector3.UP, -(w * TURN + PI * .5 * smoothstep(0.0, .15, w)))      # what is still loose trails along behind
		for i in N:
			var u := i / (N - 1.0)
			P[i] = _round(u) if u <= w else to + B * (P[i] - from)
		if w < 1.0:
			for turn in 3:
				for i in range(maxi(1, k - 4), mini(N - 1, k + 6)):
					P[i] = P[i] * .5 + (P[i - 1] + P[i + 1]) * .25
	var x := Vector3.RIGHT
	for i in N:
		var z := (P[mini(i + 1, N - 1)] - P[maxi(i - 1, 0)]).normalized()
		x = (x - z * x.dot(z)).normalized()
		set_bone_pose(i, Transform3D(Basis(x, z.cross(x), z), P[i]))
