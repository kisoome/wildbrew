extends Node3D
## The top of a mountain, once it no longer belongs to the rest of it.
## A flat cut takes everything above a plane out of the land and hands it over as a few heavy pieces.
## They slide off together, tip over the edge one by one, come down, and are ground again where they stop.
const G_ := 21.0
const GRIP := .12         # a cut flatter than this (about 7 degrees) holds what lies on it
const DRAG := .05         # and this is what it costs to keep sliding
const Line := preload("res://scripts/line.gd")
var T = null
var live := {}        # id -> one cut and its pieces
var last := []        # the last things weighed, and what they weighed
const ALSO := 1000000000000   # between the numbers of two hills that one cut takes
const SEAMS := 24
var took := []
var think := 0
var seams := []       # cuts that nothing slid off: a line in the rock that stays
var seam_v := 0
var seam_t: ImageTexture


## where the blade went through and left everything in its place: exactly the stroke, seen from where it was drawn.
## An upright one also parts the land: what is cut off later comes away along it
func _seam(K: Dictionary, mid: Vector2, rad: float, how := {}) -> void:
	var most := 0.0
	var lift := 0.0
	for i in Line.N:
		most = maxf(most, absf(K.tab[i]))
		if K.has("lift"):
			lift = maxf(lift, absf(K.lift[i]))
	seams.append({"K": K, "most": most, "lift": lift, "mid": mid, "rad": rad, "hot": 1.0, "wall": K.n.y < .31, "born": G.now, "how": how})
	if seams.size() > SEAMS:
		seams.pop_front()
	seam_v += 1
	_show_seams()


func slit_(a: PackedFloat32Array, mid: Vector2) -> void:
	var K: Dictionary = Line.unpack(a)
	if not K.is_empty() and mid.is_finite():
		_seam(K, mid, 330.0)
		Sfx.at("slash", T.at(Vector3(mid.x, 0, mid.y)), 6, .5)
		for i in 15:   # what was in the gap comes out of it
			var d: Vector3 = Line.dir(K, i / 7.0 - 1.0)
			var q: Vector3 = T.ray(K.e + d * K.near, d, 300.0, false)
			var far := q.distance_to(K.e)
			if far < 295.0:
				G.fx.puffs(q - d * .5, clampf(.5 + far * .012, .6, 2.6), "earth", 4, 1.3, Color(.62, .53, .44), .6, -.6)
				if G.world and i % 2 == 0 and far > 14.0:
					G.world.scatter("p_stone0", q - d * .6, 2, 4, Vector3(0, 3, 0) - d * 2.0, clampf(.3 + far * .004, .3, 1.0), Color("a08a78"))


func _show_seams(all := true) -> void:
	var a := []
	var b := []
	var c := []
	var d := []
	var e := []
	for q in seams:
		var K: Dictionary = q.K
		a.append(Vector4(K.e.x, K.e.y, K.e.z, q.hot))
		b.append(Vector4(K.n.x, K.n.y, K.n.z, q.most))
		c.append(Vector4(K.c.x, K.c.y, K.c.z, K.half))
		d.append(Vector4(q.mid.x, q.mid.y, q.rad, K.near))
		e.append(q.lift)
	if all and seams.size() > 0:
		var im := Image.create_empty(Line.N, SEAMS, false, Image.FORMAT_RGF)
		for y in seams.size():
			var K: Dictionary = seams[y].K
			for x in Line.N:
				im.set_pixel(x, y, Color(K.tab[x], K.lift[x] if K.has("lift") else 0.0, 0))
		seam_t = ImageTexture.create_from_image(im)
	for m in [T.mat, T.caves.mat]:
		if a.size() > 0:
			m.set_shader_parameter("seam_a", a)
			if all:
				m.set_shader_parameter("seam_n", b)
				m.set_shader_parameter("seam_c", c)
				m.set_shader_parameter("seam_d", d)
				m.set_shader_parameter("seam_k", e)
				m.set_shader_parameter("seam_t", seam_t)
		m.set_shader_parameter("seams", a.size())


## the land there is as it was
func unseam(p: Vector3, r: float) -> void:
	_keep_seams(func(q): return q.mid.distance_to(Vector2(p.x, p.z)) > r)


func _keep_seams(f: Callable) -> void:
	var l := seams.filter(f)
	if l.size() != seams.size():
		seams = l
		seam_v += 1
		_show_seams()


## time runs backwards, R metres around p so far: no line that old is left in there
func unmake(p: Vector3, R: float) -> void:
	for m in [T.mat, T.caves.mat]:
		m.set_shader_parameter("unmade", Vector4(p.x, p.y, p.z, R))


## and now everywhere
func unmade(since: float) -> void:
	_keep_seams(func(q): return q.born > since)
	unmake(Vector3.ZERO, -1.0)


func setup(t) -> void:
	T = t
	# one grain of it, so that the card has met the material before the first mountain falls
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(.1, 0, 0), Vector3(0, 0, .1)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.RED, Color.RED, Color.RED])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := MeshInstance3D.new()
	m.mesh = am
	m.material_override = G.shader_mat("slab")
	m.position = Vector3(0, -60, 0)
	m.extra_cull_margin = 16000
	add_child(m)


func clear() -> void:
	for id in live:
		_free(live[id])
	live.clear()
	_keep_seams(func(_q): return false)


func _wait(S: Dictionary) -> void:
	if S.job >= 0:
		WorkerThreadPool.wait_for_task_completion(S.job)
		S.job = -1
	for c in S.bits:
		_done(c)


func _done(c: Dictionary) -> void:
	if c.job >= 0:
		WorkerThreadPool.wait_for_task_completion(c.job)
		c.job = -1
		if c.feet.size() < 3 or c.tri.is_empty():
			c.state = 4


func _free(S: Dictionary) -> void:
	_wait(S)
	for c in S.crumbs:
		_done(c)
	for c in S.bits + S.crumbs:
		if is_instance_valid(c.node):
			c.node.queue_free()


# ------------------------------------------------------------ what comes off
## The land over a plane, in squares of four metres, and which of them hang together
class Scale:
	var T
	var p: Vector3
	var g: Vector2
	var R := 0.0
	var me: Vector2
	var view: Vector2
	var ahead: Vector2
	var bent: PackedFloat32Array
	var eye: Vector2        # where the line was drawn from
	var walls := []         # upright cuts from before
	var side := PackedInt64Array()   # which side of each of those: two bits a piece
	var n := 0
	var x0 := 0
	var z0 := 0
	var ts := PackedFloat32Array()    # height over the plane
	var kind := PackedByteArray()     # 0 not looked at, 1 in reach, 2 beside the line or behind you, 3 out of reach
	var mark := PackedInt32Array()    # which search was here last
	var taken := PackedByteArray()
	var tag := 0

	func at(i: int) -> float:
		if kind[i] == 0:
			var cx := i % n
			var cz := i / n
			var x := x0 + cx * 4 + 2.0
			var z := z0 + cz * 4 + 2.0
			var y := p.y + (x - p.x) * g.x + (z - p.z) * g.y + Line.bend(bent, x, z)
			ts[i] = T.h(x, z) - y
			if walls.size() > 0 and ts[i] > .3:
				side[i] = beside(x, z, y + .5, y + ts[i])
			var to := Vector2(x, z) - me   # outwards from whoever drew it, never behind or on top of them
			if Vector2(x - p.x, z - p.z).length() > R - 8.0 or cx < 1 or cz < 1 or cx > n - 2 or cz > n - 2:
				kind[i] = 3
			elif to.length() < 9.0 or to.dot(ahead) < to.length() * .3 + 3.0 or view.y < 4.0 and absf(angle_difference(view.x, atan2(x - eye.x, eye.y - z))) > view.y:
				kind[i] = 2
			else:
				kind[i] = 1
		return ts[i]

	## 1 or 2 for every upright cut that goes all the way from y0 to y1 there
	func beside(x: float, z: float, y0: float, y1: float) -> int:
		var o := 0
		for j in walls.size():
			var a: Vector2 = Line.off(walls[j], Vector3(x, y0, z))
			if absf(a.y) <= 1.0 and absf(Line.off(walls[j], Vector3(x, y1, z)).y) <= 1.0:
				o |= (1 if a.x > 0 else 2) << (j * 2)
		return o

	## everything that hangs together with square i. What is thinner than `low` only holds on to it
	func piece(i0: int, low: float) -> Dictionary:
		tag += 1
		var todo := PackedInt32Array([i0])
		var idx := PackedInt32Array()
		var on := PackedByteArray()
		on.resize(n * n)
		var held := 0.0   # the section of what still joins it on, to the sides and at the back
		var back := 0.0
		var lip := 0.0
		var lean := 0.0
		var cut := {}
		var peak := 0.0
		var vol := 0.0
		var sx := 0.0
		var sz := 0.0
		while todo.size() > 0:
			var i := todo[todo.size() - 1]
			todo.remove_at(todo.size() - 1)
			if mark[i] == tag:
				continue
			mark[i] = tag
			var t := at(i)
			if t < .3:
				continue
			var x := x0 + (i % n) * 4 + 2.0
			var z := z0 + (i / n) * 4 + 2.0
			if kind[i] == 3:
				back += t * 4.0
				continue
			if kind[i] == 2:
				held += t * 4.0
				lip = maxf(lip, t)
				if view.y < 4.0:
					lean += signf(angle_difference(view.x, atan2(x - eye.x, eye.y - z))) * t
				continue
			if t < low:
				held += t * 4.0
				continue
			on[i] = 1
			idx.append(i)
			peak = maxf(peak, t)
			vol += t
			sx += x * t
			sz += z * t
			if walls.is_empty():
				todo.append(i + 1); todo.append(i - 1); todo.append(i + n); todo.append(i - n)
			else:
				for v in [i + 1, i - 1, i + n, i - n]:
					at(v)
					var x_ := side[i] ^ side[v]
					var open := true
					for j in walls.size():
						if (x_ >> (j * 2)) & 3 == 3:
							cut[j] = (side[i] >> (j * 2)) & 3
							open = false
					if open:
						todo.append(v)
		var area := idx.size() * 16.0
		var mid := Vector2(sx, sz) / maxf(vol, .001)
		var rad := 0.0
		for i in idx:
			rad = maxf(rad, Vector2(x0 + (i % n) * 4 + 2.0, z0 + (i / n) * 4 + 2.0).distance_squared_to(mid))
		return {"n": n, "x0": x0, "z0": z0, "on": on, "idx": idx, "peak": peak, "vol": vol * 16.0, "cells": idx.size(), "mid": mid, "rad": sqrt(rad) + 6.0,
			"held": lip > 7.0 or held > 20.0 + area * .08 or back > area * .15,   # a low lip snaps, a shoulder does not
			"cut": cut, "walls": walls, "side": lean * 4.0 / maxf(held, 1.0), "why": [int(lip), int(held), int(back)]}


