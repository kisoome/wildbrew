extends Node3D
## What you are sitting on. One of these hangs on every player; the state "ride_<kind>" says what it is, so friends see it too.
## Your own feet stay where the animal's feet are: only the picture of you goes up to the saddle.
const DRAKE := preload("res://scripts/drake.gd")
const PALS := preload("res://scripts/pals.gd")
## model, size, saddle height, how fast it goes, and flat out, how high it jumps, health, how far back the camera goes
static var KIND: Dictionary = PALS.KIND.merged({
	"dragon": ["dragon", 1.75, 3.55, 19.0, 40.0, 14.0, 360.0, 12.0],
	"wolf": ["wolf", 2.35, 2.05, 13.0, 24.0, 15.0, 150.0, 4.0],
	"toad": ["frog", 13.0, 2.75, 8.0, 12.0, 23.0, 260.0, 8.0],
	"cloud": ["", 1.0, .30, 20.0, 34.0, 10.0, 70.0, 2.5],
	"balloon": ["", 1.0, .19, 9.0, 14.0, 0.0, 240.0, 8.0],
	"horse": ["horse", 1.3, 1.93, 11.0, 21.0, 11.5, 180.0, 3.5],
	"buggy": ["moonbuggy_b", 1.0, .86, 14.0, 27.0, 7.0, 320.0, 4.5],
	"colossus": ["giant_hero", 1.5, 9.6, 11.0, 25.0, 19.0, 1500.0, 14.0]})
const BULK := preload("res://scripts/bulk.gd")
var bk                       # the body of a giant, while you are one
var mv_ := ""
var mv_t := 0.0
var mv_s := "R"
var mv_at := Vector3.ZERO
var mv_n := [.2, .5]
var hit_cd := 0.0
var tread_ := 0.0
var tread_t := 0.0
## the colours horses come in. Which one is under you goes to your friends as a number
const COATS := [Color(1, 1, 1, 0), Color(.40, .30, .34, .75), Color(1.38, 1.32, 1.28, .85), Color(1.5, 1.05, .55, .6), Color(.95, .95, 1.1, .7)]
var wheels := []
var roll := 0.0
const LOON := preload("res://scripts/balloon.gd")
var own
var k := ""
var n: Node3D            # the animal
var pose_: Variant       # what moves it
var dy := 0.0            # which way it faces
var bank := 0.0
var tilt := 0.0
var born := 0.0
var pool := 0.0          # what it can take for you
var breath := 0.0        # what is left in its chest
var puff := 0.0
var t := 0.0
var step := 0.0
var was_air := false
var sq := 0.0
var hue := ""            # which of your colours the dragon came in
var rising := false      # going up, and still pushing: let go of the key and that is as high as it gets
var key_down = null      # only for checks: is the key held?
var hop := 0.0           # how far through a hop a toad is
var tr
var pal                  # one of the ones that were called (pals.gd)
var squat := 1.0
var died := -9.0


func mine() -> bool:
	return own == G.player


func on() -> bool:
	return k != ""


func flies() -> bool:
	return k in ["dragon", "cloud", "balloon"]


## a different one, or the same one again: in either case it comes to you
func call_up(kind: String, secs: float) -> void:
	for q in KIND:
		own.states.erase("ride_" + q)
	own.states["ride_" + kind] = G.now + secs
	if kind == "dragon" and mine():     # one of the colours you have on. The number goes to your friends with the rest
		_forget_hue()
		own.states["hue_%d" % (randi() % own.LOOK.palette(own.my_look()).size())] = G.now + secs
	own.states.erase("fly")
	if k != "":
		_leave()


func _forget_hue() -> void:
	for q in own.states.keys():
		if q.begins_with("hue_") or q.begins_with("coat_"):
			own.states.erase(q)


## onto a horse that was standing there
func mount(c) -> void:
	if c.dead or not mine():
		return
	var i := 0
	for j in COATS.size():
		if COATS[j].is_equal_approx(c.mk[1]):
			i = j
	own.global_position = G.terrain.at(c.global_position)
	own.yaw = c.rotation.y - PI
	own.vel = Vector3.ZERO
	call_up("horse", 90000)
	_forget_hue()
	own.states["coat_%d" % i] = G.now + 90000
	var id: int = c.nid
	G.net._on_caught([id])
	if G.net.live:
		G.net.tell("caught", [id])


## and it stays where you leave it
func _tether(p: Vector3) -> void:
	var i := 0
	for q in own.states:
		if q.begins_with("coat_"):
			i = int(q.trim_prefix("coat_"))
	if G.net.client:
		G.net.tell_to(1, "tether", [p, i, dy])
	else:
		tie(p, i, dy)


static func tie(p: Vector3, coat: int, ry: float) -> void:
	var l: Array = G.creatures.filter(func(q): return q.kind == "horse" and q.keep)
	if l.size() > 5:      # the one left longest finds its own way home
		l[0].keep = false
	var c = G.main.spawn("horse", G.terrain.at(p), {"team": 2, "tint": COATS[clampi(coat, 0, COATS.size() - 1)]})
	c.rotation.y = ry
	c.pen = 9.0
	c.keep = true
	c.pop = 1.0


func _coat() -> void:
	var w := ""
	for q in own.states:
		if q.begins_with("coat_") and own.has_state(q):
			w = q
	if w == hue or w == "" or not is_instance_valid(n):
		return
	hue = w
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var a = m.get_active_material(i)
			if a is ShaderMaterial:
				a = a.duplicate()
				m.set_surface_override_material(i, a)
				a.set_shader_parameter("tint", COATS[int(w.trim_prefix("coat_")) % COATS.size()])


## the dragon's scales in that colour; its belly, horns and eyes stay as they are
func _hue() -> void:
	var w := ""
	for q in own.states:
		if q.begins_with("hue_") and own.has_state(q):
			w = q
	if w == hue or w == "" or not is_instance_valid(n):
		return
	hue = w
	var L: Array = own.LOOK.palette(own.my_look())
	var c := Color(L[int(w.trim_prefix("hue_")) % L.size()]).srgb_to_linear()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var a = m.get_active_material(i)
			if a is ShaderMaterial and a.shader and a.shader.resource_path.ends_with("toon.gdshader"):
				if not m.has_meta("own%d" % i):      # its own copy, always: everybody's clothes are made of the same stuff
					m.set_meta("own%d" % i, true)
					a = a.duplicate()
					m.set_surface_override_material(i, a)
				a.set_shader_parameter("dye", Vector4(c.r, c.g, c.b, 1.0))
				a.set_shader_parameter("dye_ref", .13)
				a.set_shader_parameter("dye_red", 1.0)


