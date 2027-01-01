extends Node3D
## Every living (and formerly living) thing that isn't you.
const K := {
	"gloop": {"n": "Gloop", "hp": 46, "sp": 3.4, "dmg": 8, "rad": .55, "h": .5, "m": .8, "xp": 9, "g": 3, "drop": {"gloopjelly": .75, "dewbell": .2}, "weak": ["fire", "ice"], "res": ["poison", "water"], "s": 1.0, "snd": "squish"},
	"shroom": {"n": "Shroomkin", "hp": 78, "sp": 3.0, "dmg": 13, "rad": .6, "h": .75, "m": 1.2, "xp": 15, "g": 5, "drop": {"pixiestool": .6, "embercap": .5, "nightshade": .2}, "weak": ["fire", "metal"], "res": ["nature", "poison"], "s": 1.05, "snd": "squish"},
	"golem": {"n": "Golem", "hp": 260, "sp": 2.5, "dmg": 26, "rad": 1.1, "h": 1.4, "m": 5.0, "xp": 48, "g": 16, "drop": {"golemcore": .8, "rumblestone": .9, "ironroot": .4}, "weak": ["water", "metal", "void"], "res": ["earth", "fire"], "s": 1.0, "snd": "rubble"},
	"skeleton": {"n": "Rattlebones", "hp": 60, "sp": 4.4, "dmg": 11, "rad": .4, "h": .8, "m": .9, "xp": 13, "g": 5, "drop": {"oldbone": .9, "ironroot": .15}, "weak": ["light", "earth"], "res": ["shadow", "poison", "blood"], "s": 1.15, "snd": "bones"},
	"wraith": {"n": "Wraith", "hp": 85, "sp": 3.6, "dmg": 14, "rad": .5, "h": 1.1, "m": .7, "xp": 24, "g": 9, "drop": {"wraithsilk": .75, "ghostlily": .2, "nightshade": .3}, "weak": ["light", "arcane"], "res": ["shadow", "ice", "metal"], "s": 1.15, "fly": .4, "rng": 14.0, "el": "shadow", "snd": "shadow"},
	"imp": {"n": "Cinder Imp", "hp": 50, "sp": 5.0, "dmg": 10, "rad": .45, "h": .5, "m": .5, "xp": 17, "g": 6, "drop": {"impwing": .75, "embercap": .4, "magmabloom": .15}, "weak": ["water", "ice"], "res": ["fire"], "s": 1.1, "fly": 2.4, "rng": 12.0, "el": "fire", "snd": "fire"},
	"chicken": {"n": "Chicken", "hp": 12, "sp": 3.0, "dmg": 0, "rad": .3, "h": .35, "m": .4, "xp": 2, "g": 1, "drop": {"oddegg": .6, "skyfeather": .6}, "weak": [], "res": [], "s": 1.25, "snd": "cluck"},
	"dragon": {"n": "Cindermaw, the Old Flame", "hp": 3200, "sp": 9.0, "dmg": 28, "rad": 2.3, "h": 2.0, "m": 30.0, "xp": 900, "g": 200, "drop": {"dragonscale": 1.0, "phoenixplume": 1.0}, "weak": ["ice", "water"], "res": ["fire"], "s": 1.7, "fly": 7.0, "rng": 34.0, "el": "fire", "snd": "roar"},
	"wolf": {"n": "Frostwolf", "hp": 78, "sp": 6.4, "dmg": 12, "rad": .55, "h": .65, "m": 1.1, "xp": 18, "g": 4, "drop": {"wolffang": .7}, "weak": ["fire", "metal"], "res": ["ice"], "s": 1.15, "snd": "growl"},
	"scorpion": {"n": "Dune Scorpion", "hp": 95, "sp": 4.0, "dmg": 15, "rad": .65, "h": .4, "m": 1.4, "xp": 22, "g": 6, "drop": {"stinger": .8}, "weak": ["ice", "water"], "res": ["poison", "earth"], "s": 1.35, "snd": "bones"},
	"boar": {"n": "Bristleback", "hp": 125, "sp": 7.2, "dmg": 16, "rad": .6, "h": .55, "m": 2.2, "xp": 20, "g": 0, "drop": {"tusk": .9}, "weak": ["poison", "ice"], "res": ["earth"], "s": 1.2, "snd": "growl", "wild": "proud", "see": 5.5},
	"deer": {"n": "Deer", "hp": 55, "sp": 9.5, "dmg": 0, "rad": .5, "h": .9, "m": 1.5, "xp": 8, "g": 0, "drop": {"antler": .85}, "weak": [], "res": [], "s": 1.1, "snd": "hoof", "wild": "shy", "see": 17.0},
	"fox": {"n": "Fox", "hp": 26, "sp": 8.0, "dmg": 0, "rad": .35, "h": .4, "m": .6, "xp": 6, "g": 0, "drop": {"foxtuft": .85}, "weak": [], "res": [], "s": 1.3, "snd": "squeak", "wild": "shy", "see": 11.0},
	"rabbit": {"n": "Rabbit", "hp": 14, "sp": 7.5, "dmg": 0, "rad": .25, "h": .2, "m": .4, "xp": 4, "g": 0, "drop": {"rabbitcharm": .6}, "weak": [], "res": [], "s": 1.6, "snd": "squeak", "wild": "hop", "see": 9.0},
	"bird": {"n": "Bluebib", "hp": 6, "sp": 9.0, "dmg": 0, "rad": .25, "h": .2, "m": .3, "xp": 3, "g": 0, "drop": {"skyfeather": .9}, "weak": [], "res": [], "s": 1.6, "snd": "chirp", "wild": "bird", "see": 9.0},
	"frog": {"n": "Bog Hopper", "hp": 10, "sp": 4.5, "dmg": 0, "rad": .25, "h": .18, "m": .4, "xp": 4, "g": 0, "drop": {"toadspittle": .9}, "weak": [], "res": ["poison", "water"], "s": 1.6, "snd": "croak", "wild": "hop", "see": 4.5, "catch": 1},
	"crab": {"n": "Sidestepper", "hp": 20, "sp": 3.5, "dmg": 0, "rad": .3, "h": .2, "m": .5, "xp": 4, "g": 0, "drop": {"tidecoral": .7}, "weak": [], "res": ["water"], "s": 1.4, "snd": "bones", "wild": "side", "see": 5.0, "catch": 1},
	"lizard": {"n": "Coal Salamander", "hp": 22, "sp": 6.0, "dmg": 0, "rad": .3, "h": .15, "m": .4, "xp": 7, "g": 0, "drop": {"salamander": .9}, "weak": ["water", "ice"], "res": ["fire"], "s": 1.9, "snd": "squeak", "wild": "shy", "see": 5.5, "catch": 1},
	"fish": {"n": "Silverfin", "hp": 8, "sp": 3.2, "dmg": 0, "rad": .3, "h": .1, "m": .4, "xp": 4, "g": 0, "drop": {"silverfin": 1.0}, "weak": ["storm"], "res": ["water"], "s": 2.4, "snd": "splash", "wild": "fish", "see": 4.0, "catch": 1},
	"moth": {"n": "Dusk Moth", "hp": 4, "sp": 2.4, "dmg": 0, "rad": .25, "h": .1, "m": .2, "xp": 4, "g": 0, "drop": {"mothdust": 1.0}, "weak": [], "res": [], "s": 1.7, "fly": .8, "snd": "", "wild": "drift", "see": 0.0, "catch": 1},
	"fireflies": {"n": "Fireflies", "hp": 4, "sp": 1.2, "dmg": 0, "rad": .4, "h": .3, "m": .2, "xp": 4, "g": 0, "drop": {"fireflies": 1.0}, "weak": [], "res": [], "s": 1.0, "fly": 1.1, "snd": "", "wild": "drift", "see": 0.0, "catch": 1},
	"woken": {"n": "Woken Thing", "hp": 95, "sp": 3.6, "dmg": 15, "rad": .7, "h": 1.2, "m": 2.0, "xp": 20, "g": 0, "drop": {"splinter": .75, "heartwood": .5}, "weak": ["fire", "metal"], "res": ["nature"], "s": 1.0, "snd": "treefall"},
	"whale": {"n": "Sky Whale", "hp": 2600, "sp": 0.0, "dmg": 0, "rad": 5.8, "h": 5.6, "m": 90.0, "xp": 420, "g": 0, "drop": {}, "weak": ["storm", "fire"], "res": ["wind", "water", "light"], "s": 2.0, "snd": ""},
	"trader": {"n": "Merchant", "hp": 380, "sp": 3.6, "dmg": 0, "rad": .45, "h": .85, "m": 1.4, "xp": 0, "g": 0, "drop": {}, "weak": [], "res": [], "s": 1.12, "snd": "hurt", "mdl": "folk"},
	"local": {"n": "Villager", "hp": 260, "sp": 3.9, "dmg": 0, "rad": .40, "h": .80, "m": 1.3, "xp": 0, "g": 0, "drop": {}, "weak": [], "res": [], "s": 1.0, "snd": "hurt", "mdl": "folk"},
	"wizard": {"n": "Villager", "hp": 380, "sp": 4.4, "dmg": 13, "rad": .42, "h": .85, "m": 1.3, "xp": 0, "g": 0, "drop": {}, "weak": [], "res": [], "s": 1.12, "rng": 19.0, "el": "arcane", "snd": "hurt"},
	# ---- the new places have their own trouble (moves live in beast.gd)
	"grub": {"n": "Snaggler", "hp": 66, "sp": 5.0, "dmg": 11, "rad": .42, "h": .7, "m": 1.0, "xp": 16, "g": 8, "drop": {"rumblestone": .3, "bloodberry": .35, "tusk": .2}, "weak": ["light", "storm"], "res": ["earth"], "s": 1.2, "rng": 2.2, "snd": "growl", "x": 1},
	"shaman": {"n": "Snaggler Hexer", "mdl": "grub", "hp": 72, "sp": 4.2, "dmg": 12, "rad": .42, "h": .7, "m": 1.0, "xp": 26, "g": 14, "drop": {"nightshade": .5, "jestercap": .3, "wanderingeye": .2}, "weak": ["light", "storm"], "res": ["arcane", "shadow"], "s": 1.25, "rng": 15.0, "el": "arcane", "snd": "growl", "x": 1},
	"troll": {"n": "Moss Troll", "hp": 640, "sp": 3.2, "dmg": 32, "rad": 1.25, "h": 1.6, "m": 7.0, "xp": 120, "g": 45, "drop": {"heartwood": 1.0, "oakheart": .8, "pixiestool": .8, "goldleaf": .35}, "weak": ["fire", "poison"], "res": ["nature", "earth"], "s": 1.25, "rng": 4.6, "snd": "growl", "x": 1},
	"snapper": {"n": "Snapdragon", "hp": 130, "sp": 0.0, "dmg": 15, "rad": .5, "h": .9, "m": 900.0, "xp": 24, "g": 6, "drop": {"honeycomb": .5, "nightshade": .5, "paradisebloom": .25}, "weak": ["fire", "ice"], "res": ["nature", "poison"], "s": 1.35, "rng": 19.0, "el": "poison", "snd": "squish", "rooted": 1, "x": 1},
	"shark": {"n": "Dune Shark", "hp": 155, "sp": 8.5, "dmg": 20, "rad": .7, "h": .5, "m": 2.4, "xp": 34, "g": 8, "drop": {"desertrose": .5, "tusk": .4, "silverfin": .4}, "weak": ["water", "ice"], "res": ["earth", "fire"], "s": 1.35, "snd": "growl", "x": 1},
	"sprite": {"n": "Frost Sprite", "hp": 58, "sp": 4.6, "dmg": 10, "rad": .45, "h": .75, "m": .6, "xp": 20, "g": 7, "drop": {"frostfern": .7, "cloudpuff": .35, "stormquartz": .2}, "weak": ["fire", "earth"], "res": ["ice", "water"], "s": 1.1, "fly": .9, "rng": 14.0, "el": "ice", "snd": "ice", "x": 1},
	"snail": {"n": "Cinder Snail", "hp": 260, "sp": 1.3, "dmg": 18, "rad": 1.0, "h": .9, "m": 6.0, "xp": 42, "g": 14, "drop": {"magmabloom": .7, "embercap": .8, "clocksnail": .3}, "weak": ["water", "ice"], "res": ["fire", "earth"], "s": 1.0, "rng": 24.0, "el": "fire", "snd": "fire", "x": 1},
	"bat": {"n": "Duskwing", "hp": 20, "sp": 8.0, "dmg": 6, "rad": .35, "h": .3, "m": .3, "xp": 7, "g": 2, "drop": {"impwing": .25, "bloodberry": .25}, "weak": ["light", "wind"], "res": ["shadow"], "s": 1.5, "fly": 1.15, "rng": 7.0, "el": "blood", "snd": "squeak", "x": 1},
	"weaver": {"n": "Moss Weaver", "hp": 115, "sp": 5.6, "dmg": 14, "rad": .7, "h": .6, "m": 1.3, "xp": 28, "g": 9, "drop": {"wraithsilk": .4, "stinger": .4, "oldamber": .3}, "weak": ["fire", "wind"], "res": ["poison", "nature"], "s": 1.25, "rng": 11.0, "el": "nature", "snd": "bones", "x": 1},
	"lurker": {"n": "Lantern Maw", "hp": 210, "sp": 3.6, "dmg": 22, "rad": .85, "h": .6, "m": 3.0, "xp": 40, "g": 12, "drop": {"toadspittle": .9, "wanderingeye": .4, "voidpearl": .15}, "weak": ["storm", "light"], "res": ["water", "poison"], "s": 1.25, "rng": 11.0, "el": "poison", "snd": "croak", "x": 1},
	"sentry": {"n": "Runekeeper", "hp": 360, "sp": 2.4, "dmg": 34, "rad": 1.0, "h": 1.35, "m": 5.0, "xp": 80, "g": 35, "drop": {"golemcore": .5, "goldleaf": .6, "clocksnail": .4, "starshard": .2}, "weak": ["storm", "time"], "res": ["arcane", "metal", "fire"], "s": 1.15, "rng": 34.0, "el": "light", "snd": "metal", "x": 1},
	"squire": {"n": "Hollow Squire", "hp": 180, "sp": 3.8, "dmg": 18, "rad": .5, "h": 1.05, "m": 2.0, "xp": 38, "g": 16, "drop": {"ironroot": .8, "oldbone": .4, "goldleaf": .25}, "weak": ["storm", "arcane"], "res": ["shadow", "metal"], "s": 1.15, "rng": 2.9, "el": "metal", "snd": "metal", "x": 1},
	"ram": {"n": "Thunder Ram", "hp": 130, "sp": 7.0, "dmg": 18, "rad": .65, "h": .8, "m": 2.4, "xp": 30, "g": 0, "drop": {"stormquartz": .8, "cloudpuff": .5, "antler": .3}, "weak": ["earth", "poison"], "res": ["storm"], "s": 1.25, "rng": 13.0, "el": "storm", "snd": "growl", "wild": "proud", "see": 6.5, "x": 1},
	"clone": {"n": "Shadow", "hp": 20, "sp": 11.0, "dmg": 4, "rad": .42, "h": .85, "m": 1.2, "xp": 0, "g": 0, "drop": {}, "weak": [], "res": [], "s": 1.12, "rng": 1.9, "snd": ""},
	# ---- and their own quiet company
	"heron": {"n": "Reed Heron", "hp": 12, "sp": 7.0, "dmg": 0, "rad": .3, "h": .8, "m": .5, "xp": 5, "g": 0, "drop": {"skyfeather": 1.0}, "weak": [], "res": [], "s": 1.35, "snd": "chirp", "wild": "bird", "see": 11.0, "x": 1},
	"sheep": {"n": "Cloudsheep", "hp": 30, "sp": 5.0, "dmg": 0, "rad": .45, "h": .5, "m": 1.0, "xp": 4, "g": 0, "drop": {"cloudpuff": .8}, "weak": [], "res": [], "s": 1.2, "snd": "hoof", "wild": "shy", "see": 4.0, "x": 1},
	"penguin": {"n": "Waddler", "hp": 24, "sp": 6.5, "dmg": 0, "rad": .32, "h": .42, "m": .8, "xp": 5, "g": 0, "drop": {"silverfin": .8}, "weak": [], "res": ["ice", "water"], "s": 1.35, "snd": "squeak", "wild": "shy", "see": 7.0, "x": 1},
	"camel": {"n": "Dromad", "mdl": "camel_bare", "hp": 110, "sp": 6.0, "dmg": 0, "rad": .65, "h": 1.1, "m": 2.6, "xp": 8, "g": 0, "drop": {"cactusfruit": .9}, "weak": [], "res": [], "s": 1.25, "snd": "hoof", "wild": "shy", "see": 5.0, "x": 1},
	"packcamel": {"n": "Saddled Dromad", "mdl": "camel", "hp": 110, "sp": 6.0, "dmg": 0, "rad": .65, "h": 1.1, "m": 2.6, "xp": 8, "g": 0, "drop": {"cactusfruit": .9}, "weak": [], "res": [], "s": 1.25, "snd": "hoof", "wild": "shy", "see": 5.0, "x": 1},
	"butterfly": {"n": "Glasswing", "hp": 3, "sp": 2.2, "dmg": 0, "rad": .2, "h": .1, "m": .2, "xp": 3, "g": 0, "drop": {"mothdust": .8}, "weak": [], "res": [], "s": 1.7, "fly": .8, "snd": "", "wild": "drift", "see": 0.0, "catch": 1, "x": 1},
	"horse": {"n": "Horse", "hp": 95, "sp": 12.5, "dmg": 0, "rad": 0.6, "h": 1.15, "m": 2.4, "xp": 9, "g": 0, "drop": {"skyfeather": .5, "goldleaf": .3}, "weak": [], "res": [], "s": 1.2, "snd": "neigh", "wild": "shy", "see": 13.0},
	"cow": {"n": "Cow", "hp": 90, "sp": 4.5, "dmg": 0, "rad": 0.65, "h": 0.95, "m": 3.0, "xp": 7, "g": 0, "drop": {"honeycomb": .8}, "weak": [], "res": [], "s": 1.2, "snd": "moo", "wild": "shy", "see": 2.5},
	"pig": {"n": "Pig", "hp": 45, "sp": 5.5, "dmg": 0, "rad": 0.45, "h": 0.45, "m": 1.4, "xp": 5, "g": 0, "drop": {"pixiestool": .8}, "weak": [], "res": [], "s": 1.25, "snd": "oink", "wild": "shy", "see": 3.0},
	"goat": {"n": "Cliff Goat", "hp": 55, "sp": 7.5, "dmg": 0, "rad": 0.45, "h": 0.75, "m": 1.4, "xp": 7, "g": 0, "drop": {"rumblestone": .5, "antler": .5}, "weak": [], "res": ["earth"], "s": 1.15, "snd": "bleat", "wild": "shy", "see": 8.0},
	"bear": {"n": "Bear", "hp": 240, "sp": 7.6, "dmg": 24, "rad": 0.85, "h": 0.95, "m": 4.5, "xp": 34, "g": 0, "drop": {"honeycomb": 1.0, "wolffang": .5}, "weak": ["poison", "fire"], "res": ["earth", "nature"], "s": 1.35, "snd": "growl", "wild": "proud", "see": 6.0},
	"icebear": {"n": "Snow Bear", "hp": 280, "sp": 7.6, "dmg": 26, "rad": 0.9, "h": 1.0, "m": 5.0, "xp": 38, "g": 0, "drop": {"frostfern": 1.0, "wolffang": .5}, "weak": ["fire", "poison"], "res": ["ice", "water"], "s": 1.45, "snd": "growl", "wild": "proud", "see": 6.5, "mdl": "bear"},
	"monkey": {"n": "Monkey", "hp": 28, "sp": 8.5, "dmg": 0, "rad": 0.32, "h": 0.55, "m": 0.7, "xp": 6, "g": 0, "drop": {"paradisebloom": .35, "honeycomb": .4}, "weak": [], "res": ["nature"], "s": 1.3, "snd": "ook", "wild": "shy", "see": 8.0},
	"elephant": {"n": "Elephant", "hp": 620, "sp": 5.0, "dmg": 30, "rad": 1.5, "h": 1.9, "m": 14.0, "xp": 60, "g": 0, "drop": {"heartwood": .8, "tusk": 1.0}, "weak": ["poison"], "res": ["earth"], "s": 1.3, "snd": "trumpet", "wild": "calm", "see": 0.0},
	"tortoise": {"n": "Old Wander", "hp": 2600, "sp": 1.1, "dmg": 0, "rad": 3.0, "h": 2.6, "m": 60.0, "xp": 60, "g": 0, "drop": {"heartwood": 1.0, "oldamber": 1.0, "moonflower": 1.0}, "weak": [], "res": ["earth", "nature"], "s": 1.25, "snd": "treefall", "wild": "giant", "see": 0.0, "x": 1},
	# ---- the ones with names
	"thornmother": {"n": "Thornmother, the Rose That Ate the Grove", "hp": 3300, "sp": 0.0, "dmg": 20, "rad": 1.9, "h": 3.2, "m": 900.0, "xp": 700, "g": 160, "drop": {"heartwood": 1.0, "paradisebloom": 1.0, "ghostlily": 1.0}, "weak": ["fire", "metal"], "res": ["nature", "water"], "s": 1.35, "rng": 46.0, "el": "nature", "snd": "treefall", "rooted": 1, "big": 1, "x": 1},
	"hoar": {"n": "Old Hoar, the Longest Winter", "hp": 4000, "sp": 4.0, "dmg": 26, "rad": 2.2, "h": 4.2, "m": 60.0, "xp": 800, "g": 180, "drop": {"frostfern": 1.0, "starshard": 1.0, "wraithsilk": 1.0}, "weak": ["fire", "earth"], "res": ["ice", "water", "wind"], "s": 1.15, "rng": 42.0, "el": "ice", "snd": "roar", "big": 1, "x": 1},
	"wyrm": {"n": "Sirocco, the Tide Under the Sand", "mdl": "wyrm_head", "hp": 3600, "sp": 15.0, "dmg": 24, "rad": 2.4, "h": .2, "m": 60.0, "xp": 800, "g": 180, "drop": {"desertrose": 1.0, "dragonscale": 1.0, "oldamber": 1.0}, "weak": ["water", "ice"], "res": ["earth", "fire", "wind"], "s": 1.5, "rng": 60.0, "el": "earth", "snd": "roar", "big": 1, "x": 1},
	"murk": {"n": "Mother Murk, Queen of the Drowned Hall", "hp": 3900, "sp": 4.5, "dmg": 24, "rad": 2.7, "h": 2.4, "m": 50.0, "xp": 800, "g": 180, "drop": {"voidpearl": 1.0, "ghostlily": 1.0, "toadspittle": 1.0}, "weak": ["storm", "light"], "res": ["water", "poison", "shadow"], "s": 1.15, "rng": 40.0, "el": "poison", "snd": "croak", "big": 1, "x": 1},
	"vesper": {"n": "Sir Vesper, Who Kept Kneeling", "mdl": "squire", "hp": 2800, "sp": 5.6, "dmg": 24, "rad": 1.1, "h": 2.4, "m": 20.0, "xp": 700, "g": 200, "drop": {"ironroot": 1.0, "goldleaf": 1.0, "starshard": 1.0}, "weak": ["storm", "arcane"], "res": ["shadow", "metal"], "s": 2.7, "rng": 26.0, "el": "light", "snd": "metal", "big": 1, "x": 1},
	"nocturne": {"n": "Orrin Nocturne, First Headmaster", "hp": 6800, "sp": 5.0, "dmg": 24, "rad": 1.2, "h": 2.4, "m": 30.0, "xp": 2500, "g": 600, "drop": {"starshard": 1.0, "voidpearl": 1.0, "phoenixplume": 1.0, "clocksnail": 1.0}, "weak": ["light"], "res": ["shadow", "arcane", "time"], "s": 1.6, "fly": 1.3, "rng": 60.0, "el": "shadow", "snd": "shadow", "big": 1, "x": 1},
	"rooster": {"n": "Cocorico, the Dawn Nobody Asked For", "hp": 3400, "sp": 7.0, "dmg": 22, "rad": 1.7, "h": 2.9, "m": 40.0, "xp": 700, "g": 180, "drop": {"oddegg": 1.0, "sunpetal": 1.0, "phoenixplume": 1.0}, "weak": ["shadow", "ice"], "res": ["fire", "light"], "s": 1.0, "rng": 34.0, "el": "light", "snd": "crow_big", "big": 1, "x": 2},
	"kettle": {"n": "Old Bellybroth, Who Boiled His Cook", "hp": 4200, "sp": 4.2, "dmg": 25, "rad": 2.4, "h": 2.6, "m": 70.0, "xp": 800, "g": 200, "drop": {"ironroot": 1.0, "toadspittle": 1.0, "embercap": 1.0}, "weak": ["water", "ice"], "res": ["fire", "poison", "metal"], "s": 1.0, "rng": 38.0, "el": "fire", "snd": "toll", "big": 1, "x": 2},
	"mothqueen": {"n": "Lady Tallow, Moth of the Last Candle", "mdl": "moth_queen", "hp": 3000, "sp": 6.5, "dmg": 22, "rad": 1.3, "h": 2.6, "m": 18.0, "xp": 800, "g": 200, "drop": {"moonflower": 1.0, "wraithsilk": 1.0, "impwing": 1.0}, "weak": ["wind", "storm"], "res": ["light", "arcane"], "s": 1.1, "fly": 1.0, "rng": 44.0, "el": "light", "snd": "flutter", "big": 1, "x": 2},
	"puppet": {"n": "Pantalette, Nobody's Puppet", "hp": 3300, "sp": 6.0, "dmg": 23, "rad": 1.0, "h": 2.7, "m": 18.0, "xp": 800, "g": 200, "drop": {"jestercap": 1.0, "heartwood": 1.0, "wanderingeye": 1.0}, "weak": ["fire", "metal"], "res": ["arcane", "shadow"], "s": 1.1, "fly": .35, "rng": 40.0, "el": "arcane", "snd": "rattle", "big": 1, "x": 2},
	"captain": {"n": "Admiral Barnabas, Captain of His Own Wreck", "hp": 4600, "sp": 4.6, "dmg": 25, "rad": 2.7, "h": 2.4, "m": 80.0, "xp": 900, "g": 260, "drop": {"tidecoral": 1.0, "goldleaf": 1.0, "ironroot": 1.0}, "weak": ["storm", "nature"], "res": ["water", "ice", "earth"], "s": 1.0, "rng": 44.0, "el": "water", "snd": "cannon", "big": 1, "x": 2},
	# ---- ten metres and more (giant.gd)
	"gawker": {"n": "Gawker", "hp": 900, "sp": 5.6, "dmg": 34, "rad": 1.3, "h": 5.0, "m": 40.0, "xp": 120, "g": 30, "drop": {"oldbone": .8, "bloodberry": .6, "goldleaf": .25}, "weak": ["metal"], "res": ["nature", "water", "wind"], "s": 1.0, "snd": "growl", "x": 3, "tall": 1},
	"bolter": {"n": "Bolter", "hp": 820, "sp": 14.5, "dmg": 36, "rad": 1.3, "h": 5.0, "m": 38.0, "xp": 160, "g": 40, "drop": {"oldbone": .8, "bloodberry": .6, "goldleaf": .3}, "weak": ["metal"], "res": ["nature", "water", "wind"], "s": 1.0, "snd": "growl", "x": 3, "tall": 1},
	"leaper": {"n": "Leaper", "hp": 820, "sp": 13.0, "dmg": 38, "rad": 1.3, "h": 5.0, "m": 38.0, "xp": 180, "g": 45, "drop": {"oldbone": .8, "wolffang": .6, "goldleaf": .3}, "weak": ["metal"], "res": ["nature", "water", "wind"], "s": 1.0, "snd": "growl", "x": 3, "tall": 1},
	"pitcher": {"n": "Pitcher", "hp": 1150, "sp": 10.5, "dmg": 40, "rad": 1.3, "h": 5.0, "m": 46.0, "xp": 220, "g": 60, "drop": {"oldbone": .8, "rumblestone": 1.0, "goldleaf": .5}, "weak": ["metal"], "res": ["nature", "earth", "wind"], "s": 1.0, "snd": "growl", "x": 3, "tall": 1},
	"creeper": {"n": "Creeper", "hp": 760, "sp": 17.0, "dmg": 34, "rad": 1.3, "h": 3.0, "m": 36.0, "xp": 170, "g": 40, "drop": {"oldbone": .8, "bloodberry": .8, "goldleaf": .3}, "weak": ["metal"], "res": ["nature", "water", "wind"], "s": 1.0, "snd": "growl", "x": 3, "tall": 1},
	"clock": {"n": "Grandmother Tock, the Hour That Stayed", "hp": 3900, "sp": 4.0, "dmg": 24, "rad": 1.4, "h": 3.4, "m": 50.0, "xp": 900, "g": 220, "drop": {"clocksnail": 1.0, "oldamber": 1.0, "goldleaf": 1.0}, "weak": ["earth", "void"], "res": ["time", "metal"], "s": 1.0, "rng": 42.0, "el": "time", "snd": "toll", "big": 1, "x": 2},
}
var kind := ""
var d := {}
var team := 0            # 0 foe, 1 friend, 2 neutral
var hp := 1.0
var maxhp := 1.0
var rad := .5
var hgt := .8
var vel := Vector3.ZERO
var dead := false
var st := {}             # status -> until
var venom := 0
var sc := 1.0
var elite := false
var boss := false
var guard = null
var life := -1.0
var home := Vector3.ZERO
var tgt = null
var think := 0.0
var cd := 1.5
var wind := 0.0          # attack wind-up
var atk := 0.0
var want := Vector3.ZERO
var air := false
var t := 0.0
var flash := 0.0
var sk: Skeleton3D
var bi := {}
var mats := []
var mdl: Node3D
var alt: Node3D
var bar: MeshInstance3D
var tickd := 0.0
var shrink := 1.0
var phase := 0.0
var fall_v := 0.0
var ghost := false
var lost := 0.0          # just forgot what it was chasing
var scared := 0.0
const DRAKE := preload("res://scripts/drake.gd")
var drake
var drake_t := 0.0
var drake_dt := 0.0
var perch := 0.0         # birds: how high they are flying now
var prop := []           # woken things: [what it was, size]
var post := Vector3.ZERO # village wizards: where they stand
var mad := {}            # player -> until when. They hurt somebody here
var el := ""             # their school of magic
var nm := ""
var friend := false
var keep := false        # belongs to a camp; does not wander off
var talk_t := 0.0
var graze_k := 0.0
var say_n: Label3D
# ---- shared worlds
var cut = null           # the blade that hurt it last, and when
var cut_t := -9.0
var nid := 0             # its number on both computers
var own_ := 0            # the player it follows, if any
var by := 0              # who hurt it last
var by_t := -99.0        # and when somebody last did
var deed := -1           # which of their attacks that was
var mild := false        # falling, burning on: nobody is hitting it just now
var mk := [1.0, Color(1, 1, 1, 0)]
var chat_t := -9.0       # your friend is talking to it
var np := Vector3.ZERO   # where the host last saw it
var nv := Vector3.ZERO
var nr := Vector2.ZERO
var age := 0.0
var heard := 0.0
var v0 := Vector3.ZERO   # what we set last, to notice when a spell moves it
var p0 := Vector3.ZERO
var hold_t := {}
var pose_v := 0.0
var patience := 1.2      # how long without a word before it is out of sight
# ---- weight and spring, shared by every body
var hold: Node3D         # sits between the creature and its model; takes the lean and squash
var pop := 1.0           # how far it has finished appearing
var wind0 := .01
var ws := 0.0            # wind-up, smoothed
var ats := 0.0           # follow-through, smoothed
var sq := 0.0            # squash, and how fast it is changing
var sqv := 0.0
var ln := Vector2.ZERO   # lean: x sideways, y forward
var lnv := Vector2.ZERO
var ry0 := 0.0
var v_was := Vector3.ZERO
var air_was := false
var hit_k := 0.0
var might := 1.0         # later waves hit harder
var haste := 1.0         # and some of them cannot wait
var wade := .4           # how deep it can stand before it has to swim
var turn_k := 8.0        # how quickly it turns round
var cut_ok := true       # may a blade take it apart?


