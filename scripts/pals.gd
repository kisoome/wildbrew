extends Node3D
## The ones that come when you put a hand on the ground: toads of every rank, the snake, the slug. steed.gd says where they are
## and how fast they go; this is how each of them moves, and what it does when you ask.
const SERPENT := preload("res://scripts/serpent.gd")
const FROGS := ["kichi", "tatsu", "ken", "hiro", "bunta"]
const SNAKES := ["asp", "manda"]
const SLUGS := ["slug", "katsuyu"]
const ALL := FROGS + SNAKES + SLUGS
## for steed.KIND: model, size, saddle, speed, flat out, jump, health, camera
const KIND := {
	"kichi": ["toadling", 1.75, 1.35, 9.5, 17.0, 17.0, 110.0, 2.0],
	"tatsu": ["toadtub", 2.7, 2.4, 8.0, 12.5, 23.0, 220.0, 4.0],
	"ken": ["toadguard", 4.0, 3.75, 8.0, 12.0, 21.0, 460.0, 7.0],
	"hiro": ["toadblades", 5.4, 5.05, 9.5, 14.5, 26.0, 380.0, 10.0],
	"bunta": ["toadboss", 9.0, 8.45, 11.0, 17.0, 32.0, 800.0, 17.0],
	"asp": ["", 1.15, 2.2, 11.0, 18.0, 15.0, 160.0, 3.5],
	"manda": ["", 3.6, 7.2, 13.0, 22.0, 24.0, 620.0, 15.0],
	"slug": ["slug", 2.3, 1.35, 5.5, 8.0, 0.0, 260.0, 2.5],
	"katsuyu": ["slug", 7.6, 5.0, 6.5, 9.0, 0.0, 900.0, 13.0]}
const SAY := {"kichi": "Space: leap   Right mouse: a mouthful of fire", "tatsu": "Space: leap, and bounce   Right mouse: a mouthful of water", "ken": "Space: leap   Right mouse: the cup", "hiro": "Space: leap   Right mouse: both swords",
	"bunta": "Space: leap (hold it to go higher)   Right mouse: the blade up close, oil and fire further off", "asp": "Space: spring   Right mouse: bite", "manda": "Space: spring   Right mouse: bite, or up out of the ground further off", "slug": "Space: come apart   Right mouse: acid", "katsuyu": "Space: come apart   Right mouse: acid"}
## how hard each of them lands: radius, damage, hole
const LAND := {"tatsu": [5.0, 60, .4], "ken": [6.5, 80, .7], "hiro": [7.0, 85, .7], "bunta": [13.0, 190, 1.8], "manda": [7.0, 90, .6]}
const MOVE := {"kichi": "spark", "tatsu": "gush", "ken": "bash", "hiro": "cross", "bunta": "blade", "asp": "snap", "manda": "snap", "slug": "acid", "katsuyu": "acid"}
var st                       # steed.gd
var own
var k := ""
var sz := 1.0
var m: Node3D
var sk: Skeleton3D
var gear := []
var act := ""                # what it is in the middle of
var act_t := 0.0
var act_n := 1.0
var act_at := Vector3.ZERO
var t := 0.0
var hop := 0.0
var squat := 1.0
var sq := 0.0
var step := 0.0
var upv := 0.0
var bounce := 0
var pipe := 1.0
var snake
var way := []                # where the snake has been
var gone := 0.0              # 0 here, 1 under the ground, or in pieces
var shed_ := false
var bits := []
var mend := 0.0
var wet := 0.0
var puff := 1.0              # full cheeks: this much rounder, just now
var up_ := Vector3.UP        # what the slug is lying on
var prof := [0.0, 0.0, 0.0, 0.0, 0.0]      # and how it runs under her, front to back
var was_at := Vector3.INF
var go_ := 0.0


