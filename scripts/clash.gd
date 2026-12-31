extends Node3D
## Two great things that meet head on do not go through each other: they stand there and push.
## Thin beams and small shots never get this far. Whoever has the lower number works out who gives way, and says so.
const LINE := .86        # how straight on it has to be. 1: exactly. Balls thrown from overhead come down at a slant, and may
var shots := {}          # player number -> what they have in the air: {o, f, d, R, pw, cols, ball, ms}
var bouts := []          # {a, b, u0, off, x, v, t, at, seen, n, core, ...}. x: 1 a has pushed it all the way to b, -1 the other way round
var over := {}           # player number -> [won it, against whom, when]
var push := {}           # player number -> how many clicks they have put into it so far
var mash := 0.0           # yours, in clicks a second, for the picture of the mouse
var side := -1           # the button that counts next: 0 left, 1 right, -1 either
var cam_k := 0.0         # how far the camera has gone over to it
var cam_at := Vector3.ZERO
var cam_dir := Vector3.FORWARD
var cam_side := 1.0
var wide := 0.0          # further back, for something enormous
var key_n: Control
var key_p := 0.0
var tell_t := 0.0
const REST := 1200       # milliseconds after one before anybody in it casts or strikes again: everyone is still clicking
var rest_ := 0           # when yours is over
var last := ""          # how your latest one ended
var bot := 0.0           # for tests: clicks a second
var bot_n := 0.0
var brace              # and what somebody with four arms can do about something enormous (brace.gd)


const STEP := .034        # how far one click moves it. There is no fastest: each one counts, whoever does more of them wins
const LONG := 16.0        # by then whoever is ahead has won


func _ready() -> void:
	brace = load("res://scripts/brace.gd").new()
	brace.clash = self
	add_child(brace)


## the one you are in, of either kind
func mine():
	var h = brace.mine()
	return h if h != null else (bout(G.net.me) if G.net.live else null)


func number(leg) -> int:
	return G.net.me if leg.own == G.player else int(leg.own.id)


func bout(id: int):
	for b in bouts:
		if b.a == id or b.b == id:
			return b
	return null


## are your own hands full of it?
func on_me() -> bool:
	return brace.mine() != null or not bouts.is_empty() and bout(G.net.me) != null


## or have you only just stopped clicking?
func busy() -> bool:
	return Time.get_ticks_msec() < rest_ or on_me()


## a beam or a ball says where it is, every frame. o: whose hands, f: the front of it, body: how big a ball is, 0 for a beam.
## The answer: {} go on; at, line: held up there, pushing that way; lost: it is gone; to: you won, that is where they stand
func meet(leg, o: Vector3, f: Vector3, d: Vector3, R: float, pw: float, cols: Array, body := 0.0, hand := false) -> Dictionary:
	if leg.copy:
		return {}
	if body >= brace.BIG:
		var h: Dictionary = brace.met(leg, f, d, body, pw, cols)
		if not h.is_empty():
			return h
	if not G.net.live:
		return {}
	var id := number(leg)
	var now := Time.get_ticks_msec()
	if over.has(id):
		var q: Array = over[id]
		if not q[0]:
			over.erase(id)
			shots.erase(id)
			return {"lost": true}
		var c = G.net.who(-q[1])
		if now - q[2] < 700 and c != null:
			return {"to": c.mid(), "d": (c.mid() - o).normalized()}
		return {}
	shots[id] = {"o": o, "f": f, "d": d, "R": R, "pw": pw, "cols": cols, "ball": body, "ms": now, "hand": hand}
	var b = bout(id)
	if b == null:
		return {}
	var l: Vector3 = b.dir if b.a == id else -b.dir
	return {"at": b.at, "line": l, "d": (b.at - o).normalized()}


func _process(dt: float) -> void:
	_lens(dt)
	if not G.net.live:
		if bouts.size() > 0 or shots.size() > 0:
			for b in bouts:
				b.n.queue_free()
			bouts.clear(); shots.clear(); over.clear(); push.clear()
		_clicks(minf(dt, .05))
		if not G.main.stopped():
			brace.step(minf(dt, .05))
		return
	if G.main.stopped():
		for q in shots.values():
			q.ms = Time.get_ticks_msec()
		return
	dt = minf(dt, .05)
	var now := Time.get_ticks_msec()
	for id in over.keys():
		if now - over[id][2] > 1500:
			over.erase(id)
	for id in shots.keys():
		if now - shots[id].ms > 450 and bout(id) == null:
			shots.erase(id)
	_clicks(dt)
	brace.step(dt)
	if shots.size() > 1 and G.rules.ff:
		var me: int = G.net.me
		for id in shots.keys():
			if id > me and shots.has(me):
				_look(me, id)
	for b in bouts.duplicate():
		if b.a == G.net.me:
			_judge(b, dt)
		elif now - b.seen > 2500:      # whoever was counting has gone
			_done(b, 0)
	for b in bouts:
		_draw(b, dt)


