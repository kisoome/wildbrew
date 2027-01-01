extends Node3D
## The moon you can walk on, the way up there, and the world as it looks from outside.
## There are two places to be: down here, where the moon is a ball 4 km away, and up there, where its ground is a square kilometre of
## land over an empty corner of the map (see terrain.gd) and the world is a ball in its sky. Between the two you are handed over
## in the middle of the flight: where you are, how fast, and which way you look are turned from one into the other, so that nothing
## on the screen moves.
const R := 326.0          # twice round and you have walked 2 km
const WIDE := 1024.0
const DIST := 4075.0      # as large in the sky as it ever was
const UP := 6000.0
const MID := Vector2(2560, -3584)      # the middle of the side we see
const RE := 4100.0        # the world is not much larger
const HIGH := 12800.0     # and looks as if it were this far down
const NEAR := 420.0       # so close to the moon you are there
const GONE := 540.0       # and so far from it you are not
const G_UP := 4.0
const LID := 2600.0       # as high as anything flies that is not One Giant Leap
const LID_UP := 330.0     # and up there
const LOW := .14          # lower than this over the horizon it is out of reach
const LIGHT := Vector3(.594, .670, .443)

var on := false           # that is where you are
var D := Vector3(0, .85, -.53)      # which way it hangs
var strayed := false
var shot := false         # you jumped, and are still in the air. Nobody steers a jump
var shot_t := 0.0
var away_ := false        # with everything you had
var flown := 0.0
var bz := []              # the way home
var bz_t := 0.0
var bz_T := 4.0
var left := 1.0           # Moonfall: how much of its way it still has to go
var sun_k := 0.0           # whose sun it is: 0 the one over the land, 1 the one over the moon
var space := 0.0          # how far out you are
var home := Vector3(1, 0, 6)      # where you left from
var b := Basis()          # from up there to down here
var q := MID              # the point of the moon under the eye
var n := Vector3.UP       # and which way that is, seen from its middle
var going := false        # on the way there or back
var back := false         # back, then
var dive := false         # the last bit of it
var wind_t := 0.0
var told := false
var hid := false
var moon := []
var globe := []
var mm: ShaderMaterial
var gm: ShaderMaterial
var bangs := [[], []]     # what goes off over there: [where, how wide, since when]
var hidden := []
var fell = null           # where its middle is while somebody pulls it down. Otherwise it hangs where it belongs
var fell_from := Vector3.ZERO
var fell_p := Vector3.ZERO      # and where it is going to hit
var nose := Vector3.DOWN  # which way it is moving
var heat := 0.0           # how hard the air burns
var shell: MeshInstance3D
var red := 0.0            # the sky stays like that for a moment
var rocks := []
var post                   # whoever was here before you
var cast_t := -99.0
var glint := 0.0


func setup() -> void:
	var g := _grid()
	mm = G.shader_mat("luna", {"R": R, "face": G.terrain.face_img})
	var im := Image.create_from_data(1024, 1024, false, Image.FORMAT_L8, G.terrain.luna_c)
	im.generate_mipmaps()
	mm.set_shader_parameter("tone", ImageTexture.create_from_image(im))
	gm = G.shader_mat("globe", {"R": RE})
	for i in 5:
		moon.append(_square(g, mm))
	for i in 9:
		globe.append(_square(g, gm))
	G.main.sky_m.set_shader_parameter("face", G.terrain.face_img)
	_strew()
	post = load("res://scripts/outpost.gd").new()
	add_child(post)
	post.setup()
	var im2 := Image.create_from_data(2048, 2048, false, Image.FORMAT_L8, G.terrain._gz("tracks"))
	im2.generate_mipmaps()
	mm.set_shader_parameter("tracks", ImageTexture.create_from_image(im2))
	mm.set_shader_parameter("site", post.AT)
	reset()


## stones, most of them in heaps
func _strew() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var heaps := []
	for i in 46:
		heaps.append([Vector2(rng.randf(), rng.randf()) * WIDE, rng.randf_range(6, 30)])
	for k in 2:
		var mm_ := MultiMesh.new()
		mm_.transform_format = MultiMesh.TRANSFORM_3D
		mm_.mesh = _pebble(k)
		var big: float = mm_.mesh.get_aabb().get_longest_axis_size()
		var many: int = [4200, 1500][k]
		mm_.instance_count = many
		for i in many:
			var h: Array = heaps[rng.randi() % heaps.size()]
			var p: Vector2 = h[0] + Vector2(rng.randfn(), rng.randfn()) * h[1] if rng.randf() < .7 else Vector2(rng.randf(), rng.randf()) * WIDE
			var s := lerpf(.22, 2.3, pow(rng.randf(), 4.0)) / big
			if p.posmod(WIDE).distance_to(Vector2(634, 526)) < 30.0 and (s * big > .5 or p.posmod(WIDE).distance_to(Vector2(634, 526)) < 16.0):      # somebody tidied up there once. See outpost.gd
				s = 0.0001
			mm_.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.5, .5), rng.randf() * TAU, rng.randf_range(-.5, .5))).scaled(Vector3.ONE * s), Vector3(p.x, 0, p.y)))
		var n_ := MultiMeshInstance3D.new()
		n_.multimesh = mm_
		n_.material_override = G.shader_mat("boulder", {"R": R})
		n_.custom_aabb = AABB(Vector3.ONE * -40000, Vector3.ONE * 80000)
		n_.visible = false
		add_child(n_)
		rocks.append(n_)


