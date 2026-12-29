extends RefCounted
## Film strips: every spell cast the way a player casts it, seen the way a player sees it. One row each.
const W := 448
const H := 252
## id -> [how far off the crowd stands, seconds held, moments to look at]
const HOW := {
	"plainmagic": [16, 0, [.12, .20, .28, .40, .62]], "hexwall": [10, 0, [.12, .35, .8, 1.6, 2.4]], "judge": [18, 0, [.05, .15, .30, .55, .9]], "hellblaze": [18, 0, [.1, .3, .6, 1.0, 1.7]],
	"lightrain": [20, 0, [.3, .7, 1.2, 1.8, 2.6]], "flowers": [10, 0, [.2, .5, .9, 1.6, 3.0]], "oneline": [16, 0, [.10, .17, .22, .32, .9]], "spears": [20, 0, [.3, .75, .95, 1.25, 1.6]],
	"bindsight": [14, 0, [.2, .5, 1.0, 2.0, 2.9]], "scales": [12, 0, [.3, .8, 1.3, 1.45, 2.2]], "hailstone": [16, 0, [.2, .4, .6, .9, 1.4]],
	"golden": [12, 0, [.3, .8, 1.05, 1.6, 3.0]], "kicharge": [12, 0, [.2, .6, 1.0, 1.4, 1.9]], "vanish": [12, 0, [.03, .08, .14, .3, .6]], "finalflash": [40, 2.1, [1.8, 2.0, 2.45, 3.2, 4.6]],
	"bigbang": [30, 0, [.3, .5, .8, 1.05, 1.4]], "drill": [30, 1.9, [1.7, 1.96, 2.04, 2.14, 2.4]], "saw": [18, 0, [.3, .5, .7, 1.0, 1.5]], "everyone": [60, 3.1, [1.2, 2.8, 4.0, 5.2, 6.0]], "dazzler": [12, 0, [.15, .26, .32, .45, .8]],
	"spiral": [12, 0, [.3, .5, .75, 1.0, 1.35]], "windstar": [36, 1.7, [.8, 1.6, 2.2, 2.8, 3.6]], "greatball": [24, 1.6, [.2, .8, 1.5, 2.1, 2.8]], "blackfire": [14, 0, [.1, .3, .6, 1.5, 3.0]],
	"giantself": [9, 0, [.4, 1.0, 1.4, 1.9, 3.0]], "repulse": [12, 0, [.2, .38, .45, .6, 1.2]], "moonmake": [40, 0, [.6, 1.6, 3.0, 4.6, 6.2]], "sandgrip": [14, 0, [.2, .5, .9, 1.05, 1.5]], "gates": [12, 0, [.2, .5, .8, 1.5, 2.5]],
	"lapse": [18, 0, [.2, .6, 1.2, 2.2, 3.1]], "reversal": [18, 0, [.3, .5, .58, .68, .85]], "domain": [12, 0, [.2, .5, 1.2, 3.0, 6.1]], "blackflash": [9, 0, [.1, .25, .35, .5, .9]], "hounds": [14, 0, [.2, .5, .9, 1.6, 3.0]],
	"wheel": [9, 0, [.2, .6, 1.2, 2.0, 3.0]], "bloodline": [24, 1.1, [.6, 1.0, 1.65, 1.9, 2.6]], "clap": [12, 0, [.03, .08, .16, .3, .6]],
	"elephant": [14, 0, [.25, .42, .75, 1.08, 1.4]], "skyfist": [36, 0, [.3, .85, 1.3, 1.72, 2.55]], "gatling": [10, 0, [.3, .9, 1.6, 2.80, 3.02]], "oni": [12, 0, [.15, .3, .5, .72, 1.3]], "firefist": [26, 0, [.25, .45, .7, 1.1, 1.9]],
	"quake": [18, 0, [.2, .28, .4, .6, 1.2]], "room": [11, 0, [.3, .8, 1.5, 2.05, 2.5]], "conqueror": [14, 0, [.05, .2, .4, .7, 1.4]], "crescent": [18, 0, [.2, .3, .42, .6, 1.0]], "promise": [60, 2.3, [1.0, 2.2, 2.75, 3.2, 4.6]],
	"treasury": [20, 0, [.4, .9, 1.6, 2.6, 3.8]], "gear": [26, 0, [.06, .2, .4, .7, 1.0]], "oneaday": [44, 3.1, [1.2, 2.9, 3.75, 4.2, 6.0]], "riverwyrm": [18, 0, [.25, .6, 1.0, 1.8, 2.8]], "cometstream": [44, 1.7, [.8, 1.6, 2.4, 3.4, 5.0]],
	"ridedragon": [30, 0, [.3, 1.1, 1.8, 2.8, 4.0]], "ridewolf": [20, 0, [.2, .7, 1.4, 2.0, 3.0]], "ridetoad": [20, 0, [.2, .7, 1.4, 2.0, 3.0]], "ridecloud": [20, 0, [.2, .7, 1.4, 2.0, 3.0]],
	"dragon": [40, 0, [.8, 1.6, 2.4, 3.2, 4.4]], "zeus": [44, 2.4, [1.0, 2.2, 2.9, 3.2, 4.4]], "kame": [40, 2.4, [1.0, 2.2, 2.8, 3.4, 4.4]]}


