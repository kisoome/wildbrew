extends RefCounted
## The island behind the walls: three rings of them, fifty metres high, a half-round town before every gate, the capital in the middle,
## farms in between, and one town where something has come through.
const D3 := PI / 180.0
const WHITE := Color(1, 1, 1)
const DIRS := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
const ANG := [-90.0, 0.0, 90.0, 180.0]
const RIV := [1.0, 1.0, -1.0, -1.0]      # on which side of the road the river runs, as an angle
const HIGH := 50.0
const NAMES := {"ward_n1": "Northwatch", "ward_e1": "Eastholm", "ward_s1": "Southfall", "ward_w1": "Westmere", "ward_n2": "Alderwick", "ward_e2": "Karrow", "ward_s2": "Trothe", "ward_w2": "Brackwater", "ward_n3": "Crownhill", "ward_e3": "Silverford", "ward_s3": "Kingsgate", "ward_w3": "Oldmint"}
var S
var W
var T
var B
var I: Dictionary
var C: Vector3
var Y0 := 3.5
var rng := RandomNumberGenerator.new()
var cols := []           # of the stretch of wall being built: [middle, turn, how wide, what]


func _init(sites) -> void:
	S = sites
	W = S.W
	T = S.T
	B = S.B
	I = T.info.isle
	C = Vector3(I.at[0], 0, I.at[1])
	Y0 = float(I.y) - .5
	rng.seed = 9053


func build() -> void:
	for t in I.towns:
		W.spots[t[0]] = S.at(t[1], t[2])
	for h in I.ham:
		W.spots[h[0]] = S.at(h[1], h[2])
	W.spots["highward"] = S.at(C.x, C.z + 78)
	_walls()
	_homes()
	_special()
	_country()


# ------------------------------------------------------------ the walls
func _walls() -> void:
	for k in 3:
		var R := float(I.rings[k][0])
		var l := []
		for i in 4:
			var lost: bool = k == 0 and i == 2
			l.append_array(_gate(C, R, i, "ring_gone" if lost else ("gate" if k < 2 else "gate_in")))
		_round(C, R, l, 0.0, TAU)
		var r := float(I.rings[k][1])
		for i in 4:
			var c: Vector3 = C + DIRS[i] * R
			var g := _gate(c, r, i, "gone" if k == 0 and i == 2 else "gate")
			var far := acos(-r / (2.0 * R)) - 2.5 / r
			_round(c, r, g, ANG[i] * D3 - far, ANG[i] * D3 + far)


## the columns that have to stand exactly where they do: the way through and the two arches over the water. [from, to, what], as angles
func _gate(_c: Vector3, R: float, i: int, what: String) -> Array:
	var l := []
	for q in [[-7.0, 7.0, what], [7.0, 20.0, "torn" if what == "gone" else "wall"], [20.0, 34.0, "river"], [34.0, 48.0, "river"]]:
		var a: float = ANG[i] * D3 + asin(q[0] / R) * RIV[i]
		var b: float = ANG[i] * D3 + asin(q[1] / R) * RIV[i]
		l.append([minf(a, b), maxf(a, b), q[2]])
	return l


func _round(c: Vector3, R: float, fixed: Array, from: float, to: float) -> void:
	var whole := to - from > TAU - .01
	for q in fixed:
		while q[0] < from - .0001:
			q[0] += TAU
			q[1] += TAU
		while q[0] >= from + TAU:
			q[0] -= TAU
			q[1] -= TAU
	fixed.sort_custom(func(a, b): return a[0] < b[0])
	var l := []
	var a: float = fixed[0][0] if whole else from
	var end: float = a + TAU if whole else to
	var n := 0
	while a < end - .0005:
		if n < fixed.size():
			var q: Array = fixed[n]
			_fill(l, a, q[0], R)
			l.append([q[0], q[1], q[2]])
			a = q[1]
			n += 1
		else:
			_fill(l, a, end, R)
			a = end
	# seven columns to a building
	var at_ := 0
	while at_ < l.size():
		var m := mini(7, l.size() - at_)
		if l.size() - at_ - m < 3:
			m = l.size() - at_
		_stretch(c, R, l.slice(at_, at_ + m))
		at_ += m


