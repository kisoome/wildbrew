extends Node3D
## Rock with holes in it. The land is a height for every metre; where a spell has bored into the side
## of something, that 16 m tile also gets real depth: how far each cubic metre is from open air.
## Everything is worked out on spare threads and drawn as a mesh in place of the flat ground.
const S := 16
const FAR := 8.0             # solid, as far as anyone cares
const LOW := -46.0          # as deep as anything goes: below that nothing can be dug, and there is a floor
const B0 := -3               # the lowest block, which holds it
const B1 := 29
var T = null
var bl := {}                 # block -> 4096 distances to the nearest hollow (negative: inside it), y runs fastest
var top := {}                # hollow tile -> 256 heights: where the rock ended before it was bored
var seen := {}               # hollow tile -> 256 heights as they were when last looked at
var bot := {}                # hollow tile -> 256 heights of its lowest floor, which is where water lies
var node := {}               # hollow tile -> its mesh
var dirty := {}
var jobs := {}               # task -> tile
var done := []
var lock := Mutex.new()
var mask: Image
var mtex: ImageTexture
var mask_new := false
var base := {}               # tile -> [top, {block: distances}]: the holes that were always there
var look := {}               # tile -> what the rock looks like in there
var later := {}              # not on the card yet: no need for a picture of it
var near := {}               # squares of flat ground, small and large, that touch a hollow tile
var mat: ShaderMaterial
static var table := []


func setup(t) -> void:
	T = t
	mask = Image.create(128, 128, false, Image.FORMAT_R8)
	mtex = ImageTexture.create_from_image(mask)
	RenderingServer.global_shader_parameter_set("holes", mtex)
	mat = G.shader_mat("cave")
	if table.is_empty():
		_make_table()
	# one grain of cave far below everything, so that the card has met the material before you dig
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(.1, 0, 0), Vector3(0, 0, .1)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.RED, Color.RED, Color.RED])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MeshInstance3D.new()
	m.mesh = am
	m.material_override = mat
	m.position = Vector3(0, -60, 0)
	m.extra_cull_margin = 16000
	add_child(m)


func tile(x: int, z: int) -> int:
	return (z >> 4) << 9 | (x >> 4)


func _key(bx: int, by: int, bz: int) -> int:
	return (by + 8) << 20 | bz << 9 | bx


## the lowest ground here, under every roof
func floor_(x: float, z: float) -> float:
	var i := clampi(roundi(x + T.H), 0, T.N - 1)
	var j := clampi(roundi(z + T.H), 0, T.NZ - 1)
	var b = bot.get(tile(i, j)) if bot.size() > 0 else null
	return T.hs[j * T.N + i] if b == null else b[(j & 15) << 4 | (i & 15)]


func hollow(x: float, z: float) -> bool:
	return top.has(tile(clampi(int(x + T.H), 0, T.N - 1), clampi(int(z + T.H), 0, T.NZ - 1)))


# ------------------------------------------------------------ what is where
## distance to the hollow at a grid point
func cv(x: int, y: int, z: int) -> float:
	var b = bl.get(_key(x >> 4, y >> 4, z >> 4))
	return FAR if b == null else b[((z & 15) << 8) | ((x & 15) << 4) | (y & 15)]


func rock(x: int, z: int) -> float:
	var t = top.get(tile(x, z))
	return T.hs[z * T.N + x] if t == null else t[(z & 15) << 4 | (x & 15)]


