extends CanvasLayer
## HUD, cauldron, book, shop, sandbox workbench.
const ICON := preload("res://scripts/spell_icon.gd")
var f_title: Font
var f_body: Font
var root: Control
var hud: Control
var open := ""
var panel: Control
var hpb: ProgressBar
var mpb: ProgressBar
var rpb: ProgressBar          # what you are riding
var xpb: ProgressBar
var shb: Label
var lvl: Label
var gold_l: Label
var kin_i := []     # the race's own row: [box, icon, key]
var bar_i := []
var pot_l: Label
var pot_i: Control
var feed: VBoxContainer
var goal: Label
var quest_l: Label
var clock: Label
var cross: Control
var gearkeys: Label
var hooks := []            # [is there something to hook on to, what the left one is doing, what the right one is doing, is there a burst up left]
var name_l: Label
var ban: VBoxContainer
var bossb: VBoxContainer
var bosspb: ProgressBar
var bossn: Label
var boss_c = null
var tip: PanelContainer
var use_l: Label
var toasts: VBoxContainer
var rec := []
var pot_mode := false
var last_made = null
var last_rec := []
var book_tab := "Spells"
var ban_q := []
var ban_on := false
var ban_tw: Tween
var loots := {}
var stock := []
var stock_day := -1
var sb := {"el": "fire", "el2": "", "form": "bolt", "tw": "homing", "tw2": "", "pot": false, "n": 0, "tab": "Legendary", "by": "saga", "at": 0, "find": ""}
var pots_shown := []
const BG := Color(.115, .07, .20, .965)
const LINE := Color("e8b84a")


func box(bg := BG, bc := LINE, w := 3, rad := 18, pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bc
	s.set_border_width_all(w)
	s.set_corner_radius_all(rad)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 1.2
	return s


func setup() -> void:
	layer = 10
	var ft := SystemFont.new()
	ft.font_names = PackedStringArray(["Segoe UI Black", "Segoe UI", "Trebuchet MS", "sans-serif"])
	ft.font_weight = 900
	f_title = ft
	var fb := SystemFont.new()
	fb.font_names = PackedStringArray(["Segoe UI Semibold", "Segoe UI", "Trebuchet MS", "sans-serif"])
	fb.font_weight = 600
	f_body = fb
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var th := Theme.new()
	th.default_font = f_body
	th.default_font_size = 17
	th.set_color("font_color", "Label", Color("f4ecff"))
	th.set_stylebox("normal", "Button", box(Color(.23, .14, .37), Color(.45, .32, .62), 2, 12, 9))
	th.set_stylebox("hover", "Button", box(Color(.34, .21, .52), LINE, 2, 12, 9))
	th.set_stylebox("pressed", "Button", box(Color(.86, .56, .16), Color("ffe9a0"), 2, 12, 9))
	th.set_stylebox("disabled", "Button", box(Color(.14, .10, .20, .8), Color(.25, .2, .32), 2, 12, 9))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color("f4ecff"))
	th.set_stylebox("background", "ProgressBar", box(Color(.09, .05, .16, .9), Color(.05, .02, .10), 3, 11, 0))
	th.set_stylebox("panel", "TooltipPanel", box(Color(.08, .05, .15, .98), LINE, 2, 10, 10))
	root.theme = th
	_hud()


func lab(t: String, sz := 17, col := Color("f4ecff"), title := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if title:
		l.add_theme_font_override("font", f_title)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func ol(l: Label, w := 7) -> Label:
	l.add_theme_constant_override("outline_size", w)
	l.add_theme_color_override("font_outline_color", Color(.09, .04, .16))
	return l


func btn(t: String, cb: Callable, sz := 17) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", sz)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Sfx.ui("click", -8); cb.call())
	b.mouse_entered.connect(func(): Sfx.ui("hover", -22))
	return b


func pbar(col: Color, w: float, h: float) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(w, h)
	p.show_percentage = false
	var s := box(col, col.lightened(.3), 0, 9, 0)
	s.border_width_top = 3
	s.set_expand_margin_all(-3)
	p.add_theme_stylebox_override("fill", s)
	p.max_value = 1.0
	p.step = 0.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func place(c: Control, ax: float, ay: float, off: Vector2, gx := Control.GROW_DIRECTION_END, gy := Control.GROW_DIRECTION_END) -> Control:
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay
	c.offset_left = off.x; c.offset_right = off.x; c.offset_top = off.y; c.offset_bottom = off.y
	c.grow_horizontal = gx
	c.grow_vertical = gy
	return c


func _hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	root.add_child(hud)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	hud.add_child(place(v, 0, 0, Vector2(26, 22)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	lvl = ol(lab("1", 34, Color("ffe07a"), true), 10)
	h.add_child(lvl)
	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 4)
	hpb = pbar(Color("ff4f6a"), 290, 24); mpb = pbar(Color("4a9cff"), 250, 18); xpb = pbar(Color("ffd23a"), 210, 9)
	rpb = pbar(Color("ffb84a"), 270, 14)
	vv.add_child(hpb); vv.add_child(rpb); vv.add_child(mpb); vv.add_child(xpb)
	h.add_child(vv)
	v.add_child(h)
	gold_l = ol(lab("0 gold", 20, Color("ffd766")))
	v.add_child(gold_l)
	shb = ol(lab("", 16, Color("c8f0ff")))
	v.add_child(shb)
	goal = ol(lab("", 19, Color("fff2c0")), 8)
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quest_l = ol(lab("", 16, Color("e0d4ff")))
	quest_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock = ol(lab("", 18, Color("d8ccff")))
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rv := VBoxContainer.new()
	rv.add_child(clock); rv.add_child(goal); rv.add_child(quest_l)
	hud.add_child(place(rv, 1, 0, Vector2(-26, 20), Control.GROW_DIRECTION_BEGIN))
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 7)
	for i in 4:      # what you were born with, smaller, before the spells
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_END
		vb.add_theme_constant_override("separation", -4)
		var ic := ICON.new(null, 46)
		vb.add_child(ic)
		var kl := ol(lab("", 14, Color("cfe6ff")), 6)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(kl)
		bh.add_child(vb)
		kin_i.append([vb, ic, kl])
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(12, 0)
	bh.add_child(gap)
	for i in 8:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -4)
		var ic := ICON.new(null, 62)
		vb.add_child(ic)
		var k := ol(lab(str(i + 1), 15, Color("ffe9b0")), 6)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(k)
		bh.add_child(vb)
		bar_i.append(ic)
	pot_i = VBoxContainer.new()
	var pt := TextureRect.new()
	pt.texture = G.icon("bottle"); pt.custom_minimum_size = Vector2(58, 58); pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pot_i.add_child(pt)
	pot_l = ol(lab("Q", 15, Color("ffe9b0")), 6)
	pot_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pot_i.add_child(pot_l)
	pot_i.add_theme_constant_override("separation", -2)
	bh.add_child(pot_i)
	hud.add_child(place(bh, .5, 1, Vector2(0, -16), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN))
	name_l = ol(lab("", 21, Color.WHITE, true), 9)
	hud.add_child(place(name_l, .5, 1, Vector2(0, -112), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN))
	cross = Control.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.draw.connect(func():
		var hot = G.main.hot if G.main else null
		var c := Color("ff6a6a") if hot else Color(1, 1, 1, .9)
		cross.draw_arc(Vector2.ZERO, 9, 0, TAU, 24, Color(.05, .02, .1, .6), 5, true)
		cross.draw_arc(Vector2.ZERO, 9, 0, TAU, 24, c, 2.2, true)
		cross.draw_circle(Vector2.ZERO, 2.2, c)
		if hooks.size() == 4:      # one bracket for each wire
			if hooks[3]:      # and a way up left
				var up_ := PackedVector2Array([Vector2(-7, -17), Vector2(0, -24), Vector2(7, -17)])
				cross.draw_polyline(up_, Color(.05, .02, .1, .55), 5.5, true)
				cross.draw_polyline(up_, Color("8af0c0"), 2.4, true)
			for i in 2:
				var q := -1.0 if i == 0 else 1.0
				var st: int = hooks[1 + i]
				var hc := Color("8af0c0") if st == 2 else Color("ffe07a") if st == 1 else Color(1, 1, 1, .92) if hooks[0] else Color(1, 1, 1, .32)
				var x := 17.0 if st == 2 else 22.0
				var l := PackedVector2Array([Vector2(q * x, -9), Vector2(q * (x + 6), -9), Vector2(q * (x + 6), 9), Vector2(q * x, 9)])
				cross.draw_polyline(l, Color(.05, .02, .1, .6 * hc.a), 5.5, true)
				cross.draw_polyline(l, hc, 2.4, true)
				var f := root.get_theme_default_font()
				cross.draw_string_outline(f, Vector2(q * (x + 17) - 6, 6), "QE"[i], HORIZONTAL_ALIGNMENT_CENTER, 12, 15, 6, Color(.05, .02, .1, .7 * hc.a))
				cross.draw_string(f, Vector2(q * (x + 17) - 6, 6), "QE"[i], HORIZONTAL_ALIGNMENT_CENTER, 12, 15, hc))
	hud.add_child(place(cross, .5, .5, Vector2.ZERO))
	use_l = ol(lab("", 22, Color("ffe9a0"), true), 9)
	hud.add_child(place(use_l, .5, .5, Vector2(0, 90), Control.GROW_DIRECTION_BOTH))
	feed = VBoxContainer.new()
	hud.add_child(place(feed, 0, 1, Vector2(26, -26), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN))
	toasts = VBoxContainer.new()
	toasts.alignment = BoxContainer.ALIGNMENT_END
	hud.add_child(place(toasts, .5, 1, Vector2(0, -158), Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN))
	ban = VBoxContainer.new()
	ban.add_theme_constant_override("separation", 0)
	root.add_child(place(ban, .5, 0, Vector2(0, 116), Control.GROW_DIRECTION_BOTH))
	bossb = VBoxContainer.new()
	bossn = ol(lab("", 24, Color("ffb0a0"), true), 9)
	bossn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bossb.add_child(bossn)
	bosspb = pbar(Color("ff5a3a"), 620, 20)
	bossb.add_child(bosspb)
	bossb.visible = false
	hud.add_child(place(bossb, .5, 0, Vector2(0, 20), Control.GROW_DIRECTION_BOTH))
	var hk := ol(lab("C cauldron   Tab book   Q potion   E use   X sandbox" if G.sandbox else "C cauldron   Tab book   Q potion   E use", 14, Color(1, 1, 1, .55)), 5)
	hk.name = "keys"
	hk.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(place(hk, 1, 1, Vector2(-22, -16), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN))
	gearkeys = ol(lab("Q E one hook   Ctrl both   Wheel up longer, down shorter   Shift gas\nDirection twice: burst   Space twice: up   R take the hooks off", 15, Color("dce8ff")), 6)      # for as long as you wear them
	gearkeys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gearkeys.visible = false
	hud.add_child(place(gearkeys, 1, 1, Vector2(-22, -74), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN))


