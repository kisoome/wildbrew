extends RefCounted
## A stroke drawn on the screen, and the surface you get when it is carried straight outwards from the eye.
## Wherever you look at that surface from the same eye, it is exactly the line you drew: that is all the magic there is to it.
## A stroke is {e: eye, n: normal, c: middle, t: along, half: half its angle, tab: how far it bends off its own plane, near: where it starts}
const N := 33


static func _look(tab: PackedFloat32Array, at: int, u: float) -> float:   # u from -1 to 1
	var s := clampf(u * .5 + .5, 0.0, 1.0) * (N - 1)
	var i := mini(int(s), N - 2)
	return lerpf(tab[at + i], tab[at + i + 1], s - i)


## loose samples [where from -1 to 1, value, weight] into an even table
static func _table(l: Array, soft := 1) -> PackedFloat32Array:
	var sum := PackedFloat32Array()
	var wt := PackedFloat32Array()
	sum.resize(N)
	wt.resize(N)
	for i in l.size():   # along the pieces between the samples, so that a fast hand leaves no holes
		var a: Array = l[i]
		var b: Array = l[mini(i + 1, l.size() - 1)]
		var n := maxi(1, ceili(absf(b[0] - a[0]) * N))
		for k in n:
			var f := float(k) / n
			var s := clampf(lerpf(a[0], b[0], f) * .5 + .5, 0.0, 1.0) * (N - 1)
			var j := mini(int(s), N - 2)
			var v := lerpf(a[1], b[1], f)
			sum[j] += v * (1.0 - s + j)
			wt[j] += 1.0 - s + j
			sum[j + 1] += v * (s - j)
			wt[j + 1] += s - j
	var o := PackedFloat32Array()
	o.resize(N)
	var last := -1
	for i in N:
		if wt[i] > .02:
			o[i] = sum[i] / wt[i]
			for k in range(last + 1, i):
				o[k] = lerpf(o[last], o[i], float(k - last) / (i - last)) if last >= 0 else o[i]
			last = i
	for k in range(last + 1, N):
		o[k] = o[last] if last >= 0 else 0.0
	for r in soft:
		var q := o.duplicate()
		for i in range(1, N - 1):
			o[i] = q[i] * .5 + (q[i - 1] + q[i + 1]) * .25
	return o


## what was drawn. "way": "line", "loop" for anything that comes back over itself, "" for a click
static func read(e: Vector3, l: Array, near := 1.0, again := false) -> Dictionary:
	if l.size() < 2:
		return {"way": ""}
	var c0 := Vector3.ZERO
	var long := 0.0
	var wt := []
	for i in l.size():
		var w: float = .5 * ((l[i].angle_to(l[i - 1]) if i > 0 else 0.0) + (l[i].angle_to(l[i + 1]) if i < l.size() - 1 else 0.0)) + .0001
		wt.append(w)
		long += w
		c0 += l[i] * w
	if long < .05 or c0.length() < .01:
		return {"way": ""}
	c0 = c0.normalized()
	# on a flat sheet in front of the eye, straight things stay straight: the best line through it all
	var u := c0.cross(Vector3.UP if absf(c0.y) < .9 else Vector3.RIGHT).normalized()
	var v := u.cross(c0)
	var xs := PackedFloat64Array()
	var ys := PackedFloat64Array()
	var mx := 0.0
	var my := 0.0
	for i in l.size():
		var z: float = maxf(l[i].dot(c0), .17)
		xs.append(l[i].dot(u) / z)
		ys.append(l[i].dot(v) / z)
		mx += xs[i] * wt[i] / long
		my += ys[i] * wt[i] / long
	var sxx := 0.0
	var sxy := 0.0
	var syy := 0.0
	for i in l.size():
		sxx += (xs[i] - mx) * (xs[i] - mx) * wt[i]
		sxy += (xs[i] - mx) * (ys[i] - my) * wt[i]
		syy += (ys[i] - my) * (ys[i] - my) * wt[i]
	var th := .5 * atan2(2.0 * sxy, sxx - syy)
	var c := (c0 + u * mx + v * my).normalized()
	var n := c.cross(u * cos(th) + v * sin(th)).normalized()
	if n.y < 0:
		n = -n
	var t := n.cross(c)
	var lo := 9.0
	var hi := -9.0
	var al := PackedFloat32Array()
	for q in l:
		al.append(atan2(q.dot(t), q.dot(c)))
		lo = minf(lo, al[-1])
		hi = maxf(hi, al[-1])
	var half := (hi - lo) * .5
	var mid := (hi + lo) * .5
	var on := 0.0
	var off := 0.0
	var bend := 0.0
	var tab := []
	for i in l.size():
		var q: Vector3 = l[i]
		if i > 0:
			on += maxf(0.0, al[i] - al[i - 1])
			off += maxf(0.0, al[i - 1] - al[i])
		var be := q.dot(n) / maxf(Vector2(q.dot(t), q.dot(c)).length(), .05)
		bend = maxf(bend, absf(be))
		tab.append([(al[i] - mid) / maxf(half, .001), be])
	# a shape that closes is a shape. Anything else is a sweep, and what the hand did before and after it does not count
	var shut: bool = l[0].angle_to(l[-1]) < half * .5 and long > half * 3.2 and bend > half * .1
	if not shut and not again:
		var a := al.find(lo)
		var b := al.rfind(hi) if al.rfind(hi) > a else al.find(hi)
		if a > b:
			var z := a
			a = b
			b = z
		if b - a >= 2 and b - a < l.size() - 1:
			return read(e, l.slice(a, b + 1), near, true)
	var c2 := c * cos(mid) + t * sin(mid)
	if half < .02:
		return {"way": ""}
	return {"way": "loop" if shut or minf(on, off) > half * .7 or bend > half * .8 else "line", "e": e, "n": n, "c": c2, "t": n.cross(c2), "half": half, "tab": _table(tab), "near": near}


