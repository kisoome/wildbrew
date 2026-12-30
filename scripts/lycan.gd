extends Node3D
## Somebody becoming the wolf, and the wolf. There is no swap: a second body starts out the size and shape of the first one, joint for
## joint, grows its fur through the clothes, and then every bone in it goes where a wolf's bones go. Backwards is the same, quicker.
const FULL := 2.45         # when all of it is done
const BACK := 1.35
var own
var kin
var m: Node3D
var sk: Skeleton3D
var mt := {}               # part -> its paint
var t := 0.0
var dir := 1.0
var done := false
var time := 0.0
var bi := {}
var rest := {}
var from := {}             # where a person has the same joint
var pain := []
var said := {}
var gait := 0.0
var run_ := 0.0            # how much of it is on all fours
var dyes := []             # [paint, its own colour, how bright that was]
var gold := 0.0            # angry enough
var howl_ := 0.0
var leap_ := 0.0
## when each part comes through the skin, and when it starts to grow
const WHEN := {"arms": .30, "legs": .48, "body": .55, "pants": .55, "claws": .62, "jaw": .80, "eyes": .80, "mouth": .85, "teeth": .85, "hair": .85, "tail": .75}
## the hair it has: whatever is nearest to yours. Nobody else has any
const WIGS := {"hairs": [0, 7, 8, 9, 13, 17, 21, 25, 28], "hairl": [1, 10, 12, 14, 15, 16, 20, 22, 26, 27], "hairc": [3, 4, 18, 24], "hairp": [2, 5, 6, 11, 19, 23]}
const GROW := {"arm": [.62, 1.25], "body": [.80, 1.50], "leg": [.95, 1.55], "head": [.90, 1.45], "snout": [1.00, 1.70], "ear": [1.00, 1.45], "mane": [1.05, 1.65], "tail": [.90, 1.70], "hand": [.55, 1.35]}


func start(o, k) -> void:
	own = o
	kin = k
	m = G.model("lycan")
	add_child(m)
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		bi[n] = i
		rest[n] = sk.get_bone_rest(i).origin
		if own.bi.has(n) and own.rest.has(n):
			from[n] = own.rest[n]
	var l: Dictionary = own.LOOK.full(own.my_look())
	var fur := Color(String(own.LOOK.colour(l, "hairc")) if own.LOOK.colour(l, "hairc") != "" else "8a7a70").srgb_to_linear()
	fur = fur.lerp(Color(.30, .27, .25), .12)
	var cloth := Color(String(own.LOOK.colour(l, "pantsc")) if own.LOOK.colour(l, "pantsc") != "" else "4b3a5e").srgb_to_linear()
	for q in m.find_children("*", "MeshInstance3D", true, false):
		q.extra_cull_margin = 3.0
		for s in q.mesh.get_surface_count():
			var w: PackedStringArray = q.mesh.surface_get_material(s).resource_name.split(".")
			if w.size() > 1:
				var a = G.kind_mat(w[0]).duplicate()
				if a.next_pass:
					a.next_pass = a.next_pass.duplicate()
				q.set_surface_override_material(s, a)
				if WIGS.has(w[1]):
					if not int(l.hair) in WIGS[w[1]]:
						_dis(a, 1.0)
						continue
					var shade := fur.lerp(Color(.55, .52, .56), .22) if fur.get_luminance() < .10 else fur * .30      # a step away from the fur, or it cannot be told from it
					a.set_shader_parameter("dye", Vector4(shade.r, shade.g, shade.b, 1.0))
					dyes.append([a, shade, .55])
					a.set_shader_parameter("dye_ref", .62)
					a.set_shader_parameter("dissolve_col", Color(.55, .10, .06))
					mt["hair"] = a
					continue
				mt[w[1]] = a
				if w[1] in ["body", "jaw", "arms", "legs", "tail"]:
					a.set_shader_parameter("dye", Vector4(fur.r, fur.g, fur.b, 1.0))
					dyes.append([a, fur, 1.0])
					a.set_shader_parameter("dye_ref", .46 if w[1] == "tail" else .62)
				elif w[1] == "pants":
					a.set_shader_parameter("dye", Vector4(cloth.r, cloth.g, cloth.b, 1.0))
					a.set_shader_parameter("dye_ref", .25)
				a.set_shader_parameter("dissolve_col", Color(.55, .10, .06))
	_clothes_mine()
	if own.age_ < 1.0 or own.dead:      # you came in on it
		t = FULL
		_hide()
	else:
		visible = false      # not before its paint has been told how much of it there is


