extends "res://scripts/caster.gd"
## Turns spell recipes into mayhem.
const PROJ := preload("res://scripts/proj.gd")
var beams := {}         # one per caster
var kick_t := 0.0
var orbits := []
var traps := []
var serpents := []
var zones := []
var walls := []
var vort := []
var pets := []
var dealt := 0.0


# ------------------------------------------------------------ helpers
func nearest(p: Vector3, r: float, team := 0, skip := []):
	var b = null
	var bd := r
	for c in crowd():
		if c.dead or skip.has(c) or c.kind == "player" and c.hidden():      # what nobody can see, nothing can follow
			continue
		if c.team != team:
			# a friend is only chased by clever spells once the two of you are really fighting
			if team != 0 or c.team != 3 or not G.net.at_war(c):
				continue
		elif ghost and c.kind == "player" and not G.net.at_war(actor):
			continue
		var d: float = G.body(c, p).distance_to(p)
		if d < bd:
			bd = d
			b = c
	return b


## whoever you are pointing at: an enemy if there is one, otherwise anything alive, be it a deer or the mayor
func mark(p: Vector3, r: float):
	if not ghost and actor == null:
		var h = G.main.hot
		if h != null and is_instance_valid(h) and not h.dead and h.mid().distance_to(p) < r + 2.0 and h.team != 1:
			return h
	var c = nearest(p, r)
	if c != null:
		return c
	var bd := r
	for q in crowd():
		if q.dead or q.kind == "player" or not G.prey(q) or q.team == 3:
			continue
		var l: float = G.body(q, p).distance_to(p)
		if l < bd:
			bd = l
			c = q
	return c


## the things that circle somebody invisible would give them away
func _unseen(n: Node3D) -> void:
	if not ghost:
		return
	n.visible = not own.hidden()
	var tr = n.get_meta("tr", null)
	if is_instance_valid(tr) and tr is Node3D:
		tr.visible = n.visible


func foes(p: Vector3, r: float) -> Array:
	var o := []
	for c in crowd():
		if G.prey(c) and not c.dead and G.body(c, p).distance_to(p) < r + c.rad:
			o.append(c)
	return o


func field(p: Vector3, r: float, pull: float, spin := 0.0, lift := 0.0, dur := 1.0, key := "") -> Dictionary:
	var f := {"p": p, "r": r, "pull": pull, "spin": spin, "lift": lift, "until": G.now + dur, "key": key, "ghost": ghost}
	G.fields.append(f)
	return f


func force(p: Vector3, mine := true, theirs := true) -> Vector3:
	var o := Vector3.ZERO
	for f in G.fields:
		if not (theirs if f.ghost else mine):
			continue
		var d: Vector3 = f.p - p
		var flat := Vector3(d.x, 0, d.z)
		var l: float = flat.length() if f.spin != 0 else d.length()
		if l > f.r:
			continue
		var q: float = 1.0 - l / f.r
		var dir := (flat if f.spin != 0 else d).normalized()
		o += dir * f.pull * (.35 + q) + Vector3(-dir.z, 0, dir.x) * f.spin * (.4 + q)
		o.y += f.lift * (.3 + q)
	return o


var frail := 1.0         # what a shadow throws is mostly shadow


func power_of(s: Dictionary, k := 1.0) -> float:
	return s.dmg * k * frail * G.power() * (own.dmg_mul() if own else 1.0)


## damage a single creature with everything the spell carries
func strike(c, s: Dictionary, k := 1.0, push := Vector3.ZERO, quiet := false) -> void:
	if ghost:
		return
	if G.main.stopped() and not s.has("npc"):   # it will hurt when time gets round to it
		if G.main.owed.size() < 400:
			G.main.owed.append([c, s, k, push])
		G.fx.burst(c.mid(), s.el, 5, 3, .2, .4)
		return
	var tw: Array = s.tw
	var d := power_of(s, k) * (1.2 if "pierce" in tw else 1.0)
	if s.has("npc"):
		G.npc = true
		c.damage(s.dmg * k, s.el, push, "", quiet)
		G.npc = false
		return
	var got: float = c.damage(d, s.el, push, s.el2, quiet)
	dealt += got
	if actor == null:
		G.net.angered(c)
	if "vampire" in tw or s.el == "blood" or s.el2 == "blood" or own.has_buff("blood"):
		own.heal(got * (.12 if "vampire" in tw else .06), got > 20)
	if s.el == "light" or s.el2 == "light":
		own.heal(got * .05, false)


