extends "res://scripts/pages.gd"
## The mirror: who you are, down to the colour of your laces.
const KIN = preload("res://scripts/kin.gd")
const TABS := ["Kind", "Hair", "Face", "Clothes", "Armor", "Extras", "Body", "Outfits"]
const FACE := [["Eyes", "eyes"], ["One eye shut", "wink"], ["Brows", "brows"], ["Mouth", "mouth"], ["Beard", "beard"], ["Marks", "marks"], ["Glasses and masks", "mask"]]
const WEAR := [["Hat", "hat"], ["Top", "top"], ["Trousers", "pants"], ["Belt", "belt"], ["Shoes", "shoes"], ["Hands", "gloves"], ["Cape", "cape"], ["Neck", "neck"], ["On your back", "back"]]
const WIELD := preload("res://scripts/wield.gd")
const MORE_ := [["Body", "build"], ["Ears", "ears"], ["Horns", "horns"], ["Tail", "tail"], ["Wings", "wings"], ["In your hand", "held"]]
const PAGES := {"Hair": [["Hair", "hair"]], "Face": FACE, "Clothes": WEAR, "Armor": [["Chest", "armour"], ["Hips", "guard"]], "Extras": MORE_}
## what the little pictures look at: middle, how much is seen, turned how far
const VIEW := {"build": [Vector3(0, .56, 0), 1.35, .35], "hair": [Vector3(0, .95, 0), .70, .45], "hat": [Vector3(0, 1.06, 0), .92, .45], "ears": [Vector3(0, .98, 0), .74, .35], "horns": [Vector3(0, 1.06, 0), .78, .35],
	"eyes": [Vector3(.0, .925, 0), .30, .18], "wink": [Vector3(.0, .925, 0), .30, .0], "armour": [Vector3(0, .60, 0), .66, .35], "guard": [Vector3(0, .42, 0), .50, .40], "brows": [Vector3(0, .955, 0), .32, .18], "mouth": [Vector3(0, .85, 0), .24, .10], "beard": [Vector3(0, .82, 0), .46, .35], "marks": [Vector3(0, .925, 0), .40, .30], "mask": [Vector3(0, .94, 0), .48, .40],
	"top": [Vector3(0, .53, 0), .74, .30], "pants": [Vector3(0, .27, 0), .56, .35], "belt": [Vector3(0, .43, 0), .42, .30], "shoes": [Vector3(0, .115, 0), .32, .60], "gloves": [Vector3(.285, .48, 0), .30, .45], "neck": [Vector3(0, .72, 0), .40, .25],
	"cape": [Vector3(0, .50, 0), .95, PI + .5], "back": [Vector3(0, .58, 0), .98, PI + .4], "tail": [Vector3(0, .42, 0), .95, PI + .75], "wings": [Vector3(0, .66, 0), 1.25, PI + .3],
	"kind": [Vector3(0, .84, 0), .84, .35], "all": [Vector3(0, .60, 0), 1.42, .35]}
## where the big figure is looked at: height, how near, turned how far
const FOCUS := {"build": [.60, 3.0, .3], "armour": [.78, 2.3, .3], "guard": [.52, 2.0, .3], "top": [.75, 2.4, .3], "pants": [.42, 2.2, .3], "belt": [.62, 1.8, .3], "shoes": [.24, 1.7, .5], "gloves": [.72, 2.4, .3], "neck": [.92, 1.8, .3], "cape": [.80, 3.0, PI + .4], "back": [.80, 3.0, PI + .4], "tail": [.62, 3.0, PI + .6], "wings": [.85, 3.4, PI + .3], "horns": [1.18, 2.1, .3], "hat": [1.18, 2.2, .3], "ears": [1.10, 2.0, .3]}
const TILE := 104.0
const CN := {"buildc": "Barrel", "buildc2": "Drum skin", "hairc": "Hair", "hairc2": "Second hair colour", "eye": "Eyes", "eye2": "Right eye", "browc": "Brows and beard", "lipc": "Lips", "markc": "Marks", "maskc": "Mask", "hornc": "Horns, fins and spikes", "tailc": "Tail fur", "wingc": "Wings", "wingc2": "Wing edges"}
var tab := 0
var opts: VBoxContainer
var opts_sc: ScrollContainer
var tab_b := []
var mixing := false
var arm_view: Node3D
var closer := 0.0
var m_cam: Camera3D
var chip_row: HFlowContainer
var under: VBoxContainer
var at_ := {}          # which part is open on each page
var tiles := []        # {b, vp, who, look: Callable, on: Callable, was, view}
var turn_n := 0
var air_: Environment


