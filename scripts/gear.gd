extends "res://scripts/skies.gd"
## Two boxes on the hips, a wire in each, gas behind and a blade in either hand. You put it on, and from then on every tree,
## tower and giant is something to swing from. A button per hook, held for as long as you want it to hold.
const REACH := 128.0      # as far as the wire goes
const SHOT := 150.0       # and how fast it gets there
const HEAVY := 20.0       # what pulls down
const PULL := 34.0        # what one wire pulls
const JET := 17.0         # what the gas pushes
const FAST := 80.0
const SKID := 22.0         # nobody runs or jumps this fast: only somebody who has been flying slides
const CUT := .20          # how long a cut takes
const STEEL := [Color(1.7, 1.8, 2.0), Color("cfe0ff"), Color("8aa4d8")]
var rig := {}             # what you are wearing


func cast(s: Dictionary, from: Vector3, aim: Vector3) -> void:
	match s.leg:
		"k_hook": _word(s, aim)
		"k_gas": _burst_(aim)
		"k_blade": _blade(int(s.k), int(s.q))
		"k_wind": _wind(int(s.k), int(s.q))
		"k_shot": _pellets(from, aim, int(s.k))
		"k_draw": _draw_back()
		"k_heavy": _heavy(aim, int(s.k))
		"k_jab": _jab(aim, int(s.k))
		_: super(s, from, aim)


## small things that friends have to see: which one it is is in its name
func _tell_(id: String, leg: String, at_: Vector3, more := {}) -> void:
	var s := {"id": "A" + id, "leg": leg, "name": "", "el": "metal", "el2": "", "form": "", "tw": [], "mana": 0, "cd": 0, "dmg": 1, "rar": 3, "desc": "", "rec": [], "seed": 0, "pot": false, "size": 1.0}
	s.merge(more)
	G.net.cast(s, own.hand(), at_, 0)
	cast(s, own.hand(), at_)


func worn() -> bool:
	return not rig.is_empty()


## is a wire out and holding?
func hanging() -> bool:
	return worn() and (rig.L.state == 2 or rig.R.state == 2)


func _gear(_f: Vector3, _a: Vector3) -> void:
	if copy or worn():
		return
	own.states["gear"] = INF
	var dark := G.shader_mat("toon", {"tint": Color(.20, .20, .25), "spec_amt": 2.0})
	rig = {"blade": {}, "box": {}, "t": 0.0, "gas": false, "jet": 0.0, "wheel": 0.0, "skid": false, "two": false, "off": 9.0, "vy": 0.0, "head": 0.0, "cd": 0.0, "slash": 9.0, "wound": false, "grip": 0, "frame": 0, "kind": 0, "way": 1.0, "dash": 0.0, "tap": ["", -9.0], "was": {}, "wall": 0.0, "flown": false, "hop": -9.0, "up": true, "can": false, "look": 0.0, "air": {"L": null, "R": null}, "at": {"L": Vector3.DOWN, "R": Vector3.DOWN}}
	var K := rig
	for s in ["L", "R"]:
		var tip := Node3D.new()
		add_child(tip)
		var c := CylinderMesh.new()
		c.top_radius = .006; c.bottom_radius = .045; c.height = .20; c.radial_segments = 10; c.rings = 1
		G.fx.mi(c, dark, Vector3.ZERO, tip).rotation.x = -PI * .5
		tip.visible = false
		var rope := CylinderMesh.new()
		rope.top_radius = 1.0; rope.bottom_radius = 1.0; rope.height = 1.0; rope.radial_segments = 7; rope.rings = 8; rope.cap_top = false; rope.cap_bottom = false
		var w := MeshInstance3D.new()
		var long := ArrayMesh.new()      # along z, like everything that gets stretched
		var ra := rope.get_mesh_arrays()
		var rv: PackedVector3Array = ra[Mesh.ARRAY_VERTEX]
		for i in rv.size():
			rv[i] = Vector3(rv[i].x, -rv[i].z, rv[i].y)
		ra[Mesh.ARRAY_VERTEX] = rv
		long.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ra)
		w.mesh = long
		w.material_override = G.shader_mat("wire", {})
		w.extra_cull_margin = 80
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)
		w.visible = false
		rig[s] = {"state": 0, "p": Vector3.ZERO, "v": Vector3.ZERO, "who": null, "off": Vector3.ZERO, "kind": "", "e": null, "t": 0.0, "tip": tip, "wire": w, "test": 0.0, "n": Vector3.UP}
		rig.blade[s] = G.model("hookblade")
		rig.box[s] = G.model("hookbox")
		add_child(rig.blade[s])
		add_child(rig.box[s])
	var gas_ = load("res://scripts/plume.gd").new()
	add_child(gas_)
	K["plume"] = gas_
	_snd("metal", -2, 1.5)
	_snd("snip", -4, .8)
	if not ghost:
		_toast("Hold Q or E for one hook, Control for both, Shift for gas, Space twice to shoot up. R takes it off again", Color("dce8ff"))
	while is_instance_valid(own) and not own.dead and (own.has_state("gear") or ghost and K.t < 1.0):
		await frame()
		if not is_instance_valid(own):
			break
		if own.kin.idle_hands() or own.has_state("wolf") or own.steed.on() or own.kin.changing():
			break
		var dt := mine()
		K.t += dt
		if not ghost:
			_keys(K, dt)
		for s in ["L", "R"]:
			_wire(K[s], s, dt)
		_wear(K, dt)
	_undress(K)


