extends Node3D
## The old brewers corked their cellars, and left the corks something to ask. Two under every hill, twelve in all.
## A riddle is a dictionary: where it stands, what state it is in (st), and the things you see of it.
## Whoever touches something tells the others the whole new state, so that everybody looks at the same riddle.
const WHICH := {"mine": [["scales", 1], ["moths", 1]], "icecave": [["lens", 1], ["path", 2]], "lavatube": [["ring", 2], ["brew", 2]],
	"crypt": [["bells", 1], ["lens", 2]], "serpents": [["brew", 1], ["bells", 2]], "tomb": [["path", 1], ["scales", 2]]}
const NOTE := {
	"brew1": "\"Two measures, no more. The cork likes it the colour of the ball in the lamp.\"",
	"brew2": "\"Four measures. All three casks had a turn, and blue came back for more.\"",
	"bells1": "\"Ring for service. The post hums the tune, you ring it back.\"",
	"bells2": "\"The post hums the tune. The cork has always heard everything backwards.\"",
	"lens1": "\"Bring the light to the far lamp. It must have passed through every glass.\"",
	"lens2": "\"Through every glass, and then the far lamp. Light that crosses its own path goes out.\"",
	"scales1": "\"Everything on the scales, and the scales level. Then we open.\"",
	"scales2": "\"The jugs all look alike. The scales know better. Everything on, and level.\"",
	"moths1": "\"Moths gossip. Light the loneliest lamp first, and the most popular one last.\"",
	"ring2": "\"Each lamp is jealous of the two beside it. All of them have to burn.\"",
	"path1": "\"Walk where the firefly walks. It has never once been wrong.\"",
	"path2": "\"Two fireflies know the way. The red one is a liar.\""}
const RYB := [Color(1, 1, 1), Color(.92, .16, .12), Color(1, .86, .10), Color(1, .48, .06), Color(.12, .34, .86), Color(.50, .14, .66), Color(.16, .68, .26), Color(.34, .20, .14)]      # bit 1 red, 2 yellow, 4 blue
const DYES := [Color(.92, .16, .12), Color(1, .86, .10), Color(.12, .34, .86)]
const DYE := ["red", "yellow", "blue"]
const TONE := [1.0, 1.125, 1.25, 1.5, 1.667]      # five notes that never sound wrong together
const PAINT := [Color("e8503a"), Color("ffc83a"), Color("4ac86a"), Color("4a9af0"), Color("b070f0"), Color("ff8ac0")]
const CUPS := [Vector2(-.42, 0), Vector2(.42, 0), Vector2(0, .42), Vector2(0, -.42), Vector2(0, 0), Vector2(.30, .30)]
var list := []
var W
var mats := {}
var beat := 0.0


func setup(w) -> void:
	W = w
	w.add_child(self)


# ------------------------------------------------------------ setting one up
## o: the middle of it on the floor. f: which way it faces (towards whoever plays). hall: the middle of the hall. gate: where the cork sits, going along d
func add(n: String, i: int, o: Vector3, f: Vector3, hall: Vector3, gate: Vector3, d: Vector3, note: Vector3) -> void:
	var k: Array = WHICH[n][i]
	var r := {"id": "%s%d" % [n, i], "i": list.size(), "kind": k[0], "lv": k[1], "o": o, "Q": Basis(Vector3.UP, atan2(f.x, f.z)), "hall": hall, "done": false, "st": [], "u": [], "note": note, "t": 0.0, "at": -1}
	var root := Node3D.new()
	add_child(root)
	r["root"] = root
	list.append(r)
	# the cork, and what stops you at it
	var c := _put(r, "cork", gate, 1.0)
	c.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), gate)
	r["cork"] = c
	r["gate"] = gate
	r["d"] = d
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 3.6; cy.height = 2.9
	s.shape = cy
	s.rotation.x = PI / 2
	b.add_child(s)
	b.collision_layer = 1
	b.collision_mask = 0
	add_child(b)
	b.global_transform = c.global_transform
	r["stop"] = s
	_put(r, "sign", note, 1.0, atan2(hall.x - note.x, hall.z - note.z))
	call("_make_" + r.kind, r)
	r["st0"] = r.st.duplicate(true)
	_show(r)