func _style() -> void:
	var v := frame("The mirror", Vector2(1180, 700))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(430, 610)
	svc.stretch = true
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	svc.add_child(sv)
	h.add_child(svc)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(.16, .10, .27)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.62, .6, .8)
	e.ambient_light_energy = .7
	env.environment = e
	sv.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.7, .55, 0)
	sun.light_energy = .88
	sun.light_color = Color(1, .95, .85)
	sv.add_child(sun)
	m_cam = Camera3D.new()
	m_cam.fov = 32
	sv.add_child(m_cam)
	mdl_view = LOOK.body()
	sv.add_child(mdl_view)
	arm_view = null
	_dress()
	svc.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			dragging = ev.pressed
			hold_spin = 3.0
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			closer = clampf(closer + (.2 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -.2), 0, 1)
			_eye()
		elif ev is InputEventMouseMotion and dragging:
			spin += ev.relative.x * .012)
	var rv := VBoxContainer.new()
	rv.custom_minimum_size = Vector2(680, 610)
	rv.add_theme_constant_override("separation", 10)
	h.add_child(rv)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 5)
	rv.add_child(th)
	tab_b.clear()
	for i in TABS.size():
		var b := btn(TABS[i], _turn.bind(i), 16)
		b.toggle_mode = true
		th.add_child(b)
		tab_b.append(b)
	chip_row = HFlowContainer.new()
	chip_row.add_theme_constant_override("h_separation", 5); chip_row.add_theme_constant_override("v_separation", 5)
	rv.add_child(chip_row)
	opts_sc = ScrollContainer.new()
	opts_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opts_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(opts_sc)
	opts = VBoxContainer.new()
	opts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts.add_theme_constant_override("separation", 7)
	opts_sc.add_child(opts)
	under = VBoxContainer.new()
	under.add_theme_constant_override("separation", 6)
	rv.add_child(under)
	air_ = e.duplicate()
	air_.background_color = Color(.27, .20, .40)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 10)
	bh.add_child(btn("Surprise me", func():
		G.look = LOOK.shuffle()
		_restyle(), 17))
	bh.add_child(btn("Start over", func():
		G.look = {}
		_restyle(), 17))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(gap)
	var ok_ := btn("  That's me  ", leave, 18)
	ok_.add_theme_stylebox_override("normal", box(Color("d07a1e"), Color("ffe07a"), 3, 14, 9))
	bh.add_child(ok_)
	rv.add_child(bh)
	_turn(tab)


func _eye() -> void:   # the wheel leans in to the face
	var f: Array = FOCUS.get(_slot(), [1.0, 3.75, .4]) if closer == 0 else [1.0, 3.75, .4]
	m_cam.position = Vector3(0, lerpf(f[0], 1.14, closer), lerpf(f[1], 1.35, closer))
	m_cam.rotation.x = lerpf(-.06, -.02, closer)


## the part whose pictures are up, if it is that sort of page
func _slot() -> String:
	var P: Array = PAGES.get(TABS[tab], [])
	return "" if P.is_empty() else P[at_.get(tab, 0)][1]


## every little picture is a room of its own, lit the same way
func _light(vp: SubViewport) -> void:
	var we := WorldEnvironment.new()
	we.environment = air_
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.7, .55, 0)
	sun.light_energy = .88
	sun.light_color = Color(1, .95, .85)
	vp.add_child(sun)


