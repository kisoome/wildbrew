extends "res://scripts/creature.gd"
## Mogwort behind his stand, and everybody who sells things from a cart. They follow their own timetable (saga.gd says
## where they ought to be), but they are as real as anybody else: they can be thrown, swapped, frozen and worse.
var id := ""
var fb := {}
var anchor := Vector3.ZERO   # where they ought to be standing
var turn := 0.0              # and which way they ought to look
var on := true               # out and about at this hour
var ride := false            # up in a basket, or on a bridge
var walk_k := 0.0
var lost_t := 0.0
var set_ := false


func dress(who: String) -> void:
	id = who
	set_meta("id", who)
	d = d.duplicate()
	var S = G.main.saga
	if who == "mog":
		mdl.free()
		mdl = G.model("toad")
		hold.add_child(mdl)
		nm = "Mogwort"
		sc = 1.25
		d.s = 1.25
		d.h = .85
		d.rad = .62
		el = "poison"
	else:
		nm = S.SELLER[who][0]
		el = S.SELLER[who][3]
		load("res://scripts/look.gd").apply(mdl, S.SELLER[who][2])
	mdl.scale = Vector3.ONE * sc
	rad = d.rad
	hgt = d.h
	_rig(mdl)
	fb = {"sk": sk}
	for k in bi:
		fb[k] = bi[k]


## saga.gd, every moment: this is where you should be
func due(p: Vector3, ry: float, out: bool, up: bool, go: float) -> void:
	var jumped: bool = not set_ or p.distance_to(anchor) > 10.0 or out and not on
	anchor = p
	turn = ry
	on = out
	ride = up
	walk_k = go
	if jumped and not G.net.client:
		set_ = true
		global_position = p
		vel = Vector3.ZERO


func _process(dt: float) -> void:
	if dead or G.net.client:
		super(dt)
		visible = visible and on
		return
	if not on:      # gone home till tonight, far out of anybody's reach
		global_position = anchor - Vector3(0, 700, 0)
		visible = false
		return
	var gd: float = G.terrain.walk(anchor.x, anchor.z, anchor.y)
	var off := Vector2(global_position.x - anchor.x, global_position.z - anchor.z).length()
	if ride or anchor.y > gd + .45 and off < 1.6 and not air:      # the basket, or the bridge, holds them up
		if off < 1.6 or ride:
			global_position = anchor
			rotation = Vector3(0, turn, 0)
			vel = Vector3.ZERO
			air = false
			t += dt * G.ts
			visible = G.net.gap(global_position) < 260.0
			hp = minf(maxhp, hp + dt * 7)
			flash = maxf(0, flash - dt * 7)
			mp("flash", Color(1, 1, 1, flash * .8))
			if visible:
				_anim(dt, 0.0)
				_looks(dt)
			return
	if G.net.gap(global_position) > 150 and G.net.gap(anchor) > 150:
		global_position = anchor
		rotation.y = turn
	lost_t = lost_t + dt if off > 25.0 else 0.0
	if lost_t > 25.0 and G.net.gap(anchor) > 40.0 and G.net.gap(global_position) > 40.0:
		global_position = anchor
	super(dt)


func _ai(dt: float, mv: float, fly: float, poly_: bool) -> void:
	if poly_:
		super(dt, mv, fly, poly_)
		return
	tgt = null
	if scared > t:
		_run_off()
		return
	var f := (anchor - global_position) * Vector3(1, 0, 1)
	if f.length() > .12:
		want = (f * 3.0).limit_length(d.sp * (1.5 if f.length() > 3.0 else 1.0))
	if f.length() < .6:
		want = want * .8
		rotation.y = lerp_angle(rotation.y, turn, minf(1, dt * 4))


func _pose(_p: float, go: float, _w: float, _sp: float) -> void:
	if id == "mog":
		mdl.scale = Vector3(1.25, 1.25 + sin(t * 2.4) * .03, 1.25) * (.28 if has("shrink") else 1.0)
		mdl.position.y = absf(sin(t * 9.0)) * .22 * minf(1.0, go)
		return
	if id == "hush":
		mdl.position.y = .12 + sin(t * 1.3) * .08
	G.main.saga._stride(fb, clampf(maxf(go, 0.0), 0, 1.2), 6.0)