## below zero inside rock, above zero in the open. Roughly metres
func dens(p: Vector3) -> float:
	var fx := clampf(p.x + T.H, 0.0, T.N - 1.001)
	var fz := clampf(p.z + T.H, 0.0, T.NZ - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix; fz -= iz
	var r0 := rock(ix, iz)
	var r1 := rock(ix + 1, iz)
	var r2 := rock(ix, iz + 1)
	var r3 := rock(ix + 1, iz + 1)
	if p.y > maxf(maxf(r0, r1), maxf(r2, r3)) + 6.0:
		return p.y - lerpf(lerpf(r0, r1, fx), lerpf(r2, r3, fx), fz)
	# every corner knows for itself whether it is rock, exactly as the picture of it does. Mixing the heights
	# and the hollows separately makes walls nobody can see wherever untouched ground meets the floor of a hole
	var iy := floori(p.y)
	var fy := p.y - iy
	var a := lerpf(maxf(iy - r0, -cv(ix, iy, iz)), maxf(iy + 1 - r0, -cv(ix, iy + 1, iz)), fy)
	var b := lerpf(maxf(iy - r1, -cv(ix + 1, iy, iz)), maxf(iy + 1 - r1, -cv(ix + 1, iy + 1, iz)), fy)
	var c := lerpf(maxf(iy - r2, -cv(ix, iy, iz + 1)), maxf(iy + 1 - r2, -cv(ix, iy + 1, iz + 1)), fy)
	var d := lerpf(maxf(iy - r3, -cv(ix + 1, iy, iz + 1)), maxf(iy + 1 - r3, -cv(ix + 1, iy + 1, iz + 1)), fy)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz)


## the floor below someone whose feet are at y. If they are inside rock: the way up, however far
func under(x: float, z: float, y: float) -> float:
	var q := Vector3(x, y + .7, z)
	var d := dens(q)
	if d < 0:
		while d < 0 and q.y < 470:
			q.y += maxf(.3, -d * .8)
			d = dens(q)
		return q.y
	var was := q.y
	while q.y > LOW:
		if d < .03:
			return q.y
		was = q.y
		q.y -= clampf(d * .6, .12, 6.0)
		d = dens(q)
		if d < 0:
			for i in 5:
				var m := (was + q.y) * .5
				if dens(Vector3(x, m, z)) < 0: q.y = m
				else: was = m
			return was
	return LOW


# ------------------------------------------------------------ digging
## a round passage from a to b, r0 wide at one end and r1 at the other
func bore(a: Vector3, b: Vector3, r0: float, r1: float, rough: float) -> void:
	var rm := maxf(r0, r1) * (1.0 + rough) + 3.0
	var H: float = T.H
	var lo := Vector3i(clampi(int(minf(a.x, b.x) + H - rm), 2, T.N - 4), floori(maxf(minf(a.y, b.y) - rm, LOW - 2)), clampi(int(minf(a.z, b.z) + H - rm), 2, T.NZ - 4))
	var hi := Vector3i(clampi(int(maxf(a.x, b.x) + H + rm) + 1, 2, T.N - 4), ceili(minf(maxf(a.y, b.y) + rm, 440)), clampi(int(maxf(a.z, b.z) + H + rm) + 1, 2, T.NZ - 4))
	if lo.x >= hi.x or lo.z >= hi.z or lo.y >= hi.y:
		return
	var ab := b - a
	var todo := []
	var mid := Vector3(7.5, 7.5, 7.5)
	for bz in range(lo.z >> 4, (hi.z >> 4) + 1):
		for bx in range(lo.x >> 4, (hi.x >> 4) + 1):
			var peak := -99.0   # nothing to dig above the ground
			for z in range(0, 17, 4):
				for x in range(0, 17, 4):
					peak = maxf(peak, rock(mini(bx * 16 + x, T.N - 1), mini(bz * 16 + z, T.NZ - 1)))
			for by in range(lo.y >> 4, (hi.y >> 4) + 1):
				if by * 16 > peak + 6.0:
					break
				var c := Vector3(bx * 16 - H, by * 16, bz * 16 - H) + mid
				var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), .001), 0, 1)
				if c.distance_to(a + ab * t) < rm + 13.5:
					var k := _key(bx, by, bz)
					todo.append([k, bl.get(k), Vector3(bx * 16 - H, by * 16, bz * 16 - H)])
	if todo.is_empty():
		return
	var out := []
	out.resize(todo.size())
	var nz: FastNoiseLite = T.nz[4]
	var work := func(i: int) -> void: out[i] = _bore_block(todo[i][1], todo[i][2], a, ab, r0, r1, rough, nz)
	if todo.size() > 1:
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, todo.size(), -1, true))
	else:
		work.call(0)
	for i in todo.size():
		if out[i] != null:
			bl[todo[i][0]] = out[i]
	# which columns felt it, and which tiles therefore need depth
	var rc := Rect2i(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z)
	var ap := Vector2(a.x + H, a.z + H)
	var bp := Vector2(b.x + H, b.z + H)
	var tiles := {}
	for z in range(maxi(1, (lo.z - 2) >> 4), mini(510, (hi.z + 2) >> 4) + 1):
		for x in range(maxi(1, (lo.x - 2) >> 4), mini(510, (hi.x + 2) >> 4) + 1):
			var c := Vector2(x * 16 + 7.5, z * 16 + 7.5)
			if Geometry2D.get_closest_point_to_segment(c, ap, bp).distance_to(c) < rm + 13.5:
				tiles[z << 9 | x] = true
	for t in tiles:
		_own(t)
	for t in tiles:
		_settle(t, rc)
	_mark(tiles)