## Everything above the plane through p, every hill for itself: one may come loose while the next holds.
## g: how much the plane climbs per metre of x and of z.
## `view` is the way the line faces and half its width: the blade goes no further than it was drawn.
## Where land goes on beyond that, the top is still attached there ("held"), and stays.
## Without a view, only what hangs together with the places in `from`.
## Gives back the biggest one, and all of them in "parts"
func weigh(p: Vector3, g: Vector2, from: PackedVector2Array, R: float, me: Vector2, view := Vector2(0, 9), bent := PackedFloat32Array()) -> Dictionary:
	var key := [p, g, from, R, me, view, bent, seam_v]
	for q in last:
		if q[0] == key and Engine.get_process_frames() - q[2] < 40:   # weighed a moment ago, on another thread
			return q[1]
	var s := Scale.new()
	var n := int(R / 4.0) * 2 + 1
	s.T = T; s.p = p; s.g = g; s.R = R; s.me = me; s.view = view; s.n = n
	s.ahead = (Vector2(p.x, p.z) - me).normalized() if view.y > 4.0 else Vector2(sin(view.x), -cos(view.x))
	s.bent = bent
	s.eye = Vector2(bent[0], bent[2]) if bent.size() > 0 else me
	for q in seams:
		if q.wall:
			s.walls.append(q.K)
	s.x0 = int(floor(p.x / 4.0)) * 4 - (n / 2) * 4
	s.z0 = int(floor(p.z / 4.0)) * 4 - (n / 2) * 4
	s.ts.resize(n * n)
	s.kind.resize(n * n)
	s.mark.resize(n * n)
	s.taken.resize(n * n)
	s.side.resize(n * n)
	var seeds := PackedInt32Array()
	if view.y < 4.0:   # all that the line passes over
		var f := Vector2(sin(view.x), -cos(view.x))
		var narrow := cos(minf(view.y, PI))
		for cz in range(1, n - 1):
			for cx in range(1, n - 1):
				var to := Vector2(s.x0 + cx * 4 + 2.0, s.z0 + cz * 4 + 2.0) - s.eye
				if to.dot(f) >= to.length() * narrow:
					seeds.append(cz * n + cx)
	else:
		for q in from:
			var cx := int(floor((q.x - s.x0) / 4.0))
			var cz := int(floor((q.y - s.z0) / 4.0))
			if cx > 0 and cz > 0 and cx < n - 1 and cz < n - 1:
				seeds.append(cz * n + cx)
	var parts := []
	for i in seeds:
		if s.taken[i] or s.at(i) < .3 or s.kind[i] != 1:
			continue
		var q := s.piece(i, .3)
		for k in q.idx:
			s.taken[k] = 1
		if q.cells < 6 or q.peak < 3.0 and view.y < 4.0:
			continue
		if q.held and q.peak > 10.0:   # a cliff does not stay up because a thin skirt runs on into the next hill
			var seen := {}
			for k in q.idx:
				if s.ts[k] >= 3.5 and not seen.has(k):
					var c := s.piece(k, 3.5)
					for v in c.idx:
						seen[v] = true
					if not c.held and c.cells >= 12 and c.peak > 8.0:
						parts.append(c)
						for v in c.idx:
							q.on[v] = 0
						q.cells -= c.cells
						q.vol -= c.vol
		if q.cells >= 6:
			parts.append(q)
	parts.sort_custom(func(a, b): return a.vol > b.vol)
	var o := {"parts": parts, "n": n, "x0": s.x0, "z0": s.z0, "on": PackedByteArray(), "peak": 0.0, "vol": 0.0, "cells": 0, "held": false, "side": 0.0, "mid": Vector2(p.x, p.z), "why": [0, 0, 0], "bend": bent}
	var top = null
	for q in parts:
		if top == null or top.held and not q.held:
			top = q
	if top != null:
		for k in ["on", "peak", "vol", "cells", "held", "side", "mid", "why"]:
			o[k] = top[k]
	for q in parts:
		q["bend"] = bent
	var l := last.duplicate()   # another thread may be reading the old one
	l.push_front([key, o, Engine.get_process_frames()])
	last = l.slice(0, 3)
	return o


func flat(S: Dictionary, x: float, z: float) -> float:
	return S.p.y + (x - S.p.x) * S.g.x + (z - S.p.z) * S.g.y + Line.bend(S.bend, x, z)


func slice_(id: int, o: Vector3, p: Vector3, g: Vector2, from: PackedVector2Array, R: float, sd: int, view := Vector2(0, 9), bent := PackedFloat32Array(), again := false) -> void:
	if live.has(id) or from.size() > 400 or live.size() > 60 or not Line.sound(bent):
		return
	g = g.limit_length(3.3)
	R = clampf(R, 20.0, 260.0)
	var me := Vector2(o.x, o.z)
	var j := 0
	var k := 0
	var mark := {}
	for q in weigh(p, g, from, R, me, view, bent).parts:
		if q.held or g.length() <= GRIP:
			if mark.is_empty() and not again:   # one line for all of it: the stroke itself, not the little it was allowed to go beyond that
				var b := bent
				if b.is_empty():
					var none := PackedFloat32Array()
					none.resize(Line.N)
					b = Line.bent(o, view.x, minf(view.y, 1.4), none, none)
				mark = Line.over(p, g, b, 1.0 + Vector2(b[0], b[2]).distance_to(me))
				_seam(mark, q.mid, 330.0, {"p": p, "g": g, "view": view, "bend": bent, "at": o})
		if q.held:
			_blade({"p": p, "g": g, "bend": bent}, o, q, k > 0)
		else:
			_off(id + j * ALSO, id, o, p, g, q, sd + j, k > 0)
			j += 1
		k += 1


## one of them goes
func _off(id: int, whose: int, o: Vector3, p: Vector3, g: Vector2, W: Dictionary, sd: int, quiet: bool) -> void:
	var S := {"id": id, "cut": whose, "p": p, "g": g, "bend": W.bend, "t": 0.0, "bits": [], "hold": [], "boss": Callable(), "sp": 0.0, "wait": .45, "snd": 0.0, "peak": W.peak, "going": false, "mine": false, "still": g.length() <= GRIP,
		# every key it will ever have: the workers read this while it is being filled in, and a dictionary must not grow under them
		"x0": 0, "z0": 0, "w": 0, "d": 0, "th": PackedFloat32Array(), "seeds": [], "step": 1, "u": Vector3.RIGHT, "along": Vector3.RIGHT, "ride": [], "seat": PackedInt32Array(), "crumbs": [], "cols": [], "tall": 9.0, "tip": [], "job": -1, "r": 1.0, "mid": Vector3.ZERO, "seen": false}
	shape(W, p, g)
	var X0: int = W.X0
	var Z0: int = W.Z0
	S["x0"] = X0
	S["z0"] = Z0
	S["w"] = W.w
	S["d"] = W.d
	var X1: int = X0 + S.w - 1
	var Z1: int = Z0 + S.d - 1
	var th: PackedFloat32Array = W.th
	S["th"] = th
	var many: int = W.ix.size()
	if S.still:   # cut clean through, and it does not care
		_break(S, many, sd)
		live[id] = S
		_blade(S, o, W, quiet)
		return
	var ix: PackedInt32Array = W.ix
	var hv: PackedFloat32Array = W.hv
	T.hold(Rect2i(X0, Z0, S.w - 1, S.d - 1))
	for i in many:
		T.hs[ix[i]] = hv[i]
	for i in W.px:
		T.paint[i] = 0
		T.paint[i + 2] = 255
	var rc := Rect2i(X0, Z0, S.w - 1, S.d - 1)
	T._touch(rc, true, true)
	# the land is lower at once, but nobody sees that before the pieces are there to be seen
	for z in range(Z0 / T.TL, Z1 / T.TL + 1):
		for x in range(X0 / T.TL, X1 / T.TL + 1):
			S.hold.append(z * T.TN + x)
			T.hd.erase(z * T.TN + x)
			T.pd.erase(z * T.TN + x)
	_break(S, many, sd)
	_riders(S, W)
	S["job"] = WorkerThreadPool.add_task(_seat.bind(S), true)
	live[id] = S
	_blade(S, o, W, quiet)


