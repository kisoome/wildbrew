extends "res://scripts/scrolls.gd"
## The festival. A drum to wear and play as you please, a very large one that you hit once, a few that do everybody good,
## one that manages without you, and one that you cannot stop.
const RED_ := [Color(1.9, 1.5, 1.3), Color("ff5a3c"), Color("d8281f")]
const BLUE_ := [Color(1.4, 1.8, 1.95), Color("4cd2ea"), Color("1f86c4")]
const GOLD_ := [Color(2.0, 1.8, 1.2), Color("ffd040"), Color("f08a1c")]
const LEAF_ := [Color(1.7, 2.0, 1.5), Color("8af09a"), Color("2fb868")]
const DUSK_ := [Color(1.6, 1.5, 2.0), Color("9a8cff"), Color("4a3ad0")]
const HUE := {"red": RED_, "blue": BLUE_, "gold": GOLD_}
## what the drum can be talked into. [name, the skin, the rim, how loud]
const VOICE := [["Drum", "taiko_don", "taiko_ka", 1.0], ["Wood blocks", "block_lo", "block_hi", 1.0], ["Strings. Left goes down, right goes up", "koto", "koto", 2.0], ["Poultry", "cluck", "chirp", 1.0]]
const SCALE := [-12, -10, -8, -5, -3, 0, 2, 4, 7, 9, 12]
const STICK := .285
var kit := {}            # the one you wear
var voice := 0
var rung := 5            # where on the scale the strings are
var struck_ := [-999, -999]      # when, skin and rim
var flown := 0


func cast(s: Dictionary, from: Vector3, aim: Vector3) -> void:
	if s.leg == "k_beat":
		_beat(s)
	else:
		super(s, from, aim)


# ------------------------------------------------------------ the thing itself
## a drum and two sticks. sc: how wide the skin is; worn: hanging in front of you, facing up, or standing before you
func _kit(sc: float, worn := false) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var d: Node3D = G.model("taiko")
	n.add_child(d)
	var K := {"n": n, "d": d, "sc": sc, "worn": worn, "age": 0.0, "bump": 9.0, "sticks": {}, "tip": {}, "at": {"R": 9.0, "L": 9.0}, "rim": {"R": false, "L": false}, "cords": []}
	for s in ["R", "L"]:
		var b: Node3D = G.model("bachi")
		n.add_child(b)
		K.sticks[s] = b
		K.tip[s] = Vector3.ZERO
		if worn:
			var c := CylinderMesh.new()
			c.top_radius = .012; c.bottom_radius = .012; c.height = 1.0; c.radial_segments = 8; c.rings = 1
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("7c1016")
			m.roughness = 1.0
			K.cords.append(G.fx.mi(c, m, Vector3.ZERO, n))
	return K


## the middle of the chest, and which way is up from there
func _chest() -> Transform3D:
	var sk: Skeleton3D = own.sk
	return Transform3D(sk.global_basis, (sk.global_transform * sk.get_bone_global_pose(own.bi.chest)).origin)


## where the skin is, seen from the chest: [its middle, which way it looks]
func _skin(K: Dictionary) -> Array:
	if K.worn:
		return [Vector3(0, -.085, .315), Vector3(0, .80, -.60)]
	return [Vector3(0, lerpf(.12, -.02, smoothstep(.62, .85, K.sc)) + maxf(0.0, .5 * K.sc - .43), .47), Vector3(0, .0, -1)]      # (a middling one stands low enough to look over)


## one hand. lift 0: touching the drum, 1: as far away as it gets
func _swing(K: Dictionary, s: String, lift: float, rim: bool) -> void:
	var q := 1.0 if s == "L" else -1.0
	var S_ := _skin(K)
	var hand: Vector3
	if K.worn:
		var x := Vector3(q * (.5 * K.sc if rim else .05), 0, 0)
		K.tip[s] = S_[0] + x + S_[1] * (.015 + .20 * lift) + Vector3(q * .04 * lift, .03 * lift, 0)
		hand = S_[0] + Vector3(x.x * .75 + q * .075, .125 + .16 * lift, -.165 + .02 * lift)
	else:
		var a := Vector3(q * (.27 if rim else .08), -.14 if rim else .10, .46)
		var h := Vector3(q * (.20 if rim else .10), -.02 if rim else .14, .235)
		K.tip[s] = a.lerp(Vector3(q * .13, .56, -.04), lift) + Vector3(0, .10, 0) * sin(lift * PI)
		hand = h.lerp(Vector3(q * .20, .34, .03), lift)
	own.beat[s] = hand
	own.beat[s + "e"] = Vector3(q, -.45, -.35)


