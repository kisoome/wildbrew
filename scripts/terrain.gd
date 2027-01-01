extends Node3D
## 8 km of land and sea, grown offline by tools/land.py. Spells dig, raise, burn, freeze and heal it.
## Every computer keeps all of it. The graphics card holds the 2 km around you, metre by metre, in a picture that wraps round:
## walk east, and the column that falls off the western edge is painted over with what comes up in the east.
## Everything further off it knows at one point every four metres.
const N := 8192
const NZ := 12288         # southwards it goes on for half as far again: that is where Wardholm lies
const H := 4096.0
const TL := 64
const TN := 128           # tiles across
const TZ := 192           # and down
const WT := 32            # tiles across the part the card has
const WN := 2048
const TOP := 440.0
var hs := PackedFloat32Array()
var was := {}             # tiles somebody has touched: how high they stood before that
var was_p := {}           # and what was painted on them
var made_ := false        # from here on changes count as changes
var paint := PackedByteArray()  # scorch, frost, dirt, blight
var bmap := PackedByteArray()
var cm := PackedByteArray()
var lv := PackedFloat32Array()  # how high the water stands in lakes and streams, every four metres
var ways := []
var info := {}
var names := []
var spots := {}
var nz: Array[FastNoiseLite] = []
var meshes := []
var spans := []           # lowest and highest of every square, and of every four of those, and so on
var nodes := {}
var spare := []
var seen_from := Vector3(1e9, 0, 0)
var rd: RenderingDevice
var htex: RID
var ptex: RID
var mtex: RID             # the land as it was made
var ftex: RID
var hst: RID
var pst: RID
var fst: RID
var wx := 48              # the first tile the card has
var wz := 48
var comes := []           # tiles on their way there
var side := Vector2i.ZERO # and from which side
var hd := {}
var pd := {}
var mod := {}            # tiles that differ from the untouched land
var stir := {}            # tiles touched lately, while a friend is here
var cold := {}
var lod_i := 0
var BIO := {}
var water = null         # everything that runs
var lava = null          # and everything that creeps
var caves = null         # everything that has a roof
var slabs = null         # mountain tops on their way down
# The moon is a square kilometre of this land as well, over a corner of the sea where there is nothing else, 6 km up. It joins up
# with itself on every side. Whoever is not on it finds the sea there
const MX := 2048.0       # where that is: from here
const MZ := -4096.0
const MZ1 := -3072.0     # (and to here)
const MN := 1024
const MI := 6144         # and its first column in hs
const UP := 6000.0       # its ground
var aloft := false       # you are standing on it
var up_op := false       # what is being changed right now is up there
var ltex: RID
var lptex: RID
var face := PackedByteArray()   # what it looks like from down here, a point every four metres
var face0 := PackedByteArray()
var luna_c := PackedByteArray() # how pale it is
var face_img: ImageTexture
var face_new := {}
var mat: ShaderMaterial


func _gz(n: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://data/%s.gz" % n).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)


## numbers that travelled as a picture
func _floats(n: String) -> PackedFloat32Array:
	var im := Image.new()
	im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/%s.tile" % n))
	return im.get_data().to_float32_array()


func setup() -> void:
	for i in 5:
		var n := FastNoiseLite.new()
		n.seed = 77 + i * 13
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = [3, 4, 4, 2, 3][i]
		n.frequency = [.011, .021, .006, .05, .03][i]
		nz.append(n)
	info = JSON.parse_string(FileAccess.get_file_as_string("res://data/land.json"))
	names = info.biomes
	for b in info.centres:
		BIO[b] = Vector2(info.centres[b][0], info.centres[b][1])
	var parts := []
	parts.resize(12)
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: parts[i] = _floats("land_%d" % i), 12, 4, true)
	bmap = _gz("biome")
	cm = _gz("cmap4")
	lv = _floats("level")
	WorkerThreadPool.wait_for_group_task_completion(job)
	var m := _floats("luna")
	for z in MN:
		hs.append_array(parts[0].slice(z * N, z * N + MI))
		hs.append_array(m.slice(z * MN, z * MN + MN))
		hs.append_array(parts[0].slice(z * N + MI + MN, (z + 1) * N))
	parts[0] = null
	for i in range(1, 12):
		hs.append_array(parts[i])
		parts[i] = null
	paint.resize(N * NZ * 4)
	for b in names:
		spots[b] = PackedInt32Array()
	for z in range(3, 1021, 3):
		for x in range(3, 1021, 3):
			if hs[z * 8 * N + x * 8] > .9 and hs[z * 8 * N + x * 8] < 5000.0:
				spots[names[bmap[z * 1024 + x]]].append(z * 1024 + x)
	_spans()
	rd = RenderingServer.get_rendering_device()
	var far := _floats("far")
	if rd:
		var none := PackedByteArray()
		htex = _tex(WN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, none, "hmap")
		ptex = _tex(WN, RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, none, "pmap")
		mtex = _tex(WN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, none, "")
		ftex = _tex(WN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, far.to_byte_array(), "hfar", 3072)
		hst = _tex(TL, RenderingDevice.DATA_FORMAT_R32_SFLOAT, none, "")
		pst = _tex(TL, RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, none, "")
		fst = _tex(TL / 4, RenderingDevice.DATA_FORMAT_R32_SFLOAT, none, "")
		ltex = _tex(MN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, m.to_byte_array(), "luna")
		none.resize(MN * MN * 4)
		lptex = _tex(MN, RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, none, "luna_p")
	luna_c = _gz("luna_c")
	face0 = _gz("luna_f")
	face = face0.duplicate()
	face_img = ImageTexture.create_from_image(_face_img())
	for q in ["cmap", "kmap"]:
		RenderingServer.global_shader_parameter_set(q, load("res://data/%s.png" % q))
	var ri := Image.create_from_data(1024, 1024, false, Image.FORMAT_RGBA8, _gz("rock"))
	ri.generate_mipmaps()
	RenderingServer.global_shader_parameter_set("rock_tex", ImageTexture.create_from_image(ri))
	for q in info.paths + info.get("isle", {}).get("ways", []):
		for i in q.size() - 1:
			ways.append([Vector2(q[i][0], q[i][1]), Vector2(q[i + 1][0], q[i + 1][1])])
	_meshes()
	caves = load("res://scripts/caves.gd").new()
	add_child(caves)
	caves.setup(self)
	slabs = load("res://scripts/slabs.gd").new()
	add_child(slabs)
	slabs.setup(self)
	water = load("res://scripts/water.gd").new()
	add_child(water)
	water.setup(self)
	lava = load("res://scripts/water.gd").new()
	lava.hot = true
	lava.other = water
	water.other = lava
	add_child(lava)
	lava.setup(self)
	water.link()
	lava.link()


var keep := []
func _tex(size: int, fmt: int, data: PackedByteArray, global_name: String, tall := 0) -> RID:
	var f := RDTextureFormat.new()
	f.width = size
	f.height = tall if tall > 0 else size
	f.format = fmt
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var r := rd.texture_create(f, RDTextureView.new(), [data] if data.size() > 0 else [])
	if global_name != "":
		var t := Texture2DRD.new()
		t.texture_rd_rid = r
		keep.append(t)
		RenderingServer.global_shader_parameter_set(global_name, t)
	return r


func _exit_tree() -> void:
	if rd:
		for t in keep:
			t.texture_rd_rid = RID()
		for r in [htex, ptex, mtex, ftex, hst, pst, fst, ltex, lptex]:
			rd.free_rid(r)


## the land is as it should be. Whatever happens from now on can be undone
func begin(p: Vector3) -> void:
	made_ = true
	wx = clampi((int(p.x + H) >> 6) - WT / 2, 0, TN - WT)
	wz = clampi((int(p.z + H) >> 6) - WT / 2, 0, TZ - WT)
	mod.clear()
	water.relevel()
	refill()


# ------------------------------------------------------------ what the card has
func has_tile(k: int) -> bool:
	return k % TN >= wx and k % TN < wx + WT and k / TN >= wz and k / TN < wz + WT


## is this place on the card, metre by metre?
func near_enough(p: Vector3, r := 0.0) -> bool:
	return p.x + H - r > (wx + 1) * TL and p.x + H + r < (wx + WT - 1) * TL and p.z + H - r > (wz + 1) * TL and p.z + H + r < (wz + WT - 1) * TL