func start(steed, kind: String, model: Node3D) -> void:
	st = steed
	own = st.own
	k = kind
	sz = KIND[k][1]
	m = model
	if k in SNAKES:
		snake = SERPENT.new()
		add_child(snake)
		snake.start(sz, [] if k == "manda" else [Color("7d8a4a"), Color("3a3f24"), Color("e6dcae")])
		var o: Vector3 = own.global_position
		var f := Vector3(sin(st.dy), 0, cos(st.dy))
		for i in 90:      # it comes in a heap
			var a := i * .17
			var r: float = sz * (1.0 + i * .022)
			way.append(o - f * sz * 1.2 + Vector3(cos(a) * r - r, 0, sin(a) * r))
		Sfx.at("hiss", o, 4, .75 if k == "manda" else 1.1)
	else:
		sk = m.find_children("*", "Skeleton3D", true, false)[0]
		if k in FROGS:
			Sfx.at("croak", own.global_position, 6, {"kichi": 1.35, "tatsu": 1.0, "ken": .75, "hiro": .68, "bunta": .45}[k])
			for q in {"ken": ["sakazuki"], "hiro": ["dosu", "dosu"], "bunta": ["dosu"]}.get(k, []):
				var g: Node3D = G.model(q)
				m.add_child(g)
				gear.append(g)
		else:
			Sfx.at("squelch", own.global_position, 4, .7)
	var big: float = sz * (1.0 if k in FROGS else .8)
	G.fx.puffs(own.global_position + Vector3(0, big * .4, 0), clampf(big * .55, 1.0, 5.0), "wind", int(12 + big * 3), 1.0, Color.WHITE)
	G.fx.ring(own.global_position, 2.0 + big, "wind", .5)
	if big > 3.0:
		G.fx.shake(minf(.7, big * .08), own.global_position)
		Sfx.at("boom_m", own.global_position, 2, .7)


