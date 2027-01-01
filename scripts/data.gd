extends Node
## Everything a spell can be made of, and the rules that turn a cauldron of junk into magic.

const RAR := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
const RCOL := [Color("d8d2c4"), Color("7ce07a"), Color("5ab8ff"), Color("c07aff"), Color("ffb13a"), Color("ff5a9a")]

## hot / mid / edge drive every effect of that element. part = particle shape, g = particle gravity.
var EL := {
	"fire": {"n": "Fire", "adj": ["Blazing", "Ember", "Cinder", "Scorching"], "hot": Color("fff3a0"), "mid": Color("ff8a1e"), "edge": Color("d8261a"), "part": 0, "g": 5.0, "snd": "fire", "st": "burn", "d": "burns, spreads through grass and trees"},
	"water": {"n": "Water", "adj": ["Tidal", "Rippling", "Drenching", "Deep"], "hot": Color("e8fdff"), "mid": Color("3ab4ff"), "edge": Color("1c4fd0"), "part": 6, "g": -14.0, "snd": "water", "st": "wet", "d": "soaks foes and shoves them; wet things conduct and freeze"},
	"ice": {"n": "Ice", "adj": ["Frozen", "Glacial", "Hoarfrost", "Bitter"], "hot": Color("ffffff"), "mid": Color("9ae8ff"), "edge": Color("3a8af0"), "part": 4, "g": -2.0, "snd": "ice", "st": "chill", "d": "chills, then freezes solid; turns lakes to ice"},
	"storm": {"n": "Lightning", "adj": ["Thunder", "Crackling", "Voltaic", "Storm"], "hot": Color("ffffff"), "mid": Color("ffe84a"), "edge": Color("7a5aff"), "part": 1, "g": 0.0, "snd": "storm", "st": "shock", "d": "arcs between nearby foes"},
	"earth": {"n": "Earth", "adj": ["Rumbling", "Stone", "Mountain", "Quaking"], "hot": Color("ffe0a8"), "mid": Color("c08a58"), "edge": Color("6e4638"), "part": 9, "g": -20.0, "snd": "earth", "st": "stagger", "d": "staggers foes and moves the ground itself"},
	"wind": {"n": "Wind", "adj": ["Howling", "Zephyr", "Gale", "Feather"], "hot": Color("ffffff"), "mid": Color("b8f5dc"), "edge": Color("5ac8b0"), "part": 2, "g": 1.0, "snd": "wind", "st": "gust", "d": "launches everything not nailed down"},
	"nature": {"n": "Nature", "adj": ["Verdant", "Thorny", "Blooming", "Mossy"], "hot": Color("f0ffa0"), "mid": Color("6ad83a"), "edge": Color("1f8a4a"), "part": 2, "g": -3.0, "snd": "nature", "st": "root", "d": "roots foes, regrows ruined land"},
	"light": {"n": "Light", "adj": ["Radiant", "Dawn", "Gilded", "Holy"], "hot": Color("ffffff"), "mid": Color("ffe68a"), "edge": Color("ffa83a"), "part": 1, "g": 1.0, "snd": "light", "st": "dazzle", "d": "blinds foes, heals you, cleanses blight"},
	"shadow": {"n": "Shadow", "adj": ["Umbral", "Grim", "Dusk", "Haunted"], "hot": Color("e08aff"), "mid": Color("7a2ad0"), "edge": Color("1e0c3a"), "part": 0, "g": 2.0, "snd": "shadow", "st": "curse", "d": "curses foes to take more damage"},
	"arcane": {"n": "Arcane", "adj": ["Mystic", "Prismatic", "Runic", "Astral"], "hot": Color("ffd8ff"), "mid": Color("ff5ad8"), "edge": Color("6a2aff"), "part": 1, "g": 0.0, "snd": "arcane", "st": "mark", "d": "marks foes; the next hit detonates the mark"},
	"poison": {"n": "Poison", "adj": ["Venomous", "Toxic", "Festering", "Bogwater"], "hot": Color("f0ff9a"), "mid": Color("9ae02a"), "edge": Color("4a7a1e"), "part": 3, "g": 2.5, "snd": "poison", "st": "venom", "d": "stacks venom; explodes when it touches fire"},
	"metal": {"n": "Metal", "adj": ["Steel", "Quicksilver", "Forged", "Razor"], "hot": Color("ffffff"), "mid": Color("b8c8e0"), "edge": Color("5a6a94"), "part": 9, "g": -16.0, "snd": "metal", "st": "sunder", "d": "hits hard and cracks armour"},
	"blood": {"n": "Blood", "adj": ["Crimson", "Sanguine", "Hungering", "Vital"], "hot": Color("ffb0a8"), "mid": Color("f02a44"), "edge": Color("7a0a26"), "part": 6, "g": -12.0, "snd": "blood", "st": "bleed", "d": "costs health, bleeds foes, feeds you back"},
	"void": {"n": "Gravity", "adj": ["Hollow", "Event", "Abyssal", "Weightless"], "hot": Color("d0b8ff"), "mid": Color("6a4aff"), "edge": Color("0e0628"), "part": 5, "g": 0.0, "snd": "void", "st": "heavy", "d": "drags everything toward it"},
	"time": {"n": "Time", "adj": ["Borrowed", "Clockwork", "Lost", "Eternal"], "hot": Color("f0fff8"), "mid": Color("5af0d8"), "edge": Color("c8963a"), "part": 1, "g": 0.0, "snd": "time", "st": "slow", "d": "slows foes and undoes damage to the land"},
}

var FUSE := {
	"fire+water": "Steam", "fire+ice": "Frostfire", "fire+storm": "Plasma", "earth+fire": "Magma", "fire+wind": "Wildfire", "fire+nature": "Ashbloom", "fire+light": "Solar", "fire+shadow": "Hellfire", "arcane+fire": "Dragonfire", "fire+poison": "Firedamp", "fire+metal": "Smelter", "blood+fire": "Fever", "fire+void": "Dying Star", "fire+time": "Everburn",
	"ice+water": "Slush", "storm+water": "Tempest", "earth+water": "Mudslide", "water+wind": "Mist", "nature+water": "Monsoon", "light+water": "Rainbow", "shadow+water": "Drowned", "arcane+water": "Dreamtide", "poison+water": "Acid", "metal+water": "Mercury", "blood+water": "Red Tide", "void+water": "Abyss", "time+water": "Erosion",
	"ice+storm": "Hailstorm", "earth+ice": "Permafrost", "ice+wind": "Blizzard", "ice+nature": "Winterbloom", "ice+light": "Aurora", "ice+shadow": "Black Ice", "arcane+ice": "Diamond", "ice+poison": "Coldrot", "ice+metal": "Chrome", "blood+ice": "Coldblood", "ice+void": "Absolute Zero", "ice+time": "Stillness",
	"earth+storm": "Magnet", "storm+wind": "Hurricane", "nature+storm": "Livewire", "light+storm": "Thunderbird", "shadow+storm": "Nightstorm", "arcane+storm": "Pulse", "metal+storm": "Railgun", "blood+storm": "Heartspark", "storm+void": "Ion", "storm+time": "Flashback",
	"earth+wind": "Sandstorm", "earth+nature": "Jungle", "earth+light": "Crystal", "earth+shadow": "Graveyard", "arcane+earth": "Geode", "earth+poison": "Tarpit", "earth+metal": "Ore", "blood+earth": "Flesh Golem", "earth+void": "Tectonic", "earth+time": "Fossil",
	"nature+wind": "Pollen", "light+wind": "Halo", "shadow+wind": "Banshee", "arcane+wind": "Whisper", "poison+wind": "Miasma", "metal+wind": "Shrapnel", "void+wind": "Vacuum", "time+wind": "Jetlag", "light+nature": "Springtime", "nature+shadow": "Fungal", "arcane+nature": "Fae", "nature+poison": "Nightgarden", "metal+nature": "Barbed Wire", "blood+nature": "Carnivore", "nature+void": "Gravityfruit", "nature+time": "Evergreen",
	"light+shadow": "Twilight", "arcane+light": "Prism", "light+poison": "Radium", "light+metal": "Paladin", "blood+light": "Martyr", "light+void": "Eclipse", "light+time": "Everlight", "arcane+shadow": "Nightmare", "poison+shadow": "Plague", "metal+shadow": "Guillotine", "blood+shadow": "Vampiric", "shadow+void": "Oblivion", "shadow+time": "Midnight",
	"arcane+poison": "Potionmaster", "arcane+metal": "Spellblade", "arcane+blood": "Hex", "arcane+void": "Paradox", "arcane+time": "Deja Vu", "metal+poison": "Rust", "blood+poison": "Toxic Love", "poison+void": "Sinkhole", "poison+time": "Decay", "blood+metal": "Iron Maiden", "metal+void": "Neutronium", "metal+time": "Clockwork", "blood+void": "Heartache", "blood+time": "Ancestral", "time+void": "Entropy", "blood+wind": "Red Wind",
}

