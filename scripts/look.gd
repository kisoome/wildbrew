extends RefCounted
## The wardrobe: which hat, hair and colours a person wears. Used by you, your clones and the village.
const SKIN := ["f6c9a0", "ffe0c4", "e8a878", "c88458", "96603e", "6a4230", "b8d8a0", "a8b8e8"]
const HAIR := ["e06a2c", "2a2030", "6a4028", "f2d070", "e8e4f0", "b03a2e", "ff8ac0", "4ab8b0", "7a5ad8", "5aa04a"]
const EYE := ["2fa39a", "4a7ae0", "7a4a2a", "5aa04a", "a85ae0", "e0a02a", "d8485a"]
const CLOTH := ["2f8f8a", "3a5ab8", "b8383a", "5a9a3a", "e08a2a", "6a3a86", "3a3448", "e8e0d0", "d8689a", "c8a03a", "4a2a5a", "7a4a2a"]
const HATS := ["Hedge-witch", "Star-gazer", "Toadstool", "Flower crown", "Straw hat", "No hat", "Crown"]   # the last one is only for whoever has won a duel
const CROWN := Vector3(0, .27, 0)
const HAIRS := ["Windswept", "Braid", "Spiky", "Curls", "Buns"]
const BEARDS := ["Clean", "Short beard", "Grand beard"]
const DEF := {"skin": 0, "hair": 0, "hairc": 0, "eye": 0, "robe": 0, "cape": 5, "scarf": 9, "hat": 0, "hatc": 5, "beard": 0, "specs": 0}
# part -> [option that colours it, its palette, the colour it was modelled in]
const PART := {"skin": ["skin", SKIN, "f6c9a0"], "iris": ["eye", EYE, "2fa39a"], "brow": ["hairc", HAIR, "a8431f"], "hair": ["hairc", HAIR, "e06a2c"], "beard": ["hairc", HAIR, "e8e2da"],
	"robe": ["robe", CLOTH, "2f8f8a"], "cape": ["cape", CLOTH, "6a3a86"], "scarf": ["scarf", CLOTH, "f0b23a"], "hat0": ["hatc", CLOTH, "7a429c"], "hat1": ["hatc", CLOTH, "7a429c"], "hat2": ["hatc", CLOTH, "d8432f"], "hat3": ["hatc", CLOTH, "ff8ab8"], "hat4": ["hatc", CLOTH, "c8a868"]}


static func full(l: Dictionary) -> Dictionary:
	var o := DEF.duplicate()
	for k in l:
		if o.has(k):
			o[k] = int(l[k])
	return o


static func shuffle(rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng if rng else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	return {"skin": r.randi() % 6, "hair": r.randi() % 5, "hairc": r.randi() % 10, "eye": r.randi() % 7, "robe": r.randi() % 12, "cape": r.randi() % 12, "scarf": r.randi() % 12, "hat": r.randi() % 6, "hatc": r.randi() % 12, "beard": [0, 0, 1, 2][r.randi() % 4], "specs": int(r.randf() < .3)}


static func _wears(n: String, l: Dictionary) -> bool:
	if n.begins_with("hat"): return n.substr(3, 1) == str(l.hat)
	if n.begins_with("hair"): return n.substr(4, 1) == str(l.hair)
	if n.begins_with("beard"): return n.substr(5, 1) == str(l.beard)
	if n.begins_with("specs"): return l.specs == 1
	return true


## dress a hero or villager model. Only the worn pieces end up in the mesh.
static func apply(root: Node3D, look: Dictionary) -> void:
	var l := full(look)
	for c in root.find_children("Crown*", "BoneAttachment3D", true, false):
		c.get_parent().remove_child(c)
		c.free()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var src: ArrayMesh = mi.get_meta("src") if mi.has_meta("src") else mi.mesh
		mi.set_meta("src", src)
		var key := "look_%s_%d_%d_%d_%d" % [src.get_rid().get_id(), l.hat, l.hair, l.beard, l.specs]
		if not G.mats.has(key):
			var m := ArrayMesh.new()
			var names := []
			for i in src.get_surface_count():
				var om: Material = src.surface_get_material(i)
				var w := (om.resource_name if om else "toon").split(".")
				var part: String = w[1] if w.size() > 1 and not w[1].is_valid_int() else ""
				if not _wears(part, l):
					continue
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i), [], {}, src.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				names.append([w[0], part])
			m.custom_aabb = src.get_aabb().grow(.6)
			G.mats[key] = [m, names]
		mi.mesh = G.mats[key][0]
		for i in G.mats[key][1].size():
			var q: Array = G.mats[key][1][i]
			var mat: ShaderMaterial = G.kind_mat(q[0]).duplicate()
			var p: String = q[1]
			for k in PART:
				if p == k or p.begins_with(k) and k in ["hair", "beard"]:
					var c := Color(PART[k][1][l[PART[k][0]] % PART[k][1].size()]).srgb_to_linear()
					mat.set_shader_parameter("dye", Vector4(c.r, c.g, c.b, 1.0))
					mat.set_shader_parameter("dye_ref", Color(PART[k][2]).srgb_to_linear().get_luminance())
			mi.set_surface_override_material(i, mat)
	if l.hat == 6:
		_crown(root)


