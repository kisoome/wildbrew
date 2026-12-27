extends Node
## Who lives where: animals, villagers, camps, and the things people ask you to do.

# [kind, fewest, most, how common, 0 any time / 1 day / 2 night]
const HERD := {
	"meadow": [["deer", 2, 3, 3, 0], ["rabbit", 2, 4, 4, 0], ["bird", 3, 6, 5, 1], ["fox", 1, 1, 2, 0], ["moth", 2, 4, 2, 1], ["fireflies", 2, 3, 5, 2]],
	"forest": [["deer", 1, 3, 4, 0], ["fox", 1, 2, 2, 0], ["bird", 2, 5, 4, 1], ["boar", 1, 2, 3, 0], ["rabbit", 1, 3, 2, 0], ["fireflies", 2, 4, 6, 2]],
	"autumn": [["fox", 1, 2, 4, 0], ["deer", 2, 3, 3, 0], ["bird", 3, 5, 3, 1], ["boar", 1, 3, 3, 0], ["moth", 2, 3, 2, 2]],
	"peaks": [["rabbit", 2, 4, 4, 0], ["deer", 1, 2, 2, 0], ["bird", 2, 4, 2, 1]],
	"volcano": [["lizard", 1, 3, 3, 0]], "canyon": [["lizard", 1, 3, 4, 0], ["bird", 2, 4, 2, 1]],
	"lake": [["frog", 1, 3, 3, 0], ["crab", 2, 4, 4, 0], ["bird", 3, 6, 3, 1], ["fireflies", 2, 3, 3, 2]],
	"swamp": [["frog", 2, 5, 5, 0], ["moth", 2, 4, 2, 0], ["fireflies", 2, 5, 6, 2]],
	"desert": [["lizard", 1, 3, 4, 0], ["bird", 2, 3, 1, 1]],
	"jungle": [["bird", 3, 7, 4, 1], ["frog", 1, 3, 3, 0], ["boar", 1, 2, 2, 0], ["moth", 2, 5, 3, 0], ["lizard", 1, 2, 1, 0], ["fireflies", 2, 4, 4, 2]],
}
const PLACES := {"home": "Your hut", "village": "Thistledown", "mill": "The old mill", "castle": "Fallen Keep", "grove": "The Grove", "peak": "Crown of Frost", "mesa": "High Mesa", "bog": "Deep Bog", "temple": "Ruined Temple", "pyramid": "Sunken Pyramid", "camp1": "Hill Camp", "camp2": "West Camp", "camp3": "Mountain Camp", "camp4": "Dune Camp", "hermit": "Hermit's Rock", "jungleruin": "Vine Temple", "circle": "The Old Circle", "igloos": "Snow Huts", "docks": "Mirrormere Docks", "stilts": "Stilt Village", "watch1": "East Watch", "watch2": "West Watch", "forge": "The Forge", "tree": "The Great Tree"}

