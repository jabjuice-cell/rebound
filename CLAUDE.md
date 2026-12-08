# Rebound — project notes

Precision-hard 3D platformer, Godot 4.7 (Forward+, Jolt, 120 Hz physics). PC + gamepad first.
Setting: a game designer's workshop; you are a Pawn promoted into board game pieces. Always-available move: the Marble.
Also follow `C:\GameDesign\CLAUDE.md` (engine source reference, git workflow).

## Where things are
- `design/` — design docs. Start at `design/00-vision.md`. Undecided items live in `design/open-questions.md`.
- `design/chatgpt/` — biome plan, art instructions and level guide for ChatGPT; `PROGRESS.md` shows how far it is. Test any level with `--autotest-level N`.
- `data/rules/physics.json` — **single source of truth** for movement numbers (foot, marble, track adhesion). The player controller, the level generator AND the playtester all read it. Never hard-code a jump height or speed anywhere else.
- `data/rules/*.json` — generator rule families: platforming, design, secrets, track_pieces, biomes/; plus playtester.json.
- `data/pieces/pieces.json` — piece (transformation) definitions, swap rules, and each piece's reach envelope.
- `data/web/web.json` — the world web / pinboard (boards, unlocks, which pieces each board needs).
- `data/levels/` — hand-authored level specs written in the generator's beat vocabulary (test fixtures).
- `scripts/generator/` — level generator pipeline. `scripts/playtester/` — automated playtester. `scripts/player/`, `scripts/pieces/`, `scripts/camera/` — gameplay.

## Rules of thumb
- Every generated level must be solved and pass the playtester's fairness rules before it is shown to a player.
- The playtester drives the real player controller through an `InputSource`. Keep the controller deterministic: fixed tick, no frame-time dependence, no randomness, input only via `InputFrame`.
- Generation is deterministic: `hash(world_seed, node_id, generator_version)`. Same inputs → same level.
- Surface language is global, not per-biome: jelly / felt / glass / hazard / piece surfaces look the same in every biome.
- Pieces and boards are generic classic games — never copy a branded game's name, art or rules.

## Running
- Godot: `C:\GameDesign\Godot_v4.7.2-stable_win64.exe` (console build alongside). Main scene: TL-00 Move Lab.
- Headless smoke tests: `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --autotest` (also `--autotest-pieces`, `--autotest-bullets`, `--autotest-arena`, `--autotest-runner`, `--autotest-yarn`, `--autotest-swing`, `--autotest-crafts`, `--autotest-tape`, `--autotest-tools`, `--autotest-facing`, `--autotest-bridge`, `--autotest-paint` (paint brush: felt pad to jelly, Marble bounces high), `--autotest-fall` (fall off, respawn, must face away from the camera), `--autotest-pawn` (side-hop + stamp), `--autotest-aim` (dash rebound), `--autotest-knit` (Knit's needle: X thrust, RT spear, RT-on-ground unravel, needle eye, guide holes), `--autotest-gaps` (full charge over every gap), `--autotest-balloons` (balloon enemies: pin bursts, Yeo-Yo Punch scatters + stuns, touch kills, reset restores), `--autotest-taw` (Taw: always the ball, RT air charge + launch, bounce combo, blink, slam), `--autotest-character` (babble voices deterministic, death bark subtitle, 6 s idle animation per character cancelled by input), `--autotest-yeoyo` (Yeo-Yo: Knit's moves in a yo-yo body with a cord; `-- --character yeoyo` works with any run, e.g. `--autotest-board --character yeoyo`), `--autotest-board` (Board 1: solves every section + token routes); `-- --board 1` starts straight in Board 1; look checks: `--autotest-pose [--dama] --no-ui` with `--write-movie`). Also `--autotest-tape`, `--autotest-paint`, `--autotest-pawn`, `--autotest-fall`, `--autotest-menu` (opening choice → Board 1), `--autotest-debug` (debug menu: F2 or both stick clicks; switches character and level. New characters go in `Player.CHARACTER_NAMES`, new levels in `BoardBase.LEVEL_NAMES`). They must finish with `AUTOTEST DONE ... failed=0` and no script errors; each prints `CHECK OK/FAIL` lines and exits with code 1 if any check failed. New scenarios must `check()` real outcomes (positions, groups, feedback via `seen()`), not just print.
- HUD: section hints show only their first line (put the one thing to do there); the rest is behind Help (Start / H). The bottom-left prompt is built from the player's form + tool in `Hud.prompt_for`.
- Levels are built in code with `scripts/world/level_builder.gd`; collision layers: 1 world, 2 player, 4 thin (King blinks through), 8 hazards.