func _fill(l: Array, a: float, b: float, R: float) -> void:
	if b - a < .0005:
		return
	var n := maxi(1, roundi((b - a) * R / (14.0 if R > 200 else 9.0)))
	for i in n:
		l.append([a + (b - a) * i / n, a + (b - a) * (i + 1) / n, "wall"])


func _stretch(c: Vector3, R: float, l: Array) -> void:
	var am: float = (l[0][0] + l[-1][1]) * .5
	var b: Dictionary = B._new(c + Vector3(cos(am) * R, float(I.y), sin(am) * R), "ward", 60)
	var tall := []
	for q in l:
		var a: float = (q[0] + q[1]) * .5
		var h: float = (q[1] - q[0]) * .5
		var out := Vector3(cos(a), 0, sin(a))
		var Q := Basis(Vector3.UP, atan2(out.x, out.z))
		var m := c + out * R * cos(h)
		var sx := (R + 5.0) * tan(h) / 7.0
		var v := rng.randf_range(.95, 1.04)
		var col := Color(v, v * rng.randf_range(.985, 1.0), v * rng.randf_range(.96, 1.0))
		var way: bool = q[2] in ["gate", "gate_in", "river"]
		var low := 2 if way or q[2] in ["gone", "ring_gone"] else 0
		if way:
			B._pc(b, "wd_arch", Transform3D(Q * Basis.from_scale(Vector3(sx, 1, 1)), m + Vector3(0, Y0 + 16.0, 0)), Vector3(7.0 * sx, 3.8, 4.4), col)
		if q[2] == "gone":
			low = 3
		elif q[2] == "torn":
			low = 1
		if q[2] in ["gone", "torn", "ring_gone"]:
			_teeth(b, m, Q, 7.0 * sx, low * 10.0, col, q[2] == "gone")
		for i in range(low, 5):
			B._pc(b, "wd_block", Transform3D(Q * Basis.from_scale(Vector3(sx, 1, 1)), m + Vector3(0, Y0 + 5.0 + i * 10.0, 0)), Vector3(7.0 * sx, 5.0, 5.0), col)
		tall.append([Transform3D(Q * Basis.from_scale(Vector3(sx, 5.0 - low, 1)), m + Vector3(0, Y0 + (5.0 + low) * 5.0, 0)), col])
		for e in [0, 1]:
			B._pc(b, "wd_top", Transform3D(Q * Basis(Vector3.UP, PI * e) * Basis.from_scale(Vector3(sx if e == 0 else sx * (R - 5.0) / (R + 5.0), 1, 1)), m + Q * Vector3(0, Y0 + HIGH + .65, 4.9 * (1 - e * 2))), Vector3(7.0 * sx, 1.2, .42), col)
		if q[2] in ["gate", "gate_in"]:
			for e in [0, 1]:
				B._pc(b, "wd_crest", Transform3D(Q * Basis(Vector3.UP, PI * e) * Basis.from_scale(Vector3.ONE * 1.9), m + Q * Vector3(0, Y0 + 29.0, 5.3 * (1 - e * 2))), Vector3(5.4, 5.4, .5), WHITE)
			_dress_gate(m, Q)
		elif q[2] in ["gone", "ring_gone"]:
			_breach(m, Q, q[2] == "gone")
	B._finish(b, 0.0)
	B.whole(b, tall)


## nothing breaks in a straight line
func _teeth(b: Dictionary, m: Vector3, Q: Basis, w: float, high: float, col: Color, wide: bool) -> void:
	var bit := func(x: float, y: float, hx: float, hy: float) -> void:
		var z := Vector3(hx / 7.0, hy / 5.0, rng.randf_range(.55, .96))
		B._pc(b, "wd_block", Transform3D(Q * Basis(Vector3.BACK, rng.randf_range(-.16, .16)) * Basis.from_scale(z), m + Q * Vector3(x, Y0 + y, rng.randf_range(-.5, .5))), Vector3(hx, hy, 5.0 * z.z), col * rng.randf_range(.9, 1.0))
	for e in [-1.0, 1.0]:
		var y := 0.0
		while y < high:
			var h := rng.randf_range(1.6, 3.4)
			var x := rng.randf_range(.3, 2.6) * (1.0 if wide else .7) * (1.0 + .5 * y / high)
			bit.call(e * (w - x + .3), y + h, x + .5, h + .25)
			y += h * 2.0
	var x := -w
	while x < w:
		var h := rng.randf_range(.9, 2.4)
		var t := rng.randf_range(.4, 3.2)
		bit.call(x + h, high - t + .3, h + .25, t + .3)
		x += h * 2.0