## the window comes along: a column or a row of tiles at a time, or all of it if you are suddenly somewhere else
func roam(p: Vector3) -> void:
	if rd == null or not made_:
		return
	var cx := clampi((int(p.x + H) >> 6) - WT / 2, 0, TN - WT)
	var cz := clampi((int(p.z + H) >> 6) - WT / 2, 0, TZ - WT)
	if maxi(absi(cx - wx), absi(cz - wz)) > 9:
		wx = cx
		wz = cz
		refill()
		return
	if comes.is_empty():
		if absi(cx - wx) > 1:
			side = Vector2i(signi(cx - wx), 0)
		elif absi(cz - wz) > 1:
			side = Vector2i(0, signi(cz - wz))
		else:
			return
		wx += side.x
		wz += side.y
		for i in WT:
			if side.x != 0:
				comes.append((wz + i) * TN + (wx + WT - 1 if side.x > 0 else wx))
			else:
				comes.append((wz + WT - 1 if side.y > 0 else wz) * TN + wx + i)
		_edge()      # nobody looks at that strip until it is all there
	var some := []
	for i in mini(6, comes.size()):
		var k: int = comes.pop_back()
		some.append(k)
		var b := _tile(hs, k) if not lunar(k) else _sea()
		_send(k, b.to_byte_array(), hst, htex)
		_send(k, (was[k] if was.has(k) and not lunar(k) else b).to_byte_array(), hst, mtex)
		_send(k, _tile4(k) if not lunar(k) else _none(), pst, ptex)
		water.ground(k, b)
		hd.erase(k)
		pd.erase(k)
	water.arrive(some)
	lava.arrive(some)
	if comes.is_empty():
		side = Vector2i.ZERO
		_edge()
		caves.moved()


func _edge() -> void:
	var a := Vector2(wx, wz) * TL
	var b := a + Vector2.ONE * WN
	if side.x > 0: b.x -= TL
	if side.x < 0: a.x += TL
	if side.y > 0: b.y -= TL
	if side.y < 0: a.y += TL
	RenderingServer.global_shader_parameter_set("win", Vector4(a.x - H + 1.5, a.y - H + 1.5, b.x - H - 2.5, b.y - H - 2.5))


## all of it at once
func refill() -> void:
	comes.clear()
	side = Vector2i.ZERO
	hd.clear(); pd.clear()
	if rd == null:
		return
	var a := PackedFloat32Array()
	var b := PackedByteArray()
	var x0 := wx * TL
	var s := x0 & (WN - 1)
	for r in WN:
		var o := (wz * TL + ((r - wz * TL) & (WN - 1))) * N + x0
		if s > 0:
			a.append_array(hs.slice(o + WN - s, o + WN))
			b.append_array(paint.slice((o + WN - s) * 4, (o + WN) * 4))
		a.append_array(hs.slice(o, o + WN - s))
		b.append_array(paint.slice(o * 4, (o + WN - s) * 4))
	var by := a.to_byte_array()
	rd.texture_update(htex, 0, by)
	rd.texture_update(mtex, 0, by)
	rd.texture_update(ptex, 0, b)
	for k in was:
		if has_tile(k):
			_send(k, was[k].to_byte_array(), hst, mtex)
	water.refill(by)
	lava.refill(by)
	for z in range(wz, 16):
		for x in range(maxi(wx, 96), mini(wx + WT, 112)):      # from here there is only the sea
			var sb := _sea()
			for t in [htex, mtex]:
				_send(z * TN + x, sb.to_byte_array(), hst, t)
			_send(z * TN + x, _none(), pst, ptex)
			water.ground(z * TN + x, sb)
	_edge()
	caves.moved()


func lunar(k: int) -> bool:
	return k < 16 * TN and k % TN >= 96 and k % TN < 112


func on_moon(x: float, z: float) -> bool:
	return z < MZ1 and x >= MX and x < MX + MN


func _sea() -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(TL * TL)
	b.fill(-16.0)
	return b


func _none() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(TL * TL * 4)
	return b


func _face_img() -> Image:
	var im := Image.create_from_data(256, 256, false, Image.FORMAT_L8, face)
	im.generate_mipmaps()
	return im


## one square of the moon as it looks from down here. The same sums as in tools/luna.py
func _face(k: int) -> void:
	var o := (k / TN) * TL * N + (k % TN) * TL
	var tx := (k % TN) * TL - MI
	var tz := (k / TN) * TL
	for z in 16:
		for x in 16:
			var a := tx + x * 4 + 2
			var b := tz + z * 4 + 2
			var at_ := func(u: int, v: int) -> float: return hs[(v & (MN - 1)) * N + MI + (u & (MN - 1))]
			var sx: float = (at_.call(a + 3, b) - at_.call(a - 3, b)) / 6.0
			var sz: float = (at_.call(a, b + 3) - at_.call(a, b - 3)) / 6.0
			var lit := smoothstep(-.02, .30, (-sx * .594 + .670 - sz * .443) / sqrt(sx * sx + sz * sz + 1.0) - .30)
			var i := (b * N + MI + a) * 4
			var dug := 0.0
			var burnt := 0.0
			for q in [0, 1, -1, N, -N]:
				var j := clampi(i + q * 4, 0, paint.size() - 4)
				dug += paint[j + 2] / 1275.0
				burnt += paint[j] / 1275.0
			var t: float = lerpf(luna_c[b * MN + a] / 255.0, .16, smoothstep(.15, .7, dug)) * (1.0 - .75 * smoothstep(.2, .7, burnt))
			face[(tz / 4 + z) * 256 + tx / 4 + x] = clampi(int(t * (.34 + .66 * lit) * 255.0), 0, 255)


