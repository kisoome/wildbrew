extends CharacterBody3D
## You. A witch's apprentice with very little supervision.
var hp := 100.0
var mana := 100.0
var dead := false
var rad := .4
var vel := Vector3.ZERO
var air := false
var yaw := 0.0
var pitch := -.18
var cam: Camera3D
var cam_d := 5.4
const CHARGED := ["giantleap", "caseclosed", "fourarms", "nuke", "supernova", "zeus", "shrine", "hollow", "furnace", "punch", "kame", "finalflash", "drill", "everyone", "windstar", "bloodline", "promise", "oneaday", "cometstream", "greatball", "spiral", "sparrow", "moonmake", "golden", "blackvow", "creation", "thornspear", "galick", "manyme", "noon", "evening", "kirin", "mirroreye", "redmoon", "sandstream", "sandshell", "ridetoad", "ridesnake", "rideslug", "bigdon", "fever", "tribeam"]   # hold, aim, let go
const RUSH := ["spiral", "sparrow"]      # the ones you run with, and up walls if need be
const PALM := ["ridetoad", "ridesnake", "rideslug"]      # the ones with a hand flat on the ground: you stay where it is
var rush_t := -9.0       # running by yourself until then
var rush_v := 17.0
var owed := 0.0          # what hurt, and will be given back (see sleuth.gd)
var wn := Vector3.UP     # what your feet are on, when that is a wall
var wtilt := Vector3.UP  # the same, but smoothly
var wall_on := false     # stuck to something upright
var wall_no := -9.0      # not again before then: you jumped off
var sk0 := Transform3D.IDENTITY
var face_y := INF        # which way the body looks
var hover_t := 0.0
var zoom_d := 0.0        # how far a big spell has pushed the camera back
var zoom_goal := 0.0
var zoom_t := 0.0
var cam_up := 0.0
var zoom_o := Vector2.ZERO   # and to the side, and up
var zoom_og := Vector2.ZERO
var cam_r := 5.0
var hover_y := 0.0
var eye := Transform3D()   # your own view, wherever the camera has wandered off to
var mdl: Node3D
var sk: Skeleton3D
const KATA := preload("res://scripts/kata.gd")
const WIELD := preload("res://scripts/wield.gd")
const ARMS := preload("res://scripts/arms.gd")
var more = null        # the second pair of arms, while you have one
const BURST := .52
var wire := {}         # on two wires: what that does to the rest of you, for as long as somebody keeps saying so (see gear.gd)
var beat := {}         # drumming: where both hands are, for as long as somebody keeps saying so (see drums.gd)
var pose_u := 0.0      # how far along a pose that has two halves is
var pose_low := 0.0
var posed := false
var bare_t := 0.0      # until then the hands are needed for something else
var bi := {}
var rest := {}
var staff: Node3D
var tip: Node3D
var hand_at: BoneAttachment3D
var swish: MeshInstance3D
var hang := .5             # how close to the sides the arms can hang in these clothes
var grip2 := 0.0      # how far down the handle the other hand goes; 0: it has better things to do
var grip_k := 0.0
var grip_off := .1
var grip_e := Vector3(1, -.4, -.2)
var sel := 0
var psel := 0
var gulp_t := 0.0        # in a duel a potion takes a moment to get down
var cds := {}
var cast_t := 0.0
var melee_t := 0.0
var t := 0.0
var step_ph := 0.0
var buffs := {}
var sides := {}
var states := {}
var side_s := {}
var side_cd := {}
var shield := 0.0
var jumps := 0
var ghost_t := 0.0
var streak_n := 0
var streak_t := 0.0
var combo := 0
var combo_t := 0.0
var lean := 0.0
var size := 1.0
var mats := []
var aim := Vector3.ZERO
var held := {}           # telekinesis / tidebinder style holds
var clones := []
var wings: Node3D
var aura: Node3D
var spin_f := 0.0
var safe := Vector3.ZERO
var last_hurt := -99.0
var fall_from := 0.0
var raincloud: Node3D
var coyote := 0.0
var wet := false         # swimming
var under := false       # and not at the top of it, but down
var reach_t := 0.0
var cape := Vector3.ZERO
var cloth := Vector2.ZERO      # how far the cape is off your back, and to the side
var cloth_ph := 0.0
var kicked := 0.0
var locks := Vector2.ZERO      # long hair, likewise
var locks_t := 0.0
var qs := 0.0            # quicksilver speed, yours to set
var gas := false         # for checks: pretend the left button is held
var glide := 0.0
var flap := 0.0
var die_t := 0.0
var land_t := 0.0
var last_cast := -9.0
var drop_v := Vector3.ZERO
var cast_k := "point"    # how this spell is thrown
var cast_n := .38
var flip_t := 0.0
var flip_s := 1.0
var soar_x := 0.0           # how far they lie forwards
var soar := 0.0             # flying, and properly
var lie := 0.0              # how much of them is stretched out on the wind
var trail := 0.0            # how far the hair has to turn to lie along the back again, when the head looks up from it
var arm_x := .3
var arm_z := .5
var jelly := false           # made of slime: all of them in one piece, standing on their feet
var jel := Vector2.ZERO      # how far the top of them is behind the feet, for every metre up (x and z of the world)
var jel_v := Vector2.ZERO
var jel_h := 0.0             # how far off the ground this step is
var jel_c := 0.0
var spring := Vector4.ZERO   # squash, its speed, lean sideways, lean forward
var lean_v := Vector2.ZERO
var hip_q := Quaternion.IDENTITY   # how the hips are held before any leaning is added
var pv := Vector3.ZERO
var pry := 0.0
var pair := false
var still := 0.0
var smats := []
const LOOK = preload("res://scripts/look.gd")
var race := 0            # which kind of person you are (see kin.gd)
var form := ""           # and what you have turned into, if anything
var build := Vector3.ONE * 1.12
var kin
var steed
var gas2 := false
var idle_was := ""
var fake := false        # a shadow clone (extra.gd)
var age_ := 0.0
var calm_t := 0.0    # since the last blow or spell
var strike_y := 0.0
var strike_t := -9.0
var wag_ph := 0.0    # the tail
var tail_go := 0.0
var in_t := 0.0      # since the camera was last under a roof
var in_r := 5.0      # and how far back it could go there
var held_n := -1
var stow := 1.0          # 0 in the hand, 1 put away
var armed_t := -99.0     # when it was last wanted
var sheath: Node3D       # stays where it is whether there is anything in it or not
var idle_k := ""         # what they are up to
var idle_c := 0.0
var idle_at := 6.0       # and when they will be next
var wy := Vector3.ZERO   # which way what is held points, if somebody says so (body space)
var wx := Vector3.ZERO
# what the creatures and a friend's spells need to know about you
var mg                   # the magic you cast with
var lg                   # and its legends
var kind := "player"
var team := 1
var own_ := 0
var nid := 0
var boss := false
var elite := false
var friend := false
var keep := true
var guard = null
var d := {"m": 1.0, "weak": [], "res": [], "n": "Wizard", "snd": ""}
var st := {}             # what is wrong with you -> until when (your own time)
var grip = null          # [the giant whose hand you are in, which hand, how far you have wriggled out]
var free_t := -9.0       # nobody can be held still over and over
var held_from := 0.0
var push_t := -9.0
var ail_t := 0.0
var foe_t := -99.0       # when another player last hurt you
var foe := 0             # and which
var alt: Node3D
var cut = null           # the blade in the blow that is landing
var cut_ := false        # lying in two pieces
var was_ill := false
var hgt: float:
	get:
		return .85 * size
## the longest each thing can last on a wizard
const CAP := {"frozen": 1.3, "root": 1.2, "float": 1.8, "bubble": 1.9, "gold": 1.4, "dance": 1.8, "poly": 4.0, "shrink": 7.0, "shock": .3, "stag": .25, "dazzle": 1.6, "redmoon": 4.4, "burn": 3.0, "wet": 6.0, "chill": 3.0, "slow": 3.0, "curse": 5.0, "venom": 4.0, "bleed": 3.0, "heavy": 2.0, "sunder": 4.0, "mark": 1.0, "charm": .1}
const HOLD := ["frozen", "root", "float", "bubble", "gold", "dance", "poly", "redmoon"]


func setup() -> void:
	if mg == null:
		mg = G.magic
		lg = G.main.legends
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = 1.0
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = .34; s.height = 1.45
	c.shape = s
	c.position.y = .74
	add_child(c)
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
	cam = Camera3D.new()
	cam.fov = 68
	cam.far = 15000
	cam.near = .08
	cam.top_level = true
	add_child(cam)
	cam.current = true
	kin = load("res://scripts/kin.gd").new()
	kin.own = self
	add_child(kin)
	steed = load("res://scripts/steed.gd").new()
	steed.own = self
	add_child(steed)
	hp = G.max_hp()
	mana = G.max_mana()


func my_look() -> Dictionary:
	return G.look


## put on whatever was picked in the wardrobe
func restyle() -> void:
	var l: Dictionary = LOOK.full(my_look())
	race = l.race
	LOOK.apply(mdl, l, form)
	jelly = false
	var gr: PackedFloat32Array = LOOK.girth(l)
	hang = clampf(.52 - (maxf(maxf(gr[7], gr[8]), maxf(gr[23], gr[24])) - .105) * 5.0, .05, .52) if form != "wolf" else 0.0
	build = LOOK.frame(l, form) * 1.12
	mdl.scale = build * size
	fists_k = l.gloves
	var hn: int = l.held if int(l.gloves) not in [13, 14] else 8
	if held_n != hn or staff == null:   # something else to wave about
		held_n = hn
		var old := staff
		staff = LOOK.weapon(l)
		if staff == null:
			staff = Node3D.new()
		add_child(staff)
		staff.top_level = true
		smats.clear()
		for mi in staff.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var q = mi.get_surface_override_material(i).duplicate()
				mi.set_surface_override_material(i, q)
				smats.append(q)
		if sheath:
			sheath.queue_free()
			sheath = null
		if held_n in [1, 2]:
			sheath = G.model("sheath%d" % held_n)
			add_child(sheath)
			sheath.top_level = true
			for mi in sheath.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var q = mi.get_surface_override_material(i).duplicate()
					mi.set_surface_override_material(i, q)
					smats.append(q)
		if old:
			tip.reparent(staff, false)
			staff.global_transform = old.global_transform
			old.queue_free()
		else:
			staff.add_child(tip)
		tip.position = Vector3(.01, LOOK.REACH[held_n], 0)
	mats.clear()
	for mi in mdl.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override != null or mi.mesh == null or not String(mi.name).begins_with("w_"):   # (the crown, wings of light)
			continue
		for i in mi.mesh.get_surface_count():
			mats.append(mi.get_surface_override_material(i))


## in somebody's fist. You can still cast and cut; and whoever wriggles hard enough drops out
var wrig_ := false
func _gripped(dt: float, p: Vector3) -> Vector3:
	var g = grip[0]
	if not is_instance_valid(g) or g.dead or dead or has_state("mist") or has_state("wisp"):
		grip = null
		return p
	var on = Input.is_physical_key_pressed(KEY_SPACE) and G.ui.walks()
	if on and not wrig_:
		grip[2] += .125
		Sfx.at("slash", mid(), -12, 1.5)
		G.fx.text(mid() + Vector3(0, 1.2, 0), "%d%%" % int(minf(1.0, grip[2]) * 100), Color("fff0d8"), .8)
	wrig_ = on
	if grip[2] <= 0 and fmod(t, .7) < dt:
		G.fx.text(mid() + Vector3(0, 1.3, 0), "Space! Space! Space!", Color("ffd76a"), 1.0)
	vel = Vector3.ZERO
	air = true
	if steed.on():
		steed.off()
	if grip[2] >= 1.0:
		if G.net.client:
			G.net.tell_to(1, "wriggle", [g.nid])
		else:
			g.free_(self)
		grip = null
		vel = facing() * 9.0 + Vector3(0, 11, 0)
		return p
	return g._w("grip" + str(grip[1]), Vector3(0, -.1, .2)) - Vector3(0, .85 * size, 0)


func mid() -> Vector3:
	return global_position + Vector3(0, .85 * size + (steed.height() * .8 if steed and steed.k != "" else 0.0), 0)


func hand() -> Vector3:
	if stow > .1 and hand_at and held_n != 8 and t > bare_t:      # it is on its way
		return hand_at.global_position + (aim - hand_at.global_position).normalized() * LOOK.REACH[held_n] * size
	return tip.global_position if tip and tip.is_inside_tree() else mid()


func facing() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw)) * -1.0


func aim_pos() -> Vector3:
	return aim


func has_buff(e: String) -> bool:
	return buffs.get(e, 0.0) > G.now


func has_side(e: String) -> bool:
	return sides.get(e, 0.0) > G.now


func has_state(e: String) -> bool:
	return states.get(e, 0.0) > G.now


func hidden() -> bool:
	return has_buff("shadow") or has_state("invis") or has_state("mist")


func dmg_mul() -> float:
	return kin.power() * (1.5 if has_buff("fire") else 1.0) * (1.6 if has_state("giant") else 1.0)


func streak() -> int:
	return streak_n


func b(n: String, x := 0.0, y := 0.0, z := 0.0, k := 1.0) -> void:
	var q := Quaternion.from_euler(Vector3(x, y, z))
	sk.set_bone_pose_rotation(bi[n], sk.get_bone_pose_rotation(bi[n]).slerp(q, k))


# ------------------------------------------------------------ damage & rewards
func has(s: String) -> bool:
	return st.get(s, 0.0) > t


## caught: no walking, no casting
func stuck() -> bool:
	if self == G.player and G.main.stop_held and G.main.stopped():
		return true
	if kin.changing():
		return true
	return st.size() > 0 and (has("frozen") or has("gold") or has("bubble") or has("dance") or has("poly") or has("shock") or has("redmoon"))


## something a creature would suffer from, in a dose a wizard can live with
func put(s: String, dur: float) -> void:
	if warded(0.0, Vector3.ZERO) or dead or not CAP.has(s) or has_state("mist") or has_state("phoenix_burst"):
		return
	if race == 3 and s in ["venom", "bleed", "burn"] or has_state("wisp") or has_state("heap"):
		return
	dur = minf(dur, CAP[s])
	if s in HOLD:
		if has(s):
			if t - held_from > CAP[s]:
				return
		else:
			if t < free_t:
				return
			held_from = t
			var w := {"frozen": "Frozen!", "root": "Rooted!", "gold": "Solid gold!", "bubble": "Bubbled!", "dance": "You can't stop dancing!", "poly": "You are a chicken!"}
			if w.has(s) and self == G.player:
				G.ui.toast(w[s], Color("ffd8f8"))
		free_t = maxf(free_t, t + dur + 2.5)
		if s == "redmoon" and self == G.player:
			G.main.legends.moonstruck(dur)
		if s == "poly":
			G.fx.puffs(mid(), .8, "arcane", 7, .6, Color("ffe0f8"))
			Sfx.at("cluck", mid(), 3)
	elif s == "dazzle" and self == G.player and not has(s):
		G.fx.flash(Color(1, 1, .9), .75)
	st[s] = maxf(st.get(s, 0.0), t + dur)


## each school leaves its mark, the same as on creatures
func ail(e: String) -> void:
	match e:
		"fire": st.erase("chill"); put("burn", 2.5)
		"water": st.erase("burn"); put("wet", 5)
		"ice":
			if has("chill") or has("wet"):
				put("frozen", 1.2)
			put("chill", 3)
		"storm": put("shock", .28)
		"earth": put("stag", .25)
		"wind": st.erase("burn")
		"nature": put("root", 1.0)
		"light": put("dazzle", 1.4)
		"shadow": put("curse", 5)
		"poison": put("venom", 4)
		"metal": put("sunder", 4)
		"blood": put("bleed", 3)
		"void": put("heavy", 2)
		"time": put("slow", 3)


## hit by your friend
func struck(n: float, el: String, push: Vector3, el2: String, quiet: bool) -> void:
	if dead or not G.rules.ff or has_state("mist") or has_state("phoenix_burst"):
		return
	if not G.rules.hurt:
		vel += Vector3(push.x, 0, push.z) * .3
		return
	foe_t = t
	G.net.angered(G.net.who(-foe))
	if n <= 0 and warded(0.0, push):
		return
	if n > 0:
		if has("frozen") and el in ["earth", "metal", "wind", "fire", "void", "storm"]:
			st.erase("frozen")
			n *= 1.6
			G.fx.burst(mid(), "ice", 40, 10, .35, .9)
			Sfx.at("ice", mid(), 4)
		if has("wet") and "storm" in [el, el2]:
			n *= 1.4
		if warded(G.net.soften(n, G.max_hp()) * (.5 if quiet else 1.0), push):
			return
		n = G.net.soften(n, G.max_hp()) * (1.2 if has("curse") else 1.0) * (1.15 if has("sunder") else 1.0)
		var was := hp + shield
		damage(n * (.5 if quiet else 1.0), el, push * .8, quiet)
		if hp + shield >= was and not dead:   # rolled clear of it
			return
	for e in [el, el2]:
		if e != "":
			ail(e)


## the barrier takes it instead, whatever it is. n: what it would have cost you, or 0 for things that only hold or drag
const WARD := 2.5        # how many of your health bars it is worth
var ward := 0.0          # what is left of it, 1 to 0
var ward_t := 0.0
var ward_c := 0.0
var ward_hits := []


