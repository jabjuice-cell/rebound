# Marble-run racing: instructions for ChatGPT

## Current direction — a physical wooden marble run

Latest user playtest direction, 2026-12-05: release the marbles with a wooden plank that rises, use realistic glass marbles, remove sharp turns, widen the unguarded first half, reduce the A jump and improve the sides' textures. Also add speed-sensitive rolling sounds and a physical finish catch tray. Keep banked curves, smooth connected rails, more than half the course open, late braking corners, varied widths and two competitive rivals plus one shuffled weak rival.

This supersedes the earlier tight hairpins and large jump. Retain short optional narrow tape cuts, three physical gaps, B contact charge, LT brake, RT accelerator and camera behind actual travel.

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

Gravity still rolls the ball without pressing accelerate. Physical floor normals, banking, inertia, rolling resistance and restitution affect motion. Wooden rails guide tangential momentum smoothly while guarded; open corners need steering and speed control. B lunges for 0.22 s and imparts extra knockback on contact, with a pulse ring, small recoil and 1.2 s cooldown. A makes a race-only 0.75 m hop using shared gravity; on-foot jump tuning is unchanged. Normal ball contacts exchange equal-mass restitution impulses and resolve overlap against actual walls. For the racing marble only, disable CharacterBody floor-block-on-wall behaviour and wall minimum slide angle, and process every contact in a collision result; humanoid blocking and ignoring secondary contacts caused the hard stops.

Use `Rules.physics` for shared gravity, slope gain and global surface behaviour. Race-specific forces and geometry live in `data/rules/kart.json` / `Rules.kart`. Do not modify `physics.json` or the on-foot controller.

Jelly bounces upward; felt absorbs rebounds. Recover centred at the last grounded road/tape checkpoint, facing forward. A missed jump must return before its gap. Driving, camera, bank geometry, rivals and effects use the 120 Hz tick; no randomness or frame-time gameplay.

## First track — Cotton Reel Run, level 60

Move Lab → Board 1, the Sewing Box. A clean test run takes about 82 seconds.

- Predominantly descending from height 180 to 8, with two small momentum-fed rises after straights near Z = -1420 and -1740. Banked curves have stronger banking where guarded and gentler banking where open.
- About **70% of actual track length is unguarded**. Bare narrow ribbons and open bends demand LT/S braking; do not put rails back around the whole course.
- Walls and floor are one swept collision mesh using the same vertices/positions and global curve frames. Rails ease into the floor at their ends. Sample bank curvature in actual Z/track order, not by nearest distance to X=0, which jumped between hairpin branches.
- Guarded bends should carry a fast marble smoothly with no steering or braking. Rails are 1.8 m high, preserving tangential speed rather than repeatedly wiping it out. Test this on the opening guarded curves and both guarded sweeps.
- The unguarded first-half main road is 6.6 m wide, with a gradual transition to late 3.0–3.2 m open ribbons. Keep 1.75–1.85 m walled necks, the 4.8 m guarded deck, and 7.4/8.2 m passing areas. Optional narrow tape remains a deliberate expert exception. Ease all width transitions smoothly.
- Sweep the main centreline continuously through broad curves with a minimum measured horizontal radius of 25 m. Tape endpoints follow the actual smoothed road rather than assuming X=0.
- A wooden release plank physically holds the marbles during the countdown, then lifts 2.5 m over 0.65 seconds. The starting trough prevents the pack pushing one another off before release.
- Clear glass spheres contain twisted coloured cat's-eye ribbons, with refraction and polished highlights. Rails use the existing Wood096 colour, roughness and normal maps with longitudinal UVs; keep their collision perfectly connected to the deck.
- Rolling sound is positional and follows actual grounded tangential speed: louder/higher with speed, a dry tape texture, a softer felt texture, and fast fades in the air or at rest. Use actual supporting-floor detection, including floor-snap contacts. Reset stops all old loops. Original procedural assets and their rebuild script are in `audio/sfx/` and `tools/audio/`.
- After the finish line, all racers coast under the same physics into a 34 m wooden catch tray that flares from the 4.8 m road to 12 m. Felt lining slows and retains the pack; balls still collide after their times are recorded. The tray mouth matches the road floor, bank and rails. A chime marks arrival; show the results after 3.2 seconds once the player reaches the tray, keeping the chase camera behind actual motion.
- Keep four short 16–18 m walled squeezes, three real 5.5 m jump gaps, and the two unrailed 50 m / 1.4 m-wide tape shortcuts across broad detours.
- Two rivals use stronger pace, corner planning and contact charges; one is intentionally weak. Choose the weak colour once per attempt using a seeded shuffle of the saved attempt count, then keep all driving deterministic. No rubber-banding, random per-tick forces or physics advantages.
- Retain craft scenery, sewing-box landmark, top-two unlock, best-time/results/replay, three-loss skip and instant travel. Keep the Move Lab's original direct Board 1 door pending user acceptance.

## Implementation and validation

Scene: `scenes/levels/level_60_cotton_reel_run.tscn`. Race code: `scripts/kart/`. Historical file/class names remain internal compatibility details. The on-foot player stays available to the debug menu and preserves character choice for onward travel, but is hidden and disabled during racing.

Production save: `user://kart.json`, course version 6. Preserve unlock/loss history and clear obsolete best times from previous layouts. Tests use a process-specific separate file and delete it. Preview/capture modes also use a separate path.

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
5. A 30 m/s marble coasts through the guarded opening bends and both guarded sweeps without steering, braking, falling or hitting a dead stop.
6. An open corner defeats full-throttle steering, while braking/steering clears the same corner.
7. Prove the closed plank blocks a rolling marble, the raised plank lets it through, the small A jump peaks below one metre, early open width is at least 6.5 m and the main curve radius exceeds 25 m.
8. Verify physical rolling changes sound pitch/level with speed, silence during airtime/rest/reset, and actual wood/tape/felt contact selects the right texture. In a rendered `--record-rolling` check, confirm nonzero mixer output, louder fast rolling, airborne silence and no clipped samples.
9. Send four real marbles from before the finish line into the tray and prove they stay grounded, stop inside, retain their recorded times and fall silent. Check exact road/tray mouth vertex positions and inspect the rolling finish before its results card.
10. Preserve actual banked floor contact, RT/LT analogue mapping, chase-camera placement, required jumps, gravity rolling, charge knockback/cooldown, surface rules, recovery and save/unlock/skip flow.

Run the main `--autotest-level 60` suite and the existing movement/Board 1/debug regressions. `--autotest-level 60 --surface-check` isolates surface-flow checks; add `--full-throttle` to stress guarded bends at 36 m/s with RT held; `--rival-check 1` or `2` checks alternate weak-colour assignments. `--sound-finish-check` isolates the new audio/contact/receiver checks; add `--record-rolling` in a rendered window to save actual mixer samples. `--finish-look` captures the rolling finish and later results using an isolated save. Pass means `AUTOTEST DONE ... failed=0` and no script errors.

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
