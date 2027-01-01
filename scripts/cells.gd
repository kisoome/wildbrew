extends Node3D
## Rain is somewhere. Clouds gather over a place, wisp by wisp, get dark, let go of what they carry, thin out and are gone; and all the while they go with the wind.
## Everybody's clock is the same, so everybody has the same ones over the same places.
const LAT := 1300.0       # one chance for a cloud in every so many metres,
const LIFE := 480.0       # and every so many seconds
const DRIFT := 5.5
const SEE := 3300.0
const DEEP := 330.0       # the least height of their undersides
const EAR := 1600.0       # further away than this one sees the lightning and hears nothing
const SIZE := 650.0       # half as wide as the shapes below are laid out
const WET := ["drizzle", "rain", "storm", "snow", "blizzard", "ash", "ashstorm"]
const LOOKS := {"drizzle": 0, "rain": 1, "storm": 2, "snow": 0, "blizzard": 1, "ash": 0, "ashstorm": 2}
const FALL := {"drizzle": Color(.62, .70, .80), "rain": Color(.44, .52, .63), "storm": Color(.36, .43, .54), "snow": Color(.90, .94, 1.0), "blizzard": Color(.84, .90, .98), "ash": Color(.30, .26, .28), "ashstorm": Color(.22, .18, .20)}
var wx
var on := {}              # the clouds there are: key -> what is known about it
var look := 0.0
var called = null         # what the sandbox asked for: {kind, at, t0}
var shapes := []          # three ways to look: [[multimesh, puffs], ...]
var mat: ShaderMaterial
var drum: CylinderMesh
var soak := -1.0          # how many metres of cloud there are round the eye. -1: it is in none
var beats := []           # thunder on its way: [when, what, how loud, how low]
var hits := 0
var eye := Vector3.INF
var gloom := 0.0          # and how dark it is in there


## a cloud's skin, and the mist that is behind it
static func lined(o: Dictionary, room: AABB) -> ShaderMaterial:
	o["misty"] = 1.0
	o["mid"] = room.get_center()
	o["half_"] = room.size * .5
	var m: ShaderMaterial = G.shader_mat("cloud", o)
	m.next_pass = G.shader_mat("cloud_thin" if o.has("tile") else "cloud_in", o)
	m.next_pass.render_priority = -110
	return m


func setup(w) -> void:
	wx = w
	mat = lined({"roam": 0.0, "fray": 14.0, "lumps": .10, "reach": SEE, "dense": Vector2(.014, .80)}, _heap(0).get_aabb())
	drum = CylinderMesh.new()
	drum.top_radius = 1.0; drum.bottom_radius = .94; drum.height = 1.0; drum.radial_segments = 40; drum.rings = 1; drum.cap_top = false; drum.cap_bottom = false
	var ms := []
	for v in 4:
		var m := _heap(v)
		m.surface_set_material(0, mat)
		ms.append(m)
	var tms := ms.map(func(m): return m.generate_triangle_mesh())
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for style in 3:
		# [where, how wide, how high for its width, when its turn is]
		var l := []
		# [how high up, how many, how far out, how wide, how plump, when]: heaped up from a flat underside, and a storm is flat on top again
		var tiers: Array = [
			[[0, 1, 0, 1240, .15, .0], [30, 17, 540, 400, .55, .05], [75, 6, 260, 380, .62, .5]],
			[[0, 1, 0, 1240, .17, .0], [35, 18, 530, 410, .66, .05], [120, 9, 320, 390, .8, .4], [215, 5, 170, 330, .85, .62]],
			[[0, 1, 0, 1240, .20, .0], [40, 17, 520, 420, .72, .05], [130, 9, 320, 400, .9, .28], [250, 6, 200, 360, .95, .42], [370, 5, 140, 330, .95, .54], [490, 4, 110, 320, .95, .66], [600, 1, 0, 700, .22, .80], [612, 8, 310, 330, .42, .80]]][style]
		for q in tiers:
			for i in q[1]:
				var r: float = sqrt((i + .35) / q[1])
				var a: float = i * 2.39996 + q[0] * .01
				var lean: float = q[0] * .16
				l.append([Vector3(cos(a) * r * q[2] + lean, q[0] + rng.randf_range(0, 22), sin(a) * r * q[2]), q[3] * rng.randf_range(.88, 1.12) * (1.12 - r * .24), q[4], q[5] + r * (.55 if q[0] == 0 else .12) + rng.randf() * .10])
		var by := [[], [], [], []]
		for i in l.size():
			by[i % 4].append(l[i])
		var out := []
		for v in 4:
			var box: AABB = ms[v].get_aabb()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = ms[v]
			mm.instance_count = by[v].size()
			var puffs := []
			for i in by[v].size():
				var q: Array = by[v][i]
				var s: float = q[1] / box.size.x
				var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * (1.0 if q[1] < 700 else 1.08), s * q[2], s * (1.0 if q[1] < 700 else .84))), q[0])
				mm.set_instance_transform(i, t)
				mm.set_instance_custom_data(i, Color(minf(q[3], 1.0), rng.randf(), clampf(q[0].y / 560.0, 0, 1), 0))
				puffs.append([t.affine_inverse(), box.get_center(), box.size * .5, minf(q[3], 1.0), tms[v]])
			out.append([mm, puffs])
		shapes.append(out)