func _carry_kit(K: Dictionary, dt: float) -> void:
	K.age += dt
	K.bump += dt
	own.beat["till"] = own.t + .12
	own.beat["big"] = not K.worn
	own.bare_t = maxf(own.bare_t, own.t + .2)
	var C := _chest()
	var S_ := _skin(K)
	var z: Vector3 = S_[1]
	var x := Vector3.UP.cross(z).normalized() if absf(z.y) < .95 else Vector3.LEFT
	var B := Basis(x, z.cross(x), z)
	var grow := minf(1.0, K.age / .16)
	grow = 1.0 + 2.2 * pow(grow - 1.0, 3.0) + 1.2 * pow(grow - 1.0, 2.0)      # a little too big, and then right
	var hit: float = exp(-K.bump * 16.0)
	var r: float = K.sc * grow
	var deep := r * .75 * (1.0 - .13 * hit)
	K.d.global_transform = Transform3D(C.basis * B * Basis.from_scale(Vector3(r * (1.0 + .06 * hit), r * (1.0 + .06 * hit), maxf(.01, deep))), C.origin + C.basis * (S_[0] - z * deep * .53))
	K.n.visible = not (ghost and own.hidden())
	for s in ["R", "L"]:
		var hb: Transform3D = own.sk.global_transform * own.sk.get_bone_global_pose(own.bi["hand" + s])
		var p := hb * Vector3(-.02 if s == "R" else .02, -.05, .02)
		var tip: Vector3 = C.origin + C.basis * (K.tip[s] as Vector3)
		var y := (tip - p).normalized() if tip.distance_to(p) > .01 else Vector3.UP
		var side := y.cross(Vector3.FORWARD if absf(y.z) < .9 else Vector3.RIGHT).normalized()
		K.sticks[s].global_transform = Transform3D(Basis(side, y, side.cross(y)) * Basis.from_scale(Vector3.ONE * C.basis.x.length() * grow), p)
	for i in K.cords.size():      # over the shoulders
		var q := 1.0 if i == 1 else -1.0
		var a: Vector3 = K.d.global_transform * Vector3(-q * .655, .02, 0)
		var b := C.origin + C.basis * Vector3(q * .075, .165, .045)
		var y := b - a
		var side := y.cross(Vector3.FORWARD).normalized()
		K.cords[i].global_transform = Transform3D(Basis(side, y, side.cross(y).normalized()), (a + b) * .5)


## away with it
func _drop_kit(K: Dictionary) -> void:
	if not is_instance_valid(K.n):
		return
	var p: Vector3 = K.d.global_position
	G.fx.puffs(p, .22 * minf(K.sc, 1.4) * own.size, "wind", 6, .45, Color("fff4e6"))
	K.n.queue_free()
	if is_instance_valid(own):
		own.beat = {}


## the skin gives, a ring runs over it, and out comes a note
func _knock(K: Dictionary, kind: String, big := false) -> void:
	K.bump = 0.0
	var S_ := _skin(K)
	var C := _chest()
	var n := (C.basis * (S_[1] as Vector3)).normalized()
	var p: Vector3 = C.origin + C.basis * (S_[0] as Vector3) + n * .03
	var c: Array = HUE[kind]
	_hoop(p, n, .04, .5 * K.sc * (1.5 if big else 1.1) * own.size, .24, c[1], .10, .30)
	if big:
		_hoop(p, n, .1, 1.1 * K.sc * own.size, .34, c[1], .3, .14)


## a sound that belongs to whoever is playing, exactly as high as it should be
func _tone_(n: String, v := 0.0, pitch := 1.0) -> void:
	Sfx.note(n, own.mid(), v + 2.0, pitch)


# ------------------------------------------------------------ notes, the round sort
func _button(kind: String, sc: float) -> Node3D:
	var m: Node3D = G.model("beat_" + kind)
	add_child(m)
	m.scale = Vector3.ONE * sc
	flown += 1
	m.tree_exited.connect(func(): flown -= 1)
	return m


## one that floats off and thinks no more about it
func _float_off(kind: String, p: Vector3, v: Vector3, sc: float, life := .9) -> void:
	if flown > 90:
		return
	var m := _button(kind, .01)
	m.global_position = p
	var turn := randf() * TAU
	var spin := randf_range(1.5, 3.5) * (1 if randf() < .5 else -1)
	var t := 0.0
	while t < life:
		await frame()
		var dt := minf(.05, mine())
		t += dt
		v = v * exp(-dt * 2.6) + Vector3(0, dt * 1.1, 0)
		m.global_position += v * dt
		turn += spin * dt
		var u := t / life
		var to: Vector3 = G.player.cam.global_position - m.global_position
		m.rotation = Vector3(sin(turn * 1.3) * .35, atan2(to.x, to.z) + sin(turn) * .6, 0)
		m.scale = Vector3.ONE * sc * maxf(.01, minf(1.0, t / .08) * (1.0 - smoothstep(.70, 1.0, u)))
	m.queue_free()