func _tile(from: PackedFloat32Array, k: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	for z in TL:
		var o := ((k / TN) * TL + z) * N + (k % TN) * TL
		b.append_array(from.slice(o, o + TL))
	return b


func _tile4(k: int) -> PackedByteArray:
	var b := PackedByteArray()
	for z in TL:
		var o := (((k / TN) * TL + z) * N + (k % TN) * TL) * 4
		b.append_array(paint.slice(o, o + TL * 4))
	return b


## before anything is changed: this is how it was
func hold(rc: Rect2i) -> void:
	if not made_:
		return
	for z in range(maxi(rc.position.y - 1, 0) / TL, mini(rc.end.y + 1, NZ - 1) / TL + 1):
		for x in range(maxi(rc.position.x - 1, 0) / TL, mini(rc.end.x + 1, N - 1) / TL + 1):
			hold_tile(z * TN + x)


func hold_tile(k: int) -> void:
	if made_ and not was.has(k):
		was[k] = _tile(hs, k)
		was_p[k] = _tile4(k)


## how high it was in the beginning, for a place in hs
func first(i: int) -> float:
	var x := i & (N - 1)
	var z := i >> 13
	var a = was.get((z >> 6) * TN + (x >> 6))
	return hs[i] if a == null else a[(z & 63) << 6 | (x & 63)]


func biome_at(x: float, z: float) -> String:
	if aloft and z < -2650.0 and x > 1628.0 and x < 3492.0:
		return "peaks"
	return names[bmap[clampi(int((z + H) / 8.0), 0, 1535) * 1024 + clampi(int((x + H) / 8.0), 0, 1023)]]


# ------------------------------------------------------------ rendering
func _spans() -> void:
	var b := _gz("span")
	var a := []
	for i in TN * TZ:
		a.append(Vector2(b.decode_s16(i * 4) / 64.0, b.decode_s16(i * 4 + 2) / 64.0))
	spans = [a]
	var n := TN
	var rows := TZ
	while n > 1:
		n /= 2
		var had := rows
		rows = (rows + 1) / 2
		var q := []
		for z in rows:
			for x in n:
				var o := z * 2 * n * 2 + x * 2
				var v := Vector2(1e9, -1e9)
				for c in [a[o], a[o + 1], a[o + n * 2], a[o + n * 2 + 1]] if z * 2 + 1 < had else [a[o], a[o + 1]]:
					v = Vector2(minf(v.x, c.x), maxf(v.y, c.y))
				q.append(v)
		spans.append(q)
		a = q


func _room(v: Vector2, s: float) -> AABB:
	return AABB(Vector3(0, v.x - 34, 0), Vector3(s, v.y - v.x + 84, s))


## somebody dug or piled something up: the square reaches further now, and the card has to know or it leaves it out.
## (It only ever grows. Too large a box costs nothing, too small a one is a hole one can see the sky through)
func _reach(k: int, b: PackedFloat32Array) -> void:
	var v: Vector2 = spans[0][k]
	var w := v
	for z in range(0, TL, 4):
		for x in range(0, TL, 4):
			var y := b[z * TL + x]
			if y < w.x: w.x = y
			elif y > w.y: w.y = y
	if w == v:
		return
	w = Vector2(minf(v.x, w.x - 2.0) if w.x < v.x else v.x, maxf(v.y, w.y + 2.0) if w.y > v.y else v.y)
	for l in spans.size():
		var x := (k % TN) >> l
		var z := (k / TN) >> l
		var i := z * (TN >> l) + x
		var o: Vector2 = spans[l][i]
		var n := Vector2(minf(o.x, w.x), maxf(o.y, w.y))
		if n == o:
			break
		spans[l][i] = n
		var m: MeshInstance3D = nodes.get(l << 20 | z << 10 | x)
		if m:
			m.custom_aabb = _room(n, 64 << l)


func _meshes() -> void:
	mat = G.shader_mat("terrain")
	meshes.append(_plane(64, 1))
	for l in 7:
		meshes.append(_plane(64 << l, 2 << l))


const LAP := .06         # the hem of a tile reaches a little way under the next one, so that nothing shows through between them
func _plane(size: int, step: int) -> ArrayMesh:
	var c := size / step
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for z in range(-1, c + 2):
		for x in range(-1, c + 2):
			var sk := x < 0 or z < 0 or x > c or z > c
			v.append(Vector3(clampi(x, 0, c) * step, -1.6 * step if sk else 0.0, clampi(z, 0, c) * step) + (Vector3((-LAP if x < 0 else LAP if x > c else 0.0), 0, (-LAP if z < 0 else LAP if z > c else 0.0)) * step))
	var w := c + 3
	for z in w - 1:
		for x in w - 1:
			var i := z * w + x
			ix.append_array([i, i + 1, i + w, i + 1, i + w + 1, i + w])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Squares that are twice as large, and half as fine, every time the distance doubles
const SPLIT := [46.0, 120.0, 260.0, 560.0, 1250.0, 2700.0, 1e9, 1e9]      # nearer than this and a square is cut in four. (The smallest only gets finer)
var eye := Vector3.ZERO
var want := {}
func lod(cam: Vector3) -> void:
	if cam.distance_squared_to(seen_from) < 25.0:
		return
	seen_from = cam
	eye = cam
	want.clear()
	_cut(7, 0, 0)
	_cut(7, 0, 1)
	for k in nodes.keys():
		if not want.has(k):
			nodes[k].visible = false
			spare.append(nodes[k])
			nodes.erase(k)
	for k in want:
		var m: MeshInstance3D = nodes.get(k)
		var l: int = k >> 20
		if m == null:
			if spare.is_empty():
				m = MeshInstance3D.new()
				m.material_override = mat
				add_child(m)
			else:
				m = spare.pop_back()
				m.visible = true
			nodes[k] = m
			var s := 64 << l
			var v: Vector2 = want[k]
			m.position = Vector3((k & 1023) * s - H, 0, (k >> 10 & 1023) * s - H)
			m.custom_aabb = _room(v, s)
			m.mesh = null
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var q: Mesh = meshes[l + 1]
		if l == 0 and fine.has(k):
			q = meshes[0]
		if m.mesh != q:
			m.mesh = q


var fine := {}
func _cut(l: int, x: int, z: int) -> void:
	var s := 64 << l
	if z * s >= NZ:
		return
	var v: Vector2 = spans[l][z * (TN >> l) + x]
	var x0 := x * s - H
	var z0 := z * s - H
	var d := maxf(maxf(maxf(x0 - eye.x, eye.x - x0 - s), maxf(z0 - eye.z, eye.z - z0 - s)), maxf(eye.y - v.y - 20.0, 0.0) * .8)
	if v.y < -4.0 and d > (40.0 if not G.fx.sea.in_ else 190.0):      # nothing but the bottom of the sea, which only divers ever see
		return
	if caves.near.size() > 0 and d > 0 and caves.close_by(l, x, z):      # the seam between flat ground and hollow rock only fits at full detail
		d = 1.0
	if l == 0:
		want[z << 10 | x] = v
		if d < SPLIT[0]:
			fine[z << 10 | x] = true
		else:
			fine.erase(z << 10 | x)
		return
	if d < SPLIT[l]:
		for q in 4:
			_cut(l - 1, x * 2 + (q & 1), z * 2 + (q >> 1))
		return
	want[l << 20 | z << 10 | x] = v


func _touch(rc: Rect2i, height: bool, pnt: bool) -> void:
	if height:
		caves.follow(rc)
		if G.world and G.world.halves:
			G.world.stirred(rc)
	for z in range(maxi(rc.position.y, 0) / TL, mini(rc.end.y + 1, NZ - 1) / TL + 1):
		for x in range(maxi(rc.position.x, 0) / TL, mini(rc.end.x + 1, N - 1) / TL + 1):
			var k := z * TN + x
			mod[k] = true
			if G.net.live:
				stir[k] = true
			if height: hd[k] = true
			if pnt: pd[k] = true


func restore() -> void:
	epoch_ += 1
	var up := []
	for k in was:
		_put_back(k)
		if lunar(k):
			up.append(k)
		else:
			_far_tile(k, was[k])
	was.clear(); was_p.clear()
	cold.clear(); mod.clear()
	slabs.clear()
	caves.clear()
	water.reset()
	lava.reset()
	refill()
	for k in up:
		hd[k] = true
		pd[k] = true


func _put_back(k: int) -> void:
	var a: PackedFloat32Array = was[k]
	var b: PackedByteArray = was_p[k]
	var j := 0
	for z in TL:
		var i := ((k / TN) * TL + z) * N + (k % TN) * TL
		for x in TL:
			hs[i] = a[j]
			paint.encode_u32(i * 4, b.decode_u32(j * 4))
			i += 1
			j += 1


func _send(k: int, buf: PackedByteArray, st: RID, tex: RID) -> void:
	rd.texture_update(st, 0, buf)
	rd.texture_copy(st, tex, Vector3.ZERO, Vector3((k % TN % WT) * TL, (k / TN % WT) * TL, 0), Vector3(TL, TL, 1), 0, 0, 0, 0)


## the same place as it is seen from far away
func _far_tile(k: int, b: PackedFloat32Array) -> void:
	if rd == null:
		return
	var a := PackedFloat32Array()
	for z in range(0, TL, 4):
		for x in range(0, TL, 4):
			a.append(b[z * TL + x])
	rd.texture_update(fst, 0, a.to_byte_array())
	rd.texture_copy(fst, ftex, Vector3.ZERO, Vector3((k % TN) * TL / 4, (k / TN) * TL / 4, 0), Vector3(TL / 4, TL / 4, 1), 0, 0, 0, 0)


func _process(_dt: float) -> void:
	if cold.size() > 0:  # frost thaws, one tile per frame
		var k: int = cold.keys()[lod_i % cold.size()]
		lod_i += 1
		var amt := int((G.now - float(cold[k])) * 5.0)
		if amt > 2:
			cold[k] = G.now
			var left := false
			for z in TL:
				var o := (((k / TN) * TL + z) * N + (k % TN) * TL) * 4 + 1
				for x in TL:
					var f := paint[o]
					if f > 0:
						paint[o] = maxi(0, f - amt)
						left = true
					o += 4
			pd[k] = true
			if not left:
				cold.erase(k)
	if rd == null:
		hd.clear(); pd.clear()
		return
	var budget := 36
	if face_new.size() > 0:      # and it shows from down here, a few squares at a time
		for k in face_new.keys().slice(0, 3):
			_face(k)
			face_new.erase(k)
		face_img.update(_face_img())
	for k in hd.keys():
		var b := _tile(hs, k)
		_reach(k, b)
		if lunar(k):
			rd.texture_update(hst, 0, b.to_byte_array())
			rd.texture_copy(hst, ltex, Vector3.ZERO, Vector3((k % TN - 96) * TL, (k / TN) * TL, 0), Vector3(TL, TL, 1), 0, 0, 0, 0)
			face_new[k] = true
			hd.erase(k)
			continue
		if has_tile(k):
			_send(k, b.to_byte_array(), hst, htex)
			water.ground(k, b)
		_far_tile(k, b)
		hd.erase(k)
		budget -= 1
		if budget <= 0: return
	for k in pd.keys():
		if lunar(k):
			rd.texture_update(pst, 0, _tile4(k))
			rd.texture_copy(pst, lptex, Vector3.ZERO, Vector3((k % TN - 96) * TL, (k / TN) * TL, 0), Vector3(TL, TL, 1), 0, 0, 0, 0)
			face_new[k] = true
		elif has_tile(k):
			_send(k, _tile4(k), pst, ptex)
			budget -= 1
		pd.erase(k)
		if budget <= 0: return

# ------------------------------------------------------------ queries
func h(x: float, z: float) -> float:
	if z < -2650.0 and x > 1628.0 and x < 3492.0:
		if aloft:
			return _h_up(x, z)
		elif on_moon(x, z):
			return -16.0
	var fx := clampf(x + H, 0.0, N - 1.001)
	var fz := clampf(z + H, 0.0, NZ - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix; fz -= iz
	var i := iz * N + ix
	return lerpf(lerpf(hs[i], hs[i + 1], fx), lerpf(hs[i + N], hs[i + N + 1], fx), fz)


func _h_up(x: float, z: float) -> float:
	var fx := fposmod(x - MX, MN)
	var fz := fposmod(z - MZ, MN)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix; fz -= iz
	var a := (iz & (MN - 1)) * N + MI
	var b := ((iz + 1) & (MN - 1)) * N + MI
	var i := ix & (MN - 1)
	var j := (ix + 1) & (MN - 1)
	return lerpf(lerpf(hs[a + i], hs[a + j], fx), lerpf(hs[b + i], hs[b + j], fx), fz)


## which point of the land is nearest: on the moon you can walk round and round
func _ix(x: float, z: float) -> int:
	if aloft and z < -2650.0 and x > 1628.0 and x < 3492.0:
		return (roundi(z - MZ) & (MN - 1)) * N + MI + (roundi(x - MX) & (MN - 1))
	return clampi(roundi(z + H), 0, NZ - 1) * N + clampi(roundi(x + H), 0, N - 1)


func frost(x: float, z: float) -> float:
	return paint[_ix(x, z) * 4 + 1] / 255.0


func scorch(x: float, z: float) -> float:
	return paint[_ix(x, z) * 4] / 255.0


## does snow lie there, so that some of it lies on roofs too?
func snowy(x: float, z: float) -> bool:
	var o := (clampi(int((z + H) * .25), 0, 3071) * 2048 + clampi(int((x + H) * .25), 0, 2047)) * 4
	return mini(cm[o], mini(cm[o + 1], cm[o + 2])) > 148


## how grassy the ground is, 0 to 1
func grass(x: float, z: float) -> float:
	return cm[(clampi(int((z + H) * .25), 0, 3071) * 2048 + clampi(int((x + H) * .25), 0, 2047)) * 4 + 3] / 255.0


func dist_path(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var d := 1e9
	if way_by.is_empty():      # by squares of 128 m. Further off than that, nobody asks
		for w in ways:
			for i in int(w[0].distance_to(w[1]) / 60.0) + 2:
				var m: Vector2 = w[0].lerp(w[1], i / (int(w[0].distance_to(w[1]) / 60.0) + 1.0))
				var c := Vector2i(floori(m.x / 128.0), floori(m.y / 128.0))
				if not way_by.has(c):
					way_by[c] = {}
				way_by[c][w] = true
	var o := Vector2i(floori(p.x / 128.0), floori(p.z / 128.0))
	for z in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			for w in way_by.get(o + Vector2i(x, z), {}):
				d = minf(d, Geometry2D.get_closest_point_to_segment(q, w[0], w[1]).distance_to(q))
	return d


var way_by := {}


func blight(x: float, z: float) -> float:
	return paint[_ix(x, z) * 4 + 3] / 255.0


## the ground for someone at height y, who may well have a roof over their head
func under(x: float, z: float, y: float) -> float:
	if y > 5000.0 and y < 1e8:      # a friend's animal up there, while you are down here
		return _h_up(x, z)
	return caves.under(x, z, y) if caves.top.size() > 0 and caves.hollow(x, z) else h(x, z)


## how far p is out in the open. Below zero: inside the ground
func open(p: Vector3) -> float:
	return caves.dens(p) if caves.top.size() > 0 and caves.hollow(p.x, p.z) else p.y - h(p.x, p.z)


## is there rock overhead?
func roofed(p: Vector3) -> bool:
	return caves.top.size() > 0 and caves.hollow(p.x, p.z) and h(p.x, p.z) > p.y + 2.5


## in a hollow, however thin the rock above it
func covered(p: Vector3) -> bool:
	return caves.top.size() > 0 and caves.hollow(p.x, p.z) and h(p.x, p.z) > p.y + .2 and caves.dens(p) > .05


## how far one can go from p before a wall is nearer than `room`
func clear_way(p: Vector3, dir: Vector3, dist: float, room := .35) -> float:
	var s := 0.0
	var ok := 0.0
	while s < dist:
		var d := open(p + dir * s)
		if d < room:
			for i in 5:
				var m := (ok + s) * .5
				if open(p + dir * m) < room: s = m
				else: ok = m
			return ok
		ok = s
		s += clampf(d * .5, .10, .8)
	return dist


## a step from a to b at that height, stopped by any wall too tall to step on
func stop(a: Vector3, b: Vector3, step := 1.3) -> Vector3:
	if under(b.x, b.z, b.y) - b.y < step:
		return b
	if under(a.x, a.z, a.y) - a.y >= step:   # already in it: let them out
		return b
	if under(b.x, a.z, b.y) - b.y < step:
		return Vector3(b.x, b.y, a.z)
	if under(a.x, b.z, b.y) - b.y < step:
		return Vector3(a.x, b.y, b.z)
	return Vector3(a.x, b.y, a.z)


## walkable height: frozen water counts as ground
func walk(x: float, z: float, at_y := 1e9) -> float:
	var y := h(x, z) if at_y > 1e8 else under(x, z, at_y)
	if slabs.live.size() > 0:
		y = maxf(y, slabs.top_at(x, z, at_y))
	if frost(x, z) > .3:
		var w := pond(x, z, at_y)
		if w > y - .05 and (at_y > 1e8 or w < at_y + 1.6):
			return w + .08
	return y


## how high the water stands, or -99. Water in a tunnel ends below the rock above it (flow.glsl sees to that)
func pond(x: float, z: float, _y := 1e9) -> float:
	return water.level(x, z)


func _here(p: Vector3) -> float:   # under a roof if that is where p is
	return caves.under(p.x, p.z, p.y) if caves.top.size() > 0 and caves.hollow(p.x, p.z) and caves.dens(p + Vector3(0, .7, 0)) > 0 else h(p.x, p.z)


## how far the ground here is from where it was in the beginning
func dug_at(p: Vector3) -> float:
	var i := _ix(p.x, p.z)
	return absf(hs[i] - first(i))


func at(p: Vector3) -> Vector3:
	return Vector3(p.x, _here(p), p.z)


func surf(p: Vector3) -> Vector3:
	var y := maxf(_here(p), maxf(pond(p.x, p.z, p.y), lava.level(p.x, p.z)))
	if p.y > y + .8:      # up on a tower, a roof or a whale: that is the ground, then
		y = maxf(y, built(p, 1.3, minf(p.y - y, 500.0)))
	return Vector3(p.x, y, p.z)


var deck_v := Vector3.ZERO      # and where the floor that was asked for last is going
var deck_on := false            # and whether it is one that can go anywhere
## the nearest floor under p that is not land: something built, or something that flies. DRY_ if there is none
func built(p: Vector3, up := 1.3, down := 3.0) -> float:
	deck_v = Vector3.ZERO
	deck_on = false
	if not is_inside_tree():
		return DRY_
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, up, 0), p - Vector3(0, down, 0), 1)
	q.hit_back_faces = false
	var o := get_world_3d().direct_space_state.intersect_ray(q)
	if o.is_empty() or o.normal.y < .45:
		return DRY_
	if o.collider != null and o.collider.has_meta("go"):
		deck_v = o.collider.get_meta("go")
		deck_on = true
	return o.position.y


## what something small runs into on its way from a to b: walls, ceilings, floors that are not land. {} if nothing
func struck(a: Vector3, b: Vector3) -> Dictionary:
	if not is_inside_tree() or a.is_equal_approx(b):
		return {}
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.hit_back_faces = false
	return get_world_3d().direct_space_state.intersect_ray(q)


## walk() and built() in one: what somebody at p would stand on
func foot(p: Vector3, down := 3.0) -> float:
	var g := walk(p.x, p.z, p.y)
	return maxf(g, built(p, .6, down)) if p.y > g + .8 else g


## up there digging does nothing to the land below
func _lofty(p: Vector3, r: float) -> bool:
	return p.y > h(p.x, p.z) + maxf(2.5, r * .5) and built(p, 1.0, 2.0) > h(p.x, p.z) + 1.5


func normal(x: float, z: float, y := 1e9) -> Vector3:
	if y < 1e8 and caves.top.size() > 0 and caves.hollow(x, z):
		var p := Vector3(x, y, z)
		return Vector3(caves.dens(p + Vector3(.7, 0, 0)) - caves.dens(p - Vector3(.7, 0, 0)), caves.dens(p + Vector3(0, .7, 0)) - caves.dens(p - Vector3(0, .7, 0)) + .001, caves.dens(p + Vector3(0, 0, .7)) - caves.dens(p - Vector3(0, 0, .7))).normalized()
	return Vector3(h(x - 1, z) - h(x + 1, z), 2.0, h(x, z - 1) - h(x, z + 1)).normalized()


func ray(from: Vector3, dir: Vector3, dist: float, wet := true) -> Vector3:
	var p := from
	var t := 0.0
	var deep: bool = caves.top.size() > 0
	if wet and from.y < water.level(from.x, from.z) - .05:      # from under water the water is not in the way
		wet = false
	while t < dist:
		var d: float = caves.dens(p) if deep and caves.hollow(p.x, p.z) else p.y - h(p.x, p.z)
		if wet:
			d = minf(d, p.y - maxf(water.level(p.x, p.z), lava.level(p.x, p.z)))
		if d < .05:
			return p
		var s := clampf(d * .45, .15, 9.0)
		p += dir * s
		t += s
	return from + dir * dist


# ------------------------------------------------------------ sculpting
func _rect(p: Vector3, r: float) -> Rect2i:
	if up_op:
		var a := clampi(int(floor(p.x + H - r)), MI, MI + MN - 1)
		var b := clampi(int(floor(p.z + H - r)), 0, MN - 1)
		var q := Rect2i(a, b, clampi(int(ceil(p.x + H + r)), MI, MI + MN - 1) - a, clampi(int(ceil(p.z + H + r)), 0, MN - 1) - b)
		hold(q)
		return q
	var x0 := clampi(int(floor(p.x + H - r)), 1, N - 2)
	var z0 := clampi(int(floor(p.z + H - r)), 1, NZ - 2)
	var rc := Rect2i(x0, z0, clampi(int(ceil(p.x + H + r)), 1, N - 2) - x0, clampi(int(ceil(p.z + H + r)), 1, NZ - 2) - z0)
	hold(rc)
	return rc


## every change to the land, yours or a friend's, comes through here. What happens near the edge of the moon happens at the opposite one as well
func deed(fn: String, a: Array):
	var p = _first(a)
	if aloft and p != null and p.y < 5000.0 and fn in ["crater_", "stamp_"] and float(a[1]) >= 7.0 and G.luna:
		G.luna.bang(1, Vector2(p.x, p.z), float(a[1]))
	if p == null or p.z - 170.0 > MZ1 or p.x + 170.0 < MX or p.x - 170.0 > MX + MN:
		return callv(fn, a)
	if p.y < 5000.0:      # out at sea down here
		return callv(fn, a) if p.z - 90.0 > MZ1 or p.x + 90.0 < MX or p.x - 90.0 > MX + MN else null
	if fn in ["pour_", "slice_", "settle_", "slit_"]:
		return null
	var home := Vector3(fposmod(p.x - MX, MN) - p.x + MX, 0, fposmod(p.z - MZ, MN) - p.z + MZ)
	var was_ := aloft
	aloft = true
	up_op = true
	for z in [0, -1, 1]:
		for x in [0, -1, 1]:
			var o := home + Vector3(x, 0, z) * MN
			var q: Vector3 = p + o
			if q.x > MX - 160 and q.x < MX + MN + 160 and q.z > MZ - 160 and q.z < MZ1 + 160:
				callv(fn, _moved(a, o))
	up_op = false
	aloft = was_
	if G.luna:
		G.luna.felt(fn, a, p + home)
	return null


## the first place that is mentioned in it
func _first(a):
	for q in a:
		if q is Vector3:
			return q
		if q is PackedVector2Array and q.size() > 0:
			return Vector3(q[0].x, 0, q[0].y)
		if q is Array and q.size() > 0:
			var r = _first(q)
			if r != null:
				return r
	return null


func _moved(a: Array, o: Vector3) -> Array:
	if o == Vector3.ZERO:
		return a
	return a.map(func(q):
		if q is Vector3 and q.y > 5000.0:
			return q + o
		if q is Array:
			return _moved(q, o)
		if q is PackedVector2Array:
			var l := PackedVector2Array()
			for v in q:
				l.append(v + Vector2(o.x, o.z))
			return l
		return q)


func crater(p: Vector3, r: float, depth: float, rim := .22) -> void:
	if _lofty(p, r):
		return
	if r >= 2.0 and depth > .3:
		if roofed(p):   # down here it takes a bite out of whatever is around it
			bore(p, p, r * .85, r * .85)
			return
		if r < BLAST:
			var tall := false
			for i in 8:
				var q := p + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * r * .8
				tall = tall or h(q.x, q.z) > p.y + r * .9
			if tall:   # the side of a cliff: a hollow, not a scratch
				bore(p, p, r * .9, r * .9)
	G.net.op(0, "crater_", [p, r, depth, rim])


# ------------------------------------------------------------ something the size of a mountain came down
var epoch_ := 0

func impact(p: Vector3, r: float, depth: float) -> void:
	G.net.op(0, "impact_", [p, r, depth])


## so many squares that the sums are done on the side, and the land gives way from the middle outwards
func impact_(p: Vector3, r: float, depth: float) -> void:
	_fell_here(p, r, depth)
	G.world.B.raze(p, clampf(r, 20.0, 300.0))


func _fell_here(p: Vector3, r: float, depth: float) -> void:
	r = clampf(r, 20.0, 300.0)
	var P = G.player
	if P != null and not aloft and not P.dead and Vector2(P.global_position.x - p.x, P.global_position.z - p.z).length() < r * 1.5:      # the ground goes from under you: that drop is not your fault
		P.states["leapt"] = maxf(P.states.get("leapt", 0.0), G.now + 9.0)
	var ks := []
	for z in range(maxi(0, int((p.z + H - r * 1.6) / TL)), mini(TZ - 1, int((p.z + H + r * 1.6) / TL)) + 1):
		for x in range(maxi(0, int((p.x + H - r * 1.6) / TL)), mini(TN - 1, int((p.x + H + r * 1.6) / TL)) + 1):
			var k := z * TN + x
			var d := Vector2(clampf(p.x + H, x * TL, (x + 1) * TL) - p.x - H, clampf(p.z + H, z * TL, (z + 1) * TL) - p.z - H).length()
			if d < r * 1.55 and not lunar(k):
				ks.append([Vector2(x * TL + TL / 2 - H - p.x, z * TL + TL / 2 - H - p.z).length(), k])
	ks.sort()
	var w := pond(p.x, p.z)
	if w > DRY_ and p.y < w + 60.0:
		water.pour(p, 60.0, -12.0, Vector3.ZERO, 14.0)
	var job := {"p": p, "r": r, "depth": depth, "k": [], "h": [], "c": []}
	var e := epoch_
	for i in ks.size():
		hold_tile(ks[i][1])
		job.k.append(ks[i][1])
		job.h.append(_tile(hs, ks[i][1]))
		job.c.append(_tile4(ks[i][1]))
		if i % 24 == 23:
			await get_tree().process_frame
	var id := WorkerThreadPool.add_group_task(_gouge.bind(job), ks.size(), 3, false)
	while not WorkerThreadPool.is_group_task_completed(id):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(id)
	G.world.hush = true      # what stands on it looks at its feet once, when it is over
	for i in ks.size():
		if e != epoch_:      # the world began again in the meantime
			break
		var k: int = ks[i][1]
		var a: PackedFloat32Array = job.h[i]
		var b: PackedByteArray = job.c[i]
		var j := 0
		for z in TL:
			var o := ((k / TN) * TL + z) * N + (k % TN) * TL
			for x in TL:
				hs[o] = a[j]
				paint.encode_u32(o * 4, b.decode_u32(j * 4))
				o += 1
				j += 1
		_touch(Rect2i((k % TN) * TL, (k / TN) * TL, TL - 1, TL - 1), true, true)
		if i % 4 == 3:
			await get_tree().process_frame
	G.world.hush = false


## one square of it (on another thread)
func _gouge(i: int, job: Dictionary) -> void:
	var k: int = job.k[i]
	var a: PackedFloat32Array = job.h[i]
	var b: PackedByteArray = job.c[i]
	var p: Vector3 = job.p
	var r: float = job.r
	var depth: float = job.depth
	var n4 := nz[4]
	var n3 := nz[3]
	var x0 := (k % TN) * TL - H
	var z0 := (k / TN) * TL - H
	var j := -1
	for z in TL:
		for x in TL:
			j += 1
			var wx := float(x0 + x)
			var wz := float(z0 + z)
			var d := sqrt((wx - p.x) * (wx - p.x) + (wz - p.z) * (wz - p.z)) / r
			if d > 1.9:
				continue
			var big := n4.get_noise_2d(wx * .30, wz * .30)
			d *= 1.0 + big * .24
			if d > 1.55:
				continue
			var fine := n3.get_noise_2d(wx * 1.1, wz * 1.1)
			var y := a[j]
			var was_ := y
			if d < 1.0:
				var bowl := depth * (1.0 - pow(d, 2.6))
				bowl -= depth * .26 * exp(-pow(d / .15, 2.0))      # it springs back in the middle
				bowl -= depth * .05 * sin(d * 30.0 + big * 7.0) * smoothstep(.42, .62, d)      # and the walls slip in steps
				y = minf(y, p.y - bowl + fine * 2.2)
			else:
				y = minf(y, p.y + (d - 1.0) * r * .85 + fine * 1.5)
			y += depth * (.20 + fine * .07) * exp(-pow((d - 1.07) / .13, 2.0))
			a[j] = maxf(y, minf(-43.0, was_))
			var bare := smoothstep(1.42, 1.08, d + fine * .22 + big * .10)
			if bare > 0:
				b[j * 4 + 2] = maxi(b[j * 4 + 2], int(255 * bare))
	job.h[i] = a
	job.c[i] = b


## a hole with corners: straight walls and a flat floor
func stamp(p: Vector3, half: float, yaw: float, depth: float) -> void:
	if _lofty(p, half):
		return
	if roofed(p):
		bore(p, p, half, half)
		return
	G.net.op(0, "stamp_", [p, half, yaw, depth])


## where something heavy came down. It leaves its mark, once: the same feet on the same spot do not dig a well
func dent(p: Vector3, r: float, depth: float) -> void:
	if roofed(p) or _lofty(p, r):
		return
	var y := 0.0
	for i in 8:
		y += h(p.x + cos(i * TAU / 8) * r * 1.7, p.z + sin(i * TAU / 8) * r * 1.7) / 8
	depth = minf(depth, depth * 1.4 - (y - p.y))
	if depth > .08:
		G.net.op(0, "crater_", [p, r, depth, .22])


const DRY_ := -98.0
const BLAST := 25.0      # from this size on, nothing above it stays up either


## a round passage through anything in its way
func bore(a: Vector3, b: Vector3, r0: float, r1: float, rough := .14) -> void:
	G.net.op(0, "bore_", [a, b, r0, r1, rough])
	_undermine((a + b) * .5, a.distance_to(b) * .5 + maxf(r0, r1) + 2)


## what stood on ground that is no longer there comes down
func _undermine(p: Vector3, r: float) -> void:
	if G.world == null:
		return
	var n := 0
	for e in G.world.near(p, r):
		if e.on and not e.has("solid") and h(e.p.x, e.p.z) < e.p.y - 1.5:
			n += 1
			if n < 9:
				G.world.fell(e, Vector3(G.to(1), 0, G.to(1)))
			else:
				G.world.vanish(e)


func bore_(a: Vector3, b: Vector3, r0: float, r1: float, rough := .14) -> void:
	r0 = clampf(r0, .5, 30.0)
	r1 = clampf(r1, .5, 30.0)
	if a.distance_to(b) > 80.0:
		b = a + (b - a).limit_length(80.0)
	var ab := b - a
	var side := ab.cross(Vector3.UP).normalized() if Vector2(ab.x, ab.z).length() > .1 else Vector3.RIGHT
	var n := int(ab.length() / 2.0) + 1
	var roof := false
	var rock := false
	for i in n + 1:
		var t := float(i) / n
		var r := lerpf(r0, r1, t)
		for s in [0.0, -.7, .7]:
			var q: Vector3 = a + ab * t + side * r * s
			var y := h(q.x, q.z)
			rock = rock or y > q.y - r
			roof = roof or y > q.y + r * .75 + .8 or caves.hollow(q.x, q.z)
	if not rock and not roof:
		return
	roof = roof and not up_op
	var rc := _rect(a, maxf(r0, r1) + 3).merge(_rect(b, maxf(r0, r1) + 3))
	if roof:
		caves.bore(a, b, r0, r1, rough)
		_touch(rc, false, true)
		for k in pd:
			hd[k] = true
		return
	for z in range(rc.position.y, rc.end.y + 1):   # nothing overhead: a groove will do
		for x in range(rc.position.x, rc.end.x + 1):
			var p := Vector2(x - H - a.x, z - H - a.z)
			var f := Vector2(ab.x, ab.z)
			var t := clampf(p.dot(f) / maxf(f.length_squared(), .001), 0, 1)
			var r := lerpf(r0, r1, t) * (1.0 + nz[4].get_noise_2d(x * 1.6, z * 1.6) * rough)
			var d := p.distance_to(f * t)
			if d >= r:
				continue
			var y := a.y + ab.y * t - sqrt(r * r - d * d)
			var i := z * N + x
			if hs[i] > y + .02:
				paint[i * 4 + 2] = maxi(paint[i * 4 + 2], int(255 * clampf((hs[i] - y) * 1.5, 0, 1)))
				hs[i] = maxf(y, minf(-18.0, hs[i]))
	_touch(rc, true, true)


## a canyon with an open sky: everything above the line from a to b goes, w0 wide here and w1 there.
## Outside that the walls climb `steep` metres for every metre, however tall the mountain was
func cut(a: Vector3, b: Vector3, w0: float, w1: float, steep: float, sd := 0) -> void:
	G.net.op(0, "cut_", [a, b, w0, w1, steep, sd])
	_undermine((a + b) * .5, a.distance_to(b) * .5 + maxf(w0, w1) + 30)


func cut_(a: Vector3, b: Vector3, w0: float, w1: float, steep: float, sd := 0) -> void:
	steep = maxf(steep, .8)
	w0 = clampf(w0, .5, 60.0)
	w1 = clampf(w1, .5, 60.0)
	var f := Vector2(b.x - a.x, b.z - a.z)
	if f.length() > 120.0 or f.length() < .01:
		return
	var tall := 0.0
	for i in 9:
		var q := a.lerp(b, i / 8.0)
		for s in [-1.0, -.4, 0.0, .4, 1.0]:
			var o: Vector2 = f.orthogonal().normalized() * s * maxf(w0, w1)
			tall = maxf(tall, h(q.x + o.x, q.z + o.y) - q.y)
	var wide := maxf(w0, w1) * 1.35 + minf(tall / steep, 46.0) + 2.0
	var L := f.length()
	var fn := f / L
	var o_ := fn.orthogonal() * wide
	var box := Rect2(a.x, a.z, 0, 0)
	for q in [Vector2(a.x, a.z) - fn * 2.0, Vector2(b.x, b.z) + fn * 2.0]:
		box = box.expand(q + o_).expand(q - o_)
	var r0 := _rect(Vector3(box.position.x, 0, box.position.y), 1)
	var rc := r0.merge(_rect(Vector3(box.end.x, 0, box.end.y), 1))
	var rows := rc.size.y + 1
	var got := []
	got.resize((rows + 7) / 8)
	var work := func(q: int) -> void:   # eight rows to a thread; nobody writes to the land until all are done
		got[q] = _cut_rows(rc, rc.position.y + q * 8, mini(rc.position.y + q * 8 + 8, rc.end.y + 1), a, b, fn, L, wide, w0, w1, steep, sd)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, got.size(), -1, true))
	for q in got:
		var ix: PackedInt32Array = q[0]
		var vs: PackedFloat32Array = q[1]
		var ds: PackedByteArray = q[2]
		for n in ix.size():
			var i := ix[n]
			hs[i] = vs[n]
			i = i * 4 + 2
			if ds[n] > paint[i]:
				paint[i] = ds[n]
	_touch(rc, true, true)


