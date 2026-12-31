extends Node3D
## Everybody's shadows, however many. Each one thinks when it is its turn; in between, the graphics card carries it on along the way it was going.
## The few that stand right in front of you, and those with a spell in their hands, get a real body (extra.gd). See double.gd for what goes on in one.
const GUISE := preload("res://scripts/guise.gd")
const NEAR := 6            # real bodies for the nearest
const HANDS := 10          # and for as many as may cast at the same time
const FIRST := 16          # before the shared look is ready
const TIME := 2400         # microseconds of thinking in a frame
var guises := {}
var all := []
var real := []
var clock := 1.0
var cur := 0
var round_ := .02          # how long until everybody has had a turn
var heads := {}            # player -> what they are up to, this frame
var foes_ := {}            # player -> who is after them or theirs
var foe_t := 0.0
var sort_t := 0.0
var seats := {}            # who sits where: anything -> [taken, the lowest that may be free]
var hits := {}             # who was hit -> [how much, push, by whom, el]
var hit_t := 0.0
var show_n := 0            # sparks and noises this tenth of a second
var puff_n := 0
var puffs: MultiMeshInstance3D
var puff_i := 0
var puff_b := PackedFloat32Array()
var puff_d := false
var want_t := 0.0
var ahead_ := Vector3.FORWARD
var rich := 1.0
var slow_ := 16.6
const PUFFS := 1024


func _guise(own: int, P) -> Node3D:
	var l: Dictionary = P.my_look() if P else {}
	var k := "%d %d" % [own, hash(l)]
	if not guises.has(k):
		var g = GUISE.new()
		guises[k] = g
		add_child(g)
		g.begin(own if own != 0 else G.net.me, l.duplicate())
	return guises[k]


func join(c, P) -> void:
	c.guise = _guise(c.own_, P)
	c.wear = c.guise
	if c.golden and c.flies:
		c.guise.gild = true
	c.slot = c.guise.enter(c)
	c.seen_ = clock
	c.seat = take_seat(c.own_)
	var a: float = c.seat * 2.39996 + c.own_
	c.off = Vector3(cos(a), 0, sin(a)) * (1.9 + 1.05 * sqrt(float(c.seat)))
	all.append(c)
	if c.guise.ready_:
		c.show_(clock)
	elif c.guise.out < FIRST:
		embody(c)


## gold on, gold off: the same person, somewhere else in the wardrobe
func dress(c) -> void:
	var g = c.wear
	if c.golden and c.flies and g.gold_ != null and g.gold_.ready_ and (g.gold_.flat_ or DisplayServer.get_name() == "headless"):
		var L := head(c.own_)
		if L.get("gold", false) and L.get("can", false) and (c.d.get("fly", 0.0) > 0 or c.air):
			g = g.gold_
	if g == c.guise:
		return
	c.guise.leave(c.slot)
	c.guise = g
	c.slot = g.enter(c)
	c.ca = -1
	if c.whole or not c.seen:
		g.hide_(c.slot)
	else:
		c.show_(clock)


func part(c) -> void:
	var i := all.find(c)
	if i >= 0:
		all[i] = all[-1]
		all.pop_back()
	real.erase(c)
	free_seat(c.own_, c.seat)
	if c.mark_ != null:
		free_seat(c.mark_, c.ring)
		c.mark_ = null
	if c.guise != null and is_instance_valid(c.guise):
		c.guise.leave(c.slot)


func take_seat(k) -> int:
	if not seats.has(k):
		seats[k] = [{}, 0]
	var s: Array = seats[k]
	while s[0].has(s[1]):
		s[1] += 1
	s[0][s[1]] = true
	return s[1]


func free_seat(k, i: int) -> void:
	if seats.has(k):
		seats[k][0].erase(i)
		seats[k][1] = mini(seats[k][1], i)
		if seats[k][0].is_empty():
			seats.erase(k)


