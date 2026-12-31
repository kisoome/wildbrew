extends "res://scripts/creature.gd"
## Creatures with moves of their own, and the big ones with names.
## A move is picked by whoever runs the world, then played from the same seed on both computers:
## there it hurts, here it is only a picture.

# name: [wind-up, recovery] in seconds
const MOVES := {
	"club": [.42, .45], "hop": [.40, .75], "rock": [.50, .45], "hex": [.55, .55], "mend": [.70, .5],
	"log": [.80, .70], "sweep": [.70, .70], "boulder": [.95, .70], "bite": [.35, .50], "spit": [.55, .55],
	"shards": [.50, .45], "nova": [.65, .55], "mortar": [.70, .65], "swoop": [.30, .60], "pounce": [.50, .70], "web": [.45, .45],
	"gulp": [.55, .70], "tongue": [.55, .60], "laser": [1.70, .80], "stamp": [.60, .60], "slash": [.38, .42], "lunge": [.55, .55], "charge": [.75, 1.10],
	"wake": [1.10, .90], "rage": [.70, .80], "lash": [.80, .70], "roots": [.70, 1.60], "spores": [.70, .90], "petals": [.80, 1.50], "brood": [.80, .70], "devour": [.60, 2.40],
	"smash": [1.00, .80], "quake": [.85, .80], "icicles": [.80, 1.60], "breath": [.80, 2.20], "berg": [1.10, .90], "vault": [.70, 1.50],
	"erupt": [1.35, 2.40], "stare": [1.00, 3.40], "skim": [.80, 4.00],
	"flop": [.70, 1.30], "belch": [.70, .90], "croak": [.80, .80], "bubbles": [.70, 1.30],
	"three": [.45, 1.50], "dive": [.60, .80], "spin": [.70, 1.00], "swords": [.70, 1.60],
	"fan": [.55, .70], "stars": [.75, 1.80], "blades": [.55, 1.20], "blink": [.25, .35], "wheel": [1.00, 3.60], "eclipse": [1.20, 2.40], "volley": [.70, 2.00],
}
var mv := ""             # the move being made
var mt := 0.0
var ml := .5
var mr := .5
var busy := 0.0
var stage := 0
var asleep := false
var dash_v := Vector3.ZERO
var dash_t := 0.0
var last_mv := ""
var hid := 0.0           # how deep in the ground
var bit := 0.0           # so one leap only bites once
var road := []           # where the wyrm's head has been
var segs := []
var dust_t := 0.0
var wst := "under"
var wt := 0.0
var spun := 0.0


func setup(k: String, scale_ := 1.0, tint := Color(1, 1, 1, 0), lvl := 1) -> void:
	if k == "shaman" and tint.a == 0:
		tint = Color(.55, .35, 1.2, .55)
	elif k == "vesper" and tint.a == 0:
		tint = Color(1.15, 1.0, .72, .35)
	super(k, scale_, tint, lvl)
	if k in ["butterfly"]:
		mp("tint", Color.from_hsv(randf(), .55, 1.0, .85))
	elif k == "snapper":
		hid = 1.0
	elif k == "wyrm":
		pop = 1.0
		for i in 13:
			var s: Node3D = G.model("wyrm_seg" if i < 12 else "wyrm_tail")
			s.top_level = true
			add_child(s)
			s.scale = Vector3.ONE * sc * lerpf(1.0, .55, i / 12.0)
			segs.append(s)
			for mi in s.find_children("*", "MeshInstance3D", true, false):
				for j in mi.mesh.get_surface_count():
					var q: Material = mi.get_surface_override_material(j)
					if q is ShaderMaterial:
						q = q.duplicate()
						mi.set_surface_override_material(j, q)
						mats.append(q)
		for i in 60:
			road.append(global_position + Vector3(0, -8 - i * .5, 0))


func rooted() -> bool:
	return d.has("rooted")


func put(s: String, dur: float) -> void:
	if (rooted() or kind == "wyrm") and s in ["float", "water", "poly", "dance", "shrink"]:
		return
	super(s, dur)


func poly(dur: float) -> void:
	if not rooted():
		super(dur)


func gone() -> bool:
	return dead or not boss and (has("frozen") or has("gold") or has("poly") or has("water") or has("float") or has("redmoon"))


func fwd() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


func _T():
	return G.net.still_t if G.net.client else G.terrain


func _W():
	return G.net.still_w if G.net.client else G.world


# ------------------------------------------------------------ getting hurt
func damage(n: float, el := "", push := Vector3.ZERO, el2 := "", quiet := false) -> float:
	if asleep and not G.net.client and not dead:
		_start("wake", global_position)
	# a raised shield turns most of a blow that comes from the front
	if kind in ["squire", "vesper"] and mv == "" and push != Vector3.ZERO and not has("stag") and not has("shock") and not has("frozen"):
		var q := Vector3(push.x, 0, push.z).normalized()
		if q.dot(fwd()) < -.35:
			n *= .3 if kind == "squire" else .5
			G.fx.burst(mid() + fwd() * rad, "metal", 8, 6, .2, .3)
			if randf() < .5:
				G.fx.text(mid() + Vector3(0, hgt + .5, 0), "Blocked", Color("c8d4f0"), .8)
			Sfx.at("metal", global_position, -4, 1.2)
	return super(n, el, push, el2, quiet)


func take(n: float, el: String, el2: String, push: Vector3, who: int) -> void:
	super(n, el, el2, push, who)
	if dead or not boss:
		return
	if asleep and not G.net.client:   # a visitor's spell wakes it too
		_start("wake", global_position)
		return
	var s := 2 if hp < maxhp * .33 else (1 if hp < maxhp * .66 else 0)
	if s > stage and not asleep:
		stage = s
		_start("rage", global_position)


# ------------------------------------------------------------ choosing
func _ai(dt: float, k: float, fly: float, poly_: bool) -> void:
	if asleep:
		var near = G.net.near_folk(global_position)
		if near.global_position.distance_to(global_position) < 24.0 + rad and not near.dead:
			_start("wake", near.global_position)
		return
	if busy > 0:
		busy -= dt * k
		if dash_t > 0:
			dash_t -= dt
			want = dash_v
		elif tgt != null and is_instance_valid(tgt) and (mt < ml or mv in ["breath", "devour", "stare", "volley", "wheel"]):
			var q: Vector3 = tgt.global_position - global_position
			rotation.y = lerp_angle(rotation.y, atan2(q.x, q.z), minf(1, dt * (2.2 if mt > ml else 7.0)))
		return
	super(dt, k, fly, poly_)
	if rooted():
		if tgt != null and is_instance_valid(tgt):
			var q: Vector3 = tgt.global_position - global_position
			rotation.y = lerp_angle(rotation.y, atan2(q.x, q.z), minf(1, dt * 3))
		want = Vector3.ZERO


func _choose(to: Vector3, dist: float) -> bool:
	if team == 2:
		return false
	var l := []
	var near := dist < 3.0 + rad
	match kind:
		"grub": l = ["club", "club", "hop"]
		"shaman": l = ["hex", "hex", "mend"]
		"troll": l = ["log", "log", "sweep"] if dist < 6 else ["boulder"]
		"snapper": l = ["bite"] if dist < 3.2 else ["spit"]
		"sprite": l = ["nova"] if near and randf() < .6 else ["shards"]
		"snail": l = ["nova"] if near else ["mortar"]
		"bat": l = ["swoop"]
		"weaver": l = ["bite"] if dist < 1.9 else ["pounce", "web"]
		"lurker": l = ["gulp"] if dist < 4.5 else ["tongue"]
		"sentry": l = ["stamp"] if near else ["laser"]
		"squire": l = ["slash", "slash", "lunge"]
		"ram": l = ["charge"]
		"thornmother": l = (["lash", "lash", "devour"] if dist < 13 else ["roots", "spores"]) + ["roots", "petals"] + (["brood"] if stage > 0 else [])
		"hoar": l = (["smash", "smash", "quake", "breath"] if dist < 13 else ["berg", "icicles"]) + ["quake"] + (["vault", "icicles"] if stage > 0 else [])
		"murk": l = (["tongue", "croak", "belch"] if dist < 14 else ["flop", "flop", "tongue"]) + ["flop", "belch"] + (["bubbles", "bubbles"] if stage > 0 else [])
		"vesper": l = (["three", "three", "spin"] if dist < 7 else ["dive", "dive"]) + ["dive"] + (["swords"] if stage > 0 else [])
		"nocturne": l = ["fan", "stars", "blades", "blink"] + (["wheel", "volley"] if stage > 0 else []) + (["eclipse", "eclipse"] if stage > 1 else [])
	if l.is_empty():
		l = _picks(dist, near)
	if l.is_empty():
		return false
	if l.size() > 2 and last_mv in l:
		var other := l.filter(func(q): return q != last_mv)
		if other.size() > 0:
			l = other
	last_mv = l.pick_random()
	_start(last_mv, tgt.global_position)
	return true


## how long a move takes: [wind-up, recovery]
func span(n: String) -> Array:
	return MOVES.get(n, [])


## what it might do now (fiends.gd)
func _picks(_dist: float, _near: bool) -> Array:
	return []


## how it says so
func _cry(v: float, pitch: float) -> void:
	Sfx.at("roar", global_position, v, pitch)


func _start(n: String, p: Vector3) -> void:
	var sd := randi()
	busy = span(n)[0] + span(n)[1]
	cd = ([1.0, .7, .45][stage] if boss else float({"bat": .9, "grub": 1.0, "squire": 1.0, "sentry": 2.6, "snail": 2.2, "ram": 1.8}.get(kind, 1.5))) * randf_range(.8, 1.3) / haste
	G.net.act(self, "move", [n, p, sd])
	move(n, p, sd)


