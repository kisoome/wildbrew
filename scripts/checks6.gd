extends RefCounted
## Contact sheets of people: "--shot looks=hair" and so on.
const LOOK := preload("res://scripts/look.gd")
var C


func go(c, M, what: String) -> void:
	C = c
	if what.begins_with("clip"):
		await clip(M, what)
		return
	if what == "cost":
		await cost(M)
		return
	if what.begins_with("poke"):
		await poke(M, what)
		return
	if what.begins_with("mon:"):
		await film(M, what.substr(4))
		return
	var L := []
	var base := {"v": 2, "hat": 5, "top": 8, "topc": "4a7ae0", "pants": 7, "pantsc": "3a3448", "shoes": 2, "shoesc": "b8283a", "shoesc2": "f4f0ea", "cape": 1, "neck": 1, "held": 8}
	var near := false
	var back := false
	if C.opt("bald") != "":
		base.hair = 29
	for w in what.split("+"):
		if w == "ideas":
			for n in LOOK.IDEAS:
				L.append([n, LOOK.IDEAS[n], ""])
		elif w == "kinds":
			for i in LOOK.KIND.size():
				var q := base.duplicate()
				LOOK.be(q, i)
				L.append([LOOK.KIND[i][0], q, ""])
			var q := base.duplicate()
			LOOK.be(q, 1)
			L.append(["wolf form", q, "wolf"])
			q = LOOK.IDEAS["Orange-gi fighter"].duplicate()
			L.append(["golden", q, "golden"])
		elif w == "worn":      # armour over every kind of top; "from=8" for the second half
			var A := {"hair": 29, "guard": 1, "belt": 0, "shoes": 0, "pants": 7}
			var ts: Array = LOOK.TOPS.keys()
			for i in range(int(C.opt("from", "0")), mini(ts.size(), int(C.opt("from", "0")) + 10)):
				L.append(["%s %d" % [LOOK.TOPS[ts[i]], 1 + i % 3], base.merged(A.merged({"top": ts[i], "topc": "2a4ab0", "armour": 1 + i % 3, "guard": 1 + i % 2}, true), true), ""])
			back = C.opt("back") != ""
		elif w == "who":
			for q in ["One-eyed swordsman", "Masked ninja", "Proud prince", "Bald general", "Ringed-eye wanderer"]:
				L.append([q, LOOK.full(LOOK.IDEAS[q].merged({"v": 2})), ""])
			L.append(["ninja, other side", LOOK.full(LOOK.IDEAS["Masked ninja"].merged({"v": 2, "hatside": 1})), ""])
			L.append(["underwear", base.merged({"pants": 11, "top": 14, "shoes": 5, "hair": 29}, true), ""])
			L.append(["prince, no shoulders, gold", LOOK.full(LOOK.IDEAS["Proud prince"].merged({"v": 2, "armour": 2, "guard": 0, "tailc": "b8283a"}, true)), "golden"])
			L.append(["red fox tail", base.merged({"tail": 5, "tailc": "b8283a", "hair": 29}, true), ""])
			back = C.opt("back") != ""
			near = C.opt("near") != ""
		elif w == "sides":
			near = true
			for q in [["marks", 3], ["marks", 17], ["marks", 14], ["mask", 5], ["mask", 9], ["mask", 7], ["mask", 13], ["hat", 23], ["hat", 10]]:
				for k in 2:
					L.append(["%s %d side %d" % [q[0], q[1], k], base.merged({"hair": 8 if q[0] == "hat" else 29, q[0]: q[1], LOOK.SIDED[q[0]][1]: k, "wink": 1 + k if q[0] == "marks" else 0}, true), ""])
		elif w == "boots":
			for t in [0, 3, 4, 6]:
				for p in [7, 1, 8, 9, 6, 0]:
					L.append(["%s %s" % [LOOK.SHOES[t], LOOK.PANTS[p]], base.merged({"hair": 29, "shoes": t, "pants": p, "pantsc": "f7c92e"}, true), ""])
		elif w == "random":
			var r := RandomNumberGenerator.new()
			r.seed = 5
			for i in 18:
				L.append([str(i), LOOK.shuffle(r), ""])
		elif w == "hathair":
			for h in [14, 0, 5, 2, 18, 22] if C.opt("hair_") == "" else [int(C.opt("hair_"))]:
				for t in [15, 13, 11, 16, 10, 9, 21, 17, 7, 14, 22, 12]:
					L.append(["%s %s" % [LOOK.HAIRS[h], LOOK.HATS[t]], base.merged({"hair": h, "hat": t, "hatc": "2a4ab0"}, true), ""])
			near = true
		else:
			near = w in ["hair", "eyes", "brows", "mouth", "beard", "marks", "mask", "ears", "horns", "hat"]
			back = w in ["back", "tail", "wings", "cape"] or C.opt("back") != ""
			for i in LOOK.SLOT[w][1]:
				if i >= 0:
					L.append(["%d %s" % [i, LOOK.SLOT[w][1][i]], base.merged({w: i}, true), ""])
	var cw := int(C.opt("size", "200"))
	var ch := cw if near else cw * 7 / 5
	var cols := int(C.opt("wide", "1800")) / cw
	var out := Image.create(cw * cols, ch * ceili(float(L.size()) / cols), false, Image.FORMAT_RGBA8)
	var sv := SubViewport.new()
	sv.size = Vector2i(cw, ch)
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	M.add_child(sv)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(.34, .30, .46)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.62, .6, .8)
	e.ambient_light_energy = .7
	env.environment = e
	sv.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.7, .55, 0)
	sun.light_energy = .88
	sv.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32
	if C.opt("tight") != "":      # the face, and nothing but
		cam.fov = 19
	cam.position = Vector3(0, 1.0 if C.opt("tight") != "" else 1.06, 1.35) if near else Vector3(0, .80, 3.1)
	sv.add_child(cam)
	var lb := Label.new()
	lb.add_theme_font_size_override("font_size", 13)
	sv.add_child(lb)
	var t0 := Time.get_ticks_msec()
	for i in L.size():
		var n: Node3D = LOOK.body()
		sv.add_child(n)
		LOOK.apply(n, L[i][1], L[i][2])
		n.scale = LOOK.frame(L[i][1], L[i][2])
		G.ui._stand(n)
		n.rotation.y = (PI + .5 if back else .32) if C.opt("turn") == "" else float(C.opt("turn"))
		var w: Node3D = LOOK.weapon(L[i][1])
		if w:
			var at := BoneAttachment3D.new()
			n.find_children("*", "Skeleton3D", true, false)[0].add_child(at)
			at.bone_name = "handR"
			at.add_child(w)
			w.rotation = Vector3(1.45, 0, .1)
		lb.text = L[i][0]
		await M.get_tree().process_frame
		await M.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(0, 0, cw, ch), Vector2i(i % cols * cw, i / cols * ch))
		n.free()
	out.save_png("user://shot_look_%s.png" % what)
	print("looks ", what, " ", L.size(), " in ", Time.get_ticks_msec() - t0, " ms")
	M.get_tree().quit()


