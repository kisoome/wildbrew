extends RefCounted
## Checks for ground with a roof on it: tunnels, canyons, and what happens to people inside them.

var C
var M


func go(c, m, part: int) -> void:
	C = c
	M = m
	match part:
		0: await holes()
		1: await cuts()
		2: await wet()
		3: await lake()
		4: await inside()
		5: await pace()
		6: await behead(["mesa", Vector3(522, 0, -134), 1.88, .15, .2])
		7: await behead(["spire", Vector3(654, 0, 631), 1.889, .20, .24])
		8: await topple()
		9: await pace2()
		10: await strokes()
		11: await upright()
		13: await halves()
		14: await looks("woods")
		18: await many()
		25: await turning()
		26: await true_line()
		27: await shots_of_lines()
		28: await unmade_lines()
		29: await gap_cost()
		30: await blocks()
		31: await molten()
		32: await molten_cost()
		33: await molten_looks()
		34: await molten_level()
		35: await moonshot()
		19: await close()
		20: await attached()
		21: await feast()
		22: await scratch()
		23: await skies()
		24: await cliffs()
		15: await looks("houses")
		16: await looks("crowd")
		17: await cutters()
		12: await behead(["level", Vector3(671, 0, -135), 4.59, .08, .0])


## somewhere a hill stands at least `tall` metres over the ground on both sides of it: [this side, that side]
func hill(tall: float, wide: float, start := 0) -> Array:
	var T = G.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + start
	for i in 60000:
		var p := Vector3(rng.randf_range(-800, 800), 0, rng.randf_range(-800, 800))
		var ya: float = T.h(p.x, p.z)
		if ya < 2.0 or T.normal(p.x, p.z).y < .9:
			continue
		var d := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		var q := p + d * wide
		var yb: float = T.h(q.x, q.z)
		if yb > ya + 1.5 or yb < 1.0:
			continue
		var top := 0.0
		for k in 11:
			top = maxf(top, T.h(p.x + d.x * wide * k / 10, p.z + d.z * wide * k / 10))
		if top > ya + tall:
			p.y = ya
			q.y = yb
			return [p, q, top]
	return []


func settle() -> int:
	var t := Time.get_ticks_msec()
	while G.terrain.caves.busy():
		await M.get_tree().process_frame
	await M.get_tree().process_frame
	return Time.get_ticks_msec() - t


func holes() -> void:
	var T = G.terrain
	var V = T.caves
	C.wipe(M)
	T.restore()
	var bad := 0
	for cfg in 256:
		if V.table[cfg].size() % 3 != 0 or (V.table[cfg].size() == 0) != (cfg == 0 or cfg == 255):
			bad += 1
	C.ok(bad == 0, "every way a cube can be cut has its triangles")
	var w := hill(34, 90)
	C.ok(w.size() == 3, "there is a mountain to practise on")
	print("mountain ", w)
	var d: Vector3 = (w[1] - w[0]).normalized()
	var y0: float = w[0].y + 5.0
	var a := Vector3(w[0].x, y0, w[0].z)
	var tops := []
	for i in 46:
		tops.append(T.h(a.x + d.x * i * 2, a.z + d.z * i * 2))
	var worst := 0
	var t0 := Time.get_ticks_usec()
	for i in 15:
		var t1 := Time.get_ticks_usec()
		T.bore(a + d * i * 6, a + d * (i + 1) * 6, 4.5, 4.5, .1)
		worst = maxi(worst, Time.get_ticks_usec() - t1)
	print("tunnel of 90 m dug in %d ms, slowest bite %d ms, %d tiles, %d blocks" % [(Time.get_ticks_usec() - t0) / 1000, worst / 1000, V.top.size(), V.bl.size()])
	print("meshes ready after %d ms" % await settle())
	var closed := 0
	var roof := 0
	var floor_ := 0.0
	var thick := 0
	var want := 0
	for i in range(2, 44):
		var p := a + d * i * 2
		if T.open(p) <= .5:
			closed += 1
		if tops[i] > y0 + 7:
			want += 1
		if T.roofed(p - Vector3(0, 2, 0)):
			roof += 1
		floor_ = maxf(floor_, absf(T.under(p.x, p.z, p.y - 3.0) - (p.y - 4.5)) if tops[i] > y0 else 0.0)
		if tops[i] > y0 + 9 and absf(T.h(p.x, p.z) - tops[i]) > .01:
			thick += 1
	C.ok(closed == 0, "you can see straight through it (%d blocked)" % closed)
	C.ok(roof >= want and want > 5, "with a roof overhead (%d, %d expected)" % [roof, want])
	C.ok(floor_ < 1.3, "and a floor where it should be (%.2f off)" % floor_)
	C.ok(thick == 0, "the mountain on top does not notice")
	var hit: Vector3 = T.ray(a + d * 2, d, 84.0)
	C.ok(hit.distance_to(a + d * 2) > 83.0, "a shot flies through: %.1f m" % hit.distance_to(a + d * 2))
	var wall: Vector3 = T.ray(a + d * 44, d.cross(Vector3.UP), 30.0)
	C.ok(absf(wall.distance_to(a + d * 44) - 4.5) < 1.2, "and stops at the wall: %.1f m" % wall.distance_to(a + d * 44))
	mesh_ok(V)
	# take a walk
	var P = G.player
	var s := a + d * 24
	P.global_position = Vector3(s.x, T.under(s.x, s.z, s.y) + .1, s.z)
	P.vel = Vector3.ZERO
	P.yaw = atan2(-d.x, -d.z)
	await G.wait(.3)
	var from: Vector3 = P.global_position
	M.auto_in = Vector2(0, -1)
	var off := 0.0
	var cam_bad := 0
	for i in 90:
		await M.get_tree().physics_frame
		off = maxf(off, P.global_position.y - y0)
		if T.open(P.cam.global_position) < 0:
			cam_bad += 1
	M.auto_in = Vector2.ZERO
	print("walked ", P.global_position.distance_to(from), " highest ", off)
	C.ok(P.global_position.distance_to(from) > 4.0 and off < 1.0, "you can walk along inside")
	C.ok(cam_bad == 0, "and the camera stays inside with you (%d frames in the rock)" % cam_bad)
	P.yaw = atan2(-d.z, d.x)   # into the wall
	M.auto_in = Vector2(0, -1)
	await G.wait(1.6)
	M.auto_in = Vector2.ZERO
	C.ok(T.open(P.global_position + Vector3(0, 1, 0)) > 0 and P.global_position.y < y0 + 2, "walls hold: %.1f m over the axis" % (P.global_position.y - y0))
	var c = M.spawn("gloop", P.global_position, {"team": 0})
	await G.wait(1.0)
	C.ok(is_instance_valid(c) and c.global_position.y < y0 + 3, "creatures stay down there too")
	# a friend's copy of it
	var k: int = (int(s.z + T.H) / 64) * T.TN + int(s.x + T.H) / 64
	var z: PackedByteArray = T.tile_out(k)
	var was: Dictionary = V.pack(k)
	T.tile_in(k, z)
	C.ok(var_to_bytes(V.pack(k)) == var_to_bytes(was) and was.size() > 0, "it travels to a friend unharmed (%d kB)" % (z.size() / 1024))
	# explosions in here, on top, and on the cliff
	T.crater(P.global_position, 5, 2)
	T.raise(a + d * 44, 6, 3)
	T.dice(a + d * 44, 20, 4, 5, .3, 4, a)
	await settle()
	mesh_ok(V)
	T.heal(a + d * 44, 60, 1.0)
	T.heal(a + d * 44, 60, 1.0)
	await settle()
	C.ok(T.open(a + d * 44) < 0, "time magic fills it in again")
	T.bore(a + d * 30, a + d * 50, 4, 4)
	T.restore()
	await settle()
	print("holes left ", V.top.size(), " of ", V.base.size(), ", shown ", V.node.size())
	C.ok(V.top.size() == V.base.size(), "and a new world has no holes")


func mesh_ok(V) -> void:
	var wrong := 0
	var all := 0
	var open_ := 0
	for t in V.node:
		var m: ArrayMesh = V.node[t].mesh
		var s: Array = m.surface_get_arrays(0)
		var v: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = s[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = s[Mesh.ARRAY_INDEX]
		var ed := {}
		for i in range(0, ix.size(), 3):
			var f := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])
			if f.length() > .02:
				all += 1
				if f.dot(n[ix[i]] + n[ix[i + 1]] + n[ix[i + 2]]) < 0:
					wrong += 1
			for k in 3:
				var a := ix[i + k]
				var b := ix[i + (k + 1) % 3]
				var e := mini(a, b) * 100000 + maxi(a, b)
				ed[e] = ed.get(e, 0) + 1
		for e in ed:
			if ed[e] == 1:
				var p := (v[e / 100000] + v[e % 100000]) * .5
				if p.x > .01 and p.x < 15.99 and p.z > .01 and p.z < 15.99:
					open_ += 1
	C.ok(all > 0 and wrong < all * .02, "triangles face outwards (%d of %d do not)" % [wrong, all])
	C.ok(open_ == 0, "no gaps in the rock (%d)" % open_)


func cuts() -> void:
	var T = G.terrain
	C.wipe(M)
	T.restore()
	var w := hill(34, 90)
	w[0] = T.at(w[0] - (w[1] - w[0]).normalized() * 9.0)      # far enough off to aim at it
	var d: Vector3 = (w[1] - w[0]).normalized()
	var a: Vector3 = w[0]
	var worst := 0
	var tot := 0
	for i in 38:
		var t1 := Time.get_ticks_usec()
		T.cut(a + d * i * 10, a + d * (i + 1) * 10, 3.0 + i * 1.5, 4.5 + i * 1.5, 2.3, 3)
		tot += Time.get_ticks_usec() - t1
		worst = maxi(worst, Time.get_ticks_usec() - t1)
	print("canyon: slowest step %d ms, all of it %d ms" % [worst / 1000, tot / 1000])
	var hi := 0.0
	for i in 40:
		hi = maxf(hi, T.h(a.x + d.x * i * 4 + d.x * 4, a.z + d.z * i * 4 + d.z * 4) - a.y)
	C.ok(hi < 1.5, "a punch leaves nothing standing in front of you (%.1f m)" % hi)
	T.restore()
	# the moves themselves
	for id in ["punch", "hollow", "kame"]:
		T.restore()
		var P = G.player
		P.global_position = a + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = .02
		await G.wait(.5)
		var L: Dictionary = D.leg_spell(id)
		var slow := 0
		for i in 70:
			if i < 34:
				P.pitch = .03
				P.cds.clear()
				P.mana = 9999
				G.magic.cast(L, P.hand(), P.global_position + d * 60 + Vector3(0, 6, 0))
			var t1 := Time.get_ticks_msec()
			await M.get_tree().process_frame
			await M.get_tree().process_frame
			slow = maxi(slow, Time.get_ticks_msec() - t1)
			await G.wait(.06)
		await G.wait(1.5)
		await settle()
		var free := 0.0
		for i in range(2, 80):
			var q: Vector3 = a + d * i + Vector3(0, 3.5, 0)
			if T.open(q) > 0:
				free += 1
		print(id, ": open ", free, " of 78 m, slowest frame ", slow, " ms, hollow tiles ", T.caves.top.size())
		print("   ", range(2, 80, 3).map(func(i): return [i, range(-24, 40, 2).filter(func(y): return a.y + y < T.h(a.x + d.x * i, a.z + d.z * i) - 1 and T.open(a + d * i + Vector3(0, y, 0)) > 0), int(T.h(a.x + d.x * i, a.z + d.z * i) - a.y)]), " stands ", P.global_position - a, " heights ", int(a.y), " at ", a, " slabs ", T.slabs.live.size(), " aim ", (P.aim_pos() - a), " d ", d, " tiles ", T.caves.top.keys().filter(func(t): return not T.caves.base.has(t)).map(func(t): return Vector2i((t & 511) * 16 + 8 - int(T.H) - int(a.x), (t >> 9) * 16 + 8 - int(T.H) - int(a.z))))
		C.ok(free > (70 if id == "punch" else 18), "%s goes into the mountain" % id)
	# and a line drawn across it
	T.restore()
	var line := []
	for i in 40:
		var q: Vector3 = a + d * i * 2.2
		line.append(T.at(q))
	G.main.legends._sever(line)
	var left := 0.0
	var side := 0.0
	for i in range(3, 38):
		left = maxf(left, T.h(line[i].x, line[i].z) - a.y)
		var o: Vector3 = line[i] + d.cross(Vector3.UP) * 9.0
		side = maxf(side, T.h(o.x, o.z) - a.y)
	print("gap ", range(3, 38).map(func(i): return snappedf(T.h(line[i].x, line[i].z) - a.y, .1)))
	print("side ", range(3, 38).map(func(i): return snappedf(T.h(line[i].x + d.z * 9, line[i].z - d.x * 9) - a.y, .1)))
	C.ok(left < 2.0 and side > 20.0, "Sever leaves two halves (%.1f m in the gap, %.1f m beside it)" % [left, side])
	T.restore()


