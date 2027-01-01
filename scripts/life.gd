extends Node
## Who lives where: animals, villagers, camps, and the things people ask you to do.

# [kind, fewest, most, how common, 0 any time / 1 day / 2 night]
const HERD := {
	"meadow": [["horse", 3, 6, 4, 0], ["deer", 2, 3, 3, 0], ["rabbit", 2, 4, 4, 0], ["bird", 3, 6, 4, 1], ["fox", 1, 1, 2, 0], ["sheep", 3, 6, 5, 0], ["butterfly", 4, 8, 6, 1], ["fireflies", 2, 3, 5, 2], ["tortoise", 1, 1, 1, 0]],
	"forest": [["bear", 1, 2, 3, 0], ["deer", 1, 3, 4, 0], ["fox", 1, 2, 2, 0], ["bird", 2, 5, 4, 1], ["boar", 1, 2, 3, 0], ["rabbit", 1, 3, 2, 0], ["butterfly", 3, 6, 3, 1], ["fireflies", 2, 4, 6, 2], ["tortoise", 1, 1, 1, 0]],
	"autumn": [["bear", 1, 1, 2, 0], ["horse", 2, 5, 2, 0], ["fox", 1, 2, 4, 0], ["deer", 2, 3, 3, 0], ["bird", 3, 5, 3, 1], ["boar", 1, 3, 3, 0], ["sheep", 2, 5, 2, 0], ["butterfly", 3, 6, 3, 1], ["moth", 2, 3, 2, 2]],
	"peaks": [["icebear", 1, 2, 3, 0], ["goat", 2, 5, 4, 0], ["rabbit", 2, 4, 2, 0], ["deer", 1, 2, 2, 0], ["bird", 2, 4, 2, 1], ["penguin", 4, 8, 6, 0], ["ram", 1, 2, 3, 0]],
	"volcano": [["lizard", 1, 3, 3, 0]], "canyon": [["goat", 2, 5, 4, 0], ["horse", 3, 6, 2, 0], ["lizard", 1, 3, 4, 0], ["bird", 2, 4, 2, 1], ["ram", 1, 3, 2, 0], ["camel", 1, 3, 2, 0]],
	"lake": [["frog", 1, 3, 3, 0], ["crab", 2, 4, 4, 0], ["heron", 2, 5, 5, 0], ["bird", 3, 6, 2, 1], ["butterfly", 3, 6, 2, 1], ["fireflies", 2, 3, 3, 2]],
	"swamp": [["frog", 2, 5, 5, 0], ["heron", 1, 3, 3, 0], ["moth", 2, 4, 2, 0], ["fireflies", 2, 5, 6, 2]],
	"desert": [["lizard", 1, 3, 4, 0], ["camel", 2, 5, 5, 0], ["bird", 2, 3, 1, 1]],
	"jungle": [["monkey", 3, 6, 6, 0], ["elephant", 1, 3, 3, 0], ["bird", 3, 7, 5, 1], ["frog", 1, 3, 3, 0], ["boar", 1, 2, 2, 0], ["butterfly", 4, 9, 6, 1], ["moth", 2, 5, 2, 2], ["lizard", 1, 2, 1, 0], ["fireflies", 2, 4, 4, 2]],
}
const PLACES := {"highward": "Highward, the Walled Capital", "ward_n1": "Northwatch", "ward_e1": "Eastholm", "ward_s1": "Southfall, the Broken Town", "ward_w1": "Westmere", "ward_n2": "Alderwick", "ward_e2": "Karrow", "ward_s2": "Trothe", "ward_w2": "Brackwater", "ward_n3": "Crownhill", "ward_e3": "Silverford", "ward_s3": "Kingsgate", "ward_w3": "Oldmint", "wardport": "Wardholm Landing", "ruinkeep": "The Keep Before the Walls", "lookhill": "The Hill With One Tree", "woodcamp": "The Woodcutters' Camp", "saltpans": "The Salt Pans", "home": "Your hut", "village": "Thistledown", "capital": "Highmere, the Capital", "harbour": "Highmere Harbour", "amberfield": "Amberfield", "mossbeck": "Mossbeck", "frosthollow": "Frosthollow", "oasis": "Palmwell", "mill": "The old mill", "castle": "Fallen Keep", "grove": "The Grove", "peak": "Crown of Frost", "mesa": "High Mesa", "bog": "Deep Bog", "temple": "Ruined Temple", "pyramid": "Sunken Pyramid", "camp1": "Hill Camp", "camp2": "West Camp", "camp3": "Mountain Camp", "camp4": "Dune Camp", "hermit": "Hermit's Rock", "jungleruin": "Vine Temple", "circle": "The Old Circle", "igloos": "Snow Huts", "docks": "Mirrormere Docks", "stilts": "Stilt Village", "watch1": "East Watch", "watch2": "West Watch", "forge": "The Forge", "tree": "The Great Tree", "stable": "Long Grass Stable", "bazaar": "Redrock Bazaar", "abbey": "Mossfall Abbey", "aqueduct": "The Thirsty Aqueduct", "lighthouse": "The Lonely Light", "drakespine": "Drakespine", "windgate": "The Wind Gates", "shellcove": "Shell Cove", "tribe": "Tallroot", "capwell": "Capwell", "campfire5": "Halfway Fire", "campfire7": "Dune Fire", "elderstone": "The Elder Ring", "observatory": "The Frozen Observatory", "colossus": "The Sitting Giant", "sunkenhall": "The Drowned Hall", "arena": "The Ring of Oaths", "lastdoor": "The Last Door", "nest": "The Weathercock's Nest", "kitchen": "The Boiled-Over Kitchen", "candles": "The Candle Wood", "theatre": "The Empty Stage", "wreck": "The Marigold's Berth", "stopped": "The Stopped Hour",
	"inn_west": "The Hollow Drum Inn", "inn_south": "The Salted Boar Inn", "inn_north": "The Last Blanket Inn", "inn_east": "The Crooked Antler Inn", "inn_dune": "The Patch of Shade Inn", "saltmarrow": "Saltmarrow", "windwhistle": "Windwhistle", "snailhead": "The Snail's End",
	"maze_snow": "The Cold Cellar", "maze_sand": "The Potters' Maze", "maze_isle": "The Hedge at Sea", "battlefield": "The Field of Rust", "springs": "The Quiet Spring", "springs2": "The Brave Spring", "springs3": "The Kind Spring", "bones1": "The Cold Table", "bones2": "The Table Nobody Cleared",
	"sky1": "The Lark's Kettle", "sky2": "The Kestrel's Kettle", "sky3": "The Heron's Kettle", "sky4": "The Falcon's Kettle", "sky5": "The Gull's Kettle", "sky6": "The Owl's Kettle", "sky7": "The Raven's Kettle", "sky8": "The Eagle's Kettle", "sky9": "The Vulture's Kettle", "sky10": "The Stork's Kettle",
	"outpost1": "Broken Shield Outpost", "outpost2": "Fernwall Outpost", "outpost3": "Mudgate Outpost", "castaway": "The Castaway's Camp", "frostisle": "The Cold Isle", "emberisle": "The Burning Isle", "cathedral": "The Roofless Cathedral",
	"mine": "The Dry Mine", "icecave": "The Blue Cave", "lavatube": "The Old Fire Road", "crypt": "The Quiet Crypt", "serpents": "The Serpents' Den", "tomb": "The Nameless Tomb"}