func _cut_rows(rc: Rect2i, z0: int, z1: int, a: Vector3, b: Vector3, fn: Vector2, L: float, wide: float, w0: float, w1: float, steep: float, sd: int) -> Array:
	var ix := PackedInt32Array()
	var vs := PackedFloat32Array()
	var ds := PackedByteArray()
	for z in range(z0, z1):
		var pz := z - H - a.z   # only the stretch of this row that lies in the strip
		var xa := rc.position.x + H * 0.0
		var xb := rc.end.x + H * 0.0
		if absf(fn.x) > .001:
			var u0 := (-2.0 - pz * fn.y) / fn.x
			var u1 := (L + 2.0 - pz * fn.y) / fn.x
			xa = maxf(xa, minf(u0, u1) + a.x + H)
			xb = minf(xb, maxf(u0, u1) + a.x + H)
		if absf(fn.y) > .001:
			var u0 := (pz * fn.x - wide) / fn.y
			var u1 := (pz * fn.x + wide) / fn.y
			xa = maxf(xa, minf(u0, u1) + a.x + H)
			xb = minf(xb, maxf(u0, u1) + a.x + H)
		for x in range(ceili(xa), floori(xb) + 1):
			var i := z * N + x
			var y := hs[i]
			var p := Vector2(x - H - a.x, pz)
			var al := p.dot(fn)
			if al < -2.0 or al > L + 2.0:
				continue
			var t := clampf(al / L, 0, 1)
			var lv := a.y + (b.y - a.y) * t
			if y <= lv:
				continue
			var d := absf(p.x * fn.y - p.y * fn.x)
			var w := lerpf(w0, w1, t)
			if d > w * 1.35 + (y - lv) / steep:
				continue
			# ribs down the walls, where the rock tore rather than broke
			var run := (x - H) * fn.x + (z - H) * fn.y
			w *= 1.0 + nz[4].get_noise_2d(run * 2.2 + sd, 7.0) * .30 + nz[3].get_noise_2d(run * 5.0, d * .35 + sd) * .10
			var e := d / w
			var g := lv + minf(e * e * e * e, 1.0) * minf(w * .12, 1.6) + nz[3].get_noise_2d(x * 1.5, z * 1.5) * minf(w * .06, .5)
			if e > 1.0:
				g += (d - w) * steep * (1.0 + nz[4].get_noise_2d(run * 3.0, sd + 40.0) * .35)
			if g < y:
				ix.append(i)
				vs.append(maxf(g, minf(-18.0, y)))
				ds.append(int(255 * clampf((y - g) * .8, 0, 1)))
	return [ix, vs, ds]


