extends RefCounted
## The wide country between the towns: lookout towers, inns, labyrinths, old battlefields, bones, springs and the ways down.
const D3 := PI / 180.0
## what the stone looks like where it stands, by kind of country (the order of T.info.biomes)
const STONE := [Color(.92, .95, 1.02), Color(.80, .92, .82), Color(1.02, 1.08, 1.22), Color(.46, .42, .48), Color(1.35, .90, .62), Color(.88, .98, 1.06), Color(.66, .76, .64), Color(1.08, .96, .82), Color(1.38, 1.12, .74), Color(.68, .86, .60)]
const FOES := [["grub", "grub", "shaman"], ["shroom", "weaver", "shroom"], ["wraith", "ram", "wraith"], ["imp", "golem", "imp"], ["golem", "scorpion", "squire"], ["snapper", "gloop", "snapper"], ["skeleton", "lurker", "skeleton"], ["squire", "skeleton", "shaman"], ["scorpion", "sentry", "skeleton"], ["weaver", "lurker", "sprite"]]
const TREES := ["tree_oak", "tree_tall", "tree_snow", "tree_ash", "acacia", "willow", "tree_dead", "maple", "palm", "fernpalm"]
var S
var W
var T
var B
var town
var rng := RandomNumberGenerator.new()


func _init(sites) -> void:
	S = sites
	W = S.W
	T = S.T
	B = S.B
	town = S.town
	rng.seed = 977


func col(p: Vector3) -> Color:
	return STONE[maxi(0, T.info.biomes.find(T.biome_at(p.x, p.z)))]


func build() -> void:
	for q in [_towers, _inns, _hamlets, _mazes, _field, _springs, _bones, _outposts, _isles, _cathedral, _ruins, _camps, _steps, _deep]:
		var t := Time.get_ticks_msec()
		q.call()
		if (G.test or G.shot) and Time.get_ticks_msec() - t > 60:
			print("   land ", q.get_method(), " ", Time.get_ticks_msec() - t, " ms")


# ------------------------------------------------------------ stone by stone
func _st(b: Dictionary, p: Vector3, ry: float, size: Vector3, c: Color) -> void:
	B._st(b, Transform3D(Basis(Vector3.UP, ry), p), size, c, rng.randf_range(.87, 1.07))


## a piece of old wall that has seen better days. lo..hi: how much of it still stands
func _wall(b: Dictionary, a: Vector3, c: Vector3, high: float, c_: Color, lo := .35, hi := 1.0, thick := 1.0) -> void:
	var d := Vector3(c.x - a.x, 0, c.z - a.z)
	var n := maxi(1, int(round(d.length() / 1.7)))
	var ry := atan2(-d.z, d.x)
	var ph := rng.randf() * 9.0
	for i in n:
		var q := a + d * ((i + .5) / n)
		var g: float = T.h(q.x, q.z) - .5
		var top := high * lerpf(lo, hi, .5 + .5 * sin(i * .55 + ph) * cos(i * .21 + ph * .7))
		var y := 0.0
		while y < top:
			_st(b, Vector3(q.x, g + y + .42, q.z) + d.normalized() * (.4 if int(y / .84) % 2 else 0.0), ry, Vector3(d.length() / n * 1.02, .84, thick), c_)
			y += .84


func _round(b: Dictionary, c: Vector3, r: float, high: float, c_: Color, door := 0.0, broken := .5) -> void:
	var n := int(round(TAU * r / 1.8))
	for k in int(high / .84):
		for i in n:
			var a := (i + .5 * (k % 2)) * TAU / n
			if k < 3 and absf(wrapf(a - door, -PI, PI)) * r < 1.5:
				continue
			if k * .84 > high * (1.0 - broken * (.5 + .5 * sin(a + door * 3.0 + 1.0))):
				continue
			_st(b, Vector3(c.x + sin(a) * r, c.y - .5 + k * .84 + .42, c.z + cos(a) * r), a, Vector3(TAU * r / n * 1.03, .84, .9), c_)


func _own(p: Vector3, f: Callable) -> void:
	var b: Dictionary = B._new(p, "wall", 60)
	f.call(b)
	if b.pc.is_empty():
		B.list.erase(b)
	else:
		B._finish(b, 900.0)


func _foes(p: Vector3, k: Array, more := {}) -> void:
	W.camps.append({"p": p, "k": k, "day": -1}.merged(more))


func _fire(p: Vector3, c := Color("ff9a4a"), r := 10.0) -> void:
	S.P("campfire", p, 1.0)
	S.light(T.at(p) + Vector3(0, 1, 0), c, r)


# ------------------------------------------------------------ to look out from
func _towers() -> void:
	for i in range(1, 11):
		var c: Vector3 = S.pad("sky%d" % i)
		var ry := i * 1.7
		W.add_prop("skytower", c - Vector3(0, .1, 0), 1.0, ry)
		var top := c + Vector3(0, 44.35, 0)
		S.light(top + Vector3(0, 4, 0), Color("ffb060"), 22, true, 2.4)
		W.add_chest(top + Vector3(sin(ry + .6), 0, cos(ry + .6)) * 4.6, 3)
		var s := col(c)
		_own(c, func(b): 
			for k in 5:
				var a := k * TAU / 5 + ry + .6
				var q: Vector3 = T.at(c + Vector3(cos(a), 0, sin(a)) * 11.5)
				_wall(b, q, T.at(c + Vector3(cos(a + .42), 0, sin(a + .42)) * 11.5), 2.4, s, .3, 1.0, .9))
		for k in 3:
			S.P(["jar_big", "chime_post", "pots"][(k + i) % 3], S.ring(c, k * 120 + i * 31, 14.0), [.62, 1.0, 1.4][(k + i) % 3], rng.randf() * TAU)


