extends "res://scripts/duel.gd"
## The other thing the colosseum is for: everybody on the same side, and something enormous on the other.
## One wave after another until nobody is left standing. After each one you pick a spell and a blessing, and by
## the tenth you are ridiculous. So are they. The host keeps the clock and the bosses, everybody picks for themselves.
const CREW := ["rooster", "kettle", "mothqueen", "puppet", "captain", "clock", "thornmother", "hoar", "wyrm", "murk", "vesper"]
const WDEF := {"waves": true, "ff": false, "hard": 1}
const HARD := [.65, 1.0, 1.5]      # how much of everything they have
## no use to anybody in here
const IDLE := ["drum", "turnsky", "fairsky", "rainbow", "bouncy", "feather", "kicharge", "midas", "mind", "poly", "mirroreye", "dazzler", "ridecloud", "vanish", "clap", "keep", "rewind", "swapworld", "awaken", "wildwood", "cheese", "dance", "shrink", "bubble", "lullbeat", "autobeat"]
## and nice to have, but nobody wins with only this
const MILD := ["giantleap", "walkoff", "barge", "comehere", "colossus", "fly", "titan", "giant", "ward", "blink", "phoenix", "invis", "haste", "hexwall", "flowers", "sandshell", "golden", "gates", "wheel", "telek", "mist", "bindsight", "timestop", "clones", "gear", "manyme", "golem", "hounds", "raise", "promise", "conqueror", "room", "domain", "gravflip", "redmoon", "scales", "ridetoad", "ridesnake", "rideslug", "ridedragon", "giantself", "fever", "halfbeat", "crows", "blackvow"]
# id: [name, what it does, magic for the picture, shape for the picture]
const BLESS := {
	"power": ["Heavier Hands", "Everything you cast hits a third harder", "fire", "nova"],
	"heart": ["A Second Breakfast", "A lot more health", "blood", "orbit"],
	"mana": ["Deeper Pockets", "More mana, and it comes back quicker", "water", "rain"],
	"quick": ["Quick Fingers", "Spells are ready a fifth sooner", "storm", "barrage"],
	"feet": ["Good Shoes", "You run faster", "wind", "dash"],
	"mend": ["Stubborn", "You heal slowly while you fight", "nature", "vortex"],
	"again": ["One More Go", "The next time you fall, you get straight back up", "light", "familiar"],
	"shell": ["Thick Coat", "Every wave starts with a shield around you", "metal", "wall"],
	"flask": ["Three Bottles", "Healing potions. Q to drink", "arcane", "bomb"],
}
# id: [what it says, from which wave]
const TWIST := {
	"twins": ["There are two of them", 3], "big": ["It has been eating", 2], "fast": ["It is in a hurry", 3], "light": ["Nobody weighs anything", 2],
	"rain": ["The sky is on fire", 3], "crowd": ["It brought friends", 2], "angry": ["It hits harder than it should", 4],
}
var wv := false
var n := 0               # which wave
var twist := ""
var who := []            # who is out there this time
var bless := {}          # what you have picked: id -> how often
var hand := []           # the cards in front of you: [[spells], [blessings]]
var picks := [0, 0]      # how many of each are left to take
var dealt := false       # had another look already
var set_ := {}           # who is done choosing (the host)
var foes_ := []          # the ones to beat (the host)
var line := []           # the order they come in (the host)
var sums := {}           # player -> [damage, falls, how many they helped up]
var down_ := {}          # who was lying down a moment ago (the host)
var help := {}           # whoever is down -> how far they have been helped up, 0 to 1
var marks := {}          # and the light over them
var all_down := 0.0
var rain_t := 0.0
var enter_t := 0.0
var beat := false        # further than ever before
var notes := 1.0         # they talk to each other: the quicker the last one went down, the tougher the next
var took := 0.0          # how long this one has been going (the host)


func lone() -> bool:
	return homes.size() < 2