# id: [name, where, magic, look, chatter]
const FOLK := {
	"moss": ["Elder Moss", "village", "light", {"skin": 1, "hair": 1, "hairc": 4, "robe": 7, "cape": 8, "scarf": 9, "hat": 1, "hatc": 1, "beard": 2, "eye": 1}, ["The village stands because we take turns standing in front of it.", "I taught at the Academy once. They expelled me too. Lovely soup, terrible paperwork.", "Your mushrooms are on fire again, dear. I think."]],
	"pippa": ["Pippa Thistle", "village", "nature", {"skin": 2, "hair": 1, "hairc": 5, "robe": 3, "cape": 4, "scarf": 7, "hat": 3, "hatc": 8, "eye": 3}, ["Every flower wants to be picked. Some of them just bite first.", "If it glows, dry it. If it hums, dry it further away."]],
	"cog": ["Barnaby Cog", "village", "metal", {"skin": 3, "hair": 2, "hairc": 1, "robe": 11, "cape": 6, "scarf": 4, "hat": 5, "beard": 1, "specs": 1, "eye": 5}, ["I built that house twice. Then you visited.", "Iron remembers. Wood forgives. Thatch just burns."]],
	"wren": ["Wren Ashby", "village", "wind", {"skin": 4, "hair": 0, "hairc": 1, "robe": 9, "cape": 3, "scarf": 2, "hat": 4, "hatc": 11, "eye": 2}, ["Walk slowly near deer. Run near boars. Do not mix those up.", "Wolves come down from the Frostcrown when it's dark."]],
	"tamsin": ["Tamsin Reed", "village", "water", {"skin": 1, "hair": 4, "hairc": 7, "robe": 1, "cape": 0, "scarf": 7, "hat": 5, "specs": 1, "eye": 0}, ["The lake is deeper than it was yesterday. It does that.", "You can catch a fish with your bare hands. You just have to mean it."]],
	"fenn": ["Fenn Dusk", "village", "storm", {"skin": 7, "hair": 2, "hairc": 8, "robe": 6, "cape": 5, "scarf": 1, "hat": 2, "hatc": 10, "eye": 4}, ["I sleep in the day. The stars keep better hours.", "Thunder is only the sky clearing its throat."]],
	"nettle": ["Oda Nettle", "hermit", "arcane", {"skin": 5, "hair": 3, "hairc": 4, "robe": 4, "cape": 9, "scarf": 5, "hat": 4, "hatc": 7, "eye": 5}, ["I moved out here to be alone. Then the cacti started talking.", "Rocks are very patient. I admire that. I do not have it."]],
	"grizel": ["Grizel Ember", "forge", "fire", {"skin": 6, "hair": 4, "hairc": 5, "robe": 6, "cape": 2, "scarf": 4, "hat": 0, "hatc": 2, "eye": 6}, ["Mind the floor. It's lava in places.", "Cindermaw is not evil. Just territorial, and enormous, and on fire."]],
	"ulla": ["Ulla Frost", "igloos", "ice", {"skin": 1, "hair": 1, "hairc": 7, "robe": 1, "cape": 7, "scarf": 2, "hat": 1, "hatc": 0, "eye": 1}, ["Cold? This is the warm season.", "Never lick the crystals. Again."]],
	"marrow": ["Marrow Fen", "stilts", "poison", {"skin": 6, "hair": 0, "hairc": 9, "robe": 3, "cape": 10, "scarf": 3, "hat": 2, "hatc": 3, "eye": 3, "beard": 1}, ["The bog gives, the bog takes, the bog mostly takes boots.", "That sound? That's just the house, breathing."]],
	"pell": ["Old Pell", "docks", "water", {"skin": 4, "hair": 3, "hairc": 4, "robe": 1, "cape": 11, "scarf": 9, "hat": 4, "hatc": 9, "beard": 2, "eye": 2}, ["Caught one this big once. Let it go. It had a name.", "Boats are just houses that changed their minds."]],
}