# ------------------------------------------------------------ a roof for the night
func _inns() -> void:
	var see := {"inn_west": "battlefield", "inn_south": "cathedral", "inn_north": "maze_snow", "inn_east": "forge", "inn_dune": "pyramid"}
	var i := 0
	for n in see:
		var c: Vector3 = S.pad(n)
		var to: float = S.face(c, S.pad(see[n]))
		# the door looks at the nearest road
		var best := 1e9
		for k in 24:
			var a := k * TAU / 24
			var q := c + Vector3(sin(a), 0, cos(a)) * 17.0
			var d: float = T.dist_path(q)
			if d < best:
				best = d
				to = a
		var f := Vector3(sin(to), 0, cos(to))
		var s := Vector3(cos(to), 0, -sin(to))
		B.big_top(c - Vector3(0, .25, 0), to, 1.35)
		S.P("rug", c, 1.5, to)
		S.light(c + Vector3(0, 4.2, 0), Color("ffb860"), 14)
		for e in [-1, 1]:
			S.P("banner", c + f * 11.5 + s * e * 5, 1.2, to)
			S.lamp(c + f * 13 + s * e * 3.4)
		_fire(c + f * 12 + s * 8.5)
		for k in 3:
			S.P("log", c + f * 12 + s * 8.5 + Vector3(cos(k * 2.1 + to), 0, sin(k * 2.1 + to)) * 2.7, .9, -k * 2.1 - to + PI / 2)
		town.pen(c - s * 15.0, 12, 9, to, [["horse", "horse"], ["horse", "pig", "pig"], ["horse", "goat", "goat"], ["horse", "cow"], ["packcamel", "packcamel"]][i])
		S.P(["stall_0", "stall_1"][i % 2], c + f * 10 - s * 8.0, 1.0, to + .3)
		S.P("barrel", c + f * 8.6 + s * 6.4); S.P("barrel", c + f * 9.4 + s * 6.9); S.P("crate", c + f * 8 + s * 7.6, 1.0, .5); S.P("pots", c + f * 9 - s * 5.6, 1.0, 1.0)
		S.P("well", c - f * 11 + s * 4.0); S.P("bench", c + f * 9.3 + s * 3.4, 1.0, to); S.P("sign", c + f * 16 + s * 1.8, 1.0, to)
		if n == "inn_north":
			S.P("icerock", c - f * 13 - s * 6, .9)
		W.spots[n] = T.at(c + f * 14)
		W.homes.append([T.at(c + f * 9.5), to])
		i += 1


# ------------------------------------------------------------ people at the ends of the world
func _hamlets() -> void:
	# ---- Saltmarrow: nets, boats and wind
	var c: Vector3 = S.pad("saltmarrow")
	var sea: Vector3 = S._low(c, 60)
	var sd := sea.cross(Vector3.UP)
	for i in 7:
		var a := [100, 135, 170, 205, 240, 60, 285][i] as float
		var q: Vector3 = T.at(c + (-sea).rotated(Vector3.UP, (a - 170) * D3) * (15.0 + (i % 3) * 3.4))
		town.house(q, S.face(q, c + sea * 14), "plank", [6, 4, 6, 6, 4, 6, 4][i], [4, 4, 6, 4, 4, 4, 4][i], 1 + int(i % 3 == 2), {"wt": [Color(.78, .98, 1.1), Color(1.18, 1.1, .92), Color(1.1, .72, .66)][i % 3], "lt": Color(.82, .84, .9), "rt": [town.SLATE, town.TEAL, town.RED][i % 3], "steep": 1.15})
	_fire(c)
	for i in 5:
		S.P(["barrel", "crate", "pots", "barrel", "log"][i], S.ring(c, i * 72 + 10, 5.2 + i % 2), 1.0, rng.randf() * TAU)
	for a in [30, 150, 270]:
		S.lamp(S.ring(c, a, 10))
	for i in 2:
		var q: Vector3 = _shore(c + sd * (i * 2 - 1) * 9.0, sea, 90)
		if q.y > -5:
			B.dock(q, sea, 18 + i * 4)
			S.afloat(q + sea * 11 + sd * 3.4, 1.1, rng.randf() * TAU)
	S.afloat(c + sea * 13 + sd * 5, 1.0, 1.0)
	# ---- Windwhistle: roofs that hold on, and everything that turns or flies
	c = S.pad("windwhistle")
	for i in 7:
		var a := [15, 65, 110, 160, 215, 265, 320][i] as float
		var q: Vector3 = S.ring(c, a, 15.5 + (i % 3) * 3.2)
		town.house(q, S.face(q, c) + rng.randf_range(-.2, .2), "snowstone" if i % 2 else "snowtimber", [6, 6, 8, 6, 6, 8, 6][i], 6, 1 + int(i % 3 == 0), {"wt": Color(1.0, 1.02, 1.1), "rt": Color(1, 1, 1), "eave": ["s_roofb", "s_roofp", "s_rooft"][i % 3], "steep": 1.45, "dorm": i in [2, 5]})
	for i in 3:
		W.add_prop("wind_gate", S.ring(c, 90 + i * 120, 27) - Vector3(0, .1, 0), 1.0 + i * .12, S.face(S.ring(c, 90 + i * 120, 27), c))
	for i in 8:
		S.P("flagpole", S.ring(c, i * 45 + 20, 10.5), .9 + (i % 2) * .25, rng.randf() * TAU)
	W.yards.append([S.ring(c, 38, 9), .4])
	S.fire_bowl(c, 1.5)
	for a in [60, 180, 300]:
		S.lamp(S.ring(c, a, 7.5))
	town.pen(S.ring(c, 190, 31), 10, 9, .5, ["goat", "goat", "sheep"])
	S.P("snowman", S.ring(c, 238, 12), 1.0, S.face(S.ring(c, 238, 12), c))
	for a in [0, 120, 240]:
		S.P("bench", S.ring(c, a, 5.0), 1.0, S.face(S.ring(c, a, 5.0), c))
	S.P("wagon", S.ring(c, 88, 24), 1.0, 2.0)
	for a in [268, 276, 284, 292]:      # a bit of garden wall, and the drying ground
		S.P("fence", S.ring(c, a, 14), 1.0, -a * D3 + PI / 2)
	# ---- the end of the snail's shell
	c = S.pad("snailhead")
	S.P("great_bell", c, 1.0, S.face(c, c + S._low(c, 40)))
	for i in 16:      # stones that wind inwards like the land does
		var r := 16.0 - i * .62
		var q: Vector3 = S.ring(c, i * 41.0, r)
		S.P("chime_post", q, .75 + i * .03, S.face(q, c))
	for a in [45, 135, 225, 315]:
		S.toro(S.ring(c, a, 5.0), 1.2)
	W.add_chest(S.ring(c, 90, 3.6), 3)


## the first water from p in this direction, a hand above it. y = -99 if there is none
func _shore(p: Vector3, d: Vector3, far: int) -> Vector3:
	for k in far:
		var q := p + d * k
		var w: float = T.water.stands(q.x, q.z)
		if w > -50 and T.h(q.x, q.z) < w - .1:
			q -= d * 1.5
			return Vector3(q.x, maxf(T.h(q.x, q.z), w + .7) + .1, q.z)
	return Vector3(0, -99, 0)


