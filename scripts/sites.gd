extends RefCounted
## Everywhere somebody once built something: villages, ruins, camps, bridges and shrines.
const D3 := PI / 180.0
var W
var T
var B
var rng := RandomNumberGenerator.new()


var town               # who builds the houses
var ward               # who builds on the island behind the walls
var lands              # and everything out in the wide country


func at(x: float, z: float) -> Vector3:
	return T.at(Vector3(x, 0, z))


func pad(n: String) -> Vector3:
	var q: Array = T.info.pads[n]
	return at(q[0], q[1])


func P(k: String, p: Vector3, s := 1.0, ry := 0.0) -> void:
	W.add_prop(k, T.at(p) - Vector3(0, .06, 0), s * W.TREE[k][1], ry)


## a boat: on the water where there is some, else pulled up on the sand
func afloat(p: Vector3, s := 1.0, ry := 0.0) -> void:
	var q: Vector3 = T.at(p)
	W.add_prop("boat", Vector3(q.x, maxf(q.y - .06, .05), q.z), s * W.TREE.boat[1], ry)


func ring(c: Vector3, a: float, r: float) -> Vector3:
	return T.at(c + Vector3(cos(a * D3), 0, sin(a * D3)) * r)


func face(p: Vector3, c: Vector3) -> float:
	return atan2(c.x - p.x, c.z - p.z)


func lamp(p: Vector3) -> void:
	P("lantern", p, 1.0, rng.randf() * TAU)
	light(T.at(p) + Vector3(0, 2.1, 0), Color("ffb860"), 11, true)


func light(p: Vector3, c: Color, r: float, night := false, e := 1.8) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = r
	l.light_energy = 0.0 if night else e
	l.position = p
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70
	l.distance_fade_length = 25
	if night:
		l.add_to_group("lamps")
	W.add_child(l)
	return l


func build(w) -> void:
	W = w
	T = G.terrain
	B = w.B
	rng.seed = 41
	for n in T.info.pads:
		W.spots[n] = pad(n)
	town = load("res://scripts/town.gd").new(self)
	lands = load("res://scripts/lands.gd").new(self)
	ward = load("res://scripts/ward.gd").new(self)
	for q in [_home, _village, _castle, _wilds, _camps, _roads, _far_places, town.villages, town.capital, ward.build, _dens, lands.build, _magic, _lava, _falls, _lanes]:
		var t := Time.get_ticks_msec()
		q.call()
		if (G.test or G.shot) and Time.get_ticks_msec() - t > 60:
			print("built   ", q.get_method(), " ", Time.get_ticks_msec() - t, " ms")
	W.gems = load("res://scripts/gems.gd").new()
	W.add_child(W.gems)
	W.gems.setup(W)
	W.kettles = load("res://scripts/kettles.gd").new()
	W.add_child(W.kettles)
	W.kettles.setup(W)


## people walk where people walk (lanes.gd), and leave things about
func _lanes() -> void:
	for q in [["village", 48.0, "green"], ["amberfield", 34.0, "green"], ["mossbeck", 32.0, "green"], ["frosthollow", 30.0, "cold"], ["oasis", 36.0, "dry"], ["saltmarrow", 34.0, "sea"], ["windwhistle", 30.0, "cold"], ["stilts", 26.0, "bog"], ["docks", 26.0, "sea"], ["bazaar", 28.0, "dry"]]:
		town.lived(q[0], q[1], q[2])
	var L = load("res://scripts/lanes.gd").new(self)
	for q in [["village", 48.0, 6.0], ["amberfield", 34.0, 6.5], ["mossbeck", 32.0, 6.0], ["frosthollow", 30.0, 6.5], ["oasis", 36.0, 8.0], ["saltmarrow", 34.0, 5.5], ["windwhistle", 30.0, 7.5], ["stilts", 26.0, 4.0], ["igloos", 24.0, 5.0], ["tribe", 24.0, 6.0], ["bazaar", 28.0, 9.0], ["stable", 22.0, 5.0], ["docks", 26.0, 4.0],
			["inn_west", 18.0, 3.0], ["inn_south", 18.0, 3.0], ["inn_north", 18.0, 3.0], ["inn_east", 18.0, 3.0], ["inn_dune", 18.0, 3.0]]:
		if W.spots.has(q[0]):
			L.town(q[0], q[1], q[2])
	L.done()


func _home() -> void:
	W.add_prop("tree_ancient", at(-34, -34) - Vector3(0, .3, 0), 1.35, .6)
	B.cottage(at(-6, -5), .35, 5, 4)
	W.cauldron = W._static("cauldron", at(3.2, 1.2), 0, 1.15)
	W.cauldron.set_meta("e", W.solid(W.cauldron.position, .75, 1.4))
	var l := light(Vector3.ZERO, Color("6affa0"), 6)
	W.remove_child(l)
	W.cauldron.add_child(l)
	l.position = Vector3(0, 1.4, 0)
	for q in [["stump", 7, -3], ["barrel", -1.6, -1.0], ["barrel", -2.5, -.5], ["log", -12, 6], ["crate", -9.8, -1.5]]:
		P(q[0], Vector3(q[1], 0, q[2]), 1.0, rng.randf() * TAU)
	for i in 9:
		var a := 100.0 + i * 17
		P("fence", ring(Vector3.ZERO, a, 17), 1.0, -a * D3 + PI / 2)
	lamp(Vector3(6.5, 0, 4.0))
	P("sign", Vector3(8, 0, 8), 1.0, .8)
	B.tower(pad("mill"), 3.4, 15, true)
	for i in 4:
		P("haybale", ring(pad("mill"), 40 + i * 50, 8.5), 1.0, rng.randf() * TAU)