## how thick the lost part is, metre by metre, and what the land will be without it.
## Slow, so whoever has the time calls it from another thread first
func shape(W: Dictionary, p: Vector3, g: Vector2) -> void:
	if W.has("th"):
		return
	var n: int = W.n
	var on: PackedByteArray = W.on
	var near := PackedByteArray()   # the coarse squares, one wider all round
	near.resize(n * n)
	var a := Vector2i(n, n)
	var b := Vector2i.ZERO
	for i in n * n:
		if on[i]:
			var x := i % n
			var z := i / n
			a = Vector2i(mini(a.x, x), mini(a.y, z))
			b = Vector2i(maxi(b.x, x), maxi(b.y, z))
			for v in range(maxi(z - 1, 0), mini(z + 2, n)):
				for u in range(maxi(x - 1, 0), mini(x + 2, n)):
					near[v * n + u] = 1
	var bent: PackedFloat32Array = W.bend
	var H: int = T.H
	var N: int = T.N
	var X0: int = clampi(int(W.x0) + a.x * 4 - 5 + H, 1, N - 2)
	var Z0: int = clampi(int(W.z0) + a.y * 4 - 5 + H, 1, T.NZ - 2)
	var w: int = clampi(int(W.x0) + b.x * 4 + 9 + H, 1, N - 2) - X0 + 1
	var d: int = clampi(int(W.z0) + b.y * 4 + 9 + H, 1, T.NZ - 2) - Z0 + 1
	var th := PackedFloat32Array()
	th.resize(w * d)
	var ix := PackedInt32Array()
	var hv := PackedFloat32Array()
	var hs: PackedFloat32Array = T.hs
	for z in d:
		var cz := floori((Z0 + z - H - W.z0) / 4.0)
		if cz < 0 or cz >= n:
			continue
		var base := p.y + (X0 - H - p.x) * g.x + (Z0 + z - H - p.z) * g.y
		var i := (Z0 + z) * N + X0
		var bx: float = X0 - H - W.x0
		var wz: float = Z0 + z - H
		var b1: float = Line.bend(bent, X0 - H, wz)
		var b0 := b1
		for x in w:
			if x & 7 == 0 and bent.size() > 0:   # it bends slowly: every eight metres will do
				b0 = b1
				b1 = Line.bend(bent, X0 - H + x + 8, wz)
			var cx := floori((bx + x) / 4.0)
			if cx < 0 or cx >= n or not near[cz * n + cx]:
				continue
			var y := base + x * g.x + b0 + (b1 - b0) * (x & 7) * .125
			var t := hs[i + x] - y
			if t > 0.0:
				if W.cut.size() > 0 and _beyond(W, Vector3(X0 - H + x, y + .5, wz)):
					continue
				th[z * w + x] = t
				ix.append(i + x)
				hv.append(y)
	var px := PackedInt32Array()   # bare rock, except along the very edge
	for i in ix:
		var x := i % N - X0
		var z := i / N - Z0
		var j := z * w + x
		if x > 0 and z > 0 and x < w - 1 and z < d - 1 and th[j] > .8 and th[j - 1] > .0 and th[j + 1] > .0 and th[j - w] > .0 and th[j + w] > .0:
			px.append(i * 4)
	W["X0"] = X0
	W["Z0"] = Z0
	W["w"] = w
	W["d"] = d
	W["ix"] = ix
	W["hv"] = hv
	W["px"] = px
	W["th"] = th


## on the other side of an upright cut that this piece came away along
func _beyond(W: Dictionary, q: Vector3) -> bool:
	for j in W.cut:
		var a: Vector2 = Line.off(W.walls[j], q)
		if absf(a.y) <= 1.0 and (1 if a.x > 0 else 2) != W.cut[j]:
			return true
	return false


func thick(S: Dictionary, x: float, z: float) -> float:
	var fx: float = x + T.H - S.x0
	var fz: float = z + T.H - S.z0
	if fx < 0 or fz < 0 or fx >= S.w - 1 or fz >= S.d - 1:
		return 0.0
	var ix := int(fx)
	var iz := int(fz)
	fx -= ix; fz -= iz
	var i: int = iz * S.w + ix
	var th: PackedFloat32Array = S.th
	return lerpf(lerpf(th[i], th[i + 1], fx), lerpf(th[i + S.w], th[i + S.w + 1], fx), fz)


## how far (x, z) lies outside piece k. Neighbours share the same wandering border
func _out(S: Dictionary, k: int, x: float, z: float) -> float:
	var d := -1e9
	var b: Array = S.seeds
	var wob: float = T.nz[4].get_noise_2d(x * 1.3, z * 1.3) * 5.0 + T.nz[3].get_noise_2d(x * 2.0, z * 2.0) * 1.2 if b.size() > 1 else 0.0
	for j in b.size():
		if j != k:
			var v: Vector2 = b[j] - b[k]
			var m: Vector2 = (b[j] + b[k]) * .5
			d = maxf(d, (Vector2(x, z) - m).dot(v.normalized()) + (wob if k < j else -wob))
	return d


