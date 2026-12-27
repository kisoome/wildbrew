extends Control
## Hand-drawn emblem for any spell: orb in the element's colours, glyph for its shape.
var s = null
var sel := false
var cool := 0.0
var key := ""


func _init(sp = null, px := 56.0) -> void:
	s = sp
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := size * .5
	var r := minf(size.x, size.y) * .46
	if s == null:
		draw_circle(c, r, Color(.10, .06, .18, .62))
		draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, .16), 2.0, true)
	else:
		var e: Dictionary = D.EL[s.el]
		var e2: Dictionary = D.EL[s.el2] if s.el2 != "" else e
		draw_circle(c, r * 1.08, Color(.07, .03, .13))
		draw_circle(c, r, D.RCOL[s.rar])
		draw_circle(c, r * .87, Color(.07, .03, .13))
		draw_circle(c, r * .81, e2.edge)
		draw_circle(c + Vector2(-r * .06, -r * .08), r * .66, e.mid.lerp(e.edge, .35))
		draw_circle(c + Vector2(-r * .12, -r * .17), r * .46, e.mid)
		_glyph(c, r * .52, e.hot)
	if cool > 0:
		var pts := PackedVector2Array([c])
		for i in 33:
			var a := -PI / 2 - TAU * cool * i / 32.0
			pts.append(c + Vector2(cos(a), sin(a)) * r * .87)
		draw_colored_polygon(pts, Color(.04, .02, .10, .72))
	if sel:
		var b := .5 + .5 * sin(Time.get_ticks_msec() * .006)
		draw_arc(c, r * 1.30, 0, TAU, 48, Color(1, .85, .35, .16 + .14 * b), 11.0, true)
		draw_arc(c, r * 1.13, 0, TAU, 48, Color(.07, .03, .13), 9.0, true)
		draw_arc(c, r * 1.13, 0, TAU, 48, Color("ffe27a"), 5.0, true)
		var y := -r * 1.42 - b * 3.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10, y - 11), c + Vector2(10, y - 11), c + Vector2(0, y + 3)]), Color(.07, .03, .13))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, y - 8.5), c + Vector2(6, y - 8.5), c + Vector2(0, y - 1)]), Color("ffe27a"))


func ln(a: Vector2, b: Vector2, w := .14) -> void:
	var c := size * .5
	var r := minf(size.x, size.y) * .24
	draw_line(c + a * r, c + b * r, Color(.07, .03, .13), w * r * 1.9 + 3, true)


func _glyph(c: Vector2, r: float, col: Color) -> void:
	var dark := Color(.07, .03, .13, .9)
	var P := []
	match s.form:
		"bolt": P = [[Vector2(-.8, .8), Vector2(.7, -.7)], [Vector2(.7, -.7), Vector2(.0, -.7)], [Vector2(.7, -.7), Vector2(.7, .0)]]
		"barrage": P = [[Vector2(-.8, .3), Vector2(-.1, -.6)], [Vector2(-.3, .7), Vector2(.4, -.2)], [Vector2(.2, .9), Vector2(.9, .0)]]
		"beam": P = [[Vector2(-.9, .0), Vector2(.9, .0)], [Vector2(-.6, -.45), Vector2(.6, -.45)], [Vector2(-.6, .45), Vector2(.6, .45)]]
		"wall": P = [[Vector2(-.8, .8), Vector2(-.8, -.4)], [Vector2(-.27, .8), Vector2(-.27, -.8)], [Vector2(.27, .8), Vector2(.27, -.8)], [Vector2(.8, .8), Vector2(.8, -.4)]]
		"rain": P = [[Vector2(-.6, -.6), Vector2(-.8, .1)], [Vector2(.1, -.8), Vector2(-.1, .0)], [Vector2(.8, -.6), Vector2(.6, .1)], [Vector2(-.1, .4), Vector2(-.2, .9)], [Vector2(.5, .4), Vector2(.4, .9)]]
		"fangs": P = [[Vector2(-.9, .8), Vector2(-.5, -.3)], [Vector2(-.5, -.3), Vector2(-.2, .8)], [Vector2(-.2, .8), Vector2(.2, -.9)], [Vector2(.2, -.9), Vector2(.7, .8)]]
		"blade": P = [[Vector2(-.7, .8), Vector2(.1, .5)], [Vector2(.1, .5), Vector2(.7, -.1)], [Vector2(.7, -.1), Vector2(.8, -.9)]]
		"wave": P = [[Vector2(-.9, .6), Vector2(-.3, -.4)], [Vector2(-.3, -.4), Vector2(.4, -.6)], [Vector2(.4, -.6), Vector2(.8, -.1)], [Vector2(.8, -.1), Vector2(.35, .05)], [Vector2(-.9, .8), Vector2(.9, .8)]]
		"serpent": P = [[Vector2(-.9, .5), Vector2(-.4, -.4)], [Vector2(-.4, -.4), Vector2(.1, .4)], [Vector2(.1, .4), Vector2(.7, -.5)]]
		"dash": P = [[Vector2(-.9, -.6), Vector2(-.1, .0)], [Vector2(-.1, .0), Vector2(-.9, .6)], [Vector2(.0, -.6), Vector2(.8, .0)], [Vector2(.8, .0), Vector2(.0, .6)]]
	for pass_ in 2:
		for q in P:
			draw_line(c + q[0] * r, c + q[1] * r, dark if pass_ == 0 else col, r * (.42 if pass_ == 0 else .20), true)
			draw_circle(c + q[0] * r, r * (.21 if pass_ == 0 else .10), dark if pass_ == 0 else col)
			draw_circle(c + q[1] * r, r * (.21 if pass_ == 0 else .10), dark if pass_ == 0 else col)
		var w := r * (.40 if pass_ == 0 else .18)
		var k := dark if pass_ == 0 else col
		match s.form:
			"nova":
				draw_circle(c, r * (.36 if pass_ == 0 else .24), k); draw_arc(c, r * .8, 0, TAU, 32, k, w, true)
			"orbit":
				for i in 5:
					draw_circle(c + Vector2.from_angle(i * TAU / 5 - PI / 2) * r * .75, r * (.30 if pass_ == 0 else .19), k)
			"familiar":
				draw_circle(c, r * (.80 if pass_ == 0 else .68), k)
				if pass_ == 1:
					draw_circle(c + Vector2(-.25, -.08) * r, r * .14, dark); draw_circle(c + Vector2(.25, -.08) * r, r * .14, dark)
			"vortex":
				for i in 3:
					draw_arc(c + Vector2(0, (i - 1) * r * .55), r * (.85 - i * .28), .3, PI + .9, 16, k, w, true)
			"trap":
				draw_arc(c, r * .85, 0, TAU, 32, k, w * .8, true)
				var t := PackedVector2Array()
				for i in 4: t.append(c + Vector2.from_angle(i * TAU / 3 - PI / 2) * r * .6)
				draw_polyline(t, k, w * .8, true)
			"bomb":
				draw_circle(c + Vector2(-.08, .18) * r, r * (.72 if pass_ == 0 else .60), k); draw_line(c + Vector2(.3, -.3) * r, c + Vector2(.65, -.75) * r, k, w, true); draw_circle(c + Vector2(.68, -.8) * r, r * (.26 if pass_ == 0 else .15), k)
			"":
				var t := PackedVector2Array()
				for i in 11:
					t.append(c + Vector2.from_angle(i * TAU / 10 - PI / 2) * r * (1.0 if i % 2 == 0 else .45) * (1.12 if pass_ == 0 else .95))
				draw_colored_polygon(t, k)
