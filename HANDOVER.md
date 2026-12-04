# Handover: Rebound

For the next Claude picking up this project. Read this first, then `CLAUDE.md` (project rules) and `C:\GameDesign\CLAUDE.md` (workspace rules). Last updated 2026-11-22.

## What this is
**Rebound** (working title) is a precision-hard 3D platformer in **Godot 4.7.2** (Forward+, Jolt physics, 120 Hz physics tick), PC + gamepad first.

- **Setting:** a game designer's workbench. Every level is a prototype board game.
- **Hero:** a **Pawn** who gets "promoted" into board-game pieces.
- **Always-available move:** curl into a **Marble** that rebounds off everything.
- **Levels:** meant to be **fully procedural**, generated from rule files and proven fair by an **automated playtester** bot before anyone plays them.

- Repo: `C:\GameDesign\rebound`, private GitHub repo `jabjuice-cell/rebound`, branch `main`. Your account needs access to it to pull.
- Engine binaries: `C:\GameDesign\Godot_v4.7.2-stable_win64.exe` and `..._console.exe`
- Engine source for API checks: `C:\GameDesign\godot-master` (4.8-dev, read-only reference)

## Where things stand
- **One character, Knit, with a craft tool wheel** (LB): pins, spare buttons, snap, sticky tape, scissors (paint locked). B uses the tool on foot, X is the yarn (pins). See `design/13-crafts.md`.
- **Knit is locked to the user's reference art** (a crocheted mustard yarn creature with button eyes; see `design/13-crafts.md`). Proposed direction: one character, Knit, with a craft **tool wheel** instead of several characters. The current build has Knit (pins fired from first person on B, X pulls pins, pin swings), Button (snap blink, spare buttons) and Taw, plus the arena craft yard (cork, paper flap, felt crate, sticky tape).
- **Three characters** (see the table in `design/12-character.md`): Knit is fast (charge, pin moves on X), Dama is precise (blink, checkers), Taw is the old all-rounder. RB / Tab toggles the ball.
- **Characters:** **Knit** (a yarn ball creature, the default) has every move plus a yarn tail that points charges, a rolling yarn trail, and the pivot-pin swing (hold Y / F as the ball). **Taw** (a living glass marble with fold-out wooden limbs, built from shapes in code with procedural animation) keeps the old move set. Switch on the arena pedestals. Capture frames with `--write-movie <file.png> --fixed-fps 30 -- --autotest --no-ui`.
- **Design:** a broad first pass covering vision, moveset, pieces, world web, generator rules, playtester, marble-run track, bullet hell, game feel and setting. Everything is in `design/` (start at `design/00-vision.md`).
- **Playable:** one hand-built test level, **TL-00 Move Lab** (the main scene). It has 10 sections plus a practice arena (walk *backwards* off the start pad).
- **Not built yet:** the level generator, the playtester, the world web / pinboard hub, enemies, menus, assist options, ledge assist, real art.
- **Not verified:** nobody has hand-played every gap in TL-00. The scripted autotests pass, but gap sizes may need tuning by feel.

## Decided (don't re-ask these)
| Topic | Decision |
|---|---|
| Camera | Mixed per section: fixed/rail on precision parts, free orbit elsewhere (`CameraRig` + camera zones) |
| Difficulty | Precision-hard, short sections (10–30 s), instant warp to the section start on death, no lives |
| Structure | A world web shown as a pinboard: pick any first board; boards between two pieces need both. **Provisional**, because the piece ring isn't chosen yet |
| Art | Glossy toy-like: fresh paint, varnish, acrylic, glitter, bloom, lots of particles |
| Setting | The Designer's Workshop (`design/06-setting.md`) |
| Hero | A Pawn who promotes into pieces |
| Decided pieces | **King** (blink) and **Checker** (stack & drop). Everything else is a *candidate* (`design/02-pieces.md`) |
| Marble | Hold RT **or LT** to curl. A jumps; **tap A at impact** (0.15 s before or after) for a Perfect; untapped walls bounce, untapped floors land. **B (hold) = charge** on the ground or in the air, horizontal only, strong. **Slam removed**; jelly bounces the ball high instead. Arcade steering with hard brakes |
| Buttons | As the **Pawn**: B = King's Step, X = Checker, A = jump + double jump. As the **Marble**: B = charge, A = jump/tap. Pieces only work as the Pawn |
| King | King's Step: a very fast **zip** (about 0.06 s) in the exact stick direction with a gold ghost trail. It passes through thin bars, shortens itself or steps up instead of failing, carries through bullet walls, **snaps onto an aimed checker**, and buffers presses during its 0.3 s cooldown (a gold disc fills clockwise on the character). It also keeps "can't move into check" |
| Checker | Picked up by landing on or rolling over it (max 8), shown on a **big HUD counter** (not on the head). As the Pawn, X drops one: mid-air just ahead of your feet, on the ground 1.6 m in front. 1.7 m across. Two stacked = "kinged" spring jump. Resets on death |
| Wall rebound | A sharp **crack** sound. Each perfect in a row plays the next note of a major scale (`design/10-game-feel.md`) |
| Bullet hell | Rook turrets fire deterministic patterns; you blink *through* bullet walls (`design/11-bullet-hell.md`) |
| Assist mode | Yes, as separate toggles. Designed, not built |
| Ghost | The playtester's solution route can be watched after 20 deaths in a section (designed) |

