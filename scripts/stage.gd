extends "res://scripts/caster.gd"
## Showmanship: the comic frames, the light and the very large explosions that the biggest spells share.
var fine_m: SphereMesh
var quad_m: QuadMesh
var cut_m: Mesh
var pane_m: Array = []


var copy := false        # a clone is casting this one


const BURN := [Color(1, .95, .55), Color(1, .45, .08), Color(.17, .10, .10)]
const DUSK := [Color(1, .92, 1), Color(.68, .30, 1), Color(.10, .05, .22)]


func pp() -> Vector3:
	return own.global_position


func _right(f: Vector3) -> Vector3:
	return f.cross(Vector3.UP).normalized()


## which way something lies, along the ground
func _toward(p: Vector3) -> Vector3:
	var d = p - pp()
	d.y = 0
	return d.normalized() if d.length() > 1.0 else own.facing()


## your camera steps back, and you keep it: where you look is where you look
func _back_off(d: float, secs: float, side := 0.0, up := 0.0) -> void:
	if not ghost and not copy:
		own.zoom(d, secs, side, up)


## fully charged: a small sign that there is no more to come
func _full(p: Vector3, c: Color) -> void:
	_snd("time", -2, 1.6)
	G.fx.dome(p, 7, c, .35)
	_shake(.18)


## a soft ball of light, one unit wide
func _glow(c: Color, power := 1.2, soft := 2.6, parent: Node = null) -> MeshInstance3D:
	var m := _ball(G.shader_mat("glow", {"col": c, "power": power, "soft": soft}), Vector3.ZERO, parent)
	m.extra_cull_margin = 60
	return m


## a ring of pushed air that opens across `n` and drifts along it
func _hoop(p: Vector3, n: Vector3, r0: float, r1: float, life: float, c: Color, drift := 0.0, wide := .28) -> void:
	if quad_m == null:
		quad_m = QuadMesh.new()
		quad_m.size = Vector2(2, 2)
	var mt: ShaderMaterial = G.shader_mat("hoop", {"col": c, "wide": wide})
	var m: MeshInstance3D = G.fx.mi(quad_m, mt, p)
	m.extra_cull_margin = 60
	var t := 0.0
	while t < life:
		var u := t / life
		_face(m, p + n * drift * u, n, lerpf(r0, r1, 1.0 - pow(1.0 - u, 3.0)))
		mt.set_shader_parameter("amt", (1.0 - u) * (1.0 - u) * 1.6)
		await frame()
		t += mine()
	m.queue_free()


## hair-thin lines of light drawn straight in
func _glints(to: Node3D, r: float, n: int, c: Color, time := .28, w := .012) -> void:
	for i in n:
		_glint(to, G.rv().normalized() * r * randf_range(.7, 1.3), c, time * randf_range(.7, 1.3), w)


func _glint(to: Node3D, off: Vector3, c: Color, time: float, w: float) -> void:
	if cut_m == null:
		_cut_mesh()
	var m: MeshInstance3D = G.fx.mi(cut_m, _plain(c), to.global_position + off)
	var d := off.normalized()
	var t := 0.0
	while t < 1.0 and is_instance_valid(to):
		var p := to.global_position + off * (1.0 - t * t)
		var y: Vector3 = (G.player.cam.global_position - p).normalized().cross(d).normalized()
		m.global_transform = Transform3D(Basis(d * off.length() * .22 * (1.0 - t * .7), y * w * sin(t * PI), y.cross(d)), p)
		await frame()
		t += mine() / time
	m.queue_free()


## a beat of comic book: [[style, paper, pen, seconds], ...]
func _ink(p: Vector3, l: Array) -> void:
	if not ghost or _near_me():
		G.fx.comic(p, l)


## the colour a spell throws over the whole country
func _tone(c: Color, a: float, secs: float) -> void:
	if not ghost or _near_me():
		G.fx.grade(c, a, secs)