func _floor(p: Vector3) -> Vector3:
	return Vector3(p.x, G.terrain.caves.under(p.x, p.z, p.y + 1.5), p.z)


func _at(r: Dictionary, x: float, z: float) -> Vector3:
	return _floor(r.o + r.Q * Vector3(x, 0, z))


func _put(r: Dictionary, k: String, p: Vector3, s := 1.0, ry := 0.0, solid := 0.0) -> Node3D:
	var n: Node3D = G.model(k)
	r.root.add_child(n)
	n.position = p
	n.rotation.y = ry
	n.scale = Vector3.ONE * s
	if solid > 0:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var q := CylinderShape3D.new()
		q.radius = solid; q.height = 1.6
		c.shape = q
		b.add_child(c)
		b.collision_layer = 1
		b.collision_mask = 0
		add_child(b)
		b.global_position = p + Vector3(0, .8, 0)
	return n


func _dye(n: Node3D, c: Color, a := .8) -> void:
	var k := "d%s%.2f" % [c.to_html(), a]
	if not mats.has(k):
		mats[k] = G.shader_mat("toon", {"tint": Color(c.r, c.g, c.b, a), "rim": .5, "spec_amt": 1.0, "spec_pow": 24.0})
	for m in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mats[k]


func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _ball(r: Dictionary, p: Vector3, s: float, c: Color) -> MeshInstance3D:
	var n: MeshInstance3D = G.fx.mi(G.fx.sphere(), _glow(c), p, r.root)
	n.scale = Vector3.ONE * s
	return n


## something to press E at: what it does, where, and what it says
func _use(r: Dictionary, p: Vector3, act: Array, text: String) -> void:
	r.u.append({"p": p, "a": act, "t": text})


# ------------------------------------------------------------ mixing
static func blend(l: Array) -> Color:
	if l.is_empty():
		return Color(.75, .85, .9)
	var n := [0.0, 0.0, 0.0]
	for q in l:
		n[q] += 1.0
	var m: float = maxf(n[0], maxf(n[1], n[2]))
	var c := Color(0, 0, 0)
	for i in 8:
		var w := 1.0
		for b in 3:
			var v: float = n[b] / m
			w *= v if i >> b & 1 else 1.0 - v
		c += RYB[i] * w
	c.a = 1.0
	return c


func _make_brew(r: Dictionary) -> void:
	r["want"] = [0, 1] if r.lv == 1 else [0, 1, 2, 2]
	r["pot"] = _put(r, "brewpot", _at(r, 0, 1.3), 1.0, .4, 1.0)
	var s := _ball(r, r.pot.position + Vector3(0, 1.16, 0), 1.0, Color.WHITE)
	s.scale = Vector3(.96, .10, .96)
	r["soup"] = s
	for i in 3:
		var p := _at(r, (i - 1) * 2.5, -2.0 + .5 * absf(i - 1.0))
		var ry := atan2(r.Q.z.x, r.Q.z.z) - (i - 1) * .3
		_put(r, "tapcask", p, 1.15, ry, .8)
		_ball(r, p + Vector3(0, 2.10, 0), .22, DYES[i])
		_use(r, p + r.Q * Vector3(0, 0, 1.0), ["pour", i], "E   Pour a measure of " + DYE[i])
	_use(r, r.pot.position, ["empty"], "E   Tip the pot out")
	var q := _at(r, 2.4, 1.9)
	_put(r, "oillamp", q, 1.1, 0, .3)
	_ball(r, q + Vector3(0, 1.22, 0), .30, blend(r.want))