func _village() -> void:
	var c := pad("village")
	P("well", c, 1.0, .4)
	for q in [[52, 20, 5, 4], [122, 20, 6, 4], [160, 21, 4, 4], [250, 20, 5, 4], [325, 21, 6, 5], [38, 34, 4, 5], [110, 34, 5, 4], [182, 34, 4, 4], [262, 34, 5, 4], [342, 35, 5, 4]]:
		var p := ring(c, q[0], q[1])
		B.cottage(p, face(p, c) + rng.randf_range(-.25, .25), q[2], q[3], Color(0, 0, 0, 0), 0.0, 2 if int(q[0]) in [52, 160, 325, 110, 262] else 1)
		var sd := (p - c).normalized().cross(Vector3.UP)
		P(["barrel", "crate", "haybale", "barrel"][rng.randi() % 4], p + sd * (q[2] * .5 + 1.3) + (c - p).normalized() * 1.5, 1.0, rng.randf() * TAU)
		if rng.randf() < .7:
			P("bush", p - sd * (q[2] * .5 + 1.2), 1.0, rng.randf() * TAU)
	B.tower(ring(c, 140, 36), 3.2, 20, false, true, Color(1.02, 1.0, 1.08), Color(.62, .5, 1.35))
	W.spots["wizards"] = ring(c, 140, 30)
	P("statue", ring(c, 285, 9), 1.0, face(ring(c, 285, 9), c))
	# Mogwort and his table: you walk around it now, not through it
	var s := at(37, 27)
	W.spots["stall"] = s
	var ry := face(s, c)
	W.stand = W.add_prop("stall", s, 1.1, ry)
	W.stand0 = W.stand
	for a in [20, 88, 208, 292, 45, 130, 235]:
		lamp(ring(c, a, 13 if a in [45, 130, 235] else 24) + Vector3(2.4, 0, 0))
	for a in range(0, 360, 9):
		if [17, 87, 210, 290].all(func(q): return absf(wrapf(a - q, -180, 180)) > 8):
			P("fence", ring(c, a, 43), 1.0, -a * D3 + PI / 2)
	P("sign", ring(c, 203, 40), 1.0, 2.4)
	for q in [[78, 14, "stall_0"], [195, 13, "stall_1"], [330, 14, "stall_1"]]:
		P(q[2], ring(c, q[0], q[1]), 1.0, face(ring(c, q[0], q[1]), c))
	for a in [17, 87, 210, 290]:   # a gate with flags at every road
		for e in [-6, 6]:
			P("banner", ring(c, a + e, 43), 1.0, face(ring(c, a, 43), c))
	for a in [62, 150, 240, 345]:
		P("pots", ring(c, a, 17.5), 1.0, rng.randf() * TAU)
	P("owl", ring(c, 215, 37), .9, face(ring(c, 215, 37), c) + PI)
	P("campfire", ring(c, 100, 9), 1.0)
	light(ring(c, 100, 9) + Vector3(0, 1.0, 0), Color("ff9a4a"), 9)


func _castle() -> void:
	var c := pad("castle")
	B.tower(ring(c, 268, 9), 5.0, 26)
	var ps := []
	for q in [[60, 23, 3.0, 15], [132, 23, 3.0, 18], [190, 24, 3.2, 12], [250, 26, 3.4, 21], [310, 25, 3.0, 14], [5, 24, 3.2, 17]]:
		var p := ring(c, q[0], q[1])
		ps.append(p)
		B.tower(p, q[2], q[3])
	for i in 5:
		B.wall(ps[i + 1], ps[(i + 2) % 6], 9)
	for i in 14:
		var p := ring(c, rng.randf() * 360, rng.randf_range(6, 17))
		P(["rock_0", "pillar_b", "bush", "crate", "tomb"][i % 5], p, rng.randf_range(.6, 1.0), rng.randf() * TAU)
	for i in 8:
		P("tomb", ring(c, 100, 32) + Vector3(-9 + (i % 4) * 3.2, 0, (i / 4) * 3.4), 1.0, rng.randf_range(-.2, .2))
	W.add_chest(ring(c, 268, 9), 3)
	B.tower(ring(c, 215, 17), 2.6, 30, false, true)   # two spires still have their roofs
	B.tower(ring(c, 300, 14), 2.2, 24, false, true)
	B.arch(ring(c, 96, 23), face(ring(c, 96, 23), c), 6.0, 5.0)
	B.arch(ring(c, 96, 33), face(ring(c, 96, 33), c), 5.0, 3.6)
	for a in [84, 108]:
		P("knight", ring(c, a, 29), .75, face(ring(c, a, 29), ring(c, 96, 60)))
		P("banner", ring(c, a, 21), 1.5, face(ring(c, a, 21), ring(c, 96, 60)))
	for a in [60, 160, 240]:
		P("brazier", ring(c, a, 13), 1.2)
		light(ring(c, a, 13) + Vector3(0, 2.2, 0), Color("ff9a4a"), 10)


