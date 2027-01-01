extends Node3D
## Somebody was up here before you, and one of them still is. Lander, buggy, flag and the rest stand on the moon's ground as it is right now:
## dig it away and they go flying, put the ground back and so are they.
const AT := Vector2(634, 526)      # where on the moon: a flat spot, a short walk from where most people come down
const NAME := "Commander Tumble"
const THINGS := [      # model, where, which way, how far its feet are apart
	["lander", Vector2(0, 0), -.5, 3.3], ["moonflag", Vector2(-7.2, 6.4), .35, .3], ["moonplate", Vector2(-.4, 7.4), -.25, .3],
	["moonkit", Vector2(8, 7), .2, .42], ["moonbuggy", Vector2(-12, -3), 2.4, 1.05],
	["moonbox", Vector2(10.3, 6.2), .5, .6], ["moonmirror", Vector2(6.0, 7.9), -.2, .3]]
const SPOTS := [Vector2(-6.0, 7.6), Vector2(-1.1, 9.0), Vector2(8.4, 9.2), Vector2(-9.6, -1.6), Vector2(-3.4, 4.6), Vector2(4.5, 3.5), Vector2(14, 9), Vector2(-3, 13)]
const LINES := [
	"Halt! Who goes there? Is that a hat? Where is your helmet? How are you breathing?",
	"I had a speech ready for the first step. Then the ladder broke.",
	"Back in eight days, they said. That was eight hundred years ago. Or a Tuesday. It's hard to tell up here.",
	"The others flew home. Somebody had to hold the camera.",
	"Did we win? I was hoping you'd know. I was hoping you'd know what, too.",
	"You came here by JUMPING? I came on three hundred tons of fire. Don't tell anybody at home.",
	"Best golf course there is. I hit one in my first week. It came past again this morning.",
	"Somebody keeps pulling the moon about. If you meet them, tell them I had soup on.",
	"See that down there? That's everybody. I can cover them all with my thumb. I try not to.",
	"Take the buggy for a spin, if you like. I found the key. It was in the buggy. Mind the craters, they have no sides to hold on to.",
	"I talk to the flag, mostly. Good listener. Never waves back, though.",
]
const HURT := ["HEY! That was government property!", "Home, we have a wizard.", "One giant leap. Not mine. Not on purpose.", "Do you MIND? I just raked that!", "My visor! I've only the one head!"]
const GIFT := "You look like somebody who collects things. This came down last night, very nearly on my soup. Take it."
var L
var T
var bits := []           # {n, body, home, yaw, r, y0: how high the ground was, p, B: where it is now, v, w: when it flies, lie: it has been blown over}
var man := {}
var lamp: MeshInstance3D
var say_n: Label3D
var said := 0
var given := false
var found := false
var look := 0.0
var ouch := -99.0
var chk := 0.0


func setup() -> void:
	L = get_parent()
	T = G.terrain
	visible = false
	for z in THINGS:
		var m: Node3D = G.model(z[0])
		add_child(m)
		var e := {"k": z[0], "n": m, "home": Vector2(T.MX, T.MZ) + AT + z[1], "yaw": z[2], "r": z[3], "y0": 0.0, "v": Vector3.ZERO, "w": Vector3.ZERO, "fly": false, "lie": false, "back": 0.0}
		e.y0 = _g(e.home)
		e["body"] = _solid(z[0])
		_stand(e)
		bits.append(e)
	lamp = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .09; s.height = .18; s.radial_segments = 12; s.rings = 6
	lamp.mesh = s
	var q := StandardMaterial3D.new()
	q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.albedo_color = Color(3.2, .30, .18)
	lamp.material_override = q
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamp)
	var m: Node3D = G.model("spaceman")
	m.scale = Vector3.ONE * 1.05
	add_child(m)
	man = {"n": m, "o": G.main.saga._bones(m), "p": _world(SPOTS[0]), "yaw": 0.0, "y": 0.0, "vy": 0.0, "push": Vector3.ZERO, "ph": 0.0, "go": 0.0, "up": false, "wave": 0.0, "hi": false}
	say_n = Label3D.new()
	say_n.font = G.ui.f_body
	say_n.font_size = 44
	say_n.outline_size = 16
	say_n.pixel_size = .0055
	say_n.width = 620
	say_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say_n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	say_n.modulate = Color("fff4dc")
	say_n.outline_modulate = Color("2a1838")
	say_n.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	say_n.visible = false
	add_child(say_n)


