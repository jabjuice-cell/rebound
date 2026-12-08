# Level creation guide for ChatGPT

How to build playable levels for Rebound. You have **creative freedom** over layout, theme, obstacles, secrets and order. Only the "Must" list is fixed. The list of levels is in [BIOMES.md](BIOMES.md).

## Must
1. Every level can be finished, and an automated test proves it.
2. Gaps and heights come from `data/rules/physics.json` (through `Rules.physics`). Don't change that file, or the player's controls, to make a level work.
3. Jelly, felt, glass, thin threads and hazards look and act the same as everywhere else.
4. The way forward is always visible. No blind jumps. Places to stand are plain; decoration is on sides and backdrops.
5. Every death is the player's own mistake, and the restart is close by.
6. No copied names, art or levels from other games.
7. Existing levels keep passing their tests.

## Read first
- `CLAUDE.md`: project rules and tests.
- `scripts/world/board_sewing_box.gd`: **the worked example**, a whole level with its test.
- `scripts/world/board_base.gd`: what every level shares (sections, deaths, tokens, checks).
- `scripts/world/level_builder.gd`: every building block.
- `scripts/world/craft_materials.gd`: materials.
- `design/13-crafts.md`: the tools.

## What the player can do
| Move | Number |
|---|---|
| Run | 8 m/s |
| Jump | 2.2 m up, 5.1 m across on the flat |
| Double jump | about 1.8 m more height |
| Marble (hold RT / Shift) | rolls up to 14 m/s (Knit: 80% of that) |
| Charge launch (Marble, hold B / Q) | 12-22 m/s |
| Jelly | bounces the Marble 6-9 m high |
| Pin swing | hang from a pin and fling across; 9 m gap in Board 1 |
| Sticky tape | bridges gaps up to 12 m |
| Scissors | cut dotted paper doors |
| Paint brush | turns a primed pad into jelly |
| Blink (B on foot) | through thin threads and bullets |

These are copies for planning. The code must read the real values. Feel for difficulty, as a share of the longest possible jump: **up to 60%** easy, **60-80%** normal, **80-90%** hard, never above 90%.

Spare buttons are locked unless the player has the checker piece, so don't need them for a route.

## Stages: precise obstacle courses
- **5-7 sections**, each 10-30 seconds. Each section start is a checkpoint.
- Build up one idea: **show** it safely, **test** it, **twist** it, then **finish** with it at full difficulty.
- One hard thing at a time, with a short rest between hard bits.
- Don't repeat an obstacle twice in a row. Vary the direction: up, down, round, across.
- One landmark in sight to aim for.
- 10-20 **pips** per section along the best line, and **3 secret tokens** off the main route. Each secret has a clue you can spot.
- Difficulty rises from stage 1 to the finale, and from biome 1 to biome 5.
- **Finale:** 7-9 sections, mixing all the biome's ideas on one giant landmark.

## Biome levels use the level engine (read `design/15-level-engine.md`)
Biome stages are JSON in `scripts/world/biomes/<biome>/level_NN_name.json`. You only author the **anchors**; the planner builds the rest of each section (stairs, long jumps, zigzags, drops, tightropes, hazard hops, curves, forks) with a rising, deterministic difficulty curve.
- Per section: `title`, `hint` and `steps` as before: `[turn, rise, gap_factor, mode, width]`. Only `mode` (and `width` for special modes) matter now. Give a section **1-3 special-mode steps** (walk, cut, tape, swing, thread, paint, charge, roll_down, duck, scarf) and pad them with `"jump"` steps (or `"roll"` for Marble sections). The number of steps sets the section length (about 10).
- Use `"layout"` (ring, spiral, switchback, harbour, roofs, market, zigzag, forest, ascent, descent, islands, ridge) as a hint for the path's bias; the path wanders, so don't rely on exact angles. `"round": true` favours round pads.
- Thread sections must keep their blink geometry; the planner runs them along -Z.
- Do not tune gaps or pad sizes per step: numbers come from `data/rules/design.json` -> `course`.
- Course ramps by level number: biome 1 easiest to biome 5 hardest. Keep the level number in the file name.
- Always re-run `--autotest-level N`. The route bot must finish every section, all three secrets and the continuous run with `failed=0`.

## Hubs: open exploring
- A compact open area, about 80-120 m across, with no set route. The landmark shows from everywhere.
- **5 doors**, each in its own mini-scene previewing that stage. Use `b.board_door(pos, level_number, title, self)`.
- 5 or more secrets: high places, hidden nooks, optional tricky jumps.
- Falling puts the player back close to where they fell from, not at the far side. Coming back from a stage puts them at that stage's door.
- A door back to the Move Lab and one to the next biome's hub, once it exists.
- **Only add a door when its level exists.** A door to a missing level crashes the game.

