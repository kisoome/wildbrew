extends Node
## Up to eight games, one world, joined directly by address (made for Radmin VPN, works on any network).
## Who decides what: the caster decides what a spell hits, everyone looks after their own health,
## and whoever hosts runs the creatures, the fire and the clock. Changes to the land are sent as they happen.
const PORT := 24680
const VER := 21
const MOST := 8          # players in one world, the host included
const RATE := 1.0 / 30.0
const ST := ["burn", "chill", "frozen", "wet", "shock", "stag", "root", "dazzle", "curse", "mark", "sunder", "bleed", "heavy", "slow", "float", "bubble", "gold", "dance", "shrink", "poly", "charm", "redmoon"]
## the only things a friend's computer may ask this one to do to the world
const OPS := [
	["crater_", "impact_", "stamp_", "raise_", "carve_", "lift_", "daub_", "heal_", "dice_", "bore_", "cut_", "pour_", "slice_", "slit_", "settle_"],
	["hurt_", "storey_", "fell_id", "vanish_id", "regrow_id", "regrow_all", "rebuild_", "gem_", "plant_id", "pieces", "wipe_"],
	["spark", "douse_", "cell_in", "ignite_in", "build_in", "out_in"],
]
const EV := ["hello", "welcome", "bye", "tile", "props", "homes", "born", "gone", "die", "hurt", "put", "shove", "place", "poly", "tame", "fade", "act", "ops", "many", "spell", "cast", "swing", "drink", "hit", "bite", "ail", "push", "pull", "mend", "down", "rules", "look", "day", "cleanse", "camp", "reset", "caught", "news", "ready", "chat", "saga", "moon", "join", "duel", "ward", "kin", "clash", "grudge", "riddle", "riddles", "sky", "slide", "pot", "limb", "grip", "ungrip", "wriggle", "tether"]
signal told(text: String, bad: bool)
var port := PORT
var hosting := false     # the door is open
var live := false        # somebody is here
var client := false      # and this is their world, not yours
var joining := false
var me := 1
var pals := {}           # everybody else: their number -> {id, name, node, shape, gmag, gleg, spells, tiles, sh, sh_d, sh_f}
var from := 0            # who sent the word that is being read right now
var joins := 0           # how many have ever come in: the numbers a guest gives to new things start from this
# the first of them, for places where one is enough
var other: int:
	get:
		return pals.keys()[0] if pals.size() > 0 else 0
var pal:                 # as you see them
	get:
		return pals.values()[0].node if pals.size() > 0 else null
var rival:               # as your spells see them
	get:
		return pals.values()[0].shape if pals.size() > 0 else null
var gmag:                # the magic that replays theirs
	get:
		return pals.values()[0].gmag if pals.size() > 0 else null
var pal_name: String:
	get:
		return pals.values()[0].name if pals.size() > 0 else "Friend"
var still_t
var still_w
var nick := "Wizard"
var last_ip := ""
var called := ""         # what the host calls you, when somebody else had your name first
var score := {}          # number -> [others taken down, times down]
var won := 0             # duels won, ever
var waves := 0           # and how many waves you have stood through in one go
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
var dig_t := -9.0
var dig_by := 0
var clash := false
var aim_t := -99.0       # when one of you last aimed at the other
var hits := 0
var known := {}          # spells the others have been told about
var st_t := 0.0
var sn_t := 0.0
var op_t := 0.0
var own_day := 1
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
			won = int(d.get("won", 0))
			waves = int(d.get("waves", 0))