func _wilds() -> void:
	# broken watchtowers beside the roads
	for n in ["watch1", "watch2"]:
		B.tower(pad(n), 3.0, 14)
		W.add_chest(ring(pad(n), 90, 6), 2)
	# sunken temple of the autumn hills
	var c := pad("temple")
	for i in 14:
		var a := i * 360.0 / 14
		P("pillar_b" if i % 4 == 2 else "pillar", ring(c, a, 19), rng.randf_range(1.2, 1.5), rng.randf() * TAU)
	for i in 6:
		P("pillar_b" if i % 3 == 1 else "pillar", ring(c, i * 60 + 10, 10), 1.2, rng.randf() * TAU)
	P("obelisk", c, 1.5, .3)
	P("statue", ring(c, 100, 14), 1.4, 0)
	P("statue", ring(c, 128, 14), 1.4, 0)
	B.wall(ring(c, 200, 27), ring(c, 250, 27), 6, Color(1.05, .98, .86))
	B.wall(ring(c, 290, 27), ring(c, 335, 27), 5, Color(1.05, .98, .86))
	W.add_chest(ring(c, 10, 4), 3)
	# the great pyramid
	c = pad("pyramid")
	B.pyramid(c, 40, 13, Color(1.38, 1.08, .66))
	W.add_chest(c, 3)
	W.add_chest(c + Vector3(3, 0, -2), 3)
	for a in [60, 120]:
		P("obelisk", ring(c, a, 33), 1.7, 0)
	for a in [70, 82, 98, 110]:
		P("statue", ring(c, a, 28), 1.2, 0)
	for i in 6:
		P("pillar_b", ring(c, 180 + i * 34, 34), 1.3, rng.randf() * TAU)
	# mossy steps in the jungle
	c = pad("jungleruin")
	B.pyramid(c, 21, 6, Color(.62, .82, .56), 1.6)
	W.add_chest(c, 3)
	for i in 8:
		P("totem" if i % 2 == 0 else "pillar_b", ring(c, i * 45 + 20, 18), 1.2, rng.randf() * TAU)
	# standing stones
	c = pad("circle")
	for i in 11:
		var p := ring(c, i * 360.0 / 11, 11.5)
		P("menhir", p, rng.randf_range(.85, 1.35), face(p, c))
	P("obelisk", c, .8)
	W.add_chest(c + Vector3(2.4, 0, 0), 2)
	# snow houses
	c = pad("igloos")
	for q in [[20, 10, 3.4], [140, 11, 2.8], [250, 10, 3.0], [320, 13, 2.4]]:
		var p := ring(c, q[0], q[1])
		B.dome(p, q[2], face(p, c), Color(1.25, 1.42, 1.62))
	P("campfire", c, 1.1)
	light(c + Vector3(0, 1, 0), Color("ff9a4a"), 10)
	W.add_chest(c + Vector3(2.5, 0, 1), 2)
	# fishing docks
	c = pad("docks")
	var d := _low(c, 50)
	for i in 3:
		var sd := d.cross(Vector3.UP) * (i - 1) * 13.0
		var a: Vector3 = c + sd
		for k in 30:
			if T.h(a.x + d.x, a.z + d.z) < .9:
				break
			a += d
		a = Vector3(a.x, maxf(T.h(a.x, a.z), .8) + .1, a.z)
		B.dock(a, d, 17 + i * 3)
		afloat(a + d * 12 + d.cross(Vector3.UP) * 3.6, 1.0, rng.randf() * TAU)
	for q in [[60, 9], [150, 11], [270, 10]]:
		var p := ring(c, q[0], q[1])
		town.house(p, face(p, c + d * 20), "plank", 6, 4, 1, {"wt": Color(.72, .95, 1.1), "lt": Color(.72, .95, 1.1), "rt": town.SLATE})
	lamp(c)
	P("barrel", c + Vector3(3, 0, 1)); P("barrel", c + Vector3(3.8, 0, .3)); P("crate", c + Vector3(-3, 0, 2), 1.0, .5)
	# houses on legs in the bog
	c = pad("stilts")
	for i in 4:
		var p := ring(c, i * 90 + 30, 12)
		town.house(Vector3(p.x, maxf(p.y, .2), p.z), face(p, c), "bog", 4, 4, 1, {"up": 2.3, "wt": Color(.66, .80, .62), "lt": Color(.66, .80, .62), "rt": Color(.48, .66, .50), "steep": 1.35, "chim": false})
	P("campfire", c, 1.0)
	light(c + Vector3(0, 1, 0), Color("8affa0"), 11)
	W.add_chest(c + Vector3(2, 0, 0), 2)
	# the smith who liked it hot
	c = pad("forge")
	B.tower(c, 4.2, 13, false, false, Color(.42, .38, .44))
	town.house(ring(c, 120, 13), face(ring(c, 120, 13), c), "stone", 6, 4, 1, {"wt": Color(.42, .38, .44), "lt": Color(.36, .32, .38), "rt": town.paint("6a5a68")})
	for i in 5:
		P(["crate", "barrel", "pillar_b", "campfire", "statue"][i], ring(c, 30 + i * 44, 9), 1.0, rng.randf() * TAU)
	light(ring(c, 162, 9) + Vector3(0, 1, 0), Color("ff7a2a"), 10)
	W.add_chest(c, 3)
	# somebody lives out in the dunes
	c = pad("hermit")
	town.house(c, .6, "clay", 6, 4, 1, {"dome": 1, "wt": Color(1.1, .92, .74), "rt": town.RUST})
	P("well", c + Vector3(7, 0, 5)); P("tent", c + Vector3(-8, 0, 4), 1.0, 1.0); P("barrel", c + Vector3(3.6, 0, 4))
	lamp(c + Vector3(3, 0, 6))
	W.add_chest(c + Vector3(-5, 0, -4), 2)
	for n in ["grove", "bog", "peak", "mesa"]:
		for i in 7:
			P({"grove": "tree_dead", "bog": "tree_dead", "peak": "icerock", "mesa": "menhir"}[n], ring(pad(n), i * 51.4, 15 + rng.randf() * 3), rng.randf_range(.7, 1.1), rng.randf() * TAU)