# ------------------------------------------------------------ labyrinths
func _mazes() -> void:
	var look := {"maze_snow": Color(1.05, 1.08, 1.16), "maze_sand": Color(1.08, 1.0, .92), "maze_isle": Color(1.0, 1.0, 1.0)}
	var made := {"maze_snow": "m_rack", "maze_sand": "m_jar", "maze_isle": "m_hedge"}      # a cellar of bottles, a potters' yard, a garden
	for m in T.info.mazes:
		var n: String = m[0]
		var c0: Color = look[n]
		var cell: float = m[3]
		var rows: Array = m[6]
		var N := rows.size()
		var way: float = m[4]
		# walls are thin and ways are wide: where the middle of row or column i lies
		var mid := func(q: float) -> float: return floorf(q / 2.0) * (cell + way) + (cell + way * .5 if int(q) % 2 else cell * .5)
		var at_ := func(x: float, z: float) -> Vector3: return Vector3(m[1] + mid.call(x), m[5], m[2] + mid.call(z))
		for bz in range(0, N, 6):         # in pieces, so that one can fall without the others
			for bx in range(0, N, 6):
				var b: Dictionary = B._new(at_.call(mini(bx + 3, N - 1), mini(bz + 3, N - 1)), "wall", 60)
				for z in range(bz, mini(bz + 6, N)):
					for x in range(bx, mini(bx + 6, N)):
						if rows[z][x] != "#":
							continue
						var o: Vector3 = at_.call(x, z)
						var nx := 2 if x % 2 else 1
						var nz := 2 if z % 2 else 1
						for e in nx * nz:
							var p := o + Vector3((e % nx - (nx - 1) * .5) * way * .5, 0, (e / nx - (nz - 1) * .5) * way * .5)
							var g: float = minf(m[5], T.h(p.x, p.z)) - .5
							for k in 2:
								var v := .90 + .16 * absf(sin((x * 2 + e) * 12.9898 + z * 7.1 + k * 3.3))
								B._pc(b, made[n], Transform3D(Basis(Vector3.UP, (x * 3 + e + z * 5 + k) % 4 * PI / 2) * Basis.from_scale(Vector3(cell / 2.84, 1.3, cell / 2.84)), Vector3(p.x, g + 2.15 + 4.26 * k, p.z)), Vector3(cell * .5, 2.14, cell * .5), Color(c0.r * v, c0.g * v, c0.b * v))
				if b.pc.is_empty():
					B.list.erase(b)
				else:
					B._finish(b, 1300.0)
		var c: Vector3 = at_.call(15, 15)
		W.add_prop({"maze_snow": "brewpot", "maze_sand": "jar_big", "maze_isle": "teapot"}[n], c - Vector3(0, .1, 0), {"maze_snow": 1.9, "maze_sand": 1.1, "maze_isle": .55}[n], .6)
		for i in 4:
			S.fire_bowl(S.ring(c, i * 90 + 45, 5.6), 1.2)
			W.add_chest(S.ring(c, i * 90, 3.4), 3) if i < 2 else S.P("pots", S.ring(c, i * 90, 5.0), 1.1, i)
		_foes(c, {"maze_snow": ["troll", "wraith", "wraith", "ram"], "maze_sand": ["sentry", "scorpion", "skeleton", "sentry"], "maze_isle": ["golem", "weaver", "lurker", "weaver"]}[n], {"big": 1.35, "r": 5.0, "n": "The heart of the maze is yours"})
		# dead ends: a light in some, something forgotten in others
		var k := 0
		for z in range(1, N - 1):
			for x in range(1, N - 1):
				if rows[z][x] == "#" or Vector2(x - 15, z - 15).length() < 5:
					continue
				var free := int(rows[z][x - 1] != "#") + int(rows[z][x + 1] != "#") + int(rows[z - 1][x] != "#") + int(rows[z + 1][x] != "#")
				if free == 1:
					k += 1
					var p: Vector3 = at_.call(x, z)
					if k % 6 == 0:
						W.add_chest(T.at(p), 2)
					elif k % 3 == 1:
						S.P("lantern", p, .9, k); S.light(T.at(p) + Vector3(0, 2, 0), Color("9adcff") if n == "maze_snow" else Color("ffb860"), 9)
					elif k % 6 == 2:
						S.P(["bones", "pots", "tomb"][k % 3], p, .6 if k % 3 == 0 else .9, k)
		for z in [0, N - 1]:       # chimes on both sides of every way in
			for x in N:
				if rows[z][x] != "#":
					var p: Vector3 = at_.call(x, z) + Vector3(0, 0, -3.4 if z == 0 else 3.4)
					for e in [-1, 1]:
						S.P("chime_post", p + Vector3(e * 4.2, 0, 0), 1.2, PI if e > 0 else 0.0)
		for z in N:
			for x in [0, N - 1]:
				if rows[z][x] != "#":
					var p: Vector3 = at_.call(x, z) + Vector3(-3.4 if x == 0 else 3.4, 0, 0)
					for e in [-1, 1]:
						S.P("chime_post", p + Vector3(0, 0, e * 4.2), 1.2, PI / 2 if e > 0 else -PI / 2)


# ------------------------------------------------------------ where they lost
func _field() -> void:
	var c: Vector3 = S.pad("battlefield")
	for i in 15:       # iron giants, up to the chest in the grass
		var q: Vector3 = S.ring(c, i * 137.5, 7.0 + sqrt(float(i)) * 9.0)
		var s := rng.randf_range(.8, 1.5)
		W.add_prop("knight", q - Vector3(0, rng.randf_range(.2, 2.0) * s, 0), s, rng.randf() * TAU)
	for i in 14:
		var q: Vector3 = S.ring(c, i * 97.0 + 20, 9.0 + (i * 7) % 34)
		S.P(["banner", "tomb", "wagon", "banner", "bones", "tomb", "crate"][i % 7], q, 1.0, rng.randf() * TAU)
	for i in 5:
		var a := i * 72.0 + 8
		_own(S.ring(c, a, 34), func(b): _wall(b, S.ring(c, a, 34 + i % 2 * 5), S.ring(c, a + 24, 36), 3.4, Color(.80, .78, .84), .15, 1.0, 1.2))
	S.P("great_bell", c, 1.5, .4)      # it rang once, and then it fell
	for i in 3:
		W.add_chest(S.ring(c, i * 120 + 50, 12.0 + i * 9), 2)
	_foes(S.ring(c, 200, 22), ["squire", "skeleton", "squire", "wraith"], {"big": 1.3})


