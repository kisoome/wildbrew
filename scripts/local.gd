extends "res://scripts/creature.gd"
## Somebody who lives here: digs, fishes, walks to the well, stands at the gate. Runs when there is trouble, or runs at it (crowd.gd knows who is who)
const LOOK := preload("res://scripts/look.gd")
var job := "villager"
var id := ""
var job_at := {}
var town := ""
var path := []
var goal := ""
var idle := 0.0
var look_t := 0.0
var turn := 0.0              # which way to look when there
var stuck_t := 0.0
var was := Vector3.ZERO
var fear := 0
var act := 0.0               # how much they are at it: digging, holding a rod
var act_to := 0.0
var tool: Node3D
var bob: Node3D
var bite := 8.0
var pull := 0.0
var inside := false
var quiet := 12.0


func setup(k: String, s := 1.0, ti := Color(1, 1, 1, 0), lvl := 1) -> void:
	super(k, s, ti, lvl)
	mdl.free()
	mdl = LOOK.body()
	hold.add_child(mdl)


func dress(who: String) -> void:
	id = who
	set_meta("id", who)
	var w: Dictionary = G.life.crowd.who(who)
	job = w.job
	town = w.town
	nm = w.nm
	el = w.el
	d = d.duplicate()
	phase = w.n * .37
	LOOK.apply(mdl, w.look)
	sc = LOOK.frame(w.look).y * 1.12
	d.s = sc
	mdl.scale = Vector3.ONE * sc
	if job == "guard":
		maxhp = 620.0
		hp = maxhp
		d.sp = 5.6
		d.dmg = 15
	elif job == "wizard":
		d.sp = 4.6
		d.dmg = 12
	_rig(mdl)
	_hands(w.look)
	idle = fmod(w.n * .13, 5.0)


func _in_hand(n: Node3D, xf: Transform3D, bone := "handR") -> void:
	var at := BoneAttachment3D.new()
	sk.add_child(at)
	at.bone_name = bone
	n.transform = xf
	at.add_child(n)


