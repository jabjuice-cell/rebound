# Cotton Reel Run — rolling sound and finish

Updated 2026-12-05 following the user's latest playtest. Only level 60 is built.

## Latest addition — sound and finish

Requested 2026-12-05: add speed-sensitive rolling sounds and a finish catch tray. Implemented on level 60 only.

- Three original, seamless procedural loops: wooden rumble, dry tape rubbing and soft felt roll. Each marble has positional sound, smoothly changing pitch and loudness with real grounded tangential speed. Nearby rivals are audible. Air, rest and reset silence the rolling. Supporting-floor ray tests handle Godot floor snaps, which may not report a slide collision. Physics and audio use the actual supporting body independently.
- Added a wooden, felt-lined **34 m** catch tray, flaring from the road's **4.8 m** mouth to **12 m**. The mouth shares the road's actual floor, tiny residual bank and rail positions; wood rims and legs support the receiver. Felt drag slows the pack, and the closed end retains it.
- Finished marbles keep moving and colliding after their times are recorded. The player hears a finish chime, rolls into the tray, then sees the results card after **3.2 s**. Finish HUD replaces racing instructions; replay restores them. Camera remains behind actual motion. Save/unlock logic and course version 6 are retained; this addition sits beyond the timing line.
- Rebuild sources/provenance: `tools/audio/make_marble_rolling.py`, `audio/sfx/MARBLE-ROLLING.md`. No third-party audio recordings or biome changes.

### Latest validation

- Full final level-60 regression: **60 checks, failed=0**. Main **9819 ticks / 81.83 s**, no recoveries, identical replay; cuts **9783 / 81.53 s** and **9781 / 81.51 s**, no recoveries. Both strong rivals beat the baseline; all racers jump and finish.
- Dedicated final sound/finish suite: **11 checks, failed=0**. Actual wood/tape/felt floor selection, speed/pitch/level, air/rest/reset silence, exact mouth matching, and four real fast marbles crossing the line and stopping grounded inside the tray without recovery all pass.
- Rendered audio mixer check: **14 checks, failed=0**. Captured actual output: slow rolling **-45.08 dB RMS**, fast **-36.64 dB RMS**; fast is **8.44 dB louder**. Airborne recording is silent. No clipped samples; fast peak **0.0632**. These are mixer measurements, not a claim of human listening approval.
- Captured and inspected the physical finish before results and the later card. Logs prove the pack has settled inside the tray, with the results initially absent and subsequently shown. Existing movement, Board 1 and debug regressions pass; no script errors. Logs/captures/mixer samples are ignored under `output/kart/`.

## Prior refinement — glass, gate and flowing road

The geometry/presentation work and its original verification below were completed before the sound/finish addition; times and counts in that section are historical.

## Play

F2 → Cotton Reel Run. Stick / A D steers, RT / W accelerates, LT / S brakes, A / Space makes a small hop, B / Q charges, Back / Backspace recovers. Chase camera remains behind actual travel direction.

## Changes

- Added a physical wooden release plank. The marbles roll and settle against it during the countdown; it lifts 2.5 m over 0.65 seconds at GO. A continuous starting trough keeps the pack on the road. No teleporting or disabled collider substitutes for release.
- Replaced opaque cores and raised external rings with clear refractive glass shells and three twisted internal coloured cat's-eye ribbons. Polished highlights, low roughness and clearcoat give the marbles a glass finish; the visual still rolls with physical movement.
- Rebuilt the lateral profile as continuous broad sweeps. Minimum measured main-road horizontal turn radius is **26.66 m**, replacing tight hairpins. Tape endpoints derive from the smoothed road. Both optional cuts remain under 65 m, with a 1.4 m centre and short flared entries/exits. Shortcut driving plans the actual flared joins rather than treating sparse route points as a tight corner.
- Unguarded main road in the first half is **6.6 m** wide before its gradual transition. Keep the four short 1.75–1.85 m walled necks, 3.0–3.2 m late open ribbons and 7.4/8.2 m passing decks. Later open bends still require speed control. About **69.78%** of the main road is unguarded.
- A now uses a **0.75 m race-only hop**, measured apex **0.780 m**, and the three missing-deck gaps are **5.5 m**. Shared gravity remains authoritative; on-foot jump and physics.json are unchanged.
- Side rails use existing Wood096 colour, roughness and normal textures with UVs running along the rail and up its height. Render floor and rails separately while retaining the single welded physical floor/rail strip.
- Retained smooth guiding rails, two gentle rises, charge/contact mechanics, two competitive rivals plus one shuffled weak rival, results, unlock and three-loss skip. Course version **6** preserves access/loss/attempt history and clears obsolete times. Tests and captures use isolated saves.
- No biome files, biome art or PROGRESS.md changed.

## Validation

- Full level-60 suite: **49 checks, failed=0**, no script errors. Includes the real countdown/release in every full race, deterministic replay, both cuts, gate collision/release, curve radius, early width, hop height, bank contact, analogue RT/LT, camera, gap failure/success, charge, jelly/felt, recovery, saves and skip actually loading Board 1.
- Main: **9826 ticks / 81.88 s**, no recoveries, three jumps. Replay is identical. Strong rivals: **7510 / 62.58 s** and **7768 / 64.73 s**; weak rival: **13741 / 114.51 s**. All finish and jump.
- Needle's Eye: **9790 / 81.58 s**. Sky Thread: **9788 / 81.57 s**. Both finish without recovery and save a little time. Broadening the bends deliberately reduces their previous advantage.
- Alternate weak slots 1 and 2 both pass full-race completion/jump checks, with no player recoveries.
- Dedicated full-throttle surface suite: **10 checks, failed=0**. At 36 m/s with RT held and no steering/braking, guarded sections retain at least **35.83 m/s** without recovery. Connected-seam and felt-contact checks pass. A later open corner defeats full-throttle steering; braking clears it.
- Existing movement, Board 1 and debug-menu regressions pass with failed=0. Existing shutdown ObjectDB/resource warnings remain in some isolated test exits; no script errors.
- Captured and inspected six runtime views: closed and rising gate, small jump, rail grain, glass marbles, squeeze, broad curve and wide open early deck. Captures/logs are ignored under output/kart/. These checks establish behaviour and presentation, not human driving enjoyment.
- Engine APIs checked against local 4.8-dev reference and exercised in the actual Godot 4.7.2 runtime.

## Possible later additions — proposals only

Funnels/spiral bowls and split-and-rejoin lanes or crossovers remain proposals. Speed-sensitive rolling and the physical finish catch tray are now implemented; rail-contact sound refinement remains optional.

## Next

Ready for the user's playtest of the release, glass look, broader curves, generous early deck, smaller jump and wooden sides. Stop here; do not build track 61 until this run is approved as fun.