## dmg, mana, cd are base numbers. s = one-line description used by the grimoire.
var FORM := {
	"bolt": {"n": ["Bolt", "Dart", "Comet"], "dmg": 26, "mana": 9, "cd": .35, "s": "a fast bolt that bursts on impact"},
	"barrage": {"n": ["Barrage", "Volley", "Swarm"], "dmg": 9, "mana": 16, "cd": 1.1, "s": "a swarm of small missiles"},
	"beam": {"n": ["Beam", "Ray", "Lance"], "dmg": 7, "mana": 5, "cd": .1, "s": "a continuous beam while held"},
	"nova": {"n": ["Nova", "Burst", "Shockwave"], "dmg": 38, "mana": 20, "cd": 1.6, "s": "a shockwave out from you"},
	"wall": {"n": ["Wall", "Rampart", "Curtain"], "dmg": 12, "mana": 22, "cd": 3.0, "s": "a wall raised across your aim"},
	"rain": {"n": ["Rain", "Downpour", "Deluge"], "dmg": 13, "mana": 28, "cd": 3.5, "s": "a storm pouring onto the target"},
	"orbit": {"n": ["Halo", "Ring", "Carousel"], "dmg": 11, "mana": 24, "cd": 5.0, "s": "orbs that circle and guard you"},
	"familiar": {"n": ["Familiar", "Companion", "Servant"], "dmg": 10, "mana": 32, "cd": 6.0, "s": "a small spirit that fights for you"},
	"vortex": {"n": ["Vortex", "Whirl", "Maelstrom"], "dmg": 10, "mana": 30, "cd": 4.5, "s": "a wandering twister that drags foes in"},
	"trap": {"n": ["Snare", "Glyph", "Surprise"], "dmg": 62, "mana": 14, "cd": 1.2, "s": "a rune that erupts underfoot"},
	"wave": {"n": ["Wave", "Tide", "Surge"], "dmg": 30, "mana": 22, "cd": 2.0, "s": "a rolling wave that sweeps the ground"},
	"blade": {"n": ["Blade", "Crescent", "Scythe"], "dmg": 32, "mana": 8, "cd": .45, "s": "a flying crescent that cuts straight through"},
	"bomb": {"n": ["Bomb", "Grenade", "Payload"], "dmg": 58, "mana": 24, "cd": 1.8, "s": "a lobbed charge with a big crater"},
	"fangs": {"n": ["Fangs", "Spires", "Spines"], "dmg": 28, "mana": 18, "cd": 1.4, "s": "spikes ripping out of the ground in a line"},
	"serpent": {"n": ["Serpent", "Wyrm", "Eel"], "dmg": 15, "mana": 26, "cd": 3.0, "s": "a living stream you steer with your aim"},
	"dash": {"n": ["Step", "Rush", "Leap"], "dmg": 30, "mana": 12, "cd": 1.0, "s": "you become the element and dash through foes"},
}

var TW := {
	"homing": {"n": "Seeking", "of": "the Hunt", "s": "seeks its target"},
	"split": {"n": "Splitting", "of": "Many", "s": "splits into more"},
	"bounce": {"n": "Bouncing", "of": "Mischief", "s": "bounces around"},
	"giant": {"n": "Colossal", "of": "Giants", "s": "is enormous"},
	"linger": {"n": "Lingering", "of": "Regret", "s": "leaves a patch behind"},
	"chain": {"n": "Chaining", "of": "Links", "s": "jumps between foes"},
	"vampire": {"n": "Hungry", "of": "Thirst", "s": "heals you"},
	"volatile": {"n": "Volatile", "of": "Ruin", "s": "explodes"},
	"swift": {"n": "Swift", "of": "Haste", "s": "is quick and cheap"},
	"wild": {"n": "Wild", "of": "Chaos", "s": "changes element every cast"},
	"pull": {"n": "Grasping", "of": "Gravity", "s": "drags foes in"},
	"echo": {"n": "Echoing", "of": "Echoes", "s": "casts again by itself"},
	"pierce": {"n": "Piercing", "of": "the Needle", "s": "passes through everything"},
	"twin": {"n": "Twin", "of": "Two Minds", "s": "comes in pairs"},
}

## name, rarity, where it grows, [soul element, shape, twist]
var ING := {
	"embercap": ["Embercap", 0, "meadow volcano canyon autumn", "fire", "bomb", "volatile"],
	"dewbell": ["Dewbell", 0, "meadow lake swamp jungle", "water", "serpent", "linger"],
	"sunpetal": ["Sunpetal", 0, "meadow autumn desert", "light", "beam", "pierce"],
	"skyfeather": ["Sky Feather", 0, "meadow peaks canyon", "wind", "dash", "swift"],
	"oakheart": ["Oakheart Acorn", 0, "forest meadow autumn", "nature", "familiar", "giant"],
	"rumblestone": ["Rumblestone", 0, "canyon meadow volcano desert", "earth", "wall", "bounce"],
	"gloopjelly": ["Gloop Jelly", 0, "", "poison", "trap", "bounce"],
	"frostfern": ["Frostfern", 0, "peaks", "ice", "fangs", "split"],
	"stormquartz": ["Storm Quartz", 1, "peaks canyon desert", "storm", "rain", "chain"],
	"nightshade": ["Nightshade", 1, "swamp forest jungle", "shadow", "bolt", "vampire"],
	"moonflower": ["Moonflower", 1, "forest lake", "arcane", "orbit", "homing"],
	"ironroot": ["Ironroot", 1, "canyon desert", "metal", "blade", "twin"],
	"bloodberry": ["Bloodberry", 1, "forest autumn", "blood", "barrage", "vampire"],
	"voidpearl": ["Void Pearl", 3, "swamp lake", "void", "vortex", "pull"],
	"clocksnail": ["Clocksnail Shell", 2, "lake", "time", "orbit", "echo"],
	"oldbone": ["Old Bone", 0, "", "shadow", "familiar", "echo"],
	"honeycomb": ["Wild Honeycomb", 1, "meadow forest autumn", "nature", "barrage", "linger"],
	"pixiestool": ["Pixie Stool", 0, "swamp forest jungle", "poison", "trap", "split"],
	"dragonscale": ["Dragon Scale", 3, "volcano", "fire", "wave", "giant"],
	"magmabloom": ["Magma Bloom", 2, "volcano", "fire", "nova", "volatile"],
	"starshard": ["Fallen Star", 3, "peaks meadow", "light", "rain", "homing"],
	"ghostlily": ["Ghost Lily", 2, "swamp", "shadow", "nova", "pierce"],
	"tidecoral": ["Tidecoral", 1, "lake", "water", "wave", "bounce"],
	"cloudpuff": ["Cloud Cotton", 1, "peaks", "wind", "vortex", "bounce"],
	"goldleaf": ["Gilded Leaf", 2, "autumn forest", "metal", "barrage", "twin"],
	"wanderingeye": ["Wandering Eye", 2, "swamp jungle", "arcane", "beam", "homing"],
	"impwing": ["Imp Wing", 1, "", "wind", "dash", "wild"],
	"oldamber": ["Old Amber", 1, "forest desert", "time", "wall", "linger"],
	"golemcore": ["Golem Core", 2, "", "earth", "nova", "volatile"],
	"wraithsilk": ["Wraith Silk", 2, "", "ice", "serpent", "pull"],
	"jestercap": ["Jester's Cap", 2, "meadow autumn jungle", "arcane", "bomb", "wild"],
	"phoenixplume": ["Phoenix Plume", 4, "volcano", "fire", "bolt", "echo"],
	"oddegg": ["Suspicious Egg", 1, "meadow lake jungle", "nature", "bomb", "wild"],
	"mooncheese": ["Moon Cheese", 2, "", "light", "trap", "giant"],
	"heartwood": ["Heartwood", 0, "forest jungle", "nature", "wall", "volatile"],
	"emberleaf": ["Emberleaf", 0, "autumn", "fire", "blade", "chain"],
	"cactusfruit": ["Prickly Pear", 0, "desert canyon", "water", "trap", "split"],
	"desertrose": ["Desert Rose", 1, "desert", "earth", "vortex", "linger"],
	"paradisebloom": ["Paradise Bloom", 2, "jungle", "light", "orbit", "twin"],
	"antler": ["Shed Antler", 1, "", "nature", "fangs", "pierce"],
	"foxtuft": ["Fox Tuft", 1, "", "fire", "dash", "homing"],
	"tusk": ["Boar Tusk", 1, "", "blood", "fangs", "giant"],
	"silverfin": ["Silverfin", 1, "", "water", "serpent", "swift"],
	"toadspittle": ["Toad Spittle", 1, "", "poison", "bomb", "chain"],
	"stinger": ["Scorpion Sting", 1, "", "poison", "bolt", "pierce"],
	"fireflies": ["Jar of Fireflies", 1, "", "light", "familiar", "echo"],
	"mothdust": ["Moth Dust", 1, "", "wind", "orbit", "wild"],
	"splinter": ["Living Splinter", 2, "", "nature", "familiar", "pull"],
	"salamander": ["Salamander Tail", 2, "", "fire", "serpent", "linger"],
	"wolffang": ["Wolf Fang", 1, "", "ice", "blade", "vampire"],
	"rabbitcharm": ["Rabbit Charm", 1, "", "time", "dash", "bounce"],
}