## and one that goes somewhere. bend: how wide a way round it takes
func _pitch(kind: String, a: Vector3, to, secs: float, sc: float, dmg: float, r: float, bend := Vector3.ZERO) -> void:
	var m := _button(kind, sc)
	m.global_position = a
	var c: Array = HUE[kind]
	var tr = G.fx.trail(m, "light", sc * .62, 14, .22, false, [c[0], c[1], c[2]])
	var e: Vector3 = to if to is Vector3 else to.mid()
	var t := 0.0
	var turn := randf() * TAU
	while t < secs:
		await frame()
		t += mine()
		if not to is Vector3 and is_instance_valid(to):
			e = to.mid()
		var u := minf(1.0, t / secs)
		var p := a.lerp(e, u) + bend * sin(u * PI)
		var d := p - m.global_position
		m.global_position = p
		turn += mine() * 13.0
		if d.length() > .01:
			m.global_basis = Basis.looking_at(-d.normalized(), Vector3.UP if absf(d.normalized().y) < .95 else Vector3.RIGHT) * Basis(Vector3.BACK, turn) * Basis(Vector3.UP, sin(turn * .5) * .5) * Basis.from_scale(Vector3.ONE * sc)
	if is_instance_valid(tr):
		tr.dead = true
	m.queue_free()
	var n: Vector3 = (G.player.cam.global_position - e).normalized()
	_hoop(e, n, r * .15, r * .85, .22, c[1], 0.0, .26)
	G.fx.burst(e, "light", 7, 5, .16 + sc * .15, .35, -1, c)
	Sfx.at("taiko_ka" if kind == "blue" else "taiko_don", e, -7, 1.25)
	wor.hurt(e, r * .5, dmg * .5, "", (e - a).normalized() * 5)
	for q in foes(e, r):
		mag.strike(q, S("arcane", dmg), 1, (e - a).normalized() * .25, true)


# ------------------------------------------------------------ boom, tak
func _drum(_f: Vector3, _a: Vector3) -> void:
	if copy or not kit.is_empty():
		return
	own.states["drum"] = INF
	kit = _kit(.43, true)
	kit["run"] = 0
	kit["last"] = -9.0
	kit["next"] = "R"
	var K := kit
	_snd("pop", -4, .8)
	if not ghost:
		_toast("Left mouse: the skin. Right mouse: the rim. R: another sound", Color("ffe0b0"))
	var t := 0.0
	while is_instance_valid(own) and not own.dead and (own.has_state("drum") or ghost and t < 1.0):
		await frame()
		if not is_instance_valid(own):
			break
		if not ghost and not own.drumming() and not peek.has("H"):      # (or somebody else is, and you are watching how)
			break
		if own.kin.idle_hands() or own.has_state("wolf") or own.steed.on():
			break
		var dt := mine()
		t += dt
		for s in ["R", "L"]:
			K.at[s] += dt
			var a: float = K.at[s]
			var lift := smoothstep(.03, .13, a) * (.80 - .38 * smoothstep(.13, .40, a))
			_swing(K, s, lift, K.rim[s])
		own.beat["nod"] = .13 * exp(-K.bump * 11.0)
		_carry_kit(K, dt)
	_drop_kit(K)
	kit = {}
	if is_instance_valid(own):
		own.states.erase("drum")


## you, and one mouse button
func tap(rim: bool) -> void:
	var now := Time.get_ticks_msec()
	var both: bool = now - struck_[0 if rim else 1] < 70
	struck_[1 if rim else 0] = now
	if voice == 2:
		rung = clampi(rung + (1 if rim else -1), 0, SCALE.size() - 1)
	var s := {"id": "Abeat%d%d%d%d" % [int(rim), voice, rung if voice == 2 else 0, int(both)], "leg": "k_beat", "name": "", "el": "wind", "el2": "", "form": "", "tw": [], "mana": 0, "cd": 0, "dmg": 1, "rar": 3, "desc": "", "rec": [], "seed": 0, "pot": false, "size": 1.0,
		"rim": rim, "voice": voice, "rung": rung, "both": both}
	G.net.cast(s, own.hand(), own.aim, 0)
	_beat(s)


func next_voice() -> void:
	voice = (voice + 1) % VOICE.size()
	_toast(VOICE[voice][0], Color("ffe0b0"))
	Sfx.ui("click", -8)


func _beat(s: Dictionary) -> void:
	if kit.is_empty():
		if not ghost and not peek.has("H"):
			return
		_drum(Vector3.ZERO, Vector3.ZERO)
	var K := kit
	var kind := "gold" if s.both else "blue" if s.rim else "red"
	var hand: String = K.next
	K.next = "L" if hand == "R" else "R"
	for q in (["R", "L"] if s.both else [hand]):
		K.at[q] = 0.0
		K.rim[q] = s.rim and not s.both
	var V: Array = VOICE[s.voice]
	_tone_(V[2] if s.rim else V[1], float(V[3]) + (3.0 if s.both else 0.0), pow(2.0, SCALE[s.rung] / 12.0) if s.voice == 2 else 1.0)
	_knock(K, kind, s.both)
	K.run = int(K.run) + 1 if own.t - K.last < 1.1 else 1      # as long as you keep going, it gets merrier
	K.last = own.t
	var C := _chest()
	var p: Vector3 = C.origin + C.basis * (_skin(K)[0] as Vector3)
	var warm := clampf(K.run / 40.0, 0.0, 1.0)
	var side: Vector3 = C.basis.x.normalized() * (1.0 if hand == "L" else -1.0)
	_float_off(kind, p + side * .16 * own.size, side * randf_range(1.5, 2.3) + Vector3(0, randf_range(2.0, 2.9) + warm, 0) + own.facing() * .5, (.15 + .05 * warm) * own.size * (1.5 if s.both else 1.0), 1.0 + .4 * warm)
	if K.run % 10 == 0:
		_float_off("gold", p, -side * 1.4 + Vector3(0, 3.4, 0), .24 * own.size, 1.4)
		G.fx.burst(p + Vector3(0, .3, 0), "light", 12, 4, .14, .7, -1, GOLD_)
	if K.run % 50 == 0:
		for i in 10:
			var a := i * TAU / 10
			_float_off(["red", "blue", "gold"][i % 3], p, Vector3(cos(a) * 3.2, 3.2, sin(a) * 3.2), .20 * own.size, 1.4)
	if not ghost and not G.net.client and not s.rim:      # it gets into the legs of anything small and peaceful
		for c in G.creatures:
			if (c.team == 2 or c.kind in G.NPC) and not c.dead and not c.air and not c.boss and c.global_position.distance_to(pp()) < 12.0:
				c.vel.y = 2.6
				c.air = true