func b(n: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	sk.set_bone_pose_rotation(sk.find_bone(n), Quaternion.from_euler(Vector3(x, y, z)))


func do_act(a: String, secs: float, at := Vector3.ZERO) -> void:
	act = a
	act_t = 0.0
	act_n = secs
	act_at = at


## where you stand (or sit): between the eyes, on the neck, on the back
func seat() -> Transform3D:
	if snake:
		return Transform3D(snake.head.global_basis.orthonormalized(), snake.head.global_transform * Vector3(0, .36, -.05))
	var p := Vector3(0, .955, .25)
	var bn := "head"
	if k == "kichi":
		p = Vector3(0, .80, -.02)
		bn = "body"
	elif k in SLUGS:
		p = Vector3(0, .62, .70)
	var i := sk.find_bone(bn)
	return Transform3D(m.global_basis.orthonormalized(), sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse() * p)


func sits() -> bool:      # on the small ones; on the big ones you stand up, to be seen
	return k in ["kichi", "asp", "slug"]


func mouth() -> Vector3:
	if snake:
		return snake.head.global_transform * Vector3(0, 0, .8)
	var i := sk.find_bone("head")
	return sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse() * (Vector3(0, .66, .62) if k in FROGS else Vector3(0, .40, 1.15))


# ------------------------------------------------------------------ every frame
func move(dt: float, sp: float, v: Vector3) -> void:
	t += dt
	if act != "":
		act_t += dt
		if act_t >= act_n:
			act = ""
	if snake:
		_slither(dt, sp, v)
	elif k in SLUGS:
		_crawl(dt, sp)
	else:
		_frog(dt, sp, v)


## how it goes when it is a toad: each at its own pace. The small one never holds still, the round one wobbles, the big one does not hurry
func _frog(dt: float, sp: float, v: Vector3) -> void:
	var n: Node3D = st.n
	sq = move_toward(sq, 0, dt)
	var land_ := sin(clampf(sq / .5, 0, 1) * PI)
	var lk: Vector3 = (own.aim - n.global_position)
	var hy := clampf(wrapf(atan2(lk.x, lk.z) - st.dy, -PI, PI), -.55, .55) if sp < 2.0 else 0.0
	if own.air:
		var up := clampf(v.y * .05, -.8, 1.0)
		hop = .0
		squat = lerpf(squat, 1.0 + clampf(absf(v.y) * .008, 0, .16), minf(1, dt * 8))
		b("body", -up * .32); b("head", up * .12)
		b("legBL", maxf(0.0, up) * 1.35 + maxf(0.0, -up) * -.5, -up * .5); b("legBR", maxf(0.0, up) * 1.35 + maxf(0.0, -up) * -.5, up * .5)
		b("legFL", up * .9 - .2, 0, .15); b("legFR", up * .9 - .2, 0, -.15)
	elif sp < .4:
		hop = 0.0
		var br: float = {"kichi": 4.4, "tatsu": 3.0, "ken": 2.2, "hiro": 2.2, "bunta": 1.5}[k]
		var br_ := sin(t * br)
		squat = lerpf(squat, 1.0 + br_ * .022, minf(1, dt * 8))
		var fid := 0.0
		if k == "kichi":      # has to be somewhere else, always
			fid = sin(t * 9.0) * .06
			n.position.y += absf(sin(t * 9.0)) * .05 * sz * float(fmod(t, 5.0) > 3.6)
		b("body", -.04 * br_, 0, fid if k != "tatsu" else sin(t * 1.5) * .06); b("head", .03 * br_, hy, 0)
		for q in ["legBL", "legBR", "legFL", "legFR"]:
			b(q)
		if k == "bunta" and act == "":      # one hand on the hilt
			b("legFR", -.35 + br_ * .02, .5, -.10)
	else:
		_hop(dt, sp, n)
	puff = 1.0
	if act != "spit":
		sk.set_bone_pose_scale(sk.find_bone("head"), Vector3.ONE)
	_acts(dt)
	var s := clampf(squat * (1.0 - .30 * land_) * puff, .6, 1.3)
	m.scale = Vector3(sz * (2.0 - s), sz * s, sz * (2.0 - s))
	_gear()
	if k == "bunta":
		pipe -= dt
		if pipe <= 0:
			pipe = 1.1
			var i := sk.find_bone("head")
			G.fx.puffs(sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse() * Vector3(-.31, .76, .90), .55, "wind", 2, 1.7, Color(.92, .92, .96), .3, .8)


func _hop(dt: float, sp: float, n: Node3D) -> void:
	var g := smoothstep(2.5, 5.0, sp)
	var go := clampf(sp / 2.5, 0, 1)
	var u8 := pow(sz / 3.6, .32)
	var T := lerpf(1.15, .74, clampf(sp / 12.0, 0, 1)) * u8 * (.72 if k == "kichi" else 1.0)
	var was := hop
	hop = fmod(hop + dt / T, 1.0)
	var u := hop
	var sit := sin(clampf(u / .26, 0, 1) * PI) * .7
	var push := smoothstep(.16, .30, u) * (1.0 - smoothstep(.44, .66, u))
	var fly := clampf((u - .24) / .56, 0, 1)
	var up := 4.0 * fly * (1.0 - fly)
	var reach := smoothstep(.40, .66, u) * (1.0 - smoothstep(.80, .95, u))
	var land := sin(clampf((u - .80) / .20, 0, 1) * PI)
	step += dt * (2.2 + sp * .4)
	var a := step * 1.5 / u8
	var am := .62 * go * (1.0 - g)
	var side := 0.0
	if k == "kichi":      # skips off one foot, then the other
		side = sin(floorf(step) * PI) * .1
	n.position.y += up * lerpf(.18, .46, clampf(sp / 12.0, 0, 1)) * sz * g * {"kichi": 1.35, "tatsu": .85}.get(k, .85)
	n.rotation.x += (-.26 * push + .20 * reach) * g
	n.rotation.z += sin(a) * .07 * (1.0 - g) * go + side + (sin(hop * TAU) * .10 * g if k == "tatsu" else 0.0)
	n.rotation.y += sin(a) * .06 * (1.0 - g) * go
	b("body", (-.16 * push + .10 * land) * g, sin(a) * .08 * (1.0 - g))
	b("head", (.14 * push - .10 * reach) * g + sin(a * 2) * .04, -sin(a) * .08 * (1.0 - g))
	b("legBL", (1.25 * push - .30 * reach) * g + sin(a) * am, -.60 * push * g)
	b("legBR", (1.25 * push - .30 * reach) * g - sin(a) * am, .60 * push * g)
	b("legFL", (.85 * push - .80 * reach) * g - sin(a) * am, .20 * push * g)
	b("legFR", (.85 * push - .80 * reach) * g + sin(a) * am, -.20 * push * g)
	squat = 1.0 + g * (-.22 * sit + .14 * push - .28 * land) * (1.35 if k == "tatsu" else 1.0) + sin(a * 2) * .025 * (1.0 - g)
	var p: Vector3 = own.global_position
	if g > .5 and was < .80 and u >= .80:
		G.fx.dust(p, .7 + sz * .45)
		if sz > 3.0:
			G.fx.shake(minf(.30, sz * .035), p)
			Sfx.at("boom_s", p, -8 + sz, 1.0 - sz * .06)
			if k == "bunta" and st.mine():      # the grass will remember
				G.terrain.dent(p, 3.2, .22)
		else:
			Sfx.at("squish", p, -9, 1.0)
	elif g > .5 and was < .22 and u >= .22:
		Sfx.at("jump", p, -6, clampf(1.0 - sz * .07, .38, 1.0))
	elif g <= .5 and sin(a) * sin(a - dt * 2.0) < 0:
		Sfx.at("step", p, -4, .6)


## over whatever the legs were doing
func _acts(_dt: float) -> void:
	if act == "" or not k in FROGS:
		return
	var u := clampf(act_t / act_n, 0, 1)
	match act:
		"spit":      # cheeks, then all of it
			var full := smoothstep(0, .35, u) * (1.0 - smoothstep(.45, .6, u))
			var out := smoothstep(.40, .55, u) * (1.0 - smoothstep(.75, 1.0, u))
			b("head", -.30 * full + .22 * out); b("body", -.20 * full + .20 * out)
			puff = 1.0 + .10 * full - .06 * out
			var i := sk.find_bone("head")
			sk.set_bone_pose_scale(i, Vector3.ONE * (1.0 + .16 * full))
		"bash":
			var back := smoothstep(0, .3, u) * (1.0 - smoothstep(.34, .46, u))
			var out := smoothstep(.34, .48, u) * (1.0 - smoothstep(.75, 1.0, u))
			b("body", -.12 * back + .22 * out, .35 * back - .30 * out); b("legFL", -1.35 * maxf(back, out), -.4 * out, .2); b("head", -.05, -.2 * back)
		"cross":
			var w := smoothstep(0, .28, u) * (1.0 - smoothstep(.85, 1.0, u))
			var c := smoothstep(.30, .46, u)
			b("body", (-.26 + .52 * c) * w); b("head", (.10 - .20 * c) * w)
			b("legFL", -2.3 * w + 1.4 * c * w, lerpf(.5, -.7, c) * w, .3 * w); b("legFR", -2.3 * w + 1.4 * c * w, lerpf(-.5, .7, c) * w, -.3 * w)
		"blade":      # drawn, and round, and back where it was
			var w := smoothstep(0, .18, u) * (1.0 - smoothstep(.80, 1.0, u))
			var c := smoothstep(.24, .44, u)
			b("body", .10 * w, lerpf(-.65, .60, c) * w); b("head", -.05 * w, lerpf(.35, -.35, c) * w)
			b("legFR", -1.35 * w, lerpf(-.95, .95, c) * w, -.15 * w); b("legFL", -.3 * w)


func _hand(n: String, p: Vector3) -> Vector3:
	var i := sk.find_bone(n)
	return m.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse() * p


static func _along(d: Vector3, up := Vector3.UP) -> Basis:      # something modelled pointing at +Z, pointed at d
	return Basis.looking_at(-d.normalized(), up if absf(d.normalized().dot(up)) < .97 else Vector3.RIGHT)


func _gear() -> void:
	var u := clampf(act_t / act_n, 0, 1) if act != "" else 1.0
	match k:
		"bunta":
			var rest := Transform3D(_along(Vector3(.10, -.32, -.95), Vector3(1, 0, 0)), Vector3(.46, .34, .16))
			if act == "blade":
				var w := smoothstep(.06, .18, u) * (1.0 - smoothstep(.82, .97, u))
				var c := smoothstep(.24, .44, u)
				var a := lerpf(-1.75, 1.75, c)
				var at := Transform3D(_along(Vector3(sin(a), .02, cos(a)), Vector3.UP), _hand("legFR", Vector3(-.46, .05, .46)))
				gear[0].transform = rest.interpolate_with(at, w)
			else:
				gear[0].transform = rest
		"hiro":
			for i in 2:
				var s := 1.0 if i == 0 else -1.0
				var rest := Transform3D(_along(Vector3(-.62 * s, -.70, -.10), Vector3.BACK), Vector3(.30 * s, .93, -.40))      # both of them over the shoulders
				if act == "cross":
					var w := smoothstep(.04, .22, u) * (1.0 - smoothstep(.84, 1.0, u))
					var c := smoothstep(.30, .46, u)
					var d := Vector3(.75 * s, 1.0, .2).lerp(Vector3(-.75 * s, -.42, 1.0), c)
					var at := Transform3D(_along(d, Vector3(s, 0, 0)), _hand("legFL" if i == 0 else "legFR", Vector3(.44 * s, .05, .46)))
					gear[i].transform = rest.interpolate_with(at, w)
				else:
					gear[i].transform = rest
				gear[i].scale = Vector3.ONE * .92
		"ken":
			var h := _hand("legFL", Vector3(.42, .08, .42))
			var rest := Transform3D(_along(Vector3(.75, .15, .55)) * Basis(Vector3.RIGHT, PI / 2), Vector3(.62, .40, .34))
			if act == "bash":
				var w := smoothstep(.0, .25, u) * (1.0 - smoothstep(.80, 1.0, u))
				rest = rest.interpolate_with(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(h.x * .3, .50, maxf(h.z, .6) + .25)), w)
			gear[0].transform = rest