## where a legendary comes from, for the sandbox list. Whatever is in none of these is our own
const SAGA := {
	"Golden Warriors": ["kame", "kicharge", "vanish", "golden", "finalflash", "galick", "bigbang", "drill", "saw", "everyone", "dazzler", "tribeam", "ridecloud"],
	"Hidden Leaves": ["sparrow", "spiral", "manyme", "windstar", "greatball", "blackfire", "giantself", "repulse", "moonmake", "sandgrip", "gates", "ridetoad", "ridesnake", "rideslug", "riverwyrm", "birdblade", "thunderwyrm", "kirin", "mirroreye", "redmoon", "crows", "emberflowers", "sandstream", "sandshell", "sandsea"],
	"Cursed Arts": ["shrine", "cutter", "furnace", "hollow", "lapse", "reversal", "domain", "blackflash", "hounds", "wheel", "bloodline", "clap"],
	"Grand Voyage": ["elephant", "skyfist", "gatling", "oni", "firefist", "quake", "room", "conqueror"],
	"The Long Journey": ["plainmagic", "hexwall", "judge", "hellblaze", "lightrain", "flowers", "oneline", "spears", "bindsight", "scales", "hailstone"],
	"Seven Wishes": ["promise", "blackvow", "creation", "thornspear", "petals", "bladehill", "swallow", "treasury"],
	"The Drum Festival": ["drum", "bigdon", "redbeat", "bluebeat", "lullbeat", "halfbeat", "autobeat", "fever"],
	"Guest Stars": ["punch", "flurry", "crescent", "gear", "oneaday", "cometstream", "fourarms", "giantleap", "colossus", "overdue", "barge", "walkoff", "caseclosed", "goingup", "partinggift", "comehere", "fullsteam"],
	"Wildbrew's Own": [],
}


