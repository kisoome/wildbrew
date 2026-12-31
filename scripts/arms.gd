extends Node3D
## The second pair. Cut out of what you are wearing, skin, sleeves and all, and hung on a skeleton of their own a hand's width
## below the first, so that they bend where arms bend. Belongs to one wizard, yours or a friend's.
const KATA := preload("res://scripts/kata.gd")
const OFF := Vector3(0, -.070, -.055)      # where they grow, from where the others do
const BIG := 1.30        # and they are bigger than those
const JAB := [.05, .12, .19]      # after the swing: their left, their right, and both once more
var own
var sk: Skeleton3D
var done := false
var k := 0.0             # how much of them there is
var hot := 0.0
var h = null             # what they are holding up, if anything (see brace.gd)
var q := {}              # the rotations, as they are now
var sig := 0
var sig_t := 0.0
var todo := []
var skin_m: ShaderMaterial
var swing := -9.0
var last_m := 0.0
var palms := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      # your other hand, and these two
var glow := []


func _ready() -> void:
	skin_m = G.shader_mat("vein", {"amt": 0.0})
	sk = Skeleton3D.new()
	add_child(sk)
	for i in own.sk.get_bone_count():
		sk.add_bone(own.sk.get_bone_name(i))
	for i in own.sk.get_bone_count():
		sk.set_bone_parent(i, own.sk.get_bone_parent(i))
		sk.set_bone_rest(i, own.sk.get_bone_rest(i))
	for s in ["R", "L"]:
		q["arm" + s] = Quaternion.IDENTITY
		q["fore" + s] = Quaternion.IDENTITY


## what is being worn right now, one garment each time so that nothing stutters
func _sew(dt: float) -> void:
	sig_t -= dt
	if sig_t <= 0:
		sig_t = .25
		var l := []
		var x := own.sk.get_instance_id() as int
		for mi in own.mdl.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or mi.skin == null or not mi.visible or mi.get_node_or_null(mi.skeleton) != own.sk:
				continue
			l.append(mi)
			x = hash([x, mi.mesh.get_instance_id()])
		if x != sig:
			sig = x
			for c in sk.get_children():
				c.queue_free()
			todo = l
	while not todo.is_empty():
		var mi: MeshInstance3D = todo.pop_back()
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		var key := "more%d" % mi.mesh.get_instance_id()
		var fresh: bool = not G.fx.meshes.has(key)
		if fresh:
			G.fx.meshes[key] = _cut(mi)
		for c in G.fx.meshes[key]:
			var n := MeshInstance3D.new()
			n.mesh = c[0]
			n.skin = mi.skin
			sk.add_child(n)
			n.skeleton = NodePath("..")
			n.set_surface_override_material(0, mi.get_active_material(c[1]))
			n.material_overlay = skin_m
			n.extra_cull_margin = 1.0
		if fresh:
			break


## only the arms of it
func _cut(mi: MeshInstance3D) -> Array:
	var s: Skin = mi.skin
	var arm := PackedByteArray()
	arm.resize(s.get_bind_count())
	var any := false
	for i in s.get_bind_count():
		var nm: String = s.get_bind_name(i)
		if nm == "":
			nm = own.sk.get_bone_name(s.get_bind_bone(i))
		if nm.left(-1) in ["arm", "fore", "hand"]:
			arm[i] = 1
			any = true
	var out := []
	if not any:
		return out
	for sf in mi.mesh.get_surface_count():
		var A: Array = mi.mesh.surface_get_arrays(sf)
		if A[Mesh.ARRAY_BONES] == null or A[Mesh.ARRAY_INDEX] == null:
			continue
		var B: PackedInt32Array = A[Mesh.ARRAY_BONES]
		var W: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]
		var n: int = B.size() / A[Mesh.ARRAY_VERTEX].size()
		var on := PackedByteArray()
		on.resize(A[Mesh.ARRAY_VERTEX].size())
		var j := 0
		for v in on.size():
			var w := 0.0
			for e in n:
				if arm[B[j + e]]:
					w += W[j + e]
			j += n
			on[v] = 1 if w > .5 else 0
		var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
		var K := PackedInt32Array()
		for i in range(0, I.size(), 3):
			if on[I[i]] and on[I[i + 1]] and on[I[i + 2]]:
				K.append(I[i]); K.append(I[i + 1]); K.append(I[i + 2])
		if K.is_empty():
			continue
		A[Mesh.ARRAY_INDEX] = K
		var m := ArrayMesh.new()
		var f: int = mi.mesh.surface_get_format(sf)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, f & ~((1 << Mesh.ARRAY_FORMAT_CUSTOM_BASE) - 1) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		out.append([m, sf])
	return out