## water out of nowhere: amount metres deep in the middle, already moving
## a flat cut: what stands above the plane through p slides off. Null if there is nothing worth cutting
func slice(o: Vector3, p: Vector3, g: Vector2, from: PackedVector2Array, R := 200.0, view := Vector2(0, 9), num := false, bent := PackedFloat32Array(), again := false):
	if p.y > 5000.0:      # nothing slides off the moon. It is only scratched
		var d := (p - o) * Vector3(1, 0, 1)
		if not again and d.length() > 1.0:
			d = d.normalized().cross(Vector3.UP) * minf(28.0, R * .3)
			carve([at(p - d), at(p), at(p + d)], 2.2, 7.0)
		return -1 if num else null
	var id: int = G.net._id()
	G.net.op(0, "slice_", [id, o, p, g, from, R, randi() % 100000, view, bent, again])
	for k in slabs.live:
		if slabs.live[k].cut == id:
			slabs.live[k].mine = true
	return id if num else slabs.live.get(id)


func slice_(id: int, o: Vector3, p: Vector3, g: Vector2, from: PackedVector2Array, R: float, sd: int, view := Vector2(0, 9), bent := PackedFloat32Array(), again := false) -> void:
	slabs.slice_(id, o, p, g, from, R, sd, view, bent, again)


