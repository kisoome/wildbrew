extends "res://scripts/storms.gd"
## Somebody else's eyes. One pair sees what you are about to do, and does it first. The other pair only has to be looked at.
const NO_APE := ["mirroreye"]      # two mirrors facing each other; everything else can be done by anybody who saw it
var peek := {}      # while your eyes are open: when the button was last felt, and what they are busy with


func touch(id: String) -> void:
	super(id)
	if peek.has("H") and id == "mirroreye":      # the button is still down, whatever it is being used for at the moment
		peek.seen = Time.get_ticks_msec()
		if peek.id != "" and hold.get("id", "") == peek.id:
			hold["seen"] = Time.get_ticks_msec()


## two red points where the eyes are, for everybody else to worry about
func _red_eyes() -> Array:
	var l := []
	for s in [-1.0, 1.0]:
		var n := Node3D.new()
		add_child(n)
		_ball(_plain(Color(2.4, .25, .2)), Vector3.ZERO, n).scale = Vector3.ONE * .020
		_glow(Color("ff2a1a"), 1.4, 1.9, n).scale = Vector3.ONE * .13
		n.set_meta("s", s)
		l.append(n)
	return l


func _put_eyes(l: Array) -> void:
	var sk: Skeleton3D = own.sk
	var i := sk.find_bone("head")
	var h: Transform3D = sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()
	var y: float = sk.get_bone_global_rest(i).origin.y
	for n in l:
		n.global_position = h * Vector3(.083 * n.get_meta("s"), y + .150, .200)
		n.scale = Vector3.ONE * own.size


func _mine() -> bool:
	return own == G.player and not ghost


