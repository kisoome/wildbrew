extends "res://scripts/ui.gd"
## The lively half of the interface: compass, loot cards, timers, conversations, map and wardrobe.
const LOOK = preload("res://scripts/look.gd")
var time := 0.0
var compass: Control
var chips: Control
var gauge: Control
var tracker: VBoxContainer
var track_sig := ""
var newbies := {}
var chip_max := {}
var pop := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var was_cool := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var pot_hit := -9.0
var fresh := false
var talk_c = null
var talk_id := ""
var talk_line := ""
var map_pick := ""
var spin := 0.4
var dragging := false
var hold_spin := 0.0
var mdl_view: Node3D
var pal_box: PanelContainer
var pal_l: Label
var pal_hp: ProgressBar
var join_msg := ""
var chat_v: VBoxContainer
var chat_log: VBoxContainer
var chat_in: LineEdit
var typing := false
var join_bad := false
var vendor := ""          # whose cart you are leaning on
var my_ip := []          # looked up once, when the door opens
const STATE := {"redbeat": ["Louder", "fire"], "bluebeat": ["Steady", "water"], "autobeat": ["It plays itself", "arcane"], "fly": ["Flying", "wind"], "titan": ["Titan strength", "earth"], "giant": ["Giant", "nature"], "quick": ["Quicksilver", "storm"], "invis": ["Unseen", "shadow"], "phoenix": ["Phoenix ward", "fire"], "feather": ["Featherfall", "wind"], "mist": ["Red mist", "blood"], "ambush": ["Next spell x3", "shadow"]}


# ------------------------------------------------------------ the frame around the game
func _hud() -> void:
	super()
	shb.visible = false
	quest_l.visible = false
	chips = Control.new()
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.draw.connect(_draw_chips)
	hud.add_child(place(chips, 0, 0, Vector2(28, 142)))
	compass = Control.new()
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass.draw.connect(_draw_compass)
	hud.add_child(place(compass, .5, 0, Vector2(0, 34)))
	gauge = Control.new()
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.draw.connect(_draw_gauge)
	hud.add_child(place(gauge, .5, 1, Vector2(0, -262)))
	place(bossb, .5, 0, Vector2(0, 82), Control.GROW_DIRECTION_BOTH)
	pal_box = PanelContainer.new()
	pal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pal_box.add_theme_stylebox_override("panel", box(Color(.08, .04, .16, .66), Color("ff9ad0", .7), 2, 12, 9))
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	pal_l = lab("", 16, Color("ffd8f0"))
	pal_hp = pbar(Color("ff7ab8"), 190, 14)
	pv.add_child(pal_l); pv.add_child(pal_hp)
	pal_box.add_child(pv)
	pal_box.visible = false
	hud.add_child(place(pal_box, 0, 0, Vector2(26, 138)))
	_chat_box()
	G.net.told.connect(func(t: String, bad: bool):
		join_msg = t
		join_bad = bad
		if open == "friend":
			show_panel("friend"))
	tracker = VBoxContainer.new()
	tracker.add_theme_constant_override("separation", 6)
	hud.add_child(place(tracker, 1, 0, Vector2(-24, 104), Control.GROW_DIRECTION_BEGIN))
	for i in 8:
		bar_i[i].pivot_offset = Vector2(31, 50)
	feed.add_theme_constant_override("separation", 6)


func _draw_chips() -> void:
	var p = G.player
	var l := []
	for e in p.buffs:
		if p.has_buff(e):
			l.append(["b" + e, D.BUFF[e][0], D.EL[e].mid, p.buffs[e] - G.now])
	for e in STATE:
		if p.has_state(e):
			l.append([e, STATE[e][0], D.EL[STATE[e][1]].mid, p.states[e] - G.now])
	for k in chip_max.keys():
		if not l.any(func(q): return q[0] == k):
			chip_max.erase(k)
	var y := 0.0
	for q in l:
		chip_max[q[0]] = maxf(chip_max.get(q[0], 0.1), q[3])
		var c := Vector2(15, y + 15)
		var w: float = f_body.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		chips.draw_style_box(box(Color(.08, .04, .16, .72), Color(0, 0, 0, 0), 0, 15, 0), Rect2(0, y, w + 78, 30))
		chips.draw_circle(c, 9.0 + sin(time * 5.0) * .8, q[2])
		chips.draw_arc(c, 12.5, -PI / 2, -PI / 2 + TAU * clampf(q[3] / chip_max[q[0]], 0, 1), 32, Color.WHITE, 3.0, true)
		chips.draw_string(f_body, Vector2(34, y + 21), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f4ecff"))
		chips.draw_string(f_body, Vector2(42 + w, y + 21), "%d" % ceili(q[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, q[2].lerp(Color.WHITE, .4))
		y += 35


func _draw_gauge() -> void:
	var p = G.player
	if not p.has_state("quick"):
		return
	var k: float = clampf(p.qs / 90.0, 0, 1)
	gauge.draw_arc(Vector2.ZERO, 54, PI, TAU, 48, Color(.08, .04, .16, .8), 13, true)
	gauge.draw_arc(Vector2.ZERO, 54, PI, PI + PI * maxf(k, .01), 48, Color("8ae8ff").lerp(Color("ffd23a"), k), 8, true)
	var a := PI + PI * k + sin(time * 40) * .02 * k
	gauge.draw_line(Vector2.ZERO, Vector2.from_angle(a) * 42, Color.WHITE, 3.5, true)
	gauge.draw_circle(Vector2.ZERO, 6, Color.WHITE)
	var s := "%d" % int(p.qs * 3.6)
	gauge.draw_string_outline(f_title, Vector2(-60, 28), s, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, 8, Color(.09, .04, .16))
	gauge.draw_string(f_title, Vector2(-60, 28), s, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, Color.WHITE)


func _mark_on(p: Vector3, col: Color, txt := "", big := false) -> void:
	var d: Vector3 = p - G.player.global_position
	var a := wrapf(atan2(-d.x, -d.z) - G.player.yaw, -PI, PI)
	var x := clampf(-a / 1.35, -1, 1) * 285.0
	var al := 1.0 if absf(x) < 284 else .55
	var c := Vector2(x, 0)
	var r := 10.0 if big else 7.0
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * .8, 0), c + Vector2(0, r), c + Vector2(-r * .8, 0)])
	var pts2 := PackedVector2Array([c + Vector2(0, -r - 4), c + Vector2(r * .8 + 4, 0), c + Vector2(0, r + 4), c + Vector2(-r * .8 - 4, 0)])
	compass.draw_colored_polygon(pts2, Color(.08, .03, .14, .9 * al))
	compass.draw_colored_polygon(pts, Color(col, al))
	if txt != "":
		compass.draw_string_outline(f_body, Vector2(x - 60, 33), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, 6, Color(.08, .03, .14, al))
		compass.draw_string(f_body, Vector2(x - 60, 33), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(col.lerp(Color.WHITE, .5), al))


func _town_on(p: Vector3, txt: String, far: float) -> void:
	var a := wrapf(atan2(-(p.x - G.player.global_position.x), -(p.z - G.player.global_position.z)) - G.player.yaw, -PI, PI)
	var x := -a / 1.35 * 285.0
	if absf(x) > 280.0:
		return
	var al := smoothstep(1600.0, 1200.0, far) * smoothstep(280.0, 230.0, absf(x))
	for z in [[1.4, Color(.08, .03, .14, .9 * al)], [1.0, Color(1, .92, .72, al)]]:
		var l := PackedVector2Array()
		for v in [[0, -7], [7, -1], [5, -1], [5, 6], [-5, 6], [-5, -1], [-7, -1]]:
			l.append(Vector2(x + v[0] * z[0], v[1] * z[0]))
		compass.draw_colored_polygon(l, z[1])
	if absf(x) < 46.0:
		var s := "%s  %d m" % [txt, int(far)]
		var b := al * smoothstep(46.0, 30.0, absf(x))
		compass.draw_string_outline(f_body, Vector2(x - 100, 30), s, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 6, Color(.08, .03, .14, b))
		compass.draw_string(f_body, Vector2(x - 100, 30), s, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color(1, .96, .84, b))