static func make(k: String):
	return load("res://scripts/%s.gd" % (k if k in ["trader", "whale", "local"] else "double" if k == "clone" else ["beast", "fiends", "giant"][int(K[k].x) - 1] if K.has(k) and K[k].has("x") else "creature")).new()


func setup(k: String, scale_ := 1.0, tint := Color(1, 1, 1, 0), lvl := 1) -> void:
	kind = k
	d = K[k]
	mk = [scale_, tint]
	sc = d.s * scale_
	maxhp = d.hp * (1.0 + (lvl - 1) * .16) * pow(scale_, 1.6)
	rad = d.rad * scale_
	hgt = d.h * scale_
	phase = randf() * TAU
	hold = Node3D.new()
	add_child(hold)
	pop = 0.0 if not k in G.NPC and not boss else 1.0
	if k == "woken":
		_wake_up()
	elif k == "fireflies":
		mdl = Node3D.new()
		add_child(mdl)
		var g: GPUParticles3D = G.fx.stream(mdl, "light", 9, .12, 1.8, .6, .55, 0)
		g.position.y = .3
	else:
		mdl = G.model("folk" if k == "wizard" else shape(k, scale_))
		hold.add_child(mdl)
		mdl.scale = Vector3.ONE * sc
	hp = maxhp
	if not k in G.NPC:
		_rig(mdl)
	for m in mats:
		if tint.a > 0:
			m.set_shader_parameter("tint", tint)
	if k == "rabbit" and G.terrain.frost(global_position.x, global_position.z) > .3:
		mp("tint", Color(1.6, 1.6, 1.7, .8))
	elif k in ["bird", "moth"] and randf() < .6:
		mp("tint", Color.from_hsv(randf(), .55, 1.0, .55))
	G.creatures.append(self)
	G.net.born(self)
	if team == 2:
		cd = 9e9


