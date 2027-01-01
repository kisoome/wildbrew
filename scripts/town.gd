extends RefCounted
## The people who build streets: houses in the manner of every land, towers, city walls, farms and the capital.
const D3 := PI / 180.0
const WHITE := Color(1, 1, 1)
## what a roof can be painted, as light behaves: the tiles themselves are white
static func paint(h: String) -> Color:
	return Color(h).srgb_to_linear()
var RED := paint("d2604a")
var RUST := paint("e08848")
var GOLD := paint("f0b440")
var ROOF_BLUE := paint("4a78d8")
var SLATE := paint("7590c0")
var MOSS := paint("6aa870")
var TEAL := paint("48a0a0")
var PLUM := paint("9a5a90")
var SAND := paint("f0cc98")
## low = the first course, wall, win, roof, gable, lean = how far each storey leans out, wt/rt = tints of walls and roofs, post = beams at the corners
const HOW := {
	"timber": {"low": "t_stone", "wall": "t_panel", "win": "t_win", "roof": "t_roof", "gable": "t_gable", "lean": .20, "post": 1},
	"stone": {"low": "t_stone", "wall": "t_stone", "win": "t_win", "roof": "t_roof", "gable": "t_gable", "lean": 0.0, "post": 0},
	"thatch": {"low": "t_stone", "wall": "t_panel", "win": "t_win", "roof": "t_thatch", "gable": "t_gable", "lean": .0, "post": 1},
	"log": {"low": "l_log", "wall": "l_log", "win": "l_win", "roof": "t_thatch", "gable": "w_gable", "lean": 0.0, "post": 0},
	"snow": {"low": "l_log", "wall": "l_log", "win": "l_win", "roof": "s_roof", "gable": "w_gable", "lean": 0.0, "post": 0},
	"snowtimber": {"low": "t_stone", "wall": "t_panel", "win": "t_win", "roof": "s_roof", "gable": "t_gable", "lean": .20, "post": 1},
	"snowstone": {"low": "t_stone", "wall": "t_stone", "win": "t_win", "roof": "s_roof", "gable": "t_gable", "lean": 0.0, "post": 0},
	"plank": {"low": "w_plank", "wall": "w_plank", "win": "w_win", "roof": "t_roof", "gable": "w_gable", "lean": 0.0, "post": 1},
	"bog": {"low": "w_plank", "wall": "w_plank", "win": "w_win", "roof": "t_thatch", "gable": "w_gable", "lean": .12, "post": 1},
	"bamboo": {"low": "b_wall", "wall": "b_wall", "win": "b_wall", "roof": "b_roof", "gable": "w_gable", "lean": 0.0, "post": 1},
	"clay": {"low": "a_wall", "wall": "a_wall", "win": "a_win", "roof": "", "gable": "", "lean": 0.0, "post": 0},
}
const HALF := {"t_panel": Vector3(1, .75, .11), "t_win": Vector3(1, .75, .15), "t_stone": Vector3(1, .75, .17), "l_log": Vector3(1, .75, .16), "l_win": Vector3(1, .75, .17), "w_plank": Vector3(1, .75, .08), "w_win": Vector3(1, .75, .09), "b_wall": Vector3(1, .75, .08), "a_wall": Vector3(1, .75, .22), "a_win": Vector3(1, .75, .22), "r_wall": Vector3(1, .75, .70)}
var S            # sites.gd, for its small helpers
var W
var T
var B
var rng := RandomNumberGenerator.new()


func _init(sites) -> void:
	S = sites
	W = S.W
	T = S.T
	B = S.B
	rng.seed = 97


func _tint(c: Color, a := .07) -> Color:
	var v := rng.randf_range(1.0 - a, 1.0 + a)
	return Color(c.r * v, c.g * v, c.b * v)


# ------------------------------------------------------------ parts of a house
func _beam(b: Dictionary, R: Transform3D, p: Vector3, up: bool, L: float, thick := .16, c := WHITE, turn := 0.0) -> void:
	B._pc(b, "p_beam", R * Transform3D(Basis(Vector3.UP, turn) * (Basis(Vector3.BACK, PI / 2) if up else Basis()) * Basis.from_scale(Vector3(L, thick / .11, thick / .11)), p), Vector3(L * .5, thick, thick), c)


## four walls, from y0 up, rows of 1.5 m. door: leave a way in at the front
func _walls(b: Dictionary, R: Transform3D, h: Dictionary, w: float, d: float, y0: float, rows: int, door: bool, wt: Color, lt: Color) -> float:
	var out := 0.0
	for r in rows:
		out = h.lean * (r / 2)
		for s in 4:
			var L: float = (w if s % 2 == 0 else d) + out * 2
			var off: float = (d if s % 2 == 0 else w) * .5 + out
			var Q := Basis(Vector3.UP, s * PI / 2)
			var n := maxi(1, int(round((w if s % 2 == 0 else d) / 2.0)))
			var dc := (n - 1) / 2 if door and s == 0 else -1
			for i in n:
				var x := (i + .5) * L / n - L * .5
				var k: String = h.low if r == 0 and y0 < .1 else h.wall
				if r % 2 == 1 and (n < 3 or (i + r / 2 + s) % 2 == 0 or n == 3 and i == 1):
					k = h.win
				var sy := 1.0
				var y := y0 + r * 1.5 + .75
				if i == dc and r < 2 and y0 < .1:
					if r == 0:
						for e in [-1, 1]:
							_beam(b, R, Q * Vector3(x + e * .84, 1.12, off), true, 2.25, .15)
						B._pc(b, "p_door", R * Transform3D(Q * Basis(Vector3.UP, PI + 1.0) * Basis.from_scale(Vector3(1.3, 1.08, 1.2)), Q * Vector3(x - .70, .02, off + .14)), Vector3(.62, 1.05, .07))
						continue
					k = h.wall
					sy = .5
					y = y0 + 2.62
				var hf: Vector3 = HALF[k]
				var sx := L / n / 2.0
				var col: Color = lt if r == 0 and y0 < .1 else wt
				B._pc(b, k, R * Transform3D(Q * Basis.from_scale(Vector3(sx * (1.0 if k[0] != "a" else 1.0), sy, 1)), Q * Vector3(x, y, off - (.0 if k != "t_stone" else .02))), Vector3(hf.x * sx, hf.y * sy, hf.z), _tint(col, .05))
			if h.post == 1 and r % 2 == 0:
				_beam(b, R, Q * Vector3(L * .5, y0 + r * 1.5 + 1.5, off), true, 3.05, .15, lt if h.low == "w_plank" else WHITE)
			if h.lean > 0 and r % 2 == 0 and r > 0:
				_beam(b, R, Q * Vector3(0, y0 + r * 1.5, off + .02), false, L + .3, .15, WHITE, s * PI / 2)
	return out


