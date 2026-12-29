import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

TAU = math.tau
_full = build


def build(name, groups, bones=None, big=None, small=700):
    """wildlife is seen from afar and in numbers, so it gets a triangle budget"""
    if big:
        for i, g in enumerate(groups):
            g.tris = big if i == 0 else small
    return _full(name, groups, bones)


def sides():
    return ((1, "L"), (-1, "R"))


def folk():
    hero("folk", 1500)


def hero(name="hero", cap=7000):
    """Original character: a young hedge-witch's apprentice. Plum hat, teal robe, mustard scarf, copper hair."""
    B = {"root": (None, (0, 0, 0)), "hips": ("root", (0, 0, .42)), "chest": ("hips", (0, 0, .56)), "head": ("chest", (0, 0, .77)),
         "hat1": ("head", (0, .03, 1.16)), "hat2": ("hat1", (0, .07, 1.32)), "hat3": ("hat2", (0, .16, 1.42)),
         "cape1": ("chest", (0, .09, .70)), "cape2": ("cape1", (0, .15, .48))}
    for s, n in sides():
        B["arm" + n] = ("chest", (.115 * s, 0, .69))
        B["fore" + n] = ("arm" + n, (.215 * s, .005, .58))
        B["hand" + n] = ("fore" + n, (.30 * s, -.01, .48))
        B["leg" + n] = ("hips", (.065 * s, 0, .38))
        B["shin" + n] = ("leg" + n, (.07 * s, 0, .21))
        B["foot" + n] = ("shin" + n, (.072 * s, 0, .07))
    G = []
    skin = Group("#f6c9a0", h=.0095, bone="head", kind="toon.skin")
    skin.ell((0, 0, .93), (.172, .158, .168)).ell((0, -.045, .855), (.118, .105, .078), k=.07)
    skin.ell((0, -.163, .888), (.018, .02, .016), k=.02).cap((0, .01, .76), (0, .01, .85), .042, bone="chest")
    for s, n in sides():
        skin.ell((.172 * s, .012, .905), (.02, .034, .046), (0, 0, 20 * s), k=.012)
        skin.ell((.1 * s, -.123, .868), (.036, .02, .022), (0, 0, 32 * s), col="#f29d84", k=.02)
        h = "hand" + n
        skin.ell((.317 * s, -.015, .455), (.030, .036, .042), (0, -35 * s, 0), bone=h, k=.012)
        for i in range(4):
            y = -.042 + i * .019
            skin.cap((.330 * s, y, .43), (.345 * s, y - .004, .392 + abs(i - 1.4) * .006), .0125, .0105, bone=h, k=.008)
        skin.cap((.305 * s, -.045, .462), (.300 * s, -.068, .428), .013, .011, bone=h, k=.01)
    G.append(skin)
    mouth = Group("#8a3a35", h=.005, bone="head").tube([(-.032, -.150, .838), (0, -.157, .831), (.032, -.150, .838)], [.0025, .0055, .0025], n=6)
    G.append(mouth)
    white, iris, pup, glint, brow = Group("#ffffff", h=.0065, bone="head"), Group("#2fa39a", "#8ff0d8", h=.0055, bone="head", kind="toon.iris"), Group("#1b1430", h=.0055, bone="head"), Group("#ffffff", kind="glow", h=.004, bone="head"), Group("#a8431f", h=.0055, bone="head", kind="toon.brow")
    lash = Group("#2a1626", h=.005, bone="head")
    for s, n in sides():
        white.ell((.066 * s, -.139, .92), (.036, .018, .045), (0, 0, 20 * s))
        iris.ell((.062 * s, -.1505, .918), (.0235, .0115, .034), (0, 0, 18 * s))
        pup.ell((.061 * s, -.1575, .919), (.0135, .0075, .021), (0, 0, 18 * s))
        glint.ell((.061 * s + .009, -.1655, .932), (.0068, .004, .0085)).ell((.061 * s - .008, -.1645, .906), (.004, .003, .005))
        lash.tube([(.031 * s, -.153, .950), (.068 * s, -.153, .968), (.107 * s, -.126, .943)], [.003, .0065, .003], n=6)
        brow.tube([(.034 * s, -.158, .982), (.07 * s, -.152, .999), (.108 * s, -.126, .985)], [.006, .0095, .004], n=6)
    G += [white, iris, pup, glint, lash, brow]
    hair = hero_hair()
    G.append(hair)
    robe = Group("#2f8f8a", "#1b5a66", h=.0125, grad=(.26, .72), kind="toon.robe")
    robe.lathe((0, 0, 0), [(.205, .255), (.19, .30), (.155, .40), (.112, .50)], folds=9, amp=.09, sq=(1, .88), bone="hips")
    robe.lathe((0, 0, 0), [(.112, .47), (.112, .55), (.122, .63), (.098, .70), (.05, .755)], sq=(1, .84), bone="chest", k=.05)
    for s, n in sides():
        robe.cap((.085 * s, 0, .69), (.215 * s, .005, .58), .052, .046, bone="arm" + n, k=.04)
        robe.tube([(.215 * s, .005, .58), (.262 * s, -.003, .525), (.298 * s, -.01, .482)], [.046, .056, .070], n=4, bone="fore" + n, k=.03)
        robe.ell((.318 * s, -.012, .455), (.05, .055, .035), (0, -38 * s, 0), bone="fore" + n, op="s", k=.01)
        robe.ell((.10 * s, -.05, .27), (.03, .03, .03), bone="leg" + n, k=.06)
    G.append(robe)
    trim = Group("#f2c14e", h=.0085)
    trim.lathe((0, 0, 0), [(.211, .252), (.207, .278)], folds=9, amp=.09, sq=(1, .88), wall=.016, bone="hips")
    for s, n in sides():
        trim.torus((.301 * s, -.011, .478), .061, .0095, (0, -38 * s, 0), bone="fore" + n)
    G.append(trim)
    belt = Group("#6b3f23", h=.0095, bone="hips")
    belt.torus((0, 0, .492), .108, .019, sq=(1, .86, 1))
    belt.box((.150, -.045, .425), (.040, .034, .046), .016, (0, 8, 40)).box((.153, -.055, .447), (.043, .037, .022), .012, (0, 8, 40), col="#8a5530")
    belt.tube([(-.10, -.055, .70), (0, -.108, .60), (.115, -.06, .49)], [.012, .012, .012], n=8, bone="chest", k=.005)
    belt.tube([(-.09, .06, .70), (0, .108, .60), (.115, .06, .49)], [.012, .012, .012], n=8, bone="chest", k=.005)
    G.append(belt)
    gold = Group("#ffd766", kind="shiny", h=.006, bone="hips")
    gold.torus((0, -.108, .492), .020, .0065, (90, 0, 0)).ell((.176, -.092, .437), (.009, .009, .009))
    G.append(gold)
    vial = Group("#ff6ad5", "#8a3cff", kind="glow", h=.006, bone="hips")
    vial.ell((-.118, -.075, .432), (.021, .021, .024)).cap((-.118, -.075, .45), (-.118, -.075, .468), .008)
    G.append(vial)
    scarf = Group("#f0b23a", "#cf7a22", h=.0105, bone="chest", kind="toon.scarf")
    scarf.torus((0, -.004, .748), .080, .036, (6, 0, 0), sq=(1.05, 1, .95)).torus((0, .0, .722), .088, .028, (-5, 0, 8), k=.015)
    scarf.tube([(.05, -.085, .735), (.075, -.128, .675), (.072, -.128, .59)], [.028, .032, .036], n=6, flat=(1, 1.9, 1), k=.02)
    G.append(scarf)
    cape = Group("#6a3a86", "#42235e", h=.0125, grad=(.26, .74), kind="toon.cape")
    for i in range(9):
        t = (i - 4) / 4
        x = t * .125
        cape.tube([(x * .75, .085 - .035 * t * t, .735), (x * 1.05, .125 - .05 * t * t, .62), (x * 1.25, .155 - .055 * t * t + .012 * (i % 2), .48)], [.020, .024, .026], n=5, bone="cape1", k=.03, flat=(1, 1.35, 1))
        cape.tube([(x * 1.25, .155 - .055 * t * t + .012 * (i % 2), .48), (x * 1.5, .185 - .06 * t * t + .02 * (i % 2), .36), (x * 1.75, .215 - .06 * t * t + .03 * (i % 2), .25 + .018 * (i % 2))], [.026, .028, .022], n=5, bone="cape2", k=.03, flat=(1, 1.35, 1))
    G.append(cape)
    legs = Group("#4b3a5e", h=.012)
    boots = Group("#7a4a2a", "#5a3220", h=.0115)
    cuff = Group("#c98d52", h=.009)
    for s, n in sides():
        legs.cap((.062 * s, 0, .40), (.07 * s, 0, .21), .056, .046, bone="leg" + n).cap((.07 * s, 0, .21), (.072 * s, 0, .10), .046, .04, bone="shin" + n)
        boots.cap((.071 * s, 0, .165), (.073 * s, .004, .06), .052, .050, bone="shin" + n)
        boots.ell((.075 * s, -.012, .046), (.050, .066, .046), bone="foot" + n, k=.03).ell((.079 * s, -.075, .040), (.050, .056, .040), bone="foot" + n, k=.03)
        cuff.torus((.071 * s, 0, .172), .046, .017, bone="shin" + n)
        cuff.box((.077 * s, -.040, .009), (.052, .092, .010), .009, (0, 0, 3 * s), bone="foot" + n, col="#3a2418")
    G += [legs, boots, cuff]
    G += hero_hat()
    G += wardrobe()
    for g in G:
        g.tris = cap
    _full(name, G, B)


def hero_hair():
    hair = Group("#e06a2c", "#a83c1c", h=.0105, bone="head", kind="toon.hair0")
    hair.ell((0, .03, .965), (.182, .165, .165)).ell((0, -.1, .92), (.15, .09, .125), op="s", k=.02)
    rng = random.Random(4)
    for i in range(9):
        a = math.radians(-68 + i * 17)
        x, y = math.sin(a) * .165, -math.cos(a) * .150
        ln = .075 + .03 * math.sin(i * 2.1)
        hair.tube([(x * .75, y * .72, 1.06), (x * 1.04, y * 1.10, 1.02), (x * 1.10 + .022 * math.sin(i * 1.7), y * 1.13, 1.02 - ln)], [.035, .030, .004], n=6, k=.012)
    for i in range(13):
        a = math.radians(62 + i * 19.6)
        x, y = math.sin(a) * .165, -math.cos(a) * .155
        ln = .19 + .05 * math.sin(i * 2.7)
        hair.tube([(x * .9, y * .85, 1.0), (x * 1.12, y * 1.15, .92), (x * 1.18, y * 1.25, 1.0 - ln), (x * 1.42, y * 1.5, .985 - ln * 1.15)], [.045, .046, .034, .004], n=7, k=.014)
    return hair