# ------------------------------------------------------------ warm water, and somebody made of stone who listens
func _springs() -> void:
	var i := 0
	for n in ["springs", "springs2", "springs3"]:
		var c: Vector3 = S.pad(n)
		var back: Vector3 = -S._low(c, 26)
		var ry := atan2(-back.x, -back.z)
		var pot := c + back * 11.5
		pot.y = T.h(pot.x, pot.z) + .3
		W.add_prop("teapot", pot, 1.0, ry)
		var lip: Vector3 = pot - back * 6.7 + Vector3(0, 5.0, 0)
		var y0: float = T.h(c.x, c.z)
		S._ribbon([lip, lip - back * .8 - Vector3(0, .5, 0), lip - back * 1.35 - Vector3(0, 2.4, 0), Vector3(lip.x, y0 - .35, lip.z) - back * 1.6], .8)
		var s := col(c)
		_own(c + back * 12.0, func(b):
			for k in 7:
				var a := (k - 3) * .42
				var q: Vector3 = c + back.rotated(Vector3.UP, a) * 15.5
				if absi(k - 3) > 1:
					_wall(b, T.at(q - back.rotated(Vector3.UP, a + PI / 2) * 2.4), T.at(q + back.rotated(Vector3.UP, a + PI / 2) * 2.4), 4.6 - absf(k - 3) * .9, s, .6, 1.0, 1.1))
		for e in [-1, 1]:
			for k in 2:
				S.lamp(c + back.cross(Vector3.UP) * e * (9.0 + k * .8) + back * (5.0 - k * 5.0))
			S.P("jar_big", c + back.cross(Vector3.UP) * e * 10.0 + back * 9.0, .5 + .1 * e, e)
		for k in 9:
			S.P(["reeds", "rock_0", "reeds"][k % 3], S.ring(c, k * 40 + 10, 9.5 + (k % 2)), .8, rng.randf() * TAU)
		S.light(c + back * 8.0 + Vector3(0, 3.0, 0), [Color("8ae8ff"), Color("ffb0c8"), Color("b8ffa8")][i], 14, false, 1.4)
		_pool(c - back * 1.5, 7.6)
		W.wells.append(c - back * 1.5)
		i += 1


## a hollow with water in it, just below the grass
func _pool(c: Vector3, r: float) -> void:
	var y: float = T.h(c.x, c.z)
	for z in range(-int(r) - 2, int(r) + 3):
		for x in range(-int(r) - 2, int(r) + 3):
			var i: int = (int(c.z + T.H) + z) * T.N + int(c.x + T.H) + x
			var d = (Vector2(x, z).length() + T.nz[4].get_noise_2d(x * 9.0, z * 9.0) * 1.6) / r
			if d < 1.0:
				T.hs[i] = minf(T.hs[i], y - 1.7 * smoothstep(1.0, .62, d))
	for z in range(-3, 4):
		for x in range(-3, 4):
			if Vector2(x, z).length() * 4.0 < r + 3.0:
				T.lv[(int((c.z + T.H) * .25) + z) * 2048 + int((c.x + T.H) * .25) + x] = y - .42
	for z in [-r, r]:
		for x in [-r, r]:
			T.hd[(int(c.z + T.H + z) >> 6) * T.TN + (int(c.x + T.H + x) >> 6)] = true


# ------------------------------------------------------------ far too big to have been alive
func _bones() -> void:
	for n in ["bones1", "bones2"]:
		var c: Vector3 = S.pad(n)
		var d := Vector3(0, 0, 1).rotated(Vector3.UP, .5 if n == "bones1" else -.8)
		var ry := atan2(d.x, d.z)
		var sd := d.cross(Vector3.UP)      # somebody got up from the table a thousand years ago
		for q in [["giant_cup", 17.0, -2.0, 2.0, .3], ["giant_tray", 2.0, 15.0, 1.9, .2], ["giant_spoon", -4.0, -9.0, 1.7, .5], ["jar_big", -19.0, 8.0, 2.1, .4], ["giant_cup", -17.0, -13.0, 1.2, .9], ["great_bell", 9.0, -17.0, 1.1, .2], ["jar_big", -26.0, -1.0, 1.4, .3]]:
			var p: Vector3 = T.at(c + d * q[1] + sd * q[2])
			W.add_prop(q[0], p - Vector3(0, q[4], 0), q[3], ry + q[1] * .21 + q[2] * .13)
		for i in 6:
			S.P(["pots", "bones", "chime_post"][i % 3], S.ring(c, i * 60 + 15, 22 + i % 3 * 4), rng.randf_range(.9, 1.4), rng.randf() * TAU)
		W.add_chest(T.at(c + d * 14.0), 3)
		W.add_chest(T.at(c - d * 28.0), 2)
		_foes(T.at(c - d * 4.0), ["ram", "wraith", "bat"] if n == "bones1" else ["scorpion", "scorpion", "skeleton"], {"big": 1.5})


func _outposts() -> void:
	var i := 0
	for n in ["outpost1", "outpost2", "outpost3"]:
		var c: Vector3 = S.pad(n)
		var s := col(c)
		var Q := Basis(Vector3.UP, i * .7 + .3)
		var R := 11.0
		for k in 4:
			var a: Vector3 = T.at(c + Q * Vector3([-1, 1, 1, -1][k], 0, [-1, -1, 1, 1][k]) * R)
			var e: Vector3 = T.at(c + Q * Vector3([1, 1, -1, -1][k], 0, [-1, 1, 1, -1][k]) * R)
			if k == (i * 2 + 1) % 4:
				town.turret(a, 2.7, 9, {"wt": s, "cap": ["q_cone", "q_cone", "q_onion"][i], "high": 5.0, "rt": [town.RED, town.MOSS, town.GOLD][i], "ry": S.face(a, c)})
			else:
				_own(a, func(b): _round(b, a, 2.3, 4.0 + k, s, S.face(a, c), .55))
			var dir := (e - a).normalized()
			if k == 0:
				var m := (a + e) * .5
				B.arch(T.at(m), atan2(-dir.z, dir.x), 4.2, 3.4, s)
				_own(a, func(b): _wall(b, a + dir * 3.0, m - dir * 3.4, 3.4, s, .7, 1.0))
				_own(e, func(b): _wall(b, m + dir * 3.4, e - dir * 3.0, 3.4, s, .7, 1.0))
			else:
				_own((a + e) * .5, func(b): _wall(b, a + dir * 2.8, e - dir * 2.8, 3.6, s, .3, 1.0))
		_fire(c)
		for a in [70, 200]:
			S.P("tent", S.ring(c, a, 6), 1.0, S.face(S.ring(c, a, 6), c))
		for k in 5:
			S.P(["crate", "barrel", "banner", "crate", "pots"][k], S.ring(c, k * 72 + 30, 7.4), 1.0, rng.randf() * TAU)
		W.add_chest(S.ring(c, 300, 6), 3)
		_foes(c, ["squire", "squire", "sentry"] if i != 2 else ["squire", "skeleton", "troll"], {"big": 1.2, "n": "The outpost is quiet again"})
		i += 1


