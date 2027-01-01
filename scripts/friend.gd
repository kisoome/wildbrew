extends "res://scripts/player.gd"
## The other player, as seen from here. Moves the way their computer says and replays what they cast.
var id := 0              # their number
var called := "Friend"
var looks := {}
var np := Vector3.ZERO
var nv := Vector3.ZERO
var ny := 0.0
var npt := 0.0
var na := Vector3.ZERO
var ns := 1.0
var age := 0.0
var maxhp_ := 100.0
var pw := 1.0
var beam := ""
var winds := ""          # what they are winding up
var beam_t := 0.0
var told_ := {}
var plate: Label3D
var bub: Label3D
var bub_t := 0.0
var busy := false        # writing something
var bar: MeshInstance3D
var bar2: MeshInstance3D      # what they ride, while they ride it
var first := true
var was_dead := false
var shown_hp := 1.0


func setup() -> void:
	super()
	np = global_position
	plate = Label3D.new()
	plate.text = called
	plate.font = G.ui.f_title
	plate.font_size = 46
	plate.outline_size = 16
	plate.pixel_size = .0055
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.modulate = Color("ffd8f0")
	plate.outline_modulate = Color("2a1838")
	add_child(plate)
	bub = plate.duplicate()
	bub.text = ""
	bub.font_size = 40
	bub.width = 620
	bub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	bub.modulate = Color.WHITE
	add_child(bub)
	bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.2, .14)
	bar.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bar.gdshader")
	bar.material_override = m
	add_child(bar)
	bar2 = bar.duplicate()
	bar2.material_override = m.duplicate()
	bar2.material_override.set_shader_parameter("col", Color("ffb84a"))
	add_child(bar2)


func my_look() -> Dictionary:
	return looks


## the latest word from their computer
## on the moon while you are not, or the other way round
func away() -> bool:
	return G.luna.apart(np)


func hidden() -> bool:
	return super() or away()


func take(a: Array) -> void:
	np = G.luna._near(a[0]); nv = a[1]; ny = a[2]; npt = a[3]; na = G.luna._near(a[4])
	winds = a[9]
	hp = a[5]
	maxhp_ = maxf(1.0, a[6])
	var fl: int = a[7]
	air = fl & 2 > 0
	if fl & 8 > 0:
		ghost_t = maxf(ghost_t, .24)
	busy = fl & 16 > 0
	beam = a[8]
	_follow(states, a[10], G.now, "s")
	_follow(buffs, a[11], G.now, "b")
	_follow(sides, a[12], G.now, "d")
	_follow(st, a[13], t, "t")
	ns = a[14]; qs = a[15]; glide = a[16]; shield = a[17]; pw = a[18]
	wn = a[21]
	wall_on = fl & 32 > 0
	if a.size() > 22 and steed.k != "":
		steed.pool = clampf(float(a[22]), 0, 1) * steed.KIND[steed.k][6]
		if a.size() > 23 and a[23] is float and is_finite(a[23]):
			steed.far_y = a[23]
	age = 0.0
	if first:
		first = false
		global_position = np
	if a[9] != "" and not away():
		lg.touch(a[9])
	elif lg.hold.has("id") and Time.get_ticks_msec() - lg.hold.get("born", 0) > 250:
		lg._release()
	var d := fl & 1 > 0
	if d and not dead:
		die()
	elif dead and not d:
		mend()
		dead = false
		die_t = 0
		mdl.rotation.x = 0
		mdl.position.y = 0
		global_position = np
		G.fx.pillar(np, 1.2, 6, "light", .8)


## keep what they say is active, drop what they say has ended
func _follow(q: Dictionary, l: PackedStringArray, now: float, tag: String) -> void:
	for k in l:
		q[k] = maxf(q.get(k, 0.0), now + .4)
		told_[tag + k] = true
	for k in q.keys():
		if not k in l and told_.has(tag + k):
			q.erase(k)
			told_.erase(tag + k)


func replay(s0: Dictionary, _from: Vector3, a: Vector3, sd: int, el: String) -> void:
	if dead:
		return
	var s := s0.duplicate()
	s.el = el
	s["res"] = true
	na = a
	aim = a
	gesture(s)
	yaw = ny
	mg.rng.seed = sd
	lg.rng.seed = sd
	G.fx.light(hand(), D.EL[s.el].mid, 8, 4, .2)
	lg.free = false
	mg.cast(s, hand(), a)
	if not lg.free:
		lg.more_hands(s)
		for i in clones.size():
			if is_instance_valid(clones[i]):
				lg.mimic(s, clones[i], i, a)


## words over their head, for as long as they take to read
func speak(t: String) -> void:
	bub.text = t if t.length() < 90 else t.left(87) + "..."
	bub_t = 3.5 + t.length() * .05


func swing() -> void:
	melee_t = .42
	cast_t = 0
	Sfx.at("slash", mid(), -2)
	await G.wait(.12)
	var f := facing()
	if has_state("titan"):
		G.fx.boom(mid() + f * 2.0, 3.2, "earth")
		return


func sip(s: Dictionary) -> void:
	Sfx.at("gulp", mid(), 2)
	side_s[s.form] = s
	side_cd[s.form] = 0.0
	sides[s.form] = G.now + 1.0
	match s.form:
		"orbit", "blade":
			var o := s.duplicate()
			o.form = "orbit"
			if s.form == "blade": o.el = "metal"
			mg._orbit(o, .8)
		"familiar": mg._pet(s, .8)
	G.fx.pillar(global_position, 1.0, 5, s.el, .7)
	G.fx.burst(mid(), s.el, 40, 5, .3, 1.0)