# giver: [ {id, kind, what, need, gold, text, say, gives, at, story} ... ] in the order they are asked
const ASK := {
	"moss": [
		{"id": "m1", "kind": "camp", "what": "camp1", "need": 1, "gold": 60, "text": "Clear the monsters out of Hill Camp", "at": "camp1", "story": 1, "gives": "golemcore starshard", "say": "So you're the one with the unlicensed soup. Good, we need the noise. Monsters have settled at the old camp on the hill, and every night they come a little closer. Would you go and be loud at them?"},
		{"id": "m2", "kind": "cleanse", "what": "any", "need": 1, "gold": 120, "text": "Cleanse a blighted heart", "at": "grove", "story": 1, "gives": "voidpearl moonflower", "say": "The camp was only a symptom. There are four hearts of blight in this land, you'll have seen the pink light standing over them. Break one, and your cauldron will breathe easier. A fourth ingredient, I should think."},
		{"id": "m3", "kind": "brew", "what": "legend", "need": 1, "gold": 120, "text": "Brew a legendary spell", "story": 1, "hint": true, "gives": "clocksnail", "say": "Some recipes were never written down, because the people who found them were on fire at the time. Three ingredients in the right company. I'll tell you one. Brew any of them and show me the smoke."},
		{"id": "m4", "kind": "cleanse", "what": "any", "need": 3, "gold": 300, "text": "Cleanse the remaining hearts", "story": 1, "gives": "phoenixplume dragonscale", "say": "Three left. The peak, the mesa, the bog and the grove: you know which you've done. Take warm socks to at least one of them."},
		{"id": "m5", "kind": "boss", "what": "dragon", "need": 1, "gold": 600, "text": "Face Cindermaw on Mount Cinder", "at": "volcano", "story": 1, "gives": "phoenixplume phoenixplume starshard starshard", "say": "The hearts were feeding something. It lives in the mountain, it is very old, and now it is hungry. I'd come with you, but I have a cough."},
	],
	"pippa": [
		{"id": "p1", "kind": "gather", "what": "moonflower", "need": 3, "gold": 40, "text": "Pick 3 Moonflowers", "say": "Moonflowers! They like the dark of Rootwood and the edge of the lake. Three of them and I can finally sleep. Or stop sleeping. One of the two.", "gives": "honeycomb honeycomb"},
		{"id": "p2", "kind": "catch", "what": "frog", "need": 3, "gold": 50, "text": "Catch 3 Bog Hoppers", "at": "bog", "say": "I need three frogs. Alive, please, they do the talking. You'll find them in the Hollowbog and by the water. Creep up. They hear boots.", "gives": "nightshade pixiestool"},
		{"id": "p3", "kind": "gather", "what": "paradisebloom", "need": 2, "gold": 110, "text": "Find 2 Paradise Blooms in the Tanglewild", "at": "jungleruin", "say": "Far to the west the trees are as tall as towers, and there's a flower there that's never been drawn right. Bring me two. I have crayons.", "gives": "goldleaf goldleaf ghostlily", "hint": true},
	],
	"cog": [
		{"id": "c1", "kind": "gather", "what": "ironroot", "need": 3, "gold": 45, "text": "Pull up 3 Ironroots", "at": "mesa", "say": "Nails. I'm out of nails. Ironroot grows on the Rust Mesa, looks like a fist coming out of the ground. Three will do.", "gives": "ironroot rumblestone"},
		{"id": "c2", "kind": "slay", "what": "golem", "need": 2, "gold": 90, "text": "Take apart 2 golems", "say": "Somebody built the golems. Badly! They're all elbow. Take two apart and tell me how the knees work.", "gives": "golemcore"},
		{"id": "c3", "kind": "reach", "what": "forge", "need": 1, "gold": 120, "text": "Find the Forge beyond Mount Cinder", "at": "forge", "say": "My sister Grizel runs a forge on the far side of the volcano. Hasn't written in a year. Would you see if she's all right? She'll pretend she doesn't know me.", "gives": "magmabloom oldamber"},
	],
	"wren": [
		{"id": "w1", "kind": "slay", "what": "wolf", "need": 3, "gold": 70, "text": "Drive off 3 Frostwolves", "at": "peak", "say": "The wolves are getting bold. Up in the Frostcrown they hunt in threes. Fire frightens them, and it does worse than that if you aim it.", "gives": "wolffang frostfern"},
		{"id": "w2", "kind": "friend", "what": "any", "need": 1, "gold": 120, "text": "Befriend a creature with magic", "say": "There's a spell that makes wild things trust you. An eye to look at them, honey to sweeten them, and something sticky so it lasts. I've never got it right. You might.", "hint_id": "mind", "gives": "honeycomb gloopjelly wanderingeye"},
		{"id": "w3", "kind": "reach", "what": "igloos", "need": 1, "gold": 130, "text": "Visit the Snow Huts in the north", "at": "igloos", "say": "Past the last peak there are people living in snow, on purpose. Go and see. Bring a scarf. You have a scarf. Good.", "gives": "cloudpuff cloudpuff skyfeather"},
	],
	"tamsin": [
		{"id": "t1", "kind": "catch", "what": "fish", "need": 3, "gold": 55, "text": "Catch 3 Silverfins", "at": "docks", "say": "Three silverfins from Mirrormere, please. Wade in slowly, or stun them with a bit of lightning and look innocent.", "gives": "tidecoral dewbell dewbell"},
		{"id": "t2", "kind": "gather", "what": "tidecoral", "need": 3, "gold": 60, "text": "Collect 3 Tidecoral", "at": "docks", "say": "The coral by the shore sings at night. I'd like to learn the song. Three pieces should be a chord.", "gives": "clocksnail"},
		{"id": "t3", "kind": "brew", "what": "water", "need": 2, "gold": 80, "text": "Brew 2 new water spells", "say": "Water does what it's asked, if it's asked nicely. Brew me two new water spells. I want to see if you ask nicely.", "hint_id": "tidebind", "gives": "tidecoral moonflower"},
	],
	"fenn": [
		{"id": "f1", "kind": "catch", "what": "fireflies", "need": 3, "gold": 50, "text": "Catch 3 jars of fireflies at night", "say": "My lamp is out, and I refuse to use a candle, candles are smug. After dark the meadow is full of fireflies. Three jars.", "gives": "stormquartz"},
		{"id": "f2", "kind": "slay", "what": "wraith", "need": 3, "gold": 80, "text": "Send 3 Wraiths back to sleep", "say": "The wraiths walk when the sky is dark. They were wizards once, I think. Be quick with them. It's kinder.", "gives": "wraithsilk"},
		{"id": "f3", "kind": "reach", "what": "circle", "need": 1, "gold": 110, "text": "Stand in the Old Circle", "at": "circle", "say": "North-west, in the trees, there is a ring of stones older than the sky it was built for. Stand in the middle and tell me what you hear.", "hint_id": "starfall", "gives": "starshard moonflower stormquartz"},
	],
	"nettle": [
		{"id": "n1", "kind": "wake", "what": "any", "need": 1, "gold": 150, "text": "Bring something lifeless to life", "say": "I've been alone with this rock for nine years and it has never once answered me. There's a brew for that. Living wood, a shed antler, and an eye. Wake something up. Anything. Say hello from me.", "hint_id": "awaken", "gives": "heartwood antler wanderingeye"},
		{"id": "n2", "kind": "slay", "what": "scorpion", "need": 4, "gold": 90, "text": "Clear out 4 Dune Scorpions", "say": "They get in my hat. Four of them. Different four every time. Ice, that's what they hate.", "gives": "desertrose stinger"},
	],
	"grizel": [
		{"id": "g1", "kind": "catch", "what": "lizard", "need": 2, "gold": 90, "text": "Catch 2 Coal Salamanders", "say": "Barnaby who? Fine. If you're staying, make yourself useful: the forge has gone cold. Salamanders sleep in the hot sand and the red rocks. Two of them and she'll light.", "gives": "magmabloom embercap embercap"},
		{"id": "g2", "kind": "element", "what": "fire", "need": 12, "gold": 120, "text": "Finish 12 creatures with fire", "say": "You want to learn fire? Then burn things. Twelve of them. Not my things.", "hint_id": "breath", "gives": "dragonscale"},
	],
	"ulla": [
		{"id": "u1", "kind": "gather", "what": "frostfern", "need": 4, "gold": 70, "text": "Pick 4 Frostferns", "say": "You climbed all this way! Sit. No, not there, that's the soup. I need four frostferns for the soup.", "gives": "frostfern stormquartz"},
		{"id": "u2", "kind": "element", "what": "ice", "need": 10, "gold": 110, "text": "Finish 10 creatures with ice", "say": "Cold is a craft. Ten creatures, cleanly frozen, and I'll tell you about the longest winter there ever was.", "hint_id": "iceage", "gives": "wraithsilk frostfern"},
	],
	"marrow": [
		{"id": "a1", "kind": "slay", "what": "skeleton", "need": 6, "gold": 80, "text": "Put 6 Rattlebones to rest", "say": "Folk don't stay buried here. It's the damp. Six of them are walking about without so much as a sorry.", "gives": "oldbone oldbone nightshade"},
		{"id": "a2", "kind": "gather", "what": "ghostlily", "need": 2, "gold": 100, "text": "Gather 2 Ghost Lilies", "at": "bog", "say": "Ghost lilies. They only grow where somebody forgot something. Two, if you please, and don't sniff them.", "hint_id": "raise", "gives": "voidpearl"},
	],
	"pell": [
		{"id": "o1", "kind": "catch", "what": "crab", "need": 3, "gold": 60, "text": "Catch 3 Sidesteppers", "say": "Crabs have been at my nets. Catch three along the shore and give them a talking-to. They run sideways, so you should too.", "gives": "tidecoral clocksnail"},
		{"id": "o2", "kind": "slay", "what": "boar", "need": 3, "gold": 80, "text": "Deal with 3 Bristlebacks", "say": "Boars ate the boat. Not the food on the boat. The boat. Rootwood's full of them. Three fewer would be neighbourly.", "gives": "tusk tusk"},
	],
}
var folk := {}           # id -> creature
var back := {}           # id -> when they are on their feet again
var partner = null       # who you are talking to
var wt := 1.0
var pt := 0.0
var camp_up := {}        # camp index -> its monsters