func _undress(K: Dictionary) -> void:
	for s in ["L", "R"]:
		for n in [K[s].tip, K[s].wire, K.blade[s], K.box[s], K.air[s]]:
			if n != null and is_instance_valid(n):
				n.queue_free()
	if is_instance_valid(K.get("plume")):
		K.plume.let_go()
	rig = {}
	if is_instance_valid(own):
		own.states.erase("gear")
		own.wire = {}
		G.fx.puffs(own.mid(), .4 * own.size, "wind", 6, .45, Color("e8eef8"))
	if not ghost:
		G.ui.hooks = []


## R, with it in your hand
func take_off() -> void:
	own.states.erase("gear")


# ------------------------------------------------------------ keys
func _keys(K: Dictionary, dt: float) -> void:
	var on: bool = G.ui.open == "" and not G.ui.typing and not own.stuck()
	var bot: Dictionary = K.get("bot", {})      # for checks: what somebody would be holding
	var held := func(k: int, n: String) -> bool: return on and (Input.is_physical_key_pressed(k) or bot.get(n, false))
	K.gas = held.call(KEY_SHIFT, "gas") and (own.air or hanging())
	K.two = held.call(KEY_CTRL, "both") and not own.has_state("fly") and not own.wet      # both of them at once, for as long as it is held (flying by magic it is the key for down)
	if not own.air:
		K.up = true
	var sp: bool = held.call(KEY_SPACE, "jump")
	if sp and not K.was.get("jump", false):      # twice, quickly: straight up
		if K.t - K.hop < .30 and own.air and K.dash <= 0 and not own.has_state("fly"):
			K.hop = -9.0
			if K.up:      # one, until a hook bites again or you have been on the ground
				K.up = false
				K.dash = .55
				_tell_("gas", "k_gas", own.mid() + Vector3(0, 10, 0))
			else:
				Sfx.at("reel", own.mid(), -12, 1.6)
		else:
			K.hop = K.t
	K.was["jump"] = sp
	K.cd -= dt
	K.dash -= dt
	if K.wound and (not on or G.main.stop_held and own.stuck()):
		_tell_("wind0", "k_wind", own.aim, {"k": 0, "q": int(K.way > 0)})
	elif K.wound and Time.get_ticks_msec() - K.grip > 45 and Engine.get_process_frames() - K.frame > 1:      # let go: there it goes
		_tell_("blade0%d" % int(K.way > 0), "k_blade", own.aim, {"k": 0, "q": int(K.way > 0)})
		K.cd = .22
	K.wheel = move_toward(K.wheel, 0.0, dt * 2.2)
	for s in ["L", "R"]:
		var own_: bool = held.call(KEY_Q if s == "L" else KEY_E, s)
		var q: bool = own_ or K.two
		var h: Dictionary = K[s]
		if q and not K.was.get(s, false):
			if s == "L" or own.air or K.two or G.main._near_use().is_empty():      # (somebody to talk to comes first)
				_shoot_(K, s, K.two or held.call(KEY_E if s == "L" else KEY_Q, "R" if s == "L" else "L"))
		elif not q and h.state in [1, 2] and h.t > .12:
			_tell_("hook%s0" % s, "k_hook", h.p, {"side": s, "go": 0})
		K.was[s] = q
	for q in [[KEY_W, "w"], [KEY_A, "a"], [KEY_S, "s"], [KEY_D, "d"]]:      # twice the same way, quickly
		var p: bool = held.call(q[0], q[1])
		if p and not K.was.get(q[1], false):
			if K.tap[0] == q[1] and K.t - K.tap[1] < .24 and own.air and K.dash <= 0:
				var f: Vector3 = own.facing()
				var d: Vector3 = {"w": f, "s": -f, "a": -_right(f), "d": _right(f)}[q[1]]
				K.dash = .55
				_tell_("gas", "k_gas", own.mid() + d * 10.0)
			K.tap = [q[1], K.t]
		K.was[q[1]] = p
	K.look -= dt
	if K.look <= 0:      # is there anything to hold on to where you are looking?
		K.look = .08
		K.can = not _seek().is_empty()
	G.ui.hooks = [K.can, K.L.state, K.R.state, K.up]


