extends "res://scripts/creature.gd"
## A shadow clone. It has your face, your clothes and the hotbar you had when it appeared, a small part of your health, and one idea of its own at a time.
## The host moves it, as with every creature; what it casts is real on the computer of whoever made it, and a picture everywhere else.
## Most of the time it has no body of its own at all, only a place in a crowd that the graphics card draws (guise.gd), and a turn to think (horde.gd).
const RUNS := ["spiral", "sparrow"]
const HOLDS := {"greatball": 1.1, "windstar": 2.2}
const THROWS := ["bolt", "barrage", "wave", "bomb", "fangs", "serpent", "rain", "nova"]
var body
var bag := []            # [spell, how much it feels like it]
var busy := {}           # the spell in its hands
var mag
var legs
var help = null          # whose ball of wind it is helping with
var help_i := 0
var help_go := false
var help_r := .4         # how big the ball is by now
var flies := false       # it can, and it is the kind that does
var golden := false
var winged := false      # it knows how to fly, whether it likes to or not
var cloud := false
var up_ := false
var cast_cd := 3.0
var punch := 0
var stick := 0.0         # how long it has been after somebody
var gaze := 0.0          # what it is looking at while there is nothing to do
var gaze_t := 0.0
var coming := false      # on its way to you
var H                    # all of us
var guise                # how we look
var wear                 # and on an ordinary day
var slot := 0
var whole := false       # it has a real body just now
var seen := true
var told_ := {}          # when each of the others last heard of it, and what
var seat := 0            # where in the crowd round you
var off := Vector3.ZERO
var help_o := Vector3.INF      # where they were a moment ago
var help_ball := Vector3.INF   # the ball, once it is let go
var fling := Vector3.ZERO
var fling_t := 0.0
var mark_ = null         # whom it has a place in the ring round
var ring := 0
var face := INF          # where it would like to look
var act := ""            # a punch, or whatever its arms are doing
var act_t := -9.0
# what the graphics card was told last
var seen_ := 0.0
var put_v := Vector3.ZERO
var la := Vector3.ZERO
var lb := Vector3.ZERO
var lt := -9.0
var lT := .1
var ly := 0.0
var lz := 0.0
var ca := -1
var pa := randf()
var ra := 0.0
var cb := 0
var pb := 0.0
var rb := 0.0
var tb := -9.0
var hurt := -9.0
var ice := 0.0
var py := 0.0
var pt := 0.0


func setup(k: String, scale_ := 1.0, tint := Color(1, 1, 1, 0), _lvl := 1) -> void:
	kind = k
	d = K[k].duplicate()
	mk = [scale_, tint]
	sc = d.s * scale_
	rad = d.rad
	hgt = d.h
	phase = randf() * TAU
	hold = Node3D.new()
	add_child(hold)
	mdl = Node3D.new()
	hold.add_child(mdl)
	pop = 1.0
	maxhp = 18.0
	var P = _who()
	if P:
		maxhp = (G.max_hp() if P == G.player else P.maxhp_) * .20
	hp = maxhp
	H = G.main.horde
	patience = 4.0
	set_process(false)
	if P:
		hgt = d.h * P.size
	for s in (prop[0] if prop.size() > 0 else []):
		_like(s)
	if P and P.kin.race() in [2, 10]:      # wings of their own
		flies = true
	_decide()
	la = global_position
	lb = la
	G.creatures.append(self)
	G.net.born(self)
	H.join(self, P)


## some of those who can fly would rather not. Told by the phase, so every computer thinks the same of it
func _decide() -> void:
	winged = winged or flies
	flies = winged and fposmod(phase * 7.31, 1.0) < .62


func _who():
	return G.net.pals[own_].node if G.net.pals.has(own_) else G.player


## cheap little things first, the stories of the hidden leaves before that, and those two before anything
func _like(s: Dictionary) -> void:
	var id: String = s.leg
	if id in ["fly", "golden", "ridecloud"]:
		flies = true
		golden = golden or id == "golden"
		cloud = cloud or id == "ridecloud"
	elif id == "":
		if s.form in THROWS:
			bag.append([s, 14.0 / maxf(8.0, s.mana)])
	elif id in RUNS:
		bag.append([s, 9.0])
	elif HOLDS.has(id):
		bag.append([s, 1.6 if id == "greatball" else .25])


func b(_n: String, _x := 0.0, _y := 0.0, _z := 0.0) -> void:
	pass


