extends Node3D
## What the sky is up to. Every land has its own habits, and the hour decides, so friends who stand side by side get equally wet.
## (reset, force and now are for the sandbox and for tests)
const SLOT := .17        # of a day
const ZERO := {"cover": 0.0, "dark": 0.0, "rain": 0.0, "snow": 0.0, "sand": 0.0, "ash": 0.0, "add": 0.0, "mist": .0, "wind": 1.0, "veil": 0.0, "bank": 0.0, "bolt": 0.0, "haze": 1.0}
const KIND := {
	"clear": {},
	"cloud": {"cover": .34, "dark": .12, "wind": 1.25, "mist": .05, "haze": 1.4},
	"mist": {"cover": .30, "dark": .10, "mist": 1.1, "wind": .6, "add": .0007, "haze": 2.6},
	"drizzle": {"cover": .62, "dark": .26, "rain": .20, "mist": .14, "wind": 1.15, "add": .0004, "veil": .05, "haze": 2.2},
	"rain": {"cover": .90, "dark": .48, "rain": .62, "mist": .24, "wind": 1.7, "add": .0010, "veil": .14, "haze": 3.2},
	"storm": {"cover": 1.0, "dark": .74, "rain": 1.0, "mist": .30, "wind": 2.7, "add": .0020, "veil": .26, "bolt": .12, "haze": 4.0},
	"snow": {"cover": .55, "dark": .16, "snow": .50, "mist": .10, "wind": 1.1, "add": .0010, "veil": .16, "haze": 2.2},
	"blizzard": {"cover": .95, "dark": .30, "snow": 1.0, "mist": .3, "wind": 3.4, "add": .0060, "veil": .80, "bank": .55, "haze": 4.0},
	"dust": {"sand": .30, "wind": 1.9, "add": .0009, "veil": .14, "mist": .03, "haze": 2.0},
	"sandstorm": {"cover": .35, "dark": .34, "sand": 1.0, "wind": 3.6, "add": .0085, "veil": .90, "mist": .05, "haze": 4.0},
	"ash": {"cover": .55, "dark": .25, "ash": .55, "wind": 1.2, "add": .0010, "veil": .14, "haze": 2.4},
	"ashstorm": {"cover": 1.0, "dark": .55, "ash": 1.0, "wind": 2.5, "add": .0034, "veil": .5, "bank": .25, "bolt": .14, "haze": 4.0}}
const HABIT := {
	"meadow": {"clear": 48, "cloud": 24, "rain": 16, "storm": 7, "mist": 5},
	"forest": {"clear": 39, "cloud": 20, "rain": 22, "storm": 8, "mist": 11},
	"lake": {"clear": 40, "cloud": 22, "rain": 20, "storm": 8, "mist": 10},
	"autumn": {"clear": 44, "cloud": 26, "rain": 16, "storm": 6, "mist": 8},
	"jungle": {"clear": 27, "cloud": 14, "rain": 34, "storm": 18, "mist": 7},
	"swamp": {"clear": 18, "cloud": 20, "rain": 22, "storm": 10, "mist": 30},
	"peaks": {"clear": 54, "cloud": 22, "snow": 18, "blizzard": 6},
	"desert": {"clear": 74, "dust": 13, "sandstorm": 13},
	"canyon": {"clear": 68, "cloud": 17, "dust": 15},
	"volcano": {"clear": 62, "ash": 29, "ashstorm": 9}}
const TINT := {"sandstorm": Color(.86, .62, .36), "dust": Color(.95, .80, .58), "blizzard": Color(.80, .86, .95), "snow": Color(.82, .88, .96), "ash": Color(.40, .33, .34), "ashstorm": Color(.26, .20, .22), "drizzle": Color(.64, .72, .80), "rain": Color(.52, .60, .68), "storm": Color(.36, .42, .52), "mist": Color(.80, .86, .88), "cloud": Color(.70, .77, .84)}
var v := ZERO.duplicate()
var tint := Color(.7, .8, .9)
var tint_k := 0.0
var kind := "clear"
var force := ""
var fresh := true
var flash := 0.0
var wet := 0.0
var roof := 0.0
var roof_goal := 0.0
var look := 0.0
var bolt_t := 1e9         # for pictures: one of them now, please
var falls := {}
var fog: MeshInstance3D
var way := Vector2(1, .35).normalized()
var slide := Vector2.ZERO
var runs := {}          # and how far each thing that falls has come
var spot := .2
var fresh_ := true
var here_ := "meadow"
var land_ := ZERO.duplicate()     # what the land has to do with it, and what the clouds overhead have
var rain_ := ZERO.duplicate()
var base := ZERO.duplicate()      # what it is like down here. v: where one is looking from
var fronts
var cells              # what rain falls out of, and where
var where = null        # what a friend has asked for, and when
var since := 0.0
var v_open := 1.0
var wild := false       # for checks of the weather itself
var slides              # and what the snow does when it has had enough
var fair := -1.0        # until then nothing bad comes down: somebody asked nicely
var lead := 0.0         # how far a friend's clock is ahead of ours
var told_ := 0.0


