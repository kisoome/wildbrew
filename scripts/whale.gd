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
var hide_ := []           # her own skin, a piece for every bone: that is what one stands on
static var _parts := {}      # the same for all of them; each has its own size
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
	if _parts.is_empty():
		_skin()
	var big := Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO)
	for how in _parts:
		var c := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(big * (_parts[how][1] as PackedVector3Array))
		c.shape = sh
		deck.add_child(c)
		hide_.append([c, _parts[how][0]])


## every triangle of her, sorted by the bones that carry it.
func _skin() -> void:
	_parts = {}
	for mi in mdl.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue
		for sf in mi.mesh.get_surface_count():
			var A: Array = mi.mesh.surface_get_arrays(sf)
			var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
			var B: PackedInt32Array = A[Mesh.ARRAY_BONES]
			var W: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]
			var n: int = B.size() / V.size()
			for f in range(0, I.size(), 3):
				var much := {}
				for k in 3:
					for e in n:
						var o: int = I[f + k] * n + e
						much[B[o]] = much.get(B[o], 0.0) + W[o]
				var all := 0.0      # in sixths: whatever hangs on the same bones equally much is one piece
				var mix := []
				for k in much:
					var w6 := roundi(much[k] * 2.0)
					if w6 > 0:
						mix.append([k, w6])
						all += w6
				mix.sort()
				var key := str(mix)
				if not _parts.has(key):
					var bones := []
					for m in mix:
						var nm: String = mi.skin.get_bind_name(m[0])
						bones.append([sk.find_bone(nm) if nm != "" else mi.skin.get_bind_bone(m[0]), m[1] / all])
					_parts[key] = [bones, PackedVector3Array()]
				var F: PackedVector3Array = _parts[key][1]
				for k in 3:
					F.append(V[I[f + k]])
				_parts[key][1] = F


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
	if far < 50.0 or deck == G.player.deck or far < 160.0 and Engine.get_process_frames() % 6 == way % 6:
		for q in hide_:
			var bs := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
			var o := Vector3.ZERO
			for e in q[1]:      # between two bones it goes halfway with each, as the skin does
				var x: Transform3D = sk.get_bone_global_pose(e[0]) * sk.get_bone_global_rest(e[0]).affine_inverse()
				bs.x += x.basis.x * e[1]; bs.y += x.basis.y * e[1]; bs.z += x.basis.z * e[1]
				o += x.origin * e[1]
			q[0].transform = Transform3D(bs.orthonormalized(), o * sc)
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
	var land: float = maxf(T.h(clampf(p.x, -4090, 4090), clampf(p.z, -4090, 8180)), T.pond(p.x, p.z))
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
				c._mishap(220, "earth", (c.global_position - p).normalized() * 12 + Vector3(0, 9, 0))
	if _mine():
		var o := p + Vector3(0, 6.0 * mk[0], 0)
		for q in [["cloudpuff", 5], ["silverfin", 4], ["stormquartz", 2], ["starshard", 1]]:
			for i in maxi(1, int(q[1] * mk[0])):
				G.world.drop(q[0], o + G.disc(5.0))
		G.world.drop_gold(int(160 * mk[0]), o)
