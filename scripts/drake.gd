extends RefCounted
## How a dragon moves. After bats and big birds: the downstroke is wide, slow and does the work, the upstroke is folded and
## quick; every joint is a little later than the one before it; the body rides up on the push while the head stays level;
## and the tail goes where the body was a moment ago.
var sk: Skeleton3D
var mdl: Node3D
var bi := {}
var ph := 0.0            # where in the beat
var beat := 1.0          # how hard it is flapping
var land := 0.0          # 0 in the air, 1 on its feet
var turn := 0.0
var climb := 0.0
var yaw := INF
var tx := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var ty := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var nk := [0.0, 0.0, 0.0, 0.0]
var walk := 0.0
var t := 0.0
var lift := 0.0
var beats := 0           # counts downstrokes, for the sound


func _init(n: Node3D) -> void:
	mdl = n
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		bi[sk.get_bone_name(i)] = i
	t = randf() * 9
	_folded()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i) and m.mesh.surface_get_material(i).resource_name == "skin":
				skin = G.kind_mat("toon").duplicate()   # (its own, so that the pen can be lifted when the wings are put away)
				m.set_surface_override_material(i, skin)


## wings put away: elbow up and back, wrist forward by the shoulder, four fingers closed along the flank like a fan
var shut_ := {}
var skin: ShaderMaterial


func _folded() -> void:
	const SH := Vector3(.36, 2.02, .55)
	const EL := Vector3(1.20, 2.30, -.02)
	const WR := Vector3(2.25, 2.62, 1.05)
	const TIP := [Vector3(5.75, 2.55, -.10), Vector3(5.00, 2.38, -1.62), Vector3(3.70, 2.22, -2.50), Vector3(2.20, 2.06, -2.72)]
	for s in [1.0, -1.0]:
		var n := "L" if s > 0 else "R"
		var W := _turned(EL - SH, Vector3(.30, .62, -.72), s)
		var Ar := _turned(WR - EL, Vector3(.16, -.22, .96), s)
		var H := _turned(TIP[0] - WR, Vector3(.02, .20, -1), s)
		shut_["wing" + n] = W.get_rotation_quaternion()
		shut_["arm" + n] = (W.inverse() * Ar).get_rotation_quaternion()
		shut_["hand" + n] = (Ar.inverse() * H).get_rotation_quaternion()
		for i in 4:
			var a := WR
			var e: Vector3 = TIP[i]
			var m := (a + e) * .5 + Vector3(.22 - .05 * i, .16, .42 - .06 * i)
			var F := _turned(a * .25 + m * .5 + e * .25 - a, Vector3(.03 - .012 * i, .34 - .13 * i, -1), s)
			var T := _turned(e - (a * .25 + m * .5 + e * .25), Vector3(-.10 - .012 * i, .10 - .11 * i, -1), s)
			shut_["f%d%s" % [i, n]] = (H.inverse() * F).get_rotation_quaternion()
			shut_["t%d%s" % [i, n]] = (F.inverse() * T).get_rotation_quaternion()


## what turns a spread bone (its back to the sky) into a folded one (its back to the side)
func _turned(from: Vector3, to: Vector3, s: float) -> Basis:
	var A := _frame(Vector3(from.x * s, from.y, from.z), Vector3.UP)
	return _frame(Vector3(to.x * s, to.y, to.z), Vector3(s, 0, 0)) * A.inverse()


func _frame(d: Vector3, up: Vector3) -> Basis:
	d = d.normalized()
	var r := d.cross(up).normalized()
	return Basis(d, r.cross(d), r)


func _wb(n: String, q: Vector3, g: float) -> void:
	sk.set_bone_pose_rotation(bi[n], Quaternion.from_euler(q).slerp(shut_[n], g))