## needs a graphics card, so not with --headless
func wet() -> void:
	var T = G.terrain
	var W = T.water
	var P = G.player
	if T.rd == null:
		C.ok(true, "no graphics card, no running water")
		return
	Engine.time_scale = 1.0
	C.wipe(M)
	T.restore()
	var a: Vector3 = T.at(Vector3(-191, 0, -6))
	var d := Vector3(-sin(5.43), 0, -cos(5.43))
	P.global_position = a + Vector3(0, .1, 0)
	await G.wait(1.0)
	var river := 0.0
	while T.h(a.x + d.x * river, a.z + d.z * river) > -1.5:
		river += 1.0
	var r: Vector3 = a + d * river
	print("the river is %.0f m away, %.1f deep, level %.2f" % [river, -T.h(r.x, r.z), T.pond(r.x, r.z)])
	C.ok(absf(T.pond(r.x, r.z)) < .06, "a river at rest stays where it was")
	# a hole with no way in
	T.crater_(a, 7, 9, 0.0)
	await G.wait(2.0)
	C.ok(T.h(a.x, a.z) < -3 and T.pond(a.x, a.z) < -90, "a hole in dry land stays dry (%.1f)" % T.pond(a.x, a.z))
	# a tunnel from the river into it
	T.bore_(Vector3(r.x, -3.0, r.z), Vector3(a.x, -3.2, a.z), 2.2, 2.2, 0.0)
	print("roofed on the way: ", T.roofed((r + a) * .5 + Vector3(0, -3.0 - (r.y + a.y) * .5, 0)))
	var t := 0.0
	var first := -1.0
	while t < 12.0:
		await G.wait(.25)
		t += .25
		if first < 0 and T.pond(a.x, a.z) > -90:
			first = t
	print("water arrived after ", first, " s, level after 12 s ", T.pond(a.x, a.z))
	C.ok(first > 0 and T.pond(a.x, a.z) > -1.6, "the river finds the tunnel and fills the hole")
	P.global_position = Vector3(a.x, .5, a.z)
	P.vel = Vector3.ZERO
	await G.wait(2.5)
	C.ok(absf(P.global_position.y - T.pond(P.global_position.x, P.global_position.z) + .62) < .3, "you swim in it: %.2f under the surface" % (T.pond(P.global_position.x, P.global_position.z) - P.global_position.y))
	P.global_position = T.at(a) + Vector3(0, 9, 0)
	T.restore()
	await G.wait(1.5)
	print("after the reset: ", T.pond(a.x, a.z), " ground ", T.h(a.x, a.z), " river ", T.pond(r.x, r.z))
	C.ok(T.pond(a.x, a.z) < -90 and absf(T.pond(r.x, r.z)) < .06, "a new world is as dry as the first")
	# a flood in the village
	var v: Vector3 = T.at(G.world.spots["village"] + Vector3(0, 0, 40)) if G.world.spots.has("village") else a
	P.global_position = v + Vector3(0, .1, 0)
	await G.wait(1.0)
	for i in 6:
		T.pour_(v + Vector3(i * 6 - 15, 0, 0), 15, 6, Vector3.ZERO, 6)
	for i in 12:
		await G.wait(2.5)
		var p: Vector3 = P.global_position
		print("%4.1f s: water at %.2f, ground %.2f, you at %.2f, off by %.2f, %.0f m from the start" % [i * 2.5 + 2.5, T.pond(p.x, p.z), T.h(p.x, p.z), p.y, T.pond(p.x, p.z) - p.y, p.distance_to(v)])
	var p: Vector3 = P.global_position
	C.ok(T.pond(p.x, p.z) - p.y < .9, "you never sink")
	T.restore()


## a crater the size of a village next to a river
func lake() -> void:
	var T = G.terrain
	var P = G.player
	if T.rd == null:
		C.ok(true, "no graphics card, no running water")
		return
	Engine.time_scale = 1.0
	C.wipe(M)
	T.restore()
	var a: Vector3 = T.at(Vector3(-191, 0, -6))
	var d := Vector3(-sin(5.43), 0, -cos(5.43))
	var m: Vector3 = T.at(a + d * 44)
	T.crater(m, 29, 13, .3)
	for i in 5:
		P.global_position = m + Vector3(0, 8, 0)
		P.vel = Vector3.ZERO
		await G.wait(2.0)
		P.global_position = m + Vector3(0, 8, 0)
		var n := 0
		var wetn := 0
		var worst := 0.0
		var where := Vector3.ZERO
		for z in range(-40, 41):
			for x in range(-40, 41):
				var q := m + Vector3(x, 0, z)
				var l: float = T.pond(q.x, q.z)
				if l < -90:
					continue
				wetn += 1
				var mean := 0.0
				var k := 0
				for o in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
					var l2: float = T.pond(q.x + o.x, q.z + o.z)
					if l2 > -90:
						mean += l2
						k += 1
				if k > 2:
					var e := absf(l - mean / k)
					if e > .4:
						n += 1
						if n < 3:
							print("   spike at ", x, ",", z, " level ", l, " around ", mean / k, " bed ", T.h(q.x, q.z), " first ", T.h(q.x, q.z))
					if e > worst:
						worst = e
						where = q
		print(i * 2 + 2, " s: wet ", wetn, " spikes ", n, " worst ", worst, " middle level ", T.pond(m.x, m.z))
		if i == 1:
			C.ok(n < 12, "it heaves, but it does not bristle (%d)" % n)
		if i == 4:
			C.ok(n == 0 and wetn > 1200, "the crater is a calm lake")
	T.restore()


## pictures from inside a mountain
func inside() -> void:
	var T = G.terrain
	var P = G.player
	Engine.time_scale = 1.0
	C.wipe(M)
	T.restore()
	G.day_t = .36
	var w := hill(34, 90)
	w[0] = T.at(w[0] - (w[1] - w[0]).normalized() * 9.0)      # far enough off to aim at it
	var d: Vector3 = (w[1] - w[0]).normalized()
	var a: Vector3 = w[0] + Vector3(0, 3.6, 0)
	for i in 16:
		T.bore(a + d * i * 6, a + d * (i + 1) * 6, 4.5, 4.5, .12)
	T.bore(a + d * 60, a + d * 60 + d.cross(Vector3.UP) * 14, 5, 6, .15)
	var s := a + d * 50
	P.global_position = Vector3(s.x, T.under(s.x, s.z, s.y) + .1, s.z)
	P.yaw = atan2(-d.x, -d.z)
	P.pitch = -.08
	await G.wait(1.5)
	await C.snap(M, "in_1")
	T.pour(P.global_position + d * 10, 6, 5)
	await G.wait(1.2)
	await C.snap(M, "in_2")
	P.global_position = a - d * 14 + Vector3(0, 1, 0)
	await G.wait(1.5)
	await C.snap(M, "in_3")
	P.yaw += PI * .85
	P.global_position = w[1] + d * 16 + Vector3(0, 2, 0)
	await G.wait(1.5)
	await C.snap(M, "in_4")
	C.ok(true, "pictures")


## where the time goes while a mountain comes apart
func pace() -> void:
	var T = G.terrain
	var P = G.player
	Engine.time_scale = 1.0
	G.sandbox = true
	G.god = true
	for id in ["punch", "tsunami", "hollow"]:
		C.wipe(M)
		T.restore()
		P.global_position = T.at(Vector3(671, 0, -135)) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = 4.59
		P.pitch = -.05
		await G.wait(1.5)
		var L: Dictionary = D.leg_spell(id)
		var line := ""
		var last := Time.get_ticks_usec()
		var from := last
		var slow := 0.0
		var sum := 0.0
		var n := 0
		var next := 0.0
		while last - from < 9000000:
			var t := (last - from) / 1000000.0
			if t < 2.4 and t >= next:
				next = t + .1
				P.mana = 9999
				G.magic.cast(L, P.hand(), P.global_position + P.facing() * 40 + Vector3(0, 2, 0))
			await M.get_tree().process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			slow = maxf(slow, ms)
			sum += ms
			n += 1
			if n % 15 == 0:
				line += "%.0f(cpu %.0f, phys %.0f) " % [sum / 15.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000]
				sum = 0
		print(id, " slowest ", int(slow), " ms: ", line)
	C.ok(true, "measured")


## hold, one stroke sideways over the middle of it, let go. [name, where from, looking where, how high, how slanted]
func stroke(yaw: float, pitch: float, slant: float) -> void:
	var P = G.player
	var L: Dictionary = D.leg_spell("cleave")
	P.yaw = yaw + .42
	P.pitch = pitch - .5 * slant
	await G.wait(.4)
	for i in 46:
		P.mana = 9999
		P.yaw = yaw + .42 - i / 45.0 * .84
		P.pitch = pitch + (i / 45.0 - .5) * slant
		G.magic.cast(L, P.hand(), P.aim_pos())
		await M.get_tree().process_frame
	P.yaw = yaw
	P.pitch = pitch * .5


func behead(w: Array) -> void:
	var T = G.terrain
	var P = G.player
	Engine.time_scale = 1.0
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	G.day_t = .36
	P.global_position = T.at(w[1]) + Vector3(0, .1, 0)
	P.vel = Vector3.ZERO
	P.yaw = w[2]
	P.pitch = w[3] * .5
	await G.wait(1.5)
	await C.snap(M, "cut_%s_0" % w[0])
	await stroke(w[2], w[3], w[4])
	await C.snap(M, "cut_%s_1" % w[0])
	var before: PackedFloat32Array = T.hs.duplicate()
	var t0 := Time.get_ticks_usec()
	G.main.legends._release()
	print(w[0], " release ", (Time.get_ticks_usec() - t0) / 1000, " ms")
	var from := Time.get_ticks_msec()
	for i in 30:
		if T.slabs.live.is_empty():
			await M.get_tree().process_frame
	C.ok(T.slabs.live.size() >= 1 or T.slabs.seams.size() > 0, "a sideways stroke goes through")
	if w[0] != "level":
		C.ok(T.slabs.live.size() >= 1, "something comes off: %d" % T.slabs.live.size())
	for id in T.slabs.live:
		C.ok(T.slabs.live[id].still == (w[0] == "level"), "the top %s" % ("sits still" if w[0] == "level" else "comes loose"))
	var shots := [120, 2300, 3600, 4600, 5400, 6200, 7000, 8000, 10500]
	var last := Time.get_ticks_usec()
	var slow := 0
	var bits := 0
	for i in shots.size():
		while Time.get_ticks_msec() - from < shots[i]:
			await M.get_tree().process_frame
			var now := Time.get_ticks_usec()
			slow = maxi(slow, now - last)
			last = now
			for id in T.slabs.live:
				bits = T.slabs.live[id].bits.size()
		var line := ""
		for id in T.slabs.live:
			for c in T.slabs.live[id].bits:
				line += "%d:%s lean %.1f " % [c.state, str((c.pos - c.c).round()), c.lean]
		print(w[0], " ", shots[i], " fps ", Engine.get_frames_per_second(), " slowest ", slow / 1000, " ms  ", line)
		slow = 0
		await C.snap(M, "cut_%s_%d" % [w[0], i + 2])
		last = Time.get_ticks_usec()
	var t := 0.0
	while T.slabs.live.size() > 0 and t < 25:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
	await G.wait(.5)
	await C.snap(M, "cut_%s_11" % w[0])
	print("pieces ", bits, ", quiet after ", (Time.get_ticks_msec() - from) / 1000.0, " s")
	C.ok(T.slabs.live.is_empty(), "everything has come to rest")
	if w[0] == "level":
		C.ok(_dug(before)[1] < 6.0, "a level cut moves nothing")