## click, click, click. Every press is heard as it comes in, however many of them fall into one frame
func _input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or not on_me():
		return
	var i: int = {MOUSE_BUTTON_LEFT: 0, MOUSE_BUTTON_RIGHT: 1}.get(e.button_index, -1)
	if i < 0 or side == 1 - i or not G.ui.walks() or G.ui.open != "":      # the same one twice is worth nothing
		return
	side = 1 - i
	_beat()


func _clicks(dt: float) -> void:
	if not on_me():
		mash = 0.0
		return
	if bot > 0:
		bot_n += bot * dt
		while bot_n >= 1.0:
			bot_n -= 1.0
			side = 1 - maxi(side, 0)
			_beat()
	mash *= exp(-1.6 * dt)
	tell_t -= dt
	var b = mine()
	var to: int = b.a if b.has("a") else brace.judge(b)
	if tell_t <= 0 and to != G.net.me:
		tell_t = .066
		G.net.tell_to(to, "clash", [2, push.get(G.net.me, 0)])


func _beat() -> void:
	push[G.net.me] = push.get(G.net.me, 0) + 1
	mash += 1.6
	key_p = 1.0
	Sfx.ui("click", -16, minf(2.2, .8 + mash * .05))


## your camera, for once: it goes far enough to one side to have the place where they meet in the middle, and you beside it
func _lens(dt: float) -> void:
	var b = mine()
	if b != null:
		wide = lerpf(wide, minf(16.0, float(b.get("R", 0.0)) * .45), minf(1.0, dt * 3.0))
	if b != null and b.at != Vector3.INF:
		var me: Vector3 = G.player.mid()
		var to: Vector3 = b.at - me
		if cam_k < .01:
			cam_at = b.at
			var r: Vector3 = G.player.cam.global_basis.x
			cam_dir = to.normalized()
			cam_side = 1.0 if (G.player.cam.global_position - me).dot(r) >= -.2 else -1.0
		cam_at = cam_at.lerp(b.at, minf(1.0, dt * 6.0))
		cam_dir = cam_dir.lerp(to.normalized(), minf(1.0, dt * 5.0)).normalized() if to.length() > .5 else cam_dir
		cam_k = minf(1.0, cam_k + dt * 1.9)
	else:
		cam_k = maxf(0.0, cam_k - dt * 1.7)
	if key_n == null and b != null:
		key_n = Control.new()
		key_n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_n.draw.connect(_mouse)
		G.ui.root.add_child(key_n)
	if key_n:
		key_n.visible = b != null
		if b != null:
			key_p = maxf(0.0, key_p - dt * 7.0)
			var vs: Vector2 = G.ui.root.size
			key_n.position = Vector2(vs.x * .5, vs.y - 190)
			key_n.queue_redraw()


## a mouse, and which half of it is next
func _mouse() -> void:
	var on := 0 if side == 0 or side < 0 and int(Time.get_ticks_msec() / 160) % 2 == 0 else 1
	var ink := Color("1c1030")
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var l := PackedVector2Array([Vector2(s * 2, -30), Vector2(s * 2, -3), Vector2(s * 22, -3)])
		for k in 9:
			var a := k / 8.0 * PI * .5
			l.append(Vector2(s * (2 + 20 * cos(a)), -8 - 22 * sin(a)) if k > 0 else Vector2(s * 22, -8))
		var lit := i == on
		key_n.draw_colored_polygon(l, Color("ffd23a").lerp(Color.WHITE, key_p) if lit else Color(.86, .82, .95, .55))
		l.append(l[0])
		key_n.draw_polyline(l, ink, 3.0, true)
	var w := PackedVector2Array([Vector2(-22, 1), Vector2(22, 1)])
	for k in 13:
		var a := k / 12.0 * PI
		w.append(Vector2(22 * cos(a), 10 + 20 * sin(a)))
	key_n.draw_colored_polygon(w, Color(.86, .82, .95, .55))
	w.append(w[0])
	key_n.draw_polyline(w, ink, 3.0, true)
	var c: float = 1.0 - exp(-mash / 9.0)      # and how hard you are pushing
	key_n.draw_rect(Rect2(-60, 42, 120, 8), Color(.1, .06, .2, .7))
	key_n.draw_rect(Rect2(-58, 44, 116 * c, 4), Color("8ad8ff").lerp(Color("ff8a3a"), c))


