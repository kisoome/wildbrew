extends "res://scripts/hands.gd"
## Asking for better weather. A thread of light goes up from an open hand, and where it touches the clouds they move over,
## further and further, until there is nothing left that rain could fall out of.
const NICE := 360.0      # seconds it stays that way


func _fairsky(_f: Vector3, _a: Vector3) -> void:
	var X = G.main.sky.wx
	var top: float = X.fronts.deck_y
	var foot := pp()
	_snd("chime", 1, .7)
	_snd("whoosh_big", 0, 1.3)
	var ball := Node3D.new()
	add_child(ball)
	_ball(_plain(Color(2.2, 2.0, 1.5)), Vector3.ZERO, ball).scale = Vector3.ONE * .5
	_glow(Color("ffe6a0"), 1.5, 2.0, ball).scale = Vector3.ONE * 3.0
	var t := 0.0
	var gk := 0.0
	var a = own.mid() + Vector3(0, 1.4, 0) * own.size
	while t < 1.15:
		await frame()
		var dt := mine()
		t += dt; gk -= dt
		if t < .7 and not own.dead:
			own.cast_k = "raise"
			own.cast_n = .56
			own.cast_t = .4
			a = _hand_of("R") + Vector3(0, .3, 0)
		var u := smoothstep(.22, 1.15, t)
		ball.global_position = Vector3(a.x, lerpf(a.y, maxf(top, a.y + 60.0), u * u), a.z)
		ball.scale = Vector3.ONE * (.25 * minf(1.0, t * 6.0) + 7.0 * u * u)
		if gk <= 0:
			gk = .035
			G.fx.streaks(ball.global_position, "light", 3, 5.0, .5, .6 + 5.0 * u, Vector3.DOWN)
			_hoop(ball.global_position, Vector3.UP, .3 + u * 6, 1.6 + u * 26, .5, Color("fff0b8"), 0.0, .07)
	var p := ball.global_position
	ball.queue_free()
	# there it goes
	X.open_up(p, NICE)
	_flash(Color(1, .97, .85), .35)
	_shake(.35)
	_snd("boom_l", 0, 1.25)
	_snd("legend", -3, 1.3)
	_snd("wind", 4, .9)
	for i in 3:
		_hoop(p + Vector3(0, -i * 8.0, 0), Vector3.UP, 20, 900 + i * 260, 2.6 + i * .5, [Color("fff4cc"), Color("bfe6ff"), Color("ffffff")][i], 0.0, .05 + i * .02)
	# and the sun comes down through the hole
	var l := []
	for i in 7:
		var m: MeshInstance3D = G.fx.mi(G.fx.lathe("shaft_", func(u_): return .55 + u_ * .45, 1.0, 20, 2), G.shader_mat("sunray", {"seed": i * 1.7}).duplicate())
		var an := i * TAU / 7.0 + 1.0
		var d := 0.0 if i == 0 else 16.0 + 11.0 * (i % 3)
		m.global_position = foot + Vector3(cos(an) * d, -4, sin(an) * d)
		m.scale = Vector3(7.0 - .5 * (i % 4), p.y - foot.y + 6.0, 7.0 - .5 * (i % 4))
		m.extra_cull_margin = 400
		l.append(m)
	t = 0.0
	while t < 6.5:
		await frame()
		t += mine()
		for m in l:
			m.material_override.set_shader_parameter("amt", smoothstep(.1, 1.4, t) * (1.0 - smoothstep(3.6, 6.4, t)))
	for m in l:
		m.queue_free()