# ------------------------------------------------------------------ the snake
## the head goes first and everything else goes where the head went, a little from side to side
func _slither(dt: float, sp: float, v: Vector3) -> void:
	var o: Vector3 = own.global_position
	var f := Vector3(sin(st.dy), 0, cos(st.dy))
	var gap := sz * .34
	var w0: Vector3 = way[0]
	if o.distance_to(w0) > 30.0:      # it was taken somewhere
		var sh := o - w0
		for i in way.size():
			way[i] += sh
	var c := 0
	while way[0].distance_to(o) > gap and c < 40:
		way.push_front(way[0].move_toward(o, gap))
		c += 1
	while way.size() > 100:
		way.pop_back()
	step += sp * dt
	gone = move_toward(gone, 1.0 if act == "under" and act_t < act_n - .38 else 0.0, dt * (4.0 if act == "under" else 5.0))
	var A := PackedVector3Array()
	A.resize(SERPENT.N)
	var lift := smoothstep(0, 1, st._in())
	var H: float = sz * 1.72 * lift * (1.0 - .30 * clampf(sp / 22.0, 0, 1))
	var to: Vector3 = own.aim - (o + Vector3(0, H, 0))
	var fl := Vector3(to.x, 0, to.z).normalized()
	var look := f.slerp(fl, .8) if fl.length() > .5 and f.dot(fl) > -.6 and sp < 14.0 else f
	var strike := 0.0
	var jaw_ := .04 + .03 * sin(t * 1.4)
	if act == "snap":
		var u := act_t / act_n
		strike = smoothstep(.26, .42, u) * (1.0 - smoothstep(.55, 1.0, u)) - .22 * smoothstep(0, .20, u) * (1.0 - smoothstep(.26, .36, u))
		jaw_ = .85 * smoothstep(.05, .30, u) * (1.0 - smoothstep(.40, .46, u)) + .04
		look = look.lerp((act_at - (o + Vector3(0, H, 0))).normalized(), .9).normalized()
	elif act == "under":
		jaw_ = .8 * smoothstep(act_n - .5, act_n - .3, act_t) * (1.0 - smoothstep(act_n - .15, act_n, act_t)) + .04
	snake.jaw = lerpf(snake.jaw, jaw_, minf(1, dt * 22))
	const NECK := 12
	var sway := sin(t * 1.3) * .10 * sz * (1.0 - clampf(sp / 6.0, 0, 1))
	var side := Vector3(look.z, 0, -look.x)
	var top := o + Vector3(0, H, 0) + look * sz * (.55 + .5 * clampf(sp / 20.0, 0, 1)) + side * sway
	if strike != 0.0:
		var d := act_at - top
		top += d.normalized() * minf(d.length() - .6 * sz, 5.0 * sz) * strike if strike > 0 else d.normalized() * strike * 2.4 * sz
	var gy := func(q: Vector3) -> float: return G.terrain.foot(q + Vector3(0, 1, 0), 6.0)
	for i in range(NECK, SERPENT.N):      # on the ground
		var fi := (i - NECK) * 1.55 + 1.0
		var j := int(fi)
		var q: Vector3 = way[mini(j, way.size() - 1)].lerp(way[mini(j + 1, way.size() - 1)], fi - j)
		var q2: Vector3 = way[mini(j + 3, way.size() - 1)]
		var d := (q - q2).slide(Vector3.UP).normalized()
		var ph := (step / sz - fi * .34) * 1.05 
		var wv := sin(ph) * .62 * sz * smoothstep(0, 9, i - NECK) * (1.0 - smoothstep(28, 36, i - NECK) * .5)
		q += Vector3(d.z, 0, -d.x) * wv
		var th: float = SERPENT.girth(float(i) / (SERPENT.N - 1)) * sz
		var gr: float = gy.call(q) + th * .74
		q.y = gr if not own.air or i > NECK + 6 else lerpf(q.y + th, gr, smoothstep(0, 6, i - NECK))
		if own.air:
			q.y = maxf(q.y, gr)
		q.y -= gone * smoothstep(0, 1, gone) * sz * 2.6 * (1.0 + .02 * i)
		A[i] = q
	var root_ := A[NECK]
	var tan_ := (A[NECK] - A[NECK + 1]).normalized()
	top.y -= gone * (H + sz * 2.0)
	for i in NECK:      # up out of it, in an S
		var u := 1.0 - float(i) / NECK
		var c1 := root_ + tan_ * sz * 1.5
		var c2 := top - look * sz * 1.35 + Vector3(0, -sz * .10, 0)
		A[i] = root_.bezier_interpolate(c1, c2, top, u)
	snake.lay(A, look if strike <= 0.0 else (look + Vector3(0, -.05, 0)).normalized(), lerpf(.3, 1.0, lift))
	snake.visible = gone < .98
	if sp > 5.0 and gone < .1 and randf() < dt * 5.0:
		G.fx.dust(A[SERPENT.N / 2], .5 + sz * .25)
	wet -= dt
	if act == "under" and wet <= 0:
		wet = .10
		G.fx.dust(G.terrain.surf(o), 1.6 + sz * .3)
		G.fx.puffs(G.terrain.surf(o) + Vector3(0, .4, 0), 1.4, "earth", 3, .8, Color(.56, .42, .28))
	if sp > 3.0 and fmod(t, 1.0) < dt:
		Sfx.at("sand", o, -10, .7)
	if fmod(t, 4.4) < dt:
		Sfx.at("hiss", o, -4, .8)