## a round heap with lumps on lumps, and flat below (or lumps all round)
static func _heap(v: int, flat := true) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + v
	var bumps := []
	for i in 34:
		var y := 1.0 - (1.55 if flat else 2.0) * (i + .5) / 34.0
		var a := i * 2.39996 + rng.randf_range(-.35, .35)
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		bumps.append([Vector3(cos(a) * r, y, sin(a) * r).normalized(), rng.randf_range(.30, .52), rng.randf_range(.8, 1.15)])
	var W := 38
	var H := 18
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	for j in H + 1:
		for i in W + 1:
			var th := PI * j / H
			var ph := TAU * (i % W) / W
			var d := Vector3(cos(ph) * sin(th), cos(th), sin(ph) * sin(th))
			var out := 0.0
			for b in bumps:
				var q: float = d.distance_to(b[0]) / b[1]
				if q < 1.0:
					out = maxf(out, sqrt(1.0 - q * q) * b[1] * .62 * b[2])
			var p := d * (.80 + out)
			if p.y < 0 and flat:
				p.y = -.16 * (1.0 - exp(p.y * 5.0))      # flat
			V.append(p * .5)
			N.append(Vector3.ZERO)
	for j in H:
		for i in W:
			var a := j * (W + 1) + i
			var b := a + W + 1
			for t in [[a, a + 1, b], [a + 1, b + 1, b]]:
				var n: Vector3 = (V[t[2]] - V[t[0]]).cross(V[t[1]] - V[t[0]])      # (clockwise is outside)
				var turn: bool = n.dot(V[t[0]] + V[t[1]] + V[t[2]] + Vector3(0, .1, 0)) < 0
				if turn:
					t = [t[0], t[2], t[1]]
					n = -n
				for k in t:
					I.append(k)
					N[k] += n
	# (the seam: both sides of it are the same place)
	for j in H + 1:
		var a := j * (W + 1)
		var n := N[a] + N[a + W]
		N[a] = n
		N[a + W] = n
	for i in W + 1:      # (the poles)
		N[i] = Vector3.UP
		N[H * (W + 1) + i] = Vector3.DOWN
	for i in N.size():
		N[i] = N[i].normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# ------------------------------------------------------------ which ones there are
func _wind(t: float) -> Vector2:
	return wx.way * DRIFT * t