func _looks(_dt: float) -> void:
	pass


func settle_in() -> void:
	pass


func _ache(n: float) -> float:
	return super(n) if not dead else 0.0


func guise_size() -> float:
	return H.head(own_).get("size", 1.0)


func _by_me() -> Array:      # (everyone has a place of their own)
	return []


func _anim(dt: float, _sp: float) -> void:
	if not whole:
		return
	if help != null:
		_assist(dt)
	_spell(dt)
	if whole:
		drive_(dt)
		if fling != Vector3.ZERO:
			body.mdl.rotation.x = fling_t * 11.0


func drive_(dt: float) -> void:
	var L: Dictionary = H.head(own_)
	var P = L.P
	body.ns = L.get("size", 1.0)
	var gnd: float = floor_(global_position)
	up_ = global_position.y > gnd + 1.1
	var hi: bool = flies and up_ and P != null and L.can
	if hi:
		if cloud and not golden and P.steed.on():
			body.states["ride_cloud"] = G.now + .5
		else:
			body.states["fly"] = G.now + .3
			if golden and L.gold:
				body.states["golden"] = G.now + .3
	body.hp = 100.0
	body.st = st if st.size() > 0 else {}
	if tgt != null and is_instance_valid(tgt) and not tgt.dead:
		body.aim = tgt.mid()
		body.na = body.aim
	elif busy.is_empty():
		body.aim = global_position + Vector3(sin(rotation.y), .1, cos(rotation.y)) * 20.0
	body.drive(dt, global_position, vel, rotation.y, up_)


# ------------------------------------------------------------ one of very many
## its turn. Quick when nothing special is going on, the long way round (creature.gd) when it is burning, falling or being thrown about
func tick(now: float) -> void:
	var dt := now - seen_
	seen_ = now
	if dead or dt <= 0:
		return
	dt = minf(dt, .25)
	if flash > .5:
		hurt = now
	flash = 0.0
	if G.net.client:
		_puppet(dt)
		if not whole:
			_visible(visible and not (alt and alt.visible))
			show_(now)
		return
	if _rough():
		super._process(minf(dt, .1) / maxf(G.ts, .001))
		if dead or whole:
			return
		put_v = vel
		_visible(not (alt and alt.visible))
		show_(now)
		return
	t += dt
	if life > 0:
		life -= dt
		if life <= 0:
			die(0, "light")
			return
	want = Vector3.ZERO
	face = INF
	_ai(dt, 1.0, 0.0, false)
	if dead or whole:
		return
	var p := global_position
	var hv := Vector3(vel.x, 0, vel.z).lerp(want, 1.0 - exp(-dt * 8.0))
	var vy := 0.0
	var fly: float = d.fly
	var np := p
	if hv.length_squared() < .01:
		hv = Vector3.ZERO
	else:
		np += hv * dt
	if fly > 0:
		var g: float = G.terrain.walk(np.x, np.z, np.y)
		vy = (g + fly * sc + sin(t * 2 + phase) * .25 - p.y) * 3.0
		np.y = maxf(g, p.y + vy * minf(dt, .3))
	else:
		var steep := .35
		if hv != Vector3.ZERO:
			np = G.world.push_out(np, rad)
			np = G.terrain.stop(p, np, 1.4 + rad)
			if G.world.in_lava(np):
				global_position = np
				vel = Vector3(hv.x, 12.0, hv.z)
				air = true
				damage(45, "fire", Vector3.ZERO, "", true)
				return
			steep += hv.length() * dt * 1.2
		if G.terrain.slabs.live.size() > 0:
			np += G.terrain.slabs.drift(np) * Vector3(1, 0, 1) * dt
		var g: float = floor_(np)
		if deck_v != Vector3.ZERO:
			np += deck_v * dt
		var wat: float = G.terrain.pond(np.x, np.z, np.y)
		if g < wat - .4:
			g = wat - .4
		if np.y - g > steep:      # nothing under its feet
			air = true
		else:
			np.y = g
	np.x = clampf(np.x, -G.EDGE, G.EDGE)
	np.z = clampf(np.z, -G.EDGE, G.EDGE + 4096.0)
	vel = Vector3(hv.x, vy, hv.z)
	put_v = vel
	var y := rotation.y
	var y1 := y
	if face != INF:
		y1 = lerp_angle(y, face, 1.0 - exp(-dt * 8.0))
	elif want.x * want.x + want.z * want.z > .04:
		y1 = lerp_angle(y, atan2(want.x, want.z), 1.0 - exp(-dt * 8.0))
	if np != p:
		global_position = np
	if absf(y1 - y) > .002:
		rotation.y = y1
	show_(now)


