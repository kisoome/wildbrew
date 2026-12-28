extends Node
## Two games, one world, joined directly by address (made for Radmin VPN, works on any network).
## Who decides what: the caster decides what a spell hits, everyone looks after their own health,
## and whoever hosts runs the creatures, the fire and the clock. Changes to the land are sent as they happen.
const PORT := 24680
const VER := 6
const RATE := 1.0 / 30.0
const ST := ["burn", "chill", "frozen", "wet", "shock", "stag", "root", "dazzle", "curse", "mark", "sunder", "bleed", "heavy", "slow", "float", "bubble", "gold", "dance", "shrink", "poly", "charm"]
## the only things a friend's computer may ask this one to do to the world
const OPS := [
	["crater_", "raise_", "carve_", "lift_", "daub_", "heal_", "dice_", "bore_", "cut_", "pour_", "slice_", "slit_", "settle_"],
	["hurt_", "storey_", "fell_id", "vanish_id", "regrow_id", "regrow_all", "rebuild_", "plant_id", "pieces", "wipe_"],
	["spark", "douse_", "cell_in", "ignite_in", "build_in", "out_in"],
]
const EV := ["hello", "welcome", "bye", "tile", "props", "homes", "born", "gone", "die", "hurt", "put", "shove", "place", "poly", "tame", "fade", "act", "ops", "many", "spell", "cast", "swing", "drink", "hit", "bite", "ail", "push", "pull", "mend", "down", "rules", "look", "day", "cleanse", "camp", "reset", "caught", "news", "ready", "chat", "saga", "moon"]
signal told(text: String, bad: bool)
var port := PORT
var hosting := false     # the door is open
var live := false        # a friend is here
var client := false      # and this is their world, not yours
var joining := false
var me := 1
var other := 0
var pal = null           # your friend, as you see them
var rival = null         # your friend, as your spells see them
var gmag = null          # the magic that replays theirs
var gleg = null
var still_t
var still_w
var nick := "Wizard"
var pal_name := "Friend"
var last_ip := ""
var score := [0, 0]
var war_t := -99.0
var clock := 0.0         # real seconds, never stopped by magic
var mobs := {}           # creature number -> creature
var next_id := 1
var fresh := []
var building := false
var ops := []
var broken := PackedInt32Array()
var pend := {}
var applying := false
var depth := 0
var blast := []
var epoch := 0           # how often the land has been put back
var dig_me := -9.0
var dig_pal := -9.0
var clash := false
var aim_t := -99.0       # when one of you last aimed at the other
var hits := 0
var tiles := []
var known := {}          # spells the other side has been told about
var spells := {}         # spells they told us about
var st_t := 0.0
var sn_t := 0.0
var op_t := 0.0
var own_day := 1
var sh := []
var sh_d := {}
var sh_f := -1
var info := {}
var ping_ms := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -10
	var S := load("res://scripts/still.gd")
	still_t = S.Land.new()
	still_w = S.Things.new()
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.server_disconnected.connect(_lost)
	multiplayer.connection_failed.connect(func(): _fail("Nobody answered at that address. Check that your friend is hosting and that you are both in the same Radmin network."))
	multiplayer.connected_to_server.connect(_knock)
	if not G.test and not G.shot and FileAccess.file_exists("user://net.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://net.json"))
		if d is Dictionary:
			nick = str(d.get("name", nick)).left(16)
			last_ip = str(d.get("ip", ""))


func remember() -> void:
	if G.test or G.shot:
		return
	var f := FileAccess.open("user://net.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"name": nick, "ip": last_ip}))


## this computer's addresses, the Radmin one first: [address, what it is]
func addresses() -> Array:
	var o := []
	for a in IP.get_local_addresses():
		if ":" in a or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		if a.begins_with("26."):
			o.push_front([a, "Radmin VPN"])
		else:
			o.append([a, "home network" if a.begins_with("192.168.") or a.begins_with("10.") else "other network"])
	return o


# ------------------------------------------------------------ opening and closing the door
func host() -> String:
	if hosting:
		return ""
	stop()
	var p := ENetMultiplayerPeer.new()
	var e := p.create_server(port, 1)
	if e != OK:
		return "Could not open port %d. Is another copy of the game already hosting?" % PORT
	multiplayer.multiplayer_peer = p
	hosting = true
	return ""


func join(ip: String) -> String:
	stop()
	ip = ip.strip_edges()
	if not ip.is_valid_ip_address():
		return "That does not look like an address. It should be four numbers, like 26.12.34.56"
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, port) != OK:
		return "Could not start connecting."
	multiplayer.multiplayer_peer = p
	joining = true
	last_ip = ip
	remember()
	return ""


