extends Node3D
## Water that runs, and lava that creeps: the same thing with other numbers. The graphics card keeps the depth of every square metre of the island and moves it
## about in a square around you; a small patch of the result comes back so that people can swim in it.
const N := 8192
const H := 4096.0
const WN := 2048            # what the card has of it, see terrain.gd
const WIN := 512
const NEAR := 96             # the patch that comes back
const DRY := -99.0
var T = null
var rd: RenderingDevice
var sh: RID
var pipe: RID
var uset: RID
var smp: RID
var bed: RID
var first: RID
var deep: RID
var pipes: RID
var flow: RID
var over: RID
var back: RID
var org := Vector2i.ZERO
var todo := []               # pours and pushes for the next frame
var acc := 0.0
var asked := false
var ask_t := 0
var ask_at := Vector2i.ZERO
var got := PackedByteArray()
var got_at := Vector2i.ZERO
var meshes := []
var ms := 0.0
var hot := false             # this one is lava
var other = null
var lakes := []              # [x, z, reach, height] of every place where lava wells up
var rest := {}               # and every square metre of them
var rest_t := {}             # the same, tile by tile
var blank := PackedByteArray()
var full := {}               # tiles of the card with some of it
var fresh := []              # tiles that have just arrived
var lvl: RID                 # how high lakes and streams stand
var live := {}               # places lava has been brought to: 64 m tile -> when
var on := true
var hiss := 0.0
var spouts := []             # where streams come down a step. The water there is set going before anybody sees it
var warm := {}               # which of them has been running for how many turns
const WARM := 420


func setup(t) -> void:
	T = t
	rd = T.rd
	if hot:
		_springs()
	_surface()
	if rd == null:
		return
	var U := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var none := PackedByteArray()
	if hot:
		bed = other.bed
		lvl = other.lvl
		first = T._tex(WN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, none, "")
		var a := PackedFloat32Array()
		a.resize(T.TL * T.TL)
		a.fill(-999.0)
		blank = a.to_byte_array()
	else:
		bed = T._tex(WN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, none, "bedmap")
		lvl = T._tex(WN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, T.lv.to_byte_array(), "lvlmap", 3072)
	deep = _tex(WN, RenderingDevice.DATA_FORMAT_R32_SFLOAT, U)
	pipes = _tex(WN, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, U)
	flow = _tex(WN, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, U)
	over = _tex(WN, RenderingDevice.DATA_FORMAT_R8_UNORM, U)
	back = _tex(NEAR, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, U)
	var g := Texture2DRD.new()
	g.texture_rd_rid = flow
	T.keep.append(g)
	RenderingServer.global_shader_parameter_set("lavamap" if hot else "flowmap", g)
	for q in [deep, pipes, flow, over]:
		rd.texture_clear(q, Color(0, 0, 0, 0), 0, 1, 0, 1)
	sh = rd.shader_create_from_spirv(load("res://shaders/flow.glsl").get_spirv())
	pipe = rd.compute_pipeline_create(sh)
	var ss := RDSamplerState.new()
	smp = rd.sampler_create(ss)


## once both are there
func link() -> void:
	if rd == null:
		return
	var us := []
	for i in 10:
		var u := RDUniform.new()
		u.binding = i
		if i < 3 or i > 5 and i < 9:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			u.add_id(smp)
			u.add_id([bed, T.ptex, first if hot else lvl, null, null, null, other.deep, T.mtex, T.htex][i])
		else:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
			u.add_id(over if i == 9 else [deep, pipes, flow][i - 3])
		us.append(u)
	uset = rd.uniform_set_create(us, sh, 0)


func _tex(size: int, fmt: int, usage: int) -> RID:
	var f := RDTextureFormat.new()
	f.width = size
	f.height = size
	f.format = fmt
	f.usage_bits = usage
	return rd.texture_create(f, RDTextureView.new(), [])