func warded(n: float, push: Vector3) -> bool:
	if ward <= 0 or not has_state("ward"):
		return false
	if n > 0:   # a storm of small ones counts as its hardest, a few times a second
		var k := clampf(n / G.max_hp() / WARD, .03, .5)
		var fresh := t > ward_t
		if fresh:
			ward_t = t + .3
			ward_c = 0.0
		if k > ward_c:
			ward -= k - ward_c
			ward_c = k
		if fresh or ward <= 0:
			var d := -push.normalized() if push.length() > .1 else Vector3(G.to(.5), 1, G.to(.5)).normalized()
			ward_hit(d, ward)
			G.net.tell("ward", [ward, d])
			if ward <= 0:   # it goes, and takes the last one with it
				ghost_t = .5
	return true


## the honeycomb: only what comes from in front, and it stays up while you do other things
var hexes := 0.0
var hex_hits := []


func hexed(n: float, push: Vector3) -> bool:
	if hexes <= 0 or not has_state("hexes"):
		return false
	var f := facing()
	var d := Vector3(push.x, 0, push.z)
	if d.length() > .3 and d.normalized().dot(f) > .25:   # that came from behind
		return false
	hexes = maxf(0.0, hexes - clampf(n / G.max_hp() / (2.6 if has_state("petals") else 1.4), .01, .45))
	var side := Vector3(f.z, 0, -f.x)
	var at_ := Vector2(clampf(-d.normalized().dot(side) + G.to(.25), -.8, .8), G.to(.35))
	hex_hit(at_, hexes)
	G.net.tell("kin", ["hex", Vector3(at_.x, at_.y, hexes)])
	return true


func hex_hit(p: Vector2, left: float) -> void:
	hexes = left
	hex_hits.push_front([p, t])
	if hex_hits.size() > 4:
		hex_hits.pop_back()
	Sfx.at("ice", mid(), 2 if left <= 0 else -6, .8 if left <= 0 else 1.7)
	if left <= 0:
		states.erase("hexes")
		G.fx.burst(mid() + facing(), "ice", 40, 9, .28, .7)


## a ripple where it was struck
func ward_hit(d: Vector3, w: float) -> void:
	ward = w
	ward_hits.push_front([d, t])
	if ward_hits.size() > 4:
		ward_hits.pop_back()
	Sfx.at("ice" if w <= 0 else "metal", mid(), 4 if w <= 0 else -2, .8 if w <= 0 else 1.5 + (1.0 - w) * .5)
	if self == G.player:
		G.fx.shake(.12 if w > 0 else .5)


## thrown, dragged or lifted by a spell
func shoved(v: Vector3) -> void:
	if dead or has_state("mist") or more != null and more.h != null or v.is_finite() == false or warded(0.0, v):
		return
	vel = v.limit_length(42.0)
	push_t = t + .18
	if v.length() > 20:
		st.erase("float")
	if v.y > 1:
		air = true


func damage(n: float, el := "", push := Vector3.ZERO, quiet := false) -> void:
	if not G.rules.hurt:
		vel += Vector3(push.x, 0, push.z) * .3
		return
	if more != null and more.h != null:      # whatever it does, it does to the ground
		return
	if dead or (ghost_t > 0 and not quiet) or has_state("dash") or has_state("mist") or has_state("phoenix_burst") or G.ts < .1:
		return
	if not quiet and warded(n, push):
		return
	if hexed(n, push):
		return
	if kin.dodge(quiet):
		return
	n = kin.hurt(n, el)
	if steed.on():
		n = steed.shield(n)
	if has_buff("earth"): n *= .5
	if has_side("wall"): n *= .75
	if has_state("giant"): n *= .6
	if shield > 0:
		var a := minf(shield, n)
		shield -= a
		n -= a
		G.fx.dome(mid(), 1.6, Color("b8d0ff"), .25)
	hp -= n
	if has_state("walkoff"):
		owed += n * .6
	last_hurt = G.now
	if gulp_t > 0 and not quiet:
		gulp_t = 0.0
		G.ui.toast("Knocked out of your hand. The bottle survived", Color("ffb0a0"), "deny")
	vel += push * (.3 if has_state("giant") or has_state("titan") or race == 7 else 1.0)
	if push.y > 1:
		air = true
	if not quiet:
		ghost_t = .35
	G.fx.hurt = maxf(G.fx.hurt, minf(1, (.35 if not quiet else .12) + n / 60.0))
	G.fx.shake(minf(.5, (.15 if not quiet else .04) + n / 90.0))
	if not quiet or randf() < .3:
		Sfx.ui("hurt", -6)
	streak_n = 0
	if has_buff("ice"):
		for c in mg.foes(global_position, 4):
			c.put("frozen", 2.0)
		G.fx.ring(global_position, 4, "ice", .4)
	if has_side("nova"):
		var s: Dictionary = side_s.nova.duplicate()
		s.form = "nova"
		mg.impact(mid(), s, 1.4, 4.5)
	if hp <= 0:
		if has_state("phoenix"):
			states.erase("phoenix")
			hp = G.max_hp()
			states["phoenix_burst"] = G.now + 2.0
			lg.phoenix_burst()
			return
		if kin.cheat():
			return
		die()
	else:
		kin.after(n)


## what you pay with yourself. Nothing shields you from that, and it can be the last thing you do
func give_life(n: float) -> void:
	if dead:
		return
	hp -= n
	last_hurt = G.now
	G.fx.hurt = maxf(G.fx.hurt, .35 if hp > G.max_hp() * .2 else .8)
	if hp > 0:
		return
	if has_state("phoenix"):
		states.erase("phoenix")
		hp = G.max_hp()
		states["phoenix_burst"] = G.now + 2.0
		lg.phoenix_burst()
	elif not kin.cheat():
		die()


func heal(n: float, show := true) -> void:
	if dead or n <= 0:
		return
	hp = minf(G.max_hp(), hp + n)
	if show and n >= 2:
		G.fx.text(mid() + Vector3(0, .9, 0), "+%d" % int(n), Color("8aff9a"), .7)


## the blow that ends it came off a blade: in two, until you get up
func split(q: Vector4) -> void:
	if cut_ or not dead:
		return
	cut_ = G.world.halves.wizard(self, q, vel + facing() * .2)
	if cut_:
		G.fx.burst(mid(), "metal", 14, 7, .22, .4)
		Sfx.at("slash", mid(), 6, .6)


func mend() -> void:
	if cut_:
		G.world.halves.whole(self)
		mdl.visible = true
	cut_ = false
	cut = null


func die() -> void:
	dead = true
	grip = null
	die_t = 0.0
	hp = 0.0
	streak_n = 0
	lg.gifts = 0
	mg.stop_beam()
	Sfx.hush()
	if not G.net.live:
		G.main.slow = .28   # the world holds its breath
		get_tree().create_timer(.7, false).timeout.connect(func(): G.main.slow = 1.0)
	st.clear()
	if cut == null:
		G.fx.boom(mid(), 2.0, "arcane")
	G.fx.shake(.7)
	Sfx.ui("hurt", 0, .6)
	drop_v = Vector3(G.to(2), 5.0, G.to(2)) + vel * .3
	if cut != null:
		split(cut)
	G.net.fallen(foe if t - foe_t < 6.0 else 0, cut if cut_ else null)
	G.main.on_death(G.net.live and t - foe_t < 6.0)


## buckle, topple, lie still, and let the little light go
func _death(dt: float) -> void:
	var was := die_t
	die_t += dt * (G.ts if G.ts > .05 else 1.0)
	var np := global_position
	vel.x = lerpf(vel.x, 0, minf(1, dt * 3)); vel.z = lerpf(vel.z, 0, minf(1, dt * 3))
	vel.y -= 24 * dt
	np += vel * dt
	var g: float = maxf(G.terrain.walk(np.x, np.z, np.y), G.terrain.pond(np.x, np.z, np.y) - .6)
	if global_position.y > g + .3:      # a wall, a roof, a deck: one lies on that as well
		g = maxf(g, G.terrain.built(Vector3(np.x, global_position.y, np.z), 1.0, global_position.y - np.y + .15))
	if np.y < g:
		np.y = g
		vel.y = 0
	global_position = np
	var a := clampf(die_t / .45, 0, 1)
	var fall := clampf((die_t - .38) / .62, 0, 1)
	fall = fall * fall
	if die_t > 1.0:   # one small bounce when the back meets the ground
		fall = 1.0 - .07 * absf(sin((die_t - 1.0) * 9.0)) * exp(-(die_t - 1.0) * 5.0)
	if was < 1.0 and die_t >= 1.0:
		G.fx.dust(np, 1.2)
		G.fx.shake(.25)
		Sfx.at("boom_s", np, -8, .7)
	mdl.rotation.x = -fall * 1.48
	mdl.position.y = fall * .16 * size
	var k := minf(1, dt * 12)
	b("hips", .30 * a * (1 - fall), 0, .12 * a, k); b("chest", .25 * a * (1 - fall) - .12 * fall, .15 * a, .1 * a, k); b("head", .45 * a * (1 - fall) - .1, .5 * fall, .3 * fall, k)
	b("legL", -.75 * a * (1 - fall) - .12, 0, .22 * a, k); b("legR", -.5 * a * (1 - fall) - .30 * fall, 0, -.26 * a, k); b("shinL", 1.2 * a * (1 - fall) + .2, 0, 0, k); b("shinR", .9 * a * (1 - fall) + .75 * fall, 0, 0, k)
	b("armL", -.5 * a, 0, 1.45 * fall + .3, k); b("foreL", -.35, 0, .2, k); b("armR", -.7 * a, 0, -1.6 * fall - .3, k); b("foreR", -.5, 0, -.3, k)
	b("hat2", -.3 * fall, 0, .3 * fall, k); b("hat3", -.5 * fall, 0, .5 * fall, k); b("cape1", .4 * fall, 0, .3 * fall, k); b("cape2", .2, 0, .3 * fall, k)
	if was < 1.5 and die_t >= 1.5:
		var w := Node3D.new()
		G.fx.add_child(w)
		w.global_position = np + Vector3(0, .5, 0)
		G.fx.mi(G.fx.sphere(), G.fx.orb_mat([Color(2, 2, 2), Color("b8fff0"), Color("4ac8d8")], 1.5, .25, 2.0), Vector3.ZERO, w).scale = Vector3.ONE * .16
		G.fx.trail(w, "light", .10, 40, 1.1)
		var rise := func(v): w.global_position = np + Vector3(sin(v * 9.0) * .35 * v, .5 + v * v * 5.0, cos(v * 9.0) * .35 * v)
		var tw = G.fx.create_tween()
		tw.tween_method(rise, 0.0, 1.0, 2.2)
		tw.tween_callback(w.queue_free)
		if self == G.player:
			G.fx.grey_goal = .55
		Sfx.at("shadow", np, 0, .7)
	if self != G.player:
		return
	if G.duel.watch() != null:
		return
	yaw += dt * .22
	pitch = lerpf(pitch, -.62, minf(1, dt * .8))


## let go of every spell that is still going
func drop_all() -> void:
	mg.stop_beam()
	if lg:
		lg.hold = {}
		lg.volt["on"] = false
	states.clear()
	cast_t = 0.0


func revive() -> void:
	mend()
	if self == G.player:
		G.fx.blind = 0.0
	kin.anew()
	steed.off()
	dead = false
	die_t = 0.0
	mdl.rotation.x = 0
	mdl.position.y = 0
	qs = 0.0
	glide = 0.0
	hp = G.max_hp()
	mana = G.max_mana()
	states.clear()
	st.clear()
	foe_t = -99.0
	vel = Vector3.ZERO
	G.fx.grey_goal = 0.0
	G.main.slow = 1.0


func on_kill(over: bool) -> void:
	combo += 1
	combo_t = 5.0
	mana = minf(G.max_mana(), mana + 8)
	if combo in [3, 6, 10, 15, 25, 40]:
		var w := {3: "Triple!", 6: "Rampage!", 10: "Unstoppable!", 15: "Cataclysm!", 25: "Archmage!", 40: "Illegal!"}
		G.ui.shout(w[combo], Color("ffd23a"))
		G.world.drop_gold(combo * 2, mid() + facing() * 2)


# ------------------------------------------------------------ casting
var pay_t := -9.0         # something you are holding is eating your mana
var whirl_t := 0.0        # once round, on the spot
var gold_v := 0.0         # how fast the golden ones have got
var fist_l := 0.0         # how long each button has been down, with all the locks open
var fist_r := 0.0
var fist_cd := 0.0
var paws := [false, false]      # for tests: the two buttons
var deeds := 0                  # every attack gets a number, so that one of them is not taken for five (crowd.gd)
var deed_t := -9.0


func _deed(on := false) -> void:      # on: the same one still going
	if not on or t - deed_t > 2.5:
		deeds += 1
		deed_t = t
var sec_t := 0.0                 # how long the right button has been down, for things that do more than swing
var sec_cd := 0.0
var sec_on := false              # drawn back, or shining
var sec_tap := false             # a click too short to be seen by asking
var sec_n := 0
var ray_t := 0.0
var fists_k := 0                 # which gloves you have on
const RAY := {"id": "Aray", "leg": "", "name": "Lamp", "el": "light", "el2": "", "form": "beam", "tw": [], "mana": 0, "cd": 0.0, "dmg": 5.0, "rar": 1, "desc": "", "rec": [], "seed": 0, "pot": false, "size": .8}


## a double barrel, or a machine's own arms: a click is one thing and holding the button another
func trade() -> String:
	if dead or steed.on() or drumming() or geared() or gated() or has_state("wolf") or has_state("titan") or has_state("giant") or has_state("susanoo") or has_state("quick") or has_state("arms"):
		return ""
	if held_n == 10:
		return "barrel"
	return "boiler" if held_n == 11 or held_n == 8 and fists_k >= 10 else ""


func _second(dt: float, ui: bool) -> void:
	sec_cd -= dt
	var k := trade()
	if k == "" or ui or stuck() or kin.idle_hands() or not G.duel.casting() or G.main.clash.busy() or lg.hold.has("id"):
		_second_off()
		return
	var down: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or paws[1]
	if down:
		sec_t += dt
		if sec_t < .22 or sec_cd > 0 and not sec_on:
			return
		if k == "barrel":
			if not sec_on:
				sec_on = true
				lg._tell_("draw", "k_draw", aim)
			cast_k = "draw"
			cast_n = .56
			cast_t = .40
			calm_t = 0.0
			return
		if mg.beams.has(0) and mg.beams[0].id != RAY.id:      # the other button is busy shining
			return
		if not sec_on:
			sec_on = true
			_deed()
			ray_t = 0.0
			G.net.know(RAY)
			Sfx.at("ray", mid(), -17, 1.6)
		_deed(true)
		ray_t -= dt
		var tick := ray_t <= 0
		if tick:
			ray_t = .1
			if mg.mark(aim, 1.2) != null:
				mana = minf(G.max_mana(), mana + .8)
		cast_k = "point"
		cast_n = .38
		cast_t = .24
		_beams(RAY, tick)
		return
	if sec_on:
		if k == "barrel":
			var z := clampi(int(round((sec_t - .22) / .75 * 4.0)), 0, 4)
			_deed()
			lg._tell_("heavy%d" % z, "k_heavy", aim, {"k": z})
			sec_cd = .7
	elif (sec_t > 0 or sec_tap) and sec_cd <= 0:
		sec_n += 1
		_deed()
		if k == "barrel":
			lg._tell_("shot%d" % (sec_n % 4), "k_shot", aim, {"k": sec_n % 4})
			sec_cd = .62
		else:
			var s := 0 if held_n == 11 else 1 if fists_k == 13 else sec_n % 2 if fists_k == 14 else 0      # (the lamp is in the right one)
			lg._tell_("jab%d" % s, "k_jab", aim, {"k": s})
			sec_cd = .34
	_second_off()


func _second_off() -> void:
	if sec_on and mg.beams.has(0) and mg.beams[0].id == RAY.id:
		for i in mg.beams.keys():
			mg.stop_beam(i)
	sec_on = false
	sec_t = 0.0
	sec_tap = false
var quick_s = null      # cast without being on a key


func spell():
	return quick_s if quick_s != null else G.bar[sel]


## every lock open, and that is what you have in hand: then your hands and feet are the spell
func gated() -> bool:
	return has_state("gates") and not dead and spell() != null and spell().leg == "gates"


## a drum round your neck: then both buttons are the drum
func drumming() -> bool:
	return has_state("drum") and not dead and spell() != null and spell().leg == "drum"


func art(id: String, el := "wind") -> void:
	var s := {"id": "A" + id, "leg": "k_" + id, "name": "", "el": el, "el2": "", "form": "", "tw": [], "mana": 0, "cd": 0, "dmg": 60, "rar": 3, "desc": "", "rec": [], "seed": 0, "pot": false, "size": 1.0, "pose": "point"}
	gesture(s)
	var sd := randi()
	mg.rng.seed = sd
	lg.rng.seed = sd
	_deed()
	last_cast = t
	G.net.cast(s, hand(), aim, sd)
	mg.cast(s, hand(), aim)


func _fists(dt: float) -> void:
	fist_cd -= dt
	if stuck() or steed.on() or kin.idle_hands() or not G.duel.casting() or G.main.clash.busy():
		return
	var on: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var l: bool = on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or paws[0]
	var r: bool = on and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or paws[1]
	var h: String = lg.hold.get("id", "")
	if h in ["peacock", "evening", "noon"]:
		if l if h == "peacock" else r:
			lg.touch(h)
			return
		lg._release()
	if l:
		if fist_l == 0 and fist_cd <= 0:
			art("gpunch")
			fist_cd = .17
		elif fist_l > .26 and fist_cd <= 0:
			art("peacock", "fire")
			fist_cd = .25
		fist_l += dt
	else:
		fist_l = 0.0
	if r and not l:
		if fist_r == 0 and fist_cd <= 0:
			art("gkick")
			fist_cd = .34
		elif fist_r > .42 and fist_cd <= 0:
			art("noon" if air else "evening")
			fist_cd = .5
		fist_r += dt
	else:
		fist_r = 0.0


