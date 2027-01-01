extends RefCounted
## The wardrobe. A person is a skeleton and seven drawers of parts; one thing out of each is put on, in any colour.
## Parts live in models/w_*.glb, their surfaces are called kind.slot<number><layer> (see tools/parts.py).
const CLOTH := ["2f8f8a", "3a5ab8", "b8383a", "5a9a3a", "e08a2a", "6a3a86", "3a3448", "e8e0d0", "d8689a", "c8a03a", "4a2a5a", "7a4a2a"]
const SKIN := ["f6c9a0", "ffe0c4", "e8a878", "c88458", "96603e", "6a4230", "b8d8a0", "a8b8e8"]
const HAIR := ["e06a2c", "2a2030", "6a4028", "f2d070", "e8e4f0", "b03a2e", "ff8ac0", "4ab8b0", "7a5ad8", "5aa04a"]
const EYE := ["2fa39a", "4a7ae0", "7a4a2a", "5aa04a", "a85ae0", "e0a02a", "d8485a"]
## what the colour picker offers before you mix your own
const MORE := {
	"skin": ["ffe0c4", "f6c9a0", "e8a878", "c88458", "96603e", "6a4230", "f4ece8", "b8d8a0", "8ad0d8", "a8b8e8", "d85a4a", "b88ae0", "9a9aa4", "7ae0b0", "f2ead8"],
	"hairc": ["1c1820", "3a2a28", "6a4028", "b06a38", "e06a2c", "f2d070", "ffe23a", "f4f2f8", "a8b0c8", "ff8ab0", "b03a2e", "4ab8b0", "4a7ae0", "7a5ad8", "5aa04a"],
	"lipc": ["d23a55", "8a1a2a", "e8607a", "ff8ab0", "d8689a", "b0603e", "7a3a30", "4a2028", "6a3a86", "a85ae0", "2a1a28", "ff5a2a", "ffb02a", "4a7ae0", "2f8f8a"],
	"eye": ["2fa39a", "4a7ae0", "6ad8ff", "7a4a2a", "2a1a18", "5aa04a", "a85ae0", "e0a02a", "ff3a3a", "f4f4ff", "ff8ac0", "c8d02a"],
	"": ["f4f0ea", "a8a8b4", "3a3448", "17151f", "b8283a", "e8602a", "ffb02a", "f0dc6a", "5a9a3a", "2f8f8a", "4ab0e8", "2a4ab0", "1e2850", "6a3a86", "d8689a", "7a4a2a", "c8a878"]}

const HAIRS := {0: "Windswept", 1: "Side braid", 2: "Spiky", 3: "Curls", 4: "Two buns", 5: "Wild spikes", 6: "Standing spikes", 23: "Upright flame", 7: "Undercut", 8: "Brushed up", 9: "Soft and loose", 11: "Sunburst", 22: "Long mane", 19: "Mohawk", 28: "Slicked back", 31: "Combed up, one curl", 21: "Over one eye", 30: "Framed, tied low", 12: "Chin length", 13: "Tied back", 26: "Long, parted", 14: "Long, straight", 10: "Royal braid", 15: "Twin tails", 16: "High ponytail", 27: "Two braids", 24: "Drills", 17: "Bob", 25: "Bowl", 18: "Cloud", 20: "Locks", 29: "None"}
const EYES := {0: "Bright", 1: "Sharp", 2: "Half shut", 3: "Slit", 7: "Large", 9: "Ringed", 10: "Tiny pupils", 5: "Glowing", 8: "Blazing", 6: "Dots", 4: "Smiling", 11: "Crossed out", 14: "Grim", 15: "Three commas", 16: "Empty", 17: "Long lashes", 18: "White", 19: "One colour", 20: "Spiral", 21: "Rings"}
const WINKS := {0: "Both open", 1: "Left one shut", 2: "Right one shut"}
const BROWS := {0: "Soft", 1: "Heavy", 2: "Thin", 3: "Fierce", 4: "Worried", 6: "Split", 7: "Short", 5: "None"}
const MOUTHS := {0: "Smile", 1: "Straight", 2: "Grin", 3: "Laughing", 4: "Frown", 5: "Cat", 6: "Fangs", 7: "Smirk", 8: "Stitched", 9: "Oh", 10: "Pout", 11: "Far too wide", 14: "Matchstick", 13: "Full lips", 12: "None"}
const BEARDS := {0: "Clean", 1: "Short beard", 2: "Grand beard", 3: "Goatee", 4: "Moustache", 6: "Thin moustache", 5: "Jawline", 7: "Stubble"}
const MARKS := {0: "None", 1: "Whiskers", 2: "Cursed lines", 3: "Scar", 4: "Crossed scar", 5: "Freckles", 6: "Torn lines", 7: "Nose stripe", 8: "Triangles", 9: "Diamond", 10: "Tears", 11: "Painted band", 12: "Stitches", 13: "Flames", 14: "Star", 15: "Third eye", 16: "Scar across the nose", 17: "Long scar", 18: "Lines from the eyes"}
const MASKS := {0: "None", 1: "Round glasses", 2: "Square glasses", 3: "Black shades", 9: "Monocle", 13: "Scouter", 4: "Blindfold", 5: "Eyepatch", 6: "Cloth mask", 8: "Demon jaw", 12: "Half mask", 7: "Fox mask", 14: "Spiral mask", 10: "Plaster", 11: "Bandages"}
const HATS := {5: "None", 0: "Hedge-witch", 1: "Star-gazer", 2: "Toadstool", 3: "Flower crown", 4: "Straw hat", 7: "Metal headband", 23: "Headband over one eye", 8: "Hood", 22: "Cat hood", 15: "Bandana", 13: "Cap", 16: "Knitted", 10: "Beret", 9: "Top hat", 14: "Three corners", 21: "Officer's", 20: "Straw cone", 24: "Straw cone with paper strips", 17: "Turban", 18: "Tiara", 11: "Horned helm", 12: "Knight's helm", 19: "Headphones", 25: "Space helmet", 26: "Space helmet, visor up", 6: "Crown", 27: "Kettle with a window", 28: "Old wireless"}
const TOPS := {0: "Apprentice robe", 18: "Hero suit", 19: "Hero suit, no sleeves", 1: "Fighting gi", 2: "Hooded uniform", 3: "High collar", 4: "Kimono", 5: "Armoured dress", 6: "Ninja jacket", 7: "Scout jacket", 16: "Field vest", 13: "Mage's dress", 15: "Long coat", 25: "Trench coat, shirt and tie", 8: "T-shirt", 9: "Hoodie", 10: "Vest", 11: "Waistcoat", 17: "Blouse and tie", 22: "Sailor blouse", 23: "Wide open collar", 20: "Cloud robe", 21: "Coat with flames", 12: "Plate armour", 24: "Space suit", 14: "Nothing", 26: "Stove", 27: "Patched together"}
const PANTS := {0: "Leggings", 7: "Trousers", 12: "Bound at the shins", 1: "Baggy", 2: "Wide, pleated", 9: "Balloons", 8: "Torn", 3: "Shorts", 4: "Short skirt", 5: "Long skirt", 10: "Front cloth", 11: "Underwear", 13: "Space suit", 6: "Plate", 14: "Plated legs", 15: "Springs"}
const SHOES := {0: "Boots", 3: "Tall boots", 4: "Soft boots", 2: "Trainers", 8: "Shoes and socks", 10: "Two-tone shoes", 1: "Sandals", 7: "Wooden sandals", 6: "Plate", 9: "Moon boots", 5: "Barefoot", 11: "Flat-irons"}
const GLOVES := {0: "None", 2: "Gloves", 3: "Fingerless", 6: "Long gloves", 1: "Wristbands", 5: "Wraps", 7: "Bangles", 8: "Hero gloves", 9: "Space gloves", 4: "Gauntlets", 10: "Pile driver arm", 11: "Crane magnet arm", 12: "Sea mine, left hand", 13: "Sea mine, right hand", 14: "Sea mines, both hands"}
const CAPES := {1: "None", 0: "Cape", 2: "Long, hooded", 3: "Shoulder cape", 7: "One shoulder", 4: "Torn", 5: "High collar", 6: "Fur collar", 8: "Two tails", 9: "Hero cape", 10: "Broad shoulders", 11: "Coat over the shoulders"}
const BELTS := {0: "None", 1: "Buckled", 2: "Champion's", 4: "Fighter's knot", 3: "Sash", 5: "Pouches", 6: "Two belts", 7: "Rope"}
## goes over whatever top you have on
const ARMOURS := {0: "None", 1: "Battle armor, big shoulders", 2: "Battle armor", 3: "Steel breastplate", 4: "Boiler shoulder", 5: "Tire on one shoulder"}
const GUARDS := {0: "None", 1: "Hanging guards", 2: "Steel hip plates"}
## these can go on under the hair
const UNDER := [7, 15, 23]
## these sit on one side, and can sit on the other: slot -> [which, where that is kept]
const SIDED := {"marks": [[3, 4, 14, 17], "markside"], "mask": [[5, 7, 9, 13], "maskside"], "hat": [[23, 10], "hatside"]}
const BACKS := {0: "Nothing", 2: "Crossed blades", 1: "Great slab", 3: "Giant scroll", 6: "Gourd", 4: "Shield", 5: "Quiver", 7: "Satchel", 10: "Chained tome", 9: "Air pack", 8: "War fan", 11: "Boiler with a chimney"}
const NECKS := {1: "None", 0: "Scarf", 2: "Big scarf", 3: "Choker", 4: "Bow", 5: "Beads", 6: "Pendant", 7: "Bell", 8: "Ruff"}
const EARS := {-1: "As my kind", 0: "Round", 2: "Pointed", 1: "Long", 3: "Wolf", 4: "Cat", 9: "Fox", 8: "Rabbit", 5: "Fins", 7: "Leaves", 6: "None"}
const HORNS := {-1: "As my kind", 0: "None", 1: "Small", 8: "Short, one chipped", 2: "Curved", 3: "Ram", 4: "Swept back", 5: "One", 6: "Antlers", 7: "Halo"}
const TAILS := {-1: "As my kind", 0: "None", 1: "Wolf", 2: "Cat", 5: "Fox", 8: "Nine tails", 6: "Monkey", 3: "Dragon", 9: "Long and smooth", 4: "Imp", 7: "Fish"}
const WINGS := {-1: "As my kind", 0: "None", 1: "Fairy", 2: "Bat", 3: "Dragon", 4: "Feathered"}
const BUILDS := {0: "A person", 1: "A drum"}
const HELD := {0: "Crooked staff", 3: "Mage's staff", 4: "Wand", 9: "Stage wand", 10: "Double barrel", 11: "Signal lamp", 1: "Holy sword", 2: "Katana", 7: "Huge slab", 5: "Scythe", 6: "Spear", 8: "Bare hands"}
## slot -> [drawer, what there is, the colours it takes]
const SLOT := {
	"hair": ["hair", HAIRS, ["hairc", "hairc2"]], "eyes": ["face", EYES, ["eye", "eye2"]], "wink": ["face", WINKS, []], "brows": ["face", BROWS, ["browc"]], "mouth": ["face", MOUTHS, ["lipc"]], "beard": ["face", BEARDS, ["browc"]],
	"marks": ["face", MARKS, ["markc"]], "mask": ["face", MASKS, ["maskc"]], "ears": ["face", EARS, []], "horns": ["face", HORNS, ["hornc"]],
	"hat": ["hats", HATS, ["hatc", "hatc2"]], "top": ["wear", TOPS, ["topc", "topc2"]], "pants": ["wear", PANTS, ["pantsc", "pantsc2"]], "belt": ["wear", BELTS, ["beltc", "beltc2"]], "shoes": ["wear", SHOES, ["shoesc", "shoesc2"]], "gloves": ["wear", GLOVES, ["glovesc", "glovesc2"]],
	"armour": ["wear", ARMOURS, ["armourc", "armourc2"]], "guard": ["wear", GUARDS, ["guardc", "guardc2"]],
	"cape": ["back", CAPES, ["capec", "capec2"]], "back": ["back", BACKS, ["backc", "backc2"]], "neck": ["back", NECKS, ["neckc", "neckc2"]], "tail": ["back", TAILS, ["hornc", "tailc"]], "wings": ["back", WINGS, ["wingc", "wingc2"]],
	"build": ["body", BUILDS, ["buildc", "buildc2"]], "held": ["", HELD, []]}
## colours for anything you have not picked one for
const COL := {"lipc": "d23a55", "buildc": "2f9a98", "buildc2": "e8602a", "skin": "f6c9a0", "hairc": "e06a2c", "hairc2": "3a2a28", "eye": "2fa39a", "eye2": "", "browc": "", "markc": "2a1a24", "maskc": "2a2634", "tailc": "", "hornc": "e8dcc0", "hatc": "6a3a86", "hatc2": "f2c14e",
	"topc": "2f8f8a", "topc2": "f2c14e", "pantsc": "4b3a5e", "pantsc2": "8a5a3a", "beltc": "2a2028", "beltc2": "f0c85a", "armourc": "f4f0ea", "armourc2": "e0a83a", "guardc": "e0a83a", "guardc2": "f4f0ea", "shoesc": "7a4a2a", "shoesc2": "c98d52", "glovesc": "7a4a2a", "glovesc2": "c98d52", "capec": "6a3a86", "capec2": "f2c14e",
	"backc": "b8283a", "backc2": "7a4a2a", "neckc": "f0b23a", "neckc2": "e0304a", "wingc": "4a2a3a", "wingc2": "3a2a30"}
const DEF := {"v": 2, "race": 0, "hair": 0, "eyes": 0, "brows": 0, "mouth": 0, "beard": 0, "marks": 0, "mask": 0, "ears": -1, "horns": -1, "hat": 0, "top": 0, "pants": 0, "belt": 0, "shoes": 0, "gloves": 0, "cape": 0, "back": 0, "neck": 0, "tail": -1, "wings": -1, "held": 0, "build": 0, "wink": 0, "armour": 0, "guard": 0, "markside": 0, "maskside": 0, "hatside": 0, "hatunder": 0,
	"tall": 1.0, "wide": 1.0, "head": 1.0}