func b(n: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	sk.set_bone_pose_rotation(bi[n], Quaternion.from_euler(Vector3(x, y, z)))


## the beat, with more of its time spent coming down. 1 = wings up, -1 = wings down
func _wave(p: float) -> float:
	p = fposmod(p, 1.0)
	return cos(PI * p / .60) if p < .60 else -cos(PI * (p - .60) / .40)


func _fold(p: float) -> float:   # only on the way up
	p = fposmod(p, 1.0)
	return sin(PI * (p - .60) / .40) if p > .60 else 0.0


## yaw_: which way it faces. sp: how fast. up: how fast it climbs. ground: on its feet. w: winding up, a: letting go (0..1)
func pose(dt: float, yaw_: float, sp: float, up: float, ground: bool, w := 0.0, a := 0.0, look := Vector2.ZERO, power := 1.0) -> void:
	t += dt
	if yaw == INF:
		yaw = yaw_
	var om := clampf(wrapf(yaw_ - yaw, -PI, PI) / maxf(dt, .001), -3.0, 3.0)
	yaw = yaw_
	var k := 1.0 - exp(-dt * 5.0)
	turn = lerpf(turn, om, k)
	climb = lerpf(climb, clampf(up / 12.0, -1, 1), k)
	land = move_toward(land, 1.0 if ground else 0.0, dt * 2.6)
	# hard work when slow or climbing, long glides when fast or going down
	var need := clampf(1.05 - sp / 42.0 + climb * .9, .10, 1.25) * power
	beat = lerpf(beat, need, 1.0 - exp(-dt * 1.6))
	var was := ph
	ph += dt * (.62 + .50 * beat)
	if fposmod(was, 1.0) > fposmod(ph, 1.0):
		beats += 1
	var air := 1.0 - smoothstep(0, 1, land)
	var g := 1.0 - air
	if skin and (skin.next_pass == null) != (g > .3):
		skin.next_pass = null if g > .3 else G.outline()
	var amp := lerpf(.16, .72, clampf(beat, 0, 1)) * air
	var glide := (1.0 - clampf(beat, 0, 1)) * air
	var sh := _wave(ph)
	var el := _wave(ph - .07)
	var ha := _wave(ph - .14)
	var fi := _wave(ph - .21)
	var fd := _fold(ph) * clampf(beat, 0, 1) * air
	var fd2 := _fold(ph - .06) * clampf(beat, 0, 1) * air
	var bank := clampf(turn * .5, -.75, .75) * air
	for s in [1.0, -1.0]:
		var n := "L" if s > 0 else "R"
		var ti := sin(t * 1.3 + s) * .02
		# up/down (z), back/forward (y), and the twist that bites the air (x)
		var z = amp * sh + .10 * air + .16 * glide + ti - bank * s * .10
		var br_ := sin(t * 1.5 + .4) * .02 * g   # and they breathe
		_wb("wing" + n, Vector3(-.18 * sh * beat * air, s * (.30 * fd + .10 * glide), s * (z + br_)), smoothstep(0, 1, g))
		_wb("arm" + n, Vector3(0, -s * .72 * fd, s * (amp * .55 * (el - sh * .55) - .10 * glide - .30 * fd)), g)
		_wb("hand" + n, Vector3(.10 * ha * beat * air, s * .86 * fd2, s * (amp * .75 * (ha - el * .6) - .06 * glide)), g)
		for i in 4:
			var u := i / 3.0
			var shut := .30 * fd2
			_wb("f%d%s" % [i, n], Vector3(0, -s * shut * u * 1.12, s * (amp * .34 * (fi - ha * .5) * (.6 + u * .6)) + s * .05 * sin(t * 5.0 + i) * glide), g)
			_wb("t%d%s" % [i, n], Vector3(0, s * .10 * shut, s * (amp * .55 * (_wave(ph - .28 - .02 * i) - fi * .4)) + s * .06 * sin(t * 6.3 + i * 1.3) * glide), g)
	# the push lifts the body, a beat after the wings start down
	var rise := sin(TAU * (ph - .16)) * .20 * clampf(beat, 0, 1.1) * air
	lift = rise
	mdl.position.y = rise
	var nod := cos(TAU * (ph - .16)) * .05 * beat * air
	b("body", nod * .6 - climb * .30 * air, 0, 0)
	b("chest", nod + (w * -.10 + a * .12) + sin(t * 1.5) * .012, turn * .05, 0)
	# neck: an S that straightens to strike, looks into turns, and keeps the head level
	var c := [-.16, -.10, .06, .12]
	for i in 4:
		nk[i] = lerpf(nk[i], turn * .11 + look.x * .25, 1.0 - exp(-dt * (9.0 - i * 1.4)))
		var br := sin(t * 1.5 - i * .5) * .03
		var pull = -w * [.42, .30, -.10, -.36][i] + a * [.26, .12, -.08, -.20][i]
		b("neck%d" % (i + 1), c[i] * (.35 + .65 * g) + .16 * air * [1.0, .7, .1, -.4][i] - (nod * 1.6 - climb * .30 * air) * .25 + br + pull + look.y * .16, nk[i], 0)
	b("head", -.10 * air + w * .34 - a * .16 + look.y * .30 + climb * .1, turn * .10 + look.x * .25, -turn * .10)
	b("jaw", .05 + sin(t * 1.5) * .02 + w * .22 + a * .78)
	# tail: chases the body, link by link
	ty[0] = lerpf(ty[0], -turn * .16 + sin(t * 1.1) * .06, 1.0 - exp(-dt * 7.0))
	tx[0] = lerpf(tx[0], climb * .20 - nod * 1.8 + .03 * sin(t * 1.7), 1.0 - exp(-dt * 7.0))
	for i in range(1, 6):
		var q := 1.0 - exp(-dt * (6.5 - i * .5))
		ty[i] = lerpf(ty[i], ty[i - 1] * 1.12, q)
		tx[i] = lerpf(tx[i], tx[i - 1] * 1.10, q)
	for i in 6:
		b("tail%d" % (i + 1), tx[i] - .03 * g, ty[i] + g * sin(t * .8 - i * .55) * .07, 0)
	# legs: tucked in the air, a diagonal walk on the ground
	walk += dt * sp * .85
	var go := clampf(sp / 3.0, 0, 1) * g
	var brace := clampf(-climb * 1.4, 0, 1) * air   # feet out to land
	for q in [["L", 0.0], ["R", PI]]:
		var f1: float = sin(walk + q[1])
		var f2: float = maxf(0.0, cos(walk + q[1]))
		var h1: float = sin(walk + q[1] + PI)
		var h2: float = maxf(0.0, cos(walk + q[1] + PI))
		b("fleg" + q[0], air * (1.15 - brace * 1.5) - f1 * .42 * go, 0, 0)
		b("fshin" + q[0], -air * (1.55 - brace * 1.2) - f2 * .75 * go, 0, 0)
		b("ffoot" + q[0], air * (1.0 - brace) + (f2 * .7 + f1 * .30) * go, 0, 0)
		b("leg" + q[0], air * (1.05 - brace * 1.15) - h1 * .40 * go, 0, 0)
		b("shin" + q[0], air * (.55 - brace * .5) + h2 * .55 * go, 0, 0)
		b("foot" + q[0], air * (.75 - brace * .6) + (h1 * .36 - h2 * .6) * go, 0, 0)


func mouth() -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(bi["head"]) * Vector3(0, -.05, .95)


func mouth_dir() -> Vector3:
	return (sk.global_transform.basis * sk.get_bone_global_pose(bi["head"]).basis * Vector3(0, -.12, 1)).normalized()


func seat() -> Vector3:   # between the shoulders
	return sk.global_transform * sk.get_bone_global_pose(bi["chest"]) * Vector3(0, .50, .10)