## how much of the land under it lets that come down
func _suits(kind: String, p: Vector2) -> float:
	var n := 0.0
	for q in [Vector2.ZERO, Vector2(320, 0), Vector2(-320, 0), Vector2(0, 320), Vector2(0, -320)]:
		var a: Vector2 = p + q
		if absf(a.x) < 4090 and a.y > -4090 and a.y < 8180 and lands(kind, G.terrain.biome_at(a.x, a.y)):
			n += .2
	return smoothstep(.25, .65, n)


static func lands(kind: String, b: String) -> bool:
	match kind:
		"snow", "blizzard": return b == "peaks"
		"ash", "ashstorm": return b == "volcano"
	return not b in ["desert", "canyon", "peaks", "volcano"]


## the one that belongs to this corner of the sky at this time, or nothing
func _born(i: Vector2i, gen: int, phase: float) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([i.x, i.y, gen])
	var t0 := (gen - phase) * LIFE
	var base := (Vector2(i) + Vector2(r.randf_range(.1, .9), r.randf_range(.1, .9))) * LAT
	var mid := base + _wind(t0 + LIFE * .4)
	if absf(mid.x) > 4500 or absf(mid.y) > 4500:
		return {}
	var h: Dictionary = wx.HABIT[G.terrain.biome_at(mid.x, mid.y)]
	var sum := 0.0
	for k in WET:
		sum += h.get(k, 0)
	var dice := r.randf() * 100.0 / 1.9
	if dice > minf(sum, 42.0):
		return {}
	dice *= sum / minf(sum, 42.0)
	var kind := ""
	for k in WET:
		dice -= h.get(k, 0)
		if dice < 0:
			kind = k
			break
	if kind == "storm" and r.randf() > .32:      # most of them are only rain: thunder is something that happens now and then
		kind = "rain"
	if kind == "ashstorm" and r.randf() > .5:
		kind = "ash"
	if kind == "rain" and r.randf() < .55:
		kind = "drizzle"
	return {"kind": kind, "base": base, "t0": t0, "r": r.randf_range(520, 720) * (1.12 if kind in ["storm", "ashstorm", "blizzard"] else 1.0), "k": 0.0, "called": false, "seed": r.randi() % 1000}


func _sweep(cam: Vector3, t: float) -> void:
	var want := {}
	var jump := eye.distance_to(cam) > 350.0
	eye = cam
	if wx.force == "" and (wx.wild or not G.test and not G.shot) and G.now >= wx.fair:
		var me := (Vector2(cam.x, cam.z) - _wind(t)) / LAT
		var o := Vector2i(floori(me.x), floori(me.y))
		for x in range(-3, 4):
			for y in range(-3, 4):
				var i := o + Vector2i(x, y)
				var ph := (hash([i.x, i.y]) % 1000) / 1000.0
				var gen := floori(t / LIFE + ph)
				var key := "%d/%d/%d" % [i.x, i.y, gen]
				want[key] = true
				if not on.has(key):
					var c := _born(i, gen, ph)
					if c.is_empty():
						c = {"none": true}
					on[key] = c
	for key in on.keys():
		var c: Dictionary = on[key]
		if c.has("none"):
			if not want.has(key):
				on.erase(key)
			continue
		if c.called:
			continue
		var there: Vector2 = c.base + _wind(t)
		c.goal = _suits(c.kind, there) if want.has(key) and there.distance_to(Vector2(cam.x, cam.z)) < SEE + 700 else 0.0
		if not c.has("seen"):      # it was here before you were
			c.k = c.goal if jump or wx.fresh or there.distance_to(Vector2(cam.x, cam.z)) > SEE - 150.0 else 0.0
			c.seen = true
		if c.goal <= 0 and c.k <= 0 and not want.has(key):
			_drop(c)
			on.erase(key)


func _drop(c: Dictionary) -> void:
	if is_instance_valid(c.get("node")):
		c.node.queue_free()


