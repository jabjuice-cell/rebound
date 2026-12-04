# Marble-run racing: instructions for ChatGPT

## Current direction — user revision, 2026-12-04

Travel races are downhill marble runs. The latest playtest direction adds **banked curves, more track variety, much shorter tape shortcuts, several short narrow sections, LT braking, RT acceleration, two competitive rivals and one weak rival, and a camera behind the marble like the first kart version**. This supersedes the previous fixed-yaw camera and long tape bridges/corridor.

Retain downhill progression, three required A jumps, B contact charges, physical rolling and ball collisions. There is no drift or timed rebound control. Do not restore automatic centre-line steering.

**Refine one track, then stop for the user's playtest.** Do not build track 61 until the user says the first is fun. Record choices and evidence in `KART-PROGRESS.md`; make routine decisions without pausing.

## Read first

- `CLAUDE.md` and `C:/GameDesign/CLAUDE.md`: project rules, engine source and git workflow.
- `LEVEL-GUIDE.md`: testing, readable geometry and saving work.
- `BIOMES.md`: craft art and shared surface language.
- `design/14-variety-modes.md`: travel-race context.
- `scripts/world/board_base.gd` and `scripts/world/board_sewing_box.gd`: shared level machinery.

## Controls and physics

| Action | Gamepad | Keyboard |
|---|---|---|
| Steer | Left stick left/right | A / D |
| Accelerate | RT or stick forward | W |
| Brake | LT or stick back | S |
| Jump | A | Space |
| Short contact charge | Press B | Press Q |
| Recover | Back | Backspace |

RT/W/forward share one analogue acceleration input; LT/S/back share one brake input. Combine equivalent inputs by maximum strength, not addition. Braking decelerates toward rest without reversing. Preserve existing on-foot actions, including both curl triggers.

The chase camera follows **the actual direction of travel**, with smoothing, just behind and above the marble. It must not look ahead along the track tangent. Human steering applies lateral force relative to the marble's momentum; acceleration pushes along that momentum. Only rivals and test drivers read a desired route. Holding forward is not a centre-line autopilot.

Gravity still rolls the ball without pressing accelerate. Physical floor normals, banking, inertia, rolling resistance and restitution affect motion. B lunges for 0.22 s and imparts extra knockback on contact, with a pulse ring, small recoil and 1.2 s cooldown. A jumps using shared Marble jump rules. Normal contacts exchange equal-mass restitution impulses and resolve overlap against actual walls.

Use `Rules.physics` for shared gravity, jump, slope gain and global surface behaviour. Race-specific forces and geometry live in `data/rules/kart.json` / `Rules.kart`. Do not modify `physics.json` or the on-foot controller.

Jelly bounces upward; felt absorbs rebounds. Recover centred at the last grounded road/tape checkpoint, facing forward. A missed jump must return before its gap. Driving, camera, bank geometry, rivals and effects use the 120 Hz tick; no randomness or frame-time gameplay.

## First track — Cotton Reel Run, level 60

Move Lab → Board 1, the Sewing Box. One point-to-point run, about 110 seconds for the clean test driver.

- Centre line descends continuously from height 180 to 8. Curves have real banked deck/collision surfaces, capped at 28 degrees, with smoothed roll transitions. Keep flat, matching tape junctions and jump approaches.
- Variety: opening banked slalom, two tight banked hairpins, a wide Button Bowl passing bend, another fast passing bend, short single-file squeezes and a final jump/run-in. Main width 4.8 m; passing sections expand to 6.8 m and 6.4 m.
- Three actual missing-deck jump gaps, approximately 8 m each, near Z = -340, -820 and -1470. Mark takeoffs and keep landings visible. No automatic player jumping.
- Needle's Eye and Sky Thread are now each **50 m** of unrailed, 1.4 m-wide tape, cutting across the two tight hairpins. Previously they were 220 m and 340 m. Short 8 m tapered joins leave a genuinely narrow middle.
- Four short walled squeezes, **16–18 m long**, replacing the former 90 m corridor. Positions: -278 to -294, -750 to -766, -1355 to -1373, -1401 to -1417. Widths 1.75–1.85 m, with 6 m tapers. Two 1.1 m marbles cannot pass side by side.
- Gold and violet are competitive: faster targets, stronger corner planning and contact charges when another ball is close in a suitable section. Green is deliberately slow and never charges. All use the same physical controller; no rubber-banding or random driving. Technical hairpins require braking for every driver.
- Graph-paper/pencil scenery transitions to felt, thread and giant buttons, finishing at an open sewing box. Banked deck supports, road visibility and chase-camera clearance must hold up visually.
- Top two unlock Board 1. Keep results, best time, Continue, Race Again, three-loss skip and instant travel after unlocking. Retain the Move Lab's direct Board 1 door pending acceptance.

## Implementation and validation

Scene: `scenes/levels/level_60_cotton_reel_run.tscn`. Race code: `scripts/kart/`. Historical file/class names remain internal compatibility details. The on-foot player stays available to the debug menu and preserves character choice for onward travel, but is hidden and disabled during racing.

Production save: `user://kart.json`, course version 4. Preserve unlock/loss history and clear obsolete best times from previous layouts. Tests use a process-specific separate file and delete it. Preview/capture modes also use a separate path.

```powershell
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 120 -- --autotest-level 60
C:/GameDesign/Godot_v4.7.2-stable_win64.exe --path . -- --board 60
```

Drive real bodies through input frames without teleporting past route obstacles. Prove:

1. Main route finishes in 60–120 seconds without recovery; all rivals finish and jump the three gaps.
2. Both 50 m tape cuts are drivable without recovery and save time. Recorded-input replay matches exactly.
3. Both strong rivals beat the clean baseline; the weak one finishes clearly later.
4. Centre lines never climb; all four narrow sections are short, walled and single-file.
5. Bank angles exceed 15 degrees, and an actual marble's floor-contact normal confirms the collision surface is tilted.
6. Actual RT events accelerate and LT events brake; the chase camera sits behind actual travel direction.
7. Gravity rolls without input; holding W alone hits the outside rail rather than following the centre.
8. A clears a real gap that fails without jumping. Normal marble collisions and B charges transfer momentum. Surface rules, cooldown, recovery and save/unlock/skip flow work.

Pass means `AUTOTEST DONE ... failed=0`, with no script errors. Run `--autotest`, `--autotest-board` and `--autotest-debug` as regressions. Capture and inspect banked turns, short squeezes, tape cuts, jump landings and the restored chase view. Automated success does not prove human driving feel.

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