## what each was painted in, where that is not plain grey; left in that colour until you pick another
const INK := {"gloves12": "2f4a78", "gloves12b": "f08a62", "gloves13": "2f4a78", "gloves13b": "f08a62", "gloves14": "2f4a78", "gloves14b": "f08a62", "hat28": "6b4a8c", "hat28b": "e0b040", "top27": "d8e4dc", "top27b": "6b4a8c", "pants15": "e0b040", "pants15b": "b9b4c8", "gloves11": "e0b040", "gloves11b": "d8d4e4", "armour5": "e0b040", "armour5b": "d8d4e4", "hat27": "2f8f86", "hat27b": "c87a46", "top26": "2f8f86", "top26b": "c87a46", "pants14": "2f8f86", "pants14b": "c87a46", "shoes11": "2f8f86", "shoes11b": "c87a46", "gloves10": "2f8f86", "gloves10b": "c87a46", "armour4": "2f8f86", "armour4b": "c87a46", "back11": "2f8f86", "back11b": "c87a46", "mouth13": "c83a50", "back10": "7a4a2e", "back10b": "d8b45a", "top25": "3a5a9a", "top25b": "6a3a86", "hat25": "f8f5ee", "hat25b": "ffc24a", "hat26": "f8f5ee", "hat26b": "ffc24a", "top24b": "e8503a", "pants13b": "e8503a", "shoes9b": "d5d8e6", "gloves9b": "e8503a", "back9": "f4f4fa", "back9b": "e8503a", "build1b": "e8602a", "top0": "2f8f8a", "top0b": "f2c14e", "top20": "1e1c2a", "top20b": "c8202c", "top21b": "e0502a", "pants12b": "f0ece2", "hat24": "d8b878", "hat24b": "f8f4ea", "back8": "d8b88a", "back8b": "2a2430", "pants0": "4b3a5e", "shoes0": "7a4a2a", "shoes0b": "c98d52", "cape0": "6a3a86", "neck0": "f0b23a", "hat0": "7a429c", "hat0b": "f2c14e", "hat1": "7a429c", "hat2": "d8432f", "hat2b": "f6ead2", "hat3": "ff8ab8", "hat4": "c8a868", "hat4b": "b83a3a",
	"hat18": "ffd766", "hat20": "d8b878", "hat11b": "e8dcc0", "horns7": "ffd766", "wings1": "d8f4ff", "wings4": "ffffff", "back1": "c8d0e0", "back4": "9a9a9a", "back5": "8a5530", "back6": "d8b07a", "gloves7": "ffd766", "neck6": "ffd766", "neck8": "fff8ec", "mask13": "5ad86a"}
const INK_L := {"eyes": "2fa39a", "eyesr": "2fa39a", "browsh": "a8431f", "beardh": "e8e2da", "hairh": "e06a2c", "bodyh": "e06a2c", "torsoh": "e06a2c", "armsh": "e06a2c", "legsh": "e06a2c", "feeth": "e06a2c", "earsh": "e06a2c", "tailh": "e06a2c"}
## how each kind of person is put together: name, body, what comes with it, how it is coloured to begin with, height
const KIND := [
	["Human", 0, {}, {"skin": "f6c9a0", "eye": "2fa39a"}, 1.0],
	["Werewolf", 0, {"ears": 3, "tail": 1}, {"skin": "e8a878", "eye": "e0a02a", "eyes": 3, "mouth": 6}, 1.03],
	["Vampire", 0, {"ears": 2}, {"skin": "f4ece8", "eye": "ff3a3a", "eyes": 1, "mouth": 6}, 1.02],
	["Skeleton", 1, {"ears": 6}, {"skin": "f2ead8", "eye": "6ad8ff"}, 1.0],
	["Elf", 0, {"ears": 1}, {"skin": "ffe0c4", "eye": "5aa04a"}, 1.02],
	["Dragonborn", 0, {"ears": 2, "horns": 4, "tail": 3, "wings": 2}, {"skin": "d85a4a", "eye": "ffb02a", "eyes": 3, "hornc": "4a2a3a", "wingc": "a8322a"}, 1.05],
	["Merfolk", 0, {"ears": 5, "tail": 7}, {"skin": "8ad0d8", "eye": "ffb02a", "hornc": "ff8ab0"}, 1.0],
	["Stonekin", 0, {"ears": 6}, {"skin": "9a9aa4", "eye": "ffb02a", "eyes": 5, "hornc": "7a7888"}, 1.10],
	["Slime", 0, {"ears": 6}, {"skin": "7ae0b0", "eye": "2a1a18", "eyes": 6}, .94],
	["Dryad", 0, {"ears": 7, "horns": 6}, {"skin": "b8d8a0", "eye": "e0a02a", "hornc": "7a4a2a"}, 1.0],
	["Catfolk", 0, {"ears": 4, "tail": 2}, {"skin": "f6c9a0", "eye": "c8d02a", "eyes": 3, "mouth": 5}, .96],
	["Oni", 0, {"ears": 2, "horns": 1}, {"skin": "d85a4a", "eye": "f0dc6a", "eyes": 1, "mouth": 6, "hornc": "f2ead8"}, 1.10],
	["Fairy", 0, {"ears": 2, "wings": 1}, {"skin": "ffe0c4", "eye": "a85ae0", "eyes": 7}, .82],
	["Celestial", 0, {"horns": 7, "wings": 4}, {"skin": "ffe0c4", "eye": "6ad8ff", "wingc": "", "wingc2": "f0dc6a", "hornc": ""}, 1.03],
	["Fox spirit", 0, {"ears": 9, "tail": 5}, {"skin": "ffe0c4", "eye": "e0a02a", "eyes": 3}, .98]]
## whole outfits to start from
const IDEAS := {
	"Boilerhand": {"race": 0, "skin": "5a5868", "hair": 29, "eyes": 6, "brows": 5, "mouth": 12, "ears": 6, "horns": 0, "tail": 0, "wings": 0, "hat": 27, "hatc": "2f8f86", "hatc2": "c87a46", "top": 26, "topc": "2f8f86", "topc2": "c87a46", "pants": 14, "pantsc": "f0e4c8", "pantsc2": "c87a46", "shoes": 11, "shoesc": "2f8f86", "shoesc2": "c87a46", "gloves": 10, "glovesc": "2f8f86", "glovesc2": "c87a46", "armour": 4, "armourc": "f0e4c8", "armourc2": "c87a46", "back": 11, "backc": "2f8f86", "backc2": "c87a46", "belt": 0, "cape": 1, "neck": 1, "held": 11, "tall": 1.12, "wide": 1.1},
	"Junkyard wireless": {"race": 0, "skin": "5a5868", "hair": 29, "eyes": 6, "brows": 5, "mouth": 12, "ears": 6, "horns": 0, "tail": 0, "wings": 0, "hat": 28, "hatc": "6b4a8c", "hatc2": "e0b040", "top": 27, "topc": "d8e4dc", "topc2": "6b4a8c", "pants": 15, "pantsc": "6b4a8c", "pantsc2": "b9b4c8", "shoes": 11, "shoesc": "e0b040", "shoesc2": "4c4a5c", "gloves": 11, "glovesc": "e0b040", "glovesc2": "d8d4e4", "armour": 5, "armourc": "e0b040", "armourc2": "d8d4e4", "back": 0, "belt": 0, "cape": 1, "neck": 1, "held": 11, "tall": 1.16, "wide": 1.15},
	"Horned detective": {"race": 0, "skin": "9cb6e0", "hair": 31, "hairc": "241c2c", "browc": "241c2c", "eyes": 2, "eye": "ff5a2a", "brows": 1, "mouth": 14, "beard": 7, "mask": 2, "maskc": "1c1820", "ears": 2, "horns": 8, "hornc": "e8dcc4", "tail": 9, "tailc": "7a4ab0", "top": 25, "topc": "14223f", "topc2": "6a3a86", "pants": 7, "pantsc": "3a3a48", "pantsc2": "2a1c18", "shoes": 10, "shoesc": "8a5a38", "shoesc2": "3a2418", "back": 10, "backc": "7a4a2e", "backc2": "d8b45a", "cape": 1, "neck": 1, "hat": 5, "held": 10, "tall": 1.12, "wide": 1.14},
	"Moonwalker": {"race": 0, "hat": 25, "hatc": "f8f5ee", "hatc2": "ffc24a", "top": 24, "topc": "f8f5ee", "topc2": "e8503a", "pants": 13, "pantsc": "f8f5ee", "pantsc2": "e8503a", "shoes": 9, "shoesc": "f8f5ee", "shoesc2": "a8aec4", "gloves": 9, "glovesc": "f8f5ee", "glovesc2": "e8503a", "back": 9, "backc": "f4f4fa", "backc2": "e8503a", "cape": 1, "neck": 1, "held": 8},
	"Orange-gi fighter": {"race": 0, "tail": 6, "skin": "f6c9a0", "hair": 5, "hairc": "1c1820", "eyes": 1, "eye": "2a1a18", "brows": 1, "mouth": 7, "top": 1, "topc": "f07a1e", "topc2": "2a4ab0", "pants": 1, "pantsc": "f07a1e", "shoes": 4, "shoesc": "2a4ab0", "shoesc2": "e8c04a", "gloves": 1, "glovesc": "2a4ab0", "cape": 1, "neck": 1, "hat": 5, "held": 8},
	"Golden fighter": {"race": 0, "tail": 6, "skin": "f6c9a0", "hair": 6, "hairc": "ffe23a", "eyes": 1, "eye": "2fd8b0", "brows": 3, "mouth": 1, "top": 1, "topc": "f07a1e", "topc2": "2a4ab0", "pants": 1, "pantsc": "f07a1e", "shoes": 4, "shoesc": "2a4ab0", "shoesc2": "e8c04a", "gloves": 1, "glovesc": "2a4ab0", "cape": 1, "neck": 1, "hat": 5, "held": 8},
	"Pink-haired brawler": {"race": 0, "skin": "f6c9a0", "hair": 7, "hairc": "ff8ea0", "hairc2": "4a3030", "browc": "8a4a4a", "eyes": 0, "eye": "a86a3a", "brows": 1, "mouth": 0, "marks": 0, "top": 2, "topc": "1e2338", "topc2": "c82a34", "pants": 7, "pantsc": "1e2338", "shoes": 2, "shoesc": "c82a34", "shoesc2": "f4f0ea", "cape": 1, "neck": 1, "hat": 5, "held": 8},
	"King of curses": {"race": 0, "skin": "f0c09a", "hair": 7, "hairc": "ff8ea0", "hairc2": "4a3030", "eyes": 3, "eye": "e02a34", "brows": 6, "browc": "8a4a4a", "mouth": 11, "marks": 2, "markc": "17151f", "top": 4, "topc": "f4f0ea", "topc2": "1e2850", "pants": 2, "pantsc": "f4f0ea", "pantsc2": "1e2850", "shoes": 1, "shoesc": "3a3448", "shoesc2": "f4f0ea", "cape": 8, "capec": "1e2850", "neck": 1, "hat": 5, "held": 8},
	"Blindfolded sorcerer": {"race": 0, "skin": "ffe0c4", "hair": 8, "hairc": "f4f6ff", "browc": "d8dcec", "eyes": 1, "eye": "6ad8ff", "mouth": 7, "mask": 4, "maskc": "17151f", "top": 3, "topc": "1e1c30", "topc2": "0f0e18", "pants": 7, "pantsc": "1e1c30", "pantsc2": "17151f", "shoes": 2, "shoesc": "17151f", "shoesc2": "3a3448", "cape": 1, "neck": 1, "hat": 5, "held": 8, "tall": 1.12},
	"King of knights": {"race": 0, "skin": "ffe0c4", "hair": 10, "hairc": "f2d070", "hairc2": "2a4ab0", "eyes": 7, "eye": "3ab88a", "brows": 2, "mouth": 1, "top": 5, "topc": "2a4ab0", "topc2": "f0c85a", "pants": 0, "pantsc": "f4f0ea", "shoes": 6, "shoesc": "c8d0e0", "shoesc2": "2a4ab0", "gloves": 4, "glovesc": "c8d0e0", "glovesc2": "2a4ab0", "cape": 1, "neck": 1, "hat": 5, "held": 1},
	"Orange ninja": {"race": 0, "skin": "f6c090", "hair": 11, "hairc": "ffd23a", "eyes": 0, "eye": "3a8af0", "brows": 1, "mouth": 2, "marks": 1, "markc": "3a2028", "top": 6, "topc": "f07a1e", "topc2": "1c1c28", "pants": 7, "pantsc": "f07a1e", "pantsc2": "1c1c28", "shoes": 1, "shoesc": "1e2850", "shoesc2": "f4f0ea", "cape": 1, "neck": 1, "hat": 7, "hatc": "1c1c28", "held": 8},
	"Scout of the walls": {"race": 0, "skin": "e8b088", "hair": 13, "hairc": "3a2a28", "eyes": 2, "eye": "4a9a8a", "brows": 3, "mouth": 1, "top": 7, "topc": "b8844a", "topc2": "e8e0d0", "pants": 0, "pantsc": "f0ece4", "shoes": 3, "shoesc": "5a3a28", "shoesc2": "3a2418", "cape": 2, "capec": "3a6a4a", "capec2": "f4f0ea", "neck": 1, "hat": 5, "held": 2},
	"Old elf mage": {"race": 4, "skin": "ffe8d8", "hair": 15, "hairc": "eef0fa", "hairc2": "d8403a", "browc": "c8ccdc", "eyes": 2, "eye": "3ab8a0", "brows": 2, "mouth": 1, "top": 13, "topc": "f4f2f0", "topc2": "d8a83a", "pants": 0, "pantsc": "1c1a28", "shoes": 3, "shoesc": "6a4028", "shoesc2": "d8a83a", "cape": 1, "neck": 1, "hat": 5, "held": 3, "tall": .92},
	"Rubber captain": {"race": 0, "skin": "f0b888", "hair": 2, "hairc": "1c1820", "eyes": 6, "eye": "2a1a18", "brows": 2, "mouth": 2, "marks": 3, "markc": "a85a4a", "top": 10, "topc": "d82a2a", "topc2": "f0dc6a", "pants": 3, "pantsc": "2a5ab8", "pantsc2": "f0dc6a", "shoes": 1, "shoesc": "c8a868", "shoesc2": "c8a868", "cape": 1, "neck": 1, "hat": 4, "hatc": "e8c868", "hatc2": "d82a2a", "held": 8},
	"Bald hero": {"race": 0, "skin": "ffdcb4", "hair": 29, "browc": "1c1820", "eyes": 6, "eye": "1c1820", "brows": 2, "mouth": 1, "top": 18, "topc": "f7c92e", "topc2": "2a2028", "pants": 7, "pantsc": "f7c92e", "pantsc2": "f7c92e", "belt": 1, "beltc": "1c1820", "beltc2": "f0c85a", "gloves": 8, "glovesc": "d02a2a", "glovesc2": "d02a2a", "shoes": 3, "shoesc": "d02a2a", "shoesc2": "d02a2a", "cape": 9, "capec": "f8f8fc", "capec2": "1c1820", "neck": 1, "hat": 5, "held": 8},
	"Festival drum": {"race": 0, "build": 1, "skin": "f6eedc", "buildc": "2f9a98", "buildc2": "e8602a", "hair": 29, "eyes": 6, "eye": "1c1820", "brows": 5, "mouth": 3, "top": 14, "pants": 0, "shoes": 5, "cape": 1, "neck": 1, "hat": 5, "held": 8},
	"Count": {"race": 2, "skin": "f4ece8", "hair": 28, "hairc": "1c1820", "eyes": 5, "eye": "ff2a3a", "brows": 3, "mouth": 6, "top": 11, "topc": "8a1a2a", "topc2": "f4f0ea", "pants": 7, "pantsc": "1c1820", "shoes": 8, "shoesc": "17151f", "shoesc2": "17151f", "cape": 5, "capec": "1c1420", "capec2": "b8283a", "neck": 6, "neckc2": "e0304a", "hat": 5, "held": 4},
	"One-eyed swordsman": {"race": 0, "skin": "e8b490", "hair": 2, "hairc": "1c1820", "eyes": 14, "eye": "3a2a28", "wink": 2, "brows": 1, "mouth": 1, "marks": 16, "markc": "a8604a", "top": 8, "topc": "1c1a24", "topc2": "1c1a24", "pants": 7, "pantsc": "1c1a24", "pantsc2": "1c1a24", "belt": 5, "beltc": "5a4030", "armour": 3, "armourc": "4a4a58", "armourc2": "5a4030", "gloves": 4, "glovesc": "4a4a58", "glovesc2": "2a2830", "shoes": 0, "shoesc": "2a2428", "shoesc2": "4a4a58", "cape": 4, "capec": "17151f", "neck": 1, "hat": 5, "held": 7, "tall": 1.1},
	"Masked ninja": {"race": 0, "skin": "ffe0c4", "hair": 8, "hairc": "dfe4ee", "browc": "a8b0c0", "eyes": 2, "eye": "2a2430", "brows": 2, "mouth": 1, "marks": 17, "markc": "a8604a", "mask": 6, "maskc": "1e2850", "hat": 23, "hatc": "1e2850", "top": 16, "topc": "5a7a4a", "topc2": "1e2850", "pants": 7, "pantsc": "1e2850", "pantsc2": "1e2850", "gloves": 3, "glovesc": "1e2038", "glovesc2": "a8b0c0", "shoes": 1, "shoesc": "1e2850", "shoesc2": "1e2850", "cape": 1, "neck": 1, "held": 8, "tall": 1.06},
	"Proud prince": {"race": 0, "tail": 6, "skin": "f6c9a0", "hair": 23, "hairc": "1c1820", "eyes": 1, "eye": "2a1a18", "brows": 3, "mouth": 4, "top": 18, "topc": "2a3a98", "topc2": "2a3a98", "pants": 7, "pantsc": "2a3a98", "pantsc2": "2a3a98", "armour": 1, "guard": 1, "gloves": 2, "glovesc": "f4f0ea", "glovesc2": "f4f0ea", "shoes": 0, "shoesc": "f4f0ea", "shoesc2": "e0a83a", "cape": 1, "neck": 1, "hat": 5, "held": 8, "tall": .95},
	"Ringed-eye wanderer": {"race": 0, "skin": "f6c9a0", "hair": 2, "hairc": "ff8a2a", "browc": "c8641a", "eyes": 21, "eye": "b8a4e0", "brows": 1, "mouth": 7, "top": 15, "topc": "1c1a24", "topc2": "c83040", "pants": 0, "pantsc": "1c1a24", "shoes": 1, "shoesc": "1c1a24", "cape": 1, "neck": 1, "hat": 5, "held": 8},
	"Bald general": {"race": 0, "tail": 6, "tailc": "5a3a28", "skin": "f0bc90", "hair": 29, "hairc": "1c1820", "eyes": 14, "eye": "1c1820", "brows": 1, "mouth": 7, "beard": 6, "mask": 13, "maskc": "e84a6a", "top": 14, "armour": 1, "armourc": "23232e", "armourc2": "c8842e", "guard": 1, "guardc": "c8842e", "guardc2": "23232e", "pants": 11, "pantsc": "23232e", "pantsc2": "23232e", "gloves": 1, "glovesc": "c8842e", "shoes": 0, "shoesc": "23232e", "shoesc2": "c8842e", "cape": 1, "neck": 1, "hat": 5, "held": 8, "tall": 1.2, "wide": 1.12, "head": .9},
	"Red-eyed exile": {"race": 0, "skin": "f8d8b8", "hair": 30, "hairc": "1c1820", "eyes": 15, "eye": "d02030", "brows": 2, "browc": "1c1820", "mouth": 1, "marks": 18, "markc": "a87a68", "hat": 7, "hatc": "1c1c28", "hatunder": 1, "top": 20, "topc": "1e1c2a", "topc2": "c8202c", "pants": 12, "pantsc": "1c1a24", "pantsc2": "f0ece2", "shoes": 1, "shoesc": "1c1a24", "shoesc2": "1c1a24", "cape": 1, "neck": 1, "held": 8, "tall": 1.06},
	"Spiral-masked stranger": {"race": 0, "skin": "f0c8a0", "hair": 2, "hairc": "1c1820", "eyes": 15, "eye": "d02030", "mask": 14, "maskc": "e8762a", "maskside": 0, "hat": 5, "top": 20, "topc": "1e1c2a", "topc2": "c8202c", "pants": 7, "pantsc": "1c1a24", "gloves": 2, "glovesc": "1c1a24", "shoes": 1, "shoesc": "1c1a24", "shoesc2": "1c1a24", "cape": 1, "neck": 1, "held": 8, "tall": 1.05},
	"Yellow flash": {"race": 0, "skin": "f6c9a0", "hair": 11, "hairc": "ffe23a", "eyes": 0, "eye": "3a8af0", "brows": 1, "mouth": 1, "hat": 7, "hatc": "1e2850", "top": 21, "topc": "f8f6f0", "topc2": "e0402a", "pants": 7, "pantsc": "1e2850", "pantsc2": "1e2850", "shoes": 1, "shoesc": "1e2850", "shoesc2": "1e2850", "cape": 1, "neck": 1, "held": 8, "tall": 1.08},
	"Last of the clan": {"race": 0, "skin": "ffe0c4", "hair": 8, "hairc": "1e2030", "eyes": 15, "eye": "d02030", "brows": 1, "mouth": 7, "hat": 7, "hatc": "1e2850", "top": 23, "topc": "2a3a7a", "topc2": "2a3a7a", "pants": 3, "pantsc": "f0ece4", "pantsc2": "f0ece4", "gloves": 5, "glovesc": "f0ece4", "shoes": 1, "shoesc": "2a3a7a", "shoesc2": "2a3a7a", "cape": 1, "neck": 1, "held": 8},
	"Green mentor": {"race": 0, "ears": 2, "skin": "6fb04a", "hair": 29, "browc": "4a7a34", "eyes": 1, "eye": "1c1820", "brows": 1, "mouth": 7, "hat": 17, "hatc": "f4f0ea", "hatc2": "6a3a98", "top": 1, "topc": "5a3a8a", "topc2": "5a3a8a", "belt": 4, "beltc": "3a7ad0", "beltc2": "3a7ad0", "pants": 1, "pantsc": "5a3a8a", "gloves": 1, "glovesc": "c8302a", "shoes": 4, "shoesc": "8a5a34", "shoesc2": "8a5a34", "cape": 10, "capec": "f8f6f4", "capec2": "f8f6f4", "neck": 1, "held": 8, "tall": 1.16},
	"Red-haired captain": {"race": 0, "skin": "f0bc90", "hair": 9, "hairc": "c8302a", "eyes": 0, "eye": "3a2a28", "brows": 1, "mouth": 1, "beard": 1, "marks": 3, "markc": "a85a4a", "markside": 1, "hat": 5, "top": 11, "topc": "f4f0ea", "topc2": "f4f0ea", "belt": 3, "beltc": "a82a34", "pants": 12, "pantsc": "6a4a34", "pantsc2": "4a3024", "shoes": 1, "shoesc": "6a4a34", "shoesc2": "6a4a34", "cape": 11, "capec": "1c1a24", "capec2": "c8a03a", "neck": 1, "held": 1, "tall": 1.12},
	"Bone king": {"race": 3, "skin": "f2ead8", "eye": "ffb02a", "hair": 29, "top": 12, "topc": "5a5a70", "topc2": "c8a03a", "pants": 2, "pantsc": "3a2a48", "pantsc2": "c8a03a", "shoes": 5, "cape": 6, "capec": "5a1a3a", "capec2": "f4f0ea", "neck": 1, "hat": 18, "hatc": "e8b83a", "hatc2": "b83aff", "held": 7}}