func hole(k) -> int:
	if not seats.has(k):
		return 0
	var s: Array = seats[k]
	while s[0].has(s[1]):
		s[1] += 1
	return s[1]


# ------------------------------------------------------------ real bodies
func embody(c) -> bool:
	if c.whole:
		return true
	var b = c.wear.body()
	var f := "golden" if c.guise.gilt else ""      # as it was a moment ago, without any fuss about it
	if b.form != f:
		b.form = f
		b.restyle()
	if f != "":
		b.states["golden"] = G.now + .3
	c.body = b
	c.whole = true
	c.set_process(true)
	real.append(c)
	b.it = c
	b.air = c.air
	b.size = c.guise_size()
	b.ns = b.size
	b.step_ph = c.pa * TAU
	b.yaw = c.rotation.y + PI
	b.mdl.rotation.y = c.rotation.y
	b.t = c.t
	b.calm_t = 0.0 if c.tgt != null else 60.0
	b.armed_t = b.t if c.tgt != null else -99.0
	b.stow = 0.0 if c.tgt != null or not b.WIELD.STOW.has(b.WIELD.KIND[b.held_n]) else 1.0
	for k in 4:
		c.drive_(.05)
	c.guise.hide_(c.slot)
	return true


func plain(c) -> void:
	if not c.whole:
		return
	real.erase(c)
	c.whole = false
	c.set_process(false)
	var b = c.body
	c.body = null
	c.pa = fposmod(b.step_ph / TAU, 1.0)
	c.mag = null
	c.legs = null
	c.wear.give(b)
	c.la = c.global_position
	c.lb = c.la
	c.seen_ = clock
	c.ca = -1
	c.show_(clock)


func hands_free() -> bool:
	var n := 0
	for c in real:
		if not c.busy.is_empty():
			n += 1
	return n < HANDS


## and how many real ones there is time for
func near_() -> int:
	return int(round(NEAR * (.25 + .75 * rich)))


func _who_is_near(eye: Vector3) -> void:
	var n := 0
	var idle := []
	for c in real:
		if c.help == null and c.busy.is_empty():
			n += 1
			idle.append([c.global_position.distance_to(eye), c])
	idle.sort_custom(func(a, b): return a[0] > b[0])
	for q in idle:
		if (q[0] > 12.0 or n > near_()) and q[1].wear.ready_:
			plain(q[1])
			n -= 1
	for k in guises:
		var g = guises[k]
		if not g.ready_:
			continue
		for q in g.near:
			if n >= near_() or q[0] > 8.0:
				break
			var c = g.who[q[1]]
			if c == null or c.whole or c.dead or not c.seen:
				continue
			var w = c.wear
			if w.bodies.is_empty() and w.out >= NEAR + HANDS:
				break
			var made: bool = w.bodies.is_empty()
			embody(c)
			n += 1
			if made:      # (a new one takes a moment: one at a time)
				return


# ------------------------------------------------------------ what everybody needs to know
func head(id: int) -> Dictionary:
	if heads.has(id):
		return heads[id]
	var P = G.net.pals[id].node if G.net.pals.has(id) else G.player
	var h := {"P": P, "dead": P == null or P.dead}
	if P:
		var o: Vector3 = P.global_position
		h.at = o
		h.v = P.vel * Vector3(1, 0, 1)
		h.sp = h.v.length()
		h.high = o.y - G.terrain.surf(o).y
		h.can = P.has_state("fly") or P.steed.on() and P.steed.flies()
		h.size = P.size
		h.look = P.mdl.rotation.y
		h.gold = P.has_state("golden")
	heads[id] = h
	return h


func after(id: int) -> Array:
	return foes_.get(id, [])


func _foes() -> void:
	foes_.clear()
	var ids := {}
	for c in all:
		ids[c.own_] = true
	for id in ids:
		var l := []
		var g = G.net.grudge(id)
		if g != null:
			l.append(g)
		foes_[id] = l
	for c in G.creatures:
		if c.team == 0 and not c.dead and c.tgt != null and is_instance_valid(c.tgt):
			for id in ids:
				if (c.tgt == G.net.lead_of(id) or c.tgt.kind == "clone" and c.tgt.own_ == id) and c.global_position.distance_to(head(id).at) < 60 and not foes_[id].has(c):
					foes_[id].append(c)


