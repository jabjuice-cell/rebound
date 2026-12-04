# Cotton Reel Run — banked track and chase-camera revision

Updated 2026-12-04 after the latest playtest direction. Only level 60 is built; do not build another run yet.

## Play

F2 → Cotton Reel Run, or its Move Lab practice-arena door.

- Left stick / A D steers. **RT / W / forward accelerates; LT / S / back brakes.** Equivalent inputs combine by maximum strength. Triggers are analogue; braking stops without reversing.
- A / Space jumps; B / Q performs the existing short contact charge. Back / Backspace recovers.
- The camera is behind the marble's actual rolling direction, like the first kart version. It no longer has fixed yaw, and it does not follow the track tangent. Steering/throttle follows physical momentum rather than a desired centre line.

## Track changes

- Real banked floor meshes/collision, capped at 28 degrees, with smoothed transitions. Floor-contact tests verify the tilt. Flat matching junctions prevent the tape-entry kicks found in earlier prototypes.
- Replaced uniform broad detours with two tight banked hairpins, a wide Button Bowl and another passing bend, alternating widths and four quick squeezes. Centre lines remain downhill; all three required jump gaps remain.
- Both tape shortcuts are now about **50 m**, replacing **220 m and 340 m** bridges. Width remains 1.4 m; tapered joins are shortened to 8 m.
- Four narrow walled bursts are 16, 16, 18 and 16 m long, 1.75–1.85 m wide, with 6 m tapers. The old uninterrupted 90 m squeeze is gone. Wider passing bends reach 6.8 m and 6.4 m.
- Technical hairpins have brake warnings. Wooden supports meet the raised bank edges. Inspected banked bends and the camera view, and cleaned the noisy finish crossbar material.
- Gold and violet use faster speed targets, sharper planning and short charges against nearby rivals in suitable sections. Green is deliberately slow and never charges. Same controller/physics for all; no rubber-banding/randomness.
- Course save version 4 keeps unlock/losses and clears incomparable old best times. Test/capture saves remain isolated. No on-foot movement or `physics.json` changes; existing curl inputs are preserved.

## Validation

- `--autotest-level 60`: **36 checks, failed=0**, no script errors.
- Main race: **13220 ticks / 110.17 s**, zero recoveries, three jumps. Recorded input replay gives exactly the same tick.
- Gold: **11654 ticks / 97.12 s**; violet: **12031 / 100.26 s**; green: **16973 / 141.44 s**. Both strong rivals beat the clean baseline; the weak one finishes much later. All finish and jump the three gaps.
- Needle's Eye: **12755 ticks / 106.29 s**, no recoveries. Sky Thread: **12731 / 106.09 s**, no recoveries. Both save time with rivals present.
- New checks cover short tape lengths, four brief single-file sections, bank angle, actual tilted floor contact, real RT/LT analogue events and behind-the-marble camera placement.
- Existing checks still prove no-input rolling, no forward-only centre following, required jumps, collision momentum, B knockback/cooldown, jelly/felt, fast recovery, save reload, top-two win, three-loss skip and actual loading of Board 1.
- Existing movement, Board 1 and debug-menu regressions: **failed=0**, no script errors. Rendered views cover banked curves, jumping, short squeezes and the restored chase camera. Logs/captures are in ignored `output/kart/`.
- Engine API reference: local 4.8-dev source; runtime validation uses actual Godot 4.7.2.

## Next

Ready for another human playtest of banking, brake/accelerator feel, short cuts, chase-camera movement and the two competitive rivals. Stop here; do not build track 61 until this is fun.