const CROWN := Vector3(0, .27, 0)
const DRAWERS := ["body", "face", "hair", "wear", "back", "hats"]


static func race(l: Dictionary) -> int:
	return clampi(int(l.get("race", 0)), 0, KIND.size() - 1)


## any saved or sent look, made whole. Ones from before the big wardrobe are carried over
static func full(l: Dictionary) -> Dictionary:
	var o := DEF.duplicate()
	if int(l.get("v", 1)) < 2 and not l.has("race"):
		if l.is_empty():
			return o
		for k in ["hair", "hat", "beard"]:
			o[k] = int(l.get(k, 0))
		o.mask = int(l.get("specs", 0))
		for q in [["skin", "skin", SKIN], ["hairc", "hairc", HAIR], ["eye", "eye", EYE], ["robe", "topc", CLOTH], ["cape", "capec", CLOTH], ["scarf", "neckc", CLOTH], ["hatc", "hatc", CLOTH]]:
			if l.has(q[0]):
				o[q[1]] = q[2][posmod(int(l[q[0]]), q[2].size())]
		return o
	for k in l:
		var v = l[k]
		if k in ["tall", "wide", "head"]:
			o[k] = clampf(float(v), .8, 1.2)
		elif DEF.has(k):
			if v is float or v is int:
				o[k] = int(v)
		elif COL.has(k) and v is String and Color.html_is_valid(v):
			o[k] = v
	return o


static func colour(l: Dictionary, k: String) -> String:
	var c: String = l.get(k, "")
	if c != "":
		return c
	match k:
		"eye2": return colour(l, "eye")
		"browc": return colour(l, "hairc")
		"tailc": return colour(l, "hairc")      # fur is hair, unless you say otherwise
	return COL.get(k, "")


## every colour somebody has on, skin left out. The same look gives the same list on every screen
static func palette(look: Dictionary) -> Array:
	var l := full(look)
	var o := []
	for q in [["hair", 29], ["top", 14], ["pants", -9], ["shoes", 5], ["cape", 1], ["hat", 5], ["neck", 1], ["gloves", 0], ["belt", 0], ["back", 0], ["mask", 0], ["armour", 0], ["guard", 0]]:
		var i := worn(l, q[0])
		if i == q[1]:
			continue
		var ks: Array = SLOT[q[0]][2]
		for j in ks.size():
			var n: String = q[0] + str(i) + ("b" if j == 1 else "")
			if not _surfaces(SLOT[q[0]][0]).s.has(n) and q[0] != "hair" or q[0] == "hair" and j == 1:
				continue
			var c := colour(l, ks[j])
			if l.get(ks[j], "") == "" and INK.has(n):
				c = INK[n]
			if c != "" and not o.has(c):
				o.append(c)
	return o if o.size() > 0 else ["d23a2a"]


## the one colour that somebody is, all in all: everything they wear, by how much of them it covers
static func tone(look: Dictionary) -> Color:
	var l := full(look)
	var sum := Vector3.ZERO
	var w := 0.0
	var hues := []
	for q in [["top", 4.0, 14], ["cape", 2.5, 1], ["pants", 2.2, -9], ["hat", 1.6, 5], ["hair", .6, 29], ["neck", .7, 1], ["gloves", .5, 0], ["shoes", .7, 5], ["belt", .2, 0], ["armour", 3.0, 0], ["guard", .8, 0]]:
		var i := worn(l, q[0])
		if i == q[2]:
			continue
		for j in 2:
			var ks: Array = SLOT[q[0]][2]
			var k: String = ks[mini(j, ks.size() - 1)]
			var c := Color(colour(l, k))
			var ink: String = q[0] + str(i) + ("b" if j == 1 else "")
			if l.get(k, "") == "" and INK.has(ink):
				c = Color(INK[ink])
			var a: float = q[1] * (.9 if j == 0 else .1)
			sum += Vector3(c.r, c.g, c.b) * a
			hues.append(Vector2.from_angle(c.h * TAU) * c.s * sqrt(c.v) * a)
			w += a
	sum /= maxf(w, .01)
	# green and orange together are not yellow: the strongest colour, and whatever is close enough to it to blend in
	var chroma := Vector2.ZERO
	for q in hues:
		var near := Vector2.ZERO
		for z in hues:
			if z.length() > .001 and q.length() > .001 and absf(q.angle_to(z)) < .9:
				near += z
		if near.length() > chroma.length():
			chroma = near
	chroma /= maxf(w, .01)
	var m := Color(sum.x, sum.y, sum.z)
	if chroma.length() < .13:      # black, white and grey: light with hardly any colour in it
		return Color.from_hsv(m.h, minf(m.s, .10), lerpf(.55, 1.0, m.v))
	# a plain average of cloth is mud. The same hue, as light
	return Color.from_hsv(fposmod(chroma.angle() / TAU, 1.0), clampf(chroma.length() * 1.6 + .32, .45, .88), lerpf(.80, 1.0, m.v))


## which thing is worn in a slot, once the kind of person has had its say
static func worn(l: Dictionary, s: String) -> int:
	var i: int = l[s]
	return KIND[race(l)][2].get(s, 0) if i == -1 else i