## a gable roof, ridge along x. top is where the walls end
func _roof(b: Dictionary, R: Transform3D, h: Dictionary, w: float, d: float, top: float, rt: Color, wt: Color, steep := 1.0, o_ := {}) -> float:
	var hd := d * .5
	var rise := hd * 3.6 / 3.4 * steep
	var a := atan2(rise, hd)
	var eave := .55
	var len := (hd + eave) / cos(a)
	var rows := maxi(1, int(round(len / 1.7)))
	var cols := maxi(1, int(round((w + 1.0) / 2.0)))
	var sx := (w + 1.0) / cols / 2.0
	var sy := len / rows / 1.7
	for e in 2:
		var Q := Basis(Vector3.UP, PI * e)
		for r in rows:
			var u := (r + .5) / rows * (hd + eave)       # from the ridge outwards
			for i in cols:
				var o := Q * Vector3((i + .5) * (w + 1.0) / cols - (w + 1.0) * .5, top + rise - u * tan(a) + .14, u)
				var k_: String = o_.get("eave", h.roof) if r == rows - 1 or rows > 2 and rng.randf() < .16 else h.roof
				B._pc(b, k_, R * Transform3D(Q * Basis(Vector3.RIGHT, a) * Basis.from_scale(Vector3(sx * 1.01, 1, sy * 1.04)), o), Vector3(sx, .12, .85 * sy), _tint(rt, .08))
		var g := Vector3(hd / 3.4, rise / 3.6, 1.0)
		var G_ := Basis(Vector3.UP, PI / 2 + PI * e)
		B._pc(b, h.gable, R * Transform3D(G_ * Basis.from_scale(g), G_ * Vector3(0, top + 1.3 * g.y, w * .5 - .02)), Vector3(1.9 * g.x, 1.3 * g.y, .12), wt)
		b.pc[-1]["fh"] = Vector3(3.4 * g.x, 1.8 * g.y, .10)
		b.pc[-1]["fo"] = Vector3(0, .5, 0)
	_beam(b, R, Vector3(0, top + rise + .16, 0), false, w + 1.2, .17, Color(rt.r * .8, rt.g * .8, rt.b * .8) if h.roof in ["t_roof", "s_roof"] else WHITE)
	return rise


## a flat roof with a rim
func _flat(b: Dictionary, R: Transform3D, w: float, d: float, y: float, wt: Color) -> void:
	var nx := int(round(w / 2.0))
	var nz := int(round(d / 2.0))
	for x in nx:
		for z in nz:
			B._pc(b, "a_flat", R * Transform3D(Basis.from_scale(Vector3(w / nx / 2.0, 1, d / nz / 2.0)), Vector3((x + .5) * w / nx - w * .5, y + .02, (z + .5) * d / nz - d * .5)), Vector3(w / nx * .5, .11, d / nz * .5), _tint(wt, .04))
	for s in 4:
		var Q := Basis(Vector3.UP, s * PI / 2)
		var L := w if s % 2 == 0 else d
		var n := nx if s % 2 == 0 else nz
		for i in n:
			B._pc(b, "a_top", R * Transform3D(Q * Basis.from_scale(Vector3(L / n / 2.0, 1, 1)), Q * Vector3((i + .5) * L / n - L * .5, y + .34, (d if s % 2 == 0 else w) * .5)), Vector3(L / n * .5, .34, .22), _tint(wt, .04))


## the top of something round
func _cap(b: Dictionary, R: Transform3D, p: Vector3, r: float, high: float, k: String, c: Color) -> void:
	for e in 4:
		var Q := Basis(Vector3.UP, e * PI / 2)
		B._pc(b, k, R * Transform3D(Q * Basis.from_scale(Vector3(r, high, r)), p + Q * Vector3(.42 * r, .4 * high, .42 * r)), Vector3(.42 * r, .4 * high, .42 * r), c)


func _chimney(b: Dictionary, R: Transform3D, p: Vector3, n: int, c: Color) -> void:
	for i in n:
		B._pc(b, "t_stone", R * Transform3D(Basis(Vector3.UP, i * PI / 2) * Basis.from_scale(Vector3(.40, .66, 2.2)), p + Vector3(0, i * 1.0, 0)), Vector3(.40, .5, .38), c)
	b["smoke"] = R * (p + Vector3(0, n + .4, 0))


