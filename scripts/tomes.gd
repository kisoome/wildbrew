extends "res://scripts/kinds.gd"
## Spells people have seen somewhere before: an old elf's grimoire, and a school of very loud martial arts.
const PURE := [Color(1.7, 1.75, 1.9), Color("c4b6ff"), Color("6a4ae0")]
const GOLD := [Color(2.0, 1.85, 1.2), Color("ffd84a"), Color("ff9a1a")]
const KI := [Color(1.6, 1.8, 1.95), Color("7ad0ff"), Color("2a6aff")]


# ------------------------------------------------------------ shared tricks
## hold it, and b grows where at_ says it is. How far it got, or -1 if there is nobody left to throw it
func _gather(id: String, secs: float, pose: String, b: Node3D, at_: Callable, R: float, c: Color, each := Callable()) -> float:
	if not _keep_hold(id):
		b.queue_free()
		return -2.0
	var H := hold
	var t := 0.0
	var gk := 0.0
	var told := false
	while not own.dead and t < 14.0 and (_held(H) or t < .35):
		await frame()
		var dt := mine()
		t += dt; gk -= dt
		var u := clampf(t / secs, 0, 1)
		own.cast_k = pose
		own.cast_n = .56
		own.cast_t = .35
		_hum("charge", "charge", lerpf(-11.0, 1.0, u), lerpf(.62, 1.45, u * u) * (1.0 + .015 * sin(t * 24) * u))
		b.global_position = at_.call()
		b.scale = Vector3.ONE * maxf(.02, R * lerpf(.10, 1.0, u * u * (3 - 2 * u))) * (1.0 + .04 * sin(t * 34))
		if gk <= 0:
			gk = .07
			_glints(b, 1.0 + R * 2.2, 2 + int(u * 3), Color(c.r * 1.5, c.g * 1.5, c.b * 1.5), .28, .008 + R * .010)
			G.fx.light(b.global_position, c, 9 + R * 5, 3 + u * 3, .2)
			_shake(.05 * u)
			if u > .5 and randf() < .4:
				wor.scatter("p_stone0", ground(pp() + _disc(3)) + Vector3(0, .2, 0), 1, 1, Vector3(0, 5, 0), .25, Color("a8a090"))
		if u >= 1.0 and not told:
			told = true
			_full(b.global_position, c)
		if each.is_valid():
			each.call(u, dt)
	if _held(H):
		hold = {}
	if own.dead:
		b.queue_free()
		return -1.0
	return clampf(t / secs, 0, 1)


## a river of light out of the hands that goes on for a while, and follows where you look
## R: how thick. life, el, cols [hot, mid, edge], dot: each tick, end: the last blast, k: how wide that is, from: where it leaves you, coil: a second colour wound round it
func _torrent(P: Dictionary) -> void:
	var R: float = P.R * own.kin.girth()
	var life: float = P.life
	var cols: Array = P.cols
	var el: String = P.el
	var far: float = P.get("far", 170.0)
	var big: float = own.size
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	var tube: Mesh = G.fx.lathe("kame", func(_u): return 1.0, 1.0, 36, 40)
	var ls := []
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(tube, G.shader_mat("beam", {"veil": float(i), "hot": P.get("core", Color(1, 1, 1)), "mid": cols[1], "edge": cols[2]}))
		m.extra_cull_margin = 200
		ls.append(m)
	var fan := _fan(tube, cols)
	var core := _ball(_plain(cols[0]))
	var halo := _glow(cols[1], 1.7, 1.9)
	var head := _ball(_plain(cols[0]))
	var hh := _glow(cols[2], 1.6, 1.8)
	var curls := []
	for i in (16 if P.has("coil") else 4):
		var m: MeshInstance3D = G.fx.mi(_curl_mesh(), _plain(P.get("coil", cols[1])))
		m.extra_cull_margin = 60
		curls.append(m)
	var was: Array = P.get("was", [])      # what is there already, how long and how thick: it goes on from that
	var w0: float = was[2] if was.size() > 0 else 0.0
	var L: float = was[1] if was.size() > 0 else 0.0
	for m in ls:
		m.visible = false
	var t := 0.0
	var tk := 0.0
	var gk := 0.0
	var dug := 0
	var odd := false
	var e := Vector3.ZERO
	var beaten := false
	flowing = true
	flow_d = d
	flow_l = 0.0
	while t < life and not own.dead:
		await frame()
		var dt := tick()
		t += dt; tk -= dt; gk -= dt
		if t < life - .15:
			_hum("torrent", "beam", 3.0, .75)
		own.cast_k = P.get("pose", "blast")
		own.cast_n = .56
		own.cast_t = .42
		var f: Vector3 = own.facing()
		var o: Vector3 = P["from"].call() if P.has("from") else own.mid() + (f * 1.05 + Vector3(0, -.04, 0)) * big
		d = d.slerp((own.aim_pos() - o).normalized(), minf(1, dt * float(P.get("turn", 7.0)))).normalized()
		L = minf(L + dt * float(P.get("speed", 190.0)), far)
		e = ter.ray(o, d, L, false)
		var at_end: bool = e.distance_to(o) < L - .5
		if at_end:
			L = e.distance_to(o)
		var cl: Dictionary = G.main.clash.meet(self, o, e, d, R, P.get("pw", 0.0), cols) if P.get("pw", 0.0) > 0 else {}
		if cl.has("lost"):
			beaten = true
			break
		if cl.has("at"):      # something as strong is coming the other way: it holds until one of them gives in
			life += dt
			d = cl.d
			e = cl.at
			L = o.distance_to(e)
			at_end = false
		elif cl.has("to"):
			d = cl.d
			life = maxf(life, t + .9)
		var ln := maxf(1.0, o.distance_to(e))
		flow_d = d
		flow_l = ln
		var b := Basis(Quaternion(Vector3.UP, d))
		var w := lerpf(w0, R, minf(1.0, t * 9)) * (1.0 if t < life - .25 else maxf(.02, (life - t) * 4)) * (1.0 + .04 * sin(t * 60))
		for i in 2:
			var ww: float = w * (1.0 + i * 1.5)
			ls[i].global_transform = Transform3D(b * Basis.from_scale(Vector3(ww, ln, ww)), o)
			ls[i].material_override.set_shader_parameter("len", ln)
			ls[i].material_override.set_shader_parameter("noz", 3.0 * big + R * 1.4)
			ls[i].material_override.set_shader_parameter("thin", .42)
			ls[i].visible = true
		if was.size() > 0:
			for m in was[0]:
				m.queue_free()
			was = []
		var cs := (.14 + R * .12) * big * (1.0 if w0 > 0 else minf(1.0, t * 12)) * (1.0 + .06 * sin(t * 55)) * smoothstep(life, life - .2, t)
		_fan_lay(fan, e, d, w, R)
		core.global_position = o
		core.scale = Vector3.ONE * maxf(cs, .01)
		halo.global_position = o
		halo.scale = Vector3.ONE * maxf(cs, .01) * 3.6
		head.global_position = e
		head.scale = Vector3.ONE * maxf(.01, w * 1.25)
		hh.global_position = e
		hh.scale = Vector3.ONE * maxf(.01, w * 4.2)
		var n := curls.size()
		var step := 18.0 if n == 4 else 8.0
		for i in n:
			var x := fmod(t * 70.0 + i * step, n * step)
			curls[i].visible = x + 9.0 < ln
			var cw := w * (1.5 if n == 4 else 2.6)
			curls[i].global_transform = Transform3D(b * Basis(Vector3.UP, i * (1.9 if n == 4 else .0) + (t * 7.0 if n == 4 else -x * .9)) * Basis.from_scale(Vector3(cw, 9.0, cw)), o + d * x)
		_shake(.10 + R * .10)
		if gk <= 0:
			gk = .22
			_hoop(o + d * 1.5, d, w * .9, w * 2.3, .30, cols[1], 9.0, .10)
			G.fx.dust(ground(pp()) - f * .8, .8)
		if tk > 0:
			continue
		tk = .08
		if not ghost and not own.air:
			own.vel -= d * Vector3(1, 0, 1) * R * .6
		G.fx.light(o + d * .8, cols[1], 12, 7, .15)
		G.fx.light(e, cols[1], 24 + R * 6, 8, .15)
		G.fx.burst(e, el, 12, 16, .4, .5)
		_fan_hit(fan, o, e, R, el, P.dot, d)
		for q in foes(o + d * ln * .5, ln * .5 + 4):
			if Geometry3D.get_closest_point_to_segment(q.mid(), o, e).distance_to(q.mid()) < R * 1.3 + q.rad:
				mag.strike(q, S(el, P.dot), 1, d * 10 + Vector3(0, 2, 0), true)
		odd = not odd
		var x := 7.0 + R * 2.4 + (R * 1.9 + 1.0 if odd else 0.0)   # the trench starts where the grass is not yours. Every other step of it at a time
		while x < ln:
			var q := o + d * x
			var gap = q.y - ter.h(q.x, q.z)
			if gap < R + 5:
				wor.hurt(q, R + .8, 200, el, d * 10)
			if gap < R * 1.8:
				ter.crater(q, R * 1.4, .6, .04)
				ter.daub(q, R * 2.0, 0, 1.0)
			x += (R * 1.9 + 1.0) * 2.0
		if at_end:
			dug += 1
			if dug % 2 == 0:
				ter.bore(e - d * 1.5, e + d * (4.0 + R * 2.5), R * 1.4 + .6, R * 1.4 + .4, .10)
			ter.daub(e, 4 + R * 3, 0, 1.0)
			wor.hurt(e, 3 + R * 3, 260, el, d * 12)
			G.fx.puffs(e, 2.0 + R * 1.6, el, 4, .7)
			for q in foes(e, 3 + R * 3):
				mag.strike(q, S(el, P.dot * .8), 1, d * 9 + Vector3(0, 6, 0), true)
	for q in ls + fan + curls + [head, hh, core, halo] + (was[0] if was.size() > 0 else []):
		q.queue_free()
	flowing = false
	if P.get("end", 0.0) > 0 and not own.dead and not beaten:
		P.hit = e
		_orb(e, P.k, cols, el, P.end)