## what stands about at a gate
func _dress_gate(m: Vector3, Q: Basis) -> void:
	var ry := Q.get_euler().y
	for e in [-1, 1]:
		for f in [-1, 1]:
			var p: Vector3 = m + Q * Vector3(e * 8.8, 0, f * 6.4)
			if T.h(p.x, p.z) > 2.5:
				S.P("banner", p, 1.9, ry + (PI if f < 0 else 0.0))
			p = m + Q * Vector3(e * 9.4, 0, f * 11.5)
			if T.h(p.x, p.z) > 2.5 and e < 0:
				S.fire_bowl(T.at(p), 1.2)
	W.gates.append([S.at(m.x, m.z), ry])


## what is left of one
func _breach(m: Vector3, Q: Basis, big: bool) -> void:
	var b: Dictionary = B._new(T.at(m), "rubble", 60)
	for i in (46 if big else 24):
		var v := rng.randf()
		var s := lerpf(.55, .10, pow(v, .6))
		var out := rng.randf_range(4.0, 42.0) * (1.0 if rng.randf() < .3 else -1.0)
		var p: Vector3 = m + Q * Vector3(rng.randf_range(-1, 1) * (9.0 + absf(out) * .45), 0, out)
		if absf((Q.inverse() * (p - m)).x) < 3.4 + s * 6.0:      # one can still get through
			p += Q * Vector3(signf(rng.randf() - .5) * (4.0 + s * 9.0), 0, 0)
		p = T.at(p)
		var k := Basis.from_euler(Vector3(rng.randf_range(-.7, .7), rng.randf() * TAU, rng.randf_range(-.7, .7)))
		var z := Vector3(s * rng.randf_range(.5, 1.0), s * rng.randf_range(.6, 1.0), s * rng.randf_range(.6, 1.1))
		B._pc(b, "wd_block", Transform3D(k * Basis.from_scale(z), p + Vector3(0, s * 2.4, 0)), Vector3(7, 5, 5) * z * .94, Color(.86, .84, .82) * rng.randf_range(.85, 1.0))
	B._finish(b, 900.0)