## a punch landed. They are added up, so that forty fists are one number
func hit(c, tg, n: float, push: Vector3) -> void:
	if tg.kind == "player":
		G.net.bite(tg, n, "", push, c)
	elif hits.has(tg):
		hits[tg][0] += n
		hits[tg][1] = hits[tg][1].lerp(push, .3)
	else:
		hits[tg] = [n, push, c]


func _process(dt: float) -> void:
	puff_n = maxi(0, puff_n - 1)
	var real_dt := dt
	dt *= G.ts
	clock += dt
	_puffs()
	want_t -= dt
	if want_t <= 0:
		want_t = .5
		_foresee()
	if all.is_empty() or dt <= 0:
		for k in guises:
			if guises[k].dirty and guises[k].ready_:      # the last of them have gone: that has to be seen as well
				guises[k].flush(clock, 0.0)
		return
	for k in guises.keys():
		var g = guises[k]
		if g.ready_ and g.gild and g.gold_ == null:
			g.gold_ = GUISE.new()
			guises[k + " g"] = g.gold_
			add_child(g.gold_)
			g.gold_.begin(g.id, g.look, true)
		if g.ready_ and not g.met:
			g.met = true
			for c in all:
				if c.guise == g:
					g._also(c.slot)
					if not c.whole:
						c.show_(clock)
	# as many of them as well drawn as there is time for
	var ms := real_dt * 1000.0
	if ms > 1.0:
		slow_ = lerpf(slow_, minf(ms, 100.0), .05)
	rich = clampf(rich + (-.25 if slow_ > 19.0 else .10 if slow_ < 17.4 else 0.0) * minf(real_dt, .1), .35, 1.0)
	heads.clear()
	foe_t -= dt
	if foe_t <= 0:
		foe_t = .25
		_foes()
	var n := all.size()
	var least := mini(n, ceili(n * dt / .18))
	var t0 := Time.get_ticks_usec()
	var k := 0
	while k < n and all.size() > 0:
		if k >= least and k % 6 == 0 and Time.get_ticks_usec() - t0 > TIME:
			break
		cur = (cur + 1) % all.size()
		var c = all[cur]
		k += 1
		if not c.whole:
			c.tick(clock)
			if not c.dead:
				dress(c)
	round_ = lerpf(round_, dt * n / maxf(1.0, k), .25)
	hit_t -= dt
	if hit_t <= 0:
		hit_t = .1
		show_n = 0
		for q in hits:
			var h: Array = hits[q]
			if is_instance_valid(q) and not q.dead:
				G.net.bite(q, h[0], "", h[1], h[2] if is_instance_valid(h[2]) else null)
		hits.clear()
	var cam: Camera3D = G.player.cam
	sort_t -= dt
	for k_ in guises:
		if guises[k_].sorted():
			_who_is_near(cam.global_position)
	var ahead := -cam.global_basis.z
	if ahead.dot(ahead_) < .985:      # you are turning round
		sort_t = 0.0
	if sort_t <= 0:
		ahead_ = ahead
		sort_t = .12
		for k_ in guises:
			guises[k_].sort_out(cam.global_position, ahead, rich)
	for k_ in guises:
		guises[k_].flush(clock, 1.0 if k_.begins_with("%d " % G.net.me) and head(G.net.me).get("gold", false) and (guises[k_].gold_ == null or not guises[k_].gold_.ready_) else 0.0)


