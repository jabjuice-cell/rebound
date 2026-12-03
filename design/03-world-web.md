# 03 — The World Web (the Pinboard)

The world is a web of boards pinned to the designer's cork pinboard and joined by red string. Each board is one procedurally generated level. The player chooses their own path.

```
   Outer ring (combos between neighbours):

        Whirl Flip ─── SPINNING TOP ─── Sky Gallop
             |                               |
       REVERSI DISC     First Draft        KNIGHT
             |          (centre,             |
      Flipside Puzzle    start)       Gallop & Topple
             |                               |
       JIGSAW PIECE                       DOMINO
             |                               |
        Lock & Roll ────── DIE ──────── Topple Tower

   The First Draft links to all six PIECE boards. Opposite pairs
   (Top+Die, Knight+Jigsaw, Domino+Reversi) cut across the
   middle as ring 3. Promotion (the finale) is pinned above it all.
```
*(Data lives in `data/web/web.json`.)*

> **Provisional.** Only the King and Checker are decided, so the piece names in this web will change once the ring is chosen (see `02-pieces.md`). The ring structure (start → pieces → neighbour combos → opposite pairs → finale) stays.

## Rings
| Ring | Boards | Unlocks when | Verbs required | Tier |
|---|---|---|---|---|
| 0 | **The First Draft** (start) | Always | Base moveset + Marble | 2 |
| 1 | 6 piece boards | First Draft cleared. **All six open at once**; the player picks | Base + that piece | 2 → 3 |
| 2 | 6 neighbour combo boards | Both parent boards cleared | Both pieces (instant swap) | 3 → 4 |
| 3 | 3 opposite-pair boards | Both parents cleared + 12 Tokens | Both pieces | 4 → 5 |
| 4 | **Promotion** (finale) | All ring-3 boards cleared + 30 Tokens | All six (direct select) | 5 |

"Hard from the start": even the First Draft is tier 2. Ring 1 boards ramp from tier 2 in their first section to tier 3 in their last.

## Travel
The first trip along a red string is a short kart race; after that, travel is instant. See `14-variety-modes.md`.

## Board rules
- A board = 5–8 **sections**, each 10–30 s for a skilled player (measured by the playtester's solution).
- Each board has a **biome** (a prototype-board style, see `06-setting.md`). Combo boards are two prototypes taped together; the biome blends across the tape seam.
- A board teaches its new verb with **teach → test → twist → finale** across its sections (see the design rules in `04-level-generator.md`).
- Combo boards must contain beats that need **a mid-air swap** between both pieces, not just alternating between them on the ground.
- Each board has exactly 3 Tokens (notch, nook, challenge) + 0–2 Return Tokens that need a piece from elsewhere.
- Clearing a board **promotes** the Pawn: the new piece is yours on every board from then on (for return secrets).

## Seeding
- Each save file has a **world seed**. Board = `generate(hash(world_seed, node_id, generator_version))`.
- The same seed always gives the same boards, so players can share seeds and race them.
- A **Daily Draft** mode replays one board with a global seed and a leaderboard.
- Changing `generator_version` changes boards; old saves keep their stored version number.
- Boards are generated and playtested in the background **when they unlock**, then cached.