# ------------------------------------------------------------ the houses
func _homes() -> void:
	var P: Callable = S.town.paint
	var red: Color = P.call("d0553c")
	var red2: Color = P.call("b8452f")
	var rust: Color = P.call("dd7a48")
	var wine: Color = P.call("9c3f38")
	var slate: Color = P.call("6a7d9c")
	var cream := Color(1.06, 1.0, .88)
	var white := Color(1.12, 1.08, 1.0)
	var ochre := Color(1.12, .94, .70)
	var rose := Color(1.10, .88, .78)
	var K := {
		"a": ["timber", 4, {"rt": red, "wt": cream, "steep": 1.45, "dorm": true}], "b": ["timber", 3, {"rt": rust, "wt": white, "steep": 1.3, "awn": Color(1, 1, 1)}],
		"c": ["timber", 3, {"rt": red2, "wt": ochre, "steep": 1.2}], "d": ["timber", 4, {"rt": red, "wt": white, "steep": 1.2, "dorm": true}],
		"e": ["stone", 3, {"rt": wine, "wt": white, "lt": Color(.9, .86, .84), "steep": 1.3, "dorm": true}], "f": ["timber", 3, {"rt": wine, "wt": rose, "steep": 1.6}],
		"g": ["timber", 4, {"rt": red2, "wt": cream, "steep": 1.35}], "h": ["timber", 3, {"rt": red, "wt": ochre, "steep": 1.4, "dorm": true}],
		"i": ["stone", 4, {"rt": red2, "wt": cream, "steep": 1.5}], "j": ["timber", 3, {"rt": rust, "wt": cream, "steep": 1.25, "awn": Color(.7, 1.1, .8)}],
		"k": ["stone", 3, {"rt": rust, "wt": ochre, "steep": 1.4, "dorm": true}], "l": ["timber", 4, {"rt": wine, "wt": white, "steep": 1.25, "dorm": true}],
		"m": ["stone", 5, {"rt": slate, "wt": Color(1.22, 1.16, 1.04), "steep": 1.35, "dorm": true}], "n": ["timber", 5, {"rt": red, "wt": white, "steep": 1.3, "dorm": true}],
		"o": ["stone", 4, {"rt": red2, "wt": Color(1.2, 1.1, .94), "steep": 1.4, "dorm": true}], "p": ["timber", 5, {"rt": slate, "wt": cream, "steep": 1.55}],
		"q": ["stone", 5, {"rt": slate, "wt": Color(1.2, 1.12, 1.02), "steep": 1.3, "dorm": true}],
		"r": ["thatch", 1, {"wt": cream}], "s": ["thatch", 1, {"wt": ochre}], "t": ["thatch", 2, {"wt": cream}],
		"u": ["timber", 3, {"rt": wine, "wt": Color(.86, .80, .72), "steep": 1.3, "chim": false, "cut": func(x, z): return 3.2 + (x + .5) * 9.0 + sin(z * 9.0) * 1.3}],
		"v": ["timber", 3, {"rt": red2, "wt": Color(.84, .80, .76), "steep": 1.4, "chim": false, "cut": func(x, z): return 2.4 + (z + .5) * 8.0 + sin(x * 11.0) * 1.2}],
		"w": ["stone", 4, {"rt": wine, "wt": Color(.88, .84, .80), "steep": 1.2, "chim": false, "cut": func(x, z): return 4.0 + absf(x) * 14.0 + sin(z * 7.0) * 1.5}],
		"x": ["stone", 3, {"rt": wine, "wt": Color(.84, .82, .80), "chim": false, "cut": func(x, z): return 1.7 + maxf(0.0, x - z) * 7.0 + sin(x * 13.0 + z * 8.0)}],
		"y": ["thatch", 1, {"wt": Color(.80, .76, .70), "chim": false, "cut": func(x, z): return 1.2 + (x + .5) * 3.4 + sin(z * 9.0)}],
		"z": ["stone", 1, {"rt": wine, "wt": Color(.80, .78, .76), "chim": false, "cut": func(x, z): return 1.0 + (z + .5) * 3.0 + sin(x * 9.0)}]}
	for h in I.homes:
		var k: String = h[0]
		var d: Array = I.house[k]
		var p: Vector3 = S.at(h[1], h[2])
		if B.row.kinds.has(k):
			var Q := Basis(Vector3.UP, h[3])
			for x in [-.5, .5]:
				for z in [-.5, .5]:
					var g := p + Q * Vector3(x * d[0], 0, z * d[1])
					p.y = maxf(p.y, T.h(g.x, g.z) - .25)
			B.row.copy(k, p, h[3])
		else:
			S.town.house(p, h[3], K[k][0], d[0], d[1], K[k][1], (K[k][2] as Dictionary).merged({"first": k, "foot": 2}))


