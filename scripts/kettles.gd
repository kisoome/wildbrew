extends Node3D
## Cauldrons. A few have always stood where people live; the rest you carry about and set down. One of those burns for
## five minutes. Then it goes cold and stays where it is, until somebody throws a bit of fire at it.
const BURN := 300.0
const NEAR := 3.8
const TOWNS := ["village", "amberfield", "mossbeck", "frosthollow", "oasis", "saltmarrow", "windwhistle", "stilts", "igloos", "tribe", "bazaar", "stable", "docks", "inn_west", "inn_south", "inn_north", "inn_east", "inn_dune", "capital"]
var W
var always := []     # where the ones stand that never go out
var fixed := []
var list := []       # {id, p, ry, left, n, pot, goo, fire, lamp, e}
var tick := 0.0


func setup(w) -> void:
	W = w
	always.append(W.cauldron.position)
	for n in TOWNS:
		var c: Vector3 = W.city if n == "capital" else W.spots.get(n, Vector3.INF)
		if c == Vector3.INF:
			continue
		for k in 90:
			var r := (7.0 if n != "capital" else 12.0) + k * .28
			var p: Vector3 = G.terrain.at(c + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * r)
			if p.y < .8 or G.terrain.normal(p.x, p.z).y < .93 or G.terrain.pond(p.x, p.z) > p.y - .1 or G.terrain.dist_path(p) < 2.5 or W.push_out(p, 1.7).distance_to(p) > .05 or W.B.list.any(func(b): return b.p.distance_to(p) < b.r + 2.0):
				continue
			var q := _make(p, k * 1.3)
			q["e"] = W.solid(p, .7, 1.4)
			q["a"] = always.size()
			fixed.append(q)
			always.append(p)
			break


func _make(p: Vector3, ry: float) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	n.rotation.y = ry
	var f: Node3D = G.model("campfire")
	n.add_child(f)
	f.scale = Vector3(.95, .8, .95)
	var pot: Node3D = G.model("cauldron")
	n.add_child(pot)
	pot.position.y = .34
	pot.scale = Vector3.ONE * .9
	var goo := []      # what shines, and stops shining when it goes cold
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.get_surface_override_material(i) == G.kind_mat("glow"):
				goo.append([m, i])
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffa050")
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, .9, 0)
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 60.0
	n.add_child(lamp)
	return {"n": n, "goo": goo, "lamp": lamp, "fire": null, "lit": null, "p": p}


## how much of the fire is left, 0 to 1
func _burn(q: Dictionary, k: float) -> void:
	var on := k > 0.0
	if on != q.lit:
		q.lit = on
		var cold: Material = G.kind_mat("shiny")
		for g in q.goo:
			g[0].set_surface_override_material(g[1], G.kind_mat("glow") if on else cold)
		if on and q.fire == null and q.p.distance_to(G.player.global_position if G.player else Vector3.ZERO) < 400.0:
			q.fire = G.fx.flames(q.p + Vector3(0, .12, 0), .42)
			q.fire.lifetime = .26      # under the pot, not through it
		if q.fire:
			q.fire.emitting = on
	q.lamp.light_energy = (.55 + .12 * sin(G.now * 11.0 + q.p.x) + .08 * sin(G.now * 17.3)) * clampf(k * 6.0, .35, 1.0) if on else 0.0
	if q.fire and on:
		q.fire.amount_ratio = clampf(k * 6.0, .3, 1.0)


func _process(dt: float) -> void:
	if G.player == null:
		return
	tick -= dt
	var look := tick <= 0
	if look:
		tick = .5
		for q in fixed:
			var d: float = q.p.distance_to(G.player.global_position)
			if q.fire == null and d < 120.0 or q.lit == null:
				_burn(q, 1.0)
			if q.fire:
				q.fire.visible = d < 150.0
			if d < 500.0 and _sink(q.n, q.a, q.e):
				q.p = always[q.a]
				if q.fire:
					q.fire.global_position = q.p + Vector3(0, .12, 0)
		_sink(W.cauldron, 0, W.cauldron.get_meta("e"))
	for q in list:
		var was: float = q.left
		q.left = maxf(0.0, q.left - dt)
		if was > 0 and q.left <= 0:
			G.fx.puffs(q.p + Vector3(0, .5, 0), .5, "wind", 8, 1.6, Color(.45, .44, .5), 1.4, .0)
			Sfx.at("hiss", q.p, -6, .8)
			if G.player.global_position.distance_to(q.p) < 25.0:
				G.ui.toast("The fire under the cauldron went out. A fire spell lights it again", Color("ffd0a0"))
		_burn(q, q.left / BURN)
		if look and G.player.global_position.distance_to(q.p) < 160.0:
			var y: float = G.terrain.under(q.p.x, q.p.z, q.p.y + .6)
			if q.p.y > y + .1:
				y = maxf(y, G.terrain.built(q.p, .3, .5))
			if absf(y - q.p.y) > .1:
				q.p.y = y
				q.e.p = q.p
				q.n.create_tween().tween_property(q.n, "position:y", y, .3).set_ease(Tween.EASE_IN)
				if q.fire:
					q.fire.global_position = q.p + Vector3(0, .16, 0)