## gold, seven points, a red stone under each: hung on the head, not part of the model
static func _crown(root: Node3D) -> void:
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	if not G.mats.has("crown_mesh"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var N := 56
		var face := func(l: Array, c: Color, n: Vector3) -> void:
			st.set_color(c.srgb_to_linear())
			st.set_normal(n)
			var turned: bool = (l[2] - l[0]).cross(l[1] - l[0]).dot(n) < 0   # (the front of a face goes clockwise)
			for k in ([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]):
				st.add_vertex(l[k])
		var gold := Color("f0b83a")
		for i in N:
			var a := i * TAU / N
			var b := (i + 1) * TAU / N
			var up := func(t: float) -> float: return .085 + .105 * pow(absf(cos(t * 3.5)), 1.6)
			var A := Vector3(cos(a), 0, sin(a))
			var B := Vector3(cos(b), 0, sin(b))
			var n := (A + B).normalized()
			var ya: float = up.call(a)
			var yb: float = up.call(b)
			face.call([A * .200, A * .222 + Vector3(0, ya, 0), B * .222 + Vector3(0, yb, 0), B * .200], gold, n)
			face.call([A * .186, B * .186, B * .208 + Vector3(0, yb, 0), A * .208 + Vector3(0, ya, 0)], gold.darkened(.25), -n)
			face.call([A * .222 + Vector3(0, ya, 0), A * .208 + Vector3(0, ya, 0), B * .208 + Vector3(0, yb, 0), B * .222 + Vector3(0, yb, 0)], gold.lightened(.35), Vector3.UP)
			face.call([A * .214, A * .218 + Vector3(0, .032, 0), B * .218 + Vector3(0, .032, 0), B * .214], gold.lightened(.2), n)
		for i in 7:
			var a := i * TAU / 7.0
			var A := Vector3(cos(a), 0, sin(a))
			var S := Vector3(-A.z, 0, A.x)
			var c := A * .226 + Vector3(0, .078, 0)
			for k in 4:
				var p := c + (S * cos(k * PI / 2) + Vector3(0, 1.25 * sin(k * PI / 2), 0)) * .022
				var q := c + (S * cos((k + 1) * PI / 2) + Vector3(0, 1.25 * sin((k + 1) * PI / 2), 0)) * .022
				st.set_color(Color("e0304a").lightened(.12 * k).srgb_to_linear())
				st.set_normal(A)
				for v in [c + A * .014, q, p]:
					st.add_vertex(v)
		G.mats["crown_mesh"] = st.commit()
	var at := BoneAttachment3D.new()
	at.name = "Crown"
	sk.add_child(at)
	at.bone_name = "head"
	var m := MeshInstance3D.new()
	m.mesh = G.mats["crown_mesh"]
	m.material_override = G.shader_mat("toon", {"rim": .3})
	m.position = CROWN
	m.rotation.x = -.08
	at.add_child(m)