func reel(C, M, l: Array) -> void:
	var P = G.player
	G.rules.mana = true
	G.rules.cool = true
	G.ui.hud.visible = false
	var look_ := 0
	for i in l.size():
		var big: bool = String(l[i]).ends_with("!")
		var beside := "^" in String(l[i])
		var front := "+" in String(l[i])
		var dbg := "x" if "~" in String(l[i]) else ""
		var w: PackedStringArray = String(l[i]).trim_suffix("!").replace("~", "").replace("^", "").replace("+", "").split("@")   # "windstar@8": with that in the hand
		var id := w[0]
		look_ = int(w[1]) if w.size() > 1 else 0
		var k: Array = HOW.get(id, [14, 0, [.2, .5, .9, 1.4, 2.2]])
		var fw := 746 if big else W
		var fh := 420 if big else H
		if dbg != "":
			k = [k[0], k[1], [2.6, 2.75, 2.9, 3.05, 3.2]]
		var sh := Image.create(fw * 3 if big else W * 5, fh * 2 if big else H, false, Image.FORMAT_RGB8)
		C.wipe(M)
		M.reset_world()
		P.states.clear(); P.cds.clear(); P.st.clear()
		P.steed.off()
		P.vel = Vector3.ZERO
		G.look = {"v": 2, "held": look_, "hat": 5, "cape": 1, "hair": 29, "top": 8, "pants": 7, "topc": "f4f4f8", "pantsc": "3a4a80", "neck": 1}
		P.restyle()
		G.day_t = .36
		await C.view(M, Vector3(318, 0, -172), -.85, -atan(1.9 / (float(k[0]) + 5.0)))
		var f: Vector3 = P.facing()
		if float(k[0]) > 20:      # further in, so the ruins are not in the way of the bigger ones
			P.global_position = G.terrain.at(P.global_position + f * 11.0) + Vector3(0, .1, 0)
		var at_: Vector3 = G.terrain.at(P.global_position + f * float(k[0]))
		C.herd(M, at_, "gloop", 3)
		C.herd(M, at_, "skeleton", 3)
		var s: Dictionary = D.leg_spell(id)
		G.bar[P.sel] = s
		await G.wait(.25)
		P.try_cast(true)
		var t := 0.0
		var again := false
		var low := 999.0
		for j in 5:
			while t < float(k[2][j]):
				if t < float(k[1]):
					P.try_cast(false)
				elif k[1] > 0 and G.main.legends.hold.has("id"):
					G.main.legends._release()
				if id in ["room"] and t > 1.35 and not again:
					again = true
					P.cds.clear()
					P.try_cast(true)
				if id.begins_with("ride") and t > 1.3:
					M.auto_in = Vector2(0, -1)
				if id == "ridedragon" and t > 1.3 and t < 1.6:
					P.vel.y = 13; P.air = true
				if id == "wheel" and int(t * 2) != int((t - .02) * 2):
					P.ghost_t = 0; G.rules.hurt = true
					P.damage(6, "fire")
				if id == "hexwall" and t > .5 and int(t * 3) != int((t - .02) * 3):
					P.ghost_t = 0; G.rules.hurt = true
					P.damage(10, "fire", -f * 5)
				await M.get_tree().process_frame
				t += M.get_process_delta_time()
				low = minf(low, Engine.get_frames_per_second()) if t > .3 else low
			if front:
				M.photo = true
				var sd := f.cross(Vector3.UP).normalized()
				P.cam.global_position = P.mid() + f * 3.4 + sd * 1.5 + Vector3(0, .5, 0)
				P.cam.look_at(P.mid() + Vector3(0, .25, 0))
				await M.get_tree().process_frame
			if beside:   # from the side, like somebody watching
				M.photo = true
				var sd := f.cross(Vector3.UP).normalized()
				P.cam.global_position = P.mid() + sd * maxf(9.0, float(k[0]) * .95) + f * maxf(3.0, float(k[0]) * .4) + Vector3(0, 1.6, 0)
				P.cam.look_at(P.mid() + f * maxf(5.0, float(k[0]) * .4) + Vector3(0, .4 if float(k[0]) < 21 else 9.0, 0))
				await M.get_tree().process_frame
			var off := []
			if dbg != "" and j > 0:   # which part of it looks like that: one kind hidden in each picture
				for q in M.get_tree().root.find_children("*", "MeshInstance3D", true, false):
					var mt = q.material_override
					if q.visible and mt is ShaderMaterial and mt.shader and mt.shader.resource_path.get_file().begins_with(["glow", "beam", "hoop", "puff"][j - 1] + ".") :
						q.visible = false
						off.append(q)
				await M.get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im: Image = M.get_viewport().get_texture().get_image()
			for q in off:
				if is_instance_valid(q):
					q.visible = true
			im.convert(Image.FORMAT_RGB8)
			M.photo = false
			im.resize(fw, fh, Image.INTERPOLATE_BILINEAR)
			sh.blit_rect(im, Rect2i(0, 0, fw, fh), Vector2i(fw * (j % 3), fh * (j / 3)) if big else Vector2i(W * j, 0))
		M.auto_in = Vector2.ZERO
		sh.save_png("user://reel_%s.png" % String(l[i]).replace("@", "_").replace("!", "").replace("~", "").replace("^", "_side").replace("+", "_front"))
		print("reel %s left %d hp %.0f" % [l[i], G.creatures.filter(func(c): return c.kind != "player" and not c.dead and c.team == 0 and c.global_position.distance_to(at_) < 40).size(), P.hp])