## The hand-made ones. Three ingredients, any order. col = [hot, mid, edge]
var LEG := {
	"nuke": ["Little Sun", "embercap golemcore starshard", 95, 30, "fire", "Hold, and a spark over your hand becomes a second sun. Let go, and it goes where you look.", "Fire's cap, a stone heart, and something that fell from the sky."],
	"raise": ["Grave Chorus", "oldbone nightshade wraithsilk", 55, 14, "shadow", "The dead climb out and sing for you.", "Bone, dark berry, and the cloth of a ghost."],
	"fly": ["Skyborne", "skyfeather cloudpuff impwing", 40, 20, "wind", "The air holds you up and goes where you look. Space to climb, Ctrl to come down.", "Feather, cloud and wing. The ground is optional."],
	"titan": ["Titan's Grip", "ironroot oakheart golemcore", 45, 25, "earth", "Super strength: punches send golems over the horizon.", "Iron, oak and stone make a very strong handshake."],
	"timestop": ["Held Breath", "clocksnail oldamber moonflower", 60, 24, "time", "Nine seconds in which nobody moves but you. That includes other wizards.", "Two old things that keep time, and one that blooms at night."],
	"rewind": ["Unmake the Hour", "clocksnail oldamber phoenixplume", 60, 30, "time", "Every crater, fire and fallen wall undone, all the way to the horizon.", "Time's two keepers and a bird that never stays dead."],
	"blackhole": ["Hungry Nothing", "voidpearl wanderingeye nightshade", 75, 20, "void", "A hole in the world. It eats the scenery, and the more it eats, the bigger it gets.", "A dark pearl, a dark berry, and an eye to stare into it."],
	"tsunami": ["The Sea Remembers", "tidecoral dewbell voidpearl", 70, 20, "water", "A wall of ocean, wherever you are.", "Coral and dew, dragged by a heavy pearl."],
	"meteor": ["Falling Mountain", "starshard rumblestone dragonscale", 75, 18, "fire", "One rock. Very large. Very fast.", "A star, a stone, and the hide of something hot."],
	"starfall": ["Night Unpinned", "starshard moonflower stormquartz", 65, 18, "arcane", "The clouds part, night falls, and the stars come loose one by one.", "Star, moon and storm."],
	"tornado": ["Sky's Corkscrew", "skyfeather cloudpuff stormquartz", 60, 16, "wind", "A true tornado. It wears whatever it swallows.", "Feather and cloud, stirred by lightning."],
	"poly": ["Flock Together", "oddegg jestercap skyfeather", 35, 9, "arcane", "Everything you can see is a chicken now. They are not happy about it.", "Egg, feather, and a bad sense of humour."],
	"gravflip": ["Downside Up", "voidpearl cloudpuff jestercap", 55, 16, "void", "Up is down for a while. Then down is down.", "The heaviest thing, the lightest thing, and a joke."],
	"giant": ["Big Idea", "oakheart honeycomb golemcore", 45, 26, "nature", "You grow. Your footsteps make craters.", "Acorn, honey and a stone heart: a growing diet."],
	"shrink": ["Small Problem", "pixiestool clocksnail jestercap", 35, 10, "poison", "Shrinks your enemies. Step on them.", "A little stool, a little snail, a little hat."],
	"clones": ["Committee of Me", "moonflower wanderingeye oddegg", 50, 20, "arcane", "Three copies of you, all opinionated.", "A flower that watches, an eye that blooms, an egg of you."],
	"volcano": ["Waking Mountain", "magmabloom rumblestone golemcore", 80, 30, "fire", "Grows a live volcano where you point.", "Lava flower, thunder stone, stone heart."],
	"iceage": ["Long Winter", "frostfern dewbell stormquartz", 65, 24, "ice", "Freezes the land to the horizon.", "Fern of frost, bell of dew, and a cold storm."],
	"midas": ["Golden Rule", "goldleaf sunpetal ironroot", 45, 16, "metal", "Foes turn to gold, then to coins.", "Gold leaf, gold flower, honest iron."],
	"bees": ["Not the Bees", "honeycomb sunpetal oddegg", 35, 10, "nature", "Yes, the bees.", "Honey, flower, egg. Somebody is going to be upset."],
	"dragon": ["Old Flame", "dragonscale phoenixplume impwing", 90, 35, "fire", "An ancient dragon owes you one strafing run.", "Scale, plume and wing: three kinds of sky-fire."],
	"dance": ["Compulsory Disco", "jestercap sunpetal moonflower", 40, 16, "arcane", "No one may stop dancing.", "A jester between the sun and the moon."],
	"cheese": ["Dairy Tempest", "mooncheese cloudpuff jestercap", 45, 14, "light", "It's raining gouda.", "Cheese in a cloud. Seriously."],
	"cleave": ["Sever", "ironroot skyfeather voidpearl", 60, 14, "metal", "Hold and draw a line across your view, then let go: everything behind it comes apart along it. Close the shape to cut a piece right out. Drawn sideways across a mountain, it takes the top off, and if the cut is slanted the top slides away.", "Iron, swift feather, heavy pearl. One clean stroke."],
	"moon": ["Moonfall", "mooncheese starshard voidpearl", 100, 40, "light", "Pulls the actual moon out of the sky, on fire, with anybody who is standing on it. It has to be up there to be pulled down, and only Unmake the Hour brings it back.", "Cheese of the moon, a star, and enough gravity."],
	"lance": ["Heaven's Needle", "sunpetal starshard stormquartz", 70, 18, "light", "A gate opens above the clouds and the light comes through. Steer it.", "Sun, star and storm in a straight line."],
	"keep": ["Instant Keep", "rumblestone ironroot oakheart", 35, 14, "earth", "Raises a ring of stone around you.", "Rock, iron, oak: things castles are made of."],
	"ward": ["Not Today", "dewbell rumblestone ironroot", 30, 12, "light", "Hold, and nothing gets in: no blast, no blade, no curse, nothing that drags or freezes. It wears down as you hold it, faster when it is hit, and it can be broken. The sooner you let go, the sooner it is back.", "Stone to be stubborn, iron to hold it, and dew so you can see out."],
	"blink": ["Doorstep", "moonflower skyfeather voidpearl", 18, 1.5, "arcane", "You are already there.", "Moon, feather, and a hole to fall through."],
	"tidebind": ["Tidebinder", "dewbell tidecoral moonflower", 6, .3, "water", "Hold to bend a river through the air. Release to hurl it.", "All the water that listens to the moon."],
	"telek": ["Poltergeist Hands", "wraithsilk wanderingeye moonflower", 6, .3, "arcane", "Hold to seize anything. Release to throw it.", "Silk of a ghost, and an eye to aim it by moonlight."],
	"phoenix": ["Second Sunrise", "phoenixplume sunpetal bloodberry", 60, 60, "fire", "Burst into flame. If you die soon after, you don't.", "Plume, sunflower, lifeblood."],
	"mist": ["Red Mist", "bloodberry nightshade impwing", 40, 14, "blood", "Become a cloud of bats and drink the room.", "Blood, night and small leathery wings."],
	"mind": ["Be My Friend", "wanderingeye honeycomb gloopjelly", 45, 14, "arcane", "Foes, beasts and walking trees realise you're lovely, and follow you for good while.", "Look at them, sweeten them, make it stick."],
	"invis": ["Nobody Here", "ghostlily wraithsilk dewbell", 35, 18, "shadow", "Nobody can see you, you included. Foes forget you. Your next spell hits thrice as hard.", "Two ghosts and a clear drop of water."],
	"thunder": ["Thunder's Invitation", "stormquartz dewbell cloudpuff", 65, 20, "storm", "Calls a living thunderstorm.", "Quartz that hums, a drop of rain, a cloud."],
	"wildwood": ["Wildwood", "oakheart sunpetal dewbell", 35, 12, "nature", "A forest, all at once. Heals the land.", "What does a tree need? Seed, sun, water."],
	"below": ["The Thing Below", "voidpearl gloopjelly ghostlily", 70, 22, "void", "It has many arms and it is happy to help.", "Pearl, slime and a lily from the deepest swamp."],
	"swords": ["Thousand Swords", "ironroot goldleaf starshard", 65, 16, "metal", "Every sword ever lost, returned at speed.", "Iron, gold, and something overhead."],
	"haste": ["Quicksilver", "skyfeather sunpetal stormquartz", 25, 16, "storm", "Hold left mouse to go faster, and faster. Hold right mouse to slow down. Runs on water.", "Feather, light and lightning: the three quick things."],
	"golem": ["Stoneheart Friend", "rumblestone golemcore sunpetal", 60, 26, "earth", "Builds you a golem. It likes you.", "Stone around a core, and a flower so it's kind."],
	"finale": ["Grand Finale", "embercap sunpetal jestercap", 35, 10, "arcane", "Fireworks. Aggressive fireworks.", "Boom, bright, and funny."],
	"bubble": ["Bubble Wrap", "dewbell gloopjelly cloudpuff", 35, 10, "water", "Foes float off in bubbles. Pop.", "Dew and slime, light as a cloud."],
	"rainbow": ["Rainbow Road", "dewbell sunpetal tidecoral", 25, 5, "light", "Click one spot, then another: a solid rainbow joins them.", "Rain, sun, and a colourful reef."],
	"bouncy": ["Bouncy Castle", "gloopjelly pixiestool cloudpuff", 30, 12, "poison", "The ground becomes a trampoline.", "Jelly, a stool and a cloud: all good to jump on."],
	"poultry": ["Poultrygeist", "oddegg ghostlily embercap", 45, 10, "shadow", "Ghost chickens. They explode.", "An egg, a ghost and a bang."],
	"stonecall": ["Stonecaller", "rumblestone oldamber ironroot", 6, .3, "earth", "Hold to rip up the ground. Release to throw it.", "Stone, older stone, and a root to pull with."],
	"breath": ["Dragon's Breath", "embercap magmabloom dragonscale", 5, .1, "fire", "Hold to exhale. Rude, but effective.", "Three hot things. Do not swallow."],
	"turnsky": ["Turn the Sky", "moonflower sunpetal clocksnail", 30, 6, "time", "Day becomes night becomes day.", "Sun, moon, and the snail that carries them."],
	"swapworld": ["Second Opinion", "wanderingeye jestercap clocksnail", 30, 8, "arcane", "Casts three random legendary ideas. Good luck.", "An eye, a clown and a clock walk into a cauldron."],
	"awaken": ["Rude Awakening", "heartwood antler wanderingeye", 55, 12, "nature", "Trees, rocks and crates grow legs and opinions. They are cross until someone befriends them.", "Living wood, a shed antler, and an eye to open."],
	"supernova": ["Last Light", "phoenixplume starshard voidpearl", 120, 60, "light", "Hold a star over your head until it grows old, and let it go. Everything you can see goes with it.", "A bird that burns, a star that fell, and a pearl heavy enough to end one."],
	"zeus": ["The Sky Has a Face", "stormquartz skyfeather goldleaf", 95, 28, "storm", "Hold, and someone very large leans out of the storm and takes aim where you look. Let go, and he throws. Once is plenty.", "Lightning, a feather from high up, and gold for his crown."],
	"shrine": ["The Hungry Shrine", "oldbone tusk ghostlily", 95, 30, "blood", "Hold the sign to widen the circle, then let go. A shrine with teeth climbs out, and everything around you is cut, and cut again.", "Bone and tusk for the teeth, a lily for the altar."],
	"cutter": ["Two Fingers", "wolffang ironroot impwing", 35, 3, "metal", "A small gesture. Then everything in front of you falls apart along lines nobody drew.", "A fang, a blade and something quick."],
	"kame": ["Hermit's Wave", "tidecoral moonflower stormquartz", 55, 6, "water", "Hold to gather it at your hip. Ka... me... ha... me... then let go.", "The sea, the moon and a great deal of electricity. An old man on an island taught it first."],
	"hollow": ["Imaginary Violet", "voidpearl bloodberry tidecoral", 90, 18, "void", "Hold red and blue apart, aim, and let them meet. Whatever stands in the way of the result stops existing.", "Something red, something blue, and the pearl that makes them touch."],
	"sparrow": ["A Thousand Sparrows", "stormquartz foxtuft skyfeather", 35, 4, "storm", "Hold until it screams: you run wherever you look, up walls too, burning a line behind you. Let go, or run into somebody.", "Storm in the hand, fox in the feet, birds in the ears."],
	"overdue": ["Long Overdue", "oldbone nightshade bloodberry", 55, 20, "shadow", "Opens a book that should have gone back years ago. For four seconds it takes from everybody close by, and most of it goes to you. Walk, run and jump as you like.", "Bone, nightshade, blood. The library has stopped writing."],
	"barge": ["Breaking and Entering", "tusk ironroot rumblestone", 35, 9, "earth", "Shoulder first, and you steer. Whoever is in the way comes along. Show them a wall.", "Tusk, iron, stone. Knocking is for people with time."],
	"walkoff": ["Walk It Off", "bloodberry heartwood honeycomb", 30, 24, "blood", "For a quarter of a minute, more than half of whatever hurts you comes back by itself.", "Blood, heartwood, something sweet. Doctors hate it."],
	"goingup": ["Going Up", "rumblestone skyfeather heartwood", 35, 9, "metal", "A swing from the cellar. Whoever it meets leaves the ground, and where they come down, it is everybody else's problem.", "Stone, feather, heartwood. Mind the ceiling."],
	"partinggift": ["Parting Gift", "magmabloom honeycomb rumblestone", 40, 8, "fire", "A parcel that sticks to whatever it meets and ticks for three seconds. Every one that lands makes your next one stronger, until you fall.", "Magma, honey, stone. Do not shake."],
	"comehere": ["Come Here", "ironroot stormquartz tusk", 35, 10, "metal", "A magnet on a long chain. The first one it meets ends up in front of you, whichever way you have turned by then. If they are too heavy, you go to them.", "Iron, storm, tusk. Opposites attract, and so does everybody."],
	"fullsteam": ["Full Steam", "magmabloom dewbell ironroot", 75, 40, "fire", "Every valve open. You float on steam for six seconds and sweep a beam as thick as a barrel over whatever you look at.", "Magma, dew, iron. The needle is supposed to be in the red."],
	"caseclosed": ["Case Closed", "tusk skyfeather magmabloom", 60, 22, "earth", "Hold: up you go, and you hang there while you pick the spot. Let go and the spot gets you, fist first. Anything flying over it comes down too.", "Tusk, feather, magma. The jury has heard enough."],
	"punch": ["One Serious Punch", "tusk golemcore honeycomb", 90, 25, "earth", "Hold to wind up. Just the one. It opens the clouds.", "Tusk, stone heart, and a decent breakfast."],
	"flurry": ["Star Fists", "goldleaf oldamber wolffang", 50, 9, "metal", "Far too many fists for one person. Works beautifully while time is stopped.", "Gold knuckles, borrowed time, and bad temper."],
	"furnace": ["Open the Furnace", "embercap emberleaf salamander", 70, 14, "fire", "Hold to draw a bow made of fire. Aim at something you never want to see again, and let go.", "Three things that burn, bent into a bow."],
	"feather": ["Soft Landing", "skyfeather cloudpuff mothdust", 20, 6, "wind", "Fall like a feather for a while. Hold jump to glide.", "Three things that have never once landed badly."],
	"plainmagic": ["Ordinary Magic", "starshard moonflower wraithsilk", 18, 1.4, "arcane", "Once a killing spell. Everybody learns it now. A wheel of letters, one piercing beam, and four small ones that find their own way.", "A star, a moonlit flower and a grey ribbon. An old elf spent eighty years on this one."],
	"hexwall": ["Ordinary Defence", "honeycomb dewbell oldamber", 22, 11, "light", "A honeycomb of glass panes out in front of you. It stops what comes from ahead and wears out pane by pane. You can cast right through it.", "Honeycomb, obviously. Then something clear and something hard."],
	"judge": ["The Judge's Lightning", "stormquartz wolffang wraithsilk", 60, 9, "storm", "Three sheets of violet lightning, thick as trees, everywhere in front of you.", "Storm with a bite, and a mage's ribbon round it."],
	"hellblaze": ["Fires of the Low Places", "magmabloom oldbone nightshade", 75, 16, "fire", "A wall of red and black fire walks away from you and does not stop for scenery.", "Fire from as far down as it goes: lava, bones, and something that likes the dark."],
	"lightrain": ["Arrows Before Dawn", "sunpetal starshard fireflies", 60, 14, "light", "Forty lances of light curve up, turn over, and come down where you look.", "Three things that shine, and a great many of the last."],
	"flowers": ["A Field of Flowers", "sunpetal moonflower paradisebloom", 30, 16, "nature", "Makes a field of flowers. That is all it was ever meant to do. It heals everybody you like, and nobody can stay angry in it.", "Flower, flower, flower. The favourite spell of somebody who mattered."],
	"oneline": ["If You Can Picture It", "ironroot wolffang moonflower", 45, 5, "metal", "She thinks it can be cut, so it can. One clean line through whatever you point at.", "A blade, a fang, and a good imagination by moonlight."],
	"spears": ["Three Spears of the Goddess", "sunpetal goldleaf skyfeather", 65, 15, "light", "Three spears of light wait at your shoulders, then leave one after another.", "Sun, gold, and something from high up. Say please."],
	"bindsight": ["Hold Still, Please", "wanderingeye nightshade ironroot", 45, 14, "void", "As long as you look at them, they cannot move.", "An eye, a dark berry and iron. Do not blink."],
	"scales": ["Scales of Obedience", "goldleaf wanderingeye oldbone", 65, 24, "metal", "Your weight against theirs. Lesser creatures kneel and serve you, the rest have a bad few seconds.", "Gold, an eye, and what is left of the last person who tried."],
	"hailstone": ["Stone, Quickly", "rumblestone antler ironroot", 35, 5, "earth", "Sixteen pieces of the ground, at the speed of an argument.", "Stone, horn and iron. The exam allowed it."],
	"golden": ["Angry Enough", "sunpetal stormquartz tusk", 70, 45, "light", "Hold it in for as long as you like; let go, and your hair stands up and turns gold. For half a minute you fly, run faster, hit half again as hard, and every spell you cast comes out bigger.", "Sun, lightning, and a very short temper."],
	"colossus": ["Somebody Bigger", "golemcore bloodberry dragonscale", 80, 70, "blood", "You become a giant of fifteen metres for a minute and a bit. Left mouse: fists. Right mouse: both fists, straight down. Look at your feet to stamp. E climbs out at the neck.", "A heart of stone, something red, and a skin that heals."],
	"giantleap": ["One Giant Leap", "mooncheese skyfeather tusk", 45, 14, "wind", "Hold to wind up, let go to jump where you look. Wound up all the way, nothing holds you: aim at the moon while it is up, and that is where you land.", "Something from up there, something that flies, and legs."],
	"fourarms": ["Many Hands, Light Work", "tusk golemcore bloodberry", 60, 45, "fire", "Hold, and two more arms grow: for half a minute four fists land with every swing, and what leaves your hand leaves all four. Hold until they glow, and you can stand under a falling moon, or anything else that size, and push back.", "Tusk, a stone heart and blood. Whatever is coming down, you will want both pairs."],
	"fairsky": ["Better Weather, Please", "sunpetal cloudpuff dewbell", 30, 20, "light", "Raise a hand and ask. A thread of light goes up into the clouds and they make room, further and further, until no rain, snow, ash or sand is left for as far as you can see. It stays nice for a good while.", "Sun, cloud and rain, in that order, and ask politely."],
	"kicharge": ["Shout Until It Works", "stormquartz bloodberry honeycomb", 0, 7, "light", "Stand still, clench both fists and yell. Your mana comes back.", "Lightning, blood, and something sweet for the throat."],
	"vanish": ["Behind You", "moonflower skyfeather clocksnail", 15, 2.5, "time", "Gone, and standing behind whoever you were looking at.", "Moon, feather, and a moment that got skipped."],
	"manyme": ["Me, Myself and Everyone", "moonflower foxtuft mothdust", 14, 1, "wind", "Click for one shadow of yourself, hold for a crowd: each costs a little mana. They follow, they fight whoever you fight, and they know what was on your bar. Right click and they are gone again. Keep one beside you when you make a Swirl in the Palm.", "A flower that opens at night, a fox's tail, and the dust of something that is not really there."],
	"kirin": ["Something in the Clouds", "stormquartz skyfeather dragonscale", 75, 16, "storm", "Hold, and the sky gathers over wherever you look until something in it opens its eyes. Bring your hand down, and so does it.", "Storm, feather and scale. It was up there all along."],
	"thunderwyrm": ["Thunder on a Leash", "stormquartz dragonscale wolffang", 48, 7, "storm", "A dragon of lightning out of your own hand. It goes for whoever you look at, then whoever is next to them.", "Storm, scale and fang."],
	"birdblade": ["A Thousand Sparrows, Sharpened", "stormquartz foxtuft ironroot", 40, 1, "storm", "Lightning takes the shape of whatever you are holding, or grows out of your arm if that is nothing. Swing it (F). Cast it again while it lasts and the blade goes very far forward, very fast.", "The birds again, with an edge on."],
	"mirroreye": ["Anything You Can Do", "wanderingeye bloodberry foxtuft", 20, 2, "blood", "Hold to keep your eyes open. Whatever anybody in front of you casts, you cast too, in the same moment, at half the price. Teeth you simply see coming.", "An eye, a red berry, and something sly."],
	"redmoon": ["Three Days in a Moment", "wanderingeye nightshade moonflower", 70, 20, "shadow", "Hold, eyes open, and wait. Whoever looks your way is somewhere else, for what feels like seventy-two hours.", "An eye, a dark berry, and a flower that likes the moon."],
	"crows": ["It Was Crows All Along", "skyfeather wraithsilk nightshade", 26, 6, "shadow", "You come apart into crows and turn up behind whoever you were looking at. The crows stay with them for a bit.", "Feather, ghost cloth, dark berry."],
	"emberflowers": ["Small Fires, Hidden Corners", "embercap emberleaf stinger", 28, 3, "fire", "Nine little fires, each by its own way round. There is something sharp in every one.", "Fire's cap, a leaf that burns, and a sting."],
	"ridesnake": ["He Expects to Be Paid", "wolffang nightshade antler", 45, 30, "poison", "Hold: from a few out of your sleeve to the one with the horns. Right mouse bites, or comes up underneath whoever is further off. He can leave his skin behind once.", "A fang, something dark, and something to hold on to."],
	"rideslug": ["She Is Very Sorry", "gloopjelly moonflower tidecoral", 45, 30, "light", "Hold: from a handful to a hillside. Everyone near her mends. Right mouse is acid; Space, or a hard knock, and she comes apart into small ones and back.", "Jelly, a flower that opens at night, and something wet."],
	"sandstream": ["A River With No Water", "cactusfruit desertrose skyfeather", 18, 1, "earth", "Sand that goes where you look, for as long as you hold. It picks people up. Swing them into things, or let go while they are moving.", "Two things that live on nothing, and one that floats."],
	"sandshell": ["Personal Space", "cactusfruit rumblestone oldamber", 36, 10, "earth", "Hold: sand stands between you and everything, and slaps whoever comes too close. Let go, and all of it leaves at once.", "A prickly thing, a hard thing, and patience."],
	"sandsea": ["The Desert Comes to You", "desertrose rumblestone tidecoral", 68, 16, "earth", "A wave with no water in it. Whoever it rolls over stays under it for a while.", "A desert's rose, a stone, and the memory of a sea."],
	"galick": ["Purple With Pride", "nightshade goldleaf stormquartz", 60, 7, "arcane", "Both hands drawn back to one side, hold it as long as you can stand to be polite, then let go. Meets a Hermit's Wave head on.", "Nightshade for the colour, gold for the vanity, quartz for the temper. He says his is better."],
	"finalflash": ["The Proud Prince's Flash", "sunpetal goldleaf stormquartz", 75, 14, "light", "Arms wide, both palms full of light. Hold it as long as your pride allows, then bring them together.", "Sun, gold and lightning. A prince would not say please."],
	"bigbang": ["One Palm, One Bang", "starshard rumblestone dewbell", 55, 8, "light", "A bright ball off one open hand. It leaves a perfectly round hole.", "A star, a thud, and something blue."],
	"drill": ["Two Fingers to the Forehead", "wanderingeye stormquartz goldleaf", 60, 9, "arcane", "Hold two fingers to your brow, then point. A thin beam with another wound round it, straight through everything.", "An eye to aim, lightning to gather, gold for the thin part. Learned from somebody green."],
	"saw": ["Destructo Dish", "sunpetal ironroot stinger", 40, 6, "metal", "A flat ring of light that cuts what it touches and follows where you look.", "Something bright, something sharp, something that stings."],
	"everyone": ["Everybody, Lend Me Some", "oakheart dewbell cloudpuff", 100, 34, "light", "Hold both hands up. Trees, grass and hills each give a little, until there is a small blue moon over your head. Then throw it.", "Oak, water, sky. Ask nicely, everybody helps."],
	"dazzler": ["Close Your Eyes", "sunpetal fireflies mothdust", 25, 11, "light", "Fingers by your face, and a flash. It hurts nobody, but whoever is looking your way goes blind.", "Sun, fireflies, and what they do to moths."],
	"tribeam": ["Not Recommended by My Teacher", "goldleaf rumblestone wanderingeye", 45, 9, "light", "Look through the window your hands make. Hold, and it goes off again and again, faster and faster. Every one of them costs mana, and when that is gone, your own health, to the very end. Each leaves a square hole.", "Gold, a thud and one eye too many. He was told never to use it."],
	"spiral": ["Swirl in the Palm", "foxtuft skyfeather dewbell", 40, 5, "wind", "Hold until it spins: you run wherever you look, up walls too. Let go, or run it into somebody, and it goes off in your hand.", "Fox, feather and a drop of water to practise on. Balloons were involved."],
	"windstar": ["The Same, With Blades", "foxtuft skyfeather starshard", 75, 17, "wind", "Hold it up until it screams, then throw it. Where it lands, the wind has edges.", "The fox and the feather again, and this time a star."],
	"greatball": ["A Very Big Ball of Fire", "emberleaf salamander foxtuft", 50, 8, "fire", "Hold to keep breathing into it: it grows, and swings after wherever you look. Let go and it flies until something solid stops it.", "Leaf, lizard and fox. The old village rite of passage."],
	"blackfire": ["The Fire That Stays", "nightshade emberleaf wanderingeye", 60, 16, "shadow", "Look at something. It burns black, and goes on burning.", "A dark berry, a burning leaf, and an eye that will ache tomorrow."],
	"giantself": ["Bigger Than My Temper", "nightshade golemcore wanderingeye", 80, 34, "arcane", "Half a giant of fire, in your own colours, stands up around you. It soaks up harm and swings a sword at whoever comes near.", "An aching eye, a dark berry and a heart of stone to stand up around you."],
	"repulse": ["Everybody Out", "voidpearl skyfeather rumblestone", 70, 20, "wind", "One quiet moment, then everything around you leaves.", "A pearl that pulls, turned inside out with feather and stone."],
	"moonmake": ["A Moon of Our Own", "voidpearl rumblestone mooncheese", 95, 34, "earth", "Hold it, and a black ball goes up and the ground follows, bigger and bigger, until there is a moon up there. Then let go.", "A pearl that pulls, plenty of stone, and a slice of the real one for reference."],
	"sandgrip": ["The Desert's Handshake", "cactusfruit desertrose rumblestone", 45, 9, "earth", "Sand climbs over them, sets, and closes its fist.", "Two things from the desert, and a stone to squeeze with."],
	"gates": ["Every Lock at Once", "bloodberry tusk ironroot", 50, 40, "blood", "Fifteen seconds of being much too fast and much too strong. Keep it in hand: left mouse punches, right mouse kicks. Hold left for a storm of burning fists, hold right for five cannons of air, or in mid-air for one with teeth. It costs you blood, and afterwards everything hurts.", "Blood, tusk and iron. A strict teacher in green advises against it."],
	"lapse": ["Limitless Blue", "voidpearl moonflower tidecoral", 60, 12, "void", "A blue point that everything falls towards. It goes where you look.", "A pearl that pulls, a blue flower and a blue reef."],
	"reversal": ["Reversal: Red", "voidpearl bloodberry embercap", 60, 10, "blood", "The opposite of blue. Everything in front of your finger is suddenly a long way off.", "The same pearl, and two kinds of red."],
	"domain": ["The Space Behind My Eyes", "voidpearl wanderingeye starshard", 100, 45, "void", "Everybody nearby is somewhere else now, and can see everything at once. They will not be doing much about it.", "A pearl, an eye and a star. Take off the blindfold first."],
	"blackflash": ["A Millionth of a Second", "voidpearl stormquartz tusk", 45, 6, "void", "Lunge and hit. If it connects, the air goes black and red.", "Pearl, lightning and tusk, all at exactly the same time."],
	"hounds": ["Shadow Puppets", "wolffang nightshade wraithsilk", 45, 22, "shadow", "Make a dog out of your hands. Now there are two, one white and one black, and they fight for you.", "A fang, a shadow, and cloth to cast it on."],
	"wheel": ["The Wheel Turns", "goldleaf clocksnail oldbone", 60, 45, "metal", "A golden wheel over your head. Each time something hurts you it turns, and that kind of magic hurts you less from then on.", "Gold, a snail to turn it, and a bone that remembers."],
	"bloodline": ["A Very Thin Line", "bloodberry stinger silverfin", 40, 6, "blood", "Press it between your palms, then let it out: a thread of blood that goes through almost anything.", "Blood, a sting, and something that moves like a dart."],
	"clap": ["Best Friend's Applause", "jestercap oldamber rabbitcharm", 14, 2, "arcane", "Clap once. You and whoever you are looking at have changed places.", "A joke, a moment, a lucky charm. What is your type?"],
	"elephant": ["Far Too Big a Hand", "honeycomb gloopjelly tusk", 60, 9, "earth", "Your fist swells up, goes a long way back, and comes round again.", "Something stretchy, something with a trunk, and a big lunch."],
	"skyfist": ["A Fist Like an Island", "tusk gloopjelly starshard", 100, 38, "earth", "The sky goes dark. It is a hand.", "Something stretchy, something with a trunk, and something that falls from very high."],
	"gatling": ["Rubber Rain", "gloopjelly tusk rabbitcharm", 45, 8, "metal", "Your arms are longer than they look, and there seem to be a lot of them.", "Stretchy, strong and quick."],
	"oni": ["Three Blades, One Wish", "ironroot goldleaf wolffang", 50, 7, "metal", "One in each hand, one in the teeth. You are past them before it hurts.", "Three sharp things. You will get lost on the way."],
	"firefist": ["A Big Brother's Punch", "embercap salamander tusk", 60, 11, "fire", "A fist of fire as big as a cart, and everything behind it.", "Fire, fire, and a fist. Bring a hat."],
	"quake": ["Cracks in the Air", "rumblestone tidecoral tusk", 85, 22, "earth", "Hit nothing at all, very hard. It breaks, and so does everything behind it.", "Stone, sea and tusk. An old man with a white moustache could end the world with it."],
	"room": ["The Operating Room", "clocksnail dewbell stinger", 40, 22, "arcane", "A blue dome. While it stands, every cast swaps you with whoever you look at and cuts them on the way.", "A steady hand: something slow, something clear, something sharp."],
	"conqueror": ["The Look", "wanderingeye bloodberry goldleaf", 55, 22, "shadow", "You look at them. The weak ones fall over.", "An eye, a little blood, and a touch of gold for a crown."],
	"crescent": ["A Black Moon, Swung", "nightshade moonflower ironroot", 45, 5, "shadow", "One swing, and a black crescent flies off the edge and cuts whatever it meets.", "Night, moon and iron. Say it out loud when you swing."],
	"promise": ["The Promised Light", "goldleaf fireflies ironroot", 95, 28, "light", "Raise it. The meadow gives you its light. Then bring it down on the horizon.", "Gold, iron, and every little light in the meadow. Nobody else could pull it out."],
	"blackvow": ["The Promise, Broken", "nightshade ironroot bloodberry", 95, 28, "shadow", "The same sword on a very bad day. Hold it up while the dark climbs it, then bring all of that down.", "Night, iron, and something that stains. She used to be so polite."],
	"creation": ["Older Than Swords", "goldleaf clocksnail magmabloom", 120, 45, "fire", "It is not a sword, it only gets called one. Hold it up until it grinds the air to pieces, then point it at something you will not need again.", "Gold, something that turns, and the fire from before there was a sky. He will not get it out for just anybody."],
	"thornspear": ["It Already Hit", "bloodberry stinger wolffang", 70, 13, "blood", "Jump, pull back, throw. One spear leaves your hand, a great many arrive, and none of them needed to aim.", "Red, sharp, and a hound's tooth."],
	"petals": ["Seven Petals", "paradisebloom dewbell honeycomb", 35, 14, "light", "A flower of light opens in front of your hand. Every petal is a wall, and it gives them up one at a time.", "A very good flower, something clear, and something that comes in cells. Made for stopping spears."],
	"bladehill": ["A Hill Full of Swords", "ironroot emberleaf clocksnail", 100, 40, "metal", "It is evening, there are wheels in the sky, and the only thing growing here is swords. Look at something and they go to it.", "Iron, an ember, and a wheel that never stops. Say a poem first. It helps."],
	"swallow": ["How to Bother a Swallow", "silverfin skyfeather tusk", 45, 6, "metal", "Three cuts from three sides. Not one after another.", "Something quick, something with wings, and something long and sharp. Mostly practice."],
	"treasury": ["The King's Front Garden", "goldleaf starshard tusk", 70, 18, "light", "Golden doors open behind you, and the royal collection leaves through them at speed.", "Gold, a star, ivory. All of it was his to begin with."],
	"gear": ["Two Hooks and No Plan", "ironroot silverfin skyfeather", 7, .6, "metal", "Put it on. Hold Q or E for one hook, Control for both, Shift for gas, a direction twice for a burst, Space twice for one straight up (once until you land or hook on), the wheel up for more line and down for less. Come in fast and you slide: steer it, or hold back to brake. Left mouse cuts: hold it to wind up, let go to strike. Right mouse spins: the faster you fly past, the deeper. R takes it off, whatever is in your hand.", "Iron hooks, a line, and a feather's respect for the ground. For use against giants."],
	"oneaday": ["Once a Day", "embercap magmabloom jestercap", 120, 55, "fire", "Hold it while a tower of red circles stacks up over them, then let go. You will want a lie-down.", "Fire, more fire, and somebody who only ever learned the one spell."],
	"riverwyrm": ["River With Teeth", "tidecoral dragonscale dewbell", 65, 14, "water", "A dragon made of river. It goes where you look and bites what it meets.", "Sea, scale and dew. Forty-four hand signs, or three ingredients."],
	"cometstream": ["A Comet, Held Open", "moonflower starshard frostfern", 75, 18, "ice", "A river of starlight out of your hand, for as long as you held it.", "Moon, star and frost. A sorcerer with a stone head swore by it."],
	"drum": ["Boom, Tak", "heartwood honeycomb rabbitcharm", 5, 1, "wind", "A drum to wear. Left mouse is the skin, right mouse is the rim, both at once is showing off. R swaps the sound. It hurts nobody, depending on how you play.", "Good wood, something sticky, and a foot that cannot keep still."],
	"bigdon": ["Front Row Seats", "heartwood golemcore rumblestone", 60, 15, "earth", "Hold, and the drum grows, three sizes in all. Let go, and everybody within earshot finds out.", "Wood, stone, and the heart of something that never whispered."],
	"redbeat": ["Louder, Louder", "heartwood wolffang embercap", 35, 24, "fire", "A rhythm with its sleeves rolled up. You and everyone near you hit a good deal harder while it lasts.", "Wood, a tooth and a flame. Clap along."],
	"bluebeat": ["Steady, Steady", "heartwood ironroot dewbell", 35, 24, "water", "The other rhythm, the one with its feet apart. You and everyone near you take a third less harm while it lasts.", "Wood, iron and cold water, in that order, for as long as it takes."],
	"lullbeat": ["The Slow Song", "heartwood honeycomb paradisebloom", 50, 28, "light", "Seven soft beats, and everyone near you is a little better after each. The last one takes away whatever else was wrong.", "Wood, honey, and a flower from a warm place. Everybody knows the words."],
	"halfbeat": ["Half Time", "heartwood clocksnail toadspittle", 50, 22, "time", "You play slower and slower. So does everyone who can hear it.", "Wood, a snail with a clock, and something that sticks to your boots."],
	"autobeat": ["It Plays Itself", "heartwood jestercap fireflies", 45, 28, "arcane", "A drum hangs over your shoulder and gets on with it. Every beat goes looking for somebody. Your hands are free.", "Wood, a silly hat, and a few small lights that know the tune."],
	"fever": ["Drumroll, Please", "heartwood emberleaf salamander", 40, 10, "fire", "Hold, and do not stop. Every beat flies where you look, faster and faster, until the drum catches fire. The last one is the loud one.", "Wood, and two things that burn. Stay on the beat."],
	"ridedragon": ["A Seat on the Old Flame", "dragonscale antler skyfeather", 80, 60, "fire", "A dragon lands, and lets you climb on. Space and Ctrl for up and down, right mouse for fire, E to get off.", "A scale, something to hold on to, and a feather for the way up."],
	"ridewolf": ["Moon Runner", "wolffang antler moonflower", 35, 30, "ice", "A white wolf as tall as a horse. Shift to run, right mouse to bite.", "A fang, something to hold on to, and the moon."],
	"ridetoad": ["The Boss of the Pond", "toadspittle antler gloopjelly", 40, 30, "poison", "Hold: the longer your hand stays on the ground, the more important the toad. Let go too soon and you get what you deserve. Each has its own way with the right mouse button.", "A toad's best, something to hold on to, and plenty of jelly."],
	"ridecloud": ["Only for the Pure of Heart", "cloudpuff goldleaf antler", 30, 30, "wind", "A little golden cloud. It goes very fast and asks no questions.", "A cloud, a little gold, and something to hold on to."],
}

