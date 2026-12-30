extends Node3D
## Things a blade went through. Both halves are the same model, each drawn only on its own side of the cut,
## and each falls the way a half would: off the slope of the cut, over its own edge, onto the ground.
const G_ := 22.0
const GRIP := .12
var bits := []        # halves on the move
var lying := []       # those that have come to rest, and stay
var tops := []        # storeys of houses
var warm: Node3D
var warm_t := 0
var skins := {}       # shader -> its cut version, or null


func setup() -> void:
	# one grain of each skin far below, so the card has met them before the first tree falls
	warm = Node3D.new()
	add_child(warm)
	for k in ["tree_pine", "tree_oak", "rock_0", "redrock_0", "barrel"]:   # plain
		if G.world.TREE.has(k):
			var m := MeshInstance3D.new()
			m.mesh = _near(k)
			for i in m.mesh.get_surface_count():
				m.set_surface_override_material(i, skin(m.mesh.surface_get_material(i)))
			warm.add_child(m)
	for k in ["p_stone0", "p_beam"]:   # many at once
		_many(k, [{"x": Transform3D.IDENTITY, "col": Color.WHITE, "ch": 0.0}], Vector4(0, 1, 0, -900), [], warm)
	for k in ["wolf", "golem", "shroom"]:   # with bones
		var h: Node3D = G.model(k)
		warm.add_child(h)
		for m in h.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var o := skin(m.get_active_material(i))
				if o:
					m.set_surface_override_material(i, o)
	var h2: Node3D = G.model("wolf")      # and somebody made of slime, before they first run down (kin.gd)
	warm.add_child(h2)
	for m in h2.find_children("*", "MeshInstance3D", true, false):
		var o := G.shader_mat("toon_melt")
		o.next_pass = G.shader_mat("outline_melt")
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, o)
	for m in warm.find_children("*", "GeometryInstance3D", true, false):
		m.extra_cull_margin = 16000
	for n in warm.get_children():
		n.scale = Vector3.ONE * .02
		n.position = Vector3(0, -60, 0)


func clear() -> void:
	for q in bits:
		if is_instance_valid(q.n):
			q.n.queue_free()
	bits.clear()
	for q in lying:
		if is_instance_valid(q.n):
			q.n.queue_free()
	lying.clear()
	for q in tops:
		for n in q.nodes:
			if is_instance_valid(n):
				n.queue_free()
	tops.clear()


static func plane(p: Vector3, n: Vector3) -> Vector4:
	n = n.normalized()
	if n.y < 0:
		n = -n
	return Vector4(n.x, n.y, n.z, n.dot(p))


## the model as it already stands in the world: nothing new to build
func _near(k: String) -> Mesh:
	return G.prop_mesh(k, float(G.world.TREE[k][3]))


## the cut version of a material, or null if there is none
func skin(m: Material) -> Material:
	if not m is ShaderMaterial or m.shader == null:
		return null
	var path: String = m.shader.resource_path
	if not skins.has(path):
		var c := path.replace(".gdshader", "_cut.gdshader")
		skins[path] = load(c) if ResourceLoader.exists(c) else null
	if skins[path] == null:
		return null
	var o: ShaderMaterial = m.duplicate()
	o.shader = skins[path]
	o.set_shader_parameter("lod", 0.0)
	o.next_pass = skin(m.next_pass) if m.next_pass else null
	return o


func _paint(q: Dictionary, m: Material) -> void:
	while m:
		q.mats.append(m)
		m = m.next_pass


