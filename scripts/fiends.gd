extends "res://scripts/beast.gd"
## The ones who come out of the gates when the colosseum runs its waves. Same rules as every other big one:
## a move is chosen by whoever runs the world and played from the same seed everywhere.

const TURNS := {
	"peck": [.55, 1.00], "scratch": [.55, .90], "crow": [1.05, 2.00], "eggs": [.65, 1.30], "flutter": [.70, 1.40], "sunrise": [1.00, 2.60],
	"ladle": [.75, .75], "splash": [.60, 1.00], "pour": [.90, 1.30], "lidthrow": [.65, 2.10], "boilover": [1.10, 1.80],
	"dustfall": [.55, 1.50], "gust": [.65, 1.30], "flare": [1.00, 3.20], "swoops": [.60, 2.60], "snuff": [2.60, .90], "guests": [.70, .80],
	"cards": [.50, 1.20], "tangle": [.55, 1.70], "webbing": [.70, 2.10], "pirouette": [.60, 2.30], "troupe": [.90, .80],
	"snip": [.60, .95], "broadside": [.85, 1.40], "scuttle": [.65, 2.00], "tide": [.95, 1.60], "whirl": [.90, 2.30],
	"swing": [.60, 1.10], "hands": [1.10, 3.80], "chime": [.80, 2.90], "hourglass": [.60, 1.80], "cuckoos": [.60, 1.70], "windback": [2.20, .70],
}
var lid_off := 0.0
var hp0 := 0.0           # when it began to wind itself back
var lines := []          # what she hangs from
var way := 1.0
var turned := 0.0        # facing sideways


func setup(k: String, scale_ := 1.0, tint := Color(1, 1, 1, 0), lvl := 1) -> void:
	super(k, scale_, tint, lvl)
	pop = 1.0
	if k == "puppet":
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, .94, .80, .55)
		var cm := CylinderMesh.new()
		cm.top_radius = .016; cm.bottom_radius = .016; cm.height = 1.0; cm.radial_segments = 5; cm.rings = 0
		for n in ["head", "handL", "handR", "shinL", "shinR"]:
			var s := MeshInstance3D.new()
			s.mesh = cm
			s.material_override = m
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.top_level = true
			add_child(s)
			lines.append([n, s])


func span(n: String) -> Array:
	return TURNS[n] if TURNS.has(n) else super(n)


func _cry(v: float, pitch: float) -> void:
	match kind:
		"rooster": Sfx.at("crow_big", global_position, v, pitch + .25)
		"kettle": Sfx.at("boil", global_position, v, .8); Sfx.at("roar", global_position, v - 4, .55)
		"mothqueen": Sfx.at("flutter", global_position, v, .7); Sfx.at("choir", global_position, v - 6, 1.3)
		"puppet": Sfx.at("rattle", global_position, v, .8); Sfx.at("voice", global_position, v - 3, .6)
		"captain": Sfx.at("horn", global_position, v, .6)
		"clock": Sfx.at("toll", global_position, v, .8)
		_: super(v, pitch)


func _picks(dist: float, near: bool) -> Array:
	match kind:
		"rooster": return (["peck", "peck", "crow"] if dist < 8 else ["eggs", "flutter", "scratch"]) + ["scratch", "crow"] + (["sunrise", "flutter"] if stage > 0 else [])
		"kettle": return (["ladle", "ladle", "devour"] if dist < 9 else ["splash", "pour", "lidthrow"]) + ["splash", "lidthrow"] + (["boilover"] if stage > 0 else [])
		"mothqueen": return ["dustfall", "gust", "swoops"] + (["guests", "flare"] if stage > 0 else ["flare"]) + (["snuff"] if stage > 0 else [])
		"puppet": return (["pirouette", "pirouette"] if dist < 9 else ["cards", "tangle"]) + ["cards", "tangle", "webbing"] + (["troupe", "webbing"] if stage > 0 else [])
		"captain": return (["snip", "snip", "whirl"] if dist < 9 else ["broadside", "scuttle"]) + ["tide", "broadside"] + (["whirl", "scuttle"] if stage > 0 else [])
		"clock": return (["swing", "swing"] if near or dist < 8 else ["hourglass", "cuckoos"]) + ["chime", "hands", "cuckoos"] + (["windback"] if stage > 0 and hp < maxhp * .6 else [])
	return []


## where the one it is after stands now
func _at(p: Vector3) -> Vector3:
	return tgt.global_position if tgt != null and is_instance_valid(tgt) else p


func _company(k: String, n: int, r, far := 12.0, secs := 40.0) -> void:
	for i in n:
		var a: float = r.randf() * TAU
		var q: Vector3 = G.terrain.at(global_position + Vector3(cos(a), 0, sin(a)) * r.randf_range(far * .6, far))
		G.fx.burst(q + Vector3(0, 1, 0), str(d.el), 24, 6, .3, .8)
		if not G.net.client and G.creatures.size() < 60:
			G.main.spawn(k, q, {"life": secs}).keep = true


# ------------------------------------------------------------ Cocorico
func _m_peck(_p: Vector3, _r) -> void:
	await G.wait(ml)
	for i in 3:
		if dead: return
		mt = ml
		var q: Vector3 = G.terrain.surf(global_position + fwd() * (rad + 2.0) * sc)
		_hurt_at(q, 2.9 * sc, .8, "light", 9)
		_T().crater(q, 1.3, .35)
		_W().hurt(q, 1.8, 40, "earth")
		G.fx.dust(q, 1.2)
		G.fx.streaks(q, "earth", 12, 9, .35, .3, Vector3.UP)
		G.fx.shake(.12, q)
		Sfx.at("hit", q, 2, .7 + i * .1)
		await G.wait(.30)


## what the ground looks like from the other side
func _m_scratch(p: Vector3, _r) -> void:
	await G.wait(ml)
	for w in 2 + (1 if stage > 1 else 0):
		if dead: return
		var o := global_position + fwd() * rad + Vector3(0, .8, 0)
		var dir := (_at(p) - global_position) * Vector3(1, 0, 1)
		dir = dir.normalized()
		for i in 5:
			_orb(o, dir.rotated(Vector3.UP, (i - 2) * .16 + (.08 if w % 2 else 0.0)) * 23.0, "earth" if i % 2 else "wind", .65, .42)
		G.fx.dust(o, 1.8)
		Sfx.at("rubble", o, 0, 1.2)
		await G.wait(.34)


