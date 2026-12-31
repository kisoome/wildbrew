extends RefCounted
## Clothes against every way there is to move: "rooms=air part=wearpics" and "part=wearout"
const LOOK = preload("res://scripts/look.gd")
const KATA = preload("res://scripts/kata.gd")
var C
var M


## [name, speed, what to set, seconds in]
static func list(which := "") -> Array:
	var L := [["idle", 0.0, {}, .8]]
	for i in 6:
		L.append(["walk%d" % i, 4.5, {"step_ph": i * TAU / 6}, 0.0])
	for i in 8:
		L.append(["run%d" % i, 10.0, {"step_ph": i * TAU / 8}, 0.0])
	L.append_array([["jump", 6.0, {"air": true, "vel": Vector3(0, 8, 6)}, .5], ["fall", 6.0, {"air": true, "vel": Vector3(0, -9, 6)}, .5], ["land", 0.0, {"land_t": .2}, .0],
		["hover", 0.0, {"air": true, "fly": true}, .6], ["fly", 25.0, {"air": true, "fly": true, "vel": Vector3(0, 0, 25)}, 1.0], ["glide", 8.0, {"air": true, "glide": 1.0, "vel": Vector3(0, -2, 8)}, .5],
		["swim", 4.0, {"swim": true, "step_ph": 1.0}, .0], ["swim2", 4.0, {"swim": true, "step_ph": 4.0}, .0]])
	for a in [.1, .3, .7]:
		L.append(["hit%d" % int(a * 10), 0.0, {"melee_t": .42 * (1.0 - a)}, 0.0])
	if which == "far":      # on the hooks: straight on, on one, bursts, a slide
		var w := {"till": 9e9, "mode": "air", "lean": 0.0, "cut": -1.0, "spin": false, "way": 1.0, "one": 0.0}
		for z in [["wire", {}, 34.0], ["wireL", {"one": 1.0, "lean": .6}, 30.0], ["wireR", {"one": -1.0, "lean": -.6}, 30.0], ["wound", {"mode": "", "wind": true}, 0.0], ["woundair", {"wind": true, "way": -1.0}, 30.0], ["wireslide", {"mode": "slide", "since": -9.0, "steer": .5}, 20.0]]:
			L.append([z[0], z[2], {"air": z[1].get("mode", "") != "slide", "vel": Vector3(0, 0, z[2]), "wire": w.merged(z[1], true)}, .6])
		for a in [["f", 0.0], ["l", 1.57], ["r", -1.57], ["b", 3.1]]:
			for u in [.15, .35, .6, .9]:
				L.append(["burst%s%d" % [a[0], int(u * 100)], 20.0, {"air": true, "vel": Vector3(sin(a[1]), 0, cos(a[1])) * 24.0, "wire": w.merged({"at_u": u, "ba": a[1], "bf": 0.0}, true)}, .4])
	for k in KATA.K:
		for go_ in ([0.0, 9.0] if which == "far" else [0.0]):
			L.append(["%s%s" % [k, "+" if go_ > 0 else ""], go_, {"cast_k": k, "cast_t": .7, "cast_n": 1.0}, 0.0])
	return L


## the real one, moved through all of them in what he is wearing: every bone, for each
static func record(P, L: Array) -> Array:
	var out := []
	var dt := 1.0 / 60.0
	P.face_y = INF
	for q in L:
		for z in [["air", false], ["fly", false], ["glide", 0.0], ["melee_t", 0.0], ["cast_t", 0.0], ["land_t", 0.0], ["wire", {}], ["cloth", Vector2.ZERO], ["vel", Vector3(0, 0, q[1])], ["pitch", 0.0]]:
			P.set(z[0], z[1])
		for k in q[2]:
			P.set(k, q[2][k])
		var n := 40 if q[3] == 0.0 else int(q[3] * 60)
		var keep: Dictionary = q[2]
		for i in n:
			for k in keep:      # held there
				P.set(k, keep[k])
			P.t += dt
			if P.wire.has("at_u"):
				P.wire["burst"] = P.t - P.wire.at_u * P.BURST
			P._pose_all(dt, q[1], keep.get("swim", false), keep.get("fly", false))
		var pose := []
		for b in P.sk.get_bone_count():
			pose.append([P.sk.get_bone_pose_position(b), P.sk.get_bone_pose_rotation(b)])
		out.append(pose)
	return out


static func strike(n: Node3D, pose: Array) -> void:
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for b in mini(pose.size(), sk.get_bone_count()):
		sk.set_bone_pose_position(b, pose[b][0])
		sk.set_bone_pose_rotation(b, pose[b][1])


func stage(sz: Vector2i, bg: Color) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = sz
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	M.add_child(sv)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = bg
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.62, .6, .8)
	e.ambient_light_energy = .7
	env.environment = e
	sv.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.7, .55, 0)
	sun.light_energy = .88
	sv.add_child(sun)
	return sv


func quiet() -> void:
	var P = G.player
	P.set_process(false)
	P.set_physics_process(false)