func _bore_block(old, o: Vector3, a: Vector3, ab: Vector3, r0: float, r1: float, rough: float, nz: FastNoiseLite):
	var v: PackedFloat32Array
	if old == null:
		v = PackedFloat32Array()
		v.resize(4096)
		v.fill(FAR)
	else:
		v = old.duplicate()
	var l2 := maxf(ab.length_squared(), .001)
	var flat := Vector2(ab.x, ab.z)
	var f2 := maxf(flat.length_squared(), .001)
	var rm := maxf(r0, r1) * (1.0 + rough) + FAR
	var any := false
	var i := 0
	for z in 16:
		for x in 16:
			var p := o + Vector3(x, 0, z) - a
			var tt := clampf((p.x * flat.x + p.z * flat.y) / f2, 0, 1)
			if Vector2(p.x - flat.x * tt, p.z - flat.y * tt).length_squared() > rm * rm:
				i += 16
				continue
			var base := p.dot(ab)
			for y in 16:
				var t := clampf((base + y * ab.y) / l2, 0, 1)
				var q := p - ab * t
				q.y += y
				var r := lerpf(r0, r1, t)
				var d := q.length() - r
				if o.y + y < LOW + 5.0:      # the bottom of everything, a little uneven
					d = maxf(d, LOW + 1.5 + nz.get_noise_2d((o.x + x) * 2.0, (o.z + z) * 2.0) * 1.2 - o.y - y)
				if d < FAR:
					if rough > 0 and d < 4.0 and d > -r * .6:
						d += nz.get_noise_3d((o.x + x) * 1.6, (o.y + y) * 1.6, (o.z + z) * 1.6) * r * rough
					if d < v[i]:
						v[i] = d
						any = true
				i += 1
	return v if any or old != null else null


func _own(t: int) -> void:
	if top.has(t):
		return
	var a := PackedFloat32Array()
	for z in S:
		var o: int = ((t >> 9) * S + z) * T.N + (t & 511) * S
		a.append_array(T.hs.slice(o, o + S))
	top[t] = a
	seen[t] = a.duplicate()


## the highest solid ground of a column that began at height r
func _peak(x: int, z: int, r: float) -> float:
	var y := floori(r)
	var c0 := lerpf(cv(x, y, z), cv(x, y + 1, z), r - y)
	if c0 >= 0:
		return r
	var yb := r
	while y > LOW:
		var c := cv(x, y, z)
		if c >= 0:
			return lerpf(float(y), yb, c / maxf(c - c0, .0001))
		c0 = c
		yb = y
		y -= 1
	return LOW


