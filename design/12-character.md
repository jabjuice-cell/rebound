# 12 — The Main Character

**Goal:** a unique hero whose marble form makes complete sense, with smooth, detailed, expressive animation. The Pawn idea is optional; the marble is not.

## The core problem
The hero spends half the game as a marble, so the best design is one where **the marble is the character**, not a costume it changes into. Then:
- the switch can be near-instant, which the controls need (control changes on the very first frame),
- the silhouette stays readable (always a ball at the centre),
- and the marble's look (glass, swirl, colour) *is* the character's face and personality.

## Concepts

### 1. Taw: a living shooter marble (Recommended)
In a game of marbles, your **taw** is your shooter: the special marble you flick. Taw is the designer's favourite shooter, which came alive on the workbench.

| Part | Design |
|---|---|
| **Body** | One deep cobalt glass sphere, 1 m across (the Marble, always) |
| **Face** | The amber **cat's-eye swirl** inside the glass reads as one big eye. It turns to look around, narrows when charging, and widens on a perfect |
| **Limbs** | Two springy varnished-wood legs with red felt-pad feet, and two small wooden arms. They fold out of thin **brass seams** that run round the marble like a pocket watch |
| **Equator band** | A brass ring around the middle that holds the limb hinges; it catches the light and shows which way Taw is facing |
| **Promotions** | Pieces show as trinkets: the **King** is a small gold crown clipped to the top of the band; the **Checker** is a red disc holster on the back with the stack count |
| **Personality** | Eager, bouncy, a little reckless. It makes clicks and glassy "tinks", not words |

**Why it works:** curling up is mechanical and believable. The limbs simply snap into the seams (click-click-click in 0.1 s) and Taw is already a marble, with no shape change. Uncurling pops them back out with a wobble. The eye gives huge expressiveness from one shape, and nothing else in platformers looks like it.

### 2. Glass-head Pawn
A wooden pawn whose round head is a glass marble. To curl, the wooden body telescopes up into the head in stacked rings, and the head rolls away. It keeps the board-game Pawn, but it's a bigger shape change, so it's harder to read and harder to make feel instant.

### 3. Roly, the wind-up pill bug
A painted tin-and-wood pill-bug toy that curls into a striped ball, as real pill bugs do. The segment-by-segment curl animates beautifully, but the "marble" is a striped shell, not glass.

### 4. Marble in a pawn shell
A marble wearing a hollow pawn costume that splits and folds into a band when it curls. It's clever, but the costume does most of the acting, not the hero.

## Round two (2026-11-24): Taw's jointed limbs looked odd
New directions keep the "obviously rolls" quality but avoid thin jointed limbs: either **no connected limbs** (the whole body squashes and stretches) or **floating hands and feet**. Candidates: **Jax** the jacks ball (recommended), the **floating-limb marble**, **Roly** the pill bug, a **yarn creature**, a **clay blob**, a **paper doodle** and a **ladybird**. ChatGPT image prompts for all of them are in `character-mockup-prompts.md`.

## Animation plan (for Taw)
**How:** model and rig in Blender with legs, arms, seams, eye and band, plus a few hand-keyed hero clips. Then layer **procedural motion** in Godot on top: springs for squash and stretch, follow-through on the arms, lean into turns, foot placement on slopes, and the eye tracking points of interest. Procedural layers keep everything smooth and responsive at 120 Hz. The clips add character.

| Moment | Animation |
|---|---|
| **Idle** | A gentle bounce like breathing; the eye glances around and blinks (the swirl squeezes); a foot taps; after a few seconds, Taw polishes the glass with an arm |
| **Run** | A bouncy waddle: the body rolls a little with each step, arms swing, the eye leads into turns. Felt feet leave tiny dust puffs |
| **Skid / turn** | The body leans back, feet plant, the eye squints |
| **Jump** | A quick squash, legs extend, the glass stretches tall |
| **Double jump** | A tucked front flip, limbs pulled in, with a sparkle trail |
| **Land** | Squash, feet splay, a wobble settle; a big drop adds a dust ring and a heavier squash |
| **Curl (to Marble)** | Arms, then legs, snap into their seams (three clicks, 0.1 s total) while the body spins forward; the band flashes. Control is instant |
| **Uncurl** | Limbs spring out in reverse with an overshoot wobble; Taw lands on its feet facing the stick direction |
| **Charge** | The eye narrows to a slit, the swirl spins faster, and the glass glows brighter as it fills |
| **Perfect rebound** | The eye pops wide, a starburst glint crosses the glass, and the chime plays |
| **King's Step** | The eye flashes gold; the zip leaves gold afterimages of Taw; a crown pops on arrival |
| **Checker toss** | A quick overarm flick from the back holster |
| **Hurt / death** | The glass rings like a bell; Taw spins and the eraser-smudge wipe takes it |
| **Promotion** | Taw hops up, the new trinket clicks onto the band, and it does a proud little spin |

