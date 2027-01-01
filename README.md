# Diamond Dungeon
 
A first-person 3D dungeon game made with Godot 4 and GDScript. Collect all 10 diamonds, reach the exit ring, and try not to get caught.
 
## Download
 
Get the Windows version from the [Releases page](../../releases/latest) and run the `.exe`.
If Windows shows a protection warning, click **More info → Run anyway**.
 
## Features
 
- Quick Dungeon, two-level Big Dungeon, or load your own map file
- 10 diamonds in random places, and an exit that opens once you have them all
- Lava, spikes, pitfalls, ladders and stairs
- A monster that arrives after your 3rd diamond and hunts you
- Chests with potions, plus an inventory
- Gamble portals that can move you closer to your target, or farther away
- Random blackouts
- Score, time target and high scores
- 10 lives, autosave and Continue
- Minimap, fog, mouse look and a WASTED death screen
 
## Controls
 
| Key | Action |
|---|---|
| W A S D | Move |
| Mouse or arrow keys | Look around |
| Space | Jump |
| W / S on a ladder | Climb up and down |
| E | Open a chest |
| I | Inventory |
| 1 – 5 | Drink a potion |
| Esc | Pause and save |
 
## Potions
 
| Key | Potion | Effect |
|---|---|---|
| 1 | Night Vision | Cancels blackouts for 30 seconds |
| 2 | Speed | Move faster for 15 seconds |
| 3 | Feather | Jump higher and fall slower for 20 seconds |
| 4 | Mystery | A random potion effect, or a 25% chance to lose a life |
| 5 | Life | One extra life (rare) |
 
## Surviving the monster
 
It roars when it spots you, so run. It is slightly slower than you and cannot use ladders or stairs. Break its line of sight to lose it.
 
## Scoring
 
`lives left × 500 + seconds under the target time × 2`
 
The target depends on the length of the route through that dungeon.
 
## Running from source
 
1. Install [Godot 4](https://godotengine.org) (made with 4.8).
2. Download or clone this repository.
3. In Godot, click **Import** and select `project.godot`.
4. Press **F5**.
 
The monster model and potion textures are in `assets/`. All rights belong to their original owners.
 
## Making your own map
 
Each character is one tile. A line starting with `UPPER` (or `---`) begins the upper level.
 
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
 
Textures, sounds and models belong to their original creators.
 
