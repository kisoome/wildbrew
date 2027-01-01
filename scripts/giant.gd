extends "res://scripts/beast.gd"
## The big ones from the walled island. They are slow to think, quick to grab, and thick everywhere but at the back of the neck.
## Put out their eyes, cut their legs from under them, or come down behind them with a blade.
const BULK := preload("res://scripts/bulk.gd")
# [wind-up, recovery] for one ten metres tall
const DOES := {"gstomp": [.75, .75], "gkick": [.60, .70], "gsmash": [.85, .95], "gsweep": [.60, .80], "ggrab": [.60, .80], "geat": [2.60, 1.10], "gbite": [.55, .65], "gflop": [.65, 2.00],
	"gcombo": [.55, 1.55], "gleap": [.60, 1.80], "grock": [1.50, .70], "gswat": [1.40, .50], "gblind": [5.00, .60], "gdown": [8.00, 1.40], "groar": [.60, 1.30]}
# how each sort moves, how often it changes its mind about whom to follow, how fast it turns
const SORT := {
	"gawker": {"walk": 0, "slow": 4.2, "fast": 5.6, "mind": 9.0, "turn": 1.5, "mdl": ["giant_a", "giant_b"]},
	"bolter": {"walk": 1, "slow": 4.6, "fast": 14.5, "mind": 5.0, "turn": 2.4, "mdl": ["giant_b", "giant_a", "giant_d"]},
	"leaper": {"walk": 2, "slow": 5.0, "fast": 13.0, "mind": 4.0, "turn": 2.8, "mdl": ["giant_b", "giant_c"]},
	"pitcher": {"walk": 3, "slow": 5.0, "fast": 10.5, "mind": 1.5, "turn": 3.0, "mdl": ["giant_c"]},
	"creeper": {"walk": 4, "slow": 5.0, "fast": 17.0, "mind": 2.5, "turn": 3.2, "mdl": ["giant_d"]},
}
const LIMBS := [["hips", "chest", .95, "body"], ["chest", "neck", .95, "body"], ["head", "", .95, "head"], ["armL", "foreL", .42, "armL"], ["foreL", "gripL", .40, "armL"], ["armR", "foreR", .42, "armR"], ["foreR", "gripR", .40, "armR"],
	["legL", "shinL", .58, "legL"], ["shinL", "footL", .42, "legL"], ["legR", "shinR", .58, "legR"], ["shinR", "footR", .42, "legR"]]
var bk
var S := {}
var side := "R"
var aim_ := Vector3.ZERO     # where the move is meant to land, in the world
var pair := 0.0
var asked := Vector3.ZERO    # the last place somebody tried to hit it, and when
var asked_f := -1
var asked_d := 0.0
var part := "body"
var ache_ := {"legL": 0.0, "legR": 0.0, "armL": 0.0, "armR": 0.0, "eyes": 0.0}
var mind_t := 0.0
var calm := 0.0
var way_ := 0.0
var idle_ := 0.0
var wall_t := 0.0
var wall_n := Vector3.ZERO
var stuck_t := 0.0
var held = null              # whoever is in its hand
var got_ := {}
var gone_t := -1.0           # since it fell
var back_ := false
var doze := 0.0
var steam: GPUParticles3D
var steam_t := 0.0
var step_ := 0.0
var bad := 0.0


func setup(k: String, scale_ := 1.0, tint := Color(1, 1, 1, 0), lvl := 1) -> void:
	S = SORT[k]
	super(k, scale_, tint, 1)
	bk = BULK.new(sk)
	bk.t = phase * 10.0
	doze = float(G.main.is_night())      # after dark one finds them asleep on their feet
	wade = 9.0 * sc
	pop = 1.0
	way_ = phase
	for m in mdl.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 6.0


func shape(_k: String, s: float) -> String:
	return S.mdl[int(s * 997.0) % S.mdl.size()]


