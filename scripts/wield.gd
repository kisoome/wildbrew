extends RefCounted
## How each thing is carried: up while there is trouble about, put away when there isn't, and what people do with their hands meanwhile.
## All of it in the body's own space, x left, y up, z forward; hands from the middle of the chest (as in kata.gd).
const KATA := preload("res://scripts/kata.gd")
const KIND := {0: "staff", 3: "staff", 5: "scythe", 6: "spear", 4: "wand", 9: "wand", 10: "wand", 11: "wand", 1: "sword", 2: "katana", 7: "slab", 8: "fists"}
const WAIT := {"fists": 4.0}      # how long they stay wary; everything else is out for a little longer
## y: where the business end points. x: which way the back of the edge looks (left out: upwards)
const HOLD := {
	"staff": {"R": Vector3(-.21, .00, .16), "Re": Vector3(-1, -.6, -.6), "y": Vector3(0, 1, .18)},
	"staff_low": {"R": Vector3(-.24, -.10, .07), "Re": Vector3(-1, .1, -.8), "y": Vector3(.10, -.30, .95)},
	"spear": {"R": Vector3(-.20, -.05, .00), "Re": Vector3(-1, .2, -.8), "L": Vector3(-.09, .055, .25), "Le": Vector3(1, -.7, 0), "y": Vector3(.30, .34, .89)},
	"spear_run": {"R": Vector3(-.23, -.06, .04), "Re": Vector3(-1, .1, -.9), "y": Vector3(.05, .16, .98)},
	"spear_low": {"R": Vector3(-.24, -.10, .06), "Re": Vector3(-1, .1, -.8), "y": Vector3(-.02, .55, -.83)},
	"scythe": {"R": Vector3(-.17, -.06, .15), "Re": Vector3(-1, -.2, -.6), "L": Vector3(.10, .10, .22), "Le": Vector3(1, -.6, 0), "y": Vector3(.80, .52, .22), "x": Vector3(-.3, .3, -1)},
	"scythe_run": {"R": Vector3(-.21, .00, .15), "Re": Vector3(-1, -.7, -.3), "y": Vector3(-.12, .70, -.70), "x": Vector3(0, .7, .7)},
	"scythe_low": {"R": Vector3(-.21, .00, .15), "Re": Vector3(-1, -.7, -.3), "y": Vector3(-.12, .70, -.70), "x": Vector3(0, .7, .7)},
	"wand": {"R": Vector3(-.15, .02, .22), "Re": Vector3(-1, -.7, -.2), "y": Vector3(.12, .50, .86)},
	"sword": {"R": Vector3(-.19, -.05, .18), "Re": Vector3(-1, -.3, -.6), "y": Vector3(.16, .60, .78)},
	"sword_run": {"R": Vector3(-.27, -.05, -.05), "Re": Vector3(-1, .2, -.5), "y": Vector3(-.30, -.16, -.94), "x": Vector3(0, -1, 0)},
	"katana": {"R": Vector3(-.015, .025, .205), "Re": Vector3(-1, -.6, -.1), "L": Vector3(.0, -.045, .125), "Le": Vector3(1, -.5, -.3), "y": Vector3(.03, .62, .78)},
	"katana_run": {"R": Vector3(-.26, -.04, -.08), "Re": Vector3(-1, .2, -.5), "y": Vector3(-.26, -.10, -.96), "x": Vector3(0, -1, 0)},
	"slab": {"R": Vector3(.0, -.02, .225), "Re": Vector3(-1, -.1, 0), "L": Vector3(.067, -.053, .141), "Le": Vector3(1, -.45, -.2), "y": Vector3(-.597, .29, .748), "x": Vector3(0, 1, 0),
		"stand": {"hips": Vector3(.04, .42, 0), "chest": Vector3(.10, .22, 0), "head": Vector3(-.06, -.62, 0), "legs": [Vector3(-.16, .10, .36), Vector3(.24, 0, 0), Vector3(.06, -.10, -.40), Vector3(.16, 0, 0)], "low": .035}},
	"slab_run": {"R": Vector3(-.210, .050, .180), "Re": Vector3(.29, -.93, .21), "y": Vector3(-.01, .29, -.96), "x": Vector3(0, -1, 0)},
	"fists": {"R": Vector3(-.085, .13, .185), "Re": Vector3(-.8, -1, -.1), "L": Vector3(.06, .14, .235), "Le": Vector3(.8, -1, -.1), "y": Vector3(0, 1, 0)},
}
## where it goes when nobody needs it: which bone, where the grip sits (standing at rest, from the ground), and which way it hangs
const STOW := {
	"sword": {"bone": "cape1", "at": Vector3(-.225, .855, -.138), "y": Vector3(.60, -.80, 0), "x": Vector3(.80, .60, 0), "over": Vector3(-.17, .33, -.05), "out": Vector3(-1, .5, 0)},
	"slab": {"bone": "cape1", "at": Vector3(-.245, .860, -.150), "y": Vector3(.653, -.758, 0), "x": Vector3(.758, .653, 0), "over": Vector3(-.17, .33, -.05), "out": Vector3(-1, .5, 0)},
	"katana": {"bone": "hips", "at": Vector3(.150, .520, .105), "y": Vector3(.24, -.34, -.91), "x": Vector3(0, -1, .36), "over": Vector3(.08, -.03, .17), "out": Vector3(-1, -.2, .5)},
	"wand": {"bone": "hips", "at": Vector3(.118, .500, .062), "y": Vector3(.30, -.93, -.20), "x": Vector3(1, .3, 0), "over": Vector3(.07, -.04, .16), "out": Vector3(-1, -.2, .5)},
}
const IDLE := {"windmill": 2.7, "stretch": 3.0, "flex": 2.6, "hips": 3.6, "folded": 4.6, "shadow": 2.7, "knuckles": 2.2, "behind": 4.0, "scratch": 2.4, "look": 3.2, "yawn": 3.0, "hop": 2.4, "neck": 2.8, "toes": 2.8,
	"twirl": 2.2, "tap": 2.2, "lean": 4.2}