## a ball with a few sides knocked flat. There are thousands of them, so they had better be simple
func _pebble(k: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + k
	var s := SphereMesh.new()
	s.radial_segments = 10
	s.rings = 5
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cuts := []
	for i in 7:
		cuts.append([Vector3(rng.randf_range(-1, 1), rng.randf_range(-.4, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(.30, .42)])
	var id := {}
	var pts := PackedVector3Array()
	var to := []
	for i in v.size():
		var key := Vector3i((v[i] * 100.0).round())
		if not id.has(key):
			id[key] = pts.size()
			var q := v[i]
			for c in cuts:
				q -= c[0] * maxf(0.0, q.dot(c[0]) - c[1]) * .9
			pts.append(q * rng.randf_range(.96, 1.04) * Vector3(1.0, .78, .88))
		to.append(id[key])
	var ix := PackedInt32Array()
	var nm := PackedVector3Array()
	nm.resize(pts.size())
	var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, old.size(), 3):
		var t := [to[old[i]], to[old[i + 1]], to[old[i + 2]]]
		if t[0] == t[1] or t[1] == t[2] or t[0] == t[2]:
			continue
		var n_: Vector3 = (pts[t[2]] - pts[t[0]]).cross(pts[t[1]] - pts[t[0]])
		for j in t:
			ix.append(j)
			nm[j] += n_
	for i in nm.size():
		nm[i] = nm[i].normalized()
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = pts
	o[Mesh.ARRAY_NORMAL] = nm
	o[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	return m


func _grid() -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for z in range(-48, 49):
		for x in range(-48, 49):
			v.append(Vector3(x, 0, z))
	for z in 96:
		for x in 96:
			var i := z * 97 + x
			ix.append_array([i, i + 1, i + 97, i + 1, i + 98, i + 97])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _square(g: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = g
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -40000, Vector3.ONE * 80000)
	m.visible = false
	add_child(m)
	return m


func dir() -> Vector3:
	return D


## it goes round: up when the sun goes down, and gone again in the morning
static func orbit(day: float) -> Vector3:
	var a := (day + .25) * TAU
	return Vector3(cos(a) * .80, sin(a) * .80 + .14, -.58).normalized()


## high enough in the sky to be jumped at, or pulled down
func risen() -> bool:
	return orbit(G.day_t).y > LOW


func _wander(dt: float) -> void:
	if on or going or fell != null:      # while you are on your way it waits for you
		if D.y < LOW:
			D = Vector3(D.x, 0, D.z).normalized() * sqrt(1.0 - .36) + Vector3(0, .6, 0)
		strayed = true
		return
	var to := orbit(G.day_t)
	var w := D.angle_to(to)
	if not strayed or w < .01:
		strayed = false
		D = to
	else:
		D = D.slerp(to, minf(1.0, dt * .5 / w)).normalized()


func centre() -> Vector3:
	if fell != null:
		return fell
	return home + dir() * DIST


func reset() -> void:
	n = -dir()
	q = MID
	b = _first()


func _first() -> Basis:
	var up := -dir()
	var x := Vector3.UP.cross(up).normalized()
	return Basis(x, up, x.cross(up))


## where the eye would be down here
func eye_down() -> Vector3:
	var c: Vector3 = G.player.cam.global_position
	return centre() + b.y * (R + c.y - UP) if on else c


## where the sun is for whoever looks up from here
func sun_dir() -> Vector3:
	if on:
		return LIGHT.normalized()
	var s: Vector3 = G.main.sun_v
	if space <= 0 or sun_k <= 0:
		return s
	var l := (b * LIGHT).normalized()
	return s.slerp(l, sun_k).normalized() if s.dot(l) > -.999 else l


## is there something to land on?
func there() -> bool:
	var S = G.main.sky
	return S != null and not S.moon_dead and S.mt <= 0 and S.moon_gone < .5


## somebody else is where you are not
func apart(p: Vector3) -> bool:
	return (p.y > 5000.0) != on


## for everything that only knows the map: from up there, where you will come down again
func down(p: Vector3) -> Vector3:
	return home if p.y > 5000.0 else p


## somebody in the other place: which way to look
func towards(_p: Vector3) -> Vector3:
	var c: Vector3 = G.player.cam.global_position
	return c + (b.transposed() * (home - eye_down()).normalized() if on else (centre() - c).normalized()) * 600.0


func _near(p: Vector3) -> Vector3:      # the moon goes round: which of all the same places is closest to you
	if not on or p.y < 5000.0:
		return p
	var me: Vector3 = G.player.global_position
	return Vector3(p.x + roundf((me.x - p.x) / WIDE) * WIDE, p.y, p.z + roundf((me.z - p.z) / WIDE) * WIDE)


func nearest(a):
	if a is Vector3:
		return _near(a)
	if a is Array:
		return a.map(nearest)
	return a


func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


# ------------------------------------------------------------ from one to the other
func _hand_over(up: bool) -> void:
	var P = G.player
	var c: Vector3 = P.cam.global_position
	var view: Basis = P.cam.global_basis.orthonormalized()
	var o: Vector3
	var t: Basis
	if up:
		o = Vector3(q.x, UP + c.distance_to(centre()) - R, q.y)
		t = b.transposed()
	else:
		o = eye_down()
		t = b
		q = Vector2(c.x, c.z)
		n = b.y
	P.global_position = o + t * (P.global_position - c)
	P.vel = t * P.vel
	P.velocity = P.vel
	P.aim = o + t * (P.aim - c)
	view = t * view
	var f := -view.z
	P.pitch = asin(clampf(f.y, -1, 1))
	P.yaw = atan2(-f.x, -f.z) if absf(f.y) < .9995 else P.yaw
	P.tilt = (Basis.from_euler(Vector3(P.pitch, P.yaw, 0)).transposed() * view).orthonormalized()
	P.cam.global_transform = Transform3D(view, o)
	P.eye = P.cam.global_transform
	P.mdl.rotation.y = P.yaw + PI
	_there(up)
	if up:
		going = false
		back = false
		shot = false
		dive = true
		if not told:
			told = true
			G.ui.banner("The Moon", "A full Giant Leap takes you home" if _has_leap() else "Hold Space to wind up a jump. All the way takes you home", Color("dfe6ff"))
	else:
		going = true
		back = true
		bz.clear()
		shot = false


func _there(yes: bool) -> void:
	on = yes
	G.terrain.aloft = yes
	wind_t = 0.0
	RenderingServer.global_shader_parameter_set("luna_at", Vector4(1.0 if yes else 0.0, 0, 0, 0))


func _physics_process(_dt: float) -> void:
	var P = G.player
	if P == null or P.cam == null or not G.main.playing:
		if on:
			_there(false)
		return
	var p: Vector3 = P.global_position
	if on != (p.y > 5000.0):      # brought here, or fetched home, by something else
		_there(p.y > 5000.0)
		going = false; dive = false; back = false; shot = false
		P.tilt = Basis()
		if not on:
			reset()
	if on:
		if p.y - UP > GONE and P.vel.y > 0 and shot and away_:
			_hand_over(false)
			return
		var far := Vector2(absf(p.x - MID.x), absf(p.z - MID.y))      # past the edge, and in again on the other side
		if maxf(far.x, far.y) > WIDE * .5 + (60.0 if G.now - P.last_cast > 5.0 and P.lg.hold.is_empty() else 260.0):
			var to := Vector3(MID.x + wrapf(p.x - MID.x, -WIDE * .5, WIDE * .5), p.y, MID.y + wrapf(p.z - MID.y, -WIDE * .5, WIDE * .5)) - p
			P.global_position += to
			P.cam.global_position += to
			P.eye = P.cam.global_transform
			P.aim += to
			for c in G.creatures:
				if c != P and c.global_position.y > 5000.0:
					c.global_position += to
	elif (going and not back or shot) and P.cam.global_position.distance_to(centre()) < R + NEAR and there() and P.vel.dot(centre() - p) > 0 and not P.steed.on():
		_hand_over(true)


## a jump, not a flight: where it goes was decided when you let go. True: it has been seen to
func drive(dt: float, _iv: Vector2, _ui: bool) -> bool:
	var P = G.player
	var p: Vector3 = P.global_position
	var other: bool = P.has_state("fly") or P.glide > 0 or P.wire.get("mode", "") == "air" and P.t < P.wire.get("till", -9.0)
	if shot and (not P.air and G.now - shot_t > .2 or other and not (on and away_) or P.dead):      # (on the way home nothing else has a say)
		shot = false
	if on:
		if dive:      # coming in
			P.air = true
			return true
		if shot:
			P.air = true
			if not away_:
				P.vel.y -= 8.0 * dt
			return true
		if P.air and P.vel.length() > 9.0 and not P.has_state("fly") and P.t > P.push_t:      # nothing slows you down up there
			P.vel.y = maxf(P.vel.y - G_UP * dt, -75.0)
			return true
		return false
	if not going:
		if not shot:
			return false
		P.air = true
		P.vel.y = maxf(P.vel.y - (34.0 if away_ else 24.0) * dt, -230.0)
		return true
	P.air = true
	flown += dt
	if not back:
		var to := centre() - p
		if not there() and fell == null:      # somebody has shot it. Then it is down again
			back = true
			return true
		var d := to.length() - R
		var way := to.normalized()
		var bend := (1.0 - smoothstep(.15, 1.1, flown)) * smoothstep(.95, .35, way.y) * .8      # up first, if it hangs low
		if bend > 0:
			way = way.slerp(Vector3.UP, bend)
		P.vel = way * (850.0 + 450.0 * smoothstep(1500.0, 3600.0, d) + 250.0 * smoothstep(1300.0, 420.0, d))
		return true
	# and down: one long curve that ends where you left from
	if bz.is_empty():
		var v: Vector3 = P.vel if P.vel.length() > 1 else Vector3.UP
		var h: Vector3 = Vector3(home.x, G.terrain.at(Vector3(home.x, 0, home.z)).y, home.z)
		var far := minf(1.0, p.distance_to(h) / 2500.0)
		bz = [p, p + v.normalized() * 520.0 * far, h + Vector3(0, 1300.0 * far, 0), h]
		bz_t = 0.0
		bz_T = maxf(1.2, 4.0 * far)
	bz_t += dt / bz_T
	if bz_t >= 1.0:
		P.vel = Vector3(0, -420, 0)
	else:
		var s := 1.5 * bz_t - .5 * bz_t * bz_t
		var q_: Vector3 = bz[0].bezier_interpolate(bz[1], bz[2], bz[3], s)
		P.vel = (q_ - p) / dt
	var wet: float = G.terrain.pond(p.x, p.z)
	if p.y < wet + 1.0 and p.distance_to(home) < 400.0:
		P.vel = P.vel.limit_length(230.0)
		_splash(Vector3(p.x, wet, p.z))
	return true


## off you go. k: how far you wound it up, 0 to 1. All the way, and at the moon: that is where you are going
func leap(k: float, most := 1.0) -> void:
	var P = G.player
	k = minf(k, most)
	var look: Vector3 = -P.eye.basis.z
	var d := Vector3(look.x, maxf(look.y, .35), look.z).normalized()
	away_ = k >= .97
	shot = true
	shot_t = G.now
	P.vel = d * (lerpf(26.0, 105.0, k) if not away_ else 300.0)
	if on and away_:      # home
		P.vel = Vector3(d.x * .2, 1.0, d.z * .2).normalized() * 420.0
	P.air = true
	P.coyote = 0
	P.push_t = P.t + .1
	P.states["leapt"] = G.now + 99.0
	going = false
	back = false
	dive = false
	if away_ and not on and there() and (D.y > LOW or fell != null) and look.angle_to(centre() - P.cam.global_position) < .42:
		going = true
		flown = 0.0


## wings, clouds and bad tempers only go so high. y: where you are, v: how fast you are climbing. What is left of that
func lid(y: float, v: float) -> float:
	if going or dive or shot and (away_ or not on):
		return v
	var room := (UP + LID_UP if on else LID) - y
	if room > 200.0:
		return v
	if room < 25.0 and v > 1.0 and G.now - lid_t > 60.0 and not G.player.dead:
		lid_t = G.now
		G.ui.toast("Nothing but One Giant Leap goes further than this", Color("dfe6ff"))
	return minf(v, room * 2.0 if room > 0 else maxf(room * .8, -90.0))


var lid_t := -99.0


## is it at hand?
func _has_leap() -> bool:
	var is_ := func(s) -> bool: return s != null and s.get("leg", "") == "giantleap"
	return G.sandbox or G.bar.any(is_) or G.book.any(is_)


## held down on the moon: a jump that grows. True as long as that is what the key is for
var sour := false         # the key was for climbing. It has to be let go of first
func crouch(dt: float, down: bool, feet := true, free_ := true) -> void:
	var P = G.player
	if not on or P.dead or not feet:      # in flight the same key means: up
		wind_t = 0.0
		sour = down and not feet
		return
	if sour:
		sour = down
		return
	down = down and free_
	if down and not P.air:
		wind_t += dt
		if wind_t > .2:
			var k := clampf((wind_t - .2) / 1.4, 0, 1)
			P.land_t = .3
			Sfx.hum("wind", "charge", -8.0 + k * 6.0, .6 + k * .9)
			if int(wind_t * 14) != int((wind_t - dt) * 14):
				G.fx.dust(P.global_position + G.disc(1.0 + k), .4 + k * .8)
			if k > .3:
				G.fx.shake(.05 * k)
			if k >= 1.0 and (wind_t - dt - .2) / 1.4 < 1.0:
				G.fx.ring(P.global_position, 5.0, "light", .4)
				Sfx.ui("time", -4, 1.7)
	elif wind_t > 0 and not down:
		var k := clampf((wind_t - .2) / 1.4, 0, 1)
		var d: Vector3 = -P.eye.basis.z
		wind_t = 0.0
		P.air = true
		P.coyote = 0
		if k <= 0:
			P.vel.y = 9.4 * P.kin.spring()
			Sfx.at("jump", P.global_position, -9)
			return
		away_ = k >= .97 and not _has_leap()      # only the leap goes home. But nobody is left up here without it
		shot = true
		shot_t = G.now
		var s := lerpf(14.0, 64.0, k) if not away_ else 420.0
		var w := Vector3(P.vel.x, 0, P.vel.z)
		P.vel = Vector3(0, s, 0) + (d * Vector3(1, 0, 1)).limit_length(1) * s * (.45 if not away_ else .15) + w
		P.push_t = P.t + .1
		P.states["leapt"] = G.now + 99.0
		G.terrain.dent(P.global_position, 2.5 + k * 4.0, .6 + k * 1.4)
		G.fx.dust(P.global_position, 2.0 + k * 3.0)
		G.fx.ring(P.global_position, 4.0 + k * 9.0, "light", .5)
		G.fx.shake(.2 + k * .5)
		Sfx.at("boom_s" if k < .8 else "boom_l", P.global_position, 0, .8)


## you came down. True: that was no ordinary fall
func landed(v: float) -> bool:
	var P = G.player
	var from_up: bool = dive or going
	var big: bool = from_up or shot
	shot = false
	v = minf(v, 240.0)
	dive = false
	going = false
	back = false
	if v < 24.0 or not (big or P.has_state("leapt")) or P.has_state("feather"):
		return false
	P.states.erase("leapt")
	P.land_t = .7
	var p: Vector3 = P.global_position
	var r := clampf(v * (.075 if not on else .12), 4.0, 20.0)
	G.terrain.crater(p, r, r * .42)
	if on:      # no air, no fire: stones and dust, and all of it outwards
		G.fx.ring(p, r * 2.6, "light", .8)
		for i in 12:
			var a := i * TAU / 12.0 + randf() * .3
			var e: Vector3 = G.terrain.at(p + Vector3(cos(a), 0, sin(a)) * r * 1.15)
			G.fx.dust(e, r * .16)
			G.world.scatter("p_stone0", e + Vector3(0, .4, 0), 1, 3, Vector3(cos(a) * 9, 11, sin(a) * 9), randf_range(.3, 1.0), Color("8a8a96"))
	else:
		G.fx.boom(p + Vector3(0, 1, 0), r * .5, "earth")
		G.fx.ring(p, r * 2.6, "earth", .8)
		G.fx.dust(p, r * .3)
	G.fx.shake(minf(1.0, .3 + v * .004), p)
	Sfx.at("boom_l", p, 4, .7)
	G.world.hurt(p, r * 1.2, 60 + v * 1.6, "earth")
	for c in P.mg.foes(p, r * 1.5):
		var to: Vector3 = c.global_position - p
		c.damage((30.0 + v * .55) * G.power() * clampf(1.4 - to.length() / (r * 1.5), .3, 1.0), "earth", to.normalized() * 14 + Vector3(0, 13, 0))
	return true


func _splash(p: Vector3) -> void:
	var P = G.player
	var v: float = -P.vel.y
	dive = false
	going = false
	P.vel = Vector3(P.vel.x * .1, -6.0, P.vel.z * .1)
	P.states.erase("leapt")
	var r := clampf(v * .07, 4.0, 15.0)
	G.terrain.pour(p, r, -r * .3, Vector3.ZERO, r)
	G.fx.burst(p, "water", 60, r * 1.6, .7, 1.4)
	G.fx.ring(p, r * 2.4, "water", .9)
	G.fx.shake(.6, p)
	Sfx.at("boom_l", p, 2, .9)
	for c in P.mg.foes(p, r * 1.3):
		c.damage((20.0 + v * .4) * G.power(), "water", (c.global_position - p).normalized() * 12 + Vector3(0, 10, 0))


# ------------------------------------------------------------ and when somebody shoots at it
var by := 0               # who did
var hit := Vector3.ZERO   # where it lands
var ray := []
var came := false


## is anybody up there?
func crowd() -> bool:
	return on or G.net.pals.values().any(func(z): return z.node.np.y > 5000.0)


## which spot of it a shot in that direction lands on
func spot(d: Vector3) -> Vector3:
	d = d.normalized()
	if fell != null:
		return Vector3(MID.x, UP, MID.y)
	var m := dir()
	var a := minf(d.angle_to(m), .0790)
	var t := (d - m * d.dot(m)).normalized() if a > .0001 else Vector3.RIGHT
	var s := (asin(minf(sin(a) * DIST / R, 1.0)) - a) * R
	var l := _first().transposed() * t
	return Vector3(MID.x + l.x * s, UP, MID.y + l.z * s)


func struck(d: Vector3, at_ = null) -> void:
	came = false
	hit = spot(d) if at_ == null else at_
	var was: bool = G.terrain.aloft
	G.terrain.aloft = true
	hit.y = G.terrain.h(hit.x, hit.z)
	G.terrain.aloft = was
	if on:
		G.ui.banner("Something is coming", "From down there", Color("a8e4ff"))
		Sfx.ui("horn", 0, .6)


## the one who shot sends the hole along. It has to have arrived first
func dig_hit(d: Vector3) -> void:
	var p := spot(d)
	await G.wait(1.7)
	if G.main.sky.moon_dead and G.main.sky.mt < G.main.sky.BURST:
		G.net.op(0, "crater_", [p + Vector3(0, hit.y - UP, 0), 46.0, 20.0, .22])


## a river of light out of the sky, and what it does
func _doom(dt: float) -> void:
	var S = G.main.sky
	var go: bool = on and S.moon_dead and S.mt < S.BURST and S.mt > 0
	mm.set_shader_parameter("crack", smoothstep(.28, 1.0, S.mt / S.BURST) if go else 0.0)
	if not go:
		for x in ray:
			x.queue_free()
		ray.clear()
		return
	var L = G.main.legends
	var p := _near(hit)
	var t: float = S.mt / S.pace
	var d := (b.transposed() * (home - eye_down())).normalized()
	if ray.is_empty():
		var tube: Mesh = G.fx.lathe("kame", func(_u): return 1.0, 1.0, 36, 40)
		for i in 2:
			ray.append(G.fx.mi(tube, G.shader_mat("beam", {"veil": float(i), "hot": Color(1, 1, 1), "mid": Color(.30, .80, 1), "edge": Color(.04, .30, 1), "noz": 60.0})))
		ray.append(L._ball(L._plain(Color(1.6, 1.8, 1.9))))
		ray.append(L._glow(Color(.20, .62, 1), 1.6, 1.8))
		for x in ray:
			x.extra_cull_margin = 5000
	var u := minf(1.0, t / 1.6)
	var from := p + d * 3200.0
	var head := from.lerp(p, u * u)
	var ln := maxf(1.0, from.distance_to(head))
	var w := 11.0 * (1.0 + .05 * sin(t * 50))
	for i in 2:
		ray[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, -d)) * Basis.from_scale(Vector3(w * (1.0 + i * 1.5), ln, w * (1.0 + i * 1.5))), from)
		ray[i].material_override.set_shader_parameter("len", ln)
	ray[2].global_position = head
	ray[2].scale = Vector3.ONE * w * 1.3
	ray[3].global_position = head
	ray[3].scale = Vector3.ONE * w * (5.0 + 2.0 * u)
	mm.set_shader_parameter("hit", Vector2(p.x, p.z))
	var P = G.player
	var to: Vector3 = P.global_position - p
	Sfx.hum("doom", "ray", lerpf(-14.0, 5.0, u), .6)
	G.fx.shake(.05 + .1 * u + .25 * smoothstep(.3, 1.0, S.mt / S.BURST))
	if u >= 1.0 and not came:
		came = true
		G.fx.flash(Color(.8, .95, 1), .7)
		G.fx.boom(p + Vector3(0, 6, 0), 34, "water", "fire")
		G.fx.ring(p, 120, "water", 1.4, .2)
		Sfx.ui("boom_l", 5, .7)
		_burn(360.0 * clampf(1.5 - to.length() / 55.0, 0, 1), to.normalized() * 30 + Vector3(0, 16, 0))
	if came:
		if to.length() < 24.0:
			_burn(300.0 * dt, to.normalized() * 3)
		if int(t * 9) != int((t - dt) * 9):
			var g: Vector3 = G.terrain.at(P.global_position + G.disc(38))
			G.world.scatter("p_stone0", g + Vector3(0, .3, 0), 3, 5, Vector3(0, 9, 0), randf_range(.5, 1.6), Color("9a9aa6"))
			G.fx.dust(g, 2.5)
			G.fx.light(p + Vector3(0, 12, 0), Color("8ad8ff"), 120, 9, .2)
			if int(t * 3) != int((t - dt) * 3):
				Sfx.ui("rubble", 0 + t, .5 + t * .05)


func _burn(n_: float, push: Vector3) -> void:
	if n_ < 1.0 or not G.rules.hurt or by != 0 and not G.rules.ff:
		return
	G.player.foe = by
	G.player.damage(n_, "light", push)


## there it goes, and you with it
func burst_() -> void:
	if on:
		var P = G.player
		var away_: Vector3 = (P.global_position - _near(hit)) * Vector3(1, 0, 1)
		G.fx.flash(Color(1, 1, 1), 1.0)
		_burn(70.0 + 260.0 * clampf(1.0 - away_.length() / 140.0, 0, 1), Vector3.ZERO)
		P.cam.global_position.y += 40.0
		P.global_position.y += 40.0
		P.vel = Vector3(0, 210, 0) + away_.normalized() * 60.0
		P.states["leapt"] = G.now + 99.0
		P.ghost_t = 3.0
		_hand_over(false)
		if P.dead:
			P.vel *= .2
	by = 0
	G.terrain.whole_moon()


# ------------------------------------------------------------ and when somebody pulls it down (Moonfall, grand.gd)
func pull(p: Vector3) -> void:
	if D.y < LOW:
		D = Vector3(D.x, 0, D.z).normalized() * sqrt(1.0 - LOW * LOW * 1.1) + Vector3(0, LOW * 1.05, 0)
	fell_from = centre()
	fell_p = p
	nose = (rest() - fell_from).normalized()
	fell = fell_from


## f: how much of the way is left. One straight line from where it hung, and it ends where you said
func lower(f: float) -> Vector3:
	return rest().lerp(fell_from, f)


func rest() -> Vector3:
	return fell_p + Vector3(0, R - 14.0, 0)


## in front of your eyes, how wide it is
func wide() -> float:
	var l: float = G.player.cam.global_position.distance_to(centre())
	return asin(clampf(R / maxf(l, R), 0.0, 1.0))


func let_go() -> void:
	fell = null
	heat = 0.0


## it is down. Whoever was on it is not any more
func crashed(who: int) -> void:
	if on:
		var P = G.player
		var d: Vector3 = b.y
		G.fx.flash(Color(1, 1, 1), 1.0)
		by = who
		_burn(80.0, Vector3.ZERO)
		by = 0
		_hand_over(false)
		going = false
		back = false
		var out := Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > .05 else Vector3.RIGHT
		var y: float = maxf(P.global_position.y, G.terrain.surf(Vector3(P.global_position.x, 0, P.global_position.z)).y + 40.0)
		P.cam.global_position.y += y - P.global_position.y
		P.global_position.y = y
		shot = false
		P.vel = out * 62.0 + Vector3(0, 74, 0) if not P.dead else Vector3.ZERO
		P.states["leapt"] = G.now + 99.0
		P.air = true
		P.ghost_t = 2.5
	var at_: Vector3 = centre()
	let_go()
	G.main.sky.lost(true)
	G.terrain.whole_moon()
	# and there it goes, in plates the size of villages
	var q := MeshInstance3D.new()
	q.mesh = G.main.sky.plates
	q.material_override = G.shader_mat("moon_break", {"mt": 2.4, "hit": Vector3.DOWN})
	q.custom_aabb = AABB(Vector3.ONE * -7, Vector3.ONE * 14)
	q.extra_cull_margin = 4000
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.global_position = at_
	q.scale = Vector3.ONE * R
	var t := 0.0
	while t < 9.0:
		await get_tree().process_frame
		t += get_process_delta_time() * G.ts
		q.material_override.set_shader_parameter("mt", 2.4 + t)
		q.global_position = at_ + Vector3(0, t * 16.0, 0)
	q.queue_free()


func _burning(dt: float) -> void:
	var S = G.main.sky
	if fell != null and S.moon_dead and S.mt > S.BURST + 11.5:      # somebody shot it on its way down
		let_go()
	var go: bool = fell != null and heat > .004 and not (S.moon_dead and S.mt > S.BURST)
	red = move_toward(red, smoothstep(.0, .55, heat) if go else 0.0, dt * (1.2 if go else .22))
	G.main.sky_m.set_shader_parameter("doom", red)
	mm.set_shader_parameter("burn", heat if go else 0.0)
	if shell == null:
		if not go:
			return
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 96
		s.rings = 48
		shell = G.fx.mi(s, G.shader_mat("doomshell", {}), Vector3.ZERO, self)
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.extra_cull_margin = 4000
	shell.visible = go
	if not go:
		return
	var c: Vector3 = G.player.cam.global_position
	var at_: Vector3 = Vector3(c.x, UP - R, c.z) if on else fell
	var d := b.transposed() * nose if on else nose
	shell.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * R * 1.17), at_)
	shell.material_override.set_shader_parameter("nose", d)
	shell.material_override.set_shader_parameter("heat", heat)
	shell.material_override.set_shader_parameter("inside", 1.0 if c.distance_to(at_) < R * 1.17 else 0.0)
	mm.set_shader_parameter("nose", d)
	if not G.player.dead:
		G.fx.mood(Color(.40, .05, .05), .62 * smoothstep(.1, .8, heat), .4)