## knocked out of its skin, and none the worse. Once
func spare() -> bool:
	if snake == null or shed_:
		return false
	shed_ = true
	snake.shed()
	Sfx.at("squelch", own.global_position, 4, .8)
	return true


# ------------------------------------------------------------------ the slug
const ALONG := [1.12, .56, .0, -.50, -1.02]
## up walls as well. She lies along whatever is under her: the whole of her leans with it, and then each part a little more
func _drape(dt: float) -> void:
	var n: Node3D = st.n
	var o: Vector3 = own.global_position
	var F: Vector3 = (Quaternion(Vector3.UP, up_) if up_.y > -.98 else Quaternion(Vector3.RIGHT, PI)) * Vector3(sin(st.dy), 0, cos(st.dy))
	var R := up_.cross(F)
	var w := []
	for q in [[1.12, 0.0], [.56, 0.0], [.0, 0.0], [-.50, 0.0], [-1.02, 0.0], [.1, .32], [.1, -.32]]:
		w.append(_under(o + (F * q[0] + R * q[1]) * sz))
	var loose: bool = own.air
	var a := clampf((w[0] - w[4]) / 2.14, -1.4, 1.4)
	var b_ := clampf((w[5] - w[6]) / .64, -1.0, 1.0)
	var to := (up_ - F * a - R * b_).normalized() if not loose else Vector3.UP
	up_ = up_.lerp(to, 1.0 - exp(-dt * (6.0 if not loose else 2.0))).normalized()
	w[2] = maxf(w[2], (w[5] + w[6]) * .5)
	for i in 5:
		prof[i] = lerpf(prof[i], w[i] if not loose else 0.0, 1.0 - exp(-dt * 12.0))
	F = (F - up_ * F.dot(up_)).normalized()
	n.basis = Basis(up_.cross(F), up_, F)


