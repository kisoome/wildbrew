extends Node3D
## One look, worn by any number of people at once. The clothes are sewn into a single mesh, every movement is filmed once from a real body into a
## texture, and from then on the graphics card moves them all. Whoever thinks for them (horde.gd) only says where each one goes and what it does.
const BODY := preload("res://scripts/extra.gd")
const LOOK = preload("res://scripts/look.gd")
const ROW := 64
const F := 20              # numbers for each of them, see write()
## name, how fast forwards, how fast up, seconds, pictures, goes round, [states], what the hands do, weapon out
const CLIPS := [
	["idle", 0.0, 0.0, 6.283, 60, true, [], "", false],
	["walk", 3.5, 0.0, 0.0, 24, true, [], "", false],
	["run", 10.0, 0.0, 0.0, 24, true, [], "", false],
	["air", 5.0, -4.0, .9, 14, true, [], "", false],
	["hover", 0.0, 0.0, 2.094, 24, true, ["fly"], "", false],
	["fly", 24.0, 0.0, 1.0, 20, true, ["fly"], "", false],
	["guard", 0.0, 0.0, 3.1416, 32, true, [], "", true],
	["charge", 10.0, 0.0, 0.0, 24, true, [], "", true],
	["hit0", 0.0, 0.0, .30, 11, false, [], "jabR", true],
	["hit1", 0.0, 0.0, .30, 11, false, [], "jabL", true],
	["hit2", 0.0, 0.0, .30, 11, false, [], "kick", true],
	["slash", 0.0, 0.0, .42, 14, false, [], "slash", true]]
var id := 0
var look := {}
var ready_ := false
var clip := {}             # name -> number
var pace := {}             # name -> rounds a second at the speed it was filmed at
var buf := PackedFloat32Array()
var room := 0
var free_ := PackedInt32Array()
var n := 0
var dirty := false
var img: Image
var tex: ImageTexture
var mats := []
var mms := []              # near, middling, far, and the shadows
var ib := []
var bodies := []           # real ones nobody is using
var out := 0               # and how many are out
var tris := []
var sizes := []
var who := []              # place -> whose it is
var cnt := [0, 0, 0, 0, 0, 0]
var since := []
var made := {}
var near := []             # [how far, place] of the nearest few
var eye_ := Vector3.ZERO
var ahead_ := Vector3.FORWARD
var job := -1
var flat_ := false         # there is an album
var met := false
var album
var gild := false          # some of us know how to lose our temper: there will be a second look, in gold
var gold_ = null           # and this is it
var gilt := false          # (this one is)
var flames: MultiMeshInstance3D


func begin(id_: int, l: Dictionary, in_gold := false) -> void:
	gilt = in_gold
	id = id_
	look = l
	top_level = true
	_grow(512)
	_cook()


# ------------------------------------------------------------ places in it
func _grow(to: int) -> void:
	var was := room
	room = to
	buf.resize(room * F)
	who.resize(room)
	for i in range(room - 1, was - 1, -1):
		free_.append(i)
	img = Image.create_from_data(ROW * 5, room / ROW, false, Image.FORMAT_RGBAF, buf.to_byte_array())
	tex = ImageTexture.create_from_image(img)
	for m in mats:
		m.set_shader_parameter("state_tex", tex)
	for k in mms.size():
		_seats(k)
	if flames:
		_burn()
	dirty = true


## room for everybody in every list. Whoever is in one stays in it
func _seats(k: int) -> void:
	var b := PackedFloat32Array()
	b.resize(16)
	b[0] = 1.0; b[5] = 1.0; b[10] = 1.0
	while b.size() < room * 16:
		b.append_array(b)
	b.resize(room * 16)
	var was: PackedFloat32Array = ib[k] if ib[k] != null else PackedFloat32Array()
	for j in cnt[k]:
		b[j * 16 + 12] = was[j * 16 + 12]
	ib[k] = b
	var mm: MultiMesh = mms[k].multimesh
	mm.instance_count = room
	mm.buffer = b
	mm.visible_instance_count = cnt[k]