func _break(S: Dictionary, many: int, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var K := clampi(int(sqrt(float(many)) / 20.0), 1, 7)
	var seeds := []
	var apart := sqrt(float(many) / K) * .72
	for i in 900:
		if seeds.size() >= K:
			break
		var x: float = rng.randi_range(2, S.w - 3)
		var z: float = rng.randi_range(2, S.d - 3)
		var ok_: bool = S.th[int(z) * S.w + int(x)] > S.peak * .06
		var q := Vector2(x + S.x0 - T.H, z + S.z0 - T.H)
		for s in seeds:
			ok_ = ok_ and s.distance_to(q) > apart * (1.0 - i / 1200.0)
		if ok_:
			seeds.append(q)
	if seeds.is_empty():
		seeds.append(Vector2(S.p.x, S.p.z))
	S["seeds"] = seeds
	S["step"] = 1 if many < 9000 else (2 if many < 50000 else 3)
	# downhill along the cut
	var u: Vector2 = -S.g.normalized() if S.g.length() > .001 else Vector2.RIGHT   # straight down the slope, like anything else
	S["u"] = Vector3(u.x, 0, u.y)
	S["along"] = Vector3(u.x, S.g.dot(u), u.y).normalized()
	for k in seeds.size():
		var c := {"k": k, "job": -1, "node": null, "state": 0, "v": Vector3.ZERO, "w": Vector3.ZERO, "b": Basis.IDENTITY, "lean": .3, "t": 0.0, "feet": PackedVector3Array(), "base": PackedVector3Array(), "lull": 0.0, "hard": 0.0, "r": 5.0, "tall": 3.0, "c": Vector3.ZERO, "pos": Vector3.ZERO, "mesh": [], "moved": 0.0, "spin": rng.randf_range(-.12, .12), "hit": {}, "dust": 0.0, "asked": 0.0, "geo": PackedVector3Array(), "tri": PackedInt32Array()}
		c.job = WorkerThreadPool.add_task(_model.bind(S, c), true)
		S.bits.append(c)
	if not S.still:
		_crumbs(S, many, rng)


# ------------------------------------------------------------ what it breaks into
## Big lumps: columns with wandering borders, and the tall ones broken across as well.
## They are made while the piece is still sliding, so nothing has to wait when it lands
func _crumbs(S: Dictionary, many: int, rng: RandomNumberGenerator) -> void:
	var vol := 0.0
	for t in S.th:
		vol += t
	var size := clampf(pow(vol, 1.0 / 3.0) * .34, 5.5, 17.0)
	var want := clampi(int(many / (size * size)), 2, 40)
	var cols := []
	for i in 1500:
		if cols.size() >= want:
			break
		var x: float = rng.randi_range(1, S.w - 2)
		var z: float = rng.randi_range(1, S.d - 2)
		var ok_: bool = S.th[int(z) * S.w + int(x)] > 1.2
		var q := Vector2(x + S.x0 - T.H, z + S.z0 - T.H)
		for v in cols:
			ok_ = ok_ and v.distance_to(q) > size * (1.05 - i / 3000.0)
		if ok_:
			cols.append(q)
	S["cols"] = cols
	S["tall"] = size * .95
	var tip := []
	for q in cols:
		tip.append(Vector2(rng.randf_range(-.35, .35), rng.randf_range(-.35, .35)))
	S["tip"] = tip
	for k in cols.size():
		var q: Vector2 = cols[k]
		var of := 0
		for j in S.seeds.size():
			if S.seeds[j].distance_to(q) < S.seeds[of].distance_to(q):
				of = j
		var nb := []
		for j in cols.size():
			if j != k and cols[j].distance_to(q) < size * 4.5:
				nb.append(j)
		var high := thick(S, q.x, q.y)
		var rows := maxi(1, ceili(high / S.tall - .3))
		for row in rows:
			var c := {"k": 100 + S.crumbs.size(), "of": of, "col": k, "row": row, "top": row == rows - 1, "nb": nb, "size": size, "job": -1, "node": null, "state": -1, "v": Vector3.ZERO, "w": Vector3.ZERO, "b": Basis.IDENTITY, "t": 0.0, "feet": PackedVector3Array(), "r": 3.0, "c": Vector3.ZERO, "pos": Vector3.ZERO, "mesh": [], "geo": PackedVector3Array(), "tri": PackedInt32Array(), "moved": 0.0, "asked": 0.0, "lull": 0.0, "down": 0.0, "dust": 0.0, "hits": 0, "lean": 1.0, "vol": 0.0, "bare": PackedByteArray()}
			c.job = WorkerThreadPool.add_task(_lump.bind(S, c), false)
			S.crumbs.append(c)


## how high over the cut the crack under row `row` runs
func _crack(S: Dictionary, c: Dictionary, row: int, x: float, z: float) -> float:
	var q: Vector2 = S.cols[c.col]
	var tip: Vector2 = S.tip[c.col]
	return maxf(0.0, row * S.tall + (x - q.x) * tip.x + (z - q.y) * tip.y + T.nz[3].get_noise_2d(x * 3.0, z * 3.0 + row * 50.0) * 1.6) if row > 0 else 0.0


func _rim(S: Dictionary, c: Dictionary, x: float, z: float) -> float:
	var d := -1e9
	var b: Array = S.cols
	var k: int = c.col
	var wob: float = T.nz[4].get_noise_2d(x * 2.4, z * 2.4) * 2.2 + T.nz[3].get_noise_2d(x * 3.0, z * 3.0) * .9
	for j in c.nb:
		var v: Vector2 = (b[j] - b[k])
		d = maxf(d, (Vector2(x, z) - (b[j] + b[k]) * .5).dot(v.normalized()) + (wob if k < j else -wob))
	return d


## one lump, closed all round
func _lump(S: Dictionary, c: Dictionary) -> void:
	var s: int = mini(S.step, 2)
	var q: Vector2 = S.cols[c.col]
	var reach: int = int(c.size * 1.9 / s)
	var w := reach * 2 + 1
	var idx := PackedInt32Array()
	idx.resize(w * w)
	idx.fill(-1)
	var up := PackedVector3Array()
	var low := PackedVector3Array()
	var hewn := PackedByteArray()
	var hi := PackedByteArray()
	var m := Vector3.ZERO
	var sum := 0.0
	for gz in w:
		for gx in w:
			var wx: float = q.x + (gx - reach) * s
			var wz: float = q.y + (gz - reach) * s
			var d := _rim(S, c, wx, wz)
			if d > s * 3.1:
				continue
			if d > 0:   # pulled back onto the border: first the rim, then the foot of the wall
				for i in 3:
					var wob: float = T.nz[4].get_noise_2d(wx * 2.4, wz * 2.4) * 2.2 + T.nz[3].get_noise_2d(wx * 3.0, wz * 3.0) * .9
					for j in c.nb:
						var v: Vector2 = (S.cols[j] - q).normalized()
						var e: float = (Vector2(wx, wz) - (S.cols[j] + q) * .5).dot(v) + (wob if c.col < j else -wob)
						if e > 0:
							wx -= v.x * e
							wz -= v.y * e
			var all := thick(S, wx, wz)
			var a := minf(_crack(S, c, c.row, wx, wz), all)
			var b := all if c.top else clampf(_crack(S, c, c.row + 1, wx, wz), a, all)
			var y := flat(S, wx, wz)
			if d >= s * 1.5:
				b = a
			elif d <= 0:
				var t := (b - a) * s * s
				m += Vector3(wx, y + (a + b) * .5, wz) * t
				sum += t
			idx[gz * w + gx] = up.size()
			up.append(Vector3(wx, y + b, wz))
			low.append(Vector3(wx, y + a - .02, wz))
			hewn.append(1 if d > 0 or b < all - .05 else 0)
			hi.append(1 if b - a > .05 else 0)
	if sum < 20.0:
		return
	c.vol = sum
	c.c = m / sum
	c.pos = c.c
	c.r = pow(sum * .24, 1.0 / 3.0)
	var tri := PackedInt32Array()
	var under := PackedInt32Array()
	var off := up.size()
	for z in w - 1:
		for x in w - 1:
			var a := idx[z * w + x]
			var b := idx[z * w + x + 1]
			var e := idx[z * w + w + x]
			var f := idx[z * w + w + x + 1]
			if a < 0 or b < 0 or e < 0 or f < 0 or hi[a] + hi[b] + hi[e] + hi[f] == 0:
				continue
			for v in [a, b, e, b, f, e]:
				tri.append(v)
			for v in [a, e, b, b, e, f]:
				under.append(v + off)
	if tri.is_empty():
		return
	var ps := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var hs := PackedVector2Array()
	var most: float = c.r * 2.0   # a lump, not a splinter
	for i in up.size():
		ps.append((up[i] - c.c).limit_length(most))
		hs.append(Vector2(9, 0))
		ns.append(Vector3.ZERO)
		cs.append(Color(hewn[i], 0, 0))
	for i in range(0, tri.size(), 3):
		var fn := (ps[tri[i + 2]] - ps[tri[i]]).cross(ps[tri[i + 1]] - ps[tri[i]])
		for v in 3:
			ns[tri[i + v]] += fn
	for i in ns.size():
		ns[i] = ns[i].normalized() if ns[i] != Vector3.ZERO else Vector3.UP
	var dn: Vector3 = -Vector3(-S.g.x, 1, -S.g.y).normalized()
	for i in low.size():
		ps.append((low[i] - c.c).limit_length(most))
		ns.append(dn)
		cs.append(Color(1, 1, 0))
	tri.append_array(under)
	# its corners: the furthest points of it in every direction
	var used := {}
	for i in tri:
		used[i] = true
	for n in 26:
		var z := 1.0 - (n + .5) / 13.0
		var h := sqrt(1.0 - z * z)
		var dir := Vector3(cos(n * 2.39996) * h, z, sin(n * 2.39996) * h)
		var best := -1e9
		var at_ := Vector3.ZERO
		for i in used:
			var e := ps[i].dot(dir)
			if e > best:
				best = e
				at_ = ps[i]
		c.feet.append(at_)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = ps
	out[Mesh.ARRAY_NORMAL] = ns
	out[Mesh.ARRAY_COLOR] = cs
	hs.resize(ps.size())
	out[Mesh.ARRAY_TEX_UV] = hs
	out[Mesh.ARRAY_INDEX] = tri
	c.geo = ps
	c.tri = tri
	var bare := PackedByteArray()
	for v in cs:
		bare.append(1 if v.r > .02 else 0)
	c.bare = bare
	c.mesh = out


## ready, out of sight, long before it is needed: one a frame
func _ready_one(S: Dictionary) -> void:
	for c in S.crumbs:
		if c.node == null and c.state == -1 and (c.job < 0 or WorkerThreadPool.is_task_completed(c.job)):
			_done(c)
			if c.state != 4:
				_wrap_up(S, c)
				return


func _wrap_up(_S: Dictionary, c: Dictionary) -> void:
	c.node = Node3D.new()
	c.node.visible = false
	add_child(c.node)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c.mesh)
	c.mesh = []
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = G.shader_mat("slab", {"org": c.c})
	c.node.add_child(mi)


## it hit something. From here on it is every lump for itself
func _shatter(S: Dictionary, c: Dictionary) -> void:
	var spin: Vector3 = c.w if c.state == 1 else Vector3.ZERO
	var wild := clampf(c.hard / 14.0, .2, 1.0)   # a hard landing throws them further
	c.state = 4
	_cloud(T.at(c.pos), c.r * 1.1, c)
	var turn: Basis = c.b
	for q in S.crumbs:
		if q.of != c.k or q.state != -1:
			continue
		_done(q)
		if q.state == 4:
			continue
		if q.node == null:
			_wrap_up(S, q)
		var arm: Vector3 = turn * (q.c - c.c)
		q.pos = c.pos + arm
		q.b = turn
		var out := Vector3(arm.x, 0, arm.z).normalized()
		q.v = c.v * randf_range(.45, .75) + spin.cross(arm) * .8 + (out * randf_range(1.5, 6.0) + Vector3(0, randf_range(0, 4.5), 0)) * wild
		q.w = spin * .7 + G.rv(1.2) * wild + Vector3.UP.cross(q.v) / maxf(q.r, 3.0) * .5
		q.moved = c.moved
		q.state = 5
		q.node.visible = true
		q.node.global_transform = Transform3D(q.b, q.pos)
	if is_instance_valid(c.node):
		for g in c.node.get_children():
			if g is MultiMeshInstance3D:
				for i in mini(6, g.multimesh.instance_count):
					G.fx.burst(c.node.global_transform * g.multimesh.get_instance_transform(i).origin + Vector3(0, 2, 0), "nature", 12, 5, .3, 1.0, 2)
		c.node.queue_free()
		c.node = null


## dust in the light: paler than the ground it came from, now and then a darker one
func _haze(c: Dictionary) -> Color:
	var g := dirt(c)
	return g.lerp(Color(.5, .4, .4), .3) if randf() < .3 else g


## dust close by comes in smaller clouds, so that you can still see what is coming down
func _room(p: Vector3, s: float) -> float:
	var cam := get_viewport().get_camera_3d()
	return s if cam == null else minf(s, maxf(cam.global_position.distance_to(p) * .13, .8))


