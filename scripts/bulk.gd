extends RefCounted
## How something ten metres tall holds itself. Everything here is in the body's own measure (ten units from sole to crown),
## so the giants and whoever turns into one move alike. Whatever is lowest stands on the ground: nothing is told where to be, it is found.
const POINTS := [["footL", .42], ["footR", .42], ["shinL", .36], ["shinR", .36], ["hips", .62], ["chest", .55], ["neck", .62], ["head", .75], ["foreL", .28], ["foreR", .28], ["handL", .30], ["handR", .30]]
const LEGS := ["legL", "legR", "shinL", "shinR", "footL", "footR"]
const LEG := 4.72       # from the hip to the ground
var stepping := 0.0
var hang := -1.0       # both feet off the ground between two strides: how high the hips are then
var sk: Skeleton3D
var bi := {}
var at := {}             # where each joint sits on the one before it
var q := {}              # how each joint is turned now
var goal := {}
var gait := 0.0
var go := 0.0
var t := 0.0
var drop := 0.0          # how far the hips are from where they stand
var fly := false
var quick := 9.0         # how fast it takes up a pose


func _init(s: Skeleton3D) -> void:
	sk = s
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		bi[n] = i
		at[n] = sk.get_bone_rest(i).origin
		q[n] = Quaternion.IDENTITY
		goal[n] = Quaternion.IDENTITY


