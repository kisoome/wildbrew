extends "res://scripts/zenith.gd"
## What the different kinds of people can do without any brewing (see kin.gd).


func _flat(aim: Vector3) -> Vector3:
	var d = aim - own.mid()
	d.y = 0
	return d.normalized() if d.length() > .1 else own.facing()


func _k_wind2(_f: Vector3, _a: Vector3) -> void:
	own.st.clear()
	own.heal(G.max_hp() * .25)
	own.mana = minf(G.max_mana(), own.mana + 40)
	G.fx.pillar(pp(), 1.0, 4.5, "light", .7)
	G.fx.burst(own.mid(), "light", 30, 4, .24, .9)
	G.fx.ring(pp(), 3, "wind", .5)
	Sfx.at("chime", own.mid(), 0)


# ------------------------------------------------------------------ the wolf
func _k_wolf(_f: Vector3, _a: Vector3) -> void:
	own.states["wolf"] = G.now + 15
	_shake(.3, pp())


## through the air and into them. claws: how it is done
func _leap(aim: Vector3, dmg: float, el: String, v := 25.0, r := 2.4) -> void:
	var d = (aim - own.mid()).normalized()
	own.vel = d * v + Vector3(0, 5.0, 0)
	own.air = true
	own.push_t = own.t + .30
	own.ghost_t = maxf(own.ghost_t, .30)
	G.fx.dust(pp(), 1.2)
	Sfx.at("whoosh", own.mid(), 0, 1.1)
	_talons(el)
	var hit := []
	for i in 12:
		await G.wait(.034)
		for c in foes(own.mid(), r):
			if not hit.has(c):
				hit.append(c)
				mag.strike(c, S(el, dmg), 1, d * 9 + Vector3(0, 5, 0))
				_claws(c.mid(), d, el)
				own.vel *= .35


## what the claws leave in the air on the way: a thin round line behind every one of them, both hands
func _talons(el: String) -> void:
	var w = own.kin.lyc
	var wolf: bool = is_instance_valid(w)
	if wolf:
		w.leap_ = .46
	var sk: Skeleton3D = w.sk if wolf else own.sk
	var c: Color = D.EL[el].mid.lerp(Color.WHITE, .25)
	c.a = .75
	var mat := _plain(c)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	var hung := []
	for s in ["R", "L"]:
		var at := BoneAttachment3D.new()
		at.bone_name = "hand" + s
		sk.add_child(at)
		hung.append(at)
		for i in 3:
			var n := Node3D.new()
			at.add_child(n)
			n.position = Vector3(.085 * (i - 1), -.24, .06) if wolf else Vector3(.05 * (i - 1), -.07, .0)
			var tr = G.fx.trail(n, el, (.026 if wolf else .018) * own.size, 26, .20 + .04 * (i % 2), true)
			tr.even = true
			tr.material_override = mat
	await G.wait(.40)
	for at in hung:
		if is_instance_valid(at):
			at.queue_free()      # (the lines finish by themselves)


func _claws(p: Vector3, d: Vector3, el: String) -> void:
	var c: Color = D.EL[el].mid
	var side := d.cross(Vector3.UP).normalized()
	for i in 3:
		_cut(p + Vector3(0, .28 * (i - 1), 0), (side + Vector3(0, -.8, 0)).normalized(), 2.0, .13, .24, c)
	Sfx.at("slash", p, 2, .9)
	G.fx.burst(p, el, 14, 7, .22, .4)


func _k_maul(_f: Vector3, aim: Vector3) -> void:
	_leap(aim, 62, "blood", 27)


func _k_howl(_f: Vector3, _a: Vector3) -> void:
	Sfx.at("howl", own.mid(), 6, 1.0)
	for i in 3:
		_hoop(own.mid(), Vector3.UP, 1.0, 13.0, .7 + .15 * i, Color("b8a8ff"), 0.0, .16)
		await G.wait(.12)
	own.states["howl"] = G.now + 7
	for c in foes(own.mid(), 14):
		if not ghost:
			c.put("slow", 3)
			c.put("sunder", 4)
	if ghost and G.player.global_position.distance_to(pp()) < 14 and not G.net.at_war():
		G.player.states["howl"] = G.now + 7


