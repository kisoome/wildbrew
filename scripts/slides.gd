extends Node3D
## Snow that has been lying there for a long time, until somebody shouted. It starts as a crack across the slope, picks up speed and
## everything in its way, and stops where the ground is flat enough to be sorry.
const N := 56            # clouds of it
const M := 40            # and lumps
const LONG := 62.0       # from the front to the last of it
var on := []             # {pts, len, W, s, v, t, seed, mine, ...}
var quiet := 0.0         # until when the snow has had enough
var ask := 12.0
var spent := []          # where it has come down already: [where, when it will be back]
var rng := RandomNumberGenerator.new()


## something loud happened at p. l: how loud, about as far as it would break a wall
func bang(p: Vector3, l: float) -> void:
	if l < 4.0 or G.now < quiet or not on.is_empty() or G.duel != null and G.duel.on and l < 9.0:
		return
	if not _white(p) and not _white(p + Vector3(18, 0, 0)) and not _white(p - Vector3(18, 0, 0)):
		return
	if randf() > clampf(l / 13.0, .25, .95):
		quiet = G.now + 1.2
		return
	var way := _find(p, 16.0 + l * 3.0)
	if way.is_empty():
		quiet = G.now + 1.5
		return
	go(way, clampf(11.0 + l * .7, 13.0, 24.0))


func _white(p: Vector3) -> bool:
	return absf(p.x) < 4080 and absf(p.z) < 4080 and G.terrain.snowy(p.x, p.z)


## a steep white place not too far off, and the way down from it
func _find(p: Vector3, r: float) -> PackedVector3Array:
	var T = G.terrain
	var best := PackedVector3Array()
	var most := 24.0
	for i in 14:
		var a := i * 2.4
		var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * r * sqrt(i / 14.0)
		if not _white(q) or T.h(q.x, q.z) < T.h(p.x, p.z) - 12.0:
			continue
		var l := path(q)
		if l.size() > 9 and l[0].y - l[-1].y > most:
			most = l[0].y - l[-1].y
			best = l
	for e in spent:
		if not best.is_empty() and e[1] > G.now and e[0].distance_to(best[0]) < 60.0:
			return PackedVector3Array()
	return best


## downhill, and a little further
func path(q: Vector3) -> PackedVector3Array:
	var T = G.terrain
	var out := PackedVector3Array()
	var d := Vector3.ZERO
	var flat := 0
	for i in 110:
		q.y = T.h(q.x, q.z)
		var g := Vector3(T.h(q.x - 5, q.z) - T.h(q.x + 5, q.z), 0, T.h(q.x, q.z - 5) - T.h(q.x, q.z + 5)) / 10.0      # which way is down, and how steeply
		if i == 0 and (g.length() < .50 or g.length() > 2.6):
			return out
		if d != Vector3.ZERO and g.dot(d) < .12:
			flat += 1
		else:
			flat = 0
		if flat > 7 or T.pond(q.x, q.z) > q.y or not _white(q) and i > 3 and flat > 2:
			break
		out.append(q)
		d = (d * 1.4 + g).normalized() if (d * 1.4 + g).length() > .01 else d
		q += d * 4.0
	return out


## everybody sees the same one
func go(way: PackedVector3Array, W: float) -> void:
	var sd := randi() % 9999
	G.net.tell("slide", [way, W, sd])
	begin(way, W, sd, true)