func dressed(l: Dictionary) -> void:
	var P = G.player
	LOOK.apply(P.mdl, l)
	var gr: PackedFloat32Array = LOOK.girth(LOOK.outfit(LOOK.full(l)))
	P.hang = clampf(.52 - (maxf(maxf(gr[7], gr[8]), maxf(gr[23], gr[24])) - .105) * 5.0, .05, .52)


## what it looks like: "idea=Orange-gi fighter" or "tops=1,18", "how=run0,run2", four sides of each
func pics() -> void:
	quiet()
	var looks := []
	for z in C.opt("without").split(",", false):
		LOOK._keep(z, true)
	if C.opt("tops") != "":
		for t in C.opt("tops").split(","):
			looks.append({"v": 2, "hat": 5, "hair": 29, "cape": 1, "neck": 1, "held": 8, "top": int(t), "topc": "f07a1e", "topc2": "2a4ab0", "pants": 7, "pantsc": "3a3448", "gloves": int(C.opt("gloves", "0")), "armour": int(C.opt("armour", "0"))}.merged({"cape": int(C.opt("cape", "1")), "shoes": int(C.opt("shoes", "0")), "belt": int(C.opt("belt", "0")), "guard": int(C.opt("guard", "0"))}, true))
	else:
		looks.append(LOOK.IDEAS[C.opt("idea", "Orange-gi_fighter").replace("_", " ")].merged({"hair": 29} if C.opt("bald") != "" else {}, true))
	if C.opt("each") != "":
		var e: PackedStringArray = C.opt("each").split(":")
		var base: Dictionary = looks[0]
		looks = []
		for v in e[1].split(","):
			looks.append(base.merged({e[0]: int(v)}, true))
	var how: Array = Array(C.opt("how", "run0,run2,run4,run6").split(","))
	var L := list("far").filter(func(q): return q[0] in how)
	var sz := int(C.opt("size", "300"))
	var turns: Array = Array(C.opt("turns", "0.5,1.57,2.6,-1.57,3.6").split(",")).map(func(v): return float(v))
	var sv := stage(Vector2i(sz * turns.size(), sz * L.size()), Color(.34, .30, .46))
	sv.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var zoom := float(C.opt("zoom", "1.0"))
	cam.size = zoom * L.size()
	cam.position = Vector3(0, 0, 9)
	sv.add_child(cam)
	for li in looks.size():
		dressed(looks[li])
		var R := record(G.player, L)
		var ns := []
		var dye := {}
		for y in L.size():
			for x in turns.size():
				var n: Node3D = LOOK.body()
				sv.add_child(n)
				LOOK.apply(n, looks[li])
				if C.opt("red") != "":
					if x + y == 0:
						dye = inked(n)
					var ink := StandardMaterial3D.new()
					ink.vertex_color_use_as_albedo = true
					ink.emission_enabled = true
					ink.emission = Color(.22, .22, .26)
					for m in n.find_children("w_*", "MeshInstance3D", true, false):
						if dye.has(m.name):
							m.mesh = dye[m.name]
							for s in m.mesh.get_surface_count():
								m.set_surface_override_material(s, ink)
				strike(n, R[y])
				n.rotation.y = turns[x]
				n.position = Vector3((x - (turns.size() - 1) * .5) * zoom, ((L.size() - 1) * .5 - y) * zoom - float(C.opt("mid", ".55")), 0)
				ns.append(n)
		for i in 4:
			await M.get_tree().process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png("user://rooms_wear%s_%d.png" % [C.opt("name", ""), li])
		for n in ns:
			n.free()
	print("rooms wearpics ", looks.size())


## whatever cannot be seen of somebody standing still, painted red; the rest black. {drawer: mesh}
static func inked(n: Node3D) -> Dictionary:
	var F := PackedVector3Array()
	var parts := []
	for m in n.find_children("w_*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.visible:
			continue
		for s in m.mesh.get_surface_count():
			var A: Array = m.mesh.surface_get_arrays(s)
			var f0 := F.size()
			for i in A[Mesh.ARRAY_INDEX]:
				F.append(A[Mesh.ARRAY_VERTEX][i])
			parts.append([m, s, A, f0, String(m.get_meta("parts", [])[s]) if m.has_meta("parts") else ""])
	var T := TriangleMesh.new()
	T.create_from_faces(F)
	var ways := []
	for i in 26:      # evenly over a ball
		var y := 1.0 - (i + .5) / 13.0
		var a := i * 2.39996
		ways.append(Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y)))
	var out := {}
	for q in parts:
		var A: Array = q[2]
		var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
		var N := I.size()
		var B: Array = []
		B.resize(Mesh.ARRAY_MAX)
		var V := PackedVector3Array(); V.resize(N)
		var K := PackedColorArray(); K.resize(N)
		var w: int = A[Mesh.ARRAY_BONES].size() / A[Mesh.ARRAY_VERTEX].size()
		var J := PackedInt32Array(); J.resize(N * w)
		var W := PackedFloat32Array(); W.resize(N * w)
		var own: bool = q[0].name in ["w_body", "w_wear"]
		for t in range(0, N, 3):
			var a: Vector3 = F[q[3] + t]
			var b: Vector3 = F[q[3] + t + 1]
			var c: Vector3 = F[q[3] + t + 2]
			var nn := (c - a).cross(b - a).normalized()
			var hid := own
			if own:
				var p := (a + b + c) / 3.0 + nn * .0012
				for d in ways:
					if d.dot(nn) > .12 and T.intersect_segment(p, p + d * .7).is_empty():
						hid = false
						break
			for k in 3:
				var i: int = I[t + k]
				V[t + k] = A[Mesh.ARRAY_VERTEX][i]
				K[t + k] = Color(1, 0, 0) if hid else Color(0, 0, 0)
				for e in w:
					J[(t + k) * w + e] = A[Mesh.ARRAY_BONES][i * w + e]
					W[(t + k) * w + e] = A[Mesh.ARRAY_WEIGHTS][i * w + e]
		B[Mesh.ARRAY_VERTEX] = V; B[Mesh.ARRAY_COLOR] = K; B[Mesh.ARRAY_BONES] = J; B[Mesh.ARRAY_WEIGHTS] = W
		if not out.has(q[0].name):
			out[q[0].name] = ArrayMesh.new()
		out[q[0].name].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if w == 8 else 0)
		out[q[0].name].custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	return out