static func shuffle(rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng if rng else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var o := DEF.duplicate()
	o.race = r.randi() % KIND.size()
	be(o, o.race)
	for s in SLOT:
		var L: Array = SLOT[s][1].keys()
		if s in ["build", "ears", "horns", "tail", "wings"] or s in ["beard", "marks", "mask", "back", "gloves", "belt"] and r.randf() < .6 or s in ["wink", "armour", "guard"] and r.randf() < .88 or s == "eyes" and r.randf() < .5:
			continue
		o[s] = L[r.randi() % L.size()]
	if o.hat == 6 or o.hat in [8, 12, 25, 26, 27, 28] and r.randf() < .7:
		o.hat = 5
	if o.top == 14 and o.armour == 0:
		o.top = 8
	if o.mouth in [8, 11, 12]:
		o.mouth = 0
	if o.eyes in [8, 11]:
		o.eyes = 0
	o.hairc = MORE.hairc[r.randi() % MORE.hairc.size()]
	# three colours that go together, and a light and a dark
	var h := r.randf()
	var p := [Color.from_hsv(h, .55 + r.randf() * .3, .55 + r.randf() * .3), Color.from_hsv(fposmod(h + [.5, .33, .08][r.randi() % 3], 1.0), .6, .85), Color.from_hsv(h, .25, .22), Color.from_hsv(h, .06, .93), Color.from_hsv(fposmod(h + .08, 1.0), .5, .4)]
	for k in COL:
		if k.ends_with("2") and k != "eye2" or k in ["topc", "pantsc", "shoesc", "beltc", "glovesc", "capec", "hatc", "neckc", "backc", "maskc"]:
			o[k] = p[r.randi() % p.size()].to_html(false)
	o.tall = snappedf(1.0 + r.randf_range(-.1, .1), .01)
	return o


## become another kind: its skin, its eyes; clothes and hair stay
static func be(l: Dictionary, i: int) -> void:
	for k in ["skin", "eye", "hornc", "wingc", "wingc2"]:
		l.erase(k)
	l.race = i
	for k in ["ears", "horns", "tail", "wings"]:
		l[k] = -1
	for k in ["eyes", "mouth"]:
		l[k] = 0
	for k in KIND[i][3]:
		if str(KIND[i][3][k]) != "":
			l[k] = KIND[i][3][k]


# ------------------------------------------------------------------ putting it on
## a fresh body, wearing nothing yet
static func body() -> Node3D:
	return G.model("w_body")


## how tall and how broad
static func frame(look: Dictionary, form := "") -> Vector3:
	var l := full(look)
	var h: float = KIND[race(l)][4] * l.tall
	if l.build == 1:
		h *= 1.12
	return Vector3(h * l.wide, h, h * l.wide)


const REACH := {0: .68, 1: .74, 2: .72, 3: .66, 4: .36, 5: .75, 6: .80, 7: .84, 8: .0, 9: .37, 10: .48, 11: .42}


## what is held; nothing, for bare hands
static func weapon(l: Dictionary) -> Node3D:
	var i: int = full(l).held
	if int(full(l).gloves) in [13, 14]:      # no fingers to hold anything with
		i = 8
	return null if i == 8 else G.model("staff" if i == 0 else "held%d" % i)


static func _surfaces(d: String) -> Dictionary:
	var k := "drawer_" + d
	if not _has(k):
		var s: Node3D = load("res://models/w_%s.glb" % d).instantiate()
		var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
		var o := {}
		for i in mi.mesh.get_surface_count():
			var n: String = mi.mesh.surface_get_material(i).resource_name
			var w := n.split(".")
			if not o.has(w[1]):
				o[w[1]] = []
			o[w[1]].append([i, w[0]])
		var all := []
		for i in mi.mesh.get_surface_count():
			all.append(mi.mesh.surface_get_arrays(i))
		_keep(k, {"mesh": mi.mesh, "skin": mi.skin, "s": o, "a": all})
		s.free()
	return _got(k)


static func _split(n: String) -> Array:   # "top3b" -> top, 3, b
	var a := 0
	while a < n.length() and not n[a].is_valid_int():
		a += 1
	var b := a
	while b < n.length() and n[b].is_valid_int():
		b += 1
	return [n.left(a), int(n.substr(a, b - a)), n.substr(b)]


## what is on this person right now: slot -> number
static func outfit(l: Dictionary, form := "") -> Dictionary:
	var o := {}
	for s in SLOT:
		o[s] = worn(l, s)
	var r := race(l)
	var b: int = KIND[r][1]
	if form == "oldwolf":
		b = 2
		o.merge({"eyes": 13, "ears": 3, "tail": 1, "horns": 0, "mouth": 12, "brows": 5, "beard": 0, "marks": 0, "mask": 0, "hat": 5, "top": 14, "pants": 8, "shoes": 5, "gloves": 0, "hair": 29, "back": 0, "neck": 1, "belt": 0, "wink": 0, "armour": 0, "guard": 0}, true)
	elif b == 1:
		o.merge({"eyes": 12, "mouth": 12, "brows": 5, "marks": 0, "beard": 0, "wink": 0}, true)
	var bare: bool = o.top in [1, 4, 10, 14, 19, 23] or b != 0
	if o.mask == 4:      # nothing looks out through a blindfold
		o.eyes = -9
		o.wink = 0
	for s in SIDED:
		o[SIDED[s][1]] = int(l[SIDED[s][1]] != 0 and o[s] in SIDED[s][0])
	o.hatunder = int(l.hatunder != 0 and o.hat in UNDER and o.hair != 29)
	if o.hat in [25, 26, 27, 28]:      # nothing sticks out of that
		o.horns = 0
		o.ears = 6
		if o.hat != 26:
			o.merge({"hair": 29, "beard": 0, "mask": 0}, true)
		elif o.hair in HANGS or o.hair in [14, 20, 21, 22, 26, 30]:      # it is pinned up in there
			o.hair = 0
	if o.mask in [6, 8]:
		o.mouth = 12
		if o.beard != 2:
			o.beard = 0
	o["body"] = b
	o["torso"] = b if bare else -9
	o["arms"] = b if o.top in [1, 8, 10, 14, 6, 19, 21, 22, 23] or b != 0 else -9
	o["legs"] = b if o.pants in [3, 4, 8, 11] or b != 0 else -9
	o["feet"] = b if o.shoes in [1, 5, 7] or b == 1 else -9
	o["stone"] = 0 if r == 7 and form == "" else -9
	if o.build == 1:      # all drum: nothing to hang a coat on
		o.merge({"body": 3, "torso": -9, "arms": 3, "legs": 3, "feet": 3 if o.shoes in [1, 5, 7] else -9, "stone": -9, "loop": 1 if o.hat == 5 and o.hair == 29 else -9, "ears": -9, "horns": -9,
			"top": 14, "pants": -9, "belt": 0, "gloves": 0, "armour": 0, "guard": 0, "cape": 1, "neck": 1, "back": 0}, true)
		if b == 1:      # (and it keeps its face, whatever kind it is)
			for s in ["eyes", "mouth", "brows"]:
				o[s] = worn(l, s)
	return o


## which box of faces: a drum's is flat
static func _file(d: String, o: Dictionary) -> String:
	return "face1" if d == "face" and o.build == 1 else d


## a head's things, on something wider than a head
static func _drum_fit(A: Array, d: String) -> void:
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	for i in V.size():
		var p := V[i]
		V[i] = Vector3(p.x * 1.86, (p.y - .900) * 1.86 + .650, (p.z - .158) * 1.86 + .2300) if d == "face" else (p - Vector3(0, .93, 0)) * 1.66 + Vector3(0, .645, 0)
	A[Mesh.ARRAY_VERTEX] = V


## a drum's shoulders are a good way further out than a person's. Whoever poses it takes that off first and puts it back after
static func spread(sk: Skeleton3D, on: bool) -> void:
	if sk.get_meta("wide", false) == on or on and not sk.get_meta("drum", false):
		return
	sk.set_meta("wide", on)
	for s in [["armR", -1.0], ["armL", 1.0]]:
		var i := sk.find_bone(s[0])
		sk.set_bone_pose_position(i, sk.get_bone_pose_position(i) + Vector3(.155 * s[1], -.055, .02) * (1.0 if on else -1.0))


# What was worked out once is kept, behind a lock: the wardrobe works things out on other threads.
static var kept := {}
static var lock := Mutex.new()


static func _has(k: String) -> bool:
	lock.lock()
	var y := kept.has(k)
	lock.unlock()
	return y


static func _got(k: String):
	lock.lock()
	var v = kept.get(k)
	lock.unlock()
	return v


static func _keep(k: String, v) -> void:
	lock.lock()
	kept[k] = v
	lock.unlock()


static func _drop(k: String) -> void:
	lock.lock()
	kept.erase(k)
	lock.unlock()


## the points of one piece, to do with as you like
static func _arrays(S: Dictionary, e: int) -> Array:
	return S.a[e].duplicate(true)


## which pieces of a drawer this outfit takes, and what the result goes by
static func _names(S: Dictionary, o: Dictionary) -> Array:
	var names := []
	for n in S.s:
		var w := _split(n)
		if o.get(w[0], -9) == w[1] and not (w[0] == "tail" and w[1] == 6):      # (that one is made of many pieces, see tail.gd)
			names.append(n)
	return names


static func _key(d: String, names: Array, o: Dictionary) -> String:
	var flat := [o.build, o.hat, o.mask, o.hatside, o.hatunder] if d == "hair" else [o.top, o.pants, o.shoes, o.gloves, o.belt, o.armour, o.guard] if d in ["body", "wear"] else [o.build, o.wink, int(o.hat == 23), o.markside, o.maskside, o.hatside] + ([1, o.hair] if d == "hats" and o.hatunder == 1 else [])
	return "w_%s_%s_%s" % [d, "+".join(names), flat]


## those pieces, fitted to each other: [points, which piece, its paint, its name]
static func _cut(d: String, names: Array, o: Dictionary) -> Array:
	var S := _surfaces(_file(d, o))
	var out := []
	for n in names:
		for e in S.s[n]:
			var A := _arrays(S, e[0])
			if d == "hair":
				_flow(A, o)
				if o.hatunder == 0:
					_tuck(A, o)
				if A[Mesh.ARRAY_INDEX].is_empty():      # all of it is in there
					continue
			elif d in ["body", "wear"]:
				if n.begins_with("top") and o.armour > 0:
					_tamp(A, o)
				if n.begins_with("armour"):
					_over(A, o)
				elif n.begins_with("guard"):
					_let_out(A, o)
					_clear(A, _around(o, ["top", "pants"], .47), .010, .47)
				elif n.begins_with("belt"):
					_let_out(A, o)
				elif n.begins_with("top") and o.gloves in ON_TOP or n.begins_with("gloves") and not o.gloves in ON_TOP:
					_cuffs(A, n, o)
				elif n.begins_with("pants"):
					_gather(A, o)
					if o.shoes in BOOTS and o.pants in INTO:
						_into(A, o)
				if not _hide(A, d, n, e[0], o):
					continue
				if d == "wear" and not _layer(A, n, e[0], S):
					continue
				if d == "body" and o.pants >= 0:
					_slim(A, n, o)
				_joints(A, n, S.skin)
			else:
				var w: String = _split(n)[0]
				var side := -1.0 if o.hatside == 1 else 1.0
				if w == "eyes" and o.wink > 0 and not _half(A, 1.0 if o.wink == 1 else -1.0):
					continue
				if w in ["eyes", "wink", "brows"] and o.hat == 23 and not _half(A, side):      # what is under the band
					continue
				if SIDED.has(w) and o[SIDED[w][1]] == 1:
					_mirror(A)
				if w == "hat" and o.hatunder == 1 and not _beneath(A, o.hair):
					continue
			if o.build == 1 and d in ["face", "hair", "hats"]:
				_drum_fit(A, d)
			out.append([A, e[0], e[1], n])
	return out


## take away what is on that side of the face. s: 1 its left, -1 its right
static func _half(A: Array, s: float) -> bool:
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var J := PackedInt32Array()
	for t in range(0, I.size(), 3):
		if (V[I[t]].x + V[I[t + 1]].x + V[I[t + 2]].x) * s <= 0:
			J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
	A[Mesh.ARRAY_INDEX] = J
	return J.size() > 0


## the same thing on the other side
static func _mirror(A: Array) -> void:
	for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		var V: PackedVector3Array = A[ch]
		for i in V.size():
			V[i].x = -V[i].x
		A[ch] = V
	if A[Mesh.ARRAY_TANGENT]:
		var T = A[Mesh.ARRAY_TANGENT]
		for i in range(0, T.size(), 4):
			T[i] = -T[i]
			T[i + 3] = -T[i + 3]
		A[Mesh.ARRAY_TANGENT] = T
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	for t in range(0, I.size(), 3):
		var a := I[t]
		I[t] = I[t + 1]
		I[t + 1] = a
	A[Mesh.ARRAY_INDEX] = I


## how far out a body is, all the way round, a slice at a time: 24 ways by 42 slices of 2 cm
const RA := 24
const RH := 42


static func _rk(p: Vector3) -> int:
	return int(fposmod(atan2(p.x, p.z) / TAU, 1.0) * (RA - .01)) + RA * clampi(int(p.y / .02), 0, RH - 1)


static func _around(o: Dictionary, slots: Array, below := .72) -> PackedFloat32Array:
	var key := "round_%s_%s_%s" % [slots.map(func(s): return o[s]), slots, below]
	if _has(key):
		return _got(key)
	var r := PackedFloat32Array()
	r.resize(RA * RH)
	for s in slots:
		var S := _solid(s, o[s])
		for f in S[2].size():
			if S[2][f] in [1, 2]:
				continue
			var a: Vector3 = S[1][f * 3]
			var b: Vector3 = S[1][f * 3 + 1]
			var c: Vector3 = S[1][f * 3 + 2]
			for p in [a, b, c, (a + b) * .5, (b + c) * .5, (a + c) * .5, (a + b + c) / 3.0]:
				if p.y < below:
					var k := _rk(p)
					r[k] = maxf(r[k], Vector2(p.x, p.z).length())
	_keep(key, r)
	return r


## how far in the inside of this thing is, the same way round. 9 where there is none
static func _inner(V: PackedVector3Array, below: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(RA * RH)
	r.fill(9.0)
	for p in V:
		if p.y < below:
			var k := _rk(p)
			r[k] = minf(r[k], Vector2(p.x, p.z).length())
	return r


## let out, only where it has to be, until it clears what is under it
static func _clear(A: Array, R: PackedFloat32Array, room: float, below: float, most := .09) -> void:
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var In := _inner(V, below)
	var D := PackedFloat32Array()
	D.resize(RA * RH)
	for k in D.size():
		if In[k] < 5.0 and R[k] > 0:
			D[k] = clampf(R[k] + room - In[k], 0, most)
	for turn in 2:      # the neighbours come along
		var E_ := D.duplicate()
		for y in RH:
			for x in RA:
				for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var yy: int = y + q[1]
					if yy >= 0 and yy < RH:
						E_[y * RA + x] = maxf(E_[y * RA + x], D[yy * RA + posmod(x + q[0], RA)] * (1.0 if turn == 0 else .8))
		D = E_
	for i in V.size():
		var p := V[i]
		var u := fposmod(atan2(p.x, p.z) / TAU, 1.0) * RA - .5
		var h := clampf(p.y / .02 - .5, 0, RH - 1.01)
		var x0 := floori(u)
		var y0 := int(h)
		var a := lerpf(D[y0 * RA + posmod(x0, RA)], D[y0 * RA + posmod(x0 + 1, RA)], u - x0)
		var b := lerpf(D[(y0 + 1) * RA + posmod(x0, RA)], D[(y0 + 1) * RA + posmod(x0 + 1, RA)], u - x0)
		var q := Vector2(p.x, p.z)
		q += q.normalized() * lerpf(a, b, h - y0)
		V[i] = Vector3(q.x, p.y, q.y)
	A[Mesh.ARRAY_VERTEX] = V


## armour on top of whatever is worn: wider for a thick jacket, higher on padded shoulders
static func _over(A: Array, o: Dictionary) -> void:
	_clear(A, _around(o, ["top", "pants"]), .005, .74, .030)
	var key := "lift_%d_%d" % [o.armour, o.top]
	if not _has(key):
		var hi := .0
		var lo := 9.0
		for p in _solid("top", o.top)[1]:
			if absf(p.z) < .04 and absf(absf(p.x) - .085) < .015:
				hi = maxf(hi, p.y)
		for p in _solid("armour", o.armour)[1]:
			if absf(p.z) < .04 and absf(absf(p.x) - .085) < .015 and p.y > .70:
				lo = minf(lo, p.y)
		_keep(key, clampf(hi + .005 - lo, 0, .035))
	var up: float = _got(key)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	for i in V.size():
		V[i].y += up * smoothstep(.64, .73, V[i].y)
		V[i].x += up * .7 * signf(V[i].x) * smoothstep(.10, .16, absf(V[i].x)) * smoothstep(.62, .68, V[i].y)
	A[Mesh.ARRAY_VERTEX] = V


## the armour as it sits on this outfit: its points
static func _fitted(o: Dictionary) -> PackedVector3Array:
	var key := "fitted_%d_%d_%d" % [o.armour, o.top, o.pants]
	if not _has(key):
		var B := PackedVector3Array()
		var S := _surfaces("wear")
		for n in S.s:
			var w := _split(n)
			if w[0] == "armour" and w[1] == o.armour:
				for e in S.s[n]:
					var A := _arrays(S, e[0])
					_over(A, o)
					B.append_array(A[Mesh.ARRAY_VERTEX])
		_keep(key, B)
	return _got(key)


## how far in its inside is, all over, not only at the corners of its faces
static func _lining(o: Dictionary) -> PackedFloat32Array:
	var key := "lining_%d_%d_%d" % [o.armour, o.top, o.pants]
	if not _has(key):
		var P := PackedVector3Array()
		var S := _surfaces("wear")
		for n in S.s:
			var w := _split(n)
			if w[0] == "armour" and w[1] == o.armour:
				for e in S.s[n]:
					var A := _arrays(S, e[0])
					_over(A, o)
					var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
					var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
					for t in range(0, I.size(), 3):
						var a := V[I[t]]
						var b := V[I[t + 1]]
						var c := V[I[t + 2]]
						var m := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / .012), 1, 10)
						for i in m + 1:
							for j in m + 1 - i:
								P.append(a + (b - a) * (float(i) / m) + (c - a) * (float(j) / m))
		_keep(key, _inner(P, .73))
	return _got(key)


