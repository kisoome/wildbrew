extends RefCounted
## Trodden ways between doors, wells, pens and piers. They are strokes in pictures of 32 m of ground each, four dots to a metre; a small
## map of the world says which picture belongs where (common.gdshaderinc: lane()).
const CELL := 32.0
const PX := 128              # dots along one side of a picture, and one more around it so that seams do not show
const PAD := 2
const WIDE := 24             # pictures side by side in the sheet
var W
var T
var cells := {}              # Vector2i -> PackedByteArray
var rng := RandomNumberGenerator.new()


func _init(sites) -> void:
	W = sites.W
	T = sites.T
	rng.seed = 5


## a dab: strongest in the middle
func _dab(p: Vector2, r: float, k: float) -> void:
	var n := PX + PAD * 2
	var a := (p - Vector2(r, r)) / CELL
	var b := (p + Vector2(r, r)) / CELL
	var e := PAD * CELL / PX / CELL
	for cz in range(floori(a.y - e), floori(b.y + e) + 1):
		for cx in range(floori(a.x - e), floori(b.x + e) + 1):
			var c := Vector2i(cx, cz)
			if not cells.has(c):
				var q := PackedByteArray()
				q.resize(n * n)
				cells[c] = q
			var l: PackedByteArray = cells[c]
			var o := (p / CELL - Vector2(c)) * PX + Vector2(PAD - .5, PAD - .5)
			var R := r * PX / CELL
			for y in range(maxi(0, ceili(o.y - R)), mini(n - 1, floori(o.y + R)) + 1):
				for x in range(maxi(0, ceili(o.x - R)), mini(n - 1, floori(o.x + R)) + 1):
					var d := Vector2(x - o.x, y - o.y).length() / R
					var v := int(255.0 * k * clampf((1.0 - d) * 1.6, 0.0, 1.0))
					if v > l[y * n + x]:
						l[y * n + x] = v
			cells[c] = l


## a way from a to b. It leaves a in the direction da and does not run straight
func way(a: Vector3, da: Vector3, b: Vector3, r := 1.25, k := 1.0) -> void:
	var A := Vector2(a.x, a.z)
	var E := Vector2(b.x, b.z)
	var L := A.distance_to(E)
	if L < .5:
		return
	var m := A + Vector2(da.x, da.z) * L * .45
	var side := (E - A).orthogonal().normalized() * rng.randf_range(-1.0, 1.0) * minf(L * .06, 1.6)
	var n := maxi(2, int(L / (r * .45)))
	for i in n + 1:
		var u := float(i) / n
		var p := A.lerp(m, u).lerp(m.lerp(E, u), u) + side * sin(u * PI)
		_dab(p, r * (1.0 + sin(u * 23.0 + L) * .12), k)


func plaza(c: Vector3, r: float) -> void:
	_dab(Vector2(c.x, c.z), r, 1.0)
	for i in 9:
		var a := i * TAU / 9 + rng.randf() * .4
		_dab(Vector2(c.x + cos(a) * r * .75, c.z + sin(a) * r * .75), r * rng.randf_range(.30, .45), 1.0)


## one village: middle, how far, how large its square is
func town(n: String, R: float, sq: float) -> void:
	var c: Vector3 = W.spots[n]
	plaza(c, sq)
	var l: Array = W.homes.filter(func(h): return Vector2(h[0].x - c.x, h[0].z - c.z).length() < R)
	for h in l:
		var f := Basis(Vector3.UP, h[1]) * Vector3(0, 0, 1)
		var to = c + (h[0] - c).normalized() * sq * .6
		var at_ := _road(h[0], 40.0)
		if at_ != Vector3.INF and at_.distance_to(h[0]) < to.distance_to(h[0]) * .75:
			to = at_
		_dab(Vector2(h[0].x, h[0].z) - Vector2(f.x, f.z) * .5, 1.5, 1.0)
		way(h[0], f, to)
	# next door
	l.sort_custom(func(p, q): return atan2(p[0].z - c.z, p[0].x - c.x) < atan2(q[0].z - c.z, q[0].x - c.x))
	for i in l.size():
		var p: Array = l[i]
		var q: Array = l[(i + 1) % l.size()]
		if l.size() > 2 and p[0].distance_to(q[0]) < 19.0:
			var f := Basis(Vector3.UP, p[1]) * Vector3(0, 0, 1)
			way(p[0], (f * .8 + (q[0] - p[0]).normalized()).normalized(), q[0] + Basis(Vector3.UP, q[1]) * Vector3(0, 0, .8), .85, .8)
	# to the road, to the beasts, to the water
	var out := _road(c, 95.0)
	if out != Vector3.INF and out.distance_to(c) > sq:
		way(c, (out - c).normalized(), out, 1.7)
	for q in W.pens:
		if q.p.distance_to(c) < R + 18.0:
			way(c, (q.p - c).normalized(), q.p + (c - q.p).normalized() * (q.r + 1.5), 1.1, .9)
	for q in W.piers:
		if q[0].distance_to(c) < R + 40.0:
			way(c, (q[0] - c).normalized(), q[0], 1.3)


func _road(p: Vector3, lim: float) -> Vector3:
	var o := Vector2(p.x, p.z)
	var best := lim
	var r := Vector3.INF
	for w in T.ways:
		var q := Geometry2D.get_closest_point_to_segment(o, w[0], w[1])
		if q.distance_to(o) < best:
			best = q.distance_to(o)
			r = Vector3(q.x, 0, q.y)
	return r


func done() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var n := PX + PAD * 2
	var h := maxi(1, ceili(cells.size() / float(WIDE)))
	var im := Image.create_empty(WIDE * n, h * n, false, Image.FORMAT_R8)
	var map := PackedByteArray()
	map.resize(256 * 256 * 2)
	var i := 0
	for c in cells:
		im.blit_rect(Image.create_from_data(n, n, false, Image.FORMAT_R8, cells[c]), Rect2i(0, 0, n, n), Vector2i(i % WIDE, i / WIDE) * n)
		var o: int = ((c.y + 128) * 256 + c.x + 128) * 2
		map[o] = i % WIDE + 1
		map[o + 1] = i / WIDE
		i += 1
	RenderingServer.global_shader_parameter_set("lane_tex", ImageTexture.create_from_image(im))
	RenderingServer.global_shader_parameter_set("lane_map", ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RG8, map)))
	cells.clear()