# ------------------------------------------------------------ what there is only one of
func _special() -> void:
	var town = S.town
	var n := 0
	for q in I.special:
		var p: Vector3 = S.at(q[1], q[2])
		var ry: float = q[3]
		var Q := Basis(Vector3.UP, ry)
		var lost: bool = q[4] == "ward_s1"
		var pale := Color(1.16, 1.10, .98) if not lost else Color(.92, .88, .84)
		n += 1
		match q[0]:
			"church":
				town.house(p + Q * Vector3(0, 0, -2), ry, "stone", 10, 16, 3, {"rt": town.SLATE, "wt": pale, "steep": 1.7, "chim": false, "foot": 1})
				town.turret(p + Q * Vector3(0, 0, 8.6), 2.7, 15 if not lost else 9, {"wt": pale, "cap": "q_cone" if not lost else "", "high": 13.0, "rt": town.SLATE, "ry": ry, "win": "t_win"})
				for e in [-1, 1]:
					town.turret(p + Q * Vector3(e * 5.6, 0, 6.4), 1.3, 9, {"wt": pale, "cap": "q_cone" if not lost else "", "high": 5.0, "rt": town.SLATE, "ry": ry, "door": false, "win": ""})
			"fountain":
				S.P("fountain", p, 1.25)
				for i in 4:
					var a := ry + i * PI / 2 + PI / 4
					S.P("bench", p + Vector3(sin(a), 0, cos(a)) * 5.4, 1.0, a + PI)
				S.lamp(p + Q * Vector3(5.5, 0, 0)); S.lamp(p + Q * Vector3(-5.5, 0, 0))
			"barracks":
				town.house(p, ry, "stone", 18, 8, 3, {"rt": town.SLATE, "wt": pale, "lt": Color(.9, .88, .9), "steep": 1.2, "dorm": true, "foot": 1})
				for e in [-1, 1]:
					town.turret(p + Q * Vector3(e * 10.6, 0, 2.6), 2.1, 9, {"wt": pale, "cap": "q_cone", "high": 5.5, "rt": town.SLATE, "ry": ry})
					S.P("banner", p + Q * Vector3(e * 3.4, 0, 6.0), 1.4, ry)
					S.P("crate", p + Q * Vector3(e * 7.4, 0, 6.4), 1.0, ry + e)
				S.P("knight", p + Q * Vector3(6.0, 0, 7.4), .6, ry)
			"tower":
				town.turret(p, 2.6, [15, 18, 13, 20][n % 4], {"wt": pale if n % 2 else Color(1.1, .98, .84), "cap": "q_cone", "high": 8.5, "rt": [town.RED, town.SLATE, town.RED][n % 3], "ry": ry, "win": "t_win"})
			"market":
				for i in 5:
					var a := i * TAU / 5 + .3
					S.P(["stall_0", "stall_1"][i % 2], p + Vector3(cos(a), 0, sin(a)) * 5.2, 1.0, atan2(-cos(a), -sin(a)))
					S.P(["crate", "barrel", "pots"][i % 3], p + Vector3(cos(a + .6), 0, sin(a + .6)) * 5.6, 1.0, a)
				S.lamp(p)
			"crane": _crane(p, Q)
			"bridge":
				var f := Q * Vector3(0, 0, 1)
				B.bridge(S.at(p.x - f.x * 11.5, p.z - f.z * 11.5), S.at(p.x + f.x * 11.5, p.z + f.z * 11.5), false)
				for e in [-1, 1]:
					S.lamp(p + f * 12.4 * e + Q * Vector3(2.6, 0, 0))
			"castle": _castle(p)
			"opera":
				town.turret(p, 10.5, 9, {"wt": Color(1.22, 1.12, .96), "cap": "q_dome", "high": 9.5, "wide": .95, "rt": town.TEAL, "ry": ry, "win": "t_win"})
				B.hall(p + Q * Vector3(0, 0, 13.0), ry, 5, 2, 3.4, 5.4, Color(1.2, 1.12, .98), 0.0, true)
			"garden":
				for i in 9:
					var a := i * TAU / 9 + n
					var r := 7.0 + 5.0 * (i % 2)
					var g := p + Vector3(cos(a), 0, sin(a)) * r
					S.P(["tree_blossom", "planter", "birch", "bench"][i % 4], g, .9 if i % 4 != 1 else 1.0, atan2(-cos(a), -sin(a)))
				S.P("statue", p, 1.6, ry)
			"mill":
				B.tower(p, 3.2, 14, true)
				S.P("haybale", p + Vector3(5.5, 0, 1)); S.P("haybale", p + Vector3(5.0, 0, 3), 1.0, 1.0); S.P("barrel", p + Vector3(-4.4, 0, 2))
			"oldmill":
				B.tower(p, 3.2, 11, false, false, Color(1.02, .96, .86))


## what they lift things onto the wall with
func _crane(p: Vector3, Q: Basis) -> void:
	var b: Dictionary = B._new(p, "wall", 60)
	var R := Transform3D(Q, p)
	var c := Color(1.0, .94, .84)
	for e in [-1, 1]:
		for f in [-1, 1]:
			for i in 9:
				S.town._beam(b, R, Vector3(e * 1.5, 3.0 + i * 6.0, f * 1.5), true, 6.1, .24, c)
	for i in 11:
		var y := 1.2 + i * 5.0
		for s in 4:
			var q := Basis(Vector3.UP, s * PI / 2)
			S.town._beam(b, R, q * Vector3(0, y, 1.5), false, 3.3, .18, c, s * PI / 2)
			B._pc(b, "p_beam", R * Transform3D(q * Basis(Vector3.BACK, (.99 if (i + s) % 2 else -.99)) * Basis.from_scale(Vector3(5.6, 1.1, 1.1)), q * Vector3(0, y + 2.5, 1.5)), Vector3(2.8, .12, .12), c)
	for i in 4:
		for e in [-1, 1]:
			S.town._beam(b, R, Vector3(e * .7, 54.0, 6.0 - i * 4.2), false, 4.4, .24, c, PI / 2)
	S.town._beam(b, R, Vector3(0, 30.0, 7.4), true, 47.0, .05, Color(.5, .42, .36))
	for s in 3:
		S.town._beam(b, R, Vector3(0, 6.2, 6.4 + s), false, 3.2, .2, c)
	B._finish(b, 900.0)
	S.P("crate", p + Q * Vector3(3.4, 0, 2.0)); S.P("crate", p + Q * Vector3(3.2, 0, .6), 1.2, .6); S.P("barrel", p + Q * Vector3(-3.2, 0, 1.6))


