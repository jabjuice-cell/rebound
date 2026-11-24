# 01 — Moveset

All numbers live in `data/rules/physics.json`. The values here are **starting points** to be tuned in the Physics Gym (`05-test-level.md`). The generator reads the same file, so tuning a jump automatically re-tunes every generated gap.

## Controls (gamepad, Xbox labels)
| Input | On foot | As marble |
|---|---|---|
| Left stick | Run | Steer / roll |
| Right stick | Camera (free-cam sections only) | Camera |
| **A** | Jump (hold = higher); again in the air = **double jump** | Jump. On any impact: **tap** for a PERFECT rebound |
| **RT or LT** (hold) | Curl into the Marble (a very fast spinning flip; control is instant) | Release in the air = **pop** out (small hop, keeps momentum) |
| **X** | **Checker**: in the air = drop one just ahead of your feet; on the ground = **toss** one ~3 m ahead | Same as B: hold = **charge** |
| **B** | **King's Step** (blink) + stick; 0.3 s cooldown shown by a gold disc on the character that fills clockwise | Hold = **charge**, release when you choose (it never auto-launches). Horizontal only |
| Back/View | Instant restart section | |

## On foot
- Run 8 m/s, quick accel, full air control.
- Jump 2.2 m (variable: release early = ~1.1 m). Faster fall than rise (heavier, snappier arcs).
- **Coyote time** 0.10 s, **jump buffer** 0.12 s.
- **Ledge assist**: if your feet are within 0.25 m below a ledge top on the way down, you are nudged up onto it. Forgiving without being a ledge grab.
- **Double jump**: one extra jump in the air (1.8 m), refilled on landing or on a perfect rebound.

## The Marble (always available)
The signature move. The Pawn curls into a marble (painted in the current piece's colours), then turns falling into bouncing.

| Verb | How | Result |
|---|---|---|
| **Curl** | Hold RT | Become the Marble. Rolls with momentum, faster downhill, less grip. |
| **Charge** | Hold B (ground or air), aim with the stick, release | Ground: launch at 12 → 22 m/s. Air: hang, then a flat dash at 16 → 30 m/s for 0.2 s, after which speed halves. A big arrow and a dotted path show the exact line. **Horizontal only** |
| **Steer** | Stick | Arcade steering: the marble turns toward the stick quickly (7 rad/s); flick the stick the other way to **brake hard** (60 m/s², with sparks). Air control is weaker but real. |
| **Perfect rebound** | **Tap A within 0.15 s of any impact, before or after** | Rebound at 115 % of incoming speed + a boost. Crack, chime, flash. Refills Air Charge and blink. |
| **Wall bounce** | Hit a wall without tapping | Rebound at 85 %. Energy slowly dies away. |
| **Landing** | Hit a floor without tapping | You just land and keep rolling. No dud bounces. |
| **Jelly** | Land on pink jelly | Always a perfect, and bounces you at least 6 m high (no slam needed: slam was removed) |
| **Wall rebound** | Primed marble hits a wall | Reflect off it with a sharp **crack** (`10-game-feel.md`). Perfect adds +1.5 m of height → climb chimneys wall-to-wall. |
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
| **Felt** | Matte grey fuzz | No rebound at all — kills marble chains |
| **Ice** | Pale blue gloss | No friction |
| **Glass** | Clear with cracks | Shatters on a perfect rebound or slam → usually a secret |
| **Hazard** | Red/black striped drawing pins, craft-knife edges | Death → instant warp |
| **Piece surfaces** | Defined per piece (jigsaw-edged walls, black/white discs, cardboard) | Only interact with that piece |

## Assist options
Separate toggles in the options menu, all off by default. They never change level layouts.
| Option | Range |
|---|---|
| Game speed | 70 % – 100 % |
| Perfect rebound window | ×1.0 – ×2.0 |
| Coyote time | ×1.0 – ×2.0 |
| Air Charge hang time | ×1.0 – ×2.0 |
| Extra Air Charge per airtime | 0 or 1 |
| Hazard outlines | on / off |

Assist only ever widens windows, so a level that is fair at default settings stays beatable with any assist on. The playtester runs a quick smoke test with all assists maxed to catch the rare case where extra help creates a softlock.

## Death & warp
- Touch a hazard or fall below the kill plane → a 3-frame eraser-smudge wipe → you are at the section start, standing, camera reset. Target < 0.25 s total.
- Section's collectables and moving parts reset. Banked collectables stay.


## Latest changes (2026-11-23)
- **X also charges the Marble**, same as B. Both are hold-to-charge, and the charge **never fires by itself**: you choose the moment to let go.
- **Checkers drop only in the air.** On the ground, X shows a "jump first" hint.
- **Ramps fixed.** Slopes no longer push the Marble back uphill, so rolling down feels right.