func enter(c) -> int:
	if free_.is_empty():
		_grow(room * 2)
	var i := free_[free_.size() - 1]
	free_.resize(free_.size() - 1)
	n += 1
	who[i] = c
	buf[i * F + 10] = -.001      # taken, but not to be seen yet
	buf[i * F + 4] = c.global_position.x; buf[i * F + 5] = c.global_position.y; buf[i * F + 6] = c.global_position.z
	_also(i)
	return i


func leave(i: int) -> void:
	buf[i * F + 10] = 0.0
	dirty = true
	who[i] = null
	free_.append(i)
	n -= 1


func hide_(i: int) -> void:
	buf[i * F + 10] = -.001
	dirty = true


## from a to b within T seconds of now, turning as well; ca: what it does (how far in, how fast), cb: what it did before, blended since tb
func write(i: int, now: float, a: Vector3, b: Vector3, T: float, y0: float, y1: float, s: float, ice: float, ca: int, pa: float, ra: float, tb: float, cb: int, pb: float, rb: float, hurt: float) -> void:
	var o := i * F
	buf[o] = a.x; buf[o + 1] = a.y; buf[o + 2] = a.z; buf[o + 3] = now
	buf[o + 4] = b.x; buf[o + 5] = b.y; buf[o + 6] = b.z; buf[o + 7] = T
	buf[o + 8] = y0; buf[o + 9] = y1; buf[o + 10] = s; buf[o + 11] = ice
	buf[o + 12] = ca; buf[o + 13] = pa; buf[o + 14] = ra; buf[o + 15] = tb
	buf[o + 16] = cb; buf[o + 17] = pb; buf[o + 18] = rb; buf[o + 19] = hurt
	dirty = true


func flush(now: float, gold: float) -> void:
	for m in mats:
		m.set_shader_parameter("now_", now)
	if mats.size() > 0 and not gilt:
		mats[0].set_shader_parameter("gold", gold)
	if flames:
		flames.visible = n > 0
	if dirty:
		dirty = false
		img.set_data(ROW * 5, room / ROW, false, Image.FORMAT_RGBAF, buf.to_byte_array())
		tex.update(img)


# ------------------------------------------------------------ who is drawn how well
## how near, and how many at the most: all of it, nearly all, half, plain. After that a picture
const HOW := [[10.0, 12], [22.0, 60], [36.0, 260], [60.0, 900]]
const FLAT := 30.0         # no pictures any nearer than this, however many there are. Except behind your back
const BACK := .12          # (well outside of what can be seen, so that there is time to change them as you turn)
const GOALS := [15000, 7500, 3600, 1300]      # triangles, all told; the last is only ever a shadow
const SHADE := 5           # the list of those with a shadow


## somebody new: into a list at once, whatever the rest are doing
func _also(i: int) -> void:
	if not ready_:
		return
	since.append(i)
	_put(i)


func _put(i: int) -> void:
	var d := Vector3(buf[i * F + 4], buf[i * F + 5], buf[i * F + 6]).distance_to(eye_)
	var k := 0
	while k < 4 and (d > HOW[k][0] or cnt[k] >= HOW[k][1]):
		k += 1
	if k == 4 and (not flat_ or d < FLAT):
		k = 3
	if flat_ and d > 7.0 and (Vector3(buf[i * F + 4], buf[i * F + 5], buf[i * F + 6]) - eye_).dot(ahead_) < d * BACK:
		k = 4
	for z in ([k, SHADE] if k < 4 and cnt[SHADE] < 700 else [k]):
		var g: MultiMeshInstance3D = mms[z]
		if cnt[z] >= room:
			continue
		ib[z][cnt[z] * 16 + 12] = float(i)
		g.multimesh.set_instance_custom_data(cnt[z], Color(i, 0, 0, 0))
		cnt[z] += 1
		g.multimesh.visible_instance_count = cnt[z]
		g.visible = true