## everybody has gone home: forget how they looked
func clear() -> void:
	for k in guises.keys():
		if not guises.has(k) or guises[k].gilt:      # (gold goes with the plain one)
			continue
		var l := [guises[k]] + ([guises[k].gold_] if guises[k].gold_ != null else [])
		if l.all(func(g): return g.n <= 0 and g.ready_ and g.out <= 0 and (g.flat_ or DisplayServer.get_name() == "headless")):
			for g in l:
				g.queue_free()
			guises.erase(k)
			guises.erase(k + " g")


## that will do, thank you all. False if there was nobody
func dismiss(id: int) -> bool:
	var l := all.filter(func(c): return not c.dead and (c.own_ if c.own_ != 0 else G.net.me) == id and c.fling == Vector3.ZERO)
	if l.is_empty():
		return false
	if id == G.net.me:
		var P = G.player
		P.cast_k = "crossed"
		P.cast_n = .4
		P.cast_t = .4
		Sfx.at("click", P.mid(), -2, .8)
	if G.net.client:
		G.net.tell_to(1, "fade", [-1])
	else:
		for c in l:
			c.life = randf_range(.01, .35)
	return true


## the world is being swept: nobody stays, not even as a picture
func gone() -> void:
	for c in all.duplicate():
		if not c.dead:
			c.dead = true
			if c.whole and is_instance_valid(c.body):
				c.wear.give(c.body)
				c.body = null
				c.whole = false
			part(c)
	for k in guises:
		if guises[k].ready_:
			guises[k].flush(clock, 0.0)
	hits.clear()
	clear()


## the spell is at hand: have the clothes ready before the first of them is called
func _foresee() -> void:
	if not G.main.playing or G.test:
		return
	if all.is_empty() and guises.size() > 2:
		clear()
	for s in G.bar:
		if s != null and s.leg == "manyme":
			var g = _guise(0 if G.net.me == 1 else G.net.me, G.player)
			g.gild = g.gild or G.bar.any(func(q): return q != null and q.leg == "golden")
			return


# ------------------------------------------------------------ smoke, for when there is a lot of it
func many() -> bool:
	puff_n += 6
	return puff_n > 30


func poof(p: Vector3, s: float) -> void:
	if puffs == null:
		_make_puffs()
	var o := puff_i * 16
	puff_b[o + 3] = p.x; puff_b[o + 7] = p.y; puff_b[o + 11] = p.z
	puff_b[o + 12] = clock; puff_b[o + 13] = s; puff_b[o + 14] = randf()
	puff_i = (puff_i + 1) % PUFFS
	puff_d = true


func _puffs() -> void:
	if puffs == null:
		return
	puffs.material_override.set_shader_parameter("now_", clock)
	if puff_d:
		puff_d = false
		puffs.multimesh.buffer = puff_b


func _make_puffs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var at := 0
	var A := 12
	var R := 7
	for k in 11:
		var y := 1.0 - 2.0 * (k + .5) / 11
		var a := k * 2.39996
		var d := Vector3(cos(a) * sqrt(1 - y * y), y * .8 + .1, sin(a) * sqrt(1 - y * y))
		for i in R + 1:
			for j in A + 1:
				var u := PI * i / R
				var w := TAU * j / A
				var v := Vector3(sin(u) * cos(w), cos(u), sin(u) * sin(w))
				st.set_normal(v)
				st.set_custom(0, Color(d.x, d.y, d.z, fposmod(k * .618, 1.0)))
				st.add_vertex(v)
		for i in R:
			for j in A:
				var q := at + i * (A + 1) + j
				for z in [q, q + 1, q + A + 1, q + 1, q + A + 2, q + A + 1]:
					st.add_index(z)
		at += (R + 1) * (A + 1)
	puffs = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = PUFFS
	puffs.multimesh = mm
	puffs.material_override = G.shader_mat("poof")
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puffs.add_to_group("wide")
	add_child(puffs)
	puff_b.resize(PUFFS * 16)
	for i in PUFFS:
		puff_b[i * 16] = 1.0; puff_b[i * 16 + 5] = 1.0; puff_b[i * 16 + 10] = 1.0
		puff_b[i * 16 + 12] = -99.0