## the first thing under the crosshair a hook would stay in
func _seek() -> Dictionary:
	var dv: Vector3 = -own.eye.basis.z
	var o: Vector3 = own.eye.origin + dv * maxf(0.0, (own.mid() - own.eye.origin).dot(dv))
	if ter.open(o) < .1:
		o = own.mid()
	return _touch(o, o + dv * REACH)


## what a hook meets between a and b
func _touch(a: Vector3, b: Vector3) -> Dictionary:
	var L := a.distance_to(b)
	if L < .01:
		return {}
	var d := (b - a) / L
	var o := {}
	var best := L
	var g: Vector3 = ter.ray(a, d, L)
	if a.distance_to(g) < L - .05:
		best = a.distance_to(g)
		o = {"p": g, "kind": "ground"}
	var hit = own.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * best, 1))
	if hit:
		best = a.distance_to(hit.position)
		o = {"p": hit.position, "kind": "solid"}
	var n := int(best / 12.0) + 1
	var seen := {}
	for i in n:
		var len_ := best / n
		for e in wor.near(a + d * (i + .5) * len_, len_ * .5 + 1.5):
			if seen.has(e.get("id", e.p)) or e.r <= 0 or not e.on or e.k == "solid" or e.has("body"):      # (walls are met above)
				continue
			seen[e.get("id", e.p)] = true
			var box: AABB = G.prop_aabb(e.k)
			var tall: float = box.end.y * e.s
			if tall < 1.6:
				continue
			var tree: bool = e.k in wor.TREE and int(wor.TREE[e.k][4]) == 1 or e.k in ["cactus", "tree_ash", "tree_ancient"]
			var c := Geometry3D.get_closest_points_between_segments(a, a + d * best, e.p, e.p + Vector3(0, tall * (.86 if tree else 1.0), 0))
			var r: float = e.r + .25
			if tree and c[1].y > e.p.y + tall * .38:      # a crown has branches in it
				r = maxf(r, minf(box.size.x, box.size.z) * .30 * e.s)
			if c[0].distance_to(c[1]) < r and a.distance_to(c[0]) < best:
				best = a.distance_to(c[0])
				o = {"p": c[1] if tree else c[0], "kind": "prop", "e": e}
		if not o.is_empty() and o.kind == "prop" and best < (i + 1) * len_:
			break
	for c in G.creatures:
		if not G.prey(c) or c == own or c.get("visible") == false:
			continue
		var k: float = (c.mid() - a).dot(d)
		if (k < -.5 or k > best + c.rad) and not c.has_method("ray"):
			continue
		if c.has_method("ray"):
			var far: float = c.ray(a, d, best)
			if far < best:
				best = far
				o = {"p": a + d * far, "kind": "who", "who": c}
			continue
		if (a + d * clampf(k, 0.0, L)).distance_to(c.mid()) < c.rad + .35:
			best = clampf(k, 0.0, L)
			o = {"p": c.mid().lerp(a + d * best, .6), "kind": "who", "who": c}
	return o