func stop() -> void:
	var had := live or hosting or joining
	live = false
	joining = false
	hosting = false
	_drop_pal()
	client = false
	me = 1
	other = 0
	ops.clear(); broken.clear(); pend.clear(); fresh.clear(); tiles.clear(); known.clear(); spells.clear(); mobs.clear()
	if had and multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null


func _fail(t: String) -> void:
	stop()
	told.emit(t, true)


func _knock() -> void:
	_ev.rpc_id(1, "hello", [VER, nick, G.look])


func _left(id: int) -> void:
	if client or id != other:
		return
	var n := pal_name
	live = false
	_drop_pal()
	for c in G.creatures.duplicate():
		if c.own_ == id:
			c.life = .1
	other = 0
	known.clear(); spells.clear()
	G.retune()
	if G.main and G.main.playing:
		G.ui.toast("%s left. The door is still open" % n, Color("ffd0a0"), "deny")


func _lost() -> void:
	var was := live
	var n := pal_name
	if was:
		G.save()
	stop()
	if was and G.main.playing:
		G.main.to_title()
		G.ui.toast("%s closed the game. You kept everything you found" % n, Color("ffd0a0"), "deny")
	told.emit("The host closed the game.", true)


func _on_bye(a: Array) -> void:
	if client or joining:
		_fail(str(a[0]))