## round however close you stand
func _ball(mat: Material, p := Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	if fine_m == null:
		fine_m = SphereMesh.new()
		fine_m.radius = 1.0; fine_m.height = 2.0; fine_m.radial_segments = 72; fine_m.rings = 36
	return G.fx.mi(fine_m, mat, p, parent)


## one instant colour, no shading
func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## a seal of letters, one unit wide, lying across `n`
func _seal(r: float, cols: Array, spin := .5, star := 0.0, parent: Node = null) -> MeshInstance3D:
	if quad_m == null:
		quad_m = QuadMesh.new()
		quad_m.size = Vector2(2, 2)
	var m: MeshInstance3D = G.fx.mi(quad_m, G.shader_mat("rune", {"col": cols[1], "hot": cols[0], "spin": spin, "star": star, "amt": 0.0}), Vector3.ZERO, parent)
	m.scale = Vector3.ONE * r
	m.extra_cull_margin = 60
	return m


func _face(m: Node3D, p: Vector3, n: Vector3, r: float) -> void:
	n = n.normalized()
	m.global_transform = Transform3D(Basis.looking_at(n, Vector3.UP if absf(n.y) < .98 else Vector3.RIGHT) * Basis.from_scale(Vector3.ONE * maxf(r, .01)), p)


## one lobe of fire: swells, boils, blackens, climbs, falls apart
func _lobe(p: Vector3, r: float, cols: Array, life: float, up: Vector3, delay := 0.0, cool := .5) -> void:
	if delay > 0:
		await G.wait(delay)
	var mt: ShaderMaterial = G.shader_mat("crust", {"hot": cols[0], "mid": cols[1], "dark": cols[2], "seed": randf() * 7.0, "heat": 1.0})
	var m := _ball(mt, p)
	m.extra_cull_margin = r
	m.rotation = G.rv(3.0)
	var w := G.rv(.10)
	var t := 0.0
	while t < life:
		m.scale = Vector3.ONE * r * (.12 + .88 * (1.0 - pow(1.0 - minf(1.0, t / (life * .30)), 3.0))) * (1.0 + .16 * t / life)
		m.global_position = p + up * (1.0 - pow(1.0 - t / life, 2.2))
		m.rotation += w * tick()
		mt.set_shader_parameter("heat", clampf(1.0 - (t / life - .05) / cool, 0, 1))
		mt.set_shader_parameter("gone", smoothstep(.58, 1.0, t / life))
		await frame()
		t += tick()
	m.queue_free()


## the kind of explosion that has weather: a heart, a ring of lobes, a stem and a cap
var met_to := Vector3.INF
var flowing := false     # is there a river of light going?
var flow_d := Vector3.FORWARD     # and which way, and how far
var flow_l := 0.0


## a big thrown thing, and something as big coming the other way. 0: nothing there, 1: they are pushing, 2: it is gone
## (and just after winning, met_to is where the other one stands)
func _met(n: Node3D, R: float, d: Vector3, pw: float, cols: Array, dt: float) -> int:
	var c: Dictionary = G.main.clash.meet(self, own.mid(), n.global_position + d * R * .9, d, R, pw, cols, R)
	met_to = c.get("to", Vector3.INF)
	if c.has("burst"):
		_batted(n.global_position, R, cols, -(c.way as Vector3))
		return 2
	if c.has("lost"):
		var p := n.global_position
		G.fx.dome(p, R * 3, cols[1], .4)
		G.fx.streaks(p, "light", 20, 26, .5 + R * .05, .5)
		for i in 2:
			_hoop(p, d, R * .5, R * (2.4 + i), .5, cols[1], 0.0, .14)
		return 2
	if not c.has("at"):
		return 0
	own.cast_k = "blast"
	own.cast_n = .56
	own.cast_t = .4
	n.global_position = n.global_position.lerp(c.at - c.line * R * .9, 1.0 - exp(-dt * 10)) + c.get("shake", Vector3.ZERO)
	return 1


## the same for things that fall and cannot be argued with by anything but hands. p: the middle of it.
## 0: nobody there, 1: held up, and where that puts it is in held_at; 2: it is over
var held_at := Vector3.ZERO


func _borne(p: Vector3, d: Vector3, R: float, pw: float, cols: Array, dt: float) -> int:
	var c: Dictionary = G.main.clash.brace.met(self, p + d * R, d, R, pw, cols)
	if c.is_empty():
		return 0
	if c.has("lost"):
		return 2
	held_at = p.lerp(c.at - c.line * R, 1.0 - exp(-dt * 12)) + c.shake
	return 1


## sent back where it came from, and further. It goes off where it bothers nobody
func _batted(p: Vector3, R: float, cols: Array, d: Vector3) -> void:
	var up := (d * Vector3(1, .3, 1) + Vector3(0, 1.1, 0)).normalized()
	var b := Node3D.new()
	add_child(b)
	b.global_position = p
	_ball(_plain(cols[0]), Vector3.ZERO, b)
	_glow(cols[1], 1.5, 1.9, b).scale = Vector3.ONE * 2.2
	var tr: Node = G.fx.trail(b, "light", R * .8, 30, .6)
	_snd("whoosh_big", 5, .8)
	var t := 0.0
	while t < 1.0:
		await frame()
		t += tick() / 1.1
		b.global_position = p + up * (160.0 + R * 6.0) * (1.0 - pow(1.0 - minf(t, 1.0), 2.0))
		b.scale = Vector3.ONE * R * (1.0 - .25 * t)
	var q := b.global_position
	if is_instance_valid(tr):
		tr.dead = true
	b.queue_free()
	_flash(cols[1], .4)
	Sfx.at("boom_l", q, 12, .6)
	G.fx.light(q, cols[1], 160, 14, .6)
	G.fx.dome(q, R * 7.0, cols[1], .7)
	G.fx.streaks(q, "light", 40, R * 9.0, 1.0, .8)
	for i in 3:
		_hoop(q, Vector3.UP.lerp(up, .5).normalized(), R, R * (5.0 + i * 2.5), .9 + i * .2, cols[1], 0.0, .10)


## a whole one, in pieces: up, out, and gone before they are anybody's problem
func _smashed(p: Vector3, R: float, d: Vector3, col := Color("8a7a68")) -> void:
	var z := clampf(R / 8.0, .7, 6.0)
	_snd("nuke", 1, 1.0)
	Sfx.at("rubble", p, 12, .5)
	G.fx.light(p, Color("ffb060"), 120 + R * 4, 12, .5)
	G.fx.dome(p, R * 2.2, Color("ffc890"), .45)
	for i in 10:
		G.fx.puffs(p + G.rv(R * .7), 4.0 * z, "earth", 4, 1.8 + z * .2, Color(.60, .52, .44), .5, -.2)
	var l := []
	for i in 46:
		var m := MeshInstance3D.new()
		m.mesh = G.mesh("rock_%d" % (i % 3))
		m.material_override = G.shader_mat("toon_both", {"tint": col.lerp(Color.WHITE, randf() * .15), "rim": .2})
		add_child(m)
		m.extra_cull_margin = 40
		var u := G.rv(1.0).normalized()
		m.global_position = p + u * R * randf_range(.3, .9)
		m.scale = Vector3.ONE * R * randf_range(.10, .34)
		l.append([m, (u * .9 + d * .9 + Vector3(0, .5, 0)).normalized() * randf_range(18, 46) * (1.0 + R * .025), G.rv(2.4), m.scale.x])
	var t := 0.0
	while t < 2.6:
		await frame()
		var dt := minf(.05, tick())
		t += dt
		for q in l:
			q[1].y -= 11.0 * dt
			q[0].global_position += q[1] * dt
			q[0].rotation += q[2] * dt
			q[0].scale = Vector3.ONE * maxf(.01, q[3] * (1.0 - smoothstep(1.1, 2.6, t)))
	for q in l:
		q[0].queue_free()


## what leaves one hand leaves the other three as well. The beams of light that run for a while: three more, side by side
func _fan(tube: Mesh, cols: Array) -> Array:
	var l := []
	if own.has_state("arms") and own.get("more") != null and not copy:
		for i in 3:
			var m: MeshInstance3D = G.fx.mi(tube, G.shader_mat("beam", {"veil": 0.0, "hot": Color(1, 1, 1), "mid": cols[1], "edge": cols[2]}))
			m.extra_cull_margin = 200
			m.visible = false
			l.append(m)
	return l


func _fan_lay(l: Array, e: Vector3, d: Vector3, w: float, R: float) -> void:
	if l.is_empty() or own.more == null:
		return
	var s := d.cross(Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT).normalized()
	for i in 3:
		var o: Vector3 = own.more.palms[i]
		var to: Vector3 = e + s.rotated(d, TAU * (i / 3.0 + .08)) * (R * 1.5 + .5)
		var v := to - o
		l[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, v.normalized())) * Basis.from_scale(Vector3(w * .6, maxf(1.0, v.length()), w * .6)), o)
		l[i].material_override.set_shader_parameter("len", maxf(1.0, v.length()))
		l[i].material_override.set_shader_parameter("noz", 1.5 + R)
		l[i].material_override.set_shader_parameter("thin", .42)
		l[i].visible = true


