# 09 — Board-Game Moves and Board Objects

More moves for the Pawn and the Marble, all drawn from classic board games, plus board objects the generator can place. Each item is marked:
- **Adopted**: decided, and in `01-moveset.md` / `physics.json`
- **Proposed**: recommended, waiting for your yes
- **Idea**: worth keeping on the list

---

## Marble: Air Charge (Adopted)

> **Update:** the charge is now on **B** as the Marble. It works on the ground and in the air, only aims **horizontally** (a flat dash), and is much stronger. Current numbers are in `01-moveset.md` and `physics.json`.
Your idea: the Marble can charge up mid-air and pick a direction to blast towards. This is the Marble's second signature move, next to the perfect rebound.

| Step | What happens |
|---|---|
| **Start** | As a marble in the air, **hold LB** (keyboard C). A taps stay free for perfect rebounds. |
| **Hang** | The marble almost stops: momentum bleeds to 20 % and gravity drops to 20 %. It shudders, a ring fills, and a pencil-drawn arrow shows your aim. |
| **Aim** | **Fixed camera**: the stick aims anywhere in the screen plane (soft-snaps to 8 directions within ±10°). **Free camera**: the stick picks a camera-relative horizontal direction (+10° upward); neutral stick = straight up; hold LT = 45° downward. |
| **Release** | Launch at 12 m/s (minimum charge) up to 20 m/s (full charge, 0.5 s). If you hold too long, it auto-launches at 0.8 s, so you can't hover forever. |
| **Preview** | A dotted arc shows the first 0.4 s of the trajectory, so aiming is about intent, not guessing. |
| **Wall charge** | Touch a surface while charging and you **cling** to it. Release launches you off it; the aim is clamped to point away from the surface. |
| **Limit** | One per airtime. Refills on the ground **or on any perfect rebound**. |

**Why it is good:**
- **Perfect → Air Charge → Perfect** chains are the top-level skill expression: rebound, hang, aim, blast into a wall, perfect again, and the refill gives you another charge.
- It is a **readable pause** in the middle of fast movement. The hang is short but gives you time to aim, which is fair at high difficulty.
- It covers everything the Tiddlywink's flick did, so the **Knight** takes the Tiddlywink's place in the first ring (see `02-pieces.md`).
- **Generator envelope**: the base Marble now adds about 6 m horizontal / 4 m vertical of reach per airtime. The exact figure is computed from `physics.json`.

---

## Pawn moves (Proposed)
Small additions that give the Pawn a chess-and-checkers personality without stepping on the pieces' verbs.

| Move | From | How | What it does | Recommendation |
|---|---|---|---|---|
| **En Passant** | Chess (pawn's sideways capture) | Flick the right stick left/right (fixed cam) or tap B + stick (free cam) | Quick 1.5 m side-hop. On the ground: unlimited. In the air: 1 per airtime. | **Yes**. Precise lateral corrections make depth-hard 3D jumps fairer |
| **Tap Down** | Tapping a piece onto the board | LT on foot, in the air | Stamp straight down. On landing, a shockwave **topples dominoes, flips Reversi discs, tips seesaws** and breaks card within 2 m. Curl right after to turn it into a slam rebound. | **Yes**. Gives the Pawn its own board interaction |
| **Capture Hop** | Checkers multi-jump | Land on an enemy piece | It is knocked off the board and you bounce up. **Refills jump, Air Charge and piece charges.** Chains of captures = no limit. | **Yes**. Makes enemies into stepping stones (ties into the enemies design) |
| **Pawn Rush** | Chess (pawn's double first step) | Your first jump after warping to a section start | Slightly longer and higher first jump. | **No**. Too fiddly; it changes the first jump of every section |
| **Promotion Flash** | Pawn promotion | Reach a board's finish flag | Cosmetic: the Pawn flashes into the board's piece. | **Yes** (cosmetic only) |

Inputs left free after these: Y (reserved, perhaps map/pinboard) and the right-stick click.

---

## More piece ideas (Ideas, for the bench)
These are in addition to the bench in `02-pieces.md`.

| Piece | Game | Verb | Notes |
|---|---|---|---|
| **King** | Chess | **King's Step**: blink one square in 8 directions | **Decided**. Full spec in `02-pieces.md` |
| **Checker** | Checkers | Land on checkers to stack them; drop them as platforms until you run out | **Decided** (your version). Full spec in `02-pieces.md` |
| **Doubling Cube** | Backgammon | X arms it: your **next** jump, launch or rebound is doubled | One-shot power, timing puzzle |
| **Tiddlywink** (reworked) | Tiddlywinks | Shoots small winks at targets: switches, bells, cup triggers. A ranged interaction, not a dash. | Keeps the piece, gives it a new job |
| **Playing Card** | Cards | Throw cards that stick into walls as 1 m ledges (3 max) | Builds your own route |
| **Mancala Stone** | Mancala | "Sow": drop a stone into each pit you pass; full pits rise as steps | Slower, puzzle-ish |
| **Chess Clock** | Chess | X slaps the clock: two sets of moving platforms swap which side is "running" | Strong rhythm verb |
| **Marble types** | Marbles | Swap the marble itself: Steelie (heavy, no loss on slams), Rubber (extra bounce), Glass (light, glides) | Fun but multiplies generator envelopes; maybe cosmetic-only |

---

## Board objects (Proposed, for the generator)
Generic board-game elements any board can use. They are **objects in the level**, not player moves, so they work with any piece.

| Object | From | Behaviour | Generator beat |
|---|---|---|---|
| **Castling Towers** | Chess | Paired card towers. Touch one and you instantly swap to the other, keeping momentum | `castle_swap` |
| **Ladders** | Snakes & ladders | Fast auto-climb; jump off at any point | `ladder_climb` |
| **Snakes** | Snakes & ladders | Glossy slides that dump you into Marble form at speed | `snake_slide` (track family) |
| **Chess Clock Platforms** | Chess | Two platform sets alternate on a steady beat (tick/tock) | `clock_toggle` |
| **Doubling Pad** | Backgammon | Step on it: your next launch is ×2 | `double_pad` |
| **Safe Square** | Race games (star squares) | A glowing square that hazards never touch: a mid-section breather, **not** a checkpoint | `safe_square` |
| **Dice Block** | Dice | A big die that tumbles one face per beat; its top face shows which numbered squares are solid. It follows a fixed cycle, never random | `dice_cycle` |
| **Spinner Arrow** | Spinner boards | A rotating arrow on the floor; roll over it and you are redirected the way it points | `spinner_redirect` |
| **Card House** | Cards | Stand on it and it collapses 0.5 s later | `card_house` |
| **Pachinko Pins** | Pin-ball games | A field of pins the marble bounces through: read the angles | `pin_field` (track family) |
| **Knight's Tour Squares** | Chess puzzle | Squares fall after you leave them; visit them in a route that never needs to return | `knights_tour` (Knight boards) |

All of these follow the playtester rules: deterministic cycles, telegraphed, reset on death.