func _exit_tree() -> void:
	if rd:
		for r in [uset, pipe, sh, smp, RID() if hot else bed, RID() if hot else lvl, first, deep, pipes, flow, over, back]:
			if r.is_valid() and (r != uset or rd.uniform_set_is_valid(r)):   # it goes when the first of the textures in it does
				rd.free_rid(r)


## somebody has made a pool since then
func relevel() -> void:
	if rd and not hot:
		rd.texture_update(lvl, 0, T.lv.to_byte_array())


# ------------------------------------------------------------ asking about it
func _at(x: float, z: float) -> int:
	var i := roundi(x + H) - got_at.x
	var j := roundi(z + H) - got_at.y
	return (j * NEAR + i) * 8 if got.size() > 0 and i >= 0 and j >= 0 and i < NEAR and j < NEAR else -1


## how high the water stands here. DRY where there is none
func level(x: float, z: float) -> float:
	if z < T.MZ1 and T.on_moon(x, z):
		return DRY if hot or T.aloft else 0.0
	var o := _at(x, z)
	if o >= 0:
		var d := got.decode_half(o + 6)
		return T.caves.floor_(x, z) + d if d > .05 else DRY
	var i: int = clampi(roundi(z + H), 0, T.NZ - 1) * N + clampi(roundi(x + H), 0, N - 1)
	if hot:
		return rest[i] if rest.has(i) and T.hs[i] < rest[i] - .05 else DRY
	var l := stands(x, z)
	return l if T.hs[i] < l and T.first(i) < l else DRY


## how high it stands in this lake, this stream or the sea when nobody has touched it
func stands(x: float, z: float) -> float:
	var l: float = T.lv[clampi(int((z + H) * .25), 0, 3071) * 2048 + clampi(int((x + H) * .25), 0, 2047)]
	return l if l > -900.0 else 0.0


## which way it runs, and how fast
func current(x: float, z: float) -> Vector3:
	var o := _at(x, z)
	return Vector3(got.decode_half(o), 0, got.decode_half(o + 2)) if o >= 0 else Vector3.ZERO


# ------------------------------------------------------------ changing it
func pour(p: Vector3, r: float, amount: float, push := Vector3.ZERO, out := 0.0) -> void:
	if hot and amount > 0:
		live[Vector2i(int(p.x) >> 6, int(p.z) >> 6)] = G.now
	if rd and todo.size() < 200:
		todo.append([3, p, clampf(r, 1.0, 80.0), clampf(amount, -30.0, 30.0), push.limit_length(20), out])


## time magic
func calm(p: Vector3, r: float, k: float) -> void:
	if rd:
		todo.append([4, p, r, k, Vector3.ZERO, 0.0])


func reset() -> void:
	todo.clear()
	live.clear()
	if rd:
		fresh.clear()
		fresh.append(Rect2i(T.wx * T.TL, T.wz * T.TL, WN, WN))
	got = PackedByteArray()


## the card gets a new part of the land. by: its heights, already wrapped round
func refill(by: PackedByteArray) -> void:
	if rd == null:
		return
	if hot:
		rd.texture_clear(first, Color(-999, 0, 0, 0), 0, 1, 0, 1)
		full.clear()
		for k in rest_t:
			if T.has_tile(k):
				_well(k)
	else:
		rd.texture_update(bed, 0, by)
		var c = T.caves
		var seen := {}
		for t in c.bot:
			var k: int = (t >> 11) * 128 + ((t & 511) >> 2)
			if not seen.has(k) and T.has_tile(k):
				seen[k] = true
				ground(k, T._tile(T.hs, k))
	fresh.clear()
	fresh.append(Rect2i(T.wx * T.TL, T.wz * T.TL, WN, WN))
	got = PackedByteArray()


func arrive(l: Array) -> void:
	for k in l:
		if hot:
			_well(k)
		fresh.append(Rect2i(k % 128 * 64, k / 128 * 64, 64, 64))