func aloft(p: Vector3, r: float) -> bool:
	return p.y - ter.surf(p).y > r


func _inferno(p: Vector3, r: float, cols: Array, life := 5.0, mushroom := true) -> void:
	_lobe(p + Vector3(0, r * .25, 0), r * .72, cols, life * .8, Vector3(0, r * .5, 0))
	var up := aloft(p, r * .8)      # nothing under it: then its skirt hangs in the air with the rest
	for i in 7:
		var a := i * TAU / 7 + G.to(.3)
		var o := Vector3(cos(a), .0, sin(a))
		_lobe((ter.surf(p + o * r * .45) if not up else p + o * r * .45 - Vector3(0, r * .22, 0)) + Vector3(0, r * .12, 0), r * randf_range(.30, .44), cols, life * randf_range(.55, .8), o * r * .55 + Vector3(0, r * randf_range(.05, .3), 0), .04 + i % 3 * .05, .42)
	if mushroom:
		for i in 4:
			_lobe(p + Vector3(G.to(.1) * r, r * (.35 + i * .30), G.to(.1) * r), r * (.40 - i * .03), cols, life * (.95 + i * .05), Vector3(0, r * .55, 0), .22 + i * .10, .60)
		for i in 7:
			var a := i * TAU / 7
			var o := Vector3(cos(a), 0, sin(a))
			_lobe(p + o * r * .28 + Vector3(0, r * 1.45, 0), r * randf_range(.40, .50), cols, life * 1.2, o * r * .42 + Vector3(0, r * .62, 0), .50 + i % 3 * .05, .70)
		_lobe(p + Vector3(0, r * 1.75, 0), r * .66, cols, life * 1.25, Vector3(0, r * .75, 0), .55, .75)