# ------------------------------------------------------------ anything you can do
## open for as long as you hold. Whatever a wizard or a beast in front of you throws, you throw, in the same moment
func _mirroreye(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("mirroreye"):
		return
	var H := hold
	peek = {"H": H, "seen": Time.get_ticks_msec(), "id": "", "src": null, "n": 0, "last": -9.0}
	var K := peek
	var eyes := _red_eyes()
	_snd("eye", 3, 1.0)
	_mood(Color(.22, .02, .04), .35, 1.2)
	if _mine():
		G.fx.open_eye(0.0)
	var t := 0.0
	var beam := ""
	while not own.dead and is_same(peek, K) and (Time.get_ticks_msec() - K.seen < 420 if not ghost else _held(H) or t < .4 or (t < 20.0 and hold.get("id", "") != "" and hold.id != "mirroreye")):
		await frame()
		var dt := mine()
		t += dt
		_put_eyes(eyes)
		if ghost:
			continue
		if t < .5:
			own.cast_k = "eye"
			own.cast_n = .56
			own.cast_t = .3
		if G.test or G.shot:
			if _held(H):
				K.seen = Time.get_ticks_msec()
		elif actor == null and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			break
		if not G.rules.mana and actor == null:      # it is tiring to look that hard
			own.mana -= 3.0 * dt
			own.pay_t = own.t + .2
			if own.mana <= 0:
				own.mana = 0.0
				break
		if K.id != "" and hold.get("id", "") == K.id:
			var s = K.src
			if s != null and is_instance_valid(s) and s.lg.hold.get("id", "") != K.id and own.t - K.last > .5:      # they let go: so do you
				_release()
				K.id = ""
		elif hold.is_empty() or not hold.has("id"):
			K.id = ""
			H["seen"] = Time.get_ticks_msec()
			hold = H
		# somebody pouring out a beam
		var now := ""
		for i in G.net.pals:
			var q: Dictionary = G.net.pals[i]
			if q.node == null or not is_instance_valid(q.node) or not q.node.mg.beams.has(0) or not _in_sight(q.node.mid()):
				continue
			now = str(q.node.mg.beams[0].id)
			if q.spells.has(now):
				own.quick_s = q.spells[now]
				own.try_cast(now != beam)
				own.quick_s = null
			break
		beam = now
	if hold.get("id", "") in ["mirroreye", K.id] and hold.has("id"):
		if hold.id == "mirroreye":
			hold = {}
		else:
			_release()
	if is_same(peek, K):
		peek = {}
	for n in eyes:
		n.queue_free()
	if _mine():
		G.fx.shut_eye()


func _in_sight(p: Vector3) -> bool:
	var to: Vector3 = p - own.mid()
	return to.length() < 140.0 and to.normalized().dot((own.aim_pos() - own.mid()).normalized()) > .05


## who has just cast s, if anybody was looking
func ape(who, s: Dictionary) -> void:
	if not peek.has("H") or ghost or own.dead or G.main.stopped() or s.leg in NO_APE or not _in_sight(who.mid()):
		return
	if own.t - peek.last < .03:
		return
	var q := s.duplicate()
	q.mana = int(minf(ceil(s.mana * .4), maxf(0.0, own.mana - 4.0)))      # if there is not enough left, then all of it
	q.erase("res")
	peek.last = own.t
	if hold.get("id", "") == "mirroreye":
		hold = {}
	elif hold.has("id") and hold.id == peek.id:      # they are doing the next thing, so they have let go of the last: and so do you
		_release()
	own.cds.erase(q.id)
	own.aim = who.mid()
	own.quick_s = q
	own.try_cast(true)
	own.quick_s = null
	peek.id = hold.get("id", "")
	peek.src = who if "lg" in who else null
	peek.n += 1
	_snd("eye", -2, 1.5)
	if s.name != "" and s.leg != "k_beat":
		_toast("Seen it: " + s.name, Color("ff8a7a"))
	_glints(own, 1.4, 5, Color(2.0, .4, .3), .25, .014)


## somebody swings what they are holding
func ape_swing(who) -> void:
	if peek.has("H") and not ghost and not own.dead and _in_sight(who.mid()):
		own.melee()


## the same for what has never heard of spells: its own trick, from your hand
func ape_beast(c) -> void:
	if not peek.has("H") or ghost or own.dead or not _in_sight(c.mid()):
		return
	var el: String = c.el if c.kind == "wizard" else {"golem": "earth", "wraith": "shadow", "imp": "fire", "dragon": "fire", "shroom": "poison"}.get(c.kind, "")
	if c.kind in ["wraith", "imp"] and c.d.has("el") and c.d.el != "":
		el = c.d.el
	if c.boss and G.main.saga.LAIR.has(c.kind):
		el = G.main.saga.LAIR[c.kind][2]
	if el == "":      # only teeth: nothing worth copying, but you did see them coming
		own.ghost_t = maxf(own.ghost_t, .4)
		var a: Vector3 = own.mid() - c.mid()
		a.y = 0
		own.vel += a.normalized().rotated(Vector3.UP, 1.1 if randf() < .5 else -1.1) * 9.0
		_snd("whoosh", -6, 1.5)
		return
	var form: String = {"golem": "wave", "dragon": "barrage", "wizard": "barrage"}.get(c.kind, "bolt")
	if c.boss:
		form = ["wave", "barrage", "bomb", "fangs"][absi(hash(c.get("mv"))) % 4]
	ape(c, {"id": "M%s%s" % [el, form], "leg": "", "name": "", "el": el, "el2": "", "form": form, "tw": ["homing"] if form == "bolt" else [], "mana": 6, "cd": .1, "dmg": 55, "rar": 2, "desc": "", "rec": [], "seed": 3, "pot": false, "size": 1.0})


# ------------------------------------------------------------ three days in a moment
## open them and wait. Anybody who looks your way is somewhere else until you have finished with them
func _redmoon(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("redmoon"):
		return
	var H := hold
	var eyes := _red_eyes()
	_snd("eye", 3, .75)
	if _mine():
		G.fx.open_eye(1.0)
	var t := 0.0
	var got := []
	while not own.dead and got.is_empty() and (_held(H) or t < .5) and t < 30.0:
		await frame()
		var dt := mine()
		t += dt
		_put_eyes(eyes)
		_mood(Color(.24, .0, .03), .45, .4)
		if t < .7:
			own.cast_k = "eye"
			own.cast_n = .56
			own.cast_t = .3
		if ghost or t < .45:
			continue
		var near_ := foes(own.mid(), 60.0)
		var folk := near_.filter(func(c): return c.kind == "player" and _open_way(c))
		for c in (folk if folk.size() > 0 else near_):      # other wizards come first: nothing with six legs gets it while one of them is about
			if got.size() < 4 and _meets(c):
				got.append(c)
	if _held(H):
		hold = {}
	if got.is_empty():
		for n in eyes:
			n.queue_free()
		if _mine():
			G.fx.shut_eye()
		if _mine() and not own.dead:      # nobody looked: most of it comes back
			own.mana = minf(G.max_mana(), own.mana + 40)
			own.cds.erase("Lredmoon")
		return
	for c in got:
		c.put("redmoon", 4.4)
		c.put("root", 4.4)
	if _mine():
		G.fx.shut_eye()
		_three_days(got)
	else:
		for c in got:
			_stabs(c)
	await G.wait(1.0)
	for n in eyes:
		n.queue_free()


## are they looking at you? People: where they point their eyes. Beasts: which way the head goes, and whether they care
func _open_way(c) -> bool:
	var to: Vector3 = own.mid() - c.mid()
	var L := to.length()
	return L > .1 and ter.clear_way(c.mid(), to / L, L - .6, .05) >= L - 1.2


func _meets(c) -> bool:
	if not _open_way(c):
		return false
	var to: Vector3 = (own.mid() - c.mid()).normalized()
	if "n" in c and c.n != null and c.kind == "player":
		var a: Vector3 = c.n.aim - c.mid()
		return a.normalized().dot(to) > .90
	var f := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y))
	return f.dot((to * Vector3(1, 0, 1)).normalized()) > .62