func off() -> void:
	if mine() and k == "colossus":
		own.states["feather"] = G.now + 5
	if mine() and k == "horse" and died != t:
		_tether(own.global_position)
	elif mine() and k == "buggy" and died != t and G.luna.on:
		G.luna.post.park(own.global_position, dy)
	_forget_hue()
	for q in KIND:
		own.states.erase("ride_" + q)
	if own.air and own == G.player:
		own.states["feather"] = G.now + 5
		own.vel.y = maxf(own.vel.y, 5)


## how much of it is left, 0 to 1
var far_y := 0.0         # which way it faces, says whoever drives it
func share() -> float:
	return clampf(pool / KIND[k][6], 0, 1) if k != "" else 1.0


## it dies, here and on everybody else's computer
func perish() -> void:
	died = t
	if k == "":
		return
	if k == "balloon":
		G.main.saga.loon_pop(own.global_position)
		if mine():
			G.main.saga.popped = true
	elif not k in ["cloud", "colossus", "buggy"] and is_instance_valid(n):      # it stays where it is; you do not
		var F: Node3D = load("res://scripts/fallen.gd").new()
		G.fx.add_child(F)
		F.start(n, k, KIND[k], pal, own.vel, dy)
		n = null
		pal = null
	off()
	if mine() and not own.dead:
		_step_off()
	_leave()
	own.mdl.visible = true


## where there is something to hit: the middle of the animal, and how far out from there it goes. You are on top of it
func bulk() -> Vector2:
	var h := height()
	return Vector2(h * .55 + .3, clampf(h * .5, .5, 4.5))


## the animal is bigger than you are, and in the way
func shield(q: float) -> float:
	if k == "" or not mine():
		return q
	var a := minf(pool, q * (.92 if k == "ken" else .7))      # one of them brought a shield
	pool -= a
	if pal and k in PALS.SLUGS and q > 22 and pal.act == "":      # she would rather not be there
		own.kin.do_("apart")
	if pool <= 0 and pal and pal.spare():      # out of its skin, literally
		pool = KIND[k][6] * .5
		G.net.tell("kin", ["shed"])
		return q - a
	if pool <= 0:
		G.ui.toast("That was all it could take", Color("ffb0a0"))
		G.net.tell("kin", ["fall", own.global_position])
		perish()
		own.vel += Vector3(G.to(4), 9, G.to(4))
	return q - a


func height() -> float:
	return 0.0 if k == "" else KIND[k][2] * smoothstep(.55, 1.0, _in())


## is whoever rides it out of sight?
func hides() -> bool:
	if pal:
		return pal.snake and pal.gone >= .6
	return k == "colossus" and _in() >= .35



func _in() -> float:   # arriving
	return clampf((t - born) / (1.0 if k == "dragon" else 1.1 if k == "colossus" else .45), 0, 1)


func settled() -> bool:
	return _in() >= 1.0


## yours only: where you are going, in place of legs. Returns true if it took care of everything
var helm := 0.0          # how far the front wheels are turned. Left is more
var skid := 0.0          # how much of it goes sideways
var spun := 0.0          # how fast it comes round
var gas_v := 0.0

## four wheels: throttle, brake, and a wheel to steer with. It goes where its front wheels point, and only while it rolls
func wheel(dt: float, iv: Vector2, sprint: bool, ui: bool) -> void:
	var K: Array = KIND[k]
	var F_ := Vector3(sin(dy), 0, cos(dy))
	var L_ := Vector3(cos(dy), 0, -sin(dy))
	var v := own.vel as Vector3
	var vf := v.dot(F_)
	var vs := v.dot(L_)
	var go := -iv.y if settled() else 0.0
	var top: float = K[4] if sprint else K[3]
	var hand: bool = not ui and Input.is_physical_key_pressed(KEY_SPACE) or own.gas2
	helm = move_toward(helm, -iv.x * lerpf(.62, .15, smoothstep(2.0, 26.0, absf(vf))) * (1.5 if hand else 1.0), dt * (2.6 if absf(iv.x) > .1 else 3.6))
	gas_v = lerpf(gas_v, absf(go), minf(1, dt * 6.0))
	if not own.air:
		var n_: Vector3 = G.terrain.normal(own.global_position.x, own.global_position.z, own.global_position.y)
		vf += n_.dot(F_) * 7.0 * dt      # downhill goes by itself
		if absf(go) > .05 and (signf(go) == signf(vf) or absf(vf) < .6):
			var lim := top if go > 0 else 8.0
			if absf(vf) < lim:
				vf += go * (15.0 if sprint else 11.0) * dt * (1.0 - .55 * absf(vf) / lim)
			else:
				vf = move_toward(vf, lim * signf(vf), dt * 7.0)
		elif absf(go) > .05:      # the other way: that is the brake
			vf = move_toward(vf, 0.0, dt * 24.0)
		else:
			vf = move_toward(vf, 0.0, dt * (1.6 + absf(vf) * .16))
		if hand:
			vf = move_toward(vf, 0.0, dt * 8.0)
		var was := spun
		spun = vf / 2.1 * tan(helm)
		var most := (13.0 if not hand else 24.0) / maxf(absf(vf), 3.0)      # wheels only hold so much
		spun = lerpf(was, clampf(spun, -most, most), minf(1, dt * 9.0))
		dy += spun * dt
		# the car has turned; what it was doing has not. The tyres bring that round, some of it slips
		F_ = Vector3(sin(dy), 0, cos(dy)); L_ = Vector3(cos(dy), 0, -sin(dy))
		var old := Vector3(v.x, 0, v.z)
		vs = lerpf(old.dot(L_), 0.0, 1.0 - exp(-dt * (1.5 if hand else 5.5)))
	else:
		spun = lerpf(spun, 0.0, minf(1, dt * .8))
		dy += spun * dt
		F_ = Vector3(sin(dy), 0, cos(dy)); L_ = Vector3(cos(dy), 0, -sin(dy))
		vf = v.dot(F_); vs = v.dot(L_)
	skid = vs
	own.vel = F_ * vf + L_ * vs + Vector3(0, v.y, 0)
	if mine():      # you sit in it, so you come round with it. Where you look is still up to you
		own.yaw += spun * dt


