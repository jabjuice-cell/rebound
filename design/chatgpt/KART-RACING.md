# Marble-run racing: instructions for ChatGPT

## Current direction — user revision, 2026-12-04

Travel races are **downhill marble runs**. The user rejected the previous uphill/downhill coaster and the way holding forward automatically followed its centre. The current requirements supersede the older kart, rebound-tap and B-drift designs:

- The track only descends. Include actual gaps that the player must jump.
- Movement should behave like a real marble run: gravity, inertia, wall bounces and ball-to-ball momentum. Controls apply nudging force, not automatic path alignment.
- Holding forward must not follow the centre line. Do not rotate the input frame with the track or camera.
- A / Space jumps. B / Q is a short charge that hits and knocks other balls. It is not drift.
- Once during the run, narrow the track and put walls on both sides so marbles collide in a single-file squeeze.
- Retain tight winding roads and very narrow sticky-tape shortcuts.

**Refine one track, then stop for the user's playtest.** Do not build track 61 until the user says the first is fun. Record decisions and tests in `KART-PROGRESS.md`; make routine choices without pausing for questions.

## Read first

- `CLAUDE.md` and `C:/GameDesign/CLAUDE.md`: project rules, engine source and git workflow.
- `LEVEL-GUIDE.md`: testing, readable geometry and saving work.
- `BIOMES.md`: craft art and shared surface language.
- `design/14-variety-modes.md`: travel-race context.
- `scripts/world/board_base.gd` and `scripts/world/board_sewing_box.gd`: shared level machinery.

## Controls and physics

| Action | Gamepad | Keyboard |
|---|---|---|
| Steer / nudge | Left stick | WASD |
| Jump | A | Space |
| Short contact charge | Press B | Press Q |
| Recover to track | Back | Backspace |

Gravity rolls the ball with no movement input. The stick applies acceleration to its existing velocity; releasing it preserves momentum subject to rolling resistance. The chase camera has fixed yaw, and forward is always the same world direction. Only rivals and test drivers may use track-following logic.

B immediately lunges briefly in the input direction, or the current rolling direction if the stick is neutral. Contact during the burst imparts extra knockback to the other ball, with a small recoil, a visible ring and a cooldown. Holding B does not repeat the charge. A remains a jump, never a timed rebound trigger.

Use equal-mass collision impulses with restitution for normal marble contacts. Resolve overlap against world collision, so walls constrain the squeeze. Preserve physical slope momentum; do not erase speed by repeatedly projecting a zeroed vertical velocity. Shared gravity, jump, slope gain and surface behaviour come from `Rules.physics`; race-specific forces and dimensions live in `data/rules/kart.json` / `Rules.kart`. Do not change the on-foot controller or `physics.json`.

Jelly bounces upward, and felt absorbs wall rebounds. Recover at the last grounded checkpoint, centred on the actual road or tape. Keep the checkpoint before a jump gap until the marble really lands on the other side; falling must not teleport it past a missed jump.

Run driving, rivals, collisions, charge feedback and camera on the 120 Hz physics tick. No randomness or frame-time-based gameplay.

## First track — Cotton Reel Run, level 60

Move Lab → Board 1, the Sewing Box. One point-to-point race, around 90 seconds for a clean run.

- Winding ruler road, 4.8 m wide, descending continuously from height 180 to 8. Every deck and tape join lies on the same descending plane, avoiding collision edges from mismatched slopes.
- Three real missing-deck gaps, each approximately 8 m long, around Z = -340, -820 and -1470. Yellow takeoff markers and side signs show A / Space. A jump is required; no automatic player jump.
- Needle's Eye and Sky Thread: unrailed **1.4 m-wide** sticky-tape shortcuts with tapered joins. Both bypass wider detours and save time; balance and controlled entry speed are the challenge.
- **The Squeeze:** a **1.75 m-wide** walled corridor from Z = -1340 to -1430, with tapered entries. Balls are 1.1 m in diameter, so two cannot pass side by side. B charges transfer extra momentum here.
- Graph-paper and pencil scenery transitions into felt, thread reels and giant buttons. The finish landmark is a giant open sewing box. Road ahead, jump landings and camera clearance must be readable.
- Three coloured rival marbles use the same force-based controller and collision rules. No weapons, item boxes, random steering or rubber-banding.
- Top two unlock Board 1. Results show place, time, best time, Continue and Race Again. After three losses, Skip Race opens Board 1 as a win does. An existing unlock offers instant travel or a replay.
- Keep the original Move Lab door directly to Board 1 while the race awaits user acceptance.

## Implementation and validation

Scene: `scenes/levels/level_60_cotton_reel_run.tscn`. Race code: `scripts/kart/`. Historical file/class names remain internal compatibility details. The on-foot player stays available to the debug menu and preserves character choice for onward travel, but is hidden and disabled during racing.

Production save: `user://kart.json`, course version 3. Preserve unlock/loss history and clear obsolete best times from previous layouts. Tests use a process-specific separate file and delete it. Preview/capture modes also use a separate path.

```powershell
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 120 -- --autotest-level 60
C:/GameDesign/Godot_v4.7.2-stable_win64.exe --path . -- --board 60
```

Drive real bodies through input frames, without teleporting past route obstacles. Prove:

1. Full main route in 60–120 seconds without recovery; every rival finishes and jumps all three gaps.
2. Both tape shortcuts are drivable without recovery and faster than the main route.
3. Recorded-input replay from the same grid gives the identical finish tick.
4. The main road and both shortcuts never climb.
5. No-input gravity rolling works; holding actual W input hits the outside rail instead of following the centre.
6. Not jumping falls into a physical gap and returns before it; A clears the same gap.
7. Normal ball contacts transfer momentum, and B contact charges impart stronger knockback. The burst ends, restores the round shape and has a cooldown.
8. The walled squeeze is too narrow for two marbles side by side. Felt, jelly and fast forward-facing recovery work.
9. Save reload, top-two unlock, three-loss skip and actually loading Board 1 through the skip button work.

Pass means `AUTOTEST DONE ... failed=0`, with no script errors. Also run `--autotest`, `--autotest-board` and `--autotest-debug`. Capture and inspect actual jumping and charging between the walls. These checks establish the mechanics, not whether the driving is fun for a person.

## Working alongside biome development

Do not touch biome levels, biome art or `PROGRESS.md`. Keep shared edits small; stage only your own files and lines by name. Never `git add .`, reset or force-push. After the revised first track passes, pull, commit and push `main`, and tell the user how to try it via F2 → Cotton Reel Run.

## Later — after the user says this first run is fun

| Level | From | To |
|---|---|---|
| 61 | Sewing Box | Paper Skies |
| 62 | Paper Skies | Bead Reef |
| 63 | Bead Reef | Lantern Quilt |
| 64 | Lantern Quilt | Woolly Winter |
| 65 | Woolly Winter | Paintbox Falls |

Each destination must exist before its run is built. Split-screen, ghosts and cosmetics remain later work.