## the way those people's explosions look: a perfect ball of light, and then nothing left where it was
func _orb(p: Vector3, r: float, cols: Array, el: String, dmg: float) -> void:
	r *= own.kin.girth()
	_flash(cols[1], minf(.6, .08 + r * .018))
	_shake(clampf(r * .05, .2, 1.0), p)
	Sfx.at("boom_l" if r > 6 else "boom_m", p, 5, .75)
	if r > 9:
		G.fx.ripple = .01
	for i in 2:
		_hoop(p + Vector3(0, .6, 0), Vector3(G.to(.25), 1, G.to(.25)), r * .3, r * (2.6 + i), .7 + i * .25, cols[1], 0.0, .14)
	G.fx.ring(ground(p) if not aloft(p, r * 1.2) else p, r * 2.0, el, .8, .14)
	G.fx.streaks(p, el, 26, r * 5.0, .5 + r * .04, .5)
	ter.crater(p, r * .92, r * .42, .12)
	ter.daub(p, r * 1.3, 0, 1.0)
	wor.hurt(p, r * 1.15, 500, el)
	wor.scatter("p_stone0", p, int(8 + r * 2), r * 1.4, Vector3(0, 8, 0), .8, Color("a8a090"))
	for q in foes(p, r * 1.3):
		mag.strike(q, S(el, dmg), clampf(1.25 - q.mid().distance_to(p) / (r * 1.6), .35, 1.0), (q.mid() - p).normalized() * (8 + r * .8) + Vector3(0, 9, 0))
	var a := _ball(_plain(cols[0]), p)
	var b := _ball(G.shader_mat("blast", {"hot": cols[0], "col": cols[1], "pw": 1.8}), p)
	var g := _glow(cols[2], 1.4, 1.8)
	g.global_position = p
	for m in [a, b, g]:
		m.extra_cull_margin = r * 2
	var life := .55 + r * .05
	var t := 0.0
	while t < life:
		await frame()
		t += tick()
		var u := minf(1.0, t / life)
		var z := r * (1.0 - pow(1.0 - minf(1.0, u * 2.2), 3.0))
		a.scale = Vector3.ONE * maxf(.01, z * .86 * (1.0 - smoothstep(.45, .85, u)))
		b.scale = Vector3.ONE * z * (1.0 + u * .12)
		b.material_override.set_shader_parameter("amt", 1.6 * (1.0 - smoothstep(.5, 1.0, u)))
		g.scale = Vector3.ONE * z * 1.9
		g.material_override.set_shader_parameter("amt", 1.0 - u)
	for m in [a, b, g]:
		m.queue_free()


## something bright that flies a bent path. then: called with where it came down
func _dart(a: Vector3, bend: Vector3, b: Vector3, time: float, el: String, w: float, cols: Array, then := Callable(), carry: Node3D = null) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = a
	if carry:
		if carry.get_parent():
			carry.reparent(n)
		else:
			n.add_child(carry)
		carry.position = Vector3.ZERO
	var tr = G.fx.trail(n, el, w, 18, .22, false, cols) if w > 0 else null
	var t := 0.0
	var lp := a
	while t < 1.0:
		await frame()
		t += tick() / time
		var u := minf(1.0, t)
		var p := a * (1 - u) * (1 - u) + bend * 2 * u * (1 - u) + b * u * u
		n.global_position = p
		if p.distance_to(lp) > .01:
			n.look_at(p + (p - lp), Vector3.UP if absf((p - lp).normalized().y) < .98 else Vector3.RIGHT)
		lp = p
	if is_instance_valid(tr):
		tr.dead = true
	n.queue_free()
	if then.is_valid():
		then.call(b)


## the elf's circle: a wheel of letters with five smaller ones in it
func _circle(p: Vector3, d: Vector3, r: float, cols: Array, life: float, open := .14) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	_face(n, p, d, 1.0)
	var ms := [_seal(r, cols, .5, 1.0, n), _seal(r * .80, cols, -.35, 0.0, n)]
	for i in 5:
		var m := _seal(r * .22, cols, 1.2, 1.0, n)
		var a := i * TAU / 5 + PI / 2
		m.position = Vector3(cos(a), sin(a), 0) * r * .52
		ms.append(m)
	for m in ms:
		G.fx.tween_mat(m.material_override, "amt", 0.0, 1.0, open)
		G.fx.tween_mat(m.material_override, "amt", 1.0, 0.0, .22, life)
	var tw := create_tween()
	n.scale = Vector3.ONE * .35
	tw.tween_property(n, "scale", Vector3.ONE, open).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	G.fx.free_later(n, life + .25)
	return n


## white in the middle, dark at the rim, and whatever it touches has a hole in it
func _zol(a: Vector3, b: Vector3, w: float, dmg: float, hit := []) -> void:
	var d := (b - a).normalized()
	_beamlet(a, b, w, [Color(1.9, 1.9, 2.0), Color("8a6aff")], .38, 1.35)
	_beamlet(a, b, w * 1.05, [Color(1.9, 1.9, 2.0), Color(.12, .05, .26)], .34, 1.8)
	G.fx.light(b, Color("d0c4ff"), 12, 6, .2)
	G.fx.burst(b, "arcane", 16, 11, .3, .5, -1, PURE)
	for c in foes((a + b) * .5, a.distance_to(b) * .5 + 2):
		if not hit.has(c) and Geometry3D.get_closest_point_to_segment(c.mid(), a, b).distance_to(c.mid()) < w * 1.4 + c.rad:
			hit.append(c)
			mag.strike(c, S("arcane", dmg, 1, ["pierce"]), 1, d * 9 + Vector3(0, 3, 0))
	ter.bore(b - d * .6, b + d * 3.0, w * 1.6, w * 1.2, .06)
	wor.hurt(b, 1.0 + w * 2, 120, "arcane", d * 12)


