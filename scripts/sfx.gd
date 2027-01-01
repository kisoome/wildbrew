extends Node
## Sounds (several takes of each), the beds of wind and birdsong underneath, and the music.
var lib := {}            # name -> [streams]
var pool := []
var pool2 := []
var i3 := 0
var i2 := 0
var music := {}
var cur := ""
var last := {}
var prev := {}
var beds := {}
var bed_goal := {}
var vol := {"Music": .8, "Sounds": 1.0, "Nature": 1.0}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in vol:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	if FileAccess.file_exists("user://sound.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://sound.json"))
		if d is Dictionary:
			for k in vol:
				vol[k] = float(d.get(k, vol[k]))
	for b in vol:
		set_vol(b, vol[b], false)
	var seen := {}
	for f in DirAccess.get_files_at("res://sfx"):
		var b := f.trim_suffix(".import").trim_suffix(".remap")
		if b.ends_with(".wav") and not seen.has(b):
			seen[b] = true
			var n := b.trim_suffix(".wav").split("@")[0]
			if not lib.has(n):
				lib[n] = []
			lib[n].append(load("res://sfx/" + b))
	for i in 32:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 13.0
		p.max_distance = 260.0
		p.attenuation_filter_cutoff_hz = 7000
		p.bus = "Sounds"
		add_child(p)
		pool.append(p)
	for i in 24:
		var p := AudioStreamPlayer.new()
		p.bus = "Sounds"
		add_child(p)
		pool2.append(p)
	for m in lib:
		if m.begins_with("music_") or m.begins_with("amb_"):
			var p := AudioStreamPlayer.new()
			p.stream = _loop(lib[m][0])
			p.volume_db = -60
			p.bus = "Music" if m.begins_with("music_") else "Nature"
			add_child(p)
			if m.begins_with("music_"):
				music[m] = p
			else:
				beds[m] = p
				bed_goal[m] = 0.0


## these go round and round: they have no beginning and no end of their own. Played just once they are given one
const ROUND := ["sand", "birds", "charge", "swirl", "beam", "aura", "disc", "screech", "fire_loop", "falls"]
var once := []           # [player, how loud, what, how long]


func _swell(p: Node, n: String, v: float) -> void:
	for i in range(once.size() - 1, -1, -1):
		if once[i][0] == p:
			once.remove_at(i)
	if n in ROUND:
		once.append([p, v, p.stream, p.stream.get_length()])
		p.volume_db = -50.0


func _onces() -> void:
	for i in range(once.size() - 1, -1, -1):
		var o: Array = once[i]
		if not o[0].playing or o[0].stream != o[2]:
			once.remove_at(i)
			continue
		var at_: float = o[0].get_playback_position()
		var u := smoothstep(0.0, .22, at_) * smoothstep(0.0, minf(.9, o[3] * .45), o[3] - at_ - .03)
		o[0].volume_db = o[1] + linear_to_db(maxf(u, .003))


func _loop(st: AudioStreamWAV) -> AudioStreamWAV:
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_end = int(st.get_length() * st.mix_rate)
	return st


## 1: as if under water, 0: as always
var dull: AudioEffectLowPassFilter
func muffle(k: float) -> void:
	if dull == null:
		dull = AudioEffectLowPassFilter.new()
		for b in ["Sounds", "Nature", "Music"]:
			AudioServer.add_bus_effect(AudioServer.get_bus_index(b), dull)
	dull.cutoff_hz = lerpf(20000.0, 420.0, pow(smoothstep(0.0, .75, k), .35))
	for b in ["Sounds", "Nature", "Music"]:
		var i := AudioServer.get_bus_index(b)
		AudioServer.set_bus_effect_enabled(i, AudioServer.get_bus_effect_count(i) - 1, k > .001)


