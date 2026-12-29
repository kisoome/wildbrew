extends RefCounted
## Developer checks: "-- --selftest" casts everything, "-- --shot" takes pictures.
const OPEN := ["supernova", "nuke", "zeus", "shrine", "cutter", "kame", "hollow", "sparrow", "punch", "flurry", "furnace", "blackhole", "timestop"]
var bad := 0
var n := 0


func ok(c: bool, m: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL ", m)


func herd(M, at_: Vector3, k := "gloop", c := 4) -> void:
	for i in c:
		M.spawn(k, G.terrain.at(at_ + G.disc(3)))


func wipe(M) -> void:
	M.clear_mobs()


func opt(k: String, d := "") -> String:
	for q in OS.get_cmdline_user_args():
		if q.begins_with(k + "="):
			return q.substr(k.length() + 1)
	return d


func finish(M) -> void:
	print("SELFTEST done %s: %d checks, %d failed" % [opt("part", "base"), n, bad])
	M.get_tree().quit(1 if bad > 0 else 0)


## parts are independent so they can run side by side: base, misc, forms0-3, legends0-2
func run(M) -> void:
	var part := opt("part", "base")
	if part.begins_with("net"):   # two copies of the game talk to each other
		var q = load("res://scripts/checks3.gd").new()
		q.name = "Probe"
		G.add_child(q)
		await q.go(self, M, part)
		return
	M.begin("new")
	Engine.time_scale = 3.0
	await G.wait(.5)
	if part == "base":
		await base(M)
	elif part == "misc":
		await misc(M)
	elif part.begins_with("new"):
		await load("res://scripts/checks2.gd").new().go(self, M, int(part.right(1)))
	elif part.begins_with("dig"):
		await load("res://scripts/checks5.gd").new().go(self, M, int(part.trim_prefix("dig")))
	elif part.begins_with("live"):
		await load("res://scripts/checks4.gd").new().go(self, M, int(part.right(1)))
	elif part.begins_with("forms"):
		await forms(M, int(part.right(1)))
	else:
		await legs(M, int(part.right(1)))
	finish(M)


func base(M) -> void:
	var P = G.player
	ok(P.global_position.y > 1, "player on ground")
	var snds := 0
	for k in Sfx.lib:
		snds += Sfx.lib[k].filter(func(q): return q != null).size()
	ok(snds >= 170, "sounds found: %d" % snds)
	M.auto_in = Vector2(0, -1)
	var a: Vector3 = P.global_position
	await G.wait(1.0)
	M.auto_in = Vector2.ZERO
	ok(P.global_position.distance_to(a) > 2.0, "player walks %.1f" % P.global_position.distance_to(a))
	# looting
	var had: int = G.tally.picked
	G.world.drop("embercap", P.global_position + Vector3(0, 1, 0))
	for i in 40:   # it bounces first, and longer on a slope
		await G.wait(.2)
		if G.tally.picked > had:
			break
	ok(G.tally.picked > had, "picks up drops: me %s, on the ground %s" % [P.global_position, G.world.items.map(func(q): return [q.id, q.p, q.v, q.t])])
	print("drop taken after ", G.now, " no damage")
	# crafting, saving, loading
	G.bag = {"embercap": 9, "nightshade": 9, "sunpetal": 9, "dewbell": 9}
	var s: Dictionary = M.craft(["dewbell", "embercap", "sunpetal"], false)
	ok(G.book[0] == s and G.bag.dewbell == 8, "craft consumes and learns")
	M.craft(["dewbell", "embercap", "sunpetal"], true)
	ok(G.potions.size() == 1, "potion made")
	var nb: int = G.book.size()
	G.save()
	G.reset()
	ok(G.load_save() and G.book.size() == nb and G.potions.size() == 1 and G.bar[1] != null, "save round trip")
	for p in ["cauldron", "book", "shop", "pause", "death", "title"]:
		G.ui.show_panel(p)
		await M.get_tree().process_frame
	for t in ["Spells", "Legends", "Herbarium", "Talents", "How to play"]:
		G.ui.book_tab = t
		G.ui.show_panel("book")
		await M.get_tree().process_frame
	G.ui.close()
	G.sandbox = true
	for k in ["sandbox", "cauldron", "book"]:
		G.ui.show_panel(k)
		await M.get_tree().process_frame
	for i in 40:
		G.ui.sb_step(977)
		ok(G.bar[P.sel].form == G.ui.sb.form and G.bar[P.sel].el == G.ui.sb.el and G.bar[P.sel].el2 == G.ui.sb.el2 and G.bar[P.sel].tw[0] == G.ui.sb.tw, "sandbox builds what was picked")
	G.ui.close()
	print("combos ", D.combos())


# every element x form does damage
func forms(M, part: int) -> void:
	var P = G.player
	G.sandbox = true
	P.global_position = G.terrain.at(Vector3(20, 0, -20))
	P.vel = Vector3.ZERO
	await G.wait(.6)
	var weak := []
	for f in D.FORM.keys().slice(part * 4, part * 4 + 4):
		for e in D.EL:
			wipe(M)
			G.terrain.hs = G.terrain.h0.duplicate()
			var at_: Vector3 = G.terrain.at(P.global_position + Vector3(0, 0, -5 if f == "nova" else -7))
			for i in 3:
				var c = M.spawn("golem", G.terrain.at(at_ + G.disc(1.2)))
				c.hp = 1e6; c.maxhp = 1e6
			P.global_position = G.terrain.at(Vector3(20, 0, -20)) + Vector3(0, .3, 0)
			P.vel = Vector3.ZERO
			G.magic.dealt = 0.0
			var q: Dictionary = D.from_parts(e, f, ["homing", "split", "linger", "chain", "volatile", "wild", "pull", "echo", "twin", "bounce", "pierce", "vampire", "swift", "giant"][n % 14], D.EL.keys()[n % 15] if n % 2 == 0 else "")
			P.aim = at_ + Vector3(0, .8, 0)
			for i in (8 if f == "beam" else 1):
				if f == "beam":
					G.magic.do_beam(q, P.hand(), at_ + Vector3(0, .8, 0), true)
					await G.wait(.08)
				else:
					G.magic.cast(q, P.hand(), at_ + Vector3(0, .8, 0))
			for w in 40:
				await G.wait(.12)
				if G.magic.dealt > 0:
					break
			n += 1
			if G.magic.dealt <= 0:
				weak.append(f + "/" + e)
		print("form ", f, " done, no damage: ", weak)
	ok(weak.is_empty(), "spells that never hit: %s" % str(weak))


func legs(M, part: int) -> void:
	var P = G.player
	G.sandbox = true
	for id in D.LEG.keys().slice(part * 18, part * 18 + 18):
		wipe(M)
		P.states.clear()
		P.dead = false
		M.start_time()
		P.global_position = G.terrain.at(Vector3(20, 0, -20)) + Vector3(0, .3, 0)
		var at_: Vector3 = G.terrain.at(P.global_position + Vector3(0, 0, -12))
		for i in 4:
			var c = M.spawn("golem", G.terrain.at(at_ + G.disc(2)))
			c.hp = 1e5; c.maxhp = 1e5
		var L: Dictionary = D.leg_spell(id)
		ok(L.leg == id, "recipe for %s gives %s" % [id, L.leg])
		P.aim = at_
		for i in (6 if id in ["tidebind", "telek", "stonecall", "breath"] else 1):
			G.magic.cast(L, P.hand(), at_)
			await G.wait(.25)
		await G.wait(1.6)
		print("legend ", id, " ok, fps ", Engine.get_frames_per_second())
	await G.wait(12)


func misc(M) -> void:
	var P = G.player
	G.sandbox = true
	for f in D.FORM:
		for e in ["fire", "light", "metal"]:
			G.potions = [{"spell": D.from_parts(e, f, "linger", "water", "giant", true), "n": 1}]
			P.drink()
			await M.get_tree().process_frame
	herd(M, P.global_position + Vector3(0, 0, -6), "skeleton", 4)
	await G.wait(5)
	for k in ["gloop", "shroom", "golem", "skeleton", "wraith", "imp", "dragon"]:
		var c = M.spawn(k, G.terrain.at(P.global_position + Vector3(4, 0, 4)), {"boss": k == "dragon", "elite": k != "dragon"})
		c.hp = 1e6; c.maxhp = 1e6
		for st in ["burn", "wet", "chill", "frozen", "shock", "root", "dazzle", "curse", "dance", "gold", "bubble", "float", "shrink"]:
			c.put(st, .3)
			await G.wait(.05)
		c.poly(.4)
		await G.wait(1.0)
		c.damage(1e8, "fire")
		ok(c.dead, k + " dies")
		await G.wait(.2)
	G.sandbox = false
	for h in G.world.hearts:
		M.cleanse(h)
	await G.wait(1.5)
	ok(G.slots() == 5, "hearts unlock slots")
	G.god = false
	P.states.clear(); P.buffs.clear(); P.sides.clear(); P.shield = 0; P.ghost_t = 0
	P.damage(9999)
	await G.wait(4)
	ok(P.dead and G.ui.open == "death", "death screen")
	M.respawn()
	ok(not P.dead, "respawn")
	M.begin("sandbox")
	await G.wait(1)
	M.to_title()
	await G.wait(.3)


func fps(M, nm: String) -> void:
	await G.wait(.4)
	var a := Time.get_ticks_usec()
	var c := 0
	var cpu := 0.0
	var gpu := 0.0
	var vp: RID = M.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	while Time.get_ticks_usec() - a < 1800000:
		await M.get_tree().process_frame
		c += 1
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	print("shot perf %s: %.1f fps, gpu %.1f ms, render cpu %.1f ms, script %.1f ms, size %s" % [nm, c / ((Time.get_ticks_usec() - a) / 1e6), gpu / c, cpu / c, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, M.get_viewport().get_visible_rect().size])


func snap(M, nm: String) -> void:
	await RenderingServer.frame_post_draw
	M.get_viewport().get_texture().get_image().save_png("user://shot_%s.png" % nm)
	print("shot ", nm, " fps ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func view(M, p: Vector3, yaw: float, pitch := -.12) -> void:
	G.player.global_position = G.terrain.at(p) + Vector3(0, .1, 0)
	G.player.vel = Vector3.ZERO
	G.player.yaw = yaw
	G.player.pitch = pitch
	await G.wait(.7)


## paints icons/map.png from the land itself
func chart(M) -> void:
	var T = G.terrain
	var im := Image.create(1024, 1024, false, Image.FORMAT_RGB8)
	var C := {"meadow": "9ccb58", "forest": "4f9a4a", "peaks": "c8d2e0", "volcano": "6a5a62", "canyon": "d08a58", "lake": "8cc46a", "swamp": "7a8a56", "autumn": "e0a048", "desert": "ecd08c", "jungle": "3f9a62"}
	var nz := FastNoiseLite.new()
	nz.frequency = .02
	var sun := Vector3(-.55, .62, -.55).normalized()
	for y in 1024:
		for x in 1024:
			var X := (x - 511.5) * 2.0
			var Z := (y - 511.5) * 2.0
			var h: float = T.h(X, Z)
			var c: Color
			if h < 0:
				c = Color("4aa8c8").lerp(Color("2a6aa0"), clampf(floorf(-h / 3.0) * .25, 0, 1))
			else:
				c = Color(C[T.biome_at(X + nz.get_noise_2d(x, y) * 26, Z + nz.get_noise_2d(y, x) * 26)])
				if T.frost(X, Z) > .45:
					c = c.lerp(Color("eef4fc"), .7)
				if h < 1.4:
					c = Color("f0dca0")
				var sh: float = T.normal(X, Z).dot(sun)
				c = c.darkened(.30) if sh < .38 else (c.darkened(.13) if sh < .56 else (c.lightened(.16) if sh > .82 else c))
				if int(h / 14.0) != int(T.h(X + 2, Z) / 14.0) or int(h / 14.0) != int(T.h(X, Z + 2) / 14.0):
					c = c.darkened(.16)
			im.set_pixel(x, y, c)
	for w in T.ways:
		for i in w.size() - 1:
			var a := Vector2(w[i][0], w[i][1])
			var b := Vector2(w[i + 1][0], w[i + 1][1])
			for k in int(a.distance_to(b)):
				var p := a.lerp(b, k / a.distance_to(b)) * .5 + Vector2(512, 512)
				for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
					var q = Vector2i(p) + o
					if Rect2i(0, 0, 1024, 1024).has_point(q):
						im.set_pixelv(q, Color("f4e2b4"))
	for e in G.world.props:
		if e.k.begins_with("tree") or e.k in ["birch", "birch_gold", "maple", "palm", "kapok", "willow", "acacia", "mangrove", "mushtree"]:
			var q := Vector2i(int(e.p.x * .5 + 512), int(e.p.z * .5 + 512))
			if Rect2i(2, 2, 1020, 1020).has_point(q):
				var c := im.get_pixelv(q)
				im.set_pixelv(q, c.darkened(.32)); im.set_pixelv(q + Vector2i(1, 0), c.darkened(.32)); im.set_pixelv(q + Vector2i(0, -1), c.lightened(.08))
	im.save_png("res://icons/map.png")
	print("shot map painted")
	M.get_tree().quit()


func shots(M) -> void:
	if opt("looks") != "":
		await load("res://scripts/checks6.gd").new().go(self, M, opt("looks"))
		return
	if "chart" in OS.get_cmdline_user_args():
		await chart(M)
		return
	var a := OS.get_cmdline_user_args()
	var want := []
	for q in a:
		if q.begins_with("only="):
			want = Array(q.substr(5).split(","))
	var go := func(k: String) -> bool: return want.is_empty() or k in want
	if go.call("title"):
		M.to_title()
		G.shot = false
		await G.wait(1.5)
		await snap(M, "title")
		G.shot = true
	if "adv" in a:
		M.begin("new")
		G.tut = 9
		G.ui.ban.visible = false
		await G.wait(1.0)
		var mo: Node3D = G.life.folk["moss"]
		G.day_t = .36
		await view(M, mo.global_position + Vector3(2.6, 0, 1.2), 1.1)
		G.life.talk(mo)
		await G.wait(2.6)
		print("shot moss ", mo.global_position, " me ", G.player.global_position, " yaw ", G.player.yaw, " cam ", G.player.cam.global_position, " seen ", mo.is_visible_in_tree(), " tgt ", mo.tgt)
		await snap(M, "talk")
		G.life.accept("moss"); G.life.accept("pippa"); G.life.accept("tamsin")
		G.ui.close()
		G.add_ing("moonflower"); G.add_ing("embercap"); G.add_ing("voidpearl")
		G.places["village"] = true; G.places["mill"] = true
		P_buff()
		await G.wait(1.0)
		await snap(M, "hud")
		G.ui.show_panel("map")
		await G.wait(.6)
		await snap(M, "map")
		G.ui.rec = ["embercap", "nightshade", "sunpetal"]
		G.ui.show_panel("cauldron")
		await G.wait(.6)
		await snap(M, "brew")
		G.look = {"hat": 3, "hair": 1, "hairc": 6, "robe": 4, "cape": 7}
		G.player.restyle()
		G.ui.mirror_ok = true
		G.ui.show_panel("style")
		await G.wait(.8)
		await snap(M, "style")
		G.ui.close()
		await G.wait(.4)
		await snap(M, "styled")
		G.look = {}
		G.player.restyle()
		M.get_tree().quit()
		return
	M.begin("sandbox")
	G.ui.ban.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var P = G.player
	for q in [["home", Vector3(4, 0, 14), .2, -.10, .36], ["hill", Vector3(-8, 0, -8), .9, .02, .36], ["castle", Vector3(42, 0, -20), -.6, .02, .40], ["village", Vector3(18, 0, 14), -2.1, -.05, .33], ["mill", Vector3(-46, 0, 44), .9, .02, .7], ["canyon", Vector3(120, 0, 40), -1.6, .02, .4], ["peaks", Vector3(-20, 0, -92), .22, .16, .4], ["volcano", Vector3(80, 0, -90), -.9, .12, .72], ["crater", Vector3(150, 0, -127), 0.0, -.42, .8], ["swamp", Vector3(-120, 0, 108), 2.4, -.05, .8], ["lake", Vector3(40, 0, 118), 3.1, -.05, .3], ["night", Vector3(4, 0, 14), .2, -.05, .95], ["forest", Vector3(-120, 0, -30), 1.4, 0.0, .4]]:
		if go.call(q[0]):
			G.day_t = q[4]
			await view(M, q[1], q[2], q[3])
			await snap(M, q[0])
	if go.call("perf"):
		G.day_t = .36
		await view(M, Vector3(4, 0, 14), .2, -.1)
		var grass: Array = M.get_children().filter(func(q): return q is MultiMeshInstance3D)
		await fps(M, "all")
		for q in grass: q.visible = false
		await fps(M, "no grass")
		for q in grass: q.visible = true
	# at=name:x:z:yaw:pitch:time[:height]
	for q in a:
		if q.begins_with("at="):
			for e in q.substr(3).split(","):
				var w := e.split(":")
				G.day_t = float(w[5])
				await view(M, Vector3(float(w[1]), 0, float(w[2])), float(w[3]), float(w[4]))
				if w.size() > 6:
					M.photo = true
					var c: Camera3D = P.cam
					c.global_position = G.terrain.surf(Vector3(float(w[1]), 0, float(w[2]))) + Vector3(0, float(w[6]), 0)
					c.global_basis = Basis.from_euler(Vector3(float(w[4]), float(w[3]), 0))
					c.fov = 68
				await G.wait(1.2)
				if "fps" in a:
					await fps(M, w[0])
				await snap(M, w[0])
				M.photo = false
		if q.begins_with("poses="):
			G.day_t = .36
			await load("res://scripts/checks4.gd").new().poses(self, M, q.substr(6))
		if q.begins_with("road="):
			await load("res://scripts/checks4.gd").new().road(self, M, q.substr(5))
		if q.begins_with("beasts="):
			G.day_t = .36
			await load("res://scripts/checks4.gd").new().beasts(self, M, q.substr(7))
	G.day_t = .36
	for p in ["cauldron", "book", "shop", "sandbox"]:
		if go.call("ui_" + p):
			if p == "cauldron":
				G.ui.rec = ["embercap", "nightshade", "sunpetal"]
				G.ui.last_made = D.leg_spell("nuke")
			G.ui.show_panel(p)
			await G.wait(.4)
			await snap(M, "ui_" + p)
			G.ui.close()
	if "unmake" in a:
		G.day_t = .36
		await view(M, Vector3(-8, 0, -8), .9, -.04)
		var f: Vector3 = P.facing()
		for q in [[30, 0], [55, 25], [80, -30], [130, 10], [190, -50], [240, 60]]:
			var c: Vector3 = G.terrain.at(P.global_position + f * q[0] + f.cross(Vector3.UP) * q[1])
			G.terrain.crater(c, 14, 7)
			G.terrain.daub(c, 18, 0, 1.0)
			G.world.hurt(c, 26, 9999, "fire")
		await G.wait(1.5)
		await snap(M, "unmake0")
		G.magic.cast(D.leg_spell("rewind"), P.hand(), P.global_position)
		for i in 4:
			await G.wait([.4, .7, 1.1, 3.6][i])
			await snap(M, "unmake%d" % (i + 1))
	if "ruin" in a:
		var hs: Array = G.world.B.list.filter(func(b): return b.pc.any(func(z): return z.k == "p_shingle"))
		hs.sort_custom(func(x, y): return x.p.distance_to(G.world.spots["village"]) < y.p.distance_to(G.world.spots["village"]))
		var b: Dictionary = hs[0]
		await view(M, b.p + Vector3(b.r + 9, 0, 4), PI / 2 + .3, -.05)
		await snap(M, "ruin0")
		for i in 10:
			for k in [.35, .75]:
				G.world.B.hit(b.p + Vector3(cos(i * TAU / 10), 0, sin(i * TAU / 10)) * b.r * k + Vector3(0, 1, 0), 2.6, 120, Vector3.ZERO, "earth")
		await G.wait(.7)
		await snap(M, "ruin1")
		await G.wait(5)
		await snap(M, "ruin2")
	if "zoo" in a:
		G.day_t = .36
		await view(M, Vector3(20, 0, 14), .2, -.12)
		var row := [["deer", "fox", "boar", "wolf", "rabbit", "bird"], ["frog", "crab", "scorpion", "lizard", "moth", "woken", "chicken"]]
		for j in 2:
			var l := []
			for i in row[j].size():
				var f: Vector3 = P.facing()
				var sd := f.cross(Vector3.UP).normalized()
				var c = M.spawn(row[j][i], G.terrain.at(P.global_position + f * (6.5 if j == 0 else 4.5) + sd * (i - 2.6) * (1.7 if j == 0 else 1.15)), {"team": 2})
				c.scale *= 1.0
				c.rotation.y = P.yaw + .6
				c.st["frozen"] = 0.0
				l.append(c)
			P.mdl.visible = false
			await G.wait(.12)
			for c in l:
				c.set_process(false)
				if c.bar: c.bar.visible = false
			M.photo = true
			var mid: Vector3 = l[2].global_position.lerp(l[3].global_position, .5)
			P.cam.global_position = mid - P.facing() * (6.2 if j == 0 else 4.6) + Vector3(0, 1.9, 0)
			P.cam.look_at(mid + Vector3(0, .5, 0))
			P.cam.fov = 60
			P.global_position = mid - P.facing() * 12
			await G.wait(.2)
			await snap(M, "zoo%d" % j)
			M.photo = false
			wipe(M)
		P.mdl.visible = true
	if "blaze" in a:
		var hs: Array = G.world.B.list.filter(func(b): return b.pc.any(func(z): return z.k == "p_shingle"))
		hs.sort_custom(func(x, y): return x.p.distance_to(G.world.spots["village"]) < y.p.distance_to(G.world.spots["village"]))
		var b: Dictionary = hs[1]
		await view(M, b.p + Vector3(b.r + 10, 0, 6), PI / 2 + .4, -.02)
		G.world.hurt(b.p + Vector3(0, 2, 0), 5, 5, "fire")
		G.world.B.hit(b.p + Vector3(0, 2, 0), 5, 5, Vector3.ZERO, "fire")
		await G.wait(6)
		await snap(M, "blaze1")
		var tr: Array = G.world.near(Vector3(-60, 0, -120), 60).filter(func(e): return e.k.begins_with("tree"))
		await view(M, tr[0].p + Vector3(0, 0, 15), 0, .06)
		for e in G.world.near(P.global_position + P.facing() * 14, 9):
			G.world.fire.ignite(e)
		await G.wait(5)
		await snap(M, "blaze2")
		await G.wait(8)
		M.photo = true
		P.cam.global_position = tr[0].p + Vector3(5, 4, 8)
		P.cam.look_at(tr[0].p + Vector3(0, 3, 0))
		await G.wait(.2)
		await snap(M, "blaze3")
		M.photo = false
	for q in a:
		if q.begins_with("reel="):
			await load("res://scripts/checks7.gd").new().reel(self, M, Array(q.substr(5).split(",")))
		if q.begins_with("rooms="):
			await load("res://scripts/checks8.gd").new().go(self, M, Array(q.substr(6).split(",")))
		if q.begins_with("spells="):
			for e in q.substr(7).split(","):
				await spell(M, e)
	M.get_tree().quit()


## "nuke:0.5:1.5" or "fire/bomb/giant/ice:0.3:0.6"
func spell(M, e: String) -> void:
	var b := e.split(":")
	var pl := b[0].split("@")   # "shrine@300_-200_1.2_field:4:6" casts it somewhere else
	b[0] = pl[0]
	var there := pl[1].split("_") if pl.size() > 1 else PackedStringArray()
	wipe(M)
	M.reset_world()
	var at0: Vector3 = {"awaken": Vector3(-14, 0, -20), "haste": Vector3(20, 0, 160), "mind": Vector3(20, 0, -8)}.get(b[0], Vector3(-8, 0, -8) if b[0] in ["sparrow", "furnace", "cutter", "flurry", "hollow", "shrine"] else Vector3(-40, 0, 90) if b[0] in OPEN else Vector3(20, 0, -8))
	G.day_t = .36
	await view(M, at0, .9 if at0.x == -8 else 1.7 if b[0] in OPEN else .15, {"moon": .10, "lance": .22, "starfall": .16, "tornado": .30, "tsunami": .04, "cleave": -.28, "supernova": .16, "zeus": .18, "blackhole": -.02, "nuke": .06, "kame": -.04, "furnace": .10, "punch": .0, "timestop": .0, "shrine": -.08}.get(b[0], -.10))
	if there.size() > 3:
		var spot: Vector3 = G.world.spots.get(there[0], Vector3(float(there[0]), 0, 0))   # a name and steps from it, or two numbers
		await view(M, Vector3(spot.x, 0, (spot.z if G.world.spots.has(there[0]) else 0.0) + float(there[1])), float(there[2]), float(there[4]) if there.size() > 4 else -.08)
	var P = G.player
	var f: Vector3 = P.facing()
	var at_: Vector3 = G.terrain.at(P.global_position + f * (44 if b[0] in ["supernova", "zeus", "furnace", "blackhole", "kame", "nuke", "moon", "meteor", "volcano", "dragon", "tornado", "tsunami"] else 13))
	herd(M, at_, "gloop", 3)
	herd(M, at_, "skeleton", 2)
	await G.wait(.3)
	var L: Dictionary
	if "/" in b[0]:
		var w := b[0].split("/")
		L = D.from_parts(w[0], w[1], w[2], w[3] if w.size() > 3 else "")
	else:
		L = D.leg_spell(b[0])
	var t := 0.0
	var next := 0.0
	for i in range(1, b.size()):
		while t < float(b[i]):
			if t >= next and (next == 0.0 or L.form == "beam" or L.leg in ["tidebind", "telek", "stonecall", "breath", "cleave"] or L.leg in P.CHARGED) or L.leg == "rainbow" and next < 1.0 and t > .5:
				next = t + .12 if L.leg != "rainbow" else (.01 if next == 0.0 else 9.0)
				if L.leg == "rainbow":
					at_ = G.terrain.at(P.global_position + P.facing() * 4 + Vector3(-3, 0, 0)) if next < 1.0 else G.terrain.at(P.global_position + P.facing() * 60)
				if L.form == "beam":
					G.magic.do_beam(L, P.hand(), at_ + Vector3(0, .8, 0), true)
				else:
					G.magic.cast(L, P.hand(), at_ + Vector3(0, .8, 0))
			if L.leg == "cleave" and there.size() > 3 and t < 1.7:   # one stroke, up and over
				P.pitch = -.22 + t * .28
			elif L.leg == "cleave" and t < 1.7:
				var u := t / 1.7 * TAU
				P.yaw = .15 + sin(u) * .34
				P.pitch = -.17 - cos(u) * .10
			elif L.leg == "cleave" and t < 2.0:
				if G.main.legends.hold.has("id"):
					G.main.legends._release()
				next = 99.0
			if L.leg in P.CHARGED and t > 3.0 and next < 90.0:
				if G.main.legends.hold.has("id"):
					G.main.legends._release()
				next = 99.0
			if L.leg == "haste":
				M.auto_in = Vector2(0, -1)
				P.qs = minf(62, P.qs + M.get_process_delta_time() * 20)
			await M.get_tree().process_frame
			t += M.get_process_delta_time()
		await snap(M, "%s%s_%d" % [b[0].replace("/", "-"), there[3] if there.size() > 3 else "", i])


func P_buff() -> void:
	G.player.buffs["fire"] = G.now + 20
	G.player.states["quick"] = G.now + 20
	G.player.qs = 40.0
