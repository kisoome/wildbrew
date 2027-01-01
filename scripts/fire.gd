extends Node3D
## Fire that eats: grass passes it on, trees blacken and glow, wooden houses come down.
const CELL := 2.0
const MAXF := 520
var cells := {}         # Vector2i -> {p, t, g}
var embers := []        # trees that stopped burning but still glow
var hot := []           # buildings with something alight
var mm := MultiMesh.new()
var tick := 0.0
var hurt_t := 0.0
var lamps := []
var cooling := []       # [building, piece, how hot]: what was put out there
var tongues := []       # [pos, size, phase, strength]
var snd: AudioStreamPlayer3D


func setup() -> void:
	var q := QuadMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MAXF
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = G.shader_mat("flame")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_to_group("wide")
	add_child(n)
	for i in 4:
		var l := OmniLight3D.new()
		l.light_color = Color("ff8a3a")
		l.omni_range = 11
		l.light_energy = 0
		add_child(l)
		lamps.append(l)
	snd = AudioStreamPlayer3D.new()
	snd.unit_size = 9
	snd.max_distance = 70
	add_child(snd)


func woody(k: String) -> bool:
	return k in ["birch", "birch_gold", "maple", "palm", "bush", "bush_red", "bush_dry", "fence", "willow", "mangrove", "kapok", "fernpalm", "acacia", "reeds", "log", "stump", "tent", "barrel", "crate", "sign", "totem", "boat", "haybale", "mushtree", "stall", "stall_0", "stall_1", "wagon", "c_wheat", "c_corn", "c_cabbage", "c_pumpkin", "scarecrow", "trough", "bench", "ship", "flagpole"] or (k.begins_with("tree") or k.begins_with("great_")) and k != "tree_ash"


func _key(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))


## set light to grass, trees and houses around p. gen is how far the fire has already travelled.
func spark(p: Vector3, r: float, gen := 0) -> void:
	if G.net.client:   # the host decides how it spreads
		G.net.note(2, "spark", [p, r, gen])
		return
	for i in maxi(1, int(r * 1.5)):
		_cell(p + G.disc(r * .8), gen)


func _cell(p: Vector3, gen: int) -> bool:
	if G.net.client:
		return false
	var k := _key(p)
	if cells.has(k) or cells.size() > 230:
		return false
	var T = G.terrain
	p.y = T.h(p.x, p.z)
	if T.pond(p.x, p.z, p.y) > p.y - .35 or T.grass(p.x, p.z) < .28 or T.frost(p.x, p.z) > .25 or T.scorch(p.x, p.z) > .45:
		return false
	cells[k] = {"p": p, "t": 0.0, "g": gen, "l": randf_range(3.2, 5.0), "ph": randf(), "lit": false}
	G.net.note(2, "cell_in", [p, cells[k].l, cells[k].ph], true)
	return true


# ---- fire the host tells us about
func cell_in(p: Vector3, l: float, ph: float) -> void:
	cells[_key(p)] = {"p": p, "t": 0.0, "g": 99, "l": l, "ph": ph, "lit": true}


func ignite_in(id: int, dur: float, ph: float) -> void:
	var e = G.world.by_id(id)
	if e != null and e.on and not e.has("burn"):
		_light_up(e, dur, ph)


func build_in(n: int, l: PackedInt32Array) -> void:
	if n < 0 or n >= G.world.B.list.size():
		return
	var b: Dictionary = G.world.B.list[n]
	G.world.B.row.open(b)
	for i in l:
		if i >= 0 and i < b.pc.size() and b.pc[i].on:
			b.burn[i] = 0.0
	_hot(b)


func out_in(id: int, glow: float) -> void:
	var e = G.world.by_id(id)
	if e != null and e.has("burn"):
		_out(e, glow)


## this house is gone for good
func forget(n: int) -> void:
	for i in range(hot.size() - 1, -1, -1):
		if hot[i].n == n:
			hot.remove_at(i)


func _hot(b: Dictionary) -> void:
	for q in hot:
		if q.n == b.n:
			return
	hot.append(b)


func _light_up(e: Dictionary, dur: float, ph: float) -> void:
	e["burn"] = 0.0
	G.world.marked[e.id] = e
	e["ph"] = ph
	e["tall"] = G.prop_aabb(e.k).size.y * e.s
	e["dur"] = dur
	G.world.burning.append(e)