## a: foot, b: top of the thing. cut: the plane. dir: which way it was pushed
func _two(make: Callable, a: Vector3, b: Vector3, r: float, cut: Vector4, dir: Vector3, inner: float, loose: bool, ash := 0.0, id := -1) -> void:
	var n := Vector3(cut.x, cut.y, cut.z)
	var flat := n.y > .35
	var d := cut.w
	if flat:   # somewhere through its body
		var tall := b.y - a.y
		var y := (d - n.x * a.x - n.z * a.z) / n.y
		y = clampf(y, a.y + tall * .14, a.y + tall * .80)
		d = n.dot(Vector3(a.x, y, a.z))
	else:
		var off := n.dot(a) - d
		d = n.dot(a) - clampf(off, -r * .4, r * .4)
	var at_ := a + Vector3.UP * (((d - n.dot(a)) / n.y) if flat else 0.0)
	dir.y = 0
	for side in 2:
		var s := 1.0 if side == 0 else -1.0
		var q := {"n": Node3D.new(), "mats": [], "s": s, "pn": n * s, "pp": at_ if flat else a - n * (n.dot(a) - d), "x0": Transform3D.IDENTITY, "state": 0, "t": 0.0, "ang": 0.0, "av": .35, "slid": 0.0, "sp": 0.0, "life": randf_range(9, 12), "r": r, "hit": false, "wood": inner < 1.5, "hot": 1.0, "loose": loose, "id": id}
		add_child(q.n)
		make.call(q)
		var lo := a
		var hi := b
		if flat:
			lo = at_ if side == 0 else a
			hi = b if side == 0 else at_
		else:
			lo = a + n * s * r * .35
			hi = b + n * s * r * .35
		if (hi - lo).length() < .3:
			hi = lo + Vector3(0, .3, 0)
		q["e0"] = lo
		q["e1"] = hi
		q["l0"] = lo
		q["l1"] = hi
		q["len"] = lo.distance_to(hi)
		q["b"] = Basis.IDENTITY
		q["g0"] = minf(r, q.len * .5) * .55
		var down := Vector3(n.x, 0, n.z)
		q["slope"] = down.length() / maxf(n.y, .01)
		if not flat:
			q["go"] = (n * s * Vector3(1, 0, 1)).normalized()
			q["foot"] = a + q.go * r * .4
			q.state = 1
		elif side == 0:
			q["go"] = down.normalized() if q.slope > GRIP or dir.length() < .1 and down.length() > .001 else (dir.normalized() if dir.length() > .1 else Vector3.RIGHT)
			q["along"] = (down.normalized() - Vector3.UP * q.slope).normalized() if q.slope > .001 else Vector3.ZERO
			q["foot"] = at_ + q.go * r * .8
			q["slim"] = q.len > r * 2.2 or loose
			q.state = 1 if q.slim else 0
			if loose:
				q.av = 1.6
		else:
			q["go"] = -dir.normalized() if dir.length() > .1 else Vector3.LEFT
			q["foot"] = a + q.go * r * .5
			q.state = 1 if loose else 5   # a stump just stands there
			q.t = -.22
		for m in q.mats:
			m.set_shader_parameter("inner", 3.0 if m.get_shader_parameter("leafy") == 1.0 else inner)
			m.set_shader_parameter("core", at_ if flat else (a + b) * .5)
			m.set_shader_parameter("ash", ash)
		bits.append(q)
		_place(q)


## something that grew or was put there
func prop(e: Dictionary, cut: Vector4, dir: Vector3) -> bool:
	if G.player.global_position.distance_to(e.p) > 260.0:
		return false
	var box: AABB = G.prop_aabb(e.k)
	var xf := Transform3D(Basis(Vector3.UP, e.ry).scaled(Vector3.ONE * e.s), e.p)
	var wood: bool = G.world.fire.woody(e.k) or e.k in ["barrel", "crate", "fence", "sign", "log", "stump", "boat", "totem", "tree_ash"]
	var tall: float = box.end.y * e.s
	if tall < .5:
		return false
	var wide: float = minf(box.size.x, box.size.z) * .5 * e.s
	var make := func(q: Dictionary) -> void:
		var m := MeshInstance3D.new()
		m.mesh = _near(e.k)
		for i in m.mesh.get_surface_count():
			var o := skin(m.mesh.surface_get_material(i))
			if o:
				o.set_shader_parameter("home", xf)
				m.set_surface_override_material(i, o)
				_paint(q, o)
		q.n.add_child(m)
		m.transform = xf
		m.visibility_range_end = clampf(tall * 40.0, 80.0, 420.0)
		if tall < 1.2:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_two(make, e.p, e.p + Vector3(0, tall, 0), clampf(e.r if wood and e.r > 0 else wide, .15, 9.0), cut, dir, 1.0 if wood else 2.0, false, e.get("ch", 0.0), e.id)
	return true


