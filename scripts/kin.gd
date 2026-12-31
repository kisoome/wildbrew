extends Node3D
## What kind of person somebody is: the wolf that comes out at night, the wisp that looks for its bones, and the rest.
## Hangs on every player, yours and your friends'. Looks follow the states, which are told to everybody anyway.
const TALE := [
	["Nobody's favourite and everybody's equal. Your spells cost a tenth less and come back a little sooner.", "Second wind: shake off whatever is wrong with you, and get some health and mana back.", ""],
	["At night the wolf comes out and stays out until dawn: faster, taller, tougher, with claws on the right mouse button. Fire and metal hurt it more, and its spells are a little weaker.", "By day: let the wolf out for a while. As a wolf: pounce.", "Howl. Foes nearby falter, you and your friends run."],
	["Pale, polite and thirsty. Stronger at night. In full sun your wounds do not close by themselves.", "Drink: lunge at somebody close and take their blood for your own. While a bat: turn back.", "Bat: become one and fly for a few seconds.", "Blood lances. They cost you a little health and home in on whoever is bleeding."],
	["No blood, no lungs, no poison. When you fall apart a wisp gets out: weak and unable to cast, but it flies, and nothing can touch it for the first few seconds. Bring it back to your bones and you stand up again. Once every two minutes.", "Rib toss: three bones that come back.", "Fall to pieces for a moment. Nothing can hit a heap."],
	["Old blood. Mana comes back faster, and you can jump once more in mid-air.", "Leaf step: gone from here, and there.", "Star arrow: one long, exact shot."],
	["Somewhere up the family tree there was a real one. Fire hardly bothers you, and your wings carry you if you hold Space while falling.", "Breathe fire.", "One great wingbeat: up you go, and everybody near you does not."],
	["At home where others drown. You swim twice as fast, and water closes your wounds.", "A wave of your own.", "A coat of water that takes some hits and puts out fires."],
	["Slow to anger, slow to everything. Blows do less to you and barely move you.", "Stand like stone: nothing much hurts you, then the ground hears about it.", "A row of rock teeth, straight ahead."],
	["Mostly water, partly opinion. Falls do nothing to you, and a big hit knocks off a small slime that fights for you.", "Splat: leap, land, and cover everyone in it.", "Puddle: flat, quick and very hard to hit."],
	["Rooted, when you want to be. Standing on grass, out of trouble, heals you.", "Briars: hold a whole patch of ground fast.", "Tree walk: step into the shade here and out of a tree over there."],
	["You always land on your feet, run a little faster and jump a little higher. Once in a while, a blow that should have ended you did not.", "Pounce, claws first.", "Push it off the table. Whatever it is."],
	["The worse it gets, the harder you hit: up to a third harder when you are nearly done.", "Bring the iron club down.", "Bellow. It clears a space, and your skin hardens."],
	["Small, quick and hard to hit, with a little less health. A second jump, and falls never hurt.", "Flutter: fly for a few seconds.", "Dust: foes drift up, friends feel better."],
	["Not from around here. You drift down instead of falling.", "Mercy: a pillar of light. It heals your side and burns the other.", "Fold your wings, then throw the feathers."],
	["Nobody is ever quite sure where you are standing. After ten quiet seconds the next blow passes straight through you.", "Fox fire: five blue flames that find their way.", "Not me: leave yourself behind and slip off unseen."]]
