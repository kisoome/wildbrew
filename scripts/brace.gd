extends Node3D
## Somebody with four arms stands under something enormous, and does not let it through.
## It goes like any other clash: whoever clicks faster. Whose thing it is pushes too, and your own pushes by itself.
## The one with the lower number counts, and tells the others.
const BIG := 2.2         # nothing smaller than this is worth both pairs of hands
const LONG := 18.0
const BEAT := 1.25       # and that long is how it is dealt with, once it gives way
var clash
var holds := {}          # whose thing -> {id, by, at0, at, way, R, cols, pw, x, go, t, state, ...}. x: 1 it has given way, -1 you have
var was := {}            # whose thing -> [where its front was, when]
var no := {}             # whose thing -> not again before
var bot_n := 0.0


func body(i: int):
	if i == G.net.me:
		return G.player
	return G.net.pals[i].node if G.net.pals.has(i) else null


## the one you are in, as long as there is still pushing to do
func mine():
	for h in holds.values():
		if h.state == 0 and (h.id == G.net.me or h.by == G.net.me):
			return h
	return null


func judge(h: Dictionary) -> int:
	return mini(h.id, h.by)


## something big says where its front is and which way it goes, every frame.
## {} go on; at, line: stopped there; lost and burst: it is over, and this is where
func met(leg, f: Vector3, d: Vector3, R: float, pw: float, cols: Array) -> Dictionary:
	if leg.copy or leg.actor != null and leg.actor.get("fake") == true or R < BIG:
		return {}
	var id: int = clash.number(leg)
	var now := Time.get_ticks_msec()
	var h = holds.get(id)
	if h != null:
		h.ms = now
		if h.state < 2:
			return {"at": h.at, "line": h.way, "d": h.way, "held": true, "shake": h.shake}
		holds.erase(id)
		no[id] = now + 3000
		return {"lost": true, "burst": true, "way": h.way}
	var v := 30.0
	if was.has(id) and now - was[id][1] < 300:
		v = clampf(f.distance_to(was[id][0]) / maxf(.004, (now - was[id][1]) * .001), 0, 170)
	was[id] = [f, now]
	if now < no.get(id, 0):
		return {}
	for by in [G.net.me] + G.net.pals.keys():
		if G.net.live and mini(id, by) != G.net.me:
			continue
		var c = body(by)
		if c == null or c.dead or not c.has_state("brawn") or not c.has_state("arms"):
			continue
		var m: Vector3 = c.mid()
		var u := (m - f).dot(d)
		if u < (.5 if by == id else -R * .5):      # it has gone past them, or they have only just thrown it
			continue
		u = maxf(0.0, u)
		var s := f + d * u
		var g: float = G.terrain.surf(s).y + 2.0 * c.size
		if s.y < g and d.y < -.05:      # there has to be room for somebody to stand under it
			u = maxf(0.0, u - (g - s.y) / -d.y)
			s = f + d * u
		if s.distance_to(m) > 9.0 + R * .9 or u > maxf(4.0, v * .22):
			continue
		_begin(id, by, s, d, R, pw, cols)
		G.net.tell("clash", [10, id, by, s, d, R, pw])
		return met(leg, f, d, R, pw, cols)
	return {}


