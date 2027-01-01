extends Node3D
## They sit in certain tussocks and certain trees, sing when it is dark and dry, and fall silent when somebody comes too close. No tussock, no cricket.
const SQ := 30.0
const HEAR := 34.0
const LANDS := ["meadow", "forest", "lake", "autumn", "jungle", "swamp", "canyon"]
var on := {}             # square -> {"p", "tree", "pl", "hush"}
var gone := {}           # squares where there is nothing left to sit on
var t := 0.0


func reset() -> void:
	for q in on.values():
		q.pl.queue_free()
	on.clear()
	gone.clear()


func _process(dt: float) -> void:
	if G.player == null or G.world == null or not Sfx.lib.has("cricket"):
		return
	var P: Vector3 = G.player.global_position
	for k in on.keys():
		var q: Dictionary = on[k]
		var d: float = P.distance_to(q.p)
		if d < 3.4:
			q.hush = randf_range(3.0, 6.0)
		q.hush -= dt
		var goal := 0.0 if q.hush > 0 or q.bye else 1.0
		q.v = move_toward(q.v, goal, dt * (5.0 if goal < q.v else .8))
		q.pl.volume_db = linear_to_db(maxf(q.v * q.loud, .0005))
		if q.bye and q.v <= 0:
			q.pl.queue_free()
			on.erase(k)
	t -= dt
	if t > 0:
		return
	t = .6
	var sing: bool = G.main.is_night() and G.main.sky.storm < .25 and not (G.test and not G.folk_on)
	for k in on:
		var q: Dictionary = on[k]
		if not _sits(q):
			gone[k] = true
			q.bye = true
		elif not sing or P.distance_to(q.p) > HEAR + 14.0:
			q.bye = true
	if not sing:
		return
	var c := Vector2i(floori(P.x / SQ), floori(P.z / SQ))
	for z in range(-2, 3):
		for x in range(-2, 3):
			var k := c + Vector2i(x, z)
			if on.has(k) or gone.has(k) or on.size() >= 7:
				continue
			var h := hash("%d,%d" % [k.x, k.y])
			if h % 100 > 34:
				continue
			var p: Vector3 = G.terrain.at(Vector3((k.x + .15 + (h / 100 % 70) / 100.0) * SQ, 0, (k.y + .15 + (h / 7000 % 70) / 100.0) * SQ))
			if p.distance_to(P) > HEAR:
				continue
			var q := {"p": p, "tree": null, "hush": 0.0, "bye": false, "v": 0.0, "loud": .55 + (h / 11 % 40) / 100.0}
			if h % 2 == 0:
				for e in G.world.near(p, 11.0):
					if e.on and e.k in G.world.TREE and float(G.world.TREE[e.k][4]) == 1 and not e.k.begins_with("crag") and not e.k.begins_with("redrock") and not e.k.begins_with("cactus"):
						q.tree = e
						q.p = e.p + Vector3(0, 2.6, 0)
						break
			if not _sits(q) or not G.terrain.biome_at(p.x, p.z) in LANDS:
				gone[k] = true
				continue
			var pl := AudioStreamPlayer3D.new()
			pl.stream = Sfx._loop(Sfx.lib["cricket"][h / 13 % Sfx.lib["cricket"].size()])
			pl.bus = "Nature"
			pl.unit_size = 3.2
			pl.max_distance = HEAR + 8.0
			pl.attenuation_filter_cutoff_hz = 9000
			pl.pitch_scale = .92 + (h / 17 % 16) / 100.0
			pl.volume_db = -60
			add_child(pl)
			pl.global_position = q.p
			pl.play(randf() * 5.0)
			q["pl"] = pl
			on[k] = q


## is what it sits on still there, and not on fire?
func _sits(q: Dictionary) -> bool:
	var T = G.terrain
	if q.tree != null:
		return q.tree.on and q.tree.get("ch", 0.0) < .15 and not q.tree.has("burn")
	var o: int = (clampi(roundi(q.p.z + T.H), 0, T.N - 1) * T.N + clampi(roundi(q.p.x + T.H), 0, T.N - 1)) * 4
	return T.grass(q.p.x, q.p.z) > .35 and T.dug_at(q.p) < .5 and maxi(T.paint[o], maxi(T.paint[o + 1], T.paint[o + 2])) < 60 and T.pond(q.p.x, q.p.z) < q.p.y