func span(n: String) -> Array:
	if not DOES.has(n):
		return super(n)
	var f := clampf(.55 + .45 * sqrt(sc), .7, 1.6) * (.8 if kind in ["leaper", "creeper", "pitcher"] else 1.0)
	if n in ["gblind", "gdown", "geat"]:
		f = 1.0
	return [DOES[n][0] * f, DOES[n][1] * f]


# ------------------------------------------------------------ where it can be touched
func _w(n: String, off := Vector3.ZERO) -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(bi[n]) * off)


func nape() -> Vector3:
	return _w("neck", Vector3(0, .18, -.50))


## the point of it nearest to p, as if it were as thick as `rad` everywhere
func near(p: Vector3) -> Vector3:
	var bd := 9e9
	var bq := mid()
	var bn := "body"
	for l in LIMBS:
		var a := _w(l[0]) if l[3] != "head" else _w("head", Vector3(0, .9, 0))
		var q := Geometry3D.get_closest_point_to_segment(p, a, _w(l[1])) if l[1] != "" else a
		var x: float = q.distance_to(p) - float(l[2]) * sc
		if x < bd:
			bd = x
			bq = q
			bn = l[3]
	var f := Engine.get_process_frames()
	if f != asked_f or bd < asked_d:
		asked_f = f
		asked_d = bd
		asked = p
		part = bn
		if p.distance_to(nape()) < 1.5 * sc + .9 and (sk.global_transform.affine_inverse() * p).z < (sk.get_bone_global_pose(bi.neck).origin.z + .55):
			part = "nape"
		elif bn == "head" and p.distance_to(_w("head", Vector3(0, .95, .75))) < .85 * sc + .6:
			part = "eyes"
	var d_ := p - bq
	return bq if d_.length() < .01 else p - d_.normalized() * maxf(0.0, bd + rad)


## how far along this line it is met. For hooks
func ray(a: Vector3, dir: Vector3, far: float) -> float:
	var best := INF
	for l in LIMBS:
		var p := _w(l[0]) if l[3] != "head" else _w("head", Vector3(0, .9, 0))
		var q := _w(l[1]) if l[1] != "" else p + Vector3(0, .01, 0)
		var c := Geometry3D.get_closest_points_between_segments(a, a + dir * far, p, q)
		if c[0].distance_to(c[1]) < float(l[2]) * sc + .15:
			best = minf(best, maxf(0.0, a.distance_to(c[0]) - float(l[2]) * sc))
	return best


func damage(n: float, el := "", push := Vector3.ZERO, el2 := "", quiet := false) -> float:
	if dead:
		return 0.0
	var at := part if asked_f >= Engine.get_process_frames() - 2 else "body"
	var deep: bool = "metal" in [el, el2] or G.world.edge != null
	match at:
		"nape":
			n *= 4.5 if deep else 3.0
			G.fx.text(nape() + Vector3(0, 1.5, 0), "Nape!", Color("ffd76a"), 1.5)
			G.fx.streaks(nape(), "blood", 16, 12, .5, .35, -fwd() + Vector3.UP)
		"head", "eyes": n *= .9
		_: n *= .55
	var was := n
	n = super(n, el, push * .2, el2, quiet)
	if not quiet and not dead:
		_limb(at, was)
		if G.net.client:
			G.net.tell_to(1, "limb", [nid, at, was])
	return n


## legs give way, hands let go, eyes close. For a while
func _limb(at: String, n: float) -> void:
	if G.net.client or not ache_.has(at):
		return
	calm = 0.0
	ache_[at] += n
	if ache_[at] < maxhp * (.035 if at == "eyes" else .075):
		return
	ache_[at] = 0.0
	steam_t = 1.5
	if at.begins_with("arm"):
		if held != null and at.ends_with(side):
			_loose()
			busy = 0
			mv = ""
			put("stag", 1.0)
	elif mv == "gdown" and mt < ml:
		if at != "eyes" and not pair > 0:      # the other one as well
			_loose()
			_go("gdown", global_position, "L", 1.0)
	elif at == "eyes":
		_loose()
		_go("gblind", global_position, "L", 0.0)
	else:
		_loose()
		_go("gdown", global_position, at.right(1), 0.0)


