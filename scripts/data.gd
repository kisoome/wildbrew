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

## The hand-made ones. Three ingredients, any order. col = [hot, mid, edge]
var LEG := {
	"nuke": ["Little Sun", "embercap golemcore starshard", 95, 30, "fire", "Hold, and a spark over your hand becomes a second sun. Let go, and it goes where you look.", "Fire's cap, a stone heart, and something that fell from the sky."],
	"raise": ["Grave Chorus", "oldbone nightshade wraithsilk", 55, 14, "shadow", "The dead climb out and sing for you.", "Bone, dark berry, and the cloth of a ghost."],
	"fly": ["Skyborne", "skyfeather cloudpuff impwing", 40, 20, "wind", "Wings of light. Hold jump to climb.", "Feather, cloud and wing. The ground is optional."],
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
	"moon": ["Moonfall", "mooncheese starshard voidpearl", 100, 40, "light", "Pulls the actual moon out of the sky. It grows back.", "Cheese of the moon, a star, and enough gravity."],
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
	"sparrow": ["A Thousand Sparrows", "stormquartz foxtuft skyfeather", 35, 4, "storm", "A fistful of screaming lightning, and a very fast run at somebody.", "Storm in the hand, fox in the feet, birds in the ears."],
	"punch": ["One Serious Punch", "tusk golemcore honeycomb", 90, 25, "earth", "Hold to wind up. Just the one. It opens the clouds.", "Tusk, stone heart, and a decent breakfast."],
	"flurry": ["Star Fists", "goldleaf oldamber wolffang", 50, 9, "metal", "Far too many fists for one person. Works beautifully while time is stopped.", "Gold knuckles, borrowed time, and bad temper."],
	"furnace": ["Open the Furnace", "embercap emberleaf salamander", 70, 14, "fire", "Hold to draw a bow made of fire. Aim at something you never want to see again, and let go.", "Three things that burn, bent into a bow."],
	"feather": ["Soft Landing", "skyfeather cloudpuff mothdust", 20, 6, "wind", "Fall like a feather for a while. Hold jump to glide.", "Three things that have never once landed badly."],
}

## legendary scrolls each of them takes in a match, 1 unless it says otherwise. Measured on a wizard running about at
## fifteen paces: how many health bars it takes in nine seconds, how long it holds them, and how hard it is to get away
const PRICE := {
	"blackhole": 4, "shrine": 4, "bees": 4, "timestop": 4,
	"thunder": 3, "starfall": 3, "below": 3, "zeus": 3, "furnace": 3, "supernova": 3, "moon": 3,
	"finale": 2, "poultry": 2, "cheese": 2, "volcano": 2, "giant": 2, "gravflip": 2, "kame": 2, "golem": 2, "tornado": 2, "swords": 2,
	"tidebind": 2, "meteor": 2, "dragon": 2, "tsunami": 2, "nuke": 2, "awaken": 2, "punch": 2, "hollow": 2, "cutter": 2, "cleave": 2,
	"dance": 2, "poly": 2, "clones": 2, "swapworld": 2, "phoenix": 2,
}


func price(id: String) -> int:
	return PRICE.get(id, 1)


## Drinking a brew: the soul gives the main effect, the shape gives a strange side effect.
var BUFF := {
	"fire": ["Hotblood", "spells deal +50% damage"], "water": ["Riverheart", "mana pours back"], "ice": ["Coldskin", "attackers freeze"], "storm": ["Overcharge", "spells recharge twice as fast"], "earth": ["Stoneskin", "take half damage"],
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