func topple() -> void:
	var T = G.terrain
	C.wipe(M)
	T.restore()
	Engine.time_scale = 1.0
	var P := Vector3(671, 0, -135)
	var f := Vector3(-sin(4.59), 0, -cos(4.59))
	var top := P
	for i in 60:
		var q := P + f * i * 4
		if T.h(q.x, q.z) > T.h(top.x, top.z):
			top = q
	var low: float = T.h(P.x, P.z)
	var high: float = T.h(top.x, top.z)
	var at: Vector3 = Vector3(top.x, lerpf(low, high, .5), top.z)
	for i in 9:
		at.y = lerpf(low, high, .5 + i * .05)
		var ok_ := true
		for g in [Vector2(.17, 0), Vector2(-.17, 0), Vector2(0, .2), Vector2(0, .5)]:
			ok_ = ok_ and not T.slabs.weigh(at, g, PackedVector2Array([Vector2(top.x, top.z)]), 200.0, Vector2(P.x, P.z)).held
		if ok_:
			print("free all round from ", .5 + i * .05)
			break
	var was := 0.0
	var h0: PackedFloat32Array = T.hs.duplicate()
	var t0 := Time.get_ticks_usec()
	var S = T.slice(P + Vector3(0, 1.5, 0), at, Vector2(.17, 0), PackedVector2Array([Vector2(top.x, top.z)]))
	print("cut in ", (Time.get_ticks_usec() - t0) / 1000, " ms, pieces ", S.bits.size() if S else 0, " step ", S.step if S else 0, " size ", [S.w, S.d] if S else 0)
	C.ok(S != null and S.bits.size() > 0, "the top comes off")
	if S == null:
		return
	C.ok(absf(T.h(top.x, top.z) - at.y) < .1, "and leaves a flat face at %.1f of %.1f m" % [T.h(top.x, top.z) - low, high - low])
	for v in S.th:
		was += v
	var th := 0.0
	T.slabs._wait(S)
	for k in S.bits:
		C.ok(k.feet.size() > 8 and k.r > 2, "piece %d has weight and feet" % k.k)
	var ride: float = T.walk(top.x, top.z, high + .2)
	C.ok(absf(ride - high) < 1.0, "you can still stand on it (%.1f, was %.1f)" % [ride, high])
	var t := 0.0
	while T.slabs.live.size() > 0 and t < 25:
		await M.get_tree().process_frame
		t += M.get_process_delta_time()
	C.ok(T.slabs.live.is_empty(), "it all came down in %.1f s" % t)
	var more := 0.0
	var worst := 0.0
	for i in T.hs.size():
		var d: float = T.hs[i] - h0[i]
		if d > .01:
			more += d
			worst = maxf(worst, d)
	var lumps: Array = S.crumbs
	print("lumps ", lumps.size(), " sizes ", lumps.slice(0, 12).map(func(q): return snappedf(q.r, .1)), " volume of them ", int(lumps.reduce(func(a, q): return a + q.vol, 0.0)), " of ", int(was), " into the land ", int(more))
	C.ok(lumps.size() > S.bits.size() * 2 and lumps.all(func(q): return q.state == 4), "it broke into %d lumps and all of them came to rest" % lumps.size())
	C.ok(more < was * 1.1, "no more land than there was mountain")
	C.ok(more > was * .3, "and lies beside the rest: %.0f of %.0f m3, up to %.0f m high" % [more, was, worst])
	# half way down, a new friend, or a new world
	T.restore()
	S = T.slice(P + Vector3(0, 1.5, 0), at, Vector2(.17, 0), PackedVector2Array([Vector2(top.x, top.z)]))
	await G.wait(1.5)
	T.slabs.hurry()
	C.ok(T.slabs.live.is_empty(), "a new friend finds nothing in mid-air")
	T.slice(P + Vector3(0, 1.5, 0), at, Vector2(-.17, 0), PackedVector2Array([Vector2(top.x, top.z)]))
	T.restore()
	await G.wait(.3)
	C.ok(T.slabs.live.is_empty() and T.hs == h0, "putting the world back puts the mountain back")
	# gravity decides: too level and it stays, steeper is faster
	S = T.slice(P + Vector3(0, 1.5, 0), at, Vector2(.08, 0), PackedVector2Array([Vector2(top.x, top.z)]))
	C.ok(S != null and S.still and T.hs == h0, "a nearly level cut holds")
	await G.wait(3.0)
	C.ok(T.slabs.live.is_empty() and T.hs == h0, "and nothing has moved afterwards")
	var far := []
	for g in [.2, .5]:
		S = T.slice(P + Vector3(0, 1.5, 0), at, Vector2(0, g), PackedVector2Array([Vector2(top.x, top.z)]))
		T.slabs._wait(S)
		while not S.going:
			await M.get_tree().process_frame
		var b = S.bits[0]
		var from: Vector3 = b.pos
		var t2 := 0.0
		while t2 < 1.0:
			t2 += M.get_process_delta_time()
			await M.get_tree().process_frame
		var d: Vector3 = b.pos - from
		C.ok(d.z < -.3 and absf(d.x) < .1 and d.y < 0, "it goes straight down the slope %s" % d)
		far.append(d.length())
		T.restore()
	C.ok(far[1] > far[0] * 1.8, "and faster on a steeper one: %.1f and %.1f m in a second" % far)
	# flat ground has no top
	C.ok(T.slice(Vector3(20, 5, 20), T.at(Vector3(20, 0, -8)) + Vector3(0, .5, 0), Vector2.ZERO, PackedVector2Array([Vector2(20, -8)])) == null or T.slabs.live.size() < 2, "flat ground is left alone")
	T.restore()


func pace2() -> void:
	var T = G.terrain
	var P = G.player
	Engine.time_scale = 1.0
	G.sandbox = true
	G.god = true
	for w in [[Vector3(654, 0, 631), 1.889, .20, .24], [Vector3(522, 0, -134), 1.88, .15, .2]]:
		C.wipe(M)
		T.restore()
		P.global_position = T.at(w[0]) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = w[1]
		await G.wait(2.5)
		var seen := 0
		for part in ["still", "draw", "cut"]:
			var line := ""
			if part == "draw":
				await stroke(w[1], w[2], w[3])
				continue
			elif part == "cut":
				var l: Array = G.main.legends.hold.get("air", [])
				var t0 := Time.get_ticks_usec()
				G.main.legends._release()
				line = "(release %d ms) " % ((Time.get_ticks_usec() - t0) / 1000)
			var last := Time.get_ticks_usec()
			var from := last
			var slow := 0.0
			var sum := 0.0
			var hard := 0
			T.slabs.took.clear()
			var n := 0
			while last - from < (13000000 if part == "cut" else 900000):
				await M.get_tree().process_frame
				var now := Time.get_ticks_usec()
				var ms := (now - last) / 1000.0
				last = now
				for id in T.slabs.live:
					seen = T.slabs.live[id].bits.size()
				slow = maxf(slow, ms)
				sum += ms
				n += 1
				hard = maxi(hard, T.slabs.think)
				if n % 20 == 0:
					var st := {}
					for id in T.slabs.live:
						for c in T.slabs.live[id].bits + T.slabs.live[id].crumbs:
							st[c.state] = st.get(c.state, 0) + 1
					line += "%.0f(%.1f %s) " % [sum / 20.0, hard / 1000.0, str(st).replace(" ", "") if st.size() else ""]
					hard = 0
					sum = 0
			if part == "cut":
				C.ok(seen > 0, "cut while measuring: %d pieces" % seen)
			print(part, " slowest ", int(slow), " ms: ", line)
			print("land made: ", T.slabs.took.map(func(q): return q / 1000))
	C.ok(true, "measured")


func _dirs(yaw: float, a: Vector2, b: Vector2, n := 40) -> Array:
	var o := []
	for i in n:
		var q := a.lerp(b, float(i) / (n - 1))
		o.append(Vector3(sin(yaw + q.x) * cos(q.y), sin(q.y), -cos(yaw + q.x) * cos(q.y)))
	return o


## a stroke, and the ways it could go through the land
func _plan(l: Array) -> Dictionary:
	var A = G.main.legends
	var K: Dictionary = A.Line.read(G.player.eye.origin, l, A._near())
	var o: Array = A._plans(K) if K.way == "line" else []
	return {} if o.is_empty() else o[0]


func _weigh(L: Dictionary) -> Dictionary:
	var o: Vector3 = G.player.global_position
	return G.terrain.slabs.weigh(L.p, L.g, PackedVector2Array(), 260.0, Vector2(o.x, o.z), L.view, L.bend)


## what a line on the screen turns into
func strokes() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	C.wipe(M)
	T.restore()
	G.god = true
	for w in [[Vector3(654, 0, 631), 1.889, "spire"], [Vector3(671, 0, -135), 4.59, "mesa"]]:
		P.global_position = T.at(w[0]) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = w[1]
		P.pitch = 0
		await G.wait(1.0)
		var y: float = -w[1]
		var L := _plan(_dirs(y, Vector2(-.6, .12), Vector2(.6, .12)))
		C.ok(L.size() > 0, "%s: a line through sky and mountain is a cut" % w[2])
		if L.is_empty():
			continue
		var K := _weigh(L)
		var short := _plan(_dirs(y, Vector2(-.05, .12), Vector2(.05, .12)))
		if short.size() > 0 and w[2] == "mesa":
			C.ok(_weigh(short).held, "%s: a short scratch does not cut a mountain in two" % w[2])
		C.ok(K.peak > 10, "%s: %.0f m come off over %d m2" % [w[2], K.peak, K.cells * 16])
		var S := _plan(_dirs(y, Vector2(-.3, .05), Vector2(.3, .30)))
		C.ok(S.size() > 0 and (-S.g).normalized().dot(Vector2(-sin(w[1] - PI * .5), -cos(w[1] - PI * .5))) < -.6, "%s: a leaning line slides to its low end" % w[2])
		C.ok(A.Line.read(P.eye.origin, _dirs(y, Vector2(0, -.2), Vector2(.05, .5))).n.y < .31, "an upright line is upright")
		var loop := []
		for i in 60:
			var a := i * TAU / 58
			loop.append_array(_dirs(y, Vector2(cos(a) * .3, -.4 + sin(a) * .15), Vector2(cos(a) * .3, -.4 + sin(a) * .15), 2))
		C.ok(A.Line.read(P.eye.origin, loop).way == "loop", "a loop is a loop")
		var hook := _dirs(y, Vector2(0, .1), Vector2(-.3, .06), 20)   # press, reach back, and then the sweep
		hook.append_array(_dirs(y, Vector2(-.3, .06), Vector2(.4, .2), 40))
		var hk: Dictionary = A.Line.read(P.eye.origin, hook)
		C.ok(hk.way == "line" and absf(A.Line.off(hk, P.eye.origin + _dirs(y, Vector2(0, .12), Vector2(0, .12), 2)[0] * 100).x) < 1.0, "reaching back first does not spoil the line")
		C.ok(A.Line.read(P.eye.origin, _dirs(y, Vector2.ZERO, Vector2(.01, .0))).way == "", "a click is a click")


func _bow(yaw: float, a: Vector2, b: Vector2, sag: float, shake: float, rng: RandomNumberGenerator) -> Array:
	var l := _dirs(yaw, a, b, 60)   # what a hand makes of a straight line
	var up := (b - a).orthogonal().normalized()
	var o := []
	for i in l.size():
		var u := i / 59.0
		var q := a.lerp(b, u) + up * (sag * 4.0 * u * (1.0 - u) + rng.randf_range(-shake, shake))
		o.append(Vector3(sin(yaw + q.x) * cos(q.y), sin(q.y), -cos(yaw + q.x) * cos(q.y)))
	return o


