extends Node3D
## What is left standing when somebody climbs out of a giant: it goes down on its face, and up in steam
const BULK := preload("res://scripts/bulk.gd")
var n: Node3D
var bk
var sc := 1.5
var t := 0.0
var back := false
var fall_ := 0.0
var mats := []


func start(body: Node3D, bulk, size: float, over := false) -> void:
	n = body
	bk = bulk
	sc = size
	back = over
	n.reparent(self)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var a = m.get_active_material(i)
			if a is ShaderMaterial:
				a = a.duplicate()
				m.set_surface_override_material(i, a)
				mats.append(a)
				a.set_shader_parameter("dissolve_col", Color.WHITE)
	Sfx.at("roar", n.global_position, 2, .5)


func _process(dt: float) -> void:
	dt *= G.ts
	var was := t
	t += dt
	var T := 1.35
	var p := n.global_position
	var gy: float = G.terrain.walk(p.x, p.z, p.y)
	fall_ = fall_ + 26.0 * dt if p.y > gy + .05 else 0.0
	n.global_position.y = maxf(gy, p.y - fall_ * dt) if p.y > gy else move_toward(p.y, gy, dt * 16)
	var f := Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * (-1.0 if back else 1.0)
	n.rotation.x = lerpf(n.rotation.x, 0.0, minf(1, dt * 6))
	n.rotation.z = lerpf(n.rotation.z, 0.0, minf(1, dt * 6))
	bk.walk(dt, 0.0, 0)
	bk.fall(clampf(t / T, 0, 1), back)
	bk.quick = 15.0
	bk.fly = false
	bk.settle(dt)
	if was < T and t >= T:
		for k in [3.0, 7.0]:
			G.fx.dust(G.terrain.surf(p + f * k * sc), 3.0 * sc)
		G.fx.shake(.6, p)
		Sfx.at("boom_m", p, 3, .7)
	if randf() < dt * 26:
		G.fx.puffs(p + f * randf_range(-.5, 9.5) * sc * clampf(t / T, 0, 1) + Vector3(randf_range(-1, 1), lerpf(8.0, .8, clampf(t / T, 0, 1)) * randf(), randf_range(-1, 1)) * sc, 1.3 * sc, "wind", 3, 1.6, Color.WHITE, 1.0, -1.0)
	var u := clampf((t - T - 1.2) / 3.0, 0, 1)
	for a in mats:
		a.set_shader_parameter("dissolve", u)
	if u >= 1.0:
		queue_free()