# ------------------------------------------------------------ out at sea
func _isles() -> void:
	var c: Vector3 = S.pad("castaway")
	town.house(S.ring(c, 200, 8), S.face(S.ring(c, 200, 8), c), "bamboo", 4, 4, 1, {"up": 1.6, "chim": false})
	_fire(c)
	var sea: Vector3 = S._low(c, 60)
	var q := _shore(c, sea, 120)
	if q.y > -5:
		W.add_prop("ship", Vector3(q.x, T.h(q.x, q.z) - 1.4, q.z) - sea * 3.0, 1.0, atan2(sea.x, sea.z) + .5)
	for i in 9:
		S.P(["palm", "crate", "palm", "barrel", "bones", "palm", "log", "crate", "palm"][i], S.ring(c, i * 40 + 8, 6.0 + (i * 5) % 11), 1.0, rng.randf() * TAU)
	for i in 6:      # days, counted
		S.P("menhir", c + Vector3(5.0 + i * .9, 0, -5.0), .35, .1 * i)
	W.add_chest(S.ring(c, 120, 7), 3)
	c = S.pad("frostisle")
	for i in 3:
		var p: Vector3 = S.ring(c, i * 120 + 20, 10)
		B.dome(p, 3.0 - i * .3, S.face(p, c), Color(1.25, 1.42, 1.62))
	for i in 10:
		S.P(["icerock", "crag_1", "icerock"][i % 3] if i % 3 != 1 else "icerock", S.ring(c, i * 36 + 5, 17 + i % 3), rng.randf_range(1.0, 1.9), rng.randf() * TAU)
	W.add_prop("moon_gate", c - Vector3(0, .2, 0), 1.5, S.face(c, c + S._low(c, 50)))
	S.light(c + Vector3(0, 5, 0), Color("9ad8ff"), 15)
	W.add_chest(S.ring(c, 80, 4), 3)
	_foes(c, ["troll", "wraith", "ram"], {"big": 1.5})
	c = S.pad("emberisle")
	for i in 12:
		S.P("basalt", S.ring(c, i * 30, 16.0 + (i % 2) * 2.5), rng.randf_range(1.1, 1.8), rng.randf() * TAU)
	for i in 6:
		S.fire_bowl(S.ring(c, i * 60 + 30, 10), 1.6)
	W.add_prop("brewpot", c - Vector3(0, .1, 0), 2.4, 0)
	W.add_chest(S.ring(c, 45, 4), 3); W.add_chest(S.ring(c, 225, 4), 3)
	_foes(c, ["golem", "imp", "imp"], {"big": 1.7})


# ------------------------------------------------------------ nobody finished the roof, and then nobody was left to
func _cathedral() -> void:
	var c: Vector3 = S.pad("cathedral")
	var s := Color(1.10, 1.06, 1.0)
	var low: Vector3 = S._low(c, 60)
	var ry := atan2(low.x, low.z)
	var Q := Basis(Vector3.UP, ry)
	var at_ := func(x: float, z: float) -> Vector3: return T.at(c + Q * Vector3(x, 0, z))
	for e in [-1, 1]:
		town.turret(at_.call(e * 9.5, 22), 3.0, 14 if e < 0 else 9, {"wt": s, "cap": "q_cone" if e < 0 else "", "high": 9.0, "rt": town.ROOF_BLUE, "ry": ry})
		for i in 6:            # the aisles
			B.arch(at_.call(e * 6.2, 15.5 - i * 6.0), ry + PI / 2, 4.6, 6.0 if i != 3 or e < 0 else 3.0, s, 1.1)
			if (i + int(e > 0)) % 4 != 2:
				_own(at_.call(e * 11.5, 15.5 - i * 6.0), func(b): _wall(b, at_.call(e * 11.5, 18.4 - i * 6.0), at_.call(e * 11.5, 12.6 - i * 6.0), 7.0, s, .35, 1.0))
			S.P("bench", at_.call(e * 2.6, 13 - i * 3.4), 1.1, ry + PI)
	B.arch(at_.call(0, 22), ry, 6.4, 7.0, s, 2.0)
	for z in [9.5, -2.5, -14.5]:     # what still spans the nave
		B.arch(at_.call(0, z), ry, 11.0, 9.0, s, 1.2)
	_own(at_.call(0, -22), func(b):
		for i in 9:                   # the round end
			var a := (i - 4) * .36
			var p := func(q: float) -> Vector3: return at_.call(sin(q) * 11.5, -14.0 - cos(q) * 10.0)
			_wall(b, p.call(a - .18), p.call(a + .18), 9.5 - absf(i - 4) * .8, s, .75, 1.0, 1.2))
	S.P("tree_ancient", at_.call(0, -17.5), 1.15, ry)      # it came up through the floor, and now it holds what is left
	S.light(at_.call(0, -15) + Vector3(0, 6, 0), Color("ffe6b0"), 18, false, 1.5)
	for i in 6:
		S.P("lantern" if i % 2 else "brazier", at_.call((i % 2 * 2 - 1) * 4.2, -10.0 - (i / 2) * 2.6), 1.0, i)
	for i in 10:
		S.P("tomb", at_.call(17.0 + (i % 3) * 2.6, 9.0 - (i / 3) * 3.6), 1.0, ry + rng.randf_range(-.2, .2))
	W.add_chest(at_.call(0, -12.0), 3); W.add_chest(at_.call(-9, -8), 2)
	_foes(at_.call(0, 0), ["skeleton", "wraith", "skeleton", "squire"], {"big": 1.3, "r": 4.0})


