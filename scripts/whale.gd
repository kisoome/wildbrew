extends "res://scripts/creature.gd"
## A sky whale. Where it swims follows from the hour, so it is in the same place for everybody. You can stand on it.
## You can also bring it down, if you must. It is a long way down.
const DECK := preload("res://scripts/deck.gd")
const S0 := 2.0
## the middle of its round, how wide, how fast, where it begins, size
const WAY := [
	[Vector2(0, 0), Vector2(640, 560), Vector2(.0052, .0083), Vector2(0, 1.1), 1.0],
	[Vector2(-1750, 800), Vector2(820, 640), Vector2(.0044, .0071), Vector2(2.0, .3), 1.22],
	[Vector2(1750, -950), Vector2(760, 800), Vector2(.0050, .0061), Vector2(.7, 2.6), .86],
	[Vector2(500, 1900), Vector2(900, 620), Vector2(.0041, .0078), Vector2(4.0, 1.7), 1.08],
	[Vector2(500, 1900), Vector2(900, 620), Vector2(.0041, .0078), Vector2(4.0, 1.7), .42]]      # that one is with her mother
var way := 0
var deck
var fins := []
var fall := 0.0
var lies := -1.0
var sing := 20.0


static func spot(i: int, u: float, high: float) -> Vector3:
	var w: Array = WAY[i]
	var p := Vector3(w[0].x + sin(u * w[2].x + w[3].x) * w[1].x, high + sin(u * .021 + i) * 16.0, w[0].y + sin(u * w[2].y + w[3].y) * w[1].y)
	if i == 4:
		p += Vector3(sin(u * .05) * 6.0 + 24.0, 9.0 + sin(u * .11) * 4.0, cos(u * .043) * 14.0)
	return p


func setup(k: String, scale_ := 1.0, tint := Color(1, 1, 1, 0), lvl := 1) -> void:
	way = int(prop[0]) if prop.size() > 0 else 0
	pop = 1.0
	super(k, scale_, tint, lvl)
	pop = 1.0
	team = 2
	nm = d.n
	for mi in mdl.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	process_physics_priority = -5
	deck = DECK.new()
	add_child(deck)
	deck.top_level = true
	var q := PackedVector3Array()
	for i in range(1, 10):
		var a := i * PI / 10.0
		for j in 12:
			q.append(Vector3(sin(a) * cos(j * TAU / 12) * 3.2, sin(a) * sin(j * TAU / 12) * 2.8, 2.5 + cos(a) * 6.8) * sc)
	q.append(Vector3(0, 0, 9.3) * sc)
	deck.hull(q)
	q = PackedVector3Array()
	for r in [[-2.0, 2.4, .1], [-5.8, 1.6, .25], [-9.5, .95, .5], [-12.8, .5, .7]]:
		for j in 8:
			q.append(Vector3(cos(j * TAU / 8) * r[1], r[2] + sin(j * TAU / 8) * r[1], r[0]) * sc)
	deck.hull(q)
	for s in ["L", "R"]:
		var e := 1.0 if s == "L" else -1.0
		fins.append([deck.box(Vector3(3.8, .5, 2.0) * sc, Transform3D()), "fin" + s, Vector3(4.1 * e, -1.1, 2.0)])
		fins.append([deck.box(Vector3(2.9, .45, 1.5) * sc, Transform3D()), "ftip" + s, Vector3(6.8 * e, -1.05, .2)])


func mid() -> Vector3:
	return global_transform * Vector3(0, 0, 1.0 * sc)


## the part of its middle line that is closest to p
func near(p: Vector3) -> Vector3:
	return Geometry3D.get_closest_point_to_segment(p, global_transform * Vector3(0, 0, 6.0 * sc), global_transform * Vector3(0, .3 * sc, -9.0 * sc))


## nothing that small can hold it, turn it into poultry or make it dance
func put(s: String, dur: float) -> void:
	if s in ["burn", "bleed", "curse", "sunder", "mark", "wet", "chill"]:
		super(s, dur)


func poly(_dur: float) -> void:
	pass


func _physics_process(dt: float) -> void:
	if mdl == null or G.main == null or G.main.stopped():
		return
	dt *= G.ts
	if dt <= 0:
		return
	if dead:
		_down(dt)
		return
	var S = G.main.saga
	var u: float = S.clk
	var p := spot(way, u, S.high[way])
	var f := (spot(way, u + 2.0, S.high[way]) - p).normalized()
	vel = (p - global_position).limit_length(12.0 * dt) / dt
	global_position = p
	rotation = Vector3(-asin(f.y) * .8, atan2(f.x, f.z), sin(u * .1) * .08)
	deck.to(global_transform, dt)


func _process(dt: float) -> void:
	dt *= G.ts
	if dt <= 0 or mdl == null:
		return
	t += dt
	var far: float = global_position.distance_to(G.player.cam.global_position)
	visible = far < 1900.0
	if not visible:
		return
	flash = maxf(0, flash - dt * 5)
	mp("flash", Color(1, 1, 1, flash * .5))
	_swim_pose()
	if dead:
		return
	if far < 90.0 or deck == G.player.deck:
		for q in fins:
			var i: int = bi[q[1]]
			var x: Transform3D = sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse() * Transform3D(Basis(), q[2])
			q[0].transform = Transform3D(x.basis.orthonormalized(), x.origin * sc)
	sing -= dt
	if sing < 0:
		sing = randf_range(24, 50)
		if far < 320:
			_song(randf_range(.30, .42) / maxf(.6, mk[0]))
	if not G.net.client:
		hp = minf(maxhp, hp + dt * 4.0)
		tickd -= dt
		if tickd <= 0:
			tickd = .5
			if has("burn"):
				_ache(4.0)
			if venom > 0 and not dead:
				_ache(1.6 * venom)
				venom -= 1
			if has("bleed") and not dead:
				_ache(3.5)
	_bar()


