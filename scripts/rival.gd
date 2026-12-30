extends "res://scripts/shade.gd"
## Your friend, as your own spells and the creatures see them. What is done here is sent to their
## computer, which decides what it does to them.
var guard_ := 0


func mid() -> Vector3:
	if _ok() and n.steed.on() and n.steed.height() > 1.0:      # whatever they came on is easier to hit than they are
		return n.global_position + Vector3(0, n.steed.bulk().x, 0)
	return n.mid() if _ok() else global_position


func facing() -> Vector3:
	return n.facing() if _ok() else Vector3.FORWARD


func hidden() -> bool:
	return not _ok() or n.hidden()


func _gv() -> Vector3:
	return n.vel if _ok() else Vector3.ZERO


func _sv(v: Vector3) -> void:
	if _ok() and G.rules.ff:
		G.net.later("push", "push", [v], n.id)


func _sp(p: Vector3) -> void:
	if _ok() and G.rules.ff:
		G.net.later("pull", "pull", [p], n.id)


func put(s: String, t: float) -> void:
	if G.rules.ff and not n.dead:
		G.net.later("ail" + s, "ail", [s, t], n.id)


func poly(t: float) -> void:
	put("poly", t)


func befriend(_t: float) -> void:
	G.fx.text(mid() + Vector3(0, 1.4, 0), "Hmm...", Color("ff9ac8"))


func _status(e: String, _n: float) -> void:
	if G.rules.ff:
		G.net.later("st" + e, "hit", [0.0, e, Vector3.ZERO, "", true, 0], n.id)


func damage(k: float, el := "", push := Vector3.ZERO, el2 := "", quiet := false) -> float:
	if not G.rules.ff or n.dead or G.by != 0 or G.npc:
		return 0.0
	if G.player.has_state("ambush"):
		k *= 3.0
	G.net._war()
	var cut = G.world.edge
	if cut == null and "metal" in [el, el2] and not G.world.blunt:
		cut = G.world._slant(n.global_position, 1.8 * n.size)
	G.net.tell_to(n.id, "hit", [k, el, push, el2, quiet, 0, cut])
	var shown: float = G.net.soften(k, n.maxhp_)
	if not G.rules.hurt:
		return 0.0
	var col: Color = D.EL[el].mid if D.EL.has(el) else Color.WHITE
	if not quiet or randf() < .4:
		G.fx.text(mid() + Vector3(0, .9, 0), str(maxi(1, int(shown))), col.lerp(Color.WHITE, .35), 1.1)
	if not quiet:
		Sfx.at("hit", global_position, -3)
		n.ghost_t = .35
	return shown
