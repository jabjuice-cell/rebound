# Cotton Reel Run — downhill marble-run revision

Updated 2026-12-04 after the user's second playtest correction. Only level 60 is built; further tracks await feedback.

## Play

F2 → Cotton Reel Run, or its door in the Move Lab practice arena. Direct launch: `Godot_v4.7.2-stable_win64.exe --path . -- --board 60`.

- Gravity rolls the marble downhill. Left stick / WASD applies steering/nudging force to its momentum. The camera yaw and input axes stay fixed; holding forward cannot turn with the track.
- A / Space jumps. Three missing-deck gaps must be jumped, with marked takeoffs and visible landings.
- Press B / Q for a **0.22 s charge**, with **1.2 s cooldown**, that knocks other marbles on contact. Pulse rings show the charge/hit. Drift and skid trails are removed; the HUD shows charge readiness.
- Back / Backspace recovers facing forward at the last grounded road/tape checkpoint. A missed jump returns before the gap.

## Changes and decisions

- Removed the previous climbs. Road and tape descend continuously from height 180 to 8; the timed race covers about 169 m of actual descent.
- The root cause of forward auto-steering was camera-relative input combined with track-following camera yaw. Human input now uses stable world axes, and the force-based player controller never reads a desired path direction. Only rivals/test input sources follow curves.
- Physics integrates downhill gravity, steering forces, resistance and momentum. Reconstructing grounded vertical velocity from the floor tangent preserves speed instead of accidentally damping it every tick.
- Three approximately 8 m gaps are actual holes in the floor and rails, near Z = -340, -820 and -1470. No automatic player jumping.
- Main road: 4.8 m. Needle's Eye and Sky Thread: unrailed 1.4 m tape strips with tapered joins. Aligned every deck vertex to a common downhill plane, removing sideways kicks at overlapping fork meshes. Test/rival drivers brake for narrow tape entries.
- The Squeeze: 1.75 m wide with walls on both sides, Z = -1340 to -1430. Two 1.1 m marbles cannot pass side by side. Normal collisions exchange equal-mass restitution impulses; an active charge adds knockback and recoil.
- Retained scenery transition, sewing-box finish, three deterministic rivals, top-two unlock, results/replay, three-loss skip and instant travel. No biome source or art changed.
- Course save version 3 preserves unlock/losses and clears incomparable old best times. Tests and captures use separate save paths.

## Validation

- `--autotest-level 60`: **27 checks, failed=0**, no script errors.
- Full main route with three rivals: **10961 ticks / 91.34 s**, zero recoveries, three jumps. Every rival finishes and jumps all three gaps.
- Replaying the recorded input frames: **10961 ticks**, identical to the first run.
- Needle's Eye: **10669 ticks / 88.91 s**, zero recoveries. Sky Thread: **10802 ticks / 90.02 s**, zero recoveries. Both tested end to end with the rivals present, using the same physical controller.
- Sampled all three curves to prove there is no uphill section. Physical height range is about 169 m over the race.
- Actual W input no longer tracks the centre: it reaches the outside rail and produces lateral error. Gravity alone moves the marble downhill without input.
- The no-jump fixture falls into a real gap and recovers before it; A clears the same gap. Collision fixtures prove normal momentum transfer, additional B knockback, short duration/cooldown, and a single-file corridor.
- Surface, recovery, save, win/unlock and three-loss skip checks also pass; skip actually loads Board 1.
- Headless import and existing movement, Board 1 and debug tests pass with `failed=0`. The movement test retains existing shutdown ObjectDB/resource warnings; no script errors.
- Captured and inspected a marble jumping the first gap and two marbles charging/colliding in the narrow walled section. Logs/captures: ignored `output/kart/`.
- APIs checked against local engine source (4.8-dev reference), then exercised on the actual Godot 4.7.2 runtime. No changes to on-foot controls or `physics.json`.

## Next

Ready for the user to try the downhill run. Stop for feedback on steering/inertia, jump timing and charge/contact feel. Do not build another track yet.