## and what is under armour is pressed flat by it
static func _tamp(A: Array, o: Dictionary) -> void:
	var In := _lining(o)
	var L := _limbs(A, _surfaces("wear").skin)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var gap := .012 if o.armour == 3 else .004      # ribbons and ties lie well under the steel
	for i in V.size():
		if L[i] != 0 or V[i].y > .73:
			continue
		var h := _rk(V[i])
		var q := Vector2(V[i].x, V[i].z)
		if In[h] < 5.0 and q.length() > In[h] - gap:
			q = q.normalized() * (In[h] - gap)
			V[i] = Vector3(q.x, V[i].y, q.y)
	A[Mesh.ARRAY_VERTEX] = V


## is everything this outfit needs worked out? (on the main thread: it also opens the drawers)
static func is_ready(look: Dictionary) -> bool:
	var o := outfit(full(look), "")
	var y := true
	for d in DRAWERS:
		var S := _surfaces(_file(d, o))
		var names := _names(S, o)
		var key := _key(d, names, o)
		if names.size() > 0 and not _has(key) and not _has("cut_" + key):
			y = false
	return y


## the slow half of dressing somebody. Any thread, once is_ready has been asked
static func prepare(look: Dictionary) -> void:
	var o := outfit(full(look), "")
	for d in DRAWERS:
		var names := _names(_surfaces(_file(d, o)), o)
		var key := _key(d, names, o)
		if names.size() > 0 and not _has(key) and not _has("cut_" + key):
			var c := _cut(d, names, o)
			if not _has(key):
				_keep("cut_" + key, c)


static func apply(root: Node3D, look: Dictionary, form := "") -> void:
	var l := full(look)
	for c in root.find_children("Crown*", "BoneAttachment3D", true, false):
		c.get_parent().remove_child(c)
		c.free()
	if root.find_children("*", "Skeleton3D", true, false).is_empty():
		return
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	if sk.find_bone("tail1") < 0:   # the village has its own, simpler people
		_villager(root, look)
		return
	if form == "golden":   # the hair stands up and turns to gold; no hat stays on that
		l = l.duplicate()
		if l.hair != 29:
			l.hair = 6
		l.merge({"hat": 5, "hairc": "ffd93a", "tailc": "ffd93a", "browc": "e8b820", "eye": "2fd8b0"}, true)
	var o := outfit(l, form)
	spread(sk, false)
	sk.set_meta("drum", o.build == 1 and form != "wolf")
	spread(sk, true)
	for d in DRAWERS:
		var S := _surfaces(_file(d, o))
		var mi: MeshInstance3D = sk.get_node_or_null("w_" + d)
		if mi == null:
			for q in sk.get_children():
				if q is MeshInstance3D and not String(q.name).begins_with("w_"):
					q.free()
			mi = MeshInstance3D.new()
			mi.name = "w_" + d
			mi.skin = S.skin
			sk.add_child(mi)
			mi.skeleton = NodePath("..")
		mi.skin = S.skin
		var names := _names(S, o)
		mi.visible = names.size() > 0
		if names.is_empty():
			mi.mesh = null
			continue
		var key := _key(d, names, o)
		if not _has(key):
			var m := ArrayMesh.new()
			var ks := []
			for q in _got("cut_" + key) if _has("cut_" + key) else _cut(d, names, o):
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[0], [], {}, S.mesh.surface_get_format(q[1]) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				ks.append([q[2], q[3]])
			m.custom_aabb = AABB(Vector3(-1, -.3, -1), Vector3(2, 2.4, 2))
			_keep(key, [m, ks])
			_drop("cut_" + key)
		mi.mesh = _got(key)[0]
		mi.set_meta("parts", _got(key)[1].map(func(q): return q[1]))
		for i in _got(key)[1].size():
			var q: Array = _got(key)[1][i]
			mi.set_surface_override_material(i, _paint(q[0], q[1], l))
	var rope = sk.get_node_or_null("TailRig")
	var wound := 0.0
	if rope:
		wound = rope.wind
		sk.remove_child(rope)
		rope.free()
	if o.get("tail", -9) == 6:
		rope = load("res://scripts/tail.gd").new()
		var S := _surfaces("back")
		rope.setup(sk, o, _paint("toon", "tail6h", l), _arrays(S, S.s["tail6h"][0][0])[Mesh.ARRAY_COLOR][0])
		sk.add_child(rope)
		rope.wind = wound
		rope.goal = 1.0 if wound > .5 else 0.0
		rope.bend()
	sk.set_bone_pose_scale(sk.find_bone("head"), Vector3.ONE * l.head)
	if o.hat == 6:
		_crown(root)


const OVER := {"torso": ["top", "pants", "belt"], "arms": ["top", "gloves"], "legs": ["pants", "top", "shoes"], "feet": ["shoes", "pants"], "body": ["gloves", "top"], "pants": ["top", "shoes"], "shoes": ["pants"], "gloves": ["top"], "top": ["gloves"]}


## how far something may stand out of what is over it and still belong under it
const DEEP := {"pantstop": .014, "pantsshoes": .008, "shoespants": -.002, "topgloves": .006, "glovestop": .006}


## a worn thing as one solid: [to shoot at, its corners, which limb each face hangs on]
static func _solid(slot: String, i: int) -> Array:
	var key := "solid_%s%d" % [slot, i]
	if not _has(key):
		var S := _surfaces("wear")
		var F := PackedVector3Array()
		var B := PackedByteArray()
		for n in S.s:
			var w := _split(n)
			if w[0] != slot or w[1] != i:
				continue
			for e in S.s[n]:
				var A: Array = _arrays(S, e[0])
				var L := _limbs(A, S.skin)
				for k in A[Mesh.ARRAY_INDEX]:
					F.append(A[Mesh.ARRAY_VERTEX][k])
				for k in range(0, A[Mesh.ARRAY_INDEX].size(), 3):
					B.append(L[A[Mesh.ARRAY_INDEX][k]])
		var t: TriangleMesh = null
		var box := AABB()
		if F.size() > 0:
			t = TriangleMesh.new()
			t.create_from_faces(F)
			box = AABB(F[0], Vector3.ZERO)
			for p in F:
				box = box.expand(p)
		_keep(key, [t, F, B, box.grow(.02)])
	return _got(key)


## which limb each point hangs on: 0 the trunk, then left and right arm, left and right leg
static func _limbs(A: Array, skin: Skin) -> PackedByteArray:
	var of := PackedByteArray()
	for i in skin.get_bind_count():
		var n := String(skin.get_bind_name(i))
		var side := 1 if n.ends_with("R") else 0
		of.append(1 + side if n.left(3) in ["arm", "for", "han"] else 3 + side if n.left(3) in ["leg", "shi", "foo"] else 0)
	var J = A[Mesh.ARRAY_BONES]
	var W = A[Mesh.ARRAY_WEIGHTS]
	var N: int = A[Mesh.ARRAY_VERTEX].size()
	var w: int = J.size() / N
	var out := PackedByteArray()
	out.resize(N)
	for i in N:
		var b := 0
		for k in range(1, w):
			if W[i * w + k] > W[i * w + b]:
				b = k
		out[i] = of[J[i * w + b]]
	return out


## Skin and everything over it bend at the same places by the same amount, so nothing underneath comes out at an elbow or a knee.
## And a skirt goes along with the legs that are in it
static func _joints(A: Array, n: String, skin: Skin) -> void:
	if n.begins_with("armour") or n.begins_with("guard") or _has("no_joints"):
		return
	var at := {}
	for i in skin.get_bind_count():
		at[String(skin.get_bind_name(i))] = i
	if not at.has("foreL") or not at.has("shinL"):
		return
	var L := _limbs(A, skin)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var J = A[Mesh.ARRAY_BONES]
	var W = A[Mesh.ARRAY_WEIGHTS]
	var w: int = J.size() / V.size()
	var skirt := n.begins_with("top") or n.begins_with("pants")
	var open_: bool = n.begins_with("top") or n.begins_with("pants") and (_split(n)[1] in SKIRTS or n.begins_with("pants10b"))      # one round both legs: no knee in it
	var low_y := 9.0
	for p in V:
		low_y = minf(low_y, p.y)
	var long_: bool = open_ and n.begins_with("top") and low_y < .26
	for i in V.size():
		var p := V[i]
		if L[i] == 0 and not (skirt and p.y < .46):
			continue
		var h := {}
		for k in w:
			if W[i * w + k] > 0:
				h[J[i * w + k]] = h.get(J[i * w + k], 0.0) + W[i * w + k]
		var mine := 0.0      # (a strap round a thigh is no skirt)
		for q in ["legL", "legR", "shinL", "shinR"]:
			mine += h.get(at[q], 0.0)
		if mine > .985 and n.begins_with("top"):
			continue
		if L[i] == 0 or L[i] > 2 and open_:
			for q in ["legL", "legR", "shinL", "shinR", "footL", "footR"]:
				if h.has(at[q]):
					h[at.hips] = h.get(at.hips, 0.0) + h[at[q]]
					h.erase(at[q])
			var hip: float = h.get(at.hips, 0.0)
			if at.has("chest") and h.has(at.chest):      # a coat hangs from the shoulders, and is pushed by the legs all the same
				var c := smoothstep(.46, .34, p.y)
				hip += h[at.chest] * c
				h[at.chest] *= 1.0 - c
			var go := hip * smoothstep(.46, .34, p.y) * .96
			if long_:      # room for what you sit on
				V[i] = p + Vector3(p.x * .3, 0, p.z).normalized() * .038 * smoothstep(-.02, -.07, p.z) * smoothstep(.47, .41, p.y) * smoothstep(.20, .30, p.y)
			var left := smoothstep(-.065, .065, p.x)
			var low := smoothstep(.24, .10, p.y) * .55 * smoothstep(.03, -.08, p.z)      # a heel only ever comes up behind
			h[at.hips] = hip - go
			for q in [["L", left], ["R", 1.0 - left]]:
				var g: float = go * q[1]
				h[at["leg" + q[0]]] = h.get(at["leg" + q[0]], 0.0) + g * (1.0 - low)
				h[at["shin" + q[0]]] = h.get(at["shin" + q[0]], 0.0) + g * low
		else:
			var s := "L" if L[i] in [1, 3] else "R"
			var a: int = at[("arm" if L[i] < 3 else "leg") + s]
			var b: int = at[("fore" if L[i] < 3 else "shin") + s]
			var both: float = h.get(a, 0.0) + h.get(b, 0.0)
			var u := smoothstep(-.22, .22, _along(p)[0]) if L[i] < 3 else smoothstep(.255, .165, p.y)
			h[a] = both * (1.0 - u)
			h[b] = both * u
			if L[i] > 2:
				var f: int = at["foot" + s]
				both = h[b] + h.get(f, 0.0)
				u = smoothstep(.100, .045, p.y)
				h[b] = both * (1.0 - u)
				h[f] = both * u
		var ks := h.keys()
		if ks.size() > w:
			ks.sort_custom(func(x, y): return h[x] > h[y])
		var sum := 0.0
		for k in mini(w, ks.size()):
			sum += h[ks[k]]
		for k in w:
			J[i * w + k] = ks[k] if k < ks.size() else 0
			W[i * w + k] = h[ks[k]] / sum if k < ks.size() else 0.0
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_BONES] = J
	A[Mesh.ARRAY_WEIGHTS] = W


## gloves that go over a sleeve; the others go up inside it
const ON_TOP := [4, 8, 9]


## where a point is along the arm (0 at the elbow, 1 at the wrist), and the middle of the arm there
static func _along(p: Vector3) -> Array:
	var s := signf(p.x)
	var E := Vector3(.215 * s, .58, -.005)
	var D := Vector3(.085 * s, -.10, .015) if (p - E).dot(Vector3(.085 * s, -.10, .015)) > 0 else Vector3(.10 * s, -.11, -.005)
	var u := (p - E).dot(D) / D.length_squared()
	return [u, E + D * u]


## how thick a sleeve is, a slice at a time from the shoulder to past the wrist. 0 where there is none
static func _sleeve(top: int) -> PackedFloat32Array:
	var key := "sleeve_%d" % top
	if not _has(key):
		var bins := []
		for i in 28:
			bins.append([])
		var S := _solid("top", top)
		for f in S[2].size():
			if S[2][f] in [1, 2]:
				var q := _along(S[1][f * 3])
				bins[clampi(int((q[0] + 1.0) * 12), 0, 27)].append(S[1][f * 3].distance_to(q[1]))
		var R := PackedFloat32Array()
		for b in bins:
			b.sort()
			R.append(b[b.size() / 3] if b.size() > 3 else 0.0)
		_keep(key, R)
	return _got(key)