## how far above (or below) the plane she is on the ground is there, in lengths of slug
func _under(p: Vector3) -> float:
	var q := p + up_ * sz
	var hit: Vector3 = G.terrain.ray(q, -up_, 1.6 * sz, false)
	var d := q.distance_to(hit)
	if st.mine() and own.wall_on:      # a house, or a rock
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q, q - up_ * 1.6 * sz, 1))
		if h:
			d = minf(d, q.distance_to(h.position))
	return clampf(1.0 - d / sz, -.45, 1.0)


func _lie(z: float) -> float:
	for i in 4:
		if z >= ALONG[i + 1]:
			return lerpf(prof[i + 1], prof[i], smoothstep(0.0, 1.0, clampf((z - ALONG[i + 1]) / (ALONG[i] - ALONG[i + 1]), 0, 1)) * .5 + clampf((z - ALONG[i + 1]) / (ALONG[i] - ALONG[i + 1]), 0, 1) * .5)
	return prof[4]


func _crawl(dt: float, _sp: float) -> void:
	var o: Vector3 = own.global_position
	if was_at.is_finite() and dt > 0:
		go_ = lerpf(go_, minf(12.0, o.distance_to(was_at) / dt), minf(1.0, dt * 8.0))
	was_at = o
	var sp := go_
	_drape(dt)
	step += dt * (1.2 + sp * .55)
	var a := step * 2.2
	var L := []      # the slope under each part of her
	for z in [.92, .36, -.04, -.46, -.86]:
		L.append(atan((_lie(z + .22) - _lie(z - .22)) / .44) * .85)
	b("b0", sin(a) * .045 - L[1]); b("b1", sin(a - 1.0) * .045 - L[2]); b("b2", sin(a - 2.0) * .05 - L[3]); b("b3", sin(a - 3.0) * .06 - .02 - L[4] + L[3], sin(t * .7) * .12)
	for q in [["b0", .36], ["b1", -.04], ["b2", -.46]]:
		var bi := sk.find_bone(q[0])
		sk.set_bone_pose_position(bi, sk.get_bone_rest(bi).origin + Vector3(0, _lie(q[1]), 0))
	var to: Vector3 = own.aim - own.global_position
	var hy := clampf(wrapf(atan2(to.x, to.z) - st.dy, -PI, PI), -.5, .5)
	var u := clampf(act_t / act_n, 0, 1) if act == "spit" else 0.0
	var full := smoothstep(0, .35, u) * (1.0 - smoothstep(.45, .6, u))
	var out := smoothstep(.40, .55, u) * (1.0 - smoothstep(.75, 1.0, u))
	b("head", sin(t * .9) * .04 - .32 * full + .26 * out - (L[0] - L[1]) * .8, hy * .7)
	for q in [["L", 1.0], ["R", -1.0]]:
		b("eye" + q[0], sin(t * 1.1 + q[1]) * .12, sin(t * .8 + q[1] * 2.0) * .15, q[1] * (.05 + sin(t * 1.4 + q[1]) * .06))
		b("feel" + q[0], sin(t * 2.0 + q[1]) * .16, sin(t * 1.7 + q[1]) * .12)
	var s := sin(a) * .025
	gone = move_toward(gone, 1.0 if act == "apart" and act_t < act_n - .45 else 0.0, dt * 3.4)
	var g := smoothstep(0, 1, gone)
	m.scale = Vector3(sz * (1.0 - s) * (1.0 - .6 * g), maxf(.02, sz * (1.0 + s) * (1.0 - g)), sz * (1.0 + s * 1.6) * (1.0 - .6 * g))
	m.visible = gone < .97
	wet -= dt
	if wet <= 0 and sp > 1.0:      # she cannot help it
		wet = .55
		G.fx.decal(G.terrain.surf(own.global_position), sz * .42, 0, "water", 3.0, 0.0, .5, [Color(.80, .90, 1.0), Color(.55, .70, .90)])
		Sfx.at("squelch", own.global_position, -14, .7 if sz > 4 else 1.1)
	_little(dt)
	mend -= dt
	if mend <= 0:      # everybody near her feels better about it. Each computer sees to its own player
		mend = 1.0
		var P = G.player
		var d: float = P.global_position.distance_to(own.global_position)
		if not P.dead and P.hp < G.max_hp() and (P == own or not G.rules.ff) and d < sz * 1.6 + 2.0:
			P.heal(2.0 + sz * .8, false)
			G.fx.burst(P.mid(), "light", 5, 2, .18, .7)
	if st.mine() and st.pool < KIND[k][6]:
		st.pool += dt * sz * 1.5


