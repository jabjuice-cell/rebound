# 02 — Pieces (Transformations)

You are the **Pawn**. Each board you clear **promotes** you into a new board game piece, and each piece adds one new verb. The **Marble** (curl, charge, rebound, Air Charge) is always available: hold RT to curl into a marble painted in your current piece's colours.

## Status
| Status | Pieces |
|---|---|
| **Decided** | **Marble** (always available), **King**, **Checker** |
| **Candidates** | Spinning Top, Knight, Domino, Die, Jigsaw Piece, Reversi Disc, Rook, Coin (new), Peg (new), Bishop and more below |
| Ring size | Not decided: 6 or 8 boards. The web in `03-world-web.md` is provisional until the ring is chosen. |

## Rules for every piece
1. **One piece = one new verb.** If it needs two buttons to explain, it is two pieces.
2. **It must change how you see a level**, not just make you faster.
3. **It must combine with the Marble.** Every piece says what it does while curled.
4. **It must declare a reach envelope** so the generator and the playtester can build fair gaps (`data/pieces/pieces.json`).
5. **It must have a surface or object** the generator can place to "ask" for it.
6. **Air abilities refresh on the ground or on any perfect rebound.**

## Buttons: one per decided piece
Each decided piece has **its own button**, so there is no swapping:
- **B = King's Step** (blink), **as the Pawn only**
- **X = Checker** (drop one), **as the Pawn only**

As the Marble, B is the charge and X does nothing: switch back to the Pawn to use a piece.

Once you have both, both work at any moment, which is what makes combos like "blink through the bars, then drop a foothold" possible mid-jump.
*Open question:* when the ring grows past the face buttons (Y is still free), do later pieces swap onto a shared button, or does each board choose which pieces are active?

---

## Decided

### King: *King's Step* (blink)
**Fantasy:** the most important piece on the board, moving one careful square at a time.

| | |
|---|---|
| **Input** | X + stick direction (snaps to 8 directions). No stick = blink forward. |
| **Move** | Instantly blink **one square (2 m)**, taking 2 frames with a gold crown flash. Your velocity is kept, so a blink mid-jump shifts your whole arc sideways. |
| **Passes through** | Thin things: bars, cage walls, pin fences, laser-string hazards, glass panes. Not thick walls. |
| **Invulnerable** | During the blink + 0.1 s after. |
| **Cooldown** | 0.3 s after each blink. A gold disc on the character fills clockwise from empty; when it's full you can blink again |
| **As Marble** | Not available: uncurl to the Pawn to blink |
| **"Can't move into check"** | If the target square is a hazard, the target marker turns red and the blink is **refused** with a "Check!" buzz. You stay put and keep the charge. Forgiving, readable, and a chess joke. |

**Signature challenges:** cages with bar walls; hazard fields where every second square is safe; moving pin fences you blink through on the beat; mid-jump blinks to correct onto a thin beam.
**Why it is good:** it is the precision-fixer. On a precision-hard game, a tiny, exact correction move makes hard jumps feel fair, and the "check" rule removes the cheapest deaths.
**Watch out for:** blink-through-thin-walls must be very readable. Thin = has the striped "thin" edge trim, used everywhere.

### Checker: *Stack & Drop* (your design)
**Fantasy:** a stack of draughts pieces that you collect and spend as you go.