func drive(dt: float, iv: Vector2, sprint: bool, ui: bool) -> bool:
	if k == "" or not flies():
		return false
	var K: Array = KIND[k]
	var f: Vector3 = own.facing()
	var rgt := Vector3(-f.z, 0, f.x)
	var up := 0.0
	if not ui:
		up = float(Input.is_physical_key_pressed(KEY_SPACE)) - float(Input.is_physical_key_pressed(KEY_CTRL))
	if not settled():
		iv = Vector2.ZERO
		up = 0.0
	if not own.air and k == "dragon":   # on its feet
		if up > 0 or (iv.y < -.5 and sprint and own.pitch > .10):
			own.air = true
			own.vel.y = 13.0
			G.fx.ring(own.global_position, 7, "wind", .5)
			G.fx.dust(own.global_position, 3.0)
			Sfx.at("whoosh_big", own.global_position, 4, .7)
		return false
	if k == "balloon":      # wherever you point it, eventually. Up and down is the fire's business
		var low: bool = own.global_position.y < G.terrain.walk(own.global_position.x, own.global_position.z, own.global_position.y) + .35
		var go = (f * -iv.y + rgt * iv.x) * (K[4] if sprint else K[3]) * (0.0 if low and up <= 0 else 1.0)
		go.y = up * 6.5
		pose_.up = maxf(up, .25 if own.air else 0.0)
		own.vel = own.vel.lerp(go, minf(1, dt * (1.0 if not low else 3.0)))
		own.air = not low or up > 0
		return true
	var look := Vector3(f.x * cos(own.pitch), sin(own.pitch), f.z * cos(own.pitch))
	var sp: float = K[4] if sprint else K[3]
	var w := (look * -iv.y + rgt * iv.x * .7) * sp + Vector3(0, up * 13, 0)
	if k == "cloud" and own.global_position.y < G.terrain.walk(own.global_position.x, own.global_position.z, own.global_position.y) + .5:
		w.y = maxf(w.y, 1.0)
	# heavy things take their time: quicker to turn when they are going
	own.vel = own.vel.lerp(w, minf(1, dt * (1.5 if k == "dragon" else 4.0)))
	own.air = true
	return true


func ground_speed(sprint: bool) -> float:
	if k == "":
		return 0.0
	if not settled():
		return .01
	return {"dragon": 6.5 if not sprint else 10.0}.get(k, KIND[k][4] if sprint else KIND[k][3])


func jump_v() -> float:
	if k in PALS.SLUGS:
		own.kin.do_("apart")
		own.air = false
		return 0.0
	if k in PALS.SNAKES:      # forwards, mostly
		own.vel += own.facing() * 11.0
	rising = k == "toad" or k in PALS.FROGS
	return KIND[k][5]


## the answer: how fast it goes back up
func landed(v: float) -> float:   # nobody argues with that much frog
	if pal:
		return _landed(v)
	if k != "toad" or v < 9:
		return 0.0
	var p: Vector3 = own.global_position
	sq = .5
	G.fx.ring(p, 9, "earth", .5)
	G.fx.dust(p, 4.0)
	G.fx.shake(.5, p)
	Sfx.at("boom_m", p, 3, .8)
	if mine():
		G.net.tell("kin", ["thud", p])
		_thud(p)
	return 0.0


## each according to weight. The round one bounces
func _landed(v: float) -> float:
	if v < 8 or not PALS.LAND.has(k):
		return 0.0
	var p: Vector3 = own.global_position
	var L: Array = PALS.LAND[k]
	pal.sq = .5
	G.fx.ring(p, L[0] * 1.5, "earth", .5)
	G.fx.dust(p, L[0] * .7)
	G.fx.shake(clampf(L[0] * .07, .1, .9), p)
	Sfx.at("boom_l" if k == "bunta" else "boom_m", p, 4, .9 - L[0] * .025)
	if mine():
		G.net.tell("kin", ["thud", p])
		_thud(p)
		if k == "tatsu" and pal.bounce < 2 and v > 11:
			pal.bounce += 1
			Sfx.at("jump", p, 2, .5)
			return v * .62
		pal.bounce = 0
	return 0.0


func _thud(p: Vector3) -> void:
	var T = own.mg.ter      # on a friend's computer: land that takes no notice. The hole arrives by itself
	var W = own.mg.wor
	if pal and PALS.LAND.has(k):
		var L: Array = PALS.LAND[k]
		T.dent(p, L[0] * .62, L[2])
		W.hurt(p + Vector3(0, 1, 0), L[0] * .7, L[1] * 2.4, "earth")
		for c in own.mg.foes(p, L[0]):
			own.mg.strike(c, own.lg.S("earth", L[1]), 1, (c.global_position - p).normalized() * 9 + Vector3(0, 9 + L[0] * .5, 0))
		return
	T.dent(p, 3.6, .8)
	W.hurt(p + Vector3(0, 1, 0), 4.0, 160, "earth")
	for c in own.mg.foes(p, 5.5):
		own.mg.strike(c, own.lg.S("earth", 52), 1, (c.global_position - p).normalized() * 9 + Vector3(0, 9, 0))


# ------------------------------------------------------------------ every frame
func _process(dt: float) -> void:
	if own == null or G.main == null or not own.is_inside_tree():
		return
	t += dt * G.ts
	var w := ""
	if not own.dead:
		for q in KIND:
			if own.has_state("ride_" + q):
				w = q
	if w != k:
		if k != "":
			if w == "" and mine() and not own.dead:
				_step_off()
			_leave()
		if w != "" and (mine() or t - died > .7):      # an old word that comes late does not bring it back
			_arrive(w)
	if k == "":
		return
	var d := dt * G.ts
	if rising and mine():
		var held: bool = key_down if key_down != null else Input.is_physical_key_pressed(KEY_SPACE)
		if own.vel.y < 9.0:
			rising = false
		elif not held:
			own.vel.y = move_toward(own.vel.y, 8.5, d * 130)
	if k == "dragon":
		_hue()
	elif k == "horse":
		_coat()
	elif k == "buggy" and mine() and not G.luna.on:      # it does not leave the moon
		off()
	if d > 0:
		_move(d)
	_sit()
	if mine():
		own.zoom(KIND[k][7], .4, 0.0, height() + .4)


## tufts left hanging in the air. They start small, inside the cloud, so none of them comes out of nowhere
func _wake() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 150
	p.lifetime = 1.15
	p.fixed_fps = 0            # a new one every frame: no gaps, however fast it goes
	p.interpolate = false
	p.interp_to_end = 0.0
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(.26, .07, .55)
	m.gravity = Vector3(0, .25, 0)
	m.direction = Vector3(0, 1, 0)
	m.spread = 180.0
	m.initial_velocity_min = .1
	m.initial_velocity_max = .5
	m.scale_min = .22
	m.scale_max = .50
	var c := Curve.new()
	for q in [[0.0, .40], [.10, .90], [.30, 1.0], [1.0, .30]]:
		c.add_point(Vector2(q[0], q[1]))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	p.process_material = m
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 1.7
	s.radial_segments = 20
	s.rings = 10
	s.material = G.shader_mat("fluff")
	p.draw_pass_1 = s
	return p