# ------------------------------------------------------------ what there is to see
## something has been done to its ground
func felt(fn: String, a: Array, p: Vector3) -> void:
	if fn in ["crater_", "stamp_"] and on and p.y > 5000.0:
		post.blast(p, float(a[1]))
	if fn in ["crater_", "stamp_"] and float(a[1]) >= 4.0:
		bang(0, Vector2(p.x, p.z), float(a[1]))


## 0: up there, 1: down here
func bang(w: int, p: Vector2, r: float) -> void:
	if w == (0 if on else 1):
		return
	bangs[w].append([p, r, G.now])
	if bangs[w].size() > 6:
		bangs[w].pop_front()


func _sparks(w: int, m: ShaderMaterial) -> void:
	bangs[w] = bangs[w].filter(func(e): return G.now - e[2] < 2.2)
	var l := []
	for i in 6:
		if i < bangs[w].size():
			var e: Array = bangs[w][i]
			var t: float = G.now - e[2]
			l.append(Vector4(e[0].x, e[0].y, (e[1] * 1.6 + 12.0) * (.5 + 1.2 * (1.0 - exp(-t * 4.0))) * (1.0 if w == 0 else 5.0), minf(1.0, t * 14.0) * exp(-t * 2.2) * 1.5))
		else:
			l.append(Vector4.ZERO)
	m.set_shader_parameter("spark", l)