func shape(k: String, _s: float) -> String:
	return d.get("mdl", k)


func dress_up(look: Dictionary) -> void:
	load("res://scripts/look.gd").apply(mdl, look)
	_rig(mdl)
	var s: Node3D = G.model("staff")
	mdl.add_child(s)
	s.position = Vector3(-.36, .52, .10)
	s.rotation.x = .12


## a tree, rock or crate gets legs, arms and an attitude
func _wake_up() -> void:
	if prop.is_empty():
		prop = ["birch", 1.0]
	var k: String = prop[0]
	var s: float = prop[1]
	var box: AABB = G.prop_aabb(k)
	var tall := box.size.y * s
	if tall > 7.0:
		s *= 7.0 / tall
		tall = 7.0
	var ls := clampf(tall * .30, .55, 1.7)
	var y0 := .50 * ls
	mdl = Node3D.new()
	hold.add_child(mdl)
	sc = 1.0
	var bodyn := MeshInstance3D.new()
	bodyn.name = "trunk"
	bodyn.mesh = G.mesh(k)
	bodyn.scale = Vector3.ONE * s
	bodyn.position.y = y0
	for i in bodyn.mesh.get_surface_count():
		bodyn.set_surface_override_material(i, bodyn.mesh.surface_get_material(i).duplicate())
	mdl.add_child(bodyn)
	var wood: bool = G.world.fire.woody(k) or k.begins_with("cactus") or k == "mushrock"
	var limbs: Node3D = G.model("limbs_wood" if wood else "limbs_rock")
	mdl.add_child(limbs)
	limbs.scale = Vector3.ONE * ls
	var f: Array = G.prop_front(k, clampf(1.25 * ls / s, box.size.y * .25, box.size.y * .62))
	var fc: Node3D = G.model("face")
	mdl.add_child(fc)
	fc.position = Vector3(0, y0 + f[0] * s, f[1] * s + .02)
	fc.scale = Vector3.ONE * clampf(f[2] * s * 1.5, .5, 1.5)
	# spread arms and legs to fit whatever they are stuck on
	var lk: Skeleton3D = limbs.find_children("*", "Skeleton3D", true, false)[0]
	for n in [["arm", .30], ["leg", .10]]:
		for q in [["L", 1], ["R", -1]]:
			var bi_ := lk.find_bone(n[0] + q[0])
			var o: Vector3 = lk.get_bone_rest(bi_).origin
			o.x = q[1] * (maxf(.12, f[2] * s * (.86 if n[0] == "arm" else .55)) / ls)
			if n[0] == "arm":
				o.y = clampf((fc.position.y - .12) / ls, .8, 1.6)
			lk.set_bone_pose_position(bi_, o)
	maxhp = 60 + tall * 26
	rad = clampf(f[2] * s + .15, .45, 1.2)
	hgt = clampf(tall * .42, .6, 2.2)
	d = K.woken.duplicate()
	d.h = hgt
	d.m = clampf(tall * .55, .8, 4.0)
	d.dmg = 9.0 + tall * 2.4
	if not wood:
		d.drop = {"rumblestone": .9, "splinter": .35}
		d.weak = ["water", "metal"]
		d.res = ["earth", "fire"]
		d.snd = "rubble"
	d.n = "Woken " + k.replace("tree_", "").replace("_", " ").rstrip(" 0123456789").capitalize()


## charmed: it follows you home and bites your enemies
func befriend(t_: float) -> void:
	if kind in G.NPC:      # they have a job already
		say(["No, thank you.", "I have a family.", "Not today."].pick_random())
		return
	tamed(t_, G.net.me)
	G.net.tell("tame", [nid, t_])
	G.quest_tick("friend", kind)
	var l := G.creatures.filter(func(c): return c.friend and not c.dead and c.own_ == G.net.me)
	if l.size() > 14:
		l[0].life = .1
		if G.net.client:
			G.net.tell_to(1, "fade", [l[0].nid])


func tamed(t_: float, who: int) -> void:
	own_ = who
	team = G.net.side_of(who)
	friend = true
	guard = null
	life = t_
	tgt = null
	cd = 1.0
	scared = 0
	st.erase("dazzle")
	st.erase("curse")
	hp = maxhp
	var h: GPUParticles3D = G.fx.stream(self, "arcane", 2, .20, 1.3, .5, .12, 8)
	h.position.y = hgt * 2.0 + .5
	G.fx.burst(mid() + Vector3(0, hgt, 0), "arcane", 20, 3, .4, 1.4, 8, [Color.WHITE, Color("ff7ab8"), Color("ff4a90")])
	G.fx.text(mid() + Vector3(0, hgt + .8, 0), "New friend!" if who == G.net.me else "%s's friend!" % G.net.name_by(who), Color("ffb0d8"), 1.1)


func _rig(m: Node3D) -> void:
	mats.clear()
	bi.clear()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var q: Material = mi.get_surface_override_material(i)
			if q is ShaderMaterial:
				q = q.duplicate()
				mi.set_surface_override_material(i, q)
				mats.append(q)
	var s := m.find_children("*", "Skeleton3D", true, false)
	sk = s[0] if s.size() > 0 else null
	if sk:
		for i in sk.get_bone_count():
			bi[sk.get_bone_name(i)] = i


func mp(k: String, v) -> void:
	for m in mats:
		m.set_shader_parameter(k, v)


## white when hit, blue when frozen; the card is only told when that changes
var shade_ := Vector3(-1, -1, 0)
func _shade() -> void:
	var v := Vector3(flash * .8, 1.0 if has("frozen") else (.35 if has("chill") else 0.0), mats.size())
	if v == shade_:
		return
	shade_ = v
	mp("flash", Color(1, 1, 1, v.x))
	mp("frozen", v.y)