## id -> name, magic, mana, seconds, how the arms go
const POW := {
	"wind2": ["Second Wind", "light", 0, 45, "spread"], "wolf": ["The Wolf", "shadow", 0, 50, "slam"], "maul": ["Pounce", "blood", 0, 6, "point"], "howl": ["Howl", "shadow", 0, 24, "spread"],
	"drink": ["Drink", "blood", 0, 9, "push"], "bat": ["Bat", "blood", 0, 22, "spread"], "lances": ["Blood Lances", "blood", 0, 7, "push"], "ribs": ["Rib Toss", "earth", 0, 7, "throw"], "heap": ["Heap", "earth", 0, 16, "slam"],
	"leaf": ["Leaf Step", "nature", 0, 8, "point"], "arrow": ["Star Arrow", "light", 0, 10, "push"], "fire": ["Fire Breath", "fire", 0, 12, "push"], "beat": ["Wingbeat", "wind", 0, 14, "spread"],
	"tide": ["Wave", "water", 0, 10, "push"], "coat": ["Water Coat", "water", 0, 22, "spread"], "stone": ["Stand Like Stone", "earth", 0, 20, "slam"], "teeth": ["Rock Teeth", "earth", 0, 12, "slam"],
	"splat": ["Splat", "nature", 0, 10, "slam"], "puddle": ["Puddle", "nature", 0, 18, "slam"], "briar": ["Briars", "nature", 0, 14, "slam"], "treewalk": ["Tree Walk", "nature", 0, 14, "raise"],
	"pounce": ["Pounce", "wind", 0, 7, "point"], "shove": ["Off the Table", "wind", 0, 11, "sweep"], "club": ["Iron Club", "metal", 0, 10, "slam"], "bellow": ["Bellow", "earth", 0, 20, "spread"],
	"flutter": ["Flutter", "wind", 0, 14, "spread"], "dust": ["Dust", "arcane", 0, 16, "raise"], "mercy": ["Mercy", "light", 0, 16, "raise"], "feathers": ["Feathers", "light", 0, 13, "spread"],
	"bite": ["Bite", "ice", 0, .9, "point"], "tongue": ["Tongue", "poison", 0, 1.6, "point"], "spark": ["Pocket Fire", "fire", 0, 1.1, "point"], "gush": ["Mouthful", "water", 0, 2.2, "point"], "bash": ["The Cup", "metal", 0, 1.6, "point"], "cross": ["Both Swords", "metal", 0, 1.5, "point"], "blade": ["The Blade", "metal", 0, 2.2, "point"],
	"snap": ["Fangs", "poison", 0, 1.1, "point"], "acid": ["Acid", "poison", 0, 2.4, "point"], "apart": ["Come Apart", "light", 0, 9.0, "point"], "foxfire": ["Fox Fire", "arcane", 0, 8, "raise"], "notme": ["Not Me", "arcane", 0, 18, "sign"]}
const KEYS := [["wind2"], ["wolf", "howl"], ["drink", "bat", "lances"], ["ribs", "heap"], ["leaf", "arrow"], ["fire", "beat"], ["tide", "coat"], ["stone", "teeth"], ["splat", "puddle"], ["briar", "treewalk"], ["pounce", "shove"], ["club", "bellow"], ["flutter", "dust"], ["mercy", "feathers"], ["foxfire", "notme"]]
const SAFE := 3.0        # and nothing can touch what got out for the first few of them
const WISP := 30.0       # seconds to get back to your bones
const KNIT := 6.0        # and how long they need before they will hold together
var own                  # whose
var cds := {}
var wisp_cd := -99.0
var veil: MeshInstance3D      # round a wisp that cannot be touched yet
var veil_t := 0.0
var lives := -99.0
var bones := Vector3.INF
var bones_n: Node3D
var bones_g: Node3D      # the light round them
var left_at := 0.0
var born := 0.0
var alt: Node3D          # what you look like when you are not yourself
var alt_k := ""
var runny := false         # painted with something that runs
var melt := 0.0            # 1: nothing left of you but a puddle
var bat_sk: Node3D
var t := 0.0
var aura: Node3D
var mark: Control
var night := false
var quiet := 0.0
var bits := []
var adapt := {}          # the golden wheel: what has hurt you, and how often
var clicks := 0
var lyc                  # the wolf, while there is one (lycan.gd)
var click_t := 0.0


func mine() -> bool:
	return own == G.player


func race() -> int:
	return own.race


func is_night() -> bool:
	return G.main.is_night()


# ------------------------------------------------------------------ the rules
func gone() -> bool:   # your own body is not to be seen
	return own.has_state("wisp") or own.has_state("bat") or own.has_state("heap") or own.has_state("puddle")


## halfway to being a wolf: nobody walks while their legs are being changed
func changing() -> bool:
	return is_instance_valid(lyc) and lyc.dir > 0 and lyc.t < lyc.FULL


func idle_hands() -> bool:   # nothing to cast with
	return gone() or own.has_state("still")


func speed() -> float:
	var k := 1.0
	match race():
		7: k = .93
		10: k = 1.08
		12: k = 1.05
	if own.has_state("wolf"): k *= 1.28
	if own.has_state("golden"): k *= 1.22
	if own.has_state("gates"): k *= 1.55
	if own.has_state("susanoo"): k *= .85
	if own.has_state("howl"): k *= 1.30
	if own.has_state("puddle"): k *= 1.45
	if own.has_state("wisp"): k *= 1.10
	if own.has_state("still") or own.has_state("heap"): k = 0.0
	return k


func spring() -> float:
	return (1.12 if race() == 10 else 1.0) * (1.28 if own.has_state("wolf") else 1.0) * (1.35 if own.has_state("gates") else 1.0)


func hops() -> int:
	return 1 if race() in [4, 12] else 0