## blades in your hands and a hook on each hip
func geared() -> bool:
	return has_state("gear") and not dead and spell() != null and spell().leg == "gear"


## R: everything back as it was, wherever it is on the bar and even if it is not
func unmake() -> void:
	if has_state("gear") and not dead:      # whatever is in your hand
		lg.take_off()
		return
	if drumming():
		lg.next_voice()
		return
	if not (G.sandbox or G.found.has("Lrewind")):
		Sfx.ui("deny", -8)
		G.ui.toast("You do not know how to unmake the hour yet", Color("b5fff2"))
		return
	if mg.beams.has(0) or lg.hold.has("id"):
		return
	quick_s = D.leg_spell("rewind")
	try_cast(true)
	quick_s = null


func try_cast(first: bool, tick := false) -> void:
	if steed.k == "colossus":      # those hands are too big for a wand
		_deed(not first)
		steed.fist()
		return
	if stuck() or gulp_t > 0 or not G.duel.casting() or kin.idle_hands() or G.main.clash.busy():
		return
	var s = spell()
	if s == null:
		if first:
			Sfx.ui("deny", -8)
			G.ui.toast("Empty slot. Brew something in the cauldron (C)", Color("ffb0a0"))
		return
	var L = lg
	if gated() and quick_s == null:      # (see _fists)
		return
	if drumming() and quick_s == null:
		if first:
			lg.tap(false)
		return
	if geared() and quick_s == null:
		lg.wind()
		return
	if s.leg == "haste" and has_state("quick"):
		return   # the button is a throttle now
	var held_leg: bool = s.leg in ["tidebind", "telek", "stonecall", "breath", "cleave", "ward"] or s.leg in CHARGED
	var holdable: bool = s.form == "beam" or held_leg
	if held_leg and not first:
		L.touch(s.leg)
	if not first and (not holdable and s.cd > .6 or s.leg in ["cleave", "ward"] or s.leg in CHARGED):
		return
	if cds.get(s.id, 0.0) > t:
		if first and cds[s.id] - t > .5:
			Sfx.ui("deny", -14)
		if holdable and s.form == "beam":
			_beams(s, false)
		return
	var cost: float = 0.0 if G.rules.mana else s.mana * (.5 if has_buff("arcane") else 1.0) * (.9 if race == 0 else 1.0)
	if mana < cost:
		if first:
			Sfx.ui("deny", -8)
			G.ui.shake_mana()
		return
	mana -= cost
	_deed(s.form == "beam" and not first)
	last_cast = t
	cds[s.id] = t + (minf(s.cd, .25) if G.rules.cool else s.cd * (.5 if has_buff("storm") else 1.0) * (.92 if race == 0 else 1.0) * G.duel.quick())
	gesture(s)
	if s.form == "beam":
		G.net.know(s)
		_beams(s, true)
	else:
		var sd := randi()
		mg.rng.seed = sd
		lg.rng.seed = sd
		var to_: Vector3 = G.luna.home if s.get("leg", "") == "moon" and G.luna.on else aim      # pulled down from up there: onto the place you left
		if G.net.live:
			var id = s.id
			s = mg.resolve(s)
			s.id = id
			_wide(s)
			G.net.cast(s, hand(), to_, sd)
		else:
			s = s.duplicate()
			_wide(s)
		G.fx.light(hand(), D.EL[s.el].mid, 8, 4, .2)
		L.free = false
		mg.cast(s, hand(), to_)
		if not L.free:
			L.more_hands(s)
		if L.free:   # only half a spell so far: no charge yet
			mana += cost
			cds[s.id] = t + .2
		else:
			for i in clones.size():
				if is_instance_valid(clones[i]):
					L.mimic(s, clones[i], i, aim)
	if s.leg != "invis" and (has_state("invis") or has_state("ambush")):
		states.erase("invis")
		get_tree().create_timer(.8, false).timeout.connect(func(): states.erase("ambush"))
	if G.tut == 1:
		G.main.tut_next(2)


## golden people cast bigger. (Under another name, so that your friends do not mix the two up)
func _wide(s: Dictionary) -> void:
	if kin.girth() > 1.0 and s.leg == "":
		s.size *= kin.girth()
		s.id = str(s.id) + "+"


## a dart is flicked, a boulder is heaved, a storm is called down with both arms
func gesture(s: Dictionary) -> void:
	if s.leg in ["k_beat", "drum"]:
		return
	cast_n = .38
	if s.has("pose"):
		cast_k = s.pose
	elif s.leg != "":
		cast_k = {"deathball": "raise", "nuke": "raise", "supernova": "raise", "zeus": "raise", "thunder": "raise", "fairsky": "raise", "timestop": "spread", "shrine": "sign", "cutter": "sweep", "sever": "sweep", "hollow": "sign", "blackhole": "sign", "furnace": "push", "sparrow": "low", "punch": "wind", "flurry": "push", "kame": "cup", "breath": "push", "cleave": "sweep", "ward": "spread", "barrage": "push", "overdue": "read", "barge": "barge", "walkoff": "spread", "caseclosed": "wind", "goingup": "low", "partinggift": "throw", "comehere": "push", "fullsteam": "blast"}.get(s.leg, "raise" if s.mana > 55 else "slam" if s.el in ["earth", "nature", "metal"] else "push")
	else:
		cast_k = {"bolt": "point", "barrage": "point", "beam": "point", "nova": "slam", "wall": "slam", "rain": "raise", "orbit": "spread", "familiar": "raise", "vortex": "sweep", "trap": "slam", "wave": "push", "blade": "sweep", "bomb": "throw", "fangs": "slam", "serpent": "push", "dash": "point"}.get(s.form, "point")
	if cast_k != "point":
		cast_n = .56 if cast_k != "sweep" else .46
	cast_t = cast_n


func _beams(s: Dictionary, tick: bool) -> void:
	mg.do_beam(s, hand(), aim, tick)
	if more != null and has_state("arms"):
		for i in 3:
			mg.do_beam(s, more.palms[i], aim, tick, 11 + i)
	for i in clones.size():
		if is_instance_valid(clones[i]):
			var o: Dictionary = s.duplicate()
			o.dmg *= .5
			mg.do_beam(o, clones[i].global_position + Vector3(0, 1.4, 0), aim, tick, i + 1)


func melee() -> void:
	_deed()
	if has_state("susanoo") or gated() or G.main.clash.busy():      # it does that for you
		return
	if steed.on() and steed.k != "cloud":
		steed.bite()
		return
	if drumming() and not stuck():
		lg.tap(true)
		return
	if geared() and not stuck():
		lg.blade(1)
		return
	if melee_t > 0 or has_state("quick") or stuck() or kin.idle_hands():
		return
	if trade() != "":      # (see _second)
		sec_tap = true
		return
	G.net.tell("swing", [])
	melee_t = .42
	cast_t = 0
	var f := facing()
	Sfx.at("slash", mid(), -4)
	await G.wait(.12)
	_smite(f, true)
	if has_state("arms") and more != null:      # and the other three
		for i in 3:
			await G.wait(.07)
			if dead:
				return
			Sfx.at("whoosh", mid(), -8, 1.3 + i * .15)
			_smite(facing(), false)


func _smite(f: Vector3, first: bool) -> void:
	var titan := has_state("titan")
	var p := mid() + f * (1.4 if not titan else 2.0) * size
	var reach := (1.9 if not titan else 3.4) * size
	var got := false
	for c in mg.foes(p, reach):
		got = true
		var pw := (12.0 if not has_state("wolf") else 34.0) * G.power()
		if titan:
			c.damage(140 * G.power(), "earth", (f + Vector3(0, .55, 0)) * 60 * maxf(1, c.d.m * .6))
			G.fx.boom(c.mid(), 3.2, "earth")
		else:
			c.damage(pw, "", f * 6 + Vector3(0, 2.5, 0))
			if has_state("wolf"):
				lg._claws(c.mid(), f, "blood")
				heal(4)
			G.fx.burst(c.mid(), "light", 12, 7, .25, .4)
			if first:
				mana = minf(G.max_mana(), mana + 6)
	for c in G.creatures:
		if (c.team == 2 or c.kind in G.NPC) and not c.dead and G.body(c, p).distance_to(p) < reach + (.4 if c.kind != "whale" else c.rad):
			c.damage(12, "", f * 6 + Vector3(0, 4, 0))
	if titan:
		G.fx.shake(.4)
		G.fx.ring(G.terrain.surf(p), 5, "earth", .4)
		G.world.hurt(p, 3.6, 200, "earth", f * 22)
	else:
		G.world.hurt(p, 1.0, 16, "", f * 3)


func dash(dir: Vector3, s: Dictionary, k: float) -> void:
	var from := global_position
	ghost_t = .5
	var v := dir * 44.0
	v.y = clampf(v.y, -8, 22) + 2
	vel = v
	air = true
	states["dash"] = G.now + .30
	var tr = G.fx.trail(tip, s.el, (.30 if s.el == "storm" else .9) * s.size, 26, .45, true, [Color(1.4, 1.5, 1.6), Color(.62, .76, 1), Color(.24, .28, 1)] if s.el == "storm" else G.fx.pal2(s.el, s.el2))
	G.fx.puffs(mid(), 1.2, s.el, 8, .6, D.EL[s.el].edge)
	var hit := []
	for i in 9:
		await G.wait(.034)
		for c in mg.foes(mid(), 1.7 * s.size):
			if not hit.has(c):
				hit.append(c)
				mg.strike(c, s, k, dir * 8 + Vector3(0, 6, 0))
				G.fx.burst(c.mid(), s.el, 18, 8, .3, .5)
		mg.ground(global_position + Vector3(0, .3, 0), 1.7 * s.size, s.el)
	vel *= .35
	if is_instance_valid(tr):
		tr.dead = true
	mg.impact(mid(), s, k * .8, 2.6)


func drink(now := false) -> void:
	if G.potions.is_empty():
		G.ui.toast("No potions. Switch the cauldron to Potion mode (C)", Color("ffb0a0"))
		return
	if stuck() or kin.idle_hands():
		return
	psel = posmod(psel, G.potions.size())
	if G.duel.on and not now:
		if gulp_t <= 0 and G.duel.casting():
			gulp_t = 1.0
			mg.stop_beam()
			G.ui.toast("Drinking...", Color("a0e8ff"))
			Sfx.ui("gulp", -6, .8)
		return
	var p: Dictionary = G.potions[psel]
	var s: Dictionary = p.spell
	p.n -= 1
	if p.n <= 0:
		G.potions.remove_at(psel)
	var dur = (26.0 + s.rar * 5) * (1.5 if "linger" in s.tw or "giant" in s.tw else 1.0)
	Sfx.ui("gulp", 0)
	for e in [s.el, s.el2]:
		if e == "":
			continue
		buffs[e] = G.now + dur
		match e:
			"light": heal(G.max_hp() * .6)
			"water": mana = minf(G.max_mana(), mana + G.max_mana() * .5)
			"metal": shield = 90.0 + G.level * 5
	G.net.tell("drink", [s])
	sides[s.form] = G.now + dur
	side_s[s.form] = s
	side_cd[s.form] = 0.0
	if "giant" in s.tw:
		states["giant"] = G.now + dur * .6
	match s.form:
		"orbit", "blade":
			var o := s.duplicate()
			o.form = "orbit"
			if s.form == "blade": o.el = "metal"
			mg._orbit(o, .8)
			for q in mg.orbits: q.end = G.now + dur
		"familiar": mg._pet(s, .8)
	G.fx.pillar(global_position, 1.0, 5, s.el, .7)
	G.fx.burst(mid(), s.el, 40, 5, .3, 1.0)
	G.ui.toast("%s: %s" % [s.name, s.desc], D.EL[s.el].mid)
	G.changed.emit()


func _sides(dt: float) -> void:
	for f in sides:
		if sides[f] < G.now:
			continue
		side_cd[f] = side_cd.get(f, 0.0) - dt
		if side_cd[f] > 0:
			continue
		var s: Dictionary = side_s[f]
		var c = mg.nearest(mid(), 16)
		match f:
			"bolt":
				side_cd[f] = .8
				if c:
					mg.shoot(mid() + Vector3(0, .5, 0), (c.mid() - mid()).normalized() * 34, s, .6, 1.4, .2).soft = true
			"barrage":
				side_cd[f] = 2.6
				if c:
					var o := s.duplicate(); o.form = "barrage"
					mg._form(o, mid(), c.mid(), .8)
			"beam":
				side_cd[f] = .3
				if c:
					for e in [-.06, .06]:
						G.fx.bolt(mid() + Vector3(e, .35, 0), c.mid(), s.el, .06, .2, 0, .01)
					mg.strike(c, s, 1.6, Vector3.ZERO, true)
			"trap":
				side_cd[f] = 3.0
				var o := s.duplicate(); o.form = "trap"
				mg._form(o, mid(), global_position - facing(), .8)
			"serpent":
				side_cd[f] = 5.0
				if c:
					var o := s.duplicate(); o.form = "serpent"
					mg._form(o, mid(), c.mid(), .8)
			"rain":
				side_cd[f] = .7
				heal(2, false)
				G.fx.burst(global_position + Vector3(0, 3, 0), "water", 8, 2, .2, .8)
				for q in mg.foes(global_position, 4):
					q.put("wet", 4)
			_:
				side_cd[f] = 1.0
	if has_buff("poison") and fmod(G.now, 1.0) < dt:
		for c in mg.foes(global_position, 5):
			c._status("poison", 1)
		G.fx.burst(mid(), "poison", 12, 4, .3, .8)


## burning, bleeding and the rest, twice a second
func _ails(dt: float) -> void:
	ail_t -= dt
	if ail_t > 0:
		return
	ail_t = .5
	for q in [["burn", .016, "fire"], ["venom", .013, "poison"], ["bleed", .011, "blood"]]:
		if has(q[0]) and not dead and G.rules.hurt:
			G.fx.burst(mid(), q[2], 6, 2, .26, .6)
			damage(G.max_hp() * q[1] * float(G.rules.duel), "", Vector3.ZERO, true)
	for k in st.keys():
		if st[k] < t:
			st.erase(k)


# ------------------------------------------------------------ moving
func look(e: InputEventMouseMotion) -> void:
	yaw -= e.relative.x * .0026
	pitch = clampf(pitch - e.relative.y * .0024, -1.35 if G.luna.space < .1 else -1.55, 1.15 if G.luna.space < .1 else 1.5)


var tilt := Basis()      # how far the eye is off, when up has just changed its mind (luna.gd)
var deck = null          # the moving floor under you
var deck_t := -9.0


