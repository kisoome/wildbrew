extends Node3D
## A balloon with a basket you can stand in and a top you can stand on.
const DECK := preload("res://scripts/deck.gd")
const S := 1.5
var mdl: Node3D
var deck
var lamp: OmniLight3D
var up := 0.0            # how hard the burner is working
var t := 0.0


func _init() -> void:
	mdl = G.model("balloon")
	mdl.scale = Vector3.ONE * S
	add_child(mdl)
	deck = DECK.new()
	add_child(deck)
	deck.top_level = true
	deck.box(Vector3(1.75, .3, 1.75) * S, Transform3D(Basis(), Vector3(0, -.03, 0) * S))
	for i in 10:
		var a := i * TAU / 10
		deck.box(Vector3(.70, .86, .15) * S, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 1.0, .43, cos(a) * 1.0) * S))
	var q := PackedVector3Array()
	for r in [[.9, 4.2], [2.4, 5.6], [3.4, 7.6], [3.2, 9.6], [1.9, 11.0], [.3, 11.5]]:
		for i in 12:
			q.append(Vector3(cos(i * TAU / 12) * r[0], r[1], sin(i * TAU / 12) * r[0]) * S)
	deck.hull(q)
	lamp = OmniLight3D.new()
	lamp.light_color = Color("ffa050")
	lamp.omni_range = 11
	lamp.light_energy = 0.0
	lamp.position = Vector3(0, 3.2, 0) * S
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 120
	lamp.distance_fade_length = 40
	add_child(lamp)


## held: solid or not
func to(x: Transform3D, dt: float, held := true) -> void:
	t += dt
	global_transform = x
	deck.shut(held)
	deck.to(x, dt)
	lamp.light_energy = lerpf(lamp.light_energy, up * (1.6 + sin(t * 31.0) * .3 + sin(t * 17.0) * .3), minf(1, dt * 6))


## where somebody stands in it: 0 at the ropes, 1 opposite
func place(i: int) -> Vector3:
	return global_transform * (Vector3(-.52 if i == 0 else .52, .125, -.30 if i == 0 else .30) * S)