## one creature, many moments: "--shot looks=mon:dragon"
func film(M, k: String) -> void:
	var cw := 460
	var ch := 330
	var sv := SubViewport.new()
	sv.size = Vector2i(cw, ch)
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	M.add_child(sv)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(.55, .66, .80) if k != "stormking" else Color(.07, .08, .2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.62, .6, .8)
	e.ambient_light_energy = .7
	env.environment = e
	sv.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.7, .55, 0)
	sun.light_energy = .9
	sv.add_child(sun)
	var n: Node3D = G.model(k)
	sv.add_child(n)
	var cam := Camera3D.new()
	cam.fov = 40
	sv.add_child(cam)
	var out := Image.create(cw * 4, ch * 4, false, Image.FORMAT_RGBA8)
	var L: Array = load("res://scripts/checks6.gd").FILM[k]
	var dr = load("res://scripts/drake.gd").new(n) if k == "dragon" else null
	var king = null
	if k == "stormking":
		king = load("res://scripts/king.gd").new(n)
		var mat: ShaderMaterial = G.shader_mat("spirit", {"col": Color("6a86ff"), "hot": Color(1.5, 1.5, 1.2), "amt": 1.0, "foot": .7, "soft": 1.6})
		if C.opt("bare") == "":
			for m in n.find_children("*", "MeshInstance3D", true, false):
				for i in m.mesh.get_surface_count():
					m.set_surface_override_material(i, mat)
	for i in L.size():
		var q: Array = L[i]
		if dr:
			dr.yaw = 0.0
			for f in 90:
				dr.pose(1 / 60.0, f / 60.0 * q[4], q[2], q[3], q[1] == "ground", q[5], q[6], Vector2.ZERO)
			while absf(fposmod(dr.ph, 1.0) - q[0]) > .02:
				dr.pose(1 / 60.0, dr.yaw + q[4] / 60.0, q[2], q[3], q[1] == "ground", q[5], q[6], Vector2.ZERO)
		elif king:
			king.pose(q[0], q[1], q[2])
		var a: Vector3 = q[7] if dr else q[3]
		cam.position = a
		cam.look_at(Vector3(0, 1.7, 0) if dr else Vector3(0, 2.9, 0) if a.z > 6 or absf(a.x) > 4 else Vector3(0, 3.7, 0))
		await M.get_tree().process_frame
		await M.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(0, 0, cw, ch), Vector2i(i % 4 * cw, i / 4 * ch))
	out.save_png("user://shot_look_mon_%s.png" % k)
	print("looks mon ", k)
	M.get_tree().quit()