## Controls (gamepad / keyboard)
| Input | Pawn | Marble |
|---|---|---|
| L-stick / WASD | Move | Steer (flick the other way = brake) |
| R-stick / Arrows | Camera | Camera |
| A / Space | Jump (hold = higher), again in the air = double jump | Jump. Any impact: tap = PERFECT |
| RT or LT / Shift or Ctrl (hold) | Curl into the Marble | Release in the air = pop |
| B / Q | King's Step (0.3 s cooldown: a gold disc on the character fills clockwise) | Hold = charge, release = launch / flat dash (horizontal only, never auto-fires) |
| X / E | Checker: air = drop just ahead, ground = toss ~3 m ahead | Same as B: hold = charge |
| Back / Backspace | Restart section | |
| Esc | Quit | |

## Code map
```
project.godot                    autoloads: Rules, InputSetup; main scene: TL-00
data/rules/physics.json          SINGLE source of truth for movement numbers (never hard-code them)
data/rules/*.json                generator rule families + playtester.json + track_pieces.json
data/pieces/pieces.json          pieces: status (decided/candidate), params, reach envelopes
data/web/web.json                world web (PROVISIONAL until the ring is chosen)
scripts/core/rules.gd            loads the JSON, derives gravity / jump velocity
scripts/core/input_setup.gd      registers input actions in code
scripts/player/input_frame.gd    one tick of input
scripts/player/*_input_source.gd Human (pad/keys) and Scripted (autotests / future playtester)
scripts/player/player.gd         Pawn + Marble + King + Checker controller, visuals, sounds
scripts/camera/camera_rig.gd     orbit camera, camera zones, shake, blink FOV kick
scripts/ui/hud.gd                section help (top-left), status (top-right), pops, controls card
scripts/world/level_builder.gd   builds geometry/triggers in code + inner node classes
scripts/world/bullet_emitter.gd  rook turrets: fixed-tick bullets, MultiMesh, direct hit-tests
scripts/world/move_lab.gd        TL-00 layout, sections, arena, banking, autotests
audio/sfx/crack.wav, chime.wav   copied from C:\GameDesign\sound-library
audio/sfx/whizz.wav             charge launch (from sound-library, Airborne Sound whoosh); snip.wav = scissors, synthesised by art/audio/gen_snip.py
art/blender/build_button.py      the spare-button platform model (art/models/button.glb); build_knit.py = Knit (teddy-bear proportions)
art/blender/build_scissors.py    the scissors model (two halves, half_a / half_b, turning on the screw)
art/models/knit.glb              Knit; the ears are their own mesh ("knit_ears") so a character maker can swap them later
```
**After merging new art or sound, run `--headless --import` in the checkout you play from**, or Godot can't load the new files (buttons went invisible, sounds silent).