## a stroke that only leaves its line (see line.gd)
func slit(a: PackedFloat32Array, mid: Vector2) -> void:
	G.net.op(0, "slit_", [a, mid])


func slit_(a: PackedFloat32Array, mid: Vector2) -> void:
	slabs.slit_(a, mid)


func settle(id: int, k: int, pos: Vector3, turn: Quaternion) -> void:
	G.net.op(0, "settle_", [id, k, pos, turn])


func settle_(id: int, k: int, pos: Vector3, turn: Quaternion) -> void:
	slabs.settle_(id, k, pos, turn)


func pour(p: Vector3, r: float, amount: float, push := Vector3.ZERO, out := 0.0, hot := false) -> void:
	G.net.op(0, "pour_", [p, r, amount, push, out, hot])


func pour_(p: Vector3, r: float, amount: float, push := Vector3.ZERO, out := 0.0, hot := false) -> void:
	(lava if hot else water).pour(p, r, amount, push, out)


func crater_(p: Vector3, r: float, depth: float, rim := .22) -> void:
	if r > 2.5:   # and whatever stood there is thrown out of the way first
		var w := pond(p.x, p.z)
		if w > DRY_ and p.y < w + r:
			water.pour(p, r * 1.2, -minf(r * .45, 12.0), Vector3.ZERO, minf(r * .8, 14.0))
		w = lava.level(p.x, p.z)
		if w > DRY_ and p.y < w + r:
			lava.pour(p, r * 1.2, -minf(r * .3, 8.0), Vector3.ZERO, minf(r * .8, 12.0))
	var rc := _rect(p, r * 1.7)
	for z in range(rc.position.y, rc.end.y + 1):
		for x in range(rc.position.x, rc.end.x + 1):
			var wx := x - H
			var wz := z - H
			var d := sqrt((wx - p.x) * (wx - p.x) + (wz - p.z) * (wz - p.z)) / r
			d *= 1.0 + nz[4].get_noise_2d(wx * 2.0, wz * 2.0) * .30
			if d > 1.7:
				continue
			var i := z * N + x
			var y := hs[i]
			if y < p.y - r - 2.0:      # too far below to feel it
				continue
			if r >= BLAST and y > p.y:   # nothing that size leaves a mountain standing in the middle of it
				var g := p.y + maxf(0.0, d - .8) * r * 1.5
				if g < y:
					y = g
					paint[i * 4 + 2] = 255
			elif y > p.y + r:
				continue
			if d < 1.0:
				var bowl := (1.0 - d * d)
				y = maxf(y - depth * bowl, minf(y, p.y - depth * 1.25))
				paint[i * 4 + 2] = maxi(paint[i * 4 + 2], int(255 * smoothstep(1.0, .75, d)))
			y += depth * rim * exp(-pow((d - 1.12) / .22, 2.0))
			if d < 1.25:
				paint[i * 4 + 2] = maxi(paint[i * 4 + 2], int(230 * smoothstep(1.3, 1.0, d + nz[3].get_noise_2d(wx * 3, wz * 3) * .3)))
			hs[i] = maxf(y, minf(-18.0, hs[i]))      # a hole may go deeper than that, and stays so
	_touch(rc, true, true)