func _make_bells(r: Dictionary) -> void:
	r["tune"] = [0, 2, 1, 3] if r.lv == 1 else [2, 0, 4, 1, 3]
	r["bell"] = []
	var n := 4 if r.lv == 1 else 5
	for i in n:
		var x := (i - (n - 1) * .5)
		var p := _at(r, x * 1.75, -1.3 + .22 * x * x)
		var ry := atan2(r.Q.z.x, r.Q.z.z) - x * .2
		_put(r, "bellstand", p, 1.0, ry)
		var b := _put(r, "bell", p + Vector3(0, 1.95, 0), 1.22 - i * .14, ry)
		_dye(b, PAINT[i], .75)
		r.bell.append(b)
		_use(r, p + r.Q * Vector3(0, 0, .5), ["ring", i], "E   Ring")
	var q := _at(r, 0, 1.9)
	r["post"] = _put(r, "chime_post", q, .55, atan2(r.Q.z.x, r.Q.z.z), .2)
	_use(r, q, ["hum"], "E   Listen to the post")


func _make_lens(r: Dictionary) -> void:
	r["spot"] = [Vector2(-1.5, -.4), Vector2(.5, 1.5), Vector2(1.7, -1.2)] if r.lv == 1 else [Vector2(-1.9, 1.3), Vector2(-.9, -1.7), Vector2(.4, .7), Vector2(1.9, 1.9), Vector2(1.9, -1.4)]
	var n: int = r.spot.size()
	var y := 0.0
	var pts := []
	for q: Vector2 in r.spot + [Vector2(-3.7, -.9 if r.lv == 1 else .1), Vector2(3.8, .9 if r.lv == 1 else -.2)]:
		var p := _at(r, q.x, q.y)
		pts.append(p)
		y += p.y / (n + 2)
	r["pts"] = pts.map(func(p): return Vector3(p.x, maxf(y, p.y - .25) + 1.42, p.z))
	r["foot"] = []
	r["flat"] = r.spot + [Vector2(-3.7, -.9 if r.lv == 1 else .1), Vector2(3.8, .9 if r.lv == 1 else -.2)]
	for i in n:
		r.foot.append(_put(r, "glassfoot", r.pts[i] - Vector3(0, 1.42, 0), 1.0, 0, .3))
		_use(r, pts[i], ["turn", i], "E   Turn the glass")
	for i in 2:
		_put(r, "oillamp", r.pts[n + i] - Vector3(0, 1.15, 0), 1.0, 0, .3)
	_ball(r, r.pts[n], .24, Color("ffd070"))
	r["goal"] = _ball(r, r.pts[n + 1], .22, Color("4a4058"))
	r["beams"] = []
	for i in n + 1:
		var c := CylinderMesh.new()
		c.top_radius = .035; c.bottom_radius = .035; c.height = 1.0; c.radial_segments = 6; c.rings = 1
		var m: MeshInstance3D = G.fx.mi(c, _glow(Color("fff0b0")), Vector3.ZERO, r.root)
		r.beams.append(m)
	r["spark"] = _ball(r, Vector3.ZERO, .14, Color("ff7050"))
	r.st = []
	for i in n:
		r.st.append((i + 1) % n if n == 3 else (i + 3) % n)


## where the light goes: [through which points, did it get there, where it crossed itself or null]
func ray(r: Dictionary) -> Array:
	var n: int = r.spot.size()
	var way := [n, 0]
	var F: Array = r.flat
	while true:
		var a: int = way[-1]
		if a == n + 1:
			return [way, way.size() == n + 2, null]
		var b: int = r.st[a]
		for i in way.size() - 2:
			var x = Geometry2D.segment_intersects_segment(F[a], F[b], F[way[i]], F[way[i + 1]])
			if x != null and x.distance_to(F[b]) > .05 and x.distance_to(F[a]) > .05:
				return [way, false, r.pts[a].lerp(r.pts[b], F[a].distance_to(x) / F[a].distance_to(F[b]))]
		if way.has(b):
			return [way + [b], false, null]
		way.append(b)
	return []