func soft() -> bool:
	return race() in [8, 10, 12, 13] or gone() or own.has_state("wolf") or own.has_state("gates") or own.has_state("golden")


func drift() -> bool:   # Space, while falling
	return race() in [5, 13] and not gone()


func power() -> float:
	var k := 1.0
	match race():
		2: k = 1.10 if is_night() else 1.0
		11: k = 1.0 + .33 * clampf(1.0 - own.hp / G.max_hp(), 0, 1)
	if own.has_state("wolf"): k *= .88
	if own.has_state("golden"): k *= 1.5
	if own.has_state("gates"): k *= 1.35
	if own.has_state("redbeat"): k *= 1.35
	return k


## and how much bigger than usual
func girth() -> float:
	return 1.35 if own.has_state("golden") else 1.0


## what a blow comes to
func hurt(n: float, el: String) -> float:
	if own.has_state("bluebeat"): n *= .65
	match race():
		5: n *= .55 if el == "fire" else 1.0
		7: n *= .86
		6: n *= .75 if el == "water" else 1.0
	if own.has_state("wolf"): n *= 1.25 if el in ["fire", "metal"] else .88
	if own.has_state("still"): n *= .12
	if own.has_state("puddle"): n *= .35
	if own.has_state("susanoo"): n *= .6
	if own.has_state("wheel") and el != "":
		n *= pow(.74, adapt.get(el, 0))
		if t - click_t > .6 and adapt.get(el, 0) < 6:
			click_t = t
			adapt[el] = adapt.get(el, 0) + 1
			clicks += 1
			G.net.tell("kin", ["click", Vector3(clicks, 0, 0)])
	return n


## just out of the body, and nothing gets hold of it yet
func slips() -> bool:
	return own.has_state("wisp") and own.states["wisp"] - G.now > WISP - SAFE


func dodge(q: bool) -> bool:
	if own.has_state("heap") or slips():
		return true
	if race() == 14 and not q and quiet > 10.0:
		quiet = 0.0
		G.fx.puffs(own.mid(), .9, "arcane", 7, .5, Color("cfe8ff"))
		G.ui.toast("Straight through you", Color("cfe8ff"))
		own.ghost_t = .4
		return true
	quiet = 0.0
	return false


func after(n: float) -> void:   # it landed, and you are still here
	if race() == 8 and n > G.max_hp() * .16:
		bits = bits.filter(func(c): return is_instance_valid(c) and not c.dead)
		if bits.size() < 3:
			bits.append(own.lg.ally("gloop", own.global_position + G.disc(1.2), .7, 20, Color(LOOK_skin(), .5)))


func LOOK_skin() -> Color:
	return Color(own.LOOK.colour(own.LOOK.full(own.my_look()), "skin"))


## the last blow. True if it was not, after all
func cheat() -> bool:
	if race() == 10 and own.t > lives:
		lives = own.t + 90
		own.hp = maxf(1.0, G.max_hp() * .08)
		own.ghost_t = 1.2
		G.ui.toast("That was one of nine", Color("ffe07a"))
		G.fx.burst(own.mid(), "light", 20, 6, .25, .6)
		return true
	if race() == 3 and own.t > wisp_cd and not own.has_state("wisp"):
		wisp_cd = own.t + 120
		leave(own.global_position)
		G.net.tell("kin", ["bones", bones])
		own.st.clear()
		own.mg.stop_beam()
		own.states["wisp"] = G.now + WISP
		own.hp = 9.0
		own.shield = 0.0
		own.ghost_t = SAFE
		born = own.t
		own.vel = Vector3(0, 7, 0)
		own.air = true
		G.fx.shake(.5)
		G.ui.toast("Fly back to your bones (Space up, Ctrl down)", Color("a8f0ff"))
		return true
	return false


## a fresh start: revived, or the next round
func anew() -> void:
	wisp_cd = -99.0
	lives = -99.0
	quiet = 0.0
	cds.clear()
	tidy()


# ------------------------------------------------------------------ bones
func leave(p: Vector3) -> void:
	tidy()
	bones = G.terrain.surf(p)
	bones_n = Node3D.new()
	G.fx.add_child(bones_n)
	bones_n.global_position = bones
	bones_n.add_child(_heap())
	bones_n.rotation.y = own.mdl.rotation.y
	left_at = own.t
	bones_g = G.fx.decal(bones, 1.7, 0, "light", WISP, 0.0, 1.2, [Color(1.3, 1.6, 1.8), Color("6ad8ff"), Color("2a5ab8")])
	Sfx.at("bones", bones, 4)
	G.fx.dust(bones, 1.0)
	G.fx.burst(bones + Vector3(0, .8, 0), "ice", 20, 5, .22, .6)