| | |
|---|---|
| **Pick up** | Checkers lie on the board. **Land on one** (or roll over it as the Marble) to collect it. Max 8. A big counter on the HUD shows how many you carry |
| **Drop** | As the Pawn, **in the air only**, X drops one just ahead of your feet (you're still moving forward). Placed checkers are 1.7 m across. Landing on one bumps it down a touch, then it springs back |
| **Mid-air** | Drop one under your feet mid-air = an instant foothold, which works like an extra jump that **costs a checker**. |
| **Stacking** | Drop onto a checker you already placed and it stacks: **2 high = "kinged"**, which gives a springy top (a higher jump off it). Build stairs or towers. |
| **Lasting** | Placed checkers stay for the rest of that attempt, so you can build a bridge, walk back over it, or stand on your own tower. On death, they and the pickups reset with the section. |
| **Running out** | When you have none, X does nothing (a hollow click). The HUD counter always shows the count |
| **As Marble** | Not available: switch back to the Pawn to drop one |

**Signature challenges:** resource puzzles ("this gap needs 3 footholds and there are exactly 4 checkers before it"); a tall shaft with checkers floating at intervals (collect on the way up to keep climbing); bridges you must build *and* survive crossing; pickups placed just off the safe line as a risk/reward choice.
**Why it is good:** it is a **building** verb with a budget, which is great for a generator. The generator controls exactly how many checkers exist, and the playtester proves a solution exists with that count. Players who solve it efficiently have spares for secrets.
**Rules for the generator:** every checker beat must be solvable with *at most* the checkers available before it, minus 1 at tiers 1–2 (a spare for mistakes). Secrets may need the spare.

---

## Candidates in detail
Each candidate below covers what it is like to play, its best level ideas, how it plays with the decided pieces, its risks, and a verdict.

### Spinning Top: *Hover*
- **Play:** hold X to spin and hover / slow-fall for up to 1.2 s; as the Marble, spin-glide keeping horizontal speed.
- **Best levels:** long voids, desk-fan updrafts that lift you while spinning, slow descents past hazard columns.
- **With the others:** Checker + Top = hover to line up a perfect drop. King + Top = blink-corrections during a hover.
- **Risk:** hover is common in platformers; it is more comfort than wow. It also overlaps a little with Checker footholds (both extend airtime).
- **Verdict:** ★★★☆☆. A solid, easy-to-read air piece. Good for a first board players pick.

### Knight: *L-Leap*
- **Play:** hold X to see 8 ghost-knight landing markers in an L (2 squares + 1); point and release; a high arc that clears walls and lands *exactly* on the marker.
- **Best levels:** the Chequered Keep (a 3D chessboard of raised squares), walls you can't climb, **Knight's Tour** squares that fall after you leave them (plan a route).
- **With the others:** King + Knight = short exact + long exact, the "chess board" pair; Checker + Knight = drop a checker to create a landing square that doesn't exist.
- **Risk:** aiming 8 targets mid-air may be slow; may need "forward L only, stick picks left/right". It is grid-based, so it is strongest on grid boards.
- **Verdict:** ★★★★☆. The most original verb. Strong pairing with King.

### Domino: *Place & Topple*
- **Play:** stand a domino up (a wall or pillar), then topple it to become a 2.4 m bridge; rows topple in chains to hit switches.
- **Best levels:** one-walled chimneys where you place the second wall; domino-chain switch puzzles.
- **With the others:** with the Marble it is excellent (your own rebound walls).
- **Risk:** **overlaps heavily with the Checker** (both place platforms). Two placement pieces is one too many.
- **Verdict:** ★★☆☆☆ now that Checker is decided. The topple-chain idea could live on as a **board object** (domino tracks) instead.

### Die: *Weight & Tumble*
- **Play:** toggle into a heavy die: sink in water, ignore fans and conveyors, press heavy plates, smash cardboard; tumble up one-block steps. *Pip doors* open when the right face is up.
- **Best levels:** Dice Tower, water trays with floor routes, fan tunnels you must walk *against*, cardboard walls hiding secrets.
- **With the others:** Checker + Die = heavy checkers sink as underwater stepping stones; King + Die = blink out of the heavy state's slowness.
- **Risk:** the heavy toggle is a "state" more than an action; pip doors can turn puzzle-slow in a fast game.
- **Verdict:** ★★★★☆. It is the only piece that makes you *slower and stronger*, and that contrast is valuable.

### Jigsaw Piece: *Snap*
- **Play:** snap onto jigsaw-edged walls and ceilings and walk on them; the Marble locks into seam rails and flings off the end.
- **Best levels:** ceiling routes, wall-running seams.
- **Risk:** mostly passive: the surface does the work, so there is little skill expression. The camera gets awkward on ceilings.
- **Verdict:** ★★☆☆☆. Better as marble-run track (seam rails as a track piece) than as a piece.

### Reversi Disc: *Flip the board*
- **Play:** X flips which platforms are solid, black or white (0.25 s cooldown).
- **Best levels:** two-tone routes, flip-on-the-beat sections, flipping mid-bounce so the surface you're about to hit appears.
- **With the others:** Checker + Reversi = black and white checkers; King + Reversi = blink through a wall that's about to vanish.
- **Risk:** world-state toggles can confuse at speed; colour-blind readability needs pattern, not just colour (black = solid fill, white = outline dots).
- **Verdict:** ★★★★☆. The best "puzzle-at-speed" piece and very board-game.

### Rook: *Charge & Castle* (new detail)
- **Play:** X = unstoppable straight charge along your facing until you hit something solid. It smashes cardboard and carries you across gaps at full speed, but you can't steer.
- **Castling (King combo):** on a King + Rook board, swap places with a placed rook marker: the castling move.
- **Best levels:** long corridors with breakables, timing charges past moving hazards, castling puzzles.
- **Risk:** the straight-line commitment is great on grids but awkward in open 3D.
- **Verdict:** ★★★☆☆, rising to ★★★★☆ if King + Rook castling becomes a signature combo.

### Coin: *Heads or Tails* (new)
- **Play:** X flips the coin. **Tails = gravity points to the ceiling**, heads = normal. 0.3 s cooldown, momentum kept.
- **Best levels:** ceiling-and-floor corridors, flipping mid-jump to "fall" upward onto the next platform, Marble rebounds that alternate floor and ceiling.
- **With the others:** Checker + Coin = drop checkers on the ceiling; King + Coin = blink corrections after a flip.
- **Risk:** camera: it needs fixed-camera sections to stay readable (the generator can enforce that).
- **Verdict:** ★★★★☆. Big, memorable, and a classic game component.

### Peg: *Hang & Swing* (new)
- **Play:** pegboards (cribbage-style hole grids) appear on walls and ceilings. X near one = plant a peg and swing around it; release to fling.
- **Best levels:** pegboard ceilings over voids, swing chains, swinging the Marble for a huge launch.
- **Risk:** swing physics must be tight and deterministic for the playtester.
- **Verdict:** ★★★☆☆. It fills the "grapple" slot nicely if we want one.

### Bishop: *Diagonal Slide*
- **Play:** hold X and push the stick toward a diagonal: you slide along it at a steady 14 m/s with **gravity off**. Release X to stop, or stop on hitting something. You choose the distance (the chess "any distance" rule).
  - Fixed side camera: the diagonals are up-left, up-right, down-left and down-right on screen. **Up-diagonals are capped at ~6 m** (it can climb but not fly); down-diagonals are uncapped.
  - Free camera or grid boards: the diagonals run across the board's grid.
  - One slide per airtime; refills on the ground or a perfect.
- **The twist: stays on its colour.** On chequered boards you are a light-square *or* dark-square Bishop. Squares of the other colour are **not solid for you**, so you fall through them. Diagonal moves keep you on your colour automatically, so the floor is half holes and diagonals are how you cross it. A section can swap your colour partway through.
- **As Marble: bank shots.** A diagonal slide into a wall ricochets the marble at 45°, like a pool bank shot. Primed, each bounce is a perfect rebound with the crack. Two walls make a zig-zag chimney climb with the chain scale playing.
- **Best levels:** chequered floors with your colour as the only safe path; diagonal corridors; bank-shot shafts; long down-diagonal descents past hazards.
- **With the others:** King + Bishop = the chess pair (short exact steps in any direction, long controlled diagonals); Checker + Bishop = slide across a gap and drop a checker where the slide ends.
- **Risks:**
  - **Overlaps the Air Charge**, which can already launch diagonally. The Bishop must stay distinct: instant (no hang), distance controlled by holding, gravity off, and the colour rule.
  - Diagonals are ambiguous with a free camera in open 3D, so it is strongest on grid boards and fixed-camera sections.
  - The colour rule is close to the Reversi Disc's two-tone platforms; picking both puts two similar ideas in one ring.
- **Verdict:** ★★★☆☆. The colour rule is the most original part and very chess; the Air Charge overlap holds it back unless the colour twist and bank shots are leaned on hard.

## Other ideas (short list)
| Piece | Verb | Note |
|---|---|---|
| **Sand Timer** | Pauses the **board's** moving parts for 1.5 s (not you) | Deterministic, so fair; it changes rhythm sections into planning sections |
| **Buzzer** | Slap it: a sound wave makes pencil-sketched (invisible) platforms solid for 2 s | Fills the "reveal" slot |
| **Doubling Cube** | Arm it: your next jump, launch or rebound is doubled | One-shot timing puzzle |
| **Chess Clock** | Slap it: two platform sets swap which one is moving | Strong rhythm verb; maybe a board object instead |
| **Tangram Tile** | Place a shaped tile (triangle, square, parallelogram) and rotate it to fit | Placement overlaps with Checker |
| **Tiddlywink** | Shoot winks at switches, bells and cups | Ranged interaction |
| **Go Stone** | Place an anchor; X pulls you to it | A grapple in disguise; overlaps Peg |
| **Playing Card / Mahjong Tile / Ladder / Pick-up Stick** | Placement variants | All overlap with Checker. Drop or turn into board objects |

## Recommended ring (for discussion)
To complete a ring of **six** around the decided King and Checker, choose four pieces with different kinds of verb:

| Slot | Pick | Why |
|---|---|---|
| Precision | **King** (decided) | Exact corrections |
| Building | **Checker** (decided) | Budgeted platforms |
| Leap | **Knight** | Most original; pairs with King |
| Weight | **Die** | Only "slow but strong" piece |
| World state | **Reversi** *or* **Coin** | Puzzle at speed (Reversi) or a gravity spectacle (Coin) |
| Air | **Spinning Top** | Approachable first pick; long air lines |

A ring of **eight** would add both Reversi and Coin, or Rook for castling with the King.

## Cosmetics
Paint jobs for the Pawn and its pieces (gold leaf, glitter, wood grain, marbled), found as paint pots in the hardest secrets.


## Latest changes (2026-11-23)
- **King:** the blink cooldown is down to 0.3 s. Blinking through thin bars now twangs them, throws sparks and pings, with a "Slipped through!" pop. If a blink would land inside a **bullet wall**, it carries you on through to the first clear spot (up to 2 m further). Invulnerability after a blink is now 0.25 s.
- **Checker:** drops in the air only. Dropping one **above** a placed checker (up to 3 m above) stacks it on top, which is how you make a kinged pair. Landing on a checker bumps it down slightly and quickly.
- **Open question:** should X on the ground *throw* a checker forward instead of doing nothing? See `open-questions.md`.


## Latest changes (2026-11-24)
- **King's Step is now a very fast zip, not a teleport.** It takes about 0.06 s, eases out, and leaves a trail of gold ghost copies. It goes in the **exact stick direction** (no more 8-way snapping). If something's in the way, it **shortens itself** or steps up onto a low ledge instead of failing. A press during the cooldown is **buffered** and fires as soon as it's ready. There is no camera movement.
- **Blink snap:** aim a blink at a placed checker up to 4.2 m away (within 35° of your aim, up to 2.5 m above or below) and you land **exactly on its top** ("Perfect landing!"), stopping dead.
- **Checker toss:** X on the **ground** tosses a checker about 3 m ahead in an arc, and it becomes a platform where it lands. In the air, X still drops one just ahead of your feet. That drop is now capped at 0.6 m ahead, so it lands in the right place after a fast charge or pop. The combo: **toss ahead, then blink onto it**.