func _stabs(c) -> void:
	for i in 8:
		await G.wait(.5)
		if not is_instance_valid(c) or c.dead or own.dead:
			return
		mag.strike(c, S("shadow", 78 if i < 7 else 200, 1, ["pierce"]), 1, Vector3.ZERO, i < 7)


## what the two of you see
func _three_days(l: Array) -> void:
	var c = l[0]
	_snd("domain", 5, .7)
	_ink(own.mid(), [[1, Color(1, .9, .9), Color(.25, .0, .02), .07], [2, Color(.1, .0, .02), Color(1, .25, .2), .07]])
	for q in l:
		_stabs(q)
	var bits := []
	for q in l:
		bits.append(_cross(q))
	var d := _toward(c.global_position)
	var moon := (d + Vector3(0, .34, 0)).normalized()
	var t := 0.0
	var h := 0
	var tk := .5
	while t < 4.2 and is_instance_valid(c) and not own.dead:
		await get_tree().process_frame
		if not is_instance_valid(c):
			break
		var dt := get_process_delta_time()
		t += dt; tk -= dt
		G.fx.place(c.global_position, 900.0, smoothstep(0, .12, t) * (1.0 - smoothstep(4.0, 4.2, t)), moon)
		if tk <= 0:
			tk = .5
			h += 1
			for q in l:
				if is_instance_valid(q) and not q.dead:
					_blade_in(q)
					G.fx.text(q.mid() + Vector3(0, 1.6, 0), "hour %d" % (h * 9), Color(2.0, .3, .25), 1.1)
			_snd("slash", 0, .7)
	_ink(own.mid(), [[2, Color(.1, .0, .02), Color(1, .25, .2), .06]])
	for b in bits:
		b.queue_free()


## the same, from the other side: you are the one on the cross
func moonstruck(secs: float) -> void:
	_snd("domain", 6, .6)
	G.fx.open_eye(1.0)
	G.fx.shut_eye()
	var x := _cross(own)
	var t := 0.0
	var tk := .5
	var h := 0
	var d: Vector3 = own.facing()
	var moon := (d + Vector3(0, .34, 0)).normalized()
	while t < secs and not own.dead and own.has("redmoon"):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt; tk -= dt
		G.fx.place(own.global_position, 900.0, smoothstep(.0, .2, t), moon)
		own.cast_k = "crucified"
		own.cast_n = .56
		own.cast_t = .3
		if tk <= 0:
			tk = .5
			h += 1
			_blade_in(own)
			_snd("slash", 1, .7)
			_shake(.25)
			G.fx.text(own.mid() + Vector3(0, 1.6, 0), "hour %d" % (h * 9), Color(2.0, .3, .25), 1.1)
	x.queue_free()