# ------------------------------------------------------------ the ones you play from a sheet
## how high a hand is at t, if this is what it has to play. [when, what, which hand]
func _lift(score: Array, s: String, t: float) -> float:
	var was := -9.0
	var next := 99.0
	for q in score:
		if q[2] == s or q[2] == "B":
			if q[0] <= t:
				was = q[0]
			else:
				next = q[0]
				break
	return minf(smoothstep(.02, .20, t - was) * (.75 if next > 90.0 else 1.0), smoothstep(.0, .11, next - t))


func _rim_next(score: Array, s: String, t: float) -> bool:
	var r := false
	for q in score:
		if q[2] == s or q[2] == "B":
			r = q[1] == "ka"
			if q[0] > t - .10:
				break
	return r


## the drum stands before you, you play it, and every beat does something. True if you got to the end
func _perform(score: Array, sc: float, pitch: Callable, hit: Callable) -> bool:
	if copy:
		return false
	var K := _kit(sc)
	var end: float = score[-1][0] + .42
	var t := 0.0
	var i := 0
	_snd("whoosh", -6, .8)
	own.beat["face"] = own.yaw + PI
	while t < end:
		await frame()
		if not is_instance_valid(own) or own.dead:
			break
		var dt := mine()
		t += dt
		if not ghost:
			_back_off(1.2 + sc * .8, .4)
		for s in ["R", "L"]:
			_swing(K, s, _lift(score, s, t), _rim_next(score, s, t))
		while i < score.size() and t >= score[i][0]:
			var w: String = score[i][1]
			_tone_({"don": "taiko_don", "ka": "taiko_ka", "big": "taiko_big"}[w], 2.0 if w == "big" else 0.0, pitch.call(i))
			_knock(K, "blue" if w == "ka" else "red" if w == "don" else "gold", w == "big")
			_shake(.05 if w != "big" else .22, pp())
			hit.call(i, w)
			i += 1
		own.beat["nod"] = .16 * exp(-K.bump * 9.0)
		own.beat["face"] = own.yaw + PI
		_carry_kit(K, dt)
	_drop_kit(K)
	return i >= score.size()


## whoever is on your side and close enough to hear it
func _fans(r: float) -> Array:
	var o := [own]
	if not G.duel.on and not G.net.at_war():
		for c in [G.player] + G.net.pals.values().map(func(q): return q.node):
			if c != own and not c.dead and c.global_position.distance_to(pp()) < r:
				o.append(c)
	return o


## a ring over the ground and buttons flying off it, once around
func _round(r: float, cols: Array, kinds: Array, n: int, life := .6) -> void:
	var p = ground(pp()) + Vector3(0, .35, 0) if not own.air else own.mid()
	_hoop(p, Vector3.UP, .6, r, life, cols[1], 0.0, .10)
	_hoop(p, Vector3.UP, .4, r * .72, life * .9, cols[0], 0.0, .06)
	for i in n:
		var a := i * TAU / n + .3
		_float_off(kinds[i % kinds.size()], own.mid(), Vector3(cos(a), 0, sin(a)) * r * .9 + Vector3(0, 1.8, 0), .24 * own.size, .9)


## the beat stays in them for a while, and shows
func _pulse(c, st: String, cols: Array, kind: String) -> void:
	var k := int(c.get_meta("p_" + st, 0)) + 1
	c.set_meta("p_" + st, k)
	var l := []
	for i in 2:
		l.append(_button(kind, .01))
	var t := 0.0
	var b := 0.0
	while is_instance_valid(c) and not c.dead and c.get_meta("p_" + st) == k and (t < 1.0 or c.has_state(st)):
		await frame()
		if not is_instance_valid(c):
			break
		var dt := mine()
		t += dt
		b -= dt
		if b <= 0:
			b = .5
			if not c.hidden() and _show_up(c.global_position, 60.0):
				_hoop(c.global_position + Vector3(0, .10, 0), Vector3.UP, .25, 1.15 * c.size, .42, cols[1], 0.0, .20)
		for i in 2:
			var a: float = t * 2.4 + i * PI + (PI * .5 if kind == "blue" else 0.0)
			var up := absf(sin(t * TAU))
			l[i].visible = not c.hidden()
			l[i].global_position = c.global_position + Vector3(cos(a) * .62, .30 + .16 * up, sin(a) * .62) * c.size
			l[i].rotation = Vector3(0, -a + PI * .5, 0)
			l[i].scale = Vector3.ONE * .15 * c.size * minf(1.0, t / .15)
	for m in l:
		m.queue_free()


