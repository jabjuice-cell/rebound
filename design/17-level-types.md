# Level types and structure (draft plan, 2026-12-08)

Status: **structure decided 2026-12-08** (tag swap, 8 places per biome, fixed party per level). Details are still a proposal.

## The party
A level is played with **1, 2 or 3 characters**, chosen by the level, not the player.
- **Knit**: puzzling. Needles, yarn, unravelling through needle eyes; bursts balloons.
- **Yeo-Yo**: platforming. Hooks, swings, double jump, hover; punches balloon packs.
- **Taw**: speed. Always a ball; aimed air dash, wall rebound, glass smashing.

**Decided: tag swap.** One character is on screen; LB or the D-pad switches instantly where you stand.

### Character gates (the level vocabulary)
Every multi-character level is built from obstacles only one character can pass, so the party matters:

| Gate | Who | Example |
|---|---|---|
| Hook / pivot pin | Yeo-Yo | gap too wide to jump; swing across |
| Needle eye / guide hole | Knit | unravel through a narrow hole in a wall |
| Soft target | Knit | stick a needle to make a hang point or pull a flap |
| Glass wall / glass floor | Taw | smash through with the dash |
| Long flat gap | Taw | only the air dash covers it |
| Balloon pack | Yeo-Yo + Knit | punch to scatter and stun, then needle to burst |
| Thin threads | blinkers | blink through |

## Level types

| Type | Party | Shape | Goal | Built by |
|---|---|---|---|---|
| **Platforming challenge** | 1 | single path, checkpoints | reach the end; precision | beat planner (`15-level-engine.md`) |
| ↳ **Summit** variant | 1 | single path spiralling **up** a landmark | reach the top; falling costs height | beat planner, `ascent` layout |
| **Puzzle** | 2-3 assigned | single path of rooms | work out how the party's abilities open each checkpoint | authored rooms + gate vocabulary; playtester proves each room |
| **Boss** | 1-3 | arena | beat a giant balloon creature | authored arena per biome |
| **Collectible** | 1-2 | main path + **sub-paths** that loop back; more 3D | gather N items; easier platforming | graph generator: spine + branches |
| **Hidden collectibles** | any | proper 3D level; items hidden **in the geometry** | find them; optional and hard | authored; unlocked by secrets |
| **Mini game** | 1 | special rules | score / time / place | bespoke |

### Mini games (proposals for "???")
1. **Marble run**: **built by ChatGPT** (`scripts/kart/`, a marble race through a cardboard space course; `design/chatgpt/KART-RACING.md`). It is the first biome mini game slot to fill; each biome can get its own track theme.
2. **Balloon gallery**: Knit, time attack. Balloons drift in patterns; burst as many as possible in 60 s with chains.
3. **Yo-yo tricks**: Yeo-Yo rhythm. Swing a chain of hooks on the beat for a combo score.
4. **Taw pinball**: Taw in a tabletop pinball board; bumpers, ramps, glass targets.
5. **Knitting race**: Knit unravels along a guide-hole course against the clock before the yarn runs out.

## Bosses (one per biome, all balloons)
A boss is a giant balloon creature with **phases**. Each phase is broken a different way, so a 3-character boss needs all three:
1. **Armour**: glass or paper plates. Taw smashes them or scissors cut them.
2. **Guard pack**: small balloons circle it. Yeo-Yo punches them away.
3. **Burst**: Knit needles the exposed knot or patch, then it deflates to the next phase.

Biome bosses: Paper Skies **Paper-lantern Dragon**, Bead Reef **Pufferfish**, Lantern Quilt **Festival Lantern**, Woolly Winter **Knitted Yeti**, Paintbox Falls **Paint-blob Balloon**.

## Biome structure (decided: 8 places per biome)
The current biomes have 6 places (hub, 4 stages, finale). The proposal keeps the hub and finale and gives the stages a type:

| # | Place | Type | Party |
|---|---|---|---|
| 0 | Hub | free roam; doors to the stages; easy secrets | current lead |
| 1 | Stage 1 | Platforming challenge | 1 (teaches the biome's tool) |
| 2 | Stage 2 | Collectible (sub-paths) | 1-2 |
| 3 | Stage 3 | Puzzle | 2 |
| 4 | Stage 4 | **Summit** | 1 |
| 5 | Finale | **Boss** at the biome landmark | 2-3 |
| 6 | Bonus | Mini game | 1 |
| 7 | Secret | Hidden collectibles (unlocked by the biome's secrets) | any |

That gives 5 biomes × 8 = **40 places**. The existing stage levels map onto rows 1-4, so their art is reused. Rows 5-7 are new builds, using existing biome art.

### Difficulty and flow across the game
- Within a biome: 1 → 2 → 3 → 4 rises in difficulty, with the collectible stage (2) as a breather. The boss tests everything.
- Across biomes: Paper Skies (easiest) → Bead Reef → Lantern Quilt → Woolly Winter → Paintbox Falls (hardest). The beat planner's difficulty curve takes `biome_index` as a base offset.
- Party size grows through the game. Early biomes are mostly solo levels; later ones mix 2- and 3-character puzzles and bosses.

**Decided: no unlocks and no choice.** Each level is designed for one character or a set combination, and the level picks the party. The player never chooses.

## Engine work this needs
1. **Party system**: the level JSON gets `"party": ["knit","yeoyo"]`; tag swap input; the HUD shows the party.
2. **Beat planner**: `type: platforming | summit` (in progress).
3. **Gate pieces**: needle eye, guide-hole run, glass wall, hook chain, balloon pack (done), soft target (exists).
4. **Puzzle rooms**: room templates; the playtester proves each room with the assigned party.
5. **Collectible graph generator**: spine + branches + loops; collectibles at branch ends.
6. **Boss framework**: phase list, balloon boss node, arena builder.
7. **Hidden-collectible levels**: authored; reuse the secret token system.
8. **Mini-game shells**: balloon gallery first (reuses the balloons), then the others.

Suggested build order: party system → gate pieces → one puzzle level → one boss (Paper Skies) → collectible generator → mini games → hidden levels.