## is the cut where the line was? Measured on the screen, in degrees, at everything the line runs over
func true_line() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	Engine.time_scale = 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots := [[Vector3(654, 0, 631), 1.889], [Vector3(671, 0, -135), 4.59], [Vector3(232, 0, -583), 1.23], [Vector3(522, 0, -134), 1.88]]
	while spots.size() < 22:
		var q: Vector3 = T.at(Vector3(rng.randf_range(-700, 700), 0, rng.randf_range(-700, 700)))
		if q.y > 2.0:
			spots.append([q, rng.randf() * TAU])
	var kinds := {"level": [Vector2(-.42, .10), Vector2(.42, .10)], "slanted": [Vector2(-.42, .02), Vector2(.42, .22)], "downhill": [Vector2(-.4, -.05), Vector2(.4, -.12)], "steep down": [Vector2(-.4, -.10), Vector2(.4, -.30)],
		"45": [Vector2(-.25, -.05), Vector2(.25, .45)], "65": [Vector2(-.12, -.05), Vector2(.12, .47)], "80": [Vector2(-.05, -.1), Vector2(.05, .5)], "upright": [Vector2(0, -.1), Vector2(0, .5)]}
	var all := {}
	var fell := 0
	var wrong := 0
	var near := 0
	for w in spots:
		P.global_position = T.at(w[0]) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = w[1]
		P.pitch = 0.0
		await G.wait(.25)
		var o: Vector3 = P.global_position
		for name_ in kinds:
			for sag in [0.0, .05]:
				var l := _bow(-w[1], kinds[name_][0], kinds[name_][1], sag, .004, rng)
				var K: Dictionary = A.Line.read(P.eye.origin, l, A._near())
				if K.way != "line":
					C.ok(false, "%s is a line" % name_)
					continue
				var tag: String = name_ + (" bent" if sag > 0 else "")
				if not all.has(tag):
					all[tag] = {"line": [], "cut": []}
				var from := 6
				for i in range(from, 54):
					var d: Vector3 = l[i]
					all[tag].line.append(rad_to_deg(absf(A.Line.off(K, K.e + d * 100.0).x) / 100.0))
				# the one it would use
				var use := {}
				var W := {}
				for q in A._plans(K):
					W = _weigh(q)
					if W.parts.any(A._worth):
						use = q
						break
				if use.is_empty():
					continue
				fell += 1
				var S := {"p": use.p, "g": use.g, "bend": use.bend}
				for v in W.parts:
					if not v.held:
						T.slabs.shape(v, use.p, use.g)
				for i in range(from, 54):
					var d: Vector3 = l[i]
					var q: Vector3 = T.ray(K.e + d * K.near, d, 420.0, false)
					var far: float = q.distance_to(K.e)
					if far > 250 or T.normal(q.x, q.z).y > .72:
						continue
					var h: float = absf(T.slabs.flat(S, q.x, q.z) - q.y) * sqrt(1.0 - d.y * d.y)
					all[tag].cut.append(rad_to_deg(h / far))
					# and the land itself: gone right above the line, still there right below it
					for up in [.05, -.05]:
						var d2 = (d + K.n * up * signf(K.n.y)).normalized()
						var q2: Vector3 = T.ray(K.e + d2 * K.near, d2, 420.0, false)
						if q2.distance_to(q) > 12.0 + far * .05:
							continue
						var gone := 0.0
						for v in W.parts:
							if not v.held:
								gone = maxf(gone, T.slabs.thick({"x0": v.X0, "z0": v.Z0, "w": v.w, "d": v.d, "th": v.th}, q2.x, q2.z))
						near += 1
						if up < 0 and gone > 1.5 + far * .02:
							wrong += 1
	for k in all:
		var a: Array = all[k].line
		var b: Array = all[k].cut
		a.sort()
		b.sort()
		print("%-16s line %.2f typical %.2f worst   cut %s (%d)" % [k, a[a.size() / 2], a[-1], "%.2f typical %.2f at 95%% %.2f worst" % [b[b.size() / 2], b[int(b.size() * .95)], b[-1]] if b.size() > 0 else "-", b.size()])
		C.ok(a[int(a.size() * .95)] < .6, "%s: the surface is the line" % k)
		if b.size() > 20:
			C.ok(b[int(b.size() * .95)] < 1.2, "%s: the cut is where the line was" % k)
	print("cuts that took something off: ", fell, " land gone below the line: ", wrong, " of ", near)
	C.ok(fell > 10, "%d of them took something off" % fell)
	C.ok(wrong < near * .03, "nothing below the line goes: %d of %d" % [wrong, near])
	Engine.time_scale = 1.0


## pictures: the line while it is drawn, and what it did, without moving the camera
func shots_of_lines() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	var L: Dictionary = D.leg_spell("cleave")
	G.sandbox = true
	G.god = true
	G.day_t = .36
	Engine.time_scale = 1.0
	var n := 0
	for w in [[Vector3(522, 0, -134), 1.88, Vector2(-.35, .05), Vector2(.35, .30), .05], [Vector3(671, 0, -135), 4.59, Vector2(-.03, -.15), Vector2(.04, .55), .02], [Vector3(654, 0, 631), 1.889, Vector2(-.22, -.02), Vector2(.22, .42), .03], [Vector3(671, 0, -135), 4.59, Vector2(-.3, .12), Vector2(.05, .02), .04]]:
		C.wipe(M)
		T.restore()
		P.global_position = T.at(w[0]) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = w[1] - w[2].x
		P.pitch = w[2].y
		await G.wait(1.2)
		var up: Vector2 = (w[3] - w[2]).orthogonal().normalized()
		for i in 50:
			var u := i / 49.0
			var q: Vector2 = w[2].lerp(w[3], u) + up * w[4] * 4.0 * u * (1.0 - u)
			P.mana = 9999
			P.yaw = w[1] - q.x
			P.pitch = q.y
			G.magic.cast(L, P.hand(), P.aim_pos())
			await M.get_tree().process_frame
		A.hold["done"] = true
		for i in 12:   # back to where all of it can be seen
			A.hold.seen = Time.get_ticks_msec()
			P.yaw = w[1]
			P.pitch = .12
			await M.get_tree().process_frame
		A.hold.seen = Time.get_ticks_msec() + 3000
		await C.snap(M, "line_%d_0" % n)
		print("drawn: ", A.hold.raw.size(), " far ", int(A.hold.far), " ", A.Line.read(P.eye.origin, A.hold.air).way)
		A._release()
		await G.wait(.75)
		await C.snap(M, "line_%d_1" % n)
		await G.wait(1.6)
		await C.snap(M, "line_%d_2" % n)
		if n < 2:   # and a few steps to the side, up close
			var f: Vector3 = P.facing()
			var goal: Vector3 = P.global_position + f * 14.0 + f.cross(Vector3.UP) * (7.0 if n == 0 else 4.0)
			P.global_position = T.at(goal) + Vector3(0, .1, 0)
			P.yaw = w[1] + (.35 if n == 0 else .2)
			P.pitch = .2
			await G.wait(1.0)
			await C.snap(M, "line_%d_3" % n)
		print("picture ", n, " pieces ", T.slabs.live.size(), " lines ", T.slabs.seams.size())
		n += 1
	C.ok(true, "pictures")


## lines that nothing came off of: Unmake the Hour takes them back, and an upright one parts the land
func unmade_lines() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	Engine.time_scale = 1.0
	P.global_position = T.at(Vector3(671, 0, -135)) + Vector3(0, .1, 0)
	P.vel = Vector3.ZERO
	P.yaw = 4.59
	await G.wait(.6)
	var was: PackedFloat32Array = T.hs.duplicate()
	for l in [_dirs(-4.59, Vector2(0, -.2), Vector2(.02, .5)), _dirs(-4.59, Vector2(-.05, .1), Vector2(.05, .1)), _dirs(-4.59, Vector2(-.4, -.25), Vector2(.4, -.25))]:
		await A._stroke(A.Line.read(P.eye.origin, l, A._near()))
	C.ok(T.slabs.seams.size() == 3, "three lines: %d" % T.slabs.seams.size())
	C.ok(T.hs == was, "and not a grain of the land moved")
	A._rewind(P.global_position, P.global_position)
	await G.wait(2.0)
	C.ok(T.mat.get_shader_parameter("unmade").w > 50.0, "they go as the wall passes them")
	for i in 60:
		if not A.unmaking:
			break
		await G.wait(.25)
	C.ok(T.slabs.seams.is_empty() and T.mat.get_shader_parameter("seams") == 0, "Unmake the Hour leaves none of them")
	# one straight down through the middle, and then a slanted one: only the half on the far side of the first has to come off
	var y := -4.59
	var full := _plan(_dirs(y, Vector2(-.5, .10), Vector2(.5, .22)))
	var W0 := _weigh(full)
	A.ter.slit(A.Line.pack(A.Line.read(P.eye.origin, _dirs(y, Vector2(0, -.3), Vector2(.0, .9)), A._near())), Vector2(P.global_position.x, P.global_position.z))
	var W1 := _weigh(full)
	print("whole ", W0.parts.map(func(q): return [q.held, q.cells]), " parted ", W1.parts.map(func(q): return [q.held, q.cells]))
	C.ok(W1.parts.size() > W0.parts.size() or W1.cells < W0.cells * .8, "an upright cut parts the mountain")
	T.restore()
	C.ok(T.slabs.seams.is_empty(), "clean")


## the same thing standing up
func _dug(h0: PackedFloat32Array) -> Array:
	var T = G.terrain
	var n := 0
	var deep := 0.0
	for i in h0.size():
		var d: float = h0[i] - T.hs[i]
		if d > .01:
			n += 1
			deep = maxf(deep, d)
	return [n, deep]


## how often does the land come loose, from all over the place, and does what stays really stay?
func attached() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	Engine.time_scale = 2.0
	var tally := {}
	var free := 0
	var held := 0
	var bad := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var spots := []
	for i in 40:
		var q: Vector3 = T.at(Vector3(rng.randf_range(-700, 700), 0, rng.randf_range(-700, 700)))
		if q.y > 2.0:
			spots.append([q, rng.randf() * TAU])
	for w in [[Vector3(654, 0, 631), 1.889], [Vector3(671, 0, -135), 4.59], [Vector3(232, 0, -583), 1.23]]:
		spots.append([T.at(w[0]), w[1]])
	for w in spots:
		P.global_position = w[0] + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = w[1]
		P.pitch = 0.0
		await G.wait(.25)
		var L := _plan(_dirs(-w[1], Vector2(-.42, .0), Vector2(.42, .16)))
		if L.is_empty():
			continue
		var o: Vector3 = P.global_position
		var K := _weigh(L)
		if K.peak < 5.0 or K.cells < 12:
			continue
		for v in [.55, .75]:
			for up in [.0, .1, .2]:
				var L2 := _plan(_dirs(-w[1], Vector2(-v, up), Vector2(v, up + .16 * v / .42)))
				if L2.size() > 0:
					var K3 := _weigh(L2)
					if K3.peak >= 5.0 and K3.cells >= 12:
						var kk := str([v, up])
						tally[kk] = tally.get(kk, Vector2i.ZERO) + (Vector2i(0, 1) if K3.held else Vector2i(1, 0))
		if K.held:
			held += 1
		else:
			free += 1
			print("free at ", o.round(), " yaw ", snappedf(w[1], .01), " cells ", K.cells, " peak ", int(K.peak))
			# free means: walk round it, and there is open air (or lower ground) everywhere
			var n: int = K.n
			for i in n * n:
				if K.on[i]:
					for j in [i - 1, i + 1, i - n, i + n]:
						if not K.on[j]:
							var x: float = K.x0 + (j % n) * 4 + 2.0
							var z: float = K.z0 + (j / n) * 4 + 2.0
							if T.h(x, z) - T.slabs.flat(L, x, z) > 7.5 and Vector2(x - L.p.x, z - L.p.z).length() < 245.0:
								bad += 1
		if [Vector3(654, 0, 631), Vector3(671, 0, -135), Vector3(232, 0, -583)].any(func(v): return Vector2(v.x - o.x, v.z - o.z).length() < 1.0):
			print("known mountain at ", o, " held ", K.held, " side ", K.side, " m2 ", K.cells * 16)
	print("tally loose, held: ", tally)
	print("free ", free, " held ", held)
	C.ok(bad == 0, "nothing comes loose that is still joined on: %d" % bad)
	C.ok(held > 0 and free > 0, "%d loose, %d still attached" % [free, held])
	# the village: a cut drawn there must leave the land alone
	var b := _house()
	P.global_position = T.at(b.p + Vector3(21, 0, 0))
	P.yaw = PI / 2
	await G.wait(.5)
	var h0: PackedFloat32Array = T.hs.duplicate()
	var tried := 0
	for k in 8:
		P.yaw = k * TAU / 8
		await G.wait(.1)
		var l := _dirs(-P.yaw, Vector2(-.42, .0), Vector2(.42, .16))
		var L := _plan(l)
		if L.is_empty():
			continue
		var K := _weigh(L)
		if K.held and K.peak > 5:
			tried += 1
			await A._stroke(A.Line.read(P.eye.origin, l, A._near()))
	await G.wait(6.0)
	var d := _dug(h0)
	C.ok(tried > 0 and T.slabs.seams.size() > 0, "%d cuts that do not go through leave their lines (%.1f m deep at most)" % [tried, d[1]])
	T.restore()
	Engine.time_scale = 1.0


