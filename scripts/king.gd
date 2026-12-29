extends RefCounted
## The way he throws. After javelin throwers: the free arm points, the chest turns away and leans back, and then everything
## goes in order: chest, shoulder, elbow, hand, each one a little later and a little faster than the last. The hand ends
## across the body, by the other hip.
var sk: Skeleton3D
var bi := {}
var t := 0.0
const REST_R := Vector3(-1, 0, 0)
const REST_L := Vector3(.567, -.823, .064)
const REST_LF := Vector3(.30, -.37, .88)
# time -> direction of the throwing upper arm, then of the forearm
const UPPER := [[0.0, Vector3(-.80, .42, -.44)], [.30, Vector3(-.78, .50, -.30)], [.55, Vector3(-.50, .62, .60)], [.75, Vector3(-.18, .10, .98)], [1.0, Vector3(.42, -.62, .66)]]
const FORE := [[0.0, Vector3(-.30, .90, -.32)], [.30, Vector3(-.36, .72, -.60)], [.55, Vector3(-.30, .52, -.80)], [.75, Vector3(-.10, .20, .97)], [1.0, Vector3(.66, -.62, .42)]]


func _init(n: Node3D) -> void:
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		bi[sk.get_bone_name(i)] = i


func _at(l: Array, u: float) -> Vector3:
	for i in range(1, l.size()):
		if u <= l[i][0]:
			return (l[i - 1][1] as Vector3).normalized().slerp((l[i][1] as Vector3).normalized(), smoothstep(l[i - 1][0], l[i][0], u))
	return (l[-1][1] as Vector3).normalized()


## wind: 0 arms down, 1 drawn all the way back. go: 0..1 through the throw
func pose(wind: float, go: float, dt: float) -> void:
	t += dt
	var br := sin(t * 1.7) * .02
	var w := smoothstep(0, 1, wind)
	# chest: coils away, leans back; then leads
	var c := smoothstep(0.0, .55, go)
	var ch := Quaternion.from_euler(Vector3(lerpf(-.17 * w, .34, c) + br, lerpf(-.52 * w, .50, c), lerpf(.12 * w, -.10, c)))
	sk.set_bone_pose_rotation(bi["chest"], ch)
	var inv := ch.inverse()
	var a := inv * Quaternion(REST_R, REST_R.slerp(ch * _at(UPPER, go), w).normalized()) if go <= 0 else inv * Quaternion(REST_R, _world(ch, _at(UPPER, go), go))
	if wind < 1.0 and go <= 0:   # from hanging at his side, up and round
		var low := Vector3(-.62, -.76, .10).normalized()
		a = inv * Quaternion(REST_R, low.slerp(ch * _at(UPPER, 0), w))
	sk.set_bone_pose_rotation(bi["armR"], a)
	var fd := _world(ch, _at(FORE, go), go) if go > 0 else Vector3(-.35, -.90, .30).normalized().slerp(ch * _at(FORE, 0), smoothstep(.15, 1.0, wind))
	sk.set_bone_pose_rotation(bi["foreR"], (ch * a).inverse() * Quaternion(REST_R, fd))
	# the free arm finds the target, then snatches in to his ribs
	var pull := smoothstep(.10, .60, go)
	var la := REST_L.slerp(Vector3(.40, -.10, .91).normalized(), w).normalized().slerp(Vector3(.62, -.66, -.42).normalized(), pull)
	var al := inv * Quaternion(REST_L, la)
	sk.set_bone_pose_rotation(bi["armL"], al)
	var lf := REST_LF.normalized().slerp(Vector3(.10, -.16, .98).normalized(), w).normalized().slerp(Vector3(.05, -.10, .99).normalized(), pull)
	sk.set_bone_pose_rotation(bi["foreL"], (ch * al).inverse() * Quaternion(REST_LF.normalized(), lf))
	# eyes stay on you
	var h := Quaternion.from_euler(Vector3(.30 * w + .06, 0, 0))
	sk.set_bone_pose_rotation(bi["head"], inv.slerp(Quaternion.IDENTITY, .25) * h)


## early on the arm is carried by the chest, at the end it has a will of its own
func _world(ch: Quaternion, d: Vector3, go: float) -> Vector3:
	return (ch * d).slerp(d, smoothstep(.25, .75, go)).normalized()


func hand() -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(bi["foreR"]) * Vector3(-1.28, .02, .10)