## you, but nobody is holding the strings: flat on the ground, everything where it fell
func _heap() -> Node3D:
	var n: Node3D = own.LOOK.body()
	var l: Dictionary = own.LOOK.full(own.my_look())
	own.LOOK.apply(n, l)
	n.scale = own.LOOK.frame(l) * 1.12
	n.rotation = Vector3(-PI / 2 + .05, 0, 0)
	n.position = Vector3(0, .16, .9)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for q in [["head", Vector3(-.25, .7, .55)], ["chest", Vector3(.05, .12, .10)], ["armR", Vector3(.1, 0, -1.25)], ["foreR", Vector3(-.2, 0, -.9)], ["armL", Vector3(.1, 0, 1.9)], ["foreL", Vector3(-.2, 0, .8)], ["legR", Vector3(.05, 0, -.35)], ["shinR", Vector3(.1, 0, .75)], ["legL", Vector3(.05, 0, .5)], ["shinL", Vector3(.1, 0, -.95)]]:
		var i := sk.find_bone(q[0])
		if i >= 0:
			sk.set_bone_pose_rotation(i, Quaternion.from_euler(q[1]))
	return n


func tidy() -> void:
	if is_instance_valid(bones_n):
		bones_n.queue_free()
	if is_instance_valid(bones_g):
		bones_g.queue_free()
	bones_n = null
	bones = Vector3.INF
	if own:
		own.states.erase("wisp")


func rise() -> void:
	var p := bones
	own.states.erase("wisp")
	G.fx.pillar(p, .9, 5, "light", .7)
	G.fx.burst(p + Vector3(0, .6, 0), "ice", 34, 6, .26, .8)
	Sfx.at("bones", p, 6, .8)
	tidy()
	if mine():
		own.hp = G.max_hp() * .5
		own.ghost_t = 1.2
		own.global_position = p + Vector3(0, .1, 0)
		own.vel = Vector3(0, 4, 0)
		G.net.tell("kin", ["rise", p])
		G.ui.toast("On your feet again", Color("a8f0ff"))


func heard(a: Array) -> void:   # from a friend's computer
	match a[0]:
		"bones": leave(a[1])
		"thud": own.steed._thud(a[1])
		"fall": own.steed.perish()
		"shed":
			if own.steed.pal:
				own.steed.pal.spare()
		"hex": own.hex_hit(Vector2(a[1].x, a[1].y), a[1].z)
		"click": clicks = int(a[1].x)
		"warp":   # somebody clapped
			if G.rules.ff and not G.player.dead and not G.player.warded(0.0, Vector3.ZERO) and a[1].distance_to(G.player.global_position) < 120:
				G.player.global_position = a[1] + Vector3(0, .1, 0)
				G.player.vel = Vector3.ZERO
				if a.size() < 3:
					G.player.ghost_t = maxf(G.player.ghost_t, .3)
		"rise":
			if bones != Vector3.INF:
				rise()


# ------------------------------------------------------------------ doing things
func spell(id: String) -> Dictionary:
	var P: Array = POW[id]
	return {"id": "K" + id, "leg": "k_" + id, "name": P[0], "el": P[1], "el2": "", "form": "", "tw": [], "mana": P[2], "cd": P[3], "dmg": 60, "rar": 3, "desc": "", "rec": [], "seed": 0, "pot": false, "size": 1.0, "pose": P[4]}


func which(i: int) -> String:
	var l: Array = KEYS[race()]
	if i >= l.size():
		return ""
	if l[i] == "wolf" and own.has_state("wolf"):
		return "maul"
	return l[i]


## for the row of icons: [what, name, magic, how much is still to go 0..1, seconds, key]. The last ones look after themselves
func ready() -> Array:
	var out := []
	for i in KEYS[race()].size():
		var id := which(i)
		var cd: float = .6 if G.rules.cool else float(POW[id][3])
		var left := maxf(0.0, cds.get(id, 0.0) - own.t)
		out.append([id, POW[id][0], POW[id][1], clampf(left / maxf(cd, .3), 0, 1), left, ["F", "V", "G"][i]])
	if race() == 3:
		var a := maxf(0.0, wisp_cd - own.t)
		out.append(["wisp", "Get up again", "shadow", clampf(a / 120.0, 0, 1), a, ""])
	if race() == 10:
		var a := maxf(0.0, lives - own.t)
		out.append(["lives", "One of nine", "light", clampf(a / 90.0, 0, 1), a, ""])
	return out