func _cross(c) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var z: float = maxf(c.hgt, 1.2) if "hgt" in c else 1.6
	var m := G.shader_mat("toon", {"tint": Color("f2ece8"), "rim": .0})
	for q in [[Vector3(0, z * .62, 0), Vector3(.22, z * 1.7, .16)], [Vector3(0, z * .92, 0), Vector3(z * 1.15, .20, .16)]]:
		var b := BoxMesh.new()
		b.size = q[1]
		G.fx.mi(b, m, q[0], n)
	n.global_position = c.global_position
	var y: float = c.mdl.rotation.y if "mdl" in c and c.mdl else c.rotation.y
	n.rotation.y = y
	n.position -= Vector3(sin(y), 0, cos(y)) * (c.rad + .12)
	n.scale = Vector3(1, .01, 1)
	create_tween().tween_property(n, "scale", Vector3.ONE, .25)
	return n


## out of nowhere, straight through, and gone
func _blade_in(c) -> void:
	var a := randf() * TAU
	var o: Vector3 = c.mid()
	var d := Vector3(cos(a), G.to(.35), sin(a)).normalized()
	var m: Node3D = G.model("sword")
	add_child(m)
	var b := Basis(Quaternion(Vector3.UP, d)) if d.y > -.999 else Basis()
	m.global_transform = Transform3D(b.scaled(Vector3.ONE * 1.5), o - d * 5.0)
	var tw := create_tween()
	tw.tween_property(m, "global_position", o - d * 1.1, .09)
	tw.tween_interval(.32)
	tw.tween_property(m, "scale", Vector3.ONE * .01, .1)
	tw.tween_callback(m.queue_free)
	await G.wait(.09)
	if is_instance_valid(c):
		_cut_flash(c.mid(), d)


func _cut_flash(p: Vector3, d: Vector3) -> void:
	G.fx.streaks(p, "blood", 8, 14, .25, .2, d)
	G.fx.burst(p, "shadow", 8, 6, .2, .4)


# ------------------------------------------------------------ and what comes with them
static var crow_m: ArrayMesh


## a body with two broad wings, fingers at the ends. UV.x: how far out
func _crow() -> ArrayMesh:
	if crow_m != null:
		return crow_m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, u: Vector3) -> void:
		for q in [[a, u.x], [b, u.y], [c, u.z]]:
			st.set_uv(Vector2(q[1], 0))
			st.add_vertex(q[0])
	for s in [-1.0, 1.0]:
		var r := [Vector3(.04 * s, .02, .20), Vector3(.04 * s, .02, -.16), Vector3(.46 * s, .02, .24), Vector3(.44 * s, .0, -.16), Vector3(.86 * s, .02, .10)]
		tri.call(r[0], r[1], r[2], Vector3(0, 0, .5))
		tri.call(r[2], r[1], r[3], Vector3(.5, 0, .5))
		tri.call(r[2], r[3], r[4], Vector3(.5, .5, .85))
		for i in 4:      # fingers
			var u := i / 3.0
			var a: Vector3 = (r[4] as Vector3).lerp(r[3], u * .8)
			var b: Vector3 = (r[4] as Vector3).lerp(r[3], u * .8 + .22)
			tri.call(a, b, (a + b) * .5 + Vector3((.24 - .12 * u) * s, 0, -.16 - .10 * u), Vector3(.8, .8, 1.0))
		for i in 3:      # and the ragged back edge
			var a := Vector3(lerpf(.04, .44, i / 3.0) * s, .01, -.16)
			tri.call(a, a + Vector3(.13 * s, 0, 0), a + Vector3(.07 * s, 0, -.12), Vector3(0, .2, .2))
		tri.call(Vector3(0, .07, .22), Vector3(.07 * s, .0, .10), Vector3(0, .06, -.30), Vector3.ZERO)      # back
		tri.call(Vector3(0, -.07, .10), Vector3(.07 * s, .0, .10), Vector3(0, .0, -.30), Vector3.ZERO)      # belly
		tri.call(Vector3(0, .09, .36), Vector3(.055 * s, .03, .26), Vector3(0, .07, .14), Vector3.ZERO)      # head
		tri.call(Vector3(0, .05, .54), Vector3(.03 * s, .04, .34), Vector3(0, .08, .34), Vector3.ZERO)      # beak
		tri.call(Vector3(0, .02, -.24), Vector3(.13 * s, .02, -.56), Vector3(0, .02, -.52), Vector3.ZERO)      # tail
	st.generate_normals()
	crow_m = st.commit()
	return crow_m


