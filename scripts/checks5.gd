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
	var k: int = (int(s.z + 1024) / 64) * 32 + int(s.x + 1024) / 64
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
	C.ok(V.top.is_empty() and V.node.is_empty() and T.hs == T.h0, "and a new world has no holes")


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
							print("   spike at ", x, ",", z, " level ", l, " around ", mean / k, " bed ", T.h(q.x, q.z), " first ", T.h0[(int(q.z) + 1024) * 2048 + int(q.x) + 1024])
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