func _shoot_(K: Dictionary, s: String, both: bool) -> void:
	var h: Dictionary = K[s]
	if h.state in [1, 2]:
		return
	var q := _seek()
	var to: Vector3 = q.p if not q.is_empty() else own.eye.origin - own.eye.basis.z * REACH
	if both:      # side by side they do not go to the same nail
		var far: float = own.mid().distance_to(to)
		to += _right(own.facing()) * (-1.0 if s == "L" else 1.0) * minf(far * (.05 if far <= 50.0 else .10), 9.0)
	_tell_("hook%s1" % s, "k_hook", to, {"side": s, "go": 1})


## out, caught, or back. The one who shot it finds out what it hits and tells the others
func _word(s: Dictionary, at_: Vector3) -> void:
	if not worn():
		if not ghost:
			return
		_gear(Vector3.ZERO, Vector3.ZERO)
		if not worn():
			return
	var h: Dictionary = rig[s.side]
	match int(s.go):
		1:
			h.state = 1
			h.t = 0.0
			h.p = _hip(s.side)
			var d := (at_ - h.p).normalized() as Vector3
			h.v = d * (SHOT + maxf(0.0, own.vel.dot(d)))
			h.who = null
			h.e = null
			Sfx.at("hook_shot", h.p, -9, randf_range(.95, 1.08))
			G.fx.puffs(h.p, .16 * own.size, "wind", 3, .3, Color("f2f6ff"))
		2:
			h.state = 2
			h.p = at_
			h.t = 0.0
			Sfx.at("hook_bite", at_, -5)
			G.fx.burst(at_, "metal", 9, 5, .12, .3, 12, STEEL)
			if h.kind == "who" or ghost:
				h.who = null
				var near_ := 4.0
				for c in G.creatures:
					if c != own and not c.dead and c.mid().distance_to(at_) < near_ + c.rad:
						near_ = c.mid().distance_to(at_) - c.rad
						h.who = c
				if h.who != null and (not ghost or near_ < .8):
					h.off = h.who.global_basis.inverse() * (at_ - h.who.global_position) if h.who is Node3D else Vector3.ZERO
				else:
					h.who = null
		0:
			if h.state in [1, 2]:
				h.state = 3
				h.t = 0.0
				Sfx.at("reel", own.mid(), -17, 1.2)


## coming in fast and low you slide on. Dropping out of the sky you land like anybody else, and it hurts like anybody else
func skims(flat: float, down: float) -> bool:
	return flat >= SKID and down <= 17.0 and down < flat * .8 and worn() and (rig.flown or ghost) and rise() < .6


## how steeply it goes up in front of you: 1 is forty-five degrees
func rise() -> float:
	var way := Vector3(own.vel.x, 0, own.vel.z)
	if way.length() < .5:
		return 0.0
	way = way.normalized()
	var p: Vector3 = own.global_position
	var n: Vector3 = ter.normal(p.x, p.z, p.y)
	var q := p + way * 1.6
	return maxf(-way.dot(n) / maxf(n.y, .05), (ter.walk(q.x, q.z, p.y + 1.2) - p.y) / 1.6)


## where it holds
func _end(h: Dictionary) -> Vector3:
	if h.who != null and is_instance_valid(h.who):
		h.p = h.who.global_position + h.who.global_basis * h.off
	return h.p


func _hip(s: String) -> Vector3:
	var x: Transform3D = own.sk.global_transform * own.sk.get_bone_global_pose(own.bi.hips)
	return x * Vector3(.19 if s == "L" else -.19, .0, .14)