## the sun comes up where he tells it to: a ring along the ground for every cock-a-doodle
func _m_crow(_p: Vector3, _r) -> void:
	G.fx.decal(global_position, 7, 4, "light", ml, 0, 1.6)
	await G.wait(ml * .55)
	if dead: return
	Sfx.at("crow_big", global_position, 10, 1.0)
	await G.wait(ml * .45)
	for i in 2 + stage:
		if dead: return
		G.fx.dome(mid() + Vector3(0, 2, 0), 5.0, Color("ffe08a"), .35)
		G.fx.shake(.25, global_position)
		_shock(global_position, 36, 17, "light", .75)
		await G.wait(.55)


func _m_eggs(p: Vector3, r) -> void:
	Sfx.at("cluck", global_position, 6, .6)
	await G.wait(ml)
	for i in 5 + stage * 2:
		if dead: return
		var a: float = r.randf() * TAU
		_lob(mid() + Vector3(0, 1.2, 0) * sc, _at(p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(1, 6) * (0.0 if i % 3 == 0 else 1.0), 1.15, "fire", 3.1, .85, "boss_egg", .85, .7)
		Sfx.at("pop", mid(), 0, .7)
		await G.wait(.13)


func _m_flutter(p: Vector3, _r) -> void:
	await G.wait(ml)
	if dead: return
	Sfx.at("flutter", global_position, 6, .8)
	var q := _at(p)
	G.fx.decal(q, 6.5, 4, "light", 1.55, 0, 1.6)
	var s := _leap(q, 16.0)
	await G.wait(s)
	if dead: return
	_thud(global_position, 6.5, 1.2, "light", 1.3)
	for i in 14 + stage * 4:
		var a := i * TAU / (14 + stage * 4)
		_orb(global_position + Vector3(cos(a) * 2.4, .9, sin(a) * 2.4), Vector3(cos(a), 0, sin(a)) * 15.0, "wind", .5, .34)


## he has decided it is morning
func _m_sunrise(p: Vector3, r) -> void:
	var o := mid() + Vector3(0, 8.0, 0)
	G.fx.mood(Color(1.0, .62, .25), .5, 3.4)
	Sfx.at("crow_big", global_position, 8, .85)
	var n: Node3D = G.fx.mi(G.fx.sphere(), G.fx.orb_mat([Color(1, 1, .9), Color(1, .72, .2), Color(1, .3, .1)], 1.0, .2, 2.6), o)
	n.scale = Vector3.ONE * .1
	n.create_tween().tween_property(n, "scale", Vector3.ONE * 2.6, ml).set_trans(Tween.TRANS_BACK)
	G.fx.free_later(n, ml + 3.0)
	await G.wait(ml)
	for i in 8 + stage * 3:
		if dead: break
		var a: float = r.randf() * TAU
		_beam_down(_at(p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(1.5, 9) * (0.0 if i % 3 == 0 else 1.0), 2.5, .75, "light", 1.0)
		await G.wait(.2)


## a mark on the ground, and then a column of it
func _beam_down(q: Vector3, rr: float, delay: float, el: String, k: float) -> void:
	q = G.terrain.surf(q)
	G.fx.decal(q, rr, 4, el, delay, 0, 1.6)
	await G.wait(delay)
	if dead: return
	G.fx.pillar(q, rr * .7, 45, el, .5)
	G.fx.burst(q, el, 14, 8, .3, .6)
	Sfx.at("light" if el == "light" else "arcane", q, -3, 1.2)
	_hurt_at(q, rr, k, el, 8)


# ------------------------------------------------------------ Old Bellybroth
func _m_ladle(p: Vector3, _r) -> void:
	var to := (p - global_position) * Vector3(1, 0, 1)
	var q := global_position + to.normalized() * minf(to.length(), rad + 3.6)
	G.fx.decal(q, 4.2, 4, "metal", ml, 0, 1.6)
	await G.wait(ml)
	if dead: return
	Sfx.at("toll", q, 2, 1.7)
	_thud(q, 4.2, 1.15, "metal", .9)
	_mag().ground(q, 2.2, "poison")


func _soup(from: Vector3, q: Vector3, sec: float, r_: float, k: float, hot: bool) -> void:
	_lob(from, q, sec, "fire" if hot else "poison", r_, k, "", .62, .35)


func _m_splash(p: Vector3, r) -> void:
	Sfx.at("boil", global_position, 4)
	await G.wait(ml)
	if dead: return
	Sfx.at("splash", global_position, 4, .8)
	var o := global_position + Vector3(0, 4.2 * sc, 0)
	for i in 6 + stage * 3:
		var a: float = r.randf() * TAU
		_soup(o, _at(p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(1, 8) * (0.0 if i == 0 else 1.0), 1.05 + i * .06, 2.9, .75, i % 2 == 0)
		if i % 3 == 2:
			await G.wait(.12)
			if dead: return


## he leans over, and dinner comes to you
func _m_pour(p: Vector3, _r) -> void:
	var dir := ((p - global_position) * Vector3(1, 0, 1)).normalized()
	for i in 9:
		G.fx.decal(global_position + dir * (4.5 + i * 3.1), 2.6, 4, "poison", ml + i * .09, 0, 1.4)
	Sfx.at("boil", global_position, 6, .8)
	await G.wait(ml)
	for i in 9 + stage * 2:
		if dead: return
		var q: Vector3 = G.terrain.surf(global_position + dir * (4.5 + i * 3.1))
		G.fx.burst(q, "poison", 26, 9, .42, .7)
		G.fx.ring(q, 3.2, "poison", .35)
		_mag().ground(q, 2.4, "poison" if i % 2 else "fire")
		_hurt_at(q, 2.9, .95, "poison", 8)
		if i % 2 == 0:
			Sfx.at("splash", q, 0, .7)
		await G.wait(.09)


## out, round, and back on his head
func _m_lidthrow(p: Vector3, _r) -> void:
	await G.wait(ml)
	if dead: return
	var dir := ((_at(p) - global_position) * Vector3(1, 0, 1)).normalized()
	var o := global_position + Vector3(0, 1.3, 0)
	var n := MeshInstance3D.new()
	n.mesh = G.mesh("pot_lid")
	n.scale = Vector3.ONE * sc
	G.fx.add_child(n)
	n.global_position = o
	G.fx.trail(n, "metal", 1.6, 14, .25)
	G.fx.free_later(n, 4.0)
	lid_off = 1.75
	Sfx.at("whoosh_big", o, 4, .7)
	var q := 0.0
	var tick := 0.0
	while q < 1.7:
		await get_tree().process_frame
		var dt := get_process_delta_time() * G.ts
		q += dt
		tick -= dt
		if not is_instance_valid(n):
			return
		if dead:
			n.queue_free()
			return
		var u := q / 1.7
		var c := global_position + Vector3(0, 1.3, 0) + dir * sin(u * PI) * 27.0 + dir.cross(Vector3.UP) * sin(u * TAU) * 3.2 * way
		c.y = maxf(c.y, G.terrain.h(c.x, c.z) + 1.1)
		n.global_position = c
		n.rotation = Vector3(.12, q * 22.0, 0)
		if tick <= 0:
			tick = .1
			_hurt_at(c - Vector3(0, .8, 0), 2.7 * sc, .85, "metal", 12)
			_W().hurt(c, 2.2, 40, "metal")
	way = -way
	Sfx.at("toll", global_position, 0, 1.9)
	n.queue_free()


func _m_boilover(_p: Vector3, r) -> void:
	G.fx.decal(global_position, 9, 4, "fire", ml, 0, 1.6)
	Sfx.at("boil", global_position, 8, .7)
	await G.wait(ml)
	if dead: return
	G.fx.boom(global_position + Vector3(0, 4.5, 0), 6, "fire", "poison")
	_hurt_at(global_position, 9, 1.0, "fire", 16)
	_shock(global_position, 26, 15, "fire", .7)
	var o := global_position + Vector3(0, 4.6 * sc, 0)
	for i in 14 + stage * 5:
		var a: float = i * 2.399
		_soup(o, global_position + Vector3(cos(a), 0, sin(a)) * r.randf_range(7, 26), r.randf_range(1.1, 1.9), 2.8, .7, i % 3 != 0)
		if i % 4 == 3:
			await G.wait(.12)
			if dead: return


# ------------------------------------------------------------ Lady Tallow
func _m_dustfall(p: Vector3, r) -> void:
	Sfx.at("flutter", global_position, 4, .9)
	await G.wait(ml)
	for i in 8 + stage * 3:
		if dead: return
		var a: float = r.randf() * TAU
		_lob(mid() + Vector3(0, 1.0, 0), _at(p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(1, 9) * (0.0 if i % 4 == 0 else 1.0), 1.35, "light" if i % 2 else "arcane", 2.8, .7, "", .42)
		Sfx.at("chime", mid(), -8, r.randf_range(.9, 1.4))
		await G.wait(.12)


## one beat of those wings
func _m_gust(p: Vector3, _r) -> void:
	await G.wait(ml)
	for w in 3:
		if dead: return
		mt = ml
		Sfx.at("whoosh_big", global_position, 4, .7 + w * .1)
		var o := mid() - Vector3(0, 1.2, 0)
		var dir := _aimed(o, p)
		for i in 5 + stage:
			_orb(o, dir.rotated(Vector3.UP, (i - (4 + stage) * .5) * .19 + (.09 if w % 2 else 0.0)) * 19.0, "wind", .55, .5, 1.7)
		if not G.net.client:
			for c in [G.player] + G.creatures:
				if enemy(c) and c.global_position.distance_to(global_position) < 20 and fwd().dot((c.global_position - global_position).normalized()) > .3:
					G.net.bite(c, .5, "", fwd() * 9 + Vector3(0, 3, 0), self)
		await G.wait(.38)


## rays that turn. low: they lie on the ground, and you can jump them
func _rays(n: int, el: String, secs: float, speed: float, far: float, low: bool, k: float, a0: float) -> void:
	var ray := []
	for i in n:
		ray.append(_ray(global_position, global_position + Vector3(1, 0, 0), .05, el, ml + secs + .3))
	var q := 0.0
	var tick := 0.0
	while q < ml + secs:
		await get_tree().process_frame
		var dt := get_process_delta_time() * G.ts
		q += dt
		tick -= dt
		if dead:
			break
		var hot := q > ml
		var a := a0 + way * maxf(0.0, q - ml) * speed
		var o: Vector3 = G.terrain.surf(global_position) + Vector3(0, .3 if low else 1.0, 0)
		for i in n:
			var l := far * (1.0 if not low or i % 2 == 0 else .62)
			var aa := a * (1.0 if not low or i % 2 == 0 else 1.6) + i * TAU / n
			var e := o + Vector3(cos(aa), 0, sin(aa)) * l
			e.y = clampf(G.terrain.h(e.x, e.z) + (.3 if low else 1.0), o.y - l * .3, o.y + l * .3)      # it lies along the hill
			if is_instance_valid(ray[i]):
				_span(ray[i], o, e, (.34 if low else .5) if hot else .06)
			if hot and tick <= 0:
				_line(o, e, .30 if low else .7, k, el, 7)
		if hot and tick <= 0:
			tick = .12 if low else .25
	for m in ray:
		if is_instance_valid(m):
			m.queue_free()


func _m_flare(_p: Vector3, r) -> void:
	Sfx.at("light", global_position, 6, .7)
	way = 1.0 if r.randf() < .5 else -1.0
	_rays(3 + stage, "light", 3.0, .80, 30.0, false, .5, r.randf() * TAU)


## through you, and again, and the ground burns where she has been
func _m_swoops(p: Vector3, _r) -> void:
	for i in 2 + (1 if stage > 0 else 0):
		await G.wait(ml if i == 0 else .42)
		if dead: return
		var a := global_position
		var dir := ((_at(p) - a) * Vector3(1, 0, 1)).normalized()
		G.fx.decal(a + dir * 9, 2.4, 4, "fire", .3, 0, 1.2)
		_rush(dir, 36.0, .5)
		Sfx.at("whoosh_big", a, 4, 1.0 + i * .1)
		for j in 5:
			await G.wait(.1)
			if dead: return
			var q: Vector3 = G.terrain.surf(global_position)
			_mag().ground(q, 1.6, "fire")
			G.fx.streaks(q + Vector3(0, 1.5, 0), "fire", 10, 8, .5, .3)
			_hurt_at(q, 2.6, .85, "fire", 13)


## the light goes out everywhere but in one place. Be in that place
func _m_snuff(p: Vector3, r) -> void:
	var a: float = r.randf() * TAU
	var q: Vector3 = G.terrain.surf(p + Vector3(cos(a), 0, sin(a)) * r.randf_range(6, 10))
	G.fx.mood(Color(.05, .02, .12), 1.0, ml + .4)
	G.fx.decal(q, 6.0, 4, "light", ml, 0, 2.2)
	G.fx.pillar(q, 1.2, 40, "light", ml, 1.2)
	G.ui.shout("Into the light!", Color("ffe9a0"))
	Sfx.at("choir", q, 4, 1.2)
	await G.wait(ml)
	if dead: return
	G.fx.dome(global_position, 40, Color(.25, .10, .5), .7)
	G.fx.shake(.6, global_position)
	Sfx.at("void", global_position, 8, .7)
	if not G.net.client:
		for c in [G.player] + G.creatures:
			if enemy(c) and c.global_position.distance_to(global_position) < 75 and Vector2(c.global_position.x - q.x, c.global_position.z - q.z).length() > 6.4:
				G.net.bite(c, power() * 1.7, "shadow", Vector3(0, 8, 0), self)


func _m_guests(_p: Vector3, r) -> void:
	await G.wait(ml)
	if dead: return
	Sfx.at("flutter", global_position, 4, 1.2)
	_company("bat", 3 + stage, r, 9.0, 25.0)


# ------------------------------------------------------------ Pantalette
func _m_cards(p: Vector3, _r) -> void:
	await G.wait(ml)
	for w in 3 + stage:
		if dead: return
		var o := mid() + Vector3(0, .4, 0)
		var dir := _aimed(o, p)
		var n := 3 + (w % 3) * 2
		for i in n:
			_orb(o, dir.rotated(Vector3.UP, (i - (n - 1) * .5) * .15) * 25.0, ["arcane", "blood", "light"][w % 3], .55, .30)
		Sfx.at("page", o, 0, 1.2)
		await G.wait(.24)


## strings come down looking for something to hold
func _m_tangle(p: Vector3, _r) -> void:
	await G.wait(ml)
	for i in 5 + stage * 2:
		if dead: return
		_string(_at(p) + (tgt.vel * .35 * Vector3(1, 0, 1) if i % 2 and tgt != null and is_instance_valid(tgt) else Vector3.ZERO))
		await G.wait(.27)


func _string(q: Vector3) -> void:
	q = G.terrain.surf(q)
	G.fx.decal(q, 2.0, 4, "arcane", .7, 0, 1.6)
	var n := _ray(q + Vector3(0, 40, 0), q, .025, "arcane", 1.1)
	await G.wait(.7)
	if dead: return
	if is_instance_valid(n):
		_span(n, q + Vector3(0, 40, 0), q, .16)
	Sfx.at("pluck", q, 4, .6)
	G.fx.streaks(q, "arcane", 14, 16, .5, .35, Vector3.UP)
	if not G.net.client:
		for c in [G.player] + G.creatures:
			if enemy(c) and c.global_position.distance_to(q) < 2.2 + (c.rad if c.kind != "player" else 0.0):
				G.net.bite(c, power() * .7, "arcane", Vector3(0, 17, 0), self)


## lines across the whole ring, thin first
func _m_webbing(p: Vector3, r) -> void:
	await G.wait(ml * .4)
	var l := []
	for i in 6 + stage * 3:
		var a: float = r.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		var c: Vector3 = _at(p) + dir.cross(Vector3.UP) * r.randf_range(-7, 7) * (0.0 if i % 3 == 0 else 1.0)
		c.y = G.terrain.h(c.x, c.z) + 1.0
		l.append([c - dir * 34, c + dir * 34])
		_ray(l[-1][0], l[-1][1], .03, "arcane", 1.15 - i * .03)
		Sfx.at("pluck", c, -4, .8 + i * .07)
		await G.wait(.07)
		if dead: return
	await G.wait(.75)
	if dead: return
	Sfx.at("koto", global_position, 8, .6)
	for q in l:
		_ray(q[0], q[1], .30, "arcane", .28)
		_line(q[0], q[1], .55, .9, "arcane", 9)
	G.fx.shake(.25, global_position)


func _m_pirouette(p: Vector3, _r) -> void:
	for i in 3 + (1 if stage > 0 else 0):
		await G.wait(ml if i == 0 else .22)
		if dead: return
		_rush(_at(p) - global_position, 21.0, .34)
		Sfx.at("whoosh_big", global_position, 0, 1.2 + i * .1)
		for j in 3:
			await G.wait(.12)
			if dead: return
			G.fx.ring(G.terrain.surf(global_position) + Vector3(0, .2, 0), 3.6, "arcane", .25, .5)
			_hurt_at(G.terrain.surf(global_position), 3.4, .6, "arcane", 11)


func _m_troupe(_p: Vector3, r) -> void:
	Sfx.at("rattle", global_position, 6)
	await G.wait(ml)
	if dead: return
	_company("skeleton", 3 + stage, r, 11.0)


# ------------------------------------------------------------ Admiral Barnabas
func _m_snip(p: Vector3, _r) -> void:
	for i in 2 + (1 if stage > 0 else 0):
		await G.wait(ml if i == 0 else .32)
		if dead: return
		mt = ml
		_rush(_at(p) - global_position, 12.0, .14)
		var q := global_position + fwd() * (rad + 2.2)
		Sfx.at("snip", q, 5, .8 + i * .1)
		G.fx.streaks(q + Vector3(0, 1.4, 0), "metal", 16, 12, .5, .3)
		_hurt_at(q, 3.5, .9, "metal", 12)
		_W().hurt(q, 2.6, 60, "metal")


## he turns the ship, and the ship says good morning
func _m_broadside(p: Vector3, r) -> void:
	turned = ml + 1.0
	Sfx.at("horn", global_position, 2, .8)
	await G.wait(ml)
	for i in 6 + stage * 3:
		if dead: return
		var o := global_position + Vector3(0, 3.6 * sc, 0) + fwd().cross(Vector3.UP) * way * 2.0 + fwd() * ((i % 3) - 1) * 1.1
		G.fx.puffs(o, .8, "earth", 5, .7, Color(.75, .74, .8), .7, .08)
		G.fx.light(o, Color("ffb060"), 12, 5, .15)
		Sfx.at("cannon", o, 0, r.randf_range(.9, 1.15))
		G.fx.shake(.10, o)
		var a: float = r.randf() * TAU
		_lob(o, _at(p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(0, 6) * (0.0 if i % 3 == 0 else 1.0), .95, "fire", 3.2, .85, "rock_0", .42, .9)
		await G.wait(.17)


func _m_scuttle(p: Vector3, _r) -> void:
	for i in 2 + (1 if stage > 0 else 0):
		await G.wait(ml if i == 0 else .3)
		if dead: return
		_rush(_at(p) - global_position, 27.0, .6)
		turned = .62
		Sfx.at("rubble", global_position, 2, 1.3)
		for j in 6:
			await G.wait(.1)
			if dead: return
			G.fx.dust(global_position, 2.0)
			_hurt_at(global_position, 3.8, .75, "earth", 15)
			_W().hurt(global_position, 3.0, 60, "earth")


## a wall of sea. Jump it, or be somewhere else
func _m_tide(p: Vector3, _r) -> void:
	var dir := ((p - global_position) * Vector3(1, 0, 1)).normalized()
	var side := dir.cross(Vector3.UP)
	Sfx.at("water", global_position, 8, .5)
	await G.wait(ml)
	for w in 1 + (1 if stage > 0 else 0):
		if dead: return
		_wall(global_position + dir * 4, dir, side, 13.0, 38.0, 17.0)
		Sfx.at("splash", global_position, 6, .5)
		await G.wait(.85)


func _wall(o: Vector3, dir: Vector3, side: Vector3, half: float, far: float, spd: float) -> void:
	var n := _ray(o - side * half, o + side * half, 1.0, "water", far / spd + .3)
	var foam := _ray(o - side * half, o + side * half, .3, "ice", far / spd + .3)
	var q := 0.0
	var got := []
	var puff := 0.0
	while q < far:
		await get_tree().process_frame
		var dt := get_process_delta_time() * G.ts
		q += dt * spd
		puff -= dt
		if dead or not is_instance_valid(n):
			break
		var c := o + dir * q
		var y: float = G.terrain.h(c.x, c.z)
		c.y = y + .55
		var k := smoothstep(0.0, .12, q / far) * (1.0 - smoothstep(.85, 1.0, q / far))
		_span(n, c - side * half, c + side * half, 1.15 * k + .02)
		if is_instance_valid(foam):
			_span(foam, c - side * half + Vector3(0, .95 * k, 0) + dir * .3, c + side * half + Vector3(0, .95 * k, 0) + dir * .3, .32 * k + .01)
		if puff <= 0:
			puff = .07
			G.fx.burst(c + side * randf_range(-half, half) + Vector3(0, .8, 0), "water", 9, 5, .4, .5)
		if not G.net.client:
			for x in [G.player] + G.creatures:
				if x in got or not enemy(x):
					continue
				var to: Vector3 = x.global_position - c
				if absf(to.dot(dir)) < 1.3 and absf(to.dot(side)) < half + .4 and x.global_position.y - G.terrain.h(x.global_position.x, x.global_position.z) < 1.25:
					got.append(x)
					G.net.bite(x, power() * 1.0, "water", dir * 15 + Vector3(0, 7, 0), self)
	for m in [n, foam]:
		if is_instance_valid(m):
			m.queue_free()


## in he goes, and round he goes
func _m_whirl(_p: Vector3, _r) -> void:
	Sfx.at("rubble", global_position, 0, .8)
	await G.wait(ml)
	for i in 26:
		if dead: return
		for s in 3 + stage:
			var a := i * .31 + s * TAU / (3 + stage)
			_orb(global_position + Vector3(cos(a) * 3.0, 1.0, sin(a) * 3.0), Vector3(cos(a), 0, sin(a)) * 14.0, "water" if s % 2 else "ice", .5, .34)
		if i % 4 == 0:
			Sfx.at("whoosh", global_position, 0, .8)
			_hurt_at(global_position, 4.6, .5, "water", 14)
		await G.wait(.075)


# ------------------------------------------------------------ Grandmother Tock
func _m_swing(_p: Vector3, _r) -> void:
	G.fx.decal(global_position + fwd() * 3.6, 5.2, 4, "time", ml, 0, 1.6)
	await G.wait(ml)
	for i in 2 + (1 if stage > 0 else 0):
		if dead: return
		mt = ml
		way = -way
		var q := global_position + fwd() * 3.8 + fwd().cross(Vector3.UP) * way * 1.6
		Sfx.at("toll", q, -4, 1.5 + i * .1)
		_thud(q, 4.0, .85, "metal", .5)
		await G.wait(.42)


## the big hand and the little hand, lying on the ground
func _m_hands(_p: Vector3, r) -> void:
	way = 1.0 if r.randf() < .75 else -1.0      # clockwise, as a rule
	_rays(2 + stage, "time", 3.6, .95, 34.0, true, .7, r.randf() * TAU)
	for i in 9:
		if dead: return
		Sfx.at("tick", global_position, 4, 1.0 if i % 2 else .8)
		await G.wait((ml + 3.6) / 9.0)


func _m_chime(_p: Vector3, _r) -> void:
	G.fx.decal(global_position, 6, 4, "time", ml, 0, 1.6)
	await G.wait(ml)
	for i in 3 + stage:
		if dead: return
		mt = ml
		Sfx.at("toll", global_position, 8, 1.0)
		G.fx.dome(mid(), 4.5, Color("9af0d8"), .4)
		G.fx.shake(.22, global_position)
		_shock(global_position, 38, 15 + (i % 2) * 7, "time", .7)
		await G.wait(.66)


## circles that fill with an hour each and then let go of it
func _m_hourglass(p: Vector3, r) -> void:
	await G.wait(ml)
	for i in 3 + stage * 2:
		if dead: return
		var a: float = r.randf() * TAU
		_hour(_at(p) + Vector3(cos(a), 0, sin(a)) * r.randf_range(3, 11) * (0.0 if i == 0 else 1.0))
		await G.wait(.22)


func _hour(q: Vector3) -> void:
	q = G.terrain.surf(q)
	G.fx.decal(q, 4.6, 4, "time", 1.35, 0, 1.8)
	G.fx.dome(q, 4.6, Color(.45, .95, .80, .6), 1.35, 1.0, .5)
	for i in 4:
		Sfx.at("tick", q, 0, .9 + i * .15)
		await G.wait(.34)
		if dead: return
	G.fx.boom(q + Vector3(0, .5, 0), 4.4, "time")
	_hurt_at(q, 4.6, 1.1, "time", 10)


func _m_cuckoos(p: Vector3, r) -> void:
	await G.wait(ml)
	for i in 4 + stage * 2:
		if dead: return
		_bird(p, r.randf_range(-1, 1))
		await G.wait(.26)


## up, a look round, and down on somebody's head
func _bird(p: Vector3, side: float) -> void:
	var o := global_position + Vector3(0, 6.1 * sc, 0) + fwd() * .6
	var n := MeshInstance3D.new()
	n.mesh = G.mesh("cuckoo")
	n.scale = Vector3.ONE * 1.5
	G.fx.add_child(n)
	n.global_position = o
	G.fx.trail(n, "time", .5, 12, .25)
	G.fx.free_later(n, 3.0)
	Sfx.at("chirp", o, 4, .6)
	var top := o + Vector3(0, 5, 0) + fwd().cross(Vector3.UP) * side * 6.0 + fwd() * 3.0
	var e: Vector3 = G.terrain.surf(_at(p))
	var q := 0.0
	var marked := false
	while q < 1.25:
		await get_tree().process_frame
		q += get_process_delta_time() * G.ts
		if not is_instance_valid(n):
			return
		if q > .55 and not marked:
			marked = true
			e = G.terrain.surf(_at(p))
			G.fx.decal(e, 2.3, 4, "time", .7, 0, 1.5)
		var u := q / 1.25
		var was := n.global_position
		n.global_position = o.lerp(top, u).lerp(top.lerp(e, u), u)
		var go := n.global_position - was
		if go.length() > .01:
			n.global_transform = Transform3D(Basis.looking_at(-go.normalized(), Vector3.UP if absf(go.normalized().y) < .96 else Vector3.RIGHT).scaled(Vector3.ONE * 1.5), n.global_position)
	n.queue_free()
	G.fx.burst(e, "time", 20, 8, .3, .6)
	G.fx.ring(e, 2.6, "time", .3)
	Sfx.at("cluck", e, 0, 1.6)
	if not dead:
		_hurt_at(e, 2.3, .75, "time", 8)


## she would rather it were earlier. Hit her hard enough and it is not
func _m_windback(_p: Vector3, _r) -> void:
	hp0 = hp
	G.fx.decal(global_position, 8, 4, "time", ml, 0, 2.0)
	G.ui.shout("She is winding herself back! Hit her!", Color("9af0d8"))
	for i in 8:
		if dead: return
		Sfx.at("tick", global_position, 4, .7 + i * .08)
		G.fx.burst(mid(), "time", 8, 4, .3, .6)
		await G.wait(ml / 8.0)
	if dead: return
	if hp0 - hp > maxhp * .035:
		G.fx.text(mid() + Vector3(0, hgt, 0), "Interrupted!", Color("ffe07a"), 1.4)
		put("stag", 1.2)
		return
	Sfx.at("time", global_position, 6)
	G.fx.dome(mid(), 6, Color("9af0d8"), .7)
	G.fx.text(mid() + Vector3(0, hgt, 0), "Earlier again", Color("9af0d8"), 1.2)
	if not G.net.client:
		hp = minf(maxhp, hp + maxhp * .08)


# ------------------------------------------------------------ every frame, on every computer
func _looks(dt: float) -> void:
	super(dt)
	lid_off = maxf(0.0, lid_off - dt)
	if kind != "puppet" or sk == null:
		return
	for q in lines:
		var i: int = bi.get(q[0], -1)
		var s: MeshInstance3D = q[1]
		s.visible = visible and i >= 0 and mdl.visible
		if s.visible:
			var a: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
			var up := global_position + Vector3(0, 26, 0) + (a - global_position) * Vector3(.25, 0, .25)
			_span(s, a, up, 1.0)
			s.global_position = (a + up) * .5


func _pose(p: float, go: float, w: float, sp: float) -> void:
	var a := ats
	var wob := sin(t * 1.7 + phase)
	var dt := get_process_delta_time()
	var spin := a > 0.0 and mv in ["pirouette", "whirl"]
	if spin:
		mdl.rotation.y += dt * (24.0 if mv == "pirouette" else 13.0)
	else:
		turned = maxf(0.0, turned - dt)
		mdl.rotation.y = lerp_angle(mdl.rotation.y, 0.0 if turned <= 0 else PI * .5 * way, minf(1.0, dt * 9))
	match kind:
		"rooster":
			var q := p * .55
			var s := sin(q)
			var fly := 1.0 if air else 0.0
			var show := clampf(fly + (w + a if mv in ["crow", "flutter", "rage", "wake", "sunrise"] else w * .25), 0, 1)
			var fl := sin(t * 24.0) * fly
			b("legL", s * .75 * go + (.5 if air else 0.0)); b("legR", -s * .75 * go + (.5 if air else 0.0) - (w * 1.1 - a * 1.3 if mv == "scratch" else 0.0))
			b("shinL", maxf(0, -cos(q)) * .8 * go); b("shinR", maxf(0, cos(q)) * .8 * go); b("footL", -maxf(0, s) * .4 * go); b("footR", -maxf(0, -s) * .4 * go)
			var call_ := mv in ["crow", "sunrise", "rage", "wake"]
			b("body", go * .05 - w * .16 + (a * .42 if mv == "peck" else 0.0) - (a * .22 if call_ else 0.0), 0, s * .05 * go)
			b("neck", sin(q * 2.0) * .16 * go - w * .45 + (a * 1.25 if mv == "peck" else 0.0) - (a * .35 if call_ else 0.0), sin(t * .9 + phase) * .18 * (1 - w), 0)
			b("head", -sin(q * 2.0) * .16 * go + w * .3 + (a * .35 if mv == "peck" else 0.0) - (a * .55 if call_ else 0.0), sin(floorf(t * 1.4 + phase) * 2.3) * .28 * (1 - w) * (1 - a), sin(floorf(t * .8 + phase) * 1.7) * .14)
			b("jaw", .05 + (a * .65 if call_ else 0.0) + (w * .3 if mv == "peck" else 0.0))
			b("wingL", show * .35 + fl * .8, -show * 1.35, 0); b("wingR", show * .35 + fl * .8, show * 1.35, 0); b("tipL", fl * .5, -show * .25, 0); b("tipR", fl * .5, show * .25, 0)
			b("tail1", -.06 * wob - w * .18, sin(t * 1.3) * .08 + s * .07 * go, 0); b("tail2", .06 * sin(t * 1.7 - .8) + a * .15, sin(t * 1.3 - .7) * .10, 0)
			mdl.position.y = absf(s) * .10 * go * sc
		"kettle":
			var q := p * .6
			for i in 4:
				var s := sin(q + (0.0 if i in [0, 3] else PI))
				b("leg%d" % i, s * .42 * go, 0, 0); b("shin%d" % i, maxf(0, -s) * .5 * go)
			var tip := mv == "pour"
			b("body", go * .04 - w * .16 + a * (.62 if tip else .16), 0, sin(q) * .07 * go + wob * .015)
			b("jaw", .06 + absf(sin(t * 2.1)) * .05 + w * .25 + (a * .5 if mv in ["devour", "rage", "wake", "boilover"] else 0.0))
			b("lid", -.06 - absf(sin(t * 5.3 + sin(t * 2.0) * 2.0)) * .05 - w * .25 - (a * 1.0 if mv in ["splash", "pour", "boilover", "rage", "wake"] else 0.0), 0, sin(t * 7.0) * .02)
			b("soup", 0, t * .4, 0)
			if bi.has("lid"):
				sk.set_bone_pose_scale(bi["lid"], Vector3.ONE * (.001 if lid_off > 0 else 1.0))
			b("armR", -sin(q) * .3 * go - (w * 2.0 - a * .9 if mv == "ladle" else w * .5) , 0, -.1 + wob * .04); b("foreR", -w * .5 + a * .3)
			b("armL", sin(q) * .3 * go - (w * 2.3 - a * .6 if mv == "lidthrow" else w * .6 - a * .3), (a * -.9 if mv == "lidthrow" else 0.0), .1 + wob * .04); b("foreL", -w * .4)
			mdl.position.y = absf(sin(q)) * .10 * go * sc - w * .08
		"mothqueen":
			var quick := mv in ["gust", "swoops", "rage"]
			var f := sin(t * (6.0 if not quick else 11.0) + phase)
			var open := .22 + .42 * f - w * .55 + a * (.75 if mv == "gust" else .1)
			b("wingL", 0, open, w * .12); b("wingR", 0, -open, -w * .12); b("tipL", 0, .25 * sin(t * 6.0 + phase - .9), 0); b("tipR", 0, -.25 * sin(t * 6.0 + phase - .9), 0)
			b("hindL", 0, open * .7 + .08, 0); b("hindR", 0, -open * .7 - .08, 0)
			b("body", go * .22 - w * .22 + (a * .9 if mv == "swoops" else 0.0), 0, wob * .05)
			b("head", -go * .15 + w * .15, sin(t * .7) * .2, sin(t * .5) * .1); b("abd", .10 + sin(t * 1.9) * .10 + go * .25); b("abd2", .08 + sin(t * 1.9 - .7) * .14 + go * .2); b("abd3", .06 + sin(t * 1.9 - 1.4) * .18)
			b("antL", sin(t * 2.3) * .10, 0, -.06 + sin(t * 1.7) * .08); b("antR", sin(t * 2.3 + .6) * .10, 0, .06 - sin(t * 1.7 + .4) * .08)
			b("armL", sin(t * 1.3) * .06 - w * .9 + a * .3); b("armR", sin(t * 1.3 + .3) * .06 - w * .9 + a * .3); b("foreL", 0); b("foreR", 0)
			mdl.position.y = (-f * .16 + sin(t * 1.1) * .12 - (a * 1.1 if mv == "swoops" else 0.0)) * sc
		"puppet":
			# everything a beat late, and nothing carries any weight
			var jig := sin(t * 2.6 + phase)
			var j2 := sin(t * 2.6 + phase - 1.1)
			var up := mv in ["tangle", "webbing", "troupe", "rage", "wake"]
			b("hips", go * .18, sin(t * .9) * .16, jig * .05); b("chest", -.05 - w * .25 + a * .28 + j2 * .05, sin(t * .9 - .8) * .20 + w * .3 - a * .4, -jig * .07)
			b("head", .10 + w * .25 - a * .2, sin(t * .7) * .3, .16 * sin(t * 1.1 + 1.0) + (.45 * w)); b("jaw", .05 + (absf(sin(t * 9.0)) * .3 if a > 0 else 0.0)); b("hornL", sin(t * 2.2 - .6) * .12, 0, j2 * .10); b("hornR", sin(t * 2.2 - 1.0) * .12, 0, j2 * .10)
			for s in [["L", 1.0, 0.0], ["R", -1.0, 1.7]]:
				var o: float = s[2]
				var k: float = s[1]
				b("arm" + s[0], -.25 + sin(t * 1.9 + o) * .16 - (w * 2.4 - a * .5 if up else w * 1.2 - a * 1.0), 0, k * (.35 + .12 * sin(t * 1.5 + o) + (w * .5 if up else 0.0) + (1.1 if spin else 0.0)))
				b("fore" + s[0], -.55 + sin(t * 1.9 + o - .9) * .22 + (w * .4 - a * .6 if up else -w * .8 + a * 1.0), 0, 0); b("hand" + s[0], sin(t * 2.4 + o - 1.6) * .35, 0, 0)
				b("leg" + s[0], sin(p * .8 + (0.0 if k > 0 else PI)) * .7 * go + go * .25 - .10 + sin(t * 1.6 + o) * .07 - (1.35 if spin and k > 0 else 0.0), 0, k * .04); b("shin" + s[0], .25 + maxf(0, -sin(p * .8 + (0.0 if k > 0 else PI))) * .9 * go + sin(t * 1.6 + o - .9) * .10)
			b("skirt", sin(t * 2.0) * .04 - (.22 if spin else 0.0), 0, j2 * .05)
			mdl.position.y = (absf(jig) * .13 + .08 + w * .35) * sc
		"captain":
			for i in 3:
				for s in [["L", 1.0, 0.0], ["R", -1.0, PI]]:
					var an: float = p * 1.3 + i * 2.1 + s[2]
					var lift := maxf(0.0, cos(an)) * minf(go, 1.2)
					b("leg%d%s" % [i, s[0]], 0, sin(an) * .26 * go, s[1] * (lift * .32 + (w * -.12 if mv == "scuttle" else 0.0))); b("shin%d%s" % [i, s[0]], 0, 0, -s[1] * lift * .22)
			var hide := (w + (1.0 if a > 0 else 0.0)) if mv == "whirl" else 0.0
			hide = minf(1.0, hide)
			b("body", -w * .10 + a * .10, 0, sin(p * 1.3) * .03 * go + wob * .02); b("ship", sin(t * .9) * .03 + a * -.05, 0, wob * .04 - sin(p * 1.3) * .03 * go + (sin(t * 40) * .02 * a if mv == "broadside" else 0.0)); b("sail", sin(t * 1.4) * .08, sin(t * .8) * .06, 0)
			var cl := mv == "snip"
			b("armR", -hide * .5 - w * (.55 if cl else .2) + a * .2, -hide * .9 + (w * .7 - a * 1.0 if cl else sin(t * .8) * .08), 0); b("armL", -hide * .5 - w * (.35 if cl else .2) + a * .1, hide * .9 - (w * .5 - a * .8 if cl else sin(t * .8 + 1) * .08), 0)
			b("foreR", sin(t * 1.1) * .06, 0, 0); b("foreL", sin(t * 1.1 + 2) * .06, 0, 0)
			var op := .10 + absf(sin(t * 1.2)) * .12 + w * .55 - a * .12
			b("pinR", 0, op, 0); b("pinL", 0, -op, 0)
			b("eyeL", sin(t * 1.6) * .10 + hide * .9, 0, sin(t * 1.1) * .12); b("eyeR", sin(t * 1.4 + 1) * .10 + hide * .9, 0, sin(t * 1.2 + 2) * .12)
			mdl.position.y = (absf(sin(p * 1.3)) * .07 * go - hide * .35) * sc
		"clock":
			var q := p * .7
			for i in 4:
				var s := sin(q + (0.0 if i in [0, 3] else PI))
				b("leg%d" % i, s * .45 * go); b("shin%d" % i, maxf(0, -s) * .6 * go)
			var busy_ := mv in ["windback"]
			b("pend", 0, 0, sin(t * PI * (1.0 if not busy_ else 5.0)) * .16)
			b("handm", 0, 0, -t * (.6 + w * 6.0 + a * 2.0) * (1.0 if not busy_ else -4.0)); b("handh", 0, 0, -t * (.05 + w * .5) * (1.0 if not busy_ else -4.0))
			b("body", go * .06 - w * .16 + a * .22, (way * (w * .3 - a * .55) if mv == "swing" else 0.0), sin(q) * .07 * go + sin(t * PI) * .02)
			b("hood", w * .10 - a * .12, sin(t * .6 + phase) * .16 * (1 - w), sin(t * PI) * .035 + (sin(t * 38) * .03 * a if mv == "chime" else 0.0))
			for s in [["L", 1.0], ["R", -1.0]]:
				var on: bool = mv != "swing" or way * s[1] < 0
				b("arm" + s[0], sin(q + s[1]) * .25 * go + sin(t * PI) * .05 - (w * 1.5 - a * .7 if on else 0.0), 0, s[1] * (.12 + w * .5 + (a * .5 if mv in ["chime", "rage", "wake", "hands"] else 0.0))); b("fore" + s[0], sin(t * PI - .7) * .10 - (w * .6 - a * .3 if on else 0.0)); b("wt" + s[0], sin(t * PI - 1.4) * .14)
			mdl.position.y = absf(sin(q)) * .07 * go * sc
		_: super(p, go, w, sp)
	if asleep:
		_nap()


## what each of them looks like while there is no show on
func _nap() -> void:
	var br := sin(t * 1.1 + phase)
	match kind:
		"rooster":
			for s in ["L", "R"]:
				b("leg" + s, -1.15); b("shin" + s, 1.75); b("foot" + s, -.55); b("wing" + s, .06 + br * .03, 0, 0); b("tip" + s, 0, 0, 0)
			b("body", .06 + br * .015); b("neck", .75 + br * .03, .55, 0); b("head", .55, .6, 0); b("jaw", 0)
			mdl.position.y = -1.35 * sc
		"kettle":
			b("body", 0); b("lid", -absf(br) * .06); b("armL", .1, 0, .1); b("armR", .1, 0, -.1); b("jaw", 0)
			mdl.position.y = -.35 * sc
		"mothqueen":
			for s in [["L", 1.0], ["R", -1.0]]:
				b("wing" + s[0], 0, s[1] * (1.15 + br * .05), 0); b("hind" + s[0], 0, s[1] * (1.1 + br * .05), 0); b("tip" + s[0], 0, s[1] * .15, 0)
			b("head", .35); b("body", .1)
			mdl.position.y = (-1.0 + br * .04) * sc
		"puppet":
			b("hips", .15); b("chest", .55 + br * .02); b("head", .75, 0, .25); b("jaw", 0)
			for s in [["L", 1.0], ["R", -1.0]]:
				b("arm" + s[0], -.35, 0, s[1] * .10); b("fore" + s[0], -.15); b("hand" + s[0], .3); b("leg" + s[0], -.35, 0, s[1] * .08); b("shin" + s[0], .7)
			mdl.position.y = -.35 * sc
		"captain":
			b("armL", -.35, .75, 0); b("armR", -.35, -.75, 0); b("eyeL", .9 + br * .05); b("eyeR", .9 + br * .05); b("pinL", 0, 0, 0); b("pinR", 0, 0, 0)
			mdl.position.y = (-.45 + br * .03) * sc
		"clock":
			b("pend", 0); b("hood", .22, 0, .03); b("handm", 0, 0, -1.05); b("handh", 0, 0, .95)