## it grows back, so what is left of the old one goes
func gone(id: int, show: bool) -> void:
	for l in [bits, lying]:
		for i in range(l.size() - 1, -1, -1):
			var q: Dictionary = l[i]
			if q.id == id:
				l.remove_at(i)
				if show:
					var tw: Tween = q.n.create_tween()
					tw.tween_property(q.n, "position:y", q.n.position.y - 2.5, .7)
					tw.tween_callback(q.n.queue_free)
				else:
					q.n.queue_free()


## the ground changed here: whatever lies on it, or stood in it, may have to fall further
func stir(inside: Callable) -> void:
	for i in range(lying.size() - 1, -1, -1):
		var q: Dictionary = lying[i]
		if not inside.call((q.e0 + q.e1) * .5):
			continue
		var low: float = minf(_deep(q.e0, 0.0), 0.0)
		if q.state == 5 and low > -.8 or q.state == 4 and maxf(_deep(q.e0, q.g0), _deep(q.e1, q.g0)) > -.35:
			continue
		lying.remove_at(i)
		bits.append(q)
		_free_(q, Vector3.ZERO, Vector3.ZERO)
		q["calm"] = 0.0
		q.hit = false


## a blast rolls logs about. A big one leaves only splinters
func hurt(p: Vector3, r: float, dmg: float, push: Vector3) -> void:
	for i in range(lying.size() - 1, -1, -1):
		var q: Dictionary = lying[i]
		if q.t < 1.2 or Geometry3D.get_closest_point_to_segment(p, q.e0, q.e1).distance_to(p) > r + q.r:
			continue
		var m: Vector3 = (q.e0 + q.e1) * .5
		if dmg > 90:
			lying.remove_at(i)
			q.n.queue_free()
			G.fx.dust(m, 1.0 + q.len * .12)
			G.world.scatter("p_beam" if q.wood else "p_stone0", m, 3 + int(minf(q.len, 6.0)), 5.0, push.limit_length(12) * .5, .7 if q.wood else .5 + minf(q.r, 3.0) * .3)
			Sfx.at("bones" if q.wood else "rubble", m, -4, .7)
		elif dmg > 20 and q.state == 4:
			var v: Vector3 = ((m - p).normalized() * 5.0 + Vector3(0, 4.5, 0) + push.limit_length(12) * .4) / clampf(q.r * q.len * .4, 1.0, 5.0)
			lying.remove_at(i)
			bits.append(q)
			_free_(q, v * randf_range(.6, 1.2), v * randf_range(.6, 1.2))
			q["calm"] = 0.0


## something that was alive a moment ago
func body(c, cut: Vector4, push: Vector3) -> bool:
	if c.hold == null or G.player.global_position.distance_to(c.global_position) > 200.0:
		return false
	_two(_twin(c.hold), c.global_position, c.global_position + Vector3(0, maxf(c.hgt * 2.0, .6), 0), maxf(c.rad * .8, .25), cut, push, 3.0, true)
	for q in bits.slice(-2):
		q.life = randf_range(3.5, 4.5)
	c.hold.visible = false
	return true


## a wizard. The two halves wait where they fell until whoever it was gets up again
func wizard(who, cut: Vector4, push: Vector3) -> bool:
	if not who.mdl.visible:   # a hen, a mist
		return false
	var f: Vector3 = who.global_position
	_two(_twin(who.mdl), f, f + Vector3(0, 1.9 * who.size, 0), .3 * who.size, cut, push, 3.0, true)
	for q in bits.slice(-2):
		q.life = 1e9
		q["who"] = who
		for m in q.mats:   # not the red of the blow, for as long as they lie there
			m.set_shader_parameter("flash", Color(1, 1, 1, 0))
			m.set_shader_parameter("dissolve", 0.0)
	who.mdl.visible = false
	return true