func upright() -> void:
	var T = G.terrain
	var P = G.player
	for w in [["mesa", Vector3(671, 0, -135), 4.59], ["spire", Vector3(654, 0, 631), 1.889]]:
		C.wipe(M)
		T.restore()
		G.sandbox = true
		G.god = true
		G.day_t = .36
		P.global_position = T.at(w[1]) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = w[2]
		P.pitch = -.15
		await G.wait(1.5)
		var was: PackedFloat32Array = T.hs.duplicate()
		var L: Dictionary = D.leg_spell("cleave")
		for i in 40:
			P.mana = 9999
			P.pitch = -.15 + i / 39.0 * .7
			G.magic.cast(L, P.hand(), P.aim_pos())
			await M.get_tree().process_frame
		G.main.legends._release()
		await G.wait(.12)
		await C.snap(M, "up_%s_2" % w[0])
		P.pitch = .05
		await G.wait(4.0)
		await C.snap(M, "up_%s_3" % w[0])
		C.ok(T.slabs.seams.size() == 1 and T.slabs.seams[0].wall, "%s: an upright cut is one thin line" % w[0])
		C.ok(T.hs == was, "%s: and no trench" % w[0])


# ------------------------------------------------------------ everything else in two
func halves() -> void:
	var T = G.terrain
	var W = G.world
	var P = G.player
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	Engine.time_scale = 3.0
	var tree = null
	var rock = null
	for e in W.props:
		if e.on and not e.has("solid") and T.h(e.p.x, e.p.z) > 2.0:
			if e.k.begins_with("tree") and e.k != "tree_ancient" and W.TREE[e.k][4] == 1 and T.normal(e.p.x, e.p.z).y > .97 and (tree == null or Vector2(e.p.x, e.p.z).length() < Vector2(tree.p.x, tree.p.z).length()):
				tree = e
			if rock == null and e.k.begins_with("rock_") and G.prop_aabb(e.k).end.y * e.s > 1.0:
				rock = e
	P.global_position = T.at(tree.p + Vector3(9, 0, 0))
	await G.wait(.3)
	var H = W.halves
	W.swipe(H.plane(tree.p + Vector3(0, 1.5, 0), Vector3(.3, 1, 0)), tree.p + Vector3(0, 1, 0), 1.0, 9000, Vector3(1, 0, 0))
	C.ok(not tree.on and H.bits.size() >= 2, "a blade leaves a tree in two halves")
	var top = H.bits[-2]
	var low = H.bits[-1]
	C.ok(top.s > 0 and top.go.x > .8, "the top tips the way the cut slopes")
	var y0: float = top.e1.y
	await G.wait(4.0)
	C.ok(top.e1.y < y0 - 1.0 and top.e1.y > T.h(top.e1.x, top.e1.z) - .4, "and comes to lie on the ground")
	C.ok(low.state == 5 and low.b == Basis.IDENTITY, "the stump stays where it was")
	C.ok(is_equal_approx(top.e0.distance_to(top.e1), top.len), "a trunk does not stretch")
	await G.wait(16.0)
	C.ok(H.bits.is_empty() and H.lying.size() == 2 and is_instance_valid(top.n) and top.n.visible, "trunk and stump stay where they are")
	var log_y: float = top.e0.y
	T.crater((top.e0 + top.e1) * .5, 6, 4)
	await G.wait(3.0)
	print("log was ", log_y, " now ", top.e0, " ", top.e1, " ground ", T.h(top.e0.x, top.e0.z), " ", T.h(top.e1.x, top.e1.z), " state ", top.state, " tree ", tree.k, tree.p, tree.s, " lying ", H.lying.size(), " slope ", T.normal(tree.p.x, tree.p.z).y)
	C.ok(top.e0.y < log_y - 1.0 and absf(top.e0.y - T.h(top.e0.x, top.e0.z)) < 1.2, "a log rolls into a new crater")
	W.hurt((top.e0 + top.e1) * .5, 3.0, 300, "fire")
	C.ok(not H.lying.has(top), "a blast leaves only splinters of it")
	W.regrow(tree, false)
	C.ok(H.lying.is_empty(), "the stump goes when the tree grows back")
	T.restore()
	P.global_position = T.at(rock.p + Vector3(9, 0, 0))
	await G.wait(.2)
	W.swipe(H.plane(rock.p + Vector3(0, .5, 0), Vector3.UP), rock.p + Vector3(0, .5, 0), 1.0, 9000)
	var lid = H.bits[-2] if H.bits.size() >= 2 else null
	C.ok(lid != null, "rocks as well")
	if lid != null and not lid.slim:
		var was: Vector3 = lid.e0
		await G.wait(1.0)
		C.ok(lid.e0.distance_to(was) < .01, "a level cut through a boulder moves nothing")
	# a fist does not cut
	P.global_position = T.at(tree.p + Vector3(9, 0, 0))
	W.regrow(tree, false)
	H.clear()
	W.blunt = true
	W.hurt(tree.p, 1.0, 9000, "metal")
	W.blunt = false
	C.ok(not tree.on and H.bits.is_empty(), "a fist knocks it over in one piece")
	W.regrow(tree, false)
	W.hurt(tree.p, 1.0, 9000, "metal")
	print("iron: bits ", H.bits.size(), " tree on ", tree.on, " hp ", tree.get("hp"), " lying ", H.lying.size(), " far ", P.global_position.distance_to(tree.p), " at ", P.global_position, " hp ", P.hp, " dead ", P.dead)
	C.ok(H.bits.size() == 2, "any other iron cuts")
	# creatures
	H.clear()
	var c = G.main.spawn("wolf", P.global_position + Vector3(5, .5, 0))
	await G.wait(.4)
	W.edge = H.plane(c.mid(), Vector3(.2, 1, 0))
	c.damage(5, "metal")
	W.edge = null
	C.ok(H.bits.is_empty() and not c.dead, "a scratch splits nobody")
	W.edge = H.plane(c.mid(), Vector3(.2, 1, 0))
	c.damage(9999, "metal")
	W.edge = null
	C.ok(c.dead and H.bits.size() == 2 and H.bits[0].mats.size() > 0, "the blow that ends it does")
	c = G.main.spawn("wolf", P.global_position + Vector3(5, .5, 0))
	await G.wait(.4)
	H.clear()
	c.damage(9999, "fire")
	C.ok(H.bits.is_empty(), "fire does not")
	# a house
	var b = _house()
	P.global_position = T.at(b.p + Vector3(20, 0, 0))
	await G.wait(.3)
	var all: int = b.alive
	W.storey(b, H.plane(b.p + Vector3(0, 2.2, 0), Vector3(.05, 1, 0)))
	C.ok(b.alive == all, "cut level, a house keeps standing")
	b.erase("cut_at")
	W.storey(b, H.plane(b.p + Vector3(0, 2.2, 0), Vector3(.4, 1, 0)))
	C.ok(b.alive < all and b.alive > all * .1 and H.tops.size() == 1, "cut at a slant, its top comes off in one go: %d of %d stay" % [b.alive, all])
	var n: int = W.debris.size()
	await G.wait(5.0)
	C.ok(H.tops.size() == 0 or H.tops[0].state == 2, "slides off and breaks up on the ground")
	C.ok(W.debris.size() > n + 20, "into the pieces it was made of: %d" % (W.debris.size() - n))
	W.rebuild(b.p, 5)
	C.ok(b.alive == all, "and can be put back")
	var tw = null
	for q in W.B.list:
		if q.kind == "tower" and q.p.y > 1.0 and q.pc.size() > 150 and (tw == null or q.p.distance_to(b.p) < tw.p.distance_to(b.p)):
			tw = q
	P.global_position = T.at(tw.p + Vector3(24, 0, 0))
	await G.wait(.3)
	C.ok(W.B.loose(tw).size() < tw.pc.size() * .1, "a tower nobody touched stands on its own: %d of %d loose" % [W.B.loose(tw).size(), tw.pc.size()])
	H.tops.clear()
	W.storey(tw, H.plane(tw.p + Vector3(0, .1, 0), Vector3(.25, 1, 0)))
	C.ok(H.tops.size() == 1 and H.tops[0].tall, "cut at its foot, a tower tips over whole")
	if H.tops.size() == 1:
		var ts: Dictionary = H.tops[0]
		await G.wait(1.5)
		C.ok(ts.state < 2 and ts.ang > .02, "slowly at first: %.2f" % ts.ang)
		await G.wait(6.0)
		C.ok(ts.state == 2 and ts.ang > .8, "and breaks when it is down: %.2f" % ts.ang)
	W.rebuild(tw.p, 5)
	# nothing hangs in the air
	W.items.clear()
	var q: Vector3 = T.at(P.global_position + Vector3(3, 0, 14))
	var it: Dictionary = W.add_item("embercap", q)
	it.t = -99.0
	var it2: Dictionary = W.add_item("gold", q + Vector3(1, 0, 0))
	it2["amt"] = 1
	it2.t = -99.0
	var plant = null
	for w in W.wild:
		if w.on and w.h == 0.0 and T.h(w.p.x, w.p.z) > 6.0 and not T.roofed(w.p):
			plant = w
			break
	W.add_chest(q + Vector3(-1, 0, 0), 0)
	var box: Dictionary = W.chests[-1]
	await G.wait(.5)
	T.crater(q, 7, 5)
	await G.wait(3.0)
	C.ok(absf(it.p.y - maxf(T.h(it.p.x, it.p.z), T.pond(it.p.x, it.p.z))) < .2 and it.p.y < q.y - 2.0, "drops fall into a new crater")
	C.ok(absf(it2.p.y - maxf(T.h(it2.p.x, it2.p.z), T.pond(it2.p.x, it2.p.z))) < .2, "coins too")
	C.ok(absf(box.n.position.y - T.h(box.p.x, box.p.z)) < .2 and box.p.y < q.y - 1.5, "and chests")
	W.chests.pop_back()
	box.n.queue_free()
	P.global_position = T.at(plant.p + Vector3(12, 0, 0))
	await G.wait(3.0)
	C.ok(plant.n != null, "a plant to undermine")
	T.crater(plant.p, 7, 5)
	await G.wait(3.0)
	C.ok(plant.n != null and absf(plant.n.position.y - maxf(T.h(plant.p.x, plant.p.z), T.pond(plant.p.x, plant.p.z))) < .2 and plant.p.y < plant.y0 - 1.5, "growing things as well")
	var hive = null
	for w in W.wild:
		if w.on and w.tr != null and w.tr.on:
			hive = w
			break
	P.global_position = T.at(hive.p + Vector3(12, 0, 0))
	await G.wait(3.0)
	W.fell(hive.tr, Vector3.RIGHT)
	await G.wait(3.0)
	C.ok(hive.h == 0.0 and absf(hive.p.y - T.h(hive.p.x, hive.p.z)) < .2, "a hive falls with its tree")
	T.restore()
	G.main.reset_world()
	await G.wait(1.0)
	C.ok(plant.p.y > plant.y0 - .1, "and all is back where it was with the land")
	Engine.time_scale = 1.0


func _house() -> Dictionary:
	var best := {}
	for b in G.world.B.list:
		if b.kind == "house" and b.alive == b.pc.size() and b.p.y > 2.0 and (best.is_empty() or b.p.distance_to(G.world.spots["village"]) < best.p.distance_to(G.world.spots["village"])):
			best = b
	return best