func use(i: int) -> void:
	if own.has_state("bat"):   # any of the keys: enough of that
		own.states.erase("bat")
		own.states.erase("fly")
		return
	var id := which(i)
	if id == "" or own.dead or own.stuck() or gone() or not G.duel.casting() or own.charging():
		return
	if cds.get(id, 0.0) > own.t:
		Sfx.ui("deny", -12)
		return
	if id == "drink" and prey() == null:
		G.ui.toast("Nobody close enough to bite", Color("ffb0a0"), "deny")
		return
	if id == "lances" and own.hp < 16:
		G.ui.toast("You need what blood you have left", Color("ffb0a0"), "deny")
		return
	do_(id)


func do_(id: String) -> void:
	if cds.get(id, 0.0) > own.t or own.stuck() or own.dead or not G.duel.casting():
		return
	var s := spell(id)
	cds[id] = own.t + (.6 if G.rules.cool else float(s.cd))
	own.gesture(s)
	var sd := randi()
	own.mg.rng.seed = sd
	own.lg.rng.seed = sd
	G.net.cast(s, own.hand(), own.aim, sd)
	own.mg.cast(s, own.hand(), own.aim)


func prey():
	return own.mg.mark(own.mid() + (own.aim - own.mid()).normalized() * 4.0, 5.0)


# ------------------------------------------------------------------ every frame
func _process(dt: float) -> void:
	if own == null or G.main == null or not G.main.playing or not own.is_inside_tree():
		return
	t += dt
	if mine() and not own.dead:
		_mine(dt)
	if bones != Vector3.INF and (own.dead or not own.has_state("wisp") and own.t - left_at > 1.0):      # nobody is coming back for them
		tidy()
	var f := "wolf" if own.has_state("wolf") else "golden" if own.has_state("golden") or own.has_state("nearly") else ""
	if own.dead:
		f = own.form
	if f != own.form:
		var old: String = own.form
		own.form = f
		if f == "wolf":
			own.restyle()
			if is_instance_valid(lyc):
				lyc.free()
			lyc = load("res://scripts/lycan.gd").new()
			own.mdl.add_child(lyc)
			lyc.start(own, self)
		elif old == "wolf" and is_instance_valid(lyc):
			own.restyle()
			lyc.back()
		else:
			own.restyle()
		if f == "wolf" or old == "wolf":
			pass
		elif f == "golden" and own.has_state("golden"):
			G.fx.dome(own.mid(), 3.0, Color("ffe23a"), .4)
			G.fx.ring(own.global_position, 5, "light", .5)
			Sfx.at("whoosh_big", own.mid(), 4, .8)
	_glow_up("" if own.dead or gone() else "golden" if f == "golden" or own.has_state("golden") else "gates" if own.has_state("gates") else "brawn" if own.has_state("brawn") and own.has_state("rush") else "charge" if own.has_state("charge") else "")
	_other(dt)


func _mine(dt: float) -> void:
	quiet += dt
	night = is_night()
	var R := race()
	if R != 3 and bones != Vector3.INF:
		tidy()
	match R:
		1:
			if night:
				own.states["wolf"] = G.now + .5
			if own.has_state("wolf"):
				own.heal(2.2 * dt, false)
		2:
			if not night and not G.terrain.roofed(own.global_position + Vector3(0, .5, 0)) and G.now - own.last_hurt > 6:
				own.hp = maxf(1.0, own.hp - dt * 1.2)   # (takes back what the open air gives)
		4: own.mana = minf(G.max_mana(), own.mana + dt * 2.0)
		6:
			var w: float = G.terrain.pond(own.global_position.x, own.global_position.z, own.global_position.y)
			if own.global_position.y < w - .25:
				own.heal(5.0 * dt, false)
		9:
			var g := own.global_position as Vector3
			if not own.air and own.vel.length() < .6 and G.now - own.last_hurt > 3 and G.terrain.grass(g.x, g.z) > .25:
				own.heal(3.0 * dt, false)
				if randf() < dt * 3:
					G.fx.burst(g + G.disc(.8) + Vector3(0, .2, 0), "nature", 2, 1.5, .18, 1.0)
		3:
			if not own.has_state("wisp") and bones != Vector3.INF:
				tidy()
	if own.has_state("wisp"):
		var left: float = own.states["wisp"] - G.now
		var d: float = own.global_position.distance_to(bones)
		if own.t - born > KNIT and d < 2.2:
			rise()
		elif left < .2:
			own.states.erase("wisp")
			G.ui.toast("Your bones went cold", Color("ffb0a0"))
			wisp_cd = own.t + 120
			own.hp = 0
			own.die()
	_marker()