func _wire(h: Dictionary, s: String, dt: float) -> void:
	h.t += dt
	var a := _hip(s)
	match int(h.state):
		1:
			var b: Vector3 = h.p + h.v * dt
			if not ghost:
				var q := _touch(h.p, b)
				if not q.is_empty() and a.distance_to(q.p) > 1.2:
					h.kind = q.kind
					h.e = q.get("e")
					h.n = -h.v.normalized()
					_tell_("hook%s2" % s, "k_hook", q.p, {"side": s, "go": 2})
					_caught(h)
					return
			h.p = b
			if h.t > .95 or a.distance_to(b) > REACH + 6.0:
				h.state = 3
				h.t = 0.0
		2:
			var e := _end(h)
			h.test -= dt
			if not ghost and h.test <= 0:
				h.test = .2
				var off: bool = a.distance_to(e) > REACH * 1.7
				match h.kind:
					"who": off = off or h.who == null or not is_instance_valid(h.who) or h.who.dead
					"prop": off = off or h.e == null or not h.e.on
					"ground": off = off or ter.open(e) > 1.4
					"solid": off = off or own.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(e + h.n * .8, e - h.n * .8, 1)).is_empty()
				if off:      # what it held on to is not there any more
					_tell_("hook%s0" % s, "k_hook", e, {"side": s, "go": 0})
		3:
			h.p = h.p.move_toward(a, dt * 190.0)
			if h.p.distance_to(a) < .5:
				h.state = 0
	var on: bool = h.state > 0 and not (ghost and own.hidden())
	h.tip.visible = on
	h.wire.visible = on
	if on:
		_stretch(h.wire, a, h.p, 1.0)
		var d: Vector3 = h.p - a
		if d.length() > .05:
			d = d.normalized()
			h.tip.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.RIGHT), h.p)


## it bites, and off you go
func _caught(h: Dictionary) -> void:
	rig.up = true
	var d: Vector3 = _end(h) - own.mid()
	var n := d.normalized()
	own.air = true
	own.coyote = 0
	own.vel += n * 7.0
	own.vel.y = maxf(own.vel.y, 3.5) + clampf(d.y * .34, 0.0, 11.0)
	own.push_t = maxf(own.push_t, own.t + .05)


## the wheel. Up: more line, down: less
func reel(k: float) -> bool:
	if not hanging():
		return false
	rig.wheel = clampf(rig.wheel - k * .4, -.8, .8)
	Sfx.at("reel", own.mid(), -14)
	return true