# ------------------------------------------------------------ the old elf's grimoire
func _plainmagic(_f: Vector3, aim: Vector3) -> void:
	var o: Vector3 = own.hand()
	var d := (aim - o).normalized()
	var side := _right(d)
	var up := side.cross(d)
	_circle(o + d * 1.0, d, 1.5, PURE, .55)
	_snd("arcane", 0, 1.3)
	var l := []
	for i in 4:
		var q: Vector3 = own.mid() + side * [-2.9, -1.7, 1.7, 2.9][i] + up * [.7, 1.9, 1.9, .7][i]
		var m := _seal(.62, PURE, .8, 1.0)
		_face(m, q, d, .62)
		G.fx.tween_mat(m.material_override, "amt", 0.0, 1.0, .10, .05 * i)
		G.fx.tween_mat(m.material_override, "amt", 1.0, 0.0, .2, .5)
		G.fx.free_later(m, .75)
		l.append(q)
	await G.wait(.17)
	var hit := []
	var b: Vector3 = o + (aim - o) * 1.0
	_snd("ray", 0, 1.7)
	_shake(.22)
	_zol(o + d * 1.0, b, .42, 150, hit)
	for i in 4:
		await G.wait(.045)
		var c = mag.mark(own.aim_pos() + _disc(4), 7.0)
		_zol(l[i], c.mid() if c else (ground(own.aim_pos() + _disc(2.5)) if not aloft(own.aim_pos(), 6.0) else own.aim_pos() + G.rv(2.5)), .16, 52)
		Sfx.at("ray", l[i], -5, 2.1 + i * .1)


func _hexwall(_f: Vector3, _a: Vector3) -> void:
	own.states.erase("petals")
	own.states["hexes"] = G.now + 8.0
	own.hexes = 1.0
	own.hex_hits.clear()
	var m: ShaderMaterial = G.shader_mat("hexes")
	var q: MeshInstance3D = _ball(m, own.mid())
	q.extra_cull_margin = 4
	_snd("ice", -4, 1.6)
	_snd("light", -2, 1.2)
	var t := 0.0
	while is_instance_valid(own) and own.has_state("hexes") and not own.has_state("petals") and not own.dead:
		await frame()
		t += mine()
		q.global_position = own.mid() + Vector3(0, .1, 0)
		q.visible = not (ghost and own.hidden())
		var f: Vector3 = own.facing()
		q.rotation = Vector3(0, atan2(f.x, f.z), 0)
		q.scale = Vector3.ONE * 2.3 * own.size
		m.set_shader_parameter("open", minf(1.0, t / .28))
		m.set_shader_parameter("left", own.hexes)
		var l := []
		for i in 4:
			var h = own.hex_hits[i] if i < own.hex_hits.size() else null
			l.append(Vector4(h[0].x, h[0].y, 0, own.t - h[1]) if h else Vector4(0, 0, 0, 9))
		m.set_shader_parameter("hits", l)
	var o := 0.0
	while o < 1.0:
		await frame()
		o += mine() / .3
		m.set_shader_parameter("gone", o)
	q.queue_free()


func _judge(_f: Vector3, _aim: Vector3) -> void:
	_mood(Color(.10, .05, .42), .8, 1.7)
	_tone(Color(.62, .42, 1.25), .75, 1.5)
	_snd("storm", 5, .8)
	var L := [Color(1.25, .85, 1.35), Color("9a1aff")]
	own.cast_k = "raise"
	own.cast_t = .56
	for w in 3:
		var o: Vector3 = own.hand() + Vector3(0, .3, 0)
		var d: Vector3 = (own.aim_pos() - o).normalized()
		var side := _right(d)
		if w == 1:
			_ink(o + d * 8, [[2, Color(.05, .0, .25), Color(.95, .62, 1), .08]])
		_flash(Color(.75, .5, 1), .28)
		_shake(.55)
		var ps := []
		for i in 5:   # thick ones that run out in front and never go straight
			var a := (i - 2) * .20 + G.to(.08)
			var e := o + (d * cos(a) + side * sin(a)) * randf_range(24, 44)
			e = ground(e) + Vector3(0, .3, 0) if i % 2 == 0 else e + Vector3(0, randf_range(0, 6), 0)
			ps.append_array(G.fx.fork(o, e, 6, .17))
			G.fx.boom(e, 2.4, "storm", "arcane")
			ter.crater(e, 2.2, .8)
			ter.daub(e, 3.0, 0, 1.0)
			wor.hurt(e, 3.0, 260, "storm", d * 9)
		G.fx.arc(ps, .21 - w * .02, L, .42, .05, .25)
		for i in 6:
			G.fx.bolt(o, o + G.rv().normalized() * randf_range(2, 5), "arcane", .07, .2, 2, .2)
		G.fx.light(o, Color("c06aff"), 30, 12, .3)
		Sfx.at("storm", o + d * 14, 6, randf_range(.7, 1.0))
		for c in foes(o + d * 20, 26):
			var v: Vector3 = (c.mid() - o)
			if v.normalized().dot(d) > .84:
				G.fx.arc(G.fx.fork(o, c.mid(), 3, .15), .2, L, .35, .0, .2)
				mag.strike(c, S("storm", 135, 1, ["chain"]), 1, d * 7 + Vector3(0, 6, 0))
		await G.wait(.24)


const HELL := [Color(1, .62, .30), Color(.92, .07, .04), Color(.07, .0, .015)]


func _hellblaze(_f: Vector3, aim: Vector3) -> void:
	_mood(Color(.42, .0, .0), .9, 3.4)
	_tone(Color(1.35, .28, .22), .8, 3.0)
	_snd("fire", 6, .45)
	_snd("roar", -4, .4)
	var d := _toward(aim)
	var side := _right(d)
	var o := pp()
	_ink(own.mid() + d * 4, [[2, Color(.10, .0, .0), Color(1, .10, .04), .10]])
	_shake(.6)
	var hit := {}
	for i in 11:   # it does not fly. It is simply there, and then it is further on
		var x := 4.0 + i * 4.2
		var w := 4.0 + i * 1.5
		var c := o + d * x
		for j in 3:
			var q := ground(c + side * (j - 1) * w * .72 + _disc(1.5))
			_lobe(q + Vector3(0, 1.0, 0), randf_range(2.6, 3.6) + i * .20, HELL, randf_range(1.4, 2.1), Vector3(0, randf_range(3, 7), 0) + d * 3, 0, .8)
			if j != 1 or i % 2 == 0:
				var pl = G.fx.pillar(q, 1.2 + i * .06, randf_range(9, 17), "blood", .9, 1.8)
				for z in 3:
					(pl.material_override as ShaderMaterial).set_shader_parameter(["hot", "mid", "edge"][z], [Color(1, .30, .10), Color(.62, .02, .03), Color(.05, .0, .01)][z])
			ter.crater(q, 3.2, .7, .1)
			ter.daub(q, 5.0, 0, 1.0)
		if i % 3 == 1:   # what it melts, runs
			ter.pour(c, 3.0, .7, d * 3, 1.0, true)
		G.fx.light(c + Vector3(0, 4, 0), Color("ff2a12"), 30, 9, .5)
		wor.hurt(c, w + 1.5, 420, "fire", d * 14)
		for e in foes(c + Vector3(0, 1, 0), w + 2.0):
			if hit.get(e, 0) < 3:
				hit[e] = hit.get(e, 0) + 1
				mag.strike(e, S("fire", 190), 1, d * 12 + Vector3(0, 9, 0), hit[e] > 1)
		_shake(.35, c)
		if i % 3 == 0:
			Sfx.at("fire", c, 8, .55)
		await G.wait(.075)