func b(n: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	if bi.has(n):
		sk.set_bone_pose_rotation(bi[n], Quaternion.from_euler(Vector3(x, y, z)))


func mid() -> Vector3:
	return global_position + Vector3(0, hgt, 0)


func has(s: String) -> bool:
	return st.get(s, 0.0) > G.now


func put(s: String, dur: float) -> void:
	if boss and s in ["frozen", "root", "float", "gold", "poly", "dance", "charm", "bubble"]:
		dur *= .25
	st[s] = maxf(st.get(s, 0.0), G.now + dur)
	if G.net.client and nid != 0:
		hold_t[s] = G.net.clock + .35
		G.net.later("p%d%s" % [nid, s], "put", [nid, s, dur])


## whether these two would fight
func enemy(c) -> bool:
	if c == self or c.dead or c.team == 2 or team == 2:
		return false
	if team == 0:
		return c.team != 0
	if c.team == 0:
		return true
	if mad.size() > 0 and c.kind == "player":
		return mad.get(c.n.id if c != G.player else G.net.me, 0.0) > G.now
	return not kind in G.NPC and not c.kind in G.NPC and c.team != team and G.net.at_war()


## after you, and not for a chat
func cross() -> bool:
	return mad.get(G.net.me, 0.0) > G.now


## the closest thing to fight
func _foe(p: Vector3, r: float):
	var o = null
	for c in [G.player] + G.creatures:
		if enemy(c):
			var l: float = c.mid().distance_to(p)
			if l < r:
				r = l
				o = c
	return o


# ------------------------------------------------------------ getting hurt
func damage(n: float, el := "", push := Vector3.ZERO, el2 := "", quiet := false) -> float:
	if dead or ghost:
		return 0.0
	cut = G.world.edge
	cut_t = G.now
	if cut == null and "metal" in [el, el2] and not G.world.blunt:
		cut = G.world._slant(global_position, hgt * 2.0)
	var er := []             # what this blow used up
	var big := false
	var note := ""
	for e in [el, el2]:
		if e in d.weak:
			n *= 1.5
			note = "Weak!"
		elif e in d.res:
			n *= .6
	if has("curse"): n *= 1.35
	if has("sunder"): n *= 1.25
	if has("gold"): n *= 1.6
	if G.by == 0 and G.player.has_state("ambush"):
		n *= 3.0
		big = true
	if has("mark") and el != "arcane":
		st.erase("mark")
		er.append("mark")
		n *= 1.7
		note = "Detonated!"
		G.fx.burst(mid(), "arcane", 24, 9, .3, .6)
	if has("frozen") and el in ["earth", "metal", "wind", "fire", "void", "storm"] or has("frozen") and n > maxhp * .35:
		st.erase("frozen")
		er.append("frozen")
		n *= 2.0
		note = "Shattered!"
		big = true
		G.fx.burst(mid(), "ice", 40, 10, .35, .9)
		G.world.scatter("p_stone0", mid(), 5, 7, Vector3.ZERO, .35, Color(.6, 1.0, 1.6))
		Sfx.at("ice", global_position, 4)
	if has("wet") and (el == "storm" or el2 == "storm"):
		n *= 1.6
		note = "Electrocuted!"
		for c in G.creatures:
			if c != self and c.team == team and not c.dead and c.has("wet") and c.global_position.distance_to(global_position) < 8:
				G.fx.bolt(mid(), c.mid(), "storm", .1, .2)
				c.st.erase("wet")
				c.damage(n * .5, "storm")
	if venom > 0 and (el == "fire" or el2 == "fire"):
		var v := venom
		venom = 0
		er.append("venom")
		note = "Combustion!"
		G.fx.boom(mid(), 2.0 + v * .35, "fire", "poison")
		for c in G.creatures:
			if c != self and c.team == team and not c.dead and c.global_position.distance_to(global_position) < 3.0 + v * .4:
				c.damage(10.0 * v, "poison", (c.global_position - global_position).normalized() * 8)
		n += 12.0 * v
	var crit = randf() < .07 + G.stats.luck * .03
	if crit:
		n *= 2.0
		big = true
	n = maxf(1, n)
	if G.by == 0:
		G.tally.best = maxi(G.tally.best, int(n))
	var col: Color = D.EL[el].mid if D.EL.has(el) else Color.WHITE
	if not quiet or randf() < .4 or crit:
		G.fx.text(mid() + Vector3(0, hgt * .8, 0), str(int(n)) + ("!" if crit else ""), Color("fff06a") if crit else col.lerp(Color.WHITE, .35), (1.5 if big else .95) + minf(.8, n / 300.0))
	if note != "":
		G.fx.text(mid() + Vector3(0, hgt + .9, 0), note, col, .8)
	if not quiet:
		Sfx.at("crit" if crit else "hit", global_position, -3)
		G.fx.hitstop = maxf(G.fx.hitstop, .03 if crit else .012)
	if G.net.client:   # the host keeps the score
		hp = maxf(.01, hp - n)
		flash = 1.0
		G.net.tell_to(1, "hurt", [nid, n, el, push, el2, er, cut, G.player.deeds])
	else:
		deed = G.player.deeds if G.by == 0 else -1
		take(n, el, el2, push, -1 if G.npc else (G.by if G.by != 0 else G.net.me))
	return n


## the part that counts
func take(n: float, el: String, el2: String, push: Vector3, who: int) -> void:
	if dead:
		return
	by = who
	if who > 0 and not mild:
		by_t = G.now
	hp -= n
	flash = 1.0
	if boss and G.duel.on and G.duel.wv and not G.net.client:
		G.duel.tally(who, minf(n, hp + n))
	if kind in G.NPC and who != -1 and n > 3 and not mild:      # one of you did that
		if scared < t and mad.is_empty():
			say(["Ow! What did I do?", "Careful with that!", "Help!", "Not the hat!", "Have you gone mad?"].pick_random(), 2.5)
		scared = t + 5.0
		if not G.net.client:
			G.life.crowd.harm(self, who, deed)
	elif kind == "local":
		scared = t + 5.0
		set("fear", -1)
	if d.has("wild") and team == 2:
		scared = t + 7.0
		if d.wild in ["proud", "calm"]:
			_angry()
	for e in [el, el2]:
		if e != "":
			_status(e, n)
	vel += push / d.m / maxf(.4, sc * .6)
	if push.y > 2:
		air = true
	tgt = null if team in [1, 3] else tgt
	think = minf(think, .1)
	if boss:
		G.ui.boss(self)
	if hp <= 0:
		die(n, el)


func _status(e: String, n: float) -> void:
	match e:
		"fire":
			st.erase("chill")
			put("burn", 4.0)
		"water": put("wet", 7.0); st.erase("burn")
		"ice":
			if has("chill") or has("wet"):
				put("frozen", 2.6)
			put("chill", 4.0)
		"storm": put("shock", .5)
		"earth": put("stag", .7)
		"wind": st.erase("burn")
		"nature": put("root", 1.6)
		"light": put("dazzle", 2.5)
		"shadow": put("curse", 6.0)
		"arcane": put("mark", 5.0)
		"poison": venom = mini(12, venom + 2)
		"metal": put("sunder", 5.0)
		"blood": put("bleed", 4.0)
		"void": put("heavy", 2.0)
		"time": put("slow", 4.0)


func die(n: float, el: String) -> void:
	if dead:
		return
	dead = true
	if G.now - cut_t > .3 or boss:   # something else finished it
		cut = null
	G.net.tell_die(self, n, el)
	if boss:
		G.main.saga.fell(self)
	var near: bool = by == G.net.me or by == 0 or global_position.distance_to(G.player.global_position) < 75.0
	if bar:
		bar.queue_free()
		bar = null
	G.creatures.erase(self)
	if team == 0:
		G.main.calmed(global_position)
	if G.duel.on and G.duel.wv:      # no pockets to empty in the ring
		if boss:
			G.ui.shout("%s falls!" % str(d.n).split(", ")[0], Color("ffb03a"))
			G.fx.flash(Color(1, .8, .5), .6)
			G.fx.boom(mid(), 12, d.get("el", "fire"), "light")
	elif not near:
		pass
	elif team in [0, 2] and by == -1:   # the villagers did it: loot, but no glory
		for i in d.drop:
			if randf() < d.drop[i] * .6:
				G.world.drop(i, mid())
	elif team in [0, 2]:
		var ov := n > maxhp * .8
		G.tally.kills += 1
		G.add_xp(int(d.xp * (2.5 if elite else 1.0)))
		G.fx.text(mid() + Vector3(0, 1.4, 0), "+%d xp" % int(d.xp * (2.5 if elite else 1.0)), Color("a8f0ff"), .7)
		G.quest_tick("slay", kind)
		G.quest_tick("element", el)
		for i in d.drop:
			if randf() < d.drop[i] + (.5 if elite else 0.0):
				G.world.drop(i, mid())
		if has("gold"):
			G.world.drop_gold(int(d.g * 5) + 10, mid())
		G.world.drop_gold(int(d.g * randf_range(.7, 1.5) * (3 if elite else 1)), mid())
		if by in [0, G.net.me]:
			G.player.on_kill(ov)
		if boss:
			G.main.boss_down(self)
	if kind in G.NPC:
		G.main.folk_down(self)
	elif kind == "woken":
		var wood: bool = "heartwood" in d.drop
		G.world.scatter("p_beam" if wood else "p_stone0", mid(), 10, 7, vel * .4, .9)
		G.fx.burst(mid(), "nature", 30, 6, .35, 1.2, 2)
	if d.snd != "": Sfx.at(d.snd, global_position, 2, .8)
	if cut is Vector4 and cut_ok and G.world.halves.body(self, cut, vel):
		G.fx.streaks(mid(), "light", 12, 9, .4, .3, Vector3.UP)
		for c in get_children():
			if c is GPUParticles3D:
				c.emitting = false
		create_tween().tween_callback(queue_free).set_delay(.6)
		return
	_fade(el)


func _fade(el: String) -> void:
	G.fx.burst(mid(), el if el != "" else "arcane", 30, 7, .3, .9)
	G.fx.puffs(mid(), .8 * sc, el if el != "" else "shadow", 8, .7, D.EL[el].edge if el != "" else Color(.3, .2, .4))
	if kind in ["golem"]:
		G.world.scatter("p_stone0", mid(), 12, 8, vel * .5, .7)
	for m in mats:
		m.next_pass = null
		m.set_shader_parameter("dissolve_col", D.EL[el].hot if el != "" else Color.WHITE)
	var f := func(v): mp("dissolve", v)
	var tw := create_tween()
	tw.tween_method(f, 0.0, 1.0, .7)
	tw.tween_callback(queue_free)


## turned into a chicken
func poly(dur: float) -> void:
	if boss or kind == "chicken":
		return
	put("poly", dur)
	if G.net.live:
		G.net.tell("poly", [nid, dur])
	poly_(0.0)


func poly_(dur: float) -> void:
	if dur > 0:
		st["poly"] = maxf(st.get("poly", 0.0), G.now + dur)
	if alt == null:
		alt = G.model("chicken")
		add_child(alt)
		alt.scale = Vector3.ONE * 1.5
	alt.visible = true
	mdl.visible = false
	G.fx.burst(mid(), "arcane", 26, 6, .3, .7)
	G.fx.puffs(mid(), .8, "arcane", 7, .6, Color("ffe0f8"))
	Sfx.at("cluck", global_position, 3)


# ------------------------------------------------------------ living
func _process(dt: float) -> void:
	dt *= G.ts
	if dead or dt <= 0:
		return
	if G.net.client:
		_puppet(dt)
		return
	t += dt
	if kind in G.NPC:
		var far: bool = G.net.gap(global_position) > 150
		visible = not far
		if far:
			return
		hp = minf(maxhp, hp + dt * 7)
		if kind == "wizard":
			_mark()
	flash = maxf(0, flash - dt * 7)
	_shade()
	if life > 0:
		life -= dt
		if life <= 0:
			die(0, "light")
			return
	tickd -= dt
	if tickd <= 0:
		tickd = .5
		if has("burn"):
			_ache(4.0)
			G.fx.burst(mid(), "fire", 6, 2, .3, .6)
		if venom > 0 and not dead:
			_ache(1.6 * venom)
			venom -= 1
			G.fx.burst(mid(), "poison", 4, 1.5, .24, .7)
		if has("bleed") and not dead:
			var got := _ache(3.5) * .3
			if G.net.pals.has(by):
				G.net.tell_to(by, "mend", [got])
			else:
				G.player.heal(got, false)
		if dead:
			return
	var poly_ := has("poly")
	if alt and alt.visible and not poly_:
		alt.visible = false
		mdl.visible = true
	var mv := 1.0
	if has("chill") or has("slow"): mv *= .5
	if has("heavy"): mv *= .6
	var stuck := has("frozen") or has("root") or has("stag") or has("shock") or has("gold") or has("float") or has("bubble") or has("dance") or has("redmoon")
	var fly: float = 0.0 if poly_ else d.get("fly", 0.0)
	var gnd: float = floor_(global_position, 14.0 if fly > 0 else 1.6)
	if d.get("wild", "") == "bird":
		fly = perch
	if kind == "fish" and not poly_ and not has("float") and not has("bubble") and not has("frozen"):
		_swim(dt)
		return
	if not poly_ and _own(dt, mv, stuck):
		return
	var f: Vector3 = G.magic.force(global_position + Vector3(0, .5, 0), G.prey(self) or own_ != 0 and own_ != G.net.me, team != 3 and not G.net.pals.has(own_) or team == 0) if G.fields.size() > 0 else Vector3.ZERO
	if f != Vector3.ZERO and not ghost and G.prey(self):
		vel += f * dt * (.25 if boss else clampf(1.6 / d.m, .3, 1.6))
		if f.y > 14:
			air = true
	if has("float"):
		air = true
		vel.y = lerpf(vel.y, 2.4 if global_position.y < gnd + 7 else 0.0, dt * 4)
		rotation.x += dt * .8
	elif has("bubble"):
		air = true
		vel = vel.lerp(Vector3(sin(t) * .6, 1.6, cos(t) * .6), dt * 3)
	else:
		rotation.x = lerp_angle(rotation.x, 0, minf(1, dt * 6))
	want = Vector3.ZERO
	if not stuck:
		_ai(dt, mv, fly, poly_)
	var hv := Vector3(vel.x, 0, vel.z)
	if not air:
		hv = hv.lerp(want * mv, minf(1, dt * (7 if has("root") == false else 14)))
	else:
		hv = hv.lerp(hv * .9, minf(1, dt))
	vel.x = hv.x
	vel.z = hv.z
	if fly > 0 and not air:
		vel.y = lerpf(vel.y, (gnd + fly * sc + sin(t * 2 + phase) * .25 - global_position.y) * 3.0, minf(1, dt * 5))
	elif not has("float") and not has("bubble"):
		vel.y -= 22 * dt
	var np := global_position + vel * dt
	if not air and fly == 0:
		np = G.world.push_out(np, rad)
	if team in [1, 3]:   # friends do not stand inside each other, or you
		for c in _by_me():
			if c != self and c.team == team and not c.dead and c.kind != "player":
				var q = np - c.global_position
				if absf(q.y) < 2.0:
					q.y = 0
					var l = q.length()
					var m: float = (rad + c.rad) * 1.05
					if l < m:
						if l < .02:      # on the very same spot: one goes this way, the other that way
							var a := float((get_instance_id() + c.get_instance_id()) % 628) * .01
							q = Vector3(cos(a), 0, sin(a)) * (.02 if get_instance_id() < c.get_instance_id() else -.02)
							l = .02
						np += q / l * (m - minf(l, m)) * minf(1.0, dt * 14)
		var qp = np - G.net.near_folk(np).global_position
		if Vector2(qp.x, qp.z).length() < rad + .45 and absf(qp.y) < 1.8:
			qp.y = 0
			np += qp.normalized() * dt * 4.0
	if fly == 0 and not poly_:
		np = G.terrain.stop(global_position, np, 1.4 + rad)
	if G.terrain.slabs.live.size() > 0 and fly == 0:
		np += G.terrain.slabs.drift(np) * Vector3(1, 0, 1) * dt
	if deck_v != Vector3.ZERO and not air:      # carried along
		np += deck_v * dt
	gnd = floor_(np, 14.0 if fly > 0 else 1.6)
	var wat: float = G.terrain.pond(np.x, np.z, np.y)
	if gnd < wat - wade and fly == 0:   # they float, and go where it goes
		gnd = wat - wade
		if not ghost and not boss:
			vel += G.terrain.water.current(np.x, np.z).limit_length(12) * dt * 6.0
	if np.y <= gnd + .02 and (fly == 0 or air):
		if air and vel.y < -13 and not boss:
			var hurt := (-vel.y - 11) * 5.0 * (3.0 if has("heavy") else 1.0)
			np.y = gnd
			global_position = np
			air = false
			G.fx.dust(np, 1.4 * sc)
			G.fx.ring(np, 2.4 * sc, "earth", .3, .2)
			G.terrain.dent(np, 1.4 * sc, .6)
			vel.y = 0
			_mishap(hurt, "earth")
			if dead:
				return
		np.y = gnd
		vel.y = maxf(vel.y, 0)
		air = false
	elif np.y > gnd + .35 and fly == 0:
		air = true
	elif fly > 0 and air and vel.y < 3 and np.y > gnd + 1:
		air = false
	np.x = clampf(np.x, -G.EDGE, G.EDGE)
	np.z = clampf(np.z, -G.EDGE, G.EDGE + 4096.0)
	global_position = np
	if not boss and fly == 0 and G.world.in_lava(np):
		vel.y = 12.0
		air = true
		G.fx.burst(np, "fire", 12, 7, .4, .7)
		_mishap(45, "fire")
		if dead:
			return
	if stuck == false:
		var look := want
		if tgt and wind > 0 and is_instance_valid(tgt):
			look = tgt.global_position - global_position
		if Vector2(look.x, look.z).length() > .2:
			rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), minf(1, dt * 8)) if turn_k >= 8.0 else rotate_toward(rotation.y, atan2(look.x, look.z), dt * turn_k)
	if not has("frozen") and not has("gold") and not has("shock") or has("dance"):
		_anim(dt, hv.length())
	_looks(dt)


