# Diamond Dungeon

A first-person 3D dungeon game made with Godot 4 and GDScript. Collect all 10 diamonds, then find the exit to escape.

## Download

Get the Windows version from the [Releases page](../../releases/latest) and run the `.exe`.

If Windows shows a protection warning, click **More info → Run anyway**.

## Features

- A two-level dungeon
- 10 diamonds in random places each new game
- Lava, spikes, pitfalls, ladders and stairs
- Gamble portals that can move you closer to your target, or farther away
- 10 lives
- Minimap and distance fog
- Autosave with Continue option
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

1. Install [Godot 4](https://godotengine.org) (made with 4.8).
2. Download or clone this repository.
3. In Godot, click **Import** and select `project.godot`.
4. Press **F5**.

## Project structure

| File | Purpose |
|---|---|
| `main.tscn` | Main scene |
| `player.gd` | Movement and sounds |
| `dungeon.gd` | Builds the dungeon from the map |
| `game.gd` | Diamonds, exit and portals |
| `ui.gd` | Menus, lives, saving, fog and minimap |
| `map.txt` | Dungeon layout |
| `assets/` | Textures and sounds |

## Making your own map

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

## Credits

Textures and sounds belong to their original creators.