def hero_hat():
    hat = Group("#7a429c", "#4e2a72", h=.0125, bone="hat1", kind="toon.hat0")
    hat.lathe((0, .02, 0), [(.33, 1.035), (.325, 1.055), (.25, 1.075), (.18, 1.095), (.172, 1.13), (.15, 1.2), (.12, 1.27)], folds=5, amp=.07, e=(0, 0, 0), sq=(1, 1), phase=.6, bone="head")
    hat.tube([(0, .03, 1.21), (.005, .055, 1.32), (.02, .12, 1.42)], [.128, .096, .066], n=6, bone="hat2", k=.05)
    hat.tube([(.02, .12, 1.42), (.045, .22, 1.455), (.075, .315, 1.395), (.085, .335, 1.33)], [.066, .044, .024, .012], n=8, bone="hat3", k=.04)
    hat.ell((0, .02, 1.0), (.185, .175, .11), op="s", k=.02, bone="head")
    band = Group("#f2c14e", h=.0095, bone="head", kind="toon.hat0x").torus((0, .022, 1.122), .172, .017)
    star = Group("#fff08a", "#ffb52e", kind="glow.hat0y", h=.007)
    star.ell((.086, .337, 1.300), (.028, .028, .028), bone="hat3")
    for i in range(5):
        a = math.radians(90 + 72 * i)
        star.cap((0, -.170, 1.128), (math.cos(a) * .036, -.170, 1.128 + math.sin(a) * .036), .013, .004, bone="head", k=.012)
    return [hat, band, star]


def hero_hats():
    """hats 0 to 4 for the game's wardrobe"""
    G = hero_hat() + [g for g in wardrobe() if ".hat" in g.kind]
    for g in G:   # the last letter says how it is coloured
        k, n = g.kind.split(".")
        g.kind = k + "." + {"hat0x": "hat0b", "hat0y": "hat0x", "hat1x": "hat1x", "hat2x": "hat2b", "hat3g": "hat3x", "hat4x": "hat4b"}.get(n, n)
    return G


def wardrobe():
    """Other hats, hair, beards and glasses. All live in the same model; the game shows one of each."""
    G = []
    rng = random.Random(9)
    base = lambda g: g.ell((0, .03, .965), (.182, .165, .165)).ell((0, -.1, .92), (.15, .09, .125), op="s", k=.02)
    # hair 1: long, with a braid over the shoulder
    a = Group("#e06a2c", "#a83c1c", h=.0105, bone="head", kind="toon.hair1")
    base(a)
    for i in range(7):
        t = math.radians(-60 + i * 20)
        x, y = math.sin(t) * .165, -math.cos(t) * .150
        a.tube([(x * .4 + .03, y * .6, 1.10), (x * 1.0, y * 1.10, 1.03), (x * 1.18, y * 1.02, .95 - .03 * abs(i - 3))], [.03, .032, .005], n=6, k=.014)
    for i in range(11):
        t = math.radians(75 + i * 21)
        x, y = math.sin(t) * .165, -math.cos(t) * .155
        a.tube([(x * .9, y * .85, 1.0), (x * 1.14, y * 1.16, .90), (x * 1.10, y * 1.22, .74)], [.045, .046, .012], n=6, k=.016)
    for i in range(7):
        a.ell((.115 + .010 * math.sin(i * 1.9), -.075 - .010 * i, .80 - i * .048), (.038 - .003 * i, .034 - .002 * i, .034), (0, 24 * (-1) ** i, 0), k=.012, bone="chest")
    a.cap((.118, -.15, .475), (.120, -.158, .425), .018, .004, bone="chest")
    G.append(a)
    # hair 2: short and spiky
    a = Group("#e06a2c", "#a83c1c", h=.0105, bone="head", kind="toon.hair2")
    base(a)
    for i in range(34):
        v = np.array([rng.gauss(0, 1), rng.gauss(.25, 1), abs(rng.gauss(.5, .8))])
        v /= np.linalg.norm(v)
        if v[1] < -.35 and v[2] < .55:
            continue
        p = np.array([0, .03, .965]) + v * np.array([.165, .15, .15])
        q = p + v * .075 + np.array([0, .02, .012])
        a.cap(tuple(p), tuple(q), .040, .004, k=.018)
    G.append(a)
    # hair 3: a cloud of curls
    a = Group("#e06a2c", "#a83c1c", h=.0125, bone="head", kind="toon.hair3")
    base(a)
    for i in range(46):
        v = np.array([rng.gauss(0, 1), rng.gauss(.2, 1), rng.gauss(.35, .8)])
        v /= np.linalg.norm(v)
        if v[1] < -.30 and v[2] < .45 or v[2] < -.72:
            continue
        r = rng.uniform(.040, .062)
        a.ell(tuple(np.array([0, .035, .965]) + v * np.array([.195, .18, .175])), (r, r, r), k=.012)
    G.append(a)
    # hair 4: two buns
    a = Group("#e06a2c", "#a83c1c", h=.0105, bone="head", kind="toon.hair4")
    base(a)
    for s in (1, -1):
        a.ell((.135 * s, .05, 1.105), (.068, .066, .066), k=.008).torus((.118 * s, .045, 1.065), .040, .014, (0, 30 * s, 0), k=.008)
        a.tube([(.03 * s, -.12, 1.09), (.12 * s, -.148, 1.02), (.176 * s, -.10, .90)], [.03, .034, .008], n=6, k=.014)
    G.append(a)
    # hat 1: tall wizard hat with moons
    a = Group("#7a429c", "#4e2a72", h=.0125, bone="hat1", kind="toon.hat1")
    a.lathe((0, .02, 0), [(.255, 1.045), (.25, 1.062), (.185, 1.085), (.170, 1.14), (.128, 1.30)], bone="head")
    a.tube([(0, .025, 1.24), (0, .035, 1.42), (.0, .05, 1.56)], [.142, .098, .058], n=6, bone="hat2", k=.05).tube([(0, .05, 1.56), (.0, .062, 1.66), (.0, .085, 1.74)], [.058, .034, .008], n=5, bone="hat3", k=.04)
    a.ell((0, .02, 1.0), (.185, .175, .11), op="s", k=.02, bone="head")
    G.append(a)
    b = Group("#ffe07a", "#ffb52e", h=.008, kind="glow.hat1x")
    for x, z, r, bn in ((.0, 1.20, .034, "head"), (-.085, 1.33, .020, "hat2"), (.07, 1.40, .024, "hat2"), (-.02, 1.52, .018, "hat2")):
        y = .02 - math.sqrt(max(.0001, (.175 - (z - 1.10) * .23) ** 2 - x * x))
        b.ell((x, y, z), (r, .010, r), bone=bn).ell((x + r * .55, y - .006, z + r * .25), (r * .85, .03, r * .85), op="s", k=.002, bone=bn)
    G.append(b)
    # hat 2: mushroom cap
    a = Group("#d8432f", "#a82a2a", h=.0125, bone="head", kind="toon.hat2")
    a.lathe((0, .02, 0), [(.20, 1.03), (.315, 1.035), (.335, 1.075), (.29, 1.19), (.18, 1.285), (.02, 1.32)]).ell((0, .02, 1.0), (.185, .175, .11), op="s", k=.02)
    G.append(a)
    b = Group("#fff4dc", "#e8d2b0", h=.010, bone="head", kind="toon.hat2x")
    for i in range(12):
        t, e = i * 2.4, .35 + .9 * ((i * .37) % 1)
        b.ell((math.cos(t) * .31 * math.cos(e), .02 + math.sin(t) * .31 * math.cos(e), 1.055 + .245 * math.sin(e)), (.034 + .016 * (i % 3), .034 + .016 * (i % 3), .022), (0, 0, 0))
    b.lathe((0, .02, 0), [(.19, 1.028), (.30, 1.030)], wall=.018)
    G.append(b)
    # hat 3: flower crown
    a = Group("#5aa04a", "#357a3a", h=.0085, bone="head", kind="toon.hat3g")
    a.torus((0, .028, 1.052), .176, .013, (-8, 0, 0))
    for i in range(16):
        t = i * TAU / 16
        a.ell((math.cos(t) * .186, .028 + math.sin(t) * .176, 1.052 + .022 * (-1) ** i - math.sin(t) * .024), (.034, .012, .016), (0, 25 * (-1) ** i, math.degrees(t) + 90), k=.008)
    G.append(a)
    b, cc = Group("#ff8ab8", "#e85a94", h=.008, bone="head", kind="toon.hat3"), Group("#ffd95a", h=.007, bone="head", kind="toon.hat3g")
    for i in range(7):
        t = math.radians(-90 + (i - 3) * 38)
        c = np.array([math.cos(t) * .190, .028 + math.sin(t) * .180, 1.058 - math.sin(t) * .024])
        out = np.array([math.cos(t), math.sin(t), .35])
        out /= np.linalg.norm(out)
        u = np.cross(out, [0, 0, 1])
        u /= np.linalg.norm(u)
        w = np.cross(out, u)
        s = 1.0 if i % 2 else 1.3
        for k in range(5):
            q = c + (u * math.cos(k * TAU / 5) + w * math.sin(k * TAU / 5)) * .022 * s + out * .008
            b.ell(tuple(q), (.017 * s,) * 3, k=.006)
        cc.ell(tuple(c + out * .021), (.012 * s,) * 3)
    G += [b, cc]
    # hat 4: broad straw hat
    a = Group("#e8c878", "#b8904a", h=.0125, bone="head", kind="toon.hat4")
    a.lathe((0, .02, 0), [(.40, 1.02), (.395, 1.045), (.28, 1.075), (.18, 1.10), (.172, 1.16), (.13, 1.23), (.02, 1.25)], folds=22, amp=.010).ell((0, .02, 1.0), (.185, .175, .11), op="s", k=.02)
    G.append(a)
    G.append(Group("#c8452f", h=.0095, bone="head", kind="toon.hat4x").torus((0, .022, 1.115), .178, .019))
    # beards and spectacles
    a = Group("#e8e2da", "#b8b0a8", h=.0095, bone="head", kind="toon.beard1")
    a.ell((0, -.105, .835), (.105, .062, .045)).ell((0, -.13, .868), (.045, .05, .018), op="s", k=.01)
    for i in range(7):
        x = (i - 3) * .032
        a.tube([(x, -.135 + abs(x) * .3, .84), (x * 1.1, -.155 + abs(x) * .3, .79), (x * .8, -.150, .76 - .03 * math.cos(x * 14))], [.026, .024, .004], n=5, k=.012)
    G.append(a)
    b = Group("#e8e2da", "#b8b0a8", h=.0105, bone="head", kind="toon.beard2")
    b.ell((0, -.105, .835), (.108, .062, .048)).ell((0, -.13, .870), (.045, .05, .018), op="s", k=.01)
    for i in range(9):
        x = (i - 4) * .026
        b.tube([(x, -.135 + abs(x) * .3, .84), (x * 1.25, -.175 + abs(x) * .25, .72), (x * .7 + .012 * math.sin(i * 2), -.165, .545 + abs(i - 4) * .032)], [.028, .034, .005], n=7, k=.014)
    for s in (1, -1):
        b.tube([(.008 * s, -.160, .853), (.05 * s, -.165, .842), (.085 * s, -.145, .80)], [.014, .018, .004], n=6, k=.008)
        a.tube([(.008 * s, -.160, .853), (.045 * s, -.160, .846), (.075 * s, -.145, .828)], [.012, .015, .004], n=6, k=.008)
    G.append(b)
    g = Group("#e8b84a", h=.005, bone="head", kind="shiny.specs1")
    for s in (1, -1):
        g.torus((.066 * s, -.170, .918), .044, .0055, (90, 0, 14 * s)).cap((.108 * s, -.150, .925), (.170 * s, -.02, .935), .0055)
    g.tube([(-.024, -.176, .925), (0, -.182, .932), (.024, -.176, .925)], [.0055, .0055, .0055], n=5)
    G.append(g)
    return G


