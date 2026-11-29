# Open questions

Decide these as we go. Move each to the relevant doc once answered.

## Decided recently
- Checkers: **toss on the ground, drop in the air, and the blink snaps onto them**. The blink is a fast zip with a ghost trail.
- Latest controls: Pawn = A jump + **double jump**, **B blink** (0.5 s cooldown clock), **X checker**. Marble = **A jump/tap**, **B charge** (ground + air, horizontal only, much stronger), RT **or LT** to curl. **Slam removed**; jelly bounces the ball high.
- Marble: **tap at impact** (0.15 s either side) for perfects, untapped walls bounce and floors land; **Air Charge on LB**; **arcade steering**.
- Pieces each get their own button: **B = King's Step**, **X = Checker**. No swapping.
- **Bullet hell** moments with rook turrets, beaten by blinking through (`11-bullet-hell.md`).
- Marble input: **hold RT**. Assist mode: **yes**, separate toggles.
- Marble **Air Charge**: adopted. The wall rebound has a **crack** sound (`10-game-feel.md`).
- **King** (blink, "can't move into check") and **Checker** (pick up by landing, drop as platforms until you run out) are decided.

## Character
- **Which main character concept?** See `design/12-character.md`. Recommended: **Taw**, a living shooter marble whose cat's-eye swirl is its eye, with wooden limbs that fold into brass seams when it curls.

## Pieces
0. Buttons: King = B, Checker = X, Air Charge = LB. When more pieces are decided, which buttons do they get (Y is free), or do later boards pick which pieces are active?
1. **Which pieces complete the ring, and is it 6 or 8?** Recommended six: King, Checker, Knight, Die, Reversi *or* Coin, Spinning Top (`02-pieces.md`).
2. Checker: does a placed checker also count as a "kinged" spring when stacked 2 high, or keep stacking simple?
3. King: is "can't move into check" (blink refused into hazards) too forgiving for a precision-hard game, or just right?
4. Knight aiming (if chosen): 8 markers + stick, or forward-L only with the stick choosing left/right?
5. Which piece do we prototype first? Recommended: **Checker** (decided, and it tests the generator's resource budgeting) or **King**.

## Moves
- **What are the turrets' bullets made of?** Recommendation: **steel ball bearings** for the shared hazard language (chrome reads as hard and dangerous on every biome, fits the marble/rebound theme, and the MultiMesh stays one shiny sphere), with a thin red glint ring so they still read as "hazard". Alternatives per board as variants only: glass seed beads (sewing box), dried peas (kitchen), map pins (cork). Undecided.
6. **Pawn moves**: adopt En Passant (side-hop) and Tap Down (stamp shockwave)? Capture Hop is on hold now that checkers are pickups, not enemies.
7. Do air abilities refresh on *any* perfect rebound? (Currently yes.)

## Structure
8. Should the web be generated per seed, or always be the same ring?
9. What does clearing a board unlock besides its promotion?
10. Is the designer ever seen or heard, or always absent?

## Generator & playtester
11. Procedural primitive shapes first, or modular art kits? Recommended: primitives first.
12. When the playtester can't make a valid board after all retries: silent new sub-seed, or flag for review?
13. Shown or hidden shortcut routes?

## Not designed yet
- Enemies and moving hazards
- The rest of game feel: HUD, landings, swaps, death warp, pinboard UI, music
- Story and the designer