# ------------------------------------------------------------------ the vampire
func _k_drink(_f: Vector3, aim: Vector3) -> void:
	var c = mag.mark(own.mid() + (aim - own.mid()).normalized() * 4.0, 5.0)
	if c == null:
		return
	var d: Vector3 = (c.mid() - own.mid()).normalized()
	own.vel = d * 22
	own.push_t = own.t + .18
	own.ghost_t = maxf(own.ghost_t, .5)
	await G.wait(.16)
	if not is_instance_valid(c):
		return
	own.vel *= .2
	Sfx.at("gulp", own.mid(), 3, .8)
	for i in 5:
		if not is_instance_valid(c) or c.dead or own.dead:
			break
		mag.strike(c, S("blood", 13), 1, Vector3.ZERO, true)
		if not ghost and i == 0:
			c.put("root", .7)
		own.heal(8.0)
		for q in 2:
			G.fx.trail_between(c.mid() + G.rv(.25), own.mid() + Vector3(0, .3, 0), "blood")
		G.fx.burst(c.mid(), "blood", 7, 4, .2, .5)
		await G.wait(.11)


func _k_bat(_f: Vector3, _a: Vector3) -> void:
	own.states["bat"] = G.now + 5.0
	own.states["fly"] = G.now + 5.0
	own.vel.y = 9
	own.air = true
	mag.stop_beam()
	Sfx.at("squeak", own.mid(), 4, .8)


func _k_lances(from: Vector3, aim: Vector3) -> void:
	if not ghost and G.rules.hurt:
		own.hp = maxf(1.0, own.hp - 8)
	var side := _right(aim - from)
	for i in 5:
		var p = own.mid() + side * (i - 2) * .55 + Vector3(0, 1.0 - absf(i - 2) * .22, 0)
		var n: Node3D = _lance_of(p, aim)
		G.fx.burst(p, "blood", 6, 2, .16, .4)
		get_tree().create_timer(.22 + i * .06, false).timeout.connect(_let_fly.bind(n, aim))
	Sfx.at("slash", own.mid(), 0, .8)