# id: [name, where, magic, look, chatter]
const FOLK := {
	"moss": ["Elder Moss", "village", "light", {"skin": 1, "hair": 1, "hairc": 4, "robe": 7, "cape": 8, "scarf": 9, "hat": 1, "hatc": 1, "beard": 2, "eye": 1}, ["The village stands because we take turns standing in front of it.", "I taught at the Academy once. They expelled me too. Lovely soup, terrible paperwork.", "Your mushrooms are on fire again, dear. I think."]],
	"pippa": ["Pippa Thistle", "village", "nature", {"skin": 2, "hair": 1, "hairc": 5, "robe": 3, "cape": 4, "scarf": 7, "hat": 3, "hatc": 8, "eye": 3}, ["Every flower wants to be picked. Some of them just bite first.", "If it glows, dry it. If it hums, dry it further away."]],
	"cog": ["Barnaby Cog", "village", "metal", {"skin": 3, "hair": 2, "hairc": 1, "robe": 11, "cape": 6, "scarf": 4, "hat": 5, "beard": 1, "specs": 1, "eye": 5}, ["I built that house twice. Then you visited.", "Iron remembers. Wood forgives. Thatch just burns."]],
	"wren": ["Wren Ashby", "village", "wind", {"skin": 4, "hair": 0, "hairc": 1, "robe": 9, "cape": 3, "scarf": 2, "hat": 4, "hatc": 11, "eye": 2}, ["Walk slowly near deer. Run near boars. Do not mix those up.", "Wolves come down from the Frostcrown when it's dark."]],
	"tamsin": ["Tamsin Reed", "village", "water", {"skin": 1, "hair": 4, "hairc": 7, "robe": 1, "cape": 0, "scarf": 7, "hat": 5, "specs": 1, "eye": 0}, ["The lake is deeper than it was yesterday. It does that.", "You can catch a fish with your bare hands. You just have to mean it."]],
	"fenn": ["Fenn Dusk", "village", "storm", {"skin": 7, "hair": 2, "hairc": 8, "robe": 6, "cape": 5, "scarf": 1, "hat": 2, "hatc": 10, "eye": 4}, ["I sleep in the day. The stars keep better hours.", "Thunder is only the sky clearing its throat."]],
	"nettle": ["Oda Nettle", "hermit", "arcane", {"skin": 5, "hair": 3, "hairc": 4, "robe": 4, "cape": 9, "scarf": 5, "hat": 4, "hatc": 7, "eye": 5}, ["I moved out here to be alone. Then the cacti started talking.", "Rocks are very patient. I admire that. I do not have it."]],
	"grizel": ["Grizel Ember", "forge", "fire", {"skin": 6, "hair": 4, "hairc": 5, "robe": 6, "cape": 2, "scarf": 4, "hat": 0, "hatc": 2, "eye": 6}, ["Mind the floor. It's lava in places.", "Cindermaw is not evil. Just territorial, and enormous, and on fire."]],
	"ulla": ["Ulla Frost", "igloos", "ice", {"skin": 1, "hair": 1, "hairc": 7, "robe": 1, "cape": 7, "scarf": 2, "hat": 1, "hatc": 0, "eye": 1}, ["Cold? This is the warm season.", "Never lick the crystals. Again."]],
	"marrow": ["Marrow Fen", "stilts", "poison", {"skin": 6, "hair": 0, "hairc": 9, "robe": 3, "cape": 10, "scarf": 3, "hat": 2, "hatc": 3, "eye": 3, "beard": 1}, ["The bog gives, the bog takes, the bog mostly takes boots.", "That sound? That's just the house, breathing."]],
	"pell": ["Old Pell", "docks", "water", {"skin": 4, "hair": 3, "hairc": 4, "robe": 1, "cape": 11, "scarf": 9, "hat": 4, "hatc": 9, "beard": 2, "eye": 2}, ["Caught one this big once. Let it go. It had a name.", "Boats are just houses that changed their minds."]],
	"jory": ["Jory Hale", "stable", "wind", {"skin": 3, "hair": 2, "hairc": 3, "robe": 3, "cape": 9, "scarf": 2, "hat": 4, "hatc": 11, "eye": 3}, ["Never stand behind a ram. Or in front of one. Beside is also bad.", "Joss's camel ate my hat. I have decided to respect it.", "If you see a wagon with a purple roof, wave. He gives discounts for waving. He doesn't, but wave."]],
	"zafira": ["Zafira Sandglass", "bazaar", "time", {"skin": 4, "hair": 1, "hairc": 1, "robe": 2, "cape": 4, "scarf": 7, "hat": 1, "hatc": 2, "eye": 5}, ["I sell hours. Slightly used.", "The dunes sing because something under them is humming along.", "You are early. Or I am. One of us will be on time tomorrow."]],
	"orla": ["Sister Orla", "abbey", "light", {"skin": 1, "hair": 4, "hairc": 4, "robe": 7, "cape": 7, "scarf": 9, "hat": 3, "hatc": 7, "specs": 1, "eye": 1}, ["The roof fell in, so we took up stargazing.", "A knight knelt down in the Ring of Oaths and nobody told him he could stop.", "The trees come to the evening service. They're very quiet. Lovely posture."]],
	"maren": ["Keeper Maren", "lighthouse", "water", {"skin": 5, "hair": 3, "hairc": 7, "robe": 1, "cape": 6, "scarf": 4, "hat": 4, "hatc": 1, "beard": 1, "eye": 0}, ["The light isn't for ships. There are no ships. It's for whatever is down there, so it knows we know.", "Eleven years alone. Well. Me and the gulls. Well. Alone.", "That whale goes over every day. I ring the bell. It has never once rung back."]],
	"ivo": ["Ivo Parallax", "windgate", "arcane", {"skin": 2, "hair": 0, "hairc": 2, "robe": 5, "cape": 1, "scarf": 7, "hat": 1, "hatc": 5, "specs": 1, "beard": 2, "eye": 4}, ["I had an observatory. Then winter moved in. Literally. He's twelve metres tall.", "The stars are only holes in the dark, and somebody is looking through one of them.", "Captain Pomme lands here when the wind is polite."]],
	"bess": ["Bess Barnacle", "shellcove", "metal", {"skin": 6, "hair": 3, "hairc": 5, "robe": 6, "cape": 2, "scarf": 2, "hat": 5, "eye": 6}, ["We're not smugglers. We're surprise importers.", "If a lantern in the bog blinks at you, it isn't a lantern.", "Hush was here last night. Bought a crate of nothing. Paid double."]],
	"ketu": ["Ketu Tallroot", "tribe", "nature", {"skin": 5, "hair": 4, "hairc": 9, "robe": 3, "cape": 4, "scarf": 3, "hat": 3, "hatc": 4, "eye": 3}, ["We don't live in the trees. The trees live with us. They pay rent in fruit.", "Step where the frogs step. Not on the frogs.", "Snapdragons only bite people who walk like food."]],
	"aldous": ["Aldous Crane", "capital", "light", {"skin": 2, "hair": 1, "hairc": 4, "robe": 7, "cape": 1, "scarf": 9, "hat": 1, "hatc": 7, "beard": 2, "eye": 1}, ["Welcome to Highmere. Please don't detonate anything built before last spring.", "The palace has four hundred windows. I have personally cleaned eleven.", "They say the queen can hear a spell being cast from two streets away. Everyone can. It's spells."]],
	"mirabel": ["Mirabel Quill", "cap1", "arcane", {"skin": 4, "hair": 4, "hairc": 1, "robe": 5, "cape": 4, "scarf": 7, "hat": 3, "hatc": 5, "specs": 1, "eye": 4}, ["Every street in this city is a circle. I've been late for nine years.", "I write down everything that explodes. I'm on volume six."]],
	"tobias": ["Tobias Crumb", "cap2", "fire", {"skin": 3, "hair": 2, "hairc": 3, "robe": 2, "cape": 9, "scarf": 4, "hat": 2, "hatc": 4, "eye": 3}, ["Fresh bread! Baked by magic! Slightly alive!", "Stand upwind of the oven if you're wearing a cape."]],
	"isolde": ["Isolde Vane", "cap3", "wind", {"skin": 1, "hair": 4, "hairc": 5, "robe": 9, "cape": 7, "scarf": 2, "hat": 5, "eye": 2}, ["The aqueduct finally has somewhere to go. We're all very proud of it.", "If you fly over the wall, wave. The guards get bored."]],
	"bram": ["Bram Oakhand", "cap4", "earth", {"skin": 6, "hair": 3, "hairc": 1, "robe": 11, "cape": 6, "scarf": 3, "hat": 4, "hatc": 9, "beard": 1, "eye": 5}, ["I laid these cobbles. All of them. Ask me about my knees.", "The wall's thick enough to stop an army. Wizards just come in through it."]],
	"salla": ["Salla Brine", "harbour", "water", {"skin": 5, "hair": 1, "hairc": 7, "robe": 1, "cape": 11, "scarf": 4, "hat": 4, "hatc": 1, "eye": 0}, ["Two ships in the harbour, and neither one leaks where you can see it.", "The gulls here are organised. Guard your lunch."]],
	"hetty": ["Hetty Gourd", "amberfield", "nature", {"skin": 2, "hair": 4, "hairc": 5, "robe": 6, "cape": 4, "scarf": 4, "hat": 3, "hatc": 4, "eye": 6}, ["The pumpkins grew this big by themselves. We're not asking questions.", "Leave the cow alone. She's the mayor."]],
	"osric": ["Osric Fernbeard", "mossbeck", "earth", {"skin": 3, "hair": 3, "hairc": 3, "robe": 3, "cape": 9, "scarf": 3, "hat": 2, "hatc": 3, "beard": 2, "eye": 3}, ["Bears? Lovely neighbours. Never knock, though.", "Moss on the roof keeps the rain out. Moss on the floor is just Tuesday."]],
	"signe": ["Signe Snowe", "frosthollow", "ice", {"skin": 1, "hair": 4, "hairc": 7, "robe": 1, "cape": 7, "scarf": 9, "hat": 1, "hatc": 7, "eye": 1}, ["The white bears look soft. That's how they get you.", "We light the big fire every evening. The goats come to complain about the smoke."]],
	"nadir": ["Nadir Palmwell", "oasis", "light", {"skin": 6, "hair": 2, "hairc": 1, "robe": 7, "cape": 5, "scarf": 7, "hat": 2, "hatc": 7, "beard": 1, "eye": 5}, ["The well has never run dry. We've stopped asking it how.", "White walls, blue domes. You can find us from the sky, or from thirst."]],
	"piet": ["Skipper Piet", "harbour", "water", {"skin": 4, "hair": 2, "hairc": 7, "robe": 1, "cape": 6, "scarf": 4, "hat": 4, "hatc": 1, "beard": 1, "eye": 0}, ["I sail to Wardholm and back. South, a day's rowing or a minute of my sailing.", "You'll see the walls before you see the land. Everyone stops talking when they do.", "They pay me well over there. Nobody else wants the job."]],
	"jonna": ["Skipper Jonna", "ward_pier", "water", {"skin": 2, "hair": 4, "hairc": 1, "robe": 9, "cape": 6, "scarf": 2, "hat": 4, "hatc": 11, "eye": 2}, ["Back to the mainland? I don't blame you.", "The big ones don't swim. That's the whole reason I live on a boat.", "If you hear slow footsteps, they aren't slow. They're just far apart."]],
	"ilka": ["Captain Ilka Varn", "ward_n1", "wind", {"skin": 1, "hair": 2, "hairc": 1, "robe": 3, "cape": 4, "scarf": 7, "hat": 0, "hatc": 3, "eye": 1}, ["Cut the back of the neck. Everything else grows back.", "The eyes buy you a few breaths. The heels buy you a few more.", "They doze at night. So do we, one at a time.", "If one has you in its hand, don't stop swinging."]],
	"oswin": ["Oswin Keel", "highward", "earth", {"skin": 3, "hair": 1, "hairc": 4, "robe": 7, "cape": 1, "scarf": 9, "hat": 1, "hatc": 7, "specs": 1, "beard": 2, "eye": 5}, ["Fifty metres high, ten thick, and nobody living knows who poured them.", "The third ring is for people with silver spoons. The first ring is for people with good legs.", "Southfall used to have the best bakery on the island."]],
	"button": ["Button", "capwell", "poison", {"skin": 1, "hair": 2, "hairc": 6, "robe": 8, "cape": 2, "scarf": 7, "hat": 2, "hatc": 2, "eye": 6}, ["My house is still growing. I'm getting a second bathroom in spring!", "Don't eat the walls. Everyone asks. Don't.", "Mother Murk used to come to tea. Then she ate the table. And tea."]],
}