func b(n: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	goal[n] = Quaternion.from_euler(Vector3(x, y, z))


func add(n: String, x := 0.0, y := 0.0, z := 0.0, k := 1.0) -> void:
	goal[n] = goal[n] * Quaternion.from_euler(Vector3(x, y, z) * k)


func mix(n: String, k: float, x := 0.0, y := 0.0, z := 0.0) -> void:
	goal[n] = (goal[n] as Quaternion).slerp(Quaternion.from_euler(Vector3(x, y, z)), clampf(k, 0, 1))


## stride by stride. sp: its speed in body measure. how: 0 shuffle, 1 flailing run, 2 clean run, 3 fists up, 4 on all fours
func walk(dt: float, sp: float, how: int, lean := 0.0) -> void:
	t += dt
	var run := clampf((sp - 4.5) / 6.0, 0, 1)
	go = lerpf(go, clampf(sp / 2.0, 0, 1), minf(1, dt * 5))
	var S := lerpf(1.75, 2.35, run)           # how far in front of you a foot comes down
	var on := lerpf(.60, .34, run)            # how long it stays there, out of one whole stride
	# a foot on the ground goes back exactly as fast as the rest goes forward
	gait = fposmod(gait + dt * (sp * PI * on / S if how != 4 else sp / (4.3 * lerpf(.40, .80, run)) * 1.25), TAU)
	stepping = go if how != 4 else 0.0
	hang = -1.0
	var s := sin(gait)
	var c := cos(gait)
	var wob := sin(t * 1.1)
	for n in goal:
		goal[n] = Quaternion.IDENTITY
	if how == 4:
		b("hips", 1.22, s * .10 * go, c * .10 * go); b("chest", .10, -s * .16 * go, 0); b("neck", -.55); b("head", -.55 + sin(t * 2.3) * .05, sin(t * .9) * .25, sin(t * 1.7) * .12)
		for k in [["L", 1.0], ["R", -1.0]]:
			var u: float = s * k[1]
			var w: float = c * k[1]
			b("leg" + k[0], -2.05 + u * .55 * go, 0, k[1] * .42); b("shin" + k[0], 1.55 + maxf(0, w) * .6 * go); b("foot" + k[0], .55)
			b("arm" + k[0], -1.42 - u * .70 * go - maxf(0, -w) * .35 * go, 0, k[1] * .34); b("fore" + k[0], -.12 - maxf(0, -w) * .7 * go); b("hand" + k[0], .9)
		return
	for k in [["L", 1.0], ["R", -1.0]]:
		var u: float = s * k[1]
		var w: float = c * k[1]
		# the leg that swings forward bends; the one that carries does not
		var ph := fposmod(gait / TAU - .25 + (0.0 if k[1] > 0 else .5), 1.0)
		var H := LEG - .02 - go * lerpf(.10, .50, run)      # from the hip to the ground
		var to := Vector2(0, .45 - H)      # where the ankle goes: forwards, up
		var toe := 0.0
		if ph < on:
			var x := ph / on
			to.x = S * (1.0 - 2.0 * x) * go
			toe = (smoothstep(.62, 1.0, x) * lerpf(.35, .75, run) - (1.0 - smoothstep(0.0, .22, x)) * .22) * go
			to.y += smoothstep(.62, 1.0, x) * lerpf(.22, .50, run) * go
			hang = -2.0
		else:
			var x := (ph - on) / (1.0 - on)
			to.x = lerpf(-S, S, smoothstep(-.10, 1.0, x)) * go
			to.y += (sin(pow(x, .75) * PI) * lerpf(.55, 1.75, run) + (1.0 - x) * (1.0 - x) * lerpf(.22, .50, run)) * go
			toe = (lerpf(lerpf(.35, .75, run), -.22, smoothstep(0.0, .8, x))) * go
			if hang > -1.5:
				hang = H + .15 + sin(clampf(fposmod(ph - on, .5) / maxf(.5 - on, .01), 0, 1) * PI) * .28 * go
		var l1: float = (at["shin" + k[0]] as Vector3).length()
		var l2: float = (at["foot" + k[0]] as Vector3).length()
		var D := clampf(to.length(), absf(l1 - l2) + .3, (l1 + l2) * .998)
		var p := acos(clampf((l1 * l1 + D * D - l2 * l2) / (2.0 * l1 * D), -1, 1))
		var q_ := acos(clampf((l2 * l2 + D * D - l1 * l1) / (2.0 * l2 * D), -1, 1))
		var th := -atan2(to.x, -to.y) - p
		var ln := run * .10 + lean
		b("leg" + k[0], th - ln, 0, k[1] * .03); b("shin" + k[0], p + q_); b("foot" + k[0], -(th + p + q_) + toe)
		match how:
			1:
				b("arm" + k[0], u * .5 * go + run * .7 + sin(t * 9.0 + k[1]) * .25 * run, 0, k[1] * (.14 + run * (.85 + sin(t * 7.3 + k[1] * 2.0) * .45)))
				b("fore" + k[0], -.25 - run * (.35 + .35 * sin(t * 8.1 + k[1])))
			2:
				b("arm" + k[0], u * (.45 + .55 * run) * go, 0, k[1] * .12); b("fore" + k[0], -.25 - 1.15 * run * go)
			3:
				b("arm" + k[0], u * .35 * go - .55, 0, k[1] * .22); b("fore" + k[0], -1.55 + u * .2 * go); b("grip" + k[0], -1.3)
			_:
				b("arm" + k[0], u * .26 * go + .04, 0, k[1] * (.09 + .03 * sin(t * 1.3))); b("fore" + k[0], -.16 - .1 * go)
		if how != 3:
			b("grip" + k[0], -.35)
	b("hips", run * .10 + lean, s * .10 * go, -c * .05 * go)
	b("chest", .05 + run * .24 + wob * .015, -s * .16 * go, c * .05 * go)
	b("neck", .05); b("head", -run * .22 - .05, sin(t * .43) * .30 * (1 - go), wob * .10 + (.10 * s * go if how in [0, 1] else 0.0))
	b("jaw", .05 + maxf(0, sin(t * .6)) * .10 + run * .16 * (1.0 if how == 1 else .3))


## turn the head towards something, as far as a neck goes
func look(p: Vector3, k := 1.0) -> void:
	var d := p - Vector3(0, at_y("head"), 0)
	var y := clampf(atan2(d.x, d.z), -1.1, 1.1)
	var x := clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -.8, .9)
	mix("neck", k * .8, x * .4, y * .4, 0)
	mix("head", k * .8, x * .6, y * .6, sin(t * 1.3) * .08)


func at_y(n: String) -> float:
	return sk.get_bone_global_pose(bi[n]).origin.y


func spot(n: String, off := Vector3.ZERO) -> Vector3:
	return sk.get_bone_global_pose(bi[n]) * off


## put this hand there. Shoulder and elbow work out the rest
func reach(side: String, p: Vector3, k := 1.0) -> void:
	if k <= 0:
		return
	var G0: Transform3D = sk.get_bone_global_pose(bi.chest)
	var s: float = 1.0 if side == "L" else -1.0
	var d1: Vector3 = at["fore" + side]
	var d2: Vector3 = at["hand" + side] + at["grip" + side] * .8
	var to: Vector3 = G0.basis.orthonormalized().inverse() * (p - G0 * (at["arm" + side] as Vector3))
	var l1 := d1.length()
	var l2 := d2.length()
	var D := clampf(to.length(), .9, (l1 + l2) * .995)
	var u := to.normalized()
	var h := Vector3(s * .7, -.5, -.6)
	h = (h - u * h.dot(u)).normalized()
	var ca := clampf((l1 * l1 + D * D - l2 * l2) / (2.0 * l1 * D), -1, 1)
	var e := u * ca * l1 + h * sqrt(1.0 - ca * ca) * l1
	var Ra := Quaternion(d1.normalized(), e.normalized())
	var Rf := Quaternion(d2.normalized(), (Ra.inverse() * (u * D - e)).normalized())
	goal["arm" + side] = (goal["arm" + side] as Quaternion).slerp(Ra, clampf(k, 0, 1))
	goal["fore" + side] = (goal["fore" + side] as Quaternion).slerp(Rf, clampf(k, 0, 1))