def staff():
    g = Group("#8a5a34", "#5a3820", h=.009)
    g.tube([(0, 0, -.62), (.012, 0, -.2), (-.010, .004, .25), (.012, 0, .52)], [.017, .020, .021, .026], n=14)
    for i in range(3):
        a = i * 2.094
        x, y = math.cos(a), math.sin(a)
        g.tube([(.012, 0, .50), (.012 + x * .07, y * .07, .58), (.012 + x * .085, y * .085, .68), (.012 + x * .035, y * .035, .775)], [.022, .018, .015, .005], n=9, k=.02)
    w = Group("#f2c14e", kind="shiny", h=.007)
    for z in (.43, .455, .48):
        w.torus((.011, 0, z), .026, .008)
    c = Group("#ffffff", kind="crystal", h=.009).rock((.012, 0, .665), (.043, .043, .068), seed=3, cuts=12, depth=.62)
    build("staff", [g, w, c])


def gloop():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .15)), "top": ("body", (0, 0, .5)), "tip": ("top", (0, .02, .78))}
    b = Group("#7fe86a", "#2fa05e", kind="jelly", h=.026)
    b.ell((0, 0, .30), (.42, .40, .31), bone="body").ell((0, 0, .07), (.49, .47, .09), bone="root", k=.14)
    b.ell((0, .01, .55), (.24, .23, .2), bone="top", k=.18).tube([(0, .01, .68), (.03, .03, .82), (.10, .05, .88)], [.1, .05, .02], n=6, bone="tip", k=.1)
    for a, r in ((.4, .1), (1.7, .13), (2.9, .09), (4.1, .12), (5.3, .11)):
        b.ell((math.cos(a) * .47, math.sin(a) * .45, .045), (r, r, .055), bone="root", k=.07)
    eye = Group("#ffffff", h=.014, bone="body")
    p = Group("#1c1230", h=.011, bone="body")
    gl = Group("#ffffff", kind="glow", h=.008, bone="body")
    for s in (1, -1):
        eye.ell((.145 * s, -.345, .40), (.082, .055, .10), (0, 0, 20 * s))
        p.ell((.135 * s, -.387, .395), (.045, .024, .062), (0, 0, 20 * s))
        gl.ell((.135 * s + .015, -.41, .422), (.015, .01, .018))
    m = Group("#1f5a3c", h=.010, bone="body").tube([(-.10, -.385, .245), (0, -.408, .215), (.10, -.385, .245)], [.008, .022, .008], n=8)
    lf = Group("#5fbf3a", h=.012, bone="tip").ell((.17, .05, .935), (.085, .035, .012), (0, -25, 10)).ell((.05, .05, .95), (.075, .035, .012), (0, 35, -10))
    build("gloop", [b, eye, p, gl, m, lf], B)


def shroom():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .25)), "cap": ("body", (0, 0, .78))}
    for s, n in sides():
        B["leg" + n] = ("body", (.14 * s, 0, .25))
        B["arm" + n] = ("body", (.24 * s, 0, .55))
        B["hand" + n] = ("arm" + n, (.40 * s, -.03, .32))
    b = Group("#f3dfbd", "#c9a77c", h=.02)
    b.lathe((0, 0, 0), [(.20, .16), (.29, .28), (.30, .42), (.23, .62), (.19, .86)], bone="body", k=.05)
    for s, n in sides():
        b.cap((.14 * s, 0, .26), (.15 * s, 0, .09), .085, .08, bone="leg" + n, k=.05).ell((.155 * s, -.045, .06), (.1, .14, .062), bone="leg" + n, k=.05)
        b.cap((.23 * s, 0, .56), (.40 * s, -.03, .34), .07, .062, bone="arm" + n, k=.05).ell((.42 * s, -.04, .28), (.10, .10, .11), bone="hand" + n, k=.05)
    c = Group("#e0453f", "#9c2440", h=.024, bone="cap")
    c.lathe((0, 0, 0), [(.50, .76), (.58, .80), (.56, .92), (.45, 1.08), (.25, 1.20), (.02, 1.25)], folds=5, amp=.06)
    c.ell((0, 0, .70), (.46, .46, .14), op="s", k=.05)
    gi = Group("#ffd9a8", "#d99a72", h=.02, bone="cap").lathe((0, 0, 0), [(.20, .72), (.50, .80), (.40, .86)], folds=26, amp=.05)
    sp = Group("#fff4d8", h=.016, bone="cap")
    for a, z, r in ((-1.5, .99, .085), (-.4, 1.05, .10), (.8, .94, .08), (2.0, 1.03, .11), (3.3, .92, .08), (4.0, 1.12, .07), (-1.0, 1.19, .06), (5.35, .87, .065)):
        rr = np.interp(z, [.8, .92, 1.08, 1.2, 1.25], [.58, .56, .45, .25, .02])
        el = math.degrees(math.atan2(z - .72, rr))
        sp.ell((math.cos(a) * rr, math.sin(a) * rr, z), (r, r, .032), (0, 90 - el, math.degrees(a)))
    e = Group("#2a1626", h=.011, bone="body")
    g = Group("#ffffff", kind="glow", h=.008, bone="body")
    br = Group("#7a5236", h=.011, bone="body")
    for s in (1, -1):
        e.ell((.095 * s, -.225, .575), (.036, .022, .052), (0, 0, 15 * s))
        g.ell((.095 * s + .012, -.247, .595), (.012, .008, .014))
        br.tube([(.045 * s, -.245, .635), (.10 * s, -.235, .665), (.155 * s, -.195, .672)], [.014, .018, .010], n=5)
    e.ell((0, -.262, .47), (.062, .022, .028))
    build("shroom", [b, c, gi, sp, e, g, br], B)


def golem():
    B = {"root": (None, (0, 0, 0)), "hips": ("root", (0, 0, .95)), "chest": ("hips", (0, 0, 1.25)), "head": ("chest", (0, -.12, 1.98))}
    for s, n in sides():
        B["arm" + n] = ("chest", (.72 * s, 0, 1.75))
        B["fore" + n] = ("arm" + n, (.95 * s, 0, 1.18))
        B["leg" + n] = ("hips", (.32 * s, 0, .85))
        B["shin" + n] = ("leg" + n, (.36 * s, 0, .45))
    r = Group("#9a98a6", "#63607a", h=.045)
    r.rock((0, .03, 1.55), (.66, .50, .55), 1, bone="chest", k=.02).rock((0, .02, 1.02), (.42, .36, .30), 2, bone="hips", k=.02)
    r.rock((0, -.16, 2.10), (.30, .29, .27), 5, bone="head", k=.01).rock((0, -.36, 2.18), (.27, .11, .07), 6, bone="head", k=.02)
    for s, n in sides():
        r.rock((.74 * s, 0, 1.78), (.32, .31, .31), 7 + s, bone="arm" + n, k=.01).rock((.88 * s, 0, 1.42), (.20, .20, .28), 11 + s, bone="arm" + n, k=.02)
        r.rock((.98 * s, -.05, .98), (.29, .28, .36), 14 + s, bone="fore" + n, k=.01).rock((1.0 * s, -.14, .62), (.27, .27, .20), 17 + s, bone="fore" + n, k=.02)
        r.rock((.33 * s, 0, .68), (.23, .23, .28), 20 + s, bone="leg" + n, k=.01).rock((.37 * s, -.05, .24), (.30, .34, .27), 23 + s, bone="shin" + n, k=.01)
    ms = Group("#7cc24a", "#4a8a3a", h=.04)
    ms.ell((0, .10, 2.03), (.56, .40, .13), bone="chest").ell((0, -.08, 2.34), (.27, .25, .09), bone="head")
    for s, n in sides():
        ms.ell((.77 * s, .02, 2.04), (.28, .28, .10), bone="arm" + n)
        for i in range(3):
            ms.cap((.60 * s + .16 * i * s, -.24, 2.0), (.62 * s + .16 * i * s, -.29, 1.80 - .05 * (i % 2)), .045, .015, bone="arm" + n, k=.05)
    gl = Group("#ffe08a", "#ff9a2e", kind="glow", h=.026)
    gl.rock((0, -.45, 1.55), (.17, .10, .20), 31, bone="chest")
    for s in (1, -1):
        gl.ell((.115 * s, -.425, 2.085), (.06, .03, .042), (0, 15 * s, 0), bone="head")
        gl.tube([(.17 * s, -.47, 1.62), (.30 * s, -.43, 1.72), (.36 * s, -.40, 1.65), (.47 * s, -.33, 1.76)], [.022, .016, .016, .006], n=8, bone="chest")
    cr = Group("#8ff0ff", "#4a9cff", kind="crystal", h=.035, bone="chest")
    for x, y, z, l, ex, ey in ((-.25, .42, 1.90, .42, -38, -18), (.12, .48, 1.85, .55, -42, 8), (.38, .38, 1.85, .34, -34, 30)):
        cr.rock((x, y + .1, z + .15), (.10, .10, l), int(l * 100), cuts=9, depth=.5, k=.01)
    build("golem", [r, ms, gl, cr], B)