## where the roof fell in, or never was, the ground is the floor of the hole
func _settle(t: int, rc: Rect2i) -> void:
	var x0 := (t & 511) * S
	var z0 := (t >> 9) * S
	var r: PackedFloat32Array = top[t]
	var s: PackedFloat32Array = seen[t]
	for z in range(maxi(z0, rc.position.y), mini(z0 + S, rc.end.y + 1)):
		for x in range(maxi(x0, rc.position.x), mini(x0 + S, rc.end.x + 1)):
			var i := (z & 15) << 4 | (x & 15)
			var y := _peak(x, z, r[i])
			if y == r[i]:   # still a roof. An eggshell does not hold
				var g := floori(y - 1.3)
				if cv(x, g, z) < 0:
					for k in range(g, floori(y) + 3):
						_put(x, k, z, minf(cv(x, k, z), -.6))
					y = _peak(x, z, r[i])
			var j: int = z * T.N + x
			if absf(T.hs[j] - y) > .001:
				if y < T.hs[j] - .2:
					T.paint[j * 4 + 2] = 255
				T.hs[j] = y
			s[i] = y
	seen[t] = s


func _put(x: int, y: int, z: int, v: float) -> void:
	var k := _key(x >> 4, y >> 4, z >> 4)
	if not bl.has(k):
		if v >= FAR:
			return
		var a := PackedFloat32Array()
		a.resize(4096)
		a.fill(FAR)
		bl[k] = a
	bl[k][((z & 15) << 8) | ((x & 15) << 4) | (y & 15)] = v


## something else changed the heights in here: carry it into the rock
func follow(rc: Rect2i) -> void:
	if top.is_empty():
		return
	var tiles := {}
	for tz in range(maxi(0, rc.position.y - 1) >> 4, (mini(T.NZ - 1, rc.end.y + 1) >> 4) + 1):
		for tx in range(maxi(0, rc.position.x - 1) >> 4, (mini(T.N - 1, rc.end.x + 1) >> 4) + 1):
			var t := tz << 9 | tx
			if not top.has(t):
				continue
			tiles[t] = true
			var r: PackedFloat32Array = top[t]
			var s: PackedFloat32Array = seen[t]
			for z in S:
				var j: int = (tz * S + z) * T.N + tx * S
				for x in S:
					var i := z << 4 | x
					var a := s[i]
					var b: float = T.hs[j + x]
					if absf(a - b) < .001:
						continue
					var wx := tx * S + x
					var wz := tz * S + z
					if absf(r[i] - a) < .002:   # solid from here down, or there was a roof: the roof moves
						r[i] = b
						b = _peak(wx, wz, b)
						T.hs[j + x] = b
					elif b < a:                 # the floor of an open hole goes deeper
						for y in range(floori(b) - 1, ceili(a) + 2):
							_put(wx, y, wz, minf(cv(wx, y, wz), b - y))
					else:                       # or fills up
						for y in range(floori(a) - 2, ceili(b) + 1):
							_put(wx, y, wz, maxf(cv(wx, y, wz), b - y))
						if b > r[i]:
							r[i] = b
					s[i] = b
			top[t] = r
			seen[t] = s
	_mark(tiles)