func _low(c: Vector3, r: float) -> Vector3:
	var best := Vector3.RIGHT
	var lo := 1e9
	for a in range(0, 360, 10):
		var q := Vector3(cos(a * D3), 0, sin(a * D3))
		var s: float = T.h(c.x + q.x * r, c.z + q.z * r) + T.h(c.x + q.x * r * .6, c.z + q.z * r * .6)
		if s < lo:
			lo = s
			best = q
	return best


func _camps() -> void:
	var i := 0
	for n in ["camp1", "camp2", "camp3", "camp4"]:
		var c := pad(n)
		P("campfire", c, 1.2)
		light(c + Vector3(0, 1, 0), Color("ff8a3a"), 11)
		for a in [30, 150, 270]:
			var p := ring(c, a + i * 20, 7.5)
			P("tent", p, 1.0, face(p, c))
		for a in [90, 210]:
			P("totem", ring(c, a + i * 20, 10), 1.0, face(ring(c, a + i * 20, 10), c))
		for k in 5:
			P(["crate", "barrel", "log"][k % 3], ring(c, k * 72 + 11, 4.8 + k * .9), 1.0, rng.randf() * TAU)
		W.add_chest(ring(c, 330 + i * 20, 5), 2 + i % 2)
		W.camps.append({"p": c, "k": [["grub", "grub", "shaman"], ["grub", "shaman", "troll"], ["squire", "skeleton", "skeleton"], ["skeleton", "scorpion", "sentry"]][i], "day": -1})
		i += 1


## bridges wherever a road meets water, lanterns along the way
func _roads() -> void:
	var step := 0
	for w in T.ways:
		var a: Vector2 = w[0]
		var L: float = a.distance_to(w[1])
		var d: Vector2 = (w[1] - a) / L
		var wet := -1.0
		var i := 0.0
		while i < L:
			var q := a + d * i
			var y: float = T.h(q.x, q.y)
			if y < .5 and wet < 0:
				wet = i
			elif y >= .5 and wet >= 0:
				if i - wet > 3.0 and i - wet < 90:
					var p0 := a + d * maxf(0, wet - 2.5)
					var p1 := a + d * minf(L, i + 2.5)
					var u := at(p0.x, p0.y)
					var v := at(p1.x, p1.y)
					u.y = maxf(u.y, .8); v.y = maxf(v.y, .8)
					B.bridge(u, v, step % 2 == 0)
					step += 1
				wet = -1.0
			i += 1.0
		var n := int(L / 75.0)
		for k in n:
			var q := a + d * ((k + .5) * L / n) + d.orthogonal() * (3.2 if k % 2 == 0 else -3.2)
			if T.h(q.x, q.y) > 1.0 and T.normal(q.x, q.y).y > .85:
				lamp(Vector3(q.x, 0, q.y))
				if k % 3 == 1:
					P("sign", Vector3(q.x + 1.2, 0, q.y + .8), 1.0, rng.randf() * TAU)


func _magic() -> void:
	for b in T.names:
		var got := 0
		for k in 60:
			if got > 1 or b == "meadow" and got > 0:
				break
			var p: Vector3 = T.random_spot(b, rng)
			if p == Vector3.ZERO or T.dist_path(p) < 8 or W.shrines.any(func(s): return s.position.distance_to(p) < 160):
				continue
			var s: Node3D = W._static("shrine", p - Vector3(0, .15, 0), rng.randf() * TAU, 1.0)
			s.set_meta("used", -999.0)
			W.solid(p, .9, 2.4)
			W.shrines.append(s)
			got += 1
		for i in 7:
			var p: Vector3 = T.random_spot(b, rng)
			if p != Vector3.ZERO:
				W.add_chest(p, 1 if b == "meadow" else 2)
	for q in [["grove", "Rootbound Heart"], ["peak", "Frozen Heart"], ["mesa", "Stone Heart"], ["bog", "Drowned Heart"]]:
		var p := pad(q[0])
		var s: Node3D = W._static("blight", p, 0, 1.25)
		s.set_meta("id", q[0]); s.set_meta("name", q[1]); s.set_meta("hp", 900.0)
		W.hearts.append(s)
		T.daub(p, 44, 3, 1.0)


func _lava() -> void:
	var L: Array = T.info.lava
	W.LAVA_P = Vector2(L[0], L[1])
	W.LAVA_Y = L[3]
	W.lava_r = L[2]
	W.pools = T.lava.lakes
	for q in W.pools:
		var m := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = q[2]; dm.bottom_radius = q[2]; dm.height = .1; dm.radial_segments = 40
		m.mesh = dm
		m.material_override = G.shader_mat("lava_far", {})   # close by it is the real thing, see water.gd
		m.position = Vector3(q[0], q[3], q[1])
		W.add_child(m)
		var l := OmniLight3D.new()
		l.light_color = Color("ff6a20"); l.omni_range = q[2] * 2.4; l.light_energy = 4.5
		l.position = m.position + Vector3(0, 7, 0)
		l.distance_fade_enabled = true; l.distance_fade_begin = 260; l.distance_fade_length = 60
		W.add_child(l)


func fire_bowl(p: Vector3, s := 1.0) -> void:
	P("brazier", p, s)
	light(T.at(p) + Vector3(0, 2.0 * s, 0), Color("ff9a4a"), 10 * s)


func toro(p: Vector3, s := 1.0) -> void:
	P("toro", p, s, rng.randi() % 4 * PI / 2)
	light(T.at(p) + Vector3(0, 1.8 * s, 0), Color("ffc070"), 8, true)


