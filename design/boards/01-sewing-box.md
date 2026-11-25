# Board 1 — The Sewing Box

The first real board. A sewing box opened on the designer's workbench: a green felt floor, a tape-measure border, thimbles, a red pin cushion, cotton spools, pattern paper and a cork pinboard. It teaches Knit's craft tools one at a time, then mixes them. It is hand-built in code (like the Move Lab) as the reference board for the generator and the playtester.

## Rules (from the vision)
- 6 sections, each 10–30 s for a good player. Die → back at the section start instantly.
- **Pips** (gold dots) mark the intended line, 10–20 per section; banked at the next section start.
- **3 tokens**: a notch (S1), a nook (S4) and a skyline (S6). Each has a readable tell.
- A board-clear card at the end: time, deaths, tokens x/3, pips x/total.
- Surfaces read the same as everywhere: cork / felt / paper take pins, glass and wood bounce them, red-striped = hazard, pink = jelly.

## Sections
| # | Name | Teaches | Beat |
|---|---|---|---|
| 1 | **Thimble Steps** | Run, jump, double jump, roll, ground charge | Thimbles of rising height, a 4 m double-jump gap, a ramp to roll down, then a 7 m ground-charge launch to the cushion shelf. |
| 2 | **Pin Cushion** | Pin + hang swing | A 9 m chasm under a cork beam. Fire the pin into the beam (X), jump, X to hang, swing across, let go. X on the far side pulls the pin home. |
| 3 | **Felt Crate** | Pin + pull a crate | A 4.6 m ledge (too high for a double jump). Pin the felt crate, pull it under the ledge, climb crate → double jump. |
| 4 | **Pattern Paper** | Scissors | A paper wall with a dotted door blocks the way; cut it. A second, smaller dotted outline on a side wall hides the nook token. |
| 5 | **Tape Measure** | Sticky tape + blink | Three same-height shelves across 6, 8 and 10 m gaps; tape bridges each. A rook turret sweeps the last bridge: blink (B) through its bullets. |
| 6 | **Drop the Planks** | Pin + pull to drop | Cork planks pinned high on a wall over a hazard trench. Pin a plank, pull it: it falls into the trench as a stepping stone. Repeat three times, then the finish spool. A jelly pad behind the finish bounces the ball to the skyline token on top of the tall spool. |

## Secrets
- **Notch (S1):** a loose red thread hangs off the last thimble's lip. Drop off the edge onto a hidden ledge underneath: token 1.
- **Nook (S4):** a faint dotted outline on the side wall. Cut it to open a nook: token 2.
- **Skyline (S6):** the tallest spool, visible from S5, has a glint on top. Get there by bouncing the ball off the jelly pad behind the finish: token 3.

## Getting there
- From the Move Lab arena, a pinned card on a board door reads "BOARD 1: THE SEWING BOX". Walk in to load the board.
- Command line: `-- --board 1`. Autotest: `-- --autotest-board`.
- The board-clear card offers "Back to the Move Lab".