func remember() -> void:
	if G.test or G.shot:
		return
	var f := FileAccess.open("user://net.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"name": nick, "ip": last_ip, "won": won, "waves": waves}))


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
	var e := p.create_server(port, MOST - 1)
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
	if G.duel and G.duel.on:   # your own bag and book back, whatever happened
		G.duel.home(false)
	live = false
	joining = false
	hosting = false
	for id in pals.keys():
		_drop_pal(id)
	client = false
	me = 1
	joins = 0
	score.clear()
	ops.clear(); broken.clear(); pend.clear(); fresh.clear(); known.clear(); mobs.clear()
	if had and multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null


func _fail(t: String) -> void:
	stop()
	told.emit(t, true)


func _knock() -> void:
	_ev.rpc_id(1, "hello", [VER, nick, G.look])


func _left(id: int) -> void:
	if not pals.has(id):
		return
	var n: String = pals[id].name
	if not client:
		for c in G.creatures.duplicate():
			if c.own_ == id:
				c.life = .1
	_drop_pal(id)
	live = client or pals.size() > 0
	G.retune()
	if G.main and G.main.playing:
		G.ui.toast("%s left%s" % [n, "" if client else ". The door is still open"], Color("ffd0a0"), "deny")
	G.duel.gone(id)


func _lost() -> void:
	var was := live
	var n := pal_name
	if was and not G.duel.on:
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
	var id := from
	if client or pals.has(id):
		return
	var no := ""
	if int(a[0]) != VER:
		no = "Your copies of the game are different versions. Everyone needs the newest Wildbrew."
	elif not G.main.playing:
		no = "The host is still in the menu. Try again in a moment."
	elif G.duel.on:
		no = "They are in the middle of a duel. Try again when it is over."
	elif pals.size() >= MOST - 1:
		no = "This world is full: %d players is the most." % MOST
	if no != "":
		_ev.rpc_id(id, "bye", [no])
		return
	_flush()
	var first := pals.is_empty()
	joins += 1
	var nm := _named(str(a[1]))
	var look: Dictionary = a[2] if a[2] is Dictionary else {}
	tell("join", [id, nm, look])
	var here := []
	for i in pals:
		here.append([i, pals[i].name, pals[i].node.looks])
	live = true
	_make_pal(id, nm, look)
	known.clear()
	if G.sandbox and not G.rules_set and not G.duel.lobby:   # you came here to fight, didn't you
		G.rules.hurt = true
	tell_to(id, "welcome", [VER, nick, G.look, G.sandbox, G.rules, G.day, G.day_t, G.main.world_hearts(), G.player.global_position, epoch, G.main.saga.lit.keys(), G.main.sky.moon_dead, joins, here, score, nm, G.duel.lobby])
	G.terrain.slabs.hurry()
	pals[id].tiles = G.terrain.mod.keys()
	_send_things(id)
	var lines: Array = G.terrain.slabs.seams.filter(func(q): return not q.K.has("lift"))
	if lines.size() > 0:
		tell_to(id, "ops", [epoch, lines.map(func(q): return [0, "slit_", [G.terrain.slabs.Line.pack(q.K), q.mid]])])
	var l := []
	if first:
		mobs.clear()
	for c in G.creatures:
		if c.kind != "player" and not c.dead:
			if first or not mobs.has(c.nid):
				c.nid = _id()
				mobs[c.nid] = c
			l.append(_rec(c))
			if l.size() >= 12:
				tell_to(id, "born", l)
				l = []
	if l.size() > 0:
		tell_to(id, "born", l)
	tell_to(id, "ready", [])
	G.retune()
	G.ui.banner("%s is here" % nm, "%d of you now" % (pals.size() + 1) if pals.size() > 1 else ("Friendly fire is %s" % ("on. Mind your aim, or don't" if G.rules.ff else "off")), Color("ffb0d8"))
	Sfx.ui("discover", -3)


## nobody shares a name
func _named(n: String) -> String:
	n = n.strip_escapes().strip_edges().left(16)
	if n == "":
		n = "Wizard"
	var used := [nick]
	for i in pals:
		used.append(pals[i].name)
	var o := n
	var k := 2
	while o in used:
		o = "%s %d" % [n.left(13), k]
		k += 1
	return o


func _on_welcome(a: Array) -> void:
	if live or not joining or from != 1:
		return
	joining = false
	client = true
	live = true
	me = multiplayer.get_unique_id()
	info = {"sandbox": a[3], "day": a[5], "day_t": a[6], "hearts": a[7], "at": a[8], "seals": a[10], "lobby": a[16]}
	G.rules = a[4]
	epoch = int(a[9])
	joins = int(a[12])
	next_id = 1
	G.main.begin("join")
	G.main.sky.lost(a[11] == true)
	_make_pal(1, str(a[1]), a[2])
	for q in a[13]:
		_make_pal(int(q[0]), str(q[1]), q[2])
	score = a[14]
	called = str(a[15])
	G.retune()


## somebody else walked in
func _on_join(a: Array) -> void:
	if from != 1 or not client or int(a[0]) == me:
		return
	_make_pal(int(a[0]), str(a[1]), a[2])
	known.clear()
	G.retune()
	G.ui.toast("%s is here too" % pals[int(a[0])].name, Color("ffb0d8"), "pickup")


func _on_ready(_a: Array) -> void:
	G.ui.banner("%s's world" % pal_name, "Friendly fire is %s" % ("on. Mind your aim, or don't" if G.rules.ff else "off"), Color("ffb0d8"))
	Sfx.ui("discover", -3)


func _make_pal(id: int, n: String, look) -> void:
	_drop_pal(id)
	war_t = -99.0
	var q := {"id": id, "name": n.left(16) if n.strip_edges() != "" else "Friend", "spells": {}, "tiles": [], "sh": [], "sh_d": {}, "sh_f": -1}
	var node = load("res://scripts/friend.gd").new()
	node.id = id
	node.called = q.name
	node.looks = look if look is Dictionary else {}
	q["node"] = node
	q["gmag"] = load("res://scripts/magic.gd").new()
	q["gleg"] = load("res://scripts/gear.gd").new()
	for z in [q.gmag, q.gleg]:
		z.ghost = true
		z.actor = node
		z.mag = q.gmag
		z.legs = q.gleg
		z.still_t = still_t
		z.still_w = still_w
	G.main.add_child(q.gmag)
	G.main.add_child(q.gleg)
	node.mg = q.gmag
	node.lg = q.gleg
	G.main.add_child(node)
	node.global_position = G.terrain.at(Vector3(2.5, 0, 7))
	node.setup()
	G.player.cam.current = true
	q["shape"] = load("res://scripts/rival.gd").new()
	q.shape.n = node
	q.shape.friend = false
	G.creatures.append(q.shape)
	pals[id] = q
	if not score.has(id):
		score[id] = [0, 0]
	if not score.has(me):
		score[me] = [0, 0]


func _drop_pal(id: int) -> void:
	if not pals.has(id):
		return
	var q: Dictionary = pals[id]
	pals.erase(id)
	score.erase(id)
	pend.erase(id)
	if G.ui != null and pals.is_empty():
		G.ui.chat_clear()
	G.creatures.erase(q.shape)
	for z in [q.node, q.gmag, q.gleg]:
		if is_instance_valid(z):
			z.queue_free()


# ------------------------------------------------------------ who is who
## everyone with a hat: you, and whoever else is here
func folk() -> Array:
	return [G.player] + pals.values().map(func(q): return q.shape)


func near_folk(p: Vector3):
	var best = null
	for c in folk():
		if not c.dead and (best == null or c.global_position.distance_squared_to(p) < best.global_position.distance_squared_to(p)):
			best = c
	return best if best != null else G.player


## how far p is from the closest player
func gap(p: Vector3) -> float:
	var d: float = G.player.global_position.distance_to(p)
	for i in pals:
		d = minf(d, pals[i].node.global_position.distance_to(p))
	return d


## how a pet looks from here: 1 on your side, 3 on somebody else's while you may hurt each other
func side_of(owner_: int) -> int:
	return 1 if owner_ in [0, me] or not G.rules.ff else 3


func lead_of(id: int):
	return pals[id].shape if pals.has(id) else G.player


func lead(c):
	return pals[c.own_].shape if pals.has(c.own_) else G.player


## how strong a player's magic is
func pw(id: int) -> float:
	return pals[id].node.pw if pals.has(id) else G.power()


func name_by(id: int) -> String:
	if id == me:
		return called if client and called != "" else nick
	return pals[id].name if pals.has(id) else "Somebody"


## true while you have been trading blows with somebody
## (asked about one target: being aimed at is reason enough for a spell to home in)
func at_war(c = null) -> bool:
	return live and G.rules.ff and (clock - war_t < 25.0 or c != null and clock - aim_t < 12.0)


func _war() -> void:
	war_t = clock


## a creature number or a player, in a form every computer understands
func name_of(c) -> int:
	if c == null or not is_instance_valid(c):
		return 0
	if c.kind == "player":
		return -me if c == G.player else -c.n.id
	return c.nid


func who(i: int):
	if i < 0:
		return G.player if i == -me else (pals[-i].shape if pals.has(-i) else null)
	var c = mobs.get(i)
	return c if c != null and is_instance_valid(c) and not c.dead else null


## who each player is in a fight with: the last one they hit, or that hit them. Their shadows want to know
var grudges := {}
var gr_t := 0.0


func angered(c, id := 0) -> void:
	if c == null or not is_instance_valid(c) or c == G.player and id == 0 or c.kind == "clone":
		return
	if id == 0 and client:
		if clock - gr_t > .4:
			gr_t = clock
			tell_to(1, "grudge", [name_of(c)])
		return
	grudges[id if id != 0 else me] = [c, clock]


func _on_grudge(a: Array) -> void:
	if not client:
		angered(who(int(a[0])), from)


func grudge(id: int):
	var q = grudges.get(id if id != 0 else me)
	if q == null or clock - q[1] > 9.0 or not is_instance_valid(q[0]) or q[0].dead:
		return null
	return q[0]


## what a friend's replayed spells see
func shades(a) -> Array:
	if not pals.has(a.id):
		return []
	var Q: Dictionary = pals[a.id]
	var f := Engine.get_process_frames()
	if f == Q.sh_f:
		return Q.sh
	Q.sh_f = f
	var sh := []
	var sh_d: Dictionary = Q.sh_d
	for c in [G.player] + G.creatures:
		if c == Q.shape or not is_instance_valid(c) or c.dead:
			continue
		var tm: int = c.team
		if c.kind == "player" or tm in [1, 3]:
			if c.kind in G.NPC:
				tm = 1
			elif not G.rules.ff or c.kind != "player" and c.own_ in [0, a.id]:
				continue
			else:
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
	Q.sh = sh
	return sh


## a creature hurts someone
func bite(c, n: float, el := "", push := Vector3.ZERO, src = null) -> void:
	if client and c != G.player:
		return
	var pet: bool = src != null and is_instance_valid(src) and src.team in [1, 3] and not src.kind in G.NPC
	if c.kind != "player":
		G.by = src.own_ if pet and src.own_ != 0 else -1
		c.damage(n, el, push)
		G.by = 0
	elif c == G.player:
		if pet:
			c.foe = src.own_
			c.struck(n, el, push, "", false)
		else:
			angered(src)
			c.damage(n, el, push)
	elif pet:
		tell_to(c.n.id, "hit", [n, el, push, "", false, src.own_])
	else:
		tell_to(c.n.id, "bite", [n, el, push])
		angered(src, c.n.id)


## spells are priced for golems. Between wizards everything is squeezed so a duel lasts more than one hit.
func soften(n: float, m: float) -> float:
	return m * .55 * (1.0 - exp(-n / (m * 1.1))) * float(G.rules.duel)


# ------------------------------------------------------------ talking
@rpc("any_peer", "call_remote", "reliable", 1)
func _ev(k: String, a: Array) -> void:
	from = multiplayer.get_remote_sender_id()
	if k in EV and (pals.has(from) or k in ["hello", "welcome", "bye"]):
		if G.luna != null and G.luna.on and not k in ["ops", "tile", "welcome"]:      # there are many of every place up there. The one next to you, please
			a = G.luna.nearest(a)
		call("_on_" + k, a)


## to everyone
func tell(k: String, a: Array) -> void:
	if live:
		for id in pals:
			_ev.rpc_id(id, k, a)


func tell_to(id: int, k: String, a: Array) -> void:
	if live and pals.has(id):
		_ev.rpc_id(id, k, a)


## for things that would otherwise be said sixty times a second. to: one player, or 0 for the host
func later(key: String, k: String, a: Array, to := 0) -> void:
	if live:
		var id := to if to != 0 else 1
		if not pend.has(id):
			pend[id] = {}
		pend[id][key] = [k, a]


func _on_many(a: Array) -> void:
	for q in a:
		if q[0] in EV and not q[0] in ["many", "hello", "welcome", "bye"]:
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
	for id in pals:
		var tiles: Array = pals[id].tiles
		if tiles.size() > 0 and ops.size() > 0:   # what is on its way must not be done twice there
			_flush()
		for i in mini(3, tiles.size()):
			var k: int = tiles.pop_back()
			tell_to(id, "tile", [k, G.terrain.tile_out(k)])
	op_t -= dt
	if op_t <= 0:
		op_t = .05
		_flush()
		if not client:
			_mend_land()
		for id in pend:
			tell_to(id, "many", pend[id].values())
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


## when two of you dig in the same moment the order can differ, so the host sends those spots again
func _dug(by_: int) -> void:
	if dig_by != by_ and clock - dig_t < 1.5:
		clash = true
	dig_by = by_
	dig_t = clock


func _mend_land() -> void:
	if clock - dig_t > 1.5 and G.terrain.stir.size() > 0:
		if clash:
			for id in pals:
				for k in G.terrain.stir:
					if not pals[id].tiles.has(k):
						pals[id].tiles.append(k)
		clash = false
		G.terrain.stir.clear()


# ------------------------------------------------------------ all of you
@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func _me(a: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if live and pals.has(id) and a.size() >= 22:
		pals[id].node.take(a)
		if client:
			if id == 1 and absf(wrapf(float(a[19]) - G.day_t, -.5, .5)) > .0015:
				G.day_t = a[19]
		else:
			var c = who(int(a[20]))
			if c != null and c.kind in ["wizard", "local"]:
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
	var word := [p.global_position, p.vel, p.yaw, p.pitch, p.aim, p.hp, G.max_hp(), int(p.dead) + int(p.air) * 2 + int(G.ui.open != "") * 4 + int(p.ghost_t > .22) * 8 + int(G.ui.typing) * 16 + int(p.wall_on) * 32, beam, G.main.legends.hold.get("id", ""), on.call(p.states, G.now), on.call(p.buffs, G.now), on.call(p.sides, G.now), on.call(p.st, p.t), p.size, p.qs, p.glide, p.shield, G.power(), G.day_t, chat, p.wn, p.steed.share(), p.steed.dy]
	for id in pals:
		_me.rpc_id(id, word)


## a spell is described once, and named after that
func know(s: Dictionary) -> void:
	if live and known.get(s.id, 0.0) != s.dmg:
		known[s.id] = s.dmg
		tell("spell", [s])


func _on_spell(a: Array) -> void:
	if a[0] is Dictionary and a[0].has("id"):
		pals[from].spells[a[0].id] = a[0]


func cast(s: Dictionary, from: Vector3, aim: Vector3, sd: int) -> void:
	if live:
		know(s)
		for i in pals:
			if aim.distance_to(pals[i].node.mid()) < 5.0:
				aim_t = clock
		tell("cast", [s.id, from, aim, sd, s.el])


func _on_cast(a: Array) -> void:
	var q: Dictionary = pals[from]
	if q.spells.has(a[0]) and (not q.node.away() or q.spells[a[0]].get("leg", "") == "moon"):      # (that one concerns both places)
		if a[2].distance_to(G.player.mid()) < 5.0:
			aim_t = clock
		q.node.replay(q.spells[a[0]], a[1], a[2], int(a[3]), str(a[4]))
		G.main.legends.ape(q.node, q.spells[a[0]])


func _on_kin(a: Array) -> void:
	if a.size() > 1 and a[0] is String and a[1] is Vector3:
		pals[from].node.kin.heard(a)


func _on_clash(a: Array) -> void:
	G.main.clash.heard(from, a)


func _on_swing(_a: Array) -> void:
	if pals[from].node.away():
		return
	pals[from].node.swing()
	G.main.legends.ape_swing(pals[from].node)


func _on_drink(a: Array) -> void:
	if a[0] is Dictionary:
		pals[from].node.sip(a[0])


func _on_look(a: Array) -> void:
	if a[0] is Dictionary:
		pals[from].node.looks = a[0]
		pals[from].node.restyle()


## your friend's magic, or their pet, reached you
func _on_hit(a: Array) -> void:
	_war()
	hits += 1
	G.player.foe = int(a[5]) if a.size() > 5 and a[5] is int and a[5] != 0 else from   # their pets fight for them
	G.player.cut = a[6] if a.size() > 6 and a[6] is Vector4 and a[6].is_finite() else null
	G.player.struck(float(a[0]), str(a[1]), a[2], str(a[3]), bool(a[4]))
	G.player.cut = null


func _on_bite(a: Array) -> void:
	G.player.damage(float(a[0]), str(a[1]), a[2])


func _on_ail(a: Array) -> void:
	if G.rules.ff and G.rules.hurt:
		G.player.put(str(a[0]), float(a[1]))


func _on_ward(a: Array) -> void:
	pals[from].node.ward_hit(a[1], float(a[0]))


func _on_push(a: Array) -> void:
	if G.rules.ff:
		G.player.shoved(a[0])


func _on_pull(a: Array) -> void:
	if G.rules.ff and G.player.global_position.distance_to(a[0]) < 14 and not G.player.dead and not G.player.warded(0.0, Vector3.ZERO):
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
		G.ui.chat_add(pals[from].name, t, false)
		pals[from].node.speak(t)


## somebody lost. by_: the player who did it, or 0
func fallen(by_: int, cut = null) -> void:
	if live:
		_count(by_, me)
		if by_ != 0:
			G.ui.shout("%s got you" % name_by(by_), Color("ff8a9a"))
		tell("down", [by_, cut])


func _count(by_: int, whom: int) -> void:
	if score.has(by_) and by_ != whom:
		score[by_][0] += 1
	if score.has(whom):
		score[whom][1] += 1


func _on_down(a: Array) -> void:
	var node = pals[from].node
	if a.size() > 1 and a[1] is Vector4 and a[1].is_finite() and is_instance_valid(node):
		if node.dead:
			node.split(a[1])
		else:
			node.cut = a[1]
	var by_ := int(a[0])
	_count(by_, from)
	if by_ == me:
		G.ui.shout("You got %s" % pals[from].name, Color("ffd23a"))
		Sfx.ui("legend", -4)
	elif by_ != 0:
		G.ui.shout("%s got %s" % [name_by(by_), pals[from].name], Color("ffd8f0"))
	else:
		G.ui.toast("%s has been composted" % pals[from].name, Color("ffb0c0"))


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
		G.ui.toast("%s changed the rules" % pals[from].name, Color("ffe0a0"), "pickup")
		if G.ui.open == "sandbox":
			G.ui.show_panel("sandbox")


# ------------------------------------------------------------ creatures
func _id() -> int:
	next_id += 1
	return next_id + (joins * 50000000 if client else 0)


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
	return {"n": c.nid, "k": c.kind, "p": c.global_position, "ry": c.rotation.y, "v": c.vel, "air": c.air, "tm": 1 if c.team == 3 else c.team, "ow": c.own_, "s": c.mk[0], "ti": c.mk[1], "hp": c.hp, "mx": c.maxhp, "el": c.elite, "b": c.boss, "g": c.guard.get_meta("id") if c.guard else "", "life": c.life, "prop": c.prop, "ph": c.phase, "id": c.get_meta("id", ""), "post": c.post, "keep": c.keep, "fr": c.friend, "sl": c.get("asleep") == true, "st": st}


func _on_born(a: Array) -> void:
	building = true
	for q in a:
		if mobs.has(q.n) or not load("res://scripts/creature.gd").K.has(q.k):
			continue
		var c = load("res://scripts/creature.gd").make(q.k)
		c.nid = q.n
		c.own_ = int(q.ow)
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
		if q.k == "clone":      # (made up its mind before it knew who it was)
			c._decide()
			if c.golden and c.flies:
				c.wear.gild = true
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
		elif q.k == "local":
			c.post = q.post
			c.dress(q.id)
		elif q.k == "trader":
			c.dress(q.id)
			G.main.saga.men[q.id] = c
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
		c.by = int(a[3])
		c.venom = 0
		c.cut = a[4]
		c.cut_t = G.now
		c.die(float(a[1]), str(a[2]))


func tell_die(c, n: float, el: String) -> void:
	if live and not client:
		mobs.erase(c.nid)
		tell("die", [c.nid, n, el, c.by, c.cut])


func _on_hurt(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client:
		for s in a[5]:
			if s == "venom":
				c.venom = 0
			c.st.erase(s)
		c.cut = a[6]
		c.cut_t = G.now
		c.deed = int(a[7]) if a.size() > 7 else -1
		c.take(float(a[1]), str(a[2]), str(a[4]), a[3], from)


func _on_limb(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client and c.has_method("_limb"):
		c._limb(str(a[1]), float(a[2]))


func _on_tether(a: Array) -> void:
	if not client and a.size() == 3 and a[0] is Vector3 and a[0].is_finite():
		load("res://scripts/steed.gd").tie(a[0], int(a[1]), float(a[2]))


func _on_grip(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and client and c.has_method("nape"):
		G.player.grip = [c, str(a[1]), 0.0]


func _on_ungrip(_a: Array) -> void:
	if client:
		G.player.grip = null


func _on_wriggle(a: Array) -> void:
	var c = who(int(a[0]))
	if c != null and not client and c.has_method("free_"):
		c.free_(pals[from].shape)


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
		c.tamed(float(a[1]), from)


func _on_fade(a: Array) -> void:
	if int(a[0]) == -1:
		if not client:
			G.main.horde.dismiss(from)
		return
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
		"mad":
			c.mad[int(a[3][0])] = G.now + float(a[3][1])
			G.life.crowd.hush(c)
		"say": c.say(str(a[3][0]), 2.6)
		"move": c.move(str(a[3][0]), a[3][1], int(a[3][2]))
		"bit": c.atk = 1.0
		"land": c.land(a[3][0])
		"text": G.fx.text(c.mid() + Vector3(0, c.hgt + .7, 0), str(a[3][0]), a[3][1], 1.5)


func _send_mobs() -> void:
	for id in pals:
		_send_mobs_to(id, pals[id].node.global_position)


const CROWD := 90        # clones in one go, when there are more of them than that
var turns := {}


func _send_mobs_to(id: int, o: Vector3) -> void:
	var b := StreamPeerBuffer.new()
	var n := 0
	var all: Array = G.creatures
	var turn: int = turns.get(id, 0)
	var left := CROWD
	if G.main.horde.all.size() > CROWD:      # so many of somebody that they have to take turns: those who changed what they are doing, and nobody forgotten
		all = all.filter(func(q): return q.kind != "clone")
		var H: Array = G.main.horde.all
		var i := 0
		while i < H.size() and left > 0:
			var c = H[(turn + i) % H.size()]
			i += 1
			var was: Array = c.told_.get(id, [-9.0, Vector3.INF, Vector3.ZERO, 0.0])
			if clock - was[0] > 2.2 or c.global_position.distance_squared_to(was[1] + was[2] * minf(clock - was[0], 1.2)) > .05 or c.hp != was[3] or c.st.size() > 0:
				c.told_[id] = [clock, c.global_position, c.vel, c.hp]
				all.append(c)
				left -= 1
		turns[id] = (turn + i) % H.size()
	for c in all:
		if c.kind == "player" or c.dead or c.nid == 0 or c.global_position.distance_squared_to(o) > 24000.0 and not c.boss:
			continue
		var bits := 0
		if c.st.size() > 0:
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
		b.put_u8((1 if c.team == 3 else c.team) + int(c.air) * 16 + int(c.scared > c.t) * 32 + int(c.kind == "clone" and c.d.get("fly", 0.0) > 0) * 64)
		b.put_32(c.own_)
		b.put_u32(bits)
		n += 1
		if n >= 28:
			_mobs.rpc_id(id, b.data_array)
			b = StreamPeerBuffer.new()
			n = 0
	if n > 0:
		_mobs.rpc_id(id, b.data_array)


@rpc("any_peer", "call_remote", "unreliable_ordered", 3)
func _mobs(d: PackedByteArray) -> void:
	if not client or multiplayer.get_remote_sender_id() != 1:
		return
	var b := StreamPeerBuffer.new()
	b.data_array = d
	while b.get_available_bytes() >= 41:
		var id := b.get_32()
		var p := Vector3(b.get_float(), b.get_float(), b.get_float())
		var v := Vector3(b.get_half(), b.get_half(), b.get_half())
		var ry := b.get_half()
		var rx := b.get_half()
		var hp := b.get_float()
		var wind := b.get_u8() / 255.0
		var venom := b.get_u8()
		var fl := b.get_u8()
		var ow := b.get_32()
		var bits := b.get_u32()
		var c = who(id)
		if c == null or c.kind == "player":
			continue
		c.own_ = ow
		c.team = side_of(ow) if (fl & 3) == 1 else (fl & 3)
		if c.kind == "clone" and (fl & 64 > 0) != (c.d.get("fly", 0.0) > 0):
			c.d["fly"] = 1.6 if fl & 64 else 0.0
		c.hear(p, v, Vector2(rx, ry), hp, wind, venom, (fl & 16) > 0, (fl & 32) > 0, bits)


# ------------------------------------------------------------ the land
## runs a change here and passes it on, unless it is only a part of a bigger one
func op(w: int, fn: String, a: Array):
	note(w, fn, a)
	depth += 1
	var r = G.terrain.deed(fn, a) if w == 0 else [G.world, G.world.fire if G.world else null][w - 1].callv(fn, a)
	depth -= 1
	return r


func note(w: int, fn: String, a: Array, always := false) -> void:
	if live and (always or depth == 0 and not applying):
		ops.append([w, fn, a])
		if w == 0 and fn != "daub_":
			_dug(me)


func _on_ops(a: Array) -> void:
	if int(a[0]) != epoch:   # meant for land that has been put back since
		return
	applying = true
	for q in a[1]:
		var w := int(q[0])
		if w == 0 and q[1] != "daub_":
			_dug(from)
		if w >= 0 and w < 3 and q[1] in OPS[w]:
			if w == 0:
				G.terrain.deed(q[1], q[2])
			else:
				[G.world, G.world.fire][w - 1].callv(q[1], q[2])
	applying = false


## a piece of a house came off
func broke(b: int, i: int) -> void:
	if live and not applying:
		broken.append(b)
		broken.append(i)


func _on_riddle(a: Array) -> void:
	G.world.riddles.hear(a)


func _on_pot(a: Array) -> void:
	G.world.kettles.hear(a)


func _on_riddles(a: Array) -> void:
	if client:
		G.world.riddles.learn(a)


func _send_things(id: int) -> void:
	tell_to(id, "riddles", G.world.riddles.say())
	tell_to(id, "pot", ["all", G.world.kettles.say()])
	var off := PackedInt32Array()
	var burnt := []
	var late := []
	for id_ in G.world.late:
		var e: Dictionary = G.world.late[id_]
		if e.on:
			late.append([e.k, e.p, e.s, e.ry, e.id])
	for e in G.world.marked.values():
		if e.id >= G.world.first_n:
			continue
		elif not e.on:
			off.append(e.id)
		elif e.get("ch", 0.0) > .1:
			burnt.append([e.id, e.ch])
	tell_to(id, "props", [off, burnt, late])
	var l := []
	for b in G.world.B.list:
		if b.alive < b.pc.size() or b.pc.any(func(z): return z.ch > .1):
			var on := PackedByteArray()
			for q in b.pc:
				on.append((1 if q.on else 0) + int(clampf(q.ch, 0, 1) * 100) * 2)
			l.append([b.n, on])
		elif b.has("gone"):
			l.append([b.n, PackedByteArray()])
	if l.size() > 0:
		tell_to(id, "homes", l)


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
	if a.size() > 0 and a[0] is Vector3 and a[0].is_finite() and a[0].length() > .1:
		G.luna.by = from
		G.main.sky.smash(a[0], a.size() > 1 and a[1] is bool and a[1], a[2] if a.size() > 2 and a[2] is Vector3 and a[2].is_finite() and a[2].y > 5000.0 else null)


func _on_slide(a: Array) -> void:
	if a.size() == 3 and a[0] is PackedVector3Array and a[0].size() > 4 and a[0].size() < 200 and a[1] is float and a[2] is int:
		for p in a[0]:
			if not p.is_finite():
				return
		G.main.sky.wx.slides.begin(a[0], clampf(a[1], 6.0, 30.0), a[2], false)


## the same weather for everybody
func _on_sky(a: Array) -> void:
	if from != 1 or a.size() < 3 or not a[0] is float or not a[1] is String or not a[2] is float:
		return
	var X = G.main.sky.wx
	X.lead = a[0] - G.now
	if a[1] == "" or X.KIND.has(a[1]):
		X.force = a[1]
	X.where = a[3] if a.size() > 4 and a[3] is Vector2 and a[3].is_finite() else null
	X.since = a[4] if a.size() > 4 and a[4] is float and is_finite(a[4]) else 0.0
	X.fair = G.now + minf(a[2], 900.0) if a[2] > 0 else X.fair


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
	ops.clear(); broken.clear()
	for id in pals:
		pals[id].tiles.clear()
	G.terrain.stir.clear()


func _on_reset(a: Array) -> void:
	epoch = int(a[0])
	_put_back()
	G.ui.toast("%s put the land back" % pals[from].name, Color("a8fff0"))


func _on_duel(a: Array) -> void:
	G.duel.hear(a, from)