## the places further out: every one of them visible from somewhere else
func _far_places() -> void:
	# ---- a rest for travellers, with a bull's head on the roof
	var c := pad("stable")
	var to := 0.0
	var best := 1e9
	for i in 24:      # the door looks at the road
		var q := c + Vector3(sin(i * TAU / 24), 0, cos(i * TAU / 24)) * 18.0
		if T.dist_path(q) < best:
			best = T.dist_path(q)
			to = i * TAU / 24
	B.big_top(c - Vector3(0, .25, 0), to, 1.55)
	P("rug", c + Vector3(0, 0, 0), 1.6, to)
	light(c + Vector3(0, 4.5, 0), Color("ffb860"), 15)
	for e in [-1, 1]:
		var s = Vector3(cos(to), 0, -sin(to)) * e
		var f := Vector3(sin(to), 0, cos(to))
		P("banner", c + f * 13 + s * 6, 1.2, to)
		lamp(c + f * 15 + s * 4)
		for i in 5:
			P("fence", c + s * (13 + i * 1.9) + f * 6, 1.0, to)
			P("fence", c + s * (13 + i * 1.9) - f * 4, 1.0, to)
		for i in 3:
			P("haybale", c + s * (14 + i * 2.2) + f * (-2 + i), 1.0, rng.randf() * TAU)
		P("barrel", c + f * 11 + s * 8.5); P("crate", c + f * 10 + s * 9.6, 1.0, .4)
	P("stall_1", c + Vector3(sin(to - .75), 0, cos(to - .75)) * 15, 1.0, to - .4)
	W.spots["stable"] = T.at(c + Vector3(sin(to), 0, cos(to)) * 14)
	# ---- the bazaar in the red canyon
	c = pad("bazaar")
	P("fountain", c, 1.0)
	for i in 8:
		var a := i * 45.0 + 12
		var p := ring(c, a, 13.5)
		if i % 4 == 3:
			B.arch(ring(c, a, 21), face(p, c), 4.6, 3.2, Color(1.5, .92, .56))
			for e in [-9, 9]:
				P("banner", ring(c, a + e, 23), 1.1, face(p, c))
			continue
		P(["stall_0", "stall_1", "stall"][i % 3] if i % 3 < 2 else "stall_0", p, 1.05, face(p, c))
		P("rug", ring(c, a + 9, 9.6), 1.0, face(p, c))
		P("pots", ring(c, a + 17, 14), 1.0, rng.randf() * TAU)
		lamp(ring(c, a + 21, 11))
	for q in [[35, 22], [120, 23], [255, 24], [300, 22]]:
		var p := ring(c, q[0], q[1])
		town.house(p, face(p, c), "clay", 6, 4, 1 + int(q[0]) % 2, {"wt": Color(1.12, .78, .60), "awn": Color(1.1, .9, .5)}.merged({"dome": 1, "rt": town.GOLD} if int(q[0]) % 3 == 0 else {}))
	W.spots["bazaar"] = ring(c, 60, 7)
	# ---- the giant who sat down
	c = pad("colossus")
	W.add_prop("colossus", c - Vector3(0, 2.0, 0) + Vector3(6, 0, 4), 2.3, face(c + Vector3(6, 0, 4), c - Vector3(20, 0, 6)))
	W.add_prop("colossus_hand", T.at(c + Vector3(-13, 0, 14)) - Vector3(0, .9, 0), 2.0, 2.2)
	for i in 7:
		P("pillar_b" if i % 2 else "pillar", ring(c, 110 + i * 31, 23), 1.5, rng.randf() * TAU)
	W.add_chest(ring(c, 60, 14), 3)
	# ---- the abbey the forest took back
	c = pad("abbey")
	B.hall(c, .4, 5, 8, 4.0, 7.0, Color(.80, .92, .84), .22, true)
	var ab := Basis(Vector3.UP, .4)
	B.arch(T.at(c + ab * Vector3(0, 0, 21)), .4, 5.0, 5.4, Color(.80, .92, .84))
	for e in [-1, 1]:
		P("owl", c + ab * Vector3(e * 6, 0, 22), 1.2, .4)
		for i in 4:
			toro(c + ab * Vector3(e * 12.5, 0, 14 - i * 8))
	P("statue", c + ab * Vector3(0, 0, -11), 1.6, .4)
	W.add_chest(c + ab * Vector3(0, 0, -8), 3)
	# ---- the lighthouse
	c = pad("lighthouse")
	B.tower(c, 3.6, 40, false, true, Color(1.35, 1.32, 1.25), Color(1.2, .5, .5), Color(1.45, .42, .34))
	W.beacon = _beacon(c + Vector3(0, 19.0, 0))
	town.house(ring(c, 200, 10), face(ring(c, 200, 10), c), "plank", 4, 4, 1, {"wt": Color(1.2, 1.15, 1.1), "lt": Color(1.2, 1.15, 1.1), "rt": town.RED})
	var low := _low(c, 120)
	var dk: Vector3 = lands._shore(c + low * 12.0, low, 170)
	if dk.y > -50:
		B.dock(dk, low, 15)
		W.add_prop("boat", Vector3(dk.x, .05, dk.z) + low * 9.0 + low.cross(Vector3.UP) * 3.4, 1.2, 1.0)
	P("barrel", ring(c, 170, 7)); P("crate", ring(c, 176, 7.6), 1.0, .4); lamp(ring(c, 150, 7))
	W.add_chest(ring(c, 30, 6), 2)
	# ---- the observatory, and its machine of stars
	c = pad("observatory")
	B.tower(ring(c, 270, 9), 5.4, 22, false, true, Color(1.05, 1.1, 1.3), Color(.5, .5, 1.4))
	W.add_prop("orrery", ring(c, 60, 6) - Vector3(0, .1, 0), 1.7, .5)
	light(ring(c, 60, 6) + Vector3(0, 6, 0), Color("ffd890"), 14)
	for a in [20, 100, 160]:
		toro(ring(c, a, 13), 1.2)
	W.add_chest(ring(c, 270, 4), 3)
	# ---- the elder ring
	c = pad("elderstone")
	W.add_prop("moon_gate", ring(c, 270, 18) - Vector3(0, .2, 0), 1.9, face(ring(c, 270, 18), c))
	light(ring(c, 270, 18) + Vector3(0, 6, 0), Color("9ad8ff"), 14)
	for i in 9:
		if i != 6:
			P("menhir", ring(c, i * 40 + 30, 19.5), rng.randf_range(1.2, 1.9), face(ring(c, i * 40 + 30, 19.5), c))
	for a in [60, 120]:
		P("owl", ring(c, a, 22), 1.3, face(ring(c, a, 22), c))
	# ---- the hall under the bog
	c = pad("sunkenhall")
	B.hall(c + Vector3(0, -1.0, 0), 1.1, 6, 6, 5.2, 8.5, Color(.62, .78, .62), .35)
	for i in 6:
		toro(ring(c, i * 60, 20), 1.1)
	W.add_chest(ring(c, 200, 17), 3)
	# ---- bones of the first dragon
	c = pad("drakespine")
	W.add_prop("dragon_skull", ring(c, 90, 15) - Vector3(0, 1.0, 0), 2.6, 0.0)
	for i in 8:
		var p := c + Vector3(sin(i * .5) * 3.0, 0, 3 - i * 5.0)
		W.add_prop("dragon_rib", T.at(p) - Vector3(0, .8 + i * .1, 0), 1.45 - absf(i - 2.5) * .15, sin(i * .5) * .2)
	W.add_chest(ring(c, 270, 8), 3)
	# ---- the ring of oaths
	c = pad("arena")
	for i in 14:
		var a := i * 360.0 / 14
		var p := ring(c, a, 27)
		if i % 5 != 3:
			B.arch(p, face(p, c), 5.6, 4.4 if i % 3 else 7.0, Color(1.06, .98, .86))
	for i in 4:
		fire_bowl(ring(c, i * 90 + 45, 21), 1.5)
		P("banner", ring(c, i * 90 + 20, 22.5), 1.4, face(ring(c, i * 90 + 20, 22.5), c))
	W.spots["arena"] = c
	# ---- gates for the wind, and a balloon that likes it here
	c = pad("windgate")
	var g0 := pad("home")
	for i in 4:
		var p = T.at(c + (g0 - c).normalized() * (i * 7.0 - 3))
		W.add_prop("wind_gate", p - Vector3(0, .1, 0), 1.35 - i * .12, face(p, g0))
	W.yards.append([ring(c, 120, 11), .4])
	P("tent", ring(c, 160, 12), 1.0, face(ring(c, 160, 12), c)); P("campfire", ring(c, 140, 7), 1.0)
	light(ring(c, 140, 7) + Vector3(0, 1, 0), Color("ff9a4a"), 9)
	# ---- smugglers
	c = pad("shellcove")
	for a in [40, 130, 250]:
		P("tent", ring(c, a, 9), 1.0, face(ring(c, a, 9), c))
	for i in 8:
		P(["crate", "barrel", "pots", "crate"][i % 4], ring(c, i * 45 + 9, 5.5 + i % 3), 1.0, rng.randf() * TAU)
	afloat(ring(c, 200, 13), 1.2, 1.2); P("campfire", c, 1.0); light(c + Vector3(0, 1, 0), Color("ff9a4a"), 10)
	W.add_chest(ring(c, 85, 5), 3)
	# ---- people of the tall trees
	c = pad("tribe")
	for i in 6:
		var p := ring(c, i * 60 + 10, 16)
		town.house(p, face(p, c), "bamboo", 4, 4, 1, {"up": 2.6 + (i % 3) * .9, "steep": 1.25, "chim": false})
	for i in 6:
		P("totem", ring(c, i * 60 + 40, 11), 1.3 + (i % 2) * .4, face(ring(c, i * 60 + 40, 11), c))
	fire_bowl(c, 1.8)
	W.spots["tribe"] = ring(c, 30, 6)
	# ---- Capwell, where the houses grow
	c = pad("campfire6")
	for q in [[10, 10, 1.1], [85, 11, 1.35], [165, 10, .95], [240, 11, 1.2], [310, 10, .85]]:
		var p := ring(c, q[0], q[1])
		W.add_prop("mush_house", p - Vector3(0, .1, 0), q[2], face(p, c))
		light(p + (c - p).normalized() * 2.5 + Vector3(0, 2.2, 0), Color("ffc070"), 8, true)
	P("campfire", c, 1.0); light(c + Vector3(0, 1, 0), Color("ff9a4a"), 9)
	for i in 6:
		P("mushtree", ring(c, i * 60 + 45, 17), .8 + (i % 3) * .2, rng.randf() * TAU)
	W.spots["capwell"] = ring(c, 60, 5)
	for n in ["campfire5", "campfire7"]:   # places where carts stop for the night
		c = pad(n)
		P("campfire", c, 1.0); light(c + Vector3(0, 1, 0), Color("ff9a4a"), 9)
		P("log", c + Vector3(2.6, 0, 0), 1.0, PI / 2); P("log", c + Vector3(-1, 0, 2.6), 1.0, .2)
		P("tent", ring(c, 250, 7), 1.0, face(ring(c, 250, 7), c)); lamp(ring(c, 30, 7)); P("sign", ring(c, 60, 9), 1.0, 1.0)
	# ---- the Last Door
	c = pad("lastdoor")
	var dp := ring(c, 270, 15)
	W.door = W.add_prop("seal_door", dp - Vector3(0, .3, 0), 1.9, face(dp, c))
	W.spots["lastdoor"] = c
	for x in range(-9, 10, 2):
		W.solid(dp + Vector3(x * 1.35, 0, 0), 1.7, 12.0)
	for e in [-1, 1]:
		for i in 3:
			P("knight", c + Vector3(e * 13, 0, -6 + i * 10), 1.05, -e * PI / 2)
			fire_bowl(c + Vector3(e * 9.5, 0, -11 + i * 10), 1.5)
	for i in 4:
		var p = T.at(c + Vector3(-6 + i * 4.0, 0, -9))
		P("obelisk", p, .8, 0)
		W.seals.append(p + Vector3(0, 4.6, 0))