## legendary scrolls each of them takes in a match, 1 unless it says otherwise. Measured on a wizard running about at
## fifteen paces: how many health bars it takes in nine seconds, how long it holds them, and how hard it is to get away
const PRICE := {
	"blackhole": 4, "shrine": 4, "bees": 4, "timestop": 4,
	"thunder": 3, "starfall": 3, "below": 3, "zeus": 3, "furnace": 3, "supernova": 3, "moon": 3,
	"finale": 2, "poultry": 2, "cheese": 2, "volcano": 2, "giant": 2, "gravflip": 2, "kame": 2, "golem": 2, "tornado": 2, "swords": 2,
	"tidebind": 2, "meteor": 2, "dragon": 2, "tsunami": 2, "nuke": 2, "awaken": 2, "punch": 2, "hollow": 2, "cutter": 2, "cleave": 2,
	"dance": 2, "poly": 2, "clones": 2, "swapworld": 2, "phoenix": 2,
	"galick": 2, "manyme": 2, "kirin": 4, "thunderwyrm": 2, "birdblade": 2, "mirroreye": 3, "redmoon": 4, "crows": 2, "emberflowers": 2, "sandstream": 2, "sandshell": 2, "sandsea": 3, "ridesnake": 3, "rideslug": 3, "creation": 4, "bladehill": 4, "blackvow": 3, "thornspear": 3, "petals": 2, "swallow": 2,
	"domain": 4, "everyone": 4, "oneaday": 4, "skyfist": 4, "moonmake": 3, "promise": 3, "finalflash": 3, "windstar": 3, "fly": 3, "golden": 5, "fourarms": 3, "ridedragon": 3, "giantself": 3,
	"quake": 3, "blackfire": 3, "bindsight": 3, "room": 3, "scales": 2, "hellblaze": 2, "judge": 2, "lightrain": 2, "spears": 2, "bigbang": 2, "tribeam": 3, "drill": 2, "saw": 2, "spiral": 2,
	"greatball": 2, "repulse": 2, "sandgrip": 2, "gates": 2, "lapse": 2, "reversal": 2, "blackflash": 2, "hounds": 2, "wheel": 2, "elephant": 2, "gatling": 2, "oni": 2, "firefist": 2,
	"bigdon": 2, "fever": 2, "autobeat": 2, "halfbeat": 2,
	"conqueror": 2, "crescent": 2, "treasury": 2, "riverwyrm": 2, "cometstream": 2, "oneline": 2, "bloodline": 2, "ridecloud": 3, "giantleap": 2, "colossus": 4, "overdue": 2, "barge": 2, "walkoff": 2, "caseclosed": 3, "goingup": 2, "partinggift": 2, "comehere": 2, "fullsteam": 3,
}