## the colours of somebody who has had enough
const KI := {"golden": [Color("fffbd0"), Color("ffd83a"), Color("ff9a1a")], "gates": [Color("ffe0d0"), Color("ff4a3a"), Color("b80a1a")], "brawn": [Color("fff0d0"), Color("ff9a3a"), Color("d8480a")], "charge": [Color("ffffff"), Color("bfe8ff"), Color("5aa8ff")]}
var aura_k := ""
var beast_ := 1.0
var flow := Vector3.UP       # which way it streams


func _glow_up(k: String) -> void:
	if k != aura_k:
		aura_k = k
		if aura:
			aura.queue_free()
			aura = null
		if k != "":
			aura = Node3D.new()
			own.add_child(aura)
			for i in 2:
				var m: MeshInstance3D = G.fx.mi(G.fx.lathe("flare3", func(u): return (.36 + .26 * sin(minf(u * 3.2, 1.0) * PI * .5)) * pow(1.0 - smoothstep(.22, 1.05, u), .85), 1.0, 112, 60), G.shader_mat("flare", {"hot": KI[k][0], "col": KI[k][1], "deep": KI[k][2], "seed": i * .37, "pace": 1.0 + .25 * i, "tongues": 7.0 + i * 2}), Vector3.ZERO, aura)
				m.extra_cull_margin = 20
			for i in (2 if k == "golden" else 0):      # and the one for going somewhere: closed in front, all round you, one tail
				var m: MeshInstance3D = G.fx.mi(G.fx.lathe("comet", func(_u): return 1.0, 1.0, 64, 48), G.shader_mat("comet", {"hot": KI[k][0], "col": KI[k][1], "deep": KI[k][2], "seed": .2 + i * .41}), Vector3.ZERO, aura)
				m.extra_cull_margin = 24
				m.visible = false
			var l := OmniLight3D.new()
			l.light_color = KI[k][1]; l.omni_range = 7; l.light_energy = 1.6
			aura.add_child(l)
			flow = Vector3.UP
	if aura:
		Sfx.hum("aura%d" % own.get_instance_id(), "aura", -1.0 if k == "charge" else -17.0, 1.0 if k == "charge" else .8, own.mid())
		# standing still it goes up; the faster they go, the more of it is left behind them
		var v: Vector3 = own.vel
		var fast := clampf((v.length() - 5.0) / 14.0, 0.0, 1.0) if k == "golden" or k == "gates" else 0.0
		var to := Vector3.UP.lerp(-v.normalized(), fast) if v.length() > 1 else Vector3.UP
		if to.length() < .05:
			to = own.mdl.global_basis.z
		flow = flow.lerp(to.normalized(), minf(1.0, get_process_delta_time() * 9.0)).normalized()
		beast_ = lerpf(beast_, 1.5 if own.has_state("wolf") else 1.0, minf(1.0, get_process_delta_time() * 4.0))      # there is more to a wolf
		aura.position = Vector3(0, .92 * own.size * beast_ + (own.steed.height() if own.steed.k != "" else 0.0), 0)
		aura.global_basis = Basis(Quaternion(Vector3.UP, flow) if flow.y > -.999 else Quaternion(Vector3.RIGHT, PI)).scaled(Vector3.ONE * own.size * beast_ * (1.0 + .02 * sin(t * 31.0)))
		var air_ := 0.0
		if k == "golden" and own.has_state("fly") and own.steed.k == "":
			air_ = smoothstep(.12, .55, fast)
			aura.position = aura.position.lerp(own.to_local(own.sk.global_transform * own.sk.get_bone_global_pose(own.bi.hips).origin), air_)      # you are lying down: round the middle of you, wherever that is
		var cam_: Vector3 = (G.player.cam.global_position - own.mid()).normalized()
		var clear := 1.0 - .72 * pow(absf(cam_.dot(flow)), 6.0)      # seen from right behind it is mostly in your way
		for i in 2:
			var m: MeshInstance3D = aura.get_child(i)
			var L := lerpf(3.1, 3.6 + minf(9.0, v.length() * .075), fast) * (1.0 - .24 * i)
			var w := lerpf(1.0, .86, fast) * (.86 + .26 * i)
			m.scale = Vector3(w, L, w)
			m.position.y = -1.0 - .08 * i
			m.material_override.set_shader_parameter("rush", fast)
			m.material_override.set_shader_parameter("along", pow(absf(cam_.dot(flow)), 5.0))
			m.material_override.set_shader_parameter("amt", clear * (1.0 if i == 0 else .8) * (1.0 - air_))
			m.visible = air_ < .99
		if k == "golden":
			var behind := pow(absf(cam_.dot(flow)), 4.0)
			for i in 2:
				var m: MeshInstance3D = aura.get_child(2 + i)
				m.visible = air_ > .01
				if air_ > .01:
					var a: ShaderMaterial = m.material_override
					m.position.y = -1.22 - .10 * i      # that far ahead of the head
					a.set_shader_parameter("len", lerpf(4.2 + minf(5.5, v.length() * .05), 3.6, behind) * (1.0 - .18 * i))
					a.set_shader_parameter("wide", .66 + .17 * i)
					a.set_shader_parameter("feet", 2.15)
					a.set_shader_parameter("along", behind)
					a.set_shader_parameter("amt", air_ * (1.0 if i == 0 else .55))