## where the camera stands while that goes on
func lens() -> Transform3D:
	var me: Vector3 = G.player.mid()
	var flat := Vector3(cam_dir.x, 0, cam_dir.z)
	flat = flat.normalized() if flat.length() > .1 else G.player.facing()
	var L := clampf(me.distance_to(cam_at) + wide * 2.2, 1.0, 60.0)
	var s := Vector3(-flat.z, 0, flat.x) * cam_side
	var p := me - flat * (2.6 + .20 * L) + s * (2.6 + .30 * L) + Vector3(0, 1.0 + .10 * L, 0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(me, p, 1))
	if hit:
		p = me.lerp(hit.position, .88)
	p.y = maxf(p.y, G.terrain.surf(p).y + .7)
	return Transform3D(Basis.looking_at((cam_at - p).normalized(), Vector3.UP), p)


## do these two run straight into each other?
func _look(a: int, b: int) -> void:
	if bout(a) != null or bout(b) != null or over.has(a) or over.has(b):
		return
	var A: Dictionary = shots[a]
	var B: Dictionary = shots[b]
	if A.hand or B.hand:      # two of those in two hands, running at each other
		if A.hand and B.hand and faced(A, B):
			var fix: Vector3 = (A.f + B.f) * .5
			_begin(a, b, .5, Vector3.ZERO, fix)
			G.net.tell("clash", [0, a, b, .5, Vector3.ZERO, fix])
		return
	if A.d.dot(B.d) > (-LINE if A.ball + B.ball <= 0 else -.66) or A.o.distance_to(B.o) < 5.0:
		return
	var a0: Vector3 = A.o if A.ball <= 0 else A.f - A.d * A.ball
	var b0: Vector3 = B.o if B.ball <= 0 else B.f - B.d * B.ball
	var q := Geometry3D.get_closest_points_between_segments(a0, A.f + A.d * .8, b0, B.f + B.d * .8)
	if q[0].distance_to(q[1]) > (minf(A.R, 5.0) + minf(B.R, 5.0)) * 1.1 + .7:
		return
	var ab: Vector3 = B.o - A.o
	var l := ab.length()
	var u: float = clampf(((A.f - A.o).dot(ab) / l + (B.f - A.o).dot(ab) / l) * .5 / l, .2, .8)
	var off: Vector3 = (A.f + B.f) * .5 if A.ball > 0 or B.ball > 0 else (q[0] + q[1]) * .5
	off = (off - A.o - ab * u).slide(ab / l).limit_length(20.0)
	_begin(a, b, u, off)
	G.net.tell("clash", [0, a, b, u, off])


func faced(A: Dictionary, B: Dictionary) -> bool:
	var ab: Vector3 = B.o - A.o
	return ab.length() < 7.5 and A.d.dot(ab.normalized()) > .35 and B.d.dot(-ab.normalized()) > .35


## is that wizard about to meet your hand with theirs?
func parry(c, leg) -> bool:
	if c.kind != "player" or not G.net.live or not G.rules.ff:
		return false
	var i := absi(G.net.name_of(c))
	var me := number(leg)
	return shots.has(i) and shots.has(me) and shots[i].hand and not over.has(i) and Time.get_ticks_msec() - shots[i].ms < 300 and faced(shots[me], shots[i])


## whoever it was
func against(leg):
	var q = over.get(number(leg))
	return G.net.who(-q[1]) if q != null else null