# ------------------------------------------------------------ whole houses
## o: rt roof tint, wt wall tint, lt tint of the lowest course, up = legs, awn = awning over the door, dorm = a window in the roof, box = a second, smaller storey on a flat roof, dome
func house(p: Vector3, ry: float, how: String, w: float, d: float, floors: int, o := {}) -> Dictionary:
	var h: Dictionary = HOW[how]
	# on a slope it stands level with the upper side, on a footing of stone
	var lo := p.y
	if o.get("up", 0.0) == 0:
		var Q0 := Basis(Vector3.UP, ry)
		var hi := p.y
		for x in [-.5, 0.0, .5]:
			for z in [-.5, 0.0, .5]:
				var g := p + Q0 * Vector3(x * w, 0, z * d)
				var y: float = T.h(g.x, g.z)
				lo = minf(lo, y)
				hi = maxf(hi, y)
		p.y = maxf(p.y, hi - .25)
	var b: Dictionary = B._new(p, "house", 3)
	if o.has("first"):
		b["first"] = {"k": o.first, "x": Transform3D(Basis(Vector3.UP, ry), p), "w": w, "d": d, "top": floors * 3.0, "out": h.lean * (floors - 1), "rise": (d * .5 + h.lean * (floors - 1)) * 3.6 / 3.4 * o.get("steep", 1.0), "ruin": o.has("cut")}
	var up: float = o.get("up", 0.0)
	var R := Transform3D(Basis(Vector3.UP, ry), p + Vector3(0, up, 0))
	var wt: Color = o.get("wt", WHITE)
	var lt: Color = o.get("lt", WHITE if how != "clay" else wt)
	var rt: Color = o.get("rt", RED if h.roof == "t_roof" else (SAND if h.roof == "" else WHITE))
	if up > 0:
		for x in [-1.0, 0.0, 1.0]:
			for z in [-1.0, 0.0, 1.0]:
				_beam(b, R, Vector3(x * w * .46, -up * .5 - 1.0, z * d * .46), true, up + 2.0, .19)
		for i in int((w + 2.4) / 1.0):
			_beam(b, R, Vector3((i + .5) - int(w + 2.4) * .5, -.10, .9), false, d + 3.6, .12, Color(1.1, 1.0, .85), PI / 2)
			b.pc[-1].half.z = .5
			b.pc[-1].x.basis.z *= 4.0
	for r in maxi(o.get("foot", 0), int(ceil((p.y - lo - .15) / 1.5))):
		for s in 4:
			var Q := Basis(Vector3.UP, s * PI / 2)
			var L: float = w if s % 2 == 0 else d
			var n := int(round(L / 2.0))
			for i in n:
				B._pc(b, "t_stone", R * Transform3D(Q * Basis.from_scale(Vector3(L / n / 2.0, 1, 1.25)), Q * Vector3((i + .5) * L / n - L * .5, -.75 - r * 1.5, (d if s % 2 == 0 else w) * .5)), Vector3(L / n / 2.0, .75, .21), _tint(Color(.86, .82, .82) if how != "clay" else wt, .05))
	W.homes.append([R * Vector3(0, 0, d * .5 + 1.5), ry])
	var rows := floors * 2
	var out := _walls(b, R, h, w, d, 0.0, rows, true, wt, lt)
	var top := rows * 1.5
	if h.roof == "":
		_flat(b, R, w, d, top, wt)
		if o.has("box"):
			var q: Vector2 = o.box
			var R2 := R * Transform3D(Basis(), Vector3((w - q.x) * .5 - .1, top + .12, -(d - q.y) * .5 + .1))
			_walls(b, R2, h, q.x, q.y, .2, 2, false, wt, lt)
			if o.get("dome", 0) == 2:
				_cap(b, R2, Vector3(0, 3.2, 0), minf(q.x, q.y) * .56, minf(q.x, q.y) * .52, "q_dome", rt)
			else:
				_flat(b, R2, q.x, q.y, 3.2, wt)
		elif o.get("dome", 0) == 1:
			_cap(b, R, Vector3(0, top + .1, 0), minf(w, d) * .47, minf(w, d) * .44, "q_dome", rt)
	else:
		var W2 := w + out * 2
		var D2 := d + out * 2
		var rise := _roof(b, R, h, W2, D2, top, rt, wt, o.get("steep", 1.0), o)
		if o.get("dorm", false):
			var z := D2 * .5 * .62
			for x in ([0.0] if w < 7.5 else [-w * .24, w * .24]):
				B._pc(b, "t_win", R * Transform3D(Basis.from_scale(Vector3(.62, .85, 1)), Vector3(x, top + 1.02, z + .25)), Vector3(.62, .64, .15), wt)
				for e in [-1, 1]:
					B._pc(b, h.roof, R * Transform3D(Basis(Vector3.UP, e * PI / 2) * Basis(Vector3.RIGHT, .85) * Basis.from_scale(Vector3(.80, .9, .62)), Vector3(x + e * .40, top + 1.98, z - .30)), Vector3(.8, .1, .52), rt)
		if o.get("chim", true):
			_chimney(b, R, Vector3(-w * .5 + 1.0, top + rise * .55, -D2 * .16), 2 + int(rise > 3.0), Color(.9, .84, .84))
	if o.has("awn"):
		var c: Color = o.awn
		for i in int(w / 2.0):
			B._pc(b, "t_awning", R * Transform3D(Basis(), Vector3((i + .5) * 2.0 - int(w / 2.0), 2.55, d * .5 + .62)), Vector3(.98, .2, .55), c)
	if o.has("cut"):      # this one has been sat on
		var inv := R.affine_inverse()
		b.pc = b.pc.filter(func(q):
			var v: Vector3 = inv * q.x.origin
			return v.y < (o.cut as Callable).call(v.x / w, v.z / d))
	B._finish(b, 900.0)
	return b