## a mountain has come down: a wall of dust rolls out from under it, and a column of it goes up
func _cloud(p: Vector3, r: float, c: Dictionary) -> void:
	for ring in 4:
		for i in 7 + ring * 2:
			var a: float = (i + randf() * .7) * TAU / (7 + ring * 2)
			var q: Vector3 = T.surf(p + Vector3(cos(a), 0, sin(a)) * r * (.55 + ring * .6))
			G.fx.puffs(q + Vector3(0, r * .16, 0), _room(q + Vector3(0, r * .16, 0), clampf(r * (.58 - ring * .06), 3.0, 13.0)), "earth", 8, 3.2 + ring * .6, _haze(c), 1.4, -.6)
		if ring < 2:
			for i in 4:
				G.fx.puffs(p + G.rv(r * .5) + Vector3(0, r * (.4 + i * .4), 0), _room(p + G.rv(r * .5) + Vector3(0, r * (.4 + i * .4), 0), clampf(r * .60, 3.0, 13.0)), "earth", 8, 3.8 + i * .5, _haze(c), 4.0, -.6)
		await get_tree().create_timer(.16, false).timeout
		if not is_inside_tree():
			return


## a tumbling lump: falls, strikes with its lowest corner, rolls, and comes to rest
func _tumble(S: Dictionary, c: Dictionary, dt: float) -> void:
	c.t += dt
	c.moved = minf(1.0, c.moved + dt * .8)
	c.v.y -= G_ * dt
	c.pos += c.v * dt
	var sp: float = c.w.length()
	if sp > .001:
		c.b = (Basis(c.w / sp, minf(sp, 5.0) * dt) * c.b).orthonormalized()
	var up := 0.0
	var arm := Vector3.ZERO
	var on := Vector3.ZERO   # the middle of what it stands on
	var many := 0
	var mass: float = .4 * c.r * c.r
	for f in c.feet:
		var a: Vector3 = c.b * f
		var q: Vector3 = c.pos + a
		var e: float = T.h(q.x, q.z) - q.y
		if e > -.5:
			on += a
			many += 1
		if e > 0:   # the deepest corner decides
			if e > up:
				up = e
				arm = a
	if up > 0:
		var n: Vector3 = T.normal(c.pos.x + arm.x, c.pos.z + arm.z)
		var old: Vector3 = c.v
		var vr: Vector3 = c.v + c.w.cross(arm)
		var vn := vr.dot(n)
		if vn < 0:
			var x := arm.cross(n)
			var j := -(1.0 + (.10 if vn < -7.0 else 0.0)) * vn / (1.0 + x.length_squared() / mass)
			c.v += n * j
			c.w += x * j / mass
			var vt := vr - n * vn
			var sl := vt.length()
			if sl > .01:
				var u := -vt / sl
				var y := arm.cross(u)
				var jt := minf(sl / (1.0 + y.length_squared() / mass), j * .75)
				c.v += u * jt
				c.w += y * jt / mass
		c.pos += n * minf(up * n.y, (3.0 + up * 8.0) * dt)
		c.down += dt
		# rock on rock: every moment on the ground costs a lot, and lying on three corners even more
		var drag := exp(-dt * (2.0 + c.down * 2.2 + (5.0 if many >= 3 and c.v.length() < 5.0 else 0.0)))
		c.w *= drag * drag
		c.v = Vector3(c.v.x * drag, c.v.y, c.v.z * drag)
		var hard = (old - c.v).length()
		if hard > 7.0 and c.hits < 4:
			c.hits += 1
			var p: Vector3 = T.surf(c.pos + arm)
			G.fx.puffs(p + Vector3(0, c.r * .2, 0), _room(p + Vector3(0, c.r * .2, 0), 2.6 + c.r * .85), "earth", 10, 3.2, _haze(c), 1.2, -.6)
			if c.hits == 1:
				if S.snd < .4:
					S.snd = .55
					Sfx.at("boom_l", p, 2 + c.r * .5, randf_range(.8, 1.1))
				G.fx.shake(minf(.5, c.r * .04), p)
				G.world.scatter("p_stone0", p + Vector3(0, 1, 0), 4, 8, c.v * .3 + Vector3(0, 4, 0), .8 + c.r * .08, Color("a08a78"))
				if T.pond(p.x, p.z) > p.y + .4:
					T.pour_(p, c.r * 1.6, .2, Vector3.ZERO, 7.0)
				if S.boss.is_valid():
					S.boss.call(c, p)
	elif c.pos.y < -60:
		c.state = 4
		return
	c.dust -= dt
	if c.dust <= 0:   # it trails dust through the air, and ploughs up more along the ground
		c.dust = randf_range(.16, .30)
		var fast: float = c.v.length()
		if up > 0 and fast > 2.0:
			G.fx.puffs(T.surf(c.pos + arm), _room(T.surf(c.pos + arm), 1.8 + c.r * .50), "earth", 6, 2.6, _haze(c), 1.0, -.6)
		elif fast > 5.0:
			G.fx.puffs(c.pos, _room(c.pos, 1.4 + c.r * .36), "earth", 4, 1.9, _haze(c), .3, -.6)
	# leaning over with nothing under it is not lying still, however slowly it starts to go
	var over := Vector2(on.x, on.z).length() / many if many > 0 else 99.0
	if many > 0 and over > c.r * .30 and c.down < 2.0:
		c.w += Vector3(-on.z, 0, on.x) / (many * c.r * c.r) * G_ * .5 * dt
	var calm: bool = up > 0 and c.v.length() < 2.0 and c.w.length() < .5 and (over < c.r * .45 or c.down > 1.6)
	c.lull = c.lull + dt if calm else 0.0
	if c.lull > .12 or c.down > 2.6 or c.t > 8.0:
		c.state = 6
		c.t = 0.0
		c.v = Vector3.ZERO
		c.w = Vector3.ZERO


## they do not go through each other
func _apart(l: Array, dt: float) -> void:
	for i in l.size():
		var a: Dictionary = l[i]
		for j in range(i + 1, l.size()):
			var b: Dictionary = l[j]
			var d: Vector3 = b.pos - a.pos
			var far: float = (a.r + b.r) * .86
			if absf(d.x) > far or absf(d.z) > far or absf(d.y) > far:
				continue
			var e := d.length()
			if e < far and e > .01:
				var n := d / e
				var ma: float = a.vol / (a.vol + b.vol)
				if far - e < .12 * far:   # touching is not pushing: no trembling
					continue
				var push := minf(far - e, 5.0 * dt)
				if a.state == 5:
					a.pos -= n * push * (1.0 - ma)
				if b.state == 5:
					b.pos += n * push * ma
				var vn: float = (b.v - a.v).dot(n)
				if vn < 0:
					if a.state == 5:
						a.v += n * vn * (1.0 - ma)
					if b.state == 5:
						b.v -= n * vn * ma


## where its weight is and what it stands on
func _measure(S: Dictionary, c: Dictionary) -> void:
	var st := 2 if S.w * S.d < 12000 else 4
	var m := Vector3.ZERO
	var sum := 0.0
	var tall := 0.0
	var far := []
	far.resize(14)
	far.fill(-1e9)
	var ft := PackedVector3Array()
	ft.resize(14)
	var up := PackedVector3Array()
	up.resize(15)
	var best := []
	best.resize(15)
	best.fill(-1e9)
	var s: Vector2 = S.seeds[c.k]
	var gap := maxi(1, int(sqrt(float(S.w * S.d) / S.seeds.size() / 60.0) / st))
	for z in range(1, S.d - 1, st):
		for x in range(1, S.w - 1, st):
			var t: float = S.th[z * S.w + x]
			if t < .25:
				continue
			var wx: float = x + S.x0 - T.H
			var wz: float = z + S.z0 - T.H
			if _out(S, c.k, wx, wz) > 0:
				continue
			var y := flat(S, wx, wz)
			if ((x - 1) / st) % gap == 0 and ((z - 1) / st) % gap == 0:
				c.base.append(Vector3(wx, y, wz))
			m += Vector3(wx, y + t * .5, wz) * t
			sum += t
			tall = maxf(tall, t)
			for i in 14:
				var a := i * TAU / 14
				var e: float = (wx - s.x) * cos(a) + (wz - s.y) * sin(a)
				if e > far[i]:
					far[i] = e
					ft[i] = Vector3(wx, y, wz)
				if e * .6 + t > best[i]:
					best[i] = e * .6 + t
					up[i] = Vector3(wx, y + t, wz)
			if t > best[14]:
				best[14] = t
				up[14] = Vector3(wx, y + t, wz)
	if sum <= 0:
		return
	c.c = m / sum
	c.pos = c.c
	c.tall = tall
	for i in c.base.size():
		c.base[i] -= c.c
	var r := 0.0
	for q in ft:
		c.feet.append(q - c.c)
		c.feet.append((q - c.c) * .5 + Vector3(0, (flat(S, c.c.x, c.c.z) - c.c.y) * .5, 0))
		r += Vector2(q.x - c.c.x, q.z - c.c.z).length() / 14
	for q in up:   # and what it lands on when it falls over
		if q != Vector3.ZERO:
			c.feet.append(q - c.c)
	c.r = maxf(r, 2.0)
	var slim: float = tall / (2.0 * sqrt(sum * st * st / (tall * .5) / PI))   # slender ones go all the way over, whatever skirts they wear
	c.lean = lerpf(.12, 1.5, smoothstep(.35, .85, slim))


