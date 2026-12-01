# Open questions

Decide these as we go. Move each to the relevant doc once answered.

## Decided recently
**2026-11-30 (answered in the form):**
- **Blink-through bars become loom threads**: taut coloured threads on a weaving frame. The blink slips between them, they twang and play a note; scissors can't cut them.
- **Bullets are steel ball bearings** (chrome, with a thin red glint so they read as hazards).
- **Pins: X enters firing mode** (closer over-the-shoulder camera); **X or RT fires**. B or curling cancels.
- **Pawn moves: add both** En Passant (side-hop, once per airtime) and Tap Down (stamp with a small shockwave).
- **Air moves refresh on any perfect rebound** (unchanged).
- **World web: fixed everything**: the same web and the same boards for everyone. (This changes the vision: the generator becomes a design tool for authoring boards, not a runtime per-seed generator.)
- **Clearing a board unlocks new boards** (neighbours on the pinboard).
- **Next craft tool to prototype: the paint brush.** Prototype built 2026-12-01 (felt pad to jelly, see `13-crafts.md`). Open: which paint colours come next (sticky, slippery) and whether paint is limited.
- **The designer is never seen**: handwritten notes pinned around the boards tell their story.
- **Shortcut routes are shown**: visible optional routes, harder but faster.
- **If the generator can't make a fair board: flag it for review** and fall back to a hand-made board.
- **Level art: both**: rounded craft blocks built in code, plus modular Blender pieces (spools, thimbles, rulers).

- Checkers: **toss on the ground, drop in the air, and the blink snaps onto them**. The blink is a fast zip with a ghost trail.
- Latest controls: Pawn = A jump + **double jump**, **B blink** (0.5 s cooldown clock), **X checker**. Marble = **A jump/tap**, **B charge** (ground + air, horizontal only, much stronger), RT **or LT** to curl. **Slam removed**; jelly bounces the ball high.
- Marble: **tap at impact** (0.15 s either side) for perfects, untapped walls bounce and floors land; **Air Charge on LB**; **arcade steering**.
- Pieces each get their own button: **B = King's Step**, **X = Checker**. No swapping.
- **Bullet hell** moments with rook turrets, beaten by blinking through (`11-bullet-hell.md`).
- Marble input: **hold RT**. Assist mode: **yes**, separate toggles.
- Marble **Air Charge**: adopted. The wall rebound has a **crack** sound (`10-game-feel.md`).
- **King** (blink, "can't move into check") and **Checker** (pick up by landing, drop as platforms until you run out) are decided.

## Character
- Decided: **Knit**, a knitted teddy-bear creature (reference art in `art/samples/`). Open: when to build the character maker (ears, hair, eyes, yarn colours).

## Pieces
0. Buttons: King = B, Checker = X, Air Charge = LB. When more pieces are decided, which buttons do they get (Y is free), or do later boards pick which pieces are active?
1. **Which pieces complete the ring, and is it 6 or 8?** Recommended six: King, Checker, Knight, Die, Reversi *or* Coin, Spinning Top (`02-pieces.md`).
2. Checker: does a placed checker also count as a "kinged" spring when stacked 2 high, or keep stacking simple?
3. King: is "can't move into check" (blink refused into hazards) too forgiving for a precision-hard game, or just right?
4. Knight aiming (if chosen): 8 markers + stick, or forward-L only with the stick choosing left/right?
5. Which piece do we prototype first? Recommended: **Checker** (decided, and it tests the generator's resource budgeting) or **King**.

## Moves

## Structure

## Generator & playtester

## Not designed yet
- Enemies and moving hazards
- The rest of game feel: HUD, landings, swaps, death warp, pinboard UI, music
- Story and the designer