# ------------------------------------------------------------ and what all that does to you
## your way through the air, once a step. False: walk like anybody else
func drive(dt: float, wish: Vector3) -> bool:
	if not worn():
		return false
	var v: Vector3 = own.vel
	var l := []
	for s in ["L", "R"]:
		if rig[s].state == 2:
			l.append(_end(rig[s]))
	var flat := Vector2(v.x, v.z).length()
	if not own.air and l.is_empty():
		rig.wall = 0.0
		if not rig.skid:
			return false
		# down on your heels, on what is left of the speed. It goes where you point it: across to turn, back to brake, on to keep it
		var way := Vector3(v.x, 0, v.z) / maxf(flat, .01)
		var slow := 9.0 + flat * .55
		if wish.length() > .1:
			var w := wish.normalized()
			var ang := way.signed_angle_to(w, Vector3.UP)
			if absf(ang) > 1.9:      # heels in
				slow += 42.0
			else:
				way = way.rotated(Vector3.UP, clampf(ang, -2.4 * dt, 2.4 * dt))
				slow = lerpf(6.0 + flat * .42, slow + 3.0, clampf(absf(ang) / 1.6, 0, 1))
		var up := rise()
		if up > .9 or own.is_on_wall():      # that is a wall
			rig.skid = false
			own.vel = Vector3(0, minf(v.y, 0.0), 0)
			return false
		slow += maxf(0.0, up) * 55.0
		var sl: Vector3 = ter.normal(own.global_position.x, own.global_position.z, own.global_position.y)
		var q := way * maxf(0.0, flat - slow * dt) + Vector3(sl.x, 0, sl.z).normalized() * maxf(0.0, Vector2(sl.x, sl.z).length() - .22) * 14.0 * float(up < 0.0) * dt      # (down something steep it goes on)
		own.vel = Vector3(q.x, maxf(v.y - HEAVY * dt, -8.0), q.z)
		rig.jet += dt
		if rig.jet > .05:
			rig.jet = 0.0
			G.fx.dust(own.global_position, .5)
		return true
	var p: Vector3 = own.mid()
	var over := false
	for e in l:
		over = over or e.y > p.y
	v.y -= HEAVY * (.5 if over else 1.0) * dt
	var gas: bool = rig.gas
	for e in l:
		var n: Vector3 = e - p
		var far := n.length()
		n /= maxf(far, .01)
		var away := v.dot(n) < 0
		if not (away and gas) and far > 2.6:
			v += n * PULL * (1.0 if l.size() == 1 else .55) * dt
		if away and not gas:
			v -= v * minf(1.0, 2.0 * dt)
	if l.size() > 0:
		var m := Vector3.ZERO
		for e in l:
			m += e / l.size()
		var n := (m - p).normalized()
		if absf(rig.wheel) > .05 or gas and v.dot(n) < 0:      # round it goes, and none of the speed is lost
			var sp := v.length() + 5.0 * dt
			var most = 1.539 * (1.0 - rig.wheel)      # (wheel down: in)
			var to := v.normalized() if v.length() > .1 else n
			var ang := n.angle_to(to)
			if ang > most and ang > .001:
				var ax := n.cross(to)
				ax = ax.normalized() if ax.length() > .001 else Vector3.UP
				to = n.rotated(ax, most)
			v = to * sp
	if wish.length() > .1:
		var most := JET if gas else 7.0
		if gas or Vector3(v.x, 0, v.z).dot(wish) < 13.0:
			v += wish * most * dt
	if gas:
		v.y += 3.5 * dt
		own.states["gasjet"] = G.now + .15
	if own.is_on_wall() and wish.length() > .1 and rig.wall < 1.0:      # a few steps up it
		rig.wall += dt
		v.y = maxf(v.y, 7.5)
	v *= exp(-dt * (.03 + maxf(0.0, v.length() - 55.0) * .006))
	own.vel = v.limit_length(FAST)
	own.air = true
	if v.length() > 24.0:      # more to see when it all comes at you quickly
		_back_off(clampf((v.length() - 24.0) * .05, 0.0, 2.2), .3)
	return true


## a cloud, and you are somewhere else
func _burst_(at_: Vector3) -> void:
	if not worn():
		return
	var d = at_ - own.mid()
	d = d.normalized()
	Sfx.at("gas", own.mid(), -6, .85)
	own.states["gasjet"] = G.now + .30
	own.wire["burst"] = own.t
	own.wire["bf"] = own.mdl.rotation.y
	own.wire["ba"] = wrapf(atan2(d.x, d.z) - own.mdl.rotation.y, -PI, PI) if d.y < .8 else PI
	rig.flown = true
	_hoop(own.mid() - d * .4, d, .2, 1.9 * own.size, .3, Color("eaf2ff"), .1, .18)
	if ghost:
		return
	var v: Vector3 = own.vel
	if d.y > .8:      # up: whatever you were falling is forgotten
		own.vel = Vector3(v.x * .9, maxf(v.y, 0.0) * .4 + 24.0, v.z * .9)
		return
	var was := v.length()
	var fell := v.y
	v += d * 30.0
	own.vel = v.normalized() * minf(v.length(), maxf(was + 6.0, 42.0))
	own.vel.y = maxf(own.vel.y, minf(fell + 6.0, 1.5))      # (a fall it only softens)


# ------------------------------------------------------------ the blades
## the left button, every step it is down: both blades back, for as long as you like. They come round when you let go
func wind() -> void:
	if not worn():
		return
	if not rig.wound:
		if rig.cd > 0:
			return
		rig.way = -rig.way
		_tell_("wind1%d" % int(rig.way > 0), "k_wind", own.aim, {"k": 1, "q": int(rig.way > 0)})
	rig.grip = Time.get_ticks_msec()
	rig.frame = Engine.get_process_frames()


func _wind(on: int, way: int) -> void:
	if not worn():
		return
	rig.wound = on == 1
	rig.way = 1.0 if way else -1.0
	if on and rig.slash > .3:
		rig.slash = 9.0


