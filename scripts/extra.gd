extends "res://scripts/friend.gd"
## The body of a shadow clone: looks, moves and dresses like whoever made it, and thinks nothing at all. See double.gd.
var it                   # the creature inside
var own_look := {}
var eng := []            # what it casts with, once it has


func setup() -> void:
	fake = true
	mg = G.magic
	lg = null
	mdl = LOOK.body()
	add_child(mdl)
	sk = mdl.find_children("*", "Skeleton3D", true, false)[0]
	sk0 = sk.transform
	for i in sk.get_bone_count():
		bi[sk.get_bone_name(i)] = i
		rest[sk.get_bone_name(i)] = sk.get_bone_rest(i).origin
	hand_at = BoneAttachment3D.new()
	hand_at.bone_name = "handR"
	sk.add_child(hand_at)
	tip = Node3D.new()
	restyle()
	kin = load("res://scripts/kin.gd").new()
	kin.own = self
	add_child(kin)
	steed = load("res://scripts/steed.gd").new()
	steed.own = self
	add_child(steed)
	age_ = 99.0
	step_ph = randf() * TAU
	hp = 100.0
	if id != G.net.me and G.net.pals.has(id):      # nobody else can tell which one is real
		plate = G.net.pals[id].node.plate.duplicate()
		add_child(plate)
		bar = G.net.pals[id].node.bar.duplicate()
		bar.top_level = true
		add_child(bar)


func my_look() -> Dictionary:
	return own_look


func take(_a: Array) -> void:
	pass


func hidden() -> bool:
	return false


func heal(_n: float, _show := true) -> void:
	pass


func die() -> void:
	dead = true


func _process(dt: float) -> void:
	if staff and not dead:
		_wield(dt)


func _physics_process(_dt: float) -> void:
	pass


## one frame of looking alive. The creature says where it is
func drive(dt: float, at: Vector3, v: Vector3, ry: float, up: bool) -> void:
	t += dt
	ghost_t -= dt; cast_t -= dt; melee_t -= dt; land_t -= dt; whirl_t -= dt
	global_position = at
	if air and not up and vel.y < -7:
		land_t = .3
	vel = v
	air = up
	yaw = ry + PI
	size = lerpf(size, ns, minf(1, dt * 5))
	mdl.scale = build * size
	var sp := Vector2(v.x, v.z).length()
	still = still + dt if sp < .3 and not up and cast_t < -1 and melee_t <= 0 else 0.0
	var wat: float = G.terrain.pond(at.x, at.z, at.y)
	var swim: bool = wat - G.terrain.walk(at.x, at.z, at.y) > .95 and at.y < wat - .3
	_pose(dt, sp, swim, has_state("fly") and not steed.on())
	if plate:
		plate.position.y = 2.25 * size + .1
		bar.global_position = at + Vector3(0, 2.02 * size + .1, 0)