func _lay(l: Array, at: Vector2, step: float) -> void:
	var last := Vector4(1, 1, -1, -1)
	for i in l.size():
		var s := step * (1 << i)
		var g := (at / (2.0 * s)).round() * 2.0 * s
		l[i].set_instance_shader_parameter("grid", Vector3(g.x, g.y, s))
		l[i].set_instance_shader_parameter("inner", last)
		var w := 48.0 * s - .02 * s
		last = Vector4(g.x - w, g.y - w, g.x + w, g.y + w)


func _process(dt: float) -> void:
	var P = G.player
	if P == null or P.cam == null or moon.is_empty():
		return
	var c: Vector3 = P.cam.global_position
	P.tilt = Basis(P.tilt.get_rotation_quaternion().slerp(Quaternion(), 1.0 - exp(-dt * 1.5)))
	if not on and not going and not P.dead and c.y < 5000.0:
		home = Vector3(c.x, minf(c.y, maxf(G.terrain.h(c.x, c.z), 0.0) + 3.0), c.z)
	_wander(dt)
	var m := centre()
	if on:
		n = b.y
		_sky_turns(dt, c)
	else:
		_roll(c, m, dt)
	var e := eye_down()
	var hh := e.y - home.y      # how far out: as the crow flies, for it may hang low
	if on or going:
		hh = maxf(hh, e.distance_to(home) * .70)
	var u := _ease((hh - 900.0) / 1650.0)
	var show := smoothstep(1000.0, 1300.0, hh)
	space = smoothstep(700.0, 1700.0, hh)
	sun_k = 1.0 if on else clampf(sun_k, 0.0, smoothstep(0.0, .6, space)) if back or not going else maxf(sun_k, smoothstep(.5, 1.0, u) * smoothstep(.2, .9, space))      # the moon keeps its own until the sky is blue again
	# the moon
	var high: float = (c.y - UP if on else c.distance_to(m) - R)
	var seen: bool = there() and (hh > 1480.0 or fell != null) or on      # below that the sky draws it: behind the clouds, where it belongs
	for x in moon:
		x.visible = seen
	if seen:
		var step := 1.0 if high < 130.0 else 2.0 if high < 300.0 else 4.0 if high < 900.0 else 8.0
		for i in 5:
			moon[i].visible = step * (1 << i) <= 16.0
		var at := Vector2(c.x, c.z) if on else q
		_lay(moon, at, step)
		var T := Transform3D(Basis(), Vector3(c.x, UP, c.z)) if on else Transform3D(b, m + n * R)
		for x in moon:
			x.global_transform = T
		mm.set_shader_parameter("at", at)
		mm.set_shader_parameter("level_r", 90.0 * (1.0 - smoothstep(20.0, 250.0, high)) if on else 0.0)
		mm.set_shader_parameter("own", 0.0 if on else 1.0)
	for x in rocks:
		x.visible = on
		if on:
			x.material_override.set_shader_parameter("at", Vector2(c.x, c.z))
			x.material_override.set_shader_parameter("foot", c)
			x.material_override.set_shader_parameter("level_r", mm.get_shader_parameter("level_r"))
	post.tick(dt, c, float(mm.get_shader_parameter("level_r")) if on else 0.0)
	_sparks(0, mm)
	var S: ShaderMaterial = G.main.sky_m
	S.set_shader_parameter("spark", mm.get_shader_parameter("spark"))
	S.set_shader_parameter("moon_d", Vector4(0, 1, 0, 12.5) if on else Vector4(m.x - c.x, m.y - c.y, m.z - c.z, 0.0) / c.distance_to(m) + Vector4(0, 0, 0, c.distance_to(m) / R))
	S.set_shader_parameter("moon_b", b if not on else Basis())
	S.set_shader_parameter("moon_q", q)
	S.set_shader_parameter("star_b", b if on else Basis())
	S.set_shader_parameter("space", space)
	S.set_shader_parameter("sun_s", sun_dir())
	S.set_shader_parameter("disc", 0.0 if seen else 1.0)
	# the world
	for x in globe:
		x.visible = show > 0
	if show > 0:
		var out := lerpf(maxf(e.y, 1.0), HIGH, pow(u, 2.0))
		var up := Vector3.UP.slerp((e - home).normalized() if e.distance_to(home) > 1 else Vector3.UP, u)
		var rot := Basis(Quaternion(Vector3.UP, up))
		var rr := RE * exp(log(1.0e6 / RE) * pow(1.0 - u, 1.6))
		var at := Vector2(e.x, e.z).lerp(Vector2(100, 500), smoothstep(0.0, .8, u))
		var T := Transform3D(rot, e - up * out)
		if on:
			var t := b.transposed()
			T = Transform3D(t * rot, c + t * (T.origin - e))
		_lay(globe, at, 16.0)
		for i in 9:
			globe[i].visible = u < .7 or i < 5
			globe[i].global_transform = T
		gm.set_shader_parameter("at", at)
		gm.set_shader_parameter("R", rr)
		gm.set_shader_parameter("seen", show)
		gm.set_shader_parameter("up", u)
		gm.set_shader_parameter("rise", lerpf(1.0, .38, smoothstep(.2, .9, u)))
		var a: float = (G.day_t - .25) * TAU
		var sv := Vector3(cos(a) * .9, sin(a) * .85 + .06, .52).normalized()
		gm.set_shader_parameter("lamp", (Vector3(0, 1, 0) if G.main.is_night() == false else Vector3(0, -1, 0)).lerp(sv, .55 + .45 * u).normalized())
		_sparks(1, gm)
	_burning(dt)
	_veil(show >= 1.0)
	_doom(dt * G.ts)
	if on:      # a friend winding something up down there is a light you can see from here
		glint -= dt
		if glint < 0:
			glint = .35
			for z in G.net.pals.values():
				if z.node.away() and z.node.winds in ["kame", "finalflash", "galick", "supernova", "nuke", "bigbang"]:
					bang(1, Vector2(z.node.np.x, z.node.np.z), 9.0)