func _other(dt: float) -> void:
	var k := ""
	var gone: bool = not own.dead and own.has_state("puddle")
	if gone:
		melt = minf(1.0, melt + dt / .55)
	elif melt > 0:      # and back out of it
		if melt >= 1.0:
			Sfx.at("squish", own.mid(), 1, .9)
		melt = maxf(0.0, melt - dt / .45) if not own.dead else 0.0
		if melt <= 0:
			own.spring.y += 3.2
	if not own.dead:
		for q in ["wisp", "bat", "heap", "puddle"]:
			if own.has_state(q):
				k = q
		if k == "" and melt > 0:
			k = "puddle"
	if k != alt_k:
		var was := alt_k
		alt_k = k
		if alt:
			if was != "puddle":
				G.fx.puffs(own.mid(), .7, "shadow", 7, .5, Color("3a2a48") if alt_k != "wisp" else Color("cfefff"))
			alt.queue_free()
			alt = null
		if k != "":
			alt = Node3D.new()
			own.add_child(alt)
			match k:
				"wisp":
					G.fx.mi(G.fx.sphere(), G.fx.orb_mat([Color(2, 2.2, 2.4), Color("a8f0ff"), Color("3a8ad8")], 1.4, .25, 2.2), Vector3(0, 1.0, 0), alt).scale = Vector3.ONE * .20
					for e in [-1, 1]:
						G.fx.mi(G.fx.sphere(), G.shader_mat("toon", {"rim": 0.0, "tint": Color(.05, .05, .12, 1)}), Vector3(.07 * e, 1.04, .165), alt).scale = Vector3(.028, .05, .02)
					var h := Node3D.new()
					h.position.y = 1.0
					alt.add_child(h)
					G.fx.trail(h, "ice", .22, 22, .55, false, [Color(1.4, 1.6, 1.8), Color("8ae0ff"), Color("2a5ab8")])
					G.fx.stream(h, "ice", 14, .13, .8, .5, .25)
					var l := OmniLight3D.new()
					l.light_color = Color("8ae0ff"); l.omni_range = 6; l.light_energy = 1.6
					h.add_child(l)
					veil = G.fx.mi(G.fx.sphere(), G.shader_mat("ward", {"seen": 1.0}), Vector3(0, 1.0, 0), alt)
					veil_t = SAFE
				"bat":
					var b: Node3D = G.model("bat")
					alt.add_child(b)
					b.scale = Vector3.ONE * 1.5
					b.position.y = .9
					bat_sk = b
					G.fx.puffs(own.mid(), .9, "blood", 8, .5, Color("3a1426"))
				"heap":
					alt.add_child(_heap())
					Sfx.at("bones", own.mid(), 4)
				"puddle":
					var c := LOOK_skin()
					var m: MeshInstance3D = G.fx.mi(G.fx.sphere(), G.shader_mat("crystal", {"jelly": 1.0, "emit": .22, "tint": Color(c, 1.0)}), Vector3(0, .08, 0), alt)
					m.scale = Vector3(.95, .14, .95)
					for e in [-1, 1]:
						G.fx.mi(G.fx.sphere(), G.shader_mat("toon", {"rim": 0.0, "tint": Color(.08, .05, .1, 1)}), Vector3(.17 * e, .22, .35), alt).scale = Vector3(.05, .09, .05)
	if alt:
		alt.rotation.y = lerp_angle(alt.rotation.y, own.mdl.rotation.y, .3)
		match k:
			"wisp":
				alt.position.y = sin(t * 3.0) * .12
				if is_instance_valid(veil):      # what keeps it safe, and it flickers before it goes
					veil_t -= dt
					veil.visible = veil_t > .9 or fmod(veil_t, .22) > .09
					veil.scale = Vector3.ONE * (.46 + .03 * sin(t * 9.0))
					if veil_t <= 0:
						G.fx.burst(alt.global_position + Vector3(0, 1, 0), "ice", 10, 3, .14, .4)
						veil.queue_free()
						veil = null
			"bat":
				var q: Skeleton3D = bat_sk.find_children("*", "Skeleton3D", true, false)[0] if bat_sk.find_children("*", "Skeleton3D", true, false).size() > 0 else null
				if q:
					var a := sin(t * 22.0) * .9
					for n in [["wingL", 1.0], ["wingR", -1.0], ["armL", 1.0], ["armR", -1.0]]:
						var i := q.find_bone(n[0])
						if i >= 0:
							q.set_bone_pose_rotation(i, q.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(0, 0, a * n[1])))
				bat_sk.position.y = .9 + sin(t * 22.0) * .06
			"puddle":      # it runs out from under the feet while the rest comes down into it
				var wide := smoothstep(.10, .95, melt)
				var calm := smoothstep(.85, 1.0, melt)
				alt.get_child(0).scale = Vector3(.95 * wide, .14 * smoothstep(.1, .6, melt), .95 * wide) + Vector3.ONE * .001
				alt.get_child(0).position.y = lerpf(-.06, .08, smoothstep(.1, .7, melt))
				for i in [1, 2]:
					alt.get_child(i).scale = Vector3(.05, .09, .05) * maxf(.001, calm)
				alt.scale = Vector3(1 + sin(t * 7) * .06 * calm, 1 + sin(t * 9) * .2 * calm, 1 - sin(t * 7) * .06 * calm) * own.size
	_run_down()
	if mine() and alt_k == "" and mark:
		mark.queue_free()
		mark = null