## 0: across, 1: all the way round
func blade(kind: int) -> void:
	if not worn() or rig.cd > 0:
		return
	rig.cd = .22 if kind == 0 else .80
	rig.way = -rig.way
	_tell_("blade%d%d" % [kind, int(rig.way > 0)], "k_blade", own.aim, {"k": kind, "q": int(rig.way > 0)})


func _blade(kind: int, way: int) -> void:
	if not worn():
		return
	var K := rig
	K.slash = .02 if K.wound and kind == 0 else 0.0
	K.wound = false
	K.kind = kind
	K.way = 1.0 if way else -1.0
	Sfx.at("slash", own.mid(), 0, 1.25 if kind == 0 else 1.0)
	var L := CUT if kind == 0 else .62
	var hit := {}
	var t := 0.0
	while t < L and is_instance_valid(own) and worn():
		await frame()
		if not is_instance_valid(own):
			break
		t += mine()
		if ghost or t < .02:
			continue
		var p: Vector3 = own.mid() + own.facing() * (.9 if kind == 0 else 0.0)
		var r: float = (2.7 if kind == 0 else 3.3) * own.size
		var turn := 0 if kind == 0 else int(t / .21)
		for c in foes(p, r):
			var id := [c.get_instance_id(), turn]
			if hit.has(id):
				continue
			hit[id] = true
			var other: Vector3 = c.vel if c.get("vel") is Vector3 else Vector3.ZERO
			var sp: float = (own.vel - other).length()      # the faster you come past, the deeper it goes
			var side := _right(own.facing())
			_cut(c.mid(), (side + Vector3(0, .25 * K.way, 0)).normalized(), 3.0 + minf(5.0, sp * .1), .09, .22, Color("e8f0ff"))
			Sfx.at("slash", c.mid(), 3, 1.1)
			wor.edge = wor.halves.plane(c.mid(), Vector3(.2 * K.way, 1, 0))
			mag.strike(c, S("metal", (36.0 + 6.0 * sp) * (1.0 if kind == 0 else .55)), 1, own.vel.limit_length(9.0) * .6 + Vector3(0, 3, 0))
			wor.edge = null
			if sp > 26.0:
				_shake(.12, c.mid())
		var step := 100 + turn
		if not hit.has(step):
			hit[step] = true
			wor.swipe(wor.halves.plane(p, Vector3(.15 * K.way, 1, 0)), p, r * .8, 60.0 + own.vel.length() * 7.0, own.facing() * 4.0)