const FILM := {
	# moment of the beat, where, speed, climb, turn, winding up, letting go, from where
	"dragon": [[.02, "air", 6, 2, 0, 0, 0, Vector3(7, 4, 9)], [.20, "air", 6, 2, 0, 0, 0, Vector3(7, 4, 9)], [.45, "air", 6, 2, 0, 0, 0, Vector3(7, 4, 9)], [.80, "air", 6, 2, 0, 0, 0, Vector3(7, 4, 9)],
		[.02, "air", 6, 2, 0, 0, 0, Vector3(0, 2, 12)], [.30, "air", 6, 2, 0, 0, 0, Vector3(0, 2, 12)], [.60, "air", 6, 2, 0, 0, 0, Vector3(0, 2, 12)], [.80, "air", 6, 2, 0, 0, 0, Vector3(0, 2, 12)],
		[.3, "air", 34, -6, 1.6, 0, 0, Vector3(-5, 7, 9)], [.3, "ground", 0, 0, 0, 0, 0, Vector3(8, 3, 7)], [.3, "ground", 3, 0, 0, 0, 0, Vector3(11, 2, 0)], [.5, "ground", 0, 0, 0, 0, 0, Vector3(-6, 4, -8)],
		[.3, "air", 12, 0, 0, 1, 0, Vector3(9, 2, 5)], [.3, "air", 12, 0, 0, 0, 1, Vector3(9, 2, 5)], [.3, "ground", 0, 0, 0, 0, 1, Vector3(3.0, 3.4, 6)], [.3, "air", 34, 0, 0, 0, 0, Vector3(0, 13, .1)]],
	# wind-up, throw, look, from where
	"stormking": [[0.0, 0.0, 0.0, Vector3(0, 3.2, 10)], [.35, 0.0, 0.0, Vector3(0, 3.2, 10)], [.7, 0.0, 0.0, Vector3(0, 3.2, 10)], [1.0, 0.0, 0.0, Vector3(0, 3.2, 10)],
		[1.0, .25, 0.0, Vector3(0, 3.2, 10)], [1.0, .5, 0.0, Vector3(0, 3.2, 10)], [1.0, .75, 0.0, Vector3(0, 3.2, 10)], [1.0, 1.0, 0.0, Vector3(0, 3.2, 10)],
		[1.0, 0.0, 0.0, Vector3(-8, 3, 5)], [1.0, .3, 0.0, Vector3(-8, 3, 5)], [1.0, .6, 0.0, Vector3(-8, 3, 5)], [1.0, 1.0, 0.0, Vector3(-8, 3, 5)],
		[0.0, 0.0, 0.0, Vector3(0, 3.9, 3.0)], [0.0, 0.0, 0.0, Vector3(2.4, 4.0, 2.4)], [1.0, 0.0, 0.0, Vector3(1.5, 1.0, 9)], [0.0, 0.0, 0.0, Vector3(0, 4, -9)]]}