func _rough() -> bool:
	if air or venom > 0 or vel != put_v or alt != null and alt.visible:
		return true
	if st.size() > 0:
		for k in st.keys():
			if st[k] <= G.now:
				st.erase(k)
		if st.size() > 0:
			return true
	return G.fields.size() > 0 and G.magic.force(global_position + Vector3(0, .5, 0), own_ != 0 and own_ != G.net.me, true) != Vector3.ZERO


func _visible(on: bool) -> void:
	if on != seen:
		seen = on
		if not on:
			guise.hide_(slot)


## tell the graphics card what it is up to until its next turn, if that is any different from what it thinks already
func show_(now: float) -> void:
	if not seen or guise.clip.is_empty():
		return
	var C: Dictionary = guise.clip
	var sp := Vector2(vel.x, vel.z).length()
	var up: bool = d.get("fly", 0.0) > 0 or G.net.client and air and flies
	var c: int
	var r: float
	var s: float = H.head(own_).get("size", 1.0)
	if act_t > now:
		c = C[act]
		r = guise.pace[act]
	elif up:
		c = C.fly if sp > 8.0 else C.hover
		r = 1.0 if sp > 8.0 else .48
	elif air:
		c = C.air
		r = guise.pace.air
	elif sp > .5:
		c = C.walk if sp < 6.0 else C.charge if tgt != null else C.run
		r = (3.0 + sp * 1.55 / s) / TAU
	else:
		c = C.guard if tgt != null else C.idle
		r = guise.pace.guard if tgt != null else guise.pace.idle
	var fr := 1.0 if has("frozen") or has("gold") else 0.0
	if fr > 0:
		r = 0.0
	var y := rotation.y
	var T := clampf(H.round_ * 1.1, .016, .25)
	var on := Vector3(vel.x, 0, vel.z)      # and where it will be by then
	if sp > .3:
		on.y = clampf((global_position.y - py) / maxf(now - pt, .008), -sp * 2.0, sp * 2.0) if not air else vel.y
	elif air or up:
		on.y = vel.y
	py = global_position.y; pt = now
	var to_ := global_position + on * T if on.length_squared() > .09 else global_position
	if c == ca and to_ == global_position and lb == to_ and y == lz and fr == ice and absf(r - ra) < .01 and now - hurt > .3 and now - tb < 60.0:
		return
	var gone := now - lt
	var from := la.lerp(lb, clampf(gone / lT, 0, 1.4))
	var y0 := lerpf(ly, lz, clampf(gone / lT, 0, 1))
	if from.distance_squared_to(global_position) > 64.0:
		from = global_position
	y0 = y + angle_difference(y, y0)
	pa = pa + gone * ra
	pb = pb + gone * rb
	if c != ca:
		if ca >= 0:
			cb = ca; pb = pa; rb = ra
			tb = now
		if act_t > now:
			pa = 0.0
		ca = c
	if act_t <= now:
		pa = fposmod(pa, 1.0)
	ra = r
	ice = fr
	la = from; lb = to_; lt = now
	lT = T
	ly = y0; lz = y
	guise.write(slot, now, la, lb, lT, ly, lz, s, ice, ca, pa, ra, tb, cb, pb, rb, hurt)


# ------------------------------------------------------------ what to do with itself
func _pick() -> void:
	tgt = null
	var bd := 1e9
	var o := global_position
	for c in H.after(own_):      # whoever is after you, or after one of us. Not all of us on the same one, if there are more
		if not is_instance_valid(c) or c.dead:
			continue
		var l: float = c.global_position.distance_to(o)
		if l > 90.0:
			continue
		if c != mark_ and H.seats.has(c):
			l += H.seats[c][0].size() * .30
		if l < bd:
			bd = l
			tgt = c
	if tgt != mark_:
		if mark_ != null:
			H.free_seat(mark_, ring)
		mark_ = tgt
		if tgt != null:
			ring = H.take_seat(tgt)
	elif tgt != null and H.hole(tgt) < ring:      # somebody in front of it has gone
		H.free_seat(tgt, ring)
		ring = H.take_seat(tgt)


func enemy(c) -> bool:
	return super(c) or c == tgt and G.rules.ff