func price(id: String) -> int:
	return PRICE.get(id, 1)


## Drinking a brew: the soul gives the main effect, the shape gives a strange side effect.
var BUFF := {
	"fire": ["Hotblood", "spells deal +50% damage"], "water": ["Riverheart", "half your mana at once, and the rest pours back"], "ice": ["Coldskin", "attackers freeze"], "storm": ["Overcharge", "spells recharge twice as fast"], "earth": ["Stoneskin", "take half damage"],
	"wind": ["Lightfoot", "run faster, jump higher"], "nature": ["Greenblood", "steady healing"], "light": ["Sunlit", "big heal, glow in the dark"], "shadow": ["Unseen", "foes lose sight of you"], "arcane": ["Brilliance", "spells cost half"],
	"poison": ["Venomblood", "everything near you sickens"], "metal": ["Knightly", "a shield that soaks damage"], "blood": ["Bloodlust", "damage heals you"], "void": ["Featherfall", "low gravity"], "time": ["Second Wind", "the world runs slower than you"],
}
var SIDE := {
	"bolt": "sneeze bolts at foes", "barrage": "burp missiles", "beam": "laser eyes", "nova": "explode when hurt", "wall": "grow thick skin", "rain": "carry a private raincloud", "orbit": "orbiting orbs", "familiar": "a tiny helper", "vortex": "pull loot from far away",
	"trap": "leave runes behind you", "wave": "walk on water", "blade": "spinning blades", "bomb": "explosive landings", "fangs": "spikes when you land", "serpent": "a pet stream of magic", "dash": "extra jumps",
}