func take(n: float, el: String, el2: String, push: Vector3, who: int) -> void:
	calm = 0.0
	cut_ok = cut != null and not "metal" in [el, el2]      # a blade opens the neck; it takes more than that to halve one
	super(n, el, el2, push, who)


func put(s: String, dur: float) -> void:
	if s in ["stag", "root", "shock"]:
		dur *= .35
	elif s in ["frozen", "gold", "float", "bubble", "dance"]:
		dur *= .6
	super(s, dur)


# ------------------------------------------------------------ what it wants
func _find() -> void:
	if team != 0:
		super()
		return
	if mind_t > 0 and tgt != null and is_instance_valid(tgt) and not tgt.dead and tgt.global_position.distance_to(global_position) < 190:
		return
	tgt = null
	mind_t = float(S.mind) * randf_range(.7, 1.3)
	var bd := 120.0 if doze < .5 else 16.0
	for pl in G.net.folk():
		if not pl.dead and not pl.hidden() and pl.global_position.distance_to(global_position) < bd:
			bd = pl.global_position.distance_to(global_position)
			tgt = pl
	for c in G.creatures:
		if c.team in [1, 3] and not c.kind in ["player", "trader"] and not c.dead and c.global_position.distance_to(global_position) < bd * .6:
			bd = c.global_position.distance_to(global_position)
			tgt = c


func _ai(dt: float, k: float, fly: float, poly_: bool) -> void:
	if poly_:
		_loose()
		super(dt, k, fly, poly_)
		return
	turn_k = float(S.turn) / maxf(.8, sqrt(sc))
	calm += dt
	bad += dt
	if calm > 5.0 and hp < maxhp:      # it closes up, steaming
		hp = minf(maxhp, hp + maxhp * .03 * dt)
		steam_t = .3
	if busy > 0:
		busy -= dt * k
		_during(dt)
		return
	mind_t -= dt
	think -= dt
	if think <= 0:
		think = randf_range(.25, .45)
		_find()
	if tgt != null and (not is_instance_valid(tgt) or tgt.dead):
		tgt = null
	var sz := sqrt(sc)
	var nite: bool = G.main.is_night() and team == 0 and tgt == null
	doze = move_toward(doze, 1.0 if nite else 0.0, dt * .5)
	_walls(dt)
	if tgt == null:
		if nite:
			return
		idle_ -= dt
		if idle_ < -5.0 - phase:
			idle_ = randf_range(2.0, 5.0)
			way_ += randf_range(-1.6, 1.6)
			var hm := home - global_position
			if Vector2(hm.x, hm.z).length() > 90:
				way_ = atan2(hm.x, hm.z) + randf_range(-.5, .5)
		if idle_ <= 0:
			want = _clear(Vector3(sin(way_), 0, cos(way_))) * float(S.slow) * sz * .6
		return
	var to: Vector3 = tgt.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	var off := absf(angle_difference(rotation.y, atan2(flat.x, flat.z)))
	cd -= dt * k * haste
	if has("dazzle"):
		want = Vector3(cos(t * 2 + phase), 0, sin(t * 2 + phase)) * 3.0
		return
	var l := to * Transform3D(Basis(Vector3.UP, rotation.y))      # in its own measure
	l /= sc
	if cd <= 0:
		var c := _can(l, dist / sc, off)
		if c.size() > 0:
			var m: String = c.pick_random()
			_go(m, tgt.global_position, "L" if (l.x > 0) != (m == "gsweep" and randf() < .3) else "R", 0.0)
			return
	if off > .8 and dist < 26 * sc:      # turns on the spot first
		want = flat.normalized() * .5
		return
	if dist > 2.4 * sc:
		want = _clear(flat.normalized()) * (float(S.fast) if dist > 7 * sc or S.walk != 0 else float(S.slow)) * sz * (1.15 if elite else 1.0)