# ------------------------------------------------------------ what is left of everybody else
func _ruins() -> void:
	var i := 0
	var giants := 0
	for q in T.info.ruins:
		var p: Vector3 = S.at(q[0], q[1])
		var bi := int(q[2])
		var ry: float = q[4]
		var c: Color = STONE[bi]
		var Q := Basis(Vector3.UP, ry)
		var at_ := func(x: float, z: float) -> Vector3: return T.at(p + Q * Vector3(x, 0, z))
		match T.info.kits[int(q[3])]:
			"tower":
				_own(p, func(b): _round(b, p, 3.2, 9.0 + i % 4 * 1.5, c, ry, .6))
				_own(at_.call(7, 2), func(b): _wall(b, at_.call(4, -3), at_.call(12, 3), 2.8, c, .1, 1.0))
			"gate":
				B.arch(p, ry, 4.8, 4.6, c, 1.5)
				_own(p, func(b):
					_wall(b, at_.call(4.4, 0), at_.call(11, .8), 5.0, c, .15, .9, 1.2)
					_wall(b, at_.call(-11, -.8), at_.call(-4.4, 0), 5.0, c, .15, .9, 1.2))
				S.P("jar_big", at_.call(4.2, 3.4), .8, ry); S.P("chime_post", at_.call(-3.6, 2.6), 1.1, ry + PI)
			"hall":
				B.hall(p, ry, 4, 6, 3.6, 5.6, c, .45)
			"pillars":
				for k in 10:
					S.P("pillar_b" if (k * 7 + i) % 3 == 0 else "pipe_col", at_.call((k % 2 * 2 - 1) * 3.6, (k / 2 - 2) * 4.2), rng.randf_range(1.0, 1.3), ry + (PI if k % 2 else 0.0))
				W.add_prop("brewpot", at_.call(0, -11.5), 1.7, ry)
			"bridgehead":
				for k in 3:
					B.arch(at_.call(0, k * 6.6 - 6.6), ry + PI / 2, 5.2, 1.2 + k * 1.7, c, 3.0)
				S.P("jar_big", at_.call(4.2, -12), .9, ry + PI); S.P("jar_big", at_.call(-4.2, -12), .75, ry + 1.0)
			"well":
				S.P("well", p, 1.2, ry); S.P("bench", at_.call(3, 0), 1.0, ry - PI / 2)
				S.P(TREES[bi], at_.call(-5, -4), 1.1, ry)
				_own(p, func(b): _round(b, p, 6.5, 2.2, c, ry, .8))
			"chapel":
				B.arch(at_.call(0, 6), ry, 3.0, 3.4, c, 1.0)
				_own(p, func(b):
					for e in [-1, 1]:
						_wall(b, at_.call(e * 4.4, 6), at_.call(e * 4.4, -6), 4.6, c, .35, 1.0)
						_wall(b, at_.call(e * 4.4, 6), at_.call(e * 2.6, 6), 5.0, c, .8, 1.0)
						_wall(b, at_.call(e * 4.4, -6), at_.call(0, -6), 6.4, c, .7, 1.0))
				S.P("jar_big", at_.call(0, -4.0), .62, ry)
				for e in [-1, 1]:
					S.P("bench", at_.call(e * 1.9, .6), 1.0, ry + PI); S.P("bench", at_.call(e * 1.9, 2.8), 1.0, ry + PI)
			"wallrun":
				for k in 3:
					_own(at_.call(k * 11 - 11, 0), func(b): _wall(b, at_.call(k * 11 - 16, sin(k) * 2), at_.call(k * 11 - 6, sin(k + 1.0) * 2), 5.4, c, .15, 1.0, 1.3))
				_own(at_.call(17, 1), func(b): _round(b, at_.call(18, 1.4), 2.6, 6.5, c, ry, .7))
			"giant":
				var a_: String = ["giant_cup", "teapot", "giant_tray", "great_bell"][giants % 4]
				giants += 1
				W.add_prop(a_, p - Vector3(0, .3, 0), {"giant_cup": 1.7, "teapot": 1.0, "giant_tray": 1.6, "great_bell": 1.5}[a_], ry)
				for k in 4:
					S.P(["jar_big", "pots", "giant_spoon", "jar_big"][k], S.ring(p, k * 90 + 30, 13), [.9, 1.5, .9, .6][k], k)
			"spiral":
				for k in 15:
					var r := 11.5 - k * .62
					var s := T.at(p + Q * Vector3(sin(k * .62), 0, cos(k * .62)) * r) as Vector3
					S.P("chime_post", s, .75 + k * .03, S.face(s, p) + PI / 2)
				W.add_prop("brewpot", p, 1.4, ry); S.light(p + Vector3(0, 2.6, 0), Color("ffb060"), 9)
			"graves":
				for k in 12:
					if (k * 5 + i) % 7:
						S.P("tomb", at_.call((k % 4 - 1.5) * 2.6, (k / 4 - 1) * 3.4), rng.randf_range(.85, 1.2), ry + rng.randf_range(-.25, .25))
				S.P("tree_dead", at_.call(-7, -5), 1.1, ry); S.lamp(at_.call(0, 7.5))
				_own(p, func(b): _wall(b, at_.call(-7, -7), at_.call(7, -7), 1.8, c, .3, 1.0, .8))
			"amphi":
				_own(p, func(b):
					for r in 3:
						var n := 9 + r * 3
						for k in n:
							if (k * 3 + r + i) % 8 == 5:
								continue
							var a := -1.35 + 2.7 * (k + .5) / n
							var s: Vector3 = p + Q * Vector3(sin(a), 0, cos(a)) * (7.5 + r * 2.0)
							_st(b, Vector3(s.x, maxf(T.h(s.x, s.z), p.y) + .1 + r * .5, s.z), ry + a, Vector3(2.7 * (7.5 + r * 2) / n * 1.02, 1.3 + r * .3, 2.0), c))
				B.arch(at_.call(0, -5), ry, 5.0, 3.6, c, 1.2)
		if i % 3 != 2:
			W.add_chest(at_.call(1.6, -1.8), 2 if i % 3 == 0 else 1)
		if i % 4 == 2:
			_foes(p, FOES[bi], {"n": "The ruin is quiet again"})
		i += 1


func _camps() -> void:
	var i := 0
	for q in T.info.camps:
		var c: Vector3 = S.at(q[0], q[1])
		_fire(c, Color("ff8a3a"), 11)
		for k in 2 + i % 2:
			var p: Vector3 = S.ring(c, k * 118.0 + i * 40, 7.0)
			S.P("tent", p, 1.0, S.face(p, c))
		for k in 5:
			S.P(["totem", "crate", "barrel", "log", "bones"][(k + i) % 5], S.ring(c, k * 72 + 33 + i * 40, 5.0 + k * .9), 1.0 if (k + i) % 5 < 4 else .5, rng.randf() * TAU)
		W.add_chest(S.ring(c, 200 + i * 40, 4.6), 2 + int(i % 3 == 0))
		_foes(c, FOES[int(q[2])], {"big": 1.0 + .25 * (i % 2)})
		i += 1


# ------------------------------------------------------------ streams that come down in steps
func _steps() -> void:
	var turned := 0
	for q in T.info.steps:
		var u := Vector3(q[2], 0, q[3])
		var c := Vector3(q[0], 0, q[1])
		var top: float = q[4]
		var low: float = q[5]
		if top - low < 1.5:
			continue
		# which way is down? The water knows best
		var dn := Vector3.ZERO
		for i in 24:
			var e := Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24))
			for r in [5.0, 8.0, 11.0]:
				var y: float = T.water.stands(c.x + e.x * r, c.z + e.z * r)
				if y > .01 and T.h(c.x + e.x * r, c.z + e.z * r) < y + .3:
					dn += e * (1.0 if absf(y - low) < absf(y - top) else -1.0)
		if dn.length() > 4.0:
			if dn.dot(u) < 0:
				turned += 1
			u = dn.normalized()
		T.water.spouts.append(c)
		var pts := []
		var on := -99.0
		for i in range(-6, 9):        # where the bed lets go
			var p := c + u * i
			if T.h(p.x, p.z) > top - 1.6:
				on = i
		if on < -50:
			on = -1.0
		var a := c + u * (on - 2.0)
		pts.append(Vector3(a.x, top + .12, a.z))
		a = c + u * (on + .4)
		pts.append(Vector3(a.x, top + .02, a.z))
		for k in 3:
			var t := (k + 1) / 3.0
			var d := c + u * (on + .4 + 2.6 * sqrt(t))
			var y := lerpf(top, low, t * t * .55 + t * .45)
			pts.append(Vector3(d.x, maxf(y, T.h(d.x, d.z) + .35) if k < 2 else low + .1, d.z))
		S._ribbon(pts, q[6] * .82, true)
	print("   land steps the wrong way round: ", turned, " of ", T.info.steps.size())