func combos() -> int:
	return EL.size() * EL.size() * FORM.size() * TW.size() * TW.size()


func el_color(el: String) -> Color:
	return EL[el].mid


func fuse_name(a: String, b: String) -> String:
	if a == b:
		return "Pure " + EL[a].n
	var k := a + "+" + b if a < b else b + "+" + a
	return FUSE.get(k, EL[a].adj[0] + " " + EL[b].n)


func find_leg(rec: Array) -> String:
	for id in LEG:
		var ok := true
		for w in LEG[id][1].split(" "):
			if not rec.has(w):
				ok = false
				break
		if ok:
			return id
	return ""


## sandbox: build a spell straight from its parts by finding an ingredient that carries each one
func from_parts(el: String, form: String, tw: String, el2 := "", tw2 := "", potion := false) -> Dictionary:
	var pick := func(ix: int, v: String) -> String:
		for i in ING:
			if ING[i][ix] == v:
				return i
		return "embercap"
	var rec := [pick.call(3, el), pick.call(4, form), pick.call(5, tw)]
	if el2 != "" or tw2 != "":
		rec.append(pick.call(3, el2 if el2 != "" else el))
	if tw2 != "":
		rec.append(pick.call(5, tw2))
	return brew(rec, potion, true)


func leg_spell(id: String) -> Dictionary:
	return brew(Array(LEG[id][1].split(" ")))