## here and now. It gathers in half a minute, and stays till somebody asks for something else
func call_up(kind: String, at_: Vector2, t0: float) -> void:
	if called != null and called.kind == kind and called.at.distance_to(at_) < 1.0:
		return
	send_off()
	called = {"kind": kind, "at": at_, "t0": t0, "key": "called%s%.1f" % [kind, t0]}
	on[called.key] = {"kind": kind, "base": at_, "t0": t0, "r": 780.0 if kind in ["storm", "ashstorm", "blizzard"] else 680.0, "k": 1.0, "goal": 1.0 if G.shot else _suits(kind, at_), "called": true, "seen": true, "seed": int(absf(at_.x)) % 1000}


func send_off() -> void:
	if called != null and on.has(called.key):
		on[called.key].called = false      # and from here on it fades like the rest
		on[called.key].goal = 0.0
		on[called.key].still = true
	called = null


## all of it there already
func hurry() -> void:
	look = 0.0
	if called != null:
		on[called.key].t0 = minf(on[called.key].t0, wx.clock() - 60.0)


## [how much cloud, how much comes down]
func _age(c: Dictionary, t: float) -> Vector2:
	var s: float = t - c.t0
	if c.called or c.has("still"):
		return Vector2(smoothstep(0.0, 40.0, s), smoothstep(22.0, 42.0, s)) * smoothstep(0.0, .8, c.k)
	return Vector2(smoothstep(0.0, 130.0, s) * (1.0 - smoothstep(350.0, 475.0, s)), smoothstep(80.0, 135.0, s) * (1.0 - smoothstep(305.0, 375.0, s))) * smoothstep(0.0, .8, c.k)


func tick(dt: float, cam: Vector3) -> void:
	var t: float = wx.clock()
	look -= dt
	if wx.force in WET:
		if called == null or called.kind != wx.force or wx.where != null and called.at.distance_to(wx.where) > 1.0:
			call_up(wx.force, wx.where if wx.where != null else Vector2(cam.x, cam.z) - wx.way * 120.0, wx.since if wx.where != null else t)
	elif called != null:
		send_off()
	if called != null and G.now < wx.fair:
		send_off()
	if wx.fresh:
		hurry()
	if look <= 0:
		look = .5
		_sweep(cam, t)
	soak = -1.0
	for key in on:
		var c: Dictionary = on[key]
		if c.has("none"):
			continue
		var g: float = c.get("goal", 0.0)
		c.k = g if wx.fresh else move_toward(c.k, g, dt * (.14 if G.now < wx.fair else .035 if wx.force == "" and not c.has("still") else .06))
		var a := _age(c, t)
		c.grow = a.x * (1.0 - G.main.sky.clear_k)
		c.fall = a.y * (1.0 - G.main.sky.clear_k)
		c.at = c.base + (Vector2.ZERO if c.called or c.has("still") else _wind(t))
		_show(c, cam, dt)
		_bolts(c, cam, t, dt)
	for key in on.keys():
		if on[key].has("still") and on[key].k <= 0:
			_drop(on[key])
			on.erase(key)
	for i in range(beats.size() - 1, -1, -1):
		if G.now > beats[i][0]:
			Sfx.ui(beats[i][1], beats[i][2] - (0.0 if wx.v_open > .5 else 14.0) - (4.0 if wx.roof > .5 else 0.0), beats[i][3])
			beats.remove_at(i)