func start(o: Dictionary) -> String:
	if not o.get("waves", false):
		wv = false
		return super(o)
	if on or not host():
		return "Only the host can start this."
	opt = DEF.duplicate()
	opt.merge(WDEF, true)
	opt.merge(o, true)
	G.net._flush()
	G.net.epoch += 1
	G.net._put_back()
	var h := {}
	for id in [G.net.me] + G.net.pals.keys():
		h[id] = ring()
	var w := ["start", opt, h, [], G.net.epoch]
	G.net.tell("duel", w)
	_start(w)
	_first()
	return ""


## the host: from the top
func _first() -> void:
	line = CREW.duplicate()
	line.shuffle()
	n = 0
	notes = 1.0
	sums = {}
	for id in homes:
		sums[id] = [0.0, 0, 0]
	_break()


func _start(a: Array) -> void:
	wv = a[1].get("waves", false)
	n = 0
	super(a)


func _next(a: Array) -> void:
	if not wv:
		super(a)
		return
	homes = a[1]
	trip = 1
	champ = 0
	wins = {}
	bless = {}
	who = []
	beat = false
	if lobby:
		G.day = 1
	G.ui.rec = []; G.ui.last_made = null; G.ui.last_rec = []; G.ui.pot_mode = false
	_clear_things()
	G.changed.emit()


func hear(a: Array, from: int) -> void:
	if not wv or not str(a[0]) in ["wave", "set", "up", "rain", "top"]:
		super(a, from)
		return
	if str(a[0]) == "set":
		if host() and on:
			set_[from] = true
		return
	if from != 1 or not on:
		return
	match str(a[0]):
		"wave": _turn(a)
		"up": _rise(.6)
		"rain": _rain(a[1], float(a[2]))
		"top": _top()


# ------------------------------------------------------------ the host's side of it
func _say(p: String, secs: float, again := false) -> void:
	if again:
		G.net._flush()
		G.net.epoch += 1
	var w := ["wave", p, secs, n, twist, who, G.net.epoch, again, sums]
	G.net.tell("duel", w)
	_turn(w)


## time to choose
func _break() -> void:
	n += 1
	set_ = {}
	down_ = {}
	foes_ = []
	who = _lot()
	_say("ready", 99999.0 if lone() else (60.0 if n == 1 else 40.0), true)


## who comes, and what is wrong with them this time
func _lot() -> Array:
	twist = ""
	var many := 1 if n < 11 else (2 if n < 16 else 3)
	var l := []
	if n % 10 == 5:
		l = ["dragon"]
	elif n % 10 == 0:
		l = ["nocturne"]
	while l.size() < many:
		if line.is_empty():
			line = CREW.duplicate()
			line.shuffle()
		var k: String = line.pop_back()
		if k in l:
			line.push_front(k)
			continue
		l.append(k)
	if n >= 2 and n != 5 and n != 10 and (n % 2 == 0 or n > 6):
		var t := TWIST.keys().filter(func(q): return n >= TWIST[q][1] and (q != "twins" or many == 1))
		twist = t.pick_random()
	if twist == "twins":
		l.append(l[0])
	return l


func _send_in() -> void:
	foes_ = []
	took = 0.0
	var heads: float = 1.0 + .75 * (homes.size() - 1)
	var g: float = HARD[int(opt.hard)]
	var each: float = [1.0, .62, .5, .42][mini(who.size() - 1, 3)]
	for i in who.size():
		var k: String = who[i]
		var a := i * TAU / who.size() + n
		var p: Vector3 = G.terrain.at(ring() + Vector3(cos(a), 0, sin(a)) * (0.0 if who.size() == 1 else 12.0))
		var c: Node3D = G.main.spawn(k, p, {"boss": true, "scale": 1.4 if twist == "big" else 1.0})
		var hp_: float = 1500.0 * pow(1.13, n - 1) * notes * clampf(float(c.d.hp) / 3700.0, .8, 1.35) * heads * each * g * (1.25 if twist == "big" else 1.0)
		c.maxhp = hp_
		c.hp = hp_
		c.might = (1.0 + .06 * (n - 1)) * lerpf(1.0, g, .6) * (1.45 if twist == "angry" else 1.0) / (1.0 + (G.day - 1) * .06)
		c.haste = (1.0 + .02 * n) * (1.7 if twist == "fast" else 1.0)
		c.keep = true
		foes_.append(c)
	if twist == "crowd":
		for i in 5 + homes.size() + n / 3:
			var c: Node3D = G.main.spawn(["skeleton", "imp", "gloop", "grub", "shroom", "squire"][randi() % 6], G.terrain.at(ring() + G.disc(24)), {"elite": i % 6 == 5})
			c.keep = true
	G.ui.boss(foes_[0])