# ------------------------------------------------------------ the ways down
const DEEP := {
	"mine": {"foes": [["bat", "grub", "grub"], ["golem", "bat", "grub"], ["golem", "golem", "shaman"]], "props": ["crate", "barrel", "log", "rock_0"], "lamp": "lantern", "c": Color("ffb860"), "den": Color(.36, .27, .20, .5)},
	"icecave": {"foes": [["wraith", "bat", "bat"], ["ram", "wraith", "wraith"], ["troll", "wraith", "ram"]], "props": ["icerock", "icerock", "rock_1", "bones"], "lamp": "toro", "c": Color("b4e4ff"), "den": Color(.46, .66, .82, .5)},
	"lavatube": {"foes": [["imp", "imp", "bat"], ["golem", "imp", "imp"], ["golem", "imp", "golem"]], "props": ["basalt", "rock_2", "basalt", "bones"], "lamp": "brazier", "c": Color("ff7a30")},
	"crypt": {"foes": [["skeleton", "bat", "skeleton"], ["wraith", "skeleton", "skeleton"], ["squire", "wraith", "skeleton"]], "props": ["tomb", "tomb", "pots", "bones"], "lamp": "brazier", "c": Color("ffa050"), "den": Color(.34, .34, .42, 1.0)},
	"serpents": {"foes": [["weaver", "bat", "lurker"], ["lurker", "weaver", "weaver"], ["weaver", "lurker", "snapper"]], "props": ["totem", "mushrock", "pots", "bones"], "lamp": "toro", "c": Color("9aff9a"), "den": Color(.20, .34, .20, .5)},
	"tomb": {"foes": [["scorpion", "bat", "scorpion"], ["skeleton", "sentry", "scorpion"], ["sentry", "sentry", "skeleton"]], "props": ["pots", "pipe_col", "pots", "bones"], "lamp": "brazier", "c": Color("ffc060"), "den": Color(.66, .50, .28, 1.0)},
}


## a way into the hill: three halls, each deeper than the last. Of all the ways, the one with rock over it from end to end
func _plan(n: String) -> Dictionary:
	var c: Vector3 = S.pad(n)
	var best := -1e9
	var out := {}
	for k in 48:
		var u := Vector3(cos(k * TAU / 48), 0, sin(k * TAU / 48))
		var at0 := c + u * 5.0       # it begins where the ground is about to rise
		for i in 30:
			var q := c + u * (5.0 + i)
			if T.h(q.x, q.z) > c.y + 1.2:
				break
			at0 = q
		for deep in [1.0, 1.3, 1.6]:
			for bend in [-1.0, 1.0]:
				var d := _way(at0, c.y, u, bend, deep)
				var s: float = -deep * 6.0 - at0.distance_to(c) * .3
				for i in range(1, d.way.size() - 1):
					for j in 6:
						s += _over(d.way[i].lerp(d.way[i + 1], j / 6.0), 8.0) * (.4 if i == 1 else 1.0)
				for h in d.halls + [[d.nook, 3.0]]:
					for j in 8:
						s += _over(h[0] + Vector3(cos(j * PI / 4), 0, sin(j * PI / 4)) * h[1], 12.0)
				if s > best:
					best = s
					out = d
	return out


## how much rock is missing overhead, and nothing good can come of a lake up there
func _over(p: Vector3, want: float) -> float:
	return minf(0.0, T.h(p.x, p.z) - p.y - want) - (30.0 if T.water.stands(p.x, p.z) > -50.0 and T.h(p.x, p.z) < T.water.stands(p.x, p.z) else 0.0)


func _way(at0: Vector3, y: float, u: Vector3, bend: float, deep: float) -> Dictionary:
	var sd := u.cross(Vector3.UP) * bend
	var way := []
	for q in [[-4, 0, -.2], [14, 0, 5], [30, 6, 10], [48, 9, 12], [66, -4, 17], [82, -16, 20], [100, -12, 24], [118, 4, 26]]:
		way.append(Vector3(at0.x, y - q[2] * (deep if q[2] > 0 else 1.0), at0.z) + u * q[0] + sd * q[1])
	return {"way": way, "halls": [[way[3], 9.0], [way[5], 11.0], [way[7], 14.0]], "u": u, "nook": Vector3(at0.x, y - 13 * deep, at0.z) + u * 44 + sd * 27}


func _dig(d: Dictionary) -> void:
	var V = T.caves
	var up := Vector3(0, 2.3, 0)
	for i in d.way.size() - 1:
		V.bore(d.way[i] + up, d.way[i + 1] + up, 2.9, 2.9, .10)
	V.bore(d.halls[0][0] + up, d.nook + up, 2.3, 2.6, .12)
	for h in d.halls:           # wide and flat: many narrow passes side by side
		var r: float = h[1]
		var hi := 4.6 if r < 13 else 5.6
		var x := -r + hi * .8
		while x < r - hi * .8 + .1:
			var L := sqrt(maxf(0.0, r * r - x * x)) - hi * .6
			if L > 0:
				V.bore(h[0] + Vector3(x, hi - .1, -L), h[0] + Vector3(x, hi - .1, L), hi, hi, .06)
			x += 2.6


func _deep() -> void:
	var V = T.caves
	var f := "res://data/holes.tile"
	var plans := {}
	if FileAccess.file_exists(f):
		var d: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(f).decompress_dynamic(400000000, FileAccess.COMPRESSION_GZIP))
		plans = d.plans
		V.lay(d.holes)
	else:
		for n in DEEP:
			plans[n] = _plan(n)
		for n in DEEP:
			_dig(plans[n])
		V.lay(V.whole())
	W.deep = plans
	for t in V.base:         # every hole looks like the place it belongs to
		var p := Vector3((t & 511) * 16 + 8 - T.H, 0, (t >> 9) * 16 + 8 - T.H)
		for n in DEEP:
			if DEEP[n].has("den") and Vector2(p.x - plans[n].way[0].x, p.z - plans[n].way[0].z).length() < 190.0:
				V.look[t] = DEEP[n].den
	W.riddles = load("res://scripts/riddles.gd").new()
	W.riddles.setup(W)
	for n in DEEP:
		_furnish(n, plans[n])


func _in(k: String, p: Vector3, s := 1.0, ry := 0.0) -> Vector3:
	var y: float = T.caves.under(p.x, p.z, p.y + 1.5)
	var q := Vector3(p.x, y - .06, p.z)
	if k != "":
		W.add_prop(k, q, s * W.TREE[k][1], ry)
	return q