func whole(who) -> void:
	for i in range(bits.size() - 1, -1, -1):
		if is_same(bits[i].get("who"), who):
			if is_instance_valid(bits[i].n):
				bits[i].n.queue_free()
			bits.remove_at(i)


func _twin(from: Node3D) -> Callable:
	return func(q: Dictionary) -> void:
		var h: Node3D = from.duplicate(0)
		q.n.add_child(h)
		h.global_transform = from.global_transform
		for m in h.find_children("*", "MeshInstance3D", true, false):
			for i in (m.mesh.get_surface_count() if m.mesh else 0):
				var o := skin(m.get_active_material(i))
				if o:
					m.set_surface_override_material(i, o)
					_paint(q, o)
				elif q.s > 0:
					m.visible = false


## put the model where its two ends are, and the cut with it
func _place(q: Dictionary) -> void:
	var mid0: Vector3 = (q.l0 + q.l1) * .5
	var x := Transform3D(q.b, (q.e0 + q.e1) * .5 - q.b * mid0)
	q.n.transform = x
	var n: Vector3 = q.b * q.pn
	var c := Vector4(n.x, n.y, n.z, n.dot(x * q.pp) + .004)
	for m in q.mats:
		m.set_shader_parameter("clip", c)
		m.set_shader_parameter("hot", q.hot)


func _process(dt0: float) -> void:
	if warm:   # seen once by the card; that is all it was for
		warm_t += 1
		if warm_t > 90:
			warm.queue_free()
			warm = null
	var dt: float = minf(dt0, .033) * G.ts
	if dt <= 0.0:
		return
	for i in range(bits.size() - 1, -1, -1):
		var q: Dictionary = bits[i]
		q.t += dt
		if q.id < 0:
			q.life -= dt
		if q.life < 0:
			q.n.position.y -= dt * 1.6   # the ground takes it back
			if q.life < -1.6:
				q.n.queue_free()
				bits.remove_at(i)
			continue
		if q.hot > 0:
			q.hot = maxf(0.0, q.hot - dt * 2.2)
			if q.state >= 4:
				_place(q)
		if q.state >= 4 and q.hot <= 0 and q.id >= 0:   # done; it costs nothing from here on
			lying.append(q)
			bits.remove_at(i)
			continue
		if q.t < .10 or q.state >= 4:
			continue
		match q.state:
			0:   # squat: it needs a slope
				if q.slope <= GRIP:
					q.state = 4
				q.sp += G_ * (q.slope - .05) / sqrt(1.0 + q.slope * q.slope) * dt
				var d: Vector3 = q.along * q.sp * dt
				q.e0 += d
				q.e1 += d
				q.slid += d.length()
				if q.slid > q.r * 1.1:
					_free_(q, q.along * q.sp, q.go * q.sp * .6)
			1:   # slender: round its own edge, while the edge slides
				if q.has("along") and q.slope > GRIP:
					q.sp += G_ * (q.slope - .05) / sqrt(1.0 + q.slope * q.slope) * dt
					var d: Vector3 = q.along * q.sp * dt
					q.e0 += d
					q.e1 += d
					q.foot += d
					q.slid += d.length()
				q.av += (.5 + 11.0 / maxf(q.len, 1.2) * sin(q.ang)) * dt
				var a: float = q.av * dt
				q.ang += a
				var R := Basis(Vector3.UP.cross(q.go).normalized(), a)
				q.e0 = q.foot + R * (q.e0 - q.foot)
				q.e1 = q.foot + R * (q.e1 - q.foot)
				q.b = (R * q.b).orthonormalized()
				if q.ang > 1.05 or q.slid > q.r * 1.5 or _deep(q.e1, q.g0) > 0:
					var w: Vector3 = Vector3.UP.cross(q.go).normalized() * q.av
					var v: Vector3 = q.along * q.sp if q.has("along") else Vector3.ZERO
					_free_(q, v + w.cross(q.e0 - q.foot), v + w.cross(q.e1 - q.foot))
			2:   # two ends and a stick between them
				var was: Vector3 = (q.e1 - q.e0).normalized()
				var still := true
				for k in ["e0", "e1"]:
					var vk := "v0" if k == "e0" else "v1"
					var v: Vector3 = q[vk]
					v.y -= G_ * dt
					var p: Vector3 = q[k] + v * dt
					var up := _deep(p, q.g0)
					if up > 0:
						if up > 1.5:   # against a wall
							p -= Vector3(v.x, 0, v.z) * dt
							v.x = 0
							v.z = 0
							up = maxf(0.0, _deep(p, q.g0))
						p.y += up
						if not q.hit and v.y < -3.0:
							q.hit = true
							_thump(q, p)
						v.y = -v.y * .18 if v.y < -4 else 0.0
						var nrm: Vector3 = G.terrain.normal(p.x, p.z, p.y)
						v += Vector3(nrm.x, 0, nrm.z) * G_ * .5 * dt
						v = v.move_toward(Vector3(0, v.y, 0), 13.0 * dt)
					else:
						var wat: float = G.terrain.pond(p.x, p.z)
						if p.y < wat and q.wood:   # wood swims
							v.y += G_ * 1.7 * dt
							v *= 1.0 - 1.6 * dt
							v += G.terrain.water.current(p.x, p.z).limit_length(10) * dt * 2.0
					if v.length() > .5:
						still = false
					q[k] = p
					q[vk] = v
				var m: Vector3 = (q.e0 + q.e1) * .5   # the stick keeps its length
				var ax: Vector3 = (q.e1 - q.e0).normalized()
				if ax.length() < .5:
					ax = was
				q.e0 = m - ax * q.len * .5
				q.e1 = m + ax * q.len * .5
				var rel: Vector3 = ax * (q.v1 - q.v0).dot(ax) * .5
				q.v0 += rel
				q.v1 -= rel
				if was.dot(ax) < .99999:
					q.b = (Basis(Quaternion(was, ax)) * q.b).orthonormalized()
				q["calm"] = q.get("calm", 0.0) + dt if still else 0.0
				if q.calm > .5:
					q.state = 4
		_place(q)
	_storeys(dt)