## something round and tall. rows of 1.5 m
func turret(p: Vector3, r: float, rows: int, o := {}) -> Dictionary:
	var b: Dictionary = B._new(p, "tower", 3)
	var R := Transform3D(Basis(Vector3.UP, o.get("ry", 0.0)), p)
	var wt: Color = o.get("wt", WHITE)
	var n := maxi(6, int(round(TAU * r / 2.0)))
	var wall: String = o.get("wall", "t_stone")
	var win: String = o.get("win", "a_win" if wall == "a_wall" else "t_win")
	for row in rows:
		var rr := r * (1.0 - row * float(o.get("thin", .004)))
		if row == rows - 1 and o.get("lip", true):
			rr += .22
		for i in n:
			var a := (i + .5 * (row % 2)) * TAU / n
			if row < 2 and i == 0 and o.get("door", true):
				continue
			var k := wall
			if row % 3 == 2 and i % 3 == (row / 3) % 3 and win != "":
				k = win
			var Q := Basis(Vector3.UP, a)
			var hf: Vector3 = HALF[k]
			var sx := TAU * rr / n / 2.0 * 1.02
			B._pc(b, k, R * Transform3D(Q * Basis.from_scale(Vector3(sx, 1, 1)), Q * Vector3(0, row * 1.5 + .72, rr)), Vector3(hf.x * sx, .75, hf.z), _tint(wt, .05))
	var top := rows * 1.5
	if o.get("cap", "") != "":
		_cap(b, R, Vector3(0, top - .05, 0), (r + .75) * float(o.get("wide", 1.0)), o.get("high", r * 2.6), o.cap, o.get("rt", RED))
	else:
		for i in n:
			var Q := Basis(Vector3.UP, (i + .5) * TAU / n)
			B._pc(b, "r_top", R * Transform3D(Q * Basis.from_scale(Vector3(TAU * (r + .2) / n / 2.0, 1, .7)), Q * Vector3(0, top + .5, r + .1)), Vector3(TAU * r / n / 2.0, .5, .4), _tint(wt, .05))
	B._finish(b, 1100.0)
	return b


## a stretch of city wall with a walk along the top
func rampart(a: Vector3, c: Vector3, rows: int, col: Color) -> void:
	var b: Dictionary = B._new((a + c) * .5, "wall", 3)
	var d := Vector3(c.x - a.x, 0, c.z - a.z)
	var n := maxi(1, int(round(d.length() / 2.0)))
	var sx := d.length() / n / 2.0
	var Q := Basis(Vector3.UP, atan2(-d.z, d.x))
	for i in n:
		for r in range(-1, rows):
			var q := a + d * ((i + .5) / n)
			B._pc(b, "r_wall", Transform3D(Q * Basis(Vector3.UP, PI * (r & 1)) * Basis.from_scale(Vector3(sx, 1, 1)), Vector3(q.x, b.p.y + r * 1.5 + .75, q.z)), Vector3(sx, .75, .70), _tint(col, .05))
		var q := a + d * ((i + .5) / n)
		B._pc(b, "r_top", Transform3D(Q * Basis.from_scale(Vector3(sx, 1, 1)), Vector3(q.x, b.p.y + rows * 1.5 + .55, q.z)), Vector3(sx, .55, .5), _tint(col, .05))
	B._finish(b, 1100.0)


# ------------------------------------------------------------ fields
## rows of something, in a fenced patch: wide along its own x
func field(q: Array, what: String, fence := true) -> void:
	var c := Vector3(q[0], 0, q[1])
	var Q := Basis(Vector3.UP, q[4])
	W.crops.append([T.at(c), q[4], q[2] - 1.5, q[3] - 1.5, what, 1.0])
	var step := {"c_wheat": .95, "c_corn": 1.35, "c_cabbage": 1.2, "c_pumpkin": 1.6}[what] as float
	var nz := int((q[3] - 1.6) / step)
	var nx := int((q[2] - 1.0) / 2.0)
	for z in nz:
		for x in nx:
			if rng.randf() < .04:
				continue
			S.P(what, c + Q * Vector3((x + .5) * 2.0 - nx, 0, (z + .5) * step - nz * step * .5), rng.randf_range(.9, 1.1), q[4] + (PI if rng.randf() < .5 else 0.0))
	S.P("scarecrow", c + Q * Vector3(rng.randf_range(-3, 3), 0, .3), 1.0, q[4] + rng.randf_range(-.4, .4))
	if not fence:
		return
	for s in 4:
		var L: float = (q[2] if s % 2 == 0 else q[3]) + 1.6
		var off: float = (q[3] if s % 2 == 0 else q[2]) * .5 + .8
		var Q2 := Q * Basis(Vector3.UP, s * PI / 2)
		var n := int(L / 1.95)
		for i in n:
			if s == 0 and i in [n / 2, n / 2 + 1]:
				continue
			S.P("fence", c + Q2 * Vector3((i + .5) * L / n - L * .5, 0, off), 1.0, q[4] + s * PI / 2)