func _on_hello(a: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if client or live:
		return
	if int(a[0]) != VER:
		_ev.rpc_id(id, "bye", ["Your copies of the game are different versions. Send your friend the newest Wildbrew zip."])
		return
	if not G.main.playing:
		_ev.rpc_id(id, "bye", ["Your friend is still in the menu. Try again in a moment."])
		return
	other = id
	live = true
	_make_pal(str(a[1]).left(16), a[2])
	if G.sandbox and not G.rules_set:   # you came here to fight, didn't you
		G.rules.hurt = true
	tell("welcome", [VER, nick, G.look, G.sandbox, G.rules, G.day, G.day_t, G.main.world_hearts(), G.player.global_position, epoch, G.main.saga.lit.keys(), G.main.sky.moon_dead])
	G.terrain.slabs.hurry()
	tiles = G.terrain.mod.keys()
	_send_things()
	var lines: Array = G.terrain.slabs.seams.filter(func(q): return not q.K.has("lift"))
	if lines.size() > 0:
		tell("ops", [epoch, lines.map(func(q): return [0, "slit_", [G.terrain.slabs.Line.pack(q.K), q.mid]])])
	var l := []
	mobs.clear()
	for c in G.creatures:
		if c.kind != "player" and not c.dead:
			c.nid = _id()
			mobs[c.nid] = c
			l.append(_rec(c))
			if l.size() >= 12:
				tell("born", l)
				l = []
	if l.size() > 0:
		tell("born", l)
	tell("ready", [])
	G.retune()
	G.ui.banner("%s is here" % pal_name, "Friendly fire is %s" % ("on. Mind your aim, or don't" if G.rules.ff else "off"), Color("ffb0d8"))
	Sfx.ui("discover", -3)


func _on_welcome(a: Array) -> void:
	if live or not joining:
		return
	joining = false
	client = true
	live = true
	me = multiplayer.get_unique_id()
	other = 1
	info = {"sandbox": a[3], "day": a[5], "day_t": a[6], "hearts": a[7], "at": a[8], "seals": a[10]}
	G.rules = a[4]
	epoch = int(a[9])
	G.main.begin("join")
	G.main.sky.lost(a.size() > 11 and a[11] == true)
	_make_pal(str(a[1]).left(16), a[2])
	G.retune()


func _on_ready(_a: Array) -> void:
	G.ui.banner("%s's world" % pal_name, "Friendly fire is %s" % ("on. Mind your aim, or don't" if G.rules.ff else "off"), Color("ffb0d8"))
	Sfx.ui("discover", -3)


func _make_pal(n: String, look) -> void:
	_drop_pal()
	pal_name = n if n.strip_edges() != "" else "Friend"
	score = [0, 0]
	war_t = -99.0
	pal = load("res://scripts/friend.gd").new()
	pal.looks = look if look is Dictionary else {}
	gmag = load("res://scripts/magic.gd").new()
	gleg = load("res://scripts/zenith.gd").new()
	for q in [gmag, gleg]:
		q.ghost = true
		q.actor = pal
		q.mag = gmag
		q.legs = gleg
		q.still_t = still_t
		q.still_w = still_w
	G.main.add_child(gmag)
	G.main.add_child(gleg)
	pal.mg = gmag
	pal.lg = gleg
	G.main.add_child(pal)
	pal.global_position = G.terrain.at(Vector3(2.5, 0, 7))
	pal.setup()
	G.player.cam.current = true
	rival = load("res://scripts/rival.gd").new()
	rival.n = pal
	rival.friend = false
	G.creatures.append(rival)


func _drop_pal() -> void:
	if G.ui != null and pal != null:
		G.ui.chat_clear()
	if rival != null:
		G.creatures.erase(rival)
	rival = null
	for q in [pal, gmag, gleg]:
		if q != null and is_instance_valid(q):
			q.queue_free()
	pal = null; gmag = null; gleg = null
	sh.clear(); sh_d.clear(); sh_f = -1


# ------------------------------------------------------------ who is who
## everyone with a hat: you, and your friend if there is one
func folk() -> Array:
	return [G.player, rival] if rival != null else [G.player]


func near_folk(p: Vector3):
	if rival != null and not rival.dead:
		if G.player.dead or rival.global_position.distance_squared_to(p) < G.player.global_position.distance_squared_to(p):
			return rival
	return G.player


## how far p is from the closest player
func gap(p: Vector3) -> float:
	var d: float = G.player.global_position.distance_to(p)
	return d if pal == null else minf(d, pal.global_position.distance_to(p))


## how a pet looks from here: 1 on your side, 3 on your friend's while you may hurt each other
func side_of(owner_: int) -> int:
	return 1 if owner_ in [0, me] or not G.rules.ff else 3


func lead(c):
	return rival if rival != null and c.own_ == other else G.player


## true while the two of you have been trading blows
## (asked about one target: being aimed at is reason enough for a spell to home in)
func at_war(c = null) -> bool:
	return live and G.rules.ff and (clock - war_t < 25.0 or c != null and clock - aim_t < 12.0)


func _war() -> void:
	war_t = clock


## a creature number or a player, in a form both computers understand
func name_of(c) -> int:
	if c == null or not is_instance_valid(c):
		return 0
	if c.kind == "player":
		return -1 if (c == G.player) != client else -2
	return c.nid


func who(i: int):
	if i == -1 or i == -2:
		return G.player if (i == -1) != client else rival
	var c = mobs.get(i)
	return c if c != null and is_instance_valid(c) and not c.dead else null


## what a friend's replayed spells see
func shades(_a) -> Array:
	var f := Engine.get_process_frames()
	if f == sh_f:
		return sh
	sh_f = f
	sh = []
	for c in [G.player] + G.creatures:
		if c == rival or not is_instance_valid(c) or c.dead:
			continue
		var tm: int = c.team
		if c == G.player or tm in [1, 3]:
			if not G.rules.ff or c != G.player and c.own_ in [0, other]:
				continue
			tm = 3
		var s = sh_d.get(c)
		if s == null:
			s = load("res://scripts/shade.gd").new()
			s.n = c
			sh_d[c] = s
		s.team = tm
		sh.append(s)
	if sh_d.size() > 260:
		for c in sh_d.keys():
			if not is_instance_valid(c) or c.dead:
				sh_d.erase(c)
	return sh


## a creature hurts someone
func bite(c, n: float, el := "", push := Vector3.ZERO, src = null) -> void:
	if client and c != G.player:
		return
	var pet: bool = src != null and is_instance_valid(src) and src.team in [1, 3]
	if c.kind != "player":
		G.by = src.own_ if pet and src.own_ != 0 else -1
		c.damage(n, el, push)
		G.by = 0
	elif c == G.player:
		if pet:
			c.struck(n, el, push, "", false)
		else:
			c.damage(n, el, push)
	elif pet:
		tell("hit", [n, el, push, "", false, true])
	else:
		tell("bite", [n, el, push])


## spells are priced for golems. Between wizards everything is squeezed so a duel lasts more than one hit.
func soften(n: float, m: float) -> float:
	return m * .55 * (1.0 - exp(-n / (m * 1.1))) * float(G.rules.duel)


# ------------------------------------------------------------ talking
@rpc("any_peer", "call_remote", "reliable", 1)
func _ev(k: String, a: Array) -> void:
	if k in EV:
		call("_on_" + k, a)


func tell(k: String, a: Array) -> void:
	if live and other != 0:
		_ev.rpc_id(other, k, a)


## for things that would otherwise be said sixty times a second
func later(key: String, k: String, a: Array) -> void:
	if live:
		pend[key] = [k, a]


func _on_many(a: Array) -> void:
	for q in a:
		if q[0] in EV and q[0] != "many":
			call("_on_" + q[0], q[1])


func _process(dt: float) -> void:
	clock += dt
	if not live:
		return
	if fresh.size() > 0:
		var l := []
		for c in fresh:
			if is_instance_valid(c) and not c.dead:
				l.append(_rec(c))
				c.settle_in()
		fresh.clear()
		if l.size() > 0:
			tell("born", l)
	if tiles.size() > 0:
		for i in mini(3, tiles.size()):
			var k: int = tiles.pop_back()
			tell("tile", [k, G.terrain.tile_out(k)])
	op_t -= dt
	if op_t <= 0:
		op_t = .05
		_flush()
		if not client:
			_mend_land()
		if pend.size() > 0:
			tell("many", pend.values())
			pend.clear()
	st_t -= dt
	if st_t <= 0:
		st_t = maxf(st_t + RATE, 0.0)
		_send_me()
	if not client:
		sn_t -= dt
		if sn_t <= 0:
			sn_t = maxf(sn_t + 1.0 / 15.0, 0.0)
			_send_mobs()


func _flush() -> void:
	if broken.size() > 0:
		ops.append([1, "pieces", [broken.duplicate()]])
		broken.clear()
	if ops.size() > 0:
		tell("ops", [epoch, ops])
		ops = []


## when both of you dig in the same moment the order can differ, so the host sends those spots again
func _mend_land() -> void:
	if absf(dig_me - dig_pal) < 1.5 and maxf(dig_me, dig_pal) > clock - 1.5:
		clash = true
	if clock - maxf(dig_me, dig_pal) > 1.5 and G.terrain.stir.size() > 0:
		if clash:
			for k in G.terrain.stir:
				if not tiles.has(k):
					tiles.append(k)
		clash = false
		G.terrain.stir.clear()


# ------------------------------------------------------------ the two of you
@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _me(a: Array) -> void:
	if live and pal != null and a.size() >= 21:
		pal.take(a)
		if client:
			if absf(wrapf(float(a[19]) - G.day_t, -.5, .5)) > .0015:
				G.day_t = a[19]
		else:
			var c = who(int(a[20]))
			if c != null and c.kind == "wizard":
				c.chat_t = c.t + .5


func _send_me() -> void:
	var p = G.player
	var on := func(q: Dictionary, now: float) -> PackedStringArray:
		var o := PackedStringArray()
		for k in q:
			if q[k] > now:
				o.append(k)
		return o
	var beam := ""
	if G.magic.beams.has(0):
		beam = G.magic.beams[0].id
	var chat := 0
	if client and G.ui.open == "talk" and G.life.partner != null and is_instance_valid(G.life.partner):
		chat = G.life.partner.nid
	_me.rpc_id(other, [p.global_position, p.vel, p.yaw, p.pitch, p.aim, p.hp, G.max_hp(), int(p.dead) + int(p.air) * 2 + int(G.ui.open != "") * 4 + int(p.ghost_t > .22) * 8 + int(G.ui.typing) * 16, beam, G.main.legends.hold.get("id", ""), on.call(p.states, G.now), on.call(p.buffs, G.now), on.call(p.sides, G.now), on.call(p.st, p.t), p.size, p.qs, p.glide, p.shield, G.power(), G.day_t, chat])


## a spell is described once, and named after that
func know(s: Dictionary) -> void:
	if live and known.get(s.id, 0.0) != s.dmg:
		known[s.id] = s.dmg
		tell("spell", [s])


func _on_spell(a: Array) -> void:
	if a[0] is Dictionary and a[0].has("id"):
		spells[a[0].id] = a[0]


func cast(s: Dictionary, from: Vector3, aim: Vector3, sd: int) -> void:
	if live:
		know(s)
		if pal != null and aim.distance_to(pal.mid()) < 5.0:
			aim_t = clock
		tell("cast", [s.id, from, aim, sd, s.el])


func _on_cast(a: Array) -> void:
	if pal != null and spells.has(a[0]):
		if a[2].distance_to(G.player.mid()) < 5.0:
			aim_t = clock
		pal.replay(spells[a[0]], a[1], a[2], int(a[3]), str(a[4]))


func _on_swing(_a: Array) -> void:
	if pal != null:
		pal.swing()


func _on_drink(a: Array) -> void:
	if pal != null and a[0] is Dictionary:
		pal.sip(a[0])


func _on_look(a: Array) -> void:
	if pal != null and a[0] is Dictionary:
		pal.looks = a[0]
		pal.restyle()


## your friend's magic, or their pet, reached you
func _on_hit(a: Array) -> void:
	_war()
	hits += 1
	G.player.cut = a[6] if a.size() > 6 and a[6] is Vector4 and a[6].is_finite() else null
	G.player.struck(float(a[0]), str(a[1]), a[2], str(a[3]), bool(a[4]))
	G.player.cut = null


func _on_bite(a: Array) -> void:
	G.player.damage(float(a[0]), str(a[1]), a[2])


func _on_ail(a: Array) -> void:
	if G.rules.ff and G.rules.hurt:
		G.player.put(str(a[0]), float(a[1]))


func _on_push(a: Array) -> void:
	if G.rules.ff:
		G.player.shoved(a[0])


func _on_pull(a: Array) -> void:
	if G.rules.ff and G.player.global_position.distance_to(a[0]) < 14 and not G.player.dead:
		G.player.global_position = a[0]


func _on_mend(a: Array) -> void:
	G.player.heal(float(a[0]), false)


func say(t: String) -> void:
	if live:
		t = clean(t)
		tell("chat", [t])
		G.ui.chat_add(nick, t, true)


func clean(t: String) -> String:
	return t.strip_escapes().strip_edges().left(160)


func _on_chat(a: Array) -> void:
	var t := clean(str(a[0]))
	if t != "":
		G.ui.chat_add(pal_name, t, false)
		if pal != null:
			pal.speak(t)


## somebody lost
func fallen(by_friend: bool, cut = null) -> void:
	if live:
		if by_friend:
			score[1] += 1
			G.ui.shout("%s got you" % pal_name, Color("ff8a9a"))
		tell("down", [by_friend, cut])


func _on_down(a: Array) -> void:
	if a.size() > 1 and a[1] is Vector4 and a[1].is_finite() and is_instance_valid(pal):
		if pal.dead:
			pal.split(a[1])
		else:
			pal.cut = a[1]
	if a[0]:
		score[0] += 1
		G.ui.shout("%s is down!" % pal_name, Color("ffd23a"))
		Sfx.ui("legend", -4)
	else:
		G.ui.toast("%s has been composted" % pal_name, Color("ffb0c0"))


func set_rules(r: Dictionary) -> void:
	G.rules = r
	G.rules_set = true
	G.retune()
	tell("rules", [r])


func _on_rules(a: Array) -> void:
	if a[0] is Dictionary and a[0].has("ff"):
		G.rules = a[0]
		G.rules_set = true
		G.retune()
		G.ui.toast("%s changed the rules" % pal_name, Color("ffe0a0"), "pickup")
		if G.ui.open == "sandbox":
			G.ui.show_panel("sandbox")


# ------------------------------------------------------------ creatures
func _id() -> int:
	next_id += 1
	return next_id + (1000000000 if client else 0)


## a new creature: tell the other side about it once it has its final shape
func born(c) -> void:
	if live and not building:
		c.nid = _id()
		mobs[c.nid] = c
		fresh.append(c)


func _rec(c) -> Dictionary:
	var st := {}
	for k in c.st:
		if c.st[k] > G.now:
			st[k] = c.st[k] - G.now
	return {"n": c.nid, "k": c.kind, "p": c.global_position, "ry": c.rotation.y, "v": c.vel, "air": c.air, "tm": 1 if c.team == 3 else c.team, "ow": _owner_out(c), "s": c.mk[0], "ti": c.mk[1], "hp": c.hp, "mx": c.maxhp, "el": c.elite, "b": c.boss, "g": c.guard.get_meta("id") if c.guard else "", "life": c.life, "prop": c.prop, "ph": c.phase, "id": c.get_meta("id", ""), "post": c.post, "keep": c.keep, "fr": c.friend, "sl": c.get("asleep") == true, "st": st}


func _owner_out(c) -> int:
	return 0 if c.own_ == 0 else (1 if (c.own_ == me) != client else 2)


func _owner_in(o: int) -> int:
	return 0 if o == 0 else (me if (o == 1) != client else other)


func _on_born(a: Array) -> void:
	building = true
	for q in a:
		if mobs.has(q.n) or not load("res://scripts/creature.gd").K.has(q.k):
			continue
		var c = load("res://scripts/creature.gd").make(q.k)
		c.nid = q.n
		c.own_ = _owner_in(q.ow)
		c.team = side_of(c.own_) if q.tm == 1 else q.tm
		c.elite = q.el
		c.boss = q.b
		if q.get("sl", false):
			c.asleep = true
		for h in G.world.hearts:
			if h.get_meta("id") == q.g:
				c.guard = h
		c.life = q.life
		c.prop = q.prop
		c.home = q.p
		G.main.mobs.add_child(c)
		c.global_position = q.p
		c.setup(q.k, q.s, q.ti, 1)
		c.maxhp = q.mx
		c.hp = q.hp
		c.rotation.y = q.ry
		c.vel = q.v
		c.air = q.air
		c.phase = q.ph
		c.keep = q.keep
		c.friend = q.fr
		for k in q.st:
			c.st[k] = G.now + float(q.st[k])
		if q.id != "" and G.life.FOLK.has(q.id):
			var F: Array = G.life.FOLK[q.id]
			c.post = q.post
			c.el = F[2]
			c.nm = F[0]
			c.set_meta("id", q.id)
			c.dress_up(F[3])
			G.life.folk[q.id] = c
		if q.b and client and not q.get("sl", false):
			G.ui.boss(c)
		if q.b and client and q.k == "dragon":
			G.ui.banner("Cindermaw, the Old Flame", "It would like its mountain back", Color("ff8a5a"))
			Sfx.ui("roar", 2, .7)
		c.settle_in()
		mobs[c.nid] = c
	building = false


## it left without dying
func left(c) -> void:
	if live and not client and c.nid != 0 and mobs.has(c.nid):
		mobs.erase(c.nid)
		tell("gone", [c.nid])


func _on_gone(a: Array) -> void:
	var c = who(int(a[0]))
	mobs.erase(int(a[0]))
	if c != null and client:
		G.creatures.erase(c)
		c.queue_free()


func _on_die(a: Array) -> void:
	var c = who(int(a[0]))
	mobs.erase(int(a[0]))
	if c != null and client:
		c.by = _owner_in(int(a[3])) if int(a[3]) > 0 else int(a[3])
		c.venom = 0
		c.cut = a[4]
		c.cut_t = G.now
		c.die(float(a[1]), str(a[2]))


func tell_die(c, n: float, el: String) -> void:
	if live and not client:
		mobs.erase(c.nid)
		tell("die", [c.nid, n, el, c.by if c.by <= 0 else (1 if c.by == me else 2), c.cut])


func _on_hurt(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client:
		for s in a[5]:
			if s == "venom":
				c.venom = 0
			c.st.erase(s)
		c.cut = a[6]
		c.cut_t = G.now
		c.take(float(a[1]), str(a[2]), str(a[4]), a[3], other)


func _on_put(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client:
		c.put(str(a[1]), float(a[2]))


func _on_shove(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client:
		c.vel = a[1]
		if a[1].y > 2 or a[1].length() > 18:
			c.air = true
		if a[1].length() > 20:
			c.st.erase("float")


func _on_place(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client:
		c.global_position = a[1]


func _on_poly(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null:
		c.poly_(float(a[1]))


func _on_tame(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null:
		c.tamed(float(a[1]), other)


func _on_fade(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client:
		c.life = .1


func _on_caught(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null:
		mobs.erase(c.nid)
		G.creatures.erase(c)
		G.fx.burst(c.mid(), "light", 16, 3, .2, .7, 2)
		c.dead = true
		c.queue_free()


## a creature swings, breathes or throws, so both screens show it
func act(c, what: String, a := []) -> void:
	if live and not client:
		tell("act", [c.nid, what, name_of(c.tgt), a])


func _on_act(a: Array) -> void:
	var c = who(int(a[0]))
	if c == null or not client:
		return
	c.tgt = who(int(a[2]))
	match a[1]:
		"wind": c.windup()
		"attack":
			if c.tgt != null:
				var to: Vector3 = c.tgt.global_position - c.global_position
				c._attack(to, Vector2(to.x, to.z).length())
				c.atk = 1.0
		"angry": c.growl()
		"move": c.move(str(a[3][0]), a[3][1], int(a[3][2]))
		"bit": c.atk = 1.0
		"land": c.land(a[3][0])
		"text": G.fx.text(c.mid() + Vector3(0, c.hgt + .7, 0), str(a[3][0]), a[3][1], 1.5)


func _send_mobs() -> void:
	if pal == null:
		return
	var b := StreamPeerBuffer.new()
	var n := 0
	var o: Vector3 = pal.global_position
	for c in G.creatures:
		if c.kind == "player" or c.dead or c.nid == 0 or c.global_position.distance_squared_to(o) > 24000.0 and not c.boss:
			continue
		var bits := 0
		for i in ST.size():
			if c.has(ST[i]):
				bits |= 1 << i
		b.put_32(c.nid)
		b.put_float(c.global_position.x); b.put_float(c.global_position.y); b.put_float(c.global_position.z)
		b.put_half(c.vel.x); b.put_half(c.vel.y); b.put_half(c.vel.z)
		b.put_half(c.rotation.y); b.put_half(c.rotation.x)
		b.put_float(c.hp)
		b.put_u8(int(clampf(c.wind, 0, 1) * 255))
		b.put_u8(mini(c.venom, 20))
		b.put_u8((1 if c.team == 3 else c.team) + _owner_out(c) * 4 + int(c.air) * 16 + int(c.scared > c.t) * 32)
		b.put_u32(bits)
		n += 1
		if n >= 30:
			_mobs.rpc_id(other, b.data_array)
			b = StreamPeerBuffer.new()
			n = 0
	if n > 0:
		_mobs.rpc_id(other, b.data_array)


@rpc("any_peer", "call_remote", "unreliable_ordered", 3)
func _mobs(d: PackedByteArray) -> void:
	if not client:
		return
	var b := StreamPeerBuffer.new()
	b.data_array = d
	while b.get_available_bytes() >= 37:
		var id := b.get_32()
		var p := Vector3(b.get_float(), b.get_float(), b.get_float())
		var v := Vector3(b.get_half(), b.get_half(), b.get_half())
		var ry := b.get_half()
		var rx := b.get_half()
		var hp := b.get_float()
		var wind := b.get_u8() / 255.0
		var venom := b.get_u8()
		var fl := b.get_u8()
		var bits := b.get_u32()
		var c = who(id)
		if c == null or c.kind == "player":
			continue
		var ow := _owner_in((fl >> 2) & 3)
		c.own_ = ow
		c.team = side_of(ow) if (fl & 3) == 1 else (fl & 3)
		c.hear(p, v, Vector2(rx, ry), hp, wind, venom, (fl & 16) > 0, (fl & 32) > 0, bits)


# ------------------------------------------------------------ the land
## runs a change here and passes it on, unless it is only a part of a bigger one
func op(w: int, fn: String, a: Array):
	note(w, fn, a)
	depth += 1
	var r = [G.terrain, G.world, G.world.fire if G.world else null][w].callv(fn, a)
	depth -= 1
	return r


func note(w: int, fn: String, a: Array, always := false) -> void:
	if live and (always or depth == 0 and not applying):
		ops.append([w, fn, a])
		if w == 0 and fn != "daub_":
			dig_me = clock


func _on_ops(a: Array) -> void:
	if int(a[0]) != epoch:   # meant for land that has been put back since
		return
	applying = true
	for q in a[1]:
		var w := int(q[0])
		if w == 0 and q[1] != "daub_":
			dig_pal = clock
		if w >= 0 and w < 3 and q[1] in OPS[w]:
			[G.terrain, G.world, G.world.fire][w].callv(q[1], q[2])
	applying = false


## a piece of a house came off
func broke(b: int, i: int) -> void:
	if live and not applying:
		broken.append(b)
		broken.append(i)


func _send_things() -> void:
	var off := PackedInt32Array()
	var burnt := []
	var late := []
	for e in G.world.props:
		if e.id >= G.world.first_n:
			if e.on:
				late.append([e.k, e.p, e.s, e.ry, e.id])
		elif not e.on:
			off.append(e.id)
		elif e.get("ch", 0.0) > .1:
			burnt.append([e.id, e.ch])
	tell("props", [off, burnt, late])
	var l := []
	for b in G.world.B.list:
		if b.alive < b.pc.size() or b.pc.any(func(z): return z.ch > .1):
			var on := PackedByteArray()
			for q in b.pc:
				on.append((1 if q.on else 0) + int(clampf(q.ch, 0, 1) * 100) * 2)
			l.append([b.n, on])
	if l.size() > 0:
		tell("homes", l)


func _on_props(a: Array) -> void:
	if client:
		G.world.catch_up(a[0], a[1], a[2])


func _on_homes(a: Array) -> void:
	if client:
		for q in a:
			G.world.B.catch_up(int(q[0]), q[1])


func _on_tile(a: Array) -> void:
	if client:
		G.terrain.tile_in(int(a[0]), a[1])


func _on_day(a: Array) -> void:
	if client:
		G.day = int(a[0])
		own_day += 1
		G.main.dawn()


func _on_moon(a: Array) -> void:
	if a.size() == 1 and a[0] is Vector3 and a[0].is_finite() and a[0].length() > .1:
		G.main.sky.smash(a[0])


func _on_cleanse(a: Array) -> void:
	for h in G.world.hearts:
		if h.get_meta("id") == a[0] and h.visible:
			G.main.cleanse_(h)


func _on_saga(a: Array) -> void:
	G.main.saga._on_net(a)


func _on_camp(a: Array) -> void:
	G.life.camp_done(int(a[0]), a[1])


func _on_news(a: Array) -> void:
	G.ui.banner(str(a[0]), str(a[1]), a[2])


## sandbox button: put everything back, on both computers
func reset_land() -> void:
	_flush()
	epoch += 1
	tell("reset", [epoch])
	_put_back()


func _put_back() -> void:
	applying = true
	G.main.reset_world()
	applying = false
	ops.clear(); broken.clear(); tiles.clear()
	G.terrain.stir.clear()


func _on_reset(a: Array) -> void:
	epoch = int(a[0])
	_put_back()
	G.ui.toast("%s put the land back" % pal_name, Color("a8fff0"))