## a sleeve gathered in under a gauntlet, or a fine glove kept inside the sleeve
static func _cuffs(A: Array, n: String, o: Dictionary) -> void:
	var L := _limbs(A, _surfaces("wear").skin)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var R := _sleeve(o.top)
	var sleeve := n.begins_with("top")
	for i in V.size():
		if L[i] != 1 and L[i] != 2:
			continue
		var q := _along(V[i])
		var lim := 9.0
		if sleeve:
			lim = lerpf(.12, .036, smoothstep(-.18, .16, q[0]))
		elif q[0] < 1.12:
			var b: float = clampf((q[0] + 1.0) * 12 - .5, 0, 26.99)
			if R[int(b)] > 0 and R[int(b) + 1] > 0:
				lim = lerpf(R[int(b)], R[int(b) + 1], b - int(b)) - .004
		var d: Vector3 = V[i] - q[1]
		if d.length() > lim:
			V[i] = q[1] + d.normalized() * lim
	A[Mesh.ARRAY_VERTEX] = V


## straight trouser legs go down into boots; baggy ones hang over them
const INTO := [6, 7, 13]
const SKIRTS := [4, 5]
const BOOTS := [0, 3, 4, 6, 9]


## how wide a tall boot is, a slice at a time from the ground up: [middle, how far out] for each leg
static func _shaft(i: int) -> Array:
	var key := "shaft_%d" % i
	if not _has(key):
		var bins := []
		for k in 48:
			bins.append(PackedVector2Array())
		var S := _solid("shoes", i)
		for p in S[1]:
			bins[clampi(int(p.y / .012), 0, 23) + (24 if p.x > 0 else 0)].append(Vector2(p.x, p.z))
		var out := []
		for b in bins:
			if b.size() < 6:
				out.append(null)
				continue
			var lo: Vector2 = b[0]
			var hi: Vector2 = b[0]
			for p in b:
				lo = lo.min(p); hi = hi.max(p)
			var R := []
			for p in b:
				R.append(p.distance_to((lo + hi) * .5))
			R.sort()
			out.append([(lo + hi) * .5, R[R.size() * 3 / 5]])
		_keep(key, out)
	return _got(key)


static func _into(A: Array, o: Dictionary) -> void:
	var T := _shaft(o.shoes)
	var L := _limbs(A, _surfaces("wear").skin)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var top := 0
	for k in 24:
		if T[k]:
			top = k
	for i in V.size():
		if L[i] < 3 or V[i].y > (top + 4) * .012:
			continue
		var k := clampi(int(V[i].y / .012), mini(8, top - 4), maxi(top - 4, 5)) + (24 if V[i].x > 0 else 0)      # (the last few are the rim and its lid)
		if T[k] == null:
			continue
		var d := Vector2(V[i].x, V[i].z) - (T[k][0] as Vector2)
		var lim: float = lerpf(T[k][1] * .55, T[k][1] - .009, smoothstep(top - 2.5, top - .3, V[i].y / .012)) + .05 * smoothstep(top - .5, top + 3, V[i].y / .012)
		if d.length() > lim:
			d = (T[k][0] as Vector2) + d.normalized() * lim
			V[i] = Vector3(d.x, V[i].y, d.y)
	A[Mesh.ARRAY_VERTEX] = V
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]      # and what is well down inside the boot is nobody's business
	var J := PackedInt32Array()
	var low := (top - 2) * .012
	for t in range(0, I.size(), 3):
		if V[I[t]].y > low or V[I[t + 1]].y > low or V[I[t + 2]].y > low:
			J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
	A[Mesh.ARRAY_INDEX] = J


## which points of this are inside that garment
static func _within(A: Array, id: String, slot: String, i: int, skin: Skin, deep: float) -> PackedByteArray:
	var key := "within_%s_%s%d" % [id, slot, i]
	if _has(key):
		return _got(key)
	var S := _solid(slot, i)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
	var out := PackedByteArray()
	out.resize(V.size())
	if S[0]:
		var L := _limbs(A, skin)
		for k in V.size():
			if not S[3].has_point(V[k]):
				continue
			var n := N[k]
			var a := V[k] - n * deep
			var b := V[k] + n * (.05 if L[k] > 2 else .30)
			for hop in 3:
				var h: Dictionary = S[0].intersect_segment(a, b)
				if h.is_empty() or hop > 0 and h.position.distance_to(V[k]) > .036:
					break
				var f: int = h.face_index * 3
				var way: float = (S[1][f + 2] - S[1][f]).cross(S[1][f + 1] - S[1][f]).dot(n)
				if way > 0:      # out through the cloth: we were in it, or under it if it is on the same limb
					out[k] = int(hop == 0 or S[2][h.face_index] == L[k])
					break
				a = h.position + n * .0008
	_keep(key, out)
	return out


## do these trousers hang over that shoe, or does its shaft go round them
static func _hangs(pants: int, shoes: int) -> bool:
	if pants < 0 or pants in SKIRTS or pants in INTO and shoes in BOOTS:
		return false
	var key := "hangs_%d_%d" % [pants, shoes]
	if not _has(key):
		var hem := _hem(pants)
		var r := []
		for z in [_solid("pants", pants)[1], _solid("shoes", shoes)[1]]:
			var most := 0.0
			var n := 0
			for p in z:
				if p.y > hem + .02 and p.y < hem + .09:
					most += Vector2(absf(p.x) - .078, p.z).length()
					n += 1
			r.append(most / n if n > 0 else -1.0)
		_keep(key, hem < .2 and r[1] > 0 and r[0] > r[1] - .004)
	return _got(key)


## how far down the trousers go
static func _hem(i: int) -> float:
	var F: PackedVector3Array = _solid("pants", i)[1]
	var y := 9.0
	for p in F:
		y = minf(y, p.y)
	return y


## what is under cloth is not there at all, so it cannot come through however you bend. A narrow rim stays at every edge
static func _hide(A: Array, d: String, n: String, e: int, o: Dictionary) -> bool:
	var w := _split(n)
	if not OVER.has(w[0]) or _has("show_all"):
		return true
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var gone := PackedByteArray()
	gone.resize(V.size())
	var any := false
	for s in OVER[w[0]]:
		if o.get(s, -9) < 0 or w[0] == "shoes" and o.shoes in BOOTS and o.pants in INTO or w[0] == "top" and s == "gloves" and not o.gloves in ON_TOP or w[0] == "gloves" and o.gloves in ON_TOP:
			continue
		var q := _within(A, "%s%d%s" % [d, e, "_%d" % o[{"top": "gloves", "gloves": "top", "pants": "top"}[w[0]]] if w[0] in ["top", "gloves", "pants"] else ""], s, o[s], _surfaces(d).skin, DEEP.get(w[0] + s, .012 if d == "body" else -.002))
		for k in q.size():
			if q[k]:
				gone[k] = 1
				any = true
		if w[0] == "shoes" and s == "pants" and _hangs(o.pants, o.shoes):      # a trouser leg hangs over it: all of the shaft goes, not only what is inside just now
			var hem := _hem(o.pants)
			for k in V.size():
				if V[k].y > hem + .018:
					gone[k] = 1
					any = true
	if not any:
		return true
	var rim := PackedByteArray()
	rim.resize(V.size())
	for t in range(0, I.size(), 3):
		if not (gone[I[t]] and gone[I[t + 1]] and gone[I[t + 2]]):
			rim[I[t]] = 1; rim[I[t + 1]] = 1; rim[I[t + 2]] = 1
	var J := PackedInt32Array()
	for t in range(0, I.size(), 3):
		if rim[I[t]] or rim[I[t + 1]] or rim[I[t + 2]]:
			J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
	A[Mesh.ARRAY_INDEX] = J
	return J.size() > 0


## and the same within one garment: a shirt under a jacket that are sold together. Only where the outer one lies close on it
static func _layer(A: Array, n: String, e: int, S: Dictionary) -> bool:
	var w := _split(n)
	if not w[0] in ["top", "pants", "shoes", "gloves", "armour"] or _has("show_all") or _has("no_layer"):
		return true
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var key := "layer_%d" % e
	if not _has(key):
		var F := PackedVector3Array()
		var B := PackedByteArray()
		for m in S.s:
			var z := _split(m)
			if z[0] != w[0] or z[1] != w[1]:
				continue
			for q in S.s[m]:
				if q[0] == e:
					continue
				var C := _arrays(S, q[0])
				var L := _limbs(C, S.skin)
				for k in C[Mesh.ARRAY_INDEX]:
					F.append(C[Mesh.ARRAY_VERTEX][k])
				for k in range(0, C[Mesh.ARRAY_INDEX].size(), 3):
					B.append(L[C[Mesh.ARRAY_INDEX][k]])
		var under := PackedByteArray()
		if F.size() > 0:
			under.resize(V.size())
			var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
			var L := _limbs(A, S.skin)
			var t := TriangleMesh.new()
			t.create_from_faces(F)
			for k in V.size():
				var at := V[k] + N[k] * .0004
				for hop in 3:
					var h: Dictionary = t.intersect_segment(at, V[k] + N[k] * .034)
					if h.is_empty():
						break
					var f: int = h.face_index * 3
					if (F[f + 2] - F[f]).cross(F[f + 1] - F[f]).dot(N[k]) > 0:
						under[k] = int(B[h.face_index] == L[k])
						break
					at = h.position + N[k] * .0008
		_keep(key, under)
	var gone: PackedByteArray = _got(key)
	if gone.is_empty() or gone.size() != V.size():
		return true
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var rim := PackedByteArray()
	rim.resize(V.size())
	for round_ in 2:      # (two rows of it stay at every edge)
		var on := rim.duplicate()
		for t in range(0, I.size(), 3):
			if (not (gone[I[t]] and gone[I[t + 1]] and gone[I[t + 2]])) if round_ == 0 else (on[I[t]] or on[I[t + 1]] or on[I[t + 2]]):
				rim[I[t]] = 1; rim[I[t + 1]] = 1; rim[I[t + 2]] = 1
	var J := PackedInt32Array()
	for t in range(0, I.size(), 3):
		if rim[I[t]] or rim[I[t + 1]] or rim[I[t + 2]]:
			J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
	A[Mesh.ARRAY_INDEX] = J
	return J.size() > 0


## trousers and skirts drawn in under the top that hangs over them
static func _gather(A: Array, o: Dictionary) -> void:
	const NA := 24
	const NH := 32
	var key := "hang_%d" % o.top
	if not _has(key):
		var r := PackedFloat32Array()
		r.resize(NA * NH)
		var S := _solid("top", o.top)
		for f in S[2].size():
			if S[2][f] in [1, 2]:
				continue
			var a: Vector3 = S[1][f * 3]
			var b: Vector3 = S[1][f * 3 + 1]
			var c: Vector3 = S[1][f * 3 + 2]
			for p in [a, b, c, (a + b) * .5, (b + c) * .5, (a + c) * .5, (a + b + c) / 3.0]:
				if p.y < .64:
					var k := int(fposmod(atan2(p.x, p.z) / TAU, 1.0) * (NA - .01)) + NA * int(p.y / .02)
					r[k] = maxf(r[k], Vector2(p.x, p.z).length())
		_keep(key, r)
	var R: PackedFloat32Array = _got(key)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	for i in V.size():
		var p := V[i]
		var h := p.y / .02
		if h >= NH or h < 0:
			continue
		var q := Vector2(p.x, p.z)
		var lim := R[int(fposmod(atan2(p.x, p.z) / TAU, 1.0) * (NA - .01)) + NA * int(h)]
		if lim > 0 and q.length() > lim - .008:
			var way := q.normalized()
			q = way * minf(q.length(), maxf(lim - .008, 1.0 / Vector2(way.x / .101, way.y / .083).length()))      # never in past the hips (see _slim)
			V[i] = Vector3(q.x, p.y, q.y)
	A[Mesh.ARRAY_VERTEX] = V


## hips and thighs are a little narrower inside clothes: whatever hangs over the trousers presses those in, and the skin came out through them
static func _slim(A: Array, n: String, o: Dictionary) -> void:
	var w: String = _split(n)[0]
	if not w in ["torso", "legs"]:
		return
	var lo: float = {3: .265, 8: .23, 11: .385}.get(int(o.pants), .37)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
	for i in V.size():
		var y := V[i].y
		var k := smoothstep(lo, lo + .035, y) if w == "legs" else 1.0 - smoothstep(.425, .455, y)
		if k > 0:
			V[i] -= N[i] * Vector3(1, .3, 1) * .017 * k
	A[Mesh.ARRAY_VERTEX] = V


## a belt goes round whatever is worn at the waist
static func _let_out(A: Array, o: Dictionary) -> void:
	var key := "waist_%d_%d_%d" % [o.top, o.pants, o.armour]
	if not _has(key):
		var r := PackedFloat32Array()
		r.resize(24)
		r.fill(.108)
		for s in ["top", "pants"]:
			for p in _solid(s, o[s])[1]:
				if absf(p.y - .480) < .020:
					var k := int(fposmod(atan2(p.x, p.z / .86) / TAU, 1.0) * 23.99)
					r[k] = maxf(r[k], Vector2(p.x, p.z / .86).length())
		if o.armour > 0:
			for p in _fitted(o):
				if p.y < .512:
					var k := int(fposmod(atan2(p.x, p.z / .86) / TAU, 1.0) * 23.99)
					r[k] = maxf(r[k], Vector2(p.x, p.z / .86).length())
		r.sort()
		_keep(key, r[15] - .1155)
	var by: float = _got(key)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	for i in V.size():
		var q := Vector2(V[i].x, V[i].z / .86)
		q += q.normalized() * by
		V[i] = Vector3(q.x, V[i].y, q.y * .86)
	A[Mesh.ARRAY_VERTEX] = V


## how wide everything worn is just above the belt, all the way round from the back over the left
static func girth(o: Dictionary) -> PackedFloat32Array:
	var key := "girth_%d_%d_%d_%d" % [o.top, o.pants, o.armour, o.belt]
	if not _has(key):
		var r := PackedFloat32Array()
		r.resize(32)
		r.fill(.100)
		var P := PackedVector3Array()
		for s in ["top", "pants", "belt"]:
			var S := _solid(s, o[s])
			for f in S[2].size():
				if not S[2][f] in [1, 2]:
					for k in 3:
						P.append(S[1][f * 3 + k])
		if o.armour > 0:
			P.append_array(_fitted(o))
		for p in P:
			if p.y > .455 and p.y < .535:
				var k := int(fposmod(atan2(p.x, -p.z) / TAU, 1.0) * 31.99)
				r[k] = maxf(r[k], Vector2(p.x, p.z).length())
		for turn in 2:      # a tail lies smoothly over a buckle
			var q := r.duplicate()
			for k in 32:
				q[k] = maxf(r[k], (r[(k + 31) % 32] + r[(k + 1) % 32]) * .5 - .001)
			r = q
		_keep(key, r)
	return _got(key)