## Colour
- Glass: deep cobalt (no longer pale), semi-transparent, a strong rim highlight.
- Eye swirl: warm amber by default. It takes the colour of the latest promotion (gold for King, red for Checker).
- Wood: honey varnish. Brass: warm gold. Felt: red.

## Status: Taw prototype built (2026-11-24)
Taw is now the playable character, built from simple shapes in code (`scripts/player/player.gd`, `_build_visuals` / `_update_visuals`):
- **Body:** a deep cobalt glass marble with a brass band, two seams, a fixed glint and tiny bubbles.
- **Eye:** on the surface, a red/amber iris with a slit pupil. It blinks, narrows while charging and pops wide on a perfect, and its colour follows your latest piece.
- **Limbs:** wooden legs (hip and knee) with felt feet, and arms with felt mitts.
- **Animation, all procedural:**
  - a walk cycle with arm swing, bob, lean into speed and side-to-side rock
  - tucked legs rising and reaching legs falling, arms up in the air
  - a spring squash on landing and a stretch on take-off, plus idle breathing
  - a tucked front flip on the double jump
- **Curling:** the limbs fold into the seams with three clicks while the body drops onto the ground (about 0.1 s, purely visual, so control is instant). Uncurling springs them out with an overshoot.
- **Trinkets and effects:** the King's crown sits on top of the band, the blink ghosts are Taw-shaped, and the cooldown disc sits on the chest.

Next: hand-play for feel, then a Blender model and rig that replaces the shapes while keeping the same procedural layers.