## draw across a wood, a village, a crowd: what it looks like, and what it costs
func looks(what: String) -> void:
	var T = G.terrain
	var W = G.world
	var P = G.player
	Engine.time_scale = 1.0
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	G.day_t = .36
	G.main.set_meta("chat", true)
	var at_ := Vector3.ZERO
	var yaw := 0.0
	var pitch := .02
	if what == "woods":
		var most := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 700:
			var p := Vector3(rng.randf_range(-700, 700), 0, rng.randf_range(-700, 700))
			var y: float = T.h(p.x, p.z)
			if y < 3 or T.normal(p.x, p.z).y < .97 or W.near(p, 5.0).size() > 0:
				continue
			for k in 4:
				var f := Vector3(-sin(k * PI / 2), 0, -cos(k * PI / 2))
				var n := 0
				for e in W.near(p + f * 28.0, 24.0):
					if e.k.begins_with("tree") and absf(e.p.y - y) < 2.5:
						n += 1
				if n > most:
					most = n
					at_ = p
					yaw = k * PI / 2
		print("trees ahead ", most)
	elif what == "houses":
		var b := _house()
		var d := Vector3(1, 0, 0)
		for k in 16:
			var f := Vector3(sin(k * TAU / 16), 0, cos(k * TAU / 16))
			var q: Vector3 = b.p + f * 21.0
			if absf(T.h(q.x, q.z) - b.p.y) < 1.5 and W.near(b.p + f * 14.0, 7.0).size() < 2:
				d = f
		at_ = b.p + d * 21.0
		yaw = atan2(d.x, d.z)
		pitch = -.03
	else:
		at_ = Vector3(20, 0, -8)
		pitch = -.25
	P.global_position = T.at(at_) + Vector3(0, .1, 0)
	P.vel = Vector3.ZERO
	P.yaw = yaw
	P.pitch = pitch * .5
	await G.wait(2.5)
	var f2 := Vector3(-sin(yaw), 0, -cos(yaw))
	if what == "crowd":
		var ks := ["wolf", "skeleton", "golem", "shroom", "squire", "imp"]
		for i in 30:
			var q: Vector3 = T.at(P.global_position + f2 * (7.0 + (i / 6) * 2.4) + f2.cross(Vector3.UP) * ((i % 6) - 2.5) * 2.6)
			var c = G.main.spawn(ks[i % 6], q)
			c.hp = 20.0
			c.put("root", 9.0)
		await G.wait(1.2)
	var base := await _time(1.0)
	await stroke(yaw, pitch, .05 if what == "crowd" else .22)
	await C.snap(M, "half_%s_0" % what)
	var t0 := Time.get_ticks_usec()
	G.main.legends._release()
	print(what, " still ", base, "  release ", (Time.get_ticks_usec() - t0) / 1000, " ms")
	if C.opt("pace") != "":
		for i in 3:
			print(what, " ", i, " ", await _time(1.0), " halves ", W.halves.bits.size() + W.halves.lying.size(), " storeys ", W.halves.tops.size())
		for n in W.B.get_children():
			if n is MultiMeshInstance3D and n.multimesh in W.B.dmm.values():
				n.cast_shadow = 0
		print(what, " rubble without shadows ", await _time(1.0))
		await G.wait(1.0)
		G.main.reset_world()
		await G.wait(1.5)
		await stroke(yaw, pitch, .05 if what == "crowd" else -.16)
		print(what, " and again")
		G.main.legends._release()
		for i in 4:
			print(what, " ", i, " ", await _time(1.0), " halves ", W.halves.bits.size() + W.halves.lying.size(), " storeys ", W.halves.tops.size())
		await G.wait(4.0)
		var all: Array = W.halves.bits + W.halves.lying
		for step in ["at rest", "no shadows", "hidden", "at rest"]:
			for q in all:
				q.n.visible = step != "hidden"
				for m in q.n.find_children("*", "GeometryInstance3D", true, false):
					m.cast_shadow = 0 if step == "no shadows" else 1
			print(what, " ", step, " ", await _time(1.0), " ", all.size())
		C.ok(true, "measured")
		return
	var from := Time.get_ticks_msec()
	var shots := [350, 900, 1500, 2100, 2800, 4000, 9000]
	for i in shots.size():
		while Time.get_ticks_msec() - from < shots[i]:
			await M.get_tree().process_frame
		await C.snap(M, "half_%s_%d" % [what, i + 1])
	C.ok(W.halves.bits.size() + W.halves.lying.size() > 0 or W.halves.tops.size() > 0, "%d halves, %d storeys" % [W.halves.bits.size() + W.halves.lying.size(), W.halves.tops.size()])


## [average, slowest] frame in ms over so many seconds
func _time(secs: float) -> String:
	var from := Time.get_ticks_usec()
	var last := from
	var slow := 0
	var n := 0
	var vp: RID = M.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var gpu := 0.0
	var cpu := 0.0
	var scr := 0.0
	while last - from < secs * 1000000.0:
		await M.get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		scr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var now := Time.get_ticks_usec()
		slow = maxi(slow, now - last)
		if now - last > 24000 and C.opt("pace") != "":
			print("SLOW ", (now - last) / 1000, " ms at ", (now - from) / 1000)
		last = now
		n += 1
	return "%.1f ms, slowest %d ms (card %.1f, draw calls %.1f, scripts %.1f)" % [(last - from) / 1000.0 / n, slow / 1000, gpu / n, cpu / n, scr / n]


## the other blades, in a wood and in the village
func cutters() -> void:
	var W = G.world
	var P = G.player
	Engine.time_scale = 1.0
	G.sandbox = true
	G.god = true
	G.day_t = .36
	var b := _house()
	for q in ["cutter", "blade"]:
		C.wipe(M)
		G.main.reset_world()
		await G.wait(.6)
		P.global_position = G.terrain.at(b.p + Vector3(16, 0, 14)) + Vector3(0, .1, 0)
		var d: Vector3 = b.p - P.global_position
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = 0.0
		await G.wait(1.5)
		var most := 0
		for i in 3:
			var s: Dictionary = D.leg_spell("cutter") if q == "cutter" else {"form": "blade", "el": "fire", "el2": "", "tw": [], "dmg": 400.0, "pow": 1.0}
			if q == "cutter":
				P.mana = 9999
				G.magic.cast(s, P.hand(), P.mid() + d.normalized() * 30)
				for k in 5:
					await G.wait(.12)
					most = maxi(most, W.halves.bits.size() + W.halves.tops.size())
					if i == 0:
						await C.snap(M, "half_%s_%d" % [q, k])
				break
			var tr = null
			for e in W.near(P.global_position, 60.0):
				if e.k.begins_with("tree") and (tr == null or e.p.distance_to(P.global_position) < tr.p.distance_to(P.global_position)):
					tr = e
			for k in 5:
				if tr != null and tr.on:
					W.swipe(W.halves.plane(tr.p + Vector3(0, 1.4, 0), Vector3(.25, 1, .1)), tr.p + Vector3(0, 1, 0), .5, 95, Vector3.RIGHT, false, "fire")
			most = maxi(most, W.halves.bits.size())
		C.ok(most > 0, "%s: %d halves" % [q, most])


## a whole wood cut down at once, and left lying
func many() -> void:
	var W = G.world
	var P = G.player
	Engine.time_scale = 1.0
	G.sandbox = true
	G.god = true
	G.day_t = .36
	var best := Vector3.ZERO
	var most := 0
	for e in W.props:
		if e.id % 9 == 0 and e.k.begins_with("tree"):
			var n: int = W.near(e.p, 45.0).size()
			if n > most:
				most = n
				best = e.p
	P.global_position = G.terrain.at(best + Vector3(0, 0, 47)) + Vector3(0, .1, 0)
	P.yaw = 0.0
	P.pitch = 0.0
	await G.wait(3.0)
	print("standing ", await _time(1.5))
	var l: Array = W.near(best, 45.0)
	var t0 := Time.get_ticks_usec()
	for e in l:
		if not e.has("solid"):
			W.fell(e, Vector3(1, 0, 0), W.halves.plane(e.p + Vector3(0, 1.2, 0), Vector3(G.to(.4), 1, G.to(.4))))
	print("felled ", l.size(), " in one frame: ", (Time.get_ticks_usec() - t0) / 1000, " ms")
	for i in 4:
		print("falling ", await _time(1.5), " moving ", W.halves.bits.size())
	await C.snap(M, "half_many_0")
	await G.wait(4.0)
	print("lying ", await _time(2.0), " moving ", W.halves.bits.size(), " lying ", W.halves.lying.size())
	P.global_position = G.terrain.at(best + Vector3(0, 0, 8)) + Vector3(0, .1, 0)
	P.pitch = -.2
	await G.wait(1.5)
	print("among them ", await _time(2.0))
	await C.snap(M, "half_many_1")
	C.ok(W.halves.lying.size() > 20, "they are all still there")


## four of them, up close, and a barrel, a rock and a cactus
func close() -> void:
	var W = G.world
	var P = G.player
	var T = G.terrain
	Engine.time_scale = 1.0
	C.wipe(M)
	G.sandbox = true
	G.god = true
	G.day_t = .36
	P.global_position = T.at(Vector3(20, 0, -8)) + Vector3(0, .1, 0)
	P.yaw = 0.0
	P.pitch = -.12
	await G.wait(2.0)
	var l := []
	var ks := ["wolf", "golem", "squire", "shroom", "skeleton"]
	for i in 5:
		var c = G.main.spawn(ks[i], T.at(P.global_position + Vector3((i - 2) * 1.9, 0, -3.6)))
		c.hp = 5.0
		c.put("root", 9.0)
		l.append(c)
	await G.wait(.9)
	for c in l:
		W.edge = W.halves.plane(c.mid(), Vector3(.35, 1, -.1))
		c.damage(500, "metal", Vector3(0, 0, -3))
	W.edge = null
	C.ok(W.halves.bits.size() == 10, "five in ten")
	var last := 0
	for i in 5:
		await G.wait(.22 if i < 4 else 1.2)
		await C.snap(M, "half_close_%d" % i)
	await G.wait(5.0)
	C.ok(W.halves.bits.is_empty() and W.halves.lying.is_empty(), "and none left later")


## the Shrine in the thickest wood there is
func feast() -> void:
	var W = G.world
	var P = G.player
	Engine.time_scale = 1.0
	G.sandbox = true
	G.god = true
	G.day_t = .36
	var best := Vector3.ZERO
	var most := 0
	for e in W.props:
		if e.id % 9 == 0 and e.k.begins_with("tree") and G.terrain.normal(e.p.x, e.p.z).y > .93:
			var n: int = W.near(e.p, 45.0).size()
			if n > most:
				most = n
				best = e.p
	P.global_position = G.terrain.at(best + Vector3(2, 0, 2)) + Vector3(0, .1, 0)
	P.yaw = 0.0
	P.pitch = .02
	await G.wait(2.5)
	print("things around ", most, "  standing ", await _time(1.5))
	P.mana = 9999
	G.magic.cast(D.leg_spell("shrine"), P.hand(), P.aim_pos())
	await G.wait(.75)
	if G.main.legends.hold.get("id", "") == "shrine":
		G.main.legends._release()
	for i in 14:
		print("shrine ", await _time(1.0), " moving ", W.halves.bits.size(), " lying ", W.halves.lying.size(), " rubble ", W.debris.size())
		if i in [2, 4, 7, 12]:
			await C.snap(M, "half_feast_%d" % i)
	C.ok(W.halves.lying.size() > 20, "everything in pieces: %d" % W.halves.lying.size())


## a line across land that goes on past it
func scratch() -> void:
	var T = G.terrain
	var P = G.player
	Engine.time_scale = 1.0
	G.sandbox = true
	G.god = true
	G.day_t = .36
	P.global_position = T.at(Vector3(671, 0, -135)) + Vector3(0, .1, 0)
	P.yaw = 4.59
	P.pitch = .05
	await G.wait(2.0)
	var h0: PackedFloat32Array = T.hs.duplicate()
	await stroke(4.59, .10, .26)
	G.main.legends._release()
	await G.wait(.6)
	await C.snap(M, "half_held_0")
	await G.wait(5.0)
	await C.snap(M, "half_held_1")
	var d := _dug(h0)
	C.ok(d[1] < 6.0, "a line, and the mountain stays: %.1f m deep at most" % d[1])


## a line that begins and ends in the sky, with a mountain in between: does the top come off?
func skies() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	Engine.time_scale = 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots := [Vector3(654, 0, 631), Vector3(671, 0, -135), Vector3(232, 0, -583), Vector3(522, 0, -134)]
	for i in 30:
		spots.append(Vector3(rng.randf_range(-700, 700), 0, rng.randf_range(-700, 700)))
	var loose := 0
	var all := 0
	for w in spots:
		if T.h(w.x, w.z) < 2.0:
			continue
		P.global_position = T.at(w) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.pitch = 0.0
		await G.wait(.2)
		var e: Vector3 = P.eye.origin
		# the skyline all round: how high the land reaches in each direction
		var sky := PackedFloat32Array()
		for k in 180:
			var a := k * TAU / 180
			var m := -9.0
			for j in range(4, 100):
				var x := e.x + sin(a) * j * 5.0
				var z := e.z - cos(a) * j * 5.0
				m = maxf(m, (T.h(x, z) - e.y) / (j * 5.0))
			sky.append(atan(m))
		var o: Vector3 = P.global_position
		for k in range(0, 180, 6):
			for half in [10, 16, 22]:   # 20, 32 and 44 degrees to each side
				var a: float = sky[(k - half + 180) % 180]
				var b: float = sky[(k + half) % 180]
				var top: float = sky[k]
				var pl := maxf(a, 0.0) + .03
				var pr := maxf(b, 0.0) + .03
				if top < maxf(pl, pr) + .12:
					continue
				if absf(pl - pr) < .12:
					pr = pl + .12
				var d0: Vector3 = _dirs(k * TAU / 180, Vector2(-half * TAU / 180, pl), Vector2.ZERO, 2)[0]
				var d1: Vector3 = _dirs(k * TAU / 180, Vector2(half * TAU / 180, pr), Vector2.ZERO, 2)[0]
				var straight := []   # straight on the screen
				for q in 60:
					straight.append(d0.lerp(d1, q / 59.0).normalized())
				var L := _plan(straight)
				if L.is_empty():
					continue
				var K := _weigh(L)
				if K.peak < 5.0 or K.cells < 12:
					continue
				all += 1
				loose += int(not K.held)
				if K.held or w == spots[3] or w == spots[1]:
					print("sky vol ", int(K.vol), " ", o.round(), " yaw ", snappedf(-k * TAU / 180, .01), " half ", half * 2, " pitch ", snappedf(pl, .01), "..", snappedf(pr, .01), " held ", K.held, " side ", snappedf(K.side, .01), " cells ", K.cells, " peak ", int(K.peak), " ", K.get("why", []))
				break
	print("SKY loose ", loose, " of ", all)
	C.ok(all > 5 and loose > all * .8, "a line from sky to sky takes the top off: %d of %d" % [loose, all])
	Engine.time_scale = 1.0