def skeleton():
    B = {"root": (None, (0, 0, 0)), "hips": ("root", (0, 0, .55)), "chest": ("hips", (0, 0, .75)), "head": ("chest", (0, 0, 1.08)), "jaw": ("head", (0, -.03, 1.12))}
    for s, n in sides():
        B["arm" + n] = ("chest", (.17 * s, 0, .99))
        B["fore" + n] = ("arm" + n, (.27 * s, 0, .76))
        B["leg" + n] = ("hips", (.08 * s, 0, .53))
        B["shin" + n] = ("leg" + n, (.09 * s, 0, .30))
    b = Group("#f4ecd4", "#cbb994", h=.0135)
    b.ell((0, .01, 1.26), (.165, .175, .15), bone="head").ell((0, -.075, 1.17), (.105, .085, .065), bone="head", k=.05)
    for s in (1, -1):
        b.ell((.065 * s, -.155, 1.245), (.05, .06, .055), bone="head", op="s", k=.02)
    b.ell((0, -.175, 1.175), (.018, .03, .026), bone="head", op="s", k=.01)
    b.ell((0, -.07, 1.085), (.085, .078, .032), bone="jaw", k=.004)
    b.tube([(0, .04, .55), (0, .055, .72), (0, .04, .90), (0, .015, 1.10)], [.03, .027, .027, .027], n=9, bone="chest", k=.01)
    for i, z in enumerate((.97, .90, .83)):
        w = (.155, .165, .14)[i]
        for s in (1, -1):
            b.tube([(0, .055, z + .03), (w * .8 * s, .055, z + .015), (w * s, -.02, z - .02), (w * .62 * s, -.098, z - .045), (.012 * s, -.112, z - .035)], [.018, .019, .019, .018, .016], n=9, bone="chest", k=.008)
    b.cap((0, -.112, .95), (0, -.108, .79), .018, bone="chest").ell((0, .01, .56), (.125, .07, .055), bone="hips", k=.03)
    for s, n in sides():
        b.cap((.03 * s, 0, 1.005), (.17 * s, 0, 1.0), .021, bone="chest", k=.01)
        b.cap((.18 * s, 0, .98), (.27 * s, 0, .77), .025, .021, bone="arm" + n, k=.008).ell((.18 * s, 0, .985), .036, bone="arm" + n, k=.01).ell((.27 * s, 0, .765), .033, bone="arm" + n, k=.01)
        b.cap((.27 * s, 0, .75), (.33 * s, -.04, .55), .021, .02, bone="fore" + n, k=.008).ell((.335 * s, -.05, .52), (.035, .035, .04), bone="fore" + n, k=.01)
        for i in range(3):
            b.cap((.335 * s + (i - 1) * .022, -.055, .50), (.345 * s + (i - 1) * .026, -.075, .44), .012, .008, bone="fore" + n, k=.004)
        b.cap((.085 * s, 0, .53), (.09 * s, 0, .31), .029, .024, bone="leg" + n, k=.01).ell((.09 * s, -.005, .30), .038, bone="leg" + n, k=.01)
        b.cap((.09 * s, 0, .29), (.09 * s, .01, .07), .024, .022, bone="shin" + n, k=.01).ell((.09 * s, -.045, .032), (.042, .088, .03), bone="shin" + n, k=.02)
    g = Group("#b0ffe0", "#3affb0", kind="glow", h=.011, bone="head")
    for s in (1, -1):
        g.ell((.065 * s, -.128, 1.245), (.022, .02, .024))
    c = Group("#4a3a66", "#2c2342", h=.017)
    c.lathe((0, .015, 0), [(.235, .92), (.20, 1.0), (.115, 1.10)], folds=7, amp=.10, bone="chest", wall=.03)
    for i in range(7):
        x = (i - 3) * .055
        c.tube([(x, .115, 1.04), (x * 1.3, .15, .82), (x * 1.5, .175 + .02 * (i % 2), .56 + .05 * (i % 3))], [.032, .034, .014], n=7, bone="chest", k=.035, flat=(1, 1.4, 1))
    lo = Group("#6b3f23", h=.015, bone="hips").lathe((0, .0, 0), [(.15, .43), (.135, .57)], folds=6, amp=.14, wall=.025, sq=(1, .8))
    build("skeleton", [b, g, c, lo], B)


def wraith():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .9)), "tail1": ("body", (0, .05, .62)), "tail2": ("tail1", (0, .15, .30)), "head": ("body", (0, -.03, 1.38))}
    for s, n in sides():
        B["arm" + n] = ("body", (.22 * s, 0, 1.2))
        B["fore" + n] = ("arm" + n, (.42 * s, -.12, .98))
    c = Group("#3e3566", "#7a5ad0", h=.024, grad=(.0, .9))
    c.lathe((0, 0, 0), [(.30, .60), (.31, .8), (.28, 1.05), (.22, 1.25), (.10, 1.38)], folds=8, amp=.10, sq=(1, .85), bone="body")
    c.lathe((0, .04, 0), [(.20, .32), (.27, .48), (.31, .66)], folds=8, amp=.18, sq=(1, .85), bone="tail1", k=.04)
    for i in range(6):
        a = i * 1.047
        x, y = math.cos(a) * .17, math.sin(a) * .15
        c.tube([(x, .05 + y, .40), (x * 1.25, .12 + y, .22), (x * .9 + .05, .22 + y, .02 + .07 * (i % 3))], [.085, .055, .008], n=7, bone="tail2", k=.05)
    c.ell((0, 0, 1.50), (.215, .225, .235), bone="head", k=.06).tube([(0, .08, 1.62), (0, .22, 1.72), (.02, .36, 1.66)], [.14, .08, .015], n=6, bone="head", k=.07)
    c.ell((0, -.17, 1.47), (.145, .14, .17), bone="head", op="s", k=.03)
    for s, n in sides():
        c.cap((.18 * s, 0, 1.22), (.42 * s, -.12, .99), .095, .10, bone="arm" + n, k=.06)
        c.tube([(.42 * s, -.12, .99), (.50 * s, -.24, .97), (.54 * s, -.34, .96)], [.10, .12, .13], n=4, bone="fore" + n, k=.05)
        c.tube([(.54 * s, -.30, .88), (.54 * s, -.28, .74), (.52 * s, -.24, .62)], [.08, .05, .01], n=5, bone="fore" + n, k=.05)
        c.ell((.553 * s, -.40, .965), (.09, .08, .09), bone="fore" + n, op="s", k=.02)
    f = Group("#120c22", h=.02, bone="head").ell((0, -.06, 1.47), (.165, .13, .18))
    g = Group("#ffffff", "#a8fff0", kind="glow", h=.012, bone="head")
    for s in (1, -1):
        g.ell((.063 * s, -.185, 1.50), (.034, .018, .024), (0, 22 * s, 0))
    h = Group("#d8d0f0", "#8a80b8", h=.014)
    for s, n in sides():
        h.ell((.56 * s, -.40, .945), (.05, .055, .035), bone="fore" + n)
        for i in range(4):
            h.tube([(.525 * s + i * .024 * s, -.43, .945), (.52 * s + i * .029 * s, -.51, .955), (.52 * s + i * .032 * s, -.57, .905)], [.018, .015, .005], n=4, bone="fore" + n, k=.01)
    ch = Group("#c9d2e0", kind="shiny", h=.014, bone="body").torus((0, 0, 1.30), .17, .022, sq=(1, .9, 1)).ell((0, -.19, 1.22), (.045, .025, .055))
    build("wraith", [c, f, g, h, ch], B)


def imp():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .5)), "tail": ("body", (0, .2, .42))}
    for s, n in sides():
        B["wing" + n] = ("body", (.14 * s, .12, .66))
        B["tip" + n] = ("wing" + n, (.50 * s, .18, .88))
        B["leg" + n] = ("body", (.10 * s, 0, .34))
    b = Group("#e2542e", "#8e2436", h=.018)
    b.ell((0, 0, .56), (.27, .25, .26), bone="body").ell((0, -.05, .43), (.21, .19, .15), bone="body", col="#f7a35c", k=.05)
    for s, n in sides():
        b.tube([(.17 * s, .0, .72), (.30 * s, .02, .84), (.33 * s, .03, .97)], [.07, .05, .008], n=6, bone="body", k=.04)
        b.cap((.10 * s, 0, .34), (.12 * s, -.03, .19), .05, .038, bone="leg" + n, k=.03).ell((.125 * s, -.07, .165), (.05, .075, .035), bone="leg" + n, k=.03)
    b.tube([(0, .20, .45), (0, .36, .36), (.03, .50, .45), (.02, .56, .60)], [.05, .032, .024, .016], n=10, bone="tail", k=.04)
    h = Group("#f6e2b8", "#6a3a2a", h=.013, bone="body")
    for s in (1, -1):
        h.tube([(.10 * s, -.05, .79), (.15 * s, -.06, .91), (.11 * s, -.12, 1.01)], [.042, .030, .004], n=6)
        h.cap((.055 * s, -.235, .455), (.058 * s, -.258, .40), .016, .003)
    w = Group("#b03350", "#5a1c46", h=.017)
    for s, n in sides():
        w.tube([(.12 * s, .13, .64), (.32 * s, .17, .86), (.50 * s, .18, .90)], [.032, .028, .024], n=5, bone="wing" + n, k=.02)
        w.tube([(.50 * s, .18, .90), (.70 * s, .20, .96), (.86 * s, .22, .90)], [.024, .018, .005], n=5, bone="tip" + n, k=.02)
        for i, (x, z, bn) in enumerate(((.26, .46, "wing"), (.46, .42, "wing"), (.64, .50, "tip"), (.78, .66, "tip"))):
            sx = (.20, .40, .55, .70)[i]
            w.tube([(sx * s, .165, .80 + .03 * i), ((sx + x) / 2 * s, .175, .68), (x * s, .18, z)], [.085, .075, .012], n=6, bone=bn + n, k=.05, flat=(1, 4.5, 1))
    e = Group("#fff2a0", "#ffc02e", kind="glow", h=.011, bone="body")
    p = Group("#2a0c18", h=.009, bone="body")
    for s in (1, -1):
        e.ell((.095 * s, -.222, .615), (.056, .032, .050), (0, 22 * s, 18 * s))
        p.ell((.088 * s, -.251, .612), (.014, .010, .034))
    p.tube([(-.10, -.225, .49), (0, -.252, .465), (.10, -.225, .49)], [.006, .016, .006], n=8)
    f = Group("#ffd75a", "#ff7a1e", kind="glow", h=.014, bone="tail").tube([(.02, .56, .58), (.01, .58, .68), (.05, .60, .78)], [.045, .055, .004], n=6)
    build("imp", [b, h, w, e, p, f], B)