## a rhythm that everybody near you takes with them
func _march(score: Array, st: String, cols: Array, kinds: Array, secs: float, words: String, low: float) -> void:
	var over := func(i: int, w: String) -> void:
		if w == "big":
			_round(16.0, cols, kinds, 14, .7)
			_flash(cols[1], .12)
			for c in _fans(16.0):
				if c == own or c == G.player:
					c.states[st] = G.now + secs
				_pulse(c, st, cols, kinds[0])
				if c == G.player:
					G.ui.toast(words, cols[1])
		else:
			_hoop(ground(pp()) + Vector3(0, .3, 0), Vector3.UP, .5, 3.0 + i * .9, .4, cols[1], 0.0, .14)
	_perform(score, .95, func(_i): return low, over)


func _redbeat(_f: Vector3, _a: Vector3) -> void:
	_march([[.16, "don", "R"], [.38, "don", "L"], [.60, "don", "R"], [.78, "ka", "L"], [.93, "ka", "R"], [1.25, "big", "B"]], "redbeat", RED_, ["red"], 16.0, "Louder: you hit harder", .95)


func _bluebeat(_f: Vector3, _a: Vector3) -> void:
	_march([[.16, "don", "R"], [.46, "ka", "L"], [.61, "ka", "R"], [.76, "don", "L"], [1.06, "ka", "R"], [1.36, "big", "B"]], "bluebeat", BLUE_, ["blue"], 16.0, "Steady: you take less harm", .80)


## slowly, and nobody hurts any more
func _lullbeat(_f: Vector3, _a: Vector3) -> void:
	var score := [[.20, "don", "R"], [.62, "don", "L"], [1.04, "don", "R"], [1.46, "ka", "L"], [1.67, "ka", "R"], [1.88, "don", "L"], [2.40, "big", "B"]]
	var over := func(i: int, w: String) -> void:
		var last := w == "big"
		_round(12.0 if last else 5.0 + i * .6, LEAF_, ["gold", "red", "blue"], 12 if last else 4, .8)
		_tone_("koto", -4.0, pow(2.0, [0, 4, 7, 9, 7, 12, 16][i] / 12.0))
		for c in _fans(14.0):
			G.fx.burst(c.mid(), "nature", 16 if last else 6, 2.2, .16, .9, -1, LEAF_)
			if c == own or c == G.player:
				c.heal(G.max_hp() * (.20 if last else .08))
				if last:
					for s in ["burn", "venom", "bleed", "curse", "chill", "slow", "heavy", "sunder"]:
						c.st.erase(s)
		if not ghost:      # the sheep as well
			for c in crowd():
				if c.team == 1 and c.kind != "player" and not c.dead and c.global_position.distance_to(pp()) < 14.0:
					c.hp = minf(c.maxhp, c.hp + c.maxhp * (.20 if last else .08))
	_perform(score, .90, func(_i): return .72, over)


## everybody in time with you, and you take your time
func _halfbeat(_f: Vector3, _a: Vector3) -> void:
	var score := []
	for i in 7:
		score.append([.18 + .42 * i + .018 * i * i, "don" if i % 3 != 2 else "ka", "R" if i % 2 == 0 else "L"])
	score.append([.18 + .42 * 7 + .018 * 49 + .15, "big", "B"])
	var over := func(i: int, w: String) -> void:
		var last := w == "big"
		var r := 26.0 if last else 22.0
		_hoop(own.mid(), Vector3.UP, 1.0, r, 1.0 + .06 * i, DUSK_[1], 0.0, .10)
		_hoop(own.mid(), Vector3.UP, .6, r * .8, 1.1 + .06 * i, DUSK_[2], 0.0, .22)
		_mood(Color(.16, .14, .40), .35, .6)
		var n := 0
		for c in foes(own.mid(), r):
			n += 1
			if n <= 10:      # one on the head
				_float_off("blue", c.mid() + Vector3(0, c.rad + 1.5, 0), Vector3(0, -3.6, 0), .34, .55)
			mag.strike(c, S("arcane", 30 if last else 9), 1, Vector3.ZERO, true)
			if not ghost:
				c.put("slow", 7.0 if last else 2.2)
	_perform(score, 1.0, func(i): return .95 - .05 * i, over)