## Prototype: Knit vs Taw (2026-11-24)
Both are playable. Step on the pedestals at the practice arena entrance to switch.
- **Knit** (the default) is a mustard yarn ball with button eyes, a stitched smile and chunky knitted limbs. It has every move, plus:
  - **Yarn tail:** a loose strand dangles behind. While charging, it whips out and stiffens toward where the charge will go, buzzing at full charge (it replaces Taw's arrow).
  - **Yarn trail:** rolling lays a strand behind you. Yarn laid in the air drapes down onto the floor, and the trail fades after 6 s. A swing leaves a circle round the pin.
  - **Pivot pins:** as the ball, **hold Y / F** near a dressmaker's pin (big shiny pink head, cork post) to latch on. You orbit at your current distance, speeding up to 20 m/s while you hold; let go to **fling** off at a tangent. The swing runs on the same fixed game tick as everything else, so it's smooth and repeatable; the yarn itself is visual-only rope physics.
- **Taw** is the glass marble with the old move set, for comparison.

Not built yet: yarn wrapping round several pins, stitching tightropes between pins, throwing your own pins, cotton-reel refills.


## Knit, take two: a ball of glass thread (2026-11-24)
The first Knit (mustard wool, button eyes, stitched mouth) looked creepy, like a horror doll. It's now:
- **Body:** a ball wound from **candy-coloured glass threads** (pink, aqua, gold, lilac) over a softly glowing pink core, under a faint clear glass skin.
- **Face:** **big shiny cartoon eyes** (white with dark pupils and two highlights) that blink, widen on a perfect and narrow while charging, plus a **happy open mouth** with a tongue and **rosy cheeks**.
- **Hands and feet:** **floating glass mitts** (aqua; they take your latest piece's colour) and **glass boots** (pink). There are no limbs; they swing, bob and tuck with the same animation as before.
- **Yarn:** the trail and charge tail are now **glowing glass thread**.
- Capture the look with `--write-movie <file.png> --fixed-fps 30 -- --autotest-pose --no-ui`. Knit faces the camera, jumps and curls.


## Three characters (2026-11-24)
| Character | Role | Moves |
|---|---|---|
| **Knit** (glass-thread ball) | Fast, long distance | Charge (B), **pins with X**: as the ball, spin round a floor pin and fling; on foot, get yanked to a pin and vault over it; hang from an **overhead pin** and swing across a gap. Faster rolling, stronger charge. No blink or checkers |
| **Dama** (red draughts piece) | Precise, careful | King's Step blink (B on foot), checkers (X on foot), charge. Slower rolling and tighter steering. Curled up, it flips onto its edge and rolls like a wheel |
| **Taw** (glass marble) | The old all-rounder, kept to compare | Everything except the yarn moves |

- The course uses Knit for sections 1–6 and switches to Dama for 7–10 (blink, checkers, bullet hell). The arena has a pedestal for each.
- **RB / Tab** toggles the ball, as an alternative to holding RT or LT.
- Pins are now just pins pushed into the board (no block). Overhead pins stick out of a cork beam across the arena's swing gap.
- Visual detail added: footstep puffs, landing dust rings, take-off rings, speed lines and glints when rolling fast, sparkles rushing in while charging, leaning into turns, perfect-bounce rings, and a much stronger blink ghost trail.
- Knit's yarn: a short tail low and off to one side; while charging, it lies thin and taut along the predicted arc (2–5 m) instead of dots.
- **Next:** more developed, less cartoony designs. See "Round three" in `character-mockup-prompts.md`.

## Yeo-Yo (moves) - built 2026-12-08 (target: `16-movesets.md`)

Knit's foot tuning, but his own buttons (numbers in `physics.json` `yeoyo`):
- **X = Punch**: a quick forward shove. Knocks every balloon in a ~100 degree front cone (3.2 m) away and stuns it (about 1.5 s), so a pack scatters and Knit's needle can burst them. Punch never bursts a balloon.
- **Roll latch**: hold RT = ball. Jump (A) while rolled and he stays rolled after RT is released, through landing, until A is pressed again (air: uncurl and pop; ground: uncurl and a normal jump).
- **Hook swing**: after a rolled jump, press RT again in the air near a pin to hook it. Overhead pin = vertical pendulum; floor pin = horizontal orbit around it. Let go to fling (a fling gives the hook, hover and reel back).
- **Reel boost**: after a fling, RT in the air with no hook in range reels the cord back for one upward boost (`reel_boost` x jump velocity), once per fling.
- **Double jump** on foot.
- **Air hover ("sleep")**: after a double jump or a fling, hold A at the top: spins in place, sinks at `sleep_sink`, for up to `sleep_time`, once per airtime.
- **Blink only while rolled**: B blinks (no ball dash at all, B on foot does nothing).
- **Ball is hard to handle**: `ball_accel_mult` / `ball_turn_mult` (slow to speed up, wide turns) plus a deterministic wobble (`wobble_accel`, a sideways nudge from sine sums of the tick counter, no RNG).

Balloons are the only enemy: leashed toy balloons that drift at you and kill on touch. Knit's pin bursts them; knocked balloons that hit a hazard or each other at speed burst.

## Taw (moves) - built 2026-12-08 (target: `16-movesets.md`)

Always the ball (never uncurls; respawns as the ball). Numbers in `physics.json` `taw`.
- **Instant steering**: huge accel / turn multipliers and no braking angle, so direction changes are immediate.
- **Air charge on RT** (B no longer charges): jump (A), then a NEW RT press in the air starts the charge. While charging he stretches long and thin along the stick direction, never rises and sinks at `charge_fall_speed`. Releasing RT launches the dash (wall rebound, smashes glass). Holding RT on the ground and pressing A is an ordinary jump. No ground charge.
- **Bounce**: after a launch, tap A in the perfect window on the landing = a `bounce_jump_mult` x jump (about 1.6x) plus an expanding gold ground ring.
- **B = blink**, in ball form.
- **X in the air = Slam** (tentative): the Pawn's Tap Down stamp (shockwave on landing breaks glass, bumps buttons).
- Test: `--autotest-taw`.

## Knit's needle (2026-12-08)
Knit no longer curls with RT (RB / Tab still toggles the ball) and has no pin aim. Numbers: `data/rules/physics.json` "knit". Test: `--autotest-knit`.
- **X (needle thrust):** on foot or in the air, the needle shoots `needle_range` (3.5 m) in the stick direction (facing if neutral) and back in `needle_time` (0.25 s), yarn line to Knit, bursts balloons on its path. Cooldown `needle_cooldown`. If the needle is stuck out as a spear, X pulls it back.
- **RT in the air (jumping needlecast):** throws the needle as a spear (`spear_speed`, upward `spear_arc`), yarn trailing. Sticks in soft / felt as the usual pivot pin; bursts balloons.
- **Hold RT on the ground (unravel):** Knit becomes a yarn ball and the needle leads, steered with the stick like sticky tape (`thread_turn_rate`, horizontal only). The ball follows the yarn `ball_lag` behind and shrinks to `min_scale` over the `yarn_length` (18 m) budget. He ravels back to a bear at the needle head when RT is released (floor within `ravel_drop` and standing room) or when the needle sticks in soft / felt. No room, or out of yarn: back to where he started.
- **Needle eyes** (`KnitGates.needle_eye`, group `needle_eye`): a wall with an eye-shaped opening. An invisible gate (layer 32) stops walkers; the unravelling needle and ball ignore it. **Guide holes** (`KnitGates.guide_holes`, group `guide_hole`): entering the first ring threads the needle through the rest along the polyline.
- B still blinks on foot.
