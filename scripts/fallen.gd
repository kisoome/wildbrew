extends Node3D
## Something you rode that has taken all it could. It comes down, goes over, lies there for a moment, and is smoke
const PALS := preload("res://scripts/pals.gd")
var a: Node3D            # the animal
var pal
var k := ""
var sz := 1.0
var tall := 1.0
var wide := 1.0
var over := 1.5          # how far over it goes
var way := 1.0
var B0 := Basis.IDENTITY
var S0 := Vector3.ONE
var p := Vector3.ZERO
var v := Vector3.ZERO
var dy := 0.0
var t := 0.0
var down := -1.0         # how long it has been lying there
var P := PackedVector3Array()
var pv := PackedFloat32Array()


func start(n: Node3D, kind: String, K: Array, pal_, vel: Vector3, yaw: float) -> void:
	k = kind; a = n; pal = pal_; dy = yaw
	p = n.global_position
	a.reparent(self)
	v = vel.limit_length(16.0) * Vector3(.5, .3, .5)
	sz = K[1] if pal else K[2] * 1.1
	tall = K[2]
	wide = tall * float({"wolf": .17, "dragon": .30}.get(k, .5))
	way = -1.0 if randf() < .5 else 1.0
	if k == "toad" or k in PALS.FROGS:      # belly up
		over = 2.95
	S0 = a.scale
	B0 = a.global_basis.orthonormalized()
	if pal and pal.snake:
		P = pal.snake.P.duplicate()
		pv.resize(P.size())
		pal.snake.jaw = .5
		pal.snake.visible = true
	Sfx.at("croak" if over > 2.0 else ("hiss" if P.size() > 0 else ("squelch" if k in PALS.SLUGS else "roar")), p, 4, clampf(1.0 - sz * .06, .4, .9))


func _process(dt: float) -> void:
	dt = minf(dt * G.ts, .05)
	t += dt
	if down >= 0:
		down += dt
	if P.size() > 0:
		_limp(dt)
	else:
		_topple(dt)
	if down > 1.3 or t > 9.0:
		_smoke()


func _floor(q: Vector3) -> float:
	return G.terrain.walk(q.x, q.z, q.y + 1.0)


func _topple(dt: float) -> void:
	v.y -= 24.0 * dt
	p += v * dt
	var g := _floor(p)
	var on := p.y <= g
	if on:
		p.y = g
		v.y = 0.0
		v = v.lerp(Vector3.ZERO, minf(1, dt * 4))
	if k in PALS.SLUGS:      # no bones to fall over with
		var m := smoothstep(0, .9, t)
		a.global_position = p
		a.scale = S0 * Vector3(1.0 + .32 * m, 1.0 - .68 * m, 1.0 + .22 * m)
		if on and down < 0 and t > .7:
			_land()
		return
	var u := clampf(t / .85, 0, 1)
	u = u * u * (3.0 - 2.0 * u) * u ** .5
	var r := over * u
	if down >= 0:      # rocks a little before it lies still
		r += sin(down * 9.0) * .13 * exp(-down * 3.4)
	var f := Vector3(sin(dy), 0, cos(dy))
	a.global_basis = Basis(f, r * way) * B0
	a.scale = S0
	a.global_position = p + Vector3(0, absf(sin(r)) * wide + (1.0 - cos(r)) * .5 * tall * .92, 0)
	if pal:      # and the legs go
		var l := smoothstep(.3, 1.0, u)
		var tw := sin(t * 21.0) * .10 * exp(-maxf(down, 0.0) * 2.5) * l
		pal.b("head", .30 * l); pal.b("body", .08 * l)
		pal.b("legBL", .55 * l + tw, -.35 * l); pal.b("legBR", .45 * l - tw, .35 * l)
		pal.b("legFL", -.50 * l - tw, .30 * l); pal.b("legFR", -.60 * l + tw, -.30 * l)
	if on and u >= 1.0 and down < 0:
		_land()


## the snake: all of it lets go at once, the head last to arrive
func _limp(dt: float) -> void:
	var f := Vector3(sin(dy), 0, cos(dy))
	var high := 0.0
	for i in P.size():
		var th: float = pal.SERPENT.girth(float(i) / (P.size() - 1)) * sz * .74
		var g := _floor(P[i]) + th
		if P[i].y > g + .02:
			pv[i] -= 22.0 * dt
			P[i].y = maxf(g, P[i].y + pv[i] * dt)
			if i < 12:      # stretched out in front, not in a heap
				P[i] += (f * .8 + Vector3(f.z, 0, -f.x) * way * .5) * sz * dt * (1.0 - i / 12.0) * 2.2
			high = maxf(high, P[i].y - g)
		else:
			P[i].y = g
			pv[i] = 0.0
	var d := P[0] - P[2]
	var look := (d.slide(Vector3.UP).normalized() + Vector3(0, clampf(-high * .3, -.5, 0), 0)).normalized() if d.slide(Vector3.UP).length() > .05 else f
	pal.snake.jaw = lerpf(pal.snake.jaw, .22, minf(1, dt * 3))
	pal.snake.lay(P, look)
	if high < .05 and down < 0:
		p = P[0]
		_land()


func _land() -> void:
	down = 0.0
	G.fx.dust(p, 1.2 + sz * .5)
	G.fx.ring(p, 2.0 + sz, "earth", .4)
	G.fx.shake(clampf(sz * .06, .1, .6), p)
	Sfx.at("boom_l" if sz > 5 else "boom_m", p, 2, .8)


func _smoke() -> void:
	for i in (4 if sz > 3 else 2):
		G.fx.puffs(p + Vector3(0, tall * .3, 0) + G.rv(tall * .4) * Vector3(1, .4, 1), clampf(sz * .6, 1.0, 5.0), "wind", 10, 1.0, Color.WHITE)
	for w in range(6, P.size() - 2, 6):
		G.fx.puffs(P[w], sz * .6, "wind", 5, .9, Color.WHITE)
	Sfx.at("pop", p, 5, clampf(1.2 - sz * .08, .5, 1.2))
	queue_free()