## where a spell meets the world. All forms end here, so every twist works with every form.
func impact(p: Vector3, s: Dictionary, k := 1.0, r := 2.4, direct = null, soft := false, depth := 0) -> void:
	r *= s.size
	var tw: Array = s.tw
	if "pull" in tw and not soft:
		field(p, r * 3.2, 46, 0, 6, .55)
		G.fx.dome(p, r * 1.6, D.EL["void"].mid, .4)
	if soft:
		G.fx.burst(p, s.el, 12, 5.0, .24, .55)
		if s.el2 != "":
			G.fx.burst(p, s.el2, 7, 5.0, .22, .55)
		G.fx.light(p, D.EL[s.el].mid, r * 3.0, 2.5, .2)
		if s.el == "storm" or s.el2 == "storm":
			G.fx.bolt(p + Vector3(G.to(3), 9, G.to(3)), p, "storm", .10, .18)
	else:
		G.fx.boom(p, r, s.el, s.el2)
	Sfx.at(D.EL[s.el].snd, p, -5 if soft else 0)
	for c in foes(p, r):
		var q: float = clampf(1.15 - G.body(c, p).distance_to(p) / (r + c.rad) * .6, .4, 1.0)
		if c == direct:
			q = 1.0
		var dir: Vector3 = (c.mid() - p).normalized() + Vector3(0, .5, 0)
		if s.has("npc") and c.team != 0:
			continue
		strike(c, s, k * q, dir * (3.0 + r * 1.7))
	if s.has("npc"):   # villagers do not blow up their own village
		return
	ground(p, r, s.el, k)
	if s.el2 != "" and s.el2 != s.el:
		ground(p, r * .8, s.el2, k)
	wor.hurt(p, r * 1.1, power_of(s, k) * 1.4, s.el)
	if s.el2 == "fire":
		wor.hurt(p, r, 2, "fire")
	if s.get("form", "") != "nova":
		knock_player(p, r)
	if depth > 0:
		return
	if "chain" in tw or s.el == "storm":
		var from := p
		var done := [direct]
		for i in (4 if "chain" in tw else 1):
			var c = nearest(from, 11.0, 0, done)
			if c == null:
				break
			done.append(c)
			G.fx.bolt(from, c.mid(), s.el, .11, .25)
			strike(c, s, k * .5)
			from = c.mid()
	if soft:
		return
	if "volatile" in tw:
		_later_boom(p + _disc(r * .6), s, k * .55, r * .95, .16)
		_later_boom(p + _disc(r * .9), s, k * .45, r * .8, .30)
	if "split" in tw:
		for i in 4:
			var a := i * TAU / 4 + randf()
			var q := shoot(p + Vector3(0, .8, 0), Vector3(cos(a) * 8, 8, sin(a) * 8), s, k * .38, 1.5, .55)
			q.grav = 20
			q.soft = true
			q.homing = 1.2
	if "linger" in tw:
		zone(p, r * 1.25, s, 5.0, k * .16)


func _later_boom(p: Vector3, s: Dictionary, k: float, r: float, t: float) -> void:
	await G.wait(t)
	impact(ter.surf(p) + Vector3(0, .5, 0), s, k, r / s.size, null, false, 1)


func knock_player(p: Vector3, r: float) -> void:
	if ghost:
		return
	var pl = own
	var d: Vector3 = pl.mid() - p
	if d.length() < r * 1.1 and r > 2.0 and pl.t > kick_t:
		kick_t = pl.t + .5   # blasts lift you once, they never stack into a rocket
		var n := d.normalized()
		pl.vel += Vector3(n.x, 0, n.z) * minf(r * 1.6, 16.0)
		pl.vel.y = maxf(pl.vel.y, minf(r * 1.7, 11.0) if not pl.air else 5.0)
		pl.air = true


## what each element does to the land itself
func ground(p: Vector3, r: float, el: String, k := 1.0) -> void:
	var T = ter
	var g: float = maxf(T.under(p.x, p.z, p.y), T.pond(p.x, p.z, p.y))
	if p.y - g > r * 1.1:
		return
	match el:
		"fire":
			T.daub(p, r * 1.25, 0, 1.0)
			T.daub(p, r * 1.2, 1, -1.0)
			if r > 2.6:
				T.crater(p, r * .62, r * .30)
				G.fx.decal(p, r * 1.2, 2, "fire", 2.6)
			if r > 2.0:
				G.fx.decal(p, r * .9, 5, "fire", 3.2)
		"water":
			T.daub(p, r * 1.3, 0, -.9)
			G.fx.decal(p, r * 1.1, 1, "water", .9)
		"ice":
			T.daub(p, r * 1.5, 1, 1.0)
			G.fx.decal(p, r * 1.3, 3, "ice", 1.6, .35, 1.3)
		"storm":
			T.daub(p, r * .6, 0, .9)
			G.fx.decal(p, r * .9, 5, "storm", .9)
		"earth":
			if r > 2.2:
				T.crater(p, r * .85, r * .42, .4)
				wor.scatter("p_stone0", p + Vector3(0, .6, 0), int(3 + r), 4 + r, Vector3.ZERO, .3 + r * .09, Color("b09a86"))
			G.fx.dust(p, r * .8)
		"wind":
			for q in wor.debris:
				if q.p.distance_to(p) < r * 2:
					q.z = false
					q.v += (q.p - p).normalized() * 9 + Vector3(0, 8, 0)
			for it in wor.items:
				if it.p.distance_to(p) < r * 2:
					it.v = (own.global_position - it.p).normalized() * 6 + Vector3(0, 6, 0)
		"nature":
			T.heal(p, r * 1.6, .55)
			sprout(p, r, int(2 + r))
		"light":
			T.daub(p, r * 1.6, 3, -.8)
		"shadow":
			G.fx.decal(p, r * 1.1, 7, "shadow", 1.6)
		"poison":
			G.fx.decal(p, r * 1.1, 4, "poison", 2.0, 0, .9)
			if r > 2.6:
				T.crater(p, r * .5, r * .18, .1)
		"metal":
			T.daub(p, r * .8, 2, .9)
			if r > 2.6:
				T.crater(p, r * .6, r * .34)
		"void":
			if r > 1.6:
				T.crater(p, r * .8, r * .55, .05)
			G.fx.decal(p, r * 1.4, 7, "void", 1.4)
		"time":
			T.heal(p, r * 1.8, .9)
			wor.rebuild(p, r)
			G.fx.decal(p, r * 1.2, 6, "time", 1.6)
		"arcane":
			G.fx.decal(p, r * 1.2, 0, "arcane", .9, .2)
			if r > 2.6:
				T.crater(p, r * .6, r * .28)
		"blood":
			G.fx.decal(p, r, 5, "blood", 1.6)