func _well(k: int) -> void:
	var s := (k / 128 & 31) * 32 + (k % 128 & 31)
	if rest_t.has(k):
		T._send(k, rest_t[k].to_byte_array(), T.hst, first)
		full[s] = true
	elif full.has(s):
		T._send(k, blank, T.hst, first)
		full.erase(s)


## the ground of a 64 m tile changed. In a tunnel the water sees its floor, not the mountain on top
func ground(k: int, b: PackedFloat32Array) -> void:
	var c = T.caves
	if c.bot.size() > 0:
		for z in 4:
			for x in 4:
				var t: int = ((k / 128) * 4 + z) << 9 | ((k % 128) * 4 + x)
				if c.bot.has(t) and c.top.has(t):
					var f: PackedFloat32Array = c.bot[t]
					for j in 16:
						for i in 16:
							b[(z * 16 + j) * 64 + x * 16 + i] = f[j << 4 | i]
	T._send(k, b.to_byte_array(), T.hst, bed)


func _run(cl: int, o: Vector2i, s: Vector2i, mode: int, dt: float, p := Vector4.ZERO, v := Vector4.ZERO) -> void:
	var b := PackedInt32Array([o.x, o.y, s.x, s.y, mode]).to_byte_array()
	b.append_array(PackedFloat32Array([dt, G.now, float(hot), p.x, p.y, p.z, p.w, v.x, v.y, v.z, v.w]).to_byte_array())
	rd.compute_list_set_push_constant(cl, b, b.size())
	rd.compute_list_dispatch(cl, (s.x + 15) / 16, (s.y + 15) / 16, 1)
	rd.compute_list_add_barrier(cl)


func _process(dt: float) -> void:
	var at: Vector3 = G.player.global_position if G.player else Vector3.ZERO
	var c := Vector2i(roundi(at.x + H), roundi(at.z + H))
	for m in meshes:   # the surface comes along, in whole steps, so that it never swims against the land
		var s: float = m.get_meta("step") * 4.0
		m.position = Vector3(roundf(at.x / s) * s, 0, roundf(at.z / s) * s)
	if hot:
		on = _near(at)
		for m in meshes:
			m.visible = on and rd != null
		if not on and todo.is_empty():
			got = PackedByteArray()
			return
		_touching(at, dt)
	RenderingServer.global_shader_parameter_set("pool_at", Vector3(roundf(at.x / 16.0) * 16.0, 0, roundf(at.z / 16.0) * 16.0))
	if rd == null:
		return
	var w0 := Vector2i(T.wx + 1, T.wz + 1) * 64
	org = Vector2i(clampi((c.x >> 4 << 4) - WIN / 2, w0.x, w0.x + WN - 128 - WIN), clampi((c.y >> 4 << 4) - WIN / 2, w0.y, w0.y + WN - 128 - WIN))
	var st := 1 / 30.0 if hot else 1 / 60.0
	acc = minf(acc + dt * G.ts, .05)
	if acc >= st or todo.size() > 0 or fresh.size() > 0:
		var cl := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(cl, pipe)
		rd.compute_list_bind_uniform_set(cl, uset, 0)
		for q in fresh:
			_run(cl, q.position, q.size, 4, 0.0, Vector4(0, 0, 9999, 1))
			for i in warm.keys():
				if Rect2(q).grow(60).has_point(Vector2(spouts[i].x + H, spouts[i].z + H)):
					warm.erase(i)
		fresh.clear()
		for q in todo:
			var r := ceili(q[2]) + 1
			var w1 := w0 + Vector2i.ONE * (WN - 128)
			var o := Vector2i(clampi(int(q[1].x + H) - r, w0.x, w1.x), clampi(int(q[1].z + H) - r, w0.y, w1.y))
			var e := Vector2i(clampi(int(q[1].x + H) + r + 1, w0.x, w1.x), clampi(int(q[1].z + H) + r + 1, w0.y, w1.y))
			if e.x <= o.x or e.y <= o.y:
				continue
			_run(cl, o, e - o, q[0], 0.0, Vector4(q[1].x + H, q[1].z + H, q[2], q[3]), Vector4(q[4].x, q[4].z, q[5], 0))
		todo.clear()
		while acc >= st:
			acc -= st
			_run(cl, org, Vector2i(WIN, WIN), 1, st)
			_run(cl, org, Vector2i(WIN, WIN), 2, st)
			_run(cl, org, Vector2i(WIN, WIN), 5, st)
		if not hot:
			_warm_up(cl, c, w0, st)
		rd.compute_list_end()
	if asked and Time.get_ticks_msec() - ask_t > 1500:      # an answer that got lost must not freeze the water for good
		asked = false
	if not asked:
		asked = true
		ask_t = Time.get_ticks_msec()
		ask_at = Vector2i(clampi(c.x - NEAR / 2, w0.x, w0.x + WN - 128 - NEAR), clampi(c.y - NEAR / 2, w0.y, w0.y + WN - 128 - NEAR))
		var a := Vector2i(ask_at.x & (WN - 1), ask_at.y & (WN - 1))      # the picture wraps round, a copy does not
		var one := Vector2i(mini(NEAR, WN - a.x), mini(NEAR, WN - a.y))
		for q in [[0, one.x, 0, one.y], [one.x, NEAR, 0, one.y], [0, one.x, one.y, NEAR], [one.x, NEAR, one.y, NEAR]]:
			if q[1] > q[0] and q[3] > q[2]:
				rd.texture_copy(flow, back, Vector3((a.x + q[0]) & (WN - 1), (a.y + q[2]) & (WN - 1), 0), Vector3(q[0], q[2], 0), Vector3(q[1] - q[0], q[3] - q[2], 1), 0, 0, 0, 0)
		rd.texture_get_data_async(back, 0, _came)