## copies of what they are wearing, so that it can come off this one alone
func _clothes_mine() -> void:
	pain.clear()
	for q in own.sk.get_children():
		if q is MeshInstance3D and q.mesh:
			for s in q.mesh.get_surface_count():
				var a = q.get_active_material(s)
				if a is ShaderMaterial:
					a = a.duplicate()
					if a.next_pass:
						a.next_pass = a.next_pass.duplicate()
					q.set_surface_override_material(s, a)
					a.set_shader_parameter("dissolve_col", Color(.55, .10, .06))
					pain.append([a, String(q.name) in ["w_face", "w_hair", "w_hats"]])


func back() -> void:
	dir = -1.0
	t = minf(t, BACK * 1.25)
	_clothes_mine()
	Sfx.at("growl", own.mid(), 0, 1.2)


static func _ease(a: float, b: float, x: float) -> float:      # there, a little past it, and there
	var u := clampf((x - a) / (b - a), 0, 1)
	return 1.0 + 2.4 * pow(u - 1.0, 3) + 1.4 * pow(u - 1.0, 2)


func _once(k: String, at: float) -> bool:
	if dir < 0 or said.has(k) or t < at:
		return false
	said[k] = true
	return t < at + .3


func _hide() -> void:
	for q in own.sk.get_children():
		if q is MeshInstance3D or q is BoneAttachment3D and String(q.name).begins_with("Crown"):
			q.visible = false


func _dis(a: ShaderMaterial, v: float) -> void:
	a.set_shader_parameter("dissolve", v)
	if a.next_pass is ShaderMaterial:
		a.next_pass.set_shader_parameter("dissolve", v)


func _process(dt: float) -> void:
	if own == null or not is_instance_valid(own):
		return
	dt *= G.ts
	time += dt
	howl_ = maxf(0.0, howl_ - dt)
	leap_ = maxf(0.0, leap_ - dt)
	var was := t
	t = clampf(t + dt * dir * (.74 if dir > 0 else 1.5), 0.0, FULL + .01)
	visible = not own.has_state("invis") or own != G.player
	if dir < 0 and t <= .25:
		own.restyle()
		queue_free()
		return
	if t < FULL or dir < 0:
		_change()
	elif was < FULL:
		for p in mt:
			_dis(mt[p], 0.0)
	if t > 1.12:
		_hide()
	_gild(dt)
	_pose(dt)


## fur is hair: when the hair would turn to gold, all of it does
func _gild(dt: float) -> void:
	var want := float(own.has_state("golden") and not own.dead)
	if gold == want:
		return
	if gold == 0.0 and t > 1.2:
		G.fx.dome(own.mid(), 3.4, Color("ffe23a"), .4)
		G.fx.ring(own.global_position, 5, "light", .5)
		Sfx.at("whoosh_big", own.mid(), 4, .8)
	gold = move_toward(gold, want, dt * (3.5 if want > 0 else 1.6))
	var c := Color("ffc93a").srgb_to_linear()
	for q in dyes:
		var d: Color = (q[1] as Color).lerp(Color(c.r * q[2], c.g * q[2], c.b * q[2]), smoothstep(0, 1, gold))
		q[0].set_shader_parameter("dye", Vector4(d.r, d.g, d.b, 1.0))


## what can be seen of it from outside
func _change() -> void:
	for p in mt:
		var u := clampf((t - WHEN[p]) / .34, 0, 1)
		_dis(mt[p], 1.0 - u if u < 1.0 else 0.0)
	for q in pain:
		_dis(q[0], smoothstep(.82, 1.10, t) if q[1] else smoothstep(.62, .95, t))
	if dir < 0 and t < 1.12:
		for q in own.sk.get_children():
			if q is MeshInstance3D and q.mesh:
				q.visible = true
	var p: Vector3 = own.mid()
	if _once("a", .02):
		Sfx.at("growl", p, 2, .8)
	if _once("b", .30):
		Sfx.at("bones", p, 1, .7)
		_scraps(p + G.rv(.3), 5)
	if _once("c", .62):
		Sfx.at("bones", p, 4, .55)
		_scraps(p, 14)
		G.fx.shake(.12, p)
	if _once("d", .95):
		Sfx.at("bones", p, 4, .45)
		Sfx.at("growl", p, 6, .55)
		_scraps(p + Vector3(0, .3, 0), 12)
		G.fx.shake(.18, p)
	if _once("e", 1.62):
		howl_ = .95
		Sfx.at("howl", p, 6, .9)
	if _once("f", 1.78):
		G.fx.shake(.40, p)
		G.fx.dust(own.global_position, .8)
		G.fx.ring(own.global_position, 6.0, "wind", .45)
	if dir < 0 and said.has("c") and t < 1.0:
		said.erase("c")
		Sfx.at("bones", p, 0, .8)
		G.fx.puffs(p, .6, "shadow", 5, .7, Color(.5, .45, .42))