func setup() -> void:
	falls["rain"] = _fall(3600, {"box": Vector3(40, 24, 40), "size": Vector2(.011, .42), "col": Color(.80, .90, 1.0, .42), "moonlit": Vector3(1.25, 1.18, 1.10)})
	falls["ring"] = _fall(900, {"box": Vector3(34, 1, 34), "ring": 1.0, "col": Color(.86, .95, 1.0, .5), "moonlit": Vector3(.85, .85, .85)})
	falls["snow"] = _fall(4200, {"box": Vector3(32, 18, 32), "size": Vector2(.034, 0), "col": Color(.98, .99, 1.0, .95), "moonlit": Vector3(.62, .66, .78), "wob": .8})
	falls["sand"] = _fall(1300, {"box": Vector3(46, 16, 46), "size": Vector2(.020, .55), "col": Color(.98, .82, .54, .55), "wob": .5})
	falls["ash"] = _fall(2200, {"box": Vector3(34, 18, 34), "size": Vector2(.030, 0), "col": Color(.20, .17, .19, .9), "wob": 1.1})
	fog = MeshInstance3D.new()
	var q := QuadMesh.new()
	fog.mesh = q
	fog.material_override = G.shader_mat("mist")
	fog.material_override.render_priority = -128
	_wide(fog)
	fronts = load("res://scripts/fronts.gd").new()
	add_child(fronts)
	fronts.setup(self)
	cells = load("res://scripts/cells.gd").new()
	add_child(cells)
	cells.setup(self)
	slides = load("res://scripts/slides.gd").new()
	add_child(slides)


func _wide(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -9000, Vector3.ONE * 18000)
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(m)


func _fall(n: int, o: Dictionary) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	var P := PackedVector3Array()
	var U := PackedVector2Array()
	var W := PackedVector2Array()
	var I := PackedInt32Array()
	for i in n:
		var p := Vector3(rng.randf(), rng.randf(), rng.randf())
		var id := Vector2((i + .5) / n, 0)
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			P.append(p); U.append(c); W.append(id)
		for k in [0, 1, 2, 0, 2, 3]:
			I.append(i * 4 + k)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = P
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_TEX_UV2] = W
	a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var q := MeshInstance3D.new()
	q.mesh = m
	q.material_override = G.shader_mat("fall", o)
	q.visible = false
	_wide(q)
	return q


## a hole in the clouds at p, wider and wider. Nice weather for that many seconds
func open_up(p: Vector3, secs: float) -> void:
	fair = G.now + secs
	if force not in ["", "clear", "cloud"]:
		force = ""
	fronts.open_at = p
	fronts.open_t = 0.0
	told_ = 0.0


## one clock for everybody
func clock() -> float:
	return G.now + lead


func slot() -> float:
	return clock() / 125.0 if G.sandbox else (G.day + G.day_t + (1.0 if G.day_t < .25 else 0.0)) / SLOT


func now(b: String) -> String:
	if force in cells.WET:
		return "clear"
	if force != "" and (force in ["clear", "cloud"] or HABIT[b].has(force) or G.shot):      # no sand in the snow, whoever asks
		return "clear" if G.now < fair and force != "cloud" else force
	return natural(b)


func natural(b: String) -> String:
	if (G.test or G.shot) and not wild or G.now < fair:
		return "clear"
	var m := slot()
	var r := hash("%s/%d" % [b, int(m)]) % 100
	for k in HABIT[b]:
		r -= HABIT[b][k]
		if r < 0:
			return "clear" if k in cells.WET else k      # those are somewhere, and not all over a land
	return "clear"