func tick() -> float:
	return get_process_delta_time() * G.ts


func frame() -> Signal:
	return get_tree().process_frame


## bright scraps that arc out of a blast and trail smoke behind them
func _fling(p: Vector3, n: int, v: float, el: String, w := .7, life := 2.4) -> void:
	for i in n:
		_scrap(p, (G.rv(1.0) + Vector3(0, 1.0, 0)).normalized() * v * randf_range(.55, 1.15), el, w * randf_range(.6, 1.3), life * randf_range(.7, 1.1))


func _scrap(p: Vector3, v: Vector3, el: String, w: float, life: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	var tr = G.fx.trail(n, el, w, 26, .55)
	var t := 0.0
	while t < life:
		await frame()
		var dt := minf(.05, tick())
		t += dt
		v.y -= 22.0 * dt
		n.global_position += v * dt
		if n.global_position.y < G.terrain.h(n.global_position.x, n.global_position.z):
			G.fx.puffs(n.global_position, w * 1.8, el, 5, .8)
			break
	if is_instance_valid(tr):
		tr.dead = true
	n.queue_free()


## a lump of the country, cut clean: turf on top, soil at the sides
func _slab(p: Vector3, r: float, thick: float) -> MeshInstance3D:
	var n := rng.randi_range(4, 6)
	var pts := []
	for i in n:
		var a := i * TAU / n + rng.randf_range(-.35, .35)
		pts.append(Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(.72, 1.1))
	var g: Color = _turf(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3):
		var nn := (c - a).cross(b - a).normalized()
		if nn.dot(out) < 0:
			var z := b
			b = c
			c = z
			nn = -nn
		for q in [a, b, c]:
			st.set_color(col); st.set_normal(nn); st.add_vertex(q)
	var skew := Vector3(rng.randf_range(-.3, .3), 0, rng.randf_range(-.3, .3)) * r
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % n]
		var a2 := a * .8 + skew - Vector3(0, thick * rng.randf_range(.8, 1.0), 0)
		var b2 := b * .8 + skew - Vector3(0, thick, 0)
		var o := (a + b).normalized()
		var s := Color(.30, .165, .085).lerp(Color(.21, .11, .06), rng.randf())
		tri.call(Vector3.ZERO, a, b, g, Vector3.UP)
		tri.call(a, b, a2, s, o); tri.call(b, b2, a2, s, o)
		tri.call(skew - Vector3(0, thick, 0), a2, b2, s * .7, Vector3.DOWN)
	var m: MeshInstance3D = G.fx.mi(st.commit(), G.kind_mat("toon"), p)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return m