func set_vol(b: String, v: float, keep := true) -> void:
	vol[b] = v
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), linear_to_db(maxf(v, .001)))
	if keep and not G.test and not G.shot:
		var f := FileAccess.open("user://sound.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(vol))


## never the same take twice in a row
func _take(n: String) -> AudioStream:
	var l: Array = lib[n]
	if l.size() == 1:
		return l[0]
	var i := randi() % l.size()
	if i == prev.get(n, -1):
		i = (i + 1) % l.size()
	prev[n] = i
	return l[i]


func at(n: String, pos: Vector3, v := 0.0, pitch := 1.0) -> void:
	if heard != null:
		heard.append(n)
	if not lib.has(n) or Time.get_ticks_msec() - last.get(n, -99) < 45:
		return
	last[n] = Time.get_ticks_msec()
	for k in pool.size():
		i3 = (i3 + 1) % pool.size()
		if not pool[i3].playing:
			break
	var p: AudioStreamPlayer3D = pool[i3]
	p.stream = _take(n)
	p.global_position = pos
	p.volume_db = minf(v, 5.0)
	_swell(p, n, p.volume_db)
	p.pitch_scale = maxf(.2, pitch * randf_range(.94, 1.06))
	p.play()


## a note: as high as it was asked for, and as often as anybody likes
func note(n: String, pos: Vector3, v := 0.0, pitch := 1.0) -> void:
	last.erase(n)
	at(n, pos, v, pitch)
	if lib.has(n):
		pool[i3].pitch_scale = pitch


var round_ := {}         # name -> its looping copy


## a looping copy, for things that burn or hum. Really a copy: the same sound is also played once by others, and that one has to end
func stream(n: String):
	if not lib.has(n):
		return null
	if not round_.has(n):
		round_[n] = _loop(lib[n][0].duplicate())
	return round_[n]


func ui(n: String, v := 0.0, pitch := 1.0) -> void:
	if heard != null:
		heard.append(n)
	if not lib.has(n) or Time.get_ticks_msec() - last.get("ui" + n, -99) < 30:
		return
	last["ui" + n] = Time.get_ticks_msec()
	for k in pool2.size():       # one that has finished, so that nothing long is cut off by something short
		i2 = (i2 + 1) % pool2.size()
		if not pool2[i2].playing:
			break
	var p: AudioStreamPlayer = pool2[i2]
	p.stream = _take(n)
	p.volume_db = minf(v, 4.0)
	_swell(p, n, p.volume_db)
	p.pitch_scale = maxf(.2, pitch * randf_range(.98, 1.02))
	p.play()


var heard = null         # only for checks: every sound that was asked for
var hums := {}           # sounds that last as long as somebody keeps asking for them: key -> [player, when, how loud]


## call it every frame. It swells when it starts, and dies away by itself soon after the last call
func hum(key: String, n: String, v := 0.0, pitch := 1.0, pos = null) -> void:
	if heard != null:
		heard.append(n)
	if not lib.has(n) or not G.main.playing and not G.test and not G.shot:      # (nothing hums on the title)
		return
	if not hums.has(key):
		var p: Node = AudioStreamPlayer.new() if pos == null else AudioStreamPlayer3D.new()
		p.stream = stream(n)
		p.bus = "Sounds"
		p.volume_db = -34
		if pos != null:
			p.unit_size = 13.0
			p.max_distance = 260.0
		add_child(p)
		if pos != null:
			p.global_position = pos
		p.play(randf() * 1.2)
		hums[key] = [p, 0, v]
	var h: Array = hums[key]
	h[1] = Time.get_ticks_msec()
	h[2] = minf(v, 4.0)
	h[0].pitch_scale = maxf(.2, pitch)
	if pos != null:
		h[0].global_position = pos


## everything long stops now: you died, or went back to the title
func hush(all := false) -> void:
	for p in pool2 + (pool if all else []):
		if p.playing and p.stream and (all or p.stream.get_length() - p.get_playback_position() > .8):
			var was: AudioStream = p.stream
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -60.0, .25)
			tw.tween_callback(func():
				if p.stream == was:
					p.stop())
	for k in hums:
		hums[k][1] = 0


func _hums(dt: float) -> void:
	for key in hums.keys():
		var h: Array = hums[key]
		var on: bool = Time.get_ticks_msec() - h[1] < 140
		h[0].volume_db = move_toward(h[0].volume_db, h[2] if on else -60.0, minf(dt, .05) * ((110.0 if h[0].volume_db < -14.0 else 60.0) if on else 42.0))
		if h[0].volume_db < -52 and not on:
			h[0].queue_free()
			hums.erase(key)


func play_music(n: String) -> void:
	if n == cur or not music.has(n):
		return
	cur = n
	for m in music:
		var p: AudioStreamPlayer = music[m]
		if m == n:
			if not p.playing:
				p.play()
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -9.0 if m != "music_fight" else -8.0, 3.0)
		elif p.playing:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -50.0, 3.5)
			tw.tween_callback(func():
				if cur != m:
					p.stop())


## what the place itself sounds like: {bed: 0..1}
func nature(goal: Dictionary) -> void:
	for b in bed_goal:
		bed_goal[b] = goal.get(b, 0.0)


func _process(dt: float) -> void:
	_hums(dt)
	_onces()
	for b in beds:
		var p: AudioStreamPlayer = beds[b]
		var g: float = bed_goal[b]
		var v := move_toward(db_to_linear(p.volume_db), g * .8, dt * .3)
		if v > .002 and not p.playing:
			p.play(randf() * 20.0)
		elif v <= .002 and p.playing:
			p.stop()
		p.volume_db = linear_to_db(maxf(v, .001))