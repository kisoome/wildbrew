extends Node3D
## One flying piece of magic.
var s := {}
var vel := Vector3.ZERO
var grav := 0.0
var r := 2.0
var size := .3
var life := 4.0
var k := 1.0             # damage share
var pierce := 0
var bounces := 0
var homing := 0.0
var cut := false         # blades: carve instead of burst
var foe := false         # fired by an enemy
var dmg_foe := 10.0
var soft := false        # small impacts only
var quiet := false
var hits := []
var spin := 0.0
var hang := 0.0
var body: Node3D
var target
var mag                 # the spell engine that threw it
var show := false        # a copy of something thrown on the other computer
var src = null           # the creature that threw it, when it matters whose side it is on
var on_end := Callable()
var t := 0.0


func _process(dt: float) -> void:
	if not foe and hang < .5 and G.main.stopped():   # thrown in stopped time: it leaves your hand, slows, and waits
		var near = mag.mark(global_position, 3.4)
		hang = 1.0 if near != null else hang + dt
		dt *= clampf(1.0 - hang * 2.0, .0, 1.0)
	else:
		dt *= G.ts
	if dt <= 0:
		return
	t += dt
	life -= dt
	if life <= 0:
		end(null)
		return
	if homing > 0:
		if not is_instance_valid(target) or target.dead:
			target = mag.nearest(global_position, 26.0, 1 if foe else 0)
			if target == null and not foe and not s.has("npc"):
				target = mag.mark(global_position, 7.0)
		if target:
			var want: Vector3 = (target.mid() - global_position).normalized() * vel.length()
			vel = vel.lerp(want, minf(1, homing * dt)).normalized() * vel.length()
	vel.y -= grav * dt
	if G.fields.size() > 0 and not cut:
		vel += mag.force(global_position) * dt * .35
	var step := vel * dt
	var from := global_position
	var to := from + step
	# foes along the path
	if foe:
		for c in [G.player] + G.creatures:
			if c.dead or c.team == 2:
				continue
			if src != null and is_instance_valid(src):
				if not src.enemy(c):
					continue
			elif c.team == 0:
				continue
			var gap: float = c.mid().distance_to(to)
			if c.kind == "player":
				gap = Geometry3D.get_closest_point_to_segment(c.mid(), from, to).distance_to(c.mid()) - .15
			if gap < size + c.rad:
				if not show:
					G.net.bite(c, dmg_foe, s.el, vel.normalized() * 5, src)
				end(null)
				return
	else:
		for c in mag.crowd():
			if G.prey(c) and not c.dead and not hits.has(c) and not (s.has("npc") and c.team != 0):
				var cm: Vector3 = G.body(c, to)
				var q := Geometry3D.get_closest_point_to_segment(cm, from, to)
				if q.distance_to(cm) < size * (2.2 if cut else 1.0) + c.rad + .1:
					hits.append(c)
					global_position = q
					if cut or pierce > 0:
						mag.wor.edge = _edge(q) if cut else null
						mag.strike(c, s, k, vel.normalized() * 6)
						mag.wor.edge = null
						G.fx.burst(q, s.el, 10, 7, .25, .5)
						pierce -= 1
						if cut and pierce < -6:
							end(null)
							return
					else:
						end(c)
						return
	# buildings
	var sp := get_world_3d().direct_space_state
	var rq := PhysicsRayQueryParameters3D.create(from, to + vel.normalized() * size, 1)
	var hit := sp.intersect_ray(rq)
	if hit:
		if cut:
			mag.wor.hurt(hit.position, 1.7 * size, 60 * k, s.el, vel * .3)
		else:
			global_position = hit.position
			if bounces > 0 and not foe:
				_bounce(hit.normal)
				return
			end(null)
			return
	# trees & rocks
	for e in mag.wor.near(to, size):
		if e.r > 0 and to.y < e.p.y + 4.5 * e.s and to.y > e.p.y - 1 and not hits.has(e.i * 1000 + hash(e.key) % 997):
			if cut or pierce > 0:
				hits.append(e.i * 1000 + hash(e.key) % 997)
				if cut:
					mag.wor.swipe(_edge(to), e.p + Vector3(0, 1, 0), .5, 95 * k * size, vel.normalized(), false, s.el)
				else:
					mag.wor.hurt(e.p + Vector3(0, 1, 0), .5, 95 * k * size, s.el, vel.normalized())
			elif not foe:
				global_position = to
				end(null)
				return
	global_position = to
	var g: float = mag.ter.under(to.x, to.z, to.y - .6)
	var top: float = mag.ter.pond(to.x, to.z, to.y)      # the water right there. (A dry hole may be deeper than the sea)
	if from.y < mag.ter.pond(from.x, from.z, from.y) - .1:      # thrown by somebody under water: it goes on, and out at the top
		top = -99.0
	var wet = g < top and s.el != "ice"
	if to.y < maxf(g, top) + size * .3:
		global_position.y = maxf(g, top) + size * .3
		if wet:
			G.fx.burst(global_position, "water", 16, 7, .3, .7)
			Sfx.at("splash", global_position)
		if cut:
			vel.y = maxf(vel.y, 0) + 2.0
			mag.ter.daub(global_position, 1.3 * size, 2, .9)
		elif bounces > 0:
			_bounce(mag.ter.normal(to.x, to.z, to.y) if g > top else Vector3.UP)
			return
		else:
			end(null)
			return
	if vel.length_squared() > .1 and body and spin == 0.0:
		body.look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < .98 else Vector3.RIGHT)
	elif body:
		body.rotate_y(spin * dt)
		body.rotate_x(spin * .7 * dt)


## the plane this crescent flies in
func _edge(p: Vector3) -> Vector4:
	var side := vel.cross(Vector3.UP).normalized()
	var a: float = body.get_child(0).rotation.z if body and body.get_child_count() > 0 else .25
	return mag.wor.halves.plane(p, (side * cos(a) + Vector3.UP * sin(a)).cross(vel.normalized()))


func _bounce(n: Vector3) -> void:
	bounces -= 1
	vel = vel.bounce(n) * .86
	if vel.y < 4 and grav > 0:
		vel.y = 7
	global_position += n * size
	mag.impact(global_position, s, k * .6, r * .7, null, true)


func end(c) -> void:
	set_process(false)
	if foe:
		G.fx.burst(global_position, s.el, 14, 5, .28, .5)
		G.fx.light(global_position, D.EL[s.el].mid, 7, 3, .25)
		if r > 2.2:
			G.fx.boom(global_position, r, s.el)
			if not show:
				G.world.hurt(global_position, r, 40, s.el)
	elif on_end.is_valid():
		on_end.call(global_position, c)
	elif not cut:
		mag.impact(global_position, s, k, r, c, soft)
	for ch in get_children():
		if ch is GPUParticles3D:
			ch.emitting = false
	if body:
		body.visible = false
	G.fx.free_later(self, .8)
