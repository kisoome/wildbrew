extends "res://scripts/crane.gd"
## Two more arms. They punch when you punch, they throw what you throw, and if you were patient while they grew
## they will stand under a falling moon with you and hold it up (brace.gd does the counting, arms.gd the arms).
const HANDS := 30.0      # seconds you keep them
const FULL_ := 2.4       # and holding it for that long is patient enough
## what is thrown, shot or cut with a hand: ordinary shapes, and the famous ones that are over at once
const HANDY := ["bolt", "barrage", "bomb", "serpent", "wave", "blade", "fangs"]
const VOLLEY := ["plainmagic", "bigbang", "cutter", "crescent", "hailstone", "oneline", "reversal", "emberflowers", "saw", "firefist", "thunderwyrm", "riverwyrm", "spears"]


func _fourarms(_f: Vector3, _a: Vector3) -> void:
	if copy or not _keep_hold("fourarms"):
		return
	var H := hold
	var t := 0.0
	var tk := 0.0
	var i := 0
	var out := false
	var full := false
	_snd("charge", 0, .5)
	_mood(Color(.30, .10, .04), .5, 1.6)
	while t < .85 or _held(H):
		if own.dead:
			return
		await frame()
		var dt := mine()
		t += dt; tk -= dt
		var u := clampf(t / FULL_, 0, 1)
		own.states["charge"] = G.now + .3
		own.cast_k = "power"
		own.cast_n = .56
		own.cast_t = .4
		_hum("charge", "charge", lerpf(-8.0, 2.0, u), lerpf(.45, .95, u) * (1.0 + .02 * sin(t * 22)))
		if t > .5:
			own.states["arms"] = G.now + HANDS
			if not out:
				out = true
				_snd("burst", 5, .8)
				_snd("stretch", 3, .6)
				_shake(.5)
				_flash(Color(1, .7, .4), .25)
				G.fx.ring(pp(), 7, "fire", .5, .16)
				for s in [-1.0, 1.0]:
					var q: Vector3 = own.mid() + _right(own.facing()) * s * .4 * own.size
					_hoop(q, _right(own.facing()), .15, 2.4, .35, Color("ffb060"), 0.0, .16)
					G.fx.streaks(q, "fire", 8, 12, .4, .3, _right(own.facing()) * s)
		if u >= 1.0:
			own.states["brawn"] = G.now + HANDS
			own.states["rush"] = G.now + 1.0      # the flames stay a moment, then the arms are what you see
			if not full:
				full = true
				_full(own.mid(), Color("ffa040"))
				_snd("legend", -2, .7)
				_shake(.6)
				G.fx.ring(pp(), 13, "fire", .7, .14)
				_toast("Now let something very big come down", Color("ffd0a0"))
		if tk <= 0:
			tk = .11
			i += 1
			_shake(.07 + .16 * u)
			G.fx.ring(pp(), 2.5 + 4 * u, "earth", .35)
			wor.scatter("p_stone0", ground(pp() + _disc(3 + 4 * u)) + Vector3(0, .2, 0), 1 + int(u * 2), 2, Vector3(0, 7, 0), .3, Color("b8a088"))
			if i % 4 == 0:
				_hoop(own.mid(), Vector3.UP, .6, 3.5 + 3 * u, .4, Color("ff9a4a"), 0.0, .14)
	if _held(H):
		hold = {}
	if own.dead:
		return
	_snd("whoosh_big", 3, .9)
	_snd("boom_m", 2, .7)
	_shake(.5)
	G.fx.ring(pp(), 10, "earth", .6, .18)
	G.fx.dust(pp(), 3.0)


## the other three hands, one after another
func more_hands(s: Dictionary) -> void:
	if copy or not own.has_state("arms") or own.more == null:
		return
	var plain: bool = s.leg == ""
	if not (s.form in HANDY if plain else s.leg in VOLLEY):
		return
	for i in 3:
		await G.wait(.06 if plain else .15)
		if not is_instance_valid(own) or own.dead or own.more == null:
			return
		var p: Vector3 = own.more.palms[i]
		var a: Vector3 = own.aim_pos()
		G.fx.light(p, D.EL[s.el].mid, 7, 3, .15)
		if plain:
			var side = _right((a - p).normalized()) * [.9, -.9, 1.8][i] * (1.6 if s.form in ["wave", "bomb", "fangs"] else .5)
			mag.cast(s, p, a + side, true)
		else:
			copy = true
			call("_" + s.leg, p, a)
			copy = false


