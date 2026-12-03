# Cotton Reel Run — level 60

Completed 2026-12-03. One track built; stop here for the user's driving feedback.

## Play

Open F2 → Cotton Reel Run, or use the Cotton Reel Run door in the Move Lab's practice arena. The existing Sewing Box door is retained. Direct launch: `Godot_v4.7.2-stable_win64.exe --path . -- --board 60`.

Stick / A D steers; RT / W accelerates; LT / S brakes then reverses. Tap A / Space on a wall impact for a perfect rebound. Hold B / Q to drift, then release for a smaller boost. Back / Backspace recovers onto the road facing forward. F2 still changes character and level.

Top two unlock Board 1. Results show place, time and best time, with Continue and Race Again. After three losses, Skip Race opens Board 1 and saves the same unlock. Returning after an unlock offers instant travel or a replay. Saves use `user://kart.json`; tests use a process-specific separate file, then delete it.

## Decisions

- Point-to-point ruler road, approximately 2 km, four sections: a wide bend, ruler zigzags, narrow tape splits, then a fast home stretch. No compulsory jump: the split route is the first track's twist.
- Needle's Eye is a visible 4 m tape shortcut around the first broad detour. Rebound Cut avoids the second detour, but its physical thread latch only opens for four seconds after a perfect rebound. It is blocked without one.
- Existing craft materials and procedural 3D geometry supply the art: graph-paper table and pencils transition into felt, thread reels and buttons. A giant open sewing box is the finish landmark. No biome art or biome levels changed.
- Gold runs fast on a wide line; violet keeps a steady centre line; green takes a slower inside line. All use the player's controller and can be bumped. No randomness or rubber-banding.
- Every racer, timer and camera update uses the 120 Hz physics tick. Driver physics/collision and the on-foot camera are disabled while racing; the selected character sits in the kart. The on-foot yarn effect is hidden to avoid a stretched world-space tail.
- Driving tuning is in `data/rules/kart.json`, loaded as `Rules.kart`. Perfect timing reads both 0.15 s windows directly from `Rules.physics.marble.rebound`. Existing actions and `physics.json` are unchanged.
- Later tracks, bonus destinations, ghosts and split-screen wait until the user approves the driving feel.

## Validation

- Godot 4.7.2 headless import: passed, no script errors.
- `--autotest-level 60`: **20 checks, failed=0**, no script errors. Real input frames drive the full route and each shortcut; there are no route-completion teleports.
- Main road: **9961 ticks / 83.01 s**, zero recoveries; all three rivals finish. Replaying the first run's recorded input frames from the same grid produces exactly the same finish tick.
- Needle's Eye: **9646 ticks / 80.38 s**, zero recoveries. Rebound Cut: **9602 ticks / 80.02 s**, zero recoveries and a real perfect rebound. An unboosted fixture is physically blocked by its latch.
- Checks also cover early and late rebound taps, untapped collisions, felt absorption, jelly launch, drift-release boost, reverse, forward-facing fall recovery within one tick, save reload, top-two unlock, skip visibility after three losses, and actually loading Board 1 through the skip button.
- `--autotest`, `--autotest-board`, `--autotest-debug`: **failed=0**. Movement and Board 1 emit the existing shutdown ObjectDB/resource warnings; no script errors.
- Rendered four views across the track and an eight-second moving preview. Road and camera clearance inspected; fixed the driver's stretched yarn and the landmark's noisy embroidery. Captures/logs are in ignored `output/kart/`. Core APIs checked against the local engine source (4.8-dev); the implementation also imported and ran on the actual 4.7.2 executable.

## Needs the user's playtest

Speed, steering weight, rebound timing, drift usefulness, shortcut readability and rival difficulty. Automated completion and captured frames cannot establish human driving feel. Do not build track 61 until the user says this one is fun.