def chicken():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .28)), "head": ("body", (0, -.12, .44))}
    for s, n in sides():
        B["wing" + n] = ("body", (.13 * s, 0, .34))
        B["leg" + n] = ("body", (.06 * s, 0, .17))
    b = Group("#fffaf0", "#e8d4b8", h=.012)
    b.ell((0, .02, .29), (.155, .20, .15), bone="body").tube([(0, -.10, .34), (0, -.14, .44), (0, -.14, .52)], [.10, .075, .078], n=5, bone="head", k=.05)
    for i in range(5):
        b.tube([(0, .16, .33), ((i - 2) * .035, .25, .40 + .02 * (2 - abs(i - 2))), ((i - 2) * .06, .30, .47 + .03 * (2 - abs(i - 2)))], [.05, .035, .010], n=5, bone="body", k=.03)
    for s, n in sides():
        b.ell((.145 * s, .03, .30), (.035, .13, .085), (12, 0, 0), bone="wing" + n, k=.012).ell((.15 * s, .13, .27), (.025, .07, .04), (20, 0, 0), bone="wing" + n, k=.02)
    r = Group("#e23a3a", h=.009, bone="head")
    for i in range(3):
        r.ell((0, -.18 + i * .045, .602 + (.012 if i == 1 else 0)), (.014, .028, .032), k=.02)
    r.ell((0, -.215, .455), (.016, .018, .032))
    o = Group("#f5a02e", h=.008)
    o.tube([(0, -.205, .515), (0, -.245, .508), (0, -.272, .493)], [.026, .016, .003], n=4, bone="head")
    for s, n in sides():
        o.cap((.06 * s, 0, .17), (.06 * s, -.005, .025), .013, bone="leg" + n)
        for a in (-35, 0, 35):
            o.cap((.06 * s, -.005, .016), (.06 * s + math.sin(math.radians(a)) * .06, -.005 - math.cos(math.radians(a)) * .06, .012), .012, .008, bone="leg" + n)
    e = Group("#1b1430", h=.006, bone="head")
    for s in (1, -1):
        e.ell((.060 * s, -.185, .530), (.013, .013, .017))
    build("chicken", [b, r, o, e], B)


def dragon():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, 1.25)), "neck1": ("body", (0, -.75, 1.45)), "neck2": ("neck1", (0, -1.25, 1.95)), "head": ("neck2", (0, -1.5, 2.45)), "jaw": ("head", (0, -1.62, 2.38)),
         "tail1": ("body", (0, .85, 1.2)), "tail2": ("tail1", (0, 1.7, 1.0)), "tail3": ("tail2", (0, 2.5, .95))}
    for s, n in sides():
        B["wing" + n] = ("body", (.35 * s, -.25, 1.75))
        B["tip" + n] = ("wing" + n, (1.65 * s, -.35, 2.55))
        B["fleg" + n] = ("body", (.42 * s, -.5, 1.1))
        B["fshin" + n] = ("fleg" + n, (.50 * s, -.45, .55))
        B["leg" + n] = ("body", (.42 * s, .6, 1.1))
        B["shin" + n] = ("leg" + n, (.55 * s, .75, .55))
    b = Group("#d8432f", "#7a1e3c", h=.05, grad=(.1, 2.3))
    b.ell((0, -.25, 1.32), (.56, .72, .58), bone="body").ell((0, .5, 1.22), (.44, .62, .44), bone="body", k=.2)
    b.tube([(0, -.72, 1.5), (0, -1.1, 1.72), (0, -1.28, 2.0)], [.38, .30, .24], n=5, bone="neck1", k=.15)
    b.tube([(0, -1.28, 2.0), (0, -1.36, 2.28), (0, -1.5, 2.48)], [.24, .21, .22], n=5, bone="neck2", k=.1)
    b.ell((0, -1.56, 2.54), (.25, .30, .21), bone="head", k=.1).tube([(0, -1.68, 2.53), (0, -1.95, 2.47), (0, -2.14, 2.44)], [.19, .145, .125], n=5, bone="head", k=.08)
    b.tube([(0, -1.62, 2.38), (0, -1.88, 2.29), (0, -2.08, 2.28)], [.14, .10, .075], n=5, bone="jaw", k=.015)
    b.tube([(0, .9, 1.2), (0, 1.4, 1.05), (.05, 1.75, 1.0)], [.32, .22, .17], n=5, bone="tail1", k=.15).tube([(.05, 1.75, 1.0), (.1, 2.15, .95), (.05, 2.55, .95)], [.17, .13, .09], n=5, bone="tail2", k=.05)
    b.tube([(.05, 2.55, .95), (-.05, 2.95, 1.0), (-.1, 3.25, 1.12)], [.09, .06, .03], n=5, bone="tail3", k=.04)
    for s, n in sides():
        b.cap((.40 * s, -.5, 1.15), (.50 * s, -.45, .58), .22, .13, bone="fleg" + n, k=.12).cap((.50 * s, -.45, .58), (.50 * s, -.52, .14), .13, .10, bone="fshin" + n, k=.05).ell((.50 * s, -.62, .08), (.16, .22, .09), bone="fshin" + n, k=.08)
        b.ell((.40 * s, .62, 1.05), (.24, .36, .38), bone="leg" + n, k=.12).cap((.50 * s, .60, .85), (.55 * s, .78, .5), .19, .12, bone="leg" + n, k=.1).cap((.55 * s, .78, .5), (.55 * s, .62, .14), .12, .10, bone="shin" + n, k=.05).ell((.55 * s, .50, .08), (.16, .24, .09), bone="shin" + n, k=.08)
        b.ell((.13 * s, -1.70, 2.66), (.07, .12, .06), (0, 25 * s, 0), bone="head", k=.04).ell((.07 * s, -2.14, 2.53), (.05, .06, .045), bone="head", k=.04)
    be = Group("#ffd58a", "#e89a4a", h=.045)
    be.ell((0, -.35, 1.12), (.42, .62, .48), bone="body").ell((0, .35, 1.02), (.33, .60, .32), bone="body", k=.15)
    for i in range(6):
        t = i / 5
        p = spline([(0, -.80, 1.32), (0, -1.22, 1.62), (0, -1.42, 2.0), (0, -1.55, 2.28)], 5)[i]
        be.ell(p, (.22 - .06 * t, .16, .13), (40 + 30 * t, 0, 0), bone="neck1" if t < .55 else "neck2", k=.03)
    w = Group("#f2803a", "#8e2446", h=.045)
    arm = Group("#a82a3a", h=.04)
    for s, n in sides():
        arm.tube([(.30 * s, -.25, 1.7), (.85 * s, -.40, 2.35), (1.65 * s, -.35, 2.60)], [.15, .11, .09], n=7, bone="wing" + n)
        arm.tube([(1.65 * s, -.35, 2.60), (2.6 * s, -.15, 2.72), (3.5 * s, .25, 2.40)], [.09, .06, .015], n=7, bone="tip" + n, k=.05)
        ends = [(.75, .95, 1.75, "wing"), (1.45, 1.35, 1.95, "wing"), (2.15, 1.30, 2.10, "tip"), (2.90, .95, 2.20, "tip")]
        sts = [(.55, -.30, 2.05), (1.25, -.36, 2.52), (1.75, -.33, 2.62), (2.45, -.18, 2.68)]
        for (ex, ey, ez, bn), (sx, sy, sz) in zip(ends, sts):
            arm.tube([(sx * s, sy, sz), ((sx + ex) / 2 * s, (sy + ey) / 2, (sz + ez) / 2 + .08), (ex * s, ey, ez)], [.045, .03, .01], n=5, bone=bn + n, k=.02)
        for j in range(4):
            a, c = sts[j], ends[j]
            a2, c2 = (sts[j + 1], ends[j + 1]) if j < 3 else ((3.1, .05, 2.55), (3.45, .28, 2.40))
            for u in np.linspace(0, 1, 5):
                p0 = [(a[i] * (1 - u) + a2[i] * u) for i in range(3)]
                p1 = [(c[i] * (1 - u) + c2[i] * u) for i in range(3)]
                dip = 1 - .32 * math.sin(u * math.pi)
                p1 = [p0[i] + (p1[i] - p0[i]) * dip for i in range(3)]
                w.tube([(p0[0] * s, p0[1], p0[2]), ((p0[0] + p1[0]) / 2 * s, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2 + .05), (p1[0] * s, p1[1], p1[2])], [.12, .12, .10], n=4, bone=(c[3] if u < .5 or j == 3 else c2[3] if len(c2) > 3 else c[3]) + n, k=.12, flat=(1, 1, 3.4))
    h = Group("#fbe6c0", "#8a5a4a", h=.026)
    for s, n in sides():
        h.tube([(.13 * s, -1.45, 2.68), (.22 * s, -1.18, 2.86), (.20 * s, -.92, 3.02)], [.07, .05, .008], n=7, bone="head").tube([(.19 * s, -1.48, 2.50), (.32 * s, -1.30, 2.52), (.36 * s, -1.14, 2.60)], [.045, .03, .006], n=5, bone="head")
        for i in range(4):
            h.cap((.11 * s - .012 * i * s, -1.86 - i * .085, 2.375), (.11 * s - .012 * i * s, -1.87 - i * .085, 2.29), .024, .004, bone="head")
        for dx in (-.09, 0, .09):
            h.cap((.50 * s + dx, -.78, .07), (.50 * s + dx, -.90, .03), .04, .008, bone="fshin" + n).cap((.55 * s + dx, .30, .07), (.55 * s + dx, .18, .03), .04, .008, bone="shin" + n)
    sp = [(-1.30, 2.55, "neck2"), (-1.12, 2.28, "neck2"), (-.98, 2.02, "neck1"), (-.72, 1.90, "body"), (-.4, 1.93, "body"), (0, 1.88, "body"), (.4, 1.72, "body"), (.8, 1.55, "body"), (1.15, 1.35, "tail1"), (1.5, 1.24, "tail1"), (1.9, 1.13, "tail2"), (2.3, 1.06, "tail2")]
    for y, z, bn in sp:
        sz = .16 if -.8 < y < .6 else .11
        h.tube([(0, y, z - .06), (0, y + .06, z + sz * .7), (0, y + .16, z + sz * 1.3)], [sz * .55, sz * .33, .008], n=4, bone=bn)
    e = Group("#fff6a0", "#ffb020", kind="glow", h=.018, bone="head")
    pp = Group("#200a14", h=.013, bone="head")
    for s in (1, -1):
        e.ell((.178 * s, -1.735, 2.61), (.035, .065, .045), (15, 0, -12 * s))
        pp.ell((.207 * s, -1.745, 2.61), (.014, .014, .038))
    build("dragon", [b, be, w, arm, h, e, pp], B)