func _make_scales(r: Dictionary) -> void:
	r["kg"] = [3, 1, 4, 2] if r.lv == 1 else [5, 2, 8, 1, 6, 4]
	var p := _at(r, 0, -1.4)
	var ry := atan2(r.Q.z.x, r.Q.z.z)
	_put(r, "scale_post", p, 1.0, ry, .5)
	r["beam"] = _put(r, "scale_beam", p + Vector3(0, 2.45, 0), 1.0, ry)
	r["pan"] = [_put(r, "scale_pan", p, 1.0, ry), _put(r, "scale_pan", p, 1.0, ry)]
	r["jug"] = []
	r["home"] = []
	r["tip"] = 0.0
	var n: int = r.kg.size()
	for i in n:
		var x := (i - (n - 1) * .5) * (1.7 if n < 5 else 1.35)
		var q := _at(r, x, 1.5 - .06 * x * x)
		_dye(_put(r, "slab", q + Vector3(0, .02, 0), .55, ry), PAINT[i], .6)
		var j := _put(r, "jug", q + Vector3(0, .10, 0), (.75 + .14 * r.kg[i]) if r.lv == 1 else 1.0, ry + i)
		_dye(j, PAINT[i], .75)
		r.jug.append(j)
		r.home.append(q + Vector3(0, .10, 0))
		r.st.append(0)
		_use(r, q, ["move", i], "")


func _make_moths(r: Dictionary) -> void:
	r["count"] = [3, 1, 5, 2, 4]
	_lamps(r, 5)
	r["moth"] = []
	for i in 5:
		for k in r.count[i]:
			var m := _ball(r, r.lamp[i], .07, Color("d8f0ff"))
			m.set_meta("w", [i, k * TAU / r.count[i], .55 + .16 * (k % 3), .9 + .35 * (k % 2)])
			r.moth.append(m)


func _make_ring(r: Dictionary) -> void:
	_lamps(r, 5)
	r.st = [1, 0, 0, 1, 0]


func _lamps(r: Dictionary, n: int) -> void:
	r["lamp"] = []
	r["flame"] = []
	for i in n:
		var a := i * TAU / n
		var p := _at(r, sin(a) * 2.7, cos(a) * 2.3)
		_put(r, "oillamp", p, 1.0, a, .3)
		r.lamp.append(p + Vector3(0, 1.12, 0))
		r.flame.append(_ball(r, p + Vector3(0, 1.10, 0), .24, Color("ffb040")))
		_use(r, p, ["lamp", i], "E   Touch the lamp")


func _make_path(r: Dictionary) -> void:
	var w := 4 if r.lv == 1 else 5
	r["way"] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)] if r.lv == 1 else [Vector2i(2, 0), Vector2i(3, 0), Vector2i(3, 1), Vector2i(4, 1), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 2), Vector2i(1, 2), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 4)]
	r["lie"] = [Vector2i(2, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4)]
	r["slab"] = {}
	for x in w:
		for z in w:
			var p := _at(r, (x - (w - 1) * .5) * 1.9, (z - (w - 1) * .5) * 1.9)
			var s := _put(r, "slab", p + Vector3(0, .03, 0), 1.0, atan2(r.Q.z.x, r.Q.z.z))
			r.slab[Vector2i(x, z)] = s
			var g := _ball(r, p + Vector3(0, .14, 0), .5, Color("ffd36a"))
			g.scale = Vector3(.30, .06, .30)
			g.visible = false
			s.set_meta("dot", g)
	r["fly"] = [_ball(r, r.o, .13, Color("d8ff7a"))]
	if r.lv == 2:
		r.fly = [_ball(r, r.o, .13, Color("7affd8")), _ball(r, r.o, .13, Color("ff6a50"))]