func _castle(k: Vector3) -> void:
	var town = S.town
	var pale := Color(1.26, 1.20, 1.08)
	var o := {"wt": pale, "lt": Color(1.0, .96, .92), "rt": town.SLATE, "chim": false, "dorm": true, "foot": 1}
	var tw := func(x: float, z: float, r: float, rows: int, high: float) -> void:
		town.turret(k + Vector3(x, 0, z), r, rows, {"wt": pale, "cap": "q_cone", "high": high, "rt": town.SLATE, "ry": 0.0, "win": "t_win", "door": false})
	# the great house, and two wings
	town.house(k + Vector3(0, 0, -12), 0.0, "stone", 20, 14, 7, o.merged({"steep": 1.5}))
	for e in [-1, 1]:
		town.house(k + Vector3(e * 17, 0, -8), 0.0, "stone", 12, 10, 5, o.merged({"steep": 1.3}))
		town.house(k + Vector3(e * 27.5, 0, 8), e * -PI / 2, "stone", 16, 8, 4, o.merged({"steep": 1.3}))
		tw.call(e * 11.0, -3.6, 2.6, 21, 13.0)
		tw.call(e * 24.6, -2.0, 2.4, 15, 10.0)
		tw.call(e * 27.6, 19.0, 2.8, 13, 10.0)
		tw.call(e * 10.4, -20.0, 3.0, 24, 15.0)
		# the wall of the yard
		town.rampart(k + Vector3(e * 25, 0, 21.0), k + Vector3(e * 6.6, 0, 24.0), 4, pale)
		tw.call(e * 5.6, 24.4, 2.2, 9, 7.0)
		for i in 3:
			S.P("knight" if i == 0 else "planter", k + Vector3(e * (4.8 + i * 3.4), 0, -3.2 + (1.0 if i else 0.0)), .7 if i == 0 else 1.1, 0.0)
		S.P("flagpole", k + Vector3(e * 8, 0, 29), 1.5, .3)
		S.P("statue", k + Vector3(e * 11, 0, 10), 1.6, e * -PI / 2)
		S.fire_bowl(S.at(k.x + e * 5.0, k.z + 30.0), 1.2)
	town.turret(k + Vector3(0, 0, -24), 4.4, 30, {"wt": pale, "cap": "q_cone", "high": 20.0, "rt": town.SLATE, "ry": PI, "win": "t_win"})
	B.arch(k + Vector3(0, 0, 24.4), 0.0, 7.0, 4.2, pale, 2.0)
	S.P("fountain", k + Vector3(0, 0, 9), 1.3)
	# up the hill from the square
	var a: Vector3 = S.at(k.x, k.z + 74)
	var up: Vector3 = S.at(k.x, k.z + 47)
	for i in 4:
		for e in [-1, 1]:
			S.lamp(a.lerp(up, i / 3.0) + Vector3(e * 4.6, 0, 0))
	var bl: OmniLight3D = S.light(k + Vector3(0, 52, -24), Color("ffd890"), 34, true, 3.0)
	bl.distance_fade_begin = 400