var deck_v := Vector3.ZERO


## what is under it: the land, or whatever somebody built on it, or a whale
func floor_(p: Vector3, down := 1.6) -> float:
	var g: float = G.terrain.walk(p.x, p.z, p.y)
	deck_v = Vector3.ZERO
	if p.y > g + .3:
		var y: float = G.terrain.built(p, 1.0, down)
		if y > g:
			deck_v = G.terrain.deck_v
			return y
	return g


## who might be standing in the way
func _by_me() -> Array:
	return G.creatures


## burning, poisoned, bleeding: priced by whoever caused it
func _ache(n: float) -> float:
	var was := G.by
	G.by = by if by != 0 else (-1 if kind in G.NPC else G.net.me)
	mild = true
	n = damage(n * G.net.pw(by), "", Vector3.ZERO, "", true)
	mild = false
	G.by = was
	return n


## a fall, lava, something coming down: nobody's fault, unless somebody has just sent it flying
func _mishap(n: float, el: String, push := Vector3.ZERO) -> void:
	if not kind in G.NPC:
		damage(n, el, push)
		return
	var was := G.by
	G.by = blame()
	mild = true
	damage(n, el, push)
	mild = false
	G.by = was


func blame() -> int:
	return by if by > 0 and G.now - by_t < 5.0 else -1


func _looks(dt: float) -> void:
	mp("tint", Color(1, .74, .15, 1)) if has("gold") else null
	if st.has("gold") and not has("gold"):
		st.erase("gold")
		mp("tint", mk[1])
	mdl.position.x = sin(t * 70) * .05 if has("shock") or (wind > 0 and kind == "golem") else 0.0
	mdl.scale = mdl.scale.lerp(Vector3.ONE * sc * (.28 if has("shrink") else 1.0), minf(1, dt * 8))
	hgt = d.h * sc / d.s * (.3 if has("shrink") else 1.0)
	_bar()


func _bar() -> void:
	if hp >= maxhp or boss or ghost:
		if bar:      # well again
			bar.visible = false
		return
	if bar == null:
		bar = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.1, .13)
		bar.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bar.gdshader")
		bar.material_override = m
		bar.visibility_range_end = 24.0 if kind in G.NPC else maxf(45.0, hgt * 14.0)      # not from the other end of town
		add_child(bar)
	bar.visible = true
	bar.global_position = global_position + Vector3(0, hgt * 2.0 + .55, 0)
	bar.material_override.set_shader_parameter("v", hp / maxhp)
	bar.material_override.set_shader_parameter("col", Color("7cf08a") if team == 1 else Color("ff8ad8") if team == 3 else (Color("ffb03a") if elite else Color("ff5a5a")))


func _find() -> void:
	if team == 0:
		tgt = null
		if lost > 0:
			return
		var bd := 24.0 if not elite else 30.0
		if boss:
			bd = 75.0
		for pl in G.net.folk():
			if not pl.dead and not pl.hidden() and pl.global_position.distance_to(global_position) < bd:
				tgt = pl
				bd = pl.global_position.distance_to(global_position)
		for c in G.creatures:
			if c.team in [1, 3] and not c.kind in ["player", "trader"] and not c.dead and c.global_position.distance_to(global_position) < bd * .8:
				tgt = c
				bd = c.global_position.distance_to(global_position)
		if has("charm"):
			tgt = G.magic.nearest(global_position, 20, 0, [self])
	elif kind == "wizard":
		tgt = _foe(post, 38)
	elif team in [1, 3]:
		tgt = _foe(global_position, 22)


func _angry() -> void:
	if team != 2:
		return
	team = 0
	cd = .6
	tgt = G.net.near_folk(global_position)
	think = 2.0
	G.net.act(self, "angry")
	growl()


func growl() -> void:
	G.fx.text(mid() + Vector3(0, hgt + .6, 0), "!", Color("ff8a5a"), 1.8)
	Sfx.at(d.snd, global_position, 0)


## a gold mark over anyone with something to ask
var mark_n: Label3D
func _mark() -> void:
	var on: bool = not G.sandbox and G.life.ready(get_meta("id", ""))
	if mark_n == null:
		if not on:
			return
		say("", 0.01)
		mark_n = say_n.duplicate()
		mark_n.text = "!"
		mark_n.font_size = 120
		mark_n.modulate = Color("ffd23a")
		add_child(mark_n)
	mark_n.visible = on and talk_t <= 0
	mark_n.position.y = hgt * 2 + .7 + sin(t * 2.4) * .08


func say(s: String, sec := 3.5) -> void:
	if say_n == null:
		say_n = Label3D.new()
		say_n.font = G.ui.f_body
		say_n.font_size = 44
		say_n.outline_size = 16
		say_n.pixel_size = .0055
		say_n.width = 620
		say_n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		say_n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		say_n.modulate = Color("fff4dc")
		say_n.outline_modulate = Color("2a1838")
		say_n.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		add_child(say_n)
	say_n.text = s
	say_n.position.y = hgt * 2 + .55
	say_n.visible = true
	talk_t = sec


## somebody's animal: it only runs from you if you have hurt it
const KEPT := ["cow", "pig", "sheep", "packcamel", "chicken", "horse"]
func kept() -> bool:
	return pen > 0 or kind in KEPT


## deer bolt, foxes slip away, birds take off, and boars take it personally
var pen := 0.0          # how far from home it may go: farm animals stay on the farm
func _wild_ai(dt: float, sp: float) -> void:
	var w: String = d.wild
	var pl = G.net.near_folk(global_position)
	var away: Vector3 = global_position - pl.global_position
	away.y = 0
	var dist := away.length()
	var see: float = 0.0 if pl.hidden() or pl.dead else d.see * (1.0 if pl.vel.length() > 7 else (.75 if pl.vel.length() > 2 else .45))
	if w == "proud":
		if dist < see:
			_angry()
			return
	elif dist < see and scared < t and not kept():      # (those that live with people know people)
		scared = t + randf_range(2.0, 3.6)
		if w == "bird" or randf() < .3:
			Sfx.at(d.snd, global_position, -6, randf_range(.9, 1.2))
	var run := scared > t
	var a := floorf((t + phase) / 3.6) * 2.4 + phase
	var idle := fmod(t + phase, 3.6) > 1.5
	match w:
		"bird":
			perch = move_toward(perch, 11.0 if run else 0.0, dt * (5.0 if run else 2.4))
			if run or perch > .4:
				want = (away.normalized() * .6 + Vector3(cos(a), 0, sin(a)) * .6) * sp
				if perch > .3: air = false
			elif not idle:
				want = Vector3(cos(a), 0, sin(a)) * .8
		"drift":
			want = Vector3(cos(t * .7 + phase), 0, sin(t * .9 + phase * 2)) * sp * (1.0 if kind == "moth" else .5)
			if home.distance_to(global_position) > 9:
				want = (home - global_position).normalized() * sp
		"hop":
			if (run or not idle) and not air and fmod(t + phase, .62 if run else 1.3) < dt * 1.5:
				var v := away.normalized() if run else Vector3(cos(a), 0, sin(a))
				vel = v * (sp if run else sp * .4)
				vel.y = 5.2 if run else 3.4
				air = true
			want = Vector3(vel.x, 0, vel.z) if air else Vector3.ZERO
		"side":
			var v := away.normalized().cross(Vector3.UP) if run else Vector3(cos(a), 0, sin(a))
			want = v * (sp if run else (0.0 if idle else .7))
		_:
			if run:
				want = (away.normalized() + away.normalized().cross(Vector3.UP) * sin(t * 1.7 + phase) * .5).normalized() * sp
				var q: Vector3 = global_position + want.normalized() * 3.0
				if G.terrain.h(q.x, q.z) < .3:   # not into the lake
					want = want.rotated(Vector3.UP, 1.6 * signf(sin(phase)))
			elif not idle:
				want = Vector3(cos(a), 0, sin(a)) * (minf(sp, 8.0) * .14)
			if pen > 0:
				var back := home - global_position
				back.y = 0
				if back.length() > pen * (1.0 if run else .8):
					want = back.normalized() * (sp * .6 if run else 1.0)


var wag_p := 0.0     # where a tail is in its swing
var wag_t := 0.0
var gasp := 0.0      # how long a fish has been out of the water


## swings on from where it is, at whatever pace
func _wag(pace: float) -> float:
	wag_p = fposmod(wag_p + clampf(t - wag_t, 0.0, .1) * pace, TAU)
	wag_t = t
	return wag_p