func _model(S: Dictionary, c: Dictionary) -> void:
	_measure(S, c)
	if c.feet.size() < 3:
		return
	var s: int = S.step
	var w: int = S.w / s + 2
	var idx := PackedInt32Array()
	idx.resize(w * (S.d / s + 2))
	idx.fill(-1)
	var ps := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var hs := PackedVector2Array()
	var low := PackedVector3Array()
	var hi := PackedByteArray()
	for z in range(0, S.d / s + 2):
		for x in w:
			var wx: float = x * s + S.x0 - T.H
			var wz: float = z * s + S.z0 - T.H
			var d := _out(S, c.k, wx, wz)
			if d > s * 3.1:
				continue
			if d > 0:   # over the border: pulled back onto it, first the rim and then the foot of the wall
				for i in 3:
					for j in S.seeds.size():
						if j != c.k:
							var v: Vector2 = (S.seeds[j] - S.seeds[c.k]).normalized()
							var q = (Vector2(wx, wz) - (S.seeds[j] + S.seeds[c.k]) * .5).dot(v)
							var wob: float = T.nz[4].get_noise_2d(wx * 1.3, wz * 1.3) * 5.0 + T.nz[3].get_noise_2d(wx * 2.0, wz * 2.0) * 1.2
							q += wob if c.k < j else -wob
							if q > 0:
								wx -= v.x * q
								wz -= v.y * q
			var t := thick(S, wx, wz) if d < s * 1.5 else 0.0
			var y := flat(S, wx, wz)
			var nx = thick(S, wx - s, wz) - thick(S, wx + s, wz) - S.g.x * 2 * s
			var nz_ = thick(S, wx, wz - s) - thick(S, wx, wz + s) - S.g.y * 2 * s
			idx[z * w + x] = ps.size()
			ps.append(Vector3(wx, y + t, wz) - c.c)
			hs.append(Vector2(t, 0))
			ns.append(Vector3(nx, 2.0 * s, nz_).normalized())
			cs.append(Color(1.0 if d > 0 else 0.0, 0, 0))
			low.append(Vector3(wx, y - .02, wz) - c.c)
			hi.append(1 if t > .01 else 0)
	var tri := PackedInt32Array()
	var under := PackedInt32Array()
	var off := ps.size()
	for z in S.d / s + 1:
		for x in w - 1:
			var a := idx[z * w + x]
			var b := idx[z * w + x + 1]
			var e := idx[z * w + w + x]
			var f := idx[z * w + w + x + 1]
			if a < 0 or b < 0 or e < 0 or f < 0 or hi[a] + hi[b] + hi[e] + hi[f] == 0:
				continue
			for q in [a, b, e, b, f, e]:
				tri.append(q)
			for q in [a, e, b, b, e, f]:
				under.append(q + off)
	if tri.is_empty():
		return
	tri.append_array(under)
	var dn: Vector3 = -Vector3(-S.g.x, 1, -S.g.y).normalized()
	ps.append_array(low)
	for i in low.size():
		ns.append(dn)
		cs.append(Color(1, 1, 0))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = ps
	out[Mesh.ARRAY_NORMAL] = ns
	out[Mesh.ARRAY_COLOR] = cs
	hs.resize(ps.size())
	out[Mesh.ARRAY_TEX_UV] = hs
	out[Mesh.ARRAY_INDEX] = tri
	c.geo = ps
	c.tri = tri
	c.mesh = out


## whatever grew up there comes along
func _riders(S: Dictionary, W: Dictionary) -> void:
	if G.world == null:
		return
	var r: float = maxf(S.w, S.d) * .72
	var mid := Vector3(S.x0 + S.w * .5 - T.H, 0, S.z0 + S.d * .5 - T.H)
	for e in G.world.near(mid, r):
		if e.has("solid"):
			continue
		var t := thick(S, e.p.x, e.p.z)
		if t < .4 or e.p.y < flat(S, e.p.x, e.p.z):
			continue
		G.world.vanish_(e)
		S.ride.append(e)


func _seat(S: Dictionary) -> void:
	var o := PackedInt32Array()
	for e in S.ride:
		var bk := 0
		var bd := 1e9
		for k in S.seeds.size():
			var d := _out(S, k, e.p.x, e.p.z)
			if d < bd:
				bd = d
				bk = k
		o.append(bk)
	S.seat = o


func _dress(S: Dictionary, c: Dictionary) -> void:
	var by := {}
	var me: int = c.k
	for n in S.ride.size():
		if S.seat[n] == me:
			var e: Dictionary = S.ride[n]
			if not by.has(e.k):
				by[e.k] = []
			by[e.k].append(Transform3D(Basis(Vector3.UP, e.ry).scaled(Vector3.ONE * e.s), e.p - c.c))
	for k in by:
		var row: Array = G.world.TREE[k]
		for far in ([false, true] if row[4] == 1 else [false]):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = G.prop_mesh("far_" + k if far else k, -float(row[3]) if far else float(row[3]))
			mm.instance_count = by[k].size()
			for i in by[k].size():
				mm.set_instance_transform(i, by[k][i])
				mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			c.node.add_child(n)


# ------------------------------------------------------------ the blade
func _blade(S: Dictionary, o: Vector3, W: Dictionary, quiet := false) -> void:
	var up := Vector3(-S.g.x, 1, -S.g.y).normalized()
	var mid := Vector3(W.mid.x, 0, W.mid.y)
	mid.y = flat(S, mid.x, mid.z)
	var r := sqrt(W.cells * 16.0 / PI) * 1.25 + 6.0
	S["r"] = r
	S["mid"] = mid
	var cols := [Color(2.6, 2.6, 2.6), Color("cfe0ff"), Color("6f92ff")]
	var m: MeshInstance3D = G.fx.mi(G.fx.disc_mesh(), G.fx.swirl_mat(cols, {"rep": Vector2(3, 1), "scroll": Vector2(3.0, .0), "cut": .30, "fade_a": .05, "fade_b": .0, "power": 2.2}))
	m.extra_cull_margin = 600
	var d := mid - o
	d.y = 0
	d = d.normalized() if d.length() > 1 else Vector3.FORWARD
	var side := d.cross(up).normalized()
	var bs := Basis(side, up, side.cross(up).normalized())
	var from := mid - d * (r + 14.0)
	from.y = flat(S, from.x, from.z)
	var to := mid + d * (r + 40.0)
	to.y = flat(S, to.x, to.z)
	var rad := clampf(r * .22, 4.0, 16.0)
	m.global_transform = Transform3D(bs.scaled(Vector3(rad, rad, rad)), o)
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", from, .10)
	tw.tween_property(m, "global_position", to, .22)
	tw.tween_callback(m.queue_free)
	var sheet: MeshInstance3D = G.fx.mi(G.fx.disc_mesh(), G.fx.swirl_mat(cols, {"rep": Vector2(2, 1), "scroll": Vector2(.6, .0), "cut": .20, "fade_a": .0, "fade_b": .0, "power": 2.2}))
	sheet.extra_cull_margin = 600
	sheet.global_transform = Transform3D(bs.scaled(Vector3(r, r, r) * .3), mid)
	var t2 := sheet.create_tween()
	t2.tween_interval(.12)
	t2.tween_property(sheet, "global_transform", Transform3D(bs.scaled(Vector3(r, r, r) * 1.2), mid), .16)
	G.fx.tween_mat(sheet.material_override, "prog", 0.0, 1.0, .35, .22)
	G.fx.free_later(sheet, .6)
	if not quiet:
		Sfx.at("slash", from, 10, .45)


# ------------------------------------------------------------ how it goes
func _process(dt0: float) -> void:
	var warm := false
	for q in seams:
		if q.hot > 0:
			q.hot = maxf(0.0, q.hot - dt0 * .7)
			warm = true
	if warm:
		_show_seams(false)
	if live.is_empty():
		return
	var dt: float = minf(dt0, .05) * G.ts
	var laid := false
	var tq := Time.get_ticks_usec()
	for id in live.keys():
		var S: Dictionary = live[id]
		if not _shown(S):
			continue
		S.t += dt
		if S.t < S.wait:
			continue
		if S.still:
			if S.t > 2.2:
				_free(S)
				live.erase(id)
			continue
		if not S.going:
			S.going = true
			Sfx.at("rubble", S.mid, 10, .35)
			G.fx.shake(.5, S.mid)
		S.sp += G_ * (S.g.length() - DRAG) / sqrt(1.0 + S.g.length_squared()) * dt
		S.snd -= dt
		if S.snd <= 0:
			S.snd = .55
			var on := false
			for c in S.bits:
				on = on or c.state < 3
			if on:
				Sfx.at("rubble", S.mid, 7, randf_range(.32, .5))
				G.fx.shake(.22, S.mid)
		var left := false
		for c in S.bits:
			if c.state < 4:
				left = true
				_move(S, c, dt)
				if is_instance_valid(c.node):
					c.node.global_transform = Transform3D(c.b, c.pos)
					c.node.get_child(0).material_override.set_shader_parameter("moved", c.moved)
		var go := []
		for c in S.crumbs:
			if c.state == 5 or c.state == 6 or c.state == 3:
				go.append(c)
			if c.state != 4 and (c.state != -1 or S.bits[c.of].state < 4):
				left = true
		if go.size() > 0:
			_apart(go, dt)
			for c in go:
				if c.state == 5:
					_tumble(S, c, dt)
				elif c.state == 6 and not laid:   # one a frame
					laid = true
					c.state = 3
					if S.mine or not G.net.live:
						T.settle(S.id, c.k, c.pos - Vector3(0, c.r * .12, 0), c.b.get_rotation_quaternion())
				elif c.state == 3:
					c.asked += dt
					if c.asked > 4.0:
						settle_(S.id, c.k, c.pos, c.b.get_rotation_quaternion())
				if is_instance_valid(c.node):
					c.node.global_transform = Transform3D(c.b, c.pos)
					c.node.get_child(0).material_override.set_shader_parameter("moved", c.moved)
		else:
			_ready_one(S)
		if not left:
			_free(S)
			live.erase(id)
	think = Time.get_ticks_usec() - tq


