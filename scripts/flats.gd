extends Node3D
## Photographs of everything that stands still, for looking at it from far away. They are taken once, while the title is up:
## each kind of tree, rock and thing, and each single house, from eight sides, from the ground and from above.
const PAGE := 2048
const TILL := 0.0             # so far beyond the detailed ones the plain shapes still go on. Not at all: they have no leaves
const ELEV := [.12, .90]
const NOT := ["reeds", "c_wheat", "c_cabbage", "c_pumpkin", "c_corn", "rug", "fence", "campfire", "bones", "seal_door", "cask_door", "lantern", "sign", "banner"]
var mat: ShaderMaterial       # near and middling
var mat_far: ShaderMaterial   # on the horizon
var quad: QuadMesh
var quad_far: QuadMesh
var ready_ := false
var facts := PackedFloat32Array()
var ids := {}                 # kind -> which picture
var pages := []               # [picture, normals] in pieces of 2048
var pen := Vector3i.ZERO      # where the next one goes: x, y, height of this row
var vp: SubViewport
var cam: Camera3D
var bm := {}                  # the materials that hold still for it
var homes: MultiMeshInstance3D
var things: MultiMeshInstance3D
var took := 0
var lap := [0, 0]


func setup() -> void:
	mat = G.shader_mat("flat", {"till": 872.0})
	mat_far = G.shader_mat("flat", {"from": 805.0, "grow": 1.0})
	quad = QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = mat
	quad_far = quad.duplicate()
	quad_far.material = mat_far


func _mat(kind: String, snowy := false) -> ShaderMaterial:
	var k := kind + ("*" if snowy else "")
	if not bm.has(k):
		var m: ShaderMaterial
		match kind:
			"leaf": m = G.shader_mat("leaf", {"lod": 0.0, "sway": 0.0})
			"leafcore": m = G.shader_mat("prop", {"rim": 0.0, "leafy": 1.0})
			"glow": m = G.shader_mat("prop", {"rim": 0.0, "emit": 1.0})
			"rock": m = G.shader_mat("prop", {"rim": 0.0, "rocky": 1.0, "plain": 1.0})
			"mesa": m = G.shader_mat("prop", {"rim": 0.0, "rocky": 2.0})
			"town": m = G.shader_mat("town", {"rim": 0.0})
			_: m = G.shader_mat("prop", {"rim": 0.0})
		m.set_shader_parameter("snowed", 1.0 if snowy else -1.0)
		bm[k] = m
	return bm[k]


## one of a kind, standing still
func _thing(k: String) -> Node3D:
	var n := MeshInstance3D.new()
	n.mesh = G.mesh(k)
	for i in n.mesh.get_surface_count():
		var om: Material = n.mesh.surface_get_material(i)
		var kd := "toon"
		for q in ["leafcore", "leaf", "glow"]:
			if om == G.kind_mat(q) or om != null and om.resource_name.split(".")[0] == q:
				kd = q
				break
		if kd == "toon" and k.begins_with("redrock"):
			kd = "mesa"
		elif kd == "toon" and (k.begins_with("rock_") or k.begins_with("crag")):
			kd = "rock"
		n.set_surface_override_material(i, _mat(kd))
	return n


## this very house
func _home(b: Dictionary, c: Vector3) -> Node3D:
	var n := Node3D.new()
	var l := []
	if b.has("fm"):
		l.append([b.fm, "town"])
	for k in b.mm:
		if k in G.world.B.WHOLE:
			l.append([b.mm[k].multimesh, "toon"])
	for q in l:
		var m := MultiMeshInstance3D.new()
		m.multimesh = q[0]
		m.material_override = _mat(q[1], G.terrain.snowy(b.p.x, b.p.z))
		m.position = -c
		m.custom_aabb = AABB(c - Vector3.ONE * 200, Vector3.ONE * 400)
		n.add_child(m)
	return n


