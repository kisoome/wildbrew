extends "res://scripts/seals.gd"
## Pirates, swordsmen, one very tired explosion enthusiast, and everything with a saddle.
const EMBER := [Color(1, .94, .62), Color(1, .55, .10), Color(.92, .16, .03)]
const HAKI := [Color(1.5, .18, .30), Color("b80a28")]
var room_t := -9.0
var room_at := Vector3.ZERO


# ------------------------------------------------------------ rubber
func _iron(dark: bool) -> ShaderMaterial:   # your own hand, or the same hand once it has stopped being polite
	if dark:
		return G.shader_mat("toon", {"tint": Color(.10, .07, .13), "rim": 2.2, "spec_amt": 2.6, "spec_pow": 20.0})
	return G.shader_mat("toon", {"tint": own.kin.LOOK_skin(), "rim": .4})


func _fist_n(mat: Material, model := "knuckle") -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var m: MeshInstance3D = G.fx.mi(G.mesh(model), mat, Vector3.ZERO, n)
	mat.next_pass = G.outline()
	m.extra_cull_margin = 30
	n.set_meta("m", m)
	return n


## from your shoulder to wherever the hand has got to
func _arm(mat: Material) -> MeshInstance3D:
	var m: MeshInstance3D = G.fx.mi(_rod(), mat)
	m.extra_cull_margin = 80
	return m


func _stretch(arm: MeshInstance3D, a: Vector3, b: Vector3, w: float) -> void:
	var L := maxf(.05, a.distance_to(b))
	var d := (b - a) / L
	arm.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT) * Basis.from_scale(Vector3(w, w, L)), (a + b) * .5)


func _aimed(n: Node3D, d: Vector3, z: float) -> void:
	n.global_basis = Basis.looking_at(-d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT) * Basis.from_scale(Vector3.ONE * z)


func _shoulder() -> Vector3:
	return own.mid() + (_right(own.facing()) * .30 + Vector3(0, .22, 0)) * own.size


## wind it back, a very long way, and let it come round again
func _elephant(_f: Vector3, _a: Vector3) -> void:
	await _blow(.42)
	if not is_instance_valid(own) or own.dead:
		return
	var H := _balloon()
	own.cast_k = "gearwind"
	_snd("stretch", 3, .6)
	var t := 0.0
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var w := d
	_back_off(3.5, 1.5, 0.0, .8)
	while t < .55 and not own.dead:
		await frame()
		t += mine()
		own.cast_k = "gearwind"
		own.cast_n = .56
		own.cast_t = .4
		d = (own.aim_pos() - own.mid()).normalized()
		var u := smoothstep(0, .5, t)
		w = (_right(d) * .78 + Vector3(0, .62, 0) + d * .15).normalized()
		var o := _shoulder()
		var z := .3 + u * 3.0
		var p: Vector3 = o + w * (z * .72 + .25 + 3.4 * u)
		_balloon_set(H, p, w, z, u, o + w * (.1 + 1.1 * u), o + w * (.2 + 2.3 * u))      # out to the side, where everybody can see it, and it swells
		_shake(.1 * u)
		if randf() < .4:
			G.fx.bolt(p + G.rv(2.5 * u), p + G.rv(3.5 * u), "blood", .06, .12, 1, .3)
	if own.dead:
		_balloon_gone(H)
		return
	own.cast_k = "gearhit"
	own.cast_n = .5
	own.cast_t = .5
	_snd("whoosh_big", 7, .9)
	_say("BOOM!", 1.6)
	var a: Vector3 = H.n.global_position
	var e := ter.ray(own.mid() + d * 2.0, d, 30.0, false) as Vector3
	var c0 = mag.mark(own.mid() + d * 13.0, 11.0)
	if c0 and (c0.mid() - own.mid()).normalized().dot(d) > .8:
		e = c0.mid()
		d = (e - own.mid()).normalized()
	t = 0.0
	var seen := {}
	var was = own.mid() + d * 1.5
	while t < 1.0:
		await frame()
		t += tick() / .2
		var u := minf(1.0, t)
		var p := a.lerp(e, u * u)
		if (p - was).dot(d) > 1.2 or u >= 1.0 and p.distance_to(was) > .1:      # whatever is in its way gets it, wherever it was meant for
			_ram(seen, was, p, 3.4, 520, d, 46)
			was = p
		var k := w.slerp(d, smoothstep(0, .7, u)).normalized()
		var o := _shoulder()
		var q := p - k * 2.4
		_balloon_set(H, p, k, 3.3, 1.0, o + k * minf(1.5, o.distance_to(q) * .4), q - k * o.distance_to(q) * .4)
	_ink(e, [[2, Color(.05, .0, .02), Color(1, .95, .9), .07]])
	_snd("boom_l", 7, .8)
	_shake(1.0, e)
	G.fx.ripple = .008
	for i in 3:
		_hoop(e - d * i * 2.0, d, 1.5, 11 + i * 3, .5 + i * .1, Color(1, .92, .85), -8.0, .12)
	G.fx.boom(e, 6, "earth")
	G.fx.ring(ground(e), 15, "earth", .6, .16)
	ter.crater(e + d * 1.5, 7.0, 3.4)
	wor.hurt(e, 7.5, 620, "earth", d * 34)
	_fling(e, 16, 15, "earth")
	for c in foes(e, 7.0):
		if not seen.has(c):
			mag.strike(c, S("earth", 520), 1, d * 46 + Vector3(0, 13, 0))
	await _balloon_hold(H, .22)
	t = 0.0
	while t < 1.0 and is_instance_valid(own):   # and back it comes, like it was never anything
		await frame()
		t += tick() / .24
		var u := minf(1.0, t)
		var p := e.lerp(_shoulder() + d * .4, u)
		_balloon_set(H, p, d, lerpf(3.3, .25, u), 1.0 - u, _shoulder() + d * .2, p - d * 2.0 * (1.0 - u))
	_balloon_gone(H)


## a fist as wide as r going from a to b: houses, trees, people. Everybody once
func _ram(seen: Dictionary, a: Vector3, b: Vector3, r: float, dmg: float, d: Vector3, v: float) -> void:
	var L := a.distance_to(b)
	var n := int(ceil(L / (r * .8)))
	for i in n:
		var q := a.lerp(b, (i + 1.0) / n)
		if q.y - r < ter.h(q.x, q.z) + 7.0 or n < 3:
			wor.hurt(q, r, dmg, "earth", d * v * .6)
	for c in foes((a + b) * .5, L * .5 + r + 1.0):
		if not seen.has(c) and Geometry3D.get_closest_point_to_segment(c.mid(), a, b).distance_to(c.mid()) < r + c.rad:
			seen[c] = true
			mag.strike(c, S("earth", dmg), 1, d * v + Vector3(0, 13, 0))
			_hoop(c.mid(), d, .6, 6.0, .3, Color(1, .92, .85), 6.0, .14)


# ------------------------------------------------------------ that same arm, once it has been blown up like a balloon
## your sleeve, the arm that comes out of it, and what the hand has turned into
func _balloon() -> Dictionary:
	var q := _long_arm(_own_arms()[0])
	q.fist.visible = false
	var m: MeshInstance3D = G.fx.mi(G.fx.lathe("tube", func(_u): return 1.0, 1.0, 24, 56), G.shader_mat("longarm", {"skin": own.kin.LOOK_skin(), "spec_amt": .8, "spec_pow": 40.0}))
	m.material_override.next_pass = G.shader_mat("longarm_ink", {})
	m.custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)
	m.global_position = own.global_position
	var mt := _iron(false)
	_tuck(true, false)
	return {"q": q, "m": m, "mt": mt, "n": _fist_n(mt, "balled"), "skin": own.kin.LOOK_skin(), "last": []}


## p: where the fist is, d: where it points, z: how big, dark: how far it has turned. p1, p2: which way the arm goes to get there
## bite your own thumb and blow. The arm goes up like a balloon
func _blow(secs: float) -> void:
	var t := 0.0
	var k := 0
	while t < secs and is_instance_valid(own) and not own.dead:
		await frame()
		t += mine()
		own.cast_k = "blow"
		own.cast_n = .56
		own.cast_t = .4
		own.bare_t = own.t + .12
		var h: int = own.sk.find_bone("handR")
		var at_: Vector3 = (own.sk.global_transform * own.sk.get_bone_global_pose(h)).origin
		if t > .06:      # get the arm ready, one garment at a time, so that nothing stutters
			for mi in own.mdl.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh and mi.skin and mi.is_visible_in_tree() and not G.fx.meshes.has("arms%d" % mi.mesh.get_instance_id()):
					G.fx.meshes["arms%d" % mi.mesh.get_instance_id()] = _cut_arms(mi)
					break
		if t > .10 + k * .16:      # two good puffs
			k += 1
			_snd("inflate", 2, 1.3 - k * .15)
			G.fx.puffs(at_ + own.facing() * .1, .10, "wind", 3, .22, Color(.96, .98, 1.0), .7, -1.0)
			_hoop(at_, own.facing(), .05, .6, .18, Color(.95, .98, 1), 0.0, .16)
		own.sk.set_bone_pose_scale(h, Vector3.ONE * (1.0 + 1.3 * smoothstep(.1, secs, t) + .18 * sin(t * 40.0)))
	if is_instance_valid(own):
		own.sk.set_bone_pose_scale(own.sk.find_bone("handR"), Vector3.ONE)