# giver: [ {id, kind, what, need, gold, text, say, gives, at, story} ... ] in the order they are asked
const ASK := {
	"moss": [
		{"id": "m1", "kind": "camp", "what": "camp1", "need": 1, "gold": 60, "text": "Clear the monsters out of Hill Camp", "at": "camp1", "story": 1, "gives": "golemcore starshard", "say": "So you're the one with the unlicensed soup. Good, we need the noise. Monsters have settled at the old camp on the hill, and every night they come a little closer. Would you go and be loud at them?"},
		{"id": "m2", "kind": "cleanse", "what": "any", "need": 1, "gold": 120, "text": "Cleanse a blighted heart", "at": "grove", "story": 1, "gives": "voidpearl moonflower", "say": "The camp was only a symptom. There are four hearts of blight in this land, you'll have seen the pink light standing over them. Break one, and your cauldron will breathe easier. A fourth ingredient, I should think."},
		{"id": "m3", "kind": "brew", "what": "legend", "need": 1, "gold": 120, "text": "Brew a legendary spell", "story": 1, "hint": true, "gives": "clocksnail", "say": "Some recipes were never written down, because the people who found them were on fire at the time. Three ingredients in the right company. I'll tell you one. Brew any of them and show me the smoke."},
		{"id": "m4", "kind": "cleanse", "what": "any", "need": 3, "gold": 300, "text": "Cleanse the remaining hearts", "story": 1, "gives": "phoenixplume dragonscale", "say": "Three left. The peak, the mesa, the bog and the grove: you know which you've done. Take warm socks to at least one of them."},
		{"id": "m5", "kind": "boss", "what": "dragon", "need": 1, "gold": 600, "text": "Face Cindermaw on Mount Cinder", "at": "volcano", "story": 1, "gives": "phoenixplume phoenixplume starshard starshard", "say": "The hearts were feeding something. It lives in the mountain, it is very old, and now it is hungry. I'd come with you, but I have a cough."},
		{"id": "m6", "kind": "seal", "what": "any", "need": 4, "gold": 900, "text": "Break the four seals of the Last Door", "story": 1, "gives": "starshard starshard voidpearl", "say": "Now the real matter. The one who expelled you, Orrin Nocturne, founded the Academy, and one day he shut himself behind the Last Door so nothing would ever change again. Four terrors hold it closed: in the Elder Ring, the Frozen Observatory, under the Sitting Giant, and in the Drowned Hall. Any order. Bring lunch."},
		{"id": "m7", "kind": "boss", "what": "nocturne", "need": 1, "gold": 1500, "text": "Open the Last Door and face the First Headmaster", "at": "lastdoor", "story": 1, "gives": "phoenixplume starshard voidpearl", "say": "I heard it from here, you know. The door. It sits north of the Fallen Keep, with its lamps lit. He was my teacher, once. He isn't wicked, he is only very, very sure. Go and change his mind. Loudly."},
	],
	"pippa": [
		{"id": "p1", "kind": "gather", "what": "moonflower", "need": 3, "gold": 40, "text": "Pick 3 Moonflowers", "say": "Moonflowers! They like the dark of Rootwood and the edge of the lake. Three of them and I can finally sleep. Or stop sleeping. One of the two.", "gives": "honeycomb honeycomb"},
		{"id": "p2", "kind": "catch", "what": "frog", "need": 3, "gold": 50, "text": "Catch 3 Bog Hoppers", "at": "bog", "say": "I need three frogs. Alive, please, they do the talking. You'll find them in the Hollowbog and by the water. Creep up. They hear boots.", "gives": "nightshade pixiestool"},
		{"id": "p3", "kind": "gather", "what": "paradisebloom", "need": 2, "gold": 110, "text": "Find 2 Paradise Blooms in the Tanglewild", "at": "jungleruin", "say": "Far to the west the trees are as tall as towers, and there's a flower there that's never been drawn right. Bring me two. I have crayons.", "gives": "goldleaf goldleaf ghostlily", "hint": true},
	],
	"cog": [
		{"id": "c1", "kind": "gather", "what": "ironroot", "need": 3, "gold": 45, "text": "Pull up 3 Ironroots", "at": "mesa", "say": "Nails. I'm out of nails. Ironroot grows on the Rust Mesa, looks like a fist coming out of the ground. Three will do.", "gives": "ironroot rumblestone"},
		{"id": "c2", "kind": "slay", "what": "golem", "need": 2, "gold": 90, "text": "Take apart 2 golems", "say": "Somebody built the golems. Badly! They're all elbow. Take two apart and tell me how the knees work.", "gives": "golemcore"},
		{"id": "c3", "kind": "reach", "what": "forge", "need": 1, "gold": 120, "text": "Find the Forge beyond Mount Cinder", "at": "forge", "say": "My sister Grizel runs a forge on the far side of the volcano. Hasn't written in a year. Would you see if she's all right? She'll pretend she doesn't know me.", "gives": "magmabloom oldamber"},
	],
	"wren": [
		{"id": "w1", "kind": "slay", "what": "wolf", "need": 3, "gold": 70, "text": "Drive off 3 Frostwolves", "at": "peak", "say": "The wolves are getting bold. Up in the Frostcrown they hunt in threes. Fire frightens them, and it does worse than that if you aim it.", "gives": "wolffang frostfern"},
		{"id": "w2", "kind": "friend", "what": "any", "need": 1, "gold": 120, "text": "Befriend a creature with magic", "say": "There's a spell that makes wild things trust you. An eye to look at them, honey to sweeten them, and something sticky so it lasts. I've never got it right. You might.", "hint_id": "mind", "gives": "honeycomb gloopjelly wanderingeye"},
		{"id": "w3", "kind": "reach", "what": "igloos", "need": 1, "gold": 130, "text": "Visit the Snow Huts in the north", "at": "igloos", "say": "Past the last peak there are people living in snow, on purpose. Go and see. Bring a scarf. You have a scarf. Good.", "gives": "cloudpuff cloudpuff skyfeather"},
	],
	"tamsin": [
		{"id": "t1", "kind": "catch", "what": "fish", "need": 3, "gold": 55, "text": "Catch 3 Silverfins", "at": "docks", "say": "Three silverfins from Mirrormere, please. Wade in slowly, or stun them with a bit of lightning and look innocent.", "gives": "tidecoral dewbell dewbell"},
		{"id": "t2", "kind": "gather", "what": "tidecoral", "need": 3, "gold": 60, "text": "Collect 3 Tidecoral", "at": "docks", "say": "The coral by the shore sings at night. I'd like to learn the song. Three pieces should be a chord.", "gives": "clocksnail"},
		{"id": "t3", "kind": "brew", "what": "water", "need": 2, "gold": 80, "text": "Brew 2 new water spells", "say": "Water does what it's asked, if it's asked nicely. Brew me two new water spells. I want to see if you ask nicely.", "hint_id": "tidebind", "gives": "tidecoral moonflower"},
	],
	"fenn": [
		{"id": "f1", "kind": "catch", "what": "fireflies", "need": 3, "gold": 50, "text": "Catch 3 jars of fireflies at night", "say": "My lamp is out, and I refuse to use a candle, candles are smug. After dark the meadow is full of fireflies. Three jars.", "gives": "stormquartz"},
		{"id": "f2", "kind": "slay", "what": "wraith", "need": 3, "gold": 80, "text": "Send 3 Wraiths back to sleep", "say": "The wraiths walk when the sky is dark. They were wizards once, I think. Be quick with them. It's kinder.", "gives": "wraithsilk"},
		{"id": "f3", "kind": "reach", "what": "circle", "need": 1, "gold": 110, "text": "Stand in the Old Circle", "at": "circle", "say": "North-west, in the trees, there is a ring of stones older than the sky it was built for. Stand in the middle and tell me what you hear.", "hint_id": "starfall", "gives": "starshard moonflower stormquartz"},
	],
	"nettle": [
		{"id": "n1", "kind": "wake", "what": "any", "need": 1, "gold": 150, "text": "Bring something lifeless to life", "say": "I've been alone with this rock for nine years and it has never once answered me. There's a brew for that. Living wood, a shed antler, and an eye. Wake something up. Anything. Say hello from me.", "hint_id": "awaken", "gives": "heartwood antler wanderingeye"},
		{"id": "n2", "kind": "slay", "what": "scorpion", "need": 4, "gold": 90, "text": "Clear out 4 Dune Scorpions", "say": "They get in my hat. Four of them. Different four every time. Ice, that's what they hate.", "gives": "desertrose stinger"},
	],
	"grizel": [
		{"id": "g1", "kind": "catch", "what": "lizard", "need": 2, "gold": 90, "text": "Catch 2 Coal Salamanders", "say": "Barnaby who? Fine. If you're staying, make yourself useful: the forge has gone cold. Salamanders sleep in the hot sand and the red rocks. Two of them and she'll light.", "gives": "magmabloom embercap embercap"},
		{"id": "g2", "kind": "element", "what": "fire", "need": 12, "gold": 120, "text": "Finish 12 creatures with fire", "say": "You want to learn fire? Then burn things. Twelve of them. Not my things.", "hint_id": "breath", "gives": "dragonscale"},
	],
	"ulla": [
		{"id": "u1", "kind": "gather", "what": "frostfern", "need": 4, "gold": 70, "text": "Pick 4 Frostferns", "say": "You climbed all this way! Sit. No, not there, that's the soup. I need four frostferns for the soup.", "gives": "frostfern stormquartz"},
		{"id": "u2", "kind": "element", "what": "ice", "need": 10, "gold": 110, "text": "Finish 10 creatures with ice", "say": "Cold is a craft. Ten creatures, cleanly frozen, and I'll tell you about the longest winter there ever was.", "hint_id": "iceage", "gives": "wraithsilk frostfern"},
	],
	"marrow": [
		{"id": "a1", "kind": "slay", "what": "skeleton", "need": 6, "gold": 80, "text": "Put 6 Rattlebones to rest", "say": "Folk don't stay buried here. It's the damp. Six of them are walking about without so much as a sorry.", "gives": "oldbone oldbone nightshade"},
		{"id": "a2", "kind": "gather", "what": "ghostlily", "need": 2, "gold": 100, "text": "Gather 2 Ghost Lilies", "at": "bog", "say": "Ghost lilies. They only grow where somebody forgot something. Two, if you please, and don't sniff them.", "hint_id": "raise", "gives": "voidpearl"},
	],
	"pell": [
		{"id": "o1", "kind": "catch", "what": "crab", "need": 3, "gold": 60, "text": "Catch 3 Sidesteppers", "say": "Crabs have been at my nets. Catch three along the shore and give them a talking-to. They run sideways, so you should too.", "gives": "tidecoral clocksnail"},
		{"id": "o2", "kind": "slay", "what": "boar", "need": 3, "gold": 80, "text": "Deal with 3 Bristlebacks", "say": "Boars ate the boat. Not the food on the boat. The boat. Rootwood's full of them. Three fewer would be neighbourly.", "gives": "tusk tusk"},
	],
	"jory": [
		{"id": "j1", "kind": "slay", "what": "grub", "need": 5, "gold": 60, "text": "Chase off 5 Snagglers", "say": "Snagglers have been at the feed again. Little green fellows, big sticks, no manners. Five fewer and the horses might come back. We had horses.", "gives": "tusk rumblestone"},
		{"id": "j2", "kind": "slay", "what": "ram", "need": 2, "gold": 110, "text": "Bring down 2 Thunder Rams", "at": "mesa", "say": "The rams up on the mesa have learned lightning, and now they're unbearable. Two of them. Stay out of the straight line between it and anywhere.", "hint_id": "zeus", "gives": "stormquartz stormquartz cloudpuff"},
	],
	"zafira": [
		{"id": "z1", "kind": "slay", "what": "shark", "need": 3, "gold": 100, "text": "Hunt 3 Dune Sharks", "say": "There are fins in my desert. I did not order fins. Three of them, please. Let them jump, then argue.", "gives": "desertrose desertrose tusk"},
		{"id": "z2", "kind": "slay", "what": "sentry", "need": 2, "gold": 160, "text": "Switch off 2 Runekeepers", "at": "mesa", "say": "The old machines on the red cliffs are still guarding a gate that fell down before my grandmother was born. When the light on you stops moving, you should start.", "hint_id": "timestop", "gives": "clocksnail clocksnail goldleaf"},
	],
	"orla": [
		{"id": "r1", "kind": "gather", "what": "moonflower", "need": 3, "gold": 60, "text": "Bring 3 Moonflowers to the abbey", "say": "We leave moonflowers for the ones who don't come back. Three would do. They like the dark.", "gives": "sunpetal honeycomb"},
		{"id": "r2", "kind": "boss", "what": "vesper", "need": 1, "gold": 400, "text": "Relieve Sir Vesper in the Ring of Oaths", "at": "arena", "say": "There's a knight in the Ring of Oaths, east of here. He swore to kneel until his king returned, and the king didn't. He will not let you pass kindly. Please tell him he can stop.", "hint_id": "cutter", "gives": "goldleaf goldleaf starshard"},
	],
	"maren": [
		{"id": "k1", "kind": "slay", "what": "lurker", "need": 3, "gold": 110, "text": "Put out 3 Lantern Maws", "at": "docks", "say": "Something in the shallows has been copying my light. Badly. Three of them. Hit them while the mouth is open, that's most of the time.", "gives": "tidecoral voidpearl"},
		{"id": "k2", "kind": "catch", "what": "fish", "need": 5, "gold": 90, "text": "Catch 5 Silverfins", "say": "I'd like fish for supper. I'd like five, because I'd like it to be a party. You could stay.", "gives": "silverfin tidecoral dewbell"},
	],
	"ivo": [
		{"id": "i1", "kind": "slay", "what": "sprite", "need": 4, "gold": 100, "text": "Shatter 4 Frost Sprites", "at": "peak", "say": "Before the big one there were small ones. Frost Sprites, at the windows, laughing. Four, if you're passing the Frostcrown.", "gives": "frostfern cloudpuff"},
		{"id": "i2", "kind": "boss", "what": "hoar", "need": 1, "gold": 500, "text": "Take the Frozen Observatory back from Old Hoar", "at": "observatory", "say": "His name is Old Hoar, and he's asleep against my telescope. Two hundred years of notes under there. If he wakes, and he will, keep moving. Fire is good. More fire is better.", "hint_id": "supernova", "gives": "starshard starshard"},
	],
	"bess": [
		{"id": "b1", "kind": "slay", "what": "snapper", "need": 3, "gold": 80, "text": "Prune 3 Snapdragons", "say": "Lost two barrels to a flower last week. A flower! Teeth like a bear trap. Prune three for me and we'll call it trade.", "gives": "honeycomb nightshade paradisebloom"},
		{"id": "b2", "kind": "element", "what": "metal", "need": 8, "gold": 120, "text": "Finish 8 creatures with metal", "say": "Steel's an honest sort of magic. Goes in, comes out. Show me eight.", "hint_id": "flurry", "gives": "ironroot ironroot goldleaf"},
	],
	"ketu": [
		{"id": "e1", "kind": "slay", "what": "weaver", "need": 4, "gold": 90, "text": "Clear 4 Moss Weavers from the trees", "say": "The weavers have hung their beds across our bridges. We ask nicely every night. Now we ask you.", "gives": "wraithsilk oldamber"},
		{"id": "e2", "kind": "slay", "what": "troll", "need": 1, "gold": 140, "text": "Wake a Moss Troll up, then put it down", "say": "A hill moved in Rootwood. Hills should not. It carries a log and has opinions. Go and disagree with it.", "hint_id": "punch", "gives": "heartwood heartwood oakheart"},
	],
	"button": [
		{"id": "u7", "kind": "gather", "what": "pixiestool", "need": 5, "gold": 50, "text": "Pick 5 Pixiestools for Button", "say": "I'm building a shed! I need five pixiestools, the spotty ones. If they giggle they're ripe.", "gives": "pixiestool jestercap"},
		{"id": "u8", "kind": "boss", "what": "murk", "need": 1, "gold": 500, "text": "Ask Mother Murk to leave the Drowned Hall", "at": "sunkenhall", "say": "Mother Murk got big. Too big for tea. She sits in the Drowned Hall and the whole bog goes down when she breathes in. She used to be nice! Mostly she used to be small.", "hint_id": "blackhole", "gives": "voidpearl ghostlily"},
	],
}
var folk := {}           # id -> creature
var crickets = null
var crowd = null         # everybody else who lives here (crowd.gd)
var back := {}           # id -> when they are on their feet again
var gone := {}           # id -> where and when. Killed by one of you
const FAR_OFF := 260.0
var partner = null       # who you are talking to
var wt := 1.0
var pt := 0.0
var camp_up := {}        # camp index -> its monsters