## which of its moves would reach. l: where they are, ten metres being all of it
func _can(l: Vector3, d_: float, off: float) -> Array:
	var o := []
	var y := l.y + (.9 / sc)
	if y > 6.0 and l.z < .6 and d_ < 2.6:
		return ["gswat"]
	if off > 1.1:
		return ["gstomp"] if d_ < 1.9 and y < 2.5 else []
	if y > 7.2 and y < 10.6 and d_ < 2.9:
		o.append_array(["gbite", "gbite"])
	if y > 3.4 and y < 12.2 and d_ < 4.6:
		o.append_array(["ggrab", "ggrab", "gsweep"])
	if y <= 3.4:
		if d_ < 4.6:
			o.append_array(["ggrab", "ggrab", "gsmash"])
		if d_ < 3.2:
			o.append_array(["gstomp", "gkick"])
		if kind in ["bolter", "creeper", "leaper"] and d_ > 3.6 and d_ < 8.0:
			o.append("gflop")
	if kind == "pitcher":
		if d_ < 4.4 and y < 10:
			o.append_array(["gcombo", "gcombo"])
		if d_ > 9 and dist_ok(d_ * sc) and off < .5:
			o.append("grock")
	if kind in ["leaper", "creeper"] and d_ > 3.5 and d_ < 15 and y < 24 and (y > 5 or randf() < .15) and off < .5:
		o.append_array(["gleap", "gleap"])
	return o


func dist_ok(m: float) -> bool:
	return m < 130.0 and m > 18.0


## stone in the way: along it, not through it
func _walls(dt: float) -> void:
	wall_t -= dt
	if wall_t > 0:
		return
	wall_t = .22
	wall_n = Vector3.ZERO
	var f := Vector3(vel.x, 0, vel.z)
	f = fwd() if f.length() < .5 else f.normalized()
	var a := global_position + Vector3(0, 3.0 * sc, 0)
	for r in [0.0, .7, -.7]:
		var dv := f.rotated(Vector3.UP, r)
		var h = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + dv * (4.0 * sc + vel.length() * .5), 1))
		if h and absf(h.normal.y) < .6:
			wall_n += Vector3(h.normal.x, 0, h.normal.z) * (1.0 if r == 0 else .6)
		var p := global_position + dv * (4.0 * sc + 2.0)
		if G.terrain.h(p.x, p.z) < -3.0 and G.terrain.pond(p.x, p.z) > G.terrain.h(p.x, p.z) + 6.0 * sc:      # nor out to sea
			wall_n -= dv
	if wall_n != Vector3.ZERO:
		wall_n = wall_n.normalized()
		stuck_t += .22
		if tgt == null:
			way_ = atan2(wall_n.x, wall_n.z) + randf_range(-1.0, 1.0)
	else:
		stuck_t = 0.0


func _clear(v: Vector3) -> Vector3:
	if wall_n == Vector3.ZERO or v.dot(wall_n) > 0:
		return v
	var s := v.slide(wall_n)
	if s.length() < .35:
		s = wall_n.cross(Vector3.UP) * (1.0 if sin(phase) > 0 else -1.0)
	return (s.normalized() + wall_n * .25).normalized()


# ------------------------------------------------------------ doing it
func _go(n: String, p: Vector3, sd: String, two: float) -> void:
	busy = span(n)[0] + span(n)[1]
	cd = {"gawker": 1.5, "pitcher": .5, "bolter": .9}.get(kind, .7) * randf_range(.7, 1.3)
	var s_ := (1 if sd == "L" else 0) + (2 if two > 0 else 0)
	G.net.act(self, "move", [n, p, s_])
	move(n, p, s_)


func move(n: String, p: Vector3, sd: int) -> void:
	if dead or not DOES.has(n):
		return
	mv = n
	mt = 0.0
	ml = span(n)[0]
	mr = span(n)[1]
	side = "L" if sd & 1 else "R"
	pair = 1.0 if sd & 2 else 0.0
	aim_ = p
	got_.clear()
	match n:
		"groar", "gblind", "gdown": Sfx.at("roar", global_position, 6, randf_range(.5, .65) / sqrt(maxf(.6, sc)))
		"geat", "ggrab", "gswat": Sfx.at("growl", global_position, 5, .45)
		"gleap", "gflop", "gcombo": Sfx.at("roar", global_position, 2, .8)
		_: Sfx.at("slash", global_position, 2, .45)


