extends "res://scripts/mirror.gd"
## Who is here and how they are doing, the score sheet, and everything the duel shows on screen.
const PCOL := [Color("ff7ab8"), Color("7ad0ff"), Color("ffd23a"), Color("9aff8a"), Color("ffa05a"), Color("c89aff"), Color("ff7a6a"), Color("6affd8")]
var rows: Control
var pill: Control
var sheet: Control
var calls: VBoxContainer
var shown := {}          # player -> the health bar as it slides
var pick_ := {"mins": 8, "wins": 1, "wild": true, "times": 3, "keep": true}
var hint := ""
var mode_ := "duel"        # what the colosseum is being set up for
var wpick_ := {"waves": true, "ff": false, "hard": 1}
var crowd_ := 0           # how many were here when the waiting room was drawn


func _hud() -> void:
	super()
	pal_hp.queue_free()
	rows = Control.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.draw.connect(_draw_rows)
	pal_l.get_parent().add_child(rows)
	pill = Control.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.draw.connect(_draw_pill)
	hud.add_child(place(pill, .5, 0, Vector2(0, 92)))
	calls = VBoxContainer.new()
	calls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calls.add_theme_constant_override("separation", 2)
	root.add_child(place(calls, 1, .40, Vector2(-26, 0), Control.GROW_DIRECTION_BEGIN))
	sheet = Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.visible = false
	sheet.draw.connect(func(): _draw_sheet(sheet))
	root.add_child(place(sheet, .5, .30, Vector2.ZERO))


## short words about what you just did: a small stack at the right edge, newest on top
func shout(t: String, col := Color("ffd23a")) -> void:
	for c in calls.get_children():   # a longer streak replaces the shorter one
		if c.text == t:
			c.queue_free()
	var l := ol(lab(t, 21, col, true), 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	calls.add_child(l)
	calls.move_child(l, 0)
	if calls.get_child_count() > 4:
		calls.get_child(-1).queue_free()
	l.modulate.a = 0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, .10)
	tw.tween_interval(1.5)
	tw.tween_property(l, "modulate:a", 0.0, .4)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------------ who is here
func everyone() -> Array:
	var N = G.net
	var l = [N.me] + N.pals.keys()
	if G.duel.on:
		l = l.filter(func(id): return G.duel.homes.has(id))
	l.sort_custom(func(a, b): return _rank(a) > _rank(b))
	return l


func _rank(id: int) -> float:
	if G.duel.on and G.duel.wv:
		return float(G.duel.sums.get(id, [0.0])[0])
	var s: Array = G.net.score.get(id, [0, 0])
	return G.duel.points.get(id, 0) * 1000000.0 + G.duel.wins.get(id, 0) * 10000.0 + s[0] * 100.0 - s[1] - (.5 if id != 1 else 0.0) if G.duel.on else s[0] * 100.0 - s[1] - (.5 if id != 1 else 0.0)


## the same colour for the same person on every screen
func colour(id: int) -> Color:
	var l: Array = [G.net.me] + G.net.pals.keys()
	l.sort()
	return PCOL[maxi(0, l.find(id)) % PCOL.size()]


func _health(id: int) -> float:
	if id == G.net.me:
		return 0.0 if G.player.dead else clampf(G.player.hp / G.max_hp(), 0, 1)
	var n = G.net.pals[id].node
	return 0.0 if n.dead else clampf(n.hp / n.maxhp_, 0, 1)


func _text(o: Control, p: Vector2, s: String, sz: int, c: Color, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, big := false) -> void:
	o.draw_string(f_title if big else f_body, p, s, al, w, sz, c)


func _pips(o: Control, p: Vector2, n: int, of: int, c: Color, r := 4.5) -> void:
	for i in of:
		var q := p + Vector2(i * (r * 2 + 4), 0)
		o.draw_circle(q, r + 1.5, Color(.05, .02, .1))
		o.draw_circle(q, r, c if i < n else Color(.32, .26, .42))