func who(id: String) -> Array:
	return FOLK[id]


func begin() -> void:
	if crowd == null:
		crowd = load("res://scripts/crowd.gd").new()
		add_child(crowd)
		crickets = load("res://scripts/crickets.gd").new()
		add_child(crickets)
	crowd.reset()
	crickets.reset()
	folk.clear()
	back.clear()
	gone.clear()
	camp_up.clear()
	if G.net.client:   # the host's villagers come over by themselves
		return
	for id in FOLK:
		_place(id)
	if not G.test:
		for i in 14:
			_herd(true)


func _place(id: String) -> void:
	var F: Array = FOLK[id]
	var at: Vector3 = G.world.spots[F[1]]
	var i: int = FOLK.keys().find(id)
	var p := at + Vector3(sin(i * 1.05), 0, cos(i * 1.05)) * (11.0 if F[1] == "village" else 5.0)
	if id == "moss":
		p = G.world.spots["wizards"]
	for k in 12:   # not inside a wall
		var q: Vector3 = G.world.push_out(p, .7)
		if _clear(q):
			p = q
			break
		p = at + Vector3(sin(i + k), 0, cos(i + k)) * (5.0 + k * .7)
	p = G.terrain.at(p)
	if gone_wrong(p):
		p = good_spot(p)
	var c: Node3D = G.main.spawn("wizard", p, {"team": 1})
	c.post = p
	c.el = F[2]
	c.nm = F[0]
	c.set_meta("id", id)
	c.dress_up(F[3])
	folk[id] = c


