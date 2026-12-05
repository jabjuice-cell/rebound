# 14 — Variety Modes: Marble Runs, Mini-games and Bonus Levels

Different ways to play, between and inside the platforming boards. The overall plan was agreed 2026-12-03. The first travel race is now built as a marble run; the other modes remain starting points.

## Marble-run racing: travel between biomes

**Gravity-driven glass marbles on varied, mostly downhill cardboard runs.** The pinboard's red string is the road between boards. Latest playtest revision: 2026-12-05.

- **Controls:** stick / A D steers; RT / W / forward accelerates; LT / S / back brakes; A / Space jumps and slightly repels very close balls. B / Q has no race action. No drift or timed rebound control.
- **Camera:** behind actual travel direction, like the original kart prototype. Never auto-steer toward the track centre.
- **Tracks:** mostly downhill with occasional small rises after straights, flowing banked bends, wide early open decks, variable widths and small required hops. No sticky tape shortcuts. More than half is unguarded, requiring braking on exposed corners; connected rails carry guarded bends smoothly.
- **Presentation:** clear glass marbles with internal coloured swirls, joined cardboard pieces with adhesive seams and corrugated edges, no stilts, a rising wooden release gate, impact cracks and a felt-lined finish catch tray; distinct glossy coloured glass rolls through a space background with detailed rotating planets, an orbiting moon, regional asteroid fields, drifting nebulae and shooting stars.
- **Rivals:** three competitive marbles with faster pace, early braking and passing decisions, all sharing the player's physics.
- **Travel:** first-time race unlocks the destination; afterwards travel instantly or replay for a best time. Skip is available after a few losses.
- **Scenery:** level 60 floats in space with a starfield, huge planets and shooting stars. Bonus destinations require real levels before adding doors/links.
- **Instructions:** `chatgpt/KART-RACING.md` (historical filename). Only level 60 is built. The user approved its driving feel as great; this revision refines it, and further tracks await a request.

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
3. **One marble-run track:** downhill geometry, required jumps, close-range jump repel and rival marbles.

## Open
- Does every road have a race, or only the roads between chapters?
- What do mini-games reward: Tokens, Paint Pots or Gold Pins?
- Split-screen for karts, sumo and paint battle?