func bake() -> void:
	if ready_ or DisplayServer.get_name() == "headless" or "flat=0" in OS.get_cmdline_user_args():
		return
	var t0 := Time.get_ticks_msec()
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 1200.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	vp.add_child(cam)
	cam.make_current()
	# what there is to photograph
	var W = G.world
	var jobs := []
	for i in W.kinds.size():
		var k: String = W.kinds[i]
		var t: Array = W.TREE[k]
		var bb: AABB = G.prop_aabb(k)
		if k in NOT or bb.get_longest_axis_size() * t[1] < 1.1:
			continue
		var R := maxf(Vector2(bb.position.x, bb.position.z).length(), Vector2(bb.end.x, bb.end.z).length()) * .86
		R = maxf(R, maxf(maxf(absf(bb.position.x), absf(bb.end.x)), maxf(absf(bb.position.z), absf(bb.end.z))))
		var cy := bb.get_center().y
		jobs.append({"k": k, "R": R, "hy": bb.size.y * .5, "c": Vector3(0, cy, 0), "from": float(t[3]) + (TILL if t[4] == 1 else 0.0), "rock": 1.0 if k.begins_with("rock_") or k.begins_with("crag") else 0.0, "px": 128 if t[4] == 1 or bb.get_longest_axis_size() * t[1] > 13 else 64})
	for b in W.B.list:
		if b.alive < b.pc.size() or b.pc.size() < 12 or b.pc[0].k in ["m_hedge", "m_rack", "m_jar"] or not b.has("fn") or b.fn.visibility_range_end <= 0.0:
			continue
		var box: AABB = b.fn.custom_aabb.grow(-1.7)
		jobs.append({"b": b, "R": Vector2(box.size.x, box.size.z).length() * .5, "hy": box.size.y * .5, "c": box.get_center(), "from": 210.0 + box.get_longest_axis_size(), "rock": 0.0, "px": 48 if box.get_longest_axis_size() < 17 else (64 if box.get_longest_axis_size() < 25 else 96)})
	facts.resize((jobs.size() + 1) * 8)
	var by := {}
	for i in jobs.size():
		var j: Dictionary = jobs[i]
		j["id"] = i + 1
		var H := 0.0
		for e in ELEV:
			H = maxf(H, maxf(j.R, j.hy * cos(e) + j.R * sin(e) * .8))
		var cl := ceili(log(H * 1.04) / log(1.24))       # those about as large as each other go on one sheet
		j["H"] = pow(1.24, cl)
		var key := Vector2i(cl, j.px)
		if not by.has(key):
			by[key] = []
		by[key].append(j)
	var key_ := _key(jobs)
	if _load(key_, jobs):
		vp.queue_free()
		return
	for key in by:
		var l: Array = by[key]
		var nx = PAGE / (key.y * 8)
		var most: int = nx * mini(20, PAGE / key.y)
		for a in range(0, l.size(), most):
			await _sheet(l.slice(a, a + most), key.y, nx)
	vp.queue_free()
	var t1 := Time.get_ticks_msec()
	var im := [[], []]
	for p in pages:
		for i in 2:
			im[i].append(p[i])
	var both: Array = im[0] + im[1]
	var job := WorkerThreadPool.add_group_task(func(i: int):
		both[i].generate_mipmaps()
		both[i].compress(Image.COMPRESS_S3TC), both.size(), 3)
	while not WorkerThreadPool.is_group_task_completed(job):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(job)
	var t2 := Time.get_ticks_msec()
	_save(key_, both)
	_wear(im, jobs)
	var n := pages.size()
	pages.clear()
	took = Time.get_ticks_msec() - t0
	if G.test or G.shot:
		print("   flats: %d pictures on %d pages in %d ms: %d shots (%d ms, %d of it to fetch them), %d ms to pack" % [jobs.size(), n, took, lap[1], t1 - t0, -lap[0] / 1000, t2 - t1])