func _lightrain(_f: Vector3, aim: Vector3) -> void:
	_mood(Color(.10, .10, .26), .5, 3)
	_snd("light", 2, .7)
	var top: Vector3 = own.mid() + Vector3(0, 5.2, 0) + own.facing() * 3.0
	var d := (aim - top).normalized()
	_circle(top, d, 3.6, [Color(1.8, 1.8, 1.7), Color("fff0b8")], 2.6, .3)
	own.cast_k = "raise"
	own.cast_t = .56
	await G.wait(.32)
	var c := [Color(1.9, 1.9, 1.8), Color("fff2c0"), Color("a8b8ff")]
	var side := _right(d)
	var up := side.cross(d)
	for i in 38:
		var a := i * 2.4
		var s := top + (side * cos(a) + up * sin(a)) * randf_range(.4, 4.0)
		var g: Vector3 = own.aim_pos()
		var t = mag.mark(g + _disc(8), 6.0)
		var e: Vector3 = t.mid() if t else ground(g + _disc(8.5))
		_dart(s, s + d * 7 + (side * cos(a) + up * sin(a) + Vector3.UP * .6) * randf_range(7, 15), e, .62, "light", .34, c, _raindrop)
		if i % 3 == 0:
			Sfx.at("light", s, -5, randf_range(1.6, 2.1))
		await G.wait(.045)


func _raindrop(p: Vector3) -> void:
	G.fx.burst(p, "light", 10, 9, .26, .4)
	G.fx.dome(p, 1.6, Color("fff2c0"), .22)
	ter.crater(p, 1.3, .35)
	wor.hurt(p, 1.8, 70, "light")
	for c in foes(p, 2.0):
		mag.strike(c, S("light", 38), 1, Vector3(0, 3, 0), true)


func _flowers(_f: Vector3, _a: Vector3) -> void:
	_snd("chime", 2, .8)
	_snd("nature", 0, 1.2)
	_mood(Color(.42, .58, .90), .35, 6)
	var o := pp()
	var ks := ["flower", "i_moonflower", "flower", "i_sunpetal", "flower"]
	_bless(own.mid(), 26, 34)
	for ring in 9:
		var r := 1.6 + ring * 2.7
		G.fx.ring(o, r + 1, "nature", .5, .1)
		mag.sprout(o, r + 1.5, 6 + ring)
		for i in 7 + ring * 4:
			var a := i * TAU / (7 + ring * 4) + G.to(.2)
			var p := ground(o + Vector3(cos(a), 0, sin(a)) * (r + G.to(1.0)))
			var m: MeshInstance3D = MeshInstance3D.new()
			m.mesh = G.mesh(ks[(i + ring) % 5])
			add_child(m)
			m.global_position = p + Vector3(0, .25, 0)
			m.rotation = Vector3(G.to(.2), randf() * TAU, G.to(.2))
			m.scale = Vector3.ONE * .01
			var z := randf_range(1.3, 2.3)
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3.ONE * z, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(randf_range(9, 13))
			tw.tween_property(m, "scale", Vector3.ONE * .01, .5)
			tw.tween_callback(m.queue_free)
			if i % 4 == 0:
				G.fx.burst(p + Vector3(0, .5, 0), "light", 5, 2.2, .2, 2.2, -1, [Color(1.3, 1.3, 1.5), Color("9ac0ff"), Color("ffd0e8")])
		if not ghost:
			for c in foes(o + Vector3(0, 1, 0), r + 1.5):   # nobody stays angry in one of these
				c.put("slow", 4)
				c.put("dazzle", 1.5)
		await G.wait(.085)
	for i in 8:
		await G.wait(1.0)
		_bless(o + Vector3(0, 1, 0), 26, 5)
		G.fx.burst(o + _disc(14) + Vector3(0, 1, 0), "light", 12, 2.0, .2, 2.4, -1, [Color(1.3, 1.3, 1.5), Color("9ac0ff"), Color("ffd0e8")])


