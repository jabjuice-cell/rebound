# Rebound — Vision

> Working title. A precision-hard 3D platformer set on a game designer's workbench. You are a **Pawn** testing prototype board games: curl into a **Marble**, charge, and **rebound** off everything. Every board you clear **promotes** you into a new piece with a new way to move.

## Pillars
1. **Hard from the first minute, never unfair.** Short brutal sections (10–30 s). Die → you are back at the section start in under 0.25 s. No lives, no game over, no death animation to sit through.
2. **One perfect bounce feels amazing.** The core verb (charged rebound) has a timing window. Hitting it is loud, bright and gives you more height. Chaining perfects is the skill ceiling.
3. **Every board hides something.** Each board has a main route plus notches, nooks and skyline secrets with readable tells. Secret-hunting is the reason to replay.
4. **Pieces = new verbs.** Each piece adds exactly one new ability. Late boards need two pieces, swapped instantly.
5. **Bright and juicy.** Glossy toy-like materials (fresh paint, varnish, acrylic, glitter), bloom, particles on every landing, squash & stretch on everything.
6. **Tricky but provably fair.** An automated playtester (the designer's Test Pawn) plays and tunes every board before you do.

## Decisions so far
| Topic | Decision |
|---|---|
| Engine | Godot 4.7, Forward+, Jolt physics, 120 Hz physics tick |
| Platform | PC + gamepad (controller-first) |
| Setting | **The Designer's Workshop**: levels are prototype boards on a workbench. See `06-setting.md`. |
| Hero | **The Pawn**, who is promoted into new pieces |
| Camera | **Mixed per section**: fixed/rail camera on precision sections, free orbit in the hub and secret areas. The generator assigns it per section. |
| Transformations | **Board game pieces.** The Marble is always available; each board promotes you into one piece. See `02-pieces.md`. |
| Combining | **Instant swap** at any moment on multi-piece boards, keeping momentum |
| Levels | **Fully procedural**, generated from rules, then solved and tuned by the playtester |
| Structure | **World web** on the designer's pinboard: pick any first board; boards between two pieces need both. See `03-world-web.md`. |
| Difficulty | **Precision-hard**: short sections, instant warp to section start |
| Art | **Glossy toy-like** |
| Ghost | The playtester's solution can be watched after **20 deaths** in a section |
| Marble | **Hold RT** to curl. Two signature moves: the **perfect rebound** and the mid-air **Air Charge** |
| Pieces | Decided: **King** (blink) and **Checker** (stack & drop). The rest are candidates (`02-pieces.md`) |
| Assist | Yes: separate toggles (game speed, wider windows), never changes layouts |

## The gameplay loop
| Loop | Length | What happens | Why it feels good |
|---|---|---|---|
| Micro | 1–3 s | Jump → curl → charge → *perfect rebound* | Timing window, sound + flash + height reward |
| Section | 10–30 s | Attempt → die → instant warp → learn → clear | Zero downtime between attempts; "one more go" |
| Board | 5–15 min | Clear 5–8 sections, find secrets, earn the promotion | New verb changes how you see every old board |
| Web | hours | Choose the next board, unlock combo boards, revisit old boards with new pieces for return secrets, beat the Test Pawn's times | Player-chosen path, metroidvania payoff |

### Banking (forgiving rules)
- Collectables picked up in a section are **banked when you reach the next section start**. Die and they reset with the section.
- The death count is shown only on the board-clear screen, as a badge of honour.
- Reaching a section start is the only checkpoint. There are no mid-section checkpoints.
- After 20 deaths in a section you can **watch the Test Pawn's ghost** solve it.

## Collectables
| Name | Where | Purpose |
|---|---|---|
| **Pips** | Along the main route, 10–30 per section (gold dots, like on dice) | Show the intended line, count toward board %, minor currency |
| **Tokens** | 3 per board: one notch, one nook, one challenge/skyline | Unlock boards beyond the first ring |
| **Return Tokens** | Need a piece from another board | Reason to revisit; shown as a locked ghost-token |
| **Paint Pots** | 1 per board, very hidden | Cosmetic paint jobs for the Pawn and its pieces |
| **Gold Pins** | Beat the Test Pawn's time on a board | Shown on the pinboard |

## Document map
- `01-moveset.md`: base movement and the Marble
- `02-pieces.md`: pieces (transformations), instant swap, combos and the bench list
- `03-world-web.md`: web structure and board rules
- `04-level-generator.md`: generator pipeline and the four rule families
- `05-test-level.md`: TL-01 Proving Grounds and the Physics Gym
- `06-setting.md`: the Designer's Workshop
- `07-playtester.md`: the automated playtester
- `08-marble-run.md`: marble-run track pieces and adhesion physics
- `09-board-game-moves.md`: Air Charge, proposed Pawn moves, more piece ideas, board objects
- `10-game-feel.md`: the wall crack, rebound and blink feedback
- `11-bullet-hell.md`: rook turrets and blink-through bullet patterns
- `13-crafts.md`: Knit's craft tools (pins, buttons, tape, scissors, paint), soft materials, paint worlds
- `14-variety-modes.md`: kart races between biomes, mini-games and bonus levels
- `12-character.md`: main character concepts (recommended: Taw, a living marble) and the animation plan
- `boards/01-sewing-box.md`: Board 1, The Sewing Box (six sections, tokens, secrets; built in `scripts/world/board_sewing_box.gd`)
- `open-questions.md`: things still to decide