func _act_pose(_dt: float) -> void:
	pass


## everywhere: what its limbs meet on the way
func _during(dt: float) -> void:
	if tgt != null and is_instance_valid(tgt) and mt < ml * .8 and not mv in ["gblind", "gdown", "geat", "gswat"]:
		aim_ = tgt.global_position + Vector3(0, .8, 0) + (tgt.vel * (ml - mt) * .55 if tgt.get("vel") is Vector3 else Vector3.ZERO)
		var q := aim_ - global_position
		if Vector2(q.x, q.z).length() > 1.5 * sc:
			want = Vector3(q.x, 0, q.z).normalized() * .4


var hand_was := Vector3.ZERO
## the same on both computers; only the host's hurts (bite() sees to that)
func _strike(dt: float) -> void:
	if mv == "":
		return
	var was := mt
	mt += dt
	var v := mt - ml
	var now: bool = was < ml and mt >= ml
	var live_ := v > 0 and v < mr * .35
	match mv:
		"gstomp":
			if was < ml + .10 and v >= .10:
				var p := _w("foot" + side, Vector3(0, -.3, .3))
				_slam(p, 2.5 * sc, 1.1)
		"gkick":
			if live_: _sweep(_w("foot" + side, Vector3(0, 0, .5)), 1.25 * sc, 1.0, fwd() * 26 + Vector3(0, 14, 0))
		"gsmash":
			if was < ml + .13 and v >= .13:
				_slam((_w("handL") + _w("handR")) * .5, 3.2 * sc, 1.4)
		"gsweep":
			if live_: _sweep(_w("hand" + side), 1.5 * sc, .9, fwd().cross(Vector3.UP) * (20.0 if side == "L" else -20.0) + Vector3(0, 6, 0))
		"gcombo":
			if v > 0 and v < mr * .97:
				var n := clampi(int(v / mr * 3.0), 0, 2)
				var h := side if n % 2 == 0 else ("R" if side == "L" else "L")
				if fposmod(v / mr * 3.0, 1.0) < .55:
					_sweep(_w("hand" + h), 1.35 * sc, .7, fwd() * 20 + Vector3(0, 7, 0), n)
		"gbite":
			if live_: _sweep(_w("head", Vector3(0, .4, .9)), 1.3 * sc, 1.5, fwd() * 8)
		"gflop":
			if now: _rush(aim_ - global_position, 9.0 * sqrt(sc), .55)
			if was < ml + .32 and v >= .32:
				_slam(global_position + fwd() * 4.5 * sc, 4.0 * sc, 1.3)
				_slam(global_position + fwd() * 7.5 * sc, 2.5 * sc, 1.1)
		"ggrab":
			if live_ and held == null and not G.net.client:
				var h := _w("grip" + side)
				for c in [G.player] + G.creatures:
					var thick: float = .4 if c.kind == "player" else c.rad * .5
					if enemy(c) and c.mid().distance_to(h) < 1.15 * sc + thick and (not c.hidden() if c.kind == "player" else c.hgt < 1.6 * sc):
						_grip(c)
						break
		"gleap":
			if now and not G.net.client:
				var to := aim_ - _w("chest")
				var sec := clampf(to.length() / 26.0, .35, .9)
				vel = Vector3(to.x / sec, clampf(to.y / sec + 11.0 * sec, 6.0, 30.0), to.z / sec)
				air = true
				busy = maxf(busy, 2.0)
			if v > .1 and air and held == null and not G.net.client:
				for s in ["L", "R"]:
					for c in G.net.folk():
						if enemy(c) and c.mid().distance_to(_w("grip" + s)) < 1.3 * sc + .4:
							side = s
							_grip(c)
							return
			if v > .25 and not air:
				_slam(global_position, 2.8 * sc, .9)
				mt = ml + mr * .8
		"grock":
			if now:
				var a := _w("grip" + side)
				Sfx.at("slash", a, 4, .5)
				_lob(a, aim_, clampf(a.distance_to(aim_) / 42.0, .5, 2.2), "earth", 3.4 * sc, 1.3, "rock_1", 1.5 * sc, 1.2)
		"gswat":
			if mt > ml * .35 and mt < ml and held == null and not G.net.client:
				for c in G.net.folk():
					if enemy(c) and minf(c.mid().distance_to(_w("grip" + side)), c.mid().distance_to(_w("gripL" if side == "R" else "gripR"))) < .9 * sc:
						_grip(c)
						return
		"geat":
			if held != null and now and not G.net.client:
				var c = held
				_loose(true)
				Sfx.at("bones", _w("head"), 4, .6)
				G.fx.burst(_w("head", Vector3(0, .4, 1)), "blood", 30, 6, .4, .7)
				G.net.bite(c, 9999.0 if c.kind != "player" else maxf(400.0, power() * 9.0), "blood", Vector3.ZERO, self)
	if mt >= ml + mr:
		mv = ""