## if she can picture it cut, it is cut
func _oneline(from: Vector3, aim: Vector3) -> void:
	var t = mag.mark(aim, 5.0)
	var p: Vector3 = t.mid() if t else aim
	var d := (p - from).normalized()
	var side := _right(d)
	var tilt := randf_range(-.35, .35)
	var ax := (side * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
	_snd("time", -6, 1.8)
	own.cast_k = "point"
	await G.wait(.14)
	_snd("slash", 6, .55)
	_ink(p, [[2, Color(.02, .02, .04), Color(1, 1, 1), .06]])
	_cut(p, ax, 58, .10, .5, Color(.55, .75, 1))
	_cut(p, ax, 40, .22, .22, Color(.9, .95, 1))
	_shake(.3)
	var pl: Vector4 = wor.halves.plane(p + Vector3(0, .2, 0), ax.cross(d))
	var hit := []
	for i in 11:
		var q := p + ax * (i - 5) * 4.0
		for c in foes(q, 2.6):
			if not hit.has(c):
				hit.append(c)
				wor.edge = pl
				mag.strike(c, S("metal", 330), 1, d * 6 + Vector3(0, 4, 0))
				wor.edge = null
				G.fx.burst(c.mid(), "blood", 16, 8, .26, .5)
		wor.swipe(pl, q, 3.2, 420, d * 6, true)
	var g := ground(p)
	if g.distance_to(p) < 3.5:
		ter.carve([ground(g - ax * 16), g, ground(g + ax * 16)], .5, 1.8)


## three spears, each as long as a tree
func _spears(_f: Vector3, _aim: Vector3) -> void:
	_mood(Color(.62, .56, .34), .45, 3.0)
	_snd("choir", 2, 1.2)
	_snd("light", 1, .55)
	_snd("chime", 4, .6)
	own.cast_k = "raise"
	own.cast_t = .56
	var l := []
	for i in 3:
		l.append(_spear(i))
		await G.wait(.13)
	await G.wait(.35)
	for i in 3:
		var n: Node3D = l[i]
		if not is_instance_valid(n) or own.dead:
			continue
		var c = mag.mark(own.aim_pos(), 6.0)
		var e: Vector3 = c.mid() if c else own.aim_pos()
		var a := n.global_position
		n.set_meta("go", true)
		_hoop(a, (e - a), .5, 5.0, .35, Color("fff0b0"), 6.0, .14)
		Sfx.at("whoosh_big", a, 6, 1.0 + i * .1)
		own.cast_k = "throw"
		own.cast_n = .4
		own.cast_t = .4
		_dart(a, (a + e) * .5, e, .26, "light", 1.0, GOLD, _speared, n)
		await G.wait(.26)
	await G.wait(1.5)
	for n in l:
		if is_instance_valid(n) and not n.has_meta("go"):
			n.queue_free()


func _spear(i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var mt := _plain(Color(1.9, 1.8, 1.35))
	var pole: MeshInstance3D = G.fx.mi(_rod(), mt, Vector3.ZERO, n)
	pole.scale = Vector3(.16, .16, 8.0)
	var tip_: MeshInstance3D = G.fx.mi(G.fx.sphere(), mt, Vector3(0, 0, -4.6), n)
	tip_.scale = Vector3(.42, .10, 1.7)
	for k in 2:   # the wings below the point
		var w: MeshInstance3D = G.fx.mi(G.fx.sphere(), mt, Vector3(.55 * (k * 2 - 1), 0, -3.2), n)
		w.scale = Vector3(.55, .07, .16)
		w.rotation.y = .5 * (k * 2 - 1)
	var g := _glow(Color("ffd86a"), .7, 2.4, n)
	g.scale = Vector3(.55, .55, 5.2)
	_ride_shoulder(n, i)
	return n


func _ride_shoulder(n: Node3D, i: int) -> void:
	var t := 0.0
	while is_instance_valid(n) and not n.has_meta("go") and is_instance_valid(own):
		t += mine()
		var f: Vector3 = own.facing()
		var side := _right(f)
		n.global_position = own.mid() + side * [-3.0, 0.0, 3.0][i] + Vector3(0, [2.6, 4.2, 2.6][i] + sin(t * 3 + i) * .08, 0) - f * .5
		n.look_at(own.aim_pos(), Vector3.UP)
		n.scale = Vector3.ONE * minf(1.0, t * 5)
		await frame()


func _speared(p: Vector3) -> void:
	_orb(p, 4.6, GOLD, "light", 250)
	G.fx.pillar(ground(p), 1.6, 26, "light", .7)
	if not ghost:
		for c in foes(p, 5):
			c.put("root", 1.6)


func _bindsight(_f: Vector3, _a: Vector3) -> void:
	_mood(Color(.08, .05, .16), .6, 3)
	_snd("void", 0, .8)
	var t := 0.0
	var tk := 0.0
	var on := {}
	while t < 3.2 and not own.dead:
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		own.cast_k = "point"
		own.cast_n = .56
		own.cast_t = .35
		var o: Vector3 = own.mid()
		var d: Vector3 = (own.aim_pos() - o).normalized()
		if tk <= 0:
			tk = .15
			for c in foes(o + d * 20, 22):
				if (c.mid() - o).normalized().dot(d) < .86:
					continue
				if not ghost:
					c.put("root", .5)
					c.put("heavy", .5)
				mag.strike(c, S("void", 9), 1, Vector3.ZERO, true)
				if not on.has(c):
					on[c] = true
					_shackle(c)
	on.clear()


## three black rings that close round somebody and hold
func _shackle(c) -> void:
	var l := []
	for i in 3:
		l.append(_seal(1.0, [Color(1.2, 1.0, 1.7), Color("7a4aff")], 1.4 - i * 1.3))
		l[i].material_override.set_shader_parameter("amt", 1.0)
	Sfx.at("metal", c.mid(), 0, .7)
	var t := 0.0
	while t < 3.0 and is_instance_valid(c) and not c.dead:
		var u := smoothstep(0, .18, t)
		for i in 3:
			_face(l[i], c.mid() + Vector3(0, (i - 1) * .5 * maxf(.8, c.rad), 0), Vector3(sin(i * 2.0) * .3, 1, cos(i * 2.0) * .3), lerpf(2.4 + c.rad, .75 + c.rad, u) * (1.0 - smoothstep(2.7, 3.0, t) * .9))
		await frame()
		t += tick()
	for m in l:
		m.queue_free()


func _scales(_f: Vector3, _a: Vector3) -> void:
	_mood(Color(.20, .12, .30), .6, 3)
	_snd("metal", 0, .5)
	_snd("chime", 0, .5)
	var f: Vector3 = own.facing()
	var n := Node3D.new()
	add_child(n)
	n.global_position = own.mid() + f * 2.0 + Vector3(0, 1.3, 0)
	n.rotation.y = atan2(-f.x, -f.z)
	var gold: Material = G.fx.gold_mat()
	G.fx.mi(_rod(), gold, Vector3(0, 0, 0), n).transform = Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(.09, .09, 1.7)), Vector3(0, 0, 0))
	G.fx.mi(G.fx.sphere(), gold, Vector3(0, .92, 0), n).scale = Vector3.ONE * .12
	G.fx.mi(G.fx.sphere(), gold, Vector3(0, -.88, 0), n).scale = Vector3(.45, .07, .45)
	var arm_ := Node3D.new()
	n.add_child(arm_)
	arm_.position.y = .72
	G.fx.mi(_rod(), gold, Vector3.ZERO, arm_).transform = Transform3D(Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3(.07, .07, 2.4)), Vector3.ZERO)
	var pans := []
	for i in 2:
		var p := Node3D.new()
		n.add_child(p)
		G.fx.mi(G.fx.sphere(), gold, Vector3(0, -.72, 0), p).scale = Vector3(.42, .09, .42)
		for k in 3:
			var a := k * TAU / 3
			var e := Vector3(cos(a) * .36, -.70, sin(a) * .36)
			var ch: MeshInstance3D = G.fx.mi(_rod(), gold, e * .5, p)
			ch.basis = Basis.looking_at(e, Vector3.RIGHT) * Basis.from_scale(Vector3(.018, .018, e.length()))
		_glow([Color("8ad0ff"), Color("ff5a7a")][i], 1.4, 1.6, p).transform = Transform3D(Basis.from_scale(Vector3.ONE * .34), Vector3(0, -.52, 0))
		pans.append(p)
	n.scale = Vector3.ONE * .01
	create_tween().tween_property(n, "scale", Vector3.ONE * 1.25, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t := 0.0
	while t < 1.25:
		await frame()
		t += tick()
		own.cast_k = "raise"
		own.cast_n = .56
		own.cast_t = .35
		var tip_ := sin(t * 9.0) * .22 * maxf(0.0, 1.0 - t * 1.2) + .45 * smoothstep(.75, .95, t)
		arm_.rotation.z = tip_
		for i in 2:
			pans[i].position = Vector3(0, .72, 0) + Vector3(cos(tip_), sin(tip_), 0) * 1.18 * (1 if i == 0 else -1)
	if own.dead:
		n.queue_free()
		return
	_snd("metal", 6, .35)
	_ink(n.global_position, [[2, Color(.10, .02, .16), Color(1, .86, .4), .08]])
	_shake(.4)
	G.fx.dome(own.mid(), 26, Color("ffe08a"), .7)
	for c in foes(own.mid(), 26):   # whoever weighs less than you, kneels
		_shackle(c)
		if ghost:
			continue
		if "maxhp" in c and c.kind != "player" and c.maxhp < 420 and not c.d.get("boss", false):
			c.befriend(35)
		else:
			mag.strike(c, S("arcane", 150), 1, Vector3.ZERO)
			c.put("root", 2.4)
			c.put("sunder", 6)
	await G.wait(.6)
	_drop(n, "scale", Vector3.ONE * .01, .25)


func _hailstone(_f: Vector3, _a: Vector3) -> void:
	_snd("rubble", 4, .8)
	own.cast_k = "slam"
	own.cast_t = .56
	_shake(.35)
	var l := []
	for i in 16:
		var g := ground(pp() + _disc(4.5) + own.facing() * 1.0)
		var m := MeshInstance3D.new()
		m.mesh = G.mesh(["rock_0", "rock_1", "rock_2"][i % 3])
		add_child(m)
		m.global_position = g
		m.scale = Vector3.ONE * randf_range(.13, .22)
		m.rotation = G.rv(3)
		var tw := create_tween()
		tw.tween_property(m, "global_position", own.mid() + Vector3(0, 1.4, 0) + G.rv(2.8) * Vector3(1, .7, 1), .38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if i % 3 == 0:
			G.fx.dust(g, 1.0)
			ter.crater(g, 1.0, .3)
		l.append(m)
	await G.wait(.42)
	for m in l:
		if own.dead:
			m.queue_free()
			continue
		var a: Vector3 = m.global_position
		var c = mag.mark(own.aim_pos(), 5.0)
		var e: Vector3 = c.mid() if c else own.aim_pos() + G.rv(1.1)
		var h := Node3D.new()
		add_child(h)
		m.reparent(h)
		G.fx.streaks(a, "earth", 4, 9, .3, .2, (e - a).normalized())
		_dart(a, (a + e) * .5, e, clampf(a.distance_to(e) / 85.0, .06, .6), "earth", .34, [Color(1.3, 1.2, 1.05), Color("d8c4a0"), Color("8a7458")], _stoned, h)
		Sfx.at("whoosh", a, 0, randf_range(1.4, 1.9))
		await G.wait(.055)


func _stoned(p: Vector3) -> void:
	G.fx.dust(p, 1.2)
	wor.scatter("p_stone0", p, 3, 6, Vector3(0, 5, 0), .35, Color("a08a70"))
	ter.crater(p, 1.5, .5)
	wor.hurt(p, 1.8, 130, "earth")
	Sfx.at("rubble", p, 0, 1.4)
	for c in foes(p, 1.8):
		mag.strike(c, S("earth", 46), 1, (c.mid() - pp()).normalized() * 7 + Vector3(0, 3, 0))


# ------------------------------------------------------------ the loud school
## hair up, gold, and nobody in the room has any doubts left
func _golden(_f: Vector3, _a: Vector3) -> void:
	if not _keep_hold("golden"):
		return
	var H := hold
	_snd("whoosh_big", 4, .5)
	_mood(Color(.30, .24, .06), .6, 2.0)
	# it builds for as long as you hold it in, and never sooner than this
	var i := 0
	var t := 0.0
	var tick_ := 0.0
	var nearly := 1.0
	var stones := []
	while t < .9 or _held(H):
		if own.dead:
			for q in stones:
				q[0].queue_free()
			return
		await frame()
		var dt := mine()
		t += dt; tick_ -= dt; nearly -= dt
		var u := 1.0 - exp(-t / 3.0)      # how angry
		own.states["charge"] = G.now + .3
		own.cast_k = "power"
		own.cast_n = .56
		own.cast_t = .4
		_hum("charge", "charge", lerpf(-9.0, 2.0, u), lerpf(.55, 1.25, u) * (1.0 + .02 * sin(t * 22)))
		if nearly <= 0:      # it comes and goes, before it stays
			nearly = lerpf(.95, .28, u) * randf_range(.7, 1.2)
			own.states["nearly"] = G.now + .10 + .10 * u
			G.fx.light(own.mid(), Color(1, .88, .4), 10 + 8 * u, 5, .2)
			Sfx.at("storm", own.mid(), -9, 1.5)
		if tick_ <= 0:
			tick_ = .10
			_shake(minf(.10 + i * .05, .22 + .16 * u))
			G.fx.ring(pp(), 3 + minf(i, 9) * .6 + 5 * u, "light", .35)
			for k in 1 + int(u * 3):
				G.fx.bolt(own.mid() + G.rv(.6), own.mid() + G.rv(2.2 + 2 * u), "light", .06, .12, 2, .3)
			for k in 2:
				wor.scatter("p_stone0", ground(pp() + _disc(5 + 4 * u)) + Vector3(0, .2, 0), 1, 2, Vector3(0, 7, 0), .3, Color("c8b890"))
			if i % 3 == 0:
				_hoop(own.mid(), Vector3.UP, .6, 4.5 + 4 * u, .4, Color("ffe23a"), 0.0, .16)
			if i % 4 == 3 and stones.size() < 26:      # the ground comes loose and hangs there
				var m := MeshInstance3D.new()
				m.mesh = G.mesh("rock_%d" % (stones.size() % 2))
				add_child(m)
				m.global_position = ground(pp() + _disc(3.0 + 6 * u)) - Vector3(0, .3, 0)
				m.scale = Vector3.ONE * randf_range(.12, .30 + .25 * u)
				stones.append([m, randf_range(1.0, 3.4), randf() * TAU])
				G.fx.dust(m.global_position + Vector3(0, .4, 0), .5)
			i += 1
		for q in stones:
			var m: Node3D = q[0]
			var g: float = ter.h(m.global_position.x, m.global_position.z) + q[1] + .15 * sin(t * 2.0 + q[2])
			m.global_position.y = lerpf(m.global_position.y, g, 1.0 - exp(-dt * 1.4))
			m.rotation += Vector3(.4, .7, .2) * dt
	for q in stones:      # and is thrown when you let it out
		var m: Node3D = q[0]
		var d: Vector3 = (m.global_position - own.mid()).normalized()
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", m.global_position + d * 16 + Vector3(0, 3, 0), .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(m, "scale", Vector3.ONE * .01, .5)
		tw.tween_callback(m.queue_free)
	own.gold_v = 0.0
	own.states["golden"] = G.now + 30.0
	own.states["fly"] = G.now + 30.0
	_ink(own.mid(), [[1, Color(1, .98, .75), Color(.25, .12, .0), .07], [2, Color(.30, .14, .0), Color(1, .88, .25), .08]])
	_flash(Color(1, .92, .5), .7)
	_snd("burst", 5, .85)
	_snd("boom_l", 0, 1.1)
	_snd("legend", 0, 1.2)
	_shake(.9)
	G.fx.ripple = .006
	G.fx.ring(pp(), 16, "light", .7, .2)
	G.fx.dust(pp(), 2.0)
	ter.crater(pp(), 4.2, 1.0, .1)
	wor.hurt(pp(), 4, 90, "light")
	for c in foes(own.mid(), 9):
		mag.strike(c, S("light", 60), 1, (c.mid() - own.mid()).normalized() * 22 + Vector3(0, 8, 0))
	own.vel.y = maxf(own.vel.y, 7)
	own.air = true


func _finalflash(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(GOLD[0]), Vector3.ZERO, b).scale = Vector3.ONE * .55
	_glow(GOLD[1], 1.6, 1.9, b).scale = Vector3.ONE * 2.6
	var two := []   # one in each palm, arms flung wide, and then the hands come together
	for i in 2:
		var q := Node3D.new()
		add_child(q)
		_ball(_plain(GOLD[0]), Vector3.ZERO, q)
		_glow(GOLD[1], 1.6, 1.9, q).scale = Vector3.ONE * 3.0
		two.append(q)
	var at_ := func() -> Vector3: return own.mid() + own.facing() * .9 * own.size
	var each := func(u: float, _dt: float) -> void:
		var side := _right(own.facing())
		for i in 2:
			two[i].global_position = _hand_of("R" if i == 0 else "L") + side * (.24 if i == 0 else -.24) * own.size
			two[i].scale = Vector3.ONE * (.06 + u * .20)
		b.visible = false
		_mood(Color(.42, .32, .04), .55 * u, .4)
		_tone(Color(1.15, 1.0, .5), .4 * u, .3)
		_back_off(1.5 * u, .3)
		if randf() < .3:
			G.fx.bolt(two[randi() % 2].global_position, own.mid() + G.rv(3.0), "light", .05, .1, 2, .3)
	var z: float = await _gather("finalflash", 2.0, "wide", b, at_, .5, GOLD[1], each)
	for q in two:
		q.queue_free()
	if z < 0:
		return
	b.queue_free()
	_snd("ray", 7, .72)
	_snd("boom_l", 0, .8)
	_flash(Color(1, .95, .6), .3 + z * .3)
	if z > .6:
		_ink(own.mid() + own.facing() * 2, [[1, Color(1, .98, .8), Color(.22, .12, .0), .07], [3, Color(1, .80, .1), Color(.18, .06, .0), .07]])
	_mood(Color(.55, .42, .06), .6, 3)
	_back_off(2.0 + z * 2.0, 1.2 + z * 2.0, 1.0, .6)
	_torrent({"R": .7 + z * 1.9, "life": .8 + z * 1.9, "cols": GOLD, "el": "light", "dot": 70 + 80 * z, "end": 300 + 750 * z, "k": 6.0 + z * 12.0, "turn": 5.0, "pose": "together", "pw": 1.1 * (.6 + .6 * z)})


func _bigbang(_f: Vector3, _aim: Vector3) -> void:
	own.cast_k = "palm"
	own.cast_n = .7
	own.cast_t = .7
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(KI[0]), Vector3.ZERO, b)
	_glow(KI[1], 1.6, 1.9, b).scale = Vector3.ONE * 2.4
	var t := 0.0
	_snd("arcane", -4, .6)
	while t < .42 and not own.dead:
		await frame()
		_hum("charge", "charge", lerpf(-6, 2, t / .42), .8 + t * 1.6)
		t += mine()
		b.global_position = _hand_of() + own.facing() * (.20 + t * .8) * own.size
		b.scale = Vector3.ONE * (.06 + t * 1.1)
		own.cast_t = maxf(own.cast_t, .35)
		if randf() < .5:
			_glints(b, 2.2, 2, Color(1.2, 1.6, 1.9), .2, .012)
	var o := b.global_position
	var d: Vector3 = (own.aim_pos() - o).normalized()
	b.queue_free()
	if own.dead:
		return
	_snd("ray", 5, 1.7)
	_snd("whoosh_big", 3, 1.3)
	_hoop(o, d, .4, 3.6, .3, Color("a8e0ff"), 6.0, .14)
	_shake(.3)
	var q: Node3D = mag.shoot(o + d * .6, d * 62, S("light", 60, 1, [], "water"), 1, 2, .62)
	for m in q.body.find_children("*", "MeshInstance3D", true, false):
		m.material_override = G.fx.orb_mat(KI, .6, .10, 2.4)
	q.life = 2.6
	q.on_end = func(p: Vector3, _c): _orb(p, 9.0, KI, "light", 430)
	var held := false
	while is_instance_valid(q) and (held or q.is_processing()):
		await frame()
		if not is_instance_valid(q):
			break
		var mt := _met(q, 1.2, d, .85, KI, tick())
		if mt == 2:
			q.queue_free()
			break
		if held and mt == 0:
			q.set_process(true)
			if met_to != Vector3.INF:
				d = (met_to - q.global_position).normalized()
				q.vel = d * 62
		held = mt == 1
		if held:
			q.set_process(false)


## two fingers to the forehead, and a very long pause
func _drill(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(2.0, 1.9, 1.2)), Vector3.ZERO, b).scale = Vector3.ONE * .5
	_glow(Color("b05aff"), 1.6, 1.9, b).scale = Vector3.ONE * 2.6
	var at_ := func() -> Vector3: return _hand_of() + (Vector3(0, .10, 0) + own.facing() * .12) * own.size
	var each := func(u: float, _dt: float) -> void:
		_mood(Color(.16, .05, .26), .5 * u, .4)
		_back_off(-1.2 * u, .3, .2 * u)
		if randf() < .35:
			G.fx.bolt(b.global_position, b.global_position + G.rv(1.1), "light" if randf() < .5 else "arcane", .035, .1, 2, .35)
	var z: float = await _gather("drill", 1.8, "brow", b, at_, .20, Color("e0c0ff"), each)
	if z < 0:
		return
	b.queue_free()
	_snd("ray", 6, 1.2)
	_snd("slash", 4, .5)
	_flash(Color(.95, .8, 1), .25)
	own.cast_k = "steady"
	own.cast_n = .9
	own.cast_t = .9
	await G.wait(.07)      # the arm comes down first
	if own.dead:
		return
	var o: Vector3 = _hand_of() + own.facing() * .12
	var d: Vector3 = (own.aim_pos() - o).normalized()
	var bs := Basis(Quaternion(Vector3.UP, d))
	var L := 60.0 + z * 110.0
	var e := o + d * L
	_beamlet(o, e, .16 + z * .10, [Color(2.0, 1.9, 1.2), Color("ffe88a")], .75)
	var cs := []
	for i in 26:   # and the one that winds round it
		var m: MeshInstance3D = G.fx.mi(_curl_mesh(), _plain(Color(1.0, .45, 1.6) if i % 2 == 0 else Color(.62, .25, 1.3)))
		m.extra_cull_margin = 60
		cs.append(m)
	_ink(o + d * 3, [[2, Color(.10, .0, .18), Color(1, .92, .5), .06]])
	_back_off(2.5, .8, .8, .3)
	_shake(.5)
	var hit := []
	var t := 0.0
	var x := 0.0
	var last := o
	while t < .8:
		await frame()
		var dt := tick()
		t += dt
		x = minf(L, x + dt * 420)
		for i in cs.size():
			var at2 := i * 6.0
			cs[i].visible = at2 < x
			var w := (.42 + z * .22) * (1.0 - smoothstep(.45, .8, t))
			cs[i].global_transform = Transform3D(bs * Basis(Vector3.UP, i * .7 + t * 26.0) * Basis.from_scale(Vector3(maxf(w, .01), 7.0, maxf(w, .01))), o + d * at2)
		var p := o + d * x
		if p.distance_to(last) > .5:
			for c in foes((last + p) * .5, p.distance_to(last) * .5 + 2):
				if not hit.has(c) and Geometry3D.get_closest_point_to_segment(c.mid(), last, p).distance_to(c.mid()) < .7 + c.rad:
					hit.append(c)
					mag.strike(c, S("arcane", 260 + 560 * z, 1, ["pierce"]), 1, d * 14 + Vector3(0, 3, 0))
					_hoop(c.mid(), d, .3, 3.0, .35, Color("d08aff"), 5.0, .14)
			if not ghost:   # through the hill, not into it
				var y := last
				while y.distance_to(p) > .1:
					var y2 := y.move_toward(p, 6.0)
					if y2.y < ter.h(y2.x, y2.z) or y.y < ter.h(y.x, y.z):
						ter.bore(y, y2, .9 + z * .5, .9 + z * .5, .03)
						G.fx.burst(y2, "arcane", 5, 8, .3, .4)
					wor.hurt(y2, 1.4, 300, "arcane", d * 9)
					y = y2
			last = p
	for m in cs:
		m.queue_free()