## on its side, bending double, until it has nothing left
func _thrash(dt: float) -> void:
	var k := clampf(1.0 - (gasp - 6.0) / 3.5, 0.0, 1.0) * (.55 + .45 * signf(sin(t * 2.3 + phase)))
	mdl.rotation.z = lerpf(mdl.rotation.z, 1.45 if sin(phase * 7.0) > 0 else -1.45, minf(1, dt * 7))
	mdl.rotation.x = lerpf(mdl.rotation.x, 0.0, minf(1, dt * 7))
	var s := sin(_wag(26.0)) * k
	b("tail", 0, s * 1.15, 0)
	b("body", 0, -s * .55, 0)


func _swim(dt: float) -> void:
	var pl: Vector3 = G.net.near_folk(global_position).global_position
	var away := global_position - pl
	away.y = 0
	if away.length() < d.see:
		scared = t + 1.6
	var a := floorf((t + phase) / 2.6) * 2.4 + phase
	var v = Vector3(cos(a), 0, sin(a)) * d.sp * .5
	if scared > t:
		v = away.normalized() * d.sp * 2.4
	var q = global_position + v.normalized() * 2.0
	var wat: float = G.terrain.pond(global_position.x, global_position.z, global_position.y)
	var gnd: float = G.terrain.under(global_position.x, global_position.z, global_position.y)
	if wat < gnd + .25:      # left high and dry: it flops about until water comes, or it does not
		if gasp <= 0:
			gasp = randf() * 1.5      # not all of them in step
		gasp += dt
		vel.x = lerpf(vel.x, 0.0, minf(1, dt * 3))
		vel.z = lerpf(vel.z, 0.0, minf(1, dt * 3))
		vel.y -= 18 * dt
		global_position += vel * dt
		if global_position.y <= gnd + .12 and vel.y < 0:
			if vel.y < -6.0:
				G.fx.dust(global_position, .5)
				Sfx.at("splash", global_position, -14, 1.9)
			global_position.y = gnd + .12
			vel = Vector3.ZERO
			if gasp < 9.0 and randf() < .75 - gasp * .05:      # less and less of it
				vel = Vector3(randf_range(-1.4, 1.4), randf_range(1.6, 3.6) * (1.0 - gasp * .07), randf_range(-1.4, 1.4))
				rotation.y += randf_range(-1.6, 1.6)
		_thrash(dt)
		if hp < maxhp: _bar()
		if gasp > 12.0 and hp > 0 and not ghost:
			die(1.0, "")
		return
	gasp = 0.0
	mdl.rotation.z = lerpf(mdl.rotation.z, 0.0, minf(1, dt * 6))
	if G.terrain.pond(q.x, q.z) < G.terrain.h(q.x, q.z) + 1.1:
		phase += 1.3
		v = Vector3.ZERO
	vel = vel.lerp(v, minf(1, dt * 3))
	if air:
		vel.y -= 16 * dt
		if global_position.y < wat - .3 and vel.y < 0:
			air = false
			G.fx.burst(global_position, "water", 14, 5, .25, .6)
			Sfx.at("splash", global_position, -10, 1.6)
	else:
		vel.y = (maxf(wat - .38, gnd + .1) - global_position.y) * 4.0
		if randf() < dt * .06:
			air = true
			vel.y = 6.0
			G.fx.burst(global_position, "water", 14, 5, .25, .6)
			Sfx.at("splash", global_position, -10, 1.6)
	global_position += vel * dt
	if Vector2(vel.x, vel.z).length() > .3:
		rotation.y = lerp_angle(rotation.y, atan2(vel.x, vel.z), minf(1, dt * 5))
	mdl.rotation.x = -clampf(vel.y * .2, -.9, .9) if air else 0.0
	b("tail", 0, sin(_wag(8 + vel.length() * 3)) * .6, 0)
	b("body", 0, sin(wag_p + 1.5) * .14, 0)
	if hp < maxhp: _bar()


func _ai(dt: float, mv: float, fly: float, poly_: bool) -> void:
	think -= dt
	if think <= 0:
		think = randf_range(.4, .8)
		_find()
	if tgt != null and (not is_instance_valid(tgt) or tgt.dead):
		tgt = null
	var sp: float = d.sp * (1.0 if not elite else 1.15)
	if lost > 0:
		lost -= dt
	if team == 2 and d.has("wild") and not poly_:
		_wild_ai(dt, sp)
		return
	if poly_ or team == 2:
		if fmod(t + phase, 3.2) < 1.3:
			var a := floorf((t + phase) / 3.2) * 2.4 + phase
			want = Vector3(cos(a), 0, sin(a)) * sp * (1.4 if poly_ else .5)
		var close: Vector3 = G.net.near_folk(global_position).global_position
		if close.distance_to(global_position) < 3.0 and (vel.length() < 5):
			want = (global_position - close).normalized() * 5.0
			if randf() < dt * 1.5:
				Sfx.at("cluck", global_position, -6)
		return
	if kind == "wizard" and scared > t:
		tgt = null
		_run_off()
		return
	var mine: bool = G.life.partner == self and G.ui.open == "talk"
	if kind == "wizard" and (mine or chat_t > t):   # it is rude to run off mid-sentence
		tgt = null
		want = Vector3.ZERO
		var me: Vector3 = G.player.global_position if mine else G.net.near_folk(global_position).global_position
		rotation.y = lerp_angle(rotation.y, atan2(me.x - global_position.x, me.z - global_position.z), .12)
		return
	if tgt == null:
		if kind == "wizard":
			_stroll(sp)
			return
		var pet := team in [1, 3]
		var boss_ = G.net.lead(self)
		var hm: Vector3 = boss_.global_position + Vector3(cos(phase), 0, sin(phase)) * 3.2 if pet else home
		if pet and hm.distance_to(global_position) > 55 and not boss:   # catches up when you are not looking
			global_position = G.terrain.at(hm + G.disc(4) + (G.player.facing() if boss_ == G.player else boss_.facing()) * -8)
		var dh := hm - global_position
		dh.y = 0
		if dh.length() > (1.6 if pet else 9.0):
			want = dh.normalized() * sp * (1.0 if pet else .6)
		elif team == 0 and fmod(t + phase, 5.0) < 1.6:
			var a := floorf((t + phase) / 5.0) * 1.7 + phase
			want = Vector3(cos(a), 0, sin(a)) * sp * .45
		return
	var to: Vector3 = tgt.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	var reach: float = d.get("rng", 1.0 + rad + (1.0 if kind == "golem" else .35))
	if has("dazzle"):
		want = Vector3(cos(t * 3 + phase), 0, sin(t * 3 + phase)) * sp * .6
		return
	cd -= dt * mv
	if wind > 0:
		wind -= dt * mv
		if wind <= 0:
			G.net.act(self, "attack")
			_attack(to, dist)
			atk = 1.0
			cd = {"golem": 2.4, "dragon": 1.5, "wraith": 2.2, "imp": 2.0}.get(kind, 1.5) * randf_range(.8, 1.3)
		return
	if dist > reach * .92:
		want = flat.normalized() * sp
		if kind == "gloop" or kind == "shroom" and dist < 6:
			want *= 1.0 + .6 * maxf(0, sin(t * 6 + phase))
	elif d.has("rng"):
		var s := flat.normalized().cross(Vector3.UP) * (1 if sin(phase + floorf(t / 3)) > 0 else -1)
		want = s * sp * .6 + (flat.normalized() * -sp * .5 if dist < reach * .4 else Vector3.ZERO)
	if dist < reach * 1.05 and cd <= 0 and absf(to.y) < reach + 3:
		if _choose(to, dist):
			return
		wind = {"golem": .75, "dragon": .8, "wraith": .6, "imp": .45, "shroom": .5}.get(kind, .35)
		windup()
		if kind in ["golem", "dragon"]:
			G.net.act(self, "wind")
	if kind == "wizard" and global_position.distance_to(post) > 30:
		want = (post - global_position).normalized() * sp
	# personal space
	for c in G.creatures:
		if c != self and not c.dead:
			var q: Vector3 = global_position - c.global_position
			q.y = 0
			var l: float = q.length()
			if l < rad + c.rad and l > .01:
				want += q / l * 3.0


## beasts and bosses have moves of their own (beast.gd)
func _choose(_to: Vector3, _dist: float) -> bool:
	return false


func _own(_dt: float, _mv: float, _stuck: bool) -> bool:
	return false


func move(_n: String, _p: Vector3, _sd: int) -> void:
	pass


func power() -> float:
	var dm: float = d.dmg * (1.0 + (G.level - 1) * .05 + (G.day - 1) * .06) * (1.6 if elite else 1.0) * might
	if team in [1, 3]:
		dm = maxf(d.dmg, 6) * 2.2 * (G.net.pw(own_) if kind != "wizard" else 1.0 + G.level * .05)
	return dm


## fair warning
func windup() -> void:
	if kind == "golem" and tgt != null:
		G.fx.decal(tgt.global_position, 3.4 * sc, 4, "fire", .8, 0, 1.6)
	elif kind == "dragon":
		Sfx.at("roar", global_position, 8, .8)


## on the friend's screen the same blow is only a picture
func _mag():
	return G.net.gmag if G.net.client else G.magic


func _attack(to: Vector3, dist: float) -> void:
	var T = G.net.still_t if G.net.client else G.terrain
	var W = G.net.still_w if G.net.client else G.world
	var dm := power()
	if tgt == null or not is_instance_valid(tgt):
		return
	var pdir := to.normalized()
	if G.main.legends.peek.size() > 0 and enemy(G.player):
		G.main.legends.ape_beast(self)
	match kind:
		"wizard": _duel(dm)
		"woken":
			var p: Vector3 = global_position + Vector3(sin(rotation.y), 0, cos(rotation.y)) * (rad + .8)
			G.fx.ring(p, 1.8 + rad * 1.6, "nature", .35)
			G.fx.dust(p, 1.4)
			G.fx.shake(.18, p)
			Sfx.at("boom_s", p, -4, .9)
			_area(p, 1.5 + rad * 1.3, dm, "nature", 9)
		"golem":
			var p: Vector3 = global_position + Vector3(sin(rotation.y), 0, cos(rotation.y)) * 2.2 * sc
			G.fx.ring(p, 4.2 * sc, "earth", .45)
			G.fx.dust(p, 2.4 * sc)
			G.fx.shake(.45, p)
			Sfx.at("boom_s", p, 4)
			T.crater(p, 2.0 * sc, 1.0 * sc)
			W.scatter("p_stone0", p, 7, 6, Vector3.ZERO, .5)
			W.hurt(p, 2.4 * sc, 70, "earth")
			_area(p, 3.4 * sc, dm, "earth", 11)
		"wraith", "imp":
			var n := 3 if elite else 1
			for i in n:
				var q: Vector3 = (tgt.mid() - mid()).normalized().rotated(Vector3.UP, (i - (n - 1) * .5) * .22)
				_shot(mid() + q * .8, q * (15 if kind == "wraith" else 19), d.el, dm, 1.4, .30 * sc / d.s)
		"dragon":
			if randf() < .55 or dist > 22:
				for i in 7:
					if dead or not is_instance_valid(tgt):
						return
					var o := global_position + Vector3(0, 3.4, 0) + Vector3(sin(rotation.y), 0, cos(rotation.y)) * 4.4
					var q: Vector3 = (tgt.mid() - o).normalized() + G.rv(.09)
					_shot(o, q * 27, "fire", dm * .6, 3.4, .75)
					await G.wait(.16)
			else:
				var p: Vector3 = G.terrain.surf(tgt.global_position)
				G.fx.decal(p, 7, 0, "fire", 1.2, .5)
				await G.wait(.9)
				if dead:
					return
				G.fx.boom(p, 7, "fire")
				T.crater(p, 5, 2.6)
				_mag().ground(p, 5, "fire")
				_area(p, 7, dm * 1.3, "fire", 16)
		_:
			if dist < 1.3 + rad + (tgt.rad if tgt.kind != "player" else .4) + 1.0:
				G.net.bite(tgt, dm, "poison" if kind == "shroom" else "", pdir * 7 + Vector3(0, 3.5, 0), self)
				if kind == "shroom":
					G.fx.puffs(mid(), 1.2, "poison", 8, .8, Color("a8d05a"))
				else:
					Sfx.at(d.snd, global_position, -2)


## each villager fights in their own style
func _duel(dm: float) -> void:
	if tgt.kind == "player":
		_scold()
		return
	var a: Vector3 = tgt.mid()
	var o := mid() + (a - mid()).normalized() * .7 + Vector3(0, .35, 0)
	var s := {"el": el, "el2": "", "tw": [], "size": 1.0, "dmg": dm / maxf(.1, G.power()), "form": "bolt", "npc": true}
	Sfx.at(D.EL[el].snd, o, -5, 1.1)
	G.fx.burst(o, el, 10, 4, .22, .4)
	match int(phase * 10) % 4:
		0: _mag().shoot(o, (a - o).normalized() * 34, s, 1.6, 2.0, .3).homing = 4.0
		1:
			for i in 4:
				if dead or not is_instance_valid(tgt): return
				var q: Node3D = _mag().shoot(o, ((tgt.mid() - o).normalized() + G.rv(.16) + Vector3(0, .15, 0)).normalized() * 24, s, .5, 1.2, .17)
				q.homing = 6.0
				q.soft = true
				await G.wait(.09)
		2:
			var g: Vector3 = tgt.global_position
			G.fx.bolt(g + Vector3(0, 16, 0), g, el, .2, .25)
			for c in _mag().foes(g, 2.6):
				_mag().strike(c, s, 1.4, Vector3(0, 5, 0))
			G.fx.boom(g + Vector3(0, .5, 0), 1.5, el)
		_:
			for i in [-1, 0, 1]:
				var q: Node3D = _mag().shoot(o, (a - o).normalized().rotated(Vector3.UP, i * .16) * 30, s, .7, 1.4, .22)
				q.soft = i != 0