## asks for new lists. They are made somewhere else, and are there a moment later
func sort_out(eye: Vector3, ahead: Vector3, rich: float) -> void:
	if not ready_ or job >= 0:
		return
	eye_ = eye
	ahead_ = ahead
	since.clear()
	made = {}
	var b := buf.duplicate()
	var m := made
	var most := [HOW[0][1], int(HOW[1][1] * rich), int(HOW[2][1] * rich), 1 << 20]
	var far := [HOW[0][0], HOW[1][0] * lerpf(.7, 1.0, rich), HOW[2][0] * lerpf(.7, 1.0, rich), lerpf(FLAT, HOW[3][0], (rich - .35) / .65) if flat_ else 1e9]
	var R := room
	var one := PackedFloat32Array(ib[0])
	var dark := int(700 * rich * rich)      # those with a shadow
	job = WorkerThreadPool.add_task(func(): _lists(b, R, eye, most, far, one, m, dark, ahead if flat_ else Vector3.ZERO))


## (elsewhere)
static func _lists(b: PackedFloat32Array, R: int, eye: Vector3, most: Array, far: Array, one: PackedFloat32Array, out_: Dictionary, dark: int, ahead: Vector3) -> void:
	var keys := PackedInt64Array()
	var box := AABB(eye, Vector3.ZERO)
	for i in R:
		var o := i * F
		if b[o + 10] == 0.0:
			continue
		var p := Vector3(b[o + 4], b[o + 5], b[o + 6])
		box = box.expand(p)
		keys.append((int(minf(p.distance_squared_to(eye), 1e6) * 100.0) << 16) | i)
	keys.sort()
	var l := []
	var c := [0, 0, 0, 0, 0, 0]
	for k in 6:
		l.append(one.duplicate())
	var k := 0
	var near := []
	for j in keys.size():
		var i := keys[j] & 0xffff
		var d := sqrt((keys[j] >> 16) * .01)
		if j < 16:
			near.append([d, i])
		while k < 4 and (d > far[k] or c[k] >= most[k]):
			k += 1
		if d > 7.0 and ahead != Vector3.ZERO and (Vector3(b[i * F + 4], b[i * F + 5], b[i * F + 6]) - eye).dot(ahead) < d * BACK:
			l[4][c[4] * 16 + 12] = float(i)
			c[4] += 1
			if d < 14.0 and c[5] < dark:      # its shadow may fall where you are looking
				l[5][c[5] * 16 + 12] = float(i)
				c[5] += 1
			continue
		l[k][c[k] * 16 + 12] = float(i)
		c[k] += 1
		if k < 4 and c[5] < dark:
			l[5][c[5] * 16 + 12] = float(i)
			c[5] += 1
	out_["l"] = l
	out_["c"] = c
	out_["near"] = near
	out_["box"] = box.grow(40.0)


func sorted() -> bool:
	if job < 0 or not WorkerThreadPool.is_task_completed(job):
		return false
	WorkerThreadPool.wait_for_task_completion(job)
	job = -1
	if made.l[0].size() != room * 16:      # it has grown meanwhile
		return false
	near = made.near
	for k in 6:
		var g: MultiMeshInstance3D = mms[k]
		if cnt[k] > 0 or made.c[k] > 0:
			g.multimesh.buffer = made.l[k]
		ib[k] = made.l[k]
		cnt[k] = made.c[k]
		g.multimesh.visible_instance_count = cnt[k]
		g.visible = cnt[k] > 0
		g.custom_aabb = made.box
	for i in since:      # those who came while it was being made
		if who[i] != null:
			_put(i)
	since.clear()
	return true


func _exit_tree() -> void:
	if job >= 0:
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1


# ------------------------------------------------------------ real bodies
func body():
	if bodies.size() > 0:
		var b = bodies.pop_back()
		b.visible = true
		b.dead = false
		b.set_process(true)
		b.kin.set_process(true)
		out += 1
		return b
	out += 1
	return _make()


