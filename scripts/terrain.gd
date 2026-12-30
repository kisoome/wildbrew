extends Node3D
## 2 km of land, grown offline by tools/land.py. Spells dig, raise, burn, freeze and heal it.
## Only the 64 m tiles that changed are sent to the graphics card.
const N := 2048
const H := 1024.0
const TL := 64
var hs := PackedFloat32Array()
var h0 := PackedFloat32Array()
var paint := PackedByteArray()  # scorch, frost, dirt, blight
var paint0 := PackedByteArray()
var bmap := PackedByteArray()
var cm := PackedByteArray()
var ways := []
var info := {}
var names := []
var spots := {}
var nz: Array[FastNoiseLite] = []
var chunks := []
var meshes := []
var rd: RenderingDevice
var htex: RID
var ptex: RID
var hst: RID
var pst: RID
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
var mat: ShaderMaterial


func _gz(n: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://data/%s.gz" % n).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)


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
	hs = _gz("height").to_float32_array()
	h0 = hs.duplicate()
	paint.resize(N * N * 4)
	bmap = _gz("biome")
	for b in names:
		spots[b] = PackedInt32Array()
	for z in range(3, 509, 3):
		for x in range(3, 509, 3):
			if hs[z * 4 * N + x * 4] > .9:
				spots[names[bmap[z * 512 + x]]].append(z * 512 + x)
	rd = RenderingServer.get_rendering_device()
	if rd:
		htex = _tex(N, RenderingDevice.DATA_FORMAT_R32_SFLOAT, hs.to_byte_array(), "hmap")
		ptex = _tex(N, RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, paint, "pmap")
		hst = _tex(TL, RenderingDevice.DATA_FORMAT_R32_SFLOAT, PackedByteArray(), "")
		pst = _tex(TL, RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, PackedByteArray(), "")
	for q in ["cmap", "kmap"]:
		var by := _gz(q)
		if q == "cmap": cm = by
		RenderingServer.global_shader_parameter_set(q, ImageTexture.create_from_image(Image.create_from_data(1024, 1024, false, Image.FORMAT_RGBA8, by)))
	var ri := Image.create_from_data(1024, 1024, false, Image.FORMAT_RGBA8, _gz("rock"))
	ri.generate_mipmaps()
	RenderingServer.global_shader_parameter_set("rock_tex", ImageTexture.create_from_image(ri))
	for q in info.paths:
		for i in q.size() - 1:
			ways.append([Vector2(q[i][0], q[i][1]), Vector2(q[i + 1][0], q[i + 1][1])])
	_chunks()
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
func _tex(size: int, fmt: int, data: PackedByteArray, global_name: String) -> RID:
	var f := RDTextureFormat.new()
	f.width = size
	f.height = size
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
		for r in [htex, ptex, hst, pst]:
			rd.free_rid(r)


func biome_at(x: float, z: float) -> String:
	return names[bmap[clampi(int((z + H) / 4.0), 0, 511) * 512 + clampi(int((x + H) / 4.0), 0, 511)]]


# ------------------------------------------------------------ rendering
func _chunks() -> void:
	mat = G.shader_mat("terrain")
	for step in [1, 2, 4, 8, 16]:
		meshes.append(_plane(64, step))
	for z in 32:
		for x in 32:
			var lo := 1e9
			var hi := -1e9
			for zz in range(0, 65, 8):
				var o := mini(z * 64 + zz, N - 1) * N
				for xx in range(0, 65, 8):
					var y := hs[o + mini(x * 64 + xx, N - 1)]
					lo = minf(lo, y)
					hi = maxf(hi, y)
			var m := MeshInstance3D.new()
			m.mesh = meshes[4]
			m.material_override = mat
			m.position = Vector3(x * 64 - H, 0, z * 64 - H)
			m.custom_aabb = AABB(Vector3(0, lo - 34, 0), Vector3(64, hi - lo + 84, 64))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			chunks.append(m)

func _plane(size: int, step: int) -> ArrayMesh:
	var c := size / step
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for z in range(-1, c + 2):
		for x in range(-1, c + 2):
			var sk := x < 0 or z < 0 or x > c or z > c
			v.append(Vector3(clampi(x, 0, c) * step, -1.6 * step if sk else 0.0, clampi(z, 0, c) * step))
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


func lod(cam: Vector3) -> void:
	for i in chunks.size():
		var c: MeshInstance3D = chunks[i]
		var d: float = maxf(absf(c.position.x + 32 - cam.x), absf(c.position.z + 32 - cam.z)) - 32.0
		if caves.near.has(i):   # the seam between flat ground and hollow rock only fits at full detail
			d = minf(d, 1.0)
		var l := 0 if d < 46.0 else (1 if d < 120.0 else (2 if d < 260.0 else (3 if d < 560.0 else 4)))
		if c.mesh != meshes[l]:
			c.mesh = meshes[l]
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l < 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _touch(rc: Rect2i, height: bool, pnt: bool) -> void:
	if height:
		caves.follow(rc)
		if G.world and G.world.halves:
			G.world.stirred(rc)
	for z in range(maxi(rc.position.y, 0) / TL, mini(rc.end.y + 1, N - 1) / TL + 1):
		for x in range(maxi(rc.position.x, 0) / TL, mini(rc.end.x + 1, N - 1) / TL + 1):
			var k := z * 32 + x
			mod[k] = true
			if G.net.live:
				stir[k] = true
			if height: hd[k] = true
			if pnt: pd[k] = true


func restore() -> void:
	hs = h0.duplicate()
	paint = paint0.duplicate()
	hd.clear(); pd.clear(); cold.clear(); mod.clear()
	slabs.clear()
	caves.clear()
	water.reset()
	lava.reset()
	if rd:
		rd.texture_update(htex, 0, hs.to_byte_array())
		rd.texture_update(ptex, 0, paint)


func _send(k: int, buf: PackedByteArray, st: RID, tex: RID) -> void:
	rd.texture_update(st, 0, buf)
	rd.texture_copy(st, tex, Vector3.ZERO, Vector3((k % 32) * TL, (k / 32) * TL, 0), Vector3(TL, TL, 1), 0, 0, 0, 0)


func _process(_dt: float) -> void:
	if cold.size() > 0:  # frost thaws, one tile per frame
		var k: int = cold.keys()[lod_i % cold.size()]
		lod_i += 1
		var amt := int((G.now - float(cold[k])) * 5.0)
		if amt > 2:
			cold[k] = G.now
			var left := false
			for z in TL:
				var o := (((k / 32) * TL + z) * N + (k % 32) * TL) * 4 + 1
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
	for k in hd.keys():
		var b := PackedFloat32Array()
		for z in TL:
			var o: int = ((k / 32) * TL + z) * N + (k % 32) * TL
			b.append_array(hs.slice(o, o + TL))
		_send(k, b.to_byte_array(), hst, htex)
		water.ground(k, b)
		hd.erase(k)
		budget -= 1
		if budget <= 0: return
	for k in pd.keys():
		var b := PackedByteArray()
		for z in TL:
			var o: int = (((k / 32) * TL + z) * N + (k % 32) * TL) * 4
			b.append_array(paint.slice(o, o + TL * 4))
		_send(k, b, pst, ptex)
		pd.erase(k)
		budget -= 1
		if budget <= 0: return

# ------------------------------------------------------------ queries
func h(x: float, z: float) -> float:
	var fx := clampf(x + H, 0.0, N - 1.001)
	var fz := clampf(z + H, 0.0, N - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix; fz -= iz
	var i := iz * N + ix
	return lerpf(lerpf(hs[i], hs[i + 1], fx), lerpf(hs[i + N], hs[i + N + 1], fx), fz)


func frost(x: float, z: float) -> float:
	return paint[(clampi(roundi(z + H), 0, N - 1) * N + clampi(roundi(x + H), 0, N - 1)) * 4 + 1] / 255.0


func scorch(x: float, z: float) -> float:
	return paint[(clampi(roundi(z + H), 0, N - 1) * N + clampi(roundi(x + H), 0, N - 1)) * 4] / 255.0


## how grassy the ground is, 0 to 1
func grass(x: float, z: float) -> float:
	return cm[(clampi(int((z + H) * .5), 0, 1023) * 1024 + clampi(int((x + H) * .5), 0, 1023)) * 4 + 3] / 255.0


func dist_path(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var d := 1e9
	for w in ways:
		d = minf(d, Geometry2D.get_closest_point_to_segment(q, w[0], w[1]).distance_to(q))
	return d


func blight(x: float, z: float) -> float:
	return paint[(clampi(roundi(z + H), 0, N - 1) * N + clampi(roundi(x + H), 0, N - 1)) * 4 + 3] / 255.0


## the ground for someone at height y, who may well have a roof over their head
func under(x: float, z: float, y: float) -> float:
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
	var i := clampi(int(p.z + H), 0, N - 1) * N + clampi(int(p.x + H), 0, N - 1)
	return absf(hs[i] - h0[i])


func at(p: Vector3) -> Vector3:
	return Vector3(p.x, _here(p), p.z)


func surf(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(_here(p), maxf(pond(p.x, p.z, p.y), lava.level(p.x, p.z))), p.z)


func normal(x: float, z: float, y := 1e9) -> Vector3:
	if y < 1e8 and caves.top.size() > 0 and caves.hollow(x, z):
		var p := Vector3(x, y, z)
		return Vector3(caves.dens(p + Vector3(.7, 0, 0)) - caves.dens(p - Vector3(.7, 0, 0)), caves.dens(p + Vector3(0, .7, 0)) - caves.dens(p - Vector3(0, .7, 0)) + .001, caves.dens(p + Vector3(0, 0, .7)) - caves.dens(p - Vector3(0, 0, .7))).normalized()
	return Vector3(h(x - 1, z) - h(x + 1, z), 2.0, h(x, z - 1) - h(x, z + 1)).normalized()


func ray(from: Vector3, dir: Vector3, dist: float, wet := true) -> Vector3:
	var p := from
	var t := 0.0
	var deep: bool = caves.top.size() > 0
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
	var x0 := clampi(int(floor(p.x + H - r)), 1, N - 2)
	var z0 := clampi(int(floor(p.z + H - r)), 1, N - 2)
	return Rect2i(x0, z0, clampi(int(ceil(p.x + H + r)), 1, N - 2) - x0, clampi(int(ceil(p.z + H + r)), 1, N - 2) - z0)


func crater(p: Vector3, r: float, depth: float, rim := .22) -> void:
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


## where something heavy came down. It leaves its mark, once: the same feet on the same spot do not dig a well
func dent(p: Vector3, r: float, depth: float) -> void:
	if roofed(p):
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


## level ground for a match, as if it had always been like that. Everybody does this for themselves, at the same moment
var old_h := {}          # what was there: rect, heights, paint
func plaza(c: Vector3, r0: float, r1: float) -> void:
	unplaza()
	var rc := _rect(c, r1)
	var y := h0[int(c.z + H) * N + int(c.x + H)]
	var hh := []
	var pp := []
	for z in range(rc.position.y, rc.end.y + 1):
		var o := z * N + rc.position.x
		hh.append(h0.slice(o, z * N + rc.end.x + 1))
		if paint0.size() > 0:
			pp.append(paint0.slice(o * 4, (z * N + rc.end.x + 1) * 4))
		for x in range(rc.position.x, rc.end.x + 1):
			var d := Vector2(x - H - c.x, z - H - c.z).length()
			if d >= r1:
				continue
			var i := z * N + x
			h0[i] = lerpf(y, h0[i], smoothstep(r0, r1, d))
			hs[i] = h0[i]
	old_h = {"rc": rc, "h": hh, "p": pp}
	_touch(rc, true, true)


func unplaza() -> void:
	if old_h.is_empty():
		return
	var rc: Rect2i = old_h.rc
	for z in range(rc.position.y, rc.end.y + 1):
		var a: PackedFloat32Array = old_h.h[z - rc.position.y]
		for x in a.size():
			var i := z * N + rc.position.x + x
			h0[i] = a[x]
			hs[i] = a[x]
		if old_h.p.size() > 0:
			var b: PackedByteArray = old_h.p[z - rc.position.y]
			for x in b.size():
				paint0[(z * N + rc.position.x) * 4 + x] = b[x]
				paint[(z * N + rc.position.x) * 4 + x] = b[x]
	old_h = {}
	_touch(rc, true, true)


## smooth hill (amount can be negative)
func raise(p: Vector3, r: float, amt: float, dirt := .7, pw := 2.0) -> void:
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
			hs[i] = clampf(hs[i] + amt * k * (1.0 + nz[3].get_noise_2d(x * 2, z * 2) * .35), minf(-18.0, hs[i]), 300.0)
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
				if not cold.has(z * 32 + x):
					cold[z * 32 + x] = G.now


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
				hs[i] = lerpf(hs[i], h0[i], q)
			for c in 4:
				paint[i * 4 + c] = int(lerpf(paint[i * 4 + c], paint0[i * 4 + c] if paint0.size() > 0 else 0, q))
	caves.heal(rc, p, r, k)
	water.calm(p, r, k)
	lava.calm(p, r, k)
	_touch(rc, true, true)


## one tile back towards how it was; q = 1 puts it back exactly, paint and all
func mend(k: int, q: float) -> void:
	for z in TL:
		var i: int = ((k / 32) * TL + z) * N + (k % 32) * TL
		if q >= 1.0:
			for x in TL:
				hs[i] = h0[i]
				paint.encode_u32(i * 4, paint0.decode_u32(i * 4))
				i += 1
		else:
			for x in TL:
				hs[i] = lerpf(hs[i], h0[i], q)
				i += 1
	hd[k] = true
	if q >= 1.0:
		caves.forget(k)
		water.calm(Vector3((k % 32) * 64 + 32 - H, 0, (k / 32) * 64 + 32 - H), 50.0, 1.0)
		lava.calm(Vector3((k % 32) * 64 + 32 - H, 0, (k / 32) * 64 + 32 - H), 50.0, 1.0)
		pd[k] = true
		mod.erase(k)
		cold.erase(k)


## how far a tile is from p
func tile_dist(k: int, p: Vector3) -> float:
	var x := (k % 32) * TL - H
	var z := (k / 32) * TL - H
	return Vector2(maxf(0, maxf(x - p.x, p.x - x - TL)), maxf(0, maxf(z - p.z, p.z - z - TL))).length()


func random_spot(biome: String, rng: RandomNumberGenerator = null) -> Vector3:
	var l: PackedInt32Array = spots[biome]
	for i in 40:
		var c := l[(rng.randi() if rng else randi()) % l.size()]
		var p := Vector3((c % 512) * 4 - H + (rng.randf() if rng else randf()) * 8.0, 0, (c / 512) * 4 - H + (rng.randf() if rng else randf()) * 8.0)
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
	var a := PackedFloat32Array()
	var b := PackedByteArray()
	for z in TL:
		var o: int = ((k / 32) * TL + z) * N + (k % 32) * TL
		a.append_array(hs.slice(o, o + TL))
		b.append_array(paint.slice(o * 4, (o + TL) * 4))
	var d: Dictionary = caves.pack(k)
	var c := var_to_bytes(d) if d.size() > 0 else PackedByteArray()
	var all := a.to_byte_array() + b + c
	var out := PackedByteArray([0, 0, 0, 0])
	out.encode_u32(0, all.size())
	return out + all.compress(FileAccess.COMPRESSION_ZSTD)


const MOST := 7000000    # more than any piece of land can weigh


func tile_in(k: int, z_: PackedByteArray) -> void:
	var size := z_.decode_u32(0) if z_.size() > 8 else 0
	if k < 0 or k > 1023 or size < TL * TL * 8 or size > MOST:
		return
	var raw := z_.slice(4).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size:
		return
	for z in TL:
		var i: int = ((k / 32) * TL + z) * N + (k % 32) * TL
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