func stamp_(p: Vector3, half: float, yaw: float, depth: float) -> void:
	var w := pond(p.x, p.z)
	if w > DRY_ and p.y < w + half:
		water.pour(p, half * 1.3, -minf(half * .5, 8.0), Vector3.ZERO, minf(half, 10.0))
	var c := cos(yaw)
	var s := sin(yaw)
	var low := p.y - depth
	var rc := _rect(p, half * 1.75)
	for z in range(rc.position.y, rc.end.y + 1):
		for x in range(rc.position.x, rc.end.x + 1):
			var wx := x - H - p.x
			var wz := z - H - p.z
			var d := maxf(absf(wx * c - wz * s), absf(wx * s + wz * c)) - half
			if d > half * .35:
				continue
			var i := z * N + x
			var y := hs[i]
			if d <= .5:
				if y < low - half * 2.0:
					continue
				y = minf(y, low + nz[4].get_noise_2d(x * 3.0, z * 3.0) * .25)
				paint[i * 4 + 2] = 255
			else:      # the edge is pushed up a little, and dirty
				if y > p.y - depth * 1.2:
					y += .35 * exp(-d * .9)
				paint[i * 4 + 2] = maxi(paint[i * 4 + 2], int(200 * smoothstep(half * .35, .5, d + nz[3].get_noise_2d(wx * 5, wz * 5) * 1.2)))
			hs[i] = maxf(y, minf(-18.0, hs[i]))
	_touch(rc, true, true)


## level ground for a match, as if it had always been like that. Everybody does this for themselves, at the same moment
var old_h := {}          # what was there: tile -> heights, first heights, paint, first paint
func plaza(c: Vector3, r0: float, r1: float) -> void:
	unplaza()
	var rc := _rect(c, r1)
	var y := first(int(c.z + H) * N + int(c.x + H))
	old_h = {"rc": rc, "t": {}}
	for tz in range(rc.position.y / TL, rc.end.y / TL + 1):
		for tx in range(rc.position.x / TL, rc.end.x / TL + 1):
			var k := tz * TN + tx
			hold_tile(k)
			old_h.t[k] = [_tile(hs, k), was[k].duplicate(), _tile4(k), was_p[k].duplicate()]
			var a: PackedFloat32Array = was[k]
			for j in TL * TL:
				var x := tx * TL + (j & 63)
				var z := tz * TL + (j >> 6)
				var d := Vector2(x - H - c.x, z - H - c.z).length()
				if d < r1:
					a[j] = lerpf(y, a[j], smoothstep(r0, r1, d))
					hs[z * N + x] = a[j]
			was[k] = a
	_touch(rc, true, true)
	_made_again(old_h.t)


func unplaza() -> void:
	if old_h.is_empty():
		return
	for k in old_h.t:
		var q: Array = old_h.t[k]
		was[k] = q[0]
		was_p[k] = q[2]
		_put_back(k)
		was[k] = q[1]
		was_p[k] = q[3]
	var rc: Rect2i = old_h.rc
	var t: Dictionary = old_h.t
	old_h = {}
	_touch(rc, true, true)
	_made_again(t)


func _made_again(t: Dictionary) -> void:
	if rd:
		for k in t:
			if has_tile(k):
				_send(k, was[k].to_byte_array(), hst, mtex)


## smooth hill (amount can be negative)
func raise(p: Vector3, r: float, amt: float, dirt := .7, pw := 2.0) -> void:
	if _lofty(p, r):
		return
	G.net.op(0, "raise_", [p, r, amt, dirt, pw])


func raise_(p: Vector3, r: float, amt: float, dirt := .7, pw := 2.0) -> void:
	var rc := _rect(p, r)
	for z in range(rc.position.y, rc.end.y + 1):
		for x in range(rc.position.x, rc.end.x + 1):
			var d := Vector2(x - H - p.x, z - H - p.z).length() / r
			if d >= 1.0:
				continue
			var k := pow(1.0 - d * d, pw)
			var i := z * N + x
			hs[i] = clampf(hs[i] + amt * k * (1.0 + nz[3].get_noise_2d(x * 2, z * 2) * .35), minf(-18.0, hs[i]), TOP)
			if dirt > 0:
				paint[i * 4 + 2] = maxi(paint[i * 4 + 2], int(255 * dirt * smoothstep(0.0, .35, k)))
	_touch(rc, true, true)


func trench(a: Vector3, b: Vector3, w: float, depth: float) -> void:
	carve([a, b], w, depth)


## chop everything within r into blocks and let each one sink as it pleases. `me` keeps something to stand on
func dice(p: Vector3, r: float, cell: float, depth: float, ang: float, sd: int, me: Vector3) -> void:
	G.net.op(0, "dice_", [p, r, cell, depth, ang, sd, me])


func dice_(p: Vector3, r: float, cell: float, depth: float, ang: float, sd: int, me: Vector3) -> void:
	r = minf(r, 80.0)
	cell = maxf(cell, 2.0)
	depth = clampf(depth, 0.0, 9.0)
	var rc := _rect(p, r)
	var ca := cos(ang) / cell
	var sa := sin(ang) / cell
	var got := {}
	for z in range(rc.position.y, rc.end.y + 1):
		var dz := z - H - p.z
		for x in range(rc.position.x, rc.end.x + 1):
			var dx := x - H - p.x
			var d := sqrt(dx * dx + dz * dz)
			if d >= r:
				continue
			var u := dx * ca + dz * sa
			var iu := floori(u)
			var v := (dz * ca - dx * sa) * .62 + iu * .37
			var key := Vector2i(iu, floori(v))
			var k: float
			if got.has(key):
				k = got[key]
			else:
				k = (hash(Vector3i(iu, key.y, sd)) % 1000) * .001
				got[key] = k
			var i := z * N + x
			var y := hs[i]
			var near := sqrt((x - H - me.x) * (x - H - me.x) + (z - H - me.z) * (z - H - me.z))
			var w := smoothstep(r, r - 5.0, d + k * 3.0) * smoothstep(3.0, 5.5, near)
			var drop := depth * (k * k * 1.15 - .12) * w
			hs[i] = maxf(y - drop, minf(y, .5))
			if k > .28 or absf(drop) > .5 and k < .06:
				paint[i * 4 + 2] = maxi(paint[i * 4 + 2], int(255 * w))
	_touch(rc, true, true)