func _slam(p: Vector3, r: float, k: float) -> void:
	p = G.terrain.surf(p)
	G.fx.ring(p, r * 1.4, "earth", .45)      # the ground stays as it is: they would be standing in their own hole before long
	G.fx.dust(p, r * .8)
	G.fx.shake(minf(.7, r * .10), p)
	Sfx.at("boom_s", p, 3)
	_W().soft = true      # they never did get through the wall by hitting it
	_W().hurt(p, r * .8, 70, "earth")
	_W().soft = false
	_hurt_at(p, r, k, "earth", 11)


func _sweep(p: Vector3, r: float, k: float, kb: Vector3, turn := 0) -> void:
	if Engine.get_process_frames() % 3 == 0:
		_W().soft = true
		_W().hurt(p, r, 90, "earth")
		_W().soft = false
	if G.net.client:
		return
	for c in [G.player] + G.creatures:
		var id := [c.get_instance_id(), turn]
		if not got_.has(id) and enemy(c) and c.mid().distance_to(p) < r + .5:
			got_[id] = true
			G.net.bite(c, power() * k, "", kb, self)
			Sfx.at("hit", p, 5, .5)
			G.fx.shake(.25, p)


# ------------------------------------------------------------ in its hand
func _grip(c) -> void:
	if c.kind == "player" and G.tall_one(c) != null:      # that is somebody its own size
		return
	held = c
	Sfx.at("hit", _w("grip" + side), 3, .6)
	if c == G.player:
		c.grip = [self, side, 0.0]
	elif c.kind == "player":
		G.net.tell_to(c.n.id, "grip", [nid, side])
	_go("geat", c.global_position, side, 0.0)


func _loose(eaten := false) -> void:
	if held == null:
		return
	var c = held
	held = null
	if not is_instance_valid(c):
		return
	if c == G.player:
		if c.grip != null and c.grip[0] == self:
			c.grip = null
	elif c.kind == "player":
		G.net.tell_to(c.n.id, "ungrip", [nid])
	elif not eaten:
		c.vel = Vector3(0, 3, 0)
	if mv == "geat" and not eaten:
		busy = .5
		mt = ml + mr * .5
		cd = 1.2


## they wriggled out, or cut themselves out
func free_(c) -> void:
	if held == c:
		_loose()