func _balloon_set(H: Dictionary, p: Vector3, d: Vector3, z: float, dark: float, p1: Vector3, p2: Vector3) -> void:
	if not is_instance_valid(own):
		return
	_tuck(true, false)
	H.last = [p, d, z, dark, p1, p2]
	var o := _shoulder()
	var e := p - d * z * .72 + d.cross(_right(d if absf(d.y) < .95 else own.facing())) * -.02 * z
	H.n.global_position = p
	_aimed(H.n, d, z)
	H.mt.set_shader_parameter("tint", (H.skin as Color).lerp(Color(.10, .07, .13), smoothstep(.15, .6, dark)))
	H.mt.set_shader_parameter("rim", lerpf(.4, 2.2, dark))
	H.mt.set_shader_parameter("spec_amt", 1.3 * dark)
	var k: float = own.size
	_fling_arm(H.q, (p1 - o).normalized() * .46 * k, 1.0, 1.0)
	var s := _right(d if absf(d.y) < .95 else own.facing())
	var bu := fmod(own.t * 2.6, 1.0)      # and there goes another breath
	for mm in [H.m.material_override, H.m.material_override.next_pass]:
		for q in [["p0", H.q.a], ["p1", p1], ["p2", p2], ["p3", e], ["side_", s], ["r0", .055 * k], ["r1", maxf(.06 * k, z * .355)], ["swell", lerpf(1.35, 1.0, clampf((z - 3.3) / 7.7, 0, 1))], ["bu", bu], ["ba", lerpf(.05 * k, z * .17, bu) * sin(bu * PI) if dark < 1.0 else 0.0]]:
			mm.set_shader_parameter(q[0], q[1])
	H.m.material_override.set_shader_parameter("turn", lerpf(1.2, lerpf(.34, .13, clampf((z - 3.3) / 7.7, 0, 1)), dark))


## stay up there until it has landed
func _hang() -> void:
	if not ghost and "hover_t" in own:
		if own.hover_t <= 0:
			own.hover_y = own.global_position.y + 1.0
			own.vel.y = minf(own.vel.y, 6.0)
		own.hover_t = .2


func _balloon_hold(H: Dictionary, secs: float) -> void:
	var t := 0.0
	while t < secs and is_instance_valid(own):
		await frame()
		t += tick()
		own.cast_k = "gearhit"
		own.cast_n = .56
		own.cast_t = .4
		callv("_balloon_set", [H] + H.last)


func _balloon_gone(H: Dictionary) -> void:
	for n in [H.q.n, H.m, H.n]:
		n.queue_free()
	_tuck(false)


## as big as the island. No, bigger
func _skyfist(_f: Vector3, aim: Vector3) -> void:
	var g := ground(aim)
	_mood(Color(.16, .02, .05), .9, 4.5)
	_tone(Color(.95, .55, .55), .5, 3.5)
	_snd("storm", 4, .5)
	own.cast_k = "raise"
	own.cast_n = .56
	own.cast_t = .56
	const Z := 11.0
	_snd("whoosh_big", 3, 1.1)
	G.fx.dust(pp(), 3.0)
	G.fx.ring(pp(), 6, "earth", .4, .16)
	if not ghost and "vel" in own:      # straight up, and blow on the way
		if not own.air:                  # from the ground, the way down is part of the spell. From mid-air it saves nobody
			own.states["leapt"] = G.now + 8.0
		own.air = true
		own.vel = Vector3(own.vel.x * .3, 25.0, own.vel.z * .3)
	await _blow(.42)
	if not is_instance_valid(own) or own.dead:
		return
	var H := _balloon()
	var side := _right(_toward(g))
	var from := g + Vector3(0, 27, 0) - _toward(g) * 7 + side * 4   # over there, where you can watch it come
	_back_off(9.0, 2.6, 0.0, 2.0)
	var d := (g - from).normalized()
	var sh := G.fx.decal(g, 15, 0, "blood", 2.2, .5, 1.4, [Color(.5, .05, .1), Color(.16, .0, .03), Color(.02, .0, .01)]) as MeshInstance3D
	var t := 0.0
	var lk := 0.0
	var o := _shoulder()
	while t < 1.05 and not own.dead:   # up, and up, and then it blocks out the light
		await frame()
		if not is_instance_valid(own):
			return
		var dt := tick()
		t += dt; lk -= dt
		o = _shoulder()
		var u := smoothstep(0, .95, t)
		if u > .45:
			_hang()
		var mid_ := o + Vector3(0, 18, 0)
		var p := o.lerp(mid_, u).lerp(mid_.lerp(from, u), u)
		var w := Vector3.UP.slerp(d, smoothstep(.45, 1.0, u)).normalized()
		_balloon_set(H, p, w, lerpf(.3, Z, pow(smoothstep(.15, 1.0, u), 1.6)), u, o + Vector3(0, 1.0 + 10.0 * u, 0), p - w * (1.0 + 24.0 * u))
		own.cast_k = "gearwind"
		own.cast_n = .56
		own.cast_t = .35
		_shake(.25 * u, g)
		if lk <= 0 and u > .4:
			lk = .07
			G.fx.arc(G.fx.fork(p + G.rv(Z * .7), p + G.rv(Z * 1.6), 3, .26), .7, HAKI, .25, 0.0, .2)
	if own.dead:
		_balloon_gone(H)
		if is_instance_valid(sh):
			sh.queue_free()
		return
	own.cast_k = "gearhit"
	own.cast_n = .56
	own.cast_t = .56
	_snd("whoosh_big", 8, .35)
	var a: Vector3 = H.n.global_position
	var seen := {}
	var was := a
	t = 0.0
	while t < 1.0 and is_instance_valid(own):
		await frame()
		t += tick() / .38
		var u := minf(1.0, t)
		var p := a.lerp(g + Vector3(0, Z * .45, 0), u * u)
		if p.distance_to(was) > 5.0:
			_ram(seen, was, p, Z * .8, 850, d, 30)
			was = p
		o = _shoulder()
		_hang()
		own.cast_k = "gearhit"      # and stay in it until the thing has landed
		own.cast_t = .4
		_balloon_set(H, p, d, Z, 1.0, o + Vector3(0, 11, 0) + _toward(g) * 6.0 * u, p - d * 26.0)
	if is_instance_valid(sh):
		sh.queue_free()
	_ink(g, [[1, Color(1, 1, 1), Color(.12, .0, .02), .08], [2, Color(.10, .0, .02), Color(1, .3, .35), .08], [1, Color(1, .92, .9), Color(.4, .0, .05), .06]])
	_flash(Color(1, .5, .5), .5)
	_snd("nuke", 2, .7)
	_shake(1.0)
	G.fx.ripple = .014
	ter.crater(g, 17, 8.5, .22)
	G.fx.ring(g, 48, "earth", 1.2, .14)
	G.fx.ring(g, 30, "blood", .8, .2)
	var ps := []
	for i in 9:
		var w := i * TAU / 9
		ps.append_array(G.fx.fork(g + Vector3(0, 3, 0), ground(g + Vector3(cos(w), 0, sin(w)) * 34) + Vector3(0, 1, 0), 4, .2))
	G.fx.arc(ps, .55, HAKI, .7, .15, .2)
	_fling(g + Vector3(0, 3, 0), 34, 26, "earth", 1.1, 3.0)
	wor.scatter("p_stone0", g + Vector3(0, 3, 0), 50, 30, Vector3(0, 18, 0), 1.8, Color("9a8a78"))
	wor.hurt(g, 21, 900, "earth")
	wor.hit_builds(g, 30, 400, Vector3(0, 14, 0))
	for i in 16:
		var h := i * TAU / 16
		G.fx.puffs(ground(g + Vector3(cos(h), 0, sin(h)) * 17) + Vector3(0, 1.5, 0), 5.0, "earth", 5, 2.2, Color(.52, .45, .40), .5, .0)
	for c in foes(g + Vector3(0, 2, 0), 23):
		if not seen.has(c):
			mag.strike(c, S("earth", 850, 1, [], "metal"), clampf(1.25 - c.global_position.distance_to(g) / 27, .3, 1), (c.global_position - g).normalized() * 34 + Vector3(0, 20, 0))
	_hang()
	if "hover_t" in own and not ghost:
		own.hover_t = .5
	await _balloon_hold(H, .45)
	t = 0.0
	a = H.n.global_position
	while t < 1.0 and is_instance_valid(own):      # and it lets the air out
		await frame()
		t += tick() / .55
		var u := minf(1.0, t)
		o = _shoulder()
		var top := o + Vector3(0, 12, 0) + _toward(g) * 8.0
		var p := a.lerp(top, u).lerp(top.lerp(o + Vector3(0, .5, 0), u), u)
		var w := d.slerp(Vector3.UP, smoothstep(.1, .9, u)).normalized()
		_balloon_set(H, p, w, lerpf(Z, .25, sqrt(u)), 1.0 - u, o + Vector3(0, 1.0 + 16.0 * (1.0 - u), 0), p - w * 24.0 * (1.0 - u))
	_balloon_gone(H)