func _world(q: Vector2) -> Vector2:
	return Vector2(T.MX, T.MZ) + AT + q


func _g(p: Vector2) -> float:
	return T._h_up(p.x, p.y)


## the middle of it, on whichever side of the seam you are
func where() -> Vector3:
	var p := _world(Vector2.ZERO)
	return L._near(Vector3(p.x, _g(p), p.y))


func _solid(k: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_mask = 0
	b.collision_layer = 0
	var l := []
	match k:
		"lander":
			for z in [[.60, 1.0, 1.1], [1.9, 1.24, 2.15], [1.45, 1.8, 3.72]]:
				var c := CylinderShape3D.new()
				c.radius = z[0]; c.height = z[1]
				l.append([c, Transform3D(Basis(), Vector3(0, z[2], 0))])
			for i in 4:
				var d := Vector3.BACK.rotated(Vector3.UP, i * PI / 2)
				l.append(_rod(d * 1.85 + Vector3(0, 2.6, 0), d * 3.62 + Vector3(0, .2, 0), .14))
		"moonbuggy":
			var c := BoxShape3D.new()
			c.size = Vector3(2.0, .8, 3.0)
			l.append([c, Transform3D(Basis(), Vector3(0, .42, 0))])
		"moonflag": l.append(_rod(Vector3.ZERO, Vector3(0, 2.3, 0), .07))
		"moonplate": l.append(_rod(Vector3.ZERO, Vector3(0, .9, 0), .14))
		"moonkit": l.append(_rod(Vector3.ZERO, Vector3(0, 1.3, 0), .25))
		"moonbox": l.append(_rod(Vector3.ZERO, Vector3(0, .25, 0), .32))
		"moonmirror": l.append(_rod(Vector3.ZERO, Vector3(0, .2, 0), .3))
	for z in l:
		var s := CollisionShape3D.new()
		s.shape = z[0]
		s.transform = z[1]
		b.add_child(s)
	add_child(b)
	return b


func _rod(a: Vector3, c: Vector3, r: float) -> Array:
	var s := CapsuleShape3D.new()
	s.radius = r
	s.height = a.distance_to(c) + r * 2
	var d := (c - a).normalized()
	return [s, Transform3D(Basis(Quaternion(Vector3.UP, d)) if absf(d.y) < .999 else Basis(), (a + c) / 2)]


## on its feet, as level as the ground lets it
func _stand(e: Dictionary) -> void:
	var f = Vector2(sin(e.yaw), cos(e.yaw)) * e.r
	var s := Vector2(f.y, -f.x)
	var a := _g(e.home + f)
	var b := _g(e.home - f)
	var c := _g(e.home + s)
	var d := _g(e.home - s)
	var z := Vector3(f.x * 2, a - b, f.y * 2).normalized()
	var y := z.cross(Vector3(s.x * 2, c - d, s.y * 2).normalized()).normalized()
	e["p"] = Vector3(e.home.x, (a + b + c + d) / 4, e.home.y)
	e["B"] = Basis(y.cross(z).normalized(), y, z)
	e.fly = false
	e.lie = false
	_place(e)


## the solid part of it: on the flat map, next to you
func _place(e: Dictionary) -> void:
	e.body.global_transform = Transform3D(e.B, L._near(e.p))
	e.body.collision_layer = 1 if visible and not e.fly and e.back <= 0 and not e.get("out", false) else 0


## as the ground is drawn: bent round a ball, seen from the eye. The same sums as in ball.gdshaderinc
func _bent(p: Vector3, c: Vector3, lev: float) -> Transform3D:
	p = Vector3(p.x + roundf((c.x - p.x) / L.WIDE) * L.WIDE, p.y, p.z + roundf((c.z - p.z) / L.WIDE) * L.WIDE)
	var d := Vector2(p.x - c.x, p.z - c.z)
	var s := d.length()
	var u := d / s if s > .001 else Vector2.ZERO
	var a := minf(maxf(s - lev, 0.0) / L.R, 3.05)
	var up := Vector3(u.x * sin(a), cos(a), u.y * sin(a))
	var h: float = p.y - L.UP
	var q = u * (minf(s, lev) + sin(a) * (L.R + h))
	return Transform3D(Basis(Quaternion(Vector3.UP, up)) if a > .0001 else Basis(), Vector3(c.x + q.x, L.UP + cos(a) * (L.R + h) - L.R, c.z + q.y))


func tick(dt: float, c: Vector3, lev: float) -> void:
	if visible != L.on:
		visible = L.on
		for e in bits:
			if e.fly:
				e.fly = false
				e.lie = true
			_place(e)
	if not visible:
		return
	chk -= dt
	if chk <= 0:
		chk = .2
		for e in bits:
			_check(e)
	for e in bits:
		if e.fly:
			_fly(e, dt)
		elif e.back > 0:
			e.back -= dt
			if e.back <= 0:
				_stand(e)
				G.fx.dust(L._near(e.p), 1.2)
			else:
				e.p = e.p.lerp(Vector3(e.home.x, e.y0, e.home.y), 1.0 - exp(-dt * 5.0))
				e.B = Basis(e.B.get_rotation_quaternion().slerp(Quaternion(Vector3.UP, e.yaw), 1.0 - exp(-dt * 5.0)))
		var t := _bent(e.p, c, lev)
		e.n.global_transform = Transform3D(t.basis * e.B, t.origin)
	var l: Dictionary = bits[0]      # a light on top of it, so that somebody finds it again
	var tip: Vector3 = l.n.global_transform * Vector3(-.78, 5.80, -.74)
	lamp.global_position = tip
	lamp.scale = Vector3.ONE * clampf(tip.distance_to(c) * .035, 1.0, 9.0)
	lamp.visible = fmod(G.now, 1.8) < .9 and not l.lie and not l.fly
	_live(dt, c, lev)


## is there still something under it?
func _check(e: Dictionary) -> void:
	if e.fly or e.back > 0 or e.get("out", false):
		return
	var y := _g(Vector2(e.p.x, e.p.z))
	if e.lie:
		if absf(_g(e.home) - e.y0) < .3:      # somebody put the ground back
			e.back = 1.2
			_place(e)
		elif absf(y - float(e.get("on", y))) > .8:
			_fling(e)
	elif absf(y - e.y0) > .9:
		if e.n.global_position.distance_to(G.player.global_position) > 400.0 or G.now - float(e.get("seen", G.now)) > 1.5:      # it happened while nobody was looking
			_drop(e)
		else:
			_fling(e)
	else:
		e["seen"] = G.now
		if absf(y - float(e.get("on", e.y0))) > .04:      # the rim of somebody's hole came up under it
			_stand(e)
		e["on"] = y
		var w := _near_xz(e)
		if w != Vector2(e.body.global_position.x, e.body.global_position.z):      # you went round the moon
			_place(e)


func _near_xz(e: Dictionary) -> Vector2:
	var q: Vector3 = L._near(e.p)
	return Vector2(q.x, q.z)


## up and away from the deepest part of it. Not much holds things down up here
func _fling(e: Dictionary) -> void:
	var p := Vector2(e.p.x, e.p.z)
	var d := Vector2(_g(p + Vector2(4, 0)) - _g(p - Vector2(4, 0)), _g(p + Vector2(0, 4)) - _g(p - Vector2(0, 4)))
	d = d.normalized() if d.length() > .3 else Vector2.from_angle(e.yaw * 3.0)
	var k := .75 if e.k == "lander" else 1.0
	e.v = Vector3(d.x * 7.0, 11.0, d.y * 7.0) * k
	e.w = Vector3(d.y, .35, -d.x) * (1.3 if e.k == "lander" else 2.6)
	e.p.y = maxf(e.p.y, _g(p) + .2)
	e.fly = true
	_place(e)
	Sfx.at("rubble", L._near(e.p), 0, 1.3)


func _fly(e: Dictionary, dt: float) -> void:
	e.v.y -= L.G_UP * dt
	e.p += e.v * dt
	if e.w.length() > .01:
		e.B = (Basis(e.w.normalized(), e.w.length() * dt) * e.B).orthonormalized()
	var y := _g(Vector2(e.p.x, e.p.z))
	if e.p.y < y + .1 and e.v.y < 0:
		G.fx.dust(L._near(Vector3(e.p.x, y, e.p.z)), 2.0 if e.k == "lander" else .9)
		Sfx.at("rubble", L._near(e.p), -5, 1.0 if e.k == "lander" else 1.5)
		if e.v.y < -3.0:
			e.p.y = y + .1
			e.v = Vector3(e.v.x * .45, -e.v.y * .30, e.v.z * .45)
			e.w *= .5
		else:
			_drop(e)


## on its side, half in the dust
func _drop(e: Dictionary) -> void:
	var p := Vector2(e.p.x, e.p.z)
	var y := _g(p)
	var nrm := Vector3(_g(p - Vector2(1.5, 0)) - _g(p + Vector2(1.5, 0)), 3.0, _g(p - Vector2(0, 1.5)) - _g(p + Vector2(0, 1.5))).normalized()
	var tip: float = {"lander": 1.25, "moonbuggy": PI}.get(e.k, 1.5)
	e.B = Basis(Quaternion(Vector3.UP, nrm)) * Basis(Vector3.UP, e.yaw * 2.3) * Basis(Vector3.RIGHT, tip)
	e.p = Vector3(p.x, y + {"lander": 1.9, "moonbuggy": 1.15}.get(e.k, .12), p.y)
	e["on"] = y
	e.fly = false
	e.lie = true
	_place(e)


## something went off up here, this wide
func blast(p: Vector3, r: float) -> void:
	if not L.on or man.is_empty():
		return
	var d: Vector3 = L._near(Vector3(man.p.x, 0, man.p.y)) - L._near(p)
	d.y = 0
	if d.length() > r * 1.5 + 1.5 or man.up or G.now - ouch < 1.0:
		return
	ouch = G.now
	look = 0.0
	man.up = true
	man.vy = clampf(4.0 + r * .5, 5.0, 11.0)
	man.push = (d.normalized() if d.length() > .2 else Vector3.RIGHT) * clampf(r * .5, 2.0, 6.0)


## the buggy, as long as it stands on its wheels and nobody is in it
func _car() -> Dictionary:
	for e in bits:
		if e.k == "moonbuggy":
			return e
	return {}


func at_buggy(p: Vector3) -> bool:
	var e := _car()
	return visible and not e.fly and not e.lie and e.back <= 0 and not e.get("out", false) and L._near(e.p).distance_to(p) < 3.2


func drive() -> void:
	var e := _car()
	var P = G.player
	P.global_position = L._near(e.p) + Vector3(0, .1, 0)
	P.yaw = float(e.yaw) - PI
	P.vel = Vector3.ZERO
	P.steed.call_up("buggy", 90000)
	gone([1])
	G.net.tell("saga", ["buggy", 1])


## left here
func park(p: Vector3, yaw: float) -> void:
	gone([0, p, yaw])
	G.net.tell("saga", ["buggy", 0, p, yaw])


func gone(a: Array) -> void:
	var e := _car()
	e["out"] = int(a[0]) == 1
	if not e.out and a.size() > 2 and a[1] is Vector3 and a[1].is_finite():
		e.home = Vector2(a[1].x, a[1].z)
		e.yaw = float(a[2])
		e.y0 = _g(e.home)
		e["on"] = e.y0
		_stand(e)
	e.n.visible = not e.out
	_place(e)


func near(p: Vector3) -> bool:
	return visible and not man.up and _here().distance_to(p) < 3.4


func _here() -> Vector3:
	return L._near(Vector3(man.p.x, _g(man.p) + man.y, man.p.y))


func talk() -> void:
	if said == 4 and not given:
		given = true
		say(GIFT, 5.5)
		G.add_ing("starshard", 1)
	else:
		say(LINES[said] if said < LINES.size() else LINES.pick_random(), 5.5)
		said += 1


func say(s: String, sec := 4.5) -> void:
	say_n.text = s
	look = sec
	Sfx.at("voice", _here(), -4, .72)


## where he thinks he has something to do. Everybody's clock agrees on it
func _errand() -> int:
	return int(rand_from_seed(int(floor(G.main.saga.moment() * 36.0)) + 11)[0] % SPOTS.size())


func _live(dt: float, c: Vector3, lev: float) -> void:
	var P: Vector3 = G.player.global_position
	var me := _here()
	var far := me.distance_to(P)
	look = maxf(0.0, look - dt)
	say_n.visible = look > 0 and far < 60.0
	if not found and far < 30.0:
		found = true
		G.ui.toast("An old landing place. Somebody is still here", Color("ffd38a"))
	if far < 22.0 and not man.hi and not man.up:
		man.hi = true
		man.wave = 2.6
	elif far > 90.0:
		man.hi = false
	man.wave = maxf(0.0, man.wave - dt)
	var busy: bool = far < 5.0 or look > 0 and far < 12.0 or man.wave > 0
	var to: Vector2 = _world(SPOTS[_errand()]) - man.p
	var k := _errand()
	if man.up:
		man.vy -= L.G_UP * dt
		man.y += man.vy * dt
		var was := _g(man.p)
		man.p += Vector2(man.push.x, man.push.z) * dt
		man.y += was - _g(man.p)
		if man.y <= 0 and man.vy < 0:
			man.y = 0.0
			man.up = false
			G.fx.dust(_here(), .7)
			if far < 60.0:
				say(HURT.pick_random(), 4.0)
	elif not busy and to.length() > .7:
		man.go = minf(1.0, man.go + dt * 2.0)
		var d := to.normalized()
		for e in bits:      # round things, not through them
			var a: Vector2 = man.p - Vector2(e.p.x, e.p.z)
			var rr: float = {"lander": 4.6, "moonbuggy": 2.4}.get(e.k, .9)
			if a.length() < rr and not e.fly and a.dot(d) < 0:
				var s := Vector2(-a.y, a.x).normalized()
				d = (s * signf(s.dot(d) + .01) + a.normalized() * .35).normalized()
		man.yaw = lerp_angle(man.yaw, atan2(d.x, d.y), 1.0 - exp(-dt * 4.0))
		man.ph += dt * 1.15
		man.p += Vector2(sin(man.yaw), cos(man.yaw)) * man.go * 1.9 * dt
		man.y = absf(sin(man.ph * PI)) * .42 * man.go
	else:
		man.go = maxf(0.0, man.go - dt * 3.0)
		man.y = move_toward(man.y, 0.0, dt * 1.2)
		var t := Vector2(P.x - me.x, P.z - me.z) if busy else Vector2.ZERO
		if not busy and k < 4:      # looks at what he is standing at
			var e: Dictionary = bits[[1, 2, 3, 4][k]]
			t = Vector2(e.p.x, e.p.z) - man.p
		if t.length() > .3:
			man.yaw = lerp_angle(man.yaw, atan2(t.x, t.y), 1.0 - exp(-dt * 5.0))
	_pose(busy, k, to.length() <= .8)
	var q := _bent(Vector3(man.p.x, _g(man.p) + man.y, man.p.y), c, lev)
	var spin: float = man.vy * .25 if man.up else 0.0
	man.n.global_transform = Transform3D(q.basis * Basis(Vector3.UP, man.yaw) * Basis(Vector3.RIGHT, spin) * Basis.from_scale(Vector3.ONE * 1.05), q.origin)
	say_n.global_position = q.origin + q.basis.y * 2.15


func _pose(busy: bool, k: int, there: bool) -> void:
	var S = G.main.saga
	var o: Dictionary = man.o
	var t: float = G.now
	var g: float = man.go
	var s := sin(man.ph * PI)      # from one foot to the other, and a long time in the air between
	if man.up:
		for n in [["L", 1.0], ["R", -1.0]]:
			S._b(o, "arm" + n[0], sin(t * 9.0 + n[1]) * .7, 0, n[1] * 1.9); S._b(o, "fore" + n[0], -.4)
			S._b(o, "leg" + n[0], sin(t * 7.0 + n[1] * 1.5) * .6); S._b(o, "shin" + n[0], .6)
		S._b(o, "chest", .1); S._b(o, "head", -.15)
		return
	S._b(o, "legL", -.55 * s * g); S._b(o, "legR", .55 * s * g)
	S._b(o, "shinL", (.25 + maxf(0, s) * .7) * g); S._b(o, "shinR", (.25 + maxf(0, -s) * .7) * g)
	S._b(o, "footL", -.10 * g); S._b(o, "footR", -.10 * g)
	S._b(o, "hips", .08 * g); S._b(o, "chest", .10 * g + sin(t * 1.5) * .02)
	var br := sin(t * 1.5) * .04
	var al := Vector3(.45 * s * g - .12, 0, .28 + br + .25 * g)
	var ar := Vector3(-.45 * s * g - .12, 0, -.28 - br - .25 * g)
	var fl := Vector3(-.45, 0, 0)
	var fr := Vector3(-.45, 0, 0)
	var hd := Vector3(sin(t * .7) * .05, sin(t * .45) * .22, 0)
	if man.wave > 0:
		ar = Vector3(0, 0, -2.5)
		fr = Vector3(0, 0, sin(t * 9.0) * .45)
		hd = Vector3.ZERO
	elif look > 0:      # he talks with his hands. Nobody can see his face
		al = Vector3(-.55 + sin(t * 3.1) * .25, 0, .35)
		ar = Vector3(-.65 + sin(t * 3.7 + 1.0) * .3, 0, -.35)
		fl = Vector3(-.8 + sin(t * 4.3) * .3, 0, 0)
		fr = Vector3(-.9 + sin(t * 3.9) * .3, 0, 0)
		hd = Vector3(sin(t * 4.0) * .07, sin(t * 2.2) * .12, 0)
	elif there and not busy and g < .1 and k == 0:      # at the flag one salutes
		ar = Vector3(-.9, 0, -1.35)
		fr = Vector3(-.5, 0, 2.0)
		hd = Vector3(-.06, 0, 0)
	elif there and not busy and g < .1 and k in [6, 7]:      # and sometimes one only looks home
		hd = Vector3(-.45, sin(t * .3) * .1, 0)
	S._b(o, "armL", al.x, al.y, al.z); S._b(o, "armR", ar.x, ar.y, ar.z)
	S._b(o, "foreL", fl.x, fl.y, fl.z); S._b(o, "foreR", fr.x, fr.y, fr.z)
	S._b(o, "head", hd.x, hd.y, hd.z)
