extends Node3D
## Two great things that meet head on do not go through each other: they stand there and push.
## Thin beams and small shots never get this far. Whoever has the lower number works out who gives way, and says so.
const LINE := .86        # how straight on it has to be. 1: exactly. Balls thrown from overhead come down at a slant, and may
var shots := {}          # player number -> what they have in the air: {o, f, d, R, pw, cols, ball, ms}
var bouts := []          # {a, b, u0, off, x, v, t, at, seen, n, core, ...}. x: 1 a has pushed it all the way to b, -1 the other way round
var over := {}           # player number -> [won it, against whom, when]
var push := {}           # player number -> how hard they are clicking, 0 to 1
var mash := 0.0
var down := false
var tell_t := 0.0
var last := ""          # how your latest one ended
var bot := 0.0           # for tests: clicks a second


func number(leg) -> int:
	return G.net.me if leg.own == G.player else int(leg.own.id)


func bout(id: int):
	for b in bouts:
		if b.a == id or b.b == id:
			return b
	return null


## are your own hands full of it?
func on_me() -> bool:
	return not bouts.is_empty() and bout(G.net.me) != null


## a beam or a ball says where it is, every frame. o: whose hands, f: the front of it, body: how big a ball is, 0 for a beam.
## The answer: {} go on; at, line: held up there, pushing that way; lost: it is gone; to: you won, that is where they stand
func meet(leg, o: Vector3, f: Vector3, d: Vector3, R: float, pw: float, cols: Array, body := 0.0) -> Dictionary:
	if leg.copy or not G.net.live:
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
	shots[id] = {"o": o, "f": f, "d": d, "R": R, "pw": pw, "cols": cols, "ball": body, "ms": now}
	var b = bout(id)
	if b == null:
		return {}
	var l: Vector3 = b.dir if b.a == id else -b.dir
	return {"at": b.at, "line": l, "d": (b.at - o).normalized()}


func _process(dt: float) -> void:
	if not G.net.live:
		if bouts.size() > 0 or shots.size() > 0:
			for b in bouts:
				b.n.queue_free()
			bouts.clear(); shots.clear(); over.clear(); push.clear()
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


## click, click, click
func _clicks(dt: float) -> void:
	if not on_me():
		mash = 0.0
		return
	var p: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and G.ui.open == "" and not G.ui.typing
	if p and not down or bot > 0 and randf() < bot * dt:
		mash = minf(1.0, mash + .17)
	down = p
	mash *= exp(-1.1 * dt)
	push[G.net.me] = mash
	G.player.zoom(4.0, .4, 1.2, .8)
	tell_t -= dt
	var b = bout(G.net.me)
	if tell_t <= 0 and b.a != G.net.me:
		tell_t = .1
		G.net.tell_to(b.a, "clash", [2, mash])


## do these two run straight into each other?
func _look(a: int, b: int) -> void:
	if bout(a) != null or bout(b) != null or over.has(a) or over.has(b):
		return
	var A: Dictionary = shots[a]
	var B: Dictionary = shots[b]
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


func _begin(a: int, b: int, u: float, off: Vector3) -> void:
	for id in [a, b]:
		var had = bout(id)
		if had != null:
			_done(had, 0)
		over.erase(id)
		push[id] = 0.0
	var q := {"a": a, "b": b, "u0": u, "off": off, "x": 0.0, "go": 0.0, "v": 0.0, "t": 0.0, "fx": 0.0, "say": 0.0, "at": Vector3.INF, "dir": Vector3.FORWARD, "seen": Time.get_ticks_msec(), "lean": G.to(1)}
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
		down = true
		leg._flash(Color.WHITE, .3)
		G.ui.toast("Push back! Click as fast as you can", Color("fff0b0"))


func _col(id: int) -> Color:
	return shots[id].cols[1] if shots.has(id) else Color("a8d8ff")


func _place(b: Dictionary) -> void:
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
	var pa: float = shots[b.a].pw * (1.0 + push.get(b.a, 0.0))
	var pb: float = shots[b.b].pw * (1.0 + push.get(b.b, 0.0))
	b.lean = clampf(b.lean + G.to(1) * dt * 5.0, -1, 1) * exp(-.3 * dt)
	var pull = (pa - pb) / (pa + pb) * 2.0 * (.7 + b.t * .22) + b.lean * .22
	b.v = (b.v + pull * dt) * exp(-1.5 * dt)
	b.x += b.v * dt
	if absf(b.x) >= 1.0:
		_finish(b, b.a if b.x > 0 else b.b)
		return
	if b.t > 12.0:
		_finish(b, 0)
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
	b.go = lerpf(b.go, b.x, 1.0 - exp(-dt * 14)) if b.a != G.net.me else b.x
	if b.a != G.net.me:
		b.t += dt
	_place(b)
	var leg = G.magic.legs
	var n: Node3D = b.n
	n.global_position = b.at
	leg._face(n, b.at, b.dir, 1.0)
	var ra: float = shots[b.a].R if shots.has(b.a) else 1.0
	var rb: float = shots[b.b].R if shots.has(b.b) else 1.0
	var s: float = (1.1 + minf(ra, 3.0) * .55 + minf(rb, 3.0) * .55) * (.8 + minf(b.t, 6.0) * .10) * minf(1.0, b.t * 6.0 + .2)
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
	if a[0] == 2:
		if a.size() == 2 and (a[1] is float or a[1] is int):
			push[by_] = clampf(float(a[1]), 0.0, 1.0)
		return
	if a.size() < 4 or not a[1] is int or not a[2] is int or a[1] != by_ or not G.rules.ff:
		return
	var b = null
	for q in bouts:
		if q.a == a[1] and q.b == a[2]:
			b = q
	match a[0]:
		0:
			if a.size() == 5 and a[4] is Vector3 and a[4].is_finite() and G.net.who(-a[2]) != null:
				_begin(a[1], a[2], clampf(float(a[3]), .1, .9), a[4].limit_length(20.0))
		1:
			if b != null:
				b.x = clampf(float(a[3]), -1, 1)
				b.seen = Time.get_ticks_msec()
		3:
			if b != null:
				_done(b, int(a[3]))