## have the models arrived? Then the land may show that it is lower
func _shown(S: Dictionary) -> bool:
	if S.seen:
		return true
	for c in S.bits:
		if c.job >= 0:
			if not WorkerThreadPool.is_task_completed(c.job):
				return false
	if S.job >= 0 and not WorkerThreadPool.is_task_completed(S.job):
		return false
	_wait(S)
	for c in S.bits:
		if c.state == 4:
			continue
		c.node = Node3D.new()
		add_child(c.node)
		c.node.global_position = c.pos
		var mi := MeshInstance3D.new()
		if c.mesh.size() > 0:
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c.mesh)
			mi.mesh = am
			c.mesh = []
		var m: ShaderMaterial = G.shader_mat("slab", {"org": c.c})
		m.set_shader_parameter("only", 1.0 if S.still else 0.0)
		G.fx.tween_mat(m, "glow", 1.0, 0.0, 1.5, .35)
		mi.material_override = m
		c.node.add_child(mi)
		_dress(S, c)
	S.ride = []
	S["seen"] = true
	for k in S.hold:
		T.hd[k] = true
		T.pd[k] = true
	return true


func _move(S: Dictionary, c: Dictionary, dt: float) -> void:
	c.t += dt
	c.dust -= dt
	match c.state:
		0:   # riding down the cut with the others
			c.v = S.along * S.sp
			c.pos += c.v * dt
			if c.dust <= 0:
				c.dust = randf_range(.10, .22)
				var f: Vector3 = c.pos + c.feet[(randi() % 14) * 2]
				G.fx.puffs(f, _room(f, clampf(1.4 + S.r * .022, 1.6, 4.0)), "earth", 6, 1.5, dirt(c), .6, -.6)
			var fw: Vector3 = c.pos + S.u * c.r * .25
			if T.h(fw.x, fw.z) < flat(S, fw.x, fw.z) - .8 or c.t > 20.0:
				c.state = 1
				c.t = 0.0
				c.w = Vector3.ZERO
			elif T.h(fw.x, fw.z) > flat(S, fw.x, fw.z) + 2.5 and S.sp > 1.0:   # into a wall, and there it stays
				c.hard = S.sp
				_crash(S, c)
				_shatter(S, c)
		1:
			_fall(S, c, dt)


## over the edge, and from here on nobody steers it. Its weight pulls, the edge holds up whatever still lies on it,
## and the turn it gets from that is the turn it keeps until it hits something
func _fall(S: Dictionary, c: Dictionary, dt: float) -> void:
	c.v.y -= G_ * dt
	c.pos += c.v * dt
	var sp: float = c.w.length()
	if sp > .001:
		c.b = (Basis(c.w / sp, sp * dt) * c.b).orthonormalized()
	var on := []
	var deep := 0.0
	var out := Vector3.UP
	var hard := 0.0   # how fast it runs into anything but the cut it lay on
	var landed := false
	for l in [c.base, c.feet]:
		for f in l:
			var a: Vector3 = c.b * f
			var q: Vector3 = c.pos + a
			var y: float = T.h(q.x, q.z)
			var e := y - q.y
			if e <= 0:
				continue
			var n: Vector3 = T.normal(q.x, q.z)
			var cut := absf(y - flat(S, q.x, q.z)) < .7 and thick(S, q.x, q.z) > .0
			on.append([a, n, .06 if cut else .65])
			if e * n.y > deep:
				deep = e * n.y
				out = n
			if not cut:
				landed = true
				hard = maxf(hard, -(c.v + c.w.cross(a)).dot(n))
	var I: float = (3.0 * c.r * c.r + c.tall * c.tall) / 12.0
	for k in (5 if on.size() > 0 else 0):
		for q in on:
			var a: Vector3 = q[0]
			var n: Vector3 = q[1]
			var vr: Vector3 = c.v + c.w.cross(a)
			var vn := vr.dot(n)
			if vn >= 0:
				continue
			var x := a.cross(n)
			var j := -vn / (1.0 + x.length_squared() / I)
			c.v += n * j
			c.w += x * j / I
			var vt := vr - n * vn
			var sl := vt.length()
			if sl > .01:
				var u := -vt / sl
				var z := a.cross(u)
				var jt := minf(sl / (1.0 + z.length_squared() / I), j * q[2])
				c.v += u * jt
				c.w += z * jt / I
	if deep > 0:
		c.pos += out * minf(deep, (1.5 + deep * 6.0) * dt)
		if c.dust <= 0:
			c.dust = randf_range(.08, .16)
			var a: Vector3 = on[randi() % on.size()][0]
			G.fx.puffs(T.surf(c.pos + a), _room(T.surf(c.pos + a), 2.4 + c.r * .14), "earth", 7, 2.2, _haze(c), .8, -.6)
	var calm: bool = on.size() > 2 and c.v.length() < 1.0 and c.w.length() < .12
	c.lull = c.lull + dt if calm else 0.0
	if hard > 9.0 or c.lull > .5 or c.t > 14.0:
		c["hard"] = hard
		if hard > 4.0:
			_crash(S, c)
		_shatter(S, c)
	elif landed and hard > 3.0 and c.asked <= 0:   # the first thud of one that does not break yet
		c.asked = .8
		Sfx.at("boom_l", T.at(c.pos), 4, .7)
		G.fx.shake(.4, c.pos)
	c.asked -= dt
	if c.pos.y < -60:
		c.state = 4


## how deep its lowest point is in the ground
func _sunk(c: Dictionary) -> float:
	var up := -1e9
	for f in c.feet:
		var q: Vector3 = c.pos + c.b * f
		up = maxf(up, T.h(q.x, q.z) - q.y)
	return up


func _crash(S: Dictionary, c: Dictionary) -> void:
	var p: Vector3 = T.at(c.pos)
	var big := clampf(c.r * .05, .25, 1.6)
	G.fx.shake(.5 + big, p)
	Sfx.at("boom_l", p, 6 + big * 3, .75 - big * .14)
	Sfx.at("rubble", p, 9, .5)
	for i in 7:
		var f: Vector3 = c.pos + c.b * c.feet[i * 4]
		f = T.surf(f)
		G.fx.puffs(f + Vector3(0, 1, 0), _room(f, 3.0 + c.r * .16), "earth", 9, 2.6, dirt(c), 1.4, -.6)
		if i % 2 == 0:
			G.world.scatter("p_stone0", f + Vector3(0, 2, 0), 5, 9 + c.r * .2, c.v * .4 + Vector3(0, 5, 0), 1.0 + c.r * .04, Color("a08a78"))
	if T.pond(p.x, p.z) > p.y + .4:
		G.fx.streaks(T.surf(p), "water", 40, 26, 1.6, 1.0, Vector3.UP)
		T.pour_(p, c.r * 1.3, .25, Vector3.ZERO, 9.0)
	if S.boss.is_valid():
		S.boss.call(c, p)


# ------------------------------------------------------------ and is land again
## the highest point of a piece over (x, z), or -999. Second: how far inside its outline that is
func _over(S: Dictionary, c: Dictionary, back: Basis, x: float, z: float) -> Vector2:
	var y: float = c.pos.y
	var q := Vector3.ZERO
	var t := 0.0
	var miss := 0.0
	for i in 5:
		q = back * (Vector3(x, y, z) - c.pos) + c.c
		t = thick(S, q.x, q.z)
		miss = flat(S, q.x, q.z) + t - q.y
		y += clampf(miss, -40.0, 40.0) * .92
	if t < .05 or absf(miss) > 2.5:
		return Vector2(-999, 0)
	var d := _out(S, c.k, q.x, q.z) if S.seeds.size() > 1 else -9.0
	return Vector2(y, -d) if d < 0 else Vector2(-999, 0)