## every head of hair under every hat: where the hair shows and there ought to be hat. "looks=clip0" .. "clip3"
func clip(M, what: String) -> void:
	var part := int(what.substr(4))
	var sz := 96
	var sv := SubViewport.new()
	sv.size = Vector2i(sz * 3, sz)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	M.add_child(sv)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	env.environment = e
	sv.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.position = Vector3(0, 1.25, 4)
	cam.rotation.x = -.10
	sv.add_child(cam)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(1, 0, 0)
	var green := red.duplicate()
	green.albedo_color = Color(0, 1, 0)
	var blue := red.duplicate()
	blue.albedo_color = Color(0, 0, 1)
	var hats: Array = LOOK.HATS.keys().filter(func(h): return h not in [5, 3, 6, 18])
	var res := []
	for hi in hats.size():
		if hi % 4 != part:
			continue
		for h in LOOK.HAIRS:
			var ns := []
			var l := {"v": 2, "hair": h, "hat": hats[hi], "top": 14, "cape": 1, "neck": 1, "held": 8}
			for a in 3:
				var n: Node3D = LOOK.body()
				sv.add_child(n)
				LOOK.apply(n, l)
				G.ui._stand(n)
				n.position = Vector3((a - 1) * 1.0, 0, 0)
				n.rotation.y = [0.3, 1.7, 3.3][a]
				for m in n.find_children("*", "MeshInstance3D", true, false):
					var nm := String(m.name)
					if m.mesh:
						for i in m.mesh.get_surface_count():
							m.set_surface_override_material(i, green if nm.begins_with("w_hats") else red if nm.begins_with("w_hair") else blue)
				ns.append(n)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var one := sv.get_texture().get_image()
			for n in ns:
				for m in n.find_children("w_hair*", "MeshInstance3D", true, false):
					m.visible = false
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var two := sv.get_texture().get_image()
			var bad := 0
			var all := 0
			for y in sz:
				for x in sz * 3:
					var g_: Color = two.get_pixel(x, y)
					if g_.g > .5 and g_.b < .3:
						all += 1
						var r_: Color = one.get_pixel(x, y)
						if r_.r > .5 and r_.g < .3:
							bad += 1
			res.append([float(bad) / maxf(1, all), bad, hats[hi], h])
			for n in ns:
				n.free()
	res.sort_custom(func(a, b): return a[0] > b[0])
	var by := {}
	for q in res:
		by[q[2]] = by.get(q[2], []) + ["%d:%d%%" % [q[3], q[0] * 100]]
	for h in by:
		print("looks hat %d %s  " % [h, LOOK.HATS[h]], " ".join(by[h].filter(func(q): return int(q.get_slice(":", 1)) >= 2)))
	M.get_tree().quit()


const POSES := [{}, {"legL": Vector3(.8, 0, 0), "legR": Vector3(-.7, 0, 0), "shinL": Vector3(-.5, 0, 0), "shinR": Vector3(-1.1, 0, 0), "armL": Vector3(-.9, 0, .5), "armR": Vector3(.9, 0, -.5), "foreL": Vector3(-.9, 0, 0), "foreR": Vector3(-1.2, 0, 0), "chest": Vector3(.15, .3, 0)},
	{"armL": Vector3(0, 0, 1.6), "armR": Vector3(0, 0, -1.6), "chest": Vector3(-.25, 0, 0), "legL": Vector3(.2, 0, .3), "legR": Vector3(.2, 0, -.3)},
	{"armL": Vector3(-1.5, 0, .4), "armR": Vector3(-1.5, 0, -.4), "foreL": Vector3(-.6, 0, 0), "foreR": Vector3(-.2, 0, 0), "hips": Vector3(0, .4, 0), "chest": Vector3(.35, .4, 0), "legL": Vector3(-.9, 0, .2), "shinL": Vector3(1.2, 0, 0), "legR": Vector3(.5, 0, -.2)},
	{"armL": Vector3(.7, 0, -.35), "armR": Vector3(.5, 0, .35), "foreL": Vector3(-1.9, 0, 0), "foreR": Vector3(-1.6, 0, 0), "chest": Vector3(0, -.5, .15), "legL": Vector3(-1.2, 0, 0), "legR": Vector3(-1.0, 0, 0), "shinL": Vector3(1.6, 0, 0), "shinR": Vector3(1.4, 0, 0)}]