## n of them, each flying where path(i, t) says
func _murder(n: int, secs: float, path: Callable, sc := 1.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _crow()
	mm.instance_count = n
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = G.shader_mat("crow", {})
	m.custom_aabb = AABB(Vector3.ONE * -80, Vector3.ONE * 160)
	add_child(m)
	m.global_position = pp()
	var o := m.global_position
	var last := []
	for i in n:
		mm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
		last.append(path.call(i, 0.0))
	var t := 0.0
	while t < secs:
		await frame()
		t += tick()
		for i in n:
			var p: Vector3 = path.call(i, t)
			var v: Vector3 = p - last[i]
			var b := Basis()
			if v.length() > .001:
				v = v.normalized()
				b = Basis.looking_at(-v, Vector3.UP if absf(v.y) < .96 else Vector3.RIGHT)
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * sc * smoothstep(0, .12, t) * (1.0 - smoothstep(secs - .25, secs, t))), p - o))
			last[i] = p
	m.queue_free()


## you were never there. It was crows. You are over here, behind them
func _crows(_f: Vector3, aim: Vector3) -> void:
	var a := pp()
	var am: Vector3 = own.mid()
	var c = mag.mark(aim, 6.0)
	var d := _toward(aim)
	var to: Vector3
	if c:
		to = c.global_position + _toward(c.global_position) * (c.rad + 1.7)
	else:
		to = pp() + (aim - pp()).limit_length(20.0)
	to = ground(to)
	_snd("crows", 5, 1.0)
	_snd("whoosh_big", -2, 1.3)
	G.fx.burst(am, "shadow", 26, 7, .22, .6)
	var seeds := []
	for i in 44:
		seeds.append([G.rv(1.0), randf() * TAU, randf_range(.8, 1.4), randf()])
	var tgt: Vector3 = c.mid() if c else a + d * 5.0 + Vector3(0, 1.5, 0)
	var fly_ := func(i: int, t: float) -> Vector3:
		var q: Array = seeds[i]
		var o: Vector3 = am + (q[0] as Vector3) * .45
		var out: Vector3 = o + ((q[0] as Vector3).normalized() + Vector3(0, .5, 0)) * (6.0 * (1.0 - exp(-t * 2.4)))
		var an: float = q[1] + t * 4.2 * q[2]
		var r: float = 1.4 + 1.6 * q[3]
		var ring := tgt + Vector3(cos(an) * r, sin(t * 3.0 + q[1]) * 1.1, sin(an) * r)      # round and round whoever it was
		var away := tgt + Vector3(cos(q[1]) * 26.0, 14.0 + 9.0 * q[3], sin(q[1]) * 26.0)
		return out.lerp(ring, smoothstep(.25, .9, t)).lerp(away, smoothstep(1.7, 3.0, t))
	_murder(44, 3.0, fly_, .95)
	own.ghost_t = maxf(own.ghost_t, .55)
	own.mdl.visible = false
	if not ghost:
		own.states["invis"] = G.now + 1.4
	await G.wait(.32)
	if not ghost and not own.dead:
		own.global_position = to
		own.vel = Vector3.ZERO
		if c and is_instance_valid(c):
			own.yaw = atan2(c.global_position.x - to.x, c.global_position.z - to.z) + PI
	own.mdl.visible = true
	G.fx.burst(to + Vector3(0, 1, 0), "shadow", 22, 5, .2, .5)
	var seeds2 := []
	for i in 14:
		seeds2.append([G.rv(1.0).normalized(), randf()])
	_murder(14, .8, func(i: int, t: float) -> Vector3: return to + Vector3(0, 1, 0) + (seeds2[i][0] * Vector3(1, .6, 1) + Vector3(0, .4, 0)) * (.3 + t * 9.0), .8)
	for w in 7:
		await G.wait(.22)
		if c and is_instance_valid(c):
			tgt = c.mid()
		for e in foes(tgt, 3.4):
			mag.strike(e, S("shadow", 26), 1, Vector3.ZERO, true)
			if not ghost:
				e.put("dazzle", .7)