# ------------------------------------------------------------ what it looks like in this state
func _show(r: Dictionary) -> void:
	match r.kind:
		"brew":
			r.soup.material_override.albedo_color = blend(r.st)
			r.soup.position.y = r.pot.position.y + .62 + .52 * minf(1.0, r.st.size() / float(r.want.size()))
			r.soup.visible = not r.st.is_empty()
		"lens":
			var w := ray(r)
			for i in r.foot.size():
				var d: Vector3 = r.pts[r.st[i]] - r.pts[i]
				r.foot[i].rotation.y = atan2(d.x, d.z)
			for i in r.beams.size():
				var b: MeshInstance3D = r.beams[i]
				b.visible = i < w[0].size() - 1 or w[2] != null and i == w[0].size() - 1
				if b.visible:
					var a: Vector3 = r.pts[w[0][i]]
					var c: Vector3 = r.pts[w[0][i + 1]] if i < w[0].size() - 1 else w[2]
					b.transform = Transform3D(Basis(Quaternion(Vector3.UP, (c - a).normalized())) * Basis.from_scale(Vector3(1, a.distance_to(c), 1)), (a + c) * .5)
			r.spark.visible = w[2] != null
			if w[2] != null:
				r.spark.position = w[2]
			r.goal.material_override.albedo_color = Color("ffe08a") if w[1] else (Color("a07850") if w[0][-1] == r.spot.size() + 1 else Color("4a4058"))
		"moths":
			for i in 5:
				r.flame[i].visible = i in r.st
		"ring":
			for i in 5:
				r.flame[i].visible = r.st[i] == 1
		"scales":
			_weigh(r, 1.0)


func _weigh(r: Dictionary, k: float) -> void:
	var t := 0.0
	for i in r.kg.size():
		t += [0, 1, -1][r.st[i]] * r.kg[i]
	r.tip = lerpf(r.tip, clampf(t * .055, -.34, .34), k)
	r.beam.rotation.z = r.tip
	var n := [0, 0]
	for e in 2:
		r.pan[e].position = r.beam.position + r.beam.basis * Vector3(-1.75 if e == 0 else 1.75, 0, 0)
	for i in r.kg.size():
		var q: Vector3 = r.home[i]
		if r.st[i] > 0:
			var e: int = r.st[i] - 1
			var c: Vector2 = CUPS[n[e]]
			n[e] += 1
			q = r.pan[e].position + r.Q * Vector3(c.x, -1.50, c.y)
		r.jug[i].position = r.jug[i].position.lerp(q, k)


# ------------------------------------------------------------ playing
func near(p: Vector3) -> Array:
	for r in list:
		if r.done or r.o.distance_to(p) > 22.0:
			continue
		var best := 2.0
		var out := []
		for i in r.u.size():
			var u: Dictionary = r.u[i]
			var d: float = Vector2(u.p.x - p.x, u.p.z - p.z).length()
			if d < best and absf(u.p.y - p.y) < 2.5:
				best = d
				out = ["riddle", [r, u.a], u.t if u.t != "" else ["E   Onto the left pan", "E   Over to the right pan", "E   Take it down again"][r.st[u.a[1]]]]
		if not out.is_empty():
			return out
		if r.note.distance_to(p) < 3.2:
			return ["note", null, NOTE[r.kind + str(r.lv)]]
	return []


func use(u: Array) -> void:
	act(u[0], u[1])


## somebody touches something. What comes of it is told to everyone as it is
func act(r: Dictionary, a: Array) -> void:
	if r.done:
		return
	var ok := false
	var bad := false
	match a[0]:
		"pour":
			if r.st.size() >= r.want.size():
				r.st = []
			r.st.append(a[1])
			if r.st.size() == r.want.size():
				var s: Array = r.st.duplicate()
				s.sort()
				ok = s == r.want
				bad = not ok
		"empty":
			r.st = []
		"ring":
			var t: Array = r.tune.duplicate()
			if r.lv == 2:
				t.reverse()
			if a[1] == t[r.st.size()]:
				r.st.append(a[1])
				ok = r.st.size() == t.size()
			else:
				bad = r.st.size() > 0
				r.st = [a[1]] if a[1] == t[0] else []
		"turn":
			var n: int = r.spot.size()
			var q: int = r.st[a[1]]
			while true:      # every other glass, and the far lamp. Never back into the first lamp, never into itself
				q = (q + 1) % (n + 2)
				if q != n and q != a[1]:
					break
			r.st[a[1]] = q
			ok = ray(r)[1]
		"move":
			r.st[a[1]] = (r.st[a[1]] + 1) % 3
			var t := 0
			for i in r.kg.size():
				t += [0, 1, -1][r.st[i]] * r.kg[i] if r.st[i] > 0 else 999
			ok = t == 0
		"lamp":
			if r.kind == "ring":
				for e in [-1, 0, 1]:
					var i := posmod(a[1] + e, 5)
					r.st[i] = 1 - r.st[i]
				ok = not r.st.has(0)
			elif not a[1] in r.st:
				if r.count[a[1]] == r.st.size() + 1:
					r.st.append(a[1])
					ok = r.st.size() == 5
				else:
					bad = true
					r.st = []
		"walk":
			ok = true
	_feel(r, a, bad)
	_show_soon(r)
	G.net.tell("riddle", [r.i, r.st, a, bad, ok])
	if ok:
		solve(r)


