# Marble-run racing: instructions for ChatGPT

## Current direction — flowing guarded bends and open braking corners

Latest user playtest direction, 2026-12-04: fix banked turns that stop the marble, connect walls perfectly to the floor, make guarded bends flow without braking, leave **more than half the run unguarded**, vary the width more, allow small rises after long straights, and strengthen two competitors while one randomly chosen competitor is weak.

This supersedes the previous strictly downhill height rule and mostly walled layout. Retain the short tape cuts, three required A jumps, B contact charge, LT brake, RT accelerator and camera behind actual travel.

**Refine only level 60, then stop for playtesting.** Do not build track 61 until the first run is fun. Record work in `KART-PROGRESS.md`; make routine choices without pausing.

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

Gravity still rolls the ball without pressing accelerate. Physical floor normals, banking, inertia, rolling resistance and restitution affect motion. Wooden rails guide tangential momentum smoothly while guarded; open corners need steering and speed control. B lunges for 0.22 s and imparts extra knockback on contact, with a pulse ring, small recoil and 1.2 s cooldown. A jumps using shared Marble jump rules. Normal ball contacts exchange equal-mass restitution impulses and resolve overlap against actual walls. For the racing marble only, disable CharacterBody floor-block-on-wall behaviour and wall minimum slide angle, and process every contact in a collision result; humanoid blocking and ignoring secondary contacts caused the hard stops.

Use `Rules.physics` for shared gravity, jump, slope gain and global surface behaviour. Race-specific forces and geometry live in `data/rules/kart.json` / `Rules.kart`. Do not modify `physics.json` or the on-foot controller.

Jelly bounces upward; felt absorbs rebounds. Recover centred at the last grounded road/tape checkpoint, facing forward. A missed jump must return before its gap. Driving, camera, bank geometry, rivals and effects use the 120 Hz tick; no randomness or frame-time gameplay.

## First track — Cotton Reel Run, level 60

Move Lab → Board 1, the Sewing Box. A clean test run takes about 104 seconds.

- Predominantly descending from height 180 to 8, with two small momentum-fed rises after straights near Z = -1420 and -1740. Banked curves have stronger banking where guarded and gentler banking where open.
- About **71% of actual track length is unguarded**. Bare narrow ribbons and open bends demand LT/S braking; do not put rails back around the whole course.
- Walls and floor are one swept collision mesh using the same vertices/positions and global curve frames. Rails ease into the floor at their ends. Sample bank curvature in actual Z/track order, not by nearest distance to X=0, which jumped between hairpin branches.
- Guarded bends should carry a fast marble smoothly with no steering or braking. Rails are 1.8 m high, preserving tangential speed rather than repeatedly wiping it out. Test this on the opening guarded curves and both hairpins.
- Width variation includes 1.75–1.85 m walled necks, 2.8–3.2 m open ribbons, the 4.8 m main deck, and 7.4/8.2 m passing areas. Ease all width transitions smoothly.
- Keep four short 16–18 m walled squeezes, three real 8 m jump gaps, and the two unrailed 50 m / 1.4 m-wide tape shortcuts across hairpins.
- Two rivals use stronger pace, corner planning and contact charges; one is intentionally weak. Choose the weak colour once per attempt using a seeded shuffle of the saved attempt count, then keep all driving deterministic. No rubber-banding, random per-tick forces or physics advantages.
- Retain craft scenery, sewing-box landmark, top-two unlock, best-time/results/replay, three-loss skip and instant travel. Keep the Move Lab's original direct Board 1 door pending user acceptance.

## Implementation and validation

Scene: `scenes/levels/level_60_cotton_reel_run.tscn`. Race code: `scripts/kart/`. Historical file/class names remain internal compatibility details. The on-foot player stays available to the debug menu and preserves character choice for onward travel, but is hidden and disabled during racing.

Production save: `user://kart.json`, course version 5. Preserve unlock/loss history and clear obsolete best times from previous layouts. Tests use a process-specific separate file and delete it. Preview/capture modes also use a separate path.

```powershell
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 120 -- --autotest-level 60
C:/GameDesign/Godot_v4.7.2-stable_win64.exe --path . -- --board 60
```

Drive real bodies through input frames without teleporting past obstacles. Prove:

1. Main route in 60–120 seconds without recovery, all rivals finish and jump the three gaps, and recorded-input replay matches exactly.
2. Both short tape cuts are faster and drivable without recovery. Two rivals beat the clean baseline while one is clearly slower. All possible weak-colour assignments finish.
3. More than half the track is unguarded, widths vary materially, and the mostly downhill height profile includes gentle rises.
4. Floor/wall edges meet at identical physical mesh positions. Normal generation can split lighting indices, so check actual vertex positions as well as running contact tests.
5. A 30 m/s marble coasts through the guarded opening bends and both guarded hairpins without steering, braking, falling or hitting a dead stop.
6. An open corner defeats full-throttle steering, while braking/steering clears the same corner.
7. Preserve actual banked floor contact, RT/LT analogue mapping, chase-camera placement, required jumps, gravity rolling, charge knockback/cooldown, surface rules, recovery and save/unlock/skip flow.

Run the main `--autotest-level 60` suite and the existing movement/Board 1/debug regressions. `--autotest-level 60 --surface-check` isolates surface-flow checks; add `--full-throttle` to stress guarded bends at 36 m/s with RT held; `--rival-check 1` or `2` checks alternate weak-colour assignments. Pass means `AUTOTEST DONE ... failed=0` and no script errors.

Inspect guarded banks, exposed edges, width transitions and rises visually. These checks prove mechanics, not human enjoyment.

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