func who(id: String) -> Array:
	return FOLK[id]


func begin() -> void:
	folk.clear()
	back.clear()
	camp_up.clear()
	if G.net.client:   # the host's villagers come over by themselves
		return
	for id in FOLK:
		_place(id)
	if not G.test:
		for i in 14:
			_herd(true)


func _place(id: String) -> void:
	var F: Array = FOLK[id]
	var at: Vector3 = G.world.spots[F[1]]
	var i: int = FOLK.keys().find(id)
	var p := at + Vector3(sin(i * 1.05), 0, cos(i * 1.05)) * (11.0 if F[1] == "village" else 5.0)
	if id == "moss":
		p = G.world.spots["wizards"]
	for k in 12:   # not inside a wall
		var q: Vector3 = G.world.push_out(p, .7)
		if _clear(q):
			p = q
			break
		p = at + Vector3(sin(i + k), 0, cos(i + k)) * (5.0 + k * .7)
	p = G.terrain.at(p)
	var c: Node3D = G.main.spawn("wizard", p, {"team": 1})
	c.post = p
	c.el = F[2]
	c.nm = F[0]
	c.set_meta("id", id)
	c.dress_up(F[3])
	folk[id] = c


func _clear(p: Vector3) -> bool:
	var a: Vector3 = G.terrain.at(p)
	if a.y < .2:
		return false
	var rq := PhysicsRayQueryParameters3D.create(a + Vector3(0, 30, 0), a + Vector3(0, .6, 0), 1)
	return get_viewport().world_3d.direct_space_state.intersect_ray(rq).is_empty()