# ------------------------------------------------------------ out in the country
func _country() -> void:
	for f in I.fields:
		var inside: bool = Vector2(f[0] - C.x, f[1] - C.z).length() < I.rings[1][0]
		W.crops.append([S.at(f[0], f[1]), f[4], f[2] - 1.5, f[3] - 1.5, f[5], 1.0 if inside else .4])
		if inside:
			S.P("scarecrow", Vector3(f[0], 0, f[1]), 1.0, f[4] + rng.randf_range(-.4, .4))
	for h in I.ham:
		var c: Vector3 = S.at(h[1], h[2])
		match h[4]:
			"farm":
				S.P("well", c, 1.0, .4)
				var p: Vector3 = S.ring(c, rng.randf() * 360, h[3] * .55)
				if W.push_out(p, 5.0).distance_to(p) < .1 and not B.list.any(func(b): return b.p.distance_to(p) < 13.0):
					S.town.pen(p, 11, 9, rng.randf() * TAU, [["cow", "cow", "pig"], ["sheep", "sheep", "pig"], ["horse", "horse", "cow"]][rng.randi() % 3])
				S.lamp(S.ring(c, 200, 4))
			"lost":
				S.P("well", c, 1.0, .9)
			"port": _port(c)
			"keep": _keep(c)
			"hill":
				W.add_prop("tree_ancient", c - Vector3(0, .5, 0), 1.9, 1.1)
				S.P("bench", c + Vector3(7, 0, 5), 1.2, .6)
				S.P("campfire", c + Vector3(9, 0, -6)); S.P("log", c + Vector3(11, 0, -6), 1.0, 1.4)
			"camp":
				S.P("campfire", c)
				for i in 3:
					S.P("woodpile", S.ring(c, i * 50.0 + 20.0, 6.0), 1.0, i * 1.0)


## where the ferry ties up
func _port(c: Vector3) -> void:
	for i in 3:
		var q := c + Vector3((i - 1) * 19.0 - 8.0, 0, -10)
		for s in 90:      # down to the water, wherever that is
			if T.h(q.x, q.z - 1) < .9:
				break
			q.z -= 1
		q = Vector3(q.x, maxf(T.h(q.x, q.z), .8) + .15, q.z)
		B.dock(q, Vector3(0, 0, -1), 22 + 4 * (i % 2))
		if i == 1:
			W.spots["ward_pier"] = q + Vector3(0, 0, 3)
			W.add_prop("ship", Vector3(q.x + 5.4, -1.35, q.z - 15), 1.0, PI)
		W.add_prop("boat", Vector3(q.x - 3.3, .05, q.z - 8 - i * 2), 1.0, rng.randf() * .6)
		S.P("barrel", Vector3(q.x - 2.6, 0, q.z + 2)); S.P("crate", Vector3(q.x + 3.0, 0, q.z + 2.4), 1.0, 1.1)
		S.lamp(Vector3(q.x + 2.2, 0, q.z + 3.4))
	for i in 6:      # whoever lives off the ferry
		var p: Vector3 = T.at(Vector3(c.x - 62 + i * 21.0 + (9.0 if i > 2 else 0.0), 0, c.z + 16 + 5.0 * (i % 2)))
		S.town.house(p, PI + [.12, -.08, .05][i % 3], "plank", 6 + 2 * (i % 2), 6, 1 + int(i % 3 == 1), {"wt": [Color(.75, .95, 1.1), Color(1.1, .95, .8), Color(.95, .8, .75)][i % 3], "rt": [S.town.SLATE, S.town.RED][i % 2]})
	S.town.turret(S.ring(c, 200, 46), 2.4, 11, {"wt": Color(1.2, 1.16, 1.08), "cap": "q_cone", "high": 4.5, "rt": S.town.RED, "ry": PI})
	var l: OmniLight3D = S.light(S.ring(c, 200, 46) + Vector3(0, 16, 0), Color("ffe6a0"), 30, true, 3.0)
	l.distance_fade_begin = 400


## an old fort in the western hills, from before the walls
func _keep(c: Vector3) -> void:
	var g := Color(.84, .84, .82)
	S.town.turret(c, 6.0, 11, {"wt": g, "lip": false, "win": ""})
	for i in 5:
		var a := i * 72.0 + 10.0
		S.town.turret(S.ring(c, a, 27), 2.5, [8, 5, 9, 3, 7][i], {"wt": g, "lip": i % 2 == 0, "win": "", "ry": S.face(S.ring(c, a, 27), c)})
		if i != 1:
			S.town.rampart(S.ring(c, a + 7, 27), S.ring(c, a + 65, 27), [3, 2, 4, 2, 3][i], g)
	S.P("campfire", c + Vector3(10, 0, 6)); S.P("crate", c + Vector3(12, 0, 4)); S.P("tent", c + Vector3(13, 0, 10), 1.0, .8)
