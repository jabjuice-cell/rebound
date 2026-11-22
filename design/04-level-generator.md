# 04 — Level Generator

Levels are fully procedural, so the rules **are** the level design. The generator turns a node spec + seed into a level, then proves the level is beatable before anyone plays it.

## Pipeline
```
seed + node spec (web.json)
  1. Plan       → section list: count, tier curve, camera mode, verb focus, biome per section
  2. Route      → 3D spline path for each section (the "golden line"), start/end pads
  3. Beats      → fill the route with challenge beats from the beat library (grammar)
  4. Solve      → place platforms/hazards for each beat inside the verb envelopes
  5. Secrets    → carve notches, nooks, skyline routes off the golden line
  6. Dress      → biome kit pieces, props, lighting, VFX — outside the play volume
  7. Playtest   → bot solves, measures fairness + trickiness, tunes beats; fail → new sub-seed
  8. Build      → Godot scene (meshes, collision, triggers), cached by seed
```
Each step is a pure function of `(seed, inputs)` so any step can be re-run and debugged alone.

## Core concept: the play volume
Everything the player can touch on the golden line, plus every jump arc between, plus a **camera lane** (the space between the camera and the player for that section). Dressing, props and secrets' geometry may **never** intrude into the play volume. This one rule protects readability.

---

## Rule family 1 — Platforming rules (`data/rules/platforming.json`)
These keep every jump physically possible and fair. They are computed from `physics.json` + `pieces.json`, never typed in by hand.

**Envelopes.** For each verb set (e.g. *base*, *base + tiddlywink*) the generator computes a reach envelope: the set of `(horizontal distance, height change)` reachable from a takeoff, by simulating the movement equations. A gap is legal only if it fits inside the envelope **shrunk by the tier margin**:

| Tier | Max use of envelope | Min landing size (fixed cam) | Min landing size (free cam) | Max precision beats before rest |
|---|---|---|---|---|
| 1 | 70 % | 3.0 m | 3.5 m | 6 |
| 2 | 78 % | 2.4 m | 3.0 m | 5 |
| 3 | 85 % | 1.8 m | 2.4 m | 4 |
| 4 | 90 % | 1.4 m | 2.0 m | 4 |
| 5 | 94 % | 1.0 m | 1.6 m | 3 |

Other platforming rules:
- **Depth penalty**: jumps along the camera's view axis need landings 1.5× larger in free cam (depth is hard to judge). Fixed cam picks an angle that shows the jump side-on where possible.
- **Clear arcs**: no ceiling, prop or hazard inside a jump arc's capsule (+0.3 m clearance).
- **Takeoff run-up**: a jump that needs full speed must have ≥ run-up distance on the takeoff platform (computed from accel).
- **No blind landings**: the landing must be visible from the takeoff point with the section's camera.
- **Shadow always**: every landing surface must receive the player's blob shadow (no transparent floors without a marker).
- **Rebound beats** budget energy: a chain of N rebounds must work with *good* rebounds at tiers 1–3; at tiers 4–5 a beat may require perfects, but at most 3 in a row.
- **Moving platforms**: period between 1.5 s and 5 s; always one full cycle visible from the takeoff spot.
- **Hazard spacing**: at least 0.6 m between a hazard and the nearest required landing spot at tier 1, down to 0.25 m at tier 5.

## Rule family 2 — Design rules (`data/rules/design.json`)
These make a level feel *designed*, not random.

- **Section shape — teach → test → twist → finale** across a node:
  - *Teach*: the new verb in a safe-ish setting (still tier 2, death costs only seconds).
  - *Test*: same verb, tighter, combined with the Marble.
  - *Twist*: the verb in a new context (moving, inverted, timed).
  - *Finale*: the last section chains everything the node has taught.
- **Within a section — rhythm**: alternate *tension* beats (precision) and *release* beats (a fast roll, a big satisfying launch). Never more than the tier's max precision beats in a row.
- **Every section uses each required verb at least once**; combo nodes need ≥ 2 beats that use **both verbs in one airborne moment**.
- **Sightline**: from a section's start pad, the end pad (or a landmark above it) is visible. Players always know where they are going.
- **Pip lines**: pips trace the intended line through tricky beats — they teach without text.
- **Length**: 10–30 s for the ghost run, varying across a node (no two long sections in a row).
- **Camera assignment**: precision-heavy section → fixed/rail cam; open or secret-heavy section → free cam. The camera choice feeds back into platforming rules (landing sizes, depth penalty).
- **Novelty**: the same beat type may not appear twice in a row; across a node, each beat type at most 3×.
- **Landmarks**: each section gets one large biome landmark for orientation (giant tree, ferris wheel).

## Rule family 3 — Biome rules (`data/rules/biomes/*.json`)
A biome decides **how things look**, never how they play. One file per biome.