func hear(a: Array) -> void:
	var r: Dictionary = list[int(a[0])]
	r.st = a[1]
	_feel(r, a[2], a[3])
	_show_soon(r)
	if a[4]:
		solve(r)


func _show_soon(r: Dictionary) -> void:
	if r.kind != "scales":      # (those take their time)
		_show(r)


## what you hear and see of it
func _feel(r: Dictionary, a: Array, bad: bool) -> void:
	match a[0]:
		"pour":
			Sfx.at("water", r.pot.position, -2, 1.3)
			G.fx.burst(r.pot.position + Vector3(0, 1.4, 0), "water", 14, 3, .16, .6, -1, [DYES[a[1]], DYES[a[1]], DYES[a[1]]])
		"empty":
			Sfx.at("splash", r.pot.position, -4, 1.1)
		"ring": _swing(r, a[1])
		"hum":
			r["hum"] = 0.0
			r["hum_i"] = 0
		"turn": Sfx.at("tick", r.pts[a[1]], 0, 1.2)
		"move": Sfx.at("tick", r.home[a[1]], 0, .8)
		"lamp":
			Sfx.at("ignite", r.lamp[a[1]], -5, 1.4)
			G.fx.burst(r.lamp[a[1]], "fire", 8, 2, .14, .5)
	if bad:
		Sfx.at("deny", r.o, -2)
		var c: Vector3 = r.pot.position + Vector3(0, 1.3, 0) if r.kind == "brew" else r.o + Vector3(0, 1, 0)
		G.fx.dust(c, 1.2)