## everything they are wearing and holding goes the same way
func _run_down() -> void:
	var on: bool = melt > 0 and melt < 1.0
	if not on and not runny:
		return
	if not on and melt >= 1.0:      # nothing to be seen of them anyway
		return
	runny = on
	var goo := LOOK_skin()
	for m in own.mats + own.smats:
		if not m is ShaderMaterial:
			continue
		var n: String = m.shader.resource_path.get_file()
		if on and n == "toon.gdshader":
			m.shader = load("res://shaders/toon_melt.gdshader")
			if m.next_pass:
				m.next_pass = G.shader_mat("outline_melt")
		elif not on and n == "toon_melt.gdshader":
			m.shader = load("res://shaders/toon.gdshader")
			if m.next_pass:
				m.next_pass = G.outline()
		if on:
			var at := Vector4(own.global_position.x, own.global_position.y, own.global_position.z, melt)
			m.set_shader_parameter("melt", at)
			m.set_shader_parameter("goo", goo)
			if m.next_pass:
				m.next_pass.set_shader_parameter("melt", at)


## where your bones lie, wherever you are looking
func _marker() -> void:
	if not own.has_state("wisp"):
		if mark:
			mark.queue_free()
			mark = null
		return
	if mark == null:
		mark = Control.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		G.ui.root.add_child(mark)
		var l: Label = G.ui.ol(G.ui.lab("", 18, Color("c8f6ff")))
		l.name = "L"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(220, 50)
		l.position = Vector2(-110, 20)
		mark.add_child(l)
		mark.draw.connect(func():
			mark.draw_colored_polygon(PackedVector2Array([Vector2(-13, -6), Vector2(13, -6), Vector2(0, 14)]), Color("12203a"))
			mark.draw_colored_polygon(PackedVector2Array([Vector2(-8, -4), Vector2(8, -4), Vector2(0, 9)]), Color("8ae8ff"))
			mark.draw_arc(Vector2(0, -20), 11, 0, TAU, 24, Color("12203a"), 8, true)
			mark.draw_arc(Vector2(0, -20), 11, -PI / 2, -PI / 2 + TAU * clampf((own.t - born) / KNIT, 0, 1), 24, Color("8ae8ff"), 4, true))
	var cam: Camera3D = own.cam
	var vs: Vector2 = G.ui.root.size
	var p := bones + Vector3(0, 1.1, 0)
	var s := cam.unproject_position(p)
	if cam.is_position_behind(p):
		s = Vector2(vs.x - s.x, vs.y)
	mark.position = s.clamp(Vector2(70, 90), vs - Vector2(70, 150))
	var wait_: float = KNIT - (own.t - born)
	mark.get_node("L").text = "Your bones   %d m\n%s" % [int(own.global_position.distance_to(bones)), "ready in %d" % ceili(wait_) if wait_ > 0 else "%d s left" % int(own.states["wisp"] - G.now)]
	mark.queue_redraw()


func _exit_tree() -> void:
	if is_instance_valid(bones_n):
		bones_n.queue_free()
	if mark and is_instance_valid(mark):
		mark.queue_free()