func sprout(p: Vector3, r: float, n: int) -> void:
	for i in n:
		var q: Vector3 = ter.at(p + _disc(r))
		if q.y < .4:
			continue
		var f := MeshInstance3D.new()
		f.mesh = G.mesh("flower")
		var m: ShaderMaterial = G.shader_mat("toon", {"tint": [Color("ff7ab0"), Color("ffe05a"), Color("8ab0ff"), Color.WHITE].pick_random()})
		m.set_shader_parameter("tint", Color(m.get_shader_parameter("tint"), .8))
		f.material_override = m
		add_child(f)
		f.global_position = q + Vector3(0, .35, 0)
		f.rotation = Vector3(G.to(.4), randf() * TAU, G.to(.4))
		f.scale = Vector3.ONE * .05
		var tw := create_tween()
		tw.tween_property(f, "scale", Vector3.ONE * randf_range(1.2, 2.4), .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(7)
		tw.tween_property(f, "scale", Vector3.ONE * .02, .5)
		tw.tween_callback(f.queue_free)


## the physical look of each element in flight
func body(el: String, el2: String, size: float) -> Node3D:
	var root := Node3D.new()
	var c: Array = G.fx.pal2(el, el2)
	var model := ""
	match el:
		"ice": model = "icespike"
		"earth": model = "rock_0"
		"metal": model = "sword"
	if model != "":
		var m := MeshInstance3D.new()
		m.mesh = G.mesh(model)
		m.scale = Vector3.ONE * size * {"icespike": 1.35, "rock_0": 1.15, "sword": 2.1}[model]
		m.rotation.x = 0.0 if model == "rock_0" else -PI / 2
		root.add_child(m)
		if el2 != "" or el == "ice":
			G.fx.mi(G.fx.sphere(), G.fx.orb_mat(G.fx.pal(el2 if el2 != "" else el), 1.6, .4, 1.6), Vector3.ZERO, root).scale = Vector3.ONE * size * .8
	else:
		var tail: float = {"fire": 1.6, "water": 1.1, "wind": 1.8, "void": .1, "light": .8, "storm": .5, "nature": 1.0, "time": .3}.get(el, 1.0)
		var o: MeshInstance3D = G.fx.mi(G.fx.sphere(), G.fx.orb_mat(c, tail, .34 if el in ["fire", "wind", "shadow", "storm"] else .16, 1.1 if el in ["water", "blood", "poison"] else 2.0, 1.0 if el in ["water", "blood", "poison", "void"] else 0.0), Vector3.ZERO, root)
		o.scale = Vector3.ONE * size
		if el in ["void", "time", "arcane", "light"]:
			var f := func(t): return 1.5 + t * .35
			var rr: MeshInstance3D = G.fx.mi(G.fx.lathe("sat", f, .02, 32, 2), G.fx.swirl_mat(c, {"cut": .3, "fade_a": 0.0, "fade_b": 0.0, "scroll": Vector2(1.5, 0)}), Vector3.ZERO, root)
			rr.scale = Vector3.ONE * size
			rr.rotation.x = .5
	var st: GPUParticles3D = G.fx.stream(root, el, 46, .16 + size * .35, .5, 1.6, size * .5)
	st.position = Vector3.ZERO
	if el2 != "" and el2 != el:
		G.fx.stream(root, el2, 26, .14 + size * .3, .5, 1.8, size * .5)
	return root


func shoot(p: Vector3, v: Vector3, s: Dictionary, k := 1.0, r := 2.2, size := .32, trail := true) -> Node3D:
	var q := PROJ.new()
	q.mag = self
	q.s = s
	q.vel = v
	q.k = k
	q.r = r
	q.size = size * s.size
	var tw: Array = s.tw
	q.homing = 6.0 if "homing" in tw else 0.0
	q.pierce = 4 if "pierce" in tw else 0
	q.bounces = 3 if "bounce" in tw else 0
	add_child(q)
	q.global_position = p
	q.body = body(s.el, s.el2, q.size)
	q.add_child(q.body)
	if s.el == "earth":
		q.spin = 5.0
	if trail:
		G.fx.trail(q, s.el, q.size * 1.0, 16, .28, false, G.fx.pal2(s.el, s.el2))
	return q


# ------------------------------------------------------------ casting
func resolve(s: Dictionary) -> Dictionary:
	var q := s.duplicate()
	if "wild" in s.tw and not s.has("res"):
		q["res"] = true
		q.el = D.EL.keys().pick_random()
	return q


func cast(s0: Dictionary, from: Vector3, aim: Vector3, echo := false, by: Node3D = null) -> void:
	if s0.leg != "":
		legs.cast(s0, from, aim)
		return
	var s := resolve(s0)
	var tw: Array = s.tw
	if "homing" in tw:
		var c = mark(aim, 14.0)
		if c:
			aim = c.mid()
	var n := 2 if "twin" in tw and s.form not in ["beam", "dash", "orbit", "nova"] else 1
	var side := (aim - from).cross(Vector3.UP).normalized()
	for i in n:
		var o := side * ((i - .5) * 2.0) * (2.4 if s.form in ["wall", "rain", "vortex", "trap", "wave", "bomb", "fangs"] else .8) if n > 1 else Vector3.ZERO
		_form(s, from + (o * .4 if n > 1 else Vector3.ZERO), aim + o, 1.0, by)
	if s.el == "blood" and not echo and s.form != "beam":
		own.hp = maxf(5, own.hp - 3)
	if "echo" in tw and not echo and s.form != "beam":
		await G.wait(.45)
		if is_instance_valid(own):
			G.fx.burst(own.hand(), s.el, 10, 3, .2, .4)
			cast(s0, own.hand(), own.aim_pos(), true)


func _form(s: Dictionary, from: Vector3, aim: Vector3, k: float, by: Node3D = null) -> void:
	var me: Node3D = by if by else own
	var dir := (aim - from).normalized()
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	if flat.length() < .5:
		flat = own.facing()
	var z: float = s.size
	Sfx.at(D.EL[s.el].snd, from, -2)
	if s.el2 != "" and s.el2 != s.el:
		Sfx.at(D.EL[s.el2].snd, from, -7)
	match s.form:
		"bolt":
			G.fx.streaks(from, s.el, 8, 9, .4, .25, dir)
			shoot(from, dir * 40.0, s, k, 2.3, .34)
		"barrage":
			for i in 9:
				var v := (dir + G.rv(.38) + Vector3(0, .25, 0)).normalized() * 24
				var q := shoot(from, v, s, k, 1.3, .17)
				q.soft = true
				q.homing = maxf(q.homing, 3.5)
				q.target = mark(aim, 12)
				if i % 2 == 0:
					Sfx.at(D.EL[s.el].snd, from, -9, 1.5)
				await G.wait(.045)
		"nova":
			var c: Vector3 = me.global_position
			var rr := 8.0 * z
			G.fx.ring(c, rr * 1.15, s.el, .55, .55)
			if s.el2 != "":
				G.fx.ring(c, rr * .8, s.el2, .7, .4)
			G.fx.dome(c, rr, D.EL[s.el].mid, .4)
			_shake(.4, c)
			for i in 14:
				var a := i * TAU / 14
				G.fx.puffs(c + Vector3(cos(a), .1, sin(a)) * rr * .55, 1.1, s.el, 4, .7, D.EL[s.el].edge)
			impact(c + Vector3(0, .6, 0), _without(s, []), k, 8.0)
			for i in 5:
				ter.daub(c, rr, {"fire": 0, "ice": 1}.get(s.el, 2), 1.0 if s.el in ["fire", "ice"] else .0001)
		"bomb":
			var d := Vector2(aim.x - from.x, aim.z - from.z).length()
			var t := clampf(d / 20.0, .45, 1.3)
			var v := flat * d / t
			v.y = (aim.y - from.y + .5 * 24 * t * t) / t
			var q := shoot(from, v, s, k, 5.4, .52)
			q.grav = 24
			q.life = 6
		"blade":
			var q := PROJ.new()
			q.mag = self
			q.s = s; q.vel = dir * 34; q.k = k; q.size = 1.15 * z; q.cut = true; q.life = 1.1; q.pierce = 99
			add_child(q)
			q.global_position = from
			q.body = Node3D.new()
			q.add_child(q.body)
			var c: Array = G.fx.pal2(s.el, s.el2)
			for i in 2:
				var m: MeshInstance3D = G.fx.mi(G.fx.crescent(), G.fx.swirl_mat(c, {"rep": Vector2(.6, 1.6), "scroll": Vector2(0, 2.5), "cut": .16 + i * .16, "fade_a": .1, "fade_b": .1, "power": 2.4 - i}), Vector3(0, 0, i * .18), q.body)
				m.scale = Vector3.ONE * (1.7 + i * .5) * z
				m.rotation.z = .25 if randf() < .5 else -.25
			G.fx.stream(q, s.el, 70, .24, .5, 2.0, .9 * z)
			Sfx.at("slash", from)
			q.on_end = _blade_end.bind(s, k)
		"wall": _wall(s, aim, flat, k)
		"rain": _rain(s, aim, k)
		"orbit": _orbit(s, k, me)
		"familiar": _pet(s, k, me)
		"vortex": _vortex(s, ter.surf(from + flat * 3.5), flat, k)
		"trap":
			var p: Vector3 = ter.surf(aim)
			var n: MeshInstance3D = G.fx.decal(p, 2.6 * z, 0, s.el, 60, .4)
			traps.append({"p": p, "n": n, "s": s, "k": k, "t": G.now + .5, "end": G.now + 58})
			if traps.size() > 8:
				var o: Dictionary = traps.pop_front()
				if is_instance_valid(o.n):
					o.n.queue_free()
		"wave": _wave(s, me.global_position + flat * 1.5, flat, k)
		"fangs": _fangs(s, me.global_position + flat * 2.0, flat, k)
		"serpent":
			var h := Node3D.new()
			add_child(h)
			h.global_position = from
			var t = G.fx.trail(h, s.el, .62 * z, 34, .75, true, G.fx.pal2(s.el, s.el2))
			var b := body(s.el, s.el2, .55 * z)
			h.add_child(b)
			serpents.append({"n": h, "s": s, "k": k, "v": dir * 20, "end": G.now + 4.5, "hits": {}, "b": b, "tr": t})
		"dash":
			if by: _ghost_dash(by, dir, s, k)
			else: own.dash(dir, s, k)


func _blade_end(p: Vector3, _c, s: Dictionary, k: float) -> void:
	if "linger" in s.tw or "volatile" in s.tw or "split" in s.tw:
		impact(p, s, k * .6, 2.2)
	else:
		G.fx.burst(p, s.el, 16, 6, .3, .5)


## a copy of you dashes through its foes, then walks back into line
func _ghost_dash(by: Node3D, dir: Vector3, s: Dictionary, k: float) -> void:
	by.set_meta("busy", G.now + .55)
	var h := Node3D.new()
	add_child(h)
	h.global_position = by.global_position + Vector3(0, 1, 0)
	var tr = G.fx.trail(h, s.el, .8 * s.size, 24, .5, true, G.fx.pal2(s.el, s.el2))
	var hit := []
	for i in 9:
		await G.wait(.034)
		if not is_instance_valid(by):
			break
		var q: Vector3 = by.global_position + dir * 1.5
		q.y = maxf(q.y, ter.walk(q.x, q.z))
		by.global_position = q
		h.global_position = q + Vector3(0, 1, 0)
		for c in foes(q, 1.8 * s.size):
			if not hit.has(c):
				hit.append(c)
				strike(c, s, k, dir * 8 + Vector3(0, 6, 0))
	tr.dead = true
	impact(h.global_position, s, k * .8, 2.6)
	h.queue_free()


func _without(s: Dictionary, w: Array) -> Dictionary:
	var q := s.duplicate()
	q.tw = s.tw.filter(func(t): return t not in w)
	return q


func do_beam(s0: Dictionary, from: Vector3, aim: Vector3, tick: bool, who := 0) -> void:
	var beam: Dictionary = beams.get(who, {})
	if not beam.has("n") or beam.id != s0.id:
		stop_beam(who)
		var s := resolve(s0)
		var f := func(t): return 1.0 - .55 * exp(-t * 26.0)
		var n := Node3D.new()
		add_child(n)
		for i in 2:
			var m: MeshInstance3D = G.fx.mi(G.fx.lathe("beam", f, 1.0, 20, 14), G.fx.swirl_mat(G.fx.pal2(s.el, s.el2), {"rep": Vector2(2, 3.0 + i * 2), "scroll": Vector2(.4, -5.0 - i * 2), "twist": 2.0 - i * 3.0, "cut": .2 + i * .24, "fade_a": .0, "fade_b": .02, "power": 2.4 - i * .6}), Vector3.ZERO, n)
			m.scale = Vector3(.16 + i * .16, 1, .16 + i * .16) * Vector3(s.size, 1, s.size)
			if s0.id == "Aray":      # a lamp with a very good lens: thin, clean and straight
				var lm := StandardMaterial3D.new()
				lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				lm.albedo_color = Color(1.0, .97, .86) if i == 0 else Color(1.0, .62, .20, .42)
				if i == 1:
					lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					lm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				m.material_override = lm
				m.scale = Vector3(.017, 1, .017) if i == 0 else Vector3(.046, 1, .046)
		beam = {"n": n, "s": s, "id": s0.id, "snd": 0.0, "w": 0.0}
		beams[who] = beam
	var s2: Dictionary = beam.s
	var c = mark(aim, 5.0) if "homing" in s2.tw else null
	if c:
		aim = c.mid()
	var d := aim - from
	beam.n.visible = true
	beam.n.global_position = from
	beam.n.global_basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1))
	beam["t"] = G.now
	beam["seen"] = Time.get_ticks_msec()
	G.fx.light(aim, D.EL[s2.el].mid, 8, 3, .12)
	Sfx.hum("%d_beam" % get_instance_id(), "beam", -14 if s0.id == "Aray" else -4, .8 + hash(s2.el) % 5 * .1, from)
	if tick:
		G.fx.burst(aim, s2.el, 6, 6, .26, .4)
		beam.w += 1
		for q in crowd():
			if G.prey(q) and not q.dead:
				var near := Geometry3D.get_closest_point_to_segment(q.mid(), from, aim)
				if near.distance_to(q.mid()) < q.rad + .4 * s2.size:
					strike(q, s2, 1.0, d.normalized() * 1.2, true)
		if int(beam.w) % 4 == 0 and s0.id != "Aray":      # (the lamp leaves everything standing)
			var pw := power_of(s2) * 3.0
			wor.hurt(aim, 1.2 * s2.size, pw, s2.el, d.normalized() * 5)
			ground(aim, 1.5 * s2.size, s2.el)
			if s2.el in ["fire", "light", "arcane", "storm", "metal", "earth", "void"]:
				ter.crater(aim, 1.3 * s2.size, .35)
				ter.daub(aim, 1.8 * s2.size, 0, .8)
			if int(beam.w) % 12 == 0 and ("volatile" in s2.tw or "split" in s2.tw or "linger" in s2.tw or "chain" in s2.tw):
				impact(aim, s2, 2.0, 1.8)