func folk_down(c) -> void:
	var id: String = c.get_meta("id", "")
	if id == "":
		return
	folk.erase(id)
	back[id] = G.now + 25.0
	G.ui.toast(c.nm + " needs a sit-down", Color("ffc8a0"))


# ------------------------------------------------------------ every moment
func tick(dt: float) -> void:
	if G.net.client:
		pt -= dt
		if pt < 0:
			pt = .5
			_places()
		return
	for id in back.keys():
		if back[id] < G.now:
			back.erase(id)
			_place(id)
			G.fx.puffs(folk[id].global_position + Vector3(0, 1, 0), 1, folk[id].el, 8, .6)
	pt -= dt
	if pt < 0:
		pt = .5
		_places()
		_camps()
	wt -= dt
	if wt < 0:
		wt = 1.1
		if not G.test:
			_cull()
			_herd(false)


func _places() -> void:
	var p: Vector3 = G.player.global_position
	for n in PLACES:
		if not G.places.has(n) and G.world.spots.has(n):
			var q: Vector3 = G.world.spots[n]
			if Vector2(q.x - p.x, q.z - p.z).length() < 34:
				G.places[n] = true
				if not G.sandbox:
					G.ui.toast("Found: " + PLACES[n], Color("ffe9a0"), "discover")
					G.add_xp(25)
		if G.places.has(n) and G.world.spots.has(n):
			for q in G.quests:
				if q.kind == "reach" and q.what == n and Vector2(G.world.spots[n].x - p.x, G.world.spots[n].z - p.z).length() < 34:
					G.quest_tick("reach", n)
					break


