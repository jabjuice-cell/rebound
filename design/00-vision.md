# Rebound — Vision

> Working title. A precision-hard 3D platformer where you curl into a ball, charge, and **rebound** off everything — and every hat you find gives you one new way to move.

## Pillars
1. **Hard from the first minute, never unfair.** Short brutal sections (10–30 s). Die → you are back at the section start in under 0.25 s. No lives, no game over, no death animation to sit through.
2. **One perfect bounce feels amazing.** The core verb (charged rebound) has a timing window. Hitting it is loud, bright and gives you more height. Chaining perfects is the skill ceiling.
3. **Every level hides something.** Each node has a main route plus notches, nooks and skyline secrets with readable tells. Secret-hunting is the reason to replay.
4. **Hats = new verbs.** Each hat adds exactly one new ability. Late levels demand two hats at once.
5. **Bright and juicy.** Glossy toy-like materials, saturated colour, bloom, particles on every landing, squash & stretch on everything.

## Decisions so far
| Topic | Decision |
|---|---|
| Engine | Godot 4.7, Forward+, Jolt physics, 120 Hz physics tick |
| Platform | PC + gamepad (controller-first) |
| Camera | **Mixed per section**: fixed/rail camera on precision sections, free orbit in hub/secret areas. The generator assigns it per section. |
| Transformations | **Hybrid**: Rebound Ball is always available; each node grants a hat that adds one verb. |
| Levels | **Fully procedural**, generated from rules and validated before play. |
| Structure | **World web**: pick any starting node; each teaches one hat. Nodes between two hats need both. See `03-world-web.md`. |
| Difficulty | **Precision-hard**: short sections, instant warp to section start. |
| Art | **Glossy toy-like**: soft PBR plastic/candy/jelly, bloom, heavy particles. |

## The gameplay loop
| Loop | Length | What happens | Why it feels good |
|---|---|---|---|
| Micro | 1–3 s | Jump → curl → charge → *perfect rebound* | Timing window, sound + flash + height reward |
| Section | 10–30 s | Attempt → die → instant warp → learn → clear | Zero downtime between attempts; "one more go" |
| Node | 5–15 min | Clear 5–8 sections, find secrets, earn the hat | New verb changes how you see every old level |
| Web | hours | Choose next node, unlock combo nodes, return to old nodes with new hats for return-secrets | Player-chosen path, metroidvania payoff |

### Banking (forgiving rules)
- Collectables picked up in a section are **banked when you reach the next section start**. Die and they reset with the section (like Celeste strawberries).
- Death count is shown only on the node-clear screen, as a badge of honour.
- Reaching a section start is the only checkpoint. There are no mid-section checkpoints.

## Collectables
| Name | Where | Purpose |
|---|---|---|
| **Glints** | Along the main route, 10–30 per section | Show the intended line, count toward node %, minor currency |
| **Tokens** | 3 per node: one notch, one nook, one challenge/skyline | Unlock web nodes beyond the first ring |
| **Return Tokens** | Need a hat from another node | Reason to revisit; shown as a locked ghost-token |
| **Lost Hats** | 1 per biome, very hidden | Cosmetic hats (no ability) |

## Document map
- `01-moveset.md` — base movement and the Rebound Ball
- `02-transformations.md` — hats: the ideas list, the recommended first ring, combos
- `03-world-web.md` — web structure and node rules
- `04-level-generator.md` — the generator pipeline and all four rule families
- `05-test-level.md` — TL-01 Proving Grounds + the Physics Gym
- `open-questions.md` — things still to decide