## nobody should come back at the bottom of a hole
func gone_wrong(p: Vector3) -> bool:
	return G.terrain.dug_at(p) > .8 or p.y < .3 or G.terrain.normal(p.x, p.z).y < .8


func _clear(p: Vector3) -> bool:
	var a: Vector3 = G.terrain.at(p)
	if a.y < .2:
		return false
	var rq := PhysicsRayQueryParameters3D.create(a + Vector3(0, 30, 0), a + Vector3(0, .6, 0), 1)
	return get_viewport().world_3d.direct_space_state.intersect_ray(rq).is_empty()


func folk_down(c) -> void:
	var id: String = c.get_meta("id", "")
	if id == "":
		return
	if c.by != -1 and not G.net.client:
		crowd.harm(c, c.by, c.deed)
	if c.kind == "local":
		crowd.down(c)
		return
	folk.erase(id)
	G.main.saga.men.erase(id)
	if partner == c:
		partner = null
		if G.ui.open == "talk":
			G.ui.close()
	if c.by == -1:      # monsters only knock them over
		back[id] = G.now + 25.0
		G.ui.toast(c.nm + " needs a sit-down", Color("ffc8a0"))
	else:               # one of you did it
		gone[id] = {"p": c.anchor if c.kind == "trader" else c.post, "t": G.now}
		G.ui.toast(c.nm + " is dead", Color("ff9a8a"))


