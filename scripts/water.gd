extends Node3D
## Water that runs. The graphics card keeps the depth of every square metre of the island and moves it
## about in a square around you; a small patch of the result comes back so that people can swim in it.
const N := 2048
const H := 1024.0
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
var back: RID
var org := Vector2i.ZERO
var todo := []               # pours and pushes for the next frame
var acc := 0.0
var asked := false
var ask_at := Vector2i.ZERO
var got := PackedByteArray()
var got_at := Vector2i.ZERO
var meshes := []
var ms := 0.0


func setup(t) -> void:
	T = t
	rd = T.rd
	_surface()
	if rd == null:
		return
	var U := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var by: PackedByteArray = T.hs.to_byte_array()
	bed = T._tex(N, RenderingDevice.DATA_FORMAT_R32_SFLOAT, by, "bedmap")
	first = T._tex(N, RenderingDevice.DATA_FORMAT_R32_SFLOAT, by, "")
	deep = _tex(N, RenderingDevice.DATA_FORMAT_R32_SFLOAT, U)
	pipes = _tex(N, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, U)
	flow = _tex(N, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, U)
	back = _tex(NEAR, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, U)
	var g := Texture2DRD.new()
	g.texture_rd_rid = flow
	T.keep.append(g)
	RenderingServer.global_shader_parameter_set("flowmap", g)
	for q in [deep, pipes, flow]:
		rd.texture_clear(q, Color(0, 0, 0, 0), 0, 1, 0, 1)
	sh = rd.shader_create_from_spirv(load("res://shaders/flow.glsl").get_spirv())
	pipe = rd.compute_pipeline_create(sh)
	var ss := RDSamplerState.new()
	smp = rd.sampler_create(ss)
	var us := []
	for i in 6:
		var u := RDUniform.new()
		u.binding = i
		if i < 3:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
			u.add_id(smp)
			u.add_id([bed, T.ptex, first][i])
		else:
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
			u.add_id([deep, pipes, flow][i - 3])
		us.append(u)
	uset = rd.uniform_set_create(us, sh, 0)
	reset()


func _tex(size: int, fmt: int, usage: int) -> RID:
	var f := RDTextureFormat.new()
	f.width = size
	f.height = size
	f.format = fmt
	f.usage_bits = usage
	return rd.texture_create(f, RDTextureView.new(), [])


func _exit_tree() -> void:
	if rd:
		for r in [uset, pipe, sh, smp, bed, first, deep, pipes, flow, back]:
			if r.is_valid():
				rd.free_rid(r)


# ------------------------------------------------------------ asking about it
func _at(x: float, z: float) -> int:
	var i := roundi(x + H) - got_at.x
	var j := roundi(z + H) - got_at.y
	return (j * NEAR + i) * 8 if got.size() > 0 and i >= 0 and j >= 0 and i < NEAR and j < NEAR else -1


## how high the water stands here. DRY where there is none
func level(x: float, z: float) -> float:
	var o := _at(x, z)
	if o >= 0:
		var d := got.decode_half(o + 6)
		return T.caves.floor_(x, z) + d if d > .05 else DRY
	var i: int = clampi(roundi(z + H), 0, N - 1) * N + clampi(roundi(x + H), 0, N - 1)
	if rd == null:
		return 0.0 if T.hs[i] < 0 else DRY
	return 0.0 if T.h0[i] < 0 and T.hs[i] < 0 else DRY


## which way it runs, and how fast
func current(x: float, z: float) -> Vector3:
	var o := _at(x, z)
	return Vector3(got.decode_half(o), 0, got.decode_half(o + 2)) if o >= 0 else Vector3.ZERO


# ------------------------------------------------------------ changing it
func pour(p: Vector3, r: float, amount: float, push := Vector3.ZERO, out := 0.0) -> void:
	if rd and todo.size() < 200:
		todo.append([3, p, clampf(r, 1.0, 80.0), clampf(amount, -30.0, 30.0), push.limit_length(20), out])


## time magic
func calm(p: Vector3, r: float, k: float) -> void:
	if rd:
		todo.append([4, p, r, k, Vector3.ZERO, 0.0])


func reset() -> void:
	todo.clear()
	if rd:
		rd.texture_update(bed, 0, T.hs.to_byte_array())
		todo.append([4, Vector3.ZERO, 9999.0, 1.0, Vector3.ZERO, 0.0])
	got = PackedByteArray()


