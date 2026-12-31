extends Node3D
## Whose hand is on the wand? Your magic does real things. When you play online there is a second set
## of the same machinery for each friend: it replays what they cast, for show, and can hurt nothing.
const SHADE := preload("res://scripts/shade.gd")
var rng := RandomNumberGenerator.new()   # both computers start each spell from the same seed
var ghost := false       # true for a friend's replayed magic
var actor = null         # the friend it belongs to
var mag                  # this set's spell engine
var legs                 # this set's legends
var still_t              # land that can be looked at but not dug
var still_w              # a world that does not break
var own:
	get:
		return actor if actor != null else G.player
var ter:
	get:
		return still_t if ghost else G.terrain
var wor:
	get:
		return still_w if ghost else G.world


func _disc(r: float) -> Vector3:
	var a := rng.randf() * TAU
	return Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * r


## everything a spell might meet
func crowd() -> Array:
	return G.net.shades(actor) if ghost else G.creatures


func _spawn(k: String, p: Vector3, o := {}):
	if ghost:   # the real one arrives by itself
		var s := SHADE.new()
		s.pos = p
		return s
	if o.get("team", 0) == 1 and p.y - own.global_position.y < 6.0:
		p = footing(p)
	return G.main.spawn(k, p, o)


## where somebody called to p would stand. Up on a tower or a whale: not beyond the edge of it
func footing(p: Vector3) -> Vector3:
	var o: Vector3 = own.global_position
	var T = G.terrain
	if o.y > T.walk(o.x, o.z, o.y) + 1.5 and T.built(o, .5, 1.5) > -90.0:
		for i in 6:
			var q := o.lerp(Vector3(p.x, o.y, p.z), 1.0 - i * .19)
			var y: float = T.built(q, 1.6, 3.0)
			if y > -90.0:
				return Vector3(q.x, y, q.z)
		return o
	return Vector3(p.x, T.foot(p + Vector3(0, 1.5, 0), 4.0), p.z) if p.y < T.walk(p.x, p.z, p.y) + 5.0 else p


## what the wand is pointed at
## where a hand really is. s: "R" or "L"
func _hand_of(s := "R") -> Vector3:
	return (own.sk.global_transform * own.sk.get_bone_global_pose(own.sk.find_bone("hand" + s))).origin


func _hot():
	return mag.mark(own.aim_pos(), 4.0) if ghost else G.main.hot


func _near_me() -> bool:
	return own.global_position.distance_to(G.player.global_position) < 90.0


func _toast(s: String, c := Color.WHITE) -> void:
	if not ghost and actor == null:
		G.ui.toast(s, c)


func _shout(s: String, c := Color.WHITE) -> void:
	if actor != null and actor.fake:
		return
	if not ghost:
		G.ui.shout(s, c)
	elif own.global_position.distance_to(G.player.global_position) < 160.0:
		G.fx.text(own.mid() + Vector3(0, 2.2 * own.size, 0), s, c, 1.5)


func _mood(c: Color, a := .8, hold := 2.0) -> void:
	if not ghost or _near_me():
		G.fx.mood(c, a, hold)


func _flash(c: Color, a := .7) -> void:
	if not ghost or _near_me():
		G.fx.flash(c, a if not ghost else a * .7)


func _shake(a: float, p := Vector3.INF) -> void:
	G.fx.shake(a, own.global_position if ghost and p == Vector3.INF else p)


func _snd(n: String, v := 0.0, pitch := 1.0) -> void:
	if actor != null:
		Sfx.at(n, own.mid(), v + 3.0, pitch)
	else:
		Sfx.ui(n, v, pitch)


## a sound that goes on for as long as this is called
func _hum(key: String, n: String, v := 0.0, pitch := 1.0) -> void:
	Sfx.hum("%d_%s" % [get_instance_id(), key], n, v + (3.0 if ghost else 0.0), pitch, own.mid() if actor != null else null)


func _quest(k: String, w: String) -> void:
	if not ghost:
		G.quest_tick(k, w)


## slow motion would slow your friend down too, so it only happens when you play alone
func _slowmo(v: float) -> void:
	if not ghost and actor == null and (not G.net.live or v >= 1.0):
		G.main.slow = v
