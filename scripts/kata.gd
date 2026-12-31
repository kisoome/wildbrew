extends RefCounted
## The famous ones. Where each hand goes, and what the rest of the body does about it.
## Hands are given in the body's own space: x left, y up, z forward, from the middle of the chest; "face" counts from the head instead.
## R, L: right and left hand. Re, Le: which way that elbow points. rR, rL: the wrist. aim: the arms follow where you look.
## low: how deep in the knees. fly: the legs in the air. to: another one it turns into, over "by" (in casts), or as far as own.pose_u says
const UP := Vector3(0, 1, 0)
const DOWN := Vector3(0, -1, -.2)
const OUT := Vector3(1, -.3, -.2)
const WIDE := [Vector3(-.10, 0, .32), Vector3(.12, 0, 0), Vector3(-.10, 0, -.32), Vector3(.12, 0, 0)]      # legL, shinL, legR, shinR
const LUNGE := [Vector3(-.75, 0, .10), Vector3(.62, 0, 0), Vector3(.55, 0, -.10), Vector3(.35, 0, 0)]
const LUNGE_R := [Vector3(.55, 0, .10), Vector3(.35, 0, 0), Vector3(-.75, 0, -.10), Vector3(.62, 0, 0)]
const K := {
	# straight from the shoulder, one and then the other, elbows in, chin behind the fist
	"jabR": {"R": Vector3(-.03, .15, .31), "Re": OUT, "L": Vector3(.11, .10, .10), "Le": Vector3(.8, -1, -.2), "chest": Vector3(.18, .50, 0), "hips": Vector3(.12, .35, 0), "head": Vector3(-.18, -.80, 0), "legs": LUNGE, "fly": [Vector3(-.9, 0, .1), Vector3(1.3, 0, 0), Vector3(.5, 0, -.1), Vector3(.5, 0, 0)], "low": .04, "aim": 1, "bare": 1},
	"jabL": {"L": Vector3(.03, .15, .31), "Le": OUT, "R": Vector3(-.11, .10, .10), "Re": Vector3(-.8, -1, -.2), "chest": Vector3(.18, -.50, 0), "hips": Vector3(.12, -.35, 0), "head": Vector3(-.18, .80, 0), "legs": LUNGE_R, "fly": [Vector3(.5, 0, .1), Vector3(.5, 0, 0), Vector3(-.9, 0, -.1), Vector3(1.3, 0, 0)], "low": .04, "aim": 1, "bare": 1},
	# the leg goes round level with the ribs and the body leans away from it
	"kick": {"R": Vector3(-.28, .02, -.12), "Re": Vector3(-1, 0, -.6), "L": Vector3(.12, .16, .16), "Le": Vector3(1, -.8, 0), "chest": Vector3(-.30, .30, .34), "hips": Vector3(-.10, .85, .42), "head": Vector3(.10, -1.0, -.45), "legs": [Vector3(.20, 0, -.30), Vector3(.25, 0, 0), Vector3(-1.45, .2, -.55), Vector3(.10, 0, 0)], "fly": [Vector3(-.5, 0, -.2), Vector3(1.5, 0, 0), Vector3(-1.45, .2, -.55), Vector3(.10, 0, 0)], "low": .02, "kick": 1, "bare": 1},
	# one hand over the other fist, held out in front of the face
	"tigersign": {"R": Vector3(-.02, .13, .21), "Re": Vector3(-1, .1, 0), "L": Vector3(.02, .14, .235), "Le": Vector3(1, .1, 0), "rL": Vector3(-.4, 0, 0), "chest": Vector3(.10, 0, 0), "hips": Vector3(.06, 0, 0), "head": Vector3(.12, 0, 0), "legs": WIDE, "fly": [Vector3(-.5, 0, .25), Vector3(1.2, 0, 0), Vector3(.2, 0, -.2), Vector3(.8, 0, 0)], "low": .08, "bare": 1},
	# both hands turned back at the wrist, drawn to one side of the chest, glaring over the shoulder
	"galick": {"R": Vector3(.09, .16, .12), "Re": Vector3(-1, .1, .1), "L": Vector3(.17, .13, .05), "Le": Vector3(1, .1, -.8), "rR": Vector3(-.9, .3, 0), "rL": Vector3(-.9, -.3, 0), "chest": Vector3(.10, .62, 0), "hips": Vector3(.08, .35, 0), "head": Vector3(-.02, -.88, 0), "legs": WIDE, "fly": [Vector3(-.4, 0, .2), Vector3(.9, 0, 0), Vector3(.2, 0, -.2), Vector3(.6, 0, 0)], "low": .06, "bare": 1},
	# two fingers across two fingers, right in front of the nose
	"crossed": {"R": Vector3(-.03, .13, .205), "Re": Vector3(-1, -.1, 0), "L": Vector3(.035, .15, .225), "Le": Vector3(1, .05, 0), "rR": Vector3(-.4, 0, 0), "rL": Vector3(0, .2, 1.3), "chest": Vector3(.10, 0, 0), "hips": Vector3(.05, 0, 0), "head": Vector3(.08, 0, 0), "legs": WIDE, "fly": [Vector3(-.5, 0, .2), Vector3(1.1, 0, 0), Vector3(.2, 0, -.2), Vector3(.7, 0, 0)], "low": .05, "bare": 1},
	# the right arm held out to the side with the ball on it, eyes on it; whoever helps stands on that side
	"offer": {"R": Vector3(-.36, .07, .06), "Re": Vector3(-.4, -1, -.3), "rR": Vector3(-.2, 0, .6), "L": Vector3(.20, -.17, .03), "Le": Vector3(1, .1, -.6), "chest": Vector3(.10, -.16, -.05), "hips": Vector3(.06, .12, 0), "head": Vector3(.06, -.62, 0), "legs": WIDE, "low": .05, "bare": 1},
	# and running with it out there; theirs is the left arm
	"carryR": {"R": Vector3(-.36, .06, .02), "Re": Vector3(-.4, -1, -.5), "rR": Vector3(-.2, 0, .5), "L": Vector3(.20, .08, -.23), "Le": Vector3(1, .3, .2), "chest": Vector3(.40, -.10, 0), "hips": Vector3(.30, 0, 0), "head": Vector3(-.56, 0, 0), "legs": LUNGE, "fly": [Vector3(.35, 0, .05), Vector3(.5, 0, 0), Vector3(.15, 0, -.05), Vector3(.7, 0, 0)], "low": .03, "bare": 1},
	"carryL": {"L": Vector3(.36, .06, .02), "Le": Vector3(.4, -1, -.5), "rL": Vector3(-.2, 0, -.5), "R": Vector3(-.20, .08, -.23), "Re": Vector3(-1, .3, .2), "chest": Vector3(.40, .10, 0), "hips": Vector3(.30, 0, 0), "head": Vector3(-.56, 0, 0), "legs": LUNGE_R, "fly": [Vector3(.35, 0, .05), Vector3(.5, 0, 0), Vector3(.15, 0, -.05), Vector3(.7, 0, 0)], "low": .03, "bare": 1},
	# one ball between several hands: yours, the one on your left, and the one reaching over
	"share": {"R": Vector3(-.01, .10, .30), "Re": Vector3(-1, -.5, 0), "L": Vector3(.18, -.05, -.10), "Le": Vector3(1, .1, -.6), "rR": Vector3(-.9, 0, 0), "chest": Vector3(.34, .38, 0), "hips": Vector3(.26, .20, 0), "head": Vector3(-.48, -.50, 0), "legs": LUNGE, "fly": [Vector3(-1.0, 0, .06), Vector3(1.3, 0, 0), Vector3(.55, 0, -.06), Vector3(.8, 0, 0)], "low": .05, "bare": 1},
	"shareL": {"L": Vector3(.01, .10, .30), "Le": Vector3(1, -.5, 0), "R": Vector3(-.18, -.05, -.10), "Re": Vector3(-1, .1, -.6), "rL": Vector3(-.9, 0, 0), "chest": Vector3(.34, -.38, 0), "hips": Vector3(.26, -.20, 0), "head": Vector3(-.48, .50, 0), "legs": LUNGE_R, "fly": [Vector3(.55, 0, .06), Vector3(.8, 0, 0), Vector3(-1.0, 0, -.06), Vector3(1.3, 0, 0)], "low": .05, "bare": 1},
	"shareB": {"R": Vector3(-.06, .20, .29), "Re": Vector3(-1, -.2, 0), "L": Vector3(.06, .20, .29), "Le": Vector3(1, -.2, 0), "rR": Vector3(-.9, 0, 0), "rL": Vector3(-.9, 0, 0), "chest": Vector3(.40, 0, 0), "hips": Vector3(.28, 0, 0), "head": Vector3(-.55, 0, 0), "legs": LUNGE, "fly": [Vector3(-1.0, 0, .06), Vector3(1.3, 0, 0), Vector3(.55, 0, -.06), Vector3(.8, 0, 0)], "low": .03, "bare": 1},
	# a balloon for a fist, up behind the shoulder; the other hand reaches out in front, one knee up, one leg trailing
	"gearwind": {"R": Vector3(-.26, .34, -.12), "Re": Vector3(-1, .2, -.6), "L": Vector3(.20, .22, .24), "Le": Vector3(1, -.6, 0), "rL": Vector3(-.7, 0, 0), "chest": Vector3(-0.26, -0.5, 0.12), "hips": Vector3(-0.18, -0.85, 0.12), "head": Vector3(0.2, 1.1, -0.12), "legs": LUNGE, "fly": [Vector3(.55, 0, .50), Vector3(.45, 0, 0), Vector3(-1.15, 0, -.80), Vector3(1.75, 0, 0)], "low": .04},
	# and all of it goes into the punch: shoulder through, the other fist cocked back, knees swapped
	"gearhit": {"R": Vector3(-.05, .13, .30), "Re": OUT, "L": Vector3(.24, .20, -.16), "Le": Vector3(.8, .1, -1), "chest": Vector3(0.34, 0.55, -0.08), "hips": Vector3(0.34, 0.75, -0.06), "head": Vector3(-0.45, -1.05, 0.06), "legs": LUNGE, "fly": [Vector3(-1.20, 0, .55), Vector3(1.60, 0, 0), Vector3(.60, 0, -.45), Vector3(.95, 0, 0)], "low": .05},
	"lunge": {"R": Vector3(-.05, .13, .30), "Re": OUT, "L": Vector3(0.2, 0.04, -0.18), "Le": Vector3(.6, 0, -1), "chest": Vector3(0.2, 0.45, 0), "hips": Vector3(0.14, 0.85, 0), "head": Vector3(-0.25, -1.05, 0), "legs": LUNGE, "low": .04, "aim": 1},
	"crucified": {"R": Vector3(-.34, .20, -.04), "Re": Vector3(-1, -.3, -.2), "L": Vector3(.34, .20, -.04), "Le": Vector3(1, -.3, -.2), "chest": Vector3(.06, 0, 0), "head": Vector3(.42, .12, .10), "legs": [Vector3(.02, 0, 0), Vector3(.10, 0, 0), Vector3(-.04, 0, 0), Vector3(.18, 0, 0)], "bare": 1},
	"thrust": {"R": Vector3(-.05, .13, .30), "Re": OUT, "L": Vector3(0.2, 0.04, -0.18), "Le": Vector3(.6, 0, -1), "chest": Vector3(0.2, 0.45, 0), "hips": Vector3(0.14, 0.85, 0), "head": Vector3(-0.25, -1.05, 0), "legs": LUNGE, "low": .04, "aim": 1, "bare": 1},
	"wide": {"R": Vector3(-.40, .15, .03), "L": Vector3(.40, .15, .03), "rR": Vector3(0, 0, -.5), "rL": Vector3(0, 0, .5), "chest": Vector3(-.16, 0, 0), "head": Vector3(.06, 0, 0), "legs": WIDE, "low": .04, "bare": 1},
	"together": {"R": Vector3(-.045, .13, .28), "Re": Vector3(-1, -.5, 0), "L": Vector3(.045, .13, .28), "Le": Vector3(1, -.5, 0), "rR": Vector3(-.6, 0, 0), "rL": Vector3(-.6, 0, 0), "chest": Vector3(.18, 0, 0), "hips": Vector3(.10, 0, 0), "head": Vector3(-.22, 0, 0), "legs": LUNGE, "low": .05, "aim": 1, "bare": 1},
	"palm": {"R": Vector3(-.08, .14, .30), "Re": OUT, "L": Vector3(0.14, -0.1, -0.1), "Le": Vector3(1, 0, -1), "rR": Vector3(-1.1, 0, 0), "chest": Vector3(-0.04, 0.35, 0), "hips": Vector3(0, 0.95, 0), "head": Vector3(0, -1.1, 0), "legs": WIDE, "low": .02, "aim": 1, "bare": 1},
	"grip": {"R": Vector3(-.13, .15, .19), "Re": OUT, "L": Vector3(0.14, -0.1, -0.1), "Le": Vector3(1, 0, -1), "rR": Vector3(.5, 0, 0), "chest": Vector3(0.06, 0.35, 0), "hips": Vector3(0, 0.75, 0), "head": Vector3(0.05, -0.95, 0), "legs": WIDE, "aim": 1, "bare": 1},
	"brow": {"R": Vector3(-0.13, 0.21, 0.18), "Re": Vector3(-1, -.5, .4), "face": "R", "L": Vector3(.20, -.03, .08), "Le": Vector3(1, 0, -1), "chest": Vector3(0.12, 0.1, 0), "head": Vector3(0.24, -0.25, -0.1), "legs": WIDE, "low": .02, "bare": 1, "hips": Vector3(0.04, 0.4, 0)},
	# fired off two fingers, with the other hand to hold that wrist steady
	"steady": {"R": Vector3(-.07, .14, .30), "Re": OUT, "L": Vector3(-.03, .11, .19), "Le": Vector3(1, -.7, .2), "chest": Vector3(0.08, 0.25, 0), "hips": Vector3(0.05, 0.7, 0), "head": Vector3(-0.05, -0.85, 0), "legs": WIDE, "low": .04, "aim": 1, "bare": 1},
	"disc": {"R": Vector3(-0.22, 0.37, 0.03), "Re": Vector3(-1, 0, 0), "L": Vector3(.21, -.06, .02), "Le": Vector3(1, 0, -1), "rR": Vector3(0, 0, .9), "chest": Vector3(-0.12, -0.15, 0.1), "head": Vector3(-0.08, 0.5, 0), "legs": WIDE, "bare": 1, "hips": Vector3(-0.06, -0.45, 0)},
	"flare": {"R": Vector3(-0.21, 0.10, 0.09), "Re": Vector3(-1, 0.35, -0.2), "L": Vector3(0.21, 0.10, 0.09), "Le": Vector3(1, 0.35, -0.2), "face": "RL", "chest": Vector3(.05, 0, 0), "head": Vector3(-.10, 0, 0), "legs": WIDE, "bare": 1},
	# thumbs and first fingers make a window, right in front of the eyes, and you look through it
	"window": {"R": Vector3(-.058, .235, .27), "Re": Vector3(-1, -.45, 0), "L": Vector3(.058, .235, .27), "Le": Vector3(1, -.45, 0), "rR": Vector3(-1.15, 0, -.55), "rL": Vector3(-1.15, 0, .55), "chest": Vector3(.10, 0, 0), "hips": Vector3(.05, 0, 0), "head": Vector3(-.06, 0, 0), "legs": WIDE, "fly": [Vector3(-.35, 0, .22), Vector3(.75, 0, 0), Vector3(.15, 0, -.22), Vector3(.55, 0, 0)], "low": .06, "aim": 1, "bare": 1},
	"windowback": {"R": Vector3(-.070, .27, .205), "Re": Vector3(-1, -.25, -.2), "L": Vector3(.070, .27, .205), "Le": Vector3(1, -.25, -.2), "rR": Vector3(-1.3, 0, -.55), "rL": Vector3(-1.3, 0, .55), "chest": Vector3(-.16, 0, 0), "hips": Vector3(-.04, 0, 0), "head": Vector3(.06, 0, 0), "legs": WIDE, "fly": [Vector3(-.55, 0, .26), Vector3(1.0, 0, 0), Vector3(-.10, 0, -.26), Vector3(.8, 0, 0)], "low": .10, "aim": 1, "bare": 1},
	"power": {"R": Vector3(-.23, -.01, .13), "Re": Vector3(-1, 0, -.7), "L": Vector3(.23, -.01, .13), "Le": Vector3(1, 0, -.7), "chest": Vector3(-.24, 0, 0), "hips": Vector3(.10, 0, 0), "head": Vector3(-.42, 0, 0), "legs": [Vector3(-.50, 0, .40), Vector3(.70, 0, 0), Vector3(-.50, 0, -.40), Vector3(.70, 0, 0)], "low": .07, "buzz": .05, "bare": 1},
	# a ball of wind: one hand holds it, the other keeps it turning
	"swirl": {"R": Vector3(-.10, .02, .21), "Re": Vector3(-1, -.6, -.3), "L": Vector3(-.05, .15, .21), "Le": Vector3(1, .2, 0), "rR": Vector3(.9, 0, 0), "spin": .055, "chest": Vector3(0.16, -0.1, 0), "hips": Vector3(0.06, -0.45, 0), "head": Vector3(0.16, 0.35, 0), "legs": WIDE, "low": .05, "bare": 1},
	# running bent forward with both arms trailing behind, and something bright in the right one
	"ninja": {"R": Vector3(-.20, .08, -.23), "Re": Vector3(-1, .3, .2), "L": Vector3(.20, .08, -.23), "Le": Vector3(1, .3, .2), "chest": Vector3(.44, 0, 0), "hips": Vector3(.34, 0, 0), "head": Vector3(-.62, 0, 0), "legs": LUNGE, "fly": [Vector3(-1.0, 0, .06), Vector3(1.3, 0, 0), Vector3(.55, 0, -.06), Vector3(.8, 0, 0)], "low": .05, "bare": 1},
	# the same, only the right hand drags along the ground
	"sparks": {"R": Vector3(-.21, -.10, -.12), "Re": Vector3(-1, .3, -.2), "L": Vector3(.20, .10, -.22), "Le": Vector3(1, .3, .2), "chest": Vector3(.56, -.12, 0), "hips": Vector3(.40, 0, 0), "head": Vector3(-.80, .10, 0), "legs": LUNGE, "fly": [Vector3(-1.0, 0, .06), Vector3(1.3, 0, 0), Vector3(.55, 0, -.06), Vector3(.8, 0, 0)], "low": .07, "bare": 1},
	# an arrow the size of a tree, and nothing in your hands
	"drawn": {"L": Vector3(.05, .13, .30), "Le": Vector3(1, -.2, 0), "R": Vector3(-.17, .14, .06), "Re": Vector3(-1, .2, -.5), "chest": Vector3(0, -.75, 0), "hips": Vector3(0, -.25, 0), "head": Vector3(0, .90, 0), "legs": LUNGE, "low": .03, "aim": 1, "bare": 1},
	"clutch": {"R": Vector3(-.17, -.13, .12), "Re": Vector3(-1, 0, -.4), "L": Vector3(-.10, -.04, .12), "Le": Vector3(1, .1, .2), "chest": Vector3(.40, .10, 0), "hips": Vector3(0.26, -0.55, 0), "head": Vector3(-0.52, 0.35, 0), "legs": LUNGE, "low": .07, "bare": 1},
	"seal": {"R": Vector3(-.025, .09, .19), "Re": Vector3(-1, -.1, 0), "L": Vector3(.025, .10, .19), "Le": Vector3(1, -.1, 0), "rR": Vector3(-.6, 0, 0), "rL": Vector3(-.6, 0, 0), "jig": .035, "chest": Vector3(.05, 0, 0), "head": Vector3(.10, 0, 0), "legs": WIDE, "low": .02, "bare": 1},
	"pray": {"R": Vector3(-.022, .15, .20), "Re": Vector3(-1, -.15, 0), "L": Vector3(.022, .15, .20), "Le": Vector3(1, -.15, 0), "rR": Vector3(-.9, 0, 0), "rL": Vector3(-.9, 0, 0), "chest": Vector3(.04, 0, 0), "head": Vector3(.06, 0, 0), "legs": WIDE, "bare": 1},
	"breathe": {"R": Vector3(-.03, .07, .19), "Re": Vector3(-1, -.4, .3), "face": "R", "L": Vector3(.24, .02, -.10), "Le": Vector3(.7, 0, -1), "chest": Vector3(-.36, 0, 0), "hips": Vector3(-.10, 0, 0), "head": Vector3(-.10, 0, 0), "legs": WIDE, "to": "breathe2", "by": .28, "bare": 1},
	"breathe2": {"R": Vector3(-.03, .07, .21), "Re": Vector3(-1, -.4, .3), "face": "R", "L": Vector3(.24, .06, -.16), "Le": Vector3(.7, 0, -1), "chest": Vector3(.40, 0, 0), "hips": Vector3(.18, 0, 0), "head": Vector3(-.40, 0, 0), "legs": LUNGE, "low": .05, "bare": 1},
	"eye": {"R": Vector3(-.075, .15, .20), "Re": Vector3(-1, -.8, .3), "face": "R", "L": Vector3(.20, -.08, .02), "Le": Vector3(1, 0, -.6), "chest": Vector3(.10, .12, 0), "head": Vector3(0.14, 0.25, -0.08), "legs": WIDE, "bare": 1, "hips": Vector3(0, -0.4, 0)},
	"cross": {"R": Vector3(-.34, .27, .08), "Re": Vector3(-.6, -1, -.2), "L": Vector3(.34, .27, .08), "Le": Vector3(.6, -1, -.2), "rR": Vector3(-.6, 0, 0), "rL": Vector3(-.6, 0, 0), "chest": Vector3(-.14, 0, 0), "head": Vector3(.10, 0, 0), "legs": WIDE, "bare": 1},
	"guard": {"R": Vector3(0.07, 0.3, 0.21), "Re": Vector3(-1, -0.6, 0.2), "L": Vector3(-0.07, 0.29, 0.24), "Le": Vector3(1, -0.6, 0.2), "chest": Vector3(.22, 0, 0), "hips": Vector3(.08, 0, 0), "head": Vector3(.20, 0, 0), "legs": WIDE, "low": .06, "buzz": .04, "bare": 1},
	# the string by the cheek, the other arm straight at them
	"bow": {"L": Vector3(.05, .14, .30), "Le": OUT, "R": Vector3(-.19, .17, .07), "Re": Vector3(-.7, .15, -1), "chest": Vector3(-0.05, -0.35, 0), "hips": Vector3(0, -1.1, 0), "head": Vector3(0, 1.2, 0), "legs": WIDE, "low": .05, "aim": 1, "bare": 1},
	"loose": {"L": Vector3(.05, .14, .30), "Le": OUT, "R": Vector3(-.30, .17, -.16), "Re": Vector3(-.4, -.2, -1), "chest": Vector3(-0.12, -0.45, 0), "hips": Vector3(0, -1.15, 0), "head": Vector3(0, 1.3, 0), "legs": WIDE, "low": .05, "aim": 1, "bare": 1},
	# red in one hand, blue in the other
	"two": {"R": Vector3(-.27, .15, .16), "Re": Vector3(-1, -.6, 0), "L": Vector3(.27, .15, .16), "Le": Vector3(1, -.6, 0), "rR": Vector3(-.4, 0, 0), "rL": Vector3(-.4, 0, 0), "chest": Vector3(-.08, 0, 0), "head": Vector3(.05, 0, 0), "legs": WIDE, "to": "merge", "bare": 1},
	"merge": {"R": Vector3(-.05, .14, .25), "Re": Vector3(-1, -.6, 0), "L": Vector3(.05, .14, .25), "Le": Vector3(1, -.6, 0), "chest": Vector3(.10, 0, 0), "head": Vector3(.05, 0, 0), "legs": WIDE, "low": .02, "bare": 1},
	"onesign": {"R": Vector3(-0.05, 0.01, 0.24), "Re": Vector3(-1, -.8, .1), "face": "R", "L": Vector3(.20, -.11, .02), "Le": Vector3(1, 0, -.6), "rR": Vector3(-.5, 0, 0), "chest": Vector3(0, 0.1, 0), "head": Vector3(0.06, -0.25, 0), "bare": 1, "hips": Vector3(0, 0.25, 0), "legs": WIDE},
	"flick": {"R": Vector3(-.05, .16, .30), "Re": OUT, "L": Vector3(.15, -.10, -.02), "Le": Vector3(1, 0, -1), "chest": Vector3(-.06, .35, 0), "hips": Vector3(0, .95, 0), "head": Vector3(.05, -1.10, 0), "legs": WIDE, "aim": 1, "bare": 1},
	# a fist, held out, and the other hand on that arm
	"vow": {"R": Vector3(-.02, .13, .28), "Re": Vector3(-1, -.2, 0), "L": Vector3(-.05, .10, .16), "Le": Vector3(1, .1, .2), "rR": Vector3(.3, 0, 0), "chest": Vector3(0.16, 0.2, 0), "hips": Vector3(0.08, 0.45, 0), "head": Vector3(0.1, -0.5, 0), "legs": WIDE, "low": .04, "bare": 1},
	"pierce": {"R": Vector3(-.022, .13, .29), "Re": Vector3(-1, -.1, 0), "L": Vector3(.022, .13, .29), "Le": Vector3(1, -.1, 0), "chest": Vector3(.14, 0, 0), "hips": Vector3(.08, 0, 0), "head": Vector3(-.12, 0, 0), "legs": LUNGE, "low": .05, "aim": 1, "bare": 1},
	"clap": {"R": Vector3(-.24, .14, .18), "Re": Vector3(-1, -.4, 0), "L": Vector3(.24, .14, .18), "Le": Vector3(1, -.4, 0), "chest": Vector3(-.12, 0, 0), "legs": WIDE, "to": "clapped", "by": .14, "bare": 1},
	"clapped": {"R": Vector3(-.022, .13, .22), "Re": Vector3(-1, -.2, 0), "L": Vector3(.022, .13, .22), "Le": Vector3(1, -.2, 0), "rR": Vector3(-.5, 0, 0), "rL": Vector3(-.5, 0, 0), "chest": Vector3(.12, 0, 0), "head": Vector3(-.05, 0, 0), "legs": WIDE, "low": .02, "bare": 1},
	"palmdown": {"R": Vector3(-.15, -.02, .25), "Re": Vector3(-1, .2, -.4), "L": Vector3(.21, -.06, -.04), "Le": Vector3(1, 0, -1), "rR": Vector3(-1.0, 0, 0), "chest": Vector3(0.18, 0.2, 0), "hips": Vector3(0.08, 0.6, 0), "head": Vector3(-0.1, -0.65, 0), "legs": WIDE, "low": .04, "bare": 1},
	# blades crossed in front, then both of them flung open behind the run
	"blades": {"R": Vector3(.10, .12, .20), "Re": Vector3(-1, 0, .2), "L": Vector3(-.10, .07, .22), "Le": Vector3(1, 0, .2), "chest": Vector3(0.34, 0.15, 0), "hips": Vector3(0.22, 0.35, 0), "head": Vector3(-0.45, -0.45, 0), "legs": LUNGE, "low": .08},
	"swept": {"R": Vector3(-.31, .10, -.10), "Re": Vector3(-1, 0, -.3), "L": Vector3(.31, .10, -.10), "Le": Vector3(1, 0, -.3), "chest": Vector3(.36, 0, 0), "hips": Vector3(0.26, -0.3, 0), "head": Vector3(-0.5, 0.25, 0), "legs": LUNGE, "low": .09},
	# both hands on one hilt
	"heft": {"R": Vector3(-0.2, 0.34, -0.02), "Re": Vector3(-1, .1, .4), "L": Vector3(-0.1, 0.27, 0.13), "Le": Vector3(1, .1, .4), "chest": Vector3(-0.18, -0.25, 0), "hips": Vector3(-0.06, -0.75, 0), "head": Vector3(-0.06, 0.9, 0), "legs": WIDE, "low": .02},
	"cleft": {"R": Vector3(-0.2, 0.34, -0.02), "Re": Vector3(-1, .1, .4), "L": Vector3(-0.1, 0.27, 0.13), "Le": Vector3(1, .1, .4), "chest": Vector3(-0.18, -0.25, 0), "head": Vector3(-0.06, 0.9, 0), "legs": WIDE, "to": "cleft2", "by": .20, "hips": Vector3(-0.06, -0.75, 0)},
	"cleft2": {"R": Vector3(0.02, -0.05, 0.27), "Re": Vector3(-1, -.2, 0), "L": Vector3(0.08, -0.07, 0.23), "Le": Vector3(1, -.2, 0), "chest": Vector3(0.4, 0.35, 0), "hips": Vector3(0.24, 0.55, 0), "head": Vector3(-0.36, -0.75, 0), "legs": WIDE, "low": .07},
	# straight up over the head in both hands, elbows out, chin up; then down onto the horizon and held there
	"vowup": {"R": Vector3(-.035, .335, .13), "Re": Vector3(-1, .1, .35), "L": Vector3(.035, .295, .15), "Le": Vector3(1, .1, .35), "chest": Vector3(-.20, 0, 0), "hips": Vector3(-.05, .10, 0), "head": Vector3(-.16, 0, 0), "legs": WIDE, "low": .02, "bare": 1},
	"vowcut": {"R": Vector3(-.035, .335, .13), "Re": Vector3(-1, .1, .35), "L": Vector3(.035, .295, .15), "Le": Vector3(1, .1, .35), "chest": Vector3(-.24, 0, 0), "head": Vector3(-.10, 0, 0), "legs": LUNGE, "to": "vowhold", "by": .20, "bare": 1},
	"vowhold": {"R": Vector3(-.025, .07, .27), "Re": Vector3(-1, -.4, 0), "L": Vector3(.03, .04, .235), "Le": Vector3(1, -.4, 0), "chest": Vector3(.26, .10, 0), "hips": Vector3(.14, .15, 0), "head": Vector3(-.30, -.20, 0), "legs": LUNGE, "low": .07, "buzz": .02, "aim": 1, "bare": 1},
	# the same with one hand, because one is plenty; the other hangs open at the side
	"skyhold": {"R": Vector3(-.13, .40, .05), "Re": Vector3(-1, .2, .2), "L": Vector3(.25, -.02, .05), "Le": Vector3(1, -.2, -.4), "chest": Vector3(-.20, -.12, .06), "hips": Vector3(-.05, -.15, 0), "head": Vector3(-.05, .20, 0), "legs": WIDE, "low": .02, "bare": 1},
	"skycut": {"R": Vector3(-.13, .40, .05), "Re": Vector3(-1, .2, .2), "L": Vector3(.25, -.02, .05), "Le": Vector3(1, -.2, -.4), "chest": Vector3(-.20, -.30, .06), "hips": Vector3(-.05, -.35, 0), "head": Vector3(-.05, .50, 0), "legs": LUNGE, "to": "skyout", "by": .20, "bare": 1},
	"skyout": {"R": Vector3(-.06, .12, .30), "Re": OUT, "L": Vector3(.27, .08, -.10), "Le": Vector3(1, .1, -.6), "chest": Vector3(.16, .40, 0), "hips": Vector3(.10, .55, 0), "head": Vector3(-.18, -.80, 0), "legs": LUNGE, "low": .06, "buzz": .03, "aim": 1, "bare": 1},
	# bent back like the bow, the spear behind the ear, the other hand saying who it is for
	"spearup": {"R": Vector3(-.27, .27, -.10), "Re": Vector3(-1, -.2, -.4), "L": Vector3(.12, .22, .25), "Le": Vector3(1, -.4, 0), "chest": Vector3(-.40, -.55, .10), "hips": Vector3(-.22, -.35, 0), "head": Vector3(.32, .80, 0), "legs": LUNGE, "fly": [Vector3(-.95, 0, .10), Vector3(1.5, 0, 0), Vector3(.85, 0, -.10), Vector3(1.0, 0, 0)], "low": .05, "bare": 1},
	"spearout": {"R": Vector3(-.03, .06, .29), "Re": OUT, "L": Vector3(.24, .06, -.18), "Le": Vector3(.8, .1, -1), "chest": Vector3(.50, .50, 0), "hips": Vector3(.32, .40, 0), "head": Vector3(-.65, -.80, 0), "legs": LUNGE_R, "fly": [Vector3(.75, 0, .10), Vector3(1.0, 0, 0), Vector3(-.80, 0, -.10), Vector3(.9, 0, 0)], "low": .06, "bare": 1},
	# one open hand against whatever is coming, the other one on that arm
	"petal": {"R": Vector3(-.07, .15, .30), "Re": OUT, "L": Vector3(-.03, .09, .15), "Le": Vector3(1, -.3, .2), "rR": Vector3(-1.1, 0, 0), "chest": Vector3(.10, .28, 0), "hips": Vector3(.05, .55, 0), "head": Vector3(-.02, -.75, 0), "legs": LUNGE, "low": .05, "buzz": .02, "aim": 1, "bare": 1},
	# the back half turned, the blade level beside the face
	"swallow": {"R": Vector3(-.15, .25, .10), "Re": Vector3(-1, .1, -.3), "L": Vector3(-.06, .23, .17), "Le": Vector3(1, -.6, .4), "chest": Vector3(.04, -.60, 0), "hips": Vector3(0, -.45, 0), "head": Vector3(.04, .95, 0), "legs": WIDE, "low": .06, "bare": 1},
	"swallowcut": {"R": Vector3(-.15, .25, .10), "Re": Vector3(-1, .1, -.3), "L": Vector3(-.06, .23, .17), "Le": Vector3(1, -.6, .4), "chest": Vector3(0, -.60, 0), "hips": Vector3(0, -.45, 0), "head": Vector3(.04, .95, 0), "legs": WIDE, "to": "swallow2", "by": .09, "bare": 1},
	"swallow2": {"R": Vector3(.12, .06, .25), "Re": Vector3(-1, -.1, .2), "L": Vector3(.19, .04, .20), "Le": Vector3(1, -.1, -.3), "chest": Vector3(.20, .65, 0), "hips": Vector3(.14, .40, 0), "head": Vector3(-.20, -.95, 0), "legs": LUNGE, "low": .09, "bare": 1},
	# why should a king point
	"folded": {"R": Vector3(-.03, .015, .135), "Re": Vector3(-1, -.8, .5), "L": Vector3(.03, .045, .16), "Le": Vector3(1, -.8, .5), "chest": Vector3(-.12, 0, 0), "hips": Vector3(0, .30, 0), "head": Vector3(-.12, -.25, .05), "legs": WIDE, "bare": 1},
}
const REST := {"R": [Vector3(-.115, .13, 0), Vector3(-.10, -.11, -.005), Vector3(-.085, -.10, .015)], "L": [Vector3(.115, .13, 0), Vector3(.10, -.11, -.005), Vector3(.085, -.10, .015)]}
const HEAD := Vector3(0, .21, 0)


