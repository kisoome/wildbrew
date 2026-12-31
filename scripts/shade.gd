extends RefCounted
## Stands in for a creature (or for you) in front of a friend's replayed spells.
## It can be seen, chased and bumped into, but nothing done to it reaches the real one.
var n = null             # the real one, or nothing at all
var pos := Vector3.ZERO
var st := {}
var v_ := Vector3.ZERO
var own_ := 0
var elite := false
var keep := true
var nid := 0
var vel: Vector3:
	get:
		return _gv()
	set(v):
		_sv(v)
var air := false
var wind := 0.0
var think := 0.0
var lost := 0.0
var cd := 0.0
var life := -1.0
var scared := 0.0
var home := Vector3.ZERO
var tgt = null
var alt = null
var guard = null
var friend := false
var team := 0
var rotation := Vector3.ZERO
var scale := Vector3.ONE
var hp := 1.0
var maxhp := 1.0
var dead: bool:
	get:
		return n != null and (not is_instance_valid(n) or n.dead)
var global_position: Vector3:
	get:
		if n != null and is_instance_valid(n):
			pos = n.global_position
		return pos
	set(v):
		_sp(v)
var rad: float:
	get:
		if _ok() and n.kind == "player" and n.steed != null and n.steed.on():
			return maxf(n.rad, n.steed.bulk().y)
		return n.rad if _ok() else .5
var hgt: float:
	get:
		return n.hgt if _ok() else .8
var kind: String:
	get:
		return n.kind if _ok() else ""
var boss: bool:
	get:
		return n.boss if _ok() else false
var d: Dictionary:
	get:
		return n.d if _ok() else {"m": 1.0, "weak": [], "res": [], "n": ""}


func _gv() -> Vector3:
	return v_


func _sv(v: Vector3) -> void:
	v_ = v


func _sp(_v: Vector3) -> void:
	pass


func hidden() -> bool:
	return n.hidden() if _ok() and n.kind == "player" else false


func _ok() -> bool:
	return n != null and is_instance_valid(n)


## the nearest bit of something as big as a whale
func near(p: Vector3) -> Vector3:
	return n.near(p) if _ok() and n.has_method("near") else mid()


func mid() -> Vector3:
	return global_position + Vector3(0, hgt, 0)


func has(s: String) -> bool:
	return n.has(s) if _ok() else false


func put(_s: String, _t: float) -> void:
	pass


func damage(_n: float, _el := "", _push := Vector3.ZERO, _el2 := "", _quiet := false) -> float:
	return 0.0


func _status(_e: String, _n: float) -> void:
	pass


func poly(_t: float) -> void:
	pass


func befriend(_t: float) -> void:
	pass


func say(_s: String, _t := 0.0) -> void:
	pass


func dress_up(_l: Dictionary) -> void:
	pass


func add_child(c: Node) -> void:
	if _ok():
		n.add_child(c)
	else:
		c.queue_free()