func _turn(i: int) -> void:
	var from := _slot()
	tab = i
	if _slot() != from or tiles.is_empty():
		opts_sc.scroll_vertical = 0
		closer = .75 if TABS[i] in ["Hair", "Face"] else 0.0
		spin = FOCUS.get(_slot(), [0, 0, .4])[2]
		hold_spin = 6.0
	_eye()
	for k in tab_b.size():
		tab_b[k].button_pressed = k == i
	for box_ in [opts, chip_row]:
		for c in box_.get_children():
			box_.remove_child(c)
			c.queue_free()
	tiles.clear()
	turn_n += 1
	var P: Array = PAGES.get(TABS[i], [])
	chip_row.visible = P.size() > 1
	if P.size() > 1:
		for k in P.size():
			var b := btn(P[k][0], func(): _open(k), 14)
			b.toggle_mode = true
			b.button_pressed = k == at_.get(tab, 0)
			chip_row.add_child(b)
	match TABS[i]:
		"Kind": _t_kind()
		"Body":
			_size("Height", "tall", "Short", "Tall")
			_size("Build", "wide", "Slim", "Broad")
			_size("Head", "head", "Small", "Large")
		"Outfits": _t_outfits()
		_: _t_parts(_slot())
	_below()
	_draw_tiles(turn_n)


func _open(k: int) -> void:
	at_[tab] = k
	tiles.clear()
	_turn(tab)


## what stands under the pictures: the colours, or the story of your kind
func _below() -> void:
	for c in under.get_children():
		under.remove_child(c)
		c.queue_free()
	var l: Dictionary = LOOK.full(G.look)
	match TABS[tab]:
		"Kind": _tale(l)
		"Body": _shade("Skin", "skin")
		_:
			var slot := _slot()
			if slot != "":
				for c in LOOK.SLOT[slot][2]:
					if _shows(slot, c, l):
						_shade(CN.get(c, "Colour" if not c.ends_with("2") else "Second colour"), c)
				var S: Array = LOOK.SIDED.get(slot, [[], ""])
				if l[slot] in S[0]:
					var b := btn("Put it on the other side", func(): _set_look(S[1], 1 - int(LOOK.full(G.look)[S[1]] != 0)), 16)
					b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
					under.add_child(b)
				if slot == "hat" and l.hat in LOOK.UNDER and l.hair != 29:
					var b := btn("Wear it over the hair" if l.hatunder != 0 else "Wear it under the hair", func(): _set_look("hatunder", 1 - int(LOOK.full(G.look).hatunder != 0)), 16)
					b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
					under.add_child(b)


func _grid(gap := 5) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap); f.add_theme_constant_override("v_separation", gap)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts.add_child(f)
	return f


## a picture to press. look: what to show, on: whether it is what you have now
func _tile(into: Control, name_: String, view: String, look: Callable, on: Callable, go: Callable, sz := Vector2(TILE, TILE + 16)) -> Button:
	var b := btn("", go)
	b.custom_minimum_size = sz
	b.tooltip_text = name_
	var pic := TextureRect.new()
	pic.position = Vector2(4, 4)
	pic.size = Vector2(sz.x - 8, sz.y - 26)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var t := lab(name_, 12)
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.position = Vector2(3, sz.y - 21)
	t.size = Vector2(sz.x - 6, 18)
	b.add_child(t)
	into.add_child(b)
	var fs := 12
	while fs > 9 and t.get_theme_font("font").get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > sz.x - 10:
		fs -= 1
	t.add_theme_font_size_override("font_size", fs)
	tiles.append({"b": b, "pic": pic, "vp": null, "who": null, "look": look, "on": on, "was": {}, "view": view})
	_mark(tiles[-1])
	return b


func _mark(t: Dictionary) -> void:
	var on: bool = t.on.call()
	for st in ["normal", "hover", "pressed", "disabled"]:
		t.b.add_theme_stylebox_override(st, box(Color("4a3478") if on else Color("33244f") if st != "hover" else Color("46326c"), Color("ffe07a") if on else (LINE if st == "hover" else Color("55407c")), 3 if on else 2, 10, 0))


## one at a time, worked out on other threads, so the page opens at once and nothing stands still
func _draw_tiles(n: int) -> void:
	var L := tiles.duplicate()
	for i in L.size():
		for j in range(i, mini(i + 3, L.size())):      # the next ones are being cut out meanwhile
			if not L[j].has("job"):
				L[j].job = _begin(L[j].look.call())
		await _done(L[i].job)
		await get_tree().process_frame
		if n != turn_n or panel == null or open != "style":
			return
		_shoot(L[i], i)