func _disc_m() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var c := [Color(2.0, 1.95, 1.6), Color("fff08a"), Color("ffd02a")]
	var m: MeshInstance3D = G.fx.mi(G.fx.sphere(), _plain(Color(1.9, 1.85, 1.4)), Vector3.ZERO, n)
	m.scale = Vector3(1.0, .025, 1.0)
	for i in 3:
		var s: MeshInstance3D = G.fx.mi(G.fx.lathe("saw", func(u): return .55 + u * .62, .05, 48, 4), G.fx.swirl_mat(c, {"rep": Vector2(5, 1), "scroll": Vector2(3.0 + i, 0), "twist": 1.6, "cut": .40 + i * .08, "fade_a": .1, "fade_b": .4, "power": 2.6}), Vector3(0, (i - 1) * .03, 0), n)
		s.scale = Vector3(1.0 + i * .05, 1.0, 1.0 + i * .05)
	_glow(Color("ffe25a"), 1.0, 2.2, n).scale = Vector3(1.8, .35, 1.8)
	return n


## it only cuts. That is the whole idea
func _saw(_f: Vector3, _a: Vector3) -> void:
	var n := _disc_m()
	own.cast_k = "disc"
	own.cast_n = .56
	_snd("metal", 0, 1.6)
	var t := 0.0
	while t < .45 and not own.dead:
		await frame()
		_hum("disc", "disc", -4, .85 + t * .6)
		t += mine()
		own.cast_k = "disc"
		own.cast_t = .35
		n.global_position = _hand_of() + Vector3(0, .34, 0) * own.size
		n.scale = Vector3.ONE * smoothstep(0, .4, t) * 1.15
		n.rotation.y += mine() * 30
	if own.dead:
		n.queue_free()
		return
	own.cast_k = "throw"
	own.cast_n = .5
	own.cast_t = .5
	_snd("shing", 2, 1.2)
	var d: Vector3 = (own.aim_pos() - n.global_position).normalized()
	var v := 48.0
	var hit := {}
	var ck := 0.0
	var sk_ := 0.0
	t = 0.0
	while t < 3.2:   # and it goes on listening to you
		await frame()
		var dt := tick()
		t += dt; ck -= dt; sk_ -= dt
		var p := n.global_position
		Sfx.hum("saw%d" % n.get_instance_id(), "disc", 2, 1.12, p)
		if t < 1.6:
			d = d.slerp((own.aim_pos() - p).normalized(), minf(1, dt * 2.6)).normalized()
		p += d * v * dt
		n.global_position = p
		n.rotation = Vector3(-d.y * .7 * cos(atan2(d.x, d.z)), n.rotation.y + dt * 34, d.y * .7 * sin(atan2(d.x, d.z)))
		n.scale = Vector3.ONE * 1.35
		if sk_ <= 0:
			sk_ = .16
			G.fx.light(p, Color("ffe25a"), 9, 4, .15)
		if ck <= 0:
			ck = .035
			var side := _right(d)
			var pl: Vector4 = wor.halves.plane(p, side.cross(d))
			for c in foes(p, 2.0):
				if G.now - hit.get(c, -9.0) > .5:
					hit[c] = G.now
					wor.edge = pl
					mag.strike(c, S("metal", 235), 1, d * 3)
					wor.edge = null
					G.fx.burst(c.mid(), "blood", 14, 8, .24, .5)
					Sfx.at("slash", p, 4, .8)
			wor.swipe(pl, p, 2.4, 420, d * 4, true)
			if p.y < ter.h(p.x, p.z) + .3:
				ter.carve([ground(p - d * 1.8), ground(p), ground(p + d * 1.2)], .5, 1.6)
				G.fx.burst(ground(p), "earth", 4, 7, .22, .4)
	G.fx.burst(n.global_position, "light", 20, 6, .22, .5)
	n.queue_free()


