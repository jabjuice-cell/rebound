# 05 — Test Level & Gyms

Two things to build first, in this order:
1. **Physics Gym** — a measuring room to tune `physics.json` until the Marble feels great.
2. **TL-01 Proving Grounds** — a hand-authored level written in the generator's own beat vocabulary (`data/levels/tl01_proving_grounds.json`). It is both our first playable level and the first test fixture for the playtester.

---

## Physics Gym (`scenes/gym/physics_gym.tscn`)
A flat grid floor (0.5 m lines, 1 m numbered lines) with stations:

| Station | Purpose |
|---|---|
| **Gap row** | Gaps of 3, 4, 5, 6, 7 m — find the real max jump / pop long jump |
| **Step wall** | Ledges at 1.0–3.0 m in 0.25 m steps — tune jump height, ledge assist |
| **Rebound tower** | Drop platforms at 2/4/6/8 m above a floor with height marks to 12 m — tune perfect/good/passive |
| **Chimney** | Two walls at 2, 3, 4 m apart — tune wall rebound |
| **Surface pads** | Jelly, felt, ice, glass, hazard side by side |
| **Slopes** | 10°, 20°, 30° ramps — roll speed, slope gain |
| **Launch lane** | Long lane with distance markers — charge launch distances |

On-screen debug readout: speed, apex height, horizontal distance of last jump, rebound grade (Perfect/Good/Passive) and **timing offset in ms** from contact. Hot-reload `physics.json` with F5 so tuning is instant.

---

## TL-01 Proving Grounds
- **Biome**: The First Draft · **Tier**: 2 · **Verbs**: base moveset + Marble only (no pieces)
- **Target**: ~90 s for a skilled run, 6 sections. Expect a first-timer to die 20–40 times.

| # | Name | Camera | Beats | Teaches | Target |
|---|---|---|---|---|---|
| 1 | **Front Door** | Fixed side | `gap_jump` ×3 (gaps 3.5 → 4.0 m, landings 3.0 → 2.4 m), short `hazard_corridor` | Jump, coyote time, landing on small things | 12 s |
| 2 | **Downhill** | Rail, behind | `roll_slope` (20 m at 15°) → pop long jump (5.2 m) → soft landing | Curl, momentum, pop | 10 s |
| 3 | **Spin Up** | Fixed side | `charge_launch` across a 9 m gap → `felt_trap` landing to stop you | Charge launch, felt | 12 s |
| 4 | **The Pit** | Fixed side | `rebound_pit`: drop off a 4 m ledge, slam, rebound up to a ledge on the far side | Prime, slam, the contact ring | 15 s |
| 5 | **Chimney** | Fixed front | `chimney` 3 m wide, 10 m tall, jelly patch every 3 m to restore energy | Wall rebound, chaining | 18 s |
| 6 | **Glass Garden** (finale) | Free orbit | `roll_slope` → `charge_launch` → `glass_drop` → `jelly_stairs` → end pad | Everything together | 25 s |

### Tier-2 fairness checks
- Section 1 gaps ≤ 78 % of the 5.16 m flat jump (= 4.02 m). ✔
- Section 2 pop jump ≤ 78 % of 6.67 m (= 5.2 m). ✔
- Section 4 far ledge height = 78 % of the **good** rebound apex — so a good rebound is enough; a perfect gives spare height.
- Section 5 works with good rebounds because of the jelly patches; perfects let you skip patches (faster time).

### Secrets
| Token | Section | Type | How | Tell |
|---|---|---|---|---|
| A | 1 | **Notch** | Under the 2nd platform. Drop off its far edge, primed marble, wall-rebound back up into the alcove | A single red wooden block sticking out under the edge |
| B | 5 | **Skyline** | At the top of the chimney, keep chaining 3 perfects past the exit — token floats above | Pips rising out of the chimney top |
| C | 6 | **Nook** | Behind a pencil pot the free camera would normally look past | A gap in the row of paperclips leading behind it |

Plus a **glass** shortcut in section 6 for speedrunners.

### What TL-01 is meant to prove
1. The Marble is fun on its own, before any piece.
2. Instant warp keeps "one more go" going.
3. The contact ring makes rebound timing readable in both camera modes.
4. The beat JSON format is enough to describe a real level → the generator can produce the same format.

---

## Next: Piece Gym + TL-02
Once one piece is chosen to prototype first, add a **Piece Gym** station for it and a TL-02 section set (teach → test → twist → finale) using that piece.

---

## TL-00 Move Lab (playable)
`scenes/levels/tl00_move_lab.tscn`, the project's main scene. A hand-built, deliberately tricky course that teaches every **decided** move. Each section has a sign in the world, and the same explanation and buttons appear in the HUD (top-left). The full controls card sits bottom-left.

| # | Section | Moves | Buttons (pad / keys) |
|---|---|---|---|
| 1 | Run & Jump | Run, variable jump, coyote time, jump buffer | L-stick / WASD, A / Space |
| 2 | The Marble: Curl, Roll & Pop | Curl, arcade steering, slope speed, **pop** long jump | Hold RT / Shift; release in the air |
| 3 | Charge Launch | Ground charge up a kicker (too little falls short); felt stop | Marble on ground: hold B / Q, release |
| 4 | Tap & Rebound | Tap at impact for a perfect, landing ring, glass broken by a perfect | A / Space as you land |
| 5 | Wall Rebound Chimney | Wall cracks, perfect chain scale, jelly bands, fixed camera | Tap A / Space on each wall |
| 6 | Charge in the Air | Hang, aim (horizontal), flat dash; jelly bounce refills it | Marble in air: hold B / Q, release |
| 7 | Promotion: King | Blink (as the Pawn), cooldown clock, thin bars, "can't move into check", mid-jump blink | B / Q + stick |
| 8 | Promotion: Checker | Collect (HUD counter), mid-air footholds just ahead of you, ground drops, kinged stacks | X / E (as the Pawn) |
| 9 | Mix It Up | Blink through mid-air bars, drop a foothold, reach the next platform | B, X |
| 10 | Bullet Hell | Blink through bullet walls, cross a spinning turret, then the flag | B / Q |

**Practice arena:** walk **backwards** off the start pad. Every move is unlocked, checkers are infinite, and you respawn in the arena. Stations: glass to break with a perfect, a chimney, blink fences with a check zone, jelly trampolines, a slope and kicker with felt, a checker ledge, a bullet-wall lane, a spinning turret, and a **marble runner**: climb the tower from the glass platform, curl up, and roll down a trough with bends and a crossover. Walk back onto the start pad to return to the course with your real progress.

**Secrets:** 3 Tokens: under the first platform (jelly notch), under the glass in section 4 (slam through), and above the chimney (keep chaining perfects). Tokens are banked when you reach the next section.

**Automated checks** (headless, scripted input, the same path the playtester will use):
- `-- --autotest`: jump, blink, empty-stack drop, double jump, charge launch on B, tap-at-impact perfect, flat air dash on B
- `-- --autotest-pieces`: "check" refusal, safe-lane blink, blink through a fence, mid-air foothold, kinged stack
- `-- --autotest-bullets`: blink through a bullet wall survives; standing still for the next wall dies
- `-- --autotest-arena`: walking backwards enters the arena with both pieces and infinite checkers; two air drops stack into a kinged pair
- `-- --autotest-runner`: a marble placed at the top of the runner rolls all the way down and out onto the arena floor

**Not yet:** ledge assist, assist options, and hand-playing every gap to confirm it's beatable. The numbers need tuning by feel.