## which way something is, for somebody who only knows left, up and ahead
func _in(v: Vector3) -> Vector3:
	return own.mdl.global_basis.orthonormalized().inverse() * v


func _un() -> Quaternion:
	return (own.sk.get_bone_pose_rotation(own.bi.hips) * own.sk.get_bone_pose_rotation(own.bi.chest)).inverse()


## all of you, under it. Before the shoulders are spread
func before(dt: float) -> void:
	if h == null:
		return
	var e := minf(1.0, dt * 22.0)
	var d: Vector3 = _in(-h.way)
	var up := clampf(d.y, 0.0, 1.0)
	var push: float = h.go
	var buzz := Vector3(sin(own.t * 71.0), sin(own.t * 63.0 + 1.0), 0) * .02
	if h.state == 0:
		own.b("hips", .10 - up * .10, 0, 0, e)
		own.b("chest", lerpf(.34, -.10, up) - push * .25 + buzz.x, buzz.y, 0, e)
		own.b("head", lerpf(-.25, -.55, up), 0, 0, e)
		own._reach_to({"R": Vector3(-.13, .13, 0) + d * (.33 + .04 * push) + buzz, "L": Vector3(.13, .13, 0) + d * (.33 + .04 * push) - buzz, "Re": Vector3(-1, -.4, -.2), "Le": Vector3(1, -.4, -.2)}, e)
		var low := .10 - .10 * push
		for i in 4:
			var w := [Vector3(-.55, 0, .20), Vector3(.75, 0, 0), Vector3(.42, 0, -.20), Vector3(.50, 0, 0)][i] as Vector3
			own.b(["legL", "shinL", "legR", "shinR"][i], w.x * (1.0 - push * .35), w.y, w.z, e)
		own.pose_low = lerpf(own.pose_low, clampf(low, .02, .20), e)
	else:      # one, two, one, two
		var s := sin(own.t * 38.0)
		own.b("hips", .05, s * .25, 0, e)
		own.b("chest", .12 - up * .2, s * .55, 0, e)
		own.b("head", -.2 - up * .3, -s * .7, 0, e)
		var a := .12 + .30 * maxf(0.0, s)
		var c := .12 + .30 * maxf(0.0, -s)
		own._reach_to({"R": Vector3(-.12, .13, 0) + d * c, "L": Vector3(.12, .13, 0) + d * a, "Re": Vector3(-1, -.5, -.3), "Le": Vector3(1, -.5, -.3)}, minf(1.0, dt * 45.0))
	own.posed = true


## where one of these hands wants to be. [place, elbow, how fast]
func _goal(s: String) -> Array:
	var x := -1.0 if s == "R" else 1.0
	var out := Vector3(x, -1.1, -.15)
	var t: float = own.t + (.0 if s == "R" else 1.7)
	if h != null:
		var d: Vector3 = _in(-h.way)
		if h.state == 0:
			return [Vector3(x * .24, .04, 0) + d * (.33 + .04 * h.go) + Vector3(sin(t * 67.0), sin(t * 59.0), 0) * .008, Vector3(x, -.8, -.2), 22.0]
		var a := maxf(0.0, sin(own.t * 38.0 + (1.6 if s == "R" else 4.7)))
		return [Vector3(x * .17, .02, 0) + d * (.10 + .33 * a), Vector3(x, -.7, -.3), 60.0]
	var sw: float = own.t - swing      # their turn
	if sw < .36:
		var at_: Array = [JAB[0], JAB[2]] if s == "L" else [JAB[1], JAB[2]]
		for j in at_:
			var u: float = (sw - j) / .13
			if u > -.35 and u < 1.0:
				var d: Vector3 = _in((own.aim - own.mid()).normalized())
				var r := sin(PI * clampf(u, 0, 1))
				return [Vector3(x * lerpf(.20, .06, r), .02, lerpf(-.04, .02, r)) + d * .40 * r, Vector3(x, -.35, -.5), 55.0]
	if own.cast_t > 0:
		var d: Vector3 = _in((own.aim - own.mid()).normalized())
		match own.cast_k:
			"power", "crossed":
				return [Vector3(x * .27, .02 + .012 * sin(t * 31.0), .12), Vector3(x, -.35, -.4), 14.0]
			"raise":
				return [Vector3(x * .33, .30, .08), Vector3(x, -.2, -.3), 20.0]
			"spread", "flare":
				return [Vector3(x * .40, .04, .06), Vector3(x * .3, -.2, -1), 20.0]
			"cup":
				return [Vector3(x * .06 - .16, -.02 + x * .05, .04), Vector3(x, -.3, -.6), 20.0]
			_:
				return [Vector3(x * .21, .0, 0) + d * .34, Vector3(x, -.6, -.2), 26.0]
	var go := clampf(Vector2(own.vel.x, own.vel.z).length() / 7.0, 0.0, 1.0)
	if own.air or own.has_state("fly"):
		return [Vector3(x * .40, .10 + sin(t * 2.4) * .02, -.06), Vector3(x, -.8, -.5), 10.0]
	var ph := sin(own.step_ph) * x * go      # the other way round from the pair above
	# out to the sides and up, fists closed: whatever else you are doing, there are four of them
	return [Vector3(x * (.30 + .02 * sin(t * 1.9)), .23 + sin(t * 1.9) * .015 - .08 * go, .04 + ph * .10), out, 11.0]