func _draw_rows() -> void:
	var y := 0.0
	for id in everyone():
		var c := colour(id)
		var down: bool = _health(id) <= 0
		var ink := Color(1, 1, 1, .45) if down else (Color("fff2c0") if id == G.net.me else Color("f4ecff"))
		_text(rows, Vector2(0, y + 13), G.net.name_by(id), 14, ink, 138)
		if G.duel.on and G.duel.wv:
			_text(rows, Vector2(140, y + 13), "down" if down else _many(G.duel.sums.get(id, [0.0])[0]), 14, Color("ff9a8a") if down else Color("ffd23a"), 78, HORIZONTAL_ALIGNMENT_RIGHT)
		elif G.duel.on:
			_text(rows, Vector2(178, y + 14), str(G.duel.points.get(id, 0)), 17, Color("ffd23a", ink.a), 40, HORIZONTAL_ALIGNMENT_RIGHT, true)
			if G.duel.opt.wins > 1:
				_pips(rows, Vector2(190 - (int(G.duel.opt.wins) - 1) * 12, y + 8), G.duel.wins.get(id, 0), int(G.duel.opt.wins), Color("fff2c0"), 4.0)
		else:
			var s: Array = G.net.score.get(id, [0, 0])
			_text(rows, Vector2(140, y + 13), "%d / %d" % s, 14, ink, 78, HORIZONTAL_ALIGNMENT_RIGHT)
		rows.draw_rect(Rect2(0, y + 18, 218, 6), Color(.05, .02, .1))
		rows.draw_rect(Rect2(1, y + 19, 216 * shown.get(id, 1.0), 4), c)
		y += 31


func _clock_text(s: float) -> String:
	var n := maxi(0, ceili(s))
	return "%d:%02d" % [n / 60, n % 60]


## 12 or 3.4k
func _many(x: float) -> String:
	return str(int(x)) if x < 1000 else "%.1fk" % (x / 1000.0)


func _wave_text() -> String:
	var U = G.duel
	for id in U.help:
		if U.help[id] > .02:
			return ("%d%%  back on your feet" if id == G.net.me else "%d%%  helping " + G.net.name_by(id).replace("%", "") + " up") % int(U.help[id] * 100)
	match U.phase:
		"ready":
			if U.picks != [0, 0]:
				return "Wave %d   pick your cards (C)%s" % [U.n, "" if U.left > 999 else "   " + _clock_text(U.left)]
			return "Wave %d   %s" % [U.n, "in %d" % maxi(0, ceili(U.left)) if U.left < 6 else "waiting for the others   " + _clock_text(U.left)]
		"fight":
			var k: int = U.to_go()
			return "Wave %d%s%s" % [U.n, "   " + U.TWIST[U.twist][0] if U.twist != "" else "", "   %d left" % k if k > 1 else ""]
		"pause": return "Wave %d is yours" % U.n
	return "That was that"