func _gatling(_f: Vector3, _a: Vector3) -> void:
	var A := _own_arms()
	var on := []      # seven of each arm, all of them yours
	for i in 14:
		var q := _long_arm(A[i % 2])
		q.t = fmod(i * .382, 1.0)
		q.off = Vector2(G.to(1.0), G.to(1.0))
		on.append(q)
	_tuck(true)
	var t := 0.0
	var hk := 0.0
	var beat := 0
	var d := Vector3.FORWARD
	while t < 2.6 and not own.dead:
		await frame()
		if not is_instance_valid(own):
			return
		var dt := mine()
		t += dt; hk -= dt
		own.cast_k = "push"
		own.cast_n = .56
		own.cast_t = .40
		_tuck(true)
		var o := _shoulder()
		d = (own.aim_pos() - o).normalized()
		var side := _right(d)
		var up := side.cross(d)
		var warm := minf(1.0, .35 + t * 1.6)      # it takes a moment to get going
		for q in on:
			q.t += dt / .21 * warm
			if q.t >= 1.0:
				q.t = fmod(q.t, 1.0)
				q.off = Vector2(G.to(1.0), G.to(1.0))
				q.far = randf_range(9.0, 13.5)
				_hoop(q.tip, d, .1, 1.1, .14, Color(1, .96, .88), 5.0, .20)
			var x: float = q.t
			var u := sin(PI * pow(x, .62))      # out like a shot, back like elastic
			_fling_arm(q, d * q.far + side * (q.off.x * 3.4 + (.8 if q.bone == "armR" else -.8)) + up * (q.off.y * 2.0 + .9), u, 1.25 + 1.5 * u)
		if hk <= 0:
			hk = .09
			var q := o + d * 8.5
			Sfx.at("hit", q, 0, randf_range(.9, 1.4))
			Sfx.at("stretch", o, -7, randf_range(1.7, 2.3))
			_shake(.16, o)
			wor.blunt = true
			for c in foes(q, 6.0):
				if (c.mid() - o).normalized().dot(d) > .75:
					mag.strike(c, S("metal", 40), 1, d * 3.0 + Vector3(0, 1.2, 0), true)
			beat += 1
			for i in 3:      # all the way out, not only where they end
				wor.hurt(o + d * (2.4 + (i * 2 + beat % 2) * 2.0), 2.6, 60, "metal", d * 9)
			wor.blunt = false
	for i in on.size():
		if i > 1:
			on[i].n.queue_free()
	if own.dead:
		on[0].n.queue_free(); on[1].n.queue_free()
		_tuck(false)
		return
	t = 0.0
	_snd("stretch", 3, .7)
	while t < 1.0 and not own.dead:      # both of them, all the way back
		await frame()
		t += mine() / .26
		own.cast_k = "wind"
		own.cast_n = .56
		own.cast_t = .45
		_tuck(true)
		d = (own.aim_pos() - _shoulder()).normalized()
		for i in 2:
			_fling_arm(on[i], -d * 1.6 + Vector3(0, .9, 0) + _right(d) * (3.0 if i == 0 else -3.0), smoothstep(0, 1, t), 1.0 + t * .8)
	own.cast_k = "blast"      # and both at once
	own.cast_n = .56
	own.cast_t = .56
	_snd("whoosh_big", 4, 1.2)
	var o2 := _shoulder()
	var hit := false
	t = 0.0
	while t < 1.0 and is_instance_valid(own):
		await frame()
		t += mine() / .42
		_tuck(true)
		var u := smoothstep(0, .26, t) * (1.0 - smoothstep(.45, 1.0, t))
		for i in 2:
			_fling_arm(on[i], d * 14.0 + _right(d) * (.75 if i == 0 else -.75), u, 1.0 + u * 3.2)
		if t > .26 and not hit:
			hit = true
			var e := o2 + d * 14
			for i in 3:
				wor.hurt(o2 + d * (2.5 + i * 3.0), 2.4, 420, "metal", d * 30)
			_hoop(e, d, .8, 9, .45, Color(1, .95, .85), 12.0, .13)
			G.fx.boom(e, 5, "earth")
			Sfx.at("boom_l", e, 5, 1.1)
			_shake(.8, e)
			ter.crater(ground(e), 4, 1.6)
			wor.hurt(e, 5, 420, "metal", d * 30)
			for c in foes(o2 + d * 10, 7.5):
				if (c.mid() - o2).normalized().dot(d) > .7:
					mag.strike(c, S("metal", 330), 1, d * 50 + Vector3(0, 10, 0))
	on[0].n.queue_free(); on[1].n.queue_free()
	_tuck(false)


# ------------------------------------------------------------ your own arms, longer
## what your two arms are made of right now: skin, sleeves, gloves and all. [right, left], each {limb, fist, bone}
func _own_arms() -> Array:
	var out := [{"limb": [], "fist": [], "bone": "armR"}, {"limb": [], "fist": [], "bone": "armL"}]
	for mi in own.mdl.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin == null or not mi.is_visible_in_tree():
			continue
		var key := "arms%d" % mi.mesh.get_instance_id()
		if not G.fx.meshes.has(key):
			G.fx.meshes[key] = _cut_arms(mi)
		for q in G.fx.meshes[key]:      # [which arm, limb or fist, mesh, surface]
			var mt: Material = mi.get_active_material(q[3])
			out[q[0]][q[1]].append([q[2], mt])
	return out


func _cut_arms(mi: MeshInstance3D) -> Array:
	var sk: Skin = mi.skin
	var of := {}      # bind -> [arm, is it the hand]
	var at_ := [{}, {}]
	for i in sk.get_bind_count():
		var nm: String = sk.get_bind_name(i)
		if nm == "":
			nm = own.sk.get_bone_name(sk.get_bind_bone(i))
		for s in 2:
			var c: String = "RL"[s]
			if nm in ["arm" + c, "fore" + c, "hand" + c]:
				of[i] = [s, nm.begins_with("hand")]
				at_[s][nm.left(-1)] = sk.get_bind_pose(i).affine_inverse().origin
	var res := []
	if of.is_empty():
		return res
	for sf in mi.mesh.get_surface_count():
		var A: Array = mi.mesh.surface_get_arrays(sf)
		if A[Mesh.ARRAY_BONES] == null or A[Mesh.ARRAY_INDEX] == null:
			continue
		var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
		var B: PackedInt32Array = A[Mesh.ARRAY_BONES]
		var W: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]
		var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
		var n := B.size() / V.size()
		var kind := PackedInt32Array()      # 0 body, 1/2 right limb and hand, 3/4 left
		kind.resize(V.size())
		var wh := PackedInt32Array()      # which of those each bone stands for
		wh.resize(sk.get_bind_count())
		for i in of:
			wh[i] = 1 + of[i][0] * 2 + (1 if of[i][1] else 0)
		var i0 := 0
		for v in V.size():
			var limb := 0.0
			var hand := 0.0
			var side := 0
			for j in n:
				var o := wh[B[i0 + j]]
				if o == 0:
					continue
				if o & 1:
					limb += W[i0 + j]
				else:
					hand += W[i0 + j]
				side = (o - 1) >> 1
			i0 += n
			if limb + hand > .5:
				kind[v] = 1 + side * 2 + (1 if hand > limb else 0)
		var J := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]      # corners of each piece
		for i in range(0, I.size(), 3):
			var k0 := kind[I[i]]
			if k0 == 0:
				continue
			var k1 := kind[I[i + 1]]
			var k2 := kind[I[i + 2]]
			var s0 := (k0 - 1) >> 1
			if k1 == 0 or k2 == 0 or (k1 - 1) >> 1 != s0 or (k2 - 1) >> 1 != s0:
				continue
			var q0 := s0 * 2 + (1 if k0 & 1 == 0 or k1 & 1 == 0 or k2 & 1 == 0 else 0)
			J[q0].append_array(I.slice(i, i + 3))
		for s in 2:
			if not (at_[s].has("arm") and at_[s].has("hand")):
				continue
			var a: Vector3 = at_[s].arm
			var h: Vector3 = at_[s].hand
			var L := a.distance_to(h)
			var bs := Basis.looking_at((a - h) / L, Vector3.UP if absf((h - a).normalized().y) < .95 else Vector3.BACK).inverse()      # +z runs down the arm
			for part in 2:
				var map := {}
				var ix := PackedInt32Array()
				var vv := PackedVector3Array()
				var nn := PackedVector3Array()
				var from := PackedInt32Array()
				var K: PackedInt32Array = J[s * 2 + part]
				for i in range(0, K.size(), 3):
					for j in 3:
						var v := K[i + j]
						if not map.has(v):
							map[v] = vv.size()
							from.append(v)
							var p := bs * (V[v] - (h if part == 1 else a))
							if part == 0:
								p.z = clampf(p.z / L, 0.0, 1.0)      # what sits on the shoulder stays there
							vv.append(p)
							var nr := bs * N[v]
							if part == 0:
								nr = Vector3(nr.x, nr.y, nr.z * L).normalized()
							nn.append(nr)
						ix.append(map[v])
				if ix.is_empty():
					continue
				var R := []
				R.resize(Mesh.ARRAY_MAX)
				R[Mesh.ARRAY_VERTEX] = vv
				R[Mesh.ARRAY_NORMAL] = nn
				R[Mesh.ARRAY_INDEX] = ix
				if A[Mesh.ARRAY_COLOR] != null:
					var cc := PackedColorArray()
					for v in from:
						cc.append(A[Mesh.ARRAY_COLOR][v])
					R[Mesh.ARRAY_COLOR] = cc
				if A[Mesh.ARRAY_TEX_UV] != null:
					var uu := PackedVector2Array()
					for v in from:
						uu.append(A[Mesh.ARRAY_TEX_UV][v])
					R[Mesh.ARRAY_TEX_UV] = uu
				var m := ArrayMesh.new()
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, R)
				res.append([s, "fist" if part == 1 else "limb", m, sf])
	return res