func ignite(e: Dictionary) -> void:
	if G.net.client:
		return
	if e.has("burn") or e.get("ch", 0.0) > .5 or not e.on or not woody(e.k) or G.world.burning.size() > 130:
		return
	if G.terrain.frost(e.p.x, e.p.z) > .4:
		return
	_light_up(e, 3.0 if e.k in ["bush", "reeds", "bush_dry", "bush_red", "haybale"] else randf_range(8.0, 12.0) * clampf(e.s, .8, 1.6), randf())
	G.net.note(2, "ignite_in", [e.id, e.dur, e.ph], true)


func ignite_build(b: Dictionary, p: Vector3, r: float) -> void:
	if G.net.client or G.now - b.get("lit_at", -9.0) < .2:      # (a beam asks far more often than that)
		return
	b["lit_at"] = G.now
	G.world.B.row.open(b)
	var n := 0
	var lit := PackedInt32Array()
	for i in b.pc.size():
		var q: Dictionary = b.pc[i]
		if q.on and q.k in G.world.B.WOODY and not b.burn.has(i) and q.x.origin.distance_to(p) < r + .6 + q.half.x * .5:
			b.burn[i] = 0.0
			lit.append(i)
			n += 1
			if n > 7:
				break
	if n > 0:
		_hot(b)
		G.net.note(2, "build_in", [b.n, lit], true)


## water and ice put it out
func douse(p: Vector3, r: float) -> void:
	G.net.op(2, "douse_", [p, r])


func douse_(p: Vector3, r: float) -> void:
	var n := 0
	for k in cells.keys():
		if cells[k].p.distance_to(p) < r:
			cells.erase(k)
			n += 1
	for e in G.world.burning.duplicate():
		if Vector2(e.p.x - p.x, e.p.z - p.z).length() < r:
			_out(e, .55)
			n += 1
	for b in hot:
		for i in b.burn.keys():
			if b.pc[i].x.origin.distance_to(p) < r:
				b.burn.erase(i)
				cooling.append([b, i, 1.0])
				n += 1
	if n > 0:
		G.fx.puffs(p + Vector3(0, .5, 0), minf(r * .5, 2.5), "wind", 9, 1.2, Color(.86, .90, .96), 1.6, 0.0)


func _out(e: Dictionary, glow: float) -> void:
	e.erase("burn")
	G.world.burning.erase(e)
	e["em"] = glow
	embers.append(e)


func clear() -> void:
	cells.clear()
	embers.clear()
	hot.clear()
	cooling.clear()
	_dark()


func _dark() -> void:
	mm.visible_instance_count = 0
	for l in lamps:
		l.light_energy = 0
	snd.stop()


func _process(dt: float) -> void:
	dt *= G.ts
	if G.player == null or dt <= 0:
		return
	tick -= dt
	if tick > 0:
		return
	var d := .12 - tick
	tick = .12
	var W = G.world
	if cells.is_empty() and W.burning.is_empty() and hot.is_empty() and embers.is_empty() and cooling.is_empty():
		_dark()
		return
	tongues.clear()
	_grass(d)
	_trees(d)
	_houses(d)
	for e in embers.duplicate():
		e.em -= d * .2
		if not e.on or e.em <= 0:
			embers.erase(e)
			e.em = 0.0
		W.cust(e)
	for c in cooling.duplicate():
		c[2] -= d * .3
		var q: Dictionary = c[0].pc[c[1]]
		if c[2] <= 0 or not q.on or c[0].burn.has(c[1]):
			cooling.erase(c)
		if q.on and not c[0].burn.has(c[1]):
			W.B.char_(c[0], q, maxf(0.0, c[2]))
	hurt_t -= d
	if hurt_t <= 0:
		hurt_t = .4
		_burn_feet()
	var cam: Vector3 = G.player.cam.global_position
	var n := mini(tongues.size(), MAXF)
	for i in n:
		var q: Array = tongues[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * q[1]), q[0]))
		mm.set_instance_custom_data(i, Color(q[2], q[3], 0, 0))
	mm.visible_instance_count = n
	# a few lights hop between the nearest flames
	var best := 1e9
	for i in lamps.size():
		var l: OmniLight3D = lamps[i]
		if n == 0:
			l.light_energy = lerpf(l.light_energy, 0, .3)
			continue
		var at_: Vector3 = l.global_position - Vector3(0, 1.2, 0)
		var by := 0.0      # how much fire there still is where it stands
		for k in n:
			if tongues[k][3] > by and tongues[k][0].distance_squared_to(at_) < 5.0:
				by = tongues[k][3]
				if by > .95:
					break
		if by < .05 and l.light_energy > .1:      # none: it goes out with it
			l.light_energy *= .35
			continue
		var pick: Array = tongues[randi() % n]
		if by < .05 or pick[3] > .3 and (pick[0].distance_to(cam) < l.global_position.distance_to(cam) - 4 or randf() < .02):
			l.global_position = pick[0] + Vector3(0, 1.2, 0)
			by = pick[3]
		l.light_energy = (2.4 + randf() * .9) * clampf(by, 0.0, 1.0)
	for i in mini(n, 24):
		var q: Array = tongues[randi() % n]
		if q[0].distance_to(cam) < best:
			best = q[0].distance_to(cam)
			snd.global_position = q[0]
	if n == 0:
		snd.stop()
	if n > 0 and not snd.playing:
		var s = Sfx.stream("fire_loop")
		if s:
			snd.stream = s
			snd.play()
	snd.volume_db = lerpf(-12.0, 2.0, clampf(n / 60.0, 0, 1)) if n > 0 else -60.0