func _ai(dt: float, mv: float, fly: float, poly_: bool) -> void:
	if poly_:
		super(dt, mv, fly, poly_)
		return
	vel.y = maxf(vel.y, -12.0)      # they know how to land
	think -= dt; cd -= dt * mv; cast_cd -= dt
	if tgt != null and (not is_instance_valid(tgt) or tgt.dead):
		tgt = null
		think = 0.0
	if think <= 0:
		think = randf_range(.25, .5)
		_pick()
	if help != null:
		return
	var L: Dictionary = H.head(own_)
	if L.dead:
		if life < 0 or life > 1.0:
			life = randf_range(.1, 1.0)
		return
	d["fly"] = 0.0
	if flies and L.can and L.high > 1.2:
		d["fly"] = maxf(1.2, L.high + sin(t * 1.3 + phase) * .8) / sc
	if tgt != null:
		_fight(dt, flies and L.can)
		return
	if not busy.is_empty():
		return
	# keep company. They come to you and stop; where they stop they stay, so that you can walk up to one of them
	var v: Vector3 = L.v
	var gap: Vector3 = L.at - global_position
	gap.y = 0
	var l := gap.length()
	if l > 260.0:
		global_position = G.terrain.surf(L.at + off)
		return
	var room := off.length()
	var to := gap + off      # its own place
	var left := to.length()
	if coming:
		if left < .6 and (L.sp < 4.0 or gap.dot(v) < 0.0):
			coming = false
	elif l > (5.0 if seat == 0 and L.sp < 1.0 else 7.5 + room) or d.fly > 0 and left > 2.5:
		coming = true
	if coming:
		var top := 120.0 if d.fly > 0 else 14.5
		want = to / maxf(left, .01) * minf(minf(top, 3.0 + left * 1.5 + L.sp * .6), left / maxf(dt, .016) + L.sp)
	elif l < 9.0 + room:      # those beside you look at you, mostly; the rest have the whole world to look at
		var a := atan2(gap.x, gap.z)
		var by_you := seat < 5 or l < 3.0
		if not by_you:
			if t > gaze_t:
				gaze_t = t + randf_range(3.0, 12.0)
				gaze = L.look + randf_range(-.7, .7) if randf() < .5 else randf() * TAU
			a = gaze
		if absf(angle_difference(rotation.y, a)) > (.6 if by_you else .08):
			face = a
			if whole:
				rotation.y = lerp_angle(rotation.y, a, 1.0 - exp(-dt * 4.0))


func _fight(dt: float, can: bool) -> void:
	var to: Vector3 = tgt.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	if flies:
		var q: Vector3 = tgt.global_position
		if can or q.y - G.terrain.walk(q.x, q.z, q.y) > 3.0:
			d["fly"] = maxf(0.0, q.y - G.terrain.walk(global_position.x, global_position.z, global_position.y) - .2) / sc
	if not busy.is_empty():
		var q: Dictionary = busy
		if q.run and q.t > q.secs:
			want = flat.normalized() * 15.5
		return
	face = atan2(flat.x, flat.z)
	# a place in the ring round it; there is more than one ring when there are more of us
	var reach: float = 1.25 + tgt.rad
	var k := ring
	var row := 0
	var r := reach
	var fit := maxi(5, int(TAU * r / .85))
	while k >= fit:
		k -= fit
		row += 1
		r += .95
		fit = int(TAU * r / .85)
	var a: float = TAU * k / fit + row * .5 + H.clock * .16
	var there: Vector3 = flat + Vector3(cos(a), 0, sin(a)) * r
	var left := there.length()
	if left > 3.0:
		want = there / left * (11.5 if d.fly == 0 else maxf(14.0, minf(90.0, left * 2.0)))
		face = INF
	elif left > .25:
		want = there / left * minf(9.0, left * 5.0)
	if cast_cd <= 0:
		cast_cd = randf_range(3.5, 8.0)
		if bag.size() > 0 and randf() < .24 and dist < 26.0 and (whole or H.hands_free()):      # mostly it would rather use its fists
			H.embody(self)
			_choose_spell(dist)
			return
	if row < 2 and dist < r + .5 and absf(to.y) < 2.4 and cd <= 0:
		cd = randf_range(.55, 1.1)
		punch += 1
		var n := "hit%d" % (punch % 3)
		if G.net.live and H.show_n < 4:      # (a few of them are enough to see)
			G.net.act(self, "move", [n, tgt.mid(), 0])
		move(n, tgt.mid(), 0)
		H.hit(self, tgt, power(), flat.normalized() * 6.0 + Vector3(0, 2.0, 0))