- **Palette**: 5 key colours + sky gradient + fog colour. All saturated; hazard red and jelly pink are reserved and not used for decoration.
- **Kit**: which module meshes to use for each platform type (flat, slope, pillar, thin beam, moving) with snap sockets. Early on these are procedural rounded-box primitives with biome materials.
- **Props**: each prop has placement rules — `zone` (edge, underside, background, vista), `density`, `min_distance_from_path`, `max_slope`, `cluster` size, and `may_occlude_camera_lane: false`.
- **Scatter**: Poisson-disk sampling in dressing zones only (outside the play volume).
- **Lighting & VFX**: time of day, sun angle, bloom strength, ambient particles (pollen, sparks, fizz), landing-puff colour.
- **Surface language override is forbidden**: jelly, felt, ice, glass, hazard and piece surfaces look the same in every biome (see `01-moveset.md`).
- **Blending**: combo nodes interpolate palettes across sections and mix the two props lists.

## Rule family 4 — Secret rules (`data/rules/secrets.json`)
Secrets are carved *off* the golden line after it is built.

| Type | What it is | Typical tell |
|---|---|---|
| **Notch** | A small alcove cut into the side or underside of a main-path platform; reach by a drop + wall rebound back up | A single out-of-place prop, a pip visible at the edge |
| **Nook** | A hidden space behind geometry that occludes the camera; reach by going "behind" | A gap in a repeating prop pattern, a faint sound |
| **Skyline** | High above the section; needs a perfect-rebound chain or advanced tech | Pips floating up into the sky |
| **Breakable** | Glass or cracked wall | Visible cracks, hollow sound on landing nearby |
| **Bonus route** | A harder parallel route that rejoins the main path | A fork with a visible but tricky first jump |
| **Return** | Needs a piece from another board | Ghost-token visible behind a piece surface |

Rules:
- Every secret has a **tell within 8 m** of the golden line.
- Secrets are **never on the critical path** — skipping them never blocks progress.
- Every secret must pass the validator with the node's verbs (except Return secrets, validated with their required piece).
- A secret may be one-way: grabbing the token and then dying is fine because instant warp returns you. But the token is banked only if you **reach the next section start** — so most secrets need a way back to the main route.
- Per node: exactly 1 notch, 1 nook, 1 skyline-or-challenge Token; 0–2 Return Tokens.
- Secrets get harder than the main route: +1 tier for platforming rules.

---

## Validation and tuning (step 7): the playtester
Full design in **`07-playtester.md`**. In short:
1. **Reachability graph** (fast pre-check): nodes = surfaces, edges = moves allowed by the envelope (with tier margin). There must be a path start → end using only allowed verbs. Every token must be reachable (and returnable, unless flagged one-way).
2. **Simulated solve**: the Test Pawn bot drives the real player controller headless and finds an exact input solution for each section.
3. **Fairness and trickiness**: it measures each input's execution window and runs human-noise profiles. A section must be fair (window floor, telegraphed, no softlocks, pieces required) and tricky (window ceiling, no difficulty spikes, the obvious route fails).
4. **Tuning loop**: the generator's beat parameters are nudged until the measured numbers land in the tier band. If that fails, the section is regenerated from a new sub-seed.

## Beat library (first draft)
Each beat is a parametric template: inputs = verbs, tier, envelope; outputs = surfaces + hazards.

| Beat | Verbs | Description |
|---|---|---|
| `gap_jump` | base | Simple gap, sized by envelope |
| `stairs_up` | base | Rising platforms, shrinking with tier |
| `roll_slope` | marble | Downhill roll into a pop long jump |
| `charge_launch` | marble | Charge on a pad, launch across a long gap |
| `rebound_pit` | marble | Slam into a pit floor, rebound up to a ledge higher than you fell from |
| `chimney` | marble | Two walls, wall-rebound upward |
| `jelly_stairs` | marble | Jelly pads at rising heights, chain perfects |
| `felt_trap` | marble | Felt patch in a rebound chain — must pop out before it |
| `hazard_corridor` | base | Spikes on floor/ceiling, timed jumps |
| `mover_ride` | base | Moving platforms |
| `glass_drop` | marble | Glass floor; slam through to the route below |
| `track_*` | marble | Marble-run track pieces (curved wall, loop, funnel, tipper...). See `08-marble-run.md` and `data/rules/track_pieces.json` |
| *piece beats* | per piece | Defined with each piece's `asks_with` entries |

## Godot architecture
```
scripts/generator/
  level_generator.gd      # pipeline driver: run(seed, node_spec) -> LevelData
  rng.gd                  # deterministic RNG with named sub-streams (route, beats, dress...)
  envelope.gd             # computes reach envelopes from physics.json + pieces.json
  planner.gd              # step 1
  router.gd               # step 2 (Curve3D golden line)
  beats/                  # one script per beat type
  secrets.gd              # step 5
  dresser.gd              # step 6
  validator.gd            # step 7: reachability pre-check, then hands off to scripts/playtester/
  builder.gd              # step 8 -> PackedScene
scenes/gym/generator_preview.tscn   # type a seed + node, fly around, toggle play-volume overlay
```
- `LevelData` is a plain data object (surfaces, beats, secrets, dressing). It can be saved as JSON for bug reports and diffed between seeds.
- Named RNG sub-streams mean changing dressing never changes the platforming.