func _run(dt: float) -> void:
	if not wv:
		super(dt)
		return
	match phase:
		"ready":
			if homes.keys().all(func(id): return set_.has(id)) and left > 2.5:
				left = 2.5
			if left <= 0:
				_say("fight", 0.0)
				enter_t = 1.1
		"fight":
			if enter_t > 0:
				enter_t -= dt * G.ts
				if enter_t <= 0:
					_send_in()
				return
			took += dt * G.ts
			_look_after(dt)
			if twist == "rain":
				rain_t -= dt * G.ts
				if rain_t <= 0:
					rain_t = 1.5
					var pts := []
					for id in alive():
						pts.append(G.terrain.at(_where(id) + G.disc(4)))
					for i in 3:
						pts.append(G.terrain.at(ring() + G.disc(34)))
					var hurts := 11.0 * (1.0 + .06 * n)
					G.net.tell("duel", ["rain", pts, hurts])
					_rain(pts, hurts)
			for c in foes_:      # the ring has an edge for them too
				if is_instance_valid(c) and not c.dead:
					var d: Vector3 = c.global_position - ring()
					var y := d.y
					d.y = 0
					if d.length() > 60.0:
						c.global_position = ring() + d.normalized() * 60.0 + Vector3(0, y, 0)
			if foes_.all(func(c): return not is_instance_valid(c) or c.dead):
				notes = clampf(notes * clampf(pow(38.0 / maxf(took, 2.0), .7), .75, 2.3), .6, 400.0)
				_say("pause", 4.5)
			elif alive().is_empty():
				all_down += dt
				if all_down > 3.2:
					_say("over", 99999.0 if lone() else 90.0)
			else:
				all_down = 0.0
		"pause":
			if left <= 0:
				_break()
		"over":
			if left <= 0:
				finish()


func _where(id: int) -> Vector3:
	return G.player.global_position if id == G.net.me else G.net.pals[id].node.global_position


## who fell, and who is being helped up
func _look_after(_dt: float) -> void:
	var up := alive()
	for id in homes:
		var is_: bool = not id in up
		if is_ and not down_.get(id, false) and sums.has(id):
			sums[id][1] += 1
		down_[id] = is_
	for id in help:
		if help[id] >= 1.0 and down_.get(id, false):
			help[id] = 0.0
			for o in up:
				if sums.has(o) and _where(o).distance_to(_where(id)) < 4.5:
					sums[o][2] += 1
			if id == G.net.me:
				_rise(.6)
			else:
				G.net.tell_to(id, "duel", ["up"])


## something of theirs was hurt, by whom
func tally(id: int, much: float) -> void:
	var k: int = id if id > 0 else G.net.me
	if sums.has(k) and id >= 0:
		sums[k][0] += much


func enough() -> void:
	if not wv:
		super()
	elif host() and on and phase != "over":
		_say("over", 99999.0 if lone() else 90.0)


## the host: the same again
func once_more() -> void:
	if not host() or not on:
		return
	G.net.tell("duel", ["top"])
	_top()
	_first()


func gone(id: int) -> void:
	if not wv or not on:
		super(id)
		return
	homes.erase(id)
	sums.erase(id)
	set_.erase(id)


# ------------------------------------------------------------ on every computer
## nothing in your hands but the spark
func _top() -> void:
	G.ui.close()
	_blank()
	bless = {}
	beat = false
	G.changed.emit()