func _choose_spell(dist: float) -> void:
	var sum := 0.0
	var l := []
	for i in bag.size():
		var run: bool = bag[i][0].leg in RUNS
		if run and (dist < 4.0 or dist > 22.0):
			continue
		sum += bag[i][1]
		l.append([i, sum])
	var x := randf() * sum
	for q in l:
		if x <= q[1]:
			var sd := randi() % 1000000
			G.net.act(self, "move", ["cast%d" % q[0], tgt.mid(), sd])
			move("cast%d" % q[0], tgt.mid(), sd)
			return


func move(n: String, p: Vector3, sd: int) -> void:
	if n.begins_with("hit"):
		var to := p - global_position
		rotation.y = atan2(to.x, to.z)
		var P = H.head(own_).P
		var edge: bool = P != null and P.held_n in [1, 2, 7, 5, 6]
		if whole:
			body.aim = p
			if edge:
				body.melee_t = .42
			else:
				body.cast_k = ["jabR", "jabL", "kick"][int(n.substr(3))]
				body.cast_n = .30
				body.cast_t = .30
		else:
			act = "slash" if edge else n
			act_t = H.clock + (.42 if edge else .30)
			ca = -1 if ca < 0 else ca
			if guise.clip.has(act) and ca == guise.clip[act]:      # the same again
				pa = 0.0
				lt = H.clock
		H.show_n += 1
		if H.show_n < 4:
			Sfx.at("slash" if edge else "hit", mid(), -10 if edge else -8, 1.15)
			G.fx.burst(p, "light", 5, 5, .2, .3)
	elif n.begins_with("cast"):
		var i := int(n.substr(4))
		if i >= 0 and i < bag.size():
			H.embody(self)
			_cast(bag[i][0], p, sd)


# ------------------------------------------------------------ and what it knows
func _engine() -> void:
	if legs != null:
		return
	if body.eng.is_empty():
		mag = load("res://scripts/magic.gd").new()
		legs = load("res://scripts/gear.gd").new()
		for z in [mag, legs]:
			z.ghost = body.id != G.net.me
			z.actor = body
			z.mag = mag
			z.legs = legs
			z.still_t = G.net.still_t
			z.still_w = G.net.still_w
			if "copy" in z:
				z.copy = true
			G.main.add_child(z)
		mag.frail = .4
		body.eng = [mag, legs]
	mag = body.eng[0]
	legs = body.eng[1]
	legs.hold = {}
	body.mg = mag
	body.lg = legs


func _cast(s: Dictionary, p: Vector3, sd: int) -> void:
	_engine()
	mag.rng.seed = sd
	legs.rng.seed = sd
	body.aim = p
	body.na = p
	var run: bool = s.leg in RUNS
	busy = {"s": s, "t": 0.0, "secs": .85 if run else HOLDS.get(s.leg, 0.0), "run": run}
	body.gesture(s)
	mag.cast(s, body.hand(), p)


func _spell(dt: float) -> void:
	if busy.is_empty():
		return
	busy.t += dt
	if busy.run and not up_:      # on the way there it runs like you do
		body.cast_t = maxf(body.cast_t, .1)
	var over: bool = busy.t > (7.0 if busy.run else busy.secs) or busy.run and tgt == null and busy.t > 1.2
	if legs.hold.has("id"):
		legs.hold["seen"] = Time.get_ticks_msec()
		if over:
			legs._release()
	elif busy.t > busy.secs + .5:
		busy = {}


# ------------------------------------------------------------ lending a hand
## who: whoever is holding the ball. i: 0 on their right, across the ball from them, 1 behind it
func assist(who, i: int) -> void:
	H.embody(self)
	help = who
	help_i = i
	help_go = false
	help_o = Vector3.INF
	help_ball = Vector3.INF
	tgt = null


