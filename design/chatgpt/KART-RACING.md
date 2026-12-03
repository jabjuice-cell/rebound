# Kart racing: instructions for ChatGPT

You are building kart racing for Rebound, a precise 3D platformer made of craft materials (Godot 4.7, code in `C:\GameDesign\rebound`). Races are how the player **travels from one biome to the next**.

**Build one track, then stop** so the user can play it. How driving feels can't be tested automatically, so don't build more tracks until the user says it's fun. Up to that point, don't pause for questions: pick the most fun option, note it in `KART-PROGRESS.md` (create it in this folder) and carry on.

## Read first
- `CLAUDE.md`: project rules and tests.
- [LEVEL-GUIDE.md](LEVEL-GUIDE.md): adding levels, testing and saving work. Its "Must", "Testing" and "Saving your work" parts apply here too.
- [BIOMES.md](BIOMES.md): the biomes, art style and art rules.
- `design/14-variety-modes.md`: where karts fit in the game.
- `scripts/world/board_base.gd` and `scripts/world/board_sewing_box.gd`: what levels share, and a worked example with its test.

## The idea (agreed with the user)
- **Cotton-reel karts** on tracks made from rulers and sticky tape. The road follows the red string on the designer's pinboard.
- **First trip:** a 1-2 minute race that opens the next place.
- **After that:** travel instantly, or replay the race for a best time.
- **Boost:** a perfect rebound off a wall.
- **Scenery** changes from the old biome to the new one as you drive.
- **Shortcuts** can lead to hidden bonus levels.
- **Never a blocker:** the race can be skipped after a few losses.

Everything below is a suggested starting point. Improve it if you find something more fun.

## Controls
| Action | Gamepad | Keyboard |
|---|---|---|
| Steer | Left stick | A / D |
| Go | RT | W |
| Brake, then reverse | LT | S |
| **Rebound tap** | A | Space |
| Drift (hold) | B | Q |
| Back to the track | Back | Backspace |

The existing `curl` action joins RT and LT together, so add new `kart_go` and `kart_brake` actions in `scripts/core/input_setup.gd`. Don't change the existing ones.

## Driving
- **Easy to drive, hard to master.** Full speed is comfortable on the main route. Rebounds and drifts are how you win.
- **Perfect rebound:** tap A within 0.15 s either side of hitting a wall. The kart kicks off the wall with a burst of speed, the **crack** sound (`audio/sfx/crack.wav`) and a flash. This is the Marble's timing, so read `marble.rebound.tap_window_before` and `tap_window_after` from `Rules.physics`.
- **Untapped wall hit:** a small bounce and some lost speed. Never a dead stop.
- **Drift:** tighter turning. Holding it longer gives a small boost on release.
- **Jelly** bounces the kart up and **felt** gives no rebound, the same as on foot.
- **Falling off:** back on the track, facing forwards, in under 0.25 s, with a small speed penalty.
- Suggested start: top speed 24 m/s, boosted 32 m/s, track 8-10 m wide. Tune from there.
- Put every driving number in a new `data/rules/kart.json`, loaded by `scripts/core/rules.gd` as `Rules.kart`. Don't change `physics.json`.

## Rivals
- Three rivals on the first track, each a different colour of reel with its own driving style.
- They follow the track's centre line with an offset, and they can be bumped.
- If they speed up or slow down to keep the race close, keep it slight. A good lap must always win.
- No random numbers: the same inputs must give the same race.
- No weapons or item boxes. The skill is in the rebounds. Don't copy any existing kart game's items, characters, tracks or names.

## The first track: Cotton Reel Run (level 60)
It runs from the Move Lab to Board 1, the Sewing Box, because both exist already.

- **Point to point**, not laps. About 75-90 seconds for a decent run.
- **Four parts:** show the rebound on a wide, safe bend; test it on a zigzag; twist it with a jump or a split route; finish with a fast run using everything.
- **Scenery:** starts as graph paper, rulers and pencils, ends as felt, thread and giant buttons.
- **One landmark** at the end, visible early: a giant sewing box.
- **Two shortcuts**, both visible and harder than the main route. One needs a perfect rebound.
- The road ahead is always readable. No blind drops.
- **Finishing:** a top-two place wins. Then show the place, time and best time, with buttons to continue to Board 1 or race again.
- **After 3 losses**, add a "Skip race" button. It opens Board 1 exactly as a win does.