var jobs := []


func _begin(l: Dictionary) -> int:
	if l.is_empty() or LOOK.is_ready(l):
		return -1
	var id := WorkerThreadPool.add_task(LOOK.prepare.bind(l.duplicate(true)))
	jobs.append(id)
	return id


func _done(id: int) -> void:
	while id in jobs:
		for j in jobs.duplicate():
			if WorkerThreadPool.is_task_completed(j):
				WorkerThreadPool.wait_for_task_completion(j)
				jobs.erase(j)
		if id in jobs:
			await get_tree().process_frame


func _shoot(t: Dictionary, i := 0) -> void:
	var l: Dictionary = t.look.call()
	if l == t.was or l.is_empty():
		return
	t.was = l
	const BIG := 3.0      # (outlines are only drawn from a little way off)
	if t.vp == null:
		var vp := SubViewport.new()
		vp.size = Vector2i(t.pic.size * 1.5)
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		t.vp = vp
		t.at = Vector3.ZERO
		_light(vp)
		var cam := Camera3D.new()
		cam.fov = 18
		cam.far = 40
		vp.add_child(cam)
		t.cam = cam
		t.b.add_child(vp)
	elif t.who:
		t.who.free()
	var V: Array = VIEW.get(t.view, VIEW.all)
	var c: Vector3 = V[0]
	var sz: float = V[1]
	var w: Node3D = LOOK.weapon(l) if t.view == "held" else null
	if w:
		t.vp.add_child(w)
		var a := AABB()
		for m in w.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (w.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			a = b if a.size == Vector3.ZERO else a.merge(b)
		w.rotation = Vector3(0, .5, -.6)
		c = w.basis * a.get_center()
		sz = maxf(a.get_longest_axis_size() * .92, .3)
	else:
		w = LOOK.body()
		t.vp.add_child(w)
		LOOK.apply(w, l)
		if t.view in ["all", "kind", "held"]:
			_stand(w)
		w.rotation.y = V[2]
		if t.view == "all":
			w.scale = LOOK.frame(l)
		c = w.basis * c if t.view == "gloves" else c
	w.scale *= BIG
	w.position = t.at
	t.who = w
	t.cam.position = t.at + c * BIG + Vector3(0, 0, sz * BIG * .5 / tan(deg_to_rad(9)))
	_click(t)


## the picture is taken once everything has found its place, two frames on. Until then the old one stays up
func _click(t: Dictionary) -> void:
	t["n"] = t.get("n", 0) + 1
	var n: int = t.n
	for i in 2:
		await get_tree().process_frame
	if n == t.n and is_instance_valid(t.vp):
		t.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		t.pic.texture = t.vp.get_texture()


## a plain figure in your colours, with one thing on
func _plain(slot: String, i: int) -> Dictionary:
	var me: Dictionary = LOOK.full(G.look)
	var l := {"v": 2, "race": me.race, "hat": 5, "hair": 29, "top": 8, "topc": "a49ec0", "topc2": "a49ec0", "pants": 7, "pantsc": "6e6888", "pantsc2": "6e6888", "shoes": 5, "cape": 1, "neck": 1, "held": 8, "tail": 0, "wings": 0}
	for k in ["skin", "eye", "eye2", "browc"] + (LOOK.SLOT[slot][2] if slot != "" else []):
		if me.has(k):
			l[k] = me[k]
	for q in LOOK.SIDED:
		l[LOOK.SIDED[q][1]] = me[LOOK.SIDED[q][1]]
	if slot in ["gloves", "neck"]:
		l.top = 14 if slot == "gloves" else 8
	if slot == "brows" or slot == "beard":
		l.browc = LOOK.colour(me, "browc")
	if slot == "tail":
		l.tailc = LOOK.colour(me, "tailc")
	if slot == "mouth":
		l.beard = 0
	l[slot] = i
	return LOOK.full(l)


func _t_parts(slot: String) -> void:
	var l: Dictionary = LOOK.full(G.look)
	if l.race == 3 and slot in ["eyes", "wink", "brows", "mouth", "beard", "marks"]:
		opts.add_child(_say("Skeletons have no face to put this on. It will be there again if you pick another kind."))
		return
	var f := _grid()
	var names: Dictionary = LOOK.SLOT[slot][1]
	for i in names:
		if slot == "hat" and i == 6 and G.net.won == 0 and l.hat != 6:   # only for whoever has won a duel
			continue
		_tile(f, names[i], slot, _plain.bind(slot, i), func(): return LOOK.full(G.look)[slot] == i, _set_look.bind(slot, i))


func _t_kind() -> void:
	var f := _grid(5)
	for i in LOOK.KIND.size():
		_tile(f, LOOK.KIND[i][0], "kind", func():
			var m := {"v": 2, "hat": 5, "hair": 0, "cape": 1, "neck": 1, "held": 8, "top": 8, "topc": "a49ec0", "topc2": "a49ec0"}
			LOOK.be(m, i)
			return LOOK.full(m), func(): return LOOK.full(G.look).race == i, func():
			var m: Dictionary = LOOK.full(G.look)
			LOOK.be(m, i)
			G.look = m
			_restyle(), Vector2(78, 98))


func _tale(l: Dictionary) -> void:
	var R: Array = KIN.TALE[l.race]
	under.add_child(lab(LOOK.KIND[l.race][0], 22, Color("ffe07a"), true))
	under.add_child(_say(R[0], 15))
	for q in range(1, R.size()):
		var k := [["F", "V", "G"][q - 1], R[q]]
		if k[1] == "":
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var c := lab(" %s " % k[0], 17, Color("1b1430"))
		c.add_theme_stylebox_override("normal", box(Color("ffe07a"), Color("c8862a"), 2, 8, 3))
		c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(c)
		h.add_child(_say(k[1], 15))
		under.add_child(h)
	under.add_child(_say("You can still change every part: a horned human or a hornless oni is fine. What you can do comes from the kind you pick here.", 13, Color("b8a8d8")))


func _say(t: String, sz := 16, col := Color("f4ecff")) -> Label:
	var s := lab(t, sz, col)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s


## a colour is only offered while something on you takes it
func _shows(slot: String, c: String, l: Dictionary) -> bool:
	if slot in ["hair", "eyes", "horns", "brows"] and not c.ends_with("2") or c == "eye2":
		return true
	if slot == "beard":
		return false
	if c == "tailc":
		return LOOK._surfaces("back").s.has("tail%dh" % LOOK.worn(l, "tail"))
	var n: String = slot + str(LOOK.worn(l, slot)) + ("b" if c.ends_with("2") else "")
	return LOOK._surfaces(LOOK.SLOT[slot][0]).s.has(n)


func _shade(title: String, key: String) -> void:
	var l: Dictionary = LOOK.full(G.look)
	var now: String = LOOK.colour(l, key)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 4); f.add_theme_constant_override("v_separation", 4)
	var t := lab(title, 14, Color("cfc0ea"))
	t.custom_minimum_size = Vector2(104, 28)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.add_child(t)
	var cp := ColorPickerButton.new()
	cp.custom_minimum_size = Vector2(60, 28)
	cp.color = Color(now) if now != "" else Color.WHITE
	cp.edit_alpha = false
	cp.focus_mode = Control.FOCUS_NONE
	cp.tooltip_text = "Mix your own"
	var p := cp.get_picker()
	p.presets_visible = false
	p.sampler_visible = false
	p.color_modes_visible = false
	p.can_add_swatches = false
	p.picker_shape = ColorPicker.SHAPE_HSV_WHEEL
	cp.color_changed.connect(func(c: Color):
		var m: Dictionary = LOOK.full(G.look)
		m[key] = c.to_html(false)
		G.look = m
		mixing = true
		_dress())
	cp.popup_closed.connect(func():
		if mixing:
			mixing = false
			_restyle.call_deferred())      # (it is thrown away with its row: let it finish closing first)
	f.add_child(cp)
	for c in LOOK.MORE.get("eye" if key == "eye2" else "hairc" if key in ["browc", "hairc2"] else key, LOOK.MORE[""]):
		var b := btn("", _tint.bind(key, c))
		b.custom_minimum_size = Vector2(25, 26)
		var on: bool = now == c
		var q := Color(c)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, box(q, Color.WHITE if on else (LINE if st == "hover" else q.darkened(.45)), 3 if on else 2, 13, 0))
		f.add_child(b)
	under.add_child(f)