## for somebody with a staff who went too far: three sharp ones, and no more than they deserve
func _scold() -> void:
	var o = mid() + Vector3(0, .35, 0) + (tgt.mid() - mid()).normalized() * .7
	var dm: float = d.dmg * (1.0 + G.level * .05)
	Sfx.at(D.EL[el].snd, o, -5, 1.1)
	G.fx.burst(o, el, 10, 4, .22, .4)
	for i in 3:
		if dead or tgt == null or not is_instance_valid(tgt):
			return
		var a: Vector3 = tgt.mid() + tgt.vel * clampf(tgt.mid().distance_to(o) / 30.0, 0, .5)
		_shot(o, ((a - o).normalized() + G.rv(.05)).normalized() * 30.0, el, dm * .42, 1.0, .22)
		await G.wait(.14)


## off duty: potter about, look at people, comment on the weather
func _run_off() -> void:
	var w = (global_position - G.net.near_folk(global_position).global_position) * Vector3(1, 0, 1)
	want = w.normalized().rotated(Vector3.UP, sin(t * 1.7 + phase) * .6) * d.sp * 1.5


func _stroll(sp: float) -> void:
	var pr = G.net.near_folk(global_position)
	var pl: Vector3 = pr.global_position
	var to := post - global_position
	to.y = 0
	if pl.distance_to(global_position) < 6.0 and not pr.hidden():
		rotation.y = lerp_angle(rotation.y, atan2(pl.x - global_position.x, pl.z - global_position.z), .08)
		return
	if to.length() > 7.0:
		want = to.normalized() * sp * .5
	elif fmod(t + phase * 3, 9.0) < 3.0:
		var a := floorf((t + phase * 3) / 9.0) * 1.9 + phase
		want = Vector3(cos(a), 0, sin(a)) * sp * .35


func _area(p: Vector3, r: float, dm: float, el: String, kb: float) -> void:
	if G.net.client:
		return
	for c in [G.player] + G.creatures:
		if enemy(c) and c.global_position.distance_to(p) < r + (c.rad if c.kind != "player" else 0.0):
			G.net.bite(c, dm, el, (c.global_position - p).normalized() * kb + Vector3(0, 6, 0), self)


func _shot(p: Vector3, v: Vector3, el: String, dm: float, r: float, size: float) -> void:
	var s := {"el": el, "el2": "", "tw": [], "size": 1.0, "dmg": dm}
	var q = _mag().shoot(p, v, s, 0.0, r, size)
	q.foe = true
	q.src = self
	q.show = G.net.client
	q.dmg_foe = dm
	q.life = 3.0
	Sfx.at(D.EL[el].snd, p, -4, 1.2)


# ------------------------------------------------------------ procedural animation
func _anim(dt: float, sp: float) -> void:
	atk = maxf(0, atk - dt * 2.6)
	wind0 = maxf(wind0, wind) if wind > 0 else .01
	var goal := 0.0
	if wind > 0:
		goal = smoothstep(0.0, 1.0, 1.0 - wind / wind0)
		goal = goal * 1.08 - sin(goal * PI) * .10   # a small dip first, then up
	ws = lerpf(ws, goal, minf(1, dt * (14.0 if goal > ws else 20.0)))
	ats = lerpf(ats, sin(minf(1.0, atk) * PI * .5), minf(1, dt * (30.0 if atk > ats else 12.0)))
	_feel(dt)
	_act_pose(dt)
	var w := ws
	var go := clampf(sp / 3.0, 0, 1.3)
	var p := t * (4.0 + sp * 1.7) + phase
	if has("dance"):
		var q := t * 8.0
		rotation.y += dt * 5 * sin(t * 2)
		mdl.position.y = absf(sin(q)) * .3
		for n in ["armL", "armR", "foreL", "foreR"]:
			b(n, sin(q + n.length()) * .8, 0, (2.4 if n.ends_with("L") else -2.4) * absf(sin(q * .5)))
		b("legL", sin(q) * .5); b("legR", -sin(q) * .5); b("body", 0, 0, sin(q) * .25); b("chest", 0, sin(q) * .3, sin(q) * .2); b("cap", 0, 0, -sin(q) * .3); b("top", 0, 0, sin(q) * .4)
		return
	mdl.position.y = 0
	if alt and alt.visible:
		alt.position.y = absf(sin(p * 2)) * .12 * go
		alt.rotation.z = sin(p * 2) * .15 * go
		return
	if talk_t > 0:
		talk_t -= dt
		if talk_t <= 0 and say_n:
			say_n.visible = false
	_pose(p, go, w, sp)


func _pose(p: float, go: float, w: float, sp: float) -> void:
	match kind:
		"deer", "fox", "wolf", "boar", "horse", "cow", "pig", "goat", "monkey": _quad(p, go, w, sp)
		"bear", "icebear":
			_quad(p * .72, go, w, sp)
			var up := ws                # up on its hind legs, and down with both paws
			if up > .02 or ats > .02:
				b("body", -.95 * up + .15 * ats); b("legBL", .95 * up); b("legBR", .95 * up)
				b("legFL", -.9 * up - .5 * ats, 0, .35 * up); b("legFR", -.9 * up - .5 * ats, 0, -.35 * up); b("shinFL", -.6 * up); b("shinFR", -.6 * up)
				b("neck", .45 * up); b("head", .35 * up)
				mdl.position.y += .32 * up * sc
		"elephant":
			_quad(p * .5, go * .8, w * .5, minf(sp, 4.2))
			b("trunk", sin(t * .9 + phase) * .14 - w * .9 + graze_k * .35, 0, sin(t * .7 + phase) * .22)
			b("earL", 0, sin(t * 1.3 + phase) * .28 + .10 + go * .1); b("earR", 0, -sin(t * 1.3 + phase) * .28 - .10 - go * .1)
		"rabbit":
			var up := clampf(vel.y * .12, -.6, .6) if air else 0.0
			b("body", -up * .8); b("legBL", up * 1.6); b("legBR", up * 1.6); b("legFL", -up * 1.2); b("legFR", -up * 1.2)
			b("head", up * .5 + (.35 if fmod(t + phase, 5.0) > 3.0 and not air else 0.0), sin(t * .8 + phase) * .3); b("earL", -.1 - go * .4 + sin(t * 3 + phase) * .06, 0, .1); b("earR", -.1 - go * .4 + sin(t * 2.6) * .08, 0, -.1)
		"frog":
			var up := clampf(vel.y * .2, -.8, 1.0) if air else 0.0
			b("body", -up * .35); b("legBL", up * 1.3, -up * .7, 0); b("legBR", up * 1.3, up * .7, 0); b("legFL", up * .9); b("legFR", up * .9)
			mdl.scale = Vector3(sc, sc * (1.0 + sin(t * 3 + phase) * .04), sc)
		"crab":
			for i in 3:
				b("leg%dL" % i, 0, 0, sin(p * 2 + i * 2.0) * .4 * go); b("leg%dR" % i, 0, 0, -sin(p * 2 + i * 2.0 + 1.0) * .4 * go)
			b("armL", -.2 - absf(sin(t * 1.4 + phase)) * .5, 0, .1); b("armR", -.2 - absf(sin(t * 1.1 + phase)) * .5, 0, -.1)
			rotation.y = atan2(vel.x, vel.z) + PI / 2 if sp > .4 else rotation.y
		"lizard":
			b("body", 0, sin(p * 1.6) * .22 * go); b("head", 0, -sin(p * 1.6) * .25 * go + sin(t + phase) * .2); b("tail", 0, sin(p * 1.6 - 1) * .5 * go + sin(t * 1.4) * .15); b("tail2", 0, sin(p * 1.6 - 2) * .7 * go + sin(t * 1.4 - 1) * .25)
			b("legFL", 0, sin(p * 1.6) * .7 * go); b("legBR", 0, -sin(p * 1.6) * .7 * go); b("legFR", 0, sin(p * 1.6) * .7 * go); b("legBL", 0, -sin(p * 1.6) * .7 * go)
		"bird":
			var fl := sin(t * 22 + phase)
			if perch > .25:
				b("wingL", 0, 0, fl * .8); b("wingR", 0, 0, -fl * .8); b("tipL", 0, 0, sin(t * 22 + phase - .8) * .5); b("tipR", 0, 0, -sin(t * 22 + phase - .8) * .5); b("body", .15); b("legL", 1.0); b("legR", 1.0); b("head", -.1)
			else:
				b("wingL", 0, 1.35, -.9); b("wingR", 0, -1.35, .9); b("tipL", 0, .5, 0); b("tipR", 0, -.5, 0); b("legL"); b("legR")
				b("body", .1 + (.6 if fmod(t * 1.7 + phase, 3.0) > 2.6 else 0.0)); b("head", 0, sin(floorf(t * 2 + phase) * 2.0) * .7, 0); b("tail", sin(t * 6) * .1)
		"moth":
			var fl := sin(t * 14 + phase)
			b("wingL", 0, 0, .3 + fl * .9); b("wingR", 0, 0, -.3 - fl * .9)
			mdl.position.y = -fl * .06
		"scorpion":
			for i in 3:
				b("leg%dL" % i, 0, sin(p * 2 + i * 2.0) * .35 * go, 0); b("leg%dR" % i, 0, sin(p * 2 + i * 2.0 + 1.5) * .35 * go, 0)
			b("armL", 0, .15 + sin(t * 1.3) * .12 - w * .3, 0); b("armR", 0, -.15 - sin(t * 1.5) * .12 + w * .3, 0)
			b("tail1", -.1 + sin(t * 1.4) * .08 - w * .35 + ats * .5, sin(t) * .12, 0); b("tail2", -.1 - w * .3 + ats * .6, 0, sin(t * 1.2) * .1); b("tail3", -w * .4 + ats * .5)
		"woken":
			b("legL", sin(p * .8) * .75 * go); b("legR", -sin(p * .8) * .75 * go); b("shinL", maxf(0, -sin(p * .8)) * .7 * go); b("shinR", maxf(0, sin(p * .8)) * .7 * go)
			b("armL", -sin(p * .8) * .5 * go - w * 2.5 + ats * .8, 0, .1 + sin(t * 1.3) * .1); b("armR", sin(p * .8) * .5 * go - w * 2.5 + ats * .8, 0, -.1 - sin(t * 1.3) * .1); b("foreL", -.3 - w * .5); b("foreR", -.3 - w * .5)
			mdl.rotation = Vector3(go * .10 - w * .22 + ats * .35, 0, sin(p * .8) * .10 * go + sin(t * 1.1) * .02)
			mdl.position.y = absf(sin(p * .8)) * .10 * go
		"wizard":
			b("legL", sin(p) * .7 * go); b("legR", -sin(p) * .7 * go); b("shinL", maxf(0, -cos(p)) * .9 * go); b("shinR", maxf(0, cos(p)) * .9 * go)
			b("armL", -sin(p) * .6 * go - (.5 + sin(t * 5) * .5 if talk_t > 0 else 0.0), 0, .12); b("foreL", -.4 - (.5 if talk_t > 0 else 0.0)); b("armR", -.45 - w * 1.4 - ats * 1.1, 0, -.2); b("foreR", -.75 + (w + ats) * .5)
			b("chest", go * .08 + sin(t * 1.8 + phase) * .02, 0, 0); b("head", sin(t * .7 + phase) * .06, sin(t * .5 + phase) * .25, 0); b("cape1", go * .25 + sin(t * 3 + phase) * .05); b("cape2", go * .2 + sin(t * 3) * .07); b("hat2", sin(t * 2 + phase) * .04); b("hat3", sin(t * 2 - .8 + phase) * .10)
			mdl.position.y = absf(sin(p)) * .04 * go
		"gloop":
			var sq := sin(p * 1.5) * (.10 + .22 * minf(go, 1)) + w * -.35 + ats * .4
			mdl.scale = Vector3(sc * (1 - sq * .5), sc * (1 + sq), sc * (1 - sq * .5))
			mdl.position.y = maxf(0, sin(p * 1.5)) * .35 * go * sc
			b("top", sin(p) * .12 - go * .2, 0, sin(p * .7) * .10); b("tip", sin(p + 1) * .3, 0, cos(p) * .3)
		"shroom":
			b("legL", sin(p) * .9 * go); b("legR", -sin(p) * .9 * go)
			b("armL", -sin(p) * .7 * go - w * 1.2, 0, .25); b("armR", sin(p) * .7 * go - w * 1.2, 0, -.25)
			b("body", go * .12 - w * .5 + ats * .9, 0, sin(p) * .10 * go); b("cap", sin(p * 2) * .06 + ats * .25, 0, -sin(p) * .10 * go)
			mdl.position.y = absf(sin(p)) * .10 * go
		"golem":
			b("legL", sin(p * .6) * .6 * go); b("legR", -sin(p * .6) * .6 * go); b("shinL", maxf(0, -sin(p * .6)) * .6 * go); b("shinR", maxf(0, sin(p * .6)) * .6 * go)
			b("armL", -sin(p * .6) * .45 * go - w * 2.6 + ats * .5, 0, .10 + sin(t) * .03); b("armR", sin(p * .6) * .45 * go - w * 2.6 + ats * .5, 0, -.10 - sin(t) * .03)
			b("foreL", -.25 - w * .4); b("foreR", -.25 - w * .4)
			b("chest", go * .1 - w * .35 + ats * .7, sin(p * .6) * .12 * go, 0); b("head", -go * .08, sin(t * .7) * .25, 0)
			if go > .4 and absf(sin(p * .6)) > .985 and randf() < .3:
				G.fx.shake(.05, global_position)
				Sfx.at("step", global_position, 2, .5)
		"skeleton":
			b("legL", sin(p) * .85 * go); b("legR", -sin(p) * .85 * go); b("shinL", maxf(0, -sin(p)) * 1.0 * go); b("shinR", maxf(0, sin(p)) * 1.0 * go)
			b("armL", -sin(p) * .6 * go - .9 * minf(go, 1) - w * .5, 0, .15); b("armR", sin(p) * .6 * go - w * 2.7 + ats * .8, 0, -.15)
			b("foreL", -.7); b("foreR", -.5 - w)
			b("chest", go * .22 - w * .2 + ats * .4, sin(p) * .15, 0); b("head", 0, sin(t * 1.4) * .2, sin(t * 2.1) * .12); b("jaw", absf(sin(t * 5)) * .3 * (go + w))
			mdl.position.y = absf(sin(p)) * .06 * go
		"wraith":
			b("body", go * .3 - w * .3, 0, sin(t * 1.3) * .08); b("tail1", .15 + go * .45 + sin(t * 2) * .12); b("tail2", go * .4 + sin(t * 2 - 1) * .25, 0, sin(t * 1.7) * .2)
			b("armL", -.3 - w * 1.2 + sin(t * 1.6) * .1, 0, .1); b("armR", -.3 - w * 1.2 - sin(t * 1.6) * .1, 0, -.1); b("foreL", -.2 - w * .4); b("foreR", -.2 - w * .4); b("head", -go * .15, sin(t) * .15, 0)
		"imp":
			var fl := sin(t * 17)
			b("wingL", 0, .25 * fl, .55 * fl); b("wingR", 0, -.25 * fl, -.55 * fl); b("tipL", 0, 0, .45 * sin(t * 17 - .8)); b("tipR", 0, 0, -.45 * sin(t * 17 - .8))
			b("body", go * .3 - w * .7 + ats * .5, 0, 0); b("tail", sin(t * 4) * .3, cos(t * 3) * .4, 0); b("legL", .3 + sin(t * 5) * .15); b("legR", .3 - sin(t * 5) * .15)
		"chicken":
			b("head", sin(p * 2) * .25 * go + (.9 if fmod(t + phase, 4.0) > 3.3 and go < .1 else 0.0)); b("wingL", 0, 0, absf(sin(t * 16)) * go * .9); b("wingR", 0, 0, -absf(sin(t * 16)) * go * .9)
			b("legL", sin(p * 1.6) * .8 * go); b("legR", -sin(p * 1.6) * .8 * go)
			mdl.position.y = absf(sin(p * 1.6)) * .06 * go
		"dragon":
			if drake == null:
				drake = DRAKE.new(mdl)
			drake_dt = clampf(t - drake_t, 0.0, .1)
			drake_t = t
			drake.pose(drake_dt, rotation.y, Vector2(vel.x, vel.z).length(), vel.y, false, w, ats)