func _camps() -> void:
	if G.sandbox or not G.rules.mobs:
		return
	for i in G.world.camps.size():
		var cp: Dictionary = G.world.camps[i]
		var d: float = G.net.gap(cp.p)
		if camp_up.has(i):
			camp_up[i] = camp_up[i].filter(func(c): return is_instance_valid(c) and not c.dead)
			if camp_up[i].is_empty():
				camp_up.erase(i)
				camp_done(i, cp.p)
				G.net.tell("camp", [i, cp.p])
			elif d > 130:
				for c in camp_up[i]:
					G.creatures.erase(c)
					c.queue_free()
				camp_up.erase(i)
				cp.day = -1
		elif d < 62 and cp.day != G.day:
			cp.day = G.day
			camp_up[i] = []
			for k in 5:
				var c: Node3D = G.main.spawn(cp.k[k % 2], G.terrain.at(cp.p + Vector3(sin(k * 1.26), 0, cos(k * 1.26)) * 6.5), {"elite": k == 0})
				c.keep = true
				camp_up[i].append(c)


func camp_done(i: int, at: Vector3) -> void:
	if G.player.global_position.distance_to(at) > 90:
		return
	G.ui.banner("Camp cleared", "They left their chest behind", Color("a8ffb0"))
	Sfx.ui("discover", -4)
	G.add_xp(60)
	G.quest_tick("camp", "camp%d" % (i + 1))


func _cull() -> void:
	for c in G.creatures.duplicate():
		if c.team == 2 and c.d.has("wild") and G.net.gap(c.global_position) > 118:
			G.creatures.erase(c)
			c.queue_free()


func _herd(first: bool) -> void:
	var pl: Vector3 = G.net.folk().pick_random().global_position
	var n := 0
	for c in G.creatures:
		if c.team == 2 and c.d.has("wild"):
			n += 1
	if n > (26 if G.net.pal == null else 36):
		return
	var a := randf() * TAU
	var p := pl + Vector3(cos(a), 0, sin(a)) * randf_range(24 if first else 46, 82)
	if absf(p.x) > 1005 or absf(p.z) > 1005:
		return
	var h: float = G.terrain.h(p.x, p.z)
	if h < -1.6:
		if n < 22:
			for i in randi_range(2, 4):
				var q: Vector3 = p + G.disc(4)
				if G.terrain.h(q.x, q.z) < -1.3:
					q.y = -.4
					G.main.spawn("fish", q, {"team": 2, "scale": randf_range(.8, 1.3)})
		return
	if h < .3 or G.terrain.normal(p.x, p.z).y < .74 or p.distance_to(Vector3(0, p.y, 0)) < 16:
		return
	var night: bool = G.main.is_night()
	var pool := []
	for q in HERD[G.terrain.biome_at(p.x, p.z)]:
		if q[4] == 0 or (q[4] == 2) == night:
			for i in q[3]:
				pool.append(q)
	if pool.is_empty():
		return
	var q: Array = pool.pick_random()
	var s := randf_range(.92, 1.1)
	for i in randi_range(q[1], q[2]):
		var at: Vector3 = G.terrain.at(p + G.disc(2.0 + q[2]))
		if at.y > .25:
			G.main.spawn(q[0], at, {"team": 2, "scale": s * (.72 if i > 1 and q[0] in ["deer", "boar", "rabbit"] else 1.0)})