## a cliff that stands free, with a hill beside it that does not: the line goes through both
func cliffs() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	G.day_t = .36
	Engine.time_scale = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var found := []
	for i in 260:
		var q: Vector3 = T.at(Vector3(rng.randf_range(-720, 720), 0, rng.randf_range(-720, 720)))
		if q.y < 3.0 or T.normal(q.x, q.z).y < .9:
			continue
		var e := q + Vector3(0, 1.7, 0)
		P.global_position = q + Vector3(0, .1, 0)
		P.eye.origin = e
		var yaw := rng.randf() * TAU
		for pitch in [.06, -.06]:
			var L := _plan(_dirs(-yaw, Vector2(-.45, pitch - .10), Vector2(.45, pitch + .10)))
			if L.is_empty():
				continue
			var W := _weigh(L)
			var a = null
			var b = null
			for w in W.parts:
				if not w.held and a == null: a = w
				if w.held and b == null: b = w
			if a != null and b != null and a.peak > 14 and Vector2(q.x, q.z).distance_to(a.mid) < 130 and absf(angle_difference(yaw, atan2(-(a.mid.x - q.x), -(a.mid.y - q.z)))) < .3:
				found.append([a.peak * (2.0 if T.biome_at(q.x, q.z) in ["amber", "autumn", "ember"] else 1.0), q, yaw, pitch, a.mid, a.peak, T.biome_at(q.x, q.z)])
	found.sort_custom(func(a, b): return a[0] > b[0])
	print("places ", found.size(), " ", found.slice(0, 6))
	C.ok(found.size() > 0, "there are places like that")
	for n in mini(3, found.size()):
		var w: Array = found[n]
		T.restore()
		P.global_position = w[1] + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = w[2]
		P.pitch = w[3] * .5
		await G.wait(1.5)
		var was: float = T.h(w[4].x, w[4].y)
		await stroke(w[2], w[3], .22)
		await C.snap(M, "cliff_%d_0" % n)
		A._release()
		await G.wait(.6)
		await C.snap(M, "cliff_%d_1" % n)
		print(n, " loose ", T.slabs.live.size(), " lines ", T.slabs.seams.size(), " fps ", Engine.get_frames_per_second())
		C.ok(T.slabs.live.values().any(func(S): return not S.still) or T.h(w[4].x, w[4].y) < was - 5.0, "the free one goes")
		await G.wait(2.2)
		await C.snap(M, "cliff_%d_2" % n)
		for i in 40:
			if T.slabs.live.is_empty():
				break
			await G.wait(.4)
		await G.wait(.6)
		await C.snap(M, "cliff_%d_3" % n)
	# and a level one: it stays, and you can see where it was cut
	T.restore()
	var v: Array = found[0]
	P.global_position = v[1] + Vector3(0, .1, 0)
	P.yaw = v[2]
	await G.wait(1.0)
	await stroke(v[2], v[3] * .6, .02)
	A._release()
	await G.wait(5.0)
	await C.snap(M, "cliff_level")
	C.ok(T.slabs.seams.size() > 0, "a level cut leaves its line: %d" % T.slabs.seams.size())
	T.restore()
	C.ok(T.slabs.seams.is_empty(), "until the land is put back")


## does a piece turn the way a thing turns? Slowly at the edge, faster as it goes, and freely in the air
func turning() -> void:
	var T = G.terrain
	C.wipe(M)
	T.restore()
	Engine.time_scale = 1.0
	var P := Vector3(671, 0, -135)
	var f := Vector3(-sin(4.59), 0, -cos(4.59))
	var top := P
	for i in 60:
		var q := P + f * i * 4
		if T.h(q.x, q.z) > T.h(top.x, top.z):
			top = q
	var low: float = T.h(P.x, P.z)
	var high: float = T.h(top.x, top.z)
	for v in [[.8, Vector2(.25, 0)], [.8, Vector2(0, .35)], [.88, Vector2(-.3, .1)]]:
		T.restore()
		var S = T.slice(P + Vector3(0, 1.5, 0), Vector3(top.x, lerpf(low, high, v[0]), top.z), v[1], PackedVector2Array([Vector2(top.x, top.z)]))
		if S == null:
			continue
		var c = S.bits[0]
		var line := ""
		var jump := 0.0
		var air := 0
		var last: Vector3 = Vector3.ZERO
		var t := 0.0
		var say := 0.0
		var most := 0.0
		while c.state < 4 and t < 25:
			await M.get_tree().process_frame
			var dt: float = M.get_process_delta_time()
			t += dt
			if c.state == 1:
				var touching: bool = (Array(c.base) + Array(c.feet)).any(func(q): var p: Vector3 = c.pos + c.b * q; return T.h(p.x, p.z) > p.y - .3)
				most = maxf(most, c.w.length())
				if not touching:
					air += 1
					if last != Vector3.ZERO:
						jump = maxf(jump, (c.w - last).length())
					last = c.w
				else:
					last = Vector3.ZERO
				say -= dt
				if say <= 0:
					say = .25
					line += "%.0f/%.2f%s " % [rad_to_deg(c.b.y.angle_to(Vector3.UP)), c.w.length(), "" if touching else "a"]
		print("turned (degrees/speed, a = in the air): ", line, " hit at ", snappedf(c.hard, .1), " after ", snappedf(t, .1))
		C.ok(c.state == 4 and t < 25, "it comes down and breaks")
		C.ok(jump < .02, "nothing turns it in the air (%d frames, %.3f)" % [air, jump])
		C.ok(most < 3.0, "and it does not whirl: %.2f" % most)
	T.restore()


## what do as many gaps as the land will keep cost, right in front of you?
func gap_cost() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	C.wipe(M)
	T.restore()
	G.sandbox = true
	G.god = true
	Engine.time_scale = 1.0
	P.global_position = T.at(Vector3(671, 0, -135)) + Vector3(0, .1, 0)
	P.yaw = 4.59
	P.pitch = .12
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await G.wait(3.0)
	var vp: RID = M.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var o := []
	for many in [0, 4, 24]:
		while T.slabs.seams.size() < many:
			var k: float = T.slabs.seams.size() / 24.0
			var l := _dirs(-4.59, Vector2(-.5, -.12 + k * .5), Vector2(.5, .0 + k * .5)) if T.slabs.seams.size() % 2 == 0 else _dirs(-4.59, Vector2(-.5 + k, -.2), Vector2(-.45 + k, .6))
			T.slit(A.Line.pack(A.Line.read(P.eye.origin, l, A._near())), Vector2(P.global_position.x, P.global_position.z))
		await G.wait(5.0)
		var gpu := 0.0
		var t0 := Time.get_ticks_usec()
		for i in 120:
			await M.get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 120.0
		o.append(gpu)
		print("gaps ", many, " card ", snappedf(gpu, .01), " ms, frame ", snappedf((Time.get_ticks_usec() - t0) / 120000.0, .01), " ms")
		await C.snap(M, "gaps_%d" % many)
	C.ok(o[1] < o[0] + 1.0 and o[2] < o[0] + 3.3, "4 gaps cost %.2f ms, 24 gaps cost %.2f ms" % [o[1] - o[0], o[2] - o[0]])
	T.restore()


## cuts across and cuts down, in any order: what is free on all sides has to come out
func blocks() -> void:
	var T = G.terrain
	var P = G.player
	var A = G.main.legends
	G.sandbox = true
	G.god = true
	G.day_t = .36
	Engine.time_scale = 1.0
	var y := -4.59
	var across := [[Vector2(-.42, .16), Vector2(.36, .20)], [Vector2(-.42, .30), Vector2(.36, .33)]]
	var down := [[Vector2(-.28, -.2), Vector2(-.28, 1.0)], [Vector2(-.02, -.2), Vector2(-.02, 1.0)], [Vector2(.22, -.2), Vector2(.22, 1.0)]]
	for first in ["across", "down"]:
		C.wipe(M)
		T.restore()
		P.global_position = T.at(Vector3(671, 0, -135)) + Vector3(0, .1, 0)
		P.vel = Vector3.ZERO
		P.yaw = 4.59
		P.pitch = .12
		await G.wait(1.5)
		var was: PackedFloat32Array = T.hs.duplicate()
		var gone := 0
		var n := 0
		for q in (across + down if first == "across" else down + across):
			await A._stroke(A.Line.read(P.eye.origin, _dirs(y, q[0], q[1], 60), A._near()))
			await G.wait(.8)
			n += 1
			gone = maxi(gone, T.slabs.live.size())
			print(first, " first, cut ", n, ": pieces on the move ", T.slabs.live.size(), " gaps ", T.slabs.seams.size())
			if DisplayServer.get_name() != "headless":
				await C.snap(M, "block_%s_%d" % [first, n])
		for i in 5:
			await G.wait(.8)
			gone = maxi(gone, T.slabs.live.size())
			if DisplayServer.get_name() != "headless":
				await C.snap(M, "block_%s_%d" % [first, 6 + i])
		C.ok(gone >= 2, "%s first: blocks come out: %d" % [first, gone])
		for i in 60:
			if T.slabs.live.is_empty():
				break
			await G.wait(.4)
		C.ok(T.slabs.live.is_empty() and T.hs != was, "and come to rest")
	T.restore()


func _look_from(from: Vector3, to: Vector3) -> void:
	var P = G.player
	P.global_position = G.terrain.at(from) + Vector3(0, .1, 0)
	P.vel = Vector3.ZERO
	var d: Vector3 = to - P.global_position - Vector3(0, 1.6, 0)
	P.yaw = atan2(-d.x, -d.z)
	P.pitch = atan2(d.y, Vector2(d.x, d.z).length())