func _stick(r: float, L: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := CylinderMesh.new()
	q.top_radius = r * .7
	q.bottom_radius = r
	q.height = L
	q.radial_segments = 7
	q.rings = 0
	m.mesh = q
	m.material_override = G.shader_mat("toon", {"rim": 0.0, "tint": Color(c.r, c.g, c.b, 1)})
	return m


func _hands(l: Dictionary) -> void:
	match job:
		"guard", "wizard":
			tool = LOOK.weapon(l)
			tool.scale = Vector3.ONE * (.95 if job == "guard" else .9)
			_in_hand(tool, Transform3D(Basis.from_euler(Vector3(PI * .5 + .12, 0, 0)).scaled(tool.scale), Vector3(0, -.03, .03)))
		"farmer":
			tool = Node3D.new()
			var s := _stick(.017, 1.05, Color(.42, .24, .12))
			tool.add_child(s)
			var h := MeshInstance3D.new()
			var q := BoxMesh.new()
			q.size = Vector3(.17, .02, .15)
			h.mesh = q
			h.material_override = G.shader_mat("toon", {"rim": .2, "tint": Color(.34, .36, .42, 1)})
			h.position = Vector3(0, .52, .07)
			h.rotation.x = .35
			tool.add_child(h)
			_in_hand(tool, Transform3D(Basis.from_euler(Vector3(PI * .5, 0, 0)), Vector3(0, -.03, .22)))
		"fisher":
			tool = Node3D.new()
			var s := _stick(.014, 1.9, Color(.50, .32, .14))
			s.position.y = .75
			tool.add_child(s)
			_in_hand(tool, Transform3D(Basis.from_euler(Vector3(PI * .5 - .35, 0, 0)), Vector3(0, -.03, .02)))
			bob = Node3D.new()
			add_child(bob)
			bob.top_level = true
			var line := _stick(.004, 1.0, Color(.9, .92, .95))
			line.name = "line"
			bob.add_child(line)
			var f := MeshInstance3D.new()
			f.name = "float"
			var q := SphereMesh.new()
			q.radius = .06
			q.height = .12
			q.radial_segments = 8
			q.rings = 4
			f.mesh = q
			f.material_override = G.shader_mat("toon", {"rim": .2, "tint": Color(.75, .06, .04, 1)})
			bob.add_child(f)
			bob.visible = false


## Up close they are there every frame. Further off, or behind you, they take their turns in bigger steps, a few of them at a time
var owed := 0.0
var step_ := 0.0
var beat := randi() % 12
func _process(dt: float) -> void:
	owed += dt
	beat += 1
	var cam := get_viewport().get_camera_3d()
	var n := 1
	if cam != null and visible and not air and wind <= 0 and atk <= 0 and vel.y > -1.0 and st.is_empty():
		var f: Vector3 = global_position - cam.global_position
		var l := f.length()
		if l > 14.0 and f.dot(-cam.global_basis.z) < l * .35:
			n = 6
		elif l > 60.0:
			n = 4
		elif l > 34.0:
			n = 3
		elif l > 18.0:
			n = 2
	if beat % n != 0 and owed < .12:
		return
	dt = minf(owed, .15)
	owed = 0.0
	step_ = dt
	super(dt)


## only those close by matter, and who that is does not change from one moment to the next
var near_l := []
var near_t := 0.0
func _by_me() -> Array:
	if t > near_t:
		near_t = t + .3 + fmod(phase, .1)
		near_l = G.creatures.filter(func(c): return c != self and c.global_position.distance_squared_to(global_position) < 25.0)
	return near_l.filter(func(c): return is_instance_valid(c))


func shout(s: String) -> void:
	say(s, 2.6)
	G.net.act(self, "say", [s])


func enemy(c) -> bool:
	if not job in ["guard", "wizard"]:
		return false
	return super(c)


func _find() -> void:
	tgt = _foe(global_position, 30.0 if mad.size() > 0 else 20.0) if job in ["guard", "wizard"] else null
	if tgt != null and tgt.kind != "player" and global_position.distance_to(post) > 45.0:
		tgt = null


# ------------------------------------------------------------ what they are up to
func _go(p: Vector3, g: String) -> void:
	goal = g
	path = G.life.crowd.way(town, global_position, p)
	if path.size() > 1 and Vector2(path[0].x - global_position.x, path[0].z - global_position.z).length() < 6.0 and (path[1] - path[0]).dot(global_position - path[0]) > 0:
		path.pop_front()
	path.append(p)
	stuck_t = 0.0


func _walk(dt: float, sp: float) -> bool:
	while path.size() > 0:
		var f: Vector3 = (path[0] - global_position) * Vector3(1, 0, 1)
		if f.length() > (.45 if path.size() == 1 else .9):
			want = f.normalized() * sp
			stuck_t += dt
			if stuck_t > 1.6:
				if global_position.distance_to(was) < .5:      # something is in the way
					if goal == "home" and path.size() == 1:
						path.clear()
						return true
					path.clear()
					var q = G.life.crowd.somewhere(town, global_position, 18.0)
					if q != null:
						_go(q, goal)
				was = global_position
				stuck_t = 0.0
			return false
		path.pop_front()
	return true


func _ai(dt: float, mv: float, fly: float, poly_: bool) -> void:
	if poly_:
		super(dt, mv, fly, poly_)
		return
	act_to = 0.0
	var C = G.life.crowd
	if scared > t and not job in ["guard", "wizard"]:
		tgt = null
		path.clear()
		goal = "flee"
		var o = C.shape(fear) if fear >= 0 else null
		if fear < 0:
			for c in G.creatures:
				if c.team == 0 and not c.dead and (o == null or c.global_position.distance_to(global_position) < o.global_position.distance_to(global_position)):
					o = c
		var w: Vector3 = (global_position - (o.global_position if o != null else G.net.near_folk(global_position).global_position)) * Vector3(1, 0, 1)
		want = w.normalized().rotated(Vector3.UP, sin(t * 1.3 + phase) * .7) * d.sp * 1.75
		return
	if job in ["guard", "wizard"]:
		think -= dt
		if think <= 0:
			think = randf_range(.4, .8)
			_find()
		if tgt != null and (not is_instance_valid(tgt) or tgt.dead or not enemy(tgt)):
			tgt = null
		if tgt != null:
			path.clear()
			goal = "fight"
			_fight(dt, mv)
			return
	var sp: float = d.sp * .36
	if goal == "flee":      # home, and stay there for a bit
		var q = C.door(town, hash(id))
		if q == null:
			goal = ""
		else:
			_go(q, "hide")
	if goal == "hide" or goal == "home":
		if _walk(dt, d.sp * (.95 if goal == "hide" else .42)):
			C.wait[id] = G.now + (40.0 if goal == "hide" else 20.0)
			if town in ["stilts", "docks"] or C.door(town, 0) == null:
				goal = ""
				return
			C.away(self)
		return
	if not C.awake(job) and goal != "bed":
		var q = C.door(town, hash(id))
		if q == null:
			goal = "bed"
		else:
			_go(q, "home")
			return
	# somebody is talking to us, or walks right up
	var pr = G.net.near_folk(global_position)
	var pd: float = pr.global_position.distance_to(global_position)
	look_t -= dt
	quiet -= dt
	if chat_t > t or look_t > 0 or pd < 2.6 and not pr.hidden() and pr.vel.length() < 3.0:
		var f: Vector3 = pr.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(f.x, f.z), minf(1, dt * 5))
		return
	match job:
		"farmer": _farm(dt, sp)
		"fisher": _fish(dt, sp)
		"guard": _guard(dt, sp)
		_: _potter(dt, sp)


