# 02 — Pieces (Transformations)

You are the **Pawn**. Each board you clear **promotes** you into a new board game piece, and each piece adds one new verb. The **Marble** (curl, charge, rebound) is always available, whatever piece you are: hold RT and you curl into a marble painted in your current piece's colours.

## Rules for every piece
1. **One piece = one new verb.** If it needs two buttons to explain, it is two pieces.
2. **It must change how you see a level**, not just make you faster. A good piece makes you look back at old boards and spot new routes.
3. **It must combine with the Marble.** Every piece says what it does while curled.
4. **It must declare a reach envelope** so the generator and the playtester can build fair gaps for it (`data/pieces/pieces.json`).
5. **It must have a surface or object** the generator can place to "ask" for it.
6. **Air abilities refresh on touching ground or on any perfect rebound**, which rewards the core skill on every board.

## Instant swap (multi-piece boards)
On combo boards you carry two pieces and **swap between them instantly, at any moment**.
- **LB / RB** swap to the other piece (on combo boards) or cycle (on the finale board).
- A swap takes **0 frames**. You keep momentum, airborne state and Marble state.
- **Each piece keeps its own charge.** Knight-leap over a wall, swap to the Top at the top of the arc, then hover. Swap-chaining is the advanced tech that combo boards are built around.
- On the finale board you carry all six: **D-pad + bumpers** select each one directly.
- You **become** the piece: your silhouette changes and a pop of confetti plays on every swap, so you can always read which piece you are.

## Recommended first ring (6 pieces)
| # | Piece | Verb | On foot | As Marble | Asks for it | Charges |
|---|---|---|---|---|---|---|
| 1 | **Spinning Top** | Hover | Hold X: spin and hover/slow-fall for up to 1.2 s | Spin-glide: keep horizontal speed, fall slowly | Long voids, desk-fan updrafts | Meter, refills on ground or a perfect |
| 2 | **Knight** | L-leap | Hold X: 8 ghost-knight landing markers appear in an L pattern (2 squares + 1 square, 1 square = 2 m). Point the stick and release: a high arc (3 m apex) that **passes over walls and hazards** and lands **exactly** on the marker | The marble leaps in an L and keeps its rolling speed on landing | Walls you can't climb, hazard fields with safe squares, **Knight's Tour** squares that fall after you leave them | 1 leap per airtime (unlimited on the ground), refills on ground or a perfect |
| 3 | **Domino** | Place & topple | X: stand a domino up in front of you (up to 2 alive). Upright = a wall or pillar to stand on. X again (or hit it as a marble) = it topples and becomes a 2.4 m bridge | Upright dominoes are perfect walls to wall-rebound off. **Place the missing chimney wall yourself** | Gaps with nothing to land on, one-walled chimneys, domino-switch tracks | 2 alive; the oldest vanishes |
| 4 | **Die** | Weight & tumble | X toggles die form: heavy (sinks in water, ignores fans and conveyors, presses heavy switches, smashes cardboard), tumbles up 1-block steps | Heavy marble: no rebound, but smashes through cardboard and keeps momentum | Cardboard walls, fans, heavy plates, water trays. *Twist:* **pip doors** open only when the right face is up | Toggle |
| 5 | **Jigsaw Piece** | Snap | Snap onto jigsaw-edged walls and ceilings and walk on them | Marble locks into seam rails, rolls along them, and flings off the end | Jigsaw walls, ceiling routes, seam rails | Unlimited, but only on jigsaw surfaces |
| 6 | **Reversi Disc** | Flip | X flips the board: **black platforms ↔ white platforms** become solid (0.25 s cooldown) | Flip mid-bounce so the surface you're about to hit appears | Two-tone routes, flip-timing beats, *lots* of secrets | Unlimited (cooldown only) |

### Ring order and neighbour combos
```
             Spinning Top
          /               \
   Reversi Disc            Knight
        |                     |
   Jigsaw Piece            Domino
          \               /
                 Die
```
| Combo board | Pieces | The new trick |
|---|---|---|
| **Sky Gallop** | Top + Knight | Hover to line up a leap, leap from the hover: L-leaps across open sky |
| **Gallop & Topple** | Knight + Domino | Place a domino, leap over it, then topple it behind you as a bridge for the way back |
| **Topple Tower** | Domino + Die | Die slams topple domino chains from a distance; heavy bridges |
| **Lock & Roll** | Die + Jigsaw | Heavy die locks loose jigsaw sections into place; snap-and-smash ceiling routes |
| **Flipside Puzzle** | Jigsaw + Reversi | Jigsaw walls that only exist in black or white |
| **Whirl Flip** | Reversi + Top | Hover while flipping the floor in and out beneath you |

Opposite pairs (third ring, hardest): **Top + Die** (*Featherweight*: light/heavy swapping), **Knight + Jigsaw** (*Knight's Tour*: L-leap between jigsaw walls and ceilings), **Domino + Reversi** (*Monochrome*: black and white dominoes).

The finale board, **Promotion**, uses all six. Clearing it makes the Pawn a **Queen**.

## Bench: more piece ideas
All of these are classic, generic game pieces. Swap any into the ring, or keep them for an expansion ring.

| Piece | Verb | As Marble | Notes |
|---|---|---|---|
| **Tiddlywink** | Shoot winks at targets (switches, bells, cups): a ranged interaction | — | Its old flick-dash is now the Marble's **Air Charge** |
| **Rook** | Unstoppable straight charge along the board grid; *castling* = swap places with a rook marker | Charges straight through cardboard | Grid boards only |
| **Bishop** | Diagonal dash | Diagonal redirect | Pairs with chequered boards |
| **Checker** | Hop chain: jumping on a piece gives you another jump; *crowning* adds a second hop | Bounce-chains off pieces | Great with enemies as stepping stones |
| **Ladder** | Place a ladder against any wall and climb | — | Snakes-and-ladders board |
| **Playing Card** | Glide flat, slip through slits | Marble becomes a thin card wheel on edge rails | Card-house platforms collapse |
| **Pick-up Stick** | Pole-vault, or drop as a beam bridge | Rolls along the stick | Similar to Domino; keep one |
| **Go Stone** | Place an anchor stone; X pulls you to it | Swing around it | A grapple in disguise |
| **Spinner** | Spin an arrow; your momentum is redirected to where it points | Redirect mid-chain | Puzzle-leaning |
| **Sand Timer** | Slow time for 1 s | Slow-mo perfects | Risky: can trivialise precision |
| **Dice Cup** | Cover yourself: block one hazard hit | Shield the marble | Defensive; maybe assist-only |
| **Jack** | Spike-stick to any wood surface | Marble sticks for 0.5 s, then launches | Overlaps with Jigsaw |
| **Mahjong Tile** | Stack tiles into a staircase | — | Placement like Domino |

More ideas (King, Checker Captor, Doubling Cube, Playing Card, Mancala Stone, Chess Clock, marble types) and the board objects are in `09-board-game-moves.md`.

## Cosmetics
Cosmetics are **paint jobs** for the Pawn and its pieces (gold leaf, glitter, wood grain, marbled). They're found as paint pots hidden in the hardest secrets, one per board.