const INKS := {"skin": Color(1, 0, 0), "top": Color(0, 1, 0), "pants": Color(0, 0, 1), "shoes": Color(1, 1, 0), "gloves": Color(0, 1, 1), "belt": Color(1, 0, 1)}


## does anything show through anything: patches of one thing in the middle of another, in five poses from two sides. "looks=poke0" .. "poke3"; "pic=1" keeps the worst
func poke(M, what: String) -> void:
	var part := int(what.substr(4))
	if C.opt("all") != "":      # as it was before anything was hidden
		LOOK._keep("show_all", true)
	var W := 88
	var H := 120
	var sv := SubViewport.new()
	sv.size = Vector2i(W * 5, H * 2)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	M.add_child(sv)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	env.environment = e
	sv.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.4
	cam.position = Vector3(0, 0, 9)
	sv.add_child(cam)
	var ink := {}
	for k in INKS:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = INKS[k]
		ink[k] = m
	var P: Array = LOOK.PANTS.keys()
	var S: Array = LOOK.SHOES.keys()
	var H_: Array = LOOK.GLOVES.keys()
	var B: Array = LOOK.BELTS.keys()
	var L := []
	var i := 0
	for t in LOOK.TOPS:
		for k in P.size():
			L.append({"top": t, "pants": P[k], "shoes": S[i % S.size()], "gloves": H_[(i / 2) % H_.size()], "belt": B[i % B.size()] if i % 2 else 0, "race": 3 if i % 5 == 4 else 0})
			i += 1
	for s in S:
		for k in P:
			L.append({"top": 8, "pants": k, "shoes": s, "gloves": 0, "race": 0})
	for t in LOOK.TOPS:
		for k in H_:
			L.append({"top": t, "pants": 7, "shoes": 0, "gloves": k, "race": 0})
	var res := []
	var worst := [0, null, ""]
	var sum := {}
	for q in L.size():
		if q % 4 != part:
			continue
		var l: Dictionary = L[q]
		l.merge({"v": 2, "hat": 5, "hair": 29, "cape": 1, "neck": 1, "held": 8})
		var ns := []
		for a in 10:
			var n: Node3D = LOOK.body()
			sv.add_child(n)
			LOOK.apply(n, l)
			n.position = Vector3((a % 5 - 2) * 1.247, .25 if a < 5 else -1.45, 0)
			n.rotation.y = .5 if a < 5 else 3.5
			var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
			for b in POSES[a % 5]:
				var k := sk.find_bone(b)
				sk.set_bone_pose_rotation(k, sk.get_bone_rest(k).basis.get_rotation_quaternion() * Quaternion.from_euler(POSES[a % 5][b]))
			for m in n.find_children("w_*", "MeshInstance3D", true, false):
				if m.name == "w_face":
					m.visible = false
				elif m.mesh:
					var names: Array = m.get_meta("parts", [])
					for j in m.mesh.get_surface_count():
						var w: String = LOOK._split(names[j])[0]
						m.set_surface_override_material(j, ink[w if INKS.has(w) else "skin"])
			ns.append(n)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var bad := _patches(im)
		var all := 0
		for k in bad:
			all += bad[k]
			if k == "skin in shoes" and l.shoes in [1, 7]:      # (sandals)
				continue
			for s in ["top", "pants", "shoes", "gloves", "belt"]:
				if s in k:
					var id := "%s | %s" % [k, " ".join(Array(k.split(" in ")).map(func(x): return "%s%d" % [x, l.get(x, 0)] if x != "skin" else "skin"))]
					sum[id] = maxi(sum.get(id, 0), bad[k])
					break
		if all > worst[0]:
			worst = [all, im, str(l)]
		if C.opt("pic") != "" and q == part:
			im.save_png("user://poke_%d_first.png" % part)
		for n in ns:
			n.free()
	var ks := sum.keys()
	ks.sort_custom(func(a, b): return sum[a] > sum[b])
	var tot := 0
	for k in ks:
		tot += sum[k]
	print("looks poke %d: %d kinds of trouble, %d dots" % [part, ks.size(), tot])
	for k in ks.slice(0, 22):
		print("looks   ", sum[k], "  ", k)
	if worst[1]:
		worst[1].save_png("user://poke_%d.png" % part)
		print("looks   worst: ", worst[2])
	M.get_tree().quit()