## a stream on a staircase needs a few seconds to find its way down. It gets them while you are still on your way, and all at once if you drop out of the sky
func _warm_up(cl: int, c: Vector2i, w0: Vector2i, st: float) -> void:
	var best := -1
	var bd := 900.0
	for i in spouts.size():
		if warm.get(i, 0) >= WARM:
			continue
		var d := Vector2(spouts[i].x + H - c.x, spouts[i].z + H - c.y).length()
		if d < bd:
			var o := Vector2i(int(spouts[i].x + H), int(spouts[i].z + H)) - Vector2i(64, 64)
			if o.x >= w0.x and o.y >= w0.y and o.x + 128 <= w0.x + WN - 128 and o.y + 128 <= w0.y + WN - 128:
				bd = d
				best = i
	if best < 0:
		return
	var a := Vector2i(int(spouts[best].x + H), int(spouts[best].z + H)) - Vector2i(64, 64)
	var many := 14 if bd < 270.0 else 5
	for k in many:
		_run(cl, a, Vector2i(128, 128), 1, st)
		_run(cl, a, Vector2i(128, 128), 2, st)
		_run(cl, a, Vector2i(128, 128), 5, st)
	for i in spouts.size():      # those next to it had their share
		if absf(spouts[i].x - spouts[best].x) < 44 and absf(spouts[i].z - spouts[best].z) < 44:
			warm[i] = warm.get(i, 0) + many


func _came(b: PackedByteArray) -> void:
	if hot and not on:
		asked = false
		return
	got = b
	got_at = ask_at
	asked = false


# ------------------------------------------------------------ what you see
## fine close by, coarser around that. Beyond, the flat sea takes over
func _surface() -> void:
	for q in [[0, 96, 1], [96, 252, 3]]:
		var m := MeshInstance3D.new()
		m.mesh = _grid(q[0], q[1], q[2])
		m.material_override = G.shader_mat("lava" if hot else "pool", {"step_": float(q[2])})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-260, -60, -260), Vector3(520, 550, 520))
		m.set_meta("step", q[2])
		m.visible = rd != null
		add_child(m)
		meshes.append(m)