func _make():
	var b = BODY.new()
	b.id = id
	b.own_look = look
	b.top_level = true
	add_child(b)
	b.setup()
	return b


func give(b) -> void:
	out -= 1
	b.visible = false
	b.mdl.rotation = Vector3(0, b.mdl.rotation.y, 0)
	b.states.clear()
	b.st = {}
	b.cast_t = 0.0
	b.melee_t = 0.0
	b.set_process(false)
	b.kin.set_process(false)
	bodies.append(b)


# ------------------------------------------------------------ sewing and filming
func _cook() -> void:
	var B = _make()
	B.set_process(false)
	B.visible = true
	B.kin.set_process(false)
	var P: Vector3 = G.player.global_position + Vector3(0, 400, 0)      # out of everybody's sight
	B.global_position = P
	if gilt:
		B.form = "golden"
		B.restyle()
	B.size = 1.0
	B.ns = 1.0
	await get_tree().process_frame
	# what there is to sew
	var parts := []
	var joints := []      # [skeleton, bone, the way back from its rest], or [node]
	for mi in B.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var map := PackedInt32Array()
		var rig = mi.get_node_or_null(mi.skeleton) if mi.skin != null else null
		if rig is Skeleton3D:
			for k in mi.skin.get_bind_count():
				var bone: int = mi.skin.get_bind_bone(k)
				if bone < 0:
					bone = rig.find_bone(mi.skin.get_bind_name(k))
				var back: Transform3D = mi.skin.get_bind_pose(k)
				var hit := -1
				for j in joints.size():
					if joints[j].size() == 3 and joints[j][0] == rig and joints[j][1] == bone and joints[j][2].is_equal_approx(back):
						hit = j
				if hit < 0:
					hit = joints.size()
					joints.append([rig, bone, back])
				map.append(hit)
		else:
			map.append(joints.size())
			joints.append([mi])
		for k in mi.mesh.get_surface_count():
			var mt = mi.get_active_material(k)
			parts.append({"a": mi.mesh.surface_get_arrays(k), "map": map, "name": "%s/%s" % [mi.get_parent().name, mi.name], "rigid": not rig is Skeleton3D, "big": mi.global_basis.get_scale().x, "m": _paint(mt)})
		await get_tree().process_frame
	var done := {}
	var job := WorkerThreadPool.add_task(func(): _sew(parts, done))
	# and what it does all day
	var rows := PackedFloat32Array()
	var W := joints.size() * 12
	var table := PackedVector4Array()
	var stowed: bool = B.WIELD.STOW.has(B.WIELD.KIND[B.held_n])
	var t0 := Time.get_ticks_usec()
	for q in CLIPS:
		var secs: float = q[3]
		if secs == 0.0:      # one step of each foot
			secs = TAU / (3.0 + q[1] * 1.55)
		clip[q[0]] = table.size()
		pace[q[0]] = 1.0 / secs
		var many: int = q[4]
		var over: int = maxi(3, many / 6) if q[5] else 0
		table.append(Vector4(rows.size() / W, many, 1.0 if q[5] else 0.0, 0))
		var v := Vector3(0, q[2], q[1])
		var up: bool = q[2] != 0.0 or "fly" in q[6]
		B.states.clear()
		for s in q[6]:
			B.states[s] = INF
		if gilt:
			B.states["golden"] = INF
		B.cast_t = 0.0
		B.melee_t = 0.0
		B.stow = 1.0 if stowed and not q[8] else 0.0
		for k in 34:      # settle into it
			_step(B, P, v, up, .035, q[8])
		B.step_ph = 0.0
		B.t = 0.0
		if q[7] == "slash":
			B.melee_t = .42
		elif q[7] != "":
			B.cast_k = q[7]
			B.cast_n = .30
			B.cast_t = .30
		var film := []
		var dt := secs / (many if q[5] else many - 1)
		for k in many + over:
			_step(B, P, v, up, dt if k > 0 else 0.0001, q[8])
			film.append(_frame(joints, P))
			if Time.get_ticks_usec() - t0 > 2600:
				await get_tree().process_frame
				t0 = Time.get_ticks_usec()
		for k in many:
			var a: PackedFloat32Array = film[k]
			if k < over:      # the end runs on into the beginning
				var b: PackedFloat32Array = film[many + k]
				var u := float(k) / over
				for j in W:
					a[j] = lerpf(b[j], a[j], u)
			rows.append_array(a)
	while not WorkerThreadPool.is_task_completed(job):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(job)
	var film_ := ImageTexture.create_from_image(Image.create_from_data(W / 4, rows.size() / W, false, Image.FORMAT_RGBAF, rows.to_byte_array()))
	while table.size() < 24:
		table.append(Vector4(0, 1, 0, 0))
	var fl := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	for k in 6:
		var me: Mesh
		var how := {"state_tex": tex, "anim_tex": film_, "clips": table, "few": 0.0 if k < 2 else 1.0}
		if k == 4:
			me = _card()
			var m: ShaderMaterial = G.shader_mat("sprite", {"state_tex": tex, "cells": _cells()})
			mats.append(m)
			me.surface_set_material(0, m)
		else:
			var A: Array = done.lods[mini(k, 4)]
			tris.append(A[Mesh.ARRAY_INDEX].size() / 3)
			me = ArrayMesh.new()
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, fl)
			var m: ShaderMaterial = G.shader_mat("horde", how)
			mats.append(m)
			if k < 4:
				var ink: ShaderMaterial = G.shader_mat("horde_ink", how)
				m.next_pass = ink
				mats.append(ink)
			me.surface_set_material(0, m)
		var g := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = me
		g.multimesh = mm
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if k == SHADE else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visible = false
		g.add_to_group("wide")
		add_child(g)
		mms.append(g)
		ib.append(null)
		_seats(k)
	if gilt:      # real bodies come from the everyday one: they turn by themselves
		B.queue_free()
		for m in mats:
			m.set_shader_parameter("gold", 1.0)
		_flames()
	else:
		give(B)
		out += 1
	eye_ = G.player.cam.global_position
	ready_ = true
	if DisplayServer.get_name() != "headless":
		_snap(film_, table)


