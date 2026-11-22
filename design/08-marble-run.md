# 08 — Marble Run Track

The Marble is always available, so **marble-run track parts** are a shared kit on every board. They turn speed into routes: ride a curved wall, loop the loop, spiral down a funnel, flip a seesaw. This is the physics playground layer of the game.

In the story, the designer builds marble runs into every prototype out of card tubes, wooden track and bent rulers. All parts are generic marble-run shapes, not copies of any branded toy.

## Track physics (what makes it feel real)
The Marble uses **surface adhesion**, not scripted rails:
- On a track surface, gravity is resolved along the surface. The marble **stays stuck** while the centripetal force needed to follow the curve is at least the part of gravity pulling it off: `v² / r ≥ g · cos(θ)`, where θ is the angle between the surface's inward normal and straight up.
- Too slow → it **peels off** and falls, exactly like a real marble. A loop of radius r needs about `v ≥ √(5 g r)` on entry and `v ≥ √(g r)` at the top.
- **Banking**: on a curved wall the marble climbs higher the faster it goes. The height you ride at is visible, so speed is readable.
- **Prime still works on track**: priming before the end of a track piece launches you off it as a perfect rebound. So the track feeds back into the core skill.
- **Track assist** (forgiving): a small pull toward the centreline of the track, strong at tier 1 and gone by tier 5.

Numbers live in `data/rules/physics.json` → `track`. Shapes and speed rules live in `data/rules/track_pieces.json`.

## Readability: speed is telegraphed
Every speed-dependent piece has **painted chevrons** on its entry:
- **Green**: any rolling speed works
- **Amber**: needs a charge launch or a slope run-up
- **Red**: needs a perfect rebound or a full-charge launch into it

The marble's **speed ring** glows the same colour when your current speed meets the next piece's requirement. Fair, readable at a glance, and the playtester checks the cue is visible in time (see `07-playtester.md`).

## Track pieces
| Piece | What it does | Speed rule | Play |
|---|---|---|---|
| **Curved wall** | Vertical or banked curved wall | Stay on while `v²/r ≥ g·cos θ` | Wall-ride round corners and over gaps; ride higher to reach high exits |
| **Half-pipe / quarter-pipe** | U-shaped or ramp-up curve | Exit height ≈ `v²/2g` | Pump speed back and forth, launch out of the top |
| **Loop** | Full vertical loop | Entry ≥ √(5gr) | Classic speed check; fail = fall off at the top |
| **Corkscrew** | Twisting loop | Like loop + sideways | Precision-steer through the twist |
| **Spiral / helix** | Descending spiral | Any | Release beat; speed builds for what comes next |
| **Funnel** | Spinning bowl, hole in the middle | Orbit until speed decays | Drop out on the beat; the exit below changes with each orbit |
| **Half-tube** | Open-topped channel | Any | Fast, safe-ish travel; jump out the side to a secret |
| **Closed tube** | Card tube, fully enclosed | Any | Release beat, transport; tube windows show what's ahead |
| **Twin rail** | Two thin wooden rails | Fall through if you steer off | Balance beam for marbles |
| **Seesaw / tipper** | Tilts when you land on one end | Your weight flips it | Timing: ride it down, or launch the far end up |
| **Flip-flop switch** | Gate that alternates left/right each pass | — | Route puzzles: pass once to set it, loop round, go the other way |
| **Paddle lift** | Rotating wheel or stair-lift that carries you up | Timed entry | Rhythm beat; mis-time and you fall back |
| **Spring plunger** | Pinball-style launcher | Charge = launch power | Uses the same charge input as the Marble launch |
| **Jump ramp** | Track ends with a lip | Distance from speed | Long jumps between track sections |
| **Bumper** | Round post that kicks the marble away | Always adds speed | Pinball chains; good with prime |
| **Turntable** | Spinning disc | Adds sideways speed | Read the spin, aim the exit |

## How track mixes with pieces
| Piece | Track trick |
|---|---|
| Spinning Top | Spin-glide between track sections; hover to wait for a paddle lift |
| Knight | L-leap from one track to a parallel track, keeping rolling speed |
| *(base)* Air Charge | Top up speed before a loop, or blast from a track end onto the next |
| Domino | Place a domino as a **wall end** on a curved wall ride, or topple one into a flip-flop switch |
| Die | Heavy marble flattens tippers and smashes card tube walls (secret exits) |
| Jigsaw Piece | Jigsaw seam rails are track that works upside down at **any** speed |
| Reversi Disc | Black/white track sections: flip so the loop exists when you reach it |

## Generator and playtester rules
- Track pieces are a **beat family** in the generator (`track_*` beats). Their speed rules are checked by the analytic pre-check and then simulated by the playtester. Peel-off physics is exactly where a simulation beats a formula.
- Every speed-dependent piece needs a **speed source** before it (slope, launch pad, bumper, spring, or the player's own charge) inside the same section.
- Chevron colour is computed from the playtester's measured entry-speed window, never set by hand.
- **Tier scaling**: higher tiers shrink the speed window (red chevrons appear from tier 3) and reduce track assist.
- **Flip-flop and funnel puzzles** must be solvable from the section start every time. Moving track parts reset on death like all moving parts.
- Track dressing (supports, clips, card tubes) follows the biome: wooden in the First Draft, ivory in Domino Yard, acrylic in Dice Tower.

## Suggested use in TL-01
Section 2 (**Downhill**) becomes a short marble run: a slope into a **curved wall** ride, then a **jump ramp** into the pop long jump. Section 6 (**Glass Garden**) adds a **loop** with amber chevrons fed by the charge launch. This tests adhesion physics early, before any piece exists.