## rec = [soul, shape, twist, fuse?, twist2?] ingredient ids. Any order of anything makes *something*.
func brew(rec: Array, potion := false, plain := false) -> Dictionary:
	var sd := hash("|".join(PackedStringArray(rec)) + ("p" if potion else "s"))
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var leg := "" if potion or plain else find_leg(rec)
	if leg != "":
		var L: Array = LEG[leg]
		return {"id": "L" + leg, "leg": leg, "name": L[0], "el": L[4], "el2": "", "form": "", "tw": [], "mana": L[2], "cd": L[3], "dmg": 60, "rar": 5 if L[2] >= 70 else 4, "desc": L[5], "rec": rec, "seed": sd, "pot": false, "size": 1.0}
	var el: String = ING[rec[0]][3]
	var form: String = ING[rec[1]][4]
	var tw := []
	if rec.size() > 2:
		tw.append(ING[rec[2]][5])
	var el2 := ""
	if rec.size() > 3:
		el2 = ING[rec[3]][3]
	if rec.size() > 4 and not tw.has(ING[rec[4]][5]):
		tw.append(ING[rec[4]][5])
	var score := 0
	for i in rec:
		score += int(ING[i][1])
	var rar := clampi(int(score * .42 + (rec.size() - 3) * .55 + rng.randf() * .7), 0, 5)
	var F: Dictionary = FORM[form]
	var pw := 1.0 + rar * .16 + (.2 if el2 != "" else 0.0) + (.35 if el2 == el else 0.0)
	var s := {"leg": "", "el": el, "el2": el2, "form": form, "tw": tw, "rar": rar, "rec": rec, "seed": sd, "pot": potion, "dmg": F.dmg * pw * rng.randf_range(.92, 1.12), "mana": F.mana * (1.0 + rar * .05) * rng.randf_range(.9, 1.1), "cd": F.cd, "size": rng.randf_range(.92, 1.15)}
	if "swift" in tw:
		s.mana *= .65; s.cd *= .55; s.dmg *= .85
	if "giant" in tw:
		s.size *= 1.75; s.dmg *= 1.35; s.mana *= 1.3; s.cd *= 1.25
	if "twin" in tw or "echo" in tw:
		s.dmg *= .75
	if el == "blood":
		s.mana *= .5
	s["id"] = "%s-%s-%s-%s%s" % [el, el2, form, "_".join(PackedStringArray(tw)), "P" if potion else ""]
	var en: String = fuse_name(el, el2) if el2 != "" else EL[el].adj[rng.randi() % 4]
	if potion:
		s.name = "%s %s of %s" % [["Tonic", "Draught", "Elixir", "Cordial", "Fizz", "Syrup"][rng.randi() % 6], ["", "Special", "Reserve", "No. %d" % (rng.randi() % 90 + 9)][rng.randi() % 4], BUFF[el][0]]
		s.name = s.name.replace("  ", " ")
		s.desc = "%s; %s%s." % [BUFF[el][1].capitalize() if false else BUFF[el][1], SIDE[form], (", and " + BUFF[el2][1]) if el2 != "" and el2 != el else ""]
		s.desc = s.desc[0].to_upper() + s.desc.substr(1)
	else:
		var noun: String = F.n[rng.randi() % 3]
		if tw.size() == 0:
			s.name = "%s %s" % [en, noun]
		elif tw.size() == 1:
			s.name = "%s %s %s" % [TW[tw[0]].n, en, noun] if rng.randf() < .55 else "%s %s of %s" % [en, noun, TW[tw[0]].of]
		else:
			s.name = "%s %s %s of %s" % [TW[tw[0]].n, en, noun, TW[tw[1]].of]
		var bits := []
		for t in tw:
			bits.append(TW[t].s)
		s.desc = "%s: %s%s. It %s." % [(EL[el].n if el2 == "" else fuse_name(el, el2)), F.s, "", " and ".join(PackedStringArray(bits))]
	return s


func saga(id: String) -> String:
	for k in SAGA:
		if id in SAGA[k]:
			return k
	return "Wildbrew's Own"