static func _paint(kind: String, n: String, l: Dictionary) -> ShaderMaterial:
	var w := _split(n)
	var c := ""
	var ink: String = INK.get(n, INK_L.get(w[0] + w[2], "9a9a9a"))
	match w[2]:
		"x": pass
		"s":
			c = colour(l, "skin")
			ink = "f6c9a0"
			if race(l) == 8 and w[0] != "tail":
				kind = "goo"
		"h": c = colour(l, "browc" if w[0] in ["brows", "beard"] else "tailc" if w[0] == "tail" else "hairc")
		"r": c = colour(l, "eye2")
		_:
			var k: String = "hornc" if w[0] == "stone" else SLOT[w[0]][2][mini(1 if w[2] == "b" else 0, SLOT[w[0]][2].size() - 1)]
			if l.get(k, "") != "" or not INK.has(n):
				c = colour(l, k)
	var mat: ShaderMaterial = G.kind_mat(kind).duplicate()
	if c != "":
		var q := Color(c).srgb_to_linear()
		mat.set_shader_parameter("dye", Vector4(q.r, q.g, q.b, 1.0))
		mat.set_shader_parameter("dye_ref", Color(ink).srgb_to_linear().get_luminance())
	return mat


## a band round the head: from where to where it goes, and how far out it is, all the way round.
## Every way: [how much there is of it, its lower edge, its upper edge, how far out]
const BANDS := {"hat7": "hats", "hat23": "hats", "hat18": "hats", "hat3": "hats", "hat6": "hats", "mask4": "face", "mask11": "face"}
## these cover all of the top: what is in there nobody sees, so it is not there
const CAPS := [0, 1, 2, 4, 9, 10, 11, 13, 14, 15, 16, 17, 20, 21, 24]
## and this hair has something that hangs, well clear of the head and of anything round it
## what stands up by itself, and springs straight back out over a band
const STIFF := [2, 3, 5, 6, 7, 8, 11, 19, 20, 22, 23]
const HANGS := [1, 4, 10, 13, 15, 16, 24, 27]


static func _band(n: String, side := 0) -> Array:
	if side == 1:
		var M := []
		for c in _band(n):
			var F: PackedFloat32Array = c.duplicate()
			F.reverse()
			M.append(F)
		return M
	var key := "band_" + n
	if _has(key):
		return _got(key)
	var is_ := PackedFloat32Array(); is_.resize(TA)
	var lo := PackedFloat32Array(); lo.resize(TA); lo.fill(9.0)
	var hi := PackedFloat32Array(); hi.resize(TA); hi.fill(-9.0)
	var out := PackedFloat32Array(); out.resize(TA)
	var brim := PackedFloat32Array(); brim.resize(TA); brim.fill(9.0)
	var S: Dictionary = _surfaces(BANDS.get(n, "hats"))
	var w0 := _split(n)
	for m in S.s:
		var w := _split(m)
		if w[0] != w0[0] or w[1] != w0[1]:
			continue
		for e in S.s[m]:
			var A: Array = _arrays(S, e[0])
			var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
			for t in range(0, I.size(), 3):
				var a := V[I[t]]
				var b := V[I[t + 1]]
				var c := V[I[t + 2]]
				var k := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / .012), 1, 12)
				for x in k + 1:
					for y in k + 1 - x:
						var d := a + (b - a) * (float(x) / k) + (c - a) * (float(y) / k) - TC
						var l := d.length()
						d /= maxf(l, .001)
						var off := l - _skin(d)
						if off > .034 and l < .55:      # a brim, and how low it hangs
							var z := int(fposmod(atan2(d.x, d.z) / TAU, 1.0) * (TA - .001))
							brim[z] = minf(brim[z], asin(clampf(d.y, -1, 1)))
						if off < .004 or off > .034:      # (inside the head, or the ends of a knot)
							continue
						var q := int(fposmod(atan2(d.x, d.z) / TAU, 1.0) * (TA - .001))
						var el := asin(clampf(d.y, -1, 1))
						is_[q] = 1.0
						lo[q] = minf(lo[q], el)
						hi[q] = maxf(hi[q], el)
						out[q] = maxf(out[q], l)
	var far := is_.duplicate()
	for turn in TA:      # where there is none, it is as at its nearest end, and less and less of it
		var L := [far.duplicate(), lo.duplicate(), hi.duplicate(), out.duplicate()]
		for q in TA:
			if is_[q] < 1.0:
				for u in [posmod(q - 1, TA), (q + 1) % TA]:
					if L[0][u] - .14 > far[q]:
						far[q] = L[0][u] - .14
						lo[q] = L[1][u]
						hi[q] = L[2][u]
						out[q] = L[3][u]
	for turn in 3:
		for c in [far, lo, hi, out]:
			var o: PackedFloat32Array = c.duplicate()
			for q in TA:
				c[q] = o[q] * .5 + (o[posmod(q - 1, TA)] + o[(q + 1) % TA]) * .25
	for q in TA:
		brim[q] = clampf(lo[q] - brim[q] + .05, 0.0, .5)
	for turn in 2:
		var o := brim.duplicate()
		for q in TA:
			brim[q] = maxf(o[q], maxf(o[posmod(q - 1, TA)], o[(q + 1) % TA]))
	_keep(key, [far, lo, hi, out, brim])
	return [far, lo, hi, out, brim]


## how far out this hair is, every way. 0 where there is none
static func _shag(hair: int) -> PackedFloat32Array:
	var key := "shag_%d" % hair
	if _has(key):
		return _got(key)
	var R := PackedFloat32Array()
	R.resize(TA * TE)
	var S: Dictionary = _surfaces("hair")
	for n in S.s:
		if _split(n)[1] != hair:
			continue
		for e in S.s[n]:
			var A: Array = _arrays(S, e[0])
			var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
			for t in range(0, I.size(), 3):
				var a := V[I[t]]
				var b := V[I[t + 1]]
				var c := V[I[t + 2]]
				var m := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / .012), 1, 12)
				for i in m + 1:
					for j in m + 1 - i:
						var p := a + (b - a) * (float(i) / m) + (c - a) * (float(j) / m)
						var l := p.distance_to(TC)
						if l > _skin((p - TC) / maxf(l, .001)) + .002:
							var k := _bin(p)
							R[k] = maxf(R[k], l)
	for turn in 2:      # (a gap no wider than a finger is no gap)
		var O := R.duplicate()
		for y in range(1, TE - 1):
			for x in TA:
				if O[y * TA + x] > 0.0:
					continue
				var n := 0
				var sum := 0.0
				for q in [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, 1], [1, -1], [-1, -1]]:
					var h := O[(y + q[1]) * TA + posmod(x + q[0], TA)]
					n += int(h > 0.0)
					sum += h
				if n >= 5:
					R[y * TA + x] = sum / n
	_keep(key, R)
	return R


static func _all_round(R: PackedFloat32Array, x: int, y: int) -> bool:
	for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
		if R[clampi(y + q[1], 0, TE - 1) * TA + posmod(x + q[0], TA)] <= 0.0:
			return false
	return true


## a band that goes on first, and the hair over it: only what no hair covers is still to be seen
static func _beneath(A: Array, hair: int) -> bool:
	var R := _shag(hair)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var gone := PackedByteArray()
	gone.resize(V.size())
	for i in V.size():
		var d := V[i] - TC
		var l := d.length()
		d /= maxf(l, .001)
		var low := _skin(d)
		var x := fposmod(atan2(d.x, d.z) / TAU, 1.0) * TA - .5
		var y := clampf((asin(clampf(d.y, -1, 1)) / PI + .5) * TE - .5, 0, TE - 1.01)
		var to := 0.0
		var over := 0.0
		var deep := 0.0
		for q in [[0, 0], [1, 0], [0, 1], [1, 1]]:
			var w := absf(1.0 - q[0] - x + floorf(x)) * absf(1.0 - q[1] - y + floorf(y))
			var h := R[posmod(floori(x) + q[0], TA) + TA * (int(y) + q[1])]
			to += w * (l if h <= 0.0 else minf(l, maxf(h - .006, low - .004)))
			over += w * float(h > 0.0)
			deep += w * float(h > 0.0 and _all_round(R, posmod(floori(x) + q[0], TA), int(y) + q[1]))
		if l - low > .034:      # the ends of the knot
			gone[i] = int(over > .5)
		else:
			gone[i] = int(deep > .5 or over > .97 and to < l - .001 or over > .5 and to < low)
			V[i] = TC + d * minf(to, lerpf(to, low - .005, smoothstep(.5, 1.0, deep)))
	var J := PackedInt32Array()
	for t in range(0, I.size(), 3):
		if gone[I[t]] + gone[I[t + 1]] + gone[I[t + 2]] < 3:
			J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_INDEX] = J
	return J.size() > 0


## Hair and a band: what is above it comes out over it, what is below comes out under it, and only a little lies beneath
static func _flow(A: Array, o: Dictionary) -> void:
	for n in [["hat%d" % o.hat, o.hatside], ["mask%d" % o.mask, 0]]:
		var cap: bool = n[0].begins_with("hat") and o.hat in CAPS
		if not BANDS.has(n[0]) and not cap or o.hatunder == 1 and n[0].begins_with("hat"):
			continue
		var B := _band(n[0], n[1] if n[0] in ["hat23", "hat10"] else 0)
		var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		var line := PackedFloat32Array()      # the hairline: a band sits on it
		line.resize(TA)
		line.fill(1.35)
		for p in V:
			var d := p - TC
			var l := d.length()
			if l > .10 and l < .30 and l > _skin(d / l) + .001:
				d /= l
				var q := int(fposmod(atan2(d.x, d.z) / TAU, 1.0) * (TA - .001))
				var el := asin(clampf(d.y, -1, 1))
				for u in [posmod(q - 1, TA), q, (q + 1) % TA]:
					line[u] = minf(line[u], el)
		for turn in 2:
			var c := line.duplicate()
			for q in TA:
				line[q] = minf(c[q], c[q] * .5 + (c[posmod(q - 1, TA)] + c[(q + 1) % TA]) * .25) - .012
		if n[0] in ["hat18", "hat3", "hat6"]:
			line.fill(-1.0)      # these sit in the hair, not on the edge of it
		_part(A, B, line, cap and o.hat != 10, .03 if n[0] == "hat18" else .05, o.hair in HANGS, 1.5 if o.hair in STIFF else .45, o.hat == 10)


## how a band lies this way: [how much of it, lower edge, upper edge, how far out, where the hair parts]
static func _at(p: Vector3, B: Array, line: PackedFloat32Array) -> Array:
	var az := fposmod(atan2(p.x - TC.x, p.z - TC.z) / TAU, 1.0) * TA - .5
	var q0 := posmod(floori(az), TA)
	var q1 := (q0 + 1) % TA
	var f := az - floorf(az)
	var lo: float = lerpf(B[1][q0], B[1][q1], f)
	var hi: float = lerpf(B[2][q0], B[2][q1], f)
	return [clampf(lerpf(B[0][q0], B[0][q1], f), 0, 1), lo, hi, lerpf(B[3][q0], B[3][q1], f), clampf(lerpf(line[q0], line[q1], f), lo - .10, hi + .60), lerpf(B[4][q0], B[4][q1], f)]


## where a point of hair goes that is over the parting, or under it
static func _side(p: Vector3, K: Array, up: bool, E: float, tail: bool, out: float, cap: bool) -> Vector3:
	var d := p - TC
	var r := d.length()
	if r < .05 or K[0] <= 0.0:
		return p
	var w: float = K[0] * (1.0 - smoothstep(K[3] + .03, K[3] + .07, r)) if tail and not cap else K[0]
	var el := asin(clampf(d.y / r, -1, 1))
	var to := el
	if up:
		var top := minf(maxf(K[2] + .75, K[4] + .55), 1.45)
		if el < top:
			to = lerpf(K[2] + E, top, clampf((el - K[4]) / (top - K[4]), 0, 1))
	elif el > K[1] - .75:
		if cap:
			E += K[5] * smoothstep(K[3] - .03, K[3] + .01, r)
		to = lerpf(K[1] - .75, K[1] - E, clampf((el - K[1] + .75) / (K[4] - K[1] + .75), 0, 1))
	to = lerpf(el, to, w)
	# gathered by it: it only stands out again a little way off
	var lim: float = K[3] + (.006 if out > 1.0 else -.008) + (to - K[2]) * r * out if up else K[3] - .004 + (K[1] - to) * r * (.35 if cap and tail else 1.1)
	if r > lim:
		r = lerpf(r, lim + (r - lim) * (0.0 if cap or out < 1.0 else .2), w * (1.0 - smoothstep(.8 if cap and tail else .35, 1.3 if cap and tail else .7, to - K[2] if up else K[1] - to)))
	return TC + (Vector3(d.x, 0, d.z).normalized() * cos(to) + Vector3(0, sin(to), 0)) * r