func _draw_pill() -> void:
	var U = G.duel
	if not U.on:
		return
	var t := ""
	if U.wv:
		t = _wave_text()
	else: match U.phase:
		"wilds": t = ("The wilds   " if U.opt.times == 1 else U.called() + "   ") + _clock_text(U.left)
		"ready": t = "The fight starts in %d" % maxi(0, ceili(U.left))
		"fight": t = "Fight   " + _clock_text(U.left)
		"pause": t = "Fight over"
		"prize": t = "Back to the wilds in %d" % maxi(0, ceili(U.left))
		_: t = "The match is over"
	var hot: bool = not U.wv and U.left < 60 and U.phase == "wilds" or not U.wv and U.left < 20 and U.phase == "fight"
	var wild: bool = U.phase == "wilds"
	var w: float = f_title.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + (126.0 if wild else 0.0) + 32.0
	pill.draw_style_box(box(Color(.08, .04, .16, .66), Color("ff8a6a", .9) if hot else Color("ffe07a", .5), 2, 12, 0), Rect2(-w / 2, -17, w, 34))
	_text(pill, Vector2(-w / 2 + 16, 7), t, 19, Color("ffb090") if hot else Color("fff2c0"), -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	if wild:
		_costs(pill, Vector2(w / 2 - 118, 0))


## how many shards and scrolls you are carrying, as pictures
func _costs(o: Control, p: Vector2) -> void:
	var a := p
	o.draw_colored_polygon(PackedVector2Array([a + Vector2(0, -10), a + Vector2(6, -2), a + Vector2(0, 10), a + Vector2(-6, -2)]), Color("8af0ff"))
	o.draw_colored_polygon(PackedVector2Array([a + Vector2(0, -10), a + Vector2(6, -2), a + Vector2(0, 1)]), Color("d8fbff"))
	_text(o, a + Vector2(13, 7), str(G.duel.shards), 19, Color("c8f6ff"), -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	a += Vector2(58, 0)
	_scroll(o, a)
	_text(o, a + Vector2(17, 7), str(G.duel.scrolls), 19, Color("ffe6a0"), -1, HORIZONTAL_ALIGNMENT_LEFT, true)


func _scroll(o: Control, a: Vector2, lit := true) -> void:
	var k := Color.WHITE if lit else Color(.42, .38, .52)
	o.draw_rect(Rect2(a + Vector2(-5, -8), Vector2(12, 16)), Color("f2e2b4") * k)
	o.draw_rect(Rect2(a + Vector2(-8, -10), Vector2(18, 4)), Color("e8b84a") * k)
	o.draw_rect(Rect2(a + Vector2(-8, 6), Vector2(18, 4)), Color("e8b84a") * k)
	o.draw_rect(Rect2(a + Vector2(-5, -2), Vector2(12, 3)), Color("c8384a") * k)


## the whole table
func _draw_sheet(o: Control, top := 0.0) -> void:
	if G.duel.on and G.duel.wv:
		_draw_deeds(o, top)
		return
	var l := everyone()
	var U = G.duel
	var w := 560.0
	var h := 58.0 + l.size() * 44.0
	var at := Vector2(-w / 2, top)
	o.draw_style_box(box(Color(.09, .05, .17, .93), Color("ffe07a", .7), 2, 16, 0), Rect2(at, Vector2(w, h)))
	var many: bool = U.on and U.opt.wins > 1
	var heads := [["Player", 26.0, 200.0], ["Rounds", 232.0, 76.0], ["Fights", 312.0, 80.0], ["Took down", 392.0, 84.0], ["Fell", 478.0, 66.0]]
	for q in heads:
		if (U.on or q[0] != "Rounds") and (many or q[0] != "Fights"):
			_text(o, at + Vector2(q[1], 34), q[0], 14, Color("b8a8d8"), q[2], HORIZONTAL_ALIGNMENT_LEFT if q[0] == "Player" else HORIZONTAL_ALIGNMENT_CENTER)
	var y := 48.0
	for id in l:
		var me: bool = id == G.net.me
		var s: Array = G.net.score.get(id, [0, 0])
		o.draw_style_box(box(Color(1, 1, 1, .10 if me else .04), Color(0, 0, 0, 0), 0, 9, 0), Rect2(at + Vector2(14, y), Vector2(w - 28, 38)))
		o.draw_circle(at + Vector2(34, y + 19), 7, colour(id))
		_text(o, at + Vector2(52, y + 26), G.net.name_by(id), 19, Color("fff2c0") if me else Color("f4ecff"), 204, HORIZONTAL_ALIGNMENT_LEFT, true)
		if U.on:
			_text(o, at + Vector2(232, y + 26), str(U.points.get(id, 0)), 21, Color("ffd23a"), 76, HORIZONTAL_ALIGNMENT_CENTER, true)
		if many:
			var n: int = U.opt.wins
			_pips(o, at + Vector2(352 - (n - 1) * 8, y + 19), U.wins.get(id, 0), n, Color("fff2c0"), 6.0)
		_text(o, at + Vector2(392, y + 26), str(s[0]), 19, Color("f4ecff"), 84, HORIZONTAL_ALIGNMENT_CENTER, true)
		_text(o, at + Vector2(478, y + 26), str(s[1]), 19, Color("f4ecff"), 66, HORIZONTAL_ALIGNMENT_CENTER, true)
		y += 44


func _process(dt: float) -> void:
	super(dt)
	if G.player == null or not G.main.playing:
		sheet.visible = false
		pill.visible = false
		return
	var N = G.net
	pal_box.visible = N.hosting or N.live
	pal_l.visible = N.hosting and not N.live
	if pal_l.visible:
		pal_l.text = "Waiting for friends at %s" % (my_ip[0] if my_ip.size() > 0 else "port %d" % N.PORT)
	rows.visible = N.live
	if N.live:
		var l := everyone()
		for id in l:
			shown[id] = lerpf(shown.get(id, 1.0), _health(id), minf(1, dt * 10))
		rows.custom_minimum_size = Vector2(218, l.size() * 31 - 6)
		rows.queue_redraw()
	pal_box.reset_size()
	chips.position.y = 152.0 + pal_box.size.y if pal_box.visible else 142.0
	pill.visible = G.duel.on
	pill.queue_redraw()
	tracker.visible = not G.duel.on
	var keys: Label = hud.get_node("keys")
	if not G.duel.on:
		if keys.text != hint:
			hint = keys.text
	keys.text = "C cauldron   K set one down   Tab book\nM map   Q potion   E use   T scoreboard" if G.duel.on and not G.duel.wv else "C cards   Tab book   Q potion   T scoreboard" if G.duel.on else hint
	sheet.visible = N.live and not typing and (open == "" and Input.is_physical_key_pressed(KEY_T) or G.duel.phase in ["pause", "prize"] and open == "" and not G.duel.wv)
	if sheet.visible:
		sheet.queue_redraw()
	if open == "duel" and crowd_ != N.pals.size():   # somebody came or went
		show_panel("duel")


# ------------------------------------------------------------ pages
func show_panel(n: String) -> void:
	if n == "cauldron" and G.duel.on and G.duel.wv:
		if G.duel.phase != "ready" or G.duel.picks == [0, 0]:
			toast("The next cards come after this wave", Color("ffd8a0"))
			return
		n = "cards"
	super(n)
	match n:
		"cards": _cards()
		"duel": _duel()
		"duel_end": _duel_end()


func _wrap(v: Control, t: String, sz: int, c: Color, w := 380.0) -> void:
	var l := lab(t, sz, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	v.add_child(l)


func _choose(v: Control, title: String, key: String, opts: Array, names: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var t := lab(title, 17, Color("ffe07a"))
	t.custom_minimum_size.x = 230
	h.add_child(t)
	for i in opts.size():
		var b := btn(names[i], func(): pick_[key] = opts[i]; show_panel("duel"), 16)
		b.toggle_mode = true
		b.button_pressed = pick_[key] == opts[i]
		b.disabled = G.net.client
		b.custom_minimum_size.x = 84
		h.add_child(b)
	v.add_child(h)


## a number to type, or to nudge up and down. endless: with a switch for no end at all
func _number(v: Control, title: String, key: String, lo: int, hi: int, after: String, endless := false) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var t := lab(title, 17, Color("ffe07a"))
	t.custom_minimum_size.x = 230
	h.add_child(t)
	var off: bool = G.net.client
	var none: bool = endless and pick_[key] == 0
	if none:
		h.add_child(lab("until the host ends it", 16, Color("d0c4e8")))
	else:
		var f := _field(str(pick_[key]), str(lo), 70)
		f.max_length = 2
		f.alignment = HORIZONTAL_ALIGNMENT_CENTER
		f.editable = not off
		f.text_changed.connect(func(s: String):
			if s.is_valid_int():
				pick_[key] = clampi(int(s), lo, hi))
		f.focus_exited.connect(func(): f.text = str(pick_[key]))
		var nudge := func(n: int):
			pick_[key] = clampi(pick_[key] + n, lo, hi)
			f.text = str(pick_[key])
		var less := btn(" - ", nudge.bind(-1), 18)
		var more := btn(" + ", nudge.bind(1), 18)
		less.disabled = off
		more.disabled = off
		h.add_child(less)
		h.add_child(f)
		h.add_child(more)
		h.add_child(lab(after, 15, Color("b8a8d8")))
	if endless:
		var e := btn("Endless", func():
			pick_[key] = 3 if pick_[key] == 0 else 0
			show_panel("duel"), 16)
		e.toggle_mode = true
		e.button_pressed = none
		e.disabled = off
		h.add_child(e)
	v.add_child(h)


func _duel() -> void:
	crowd_ = G.net.pals.size()
	var v := frame("The Colosseum" if G.duel.lobby else "Duel", Vector2(740, 0))
	v.add_theme_constant_override("separation", 10)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 8)
	for q in [["duel", "Duel"], ["waves", "Boss waves"]]:
		var tb := btn("  %s  " % q[1], func(): mode_ = q[0]; show_panel("duel"), 20)
		tb.toggle_mode = true
		tb.button_pressed = mode_ == q[0]
		th.add_child(tb)
	v.add_child(th)
	if G.duel.lobby:
		var here = [G.net.name_by(G.net.me)] + G.net.pals.values().map(func(q): return q.name)
		_wrap(v, "Here: %s" % ", ".join(PackedStringArray(here)), 19, Color("ffb0d8"), 690)
		if not G.net.client and G.net.pals.size() < G.net.MOST - 1 and my_ip.size() > 0:
			var ah := HBoxContainer.new()
			ah.add_theme_constant_override("separation", 12)
			ah.add_child(lab("Your address:", 16, Color("d0c4e8")))
			ah.add_child(lab(my_ip[0], 24, Color("ffe07a"), true))
			ah.add_child(btn("Copy", func(): DisplayServer.clipboard_set(my_ip[0]); toast("Copied", Color("a8ffb0")), 14))
			v.add_child(ah)
			_wrap(v, "Friends pick Play with friends on their title screen, type it under Join, and appear here.", 15, Color("b8a8d8"), 690)
	if mode_ == "waves":
		_waves_page(v)
		return
	_wrap(v, "Every round starts in the wilds. Gather, break the dark stones with the blue crack for mana crystals, look for scrolls in the guarded chests, and brew until the time is up. You can only brew at a cauldron: you carry two, and each burns for five minutes. Fire lights it again. Then you all fight in the colosseum with what you made. The winner takes the prize, and it is back to the wilds for the next round.", 16, Color("f4ecff"), 690)
	_wrap(v, "A spell takes a mana crystal, a legendary takes one to %d scrolls, the stronger the more (and one missing ingredient is forgiven), a potion takes neither. The winner of a round gets %d gold for their adventure and a crown for the wardrobe, everyone else %d gold." % [D.PRICE.values().max(), G.duel.WIN, G.duel.LOSE], 15, Color("d0c4e8"), 690)
	_number(v, "Rounds", "times", 1, 99, "most rounds won takes the match", true)
	_choose(v, "Next round, you", "keep", [true, false], ["Keep your spells", "Start from nothing"])
	_number(v, "Time in the wilds", "mins", 1, 60, "minutes")
	_choose(v, "Fights to win a round", "wins", [1, 2, 3], ["1", "2", "3"])
	_choose(v, "Fighting in the wilds", "wild", [true, false], ["Allowed", "Not allowed"])
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var b := btn("  Start  ", func():
		var e: String = G.duel.start(pick_)
		if e != "":
			toast(e, Color("ffb0a0"), "deny"), 22)
	b.disabled = G.net.client or not G.net.live
	b.add_theme_stylebox_override("normal", box(Color("d07a1e"), Color("ffe07a"), 3, 14, 9))
	h.add_child(b)
	h.add_child(btn("Walk around" if G.duel.lobby else "Back", close if G.duel.lobby else func(): show_panel("pause"), 18))
	if b.disabled:
		var l := lab("The host chooses, and starts it" if G.net.client else "Waiting for somebody to join", 15, Color("ffb0a0"))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
	v.add_child(h)


func _waves_page(v: Control) -> void:
	_wrap(v, "Everyone on the same side. Bosses come at you one wave after another, and after each wave you pick a legendary spell and a blessing. You start with two spells. How far can you get?", 16, Color("f4ecff"), 690)
	_wrap(v, "If a friend falls, stand next to them to help them up. Everybody is back on their feet for the next wave, and it is over when all of you are down. Alone works too. %s" % ("Your best so far: %d wave%s." % [G.net.waves, "" if G.net.waves == 1 else "s"] if G.net.waves > 0 else ""), 15, Color("d0c4e8"), 690)
	for q in [["The bosses", "hard", [0, 1, 2], ["Gentle", "Normal", "Cruel"]], ["Hitting each other", "ff", [false, true], ["Off", "On"]]]:
		var h0 := HBoxContainer.new()
		h0.add_theme_constant_override("separation", 8)
		var t := lab(q[0], 17, Color("ffe07a"))
		t.custom_minimum_size.x = 230
		h0.add_child(t)
		for i in q[2].size():
			var b0 := btn(q[3][i], func(): wpick_[q[1]] = q[2][i]; show_panel("duel"), 16)
			b0.toggle_mode = true
			b0.button_pressed = wpick_[q[1]] == q[2][i]
			b0.disabled = G.net.client
			b0.custom_minimum_size.x = 84
			h0.add_child(b0)
		v.add_child(h0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var b := btn("  Start  ", func():
		var e: String = G.duel.start(wpick_)
		if e != "":
			toast(e, Color("ffb0a0"), "deny"), 22)
	b.disabled = G.net.client
	b.add_theme_stylebox_override("normal", box(Color("d07a1e"), Color("ffe07a"), 3, 14, 9))
	h.add_child(b)
	h.add_child(btn("Walk around" if G.duel.lobby else "Back", close if G.duel.lobby else func(): show_panel("pause"), 18))
	if b.disabled:
		var l := lab("The host chooses, and starts it", 15, Color("ffb0a0"))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
	v.add_child(h)


# ------------------------------------------------------------ the cards between two waves
func _cards() -> void:
	var U = G.duel
	var v := frame("Wave %d is next" % U.n, Vector2(900, 0))
	v.add_theme_constant_override("separation", 12)
	_wrap(v, "%s%s" % [U._names(), "" if U.twist == "" else ".  " + U.TWIST[U.twist][0]], 17, Color("ffb090"), 860)
	if U.picks[0] > 0:
		v.add_child(lab("Pick %s" % ("two spells" if U.picks[0] == 2 else "one more spell" if U.n == 1 else "a spell"), 20, Color("ffe07a"), true))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		for id in U.hand[0]:
			var s: Dictionary = D.leg_spell(id)
			h.add_child(_pick_card(s, s.name, s.desc, D.RCOL[s.rar], ["", "Legendary", "Legendary", "Mighty", "Ridiculous", "Ridiculous"][D.price(id)], func(): U.take_spell(id), 166 if U.hand[0].size() > 3 else 210))
		v.add_child(h)
	if U.picks[1] > 0:
		v.add_child(lab("Pick a blessing", 20, Color("ffe07a"), true))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		for id in U.hand[1]:
			var q: Array = U.BLESS[id]
			var have: int = U.bless.get(id, 0)
			h.add_child(_pick_card({"born": "", "el": q[2], "el2": "", "rar": 2, "form": q[3], "leg": "", "tw": []}, q[0], q[1], D.EL[q[2]].mid.lightened(.35), "You have %d" % have if have > 0 else "", func(): U.take_boon(id), 210))
		v.add_child(h)
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 12)
	if U.picks == [0, 0]:
		f.add_child(lab("Ready. The wave starts in a moment" if U.lone() else "Ready. Waiting for the others", 18, Color("a8ffb0")))
	else:
		var r := btn("Deal again", func(): U.redeal(); show_panel("cards"), 17)
		r.disabled = U.dealt
		r.tooltip_text = "Once per wave"
		f.add_child(r)
		f.add_child(btn("Look around first", close, 17))
	v.add_child(f)


func _pick_card(s: Dictionary, nm_: String, say: String, col: Color, tag: String, cb: Callable, w: float) -> Control:
	var b := btn("", func():
		cb.call()
		if G.duel.picks == [0, 0]:
			close()
		else:
			show_panel("cards"), 15)
	b.custom_minimum_size = Vector2(w, 236)
	b.add_theme_stylebox_override("normal", box(Color(.12, .07, .21, .96), Color(col, .55), 2, 14, 8))
	b.add_theme_stylebox_override("hover", box(Color(.20, .12, .33, .98), col, 3, 14, 8))
	b.add_theme_stylebox_override("pressed", box(Color(.26, .16, .40, .98), Color.WHITE, 3, 14, 8))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10; v.offset_right = -10; v.offset_top = 12; v.offset_bottom = -10
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 5)
	b.add_child(v)
	var ic: Control = ICON.new(s, 66)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	for q in [[nm_, 17, col, true], [say, 13, Color("e4dcf4"), false], [tag, 13, Color("ffd23a"), false]]:
		if q[0] == "":
			continue
		var l := lab(q[0], q[1], q[2], q[3])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = w - 20
		if q[1] == 13 and q[0] == say:
			l.size_flags_vertical = Control.SIZE_EXPAND_FILL
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
			l.max_lines_visible = 6
		v.add_child(l)
	return b


## who did what to whom
func _draw_deeds(o: Control, top := 0.0) -> void:
	var U = G.duel
	var l := everyone()
	var w := 640.0
	var at := Vector2(-w / 2, top)
	var t: Dictionary = U.titles()
	o.draw_style_box(box(Color(.09, .05, .17, .93), Color("ffe07a", .7), 2, 16, 0), Rect2(at, Vector2(w, 58.0 + l.size() * 52.0)))
	for q in [["Player", 26.0, 200.0], ["Damage", 330.0, 90.0], ["Fell", 430.0, 70.0], ["Helped up", 510.0, 100.0]]:
		_text(o, at + Vector2(q[1], 34), q[0], 14, Color("b8a8d8"), q[2], HORIZONTAL_ALIGNMENT_LEFT if q[0] == "Player" else HORIZONTAL_ALIGNMENT_CENTER)
	var y := 48.0
	for id in l:
		var me: bool = id == G.net.me
		var s: Array = U.sums.get(id, [0.0, 0, 0])
		o.draw_style_box(box(Color(1, 1, 1, .10 if me else .04), Color(0, 0, 0, 0), 0, 9, 0), Rect2(at + Vector2(14, y), Vector2(w - 28, 46)))
		o.draw_circle(at + Vector2(34, y + 23), 7, colour(id))
		_text(o, at + Vector2(52, y + 21), G.net.name_by(id), 18, Color("fff2c0") if me else Color("f4ecff"), 270, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(o, at + Vector2(52, y + 38), t.get(id, ""), 13, Color("ffb0d8"), 270)
		_text(o, at + Vector2(330, y + 30), _many(s[0]), 20, Color("ffd23a"), 90, HORIZONTAL_ALIGNMENT_CENTER, true)
		_text(o, at + Vector2(430, y + 30), str(s[1]), 19, Color("f4ecff"), 70, HORIZONTAL_ALIGNMENT_CENTER, true)
		_text(o, at + Vector2(510, y + 30), str(s[2]), 19, Color("f4ecff"), 100, HORIZONTAL_ALIGNMENT_CENTER, true)
		y += 52


func _waves_end() -> void:
	var U = G.duel
	var got := maxi(0, U.n - 1)
	var v := frame("You made it through %d wave%s" % [got, "" if got == 1 else "s"] if got > 0 else "Wave 1 was enough", Vector2(680, 0))
	v.get_child(0).get_child(1).queue_free()
	_wrap(v, "Further than ever before!" if U.beat else "Your best is still %d" % G.net.waves, 19, Color("ffd23a") if U.beat else Color("d0c4e8"), 640)
	_wrap(v, "%s got the last word." % U._names(), 16, Color("ffb090"), 640)
	var o := Control.new()
	o.custom_minimum_size = Vector2(644, 60 + everyone().size() * 52)
	o.draw.connect(func():
		o.draw_set_transform(Vector2(o.size.x / 2, 0))
		_draw_deeds(o))
	v.add_child(o)
	if U.earned > 0:
		_wrap(v, "%d gold for your adventure." % U.earned, 16, Color("ffe6a0"), 640)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	if G.net.client:
		var l := lab("The host decides what happens next", 16, Color("b8a8d8"))
		h.add_child(l)
	else:
		var b := btn("  Again!  ", func(): U.once_more(), 24)
		b.add_theme_stylebox_override("normal", box(Color("d07a1e"), Color("ffe07a"), 3, 14, 9))
		h.add_child(b)
		h.add_child(btn("  Back to the waiting room  " if U.lobby else "  Everyone home  ", func(): U.finish(), 18))
	v.add_child(h)


func _duel_end() -> void:
	if G.duel.wv:
		_waves_end()
		return
	var U = G.duel
	var v := frame("You win the match!" if U.lead == G.net.me else "%s wins the match" % G.net.name_by(U.lead) if U.lead != 0 else "Nobody wins the match", Vector2(600, 0))
	v.get_child(0).get_child(1).queue_free()   # no Close here: everybody goes home together
	var o := Control.new()
	o.custom_minimum_size = Vector2(564, 60 + everyone().size() * 44)
	o.draw.connect(func():
		o.draw_set_transform(Vector2(o.size.x / 2, 0))
		_draw_sheet(o))
	v.add_child(o)
	var say := "%d gold for your adventure." % U.earned if U.earned > 0 else ""
	if U.mine > 0:
		say += (" " if say != "" else "") + "A crown is waiting in your wardrobe. Rounds won, ever: %d" % G.net.won
	if say != "":
		_wrap(v, say, 17, Color("ffe6a0"), 560)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	if not G.net.client:
		h.add_child(btn("  Back to the waiting room  " if G.duel.lobby else "  Everyone home  ", func(): G.duel.finish(), 20))
	var l := lab("", 16, Color("b8a8d8"))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.draw.connect(func(): l.text = ("Back in %d seconds" if G.duel.lobby else "Home in %d seconds") % maxi(0, ceili(G.duel.left)))
	var tm := Timer.new()
	tm.wait_time = .25
	tm.autostart = true
	tm.timeout.connect(l.queue_redraw)
	l.add_child(tm)
	h.add_child(l)
	v.add_child(h)


## the legendaries, those you are closest to first. A click brews one, if it can be done
var leg_find := ""


func legends_list(cv: VBoxContainer) -> void:
	cv.add_child(lab("Legendary recipes", 20, Color("ffcf6a"), true))
	cv.add_child(lab("The stronger it is, the more scrolls it takes. A missing ingredient is forgiven." , 14, Color("b8a8d8")))
	var f := LineEdit.new()
	f.placeholder_text = "Find a legendary"
	f.text = leg_find
	f.clear_button_enabled = true
	f.add_theme_font_size_override("font_size", 16)
	cv.add_child(f)
	var rows := []
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(520, 160)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cv.add_child(sc)
	var b := VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 4)
	sc.add_child(b)
	var l := []
	for id in D.LEG:
		if not G.found.has("L" + id):
			l.append([G.duel.lacks(id).size(), D.price(id), id])
	l.sort()
	for q in l:
		var L: Array = D.LEG[q[2]]
		var n: int = q[1]
		var can: bool = q[0] <= 1 and G.duel.scrolls >= n and hot == 2
		var parts := []
		for i in L[1].split(" "):
			parts.append(("%s" if G.bag.get(i, 0) > 0 else "(%s)") % D.ING[i][0])
		var row := HBoxContainer.new()
		b.add_child(row)
		rows.append([row, (L[0] + " " + L[5] + " " + D.EL[L[4]].n + " " + D.saga(q[2]) + " " + " ".join(PackedStringArray(parts))).to_lower()])
		var x := btn("%s   %s" % [L[0], ", ".join(PackedStringArray(parts))], func(): brew_leg(q[2]), 14)
		x.alignment = HORIZONTAL_ALIGNMENT_LEFT
		x.clip_text = true
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.tooltip_text = "%s\n%s\n%s. In brackets: what you do not have" % [L[5], ", ".join(PackedStringArray(parts)), G.duel.scrolls_(n)]
		x.disabled = not can
		x.add_theme_color_override("font_disabled_color", Color("c8b8e0") if q[0] <= 1 else Color("7a6a94"))
		row.add_child(x)
		var pr := Control.new()   # the price in pictures: bright for the ones you have
		pr.custom_minimum_size = Vector2(118, 0)
		pr.draw.connect(func():
			for i in n:
				_scroll(pr, Vector2(14 + i * 22, pr.size.y / 2), i < G.duel.scrolls))
		row.add_child(pr)
	var sift := func(t: String):
		var w := t.strip_edges().to_lower()
		for z in rows:
			z[0].visible = w == "" or w in z[1]
	f.text_changed.connect(func(t: String): leg_find = t; sift.call(t))
	f.text_submitted.connect(func(_t): f.release_focus())
	sift.call(leg_find)


func brew_leg(id: String) -> void:
	if G.duel.scrolls < D.price(id) or G.duel.lacks(id).size() > 1 or _hot() < 2:
		return
	rec = []
	pot_mode = false
	fresh = true
	last_rec = []
	last_made = G.main.craft(Array(D.LEG[id][1].split(" ")), false)
	show_panel("cauldron")