## rock grows back. q = 1: as if nothing had happened
func heal(rc: Rect2i, p: Vector3, rad: float, k: float) -> void:
	if top.is_empty():
		return
	var tiles := {}
	for tz in range(rc.position.y >> 4, (rc.end.y >> 4) + 1):
		for tx in range(rc.position.x >> 4, (rc.end.x >> 4) + 1):
			var t := tz << 9 | tx
			if not top.has(t):
				continue
			tiles[t] = true
			for by in range(B0, B1):
				var key := _key(tx, by, tz)
				if not bl.has(key):
					continue
				var v: PackedFloat32Array = bl[key]
				var v0 = base[t][1].get(key) if base.has(t) else null
				var i := 0
				for z in S:
					for x in S:
						var d := Vector2(tx * S + x - T.H - p.x, tz * S + z - T.H - p.z).length() / rad
						if d < 1.0:
							var q := k * minf(1.0, (1.0 - d) * 3.0)
							for y in S:
								v[i + y] = lerpf(v[i + y], FAR if v0 == null else v0[i + y], q)
						i += S
				bl[key] = v
			var r: PackedFloat32Array = top[t]
			var r0 = base[t][0] if base.has(t) else null
			for z in S:
				for x in S:
					var d := Vector2(tx * S + x - T.H - p.x, tz * S + z - T.H - p.z).length() / rad
					if d < 1.0:
						var j: int = (tz * S + z) * T.N + tx * S + x
						r[z << 4 | x] = lerpf(r[z << 4 | x], T.first(j) if r0 == null else r0[z << 4 | x], k * minf(1.0, (1.0 - d) * 3.0))
			top[t] = r
			_settle(t, Rect2i(tx * S, tz * S, S, S))
	_mark(tiles)


## forget everything about a 64 m piece of land, which has just been put back as it was
func forget(k: int) -> void:
	if top.is_empty():
		return
	var gone := {}
	for z in 4:
		for x in 4:
			var t := ((k / 128) * 4 + z) << 9 | ((k % 128) * 4 + x)
			if top.has(t):
				_drop(t)
				if base.has(t):
					_again(t)
				gone[t] = true
	if gone.is_empty():
		return
	_mark(gone)


func _drop(t: int) -> void:
	top.erase(t)
	seen.erase(t)
	bot.erase(t)
	for by in range(B0, B1):
		bl.erase(_key(t & 511, by, t >> 9))


func clear() -> void:
	for t in jobs:
		WorkerThreadPool.wait_for_task_completion(t)
	jobs.clear()
	done.clear()
	dirty.clear()
	bl.clear(); top.clear(); seen.clear(); bot.clear()
	for t in node:
		node[t].queue_free()
	node.clear()
	later.clear()
	mask.fill(Color.BLACK)
	mask_new = true
	for t in base:
		_again(t)
	_mark(base)


## a hole that belongs here, as it was
func _again(t: int) -> void:
	_own(t)
	top[t] = base[t][0].duplicate()
	for k in base[t][1]:
		bl[k] = base[t][1][k].duplicate()


## everything that is hollow now, small enough to keep
func whole() -> Dictionary:
	var d := {}
	for t in top:
		var b := {}
		for by in range(B0, B1):
			var k := _key(t & 511, by, t >> 9)
			if bl.has(k):
				var v: PackedFloat32Array = bl[k].duplicate()
				for i in 4096:
					v[i] = snappedf(v[i], .03125)
				b[k] = v
		d[t] = [top[t].duplicate(), b, seen[t].duplicate()]
	return d


## holes that were always there: the ways down
func lay(d: Dictionary) -> void:
	base = d
	for t in d:
		_again(t)
		seen[t] = d[t][2].duplicate()
		var x0: int = (t & 511) * S
		var z0: int = (t >> 9) * S
		for z in S:
			for x in S:
				var j: int = (z0 + z) * T.N + x0 + x
				if T.hs[j] - d[t][2][z << 4 | x] > .2:
					T.paint[j * 4 + 2] = 255
				T.hs[j] = d[t][2][z << 4 | x]
		T.hd[(t >> 11) * 128 + ((t & 511) >> 2)] = true
	_mark(d)


## the hollow parts of a 64 m tile, for a friend
func pack(k: int) -> Dictionary:
	var d := {}
	for z in 4:
		for x in 4:
			var t := ((k / 128) * 4 + z) << 9 | ((k % 128) * 4 + x)
			if top.has(t):
				var b := {}
				for by in range(B0, B1):
					var key := _key(t & 511, by, t >> 9)
					if bl.has(key):
						b[by] = bl[key]
				d[t] = [top[t], b]
	return d