## the way you were looking at u, from -1 (one end) to 1 (the other)
static func dir(K: Dictionary, u: float) -> Vector3:
	var a: float = u * K.half
	return (K.c * cos(a) + K.t * sin(a) + K.n * _look(K.tab, 0, u)).normalized()


## how far q is from the surface, and where along it (inside from -1 to 1; 9 when it is on this side of where it starts)
static func off(K: Dictionary, q: Vector3) -> Vector2:
	var d: Vector3 = q - K.e
	var x: float = d.dot(K.c)
	var y: float = d.dot(K.t)
	var u := atan2(y, x) / K.half as float
	var h: float = d.dot(K.n) - sqrt(x * x + y * y) * _look(K.tab, 0, u)
	if K.has("lift"):
		h -= _look(K.lift, 0, u)
	return Vector2(h, u if x > K.near else 9.0)


## The same thing as heights over the land: a plane through p climbing by g, and what has to be added to it.
## Empty when it stands too upright for that
static func high(K: Dictionary) -> Dictionary:
	var n: Vector3 = K.n
	if n.y < .31:
		return {}
	var g := Vector2(-n.x / n.y, -n.z / n.y)
	var y0 := atan2(K.c.x, -K.c.z)
	var l := []
	var lo := 9.0
	var hi := -9.0
	for i in 65:
		var d := dir(K, i / 32.0 - 1.0)
		var f := Vector2(d.x, d.z)
		var w := f.length()
		if w < .05:   # straight up
			return {}
		var a := angle_difference(y0, atan2(d.x, -d.z))
		l.append([a, (d.y - f.dot(g)) / w])
		lo = minf(lo, a)
		hi = maxf(hi, a)
	var half := maxf((hi - lo) * .5, .01)
	if half > 1.45:
		return {}
	var mid := (hi + lo) * .5
	for q in l:
		q[0] = (q[0] - mid) / half
	l.sort_custom(func(a, b): return a[0] < b[0])
	return {"g": g, "yaw": wrapf(y0 + mid, -PI, PI), "half": half, "w": _table(l, 0)}


## seen from e: at yaw +- half, w is added per metre outwards and k once
static func bent(e: Vector3, yaw: float, half: float, w: PackedFloat32Array, k: PackedFloat32Array) -> PackedFloat32Array:
	var o := PackedFloat32Array([e.x, e.y, e.z, yaw, half])
	o.append_array(w)
	o.append_array(k)
	return o


static func bend(b: PackedFloat32Array, x: float, z: float) -> float:
	if b.is_empty():
		return 0.0
	var dx := x - b[0]
	var dz := z - b[2]
	var u := angle_difference(b[3], atan2(dx, -dz)) / b[4]
	return sqrt(dx * dx + dz * dz) * _look(b, 5, u) + _look(b, 5 + N, u)


static func sound(b: PackedFloat32Array) -> bool:
	if b.is_empty():
		return true
	if b.size() != 5 + 2 * N or b[4] < .005:
		return false
	for v in b:
		if not is_finite(v):
			return false
	return true


## the other way round: a stroke from a plane over the land
static func over(p: Vector3, g: Vector2, b: PackedFloat32Array, near: float) -> Dictionary:
	var e := Vector3(b[0], p.y + (b[0] - p.x) * g.x + (b[2] - p.z) * g.y, b[2])
	var n := Vector3(-g.x, 1, -g.y).normalized()
	var at := func(a: float) -> Vector3: return Vector3(sin(b[3] + a), sin(b[3] + a) * g.x - cos(b[3] + a) * g.y, -cos(b[3] + a))
	var d0: Vector3 = at.call(-b[4]).normalized()
	var d1: Vector3 = at.call(b[4]).normalized()
	var c := (d0 + d1).normalized()
	var K := {"way": "line", "e": e, "n": n, "c": c, "t": n.cross(c), "half": maxf(d0.angle_to(d1) * .5, .005), "near": near}
	var w := []
	var k := []
	for i in 65:
		var u := i / 32.0 - 1.0
		var d: Vector3 = at.call(u * b[4])
		var s := d.length()
		var a := atan2(d.dot(K.t), d.dot(c)) / K.half as float
		w.append([a, _look(b, 5, u) / s * n.y])
		k.append([a, _look(b, 5 + N, u) * n.y])
	w.sort_custom(func(x, y): return x[0] < y[0])
	k.sort_custom(func(x, y): return x[0] < y[0])
	K["tab"] = _table(w, 0)
	K["lift"] = _table(k, 0)
	return K


static func pack(K: Dictionary) -> PackedFloat32Array:
	var o := PackedFloat32Array([K.e.x, K.e.y, K.e.z, K.n.x, K.n.y, K.n.z, K.c.x, K.c.y, K.c.z, K.half, K.near])
	o.append_array(K.tab)
	return o


static func unpack(a: PackedFloat32Array) -> Dictionary:
	if a.size() != 11 + N or a[9] < .005:
		return {}
	for v in a:
		if not is_finite(v):
			return {}
	var n := Vector3(a[3], a[4], a[5]).normalized()
	var c := Vector3(a[6], a[7], a[8]).normalized()
	return {"way": "line", "e": Vector3(a[0], a[1], a[2]), "n": n, "c": c, "t": n.cross(c), "half": a[9], "near": a[10], "tab": a.slice(11)}