## lava behaves like something that runs. Needs a graphics card
func molten() -> void:
	var T = G.terrain
	var P = G.player
	var L = T.lava
	print("lakes ", L.lakes, " squares ", L.rest.size())
	C.ok(L.lakes.size() == 5, "five lakes")
	if T.rd == null:
		return
	G.sandbox = true
	G.god = true
	G.day_t = .4
	Engine.time_scale = 1.0
	C.wipe(M)
	T.restore()
	# ---- a lake at rest
	var q: Array = L.lakes[2]
	var mid := Vector3(q[0], q[3], q[1])
	var from := Vector3(q[0] + 4, 0, q[1] + q[2] + 5)
	_look_from(from, mid)
	await G.wait(3.0)
	C.wipe(M)
	C.ok(absf(L.level(q[0], q[1]) - q[3]) < .1, "at rest it stands where it should: %.2f, %.2f" % [L.level(q[0], q[1]), q[3]])
	await C.snap(M, "lava_0")
	# ---- blow away the ground beside it, half under the lake: it has to run in
	var side := mid + Vector3(0, 0, q[2] * .62)
	side.y = T.h(side.x, side.z)
	T.crater(side, 10.0, 7.0, .1)
	await G.wait(.5)
	await C.snap(M, "lava_1")
	await G.wait(1.5)
	await C.snap(M, "lava_2")
	await G.wait(5.0)
	await C.snap(M, "lava_3")
	var hung := 0
	var wet := 0
	for z in range(-24, 25, 2):
		for x in range(-24, 25, 2):
			var y: float = L.level(mid.x + x, mid.z + z)
			if y > -90:
				wet += 1
				for d in [Vector2i(2, 0), Vector2i(0, 2)]:
					var g: float = T.h(mid.x + x + d.x, mid.z + z + d.y)
					hung += int(y > g + 2.5 and L.level(mid.x + x + d.x, mid.z + z + d.y) < -90)
	var deep: float = L.level(side.x, side.z) - T.h(side.x, side.z)
	C.ok(deep > .8, "the hole beside it fills: %.1f deep, level %.1f of %.1f" % [deep, L.level(side.x, side.z), q[3]])
	C.ok(hung == 0 and wet > 30, "none of it hangs in the air: %d of %d" % [hung, wet])
	# ---- step into it
	G.god = false
	P.hp = G.max_hp()
	P.global_position = Vector3(side.x, L.level(side.x, side.z) - .3, side.z)
	P.vel = Vector3.ZERO
	await G.wait(.3)
	C.ok(P.hp < G.max_hp() and P.vel.y > 0, "it burns and throws you out")
	G.god = true
	# ---- and back
	T.restore()
	await G.wait(1.0)
	C.ok(absf(L.level(q[0], q[1]) - q[3]) < .1, "a new world has its lake back")
	# ---- the big one: open its rim and it comes down the mountain
	q = L.lakes[0]
	mid = Vector3(q[0], q[3], q[1])
	var best := Vector3.ZERO
	var low := 1e9
	for i in 24:
		var d := Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24))
		var y := -1e9
		for r in range(int(q[2]) - 4, int(q[2]) + 22):
			y = maxf(y, T.h(mid.x + d.x * r, mid.z + d.z * r))
		if y < low:
			low = y
			best = d
	T.cut(mid + best * (q[2] - 8), mid + best * (q[2] + 34) + Vector3(0, -14, 0), 5.0, 5.0, 1.5)
	_look_from(mid + best * (q[2] + 60) + best.cross(Vector3.UP) * 26, mid + best * (q[2] + 14) + Vector3(0, -8, 0))
	for i in 4:
		await G.wait(3.0)
		C.wipe(M)
		await C.snap(M, "lava_rim_%d" % i)
	var out := 0.0
	for r in range(int(q[2]) + 2, int(q[2]) + 90):
		if L.level(mid.x + best.x * r, mid.z + best.z * r) > -90:
			out = r - q[2]
	C.ok(out > 12.0, "an open rim lets it out: %.0f m so far" % out)
	T.restore()
	# ---- poured out on a meadow it creeps, cools and is gone; water boils on it
	var a: Vector3 = T.at(Vector3(-191, 0, -6))
	_look_from(a + Vector3(0, 0, 18), a)
	await G.wait(1.0)
	T.pour(a, 5, 2.0, Vector3.ZERO, 0.0, true)
	await G.wait(1.5)
	C.ok(L.level(a.x, a.z) > -90, "it can be poured anywhere")
	await C.snap(M, "lava_poured_0")
	T.pour(a + Vector3(6, 0, 0), 6, 2.5)
	await G.wait(.8)
	await C.snap(M, "lava_poured_1")
	var was: float = L.level(a.x, a.z)
	await G.wait(5.0)
	C.ok(L.level(a.x, a.z) < was - .1, "water puts it out: %.2f to %.2f" % [was, L.level(a.x, a.z)])
	T.restore()
	# ---- the volcano spell
	_look_from(a + Vector3(0, 0, 48), a + Vector3(0, 9, 0))
	await G.wait(.6)
	G.main.legends._volcano(P.facing(), a)
	await G.wait(7.0)
	await C.snap(M, "lava_volcano_0")
	await G.wait(5.0)
	await C.snap(M, "lava_volcano_1")
	T.restore()


func molten_cost() -> void:
	var T = G.terrain
	if T.rd == null:
		C.ok(true, "no graphics card")
		return
	G.sandbox = true
	G.god = true
	C.wipe(M)
	T.restore()
	var q: Array = T.lava.lakes[0]
	_look_from(Vector3(q[0] + 10, 0, q[1] + q[2] + 6), Vector3(q[0], q[3], q[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await G.wait(3.0)
	var ms := []
	for turn in 4:
		var with: bool = turn % 2 == 1
		T.lava.set_process(with)
		for m in T.lava.meshes:
			m.visible = with
		await G.wait(1.0)
		C.wipe(M)
		var t0 := Time.get_ticks_usec()
		for i in 240:
			await M.get_tree().process_frame
		ms.append((Time.get_ticks_usec() - t0) / 240000.0)
	print("frame without, with, without, with lava: ", ms)
	C.ok((ms[1] + ms[3] - ms[0] - ms[2]) * .5 < 1.6, "lava costs %.2f ms" % ((ms[1] + ms[3] - ms[0] - ms[2]) * .5))
	T.lava.set_process(true)


## its looks, from close above
func molten_looks() -> void:
	var T = G.terrain
	var L = T.lava
	if T.rd == null:
		C.ok(true, "no graphics card")
		return
	G.sandbox = true
	G.god = true
	G.day_t = .4
	Engine.time_scale = 1.0
	G.ui.visible = false
	C.wipe(M)
	T.restore()
	var cam := Camera3D.new()
	cam.fov = 62
	cam.far = 2000
	M.add_child(cam)
	var q: Array = L.lakes[2]
	var mid := Vector3(q[0], q[3], q[1])
	G.player.global_position = T.at(mid + Vector3(0, 0, 40)) + Vector3(0, .1, 0)
	cam.make_current()
	cam.look_at_from_position(mid + Vector3(6, 11, 24), mid + Vector3(0, -2, 2))
	await G.wait(2.5)
	C.wipe(M)
	await C.snap(M, "hot_0")
	var side := mid + Vector3(0, 0, q[2] * .62)
	T.crater(T.at(side), 10.0, 7.0, .1)
	for i in [1, 2, 3]:
		await G.wait([.0, .5, 1.0, 4.0][i])
		await C.snap(M, "hot_%d" % i)
	T.restore()
	# down a mountainside
	q = L.lakes[0]
	mid = Vector3(q[0], q[3], q[1])
	var d := Vector3(0, 0, 1)
	var low := 1e9
	for i in 24:
		var e := Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24))
		var y := -1e9
		for r in range(20, 50):
			y = maxf(y, T.h(mid.x + e.x * r, mid.z + e.z * r))
		if y < low:
			low = y
			d = e
	G.player.global_position = T.at(mid + d * 100) + Vector3(0, .1, 0)
	T.cut(mid + d * 16, mid + d * 62 + Vector3(0, -14, 0), 5.0, 5.0, 1.5)
	var foot: Vector3 = T.at(mid + d * 60)
	cam.look_at_from_position(foot + d * 34 + d.cross(Vector3.UP) * 30 + Vector3(0, 26, 0), foot)
	for i in 4:
		await G.wait(3.0)
		C.wipe(M)
		await C.snap(M, "hot_rim_%d" % i)
	T.restore()
	var a: Vector3 = T.at(Vector3(-191, 0, 20))
	G.player.global_position = T.at(a + Vector3(20, 0, 20)) + Vector3(0, .1, 0)
	cam.look_at_from_position(a + Vector3(4, 9, 15), a)
	await G.wait(1.5)
	T.pour(a, 4, 2.0, Vector3.ZERO, 0.0, true)
	await G.wait(2.0)
	await C.snap(M, "hot_grass")
	cam.look_at_from_position(a + Vector3(10, 30, 44), a + Vector3(0, 9, 0))
	G.main.legends._volcano(Vector3(0, 0, -1), a)
	await G.wait(8.0)
	await C.snap(M, "hot_volcano_0")
	await G.wait(5.0)
	await C.snap(M, "hot_volcano_1")
	T.restore()
	G.player.cam.make_current()
	G.ui.visible = true
	C.ok(true, "pictures")


## a hole beside a lake: does it fill up level?
func molten_level() -> void:
	var T = G.terrain
	var L = T.lava
	if T.rd == null:
		C.ok(true, "no graphics card")
		return
	G.sandbox = true
	G.god = true
	Engine.time_scale = 1.0
	T.restore()
	var q: Array = L.lakes[2]
	var mid := Vector3(q[0], q[3], q[1])
	G.player.global_position = T.at(mid + Vector3(0, 0, 40)) + Vector3(0, .1, 0)
	await G.wait(1.5)
	T.crater(T.at(mid + Vector3(0, 0, q[2] * .62)), 10.0, 7.0, .1)
	var tilt := 0.0
	for i in 7:
		await G.wait([.3, .7, 1.0, 2.0, 4.0, 6.0, 10.0][i])
		var o := []
		var hi := -1e9
		var lo := 1e9
		for z in range(-16, 25, 4):
			var y: float = L.level(mid.x, mid.z + z)
			o.append("%.1f/%s" % [T.h(mid.x, mid.z + z) - q[3], "-" if y < -90 else "%.1f" % (y - q[3])])
			if y > -90:
				hi = maxf(hi, y)
				lo = minf(lo, y)
		tilt = hi - lo
		print("level ", " ".join(o))
	C.ok(tilt < .6, "level after a while: %.2f m from end to end" % tilt)
	T.restore()


## Hermit's Wave at whatever you are looking at
func _wave(secs := 2.4) -> void:
	var P = G.player
	var L: Dictionary = D.leg_spell("kame")
	var t := 0.0
	while t < secs:
		P.cds.clear()
		P.mana = 9999
		G.magic.cast(L, P.hand(), P.aim_pos())
		await M.get_tree().process_frame
		t += M.get_process_delta_time()


func moonshot() -> void:
	var T = G.terrain
	var P = G.player
	var K = G.main.sky
	var A = G.main.legends
	var pic = DisplayServer.get_name() != "headless" and C.opt("pics", "1") == "1"
	G.sandbox = true
	G.god = true
	Engine.time_scale = 1.0
	C.wipe(M)
	G.main.reset_world()
	P.global_position = T.at(Vector3(-191, 0, 20)) + Vector3(0, .1, 0)
	P.vel = Vector3.ZERO
	# by day it is on the other side of the world
	G.day_t = .5
	await G.wait(1.0)
	C.ok(not K.moon_there() and K.moon_pos().y < 0, "under the horizon by day")
	A.free = false
	A._moon(P.facing(), P.global_position + P.facing() * 30)
	C.ok(A.free and G.luna.fell == null, "and out of reach")
	# by night there is
	G.day_t = .0
	await G.wait(1.0)
	C.wipe(M)
	C.ok(K.moon_up(), "the moon is up")
	var m: Vector3 = K.moon_pos()
	P.yaw = atan2(-m.x, -m.z)
	P.pitch = asin(m.y)
	P.yaw += .5
	await _wave(.5)
	await G.wait(2.5)
	C.ok(not K.moon_dead, "a miss is a miss")
	P.yaw -= .5
	await G.wait(.5)
	if pic: await C.snap(M, "moon_0")
	var was: PackedFloat32Array = T.hs.duplicate()
	await _wave()
	var seen := {}
	var slow := 0.0
	var t0 := G.now
	while G.now - t0 < 16.0:
		await M.get_tree().process_frame
		if K.mt > .1:
			slow = maxf(slow, M.get_process_delta_time())
		for q in [[.5, 1], [1.4, 2], [2.2, 3], [2.55, 4], [3.0, 5], [4.0, 6], [6.0, 7], [12.0, 8]]:
			if K.mt > q[0] and not seen.has(q[1]):
				seen[q[1]] = true
				if pic:
					var f0: float = P.cam.fov
					await C.snap(M, "moon_%d" % q[1])
					P.cam.fov = f0
		if K.mt > 12.2:
			break
	print("slowest frame ", slow * 1000.0, " ms")
	C.ok(K.moon_dead and K.mt > K.BURST, "it blows up")
	C.ok(T.hs == was, "and the land is left alone")
	C.ok(K.hole > .8, "the clouds have made way: %.2f" % K.hole)
	# no moon, no Moonfall
	A.free = false
	A._moon(P.facing(), P.global_position + P.facing() * 30)
	await G.wait(.4)
	C.ok(A.free and not A.moon_busy, "Moonfall has nothing to pull down, and costs nothing")
	# another wave at the empty place
	await _wave(.4)
	await G.wait(1.5)
	C.ok(K.mt > K.BURST, "it cannot die twice")
	A._rewind(P.facing(), P.global_position)
	var low := false
	var t1 := G.now
	while G.now - t1 < 12.0:
		await M.get_tree().process_frame
		if K.moon_dead == false and K.mt < 3.0 and not low and pic:
			low = true
			await C.snap(M, "moon_9")
		if K.mt == 0 and K.moon_gone == 0 and not A.unmaking:
			break
	await G.wait(1.0)
	if pic: await C.snap(M, "moon_10")
	C.ok(not K.moon_dead and K.moon_up() and K.wreck == null, "Unmake the Hour puts it back")
	C.ok(K.hole < .05, "and the clouds")
	A._moon(P.facing(), P.global_position + P.facing() * 60)
	await G.wait(.5)
	C.ok(A.moon_busy, "and Moonfall works again")
