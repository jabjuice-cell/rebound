# Cotton Reel Run — cardboard, impact cracks and jump repel

Updated 2026-12-05. Latest user request: sharper planets, remove rolling sound and B, add crack impacts, give A a slight close-range repel with visuals/sound, remove stilts, add background animation/variety and make the road look like joined cardboard pieces. Level 60 only; the previously approved driving feel is retained.

## Play

F2 → Cotton Reel Run. Stick / A D steers, RT / W accelerates, LT / S brakes, **A / Space jumps and nudges very close marbles**, Back / Backspace recovers. **B / Q does nothing in this race.** Camera remains behind actual travel.

## Changes

- Removed the movement/rolling loop, player class, old wood/felt WAVs and generator. Unobstructed rolling is silent.
- Added original one-shot **marble-impact.wav**: dry contact crack with short inharmonic glass resonances. Real closing side/ball contacts trigger it, with closing-speed-dependent level and a cooldown; tangential sliding does not chatter. Added a distinct short **marble-jump-pulse.wav** pop. Sources/provenance: `tools/audio/make_marble_effects.py`, `audio/sfx/MARBLE-EFFECTS.md`. Shared on-foot audio is unchanged.
- Removed B charge from input, body forces, AI, camera/HUD, tuning and tests. A retains the small **0.75 m** hop and emits one **0.34 s** expanding/fading cyan ring and pop. It nudges unfinished marbles whose centres are within **2.1 m**, at up to **2.4 m/s** horizontally, fading over the outer range. Distant balls are untouched; one jump cannot trigger repeated nudges. Player and rivals share the same action.
- Reskinned the accepted road as kraft cardboard panels: varied tones and fibres, visible joints, small adhesive joining patches, folded side creases and exposed **0.24 m corrugated edges**. Joining patches are decorative; shortcut routes remain removed. Collision floor/rails retain their connected vertices, smooth banking and width/gap profile.
- Removed all beneath-road and receiver support stilts. Functional start/finish gate posts end at the deck rather than projecting below it. The rising start plank remains wood; the receiver is felt-lined cardboard.
- Replaced visible low-frequency sky planets with actual high-detail **3D worlds**, **256 radial segments / 128 rings**, full-resolution surface shaders with seven-octave weather/terrain detail, storms, ice/crater variation, sharp limbs and antialiased rings. These are procedural surfaces, not claimed 4K bitmap textures.
- Space now changes with real parallax along the course: six slowly rotating worlds/moons, an orbiting moon, **42 tumbling asteroids across three course regions**, three drifting nebula clouds and the existing shooting-star trails. Asteroids stay well outside the road corridor and have no collisions. A static sky supplies reflection light without per-frame radiance-map regeneration. All effects are local to level 60.
- Retained coloured glossy glass and physical spin, broad banked curves, roughly 70% open road, wide early sections, four squeezes, three small jump gaps, two gentle rises, tough rivals, the physical release and catch tray, results/unlock/skip. Course version **8** preserves wins/losses/access/starts and clears obsolete times. No biome files/art, on-foot controls, physics.json or PROGRESS.md changed.

## Verification

- Full main suite: **64 checks, failed=0**, no script errors. Main/replay **9827 ticks / 81.89 s**, zero recoveries, three jumps, identical recorded replay. Rivals **6943 / 57.86 s**, **7156 / 59.63 s**, **7303 / 60.86 s**, all finish/jump with no recoveries.
- Both alternate rival grids pass: every rival and player finishes without recovery, all rivals jump. The prior competitive pace is retained after charge removal.
- Dedicated effects/finish suite: **14 checks, failed=0**. Real fast rolling is silent; B/Q has no effect; a real side hit plays a crack without repeated sliding chatter; ball contacts transfer momentum/play a crack; a real jump nudges only a close ball, once; ring expands/fades and pop starts; four fast marbles enter and settle in the receiver with exact mouth seams and no repeated resting impacts.
- Rendered mixer suite: **17 checks, failed=0**. Actual mixer captures confirm silent motion and nonzero side crack/jump pop. Captures have no clipped samples. This is measured audio output, not a claim of human listening approval.
- Additional 36 m/s full-throttle guarded-flow suite: **10 checks, failed=0**, no steering/braking or recovery, preserving at least **35.83 m/s** through the tested banks.
- Existing movement **2**, Board 1 **10** and debug **2** regressions pass, all failed=0. Some isolated exits retain ObjectDB/resource shutdown warnings; no script/shader errors.
- Captured/inspected cardboard panels and adhesive patches, corrugated side edges, absence of stilts, the cyan jump ring near a rival, detailed planets/storms, changing asteroid/nebula regions, coloured glass and the physical finish before/after results. Actual Godot **4.7.2** rendering and shader compilation pass; API reference is local **4.8-dev**.
- Ignored evidence under `output/kart/`: `cardboard-*.log`, `view-*.png`, `finish-*.png`, `motion-silent.wav`, `impact-crack.wav`, `jump-pulse.wav`. All procedural graphics/audio source is retained.

## Next

Ready for the user's playtest of the cardboard look, quieter movement, impact cracks and small A-jump repel. Further tracks have not been requested.