func _draw_compass() -> void:
	compass.draw_style_box(box(Color(.08, .04, .16, .50), Color(0, 0, 0, 0), 0, 11, 0), Rect2(-300, -11, 600, 22))
	for i in 24:
		var a := wrapf(i * TAU / 24.0 - G.player.yaw, -PI, PI)
		var x := -a / 1.35 * 285.0
		if absf(x) > 288:
			continue
		var f := 1.0 - pow(absf(x) / 290.0, 3)
		if i % 6 == 0:
			var s: String = ["N", "W", "S", "E"][i / 6]
			compass.draw_string_outline(f_title, Vector2(x - 20, 9), s, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, 8, Color(.08, .03, .14, f))
			compass.draw_string(f_title, Vector2(x - 20, 9), s, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color(1, .92, .7, f))
		else:
			compass.draw_line(Vector2(x, -4), Vector2(x, 4), Color(1, 1, 1, .4 * f), 2)
	var P: Vector3 = G.player.global_position
	for n in TOWNS:      # a town over the hill
		var c: Vector3 = G.world.spots[n]
		var far := Vector2(c.x - P.x, c.z - P.z).length()
		if n != "harbour" and far > 90.0 and far < 1600.0:
			_town_on(c, G.life.PLACES[n].get_slice(",", 0), far)
	for h in G.world.hearts:
		if h.visible and h.global_position.distance_to(P) < 420:
			_mark_on(h.global_position, Color("ff6ad0"))
	if G.luna.on:      # something blinks over there
		var s: Vector3 = G.luna.post.where()
		var far := Vector2(s.x - P.x, s.z - P.z).length()
		if far > 24.0:
			_mark_on(s, Color("ffd38a"), "%s%d m" % ["Old landing  " if G.luna.post.found else "?  ", int(far)])
	if G.duel.phase != "wilds":   # out there you have to find each other
		for id in G.net.pals:
			if G.net.pals[id].node.away():      # up there, or down here while you are up there
				_mark_on(G.luna.towards(G.net.pals[id].node.np), call("colour", id), "%s  %s" % [G.net.pals[id].name, "down there" if G.luna.on else "on the moon"], true)
				continue
			if G.net.pals[id].node.hidden():
				continue
			var F: Vector3 = G.net.pals[id].node.global_position
			_mark_on(F, call("colour", id), "%s  %d m" % [G.net.pals[id].name, int(F.distance_to(P))], true)
	if G.duel.on:
		for i in G.duel.things:
			var q: Dictionary = G.duel.things[i]
			var far: float = Vector2(q.p.x - P.x, q.p.z - P.z).length()
			if q.kind == 1 and q.whose in [0, G.net.me]:
				_mark_on(q.p, Color("ffd23a"), "%d m" % int(far), q.whose == 0)
			elif q.kind == 0 and far < 95.0:
				_mark_on(q.p, Color("8af0ff"))
	if G.sandbox or G.duel.on:
		return
	for id in G.main.saga.sellers:
		var e: Dictionary = G.main.saga.sellers[id]
		if G.main.saga.here(id) and e.fig.visible and e.down and e.fig.global_position.distance_to(P) < 130:
			_mark_on(G.main.saga.where(id), Color("8affb0"))
	for id in G.life.folk:
		var c = G.life.folk[id]
		if is_instance_valid(c) and G.life.ready(id) and c.global_position.distance_to(P) < 160:
			_mark_on(c.global_position, Color("ffd23a"))
	if G.tut >= 4 and G.done.is_empty() and G.quests.is_empty():
		var s: Vector3 = G.world.spots["wizards"]
		_mark_on(s, Color("ffd23a"), "%d m" % int(s.distance_to(P)), true)
	for i in range(G.quests.size() - 1, -1, -1):
		var s = G.life.spot_of(G.quests[i])
		if s != null:
			_mark_on(s, Color("8af0ff") if i == 0 else Color("a8a0d8"), "%d m" % int(Vector2(s.x - P.x, s.z - P.z).length()) if i == 0 else "", i == 0)


