extends "res://scripts/sleuth.gd"
## What the boiler room is good at: getting people off the ground, back again, over here, and out of the way.
const STEAM := [Color(1.5, 1.45, 1.35), Color("fff0d2"), Color("e8a05a")]
const COPPER := Color("f0985a")
const MINT := Color("6ff0d8")
const HEAT := [Color(1.0, .97, .88), Color(1.0, .62, .22), Color(.72, .18, .10)]
const MORE_BANG := .12      # every parting gift that lands makes the next one this much bigger
var gifts := 0              # until you fall over


func _dull(c: Color, metal := .6, rough := .4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


# ------------------------------------------------------------ up
func _goingup(_f: Vector3, _a: Vector3) -> void:
	if copy:
		return
	const R := 7.0
	var d: Vector3 = own.facing()
	own.cast_k = "low"
	own.cast_n = .56
	own.cast_t = .56
	_snd("gas", 2, .7)
	_back_off(2.2, 1.6, 0.0, .6)
	var t := 0.0
	while t < .20 and not own.dead:      # down first
		await frame()
		t += mine()
		own.cast_k = "low"
		own.cast_t = .5
	if own.dead:
		return
	d = own.facing()
	var p: Vector3 = own.mid() + d * 1.3 * own.size
	own.cast_k = "upper"
	own.cast_n = .56
	own.cast_t = .54
	if not ghost:
		own.vel = d * 7.0 + Vector3(0, 7.5, 0)
		own.air = true
	_snd("whoosh_big", 3, 1.2)
	_hoop(p - Vector3(0, .6, 0), Vector3.UP, .4, 3.4, .35, COPPER, 5.0, .16)
	G.fx.puffs(ground(p) + Vector3(0, .2, 0), 1.0, "wind", 6, .9, STEAM[1], 1.2, -1.0)
	var got := 0
	for c in foes(p + d * .9, 2.9 * own.size):
		got += 1
		var big: bool = c.boss or c.rad > 1.7
		mag.strike(c, S("metal", 120), 1, d * (3.0 if big else 9.0) + Vector3(0, 7.0 if big else 33.0, 0))
		_hoop(c.mid(), (Vector3.UP * 2 + d).normalized(), .3, 3.2, .30, COPPER, 9.0, .18)
		if not big:
			_arrives(c, R)
	if got > 0:
		Sfx.at("boom_m", p, 4, 1.15)
		Sfx.at("hit", p, 7, .55)
		Sfx.at("block_lo", p, 2, .6)
		_shake(.55, p)
		if not ghost:
			G.fx.hitstop = maxf(G.fx.hitstop, .07)
	wor.hurt(p + d, 2.4, 120, "metal", Vector3(0, 9, 0))


## whoever went up is on the way back, and is not coming quietly
func _arrives(c, R: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = c.mid()
	var tr = G.fx.trail(n, "wind", .11, 24, .40, true, STEAM)
	var t := 0.0
	var at: Vector3 = c.mid()
	while t < 5.0 and is_instance_valid(c):
		await frame()
		if not is_instance_valid(c):
			break
		t += mine()
		at = c.mid()
		n.global_position = at
		if t > .35 and c.vel.y <= 1.0 and at.y - c.rad < ground(at).y + .8 or c.dead and t > .35:
			break
	if is_instance_valid(tr):
		tr.dead = true
	n.queue_free()
	var g := ground(at)
	if at.y - g.y > 6.0:
		g = at
	Sfx.at("boom_l", g, 3, 1.15)
	Sfx.at("rubble", g, 2, 1.0)
	_shake(.6, g)
	_hoop(g + Vector3(0, .3, 0), Vector3.UP, .6, R * 1.25, .45, COPPER, .6, .16)
	_hoop(g + Vector3(0, .8, 0), Vector3.UP, .4, R * .8, .38, STEAM[1], 2.0, .12)
	G.fx.puffs(g + Vector3(0, .4, 0), 2.0, "wind", 12, 1.3, STEAM[1], 1.6, -1.0)
	G.fx.streaks(g, "fire", 16, 20, .5, .35)
	G.fx.dust(g, 2.2)
	ter.crater(g, 3.4, 1.0)
	wor.hurt(g, R * .7, 190, "metal")
	for q in foes(g, R):
		if is_same(q, c):      # has had enough for the moment
			continue
		mag.strike(q, S("metal", 130), 1, (q.mid() - g).normalized() * 9.0 + Vector3(0, 7, 0))


# ------------------------------------------------------------ something to remember me by
func _partinggift(_f: Vector3, _a: Vector3) -> void:
	const FUSE := 3.0
	var o: Vector3 = own.hand()
	var d: Vector3 = (own.aim_pos() - o).normalized()
	var k := 1.0 + gifts * MORE_BANG
	var b := Node3D.new()
	add_child(b)
	b.global_position = o
	var sz := .30 * (1.0 + minf(.9, gifts * .05))
	_ball(_dull(Color("3a5f9a")), Vector3.ZERO, b).scale = Vector3.ONE * sz
	for i in 2:      # string, as round any parcel
		var s: MeshInstance3D = _ball(_dull(Color("f2b04a"), .1, .8), Vector3.ZERO, b)
		s.scale = Vector3(sz * 1.05, sz * 1.05, sz * .20) if i == 0 else Vector3(sz * .20, sz * 1.05, sz * 1.05)
	var lamp := _ball(_plain(Color(1.0, .45, .30)), Vector3(0, sz * 1.1, 0), b)
	lamp.scale = Vector3.ONE * sz * .34
	var gl := _glow(Color("ff7a4a"), 1.2, 1.8, b)
	gl.position.y = sz * 1.1
	_snd("whoosh", 0, 1.2)
	var v = d * 34.0 + Vector3(0, 2.5, 0) + (own.vel * .4 if not ghost else Vector3.ZERO)
	var on = null
	var off := Vector3.ZERO
	var t := 0.0
	var p := o
	while t < 3.0:      # until it meets something
		await frame()
		var dt := mine()
		t += dt
		v.y -= 17.0 * dt
		var to = p + v * dt
		for c in foes(to, .75):
			on = c
			off = (to - c.mid()).limit_length(c.rad * .9 + .1)
			break
		if on != null:
			break
		var q := PhysicsRayQueryParameters3D.create(p, to, 1)
		var hit: Dictionary = own.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			p = hit.position + hit.normal * .12
			break
		p = to
		if p.y < ground(p).y + .12:
			p = ground(p) + Vector3(0, .12, 0)
			break
		b.global_position = p
		b.rotate_object_local(Vector3.RIGHT, dt * 9.0)
	Sfx.at("squelch", p, 2, 1.1)
	Sfx.at("click", p, 4, .8)
	t = 0.0
	var beep := 0.0
	while t < FUSE:
		await frame()
		var dt := mine()
		t += dt; beep -= dt
		if on != null:
			if not is_instance_valid(on):
				break
			p = on.mid() + off
			if on.dead:
				break
		b.global_position = p
		if beep <= 0:
			beep = lerpf(.55, .07, t / FUSE)
			Sfx.at("tick", p, 2, 1.0 + t / FUSE * .9)
			_hoop(p, Vector3.UP, .2, 1.3 + t * .5, .22, Color("ff7a4a"), 0.0, .12)
		var u := clampf(beep / lerpf(.55, .07, t / FUSE), 0, 1)
		gl.scale = Vector3.ONE * lerpf(.15, .55, u)
		b.scale = Vector3.ONE * (1.0 + .14 * u * t / FUSE)
	b.queue_free()
	var r := 7.0 * (1.0 + minf(.5, gifts * .03))
	_orb(p, r * .55, HEAT, "fire", 0.0)      # the hole it leaves is smaller than what it reaches
	_hoop(p + Vector3(0, .4, 0), Vector3.UP, 1.0, r * 1.15, .4, HEAT[1], .5, .14)
	G.fx.streaks(p, "fire", 18, r * 3.5, .5, .4)
	G.fx.puffs(p, 2.2, "wind", 10, 1.4, STEAM[1], 1.6, -1.0)
	var who := 0
	for c in foes(p, r):
		mag.strike(c, S("fire", 230 * k), 1, (c.mid() - p).normalized() * 9.0 + Vector3(0, 8, 0))
		who += 1
	if who > 0 and not ghost and not own.dead and actor == null and not copy:
		gifts = mini(gifts + 1, 25)
		_toast_("Parting Gift +%d%%" % int(round(gifts * MORE_BANG * 100)))


func _toast_(w: String) -> void:
	G.ui.toast(w, COPPER)


# ------------------------------------------------------------ over here
func _comehere(_f: Vector3, _a: Vector3) -> void:
	if copy:
		return
	const FAR := 42.0
	var o := _hand_of("L")
	var d: Vector3 = (own.aim_pos() - o).normalized()
	var m := Node3D.new()      # a horseshoe magnet, open end first
	add_child(m)
	var arc := TorusMesh.new()
	arc.inner_radius = .26; arc.outer_radius = .50
	var bow: MeshInstance3D = G.fx.mi(arc, _dull(Color("d8a038")), Vector3.ZERO, m)
	bow.scale = Vector3(1, 1, .9)
	for s in [-1, 1]:
		var leg := CylinderMesh.new()
		leg.top_radius = .12; leg.bottom_radius = .12; leg.height = .5
		var l: MeshInstance3D = G.fx.mi(leg, _dull(Color("d8a038")), Vector3(.38 * s, 0, -.30), m)
		l.rotation.x = PI / 2
		var tip: MeshInstance3D = G.fx.mi(leg, _dull(Color("e4e2f0"), .9, .25), Vector3(.38 * s, 0, -.62), m)
		tip.rotation.x = PI / 2
		tip.scale = Vector3(1.08, .38, 1.08)
	var links := []
	var lm := TorusMesh.new()
	lm.inner_radius = .055; lm.outer_radius = .10
	lm.rings = 12; lm.ring_segments = 6
	var iron := _dull(Color("6c6884"), .8, .4)
	for i in 56:
		var l: MeshInstance3D = G.fx.mi(lm, iron)
		l.visible = false
		links.append(l)
	_snd("hook_shot", 2, .6)
	_snd("cannon", -8, 1.5)
	own.cast_k = "push"
	var p := o
	var L := 0.0
	var got = null
	var back := false
	var t := 0.0
	var beat := 0.0
	var ring := 0.0
	while t < 4.0 and not own.dead:
		await frame()
		var dt := mine()
		t += dt; beat -= dt; ring -= dt
		own.cast_k = "jabL"
		own.cast_n = .56
		own.cast_t = .34
		o = _hand_of("L")
		if not back:
			var to := p + d * 78.0 * dt
			L += 78.0 * dt
			for c in foes(p.lerp(to, .5), 1.25):
				got = c
				break
			if ring <= 0:
				ring = .07
				_hoop(p + d * .5, d, .3, 1.3, .22, MINT, 4.0, .12)
			if got != null:
				back = true
				mag.strike(got, S("metal", 90), 1, Vector3.ZERO)
				Sfx.at("hook_bite", p, 6, .6)
				Sfx.at("block_lo", p, 5, .9)
				_shake(.3, p)
				_hoop(p, d, .3, 3.0, .30, MINT, 0.0, .2)
				got.put("stag", .7)
			elif L > FAR or ter.ray(p, d, p.distance_to(to) + .2, false).distance_to(p) < p.distance_to(to):
				back = true
				Sfx.at("block_hi", p, 2, .7)
			else:
				p = to
		else:
			if got != null and (not is_instance_valid(got) or got.dead):
				got = null
			var home: Vector3 = own.mid() + own.facing() * (1.5 + (got.rad if got != null else 0.0)) * own.size      # in front of you, wherever you have turned to
			_hum("reel", "reel", -4.0, .7)
			if got != null:
				p = got.mid()
				var way: Vector3 = home - p
				var heavy: bool = got.boss or got.rad > 1.7
				if beat <= 0 and not ghost:
					beat = .05
					if heavy:      # then you go to them
						own.vel = -way.normalized() * 30.0 + Vector3(0, 2, 0)
						own.push_t = own.t + .12
						own.states["dash"] = G.now + .1
					else:
						got.vel = way.normalized() * minf(40.0, 9.0 + way.length() * 7.0) + Vector3(0, 1.0, 0)
				if way.length() < (2.6 if not heavy else 3.5 + got.rad):
					if not heavy and not ghost:
						got.vel = Vector3.ZERO
						got.put("stag", .6)
					_hoop(p, Vector3.UP, .4, 2.2, .3, MINT, 0.0, .16)
					Sfx.at("block_lo", p, 2, 1.1)
					break
			else:
				p = p.move_toward(o, 90.0 * dt)
				if p.distance_to(o) < 1.0:
					break
		if p.distance_to(o) > .2:
			var w := (p - o).normalized()
			m.global_transform = Transform3D(Basis.looking_at(w, Vector3.UP if absf(w.y) < .98 else Vector3.RIGHT) * Basis.from_scale(Vector3.ONE * own.size), p)
			_chain(links, o, p - w * .45 * own.size, t)
	m.queue_free()
	for l in links:
		l.queue_free()


## links, every other one turned, and a little slack while there is still some
func _chain(l: Array, a: Vector3, b: Vector3, t: float) -> void:
	var n := clampi(int(a.distance_to(b) / .34), 2, l.size())
	var w := (b - a).normalized()
	var bs := Basis.looking_at(w, Vector3.UP if absf(w.y) < .98 else Vector3.RIGHT)
	var gap := a.distance_to(b) / n
	for i in l.size():
		l[i].visible = i < n
		if i >= n:
			continue
		var u := (i + .5) / n
		var q := a.lerp(b, u) + Vector3(0, -sin(u * PI) * .25 + sin(u * 22.0 - t * 30.0) * .05 * sin(u * PI), 0)
		l[i].global_transform = Transform3D(bs * Basis(Vector3.BACK, PI * .5 * (i % 2)) * Basis.from_scale(Vector3(1.0, 1.0, maxf(1.0, gap / .17))), q)


# ------------------------------------------------------------ every valve open
func _fullsteam(_f: Vector3, _a: Vector3) -> void:
	if copy:
		return
	const LONG := 6.5
	var g := ground(pp())
	_snd("kettle", 2, .8)
	_snd("charge", 0, .6)
	_back_off(4.5, LONG + 1.6, 1.0, .8)
	_mood(Color(.42, .20, .08), .35, LONG + 1.0)
	G.fx.dust(g, 2.2)
	var b := Node3D.new()
	add_child(b)
	_ball(_plain(HEAT[0]), Vector3.ZERO, b)
	_glow(HEAT[1], 1.2, 2.0, b).scale = Vector3.ONE * 3.0
	var t := 0.0
	var puff := 0.0
	var up: float = own.global_position.y + 2.2
	var shot := false
	while t < LONG + .9 and not own.dead:
		await frame()
		var dt := mine()
		t += dt; puff -= dt
		own.cast_k = "blast"
		own.cast_n = .56
		own.cast_t = .42
		if not ghost:      # on a cushion of steam, and you may still drift about
			own.vel.y = clampf((up - own.global_position.y) * 4.0, -3.0, 5.0)
			own.states["dash"] = G.now + .06
			own.air = true
			own.states["verdict"] = G.now + 1.5
		var at: Vector3 = own.mid() + own.facing() * 1.05 * own.size
		b.global_position = at
		b.scale = Vector3.ONE * own.size * (.30 * smoothstep(0.0, .9, t)) * (1.0 + .08 * sin(t * 40.0))
		b.visible = not shot
		if puff <= 0:
			puff = .11
			var f: Vector3 = own.facing()
			for s in [-1, 1]:
				G.fx.puffs(own.mid() + _right(f) * .4 * s - f * .3 + Vector3(0, -.3, 0), .26, "wind", 1, .7, STEAM[1], .5, -2.0)
			if not shot:
				_hoop(at, f, 1.5, .2, .25, HEAT[1], 0.0, .12)
		if t >= .9 and not shot:
			shot = true
			_snd("ray", 4, .5)
			_snd("boom_l", 2, 1.0)
			_flash(Color(1, .8, .55), .25)
			_torrent({"R": 1.05, "life": LONG, "cols": HEAT, "core": Color(1, .96, .84), "coil": Color("ffc27a"), "el": "fire", "dot": 34, "k": 6.0, "end": 260, "turn": 4.0, "far": 90.0, "pose": "blast", "pw": 1.1})
	b.queue_free()
	if not own.dead:
		_snd("gas", 4, .6)
		G.fx.puffs(own.mid(), 1.4, "wind", 9, 1.1, STEAM[1], 1.4, -1.5)


# ------------------------------------------------------------ what some people's right hand does instead of swinging a stick
const SPRAY := [Vector2(0, 0), Vector2(.9, .2), Vector2(-.8, .4), Vector2(.3, -.9), Vector2(-.35, .95), Vector2(.55, .8), Vector2(-.95, -.35), Vector2(-.3, -.7), Vector2(.85, -.55)]
const LEAD := [Color(1.5, 1.35, 1.0), Color("ffe0a0"), Color("ff9a4a")]
var drawn := 0.0


func _refill(n: float) -> void:
	if not ghost and actor == null:
		own.mana = minf(G.max_mana(), own.mana + n)


## nine at once, and not all to the same address
func _pellets(from: Vector3, aim: Vector3, turn: int) -> void:
	const FAR := 34.0
	var d := (aim - from).normalized()
	own.cast_k = "point"
	own.cast_n = .38
	own.cast_t = .38
	var r := _right(d if absf(d.y) < .97 else own.facing())
	var u := r.cross(d)
	Sfx.at("cannon", from, -4, 1.7)
	Sfx.at("boom_s", from, -3, 1.5)
	G.fx.light(from, LEAD[1], 14, 6, .10)
	G.fx.streaks(from, "fire", 9, 20, .35, .18, d)
	G.fx.puffs(from + d * .3, .30, "wind", 4, .6, STEAM[1], .5, -1.0)
	_hoop(from + d * .2, d, .1, .9, .16, LEAD[2], 5.0, .2)
	_shake(.14, from)
	if not ghost and not own.air:
		own.vel -= d * Vector3(1, 0, 1) * 2.5
	var hurt_ := {}
	for q in SPRAY:
		var w: Vector2 = q.rotated(turn * 1.1) * .075
		var e := (d + r * w.x + u * w.y).normalized()
		var end: Vector3 = ter.ray(from, e, FAR, false)
		var ray := PhysicsRayQueryParameters3D.create(from, end, 1)
		var hit: Dictionary = own.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			end = hit.position
		var got = null
		var near := from.distance_to(end)
		for c in foes(from + e * near * .5, near * .5 + 1.0):
			var p := Geometry3D.get_closest_point_to_segment(c.mid(), from, end)
			if p.distance_to(c.mid()) < c.rad + .12 and from.distance_to(p) < near:
				near = from.distance_to(p)
				got = c
		end = from + e * near
		if got != null:
			hurt_[got] = hurt_.get(got, 0) + 1
		_pellet(from, end)
		G.fx.burst(end, "fire" if got == null else "light", 2, 3.0, .12, .25)
		if got == null and near < FAR - .5:
			wor.hurt(end, .5, 9, "metal", e * 3)
	for c in hurt_:
		var n: int = hurt_[c]
		var k := clampf(1.25 - from.distance_to(c.mid()) / FAR, .35, 1.0)
		mag.strike(c, S("metal", 4.5 * n * k), 1, d * (1.0 + n * .9) + Vector3(0, n * .25, 0))
		Sfx.at("hit", c.mid(), -2, 1.3)
	if hurt_.size() > 0:
		_refill(6)


func _pellet(a: Vector3, b: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = .012; c.bottom_radius = .022; c.height = 1.0; c.radial_segments = 6; c.rings = 1
	var m: MeshInstance3D = G.fx.mi(c, _plain(LEAD[1]))
	var L := a.distance_to(b)
	var d := (b - a) / maxf(L, .01)
	var bs := Basis(Quaternion(Vector3.UP, d))
	var t := 0.0
	while t < 1.0:
		var x := t * L
		var l := minf(2.2, L - x)
		m.global_transform = Transform3D(bs * Basis.from_scale(Vector3(1, maxf(.05, l), 1)), a + d * (x + l * .5))
		await frame()
		t += mine() * 190.0 / maxf(L, 4.0)
	m.queue_free()


## for as long as it is held, and friends see it coming
func _draw_back() -> void:
	drawn = G.now
	var me_ := drawn
	var t := 0.0
	var full := false
	_snd("stretch", -8, .7)
	while t < 6.0 and not own.dead and drawn == me_ and (ghost or own.sec_on):
		await frame()
		t += mine()
		own.cast_k = "draw"
		own.cast_n = .56
		own.cast_t = .40
		var h := _hand_of("L")
		if t > .75 and not full:
			full = true
			_hoop(h, own.facing(), .9, .15, .25, BRASS, 0.0, .2)
			G.fx.light(h, BRASS, 8, 4, .2)
			_snd("click", 0, .7)
		if full and fmod(t, .16) < mine():
			G.fx.burst(h, "light", 2, 1.5, .10, .3)
	if drawn == me_:
		drawn = 0.0


func _heavy(aim: Vector3, z: int) -> void:
	drawn = 0.0
	var k := z / 4.0
	var d = (aim - own.mid()).normalized()
	_snd("whoosh_big" if z > 2 else "whoosh", 0, 1.1 - .25 * k)
	if not ghost:
		own.vel = d * Vector3(1, .45, 1) * lerpf(9.0, 19.0, k) + Vector3(0, 1.5 if not own.air else 0.0, 0)
		own.push_t = own.t + .16
	var t := 0.0
	var did := false
	var broke := false
	while t < .30 and not own.dead:
		await frame()
		t += mine()
		own.cast_k = "jabL"
		own.cast_n = .56
		own.cast_t = .36
		if did or t < .05:
			continue
		var p: Vector3 = own.mid() + d * 1.3 * own.size
		for c in foes(p, 1.35 * own.size):
			did = true
			mag.strike(c, S("earth", lerpf(28, 105, k)), 1, d * lerpf(7.0, 20.0, k) + Vector3(0, lerpf(2.5, 6.0, k), 0))
		if not did:
			var what := _in_the_way(own.mid(), p + d * .45 * own.size)
			if what != "":      # a tree, a wall, the floor: that is heard as well
				did = true
				broke = true
				Sfx.at(what, p, 1 + 3 * k, 1.05 - .25 * k)
				G.fx.dust(p, .8 + 1.2 * k)
				wor.hurt(p + d * .3 * own.size, 1.2 + .5 * k, 20 + 110 * k, "earth", d * (4 + 9 * k))
		elif not broke:
			_refill(6 + 8 * k)
		if did:
			Sfx.at("hit", p, 5, .9 - .3 * k)
			Sfx.at("boom_s", p, -2 + 6 * k, 1.0)
			_hoop(p, d, .3, lerpf(1.6, 3.6, k), .26, BRASS, 5.0, .2)
			G.fx.streaks(p, "earth", 6 + int(10 * k), 20, .4, .22, d)
			_shake(.15 + .35 * k, p)
			if not ghost:
				G.fx.hitstop = maxf(G.fx.hitstop, .03 + .05 * k)
	if broke:
		return
	var at: Vector3 = own.mid() + d * 1.6 * own.size
	wor.hurt(at, 1.2 + .5 * k, 20 + 110 * k, "earth", d * (4 + 9 * k))


## what a fist going from a to b runs into that is not alive, as the sound it makes
func _in_the_way(a: Vector3, b: Vector3) -> String:
	for e in wor.near(b, .6 * own.size):
		if not e.has("solid") and wor.TREE[e.k][0] > 8 and b.y > e.p.y - .5 and b.y < e.p.y + G.prop_aabb(e.k).end.y * e.s + .4:
			return "bones" if wor.fire.woody(e.k) else "rubble"
	if b.y < ter.h(b.x, b.z) + .05 or not ter.struck(a, b).is_empty():
		return "rubble"
	return ""


## short, straight, and on to the next one
func _jab(aim: Vector3, hand_: int) -> void:
	var d = (aim - own.mid()).normalized()
	own.cast_k = "jabL" if hand_ == 0 else "jabR"
	own.cast_n = .32
	own.cast_t = .32
	_snd("whoosh", -6, 1.4)
	var t := 0.0
	while t < .07:
		await frame()
		t += mine()
	if own.dead:
		return
	var p: Vector3 = own.mid() + d * 1.35 * own.size
	var l := foes(p, 1.3 * own.size)
	for c in l:
		mag.strike(c, S("metal", 13), 1, d * 6.0 + Vector3(0, 2.0, 0))
	if l.size() > 0:
		_refill(6)
		Sfx.at("hit", p, 0, 1.0)
		Sfx.at("block_lo", p, -8, 1.3)
		_hoop(p, d, .2, 1.3, .18, COPPER, 4.0, .2)
		_shake(.10, p)
	wor.hurt(p, 1.0, 16, "", d * 3)