func _turn(a: Array) -> void:
	phase = str(a[1])
	left = float(a[2])
	n = int(a[3])
	twist = str(a[4])
	who = a[5]
	sums = a[8]
	alone_t = 0.0
	all_down = 0.0
	tick_ = 0
	help = {}
	_unmark()
	G.ui.hush()
	if a[7]:
		G.net.epoch = int(a[6])
		G.net._put_back()
		_stands()
	var P = G.player
	P.mg.stop_beam()
	G.main.legends.hold.clear()
	G.rules = RULES.duplicate()
	G.rules.mobs = false
	G.rules.ff = opt.ff
	match phase:
		"ready":
			G.rules.hurt = false
			_quiet()
			var pots: Array = G.potions
			_stand(seat(G.net.me))
			G.potions = pots
			P.states.clear()
			_deal()
			G.ui.show_panel("cards")
			Sfx.ui("discover", -2)
		"fight":
			_quiet()
			if picks != [0, 0]:
				_take_any()
			if G.ui.open != "":
				G.ui.close()
			P.hp = G.max_hp(); P.mana = G.max_mana()
			if bless.get("shell", 0) > 0:
				P.shield = G.max_hp() * .3 * bless.shell
			if twist == "light":
				P.buffs["void"] = G.now + 9999.0
			G.ui.banner("Wave %d" % n, _names() + ("" if twist == "" else ".  " + TWIST[twist][0]), Color("ff9a7a"))
			Sfx.ui("horn", 4, 1.0)
		"pause":
			G.rules.hurt = false
			if P.dead:
				P.revive()
			P.buffs.erase("void")
			_pay(40)
			G.ui.banner("Wave %d is yours" % n, "Another card", Color("ffd23a"))
			Sfx.ui("legend", -2)
			_cheer()
		"over":
			G.rules.hurt = false
			if P.dead:
				P.revive()
			P.buffs.erase("void")
			var got := maxi(0, n - 1)
			beat = got > G.net.waves
			if beat:
				G.net.waves = got
				G.net.remember()
			G.ui.show_panel("duel_end")
			Sfx.ui("legend" if beat else "horn", 0, .8 if not beat else 1.0)
	G.retune()


func _names() -> String:
	var l := []
	for k in who:
		var s: String = str(load("res://scripts/creature.gd").K[k].n).split(", ")[0]
		if not s in l:
			l.append(s)
	return " and ".join(PackedStringArray(l))


## the gold goes home at once, so nothing is lost if the line drops
func _pay(g: int) -> void:
	if not kept.sandbox:
		kept.gold += g
		earned += g
	elif G.bank(g):
		earned += g


func _rise(k: float) -> void:
	var P = G.player
	if not P.dead:
		return
	P.revive()
	P.hp = G.max_hp() * k
	P.ghost_t = 2.0
	G.fx.pillar(P.global_position, 1.6, 40, "light", 1.0, 1.8)
	G.fx.ring(P.global_position, 5, "light", .6)
	Sfx.ui("levelup", -2)


## round shadows on the ground, and a moment later you know what they were for
func _rain(pts: Array, hurts: float) -> void:
	for p in pts:
		G.fx.decal(p, 3.4, 4, "fire", 1.15, 0, 1.6)
		_ember(p, hurts)