def toad():
    """Mogwort, the travelling toad merchant."""
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .35)), "head": ("body", (0, -.02, .78))}
    for s, n in sides():
        B["arm" + n] = ("body", (.28 * s, 0, .66))
        B["hand" + n] = ("arm" + n, (.38 * s, -.17, .47))
    b = Group("#8cb84a", "#e8dc98", h=.018, grad=(.62, .98))
    b.ell((0, -.02, .90), (.30, .26, .18), bone="head").ell((0, -.10, .82), (.29, .20, .12), bone="head", k=.06)
    for s, n in sides():
        b.ell((.17 * s, -.03, 1.05), (.095, .09, .095), bone="head", k=.05)
        b.cap((.26 * s, 0, .66), (.38 * s, -.17, .48), .07, .05, bone="arm" + n, k=.04).ell((.39 * s, -.21, .455), (.06, .065, .045), bone="hand" + n, k=.03)
        for i in range(3):
            b.cap((.39 * s, -.23, .45), (.35 * s + i * .045 * s, -.31, .435), .020, .024, bone="hand" + n, k=.01)
        b.ell((.17 * s, -.18, .045), (.12, .20, .045), (0, 0, 18 * s), bone="root", k=.03)
    for x, y, z in ((.10, .16, .98), (-.12, .18, .94), (0, .2, .88), (-.22, .1, .97), (.24, .1, .90)):
        b.ell((x, y, z), .035, bone="head", k=.02, col="#6d9a3a")
    m = Group("#5a3a2a", h=.011, bone="head").tube([(-.265, -.17, .885), (-.14, -.285, .845), (0, -.312, .835), (.14, -.285, .845), (.265, -.17, .885)], [.004, .011, .012, .011, .004], n=14)
    e, p, g = Group("#ffe27a", h=.012, bone="head"), Group("#1c1428", h=.010, bone="head"), Group("#ffffff", kind="glow", h=.007, bone="head")
    for s in (1, -1):
        e.ell((.18 * s, -.09, 1.055), (.066, .046, .066), (0, 0, 15 * s))
        p.ell((.185 * s, -.128, 1.05), (.046, .014, .020), (0, 0, 15 * s))
        g.ell((.185 * s + .018, -.141, 1.063), (.010, .007, .010))
    c = Group("#a8432f", "#6a2430", h=.021)
    c.lathe((0, .02, 0), [(.40, .05), (.38, .2), (.34, .45), (.27, .66), (.18, .78)], folds=9, amp=.07, bone="body")
    t = Group("#f2c14e", h=.014, bone="body").lathe((0, .02, 0), [(.408, .045), (.40, .085)], folds=9, amp=.07, wall=.022).torus((0, 0, .765), .19, .034)
    h = Group("#3a4a7a", "#26305a", h=.018, bone="head")
    h.lathe((0, .02, 0), [(.24, 1.09), (.235, 1.105), (.15, 1.13), (.135, 1.16), (.15, 1.36), (.14, 1.39)], e=(0, 0, 0))
    hb = Group("#f2c14e", h=.012, bone="head").torus((0, .02, 1.16), .142, .018)
    pk = Group("#b88a52", "#7a5230", h=.026, bone="body").box((0, .40, .62), (.30, .15, .36), .08).cap((-.34, .40, 1.03), (.34, .40, 1.03), .09, col="#6a9a8a")
    v = Group("#ff7ac8", "#7a4cff", kind="glow", h=.013, bone="body").ell((-.36, .34, .55), (.06, .06, .075)).ell((.36, .34, .72), (.05, .05, .065), col="#5affc0")
    build("toad", [b, m, e, p, g, c, t, h, hb, pk, v], B)


# ------------------------------------------------------------ wildlife
def eyes(p, r=.02, bone="head", glint=True, col="#1b1430"):
    e, g = Group(col, h=r * .42, bone=bone), Group("#ffffff", kind="glow", h=r * .26, bone=bone)
    for s in (1, -1):
        e.ell((p[0] * s, p[1], p[2]), (r * .8, r, r * 1.15))
        g.ell((p[0] * s + r * .35 * s, p[1] - r * .75, p[2] + r * .5), (r * .30,) * 3)
    return [e, g] if glint else [e]


def beast(name, C, body, neck, head, legs, tail, extra, h=.022, belly=None, sock=None):
    """Four legs, one spine. body=(z, half length, radius); neck/head points; legs=(x, front y, back y, thickness)."""
    z, L, R = body
    x, fy, by, th = legs
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, z)), "neck": ("body", neck[0]), "head": ("neck", head[0]), "tail": ("body", tail[0])}
    for s, n in sides():
        B["legF" + n] = ("body", (x * s, fy, z - R * .2))
        B["shinF" + n] = ("legF" + n, (x * s, fy, z * .5))
        B["legB" + n] = ("body", (x * s, by, z - R * .1))
        B["shinB" + n] = ("legB" + n, (x * s, by + z * .10, z * .5))
        B["ear" + n] = ("head", (head[1][0] * s, head[1][1], head[1][2]))
    g = Group(C[0], C[1], h=h, bone="body")
    g.ell((0, -L * .42, z), (R * .98, L * .62, R * 1.05)).ell((0, L * .42, z + R * .04), (R * .94, L * .62, R), k=.1)
    g.tube(neck, [R * .80, R * .58, R * .52], n=6, bone="neck", k=.10)
    for s, n in sides():
        g.ell((x * s * .95, fy + .02, z - R * .22), (R * .42, R * .52, R * .70), bone="legF" + n, k=.06)
        g.tube([(x * s, fy, z - R * .5), (x * s, fy - .01, z * .5)], [th * 1.5, th], n=1, bone="legF" + n, k=.05).cap((x * s, fy - .01, z * .5), (x * s, fy, .03), th, th * .8, bone="shinF" + n, k=.03)
        g.ell((x * s * .92, by, z - R * .05), (R * .50, R * .70, R * .85), bone="legB" + n, k=.06)
        g.tube([(x * s, by + .01, z - R * .5), (x * s, by + z * .10, z * .5)], [th * 1.8, th], n=1, bone="legB" + n, k=.05).cap((x * s, by + z * .10, z * .5), (x * s, by + z * .05, .03), th, th * .8, bone="shinB" + n, k=.03)
    G = [g]
    if belly:
        b = Group(belly, h=h, bone="body").ell((0, 0, z - R * .42), (R * .72, L * .86, R * .66))
        G.append(b)
    if sock:
        k = Group(sock, h=max(.010, th * .4))
        for s, n in sides():
            k.ell((x * s, fy - .012, .035), (th * 1.05, th * 1.5, .042), bone="shinF" + n).ell((x * s, by + z * .05 - .012, .035), (th * 1.05, th * 1.5, .042), bone="shinB" + n)
        G.append(k)
    extra(G, g)
    build(name, G, B, 5200, 800)


def deer():
    def ex(G, g):
        g.ell((0, -.66, 1.42), (.095, .13, .10), bone="head").tube([(0, -.70, 1.41), (0, -.83, 1.36), (0, -.90, 1.335)], [.082, .058, .045], n=5, bone="head", k=.05)
        for s, n in sides():
            g.tube([(.07 * s, -.60, 1.47), (.16 * s, -.57, 1.54), (.235 * s, -.55, 1.55)], [.030, .045, .006], n=5, flat=(1, 1.9, 1), bone="ear" + n)
        g.tube([(0, .44, 1.03), (0, .53, 1.06), (0, .56, 1.0)], [.05, .05, .02], n=4, bone="tail")
        w = Group("#fbeeda", h=.016).ell((0, -.915, 1.315), (.034, .02, .028), bone="head").ell((0, .545, 1.00), (.045, .03, .07), bone="tail").ell((0, -.33, 1.02), (.11, .12, .15), bone="neck")
        for i in range(12):
            y = -.20 + .045 * i
            t = math.radians(38 + 26 * math.sin(i * 2.4))
            w.ell((.200 * math.cos(t) * (1 if i % 2 else -1), y, .985 + .208 * math.sin(t)), (.024, .028, .024), bone="body")
        a = Group("#e8d2a4", "#b8925a", h=.0135, bone="head")
        for s in (1, -1):
            a.tube([(.05 * s, -.62, 1.50), (.10 * s, -.55, 1.66), (.22 * s, -.50, 1.82), (.24 * s, -.58, 2.0)], [.026, .023, .018, .005], n=9)
            a.tube([(.10 * s, -.55, 1.66), (.12 * s, -.66, 1.75), (.13 * s, -.70, 1.84)], [.018, .015, .004], n=5).tube([(.19 * s, -.51, 1.78), (.30 * s, -.52, 1.86), (.37 * s, -.56, 1.96)], [.018, .014, .004], n=5)
        G += [w, a, Group("#2a1c22", h=.011, bone="head").ell((0, -.935, 1.352), (.030, .022, .022))] + eyes((.078, -.72, 1.455), .024)
    beast("deer", ("#c98a50", "#9a5f38"), (.98, .46, .21), [(0, -.36, 1.05), (0, -.50, 1.22), (0, -.62, 1.38)], [(0, -.60, 1.38), (.07, -.60, 1.47)], (.115, -.34, .34, .030), [(0, .46, 1.05)], ex, h=.018, belly="#f0dcb8", sock="#3a2a2c")


def fox():
    def ex(G, g):
        g.ell((0, -.40, .52), (.105, .11, .095), bone="head").tube([(0, -.44, .50), (0, -.55, .475), (0, -.60, .465)], [.07, .042, .024], n=5, bone="head", k=.04)
        for s, n in sides():
            g.tube([(.065 * s, -.37, .58), (.085 * s, -.36, .66), (.092 * s, -.37, .71)], [.045, .030, .004], n=4, flat=(1, 1.6, 1), bone="ear" + n)
        g.tube([(0, .28, .38), (0, .42, .42), (0, .58, .50), (0, .68, .56)], [.05, .095, .095, .05], n=8, bone="tail")
        w = Group("#fff6e8", h=.011)
        w.ell((0, -.505, .455), (.052, .075, .035), bone="head").ell((0, .70, .575), (.052, .075, .052), (25, 0, 0), bone="tail").ell((0, -.27, .36), (.085, .07, .10), bone="neck")
        d = Group("#33222c", h=.009).ell((0, -.612, .474), (.018, .016, .015), bone="head")
        for s, n in sides():
            w.ell((.085 * s, -.43, .485), (.035, .06, .035), bone="head")
            d.ell((.094 * s, -.372, .695), (.020, .016, .032), bone="ear" + n)
        G += [w, d] + eyes((.062, -.482, .535), .017)
    beast("fox", ("#f0883a", "#c85a24"), (.38, .27, .115), [(0, -.20, .42), (0, -.29, .47), (0, -.36, .50)], [(0, -.34, .50), (.065, -.37, .58)], (.068, -.19, .20, .021), [(0, .27, .39)], ex, h=.0115, sock="#3a2630")