# ------------------------------------------------------------ what it looks like
func _show(c: Dictionary, cam: Vector3, _dt: float) -> void:
	var d: float = c.at.distance_to(Vector2(cam.x, cam.z))
	if c.grow < .004 or d > SEE + 600:
		if is_instance_valid(c.get("node")):
			c.node.visible = false
		return
	if not is_instance_valid(c.get("node")):
		_make(c)
	var h: float = maxf(G.terrain.h(c.at.x, c.at.y), 0.0)
	var up = maxf(DEEP, h + 170.0) + (c.seed % 7) * 6.0
	c.y = lerpf(c.y, up, minf(1.0, _dt * .06)) if c.has("y") and not wx.fresh else up
	var z: float = c.r / SIZE
	var n: Node3D = c.node
	n.visible = true
	n.position = Vector3(c.at.x, c.y, c.at.y)
	n.scale = Vector3.ONE * z
	c.flare = maxf(0.0, c.get("flare", 0.0) - _dt * 3.2)
	var dark: float = smoothstep(.25, .95, c.grow) * wx.KIND[c.kind].dark * 1.2
	var st := Vector4(c.grow, clampf(dark, 0, .92), c.flare * (.55 + .45 * sin(G.now * 67.0)), smoothstep(.2, .8, c.grow) if c.kind in ["ash", "ashstorm"] else 0.0)
	for q in c.puffs:
		q.set_instance_shader_parameter("state", st)
	c.veil.visible = c.fall > .01
	if c.veil.visible:
		var low: float = G.terrain.h(c.at.x, c.at.y) - 40.0
		var tall: float = c.y + 45.0 - low
		c.veil.global_transform = Transform3D(Basis.from_scale(Vector3(c.r * .84, tall, c.r * .84)), Vector3(c.at.x, low + tall * .5, c.at.y))
		c.veil.set_instance_shader_parameter("amount", c.fall * lerpf(.45, 1.0, clampf(maxf(wx.KIND[c.kind].get("rain", 0.0), maxf(wx.KIND[c.kind].get("snow", 0.0), wx.KIND[c.kind].get("ash", 0.0))), 0, 1)))
		c.veil.set_instance_shader_parameter("around", Vector4(c.at.x, c.at.y, c.r * .84, c.seed))
	# are we in it?
	if d < c.r * 1.15 and cam.y > c.y - 80.0 and cam.y < c.y + 800.0 * z:
		var p := (cam - n.position) / z
		for s in shapes[LOOKS[c.kind]]:
			var m := inside(s[1], p, c.grow)
			soak = maxf(soak, m * z if m > 0 else m)
		gloom = clampf(dark, 0, .92) * (1.0 - smoothstep(0.0, 420.0, p.y))


## how many metres of cloud there are round p at the least, or -1: it is not in it. x: where it stands, and tm its real shape
static func deep(tm: TriangleMesh, x: Transform3D, p: Vector3) -> float:
	var o := p
	var n := 0
	var near := 1e6
	for i in 12:      # as many times out as in: outside
		var h := tm.intersect_ray(o, Vector3.UP)
		if h.is_empty():
			break
		if i == 0:
			near = (x.basis * (h.position - p)).length()
		n += 1
		o = h.position + Vector3(0, 1e-4, 0)
	if n % 2 == 0:
		return -1.0
	for d in [Vector3.DOWN, Vector3(1, .02, .01), Vector3(-1, .01, .02), Vector3(.02, .01, 1), Vector3(.01, .02, -1)]:
		var h := tm.intersect_ray(p, d.normalized())
		if not h.is_empty():
			near = minf(near, (x.basis * (h.position - p)).length())
	return near


static func inside(puffs: Array, p: Vector3, grow: float) -> float:
	var most := -1.0
	for q in puffs:
		var form := smoothstep(q[3] * .62, q[3] * .62 + .38, grow)
		if form > .5:
			var l: Vector3 = q[0] * p
			if ((l - q[1]) / q[2]).abs()[((l - q[1]) / q[2]).abs().max_axis_index()] < 1.0:
				most = maxf(most, deep(q[4], q[0].affine_inverse(), l))
	return most


func _make(c: Dictionary) -> void:
	var n := Node3D.new()
	add_child(n)
	n.rotation.y = c.seed * .37
	c.node = n
	c.puffs = []
	for s in shapes[LOOKS[c.kind]]:
		var q := MultiMeshInstance3D.new()
		q.multimesh = s[0]
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.add_child(q)
		c.puffs.append(q)
	n.rotation.y = 0.0      # (so that the eye can be looked for in it without turning)
	var m := MeshInstance3D.new()
	m.mesh = drum
	m.material_override = G.shader_mat("curtain", {"col": FALL[c.kind], "flake": 1.0 if c.kind in ["snow", "blizzard", "ash"] else 0.0}).duplicate()
	m.material_override.render_priority = -100
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	m.top_level = true
	c.veil = m