## what gathers around a house when somebody lives in it: wood for the winter, washing, something in flower, a bit of fence
func lived(n: String, R: float, how: String) -> void:
	var c: Vector3 = W.spots[n]
	var i := 0
	for h in W.homes:
		if Vector2(h[0].x - c.x, h[0].z - c.z).length() > R:
			continue
		var Q := Basis(Vector3.UP, h[1])
		var l: Array = {"cold": ["woodpile", "barrel", "woodpile", "crate"], "green": ["planter", "washline", "woodpile", "planter"], "sea": ["fishrack", "barrel", "washline", "fishrack"], "dry": ["pots", "washline", "pots", "crate"], "bog": ["fishrack", "pots", "barrel", "washline"]}[how]
		for e in [-1, 1]:      # beside the door, against the wall
			var k: String = l[(i + (e + 1) / 2) % l.size()]
			var o := 2.35 if k in ["planter", "woodpile"] else 2.7
			var p: Vector3 = h[0] + Q * Vector3(e * o, 0, -.95)
			if k in ["washline", "fishrack"]:
				p = h[0] + Q * Vector3(e * 6.2, 0, -2.6)
			p = T.at(p)
			if absf(p.y - h[0].y) < 1.1 and W.push_out(p, .5).distance_to(p) < .6 and T.dist_path(p) > 3.4:
				S.P(k, p, 1.0, h[1] + (PI / 2 if k in ["washline", "fishrack"] else 0.0))
		i += 1


## a pen with a trough: where the animals of a village stand. Life.gd puts them there
func pen(c: Vector3, w: float, d: float, ry: float, who: Array) -> void:
	var Q := Basis(Vector3.UP, ry)
	for s in 4:
		var L: float = w if s % 2 == 0 else d
		var off: float = (d if s % 2 == 0 else w) * .5
		var Q2 := Q * Basis(Vector3.UP, s * PI / 2)
		var n := int(L / 1.95)
		for i in n:
			if s == 0 and i == n / 2:
				continue
			S.P("fence", c + Q2 * Vector3((i + .5) * L / n - L * .5, 0, off), 1.0, ry + s * PI / 2)
	S.P("trough", c + Q * Vector3(-w * .5 + 1.8, 0, -d * .5 + 1.0), 1.0, ry)
	S.P("haybale", c + Q * Vector3(w * .5 - 1.4, 0, -d * .5 + 1.4), 1.0, rng.randf() * TAU)
	W.pens.append({"p": T.at(c), "r": minf(w, d) * .5 - 1.0, "k": who})


func barn(p: Vector3, ry: float, c := Color(1.25, .55, .45)) -> void:
	house(p, ry, "plank", 10, 8, 2, {"wt": c, "lt": c, "rt": paint("a08a94"), "chim": false})
	var Q := Basis(Vector3.UP, ry)
	for i in 4:
		S.P("haybale", p + Q * Vector3(6.4 + (i % 2) * 1.5, 0, -2.4 + (i / 2) * 1.7), 1.0, rng.randf() * TAU)
	S.P("barrel", p + Q * Vector3(-5.9, 0, 2.2)); S.P("crate", p + Q * Vector3(-6.1, 0, .8), 1.0, .3)