## Building blocks (`b` is the LevelBuilder)
The course runs towards **-Z**. Units are metres. `top` is the height you stand at.

| Want | Use |
|---|---|
| Platform, block, slope | `plat`, `block`, `box`, `ramp`, `oriented_box` |
| Jelly / no-bounce felt | `plat(..., LevelBuilder.JELLY, ["jelly"])` / `plat(..., LevelBuilder.FELT, ["felt"])` |
| Surface that takes pins | add the group `"soft"` |
| Spikes | `hazard` |
| Threads to blink through | `bars` |
| Breakable glass | `glass` |
| Fixed swing pins | `pivot_pin`, `overhead_pin` |
| Tightrope, curved marble track | `tightrope`, `trough` |
| Paper door, paper flap | `paper_wall`, `paper_flap` |
| Crate to pull, plank to drop | `felt_crate`, `droppable_panel` |
| Paint pad, tape | `paint_pad`, `tape_dispenser` |
| Bullets | `rook_turret` |
| Rewards | `pip`, `token` |
| Camera help | `camera_zone` |
| End of level | `finish` |

New obstacle types (moving platforms, folding pages, spinning beads) are welcome. They must move by physics ticks (not frame time or randomness), and reset when the player dies: join the group `"resettable"` and have a `reset()` function.

## Set up once, before the first level
Don't copy Board 1's code 30 times. Make shared pieces first:
- `scripts/world/biomes/biome_level.gd`, extending `BoardBase`: pips, finish card (its button returns to the biome's **hub**), HUD status, and the test loop from Board 1.
- `scripts/world/biomes/biome_hub.gd`, extending `BoardBase`: doors, return spots, fall recovery.
- `scripts/world/biomes/biome_scenery.gd`: loads a place's wall, sky, top and side textures from `art/biomes/`, sets its light and sky, and places its props and landmark. `LevelBuilder.embroidery_backdrop` and `sky_band` show how; they only read from `art/textures/Embroidery/`, so write your own versions. `b.environment()` always makes the same daytime sky, so change that level's sky and sun after `setup_world()`.

Props can be flat cut-outs from the prop sheets in the distance. Near the player, build them from simple 3D shapes with the craft materials. The landmark must be real 3D, since players run on or around it.

## Adding a level
1. Script: `scripts/world/biomes/<biome>/level_11_crane_peaks.gd`. Scene: `scenes/levels/level_11_crane_peaks.tscn` (copy `board_01_sewing_box.tscn`, point it at your script; leave out any `uid`).
2. Add it to **both** `BOARDS` and `LEVEL_NAMES` in `board_base.gd`. It then shows in the debug menu (F2). Make that list scroll when it gets long.
3. Add its door to the hub.

Numbers: Paper Skies 10-15, Bead Reef 20-25, Lantern Quilt 30-35, Woolly Winter 40-45, Paintbox Falls 50-55. The first number is the hub.

## Testing
Run from `C:\GameDesign\rebound` in PowerShell:

```powershell
# after adding any picture, sound or new class
C:\GameDesign\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
# test one level
C:\GameDesign\Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --autotest-level 11
# play it
C:\GameDesign\Godot_v4.7.2-stable_win64.exe --path . -- --board 11
```

- `--autotest-level N` opens level N. The level starts its own test when it sees `"--autotest-level"` in `OS.get_cmdline_user_args()`, as Board 1 does.
- The test plays each section with `ScriptedInputSource` from that section's start, and each token route. It uses `check()` on real results: arrived, standing, no deaths. Hubs: check every door can be reached and points at a real level.
- Never weaken a check, teleport past an obstacle or skip a section to get a pass. Fix the level.
- Pass = `AUTOTEST DONE ... failed=0` and no script errors. The one "resources still in use at exit" line is harmless.
- Board 1's `--only 3` (one section) and `--trace` (print position) make timing the inputs much easier. Keep them in the shared version.
- **Look at it too.** Save frames with `--write-movie <folder>\f.png --fixed-fps 30 --quit-after 120` (without `--headless`). Check the path is clear, nothing blocks the camera, and it matches the concept art.
- After each biome, also run `--autotest-board`, `--autotest` and `--autotest-debug`.

## Saving your work
- Work in `C:\GameDesign\rebound` on `main`. After each level passes: pull, commit, push.
- Commit only files you made or changed. Leave `art/samples/` alone. Never force-push, reset or delete other people's work.
- If pushing isn't possible, commit and carry on.
- The repo is public: no private details in any file.
- Note the level in `design/chatgpt/PROGRESS.md`: its idea, its test result, anything to improve.

## Quick quality check
- Would you know where to go with the signs hidden?
- Does it feel different from the last level within five seconds?
- Is there one moment worth telling a friend about?
- Could you get a little faster every time you play it?
