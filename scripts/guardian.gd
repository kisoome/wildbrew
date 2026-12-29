extends "res://scripts/king.gd"
## The one that stands round you. It breathes, it leans when you run, it looks where you look, and it knows a sword and a bow.
## Every pose is said as directions (x left, y up, z forward): the upper arms, the forearms, and turns of the chest and head.
const IDLE := {"c": Vector3(.04, 0, 0), "h": Vector3(.05, 0, 0), "ru": Vector3(-.62, -.62, .30), "rf": Vector3(-.28, -.10, .92), "lu": Vector3(.66, -.70, .10), "lf": Vector3(.42, -.42, .80)}
# three ways to swing: drawn back, and gone through
const SWING := [
	[{"c": Vector3(-.24, -.45, .10), "h": Vector3(.20, .30, 0), "ru": Vector3(-.50, .80, -.25), "rf": Vector3(-.10, .85, -.50), "lu": Vector3(.45, -.05, .88), "lf": Vector3(.12, -.10, .98)},
	{"c": Vector3(.44, .45, -.10), "h": Vector3(-.10, -.30, 0), "ru": Vector3(.20, -.40, .88), "rf": Vector3(.25, -.72, .64), "lu": Vector3(.72, -.55, -.40), "lf": Vector3(.30, -.10, .94)}],
	[{"c": Vector3(.02, -.80, .05), "h": Vector3(.05, .60, 0), "ru": Vector3(-.90, .16, -.40), "rf": Vector3(-.62, .22, -.75), "lu": Vector3(.40, -.20, .88), "lf": Vector3(-.10, -.05, .98)},
	{"c": Vector3(.16, .80, -.05), "h": Vector3(0, -.55, 0), "ru": Vector3(.30, -.02, .94), "rf": Vector3(.90, -.05, .42), "lu": Vector3(.82, -.40, -.42), "lf": Vector3(.55, -.10, .80)}],
	[{"c": Vector3(.08, .75, 0), "h": Vector3(.05, -.55, 0), "ru": Vector3(.45, .10, .88), "rf": Vector3(.92, .30, -.10), "lu": Vector3(.80, -.30, -.50), "lf": Vector3(.50, .10, .80)},
	{"c": Vector3(.10, -.70, .05), "h": Vector3(0, .50, 0), "ru": Vector3(-.88, .02, .46), "rf": Vector3(-.95, .08, .28), "lu": Vector3(.66, -.62, .30), "lf": Vector3(.40, -.20, .86)}]]
var now_ := {}
var lean := Vector3.ZERO


func blend(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var o := {}
	for k in a:
		o[k] = (a[k] as Vector3).lerp(b[k], u) if k in ["c", "h"] else (a[k] as Vector3).normalized().slerp((b[k] as Vector3).normalized(), u).normalized()
	return o


## nothing in particular. v: which way you are going, as it sees it
func rest_pose(v: Vector3, look: Vector3) -> Dictionary:
	var o := IDLE.duplicate()
	lean = lean.lerp(v.limit_length(18.0) / 18.0, .08)
	var br := sin(t * 1.5)
	o.c += Vector3(br * .065 + lean.z * .42, sin(t * .63) * .20, -lean.x * .30 + sin(t * .8) * .05)
	o.h += Vector3(-o.c.x * .7 - look.y * .5, clampf(look.x, -.6, .6) + sin(t * .47) * .30, 0)
	o.ru += Vector3(-.05 + br * .10, br * .15 - lean.z * .05, sin(t * .9) * .22 - lean.z * .75)
	o.rf += Vector3(sin(t * .7) * .26, .24 * sin(t * 1.1), -lean.z * .5)
	o.lu += Vector3(.05 - br * .10, br * .15, sin(t * .9 + 1.7) * .25 - lean.z * .85)
	o.lf += Vector3(sin(t * .6 + 1.0) * .30, .34 * sin(t * 1.1 + .8), -lean.z * .6)
	return o


## i: which swing, s: seconds since it began
func swing_pose(i: int, s: float, r: Dictionary) -> Dictionary:
	var q: Array = SWING[i % SWING.size()]
	if s < .30:
		return blend(r, q[0], smoothstep(0, .24, s))
	if s < .62:
		var u := clampf((s - .30) / .14, 0, 1)
		return blend(q[0], q[1], u * u * (3 - 2 * u))
	return blend(q[1], r, smoothstep(.62, 1.05, s))


## bow out in front, string to the cheek. d: where to, u: how far drawn
func bow_pose(d: Vector3, u: float) -> Dictionary:
	var y := atan2(d.x, d.z)
	var rt := Basis(Vector3.UP, y)
	var pull := rt * Vector3(-.80, .10 + d.y * -.3, lerpf(.55, -.62, u))
	return {"c": Vector3(-d.y * .35, y - .95 * lerpf(.6, 1.0, u), 0), "h": Vector3(-d.y * .35, .90 * lerpf(.6, 1.0, u), 0), "lu": d.rotated(Vector3.UP, .30), "lf": d.rotated(Vector3.UP, .20), "ru": pull, "rf": rt * Vector3(lerpf(.35, .62, u), .10 + d.y * .4, lerpf(.9, .75, u))}


func put(o: Dictionary, dt: float, quick := 10.0) -> void:
	t += dt
	var k := 1.0 - exp(-dt * quick)
	if now_.is_empty():
		now_ = o.duplicate()
	now_ = blend(now_, o, k)
	var ch := Quaternion.from_euler(now_.c)
	var inv := ch.inverse()
	sk.set_bone_pose_rotation(bi["chest"], ch)
	sk.set_bone_pose_rotation(bi["head"], Quaternion.from_euler(now_.h))
	var ar := inv * Quaternion(REST_R, now_.ru)
	sk.set_bone_pose_rotation(bi["armR"], ar)
	sk.set_bone_pose_rotation(bi["foreR"], (ch * ar).inverse() * Quaternion(REST_R, now_.rf))
	var l0 := REST_L.normalized()
	var f0 := REST_LF.normalized()
	var al := inv * Quaternion(l0, now_.lu)
	sk.set_bone_pose_rotation(bi["armL"], al)
	sk.set_bone_pose_rotation(bi["foreL"], (ch * al).inverse() * Quaternion(f0, now_.lf))


func left() -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(bi["foreL"]) * Vector3(.40, -.44, 1.23)


## the way that forearm points, out in the world
func along() -> Vector3:
	return (sk.global_basis * (now_.rf as Vector3)).normalized()