## what happens to it once it gives way: every arm you have, and some that are only the memory of one
func _pummel(h: Dictionary) -> void:
	var A: Array = _own_arms()
	var l := []
	for i in 10:
		if A[i % 2].limb.is_empty() and A[i % 2].fist.is_empty():
			continue
		var q := _long_arm(A[i % 2])
		q.t = i / 10.0
		q["to"] = h.at
		l.append(q)
	var t := 0.0
	var hk := 0.0
	var n := 0
	var B: float = G.main.clash.brace.BEAT
	while t < B and h.state == 1 and is_instance_valid(own) and not own.dead:
		await frame()
		var dt := tick()
		t += dt; hk -= dt
		if not is_instance_valid(own):
			break
		var last := t > B - .30      # a breath, and then all of them at once
		var d: Vector3 = -h.way
		var side = _right(d) if absf(d.y) < .95 else own.facing().cross(Vector3.UP)
		var up = side.cross(d)
		for q in l:
			if not last:
				q.t += dt / .15
				if q.t >= 1.0:
					q.t = fmod(q.t, 1.0)
					q["to"] = h.at + (side * G.to(1.0) + up * G.to(1.0)) * minf(4.0, 1.0 + h.R * .16)
			var u := sin(PI * pow(q.t, .7)) if not last else (0.0 if t < B - .14 else smoothstep(B - .14, B - .04, t))
			var a: Vector3 = own.sk.global_transform * own.sk.get_bone_global_pose(own.sk.find_bone(q.bone)).origin
			_fling_arm(q, (q.to if not last else h.at) - a, u, 1.0 + .7 * u)
		if hk <= 0 and not last:
			hk = .055
			n += 1
			var p: Vector3 = h.at + (side * G.to(1.0) + up * G.to(1.0)) * minf(4.0, 1.0 + h.R * .16)
			Sfx.at("hit", p, 4, .7 + n * .035)
			if n % 3 == 0:
				Sfx.at("boom_s", p, 3, .8 + n * .02)
			_hoop(p, d, .2, 2.4 + h.R * .06, .18, Color("ffd8a0"), 0.0, .18)
			G.fx.streaks(p, "fire", 4, 20, .4, .2, h.way * -1.0)
			_shake(.32, p)
	for q in l:
		q.n.queue_free()


## bend your knees. Further. And then let go of the ground
func _giantleap(_f: Vector3, _a: Vector3) -> void:
	if copy or not _keep_hold("giantleap"):
		return
	var H := hold
	var t := 0.0
	var tick_ := 0.0
	var most: float = .62 if G.duel != null and G.duel.on else 1.0      # nobody leaves the arena
	while t < .25 or _held(H):
		if own.dead:
			return
		await frame()
		var dt := mine()
		t += dt; tick_ -= dt
		var u := minf(1.0, t / 1.9)
		own.land_t = maxf(own.land_t, .28)
		own.states["charge"] = G.now + .2
		_hum("charge", "charge", lerpf(-10.0, 0.0, u), lerpf(.5, 1.3, u * u))
		if t >= 1.9 and t - dt < 1.9:
			_full(pp(), Color(.85, .92, 1))
		if tick_ <= 0:
			tick_ = .09
			_shake(.05 + .17 * u)
			G.fx.dust(ground(pp() + _disc(1.5 + 2.5 * u)), .5 + u)
			if u > .3:
				wor.scatter("p_stone0", ground(pp() + _disc(2.0 + 3.0 * u)) + Vector3(0, .2, 0), 1, 2, Vector3(0, 4.0 + 5.0 * u, 0), .3, Color("c8c0b0"))
			if u > .55 and not own.air:
				ter.daub(pp(), 2.0 + 3.0 * u, 2, .8)
	var k := minf(most, clampf((t - .1) / 1.8, 0, 1))
	var full := k >= .97
	var g := ground(pp())
	var d: Vector3 = (own.aim_pos() - own.mid()).normalized()
	if not ghost and actor == null:
		d = -own.eye.basis.z
		G.luna.leap(k)
	d.y = maxf(d.y, .35)
	d = d.normalized()
	_snd("whoosh_big", 3, 1.1 - .4 * k)
	Sfx.at("boom_l" if k > .5 else "boom_s", g, 2 + 4 * k, .8)
	_shake(.3 + .6 * k)
	G.fx.boom(g + Vector3(0, .5, 0), 2.5 + 8.0 * k, "wind", "earth")
	G.fx.ring(g, 6.0 + 26.0 * k, "wind", .7, .2)
	G.fx.dust(g, 2.0 + 4.0 * k)
	ter.crater(g, 2.5 + 8.0 * k, .8 + 3.6 * k)
	wor.hurt(g, 3.0 + 7.0 * k, 80 + 260 * k, "wind")
	for c in foes(g, 3.0 + 8.0 * k):
		mag.strike(c, S("wind", 30 + 110 * k), 1, (c.global_position - g).normalized() * 12 + Vector3(0, 9, 0), true)
	for i in (5 if full else 2):      # rings that open behind you
		_hoop(own.mid() + d * (2.0 + i * 9.0), d, 1.2, 5.0 + i * 1.6 + 4.0 * k, .45 + i * .08, Color(.85, .95, 1), 4.0, .12)
		await G.wait(.045)
