# 01 — Moveset

All numbers live in `data/rules/physics.json`. The values here are **starting points** to be tuned in the Physics Gym (`05-test-level.md`). The generator reads the same file, so tuning a jump automatically re-tunes every generated gap.

## Controls (gamepad, Xbox labels)
| Input | On foot | In ball |
|---|---|---|
| Left stick | Run | Steer / roll |
| Right stick | Camera (free-cam sections only) | Camera |
| **A** | Jump (hold = higher) | Ground: hold to **charge**, release to **launch**. Air: tap to **prime** a rebound |
| **RT** (hold) | Curl into ball | Release = **pop** out (small hop, keeps momentum) |
| **LT** | — | **Slam** straight down |
| **X** | Hat ability (slot 1) | Hat ability (slot 1) |
| **B** | Hat ability (slot 2, combo nodes) | Hat ability (slot 2) |
| Back/View | Instant restart section | |

## On foot
- Run 8 m/s, quick accel, full air control.
- Jump 2.2 m (variable: release early = ~1.1 m). Faster fall than rise (heavier, snappier arcs).
- **Coyote time** 0.10 s, **jump buffer** 0.12 s.
- **Ledge assist**: if your feet are within 0.25 m below a ledge top on the way down, you are nudged up onto it. Forgiving without being a ledge grab.
- No double jump. Extra air verbs come from hats — that is what makes each hat feel valuable.

## The Rebound Ball (always available)
The signature move. Curl into a ball, then turn falling into bouncing.

| Verb | How | Result |
|---|---|---|
| **Curl** | Hold RT | Become a ball. Rolls with momentum, faster downhill, less grip. |
| **Charge launch** | In ball on ground, hold A (up to 0.6 s), release | Launch along stick direction, 10 → 18 m/s by charge. Like a spin-dash. |
| **Prime** | In ball in the air, tap A | Ball glows. Next surface you touch, you rebound off it. |
| **Perfect rebound** | Prime within **0.10 s** before contact (0.03 s late grace) | Rebound at 115 % of incoming speed + small boost. Big flash, chime, screen-pulse. |
| **Good rebound** | Prime 0.10–0.35 s before contact | Rebound at 85 %. Energy slowly dies away. |
| **Passive bounce** | No prime | 35 %. You basically just land. |
| **Slam** | LT in the air | Drop fast (25 m/s). Slam + perfect = convert height into a big rebound. |
| **Wall rebound** | Primed ball hits a wall | Reflect off it. Perfect adds +1.5 m of height → climb chimneys wall-to-wall. |
| **Pop** | Release RT in the air | Uncurl with a 1.2 m hop, keep horizontal speed → long jumps. |

### Why it is satisfying
- **Chaining**: perfects gain energy, goods lose it. A chain of perfects is the skill ceiling; goods are the forgiving floor.
- **Readable timing**: while primed, a **contact ring** on the predicted landing spot shrinks to zero at the moment of impact. Tap when it closes. Fair, rhythm-game feel, works with fixed and free cameras.
- **Energy cap**: rebound apex is capped at 8 m above the contact point and speed at 22 m/s. This keeps generated levels computable and stops players skipping whole sections (unless a secret wants them to).

## Surface language (identical in every biome)
| Surface | Look | Behaviour |
|---|---|---|
| Normal | Biome material | Standard |
| **Jelly** | Pink translucent wobble | Every primed rebound counts as perfect; +20 % |
| **Felt** | Matte grey fuzz | No rebound at all — kills ball chains |
| **Ice** | Pale blue gloss | No friction |
| **Glass** | Clear with cracks | Shatters on a perfect rebound or slam → usually a secret |
| **Hazard** | Red/black stripes, spikes, goo | Death → instant warp |
| **Hat surfaces** | Defined per hat (e.g. magnetic = blue steel stripes) | Only interact with that hat |

## Death & warp
- Touch a hazard or fall below the kill plane → screen pops white for 3 frames → you are at the section start, standing, camera reset. Target < 0.25 s total.
- Section's collectables and moving parts reset. Banked collectables stay.