## cut a canyon along any line
func carve(pts: Array, w: float, depth: float) -> void:
	if _lofty(pts[0], w) and _lofty(pts[-1], w):
		return
	G.net.op(0, "carve_", [pts, w, depth])


func carve_(pts: Array, w: float, depth: float) -> void:
	var near := {}
	var box := _rect(pts[0], w * 1.7)
	for k in pts.size() - 1:
		var a := Vector2(pts[k].x, pts[k].z)
		var ab := Vector2(pts[k + 1].x, pts[k + 1].z) - a
		var rc := _rect(pts[k], w * 1.7).merge(_rect(pts[k + 1], w * 1.7))
		box = box.merge(rc)
		var steps := int(ab.length() / 24.0) + 1
		for s in steps:   # long lines go in short pieces so the boxes stay small
			var p0 := a + ab * (float(s) / steps)
			var p1 := a + ab * (float(s + 1) / steps)
			var rs := _rect(Vector3(p0.x, 0, p0.y), w * 1.7).merge(_rect(Vector3(p1.x, 0, p1.y), w * 1.7))
			for z in range(rs.position.y, rs.end.y + 1):
				for x in range(rs.position.x, rs.end.x + 1):
					var pt := Vector2(x - H, z - H)
					var t := clampf((pt - a).dot(ab) / maxf(ab.length_squared(), .01), 0, 1)
					var d := pt.distance_to(a + ab * t) / w
					if d < 1.5 and d < near.get(z * N + x, 9.0):
						near[z * N + x] = d
	for i in near:
		var d: float = near[i]
		hs[i] = maxf(hs[i] - depth * smoothstep(1.0, .35, d) + depth * .10 * exp(-pow((d - 1.15) / .2, 2)), minf(-18.0, hs[i]))
		paint[i * 4 + 2] = maxi(paint[i * 4 + 2], int(255 * smoothstep(1.35, .8, d)))
	_touch(box, true, true)


## heave up everything inside a drawn outline
func lift(poly: PackedVector2Array, amt: float) -> void:
	if aloft:
		var m := Vector2.ZERO
		for q in poly:
			m += q / poly.size()
		raise(at(Vector3(m.x, UP, m.y)), 14.0, amt, .7, 1.0)
		return
	G.net.op(0, "lift_", [poly, amt])


func lift_(poly: PackedVector2Array, amt: float) -> void:
	var c := Vector2.ZERO
	for p in poly:
		c += p / poly.size()
	var r := 1.0
	for p in poly:
		r = maxf(r, p.distance_to(c))
	var rc := _rect(Vector3(c.x, 0, c.y), r)
	for z in range(rc.position.y, rc.end.y + 1):
		for x in range(rc.position.x, rc.end.x + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x - H, z - H), poly):
				hs[z * N + x] += amt
	_touch(rc, true, true)


## channel: 0 scorch, 1 frost, 2 dirt, 3 blight. Negative amounts clean.
func daub(p: Vector3, r: float, ch: int, amt: float) -> void:
	G.net.op(0, "daub_", [p, r, ch, amt])


func daub_(p: Vector3, r: float, ch: int, amt: float) -> void:
	var rc := _rect(p, r)
	for z in range(rc.position.y, rc.end.y + 1):
		for x in range(rc.position.x, rc.end.x + 1):
			var d := Vector2(x - H - p.x, z - H - p.z).length() / r
			if d >= 1.0 or amt > 0 and (hs[z * N + x] > p.y + r * 1.1 + 3.0 or hs[z * N + x] < p.y - r * 1.1 - 3.0):   # a fire at its foot does not blacken a whole mountain, nor one in the sky the meadow
				continue
			var i := (z * N + x) * 4 + ch
			var k := minf(1.0, (1.0 - d) * 2.2)
			if amt > 0:
				paint[i] = maxi(paint[i], int(255 * amt * k))
			else:
				paint[i] = int(paint[i] * (1.0 + amt * k))
	_touch(rc, false, true)
	if ch == 1 and amt > 0:
		for z in range(rc.position.y / TL, rc.end.y / TL + 1):
			for x in range(rc.position.x / TL, rc.end.x / TL + 1):
				if not cold.has(z * TN + x):
					cold[z * TN + x] = G.now


## nature & time magic: pull the land back to how it was
func heal(p: Vector3, r: float, k: float) -> void:
	G.net.op(0, "heal_", [p, r, k])


func heal_(p: Vector3, r: float, k: float) -> void:
	slabs.unseam(p, r)
	var rc := _rect(p, r)
	for z in range(rc.position.y, rc.end.y + 1):
		for x in range(rc.position.x, rc.end.x + 1):
			var d := Vector2(x - H - p.x, z - H - p.z).length() / r
			if d >= 1.0:
				continue
			var i := z * N + x
			var q := k * minf(1.0, (1.0 - d) * 3.0)
			if caves.top.is_empty() or not caves.top.has(caves.tile(x, z)):
				hs[i] = lerpf(hs[i], first(i), q)
			var o: PackedByteArray = was_p[(z >> 6) * TN + (x >> 6)]
			var j := ((z & 63) << 6 | (x & 63)) * 4
			for c in 4:
				paint[i * 4 + c] = int(lerpf(paint[i * 4 + c], o[j + c], q))
	caves.heal(rc, p, r, k)
	water.calm(p, r, k)
	lava.calm(p, r, k)
	_touch(rc, true, true)


## a new one, without a scratch
func whole_moon() -> void:
	for k in was.keys():
		if lunar(k):
			mend(k, 1.0)


## one tile back towards how it was; q = 1 puts it back exactly, paint and all
func mend(k: int, q: float) -> void:
	hold_tile(k)
	if q >= 1.0:
		_put_back(k)
	else:
		var a: PackedFloat32Array = was[k]
		var j := 0
		for z in TL:
			var i := ((k / TN) * TL + z) * N + (k % TN) * TL
			for x in TL:
				hs[i] = lerpf(hs[i], a[j], q)
				i += 1
				j += 1
	hd[k] = true
	if q >= 1.0:
		caves.forget(k)
		var c := Vector3((k % TN) * TL + 32 - H, 0, (k / TN) * TL + 32 - H)
		water.calm(c, 50.0, 1.0)
		lava.calm(c, 50.0, 1.0)
		pd[k] = true
		mod.erase(k)
		cold.erase(k)


## how far a tile is from p
func tile_dist(k: int, p: Vector3) -> float:
	var x := (k % TN) * TL - H
	var z := (k / TN) * TL - H
	return Vector2(maxf(0, maxf(x - p.x, p.x - x - TL)), maxf(0, maxf(z - p.z, p.z - z - TL))).length()


func random_spot(biome: String, rng: RandomNumberGenerator = null) -> Vector3:
	var l: PackedInt32Array = spots[biome]
	for i in 40:
		var c := l[(rng.randi() if rng else randi()) % l.size()]
		var p := Vector3((c % 1024) * 8 - H + (rng.randf() if rng else randf()) * 8.0, 0, (c / 1024) * 8 - H + (rng.randf() if rng else randf()) * 8.0)
		p.y = h(p.x, p.z)
		if p.y > .8 and normal(p.x, p.z).y > .80:
			return p
	return Vector3.ZERO


## a walkable place in a ring around p, or ZERO
func spot_near(p: Vector3, r0: float, r1: float) -> Vector3:
	for i in 12:
		var a := randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(r0, r1)
		q.y = h(q.x, q.z)
		if q.y > .6 and normal(q.x, q.z).y > .75:
			return q
	return Vector3.ZERO


# ------------------------------------------------------------ for a friend who joins later
## one tile as it is now, squeezed small
func tile_out(k: int) -> PackedByteArray:
	var a := _tile(hs, k)
	var b := _tile4(k)
	var d: Dictionary = caves.pack(k)
	var c := var_to_bytes(d) if d.size() > 0 else PackedByteArray()
	var all := a.to_byte_array() + b + c
	var out := PackedByteArray([0, 0, 0, 0])
	out.encode_u32(0, all.size())
	return out + all.compress(FileAccess.COMPRESSION_ZSTD)


const MOST := 7000000    # more than any piece of land can weigh


func tile_in(k: int, z_: PackedByteArray) -> void:
	var size := z_.decode_u32(0) if z_.size() > 8 else 0
	if k < 0 or k >= TN * TZ or size < TL * TL * 8 or size > MOST:
		return
	var raw := z_.slice(4).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size:
		return
	hold_tile(k)
	for z in TL:
		var i: int = ((k / TN) * TL + z) * N + (k % TN) * TL
		for x in TL:
			var o := (z * TL + x) * 4
			hs[i] = raw.decode_float(o)
			paint.encode_u32(i * 4, raw.decode_u32(TL * TL * 4 + o))
			i += 1
	caves.unpack(k, bytes_to_var(raw.slice(TL * TL * 8)) if raw.size() > TL * TL * 8 else {})
	hd[k] = true
	pd[k] = true
	mod[k] = true
	if not cold.has(k):
		cold[k] = G.now