func _song(pitch: float) -> void:
	Sfx.at("horn", mid(), 6, pitch)
	Sfx.at("choir", mid(), -4, pitch * 1.6)


func _swim_pose() -> void:
	var w: float = t * (.55 if not dead else .25) / sqrt(maxf(.4, mk[0]))
	var k := 1.0 if not dead else .35
	b("body", sin(w) * .05 * k); b("tail1", sin(w - .7) * .13 * k); b("tail2", sin(w - 1.4) * .22 * k); b("tail3", sin(w - 2.1) * .34 * k)
	for s in [["L", 1.0], ["R", -1.0]]:
		b("fin" + s[0], 0, 0, s[1] * (sin(w * .8) * .28 * k - .05 + (.5 if dead and lies < 0 else 0.0))); b("ftip" + s[0], 0, 0, s[1] * sin(w * .8 - .9) * .32 * k)


func _bar() -> void:
	super()
	if bar:
		bar.scale = Vector3.ONE * 7.0 * mk[0]
		bar.global_position = global_transform * Vector3(0, 4.6 * sc, 2.5 * sc)


func take(n: float, el_: String, el2: String, push: Vector3, who: int) -> void:
	if n > 12 and sing > 3.0:
		sing = 2.9
		_song(.5)
	super(n, el_, el2, Vector3.ZERO, who)


## it lets go of the wind
func die(n: float, el_: String) -> void:
	if dead:
		return
	dead = true
	G.net.tell_die(self, n, el_)
	if bar:
		bar.queue_free()
		bar = null
	G.creatures.erase(self)
	G.main.saga.whale_down(way)
	_song(.24)
	if _mine():
		G.tally.kills += 1
		G.add_xp(int(d.xp * mk[0]))
		G.quest_tick("slay", kind)
		G.quest_tick("element", el_)
		if by in [0, G.net.me]:
			G.player.on_kill(false)


func _mine() -> bool:
	return by == G.net.me or by == 0 or global_position.distance_to(G.player.global_position) < 200.0


func _down(dt: float) -> void:
	if lies >= 0:
		lies += dt
		if lies > 22.0 and deck.collision_layer == 1:
			deck.shut(false)
			for m in mats:
				m.set_shader_parameter("dissolve_col", Color("8ae8ff"))
			G.fx.burst(mid(), "light", 60, 9, .5, 2.4)
			var tw := create_tween()
			tw.tween_method(func(v): mp("dissolve", v), 0.0, 1.0, 2.2)
			tw.tween_callback(queue_free)
		return
	fall = minf(fall + dt * 5.0, 34.0)      # slowly at first. It takes a while to believe it
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var p := global_position + (f * 9.0 - Vector3(0, fall, 0)) * dt
	rotation.x = lerpf(rotation.x, .34, minf(1, dt * .5))
	rotation.z = lerpf(rotation.z, .5, minf(1, dt * .25))
	var T = G.terrain
	var land: float = maxf(T.h(clampf(p.x, -4090, 4090), clampf(p.z, -4090, 4090)), T.pond(p.x, p.z))
	if p.y < land + 1.5 * sc:
		p.y = land + 1.3 * sc
		lies = 0.0
		rotation.x = 0.0
		_crash(Vector3(p.x, land, p.z))
	global_position = p
	deck.to(global_transform, dt)


func _crash(p: Vector3) -> void:
	var T = G.terrain
	var wet: bool = T.pond(p.x, p.z) > T.h(p.x, p.z) + .5
	G.fx.shake(1.0, p)
	Sfx.at("boom_l", p, 10, .6)
	Sfx.at("rubble" if not wet else "splash", p, 10, .5)
	for i in 10:
		var a := i * TAU / 10
		G.fx.dust(T.surf(p + Vector3(cos(a), 0, sin(a)) * 8.0 * mk[0] + Vector3(0, 3, 0)), 7.0 * mk[0])
	G.fx.ring(p + Vector3(0, .4, 0), 26.0 * mk[0], "wind", .9)
	if not G.net.client:
		if not wet:
			T.crater(p, 12.0 * mk[0], 2.6 * mk[0])
		G.world.hurt(p + Vector3(0, 2, 0), 13.0 * mk[0], 400, "earth")
		for c in G.creatures.duplicate():
			if not c.dead and c.global_position.distance_to(p) < 12.0 * mk[0]:
				c.damage(220, "earth", (c.global_position - p).normalized() * 12 + Vector3(0, 9, 0))
	if _mine():
		var o := p + Vector3(0, 6.0 * mk[0], 0)
		for q in [["cloudpuff", 5], ["silverfin", 4], ["stormquartz", 2], ["starshard", 1]]:
			for i in maxi(1, int(q[1] * mk[0])):
				G.world.drop(q[0], o + G.disc(5.0))
		G.world.drop_gold(int(160 * mk[0]), o)