## cut along the parting, one half laid over the band and the other under it, and both closed towards the head
static func _part(A: Array, B: Array, line: PackedFloat32Array, cap: bool, E: float, tail: bool, up_: float, flat_: bool) -> void:
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var n0 := V.size()
	var K := []
	var side := PackedFloat32Array()
	for p in V:
		var k := _at(p, B, line)
		K.append(k)
		side.append(asin(clampf((p.y - TC.y) / maxf(p.distance_to(TC), .001), -1, 1)) - k[4])
	var W := PackedVector3Array()
	for i in n0:
		W.append(_side(V[i], K[i], side[i] >= 0, E, tail, up_, cap))
	var from := PackedInt32Array()      # what a new point is a copy of
	var J := PackedInt32Array()
	var mid := {}
	var ends := []
	for t in range(0, I.size(), 3):
		var q := [I[t], I[t + 1], I[t + 2]]
		var ups := int(side[q[0]] >= 0) + int(side[q[1]] >= 0) + int(side[q[2]] >= 0)
		if cap and ups == 3:
			continue
		if ups in [0, 3]:
			J.append_array(PackedInt32Array(q))
			continue
		while (side[q[0]] >= 0) != (ups == 1) or (side[q[1]] >= 0) == (ups == 1):      # the one that is alone comes first
			q = [q[1], q[2], q[0]]
		var h := []
		for b in [q[1], q[2]]:
			var id := Vector2i(mini(q[0], b), maxi(q[0], b))
			if not mid.has(id):
				var u: float = side[id.x] / (side[id.x] - side[id.y])
				var m: Vector3
				var k: Array
				var u0 := 0.0
				var u1 := 1.0
				for turn in 6:      # just where it crosses
					m = V[id.x].lerp(V[id.y], u)
					k = _at(m, B, line)
					var e := asin(clampf((m.y - TC.y) / maxf(m.distance_to(TC), .001), -1, 1)) - float(k[4])
					if absf(e) < .001:
						break
					if (e >= 0) == (side[id.x] >= 0):
						u0 = u
					else:
						u1 = u
					u = (u0 + u1) * .5
				var d := m - TC
				var flat := Vector3(d.x, 0, d.z).normalized()
				mid[id] = n0 + from.size()
				for up in [true, false]:
					W.append(_side(m, k, up, E, tail, up_, cap))
					from.append(id.x if u < .5 else id.y)
				# and where the lid of it ends, against the head
				for up in [true, false]:
					var el := lerpf(k[4], k[2] + E * .3 if up else k[1] - E * .3, k[0])
					var dir := flat * cos(el) + Vector3(0, sin(el), 0)
					ends.append(TC + dir * minf(d.length(), _skin(dir)))
			h.append(mid[id])
		var o := 0 if ups == 1 else 1      # which copy the lonely one takes
		if not cap or ups == 2:
			J.append_array(PackedInt32Array([q[0], h[0] + o, h[1] + o]))
		if not cap or ups == 1:
			J.append_array(PackedInt32Array([h[0] + 1 - o, q[1], q[2], h[0] + 1 - o, q[2], h[1] + 1 - o]))
		h.append(ups == 1)
		h.append(q[0])
		ends.append(h)
	# the skirts, with points of their own
	var at := {}
	var c := 0
	for e in ends:
		if e is Vector3:
			at[n0 + c] = e
			c += 1
	for e in ends:
		if e is Vector3:
			continue
		for up in ([false] if cap else [true, false]):
			var a: int = e[0] + int(not up)
			var b: int = e[1] + int(not up)
			var i := W.size()
			W.append_array(PackedVector3Array([W[a], W[b], at[a], at[b]]))
			from.append_array(PackedInt32Array([e[3], e[3], e[3], e[3]]))
			J.append_array(PackedInt32Array([i, i + 2, i + 1, i + 1, i + 2, i + 3] if up == e[2] else [i, i + 1, i + 2, i + 1, i + 3, i + 2]))
	if flat_:      # it lies flat in there
		for i in n0:
			if side[i] >= 0:
				var d := (W[i] - TC).normalized()
				W[i] = TC + d * minf(W[i].distance_to(TC), _skin(d) + .008)
	_settle(A, W, J, from)


const TA := 64
const TE := 32
const TC := Vector3(0, .965, -.03)


static func _bin(p: Vector3) -> int:
	var q := (p - TC).normalized()
	return int(fposmod(atan2(q.x, q.z) / TAU, 1.0) * (TA - .001)) + TA * int((asin(clampf(q.y, -1, 1)) / PI + .5) * (TE - .001))


## how far out the inside of a hat is, looking every way from the middle of the head
static func _inside(hat: int, side := 0) -> PackedFloat32Array:
	if side == 1:
		var M := _inside(hat).duplicate()
		var F := M.duplicate()
		for i in M.size():
			M[i] = F[i - i % TA + TA - 1 - i % TA]
		return M
	var key := "inside_%d" % hat
	if _has(key):
		return _got(key)
	var R := PackedFloat32Array()
	R.resize(TA * TE)
	R.fill(9.0)
	var S: Dictionary = _surfaces("hats")
	for n in S.s:
		var w := _split(n)
		if w[0] != "hat" or w[1] != hat:
			continue
		for e in S.s[n]:
			var A: Array = _arrays(S, e[0])
			var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
			for t in range(0, I.size(), 3):
				var a := V[I[t]]
				var b := V[I[t + 1]]
				var c := V[I[t + 2]]
				if hat == 20 and maxf(a.y, maxf(b.y, c.y)) < .985:   # (the cord goes over the hair)
					continue
				var m := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), a.distance_to(c))) / .012), 1, 12)
				for i in m + 1:
					for j in m + 1 - i:
						var p := a + (b - a) * (float(i) / m) + (c - a) * (float(j) / m)
						var k := _bin(p)
						R[k] = minf(R[k], p.distance_to(TC))
	var O := R.duplicate()   # (a little slack next to the edge, so a lock bends in under it)
	for y in TE:
		for x in TA:
			for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var yy: int = y + q[1]
				if yy >= 0 and yy < TE:
					O[y * TA + x] = minf(O[y * TA + x], R[yy * TA + posmod(x + q[0], TA)])
	for i in O.size():
		O[i] = O[i] - .007
	if hat != 19:      # (straight up, every slice is a sliver: they share)
		for y in range(TE - 4, TE):
			var m := 9.0
			for x in TA:
				m = minf(m, O[y * TA + x])
			for x in TA:
				O[y * TA + x] = m
	_keep(key, O)
	return O


## how far it is to the skin, that way
static func _skin(d: Vector3) -> float:
	var r := Vector3(.172, .168, .158)
	var o := (TC - Vector3(0, .93, 0)) / r
	var v := d / r
	var a := v.dot(v)
	var b := o.dot(v)
	return (-b + sqrt(maxf(0, b * b - a * (o.dot(o) - 1.0)))) / a


## between the skin and the hat: squeezed, never pushed into the head, and what was on top stays on top
static func _under(p: Vector3, R: PackedFloat32Array) -> Vector3:
	var h := R[_bin(p)]
	var d := p - TC
	var l := d.length()
	if h > 5.0 or l < .01:
		return p
	d /= l
	var low := _skin(d) + .003
	var room := maxf(.010, h - low)
	return TC + d * (low + room * (1.0 - exp(-(l - low) / room))) if l > low else p


## whatever hair is still further out than the hat goes in under it, cut finer where a lock runs through the cloth
static func _tuck(A: Array, o: Dictionary) -> void:
	if o.hat == 5 or o.hat in [10, 13, 15, 16, 17] or BANDS.has("hat%d" % o.hat):
		return
	var R := _inside(o.hat, o.hatside)
	_bend(A, func(p): return _under(p, R), 2 if o.hat != 19 else 4, not o.hat in [19] + CAPS)


## every point goes where that says, and a triangle that would have to be bent is cut finer
static func _bend(A: Array, to: Callable, turns: int, light := true) -> void:
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var W := V.duplicate()      # where it all ends up
	for i in V.size():
		W[i] = to.call(V[i])
	var from := PackedInt32Array()
	for turn in turns:
		var J := PackedInt32Array()
		var mid := {}
		for t in range(0, I.size(), 3):
			var q := [I[t], I[t + 1], I[t + 2]]
			var h := [0, 0, 0]
			var cut := false
			for k in 3:
				var a: int = q[k]
				var b: int = q[(k + 1) % 3]
				if W[a].distance_squared_to(W[b]) > .00012 and (to.call((V[a] + V[b]) * .5) as Vector3).distance_squared_to((W[a] + W[b]) * .5) > .000006:
					cut = true
			if not cut:
				J.append_array(PackedInt32Array(q))
				continue
			for k in 3:
				var a: int = q[k]
				var b: int = q[(k + 1) % 3]
				var id := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(id):
					mid[id] = V.size()
					V.append((V[a] + V[b]) * .5)
					W.append(to.call(V[-1]))
					from.append(a)
				h[k] = mid[id]
			J.append_array(PackedInt32Array([q[0], h[0], h[2], h[0], q[1], h[1], h[2], h[1], q[2], h[0], h[1], h[2]]))
		I = J
	_settle(A, W, I, from, light)


## hands the new points back, with everything else that belongs to them, and light falling on it the way it lies now
static func _settle(A: Array, W: PackedVector3Array, I: PackedInt32Array, from: PackedInt32Array, light := true) -> void:
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var n0 := W.size() - from.size()
	for ch in A.size():
		if ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_INDEX] or A[ch] == null or A[ch].is_empty():
			continue
		var w: int = A[ch].size() / n0
		var B = A[ch]
		for a in from:
			for k in w:
				B.append(B[a * w + k])
		A[ch] = B
	var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
	var M := PackedVector3Array()
	M.resize(W.size())
	for t in range(0, I.size(), 3):
		var c := (W[I[t + 2]] - W[I[t]]).cross(W[I[t + 1]] - W[I[t]])
		for k in 3:
			M[I[t + k]] += c
	for i in W.size():
		if light and (i >= n0 or W[i].distance_squared_to(V[i]) > .000001) and M[i].length_squared() > 1e-14:
			N[i] = M[i].normalized()
	A[Mesh.ARRAY_NORMAL] = N
	A[Mesh.ARRAY_VERTEX] = W
	A[Mesh.ARRAY_INDEX] = I


# ------------------------------------------------------------------ the village: one small model with everything in it
const VPART := {"skin": ["skin", SKIN, "f6c9a0"], "iris": ["eye", EYE, "2fa39a"], "brow": ["hairc", HAIR, "a8431f"], "hair": ["hairc", HAIR, "e06a2c"], "beard": ["hairc", HAIR, "e8e2da"],
	"robe": ["robe", CLOTH, "2f8f8a"], "cape": ["cape", CLOTH, "6a3a86"], "scarf": ["scarf", CLOTH, "f0b23a"], "hat0": ["hatc", CLOTH, "7a429c"], "hat1": ["hatc", CLOTH, "7a429c"], "hat2": ["hatc", CLOTH, "d8432f"], "hat3": ["hatc", CLOTH, "ff8ab8"], "hat4": ["hatc", CLOTH, "c8a868"]}
const VDEF := {"skin": 0, "hair": 0, "hairc": 0, "eye": 0, "robe": 0, "cape": 5, "scarf": 9, "hat": 0, "hatc": 5, "beard": 0, "specs": 0}


static func passer_by(r: RandomNumberGenerator) -> Dictionary:
	return {"skin": r.randi() % 6, "hair": r.randi() % 5, "hairc": r.randi() % 10, "eye": r.randi() % 7, "robe": r.randi() % 12, "cape": r.randi() % 12, "scarf": r.randi() % 12, "hat": r.randi() % 6, "hatc": r.randi() % 12, "beard": [0, 0, 1, 2][r.randi() % 4], "specs": int(r.randf() < .3)}


static func _wears(n: String, l: Dictionary) -> bool:
	for k in ["hat", "hair", "beard"]:
		if n.begins_with(k): return n.substr(k.length(), 1) == str(l[k])
	return l.specs == 1 if n.begins_with("specs") else true


static func _villager(root: Node3D, look: Dictionary) -> void:
	var l := VDEF.duplicate()
	for k in look:
		if l.has(k) and not look[k] is String:
			l[k] = int(look[k])
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var src: ArrayMesh = mi.get_meta("src") if mi.has_meta("src") else mi.mesh
		mi.set_meta("src", src)
		var key := "look_%s_%d_%d_%d_%d" % [src.get_rid().get_id(), l.hat, l.hair, l.beard, l.specs]
		if not G.mats.has(key):
			var m := ArrayMesh.new()
			var names := []
			for i in src.get_surface_count():
				var om: Material = src.surface_get_material(i)
				var w := (om.resource_name if om else "toon").split(".")
				var part: String = w[1] if w.size() > 1 and not w[1].is_valid_int() else ""
				if not _wears(part, l):
					continue
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i), [], {}, src.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				names.append([w[0], part])
			m.custom_aabb = src.get_aabb().grow(.6)
			G.mats[key] = [m, names]
		mi.mesh = G.mats[key][0]
		for i in G.mats[key][1].size():
			var q: Array = G.mats[key][1][i]
			var mat: ShaderMaterial = G.kind_mat(q[0]).duplicate()
			var p: String = q[1]
			for k in VPART:
				if p == k or p.begins_with(k) and k in ["hair", "beard"]:
					var c := Color(VPART[k][1][l[VPART[k][0]] % VPART[k][1].size()]).srgb_to_linear()
					mat.set_shader_parameter("dye", Vector4(c.r, c.g, c.b, 1.0))
					mat.set_shader_parameter("dye_ref", Color(VPART[k][2]).srgb_to_linear().get_luminance())
			mi.set_surface_override_material(i, mat)


## gold, seven points, a red stone under each: hung on the head, not part of the model
static func _crown(root: Node3D) -> void:
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	if not G.mats.has("crown_mesh"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var N := 56
		var face := func(l: Array, c: Color, n: Vector3) -> void:
			st.set_color(c.srgb_to_linear())
			st.set_normal(n)
			var turned: bool = (l[2] - l[0]).cross(l[1] - l[0]).dot(n) < 0   # (the front of a face goes clockwise)
			for k in ([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]):
				st.add_vertex(l[k])
		var gold := Color("f0b83a")
		for i in N:
			var a := i * TAU / N
			var b := (i + 1) * TAU / N
			var up := func(t: float) -> float: return .085 + .105 * pow(absf(cos(t * 3.5)), 1.6)
			var A := Vector3(cos(a), 0, sin(a))
			var B := Vector3(cos(b), 0, sin(b))
			var n := (A + B).normalized()
			var ya: float = up.call(a)
			var yb: float = up.call(b)
			face.call([A * .200, A * .222 + Vector3(0, ya, 0), B * .222 + Vector3(0, yb, 0), B * .200], gold, n)
			face.call([A * .186, B * .186, B * .208 + Vector3(0, yb, 0), A * .208 + Vector3(0, ya, 0)], gold.darkened(.25), -n)
			face.call([A * .222 + Vector3(0, ya, 0), A * .208 + Vector3(0, ya, 0), B * .208 + Vector3(0, yb, 0), B * .222 + Vector3(0, yb, 0)], gold.lightened(.35), Vector3.UP)
			face.call([A * .214, A * .218 + Vector3(0, .032, 0), B * .218 + Vector3(0, .032, 0), B * .214], gold.lightened(.2), n)
		for i in 7:
			var a := i * TAU / 7.0
			var A := Vector3(cos(a), 0, sin(a))
			var S := Vector3(-A.z, 0, A.x)
			var c := A * .226 + Vector3(0, .078, 0)
			for k in 4:
				var p := c + (S * cos(k * PI / 2) + Vector3(0, 1.25 * sin(k * PI / 2), 0)) * .022
				var q := c + (S * cos((k + 1) * PI / 2) + Vector3(0, 1.25 * sin((k + 1) * PI / 2), 0)) * .022
				st.set_color(Color("e0304a").lightened(.12 * k).srgb_to_linear())
				st.set_normal(A)
				for v in [c + A * .014, q, p]:
					st.add_vertex(v)
		G.mats["crown_mesh"] = st.commit()
	var at := BoneAttachment3D.new()
	at.name = "Crown"
	sk.add_child(at)
	at.bone_name = "head"
	var m := MeshInstance3D.new()
	m.mesh = G.mats["crown_mesh"]
	m.material_override = G.shader_mat("toon", {"rim": .3})
	m.position = CROWN
	m.rotation.x = -.08
	at.add_child(m)