func _tint(key: String, c: String) -> void:
	var m: Dictionary = LOOK.full(G.look)
	m[key] = c
	G.look = m
	_restyle()


func _size(title: String, key: String, a: String, b: String) -> void:
	opts.add_child(lab(title, 17, Color("ffe07a")))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var la := lab(a, 14, Color("cfc0ea"))
	la.custom_minimum_size.x = 60
	h.add_child(la)
	var s := HSlider.new()
	s.min_value = .84; s.max_value = 1.16; s.step = .01
	s.value = LOOK.full(G.look)[key]
	s.custom_minimum_size = Vector2(420, 26)
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(x: float):
		var m: Dictionary = LOOK.full(G.look)
		m[key] = x
		G.look = m
		_dress())
	s.drag_ended.connect(func(_c): _restyle())
	h.add_child(s)
	h.add_child(lab(b, 14, Color("cfc0ea")))
	opts.add_child(h)


func _t_outfits() -> void:
	opts.add_child(lab("Yours: keep up to eight", 17, Color("ffe07a")))
	var kept := G.wardrobe()
	var f := _grid(5)
	for i in 8:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		var has: bool = i < kept.size() and kept[i] is Dictionary and not kept[i].is_empty()
		var b := _tile(v, "Look %d" % (i + 1) if has else "Empty", "all", func(): return LOOK.full(kept[i]) if has else {}, func(): return has and LOOK.full(kept[i]) == LOOK.full(G.look), func():
			G.look = LOOK.full(kept[i])
			_restyle(), Vector2(77, 100))
		b.disabled = not has
		v.add_child(btn("Keep here", func():
			while kept.size() < 8:
				kept.append({})
			kept[i] = LOOK.full(G.look)
			G.keep_wardrobe(kept)
			var at := opts_sc.scroll_vertical
			_turn(tab)
			await get_tree().process_frame
			if panel and open == "style":
				opts_sc.scroll_vertical = at, 12))
		f.add_child(v)
	opts.add_child(lab("Ideas to start from", 17, Color("ffe07a")))
	var g := _grid(6)
	for n in LOOK.IDEAS:
		var idea := func() -> Dictionary:
			var m: Dictionary = LOOK.IDEAS[n].duplicate()
			m["v"] = 2
			return LOOK.full(m)
		_tile(g, n, "all", idea, func(): return LOOK.full(G.look) == idea.call(), func():
			G.look = idea.call()
			_restyle(), Vector2(104, 142))