## somebody the story, or your shopping, cannot do without
func dear(id: String) -> bool:
	return ASK.has(id) or not FOLK.has(id)


## level ground with nothing on it, under it or in it. The land may not look like it did
func good_spot(p: Vector3, wide := 1.2) -> Vector3:
	var T = G.terrain
	for fresh in [true, false]:      # first where nobody has been digging
		for k in 220:
			var q: Vector3 = p + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * sqrt(float(k)) * 2.6
			if absf(q.x) > 4060 or q.z < -4060 or q.z > 8150:
				continue
			q.y = T.h(q.x, q.z)
			if q.y < .7 or T.pond(q.x, q.z) > q.y - .1 or T.lava.level(q.x, q.z) > q.y - .5 or T.roofed(q):
				continue
			var flat := true
			for i in 6:
				var w: Vector3 = q + Vector3(sin(i * TAU / 6), 0, cos(i * TAU / 6)) * wide
				if absf(T.h(w.x, w.z) - q.y) > .42 * wide:
					flat = false
			if not flat or fresh and T.dug_at(q) > .8:
				continue
			if k > 0 and (G.world.push_out(q, wide + .3).distance_to(q) > .05 or not _clear(q)):
				continue
			return q
	return p


## Mogwort's table is put up again, where there is something to put it on
func put_up_stand() -> void:
	var W = G.world
	if W.stand.on and W.stand.k == "stall" and G.terrain.h(W.stand.p.x, W.stand.p.z) > W.stand.p.y - .6:
		return
	var q := good_spot(W.stand0.p, 2.0)
	if W.stand.on:
		W.vanish(W.stand)
	if q.distance_to(W.stand0.p) < .5:
		G.net.op(1, "regrow_id", [W.stand0.id, false])
		W.stand = W.stand0
	else:
		var to: Vector3 = W.spots["village"] - q
		W.stand = W.add_prop("stall", q, 1.1, atan2(to.x, to.z) if W.spots.has("village") else W.stand0.ry, true)


func revive(id: String, show := false) -> void:
	var at_: Vector3 = gone[id].p if gone.has(id) else Vector3.ZERO
	gone.erase(id)
	if FOLK.has(id):
		_place(id)
	else:
		var S = G.main.saga
		if id == "mog":
			put_up_stand()
		else:
			if S.sellers.has(id):
				S.sellers[id].cart = 160.0
		S.hire(id)
	if show:
		var c = folk[id] if FOLK.has(id) else G.main.saga.men[id]
		G.fx.puffs(c.global_position + Vector3(0, 1, 0), 1, "time", 10, .7)


## Unmake the Hour: people come back with their houses. Monsters and animals do not
func all_back() -> void:
	if G.net.client:
		return
	var W = G.world
	if not is_same(W.stand, W.stand0):
		if W.stand.on:
			W.vanish(W.stand)
		W.stand["gone"] = true
		W.stand = W.stand0
	crowd.all_back()
	crickets.gone.clear()
	for id in back:
		gone[id] = {"p": Vector3.ZERO, "t": 0.0}
	back.clear()
	for id in gone.keys():
		revive(id, true)
	for id in G.main.saga.sellers:
		G.main.saga.sellers[id].cart = 160.0


## once everybody is a long way off, the ones that matter turn out to be fine after all
func _returns() -> void:
	for id in gone.keys():
		var q: Dictionary = gone[id]
		if dear(id) and G.now - q.t > 45.0:
			var at_: Vector3 = q.p if FOLK.has(id) or id == "mog" else G.main.saga.where(id)
			if G.net.gap(at_) > FAR_OFF:
				revive(id)
	var W = G.world
	if not gone.has("mog") and not W.stand.is_empty() and not W.stand.on and G.net.gap(W.stand.p) > FAR_OFF:
		put_up_stand()