## everybody lends you a little
func _everyone(_f: Vector3, _a: Vector3) -> void:
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(Color(1.5, 1.75, 1.95)), Vector3.ZERO, b).scale = Vector3.ONE * .80
	var sh := _shell([Color(1.7, 1.85, 2.0), Color("8ad8ff"), Color("3a7aff")], .52, Vector2(5, 3), Vector2(.4, .3))
	sh.reparent(b)
	sh.position = Vector3.ZERO
	sh.scale = Vector3.ONE * .95
	var sh2 := _shell([Color(1.4, 1.7, 2.0), Color("5ab0ff"), Color("2a5ae8")], .60, Vector2(3, 4), Vector2(-.5, .2))
	sh2.reparent(b)
	sh2.position = Vector3.ZERO
	sh2.scale = Vector3.ONE * 1.02
	_glow(Color("5ac0ff"), 1.2, 1.8, b).scale = Vector3.ONE * 1.7
	const BIG := 7.5
	own.hover(3.0, .4)
	var at_ := func() -> Vector3: return own.mid() + Vector3(0, 1.6 + b.scale.x * 1.05, 0)
	var each := func(u: float, _dt: float) -> void:
		own.hover_t = .3
		_mood(Color(.10, .20, .42), .5 * u, .4)
		_back_off(3.0 + 10.0 * u, .4)
		sh.rotation.y += .02
		if randf() < .55:   # from the trees, the hills, the grass
			var a := randf() * TAU
			var p := ground(pp() + Vector3(cos(a), 0, sin(a)) * randf_range(14, 48))
			_dart(p, p + Vector3(0, randf_range(12, 24), 0), b.global_position, randf_range(.7, 1.1), "light", .22, [Color(1.4, 1.7, 2.0), Color("9ae0ff"), Color("4a9aff")])
	var z: float = await _gather("everyone", 3.0, "raise", b, at_, BIG, Color("9ae0ff"), each)
	if z < 0:
		return
	z = maxf(.25, z)
	own.cast_k = "slam"
	own.cast_n = .7
	own.cast_t = .7
	_snd("whoosh_big", 6, .4)
	var R := b.scale.x
	var goal: Vector3 = own.aim_pos()
	var fl: Vector3 = goal - pp()
	if aloft(goal, R * 1.5):      # at the sky, or at somebody up there
		if fl.length() < 8 + z * 22:
			goal = pp() + fl.normalized() * (8 + z * 22)
	elif Vector2(fl.x, fl.z).length() < 8 + z * 22:
		fl.y = 0
		goal = ground(pp() + (fl.normalized() if fl.length() > 1 else own.facing()) * (8 + z * 22))
	var t := 0.0
	var tk := 0.0
	while t < 7.0:
		await frame()
		var dt := tick()
		t += dt; tk -= dt
		var mt := _met(b, R, (goal - b.global_position).normalized(), 1.2 * (.6 + .6 * z), [Color(1.5, 1.7, 1.9), Color("8ad8ff")], dt)
		if mt == 1:
			t -= dt
			continue
		if mt == 2:
			b.queue_free()
			return
		if met_to != Vector3.INF:
			goal = met_to
		b.global_position = b.global_position.move_toward(goal, dt * minf(46.0, 9.0 + t * 26.0))
		b.scale = Vector3.ONE * R * (1.0 + .02 * sin(t * 30))
		sh.rotation.y += dt * 1.4
		sh2.rotation.x += dt * 1.1
		_shake(.2, b.global_position)
		if tk <= 0:
			tk = .1
			var g := ground(b.global_position)
			G.fx.light(b.global_position, Color("9ae0ff"), 50, 8, .25)
			if b.global_position.y - g.y < R * 1.1:
				ter.crater(g, R * .9, 1.2, .1)
				wor.hurt(g, R, 300, "light")
			for c in foes(b.global_position, R + 1.5):
				mag.strike(c, S("light", 90), 1, (goal - pp()).normalized() * 12, true)
		if b.global_position.distance_to(goal) < R * .6:
			break
	var p := b.global_position
	b.queue_free()
	_ink(p, [[1, Color(.95, 1, 1), Color(.02, .08, .26), .08], [3, Color(.3, .7, 1), Color(.01, .05, .22), .08]])
	_snd("nuke", 0, .8)
	_mood(Color(.2, .4, .8), .6, 4)
	_orb(p, 9.0 + z * 17.0, [Color(1.5, 1.7, 1.9), Color("8ad8ff"), Color("2a7aff")], "light", 300 + 1000 * z)