func unpack(k: int, d) -> void:
	var tiles := {}
	for z in 4:
		for x in 4:
			var t := ((k / 128) * 4 + z) << 9 | ((k % 128) * 4 + x)
			var had := top.has(t)
			if had:
				_drop(t)
				tiles[t] = true
			var q = d.get(t) if d is Dictionary else null
			if q is Array and q.size() == 2 and q[0] is PackedFloat32Array and q[0].size() == 256 and q[1] is Dictionary:
				_own(t)
				top[t] = q[0]
				for by in q[1]:
					if by is int and by >= B0 and by < B1 and q[1][by] is PackedFloat32Array and q[1][by].size() == 4096:
						bl[_key(t & 511, by, t >> 9)] = q[1][by]
				tiles[t] = true
	_mark(tiles)


# ------------------------------------------------------------ the mesh
func _mark(tiles: Dictionary) -> void:
	for t in tiles:
		for z in range(-1, 2):
			for x in range(-1, 2):
				var q: int = t + z * 512 + x
				if top.has(q) or node.has(q):
					if here(q):
						dirty[q] = true
					else:
						later[q] = true


func busy() -> bool:
	return dirty.size() > 0 or jobs.size() > 0


func _process(_dt: float) -> void:
	if jobs.size() > 0:
		lock.lock()
		var got := done
		done = []
		lock.unlock()
		for g in got:
			_show(g[0], g[1][0])
			if top.has(g[0]):
				bot[g[0]] = g[1][1]
				T.hd[(g[0] >> 11) * 128 + ((g[0] & 511) >> 2)] = true
		for id in jobs.keys():
			if WorkerThreadPool.is_task_completed(id):
				WorkerThreadPool.wait_for_task_completion(id)
				jobs.erase(id)
	if dirty.size() > 0:
		var at: Vector3 = G.player.global_position if G.player else Vector3.ZERO
		var l := dirty.keys()
		if l.size() > 6:
			l.sort_custom(func(a, b): return _far(a, at) < _far(b, at))
		for t in l:
			if jobs.size() >= 6:
				break
			if jobs.values().has(t):   # the old picture first, then the new one
				continue
			dirty.erase(t)
			if not top.has(t):
				_show(t, [])
				continue
			var inp := _gather(t)
			var id := WorkerThreadPool.add_task(func() -> void:
				var r := _mesh(inp)
				lock.lock()
				done.append([t, r])
				lock.unlock(), false)
			jobs[id] = t
	if mask_new:
		mask_new = false
		near.clear()
		for t in node:
			if not node[t].visible:
				continue
			for z in [-1, 16]:
				for x in [-1, 16]:
					var a: int = clampi((t >> 9) * S + z, 0, T.NZ - 1) / 64
					var b: int = clampi((t & 511) * S + x, 0, T.N - 1) / 64
					for l in 8:
						near[l << 20 | a >> l << 10 | b >> l] = true
		T.seen_from = Vector3(1e9, 0, 0)
		mtex.update(mask)


## the card has another part of the land now. What is outside it looks closed, and nobody is near enough to tell
func moved() -> void:
	for t in later.keys():
		if here(t):
			dirty[t] = true
			later.erase(t)
	mask.fill(Color.BLACK)
	for t in node:
		var on := here(t)
		node[t].visible = on
		if on:
			mask.set_pixel(t & 127, (t >> 9) & 127, Color.WHITE)
	mask_new = true


func here(t: int) -> bool:
	return T.has_tile((t >> 11) * 128 + ((t & 511) >> 2))


func close_by(l: int, x: int, z: int) -> bool:
	return near.has(l << 20 | z << 10 | x)


func _far(t: int, p: Vector3) -> float:
	return Vector2((t & 511) * S + 8 - T.H - p.x, (t >> 9) * S + 8 - T.H - p.z).length_squared()