## from door to well to neighbour, with time for a word
func _potter(dt: float, sp: float) -> void:
	if path.size() > 0:
		if _walk(dt, sp):
			idle = randf_range(4.0, 14.0)
			turn = rotation.y
			for c in G.life.crowd.on.values():      # met somebody?
				if c != self and is_instance_valid(c) and c.path.is_empty() and c.global_position.distance_to(global_position) < 3.2:
					var f: Vector3 = c.global_position - global_position
					turn = atan2(f.x, f.z)
					if c.job in ["villager", "wizard"]:
						c.turn = turn + PI
						c.idle = maxf(c.idle, idle - 1.0)
						c.talk_t = 2.5
					talk_t = 3.0
					break
		return
	idle -= dt
	rotation.y = lerp_angle(rotation.y, turn + sin(t * .23 + phase) * .5, minf(1, dt * 2.5))
	if idle > 0:
		return
	var C = G.life.crowd
	var q = null
	if randf() < .35 and C.on.size() > 1:      # go and see somebody
		var o = C.on.values().pick_random()
		if is_instance_valid(o) and o.town == town and o != self and o.job != "fisher" and o.global_position.distance_to(global_position) < 45.0:
			q = o.global_position + (global_position - o.global_position).normalized() * 1.7
	if q == null:
		q = C.somewhere(town, global_position, 42.0)
	if q == null:
		idle = randf_range(3, 9)
		turn += randf_range(-1.5, 1.5)
		return
	_go(q, "walk")


func _farm(dt: float, sp: float) -> void:
	if not job_at.has("land"):
		_potter(dt, sp)
		return
	if path.size() > 0:
		if _walk(dt, sp):
			idle = randf_range(7.0, 15.0)
			turn = job_at.land[1] + (PI if randf() < .5 else 0.0) + randf_range(-.3, .3)
		return
	idle -= dt
	if idle > 0:
		rotation.y = lerp_angle(rotation.y, turn, minf(1, dt * 4))
		act_to = 1.0
		return
	var L: Array = job_at.land
	var q: Vector3 = L[0] + Basis(Vector3.UP, L[1]) * Vector3(randf_range(-.42, .42) * L[2], 0, randf_range(-.42, .42) * L[3])
	goal = "walk"
	if global_position.distance_to(L[0]) > 30.0:
		_go(L[0], "walk")
	else:
		path = [q]
		stuck_t = 0.0


func _fish(dt: float, sp: float) -> void:
	var f := (post - global_position) * Vector3(1, 0, 1)
	if f.length() > .7:
		if path.is_empty():
			if f.length() > 9.0:
				_go(post, "walk")
			else:
				path = [post]
		_walk(dt, sp * 1.1)
		return
	path.clear()
	rotation.y = lerp_angle(rotation.y, job_at.get("face", turn), minf(1, dt * 4))
	act_to = 1.0


func _guard(dt: float, sp: float) -> void:
	if job_at.get("at") != null:
		var f := (post - global_position) * Vector3(1, 0, 1)
		if f.length() > .7:
			if path.is_empty():
				_go(post, "walk")
			_walk(dt, d.sp * .6)
		else:
			path.clear()
			rotation.y = lerp_angle(rotation.y, job_at.face, minf(1, dt * 4))
		return
	if path.size() > 0:
		if _walk(dt, sp):
			idle = randf_range(3.0, 8.0)
			turn = rotation.y
		return
	idle -= dt
	rotation.y = lerp_angle(rotation.y, turn + sin(t * .5 + phase) * .9, minf(1, dt * 2.0))
	if idle < 0:
		var q = G.life.crowd.somewhere(town)
		if q != null:
			_go(q, "walk")
			post = q
		else:
			idle = 5.0