def wolf():
    def ex(G, g):
        g.ell((0, -.60, .93), (.135, .15, .125), bone="head").tube([(0, -.66, .905), (0, -.80, .875), (0, -.875, .865)], [.095, .062, .042], n=5, bone="head", k=.05)
        for i in range(9):   # a ruff of fur
            a = math.radians(-120 + i * 30)
            g.cap((math.sin(a) * .13, -.42, .82 + math.cos(a) * .13), (math.sin(a) * .22, -.33, .80 + math.cos(a) * .22), .055, .006, bone="neck", k=.03)
        for s, n in sides():
            g.tube([(.08 * s, -.56, 1.01), (.10 * s, -.55, 1.11), (.105 * s, -.56, 1.17)], [.055, .036, .004], n=4, flat=(1, 1.6, 1), bone="ear" + n)
        g.tube([(0, .46, .78), (0, .62, .72), (0, .78, .58), (0, .84, .50)], [.06, .095, .075, .01], n=8, bone="tail")
        w = Group("#e8ecf4", h=.015).ell((0, -.745, .845), (.066, .12, .045), bone="head").ell((0, -.36, .66), (.12, .12, .14), bone="neck")
        d = Group("#23202e", h=.012).ell((0, -.892, .878), (.028, .022, .022), bone="head")
        f = Group("#fffdf0", h=.008, bone="head")
        for s in (1, -1):
            f.cap((.036 * s, -.835, .845), (.036 * s, -.838, .800), .012, .002)
        ey = Group("#ffd23a", kind="glow", h=.008, bone="head")
        for s in (1, -1):
            ey.ell((.078 * s, -.725, .955), (.018, .014, .013), (0, 24 * s, 20 * s))
        G += [w, d, f, ey]
    beast("wolf", ("#6a7088", "#3e4460"), (.72, .44, .205), [(0, -.32, .80), (0, -.44, .87), (0, -.54, .92)], [(0, -.50, .90), (.08, -.56, 1.01)], (.12, -.32, .33, .036), [(0, .44, .78)], ex, h=.0185, belly="#c4c8d6", sock="#2c2c3e")


def boar():
    def ex(G, g):
        g.ell((0, -.52, .60), (.18, .20, .19), bone="head").tube([(0, -.62, .55), (0, -.76, .49), (0, -.84, .47)], [.14, .095, .078], n=5, bone="head", k=.06)
        for s, n in sides():
            g.tube([(.11 * s, -.46, .74), (.16 * s, -.47, .83), (.18 * s, -.53, .86)], [.055, .045, .006], n=4, flat=(1, 1.6, 1), bone="ear" + n)
        m = Group("#3a2430", "#5a3630", h=.018)
        for i in range(12):
            y = -.52 + i * .085
            zz = .80 + .06 * math.sin(i * .35)
            m.cap((0, y, zz - .06), (.02 * (-1) ** i, y + .05, zz + .075), .042, .005, bone="head" if i < 2 else "body", k=.03)
        m.tube([(0, .50, .62), (0, .60, .60), (.03, .62, .50)], [.020, .018, .024], n=5, bone="tail")
        sn = Group("#e8a08a", h=.014, bone="head").ell((0, -.865, .465), (.074, .030, .062)).ell((.028, -.90, .47), (.014, .02, .018), op="s", k=.004).ell((-.028, -.90, .47), (.014, .02, .018), op="s", k=.004)
        t = Group("#fff6dc", "#e0c898", h=.011, bone="head")
        for s in (1, -1):
            t.tube([(.075 * s, -.76, .43), (.125 * s, -.80, .47), (.135 * s, -.80, .56)], [.024, .020, .004], n=6)
        G += [m, sn, t] + eyes((.125, -.665, .655), .020)
    beast("boar", ("#8a5a40", "#5e3a30"), (.54, .44, .27), [(0, -.30, .60), (0, -.40, .61), (0, -.46, .60)], [(0, -.40, .60), (.11, -.46, .74)], (.145, -.28, .30, .042), [(0, .48, .62)], ex, h=.022, sock="#2e2026")


def rabbit():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, .06, .12)), "head": ("body", (0, -.08, .20)), "tail": ("body", (0, .17, .15))}
    for s, n in sides():
        B["ear" + n] = ("head", (.028 * s, -.09, .31))
        B["legF" + n] = ("body", (.045 * s, -.06, .10))
        B["legB" + n] = ("body", (.075 * s, .09, .10))
    g = Group("#c8a07a", "#a47a58", h=.0085, bone="body")
    g.ell((0, .055, .135), (.092, .135, .105)).ell((0, -.115, .245), (.062, .072, .066), bone="head", k=.04)
    for s, n in sides():
        g.tube([(.028 * s, -.095, .295), (.042 * s, -.075, .385), (.050 * s, -.055, .455)], [.020, .029, .009], n=6, flat=(1, 1.7, 1), bone="ear" + n)
        g.ell((.075 * s, .085, .09), (.036, .068, .062), bone="legB" + n, k=.03).ell((.080 * s, .02, .022), (.024, .070, .020), bone="legB" + n, k=.02)
        g.cap((.042 * s, -.05, .10), (.042 * s, -.075, .022), .022, .018, bone="legF" + n, k=.02)
    w = Group("#fffaf2", h=.0075).ell((0, .195, .155), (.042, .040, .042), bone="tail").ell((0, -.170, .225), (.034, .026, .024), bone="head")
    p = Group("#f2a0a8", h=.005).ell((0, -.196, .242), (.010, .008, .007), bone="head")
    for s, n in sides():
        p.tube([(.030 * s, -.112, .31), (.043 * s, -.095, .385), (.049 * s, -.072, .43)], [.008, .013, .004], n=5, flat=(1, 1.3, 1), bone="ear" + n)
    build("rabbit", [g, w, p] + eyes((.050, -.152, .262), .0135), B, 2600, 420)


def bird():
    """a round little songbird; wings folded into bones so it can take off"""
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .12)), "head": ("body", (0, -.07, .19)), "tail": ("body", (0, .10, .13))}
    for s, n in sides():
        B["wing" + n] = ("body", (.06 * s, -.02, .16))
        B["tip" + n] = ("wing" + n, (.19 * s, .0, .16))
        B["leg" + n] = ("body", (.03 * s, .01, .07))
    g = Group("#4a9ae0", "#2c62b8", h=.0075, bone="body")
    g.ell((0, 0, .13), (.070, .105, .072), (-14, 0, 0)).ell((0, -.085, .205), (.052, .055, .052), bone="head", k=.03)
    g.tube([(0, .08, .135), (0, .17, .125), (0, .24, .12)], [.030, .028, .020], n=4, flat=(.6, 1, 2.2), bone="tail")
    for s, n in sides():
        g.tube([(.05 * s, -.02, .16), (.12 * s, -.03, .165), (.19 * s, .0, .16)], [.035, .050, .045], n=5, flat=(1, 1, 3.0), bone="wing" + n, k=.02)
        g.tube([(.18 * s, .0, .16), (.26 * s, .03, .158), (.33 * s, .085, .155)], [.042, .034, .008], n=5, flat=(1, 1, 3.0), bone="tip" + n)
    b = Group("#ffb45a", "#ffe0a8", h=.0068).ell((0, -.045, .110), (.055, .070, .054), bone="body")
    o = Group("#f0a030", h=.005).cap((0, -.130, .200), (0, -.172, .194), .014, .003, bone="head")
    for s, n in sides():
        o.cap((.03 * s, .01, .07), (.03 * s, .0, .008), .006, bone="leg" + n).cap((.03 * s, .005, .008), (.03 * s, -.03, .006), .006, .004, bone="leg" + n)
    build("bird", [g, b, o] + eyes((.038, -.118, .220), .0105), B, 2600, 420)


def frog():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, .03, .10)), "head": ("body", (0, -.05, .14))}
    for s, n in sides():
        B["legF" + n] = ("body", (.085 * s, -.05, .08))
        B["legB" + n] = ("body", (.095 * s, .09, .07))
    g = Group("#7ac04a", "#4a8a3a", h=.0095, bone="body")
    g.ell((0, .03, .105), (.125, .145, .082), (12, 0, 0)).ell((0, -.085, .140), (.118, .085, .066), bone="head", k=.05)
    for s, n in sides():
        g.ell((.070 * s, -.085, .205), (.038, .036, .038), bone="head", k=.02)
        g.tube([(.09 * s, .06, .085), (.165 * s, .06, .085), (.140 * s, .125, .03), (.190 * s, .04, .018)], [.045, .038, .026, .020], n=8, bone="legB" + n, k=.02)
        g.tube([(.085 * s, -.05, .085), (.125 * s, -.075, .055), (.120 * s, -.125, .016)], [.028, .024, .020], n=6, bone="legF" + n, k=.02)
    for i in range(9):
        a = i * 2.4
        g.ell((math.cos(a) * .07, .05 + math.sin(a) * .08, .175 - .012 * (i % 3)), (.017, .017, .012), k=.012, col="#a8d86a")
    b = Group("#f4ecb8", h=.0085).ell((0, -.02, .068), (.098, .130, .050), bone="body").ell((0, -.128, .118), (.084, .045, .034), bone="head")
    e = Group("#ffd23a", h=.007, bone="head")
    p = Group("#1b1430", h=.0055, bone="head")
    for s in (1, -1):
        e.ell((.076 * s, -.108, .212), (.026, .022, .027))
        p.ell((.079 * s, -.129, .212), (.016, .006, .009))
    build("frog", [g, b, e, p], B, 2600, 420)


def crab():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .13))}
    for s, n in sides():
        B["arm" + n] = ("body", (.13 * s, -.08, .13))
        for i in range(3):
            B[f"leg{i}{n}"] = ("body", (.13 * s, -.02 + i * .05, .12))
    g = Group("#f0603a", "#c83a2e", h=.0105, bone="body")
    g.ell((0, 0, .140), (.175, .125, .072)).ell((0, 0, .195), (.12, .08, .03), k=.03)
    for s, n in sides():
        g.tube([(.13 * s, -.08, .13), (.21 * s, -.14, .15), (.20 * s, -.22, .16)], [.028, .026, .032], n=6, bone="arm" + n)
        g.ell((.185 * s, -.275, .165), (.055, .075, .045), (0, 0, 14 * s), bone="arm" + n, k=.02).ell((.170 * s, -.345, .165), (.014, .055, .06), (0, 0, 14 * s), op="s", k=.006, bone="arm" + n)
        for i in range(3):
            g.tube([(.13 * s, -.01 + i * .05, .12), (.25 * s, .0 + i * .075, .155), (.30 * s, .01 + i * .095, .01)], [.022, .019, .006], n=6, bone=f"leg{i}{n}")
        g.cap((.045 * s, -.105, .17), (.050 * s, -.125, .235), .013, bone="body")
    b = Group("#ffd8b0", h=.010, bone="body").ell((0, -.02, .098), (.14, .105, .040))
    e = Group("#1b1430", h=.008, bone="body")
    for s in (1, -1):
        e.ell((.050 * s, -.128, .245), (.021, .021, .023))
    build("crab", [g, b, e], B, 2600, 420)