func _begin(a: int, b: int, u: float, off: Vector3, fix = null) -> void:
	for id in [a, b]:
		var had = bout(id)
		if had != null:
			_done(had, 0)
		over.erase(id)
		push[id] = 0
	var q := {"a": a, "b": b, "u0": u, "off": off, "x": 0.0, "go": 0.0, "na": 0, "nb": 0, "t": 0.0, "fx": 0.0, "say": 0.0, "at": Vector3.INF, "dir": Vector3.FORWARD, "seen": Time.get_ticks_msec(), "fix": fix}
	if fix != null and shots.has(a) and shots.has(b):
		q["way"] = ((shots[b].o - shots[a].o) * Vector3(1, .4, 1)).normalized()
	elif fix != null:
		q["way"] = Vector3.FORWARD
	var n := Node3D.new()
	add_child(n)
	q["n"] = n
	var leg = G.magic.legs
	q["core"] = leg._ball(leg._plain(Color(2.0, 2.0, 2.0)), Vector3.ZERO, n)
	var c := [_col(a), _col(b)]
	q["halo"] = [leg._glow(c[0], 1.7, 1.8, n), leg._glow(c[1], 1.7, 1.8, n)]
	bouts.append(q)
	_place(q)
	n.global_position = q.at
	G.fx.dome(q.at, 9, Color.WHITE, .3)
	for i in 2:
		leg._hoop(q.at, q.dir, 1.0, 10.0 + i * 5, .45, c[i], 0.0, .14)
	Sfx.at("boom_l", q.at, 5, 1.15)
	Sfx.at("ray", q.at, 3, .6)
	leg._shake(.6, q.at)
	if G.net.me in [a, b]:
		mash = 0.0
		bot_n = 0.0
		side = -1
		leg._flash(Color.WHITE, .3)
		G.ui.toast("Push back! Left, right, left, right, as fast as you can", Color("fff0b0"))


func _col(id: int) -> Color:
	return shots[id].cols[1] if shots.has(id) else Color("a8d8ff")


func _place(b: Dictionary) -> void:
	if b.fix != null:
		b.dir = b.way
		b.at = b.fix + b.way * b.go * 2.2
		return
	if not shots.has(b.a) or not shots.has(b.b):
		if b.at == Vector3.INF:
			var p = G.net.who(-b.a)
			var q = G.net.who(-b.b)
			b.at = p.mid().lerp(q.mid(), b.u0) if p != null and q != null else G.player.mid()
		return
	var o: Vector3 = shots[b.a].o
	var ab: Vector3 = shots[b.b].o - o
	b.dir = ab.normalized()
	var u: float = b.u0 + b.go * ((1.0 - b.u0) if b.go > 0 else b.u0)
	b.at = o + ab * u + b.off * (1.0 - absf(b.go))


## who is giving way
func _judge(b: Dictionary, dt: float) -> void:
	var now := Time.get_ticks_msec()
	var here := [shots.has(b.a) and now - shots[b.a].ms < 600, shots.has(b.b) and now - shots[b.b].ms < 600]
	if not here[0] or not here[1]:      # somebody let go
		_finish(b, b.a if here[0] else (b.b if here[1] else 0))
		return
	b.t += dt
	# who clicks faster pushes it away faster. Nothing else has a say, except when neither does anything: then it is the bigger spell
	var na: int = push.get(b.a, 0)
	var nb: int = push.get(b.b, 0)
	b.x += ((na - b.na) - (nb - b.nb)) * STEP * (1.0 + b.t * .22)
	b.na = na
	b.nb = nb
	if na == nb:
		b.x += (shots[b.a].pw - shots[b.b].pw) / (shots[b.a].pw + shots[b.b].pw + .001) * .12 * dt
	if absf(b.x) >= 1.0:
		_finish(b, b.a if b.x > 0 else b.b)
		return
	if b.t > LONG:
		_finish(b, 0 if absf(b.x) < .004 else (b.a if b.x > 0 else b.b))
		return
	b.say -= dt
	if b.say <= 0:
		b.say = .066
		G.net.tell("clash", [1, b.a, b.b, b.x])


func _finish(b: Dictionary, w: int) -> void:
	G.net.tell("clash", [3, b.a, b.b, w])
	_done(b, w)


## w: who won, 0: nobody
func _done(b: Dictionary, w: int) -> void:
	bouts.erase(b)
	var now := Time.get_ticks_msec()
	for q in [[b.a, b.b], [b.b, b.a]]:
		over[q[0]] = [q[0] == w, q[1], now]
	if G.net.me in [b.a, b.b]:
		rest_ = now + REST
		last = "nobody" if w == 0 else ("won" if w == G.net.me else "lost")
	var leg = G.magic.legs
	var p: Vector3 = b.at
	var c := _col(w if w != 0 else b.a)
	b.n.queue_free()
	leg._flash(c.lerp(Color.WHITE, .5), .35)
	leg._shake(1.0, p)
	G.fx.dome(p, 16, c, .5)
	G.fx.streaks(p, "light", 26, 40, .8, .5)
	for i in 3:
		leg._hoop(p, b.dir, 1.0, 12.0 + i * 7, .5 + i * .12, c, 0.0, .13)
	Sfx.at("boom_l", p, 7, .75)
	if w == 0:      # neither would give way
		G.fx.boom(p, 9, "light", "fire")
		var v: Vector3 = G.player.mid() - p
		if G.net.me in [b.a, b.b]:
			G.player.shoved(v.normalized() * 24 + Vector3(0, 8, 0))
			if b.a == G.net.me and not leg.aloft(p, 9.0):
				G.terrain.crater(p, 9, 3.5)