## small fires, spat in a handful. There is something with corners in every one of them
func _emberflowers(_f: Vector3, _a: Vector3) -> void:
	for i in 2:
		own.cast_k = "seal"
		own.cast_n = .56
		own.cast_t = .4
		_snd("click", -2, 1.0 + i * .2)
		await G.wait(.08)
	_snd("fire", 5, 1.2)
	for i in 9:
		if own.dead:
			return
		own.cast_k = "breathe"
		own.cast_n = .6
		own.cast_t = .4
		var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
		var o: Vector3 = own.mid() + (Vector3(0, .5, 0) + d * .45) * own.size
		var g: Vector3 = own.aim_pos()
		var c = mag.mark(g, 9.0)
		if c:
			g = c.mid()
		var x = _right(d) if absf(d.y) < .95 else own.global_basis.x
		var s := (1.0 if i % 2 == 0 else -1.0) * (1.0 + i * .35)
		var L := o.distance_to(g)
		var bend = o.lerp(g, .45) + (x * s + Vector3(0, .5 + .22 * (i % 3), 0)) * clampf(L * .20, 1.5, 7.0)
		var end := g + (G.rv(.8) if i > 2 else Vector3.ZERO)
		var bz := _blaze()
		var n: Node3D = bz[0]
		n.scale = Vector3.ONE * .62
		_snd("fire", -3, 1.5 + i * .05)
		_dart(o, bend, end, clampf(L / 34.0, .22, 1.5), "fire", .55, [Color(1.9, 1.5, .7), Color("ff8a2a"), Color("e8340a")], _bloom.bind(d), n)
		await G.wait(.07)


func _bloom(p: Vector3, d: Vector3) -> void:
	G.fx.boom(p, 2.0, "fire")
	Sfx.at("fire", p, 2, 1.4)
	wor.hurt(p, 1.8, 60, "fire")
	for e in foes(p, 2.2):
		mag.strike(e, S("fire", 46), 1, d * 5 + Vector3(0, 4, 0))
	var m: MeshInstance3D = G.fx.mi(_shuriken(), G.shader_mat("toon", {"tint": Color("5a6274"), "rim": .5}))      # and the corners keep going
	m.global_position = p
	m.scale = Vector3.ONE * .42
	var v := d * 26.0
	var t := 0.0
	while t < .55:
		await frame()
		var dt := tick()
		t += dt
		m.global_position += v * dt
		m.rotation += Vector3(0, 34, 0) * dt
		if ter.open(m.global_position) < .05:
			v = Vector3.ZERO
		for e in foes(m.global_position, .6):
			if v != Vector3.ZERO:
				mag.strike(e, S("metal", 34, 1, ["pierce"]), 1, d * 3)
				v = Vector3.ZERO
				t = maxf(t, .4)
	m.queue_free()


func _shuriken() -> Mesh:
	if not G.fx.meshes.has("shuriken"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 4:
			var a := i * TAU / 4
			var tip_ := Vector3(cos(a), 0, sin(a))
			var l := Vector3(cos(a - .55), 0, sin(a - .55)) * .36
			var r := Vector3(cos(a + .55), 0, sin(a + .55)) * .36
			var nx := Vector3(cos(a + TAU / 4 - .55), 0, sin(a + TAU / 4 - .55)) * .36
			for y in [.07, -.07]:
				var h := Vector3(0, y, 0)
				for q in ([h, l, tip_, h, tip_, r, h, r, nx] if y < 0 else [h, tip_, l, h, r, tip_, h, nx, r]):
					st.add_vertex(q)
		st.generate_normals()
		G.fx.meshes["shuriken"] = st.commit()
	return G.fx.meshes["shuriken"]