## the ground of a 64 m tile changed. In a tunnel the water sees its floor, not the mountain on top
func ground(k: int, b: PackedFloat32Array) -> void:
	var c = T.caves
	if c.bot.size() > 0:
		for z in 4:
			for x in 4:
				var t: int = ((k / 32) * 4 + z) << 8 | ((k % 32) * 4 + x)
				if c.bot.has(t) and c.top.has(t):
					var f: PackedFloat32Array = c.bot[t]
					for j in 16:
						for i in 16:
							b[(z * 16 + j) * 64 + x * 16 + i] = f[j << 4 | i]
	T._send(k, b.to_byte_array(), T.hst, bed)


func _run(cl: int, o: Vector2i, s: Vector2i, mode: int, dt: float, p := Vector4.ZERO, v := Vector4.ZERO) -> void:
	var b := PackedInt32Array([o.x, o.y, s.x, s.y, mode]).to_byte_array()
	b.append_array(PackedFloat32Array([dt, G.now, 0.0, p.x, p.y, p.z, p.w, v.x, v.y, v.z, v.w]).to_byte_array())
	rd.compute_list_set_push_constant(cl, b, b.size())
	rd.compute_list_dispatch(cl, (s.x + 15) / 16, (s.y + 15) / 16, 1)
	rd.compute_list_add_barrier(cl)


func _process(dt: float) -> void:
	var at: Vector3 = G.player.global_position if G.player else Vector3.ZERO
	var c := Vector2i(roundi(at.x + H), roundi(at.z + H))
	for m in meshes:   # the surface comes along, in whole steps, so that it never swims against the land
		var s: float = m.get_meta("step") * 4.0
		m.position = Vector3(roundf(at.x / s) * s, 0, roundf(at.z / s) * s)
	RenderingServer.global_shader_parameter_set("pool_at", Vector3(roundf(at.x / 16.0) * 16.0, 0, roundf(at.z / 16.0) * 16.0))
	if rd == null:
		return
	org = Vector2i(clampi((c.x >> 4 << 4) - WIN / 2, 0, N - WIN), clampi((c.y >> 4 << 4) - WIN / 2, 0, N - WIN))
	acc = minf(acc + dt * G.ts, .05)
	if acc >= 1 / 60.0 or todo.size() > 0:
		var cl := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(cl, pipe)
		rd.compute_list_bind_uniform_set(cl, uset, 0)
		for q in todo:
			var r := ceili(q[2]) + 1
			var o := Vector2i(clampi(int(q[1].x + H) - r, 0, N - 1), clampi(int(q[1].z + H) - r, 0, N - 1))
			var e := Vector2i(clampi(int(q[1].x + H) + r + 1, 1, N), clampi(int(q[1].z + H) + r + 1, 1, N))
			_run(cl, o, e - o, q[0], 0.0, Vector4(q[1].x + H, q[1].z + H, q[2], q[3]), Vector4(q[4].x, q[4].z, q[5], 0))
		todo.clear()
		while acc >= 1 / 60.0:
			acc -= 1 / 60.0
			_run(cl, org, Vector2i(WIN, WIN), 1, 1 / 60.0)
			_run(cl, org, Vector2i(WIN, WIN), 2, 1 / 60.0)
			_run(cl, org, Vector2i(WIN, WIN), 5, 1 / 60.0)
		rd.compute_list_end()
	if not asked:
		asked = true
		ask_at = Vector2i(clampi(c.x - NEAR / 2, 0, N - NEAR), clampi(c.y - NEAR / 2, 0, N - NEAR))
		rd.texture_copy(flow, back, Vector3(ask_at.x, ask_at.y, 0), Vector3.ZERO, Vector3(NEAR, NEAR, 1), 0, 0, 0, 0)
		rd.texture_get_data_async(back, 0, _came)


func _came(b: PackedByteArray) -> void:
	got = b
	got_at = ask_at
	asked = false


# ------------------------------------------------------------ what you see
## fine close by, coarser around that. Beyond, the flat sea takes over
func _surface() -> void:
	for q in [[0, 96, 1], [96, 252, 3]]:
		var m := MeshInstance3D.new()
		m.mesh = _grid(q[0], q[1], q[2])
		m.material_override = G.shader_mat("pool", {"step_": float(q[2])})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-260, -30, -260), Vector3(520, 400, 520))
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