func _arrive(w: String) -> void:
	k = w
	hue = ""
	born = t
	pool = KIND[k][6]
	breath = 1.0
	dy = own.yaw + PI
	bank = 0.0
	tilt = 0.0
	n = Node3D.new()
	own.add_child(n)
	var m: Node3D = G.model(KIND[k][0]) if KIND[k][0] != "" else Node3D.new()
	n.add_child(m)
	m.scale = Vector3.ONE * KIND[k][1]
	if k in PALS.ALL:
		n.rotation.y = dy
		pal = PALS.new()
		n.add_child(pal)
		pal.start(self, k, m)
		if mine():
			G.ui.toast(PALS.SAY[k] + "   E: get off", Color("ffe9b0"))
		return
	match k:
		"colossus":
			bk = BULK.new(m.find_children("*", "Skeleton3D", true, false)[0])
			mv_ = ""
			_wig(m)
		"buggy":
			wheels.clear()
			for q in [[1, 1], [-1, 1], [1, -1], [-1, -1]]:
				var wh: Node3D = G.model("moonwheel")
				m.add_child(wh)
				wh.position = Vector3(.92 * q[0], .42, 1.05 * q[1])
				wheels.append(wh)
			born = t - 9.0
			Sfx.at("metal", own.global_position, 0, .7)
		"dragon":
			pose_ = DRAKE.new(m)
			Sfx.at("roar", own.global_position, 6, .7)
		"balloon":
			pose_ = LOON.new()
			n.add_child(pose_)
			Sfx.at("ignite", own.global_position + Vector3(0, 4, 0), 2, .7)
		"cloud":
			var box_ := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.5, 1.2, 4.05)
			var am := ArrayMesh.new()
			var A := bm.get_mesh_arrays()
			for i in A[Mesh.ARRAY_VERTEX].size():
				A[Mesh.ARRAY_VERTEX][i] += Vector3(0, .25, -.575)
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
			box_.mesh = am
			box_.material_override = G.shader_mat("nimbus").duplicate()
			box_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.add_child(box_)
			pose_ = box_.material_override
			tr = _wake()
			n.add_child(tr)
			tr.position = Vector3(0, .16, -.75)
			Sfx.at("whoosh", own.global_position, 4, .8)
		_:
			pose_ = load("res://scripts/creature.gd").new()
			pose_.kind = KIND[k][0]
			pose_.sk = m.find_children("*", "Skeleton3D", true, false)[0]
			for i in pose_.sk.get_bone_count():
				pose_.bi[pose_.sk.get_bone_name(i)] = i
			pose_.mdl = Node3D.new()
			pose_.sc = 1.0
			if k == "wolf":
				Sfx.at("howl", own.global_position, 0, 1.1)
			elif k == "horse":
				Sfx.at("neigh", own.global_position, 0, 1.0)
				born = t - .25
			else:
				Sfx.at("croak", own.global_position, 8, .4)
	if not k in ["dragon", "balloon", "horse", "buggy", "colossus"]:
		G.fx.puffs(own.global_position + Vector3(0, 1.2, 0), 2.4, "wind", 18, .8, Color.WHITE)
		G.fx.ring(own.global_position, 4, "wind", .4)
	if mine():
		G.ui.toast({"dragon": "Space: up   Ctrl: down   Right mouse: fire   E: get off", "wolf": "Shift: run   Right mouse: bite   E: get off", "horse": "Shift: gallop   Space: jump   E: get off", "colossus": "Left mouse: fists   Right mouse: slam   Look down and hit: stamp   Shift: run   E: climb out", "buggy": "W: throttle   S: brake, reverse   A D: steer   Shift: full speed   Space: handbrake   E: get out", "toad": "Space: leap (hold it to go higher)   Right mouse: tongue   E: get off", "cloud": "Space: up   Ctrl: down   Shift: faster   E: get off", "balloon": "Space: up   Ctrl: down   Shift: faster   E: get out"}[k], Color("ffe9b0"))


## it goes, and you are still up where you were sitting. From there it is down, like for anybody else
func _step_off() -> void:
	var p: Vector3 = own.mdl.global_position
	var o: Vector3 = own.global_position
	if G.terrain.open(p + Vector3(0, .9, 0)) < .1:      # its head was in the hillside
		p = Vector3(o.x, maxf(p.y, o.y), o.z)
	p.y = maxf(p.y, G.terrain.foot(p + Vector3(0, 1, 0)))
	if p.y < o.y + .3 or G.terrain.open(p + Vector3(0, .9, 0)) < .1:
		return
	var was: Transform3D = n.global_transform if is_instance_valid(n) else Transform3D()
	own.global_position = p
	if is_instance_valid(n):      # you go up there. It does not
		n.global_transform = was
	own.vel = own.vel * Vector3(.6, 0, .6) + Vector3(0, maxf(3.0, own.vel.y * .5), 0)
	own.air = true
	own.wall_on = false
	own.states["leapt"] = G.now + 6      # you knew it was coming