func catch_it(c) -> void:
	var p: Vector3 = c.mid()
	G.net.tell("caught", [c.nid])
	G.creatures.erase(c)
	c.dead = true
	c.set_process(false)
	G.player.reach_t = .45
	Sfx.at("pluck", p, 0, .8)
	Sfx.ui("pickup", -5)
	G.fx.burst(p, "light", 16, 3, .2, .7, 2)
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "global_position", G.player.mid(), .18)
	tw.parallel().tween_property(c, "scale", Vector3.ONE * .1, .18)
	tw.tween_callback(c.queue_free)
	for i in c.d.drop:
		G.add_ing(i, 1)
	G.quest_tick("catch", c.kind)


# ------------------------------------------------------------ asking and promising
## the next thing this person wants, or null
func wish(id: String):
	for q in ASK.get(id, []):
		if not G.done.has(q.id):
			return q
	return null


func active(qid: String):
	for q in G.quests:
		if q.get("id", "") == qid:
			return q
	return null


func ready(id: String) -> bool:
	var q = wish(id)
	return q != null and active(q.id) == null


func talk(c) -> void:
	var id: String = c.get_meta("id", "")
	c.talk_t = 4.0
	partner = c
	var P = G.player   # step the camera aside so you can see who is speaking
	var to: Vector3 = c.global_position - P.global_position
	var y0: float = P.yaw
	var dy := wrapf(atan2(-to.x, -to.z) + .62 - y0, -PI, PI)
	var turn := func(v: float): P.yaw = y0 + dy * v
	create_tween().tween_method(turn, 0.0, 1.0, .45).set_trans(Tween.TRANS_SINE)
	Sfx.ui("page", -8)
	G.ui.talk(c, id)


func accept(id: String) -> void:
	var w = wish(id)
	if w == null or active(w.id) != null:
		return
	var q := {"id": w.id, "who": id, "kind": w.kind, "what": w.what, "need": w.need, "got": 0, "gold": w.gold, "text": w.text, "at": w.get("at", ""), "gives": w.get("gives", ""), "story": w.get("story", 0), "hint": false}
	G.quests.push_front(q)
	if w.has("hint_id") and not G.hints.has(w.hint_id):
		G.hints[w.hint_id] = true
		G.ui.toast("New rumour in your book: " + D.LEG[w.hint_id][0], Color("ff9ad0"))
	elif w.get("hint", false):
		G.give_hint()
	Sfx.ui("discover", -6)
	# some things may already have happened
	if w.kind == "cleanse" and w.id == "m4":
		q.got = clampi(G.hearts.size() - 1, 0, 3)
	elif w.kind == "cleanse" and G.hearts.size() > 0:
		q.got = 1
	elif w.kind == "boss" and G.hints.has("dragon"):
		q.got = 1
	elif w.kind == "brew" and w.what == "legend" and G.found.keys().any(func(k): return k.begins_with("L")):
		q.got = 1
	if q.got >= q.need:
		q.got -= 1
		G.quest_tick(w.kind, w.what)
	G.save()


func finish(q: Dictionary) -> void:
	if not q.has("id"):
		G.ui.toast("Bounty done: %s   +%d gold" % [q.text, q.gold], Color("ffd766"), "coin")
		return
	G.done[q.id] = true
	G.ui.quest_done(q)
	for i in q.gives.split(" ", false):
		G.add_ing(i)
	G.fx.levelup(G.player.global_position)


## where to go for a quest: a place, a camp, or whoever asked
func spot_of(q: Dictionary):
	var a: String = q.get("at", "")
	if q.kind == "cleanse":
		var best = null
		for h in G.world.hearts:
			if h.visible and (best == null or h.global_position.distance_to(G.player.global_position) < best.distance_to(G.player.global_position)):
				best = h.global_position
		return best
	if a == "volcano":
		return Vector3(G.world.LAVA_P.x, 60, G.world.LAVA_P.y)
	return G.world.spots.get(a)