func _long_arm(A: Dictionary) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var limb := Node3D.new()
	var fist := Node3D.new()
	n.add_child(limb)
	n.add_child(fist)
	for q in [[A.limb, limb], [A.fist, fist]]:
		for m in q[0]:
			var k: MeshInstance3D = G.fx.mi(m[0], m[1], Vector3.ZERO, q[1])
			k.extra_cull_margin = 20
	return {"n": n, "limb": limb, "fist": fist, "bone": A.bone, "t": 0.0, "off": Vector2.ZERO, "far": 11.0, "tip": own.mid(), "a": own.mid()}


## v: how far out and which way, u: how much of that, z: how big the fist gets
func _fling_arm(q: Dictionary, v: Vector3, u: float, z: float) -> void:
	var sk: Skeleton3D = own.sk
	var g := sk.global_transform
	var k := g.basis.get_scale().y
	var a := g * sk.get_bone_global_pose(sk.find_bone(q.bone)).origin
	var to := v * maxf(u, .03)
	var L := maxf(.25 * k, to.length())
	var d := v.normalized()
	var b := Basis.looking_at(-d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT)
	q.limb.global_transform = Transform3D(b * Basis.from_scale(Vector3(k * .9, k * .9, L)), a)
	q.fist.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * k * z), a + d * L)
	q.tip = a + d * L
	q.a = a


## put the arms you were born with away while the long ones are out
func _tuck(on: bool, both := true) -> void:
	if not is_instance_valid(own) or not is_instance_valid(own.sk):
		return
	for nm in ["armR", "armL"]:
		own.sk.set_bone_pose_scale(own.sk.find_bone(nm), Vector3.ONE * (.001 if on and (both or nm == "armR") else 1.0))
	own.bare_t = own.t + .12 if on else 0.0


## three swords, one of them between the teeth, and a clear run
func _oni(_f: Vector3, _a: Vector3) -> void:
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	d.y = clampf(d.y, -.5, .5)
	d = d.normalized()
	own.cast_k = "blades"
	own.cast_n = .56
	own.cast_t = .56
	_snd("metal", 2, 1.5)
	_mood(Color(.05, .16, .10), .5, 1.8)
	await G.wait(.22)
	if own.dead:
		return
	_snd("shing", 5, .8)
	_snd("slash", 2, .8)
	_snd("whoosh_big", 5, 1.5)
	var a: Vector3 = own.mid()
	var tr = G.fx.trail(own.hand_at, "nature", 1.2, 16, .30, false, [Color(1.6, 1.9, 1.7), Color("5affa0"), Color("0a8a4a")])
	own.vel = d * 74
	own.air = true
	own.push_t = own.t + .24
	own.ghost_t = maxf(own.ghost_t, .5)
	var t := 0.0
	while t < .24 and not own.dead:
		await frame()
		t += mine()
	own.vel = d * 9
	var b: Vector3 = own.mid()
	if is_instance_valid(tr):
		tr.dead = true
	own.cast_k = "swept"
	own.cast_n = .56
	own.cast_t = .56
	await G.wait(.20)   # nothing happens. Then it all does
	_snd("metal", 4, 2.0)
	_ink((a + b) * .5, [[2, Color(.0, .05, .03), Color(.7, 1, .82), .07]])
	_shake(.6)
	var m := (a + b) * .5
	var L := maxf(6.0, a.distance_to(b))
	var side := _right(d)
	var hit := []
	for i in 3:
		var ax: Vector3 = [(side + Vector3(0, .75, 0)).normalized(), (side - Vector3(0, .75, 0)).normalized(), side][i]
		for q in 3:
			_cut(m + d * (q - 1) * L * .33, ax, 13, .20, .34, Color("2ae07a"))
	for c in foes(m, L * .5 + 3.0):
		if Geometry3D.get_closest_point_to_segment(c.mid(), a, b + d * 2).distance_to(c.mid()) < 3.0 + c.rad:
			hit.append(c)
			wor.edge = wor.halves.plane(c.mid(), (side + Vector3(0, .5, 0)).normalized().cross(d))
			mag.strike(c, S("metal", 430), 1, d * 10 + Vector3(0, 12, 0))
			wor.edge = null
			G.fx.burst(c.mid(), "blood", 20, 9, .26, .6)
	for i in 5:
		var q := a.lerp(b, i / 4.0)
		wor.swipe(wor.halves.plane(q, Vector3.UP), q, 3.2, 420, d * 5, true)
		if i % 2 == 0:
			ter.carve([ground(q - side * 3 - d * 2), ground(q), ground(q + side * 3 + d * 2)], .35, 1.5)
	var tw: Node3D = G.fx.tornado(3.4, 11, "nature", [Color(1.5, 1.8, 1.6), Color("4ae08a"), Color("0a7a44")])
	tw.global_position = ground(m)
	t = 0.0
	while t < 1.1:   # what is left of it goes up
		await frame()
		t += tick()
		tw.scale = Vector3.ONE * maxf(.01, smoothstep(0, .25, t) * (1.0 - smoothstep(.75, 1.1, t)))
	tw.queue_free()


# ------------------------------------------------------------ the rest of the crew
func _firefist(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "wind"
	own.cast_n = .56
	own.cast_t = .56
	_snd("fire", 5, .8)
	_mood(Color(.45, .15, .02), .5, 2.2)
	for i in 6:
		_lobe(own.hand(), .5 + i * .10, EMBER, .5, G.rv(1.5), 0, .3)
		await G.wait(.05)
	if own.dead:
		return
	own.cast_k = "thrust"
	own.cast_n = .56
	own.cast_t = .56
	_snd("whoosh_big", 6, .7)
	_snd("fire", 8, .5)
	_shake(.5)
	var o: Vector3 = own.mid()
	var d: Vector3 = (own.aim_pos() - o).normalized()
	var n := _fist_n(G.shader_mat("spirit", {"col": Color("ff6a14"), "hot": Color(1.9, 1.6, .7), "foot": -20.0, "power": 1.5}))
	(n.get_meta("m") as MeshInstance3D).material_override.next_pass = null
	var hot := _flame_m([Color(1.9, 1.6, .8), Color("ff8a1a"), Color("e02a08")])
	var t := 0.0
	var tk := 0.0
	while t < 1.35:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var z := lerpf(1.0, 3.6, smoothstep(0, .35, t))
		var p := o + d * (2.0 + t * 44)
		if t > .05 and _wall(p, d, z):
			_breach(p, d, z)
			break
		p.y = maxf(p.y, ter.walk(p.x, p.z, p.y) + z * .5)
		n.global_position = p
		_aimed(n, d, z)
		n.get_meta("m").material_override.set_shader_parameter("amt", 1.0 - smoothstep(1.1, 1.35, t))
		hot.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, -d)) * Basis.from_scale(Vector3(z * .95, z * 2.0, z * .95)), p + d * z * .55)
		if tk <= 0:
			tk = .05
			for i in 3:   # and everything behind it is still coming
				_lobe(p - d * (z * 1.2 + i * 2.4) + G.rv(z * .4), z * randf_range(.45, .75), EMBER, randf_range(.6, 1.1), Vector3(0, 2, 0) + d * 12, 0, .6)
			G.fx.light(p, Color("ff9a3a"), 28, 9, .2)
			G.fx.streaks(p, "fire", 5, 22, .8, .3, d)
			var g := ground(p)
			if p.y - g.y < z * 1.4:
				ter.daub(g, z * 1.2, 0, 1.0)
				ter.crater(g, z * .9, .4, .1)
			wor.hurt(p, z + .6, 220, "fire", d * 16)
			for c in foes(p, z + 1.0):
				mag.strike(c, S("fire", 88), 1, d * 24 + Vector3(0, 6, 0), true)
	var e := n.global_position
	n.queue_free()
	hot.queue_free()
	if e.y - ground(e).y < 9.0:
		_inferno(ground(e), 6, EMBER, 2.4, false)
	G.fx.boom(e, 5.5, "fire")
	Sfx.at("boom_l", e, 4, 1.0)
	wor.hurt(e, 7, 320, "fire", d * 14)
	for c in foes(e, 7):
		mag.strike(c, S("fire", 240), 1, d * 20 + Vector3(0, 12, 0))


