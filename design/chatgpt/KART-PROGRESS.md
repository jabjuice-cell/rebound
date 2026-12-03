# Cotton Reel Run — marble-run revision

Updated 2026-12-03 following the user's playtest direction. Only level 60 is built; further tracks await feedback.

## Play

F2 → Cotton Reel Run, or its door in the Move Lab practice arena. Direct launch: `Godot_v4.7.2-stable_win64.exe --path . -- --board 60`.

- Left stick / WASD rolls the marble relative to the chase camera. Release to coast; pull in the opposite direction to brake.
- A / Space jumps, using the existing Marble jump. Wall rebounds are automatic, with no tap mechanic or rebound boost.
- Hold B / Q to drift: the rolling ball stretches into an oblong and draws paired skid streaks on the road. Release B to become round again; a held drift gives a small release burst.
- Back / Backspace recovers facing forward. F2 changes level/character; the selected character is preserved when continuing on foot.

## Track and implementation

- Replaced the reel vehicles and seated drivers with coloured glass marbles using sphere collision, visible rolling bands and shared Marble movement tuning from `Rules.physics`.
- Rebuilt the road as a 4.8 m-wide, winding, raised ruler coaster with repeated climbs and drops, wooden trestles and approximately 31 m of elevation range. Physics follows the real 3D road mesh, including gravity and slope momentum.
- Needle's Eye and Sky Thread are unrailed 1.25 m sticky-tape shortcuts, with small tapered joins. Removed the old rebound-operated latch. Both remain visible alternatives to wider winding detours.
- Camera follows the road through climbs and bends, with sampled road clearance. Drift deformation and ground streaks run on physics ticks; pure vertical jumping does not rotate the marble around a zero axis.
- Kept graph-paper/pencil scenery transitioning into felt, buttons and thread, ending at a giant sewing box. No biome levels or art changed.
- Three differently coloured rivals retain distinct speeds/lines, deterministic inputs and bumping. The same controller handles humans, rivals and tests.
- Top two unlock Board 1; results, best times, three-loss skip and instant travel remain. Save version 2 preserves unlock/loss history while clearing obsolete flat-kart best times. Tests use a separate file.
- Historical `kart` file/class names remain for internal compatibility. No RT/LT driving controls are needed. On-foot movement and `physics.json` are unchanged.

## Validation

- `--autotest-level 60`: **23 checks, failed=0**, with no script errors.
- Main run: **9674 ticks / 80.62 s**, zero recoveries, about **31.03 m** of actual height change. All three rivals finish.
- Recorded-input replay: **9674 ticks**, exactly matching the first run. Reset clears CharacterBody floor state before each grid.
- Needle's Eye: **9260 ticks / 77.17 s**, zero recoveries. Sky Thread: **9266 ticks / 77.22 s**, zero recoveries. Routes are driven end to end through real input; route tests never teleport past obstacles.
- Tests also check automatic wall bounces, felt absorption, A jumping without boost, B deformation and real skid geometry, round-shape restoration, drift release, braking, jelly, fast forward-facing recovery, save reload, unlock/skip buttons and actually loading Board 1.
- Rendered and inspected four positions along the revised coaster, including an active B drift with its oblong pose and skid streaks. Captures and logs are in ignored `output/kart/`.
- Headless import and `--autotest`, `--autotest-board`, `--autotest-debug`: passed with **failed=0**, no script errors. The movement/Board 1 tests retain their existing shutdown ObjectDB/resource warnings.
- Godot 4.7.2 is the runtime target. APIs checked in local 4.8-dev engine reference and exercised in the actual 4.7.2 runtime.

## Next

Ready for the user to play through F2 → Cotton Reel Run. Stop for feedback on hills, steering, jumping, drift and tape balance. Do not build another track yet.