## the sandbox: one after the other, wherever you are
func next() -> String:
	var l: Array = ["clear", "cloud"]
	for q in HABIT[here_]:
		if q == "rain":
			l.append("drizzle")
		if not q in l:
			l.append(q)
	where = null
	fair = -1.0
	force = l[(l.find(force if force in l else kind if kind in l else "clear") + 1) % l.size()]
	fronts.from = null
	told_ = 0.0
	return {"clear": "clear", "cloud": "cloudy", "drizzle": "light rain", "rain": "heavy rain", "storm": "thunderstorm", "ash": "falling ash", "ashstorm": "ash storm", "dust": "blowing dust", "sandstorm": "a sandstorm is coming"}.get(force, force)


## a new game: whatever it is, it has been going on for a while
func reset() -> void:
	fresh = true
	fresh_ = true
	force = ""
	fair = -1.0
	where = null
	cells.reset()
	if not G.net.client and not G.test:      # not the same sky at the start of every game
		lead = randf() * 40000.0


func tick(dt: float) -> void:
	var cam: Vector3 = G.player.cam.global_position
	here_ = G.terrain.biome_at(cam.x, cam.z)
	kind = now(here_)
	if G.net.live and G.net.me == 1:
		told_ -= dt
		if told_ < 0:
			told_ = 8.0
			G.net.tell("sky", [clock(), force, maxf(0.0, fair - G.now), cells.called.at if cells.called != null else Vector2.INF, cells.called.t0 if cells.called != null else 0.0])
	fronts.tick(dt * G.ts, cam)
	cells.tick(dt * G.ts, cam)
	var sandy: float = fronts.inside(cam)
	var over: Dictionary = cells.at(cam)
	var to: Dictionary = KIND[kind]
	if kind == "sandstorm":      # that is somewhere. Is it here?
		to = KIND.sandstorm if sandy > .02 else ZERO
	var k := 1.0 if fresh else minf(1.0, dt * (1.3 if sandy > .02 or kind == "sandstorm" or G.now < fair else .16))
	var k2 := 1.0 if fresh else minf(1.0, dt * 1.6)
	var high: float = smoothstep(over.y - 15.0, over.y + 75.0, cam.y) if over.much > 0 else 0.0
	var swept: float = 1.0 - G.main.sky.clear_k      # somebody has swept the sky
	for n in ZERO:
		var g: float = to.get(n, ZERO[n])
		var g2: float = over.v.get(n, ZERO[n])
		if n in ["cover", "dark"]:
			g *= swept
		if n in ["add", "bank", "veil"] and G.duel != null and G.duel.on:
			g *= .35      # one ought to see whom one is fighting
			g2 *= .35
		if sandy > .02 and kind == "sandstorm":
			g = lerpf(ZERO[n], g, sandy)
		land_[n] = lerpf(land_[n], g, k)
		rain_[n] = lerpf(rain_[n], g2, k2)
		base[n] = maxf(land_[n], rain_[n])
		v[n] = maxf(land_[n], lerpf(rain_[n], ZERO[n], high))      # over the clouds it is always fine
	var soak: float = smoothstep(0.0, 70.0, cells.soak)      # (the white ones are thin: one sees out of them)
	var skin: float = smoothstep(0.0, 12.0, maxf(cells.soak, G.main.sky.soak))
	var tk: float = {"clear": 0.0, "cloud": .35, "mist": .7, "dust": .7, "sandstorm": .92 * sandy}.get(kind, 0.0)
	var tn := kind
	if .92 * over.much * (1.0 - high) > tk:
		tk = .92 * over.much * (1.0 - high)
		tn = over.kind
	if TINT.has(tn) and tk > .02:
		tint = tint.lerp(TINT[tn], maxf(k, k2 * .5) if tint_k > .05 else 1.0)
	tint_k = lerpf(tint_k, tk, maxf(k, k2 * .5))
	fresh = false
	# a mist of its own in the early morning, a little in the evening
	var h: float = G.day_t * 24.0
	var dawn := smoothstep(4.0, 6.0, h) * (1.0 - smoothstep(7.5, 10.0, h)) + .5 * smoothstep(18.0, 20.0, h)
	var damp: float = {"swamp": .75, "jungle": .35, "lake": .32, "forest": .30, "desert": .0, "canyon": .05, "volcano": .1}.get(here_, .20)
	spot = lerpf(spot, damp * (1.0 + dawn * .9), minf(1.0, dt * .25) if not fresh_ else 1.0)
	fresh_ = false
	wet = move_toward(wet, clampf(v.rain * 2.2, 0, 1), dt * (.07 if v.rain > .05 else .012))
	# is there anything over our heads?
	look -= dt
	if look < 0:
		look = .3
		var q := PhysicsRayQueryParameters3D.create(cam + Vector3(0, .3, 0), cam + Vector3(0, 45, 0), 1)
		roof_goal = 1.0 if not get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 0.0
	roof = move_toward(roof, roof_goal, dt * 3.0)
	var under: bool = cam.y < G.terrain.h(cam.x, cam.z) - 1.5 or G.fx.sea.in_      # (nor does it rain under water)
	var open := 0.0 if under else 1.0
	v_open = open
	var gust: float = 1.0 + .25 * sin(G.now * .7) + .15 * sin(G.now * 1.9 + 1.0)
	var blow: float = (v.wind - 1.0) * gust
	_let("rain", v.rain * open, Vector3(way.x * (1.0 + blow * 4.5), -21.0, way.y * (1.0 + blow * 4.5)))
	_let("ring", v.rain * open, Vector3.ZERO)
	_let("snow", v.snow * open, Vector3(way.x * (.8 + blow * 6.5), -1.9 - blow * .8, way.y * (.8 + blow * 6.5)))
	var white: float = clampf(v.snow - v.sand - .5, 0, .5) * 2.0      # in a snowstorm it is ice that streaks past
	falls["sand"].material_override.set_shader_parameter("col", Color(.98, .82, .54, .55).lerp(Color(.95, .98, 1.0, .65), 1.0 if white > 0 else 0.0))
	_let("sand", maxf(v.sand, white * .7) * open, Vector3(way.x * (4.0 + blow * 7.0), -.5, way.y * (4.0 + blow * 7.0)))
	_let("ash", v.ash * open, Vector3(way.x * (.5 + blow * 4.0), -1.1, way.y * (.5 + blow * 4.0)))
	for n in falls:
		falls[n].material_override.set_shader_parameter("roof", roof * 5.0)
	var m: ShaderMaterial = fog.material_override
	m.set_shader_parameter("amount", v.mist * open)
	m.set_shader_parameter("spots", spot * open)
	m.set_shader_parameter("bank", v.bank * open)
	RenderingServer.global_shader_parameter_set("in_cloud", Vector4(maxf(soak, skin * .5) * open, skin * open, cells.gloom if cells.soak > 0 else 0.0, 0))
	m.set_shader_parameter("deep", 4.5 + v.mist * 3.0)
	m.set_shader_parameter("far_b", .000055 * v.haze)
	slide += way * (.7 + maxf(0.0, blow) * 2.2) * dt * G.ts      # one way, slower or faster
	slide = Vector2(fposmod(slide.x, 10000.0), fposmod(slide.y, 10000.0))
	m.set_shader_parameter("slide", slide)
	G.main.sky.storm = maxf(v.rain * .9, maxf(v.bank, v.snow * .5)) * open
	bolt_t -= dt
	if bolt_t <= 0:
		bolt_t = 1e9
		cells.strike_near(cam)
	flash = maxf(0.0, flash - dt * 3.4)
	RenderingServer.global_shader_parameter_set("weather", Vector4(v.cover, wet, maxf(v.veil, soak * soak * .97) * open, flash * (.6 + .4 * sin(G.now * 70.0))))


func _let(n: String, k: float, vel: Vector3) -> void:
	var q: MeshInstance3D = falls[n]
	q.visible = k > .01
	if q.visible:
		q.material_override.set_shader_parameter("amount", k)
		q.material_override.set_shader_parameter("vel", vel)
		var box: Vector3 = q.material_override.get_shader_parameter("box") if q.material_override.get_shader_parameter("box") != null else Vector3(44, 26, 44)
		runs[n] = (runs.get(n, Vector3.ZERO) + vel * get_process_delta_time() * G.ts).posmodv(box * 50.0)
		q.material_override.set_shader_parameter("run", runs[n])


## where the undersides of the clouds are, more or less
func lid(p: Vector3) -> float:
	var o: Dictionary = cells.at(p)
	return o.y if o.much > 0 else maxf(360.0, G.terrain.h(p.x, p.z) + 150.0)
