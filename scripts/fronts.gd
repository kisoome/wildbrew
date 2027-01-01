extends Node3D
## In the desert, now and then,
## a wall of sand a kilometre across that rolls through and falls to dust before it gets anywhere else.
const PUFFS := 72
const R := Vector3(200, 175, 470)      # half as deep, how high, half as wide
const RUN := 1950.0
const HOME := Vector3(2150, 0, 1870)   # the middle of the desert
const DRY := ["desert", "canyon"]
var wx
var sand_m: ShaderMaterial
var sand := []
var puff := []            # [where it belongs, how large, turn, how much of it there is]
var c := Vector3.ZERO     # the storm: where, and how much of it is left
var pw := 0.0
var pw_goal := 0.0
var from = null           # called up by hand: where it set out, and when
var t0 := 0.0
var look := 0.0
var was := ""
var open_at := Vector3.ZERO      # somebody has made room up there
var open_t := -1.0
var open_r := -1000.0
var foot := 0.0           # the ground it runs over
var foot_goal := 0.0


func setup(w) -> void:
	wx = w
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	sand_m = G.shader_mat("cloud", {"roam": 0.0, "fray": 130.0, "lumps": .12}).duplicate()
	for v in 4:
		sand.append(_many(v, PUFFS / 4, sand_m))
	for i in PUFFS:
		# most of them in front, where it rolls; the rest over the top and down the back
		var u := rng.randf_range(-1, 1)
		var a := rng.randf_range(-.05, 1.25) if i % 3 else rng.randf_range(1.2, 2.9)
		var edge := sqrt(maxf(.06, 1.0 - u * u * .92))
		puff.append([Vector3(cos(a) * R.x * edge * .72, maxf(-.02, sin(a)) * R.y * edge * .62, u * R.z), rng.randf_range(150, 290) * (.55 + .45 * edge), rng.randf() * TAU, 0.0, rng.randf_range(.10, .22), 0.0])


func _many(v: int, n: int, m: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = load("res://scripts/cells.gd")._heap(v + 10, false)
	for i in mm.mesh.get_surface_count():
		mm.mesh.surface_set_material(i, m)
	mm.instance_count = n
	var q := MultiMeshInstance3D.new()
	q.multimesh = mm
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.custom_aabb = AABB(Vector3(-9000, -600, -9000), Vector3(18000, 2400, 18000))
	q.visible = false
	add_child(q)
	return q


## how deep in the sand somebody is, 0..1
func inside(p: Vector3) -> float:
	if pw < .02:
		return 0.0
	var d := p - c
	var w: Vector2 = wx.way
	var q := Vector3(d.x * w.x + d.z * w.y, maxf(0.0, d.y), d.z * w.x - d.x * w.y) / R
	return smoothstep(1.0, .62, q.length()) * pw


## how much of a storm there can be at p: none where there is no sand, and less and less on the way there
func _room(p: Vector3) -> float:
	var w := Vector3(wx.way.x, 0, wx.way.y)
	var s := Vector3(-w.z, 0, w.x)
	var n := 0.0
	for a in [-140.0, 60.0, 260.0, 430.0]:
		for b in [-330.0, 0.0, 330.0]:
			var q: Vector3 = p + w * a + s * b
			if _dry(q):
				n += 1.0
	return smoothstep(.30, .85, n / 12.0)


func _dry(q: Vector3) -> bool:
	return absf(q.x) < 4090 and q.z > -4090 and q.z < 8180 and G.terrain.biome_at(q.x, q.z) in DRY and G.terrain.h(q.x, q.z) > .5


func tick(dt: float, cam: Vector3) -> void:
	if open_t >= 0:
		open_t += dt
		open_r = 1700.0 * (1.0 - exp(-open_t * .42)) if open_t < 40.0 else open_r - dt * 70.0      # afterwards the little white ones come back
		if open_r < -200.0:
			open_t = -1.0
			open_r = -1000.0
		for m in G.main.sky.mats:
			m.set_shader_parameter("fair", Vector3(open_at.x, open_at.z, open_r))
	# ---- the wall
	var on := false
	var now_: float = wx.clock()
	if wx.force == "sandstorm":
		if from == null and G.terrain.biome_at(cam.x, cam.z) in DRY:
			from = Vector3(cam.x, 0, cam.z) - Vector3(wx.way.x, 0, wx.way.y) * 620.0
			t0 = now_
		on = from != null
		if on:
			c = from + Vector3(wx.way.x, 0, wx.way.y) * (now_ - t0) * 19.0
			if now_ - t0 > 110.0:
				from = null
				wx.force = ""
				on = false
	elif wx.force == "":
		from = null
		if wx.natural("desert") == "sandstorm":
			on = true
			var m: float = wx.slot()
			var off := (hash("way%d" % int(m)) % 1000) / 1000.0 - .5
			c = HOME + Vector3(wx.way.x, 0, wx.way.y) * (fposmod(m, 1.0) - .5) * RUN + Vector3(-wx.way.y, 0, wx.way.x) * off * 700.0
			on = fposmod(m, 1.0) > .02 and fposmod(m, 1.0) < .97
	was = wx.force
	c.y = foot
	if on and G.now < wx.fair:
		on = false
	look -= dt
	if look < 0:
		look = .5
		pw_goal = _room(c) if on else 0.0
		if pw_goal > 0 or pw > 0:
			var hy := 0.0
			for i in 5:
				hy += maxf(G.terrain.h(c.x + [0, 120, -120, 0, 0][i], c.z + [0, 0, 0, 260, -260][i]), 0.0) / 5.0
			foot_goal = hy - 12.0
			for q in puff:
				var p := _at(q)
				q[3] = 1.0 if _dry(p) else 0.0
	foot = lerpf(foot, foot_goal, minf(1.0, dt * .5)) if not wx.fresh else foot_goal
	c.y = foot
	pw = move_toward(pw, pw_goal, dt * .22) if not wx.fresh else pw_goal
	for q in sand:
		q.visible = pw > .02
	var fm: ShaderMaterial = wx.fog.material_override
	fm.set_shader_parameter("wall", Vector4(c.x, c.y, c.z, pw))
	if pw > .02:
		fm.set_shader_parameter("wall_r", R)
		fm.set_shader_parameter("wall_d", wx.way)
		sand_m.set_shader_parameter("paint", Color(.83, .63, .40, .96))
		sand_m.set_shader_parameter("foot", c.y)
		var turn := atan2(wx.way.x, wx.way.y) - PI / 2
		for i in PUFFS:
			var q: Array = puff[i]
			q[5] = move_toward(q[5], q[3], dt * .25) if not wx.fresh else q[3]
			var s: float = q[1] * q[5] * smoothstep(0.0, .9, pw) * (1.0 + .10 * sin(G.now * q[4] * 2.0 + q[2]))
			var mm: MultiMesh = sand[i % 4].multimesh
			var p := _at(q)
			# it tumbles over forward as it comes
			var b := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, -G.now * q[4]) * Basis(Vector3.UP, q[2])
			mm.set_instance_transform(i / 4, Transform3D(b * Basis.from_scale(Vector3.ONE * maxf(s, .001) / mm.mesh.get_aabb().size), p))      # as high as they are wide: round
			mm.set_instance_custom_data(i / 4, Color(0, 0, 0, 0))


func _at(q: Array) -> Vector3:
	var w := Vector3(wx.way.x, 0, wx.way.y)
	return Vector3(c.x, c.y, c.z) + w * q[0].x + Vector3(-w.z, 0, w.x) * q[0].z + Vector3(0, q[0].y, 0)