# ------------------------------------------------------------ every moment
func tick(dt: float) -> void:
	crowd.tick(dt)
	if G.net.client:
		pt -= dt
		if pt < 0:
			pt = .5
			_places()
		return
	for id in back.keys():
		if back[id] < G.now:
			back.erase(id)
			gone[id] = {"p": Vector3.ZERO, "t": 0.0}
			revive(id, true)
	pt -= dt
	if pt < 0:
		pt = .5
		_places()
		_camps()
		_returns()
	wt -= dt
	if wt < 0:
		wt = 1.1
		if not G.test:
			_cull()
			_herd(false)
			_farms()


## the country belongs to ten kettles. Whose is this? (chart.gdshader, bent, has to say the same)
func kettle_of(p: Vector3) -> int:
	var x := p.x + 120.0 * (sin(p.z / 310.0 + 1.0) + .5 * sin(p.z / 137.0 + p.x / 190.0))
	var z := p.z + 120.0 * (sin(p.x / 290.0 + 2.0) + .5 * sin(p.x / 121.0 - p.z / 170.0))
	var best := 1
	var d := 1e12
	for i in range(1, 11):
		var q: Vector3 = G.world.spots["sky%d" % i]
		var e := (q.x - x) * (q.x - x) + (q.z - z) * (q.z - z)
		if e < d:
			d = e
			best = i
	return best


func lit(i: int) -> bool:
	return G.sandbox or G.places.has("topsky%d" % i)


## is this part of the map clear of steam?
func charted(p: Vector3) -> bool:
	return lit(kettle_of(p))


func _places() -> void:
	var p: Vector3 = G.player.global_position
	for q in G.world.wells:      # a warm spring
		if Vector2(q.x - p.x, q.z - p.z).length() < 9.0 and absf(q.y - p.y) < 5.0 and G.player.hp < G.max_hp():
			G.player.heal(G.max_hp() * .05)
	for i in range(1, 11):       # from the top of a lookout you can see the land around it: that goes on the map
		var n := "sky%d" % i
		var q: Vector3 = G.world.spots[n]
		if not G.places.has("top" + n) and p.y > q.y + 42.0 and Vector2(q.x - p.x, q.z - p.z).length() < 9.0:
			G.places["top" + n] = true
			G.ui.blown[i] = 0.0
			var k := 0
			for m in PLACES:
				if G.world.spots.has(m) and not G.places.has(m) and kettle_of(G.world.spots[m]) == i:
					k += 1
			G.ui.banner(PLACES[n], "The land around it is on your map now, and %d new places" % k if not G.sandbox else "You can see everything from here", Color("ffd38a"))
			Sfx.ui("discover", -2)
			G.add_xp(80)
			# the kettle boils over, and blows the fog off the map
			var t_ := q + Vector3(0, 48.0, 0)
			Sfx.at("kettle", t_, 4)
			for j in 6:
				get_tree().create_timer(j * .22).timeout.connect(func(): G.fx.puffs(t_ + Vector3(0, 1.0 + j * 1.5, 0), 1.2 + j * .7, "light", 9, 2.2, Color(1, 1, 1), 2.6, -1.0))
			for j in 3:
				get_tree().create_timer(.3 + j * .35).timeout.connect(func(): G.fx.ring(q + Vector3(0, 44.6, 0), 14.0 + j * 16.0, "light", 1.1))
	for n in PLACES:
		if not G.places.has(n) and G.world.spots.has(n):
			var q: Vector3 = G.world.spots[n]
			if Vector2(q.x - p.x, q.z - p.z).length() < 34:
				G.places[n] = true
				if not G.sandbox:
					G.ui.toast("Found: " + PLACES[n], Color("ffe9a0"), "discover")
					G.add_xp(25)
		if G.places.has(n) and G.world.spots.has(n):
			for q in G.quests:
				if q.kind == "reach" and q.what == n and Vector2(G.world.spots[n].x - p.x, G.world.spots[n].z - p.z).length() < 34:
					G.quest_tick("reach", n)
					break


func _camps() -> void:
	if G.sandbox or not G.rules.mobs:
		return
	for i in G.world.camps.size():
		var cp: Dictionary = G.world.camps[i]
		var d: float = G.net.gap(cp.p)
		if camp_up.has(i):
			camp_up[i] = camp_up[i].filter(func(c): return is_instance_valid(c) and not c.dead)
			if camp_up[i].is_empty():
				camp_up.erase(i)
				camp_done(i, cp.p)
				G.net.tell("camp", [i, cp.p])
			elif d > 130:
				for c in camp_up[i]:
					G.creatures.erase(c)
					c.queue_free()
				camp_up.erase(i)
				cp.day = -1
		elif d < 62 and cp.day != G.day and (d > 46 or cp.day < 0):   # never around somebody who is standing in it
			cp.day = G.day
			camp_up[i] = []
			for k in 5:
				var q: Vector3 = cp.p + Vector3(sin(k * 1.26), 0, cos(k * 1.26)) * float(cp.get("r", 6.5))
				q = Vector3(q.x, G.terrain.under(q.x, q.z, cp.p.y + 1.0), q.z) if cp.has("in") else G.terrain.at(q)
				var c: Node3D = G.main.spawn(cp.k[k % cp.k.size()], q, {"elite": k == 0, "scale": cp.get("big", 1.0) if k == 0 else 1.0})
				c.keep = true
				camp_up[i].append(c)


func camp_done(i: int, at: Vector3) -> void:
	if G.player.global_position.distance_to(at) > 90:
		return
	G.ui.banner(G.world.camps[i].get("n", "Camp cleared"), "They left their chest behind", Color("a8ffb0"))
	Sfx.ui("discover", -4)
	G.add_xp(60)
	G.quest_tick("camp", "camp%d" % (i + 1))


func _cull() -> void:
	for c in G.creatures.duplicate():
		if c.team == 2 and c.d.has("wild") and G.net.gap(c.global_position) > 118 and not c.keep:
			if c.pen > 0:            # nobody killed it. It is there again when you come back
				for q in G.world.pens:
					q.get("on", []).erase(c)
			G.creatures.erase(c)
			c.queue_free()


## no two horses are the same
func coat(k: String) -> Color:
	match k:
		"horse": return [Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(.40, .30, .34, .75), Color(1.38, 1.32, 1.28, .85), Color(1.5, 1.05, .55, .6), Color(.95, .95, 1.1, .7)].pick_random()
		"cow": return [Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1.15, .68, .42, .7)].pick_random()
		"icebear": return Color(1.35, 1.38, 1.50, .88)
		"bear": return [Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(.45, .38, .45, .6)].pick_random()
	return Color(1, 1, 1, 0)


## streets are for people
func in_town(p: Vector3, wild := true) -> bool:
	if Vector2(p.x - G.world.city.x, p.z - G.world.city.z).length() < 116:
		return true
	for n in ["harbour", "amberfield", "mossbeck", "frosthollow", "oasis", "village"]:
		var q: Vector3 = G.world.spots[n]
		if Vector2(p.x - q.x, p.z - q.z).length() < (30.0 if wild else 48.0):
			return true
	return false