## where the ones from the colosseum live when there is no show on. The middle is always left free for them
func _dens() -> void:
	# ---- a nest for somebody very large
	var c := pad("nest")
	for i in 14:
		var p := ring(c, i * 360.0 / 14, 7.2)
		P("haybale", p, 1.7, face(p, c) + PI / 2 + rng.randf_range(-.2, .2))
		if i % 2:
			P("log", ring(c, i * 360.0 / 14 + 9, 9.0), 1.3, face(p, c) + PI / 2 + rng.randf_range(-.5, .5))
	for i in 5:
		var e := ring(c, [20, 95, 160, 235, 300][i], 5.0)
		W.add_prop("boss_egg", e + Vector3(0, .75, 0), 1.35, rng.randf() * TAU)
	for i in 7:
		P("scarecrow", ring(c, i * 51.4 + 12, 17.0), 1.0, face(ring(c, i * 51.4 + 12, 17.0), c))
	P("flagpole", ring(c, 270, 13), 1.2); W.add_chest(ring(c, 270, 11), 3)
	for a in [50, 140, 230, 320]:
		lamp(ring(c, a, 14))
	W.spots["nest"] = c
	# ---- a kitchen without a roof, and lately without a cook
	c = pad("kitchen")
	var soot := Color(.62, .56, .60)
	for q in [[20, 70], [80, 125], [140, 205], [225, 262], [285, 340]]:
		B.wall(ring(c, q[0], 17), ring(c, q[1], 17), 5 if q[0] != 225 else 3, soot)
	B.arch(ring(c, 0, 17.5), face(ring(c, 0, 17.5), c), 4.6, 4.0, soot)
	for i in 6:
		var a := i * 60.0 + 25
		P(["pots", "barrel", "crate", "trough", "barrel", "pots"][i], ring(c, a, 14.2), 1.2, rng.randf() * TAU)
		P(["barrel", "bones", "c_pumpkin", "crate", "c_cabbage", "bones"][i], ring(c, a + 9, 13.6), 1.2, rng.randf() * TAU)
	for a in [45, 135, 225, 315]:
		fire_bowl(ring(c, a, 11.5), 1.4)
	for i in 3:
		P("pillar_b", ring(c, i * 120 + 60, 20.5), 1.0, rng.randf() * TAU)
	W.add_chest(ring(c, 172, 14.5), 3)
	W.spots["kitchen"] = c
	# ---- every candle anybody ever left burning
	c = pad("candles")
	for r in 3:
		var n: int = [9, 13, 17][r]
		for i in n:
			var p := ring(c, i * 360.0 / n + r * 11, 9.0 + r * 4.2 + rng.randf_range(-.8, .8))
			P(["lantern", "brazier", "lantern"][(i + r) % 3], p, rng.randf_range(.75, 1.25), rng.randf() * TAU)
			if i % [3, 5, 6][r] == 0:
				light(p + Vector3(0, 2.0, 0), Color("ffca70"), 13, false, 1.3)
	for i in 6:
		P("menhir", ring(c, i * 60 + 30, 22), rng.randf_range(.7, 1.1), rng.randf() * TAU)
	P("moon_gate", ring(c, 90, 23), 1.0, face(ring(c, 90, 23), c)); W.add_chest(ring(c, 270, 20), 3)
	W.spots["candles"] = c
	# ---- a stage, and all the seats are free
	c = pad("theatre")
	var red := Color(1.35, .42, .48)
	B.arch(ring(c, 270, 13.0), PI, 12.0, 7.4, red, 2.2)
	for e in [-1, 1]:
		town.turret(c + Vector3(e * 11.5, 0, -12.5), 2.2, 7, {})
		for i in 3:
			P("banner", c + Vector3(e * (4.4 + i * 1.7), 0, -11.2), 1.7 - i * .15, 0)
		for i in 4:
			lamp(c + Vector3(e * 10.5, 0, -7 + i * 7.0))
	P("rug", c + Vector3(0, 0, -9.0), 2.2, 0)
	for r in 3:
		for i in 7:
			var x := (i - 3) * 2.7
			if i != 3:
				P("bench", c + Vector3(x, 0, 13.5 + r * 2.8 + absf(x) * -.16), 1.15, PI)
	W.add_chest(T.at(c + Vector3(0, 0, -17)), 3)
	W.spots["theatre"] = c
	# ---- what the Marigold did not take along
	c = pad("wreck")
	for i in 6:
		var p := ring(c, [15, 68, 130, 200, 262, 322][i], 14.5 + (i % 2) * 3.0)
		if i % 2:
			afloat(p, 1.15, rng.randf() * TAU)
		else:
			W.add_prop("dragon_rib", T.at(p) - Vector3(0, .7, 0), .95, face(p, c) + PI / 2)
		P(["barrel", "crate"][i % 2], ring(c, i * 60 + 38, 12.0), 1.1, rng.randf() * TAU); P(["crate", "barrel", "log"][i % 3], ring(c, i * 60 + 46, 13.0), 1.0, rng.randf() * TAU)
	P("flagpole", ring(c, 90, 16), 1.3); W.add_chest(ring(c, 96, 13), 3); W.add_chest(ring(c, 285, 15), 3)
	for a in [0, 110, 230]:
		lamp(ring(c, a, 11))
	W.spots["wreck"] = c
	# ---- it is always the same time here
	c = pad("stopped")
	for i in 12:
		var a := i * 30.0
		var p := ring(c, a, 19.0)
		P("obelisk" if i % 3 == 0 else "menhir", p, 1.25 if i % 3 == 0 else .95, face(p, c))
		if i % 3 == 0:
			fire_bowl(ring(c, a, 15.5), 1.1)
	B.wall(ring(c, -60, 6.5), ring(c, -60, 14.0), 2, Color(1.25, 1.02, .62))      # ten past ten, like in every shop window
	B.wall(ring(c, -150, 6.5), ring(c, -150, 11.5), 2, Color(1.25, 1.02, .62))
	P("orrery", ring(c, 90, 25), 1.0); W.add_chest(ring(c, 270, 14), 3)
	W.spots["stopped"] = c


