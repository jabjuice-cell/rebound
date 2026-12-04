# Cotton Reel Run — connected surfaces and open-edge revision

Updated 2026-12-04 following the user's latest playtest and instruction to continue. Only level 60 is built.

## Play

F2 → Cotton Reel Run. Left stick / A D steers, RT / W accelerates, LT / S brakes, A / Space jumps, B / Q charges, Back / Backspace recovers. The chase camera remains behind actual travel direction.

## Changes

- Reproduced a guarded-bank hard stop in an automated no-input coast test. Found two contributing faults: bank sampling by distance to X=0 could jump between hairpin branches; Godot's humanoid `floor_block_on_wall` behaviour could zero velocity when multiple contacts occurred, and only the first contact was being handled.
- Sample bank curvature in actual track/Z order. Disable floor-block-on-wall and wall minimum slide angle for race marbles, process all contacts, and preserve tangential rail motion. On-foot physics and `physics.json` remain unchanged.
- Rebuilt floor and walls as a single indexed collision strip, with matching vertex positions and frames, smooth wall-height tapers and 1.8 m rails. Actual mesh position/edge checks verify connection after normal generation splits lighting indices.
- About **71% of the main track is unguarded**. Kept protected fast banks and brief walled squeezes, but added open ridges and chicanes where braking is required. Open-edge warning signs distinguish these corners.
- Width ranges from 1.75–1.85 m single-file necks through 2.8–3.2 m bare ribbons and the 4.8 m main deck to 7.4/8.2 m passing areas. Transitions ease smoothly.
- Added two small rises after long straights, near Z = -1420 and -1740, while keeping the overall downhill route. Spawn/recovery heights follow the actual road surface.
- Two rivals have stronger pace, planning and contact charges. One weak driver's colour varies once per attempt using a seeded saved-attempt shuffle; it stays fixed during a race/replay. No random per-tick physics or rubber-banding.
- Kept the 50 m tape shortcuts, three required jump gaps, charge/contact mechanics, results, unlock and three-loss skip. Course version 5 preserves unlock/loss history and clears obsolete best times. Tests/captures use isolated saves.
- No biome files or art changed.

## Validation

- Full main suite: **44 checks, failed=0**, no script errors. The dedicated surface suite also passes, including the stronger full-throttle-steering versus braked open-corner comparison.
- Main route: **12437 ticks / 103.64 s**, zero recoveries, three jumps. Recorded-input replay gives the identical tick.
- Strong rivals in the baseline grid: **10170 / 84.75 s** and **10458 / 87.15 s**. Weak rival: **16496 / 137.47 s**. All finish and jump. Alternate weak slots 1 and 2 also pass full-race completion checks; baseline slot 3 is covered by the full suite.
- Needle's Eye: **12143 / 101.19 s**, no recoveries. Sky Thread: **12069 / 100.58 s**, no recoveries.
- Actual unguarded length fraction: **0.7101**. Width, small-rise profile, RT/LT, bank contact, camera, gap, charge, felt/jelly, recovery, save and skip checks pass.
- Guarded no-steer/no-brake tests enter at **30 m/s**. Minimum speeds: **24.21**, **27.31**, **27.94 m/s** across the guarded opening and two hairpins, with no recoveries. The original zero-speed stop is gone in these scenarios.
- The additional `--surface-check --full-throttle` run also passes all 10 checks: guarded bends retain at least **35.56 m/s** from a 36 m/s entry with RT held, without steering/braking or recovery.
- On an open corner, full-throttle steering falls off; the braking/steering run stays on. Tests do not teleport through route obstacles.
- Existing movement, Board 1 and debug-menu regressions pass with `failed=0`, no script errors. Existing shutdown ObjectDB/resource warnings remain in some test exits.
- Captured and inspected six views including the connected guard surfaces, bare narrow ribbons, jump, squeeze and gentle rise. Logs and captures: ignored `output/kart/`.
- APIs checked in local Godot 4.8-dev source/docs and exercised in the actual 4.7.2 runtime.

## Next

Ready for human playtesting of smooth guard flow, braking on the open corners, width transitions, crests and the stronger pair of rivals. Stop here; do not build another run yet.
