# Marble-run racing: instructions for ChatGPT

## Current direction — user revision, 2026-12-03

Travel races are **marble runs**, replacing the original cotton-reel kart prototype. The user asked for rollercoaster-like ups and downs, tight winding tracks, very narrow sticky-tape shortcuts, A to jump, and B to drift while the ball becomes oblong and leaves a visible skid effect. These instructions supersede the original kart controls and timed rebound mechanic.

**Build and refine one track, then stop for the user's playtest.** Do not build track 61 until the user says the first is fun. Make routine choices without pausing, and record them in `KART-PROGRESS.md`. Later destinations must exist before adding their races.

## Read first

- `CLAUDE.md` and `C:/GameDesign/CLAUDE.md`: project rules, engine source and git workflow.
- `LEVEL-GUIDE.md`: testing, saving work and readable craft geometry.
- `BIOMES.md`: material language and art rules.
- `design/14-variety-modes.md`: travel-race context.
- `scripts/world/board_base.gd` and `scripts/world/board_sewing_box.gd`: shared level machinery.

## Controls and motion

| Action | Gamepad | Keyboard |
|---|---|---|
| Roll / steer | Left stick | WASD |
| Jump | A | Space |
| Drift | Hold B | Hold Q |
| Recover to track | Back | Backspace |

Use direct, camera-relative Marble movement, with momentum, slope acceleration and opposite-direction braking. Releasing the stick coasts. Read the game's existing Marble acceleration, steering, braking, slope gain, gravity and jump from `Rules.physics`; do not change `physics.json` or the on-foot controller to suit a race.

- A always means jump. There is no timed rebound button. Wall bounces happen automatically; they do not award a tap boost.
- Holding B initiates drift, tightens turning, stretches the visible ball into an oblong, and leaves paired skid streaks at ground contact. Releasing B restores the round ball. A modest charged drift-release burst is retained.
- Jelly bounces the marble upward and felt absorbs wall bounces, using the global surface rules.
- Recover quickly onto the road, facing forward, after a fall.
- Driving, camera, rivals, deformation and skid fade run on the 120 Hz physics tick. No randomness or frame-time-based gameplay.
- Keep racing-specific tuning in `data/rules/kart.json` / `Rules.kart`. The historical file and class names remain internal compatibility details.

## First track — Cotton Reel Run, level 60

Move Lab → Board 1, the Sewing Box. One point-to-point run, around 75–90 seconds at a decent pace.

- A raised, tightly winding ruler road with repeated rollercoaster climbs and drops. The current road is 4.8 m wide, with about 31 m of elevation range and wooden trestles underneath.
- Four parts: Roller Rise introduces the hills; switchbacks test steering and drift; elevated tape splits test balance; the home stretch combines turns and drops toward a giant open sewing box.
- Two visible, unrailed, **1.25 m-wide** sticky-tape shortcuts: Needle's Eye and Sky Thread. Small tapered joins connect them to the road. Their challenge is balance; no rebound-operated gate.
- Road and camera must make the route ahead readable. Keep scenery outside the racing line. Graph paper and pencils transition into felt, thread reels and giant buttons.
- Three differently coloured marble rivals use the same controller, distinct speeds and offsets, and can be bumped. No weapons, items, random steering or rubber-banding. Good driving must win.
- Top two win and unlock Board 1. Results show place, time, best time, Continue and Race Again. After three losses, Skip Race opens Board 1 exactly as a win does.
- After unlocking, offer instant travel or a replay. Keep the original Move Lab door directly to Board 1 while this race is awaiting user acceptance.

## Implementation and tests

The race is in `scripts/kart/`, with scene `scenes/levels/level_60_cotton_reel_run.tscn`. The legacy `ReelKart` class is now a rolling marble; `KartInput` contains a movement vector, jump, drift and recovery. `marble_skid.gd` builds the ground streaks. The on-foot player remains available to the debug menu and preserves the selected character for onward travel, but is hidden and disabled during the race.

The small save is `user://kart.json`. Track version 2 preserves the old travel unlock/losses while discarding incomparable flat-kart best times. Automated tests use a separate process-specific file and delete it.

```powershell
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 120 -- --autotest-level 60
C:/GameDesign/Godot_v4.7.2-stable_win64.exe --path . -- --board 60
```

The test must drive the real controller through input frames, without teleporting past route obstacles, and prove:

1. The full main route finishes without recovery in 60–120 seconds, including its actual elevation change.
2. Every rival finishes.
3. Both narrow tape shortcuts are drivable, without recovery, and faster than the main road.
4. Replaying recorded inputs from the same grid gives the same finish tick.
5. A jumps, automatic wall bounces need no button, and felt absorbs them.
6. Holding B visibly elongates the ball and builds actual skid geometry; releasing B restores its round shape.
7. Opposite input brakes, jelly bounces upward, and falling recovers quickly facing forward.
8. Save reload, top-two travel unlock, the skip button after three losses, and actually loading Board 1 all work.

Pass means `AUTOTEST DONE ... failed=0` and no script errors. Also run `--autotest`, `--autotest-board` and `--autotest-debug`. Capture and inspect the hills, narrow tape, chase camera and oblong skid pose; automatic completion cannot prove human driving feel.

## Working alongside biome development

Do not touch biome levels, biome art or `PROGRESS.md`. Keep shared edits small and stage only your own files and lines by name. Never `git add .`, reset or force-push. When the revised first track passes, pull, commit and push `main`, then tell the user how to try it through F2 → Cotton Reel Run.

## Later — only after the user says the first run is fun

| Level | From | To |
|---|---|---|
| 61 | Sewing Box | Paper Skies |
| 62 | Paper Skies | Bead Reef |
| 63 | Bead Reef | Lantern Quilt |
| 64 | Lantern Quilt | Woolly Winter |
| 65 | Woolly Winter | Paintbox Falls |

Give each later marble run its own idea, building only when its destination exists. Split-screen, ghosts and cosmetic customisation remain later work.