## what burns round them
func _flames() -> void:
	flames = MultiMeshInstance3D.new()
	flames.multimesh = MultiMesh.new()
	flames.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	flames.multimesh.use_custom_data = true
	flames.multimesh.mesh = _card()
	var m: ShaderMaterial = G.shader_mat("temper", {"state_tex": tex})
	mats.append(m)
	flames.material_override = m
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 2000, 10000))
	flames.visible = false
	flames.add_to_group("wide")
	add_child(flames)
	_burn()


func _burn() -> void:
	var b := PackedFloat32Array()
	b.resize(room * 16)
	for i in room:
		b[i * 16] = 1.0; b[i * 16 + 5] = 1.0; b[i * 16 + 10] = 1.0
		b[i * 16 + 12] = float(i)
	flames.multimesh.instance_count = room
	flames.multimesh.buffer = b


func _cells() -> PackedVector4Array:      # which pictures go with what it is doing
	var l := PackedVector4Array()
	for q in CLIPS:
		l.append(Vector4(1, 4, 0, 0) if q[0] in ["walk", "run", "charge"] else Vector4(5, 1, 0, 0) if q[0] in ["air", "fly"] else Vector4(0, 1, 0, 0))
	while l.size() < 24:
		l.append(Vector4(0, 1, 0, 0))
	return l