# ------------------------------------------------------------ trouble
func _fight(dt: float, mv: float) -> void:
	var to: Vector3 = tgt.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	var near := 2.7
	cd -= dt * mv
	if wind > 0:
		wind -= dt * mv
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1, dt * 10))
		if wind <= 0:
			G.net.act(self, "attack")
			_attack(to, dist)
			atk = 1.0
			cd = randf_range(1.1, 1.9) if job == "guard" else randf_range(1.5, 2.4)
		return
	var out := dist > 5.5 or to.y > 3.0
	if job == "guard":
		if dist > near * .85:
			want = flat.normalized() * d.sp * (1.25 if dist > 7.0 else 1.0)
		if cd <= 0 and (dist < near and absf(to.y) < 3.0 or out and dist < 24.0 and fmod(t + phase, 5.0) < 2.2):
			wind = .45 if out else .32
	else:
		var s := flat.normalized().cross(Vector3.UP) * (1 if sin(phase + floorf(t / 2.6)) > 0 else -1)
		want = s * d.sp * .55 + (flat.normalized() * d.sp if dist > 17.0 else flat.normalized() * -d.sp * .6 if dist < 7.0 else Vector3.ZERO)
		if cd <= 0 and dist < 24.0:
			wind = .42
	for c in G.life.crowd.on.values():
		if is_instance_valid(c) and c != self:
			var q: Vector3 = (global_position - c.global_position) * Vector3(1, 0, 1)
			if q.length() < 1.3 and q.length() > .01:
				want += q.normalized() * 2.5


func _attack(to: Vector3, dist: float) -> void:
	if tgt == null or not is_instance_valid(tgt):
		return
	if job == "wizard":
		if tgt.kind == "player":
			_scold()
		else:
			_duel(power())
		return
	var dm: float = d.dmg * (1.0 + G.level * .05) if tgt.kind == "player" else power()
	if dist < 3.6 and absf(to.y) < 3.2:
		Sfx.at("slash", mid(), -4, .9)
		G.fx.burst(mid() + to.normalized() * 1.6, "metal", 6, 3, .2, .3)
		if not G.net.client:
			G.net.bite(tgt, dm, "metal", to.normalized() * 7.0 + Vector3(0, 3, 0), self)
	else:
		var o := mid() + Vector3(0, .4, 0) + to.normalized() * .6
		Sfx.at("whoosh", o, -4, 1.2)
		var a: Vector3 = tgt.mid() + tgt.vel * clampf(dist / 34.0, 0, .5)
		_shot(o, (a - o).normalized() * 34.0, "metal", dm * .8, .9, .20)