# ------------------------------------------------------------ messages
func toast(t: String, col := Color.WHITE, snd := "") -> void:
	if snd != "":
		Sfx.ui(snd, -4)
	for c in toasts.get_children():
		if c.text == t:
			return
	var l := ol(lab(t, 16, col), 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toasts.add_child(l)
	if toasts.get_child_count() > 3:
		toasts.get_child(0).queue_free()
	var tw := l.create_tween()
	l.modulate.a = 0
	tw.tween_property(l, "modulate:a", 1.0, .15)
	tw.tween_interval(2.4)
	tw.tween_property(l, "modulate:a", 0.0, .5)
	tw.tween_callback(l.queue_free)


func shout(_t: String, _col := Color("ffd23a")) -> void:   # (board.gd)
	pass


func banner(a: String, b := "", col := Color("ffe07a")) -> void:
	ban_q.append([a, b, col])
	if not ban_on:
		_next_ban()


## what is on screen goes, and so does whatever was waiting behind it
func hush() -> void:
	ban_q.clear()
	if ban_tw:
		ban_tw.kill()
	for c in ban.get_children():
		c.queue_free()
	ban_on = false


func _next_ban() -> void:
	if ban_q.is_empty():
		ban_on = false
		return
	ban_on = true
	var q: Array = ban_q.pop_front()
	var l := ol(lab(q[0], 24, q[2], true), 9)
	var m := ol(lab(q[1], 15, Color("f4ecff")), 6)
	for x in [l, m]:
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ban.add_child(x)
	ban.modulate.a = 0
	var tw := create_tween()
	ban_tw = tw
	tw.tween_property(ban, "modulate:a", 1.0, .25)
	tw.tween_interval(2.4 if ban_q.is_empty() else 1.3)
	tw.tween_property(ban, "modulate:a", 0.0, .4)
	tw.tween_callback(func():
		l.queue_free()
		m.queue_free()
		_next_ban())


func loot(id: String, n: int) -> void:
	if loots.has(id) and is_instance_valid(loots[id].l):
		loots[id].n += n
		loots[id].l.get_child(1).text = "+%d %s" % [loots[id].n, D.ING[id][0]]
		loots[id].t = 3.0
		return
	var h := HBoxContainer.new()
	var t := TextureRect.new()
	t.texture = G.icon("i_" + id); t.custom_minimum_size = Vector2(40, 40); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(t)
	h.add_child(ol(lab("+%d %s" % [n, D.ING[id][0]], 18, D.RCOL[D.ING[id][1]]), 7))
	feed.add_child(h)
	h.modulate.a = 0
	h.create_tween().tween_property(h, "modulate:a", 1.0, .15)
	loots[id] = {"l": h, "n": n, "t": 3.0}


func found_ing(id: String) -> void:
	banner("New ingredient: " + D.ING[id][0], D.RAR[D.ING[id][1]] + ". What does it do? Only one way to find out", D.RCOL[D.ING[id][1]])


func shake_mana() -> void:
	mpb.modulate = Color(3, 1.2, 1.2)
	create_tween().tween_property(mpb, "modulate", Color.WHITE, .35)


func boss(c) -> void:
	boss_c = c
	bossn.text = c.d.n


func _process(dt: float) -> void:
	if G.player == null or not hud.visible:
		return
	var p = G.player
	if open == "cauldron" and hot != _hot() and not (get_viewport().gui_get_focus_owner() is LineEdit):      # walked up to one, or away from it, or it went out
		show_panel("cauldron")
	hpb.value = lerpf(hpb.value, p.hp / G.max_hp(), minf(1, dt * 12))
	mpb.value = lerpf(mpb.value, p.mana / G.max_mana(), minf(1, dt * 14))
	rpb.visible = p.steed.on()
	rpb.value = lerpf(rpb.value, p.steed.share(), minf(1, dt * 12)) if rpb.visible else 1.0
	xpb.value = lerpf(xpb.value, float(G.xp) / G.need_xp(), minf(1, dt * 6))
	lvl.text = str(G.level)
	gold_l.text = (("Sandbox: " + ("everything free" if G.rules.mana else "real mana") + (", you can be hurt" if G.rules.hurt else "")) if G.sandbox else "%d gold" % G.gold if G.duel.on else "%d gold    %d crystal%s    %d scroll%s    %d cauldron%s" % [G.gold, G.crystals, "" if G.crystals == 1 else "s", G.scrolls, "" if G.scrolls == 1 else "s", G.kettles, "" if G.kettles == 1 else "s"]) + ("   +%d talent" % G.points if G.points > 0 else "")
	var bs := []
	for e in p.buffs:
		if p.has_buff(e):
			bs.append("%s %ds" % [D.BUFF[e][0], int(p.buffs[e] - G.now)])
	for e in ["fly", "titan", "giant", "haste", "invis", "phoenix", "wolf", "golden", "arms", "walkoff"]:
		if p.has_state(e):
			bs.append("%s %ds" % [{"fly": "Flying", "titan": "Titan strength", "giant": "Giant", "haste": "Quicksilver", "invis": "Unseen", "phoenix": "Phoenix ward", "wolf": "The wolf is out", "golden": "Golden", "arms": "Four arms", "walkoff": "Walking it off"}[e], int(p.states[e] - G.now)])
	shb.text = "\n".join(PackedStringArray(bs))
	for i in 8:
		var ic = bar_i[i]
		var s = G.bar[i]
		var cl := 0.0
		if s != null:
			cl = clampf((p.cds.get(s.id, 0.0) - p.t) / maxf(s.cd, .3), 0, 1) if s.form != "beam" else 0.0
		if ic.s != s or ic.sel != (i == p.sel) or absf(ic.cool - cl) > .01:
			ic.s = s; ic.sel = i == p.sel; ic.cool = cl
			ic.queue_redraw()
	var kr: Array = p.kin.ready() if p.kin and p.kin.own else []
	for i in 4:
		var kk: Array = kin_i[i]
		kk[0].visible = i < kr.size()
		if i >= kr.size():
			continue
		var q: Array = kr[i]
		var ic = kk[1]
		if ic.s == null or ic.s.born != q[0]:
			ic.s = {"born": q[0], "el": q[2], "el2": "", "rar": 0, "form": ""}
			kk[2].text = q[5] if q[5] != "" else " "
			ic.queue_redraw()
		var nm := "" if q[4] <= 0.0 else str(ceili(q[4]))
		if ic.num != nm or absf(ic.cool - q[3]) > .01:
			if ic.num != "" and nm == "" and q[3] <= 0.0 and G.rules.cool == false:
				ic.pivot_offset = ic.size * .5
				ic.scale = Vector2.ONE * 1.22
				ic.create_tween().tween_property(ic, "scale", Vector2.ONE, .25)
			ic.num = nm; ic.cool = q[3]
			ic.queue_redraw()
	var cs = G.bar[p.sel]
	name_l.text = cs.name if cs != null else ""
	name_l.add_theme_color_override("font_color", D.RCOL[cs.rar] if cs != null else Color.WHITE)
	pot_i.visible = G.potions.size() > 0
	if pot_i.visible:
		p.psel = posmod(p.psel, G.potions.size())
		pot_l.text = "Q  x%d" % G.potions[p.psel].n
	cross.queue_redraw()
	for id in loots.keys():
		loots[id].t -= dt
		if loots[id].t <= 0:
			if is_instance_valid(loots[id].l):
				loots[id].l.queue_free()
			loots.erase(id)
	gearkeys.visible = p.has_state("gear") and not p.dead
	bossb.visible = boss_c != null and is_instance_valid(boss_c) and not boss_c.dead and boss_c.global_position.distance_to(p.global_position) < 130
	if bossb.visible:
		var low := 118.0 if G.duel.on else 82.0      # under the line that says which wave it is
		if bossb.offset_top != low:
			bossb.offset_bottom += low - bossb.offset_top
			bossb.offset_top = low
		bosspb.value = boss_c.hp / boss_c.maxhp
	var hr := G.day_t * 24.0
	clock.text = "Day %d   %02d:%02d   %s" % [G.day, int(hr), int(fmod(hr, 1) * 60), G.main.biome_name]
	goal.text = G.main.goal_text()
	var ql := []
	for q in G.quests:
		ql.append("%s  %d/%d" % [q.text, q.got, q.need])
	quest_l.text = "\n".join(PackedStringArray(ql))
	use_l.text = G.main.use_text()


# ------------------------------------------------------------ panels
func toggle(n: String) -> void:
	if open == n:
		close()
	else:
		show_panel(n)


func close() -> void:
	open = ""
	hide_tip()
	if panel:
		panel.queue_free()
		panel = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if G.main.playing and not G.test and not G.shot else Input.MOUSE_MODE_VISIBLE


## out of a window: back into the game, or to the title if there is no game yet
func leave() -> void:
	if G.main.playing: close()
	else: show_panel("title")


func show_panel(n: String) -> void:
	if panel:
		panel.queue_free()
	hide_tip()
	var had := get_viewport().gui_get_focus_owner()
	if had and not get("typing"):      # whatever opens, even over your dead body: you may finish your sentence
		had.release_focus()
	open = n
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	match n:
		"cauldron": _cauldron()
		"book": _book()
		"shop": _shop()
		"pause": _pause()
		"sandbox": _sandbox()
		"title": _title()
		"death": _death()


func frame(t: String, sz: Vector2, ax := .5, dim := true) -> VBoxContainer:
	if dim:
		var cr := ColorRect.new()
		cr.color = Color(.04, .01, .10, .45)
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.add_child(cr)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box())
	pc.custom_minimum_size = sz
	var g := Control.GROW_DIRECTION_BOTH if ax == .5 else (Control.GROW_DIRECTION_END if ax < .5 else Control.GROW_DIRECTION_BEGIN)
	panel.add_child(place(pc, ax, .5, Vector2(0 if ax == .5 else (18 if ax < .5 else -18), 0), g, Control.GROW_DIRECTION_BOTH))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	pc.add_child(v)
	var h := HBoxContainer.new()
	var l := lab(t, 28, Color("ffe07a"), true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	if open not in ["title", "death"] and not (open == "friend" and not G.main.playing):
		h.add_child(btn("Close", leave, 15))
	v.add_child(h)
	return v


## words in a box that always keeps its size, however many there are: if they do not fit they get smaller
func told_(t: String, px: int, sz: Vector2, c := Color.WHITE) -> Label:
	var hold := Control.new()
	hold.custom_minimum_size = sz
	hold.clip_contents = true
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := lab("", px, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(l)
	hold.resized.connect(func(): _fit(l, l.text, px))
	_fit(l, t, px)
	return l


func _fit(l: Label, t: String, px: int) -> void:
	var hold: Control = l.get_parent()
	var w := maxf(hold.size.x, hold.custom_minimum_size.x)
	l.text = t
	l.custom_minimum_size.x = w
	for q in range(px, 8, -1):
		l.add_theme_font_size_override("font_size", q)
		l.size = Vector2(w, 0)
		if l.get_theme_font("font").get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w - 2.0, q).y + (l.get_theme_constant("line_spacing") + 1.0) * maxf(1.0, l.get_line_count()) <= hold.custom_minimum_size.y + 2.0:
			break


func show_tip(c: Control, lines: Array) -> void:
	hide_tip()
	tip = PanelContainer.new()
	tip.add_theme_stylebox_override("panel", box(Color(.07, .04, .13, .98), LINE, 2, 12, 12))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	for q in lines:
		var l := lab(q[0], q[2] if q.size() > 2 else 16, q[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 290
		v.add_child(l)
	tip.add_child(v)
	root.add_child(tip)
	var r := c.get_global_rect()
	await get_tree().process_frame
	if tip and is_instance_valid(c):
		var vs := root.size
		tip.position = Vector2(clampf(r.end.x + 8, 0, vs.x - tip.size.x - 6), clampf(r.position.y, 6, vs.y - tip.size.y - 6))
		if r.end.x + 8 + tip.size.x > vs.x:
			tip.position.x = maxf(4, r.position.x - tip.size.x - 8)


func hide_tip() -> void:
	if tip and is_instance_valid(tip):
		tip.queue_free()
	tip = null


func ing_tip(id: String) -> Array:
	var i: Array = D.ING[id]
	var k: Array = G.known.get(id, [false, false, false])
	var a := [[i[0], D.RCOL[i[1]], 20], [D.RAR[i[1]], Color("b8a8d8"), 14]]
	a.append(["As soul:  " + (D.EL[i[3]].n + ", " + D.EL[i[3]].d if k[0] or G.sandbox else "???"), Color("ffc8a0")])
	a.append(["As shape:  " + (D.FORM[i[4]].n[0] + ", " + D.FORM[i[4]].s if k[1] or G.sandbox else "???"), Color("a0e8ff")])
	a.append(["As twist:  " + (D.TW[i[5]].n + ", " + D.TW[i[5]].s if k[2] or G.sandbox else "???"), Color("d8b0ff")])
	a.append(["Found: " + (i[2].replace(" ", ", ") if i[2] != "" else "dropped or traded"), Color("a8c8a0"), 14])
	return a


func spell_tip(s: Dictionary) -> Array:
	var a := [[s.name, D.RCOL[s.rar], 20], [D.RAR[s.rar] + ("  mastery %d" % s.rank if s.get("rank", 0) > 0 else ""), Color("b8a8d8"), 14], [s.desc, Color("f4ecff")]]
	if not s.pot:
		a.append(["%d damage   %d mana   %.1fs" % [int(s.dmg * G.power()), int(s.mana), s.cd] if s.leg == "" else "%d mana   %ds" % [int(s.mana), int(s.cd)], Color("a0e8ff"), 15])
	var n := []
	for i in s.rec:
		n.append(D.ING[i][0])
	a.append(["Made from " + ", ".join(PackedStringArray(n)), Color("a8c8a0"), 14])
	return a


func ing_btn(id: String, n: int, cb: Callable, px := 74.0) -> Button:
	var b := btn("", cb)
	b.custom_minimum_size = Vector2(px, px)
	var c: Color = D.RCOL[D.ING[id][1]]
	b.add_theme_stylebox_override("normal", box(Color(.20, .13, .32), c.darkened(.25), 2, 13, 4))
	b.add_theme_stylebox_override("hover", box(Color(.32, .21, .48), c, 3, 13, 4))
	b.icon = G.icon("i_" + id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if n >= 0:
		var l := ol(lab(str(n), 15), 6)
		b.add_child(place(l, 1, 1, Vector2(-7, -3), Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN))
	b.mouse_entered.connect(func(): show_tip(b, ing_tip(id)))
	b.mouse_exited.connect(hide_tip)
	return b


# ------------------------------------------------------------ cauldron
var hot := 2      # is there one within reach, and is it burning


func _hot() -> int:
	return 2 if G.sandbox else G.world.kettles.near(G.player.global_position, 5.0)


## nothing to brew in here: you can look, but that is all
func _no_pot(v: VBoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := lab("The fire under this one is out. Throw some fire at it" if hot == 1 else "You need a cauldron to brew in", 17, Color("ffb0a0"))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	if G.kettles > 0 and not (G.duel.on and G.duel.phase != "wilds"):
		h.add_child(btn("Set one down here (K)   you have %d" % G.kettles, func():
			if G.world.kettles.set_down():
				show_panel("cauldron"), 16))
	v.add_child(h)


func _cauldron() -> void:
	hot = _hot()
	var v := frame("The Cauldron", Vector2(1120, 640))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var lv := VBoxContainer.new()
	lv.custom_minimum_size = Vector2(520, 0)
	h.add_child(lv)
	lv.add_child(lab("Your satchel (click to throw in, order matters)", 15, Color("b8a8d8")))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(520, 520 if not G.duel.on else 252)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8)
	sc.add_child(g)
	for id in D.ING:
		var n: int = 99 if G.sandbox else G.bag.get(id, 0) - rec.count(id)
		if n > 0:
			g.add_child(ing_btn(id, n, func():
				if rec.size() < G.slots():
					rec.append(id)
					Sfx.ui("splash", -8, 1.0 + rec.size() * .12)
					show_panel("cauldron")
				else:
					Sfx.ui("deny", -8)))
	if g.get_child_count() == 0:
		lv.add_child(lab("Empty! Pick what grows around you, and hunt what bites.", 18, Color("ffb0a0")))
	if G.duel.on:
		legends_list(lv)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 10)
	h.add_child(rv)
	var mh := HBoxContainer.new()
	for m in [false, true]:
		var b := btn("Potion" if m else "Spell", func(): pot_mode = m; last_made = null; show_panel("cauldron"))
		b.toggle_mode = true
		b.button_pressed = pot_mode == m
		b.custom_minimum_size.x = 120
		mh.add_child(b)
	if not G.sandbox:
		mh.add_child(lab("   drink it. Takes ingredients only" if pot_mode else "   one mana crystal, or scrolls for a legendary. You have %d, and %d scroll%s" % [G.duel.shards, G.duel.scrolls, "" if G.duel.scrolls == 1 else "s"], 15, Color("8af0ff")))
	else:
		mh.add_child(lab("   drink it" if pot_mode else "   learn it forever", 15, Color("b8a8d8")))
	rv.add_child(mh)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 10)
	rv.add_child(sh)
	var names := ["Soul", "Shape", "Twist", "Fuse", "2nd twist"]
	for i in 5:
		var vb := VBoxContainer.new()
		if i < rec.size():
			vb.add_child(ing_btn(rec[i], -1, func():
				rec.remove_at(i)
				show_panel("cauldron"), 88))
		else:
			var pc := PanelContainer.new()
			pc.custom_minimum_size = Vector2(88, 88)
			pc.add_theme_stylebox_override("panel", box(Color(.07, .04, .13), Color(.38, .28, .52) if i < G.slots() else Color(.2, .15, .28), 2, 13, 4))
			var q := lab("+" if i < G.slots() else "locked", 30 if i < G.slots() else 14, Color(1, 1, 1, .35))
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			pc.add_child(q)
			if i >= G.slots():
				pc.tooltip_text = "Cleanse a blight heart to unlock"
			vb.add_child(pc)
		var tr := "???"
		if i < rec.size():
			var ix: int = [0, 1, 2, 0, 2][i]
			if G.sandbox or G.known.get(rec[i], [false, false, false])[ix]:
				var val: String = D.ING[rec[i]][3 + ix]
				tr = [D.EL[val].n if ix == 0 else "", D.FORM[val].n[0] if ix == 1 else "", D.TW[val].n if ix == 2 else ""][ix]
		else:
			tr = names[i]
		var l := lab(tr, 14, Color("ffe07a") if i < rec.size() else Color("8a7aa8"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		sh.add_child(vb)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	var bb := btn("  Brew!  ", brew, 26)
	bb.add_theme_font_override("font", f_title)
	var lack: String = G.duel.short_of(rec, pot_mode) if rec.size() >= 3 else ""
	bb.disabled = rec.size() < 3 or lack != "" or hot < 2
	bb.add_theme_stylebox_override("normal", box(Color("d07a1e"), Color("ffe07a"), 3, 16, 10))
	bh.add_child(bb)
	bh.add_child(btn("Surprise me", func():
		var pool := []
		for id in D.ING:
			for k in (3 if G.sandbox else G.bag.get(id, 0)):
				pool.append(id)
		pool.shuffle()
		rec = pool.slice(0, mini(G.slots(), pool.size()))
		show_panel("cauldron")))
	bh.add_child(btn("Clear", func(): rec = []; show_panel("cauldron")))
	if last_rec.size() > 0:
		bh.add_child(btn("Same again", func():
			var need := {}
			for id in last_rec:
				need[id] = need.get(id, 0) + 1
			for id in need:
				if not G.sandbox and G.bag.get(id, 0) < need[id]:
					toast("Not enough " + D.ING[id][0], Color("ffb0a0"), "deny")
					return
			rec = last_rec.duplicate()
			show_panel("cauldron")))
	rv.add_child(bh)
	if hot < 2:
		_no_pot(rv)
	if rec.size() >= 3:
		var pv := D.brew(rec, pot_mode)
		if lack != "":
			rv.add_child(lab(lack, 15, Color("ffb0a0")))
		elif G.found.has(pv.id):
			rv.add_child(lab("You know this one: %s. Brewing again raises its mastery." % pv.name if not pot_mode else "A familiar smell: " + pv.name, 15, Color("a8f0b0")))
		elif not G.sandbox:
			rv.add_child(lab("Never brewed before. The surface trembles...", 15, Color("ffb0e8")))
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", box(Color(.08, .045, .15), D.RCOL[last_made.rar] if last_made else Color(.3, .22, .42), 3, 16, 14))
	rv.add_child(card)
	var cv := VBoxContainer.new()
	card.add_child(cv)
	if last_made:
		_card(cv, last_made)
	elif G.duel.on:
		var l := lab("First slot sets the element, second the shape, third the twist. A fourth fuses in another element, a fifth adds one more twist.\n\nHover an ingredient to see what it does in each slot.", 16, Color("cfc4e4"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(l)
	else:
		cv.add_child(lab("Rumours", 20, Color("ff9ad0"), true))
		var c := 0
		for id in G.hints:
			if not G.found.has("L" + id) and c < 5:
				var l := lab("\"%s\"   (%s)" % [D.LEG[id][6], G.duel.scrolls_(D.price(id))], 15, Color("e8d8ff"))
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				cv.add_child(l)
				c += 1
		if c == 0:
			var l := lab("Three things in the right company make something legendary. Shrines, chests and Mogwort the toad all know a few of these recipes. Brewing one takes legendary scrolls, and those lie in chests and with the biggest beasts.\n\nFirst slot sets the element, second the shape, third the twist. Everything makes something.", 16, Color("c8b8e8"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(l)


func _card(cv: VBoxContainer, s: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(ICON.new(s, 84))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := lab(s.name, 24, D.RCOL[s.rar], true)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	v.add_child(lab(D.RAR[s.rar] + ("  mastery %d" % s.rank if s.get("rank", 0) > 0 else ""), 15, Color("b8a8d8")))
	h.add_child(v)
	cv.add_child(h)
	var d := lab(s.desc, 17 if s.desc.length() < 220 else 13)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(d)
	if s.pot:
		cv.add_child(lab("Press Q to drink. Z to switch potions.", 15, Color("a0e8ff")))
		return
	cv.add_child(lab("%d mana   %.1fs recharge" % [int(s.mana), s.cd], 15, Color("a0e8ff")))
	cv.add_child(_equip(s))


func _equip(s: Dictionary) -> HBoxContainer:
	var e := HBoxContainer.new()
	e.add_child(lab("Put on key ", 15, Color("b8a8d8")))
	for i in 8:
		var b := btn(str(i + 1), func():
			for k in 8:
				if G.bar[k] == s:
					G.bar[k] = null
			G.bar[i] = s
			G.player.sel = i
			G.save()
			show_panel(open), 16)
		if G.bar[i] == s:
			b.add_theme_stylebox_override("normal", box(Color(.86, .56, .16), Color("ffe9a0"), 2, 12, 9))
		e.add_child(b)
	return e


func legends_list(_cv: VBoxContainer) -> void:
	pass


func brew() -> void:
	if rec.size() < 3 or G.duel.short_of(rec, pot_mode) != "" or _hot() < 2:
		return
	var r := rec.duplicate()
	rec = []
	last_rec = r
	last_made = G.main.craft(r, pot_mode)
	show_panel("cauldron")


# ------------------------------------------------------------ favorites
## the pages you can keep walking behind, as long as nobody is writing in them
func walks() -> bool:
	if get("typing"):
		return false
	if open == "":
		return true
	if not open in ["cauldron", "book", "map", "sandbox"]:
		return false
	var w := get_viewport().gui_get_focus_owner()
	return not (w is LineEdit or w is TextEdit)


## right mouse on it: one of the good ones. s: a spell or a potion
func _can_fave(c: Control, s: Dictionary) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			var on := G.fave(s)
			Sfx.ui("pickup_rare" if on else "click", -8)
			toast(("%s is a favorite now" if on else "%s is no longer a favorite") % s.name, Color("ffe07a") if on else Color("b8a8d8"))
			c.accept_event()
			show_panel.call_deferred(open))
	c.tooltip_text = ""


func _star(on: bool, px := 18.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if on:
		c.draw.connect(func():
			var l := PackedVector2Array()
			for i in 10:
				l.append(Vector2(px, px) * .5 + Vector2.from_angle(-PI / 2 + i * PI / 5) * px * (.5 if i % 2 == 0 else .22))
			c.draw_colored_polygon(l, Color("ffd23a"))
			l.append(l[0])
			c.draw_polyline(l, Color("8a4a10"), 1.5, true))
	return c


func _spell_row(s: Dictionary) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(Color(.17, .11, .28), Color("ffd23a") if G.is_fave(s) else D.RCOL[s.rar].darkened(.3), 2, 12, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic: Control = ICON.new(s, 54)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var vv := VBoxContainer.new()
	vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.add_child(lab(s.name, 19, D.RCOL[s.rar], true))
	var d := lab(s.desc, 14, Color("d0c4e8"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vv.add_child(d)
	h.add_child(vv)
	h.add_child(_star(G.is_fave(s)))
	if s.pot:
		var n := 0
		var at_ := -1
		for i in G.potions.size():
			if G.potions[i].spell.id == s.id:
				n = G.potions[i].n
				at_ = i
		h.add_child(lab("x%d" % n, 18, Color("ffe9b0")))
		var b := btn("In hand (Q)" if at_ >= 0 and at_ == G.player.psel else "Take in hand", func():
			G.player.psel = at_
			show_panel(open), 16)
		b.disabled = at_ < 0
		h.add_child(b)
	else:
		h.add_child(_equip(s))
	pc.add_child(h)
	_can_fave(pc, s)
	return pc


# ------------------------------------------------------------ book
var book_at := {}


func _book() -> void:
	var v := frame("The Book of Wild Brewing", Vector2(1120, 660))
	var th := HBoxContainer.new()
	for t in ["Spells", "Potions", "Legends", "Herbarium", "Talents", "How to play"]:
		var b := btn(t + ("  (%d)" % G.points if t == "Talents" and G.points > 0 else ""), func(): book_tab = t; show_panel("book"))
		b.toggle_mode = true
		b.button_pressed = book_tab == t
		th.add_child(b)
	th.add_child(lab("     %d of %s spells found" % [G.found.size(), _comma(D.combos())], 15, Color("b8a8d8")))
	v.add_child(th)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1080, 545)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 8)
	sc.add_child(c)
	var tab: String = book_tab
	(func():
		if is_instance_valid(sc):
			sc.scroll_vertical = book_at.get(tab, 0)).call_deferred()
	sc.get_v_scroll_bar().value_changed.connect(func(x: float): book_at[tab] = int(x))
	match book_tab:
		"Spells":
			c.add_child(lab("Right mouse on a spell makes it a favorite.", 14, Color("b8a8d8")))
			var l_: Array = G.book.slice(0, 120)
			var fav: Array = G.book.filter(func(q): return G.is_fave(q))
			if fav.size() > 0:
				c.add_child(lab("Favorites", 20, Color("ffd23a"), true))
				for s in fav:
					c.add_child(_spell_row(s))
				c.add_child(lab("Everything else", 20, Color("b8a8d8"), true))
			for s in l_:
				if not G.is_fave(s):
					c.add_child(_spell_row(s))
		"Potions":
			c.add_child(lab("Right mouse on a potion makes it a favorite. Q drinks the one in hand, Z takes the next one." if G.potions.size() > 0 else "Nothing bottled yet. Switch the cauldron to Potion mode (C).", 14, Color("b8a8d8")))
			var fav: Array = G.faves(true)
			if fav.size() > 0:
				c.add_child(lab("Favorites", 20, Color("ffd23a"), true))
				for s in fav:
					c.add_child(_spell_row(s))
			var rest: Array = G.potions.filter(func(q): return not G.is_fave(q.spell))
			if rest.size() > 0 and fav.size() > 0:
				c.add_child(lab("Everything else", 20, Color("b8a8d8"), true))
			for q in rest:
				c.add_child(_spell_row(q.spell))
		"Legends":
			var g := GridContainer.new()
			g.columns = 3
			g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8)
			c.add_child(g)
			var ids := legends_by_name()
			if not (G.sandbox or G.duel.on):
				ids = ids.filter(func(i): return G.found.has("L" + i)) + ids.filter(func(i): return G.hints.has(i) and not G.found.has("L" + i)) + ids.filter(func(i): return not G.hints.has(i) and not G.found.has("L" + i))
			ids = ids.filter(func(i): return G.is_fave(D.leg_spell(i))) + ids.filter(func(i): return not G.is_fave(D.leg_spell(i)))
			for id in ids:
				var L: Array = D.LEG[id]
				var got: bool = G.found.has("L" + id) or G.sandbox or G.duel.on
				var hn: bool = G.hints.has(id)
				var pc := PanelContainer.new()
				pc.custom_minimum_size = Vector2(346, 104)
				pc.add_theme_stylebox_override("panel", box(Color(.17, .11, .28), Color("ffb13a") if got else (Color("b05a9a") if hn else Color(.25, .2, .34)), 2, 12, 9))
				var vv := VBoxContainer.new()
				vv.add_child(lab(L[0] if got or hn else "???", 18, Color("ffcf6a") if got else Color("e8a0d0") if hn else Color("6a5a88"), true))
				var ns := []
				for i in L[1].split(" "):
					ns.append(D.ING[i][0])
				if got or hn:
					vv.add_child(lab(G.duel.scrolls_(D.price(id)), 14, Color("ffe07a")))
				var d := lab(L[5] + "\n" + ", ".join(PackedStringArray(ns)) if got else ("\"%s\"" % L[6] if hn else "No one has told you about this one yet."), 14, Color("d0c4e8") if got or hn else Color("6a5a88"))
				d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vv.add_child(d)
				pc.add_child(vv)
				g.add_child(pc)
				if got or hn:
					var sp_: Dictionary = D.leg_spell(id)
					for q in vv.get_children():
						q.mouse_filter = Control.MOUSE_FILTER_IGNORE
					vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
					_can_fave(pc, sp_)
					if G.is_fave(sp_):
						var st := _star(true, 20)
						st.size_flags_horizontal = Control.SIZE_SHRINK_END
						st.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
						pc.add_child(st)
		"Herbarium":
			var g := GridContainer.new()
			g.columns = 2
			c.add_child(g)
			for id in D.ING:
				var h := HBoxContainer.new()
				h.custom_minimum_size.x = 530
				if G.seen_ing.has(id) or G.sandbox or G.bag.get(id, 0) > 0:
					h.add_child(ing_btn(id, G.bag.get(id, 0), func(): pass, 66))
					var k: Array = G.known.get(id, [false, false, false])
					if G.sandbox:
						k = [true, true, true]
					var i: Array = D.ING[id]
					h.add_child(lab("%s\n%s / %s / %s" % [i[0], D.EL[i[3]].n if k[0] else "?", D.FORM[i[4]].n[0] if k[1] else "?", D.TW[i[5]].n if k[2] else "?"], 15, D.RCOL[i[1]]))
				else:
					h.add_child(lab("  ???   somewhere: %s" % (D.ING[id][2].replace(" ", ", ") if D.ING[id][2] != "" else "carried by a creature, or sold"), 15, Color("6a5a88")))
				g.add_child(h)
		"Talents":
			c.add_child(lab("Points to spend: %d" % G.points, 20, Color("ffe07a")))
			for t in [["hp", "Hardy", "+25 health"], ["mana", "Deep Well", "+25 mana"], ["power", "Volume", "+12% spell damage"], ["luck", "Four-Leaf", "more critical hits, better chests, bonus herbs"]]:
				var h := HBoxContainer.new()
				var b := btn("Learn", func():
					if G.points > 0:
						G.points -= 1
						G.stats[t[0]] += 1
						Sfx.ui("pickup_rare")
						G.save()
						show_panel("book"))
				b.disabled = G.points <= 0
				h.add_child(b)
				h.add_child(lab("  %s %d    %s" % [t[1], G.stats[t[0]], t[2]], 19))
				c.add_child(h)
			c.add_child(lab("\nFoes defeated %d     Brews %d     Herbs gathered %d     Biggest hit %d     Hearts cleansed %d / 4" % [G.tally.kills, G.tally.crafted, G.tally.picked, G.tally.best, G.hearts.size()], 16, Color("b8a8d8")))
		_:
			var l := lab("Move  WASD     Jump  Space     Sprint  Shift     Look  mouse\nCast  left mouse (hold for beams, bending and the biggest spells, then let go)     Staff swing  right mouse (restores mana)     Scoreboard  hold T, with friends\nWhat your kind can do  F, V and G (choose your kind in the Wardrobe, on the title screen or in the Pause menu of the sandbox)     Get off whatever you ride  E\nPick a spell  1 to 8 or wheel     Drink  Q     Next potion  Z     Unmake the Hour  R, once you know it     Pick, catch, talk, trade  E\nCauldron  C     Book  Tab     Map and quests  M (you can keep walking while you read)     Favorites  right mouse on a spell or a potion     Pause  Esc     Hide the HUD  H\n\nIngredients grow where they live: flowers in the meadow, coral on the shore, crystals in the rock. Walk up and pick them. Creatures carry the rest, and small ones can be caught if you creep up on them.\n\nThrow three into the cauldron: the first decides the element, the second the shape, the third the twist. Certain trios make legendary spells, whatever the order.\n\nTwo beams that meet head-on push against each other: left, right, left, right on the mouse, as fast as you can. Copies of yourself and very large moons cost mana for as long as you keep at them. A pact with toads, snakes or slugs depends on how long your hand stays on the ground: the longer, the bigger. Whatever comes has its own moves on the right mouse button.\n\nPlaying with a friend: one of you hosts (title screen, or Pause during a game), the other types in the host's Radmin address. You share the world and keep your own bag, book and quests. Friendly fire is on, so you can duel. Enter opens the chat. The game never pauses while a friend is here.\n\nThe wizards of Thistledown have work for you, and so do a few people living further out. Look for the ! over a hat. Found places can be travelled to from the map.\n\nFour seals hold the Last Door, north of the Fallen Keep. Something large sleeps on each one. The journal knows where. Traders wander the roads, the sky and the night: green marks on the compass.\n\nWet foes conduct lightning and freeze faster. Frozen foes shatter. Poisoned foes explode when lit. Fire and lightning set grass, trees and houses alight, and it spreads: water and ice put it out.\n\nLong falls hurt. Featherfall, flight and void potions do not mind. Nights are dangerous and profitable.", 17)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c.add_child(l)


func _comma(n: int) -> String:
	var s := str(n)
	var o := ""
	while s.length() > 3:
		o = "," + s.right(3) + o
		s = s.left(s.length() - 3)
	return s + o


# ------------------------------------------------------------ shop
const CRYSTAL := 45      # what a crystal, a cauldron and a scroll are worth
const KETTLE := 60
const SCROLL := 320


func _shop() -> void:
	if stock_day != G.day:
		stock_day = G.day
		stock = ["mooncheese"]
		var l := D.ING.keys()
		l.shuffle()
		for id in l:
			if stock.size() < 8 and id != "mooncheese" and D.ING[id][1] < 4:
				stock.append(id)
	var v := frame("Mogwort's Moderately Legal Goods", Vector2(900, 520))
	v.add_child(lab(["\"Everything's fresh. Don't ask from where.\"", "\"No refunds. No survivors. Kidding! No refunds.\"", "\"You've got a face that needs a potion.\""].pick_random(), 17, Color("c8e0a0")))
	v.add_child(lab("%d gold" % G.gold, 20, Color("ffd766")))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for id in stock:
		var vb := VBoxContainer.new()
		var c: int = [6, 14, 30, 75, 160][D.ING[id][1]]
		vb.add_child(ing_btn(id, -1, func():
			if G.gold >= c or G.sandbox:
				G.gold -= 0 if G.sandbox else c
				G.add_ing(id)
				Sfx.ui("coin", -4)
				show_panel("shop")
			else:
				Sfx.ui("deny"), 88))
		var l := lab("%d gold" % c, 15, Color("ffd766"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		h.add_child(vb)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 10)
	v.add_child(h2)
	for q in [["crystal", "Mana crystal", CRYSTAL, "crystals"], ["pot", "Cauldron to carry", KETTLE, "kettles"]] + ([["scroll", "Legendary scroll", SCROLL, "scrolls"]] if G.duel.on else []):
		h2.add_child(btn("%s   %d gold\nyou have %d" % [q[1], q[2], G.get(q[3])], func():
			if G.gold >= q[2] or G.sandbox:
				G.gold -= 0 if G.sandbox else q[2]
				G.set(q[3], G.get(q[3]) + 1)
				Sfx.ui("coin", -4)
				G.changed.emit()
				show_panel("shop")
			else:
				Sfx.ui("deny"), 16))
	if G.duel.on:
		return
	v.add_child(btn("Buy a rumour about a legendary recipe   (40 gold)", func():
		if G.gold >= 40 or G.sandbox:
			if G.give_hint():
				G.gold -= 0 if G.sandbox else 40
			show_panel("shop")
		else:
			Sfx.ui("deny")))
	v.add_child(lab("Bounties", 22, Color("ff9ad0"), true))
	if G.quests.size() < 3:
		for q in G.main.offers():
			v.add_child(btn("%s    pays %d gold" % [q.text, q.gold], func():
				if G.quests.size() < 3:
					G.quests.append(q)
					G.main.offer_cache.erase(q)
					Sfx.ui("pickup")
				show_panel("shop"), 16))
	for q in G.quests:
		v.add_child(lab("In progress: %s   %d/%d" % [q.text, q.got, q.need], 16, Color("a8f0b0")))


# ------------------------------------------------------------ sandbox workbench
func sb_apply() -> void:
	var s := D.from_parts(sb.el, sb.form, sb.tw, sb.el2, sb.tw2, sb.pot)
	if sb.pot:
		G.potions = [{"spell": s, "n": 99}]
		G.player.psel = 0
	else:
		G.bar[G.player.sel] = s
		G.player.cds.clear()


func sb_step(n: int) -> void:
	var E := D.EL.keys(); var F := D.FORM.keys(); var W := D.TW.keys()
	var tot: int = E.size() * F.size() * W.size() * (E.size() + 1) * (W.size() + 1)
	sb.n = posmod(sb.n + n, tot)
	var q: int = sb.n
	sb.form = F[q % F.size()]; q /= F.size()
	sb.el = E[q % E.size()]; q /= E.size()
	sb.tw = W[q % W.size()]; q /= W.size()
	var a: int = q % (E.size() + 1); q /= E.size() + 1
	sb.el2 = "" if a == 0 else E[a - 1]
	sb.tw2 = "" if q == 0 else W[q - 1]
	sb_apply()


func sb_random() -> void:
	sb.el = D.EL.keys().pick_random(); sb.form = D.FORM.keys().pick_random(); sb.tw = D.TW.keys().pick_random()
	sb.el2 = "" if randf() < .3 else D.EL.keys().pick_random()
	sb.tw2 = "" if randf() < .4 else D.TW.keys().pick_random()
	sb.pot = false
	sb_apply()
	toast(G.bar[G.player.sel].name, D.EL[sb.el].mid)


func _chips(v: VBoxContainer, title: String, key: String, opts: Dictionary, none := false) -> void:
	v.add_child(lab(title, 15, Color("ffe07a")))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 5); f.add_theme_constant_override("v_separation", 5)
	v.add_child(f)
	var ks := opts.keys()
	if none:
		ks.push_front("")
	for k in ks:
		var b := btn(opts[k][0] if k != "" else "None", func():
			sb[key] = k
			sb_apply()
			show_panel("sandbox"), 13)
		b.toggle_mode = true
		b.button_pressed = sb[key] == k
		if k != "":
			b.add_theme_color_override("font_color", opts[k][1])
		for st in ["normal", "hover", "pressed"]:
			var s: StyleBoxFlat = root.theme.get_stylebox(st, "Button").duplicate()
			s.set_content_margin_all(5)
			b.add_theme_stylebox_override(st, s)
		f.add_child(b)


func _switch(f: Control, t: String, on: bool, cb: Callable) -> void:
	var b := btn(t, func(): cb.call(); show_panel("sandbox"), 13)
	b.toggle_mode = true
	b.button_pressed = on
	if on:
		b.add_theme_color_override("font_pressed_color", Color("2a1838"))
	for st in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = root.theme.get_stylebox(st, "Button").duplicate()
		s.set_content_margin_all(6)
		b.add_theme_stylebox_override(st, s)
	f.add_child(b)


## the switches for testing in peace, or for a proper fight
func _rules(v: VBoxContainer) -> void:
	v.add_child(lab("Rules" + ("   (shared with everyone here)" if G.net.live else ""), 15, Color("ff9ad0")))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 5); f.add_theme_constant_override("v_separation", 5)
	v.add_child(f)
	var R: Dictionary = G.rules
	var put := func(k: String, x):
		var o: Dictionary = G.rules.duplicate()
		o[k] = x
		G.net.set_rules(o)
		if k == "hp":
			G.player.hp = G.max_hp()
	_switch(f, "Preset: free play", R.hash() == G.FREE.hash(), func(): G.net.set_rules(G.FREE.duplicate()))
	_switch(f, "Preset: duel", R.hash() == G.DUEL.hash(), func():
		G.net.set_rules(G.DUEL.duplicate())
		G.player.hp = G.max_hp())
	for q in [["hurt", "Take damage"], ["mana", "Infinite mana"], ["cool", "No cooldowns"], ["ff", "Friendly fire"], ["mobs", "Monsters attack"]]:
		_switch(f, "%s: %s" % [q[1], "on" if R[q[0]] else "off"], R[q[0]], func(): put.call(q[0], not R[q[0]]))
	for q in [["hp", "Health", [1.0, 2.0, 5.0], ["normal", "x2", "x5"]], ["duel", "Duel hits", [.6, 1.0, 2.0], ["gentle", "normal", "deadly"]]]:
		var i: int = maxi(0, q[2].find(float(R[q[0]])))
		_switch(f, "%s: %s" % [q[1], q[3][i]], i != 0 if q[0] == "hp" else i != 1, func(): put.call(q[0], q[2][(i + 1) % 3]))


func _sandbox() -> void:
	var v := frame("Sandbox workbench", Vector2(640, 850), 0.0, false)
	v.add_theme_constant_override("separation", 5)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for q in ["Legendary", "Mix your own", "World and rules"]:
		var b := btn(q, func(): sb.tab = q; sb.at = 0; show_panel("sandbox"), 17)
		b.toggle_mode = true
		b.button_pressed = sb.tab == q
		tabs.add_child(b)
	var cur: Dictionary = G.potions[0].spell if sb.pot and G.potions.size() > 0 else (G.bar[G.player.sel] if G.bar[G.player.sel] != null else {})
	if sb.tab == "Legendary":
		_sb_legends(v, cur)
		return
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(620, 740)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_sb_keep(sc)
	v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	if sb.tab == "World and rules":
		_rules(v)
		_sb_world(v)
		return
	if cur.size() > 0:
		var h := HBoxContainer.new()
		h.add_child(ICON.new(cur, 58))
		var vv := VBoxContainer.new()
		vv.add_child(lab(cur.name, 19, D.RCOL[cur.rar], true))
		vv.add_child(told_(cur.desc, 13, Vector2(540, 94), Color("d0c4e8")).get_parent())      # always as much room, whatever it says: nothing below it moves
		h.add_child(vv)
		h.get_child(0).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		v.add_child(h)
		var on: bool = G.is_fave(cur)
		v.add_child(btn("No longer a favorite" if on else "Make it a favorite", func(): G.fave(cur); show_panel("sandbox"), 14))
	if cur.size() > 0 and cur.leg == "":
		sb.el = cur.el; sb.el2 = cur.el2; sb.form = cur.form; sb.tw = cur.tw[0]; sb.tw2 = cur.tw[1] if cur.tw.size() > 1 else ""
	v.add_child(lab("Goes straight onto key %d. Close this (X) and cast. N rolls a random one while playing, [ and ] step through all of them." % (G.player.sel + 1), 13, Color("b8a8d8")))
	v.get_child(-1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var nh := HBoxContainer.new()
	nh.add_child(btn("< Previous", func(): sb_step(-1); show_panel("sandbox"), 14))
	nh.add_child(btn("Next >", func(): sb_step(1); show_panel("sandbox"), 14))
	nh.add_child(btn("Random", func(): sb_random(); show_panel("sandbox"), 14))
	var pb := btn("Drinkable potion", func(): sb.pot = not sb.pot; sb_apply(); show_panel("sandbox"), 14)
	pb.toggle_mode = true
	pb.button_pressed = sb.pot
	nh.add_child(pb)
	v.add_child(nh)
	var e := {}; var f := {}; var w := {}; var l := {}
	for k in D.EL: e[k] = [D.EL[k].n, D.EL[k].mid.lightened(.25)]
	for k in D.FORM: f[k] = [D.FORM[k].n[0], Color.WHITE]
	for k in D.TW: w[k] = [D.TW[k].n, Color("e0c8ff")]
	_chips(v, "Element", "el", e)
	_chips(v, "Fused with", "el2", e, true)
	_chips(v, "Shape", "form", f)
	_chips(v, "Twist", "tw", w)
	_chips(v, "Second twist", "tw2", w, true)


func _sb_keep(sc: ScrollContainer) -> void:   # picking something does not send you back to the top
	var at_: int = sb.at
	(func():
		if is_instance_valid(sc):
			sc.scroll_vertical = at_).call_deferred()
	sc.get_v_scroll_bar().value_changed.connect(func(x: float): sb.at = int(x))


## every legendary spell there is, by its name
func _sb_legends(v: VBoxContainer, cur: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var f := LineEdit.new()
	f.placeholder_text = "Find a spell"
	f.text = sb.find
	f.clear_button_enabled = true
	f.custom_minimum_size = Vector2(270, 38)
	f.add_theme_font_size_override("font_size", 17)
	h.add_child(f)
	for q in [["saga", "By story"], ["name", "A to Z"], ["el", "By magic"]]:
		var b := btn(q[1], func(): sb.by = q[0]; sb.at = 0; show_panel("sandbox"), 15)
		b.toggle_mode = true
		b.button_pressed = sb.by == q[0]
		h.add_child(b)
	var told := told_(cur.desc if cur.size() > 0 else "Point at a spell to read about it. Right mouse makes it a favorite.", 13, Vector2(610, 84), Color("d0c4e8"))
	var name_ := lab("On key %d:  %s" % [G.player.sel + 1, cur.name if cur.size() > 0 else "nothing yet"], 17, Color("ffcf6a"), true)
	v.add_child(name_)
	v.add_child(told.get_parent())
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(620, 578)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("separation", 3)
	sc.add_child(l)
	var ids := legends_by_name()
	if sb.by == "el":
		var E := D.EL.keys()
		ids.sort_custom(func(a, b): return E.find(D.LEG[a][4]) < E.find(D.LEG[b][4]) or D.LEG[a][4] == D.LEG[b][4] and D.LEG[a][0].naturalnocasecmp_to(D.LEG[b][0]) < 0)
	elif sb.by == "saga":
		var S := D.SAGA.keys()
		ids.sort_custom(func(a, b): return S.find(D.saga(a)) < S.find(D.saga(b)) or D.saga(a) == D.saga(b) and D.LEG[a][0].naturalnocasecmp_to(D.LEG[b][0]) < 0)
	var heads := []      # [heading, its grid, [[button, what it is called]]]
	var last := ""
	var fv: Array = ids.filter(func(i): return G.is_fave(D.leg_spell(i)))
	var mix: Array = G.faves(false).filter(func(q): return q.leg == "") + G.faves(true)
	ids = fv.map(func(i): return "*" + i) + mix + ids      # the good ones come first, and stay where they were as well
	for id_ in ids:
		var mine: Dictionary = id_ if id_ is Dictionary else {}
		var id: String = "" if mine.size() > 0 else str(id_).trim_prefix("*")
		var top: bool = mine.size() > 0 or str(id_).begins_with("*")
		var L: Array = D.LEG[id] if id != "" else [mine.name, "", 0, 0, mine.el, mine.desc, ""]
		var k: String = "Favorites" if top else L[0].left(1).to_upper() if sb.by == "name" else D.saga(id) if sb.by == "saga" else D.EL[L[4]].n
		if k != last:
			last = k
			var hd := lab(k, 20, Color("ffd23a") if top else Color("ffb13a") if sb.by != "el" else D.EL[L[4]].mid.lightened(.25), true)
			l.add_child(hd)
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 4)
			l.add_child(g)
			heads.append([hd, g, []])
		var b := btn("            " + L[0], func():
			if mine.size() > 0 and mine.pot:
				G.potions = [{"spell": mine, "n": 99}]
				G.player.psel = 0
				toast("%s: Q to drink" % mine.name, Color("a0e8ff"))
			else:
				G.bar[G.player.sel] = mine if mine.size() > 0 else D.leg_spell(id)
			G.player.cds.clear()
			sb.pot = false
			sb.find = f.text
			show_panel("sandbox"), 15)
		b.custom_minimum_size = Vector2(296, 38)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.toggle_mode = true
		b.button_pressed = id != "" and cur.get("leg", "") == id
		b.add_theme_color_override("font_color", Color("ffe6b8"))
		b.mouse_entered.connect(func(): _fit(told, L[5], 13))
		var it: Dictionary = mine if mine.size() > 0 else D.leg_spell(id)
		_can_fave(b, it)
		if G.is_fave(it):
			var st := _star(true, 16)
			b.add_child(st)
			st.position = Vector2(272, 11)
		var ic: Control = ICON.new(it, 32)
		ic.position = Vector2(8, 3)
		b.add_child(ic)
		ic.size = Vector2(32, 32)
		heads[-1][1].add_child(b)
		heads[-1][2].append([b, (L[0] + " " + L[5] + " " + D.EL[L[4]].n + " " + (D.saga(id) if id != "" else "")).to_lower()])
	var sift := func(t: String):
		var w := t.strip_edges().to_lower()
		for q in heads:
			var any := false
			for z in q[2]:
				z[0].visible = w == "" or w in z[1]
				any = any or z[0].visible
			q[0].visible = any
			q[1].visible = any
	f.text_changed.connect(func(t: String): sb.find = t; sift.call(t))
	f.text_submitted.connect(func(_t): f.release_focus())
	sift.call(sb.find)
	_sb_keep(sc)


func legends_by_name() -> Array:
	var ids: Array = D.LEG.keys()
	ids.sort_custom(func(a, b): return D.LEG[a][0].naturalnocasecmp_to(D.LEG[b][0]) < 0)
	return ids


func _sb_world(v: VBoxContainer) -> void:
	v.add_child(lab("World", 15, Color("8af0b0")))
	var fw := HFlowContainer.new()
	fw.add_theme_constant_override("h_separation", 5); fw.add_theme_constant_override("v_separation", 5)
	v.add_child(fw)
	var KK: Dictionary = load("res://scripts/creature.gd").K
	var big := ["dragon"] + KK.keys().filter(func(k): return KK[k].has("big"))
	for k in KK:
		if k in ["woken", "wizard", "trader", "whale"]:
			continue
		var tame: bool = KK[k].has("wild") and k != "ram" or k == "chicken"
		var n: int = 1 if k in big or k == "tortoise" or KK[k].has("tall") else 2 if k in ["golem", "troll", "sentry", "snail"] else 4
		var bb := btn(("+ " if n == 1 else "+ %d " % n) + str(KK[k].n).split(",")[0], func():
			for i in n:
				G.main.spawn(k, G.terrain.at(G.player.global_position + G.player.facing() * (26 if k in big or KK[k].has("tall") else 13) + G.disc(1.0 if n == 1 else 5.0)), {"boss": k in big, "team": 2 if tame else 0})
			if k in big and KK[k].has("big"):
				G.creatures[-1]._start("wake", G.player.global_position), 13)
		bb.add_theme_color_override("font_color", Color("ff9a8a") if k in big else Color("bff0c0") if tame else Color("fff0d8"))
		fw.add_child(bb)
	fw.add_child(btn("Remove creatures", func():
		for c in G.creatures.duplicate():
			if c.kind == "player" or c.has_meta("id"):   # the villagers stay
				continue
			G.creatures.erase(c)
			c.queue_free(), 13))
	fw.add_child(btn("Reset land and buildings", func(): G.net.reset_land(), 13))
	if not G.net.client:
		fw.add_child(btn("Day / night", func(): G.day_t = fposmod(G.day_t + .5, 1.0), 13))
		fw.add_child(btn("Next weather", func(): G.ui.toast("Weather: " + G.main.sky.wx.next()), 13))
	fw.add_child(btn("Go to the walled island", func(): G.main.travel("ward_n1"), 13))
	fw.add_child(btn("Go to the broken town", func(): G.main.travel("ward_s1"), 13))
	for b in G.terrain.BIO:
		fw.add_child(btn("Go to " + b, func():
			var p: Vector2 = G.terrain.BIO[b]
			if b == "volcano": p += Vector2(-46, 22)
			G.player.global_position = G.terrain.surf(Vector3(p.x, 0, p.y)) + Vector3(0, 1, 0), 13))


# ------------------------------------------------------------ title, pause, death
func _title() -> void:
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.color = Color(.05, .01, .12, .18)
	panel.add_child(cr)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(place(v, 0, .5, Vector2(110, 0), Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH))
	v.add_child(ol(lab("Wildbrew", 108, Color("ffe07a"), true), 30))
	v.add_child(ol(lab("Gather odd things. Brew impossible spells. Rearrange the landscape.", 22, Color("fff4e0")), 10))
	var mk := func(t: String, cb: Callable):
		var b := btn(t, cb, 24)
		b.custom_minimum_size = Vector2(330, 58)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_override("font", f_title)
		v.add_child(b)
	if G.has_save():
		mk.call("Continue", func(): G.main.begin("load"))
	mk.call("New adventure", func():
		if G.has_save():
			show_panel("title")
			_confirm("Start over? This replaces your saved adventure.", func(): G.main.begin("new"))
		else:
			G.main.begin("new"))
	mk.call("Sandbox (test every spell)", func(): G.main.begin("sandbox"))
	mk.call("Quit", func(): get_tree().quit())


func _confirm(t: String, cb: Callable) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box())
	panel.add_child(place(pc, .5, .5, Vector2.ZERO, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH))
	var v := VBoxContainer.new()
	pc.add_child(v)
	v.add_child(lab(t, 20))
	var h := HBoxContainer.new()
	h.add_child(btn("Start over", cb))
	h.add_child(btn("Keep my save", pc.queue_free))
	v.add_child(h)


func _pause() -> void:
	var v := frame("Paused", Vector2(420, 300))
	v.add_child(btn("Back to it", close, 20))
	v.add_child(btn("How to play", func(): book_tab = "How to play"; show_panel("book"), 20))
	v.add_child(btn("Full screen / window", func(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() >= 3 else DisplayServer.WINDOW_MODE_FULLSCREEN), 20))
	for q in ["Sounds", "Music", "Nature"]:
		var h := HBoxContainer.new()
		var l := lab(q)
		l.custom_minimum_size.x = 100
		h.add_child(l)
		var s := HSlider.new()
		s.custom_minimum_size = Vector2(270, 24)
		s.max_value = 1.0; s.step = .02
		s.value = Sfx.vol[q]
		s.value_changed.connect(func(x): Sfx.set_vol(q, x))
		s.drag_ended.connect(func(_c): Sfx.ui("pickup", -4))
		h.add_child(s)
		v.add_child(h)
	v.add_child(btn("Save and quit to title", func(): G.save(); G.main.to_title(), 20))


func _death() -> void:
	var duel: bool = G.main.lost_duel
	var v := frame("Beaten by %s" % G.net.name_by(G.player.foe) if duel else "You have been composted", Vector2(520, 210))
	v.add_child(lab("Nothing lost but pride." if duel else "You keep your spells. You dropped a third of your gold.\nMogwort says he'll look after it.", 17))
	if G.net.live or G.sandbox:
		v.add_child(btn("Get up right here", func(): G.main.respawn(true), 22))
	v.add_child(btn("Wake up at the hut", func(): G.main.respawn(), 22))