func _card() -> ArrayMesh:
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-.5, 0, 0), Vector3(.5, 0, 0), Vector3(.5, 1, 0), Vector3(-.5, 1, 0)])
	A[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	A[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	A[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return m


## for the album: eight sides (across) of standing, four steps, and flying (down), on a stage of its own
func _snap(film_: Texture2D, table: PackedVector4Array) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(8 * 96, 6 * 132)
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6 * 2.3375
	cam.position = Vector3(0, 0, 30)
	cam.far = 60
	v.add_child(cam)
	var st := PackedFloat32Array()
	st.resize(64 * F)
	for r in 6:
		for c in 8:
			var o := (r * 8 + c) * F
			var x := (c - 3.5) * 1.7
			var y := (2.5 - r) * 2.3375 - 2.3375 * .5 + .35
			for z in 2:
				st[o + z * 4] = x
				st[o + z * 4 + 1] = y
			st[o + 7] = 1.0
			st[o + 8] = c * TAU / 8; st[o + 9] = c * TAU / 8; st[o + 10] = 1.0
			st[o + 12] = 0 if r == 0 else 5 if r == 5 else 2
			st[o + 13] = (r - .5) / 4.0 if r in [1, 2, 3, 4] else 0.0
			st[o + 15] = -99.0; st[o + 19] = -99.0
	var tx := ImageTexture.create_from_image(Image.create_from_data(ROW * 5, 1, false, Image.FORMAT_RGBAF, st.to_byte_array()))
	var how := {"state_tex": tx, "anim_tex": film_, "clips": table, "few": 0.0, "flat_": 1.0, "now_": 0.0}
	var m: ShaderMaterial = G.shader_mat("horde", how)
	m.next_pass = G.shader_mat("horde_ink", how)
	var g := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mms[1].multimesh.mesh
	mm.instance_count = 48
	for i in 48:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(i, 0, 0, 0))
	g.multimesh = mm
	g.material_override = m
	g.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	v.add_child(g)
	for i in 3:
		await RenderingServer.frame_post_draw
	var im: Image = v.get_texture().get_image()
	v.queue_free()
	if im == null or im.is_empty():
		return
	im.convert(Image.FORMAT_RGBA8)
	im.fix_alpha_edges()
	im.generate_mipmaps()
	album = ImageTexture.create_from_image(im)
	mms[4].multimesh.mesh.surface_get_material(0).set_shader_parameter("album", album)
	flat_ = true


func _step(B, P: Vector3, v: Vector3, up: bool, dt: float, armed: bool) -> void:
	B.aim = P + Vector3(0, .9, 20)
	B.na = B.aim
	B.calm_t = 0.0 if armed else 60.0
	B.age_ = 99.0
	B.armed_t = B.t if armed else -99.0
	B.still = 0.0
	B.drive(dt, P, v, 0.0, up)
	B.hand_at.global_transform = B.sk.global_transform * B.sk.get_bone_global_pose(B.bi.handR)
	B._wield(dt)
	var rope = B.sk.get_node_or_null("TailRig")
	if rope:
		rope.bend()


func _frame(joints: Array, P: Vector3) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var rigs := {}
	for j in joints:
		var x: Transform3D
		if j.size() == 3:
			if not rigs.has(j[0]):
				rigs[j[0]] = j[0].global_transform
			x = rigs[j[0]] * j[0].get_bone_global_pose(j[1]) * j[2]
		else:
			x = j[0].global_transform
		x.origin -= P
		var b := x.basis
		o.append_array([b.x.x, b.y.x, b.z.x, x.origin.x, b.x.y, b.y.y, b.z.y, x.origin.y, b.x.z, b.y.z, b.z.z, x.origin.z])
	return o


func _paint(mt) -> Dictionary:
	var o := {"dye": Vector4(1, 1, 1, 0), "ref": .3, "red": 0.0, "emit": 0.0, "spec": 0.0, "rim": .35, "ink": false}
	if mt is ShaderMaterial:
		for q in [["dye", "dye"], ["ref", "dye_ref"], ["red", "dye_red"], ["emit", "emit"], ["spec", "spec_amt"], ["rim", "rim"]]:
			var v = mt.get_shader_parameter(q[1])
			if v != null:
				o[q[0]] = v
		o.ink = mt.next_pass != null
	return o


## away from the main thread: everything into one mesh, and two plainer ones for further off
func _sew(parts: Array, done: Dictionary) -> void:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var B0 := PackedByteArray()
	var B1 := PackedByteArray()
	var B2 := PackedByteArray()
	var I := PackedInt32Array()
	var J := PackedInt32Array()      # faces, and whatever else is painted on: that goes last
	var bits := []      # one for every piece of clothing: where it starts, its corners, how big it is, painted on or not
	for q in parts:
		var a: Array = q.a
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c = a[Mesh.ARRAY_COLOR]
		var bn = a[Mesh.ARRAY_BONES]
		var wt = a[Mesh.ARRAY_WEIGHTS]
		var m: Dictionary = q.m
		var map: PackedInt32Array = q.map
		var at := V.size()
		var each: int = bn.size() / v.size() if bn != null and not q.rigid else 0
		var dye: Vector4 = m.dye
		var ref: float = m.ref
		var x0 := int(clampf(m.emit / 4.0, 0, 1) * 255)
		var x1 := int(clampf(m.spec / 4.0, 0, 1) * 255)
		var x2 := int(clampf(m.rim, 0, 1) * 255)
		var x3 := 255 if m.ink else 0
		V.append_array(v)
		N.append_array(a[Mesh.ARRAY_NORMAL])
		for i in v.size():
			var k: Color = c[i] if c != null else Color.WHITE
			if dye.w > 0:
				var l := (k.r * .2126 + k.g * .7152 + k.b * .0722) / ref
				var u := 1.0
				if m.red > 0:
					u = lerpf(1.0, smoothstep(.69, .75, (k.r - k.g) / maxf(k.r, .001)) * float(k.b <= k.r), m.red)
				k = k.lerp(Color(dye.x * l, dye.y * l, dye.z * l), u)
			C.append(Color(sqrt(clampf(k.r, 0, 1)), sqrt(clampf(k.g, 0, 1)), sqrt(clampf(k.b, 0, 1))))
			if each == 0:
				B0.append_array([map[0], 0, 0, 0])
				B1.append_array([255, 0, 0, 0])
			else:      # the four that matter, the strongest first
				var b := [0, 0, 0, 0]
				var w := [0.0, 0.0, 0.0, 0.0]
				for j in each:
					var g: float = wt[i * each + j]
					if g <= w[3]:
						continue
					var s := 3
					while s > 0 and w[s - 1] < g:
						w[s] = w[s - 1]
						b[s] = b[s - 1]
						s -= 1
					w[s] = g
					b[s] = map[bn[i * each + j]]
				B0.append_array(b)
				B1.append_array([int(w[0] * 255), int(w[1] * 255), int(w[2] * 255), int(w[3] * 255)])
			B2.append_array([x0, x1, x2, x3])
		bits.append([at, a[Mesh.ARRAY_INDEX], q.big if q.rigid else 1.0, m.ink, q.name])
		if m.ink:
			for i in a[Mesh.ARRAY_INDEX]:
				I.append(i + at)
		else:
			for i in a[Mesh.ARRAY_INDEX]:
				J.append(i + at)
	# simpler and simpler, every piece by itself: they all have to keep their shape, however plain they are next to somebody's hair
	var all := 0.0
	var N1 := N
	for q in bits:
		N1 = _weld(q, V, C, N1)
		for fine in [600.0, 250.0, 120.0, 70.0]:      # full of cracks, where something was cut out of it: they have to be closed before it can get any simpler
			if q[6].size() / 3 < 1500 or _less(q, V, 400).size() / 3 < 520:
				break
			q.resize(5)
			N1 = _weld(q, V, C, N1, fine)
		all += q[5]
		q.append(int(_less(q, V, 24).size() / 3 * 1.5))      # what cannot go any lower loses its best parts first, so it is not asked to
	var whole := I.duplicate()
	whole.append_array(J)
	var lods := [_only(whole, V, N, C, B0, B1, B2)]
	for goal in GOALS:
		var on := PackedInt32Array()
		var over := PackedInt32Array()
		var each := []
		for q in bits:
			var l := _less(q, V, maxi(maxi(24, q[7] if goal > 2000 else 0), int(goal * q[5] / all)))
			each.append("%s%s %d>%d>%d" % [q[4], "" if q[3] else "*", q[1].size() / 3, q[6].size() / 3, l.size() / 3])
			if q[3]:
				on.append_array(l)
			else:
				over.append_array(l)
		on.append_array(over)
		lods.append(_only(on, V, N1, C, B0, B1, B2))
		sizes.append(each)
	done["lods"] = lods


## what is one point of one colour gets to be one corner. Adds the new corners, and how much of the whole it should get
func _weld(q: Array, V: PackedVector3Array, C: PackedColorArray, N: PackedVector3Array, fine := 20000.0) -> PackedVector3Array:
	var first := {}
	var sum := {}
	var J := PackedInt32Array()
	var area := 0.0
	for t in range(0, q[1].size(), 3):
		var k := [0, 0, 0]
		for j in 3:
			var i: int = q[1][t + j] + q[0]
			var c := C[i]
			var key := Vector3i((V[i] * fine).round())
			if not first.has(key):
				first[key] = [i]
			var hit := -1
			for z in first[key]:      # (shades of one colour are one colour)
				if absf(C[z].r - c.r) + absf(C[z].g - c.g) + absf(C[z].b - c.b) < .30:
					hit = z
					break
			if hit < 0:
				hit = i
				first[key].append(i)
			k[j] = hit
			sum[hit] = sum.get(hit, Vector3.ZERO) + N[i]
		if k[0] == k[1] or k[1] == k[2] or k[0] == k[2]:
			continue
		area += (V[k[1]] - V[k[0]]).cross(V[k[2]] - V[k[0]]).length() * q[2] * q[2]
		J.append(k[0]); J.append(k[1]); J.append(k[2])
	q.append(sqrt(area * J.size()))      # by size, and by how much there was to see on it
	q.append(J)
	var M := N.duplicate()
	for i in sum:
		if sum[i].length_squared() > .0001:
			M[i] = sum[i].normalized()
	return M


func _less(q: Array, V: PackedVector3Array, goal: int) -> PackedInt32Array:
	var I: PackedInt32Array = q[6]
	if I.size() / 3 <= goal:
		return I
	var to := {}
	var back := PackedInt32Array()
	var v := PackedVector3Array()
	var J := PackedInt32Array()
	for i in I:
		if not to.has(i):
			to[i] = v.size()
			back.append(i)
			v.append(V[i])
		J.append(to[i])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_INDEX] = J
	var st := SurfaceTool.new()
	st.create_from_arrays(A)
	var l := st.generate_lod(1.0, goal * 3)
	if l.is_empty():
		return I
	var out_ := PackedInt32Array()
	for i in l:
		out_.append(back[i])
	return out_


func _only(I: PackedInt32Array, V: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, B0: PackedByteArray, B1: PackedByteArray, B2: PackedByteArray) -> Array:
	var to := PackedInt32Array()
	to.resize(V.size())
	to.fill(-1)
	var v := PackedVector3Array()
	var n_ := PackedVector3Array()
	var c := PackedColorArray()
	var b := [PackedByteArray(), PackedByteArray(), PackedByteArray()]
	var J := PackedInt32Array()
	for i in I:
		if to[i] < 0:
			to[i] = v.size()
			v.append(V[i]); n_.append(N[i]); c.append(C[i])
			b[0].append_array(B0.slice(i * 4, i * 4 + 4))
			b[1].append_array(B1.slice(i * 4, i * 4 + 4))
			b[2].append_array(B2.slice(i * 4, i * 4 + 4))
		J.append(to[i])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n_
	A[Mesh.ARRAY_COLOR] = c
	A[Mesh.ARRAY_CUSTOM0] = b[0]
	A[Mesh.ARRAY_CUSTOM1] = b[1]
	A[Mesh.ARRAY_CUSTOM2] = b[2]
	A[Mesh.ARRAY_INDEX] = J
	return A