# ------------------------------------------------------------ once, but properly
## three beats to grow by, and then the one that counts
func _bigdon(_f: Vector3, _a: Vector3) -> void:
	if copy or not _keep_hold("bigdon"):
		return
	var H := hold
	var K := _kit(.9)
	var lv := 0
	var t := 0.0
	var next := .0
	var gap := .20
	var hand := "R"
	var lamps := []
	for i in 3:
		lamps.append(_button("red", .01))
	while is_instance_valid(own) and not own.dead and (_held(H) or t < .25):
		await frame()
		if not is_instance_valid(own):
			break
		var dt := mine()
		t += dt
		next -= dt
		if next <= 0 and t > .12:      # a roll on the skin, closer and closer together
			gap = maxf(.075, .21 - t * .055)
			next = gap
			K.at[hand] = 0.0
			hand = "L" if hand == "R" else "R"
			_tone_("taiko_don", -9.0 + minf(5.0, t * 2.0), .75 + .09 * minf(3.0, t))
			K.bump = .06
		var want := 0 if t < .75 else 1 if t < 1.55 else 2 if t < 2.4 else 3
		if want > lv:
			lv = want
			_tone_("taiko_ka", 2.0, .8 + .2 * lv)
			_tone_("taiko_big", -3.0, 1.1)
			_knock(K, "gold", true)
			_shake(.10 + .06 * lv, pp())
			G.fx.burst(K.d.global_position, "light", 14, 7, .22, .5, -1, GOLD_)
			if lv == 3:
				_full(own.mid(), GOLD_[1])
		K.sc = lerpf(K.sc, [.9, 1.3, 1.75, 2.3][lv], 1.0 - exp(-dt * 9.0))
		_back_off(1.5 + lv * 1.4, .4)
		for s in ["R", "L"]:
			K.at[s] += dt
			_swing(K, s, smoothstep(.0, gap, K.at[s]) * .34, false)
		own.beat["face"] = own.yaw + PI
		own.beat["nod"] = .05
		_carry_kit(K, dt)
		_mood(Color(.42, .14, .06), .16 * lv, .4)
		var top: Vector3 = K.d.global_position + Vector3(0, (.5 * K.sc + .28) * own.size, 0)
		var x: Vector3 = _chest().basis.x.normalized()
		for i in 3:      # how much of it is ready
			var m: Node3D = lamps[i]
			m.visible = K.n.visible
			m.global_position = top + x * (1 - i) * .36 * own.size + Vector3(0, .05 * absf(sin(t * 7.0 + i)) if i < lv else 0.0, 0)
			var to: Vector3 = G.player.cam.global_position - m.global_position
			m.rotation = Vector3(0, atan2(to.x, to.z), 0)
			m.scale = Vector3.ONE * own.size * (.27 if i < lv else .11) * minf(1.0, t / .15)
	if _held(H):
		hold = {}
	for m in lamps:
		m.queue_free()
	if not is_instance_valid(own) or own.dead:
		_drop_kit(K)
		return
	var u := 0.0      # both arms up, and down
	var done := false
	while u < .62 and is_instance_valid(own) and not own.dead:
		await frame()
		if not is_instance_valid(own):
			break
		u += mine()
		for s in ["R", "L"]:
			_swing(K, s, minf(1.0, .34 + u / .14) if u < .17 else maxf(0.0, 1.0 - (u - .17) / .06) if not done else smoothstep(.05, .34, u - .23) * .5, false)
		own.beat["nod"] = -.22 * smoothstep(0, .15, u) if u < .17 else .34 * exp(-(u - .2) * 6.0)
		own.beat["face"] = own.yaw + PI
		if not done and u >= .23:
			done = true
			_knock(K, "gold", true)
			_grand(K.d.global_position, own.facing(), lv)
		_carry_kit(K, mine())
	_drop_kit(K)


## what everybody within earshot gets
func _grand(at_: Vector3, d: Vector3, lv: int) -> void:
	var R: float = [9.0, 14.0, 20.0, 28.0][lv]
	var p := ground(at_ + d * 1.5) if not aloft(at_, 4.0) else at_
	_tone_("taiko_big", 5.0, [1.25, 1.05, .9, .74][lv])
	if lv > 0:
		_snd("boom_m" if lv < 3 else "boom_l", -2 + lv, .8)
	_shake(.25 + .25 * lv, p)
	_flash(Color(1, .93, .80), .10 + .08 * lv)
	if lv >= 2:
		_ink(at_, [[1, Color(1, .96, .88), Color(.78, .12, .08), .05], [2, Color(.72, .10, .07), Color(1, .95, .85), .05]])
		G.fx.ripple = .004 * lv
	for i in 3 + lv:      # red, white, red, white: like a target, and they are standing on it
		_later_ring(p + Vector3(0, .5, 0), R * (1.0 - .09 * i), .05 * i, .75 + .1 * lv, RED_[1] if i % 2 == 0 else Color(1.5, 1.4, 1.2))
	for i in 2 + lv:
		_hoop(at_ + d * (1.0 + i * 1.2), d, .6, 2.2 + 1.5 * lv + i, .4 + .05 * i, GOLD_[1] if i % 2 else RED_[1], 8.0 + 4.0 * lv, .14)
	for i in 8 + 7 * lv:
		var a := i * 2.39996
		_float_off(["red", "red", "blue", "gold"][i % 4], at_, Vector3(cos(a), randf_range(.15, .7), sin(a)) * R * randf_range(.8, 1.7), randf_range(.28, .5) * (1.0 + .25 * lv), randf_range(.8, 1.3))
	if not aloft(at_, 4.0):
		ter.crater(p, 2.0 + 1.3 * lv, .3 + .2 * lv, .1)
		for i in 8:
			var a := i * TAU / 8
			G.fx.dust(ground(p + Vector3(cos(a), 0, sin(a)) * R * .45), .8 + .2 * lv)
	wor.hurt(p + Vector3(0, 1, 0), R * .55, 90.0 + 170.0 * lv, "wind", d * (6.0 + 5.0 * lv) + Vector3(0, 4, 0))
	for c in foes(p + Vector3(0, 1, 0), R):
		var away: Vector3 = c.mid() - p
		var near := clampf(1.25 - away.length() / (R * 1.3), .35, 1.0)
		mag.strike(c, S("arcane", [80.0, 170.0, 290.0, 460.0][lv]), near, away.normalized() * (8.0 + 7.0 * lv) + Vector3(0, 4.0 + 2.5 * lv, 0))
		if not ghost and lv >= 2:
			c.put("stag", .5)