func _assist(dt: float) -> void:
	if fling != Vector3.ZERO:
		_flung(dt)
		return
	if not is_instance_valid(help) or help.dead:
		help = null
		return
	var f: Vector3 = Vector3(sin(help.mdl.rotation.y), 0, cos(help.mdl.rotation.y))
	var s := Vector3(f.z, 0, -f.x)      # their left
	var S: float = help.size
	var o: Vector3 = help.global_position
	var at: Vector3
	var look := f
	if help_ball != Vector3.INF:      # the last push: all of them lean into it
		var d = (help_ball - help.mid()).normalized()
		var x := Vector3(-d.z, 0, d.x).normalized()
		at = help_ball + (x if help_i == 0 else -x) * (.55 * help_r + .30) * S - d * (.35 + .35 * help_r) * S - Vector3(0, .85 * S, 0)
		look = d * Vector3(1, 0, 1)
		body.cast_k = "thrust"
	elif not help_go:      # hands round it from the other side
		at = o + (f * .10 - s * 1.42 if help_i == 0 else f * .78 - s * .98) * S      # on the side of the right hand, across the ball from them
		look = (o - s * .86 * S - at) * Vector3(1, 0, 1)
		body.cast_k = "swirl"
	else:
		at = o - (s * (.92 + 1.75 * help_r) if help_i == 0 else s * (.45 + .85 * help_r) + f * (.42 + .92 * help_r)) * S      # one beyond it with the left arm on it, one behind it with both
		body.cast_k = "carryL" if help_i == 0 else "shareB"
	at.y = maxf(at.y, G.terrain.foot(at))
	body.cast_n = .56
	body.cast_t = .3
	# wherever they go, it goes: what is caught up on is only the way from here to its place beside them
	if help_o != Vector3.INF:
		global_position += o - help_o
	help_o = o
	var gap := global_position.distance_to(at)
	global_position = global_position.lerp(at, 1.0 - exp(-dt * (9.0 if gap > 1.5 else 26.0)))
	vel = help.vel if help_go else (at - global_position) * 4.0
	air = help.air
	rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), minf(1, dt * 14))
	body.aim = global_position + look * 10
	p0 = global_position
	np = global_position
	v0 = vel
	nv = vel


## it has gone off, and they go with it, head over heels, until there is nothing left of them but smoke
func thrown(d: Vector3) -> void:
	if dead:
		return
	if not whole:
		puff()
		return
	fling = d * randf_range(15.0, 19.0) + Vector3(0, randf_range(3.0, 5.5), 0) + d.cross(Vector3.UP) * (3.0 if help_i == 0 else -3.0)
	fling_t = 0.0


func _flung(dt: float) -> void:
	fling_t += dt
	fling.y -= 12.0 * dt
	global_position += fling * dt
	var g: float = G.terrain.foot(global_position + Vector3(0, 1, 0))
	global_position.y = maxf(global_position.y, g)
	vel = fling
	air = true
	p0 = global_position; np = global_position; v0 = vel; nv = vel
	body.cast_k = "raise"
	body.cast_n = .56
	body.cast_t = .3
	if fling_t > .52 + .10 * help_i:
		puff()


## off you go
func puff() -> void:
	if not dead and not G.net.client:
		by = -1
		die(0, "")
	elif not dead:
		G.net.tell_to(1, "fade", [nid])


func _own(dt: float, _mv: float, _stuck: bool) -> bool:
	if help == null:
		return false
	_anim(dt, 0.0)
	return true


func die(_n: float, _el: String) -> void:
	if dead:
		return
	dead = true
	G.net.tell_die(self, 0.0, "")
	G.creatures.erase(self)
	smoke(mid(), guise_size())
	if whole:
		if legs != null:
			legs.hold = {}
		var b = body
		body = null
		whole = false
		b.visible = false
		b.dead = legs != null      # what it threw is still in the air, and has to know whose it was
		var g = guise
		if legs != null:
			b.create_tween().tween_callback(func(): g.give(b)).set_delay(9.0)
		else:
			g.give(b)
	H.part(self)
	queue_free()


func _exit_tree() -> void:
	super()
	if not dead and H != null and is_instance_valid(H):      # swept away, not killed
		dead = true
		if whole and is_instance_valid(body) and is_instance_valid(guise):
			guise.give(body)
			body = null
			whole = false
		H.part(self)


## the sound of somebody who was never there
static func smoke(p: Vector3, s := 1.0) -> void:
	if G.main.horde.many():
		G.main.horde.poof(p, .95 * s)
		Sfx.at("pop", p, -3, randf_range(.7, .95))
		return
	G.fx.puffs(p, .95 * s, "", 11, .75, Color(.96, .96, .98), .6, -1.0)
	G.fx.puffs(p - Vector3(0, .55, 0) * s, 1.0 * s, "", 8, .55, Color(.86, .87, .92), .3, -1.0)
	Sfx.at("pop", p, -1, .75)
	Sfx.at("whoosh", p, -12, 1.5)