func _free_(q: Dictionary, v0: Vector3, v1: Vector3) -> void:
	q.state = 2
	q["v0"] = v0
	q["v1"] = v1


func _deep(p: Vector3, r: float) -> float:
	return G.terrain.under(p.x, p.z, p.y + .5) + r - p.y


func _thump(q: Dictionary, p: Vector3) -> void:
	var big: float = q.len * q.r
	if q.loose:
		Sfx.at("hit", p, -8, .7)
		G.fx.dust(p, .8)
		return
	var m: Vector3 = (q.e0 + q.e1) * .5
	G.fx.dust(m, 1.0 + q.len * .16)
	Sfx.at("boom_s" if big > 1.5 else "rubble", m, -7, .75)
	if q.wood and q.len > 3:
		G.fx.burst(q.e1, "nature", 22, 5.0, .35, 1.2, 2)
	if big > 6:
		G.fx.shake(.2, m)


# ------------------------------------------------------------ houses
## everything of this house above the plane comes off in one go
func storey(b: Dictionary, cut: Vector4) -> bool:
	for i in 4:   # right along the ground there is nothing to stand on afterwards: a little higher, then
		var r := _storey(b, cut)
		if r != 2:
			return r == 1
		cut.w += cut.y * .8
	return false


## 0 missed, 1 cut, 2 too low
func _storey(b: Dictionary, cut: Vector4) -> int:
	var B: Node3D = G.world.B
	var n := Vector3(cut.x, cut.y, cut.z)
	var over := []
	var through := []
	var below := 0
	for i in b.pc.size():
		var q: Dictionary = b.pc[i]
		if q.on:
			var s := n.dot(q.x.origin) - cut.w
			var e = absf(n.x) * q.e.x + absf(n.y) * q.e.y + absf(n.z) * q.e.z
			if s > e:
				over.append(i)
			elif s > -e:
				through.append(i)
			else:
				below += 1
	if through.is_empty() or n.y < .35 and below == 0:
		return 0
	if below < b.pc.size() * .04 and over.size() > b.pc.size() * .5:
		return 2
	if n.y < .35:   # upright: a slit from roof to doorstep, and whatever that leaves hanging
		PhysicsServer3D.body_set_space(b.body, RID())
		for i in through:
			B.break_piece(b, i, b.pc[i].x.origin - n * randf_range(-1, 1), 1.0, n * (3.0 if randf() < .5 else -3.0))
		PhysicsServer3D.body_set_space(b.body, get_world_3d().space)
		return 1
	var down := Vector3(n.x, 0, n.z)
	var slope := down.length() / n.y
	if over.size() + through.size() < 3:
		return 0
	if slope <= GRIP:   # level: it is cut, and it stays right where it is
		for i in range(0, through.size(), 3):
			G.fx.streaks(b.pc[through[i]].x.origin, "light", 2, 5, .4, .3, Vector3.UP)
		return 1
	var S := {"b": b, "nodes": [], "mats": [], "low": [], "pc": [], "x": Transform3D.IDENTITY, "sp": 0.0, "slid": 0.0, "slope": slope, "go": down.normalized(), "along": (down.normalized() - Vector3.UP * slope).normalized(), "state": 0, "t": 0.0, "v": Vector3.ZERO, "w": 0.0, "cut": cut, "stubs": []}
	var c := Vector3.ZERO
	var ext := 0.0
	for i in over + through:
		c += b.pc[i].x.origin
	c /= over.size() + through.size()
	for i in over + through:
		ext = maxf(ext, (b.pc[i].x.origin - c).dot(S.go))
	S["c"] = c
	S["ext"] = maxf(ext, 1.0)
	# tall and thin: over it goes, round its own edge
	var high := 0.0
	for i in over:
		high = maxf(high, b.pc[i].x.origin.y - (cut.w - n.x * c.x - n.z * c.z) / n.y)
	var foot: Vector3 = c + S.go * S.ext
	foot.y = (cut.w - n.x * foot.x - n.z * foot.z) / n.y
	S["foot"] = foot
	S["high"] = high
	S["tall"] = high > S.ext * 2.3
	S["ang"] = 0.0
	S["head"] = Vector3(c.x, foot.y + high, c.z)
	var ring := []   # what touches down first
	for i in range(0, through.size(), maxi(1, through.size() / 12)):
		var q: Vector3 = b.pc[through[i]].x.origin
		ring.append(Vector3(q.x, (cut.w - n.x * q.x - n.z * q.z) / n.y, q.z))
	S["ring"] = ring
	var top := _copy(b, over + through, cut, S.mats)
	var stub := _copy(b, through, -cut, S.low)
	S["top"] = top
	S.nodes = [top, stub]
	S["stub"] = stub
	for i in over + through:
		var q: Dictionary = b.pc[i]
		S.pc.append([q.k, q.x, q.col.lerp(Color(.09, .07, .08), q.ch)])
	for i in through:
		S.stubs.append(b.pc[i].x.origin)
	PhysicsServer3D.body_set_space(b.body, RID())
	for i in over + through:
		B._hide(b, i)
		B._mill(b, b.pc[i])
	PhysicsServer3D.body_set_space(b.body, get_world_3d().space)
	S["left"] = b.alive
	tops.append(S)
	Sfx.at("rubble", c, 4, .6)
	return 1