func _begin(id: int, by: int, at_: Vector3, way: Vector3, R: float, pw: float, cols: Array) -> void:
	var c = body(by)
	if c == null:
		return
	var h := {"id": id, "by": by, "at0": at_, "at": at_, "way": way, "R": R, "pw": pw, "cols": cols, "x": 0.0, "go": 0.0, "t": 0.0, "state": 0, "ms": Time.get_ticks_msec(), "seen": Time.get_ticks_msec(), "na": 0, "nb": 0, "say": 0.0, "fx": 0.0, "dig": .3, "k": 0.0, "shake": Vector3.ZERO, "dir": way}
	holds[id] = h
	clash.push[id] = 0
	clash.push[by] = 0
	bot_n = 0.0
	if c.more != null:
		c.more.h = h
	var leg = c.lg
	leg._shake(.9, at_)
	leg._flash(Color(1, .85, .6), .35)
	G.fx.dome(at_, 9.0 + R * .3, Color("ffb060"), .35)
	for i in 3:
		leg._hoop(at_, way, 1.0, 9.0 + i * 6 + R * .4, .5 + i * .12, Color("ffc070"), 0.0, .13)
	Sfx.at("boom_l", at_, 7, .6)
	Sfx.at("earth", at_, 6, .5)
	var g: Vector3 = G.terrain.surf(c.global_position)
	G.fx.ring(g, 16 + R * .3, "earth", .8, .14)
	G.fx.dust(g, 5.0)
	if judge(h) == G.net.me and c.global_position.y - g.y < 4.0:      # that much weight goes somewhere
		G.terrain.crater(g, 6.0, 1.6, .3)
	if G.net.me in [id, by]:
		clash.mash = 0.0
		clash.side = -1
		G.ui.toast("Push back! Left, right, left, right, as fast as you can" if by == G.net.me else "Somebody is holding it up. Push! Left, right, left, right", Color("fff0b0"))


func step(dt: float) -> void:
	var now := Time.get_ticks_msec()
	for h in holds.values():
		h.t += dt
		var c = body(h.by)
		var j: bool = judge(h) == G.net.me
		if c == null or c.dead:
			if j and h.state == 0:
				_finish(h, false)
			elif h.state > 0 or now - h.seen > 2500:
				_drop(h)
			continue
		if c.more != null:
			c.more.h = h
		if now - h.ms > 900:      # whatever it was, it is not there any more
			_drop(h)
			continue
		if h.state == 0:
			if j:
				_judge(h, dt)
			elif now - h.seen > 2500:
				_done(h, false)
				continue
		if h.state == 1:
			h.k += dt
			if h.k > BEAT:
				_burst(h)
		_draw(h, c, dt)


func _judge(h: Dictionary, dt: float) -> void:
	var na: int = clash.push.get(h.by, 0)
	var nb: int = clash.push.get(h.id, 0)
	if h.id == h.by:      # your own: it has weight, and no opinion
		bot_n += dt * 4.6 * clampf(h.pw, .7, 1.4)
		nb = int(bot_n)
	h.x += ((na - h.na) - (nb - h.nb)) * clash.STEP * (1.0 + h.t * .22)
	if na == h.na and nb == h.nb:
		h.x -= .05 * dt
	h.na = na
	h.nb = nb
	if absf(h.x) >= 1.0 or h.t > LONG:
		_finish(h, h.x > 0)
		return
	h.say -= dt
	if h.say <= 0:
		h.say = .066
		G.net.tell("clash", [11, h.id, h.by, h.x])


func _finish(h: Dictionary, won: bool) -> void:
	G.net.tell("clash", [12, h.id, h.by, won])
	_done(h, won)


func _done(h: Dictionary, won: bool) -> void:
	var c = body(h.by)
	if G.net.me in [h.id, h.by]:
		clash.rest_ = Time.get_ticks_msec() + clash.REST
		clash.last = "won" if won == (h.by == G.net.me) else "lost"
	if won and c != null:
		h.state = 1
		h.k = 0.0
		c.lg._pummel(h)
		return
	_drop(h)
	no[h.id] = Time.get_ticks_msec() + 4000
	if c == null:
		return
	for k in ["brawn", "arms"]:
		c.states.erase(k)
	if c.more != null:
		c.more.shatter()
	c.lg._flash(Color(1, .5, .3), .3)
	c.lg._shake(.8, h.at)
	if c == G.player and not c.dead:
		var side: Vector3 = h.way.cross(G.rv()).normalized()
		c.shoved((side * Vector3(1, .2, 1) + h.way * .4).normalized() * 26 + Vector3(0, 6, 0))


func _drop(h: Dictionary) -> void:
	holds.erase(h.id)
	var c = body(h.by)
	if c != null and c.more != null:
		c.more.h = null


