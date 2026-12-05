# Cotton Reel Run — coloured glass marbles in space

Updated 2026-12-05. The user said **"the marble race is great now"**, then requested distinct colours, proper spin, glossy glass, removal of tape shortcuts, space scenery with shooting stars/huge planets, and much stronger computer opponents. This revision changes level 60 only; no additional run was requested.

## Play

F2 → Cotton Reel Run. Stick / A D steers, RT / W accelerates, LT / S brakes, A / Space hops, B / Q charges, Back / Backspace recovers. Camera stays behind actual travel. The accepted road, controls, wooden release and felt finish tray remain.

## Changes

- Cyan player, ruby/amber/violet opponents. Tinted refractive glass shells have low roughness, polished clearcoat and internal coloured swirls. Space lighting/reflections make the four colours distinct in runtime.
- Fixed the incorrect heading-driven spin: steering no longer yaws the shell/swirl assembly. Ground travel divided by radius drives rotation around the actual contact normal. Angular velocity carries through jumps and clears on recovery/replay. A small symmetrical charge squash no longer rotates the glass toward the heading.
- Removed both shortcut meshes, alternate routes, entry signs, tape driving/tuning, tape surface audio and its unused asset. One physical road remains. Kept the accepted bank transitions and road shape.
- Replaced workshop table/grid, pencils, reels and distant chest with a dark procedural starfield/nebula, three massive shaded worlds, blue planet rings and moving shooting-star trails. The static sky supplies glass reflections; separate additive meteor geometry animates without regenerating sky reflections every frame. Lighting and effects are local to this race. Wooden release/rails, finish arch and felt receiver remain visible.
- All three rivals are competitive. Targets are 36/35/34 m/s, with stronger correction, braking planned up to 42 m ahead, passing-lane changes on wide decks and contact charges. Saved attempts rotate strong styles among colours; the intentionally weak driver is gone. Same controller, gravity, forces, contacts and speed limits as the player; no rubber-banding or per-tick randomness.
- Preserved wide early open road, four short squeezes, three 5.5 m gaps, small 0.75 m hop, gentle rises, roughly 70% unguarded length, smooth joined rails, speed-sensitive positional rolling audio, physical post-line roll/settle and results/unlock/skip.
- Course version **7** keeps wins/losses/access/starts, clearing incomparable best times from shortcut-enabled layouts. Tests/previews use isolated saves. No biome files, biome art, shared on-foot controls, physics.json or PROGRESS.md changed.

## Verification

- Final main suite: **62 checks, failed=0**, no script errors. Includes physical route, exact replay, no shortcut strips, improved rival pace/no recoveries, road seams/rail flow/braking, widths/rises, the new spin checks, gate, real audio/contact/air/rest/reset behaviour, finish tray/settling, RT/LT, camera, charge, jelly/felt, recovery, saves/unlock and skip actually loading Board 1.
- Main baseline: **9827 ticks / 81.89 s**, zero recoveries, three jumps. Recorded replay gives the identical tick. Rival finish ticks: **6943 / 57.86 s**, **7156 / 59.63 s**, **7311 / 60.93 s**, all with zero recoveries and three jumps. Previous rivals were approximately 62.6, 64.8 and 114.5 seconds; the new lead is about 4.8 seconds faster than the previous strongest.
- Alternate grid styles 1 and 2: full-race completion/jump checks pass with **zero recoveries for every rival and player**. All three style placements finish in roughly 58–61 seconds. No weak colour/style remains.
- Spin tests verify distance/radius rotation, no heading-induced yaw while stationary, continued spin while airborne and clean orientation/angular reset.
- Rendered audio mixer suite: **14 checks, failed=0**. Captured fast rolling **-36.61 dB RMS**, slow **-45.18 dB RMS**, airborne silence; peak **0.0632**, no clipped samples. Tape stream/asset is removed; wood and soft felt remain. These are mixer measurements, not human listening approval.
- Existing movement **2**, Board 1 **10** and debug-menu **2** regressions pass, all failed=0. Existing shutdown ObjectDB/resource warnings can remain in isolated exits; no script errors.
- Captured and inspected four colours at the gate, the open road, bare former shortcut areas, massive planets/rings, shooting-star streaks and the physical finish before/after results. Shader compile and actual rendering checked in Godot 4.7.2. Ignored evidence: `output/kart/space-*.log`, `view-*.png`, `finish-*.png`, `rolling-*.wav`.
- Engine APIs verified against local 4.8-dev documentation/source, then exercised in target 4.7.2. Space shaders/geometry and audio are original procedural assets with source retained.

## Next

Ready for the user's playtest of the coloured glass, corrected spin, space background and all three tougher rivals. User approval of the earlier driving feel is recorded; further tracks still need a request.