func _lance_of(p: Vector3, aim: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	n.look_at(aim)
	var m: MeshInstance3D = G.fx.mi(G.fx.sphere(), G.shader_mat("crystal", {"tint": Color(.75, .02, .08, 1), "emit": .5, "jelly": .5}), Vector3.ZERO, n)
	m.scale = Vector3(.06, .06, .02)
	create_tween().tween_property(m, "scale", Vector3(.085, .085, .95), .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


func _let_fly(n: Node3D, aim: Vector3) -> void:
	if not is_instance_valid(n):
		return
	var q: Node3D = mag.shoot(n.global_position, (aim - n.global_position).normalized() * 46, S("blood", 21, 1, ["homing"]), 1, 1.3, .16)
	n.reparent(q.body)
	n.position = Vector3.ZERO
	n.look_at(q.global_position + q.vel)
	Sfx.at("whoosh", q.global_position, -4, 1.5)


# ------------------------------------------------------------------ bones
func _k_ribs(from: Vector3, aim: Vector3) -> void:
	for i in 3:
		_rib(from, aim, (i - 1) * 5.0)
		await G.wait(.09)


func _rib(from: Vector3, aim: Vector3, bow: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = from
	var m: Node3D = G.model("i_oldbone")
	n.add_child(m)
	m.scale = Vector3.ONE * 1.6
	G.fx.trail(n, "light", .22, 14, .22, false, [Color(1.3, 1.25, 1.1), Color("f2ead8"), Color("a89878")])
	var to := from + (aim - from).limit_length(24)
	var side := _right(aim - from)
	var u := 0.0
	var hit := []
	var back := false
	Sfx.at("whoosh", from, -2, 1.3)
	while u < 1.0:
		await frame()
		u += tick() * 1.05
		if u > .5 and not back:
			back = true
			hit.clear()
		var home: Vector3 = own.mid()
		var k := sin(u * PI)
		n.global_position = (from if not back else home).lerp(to, k) + side * bow * sin(u * TAU) * .8
		m.rotation += Vector3(3, 19, 5) * tick()
		for c in foes(n.global_position, 1.0):
			if not hit.has(c):
				hit.append(c)
				mag.strike(c, S("earth", 20), 1, (to - from).normalized() * (5.0 if not back else -5.0) + Vector3(0, 3, 0))
				Sfx.at("bones", c.mid(), 0, 1.3)
	n.queue_free()


func _k_heap(_f: Vector3, _a: Vector3) -> void:
	own.states["heap"] = G.now + 1.7
	own.st.clear()
	mag.stop_beam()
	G.fx.dust(pp(), 1.4)


# ------------------------------------------------------------------ the elf
func _k_leaf(_f: Vector3, aim: Vector3) -> void:
	var d := _flat(aim)
	var a := pp()
	var to := a
	for i in 20:
		var q := to + d * .5
		q.y = ter.foot(q + Vector3(0, 1.2, 0), 1.6)
		if q.y - to.y > .9 or wor.push_out(q, .35).distance_to(q) > .3:
			break
		to = q
	for p in [a, to]:
		for i in 10:
			G.fx.burst(p + Vector3(0, .3 + i * .16, 0), "nature", 4, 3.5, .2, .9)
		G.fx.puffs(p + Vector3(0, .8, 0), .6, "nature", 5, .4, Color("bfe8a0"))
	own.global_position = to + Vector3(0, .1, 0)
	own.ghost_t = maxf(own.ghost_t, .4)
	G.fx.trail_between(a + Vector3(0, 1, 0), to + Vector3(0, 1, 0), "nature")
	Sfx.at("whoosh", to, 0, 1.2)


func _k_arrow(from: Vector3, aim: Vector3) -> void:
	var c := [Color(1.8, 1.8, 1.5), Color("fff0a0"), Color("ffc83a")]
	_hoop(from, aim - from, 1.4, .2, .25, Color("ffe88a"), 0.0, .1)
	await G.wait(.22)
	var o := own.hand() as Vector3
	var d := (aim - o).normalized()
	var L := o.distance_to(aim) + 1.0
	var hit := []
	var u := 0.0
	while u < L:
		var p := o + d * u
		for q in foes(p, .75):
			if not hit.has(q):
				hit.append(q)
				mag.strike(q, S("light", 74), 1, d * 10 + Vector3(0, 3, 0))
				G.fx.burst(q.mid(), "light", 22, 9, .24, .5)
		u += .8
	_beamlet(o, o + d * L, .10, c, .35)
	mag.ground(o + d * L, 1.2, "light")
	G.fx.burst(o + d * L, "light", 26, 9, .26, .6)
	Sfx.at("slash", o, 2, 1.7)
	Sfx.at("chime", o + d * L, 0, 1.4)


## a straight bright line that thins out to nothing
func _beamlet(a: Vector3, b: Vector3, w: float, cols: Array, life := .3, rim := 2.1) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = (a + b) * .5
	if a.distance_to(b) > .05:
		n.look_at(b, Vector3.UP if absf((b - a).normalized().y) < .98 else Vector3.RIGHT)
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(_rod(), _plain(cols[i]), Vector3.ZERO, n)
		var k := w * (1.0 if i == 0 else rim)
		if i == 1:
			(m.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_FRONT   # a rim, not a lid
		m.scale = Vector3(k, k, a.distance_to(b))
		var tw := create_tween()
		tw.tween_property(m, "scale", Vector3(.001, .001, a.distance_to(b)), life).set_ease(Tween.EASE_IN)
	G.fx.free_later(n, life + .05)


func _rod() -> Mesh:   # one metre along z, half a metre in radius
	if not G.fx.meshes.has("rod"):
		var c := CylinderMesh.new()
		c.height = 1.0; c.top_radius = .5; c.bottom_radius = .5; c.radial_segments = 14; c.rings = 1
		var st := SurfaceTool.new()
		st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
		G.fx.meshes["rod"] = st.commit()
	return G.fx.meshes["rod"]


# ------------------------------------------------------------------ the dragon's cousin
func _k_fire(_f: Vector3, _a: Vector3) -> void:
	Sfx.at("fire", own.mid(), 4, .8)
	for i in 14:
		if own.dead:
			return
		var o: Vector3 = own.mid() + Vector3(0, .35, 0)
		var d: Vector3 = (own.aim - o).normalized()
		G.fx.streaks(o + d * .5, "fire", 9, 30, .8, .35, d)
		G.fx.puffs(o + d * 3.0, .9, "fire", 3, .4)
		G.fx.puffs(o + d * 6.0, 1.5, "fire", 3, .45)
		for c in foes(o + d * 4.5, 4.5):
			if (c.mid() - o).normalized().dot(d) > .75:
				mag.strike(c, S("fire", 7.5), 1, d * 1.5, true)
		if i % 4 == 0:
			mag.ground(ground(o + d * 6), 2.0, "fire")
		await G.wait(.085)


func _k_beat(_f: Vector3, _a: Vector3) -> void:
	own.vel = Vector3(own.vel.x, 19, own.vel.z)
	own.air = true
	own.states["feather"] = G.now + 6
	G.fx.ring(pp(), 8, "wind", .5)
	G.fx.puffs(pp(), 2.0, "wind", 12, .7, Color.WHITE)
	Sfx.at("whoosh_big", pp(), 4, .9)
	for c in foes(pp(), 8):
		var d: Vector3 = c.mid() - pp()
		d.y = 0
		mag.strike(c, S("wind", 24), 1, d.normalized() * 19 + Vector3(0, 7, 0))


# ------------------------------------------------------------------ the sea
func _k_tide(_f: Vector3, aim: Vector3) -> void:
	var s := S("water", 46)
	s.form = "wave"
	mag._form(s, own.mid(), own.mid() + _flat(aim) * 12, 1.0)


func _k_coat(_f: Vector3, _a: Vector3) -> void:
	own.st.erase("burn")
	if not ghost:
		own.shield = maxf(own.shield, 45.0)
	G.fx.dome(own.mid(), 1.6, Color("6ad8ff"), .6)
	G.fx.burst(own.mid(), "water", 30, 5, .28, .8)
	Sfx.at("splash", own.mid(), 0)


# ------------------------------------------------------------------ stone
func _k_stone(_f: Vector3, _a: Vector3) -> void:
	own.states["still"] = G.now + 2.2
	own.vel = Vector3.ZERO
	_hoop(own.mid(), Vector3.UP, 2.6, .8, .4, Color("c8b8a0"), 0.0, .2)
	Sfx.at("rubble", pp(), 4, .7)
	await G.wait(2.2)
	if own.dead:
		return
	G.fx.boom(pp() + Vector3(0, .5, 0), 5, "earth")
	G.fx.ring(pp(), 9, "earth", .6)
	_shake(.5, pp())
	Sfx.at("boom_m", pp(), 4, .8)
	ter.crater(pp(), 3.4, .5)
	for c in foes(pp(), 7):
		mag.strike(c, S("earth", 58), 1, (c.global_position - pp()).normalized() * 11 + Vector3(0, 9, 0))


func _k_teeth(_f: Vector3, aim: Vector3) -> void:
	mag._fangs(S("earth", 42), pp() + _flat(aim) * 1.6, _flat(aim), 1.0)


# ------------------------------------------------------------------ slime
func _k_splat(_f: Vector3, aim: Vector3) -> void:
	var to := pp() + (aim - pp()).limit_length(16)
	var fl := .75
	var v := (to - pp()) / fl
	own.vel = Vector3(v.x, 12.5, v.z)
	own.push_t = own.t + fl
	own.air = true
	Sfx.at("squish", own.mid(), 4, .8)
	var u := 0.0
	while u < 1.6:
		await frame()
		u += tick()
		if u > .25 and not own.air:
			break
	var c: Color = own.kin.LOOK_skin()
	G.fx.burst(pp() + Vector3(0, .3, 0), "nature", 46, 9, .4, .8, 0, [c.lightened(.4), c, c.darkened(.3)])
	G.fx.ring(pp(), 5, "nature", .4)
	G.fx.decal(pp(), 3.4, 6, "nature", 5, .1, 1.0, [c.lightened(.3), c, c.darkened(.4)])
	Sfx.at("squish", pp(), 8, .6)
	for q in foes(pp(), 4.6):
		mag.strike(q, S("nature", 40), 1, (q.global_position - pp()).normalized() * 6 + Vector3(0, 6, 0))
		if not ghost:
			q.put("slow", 3)


func _k_puddle(_f: Vector3, _a: Vector3) -> void:
	own.states["puddle"] = G.now + 3.2
	own.st.erase("root")
	mag.stop_beam()
	Sfx.at("squish", pp(), 4, 1.2)


# ------------------------------------------------------------------ green things
func _k_briar(_f: Vector3, aim: Vector3) -> void:
	var p := ground(pp() + (aim - pp()).limit_length(26))
	Sfx.at("rubble", p, 0, 1.4)
	G.fx.ring(p, 5, "nature", .5)
	for i in 16:
		var a := i * 2.4
		var q := ground(p + Vector3(cos(a), 0, sin(a)) * (.6 + i * .26))
		mag.spike("thorn", q, randf_range(.7, 1.3), 2.6, Vector3(G.to(.4), G.to(3), G.to(.4)))
		if i % 3 == 0:
			G.fx.burst(q, "nature", 8, 5, .24, .5)
			await G.wait(.03)
	for c in foes(p, 5.2):
		mag.strike(c, S("nature", 34), 1, Vector3(0, 3, 0))
		if not ghost:
			c.put("root", 2.2)


func _k_treewalk(_f: Vector3, aim: Vector3) -> void:
	var a := pp()
	var to := a + (aim - a).limit_length(70)
	var best = null
	var bd := 14.0
	for e in wor.near(to, 14):
		if String(e.k).begins_with("tree") or String(e.k).begins_with("great_") or e.k in ["birch", "maple", "willow", "palm", "acacia", "kapok", "mangrove", "mushtree", "birch_gold", "fernpalm"]:
			var dd: float = e.p.distance_to(to)
			if dd < bd:
				bd = dd
				best = e
	if best:
		var out: Vector3 = (a - best.p)
		out.y = 0
		to = best.p + out.normalized() * (best.r + 1.0)
	to.y = ter.walk(to.x, to.z) + .1
	for p in [a, to]:
		G.fx.pillar(p, .9, 5, "nature", .6)
		G.fx.burst(p + Vector3(0, 1, 0), "nature", 40, 6, .24, 1.0)
	mag.sprout(to, 3.0, 8)
	own.global_position = to
	own.vel = Vector3.ZERO
	own.ghost_t = maxf(own.ghost_t, .4)
	Sfx.at("arcane", to, -2, 1.5)


# ------------------------------------------------------------------ cats
func _k_pounce(_f: Vector3, aim: Vector3) -> void:
	_leap(aim, 46, "wind", 29, 2.1)


func _k_shove(_f: Vector3, aim: Vector3) -> void:
	var d := _flat(aim)
	Sfx.at("whoosh_big", own.mid(), 0, 1.5)
	var m: MeshInstance3D = G.fx.mi(G.fx.crescent(), G.fx.swirl_mat(G.fx.pal("wind"), {"cut": .2, "fade_a": .2, "fade_b": .2}), own.mid() + d * .9)
	m.rotation = Vector3(.1, atan2(-d.x, -d.z), .1)
	m.scale = Vector3.ONE * 2.6
	G.fx.free_later(m, .16)
	for c in foes(own.mid() + d * 2.4, 3.0):
		mag.strike(c, S("wind", 16), 1, d * 34 + Vector3(0, 6, 0))
	wor.hurt(own.mid() + d * 2.0, 2.0, 60, "wind", d * 20)


# ------------------------------------------------------------------ oni
func _k_club(_f: Vector3, aim: Vector3) -> void:
	var d := _flat(aim)
	var n := Node3D.new()
	add_child(n)
	n.global_position = own.mid() + Vector3(0, .6, 0)
	n.rotation.y = atan2(-d.x, -d.z)
	var bar = G.fx.mi(_rod(), G.shader_mat("toon", {"tint": Color(.16, .15, .2, 1), "spec_amt": 2.0, "rim": .7}), Vector3(0, 0, -1.7), n)
	bar.scale = Vector3(.55, .55, 2.6)
	for i in 14:
		var a := i * 2.4
		G.fx.mi(G.fx.sphere(), G.shader_mat("toon", {"tint": Color(.8, .62, .2, 1), "spec_amt": 2.0, "rim": .7}), Vector3(cos(a) * .27, sin(a) * .27, -1.0 - i * .13), n).scale = Vector3.ONE * .09
	n.rotation.x = 2.2
	var tw := create_tween()
	tw.tween_property(n, "rotation:x", -.35, .20).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Sfx.at("whoosh_big", own.mid(), 0, .9)
	await G.wait(.20)
	var p := ground(own.mid() + d * 3.0)
	G.fx.boom(p + Vector3(0, .3, 0), 3.4, "earth")
	G.fx.ring(p, 7, "earth", .5)
	ter.crater(p, 3.2, 1.0)
	_roots(p, [d, d.rotated(Vector3.UP, .6), d.rotated(Vector3.UP, -.6)], 6, 1.4, .10, .8)
	_shake(.55, p)
	Sfx.at("boom_m", p, 6, .8)
	wor.hurt(p, 3.4, 220, "earth", d * 14)
	for c in foes(p + Vector3(0, .6, 0), 4.0):
		mag.strike(c, S("metal", 66), 1, d * 13 + Vector3(0, 10, 0))
	await G.wait(.25)
	create_tween().tween_property(n, "scale", Vector3.ONE * .01, .15)
	G.fx.free_later(n, .16)


func _k_bellow(_f: Vector3, _a: Vector3) -> void:
	Sfx.at("roar", own.mid(), 6, .8)
	_shake(.4, pp())
	if not ghost:
		own.shield = maxf(own.shield, 30.0)
	for i in 3:
		_hoop(own.mid() + Vector3(0, .4, 0), Vector3.UP, .8, 11.0, .45, Color("ff9a6a"), 0.0, .22)
		for c in foes(own.mid(), 9):
			mag.strike(c, S("earth", 6), 1, (c.mid() - own.mid()).normalized() * 11 + Vector3(0, 2, 0), true)
		await G.wait(.12)


# ------------------------------------------------------------------ small and shiny
func _k_flutter(_f: Vector3, _a: Vector3) -> void:
	own.states["fly"] = G.now + 4.5
	own.vel.y = 8
	own.air = true
	G.fx.burst(own.mid(), "arcane", 24, 4, .18, .9)
	Sfx.at("chime", own.mid(), -2, 1.5)


func _k_dust(_f: Vector3, _a: Vector3) -> void:
	Sfx.at("chime", own.mid(), 2, 1.2)
	for i in 5:
		G.fx.burst(own.mid() + G.disc(4) + Vector3(0, .6, 0), "arcane", 16, 3, .2, 1.4)
	G.fx.ring(pp(), 7, "arcane", .7)
	for c in foes(own.mid(), 7):
		mag.strike(c, S("arcane", 14), 1, Vector3(0, 4, 0))
		if not ghost:
			c.put("float", 2.0)
	_bless(own.mid(), 7, 22)


## good for everyone on this side
func _bless(p: Vector3, r: float, n: float) -> void:
	if not ghost:
		if own.mid().distance_to(p) < r:
			own.heal(n)
		for c in crowd():
			if c.team == 1 and c.kind != "player" and not c.dead and c.mid().distance_to(p) < r:
				c.hp = minf(c.maxhp, c.hp + n * 2)
	elif not G.rules.ff and not G.net.at_war() and G.player.mid().distance_to(p) < r:
		G.player.heal(n)


func _k_mercy(_f: Vector3, aim: Vector3) -> void:
	var p := ground(pp() + (aim - pp()).limit_length(30))
	if own.mid().distance_to(aim) < 3.5:
		p = pp()
	G.fx.decal(p, 4.5, 0, "light", 1.6, .1)
	await G.wait(.35)
	G.fx.pillar(p, 3.2, 26, "light", 1.0)
	G.fx.ring(p, 6, "light", .6)
	_glints(own, 2.0, 6, Color("fff4c0"))
	Sfx.at("chime", p, 6, .7)
	Sfx.at("whoosh_big", p, 0, 1.3)
	for c in foes(p + Vector3(0, 1, 0), 4.5):
		mag.strike(c, S("light", 54), 1, Vector3(0, 8, 0))
	_bless(p + Vector3(0, 1, 0), 5.0, 32)


func _k_feathers(_f: Vector3, _a: Vector3) -> void:
	_hoop(own.mid(), Vector3.UP, 2.4, .7, .28, Color("fff8e0"), 0.0, .2)
	own.ghost_t = maxf(own.ghost_t, .45)
	await G.wait(.3)
	Sfx.at("whoosh_big", own.mid(), 2, 1.4)
	for i in 14:
		var a := i * TAU / 14
		var d := Vector3(cos(a), .06, sin(a))
		var q: Node3D = mag.shoot(own.mid() + d * .8, d * 26, S("light", 24, 1, ["homing"]), 1, 1.2, .12)
		var f: Node3D = G.model("i_skyfeather")
		q.body.add_child(f)
		f.scale = Vector3.ONE * 1.1
		f.look_at(q.global_position + d)


# ------------------------------------------------------------------ (spells, see D.LEG)
func _kicharge(_f: Vector3, _a: Vector3) -> void:
	own.states["charge"] = G.now + 1.5
	own.cast_k = "power"
	_snd("burst", 0, 1.1)
	var o := pp()
	for i in 12:
		own.cast_n = .56
		own.cast_t = .4
		if own.dead:
			return
		if i % 3 == 0:
			G.fx.ring(pp(), 4.5, "light", .4)
			_shake(.2, pp())
			wor.scatter("p_stone0", ground(pp() + _disc(2)), 2, 4, Vector3(0, 4, 0), .25)
		if not ghost and pp().distance_to(o) < 2.5:
			own.mana = minf(G.max_mana(), own.mana + 6)
		await G.wait(.12)


func _vanish(_f: Vector3, aim: Vector3) -> void:
	own.cast_k = "brow"      # two fingers, and a moment to feel where they are
	own.cast_n = .5
	own.cast_t = .5
	await G.wait(.12)
	if own.dead:
		return
	var c = mag.mark(aim, 7.0)
	if c == null:
		c = mag.nearest(pp(), 30.0)
	var a := pp()
	var to := a + (aim - a).limit_length(18)
	if c and c.mid().distance_to(a) < 34:
		var bk: Vector3 = (c.global_position - a)
		bk.y = 0
		to = c.global_position + bk.normalized() * (c.rad + 1.5)
		if own == G.player:
			var l: Vector3 = c.global_position - to
			own.yaw = atan2(-l.x, -l.z)
	to.y = maxf(to.y, ter.foot(to + Vector3(0, .5, 0), 1.5)) + .05
	for p in [a, to]:   # a flicker of straight lines, nothing more
		for i in 7:
			var q: Vector3 = p + Vector3(G.to(.45), .25 + i * .24, G.to(.45))
			_beamlet(q - Vector3(.5, 0, 0), q + Vector3(.5, 0, 0), .025, [Color(1.6, 1.7, 1.8), Color("9ac8ff")], .16)
	own.global_position = to
	own.vel = Vector3.ZERO
	own.ghost_t = maxf(own.ghost_t, .35)
	_snd("zip", 2, 1.0)


# ------------------------------------------------------------------ foxes
func _k_foxfire(_f: Vector3, aim: Vector3) -> void:
	Sfx.at("fire", own.mid(), 0, 1.5)
	var c := [Color(1.6, 1.9, 2.2), Color("6ac8ff"), Color("4a4ae0")]
	for i in 5:
		var a := i * TAU / 5
		var p = own.mid() + Vector3(cos(a), .7 + sin(a) * .2, sin(a)) * 1.1
		var q: Node3D = mag.shoot(p, ((aim - p).normalized() + Vector3(0, .35, 0) + Vector3(cos(a), 0, sin(a)) * .5) * 17, S("arcane", 21, 1, ["homing"]), 1, 1.4, .24, false)
		for m in q.body.find_children("*", "MeshInstance3D", true, false):
			m.material_override = G.fx.orb_mat(c, 2.2, .45, 2.0)
		G.fx.trail(q, "ice", .32, 16, .35, false, c)
		await G.wait(.07)


func _k_notme(_f: Vector3, _a: Vector3) -> void:
	var n: Node3D = own.LOOK.body()
	add_child(n)
	n.global_transform = own.mdl.global_transform
	own.LOOK.apply(n, own.my_look(), own.form)
	if own.form == "wolf" and is_instance_valid(own.kin.lyc):
		for q in n.find_children("w_*", "MeshInstance3D", true, false):
			q.visible = false
		own.kin.lyc.still(n)
	var a: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in own.sk.get_bone_count():
		a.set_bone_pose_rotation(i, own.sk.get_bone_pose_rotation(i))
	own.states["invis"] = G.now + 2.8
	Sfx.at("shadow", own.mid(), 0, 1.4)
	await G.wait(2.8)
	if is_instance_valid(n):
		G.fx.puffs(n.global_position + Vector3(0, .8, 0), 1.0, "arcane", 10, .7, Color("cfe8ff"))
		for i in 5:
			G.fx.burst(n.global_position + Vector3(0, .3 + i * .25, 0), "nature", 5, 2, .2, .8)
		for c in foes(n.global_position, 3.0):
			mag.strike(c, S("arcane", 30), 1, Vector3(0, 6, 0))
		n.queue_free()


# ------------------------------------------------------------------ what your animal does (see steed.gd)
func _k_bite(_f: Vector3, aim: Vector3) -> void:
	var d := _flat(aim)
	var p: Vector3 = own.global_position + d * 3.2 + Vector3(0, 1.4, 0)
	Sfx.at("roar", p, -4, 2.2)
	if not own.air:
		own.vel += d * 9 + Vector3(0, 2, 0)
	await G.wait(.1)
	_claws(p + d * 1.2, d, "ice")
	for c in foes(p, 3.2):
		mag.strike(c, S("blood", 44), 1, d * 10 + Vector3(0, 4, 0))
	wor.hurt(p, 1.8, 80, "", d * 8)


func _k_tongue(_f: Vector3, aim: Vector3) -> void:
	var o: Vector3 = own.global_position + Vector3(0, 2.0, 0) + _flat(aim) * 2.4
	var c = mag.mark(o + (aim - o).limit_length(13), 6.0)
	var e: Vector3 = c.mid() if c else o + (aim - o).limit_length(17)
	var n := Node3D.new()
	add_child(n)
	n.global_position = o
	n.look_at(e, Vector3.UP if absf((e - o).normalized().y) < .98 else Vector3.RIGHT)
	var m: MeshInstance3D = G.fx.mi(_rod(), G.shader_mat("toon", {"tint": Color("ff7a92"), "spec_amt": 1.4, "rim": .5}), Vector3.ZERO, n)
	var k: MeshInstance3D = G.fx.mi(G.fx.sphere(), m.material_override, Vector3.ZERO, n)
	k.scale = Vector3(.42, .34, .46)
	Sfx.at("squish", o, 2, 1.5)
	var t := 0.0
	var L := o.distance_to(e)
	var got := false
	while t < .42:
		await frame()
		t += tick()
		var u := sin(minf(1.0, t / .42) * PI)
		m.scale = Vector3(.30, .20, maxf(.05, L * u))
		m.position.z = -L * u * .5
		k.position.z = -L * u
		if t > .20 and not got:
			got = true
			for q in foes(e, 1.8):
				mag.strike(q, S("poison", 26), 1, (o - q.mid()).normalized() * 24 + Vector3(0, 6, 0))
	n.queue_free()


## a tongue of fire from o along d, L long. Called again and again for as long as it lasts
func _flame(o: Vector3, d: Vector3, L: float, k: float) -> void:
	G.fx.streaks(o, "fire", 9, L * 1.8, 1.1, .5, d)
	G.fx.puffs(o + d * L * .25, .9, "fire", 3, .35)
	G.fx.puffs(o + d * L * .6, 1.9, "fire", 4, .5)
	var e := o + d * L
	G.fx.light(o + d * L * .5, Color("ff8a2a"), 22, 6, .15)
	if randf() < .3:
		Sfx.at("fire", o, 2, .7)
	if e.y - ter.h(e.x, e.z) < 3.0:
		G.fx.puffs(e, 2.6, "fire", 4, .8)
		ter.daub(e, 3.2, 0, 1.0)
		wor.hurt(e, 3.0, 60 * k, "fire", d * 6)
		if randf() < .25:
			G.fx.decal(ground(e), 3.4, 5, "fire", 4)
	for c in foes(o + d * L * .5, L * .5 + 3.0):
		var v: Vector3 = c.mid() - o
		var x := v.dot(d)
		if x > 0 and x < L + 2.5 and (v - d * x).length() < .8 + x * .13 + c.rad:
			mag.strike(c, S("fire", 13 * k), 1, d * 2.0, true)


# ------------------------------------------------------------------ fifteen metres of you (see steed.gd)
func _k_gfist(_f: Vector3, aim: Vector3) -> void:
	var st = own.steed
	if st.k != "colossus":
		return
	var h: String = st.play("gcombo", aim)
	Sfx.at("slash", st.hand_at(h), 4, .4)
	await G.wait(.23)      # when the arm is out, and not before
	if st.k != "colossus":
		return
	var p: Vector3 = st.hand_at(h)
	_shake(.22, p)
	var d: Vector3 = (aim - p).normalized()
	G.fx.ring(p, 4.5, "wind", .25)
	G.fx.streaks(p, "wind", 14, 22, .5, .25, d)
	Sfx.at("boom_s", p, 4, .8)
	for c in foes(p + d * 1.0, 3.4):
		mag.strike(c, S("earth", 150), 1, d * 34 + Vector3(0, 12, 0))
		_shake(.3, p)
	wor.hurt(p, 3.2, 190, "", d * 16)
	if ter.h(p.x, p.z) > p.y - 1.6:
		ter.dent(ter.surf(p), 2.4, .6)
		G.fx.dust(ter.surf(p), 2.5)


func _k_gstamp(_f: Vector3, aim: Vector3) -> void:
	var st = own.steed
	if st.k != "colossus":
		return
	var h: String = st.play("gstomp", aim)
	await G.wait(.42)
	if st.k != "colossus":
		return
	_stamp_at(st.foot_at(h), 5.0, 210, .35)


func _k_gslam(_f: Vector3, aim: Vector3) -> void:
	var st = own.steed
	if st.k != "colossus":
		return
	st.play("gsmash", aim)
	Sfx.at("roar", own.mid(), 3, .6)
	await G.wait(.58)
	if st.k != "colossus":
		return
	var p: Vector3 = (st.hand_at("L") + st.hand_at("R")) * .5
	_stamp_at(p, 9.0, 360, 1.5)
	for i in 8:
		var a := i * TAU / 8
		G.fx.puffs(ter.surf(p + Vector3(cos(a), 0, sin(a)) * 6.0), 1.8, "earth", 4, .8)


func _stamp_at(p: Vector3, r: float, dmg: float, dig: float) -> void:
	var g: Vector3 = ter.surf(p)
	G.fx.ring(g, r * 1.6, "earth", .45, .5)
	G.fx.dust(g, r * .8)
	_shake(minf(.8, r * .09), g)
	Sfx.at("boom_m" if r > 6 else "boom_s", g, 5, .8)
	ter.dent(g, r * .55, dig)      # once. Not deeper every time
	wor.hurt(g, r * .8, 200, "", Vector3(0, 9, 0))
	for c in foes(g, r):
		mag.strike(c, S("earth", dmg), 1, (c.mid() - g).normalized() * 18 + Vector3(0, 14, 0))