func _later_ring(p: Vector3, r: float, wait: float, life: float, c: Color) -> void:
	if wait > 0:
		await G.wait(wait)
	_hoop(p, Vector3.UP, .8, r, life, c, 0.0, .13)


# ------------------------------------------------------------ hands free
const TUNE := "d..dk.d.d.dkk.d."      # sixteen little steps, over and over
const TUNE2 := "d.kkd.kkddkkB..."


## it hangs over your shoulder and plays. Red ones and blue ones, for whoever is nearest
func _autobeat(_f: Vector3, _a: Vector3) -> void:
	if copy:
		return
	var me := int(own.get_meta("auto", 0)) + 1
	own.set_meta("auto", me)
	own.states["autobeat"] = G.now + 15.0
	var n := Node3D.new()
	add_child(n)
	n.global_position = own.mid() + Vector3(0, 1.3, 0)
	var dr: Node3D = G.model("taiko")
	n.add_child(dr)
	var st := []
	for i in 2:
		var b: Node3D = G.model("bachi")
		n.add_child(b)
		st.append(b)
	_snd("pop", 0, .7)
	var at_ := [9.0, 9.0]
	var rim := [false, false]
	var bump := 9.0
	var t := 0.0
	var step := 0
	var next := .35
	var who = null
	while is_instance_valid(own) and not own.dead and int(own.get_meta("auto")) == me and (t < 1.0 or own.has_state("autobeat")):
		await frame()
		if not is_instance_valid(own):
			break
		var dt := mine()
		t += dt; bump += dt; next -= dt
		if next <= 0:
			next += .135
			var bar := (step / 16) % 4
			var w: String = (TUNE if bar < 3 else TUNE2)[step % 16]
			step += 1
			if who == null or not is_instance_valid(who) or who.dead or who.mid().distance_to(own.mid()) > 32.0 or step % 8 == 0:
				who = _nearest(own.mid(), 30.0)
			if w != ".":
				var h := step % 2
				for q in ([0, 1] if w == "B" else [h]):
					at_[q] = 0.0
					rim[q] = w == "k"
				bump = 0.0
				_tone_({"d": "taiko_don", "k": "taiko_ka", "B": "taiko_big"}[w], -5.0, 1.12)
				var kind: String = {"d": "red", "k": "blue", "B": "gold"}[w]
				var face_: Vector3 = n.global_basis.z.normalized()
				var from: Vector3 = n.global_position + face_ * .35
				_hoop(from, face_, .05, .55, .2, HUE[kind][1], .1, .3)
				if who != null:
					var L: float = who.mid().distance_to(from)
					_pitch(kind, from, who, clampf(L / 30.0, .16, .9), .55 if w != "B" else 1.05, 38.0 if w != "B" else 130.0, 1.5 if w != "B" else 4.0, G.rv(1.0) * minf(2.0, L * .12) + Vector3(0, L * .06, 0))
				else:
					_float_off(kind, from, face_ * 1.2 + Vector3(G.to(.8), 1.8, G.to(.8)), .18, .8)
		var f: Vector3 = own.facing()
		var side := _right(f)
		var goal: Vector3 = own.mid() + (side * -.95 + Vector3(0, 1.05 + .07 * sin(t * 2.6), 0) - f * .25) * own.size
		n.global_position = n.global_position.lerp(goal, 1.0 - exp(-dt * 9.0))
		var look_: Vector3 = (who.mid() - n.global_position) if who != null and is_instance_valid(who) else f + Vector3(0, .35, 0)
		look_.y = clampf(look_.y, -look_.length() * .6, look_.length() * .6)
		var want := Basis.looking_at(-look_.normalized(), Vector3.UP).get_rotation_quaternion()
		n.quaternion = n.quaternion.slerp(want, 1.0 - exp(-dt * 8.0))
		n.visible = not (ghost and own.hidden())
		var left: float = own.states.get("autobeat", 0.0) - G.now
		var sc: float = .72 * own.size * smoothstep(0.0, .2, t) * (1.0 + .10 * exp(-bump * 15.0)) * (.9 + .1 * smoothstep(0.0, .5, left))
		dr.scale = Vector3(sc, sc, sc * (.85 - .12 * exp(-bump * 15.0)))
		for i in 2:
			at_[i] += dt
			var q := 1.0 if i == 1 else -1.0
			var lift := smoothstep(.02, .12, at_[i])
			var tip := Vector3(q * (.36 if rim[i] else .09), .04 + .16 * lift, .40 + .20 * lift)
			var grip := Vector3(q * .34, .20 + .10 * lift, .70)
			var y := (tip - grip).normalized()
			var x := y.cross(Vector3.BACK).normalized()
			st[i].transform = Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3.ONE * 1.35), grip)
	G.fx.puffs(n.global_position, .5, "light", 7, .5, Color("fff0d8"))
	n.queue_free()