## how much of what is covered comes out, for every top (or gloves, trousers, shoes...) in every pose. "slot=top part_=0 of=2"
func outs() -> void:
	quiet()
	for z in C.opt("without").split(",", false):      # to compare: no_joints, no_layer
		LOOK._keep(z, true)
	const CELL := 128
	const NX := 8
	const NY := 4
	var L := list()
	var slot: String = C.opt("slot", "top")
	var what: Array = Array(C.opt("ids").split(",")).map(func(v): return int(v)) if C.opt("ids") != "" else LOOK.SLOT[slot][1].keys()
	var of := int(C.opt("of", "1"))
	what = range(what.size()).filter(func(i): return i % of == int(C.opt("nr", "0"))).map(func(i): return what[i])
	var sv := stage(Vector2i(CELL * NX, CELL * NY), Color(0, 0, 0))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.7 * NY
	cam.position = Vector3(0, 0, 9)
	sv.add_child(cam)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	var grand := 0.0
	for id in what:
		var l := {"v": 2, "hat": 5, "hair": 29, "cape": 1, "neck": 1, "held": 8, "top": 8, "pants": 7, "shoes": 2, "gloves": 0}
		for z in ["top", "pants", "gloves", "armour", "shoes", "belt", "guard", "cape"]:
			if C.opt("with_" + z) != "":
				l[z] = int(C.opt("with_" + z))
		l[slot] = id
		dressed(l)
		var R := record(G.player, L)
		var ns := []
		var dye := {}
		for i in NX * NY:
			var n: Node3D = LOOK.body()
			sv.add_child(n)
			LOOK.apply(n, l)
			if i == 0:
				dye = inked(n)
			for m in n.find_children("w_*", "MeshInstance3D", true, false):
				if dye.has(m.name):
					m.mesh = dye[m.name]
					for s in m.mesh.get_surface_count():
						m.set_surface_override_material(s, ink)
			n.position = Vector3((i % NX - (NX - 1) * .5) * 1.7, ((NY - 1) * .5 - i / NX) * 1.7 - .72, 0)
			ns.append(n)
		var worst := {}
		for from in range(0, L.size(), NX * NY):
			for i in ns.size():
				ns[i].visible = from + i < L.size()
				if ns[i].visible:
					strike(ns[i], R[from + i])
			for turn in 5:
				for n in ns:
					n.rotation = Vector3(0, .4 + turn * PI / 2, 0) if turn < 4 else Vector3(.9, PI + .3, 0)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var im := sv.get_texture().get_image()
				if C.opt("keep") != "" and turn == int(C.opt("keep")):
					im.save_png("user://rooms_out_%s%d_%d.png" % [slot, id, from / 32])
				im.convert(Image.FORMAT_RGBAF)
				im.generate_mipmaps()
				im.shrink_x2()
				for z in 6:
					im.shrink_x2()
				for i in ns.size():
					if ns[i].visible:
						var v: float = im.get_pixel(i % NX, i / NX).r * CELL * CELL
						worst[L[from + i][0]] = worst.get(L[from + i][0], 0.0) + v
		var calm: float = worst.idle      # specks along the seams, there however you stand
		for k in worst:
			worst[k] = maxf(0.0, worst[k] - calm)
		var ks := worst.keys()
		ks.sort_custom(func(a, b): return worst[a] > worst[b])
		var sum := 0.0
		for k in ks:
			sum += worst[k]
		grand += sum
		var moves := 0.0
		for k in ks:
			if k.left(3) in ["run", "wal", "idl", "jum", "fal", "hov", "fly", "gli", "swi", "lan"]:
				moves += worst[k]
		print("rooms out %s %d %s: %d in all, %d moving about; most in %s" % [slot, id, LOOK.SLOT[slot][1][id], sum, moves, " ".join(ks.slice(0, 6).map(func(k): return "%s:%d" % [k, worst[k]]))])
		for n in ns:
			n.free()
	print("rooms out total %d" % grand)