## in pieces: a crowd of small ones going off to see who is hurt, and coming back
func _little(dt: float) -> void:
	if act == "apart" and bits.is_empty():
		var n := 9 if k == "slug" else 18
		for i in n:
			var q: Node3D = G.model("slug")
			G.fx.add_child(q)
			q.global_position = own.global_position + G.rv(sz * .4) * Vector3(1, 0, 1)
			var a := i * TAU / n + randf() * .3
			bits.append([q, a, sz * randf_range(.9, 1.9) + 1.5, randf_range(.35, .75) * (1.0 if k == "slug" else 1.5), randf() * 6.0])
		Sfx.at("squelch", own.global_position, 4, .9)
		G.fx.puffs(own.global_position + Vector3(0, sz * .3, 0), sz * .4, "wind", 14, .8, Color.WHITE)
	if bits.is_empty():
		return
	if act != "apart":
		for q in bits:
			if is_instance_valid(q[0]):
				q[0].queue_free()
		bits.clear()
		Sfx.at("squelch", own.global_position, 2, .7)
		return
	var u := act_t / act_n
	var r := sin(clampf(u, 0, 1) * PI)
	for q in bits:
		var n: Node3D = q[0]
		var a: float = q[1] + t * .25
		var p: Vector3 = own.global_position + Vector3(cos(a), 0, sin(a)) * q[2] * pow(r, .6)
		p.y = G.terrain.foot(p + Vector3(0, 1, 0), 6.0)
		var d := p - n.global_position
		if Vector2(d.x, d.z).length() > .002:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), minf(1, dt * 7))
		n.global_position = p
		var w := sin(t * 9.0 + q[4]) * .09
		n.scale = Vector3(1 - w, 1 + w * .5, 1 + w) * q[3] * smoothstep(0, .15, u) * (1.0 - smoothstep(.92, 1.0, u))


func _exit_tree() -> void:
	for q in bits:
		if is_instance_valid(q[0]):
			q[0].queue_free()
	bits.clear()