## off the ground. v: 1 on the way up, 0 at the top, -1 on the way down. a: seconds since it left
func leap(v: float, a: float) -> void:
	var push := 1.0 - smoothstep(.10, .30, a)
	var up := smoothstep(.15, .9, v)
	var dn := smoothstep(.1, .8, -v)
	for n in goal:
		goal[n] = Quaternion.IDENTITY
	stepping = .5
	b("hips", .10 * up + .10 * dn); b("chest", .18 - .34 * push + .16 * dn, 0, 0); b("neck", 0); b("head", -.10 - .12 * dn)
	b("legL", lerpf(lerpf(lerpf(-.95, -1.15, up), -.42, dn), .20, push), 0, .05); b("shinL", lerpf(lerpf(1.25, .42, dn), .05, push)); b("footL", lerpf(lerpf(.25, -.15, dn), .75, push))
	b("legR", lerpf(lerpf(lerpf(-.45, .28, up), -.24, dn), .28, push), 0, -.05); b("shinR", lerpf(lerpf(lerpf(1.10, .55, up), .50, dn), .05, push)); b("footR", lerpf(lerpf(.45, -.15, dn), .75, push))
	for s in [["L", 1.0], ["R", -1.0]]:
		b("arm" + s[0], lerpf(lerpf(-.55, -.25, dn), -2.2, push) - .25 * up * s[1], 0, s[1] * lerpf(lerpf(.62, 1.15, dn), .35, push)); b("fore" + s[0], lerpf(-.75, -.45, dn)); b("grip" + s[0], -.9)


## back down: as deep into the knees as k says
func crouch(k: float) -> void:
	add("hips", .34, 0, 0, k); add("chest", .30, 0, 0, k); add("head", -.45, 0, 0, k)
	for s in [["L", 1.0], ["R", -1.0]]:
		mix("leg" + s[0], k, -1.25, 0, s[1] * .22); mix("shin" + s[0], k, 1.55); mix("foot" + s[0], k, -.62)
		mix("arm" + s[0], k, -.35, 0, s[1] * .55); mix("fore" + s[0], k, -.5)


## take it up, and stand on whatever is lowest
func settle(dt: float) -> void:
	var k := 1.0 - exp(-dt * quick)
	var kl := 1.0 - exp(-dt * maxf(quick, 34.0 * stepping))      # legs that lag behind slide over the ground
	for n in goal:
		q[n] = (q[n] as Quaternion).slerp(goal[n], kl if n in LEGS else k).normalized()
		if n != "root":
			sk.set_bone_pose_rotation(bi[n], q[n])
	var low := 99.0
	var h0: float = sk.get_bone_pose_position(bi.hips).y
	for p in POINTS:
		low = minf(low, at_y(p[0]) - p[1])
	var want: float = (h0 - low if hang < 0 or stepping < .5 else hang) if not fly else at.hips.y
	hang = -1.0
	drop = lerpf(h0, want, 1.0 - exp(-dt * 22.0))
	sk.set_bone_pose_position(bi.hips, Vector3(0, drop, 0))