## as you pass over it, or it under you
func _roll(c: Vector3, m: Vector3, dt: float) -> void:
	if fell == null and (not going or c.distance_to(m) > 2200.0):      # from far off we always see the same side
		var k := 1.0 if not going else 1.0 - exp(-dt * .8)
		var to := _first()
		b = Basis(b.get_rotation_quaternion().slerp(to.get_rotation_quaternion(), k))
		n = b.y
		q = Vector2(lerpf(MID.x + wrapf(q.x - MID.x, -WIDE * .5, WIDE * .5), MID.x, k), lerpf(MID.y + wrapf(q.y - MID.y, -WIDE * .5, WIDE * .5), MID.y, k))
		if not going:
			return
	var to_ := (c - m).normalized()
	var a := n.angle_to(to_)
	if a < .00001:
		return
	var t := b.transposed() * (to_ - n * n.dot(to_)).normalized()
	q += Vector2(t.x, t.z) * a * R
	b = (Basis(n.cross(to_).normalized(), a) * b).orthonormalized()
	n = b.y


## the world hangs over the horizon up there, a little higher here and a little lower there. It takes its time
func _sky_turns(dt: float, c: Vector3) -> void:
	var a := (Vector2(c.x, c.z) - MID) * TAU / WIDE
	var to := Vector3(-.85, .56 + .14 * sin(a.x + 1.0), -.42 + .30 * sin(a.y)).normalized()
	var e := eye_down()
	var now_ := b.transposed() * ((home if fell == null else fell_p) - e).normalized()
	var w := now_.angle_to(to)
	if w < .002:
		return
	var s := minf(w, dt * minf(.085, w * .35)) / w
	var r := Quaternion(now_, now_.slerp(to, s))
	b = (b * Basis(r).transposed()).orthonormalized()
	n = b.y