func _grass(d: float) -> void:
	var T = G.terrain
	var wind := Vector2(1, .55).normalized()
	for k in cells.keys():
		var c: Dictionary = cells[k]
		c.t += d
		var st: float = minf(1.0, c.t * 2.0) * minf(1.0, (c.l - c.t) * 1.4)
		if c.t > c.l:
			cells.erase(k)
			continue
		if c.t > 1.0 and not c.lit:
			c.lit = true
			T.daub(c.p, 1.9, 0, .82)
			for e in G.world.near(c.p, 1.6):
				if randf() < .6:
					ignite(e)
			for b in G.world.B.by(c.p, 1.5):
				if b.alive > 0 and b.p.distance_to(c.p) < b.r + 1.5:
					ignite_build(b, c.p + Vector3(0, .8, 0), 1.5)
		tongues.append([c.p + Vector3(sin(c.ph * 40) * .5, -.05, cos(c.ph * 40) * .5), .95 + c.ph * .5, c.ph, st])
		tongues.append([c.p + Vector3(cos(c.ph * 70) * .7, -.05, sin(c.ph * 70) * .7), .6 + c.ph * .4, c.ph + .37, st])
		if c.t > .5 and c.g < 11 and not G.net.client and randf() < d * 1.5 * (1.0 - c.g / 13.0):
			var a := randf() * TAU
			var v := Vector2(cos(a), sin(a))
			if randf() < .55 + .45 * v.dot(wind):
				_cell(c.p + Vector3(v.x, 0, v.y) * CELL * 1.1, c.g + 1)


func _trees(d: float) -> void:
	var W = G.world
	for e in W.burning.duplicate():
		if not e.on:
			W.burning.erase(e)
			e.erase("burn")
			continue
		e.burn += d
		var k: float = e.burn / e.dur
		e["ch"] = maxf(e.get("ch", 0.0), smoothstep(.08, .85, k))
		e["em"] = minf(1.0, k * 4.0)
		W.cust(e)
		var str_: float = minf(1.0, k * 5.0) * minf(1.0, (1.08 - k) * 4.0)
		var n := 2 if e.tall < 1.6 else 6
		for i in n:
			var a: float = i * 2.4 + e.ph * 6.0
			var y: float = e.tall * (.06 + .78 * i / n) * minf(1.0, .25 + k * 3.0)
			var r: float = (.18 + .16 * (i % 3)) * minf(e.tall * .33, 2.4)
			tongues.append([e.p + Vector3(cos(a) * r, y, sin(a) * r), clampf(e.tall * .30, .6, 2.4) * (.8 + .4 * fmod(i * .37 + e.ph, 1.0)), fmod(e.ph + i * .29, 1.0), str_])
		if G.net.client:   # how it ends is up to the host
			if randf() < d * .9 and G.player.global_position.distance_to(e.p) < 60:
				G.fx.puffs(e.p + Vector3(0, e.tall, 0), .7, "fire", 2, 2.4, Color(.20, .17, .20), 2.6, .02)
			if k > 1.6:
				_out(e, .6)
			continue
		if randf() < d * 1.1:
			_cell(e.p + G.disc(2.6), 2)
		if k > .2 and randf() < d * .55:
			for o in W.near(e.p, 4.5 + e.tall * .28):
				if not o.has("burn") and randf() < .4:
					ignite(o)
					break
		if k > .25 and randf() < d * .5:
			for b in W.B.list:
				if b.alive > 0 and b.p.distance_to(e.p) < b.r + 3:
					ignite_build(b, e.p + Vector3(0, 2, 0), 3.0)
		if randf() < d * .9 and G.player.global_position.distance_to(e.p) < 60:
			G.fx.puffs(e.p + Vector3(0, e.tall, 0), .7, "fire", 2, 2.4, Color(.20, .17, .20), 2.6, .02)
		if k >= 1.0:
			if e.tall < 1.7:
				W.burning.erase(e)
				e.erase("burn")
				W.vanish(e)
				G.fx.burst(e.p + Vector3(0, .3, 0), "fire", 8, 2, .2, .8)
			elif randf() < .2:   # most stay up, black and glowing
				W.burning.erase(e)
				W.fell(e, G.disc(1.0))
			else:
				e.hp = minf(e.hp, 14.0)
				_out(e, 1.0)
				G.net.note(2, "out_in", [e.id, 1.0], true)