**Pins:** X = aim (free look, nearly straight up), **RT / Shift fires at the crosshair**, X again stops. No auto-aim; the green ring only shows while aiming at something a pin sticks in. X with the pin out yanks it back (`LevelBuilder.yank` / `return_pin`, visual only). Scripts aim with `InputFrame.aim_at` (the `"fire"` input needs a `value` point).
**Ball dash:** up to 32 m/s, flies flat (`charge_glide`), always springs off walls (`dash_rebound`). Landing pads lower than the launch need a catch net (`LevelBuilder.net`, thin layer) hung above head height; `--autotest-gaps` checks full charges.
**Bullet rule:** two turrets' patterns must stay `design.json` `bullets.min_pattern_gap` apart. `rook_turret()` pulls a spiral in if not, and the Move Lab autotests check it.
**Look:** tilt-shift (`shaders/tilt_shift.gdshader`, off while aiming) and mirror-steel bearings (`shaders/chrome.gdshader`).
**Loom threads** replace the old blink bars (`LevelBuilder.bars()` builds them: same collision, rainbow warp threads on a wooden frame, they twang). **Bullets are chrome ball bearings** with a glowing ring in the bullet colour. **Buttons** come in six modelled styles (`build_button.py`) and 16 colours, bright and dark, and boing when landed on. The **marble run** (`trough()`) is one smooth swept plastic mesh with trimesh collision; a felt bumper at the exit soaks up the speed.
**Pawn moves (Y / F in the air):** stick held = En Passant, a quick 1.8 m side-hop any way with a little lift; stick neutral = Tap Down, a straight 25 m/s stamp whose landing shockwave (2 m) bumps buttons and breaks glass. Each once per airtime; both count in combos. Numbers in `physics.json` `pawn_moves`; test `--autotest-pawn`.
**Combos:** every air move (double jump, blink, curl, air charge, perfect, pop, swing) works once per airtime; landing, a perfect or a swing fling refreshes them. An air blink ends with a small hop, presses during a blink are buffered, and chains of 2+ ring up the scale with a call-out ("COMBO x5!" on landing).

**Collision layers:** 1 = world, 2 = player, 4 = thin (the King blinks through), 8 = hazards.
**Groups:** `level`, `player`, `resettable` (has `reset()`, called on death), `emitter`, `placed_checker`, `kinged`, `felt`, `jelly`, `glass`.

**Architecture rule:** the controller only reads `InputFrame`s from an `InputSource`, at a fixed tick, with no randomness in gameplay. That determinism is what lets the playtester drive the real controller. Keep it that way.

## How to run and test
```powershell
& "C:\GameDesign\Godot_v4.7.2-stable_win64.exe" --path "C:\GameDesign\rebound"
```
Headless checks (each must end with `AUTOTEST DONE` and print no `SCRIPT ERROR`):
```powershell
& "C:\GameDesign\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\GameDesign\rebound" -- --autotest
```
The other runs are `--autotest-pieces`, `--autotest-bullets`, `--autotest-arena` and `--autotest-runner`. What each checks is listed in `design/05-test-level.md`.

**Gotcha:** after adding a new `class_name` script, run `--headless --path . --import` once first. Otherwise other scripts fail with "Could not resolve external class member".

## Working with the user
- They are designing the game and like to be **asked questions with clear options and a recommendation**. They often answer with their own twist, so read their answers closely.
- Keep explanations plain. **They don't follow git.** Per the workspace rules, when work is ready to try: commit to `main`, push, and tell them in one sentence that the latest version is on `main`.
- Board-game pieces and boards must be **generic classic games**. Never copy a branded game's name, art or rules.
- Before relying on a Godot API, check it against `C:\GameDesign\godot-master/doc/classes/<Class>.xml` (the engine source is newer than the 4.7 target, so watch for version skew).

## Open questions (full list in `design/open-questions.md`)
0. **Main character:** **Taw** (a living shooter marble with fold-out wooden limbs) is chosen and built as a procedural prototype; see `design/12-character.md`. Next is a Blender model and rig.
1. Which pieces complete the ring, and is it 6 or 8? Recommended: King, Checker, Knight, Die, Reversi *or* Coin, Spinning Top. The Bishop is also written up.
2. When more pieces are decided, which buttons do they get (Y is free), or do boards choose which pieces are active?
3. Adopt the proposed Pawn moves En Passant (side-hop) and Tap Down (stamp shockwave)?
4. Is the King's "can't move into check" too forgiving for a precision-hard game?
5. Is the designer ever seen or heard?

## Suggested next steps
1. **Hand-tune TL-00** with the user's feedback (gap sizes, steering feel, tap window, bullet rhythm).
2. **Ledge assist** and **assist options**: both are designed in `design/01-moveset.md` and still missing.
3. **First playtester slice:** a reachability check and a scripted solve of one TL-00 section using `ScriptedInputSource` (`design/07-playtester.md`).
4. **First generator slice:** generate one section from the beat library in `design/04-level-generator.md` using `LevelBuilder`, then validate it with the playtester.
5. Once the ring is chosen, rebuild `data/web/web.json` and `design/03-world-web.md`.