func _turf(p: Vector3) -> Color:
	return {"desert": Color(.80, .58, .28), "mesa": Color(.70, .32, .12), "snow": Color(.72, .82, .92), "peaks": Color(.62, .72, .84), "volcano": Color(.10, .08, .09)}.get(G.terrain.biome_at(p.x, p.z), Color(.22, .46, .09))


## it hangs, it turns, it remembers it is heavy
func _toss(m: MeshInstance3D, v: Vector3, hang: float) -> void:
	var w := G.rv(1.6)
	var t := 0.0
	var p := m.global_position
	var big := m.get_aabb().get_longest_axis_size()
	var up := v
	while t < hang + 4.0:
		await frame()
		var dt := minf(.05, tick())
		t += dt
		if t < hang:
			up = up.lerp(Vector3(0, .25, 0), minf(1.0, dt * 1.9))
		else:
			up.y -= 24.0 * dt
		p += up * dt
		m.rotation += w * dt * (.35 if t < hang else 1.2)
		m.global_position = p
		m.visible = G.player.cam.global_position.distance_to(p) > 6.0 + big and p.distance_to(G.player.global_position) > 2.5 + big * .5
		if t > hang and p.y < G.terrain.h(p.x, p.z) - .2:
			G.fx.dust(p, 1.4)
			break
	if t > hang and is_instance_valid(m):
		var tw := m.create_tween()
		m.visible = true
		tw.tween_interval(randf_range(9.0, 14.0))
		tw.tween_property(m, "scale", Vector3.ONE * .01, .6)
		tw.tween_callback(m.queue_free)


## the sky breaks like a window
func _panes(c: Vector3, r: float, n := 60, cols := []) -> void:
	if pane_m.is_empty():
		for i in 5:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var k := 3 + i % 3
			var l := []
			for j in k:
				var a := j * TAU / k + randf_range(-.4, .4)
				l.append(Vector3(cos(a), sin(a), 0) * randf_range(.55, 1.1))
			for j in k:
				st.set_uv(Vector2(1, randf())); st.add_vertex(Vector3.ZERO)
				st.set_uv(Vector2(0, randf())); st.add_vertex(l[j])
				st.set_uv(Vector2(0, randf())); st.add_vertex(l[(j + 1) % k])
			pane_m.append(st.commit())
	for i in n:
		var d := G.rv(1.0).normalized()
		d.y = absf(d.y) * .9 + .05
		_pane(c + d * r * randf_range(.55, 1.0), d, r, cols)


func _pane(p: Vector3, d: Vector3, r: float, cols: Array) -> void:
	var o := {"col": cols[1], "rim": cols[0]} if cols.size() > 1 else {}
	var m: MeshInstance3D = G.fx.mi(pane_m.pick_random(), G.shader_mat("glass", o), p)
	m.scale = Vector3.ONE * r * randf_range(.08, .24)
	m.look_at(p + d, Vector3.RIGHT)
	var v := d * randf_range(-3, 5) + Vector3(0, randf_range(-2, 5), 0)
	var w := G.rv(2.4)
	var t := 0.0
	while t < 2.2:
		await frame()
		var dt := minf(.05, tick())
		t += dt
		v.y -= 17.0 * dt * minf(1.0, t * 1.6)
		m.global_position += v * dt
		m.rotation += w * dt
		m.material_override.set_shader_parameter("amt", clampf((2.2 - t) * 1.6, 0, 1))
	m.queue_free()


const BOLT := [Color(.93, .98, 1), Color(.30, .52, 1)]


## lightning that runs along the ground, forks, and does not know when to stop
func _root(p: Vector3, a: float, n := 9, step := 6.0, w := .10) -> void:
	_roots(p, [a], n, step, w)


func _roots(p: Vector3, dirs: Array, n: int, step: float, w: float, life := 1.0) -> void:
	var l := []
	for a in dirs:
		_run(l, p, a, n, step, 0.0, 1.0 / n, 1.0)
	G.fx.arc(l, w, BOLT, life, n * .035, .22)


