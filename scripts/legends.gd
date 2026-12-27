extends "res://scripts/caster.gd"
## The forty-nine spells that were never meant to be written down.
var hold := {}
var bees := []
var bats := []
var bounce := []
var clone_end := 0.0
var clone_sk := []
var tents := []
var ghosts := []
var bubbles := []


func S(el: String, dmg := 40.0, size := 1.0, tw := [], el2 := "") -> Dictionary:
	return {"leg": "", "id": "leg", "el": el, "el2": el2, "tw": tw, "size": size, "dmg": dmg, "form": "bolt", "mana": 0, "cd": 0}


func cast(s: Dictionary, from: Vector3, aim: Vector3) -> void:
	if s.leg not in ["tidebind", "telek", "stonecall", "breath", "blink", "cleave", "rainbow"]:
		_shout(s.name, D.EL[s.el].mid)
	call("_" + s.leg, from, aim)


func ground(p: Vector3) -> Vector3:
	return ter.surf(p)


func tick() -> float:
	return get_process_delta_time() * G.ts


func frame() -> Signal:
	return get_tree().process_frame


func foes(p: Vector3, r: float) -> Array:
	return mag.foes(p, r)


func pp() -> Vector3:
	return own.global_position


func ally(k: String, p: Vector3, sc := 1.0, life := 40.0, tint := Color(.5, 1, .8, .35)):
	return _spawn(k, p, {"team": 1, "scale": sc, "life": life, "tint": tint})


## sculpt over several frames so the ground visibly moves
func grow_land(p: Vector3, r: float, amt: float, time: float, pw := 1.4) -> void:
	var n := 14
	for i in n:
		ter.raise(p, r, amt / n, .8, pw)
		if i % 2 == 0:
			G.fx.dust(ground(p + _disc(r)), r * .3)
			_shake(.3, p)
			Sfx.at("rubble", p, 4, .7)
		await G.wait(time / n)