func _physics_process(dt: float) -> void:
	if G.main == null or not G.main.playing:
		return
	t += dt
	if G.main.stop_held and G.main.stopped():   # not even a blink
		return
	var own := dt
	ghost_t -= dt; cast_t -= dt; melee_t -= dt
	streak_t -= dt; combo_t -= dt
	if combo_t < 0: combo = 0
	if streak_t < 0: streak_n = 0
	land_t -= dt; reach_t -= dt; whirl_t -= dt
	if gulp_t > 0:
		gulp_t -= dt
		if gulp_t <= 0 and not dead:
			drink(true)
	if dead:
		_death(dt)
		return
	var iv := Vector2.ZERO
	var ui: bool = not G.ui.walks()
	if not ui:
		iv = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		iv = iv.limit_length(1)
	if G.main.auto_in != Vector2.ZERO:
		iv = G.main.auto_in
	var sprint := Input.is_physical_key_pressed(KEY_SHIFT) and not ui
	var pinned: bool = st.size() > 0 and (has("frozen") or has("gold") or has("bubble") or has("root") or has("float") or has("shock") or has("redmoon"))
	if st.size() > 0:
		_ails(dt)
		if dead:
			return
	pinned = pinned or kin.changing() or lg.hold.get("id", "") in PALM
	if pinned:
		iv = Vector2.ZERO
		sprint = false
	var f := facing()
	var rgt := Vector3(-f.z, 0, f.x)
	var wish := (f * -iv.y + rgt * iv.x)
	var ghostly := has_state("wisp")      # nothing left to be heavy with
	var fly := has_state("fly") or ghostly
	var sp := (8.6 if sprint else 5.8) * (1.45 if has_buff("wind") else 1.0) * (2.1 if has_state("haste") else 1.0) * (1.0 + (size - 1) * .45)
	sp *= kin.speed() * G.duel.feet()
	var rush := t < rush_t and not pinned
	if rush:   # straight at whatever you look at, a little to the side if you like
		wish = (f + rgt * iv.x * .75).normalized()
		sp = rush_v * (1.25 if has_buff("wind") or has_state("haste") else 1.0) * (1.0 + (size - 1) * .45)
	elif charging():   # both hands are full. Looking around is free
		sp *= .3
	if st.size() > 0:
		sp *= (.6 if has("chill") or has("slow") else 1.0) * (.7 if has("heavy") else 1.0) * (.8 if has("shrink") else 1.0) * (.4 if has("dance") else 1.0)
	if steed.on():
		sp = steed.ground_speed(sprint) * (.3 if charging() else 1.0)
		if crawls() and not air and wish.length() > .1:      # as fast up a hill as along it, and no faster
			var hn: Vector3 = G.terrain.normal(global_position.x, global_position.z, global_position.y)
			var up_ := -(hn.x * wish.x + hn.z * wish.z) / maxf(.05, hn.y)
			sp /= sqrt(1.0 + up_ * up_)
	var grav = (24.0 if not G.luna.on else G.luna.G_UP) * (.35 if has_buff("void") else 1.0)
	G.luna.crouch(dt, not ui and (Input.is_physical_key_pressed(KEY_SPACE) or gas), not fly and not steed.on(), not pinned)
	var gnd: float = G.terrain.walk(global_position.x, global_position.z, global_position.y)
	var surf_walk: bool = has_side("wave") or has_state("haste")
	var wat: float = G.terrain.pond(global_position.x, global_position.z, global_position.y)   # where the water stands
	if surf_walk and gnd < wat + .05 and global_position.y > wat - 1.0:
		gnd = wat + .06
	var deep := wat - gnd > .95
	var swim := deep and global_position.y < wat - .55
	wet = swim
	var sink: bool = not ui and Input.is_physical_key_pressed(KEY_CTRL)
	if not swim or fly or steed.on():
		under = false
	elif sink and not under and not pinned and not surf_walk:
		under = true
		G.fx.burst(Vector3(global_position.x, wat, global_position.z), "water", 16, 4.0, .22, .6)
		Sfx.at("splash", global_position, -8)
	elif under and not sink and global_position.y > wat - .80:
		under = false
	if wat - global_position.y > .35 and not surf_walk:   # it takes you along
		vel += G.terrain.water.current(global_position.x, global_position.z).limit_length(12) * dt * (3.2 if swim else 1.1)
	var quick := has_state("quick")
	if quick:
		var mouse := not ui and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		var go: bool = gas or mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and spell() != null and spell().leg == "haste"
		if mouse and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			qs = move_toward(qs, 3.0, dt * 60)
		elif go:
			qs = move_toward(qs, 90.0, dt * 24)
		if wish.length() < .1 and (go or qs > 20):
			wish = f
		sp = qs
	if sec_on and held_n == 10:      # a fist that heavy takes some carrying
		sp *= .6
	glide = move_toward(glide, 1.0 if (has_state("feather") or kin.drift()) and air and vel.y < 1.0 and not ui and (Input.is_physical_key_pressed(KEY_SPACE) or gas) else 0.0, dt * 5)
	if glide > 0:
		sp = maxf(sp, 12.0)
	size = lerpf(size, 3.4 if has_state("giant") else (.45 if has("shrink") else 1.0), minf(1, dt * 4))
	mdl.scale = build * size
	if G.fields.size() > 0:
		vel += mg.force(global_position, true, false) * dt * .10
		if G.rules.ff and G.rules.hurt and not warded(0.0, Vector3.ZERO):   # a friend's whirlwind means it
			var pull: Vector3 = mg.force(global_position, false, true) * dt * .55
			vel += pull
			if pull.y > .12:
				air = true
	var rid: bool = steed.drive(dt, iv, sprint, ui)
	var crawl := crawls()
	if (charging_run() or crawl) and not rid and not fly and not swim and (not pinned or crawl):
		_wall_probe(wish, sp, dt)
	else:
		wall_on = false
	if rid:
		fly = true
	elif wall_on:
		vel = vel.lerp(Quaternion(Vector3.UP, wn) * (wish * sp) - wn * 2.0, minf(1, dt * 14))
		air = false
		coyote = .12
	elif not pinned and not swim and G.luna.drive(dt, iv, ui):
		pass
	elif fly:
		var up := 0.0
		if not ui:
			up = float(Input.is_physical_key_pressed(KEY_SPACE)) - float(Input.is_physical_key_pressed(KEY_CTRL))
		var look3 := Vector3(f.x * cos(pitch), sin(pitch), f.z * cos(pitch))
		var w3 := (look3 * -iv.y + rgt * iv.x) * ((26.0 if sprint else 15.0) if not ghostly else (17.0 if sprint else 11.0)) + Vector3(0, up * (11 if not ghostly else 9), 0)
		if has_state("golden") and t > push_t:      # the longer you hold Shift the faster it gets; let go of everything and you hang there
			var way := look3 * -iv.y + rgt * iv.x + Vector3(0, up, 0)
			if way.length() < .1:
				gold_v = 0.0
				vel = Vector3.ZERO
			else:
				gold_v = maxf(gold_v, 17.0)
				if sprint:
					gold_v = maxf(gold_v, 28.0) + dt * (14.0 + gold_v * .10)
				vel = vel.lerp(way.normalized() * gold_v * minf(1.0, way.length()), minf(1, dt * 8.0))
		else:
			vel = vel.lerp(w3, minf(1, dt * 3.5))
		air = true
	elif has_state("gear") and not swim and not pinned and not rush and st.is_empty() and lg.drive(dt, wish):
		pass
	else:
		var ac := 11.0 if not air else 3.2
		if quick:
			ac = lerpf(11.0, 5.0, qs / 90.0)
		if glide > 0:
			ac = 2.2
		if rush:
			ac = 9.0
		if has_state("dash") or t < push_t:
			ac = 0.0
		if swim:
			sp *= .62 if race != 6 else 1.5
		if steed.k == "buggy" and not swim:
			if t >= push_t:
				steed.wheel(dt, iv, sprint, ui)
		else:
			var hv := Vector3(vel.x, 0, vel.z).lerp(wish * sp, minf(1, dt * ac))
			vel.x = hv.x
			vel.z = hv.z
		if under:      # where you look, and up and down with the keys; otherwise you hang there
			var up := 0.0 if ui or pinned else float(Input.is_physical_key_pressed(KEY_SPACE)) - float(sink)
			var look3 := Vector3(f.x * cos(pitch), sin(pitch), f.z * cos(pitch))
			var w3 := (look3 * -iv.y + rgt * iv.x) * sp if not pinned else Vector3.ZERO
			w3.y += up * (5.0 if race != 6 else 9.0) + sin(t * 1.6) * .06
			vel = vel.lerp(w3.limit_length(maxf(sp, 5.0 if race != 6 else 9.0)), minf(1, dt * 4.0))
			if sink or up <= 0 and w3.y < .1:
				vel.y = minf(vel.y, (wat - .82 - global_position.y) * 5.0 + .4)
			air = false
			coyote = 0.0
		elif swim:
			vel.y = lerpf(vel.y, clampf((wat - .62 + sin(t * 2) * .05 - global_position.y) * 5.0, -7.0, 7.0), minf(1, dt * 6))      # (you come up, you are not shot out)
			air = false
			coyote = .1
		elif has("float") or has("bubble"):
			air = true
			if t > push_t:
				vel.y = lerpf(vel.y, 2.4 if global_position.y < gnd + 6 else 0.0, minf(1, dt * 4))
		elif hover_t > 0:   # held up by something you made
			hover_t -= dt
			air = true
			vel.y = lerpf(vel.y, clampf((hover_y - global_position.y) * 2.2, -4.0, 4.5), minf(1, dt * 5))
		elif not has_state("dash"):
			vel.y = maxf(vel.y - grav * dt, -62.0)
			if glide > 0:
				vel.y = maxf(vel.y, lerpf(vel.y, -2.3, minf(1, dt * 9)))
	vel.y = G.luna.lid(global_position.y, vel.y)
	var fv := vel.y   # how fast we were falling, before the ground had its say
	velocity = vel
	if G.terrain.slabs.live.size() > 0 and not fly:   # riding a mountain down
		global_position += G.terrain.slabs.drift(global_position) * Vector3(1, 0, 1) * dt
	var old := global_position
	move_and_slide()
	vel = velocity
	for i in get_slide_collision_count():      # a back or a basket: from here on it takes you along, also while you hop about on it
		var sc := get_slide_collision(i)
		if sc.get_collider() is Node and sc.get_collider().has_meta("deck") and sc.get_normal().y > .4:
			deck = sc.get_collider()
			deck_t = t
	if deck != null and (not is_instance_valid(deck) or fly or swim or rid or t - deck_t > 1.3):
		deck = null
	var np := global_position
	np = G.world.push_out(np, .35 * size if not steed.on() else .8) if not has_state("mist") or G.world.mazes.at(np) != null else np
	if vel.y > 0 and G.terrain.roofed(np) and G.terrain.open(np + Vector3(0, 1.75 * size, 0)) < .1:   # mind your head
		vel.y = 0
		np.y = old.y
	np = G.terrain.stop(old, np, (1.3 if not rush and not crawl else 6.0) * size + (qs * .06 if quick else 0.0))
	gnd = G.terrain.walk(np.x, np.z, np.y)
	if surf_walk and gnd < wat + .05 and np.y > wat - 1.0:
		gnd = wat + .06
	var nrm: Vector3 = G.terrain.normal(np.x, np.z, np.y)
	var was := air
	var back := 0.0      # some of them bounce
	if wall_on:
		np.y = maxf(np.y, gnd)
	elif np.y <= gnd or (not air and not (is_on_floor() and np.y > gnd + .015) and np.y < gnd + .55 + (qs * .05 if quick else 0.0) and vel.y <= .5 and not fly and not under):
		if np.y < gnd - .01 or not air:
			if was and fv < -2:
				_land(-fv)
				back = steed.landed(-fv)
				gnd = minf(gnd, G.terrain.walk(np.x, np.z, np.y))      # what it dug, it stands in
			np.y = gnd
			vel.y = back if not fly else maxf(vel.y, 0)
			air = back > 0
			coyote = .12
			if nrm.y < .62 and not surf_walk and not quick and not charging_run() and not crawl:   # too steep: slide
				var dn := Vector3(nrm.x, 0, nrm.z).normalized()
				np += dn * dt * 7.0 * (.75 - nrm.y) * 4
	elif is_on_floor():
		if was and fv < -2:
			_land(-fv)
		air = false
		coyote = .12
	elif not swim:
		air = true
		coyote -= dt
	if G.luna.space <= 0 or np.y < G.luna.LID + 60.0 and not G.luna.on:
		np.x = clampf(np.x, -G.EDGE, G.EDGE)
		np.z = clampf(np.z, -G.EDGE, G.EDGE + 4096.0)
	if steed.on() and np.y > G.luna.LID + 50.0 and not G.luna.on:      # the air is too thin for wings
		np.y = G.luna.LID + 50.0
	elif steed.on() and G.luna.on:
		np.y = minf(np.y, G.luna.UP + G.luna.LID_UP)
	if np.y < G.terrain.caves.LOW - 2 or is_nan(np.x):
		np = safe
		vel = Vector3.ZERO
	if more != null and more.h != null and more.h.state < 2:      # you are not going anywhere with that on your hands
		np = more.pin(np)
	np = G.world.mazes.hold(np, 1.75 * size)
	if grip != null:
		np = _gripped(dt, np)
	var lv = G.world.lava_at(np)
	if lv:   # hot feet: a yelp, a scorch and a big hop out
		np.y = lv[3]
		vel = Vector3(np.x - lv[0], 0, np.z - lv[1]).normalized() * 6.0 + Vector3(0, 15, 0)
		air = true
		G.fx.burst(np, "fire", 22, 9, .5, .8)
		if not has_buff("fire"):
			damage(14, "fire")
	global_position = np
	if not air and gnd > maxf(wat, 0.0) + .3:
		safe = np
		jumps = (2 if has_side("dash") else 0) + kin.hops()
	if has_state("giant") and not air and Vector2(vel.x, vel.z).length() > 2:
		spin_f += dt
		if spin_f > .42:
			spin_f = 0
			G.terrain.dent(np, 2.4, .7)
			G.fx.shake(.3, np)
			G.fx.dust(np, 2.2)
			Sfx.at("boom_s", np, 0, .8)
			G.world.hurt(np + Vector3(0, 1, 0), 2.6, 90, "earth")
			for c in mg.foes(np, 3.0):
				c.damage(60 * G.power(), "earth", (c.global_position - np).normalized() * 9 + Vector3(0, 8, 0))
	hp = minf(G.max_hp(), hp + dt * ((1.2 if G.now - last_hurt > 6 else 0.0) + (7.0 if has_buff("nature") else 0.0)))
	if t > pay_t:
		mana = minf(G.max_mana(), mana + dt * mana_flow())
	_sides(dt)
	_aim()
	if not ui and not G.main.photo:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			try_cast(false)
	if not ui and gated():
		_fists(dt)
	_second(dt, ui)
	if lg.flowing:
		_deed(true)
	if not wall_on:      # a steep hill is a wall as well, as long as you keep running
		wn = nrm if (charging_run() or crawl) and not air and nrm.y < .86 else Vector3.UP
	_pose(own, Vector2(vel.x, vel.z).length() if not wall_on else vel.length(), swim, fly or G.luna.going)


## how much mana comes back in a second. It trickles as long as anybody is fighting: a big spell is a decision, and a potion worth brewing.
## A breather helps a little. Only when it has been quiet for a while does it pour, and never in the arena
func mana_flow() -> float:
	var rest := t - last_cast
	var n: float = 3.2 + G.level * .12
	if rest > 9.0 and G.now - last_hurt > 9.0 and not (G.duel != null and G.duel.on and G.duel.phase != "wilds"):
		n *= 4.2
	elif rest > 4.0:
		n *= 1.7
	return n * (3.6 if has_buff("water") else 1.0)


## running about with something loud in your hand
func charging_run() -> bool:
	return lg != null and lg.hold.get("id", "") in RUSH


## the slug goes up anything
func crawls() -> bool:
	return steed != null and steed.k in steed.PALS.SLUGS


## is there something upright in the way? Then it is a floor
func _wall_probe(wish: Vector3, sp: float, dt: float) -> void:
	var into := -wn if wall_on else wish
	if t < wall_no or into.length() < .1:
		wall_on = false
		return
	into = into.normalized()
	var sps := get_world_3d().direct_space_state
	var r: float = .6 * size + sp * dt + (.45 if wall_on else 0.0)
	var hit := {}
	for y in ([.12, .8] if wall_on else [.55, 1.05]):
		var o: Vector3 = global_position + Vector3(0, y * size, 0)
		hit = sps.intersect_ray(PhysicsRayQueryParameters3D.create(o - into * .1, o + into * r, 1))
		if hit:
			break
	if hit and absf(hit.normal.y) < .75:
		if not wall_on:
			wn = hit.normal
			vel = Quaternion(Vector3.UP, wn) * vel
			Sfx.at("step_wood", global_position, 0)
		wall_on = true
		wn = wn.lerp(hit.normal, minf(1, dt * 14)).normalized()
		if wish.dot(wn) > .35 and global_position.y < G.terrain.h(global_position.x, global_position.z) + .3:
			wall_on = false      # down again, and away from it
	elif wall_on:      # over the edge and onto whatever is up there
		wall_on = false
		wall_no = t + .12
		if vel.y > 1.0:
			vel = (-wn * Vector3(1, 0, 1)).normalized() * maxf(5.0, sp * .55) + Vector3(0, 4.6 if not steed.on() else 3.0, 0)
			air = true


func charging() -> bool:
	return lg != null and lg.hold.get("id", "") in CHARGED


## the same camera in the same hands, only further back
func zoom(d: float, secs: float, side := 0.0, up := 0.0) -> void:
	zoom_goal = d
	zoom_og = Vector2(side, up)
	zoom_t = secs


## float a few metres up for a few seconds
func hover(h: float, secs: float) -> void:
	hover_y = global_position.y + h
	hover_t = secs
	air = true
	vel.y = maxf(vel.y, 2.0)


func jump() -> void:
	if kin.changing():
		return
	if wall_on and not dead and not steed.on():      # push off
		wall_on = false
		wall_no = t + .35
		vel = wn * 9.0 + Vector3(0, 9.0, 0)
		air = true
		Sfx.at("jump", global_position, -6)
		return
	if dead or under or charging() and not charging_run() or has_state("fly") or has_state("wisp") or has_state("still") or has_state("heap") or has("root") or has("frozen") or has("gold") or has("bubble"):
		return
	if steed.k == "buggy":      # that is the handbrake
		return
	if coyote > 0 or jumps > 0:
		if coyote <= 0:
			jumps -= 1
			G.fx.ring(global_position + Vector3(0, .1, 0), 1.6, "wind", .3)
		coyote = 0
		air = true
		if steed.on():
			vel.y = steed.jump_v()
			Sfx.at("jump", global_position, 0, .6)
			return
		if G.luna.on and is_same(G.player, self) and not steed.on():      # it depends on how long you hold it
			coyote = .12
			air = false
			return
		vel.y = 9.4 * (1.5 if has_buff("wind") else 1.0) * (1.7 if has_state("titan") else 1.0) * (1.0 + (size - 1) * .3) * kin.spring()
		Sfx.at("jump", global_position, -9)


## what is underfoot, for footsteps
func _ground_snd() -> String:
	var p := global_position
	if G.luna.on:
		return "step_sand"
	if G.terrain.roofed(p):
		return "step_stone"
	if is_on_floor() and p.y > G.terrain.h(p.x, p.z) + .3:
		return "step_wood" if G.world.near(p, 1.0).is_empty() and p.y < 4.0 else "step_stone"
	if p.y < G.terrain.pond(p.x, p.z, p.y) + .12:
		return "step_water"
	if G.terrain.frost(p.x, p.z) > .4:
		return "step_snow"
	match G.terrain.biome_at(p.x, p.z):
		"peaks":
			return "step_snow"
		"desert":
			return "step_sand"
		"canyon", "volcano":
			return "step_stone"
	if p.y < 1.6 and G.terrain.grass(p.x, p.z) < .2:
		return "step_sand"
	return "step"


func soft_fall() -> bool:
	if has_state("leapt"):
		return true
	for q in ["feather", "fly", "quick", "titan", "giant", "mist", "dash", "verdict"]:
		if has_state(q):
			return true
	if has_buff("void") or has_side("bomb") or kin.soft() or steed.on():
		return true
	for z in lg.bounce:
		if global_position.distance_to(z.p) < 15:
			return true
	return false