# ------------------------------------------------------------ the villages, each in its own manner
func villages() -> void:
	var c: Vector3
	# farmland by Thistledown and outside the capital
	var F: Array = T.info.fields
	field(F[0], "c_wheat"); field(F[1], "c_cabbage"); field(F[2], "c_wheat"); field(F[3], "c_pumpkin"); field(F[4], "c_corn"); field(F[5], "c_pumpkin")
	c = S.pad("farm1")
	barn(S.at(-55, 122), .6)
	pen(S.at(-36, 128), 15, 11, .15, ["cow", "cow", "cow", "pig"])
	c = S.pad("farm2")
	barn(S.at(-14, 187), 1.2, Color(1.0, .85, .7))
	house(S.at(24, 168), -2.2, "thatch", 6, 6, 1, {})
	pen(S.at(-3, 196), 13, 10, -.2, ["horse", "horse", "sheep", "sheep"])
	# ---- Amberfield, tall and narrow, among its pumpkins
	c = S.pad("amberfield")
	var warm := [RUST, RED, paint("b04a44"), GOLD]
	for i in 7:
		var a := [15, 62, 118, 160, 205, 318, 345][i] as float
		var q: Vector3 = S.ring(c, a, 17.0 + (i % 3) * 3.0)
		house(q, S.face(q, c) + rng.randf_range(-.2, .2), "timber", [6, 8, 6, 6, 8, 6, 8][i], 6, [3, 2, 2, 3, 2, 3, 2][i], {"rt": warm[i % 4], "wt": Color(1.06, .97, .84), "steep": 1.25, "dorm": i % 2 == 0})
	S.P("well", c, 1.0, .4); S.P("haybale", c + Vector3(3, 0, 2)); S.P("haybale", c + Vector3(4.6, 0, 1.2), 1.0, 1.0)
	for a in [40, 140, 230, 330]:
		S.lamp(S.ring(c, a, 11))
	pen(S.ring(c, 262, 12), 11, 9, 0.0, ["cow", "cow", "pig", "pig"])
	W.spots["amberfield"] = c
	# ---- Mossbeck, logs and thatch under the big trees
	c = S.pad("mossbeck")
	for i in 7:
		var a := [28, 75, 100, 165, 205, 262, 300][i] as float
		var q: Vector3 = S.ring(c, a, 15.0 + (i % 3) * 3.2)
		house(q, S.face(q, c) + rng.randf_range(-.25, .25), "log", [6, 8, 6, 8, 6, 6, 8][i], 6, 1 + int(i in [1, 5]), {"rt": [Color(.52, .72, .62), Color(.74, .80, .74), Color(.42, .62, .55)][i % 3], "steep": 1.2})
	S.P("campfire", c, 1.1); S.light(c + Vector3(0, 1, 0), Color("ff9a4a"), 10)
	for i in 5:
		S.P(["log", "stump", "barrel", "log", "crate"][i], S.ring(c, i * 72 + 20, 5.0 + i % 2), 1.0, rng.randf() * TAU)
	for a in [55, 130, 232, 335]:
		S.lamp(S.ring(c, a, 12)); S.P("totem", S.ring(c, a + 9, 14), 1.0, S.face(S.ring(c, a + 9, 14), c))
	W.spots["mossbeck"] = c
	# ---- Frosthollow, snow on every roof
	c = S.pad("frosthollow")
	for i in 6:
		var a := [20, 72, 125, 200, 255, 310][i] as float
		var q: Vector3 = S.ring(c, a, 15.0 + (i % 2) * 3.0)
		house(q, S.face(q, c) + rng.randf_range(-.2, .2), "snow", [8, 6, 6, 8, 6, 6][i], 6, 1 + int(i % 3 == 0), {"rt": WHITE, "eave": ["s_roofr", "s_roofb"][i % 2], "wt": Color(.86, .84, .92), "lt": Color(.86, .84, .92), "steep": 1.35})
	fire(c, 1.6)
	for a in [45, 150, 230, 340]:
		S.lamp(S.ring(c, a, 10)); S.P("barrel", S.ring(c, a + 12, 10.5)); S.P("log", S.ring(c, a + 25, 9.5), 1.0, rng.randf() * TAU)
	S.P("snowman", S.ring(c, 95, 7.5), 1.0, S.face(S.ring(c, 95, 7.5), c)); S.P("snowman", S.ring(c, 104, 8.0), .7, S.face(S.ring(c, 95, 7.5), c))
	S.P("bench", S.ring(c, 178, 4.6), 1.0, S.face(S.ring(c, 178, 4.6), c)); S.P("bench", S.ring(c, 285, 4.6), 1.0, S.face(S.ring(c, 285, 4.6), c))
	W.spots["frosthollow"] = c
	# ---- the oasis: clay, domes and shade
	c = S.pad("oasis")
	for i in 8:
		var a := [10, 48, 95, 140, 185, 228, 275, 322][i] as float
		var q: Vector3 = S.ring(c, a, 18.0 + (i % 3) * 3.0)
		var o := {"wt": [Color(1.12, 1.06, .98), Color(1.0, .95, .85), Color(1.15, 1.0, .85)][i % 3], "rt": [SAND, TEAL, GOLD][i % 3]}
		if i % 3 == 0:
			o["dome"] = 1
		elif i % 3 == 1:
			o["box"] = Vector2(4, 4); o["dome"] = 2
		else:
			o["awn"] = Color(.5, 1.0, 1.1)
		house(q, S.face(q, c), "clay", [6, 8, 8, 6, 8, 8, 6, 8][i], 6 if i % 3 else 6, 1 + int(i % 4 == 1), o)
	S.P("fountain", c, 1.0)
	for i in 9:
		S.P("palm", S.ring(c, i * 40 + 12, 9.5 + (i % 2) * 3), rng.randf_range(.8, 1.15), rng.randf() * TAU)
	for i in 4:
		S.P(["stall_0", "stall_1"][i % 2], S.ring(c, i * 90 + 30, 12.5), 1.0, S.face(S.ring(c, i * 90 + 30, 12.5), c)); S.P("pots", S.ring(c, i * 90 + 50, 11.5), 1.0, i); S.lamp(S.ring(c, i * 90 + 70, 13.5))
	pen(S.ring(c, 70, 31), 10, 9, 1.2, ["packcamel", "packcamel"])
	W.spots["oasis"] = c


func fire(p: Vector3, s: float) -> void:
	S.fire_bowl(p, s)