func _show(t: int, a: Array) -> void:
	var m = node.get(t)
	if a.is_empty() or not top.has(t):
		if m != null:
			m.queue_free()
			node.erase(t)
		if here(t):
			mask.set_pixel(t & 127, (t >> 9) & 127, Color.BLACK)
		mask_new = true
		return
	if m == null:
		m = MeshInstance3D.new()
		m.material_override = mat
		m.position = Vector3((t & 511) * S - T.H, 0, (t >> 9) * S - T.H)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(m)
		if look.has(t):
			m.set_instance_shader_parameter("den", look[t])
		node[t] = m
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = am
	m.visible = here(t)
	if m.visible:
		mask.set_pixel(t & 127, (t >> 9) & 127, Color.WHITE)
	mask_new = true


## everything a thread needs, so that it never looks at something that is being changed
func _gather(t: int) -> Array:
	var tx := t & 511
	var tz := t >> 9
	var tops := PackedFloat32Array()
	tops.resize(361)
	var lo := 1e9
	var hi := -1e9
	for z in 19:
		for x in 19:
			var y := rock(clampi(tx * S + x - 1, 0, T.N - 1), clampi(tz * S + z - 1, 0, T.NZ - 1))
			tops[z * 19 + x] = y
			lo = minf(lo, y)
			hi = maxf(hi, y)
	var bs := {}
	for by in range(B0, B1):
		for z in range(-1, 2):
			for x in range(-1, 2):
				var b = bl.get(_key(tx + x, by, tz + z)) if tx + x >= 0 and tz + z >= 0 else null
				if b != null:
					bs[(by - B0) * 9 + (z + 1) * 3 + x + 1] = b
					lo = minf(lo, by * 16.0)
	return [tops, bs, maxi(floori(lo) - 2, B0 * 16), ceili(hi) + 3]


static func _mesh(inp: Array) -> Array:
	var tops: PackedFloat32Array = inp[0]
	var bs: Dictionary = inp[1]
	var y0: int = inp[2]
	var ny: int = inp[3] - y0 + 1
	var d := PackedFloat32Array()      # rock below zero, air above
	d.resize(361 * ny)
	var cut := PackedByteArray()       # was it a spell that ended the rock here?
	cut.resize(361 * ny)
	var words := (ny - 1) / 60 + 1
	var bits := PackedInt64Array()
	bits.resize(361 * words)
	for z in 19:
		var gz := z + 15
		for x in 19:
			var gx := x + 15
			var c := z * 19 + x
			var o := c * ny
			var h := tops[c]
			var col := ((gz & 15) << 8) | ((gx & 15) << 4)
			var bk := (gz >> 4) * 3 + (gx >> 4)
			var by := -999
			var b = null
			for y in ny:
				var wy := y0 + y
				if wy >> 4 != by:
					by = wy >> 4
					b = bs.get((by - B0) * 9 + bk)
				var v := wy - h
				if b != null:
					var q: float = -b[col | (wy & 15)]
					if q > v:
						v = q
						cut[o + y] = 1
				d[o + y] = v
				if v < 0:
					bits[c * words + y / 60] |= 1 << (y % 60)
					if y % 60 == 0 and y > 0:
						bits[c * words + y / 60 - 1] |= 1 << 60
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var ids := {}
	var step := [19 * ny, 1, 361]      # placeholders, see below
	step = [ny, 1, 19 * ny]            # x, y, z
	for z in range(1, 17):
		for x in range(1, 17):
			var c := z * 19 + x
			for w in words:
				var m0 := bits[c * words + w]
				var m1 := bits[(c + 1) * words + w]
				var m2 := bits[(c + 19) * words + w]
				var m3 := bits[(c + 20) * words + w]
				var al := m0 & m1 & m2 & m3
				var an := m0 | m1 | m2 | m3
				var act := ~((al & (al >> 1)) | (~an & ~(an >> 1))) & ((1 << 60) - 1)
				var y := w * 60 - 1
				while act != 0:
					y += 1
					if act & 511 == 0:
						act >>= 8
						y += 7
						continue
					var on := act & 1
					act >>= 1
					if on == 0 or y >= ny - 1:
						continue
					var i := c * ny + y
					var cfg := 0
					for k in 8:
						if d[i + (k & 1) * step[0] + (k >> 1 & 1) + (k >> 2) * step[2]] < 0:
							cfg |= 1 << k
					for e in table[cfg]:
						var ax: int = e >> 3
						var p0: int = i + (e & 1) * step[0] + (e >> 1 & 1) + (e >> 2 & 1) * step[2]
						var key := p0 * 3 + ax
						var id: int = ids.get(key, -1)
						if id < 0:
							var p1: int = p0 + step[ax]
							var u := d[p0] / (d[p0] - d[p1])
							var pos := Vector3(x - 1 + (e & 1), y0 + y + (e >> 1 & 1), z - 1 + (e >> 2 & 1))
							pos[ax] += u
							var n := _grad(d, p0, ny).lerp(_grad(d, p1, ny), u)
							id = verts.size()
							ids[key] = id
							verts.append(pos)
							norms.append(n.normalized() if n.length_squared() > .000001 else Vector3.UP)
							cols.append(Color(lerpf(cut[p0], cut[p1], u), 0, 0))
						idx.append(id)
	var low := PackedFloat32Array()
	low.resize(256)
	for z in 16:
		for x in 16:
			var o := ((z + 1) * 19 + x + 1) * ny
			var y := 1
			while y < ny - 1 and d[o + y] < 0:
				y += 1
			low[z << 4 | x] = y0 + y - d[o + y] / maxf(d[o + y] - d[o + y - 1], .0001)
	if idx.is_empty():
		return [[], low]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_INDEX] = idx
	return [a, low]