func _land(v: float) -> void:
	if G.luna.landed(v):
		return
	if v > 6:
		G.fx.dust(global_position, minf(2.4, v * .08))
		Sfx.at(_ground_snd(), global_position, minf(4.0, -4 + v * .5), .8)
	if v > 15:
		land_t = .4
	if v > 18.5 and G.terrain.under(global_position.x, global_position.z, global_position.y) > G.terrain.pond(global_position.x, global_position.z, global_position.y) - .5:
		if soft_fall():
			if has_state("feather"):
				G.fx.burst(global_position, "wind", 30, 5, .3, 1.2, 2)
				G.fx.puffs(global_position, 1.6, "wind", 8, .7, Color.WHITE)
		else:   # about seven metres is where it starts to hurt
			G.fx.ring(global_position, 3.0, "earth", .3, .15)
			G.fx.shake(minf(.8, v * .02))
			var was := ghost_t
			ghost_t = 0
			damage((v - 18.5) * 5.0 * (.5 if has_buff("wind") else 1.0))
			if hp > 0:
				ghost_t = maxf(was, .2)
	states.erase("leapt")      # once
	if v > 9:
		if has_side("bomb"):
			mg.impact(global_position + Vector3(0, .4, 0), side_s.bomb, 1.0, 4.5)
		if has_side("fangs"):
			for i in 3:
				mg._fangs(side_s.fangs, global_position, facing().rotated(Vector3.UP, i * TAU / 3), .7)
	if v > 12 and has_state("titan") or v > 16 and has_state("giant"):
		var r := clampf(v * .34, 4, 11)
		G.fx.boom(global_position + Vector3(0, .5, 0), r, "earth")
		G.terrain.dent(global_position, r * .8, r * .4)
		G.world.hurt(global_position, r, 220, "earth")
		for c in mg.foes(global_position, r):
			c.damage(90 * G.power(), "earth", (c.global_position - global_position).normalized() * 10 + Vector3(0, 12, 0))


func _aim() -> void:
	var dv := -eye.basis.z
	# looked for from level with you onwards: what stands beside or behind you, where the eye is, is not in the way
	var o := eye.origin + dv * maxf(0.0, (mid() - eye.origin).dot(dv))
	if G.terrain.open(o) < .1:      # over the shoulder is inside the rock: from the chest, then
		o = mid()
	var g: Vector3 = G.terrain.ray(o, dv, 220.0)
	var best := maxf(o.distance_to(g), 1.2)
	var rq := PhysicsRayQueryParameters3D.create(o, o + dv * best, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(rq)
	if h:
		best = maxf(o.distance_to(h.position), 1.2)
	G.main.hot = null
	for c in G.creatures:
		if not G.prey(c) or c.get("visible") == false or c.kind == "player" and c.hidden():
			continue
		if c.kind == "whale":
			if h and h.collider == c.deck:
				G.main.hot = c
			continue
		var k: float = (c.mid() - o).dot(dv)
		if k > -.5 and k < best + 1.0:
			var q := o + dv * k
			if q.distance_to(c.mid()) < c.rad + .35 + k * .012:
				best = k
				G.main.hot = c
	aim = o + dv * best


func _process(dt: float) -> void:
	if cam == null:
		return
	_camera(dt)
	if hand_at and staff and dead:   # it clatters down beside you
		drop_v.y -= 18 * dt * G.ts
		var q := staff.global_position + drop_v * dt * G.ts
		var fl: float = maxf(G.terrain.under(q.x, q.z, q.y), G.terrain.pond(q.x, q.z, q.y)) + .06
		if q.y < fl:
			if drop_v.y < -3: Sfx.at("bones", q, -6, 1.3)
			q.y = fl
			drop_v = Vector3(drop_v.x * .4, -drop_v.y * .25, drop_v.z * .4)
		staff.global_position = q
		var flat := Vector3(sin(mdl.rotation.y + 1.2), .02, cos(mdl.rotation.y + 1.2)).normalized()
		var lie := Basis(flat.cross(Vector3.UP).normalized(), flat, Vector3.UP).orthonormalized()
		staff.global_basis = Basis(staff.global_basis.orthonormalized().get_rotation_quaternion().slerp(lie.get_rotation_quaternion(), minf(1, dt * 5))).scaled(Vector3.ONE * 1.12 * size)
	elif hand_at and staff and form != "wolf":
		_wield(dt)
	_swish(dt * G.ts)


## where the weapon is: in the hand and pointing somewhere sensible, or on its hook
func _wield(dt: float) -> void:
	var kd: String = WIELD.KIND[held_n]
	var hp_ := hand_at.global_transform
	var up := Vector3.UP
	var fw := Vector3(sin(mdl.rotation.y), 0, cos(mdl.rotation.y))
	var B := mdl.global_basis.orthonormalized()
	var x := Vector3.ZERO      # the back of the edge
	var bare: bool = t <= bare_t or gated()
	if (cast_t > 0 and not bare) or melee_t > 0:
		armed_t = t
	if cast_t > 0 and cast_k in ["raise", "spread", "slam"]:
		up = (Vector3.UP + fw * (.1 if cast_k != "slam" else -.25 + 1.0 * (1.0 - cast_t / cast_n))).normalized()
	elif cast_t > 0:
		up = ((aim - hp_.origin).normalized() * 1.0 + Vector3.UP * (.45 if kd in ["staff", "scythe"] else .12)).normalized()
	elif melee_t > 0:
		var k := (1.0 - melee_t / .42) * 3.4
		up = Vector3.UP * cos(k) + fw * sin(k)
		x = Vector3.UP * sin(k) - fw * cos(k)
	elif wy != Vector3.ZERO:
		up = (B * wy).normalized()
		x = B * wx if wx != Vector3.ZERO else x
	if kd == "staff" and wx == Vector3.ZERO:      # the crook looks to the side
		x = up.cross(fw.slide(up).normalized())
	elif x == Vector3.ZERO:
		x = Vector3.UP
	var bb := WIELD.turned(up, x)
	var at := hp_.origin + hp_.basis.orthonormalized() * Vector3(-.02, -.05, .02) * size
	var ds := dt * G.ts
	if WIELD.STOW.has(kd):
		var W: Dictionary = WIELD.STOW[kd]
		var away: bool = bare or t - armed_t > 9.0
		var was := stow
		stow = move_toward(stow, 1.0 if away else 0.0, ds * (9.0 if bare or not away else 2.2))
		if away and was < .75 and stow >= .75 and not bare:
			Sfx.at("metal", mid(), -20, 1.9)
		elif not away and was > .9 and stow <= .9 and kd != "wand":
			Sfx.at("slash", mid(), -13, 1.7)
		var hook := _hook(W)
		if stow > 0:
			var u := smoothstep(.45, .9, stow)
			at = at.lerp(hook.origin, u)
			bb = Basis(bb.get_rotation_quaternion().slerp(hook.basis.get_rotation_quaternion(), smoothstep(.0, .75, stow)))
			if stow >= 1.0:
				staff.global_transform = Transform3D(hook.basis.scaled(Vector3.ONE * 1.12 * size), hook.origin)
		if sheath:
			sheath.global_transform = Transform3D(hook.basis.scaled(Vector3.ONE * 1.12 * size), hook.origin)
		if stow >= 1.0:
			return
	else:
		stow = 0.0
	var cur := staff.global_basis.orthonormalized()
	staff.global_basis = Basis(cur.get_rotation_quaternion().slerp(bb.get_rotation_quaternion(), minf(1, dt * (18 if idle_k != "twirl" else 40)))).scaled(Vector3.ONE * 1.12 * size)
	staff.global_position = at
	_other_hand(ds)


## what the swing leaves behind it in the air
func _swish(dt: float) -> void:
	if melee_t > 0 and melee_t < .39 and not dead and hand_at and is_visible_in_tree():
		if swish == null:
			swish = load("res://scripts/swoosh.gd").new()
			swish.own = self
			add_child(swish)
		var a := hand_at.global_position
		var b := a
		if staff and held_n != 8 and stow < .5 and t > bare_t:
			var y := staff.global_basis.y.normalized()
			a = staff.global_position + y * .06 * size
			b = staff.global_position + y * LOOK.REACH[held_n] * 1.12 * size
		else:      # a fist
			var el: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi.foreR).origin
			var y := (a - el).normalized()
			b = a + y * .16 * size
			a -= y * .10 * size
		swish.add(a, b)
	if swish and not swish.step(dt):
		swish.queue_free()
		swish = null


## the other hand really is on it, wherever the first one has taken it
func _other_hand(dt: float) -> void:
	var yes: bool = grip2 != 0.0 and stow < .05 and cast_t <= 0 and melee_t <= 0 and idle_k == "" and not dead and not sk.get_meta("drum", false)
	if yes:
		grip_off = grip2
	grip_k = move_toward(grip_k, 1.0 if yes else 0.0, dt * (6.0 if yes else 14.0))
	grip2 = 0.0
	if grip_k <= 0.0:
		return
	var ar: int = bi.armL
	var fo: int = bi.foreL
	var ha: int = bi.handL
	var chest: Transform3D = sk.get_bone_global_pose(sk.get_bone_parent(ar))
	var un := chest.affine_inverse() * sk.global_transform.affine_inverse()
	var want := un * (staff.global_position - staff.global_basis.y.normalized() * grip_off * 1.12 * size)
	var was := [sk.get_bone_pose_rotation(ar), sk.get_bone_pose_rotation(fo)]
	var to := want
	posed = true
	for i in 4:      # the palm, not the wrist, so: try, look, correct
		var o := {"rot": {}, "pos": {}}
		KATA._arm(o, "L", to, sk.get_bone_pose_rotation(bi.chest).inverse() * grip_e)
		sk.set_bone_pose_rotation(ar, o.rot.armL)
		sk.set_bone_pose_rotation(fo, o.rot.foreL)
		sk.set_bone_pose_position(ar, o.pos.armL)
		var palm: Vector3 = chest.affine_inverse() * sk.get_bone_global_pose(ha) * Vector3(.02, -.05, .02)
		to += (want - palm) * .9
	if grip_k < 1.0:
		sk.set_bone_pose_rotation(ar, was[0].slerp(sk.get_bone_pose_rotation(ar), smoothstep(0, 1, grip_k)))
		sk.set_bone_pose_rotation(fo, was[1].slerp(sk.get_bone_pose_rotation(fo), smoothstep(0, 1, grip_k)))


func _hook(W: Dictionary) -> Transform3D:
	var i: int = bi[W.bone]
	var G_: Transform3D = sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()
	var at: Vector3 = W.at
	if W.bone == "cape1":      # over the cape, and over whatever else is on that back
		var l: Dictionary = LOOK.full(my_look())
		at.z -= .072 if l.back != 0 else .035 if l.cape != 0 else 0.0
	var at_ := G_ * at
	return Transform3D(G_.basis.orthonormalized() * WIELD.edge(W), at_)


func _over(d: float) -> float:   # how high above the ground the camera keeps
	return lerpf(.35, lerpf(.55, 1.2, clampf(zoom_d / 3.0, 0.0, 1.0)), clampf((d - 2.0) / 4.0, 0.0, 1.0))


var wl_ := -99.0
var low_ := false
func _down_there(gp: Vector3, head: Vector3) -> bool:
	var l: float = G.terrain.pond(gp.x, gp.z, gp.y)
	low_ = l > -50.0 and head.y < l - (.05 if low_ else .25)
	return low_


