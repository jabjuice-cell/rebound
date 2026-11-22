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
