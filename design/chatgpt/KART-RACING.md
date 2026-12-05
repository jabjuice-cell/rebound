# Marble-run racing: instructions for ChatGPT

## Current direction — glass marbles racing through space

User feedback, 2026-12-05: **"the marble race is great now"**. The current requested revision is distinct coloured glossy glass marbles, correct rolling spin, no sticky tape shortcuts, a space background with shooting stars and massive planets, and substantially stronger computer opponents.

The earlier deliberate weak rival and tape-cut requirements are superseded. All three opponents should be competitive. Preserve the accepted driving feel, broad banked bends, wide early open road, small jumps, LT brake, RT accelerate, B charge, rising wooden start gate, speed-sensitive rolling sound, physical finish tray and chase camera.

**This request changes level 60 only.** The first run has received positive human feedback; additional tracks have not been requested. Record work in `KART-PROGRESS.md` and make routine choices without pausing.

## Read first

- `CLAUDE.md` and `C:/GameDesign/CLAUDE.md`: project rules, engine source reference and git workflow.
- `LEVEL-GUIDE.md`, `BIOMES.md`, `design/14-variety-modes.md`.
- `scripts/world/board_base.gd` and the existing `scripts/kart/` implementation.

## Controls and physics

| Action | Gamepad | Keyboard |
|---|---|---|
| Steer | Left stick left/right | A / D |
| Accelerate | RT or stick forward | W |
| Brake | LT or stick back | S |
| Small jump | A | Space |
| Short contact charge | Press B | Press Q |
| Recover | Back | Backspace |

Combine equivalent analogue acceleration/brake inputs by maximum strength. Braking stops without reversing. Preserve on-foot actions, including curl triggers.

The camera follows the marble's **actual travel direction**, behind and above it. Human steering applies lateral force relative to momentum; acceleration follows that momentum. Holding forward is not a centre-line autopilot. Only rivals/test drivers read a desired road line.

Use shared `Rules.physics` gravity, slope gain and surface rules. Race-specific tuning lives in `data/rules/kart.json`. Do not alter `physics.json` or the on-foot controller. A makes a 0.75 m race-only hop. B is a 0.22 s contact lunge with a 1.2 s cooldown, pulse ring and extra collision impulse. Equal-mass contacts exchange momentum. Jelly bounces; felt absorbs.

Race marbles disable CharacterBody floor-block-on-wall and wall minimum slide angle, process every contact in each collision, restore grounded vertical slope velocity, and retain tangential momentum along wooden rails. These fixes prevent the previous dead stops. Recover at the actual last grounded road checkpoint, before a missed gap.

## Track and presentation

- Level 60 remains Cotton Reel Run, Move Lab → Board 1. Preserve its accepted road shape: overall descent from 180 to 8, two gentle rises, broad continuous curves with minimum radius over 25 m and four brief walled squeezes.
- About 70% of the main road is unguarded. Early open road is 6.6 m wide; later open ribbons are 3.0–3.2 m, guarded deck 4.8 m, squeezes 1.75–1.85 m and passing bays 7.4/8.2 m. Brake on exposed later bends. Guarded banks carry speed smoothly.
- Floor and rails share matching physical vertices and curve frames. Bank sampling follows ordered track/Z coordinates. Keep the existing bank flattening at selected transitions without introducing alternate routes.
- Three real 5.5 m gaps require the small hop at normal race pace. **No tape shortcut meshes, alternate routes, shortcut signs or tape-driving logic.**
- A real wooden plank holds the pack through the countdown, then lifts 2.5 m over 0.65 s. A continuous starting trough keeps the pack on the road.
- Player is cyan; opponents are ruby, amber and violet. The clear, tinted glass shells have refraction, low roughness, polished clearcoat and internal coloured cat's-eye ribbons. Keep colours distinguishable in actual runtime lighting.
- Glass and internal swirls roll from physical surface distance/radius around the contact normal. Steering heading must not yaw their orientation. Conserve angular velocity in the air; clear it on reset/recovery. The charge pulse can squash the shell slightly, independently of spin.
- The wooden run floats in deep space. Replace workshop table/grid, pencils, reels and distant chest with a dark starfield/nebula, enormous shaded planets, a ringed world and animated shooting-star trails. Preserve readable wood, the release gate, finish arch and felt tray. Space effects are decorative and local to level 60.
- Use procedural sky/material geometry, not external stock images. The static sky supplies glass reflections; positional meteor trails animate separately, avoiding continuous reflection-map regeneration.
- Rolling audio is positional and follows actual grounded tangential speed. Faster is louder/higher; felt is softer. Fade in the air/at rest and stop on reset. Detect the actual supporting floor, including floor-snap contacts. Original wood/felt loops and their rebuild source live under `audio/sfx/` and `tools/audio/`.
- After the line, marbles continue moving/colliding into the 34 m felt-lined wooden receiver, flaring to 12 m. Its mouth matches road floor/bank/rails. Felt slows and retains the pack. Play a chime and show results after 3.2 s once the player reaches the tray. Keep camera behind motion and replace racing HUD instructions at the finish.