func dash(dir: Vector3, s: Dictionary, k: float) -> void:
	var tr = G.fx.trail(tip, s.el, (.30 if s.el == "storm" else .9) * s.size, 26, .45, true, [Color(1.4, 1.5, 1.6), Color(.62, .76, 1), Color(.24, .28, 1)] if s.el == "storm" else G.fx.pal2(s.el, s.el2))
	G.fx.puffs(mid(), 1.2, s.el, 8, .6, D.EL[s.el].edge)
	states["dash"] = G.now + .3
	await G.wait(.31)
	if is_instance_valid(tr):
		tr.dead = true
	mg.impact(mid(), s, k * .8, 2.6)


func damage(_n: float, _el := "", _push := Vector3.ZERO, _quiet := false) -> void:
	pass


func heal(_n: float, _show := true) -> void:
	pass


func try_cast(_first: bool, _tick := false) -> void:
	pass


func on_kill(_over: bool) -> void:
	pass


func die() -> void:
	dead = true
	die_t = 0.0
	mg.stop_beam()
	get_tree().create_timer(.15, false).timeout.connect(_puff)   # by then we know what did it
	Sfx.at("hurt", mid(), 4, .6)
	drop_v = Vector3(G.to(2), 5.0, G.to(2)) + nv * .3
	vel = nv * .5
	if cut != null:   # that word came before the fall did
		split(cut)


func _puff() -> void:
	if dead and not cut_:
		G.fx.boom(mid(), 2.0, "arcane")


func _camera(_dt: float) -> void:
	pass


func _physics_process(dt: float) -> void:
	if G.main == null or not G.main.playing or not is_inside_tree():
		return
	t += dt; age += dt
	if G.main.stopped() and not G.main.stop_held and G.rules.ff:
		return
	ghost_t -= dt; cast_t -= dt; melee_t -= dt; land_t -= dt; whirl_t -= dt
	var on_ = steed.on()
	var up = steed.height() + .18 if on_ else 0.0      # up where they are sitting
	plate.position.y = 2.25 * size + .1 + up
	bar.global_position = global_position + Vector3(0, 2.02 * size + .1 + up, 0)
	bar2.global_position = bar.global_position - Vector3(0, .17, 0)
	visible = not hidden() or dead      # you, your animal, your glow and your name: none of it is there for anybody else
	var seen := not hidden() and not dead
	plate.visible = seen
	bar.visible = seen
	bar2.visible = seen and on_
	if on_:
		bar2.material_override.set_shader_parameter("v", steed.share())
	bub_t -= dt
	bub.position.y = plate.position.y + .32
	if bub_t <= 0:
		bub.text = ".".repeat(1 + int(t * 3) % 3) if busy else ""
	bub.visible = not hidden() and bub.text != ""
	shown_hp = lerpf(shown_hp, clampf(hp / maxhp_, 0, 1), minf(1, dt * 10))
	bar.material_override.set_shader_parameter("v", shown_hp)
	bar.material_override.set_shader_parameter("col", Color("ff7a8a") if G.net.at_war() else Color("7cf08a"))
	if away():
		global_position = np
		for k in mg.beams.keys():
			mg.stop_beam(k)
		return
	if dead:
		_death(dt)
		return
	var was_air := air
	var fell := vel.y
	var w := np + nv * minf(age, .2)
	if global_position.distance_to(w) > 10.0:
		global_position = w
	else:
		global_position = global_position.lerp(w, 1.0 - exp(-dt * 17.0))
	vel = nv
	yaw = lerp_angle(yaw, ny, minf(1, dt * 18))
	pitch = lerpf(pitch, npt, minf(1, dt * 18))
	aim = aim.lerp(na, minf(1, dt * 20))
	size = lerpf(size, ns, minf(1, dt * 5))
	mdl.scale = build * size
	var gnd: float = G.terrain.walk(global_position.x, global_position.z)
	if not air and absf(global_position.y - gnd) < .5:
		global_position.y = lerpf(global_position.y, gnd, minf(1, dt * 14))
	if was_air and not air and fell < -7:
		land_t = .4 if fell < -15 else 0.0
		G.fx.dust(global_position, minf(2.4, -fell * .08))
		if fell < -12 and (has_state("titan") or has_state("giant")):
			G.fx.boom(global_position + Vector3(0, .5, 0), clampf(-fell * .34, 4, 11), "earth")
	_sides(dt)
	var known: Dictionary = G.net.pals[id].spells if G.net.pals.has(id) else {}
	if beam != "" and known.has(beam):
		beam_t -= dt
		var tick := beam_t <= 0
		if tick:
			beam_t = .1
		cast_t = maxf(cast_t, .2)
		_beams(known[beam], tick)
	elif mg.beams.size() > 0:
		for k in mg.beams.keys():
			mg.stop_beam(k)
	var wat: float = G.terrain.pond(global_position.x, global_position.z, global_position.y)
	var swim := wat - gnd > .95 and global_position.y < wat - .4
	_pose(dt, Vector2(vel.x, vel.z).length() if not wall_on else vel.length(), swim, has_state("fly"))