func _act_pose(_dt: float) -> void:
	pass


## weight: bodies lean into turns, squash when they land, rock back when hit and pop into being
func _feel(dt: float) -> void:
	dt = minf(dt, .05)
	pop = minf(1.0, pop + dt * 2.6)
	var heft := 1.0 / clampf(sqrt(float(d.m)), .8, 5.0)
	if kind in G.NPC:
		heft *= .6
	var turn := wrapf(rotation.y - ry0, -PI, PI) / maxf(dt, .001)
	ry0 = rotation.y
	var acc := (vel - v_was) / maxf(dt, .001)
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y))
	var sp := Vector2(vel.x, vel.z).length()
	var goal := Vector2(clampf(-turn * .035 * minf(1.0, sp * .4), -.35, .35), clampf(f.dot(acc) * .010 + sp * .012, -.28, .30)) * heft
	if air_was and not air and v_was.y < -4.0:
		sqv -= minf(9.0, -v_was.y * .7) * minf(1.0, heft * 1.4)
	if air and not air_was and vel.y > 3.0:
		sqv += 3.5 * heft
	if flash > .96 and hit_k <= 0:
		hit_k = .14
		sqv -= 3.2 * heft
		lnv += Vector2(randf_range(-3.5, 3.5), -4.5) * heft
	hit_k -= dt
	air_was = air
	v_was = vel
	lnv += ((goal - ln) * 130.0 - lnv * 13.0) * dt
	ln += lnv * dt
	sqv += (-sq * 210.0 - sqv * 14.0) * dt
	sq = clampf(sq + sqv * dt, -.32, .32)
	var br := sin(t * 2.1 + phase) * .012 * (1.0 - minf(1.0, sp * .4))
	var pk := 1.0
	if pop < 1.0:   # arrives with a little overshoot
		pk = maxf(.02, 1.0 + 2.2 * pow(pop - 1.0, 3.0) + 1.2 * pow(pop - 1.0, 2.0))
	var y := 1.0 + sq + br
	hold.scale = Vector3(1.0 - (y - 1.0) * .55, y, 1.0 - (y - 1.0) * .55) * pk
	hold.rotation = Vector3(ln.y, 0, ln.x)

## deer, foxes, wolves and boars: one gait, from ambling to a full gallop
const CALLS := {"horse": 1, "cow": 1, "pig": 1, "goat": 1, "monkey": 1, "elephant": 1}
const GRAZE := {"deer": 1.0, "horse": 1.05, "cow": .85, "goat": .7, "pig": .35, "monkey": .15, "elephant": .1, "bear": .45, "icebear": .45}
## when in a stride each hoof comes down: left hind, right hind, left fore, right fore. Four even beats at a walk;
## at a gallop three quick ones, da-da-dum, and then nothing for a moment, with all four off the ground
static func hoofs(run: float) -> Array:
	return [0.0, lerpf(.5, .17, run), lerpf(.25, .20, run), lerpf(.75, .37, run)]


## the ones that came down between these two moments: how loud each of them is
static func beats(u0: float, u1: float, run: float) -> Array:
	var l := []
	var H := hoofs(run)
	for i in 4:
		if floorf(u1 - H[i]) != floorf(u0 - H[i]):
			l.append([.62, .70, .0, 1.0][i] if run > .6 else .6)
	return l.filter(func(x): return x > 0.0)


var beat_u := 0.0
func _quad(p: float, go: float, w: float, sp: float) -> void:
	var run := clampf((sp - 3.0) / 4.0, 0, 1)
	var q := p * (.75 if kind in ["deer", "horse"] else .9)
	var am := (.45 + .45 * run) * minf(go * 1.6, 1.0)
	var off := lerpf(PI, .7, run)
	for s in [["L", 0.0], ["R", 1.0]]:
		var a: float = q + s[1] * off
		var bq: float = q + lerpf(PI * .5, PI, run) + s[1] * off
		b("legF" + s[0], sin(a) * am - .1 * run); b("shinF" + s[0], maxf(0, -cos(a)) * 1.2 * am)
		b("legB" + s[0], sin(bq) * am + .1 * run); b("shinB" + s[0], -maxf(0, cos(bq)) * .8 * am)
	if kind == "horse":
		var H := hoofs(run)
		for i in 4:
			var a: float = q + PI * .5 - TAU * H[i]
			if i < 2:
				b("legB" + "LR"[i], sin(a) * am + .1 * run); b("shinB" + "LR"[i], -maxf(0, cos(a)) * .8 * am)
			else:
				b("legF" + "LR"[i - 2], sin(a) * am - .1 * run); b("shinF" + "LR"[i - 2], maxf(0, -cos(a)) * 1.2 * am)
		if team == 2 and keep_u(q / TAU) and sp > 1.2 and not air and is_inside_tree() and G.player.global_position.distance_to(global_position) < 45.0:
			for v in beats(beat_u, q / TAU, run):
				Sfx.at("hoofbeat", global_position, -14.0 + 8.0 * run + linear_to_db(v), randf_range(.95, 1.05))
		beat_u = q / TAU
	var graze := team == 2 and go < .15 and fmod(t * .5 + phase, 4.0) > 1.6
	graze_k = lerpf(graze_k, 1.0 if graze else 0.0, .06)
	if CALLS.has(kind) and team == 2 and randf() < get_process_delta_time() * .035 and G.player.global_position.distance_to(global_position) < 30:
		Sfx.at(d.snd, global_position, -9, (1.0 if sc > d.s * .85 else 1.35) * randf_range(.92, 1.08))
	var g := graze_k * float(GRAZE.get(kind, .55))
	b("body", sin(q * 2) * .06 * run - w * .12 + ats * .2)
	b("neck", g * 1.25 + sin(q * 2 + 1) * .08 * go - w * .25 + ats * .5 + (.35 * run if not kind in ["deer", "horse", "goat"] else .1 * run)); b("head", g * .45 - .1 * run + (.5 * w if kind == "boar" else 0.0) - ats * .3, sin(t * .7 + phase) * .3 * (1 - g) * (1 - run))
	b("tail", sin(t * 2.2 + phase) * .1 - .4 * run, sin(t * 3 + phase) * .3 * (1 - run)); b("earL", 0, 0, sin(t * 1.9 + phase) * .15 - .3 * run); b("earR", 0, 0, sin(t * 2.3 + phase) * .15 + .3 * run)
	mdl.position.y = absf(sin(q)) * .16 * run
	if kind == "horse":      # up once a stride, while nothing touches the ground, and it rocks with it
		b("body", sin(q - .5) * .085 * run + sin(q * 2) * .02 * (1 - run) * go - w * .12 + ats * .2)
		b("neck", g * 1.25 - sin(q - .9) * .12 * run + sin(q * 2) * .05 * go * (1 - run) - w * .25 + ats * .5 + .1 * run)
		mdl.position.y = maxf(0.0, cos(q - TAU * .72)) * .20 * run


## a stride goes on from where it was; a new one does not count
func keep_u(u: float) -> bool:
	return u > beat_u and u - beat_u < .3


# ------------------------------------------------------------ on the friend's computer: it goes where the host says
func settle_in() -> void:
	np = global_position
	nv = vel
	nr = Vector2(rotation.x, rotation.y)
	p0 = np
	v0 = vel
	heard = G.net.clock + 1.5


func hear(p: Vector3, v: Vector3, ro: Vector2, hp_: float, w: float, ven: int, up: bool, run: bool, bits: int) -> void:
	if G.net.clock - heard > patience or global_position.distance_to(p) > 12.0:
		global_position = p
		p0 = p
	np = p; nv = v; nr = ro
	age = 0.0
	heard = G.net.clock
	if hp_ < hp - 1.0:
		flash = 1.0
	hp = hp_
	wind = w
	venom = ven
	air = up
	scared = t + .3 if run else 0.0
	for i in G.net.ST.size():
		var s: String = G.net.ST[i]
		if bits & (1 << i):
			st[s] = maxf(st.get(s, 0.0), G.now + .3)
		elif st.has(s) and hold_t.get(s, 0.0) < G.net.clock:
			st.erase(s)


func _puppet(dt: float) -> void:
	t += dt
	visible = G.net.clock - heard < patience
	if not visible:
		return
	if vel.distance_squared_to(v0) > .01:   # one of your spells threw it
		G.net.later("v%d" % nid, "shove", [nid, vel])
		nv = vel
	if global_position.distance_squared_to(p0) > .0009:
		G.net.later("q%d" % nid, "place", [nid, global_position])
		np = global_position
	if kind == "wizard":
		_mark()
	flash = maxf(0, flash - dt * 7)
	_shade()
	if alt:
		alt.visible = has("poly")
		mdl.visible = not alt.visible
	elif has("poly"):
		poly_(0.0)
	age += dt
	var w := np + nv * minf(age, .14 if patience < 2.0 or G.main.horde.all.size() <= G.net.CROWD else 1.2)
	global_position = global_position.lerp(w, 1.0 - exp(-dt * 16.0))
	vel = nv
	rotation.y = lerp_angle(rotation.y, nr.y, minf(1, dt * 14))
	rotation.x = lerp_angle(rotation.x, nr.x, minf(1, dt * 14))
	p0 = global_position
	v0 = vel
	wind = maxf(0, wind - dt)
	if d.get("wild", "") == "bird":
		perch = maxf(0, global_position.y - G.terrain.walk(global_position.x, global_position.z))
	var sp := Vector2(vel.x, vel.z).length()
	pose_v = lerpf(pose_v, sp, minf(1, dt * 8))
	if kind == "fish" and G.terrain.pond(global_position.x, global_position.z, global_position.y) < G.terrain.under(global_position.x, global_position.z, global_position.y) + .25:
		gasp += dt
		_thrash(dt)
	elif kind == "fish":
		gasp = 0.0
		mdl.rotation.z = 0.0
		mdl.rotation.x = -clampf(vel.y * .2, -.9, .9) if air else 0.0
		b("tail", 0, sin(_wag(8 + sp * 3)) * .6, 0)
		b("body", 0, sin(wag_p + 1.5) * .14, 0)
	elif not has("frozen") and not has("gold") and not has("shock") or has("dance"):
		_anim(dt, pose_v)
	_looks(dt)


func _exit_tree() -> void:
	if not dead:
		G.net.left(self)