func _camera(dt: float) -> void:
	var see = G.duel.watch()   # out of the fight: look over somebody else's shoulder
	var gp: Vector3 = global_position if see == null else see.global_position
	if G.main.photo:
		eye = cam.global_transform
		return
	zoom_t -= dt
	var zk := 1.0 - exp(-dt * (2.6 if zoom_t > 0 else 1.5))
	zoom_d = lerpf(zoom_d, zoom_goal if zoom_t > 0 else 0.0, zk)
	zoom_o = zoom_o.lerp(zoom_og if zoom_t > 0 else Vector2.ZERO, zk)
	var want := (5.2 if not has_state("fly") else 7.0) * lerpf(1.0, size, .8) + zoom_d
	cam_d = lerpf(cam_d, want, minf(1, dt * 4))
	var q := Basis.from_euler(Vector3(pitch, yaw, 0)) * tilt
	var room := clampf(cam_r / maxf(cam_d, 1.0), 0.0, 1.0)   # with a wall at your back it all stays close
	var piv := gp + Vector3(0, 1.55 * size + (zoom_d * .10 + zoom_o.y) * room, 0) + q.x * (.55 * size + zoom_o.x * room)
	# a giant walks through houses, and so does whoever looks over its shoulder. Only what is taller than both of them counts
	var over_ := Vector3(0, 16.0, 0) if see == null and steed != null and steed.k == "colossus" else Vector3.ZERO
	if zoom_o.length() > .1:   # not through a wall
		var me := gp + Vector3(0, 1.55 * size, 0)
		var hw := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(me + over_, piv + over_, 1))
		if hw:
			piv = me.lerp(hw.position - over_, .8)
	var back := q.z
	var d := cam_d
	var rq := PhysicsRayQueryParameters3D.create(piv + over_, piv + over_ + back * (d + .3), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(rq)
	if h:
		d = maxf(.7, piv.distance_to(h.position - over_) - .3)
	var slide := lerpf(.10, .42, clampf(zoom_d / 3.0, 0.0, 1.0))   # rather over the hill than into your hat
	var head := gp + Vector3(0, 1.3 * size, 0)
	var inside: bool = G.terrain.covered(head)
	if not inside and G.terrain.covered(piv + back * d):      # just out of a tunnel, and the camera is still in it
		inside = G.terrain.clear_way(piv, back, d) > d - .1
	if inside:   # a roof: stay out of the rock, and that is all
		var to := piv - head
		var L := to.length()
		piv = head + to / maxf(L, .001) * G.terrain.clear_way(head, to / maxf(L, .001), L, minf(.45, G.terrain.open(head) * .8))
		if in_t <= 0.0:
			cam_r = minf(cam_r, d)
		in_t = .25
		var free: float = G.terrain.clear_way(piv, back, d, minf(.40, G.terrain.open(piv) * .8))
		in_r = free if free < in_r else lerpf(in_r, free, 1.0 - exp(-dt * 5.0))      # a rough wall does not make it twitch
		d = in_r
	else:
		in_t -= dt
		in_r = d
	var chest := gp + Vector3(0, 1.0 * size, 0)
	var lift := 0.0
	var tall := lerpf(.25, .95, clampf(zoom_d / 3.0, 0.0, 1.0))   # the grass counts
	for i in (0 if inside else 14):
		var p2 := piv + back * d
		var need = G.terrain.h(p2.x, p2.z) + _over(d)
		for k in range(1, int(d / 1.2)):   # high enough to see all of you
			var s := k * 1.2 / d
			var m := chest.lerp(p2, s)
			if s > .2:
				need = maxf(need, (G.terrain.h(m.x, m.z) + tall - chest.y * (1.0 - s)) / s)
		lift = maxf(0.0, need - p2.y)
		if lift <= d * slide + .001:
			break
		lift = d * slide
		d *= .88
	cam_up = lerpf(cam_up, lift, 1.0 - exp(-dt * 9.0))
	cam_r = d if d < cam_r else lerpf(cam_r, d, 1.0 - exp(-dt * 7.0))
	var p := piv + back * cam_r
	var over := Vector3(0, cam_up * clampf(cam_r / maxf(d, .1), 0.0, 1.0), 0)
	if inside or G.terrain.covered(p):      # down here the sea and the hilltop are none of its business
		if over.y > .01:
			p += Vector3.UP * G.terrain.clear_way(p, Vector3.UP, over.y, .3)
		var wl: float = G.terrain.pond(p.x, p.z, p.y)
		if _down_there(gp, head):
			if wl > -50.0 and p.y > wl - .4:
				p.y -= G.terrain.clear_way(p, Vector3.DOWN, p.y - wl + .4, .25)
		elif p.y < wl + .25:
			p.y += G.terrain.clear_way(p, Vector3.UP, wl + .25 - p.y, .25)
	else:
		p += over
		var bed: float = G.terrain.h(p.x, p.z)
		var wl: float = G.terrain.pond(p.x, p.z)      # as high as the water stands right there, and not as the sea does
		wl_ = wl if absf(wl - wl_) > .6 else lerpf(wl_, wl, 1.0 - exp(-dt * 10.0))
		if wl > -50.0:      # the eye is where your head is: above, or below. Never half and half
			p.y = minf(p.y, wl_ - .4) if _down_there(gp, head) else maxf(p.y, wl_ + .3)
		p.y = maxf(p.y, bed + .33)
	var sh: float = G.fx.trauma * G.fx.trauma
	var tt := Time.get_ticks_msec() * .001
	cam.global_position = p + q * Vector3(sin(tt * 47) * sh * .35, sin(tt * 53 + 1) * sh * .35, 0)
	cam.global_basis = q * Basis.from_euler(Vector3(sin(tt * 41) * sh * .035, sin(tt * 37) * sh * .035, sin(tt * 43) * sh * .05))
	if G.main.clash.cam_k > 0:
		var ck: float = smoothstep(0.0, 1.0, G.main.clash.cam_k)
		var lt: Transform3D = G.main.clash.lens()
		var qa := cam.global_basis.get_rotation_quaternion()
		cam.global_transform = Transform3D(Basis(qa.slerp(lt.basis.get_rotation_quaternion(), ck)), cam.global_position.lerp(lt.origin, ck))
	var sp := vel.length()
	cam.fov = lerpf(cam.fov, 68 + clampf(sp - 7, 0, 26) * .85, minf(1, dt * 5))
	eye = cam.global_transform
	G.fx.post.set_shader_parameter("speed", clampf((sp - 13) / 16.0, 0, 1))
	RenderingServer.global_shader_parameter_set("player_pos", global_position)
	G.main.foot = global_position


## head first, wherever that is: level, climbing, diving; feet first when you only let yourself down; and leaning into every turn
func _soar(k: float) -> void:
	k = minf(k, .16)
	var f := Vector3(sin(mdl.rotation.y), 0, cos(mdl.rotation.y))
	var v := vel.length()
	var ahead := vel.dot(f)
	var side := vel.dot(Vector3(f.z, 0, -f.x))
	var quick_ := smoothstep(4.0, 15.0, v)
	var up := clampf(vel.y / maxf(v, .1), -1, 1) * smoothstep(1.5, 7.0, v)
	var on := clampf(ahead / maxf(v, .1), 0, 1)
	var level := quick_ * smoothstep(.10, .45, on)          # going somewhere
	var rise := maxf(0.0, up) * (1.0 - smoothstep(.25, .75, on))      # straight up
	var sink := maxf(0.0, -up) * (1.0 - smoothstep(.15, .50, on))      # straight down, standing
	soar = maxf(level, rise)
	var to := clampf(atan2(maxf(ahead, .001), vel.y), .10, 2.55)       # 0: up, half pi: level, more than that: down
	var tilt := lerpf(.10, to, level) - .30 * clampf(-ahead / 12.0, 0, 1) - .08 * rise
	soar_x = lerpf(soar_x, tilt, k)
	var bank := spring.z
	var w := sin(t * 3.0)
	b("hips", tilt, 0, clampf(side * .02, -.30, .30) * (1.0 - level), k)
	b("chest", .10 - .16 * maxf(0.0, up) * level + .10 * sink, -bank * .30 * level, bank * .22, k)
	b("head", -clampf(tilt, 0, 1.35) * .80 - .30 * rise + .38 * sink, -bank * .35, 0, k)
	# legs: together and straight when it is fast, one knee up when it isn't, both tucked on the way down; and they come after the rest in a turn
	var str_ := maxf(level, rise)
	b("legL", lerpf(-.35 + w * .06, .10 + w * .03, str_) - .55 * sink, 0, lerpf(.07, .03, str_) - bank * .28, k); b("legR", lerpf(.12 + w * .05, .02 - w * .03, str_) - .30 * sink, 0, lerpf(-.07, -.03, str_) - bank * .28, k)
	b("shinL", lerpf(.80, .16, str_) + .45 * sink, 0, 0, k); b("shinR", lerpf(.45, .34, str_) + .50 * sink, 0, 0, k)
	b("footL", .45 * str_, 0, 0, k); b("footR", .45 * str_, 0, 0, k)
	# arms: swept back along the body, wide for braking and for sinking, the inside one out in a turn
	arm_x = lerpf(.10, .06, str_) - .25 * sink
	arm_z = lerpf(.42, .16, str_) + 1.0 * sink
	b("armL", arm_x, 0, arm_z + clampf(-bank, 0, 1) * .8, k); b("foreL", -.22 - .30 * sink, 0, 0, k)


## momentum: lean into speed and turns, squash on landing, stretch on the way up
func _spring(dt: float, sp: float, fly: bool, swim: bool) -> void:
	dt = minf(dt, .04)
	var acc := (vel - pv) / maxf(dt, .001)
	acc.y = 0
	var fc := Vector3(sin(mdl.rotation.y), 0, cos(mdl.rotation.y))
	var turn := wrapf(mdl.rotation.y - pry, -PI, PI) / maxf(dt, .001)
	pry = mdl.rotation.y
	if air and pair and vel.y - pv.y > 5.0 and not fly and has_state("dash") == false and not wire.get("mode", "") == "air":   # the second jump is a somersault
		flip_t = .5
		flip_s = -1.0 if vel.dot(fc) < -1.0 else 1.0
	if air and not pair and vel.y > 4:
		spring.y += 3.4
	if pair and not air and pv.y < -4:
		spring.y -= minf(8.0, -pv.y * .55)
		if kin.race() == 8:
			G.fx.puffs(global_position + Vector3(0, .1, 0), .35, "slime", 4, .4, kin.LOOK_skin().lightened(.15), .8, -1.0)
	pair = air
	pv = vel
	flip_t = maxf(0.0, flip_t - dt)
	var goal := Vector2.ZERO
	if fly and not steed.on():      # into the turn, like anything with wings
		var side_ := vel.dot(Vector3(fc.z, 0, -fc.x))
		goal = Vector2(clampf(-turn * .24 * minf(1.0, sp / 16.0) - side_ * .012, -.95, .95), 0)
	elif not fly and not swim:
		goal = Vector2(clampf(-turn * .035 * minf(1, sp * .2), -.30, .30), clampf(fc.dot(acc) * .009, -.24, .26))
	if kin.race() == 8 and form == "":
		_jelly(dt, sp, goal, acc, fly, swim)
		still = still + dt if sp < .3 and not air and cast_t < -1 and not fly and not swim and melee_t <= 0 else 0.0
		return
	jelly = false
	lean_v += ((goal - Vector2(spring.z, spring.w)) * 120.0 - lean_v * 14.0) * dt
	spring.z += lean_v.x * dt
	spring.w += lean_v.y * dt
	spring.y += (-spring.x * 230.0 - spring.y * 15.0) * dt
	spring.x = clampf(spring.x + spring.y * dt, -.26, .26)
	still = still + dt if sp < .3 and not air and cast_t < -1 and not fly and not swim and melee_t <= 0 else 0.0


## a person made of slime. One soft body: it is squashed and stretched and left behind as a whole, so it always hangs together
func _jelly(dt: float, sp: float, goal: Vector2, acc: Vector3, fly: bool, swim: bool) -> void:
	if not jelly:
		jelly = true
		jel = Vector2.ZERO
		jel_v = Vector2.ZERO
	var foot: bool = not air and not fly and not swim and not steed.on()
	var go := clampf(sp / 6.0, 0.0, 1.0) * float(foot)
	var beat := cos(step_ph * 2.0)      # twice for every pair of steps, together with the legs
	jel_h = lerpf(jel_h, go * .035 * (1.0 + beat), 1.0 - exp(-dt * 16.0))
	if cast_t > jel_c + .1 or melee_t > 0 and jel_c <= 0:      # waving a hand sets it off a little
		spring.y += .9
	jel_c = maxf(cast_t, melee_t)
	var rest := go * .045 * beat + (1.0 - go) * .010 * sin(t * 2.4)
	var pull := Vector2(acc.x, acc.z).limit_length(45.0) * -.55
	var n := ceili(dt / .008)      # small steps, so that it is as soft at thirty frames as at a hundred
	var h := dt / n
	for i in n:
		lean_v += ((goal - Vector2(spring.z, spring.w)) * 120.0 - lean_v * 14.0) * h
		spring.z += lean_v.x * h
		spring.w += lean_v.y * h
		spring.y += ((rest - spring.x) * 250.0 - spring.y * 7.5) * h
		spring.x += spring.y * h
		jel_v += (pull - jel * 190.0 - jel_v * 7.0) * h
		jel += jel_v * h
	spring.y = clampf(spring.y, -4.0, 4.0)
	spring.x = clampf(spring.x, -.24, .24)
	jel = jel.limit_length(.24)


func _weight(hips: Vector3) -> void:
	var on_: Vector3 = wn if not steed.on() else Vector3.UP      # (she leans, you sit on her)
	wtilt = wtilt.lerp(on_, .22).normalized() if wtilt.dot(on_) > -.95 else on_
	if wtilt.y < .9995:      # feet on the wall, head away from it
		var l := Basis(Vector3.UP, -mdl.rotation.y) * wtilt
		sk.transform = Transform3D(Basis(Quaternion(Vector3.UP, l)), -l * (.32 * (1.0 - maxf(wtilt.y, 0.0)) if wall_on else 0.0)) * sk0
	elif not sk.transform.is_equal_approx(sk0):
		sk.transform = sk0
	sk.scale = Vector3(1 - spring.x * .5, 1 + spring.x, 1 - spring.x * .5)
	if jelly:
		var l := Basis(Vector3.UP, -mdl.rotation.y) * Vector3(jel.x, 0, jel.y)
		sk.transform = Transform3D(Basis(Vector3.RIGHT, Vector3(l.x, 1, l.z), Vector3.BACK), Vector3(0, jel_h, 0)) * sk.transform
	if kin.melt > 0:      # soft first. What becomes of it then is up to shaders/melt.gdshaderinc
		var c := smoothstep(0.0, .5, kin.melt)
		b("armL", .15, 0, .22, c); b("armR", .15, 0, -.22, c); b("foreL", -.1, 0, 0, c); b("foreR", -.1, 0, 0, c); b("chest", .16, 0, 0, c); b("head", .22, 0, .16, c)
	var q: Quaternion = sk.get_bone_pose_rotation(bi.hips)
	hip_q = q
	var add_ := Quaternion.from_euler(Vector3(spring.w, 0, spring.z))
	if whirl_t > 0:
		add_ = Quaternion(Vector3.UP, TAU * smoothstep(0.0, 1.0, 1.0 - whirl_t / .4)) * add_
	if flip_t > 0:
		var u := 1.0 - flip_t / .5
		add_ = Quaternion(Vector3.RIGHT, TAU * flip_s * smoothstep(0.0, 1.0, u)) * add_
		var c := sin(u * PI)
		b("legL", -1.7 * c, 0, 0, .6); b("legR", -1.6 * c, 0, 0, .6); b("shinL", 1.9 * c, 0, 0, .6); b("shinR", 1.9 * c, 0, 0, .6); b("chest", .6 * c, 0, 0, .6); b("head", .4 * c, 0, 0, .6)
	sk.set_bone_pose_rotation(bi.hips, add_ * q)
	sk.set_bone_pose_position(bi.hips, hips)


## a: 0 when the spell leaves, 1 when the arms come down
func _gesture_pose(a: float, q: float, k: float, go: float) -> void:
	if KATA.K.has(cast_k):
		_kata(a, q, go)
		return
	var over := 1.0 + .32 * exp(-a * 9.0) * cos(a * 22.0)   # snaps past, settles back
	var out := 1.0 - smoothstep(.62, 1.0, a)
	var pt := clampf(asin(clampf((aim - mid()).normalized().y, -1, 1)), -1, 1)
	var plant := out * (1.0 - minf(1.0, go * 2.0)) * (0.0 if air else 1.0)
	match cast_k:
		"slam":
			var h := smoothstep(.0, .26, a)
			b("armR", lerpf(-2.8, -.75, h), 0, -.2, q); b("foreR", lerpf(-.7, -.1, h), 0, 0, q); b("armL", lerpf(-2.4, .35, h), 0, .5, q); b("foreL", -.4, 0, 0, k)
			b("chest", lerpf(-.35, .55, h) * out, 0, 0, q); b("hips", lerpf(-.1, .35, h) * out, 0, 0, q); b("head", -.35 * h * out, 0, 0, k)
			plant *= 1.5 * h
		"raise":
			b("armR", -2.75 * over, 0, -.25, q); b("foreR", -.12, 0, 0, q); b("armL", -2.55 * over, 0, .42, q); b("foreL", -.2, 0, 0, q)
			b("chest", -.30 * out * over, 0, 0, q); b("head", -.35 * out, 0, 0, k); b("hips", -.06 * out, 0, 0, k)
		"spread":
			b("armR", -.75, 0, -1.25 * over, q); b("foreR", -.25, 0, 0, q); b("armL", -.75, 0, 1.25 * over, q); b("foreL", -.25, 0, 0, q); b("chest", -.32 * out * over, 0, 0, q); b("head", -.25 * out, 0, 0, k)
		"push":
			b("armR", (-1.5 - pt * .8) * over, -.18, .06, q); b("foreR", -.10, 0, 0, q); b("armL", (-1.5 - pt * .8) * over, .18, -.06, q); b("foreL", -.10, 0, 0, q)
			b("chest", .22 * out * over, 0, 0, q); b("hips", .10 * out, 0, 0, k); b("head", -.15 * out, 0, 0, k)
			plant *= 1.3
		"sweep":
			var h := smoothstep(.0, .34, a)
			b("armR", -1.45 - pt * .6, lerpf(-1.1, .9, h), -.25, q); b("foreR", -.12, 0, 0, q); b("armL", .2, 0, lerpf(1.1, .5, h), q)
			b("chest", .10, lerpf(.95, -.85, h) * out, 0, q); b("hips", 0, lerpf(.35, -.35, h) * out, 0, q); b("head", 0, lerpf(-.7, .6, h) * out, 0, q)
		"throw":
			var h := smoothstep(.0, .30, a)
			b("armR", lerpf(-3.1, -.65, h), 0, -.2, q); b("foreR", lerpf(-1.3, -.05, h), 0, 0, q); b("armL", lerpf(-1.4, .6, h), 0, .4, q)
			b("chest", lerpf(-.35, .42, h) * out, lerpf(.5, -.45, h) * out, 0, q); b("hips", lerpf(-.1, .18, h) * out, lerpf(.2, -.2, h) * out, 0, q)
		"blast":    # both palms at the horizon, back leg dug in, everything behind it
			b("armR", (-1.52 - pt * .8) * over, -.30, .02, q); b("foreR", -.08, 0, 0, q); b("armL", (-1.52 - pt * .8) * over, .10, -.10, q); b("foreL", -.12, 0, 0, q)
			b("chest", .30, .30, 0, q); b("hips", .16, .38, 0, q); b("head", -.30 + pt * .4, -.45, 0, q)
			plant = 2.0
		"cup":      # both hands drawn back to the hip, holding something bright
			b("armR", .35, 0, -.35, q); b("foreR", -1.15, -.3, 0, q); b("armL", -.55, -.95, .1, q); b("foreL", -1.05, 0, 0, q); b("chest", .18, -.75, 0, q); b("hips", .10, -.25, 0, q); b("head", .04, .80, 0, q)
			plant = .9
		"low":      # one hand dragging along the ground, all lean
			b("armR", .55, 0, -.45, q); b("foreR", -.15, 0, 0, q); b("armL", -.9, .35, .2, q); b("foreL", -1.3, 0, 0, q); b("chest", .55, -.25, 0, q); b("hips", .35, 0, 0, q); b("head", -.60, .15, 0, q)
			plant = 1.1
		"wind":     # shoulder back, fist loaded
			b("armR", .75, -.5, -.35, q); b("foreR", -1.9, 0, 0, q); b("armL", -1.35, .2, .1, q); b("foreL", -.25, 0, 0, q); b("chest", .10, -.95, 0, q); b("hips", .05, -.45, 0, q); b("head", 0, .95, 0, q)
			plant = 1.2
		"read":   # an open book in the left hand, the other one turned down at whoever is being read
			b("armL", -1.10, .20, .22, q); b("foreL", -.95, 0, 0, q); b("armR", -.85, 0, -.85, q); b("foreR", -.55, 0, 0, q)
			b("chest", .06, .18, 0, q); b("head", .10, .12 + .06 * sin(t * 2.0), 0, q)
			plant = .5
		"barge":  # left shoulder first, chin behind it, the arm folded across
			b("armL", -1.05, .55, .35, q); b("foreL", -1.75, .2, 0, q); b("armR", .75, 0, -.35, q); b("foreR", -1.0, 0, 0, q)
			b("chest", .42, -.80, .10, q); b("hips", .34, -.25, 0, q); b("head", -.45, .85, 0, q)
			plant = 0.0
		"draw":   # the left fist drawn back as far as it goes
			b("armL", .95, .45, .40, q); b("foreL", -1.95, 0, 0, q); b("armR", -1.15, -.1, -.15, q); b("foreR", -.45, 0, 0, q)
			b("chest", .16, .85, 0, q); b("hips", .10, .40, 0, q); b("head", -.05, -.90, 0, q)
			plant = 1.2
		"upper":  # from the knees to the sky, the left one, and all of you behind it
			b("armL", -2.95, .10, .05, q); b("foreL", -.30, 0, 0, q); b("armR", .70, 0, -.50, q); b("foreR", -1.3, 0, 0, q)
			b("chest", -.26, -.55, .10, q); b("hips", -.10, -.25, 0, q); b("head", -.45, .40, 0, q)
			b("legL", -.95, 0, .10, q); b("legR", .30, 0, -.08, q); b("shinL", 1.3, 0, 0, q); b("shinR", .45, 0, 0, q)
			plant = 0.0
		"hammer": # one fist ahead of you, the other behind, knees up
			b("armR", -2.35, 0, -.10, q); b("foreR", -.10, 0, 0, q); b("armL", .70, 0, .55, q); b("foreL", -.9, 0, 0, q)
			b("chest", .55, .35, 0, q); b("hips", .45, .1, 0, q); b("head", -.75, -.2, 0, q)
			b("legL", -1.15, 0, .12, q); b("legR", .35, 0, -.10, q); b("shinL", 1.5, 0, 0, q); b("shinR", 1.0, 0, 0, q)
			plant = 0.0
		"blow":   # thumb between the teeth, and a very deep breath
			b("armR", -1.05, .55, -.10, q); b("foreR", -2.25, .25, 0, q); b("armL", .30, 0, .55, q); b("foreL", -.75, 0, 0, q)
			b("chest", -.22 - .10 * sin(t * 15.0), -.10, 0, q); b("head", .16 + .10 * sin(t * 15.0), .10, 0, q)
			plant = 1.0
		"sign":   # one hand raised before the face
			b("armR", -1.15, .25, -.15, q); b("foreR", -1.35 * over, 0, 0, q); b("armL", -1.0, -.35, .1, q); b("foreL", -1.45 * over, 0, 0, q); b("chest", .06, .12 * out, 0, q); b("head", .14 * out, 0, 0, q)
		_:
			b("armR", (-1.55 - pt * .8) * over, 0, -.12, q); b("foreR", -.10 - .5 * exp(-a * 12.0), 0, 0, q)
			b("chest", -.06 * out, .42 * out * over, 0, q); b("hips", .02, .18 * out, 0, k); b("armL", .45, 0, .75, q); b("foreL", -.5, 0, 0, k); b("head", 0, -.35 * out, 0, k)
	if go > .3 or air:
		plant *= .0 if air else .2
	if plant > .02:
		b("legL", -.42 * plant, 0, .10, q); b("legR", .46 * plant, 0, -.10, q); b("shinL", .38 * plant, 0, 0, q); b("shinR", .30 * plant, 0, 0, q)


## one of the famous ones (see kata.gd)
func _kata(a: float, q: float, go: float) -> void:
	var P: Dictionary = KATA.K[cast_k]
	var pt := clampf(asin(clampf((aim - mid()).normalized().y, -1, 1)), -1.1, 1.1)
	var u := pose_u
	if P.has("by"):
		u = smoothstep(.03, .03 + float(P.by), a)
	var o: Dictionary = KATA.rig(cast_k, u, pt, t)
	for n in o.rot:
		sk.set_bone_pose_rotation(bi[n], sk.get_bone_pose_rotation(bi[n]).slerp(o.rot[n], q))
	for n in o.pos:
		sk.set_bone_pose_position(bi[n], sk.get_bone_pose_position(bi[n]).lerp(o.pos[n], q))
	posed = true
	var l: Array = o.legs
	if air:
		l = o.fly
	elif go > .3 and not P.has("kick"):
		l = []
	if l.size() == 4 and not steed.on():
		for i in 4:
			b(["legL", "shinL", "legR", "shinR"][i], l[i].x, l[i].y, l[i].z, q)
	pose_low = lerpf(pose_low, 0.0 if l.is_empty() or air else o.low, q)
	if P.has("bare"):
		bare_t = maxf(bare_t, t + .12)


## hands to a place, whatever the back is doing meanwhile
func _reach_to(h: Dictionary, q: float) -> void:
	var un := (sk.get_bone_pose_rotation(bi.hips) * sk.get_bone_pose_rotation(bi.chest)).inverse()
	var o := {"rot": {}, "pos": {}}
	for s in ["R", "L"]:
		if h.has(s):
			KATA._arm(o, s, un * (h[s] as Vector3), un * (h[s + "e"] as Vector3))
	for n in o.rot:
		sk.set_bone_pose_rotation(bi[n], sk.get_bone_pose_rotation(bi[n]).slerp(o.rot[n], q))


## both sticks, and the rest of you keeps time
func _drum_pose(dt: float, k: float, go: float) -> void:
	var nod: float = beat.get("nod", 0.0)
	var q := minf(1.0, dt * 30.0)
	if beat.get("big", false):
		b("chest", .02 + nod, 0, 0, q)
		b("head", -.12 - nod * .5, 0, 0, q)
		if go < .35 and not air:
			var l: Array = KATA.WIDE
			for i in 4:
				b(["legL", "shinL", "legR", "shinR"][i], l[i].x - (.06 if i % 2 == 0 else -.14), l[i].y, l[i].z * 1.2, k)
			pose_low = lerpf(pose_low, .035, k)
	else:
		b("chest", .06 + nod * .6, 0, 0, q)
		b("head", .10 + nod, 0, sin(t * 3.0) * .03, q)
	posed = true
	_reach_to(beat, minf(1.0, dt * 48.0))


## which way cloth hangs that is fixed to this bone: down, and away with the wind of your own speed. Seen from the body as it lies in the air now,
## so on somebody lying on the wind it streams along the back. Never through the body, never over the head
func _hang(bone: String) -> Vector2:
	var d := Vector3(0, -9.8, 0) - vel * vel.length() * .065
	d = ((sk.global_basis * sk.get_bone_global_pose(bi[bone]).basis).orthonormalized().inverse() * d).normalized()
	var a := atan2(-d.z, -d.y)
	if a < -1.9:      # straight up from below: it billows behind you
		a += TAU
	return Vector2(clampf(a, -.06, 1.15), clampf(-d.x * .6, -.4, .4))


## how far a cape has to stand off for both legs to stay in front of it
func _heels() -> float:
	var to := (sk.get_bone_global_pose(bi.chest) * sk.get_bone_rest(bi.cape1)).affine_inverse()
	var a := 0.0
	for z in [["shinL", 0.0, .065], ["shinR", 0.0, .065], ["shinL", -.11, .07], ["shinR", -.11, .07], ["footL", 0.0, .09], ["footR", 0.0, .09]]:
		var p: Vector3 = to * (sk.get_bone_global_pose(bi[z[0]]) * Vector3(0, z[1], 0))
		var far := Vector2(p.y, p.z).length()
		if p.y < -.05 or p.z < 0:
			a = maxf(a, atan2(-p.z, -p.y) + z[2] / maxf(far, .12))
	return clampf(a, 0.0, 1.3)


## a burst of gas, for as long as it takes: over forwards, over backwards, or round to one side. Out of it into the way you fly from there
func _burst_pose(u: float, a: float, q: float) -> Dictionary:
	var turn := TAU * (1.0 - pow(1.0 - u, 2.2))
	var tuck := sin(minf(1.0, u * 1.25) * PI)
	var side := absf(a) > .8 and absf(a) < 2.35
	var ax := Vector3(0, 0, -signf(a)) if side else Vector3(1, 0, 0) if absf(a) <= .8 else Vector3(-1, 0, 0)
	var lie_ := Vector3(.35, 0, 0) if side else Vector3(.9, 0, 0) if absf(a) <= .8 else Vector3(-.35, 0, 0)
	sk.set_bone_pose_rotation(bi.hips, (Quaternion(ax, turn) * Quaternion.from_euler(lie_ * smoothstep(.3, 1.0, u))).normalized())
	if side:      # long, not a ball: one knee up, the other leg follows
		var s := signf(a)      # (left is plus)
		b("chest", .12, s * .45 * tuck, 0, q); b("head", -.15, s * .5 * tuck, 0, q)
		b("legL", (-1.25 if s > 0 else -.15) * tuck, 0, .10, q); b("legR", (-1.25 if s < 0 else -.15) * tuck, 0, -.10, q)
		b("shinL", (1.7 if s > 0 else .55) * tuck + .2, 0, 0, q); b("shinR", (1.7 if s < 0 else .55) * tuck + .2, 0, 0, q)
		return {"R": Vector3(-.20 - .16 * float(s < 0), .10, .10 - .22 * float(s > 0)), "L": Vector3(.20 + .16 * float(s > 0), .10, .10 - .22 * float(s < 0))}
	if absf(a) <= .8:      # a tight ball, and out of it like an arrow
		b("chest", .55 * tuck, 0, 0, q); b("head", .35 * tuck - .5 * (1.0 - tuck), 0, 0, q)
		b("legL", -1.7 * tuck, 0, .05, q); b("legR", -1.6 * tuck, 0, -.05, q); b("shinL", 1.9 * tuck + .15, 0, 0, q); b("shinR", 1.9 * tuck + .3, 0, 0, q)
		return {"R": Vector3(-.24, -.02, .16).lerp(Vector3(-.34, -.10, -.14), 1.0 - tuck), "L": Vector3(.24, -.02, .16).lerp(Vector3(.34, -.10, -.14), 1.0 - tuck)}
	b("chest", -.30 * tuck, 0, 0, q); b("head", -.25 * tuck + .15, 0, 0, q)      # backwards: arched, arms wide, feet first to stop on
	b("legL", -.9 * tuck - .35, 0, .16, q); b("legR", -.55 * tuck - .25, 0, -.16, q); b("shinL", .9 * tuck + .2, 0, 0, q); b("shinR", 1.2 * tuck + .3, 0, 0, q)
	return {"R": Vector3(-.40, .12, .02), "L": Vector3(.40, .12, .02)}


## two blades, and a wire that has other plans for your hips
func _gear_pose(dt: float, k: float, go: float, sn: float) -> void:
	var q := minf(1.0, dt * 16.0)
	var u: float = wire.get("cut", -1.0)
	var way: float = wire.get("way", 1.0)
	var flat := Vector2(vel.x, vel.z).length()
	var h := {"Re": Vector3(-1, -.3, -.5), "Le": Vector3(1, -.3, -.5)}
	posed = true
	match wire.mode:
		"air":
			var tilt := clampf(flat / 34.0, 0.0, 1.0) * 1.05 - clampf(vel.y / 26.0, -.45, .9) * .75
			var lean: float = wire.lean
			b("hips", tilt, 0, -lean * .55, q * .6); b("chest", .10 - tilt * .12, lean * .25, 0, q); b("head", -tilt * .72, 0, lean * .35, q)
			b("legL", .22 + sin(t * 3.1) * .05, 0, .10, q); b("legR", -.42 - clampf(tilt, 0.0, 1.0) * .2, 0, -.08, q)
			b("shinL", .62, 0, 0, q); b("shinR", 1.05, 0, 0, q); b("footL", .5, 0, 0, q); b("footR", .4, 0, 0, q)
			h["R"] = Vector3(-.37, -.03 - .04 * lean, -.10)
			h["L"] = Vector3(.37, -.03 + .04 * lean, -.10)
			var one: float = wire.get("one", 0.0)      # on one wire: that side leads, the other trails
			if one != 0.0:
				b("chest", .10 - tilt * .12, one * .38 + lean * .15, 0, q)
				b("legL", -.55 if one > 0 else .30, 0, .10, q); b("legR", -.55 if one < 0 else .30, 0, -.08, q)
				b("shinL", 1.15 if one > 0 else .45, 0, 0, q); b("shinR", 1.15 if one < 0 else .45, 0, 0, q)
				h["L" if one > 0 else "R"] = Vector3(.30 * one, -.02, .14)
				h["R" if one > 0 else "L"] = Vector3(-.40 * one, .02, -.16)
			var bu: float = (t - float(wire.get("burst", -9.0))) / BURST
			if bu < 1.0:
				h.merge(_burst_pose(bu, wire.get("ba", 0.0), 1.0 - exp(-dt * 26.0)), true)
			pose_low = lerpf(pose_low, 0.0, q)
		"slide":
			q = lerpf(q, 1.0, smoothstep(0.0, .16, t - float(wire.get("since", t))))      # all the way into it, not half
			var st_: float = wire.get("steer", 0.0)      # leaning into the bend
			b("hips", -.20, .35 * way, st_ * .30, q); b("chest", .42, -.2 * way, st_ * .18, q); b("head", -.15, -.1 * way, -st_ * .25, q)
			b("legL", -1.25, 0, .22, q); b("shinL", .75, 0, 0, q); b("legR", -.35, 0, -.25, q); b("shinR", 1.75, 0, 0, q); b("footL", .35, 0, 0, q)
			h["R"] = Vector3(-.36, -.10, .06)
			h["L"] = Vector3(.40, .10, -.10)
			pose_low = lerpf(pose_low, .30, q)
		_:
			var e := minf(go, 1.0)
			h["R"] = Vector3(-.27 - .04 * e, -.16 + .02 * e, .06 - .16 * e + sn * .04 * go)
			h["L"] = Vector3(.27 + .04 * e, -.16 + .02 * e, .06 - .16 * e - sn * .04 * go)
			if e > .2:
				b("chest", .26 * e, -sn * .12 * go, 0, k)
			pose_low = lerpf(pose_low, 0.0, k)
	if u >= 0.0:
		q = minf(1.0, dt * 60.0)
		if wire.spin:      # all of you
			var turn := Vector3(.55, u * u * (3.0 - 2.0 * u) * TAU * 2.0 * way, 0)
			b("hips", turn.x, turn.y, 0, 1.0)
			b("chest", .05, 0, 0, q)
			var round_ := Basis.from_euler(turn)      # arms and blades go round with you
			h["R"] = round_ * Vector3(-.44, .06, .02)
			h["L"] = round_ * Vector3(.44, .06, .02)
			h["Re"] = round_ * h["Re"]
			h["Le"] = round_ * h["Le"]
			q = 1.0
		else:      # both of them, from one side to the other
			var a := lerpf(2.1, -1.9, smoothstep(.12, .78, u)) * way
			b("chest", .16, a * .42, 0, q)
			a *= .62
			h["R"] = Vector3(sin(a - .28) * .40, .05 + .10 * cos(a), .05 + cos(a - .28) * .34)
			h["L"] = Vector3(sin(a + .28) * .40, .02 - .04 * cos(a), .05 + cos(a + .28) * .34)
			h["Re"] = Vector3(-.8, -.6, -.2)
			h["Le"] = Vector3(.8, -.6, -.2)
	elif wire.get("wind", false):      # wound up, and held there
		q = minf(1.0, dt * 18.0)
		var a := (2.2 + sin(t * 9.0) * .02) * way
		b("chest", .20, a * .46, 0, q); b("head", -.10, -a * .36, 0, q)
		a *= .66
		h["R"] = Vector3(sin(a - .28) * .40, .06 + .10 * cos(a), .05 + cos(a - .28) * .34)
		h["L"] = Vector3(sin(a + .28) * .40, .02 - .04 * cos(a), .05 + cos(a + .28) * .34)
		h["Re"] = Vector3(-.8, -.6, -.2)
		h["Le"] = Vector3(.8, -.6, -.2)
	_reach_to(h, q)


## the arm with the weapon in it, or without
func _carry(k: float, dt: float, go: float, sn: float, cs: float, fly: bool, swim: bool) -> void:
	var paw := form == "wolf"      # nothing in it, and nothing to hold on to
	var kd: String = WIELD.KIND[held_n] if not paw else "fists"
	wy = Vector3.ZERO
	wx = Vector3.ZERO
	grip2 = 0.0
	var wary: bool = calm_t < WIELD.WAIT.get(kd, 9.0) and age_ > 5.0 or gated()
	var free: bool = stow > .5 or kd == "fists" or gated()
	if not paw and kd in ["fists"] and wary and not fly and not swim and not air or gated() and not fly and go < .9:
		_reach_to(WIELD.HOLD.fists, k)
	elif free:      # it swings like the other one
		if fly:
			b("armR", arm_x, 0, -arm_z - clampf(spring.z, 0, 1) * .8, minf(k, .16)); b("foreR", -.22, 0, 0, k)
		elif swim:
			b("armR", -1.5 - cs, 0, -.6, k); b("foreR", -.3, 0, 0, k)
		elif air:
			b("armR", -.3, 0, -1.3 + clampf(vel.y / 9.0, -1, 1) * .4, k); b("foreR", -.5, 0, 0, k)
		else:
			var at_ease := 1.0 - minf(go, 1)
			b("armR", sn * .75 * go - .04 * at_ease, 0, hang * lerpf(.55, 1.0, at_ease) - sin(t * 2.0) * .02 * at_ease, k); b("foreR", -.35 * go - .55 * clampf((go * 6.0 - 6.0) / 3.0, 0, 1) - .20 * at_ease, 0, .10 * at_ease, k)
	else:
		var n := kd
		if not wary and WIELD.HOLD.has(kd + "_low") and not fly:
			n = kd + "_low"
		elif (go > .55 or fly or air) and WIELD.HOLD.has(kd + "_run"):
			n = kd + "_run"
		var h: Dictionary = WIELD.HOLD[n].duplicate()
		if steed.on() or glide > 0:
			h.erase("L")
		if go > .05:
			h.R += Vector3(0, absf(cs) * .012 * go, sn * .025 * go)
		elif h.has("stand") and still > .05 and not steed.on() and not fly and not swim and not air:      # and the rest of you agrees with it
			var S_: Dictionary = h.stand
			var br := sin(t * 2.0) * .015
			b("hips", S_.hips.x, S_.hips.y, S_.hips.z, k); b("chest", S_.chest.x + br, S_.chest.y, S_.chest.z, k); b("head", S_.head.x - br, S_.head.y, S_.head.z, k)
			for i in 4:
				b(["legL", "shinL", "legR", "shinR"][i], S_.legs[i].x, S_.legs[i].y, S_.legs[i].z, k)
			pose_low = lerpf(pose_low, S_.low, k)
			posed = true
		_reach_to(h, k)
		if h.has("L"):
			grip2 = ((h.R - h.L) as Vector3).dot((h.y as Vector3).normalized())
			grip_e = h.Le
		wy = h.y
		wx = h.get("x", Vector3.ZERO)
	if stow > .02 and stow < .98 and WIELD.STOW.has(kd) and not gated():      # over the shoulder, or across to the hip
		var W: Dictionary = WIELD.STOW[kd]
		_reach_to({"R": W.over, "Re": W.out}, minf(1.0, dt * 22.0))
	_idle(dt, k, kd, wary)


## left alone, people find something to do. When, nobody knows, them least of all
func _idle(dt: float, k: float, kd: String, wary: bool) -> void:
	if still <= .0 or wary or steed.on() or form == "wolf" or stow > .02 and stow < .98 or G.main.playing == false:
		if idle_k != "":
			idle_k = ""
		idle_at = still + (randf_range(1.2, 6.0) if kd == "fists" else randf_range(5.0, 16.0))
		return
	if idle_k == "":
		if still < idle_at:
			return
		var l: Array = WIELD.HANDS if kd == "fists" else WIELD.PUT if stow > .5 else WIELD.POLE
		var was := idle_was
		while idle_k == "" or idle_k == was:
			idle_k = l[randi() % l.size()]
		idle_was = idle_k
		idle_c = 0.0
	idle_c += dt
	var L: float = WIELD.IDLE.get(idle_k, 2.4)
	if idle_c >= L:
		idle_k = ""
		idle_at = still + (randf_range(1.5, 9.0) if kd == "fists" else randf_range(5.0, 19.0))
		return
	var e := smoothstep(0.0, .28, idle_c) * (1.0 - smoothstep(L - .35, L, idle_c))
	var q := 1.0 - pow(1.0 - e, dt * 34.0)
	var P: Dictionary = WIELD.idle(idle_k, idle_c)
	var lead := P.has("R")
	if not lead:
		P["R"] = Vector3(-.22, -.08, .02)
	if not P.has("L"):
		P["L"] = Vector3(.22, -.08, .02)
	var o: Dictionary = KATA._one(P, 0.0, t)
	for n in o.rot:
		if n in ["armR", "foreR", "handR"] and not lead or n in ["armL", "foreL", "handL"] and P.L == Vector3(.22, -.08, .02):
			continue
		sk.set_bone_pose_rotation(bi[n], sk.get_bone_pose_rotation(bi[n]).slerp(o.rot[n], q))
	posed = true
	var l: Array = o.legs
	for i in l.size():
		b(["legL", "shinL", "legR", "shinR"][i], l[i].x, l[i].y, l[i].z, q)
	if P.has("tap"):
		b("footL", -P.tap, 0, 0, q)
	pose_low = lerpf(pose_low, o.low * e, minf(1.0, dt * 30.0))
	if P.has("y"):
		wy = P.y


# ------------------------------------------------------------ procedural animation
func _pose(dt: float, sp: float, swim: bool, fly: bool) -> void:
	LOOK.spread(sk, false)
	_pose_all(dt, sp, swim, fly)
	if more != null:
		more.before(dt)
	LOOK.spread(sk, true)
	if more == null and has_state("arms") and not dead:
		more = ARMS.new()
		more.own = self
		add_child(more)
	if more != null:
		more.step(dt)
		if more.done:
			more.queue_free()
			more = null


func _pose_all(dt: float, sp: float, swim: bool, fly: bool) -> void:
	sk.set_bone_pose_rotation(bi.hips, hip_q)   # start from the plain pose, or yesterday's lean piles up on today's
	var fc := face_y      # left alone, they keep looking the way they last walked, and you can walk round them
	if (form == "wolf" and kin.changing() or form != "wolf" and has_state("wolf")) and not steed.on():      # busy turning into something: they stay as they stood
		if face_y == INF:
			fc = mdl.rotation.y
	elif t - float(wire.get("burst", -9.0)) < BURST and air and cast_t <= 0 and not steed.on():      # they face as they faced, and go over
		fc = wire.bf
	elif t < strike_t and not steed.on():      # the arm goes out at whoever you ran into
		fc = strike_y
	elif t < beat.get("till", -9.0) and beat.has("face") and not steed.on():
		fc = beat.face
	elif more != null and more.h != null:
		var w: Vector3 = -more.h.way
		fc = atan2(w.x, w.z) if Vector2(w.x, w.z).length() > .35 else mdl.rotation.y
	elif cast_t > 0 and cast_k in ["ninja", "sparks", "carryR"] and sp > 1.5 and not steed.on():      # running with it: the way your feet go, not the way you look
		var way := Quaternion(wn, Vector3.UP) * vel if wall_on and wn.y > -.95 else vel
		if Vector2(way.x, way.z).length() > .6:
			fc = atan2(way.x, way.z)
	elif cast_t > 0 and cast_k in ["power", "crossed"] and sp <= .6 and melee_t <= 0 and not steed.on() and face_y != INF:
		pass      # drawing it all in: look round as much as you like, they stand as they stood
	elif cast_t > 0 or melee_t > 0 or steed.on() or face_y == INF:
		fc = yaw + PI
		if cast_t > 0 and cast_k == "disc" and sp > .5:      # held up high: the body goes with the step, backwards ones too
			var side := wrapf(atan2(vel.x, vel.z) - fc, -PI, PI)
			if absf(side) > 1.75:
				side -= signf(side) * PI
			fc += clampf(side, -1.05, 1.05)
	elif sp > .6:
		fc = atan2(vel.x, vel.z)
	face_y = fc
	mdl.rotation.y = lerp_angle(mdl.rotation.y, fc, minf(1, dt * (12 if cast_t <= 0 or cast_k in ["ninja", "sparks", "disc", "carryR"] else 20)))
	if t < wire.get("till", -9.0) and wire.get("mode", "") == "slide":      # on your heels: those legs are not running
		sp = 0.0
	var k := minf(1, dt * 14)
	var go := clampf(sp / 6.0, 0, 1.25)
	var run := clampf((sp - 6.0) / 3.0, 0, 1)
	step_ph += dt * (3.0 + sp * 1.55 / size)
	var p := step_ph
	var sn := sin(p)
	var cs := cos(p)
	if not air and not swim and go > .3 and absf(sn) > .96 and fmod(p, PI) < .3 + dt * 12 and streak_t < 9:
		if randf() < .5:
			Sfx.at(_ground_snd(), global_position, -5)
	var hips: Vector3 = rest.hips
	if steed.legs(dt):
		pass
	elif fly:
		_soar(k)
		hips.y += sin(t * 2.5) * .03 * (1.0 - soar)
	elif air and not swim:
		var up := clampf(vel.y / 9.0, -1, 1)
		b("hips", .08, 0, 0, k); b("chest", .10 - up * .12, 0, 0, k); b("head", -.05 + up * .2, 0, 0, k)
		b("legL", -.7 - up * .4, 0, .05, k); b("legR", .35 + up * .2, 0, -.05, k); b("shinL", 1.0, 0, 0, k); b("shinR", .7, 0, 0, k)
		b("armL", -.3, 0, 1.3 - up * .4, k); b("foreL", -.5, 0, 0, k)
	elif swim:
		b("hips", .9 * minf(go * 2, 1) - clampf(vel.y * .16, -.7, .55) * (1.0 if absf(vel.y) > .6 else 0.0), 0, 0, k); b("chest", 0, sn * .2, 0, k); b("head", -.6 * minf(go * 2, 1), 0, 0, k)
		b("legL", sn * .5, 0, 0, k); b("legR", -sn * .5, 0, 0, k); b("shinL", .3, 0, 0, k); b("shinR", .3, 0, 0, k); b("armL", -1.5 + cs, 0, .6, k); b("foreL", -.3, 0, 0, k)
	else:
		var br := sin(t * 2.0) * (1 - minf(go, 1))
		hips.y += absf(cs) * .035 * go - .015 * go + br * .004
		hips.x += sn * .008 * go
		b("hips", .06 * go + .16 * run, sn * .14 * go, -cs * .03 * go, k); b("chest", .05 * go + .12 * run + br * .015, -sn * .26 * go, cs * .03 * go, k)
		b("head", -.06 * go - .18 * run + br * .02 + clampf(-pitch * .3, -.3, .3) * (1 - minf(go, 1)), sn * .10 * go, sin(t * .9) * .03, k)
		b("legL", sn * (.75 + .25 * run) * go, 0, .02, k); b("legR", -sn * (.75 + .25 * run) * go, 0, -.02, k)
		b("shinL", (maxf(0, -cs) * 1.1 + .1) * go, 0, 0, k); b("shinR", (maxf(0, cs) * 1.1 + .1) * go, 0, 0, k)
		b("footL", -maxf(0, sn) * .3 * go, 0, 0, k); b("footR", -maxf(0, -sn) * .3 * go, 0, 0, k)
		var in_ := hang * lerpf(1.0, .55, minf(go, 1))      # loose, by the sides
		b("armL", -sn * .75 * go - .04 * (1 - minf(go, 1)), 0, -in_ + (.12 if held_n == 2 else 0.0) + br * .02, k); b("foreL", -.35 * go - .55 * run - .20 * (1 - minf(go, 1)), 0, -.10 * (1 - minf(go, 1)), k)
	if land_t > 0 and not air:
		var q := sin(clampf(land_t / .4, 0, 1) * PI)
		hips.y -= .13 * q
		b("hips", .55 * q, 0, 0, k); b("chest", .3 * q, 0, 0, k); b("legL", -1.0 * q, 0, .1, k); b("legR", -.7 * q, 0, -.1, k); b("shinL", 1.5 * q, 0, 0, k); b("shinR", 1.5 * q, 0, 0, k)
	if reach_t > 0:   # bend down for the flower
		var q := sin(clampf(reach_t / .45, 0, 1) * PI)
		hips.y -= .10 * q
		b("hips", .75 * q, 0, 0, minf(1, dt * 24)); b("chest", .45 * q, -.2 * q, 0, minf(1, dt * 24)); b("armL", -1.7 * q, 0, .1, minf(1, dt * 24)); b("foreL", -.1, 0, 0, k)
		b("legL", -.9 * q, 0, .05, k); b("legR", -.2 * q, 0, -.05, k); b("shinL", 1.1 * q, 0, 0, k); b("shinR", .7 * q, 0, 0, k)
	if glide > 0:
		b("armL", -2.75, 0, .35, minf(1, dt * 12)); b("foreL", -.15, 0, 0, k); b("legL", .25 + sin(t * 2.2) * .1, 0, .05, k); b("legR", .1 + sin(t * 2.2 + 1) * .1, 0, -.05, k); b("shinL", .3, 0, 0, k); b("shinR", .5, 0, 0, k)
	_spring(dt, sp, fly, swim)
	if posed and (cast_t <= 0 or not KATA.K.has(cast_k)):      # hands and shoulders back where they belong
		posed = false
		for s in ["R", "L"]:
			b("hand" + s, 0, 0, 0, k)
			var ps: Vector3 = KATA.REST[s][0]
			var was_: Vector3 = sk.get_bone_pose_position(bi["arm" + s])
			sk.set_bone_pose_position(bi["arm" + s], was_.lerp(ps, k))
			posed = posed or was_.distance_to(ps) > .001 or absf(sk.get_bone_pose_rotation(bi["hand" + s]).w) < .9999
		pose_low = lerpf(pose_low, 0.0, k)
	if t < beat.get("till", -9.0) and beat.has("R") and beat.has("L"):
		_drum_pose(dt, k, go)
	elif cast_t > 0:
		_gesture_pose(clampf(1.0 - cast_t / cast_n, 0, 1), minf(1, dt * 28), k, go)
	elif t < wire.get("till", -9.0) and wire.has("mode"):
		_gear_pose(dt, k, go, sn)
	elif melee_t > 0:
		var a := 1.0 - melee_t / .42
		var h := smoothstep(.12, .42, a)
		var q := minf(1, dt * 30)
		b("armR", lerpf(-2.9, .45, h), lerpf(-.5, .3, h), lerpf(-.6, .1, h), q); b("foreR", lerpf(-1.1, -.1, h), 0, 0, q)
		b("chest", lerpf(-.28, .45, h), lerpf(.8, -.8, h), 0, q); b("hips", lerpf(-.05, .22, h), lerpf(.3, -.35, h), 0, q); b("armL", lerpf(-.9, .7, h), 0, .5, q)
		if go < .4:
			b("legL", -.55 * h, 0, .06, q); b("legR", .5 * h, 0, -.06, q); b("shinL", .4 * h, 0, 0, q); b("shinR", .35 * h, 0, 0, q)
	else:
		_carry(k, dt, go, sn, cs, fly, swim)
	hips.y -= pose_low
	_weight(hips)
	# hat and cape drag behind the motion
	var loc := mdl.global_basis.orthonormalized().inverse() * vel
	if fly:      # lying on the wind: it streams along the back, not away from it
		loc = Basis(Vector3.RIGHT, soar_x).inverse() * loc
	var loose := 1.0 - smoothstep(.2, .8, soar) if fly else 1.0      # at speed the wind holds it down: it lifts a little, never on end
	cape = cape.lerp(Vector3(clampf(loc.z * .085 - minf(loc.y, 0) * -.02, -.2, lerpf(.22, 1.15, loose)) + maxf(0, -loc.y) * .07 * loose, 0, clampf(-loc.x * .05, -.4, .4)), minf(1, dt * 7))
	lie = lerpf(lie, soar if fly else 0.0, minf(1, dt * 8))
	var bend := 0.0
	if fly:
		bend = -Basis(sk.get_bone_pose_rotation(bi.head)).get_euler().x * smoothstep(.2, .8, soar)
	trail = lerpf(trail, clampf(bend + .10 * float(bend > .1), 0, 1.35), minf(1, dt * 9))
	var fl := sin(t * 7) * .06 * (1 + go)
	var gale := clampf(vel.length() / 32.0, 0, 1)
	cloth = cloth.lerp(_hang("chest"), minf(1, dt * 8))
	var kick := _heels()      # a leg going back takes the cloth along
	kicked = lerpf(kicked, kick, minf(1, dt * (30.0 if kick > kicked else 7.0)))
	var off_ := maxf(cloth.x, kicked)
	cloth_ph += dt * (6.0 + 9.0 * gale)
	var rip := (.05 + .05 * minf(go, 1.0) + .05 * gale)
	b("cape1", off_ * .74 + sin(cloth_ph) * rip * .7, 0, cloth.y * .7, 1); b("cape2", off_ * .34 + sin(cloth_ph - 1.3) * rip * 1.7, sin(cloth_ph * .6) * .10 * gale, cloth.y * .4 + sin(t * 4) * .03, 1)
	var wired: bool = t < wire.get("till", -9.0) and wire.get("mode", "") == "air"
	locks = locks.lerp(_hang("head") if wired else Vector2(cape.x * 1.0, cape.z * 1.4), minf(1, dt * 8)) if wired or locks_t > 0 else Vector2(cape.x, cape.z * 1.4)
	locks_t = .4 if wired else maxf(0.0, locks_t - dt)
	tail_go = lerpf(tail_go, minf(go, 1.0), minf(1, dt * 5))
	wag_ph = fposmod(wag_ph + dt * (2.2 + 5.0 * tail_go), TAU)      # it swings on from where it is, faster or slower
	age_ += dt
	calm_t = 0.0 if cast_t > 0 or melee_t > 0 or lg != null and lg.hold.has("id") else calm_t + dt
	var rope = sk.get_node_or_null("TailRig")
	if rope:
		rope.goal = 1.0 if calm_t > 20.0 else 0.0      # nothing to fight: a monkey tail goes round the waist
	var wag := sin(wag_ph)
	b("mane1", locks.x * .45 + fl * .5 + trail, 0, locks.y * .43, 1); b("mane2", locks.x * .55 + sin(t * 6 - 1.4) * .07 * (1 + go), 0, locks.y * .57 + sin(t * 3.1) * .03, 1)
	b("tail1", cape.x * .35 - .10 * tail_go - .75 * lie, wag * .16, cape.z * .3, 1); b("tail2", cape.x * .22 + sin(t * 2.0) * .07, wag * .20 + sin(t * 1.3) * .08, 0, 1); b("tail3", sin(t * 2.0 - .9) * .13, sin(wag_ph - .9) * .30, 0, 1)
	flap += dt * (14.0 if fly else 9.0 if air and vel.y > 0 else 2.0)
	var wo := (.10 + sin(flap) * (.55 if fly else .40)) if fly or air else .55 + sin(flap) * .06
	if glide > 0 or air and vel.y < 0 and not fly:
		wo = -.05 + sin(t * 3.0) * .05
	b("wingL", 0, wo, wo * -.35, minf(1, dt * 20)); b("wingR", 0, -wo, wo * .35, minf(1, dt * 20))
	b("hat2", -cape.x * .16 + sin(t * 2.2) * .03, 0, cape.z * .3, 1); b("hat3", -cape.x * .35 + sin(t * 2.2 - .8) * .10 + sin(p * 2) * .10 * go, 0, cape.z * .4 + sin(t * 1.7) * .06, 1)
	var hid := has_state("invis") or has_state("mist") or has_buff("shadow")
	var dv := .66 + sin(t * 1.7) * .03 if hid else 0.0
	for m in smats:
		m.set_shader_parameter("dissolve", dv)
	for m in mats:
		m.set_shader_parameter("dissolve", dv)
		m.set_shader_parameter("flash", Color(1, .3, .3, .6 if ghost_t > .22 and not has_state("dash") and (self != G.player or G.now - last_hurt < .7) else 0.0))
	var hen := has("poly")
	var off: bool = has_state("mist") or hen or kin.gone() and kin.alt_k != "" and not (kin.alt_k == "puddle" and kin.melt < 1.0)
	var inside: bool = steed != null and steed.hides()      # what you carry goes in there with you
	staff.visible = not off and not inside and form != "wolf" and (t > bare_t or stow > .5 and WIELD.STOW.has(WIELD.KIND[held_n]))
	if sheath:
		sheath.visible = not off and not inside and form != "wolf"
	mdl.visible = not off
	if st.size() == 0 and not was_ill:
		return
	was_ill = st.size() > 0
	var ice := 1.0 if has("frozen") else (.35 if has("chill") else 0.0)
	var tn := Color(1, .74, .15, 1) if has("gold") else (Color(.6, 1, .5, .35) if has("venom") else Color(1, 1, 1, 0))
	for m in mats:
		m.set_shader_parameter("frozen", ice)
		m.set_shader_parameter("tint", tn)
	if has("dance"):
		mdl.rotation.y += dt * 9.0
		b("armL", 0, 0, 2.4 * absf(sin(t * 8)), 1); b("armR", 0, 0, -2.4 * absf(sin(t * 8)), 1); b("legL", sin(t * 8) * .6, 0, 0, 1); b("legR", -sin(t * 8) * .6, 0, 0, 1)
	if hen and alt == null:
		alt = G.model("chicken")
		add_child(alt)
		alt.scale = Vector3.ONE * 1.6
	if alt:
		alt.visible = hen
		alt.rotation.y = mdl.rotation.y
		alt.position.y = absf(sin(t * 11)) * .14 * minf(1, sp)
		alt.rotation.z = sin(t * 11) * .15 * minf(1, sp)
