# Marble-run racing: instructions for ChatGPT

## Current direction — joined cardboard run, sharp impacts and jump repel

User approved the driving feel as great on 2026-12-05. Latest requests: sharper/higher-detail planets; remove rolling sound and the B action; crisp crack sounds for side/ball collisions; A jump slightly repels very close marbles with a visual and sound; remove track stilts; add animated background variety; make the track look like cardboard pieces stuck together.

This supersedes the earlier rolling-loop, wooden-track and B-charge requirements. Preserve the accepted road, glossy coloured glass/spin, no shortcuts, broad banked bends, wide early road, small jumps, LT brake, RT accelerate, tough rivals, rising wooden release gate, finish tray and chase camera.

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
| Small jump + nearby repel | A | Space |
| Recover | Back | Backspace |

Combine equivalent analogue acceleration/brake inputs by maximum strength. Braking stops without reversing. Preserve on-foot actions, including curl triggers.

The camera follows the marble's **actual travel direction**, behind and above it. Human steering applies lateral force relative to momentum; acceleration follows that momentum. Holding forward is not a centre-line autopilot. Only rivals/test drivers read a desired road line.

Use shared `Rules.physics` gravity, slope gain and surface rules. Race-specific tuning lives in `data/rules/kart.json`. Do not alter `physics.json` or the on-foot controller. A makes a 0.75 m race-only hop. There is no B/Q race action. Each actual A jump emits one 0.34 s expanding ring and short pop, giving unfinished marbles within 2.1 m a horizontal outward impulse up to 2.4 m/s, smoothly fading over the outer range. Do not repeatedly repel during a single jump or affect distant balls. Equal-mass contacts exchange momentum. Jelly bounces; felt absorbs.

Race marbles disable CharacterBody floor-block-on-wall and wall minimum slide angle, process every contact in each collision, restore grounded vertical slope velocity, and retain tangential momentum along the guarded cardboard sides. These fixes prevent the previous dead stops. Recover at the actual last grounded road checkpoint, before a missed gap.

## Track and presentation

- Level 60 remains Cotton Reel Run, Move Lab → Board 1. Preserve its accepted road shape: overall descent from 180 to 8, two gentle rises, broad continuous curves with minimum radius over 25 m and four brief walled squeezes.
- About 70% of the main road is unguarded. Early open road is 6.6 m wide; later open ribbons are 3.0–3.2 m, guarded deck 4.8 m, squeezes 1.75–1.85 m and passing bays 7.4/8.2 m. Brake on exposed later bends. Guarded banks carry speed smoothly.
- Floor and rails share matching physical vertices and curve frames. Bank sampling follows ordered track/Z coordinates. Keep the existing bank flattening at selected transitions without introducing alternate routes.
- Three real 5.5 m gaps require the small hop at normal race pace. **No tape shortcut meshes, alternate routes, shortcut signs or tape-driving logic.**
- A real wooden plank holds the pack through the countdown, then lifts 2.5 m over 0.65 s. A continuous starting trough keeps the pack on the road.
- Player is cyan; opponents are ruby, amber and violet. The clear, tinted glass shells have refraction, low roughness, polished clearcoat and internal coloured cat's-eye ribbons. Keep colours distinguishable in actual runtime lighting.
- Glass and internal swirls roll from physical surface distance/radius around the contact normal. Steering heading must not yaw their orientation. Conserve angular velocity in the air; clear it on reset/recovery. The jump pulse can squash the shell slightly, independently of spin.
- Track surfaces are matte kraft cardboard pieces, with varied panel tones, fibrous grain, visible joints, adhesive patches across the seams, folded side creases and 0.24 m exposed corrugated edges. Adhesive joining patches are decorative; there are no tape shortcut routes. Keep the welded physical floor/rails smooth and unchanged.
- Remove all under-track and receiver stilts/legs. Keep the functional release gate and finish arch, with posts ending at the deck rather than extending underneath.
- The run floats through deep space. Background worlds are now high-tessellation 3D spheres (256 radial segments / 128 rings), shaded at full screen resolution with seven-octave cloud/terrain detail, storms, crater/ice variation and antialiased ring bands. Do not claim a baked image resolution: surfaces are procedural.
- Add actual parallax along the run, slow world rotation, an orbiting moon, 42 slowly tumbling asteroids spread over three course regions, three drifting nebula clouds and the shooting-star trails. Props are decorative, with no collisions. A static sky still supplies star/planet light for glass reflections without rebuilding its reflection map every frame. All effects are local to this race.
- Rolling/movement sound is removed, including the loop player/assets/source. Only real impact, jump and finish one-shots sound. Use `audio/sfx/marble-impact.wav` for sufficiently strong normal side contacts and closing ball contacts. Volume follows closing speed; suppress chatter while sliding and duplicate contact sounds with cooldowns. A jump uses its distinct `marble-jump-pulse.wav`. Keep original synthesis source under `tools/audio/` and leave shared on-foot audio alone.
- After the line, marbles continue moving/colliding into the 34 m felt-lined cardboard receiver, flaring to 12 m. Its mouth matches road floor/bank/rails. Felt slows and retains the pack. Play a chime and show results after 3.2 s once the player reaches the tray. Keep camera behind motion and replace racing HUD instructions at the finish.