const HANDS := ["windmill", "stretch", "flex", "hips", "folded", "shadow", "knuckles", "behind", "scratch", "look", "yawn", "hop", "neck", "toes"]
const PUT := ["stretch", "hips", "folded", "behind", "scratch", "look", "yawn", "neck", "toes", "windmill"]
const POLE := ["twirl", "tap", "lean", "look", "yawn", "scratch2"]


static func turned(y: Vector3, x: Vector3) -> Basis:
	y = y.normalized()
	x = x.slide(y)
	if x.length() < .05:
		x = Vector3(0, 0, -1).slide(y)
	x = x.normalized()
	return Basis(x, y, x.cross(y))


static func edge(h: Dictionary) -> Basis:
	return turned(h.y, h.get("x", Vector3(0, 1, 0)))


## one of the things people do with nothing to do. c: seconds into it
static func idle(k: String, c: float) -> Dictionary:
	var L: float = IDLE.get(k, 2.4)
	var u := c / L
	match k:
		"windmill":      # round and round from the shoulder, winding up for nobody in particular
			var a := c * (9.0 + 7.0 * smoothstep(.2, .7, u))
			return {"R": Vector3(-.285, .12 + cos(a) * .20, sin(a) * .21), "Re": Vector3(-1, .1, -.3), "L": Vector3(-.09, .15, .10), "Le": Vector3(1, -.4, .3), "chest": Vector3(.05 + sin(a) * .05, -.22 + cos(a) * .06, 0), "hips": Vector3(0, -.2, 0), "head": Vector3(-.03, .40, 0), "legs": KATA.WIDE, "low": .02}
		"stretch":
			# long arms, up and well apart: these heads are far wider than their shoulders
			var s := sin(c * 2.6) * .16
			var up := smoothstep(.0, .45, u) * .06 + .008 * sin(c * 30.0) * smoothstep(.35, .5, u) * (1.0 - smoothstep(.6, .75, u))
			return {"R": Vector3(-.315, .25 + up, -.03), "Re": Vector3(-.4, -1, -.3), "L": Vector3(.315, .25 + up, -.03), "Le": Vector3(.4, -1, -.3), "chest": Vector3(-.20 - up, 0, -s), "hips": Vector3(-.05, 0, -s * .5), "head": Vector3(-.16 - up, 0, s * .4), "legs": KATA.WIDE}
		"flex":
			var z := .02 * sin(c * 40.0) * smoothstep(.3, .6, u)
			var two := smoothstep(.48, .56, u)
			return {"R": Vector3(-.25, .31, .04).lerp(Vector3(-.10, .00, .20), two), "Re": Vector3(-1, -.2, 0).lerp(Vector3(-1, .3, -.3), two), "L": Vector3(.25, .31, .04).lerp(Vector3(.10, .00, .20), two), "Le": Vector3(1, -.2, 0).lerp(Vector3(1, .3, -.3), two), "chest": Vector3(lerpf(-.14, .16, two) + z, z, 0), "head": Vector3(-.06, lerpf(-.55, 0, two), 0), "legs": KATA.WIDE, "low": .02 + .02 * two}
		"hips":
			return {"R": Vector3(-.135, -.09, .045), "Re": Vector3(-1, .1, -.5), "L": Vector3(.135, -.09, .045), "Le": Vector3(1, .1, -.5), "chest": Vector3(-.13, 0, 0), "head": Vector3(-.10 + .05 * sin(c * 2.0), .35 * sin(c * 1.7), 0), "legs": KATA.WIDE}
		"folded":
			var q: Dictionary = KATA.K.folded.duplicate()
			q["head"] = Vector3(-.02, .30 * sin(c * 1.1), .05)
			q["tap"] = maxf(0.0, sin(c * 11.0)) * .30
			return q
		"shadow":      # a word with the air
			var n := int(c / .27)
			var f := sin(clampf(fmod(c, .27) / .22, 0, 1) * PI)
			var r := f if n % 3 != 1 else 0.0
			var l := f if n % 3 == 1 else 0.0
			return {"R": Vector3(-.085, .13, .185).lerp(Vector3(-.03, .14, .33), r), "Re": Vector3(-.8, -1, -.1), "L": Vector3(.06, .14, .22).lerp(Vector3(.03, .15, .33), l), "Le": Vector3(.8, -1, -.1), "chest": Vector3(.12, .45 * r - .40 * l, 0), "hips": Vector3(.05, .2 * r - .2 * l, 0), "head": Vector3(-.05, -.4 * r + .3 * l, 0), "legs": KATA.WIDE, "low": .03 + .02 * sin(c * 14.0)}
		"knuckles":
			var tw := sin(c * 5.0) * .35
			return {"R": Vector3(-.035, .06, .20), "Re": Vector3(-1, .1, 0), "L": Vector3(.035, .06, .20), "Le": Vector3(1, .1, 0), "rR": Vector3(tw, 0, .3), "rL": Vector3(-tw, 0, -.3), "chest": Vector3(.08, tw * .12, 0), "head": Vector3(.10, 0, tw * .5), "legs": KATA.WIDE}
		"behind":
			return {"R": Vector3(-.10, -.01, -.17), "Re": Vector3(-1, .3, -.2), "L": Vector3(.10, -.01, -.17), "Le": Vector3(1, .3, -.2), "face": "RL", "chest": Vector3(-.12, 0, .05 * sin(c * 1.4)), "head": Vector3(-.12 + .04 * sin(c * 2.8), .25 * sin(c * .9), .06), "legs": KATA.WIDE}
		"scratch", "scratch2":
			var j := sin(c * 22.0) * .016
			var h := {"chest": Vector3(.03, .08, 0), "head": Vector3(.10, .20, -.16), "face": "L", "L": Vector3(.14, .02 + j, -.12), "Le": Vector3(1, .2, -.2), "legs": []}
			if k == "scratch":
				h["R"] = Vector3(-.135, -.09, .045)
				h["Re"] = Vector3(-1, .1, -.5)
			return h
		"look":      # a hand over the eyes
			return {"L": Vector3(.095, .060, .195), "Le": Vector3(1, -.1, .3), "face": "L", "chest": Vector3(.05, sin(c * 2.0) * .28, 0), "head": Vector3(-.05, sin(c * 2.0) * .45, 0), "legs": []}
		"yawn":
			var o := sin(clampf(u * 1.15, 0, 1) * PI)
			return {"L": Vector3(.02, -.075, .185), "Le": Vector3(1, -.5, .2), "face": "L", "chest": Vector3(-.20 * o, 0, 0), "head": Vector3(-.34 * o, .08, 0), "legs": []}
		"hop":
			var a := absf(sin(c * 9.0))
			return {"R": Vector3(-.20, -.02 + .03 * sin(c * 18.0), .12), "Re": Vector3(-1, -.2, -.6), "L": Vector3(.20, -.02 - .03 * sin(c * 18.0), .12), "Le": Vector3(1, -.2, -.6), "chest": Vector3(.05, sin(c * 9.0) * .12, 0), "head": Vector3(0, 0, sin(c * 9.0) * .08), "legs": KATA.WIDE, "low": .02 - .075 * a}
		"neck":
			return {"R": Vector3(-.135, -.09, .045), "Re": Vector3(-1, .1, -.5), "L": Vector3(.135, -.09, .045), "Le": Vector3(1, .1, -.5), "chest": Vector3(-.04, 0, 0), "head": Vector3(cos(c * 3.4) * .26, 0, sin(c * 3.4) * .30), "legs": []}
		"toes":
			var d := .5 - .5 * cos(c * 4.4)
			return {"R": Vector3(-.06, lerpf(.30, -.36, d), .20), "Re": Vector3(-1, 0, 0), "L": Vector3(.06, lerpf(.30, -.36, d), .20), "Le": Vector3(1, 0, 0), "chest": Vector3(lerpf(-.15, .55, d), 0, 0), "hips": Vector3(lerpf(-.05, .75, d), 0, 0), "head": Vector3(-.2 * d, 0, 0), "legs": [Vector3(-.72 * d, 0, .06), Vector3(.05, 0, 0), Vector3(-.72 * d, 0, -.06), Vector3(.05, 0, 0)]}
		"twirl":      # once round the fingers, and again
			var a := smoothstep(.12, .88, u) * TAU * 2.0
			return {"R": Vector3(-.20, .06, .22), "Re": Vector3(-1, -.6, -.3), "y": Vector3(sin(a), cos(a), .05), "chest": Vector3(-.04, .10, 0), "head": Vector3(.05, -.25, 0), "legs": []}
		"tap":
			var q := absf(sin(c * 6.0)) * .05
			return {"R": Vector3(-.21, .00 + q, .17), "Re": Vector3(-1, -.6, -.6), "y": Vector3(0, 1, .08), "head": Vector3(.05, sin(c * 2.0) * .3, 0), "legs": []}
		"lean":      # chin on both hands
			return {"R": Vector3(-.03, .09, .23), "Re": Vector3(-1, -.3, 0), "L": Vector3(.02, .13, .235), "Le": Vector3(1, -.3, 0), "y": Vector3(0, 1, .02), "chest": Vector3(.20, 0, .05), "hips": Vector3(.08, 0, 0), "head": Vector3(.05, .15 * sin(c * 1.3), .10), "legs": KATA.WIDE}
	return {}


## arms of a doll that only has to stand there (the wardrobe)
static func show(sk: Skeleton3D, held: int) -> void:
	var wide: bool = sk.get_meta("wide", false)
	sk.set_meta("wide", false)
	if not HOLD[KIND[held]].has("R") and wide:
		sk.set_meta("wide", true)
	var h: Dictionary = HOLD[KIND[held]]
	var o := {"rot": {}, "pos": {}}
	for s in ["R", "L"]:
		if h.has(s):
			KATA._arm(o, s, h[s], h[s + "e"])
	for n in o.rot:
		sk.set_bone_pose_rotation(sk.find_bone(n), o.rot[n])
	for n in o.pos:
		sk.set_bone_pose_position(sk.find_bone(n), o.pos[n])
	if wide and not sk.get_meta("wide", false):
		load("res://scripts/look.gd").spread(sk, true)