# ------------------------------------------------------------ the capital
func capital() -> void:
	var c: Vector3 = S.pad("capital")
	W.city = c
	W.spots["capital"] = c + Vector3(0, 0, 28)
	for i in 4:      # where the townspeople are to be found
		W.spots["cap%d" % (i + 1)] = S.ring(c, [35, 150, 215, 320][i], [57, 57, 40, 73][i])
	var pale := Color(1.24, 1.14, .98)
	var blue := ROOF_BLUE
	# ---- the wall: sixteen towers, four gates
	var R0 := 98.0
	for i in 16:
		var a := i * 22.5 + 11.25
		var p: Vector3 = S.ring(c, a, R0)
		turret(p, 2.9, 6, {"wt": pale, "ry": S.face(p, c), "cap": "q_cone", "high": 6.0, "rt": blue, "win": "a_win" if false else ""})
		var a2 := a + 22.5
		var gate := i % 4 == 3
		var u: Vector3 = S.ring(c, a + 1.75, R0)
		var v: Vector3 = S.ring(c, a2 - 1.75, R0)
		if not gate:
			var m: Vector3 = S.ring(c, a + 11.25, R0)
			rampart(u, m, 4, pale)
			rampart(m, v, 4, pale)
		else:
			var g := a + 11.25
			var gl := 7.0 / R0 / D3
			rampart(u, S.ring(c, g - gl - 1.6, R0), 4, pale)
			rampart(S.ring(c, g + gl + 1.6, R0), v, 4, pale)
			var gp: Vector3 = S.ring(c, g, R0)
			var ry: float = S.face(gp, c)
			B.arch(gp, ry, 8.6, 4.4, pale, 2.4)
			W.gates.append([gp, ry])
			for e in [-1, 1]:
				var q: Vector3 = S.ring(c, g + e * gl, R0)
				turret(q, 2.7, 8, {"wt": pale, "ry": ry, "cap": "q_cone", "high": 7.0, "rt": RED, "win": ""})
				S.P("banner", S.ring(c, g + e * gl * .78, R0 + 4.4), 1.5, ry + PI)
				S.fire_bowl(S.ring(c, g + e * gl * .80, R0 - 5.0), 1.0)
				S.P("flagpole", S.ring(c, g + e * gl * 1.5, R0 + 6), 1.0, rng.randf_range(.2, .6))
	# ---- the palace
	var k := c + Vector3(0, 0, -25)
	var pr := {"wt": pale, "lt": pale, "rt": blue, "chim": false}
	house(k, 0.0, "stone", 18, 12, 4, pr.merged({"dorm": true}))
	for e in [-1, 1]:
		house(k + Vector3(e * 14, 0, 1), 0.0, "stone", 10, 10, 2, pr.merged({"dorm": true}))
		turret(k + Vector3(e * 9.6, 0, 6.6), 2.5, 12, {"wt": pale, "cap": "q_cone", "high": 10.0, "rt": blue, "door": false})
		turret(k + Vector3(e * 20.5, 0, 6.4), 2.4, 8, {"wt": pale, "cap": "q_cone", "high": 8.0, "rt": blue})
		turret(k + Vector3(e * 9.6, 0, -7), 2.5, 14, {"wt": pale, "cap": "q_cone", "high": 10.0, "rt": blue, "door": false})
		S.P("flagpole", k + Vector3(e * 7, 0, 14), 1.25, .4)
		for i in 3:
			S.P("knight" if i == 0 else "planter", k + Vector3(e * (4.6 + i * 3.4), 0, 11.5), .62 if i == 0 else 1.0, 0.0)
	turret(k + Vector3(0, 0, -9.5), 4.6, 20, {"wt": pale, "cap": "q_onion", "high": 11.0, "rt": GOLD, "thin": .008, "ry": PI})
	var bl: OmniLight3D = S.light(k + Vector3(0, 36, -9.5), Color("9ad8ff"), 30, true, 3.0)
	bl.distance_fade_begin = 300
	# ---- the great square
	var sq := c + Vector3(0, 0, 12)
	S.P("fountain", sq, 1.6)
	for i in 8:
		var a := i * 45.0 + 22.5
		if i in [1, 2]:
			S.P("statue", S.ring(sq, a, 13), 1.25, S.face(S.ring(sq, a, 13), sq))
		else:
			S.P(["stall_0", "stall_1"][i % 2], S.ring(sq, a, 17), 1.05, S.face(S.ring(sq, a, 17), sq))
			S.P("pots" if i % 2 else "crate", S.ring(sq, a + 13, 17), 1.0, rng.randf() * TAU)
		S.lamp(S.ring(sq, a + 22, 14)); S.P("bench", S.ring(sq, a + 22, 8.5), 1.0, S.face(S.ring(sq, a + 22, 8.5), sq) + PI)
	# ---- streets: three rings of houses, every quarter in its own colours
	var roofs := [[RED, RUST], [SLATE, ROOF_BLUE], [MOSS, TEAL], [RUST, PLUM]]
	var walls := [Color(1.05, 1, .92), Color(1.08, .92, .80), Color(.92, .98, 1.08), Color(1.0, 1.02, .86), Color(1.1, .86, .82)]
	for q in 4:
		for row in 3:
			var rr: float = [50.0, 65.2, 81.5][row]
			var pad_: float = [8.6, 8.8, 9.4][row]
			var a0 := q * PI / 2 + pad_ / rr
			var a1 := (q + 1) * PI / 2 - pad_ / rr
			var a := a0
			var i := 0
			while true:
				var w := [6.0, 8.0, 6.0, 8.0, 10.0][rng.randi() % 5] as float
				var st := (w + .9) / (rr - 3.0)
				if a + st > a1 + .01:
					break
				var mid := a + st * .5
				a += st
				i += 1
				var p: Vector3 = T.at(c + Vector3(cos(mid), 0, sin(mid)) * rr)
				var out := 1.0 if row == 0 else -1.0
				var ry := atan2(cos(mid) * out, sin(mid) * out)
				if (i + q * 2 + row) % 7 == 3:       # a breath of green
					_garden(p, ry, w)
					continue
				var kind: String = ["timber", "timber", "stone", "timber", "stone", "thatch"][rng.randi() % 6]
				var o := {"rt": _tint(roofs[q][rng.randi() % 2], .10), "wt": walls[rng.randi() % 5] if kind != "stone" else Color(1.12, 1.04, .94), "dorm": rng.randf() < .4, "steep": rng.randf_range(.95, 1.3)}
				if kind == "thatch":
					o.rt = WHITE; o.wt = walls[0]; o.dorm = false
				if rng.randf() < .28:
					o["awn"] = [Color(1, 1, 1), Color(.6, .9, 1.3), Color(.7, 1.2, .8), Color(1.2, 1.0, .5)][rng.randi() % 4]
				house(p + Vector3(0, -.05, 0), ry + rng.randf_range(-.03, .03), kind, w, 6, [2, 3, 2, 1][rng.randi() % 4] if row > 0 else 2 + rng.randi() % 2, o)
				if i % 3 == 0:
					S.P(["barrel", "crate", "planter", "pots", "bench"][rng.randi() % 5], T.at(c + Vector3(cos(a), 0, sin(a)) * (rr + out * 3.6)), 1.0, ry)
	for i in 28:
		var a := i * 360.0 / 28 + 4.0
		S.lamp(S.ring(c, a, 53.6 if i % 2 else 77.0))
	for g in [0, 90, 180, 270]:        # trees along the four avenues
		for i in 6:
			for e in [-1, 1]:
				var d := Vector3(cos(g * D3), 0, sin(g * D3))
				var p: Vector3 = c + d * (47.0 + i * 8.2) + d.cross(Vector3.UP) * e * 5.6
				if i == 1 or i == 3:
					continue
				if i % 2:
					S.P("planter", p, 1.0, -g * D3 + PI / 2)
				else:
					S.P("tree_blossom" if g % 180 else "birch", p, .72, rng.randf() * TAU)
	# ---- three houses everybody knows: the temple of stars, the market hall, the clock tower
	var t1: Vector3 = S.ring(c, 0, 33)
	turret(t1, 6.5, 5, {"wt": pale, "cap": "q_dome", "high": 6.5, "rt": TEAL, "ry": -PI / 2, "wide": .96})
	var t2: Vector3 = S.ring(c, 180, 34)
	B.hall(t2, PI / 2, 4, 5, 3.6, 4.6, pale, 0.0, true)
	for i in 4:
		S.P(["stall_0", "crate", "barrel", "stall_1"][i], t2 + Vector3(rng.randf_range(-2, 2), .3, -5.0 + i * 3.4), .9, i * 1.4)
	turret(S.ring(c, 45, 40), 2.6, 11, {"wt": Color(1.1, .95, .85), "cap": "q_cone", "high": 8.0, "rt": MOSS, "ry": -2.3})
	turret(S.ring(c, 135, 40), 2.6, 9, {"wt": Color(1.1, .95, .85), "cap": "q_onion", "high": 6.0, "rt": GOLD, "ry": 2.3})
	_harbour(c)
	# the aqueduct brings water after all: over the wall and into a basin
	var e_: Vector3 = B.aqueduct(S.at(c.x + 194, c.z - 114), S.at(c.x + 78, c.z - 50), maxf(S.at(c.x + 172, c.z - 102).y + 9.0, c.y + 13.0), Color(1.0, .98, .92))
	W.spots["aqueduct"] = S.at(c.x + 134, c.z - 76)
	S._ribbon([e_, e_ + Vector3(-1.6, -.4, 1.0), e_ + Vector3(-2.6, -4, 1.6), Vector3(e_.x - 3.1, T.h(e_.x - 3.1, e_.z + 2.0), e_.z + 2.0)], 2.4)