# ------------------------------------------------------------ how it looks
func _pose(_p: float, _go_: float, _w: float, sp: float) -> void:
	if G.net.client:      # what they are doing shows in how they stand
		act_to = 1.0 if sp < .3 and job in ["farmer", "fisher"] and scared < t and not has("poly") else 0.0
	act = lerpf(act, act_to, 1.0 - exp(-step_ * 5.0))
	var go := clampf(sp / 3.0, 0, 1.25)
	var p := t * (3.4 + sp * 1.75) + phase
	var talk := .5 + sin(t * 5.0) * .5 if talk_t > 0 else 0.0
	var run := smoothstep(3.6, 6.5, sp)
	b("legL", sin(p) * .75 * go); b("legR", -sin(p) * .75 * go); b("shinL", maxf(0, -cos(p)) * 1.0 * go); b("shinR", maxf(0, cos(p)) * 1.0 * go)
	b("chest", go * .06 + run * .16 + sin(t * 1.8 + phase) * .02, sin(p) * .06 * go, 0)
	b("head", sin(t * .7 + phase) * .05 - run * .1, sin(t * .5 + phase) * .22 * (1.0 - run), 0)
	b("cape1", go * .25 + sin(t * 3 + phase) * .05); b("cape2", go * .2 + sin(t * 3) * .07)
	b("hat2", sin(t * 2 + phase) * .04); b("hat3", sin(t * 2 - .8 + phase) * .10)
	mdl.position.y = absf(sin(p)) * .04 * go
	var fl := 0.0
	if scared > t and not job in ["guard", "wizard"]:      # arms up, and away
		fl = 1.0
	b("armL", lerpf(-sin(p) * .7 * go - talk * .8, -2.5 + sin(t * 17) * .3, fl), 0, lerpf(.10, .5, fl)); b("foreL", lerpf(-.25 - talk * .7 - run * .7, -.4, fl))
	match job:
		"guard", "wizard":
			var th := ws * -.5 + ats * 1.0
			b("armR", -.55 - ws * 1.1 - ats * .55 + sin(p) * .10 * go, 0, -.16); b("foreR", -.95 + ats * .7 + ws * .2)
			b("chest", go * .06 + run * .16 + ats * .22 - ws * .1, -ws * .4 + ats * .45, 0)
			tool.rotation.x = PI * .5 + .12 + (.55 + ws * .4 + ats * .5) - (.55 if ws < .05 and ats < .05 else 0.0) + th * .1
		"farmer":
			var q := t * 2.3 + phase
			var hit := pow(.5 + .5 * sin(q), 2.0)
			var y := lerpf(-1.9, -.65, hit)
			b("armR", lerpf(sin(p) * .5 * go - .35, y, act), 0, lerpf(-.12, .10, act)); b("foreR", lerpf(-.7, -.55, act))
			if act > .05:
				b("armL", lerpf(-sin(p) * .7 * go, y + .15, act), 0, lerpf(.10, -.25, act)); b("foreL", lerpf(-.25, -.75, act))
				b("chest", lerpf(go * .06, .10 + hit * .42, act), 0, 0)
				if act > .8 and hit > .97 and pull <= 0 and visible:
					pull = 1.2
					G.fx.dust(global_position + Vector3(sin(rotation.y), 0, cos(rotation.y)) * .95, .28)
					Sfx.at("step", global_position, -9, .8)
			pull -= step_
		"fisher":
			b("armR", lerpf(sin(p) * .5 * go - .3, -.95 + sin(t * .9 + phase) * .05 - pull * .9, act), 0, -.05); b("foreR", lerpf(-.6, -.55, act))
			b("armL", lerpf(-sin(p) * .7 * go, -.85 - pull * .7, act), 0, lerpf(.1, -.22, act)); b("foreL", lerpf(-.25, -.9, act))
			_line()
		_:
			b("armR", lerpf(sin(p) * .7 * go - .08, -2.5 + sin(t * 17 + 1) * .3, fl), 0, lerpf(-.10, -.5, fl)); b("foreR", lerpf(-.25 - run * .7, -.4, fl))


## the line, the float, and now and then a fish
func _line() -> void:
	var on := act > .9 and visible
	bob.visible = on
	if not on or tool == null:
		return
	var dt := step_
	var tip: Vector3 = tool.global_transform * Vector3(0, 1.68, 0)
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var w := global_position + f * 3.4
	w.y = maxf(G.terrain.pond(w.x, w.z), G.terrain.h(w.x, w.z)) + .03
	bite -= dt
	if bite < 0:
		bite = randf_range(9.0, 24.0)
		pull = 1.0
		G.fx.burst(w, "water", 12, 4, .2, .5)
		Sfx.at("splash", w, -12, 1.5)
		if randf() < .6:
			var fs: Node3D = G.model("fish")
			get_parent().add_child(fs)
			fs.scale = Vector3.ONE * .5
			var tw := fs.create_tween()
			var a := w
			tw.tween_method(func(u: float): fs.global_position = a.lerp(global_position + Vector3(0, .9, 0), u) + Vector3(0, sin(u * PI) * 1.6, 0); fs.rotation = Vector3(0, rotation.y, u * 9.0), 0.0, 1.0, .75)
			tw.tween_callback(fs.queue_free)
	pull = maxf(0.0, pull - dt * .9)
	w.y += sin(t * 2.2 + phase) * .025 - (.12 if bite < .8 and fmod(bite, .25) > .12 else 0.0)
	w = w.lerp(tip, pull * .55)
	(bob.get_node("float") as Node3D).global_position = w
	var l: MeshInstance3D = bob.get_node("line")
	var v := tip - w
	l.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, v.normalized())) * Basis.from_scale(Vector3(1, v.length(), 1)), (tip + w) * .5)