# ------------------------------------------------------------ how it looks
func _pose(_p: float, _go: float, _wind: float, sp: float) -> void:
	var dt := get_process_delta_time() * G.ts
	hold.rotation = Vector3.ZERO
	hold.scale = Vector3.ONE * pop
	if global_position.distance_to(G.player.global_position) > 420 and Engine.get_process_frames() % 3 != 0 and mv == "":
		return
	_strike(dt)
	if dead:
		return
	bk.quick = 11.0 if mv != "" else 8.0
	bk.fly = air and mv == "gleap"
	bk.walk(dt, sp / sc, int(S.walk) if not (S.walk == 1 and sp / sc < 6.0) else 0)
	var x := sk.global_transform.affine_inverse()
	if mv != "":
		bk.play(mv, clampf(mt / maxf(.01, ml), 0, 1), clampf((mt - ml) / maxf(.01, mr), 0, 1), side, x * aim_ if mv != "gdown" else Vector3(pair, 0, 0))
	elif tgt != null and is_instance_valid(tgt):
		var l = x * (tgt.global_position + Vector3(0, .8, 0))
		bk.look(l)
		if l.y > 11.0 and Vector2(l.x, l.z).length() < 8.0:      # so close
			bk.reach("L", l + Vector3(.6, 0, 0), .85); bk.reach("R", l - Vector3(.6, 0, 0), .85)
			bk.b("gripL", sin(t * 5) * .5); bk.b("gripR", cos(t * 5) * .5)
	if doze > 0 and mv == "":
		bk.add("chest", .30, 0, 0, doze); bk.mix("neck", doze, .35); bk.mix("head", doze, .45 + sin(t * .8) * .05)
	bk.settle(dt)
	var ph := signf(cos(bk.gait))
	if ph != step_ and sp > 1.0 and not air:
		step_ = ph
		var f := _w("footL" if ph < 0 else "footR")
		Sfx.at("step", f, 4 + sc * 4, .36 / sqrt(maxf(.5, sc)))
		G.fx.shake(minf(.22, .05 * sc + sp * .006), f)
		if f.distance_to(G.player.global_position) < 90:
			G.fx.dust(f, .9 * sc)
	if held != null and is_instance_valid(held) and held.kind != "player":
		held.global_position = _w("grip" + side) - Vector3(0, held.hgt, 0)
		held.vel = Vector3.ZERO
	steam_t = maxf(0, steam_t - dt)
	if steam_t > 0 and randf() < dt * 14:
		G.fx.puffs(mid() + G.rv(2.2 * sc), .9 * sc, "wind", 2, 1.1, Color(1, 1, 1), 1.0, -1.0)


func _bar() -> void:
	super()
	if bar:
		bar.global_position = global_position + Vector3(0, 11.2 * sc, 0)
		bar.scale = Vector3.ONE * 3.2 * sc


# ------------------------------------------------------------ the end of one
func die(n: float, el: String) -> void:
	_loose()
	back_ = phase > PI
	if held == null and G.player.grip != null and G.player.grip[0] == self:
		G.player.grip = null
	super(n, el)


func _fade(_el: String) -> void:
	gone_t = 0.0
	mv = ""
	Sfx.at("roar", global_position, 4, .42)


func _process(dt: float) -> void:
	if not dead:
		super(dt)
		return
	if gone_t < 0:
		return
	dt *= G.ts
	var was := gone_t
	gone_t += dt
	var T := 1.15 * sqrt(maxf(.6, sc))
	var g: float = G.terrain.walk(global_position.x, global_position.z, global_position.y)
	global_position.y = move_toward(global_position.y, g, dt * 14)
	bk.walk(dt, 0.0, 0)
	bk.fall(clampf(gone_t / T, 0, 1), back_)
	bk.quick = 16.0
	bk.fly = false
	bk.settle(dt)
	if was < T and gone_t >= T:
		var s := -1.0 if back_ else 1.0
		for k in [3.0, 7.0]:
			var p = global_position + fwd() * s * k * sc
			G.fx.dust(G.terrain.surf(p), 3.0 * sc)
		G.fx.shake(.55, global_position)
		Sfx.at("boom_s", global_position, 6, .6)
	if gone_t > T + .6 and randf() < dt * 22:      # it goes up in steam
		var s := -1.0 if back_ else 1.0
		G.fx.puffs(global_position + fwd() * s * randf_range(-.5, 9.5) * sc + Vector3(randf_range(-1, 1), .8, randf_range(-1, 1)) * sc, 1.3 * sc, "wind", 3, 1.6, Color(1, 1, 1), 1.0, -1.0)
	var u := clampf((gone_t - T - 1.6) / 3.2, 0, 1)
	if u > 0:
		mp("dissolve", u)
	if u >= 1.0:
		queue_free()