## everything one of these says, as bone rotations. k: name, u: how far into its second half, pt: how far up they look
static func rig(k: String, u: float, pt: float, t: float) -> Dictionary:
	var P: Dictionary = K[k]
	var o := _one(P, pt, t)
	if P.has("to") and u > 0:
		var q := _one(K[P.to], pt, t)
		for n in o.rot:
			o.rot[n] = (o.rot[n] as Quaternion).slerp(q.rot.get(n, Quaternion.IDENTITY), u)
		for n in o.pos:
			o.pos[n] = (o.pos[n] as Vector3).lerp(q.pos[n], u)
		o.low = lerpf(o.low, q.low, u)
		for i in o.legs.size():
			if i < q.legs.size():
				o.legs[i] = (o.legs[i] as Vector3).lerp(q.legs[i], u)
	return o


static func _e(v: Vector3) -> Quaternion:
	return Quaternion.from_euler(v)


static func _one(P: Dictionary, pt: float, t: float) -> Dictionary:
	var bz := Vector3(sin(t * 61.0), sin(t * 53.0 + 1.0), sin(t * 47.0 + 2.0)) * float(P.get("buzz", 0.0))
	var hips := _e(P.get("hips", Vector3.ZERO))
	var chest := _e(P.get("chest", Vector3.ZERO) + bz)
	var head := _e(P.get("head", Vector3.ZERO) + bz * .6)
	var o := {"rot": {"hips": hips, "chest": chest, "head": head}, "pos": {}, "low": float(P.get("low", 0.0)), "legs": (P.get("legs", []) as Array).duplicate(), "fly": P.get("fly", [])}
	var un := (hips * chest).inverse()
	for s in ["R", "L"]:
		var p: Vector3 = P[s]
		var e: Vector3 = P.get(s + "e", Vector3(-1 if s == "R" else 1, -.5, -.3))
		if e == OUT and s == "R":
			e.x = -1
		if P.has("spin") and s == "L":
			p += Vector3(cos(t * 19.0), 0, sin(t * 19.0)) * float(P.spin)
		if P.has("jig"):      # one sign after another
			p += Vector3(0, sin(floorf(t * 10.0) * 2.4 + (0.0 if s == "R" else 1.3)), 0) * float(P.jig)
		if str(P.get("face", "")).contains(s):
			p = HEAD + head * p
			e = un * e
		else:
			if P.has("aim"):
				var sh := Vector3(0, .13, 0)
				p = sh + Quaternion(Vector3.RIGHT, -pt * .85) * (p - sh)
			p = un * p
			e = un * e
		_arm(o, s, p, e)
		o.rot["hand" + s] = _e(P.get("r" + s, Vector3.ZERO))
	return o


## two bones and a hand that has to be somewhere
static func _arm(o: Dictionary, s: String, p: Vector3, elbow: Vector3) -> void:
	var a: Vector3 = REST[s][0]
	var u0: Vector3 = REST[s][1]
	var f0: Vector3 = REST[s][2]
	var l1 := u0.length()
	var l2 := f0.length()
	var far := (l1 + l2) * .995
	var v := p - a
	if v.length() > far:      # lean the shoulder into it
		a += v.normalized() * minf(v.length() - far, .055)
		v = p - a
	var d := clampf(v.length(), absf(l1 - l2) + .02, far)
	var n := v.normalized()
	var w := (elbow - n * elbow.dot(n))
	w = w.normalized() if w.length() > .01 else Vector3.DOWN
	var c := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1, 1)
	var up := n * c + w * sqrt(1.0 - c * c)
	var qa := Quaternion(u0.normalized(), up)
	var lo := (n * d - up * l1).normalized()
	o.rot["arm" + s] = qa
	o.rot["fore" + s] = Quaternion(f0.normalized(), qa.inverse() * lo)
	o.pos["arm" + s] = a