func _houses(d: float) -> void:
	for b in hot.duplicate():
		if b.burn.is_empty():
			hot.erase(b)
			continue
		var real: bool = not G.net.client
		var nb: Array = G.world.B.neighbours(b) if real else []
		var lit := PackedInt32Array()
		var fell_ := 0
		for i in b.burn.keys():
			if not b.burn.has(i):
				continue
			var q: Dictionary = b.pc[i]
			if not q.on:
				b.burn.erase(i)
				continue
			b.burn[i] += d
			var t: float = b.burn[i]
			q.ch = smoothstep(0.0, 4.5, t)
			G.world.B.char_(b, q, minf(1, t))
			if (i + int(t)) % 2 == 0 or q.k != "p_shingle":
				var ph := fmod(i * .173, 1.0)
				var ax: Vector3 = q.x.basis.x.normalized() * q.half.x * (ph * 1.6 - .8)
				tongues.append([q.x.origin + ax + Vector3(0, .02, 0), .9 + ph * .7, ph, minf(1.0, t) * minf(1.0, (8.5 - t) * .8)])
			if real and t > .8 and randf() < d * 1.0 and b.burn.size() < 170:
				var o: Array = nb[i].pick_random() if nb[i].size() > 0 else [i]
				var j: int = o[0]
				if b.pc[j].on and b.pc[j].k in G.world.B.WOODY:
					if not b.burn.has(j) and b.pc[j].ch < .5:
						b.burn[j] = 0.0
						lit.append(j)
				elif randf() < .5 and nb[j].size() > 0:  # licks past plaster and stone
					var m: int = nb[j].pick_random()[0]
					if b.pc[m].on and b.pc[m].k in G.world.B.WOODY and not b.burn.has(m) and b.pc[m].ch < .5:
						b.burn[m] = 0.0
						lit.append(m)
			if not real and t > 11.0:
				b.burn.erase(i)
				cooling.append([b, i, 1.0])
			elif real and t > 7.0 + fmod(i * .37, 2.0):
				G.world.B.drop_piece(b, i)
				fell_ += 1
		if lit.size() > 0:
			G.net.note(2, "build_in", [b.n, lit], true)
		if fell_ > 0:
			G.world.B.settle(b)
		if randf() < d * 2.0:
			var i = b.burn.keys().pick_random() if b.burn.size() > 0 else null
			if i != null:
				G.fx.puffs(b.pc[i].x.origin + Vector3(0, 1, 0), 1.0, "fire", 3, 2.6, Color(.18, .15, .18), 3.0, .02)
				_cell(b.pc[i].x.origin + G.disc(2.0), 3)


func _burn_feet() -> void:
	if cells.is_empty():
		return
	for c in G.creatures.duplicate():
		if G.net.client or c.kind == "player":
			continue
		if G.prey(c) and c.global_position.y < G.terrain.h(c.global_position.x, c.global_position.z) + 1.2 and cells.has(_key(c.global_position)):
			if not "fire" in c.d.res:
				if c.kind in G.NPC and not c.has("burn"):      # the grass did that
					c.by = c.blame()
				c.put("burn", 3.0)
	var p = G.player
	if cells.has(_key(p.global_position)) and p.global_position.y < G.terrain.h(p.global_position.x, p.global_position.z) + 1.0 and not p.has_buff("fire"):
		p.damage(5, "fire")