# ------------------------------------------------------------ destruction
func _nuke(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	G.fx.decal(p, 14, 0, "fire", 2.0, 1.4, 2.5)
	_mood(Color(.9, .25, .08), .55, 12)
	var b: Node3D = mag.body("fire", "light", .9)
	add_child(b)
	G.fx.trail(b, "fire", .9, 40, 1.0)
	b.global_position = p + Vector3(8, 90, 5)
	Sfx.at("whoosh_big", p, 10, .6)
	var t := 0.0
	while t < 1.7:
		await frame()
		t += tick()
		b.global_position = (p + Vector3(8, 90, 5)).lerp(p, minf(1, pow(t / 1.7, 1.7)))
	b.queue_free()
	_snd("nuke", 2)
	_flash(Color(1, .98, .9), 1.0)
	G.fx.ripple = .01
	_shake(1.0)
	G.fx.hitstop = .12
	_mood(Color(1, .38, .08), .95, 9)
	for i in 3:
		G.fx.light(p + Vector3(0, 6 + i * 9, 0), Color(1, .6, .2), 120, 14, 3.5)
	ter.crater(p, 27, 13, .3)
	ter.daub(p, 48, 0, 1.0)
	for c in foes(p, 46):
		mag.strike(c, S("fire", 1400), clampf(1.1 - c.global_position.distance_to(p) / 60, .2, 1), (c.global_position - p).normalized() * 40 + Vector3(0, 18, 0))
	wor.hurt(p, 38, 900, "fire")
	if pp().distance_to(p) < 55:
		own.vel += (pp() - p).normalized() * 22 + Vector3(0, 11, 0)
		own.air = true
	G.fx.ring(p, 75, "fire", 2.2, .10)
	G.fx.ring(p, 50, "light", 1.4, .16)
	G.fx.dome(p, 60, Color(1, .7, .4), 1.0)
	G.fx.flash_ball(p + Vector3(0, 6, 0), 26, G.fx.pal("fire"))
	wor.scatter("p_stone0", p + Vector3(0, 3, 0), 60, 34, Vector3(0, 16, 0), 1.6, Color("a08070"))
	for i in 14:
		var a := i * TAU / 14
		G.fx.puffs(ground(p + Vector3(cos(a), 0, sin(a)) * 24) + Vector3(0, 1.5, 0), 7, "fire", 7, 3.4, Color(.45, .36, .34), .4, .05)
	for i in 9:   # the stem
		G.fx.puffs(p + Vector3(0, 2 + i * 4.2, 0), 7.5 - absf(i - 4) * .4, "fire", 9, 5.5 - i * .1, Color(.30, .22, .24), 1.6, .16)
		await G.wait(.07)
	for k in 2:   # the cap
		for i in 11:
			var a := i * TAU / 11 + k * .3
			G.fx.puffs(p + Vector3(cos(a) * (12 - k * 5), 37 + k * 6, sin(a) * (12 - k * 5)), 9.5, "fire", 9, 5.8, Color(.32, .23, .25), 1.2, .20)
		await G.wait(.1)
	G.fx.ring(p + Vector3(0, 0, 0), 60, "fire", 1.8, .08)
	for i in 30:
		await G.wait(.12)
		var q := p + _disc(30)
		G.fx.burst(ground(q) + Vector3(0, 1, 0), "fire", 10, 4, .5, 1.6)
		if i % 6 == 0:
			G.fx.decal(q, 6, 5, "fire", 3)


func _meteor(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	var src := p + (pp() - p).normalized() * -35 + Vector3(12, 95, 0)
	G.fx.decal(p, 12, 0, "fire", 1.8, .9, 2.2)
	_mood(Color(.75, .18, .05), .7, 3.5)
	var n := Node3D.new()
	add_child(n)
	var m := MeshInstance3D.new()
	m.mesh = G.mesh("rock_0")
	m.scale = Vector3.ONE * 5.5
	n.add_child(m)
	G.fx.mi(G.fx.sphere(), G.fx.orb_mat(G.fx.pal("fire"), 2.4, .5, 2.2), Vector3.ZERO, n).scale = Vector3.ONE * 5.6
	G.fx.trail(n, "fire", 5.5, 46, .8)
	G.fx.stream(n, "fire", 120, 1.4, .9, 6, 3)
	Sfx.at("whoosh_big", p, 10, .55)
	var t := 0.0
	n.global_position = src
	n.look_at(p)
	while t < 1.25:
		await frame()
		t += tick()
		n.global_position = src.lerp(p, minf(1, t / 1.25))
		m.rotation.x += tick() * 4
	n.queue_free()
	_flash(Color(1, .8, .5), .6)
	G.fx.ripple = .01
	_shake(1, p)
	G.fx.boom(p + Vector3(0, 1, 0), 15, "fire", "earth")
	G.fx.boom(p + Vector3(0, 4, 0), 10, "fire")
	Sfx.at("boom_l", p, 10, .7)
	ter.crater(p, 14, 7.5, .35)
	ter.daub(p, 22, 0, 1.0)
	G.fx.ring(p, 40, "earth", 1.1, .12)
	for i in 3:
		G.fx.decal(p + _disc(5), 13, 5, "fire", 7 + i)
	for c in foes(p, 20):
		mag.strike(c, S("fire", 520), 1.0, (c.global_position - p).normalized() * 26 + Vector3(0, 15, 0))
	wor.hurt(p, 19, 600, "fire")
	wor.scatter("p_stone0", p + Vector3(0, 2, 0), 44, 22, Vector3(0, 9, 0), 1.2, Color("80605a"))


func _volcano(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	_mood(Color(.5, .10, .04), .8, 14)
	_snd("nuke", -8, 1.5)
	await grow_land(p, 19, 17, 1.6, 1.3)
	ter.crater(p, 5.5, 4.5, .1)
	ter.daub(p, 17, 0, 1.0)
	var top := ground(p)
	for i in 5:
		G.fx.decal(p + _disc(6), 9, 5, "fire", 12, 1.5, 2.6)
	G.fx.boom(top + Vector3(0, 2, 0), 9, "fire")
	for i in 42:
		await G.wait(.2)
		var o := ground(p) + Vector3(0, 1.5, 0)
		if i % 2 == 0:
			G.fx.puffs(o + Vector3(0, 2, 0), 4.2, "fire", 7, 2.4, Color(.18, .13, .17), 3.0)
		var c = mag.nearest(p + _disc(20), 14)
		var tg: Vector3 = c.global_position if c else ground(p + _disc(26))
		var fl := 1.7
		var v := (tg - o) / fl
		v.y = (tg.y - o.y + .5 * 20 * fl * fl) / fl
		var q: Node3D = mag.shoot(o, v, S("fire", 85, 1, [], "earth"), 1, 3.6, .7)
		q.grav = 20
		_shake(.18, p)
		if i % 3 == 0:
			Sfx.at("boom_m", o, 3, .8)


func _blackhole(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim) + Vector3(0, 6, 0)
	_mood(Color(.06, .02, .16), .95, 7)
	var core: MeshInstance3D = G.fx.mi(G.fx.sphere(), G.shader_mat("hole", {"mode": 0.0, "col": Color("8a5aff"), "strength": 1.0}), p)
	core.scale = Vector3.ONE * .1
	var disks := []
	for i in 3:
		var f := func(t): return .55 + t * 1.5
		var m: MeshInstance3D = G.fx.mi(G.fx.lathe("acc", f, .06, 56, 8), G.fx.swirl_mat([Color("fff0ff"), [Color("ff9a5a"), Color("a86aff"), Color("5a8aff")][i], Color("2a0a5e")], {"rep": Vector2(2, 1.4), "scroll": Vector2(1.6 + i * .5, .5), "twist": 2.6, "fade_a": .1, "fade_b": .5, "cut": .36, "power": 2.6}), p)
		m.rotation = Vector3(.35 - i * .3, 0, .2 * i)
		m.scale = Vector3.ONE * .1
		disks.append(m)
	var fl: Dictionary = mag.field(p, 32, 95, 0, 8, 6.2)
	_snd("void", 4, .5)
	var t := 0.0
	var tk := 0.0
	while t < 6.0:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var k := minf(1, t * 1.6) * (1.0 + t * .10)
		core.scale = Vector3.ONE * 5.2 * k
		for i in 3:
			disks[i].scale = Vector3.ONE * (4.6 + i * 1.0) * k
			disks[i].rotate_y(dt * (2 + i))
		_shake(.18, p)
		for q in wor.debris:
			if q.p.distance_to(p) < 3:
				q.t = 0
		if tk <= 0:
			tk = .2
			ter.crater(ground(p), 5 + t * 1.6, .75, .02)
			wor.hurt(p - Vector3(0, 4, 0), 6 + t * 2.4, 130, "void", Vector3(0, 5, 0))
			wor.scatter("p_stone0", ground(p + _disc(12)) + Vector3(0, .5, 0), 3, 4, Vector3(0, 9, 0), .7, Color("a08a78"))
			G.fx.streaks(p + G.rv(8), "void", 5, 14, .7, .4)
			for c in foes(p, 6):
				mag.strike(c, S("void", 55), 1, Vector3.ZERO, true)
	fl.until = 0
	for m in disks:
		m.queue_free()
	var tw := create_tween()
	tw.tween_property(core, "scale", Vector3.ONE * .05, .25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	await tw.finished
	core.queue_free()
	_flash(Color(.8, .7, 1), .7)
	G.fx.ripple = .01
	G.fx.boom(p, 14, "void", "arcane")
	for c in foes(p, 18):
		mag.strike(c, S("void", 320), 1, (c.global_position - p).normalized() * 30 + Vector3(0, 12, 0))


# ------------------------------------------------------------ summoning
func _raise(_f: Vector3, aim: Vector3) -> void:
	_mood(Color(.05, .22, .16), .7, 4)
	_snd("horn", -2, .7)
	for i in 7:
		var p := ground(pp() + Vector3(cos(i * TAU / 7), 0, sin(i * TAU / 7)) * 3.6)
		G.fx.decal(p, 1.8, 0, "shadow", 1.6, .3)
		G.fx.pillar(p, .7, 6, "shadow", .8)
		G.fx.dust(p, 1.2)
		ter.daub(p, 1.2, 2, 1.0)
		wor.scatter("p_stone0", p, 3, 5, Vector3.ZERO, .3, Color("8a6a50"))
		var a = ally("skeleton", p - Vector3(0, 1.6, 0), 1.0 if i > 0 else 1.7, 45, Color(.4, 1, .75, .3))
		a.put("stag", .8)
		Sfx.at("bones", p, 2)
		await G.wait(.12)


func _golem(_f: Vector3, aim: Vector3) -> void:
	var p := ground(pp() + own.facing() * 5)
	G.fx.decal(p, 5, 0, "earth", 2, .5)
	mag.field(p + Vector3(0, 3, 0), 9, 30, 20, 20, 1.0)
	wor.scatter("p_stone0", p, 26, 7, Vector3.ZERO, 1.0)
	await G.wait(1.0)
	G.fx.boom(p + Vector3(0, 1, 0), 3.5, "earth", "light")
	ter.crater(p, 3, 1)
	ally("golem", p, 1.35, 60, Color(.75, 1, .6, .35))


func _below(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	_mood(Color(.14, .04, .2), .85, 9)
	ter.crater(p, 8, 2.4, .2)
	for i in 3:
		G.fx.decal(p, 10, 7, "shadow", 9, 0, 1.2)
	_snd("roar", 2, .5)
	for i in 8:
		var a := i * TAU / 8 + G.to(.2)
		var q := ground(p + Vector3(cos(a), 0, sin(a)) * randf_range(3.5, 6.5)) - Vector3(0, .5, 0)
		var n: Node3D = G.model("tentacle")
		add_child(n)
		n.global_position = q
		n.scale = Vector3.ONE * .05
		n.rotation.y = randf() * TAU
		var tw := create_tween()
		tw.tween_property(n, "scale", Vector3.ONE * randf_range(1.6, 2.5), .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tents.append({"n": n, "sk": n.find_children("*", "Skeleton3D", true, false)[0], "end": G.now + 9, "ph": randf() * 9, "cd": randf_range(.5, 1.4), "hit": 0.0, "dir": 0.0})
		G.fx.burst(q, "shadow", 20, 8, .4, .8)
		wor.scatter("p_stone0", q, 3, 7, Vector3.ZERO, .5, Color("806a60"))
		wor.hurt(q, 2.4, 200, "void")
		await G.wait(.07)


func _dragon(_f: Vector3, aim: Vector3) -> void:
	var d := aim - pp()
	d.y = 0
	d = d.normalized()
	var p := ground(aim)
	var n: Node3D = G.model("dragon")
	add_child(n)
	n.scale = Vector3.ONE * 3.4
	var c = load("res://scripts/creature.gd").new()
	c.sk = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in c.sk.get_bone_count():
		c.bi[c.sk.get_bone_name(i)] = i
	c.mdl = n.get_child(0)
	_mood(Color(.55, .14, .06), .8, 6)
	_snd("roar", 6, .55)
	var a := p - d * 95 + Vector3(0, 34, 0)
	var b := p + d * 120 + Vector3(0, 46, 0)
	var t := 0.0
	var tk := 0.0
	n.look_at_from_position(a, b)
	n.rotate_y(PI)
	while t < 5.2:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var k := t / 5.2
		var q := a.lerp(b, k)
		q.y = maxf(lerpf(a.y, b.y, k) - sin(k * PI) * 26, ter.h(q.x, q.z) + 11)
		n.global_position = q
		var br := 1.0 if k > .26 and k < .74 else 0.0
		c.dragon_pose(c, t * .8, br, br)
		_shake(.12, q)
		if br > 0 and tk <= 0:
			tk = .07
			var o: Vector3 = q + d * 8.5 + Vector3(0, 6.6, 0)
			var g := ground(q + d * 20 + _disc(2.5))
			G.fx.streaks(o, "fire", 12, 60, 2.4, .5, (g - o).normalized())
			G.fx.puffs(o.lerp(g, .5), 2.6, "fire", 5, .5)
			G.fx.puffs(g + Vector3(0, 1, 0), 4.6, "fire", 8, 1.5)
			G.fx.light(g + Vector3(0, 3, 0), Color("ff8a2a"), 26, 7, .4)
			ter.crater(g, 4.2, 1.1)
			ter.daub(g, 6, 0, 1.0)
			wor.hurt(g + Vector3(0, 1, 0), 6, 170, "fire", d * 10)
			G.fx.decal(g, 5.5, 5, "fire", 6)
			Sfx.at("fire", g, 8, .6)
			for e in foes(g, 7):
				mag.strike(e, S("fire", 110), 1, d * 12 + Vector3(0, 9, 0), true)
	n.queue_free()
	c.free()


func _bees(from: Vector3, aim: Vector3) -> void:
	_snd("nature", 0, 1.4)
	for i in 30:
		var n: Node3D = MeshInstance3D.new()
		n.mesh = G.mesh("bee")
		add_child(n)
		n.global_position = from + G.rv(.4)
		n.scale = Vector3.ONE * randf_range(1.6, 2.6)
		bees.append({"n": n, "v": (aim - from).normalized() * 9 + G.rv(7), "end": G.now + 11 + randf(), "cd": randf(), "o": G.rv(1.2)})


func _poultry(from: Vector3, aim: Vector3) -> void:
	_snd("cluck", 4, .6)
	for i in 12:
		var n: Node3D = G.model("chicken")
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				mi.set_surface_override_material(k, G.shader_mat("crystal", {"tint": Color(.6, 1, .9, .85), "emit": .9, "jelly": 1.0}))
		add_child(n)
		n.scale = Vector3.ONE * 1.7
		n.global_position = pp() + _disc(1.5)
		G.fx.stream(n, "shadow", 16, .3, .6, 1, .3)
		ghosts.append({"n": n, "v": (aim - from).normalized() * 9 + Vector3(G.to(6), 7, G.to(6)), "end": G.now + 7 + i * .1})
		await G.wait(.06)


func _clones(_f: Vector3, _a: Vector3) -> void:
	for c in own.clones:
		if is_instance_valid(c):
			c.queue_free()
	own.clones.clear()
	clone_sk.clear()
	clone_end = G.now + 20
	for i in 3:
		var n: Node3D = G.model("hero")
		add_child(n)
		n.scale = Vector3.ONE * 1.12
		n.global_position = pp()
		load("res://scripts/look.gd").apply(n, own.my_look())
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				mi.get_surface_override_material(k).set_shader_parameter("tint", Color([Color("ff8ae0"), Color("8ac8ff"), Color("ffe08a")][i], .45))
		var st: Node3D = G.model("staff")
		n.add_child(st)
		st.position = Vector3(-.36, .62, .12)
		own.clones.append(n)
		clone_sk.append(n.find_children("*", "Skeleton3D", true, false)[0])
		G.fx.puffs(pp() + _disc(2), 1, "arcane", 7, .6, Color("ffd8ff"))


# ------------------------------------------------------------ yourself
func _fly(_f: Vector3, _a: Vector3) -> void:
	own.states["fly"] = G.now + 32
	own.vel.y = 13
	own.air = true
	G.fx.ring(pp(), 5, "wind", .6)
	G.fx.puffs(pp(), 2, "wind", 10, .8, Color.WHITE)
	var w := Node3D.new()
	own.mdl.add_child(w)
	w.position = Vector3(0, .66, -.16)
	var ms := []
	for s in [1, -1]:
		for i in 3:
			var m: MeshInstance3D = G.fx.mi(G.fx.crescent(), G.fx.swirl_mat([Color.WHITE, Color("c8fff0"), Color("6ad8d0")], {"rep": Vector2(.5, 1.4), "scroll": Vector2(.1, -.8), "cut": .20, "fade_a": .02, "fade_b": .12, "power": 1.8}), Vector3(s * .1, .1 - i * .06, 0), w)
			m.scale = Vector3(1.0, 1, 1.25) * (1.15 - i * .24)
			ms.append([m, s, i])
	var tr: Node = G.fx.trail(w, "wind", .22, 24, .5)
	while own.has_state("fly") and not own.dead:
		await frame()
		var fl := sin(own.t * (5 if own.vel.y > 2 else 2.5))
		for q in ms:
			var s: float = q[1]
			q[0].rotation = Vector3(-PI / 2 + .3, 0, s * (-1.35 - q[2] * .38 + fl * .22))
			q[0].position.x = s * .72
	tr.dead = true
	w.queue_free()
	_toast("Your wings fade", Color("b8f5dc"))


func _aura(el: String, st: String, dur: float) -> void:
	own.states[st] = G.now + dur
	var a: GPUParticles3D = G.fx.stream(own, el, 50, .34, .8, 2.0, .6)
	a.position.y = .9
	while own.has_state(st) and not own.dead:
		await G.wait(.2)
	a.emitting = false
	G.fx.free_later(a, 1.5)


func _titan(_f: Vector3, _a: Vector3) -> void:
	_aura("earth", "titan", 26)
	G.fx.boom(pp() + Vector3(0, .5, 0), 5, "earth")
	ter.crater(pp(), 4, 1.2)
	_toast("Right-click: titan punch. Jump high and land hard", Color("ffc890"))


func _giant(_f: Vector3, _a: Vector3) -> void:
	_aura("nature", "giant", 26)
	G.fx.pillar(pp(), 4, 16, "nature", 1.0)
	_snd("horn", 0, .8)


func _phoenix(_f: Vector3, _a: Vector3) -> void:
	phoenix_burst()
	_aura("fire", "phoenix", 45)


func phoenix_burst() -> void:
	_flash(Color("ffd08a"), .5)
	G.fx.boom(pp() + Vector3(0, 1, 0), 9, "fire", "light")
	G.fx.ring(pp(), 16, "fire", .9, .4)
	for i in 10:
		var a := i * TAU / 10
		G.fx.pillar(ground(pp() + Vector3(cos(a), 0, sin(a)) * 5), 1.0, 9, "fire", .9)
	ter.daub(pp(), 9, 0, 1.0)
	for c in foes(pp(), 11):
		mag.strike(c, S("fire", 190), 1, (c.global_position - pp()).normalized() * 18 + Vector3(0, 9, 0))
	wor.hurt(pp(), 8, 120, "fire")
	own.heal(G.max_hp())


func _mist(_f: Vector3, _a: Vector3) -> void:
	own.states["mist"] = G.now + 5.5
	own.states["haste"] = G.now + 5.5
	G.fx.puffs(pp() + Vector3(0, .8, 0), 1.8, "blood", 12, .8, Color("4a0a20"))
	var n := []
	for i in 12:
		var b: Node3D = mag.body("shadow" if i % 2 else "blood", "", .2)
		add_child(b)
		b.global_position = own.mid()
		G.fx.trail(b, "blood" if i % 3 == 0 else "shadow", .25, 14, .35)
		n.append(b)
	var tk := 0.0
	while own.has_state("mist"):
		await frame()
		tk -= tick()
		for i in n.size():
			var w := G.now * (3.0 + i * .2) + i * 1.7
			n[i].global_position = n[i].global_position.lerp(own.mid() + Vector3(cos(w) * 1.3, sin(w * 1.4) * .8, sin(w) * 1.3), .3)
		if tk <= 0:
			tk = .25
			for c in foes(own.mid(), 5):
				mag.strike(c, S("blood", 26, 1, ["vampire"]), 1, Vector3.ZERO, true)
				G.fx.trail_between(c.mid(), own.mid(), "blood")
	for b in n:
		b.queue_free()
	G.fx.puffs(pp() + Vector3(0, .8, 0), 1.4, "blood", 9, .6, Color("4a0a20"))


func _blink(_f: Vector3, aim: Vector3) -> void:
	var a := pp()
	var d := aim - a
	var to := a + d.limit_length(60)
	to -= d.normalized() * .8
	to.y = maxf(to.y, ter.walk(to.x, to.z)) + .1
	for p in [a, to]:
		G.fx.dome(p + Vector3(0, 1, 0), 2.2, Color("ff8af0"), .4)
		G.fx.burst(p + Vector3(0, 1, 0), "arcane", 36, 8, .3, .7)
		G.fx.decal(p, 2.6, 0, "arcane", .9, .15)
		G.fx.pillar(p, .7, 5, "arcane", .4)
	own.global_position = to
	own.vel = Vector3(0, 2, 0)
	_snd("arcane", -2, 1.3)
	mag.impact(to + Vector3(0, .5, 0), S("arcane", 40), 1, 3)


# ------------------------------------------------------------ time and space
func _timestop(_f: Vector3, _a: Vector3) -> void:
	_snd("time", 4, .6)
	_snd("void", -2, .8)
	G.fx.grey = 0
	G.fx.grey_goal = 1.0
	G.main.stop_until = G.player.t + 7.0
	if ghost:   # you were not invited: a moment of being furniture
		if G.net.at_war(actor) and _near_me():
			G.player.put("frozen", 2.0)
	_toast("Spells you cast now will hang in the air until time returns", Color("a8fff0"))


## a wall of time rolls out to the horizon, and everything behind it is as it was
var unmaking := false
func _rewind(_f: Vector3, _a: Vector3) -> void:
	own.hp = G.max_hp()
	own.mana = G.max_mana()
	if unmaking:
		return
	unmaking = true
	var o := pp()
	var T = G.terrain   # every computer turns back its own copy of the world
	var W = G.world
	_snd("time", 4, .5)
	_snd("whoosh_big", 3, .55)
	_mood(Color(.10, .45, .42), .7, 4)
	G.fx.decal(o, 34, 6, "time", 3.6, 0, 1.4)
	var flat := func(_t): return 1.0
	var walls := []
	for i in 3:
		var m: ShaderMaterial = G.fx.swirl_mat(G.fx.pal("time"), {"rep": Vector2([110, 72, 44][i], [.35, .5, .6][i]), "scroll": Vector2([-.5, .35, -.2][i], .3), "twist": 1.5, "cut": [.50, .57, .63][i], "fade_a": 0.0, "fade_b": .9, "power": 1.8})
		var q: MeshInstance3D = G.fx.mi(G.fx.lathe("hourwall", flat, 1.0, 96, 10), m, o - Vector3(0, 70, 0))
		q.extra_cull_margin = 3000
		walls.append(q)
	# what has changed, nearest first
	var close := []
	var tiles := []
	for k in T.mod:
		if T.tile_dist(k, o) < 90.0:
			close.append(k)
		else:
			tiles.append([T.tile_dist(k, o), k])
	var things := []
	for e in W.props:
		if not e.on or e.get("ch", 0.0) > 0 or e.has("burn"):
			things.append([Vector2(e.p.x - o.x, e.p.z - o.z).length(), e])
	var homes := []
	for b in W.B.list:
		if b.alive < b.pc.size() or b.burn.size() > 0 or b.pc.any(func(z): return z.ch > 0):
			homes.append([maxf(0.0, b.p.distance_to(o) - b.r), b])
	for l in [tiles, things, homes]:
		l.sort_custom(func(x, y): return x[0] > y[0])   # taken from the back
	var steps := [.25, .35, .5, .7, 1.0]
	var st := 0.0
	var t := 0.0
	var shown := 0
	var beat := 0.0
	while t < 4.6 or not tiles.is_empty() or not things.is_empty() or not homes.is_empty():
		await frame()
		var dt := tick()
		t += dt; st -= dt; beat -= dt
		var R := 6.0 + 45.0 * t + 62.0 * t * t
		if t > 4.6:
			R = 9000.0
		for i in 3:
			if is_instance_valid(walls[i]):
				var rr: float = minf(R, 2400.0) * [1.0, .95, .86][i]
				walls[i].scale = Vector3(rr, [230.0, 200.0, 170.0][i] + rr * .8, rr)   # keeps its height in the sky as it goes
				walls[i].material_override.set_shader_parameter("prog", smoothstep(3.5, 4.6, t))
		if beat <= 0 and t < 3.8:
			beat = .3
			_snd("time", -2 - t * 3, 1.3 - t * .25)
			_shake(.15, o)
		# the fire dies as the wall goes over it
		for k in W.fire.cells.keys():
			if W.fire.cells[k].p.distance_to(o) < R:
				W.fire.cells.erase(k)
		for i in range(W.debris.size() - 1, -1, -1):
			if W.debris[i].p.distance_to(o) < R:
				W.debris.remove_at(i)
		for c in crowd():
			if c.team == 1 and not c.dead and c.hp < c.maxhp and c.global_position.distance_to(o) < R:
				c.hp = c.maxhp
		# the ground nearby eases back all together, the rest as the wall reaches it
		if st <= 0 and not steps.is_empty():
			st = .13
			var q: float = steps.pop_front()
			for k in close:
				T.mend(k, q)
		var stop := Time.get_ticks_usec() + 5000
		while Time.get_ticks_usec() < stop:
			var did := false
			if not tiles.is_empty() and tiles[-1][0] < R:
				T.mend(tiles.pop_back()[1], 1.0)
				did = true
			for i in 6:
				if not things.is_empty() and things[-1][0] < R:
					var e: Dictionary = things.pop_back()[1]
					var near: bool = shown < 140 and Vector2(e.p.x - o.x, e.p.z - o.z).length() < 130
					shown += int(near)
					W.regrow_(e, near)
					did = true
			if not homes.is_empty() and homes[-1][0] < R:
				W.B.rebuild(homes.pop_back()[1].p, 0)
				did = true
			if not did:
				break
	for q in walls:
		if is_instance_valid(q):
			q.queue_free()
	# anything that caught fire or fell while the wall was on its way
	for e in W.props:
		if e.get("ch", 0.0) > 0 or e.has("burn"):
			W.regrow_(e, false)
	W.fire.clear()
	unmaking = false


func _gravflip(_f: Vector3, _a: Vector3) -> void:
	var p := pp()
	_mood(Color(.2, .1, .4), .8, 5)
	G.fx.decal(p, 26, 0, "void", 4.4, .8, 1.5)
	_snd("void", 3, 1.4)
	mag.field(p + Vector3(0, 6, 0), 28, 0, 6, 36, 3.6)
	for c in foes(p, 26):
		c.put("float", 3.6)
		c.vel.y = 9
	for i in 24:
		wor.scatter("p_stone0", ground(p + _disc(22)), 1, 3, Vector3(0, 9, 0), .8, Color("a08a78"))
	wor.hit_builds(p, 14, 60, Vector3(0, 8, 0))
	await G.wait(3.6)
	_snd("horn", 0, .5)
	for c in foes(p + Vector3(0, 6, 0), 34):
		c.st.erase("float")
		c.air = true
		c.vel = Vector3(0, -46, 0)
	for q in wor.debris:
		if q.p.distance_to(p) < 34:
			q.v = Vector3(0, -40, 0)
	await G.wait(.25)
	_shake(.9)
	G.fx.ring(p, 30, "void", .8, .1)
	Sfx.at("boom_l", p, 5)


func _turnsky(_f: Vector3, _a: Vector3) -> void:
	_snd("time", 2, .8)
	_flash(Color(.7, 1, .95), .4)
	if G.net.client:   # whoever hosts turns the sky, for everyone
		return
	var a: float = G.day_t
	var f := func(v): G.day_t = fposmod(v, 1.0)
	var tw := create_tween()
	tw.tween_method(f, a, a + .5, 2.2).set_trans(Tween.TRANS_SINE)


func _iceage(_f: Vector3, _a: Vector3) -> void:
	var p := pp()
	_mood(Color(.62, .80, 1.0), .75, 12)
	_snd("ice", 4, .5)
	for i in 11:
		var r := 5.0 + i * 4.4
		ter.daub(p, r, 1, 1.0)
		G.fx.ring(p, r, "ice", .4, .10)
		for c in foes(p, r):
			if not c.has("frozen"):
				mag.strike(c, S("ice", 40), 1, Vector3.ZERO, true)
				c.put("frozen", 6.5)
		for k in 5:
			var a := randf() * TAU
			var q := ground(p + Vector3(cos(a), 0, sin(a)) * r * randf_range(.8, 1))
			mag.spike("icespike", q, randf_range(1.2, 3.6), 8, Vector3(G.to(.3), 0, G.to(.3)))
			G.fx.burst(q + Vector3(0, 1, 0), "ice", 8, 5, .4, 1.2)
		Sfx.at("ice", p + _disc(r), 2)
		await G.wait(.09)
	for i in 30:
		G.fx.burst(p + _disc(24) + Vector3(0, 12, 0), "ice", 14, 3, .3, 3.0)
		await G.wait(.25)


func _keep(_f: Vector3, _a: Vector3) -> void:
	var p := pp()
	_snd("earth", 4, .6)
	for k in 10:
		for i in 26:
			var a := i * TAU / 26
			ter.raise(p + Vector3(cos(a), 0, sin(a)) * 8.2, 1.9, .58 * (1.25 if i % 4 < 2 else .9), .9, .7)
		_shake(.25)
		for i in 4:
			G.fx.dust(p + Vector3(cos(i * 1.57 + k), .1, sin(i * 1.57 + k)) * 8, 2)
		await G.wait(.045)
	for c in foes(p, 10):
		c.damage(60 * G.power(), "earth", (c.global_position - p).normalized() * 22 + Vector3(0, 12, 0))


# ------------------------------------------------------------ crowd control & silliness
func _shrink(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	G.fx.dome(p, 13, Color("c8ff8a"), .6)
	_snd("poison", 2, 1.6)
	for c in foes(p, 13):
		c.put("shrink", 13)
		c.put("curse", 13)
		G.fx.burst(c.mid(), "poison", 18, 4, .25, .7)


func _midas(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	_snd("coin", 2, .6)
	_snd("legend", -8)
	G.fx.ring(p, 14, "light", .8, .3)
	_mood(Color(.7, .5, .1), .5, 2)
	for c in foes(p, 13):
		if not is_instance_valid(c) or c.dead:
			continue
		c.put("gold", 9)
		G.fx.burst(c.mid(), "light", 26, 5, .3, .9, 1)
		Sfx.at("metal", c.global_position, 2, .8)
		await G.wait(.06)


func _dance(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 1.1; sm.height = 2.2; sm.radial_segments = 14; sm.rings = 8
	ball.mesh = sm
	ball.material_override = G.fx.gold_mat()
	add_child(ball)
	ball.global_position = p + Vector3(0, 8, 0)
	_mood(Color(.35, .08, .4), .7, 9)
	var end := G.now + 9.0
	var i := 0
	var sc := [523, 523, 784, 659, 523, 784, 880, 659]
	while G.now < end:
		var h := fmod(i * .13, 1.0)
		var col := Color.from_hsv(h, .8, 1)
		G.fx.light(p + Vector3(cos(i * 1.1) * 6, 3, sin(i * 1.1) * 6), col, 18, 7, .35)
		G.fx.decal(p + _disc(9), 3.4, 4, "arcane", .5, 0, 1.6, [col, col, col])
		G.fx.burst(ball.global_position, "arcane", 8, 9, .35, .8, 7, [Color.WHITE, col, col])
		_snd("xp", -6, sc[i % 8] / 1318.0 * 1.0)
		if i % 2 == 0:
			_snd("step", 2, .5)
		for c in foes(p, 14):
			c.put("dance", .8)
			if i % 4 == 0:
				mag.strike(c, S("arcane", 14), 1, Vector3.ZERO, true)
		ball.rotation.y += .4
		i += 1
		await G.wait(.21)
	G.fx.boom(ball.global_position, 5, "arcane", "light")
	ball.queue_free()


func _cheese(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	mag.cloud(p + Vector3(0, 20, 0), 10, "light", 6)
	for i in 24:
		await G.wait(.18)
		var q: Node3D = mag.shoot(p + _disc(11) + Vector3(0, 22, 0), Vector3(G.to(3), -14, G.to(3)), S("light", 70, 1, ["bounce"]), 1, 3.0, 1.0, false)
		q.grav = 26
		q.spin = 6
		q.body.queue_free()
		var m := MeshInstance3D.new()
		m.mesh = G.mesh("i_mooncheese")
		m.scale = Vector3.ONE * randf_range(5, 10)
		q.add_child(m)
		q.body = m
		if i % 5 == 0:
			own.heal(8)


func _bubble(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	_snd("water", 2, 1.4)
	for c in foes(p, 13):
		c.put("bubble", 5)
		c.vel.y = 5
		var b: MeshInstance3D = G.fx.mi(G.fx.sphere(), G.shader_mat("hole", {"mode": 2.0, "col": Color("8ae0ff"), "strength": 1.0}), c.mid())
		b.scale = Vector3.ONE * .1
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector3.ONE * (c.rad + c.hgt * .8 + .4), .5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		bubbles.append({"n": b, "c": c, "end": G.now + 4.6})


func _bouncy(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	G.fx.decal(p, 14, 7, "poison", 13, 0, 1.0)
	G.fx.decal(p, 14, 0, "poison", 13, .5, 1.6)
	bounce.append({"p": p, "end": G.now + 13})


func _finale(from: Vector3, aim: Vector3) -> void:
	_mood(Color(.05, .04, .16), .75, 7)
	for i in 16:
		var a := from
		var top := pp() + (aim - from).normalized() * 14 + _disc(15) + Vector3(0, randf_range(13, 22), 0)
		var n := Node3D.new()
		add_child(n)
		n.global_position = a
		G.fx.trail(n, "light", .25, 20, .4)
		var tw := create_tween()
		tw.tween_property(n, "global_position", top, .55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(_firework.bind(n, i))
		Sfx.at("whoosh_big", a, -6, 1.9)
		await G.wait(.2)


func _firework(n: Node3D, i: int) -> void:
	var p := n.global_position
	n.queue_free()
	var col := Color.from_hsv(fmod(i * .17, 1.0), .75, 1)
	G.fx.burst(p, "arcane", 90, 15, .5, 1.6, i % 3 if i % 3 != 2 else 8, [Color.WHITE, col, col])
	G.fx.streaks(p, ["fire", "arcane", "water", "nature", "light"][i % 5], 40, 26, 1.0, .7)
	G.fx.light(p, col, 40, 6, .5)
	Sfx.at("boom_m", p, 2, 1.3)
	for k in 5:
		var q: Node3D = mag.shoot(p, G.rv(14), S(["fire", "arcane", "storm", "light"][k % 4], 34, 1, ["homing"]), 1, 2.0, .18)
		q.grav = 7
		q.soft = true


func _wildwood(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	_snd("nature", 3, .7)
	for i in 5:
		ter.heal(p, 22, .4)
		ter.daub(p, 22, 3, -.7)
		G.fx.ring(p, 6 + i * 4, "nature", .6, .15)
		await G.wait(.05)
	mag.sprout(p, 15, 26)
	for i in 14:
		var q := p + _disc(14)
		q.y = ter.h(q.x, q.z)
		if q.y < .4 or q.distance_to(pp()) < 2 or wor.near(q, 1.5).size() > 0:
			continue
		var e: Dictionary = wor.add_prop(["tree_oak", "tree_oak2", "birch", "maple", "tree_blossom", "willow"].pick_random(), q - Vector3(0, .1, 0), randf_range(.9, 1.5), randf() * TAU, true)
		wor.regrow(e)
		G.fx.burst(q + Vector3(0, 2, 0), "nature", 20, 6, .35, 1.0)
		_shake(.12, q)
		for c in foes(q, 3):
			mag.strike(c, S("nature", 90), 1, Vector3(0, 13, 0))
		Sfx.at("treefall", q, -4, 1.7)
		await G.wait(.09)
	own.heal(40)


func _thunder(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	_mood(Color(.10, .10, .20), .92, 11)
	mag.cloud(p + Vector3(0, 26, 0), 17, "storm", 10)
	var end := G.now + 10
	while G.now < end:
		var q := ground(p + _disc(19))
		var c = mag.nearest(p + _disc(14), 14)
		if c:
			q = c.global_position
		var a := p + Vector3(G.to(9), 25, G.to(9))
		G.fx.bolt(a, q, "storm", .42, .32, 6, .14)
		_flash(Color(.85, .85, 1), .22)
		Sfx.at("storm", q, 6, .7)
		mag.impact(q + Vector3(0, .5, 0), S("storm", 105), 1, 3.0)
		for i in 3:
			G.fx.burst(p + _disc(17) + Vector3(0, 12, 0), "water", 14, 3, .22, 1.0)
		for e in foes(p, 19):
			e.put("wet", 3)
		await G.wait(randf_range(.16, .5))


func _swords(_f: Vector3, aim: Vector3) -> void:
	var p := ground(aim)
	G.fx.decal(p, 13, 0, "metal", 5, .5, 2)
	for i in 46:
		var q := p + _disc(12)
		if i % 3 == 0:
			var c = mag.nearest(q, 8)
			if c:
				q = c.global_position
		var b: Node3D = mag.shoot(q + Vector3(5, 34, -4), Vector3(-5, -34, 4).normalized() * 70, S("metal", 52, 1.35), 1, 1.8, .5)
		b.soft = i % 6 != 0
		b.on_end = func(hp: Vector3, _c):
			mag.impact(hp, S("metal", 52, 1.35), 1, 1.8, _c, true)
			mag.spike("sword", ter.surf(hp) - Vector3(0, .5, 0), 1.7, 3.0, Vector3(G.to(.25), 0, G.to(.25)))
			ter.crater(hp, 1.6, .5)
		await G.wait(.06)


func _swapworld(from: Vector3, aim: Vector3) -> void:
	var l := ["poly", "starfall", "wildwood", "tornado", "meteor", "bees", "gravflip", "cheese", "below", "thunder", "raise", "dance", "finale", "swords", "tsunami", "iceage", "poultry", "midas", "volcano", "dragon"]
	l.shuffle()
	for i in 3:
		_shout(D.LEG[l[i]][0] + "?", Color.from_hsv(randf(), .6, 1))
		call("_" + l[i], from, own.aim_pos())
		await G.wait(.9)


# ------------------------------------------------------------ held spells: bending, breath, telekinesis
func _keep_hold(id: String) -> bool:
	hold["seen"] = Time.get_ticks_msec()
	if hold.get("id", "") == id:
		return false
	hold = {"id": id, "seen": Time.get_ticks_msec(), "t": 0.0, "n": [], "born": Time.get_ticks_msec()}
	return true


func _tidebind(from: Vector3, _aim: Vector3) -> void:
	if _keep_hold("tidebind"):
		var h := Node3D.new()
		add_child(h)
		h.global_position = from
		hold["h"] = h
		hold["v"] = Vector3.ZERO
		hold["hits"] = {}
		hold["tr"] = G.fx.trail(h, "water", .55, 60, 1.25, true)
		hold["ball"] = mag.body("water", "", .5)
		h.add_child(hold.ball)
		_snd("water", 0)


func _stonecall(_from: Vector3, aim: Vector3) -> void:
	_keep_hold("stonecall")
	if hold.n.size() < 7:
		var g := ground(pp() + own.facing() * 4 + _disc(4))
		ter.crater(g, 1.8, .8, .3)
		G.fx.dust(g, 1.6)
		Sfx.at("earth", g, 2)
		var m := MeshInstance3D.new()
		m.mesh = G.mesh("rock_0")
		add_child(m)
		m.global_position = g
		m.scale = Vector3.ONE * randf_range(.7, 1.2)
		hold.n.append(m)


func _telek(_from: Vector3, aim: Vector3) -> void:
	if not _keep_hold("telek"):
		return
	_snd("arcane", -3, .7)
	var c = _hot()
	if c == null:
		c = mag.nearest(aim, 5)
	if c and not c.boss:
		hold["c"] = c
		return
	var best = null
	var bd := 7.0
	for e in wor.near(aim, 5):
		var d: float = e.p.distance_to(aim)
		if d < bd and not e.has("solid") and e.k != "tree_ancient" and not e.k.begins_with("redrock"):
			bd = d
			best = e
	if best:
		wor.vanish(best)
		var m := MeshInstance3D.new()
		m.mesh = G.mesh(best.k)
		m.scale = Vector3.ONE * best.s
		add_child(m)
		m.global_position = best.p
		hold["prop"] = m
		ter.crater(best.p, 1.8, .7)
		G.fx.dust(best.p, 2)
		Sfx.at("rubble", best.p, 3)
	else:
		wor.hit_builds(aim, 3.2, 60, Vector3(0, 6, 0))
		hold["deb"] = true


func _breath(from: Vector3, aim: Vector3) -> void:
	_keep_hold("breath")
	var o: Vector3 = own.mid() + Vector3(0, .45 * own.size, 0) + own.facing() * .4
	var d := (aim - o).normalized()
	G.fx.streaks(o, "fire", 9, 34, 1.2, .5, d)
	for i in 3:
		G.fx.puffs(o + d * (2.5 + i * 3.2), .7 + i * .55, "fire", 4, .45)
	G.fx.light(o + d * 4, Color("ff8a2a"), 15, 5, .15)
	if hold.t <= 0:
		hold.t = .3
		Sfx.at("fire", o, 1, .7)
	for c in foes(o + d * 6, 7):
		if d.angle_to((c.mid() - o).normalized()) < .42:
			mag.strike(c, S("fire", 17), 1, d * 3, true)
	var g: Vector3 = ter.ray(o, d, 11)
	if g.distance_to(o) < 10.5:
		ter.daub(g, 2.4, 0, 1.0)
		if randf() < .25:
			G.fx.decal(g, 2.2, 5, "fire", 2.5)
	wor.hurt(o + d * 7, 2.6, 24, "fire", d * 8)


func _release() -> void:
	var a: Vector3 = own.aim_pos()
	var H := hold
	hold = {}
	match H.id:
		"tidebind":
			var p: Vector3 = H.h.global_position
			var z := clampf(H.t * .32, .3, 2.0)
			var q: Node3D = mag.shoot(p, (a - p).normalized() * 46, S("water", 60 + 70 * z, 1, ["bounce"] if z > 1.5 else []), 1, 2.5 + z * 2.4, .5 + z * .5)
			q.life = 3
			H.tr.dead = true
			H.tr.life = .16   # the river follows the shot instead of hanging around the wand
			H.h.queue_free()
			_snd("whoosh_big", 0, 1.4)
		"stonecall":
			for m in H.n:
				var p: Vector3 = m.global_position
				var q: Node3D = mag.shoot(p, (a - p).normalized() * 46 + Vector3(0, 2, 0), S("earth", 70), 1, 3.4, .75)
				q.grav = 6
				m.queue_free()
				Sfx.at("earth", p, 0, 1.3)
				await G.wait(.07)
		"telek":
			if H.has("c") and is_instance_valid(H.c) and not H.c.dead:
				H.c.st.erase("float")
				H.c.air = true
				H.c.vel = (a - H.c.global_position).normalized() * 46 + Vector3(0, 6, 0)
				H.c.damage(30 * G.power(), "arcane")
			if H.has("prop") and is_instance_valid(H.prop):
				var p: Vector3 = H.prop.global_position + Vector3(0, 1, 0)
				var q: Node3D = mag.shoot(p, (a - p).normalized() * 44, S("arcane", 120, 1, [], "earth"), 1, 4.6, .8)
				q.body.queue_free()
				var m: Node3D = H.prop
				m.get_parent().remove_child(m)
				q.add_child(m)
				m.position = Vector3.ZERO
				q.body = m
				q.spin = 7
			for q in wor.debris:
				if q.p.distance_to(_hp()) < 5:
					q.z = false
					q.v = (a - q.p).normalized() * 42
			_snd("whoosh_big", 0, 1.7)


func _hp() -> Vector3:
	var o: Vector3 = own.mid()
	return o + (own.aim_pos() - o).normalized() * 7 + Vector3(0, 1.8, 0)


# ------------------------------------------------------------ upkeep
func _process(dt: float) -> void:
	if own == null:
		return
	var real := dt
	dt *= G.ts
	if hold.has("id"):
		hold.t += real if hold.id != "breath" else -real
		if Time.get_ticks_msec() - hold.seen > 420 or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not G.test and not G.shot and not ghost:
			_release()
		elif hold.id == "tidebind":
			var h: Node3D = hold.h
			var a: Vector3 = own.aim_pos()
			var c = mag.nearest(h.global_position, 6)
			var w = own.t * 5.0
			var o: Vector3 = own.mid()
			var want: Vector3 = c.mid() if c else o + (a - o).limit_length(17) + Vector3(cos(w), 1.0 + sin(w * 1.3) * .8, sin(w)) * 1.6
			hold.v = hold.v.lerp((want - h.global_position) * 6.0, minf(1, real * 6)).limit_length(34)
			var np: Vector3 = h.global_position + hold.v * real
			np.y = maxf(np.y, ground(np).y + .4)
			h.global_position = np
			hold.ball.scale = Vector3.ONE * (1.0 + minf(hold.t, 6) * .22)
			if is_instance_valid(hold.tr):
				hold.tr.width = .45 + minf(hold.t, 6) * .08
			for e in foes(np, 1.6):
				e.vel = e.vel.lerp(hold.v * .7, minf(1, real * 9))
				e.air = true
				if hold.hits.get(e, 0.0) < own.t:
					hold.hits[e] = own.t + .35
					mag.strike(e, S("water", 24), 1, Vector3.ZERO, true)
			wor.hurt(np, 1.1, 14, "water", hold.v * .3)
			if randf() < .2:
				ter.daub(np, 2.5, 0, -.5)
		elif hold.id == "stonecall":
			for i in hold.n.size():
				var an: float = own.t * 2.2 + i * TAU / hold.n.size()
				var want := pp() + Vector3(cos(an) * 2.4, 2.4 + sin(an * 2) * .3, sin(an) * 2.4)
				hold.n[i].global_position = hold.n[i].global_position.lerp(want, minf(1, real * 7))
				hold.n[i].rotation += Vector3(1, .7, 0) * real * 2
		elif hold.id == "telek":
			var p := _hp()
			if hold.has("c") and is_instance_valid(hold.c) and not hold.c.dead:
				hold.c.put("float", .3)
				hold.c.vel = (p - hold.c.global_position) * 8
			if hold.has("prop"):
				hold.prop.global_position = hold.prop.global_position.lerp(p - Vector3(0, 1.5, 0), minf(1, real * 7))
				hold.prop.rotation += Vector3(.3, .8, .2) * real
			for q in wor.debris:
				if q.p.distance_to(p) < 9:
					q.z = false
					q.v = q.v.lerp((p + (q.ax as Vector3) * 2.2 - q.p) * 5, minf(1, real * 6)) + Vector3(0, 22, 0) * real
			if randf() < .4:
				G.fx.burst(p, "arcane", 4, 3, .2, .5)
	for q in bees:
		var c = mag.nearest(q.n.global_position, 30)
		var tg: Vector3 = (c.mid() if c else pp() + Vector3(0, 2.4, 0)) + (q.o as Vector3) * (.6 if c else 1.6)
		q.v = q.v.lerp((tg - q.n.global_position).normalized() * 14 + G.rv(9), minf(1, dt * 5))
		q.n.global_position += q.v * dt
		if q.v.length() > .5:
			q.n.look_at(q.n.global_position + q.v)
		q.cd -= dt
		if c and q.cd <= 0 and q.n.global_position.distance_to(c.mid()) < c.rad + .7:
			q.cd = .45
			mag.strike(c, S("nature", 11, 1, [], "poison"), 1, G.rv(2), true)
		if G.now > q.end:
			G.fx.burst(q.n.global_position, "nature", 4, 2, .2, .4)
			q.n.queue_free()
	bees = bees.filter(func(q): return q.end > G.now)
	for q in ghosts:
		var c = mag.nearest(q.n.global_position, 40)
		var hv: Vector3 = ((c.global_position - q.n.global_position).normalized() * 12 if c else q.v)
		q.v.x = lerpf(q.v.x, hv.x, minf(1, dt * 4))
		q.v.z = lerpf(q.v.z, hv.z, minf(1, dt * 4))
		q.v.y -= 22 * dt
		var np: Vector3 = q.n.global_position + q.v * dt
		var g := ground(np).y
		if np.y < g:
			np.y = g
			q.v.y = 5
			if randf() < .3:
				Sfx.at("cluck", np, -2, .7)
		q.n.global_position = np
		q.n.rotation.y = atan2(q.v.x, q.v.z)
		if c and np.distance_to(c.global_position) < 1.4 + c.rad or G.now > q.end:
			q.end = 0
			mag.impact(np + Vector3(0, .5, 0), S("shadow", 95, 1, [], "fire"), 1, 3.6)
			q.n.queue_free()
	ghosts = ghosts.filter(func(q): return q.end > G.now)
	for q in tents:
		var tt: float = G.now * 2.0 + q.ph
		q.hit = maxf(0, q.hit - dt * 1.6)
		q.cd -= dt
		var c = mag.nearest(q.n.global_position, 9)
		if q.cd <= 0 and c:
			q.cd = randf_range(.9, 1.6)
			q.hit = 1.0
			q.dir = atan2(c.global_position.x - q.n.global_position.x, c.global_position.z - q.n.global_position.z)
			mag.strike(c, S("void", 80), 1, Vector3(G.to(14), 17, G.to(14)))
			G.fx.ring(c.global_position, 3, "shadow", .3)
			ter.crater(c.global_position, 1.8, .6)
			Sfx.at("boom_s", c.global_position, 0)
		q.n.rotation.y = lerp_angle(q.n.rotation.y, q.dir, minf(1, dt * 8)) if q.hit > 0 else q.n.rotation.y + dt * .3
		for i in range(1, 7):
			var bi: int = q.sk.find_bone("b%d" % i)
			q.sk.set_bone_pose_rotation(bi, Quaternion.from_euler(Vector3(sin(tt - i * .7) * .28 + sin(q.hit * PI) * .42, 0, cos(tt * .8 - i * .6) * .24)))
		if G.now > q.end:
			var n: Node3D = q.n
			var tw := create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * .05, .4)
			tw.tween_callback(n.queue_free)
	tents = tents.filter(func(q): return q.end > G.now)
	for q in bubbles:
		if is_instance_valid(q.c) and not q.c.dead and G.now < q.end:
			q.n.global_position = q.c.mid()
		else:
			G.fx.burst(q.n.global_position, "water", 26, 7, .3, .6, 3)
			Sfx.at("splash", q.n.global_position, 0, 1.5)
			q.n.queue_free()
			q.end = 0
			if is_instance_valid(q.c) and not q.c.dead:
				q.c.st.erase("bubble")
				q.c.air = true
				q.c.vel.y = -8
				mag.strike(q.c, S("water", 60))
	bubbles = bubbles.filter(func(q): return q.end > 0)
	for z in bounce:
		for c in crowd():
			if not c.air and c.global_position.distance_to(z.p) < 14 and c.d.get("fly", 0) == 0:
				c.air = true
				c.vel.y = randf_range(13, 20)
				Sfx.at("squish", c.global_position, 0, 1.4)
				G.fx.ring(c.global_position, 1.8, "poison", .3)
		var P = G.player
		if not P.air and P.global_position.distance_to(z.p) < 14:
			P.vel.y = 17
			P.air = true
			G.fx.ring(P.global_position, 2.4, "poison", .35)
			_snd("squish", -4, 1.3)
	bounce = bounce.filter(func(z): return z.end > G.now)
	if own.clones.size() > 0:
		if G.now > clone_end:
			for c in own.clones:
				G.fx.puffs(c.global_position + Vector3(0, 1, 0), 1, "arcane", 8, .6, Color("ffd8ff"))
				c.queue_free()
			own.clones.clear()
			clone_sk.clear()
		else:
			for i in own.clones.size():
				var c: Node3D = own.clones[i]
				if c.get_meta("busy", 0.0) > G.now:
					continue
				var a: float = own.yaw + PI / 2 + (i - 1) * 1.1
				var w := pp() + Vector3(cos(-a), 0, sin(-a)) * 2.6
				w.y = maxf(ter.walk(w.x, w.z), pp().y - .5)
				c.global_position = c.global_position.lerp(w, minf(1, real * 8))
				c.rotation.y = own.mdl.rotation.y
				for k in own.sk.get_bone_count():
					clone_sk[i].set_bone_pose_rotation(k, own.sk.get_bone_pose_rotation(k))
	if ghost:
		return
	for c in crowd().duplicate():
		if c.has("shrink") and c.team in [0, 3] and not c.boss and c.global_position.distance_to(pp()) < 1.1 * own.size and not c.dead:
			G.fx.ring(c.global_position, 1.6, "poison", .3)
			Sfx.at("squish", c.global_position, 4)
			c.damage(c.hp + 50, "earth")