# ------------------------------------------------------------ what it is like in one place
## everything that is over p, as far as it matters there: {names of weather.gd: how much}, plus which one it mostly is, and how much of it
func at(p: Vector3) -> Dictionary:
	var out := {}
	var kind := ""
	var most := 0.0
	var low := 1e6
	for key in on:
		var c: Dictionary = on[key]
		if c.has("none") or not c.has("y") or c.get("grow", 0.0) <= 0:
			continue
		var d: float = c.at.distance_to(Vector2(p.x, p.z)) / c.r
		if d > 1.7:
			continue
		var over: float = c.grow * smoothstep(1.55, .80, d)
		var here: float = c.fall * smoothstep(.98, .66, d)
		var K: Dictionary = wx.KIND[c.kind]
		for n in K:
			var v: float = K[n] * (over if n in ["cover", "dark"] else here)
			if n in ["wind", "haze"]:
				v = lerpf(1.0, K[n], here)
			out[n] = maxf(out.get(n, 0.0), v)
		if over > most:
			most = over
			kind = c.kind
			low = c.y
	return {"v": out, "kind": kind, "much": most, "y": low}


# ------------------------------------------------------------ lightning: that cloud, that moment, for everybody
func _bolts(c: Dictionary, cam: Vector3, t: float, _dt: float) -> void:
	var b: float = wx.KIND[c.kind].get("bolt", 0.0)
	if b <= 0 or c.fall < .3 or not c.has("y"):
		return
	var q := floori(t / 3.4)
	if c.get("last", -1) == q:
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([c.seed, int(c.t0), q])
	if r.randf() > b * 3.2:
		c.last = q
		return
	if t < q * 3.4 + r.randf() * 2.6:
		return
	c.last = q
	strike(c, cam, r)


## for a picture: right now, out of the nearest one
func strike_near(cam: Vector3) -> void:
	var best = null
	for key in on:
		var c: Dictionary = on[key]
		if c.has("y") and wx.KIND[c.kind].get("bolt", 0.0) > 0 and (best == null or c.at.distance_to(Vector2(cam.x, cam.z)) < best.at.distance_to(Vector2(cam.x, cam.z))):
			best = c
	if best != null:
		var r := RandomNumberGenerator.new()
		r.seed = randi()
		strike(best, cam, r)


func strike(c: Dictionary, cam: Vector3, r: RandomNumberGenerator) -> void:
	var a := r.randf() * TAU
	var o: Vector2 = c.at + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * c.r * .72
	var p := Vector3(o.x, G.terrain.h(o.x, o.y), o.y)
	var d := Vector2(cam.x - p.x, cam.z - p.z).length()
	if d > 5200.0:
		return
	hits += 1
	c.flare = 1.0
	if r.randf() < .62 and d < 3400.0:
		var from_ := Vector3(p.x + r.randf_range(-70, 70), c.y + 6.0, p.z + r.randf_range(-70, 70))      # out of the cloud, and down
		G.fx.bolt(from_, p, "storm", 1.0 + d * .0055, .34, 6, .10)
		if d < 500.0:
			G.fx.burst(p + Vector3(0, .5, 0), "storm", 14, 12, .5, .5)
	wx.flash = maxf(wx.flash, clampf(1.15 - d / 950.0, 0.0, 1.0) * wx.v_open)
	if d > EAR:
		return
	var what := "thunder" if d < 330.0 else "thunder_mid" if d < 900.0 else "thunder_far"
	beats.append([G.now + d / 340.0, what, lerpf(3.0, -24.0, pow(d / EAR, .8)), r.randf_range(.92, 1.06)])


func reset() -> void:
	for key in on:
		if not on[key].has("none"):
			_drop(on[key])
	on.clear()
	called = null
	beats.clear()
	look = 0.0
	eye = Vector3.INF