func _patches(im: Image) -> Dictionary:
	var w := im.get_width()
	var h := im.get_height()
	var D := im.get_data()
	var C_ := PackedByteArray()
	C_.resize(w * h)
	for i in w * h:
		C_[i] = int(D[i * 3] > 127) + 2 * int(D[i * 3 + 1] > 127) + 4 * int(D[i * 3 + 2] > 127)
	var name_ := {1: "skin", 2: "top", 4: "pants", 3: "shoes", 6: "gloves", 5: "belt"}
	var seen := PackedByteArray()
	seen.resize(w * h)
	var out := {}
	for i in range(w, w * h - w):
		if seen[i] or C_[i] == 0 or C_[i] == C_[i - 1]:
			continue
		var c := C_[i]
		var st := [i]
		seen[i] = 1
		var n := 0
		var near := [0, 0, 0, 0, 0, 0, 0, 0]
		while st.size() > 0:
			var p: int = st.pop_back()
			n += 1
			for o in [p - 1, p + 1, p - w, p + w]:
				if o < 0 or o >= w * h:
					continue
				if C_[o] != c:
					near[C_[o]] += 1
				elif not seen[o]:
					seen[o] = 1
					st.append(o)
		if n < 2 or n > 34:      # (anything bigger is an arm or a leg in front)
			continue
		var sum := 0
		var top_ := 0
		for k in 8:
			sum += near[k]
			if near[k] > near[top_]:
				top_ = k
		if top_ > 0 and near[top_] >= sum * .93 and top_ != 1:
			var k: String = "%s in %s" % [name_[c], name_.get(top_, "?")]
			out[k] = out.get(k, 0) + n
	return out


## how long dressing somebody takes the first time, slot by slot (part of it, or all of it at once)
func cost(M: Node) -> void:
	var t0 := Time.get_ticks_usec()
	var w: Node3D = LOOK.body()
	M.add_child(w)
	LOOK.apply(w, {"v": 2, "race": 0, "hat": 5, "hair": 29, "top": 8, "pants": 7, "shoes": 5, "cape": 1, "neck": 1, "held": 8})
	print("looks cost first figure %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for slot in ["hair", "hat", "top", "pants", "belt", "shoes", "gloves", "cape", "mask"]:
		var out := []
		for i in LOOK.SLOT[slot][1]:
			var l := {"v": 2, "race": 0, "hat": 5, "hair": 29, "top": 14 if slot == "gloves" else 8, "pants": 7, "shoes": 5, "cape": 1, "neck": 1, "held": 8}
			l[slot] = i
			var t := Time.get_ticks_usec()
			LOOK.apply(w, l)
			out.append(int((Time.get_ticks_usec() - t) / 1000.0))
		print("looks cost %s %s" % [slot, out])
	var t2 := Time.get_ticks_usec()
	LOOK.apply(w, {"v": 2, "race": 0, "hat": 12, "hair": 7, "top": 1, "pants": 1, "shoes": 1, "gloves": 8, "belt": 1, "cape": 1, "neck": 1, "held": 8})
	print("looks cost a whole new outfit %.0f ms" % ((Time.get_ticks_usec() - t2) / 1000.0))
	M.get_tree().quit()