## Computer opponents

All three are competitive, with 36/35/34 m/s target paces, stronger correction, earlier braking for upcoming curvature and passing-lane changes on wide decks. They use the same jump/nearby-repel action as the player at the gaps; no charge remains. Close racing should result from driving decisions, not rubber-banding, per-tick randomness or physics advantages.

The saved attempt count rotates the three strong styles between the fixed colours; no deliberately weak style remains. A fixed grid and identical inputs must replay deterministically. Verify every grid assignment finishes and jumps without recovery.

## Saves and verification

Scene: `scenes/levels/level_60_cotton_reel_run.tscn`; race implementation: `scripts/kart/`. Legacy kart class names remain internal. Keep the hidden on-foot player available for character choice/debug/Board 1 travel.

Production save is `user://kart.json`, course version **8**. Preserve wins, loss history, travel access and starts; clear obsolete best times from earlier control layouts. Tests/previews use isolated process-specific saves.

Run the actual Godot 4.7.2 runtime (local engine source reference is newer, 4.8-dev):

```powershell
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
C:/GameDesign/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 120 -- --autotest-level 60
```

Drive real bodies through input frames; never teleport a route past obstacles. Prove:

1. Main route in 60–120 s, no recovery, all rivals finish/jump and beat the conservative baseline. Lead rival beats the previous strongest driver's 7514-tick time. Recorded replay is identical.
2. One road collision strip, no alternate shortcut routes. Preserve open fraction, width range, rises, seams, bank contact, no-steer/no-brake rail flow and late braking-corner challenge.
3. Actual spin follows distance/radius, heading changes do not yaw a stationary marble, jumps retain angular motion, reset clears spin.
4. Actual fast unobstructed rolling is silent, B/Q causes no action, side/ball impacts produce one-shot cracks and sliding is quiet. Real jumps repel only very close balls once, show an expanding/fading ring and play a pop. Record real mixer output: silent rolling, nonzero impact/pop, no clipping. Verify a four-marble pack enters and stops inside the receiver, which matches road mouth vertices.
5. Preserve analogue RT/LT, chase placement, gap failure/success, gravity, jump/repel, jelly/felt, recovery, results, save/unlock and three-loss skip actually loading Board 1.

`--rival-check 1` / `2` test alternate grids. `--surface-check --full-throttle` stresses 36 m/s guarded coasting. `--effects-check` isolates impacts/jump/receiver; add `--record-effects` in a rendered window for actual mixer recordings. `--kart-look` and `--finish-look` capture presentation using isolated saves. Run existing movement, Board 1 and debug regressions. Pass is `AUTOTEST DONE ... failed=0`, with no script errors.

Inspect cardboard panels/adhesive seams/corrugation, the absence of stilts, coloured glass/spin, jump ring, the changing asteroid/nebula background, detailed moving planets and the physical finish visually. Automated results establish behaviour, not human enjoyment.

## Shared workspace and delivery

Do not touch biome levels, biome art or `PROGRESS.md`. Stage only owned files/lines by name; never add the whole tree, reset other work or force-push. When ready, pull, commit and push `main`, and tell the user to try **F2 → Cotton Reel Run**.