## the album is kept, so that next time nobody has to hold still. It is for this version of the world only
func _key(jobs: Array) -> String:
	var s := "%s/%s/" % [ProjectSettings.get_setting("application/config/version", ""), Engine.get_version_info().string]
	for j in jobs:
		s += "%s,%.2f,%s,%d;" % [j.get("k", ""), j.H, j.c, j.px]
	if OS.has_feature("editor"):
		var t := 0
		for d in ["res://models", "res://shaders", "res://scripts"]:
			for f in DirAccess.get_files_at(d):
				t = maxi(t, FileAccess.get_modified_time(d + "/" + f))
		s += str(t)
	else:
		s += str(FileAccess.get_modified_time(OS.get_executable_path()))
	return s.md5_text()


func _save(key: String, all: Array) -> void:
	var f := FileAccess.open_compressed("user://album.bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_line(key)
	f.store_32(all.size())
	f.store_32(all[0].get_format())
	f.store_buffer(facts.to_byte_array())
	for q in all:
		f.store_32(q.get_data().size())
		f.store_buffer(q.get_data())


func _load(key: String, jobs: Array) -> bool:
	var f := FileAccess.open_compressed("user://album.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null or f.get_line() != key:
		return false
	var t0 := Time.get_ticks_msec()
	var n := f.get_32()
	var fo := f.get_32()
	facts = f.get_buffer(facts.size() * 4).to_float32_array()
	var im := [[], []]
	for i in n:
		var b := f.get_buffer(f.get_32())
		var q := Image.create_from_data(PAGE, PAGE, true, fo, b)
		if q == null or q.is_empty():
			return false
		im[i * 2 / n].append(q)
	_wear(im, jobs)
	took = Time.get_ticks_msec() - t0
	if G.test or G.shot:
		print("   flats: from the album in %d ms" % took)
	return true


func _wear(im: Array, jobs: Array) -> void:
	for i in 2:
		var ta := Texture2DArray.new()
		ta.create_from_images(im[i])
		for m in [mat, mat_far]:
			m.set_shader_parameter(["shots", "norms"][i], ta)
	var fi := ImageTexture.create_from_image(Image.create_from_data(2, jobs.size() + 1, false, Image.FORMAT_RGBAF, facts.to_byte_array()))
	for m in [mat, mat_far]:
		m.set_shader_parameter("facts", fi)
	for j in jobs:
		if j.has("k"):
			ids[j.k] = j.id
	ready_ = true
	_hang(jobs.filter(func(j): return j.has("b")))


## one sheet of them, all to the same scale: what they look like, then which way everything faces
func _sheet(l: Array, px: int, nx: int) -> void:
	var ny := ceili(l.size() / float(nx))
	var H: float = l[0].H
	vp.size = Vector2i(nx * 8 * px, ny * px)
	cam.size = ny * 2.0 * H
	for j in l:      # a place for each
		if pages.is_empty() or pen.x + 8 * px > PAGE:
			pen = Vector3i(0, pen.y + pen.z, 0)
		if pages.is_empty() or pen.y + 2 * px > PAGE:
			pages.append([Image.create_empty(PAGE, PAGE, false, Image.FORMAT_RGBA8), Image.create_empty(PAGE, PAGE, false, Image.FORMAT_RGBA8)])
			pen = Vector3i.ZERO
		j["at"] = Vector2i(pen.x, pen.y)
		var o: int = j.id * 8
		var f := [pages.size() - 1, pen.x / float(PAGE), pen.y / float(PAGE), px / float(PAGE), H, j.c.y if j.has("k") else 0.0, j.from, j.rock]
		for i in 8:
			facts[o + i] = f[i]
		j["page"] = pages.size() - 1
		pen.x += 8 * px
		pen.z = maxi(pen.z, 2 * px)
	for e in 2:
		var el: float = ELEV[e]
		var up := Vector3(0, cos(el), -sin(el))
		var back := Vector3(0, sin(el), cos(el))
		cam.transform = Transform3D(Basis(Vector3.RIGHT, up, back), back * 500.0)
		var all := Node3D.new()
		vp.add_child(all)
		for i in l.size():
			for a in 8:
				var n: Node3D = _thing(l[i].k) if l[i].has("k") else _home(l[i].b, l[i].c)
				var hold := Node3D.new()
				hold.transform = Transform3D(Basis(Vector3.UP, -a * PI / 4), Vector3.RIGHT * ((i % nx) * 8 + a + .5 - nx * 4.0) * 2.0 * H + up * (ny * .5 - i / nx - .5) * 2.0 * H)
				if l[i].has("k"):
					n.position = -l[i].c
				hold.add_child(n)
				all.add_child(hold)
		for s in 2:
			for m in bm.values():
				m.set_shader_parameter("bake", 1.0 + s)
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			lap[0] += Time.get_ticks_usec()
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			lap[0] -= Time.get_ticks_usec()
			lap[1] += 1
			for i in l.size():
				pages[l[i].page][s].blit_rect(im, Rect2i((i % nx) * 8 * px, (i / nx) * px, 8 * px, px), l[i].at + Vector2i(0, e * px))
		all.queue_free()


## from now on they are what one sees out there
func _hang(l: Array) -> void:
	var more: Array = G.world.B.row.pictures(l)
	homes = _many(l.size() + more.size())
	for i in more.size():
		var z: Array = more[i]
		z[0]["pic"] = l.size() + i
		z[0]["px"] = z[1]
		homes.multimesh.set_instance_transform(l.size() + i, z[1] if B_up(z[0]) else Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(0, -900, 0)))
		homes.multimesh.set_instance_custom_data(l.size() + i, Color(0, 0, z[2], z[3]))
	for i in l.size():
		var b: Dictionary = l[i].b
		b["pic"] = i
		b["far"] = b.fn.visibility_range_end
		homes.multimesh.set_instance_transform(i, Transform3D(Basis(), l[i].c))
		homes.multimesh.set_instance_custom_data(i, Color(0, 0, l[i].id, l[i].from))
		for n in _whole(b):
			var mid_: Vector3 = n.custom_aabb.get_center() if n.custom_aabb.size.length() > .1 else n.get_aabb().get_center()
			n.visibility_range_end = l[i].from + 3.0 + (n.global_transform * mid_).distance_to(l[i].c)      # each part counts from its own middle; none of them leaves before the picture is there
		if b.alive < b.pc.size():
			worn(b)
	var W = G.world
	var t := []
	for e in W.props:
		if ids.has(e.k):
			e["pic"] = t.size()
			t.append(e)
	things = _many(t.size())
	for e in t:
		thing(e)
	for k in G.mats:
		if String(k).begins_with("pm_") and G.mats[k] is ShaderMaterial:
			G.mats[k].set_shader_parameter("till", absf(float(String(k).get_slice("_", String(k).get_slice_count("_") - 1))) + TILL)
	W.flat_now()


func _whole(b: Dictionary) -> Array:
	var out := [b.fn]
	for k in b.mm:
		if k in G.world.B.WHOLE:
			out.append(b.mm[k])
	return out


func _many(n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad.duplicate()
	mm.mesh.material = mat.duplicate()
	mm.mesh.material.set_shader_parameter("till", 1e9)
	mm.instance_count = n
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3(-4400, -200, -4400), Vector3(8800, 1400, 12900))
	add_child(o)
	return o


func thing(e: Dictionary) -> void:
	if not e.has("pic"):
		return
	things.multimesh.set_instance_transform(e.pic, G.world._xf(e))
	things.multimesh.set_instance_custom_data(e.pic, Color(e.get("ch", 0.0), e.get("em", 0.0), ids[e.k], 0))


func B_up(b: Dictionary) -> bool:
	return G.world.B.row.up(b) and (b.has("nap") or b.alive == b.pc.size())


## it is no longer the house in the picture
func worn(b: Dictionary) -> void:
	if not b.has("pic"):
		return
	if not b.has("far"):
		b["far"] = 900.0
	homes.multimesh.set_instance_transform(b.pic, Transform3D(Basis.from_scale(Vector3.ONE * .0001), Vector3(b.p.x, -900, b.p.z)))
	for n in _whole(b):
		n.visibility_range_end = b.far
	b.erase("pic")