# ------------------------------------------------------------ what it does. u: 0..1 while it winds up, v: 0..1 afterwards
func play(m: String, u: float, v: float, side: String, p: Vector3) -> void:
	var o := "R" if side == "L" else "L"
	var s := 1.0 if side == "L" else -1.0
	var w := smoothstep(0.0, 1.0, u) * (1.0 - smoothstep(.0, .14, v))      # wound up
	var a := smoothstep(.0, .12, v) * (1.0 - smoothstep(.55, 1.0, v))      # let go
	match m:
		"gstomp":
			mix("leg" + side, w, -1.75, 0, s * .1); mix("shin" + side, w, 1.5); mix("leg" + side, a, -.45); mix("shin" + side, a, .1)
			add("chest", -.22, 0, -s * .10, w); add("chest", .45, 0, 0, a)
			mix("arm" + o, w, -.3, 0, -s * .8); mix("arm" + side, w, .2, 0, s * .7)
		"gkick":
			mix("leg" + side, w, .95, 0, s * .1); mix("shin" + side, w, 1.35); mix("leg" + side, a, -1.45); mix("shin" + side, a, .05)
			add("chest", .25, -s * .25, 0, w); add("chest", -.35, s * .30, 0, a)
			mix("arm" + o, w, -.9, 0, -s * .4); mix("arm" + side, a, -.9, 0, s * .5)
		"gsmash":
			for k in [["L", 1.0], ["R", -1.0]]:
				mix("arm" + k[0], w, -2.9, 0, k[1] * .25); mix("fore" + k[0], w, -.75); mix("grip" + k[0], maxf(w, a), -1.4)
				reach(k[0], p + Vector3(k[1] * .45, 0, 0), a)
			add("hips", -.12, 0, 0, w); add("chest", -.35, 0, 0, w)
			add("hips", .55, 0, 0, a); add("chest", .65, 0, 0, a)
			for k in ["L", "R"]:
				mix("leg" + k, a, -1.0); mix("shin" + k, a, .95)
		"gsweep":
			add("chest", 0, s * .85, 0, w); add("chest", 0, -s * .95, 0, a); add("hips", 0, -s * .25, 0, a)
			var r := Vector3(p.x, p.y, 0)
			reach(side, Vector3(s * 4.2, clampf(p.y, 2.5, 11.5), .4), w)
			if v > 0:
				var g := lerpf(1.5, -.9, smoothstep(0, .30, v))
				reach(side, Vector3(sin(g) * s * 4.2, r.y, cos(g) * 4.2), a)
			if p.y < 4.0:
				var j := maxf(w * .6, a)
				add("hips", .5, 0, 0, j); mix("legL", j, -1.0); mix("legR", j, -1.0); mix("shinL", j, 1.0); mix("shinR", j, 1.0)
		"ggrab":
			var j := maxf(w * .8, a)
			if p.y < 4.6:
				var deep := clampf((4.8 - p.y) / 4.0, 0, 1)
				add("hips", .75 * deep, 0, 0, j); add("chest", .45 * deep, -s * .25, 0, j)
				for k in ["L", "R"]:
					mix("leg" + k, j * deep, -1.35); mix("shin" + k, j * deep, 1.35)
			else:
				add("chest", -.10, -s * .30, 0, j)
			reach(side, p + Vector3(s * .5, .9, -1.6), w * .9)
			reach(side, p, a)
			b("grip" + side, .35 if v < .10 else -1.55)
			mix("jaw", j, .35)
			look(p)
		"geat":
			var e := smoothstep(.25, .72, u)
			var mouth := spot("head", Vector3(0, .42, 1.15))
			reach(side, Vector3(s * 1.3, 6.9, 2.6).lerp(mouth, e), 1.0 if v <= 0 else 1.0 - smoothstep(.1, .6, v))
			b("grip" + side, -1.5 if v <= 0 else -.3)
			mix("jaw", 1.0, (.15 + .65 * smoothstep(.4, .8, u)) if v <= 0 else absf(sin(v * 11.0)) * .35 * (1 - v))
			mix("neck", 1.0, .10 + .18 * e); mix("head", 1.0, -.1 + .25 * e, 0, 0)
			add("chest", -.10)
		"gbite":
			add("chest", -.35, 0, 0, w); add("chest", .55, 0, 0, a); add("hips", .2, 0, 0, a)
			look(p); mix("jaw", w, .85); mix("jaw", a, .0)
			mix("arm" + side, maxf(w, a), .5, 0, s * .6); mix("arm" + o, maxf(w, a), .5, 0, -s * .6)
		"gflop":
			mix("armL", w, -2.6, 0, .5); mix("armR", w, -2.6, 0, -.5)
			for k in ["L", "R"]:
				mix("leg" + k, w, -.7); mix("shin" + k, w, 1.1)
			var f := smoothstep(0, .16, v) * (1.0 - smoothstep(.55, 1.0, v))
			mix("hips", f, 1.45); mix("chest", f, .05); mix("neck", f, -.4); mix("head", f, -.5)
			mix("armL", f, -2.5, 0, .6); mix("armR", f, -2.5, 0, -.6)
			for k in ["L", "R"]:
				mix("leg" + k, f, .05); mix("shin" + k, f, .2)
		"gcombo":
			var n := clampi(int(v * 3.0), 0, 2)
			var z := fposmod(v * 3.0, 1.0)
			var h := side if n % 2 == 0 else o
			var hs := s if n % 2 == 0 else -s
			b("gripL", -1.5); b("gripR", -1.5)
			if v <= 0:
				add("chest", -.05, s * .5, 0, w); reach(side, Vector3(s * 1.5, 7.0, -.4), w)
			elif v < .98:
				var hit := smoothstep(.0, .35, z) * (1.0 - smoothstep(.6, 1.0, z))
				add("chest", .2, -hs * .7, 0, hit); add("hips", .1, -hs * .2, 0, hit)
				reach(h, p, hit)
		"gleap":
			for k in [["L", 1.0], ["R", -1.0]]:
				mix("leg" + k[0], w, -1.55); mix("shin" + k[0], w, 2.0); mix("arm" + k[0], w, .9, 0, k[1] * .3)
			add("hips", .5, 0, 0, w)
			if v > 0 and fly:
				reach("L", p + Vector3(.5, 0, 0)); reach("R", p - Vector3(.5, 0, 0))
				b("legL", .2); b("legR", .6); b("shinL", .7); b("shinR", 1.1); mix("jaw", 1.0, .8); look(p)
		"grock":
			mix("hips", w * (1.0 - smoothstep(.55, .9, u)), .8); mix("chest", w * (1.0 - smoothstep(.55, .9, u)), .6)
			var lift := smoothstep(.55, .95, u)
			reach(side, Vector3(s * 1.2, .9, 2.4).lerp(Vector3(s * 1.9, 10.0, -1.8), lift), w)
			b("grip" + side, -1.2 if v < .06 else .2)
			add("chest", -.25 * lift, s * .5 * lift, 0, w); add("chest", .5, -s * .6, 0, a)
			reach(side, Vector3(s * .6, 7.0, 4.0), a)
		"gswat":      # something on the back of the neck
			var j := maxf(w, a)
			var z := sin(t * 11.0) * .6
			add("chest", -.05, z * .3, z * .12)
			reach(side, Vector3(s * (.5 + z * .5), 8.5, -.9), j); reach(o, Vector3(-s * (.6 - z * .5), 8.2, -.7), j * .8)
			mix("head", j, .35, z * .5, z * .3)
		"gblind":
			var j := clampf(u * 6.0, 0, 1) * (1.0 - smoothstep(.6, 1.0, v))
			var z := sin(t * 5.0) * .15
			reach("L", spot("head", Vector3(.35, .95, .95)), j); reach("R", spot("head", Vector3(-.35, .95, .95)), j)
			add("chest", .25 + z, z, 0, j); mix("neck", j, .3); mix("jaw", j, .7); add("hips", .1, 0, z, j)
		"gdown":      # a leg gives way, or both
			var j := smoothstep(0, .10, u) * (1.0 - smoothstep(.25, 1.0, v))
			if p.x > .5:      # both: on its hands and knees, and the nape where you can get at it
				mix("hips", j, 1.05); mix("chest", j, .25); mix("neck", j, .15 + sin(t * 2) * .1); mix("head", j, .2, sin(t * 1.3) * .3)
				for k in [["L", 1.0], ["R", -1.0]]:
					mix("leg" + k[0], j, -.95, 0, k[1] * .1); mix("shin" + k[0], j, 1.5); mix("foot" + k[0], j, .7)
					mix("arm" + k[0], j, -1.35 + sin(t * 2 + k[1]) * .06, 0, k[1] * .18); mix("fore" + k[0], j, -.15); mix("hand" + k[0], j, .8)
			else:
				mix("leg" + side, j, .25); mix("shin" + side, j, 1.55); mix("foot" + side, j, .7)
				mix("leg" + o, j, -1.45); mix("shin" + o, j, 1.5)
				mix("chest", j, .30, 0, 0); reach(side, Vector3(s * 2.2, .4, 1.8), j)
		"groar":
			mix("armL", w, .6, 0, .5); mix("armR", w, .6, 0, -.5); add("chest", .25, 0, 0, w)
			mix("armL", a, .5, 0, .95); mix("armR", a, .5, 0, -.95); add("chest", -.45, 0, 0, a); mix("neck", a, -.3); mix("head", a, -.35, sin(t * 30) * .03); mix("jaw", a, .95)


## the last one. k: 0 standing, 1 flat on its face (or its back)
func fall(k: float, back: bool) -> void:
	var e := k * k
	var s := -1.0 if back else 1.0
	for n in goal:
		if n != "root":
			mix(n, e, 0, 0, 0)
	mix("hips", 1.0, s * 1.48 * e)
	for g in [["L", 1.0], ["R", -1.0]]:
		mix("arm" + g[0], e, -s * .4, 0, g[1] * (.9 if back else 1.5)); mix("leg" + g[0], sin(k * PI), -.5); mix("shin" + g[0], sin(k * PI), 1.1)
	mix("head", e, 0, .7, 0); mix("jaw", e, .35)