## the last one went right through
func _burst(h: Dictionary) -> void:
	h.state = 2
	var c = body(h.by)
	if c == null:
		return
	if c.more != null:
		c.more.h = null
	c.states.erase("brawn")
	var leg = c.lg
	leg._ink(h.at, [[1, Color(1, .97, .9), Color(.20, .05, .02), .07], [2, Color(.16, .04, .02), Color(1, .62, .25), .07]])
	leg._shake(1.0, h.at)
	G.fx.ripple = maxf(G.fx.ripple, .01)
	Sfx.at("boom_l", h.at, 9, .7)
	Sfx.at("burst", h.at, 7, .7)
	for i in 4:
		leg._hoop(h.at - h.way * i * 1.5, h.way, 1.0, 14.0 + i * 8 + h.R, .6 + i * .12, Color("ffd090"), 0.0, .12)
	G.fx.streaks(h.at, "fire", 34, 60, 1.0, .5, -h.way)


func _draw(h: Dictionary, c, dt: float) -> void:
	h.go = lerpf(h.go, clampf(h.x, -1, 1), 1.0 - exp(-dt * 12))
	var down := clampf(-h.way.y, 0, 1)
	h.at = h.at0 - h.way * h.go * (7.0 if h.go > 0 else lerpf(9.0, 2.6, down))
	h.shake = G.rv(.05 + .0035 * h.R) * (1.0 if h.state == 0 else 2.6)
	var leg = c.lg
	Sfx.hum("brace%d" % h.id, "beam", 2.0, .32 + .12 * minf(h.t / 6.0, 1.0) + .02 * sin(h.t * 31), h.at)
	Sfx.hum("bracer%d" % h.id, "charge", 0.0, .55 + .5 * minf(h.t / 8.0, 1.0), h.at)
	h.fx -= dt
	h.dig -= dt
	if h.fx > 0:
		return
	h.fx = .10
	leg._shake(.20 + minf(.26, h.t * .03), h.at)
	leg._hoop(h.at, h.way, .8, 5.0 + h.R * .22, .32, Color("ffc070") if randf() < .6 else h.cols[1], 0.0, .10)
	G.fx.light(h.at, Color("ffb060"), 26 + h.R, 8, .15)
	if c.more != null:
		var p: Vector3 = c.more.palms[randi() % 3]
		G.fx.bolt(p, h.at + h.way.cross(G.rv()).normalized() * randf_range(1.0, 2.0 + h.R * .15), "fire", .06, .12, 2, .3)
	var g: Vector3 = G.terrain.surf(c.global_position)
	if c.global_position.y - g.y > 5.0:
		return
	G.fx.dust(g + leg._disc(3.0), 1.8)
	var q: Vector3 = G.terrain.surf(g + leg._disc(9.0 + minf(h.t, 8.0)))
	G.world.scatter("p_stone0", q + Vector3(0, .3, 0), 2, 3, Vector3(0, 13, 0), .8, Color("a8a090"))
	if h.dig <= 0 and judge(h) == G.net.me and h.state == 0:      # everything near you pays for it. Everything else does not
		h.dig = .38
		G.terrain.crater(G.terrain.surf(g + leg._disc(8.0 + minf(h.t, 8.0) * .8)), randf_range(1.8, 3.4), randf_range(.5, 1.0), .15)
		G.world.hurt(q, 3.0, 90, "earth")
		if h.go < -.15:
			G.terrain.crater(g, 3.6, .30, .1)


func heard(by_: int, a: Array) -> void:
	for i in [1, 2]:
		if a.size() < 4 or not a[i] is int:
			return
	if by_ != mini(a[1], a[2]):
		return
	var h = holds.get(a[1])
	match a[0]:
		10:
			if h == null and a.size() == 7 and a[3] is Vector3 and a[4] is Vector3 and a[3].is_finite() and a[4].is_finite() and body(a[2]) != null and a[3].distance_to(body(a[2]).mid()) < 80.0:
				_begin(a[1], a[2], a[3], a[4].normalized(), clampf(float(a[5]), BIG, 90.0), clampf(float(a[6]), .1, 3.0), [Color(1.6, 1.5, 1.3), Color("ffd0a0")])
		11:
			if h != null and h.state == 0:
				h.x = clampf(float(a[3]), -1, 1)
				h.seen = Time.get_ticks_msec()
		12:
			if h != null and h.state == 0:
				_done(h, bool(a[3]))