func _track() -> void:
	var sig := ""
	for q in G.quests:
		sig += "%s%d;" % [q.text, q.got]
	if sig == track_sig:
		return
	track_sig = sig
	for c in tracker.get_children():
		c.queue_free()
	for i in mini(4, G.quests.size()):
		var q: Dictionary = G.quests[i]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", box(Color(.08, .04, .16, .62 if i == 0 else .40), Color("8af0ff") if i == 0 else Color(1, 1, 1, .12), 2 if i == 0 else 1, 12, 9))
		pc.size_flags_horizontal = Control.SIZE_SHRINK_END
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		var l := lab(q.text, 16 if i == 0 else 14, Color("fff4dc") if i == 0 else Color("cfc4e4"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(l)
		if q.need > 1:
			var b := pbar(Color("8af0ff"), 190, 9)
			b.value = float(q.got) / q.need
			var h := HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_END
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(b)
			h.add_child(lab("%d/%d" % [q.got, q.need], 14, Color("8af0ff")))
			v.add_child(h)
		pc.add_child(v)
		tracker.add_child(pc)


func _process(dt: float) -> void:
	time += dt
	super(dt)
	if panel and open != "":
		panel.queue_redraw()
		if open == "map" and is_instance_valid(map_o):
			map_o.queue_redraw()
	if mdl_view and is_instance_valid(mdl_view):
		hold_spin = maxf(0, hold_spin - dt)
		if not dragging and hold_spin <= 0:
			spin += dt * .35
		mdl_view.rotation.y = spin
	_keep_line()
	if G.player == null or not hud.visible:
		return
	hud.modulate.a = move_toward(hud.modulate.a, 1.0 if open in ["", "sandbox"] else 0.0, dt * 6)
	chips.queue_redraw()
	compass.queue_redraw()
	gauge.queue_redraw()
	_track()
	var p = G.player
	chat_v.visible = G.main.playing and (typing or hud.visible)
	for i in 8:
		var ic = bar_i[i]
		var on: bool = i == p.sel
		var c: float = ic.cool
		if was_cool[i] > .02 and c <= .02 or was_cool[i] < c - .3:
			pop[i] = 1.0
		was_cool[i] = c
		pop[i] = maxf(0, pop[i] - dt * 5)
		var s: float = (1.36 if on else .92) + pop[i] * .16
		ic.scale = ic.scale.lerp(Vector2.ONE * s, minf(1, dt * 16))
		var dim := Color.WHITE if on else Color(.80, .78, .88, .86)
		if G.bar[i] != null and G.bar[i].mana > p.mana and not G.rules.mana:
			dim = Color(.55, .6, .95, .7)
		ic.modulate = ic.modulate.lerp(dim, minf(1, dt * 12))
		if on:
			ic.queue_redraw()
		var k: Label = ic.get_parent().get_child(1)
		k.modulate = Color("ffe27a") if on else Color(1, 1, 1, .7)


# ------------------------------------------------------------ found things: small cards in the corner
func found_ing(id: String) -> void:
	newbies[id] = true


func loot(id: String, n: int) -> void:
	var isnew: bool = newbies.has(id)
	newbies.erase(id)
	if loots.has(id) and is_instance_valid(loots[id].l) and not isnew:
		loots[id].n += n
		loots[id].cnt.text = "+%d" % loots[id].n
		loots[id].t = 3.0
		_bump(loots[id].l)
		return
	var c: Color = D.RCOL[D.ING[id][1]]
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pc.add_theme_stylebox_override("panel", box(Color(.08, .04, .16, .78), Color("ffd23a") if isnew else Color(c, .55), 3 if isnew else 1, 14, 5))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	var t := TextureRect.new()
	t.texture = G.icon("i_" + id); t.custom_minimum_size = Vector2(46, 46); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(t)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	if isnew:
		v.add_child(lab("New", 13, Color("ffd23a")))
	v.add_child(lab(D.ING[id][0], 17, c))
	h.add_child(v)
	var cnt := lab("+%d" % n, 18, Color.WHITE)
	h.add_child(cnt)
	pc.add_child(h)
	feed.add_child(pc)
	pc.modulate.a = 0
	pc.scale = Vector2(.6, .6)
	pc.pivot_offset = Vector2(0, 28)
	var tw := pc.create_tween()
	tw.tween_property(pc, "modulate:a", 1.0, .12)
	tw.parallel().tween_property(pc, "scale", Vector2.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if loots.has(id) and is_instance_valid(loots[id].l):
		loots[id].l.queue_free()
	loots[id] = {"l": pc, "n": n, "t": 5.0 if isnew else 3.0, "cnt": cnt}
	if loots.size() > 7:
		loots[loots.keys()[0]].t = 0.0


func _bump(c: Control) -> void:
	c.scale = Vector2.ONE * 1.12
	c.create_tween().tween_property(c, "scale", Vector2.ONE, .18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func quest_step(q: Dictionary) -> void:
	toast("%s   %d/%d" % [q.text, q.got, q.need], Color("8af0ff"))
	Sfx.ui("hover", -6, 1.0 + .5 * float(q.got) / q.need)


func quest_done(q: Dictionary) -> void:
	Sfx.ui("quest", -3)
	banner("Quest complete", "%s     +%d gold" % [q.text, q.gold], Color("ffd766"))


# ------------------------------------------------------------ buttons that enjoy being pressed
func btn(t: String, cb: Callable, sz := 17) -> Button:
	var b := super(t, cb, sz)
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.pivot_offset = b.size * .5
			b.z_index = 1
			b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.06, .10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func():
		b.z_index = 0
		b.create_tween().tween_property(b, "scale", Vector2.ONE, .12))
	b.button_down.connect(func():
		b.pivot_offset = b.size * .5
		b.create_tween().tween_property(b, "scale", Vector2.ONE * .93, .05))
	b.button_up.connect(func():
		if is_instance_valid(b) and b.is_inside_tree():
			b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.04, .10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return b


var mirror_ok := false      # only for taking pictures of it


func mirror_here() -> bool:
	return G.sandbox and not G.duel.on and not G.duel.lobby


func show_panel(n: String) -> void:
	if n == "style" and G.main.playing and not mirror_ok:      # who you are is settled before you set out. Unless it is only the sandbox
		if not mirror_here():
			return
		if G.player.form != "" or G.player.kin.gone() or G.player.dead:
			toast("Turn back into yourself first", Color("ffb0a0"), "deny")
			return
	var was := open
	mdl_view = null
	super(n)
	match n:
		"talk": _talk()
		"map": _map()
		"style": _style()
		"friend": _friend()
		"stall": _stall()
		"ending": _ending()
	if n != "talk":
		panel.draw.connect(_motes.bind(panel))
	if was != n:
		Sfx.ui("page", -9)
		var p := panel
		p.modulate.a = 0.0
		p.scale = Vector2.ONE * .965
		p.pivot_offset = root.size * .5
		var tw := p.create_tween()
		tw.tween_property(p, "modulate:a", 1.0, .12)
		tw.parallel().tween_property(p, "scale", Vector2.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## fireflies behind every page
func _motes(p: Control) -> void:
	var s := root.size
	for i in 34:
		var x := fposmod(i * 197.3 + time * (6.0 + i % 5 * 3.0), s.x + 40) - 20
		var y := fposmod(i * 113.7 - time * (9.0 + i % 7 * 3.0), s.y + 40) - 20
		x += sin(time * .8 + i) * 18
		var a := .10 + .22 * (.5 + .5 * sin(time * 1.7 + i * 2.1))
		var c := [Color("ffd23a"), Color("ff8ad8"), Color("8af0ff")][i % 3] as Color
		p.draw_circle(Vector2(x, y), 5.0 + i % 3 * 2, Color(c, a * .28))
		p.draw_circle(Vector2(x, y), 2.0 + i % 3 * .6, Color(c, a * 2.2))


# ------------------------------------------------------------ cauldron: a real pot that reacts
func _cauldron() -> void:
	super()
	var pot := Control.new()
	pot.custom_minimum_size = Vector2(0, 128)
	pot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pot.draw.connect(_draw_pot.bind(pot))
	var frame_v: Control = panel.get_child(1).get_child(0)
	var right: Control = frame_v.get_child(1).get_child(1)
	right.add_child(pot)
	right.move_child(pot, 1)
	if fresh and last_made:
		fresh = false
		var card: Control = right.get_child(-1)
		await get_tree().process_frame
		if is_instance_valid(card):
			card.pivot_offset = card.size * .5
			card.scale = Vector2.ONE * .3
			card.rotation = -.12
			var tw := card.create_tween()
			tw.tween_property(card, "scale", Vector2.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(card, "rotation", 0.0, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _brew_col() -> Color:
	if rec.is_empty():
		return D.EL[last_made.el].mid if last_made else Color("5a4a8a")
	var c := Color(0, 0, 0)
	for i in rec:
		c += D.EL[D.ING[i][3]].mid / rec.size()
	c.s = clampf(c.s * 1.5, .3, 1)
	return Color(c, 1)


func _draw_pot(p: Control) -> void:
	p.queue_redraw()
	var c := Vector2(p.size.x * .5, 58)
	var col := _brew_col()
	var hit := clampf(1.0 - (time - pot_hit) * 1.6, 0, 1)
	var j := sin(time * 34) * 5 * hit
	c.x += j
	var W := 118.0
	var ell := func(o: Vector2, a: float, b: float, k: Color, from := 0.0, to := TAU):
		var pts := PackedVector2Array()
		for i in 41:
			var t := lerpf(from, to, i / 40.0)
			pts.append(o + Vector2(cos(t) * a, sin(t) * b))
		p.draw_colored_polygon(pts, k)
	for i in 5:   # little flames
		var x := (i - 2) * 34.0
		var hh := 20 + 8 * sin(time * 9 + i * 2)
		p.draw_colored_polygon(PackedVector2Array([c + Vector2(x - 11, 72), c + Vector2(x + sin(time * 7 + i) * 4, 72 - hh), c + Vector2(x + 11, 72)]), Color("ff8a2a"))
		p.draw_colored_polygon(PackedVector2Array([c + Vector2(x - 6, 72), c + Vector2(x + sin(time * 7 + i) * 3, 72 - hh * .55), c + Vector2(x + 6, 72)]), Color("ffe07a"))
	ell.call(c, W + 4, 66.0, Color("120a20"), 0.0, PI)
	ell.call(c, W - 2, 60.0, Color("3a2f52"), 0.0, PI)
	ell.call(c + Vector2(-34, 4), 40.0, 34.0, Color("4d4070"), .2, PI - .2)
	ell.call(c, W + 10, 25.0, Color("120a20"))
	ell.call(c, W + 5, 21.0, Color("5a4c7e"))
	ell.call(c + Vector2(0, 2), W - 8, 16.0, col.darkened(.35))
	ell.call(c + Vector2(0, 3), W - 13, 13.0 + sin(time * 3) * .8, col)
	ell.call(c + Vector2(sin(time * .9) * 20, 2), W * .45, 6.0, col.lightened(.35))
	for i in 9:
		var ph := fposmod(time * (.5 + i % 4 * .13) + i * .37, 1.0)
		var x := sin(i * 2.4) * W * .72
		var r := (3.0 + i % 4 * 2.2) * (1.0 - ph * .3)
		var q := c + Vector2(x + sin(time * 3 + i) * 4, 3 - ph * (30 + 34 * hit))
		p.draw_circle(q, r + 2, Color(.07, .03, .13, 1.0 - ph))
		p.draw_circle(q, r, Color(col.lightened(.25), 1.0 - ph))
		p.draw_circle(q + Vector2(-r * .3, -r * .35), r * .3, Color(1, 1, 1, .9 * (1.0 - ph)))
	for i in rec.size():   # what you threw in, bobbing about
		var x := (i - (rec.size() - 1) * .5) * 46.0
		var y := -16 + sin(time * 2.6 + i * 1.7) * 4 - (sin(hit * PI) * 26 if i == rec.size() - 1 else 0.0)
		p.draw_texture_rect(G.icon("i_" + rec[i]), Rect2(c + Vector2(x - 20, y - 20), Vector2(40, 40)), false)


func brew() -> void:
	fresh = true
	pot_hit = time
	super()


func ing_btn(id: String, n: int, cb: Callable, px := 74.0) -> Button:
	return super(id, n, func():
		pot_hit = time
		cb.call(), px)


# ------------------------------------------------------------ talking
func talk(c, id: String) -> void:
	talk_c = c
	talk_id = id
	var w = G.life.wish(id)
	var F: Array = G.life.FOLK[id]
	if G.sandbox or w == null:
		talk_line = F[4].pick_random()
	elif G.life.active(w.id):
		talk_line = ["Any luck? You wanted to: ", "Still waiting on you to: ", "Remember: "].pick_random() + w.text.to_lower() + "."
	else:
		talk_line = w.say
	Sfx.at("voice", c.mid(), -2, .8 + .06 * (G.life.FOLK.keys().find(id) % 8))
	show_panel("talk")


func _talk() -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(Color(.10, .06, .18, .94), LINE, 3, 22, 22))
	pc.custom_minimum_size = Vector2(900, 200)
	panel.add_child(place(pc, .5, 1, Vector2(0, -40), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	v.add_child(lab(G.life.FOLK[talk_id][0], 26, D.EL[G.life.FOLK[talk_id][2]].mid.lightened(.25), true))
	var l := lab(talk_line, 20, Color("fff8ec"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(850, 84)
	v.add_child(l)
	l.visible_ratio = 0
	l.create_tween().tween_property(l, "visible_ratio", 1.0, talk_line.length() * .014)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var w = G.life.wish(talk_id)
	if not G.sandbox and G.life.ready(talk_id):
		var y := btn("  I'll do it  ", func():
			G.life.accept(talk_id)
			close(), 20)
		y.add_theme_stylebox_override("normal", box(Color("d07a1e"), Color("ffe07a"), 3, 14, 10))
		h.add_child(y)
		h.add_child(btn("Not now", close, 20))
		var g := lab("   %d gold" % w.gold, 18, Color("ffd766"))
		h.add_child(g)
		for i in w.get("gives", "").split(" ", false):
			var t := TextureRect.new()
			t.texture = G.icon("i_" + i); t.custom_minimum_size = Vector2(42, 42); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.tooltip_text = D.ING[i][0]
			h.add_child(t)
	else:
		h.add_child(btn("Goodbye", close, 20))
		if FERRY.has(talk_id):
			h.add_child(btn(FERRY[talk_id][1], func(): G.main.travel(FERRY[talk_id][0]), 20))
		if not G.sandbox and w == null:
			h.add_child(btn("Heard anything lately?", func():
				talk_line = G.life.FOLK[talk_id][4].pick_random()
				show_panel("talk"), 20))


# ------------------------------------------------------------ map and journal
const MAP := 700.0
const TALL := 12288.0      # metres from its top to its bottom
const TOWNS := ["capital", "harbour", "village", "amberfield", "mossbeck", "frosthollow", "oasis", "saltmarrow", "windwhistle", "highward", "ward_n1", "ward_e1", "ward_s1", "ward_w1"]
const FERRY := {"piet": ["ward_pier", "Sail to Wardholm"], "jonna": ["harbour", "Sail to Highmere"]}
const CAVES := ["mine", "icecave", "lavatube", "crypt", "serpents", "tomb"]
var map_z := 1.5             # how close, and which spot is in the middle
var map_c := Vector2.ZERO
var map_t: TextureRect
var map_o: Control
var map_down := Vector2(-1, -1)
var map_moved := false
var blown := {}              # kettles that were lit since you last looked: how far the steam has cleared
var map_ms := 0


func _on_map(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) - map_c) * map_z * MAP / TALL + Vector2(MAP, MAP) * .5


func _map_fit() -> void:
	var see := TALL * .5 / map_z
	map_c.x = clampf(map_c.x, minf(0.0, see - 4096.0), maxf(0.0, 4096.0 - see))
	map_c.y = clampf(map_c.y, see - 4096.0, 8192.0 - see)
	map_t.size = Vector2(MAP * 8192.0 / TALL, MAP) * map_z
	map_t.position = _on_map(Vector3(-4096, 0, -4096))


## what is under the mouse and can be named
func _map_at(m: Vector2) -> String:
	var best := 17.0
	var hit := ""
	for n in G.life.PLACES:
		if G.world.spots.has(n) and _marked(n):
			var d := _on_map(G.world.spots[n]).distance_to(m)
			if d < best:
				best = d
				hit = n
	return hit


func _been(n: String) -> bool:
	return G.places.has(n) or G.sandbox


## been there, seen it from a lookout, or everybody knows it
func _marked(n: String) -> bool:
	return _been(n) or G.life.charted(G.world.spots[n])


## the steam on it: gone where a kettle is lit, and blowing off where one has just been
func _steam() -> void:
	var m: ShaderMaterial = map_t.material
	var dt := clampf((Time.get_ticks_msec() - map_ms) * .001, 0.0, .1)
	map_ms = Time.get_ticks_msec()
	var l := PackedFloat32Array()
	for i in range(1, 11):
		var on: bool = G.life.lit(i)
		if on and blown.has(i):
			blown[i] += dt / 2.2
			if blown[i] >= 1.0:
				blown.erase(i)
		l.append(0.0 if not on else smoothstep(0.0, 1.0, blown.get(i, 1.0)))
	m.set_shader_parameter("lit", l)
	m.set_shader_parameter("open_all", float(G.sandbox))
	m.set_shader_parameter("metres", TALL / MAP / map_z)
	m.set_shader_parameter("now", time)


func _map_in(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var was: Vector2 = (ev.position - Vector2(MAP, MAP) * .5) * TALL / MAP / map_z + map_c
			map_z = clampf(map_z * (1.25 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else .8), 1.0, 13.0)
			map_c = was - (ev.position - Vector2(MAP, MAP) * .5) * TALL / MAP / map_z
			_map_fit()
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				map_down = ev.position
				map_moved = false
			else:
				var n := _map_at(ev.position)
				if not map_moved and n != "":
					if _been(n):
						G.main.travel(n)
					else:
						G.ui.toast("You have to walk there once first", Color("ffb0a0"), "deny")
				map_down = Vector2(-1, -1)
	elif ev is InputEventMouseMotion:
		if map_down.x >= 0 and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if map_moved or ev.position.distance_to(map_down) > 5.0:
				map_moved = true
				map_c -= ev.relative * TALL / MAP / map_z
				_map_fit()
			return
		var n := _map_at(ev.position)
		if n != map_pick and n != "":
			Sfx.ui("hover", -16)
		map_pick = n


func _map() -> void:
	var v := frame("Map and journal", Vector2(1180, 790))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(MAP, MAP)
	holder.clip_contents = true
	h.add_child(holder)
	map_pick = ""
	map_c = Vector2(0, 2048 if map_z < 1.2 else 0) if G.player.global_position.z < 4096.0 or G.player.global_position.y > 5000.0 else Vector2(0, 6144)      # the land you are on
	map_t = TextureRect.new()
	map_t.texture = load("res://data/map.png")
	map_t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	map_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_t.material = ShaderMaterial.new()
	map_t.material.shader = load("res://shaders/chart.gdshader")
	var ks := PackedVector2Array()
	for i in range(1, 11):
		var c: Vector3 = G.world.spots["sky%d" % i]
		ks.append(Vector2(c.x, c.z))
	map_t.material.set_shader_parameter("kettle", ks)
	map_ms = Time.get_ticks_msec()
	if not blown.is_empty():
		Sfx.ui("kettle", -12)
	holder.add_child(map_t)
	_map_fit()
	_steam()
	var ov := Control.new()
	ov.size = Vector2(MAP, MAP)
	ov.draw.connect(_draw_map.bind(ov))
	ov.gui_input.connect(_map_in)
	holder.add_child(ov)
	map_o = ov
	var rv := VBoxContainer.new()
	rv.custom_minimum_size = Vector2(420, 0)
	rv.add_theme_constant_override("separation", 9)
	h.add_child(rv)
	if G.duel.on:
		rv.add_child(lab("The duel", 24, Color("8af0ff"), true))
		var l := lab("Gold marks are chests with a legendary scroll. The stronger a legendary, the more of them it takes. One is yours alone. The others are guarded, and go to whoever gets there first.\n\nShards show up on the compass when you are close, and glow blue.\n\nThe map is under steam. Climb a kettle tower to blow it off the land around.\n\nNo shortcuts: you walk." if G.duel.phase == "wilds" else "Nothing to find in here except each other.", 16, Color("cfc4e4"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(l)
		return
	rv.add_child(lab("Click a place you have found to travel there\nWheel: closer and further     Drag: look around\nThe walled island lies to the south", 15, Color("b8a8d8")))
	if not G.sandbox:
		var n_ := range(1, 11).filter(func(i): return G.life.lit(i)).size()
		var kl := lab("Kettle towers lit: %d of 10%s" % [n_, "" if n_ == 10 else ". Climb one to blow the steam off the land around it"], 15, Color("ffd38a"))
		kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(kl)
	rv.add_child(lab("Journal", 24, Color("8af0ff"), true))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(420, 545)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(sc)
	var jl := VBoxContainer.new()
	jl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(jl)
	if not G.sandbox:
		_door_card(jl)
	if G.quests.is_empty():
		var l := lab("Nothing promised to anyone. Look for people with a gold mark over their heads. Elder Moss lives by the tower in Thistledown.", 16, Color("cfc4e4"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		jl.add_child(l)
	for i in G.quests.size():
		var q: Dictionary = G.quests[i]
		var b := btn("", func():
			G.quests.erase(q)
			G.quests.push_front(q)
			track_sig = ""
			show_panel("map"))
		b.custom_minimum_size = Vector2(400, 74)
		b.add_theme_stylebox_override("normal", box(Color(.17, .11, .28), Color("8af0ff") if i == 0 else Color(.35, .27, .48), 2, 12, 9))
		var qv := VBoxContainer.new()
		qv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qv.position = Vector2(14, 8)
		var l := lab(q.text, 16, Color("fff4dc"))
		qv.add_child(l)
		qv.add_child(lab("%s     %d/%d     %d gold" % [G.life.FOLK[q.who][0] if q.has("who") else "Mogwort's bounty", q.got, q.need, q.gold], 14, Color("b8a8d8")))
		b.add_child(qv)
		jl.add_child(b)
	jl.add_child(lab("Quests finished: %d     Places found: %d of %d" % [G.done.size(), G.places.keys().filter(func(n): return G.life.PLACES.has(n)).size(), G.life.PLACES.size()], 14, Color("b8a8d8")))


## towns are houses, lookouts are towers, the ways down are doors, and everything else is a dot
func _sign(o: Control, q: Vector2, n: String, k: float, c: Color, seen: bool) -> void:
	var dark := Color(.08, .03, .14)
	var shape := func(l: Array, col: Color, s: float) -> void:
		var a := PackedVector2Array()
		for v in l:
			a.append(q + Vector2(v[0], v[1]) * k * s)
		o.draw_colored_polygon(a, col)
	if n in TOWNS or n == "home":
		var l := [[0, -9], [9, -1], [6.5, -1], [6.5, 7], [-6.5, 7], [-6.5, -1], [-9, -1]]
		shape.call(l, dark, 1.36 if n != "capital" else 1.95)
		shape.call(l, c, 1.0 if n != "capital" else 1.5)
	elif seen and n.begins_with("sky"):
		var l := [[-6, -9], [6, -9], [3.2, -4], [3.2, 7], [-3.2, 7], [-3.2, -4]]
		shape.call(l, dark, 1.4)
		shape.call(l, c, 1.0)
	elif seen and n in CAVES:
		o.draw_circle(q, 9 * k, dark)
		o.draw_circle(q, 6.8 * k, c)
		o.draw_circle(q + Vector2(0, .5) * k, 3.4 * k, dark)
		o.draw_rect(Rect2(q + Vector2(-3.4, .5) * k, Vector2(6.8, 4.6) * k), dark)
	else:
		o.draw_circle(q, 7.0 * k, dark)
		o.draw_circle(q, 5.0 * k, c)
		if not seen:
			o.draw_string(f_body, q + Vector2(-10, 4), "?", HORIZONTAL_ALIGNMENT_CENTER, 20, 11, Color(.1, .05, .16))


func _name_first(z: Array) -> int:
	return (0 if z[1] == "capital" else 1 if z[1] in TOWNS else 2 if z[1] == "home" else 3) * 2 + int(not z[2])


func _draw_map(o: Control) -> void:
	_steam()
	var out := func(p: Vector2, s: String, sz: int, c: Color):
		o.draw_string_outline(f_title, p + Vector2(-120, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 240, sz, 8, Color(.08, .03, .14))
		o.draw_string(f_title, p + Vector2(-120, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 240, sz, c)
	var names := []
	var k := clampf(.72 + map_z * .16, .85, 1.35)
	for n in G.life.PLACES:
		if not G.world.spots.has(n):
			continue
		var q := _on_map(G.world.spots[n])
		if not Rect2(-20, -20, MAP + 40, MAP + 40).has_point(q):
			continue
		var been := _been(n)
		var seen := _marked(n)
		if not seen:
			if n.begins_with("sky"):      # you can see those from anywhere: something to walk to
				o.draw_circle(q, 13.0 * k, Color(.09, .05, .16, .75))
				_sign(o, q, n, k * .95, Color("9a86c4"), true)
			continue
		_sign(o, q, n, k * (1.3 if map_pick == n else 1.0), Color("ffe07a") if been else (Color("d8d0e8") if seen else Color(.5, .46, .6)), seen)
		if seen and n != map_pick and (n in TOWNS and n != "harbour" or map_z > 2.6):
			names.append([q, n, been])
	# towns first, then where you have been. A name that would lie on another waits until you look closer
	names.sort_custom(func(a, b): return _name_first(a) < _name_first(b))
	var taken := []
	for z in names:
		var s: String = G.life.PLACES[z[1]].get_slice(",", 0)
		var sz := 17 if z[1] in TOWNS else 14
		var w := f_title.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var at_: Vector2 = z[0] + Vector2(0, 24 * k)
		var room := Rect2(at_ + Vector2(-w * .5 - 3, -sz), Vector2(w + 6, sz + 4))
		if taken.any(func(r): return r.intersects(room)):
			continue
		taken.append(room)
		out.call(at_, s, sz, Color("fff4dc") if z[2] else Color("cfc4e4"))
	for h in G.world.hearts:
		if h.visible and G.life.charted(h.global_position):
			var q := _on_map(h.global_position)
			o.draw_circle(q, 8 + sin(time * 4) * 1.5, Color("ff5ac8", .5))
			o.draw_circle(q, 4.5, Color("ff8ae0"))
	if not G.sandbox:
		for id in G.life.folk:
			var c = G.life.folk[id]
			if is_instance_valid(c) and G.life.ready(id) and (G.places.has(G.life.FOLK[id][1])):
				var q := _on_map(c.global_position) + Vector2(0, -8 + sin(time * 4) * 2)
				out.call(q, "!", 22, Color("ffd23a"))
	for i in range(G.quests.size() - 1, -1, -1):
		var s = G.life.spot_of(G.quests[i])
		if s != null:
			var q := _on_map(s)
			o.draw_arc(q, 14 + sin(time * 3) * 2, 0, TAU, 32, Color("8af0ff") if i == 0 else Color("a8a0d8"), 3, true)
	if G.duel.phase != "wilds":
		for id in G.net.pals:
			if G.net.pals[id].node.hidden() or G.net.pals[id].node.np.y > 5000.0:
				continue
			var fq := _on_map(G.net.pals[id].node.global_position)
			o.draw_circle(fq, 11, Color(.08, .03, .14))
			o.draw_circle(fq, 8, call("colour", id))
			out.call(fq + Vector2(0, -15), G.net.pals[id].name, 18, Color("ffd8f0"))
	for i in G.duel.things:
		var t: Dictionary = G.duel.things[i]
		if t.kind == 1 and t.whose in [0, G.net.me]:
			var tq := _on_map(t.p)
			o.draw_circle(tq, 9, Color(.08, .03, .14))
			o.draw_circle(tq, 6.5, Color("ffd23a"))
			out.call(tq + Vector2(0, -13), "scroll" if t.whose == 0 else "your scroll", 14, Color("ffe6a0"))
	var p := _on_map(G.luna.down(G.player.global_position))
	var f := Vector2(G.player.facing().x, G.player.facing().z)
	var s2 := f.orthogonal()
	o.draw_colored_polygon(PackedVector2Array([p + f * 17, p - f * 11 + s2 * 11, p - f * 5, p - f * 11 - s2 * 11]), Color(.08, .03, .14))
	o.draw_colored_polygon(PackedVector2Array([p + f * 12, p - f * 8 + s2 * 7.5, p - f * 4, p - f * 8 - s2 * 7.5]), Color("ff5a6a"))
	if map_pick != "":
		var q := _on_map(G.world.spots[map_pick])
		out.call(q + Vector2(0, -16 if q.y > 40 else 32), G.life.PLACES[map_pick], 20, Color("fff4dc"))


# ------------------------------------------------------------ wardrobe
func _style() -> void:   # (mirror.gd)
	pass


## arms down, one hand up: nobody models in a T-pose
func _stand(m: Node3D) -> void:
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	for q in [["armL", Vector3(.05, 0, .10)], ["armR", Vector3(-.5, 0, -.25)], ["foreR", Vector3(-1.1, 0, 0)], ["foreL", Vector3(-.25, 0, 0)], ["head", Vector3(0, .1, .06)], ["hat3", Vector3(0, 0, .2)]]:
		var i := sk.find_bone(q[0])
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion.from_euler(q[1]))


func _restyle() -> void:
	pass


func _set_look(k: String, i: int) -> void:
	var l: Dictionary = LOOK.full(G.look)
	l[k] = i
	G.look = l
	_restyle()


# ------------------------------------------------------------ title and pause
func _title() -> void:
	super()
	var v: Control = panel.get_child(1)
	var b := btn("Wardrobe", func(): show_panel("style"), 24)
	b.custom_minimum_size = Vector2(330, 58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_override("font", f_title)
	v.add_child(b)
	v.move_child(b, v.get_child_count() - 2)
	var cb := btn("Colosseum (duels)", func(): set("mode_", "duel"); _open_door("arena"), 24)
	cb.custom_minimum_size = Vector2(330, 58)
	cb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cb.add_theme_font_override("font", f_title)
	cb.add_theme_color_override("font_color", Color("ffd23a"))
	v.add_child(cb)
	v.move_child(cb, v.get_child_count() - 3)
	var wb := btn("Boss waves", _waves_door, 24)
	wb.custom_minimum_size = Vector2(330, 58)
	wb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	wb.add_theme_font_override("font", f_title)
	wb.add_theme_color_override("font_color", Color("ff9a7a"))
	v.add_child(wb)
	v.move_child(wb, v.get_child_count() - 3)
	var fb := btn("Play with friends", func(): join_msg = ""; show_panel("friend"), 24)
	fb.custom_minimum_size = Vector2(330, 58)
	fb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fb.add_theme_font_override("font", f_title)
	fb.add_theme_color_override("font_color", Color("ffb0d8"))
	v.add_child(fb)
	v.move_child(fb, v.get_child_count() - 3)
	for i in v.get_child_count():   # everything arrives one after another
		var c: Control = v.get_child(i)
		c.modulate.a = 0
		var tw := c.create_tween()
		tw.tween_interval(i * .07)
		tw.tween_property(c, "modulate:a", 1.0, .3)


func _pause() -> void:
	super()
	var v: Control = panel.get_child(1).get_child(0)
	for q in [["Map and journal   M", "map"]] + ([["Wardrobe", "style"]] if mirror_here() else []):
		var b := btn(q[0], func(): show_panel(q[1]), 20)
		v.add_child(b)
		v.move_child(b, 2)
	if not G.net.client:
		var t: String = "Friends: %d here" % G.net.pals.size() if G.net.live else ("Friends: waiting" if G.net.hosting else "Open this game to friends")
		var fb := btn(t, func(): join_msg = ""; show_panel("friend"), 20)
		fb.add_theme_color_override("font_color", Color("ffb0d8"))
		v.add_child(fb)
		v.move_child(fb, 2)
	if G.duel.on:
		if not G.net.client:
			var x := btn("End the match", func(): close(); G.duel.enough(), 20)
			x.add_theme_color_override("font_color", Color("ffb0a0"))
			v.add_child(x)
			v.move_child(x, 2)
	else:
		var d := btn("Colosseum" if G.duel.lobby else "Duel and boss waves", func(): show_panel("duel"), 20)
		d.add_theme_color_override("font_color", Color("ffe07a"))
		v.add_child(d)
		v.move_child(d, 2)


# ------------------------------------------------------------ playing together
## the colosseum, set up for the other game. Works alone too, so it does not matter if nobody can get in
func _waves_door() -> void:
	set("mode_", "waves")
	G.main.begin("arena")
	if G.net.host() == "":
		my_ip = G.net.addresses().map(func(q): return q[0])
	show_panel("duel")


func _open_door(mode: String) -> void:
	var e: String = G.net.host() if mode == "" else ""
	if mode != "":
		G.main.begin(mode)
		e = G.net.host()
	if e != "":
		if mode == "":
			join_msg = e
			join_bad = true
			show_panel("friend")
		else:
			toast(e, Color("ffb0a0"), "deny")
		return
	if G.duel.lobby:
		my_ip = G.net.addresses().map(func(q): return q[0])
		show_panel("duel")
		return
	if G.sandbox and not G.rules_set:   # a visitor means a fight, sooner or later
		G.rules.hurt = true
		toast("Damage is on now. Press X to change the rules", Color("ffd8f0"))
	my_ip = G.net.addresses().map(func(q): return q[0])
	if my_ip.size() > 0:
		toast("Tell your friends this address: %s" % my_ip[0], Color("ffd8f0"), "pickup")
	if mode == "":
		show_panel("friend")


func _field(t: String, hint: String, w := 330.0) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.placeholder_text = hint
	e.custom_minimum_size = Vector2(w, 46)
	e.add_theme_font_size_override("font_size", 20)
	e.add_theme_stylebox_override("normal", box(Color(.10, .06, .19), LINE, 2, 12, 10))
	e.add_theme_stylebox_override("focus", box(Color(.14, .08, .25), Color("ffb0d8"), 2, 12, 10))
	e.context_menu_enabled = true
	return e


func _friend() -> void:
	var playing: bool = G.main.playing
	var v := frame("Play with friends", Vector2(860, 0))
	v.add_theme_constant_override("separation", 12)
	var wrap := func(t: String, sz: int, c: Color):
		var l := lab(t, sz, c)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380
		v.add_child(l)
	if join_msg != "":
		wrap.call(join_msg, 18, Color("ffb0a0") if join_bad else Color("a8ffb0"))
	var ips: Array = G.net.addresses()
	if G.net.hosting:
		wrap.call("The door is open. " + ("Here now: %s.\n" % ", ".join(PackedStringArray(G.net.pals.values().map(func(q): return q.name))) if G.net.live else "") + "Up to %d friends can join. They pick Play with friends, type this address and press Join:" % (G.net.MOST - 1), 19, Color("f4ecff"))
		if G.net.pals.size() < G.net.MOST - 1:
			for q in ips.slice(0, 3):
				var h := HBoxContainer.new()
				h.add_theme_constant_override("separation", 14)
				h.add_child(lab(q[0], 32 if q == ips[0] else 20, Color("ffe07a"), true))
				var note := lab(q[1], 15, Color("b8a8d8"))
				note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				h.add_child(note)
				h.add_child(btn("Copy", func(): DisplayServer.clipboard_set(q[0]); toast("Copied", Color("a8ffb0")), 15))
				v.add_child(h)
			wrap.call("If they cannot get in: Windows asks whether the game can use the network the first time. Allow it, on private and public networks, on the host's computer.", 15, Color("b8a8d8"))
		v.add_child(btn("Close the door" if not G.net.live else "Send them home and close the door", func(): G.net.stop(); G.retune(); show_panel("friend"), 18))
		v.add_child(btn("Back to it", close, 20))
		return
	if playing:
		wrap.call("Your game carries on, and up to 7 friends can walk into it. You share the world. Each of you keeps your own bag, book and quests.", 18, Color("f4ecff"))
		v.add_child(btn("Open the door", func(): _open_door(""), 22))
		v.add_child(btn("Back", func(): show_panel("pause"), 18))
		return
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 14)
	who.add_child(lab("Your name", 18))
	var nm := _field(G.net.nick, "Wizard", 260)
	nm.max_length = 16
	nm.text_changed.connect(func(t: String):
		G.net.nick = t if t.strip_edges() != "" else "Wizard"
		G.net.remember())
	who.add_child(nm)
	v.add_child(who)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 34)
	v.add_child(cols)
	var a := VBoxContainer.new()
	a.add_theme_constant_override("separation", 9)
	a.custom_minimum_size.x = 390
	a.add_child(lab("Host", 26, Color("ffe07a"), true))
	a.add_child(lab("Up to 7 friends join your world.", 16, Color("d0c4e8")))
	if G.has_save():
		a.add_child(btn("Continue my adventure", func(): _open_door("load"), 19))
	a.add_child(btn("New adventure", func():
		if G.has_save():
			_confirm("Start over? This replaces your saved adventure.", func(): _open_door("new"))
		else:
			_open_door("new"), 19))
	a.add_child(btn("Sandbox", func(): _open_door("sandbox"), 19))
	a.add_child(btn("Colosseum: wilds, fight, repeat", func(): _open_door("arena"), 19))
	a.add_child(lab("Your address: %s%s" % [ips[0][0] if ips.size() > 0 else "none found", "" if ips.size() == 0 else "  (%s)" % ips[0][1]], 15, Color("b8a8d8")))
	cols.add_child(a)
	var j := VBoxContainer.new()
	j.add_theme_constant_override("separation", 9)
	j.custom_minimum_size.x = 390
	j.add_child(lab("Join", 26, Color("ffb0d8"), true))
	j.add_child(lab("Type the host's Radmin address.", 16, Color("d0c4e8")))
	var ip := _field(G.net.last_ip, "26.0.0.0")
	j.add_child(ip)
	var go := func():
		join_bad = false
		join_msg = "Knocking..."
		var e: String = G.net.join(ip.text)
		if e != "":
			join_msg = e
			join_bad = true
		show_panel("friend")
	ip.text_submitted.connect(func(_t): go.call())
	var jb := btn("Join" if not G.net.joining else "Stop trying", func():
		if G.net.joining:
			G.net.stop()
			join_msg = ""
			show_panel("friend")
		else:
			go.call(), 22)
	j.add_child(jb)
	j.add_child(lab("Story: you bring your own spells and bag.\nSandbox: everything is free, press X.", 15, Color("b8a8d8")))
	cols.add_child(j)
	v.add_child(btn("Back", func(): G.net.stop(); show_panel("title"), 18))


# ------------------------------------------------------------ chat
func _chat_box() -> void:
	chat_v = VBoxContainer.new()
	chat_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_v.add_theme_constant_override("separation", 5)
	chat_log = VBoxContainer.new()
	chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_log.add_theme_constant_override("separation", 2)
	chat_v.add_child(chat_log)
	chat_in = _field("", "Say something...  Enter sends, Esc cancels", 460)
	chat_in.max_length = 160
	chat_in.visible = false
	chat_v.add_child(chat_in)
	root.add_child(place(chat_v, 0, 1, Vector2(26, -210), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN))


## Enter opens the line, sends it, and closes it again. True if the key was meant for the chat.
func chat_key(e: InputEvent) -> bool:
	if not e is InputEventKey or not e.pressed or e.echo:
		return false
	var enter: bool = e.keycode in [KEY_ENTER, KEY_KP_ENTER] or e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]
	if typing:
		if enter:
			var t := chat_in.text.strip_edges()
			chat_close()
			if t != "":
				G.net.say(t)
			return true
		if e.physical_keycode == KEY_ESCAPE:
			chat_close()
			return true
		return e.physical_keycode == KEY_TAB
	if not enter or not open in ["", "death"]:
		return false
	if not G.net.live:
		toast("Nobody to talk to yet. Pause to open this game to friends", Color("ffd8f0"))
		return true
	typing = true
	chat_in.text = ""
	chat_in.visible = true
	chat_v.move_to_front()
	chat_in.grab_focus()
	for l in chat_log.get_children():   # what was said before, while you think
		l.modulate.a = 1.0
	return true


## nothing that opens, closes or falls over takes the line away while you are writing in it
func _keep_line() -> void:
	if not typing or not is_instance_valid(chat_in):
		return
	if chat_v.get_index() != root.get_child_count() - 1:
		chat_v.move_to_front()
	if not chat_in.has_focus() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):      # (a click on a button is allowed to finish)
		var c := chat_in.caret_column
		chat_in.grab_focus()
		chat_in.caret_column = c


func chat_close() -> void:
	typing = false
	chat_in.release_focus()
	chat_in.visible = false
	for l in chat_log.get_children():
		_chat_fade(l, 3.0)


func chat_add(who: String, t: String, mine: bool) -> void:
	var l := RichTextLabel.new()
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size.x = 460
	l.add_theme_font_size_override("normal_font_size", 19)
	l.add_theme_color_override("font_outline_color", Color("1c0f2c"))
	l.add_theme_constant_override("outline_size", 8)
	l.push_color(Color("ffe07a") if mine else Color("ff9ad0"))   # added as plain text, so nobody can send formatting
	l.add_text(who + "  ")
	l.pop()
	l.add_text(t)
	chat_log.add_child(l)
	while chat_log.get_child_count() > 7:
		var o := chat_log.get_child(0)
		chat_log.remove_child(o)
		o.queue_free()
	_chat_fade(l, 9.0)
	Sfx.ui("hover" if mine else "pickup", -8, 1.0 if mine else 1.25)


func _chat_fade(l: Control, wait: float) -> void:
	if l.has_meta("tw") and l.get_meta("tw").is_valid():
		l.get_meta("tw").kill()
	l.modulate.a = 1.0
	var tw := l.create_tween()
	l.set_meta("tw", tw)
	tw.tween_interval(wait)
	tw.tween_callback(func():
		if typing:
			tw.kill())
	tw.tween_property(l, "modulate:a", 0.0, .8)


func chat_clear() -> void:
	if typing:
		chat_close()
	for l in chat_log.get_children():
		l.queue_free()


# ------------------------------------------------------------ people who sell things on the road
func _pay(n: int, cb: Callable) -> void:
	if G.gold >= n or G.sandbox:
		G.gold -= 0 if G.sandbox else n
		Sfx.ui("coin", -4)
		cb.call()
		if open == "stall":
			show_panel("stall")
	else:
		Sfx.ui("deny")
		toast("You need %d gold for that" % n, Color("ffb0a0"))


func _shelf(v: VBoxContainer, ids: Array, k: float) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for id in ids:
		var vb := VBoxContainer.new()
		var c := int([6, 14, 30, 75, 160][mini(4, D.ING[id][1])] * k)
		vb.add_child(ing_btn(id, -1, func(): _pay(c, func(): G.add_ing(id)), 88))
		var l := lab("%d gold" % c, 15, Color("ffd766"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		h.add_child(vb)


func _stall() -> void:
	var S: Array = G.main.saga.SELLER[vendor]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(vendor) + G.day * 77
	var v := frame(S[1], Vector2(900, 470))
	v.add_child(lab("%s: \"%s\"" % [S[0], S[4][rng.randi() % S[4].size()]], 17, D.EL[S[3]].mid.lightened(.35)))
	v.add_child(lab("%d gold" % G.gold, 20, Color("ffd766")))
	var some := func(n: int, lo: int, hi: int) -> Array:
		var l: Array = D.ING.keys().filter(func(i): return D.ING[i][1] >= lo and D.ING[i][1] <= hi)
		var o := []
		while o.size() < n and l.size() > 0:
			o.append(l.pop_at(rng.randi() % l.size()))
		return o
	match vendor:
		"joss":
			_shelf(v, some.call(6, 1, 2) + some.call(2, 3, 3), 1.15)
			v.add_child(lab("New stock every morning. Look for the purple wagon between the stable, the bazaar and the dunes.", 15, Color("b8a8d8")))
		"quill":
			v.add_child(lab("Recipes for legends", 22, Color("ff9ad0"), true))
			var left := []
			for id in D.LEG:
				if not G.hints.has(id) and not G.found.has("L" + id):
					left.append(id)
			for i in mini(4, left.size()):
				var id: String = left.pop_at(rng.randi() % left.size())
				var L: Array = D.LEG[id]
				v.add_child(btn("%s     %s     120 gold" % [L[0], L[5]], func(): _pay(120, func():
					G.hints[id] = true
					banner("Legend heard: %s" % L[0], "\"%s\"" % L[6], Color("ff9ad0"))
					Sfx.ui("pickup_rare")
					G.save()), 15))
			if left.is_empty() and v.get_child_count() < 5:
				v.add_child(lab("You know every one of them already. She is a little annoyed about it.", 16, Color("cfc4e4")))
			var sold: bool = G.done.get("quill_scroll", 0) == G.day
			var sb_ := btn("Sold out. One legendary scroll a day, and that was it" if sold else "A legendary scroll, blank and humming. One a day     %d gold" % SCROLL, func(): _pay(SCROLL, func():
				G.scrolls += 1
				G.done["quill_scroll"] = G.day
				Sfx.ui("pickup_rare")
				G.changed.emit()
				G.save()), 16)
			sb_.disabled = sold
			v.add_child(sb_)
			var rec_: Array = some.call(3, 1, 3)
			v.add_child(btn("A sealed scroll: a finished spell nobody has dared to try     110 gold", func():
				var no: String = G.duel.short_of(rec_, false) if G.duel.on or D.brew(rec_, false).leg != "" else ""   # in a match a spell has its price, wherever it comes from
				if no != "":
					toast(no, Color("ffb0a0"), "deny")
					return
				_pay(110, func():
					if not G.duel.on and not G.sandbox and D.brew(rec_, false).leg == "":      # the crystal is in there already
						G.crystals += 1
					for i in rec_:
						G.bag[i] = G.bag.get(i, 0) + 1
					close()
					G.main.craft(rec_, false)), 16))
		"pomme":
			v.add_child(lab("Bottles", 22, Color("8af0ff"), true))
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			v.add_child(h)
			for i in 3:
				var rec_: Array = some.call(3, 0, 2)
				var s: Dictionary = D.brew(rec_, true)
				var c: int = 35 + int(s.rar) * 25
				var b := btn("%s\n%d gold" % [s.name, c], func(): _pay(c, func():
					for q in rec_:
						G.bag[q] = G.bag.get(q, 0) + 1
					G.main.craft(rec_, true)), 15)
				b.custom_minimum_size = Vector2(272, 62)
				b.mouse_entered.connect(func(): show_tip(b, spell_tip(s)))
				b.mouse_exited.connect(hide_tip)
				h.add_child(b)
			v.add_child(lab("Fly me somewhere new     60 gold", 22, Color("b8f5dc"), true))
			var gr := GridContainer.new()
			gr.columns = 3
			gr.add_theme_constant_override("h_separation", 10)
			gr.add_theme_constant_override("v_separation", 8)
			v.add_child(gr)
			var l: Array = G.life.PLACES.keys().filter(func(n): return G.world.spots.has(n) and (not G.places.has(n) or G.sandbox))
			for i in mini(6, l.size()):
				var n: String = l.pop_at(rng.randi() % l.size())
				var b := btn(G.life.PLACES[n], func(): _pay(60, func(): G.main.travel(n)), 15)
				b.custom_minimum_size = Vector2(272, 40)
				gr.add_child(b)
			if gr.get_child_count() == 0:
				v.add_child(lab("You have been everywhere. Captain Pomme salutes you with a sandwich.", 16, Color("cfc4e4")))
		"hush":
			_shelf(v, some.call(4, 3, 3) + some.call(2, 4, 4), 1.0)
			v.add_child(lab("Things Hush will take off your hands", 20, Color("c8a0ff"), true))
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			v.add_child(h)
			var l: Array = G.bag.keys().filter(func(i): return G.bag[i] >= 3 and D.ING[i][1] < 4)
			l.sort_custom(func(a, b): return G.bag[a] > G.bag[b])
			for id in l.slice(0, 8):
				var c: int = [2, 6, 14, 34, 70][D.ING[id][1]]
				var vb := VBoxContainer.new()
				vb.add_child(ing_btn(id, G.bag[id], func():
					if G.bag.get(id, 0) > 0:
						G.bag[id] -= 1
						if G.bag[id] <= 0:
							G.bag.erase(id)
						G.gold += c
						Sfx.ui("coin", -4)
						show_panel("stall"), 78))
				var q := lab("+%d gold" % c, 15, Color("a8f0b0"))
				q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				vb.add_child(q)
				h.add_child(vb)
			if l.is_empty():
				v.add_child(lab("Bring three or more of something and Hush may be interested.", 16, Color("cfc4e4")))


## the letter at the end
func _ending() -> void:
	var v := frame("A letter, slightly singed", Vector2(860, 560))
	var who := str(G.net.nick) if G.net.nick != "Wizard" else "Student"
	for q in [
		["Dear %s," % who, 21],
		["The First Headmaster has retired. He asked me to say it was \"about time\", which from him is a hug.", 18],
		["The board has met. Your expulsion for unlicensed soup is withdrawn, and so is the rule about soup. It turns out he wrote that rule on his first day, two hundred years ago, because somebody made him a bowl and he was too proud to say he liked it.", 18],
		["The door stays open now. The students keep asking who took the roof off. We have told them it was a lesson.", 18],
		["There is a desk here with your name on it. We know you won't use it. We have put a cauldron on it.", 18],
		["With respect, and from a safe distance,\nThe Academy", 18]]:
		var l := lab(q[0], q[1], Color("fff4dc"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(810, 0)
		v.add_child(l)
	v.add_child(lab("You received 1000 gold, six rare things, and the recipe for Last Light. Ask your book how to end a star.", 16, Color("ffd766")))
	v.add_child(lab("Day %d     %d spells brewed     %d creatures sent home" % [G.day, G.tally.crafted, G.tally.kills], 15, Color("b8a8d8")))
	var b := btn("  Keep wandering  ", close, 20)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)


## the point of it all, always at the top of the journal
func _door_card(jl: VBoxContainer) -> void:
	var S = G.main.saga
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(Color(.15, .08, .26), Color("d8b8ff"), 2, 12, 10))
	var v := VBoxContainer.new()
	pc.add_child(v)
	v.add_child(lab("The Last Door", 20, Color("e8d0ff"), true))
	var won: bool = G.seals.has("nocturne")
	var t := lab("The First Headmaster has retired. The door is open to anyone who knocks." if won else ("All four seals are broken. Go and open it." if S.count() == 4 else "Four old terrors hold it shut. Beat them in any order."), 15, Color("cfc4e4"))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(370, 0)
	v.add_child(t)
	for k in S.FOUR:
		var on: bool = S.lit.has(k)
		var nm_: String = str(load("res://scripts/creature.gd").K[k].n).split(", ")[0]
		v.add_child(lab(("✓  %s" % nm_) if on else "•  " + S.LAIR[k][3], 14, D.EL[S.LAIR[k][2]].mid.lightened(.3) if on else Color("a89cc4")))
	jl.add_child(pc)