## the ground went, or came back: those that always stand there stand on what there is
func _sink(n: Node3D, i: int, e: Dictionary) -> bool:
	var p: Vector3 = always[i]
	var y: float = G.terrain.h(p.x, p.z)
	if absf(y - p.y) < .1:
		return false
	always[i].y = y
	e.p = always[i]
	n.create_tween().tween_property(n, "position:y", y, clampf(sqrt(absf(p.y - y) / 11.0), .2, 2.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return true


## --------------------------------------------------------- brewing
## 2: a hot one is within reach. 1: only a cold one. 0: none
func near(p: Vector3, r := NEAR) -> int:
	for a in always:
		if a.distance_to(p) < r:
			return 2
	var best := 0
	for q in list:
		if q.p.distance_to(p) < r:
			best = maxi(best, 2 if q.left > 0 else 1)
	return best


func spot(p: Vector3) -> Vector3:
	var o: Vector3 = always[0]
	for a in always + list.map(func(q): return q.p):
		if a.distance_to(p) < o.distance_to(p):
			o = a
	return o


## --------------------------------------------------------- setting one down
func set_down() -> bool:
	var P = G.player
	if G.sandbox or P.dead or G.duel.on and (G.duel.wv or G.duel.phase != "wilds"):
		return false
	if G.kettles < 1:
		G.ui.toast("You have no cauldron to set down. Mogwort sells them", Color("ffb0a0"), "deny")
		return false
	var f: Vector3 = P.facing() * Vector3(1, 0, 1)
	for a in [0.0, .6, -.6, 1.3, -1.3, 2.2, -2.2, PI]:
		var p: Vector3 = P.global_position + f.normalized().rotated(Vector3.UP, a) * 1.9
		p.y = G.terrain.under(p.x, p.z, P.global_position.y + 1.2)
		p.y = maxf(p.y, G.terrain.built(Vector3(p.x, P.global_position.y, p.z), 1.2, 1.6))      # up on a tower, too
		if G.terrain.deck_on:      # (not on anything that flies off with it)
			continue
		if absf(p.y - P.global_position.y) > 1.6 or G.terrain.pond(p.x, p.z, p.y) > p.y + .1 or p.y < .15 or W.in_lava(p) or W.push_out(p, .7).distance_to(p) > .05:
			continue
		G.kettles -= 1
		var w := [randi() % 1000000000, p, atan2(f.x, f.z), BURN]
		G.net.tell("pot", ["put", w])
		_put(w, true)
		G.changed.emit()
		keep()
		return true
	G.ui.toast("No room for a cauldron here", Color("ffb0a0"), "deny")
	return false


func _put(w: Array, new_ := false) -> void:
	if list.any(func(q): return q.id == int(w[0])):
		return
	var q := _make(w[1], w[2])
	q["id"] = int(w[0])
	q["ry"] = float(w[2])
	q["left"] = float(w[3])
	q["e"] = W.solid(w[1], .65, 1.3)
	list.append(q)
	_burn(q, q.left / BURN)
	if new_:
		q.n.scale = Vector3.ONE * .2
		q.n.create_tween().tween_property(q.n, "scale", Vector3.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		G.fx.dust(q.p, 1.0)
		G.fx.burst(q.p + Vector3(0, .5, 0), "fire", 20, 4, .22, .7)
		Sfx.at("boom_s", q.p, -10, 1.5)
		Sfx.at("fire", q.p, -6)


## fire, from anybody's spell
func hurt(p: Vector3, r: float) -> void:
	for q in list:
		if q.p.distance_to(p) < r + 1.3:
			if q.left <= 0:
				G.fx.burst(q.p + Vector3(0, .4, 0), "fire", 30, 5, .28, .8)
				Sfx.at("fire", q.p, -2)
				if G.player.global_position.distance_to(q.p) < 25.0:
					G.ui.toast("The cauldron is burning again", Color("ffc080"))
			q.left = BURN


## --------------------------------------------------------- yours, everybody's
func say() -> Array:
	return list.map(func(q): return [q.id, q.p, q.ry, q.left])


func hear(a: Array) -> void:
	if a.size() != 2 or not a[1] is Array:
		return
	if a[0] == "put":
		if _sound(a[1]):
			_put(a[1], true)
	elif a[0] == "all" and G.net.from == 1:
		clear()
		for w in a[1]:
			if w is Array and _sound(w):
				_put(w)


func _sound(w: Array) -> bool:
	return w.size() == 4 and w[0] is int and w[1] is Vector3 and w[1].is_finite() and w[2] is float and is_finite(w[2]) and w[3] is float and w[3] >= 0.0 and w[3] <= BURN


func clear() -> void:
	for q in list:
		q.e.on = false
		q.n.queue_free()
		if q.fire:
			q.fire.queue_free()
	list.clear()


## into your own save, as numbers
func keep() -> void:
	if not (G.net.client or G.sandbox or G.duel.on):
		G.spots = list.map(func(q): return [q.id, q.p.x, q.p.y, q.p.z, q.ry, q.left])


## and out of it: somebody has just come into this world, or home from a match
func restore() -> void:
	clear()
	if G.net.client or G.sandbox or G.duel.on:
		return
	for w in G.spots:
		_put([int(w[0]), Vector3(w[1], w[2], w[3]), float(w[4]), clampf(float(w[5]), 0.0, BURN)])
	G.net.tell("pot", ["all", say()])