## punch the air hard enough and it turns out to be glass
func _quake(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "guard"
	own.cast_n = .56
	own.cast_t = .56
	_snd("rubble", 3, .6)
	await G.wait(.24)
	if own.dead:
		return
	own.cast_k = "thrust"
	own.cast_n = .56
	own.cast_t = .56
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var p: Vector3 = own.mid() + d * 2.2
	var side := _right(d)
	var up := side.cross(d)
	_snd("glass", 7, .6)
	_snd("ice", 4, .5)
	_snd("boom_l", 6, .6)
	_ink(p, [[1, Color(1, 1, 1), Color(.05, .08, .12), .07]])
	_shake(1.0)
	G.fx.ripple = .012
	var ps := []
	for i in 13:   # cracks, hanging in nothing
		var a := i * TAU / 13 + G.to(.16)
		var q := p
		var pts := PackedVector3Array([p])
		var r := 0.0
		var L := randf_range(3.6, 7.0)
		while r < L:
			var st_ := randf_range(.5, 1.1)
			r += st_
			a += G.to(.34)
			q += (side * cos(a) + up * sin(a)) * st_ - d * .12
			pts.append(q)
			if randf() < .42:
				var w := a + (1.0 if randf() < .5 else -1.0) * randf_range(.6, 1.1)
				var k := PackedVector3Array([q])
				for j in 3:
					k.append(k[-1] + (side * cos(w) + up * sin(w)) * randf_range(.4, .8))
				ps.append([k, .55, 0.0, 1.0])
		ps.append([pts, 1.0, 0.0, 1.0])
	for ring in 2:   # and across, like a web
		var pts := PackedVector3Array()
		for i in 15:
			var a := i * TAU / 14
			pts.append(p + (side * cos(a) + up * sin(a)) * (1.3 + ring * 1.5) * randf_range(.8, 1.2))
		ps.append([pts, .6, 0.0, 1.0])
	G.fx.arc(ps, .13, [Color(1.8, 1.9, 2.0), Color("d8f0ff")], 1.1, .08, .02)
	var bub: MeshInstance3D = _ball(G.shader_mat("hole", {"mode": 1.0, "col": Color("e8f6ff"), "strength": 1.6}), p)
	bub.scale = Vector3.ONE * .1
	var tw := create_tween()
	tw.tween_property(bub, "scale", Vector3.ONE * 5, .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(bub, "scale", Vector3.ONE * .01, .25)
	tw.tween_callback(bub.queue_free)
	await G.wait(.16)
	_panes(p, 5, 30, [Color(1.4, 1.5, 1.6), Color(.75, .9, 1.0)])
	_snd("nuke", -2, 1.1)
	var hit := []
	var x := 3.0
	var gd := _toward(own.aim_pos())
	var gs := _right(gd)
	var o := pp()
	while x < 64:   # the ground gets the news a moment later
		var w := 4.0 + x * .30
		var c := o + d * x
		var g := ground(c)
		var near: bool = c.y - g.y < w
		if near:
			ter.crater(g, w * .55, 1.6, .06)
			for s in [-1, 1]:
				var q := ground(g + gs * s * w * .6)
				ter.crater(q, w * .4, 1.0, .06)
				G.fx.dust(q, 2.6)
				wor.scatter("p_stone0", q, 3, 8, Vector3(0, 13, 0) + d * 9, .8, Color("a8a090"))
			G.fx.puffs(g + Vector3(0, 1, 0), 2.6, "earth", 5, 1.3, Color(.60, .54, .46), .8, .0)
			if int(x) % 3 == 0:
				_roots(g, [atan2(gd.z, gd.x) + G.to(1.2), atan2(gd.z, gd.x) - G.to(1.2)], 4, 3.0, .05, .5)
		if int(x) % 2 == 0:
			_hoop(c, d, w * .5, w * 1.5, .35, Color("e8f6ff"), 10.0, .08)
		wor.hurt(c, w, 420, "earth", d * 26 + Vector3(0, 8, 0))
		wor.hit_builds(c, w, 260, d * 14 + Vector3(0, 6, 0))
		_shake(.5, c)
		for f in foes(c, w + 1.5):
			if not hit.has(f):
				hit.append(f)
				mag.strike(f, S("earth", 420), clampf(1.15 - x / 90, .4, 1), d * 34 + Vector3(0, 14, 0))
				if not ghost:
					f.put("stag", .8)
		x += 5.0
		await G.wait(.035)


## inside the blue dome everything is where the surgeon says it is. Cast once to open it, and again to operate
func _room(_f: Vector3, aim: Vector3) -> void:
	const R := 20.0
	if room_t > G.now:
		if not ghost:
			free = true
		var o := room_at
		var c = mag.mark(aim, 7.0)
		if c == null or c.mid().distance_to(o) > R + 2:
			c = mag.mark(own.mid() + (aim - own.mid()).normalized() * 9.0, 9.0)
		own.cast_k = "sweep"
		own.cast_n = .46
		own.cast_t = .46
		if c == null or pp().distance_to(o) > R + 2:
			_snd("zip", -2, 1.2)
			_cut(aim, (_right(own.facing()) + Vector3(0, .4, 0)).normalized(), 7, .10, .25, Color("5ad8ff"))
			wor.swipe(wor.halves.plane(aim, Vector3.UP), aim, 3.0, 420, Vector3.ZERO, true)
			return
		_swap(c)
		_snd("slash", 4, 1.4)
		await G.wait(.06)
		if is_instance_valid(c):
			var p: Vector3 = c.mid()
			var ax := Vector3(G.to(1), G.to(.8), G.to(1)).normalized()
			_cut(p, ax, 9, .14, .3, Color("5ad8ff"))
			wor.edge = wor.halves.plane(p, ax.cross((p - own.mid()).normalized()))
			mag.strike(c, S("metal", 150, 1, [], "arcane"), 1, Vector3(0, 5, 0))
			wor.edge = null
		return
	var o := pp()
	own.states["room"] = G.now + 14.0
	room_at = o
	room_t = G.now + 14.0
	own.cast_k = "palmdown"
	_snd("water", 2, .5)
	_snd("domain", 0, 1.7)
	if own == G.player:
		free = true   # each cut is free. The room itself is not
		if not G.rules.mana:
			own.mana = maxf(0.0, own.mana - 40.0)
		_toast("Cast again to trade places and cut", Color("a8ecff"))
		get_tree().create_timer(14.0, false).timeout.connect(func():
			for s in G.bar:
				if s != null and s.leg == "room" and is_instance_valid(own):
					own.cds[s.id] = own.t + (.25 if G.rules.cool else float(s.cd)))
	var b := _ball(G.shader_mat("room", {"col": Color("4ab8ff"), "hot": Color("d8f6ff")}), o)
	b.extra_cull_margin = 30
	for i in 3:
		_hoop(o + Vector3(0, .4 + i, 0), Vector3.UP, 1, R * 1.05, .5 + i * .08, Color("8ae0ff"), 0.0, .08)
	var t := 0.0
	while t < 14.0 and not own.dead:
		await frame()
		t += tick()
		var z := R * smoothstep(0, .45, t) * (1.0 - smoothstep(13.7, 14.0, t))
		b.scale = Vector3.ONE * maxf(.01, z)
	own.states.erase("room")
	room_t = -9.0
	b.queue_free()


## you just look at them
func _conqueror(_f: Vector3, _a: Vector3) -> void:
	_snd("haki", 7, 1.0)
	var o: Vector3 = own.mid()
	_ink(o, [[2, Color(.05, .0, .02), Color(1, .25, .35), .08], [1, Color(1, .9, .9), Color(.2, .0, .03), .05]])
	_tone(Color(.80, .45, .55), .6, 1.4)
	_mood(Color(.18, .0, .05), .7, 2.0)
	_shake(.8)
	G.fx.ripple = .012
	var bub: MeshInstance3D = _ball(G.shader_mat("hole", {"mode": 1.0, "col": Color("ff5a7a"), "strength": 1.4}), o)
	bub.extra_cull_margin = 60
	bub.scale = Vector3.ONE
	var tw := create_tween()
	tw.tween_property(bub, "scale", Vector3.ONE * 44, .7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(bub.material_override, "shader_parameter/strength", 0.0, .7)
	tw.tween_callback(bub.queue_free)
	for c in foes(o, 44):
		if ghost:
			continue
		if c.kind == "player":
			c.put("stag", .9)
			c.put("slow", 4)
			c.put("sunder", 5)
		elif "maxhp" in c and c.maxhp < 480 and not c.d.get("boss", false):   # out cold
			c.put("shock", 7)
			c.put("sunder", 7)
		else:
			c.put("slow", 6)
			c.put("sunder", 6)
		mag.strike(c, S("shadow", 60), 1, (c.mid() - o).normalized() * 8)
	for w in 7:
		var ps := []
		for i in 6:
			var v := G.rv().normalized()
			v.y = absf(v.y) * .8
			ps.append_array(G.fx.fork(o + v * randf_range(1, 3), o + v * randf_range(6, 15), 3, .26))
		G.fx.arc(ps, .26, HAKI, .26, 0.0, .2)
		G.fx.arc(ps, .11, [Color(.03, .0, .01), Color(.05, .0, .01)], .28, 0.0, .2)
		G.fx.ring(pp(), 12 + w * 5, "blood", .5, .1)
		if w < 3:
			ter.crater(ground(pp() + _disc(7)), 1.6, .6)
		wor.scatter("p_stone0", ground(pp() + _disc(8)) + Vector3(0, .2, 0), 3, 2, Vector3(0, 7, 0), .4, Color("a8a090"))
		await G.wait(.09)


# ------------------------------------------------------------ other people's swords
## a black moon with a red edge, swung
func _crescent(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "heft"
	own.cast_n = .56
	own.cast_t = .56
	_snd("shadow", 3, .8)
	for i in 5:
		G.fx.burst(own.hand(), "blood", 5, 4, .24, .3, -1, [Color(.2, .0, .03), Color(.05, .0, .02), Color(.6, .0, .05)])
		_glints(own.hand_at, 2.0, 3, Color(1.4, .2, .25), .2, .014)
		await G.wait(.045)
	if own.dead:
		return
	own.cast_k = "cleft"
	own.cast_n = .46
	own.cast_t = .46
	_snd("slash", 7, .6)
	_snd("whoosh_big", 5, .9)
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	_ink(own.mid() + d * 2, [[2, Color(.03, .0, .01), Color(1, .22, .28), .06]])
	var n := Node3D.new()
	add_child(n)
	var tilt := -.45
	for i in 3:
		var m: MeshInstance3D = G.fx.mi(G.fx.crescent(), _plain([Color(1.6, .25, .30), Color(.85, .02, .08), Color(.02, .0, .01)][i]), Vector3(0, 0, -.10 * i), n)
		m.scale = Vector3.ONE * [1.05, 1.16, .96][i]
		m.position.y = [.0, -.012, .02][i]
		(m.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		m.extra_cull_margin = 20
	var side := _right(d)
	var up := side.cross(d)
	var ax := (side * sin(-tilt) + up * cos(tilt)).normalized()   # the long way of it: nearly upright
	# the mesh lies in x-z with its tips along x, and its back towards -z: tips along ax, back forwards
	n.global_basis = Basis(ax, d.cross(ax) * -1.0, -d).orthonormalized()
	if n.global_basis.determinant() < 0:
		n.global_basis = Basis(ax, d.cross(ax), -d)
	n.global_basis = Basis(ax, .62) * n.global_basis      # turned a little, or whoever swung it would only see its edge
	var p: Vector3 = own.mid() + d * 2
	var t := 0.0
	var ck := 0.0
	var hit := []
	while t < 1.5:
		await frame()
		var dt := tick()
		t += dt; ck -= dt
		p += d * dt * 54
		var z := lerpf(3.4, 8.0, smoothstep(0, .4, t)) * (1.0 - smoothstep(1.3, 1.5, t))
		n.global_position = p
		n.scale = Vector3.ONE * maxf(.01, z)
		if ck <= 0:
			ck = .035
			G.fx.burst(p - d * 2 + ax * G.to(z), "blood", 4, 3, .34, .5, -1, [Color(.35, .0, .05), Color(.05, .0, .02), Color(.02, .0, .01)])
			G.fx.light(p, Color("ff2a3a"), 14, 5, .15)
			var pl: Vector4 = wor.halves.plane(p, ax.cross(d).normalized())
			for c in foes(p, z + 1.0):
				if not hit.has(c) and absf((c.mid() - p).dot(ax.cross(d).normalized())) < 1.6 + c.rad:
					hit.append(c)
					wor.edge = pl
					mag.strike(c, S("shadow", 340, 1, [], "metal"), 1, d * 16 + Vector3(0, 6, 0))
					wor.edge = null
			wor.swipe(pl, p, z, 420, d * 7, true)
			var g := ground(p)
			if p.y - g.y < z and p.distance_to(own.mid()) > 7.0:      # not under your own feet
				ter.carve([g - d * 2.0, g, ground(g + d * 2.0)], .7, 2.6)
				G.fx.dust(g, 1.4)
	n.queue_free()
	G.fx.boom(p, 4, "blood", "shadow")


## hold it up, let the light gather, and bring it down on the whole horizon
func _promise(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(GOLD[0]), Vector3.ZERO, b).scale = Vector3.ONE * .4
	_glow(GOLD[1], 1.3, 1.9, b).scale = Vector3.ONE * 2.2
	var bl := _blade_of_light()
	var mk := [0.0]
	var at_ := func() -> Vector3: return own.mid() + Vector3(0, 1.35 * own.size, 0) + own.facing() * .15
	var each := func(u: float, dt: float) -> void:
		mk[0] -= dt
		_mood(Color(.30, .26, .10), .6 * u, .4)
		_tone(Color(1.05, .98, .72), .4 * u, .3)
		_back_off(5.0 * u, .3)
		_lay(bl, b.global_position, Vector3.UP, 3.0 + 34.0 * u * u, .12 + .40 * u)
		if mk[0] <= 0:
			mk[0] = .06
			for i in 3:   # out of the grass, slowly at first
				var p := ground(pp() + _disc(12))
				G.fx.burst(p + Vector3(0, .3, 0), "light", 2, 1.2, .16, 1.6, -1, [Color(1.9, 1.8, 1.2), Color("ffe88a"), Color("ffc83a")])
				_mote(b, p - b.global_position, "light", .8, .10)
	var z: float = await _gather("promise", 2.2, "raise", b, at_, .30, GOLD[1], each)
	if z < 0:
		_unlay(bl)
		return
	b.queue_free()
	own.cast_k = "cleft"
	own.cast_n = .7
	own.cast_t = .7
	_snd("ray", 8, .75)
	_snd("choir", 4, 1.0)
	_snd("whoosh_big", 7, .6)
	var o: Vector3 = own.mid() + Vector3(0, 1.0, 0)
	var L := 12.0 + 26.0 * z
	var t := 0.0
	while t < 1.0:
		await frame()
		t += tick() / .20
		var d: Vector3 = (own.aim_pos() - o).normalized()
		var u := minf(1.0, t)
		_lay(bl, o, Vector3.UP.slerp(d, u * u).normalized() if d.y < .98 else d, L, .16 + .45 * z)
	_unlay(bl)
	_flash(Color(1, .96, .75), .35)
	if z > .5:
		_ink(own.mid() + own.facing() * 3, [[1, Color(1, .99, .88), Color(.25, .16, .0), .08], [3, Color(1, .85, .3), Color(.22, .12, .0), .07]])
	_back_off(5.0, 2.6, 1.0, 1.0)
	_shake(1.0)
	_mood(Color(.50, .42, .14), .6, 3)
	_torrent({"R": 1.4 + z * 2.0, "life": 1.0 + z * 1.2, "cols": [Color(2.0, 1.95, 1.5), Color("ffe88a"), Color("ffb82a")], "el": "light", "dot": 80 + 90 * z, "end": 300 + 700 * z, "k": 6.0 + 11.0 * z, "turn": 3.0, "pose": "blast"})


func _blade_of_light() -> Array:
	var tube: Mesh = G.fx.lathe("kame", func(_u): return 1.0, 1.0, 36, 40)
	var l := []
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(tube, G.shader_mat("beam", {"veil": float(i), "hot": Color(1, 1, 1), "mid": GOLD[1], "edge": GOLD[2]}))
		m.extra_cull_margin = 80
		l.append(m)
	return l


func _lay(l: Array, o: Vector3, d: Vector3, L: float, w: float) -> void:
	var b := Basis(Quaternion(Vector3.UP, d)) if d.y > -.999 else Basis(Vector3.RIGHT, PI)
	for i in 2:
		var ww := w * (1.0 + i * 1.5)
		l[i].global_transform = Transform3D(b * Basis.from_scale(Vector3(ww, L, ww)), o)
		l[i].material_override.set_shader_parameter("len", L)
		l[i].material_override.set_shader_parameter("noz", 1.0)
		l[i].material_override.set_shader_parameter("thin", .5)


func _unlay(l: Array) -> void:
	for m in l:
		m.queue_free()


## everything the king owns, a piece at a time, through forty golden doors
func _treasury(_f: Vector3, _a: Vector3) -> void:
	_mood(Color(.34, .24, .06), .6, 4.5)
	_snd("legend", 0, .8)
	_snd("choir", 1, 1.1)
	var doors := []
	for i in 14:
		var a := (i + .5) / 14.0
		var row := i % 3
		var off := Vector3((a - .5) * 15.0, 1.8 + row * 1.9 + sin(a * PI) * 1.6, -2.2 - row * .5)
		var m := _portal(.95 + .15 * (i % 2), "light", .0, 1.2)
		m.material_override.set_shader_parameter("hot", Color(1.9, 1.7, 1.0))
		m.material_override.set_shader_parameter("mid", Color("ffd05a"))
		m.material_override.set_shader_parameter("deep", Color("c8781a"))
		doors.append([m, off])
	var stock := []
	for i in 4:
		stock.append(["sword", "held4", "held5", "sword"][i])
	var t := 0.0
	var tk := .45
	var k := 0
	while t < 3.6 and not own.dead:
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		own.cast_k = "folded"
		own.cast_n = .56
		own.cast_t = .42
		var f: Vector3 = own.facing()
		var side := _right(f)
		var g: Vector3 = own.aim_pos()
		for q in doors:
			var p: Vector3 = own.mid() + side * q[1].x + Vector3(0, q[1].y, 0) + f * q[1].z
			q[0].global_position = p
			var v := (g - p).normalized()
			var z: float = q[0].scale.x
			q[0].global_basis = Basis(Quaternion(Vector3.UP, v)) * Basis.from_scale(Vector3.ONE * z)
		while tk <= 0 and t < 3.3:
			tk += .052
			var q: Array = doors[(k * 5) % 14]
			k += 1
			var c = mag.mark(g + _disc(5), 5.0) if k % 2 == 0 else null
			_ware(q[0].global_position, c.mid() if c else ground(g + _disc(4.5)), stock[k % 4], k)
	for q in doors:
		G.fx.tween_mat(q[0].material_override, "open", 1.0, .02, .3)
		G.fx.free_later(q[0], .32)


func _ware(a: Vector3, e: Vector3, what: String, i: int) -> void:
	var h := Node3D.new()
	add_child(h)
	var m := MeshInstance3D.new()
	m.mesh = G.mesh("sword")
	h.add_child(m)
	m.material_override = G.fx.gold_mat() if i % 3 == 0 else null
	m.scale = Vector3.ONE * randf_range(1.0, 1.5)
	m.rotation = Vector3(PI / 2, 0, randf() * TAU)   # point first
	_hoop(a, e - a, .2, 1.3, .22, Color("ffe07a"), 0.0, .2)
	if i % 2 == 0:
		Sfx.at("metal", a, -6, randf_range(1.5, 2.0))
	_dart(a, (a + e) * .5, e, clampf(a.distance_to(e) / 95.0, .05, .6), "light", .32, GOLD, _stuck_in, h)


func _stuck_in(p: Vector3) -> void:
	G.fx.boom(p, 1.7, "light")
	ter.crater(p, 1.5, .5)
	wor.hurt(p, 2.0, 150, "metal")
	if randf() < .4:
		mag.spike("sword", ter.surf(p) - Vector3(0, .5, 0), 1.3, 2.0, Vector3(G.to(.4), 0, G.to(.4)))
	for c in foes(p, 2.1):
		mag.strike(c, S("metal", 52), 1, (c.mid() - pp()).normalized() * 5 + Vector3(0, 2, 0), true)


## two lines, a lot of gas, and no plan for the landing
func _gear(_f: Vector3, aim: Vector3) -> void:
	var e := aim
	if own.mid().distance_to(e) > 62:
		e = own.mid() + (e - own.mid()).normalized() * 62
	_snd("metal", 0, 1.8)
	_snd("whoosh", 3, 1.6)
	own.set_meta("gear", int(own.get_meta("gear", 0)) + 1)
	var me: int = own.get_meta("gear")
	var mt := G.shader_mat("toon", {"tint": Color(.22, .22, .26), "spec_amt": 2.0})
	var l := [_arm(mt), _arm(mt)]
	var hook := []
	for i in 2:
		hook.append(e + _right((e - own.mid()).normalized()) * (.9 if i else -.9))
	var t := 0.0
	var hit := []
	var gk := 0.0
	own.air = true
	own.vel.y = maxf(own.vel.y, 5.0)
	while t < 1.7 and not own.dead and int(own.get_meta("gear")) == me:
		await frame()
		if not is_instance_valid(own):
			break
		var dt := mine()
		t += dt; gk -= dt
		var u := minf(1.0, t / .10)
		var side := _right(own.facing())
		for i in 2:
			var a: Vector3 = own.global_position + (Vector3(0, .85, 0) + side * (.28 if i else -.28)) * own.size
			_stretch(l[i], a, a.lerp(hook[i], u), .022)
		if u < 1.0:
			continue
		var v: Vector3 = e + Vector3(0, 1.2, 0) - own.mid()
		if v.length() < 3.4:
			own.vel = own.vel * .8 + Vector3(0, 7.5, 0)
			break
		own.air = true
		own.push_t = own.t + .1
		own.vel = own.vel.lerp(v.normalized() * 40.0, minf(1.0, dt * 6.5))
		if gk <= 0:
			gk = .05
			G.fx.puffs(own.global_position + Vector3(0, .8, 0) - own.vel.normalized() * .6, .45, "wind", 2, .6, Color(.92, .94, .96), .2, .0)
			for c in foes(own.mid(), 2.6):   # anybody in the way gets both blades
				if not hit.has(c):
					hit.append(c)
					_cut(c.mid(), (side + Vector3(0, .5, 0)).normalized(), 5, .10, .22, Color("e8f0ff"))
					_cut(c.mid(), (side - Vector3(0, .5, 0)).normalized(), 5, .10, .22, Color("e8f0ff"))
					Sfx.at("slash", c.mid(), 4, 1.3)
					wor.edge = wor.halves.plane(c.mid(), Vector3.UP)
					mag.strike(c, S("metal", 125), 1, own.vel.normalized() * 6 + Vector3(0, 4, 0))
					wor.edge = null
	for m in l:
		m.queue_free()


## once a day. You will need a lie-down afterwards
func _oneaday(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(2.0, 1.2, .8)), Vector3.ZERO, b).scale = Vector3.ONE * .5
	_glow(Color("ff5a2a"), 1.6, 1.9, b).scale = Vector3.ONE * 2.6
	var c := [Color(1.9, 1.5, 1.0), Color("ff5a2a"), Color("c80a2a")]
	var rings := []
	for i in 6:
		rings.append(_seal([7.0, 10.0, 5.0, 12.0, 7.5, 3.6][i], [c[0], [Color("ff7a2a"), Color("ff3a4a")][i % 2]], .5 - .22 * i, float(i % 2 == 0)))
	var spot := [own.aim_pos()]
	var at_ := func() -> Vector3: return own.mid() + Vector3(0, 1.5 * own.size, 0)
	var each := func(u: float, dt: float) -> void:
		spot[0] = (spot[0] as Vector3).lerp(own.aim_pos(), minf(1, dt * 4))
		var g := ground(spot[0])
		for i in 6:   # a tower of wheels over whoever it is
			var on := smoothstep(i * .13, i * .13 + .2, u)
			rings[i].material_override.set_shader_parameter("amt", on)
			_face(rings[i], g + Vector3(0, 2.0 + i * 5.2, 0), Vector3(.02, 1, .01), [7.0, 10.0, 5.0, 12.0, 7.5, 3.6][i] * (1.6 - .6 * on))
		_mood(Color(.34, .04, .05), .85 * u, .4)
		_tone(Color(1.15, .6, .5), .5 * u, .3)
		_back_off(2.5 + 6.0 * u, .3)
		if randf() < .5:
			_mote(b, G.rv().normalized() * 6, "fire", .5, .2)
	var z: float = await _gather("oneaday", 3.0, "raise", b, at_, .32, Color("ff8a5a"), each)
	if z < 0:
		for m in rings:
			m.queue_free()
		return
	b.queue_free()
	z = maxf(.2, z)
	own.cast_k = "point"
	own.cast_n = .7
	own.cast_t = .7
	var g := ground(spot[0])
	_snd("time", 0, .6)
	for m in rings:
		var tw := create_tween()
		tw.tween_property(m, "scale", m.scale * .15, .25).set_ease(Tween.EASE_IN)
		tw.tween_callback(m.queue_free)
	_beamlet(g + Vector3(0, 90, 0), g, .5, [Color(2, 1.8, 1.5), Color("ff7a3a")], .5)
	await G.wait(.32)   # the pause is the important part
	_ink(g, [[1, Color(1, 1, .95), Color(.2, .02, .0), .08], [3, Color(1, .5, .1), Color(.18, .0, .02), .08], [1, Color(1, .95, .8), Color(.5, .05, .0), .06]])
	_flash(Color(1, .85, .6), .8)
	_snd("nuke", 4, .75)
	_snd("boom_l", 8, .4)
	_mood(Color(.55, .20, .05), .8, 6)
	G.main.sky.part(18.0)
	var R := 7.0 + 14.0 * z
	_orb(g + Vector3(0, R * .25, 0), R, [Color(2.0, 1.7, 1.2), Color("ffa03a"), Color("ff3a1a")], "fire", 350 + 1150 * z)
	_inferno(g, R * .75, BURN, 7.0, true)
	for i in 3:
		_hoop(g + Vector3(0, 4 + i * 6, 0), Vector3.UP, R * .4, R * (3.4 + i), 1.1 + i * .2, Color("ffb06a"), 4.0, .10)
	var rr := R
	while rr < R * 3.2:
		rr += 7
		G.fx.ring(g, rr, "fire", .5, .1)
		wor.hit_builds(g, rr, 160, Vector3(0, 8, 0))
		wor.wipe(g, rr - 7, rr) if not ghost else null
		for q in foes(g, rr):
			if q.global_position.distance_to(g) > rr - 7:
				mag.strike(q, S("wind", 40), 1, (q.global_position - g).normalized() * 24 + Vector3(0, 10, 0), true)
		await G.wait(.05)
	if not ghost and not own.dead and z > .5:
		own.put("slow", 4.0)
		_toast("You could really use a nap", Color("ffb890"))


## a river with teeth
func _riverwyrm(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "seal"
	own.cast_n = .56
	own.cast_t = .56
	_snd("water", 6, .5)
	_snd("roar", 3, .6)
	_mood(Color(.05, .20, .42), .6, 4.5)
	var c := [Color(.72, 1.0, 1.25), Color("2f9ae6"), Color("0f3f9c")]
	var o := ground(pp() + own.facing() * 4.0 + _right(own.facing()) * 5.5)
	G.fx.boom(o, 2.6, "water")
	G.fx.ring(o, 6, "water", .5, .2)
	G.fx.burst(o, "water", 40, 13, .4, .9)
	var n := Node3D.new()
	add_child(n)
	n.global_position = o
	var hd := MeshInstance3D.new()
	hd.mesh = G.mesh("tidehead")
	hd.material_override = G.shader_mat("crystal", {"tint": Color("5ac0f8"), "emit": .42, "spec_amt": 2.4, "rim": 1.4})
	hd.extra_cull_margin = 10
	n.add_child(hd)
	hd.scale = Vector3.ONE * 1.9
	for e in [-1, 1]:
		G.fx.mi(G.fx.sphere(), _plain(Color(2.0, 1.8, .9)), Vector3(.33 * e, .30, .26) * 1.9, n).scale = Vector3(.09, .10, .16)
	var tl := Node3D.new()
	n.add_child(tl)
	tl.position = Vector3(0, 0, -1.6)
	var tr = G.fx.trail(tl, "water", 2.0, 60, 1.25, true, c)
	var tr2 = G.fx.trail(tl, "water", 1.2, 56, 1.15, true, [Color(1.2, 1.5, 1.7), Color("7fd4ff"), Color("2f9ae6")])
	var d := (Vector3.UP * 1.6 + own.facing()).normalized() as Vector3
	var t := 0.0
	var tk := 0.0
	var hit := {}
	while t < 4.2:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var p := n.global_position
		var g: Vector3 = own.aim_pos()
		var q = mag.mark(g, 6.0)
		if q:
			g = q.mid()
		var w := (g - p).normalized()
		var far := p.distance_to(g)
		w = (w + Vector3(sin(t * 5.2) * .5, cos(t * 4.4) * .34 + (.3 if far > 16 else 0.0), cos(t * 5.2) * .5) * clampf(far / 18.0, .15, 1.0)).normalized()
		d = d.slerp(w, minf(1.0, dt * (5.5 if t > .35 else 1.5))).normalized()
		p += d * dt * 27
		if t > .7 and ter.open(p + Vector3(0, .8, 0) + Vector3(d.x, 0, d.z).normalized() * 1.9) < .1:
			_breach(p, d, 2.6, 4.0)      # it goes through rock, not over it, and that is the end of it
			break
		p.y = maxf(p.y, ter.walk(p.x, p.z, p.y) + .9)
		n.global_position = p
		n.look_at(p - d, Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT)
		n.scale = Vector3.ONE * smoothstep(0, .3, t)
		if tk <= 0:
			tk = .07
			G.fx.burst(p - d * 2, "water", 8, 6, .3, .6)
			if ter.h(p.x, p.z) > p.y - 3:
				ter.crater(ground(p), 2.4, .4, .1)
			wor.hurt(p, 2.8, 200, "water", d * 14)
			for e in foes(p, 3.2):
				if G.now - hit.get(e, -9.0) > .45:
					hit[e] = G.now
					mag.strike(e, S("water", 145), 1, d * 22 + Vector3(0, 9, 0))
					G.fx.boom(e.mid(), 2.6, "water")
					Sfx.at("splash", e.mid(), 5, .8)
	var e := n.global_position
	for x in [tr, tr2]:
		if is_instance_valid(x):
			x.dead = true
	n.queue_free()
	G.fx.boom(e, 6, "water")
	Sfx.at("splash", e, 8, .5)
	G.fx.ring(ground(e), 12, "water", .7, .2)
	ter.pour(ground(e), 3.2, .9, d * 3)
	for q in foes(e, 7):
		mag.strike(q, S("water", 220), 1, (q.mid() - e).normalized() * 14 + Vector3(0, 13, 0))
		if not ghost:
			q.put("wet", 6)


## the whole night sky, out of the end of a stick, for as long as you can stand it
func _cometstream(_f: Vector3, _a: Vector3) -> void:
	var c := [Color(1.7, 1.9, 2.0), Color("6ac8ff"), Color("2a4ae8")]
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(c[0]), Vector3.ZERO, b).scale = Vector3.ONE * .5
	_glow(c[1], 1.5, 1.9, b).scale = Vector3.ONE * 2.4
	var s1 := _seal(1.0, c, .6, 1.0)
	var s2 := _seal(1.0, c, -.9, 0.0)
	var at_ := func() -> Vector3: return own.mid() + (own.facing() * 1.1 + Vector3(0, .15, 0)) * own.size
	var each := func(u: float, _dt: float) -> void:
		var d: Vector3 = (own.aim_pos() - b.global_position).normalized()
		for m in [s1, s2]:
			m.material_override.set_shader_parameter("amt", smoothstep(0, .3, u))
		_face(s1, b.global_position + d * .7, d, .4 + u * 2.4)
		_face(s2, b.global_position + d * 1.5, d, .3 + u * 1.5)
		_mood(Color(.04, .08, .34), .8 * u, .4)
		if randf() < .4:
			_mote(b, G.rv().normalized() * 5, "ice", .5, .14)
	var z: float = await _gather("cometstream", 1.6, "push", b, at_, .34, c[1], each)
	if z < 0:
		s1.queue_free(); s2.queue_free()
		return
	b.queue_free()
	G.main.sky.starry(6.0)
	_snd("ray", 7, .9)
	_snd("shadow", 0, 1.4)
	_flash(Color(.7, .85, 1), .25)
	_back_off(3.0, 3.0, 1.0, .5)
	var life := 1.2 + z * 2.2
	_torrent({"R": .8 + z * 1.2, "life": life, "cols": c, "el": "ice", "dot": 48 + 42 * z, "end": 120 + 240 * z, "k": 4.0 + 5.0 * z, "turn": 4.0, "coil": Color(.9, 1.1, 2.0), "far": 120.0})
	var t := 0.0
	while t < life and not own.dead:
		await frame()
		t += tick()
		var o: Vector3 = at_.call()
		var d: Vector3 = (own.aim_pos() - o).normalized()
		_face(s1, o + d * .5, d, .4 + z * 2.4)
		_face(s2, o + d * 1.4, d, .3 + z * 1.6)
		if randf() < .5:
			var q := o + d * randf_range(5, 50)
			G.fx.burst(q + G.rv(2), "light", 2, 5, .22, .7, 1, [Color(1.8, 1.9, 2.0), Color("a8e0ff"), Color("5a7aff")])
	for m in [s1, s2]:
		G.fx.tween_mat(m.material_override, "amt", 1.0, 0.0, .3)
		G.fx.free_later(m, .32)


# ------------------------------------------------------------ things with a saddle
func _ridedragon(_f: Vector3, _a: Vector3) -> void:
	_snd("horn", 0, .8)
	_snd("wings", 3, .7)
	_mood(Color(.40, .16, .04), .4, 2)
	own.steed.call_up("dragon", 75)


func _ridewolf(_f: Vector3, _a: Vector3) -> void:
	_snd("howl", 3, .9)
	own.steed.call_up("wolf", 150)


func _ridetoad(_f: Vector3, _a: Vector3) -> void:
	_snd("pop", 4, .6)
	own.cast_k = "slam"
	G.fx.boom(pp() + Vector3(0, 1, 0), 3.0, "wind")
	own.steed.call_up("toad", 150)


func _ridecloud(_f: Vector3, _a: Vector3) -> void:
	_snd("chime", 2, 1.2)
	own.steed.call_up("cloud", 150)