func stop_beam(who := 0) -> void:
	var beam: Dictionary = beams.get(who, {})
	if beam.has("n") and is_instance_valid(beam.n):
		beam.n.queue_free()
	beams.erase(who)


func zone(p: Vector3, r: float, s: Dictionary, dur: float, k: float) -> void:
	if zones.size() > 14:
		return
	p = ter.surf(p)
	var d: MeshInstance3D = G.fx.decal(p, r, 7 if s.el in ["water", "void", "shadow", "wind", "poison"] else 2, s.el, dur)
	var h := Node3D.new()
	add_child(h)
	h.global_position = p + Vector3(0, .3, 0)
	G.fx.stream(h, s.el, int(14 * r), .36, 1.0, 2.0, r * .7)
	var f = null
	if s.el == "fire" or s.el2 == "fire":
		f = G.fx.flames(p + Vector3(0, .2, 0), r * .6)
	G.fx.free_later(h, dur)
	if f:
		G.fx.free_later(f, dur)
	zones.append({"p": p, "r": r, "s": s, "k": k, "end": G.now + dur, "n": G.now + .3})


func _wall(s: Dictionary, aim: Vector3, flat: Vector3, k: float) -> void:
	var side := flat.cross(Vector3.UP)
	var p: Vector3 = ter.surf(aim)
	var solid: String = {"ice": "icespike", "earth": "rockspike", "nature": "thorn", "metal": "sword"}.get(s.el, "")
	var w := {"a": p - side * 5 * s.size, "b": p + side * 5 * s.size, "s": s, "k": k, "end": G.now + 7.0, "n": G.now + .2, "nodes": []}
	if s.el == "earth":
		for i in 9:
			ter.raise(w.a.lerp(w.b, i / 8.0), 2.2 * s.size, 3.6 * s.size, .9, 1.0)
			G.fx.dust(w.a.lerp(w.b, i / 8.0), 1.6)
			if i % 3 == 0:
				Sfx.at("earth", p)
			await G.wait(.02)
		w["solid"] = false
	for i in 11:
		var q: Vector3 = ter.surf(w.a.lerp(w.b, i / 10.0))
		if solid != "" and s.el != "earth":
			var m := spike(solid, q, s.size * randf_range(1.2, 1.9), 7.0)
			w.nodes.append(m)
			G.fx.burst(q, s.el, 6, 5, .25, .5)
		elif solid == "":
			var f := func(t): return 1.0 - t * .35
			var m: MeshInstance3D = G.fx.mi(G.fx.lathe("wallc", f, 1.0, 20, 8), G.fx.swirl_mat(G.fx.pal2(s.el, s.el2), {"rep": Vector2(1.5, .8), "scroll": Vector2(.1 * (1 if i % 2 == 0 else -1), -.9), "twist": .4, "fade_a": .0, "fade_b": .8, "cut": .36, "power": 1.7}), q - Vector3(0, .3, 0))
			m.scale = Vector3(.8, .1, .8)
			var tw := create_tween()
			tw.tween_property(m, "scale", Vector3(.85, randf_range(3.2, 4.4) * s.size, .85), .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(6.2)
			tw.tween_property(m, "scale", Vector3(.3, .05, .3), .4)
			G.fx.free_later(m, 7.0)
			w.nodes.append(m)
		await G.wait(.02)
	walls.append(w)
	if s.el == "earth":   # the ground has come up, and everyone with it
		p = ter.surf(aim)
	impact(p, _without(s, ["split"]), k * .8, 2.0, null, true)


func spike(m: String, p: Vector3, sc: float, dur: float, tilt := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = G.mesh(m)
	add_child(n)
	n.global_position = p - Vector3(0, .2, 0)
	if G.player and G.player.cam: # keep big spikes out of the lens
		var eye: Vector3 = G.player.cam.global_position
		sc = minf(sc, maxf(.35, Vector2(p.x - eye.x, p.z - eye.z).length() * .55))
	n.rotation = tilt + Vector3(G.to(.16), randf() * TAU, G.to(.16))
	if m == "sword":
		n.rotation.x += PI
		n.global_position = p + Vector3(0, 1.1 * sc, 0)
	n.scale = Vector3(sc, .05, sc)
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * sc, .16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(dur)
	tw.tween_property(n, "scale", Vector3(sc * .8, .02, sc * .8), .35).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)
	return n


func cloud(p: Vector3, r: float, el: String, dur: float) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = p
	var c: Color = D.EL[el].edge
	var m: ShaderMaterial = G.shader_mat("puff", {"hot": c, "mid": D.EL[el].mid, "smoke": c.lerp(Color(.5, .5, .6), .45), "hot_t": -1.0, "smoke_t": -.6, "power": 1.0})
	for i in 11:
		var a := i * 2.4
		var n: MeshInstance3D = G.fx.mi(G.fx.sphere(), m, Vector3(cos(a), 0, sin(a)) * r * sqrt(i / 11.0) + Vector3(0, G.to(.5), 0), root)
		var q := r * randf_range(.32, .5)
		n.scale = Vector3.ONE * .05
		var tw := create_tween()
		tw.tween_property(n, "scale", Vector3(q, q * .6, q), .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(dur - .9)
		tw.tween_property(n, "scale", Vector3.ONE * .03, .4)
	G.fx.free_later(root, dur)
	return root


func _rain(s: Dictionary, aim: Vector3, k: float) -> void:
	var p: Vector3 = ter.surf(aim)
	var rr = 6.0 * s.size
	cloud(p + Vector3(0, 15, 0), rr, s.el, 4.6)
	G.fx.decal(p, rr, 0, s.el, 4.4, .3, 1.4)
	_mood(D.EL[s.el].edge.lerp(Color(.2, .2, .3), .4), .45, 4.0)
	for i in 26:
		await G.wait(.14)
		var q := p + _disc(rr)
		if s.el == "storm":
			var g: Vector3 = ter.surf(q)
			var c = mark(q, 5.0)
			if c:
				g = c.global_position
			G.fx.bolt(p + Vector3(G.to(rr * .5), 14, G.to(rr * .5)), g, "storm", .2, .25)
			impact(g + Vector3(0, .4, 0), s, k, 1.5, null, true)
		else:
			var b := shoot(q + Vector3(0, 14, 0), Vector3(G.to(2), -30, G.to(2)), s, k, 1.6, .26 if s.el not in ["earth", "ice"] else .42)
			b.soft = i % 5 != 0
			b.bounces = mini(b.bounces, 1)


func _orbit(s: Dictionary, k: float, me: Node3D = null) -> void:
	me = me if me else own
	for o in orbits:
		if o.me == me:
			for n in o.n:
				n.queue_free()
	orbits = orbits.filter(func(o): return o.me != me)
	var o := {"me": me, "s": s, "k": k, "n": [], "end": G.now + 14.0, "hits": {}}
	var cnt := 8 if "twin" in s.tw else 5
	for i in cnt:
		var b := body(s.el, s.el2, .32 * s.size)
		add_child(b)
		o.n.append(b)
		b.set_meta("tr", G.fx.trail(b, s.el, .26 * s.size, 14, .3))
	orbits.append(o)


func _pet(s: Dictionary, k: float, me: Node3D = null) -> void:
	var b := body(s.el, s.el2, .42 * s.size)
	add_child(b)
	b.global_position = (me if me else own).global_position + Vector3(1, 2, 0)
	for e in [-1, 1]:
		var w := SphereMesh.new(); w.radius = .10; w.height = .24
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(.08, .04, .14)
		G.fx.mi(w, m, Vector3(e * .17, .08, -.40) * s.size, b)
	b.set_meta("tr", G.fx.trail(b, s.el, .3, 16, .4))
	pets.append({"n": b, "s": s, "k": k, "end": G.now + 24, "cd": .6, "a": randf() * TAU, "v": Vector3.ZERO})
	if pets.size() > 8:
		var o: Dictionary = pets.pop_front()
		o.n.queue_free()


func _vortex(s: Dictionary, p: Vector3, dir: Vector3, k: float) -> void:
	var n: Node3D = G.fx.tornado(1.7 * s.size, 7.5 * s.size, s.el, G.fx.pal2(s.el, s.el2))
	n.global_position = p
	n.scale = Vector3.ONE * .1
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	vort.append({"n": n, "s": s, "k": k, "d": dir, "end": G.now + 5.5, "tk": 0.0, "f": field(p, 9.0 * s.size, 30, 26, 14, 5.5), "r": 3.2 * s.size})
	Sfx.at("whoosh_big", p, 2)


func _wave(s: Dictionary, p: Vector3, flat: Vector3, k: float) -> void:
	var w = 5.5 * s.size
	var root := Node3D.new()
	add_child(root)
	root.global_position = ter.surf(p)
	root.look_at(root.global_position + flat)
	var m: ShaderMaterial = G.fx.swirl_mat(G.fx.pal2(s.el, s.el2), {"rep": Vector2(3, 1.2), "scroll": Vector2(.15, -1.6), "twist": .0, "fade_a": .02, "fade_b": .12, "side": .10, "cut": .24, "power": 1.5})
	var mesh := crest()
	for i in 2:
		var n: MeshInstance3D = G.fx.mi(mesh, m, Vector3(0, 0, i * .9), root)
		n.scale = Vector3(w * (1.0 - i * .12), 2.6 * s.size * (1.0 - i * .35), 2.4 * s.size)
	G.fx.stream(root, s.el, 90, .4, .7, 4.0, w * .7)
	Sfx.at("whoosh_big", p, 1)
	var hit := []
	var t := 0.0
	var wood := 0.0
	while t < 1.5:
		await get_tree().process_frame
		var dt := get_process_delta_time() * G.ts
		t += dt
		p += flat * 21.0 * dt
		var g: Vector3 = ter.surf(p)
		root.global_position = g + Vector3(0, -.3 - maxf(0, t - 1.2) * 8.0, 0)
		wood -= dt
		for c in crowd():
			if G.prey(c) and not c.dead and not hit.has(c):
				var l: Vector3 = root.to_local(c.global_position)
				if absf(l.x) < w + c.rad and absf(l.z) < 1.8 and l.y < 4:
					hit.append(c)
					strike(c, s, k, flat * 14 + Vector3(0, 6, 0))
		if wood <= 0:
			wood = .13
			for q in [-.7, 0.0, .7]:
				var a: Vector3 = g + root.basis.x * w * q
				ground(a + Vector3(0, .3, 0), 1.9 if s.el != "earth" else 2.3, s.el)
				if s.el != "nature":
					ter.daub(a, 2.2, 2, .35)
				wor.hurt(a + Vector3(0, .8, 0), 1.8, 34 * k * s.size, s.el, flat * 6)
	impact(root.global_position + Vector3(0, .6, 0), s, k * .4, 2.6)
	root.queue_free()


func crest() -> Mesh:
	if G.fx.meshes.has("crest"):
		return G.fx.meshes["crest"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 13:
		var t := r / 12.0
		var a := t * 3.6
		for i in 33:
			var x := i / 16.0 - 1.0
			var h := 1.0 - x * x * .55
			var z := -(sin(a) * .55 * t + (1.0 - t) * -.7) * h - x * x * -.6
			st.set_uv(Vector2(i / 32.0, t))
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(x, (1.0 - cos(a * .82)) * .56 * h, z))
	for r in 12:
		for i in 32:
			var j := r * 33 + i
			for q in [j, j + 1, j + 33, j + 1, j + 34, j + 33]:
				st.add_index(q)
	G.fx.meshes["crest"] = st.commit()
	return G.fx.meshes["crest"]


func _fangs(s: Dictionary, p: Vector3, flat: Vector3, k: float) -> void:
	var m: String = {"ice": "icespike", "nature": "thorn", "metal": "sword", "earth": "rockspike"}.get(s.el, "rockspike")
	var side := flat.cross(Vector3.UP)
	var hit := []
	for i in 12:
		var q: Vector3 = ter.surf(p + flat * i * 1.55 + side * sin(i * 1.4) * .7)
		var sc: float = (.75 + i * .10) * s.size
		var n := spike(m, q, sc, 2.4, Vector3(0, 0, 0))
		if s.el not in ["ice", "nature", "metal", "earth"]:
			var c: Color = D.EL[s.el].mid
			n.material_override = G.shader_mat("crystal", {"tint": Color(c, 1), "emit": 1.0})
		G.fx.burst(q + Vector3(0, .5, 0), s.el, 10, 7, .26, .5)
		ter.daub(q, 1.5, 2, .9)
		Sfx.at(D.EL[s.el].snd, q, -5, 1.0 + i * .05)
		for c in foes(q + Vector3(0, .8, 0), 1.5 * sc):
			if not hit.has(c):
				hit.append(c)
				strike(c, s, k, Vector3(0, 9, 0))
		wor.hurt(q + Vector3(0, .5, 0), 1.4 * sc, power_of(s, k), s.el)
		if i == 11:
			impact(q + Vector3(0, .5, 0), s, k * .7, 2.6)
		elif i % 3 == 0:
			ground(q, 1.6, s.el)
			_shake(.12, q)
		await G.wait(.035)


# ------------------------------------------------------------ things that persist
func _process(dt: float) -> void:
	dt *= G.ts
	G.fields = G.fields.filter(func(f): return f.until > G.now)
	for who in beams.keys():
		if Time.get_ticks_msec() - beams[who].get("seen", 0) > 120:
			stop_beam(who)
	if own == null:
		return
	var pp: Vector3 = own.global_position
	for z in zones:
		if G.now > z.n:
			z.n = G.now + .45
			for c in foes(z.p, z.r):
				strike(c, z.s, z.k, Vector3.ZERO, true)
			if z.s.el in ["nature", "light"]:
				if G.player.global_position.distance_to(z.p) < z.r and (not ghost or not G.net.at_war(actor)):
					G.player.heal(3, false)
	zones = zones.filter(func(z): return z.end > G.now)
	for w in walls:
		for c in crowd():
			if G.prey(c) and not c.dead:
				var q := Geometry3D.get_closest_point_to_segment(c.global_position, w.a, w.b)
				var d: Vector3 = c.global_position - q
				d.y = 0
				if d.length() < 1.1 + c.rad:
					c.global_position += d.normalized() * dt * 6.0
					if G.now > w.n:
						strike(c, w.s, w.k * .5, d.normalized() * 4, true)
		if G.now > w.n:
			w.n = G.now + .4
	walls = walls.filter(func(w): return w.end > G.now)
	for o in orbits:
		if not is_instance_valid(o.me):
			o.me = own
		var op: Vector3 = o.me.global_position
		for i in o.n.size():
			_unseen(o.n[i])
			var a = G.now * 3.4 + i * TAU / o.n.size()
			var rr := 2.3 * lerpf(1.0, o.s.size, .6)
			o.n[i].global_position = o.n[i].global_position.lerp(op + Vector3(cos(a) * rr, 1.0 + sin(G.now * 2 + i) * .35, sin(a) * rr), .5)
			for c in foes(o.n[i].global_position, .5):
				if o.hits.get(c, 0.0) < G.now:
					o.hits[c] = G.now + .5
					strike(c, o.s, o.k, (c.global_position - op).normalized() * 6)
					impact(o.n[i].global_position, o.s, .2, 1.0, null, true)
		if G.now > o.end:
			for n in o.n:
				G.fx.burst(n.global_position, o.s.el, 10, 4, .2, .4)
				n.queue_free()
	orbits = orbits.filter(func(o): return o.end > G.now)
	for q in pets:
		q.a += dt * 1.3
		_unseen(q.n)
		var want := pp + Vector3(cos(q.a) * 1.7, 2.1 + sin(q.a * 2) * .3, sin(q.a) * 1.7)
		q.n.global_position = q.n.global_position.lerp(want, minf(1, dt * 4))
		var c = nearest(q.n.global_position, 20)
		if c and q.n.global_position.distance_to(c.mid()) > .2:
			q.n.look_at(c.mid())
		q.cd -= dt
		if q.cd <= 0 and c:
			q.cd = .85
			var b := shoot(q.n.global_position, (c.mid() - q.n.global_position).normalized() * 26, q.s, q.k, 1.3, .2)
			b.soft = true
			Sfx.at(D.EL[q.s.el].snd, q.n.global_position, -9, 1.4)
		if G.now > q.end:
			G.fx.burst(q.n.global_position, q.s.el, 20, 5, .25, .6)
			q.n.queue_free()
	pets = pets.filter(func(q): return q.end > G.now)
	for q in traps:
		if G.now > q.t:
			var c = mark(q.p + Vector3(0, .5, 0), 2.6 * q.s.size)
			if c:
				q.end = 0
				G.fx.pillar(q.p, 1.6 * q.s.size, 7, q.s.el, .5)
				impact(q.p + Vector3(0, .5, 0), q.s, q.k, 3.4)
				if is_instance_valid(q.n):
					q.n.queue_free()
	traps = traps.filter(func(q): return q.end > G.now)
	for q in serpents:
		var aim: Vector3 = own.aim_pos()
		var c = nearest(q.n.global_position, 9.0 if "homing" in q.s.tw else 5.0)
		if c:
			aim = aim.lerp(c.mid(), .75)
		var w := G.now * 7.0
		aim += Vector3(sin(w) * 1.2, sin(w * 1.3) * .8 + .6, cos(w) * 1.2)
		q.v = q.v.lerp((aim - q.n.global_position).normalized() * 25, minf(1, dt * 5.5))
		var np: Vector3 = q.n.global_position + q.v * dt
		var g: float = maxf(ter.under(np.x, np.z, np.y), ter.pond(np.x, np.z, np.y)) + .3
		if np.y < g:
			np.y = g
			if randf() < dt * 9:
				ground(np, 1.7, q.s.el)
		q.n.global_position = np
		q.b.look_at(np + q.v)
		for e in foes(np, 1.0 * q.s.size):
			if q.hits.get(e, 0.0) < G.now:
				q.hits[e] = G.now + .32
				strike(e, q.s, q.k, q.v * .35)
				G.fx.burst(e.mid(), q.s.el, 10, 6, .25, .5)
		wor.hurt(np, .8, 60 * dt * 10, q.s.el, q.v * .2)
		if G.now > q.end:
			impact(np, q.s, q.k, 2.6)
			q.n.queue_free()
	serpents = serpents.filter(func(q): return q.end > G.now)
	for q in vort:
		var c = nearest(q.n.global_position, 16)
		if c:
			q.d = q.d.lerp((c.global_position - q.n.global_position).normalized(), minf(1, dt * 1.5))
		q.d.y = 0
		var np: Vector3 = ter.surf(q.n.global_position + q.d.normalized() * 5.0 * dt)
		q.n.global_position = np
		q.f.p = np
		q.tk -= dt
		if q.tk <= 0:
			q.tk = .3
			for e in foes(np + Vector3(0, 2, 0), q.r):
				strike(e, q.s, q.k, Vector3(0, 5, 0), true)
			ground(np, 1.9 * q.s.size, q.s.el)
			ter.daub(np, 2.2 * q.s.size, 2, .7)
			wor.hurt(np + Vector3(0, 1, 0), q.r * .8, 26, q.s.el, Vector3(0, 8, 0))
			if randf() < .5:
				wor.scatter("p_stone0", np + Vector3(0, .5, 0), 1, 6, Vector3(0, 6, 0), .4, Color("a08a78"))
		if G.now > q.end:
			impact(np + Vector3(0, 1, 0), q.s, q.k * 1.5, 3.2)
			q.n.queue_free()
	vort = vort.filter(func(q): return q.end > G.now)