## how far from where people walk
func _off(p: Vector3, d: Dictionary) -> float:
	var l := 1e9
	for w in [d.way, [d.halls[0][0], d.nook]]:
		for i in w.size() - 1:
			l = minf(l, Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(w[i].x, w[i].z), Vector2(w[i + 1].x, w[i + 1].z)).distance_to(Vector2(p.x, p.z)))
	return l


func _furnish(n: String, d: Dictionary) -> void:
	var o: Dictionary = DEEP[n]
	var c: Vector3 = S.pad(n)
	var u: Vector3 = d.u
	var ry := atan2(-u.x, -u.z)
	var s := col(c)
	# ---- the door
	var m: Vector3 = d.way[0] + u * 1.5
	W.add_prop("cask_door", Vector3(m.x, c.y - .35, m.z), 1.0, ry)
	for e in [-1, 1]:
		S.P({"mine": "lantern", "icecave": "toro", "lavatube": "brazier", "crypt": "chime_post", "serpents": "pipe_col", "tomb": "pots"}[n], m - u * 6.6 + u.cross(Vector3.UP) * e * 4.2, 1.2, ry)
	S.light(Vector3(m.x, c.y + 3.0, m.z) - u * 3.0, o.c, 12)
	S.P("sign", m - u * 9.0 + u.cross(Vector3.UP) * 3.0, 1.0, ry)
	# ---- lights along the way, at the left hand
	for i in range(1, d.way.size() - 1):
		if i in [3, 5]:
			continue
		var a: Vector3 = (d.way[i + 1] - d.way[i - 1]).normalized()
		var p: Vector3 = _in(o.lamp, d.way[i] + a.cross(Vector3.UP) * 1.9, .75, atan2(a.x, a.z))
		S.light(p + Vector3(0, 1.9, 0), o.c, 12, false, 1.7)
	# ---- the halls
	for k in 3:
		var h: Vector3 = d.halls[k][0]
		var r: float = d.halls[k][1]
		var stage := Vector3(0, -999, 0)      # where the riddle stands: as far from the road through as it goes
		var room := 0.0
		if k < 2:
			var kind: String = W.riddles.WHICH[n][k][0]
			var best := -1.0
			for j in 24:
				var q := h + Vector3(cos(j * PI / 12), 0, sin(j * PI / 12)) * (r * .46)
				if _off(q, d) > best:
					best = _off(q, d)
					stage = q
			var out: Vector3 = d.way[4 + k * 2] - h
			out.y = 0
			out = out.normalized()
			if kind == "path":
				stage = h
			room = 5.0 if kind == "path" else 4.2
			var f := out if kind == "path" else h - stage
			var g: Vector3 = d.way[4 + k * 2]
			var a: Vector3 = (d.way[5 + k * 2] - d.way[3 + k * 2])
			a.y = 0
			W.riddles.add(n, k, _in("", stage), f.normalized(), h, g + Vector3(0, 2.3, 0), a.normalized(), _in("", h + out.rotated(Vector3.UP, .42) * (r * .80)))
			if kind != "path":
				S.light(_in("", stage) + Vector3(0, 3.0, 0), o.c.lerp(Color(1, 1, 1), .4), 9.0, false, 1.6)
		for i in 4 + k:
			var a := (i + .5) * TAU / (4 + k) + k
			var e := Vector3(cos(a), 0, sin(a))
			var at_ := h + e * (r * .62)
			for j in 26:          # nobody puts a lamp in the middle of the road
				if _off(at_, d) > 3.0 and Vector2(at_.x - stage.x, at_.z - stage.z).length() > room + .5:
					break
				at_ = h + e.rotated(Vector3.UP, (j + 1) * .24) * (r * .62)
			var p: Vector3 = _in(o.lamp, at_, 1.0, a)
			if i % 2 == 0:
				S.light(p + Vector3(0, 2.2, 0), o.c, r + 5.0, false, 1.9)
			if o.get("den", Color(0, 0, 0, 0)).a > .75 and _off(h + e.rotated(Vector3.UP, .25) * (r * .55), d) > 3.0 and Vector2(h.x - stage.x, h.z - stage.z).distance_to(-Vector2(e.x, e.z).rotated(-.25) * (r * .55)) > room + 1.0:     # columns, where it was built and not found
				var q: Vector3 = _in("", h + e.rotated(Vector3.UP, .25) * (r * .55))
				_own(q, func(b):
					for y in 11:
						_st(b, q + Vector3(0, y * .95 + .3, 0), a + (y % 2) * PI / 4, Vector3(1.5 if y in [0, 8] else 1.05, .95, 1.5 if y in [0, 8] else 1.05), s))
			if _off(h + e.rotated(Vector3.UP, .5) * (r * .74), d) > 2.2 and Vector2(h.x - stage.x, h.z - stage.z).distance_to(-Vector2(e.x, e.z).rotated(-.5) * (r * .74)) > room + .6:
				_in(o.props[(i + k) % 4], h + e.rotated(Vector3.UP, .5) * (r * .74), rng.randf_range(.7, 1.0) * (.6 if o.props[(i + k) % 4] in ["bones", "obelisk"] else 1.0), rng.randf() * TAU)
		_foes(_in("", h), o.foes[k], {"in": true, "r": r * .45, "big": [1.0, 1.25, 1.7][k], "n": ["The first hall is clear", "The second hall is clear", "Nothing down here moves any more"][k]})
	W.add_chest(_in("", d.nook) + Vector3(0, .05, 0), 2)
	S.light(_in("", d.nook) + Vector3(0, 2, 0), o.c, 8)
	var h2: Vector3 = d.halls[2][0]
	for i in 3:
		W.add_chest(_in("", h2 + u.rotated(Vector3.UP, (i - 1) * .5) * 9.5) + Vector3(0, .05, 0), 3)
	if n == "mine":          # props that still hold the roof up
		for i in range(1, 7):
			var a: Vector3 = (d.way[i + 1] - d.way[i]).normalized()
			var p: Vector3 = _in("", d.way[i].lerp(d.way[i + 1], .5))
			var b: Dictionary = B._new(p, "wall", 60)
			var Q := Basis(Vector3.UP, atan2(a.x, a.z))
			for e in [-1, 1]:
				B._pc(b, "p_beam", Transform3D(Q * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(3.4, 1.8, 1.8)), p + Q * Vector3(e * 1.9, 1.6, 0)), Vector3(1.7, .18, .18))
			B._pc(b, "p_beam", Transform3D(Q * Basis.from_scale(Vector3(4.2, 1.8, 1.8)), p + Vector3(0, 3.3, 0)), Vector3(2.1, .18, .18))
			B._finish(b, 200.0)