static func _grad(d: PackedFloat32Array, i: int, ny: int) -> Vector3:
	var y := i % ny
	return Vector3(clampf(d[i + ny], -3, 3) - clampf(d[i - ny], -3, 3), clampf(d[mini(i + 1, i - y + ny - 1)], -3, 3) - clampf(d[maxi(i - 1, i - y)], -3, 3), clampf(d[i + 19 * ny], -3, 3) - clampf(d[i - 19 * ny], -3, 3))


## which edges of a cube the surface crosses, for each of the 256 ways its corners can be rock or air.
## corner = x + 2y + 4z; edge = axis * 8 + its lower corner
static func _make_table() -> void:
	var faces := [[0, 4, 6, 2], [1, 3, 7, 5], [0, 1, 5, 4], [2, 6, 7, 3], [0, 2, 3, 1], [4, 5, 7, 6]]
	for cfg in 256:
		var next := {}
		for f in faces:
			for k in 4:
				var a: int = f[k]
				var b: int = f[(k + 1) % 4]
				if cfg >> a & 1 == 1 or cfg >> b & 1 == 0:
					continue
				var j := (k + 1) % 4   # rock starts at b: walk on until it stops
				while cfg >> int(f[(j + 1) % 4]) & 1 == 1:
					j = (j + 1) % 4
				next[_edge(a, b)] = _edge(f[j], f[(j + 1) % 4])
		var out := PackedInt32Array()
		while next.size() > 0:
			var s: int = next.keys()[0]
			var loop := [s]
			var e: int = next[s]
			next.erase(s)
			while e != s:
				loop.append(e)
				var q: int = next[e]
				next.erase(e)
				e = q
			for k in range(1, loop.size() - 1):
				out.append_array([loop[0], loop[k + 1], loop[k]])
		table.append(out)


static func _edge(a: int, b: int) -> int:
	return {1: 0, 2: 1, 4: 2}[a ^ b] * 8 + mini(a, b)