## the figure in the glass
func _dress() -> void:
	var l: Dictionary = LOOK.full(G.look)
	LOOK.apply(mdl_view, l)
	mdl_view.scale = LOOK.frame(l)
	_stand(mdl_view)
	if arm_view:
		arm_view.queue_free()
		arm_view = null
	var w = LOOK.weapon(l)
	if w:
		var sk: Skeleton3D = mdl_view.find_children("*", "Skeleton3D", true, false)[0]
		var at: BoneAttachment3D = sk.get_node_or_null("Grip")
		if at == null:
			at = BoneAttachment3D.new()
			at.name = "Grip"
			sk.add_child(at)
			at.bone_name = "handR"
		arm_view = w
		at.add_child(w)
		WIELD.show(sk, l.held)
		var up: Basis = sk.get_bone_global_pose(sk.find_bone("handR")).basis.orthonormalized().inverse()
		w.basis = up * WIELD.edge(WIELD.HOLD[WIELD.KIND[l.held]])
		w.position = Vector3(-.02, -.05, .02)


var fit_n := 0


func _restyle() -> void:
	G.save_look()
	fit_n += 1
	var n := fit_n
	await _done(_begin(LOOK.full(G.look)))
	if n != fit_n:      # you have picked something else since
		return
	G.player.restyle()
	hold_spin = maxf(hold_spin, 3.0)
	if panel and open == "style":
		_dress()
		if TABS[tab] == "Body":
			_turn(tab)
			return
		for t in tiles:
			_mark(t)
			if t.vp:
				_shoot(t)
		_below()