func _run(l: Array, p: Vector3, a: float, n: int, step: float, t0: float, dt: float, th: float) -> void:
	var pts := PackedVector3Array([p + Vector3(0, .5, 0)])
	var q := p
	var kids := []
	for i in n:
		a += G.to(.42)
		var z: Vector3 = ter.surf(q + Vector3(cos(a), 0, sin(a)) * step * randf_range(.7, 1.2)) + Vector3(0, .35, 0)
		var c: PackedVector3Array = G.fx.crook(q, z, .20)
		for k in range(1, c.size()):
			var g: float = maxf(G.terrain.h(c[k].x, c[k].z), .0) + .22
			pts.append(Vector3(c[k].x, maxf(c[k].y, g), c[k].z))
		if i % 2 == 0 and th > .8:
			ter.daub(z, 1.6, 0, 1.0)
		if i > 0 and randf() < .30 and th > .4:
			kids.append([z, a + (1.0 if randf() < .5 else -1.0) * randf_range(.5, 1.0), t0 + dt * (i + 1)])
		q = z
	l.append([pts, th, t0, minf(1.0, t0 + dt * n)])
	for k in kids:
		_run(l, k[0], k[1], 3 + int(n * .2), step * .7, k[2], dt, th * .55)


## time as your own hands feel it: stopped clocks do not stop the one who stopped them
func mine() -> float:
	return get_process_delta_time() if G.main.stopped() else tick()


func _show_up(p: Vector3, far := 170.0) -> bool:
	return G.player.global_position.distance_to(p) < far


## motes that spiral in from all around and vanish into `to`
func _infall(to: Node3D, r: float, n: int, el: String, time: float, w := .3) -> void:
	for i in n:
		_mote(to, G.rv().normalized() * r * randf_range(.6, 1.2), el, time * randf_range(.6, 1.1), w)


func _mote(to: Node3D, off: Vector3, el: String, time: float, w: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = to.global_position + off
	var tr = G.fx.trail(n, el, w, 16, .32)
	var ax := off.cross(Vector3(.3, 1, .2)).normalized()
	var t := 0.0
	while t < 1.0:
		await frame()
		t += mine() / time
		if not is_instance_valid(to):
			break
		n.global_position = to.global_position + off.rotated(ax, t * t * 3.2) * (1.0 - t * t)
	if is_instance_valid(tr):
		tr.dead = true
	n.queue_free()


## one clean cut hanging in the air: white, thin, gone
func _cut(p: Vector3, dir: Vector3, L: float, w := .22, life := .20, col := Color(.75, .05, .12)) -> void:
	if not _show_up(p):
		return
	if cut_m == null:
		_cut_mesh()
	var cam: Vector3 = G.player.cam.global_position
	var z := (cam - p).normalized()
	var x_ := dir.slide(z).normalized()
	if x_.length() < .5:
		x_ = Vector3.UP.slide(z).normalized()
	var b := Basis(x_, z.cross(x_).normalized(), z)
	for i in 2:
		var m: MeshInstance3D = G.fx.mi(cut_m, _plain(col if i == 0 else Color(1.9, 1.9, 1.9)), p + z * (.05 + i * .06))
		var ww := w * (2.6 if i == 0 else 1.0)
		m.global_basis = b * Basis.from_scale(Vector3(L * .15, ww, 1))
		var tw := m.create_tween()
		tw.tween_property(m, "global_basis", b * Basis.from_scale(Vector3(L * .5, ww, 1)), life * .3).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "global_basis", b * Basis.from_scale(Vector3(L * .56, .01, 1)), life * .7).set_ease(Tween.EASE_IN)
		tw.tween_callback(m.queue_free)


## a star one unit wide: [the node, its skin, its flames]
func _star(cols: Array) -> Array:
	var n := Node3D.new()
	add_child(n)
	var skin := _ball(G.shader_mat("sun", {"hot": cols[0], "mid": cols[1], "edge": cols[2]}), Vector3.ZERO, n)
	var q := QuadMesh.new()
	q.size = Vector2(4, 4)
	var fl: MeshInstance3D = G.fx.mi(q, G.shader_mat("corona", {"hot": cols[0], "mid": cols[1], "edge": cols[2]}), Vector3.ZERO, n)
	for m in [skin, fl]:
		m.extra_cull_margin = 300
	return [n, skin.material_override, fl.material_override]


func _drop(m: Node, prop: String, to: Variant, t: float) -> void:
	var tw := m.create_tween()
	tw.tween_property(m, prop, to, t)
	tw.tween_callback(m.queue_free)


func _cut_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var x := i / 8.0 - 1.0
		var h := (1.0 - x * x) * (1.0 - .25 * x)
		st.add_vertex(Vector3(x, h, 0)); st.add_vertex(Vector3(x, -h * .8, 0))
	cut_m = st.commit()