func _grid(hole: int, half: int, step: int) -> ArrayMesh:
	var n := half * 2 / step
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for z in n + 1:
		for x in n + 1:
			v.append(Vector3(x * step - half, 0, z * step - half))
	var keep := hole - 12
	for z in n:
		for x in n:
			var a := v[z * (n + 1) + x]
			if hole > 0 and a.x >= -keep and a.x + step <= keep and a.z >= -keep and a.z + step <= keep:
				continue
			var i := z * (n + 1) + x
			ix.append_array([i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# ------------------------------------------------------------ lava
## fills every bowl as far as it goes without running over
func _springs() -> void:
	var l: Array = [T.info.lava] + T.info.pools
	for q in l:
		var c := Vector2i(int(q[0] + H), int(q[1] + H))
		var low := c
		var r := int(q[2])
		for z in range(-r, r + 1):
			for x in range(-r, r + 1):
				if x * x + z * z < r * r and T.hs[(c.y + z) * N + c.x + x] < T.hs[low.y * N + low.x]:
					low = c + Vector2i(x, z)
		var top: float = q[3]
		while top > T.hs[low.y * N + low.x] + .5:
			var seen := {low: true}
			var st := [low]
			var far := 0.0
			while st.size() > 0 and far < r * 2.4 + 4:
				var p: Vector2i = st.pop_back()
				far = maxf(far, Vector2(p - c).length())
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n: Vector2i = p + d
					if not seen.has(n) and T.hs[n.y * N + n.x] < top + .3:
						seen[n] = true
						st.append(n)
			if far < r * 2.4 + 4:
				for p in seen:
					if T.hs[p.y * N + p.x] < top:
						rest[p.y * N + p.x] = top
				lakes.append([q[0], q[1], far + 2.0, top])
				break
			top -= .25
	for i in rest:
		var x: int = i & (N - 1)
		var z: int = i >> 13
		var k := (z >> 6) * 128 + (x >> 6)
		if not rest_t.has(k):
			var a := PackedFloat32Array()
			a.resize(4096)
			a.fill(-999.0)
			rest_t[k] = a
		rest_t[k][(z & 63) << 6 | (x & 63)] = rest[i]


## is there any of it close enough to matter?
func _near(at: Vector3) -> bool:
	for q in lakes:
		if absf(q[0] - at.x) < 330 and absf(q[1] - at.z) < 330:
			return true
	for k in live.keys():
		if G.now - live[k] > 240.0:
			live.erase(k)
		elif absf(k.x * 64 + 32 - at.x) < 330 and absf(k.y * 64 + 32 - at.z) < 330:
			return true
	return false


## what it runs into: water boils off, and wood catches fire
func _touching(at: Vector3, dt: float) -> void:
	hiss -= dt
	if hiss > 0 or got.is_empty() or G.world == null:
		return
	hiss = .15
	var n := 0
	var burnt := 0
	for i in 90:
		var x := at.x + randf_range(-44, 44)
		var z := at.z + randf_range(-44, 44)
		var y := level(x, z)
		if y < -90:
			continue
		var c: int = roundi(z + H) * N + roundi(x + H)
		if burnt < 3 and T.paint[c * 4] < 120 and not rest.has(c):   # what it has been over stays black
			burnt += 1
			T.daub_(Vector3(x, y, z), 3.0, 0, .8)
		if other.level(x, z) > -90:
			G.fx.puffs(Vector3(x, y + .5, z), 1.8, "water", 3, 1.9, Color(.90, .93, .96), 3.0, -.6)
			n += 1
			if n == 1:
				Sfx.at("fire", Vector3(x, y, z), -4, 1.5)
			if n > 3:
				break
	for e in G.world.near(at + Vector3(randf_range(-32, 32), 0, randf_range(-32, 32)), 14.0):
		if e.on and level(e.p.x, e.p.z) > e.p.y + .15 and not rest.has(roundi(e.p.z + H) * N + roundi(e.p.x + H)):
			G.world.fire.ignite(e)
