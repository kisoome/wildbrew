# Wildbrew

A cel-shaded spellcrafting game for Godot 4.8. Gather ingredients, brew them into spells and potions, and tear up the landscape with the results.

## Download

**[Download the newest version](https://github.com/kisoome/wildbrew/releases/latest/download/Wildbrew.zip)** (Windows). Unzip the whole folder and double-click `Wildbrew.exe`. Nothing else to install. To update, download it again and replace the old folder; your save is kept.

To run it from the source instead, install Godot Engine from Steam (free) and double-click `Play.bat`.

## Controls

| Key | Action |
| --- | --- |
| WASD, mouse | Move, look |
| Space / Shift | Jump / sprint |
| Left mouse | Cast (hold for beams, bending and the biggest spells, then let go) |
| Right mouse | Staff swing, restores mana |
| 1 to 8, wheel | Pick a spell |
| Q / R | Drink potion / next potion |
| E | Pick, catch, talk, trade, open |
| C | Cauldron |
| Tab or B | Spell book |
| M or J | Map and journal (click a place you have found to travel there) |
| Enter | Chat with your friend (Enter sends, Esc cancels) |
| H | Hide the HUD |
| Esc | Pause, or close a panel |

While flying, Space goes up and Ctrl goes down.

## The world

Ingredients grow where they live: flowers in meadows, coral on shores, crystals in rock. Small animals can be caught; bigger ones and monsters drop what they carry. The wizards of Thistledown, and a few people further out, hand out quests. They also defend the village.

Fire and lightning set grass, trees and houses alight, and it spreads. Water and ice put it out. Long falls hurt unless you brew something to soften them.

### The adventure

Four sleeping bosses hold the seals on the Last Door, north of the Fallen Keep: one each in Rootwood, the Frostcrown, the Singing Dunes and the Hollowbog. Break all four, open the door, and deal with what comes out. The corner of the screen counts the seals, and the journal (M) says where to look. The game carries on afterwards, and beaten bosses come back after a few days if you want a rematch.

### Travelling merchants

Four traders move around the land and show up as green marks on the compass when they are near.

- **Dromedary Joss** walks the southern roads with a camel and a wagon, and sells rare ingredients.
- **Madame Quill** rides a very large tortoise through the west, and sells legendary recipes.
- **Captain Pomme** flies a balloon, and sells potions and rides to places you have not found.
- **Hush** sets up a stall somewhere different each night, and also buys ingredients.

The Wardrobe, on the title and pause screens, changes how you look. Pause also has separate volumes for sounds, music and nature.

## Crafting

Throw three ingredients in the cauldron. The first sets the element, the second the shape, the third the twist. Cleansing the four blighted hearts unlocks two more slots: one fuses in a second element, the other adds a second twist.

Some trios make one of 61 legendary spells, in any order.

## Sandbox

Choose Sandbox on the title screen. Everything is unlocked and mana is free. The Rules at the top of the workbench switch damage, infinite mana, cooldowns, friendly fire and monsters on or off, and set health and how hard duels hit. `Preset: duel` sets up a fair fight; `Preset: free play` puts it back.

| Key | Action |
| --- | --- |
| X | Workbench: pick any element, fusion, shape, twists or legendary, spawn enemies, reset the land |
| N | Random spell |
| [ and ] | Step backward or forward through every spell |

## Playing with a friend

Two players, joined directly over Radmin VPN or a home network. Both need the same version of this folder.

1. Join the same Radmin network.
2. One of you picks **Play with a friend** on the title screen, then a game under Host. You can also open a game you are already in, from Pause.
3. The other picks **Play with a friend**, types the host's Radmin address (it starts with 26) and presses Join.

If Windows asks whether Godot may use the network, the host has to allow it. The game uses UDP port 24680.

You share the world, the creatures and the damage you do to both. Each of you keeps your own bag, spell book, gold and quests, and the guest's are saved to their own adventure. Friendly fire is always on in the adventure. Losing to your friend costs no gold. The game does not pause while a friend is there.

## Saving

Spells, ingredients and progress are saved. Damage to the land is not: the world is whole again when you load. The sandbox is never saved.

## Folders

- `scripts/`: game code. `data.gd` holds every element, shape, twist, ingredient and legendary.
- `shaders/`: the cel-shaded look and the spell effects.
- `models/`, `icons/`, `sfx/`: assets made for this game.
- `tools/`: the Python scripts that generated them.

## Checks

Run Godot with `--headless --path . -- --selftest part=base`. Other parts: `misc`, `forms0` to `forms3`, `legends0` to `legends2`, `new0` to `new6`, `live0` to `live4`. Each is independent.

For two players, start `part=neth_story port=24700` and `part=netc_story port=24700` side by side. Other pairs: `saga`, `sandbox`, `legends0` to `legends5`.