func _dazzler(_f: Vector3, _a: Vector3) -> void:
	own.cast_k = "flare"
	own.cast_n = .56
	own.cast_t = .56
	_snd("time", -4, 1.9)
	await G.wait(.22)
	if own.dead:
		return
	var o: Vector3 = own.mid() + Vector3(0, .7, 0)
	_snd("ray", 3, 2.2)
	_snd("light", 8, 1.4)
	_snd("boom_s", 2, 1.8)
	_flash(Color(1, 1, .92), .35 if not ghost else 0.0)
	for i in 3:
		G.fx.light(o, Color(1, 1, .85), 90, 16, .5)
	var b := _ball(G.shader_mat("blast", {"hot": Color(2, 2, 1.8), "col": Color(1, .95, .7), "pw": 1.4}), o)
	b.extra_cull_margin = 100
	b.scale = Vector3.ONE
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * 34, .30).set_ease(Tween.EASE_OUT)
	G.fx.tween_mat(b.material_override, "amt", 1.6, 0.0, .5, .05)
	G.fx.free_later(b, .6)
	for i in 22:   # straight rays, every way at once
		_beamlet(o, o + G.rv().normalized() * randf_range(14, 30), .05, [Color(1.9, 1.9, 1.5), Color("fff0a0")], .30)
	# it does not hurt anybody. Whoever is looking this way when it goes off sees nothing else for a while
	if not ghost:
		for c in foes(o, 90):
			if c.kind == "player":
				continue      # they know best themselves where they are looking
			var to: Vector3 = o - c.mid()
			if Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)).dot(to.normalized()) > .1 or to.length() < 1.5:
				if _sees(c.mid() + Vector3(0, c.hgt * .3, 0), o):
					c.put("dazzle", 7)
					_seeing_stars(c)
	var me = G.player
	if own != me and not me.dead and me.cam:      # it hurts nobody, so it asks nobody: you looked, you are blind
		var eye: Vector3 = me.cam.global_position
		var to: Vector3 = o - eye
		var way: float = (-me.cam.global_basis.z).dot(to.normalized())
		if to.length() < 140.0 and way > .50 and _sees(eye, o):
			G.fx.blinded(o, lerpf(4.0, 6.5, smoothstep(.50, .85, way)) * lerpf(1.0, .75, smoothstep(50.0, 140.0, to.length())))
			G.ui.toast("You looked straight into it!", Color("fff0a0"))


## one can tell from the outside: a ring of little lights round the head for as long as it lasts
func _seeing_stars(c) -> void:
	var l := []
	for i in 5:
		l.append(_ball(_plain(Color(1.9, 1.8, 1.1)), c.mid()))
	var u := 0.0
	G.fx.text(c.mid() + Vector3(0, c.hgt + .5, 0), "MY EYES!", Color("fff0a0"))
	while is_instance_valid(c) and not c.dead and (c.has("dazzle") or u < .4) and u < 9.0:
		await frame()
		u += tick()
		if not is_instance_valid(c):
			break
		for i in 5:
			var a := u * 5.0 + i * TAU / 5
			l[i].global_position = c.global_position + Vector3(cos(a) * c.rad * .9, c.hgt * 1.12 + sin(a * 2.0) * .06, sin(a) * c.rad * .9)
			l[i].scale = Vector3.ONE * (.05 + .03 * c.rad) * (1.0 + .5 * sin(u * 9.0 + i * 2.0))
	for q in l:
		q.queue_free()


## is there nothing solid between two points?
func _sees(a: Vector3, b: Vector3) -> bool:
	var l := a.distance_to(b)
	if ter.ray(a, (b - a) / maxf(l, .01), l, false).distance_to(b) > 1.5:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()