## nobody sees the real one from out here
func _veil(yes: bool) -> void:
	if yes == hid:
		return
	hid = yes
	if yes:
		hidden.clear()
		for x in G.main.get_children():
			if x is Node3D and x.visible and not x in [self, G.player, G.fx, G.magic, G.main.legends, G.main.mobs, G.main.horde, G.main.clash, G.main.sun] and not x is Light3D and x.get_script() != G.player.get_script() and not x.has_method("take"):
				if x == G.main.sky:
					for y in x.get_children():
						if y is Node3D and y != G.main.sky.wreck and y.visible:
							y.visible = false
							hidden.append(y)
					continue
				x.visible = false
				hidden.append(x)
	else:
		for x in hidden:
			if is_instance_valid(x):
				x.visible = true
		hidden.clear()


## where the land has to be ready for you
func ground_eye(c: Vector3) -> Vector3:
	if on or (space > .2 and not back):
		return home
	return c if c.y < 2500.0 else home


## for the checks: how large the moon and the world look at this moment, half an angle each, and where (the way the land counts)
func looks() -> Dictionary:
	var c: Vector3 = G.player.cam.global_position
	var o := {}
	if not on:
		if moon[0].visible or moon[1].visible or moon[2].visible or moon[3].visible or moon[4].visible:
			o["moon"] = [asin(minf(1.0, R / c.distance_to(centre()))), (centre() - c).normalized(), "ball"]
		else:
			var v: Vector4 = G.main.sky_m.get_shader_parameter("moon_d")
			o["moon"] = [asin(minf(1.0, 1.0 / v.w)), Vector3(v.x, v.y, v.z).normalized(), "painted"]
	if globe[0].visible and gm.get_shader_parameter("R") != null:
		var T: Transform3D = globe[0].global_transform
		var rr: float = gm.get_shader_parameter("R")
		var m: Vector3 = T.origin - T.basis.y * rr - c
		o["world"] = [asin(minf(1.0, rr / m.length())), (b * m if on else m).normalized(), "ball"]
	return o