func _leave() -> void:
	if pose_ is Node:
		pose_.mdl.free()
		pose_.free()
	pose_ = null
	own.mdl.visible = true
	if is_instance_valid(n):
		var p := n.global_position
		if k == "colossus":
			var H: Node3D = load("res://scripts/husk.gd").new()
			G.fx.add_child(H)
			if not mine() and p.y > stood.origin.y + .5 and Vector2(p.x - stood.origin.x, p.z - stood.origin.z).length() < 12.0:      # the friend is up at the neck already
				n.global_transform = stood
			H.start(n, bk, KIND[k][1])
			bk = null
			n = null
			k = ""
			own.mdl.position = Vector3.ZERO
			own.mdl.rotation = Vector3(0, own.mdl.rotation.y, 0)
			return
		if pal:
			var q: float = pal.sz * (1.0 if not k in PALS.SNAKES else .8)
			for i in (4 if q > 3 else 1):
				G.fx.puffs(p + Vector3(0, q * .45, 0) + G.rv(q * .4) * Vector3(1, .5, 1), clampf(q * .6, 1.0, 5.0), "wind", 10, 1.0, Color.WHITE)
			if pal.snake:
				for w in range(6, 48, 6):
					G.fx.puffs(pal.snake.P[w], q * .6, "wind", 5, .9, Color.WHITE)
			Sfx.at("pop", p, 5, clampf(1.2 - q * .08, .5, 1.2))
			pal = null
			n.queue_free()
			n = null
			k = ""
			own.mdl.position = Vector3.ZERO
			own.mdl.rotation = Vector3(0, own.mdl.rotation.y, 0)
			return
		if k == "balloon":
			if mine():
				G.main.saga.loon_left(own.global_position)
			n.queue_free()
		elif k == "dragon":   # it has somewhere to be
			n.reparent(G.fx)
			var tw := n.create_tween()
			tw.tween_property(n, "global_position", p + Vector3(sin(dy), .9, cos(dy)) * 60, 1.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(n, "scale", Vector3.ONE * .3, 1.8).set_ease(Tween.EASE_IN)
			tw.tween_callback(n.queue_free)
		elif k in ["horse", "buggy"]:
			n.queue_free()
		else:
			G.fx.puffs(p + Vector3(0, 1.2, 0), 2.2, "wind", 16, .8, Color.WHITE)
			n.queue_free()
	n = null
	k = ""
	own.mdl.position = Vector3.ZERO
	own.mdl.rotation = Vector3(0, own.mdl.rotation.y, 0)


## that much frog does not stroll. Slowly: one foot after another, belly low. Faster: it sits down, kicks off, hangs, and lands
func _toad(dt: float, sp: float) -> void:
	var g := smoothstep(2.5, 5.0, sp)
	var go := clampf(sp / 2.5, 0, 1)
	if sp < .4:         # sitting. It breathes
		hop = 0.0
		squat = lerpf(squat, 1.0 + sin(t * 2.4) * .025, minf(1, dt * 8))
		for q in ["legBL", "legBR", "legFL", "legFR", "body", "head"]:
			pose_.b(q)
		return
	var T := lerpf(1.15, .74, clampf(sp / 12.0, 0, 1))
	var was := hop
	hop = fmod(hop + dt / T, 1.0)
	var u := hop
	# down, up, over, down again
	var sit := sin(clampf(u / .26, 0, 1) * PI) * .7
	var push := smoothstep(.16, .30, u) * (1.0 - smoothstep(.44, .66, u))
	var fly := clampf((u - .24) / .56, 0, 1)
	var up := 4.0 * fly * (1.0 - fly)
	var reach := smoothstep(.40, .66, u) * (1.0 - smoothstep(.80, .95, u))
	var land := sin(clampf((u - .80) / .20, 0, 1) * PI)
	var a := step * 1.5
	var am := .62 * go * (1.0 - g)
	n.position.y += up * lerpf(.55, 1.45, clampf(sp / 12.0, 0, 1)) * g
	n.rotation.x += (-.26 * push + .20 * reach) * g
	n.rotation.z += sin(a) * .07 * (1.0 - g) * go
	n.rotation.y += sin(a) * .06 * (1.0 - g) * go
	pose_.b("body", (-.16 * push + .10 * land) * g, sin(a) * .08 * (1.0 - g))
	pose_.b("head", (.14 * push - .10 * reach) * g + sin(a * 2) * .04, -sin(a) * .08 * (1.0 - g))
	pose_.b("legBL", (1.45 * push - .35 * reach) * g + sin(a) * am, -.80 * push * g)
	pose_.b("legBR", (1.45 * push - .35 * reach) * g - sin(a) * am, .80 * push * g)
	pose_.b("legFL", (.95 * push - .85 * reach) * g - sin(a) * am, .25 * push * g)
	pose_.b("legFR", (.95 * push - .85 * reach) * g + sin(a) * am, -.25 * push * g)
	squat = 1.0 + g * (-.24 * sit + .16 * push - .30 * land) + sin(a * 2) * .025 * (1.0 - g)
	var p: Vector3 = own.global_position
	if g > .5 and was < .80 and u >= .80:
		G.fx.dust(p, 2.2)
		G.fx.shake(.10, p)
		Sfx.at("boom_s", p, -6, .65)
	elif g > .5 and was < .22 and u >= .22:
		Sfx.at("jump", p, -2, .45)
	elif g <= .5 and sin(a) * sin(a - dt * 2.0) < 0:
		Sfx.at("step", p, -2, .5)


func _move(dt: float) -> void:
	var v: Vector3 = own.vel if mine() else own.nv
	var flat := Vector2(v.x, v.z)
	var sp := flat.length()
	var want := dy
	if sp > 1.2:
		want = atan2(v.x, v.z)
	elif mine() or own.air:
		want = own.yaw + PI
	if breath_on():
		want = own.yaw + PI
	if k == "buggy":      # the wheels have already seen to that, and a friend says so
		want = dy
		if not mine():
			var d_ := wrapf(far_y - dy, -PI, PI)
			spun = lerpf(spun, d_ * 9.0, minf(1, dt * 8.0))
			dy += d_ * minf(1, dt * 10.0)
			helm = lerpf(helm, clampf(spun * 2.1 / maxf(sp, 2.0), -.6, .6), minf(1, dt * 6.0))
			skid = v.dot(Vector3(cos(dy), 0, -sin(dy)))
	var rate: float = {"dragon": 2.4, "wolf": 7.0, "horse": 4.5, "buggy": 3.4, "colossus": 3.2, "toad": 4.5, "cloud": 7.0, "kichi": 8.0, "bunta": 3.0, "balloon": 1.1, "manda": 3.2, "asp": 5.5, "katsuyu": 2.2, "slug": 4.0}.get(k, 4.5)
	var dd := wrapf(want - dy, -PI, PI)
	var turn := clampf(dd * rate, -2.6, 2.6)
	dy += turn * dt
	var fast := 1.0 - exp(-dt * 4.0)
	var fl: bool = own.air and flies()
	bank = lerpf(bank, clampf(-turn * .34, -.8, .8) * clampf(sp / 14.0, 0, 1) * (1.0 if flies() else .35), fast)
	tilt = lerpf(tilt, clampf(-atan2(v.y, maxf(sp, 6.0)), -.8, .8) if own.air else 0.0, fast)
	var arr := 1.0 - _in()
	n.rotation = Vector3(tilt, dy, bank)
	n.position = Vector3.ZERO
	if pal:
		pal.move(dt, sp, v)
		n.scale = Vector3.ONE * (.2 + .8 * smoothstep(0, 1, 1.0 - arr))
		was_air = own.air
		return
	match k:
		"dragon":
			if arr > 0:   # down out of the sky behind you
				var e := arr * arr
				n.position = Vector3(-sin(dy) * 30 * e, 20 * e, -cos(dy) * 30 * e)
				n.rotation.x = .5 * arr
			var a := 1.0 if breath_on() else 0.0
			var L := Vector2.ZERO
			var to: Vector3 = (own.aim - n.global_position).normalized()
			L.x = clampf(wrapf(atan2(to.x, to.z) - dy, -PI, PI), -1.0, 1.0)
			L.y = clampf(-asin(clampf(to.y, -1, 1)) - tilt, -.7, .7)
			var was: int = pose_.beats
			pose_.pose(dt, dy, sp, v.y, not own.air and arr <= 0, 0.0, a, L, 1.0 + arr * .6)
			if pose_.beats != was and pose_.beat > .3 and own.air:
				Sfx.at("whoosh_big", n.global_position, -4, .62)
				if own.global_position.y < G.terrain.walk(own.global_position.x, own.global_position.z, own.global_position.y) + 6:
					G.fx.dust(G.terrain.surf(own.global_position), 3.0)
			if not own.air and was_air:
				G.fx.dust(own.global_position, 4.0)
				G.fx.shake(.25, own.global_position)
				Sfx.at("boom_s", own.global_position, 2, .7)
			_breathe(dt, a > 0)
		"colossus": _stride_(dt, sp, arr)
		"buggy":
			roll += dt * v.dot(Vector3(sin(dy), 0, cos(dy))) / .42
			for i in 4:
				wheels[i].basis = Basis(Vector3.UP, helm if i < 2 else 0.0) * Basis(Vector3.RIGHT, roll)
				wheels[i].position.y = .42 + sin(t * 9.0 + i * 1.9) * .035 * clampf(sp / 10.0, 0, 1)
			if not own.air:
				var g: Vector3 = G.terrain.normal(own.global_position.x, own.global_position.z, own.global_position.y)
				var f := Vector3(sin(dy), 0, cos(dy))
				var r := Vector3(cos(dy), 0, -sin(dy))
				tilt = lerpf(tilt, atan2(g.dot(f), g.y), fast)
				bank = lerpf(bank, -atan2(g.dot(r), g.y) + clampf(spun * sp * .007, -.13, .13), fast)
				if absf(skid) > 3.0 and fmod(t, .05) < dt:
					for q_ in [-.9, .9]:
						G.fx.dust(own.global_position - f * 1.1 + r * q_, .5 + absf(skid) * .05)
				if sp > 4.0 and fmod(t, .09) < dt:
					G.fx.dust(own.global_position - f * 1.4, .45 + sp * .03)
				if sp > .6 or gas_v > .1:
					Sfx.hum("car%d" % own.get_instance_id(), "gear_whir", -19.0 + minf(9.0, sp * .4) + 3.0 * gas_v, .45 + sp * .032, own.global_position if not mine() else null)
				if sp > 1.0 and fmod(t, .34) < dt:
					Sfx.at("rubble", own.global_position, -22 + sp * .3, 1.7)
		"balloon":      # it hangs from the envelope: it swings, it does not bank
			var away: float = float(own.air)
			n.rotation = Vector3(tilt * .12 + sin(t * .8) * .018 * away, dy, bank * .25 + cos(t * .67) * .018 * away)
			if not mine():
				pose_.up = clampf(v.y * .3 + .2 * away, 0, 1)
			pose_.to(n.global_transform, dt, not mine())
			if pose_.up > .8 and fmod(t, 1.7) < dt:
				Sfx.at("gas", n.global_position + Vector3(0, 5, 0), -4, .6)
		"cloud":
			n.position.y = sin(t * 3.0) * .06
			pose_.set_shader_parameter("go", lerpf(float(pose_.get_shader_parameter("go") if pose_.get_shader_parameter("go") != null else 0.0), clampf(sp / 30.0, 0, 1), minf(1, dt * 3)))
			pose_.set_shader_parameter("born", smoothstep(0.0, 1.0, _in()))
			tr.amount_ratio = clampf((sp - 1.5) / 14.0, 0.0, 1.0)
			tr.emitting = sp > 1.5
		_:
			pose_.t = t
			pose_.air = own.air
			pose_.vel = v
			if k != "toad" or own.air:
				squat = lerpf(squat, 1.0, minf(1, dt * 8))
			var was_ := step * .75 / TAU
			if k == "horse":      # strides a second: longer ones the faster it goes, and not that many more
				step += dt * TAU / .75 * (.6 + 1.5 * (1.0 - exp(-sp / 6.0)) + .03 * sp) * minf(1.0, sp)
			else:
				step += dt * (2.2 + sp * (.62 if k == "wolf" else .4))
			if k == "horse" and not own.air and sp > 1.0:
				var run := clampf((sp - 3.0) / 4.0, 0, 1)
				for v_ in pose_.beats(was_, step * .75 / TAU, run):
					var hard: bool = own._ground_snd() in ["step_stone", "step_wood"]
					Sfx.at("clop" if hard else "hoofbeat", own.global_position, -7.0 + 7.0 * run + linear_to_db(v_), randf_range(.96, 1.04) * (.94 if v_ == 1.0 else 1.0))
					if sp > 14.0 and v_ == 1.0:
						G.fx.dust(own.global_position - Vector3(sin(dy), 0, cos(dy)) * .8, .8)
			pose_._pose(step, clampf(sp / 9.0, 0, 1.3), 0.0, sp)
			if k == "toad" and not own.air:
				_toad(dt, sp)
			sq = move_toward(sq, 0, dt)
			var s := 1.0 - .30 * sin(clampf(sq / .5, 0, 1) * PI)
			var st_ := clampf(absf(v.y) * .012, 0, .16) if own.air and k == "toad" else 0.0
			var z: float = KIND[k][1]
			s *= squat
			n.get_child(0).scale = Vector3(z * (2.0 - s) * (1.0 - st_ * .5), z * s * (1.0 + st_), z * (2.0 - s) * (1.0 - st_ * .5))
	if not k in ["dragon", "balloon", "horse", "buggy"] and arr > 0:
		n.scale = Vector3.ONE * (.2 + .8 * smoothstep(0, 1, 1.0 - arr))
	was_air = own.air


func breath_on() -> bool:
	return k == "dragon" and own.has_state("mbreath")


func _breathe(dt: float, go: bool) -> void:
	if mine():
		var held: bool = G.ui.open == "" and not G.ui.typing and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or own.gas2
		if held and settled() and (breath > .25 or go and breath > 0) and not own.stuck() and G.duel.casting():
			own.states["mbreath"] = G.now + .12
			breath = maxf(0.0, breath - dt * .28)
		else:
			breath = minf(1.0, breath + dt * .16)
	if not go:
		return
	puff -= dt
	if puff > 0:
		return
	puff = .06
	var o: Vector3 = pose_.mouth()
	var to: Vector3 = own.aim
	var d := (to - o).normalized()
	var L := minf(o.distance_to(to), 34.0)
	own.lg._flame(o, d, L, 1.0)


func _sit() -> void:
	if k == "":
		return
	var M: Node3D = own.mdl
	var h := height()
	if pal:
		var s: Transform3D = pal.seat()
		var y: float = s.origin.y - (.42 * own.size if pal.sits() else 0.0)
		M.global_position = Vector3(s.origin.x, lerpf(own.global_position.y, y, 1.0 - smoothstep(0, 1, pal.gone)) if not pal.snake else y, s.origin.z)
		M.rotation = Vector3(tilt * .5, M.rotation.y if own.cast_t > 0 else dy, bank * .5)
		M.visible = not pal.snake or pal.gone < .6
		if k in PALS.SLUGS:      # on her back, whichever way that is
			var turn := wrapf(M.rotation.y - dy, -PI, PI) if own.cast_t > 0 and pal.up_.y > .8 else 0.0
			M.rotation = (n.global_basis.orthonormalized() * Basis(Vector3.UP, turn)).get_euler()
		return
	M.visible = k != "colossus" or _in() < .35
	if k == "dragon" and settled():
		M.global_position = pose_.seat() - Vector3(0, .42, 0)
	else:
		M.position = Vector3(0, h, 0).rotated(Vector3(cos(dy), 0, -sin(dy)), 0.0)
		if n and h > 0:
			M.global_position = n.global_transform.orthonormalized() * Vector3(.28 if k == "buggy" else 0.0, h - (.42 if not k in ["cloud", "balloon"] else 0.0), {"wolf": -.15, "toad": -.1, "horse": .02, "buggy": -.24}.get(k, 0.0))
	if h > 0:
		M.rotation = Vector3(tilt, M.rotation.y if own.cast_t > 0 and k == "cloud" else own.yaw + PI if k == "balloon" else dy, bank if k != "balloon" else 0.0) * (Vector3.ONE if k != "balloon" else Vector3(0, 1, 0))


## how you hold on. True: the legs are spoken for
func legs(dt: float) -> bool:
	if k == "" or height() < .1 or pal and pal.gone > .5 and not pal.snake:
		return false
	var q := minf(1, dt * 14)
	if pal and not pal.sits():      # up there, feet apart, knees loose, arms folded if there is nothing to do with them
		var w := clampf(own.vel.length() * .02, 0, .35)
		own.b("hips", .10 + w * .5, .30, 0, q); own.b("chest", .06 + w * .6, -.25, 0, q); own.b("head", -.10 - w, -.05, 0, q)
		own.b("legL", -.42 - w, 0, .24, q); own.b("legR", .16, 0, -.24, q); own.b("shinL", .62 + w, 0, 0, q); own.b("shinR", .40 + w, 0, 0, q)
		own.b("armL", -.20 - w, 0, .30 + sin(t * 2.2) * .04, q); own.b("foreL", -.45, 0, 0, q)
		return true
	if k == "balloon":      # one hand on a rope, the other wherever it is needed
		var w := sin(t * 1.3) * .03
		own.b("hips", 0, 0, w, q); own.b("chest", .03 + w, 0, 0, q); own.b("head", -.04, 0, -w, q)
		own.b("legL", -.05, 0, .14, q); own.b("legR", .05, 0, -.14, q); own.b("shinL", .08, 0, 0, q); own.b("shinR", .08, 0, 0, q)
		own.b("armL", -2.35 + w, 0, .55, q); own.b("foreL", -.45, 0, 0, q)
		return true
	if k == "cloud":   # like a surfer
		own.b("hips", .12, .55, 0, q); own.b("chest", .10 + clampf(own.vel.length() * .008, 0, .3), -.45, 0, q); own.b("head", -.12, -.10, 0, q)
		own.b("legL", -.55, 0, .22, q); own.b("legR", .25, 0, -.22, q); own.b("shinL", .75, 0, 0, q); own.b("shinR", .55, 0, 0, q)
		own.b("armL", -.35, 0, .95 + sin(t * 3) * .08, q); own.b("foreL", -.35, 0, 0, q)
		return true
	if k == "buggy":
		own.b("hips", 0, 0, 0, q); own.b("chest", .02 + sin(t * 9) * .01, 0, 0, q); own.b("head", 0, 0, 0, q)
		own.b("legL", -1.25, 0, .10, q); own.b("legR", -1.25, 0, -.10, q); own.b("shinL", .75, 0, 0, q); own.b("shinR", .75, 0, 0, q)
		own.b("armL", -1.05, 0, .05, q); own.b("foreL", -.35, 0, 0, q)
		return true
	var lean := clampf(own.vel.length() * .014, 0, .42)
	own.b("hips", .08 + lean * .5, 0, 0, q); own.b("chest", lean * .7 + sin(t * 2.2) * .02, 0, 0, q); own.b("head", -lean * .9 - tilt * .6, 0, 0, q)
	own.b("legL", -1.25, 0, .62, q); own.b("legR", -1.25, 0, -.62, q); own.b("shinL", 1.30, 0, 0, q); own.b("shinR", 1.30, 0, 0, q)
	own.b("armL", -.95, 0, .10, q); own.b("foreL", -.55, 0, 0, q)
	return true


## the hair is yours, the trousers as well, and so are the eyes. Those go on glowing, whatever colour they are
func _wig(m: Node3D) -> void:
	var l: Dictionary = own.LOOK.full(own.my_look())
	var legs: String = l.get("pantsc", "")
	if legs == "":
		legs = own.LOOK.INK.get("pants%d" % own.LOOK.worn(l, "pants"), own.LOOK.colour(l, "pantsc"))
	var eye := Color(own.LOOK.colour(l, "eye"))
	eye = Color.from_hsv(eye.h, eye.s, maxf(eye.v, .9))
	var dyes := {"hair": [Color(own.LOOK.colour(l, "hairc")), .055], "cloth": [Color(legs), .085], "iris": [eye, .80], "skin": [Color(own.LOOK.colour(l, "skin")), .42], "sinew": [Color(own.LOOK.colour(l, "skin")).lerp(Color("8a2430"), .55).darkened(.35), .065]}
	for q in m.find_children("*", "MeshInstance3D", true, false):
		for s in q.mesh.get_surface_count():
			var a = q.get_active_material(s)
			var w: String = q.mesh.surface_get_material(s).resource_name.get_slice(".", 1) if q.mesh.surface_get_material(s) != null else ""
			if not dyes.has(w) or not a is ShaderMaterial:
				continue
			a = a.duplicate()
			q.set_surface_override_material(s, a)
			var col: Color = dyes[w][0].srgb_to_linear()
			a.set_shader_parameter("dye", Vector4(col.r, col.g, col.b, 1.0))
			a.set_shader_parameter("dye_ref", dyes[w][1])


func hand_at(s: String) -> Vector3:
	return bk.sk.global_transform * bk.spot("grip" + s) if bk else own.mid()


func foot_at(s: String) -> Vector3:
	return bk.sk.global_transform * bk.spot("foot" + s, Vector3(0, -.3, .3)) if bk else own.global_position


## which part of fifteen metres is closest to p
func near(p: Vector3) -> Vector3:
	var o: Vector3 = own.global_position
	var q := Geometry3D.get_closest_point_to_segment(p, o + Vector3(0, 1.5, 0), o + Vector3(0, 13.0, 0))
	return p.move_toward(q, maxf(0.0, p.distance_to(q) - 1.9))


## one of its moves. Returns the hand or foot it uses
func play(m: String, aim: Vector3) -> String:
	mv_ = m
	mv_t = 0.0
	mv_s = "L" if mv_s == "R" else "R"
	mv_at = aim
	mv_n = {"gcombo": [.10, .40], "gstomp": [.36, .45], "gsmash": [.46, .75]}[m]
	return mv_s


var up_t := 0.0
var down_t := 9.0
var stood := Transform3D()      # where the giant last had its feet on the ground


func _stride_(dt: float, sp: float, arr: float) -> void:
	var z: float = KIND[k][1]
	hit_cd -= dt
	bk.fly = false
	bk.quick = 20.0 if mv_ != "" else 10.0
	bk.walk(dt, sp / z if not own.air else 0.0, 2 if sp > 13.0 else 0)
	up_t = up_t + dt if own.air else 0.0
	down_t += dt
	if own.air and (up_t > .10 or (own.vel.y if mine() else own.nv.y) > 6.0):
		var vy: float = own.vel.y if mine() else own.nv.y
		bk.leap(clampf(vy / 15.0, -1, 1), up_t if vy > 0 or up_t < .3 else 1.0)
		bk.fly = true
	else:
		bk.b("gripL", -1.1); bk.b("gripR", -1.1)
		if down_t < .55:
			bk.crouch(sin(pow(down_t / .55, .55) * PI) * (1.0 if sp < 6.0 else .55))
			bk.quick = 22.0
	if mv_ != "":
		mv_t += dt
		var l: Vector3 = bk.sk.global_transform.affine_inverse() * mv_at
		var o := Vector3(0, 7.2, .3)
		if mv_ == "gcombo":
			l = o + (l - o).limit_length(4.6)
			l.z = maxf(l.z, 1.2)
			# one punch at a time: the first third of three
			bk.play(mv_, clampf(mv_t / mv_n[0], 0, 1), clampf((mv_t - mv_n[0]) / mv_n[1], 0, .999) / 3.0, mv_s, l)
		else:
			bk.play(mv_, clampf(mv_t / mv_n[0], 0, 1), clampf((mv_t - mv_n[0]) / mv_n[1], 0, 1), mv_s, Vector3(0, .6, 3.4))
		if mv_t > mv_n[0] + mv_n[1]:
			mv_ = ""
	elif arr <= 0:
		bk.look(bk.sk.global_transform.affine_inverse() * own.aim, .7)
	else:      # it gets up as it grows
		bk.mix("hips", arr, 1.1); bk.mix("chest", arr, .7); bk.mix("jaw", 1.0, .9 * sin(arr * PI))
		G.fx.puffs(n.global_position + G.rv(4.0) + Vector3(0, 4, 0), 2.2, "wind", 2, 1.0, Color.WHITE, 1.0, -1.0)
	bk.settle(dt)
	var ph := signf(cos(bk.gait))
	if ph != tread_ and sp > 1.0 and not own.air:
		tread_ = ph
		var f := foot_at("L" if ph < 0 else "R")
		Sfx.at("step", f, 11, .30)
		G.fx.shake(.10 + sp * .005, f)
		G.fx.dust(G.terrain.surf(f), 1.5)
		if mine():
			_tread(f)
	if not own.air:
		stood = n.global_transform
	if own.air == false and was_air:
		down_t = 0.0
		G.fx.dust(own.global_position, 6.0)
		G.fx.ring(own.global_position, 12, "earth", .5)
		G.fx.shake(.6, own.global_position)
		Sfx.at("boom_m", own.global_position, 4, .8)
		if mine():
			_tread(own.global_position)
	tread_t -= dt
	if mine() and sp > 2.0 and tread_t <= 0:      # houses are in the way until they are not
		tread_t = .16
		var d := Vector3(sin(dy), 0, cos(dy))
		for y in [2.0, 6.0, 10.0]:
			var a: Vector3 = own.global_position + Vector3(0, y, 0)
			var h = own.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * 4.2, 1))
			if h:
				_tread(h.position + d * .5)


## what it treads on, here and for everybody else
func _tread(p: Vector3) -> void:
	G.world.hurt(p, 1.95, 130, "", Vector3(0, 4, 0))
	for c in own.mg.foes(p, 1.6):
		if c.kind != "player":
			own.mg.strike(c, own.lg.S("earth", 40), 1, Vector3(0, 7, 0))


## the left button
func fist() -> void:
	if k != "colossus" or not settled() or hit_cd > 0 or own.stuck():
		return
	if (own.aim - own.cam.global_position).normalized().y < -.62:
		hit_cd = .85
		own.art("gstamp", "earth")
	else:
		hit_cd = .42
		own.art("gfist", "earth")


func bite() -> void:
	if not settled():
		return
	if k == "colossus":
		if hit_cd <= 0 and not own.stuck():
			hit_cd = 1.25
			own.art("gslam", "earth")
		return
	if pal:
		own.kin.do_(PALS.MOVE[k])
		return
	match k:
		"wolf": own.kin.do_("bite")
		"toad": own.kin.do_("tongue")


func _exit_tree() -> void:
	if pose_ is Node:
		pose_.mdl.free()
		pose_.free()
		pose_ = null
