# 14 — Variety Modes: Marble Runs, Mini-games and Bonus Levels

Different ways to play, between and inside the platforming boards. The overall plan was agreed 2026-12-03. The first travel race is now built as a marble run; the other modes remain starting points.

## Marble-run racing: travel between biomes

**Gravity-driven marbles on downhill ruler-and-tape tracks.** The pinboard's red string is the road from one board to the next. Revised with the user on 2026-12-04 after playtesting the first two prototypes.

- **Controls:** left stick / WASD nudges and steers momentum; A / Space jumps; B / Q is a short charge that knocks other balls. Wall and marble collisions are physical, with no timed rebound button or drift control.
- **Tracks:** downhill only, tight winding roads, real gaps to jump and very narrow sticky-tape shortcuts. Include a narrow section with walls on both sides to force ball-to-ball contact.
- **Steering:** fixed camera/input axes. Holding forward must not automatically follow the centre line; gravity rolls the marble without needing forward input.
- **First trip:** a 1–2 minute race that unlocks the next board.
- **After that:** travel instantly, or replay for a best time.
- **Scenery:** changes from the old biome to the new one as you roll.
- **Secrets:** shortcuts may lead to hidden bonus levels when those destinations exist.
- **Never a blocker:** the race can be skipped after a few losses.
- **Build instructions:** `chatgpt/KART-RACING.md` (historical filename). Level 60 is the first run; wait for feedback before building more.

## Mini-games and bonus levels
"Also suits" is a suggested home in the five newer biomes (`chatgpt/BIOMES.md`).

| Mode | What you do | Home | Also suits |
|---|---|---|---|
| **Marble golf** | Charge, aim and bank shots into a thimble | First Draft | Woolly Winter |
| **Paper planes** | Glide through hoops and desk-fan gusts | First Draft | Paper Skies |
| **Sewing machine chase** | Outrun the needle as it stitches up the floor | Sewing Box | Lantern Quilt |
| **Rhythm loom** | Blink through threads in time with the music | Sewing Box | Woolly Winter (Icicle Loom) |
| **Button curling** | Slide buttons onto a target, knocking rivals away | Sewing Box | Woolly Winter |
| **Pinball** | You are the ball in a giant craft-box table | Carousel Board | Bead Reef |
| **Paint battle** | Cover more of the board than your rival | Flip Board | Paintbox Falls |
| **Sumo marbles** | Knock rivals off a shrinking board | Dice Tower | |
| **Your Move** | A giant die rolls on a beat; only matching squares stay up | Dice Tower | |
| **Topple** | Fire the charged Marble at dominoes for chain combos | Domino Yard | |
| **Doug's Dare** (needs a Rebound name) | A very hard sky climb with fast restarts, built on rebounds and blinks | Chequered Keep | Paper Skies |

## Taken from Kingsley's Gambit
Your Move, Topple and Doug's Dare started there. They are greyboxes whose feel isn't proven yet. Notes are in `C:\GameDesign\kingsleys-gambit\design\levels\`: `act1_bonus.md`, `minigame_dice_shy.md`, `act1_challenge.md`.

Your Move is close to the **Dice Block** in `09-board-game-moves.md`: build that once and use it for both. Keep its rolls a fixed sequence, never random.

## Suggested build order
1. **Marble golf:** reuses the Marble's charge and rebound, so it's the cheapest test.
2. **Your Move:** gives the boards the Dice Block too.
3. **One marble-run track:** downhill geometry, required jumps, contact charges and rival marbles.

## Open
- Does every road have a race, or only the roads between chapters?
- What do mini-games reward: Tokens, Paint Pots or Gold Pins?
- Split-screen for karts, sumo and paint battle?