func _copy(b: Dictionary, l: Array, cut: Vector4, mats: Array) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var by := {}
	for i in l:
		var k: String = b.pc[i].k
		if not by.has(k):
			by[k] = []
		by[k].append(b.pc[i])
	for k in by:
		_many(k, by[k], cut, mats, root)
	return root


func _many(k: String, l: Array, cut: Vector4, mats: Array, root: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var mesh: Mesh = G.prop_mesh(k, 0.0)
	var one := mesh.get_surface_count() == 1   # then the model itself can be shared
	if not one:
		mesh = mesh.duplicate()
	var over: Material = null
	for s in mesh.get_surface_count():
		var o := skin(mesh.surface_get_material(s))
		if o:
			o.set_shader_parameter("inner", 1.0 if k in ["p_beam", "p_door", "p_window", "p_shingle"] else 2.0)
			o.set_shader_parameter("clip", cut)
			o.set_shader_parameter("hot", 1.0)
			if one:
				over = o
			else:
				mesh.surface_set_material(s, o)
			while o:
				o.set_shader_parameter("clip", cut)
				mats.append(o)
				o = o.next_pass
	mm.mesh = mesh
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i].x)
		mm.set_instance_color(i, l[i].col)
		mm.set_instance_custom_data(i, Color(l[i].ch, 0, 0, 0))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = over
	root.add_child(m)


