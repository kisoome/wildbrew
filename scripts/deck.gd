extends StaticBody3D
## A floor that goes somewhere: the back of a whale, a balloon's basket. Whoever stands on it goes along.
var was := Transform3D()
var set_ := false


func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	set_meta("go", Vector3.ZERO)
	set_meta("deck", true)


func hull(pts: PackedVector3Array) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	c.shape = s
	add_child(c)
	return c


func box(size: Vector3, at: Transform3D) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.transform = at
	add_child(c)
	return c


## where it is now. Everything on it moves with it, turning included
func to(x: Transform3D, dt: float) -> void:
	x = x.orthonormalized()
	var P = G.player
	if not set_ or was.origin.distance_to(x.origin) > 12.0:
		set_ = true
		set_meta("go", Vector3.ZERO)
	else:
		set_meta("go", (x.origin - was.origin) / maxf(dt, .001))
		if P != null and P.deck == self and not P.dead:
			P.global_position = x * (was.affine_inverse() * P.global_position)
			P.yaw += wrapf(x.basis.get_euler().y - was.basis.get_euler().y, -PI, PI)
	was = x
	global_transform = x


func shut(v: bool) -> void:
	collision_layer = 1 if v else 0