func _draw(b: Dictionary, dt: float) -> void:
	b.go = lerpf(b.go, clampf(b.x, -1, 1), 1.0 - exp(-dt * 12))
	if b.a != G.net.me:
		b.t += dt
	_place(b)
	var leg = G.magic.legs
	var n: Node3D = b.n
	n.global_position = b.at
	leg._face(n, b.at, b.dir, 1.0)
	var ra: float = shots[b.a].R if shots.has(b.a) else 1.0
	var rb: float = shots[b.b].R if shots.has(b.b) else 1.0
	var s: float = (.42 if b.fix != null else 1.0) * (1.1 + minf(ra, 3.0) * .55 + minf(rb, 3.0) * .55) * (.8 + minf(b.t, 6.0) * .10) * minf(1.0, b.t * 6.0 + .2)
	s *= 1.0 + .07 * sin(b.t * 47.0) + .04 * sin(b.t * 83.0)
	b.core.scale = Vector3(s, s, s * .72)      # squeezed between the two of them
	for i in 2:
		b.halo[i].position = Vector3(0, 0, s * (.55 if i == 0 else -.55))
		b.halo[i].scale = Vector3.ONE * s * 2.6
	Sfx.hum("clash", "beam", 3.0, .5 + .25 * minf(b.t / 6.0, 1.0) + .03 * sin(b.t * 31), b.at)
	Sfx.hum("clash2", "charge", 0.0, .7 + .5 * minf(b.t / 8.0, 1.0), b.at)
	b.fx -= dt
	if b.fx > 0:
		return
	b.fx = .11
	var c := [_col(b.a), _col(b.b)]
	leg._shake(.16 + minf(.24, b.t * .03), b.at)
	leg._hoop(b.at, b.dir, s * .9, s * 3.4, .32, c[randi() % 2], 0.0, .10)
	G.fx.light(b.at, c[randi() % 2].lerp(Color.WHITE, .4), 34 + s * 5, 9, .16)
	var side: Vector3 = b.dir.cross(G.rv()).normalized()
	G.fx.streaks(b.at, "light", 6, 34, .5, .3, side)
	G.fx.bolt(b.at + side * s * .8, b.at + side * s * randf_range(2.0, 3.6) + G.rv(1.0), "storm", .07, .14, 2, .3)
	var g: Vector3 = G.terrain.surf(b.at)
	if b.at.y - g.y < s * 2.5 + 3.0:      # the ground under it does not enjoy this
		G.fx.dust(g, 2.2)
		G.world.scatter("p_stone0", g + Vector3(0, .3, 0), 2, 9, Vector3(0, 11, 0), .7, Color("a8a090"))
		if b.a == G.net.me and randf() < .4:
			G.terrain.crater(Vector3(b.at.x, g.y, b.at.z), 2.0 + s * .8, .45, .1)
			G.terrain.daub(g, 3.0 + s, 0, .7)
	for id in [b.a, b.b]:
		var w = G.net.who(-id)
		if w != null and randf() < .5:
			G.fx.dust(w.global_position, 1.0)


## what the others say about it
func heard(by_: int, a: Array) -> void:
	if a.is_empty() or not a[0] is int:
		return
	if a[0] >= 10:
		brace.heard(by_, a)
		return
	if a[0] == 2:
		if a.size() == 2 and (a[1] is float or a[1] is int):
			push[by_] = maxi(push.get(by_, 0), int(a[1]))
		return
	if a.size() < 4 or not a[1] is int or not a[2] is int or a[1] != by_ or not G.rules.ff:
		return
	var b = null
	for q in bouts:
		if q.a == a[1] and q.b == a[2]:
			b = q
	match a[0]:
		0:
			if a.size() >= 5 and a[4] is Vector3 and a[4].is_finite() and G.net.who(-a[2]) != null:
				var fix = a[5] if a.size() == 6 and a[5] is Vector3 and a[5].is_finite() and a[5].distance_to(G.net.who(-a[2]).mid()) < 30.0 else null
				_begin(a[1], a[2], clampf(float(a[3]), .1, .9), a[4].limit_length(20.0), fix)
		1:
			if b != null:
				b.x = clampf(float(a[3]), -1, 1)
				b.seen = Time.get_ticks_msec()
		3:
			if b != null:
				_done(b, int(a[3]))