func _garden(p: Vector3, ry: float, w: float) -> void:
	var Q := Basis(Vector3.UP, ry)
	S.P(["tree_blossom", "birch", "tree_oak", "tree_blossom"][rng.randi() % 4], p + Q * Vector3(-w * .2, 0, -.8), rng.randf_range(.7, .9), rng.randf() * TAU)
	S.P("bush", p + Q * Vector3(w * .28, 0, -1.6), .9, rng.randf() * TAU)
	S.P("planter", p + Q * Vector3(w * .15, 0, 1.6), 1.0, ry)
	S.P("bench", p + Q * Vector3(-w * .2, 0, 1.5), 1.0, ry + PI)
	for i in 3:
		S.P("fence", p + Q * Vector3((i - 1) * 1.95, 0, -2.8), 1.0, ry)


func _harbour(c: Vector3) -> void:
	var h: Vector3 = S.pad("harbour")
	var sea := Vector3(0, 0, 1)
	for i in 5:
		var a := [200, 235, -20, -55, 172][i] as float
		var p: Vector3 = S.ring(h, a, 17.5)
		house(p, S.face(p, h + Vector3(0, 0, 8)), "plank", 6 + 2 * (i % 2), 6, 1 + int(i % 2 == 0), {"wt": [Color(.75, .95, 1.1), Color(1.1, .95, .8), Color(.95, .8, .75)][i % 3], "rt": [SLATE, RED][i % 2]})
	for i in 3:
		var q := h + Vector3((i - 1) * 15.0, 0, 10)
		for s in 40:
			if T.h(q.x, q.z + 1) < .9:
				break
			q.z += 1
		q = Vector3(q.x, maxf(T.h(q.x, q.z), .8) + .15, q.z)
		B.dock(q, sea, 20 + 4 * (i % 2))
		if i != 1:
			W.add_prop("ship", Vector3(q.x + (i - 1) * 5.4, -1.35, q.z + 15), 1.0, 0.0 if i == 0 else PI)
		W.add_prop("boat", Vector3(q.x + 3.3, .05, q.z + 7 + i * 2), 1.0, rng.randf() * .6)
		S.P("barrel", Vector3(q.x - 2.6, 0, q.z - 2)); S.P("crate", Vector3(q.x - 3.6, 0, q.z - 1.2), 1.0, .5); S.P("crate", Vector3(q.x + 2.8, 0, q.z - 2.4), 1.0, 1.1)
		S.lamp(Vector3(q.x + 2.2, 0, q.z - 3.4))
	turret(S.ring(h, 70, 21), 2.4, 8, {"wt": Color(1.2, 1.18, 1.12), "cap": "q_cone", "high": 4.0, "rt": RED, "ry": PI})
	S.light(S.ring(h, 70, 21) + Vector3(0, 11, 0), Color("ffe6a0"), 30, true, 3.0)
	W.spots["harbour"] = h