## Building it
Suggested files:

| File | Job |
|---|---|
| `scripts/kart/kart.gd` | Driving (`CharacterBody3D`), the same class for the player and rivals |
| `scripts/kart/kart_input.gd` | One tick of driving input, from a person, a rival or a test |
| `scripts/kart/kart_track.gd` | Builds the road, walls and progress line from one `Curve3D` |
| `scripts/kart/kart_camera.gd` | Chase camera (`CameraRig` only follows the on-foot `Player`) |
| `scripts/kart/kart_race.gd` | Countdown, places, finish, skip, results. Extends `BoardBase` |
| `scripts/kart/kart_save.gd` | Races won, losses and best times, in `user://kart.json` |
| `scenes/levels/level_60_cotton_reel_run.tscn` | The first track |

- `BoardBase` and the debug menu expect an on-foot `player`. The simplest approach to try first: call `setup_world()`, then switch the player's physics and collision off and sit them on the kart as the driver. That also shows whichever character was chosen.
- Override `_physics_process` in the race, because the `BoardBase` version kills and prompts the on-foot player. Check `scripts/ui/debug_menu.gd` for anything else it needs.
- `LevelBuilder.trough` shows how to build a smooth curved track with walls.
- Run everything on the 120 Hz physics tick: no frame time and no randomness.
- Add level 60 to **both** `BOARDS` and `LEVEL_NAMES` in `board_base.gd`.
- Add a door to it in the Move Lab with `b.board_door`. Keep the Move Lab's existing door to Board 1 until the user approves the race.
- The game has no save system yet, so keep this one small. Tests must use a different file, so they never touch the player's times.

## Testing
```powershell
C:\GameDesign\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
C:\GameDesign\Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --autotest-level 60
C:\GameDesign\Godot_v4.7.2-stable_win64.exe --path . -- --board 60
```

The test drives a real kart through `kart_input.gd` and uses `check()` for each of these:
1. The kart finishes the main route without falling off, in 60-120 seconds.
2. A tapped wall hit gives a boost, and an untapped one doesn't.
3. Both shortcuts can be driven, and are faster than the main route.
4. Every rival finishes.
5. Falling off puts the kart back on the track, facing forwards, in under 0.25 s.
6. "Skip race" appears after 3 losses and opens Board 1.
7. The same inputs twice give the same finishing time.

Pass = `AUTOTEST DONE ... failed=0` and no script errors. Then run `--autotest`, `--autotest-board` and `--autotest-debug` to prove nothing else broke. Also save some frames and look at them: the road is clear, the camera isn't blocked and speed feels fast.

## Working alongside the biomes
Another session may be building biomes in the same folder.
- Don't touch biome levels, biome art or `PROGRESS.md`.
- Shared files are `board_base.gd`, `rules.gd`, `input_setup.gd` and `move_lab.gd`. Keep those edits small.
- Commit only your own files and lines, by name. Never `git add .`, reset or force-push.

## When track 1 is done
Commit, push to `main`, and tell the user:
- how to play it (debug menu F2, then Cotton Reel Run)
- what you'd like their opinion on: speed, steering, rebound timing, rival difficulty

## Later, once the user says it's fun
Build each track only when the place it leads to exists.

| No. | From | To |
|---|---|---|
| 61 | Sewing Box | Paper Skies |
| 62 | Paper Skies | Bead Reef |
| 63 | Bead Reef | Lantern Quilt |
| 64 | Lantern Quilt | Woolly Winter |
| 65 | Woolly Winter | Paintbox Falls |

Each track needs its own main idea, such as ribbon currents, rooftop jumps or rolling snow. Split-screen, time-trial ghosts and kart paint jobs are for later too.
