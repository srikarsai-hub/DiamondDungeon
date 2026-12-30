# Diamond Dungeon

A first-person 3D dungeon game made with Godot 4 and GDScript. Collect all 10 diamonds, then find the exit.

## Features

- Two-level dungeon built from a text file
- 10 diamonds placed at random reachable spots each new game
- Lava, spikes, pitfalls, ladders and stairs
- Gamble portals that can move you closer to your target, or farther away
- 10 lives
- Minimap, distance fog, start and pause menus
- Autosave and Continue
- Music, sound effects and random jump scares

## Controls

| Key | Action |
|---|---|
| W A S D | Move |
| Left / Right arrows | Turn |
| Up / Down arrows | Look up and down |
| Space | Jump |
| W / S on a ladder | Climb up and down |
| Esc | Pause and save |

## Running from source

1. Install [Godot 4](https://godotengine.org) (developed on 4.8).
2. Clone this repository.
3. In Godot, click **Import** and select `project.godot`.
4. Press **F5**.

## Project files

| File | Purpose |
|---|---|
| `main.tscn` | Main scene |
| `player.gd` | Movement and sounds |
| `dungeon.gd` | Builds the dungeon from the map |
| `game.gd` | Diamonds, exit and portals |
| `ui.gd` | Menus, lives, saving, fog and minimap |
| `map.txt` | Dungeon layout |
| `assets/` | Textures, sounds and font |

## Editing the map

Each character in `map.txt` is one tile. A line starting with `UPPER` (or `---`) begins the upper level.

| Symbol | Tile |
|---|---|
| `#` | Wall |
| `.` | Floor |
| `P` | Player start |
| `O` | Hole |
| `L` | Lava |
| `S` | Spikes |
| `H` | Ladder |
| `>` `<` `^` `v` | Stairs (three in a row) |

Some holes and lava tiles are removed at load time to keep gaps jumpable.

## Exporting

When exporting, add `map.txt` to **Resources → Filters to export non-resource files**, or the dungeon will be empty.

## Credits

Add the sources and licences of your textures, sounds and font here.