## a strip of falling water along these points
## far: only for looking at from a long way off, up close there is real water
func _ribbon(pts: Array, wide: float, far := false) -> void:
	var cv := []
	for i in pts.size() - 1:
		var a: Vector3 = pts[maxi(0, i - 1)]
		var n: Vector3 = pts[mini(pts.size() - 1, i + 2)]
		var k := maxi(2, int((pts[i + 1] - pts[i]).length() / .8))
		for j in k:
			cv.append(pts[i].cubic_interpolate(pts[i + 1], a, n, float(j) / k))
	cv.append(pts[-1])
	var flat: Vector3 = pts[-1] - pts[0]
	flat.y = 0
	var sd := flat.normalized().cross(Vector3.UP) if flat.length() > .1 else Vector3.RIGHT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := 0.0
	for i in cv.size():
		if i > 0:
			l += (cv[i] - cv[i - 1]).length()
		var tan_: Vector3 = (cv[mini(i + 1, cv.size() - 1)] - cv[maxi(i - 1, 0)]).normalized()
		var nn := sd.cross(tan_).normalized()
		if nn.y < 0:
			nn = -nn
		var w := wide * (1.0 + .35 * i / cv.size()) * (1.0 if far else lerpf(.45, 1.0, smoothstep(0.0, 9.0, l)))
		for x in 7:
			var u := x / 6.0
			st.set_uv(Vector2(u, l))
			st.set_normal(nn)
			st.add_vertex(cv[i] + sd * (u - .5) * w + nn * (.35 - .5 * (u * 2 - 1) * (u * 2 - 1)))
	for i in cv.size() - 1:
		for x in 6:
			var q := i * 7 + x
			for v in [q, q + 1, q + 7, q + 1, q + 8, q + 7]:
				st.add_index(v)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = G.shader_mat("falls", {"len": l, "wide": wide, "far_": float(far)})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	W.add_child(m)
	var au := AudioStreamPlayer3D.new()
	au.stream = Sfx.stream("falls")
	au.unit_size = 9.0
	au.max_distance = 110.0
	au.volume_db = -7.0
	au.bus = "Nature"
	au.autoplay = true
	W.add_child(au)
	au.position = pts[-1]
	W.falls.append({"p": pts[-1], "pts": pts, "m": m, "au": au, "gone": 0.0, "to": 0.0})