func begin(way: PackedVector3Array, W: float, sd: int, mine: bool) -> void:
	quiet = G.now + 45.0
	spent = spent.filter(func(e): return e[1] > G.now)
	spent.append([way[0], G.now + 240.0])
	var S := {"pts": way, "len": (way.size() - 1) * 4.0, "W": W, "s": 4.0, "v": 2.0, "t": 0.0, "mine": mine, "bite": 0.0, "snd": 0.0, "broke": -20.0, "end": -1.0, "bits": []}
	rng.seed = sd
	var white: ShaderMaterial = G.shader_mat("cloud", {"roam": 0.0, "fray": 2.5, "paint": Color(.93, .96, 1.0, .85)}).duplicate()
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = G.mesh("cloud_%d" % (k * 2)).duplicate()
		for i in mm.mesh.get_surface_count():
			mm.mesh.surface_set_material(i, white)
		mm.instance_count = N / 2 + M / 2
		var q := MultiMeshInstance3D.new()
		q.multimesh = mm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.extra_cull_margin = 2000
		add_child(q)
		S["mm%d" % k] = q
	for i in N + M:
		var lump := i >= N
		# how far behind the front, across, size, turn, how fast it turns
		S.bits.append([pow(rng.randf(), 1.6) * (LONG if not lump else 20.0) - (3.0 if lump else 0.0), rng.randf_range(-1, 1), rng.randf_range(4.5, 11.0) if not lump else rng.randf_range(.7, 2.1), rng.randf() * TAU, rng.randf_range(1.5, 4.5), rng.randf()])
	on.append(S)
	# the crack
	var p := way[0]
	var side := (way[2] - way[0]).normalized().cross(Vector3.UP)
	for i in 7:
		G.fx.dust(p + side * (i - 3) * W * .18, 3)
	Sfx.at("ice", p, 8, .45)
	Sfx.at("boom_l", p, 8, .6)
	if p.distance_to(G.player.global_position) < 160.0:
		G.ui.toast("Avalanche!", Color("dff0ff"))


func at(S: Dictionary, s: float) -> Vector3:
	var x := clampf(s / 4.0, 0.0, S.pts.size() - 1.001)
	return S.pts[int(x)].lerp(S.pts[int(x) + 1], x - int(x))


func along(S: Dictionary, s: float) -> Vector3:
	return (at(S, s + 5.0) - at(S, s - 5.0)).normalized()


func _process(dt0: float) -> void:
	var dt: float = dt0 * G.ts
	if G.player == null:
		return
	_of_itself(dt)
	for i in range(on.size() - 1, -1, -1):
		if _run(on[i], dt):
			for k in 2:
				on[i]["mm%d" % k].queue_free()
			on.remove_at(i)


## now and then nobody has to shout, most often while it snows
func _of_itself(dt: float) -> void:
	ask -= dt
	if ask > 0 or G.test or G.shot or G.net.me != 1 and G.net.live or G.duel != null and G.duel.on:
		return
	ask = 20.0
	var p: Vector3 = G.player.global_position
	if G.now < quiet or not on.is_empty() or not _white(p) or randf() > (.10 if G.main.sky.wx.base.snow > .2 else .03):
		return
	for e in G.world.B.list:      # it would be a shame about the houses
		if e.p.distance_to(p) < 170.0:
			return
	var a := randf() * TAU
	var way := _find(p + Vector3(cos(a), 0, sin(a)) * 60.0, 55.0)
	if not way.is_empty():
		go(way, randf_range(14, 22))


