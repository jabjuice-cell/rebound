# 03 — The World Web

The world is a web of nodes. Each node is one procedurally generated level. The player chooses their own path.

```
   Outer ring (combos between neighbours):

        Night Flight ── PROPELLER ── Jetstream
             |                           |
          LANTERN         Brim        FIREWORK
             |         (centre,          |
         Ghost Rail     start)       Pop Rocket
             |                           |
          MAGNET                      BUBBLE
             |                           |
          Foundry ───── ANVIL ───── Catapult

   Brim links to all six HAT nodes. Opposite pairs (Propeller+Anvil,
   Firework+Magnet, Bubble+Lantern) cut across the middle as ring 3.
   Crown sits beyond ring 3.
```
*(Data lives in `data/web/web.json`.)*

## Rings
| Ring | Nodes | Unlocks when | Verbs required | Tier |
|---|---|---|---|---|
| 0 | **Brim** (start) | Always | Base moveset only | 2 |
| 1 | 6 hat nodes | Brim cleared — **all six open at once**, player picks | Base + that hat | 2 → 3 |
| 2 | 6 adjacent combo nodes | Both parent hat nodes cleared | Both hats (stacked) | 3 → 4 |
| 3 | 3 opposite-pair nodes | Both parents cleared + 12 Tokens | Both hats | 4 → 5 |
| 4 | **Crown** (finale) | All ring-3 nodes cleared | All six, swapped at pedestals | 5 |

"Hard from the start": even Brim is tier 2. Ring 1 nodes ramp from tier 2 at their first section to tier 3 at their last.

## Node rules
- A node = 5–8 **sections**, each 10–30 s for a skilled player (measured by the validator's ghost run).
- Each node has a **biome**. Hat nodes have a signature biome; combo nodes blend their parents' biomes (section by section, or a transition across the level).
- A node teaches its new verb with **teach → test → twist → finale** across its sections (see design rules in `04-level-generator.md`).
- Combo nodes must contain beats that need **both verbs inside one jump**, not just alternate between them.
- Each node has exactly 3 Tokens (notch, nook, challenge) + 0–2 Return Tokens that need a hat from elsewhere.

## Signature biomes
| Node | Biome | Look |
|---|---|---|
| Brim | **Toybox Meadow** | Candy grass, building-block cliffs, sunny |
| Propeller | **Sky Orchard** | Floating fruit-tree islands, clouds, wind ribbons |
| Firework | **Carnival Night** | Neon, fireworks overhead, tents and rides |
| Bubble | **Soda Springs** | Fizzy pools, glass bottles, pastel foam |
| Anvil | **Clockwork Forge** | Brass gears, molten-candy channels, steam |
| Magnet | **Scrap Lagoon** | Glossy painted metal, cranes, blue-steel plates |
| Lantern | **Glow Caverns** | Dark, bioluminescent crystals, mushrooms |

## Seeding
- Each save file has a **world seed**. Node level = `generate(hash(world_seed, node_id, generator_version))`.
- The same seed always gives the same levels, so players can share seeds and race them.
- A **Daily Seed** mode replays a chosen node with a global seed and a leaderboard.
- Changing `generator_version` changes levels — old saves keep a stored copy of their version number.