## what they were wearing, and what is coming through it
func _scraps(p: Vector3, n: int) -> void:
	var l: Dictionary = own.LOOK.full(own.my_look())
	var c := []
	for k in ["topc", "pantsc", "topc"]:
		var h := String(own.LOOK.colour(l, k))
		c.append(Color(h) if h != "" else Color("6a5a78"))
	G.fx.burst(p, "earth", n, 5.5, .16, .9, -1, c)
	var f := String(own.LOOK.colour(l, "hairc"))
	G.fx.puffs(p, .45, "wind", int(n * .4), .8, Color(f if f != "" else "8a7a70").lightened(.1), .7, -.6)


func b(n: String, q: Quaternion) -> void:
	sk.set_bone_pose_rotation(bi[n], q)


static func e(x: float, y := 0.0, z := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(x, y, z))


func _pose(dt: float) -> void:
	var P: Skeleton3D = own.sk
	# first the person: doubled over, pulled back up, doubled over
	var hurt := smoothstep(0, .18, t) * (1.0 - smoothstep(1.45, 1.70, t)) if dir > 0 else 0.0
	var jerk := sin(t * 21.0) * .5 + sin(t * 34.0 + 1.0) * .5
	if hurt > 0:
		var w := hurt * .9
		for q in [["hips", e(.38, jerk * .06, 0)], ["chest", e(.62 + jerk * .08, jerk * .16, 0)], ["head", e(.10 + jerk * .22, jerk * .25, jerk * .14)], ["armR", e(-.65, -.35, .30 + jerk * .12)], ["foreR", e(-1.35 + jerk * .2, 0, .35)],
				["armL", e(-.55 + jerk * .1, .35, -.30)], ["foreL", e(-1.45 - jerk * .15, 0, -.35)], ["legL", e(-.42, 0, .18)], ["legR", e(-.30, 0, -.18)], ["shinL", e(.72)], ["shinR", e(.62)]]:
			P.set_bone_pose_rotation(own.bi[q[0]], P.get_bone_pose_rotation(own.bi[q[0]]).slerp(q[1], w))
	var beat := pow(maxf(0.0, sin(t * 11.0)), 3) * smoothstep(.02, .15, t) * (1.0 - smoothstep(.8, 1.1, t))
	if t < 1.2:      # things move under the skin
		for s in ["R", "L"]:
			P.set_bone_pose_scale(own.bi["arm" + s], Vector3.ONE * (1.0 + (.22 * beat + .18 * smoothstep(.1, .6, t)) * float(dir > 0)))
		P.set_bone_pose_scale(own.bi.head, Vector3.ONE * (1.0 - .06 * beat * float(dir > 0)))
	elif t < 1.35:
		for n in ["armR", "armL", "head"]:
			P.set_bone_pose_scale(own.bi[n], Vector3.ONE)
	# then the wolf, over the top of it
	var g := {}
	for k in GROW:
		g[k] = _ease(GROW[k][0], GROW[k][1], t)
	var thin := lerpf(.70, 1.0, g.body)      # everything hangs on the hips, so that is where the size is
	sk.set_bone_pose_scale(bi.hips, Vector3.ONE * thin)
	for n in from:
		var k: String = "arm" if n.left(3) in ["arm", "for"] else "hand" if n.left(4) == "hand" else "leg" if n.left(3) in ["leg", "shi", "foo"] else "head" if n == "head" else "body"
		if n in ["root", "tail1", "tail2", "tail3", "mane1", "mane2"]:
			continue
		var a: Vector3 = from[n]
		if n != "hips":
			a /= thin
		sk.set_bone_pose_position(bi[n], a.lerp(rest[n], g[k]))
	for s in ["R", "L"]:
		var bulge: float = sin(clampf((t - .55) / .8, 0, 1) * PI) * .25 * float(dir > 0)
		sk.set_bone_pose_scale(bi["arm" + s], Vector3.ONE * (1.0 + bulge))
		sk.set_bone_pose_scale(bi["hand" + s], Vector3.ONE * lerpf(.55, 1.0, g.hand))
		sk.set_bone_pose_scale(bi["ear" + s], Vector3.ONE * maxf(.05, g.ear))
	sk.set_bone_pose_scale(bi.snout, Vector3(lerpf(.6, 1.0, g.snout), lerpf(.6, 1.0, g.snout), maxf(.08, g.snout)))
	sk.set_bone_pose_scale(bi.mane1, Vector3.ONE * maxf(.15, g.mane))
	sk.set_bone_pose_scale(bi.tail1, Vector3.ONE * maxf(.05, g.tail))
	m.scale = Vector3.ONE * lerpf(1.0, 1.10, g.body)
	for n in from:      # it moves the way they move
		if n != "root":
			b(n, P.get_bone_pose_rotation(own.bi[n]))
	if from.has("hips"):      # crouch when they crouch
		var y: float = P.get_bone_pose_position(own.bi.hips).y - own.rest.hips.y
		sk.set_bone_pose_position(bi.hips, sk.get_bone_pose_position(bi.hips) + Vector3(0, y, 0))
	var wolf := clampf(g.body, 0, 1)
	var sp := Vector2(own.vel.x, own.vel.z).length()
	var up: bool = own.air or own.has_state("fly")      # flying close to the ground is still flying
	run_ = lerpf(run_, smoothstep(6.6, 8.2, sp) * float(not up and own.cast_t <= 0 and own.melee_t <= 0 and not own.steed.on()) * smoothstep(1.7, 2.2, t), minf(1, dt * 14))
	var run := run_
	var br := sin(time * 2.3)
	# loose arms, a back that is never quite straight, weight from one foot to the other
	var ease_ := wolf * (1.0 - run) * float(own.cast_t <= 0 and own.melee_t <= 0) * (1.0 - clampf(sp / 5.0, 0, 1)) * float(not up)
	if ease_ > .01:
		var sw := sin(time * .9)
		_to("chest", e(.13 + br * .025, sw * .07, 0), ease_)
		_to("hips", e(.05, sw * .04, sw * .02), ease_)
		_to("head", e(-.16 - br * .02, sw * .22, sw * .05), ease_ * .8)
		_to("armR", e(-.10 + br * .03, .1, .04), ease_); _to("armL", e(-.14 - br * .03, -.1, -.04), ease_)
		_to("foreR", e(-.34, 0, .06), ease_); _to("foreL", e(-.34, 0, -.06), ease_)
		_to("handR", e(-.10 + br * .08, 0, .12), ease_); _to("handL", e(-.10 - br * .08, 0, -.12), ease_)
		_to("legL", e(-.10, 0, .05), ease_); _to("legR", e(.02, 0, -.05), ease_); _to("shinL", e(.10), ease_); _to("shinR", e(.02), ease_)
	elif wolf > .5 and run < .5 and not up:
		_to("chest", sk.get_bone_pose_rotation(bi.chest) * e(.18), 1.0)
		_to("head", sk.get_bone_pose_rotation(bi.head) * e(-.16), 1.0)
	if own.lie > .01:      # nose first
		_to("head", sk.get_bone_pose_rotation(bi.head) * e(-.55 * own.lie), wolf)
	if run > .01:      # why use two when you have four
		gait += dt * (sp * .27 + 1.2) * TAU * .52
		var c := gait
		var stretch := sin(c)
		_to("hips", e(1.08 + stretch * .14, 0, 0), run)
		_to("chest", e(-.14 - stretch * .16, 0, 0), run)      # the shoulders up, and the head in front of them and over them
		_to("head", e(-1.08 + stretch * .06, 0, 0), run)
		sk.set_bone_pose_position(bi.head, sk.get_bone_pose_position(bi.head) + Vector3(0, .05, -.12) * run)
		for s in [["R", 0.0, 1.0], ["L", .55, -1.0]]:
			var f := sin(c + .6 + s[1])
			var h := sin(c + 3.5 + s[1])
			_to("arm" + s[0], e(-1.00 - f * .85, 0, .34 * s[2]), run)
			_to("fore" + s[0], e(-.25 - maxf(0.0, cos(c + .6 + s[1])) * .85, 0, .10 * s[2]), run)
			_to("hand" + s[0], e(-.35 + f * .35), run)
			_to("leg" + s[0], e(-.85 - h * .85, 0, 0), run)
			_to("shin" + s[0], e(.35 + maxf(0.0, -cos(c + 3.5 + s[1])) * .75), run)
			_to("foot" + s[0], e(-.15 + h * .30), run)
		sk.set_bone_pose_position(bi.hips, sk.get_bone_pose_position(bi.hips) + Vector3(0, (-.10 + .055 * cos(c + 1.2)) * run, -.18 * run))
		if fmod(c, TAU) < fmod(c - dt * (sp * .27 + 1.2) * TAU * .52, TAU):
			G.fx.dust(own.global_position, .9)
			Sfx.at("step", own.global_position, -4, .7)
	if leap_ > 0:      # both hands first, and everything else after them
		var u := smoothstep(0, .06, .46 - leap_) * smoothstep(0, .14, leap_)
		var rake := smoothstep(.30, .08, leap_)      # they come down together at the end
		_to("hips", e(.72), u); _to("chest", e(.10), u); _to("head", e(-.70), u)
		_to("armR", e(-2.15 + rake * 1.5, 0, -.30 + rake * .35), u); _to("armL", e(-2.45 + rake * 1.7, 0, .30 - rake * .35), u)
		_to("foreR", e(-.35 - rake * .4), u); _to("foreL", e(-.25 - rake * .4), u); _to("handR", e(.35 - rake * .7), u); _to("handL", e(.35 - rake * .7), u)
		_to("legR", e(.35), u); _to("legL", e(-.35), u); _to("shinR", e(.55), u); _to("shinL", e(.95), u); _to("footR", e(.5), u); _to("footL", e(.4), u)
	if howl_ > 0:      # and lets everybody know
		var u := smoothstep(0, .22, .95 - howl_) * smoothstep(0, .25, howl_)
		_to("hips", e(-.12), u); _to("chest", e(-.55 + jerk * .02), u); _to("head", e(-.75), u)
		_to("armR", e(.35, 0, -.55), u); _to("armL", e(.35, 0, .55), u); _to("foreR", e(-.55), u); _to("foreL", e(-.55), u)
		_to("legL", e(-.12, 0, .16), u); _to("legR", e(-.12, 0, -.16), u)
	b("snout", e(0))
	var mouth := .06 + .03 * br + .55 * smoothstep(0, .2, howl_) + .30 * float(own.melee_t > 0 or leap_ > 0) + .16 * run + .22 * hurt * maxf(0, jerk)
	b("jaw", e(mouth))
	var fl := pow(maxf(0.0, sin(time * 1.7)), 40)
	b("earR", e(-.25 * run - .2 * fl, 0, -.3 * fl)); b("earL", e(-.25 * run, 0, .25 * pow(maxf(0.0, sin(time * 1.3 + 2.0)), 40)))
	b("mane1", e(own.cape.x * .05, 0, own.cape.z * .06)); b("mane2", e(own.cape.x * .30 + br * .02 + .75 * run + .8 * own.trail, 0, own.cape.z * .25))      # (only long hair has anything on the second one)
	var wag := sin(time * 1.6)
	b("tail1", e(-.10 + own.cape.x * .45 - .75 * run - .95 * own.lie, wag * .14, 0)); b("tail2", e(own.cape.x * .2 + .1 * br, sin(time * 1.6 - .8) * .20, 0)); b("tail3", e(-.10 + .12 * sin(time * 2.0 - .9), sin(time * 1.6 - 1.6) * .28, 0))


func _to(n: String, q: Quaternion, w: float) -> void:
	b(n, sk.get_bone_pose_rotation(bi[n]).slerp(q, clampf(w, 0, 1)))


## somebody who looks just like this and does not move
func still(at: Node3D) -> void:
	var c: Node3D = m.duplicate()
	at.add_child(c)
	var s: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		s.set_bone_pose(i, sk.get_bone_pose(i))


func _exit_tree() -> void:
	if own and is_instance_valid(own) and own.sk:
		for n in ["armR", "armL", "head"]:
			own.sk.set_bone_pose_scale(own.bi[n], Vector3.ONE)