func move(n: String, p: Vector3, sd: int) -> void:
	if span(n).is_empty() or dead:
		return
	mv = n
	mt = 0.0
	ml = span(n)[0]
	mr = span(n)[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	call("_m_" + n, p, rng)
	if boss and G.main.legends.peek.size() > 0 and enemy(G.player):      # somebody is watching how it is done
		G.main.legends.ape_beast(self)


# ------------------------------------------------------------ building blocks
func _hurt_at(p: Vector3, r: float, k := 1.0, el := "", kb := 10.0) -> void:
	_area(p, r, power() * k, el if el != "" else str(d.get("el", "")), kb)


## something heavy comes down: dust, a dent, and trouble for anyone under it
func _thud(p: Vector3, r: float, k := 1.0, el := "earth", dig := .8) -> void:
	G.fx.ring(p, r * 1.4, el, .45)
	G.fx.dust(p, r * .8)
	G.fx.shake(minf(.7, r * .10), p)
	Sfx.at("boom_s", p, 3)
	_T().crater(p, r * .6, dig)
	_W().hurt(p, r * .8, 70, "earth")
	_W().scatter("p_stone0", p, int(3 + r), 6, Vector3.ZERO, .5)
	_hurt_at(p, r, k, el, 11)


## a ring that runs along the ground. Jump over it
func _shock(p: Vector3, rmax: float, spd: float, el: String, k: float) -> void:
	var sec := rmax / spd
	G.fx.ring(p, rmax, el, sec, .5)
	var got := []
	var q := 0.0
	while q < sec:
		await get_tree().process_frame
		q += get_process_delta_time() * G.ts
		if dead:
			return
		if G.net.client:
			continue
		var rr := rmax * q / sec
		for c in [G.player] + G.creatures:
			if c in got or not enemy(c):
				continue
			var to: Vector3 = c.global_position - p
			if absf(Vector2(to.x, to.z).length() - rr) < 1.1 and c.global_position.y - G.terrain.h(c.global_position.x, c.global_position.z) < .7:
				got.append(c)
				G.net.bite(c, power() * k, el, to.normalized() * 8 + Vector3(0, 8, 0), self)


## thrown in an arc; the circle on the ground says where
func _lob(a: Vector3, b_: Vector3, sec: float, el: String, r: float, k: float, model := "", size := .5, dig := 0.0) -> void:
	b_ = G.terrain.surf(b_)
	var n: Node3D
	if model != "":
		n = MeshInstance3D.new()
		n.mesh = G.mesh(model)
		n.scale = Vector3.ONE * size
		G.fx.add_child(n)
	else:
		n = G.fx.mi(G.fx.sphere(), G.fx.orb_mat(G.fx.pal(el), 1.0), a)
		n.scale = Vector3.ONE * size
	n.global_position = a
	G.fx.trail(n, el, size * .9, 16, .3)
	G.fx.decal(b_, r, 4, el, sec + .05, 0, 1.4)
	G.fx.free_later(n, sec + 3.0)
	var hi := 3.0 + a.distance_to(b_) * .28
	var q := 0.0
	while q < sec:
		await get_tree().process_frame
		q += get_process_delta_time() * G.ts
		if not is_instance_valid(n):
			return
		var u := minf(1.0, q / sec)
		n.global_position = a.lerp(b_, u) + Vector3(0, 4.0 * hi * u * (1.0 - u), 0)
		n.rotate(Vector3(.6, .2, .77).normalized(), get_process_delta_time() * 5)
	n.queue_free()
	G.fx.boom(b_ + Vector3(0, .3, 0), r, el)
	if dig > 0:
		_T().crater(b_, r * .6, dig)
		_W().hurt(b_, r * .8, 60, el)
	if el in ["fire", "ice", "poison"]:
		_mag().ground(b_, r * .6, el)
	if not dead:
		_hurt_at(b_, r, k, el, 9)


## a solid ray from a to b
func _ray(a: Vector3, b_: Vector3, w: float, el: String, life: float) -> MeshInstance3D:
	var f := func(_t): return 1.0
	var n: MeshInstance3D = G.fx.mi(G.fx.lathe("ray1", f, 1.0, 14, 4), G.fx.swirl_mat(G.fx.pal(el), {"rep": Vector2(1, 2), "scroll": Vector2(.1, -3.0), "cut": .12, "fade_a": .0, "fade_b": .02, "power": 2.4}), a)
	_span(n, a, b_, w)
	G.fx.free_later(n, life)
	return n


func _span(n: Node3D, a: Vector3, b_: Vector3, w: float) -> void:
	var y := b_ - a
	if y.length() < .05:
		return
	var x := y.normalized().cross(Vector3.UP if absf(y.normalized().y) < .95 else Vector3.RIGHT).normalized()
	n.global_transform = Transform3D(Basis(x * w, y, x.cross(y.normalized()) * w), a)


func _line(a: Vector3, b_: Vector3, w: float, k: float, el: String, kb := 9.0) -> void:
	if G.net.client:
		return
	for c in [G.player] + G.creatures:
		if enemy(c):
			var m: Vector3 = c.mid()
			var u := clampf((m - a).dot(b_ - a) / maxf(.01, (b_ - a).length_squared()), 0, 1)
			if m.distance_to(a + (b_ - a) * u) < w + c.rad:
				G.net.bite(c, power() * k, el, (b_ - a).normalized() * kb + Vector3(0, 4, 0), self)


## where the ray meets a hill
func _until_ground(a: Vector3, dir: Vector3, far: float) -> Vector3:
	for i in int(far / 1.5):
		var q := a + dir * (i * 1.5)
		if G.terrain.h(q.x, q.z) > q.y:
			return q
	return a + dir * far


## straight at them
func _rush(dir: Vector3, spd: float, sec: float) -> void:
	dir.y = 0
	dash_v = dir.normalized() * spd
	dash_t = sec
	if not G.net.client:
		vel = Vector3(dash_v.x, vel.y, dash_v.z)
		rotation.y = atan2(dash_v.x, dash_v.z)


## an arc through the air that comes down at p
func _leap(p: Vector3, up: float) -> float:
	var sec := up * 2.0 / 22.0
	if not G.net.client:
		var to := p - global_position
		vel = Vector3(to.x / sec, up + to.y / sec, to.z / sec)
		air = true
		dash_v = Vector3(vel.x, 0, vel.z)
		dash_t = sec
	return sec


func _orb(from: Vector3, v: Vector3, el: String, k: float, size := .35, r := 1.4) -> void:
	_shot(from, v, el, power() * k, r, size)


func _aimed(from: Vector3, p: Vector3) -> Vector3:
	var q: Vector3 = tgt.mid() if tgt != null and is_instance_valid(tgt) else p + Vector3(0, .9, 0)
	return (q - from).normalized()


# ------------------------------------------------------------ small ones
func _m_club(_p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	var q := global_position + fwd() * (1.0 + rad)
	Sfx.at("slash", q, -6, 1.1)
	G.fx.ring(q, 1.5, "earth", .25)
	_hurt_at(q, 1.35, 1.0, "", 8)


func _m_hop(p: Vector3, _r) -> void:
	await G.wait(ml * .8)
	if gone(): return
	var s := _leap(p, 7.0)
	await G.wait(s)
	if gone(): return
	G.fx.dust(global_position, 1.0)
	Sfx.at("boom_s", global_position, -5, 1.3)
	_hurt_at(global_position, 1.9, 1.2, "", 9)


func _m_rock(p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	_lob(mid() + Vector3(0, .6, 0), p, .8, "earth", 1.6, .9, "rock_1", .3)


func _m_hex(p: Vector3, r) -> void:
	G.fx.burst(mid() + Vector3(0, .8, 0), "arcane", 12, 3, .2, .5)
	await G.wait(ml)
	for i in 3:
		if gone(): return
		var o := mid() + Vector3(0, .7, 0)
		_orb(o, (_aimed(o, p) + Vector3(r.randf_range(-.12, .12), r.randf_range(0, .1), r.randf_range(-.12, .12))).normalized() * 15, "arcane", .7, .24)
		await G.wait(.14)


func _m_mend(p: Vector3, r) -> void:
	await G.wait(ml)
	if gone(): return
	var any := false
	for c in G.creatures:
		if c.team == team and not c.dead and c.hp < c.maxhp and c.global_position.distance_to(global_position) < 13:
			any = true
			G.fx.burst(c.mid(), "nature", 14, 3, .25, .8)
			G.fx.ring(c.global_position, 1.6, "nature", .5)
			if not G.net.client:
				c.hp = minf(c.maxhp, c.hp + c.maxhp * .22)
	if any:
		Sfx.at("light", global_position, -4, .9)
	else:
		ml = .1
		_m_hex(p, r)


func _m_log(_p: Vector3, _r) -> void:
	Sfx.at(d.snd, global_position, -2, .55)
	var q := global_position + fwd() * 3.2 * sc
	G.fx.decal(q, 3.0 * sc, 4, "fire", ml, 0, 1.5)
	await G.wait(ml)
	if gone(): return
	_thud(q, 3.0 * sc, 1.0, "nature", .9)


func _m_sweep(_p: Vector3, _r) -> void:
	Sfx.at(d.snd, global_position, -2, .6)
	G.fx.decal(global_position, 4.2 * sc, 1, "nature", ml, 0, 1.3)
	await G.wait(ml)
	if gone(): return
	Sfx.at("whoosh_big", global_position, 0, .8)
	G.fx.streaks(mid(), "nature", 26, 16, .6, .4)
	_W().hurt(global_position, 3.6 * sc, 60, "earth")
	_hurt_at(global_position, 4.0 * sc, .9, "earth", 17)


func _m_boulder(p: Vector3, _r) -> void:
	G.fx.dust(global_position + fwd() * 1.5, 1.2)
	Sfx.at("rubble", global_position, 0, .8)
	await G.wait(ml)
	if gone(): return
	var lead: Vector3 = tgt.vel * .55 if tgt != null and is_instance_valid(tgt) else Vector3.ZERO
	lead.y = 0
	_lob(mid() + Vector3(0, 2.2 * sc, 0), (tgt.global_position if tgt != null and is_instance_valid(tgt) else p) + lead, 1.05, "earth", 2.8, 1.1, "rock_0", .85, .9)


func _m_bite(_p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	Sfx.at("hit", global_position, -2)
	_hurt_at(global_position + fwd() * (1.0 + rad), 1.6 + rad * .3, 1.1, str(d.get("el", "")), 7)


func _m_spit(p: Vector3, r) -> void:
	await G.wait(ml)
	for i in (5 if elite else 3):
		if gone(): return
		var o := mid() + Vector3(0, 1.0, 0) + fwd() * .6
		_orb(o, (_aimed(o, p) + Vector3(r.randf_range(-.1, .1), r.randf_range(-.02, .08), r.randf_range(-.1, .1))).normalized() * 17, d.el, .7, .26)
		Sfx.at("squish", o, -4, 1.3)
		await G.wait(.12)


func _m_shards(p: Vector3, _r) -> void:
	G.fx.burst(mid(), "ice", 10, 2, .2, .5)
	await G.wait(ml)
	if gone(): return
	var n := 7 if elite else 5
	var o := mid()
	for i in n:
		_orb(o, _aimed(o, p).rotated(Vector3.UP, (i - (n - 1) * .5) * .15) * 18, "ice", .65, .22)


func _m_nova(_p: Vector3, _r) -> void:
	var e: String = d.el
	G.fx.decal(global_position, 4.2, 4, e, ml, 0, 1.4)
	await G.wait(ml)
	if gone(): return
	G.fx.boom(mid(), 3.2, e)
	_mag().ground(global_position, 3.4, e)
	_hurt_at(global_position, 4.2, 1.0, e, 10)


func _m_mortar(p: Vector3, r) -> void:
	G.fx.puffs(mid() + Vector3(0, 1.4, 0), .8, "fire", 8, .8)
	Sfx.at("rubble", global_position, -4, .7)
	await G.wait(ml)
	for i in (5 if elite else 3):
		if gone(): return
		var q: Vector3 = (tgt.global_position if tgt != null and is_instance_valid(tgt) else p) + Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3)) * (0.0 if i == 0 else 1.0)
		var o := global_position + Vector3(0, 1.9 * sc, 0)
		G.fx.burst(o, "fire", 12, 7, .25, .5)
		Sfx.at("fire", o, -3, .8)
		_lob(o, q, 1.35, "fire", 2.1, .8, "", .42, .4)
		await G.wait(.22)


func _m_swoop(p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	var to: Vector3 = (tgt.mid() if tgt != null and is_instance_valid(tgt) else p) - global_position
	_rush(to, 15.0, .5)
	Sfx.at("squeak", global_position, -8, 1.3)
	for i in 5:
		await G.wait(.09)
		if gone(): return
		if tgt != null and is_instance_valid(tgt) and tgt.mid().distance_to(mid()) < 2.0 + rad:
			G.net.bite(tgt, power(), "blood", fwd() * 4, self)
			if not G.net.client:
				hp = minf(maxhp, hp + maxhp * .3)
			return


func _m_pounce(p: Vector3, _r) -> void:
	G.fx.decal(p, 2.0, 4, "nature", ml + .5, 0, 1.3)
	await G.wait(ml)
	if gone(): return
	var s := _leap(p, 8.0)
	await G.wait(s)
	if gone(): return
	G.fx.dust(global_position, 1.3)
	_hurt_at(global_position, 2.3, 1.2, "poison", 7)


func _m_web(p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	var o := mid() + fwd() * .5
	for i in 3:
		_orb(o, _aimed(o, p).rotated(Vector3.UP, (i - 1) * .13) * 21, "nature", .45, .26)


func _m_gulp(p: Vector3, _r) -> void:
	Sfx.at("croak", global_position, 2, .6)
	await G.wait(ml)
	if gone(): return
	_rush(p - global_position, 13.0, .32)
	await G.wait(.22)
	if gone(): return
	Sfx.at("hit", global_position, 0, .8)
	_hurt_at(global_position + fwd() * 1.3, 2.1, 1.3, "blood", 9)


func _m_tongue(p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	var big := kind == "murk"
	var o := global_position + Vector3(0, 2.7 if big else .75, 0) + fwd() * rad
	var to := _aimed(o, p)
	var e := o + to * (24.0 if big else 12.0)
	var f := func(_t): return 1.0
	var n: MeshInstance3D = G.fx.mi(G.fx.lathe("ray1", f, 1.0, 14, 4), G.shader_mat("toon", {"tint": Color("e0507a"), "spec_amt": .6}), o)
	G.fx.free_later(n, 2.0)
	var knob: MeshInstance3D = G.fx.mi(G.fx.sphere(), n.material_override, o)
	knob.scale = Vector3.ONE * (.46 if big else .17)
	G.fx.free_later(knob, .5)
	Sfx.at("squish", o, 2, .7)
	var got = null
	for i in 16:
		var u := sin(PI * (i + 1) / 16.0)
		if not is_instance_valid(n): return
		_span(n, global_position + Vector3(0, 2.7 if big else .75, 0) + fwd() * rad, o.lerp(e, maxf(.02, u)), .32 if big else .11)
		if is_instance_valid(knob):
			knob.global_position = o.lerp(e, maxf(.02, u))
		if got == null and i < 9 and tgt != null and is_instance_valid(tgt) and tgt.mid().distance_to(o.lerp(e, u)) < (1.9 if big else 1.1):
			got = tgt
			G.fx.burst(tgt.mid(), "blood", 12, 5, .25, .4)
			if not G.net.client:
				var q: Vector3 = global_position - tgt.global_position
				G.net.bite(tgt, power() * .7, "", q.normalized() * minf(q.length() * 1.7, 28.0) + Vector3(0, 5, 0), self)
		await G.wait(.025)
	if is_instance_valid(n):
		n.queue_free()


func _m_laser(p: Vector3, _r) -> void:
	Sfx.at("time", global_position, -2, 1.5)
	var n := _ray(mid(), mid() + fwd(), .03, "fire", ml + .2)
	var o := Vector3.ZERO
	var e := Vector3.ZERO
	var q := 0.0
	while q < ml:
		await get_tree().process_frame
		q += get_process_delta_time() * G.ts
		if gone():
			if is_instance_valid(n): n.queue_free()
			return
		o = global_position + Vector3(0, 2.36 * sc, 0) + fwd() * .5 * sc
		if q < ml - .32 or e == Vector3.ZERO:   # holds still for a heartbeat first
			e = _until_ground(o, _aimed(o, p), 44.0)
		if is_instance_valid(n):
			_span(n, o, e, .03 + (.05 if q > ml - .32 else 0.0))
	if is_instance_valid(n):
		n.queue_free()
	var m := _ray(o, e, .42, "light", .34)
	G.fx.tween_mat(m.material_override, "power", 3.4, 0.0, .34)
	Sfx.at("ray", o, 4, 1.2)
	G.fx.boom(e, 2.6, "light", "fire")
	G.fx.shake(.4, e)
	_T().crater(e, 1.8, .9)
	_W().hurt(e, 2.6, 90, "fire")
	_line(o, e, .8, 1.1, "light", 13)
	_hurt_at(e, 2.8, .5, "light", 10)


func _m_stamp(_p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	_thud(global_position + fwd() * 1.6, 2.6 * sc, .8, "earth", .5)


func _m_slash(_p: Vector3, _r) -> void:
	await G.wait(ml)
	if gone(): return
	Sfx.at("slash", global_position, -2, .9)
	Sfx.at("metal", global_position, -9, 1.5)
	G.fx.streaks(mid() + fwd() * 1.3, "metal", 10, 9, .4, .25, fwd())
	_hurt_at(global_position + fwd() * 1.5, 1.9, 1.0, "metal", 9)


func _m_lunge(p: Vector3, _r) -> void:
	G.fx.burst(mid(), "metal", 8, 2, .2, .4)
	await G.wait(ml)
	if gone(): return
	_rush(p - global_position, 17.0, .34)
	Sfx.at("whoosh_big", global_position, -4, 1.3)
	await G.wait(.2)
	if gone(): return
	_line(global_position - fwd() * 2.0, global_position + fwd() * 2.2, .9, 1.2, "metal", 13)


func _m_charge(p: Vector3, _r) -> void:
	Sfx.at("growl", global_position, 0, 1.2)
	G.fx.burst(mid(), "storm", 14, 4, .2, .5)
	await G.wait(ml)
	if gone(): return
	_rush(p - global_position, 16.5, .95)
	Sfx.at("storm", global_position, -4, 1.3)
	var hits := []
	for i in 13:
		await G.wait(.07)
		if gone(): return
		G.fx.bolt(mid() + G.rv(.5), global_position + G.rv(1.6), "storm", .06, .14)
		if G.net.client: continue
		for c in [G.player] + G.creatures:
			if enemy(c) and not c in hits and c.mid().distance_to(mid() + fwd() * .5) < 1.5 + c.rad:
				hits.append(c)
				G.net.bite(c, power() * 1.2, "storm", fwd() * 15 + Vector3(0, 8, 0), self)


# ------------------------------------------------------------ all the big ones
func _m_wake(_p: Vector3, _r) -> void:
	asleep = false
	think = 0
	cd = 1.2
	if G.net.gap(global_position) < 140:
		G.ui.boss(self)
		var nm_: PackedStringArray = str(d.n).split(", ")
		G.ui.banner(nm_[0], nm_[1] if nm_.size() > 1 else "", Color("ff9a7a"))
	_cry(10, {"thornmother": .75, "hoar": .55, "wyrm": .6, "murk": .7, "vesper": 1.2, "nocturne": .9}.get(kind, .8))
	await G.wait(.7)
	if dead: return
	G.fx.shake(.6, global_position)
	G.fx.ring(global_position, 20, str(d.get("el", "earth")), .9, .4)
	_hurt_at(global_position, 9, 0.05, "", 14)


func _m_rage(_p: Vector3, r) -> void:
	var e: String = d.el
	stage = maxi(stage, 2 if hp < maxhp * .33 else 1)
	_cry(10, .7)
	G.fx.decal(global_position, 11, 4, e, ml, 0, 1.6)
	if kind == "nocturne":
		G.fx.mood(Color(.16, .06, .34), .8, 40.0 if stage > 1 else 8.0)
		G.ui.shout(["Detention.", "Class dismissed."][mini(1, stage - 1)], Color("d0b0ff"))
	await G.wait(ml)
	if dead: return
	G.fx.boom(mid(), 9, e)
	G.fx.dome(mid(), 16, G.fx.pal(e)[1], .6)
	_hurt_at(global_position, 11, .7, e, 20)
	if kind == "thornmother":
		_m_petals(global_position, r)


## fist, vine or sword arm: the ground in front stops being ground
func _m_lash(p: Vector3, _r) -> void:
	var to := p - global_position
	to.y = 0
	var dir := to.normalized()
	var q := global_position + dir * minf(to.length(), 10.5)
	G.fx.decal(q, 4.4, 4, "nature", ml, 0, 1.6)
	await G.wait(ml)
	if dead: return
	_thud(q, 4.4, 1.1, "nature", 1.1)
	for i in 5:
		_mag().spike("thorn", G.terrain.surf(q + Vector3(cos(i * 1.256), 0, sin(i * 1.256)) * 2.6), 1.6, 1.6)


func _m_roots(p: Vector3, _r) -> void:
	Sfx.at("treefall", global_position, 2, .7)
	for i in (6 + stage * 2):
		if dead: return
		var q: Vector3 = tgt.global_position if tgt != null and is_instance_valid(tgt) else p
		_spikes(q, 2.6, .75, "nature", "thorn", 1.0)
		await G.wait(.34)


func _spikes(q: Vector3, rr: float, delay: float, el: String, m: String, k: float) -> void:
	q = G.terrain.surf(q)
	G.fx.decal(q, rr, 4, el, delay, 0, 1.6)
	await G.wait(delay)
	if dead: return
	for i in 6:
		_mag().spike(m, G.terrain.surf(q + Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * rr * (.55 if i % 2 else .15)), rr * .55, 1.3, Vector3(sin(i * 1.05) * .35, 0, -cos(i * 1.05) * .35))
	G.fx.burst(q, el, 20, 9, .3, .7)
	G.fx.dust(q, rr * .6)
	Sfx.at("rubble", q, -2, 1.1)
	_hurt_at(q, rr, k, el, 8)


func _m_spores(p: Vector3, r) -> void:
	await G.wait(ml)
	for i in (8 + stage * 3):
		if dead: return
		var a: float = r.randf() * TAU
		var q: Vector3 = (tgt.global_position if tgt != null and is_instance_valid(tgt) else p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 9.0) * (0.0 if i % 4 == 0 else 1.0)
		_lob(mid() + Vector3(0, hgt, 0), q, 1.4, "poison", 2.4, .7, "", .5)
		Sfx.at("squish", mid(), 0, .8)
		await G.wait(.13)


## rings of petals to weave through
func _m_petals(_p: Vector3, r) -> void:
	await G.wait(ml)
	var off: float = r.randf() * TAU
	for w in 3 + stage:
		if dead: return
		var n := 14 + stage * 3
		for i in n:
			var a := off + i * TAU / n + w * .21
			_orb(global_position + Vector3(cos(a) * 2.2, 1.0, sin(a) * 2.2), Vector3(cos(a), 0, sin(a)) * 11.0, "nature" if w % 2 else "blood", .6, .34)
		Sfx.at("whoosh_big", global_position, -2, 1.1)
		await G.wait(.45)


func _m_brood(_p: Vector3, r) -> void:
	await G.wait(ml)
	if dead: return
	Sfx.at("treefall", global_position, 0, 1.2)
	for i in 2 + stage:
		var a: float = r.randf() * TAU
		var q: Vector3 = G.terrain.at(global_position + Vector3(cos(a), 0, sin(a)) * r.randf_range(8, 15))
		G.fx.burst(q, "nature", 24, 6, .3, .9)
		if not G.net.client and G.creatures.size() < 60:
			G.main.spawn("snapper", q, {"life": 40.0}).keep = true


## breathes in. Everything comes along
func _m_devour(_p: Vector3, _r) -> void:
	Sfx.at("void", global_position, 4, .8)
	await G.wait(ml)
	var o := global_position + fwd() * 3.4 + Vector3(0, 1.0, 0)
	G.fx.dome(o, 13, Color(.6, .1, .4), 1.9, 1.0, .5)
	for i in 12:
		if dead: return
		G.fx.streaks(o + fwd() * 9 + G.rv(4), "nature", 5, 14, .5, .4, -fwd())
		if not G.net.client:
			for c in [G.player] + G.creatures:
				if enemy(c) and c.global_position.distance_to(o) < 18:
					G.net.bite(c, .5, "", (o - c.global_position).normalized() * 6.5, self)
		await G.wait(.15)
	if dead: return
	Sfx.at("hit", o, 6, .6)
	G.fx.shake(.4, o)
	_hurt_at(o, 4.2, 1.9, "blood", 24)


func _m_smash(p: Vector3, _r) -> void:
	var to := p - global_position
	to.y = 0
	var q := global_position + to.normalized() * clampf(to.length(), 5.0, 9.5)
	G.fx.decal(q, 5.2, 4, d.el, ml, 0, 1.6)
	Sfx.at("roar", global_position, 0, .5)
	await G.wait(ml)
	if dead: return
	_thud(q, 5.4, 1.2, d.el, 2.2)
	_mag().ground(q, 5, d.el)
	for i in 7:
		_mag().spike("icespike", G.terrain.surf(q + Vector3(cos(i * .9), 0, sin(i * .9)) * 4.4), 1.9, 2.4)
	if stage > 0:
		_shock(q, 22, 13, d.el, .7)


func _m_quake(_p: Vector3, _r) -> void:
	await G.wait(ml)
	for i in 1 + stage:
		if dead: return
		G.fx.shake(.6, global_position)
		Sfx.at("boom_m", global_position, 0, .8)
		G.fx.dust(global_position, 4)
		_shock(global_position, 26, 12, d.el, .8)
		await G.wait(.75)


func _m_icicles(p: Vector3, r) -> void:
	Sfx.at("ice", global_position, 4, .6)
	await G.wait(ml * .6)
	for i in (12 + stage * 6):
		if dead: return
		var a: float = r.randf() * TAU
		var q: Vector3 = (tgt.global_position if tgt != null and is_instance_valid(tgt) else p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(1.0, 11.0) * (0.0 if i % 5 == 0 else 1.0)
		_drop(q, "icespike", 2.0, "ice", 2.0, .8)
		await G.wait(.12)


## out of the sky, point first
func _drop(q: Vector3, m: String, size: float, el: String, rr: float, k: float) -> void:
	q = G.terrain.surf(q)
	G.fx.decal(q, rr, 4, el, .85, 0, 1.5)
	var n := MeshInstance3D.new()
	n.mesh = G.mesh(m)
	n.scale = Vector3.ONE * size
	n.rotation.x = PI
	G.fx.add_child(n)
	n.global_position = q + Vector3(0, 40, 0)
	G.fx.trail(n, el, size * .4, 12, .25)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", q + Vector3(0, size * .9, 0), .82).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	G.fx.free_later(n, 2.0)
	await G.wait(.85)
	if dead: return
	G.fx.burst(q, el, 16, 8, .3, .6)
	G.fx.ring(q, rr * 1.3, el, .35)
	Sfx.at("ice" if el == "ice" else "metal", q, -5)
	_hurt_at(q, rr, k, el, 7)


## a cone of weather
func _m_breath(_p: Vector3, _r) -> void:
	Sfx.at("wind", global_position, 6, .6)
	await G.wait(ml)
	for i in 17:
		if dead: return
		var o := global_position + Vector3(0, hgt * 1.7, 0) + fwd() * rad
		var dir := (fwd() + Vector3(0, -.28, 0)).normalized()
		G.fx.streaks(o, d.el, 9, 26, .8, .6, dir)
		G.fx.puffs(o + dir * 7, 2.4, d.el, 2, .7, Color(.85, .95, 1.0), .3, .05)
		if i % 3 == 0:
			_mag().ground(global_position + fwd() * (5 + i * .7), 3.0, d.el)
			if not G.net.client:
				for c in [G.player] + G.creatures:
					if enemy(c):
						var to: Vector3 = c.global_position - global_position
						to.y = 0
						if to.length() < 18 and to.normalized().dot(fwd()) > .8:
							G.net.bite(c, power() * .35, d.el, fwd() * 6, self)
							if c.has_method("ail"):
								c.ail(d.el)
		await G.wait(.12)


func _m_berg(p: Vector3, _r) -> void:
	Sfx.at("rubble", global_position, 4, .6)
	G.fx.dust(global_position + fwd() * 3, 3)
	await G.wait(ml)
	if dead: return
	var lead: Vector3 = tgt.vel * .8 if tgt != null and is_instance_valid(tgt) else Vector3.ZERO
	lead.y = 0
	var q: Vector3 = (tgt.global_position if tgt != null and is_instance_valid(tgt) else p) + lead
	_lob(global_position + Vector3(0, hgt * 2.1, 0), q, 1.5, d.el, 5.0, 1.3, "icerock", 1.3, 2.0)
	if stage > 0:
		for i in [-1, 1]:
			_lob(global_position + Vector3(0, hgt * 2.1, 0), q + fwd().cross(Vector3.UP) * i * 8.0, 1.8, d.el, 3.4, .9, "icerock", .8, 1.2)


func _m_vault(p: Vector3, _r) -> void:
	G.fx.decal(p, 7, 4, d.el, 2.0, 0, 1.6)
	await G.wait(ml)
	if dead: return
	var s := _leap(p, 15.0)
	G.fx.dust(global_position, 4)
	await G.wait(s)
	if dead: return
	_thud(global_position, 7, 1.3, d.el, 2.4)
	_shock(global_position, 24, 13, d.el, .8)


# ------------------------------------------------------------ Mother Murk
func _m_flop(p: Vector3, _r) -> void:
	G.fx.decal(p, 6, 4, "water", 1.9, 0, 1.6)
	Sfx.at("croak", global_position, 6, .45)
	await G.wait(ml)
	if dead: return
	var s := _leap(p, 13.0)
	await G.wait(s)
	if dead: return
	_thud(global_position, 6.2, 1.2, "water", 1.0)
	G.fx.burst(global_position, "water", 50, 14, .5, 1.0)
	_shock(global_position, 18 + stage * 5, 12, "water", .6)


func _m_belch(p: Vector3, r) -> void:
	await G.wait(ml)
	Sfx.at("croak", global_position, 6, .6)
	for i in 6 + stage * 2:
		if dead: return
		var a: float = r.randf() * TAU
		_lob(global_position + Vector3(0, 3.2, 0) + fwd() * 3, p + Vector3(cos(a), 0, sin(a)) * r.randf_range(0, 7), 1.2, "poison", 3.0, .7, "", .7)
		await G.wait(.1)


func _m_croak(_p: Vector3, r) -> void:
	await G.wait(ml)
	if dead: return
	Sfx.at("croak", global_position, 10, .4)
	G.fx.shake(.5, global_position)
	_shock(global_position, 24, 15, "water", .7)
	for i in 2 + stage:
		var a: float = r.randf() * TAU
		var q: Vector3 = G.terrain.at(global_position + Vector3(cos(a), 0, sin(a)) * r.randf_range(8, 14))
		G.fx.burst(q, "water", 20, 6, .3, .7)
		if not G.net.client and G.creatures.size() < 60:
			G.main.spawn("gloop" if i % 2 == 0 else "lurker", q, {"life": 45.0}).keep = true


func _m_bubbles(p: Vector3, r) -> void:
	await G.wait(ml)
	for i in 16:
		if dead: return
		var o := global_position + Vector3(0, 3.0, 0) + fwd() * 2.6
		_orb(o, (_aimed(o, p) + Vector3(r.randf_range(-.4, .4), r.randf_range(-.05, .3), r.randf_range(-.4, .4))).normalized() * r.randf_range(7, 12), "water" if i % 2 else "poison", .55, .55, 1.8)
		Sfx.at("water", o, -4, r.randf_range(.7, 1.2))
		await G.wait(.08)


# ------------------------------------------------------------ Sir Vesper
func _m_three(p: Vector3, _r) -> void:
	for i in 3 + (1 if stage > 0 else 0):
		await G.wait(ml if i == 0 else .34)
		if dead: return
		var q: Vector3 = tgt.global_position if tgt != null and is_instance_valid(tgt) else p
		_rush(q - global_position, 13.0, .16)
		mt = ml
		Sfx.at("whoosh_big", global_position, -2, 1.2 + i * .1)
		G.fx.streaks(mid() + fwd() * 2.5, "light", 16, 14, .6, .3, fwd())
		_hurt_at(global_position + fwd() * 2.9, 3.3, .8 + i * .12, "metal", 9)
		_W().hurt(global_position + fwd() * 2.9, 2.6, 50, "metal")


func _m_dive(p: Vector3, _r) -> void:
	G.fx.burst(mid(), "light", 24, 4, .3, .6)
	Sfx.at("light", global_position, 2, .7)
	await G.wait(ml)
	if dead: return
	var a := global_position
	var q: Vector3 = tgt.global_position if tgt != null and is_instance_valid(tgt) else p
	_rush(q - global_position, 34.0, .42)
	Sfx.at("whoosh_big", global_position, 3, .9)
	await G.wait(.36)
	if dead: return
	G.fx.streaks(mid(), "light", 30, 18, .8, .4)
	_line(a + Vector3(0, 1.4, 0), global_position + fwd() * 3 + Vector3(0, 1.4, 0), 1.6, 1.3, "light", 15)


func _m_spin(_p: Vector3, _r) -> void:
	G.fx.decal(global_position, 6.2, 4, "light", ml, 0, 1.6)
	await G.wait(ml)
	for i in 4:
		if dead: return
		Sfx.at("whoosh_big", global_position, -2, 1.1 + i * .12)
		G.fx.ring(global_position + Vector3(0, .1, 0), 6.0, "light", .25, .5)
		_hurt_at(global_position, 6.0, .5, "metal", 12)
		await G.wait(.2)


func _m_swords(p: Vector3, r) -> void:
	await G.wait(ml)
	for i in 14 + stage * 5:
		if dead: return
		var a: float = r.randf() * TAU
		var q: Vector3 = (tgt.global_position if tgt != null and is_instance_valid(tgt) else p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(1, 8) * (0.0 if i % 4 == 0 else 1.0)
		_drop(q, "sword", 3.2, "light", 1.8, .75)
		await G.wait(.1)


# ------------------------------------------------------------ the First Headmaster
func _m_fan(p: Vector3, _r) -> void:
	await G.wait(ml)
	for w in 2 + stage:
		if dead: return
		var o := mid() + Vector3(0, .6, 0)
		var n := 5 + w * 2
		var dir := _aimed(o, p)
		for i in n:
			_orb(o, dir.rotated(Vector3.UP, (i - (n - 1) * .5) * .13) * (20 + w * 3), ["shadow", "arcane", "time"][w % 3], .6, .32)
		await G.wait(.3)


func _m_stars(p: Vector3, r) -> void:
	G.fx.mood(Color(.14, .08, .34), .7, 3.0)
	await G.wait(ml)
	for i in 10 + stage * 6:
		if dead: return
		var a: float = r.randf() * TAU
		var q: Vector3 = (tgt.global_position + tgt.vel * .5 if tgt != null and is_instance_valid(tgt) else p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(2, 13) * (0.0 if i % 5 == 0 else 1.0)
		q.y = 0
		_lob(q + Vector3(cos(a) * 14, 46, sin(a) * 14), q, .95, "arcane" if i % 2 else "light", 2.8, .85, "", .8, 1.0)
		await G.wait(.15)


func _m_blades(p: Vector3, _r) -> void:
	await G.wait(ml)
	for i in 6 + stage * 2:
		if dead: return
		var side := 1.0 if i % 2 else -1.0
		var o := mid() + fwd().cross(Vector3.UP) * side * 1.6 + Vector3(0, 1.0 - .8 * (i % 3), 0)
		_orb(o, _aimed(o, p) * 30.0, "metal", .7, .3)
		Sfx.at("metal", o, -7, 1.3)
		await G.wait(.13)


func _m_blink(p: Vector3, r) -> void:
	G.fx.burst(mid(), "shadow", 40, 6, .4, .7)
	G.fx.puffs(mid(), 1.6, "shadow", 8, .6, Color(.12, .06, .25))
	Sfx.at("shadow", global_position, 0, 1.4)
	await G.wait(ml)
	if dead: return
	var a: float = r.randf() * TAU
	if not G.net.client:
		var q: Vector3 = G.terrain.at(p + Vector3(cos(a), 0, sin(a)) * r.randf_range(9, 17))
		global_position = q + Vector3(0, 1.4, 0)
		vel = Vector3.ZERO
		cd = .1
	G.fx.burst(p + Vector3(cos(a), 0, sin(a)) * 12 + Vector3(0, 2, 0), "arcane", 24, 6, .35, .6)


## four long rays, turning. Walk with them
func _m_wheel(_p: Vector3, r) -> void:
	Sfx.at("time", global_position, 6, .8)
	var n := 3 + stage
	var a0: float = r.randf() * TAU
	var way: float = 1.0 if r.randf() < .5 else -1.0
	var ray := []
	for i in n:
		ray.append(_ray(global_position, global_position + Vector3(1, 0, 0), .05, "shadow", ml + 3.6))
	var q := 0.0
	var tick := 0.0
	while q < ml + 3.4:
		await get_tree().process_frame
		var dt := get_process_delta_time() * G.ts
		q += dt
		tick -= dt
		if dead:
			for m in ray:
				if is_instance_valid(m): m.queue_free()
			return
		var hot := q > ml
		var a := a0 + way * maxf(0.0, q - ml) * .85
		var o = G.terrain.surf(global_position) + Vector3(0, 1.0, 0)
		for i in n:
			var dir := Vector3(cos(a + i * TAU / n), 0, sin(a + i * TAU / n))
			var e = o + dir * 32.0
			if is_instance_valid(ray[i]):
				_span(ray[i], o, e, .55 if hot else .06)
			if hot and tick <= 0:
				_line(o, e, .7, .5, "shadow", 7)
		if hot and tick <= 0:
			tick = .28
			G.fx.shake(.08, o)


## he puts out the light and then throws it at you
func _m_eclipse(p: Vector3, _r) -> void:
	G.fx.mood(Color(.04, .0, .12), 1.0, 4.0)
	Sfx.at("void", global_position, 10, .5)
	var o := mid() + Vector3(0, 6.5, 0)
	var n: Node3D = G.fx.mi(G.fx.sphere(), G.fx.orb_mat([Color(.7, .4, 1.0), Color(.12, .02, .3), Color(.0, .0, .02)], 1.0, .2, 1.4), o)
	n.scale = Vector3.ONE * .1
	n.create_tween().tween_property(n, "scale", Vector3.ONE * 4.4, ml).set_trans(Tween.TRANS_BACK)
	G.fx.free_later(n, 7.0)
	await G.wait(ml)
	if dead or not is_instance_valid(n):
		if is_instance_valid(n): n.queue_free()
		return
	var q: Vector3 = tgt.global_position if tgt != null and is_instance_valid(tgt) else p
	n.queue_free()
	_lob(o, q, 1.3, "void", 9.0, 1.9, "", 4.4, 4.0)
	await G.wait(1.35)
	if dead: return
	_shock(q, 30, 16, "void", .8)
	G.fx.shake(1.0, q)


func _m_volley(_p: Vector3, _r) -> void:
	await G.wait(ml)
	for i in 34:
		if dead: return
		for s in 2 + stage:
			var a := i * .37 + s * TAU / (2 + stage)
			_orb(global_position + Vector3(cos(a) * 1.4, .1, sin(a) * 1.4), Vector3(cos(a), 0, sin(a)) * 12.0, "arcane" if s % 2 else "time", .5, .28)
		if i % 4 == 0:
			Sfx.at("arcane", global_position, -8, 1.4)
		await G.wait(.055)


# the wyrm's moves are steered by _wyrm(); these are the warnings
func _m_erupt(p: Vector3, _r) -> void:
	G.fx.decal(p, 6.5, 4, "earth", ml, 0, 1.8)
	for i in 6:
		G.fx.dust(p + G.disc(4), 1.6)
		G.fx.shake(.12 + i * .05, p)
		Sfx.at("rubble", p, -6 + i, .6)
		await G.wait(ml / 6.0)
	if dead: return
	G.fx.boom(p, 5, "earth")
	_thud(p, 6.5, 1.3, "earth", 1.4)


func _m_stare(p: Vector3, r) -> void:
	await G.wait(ml)
	for i in 9 + stage * 4:
		if dead: return
		var o := global_position + fwd() * 2.5
		var q: Vector3 = tgt.global_position if tgt != null and is_instance_valid(tgt) else p
		if i % 3 == 2:
			_lob(o, q + Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3)), 1.0, "earth", 3.0, .9, "rock_0", .7, .7)
		else:
			for s in [-1, 0, 1]:
				_orb(o, _aimed(o, p).rotated(Vector3.UP, s * .12) * 24, "earth" if s else "fire", .55, .34)
		await G.wait(.3)


func _m_skim(_p: Vector3, _r) -> void:
	Sfx.at("roar", global_position, 6, .8)
	await G.wait(ml)
	for i in 10:
		if dead: return
		_hurt_at(global_position, 3.6, .7, "earth", 14)
		G.fx.dust(G.terrain.surf(global_position), 2.4)
		await G.wait(.38)


# ------------------------------------------------------------ under the sand
func _own(dt: float, k: float, stuck_: bool) -> bool:
	if kind == "wyrm":
		_wyrm(dt, k)
	elif kind == "shark" and not has("float") and not has("water"):
		_shark(dt, k, stuck_)
	else:
		return false
	return true


func _shark(dt: float, k: float, stuck_: bool) -> void:
	think -= dt
	if think <= 0:
		think = .5
		_find()
	if tgt != null and (not is_instance_valid(tgt) or tgt.dead):
		tgt = null
	cd -= dt * k
	bit -= dt
	var p := global_position
	var g: float = G.terrain.h(p.x, p.z)
	if air:
		vel.y -= 20 * dt
		p += vel * dt
		if tgt != null and bit <= 0 and tgt.mid().distance_to(mid() + fwd() * .8) < 1.5 + tgt.rad:
			bit = 1.5
			atk = 1.0
			Sfx.at("hit", p, 0)
			G.net.act(self, "bit")
			G.net.bite(tgt, power(), "", fwd() * 8 + Vector3(0, 5, 0), self)
		if vel.y < 0 and p.y < g - .3:
			air = false
			G.fx.dust(Vector3(p.x, g, p.z), 1.6)
			Sfx.at("splash", p, -6, .5)
	else:
		var goal := home + Vector3(cos(t * .4 + phase), 0, sin(t * .4 + phase)) * 9.0
		var sp: float = d.sp * .45
		if team in [1, 3]:
			goal = G.net.lead(self).global_position + Vector3(cos(t * .8 + phase), 0, sin(t * .8 + phase)) * 5.0
			sp = d.sp
		if tgt != null:
			sp = d.sp
			goal = tgt.global_position + Vector3(cos(t * .9 + phase), 0, sin(t * .9 + phase)) * 6.5
			var to: Vector3 = tgt.global_position - p
			to.y = 0
			if cd <= 0 and to.length() < 10.0 and not stuck_:
				cd = randf_range(2.0, 3.4)
				rotation.y = atan2(to.x, to.z)
				vel = to.normalized() * maxf(7.0, to.length() * 1.25) + Vector3(0, 8.2, 0)
				air = true
				G.fx.dust(Vector3(p.x, g, p.z), 1.8)
				Sfx.at("whoosh_big", p, -6, 1.2)
		if not air:
			var v := goal - p
			v.y = 0
			v = v.limit_length(1.0) * sp * k * (0.0 if stuck_ else 1.0)
			vel = vel.lerp(v, minf(1, dt * 3))
			vel.y = 0
			var q := p + vel * dt
			if G.terrain.h(q.x, q.z) < .4 or not G.terrain.biome_at(q.x, q.z) in ["desert", "canyon"] and team == 0:
				vel = Vector3.ZERO
				tgt = null
				phase += dt * 2
				q = p + (home - p).normalized() * dt * 3
			p = q
			p.y = lerpf(p.y, G.terrain.h(p.x, p.z) - .72 * sc, minf(1, dt * 8))
	global_position = p
	if Vector2(vel.x, vel.z).length() > .3:
		rotation.y = lerp_angle(rotation.y, atan2(vel.x, vel.z), minf(1, dt * 6))
	rotation.x = lerp_angle(rotation.x, -atan2(vel.y, maxf(1.0, Vector2(vel.x, vel.z).length())) if air else 0.0, minf(1, dt * 10))
	_anim(dt, vel.length())
	_looks(dt)


func _wyrm(dt: float, k: float) -> void:
	think -= dt
	if think <= 0:
		think = .5
		_find()
	if tgt != null and (not is_instance_valid(tgt) or tgt.dead):
		tgt = null
	if busy > 0:
		busy -= dt * k
	cd -= dt * k
	var p := global_position
	var g: float = G.terrain.h(p.x, p.z)
	var at: Vector3 = tgt.global_position if tgt != null else home
	wt += dt
	match wst:
		"under":
			var goal := at + Vector3(cos(t * .5), 0, sin(t * .5)) * 15.0
			var v := goal - p
			v.y = 0
			vel = vel.lerp(v.limit_length(1.0) * d.sp, minf(1, dt * 2))
			vel.y = (g - 7.5 - p.y) * 2.5
			if asleep:
				vel = Vector3(0, vel.y, 0)
				if tgt != null and tgt.global_position.distance_to(Vector3(p.x, tgt.global_position.y, p.z)) < 28:
					_start("wake", at)
					cd = 1.6
			elif tgt != null and cd <= 0 and busy <= 0 and home.distance_to(at) < 120:
				var l := ["erupt", "erupt", "stare"] + (["skim"] if stage > 0 else ["stare"])
				last_mv = l.filter(func(q): return q != last_mv or q == "erupt").pick_random()
				wt = 0
				wst = last_mv
				home = home if last_mv != "erupt" else home
				_start(last_mv, G.terrain.surf(at))
				spun = 0
				set_meta("p", G.terrain.surf(at))
		"erupt":
			var q: Vector3 = get_meta("p")
			if wt < ml:   # gather right underneath
				vel = (q + Vector3(0, -8, 0) - p) * 4.0
				vel = vel.limit_length(40)
			elif spun == 0:
				spun = 1
				p = q + Vector3(0, -3, 0)
				var to := at - q
				to.y = 0
				vel = (to.limit_length(9.0) if to.length() > 1 else fwd() * 6) + Vector3(0, 23, 0)
			else:
				vel.y -= 19 * dt
				if vel.y < 0 and p.y < g + 1.0 and spun == 1:
					spun = 2
					_start_fx(G.terrain.surf(p))
				if vel.y < 0 and p.y < g - 7:
					_sink()
		"stare":
			var q: Vector3 = get_meta("p") + Vector3(cos(t * .1), 0, sin(t * .1)) * 11.0
			var top = G.terrain.surf(q) + Vector3(sin(t * 1.3) * .8, 7.5 + sin(t * 2.0) * .5, cos(t * 1.1) * .8)
			if wt < .25:
				vel = (q + Vector3(0, -9, 0) - p) * 6.0
			elif wt < ml + 3.2:
				vel = vel.lerp((top - p) * 3.0, minf(1, dt * 5))
			else:
				vel = Vector3(0, -13, 0)
				if p.y < g - 7:
					_sink()
		"skim":
			var a := wt * 1.15
			var q := at + Vector3(cos(a), 0, sin(a)) * lerpf(17.0, 6.0, clampf(wt / 4.6, 0, 1))
			q.y = G.terrain.h(q.x, q.z) + (.7 if wt > ml else -5.0) + sin(wt * 5) * .8
			vel = vel.lerp((q - p) * 3.4, minf(1, dt * 6)).limit_length(26)
			if wt > 4.8:
				_sink()
	p += vel * dt
	global_position = p
	if wst == "stare" and wt > .5 and tgt != null:
		var to: Vector3 = at - p
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1, dt * 5))
		rotation.x = lerp_angle(rotation.x, clampf(-to.normalized().y, -.2, .9), minf(1, dt * 4))
	elif vel.length() > 1:
		var f := vel.normalized()
		rotation.y = atan2(f.x, f.z) if Vector2(f.x, f.z).length() > .05 else rotation.y
		rotation.x = lerp_angle(rotation.x, -asin(clampf(f.y, -1, 1)), minf(1, dt * 12))
	_anim(dt, vel.length())
	_looks(dt)


func _start_fx(p: Vector3) -> void:
	G.net.act(self, "land", [p])
	land(p)


func land(p: Vector3) -> void:
	_thud(p, 6.0, 1.1, "earth", 1.2)
	G.fx.burst(p, "earth", 40, 12, .5, 1.0)


func _sink() -> void:
	wst = "under"
	wt = 0
	busy = 0
	mv = ""
	cd = [2.4, 1.7, 1.1][stage] * randf_range(.8, 1.2)


## every frame, on both computers: bodies that trail behind, fins that kick up sand
func _looks(dt: float) -> void:
	super(dt)
	if kind == "wyrm":
		var g: float = G.terrain.h(global_position.x, global_position.z)
		ghost = global_position.y < g - 4.5
		if road[0].distance_to(global_position) > 30:
			for i in road.size():
				road[i] = global_position + Vector3(0, -i * .5, 0)
		while road[0].distance_to(global_position) > .5:
			road.push_front(road[0] + (global_position - road[0]).normalized() * .5)
		road.resize(mini(road.size(), 70))
		var gap := 1.45 * sc / .5
		var last := global_position
		for i in segs.size():
			var u := (i + .9) * gap * lerpf(1.0, .72, i / 12.0)
			var a := mini(int(u), road.size() - 2)
			var q: Vector3 = road[a].lerp(road[a + 1], u - int(u)) if a >= 0 else last
			var dir := (last - q)
			if dir.length() > .05:
				dir = dir.normalized()
				var s: Vector3 = Vector3.ONE * sc * lerpf(1.0, .55, i / 12.0)
				segs[i].global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP if absf(dir.y) < .97 else Vector3.RIGHT).scaled_local(s), q)
			last = q
			segs[i].visible = q.y > G.terrain.h(q.x, q.z) - 4.0
		mdl.visible = not ghost
	elif kind != "shark":
		return
	dust_t -= dt
	if dust_t < 0 and vel.length() > 2:
		dust_t = .11 if kind == "shark" else .16
		var g = G.terrain.surf(global_position)
		if global_position.distance_to(G.player.global_position) < 90 and global_position.y < g.y + 1:
			G.fx.puffs(g + Vector3(0, .1, 0), .7 if kind == "shark" else 2.4, "earth", 1 if kind == "shark" else 3, .7, Color("e0b878"), .5, .03)


func _wild_ai(dt: float, sp: float) -> void:
	if d.wild != "giant":
		super(dt, sp)
		return
	var a := floorf((t + phase) / 22.0) * 2.4 + phase   # it has somewhere to be, eventually
	if fmod(t + phase, 22.0) > 5.0:
		want = Vector3(cos(a), 0, sin(a)) * sp
		var q := global_position + want * 6.0
		if G.terrain.h(q.x, q.z) < .6 or absf(G.terrain.h(q.x, q.z) - global_position.y) > 4.0:
			phase += dt * 1.5
			want = Vector3.ZERO


# ------------------------------------------------------------ poses
func _act_pose(dt: float) -> void:
	if mv == "":
		return
	mt += dt
	if mt < ml:
		var u := smoothstep(0.0, 1.0, mt / ml)
		ws = u * 1.06 - sin(u * PI) * .08
		ats = 0.0
	else:
		var u := clampf((mt - ml) / maxf(.1, mr), 0, 1)
		ws = maxf(0.0, 1.0 - (mt - ml) * 11.0)
		ats = (minf(1.0, (mt - ml) * 14.0)) * (1.0 - smoothstep(.45, 1.0, u))
		if u >= 1.0:
			mv = ""


func _pose(p: float, go: float, w: float, sp: float) -> void:
	var a := ats
	var wob := sin(t * 1.7 + phase)
	match kind:
		"grub", "shaman":
			b("legL", sin(p) * .9 * go); b("legR", -sin(p) * .9 * go); b("shinL", maxf(0, -sin(p)) * .9 * go); b("shinR", maxf(0, sin(p)) * .9 * go)
			b("hips", go * .12, 0, sin(p) * .08 * go); b("chest", go * .16 - w * .40 + a * .55, sin(p) * .16 * go + w * .5 - a * .6, 0)
			b("armR", sin(p) * .5 * go - w * 2.9 + a * .7, 0, -.15 - w * .3); b("foreR", -.45 - w * .7 + a * .4)
			b("armL", -sin(p) * .6 * go + w * .4 - a * .3 - (2.2 * w if mv in ["hex", "mend"] else 0.0), 0, .25 + w * .4); b("foreL", -.5)
			b("head", -go * .10 + sin(t * 2.2 + phase) * .05 - w * .15 + a * .2, sin(t * .8 + phase) * .35 * (1 - minf(go, 1)), sin(p) * .06 * go)
			mdl.position.y = absf(sin(p)) * .09 * go * sc
		"troll", "hoar":
			var s := sin(p * .55)
			b("legL", s * .55 * go); b("legR", -s * .55 * go); b("shinL", maxf(0, -s) * .65 * go); b("shinR", maxf(0, s) * .65 * go)
			var two := mv in ["quake", "berg", "boulder", "vault", "rage", "wake"]
			var br := mv == "breath"
			b("armR", -s * .4 * go - w * (2.7 if not br else .4) + a * .75, 0, -.12 - (a * .9 if mv == "sweep" else 0.0)); b("foreR", -.25 - w * .5 + a * .15)
			b("armL", s * .4 * go - (w * 2.7 - a * .75 if two else w * .3 - a * .2), 0, .12 + wob * .02); b("foreL", -.25 - (w * .5 if two else 0.0))
			var tw := (w * .7 - a * 1.1) if mv == "sweep" else (w * .28 - a * .30 if not two else 0.0)
			b("hips", 0, tw * .4, s * .05 * go); b("chest", .06 + go * .08 - w * .30 + a * .62 + wob * .015 - (.3 * a if br else 0.0), s * .10 * go + tw, 0)
			b("head", -go * .06 + w * .1 - a * .35, sin(t * .6 + phase) * .22 * (1 - w), 0); b("jaw", .05 + (w * .4 if mv in ["rage", "wake", "breath"] else 0.0) + (a * .6 if br or mv in ["rage", "wake"] else 0.0))
			mdl.position.y = -absf(s) * .06 * go * sc
			if go > .3 and absf(s) > .985 and randf() < .3:
				G.fx.shake(.04 if kind == "troll" else .16, global_position)
				Sfx.at("step", global_position, 3 if kind == "troll" else 9, .45 if kind == "troll" else .3)
			if asleep:
				b("chest", .75); b("head", .5); b("armL", -.5, 0, .1); b("armR", -.5, 0, -.1)
		"snapper":
			hid = move_toward(hid, 0.0 if tgt != null or team != 0 or G.net.client and G.net.gap(global_position) < 22 else 1.0, get_process_delta_time() * 2.2)
			mdl.position.y = -1.9 * sc * smoothstep(0, 1, hid)
			b("stem1", sin(t * 1.4 + phase) * .10 - w * .5 + a * .55, 0, cos(t * 1.1 + phase) * .12); b("stem2", .12 + sin(t * 1.4 + phase - .7) * .14 - w * .5 + a * .8, 0, cos(t * 1.1 - .7) * .12)
			b("head", -.1 + w * .55 - a * .5, sin(t * .9) * .2, 0); b("jaw", .12 + absf(sin(t * 2.0 + phase)) * .08 + w * .75 - a * .3)
			for i in 4:
				b("leaf%d" % i, sin(t * 1.6 + i * 1.6) * .10 - w * .2, 0, cos(t * 1.6 + i * 1.6) * .10)
		"shark":
			b("tail1", 0, sin(_wag(7 + sp * .6)) * .32, 0); b("tail2", 0, sin(wag_p - 1.0) * .45, 0); b("body", 0, sin(wag_p + 1.2) * .10, 0)
			b("jaw", .15 + (.75 if air else 0.0) - a * .7); b("head", -.35 if air else 0.0); b("finL", 0, 0, -.2 + wob * .1); b("finR", 0, 0, .2 - wob * .1)
		"sprite":
			spun += get_process_delta_time() * (1.6 + w * 9.0 + a * 6.0)
			b("ring", 0, spun, 0)
			for i in 6:
				b("sh%d" % i, sin(t * 2 + i) * .4, 0, cos(t * 2 + i) * .4)
			b("core", go * .30 - w * .35 + a * .5, 0, wob * .12)
			mdl.position.y = sin(t * 2.3 + phase) * .09
		"snail":
			b("body", 0, sin(t * .9) * .05, 0); b("head", -.08 - w * .3 + a * .3 + sin(t * 1.2) * .06, sin(t * .7 + phase) * .3, 0)
			b("stalkL", sin(t * 1.9) * .16, 0, .1 + sin(t * 1.3) * .12); b("stalkR", sin(t * 1.7 + 1) * .16, 0, -.1 - sin(t * 1.5) * .12); b("shell", -w * .18 + a * .25, 0, wob * .03 + sin(p) * .05 * go)
			mdl.scale = Vector3(sc, sc * (1.0 + sin(p * 1.2) * .05 * go), sc * (1.0 - sin(p * 1.2) * .06 * go))
		"bat":
			var fl := sin(t * 19 + phase)
			b("wingL", 0, .2 * fl, .85 * fl + .1); b("wingR", 0, -.2 * fl, -.85 * fl - .1); b("tipL", 0, 0, .7 * sin(t * 19 + phase - .9)); b("tipR", 0, 0, -.7 * sin(t * 19 + phase - .9))
			b("body", .25 + go * .35 - w * .5 + a * .6)
			mdl.position.y = -fl * .07 + sin(t * 2.7 + phase) * .2
		"weaver":
			for i in 4:
				var s := sin(p * 1.8 + i * 1.7)
				var c := maxf(0, cos(p * 1.8 + i * 1.7))
				var up := w * (1.0 if i == 0 else .15)
				b("leg%dL" % i, 0, s * .32 * go, -c * .30 * go - up * .9); b("leg%dR" % i, 0, -sin(p * 1.8 + i * 1.7 + PI) * -.32 * go, maxf(0, cos(p * 1.8 + i * 1.7 + PI)) * .30 * go + up * .9)
			b("body", -w * .35 + a * .35 + (-.3 if air else 0.0)); b("abd", sin(t * 1.5) * .06 - w * .25 + a * .2, wob * .05, 0)
			mdl.position.y = sin(t * 2.0 + phase) * .03
		"lurker":
			var low := 1.0 if tgt == null and team == 0 else 0.0
			hid = lerpf(hid, low, .05)
			mdl.position.y = -.55 * hid * sc
			b("head", -.06 - sin(t * 1.3) * .03 - w * .75 + a * .1); b("lure", sin(t * 1.4) * .14 + w * .3, sin(t * .9) * .25, 0); b("lure2", sin(t * 1.4 - .8) * .25, 0, cos(t * 1.2) * .2)
			b("armL", 0, sin(p) * .45 * go, 0); b("legR", 0, -sin(p) * .45 * go, 0); b("armR", 0, sin(p) * .45 * go, 0); b("legL", 0, -sin(p) * .45 * go, 0); b("body", -w * .12, sin(p) * .10 * go, 0); b("tail", 0, sin(p - 1) * .4 * go + wob * .2, 0)
		"sentry":
			spun += get_process_delta_time() * (.5 + w * 12.0)
			b("ring", spun * .6, spun, 0); b("eye", sin(t * .8) * .08 * (1 - w), sin(t * .5 + phase) * .6 * (1 - minf(1, go + w)), 0)
			for i in 3:
				var s := sin(p * .9 + i * TAU / 3)
				var c := maxf(0, cos(p * .9 + i * TAU / 3))
				var an := deg_to_rad(90 + i * 120)   # lift each leg outward from the middle
				b("leg%d" % i, -sin(an) * -(c * .35 * go) + s * .16 * go, 0, cos(an) * c * .35 * go); b("shin%d" % i, s * .10 * go)
			b("body", a * -.12, 0, sin(p * .9) * .04 * go)
			mdl.position.y = sin(t * 1.3) * .04 - w * .10
			if go > .3 and absf(sin(p * .9)) > .98 and randf() < .25:
				Sfx.at("step", global_position, -4, .7)
		"squire", "vesper":
			var q := p * (.9 if kind == "squire" else .62)
			var s := sin(q)
			b("legL", s * .7 * go); b("legR", -s * .7 * go); b("shinL", maxf(0, -cos(q)) * .9 * go + .08); b("shinR", maxf(0, cos(q)) * .9 * go + .08)
			b("hips", go * .06 + a * .12, w * .3 - a * .35, 0)
			var spin := mv == "spin" and a > 0
			b("chest", go * .10 - w * .18 + a * .42, s * .12 * go + w * .75 - a * .95, 0)
			b("armR", -s * .35 * go - .35 - w * 2.3 + a * .55, 0, -.2 - w * .5 + a * .5); b("foreR", -.45 - w * .8 + a * .35)
			b("armL", -.75 + w * .5 - a * .2, .35 - w * .6, .18); b("foreL", -.75 + w * .3)
			b("head", -go * .06 + w * .08, -w * .4 + a * .3 + sin(t * .7) * .12 * (1 - minf(1, go)), 0); b("cape1", go * .35 + sin(t * 3 + phase) * .05 + a * .4); b("cape2", go * .3 + sin(t * 3 - .8) * .09 + a * .3)
			mdl.position.y = absf(s) * .04 * go * sc
			if spin:
				mdl.rotation.y += get_process_delta_time() * 26.0
			else:
				mdl.rotation.y = lerp_angle(mdl.rotation.y, 0.0, .25)
			if asleep:   # still kneeling
				mdl.position.y = -.42 * sc
				b("legL", -1.5); b("shinL", 1.5); b("legR", .1); b("shinR", 1.5); b("chest", .45, 0, 0); b("head", .6); b("armR", -.9, 0, .1); b("foreR", -.2); b("armL", -.5, 0, .3)
		"ram": _quad(p, go, w, sp)
		"sheep": _quad(p, go, w, sp)
		"camel", "packcamel": _quad(p * .7, go, w, sp)
		"heron":
			var fl := sin(t * 7 + phase)
			if perch > .3:
				b("wingL", 0, 0, fl * .75 + .1); b("wingR", 0, 0, -fl * .75 - .1); b("tipL", 0, 0, sin(t * 7 + phase - .9) * .6); b("tipR", 0, 0, -sin(t * 7 + phase - .9) * .6)
				b("neck", .5); b("head", -.4); b("legL", 1.35); b("legR", 1.35); b("body", .05)
				mdl.position.y = -fl * .15
			else:
				b("wingL", 0, 1.35, -1.15); b("wingR", 0, -1.35, 1.15); b("tipL", 0, .5, 0); b("tipR", 0, -.5, 0)
				var dip := smoothstep(.0, .3, fmod(t * .22 + phase, 1.0)) * (1.0 - smoothstep(.45, .6, fmod(t * .22 + phase, 1.0)))
				b("neck", dip * 1.5, sin(t * .6 + phase) * .5 * (1 - dip), 0); b("head", dip * .4); b("body", dip * .35); b("legL", sin(p) * .6 * go - dip * .35); b("legR", -sin(p) * .6 * go - dip * .35)
		"penguin":
			var slide := clampf((sp - 3.0) / 2.0, 0, 1)
			mdl.rotation.x = lerpf(mdl.rotation.x, 1.35 * slide, .15)
			mdl.position.y = .22 * slide * sc
			b("body", 0, 0, sin(p * 1.3) * .22 * go * (1 - slide)); b("head", -1.1 * slide + sin(t * 1.1 + phase) * .1, sin(floorf(t * .7 + phase) * 2.1) * .5 * (1 - slide), 0)
			b("wingL", 0, 0, .25 + (absf(sin(t * 9)) * .7 if fmod(t + phase, 6.0) > 4.8 else 0.0) + slide * .7); b("wingR", 0, 0, -.25 - (absf(sin(t * 9)) * .7 if fmod(t + phase, 6.0) > 4.8 else 0.0) - slide * .7)
			b("legL", sin(p * 1.3) * .6 * go * (1 - slide)); b("legR", -sin(p * 1.3) * .6 * go * (1 - slide))
		"butterfly":
			var fl := absf(sin(t * 8 + phase))
			b("wingL", 0, 0, -.1 + fl * 1.25); b("wingR", 0, 0, .1 - fl * 1.25)
			mdl.position.y = sin(t * 3 + phase) * .18
		"tortoise":
			var s := sin(p * .34)
			b("legFL", s * .38 * go * 2.0, 0, 0); b("legBR", s * .32 * go * 2.0); b("legFR", -s * .38 * go * 2.0); b("legBL", -s * .32 * go * 2.0)
			b("body", 0, 0, s * .035 * minf(1, go * 2)); b("neck", .05 + sin(t * .5 + phase) * .12, sin(t * .33 + phase) * .28, 0); b("head", sin(t * .5) * .1, sin(t * .33) * .15, 0); b("tail", 0, sin(t * .8) * .3, 0)
		"thornmother":
			var sl := 1.0 if asleep else 0.0
			b("stem1", sin(t * .9) * .06 - w * .22 + a * .32 + sl * .5, 0, cos(t * .7) * .07); b("stem2", .08 + sin(t * .9 - .8) * .09 - w * .25 + a * .38 + sl * .6, 0, cos(t * .7 - .8) * .08)
			b("head", -.10 + w * .35 - a * .30 + sl * .7, sin(t * .5) * .22 * (1 - w), sin(t * .8) * .06); b("jaw", .06 + absf(sin(t * 1.3)) * .08 + w * .55 + (a * .5 if mv in ["devour", "rage", "wake", "spores"] else -a * .1))
			for i in 8:
				var an := i * TAU / 8
				var op := .10 * sin(t * 1.2 + i) + w * .30 - a * .45 + sl * 1.25
				b("pet%d" % i, -sin(an) * -op, cos(an) * op, 0)
			var lft := mv == "lash" and int(phase * 100) % 2 == 0
			for q in [["L", 1.0, 0.0], ["R", -1.0, 1.4]]:
				var up: float = w * (1.5 if mv in ["lash", "wake", "rage", "roots", "brood"] and (mv != "lash" or (q[0] == "L") == lft or stage > 0) else .4)
				b("arm" + q[0], sin(t * .8 + q[2]) * .10 - up + a * .7, 0, q[1] * (.10 * sin(t * 1.0 + q[2]) + up * .3)); b("fore" + q[0], sin(t * .8 + q[2] - .9) * .16 - up * .5 + a * .6, 0, 0); b("hand" + q[0], sin(t * 1.4 + q[2]) * .2 + a * .5, 0, 0)
		"wyrm":
			var op := .18 + sin(t * 3.0) * .06 + w * .5 + (.35 * absf(sin(t * 7)) if mv == "stare" else 0.0) + (.55 if wst == "erupt" and vel.y > 0 else 0.0)
			for i in 4:
				var an := deg_to_rad(45 + i * 90)
				b("man%d" % i, -sin(an) * op, cos(an) * op, 0)
		"murk":
			var hopk := clampf(vel.y * .05, -.5, .5) if air else 0.0
			b("body", -hopk + sin(t * 1.1) * .02 - w * .10 + a * .06); b("head", -.03 - absf(sin(t * .55)) * .04 - w * .10 - (a * .45 if mv in ["tongue", "belch", "bubbles", "croak", "rage", "wake"] else 0.0)); b("jaw", .02 + (a * .22 if mv in ["tongue", "belch", "bubbles", "croak", "rage", "wake"] else 0.0))
			b("sac", 0, 0, 0)
			if bi.has("sac"):
				sk.set_bone_pose_scale(bi["sac"], Vector3.ONE * (1.0 + absf(sin(t * 2.6)) * .18 + w * .9 - a * .2))
			b("armL", hopk * 1.4 + sin(p * .5) * .3 * go, 0, 0); b("armR", hopk * 1.4 - sin(p * .5) * .3 * go, 0, 0); b("foreL", -hopk); b("foreR", -hopk); b("legL", hopk * 2.2); b("legR", hopk * 2.2)
			var bl := smoothstep(.93, 1.0, sin(t * .9))
			for n in ["eyeL", "eyeR"]:
				if bi.has(n):
					sk.set_bone_pose_scale(bi[n], Vector3(1, 1.0 - .75 * maxf(bl, 1.0 if asleep else 0.0), 1))
		"nocturne":
			b("halo", 0, 0, t * (.35 + w * 3.0 + a * 1.5)); b("hips", go * .22 - w * .12, 0, wob * .04); b("robe1", go * .30 + sin(t * 1.6) * .06); b("robe2", go * .35 + sin(t * 1.6 - .9) * .12, 0, sin(t * 1.2) * .06)
			b("chest", -w * .28 + a * .22 + sin(t * 1.3) * .03, wob * .06, 0); b("head", .05 + w * .1 - a * .1, sin(t * .6) * .16, sin(t * .45) * .10)
			for q in [["arm", "fore", 0.0], ["brm", "gore", 1.3]]:
				for s in [["L", 1.0], ["R", -1.0]]:
					var o: float = q[2]
					b(q[0] + s[0], -.35 + sin(t * 1.2 + o + s[1]) * .16 - w * (1.7 - o * .5) + a * .5, 0, s[1] * (.12 + w * .55 - a * .15 + sin(t * .9 + o) * .08)); b(q[1] + s[0], -.45 + sin(t * 1.5 + o + s[1]) * .2 - w * .5 + a * .7)
			mdl.position.y = sin(t * 1.4) * .16
			if asleep:
				b("head", .55); b("armL", -.2, 0, -.2); b("armR", -.2, 0, .2)