func _run(S: Dictionary, dt: float) -> bool:
	S.t += dt
	var d := along(S, S.s)
	if S.end < 0:
		var steep := -d.y
		S.v = clampf(S.v + (30.0 * steep + 2.0 - S.v * .28) * dt, 2.0, 34.0)
		S.s += S.v * dt
		if S.s >= S.len - 1.0:
			S.end = S.t
			_heap(S)
	else:
		S.v = move_toward(S.v, 0.0, dt * 22.0)
	var late: float = 0.0 if S.end < 0 else S.t - S.end
	var front := at(S, S.s)
	var big: float = smoothstep(0.0, 45.0, S.s)
	# ---- how it looks
	for i in N + M:
		var b: Array = S.bits[i]
		var lump := i >= N
		var back: float = b[0] * (.25 + .75 * big)
		var s: float = S.s - back
		var q := at(S, maxf(s, 0.0))
		var e := along(S, maxf(s, 1.0))
		var side := e.cross(Vector3.UP).normalized()
		var w: float = S.W * (.42 + .30 * big) * (1.0 - .25 * absf(back) / LONG)
		q += side * b[1] * w * (1.0 - .35 * float(back < 6.0) * absf(b[1]))
		q.y = G.terrain.h(q.x, q.z)
		var z: float = b[2] * (.35 + .65 * big)
		var u := clampf(back / LONG, 0.0, 1.0)
		if lump:
			q.y += z * .3 + absf(sin(S.t * b[4] * 1.4 + b[3])) * (1.0 + 2.2 * b[5]) * minf(1.0, S.v / 12.0)
			z *= 1.0 - smoothstep(2.0, 5.0, late - b[5])
		else:
			q.y += z * (.16 + .5 * u) + late * 1.1      # what is behind the front is only powder, and hangs in the air
			z *= (1.0 + u * .9 + late * .12) * (1.0 - smoothstep(.55, 1.0, u)) * (1.0 - smoothstep(.8, 4.2, late + b[5]))
		if s < 0.0:
			z = 0.0
		var mm: MultiMesh = S["mm%d" % (i % 2)].multimesh
		var turn := Basis(side, -S.t * b[4] * (.45 if not lump else 1.6) * minf(1.0, S.v / 9.0)) * Basis(Vector3.UP, b[3])
		mm.set_instance_transform(i / 2, Transform3D(turn * Basis.from_scale(Vector3.ONE * maxf(z, .001) / mm.mesh.get_aabb().size), q))
		mm.set_instance_custom_data(i / 2, Color(0, 0, 0, 0))
	# ---- how it sounds
	var P = G.player
	var far: float = P.global_position.distance_to(front)
	S.snd -= dt
	if S.snd <= 0 and late < 1.2:
		S.snd = .28
		Sfx.at("rubble", front, 6 + 5 * big, .42 + randf() * .1)
		if randf() < .5:
			Sfx.at("earth", front, 5 + 4 * big, .5)
	if far < 130.0 and late < 1.0:
		G.fx.shake(.30 * big * (1.0 - far / 130.0), front)
	# ---- and what it does
	if late > .6:
		return late > 6.0
	S.bite -= dt
	if S.bite <= 0:
		S.bite = .22
		_grab(S, P, big)
		if S.mine:
			var Lg = G.main.legends
			var hit: Dictionary = Lg.S("ice", 16.0)
			for k in 3:
				var q := at(S, S.s - 3.0 - k * 8.0)
				for c in G.magic.foes(q, S.W * .62):
					if c != P and c.kind != "player" and c.global_position.y < G.terrain.h(c.global_position.x, c.global_position.z) + 5.0:
						G.magic.strike(c, hit if not c.kind in G.NPC else hit.merged({"npc": true}), .5 + .5 * big, (d * S.v * .7 + Vector3(0, 3, 0)), true)
	if S.mine and S.s - S.broke > 7.0:
		S.broke = S.s
		G.world.hurt(front + Vector3(0, 1, 0), S.W * .5, 60.0 + 120.0 * big, "ice", d * S.v)
		G.terrain.daub(front, S.W * .6, 1, .3)
	return false


## caught in it: along you go
func _grab(S: Dictionary, P, big: float) -> void:
	if P.dead:
		return
	var p: Vector3 = P.global_position
	if p.y > G.terrain.h(p.x, p.z) + 4.5 * maxf(1.0, P.size):
		return
	for k in 7:
		var s: float = S.s - 1.0 - k * 4.5
		if s < 0:
			break
		var q := at(S, s)
		if Vector2(q.x - p.x, q.z - p.z).length() < S.W * .5 * (.6 + .4 * big):
			var e := along(S, s)
			var most: float = G.max_hp() * .55      # it is a bad day, not the last one
			var n := minf(3.0 + 4.0 * big, most - S.get("cost", 0.0))
			if n > .5:
				S["cost"] = S.get("cost", 0.0) + n
				P.damage(n, "ice", Vector3.ZERO, k > 0)
			P.shoved(e * S.v * .85 + Vector3(0, 3.5, 0))
			return


## what is left of it: a long white heap at the bottom
func _heap(S: Dictionary) -> void:
	var e := along(S, S.len - 4.0)
	var p := at(S, S.len - 1.0)
	Sfx.at("boom_l", p, 8, .5)
	Sfx.at("earth", p, 8, .7)
	for i in 5:
		G.fx.dust(p + Vector3(G.to(S.W * .5), 0, G.to(S.W * .5)), 5)
	if not S.mine:
		return
	for k in 4:
		var q := at(S, S.len - 2.0 - k * 7.0)
		G.terrain.raise(q, S.W * (.62 - .07 * k), minf(3.4, S.len * .022) * (1.0 - .2 * k), 0.0, 1.5)
		G.terrain.daub(q, S.W * .75, 1, .4)