func step(dt: float) -> void:
	var on: bool = own.has_state("arms") and not own.dead and own.form != "wolf"
	k = move_toward(k, 1.0 if on else 0.0, dt * (2.2 if on else 4.0))
	if k <= 0.0 and not on:
		done = true
		return
	_sew(dt)
	if own.melee_t > last_m + .1:
		swing = own.t
	last_m = own.melee_t
	hot = lerpf(hot, 1.0 if h != null else .55 if own.has_state("brawn") else .40, minf(1.0, dt * 5.0))
	skin_m.set_shader_parameter("amt", maxf(hot, (1.0 - k) * 1.2))
	visible = own.mdl.is_visible_in_tree()
	sk.global_transform = own.sk.global_transform
	for i in sk.get_bone_count():
		sk.set_bone_pose(i, own.sk.get_bone_pose(i))
	var un := _un()
	var g := BIG * k * (1.0 + .28 * sin(k * PI))      # they arrive with some enthusiasm
	for s in ["R", "L"]:
		var w := _goal(s)
		var o := {"rot": {}, "pos": {}}
		KATA._arm(o, s, un * (w[0] as Vector3) - OFF, un * (w[1] as Vector3))
		var e := 1.0 - exp(-dt * float(w[2]))
		for n in ["arm" + s, "fore" + s]:
			q[n] = (q[n] as Quaternion).slerp(o.rot[n], e).normalized()
			sk.set_bone_pose_rotation(own.bi[n], q[n])
		var a: int = own.bi["arm" + s]
		sk.set_bone_pose_position(a, own.sk.get_bone_pose_position(a) + OFF)
		sk.set_bone_pose_scale(a, Vector3.ONE * maxf(.01, g))
		sk.set_bone_pose_rotation(own.bi["hand" + s], Quaternion.IDENTITY)
	palms[0] = (own.sk.global_transform * own.sk.get_bone_global_pose(own.bi.handL)).origin
	palms[1] = (sk.global_transform * sk.get_bone_global_pose(own.bi.handR)).origin
	palms[2] = (sk.global_transform * sk.get_bone_global_pose(own.bi.handL)).origin


## your own feet while it lasts: under it, or behind it, and going the way it goes
func pin(p: Vector3) -> Vector3:
	var z: float = own.size
	var up := clampf(h.way.y * -1.0, 0.0, 1.0)
	var to: Vector3 = h.at + h.way * lerpf(.62, .30, up) * z - Vector3(0, lerpf(1.0, 1.72, up) * z, 0)
	var g: float = G.terrain.walk(to.x, to.z, to.y + 3.0)
	if to.y < g + .5:
		to.y = g
		own.air = false
	own.vel = Vector3.ZERO
	return p.lerp(to, 1.0 - exp(-get_physics_process_delta_time() * 26.0))


## they were not enough
func shatter() -> void:
	for i in 2:
		G.fx.burst(palms[1 + i], "fire", 26, 9, .4, .8)
		G.fx.streaks(palms[1 + i], "fire", 8, 16, .5, .4)
	Sfx.at("glass", own.mid(), 4, .8)
	k = 0.0