def scorpion():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .22)), "tail1": ("body", (0, .34, .26)), "tail2": ("tail1", (0, .62, .55)), "tail3": ("tail2", (0, .50, .98))}
    for s, n in sides():
        B["arm" + n] = ("body", (.18 * s, -.30, .22))
        for i in range(3):
            B[f"leg{i}{n}"] = ("body", (.18 * s, -.12 + i * .16, .22))
    g = Group("#c88a3a", "#7a4426", h=.0195, bone="body")
    for i in range(5):
        g.ell((0, -.30 + i * .15, .235 + .02 * math.sin(i)), (.205 - .012 * abs(i - 1.5) * 1.6, .105, .105), k=.012)
    T = [(0, .40, .28), (0, .56, .36), (0, .67, .52), (0, .69, .70), (0, .62, .88), (0, .48, .99), (0, .32, 1.03)]
    for i, q in enumerate(T):
        r = .112 - .006 * i
        g.ell(q, (r, r * 1.05, r), bone=["tail1", "tail1", "tail2", "tail2", "tail3", "tail3", "tail3"][i], k=.012)
    for s, n in sides():
        g.tube([(.18 * s, -.30, .22), (.36 * s, -.46, .28), (.30 * s, -.64, .28)], [.050, .046, .052], n=6, bone="arm" + n)
        g.ell((.27 * s, -.77, .29), (.095, .145, .075), (0, 0, 10 * s), bone="arm" + n, k=.03).ell((.245 * s, -.91, .29), (.026, .11, .10), (0, 0, 10 * s), op="s", k=.01, bone="arm" + n)
        for i in range(3):
            y = -.12 + i * .16
            g.tube([(.18 * s, y, .22), (.38 * s, y + (i - 1) * .07, .32), (.50 * s, y + (i - 1) * .13, .015)], [.040, .034, .010], n=6, bone=f"leg{i}{n}")
    k = Group("#ff6a4a", "#c81e3a", kind="glow", h=.013, bone="tail3").tube([(0, .24, 1.03), (0, .13, 1.02), (0, .08, .90)], [.060, .036, .004], n=6)
    e = Group("#ffe05a", kind="glow", h=.010, bone="body")
    for s in (1, -1):
        e.ell((.055 * s, -.395, .285), (.022, .020, .020)).ell((.115 * s, -.375, .275), (.014, .014, .014))
    build("scorpion", [g, k, e], B, 5200, 600)


def lizard():
    """the salamander: a warm coal with legs"""
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, .09)), "head": ("body", (0, -.17, .11)), "tail": ("body", (0, .19, .09)), "tail2": ("tail", (0, .38, .07))}
    for s, n in sides():
        B["legF" + n] = ("body", (.06 * s, -.11, .08))
        B["legB" + n] = ("body", (.06 * s, .13, .08))
    g = Group("#3a2836", "#241a2a", h=.0085, bone="body")
    g.tube([(0, -.15, .10), (0, 0, .10), (0, .17, .09)], [.060, .078, .060], n=6).ell((0, -.235, .115), (.070, .085, .048), bone="head", k=.03)
    g.tube([(0, .16, .09), (.02, .28, .07), (0, .40, .06)], [.058, .045, .032], n=6, bone="tail", k=.02).tube([(0, .39, .06), (-.04, .50, .05), (-.02, .60, .055)], [.033, .022, .004], n=6, bone="tail2", k=.02)
    for s, n in sides():
        for a, y in (("legF", -.11), ("legB", .13)):
            g.tube([(.05 * s, y, .08), (.125 * s, y - .02, .075), (.145 * s, y - .05, .014)], [.026, .022, .020], n=5, bone=a + n, k=.02)
    f = Group("#ffc04a", "#ff5a1e", kind="glow", h=.0075, bone="body")
    for i in range(7):
        y = -.14 + i * .058
        f.ell((.020 * (-1) ** i, y, .176 - .0022 * (i - 2.5) ** 2), (.030, .023, .016))
    for i in range(4):
        f.ell((.012, .235 + i * .080, .118 - i * .013), (.022 - .003 * i, .020, .014), bone="tail" if i < 2 else "tail2")
    e = Group("#fff08a", kind="glow", h=.006, bone="head")
    for s in (1, -1):
        e.ell((.050 * s, -.268, .142), (.015, .016, .014))
    build("lizard", [g, f, e], B, 2600, 420)


def fish():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, 0)), "tail": ("body", (0, .14, 0))}
    g = Group("#8ac8e8", "#4a84c0", h=.0085, bone="body")
    g.ell((0, -.02, 0), (.052, .20, .085)).tube([(0, .10, 0), (0, .19, 0), (0, .23, 0)], [.055, .026, .022], n=4, bone="tail", k=.04)
    f = Group("#ff9a5a", "#e8603a", h=.0065)
    for s in (1, -1):
        f.tube([(0, .21, 0), (0, .28, .05 * s), (0, .33, .095 * s)], [.022, .026, .006], n=5, flat=(2.0, 1, 1), bone="tail", k=.015)
        f.tube([(.04 * s, -.05, -.02), (.085 * s, .01, -.05), (.10 * s, .05, -.075)], [.014, .022, .005], n=4, flat=(1, 1, 1.2), bone="body")
    f.tube([(0, -.07, .07), (0, .01, .125), (0, .09, .075)], [.016, .022, .008], n=6, flat=(1.8, 1, 1), bone="body")
    build("fish", [g, f] + eyes((.038, -.135, .018), .0135, bone="body"), B, 2600, 420)


def moth():
    B = {"root": (None, (0, 0, 0)), "body": ("root", (0, 0, 0))}
    for s, n in sides():
        B["wing" + n] = ("body", (.015 * s, 0, 0))
    b = Group("#f0dcc0", "#a8845a", h=.0055, bone="body").ell((0, -.03, .0), (.024, .035, .024)).ell((0, .03, -.004), (.018, .05, .018), k=.01)
    for s in (1, -1):
        b.tube([(.008 * s, -.06, .012), (.03 * s, -.10, .04), (.045 * s, -.115, .05)], [.006, .006, .006], n=4)
    w = Group("#ff9ad8", "#a86af0", h=.0060)
    d = Group("#fff2a8", kind="glow", h=.0055)
    for s, n in sides():
        w.tube([(.015 * s, -.01, 0), (.09 * s, -.055, 0), (.155 * s, -.085, 0)], [.022, .058, .035], n=6, flat=(1, 1, 5.0), bone="wing" + n)
        w.tube([(.015 * s, .01, 0), (.07 * s, .055, 0), (.10 * s, .105, 0)], [.018, .046, .024], n=6, flat=(1, 1, 5.0), bone="wing" + n, k=.01)
        d.ell((.105 * s, -.062, .0), (.022, .022, .0155), bone="wing" + n).ell((.070 * s, .058, .0), (.014, .014, .0135), bone="wing" + n)
    build("moth", [b, w, d], B, 2600, 420)


def _limbs(name, wood):
    """legs and arms for things that never had any"""
    B = {"root": (None, (0, 0, 0))}
    for s, n in sides():
        B["leg" + n] = ("root", (.24 * s, 0, .62))
        B["shin" + n] = ("leg" + n, (.29 * s, 0, .32))
        B["arm" + n] = ("root", (.38 * s, 0, 1.15))
        B["fore" + n] = ("arm" + n, (.78 * s, -.03, 1.08))
    g = Group("#8a6244", "#5a3c30", h=.026) if wood else Group("#a6a4b4", "#6a6782", h=.034)
    for s, n in sides():
        if wood:
            g.tube([(.22 * s, 0, .72), (.27 * s, -.02, .50), (.29 * s, 0, .32)], [.13, .10, .085], n=5, bone="leg" + n).tube([(.29 * s, 0, .33), (.30 * s, .02, .18), (.31 * s, -.02, .06)], [.085, .075, .11], n=5, bone="shin" + n, k=.03)
            for a in (-55, -10, 35, 150):
                r = math.radians(a)
                g.tube([(.31 * s, -.02, .06), (.31 * s + math.sin(r) * .16, -.02 - math.cos(r) * .16, .055), (.31 * s + math.sin(r) * .27, -.02 - math.cos(r) * .27, .02)], [.065, .045, .010], n=5, bone="shin" + n, k=.03)
            g.tube([(.34 * s, 0, 1.15), (.56 * s, .02, 1.20), (.78 * s, -.03, 1.08)], [.10, .082, .075], n=6, bone="arm" + n).tube([(.78 * s, -.03, 1.08), (.90 * s, -.10, .88), (.88 * s, -.18, .66)], [.075, .068, .085], n=6, bone="fore" + n, k=.03)
            for i in range(4):
                a = (i - 1.5) * .42
                g.tube([(.88 * s, -.18, .66), (.88 * s + math.sin(a) * .13, -.24, .53), (.88 * s + math.sin(a) * .17, -.30, .40)], [.050, .036, .008], n=5, bone="fore" + n, k=.025)
            g.tube([(.60 * s, .02, 1.19), (.66 * s, .06, 1.32), (.76 * s, .08, 1.38)], [.035, .026, .006], n=5, bone="arm" + n, k=.02)
        else:
            g.rock((.25 * s, 0, .50), (.16, .16, .20), 20 + s, bone="leg" + n, k=.01).rock((.30 * s, -.05, .16), (.21, .25, .17), 23 + s, bone="shin" + n, k=.01)
            g.rock((.55 * s, 0, 1.14), (.22, .18, .18), 7 + s, bone="arm" + n, k=.01).rock((.88 * s, -.08, .84), (.22, .22, .30), 14 + s, bone="fore" + n, k=.01)
    build(name, [g], B, 3200)


def limbs_wood(): _limbs("limbs_wood", True)
def limbs_rock(): _limbs("limbs_rock", False)


def face():
    """two hollow eyes and a crooked grin, to be stuck on the front of anything"""
    d = Group("#1c1224", h=.013)
    e = Group("#ffe25a", "#ff9a2a", kind="glow", h=.011)
    for s in (1, -1):
        d.ell((.17 * s, 0, .13), (.115, .045, .095), (0, -16 * s, 0))
        e.ell((.165 * s, -.036, .125), (.060, .026, .056), (0, -16 * s, 0))
    d.tube([(-.25, 0, -.12), (-.10, -.012, -.185), (.08, -.012, -.17), (.26, 0, -.09)], [.030, .056, .056, .026], n=10)
    t = Group("#fff4d8", h=.0105)
    for i, x in enumerate((-.16, -.07, .03, .12, .19)):
        up = i % 2 == 0
        z = -.165 + .055 * abs(x) * 3
        t.cap((x, -.045, z + (.042 if up else -.045)), (x + .008, -.050, z + (-.022 if up else .018)), .026, .004)
    build("face", [d, e, t], None, 1200, 500)


ALL = dict(hero=hero, folk=folk, staff=staff, gloop=gloop, shroom=shroom, golem=golem, skeleton=skeleton, wraith=wraith, imp=imp, chicken=chicken, dragon=dragon, toad=toad,
           deer=deer, fox=fox, wolf=wolf, boar=boar, rabbit=rabbit, bird=bird, frog=frog, crab=crab, scorpion=scorpion, lizard=lizard, fish=fish, moth=moth, limbs_wood=limbs_wood, limbs_rock=limbs_rock, face=face)
if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    pv = args.pop(0) if args else None
    for n in (args or ALL):
        reset()
        ALL[n]()
    if pv and pv != "-":
        preview(pv, args or list(ALL))
