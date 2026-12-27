extends RefCounted
## Everywhere somebody once built something: villages, ruins, camps, bridges and shrines.
const D3 := PI / 180.0
var W
var T
var B
var rng := RandomNumberGenerator.new()


func at(x: float, z: float) -> Vector3:
	return T.at(Vector3(x, 0, z))


func pad(n: String) -> Vector3:
	var q: Array = T.info.pads[n]
	return at(q[0], q[1])


func P(k: String, p: Vector3, s := 1.0, ry := 0.0) -> void:
	W.add_prop(k, T.at(p) - Vector3(0, .06, 0), s * W.TREE[k][1], ry)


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
	_home()
	_village()
	_castle()
	_wilds()
	_camps()
	_roads()
	_magic()
	_lava()


func _home() -> void:
	W.add_prop("tree_ancient", at(-34, -34) - Vector3(0, .3, 0), 1.35, .6)
	B.cottage(at(-6, -5), .35, 5, 4)
	W.cauldron = W._static("cauldron", at(3.2, 1.2), 0, 1.15)
	W.solid(W.cauldron.position, .75, 1.4)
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
		B.cottage(p, face(p, c) + rng.randf_range(-.25, .25), q[2], q[3])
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
	W._static("stall", s, ry, 1.1)
	var bs := Basis(Vector3.UP, ry)
	W.merchant = W._static("toad", s + bs * Vector3(0, 0, -1.05), ry, 1.25)
	for x in [-1.05, -.35, .35, 1.05]:
		W.solid(s + bs * Vector3(x, 0, 0), .62, 1.6)
	W.solid(W.merchant.position, .62, 1.6)
	for a in [20, 88, 208, 292, 45, 130, 235]:
		lamp(ring(c, a, 13 if a in [45, 130, 235] else 24) + Vector3(2.4, 0, 0))
	for a in range(0, 360, 9):
		if [17, 87, 210, 290].all(func(q): return absf(wrapf(a - q, -180, 180)) > 8):
			P("fence", ring(c, a, 43), 1.0, -a * D3 + PI / 2)
	P("sign", ring(c, 203, 40), 1.0, 2.4)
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
		P("boat", a + d * 12 + d.cross(Vector3.UP) * 3.6, 1.0, rng.randf() * TAU)
	for q in [[60, 9], [150, 11], [270, 10]]:
		var p := ring(c, q[0], q[1])
		B.cottage(p, face(p, c + d * 20), 4, 4, Color(.62, .92, 1.1, 1))
	lamp(c)
	P("barrel", c + Vector3(3, 0, 1)); P("barrel", c + Vector3(3.8, 0, .3)); P("crate", c + Vector3(-3, 0, 2), 1.0, .5)
	# houses on legs in the bog
	c = pad("stilts")
	for i in 4:
		var p := ring(c, i * 90 + 30, 12)
		B.cottage(Vector3(p.x, maxf(p.y, .2), p.z), face(p, c), 4, 4, Color(.62, .85, .5, 1), 2.3)
	P("campfire", c, 1.0)
	light(c + Vector3(0, 1, 0), Color("8affa0"), 11)
	W.add_chest(c + Vector3(2, 0, 0), 2)
	# the smith who liked it hot
	c = pad("forge")
	B.tower(c, 4.2, 13, false, false, Color(.42, .38, .44))
	B.cottage(ring(c, 120, 13), face(ring(c, 120, 13), c), 5, 4, Color(.45, .40, .46, 1))
	for i in 5:
		P(["crate", "barrel", "pillar_b", "campfire", "statue"][i], ring(c, 30 + i * 44, 9), 1.0, rng.randf() * TAU)
	light(ring(c, 162, 9) + Vector3(0, 1, 0), Color("ff7a2a"), 10)
	W.add_chest(c, 3)
	# somebody lives out in the dunes
	c = pad("hermit")
	B.cottage(c, .6, 5, 4, Color(1.35, .95, .55, 1))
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
		W.camps.append({"p": c, "k": [["skeleton", "gloop"], ["shroom", "shroom"], ["imp", "skeleton"], ["skeleton", "wraith"]][i], "day": -1})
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
	W.pools = [[L[0], L[1], L[2], L[3]]]
	for q in T.info.pools:
		W.pools.append(q)
	for q in W.pools:
		var m := MeshInstance3D.new()
		var dm := CylinderMesh.new()
		dm.top_radius = q[2]; dm.bottom_radius = q[2]; dm.height = .1; dm.radial_segments = 40
		m.mesh = dm
		m.material_override = G.shader_mat("swirl", {"hot": Color("fff2a0"), "mid": Color("ff7a1a"), "edge": Color("8a1410"), "rep": Vector2(3, 3), "scroll": Vector2(.03, .02), "cut": .27, "power": 1.5})
		m.position = Vector3(q[0], q[3], q[1])
		W.add_child(m)
		var l := OmniLight3D.new()
		l.light_color = Color("ff6a20"); l.omni_range = q[2] * 2.4; l.light_energy = 4.5
		l.position = m.position + Vector3(0, 7, 0)
		l.distance_fade_enabled = true; l.distance_fade_begin = 260; l.distance_fade_length = 60
		W.add_child(l)