func _nearest(p: Vector3, r: float):
	var best = null
	for c in foes(p, r):
		if c.kind != "player" and c.team == 2:
			continue
		if best == null or c.mid().distance_squared_to(p) < best.mid().distance_squared_to(p):
			best = c
	return best


# ------------------------------------------------------------ you started it
## the roll that does not end: faster, louder, and after a while everything is on fire
func _fever(_f: Vector3, _a: Vector3) -> void:
	if copy or not _keep_hold("fever"):
		return
	var H := hold
	var K := _kit(.62)
	var t := 0.0
	var next := .10
	var n := 0
	var hand := "R"
	var blaze: Node3D = null
	while is_instance_valid(own) and not own.dead and (_held(H) or t < .3):
		await frame()
		if not is_instance_valid(own):
			break
		var dt := mine()
		t += dt
		next -= dt
		var u := smoothstep(0.0, 2.6, t)
		var gap := lerpf(.15, .062, u)
		var hot := u >= .98
		while next <= 0:
			next = maxf(next + gap, -.2)
			n += 1
			hand = "L" if hand == "R" else "R"
			K.at[hand] = 0.0
			var ka := n % 8 in [3, 4, 7]
			K.rim[hand] = ka
			var kind := "gold" if hot and n % 5 == 0 else "blue" if ka else "red"
			_tone_("taiko_ka" if ka else "taiko_don", -4.0 + 3.0 * u, 1.0 + .10 * u)
			_knock(K, kind)
			var C := _chest()
			var o: Vector3 = C.origin + C.basis * Vector3(.18 if hand == "L" else -.18, .34, .55)
			var to: Vector3 = own.aim_pos()
			var c = _hot()
			if c != null and is_instance_valid(c) and c.mid().distance_to(to) < 6.0:
				to = c.mid()
			var d := to - o
			if d.length() > 60.0:
				to = o + d.normalized() * 60.0
				d = to - o
			var side := _right(d.normalized())
			_pitch(kind, o, to + G.rv(.4), clampf(d.length() / 42.0, .12, 1.3), .52 + .22 * u + (.24 if kind == "gold" else 0.0), 18.0 * (1.0 + minf(1.0, n * .012)), 1.7 + .6 * u, side * (1.0 if hand == "R" else -1.0) * minf(2.4, d.length() * .10) * randf_range(.3, 1.0) + Vector3(0, randf_range(.0, 1.2), 0))
			_shake(.03 + .05 * u, pp())
			if n % 25 == 0:
				G.fx.text(own.mid() + side * 1.3 * own.size + Vector3(0, .5, 0), "%d" % n, GOLD_[1], .9)
		if hot and blaze == null:
			_tone_("taiko_big", 2.0, 1.0)
			_flash(Color(1, .7, .3), .2)
			_round(7.0, GOLD_, ["gold"], 8, .5)
			blaze = Node3D.new()      # sparks, and light: you want to see who is drumming
			add_child(blaze)
			G.fx.stream(blaze, "fire", 34, .075, .8, 2.2, .45 * own.size, 0)
			var l := OmniLight3D.new()
			l.light_color = GOLD_[1]
			l.omni_range = 7
			blaze.add_child(l)
		if blaze != null and is_instance_valid(blaze):
			blaze.global_position = K.d.global_position
			blaze.get_child(1).light_energy = 1.4 + 1.2 * exp(-K.bump * 14.0)
			_mood(Color(.50, .20, .04), .45, .4)
		for s in ["R", "L"]:
			K.at[s] += dt
			_swing(K, s, smoothstep(.0, gap * 1.3, K.at[s]) * lerpf(.55, .38, u), K.rim[s])
		own.beat["face"] = own.yaw + PI
		own.beat["nod"] = .06 + .05 * sin(t * 24.0)
		_back_off(.8 + 1.2 * u, .4, .35)
		_carry_kit(K, dt)
	if _held(H):
		hold = {}
	if blaze != null and is_instance_valid(blaze):
		blaze.queue_free()
	if is_instance_valid(own) and not own.dead and n >= 16:      # and one to finish on
		var v := 0.0
		var done := false
		while v < .50 and is_instance_valid(own) and not own.dead:
			await frame()
			if not is_instance_valid(own):
				break
			v += mine()
			for s in ["R", "L"]:
				_swing(K, s, minf(1.0, .3 + v / .12) if v < .13 else maxf(0.0, 1.0 - (v - .13) / .06) if not done else smoothstep(.05, .3, v - .19) * .5, false)
			own.beat["face"] = own.yaw + PI
			if not done and v >= .19:
				done = true
				_grand(K.d.global_position, own.facing(), 0 if n < 45 else 1)
			_carry_kit(K, mine())
	_drop_kit(K)