func _swing(r: Dictionary, i: int) -> void:
	var b: Node3D = r.bell[i]
	Sfx.at("handbell", b.position, 2, TONE[i])
	G.fx.burst(b.position - Vector3(0, .6, 0), "light", 10, 2.4, .13, .6, -1, [PAINT[i], PAINT[i], PAINT[i]])
	var tw := create_tween()
	tw.tween_property(b, "rotation:x", .5, .10)
	tw.tween_property(b, "rotation:x", -.36, .18)
	tw.tween_property(b, "rotation:x", 0.0, .5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------ pop
func solve(r: Dictionary, quiet := false) -> void:
	if r.done:
		return
	r.done = true
	r.stop.set_deferred("disabled", true)
	var c: Node3D = r.cork
	if quiet:
		c.visible = false
		return
	if not G.sandbox and not G.duel.on:
		G.places["solved_" + r.id] = true
	Sfx.at("quest", r.o, -4)
	var p: Vector3 = r.gate
	var base := c.transform
	var tw := create_tween()
	for i in 7:
		tw.tween_property(c, "position", p + r.d.cross(Vector3.UP) * (.06 + .03 * i) * (1 if i % 2 else -1), .07)
	tw.tween_callback(func():
		Sfx.at("cork", p, 6)
		G.fx.burst(p, "light", 40, 11, .3, 1.0)
		G.fx.dust(p - Vector3(0, 1.5, 0), 3.0)
		G.fx.shake(.25, p))
	tw.tween_property(c, "position", p + r.d * 9.0 + Vector3(0, .6, 0), .45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(c, "scale", Vector3.ONE * .02, .45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		c.visible = false
		c.transform = base)
	if G.player.global_position.distance_to(r.o) < 60.0:
		G.ui.toast("The cork is out", Color("ffe9a0"))
		G.add_xp(60)


## everything as it was. Corks that were drawn before stay drawn, unless this is somebody else's cellar
func restore() -> void:
	for r in list:
		r.done = false
		r.st = r.st0.duplicate(true)
		r.at = -1
		r.stop.set_deferred("disabled", false)
		r.cork.visible = true
		_show(r)
		_dots(r)


func say() -> Array:
	return list.map(func(r): return [r.st, r.done])


func learn(a: Array) -> void:
	restore()
	for i in mini(a.size(), list.size()):
		list[i].st = a[i][0]
		_show(list[i])
		if a[i][1]:
			solve(list[i], true)


func _dots(r: Dictionary) -> void:
	if r.kind == "path":
		for q in r.slab:
			r.slab[q].get_meta("dot").visible = r.way.find(q) >= 0 and r.way.find(q) <= r.at


# ------------------------------------------------------------ all the time
func _process(dt: float) -> void:
	if G.player == null:
		return
	beat -= dt
	var p: Vector3 = G.player.global_position
	if beat < 0:
		beat = .4
		for r in list:
			r.root.visible = r.hall.distance_to(p) < 110.0
			if not r.done and not G.net.client and not G.sandbox and G.places.has("solved_" + r.id):
				solve(r, true)
	for r in list:
		if not r.root.visible or r.o.distance_to(p) > 45.0:
			continue
		r.t += dt
		match r.kind:
			"scales": _weigh(r, 1.0 - exp(-dt * 6.0))
			"bells": _hum(r, dt)
			"moths":
				for m in r.moth:
					var w: Array = m.get_meta("w")
					var a: float = w[1] + r.t * w[3] * 1.6
					m.position = r.lamp[w[0]] + Vector3(cos(a) * w[2], .18 + sin(a * 1.7 + w[1]) * .28, sin(a) * w[2])
			"path": _walk(r, p)


func _hum(r: Dictionary, dt: float) -> void:
	if not r.has("hum"):
		return
	r.hum += dt
	if r.hum > .25 + r.hum_i * .62:
		if r.hum_i >= r.tune.size():
			r.erase("hum")
			return
		var i: int = r.tune[r.hum_i]
		Sfx.at("handbell", r.post.position + Vector3(0, 2, 0), -3, TONE[i])
		G.fx.burst(r.post.position + Vector3(0, 2.4, 0), "light", 14, 2.4, .16, .7, -1, [PAINT[i], PAINT[i], PAINT[i]])
		G.fx.burst(r.bell[i].position - Vector3(0, .6, 0), "light", 6, 1.4, .10, .5, -1, [PAINT[i], PAINT[i], PAINT[i]])
		r.hum_i += 1


func _walk(r: Dictionary, p: Vector3) -> void:
	for i in r.fly.size():
		var w: Array = r.way if i == 0 else r.lie
		var t: float = fmod(r.t * 2.0 + i * 3.0, w.size() + 3.0)
		var a := clampi(int(t), 0, w.size() - 1)
		var b := mini(a + 1, w.size() - 1)
		var f: Node3D = r.fly[i]
		f.visible = not r.done and t < w.size() + .4
		f.position = r.slab[w[a]].position.lerp(r.slab[w[b]].position, smoothstep(0.0, 1.0, clampf(t - a, 0, 1))) + Vector3(0, .75 + sin(r.t * 7.0 + i) * .08, 0)
	if r.done or G.player.dead:
		return
	for q in r.slab:
		var s: Vector3 = r.slab[q].position
		var l: Vector3 = (p - s) * r.Q
		if absf(l.x) > .66 or absf(l.z) > .66 or l.y < -.8 or l.y > .7:
			continue
		var k: int = r.way.find(q)
		if k == r.at + 1:
			r.at = k
			Sfx.at("handbell", s, -4, 1.0 + .08 * k)
			G.fx.burst(s + Vector3(0, .3, 0), "light", 8, 2, .13, .5)
			_dots(r)
			if k == r.way.size() - 1:
				act(r, ["walk"])
		elif r.at >= 0 and (k < 0 or k > r.at):
			r.at = -1
			Sfx.at("deny", s, -2)
			G.fx.dust(s, 1.4)
			_dots(r)
		return