func _falls() -> void:
	for q in T.info.falls:
		var u := Vector3(q[2], 0, q[3])
		var foot := Vector3(q[0], 0, q[1])
		var pts := []
		var y0: float = -1e9
		var sd := u.cross(Vector3.UP) * 7.0
		for i in range(-3, 24):   # up from the pool, over the edge and back along its bed to where that ends
			var p := foot + u * (i * 2.0)
			if i > 9 and minf(T.h(p.x + sd.x, p.z + sd.z), T.h(p.x - sd.x, p.z - sd.z)) - T.h(p.x, p.z) < 1.2:
				break
			var y: float = maxf(T.h(p.x, p.z), .1) + .7
			y0 = maxf(y0, y)
			pts.append(Vector3(p.x, y0, p.z))
		var src: Vector3 = pts[-1]
		while pts.size() > 5 and pts[1].y < 1.4:
			pts.pop_front()
		pts.reverse()
		_ribbon(pts, 12.0)
		for k in 5:      # it comes out from between these
			var a := (k - 2) * .62
			var p := src + (u * cos(a) + sd.normalized() * sin(a)) * (2.6 + absf(k - 2) * .5) - u * 1.4
			P("rock_0" if k % 2 else "rock_1", Vector3(p.x, T.h(p.x, p.z) - .25, p.z), 1.5 - absf(k - 2) * .18, k * 71.0)


func _beacon(p: Vector3) -> Node3D:
	var n: Node3D = W._static("lens", p, 0, 1.2)
	var l := light(Vector3.ZERO, Color("ffe6a0"), 26, true, 3.0)
	W.remove_child(l)
	n.add_child(l)
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 9.0; cm.bottom_radius = .5; cm.height = 120.0; cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 20
	m.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.disable_fog = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.albedo_color = Color(1, .85, .5, .0)
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.rotation.x = PI / 2
	m.position = Vector3(0, 0, 60)
	n.add_child(m)
	n.set_meta("beam", sm)
	return n