func settle_(id: int, k: int, pos: Vector3, turn: Quaternion) -> void:
	if not live.has(id) or live[id].still:
		return
	var S: Dictionary = live[id]
	var c = null
	for b in S.bits + S.crumbs:
		if b.k == k and b.state != 4:
			c = b
	if c == null or not pos.is_finite() or not turn.is_finite():
		return
	c.pos = pos
	c.b = Basis(turn.normalized())
	_done(c)
	c.state = 4
	if k < 100:   # all of it at once, so nothing is left to crumble
		for q in S.crumbs:
			if q.of == k:
				q.state = 4
	if c.tri.is_empty():
		return
	var ps: PackedVector3Array = Transform3D(c.b, c.pos) * c.geo
	var tq := Time.get_ticks_usec()
	var lo := ps[0]
	var hi := ps[0]
	for f in c.feet:
		var q: Vector3 = c.pos + c.b * f
		lo = lo.min(q)
		hi = hi.max(q)
	var reach := maxf(hi.x - lo.x, hi.z - lo.z) * .5
	var rc: Rect2i = T._rect(lo - Vector3(4, 0, 4), 1).merge(T._rect(hi + Vector3(4, 0, 4), 1))
	var w: int = rc.size.x + 1
	var rows := []
	rows.resize((rc.size.y + 12) / 12)
	var tri: PackedInt32Array = c.tri
	var bare: PackedByteArray = []
	var paint_ := k >= 100
	if paint_:
		bare = c.bare
	var work := func(q: int) -> void:
		rows[q] = _lay(ps, tri, bare, rc, rc.position.y + q * 12, mini(rc.position.y + q * 12 + 12, rc.end.y + 1))
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, rows.size(), -1, true))
	var ys := PackedFloat32Array()
	var ls := PackedFloat32Array()
	var raw := PackedByteArray()
	for r in rows:
		ys.append_array(r[0])
		ls.append_array(r[1])
		raw.append_array(r[2])
	var rough: bool = c.lean > .3
	if k >= 100:
		_slump(ys, ls, rc, w)
	T.hold(rc)
	for z in range(2, rc.size.y - 1):
		var i: int = (rc.position.y + z) * T.N + rc.position.x
		var j := z * w
		for x in range(2, w - 2):
			var y := ys[j + x]
			var was: float = T.hs[i + x]
			if y <= was:
				continue
			var a := j + x
			var near := 1.0
			if k >= 100:
				pass
			elif ys[a - 1] < -900 or ys[a + 1] < -900 or ys[a - w] < -900 or ys[a + w] < -900:
				near = .45   # broken edges lean
			elif ys[a - 2] < -900 or ys[a + 2] < -900 or ys[a - 2 * w] < -900 or ys[a + 2 * w] < -900:
				near = .84
			# what hung in the air comes down: the land gets as much as there was, and no more
			T.hs[i + x] = was + (y - maxf(ls[j + x], was)) * near
			if rough and raw[j + x] or near < 1.0:
				T.paint[(i + x) * 4 + 2] = 255
	T._touch(rc, true, true)
	took.append(Time.get_ticks_usec() - tq)
	var wat: float = T.pond((lo.x + hi.x) * .5, (lo.z + hi.z) * .5)
	if wat > lo.y:   # what was there is pushed aside, not lifted
		T.pour_((lo + hi) * .5, reach * 1.35, -30.0, Vector3.ZERO, 12.0)
	if G.world:
		for e in G.world.near((lo + hi) * .5, reach * 1.42 + 4):
			if not e.has("solid") and T.h(e.p.x, e.p.z) > e.p.y + 1.0:
				G.world.vanish_(e)
	Sfx.at("rubble", pos, 6 if k < 100 else -2, .7)
	for i in (7 if k < 100 else 4):
		var f: Vector3 = T.at(c.pos + c.b * c.feet[i * 4 + 1])
		G.fx.puffs(f, _room(f, 2.4 + c.r * (.10 if k < 100 else .40)), "earth", 6, 3.0, dirt(c), .9, -.6)
	if is_instance_valid(c.node):   # the land takes over the moment the card has it
		var n: Node = c.node
		c.node = null
		for g in n.get_children():
			if g is MultiMeshInstance3D:
				for i in mini(5, g.multimesh.instance_count):
					G.fx.burst(n.global_transform * g.multimesh.get_instance_transform(i).origin + Vector3(0, 2, 0), "nature", 12, 5, .3, 1.0, 2)
		get_tree().create_timer(.07).timeout.connect(n.queue_free)


## A heap of rubble has no needles in it: what is too steep runs down to the squares beside it. Nothing is lost.
## Afterwards ys is the new land and ls what it was
func _slump(ys: PackedFloat32Array, ls: PackedFloat32Array, rc: Rect2i, w: int) -> void:
	var d := rc.size.y + 1
	var add := PackedFloat32Array()
	add.resize(ys.size())
	for z in d:
		var i: int = (rc.position.y + z) * T.N + rc.position.x
		for x in w:
			var a := z * w + x
			var was: float = T.hs[i + x]
			add[a] = ys[a] - maxf(ls[a], was) if ys[a] > was else 0.0
			ls[a] = was
	var side := [1, -1, w, -w]
	for pass_ in 7:
		var moved := false
		for z in range(3, d - 3):
			for x in range(3, w - 3):
				var a := z * w + x
				var t := add[a]
				if t < .05:
					continue
				var h := ls[a] + t
				for s in side:
					var e: float = h - ls[a + s] - add[a + s] - 1.5
					if e > 0:
						var m := minf(e * .36, t)
						add[a + s] += m
						t -= m
						h -= m
						moved = true
				add[a] = t
		if not moved:
			break
	for a in ys.size():
		ys[a] = ls[a] + add[a] if add[a] > .02 else -999.0


## the highest point of all those triangles over every metre of some rows. -999 where there is none
## Second: the lowest. Third: is that top a broken face?
func _lay(ps: PackedVector3Array, tri: PackedInt32Array, bare: PackedByteArray, rc: Rect2i, z0: int, z1: int) -> Array:
	var w := rc.size.x + 1
	var o := PackedFloat32Array()
	o.resize(w * (z1 - z0))
	o.fill(-999.0)
	var lo := PackedFloat32Array()
	lo.resize(o.size())
	lo.fill(9999.0)
	var raw := PackedByteArray()
	raw.resize(o.size())
	raw.fill(1)
	var X: float = rc.position.x - T.H
	var Z: float = z0 - T.H
	var rows := z1 - z0
	for n in range(0, tri.size(), 3):
		var a := ps[tri[n]]
		var b := ps[tri[n + 1]]
		var c := ps[tri[n + 2]]
		var za := ceili(minf(a.z, minf(b.z, c.z)) - Z - .001)
		if za >= rows:
			continue
		var zb := floori(maxf(a.z, maxf(b.z, c.z)) - Z + .001)
		if zb < 0:
			continue
		var det := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
		if absf(det) < .0001:
			continue
		var xa := maxi(ceili(minf(a.x, minf(b.x, c.x)) - X - .001), 0)
		var xb := mini(floori(maxf(a.x, maxf(b.x, c.x)) - X + .001), w - 1)
		for z in range(maxi(za, 0), mini(zb, rows - 1) + 1):
			var pz := z + Z - a.z
			for x in range(xa, xb + 1):
				var px := x + X - a.x
				var u := (px * (c.z - a.z) - (c.x - a.x) * pz) / det
				var v := ((b.x - a.x) * pz - px * (b.z - a.z)) / det
				if u > -.01 and v > -.01 and u + v < 1.01:
					var y := a.y + u * (b.y - a.y) + v * (c.y - a.y)
					if y > o[z * w + x]:
						o[z * w + x] = y
						if bare.size() > 0:
							raw[z * w + x] = bare[tri[n]]
					if y < lo[z * w + x]:
						lo[z * w + x] = y
	return [o, lo, raw]


## the colour of the dust this ground makes
func dirt(c: Dictionary) -> Color:
	var x := clampi(int((c.c.x + T.H) / 4.0), 0, 2047)
	var z := clampi(int((c.c.z + T.H) / 4.0), 0, 3071)
	var i := (z * 2048 + x) * 4
	var g := Color(T.cm[i] / 255.0, T.cm[i + 1] / 255.0, T.cm[i + 2] / 255.0).linear_to_srgb()
	var o := g.lerp(Color(.80, .72, .62), .62)
	return Color(snappedf(o.r, .1), snappedf(o.g, .1), snappedf(o.b, .1))   # few enough to keep


## everything lands now: a friend is about to be told what the world looks like
func hurry() -> void:
	for id in live.keys():
		_wait(live[id])
		if live[id].still:
			_free(live[id])
			continue
		for c in live[id].bits + live[id].crumbs:
			if c.state != 4 and c.state != -1:
				for i in 60:
					var up := _sunk(c)
					c.pos.y += up
					if absf(up) < .05:
						break
				settle_(id, c.k, c.pos, c.b.get_rotation_quaternion())
		for k in live[id].hold:
			T.hd[k] = true
			T.pd[k] = true
		_free(live[id])
	live.clear()


# ------------------------------------------------------------ for whoever stands on one
func top_at(x: float, z: float, y: float) -> float:
	var best := -999.0
	for id in live:
		var S: Dictionary = live[id]
		if S.still:
			continue
		for c in S.bits:
			if c.state < 4 and c.b.y.y > .8 and Vector2(x - c.pos.x, z - c.pos.z).length() < c.r * 2.2:
				var o := _over(S, c, c.b.inverse(), x, z)
				if o.x < y + 1.4:
					best = maxf(best, o.x)
	return best


func drift(p: Vector3) -> Vector3:
	for id in live:
		var S: Dictionary = live[id]
		if S.going:
			for c in S.bits:
				if c.state < 3 and c.b.y.y > .8 and Vector2(p.x - c.pos.x, p.z - c.pos.z).length() < c.r * 2.2:
					var o := _over(S, c, c.b.inverse(), p.x, p.z)
					if absf(o.x - p.y) < 1.2:
						return c.v
	return Vector3.ZERO