func _storeys(dt: float) -> void:
	for i in range(tops.size() - 1, -1, -1):
		var S: Dictionary = tops[i]
		S.t += dt
		if S.t < .3:
			continue
		var hot := maxf(0.0, 1.0 - (S.t - .3) * 2.0)
		if S.state < 2:
			var step := Vector3.ZERO
			S.sp += G_ * (S.slope - .05) / sqrt(1.0 + S.slope * S.slope) * dt
			if S.tall:
				S.w += (.16 + 13.0 / S.high * sin(S.ang)) * dt
				S.ang += S.w * dt
			elif S.state == 0:
				step = S.along * S.sp * dt
				S.slid += step.length()
				S.v = S.along * S.sp
				if S.slid > S.ext * .85:
					S.state = 1
			else:   # past the edge: it goes over
				S.v.y -= G_ * dt
				step = S.v * dt
				S.w += dt * 1.1
			S.c += step
			S.x = Transform3D(Basis.IDENTITY, step) * S.x
			if S.w > 0:
				var R := Basis(Vector3.UP.cross(S.go).normalized(), S.w * dt)
				var o: Vector3 = S.foot if S.tall else S.c
				S.x = Transform3D(R, o - R * o) * S.x
				if S.tall:
					S.c = o + R * (S.c - o)
			S.top.transform = S.x
			var n: Vector3 = S.x.basis * Vector3(S.cut.x, S.cut.y, S.cut.z)
			var p: Vector3 = S.x * (Vector3(S.cut.x, S.cut.y, S.cut.z) * S.cut.w)
			var c := Vector4(n.x, n.y, n.z, n.dot(p) + .004)
			for m in S.mats:
				m.set_shader_parameter("clip", c)
				m.set_shader_parameter("hot", hot)
			for m in S.low:
				m.set_shader_parameter("hot", hot)
			var down := false
			if S.tall:
				var hd: Vector3 = S.x * S.head
				down = hd.y < G.terrain.h(hd.x, hd.z) + 1.2 or S.ang > 1.5
			elif S.state == 1:
				for q in S.ring:
					var z: Vector3 = S.x * q
					down = down or z.y < G.terrain.h(z.x, z.z) - .5
			if down or S.t > 12.0:
				_shatter(S)
				S.state = 2
				S.t = 1.0
		elif not is_instance_valid(S.stub) or S.b.alive < S.left * .8 or S.b.alive > S.left:
			if is_instance_valid(S.stub):
				S.stub.queue_free()
			tops.remove_at(i)


## down it comes, in all the pieces it was made of
func _shatter(S: Dictionary) -> void:
	var c: Vector3 = S.c
	var ax = Vector3.UP.cross(S.go).normalized() * S.w
	for q in S.pc:
		var x: Transform3D = S.x * q[1]
		var v: Vector3 = S.v * .55 + ax.cross(x.origin - (S.foot if S.tall else c)) * (.6 if S.tall else 1.0) + G.rv(1.6)
		v.y = maxf(v.y, -6.0)
		G.world.B.add_debris(q[0], x, v, q[2])
	S.top.queue_free()
	var g: Vector3 = G.terrain.at(c)
	Sfx.at("boom_l", g, 0, 1.1)
	Sfx.at("rubble", g, 7, .7)
	G.fx.shake(.45, g)
	for i in 4 if S.tall else 0:
		G.fx.dust(G.terrain.at(S.foot + S.go * S.high * (.25 + i * .25)), 3.0)
	for i in 5:
		G.fx.dust(G.terrain.at(c + S.go.rotated(Vector3.UP, i * TAU / 5) * S.ext * .8), 3.4)