func _ember(p: Vector3, hurts: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = G.mesh("rock_0")
	m.scale = Vector3.ONE * .8
	G.fx.add_child(m)
	var a := p + Vector3(6, 34, 3)
	m.global_position = a
	G.fx.trail(m, "fire", 1.2, 14, .3)
	G.fx.free_later(m, 1.6)
	var tw := m.create_tween()
	tw.tween_interval(.45)
	tw.tween_property(m, "global_position", p, .7).set_ease(Tween.EASE_IN)
	await G.wait(1.15)
	if is_instance_valid(m):
		m.queue_free()
	if phase != "fight" or not on:
		return
	G.fx.boom(p, 2.2, "fire")
	Sfx.at("boom_s", p, -2, randf_range(.9, 1.2))
	var P = G.player
	if not P.dead and P.global_position.distance_to(p) < 3.6:
		P.damage(hurts, "fire", (P.global_position - p).normalized() * 7 + Vector3(0, 6, 0))


# ------------------------------------------------------------ cards
func _deal() -> void:
	picks = [2 if n == 1 else 1, 0 if n == 1 else 1]
	dealt = false
	hand = [_spells(), _boons()]


func _spells() -> Array:
	var most := 2 + int(n >= 4) + int(n >= 7)
	var l := D.LEG.keys().filter(func(id): return not id in IDLE and not G.found.has("L" + id) and mini(4, D.price(id)) <= most)
	l.shuffle()
	var strong := l.filter(func(id): return not id in MILD)
	if n > 7:      # by now you want the big ones
		var k := {}
		for id in strong:
			k[id] = D.price(id) + randf() * 1.6
		strong.sort_custom(func(a, b): return k[a] > k[b])
	var o := strong.slice(0, 5 if n == 1 else 2)
	var rest := l.filter(func(id): return not id in o)
	while n > 1 and o.size() < 3 and rest.size() > 0:
		o.append(rest.pop_back())
	o.shuffle()
	return o


func _boons() -> Array:
	var l := BLESS.keys()
	if bless.get("again", 0) > 1:
		l.erase("again")
	l.shuffle()
	return l.slice(0, 3)


func redeal() -> void:
	if dealt or phase != "ready":
		return
	dealt = true
	if picks[0] > 0: hand[0] = _spells()
	if picks[1] > 0: hand[1] = _boons()


func take_spell(id: String) -> void:
	if picks[0] < 1 or not id in hand[0]:
		return
	picks[0] -= 1
	hand[0].erase(id)
	var s: Dictionary = D.leg_spell(id)
	G.book.push_front(s)
	G.found[s.id] = true
	var at := -1
	for i in 8:
		if G.bar[i] == null:
			at = i
			break
	if at < 0:
		for i in 8:
			if G.bar[i].get("weak", false):      # the spark has done its bit
				at = i
	if at >= 0:
		G.bar[at] = s
		G.player.sel = at
	else:
		G.ui.toast("%s is in your book. Tab to swap it in" % s.name, Color("ffe07a"))
	G.changed.emit()
	_done()


func take_boon(id: String) -> void:
	if picks[1] < 1 or not id in hand[1]:
		return
	picks[1] -= 1
	bless[id] = bless.get(id, 0) + 1
	match id:
		"power": G.stats.power += 4
		"heart": G.stats.hp += 3
		"mana": G.stats.mana += 3
		"flask":
			var s: Dictionary = D.brew(["sunpetal", "oakheart", "bloodberry"], true)
			var had := false
			for q in G.potions:
				if q.spell.id == s.id:
					q.n += 3
					had = true
			if not had:
				G.potions.push_front({"spell": s, "n": 3})
				G.player.psel = 0
	G.player.hp = G.max_hp()
	G.player.mana = G.max_mana()
	G.changed.emit()
	_done()


func _done() -> void:
	if picks != [0, 0]:
		return
	if host():
		set_[G.net.me] = true
	else:
		G.net.tell_to(1, "duel", ["set"])


## the time is up: whatever lies on top
func _take_any() -> void:
	while picks[0] > 0 and hand[0].size() > 0:
		take_spell(hand[0][0])
	if picks[1] > 0 and hand[1].size() > 0:
		take_boon(hand[1][0])
	picks = [0, 0]


func quick() -> float:
	return pow(.8, bless.get("quick", 0)) if on and wv else 1.0


func feet() -> float:
	return 1.0 + .14 * bless.get("feet", 0) if on and wv else 1.0


# ------------------------------------------------------------ things the duel does otherwise
func casting() -> bool:
	return super() if not wv else not on or phase in ["ready", "fight", "pause"]


func short_of(rec: Array, pot: bool) -> String:
	return "No kitchen in here. Your spells come from the cards" if on and wv else super(rec, pot)


func pay(s: Dictionary, pot: bool) -> void:
	if not wv:
		super(s, pot)


func home(done: bool) -> void:
	_unmark()
	if on and wv and G.ui.open == "cards":
		G.ui.close()
	super(done)
	wv = false
	bless = {}


func _process(dt: float) -> void:
	if not on or not wv:
		super(dt)
		return
	left -= dt
	var P = G.player
	_hold_in(P, dt)
	if phase == "ready" and left < 5.5 and ceili(left) != tick_ and left > 0:
		tick_ = ceili(left)
		Sfx.ui("click", 2, .7 if tick_ > 1 else 1.0)
	if phase == "fight":
		if P.dead and P.die_t > 1.5 and bless.get("again", 0) > 0:
			bless.again -= 1
			_rise(1.0)
			G.ui.toast("One more go", Color("ffe07a"))
		elif not P.dead:
			P.hp = minf(G.max_hp(), P.hp + G.max_hp() * .008 * bless.get("mend", 0) * dt * G.ts)
			P.mana = minf(G.max_mana(), P.mana + 5.0 * bless.get("mana", 0) * dt * G.ts)
		_helping(dt)
		var b = G.ui.boss_c
		if b == null or not is_instance_valid(b) or b.dead:
			for c in G.creatures:
				if c.kind != "player" and c.boss and not c.dead:
					G.ui.boss(c)
					break
	if host():
		_run(dt)


## everybody sees how far along it is, the host decides
func _helping(dt: float) -> void:
	if lone():
		return
	var up := alive()
	for id in homes:
		if id in up or id != G.net.me and not G.net.pals.has(id):
			help.erase(id)
			if marks.has(id):
				if is_instance_valid(marks[id]):
					marks[id].queue_free()
				marks.erase(id)
			continue
		var p := _where(id)
		var by := up.filter(func(o): return _where(o).distance_to(p) < 3.4).size()
		help[id] = clampf(help.get(id, 0.0) + dt * G.ts * (by * .42 if by > 0 else -.25), 0.0, 1.0)
		if not marks.has(id):
			marks[id] = _mark()
		marks[id].global_position = p
		marks[id].scale = Vector3(1.0 + help[id] * 2.2, 1, 1.0 + help[id] * 2.2)


func _mark() -> Node3D:
	var col := Color("ffd23a")
	var f := func(t): return .35 + t * .5
	var h := Node3D.new()
	add_child(h)
	var beam: MeshInstance3D = G.fx.mi(G.fx.lathe("hbeam", f, 1.0, 20, 14), G.fx.swirl_mat([Color(1, 1, 1), col, col.darkened(.4)], {"rep": Vector2(2, 3), "scroll": Vector2(.1, -.35), "cut": .45, "fade_a": .02, "fade_b": .8}), Vector3.ZERO, h)
	beam.scale = Vector3(.45, 16, .45)
	return h


func _unmark() -> void:
	for id in marks:
		if is_instance_valid(marks[id]):
			marks[id].queue_free()
	marks.clear()
	help.clear()


## how many are still to beat
func to_go() -> int:
	var k := 0
	for c in G.creatures:
		if c.kind != "player" and c.boss and not c.dead:
			k += 1
	return k


## what they will be remembered for: player -> a title
func titles() -> Dictionary:
	var o := {}
	for q in [[2, "Everybody's favourite medic"], [0, "Walking catastrophe"], [1, "Best friends with the floor"]]:
		var best := 0
		var top := 0.0
		for id in sums:
			if float(sums[id][q[0]]) > top and not o.has(id):
				top = float(sums[id][q[0]])
				best = id
		if best != 0:
			o[best] = q[1]
	for id in sums:
		if not o.has(id):
			o[id] = "Was definitely there" if sums[id][1] > 0 else "Never touched the ground"
	return o