## cows and all the others who live behind a fence: there when you are near, and back in a few minutes if something ate them
func _farms() -> void:
	for q in G.world.pens:
		var on: Array = q.get("on", [])
		for c in on.duplicate():
			if not is_instance_valid(c) or c.dead:
				on.erase(c)
				if c == null or not is_instance_valid(c) or c.hp <= 0:
					q["wait"] = G.now + 240.0
		if on.size() > 0 or G.net.gap(q.p) > 105 or q.get("wait", 0.0) > G.now:
			q["on"] = on
			continue
		for i in q.k.size():
			var a: float = i * TAU / q.k.size()
			var c = G.main.spawn(q.k[i], G.terrain.at(q.p + Vector3(cos(a), 0, sin(a)) * q.r * .55), {"team": 2, "scale": randf_range(.94, 1.06) * (.66 if i == q.k.size() - 1 and i > 2 else 1.0), "tint": coat(q.k[i])})
			c.home = q.p
			c.pen = q.r
			on.append(c)
		q["on"] = on


func _herd(first: bool) -> void:
	var pl: Vector3 = G.net.folk().pick_random().global_position
	if pl.y > 900.0 or G.luna.on:
		return
	var n := 0
	for c in G.creatures:
		if c.team == 2 and c.d.has("wild") and c.pen == 0:
			n += 1
	if n > 26 + 10 * mini(3, G.net.pals.size()):
		return
	var a := randf() * TAU
	var p := pl + Vector3(cos(a), 0, sin(a)) * randf_range(24 if first else 46, 82)
	if absf(p.x) > 4080 or absf(p.z) > 4080:
		return
	var h: float = G.terrain.h(p.x, p.z)
	if h < -1.6:
		if n < 22:
			for i in randi_range(2, 4):
				var q: Vector3 = p + G.disc(4)
				if G.terrain.h(q.x, q.z) < -1.3:
					q.y = -.4
					G.main.spawn("fish", q, {"team": 2, "scale": randf_range(.8, 1.3)})
		return
	if h < .3 or G.terrain.normal(p.x, p.z).y < .74 or p.distance_to(Vector3(0, p.y, 0)) < 16:
		return
	if in_town(p):
		return
	var night: bool = G.main.is_night()
	var pool := []
	for q in HERD[G.terrain.biome_at(p.x, p.z)]:
		if q[4] == 0 or (q[4] == 2) == night:
			for i in q[3]:
				pool.append(q)
	if pool.is_empty():
		return
	var q: Array = pool.pick_random()
	var s := randf_range(.92, 1.1)
	var many := randi_range(q[1], q[2])
	for i in many:
		var at: Vector3 = G.terrain.at(p + G.disc(2.0 + q[2]))
		if at.y > .25:
			G.main.spawn(q[0], at, {"team": 2, "scale": s * (.72 if i > 1 and q[0] in ["deer", "boar", "rabbit", "sheep", "camel", "penguin", "ram", "horse", "goat", "bear", "icebear", "elephant"] and i >= many - 1 - many / 3 else 1.0), "tint": coat(q[0])})


func catch_it(c) -> void:
	var p: Vector3 = c.mid()
	G.net.tell("caught", [c.nid])
	G.creatures.erase(c)
	c.dead = true
	c.set_process(false)
	G.player.reach_t = .45
	Sfx.at("pluck", p, 0, .8)
	Sfx.ui("pickup", -5)
	G.fx.burst(p, "light", 16, 3, .2, .7, 2)
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "global_position", G.player.mid(), .18)
	tw.parallel().tween_property(c, "scale", Vector3.ONE * .1, .18)
	tw.tween_callback(c.queue_free)
	for i in c.d.drop:
		G.add_ing(i, 1)
	G.quest_tick("catch", c.kind)


# ------------------------------------------------------------ asking and promising
## the next thing this person wants, or null
func wish(id: String):
	for q in ASK.get(id, []):
		if not G.done.has(q.id):
			return q
	return null


func active(qid: String):
	for q in G.quests:
		if q.get("id", "") == qid:
			return q
	return null


func ready(id: String) -> bool:
	var q = wish(id)
	return q != null and active(q.id) == null


func talk(c) -> void:
	var id: String = c.get_meta("id", "")
	c.talk_t = 4.0
	partner = c
	var P = G.player   # step the camera aside so you can see who is speaking
	var to: Vector3 = c.global_position - P.global_position
	var y0: float = P.yaw
	var dy := wrapf(atan2(-to.x, -to.z) + .62 - y0, -PI, PI)
	var turn := func(v: float): P.yaw = y0 + dy * v
	create_tween().tween_method(turn, 0.0, 1.0, .45).set_trans(Tween.TRANS_SINE)
	Sfx.ui("page", -8)
	G.ui.talk(c, id)


func accept(id: String) -> void:
	var w = wish(id)
	if w == null or active(w.id) != null:
		return
	var q := {"id": w.id, "who": id, "kind": w.kind, "what": w.what, "need": w.need, "got": 0, "gold": w.gold, "text": w.text, "at": w.get("at", ""), "gives": w.get("gives", ""), "story": w.get("story", 0), "hint": false}
	G.quests.push_front(q)
	if w.has("hint_id") and not G.hints.has(w.hint_id):
		G.hints[w.hint_id] = true
		G.ui.toast("New rumour in your book: " + D.LEG[w.hint_id][0], Color("ff9ad0"))
	elif w.get("hint", false):
		G.give_hint()
	Sfx.ui("discover", -6)
	# some things may already have happened
	if w.kind == "cleanse" and w.id == "m4":
		q.got = clampi(G.hearts.size() - 1, 0, 3)
	elif w.kind == "cleanse" and G.hearts.size() > 0:
		q.got = 1
	elif w.kind == "boss" and G.hints.has("dragon"):
		q.got = 1
	elif w.kind == "brew" and w.what == "legend" and G.found.keys().any(func(k): return k.begins_with("L")):
		q.got = 1
	elif w.kind == "seal":
		q.got = G.main.saga.FOUR.filter(func(k): return G.seals.has(k)).size()
	elif w.kind == "boss" and G.seals.has(w.what):
		q.got = 1
	if q.got >= q.need:
		q.got -= 1
		G.quest_tick(w.kind, w.what)
	G.save()


func finish(q: Dictionary) -> void:
	if not q.has("id"):
		G.ui.toast("Bounty done: %s   +%d gold" % [q.text, q.gold], Color("ffd766"), "coin")
		return
	G.done[q.id] = true
	G.ui.quest_done(q)
	for i in q.gives.split(" ", false):
		G.add_ing(i)
	G.fx.levelup(G.player.global_position)


## where to go for a quest: a place, a camp, or whoever asked
func spot_of(q: Dictionary):
	var a: String = q.get("at", "")
	if q.kind == "cleanse":
		var best = null
		for h in G.world.hearts:
			if h.visible and (best == null or h.global_position.distance_to(G.player.global_position) < best.distance_to(G.player.global_position)):
				best = h.global_position
		return best
	if q.kind == "seal":
		var b_ = null
		for k in G.main.saga.FOUR:
			var at_: Vector3 = G.main.saga.lair(k)
			if not G.seals.has(k) and (b_ == null or at_.distance_to(G.player.global_position) < b_.distance_to(G.player.global_position)):
				b_ = at_
		return b_
	if a == "volcano":
		return Vector3(G.world.LAVA_P.x, 60, G.world.LAVA_P.y)
	return G.world.spots.get(a)