## Computer opponents

All three are competitive, with 36/35/34 m/s target paces, stronger correction, earlier braking for upcoming curvature and passing-lane changes on wide decks. They use contact charges when safe. Close racing should result from driving decisions, not rubber-banding, per-tick randomness or physics advantages.

The saved attempt count rotates the three strong styles between the fixed colours; no deliberately weak style remains. A fixed grid and identical inputs must replay deterministically. Verify every grid assignment finishes and jumps without recovery.

## Saves and verification

Scene: `scenes/levels/level_60_cotton_reel_run.tscn`; race implementation: `scripts/kart/`. Legacy kart class names remain internal. Keep the hidden on-foot player available for character choice/debug/Board 1 travel.

Production save is `user://kart.json`, course version **7**. Preserve wins, loss history, travel access and starts; clear obsolete best times from shortcut-enabled courses. Tests/previews use isolated process-specific saves.

Run the actual Godot 4.7.2 runtime (local engine source reference is newer, 4.8-dev):

```powershell
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 120 -- --autotest-level 60
```

Drive real bodies through input frames; never teleport a route past obstacles. Prove:

1. Main route in 60–120 s, no recovery, all rivals finish/jump and beat the conservative baseline. Lead rival beats the previous strongest driver's 7514-tick time. Recorded replay is identical.
2. One road collision strip, no alternate shortcut routes. Preserve open fraction, width range, rises, seams, bank contact, no-steer/no-brake rail flow and late braking-corner challenge.
3. Actual spin follows distance/radius, heading changes do not yaw a stationary marble, jumps retain angular motion, reset clears spin.
4. Actual wood/felt rolling texture, pitch/level versus speed, silence during air/rest/reset, real mixer output and no clipping. Verify a four-marble pack physically enters and stops inside the receiver, which matches road mouth vertices.
5. Preserve analogue RT/LT, chase placement, gap failure/success, gravity, charge/cooldown, jelly/felt, recovery, results, save/unlock and three-loss skip actually loading Board 1.

`--rival-check 1` / `2` test alternate grids. `--surface-check --full-throttle` stresses 36 m/s guarded coasting. `--sound-finish-check` isolates sound/receiver; add `--record-rolling` in a rendered window for actual mixer recordings. `--kart-look` and `--finish-look` capture presentation using isolated saves. Run existing movement, Board 1 and debug regressions. Pass is `AUTOTEST DONE ... failed=0`, with no script errors.

Inspect coloured glass, spin, the open road, shooting stars, giant planets and the physical finish visually. Automated results establish behaviour, not human enjoyment.

## Shared workspace and delivery

Do not touch biome levels, biome art or `PROGRESS.md`. Stage only owned files/lines by name; never add the whole tree, reset other work or force-push. When ready, pull, commit and push `main`, and tell the user to try **F2 → Cotton Reel Run**.