# ------------------------------------------------------------ how it looks on you
func _wear(K: Dictionary, dt: float) -> void:
	var hid: bool = own.hidden() and ghost
	var m: Basis = own.mdl.global_basis
	var z: float = m.x.length()
	var hang := hanging()
	var v: Vector3 = own.vel
	var flat := Vector2(v.x, v.z).length()
	K.slash += dt
	var L := CUT if K.kind == 0 else .62
	var su: float = K.slash / L
	var W: Dictionary = own.wire
	W["till"] = own.t + .12
	var up_: bool = own.air and (hang or flat > 9.0 or absf(v.y) > 7.0)
	if hang:
		K.flown = true
	if own.air:
		K.off = 0.0 if up_ else K.off + dt      # how long since that was flying and not just a hop
		K.vy = -v.y
		if K.skid and K.off > .3:
			K.skid = false
	elif not hang and K.off < .3 and skims(flat, K.vy):
		K.skid = true
		K.off = 9.0
	elif hang or flat < (8.0 if not ghost else 9.5):
		K.skid = false
	if not own.air and not hang and not K.skid:      # down again: the next jump is only a jump
		K.flown = false
	W["mode"] = "air" if up_ else "slide" if not own.air and K.skid else ""
	if W.mode != "slide":
		W["since"] = own.t
	W["steer"] = lerpf(W.get("steer", 0.0), clampf(wrapf(atan2(v.x, v.z) - K.head, -PI, PI) / maxf(dt, .001) * .4, -1, 1) if K.skid else 0.0, minf(1, dt * 9))
	K.head = atan2(v.x, v.z)
	if K.skid and not own.air:
		Sfx.hum("skid%d" % own.get_instance_id(), "sand", -20.0 + clampf(flat * .3, 0, 9.0), .8 + clampf(flat * .01, 0, .4), own.global_position)
	W["lean"] = 0.0
	if hang:
		var to := Vector3.ZERO
		for s in ["L", "R"]:
			if K[s].state == 2:
				to += (_end(K[s]) - own.mid()).normalized()
		W.lean = clampf((m.orthonormalized().inverse() * to).x, -1.0, 1.0)
	W["one"] = 0.0 if not hang or K.L.state == 2 and K.R.state == 2 else 1.0 if K.L.state == 2 else -1.0
	W["cut"] = su if su < 1.0 else -1.0
	W["wind"] = K.wound
	W["spin"] = K.kind == 1
	W["way"] = K.way
	own.bare_t = maxf(own.bare_t, own.t + .2)
	var hips: Transform3D = own.sk.global_transform * own.sk.get_bone_global_pose(own.bi.hips)
	var chest: Vector3 = (own.sk.global_transform * own.sk.get_bone_global_pose(own.bi.chest)).origin
	for s in ["L", "R"]:
		var q := 1.0 if s == "L" else -1.0
		var b: Node3D = K.box[s]
		b.visible = not hid
		b.global_transform = hips * Transform3D(Basis(Vector3.RIGHT, -.42) * Basis.from_scale(Vector3(q, 1, 1)), Vector3(q * .185, -.035, -.02))
		var hb: Transform3D = own.sk.global_transform * own.sk.get_bone_global_pose(own.bi["hand" + s])
		var p := hb * Vector3(.02 * q, -.05, .02)
		var want: Vector3
		if su < 1.0:      # straight out from the shoulder, wherever the hand is on its way round
			want = (p - chest) * Vector3(1, .5, 1)
			want = want.normalized() + m.z.normalized() * .1
		elif K.wound:      # behind you, points back
			want = ((p - chest) * Vector3(1, .3, 1)).normalized() - m.z.normalized() * .75 + Vector3(0, .12 * q * K.way, 0)
		elif W.mode == "air":
			want = m * Vector3(q * .55, .05, -.85)
		elif W.mode == "slide":
			want = m * Vector3(q * .8, .22, -.6)
		else:
			want = m * Vector3(q * .30, -.38, -.88) if flat > 3.0 else m * Vector3(q * .34, -.86, .25)
		var y: Vector3 = (K.at[s] as Vector3).lerp(want.normalized(), 1.0 - exp(-dt * ((60.0 if K.kind == 0 else 120.0) if su < 1.0 else 26.0 if K.wound else 12.0))).normalized()
		K.at[s] = y
		var lead: Vector3 = (Vector3.UP.cross(y) * -K.way) if su < 1.0 or K.wound else Vector3.DOWN      # the edge goes first
		var x := y.cross(lead)
		x = x.normalized() if x.length() > .05 else m.x.normalized()
		var bl: Node3D = K.blade[s]
		bl.visible = not hid
		bl.global_transform = Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3.ONE * z), p)
		var sw = K.air[s]      # the air it has been through
		if su < 1.0 and not hid:
			if sw == null:
				sw = load("res://scripts/swoosh.gd").new()
				sw.own = own
				add_child(sw)
				K.air[s] = sw
			sw.add(p + y * .30 * z, p + y * .98 * z)
		if sw != null and not sw.step(dt):
			sw.queue_free()
			K.air[s] = null
	if worn() and hang and not hid and v.length() > 9.0:      # a line is out: the wheels in the boxes, letting out and taking in
		Sfx.hum("whir%d" % own.get_instance_id(), "gear_whir", -27.0 + clampf(v.length() * .25, 0, 9.0), .75 + clampf(v.length() * .012, 0, .6), own.mid())
	K.plume.at(hips * Vector3(0, -.05, -.38), own.has_state("gasjet") and own.air and not hid, dt)
	if own.has_state("gasjet") and own.air and not hid:
		Sfx.hum("jet%d" % own.get_instance_id(), "gear_jet", -15.0, .96 + clampf(v.length() * .004, 0, .16), own.mid())
