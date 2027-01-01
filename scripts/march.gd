extends Node3D
## Where the giants of the walled island come from, and where they may go: the fields outside the walls, and whatever lies
## behind the one gate that no longer stands. At night most of them stop where they are and sleep on their feet.
const MIX := [["gawker", 50], ["bolter", 18], ["leaper", 13], ["creeper", 10], ["pitcher", 9]]
const MOST := 11
var I: Dictionary
var C := Vector3.ZERO
var R1 := 0.0
var R2 := 0.0
var t := 0.0
var all := []


func _ready() -> void:
	I = G.terrain.info.get("isle", {})
	if I.size() > 0:
		C = Vector3(I.at[0], 0, I.at[1])
		R1 = float(I.rings[0][0])
		R2 = float(I.rings[1][0])


## may one of them stand here?
func open(p: Vector3) -> bool:
	if I.is_empty() or p.y < 1.0 or p.y > 130.0 or absf(p.x) > 1750 or p.z < 4650 or p.z > 8050:
		return false
	var q := Vector2(p.x - C.x, p.z - C.z)
	var r := q.length()
	var s := Vector2(q.x, q.y - R1).length()      # from the middle of the lost town
	if s < 100.0:
		return true
	if r > R1 + 45.0:
		for i in 4:      # nor in the other three gate towns
			if i != 2 and q.distance_to(Vector2(sin(i * PI * .5), -cos(i * PI * .5)) * R1) < 175.0:
				return false
		return s > 135.0
	return r > R2 + 60.0 and r < R1 - 40.0 and q.y > r * .55 and q.distance_to(Vector2(0, R2)) > 175.0


func _process(dt: float) -> void:
	if I.is_empty() or G.net.client or G.duel.on or not G.rules.mobs:
		return
	t -= dt * G.ts
	if t > 0:
		return
	t = 1.6
	all = all.filter(func(c): return is_instance_valid(c) and not c.dead)
	for c in all.duplicate():
		if G.net.gap(c.global_position) > 430.0:
			all.erase(c)
			G.creatures.erase(c)
			c.queue_free()
	var pl: Vector3 = G.net.folk().pick_random().global_position
	if absf(pl.x - C.x) > 2000 or absf(pl.z - C.z) > 2200 or pl.y > 700.0:
		return
	if all.size() >= MOST + 3 * (G.net.folk().size() - 1):
		return
	for i in 6:
		var a := randf() * TAU
		var p: Vector3 = G.terrain.at(pl + Vector3(cos(a), 0, sin(a)) * randf_range(120.0, 300.0))
		if not open(p) or G.terrain.normal(p.x, p.z).y < .82 or G.terrain.pond(p.x, p.z) > p.y + 1.0 or G.net.gap(p) < 100.0:
			continue
		if all.any(func(c): return c.global_position.distance_to(p) < 45.0):
			continue
		if not G.life._clear(p) or G.world.push_out(p, 2.5).distance_to(p) > .05 or not unseen(p):
			continue
		birth(p)
		return


func unseen(p: Vector3) -> bool:
	for f in G.net.folk():
		var to: Vector3 = p + Vector3(0, 6, 0) - f.global_position
		if to.length() < 260.0 and to.normalized().dot(f.facing()) > .45:
			var eye: Vector3 = f.global_position + Vector3(0, 2, 0)
			if f.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + to, 1)).is_empty() and G.terrain.ray(eye, to.normalized(), to.length()).distance_to(eye + to) < 2.0:
				return false
	return true


func birth(p: Vector3, k := "") -> Node3D:
	if k == "":
		var n := randi() % 100
		for m in MIX:
			n -= int(m[1])
			if n < 0:
				k = m[0]
				break
	var s := clampf(.45 + pow(randf(), 1.5) * 1.05, .45, 1.5) * (.7 if k == "creeper" else 1.0)
	var c = G.main.spawn(k, p, {"scale": s})
	c.keep = true
	c.rotation.y = randf() * TAU
	c.doze = 1.0 if G.main.is_night() else 0.0
	all.append(c)
	return c
