# 10 — Game Feel

Started with the most important moment in the game: **the Marble rebounding off a wall**. More (HUD, landings, swaps, the death warp, the pinboard) will follow.

## The Wall Crack
When the Marble rebounds off a wall it should **crack**: a sharp, bright, hard *tock*, like a glass marble striking another marble or a cue ball breaking. It is the most-heard sound in the game, so it has to feel great on the 1,000th hit.

### Sound layers
Each rebound plays four layers together:

| Layer | What it is | Length | Notes |
|---|---|---|---|
| **1. Crack** | Very sharp transient: glass/clay marble click, bright (2–8 kHz) | ~15 ms | The "satisfying" part. Same in every biome. |
| **2. Body** | The material of the wall | 50–120 ms | Card = papery *thwack*, wood = *knock*, acrylic = *clink*, jelly = *squelch-boing*, felt = muffled *thup* |
| **3. Ring** (perfect only) | Short glass chime tail | 300–600 ms | Pitch steps **up a major scale** with each perfect in a chain |
| **4. Whoosh** | Air rush as you leave the wall | 150 ms | Louder the faster you leave |

### How each grade sounds
| Grade | Crack | Body | Ring | Extra |
|---|---|---|---|---|
| **Perfect** | Full, bright | Full | **Yes**, next note of the chain scale | Bass "thump" under it |
| **Good** | Slightly duller (low-pass ~5 kHz) | Full | No | — |
| **Passive** (no prime) | None | Soft, muffled | No | Just a bump |

### The chain scale (the satisfaction engine)
- Every perfect rebound in a row plays the **next note** of a major scale on the Ring layer: do, re, mi, fa, so…
- The chain resets when you land on the ground or get a non-perfect rebound.
- At 8 perfects (a full octave), play a sparkle flourish and a confetti burst. Climbing a chimney wall-to-wall becomes a little tune.
- In a chimney, alternate the crack **left and right in stereo** with each wall, so you can *hear* the rhythm.

### Variation (no fatigue)
- 5–6 recorded variants per layer, played round-robin, with ±0.5 semitone random pitch on the Crack and Body layers only. Audio randomness is fine; gameplay never uses it.
- Volume and brightness scale with impact speed: a gentle tap is quiet, a full-speed slam is loud and bright.
- In Godot: `AudioStreamRandomizer` for the variants (verified in the engine source), one `AudioStreamPlayer3D` per layer on the Marble.

### Visual and controller feedback (with the crack)
| Effect | Perfect | Good |
|---|---|---|
| **Hit-stop** | 3 ticks (25 ms) of freeze | none |
| **Marble squash** | Flattens against the wall, then springs out | Slight |
| **Impact mark** | A pencil-drawn crack star on the wall that fades over 1 s | Small smudge |
| **Sparks** | Ring of white + gold sparks | Small puff in the biome's colour |
| **Camera** | 0.08 s micro-shake | none |
| **Marble flash** | White flash, then glows in the chain colour | none |
| **Rumble** | Short, sharp, high-frequency pulse | Softer pulse |

Hit-stop is presentation only. The playtester simulates the same 3 ticks, so solutions stay exact.

### Candidate sounds from your library (to audition)
Found by filename only, so none are auditioned yet. Use them as starting points for layering.

| Layer | Files in `C:\GameDesign\sound-library` |
|---|---|
| Crack | `Double Trouble Audio - Wood Impacts and Debris/Impacts Soft - Short, Crack.wav`; `3maze - High Impact/short_bright_004.wav`; `3maze - FINAL IMPACT/toon_hit_022.wav` |
| Body (wood) | `Antisample - Rocks and Stones/Wood_Impact_Wood_Sawdust_5.wav` |
| Body (acrylic/glass) | `3maze - Kitchenware/drinks_glasses_touching_003.wav` |
| Ring | `Airborne Sound - Crisis Accents/Impact,Sound Design,Hit,Chime,Resonant Hit,Chime Accent,Tinkle,Fast.wav` |
| Glass shatter (glass surfaces) | `Airborne Sound - Elements Glass/Glass,Pint Glass,Break,Debris,Rock,Medium Distant.wav` |

If nothing has a bright enough crack, record one: two glass marbles knocked together, close-mic'd, layered with a wooden block tap. That's cheap and exactly the right sound.

### Where else the crack is used
- **Floor rebounds** use the same layers, with a lower Body pitch.
- **Rebounds off your own checkers** get a light wooden *clack*, like draughts pieces knocked together.
- **The King's blink** gets a quick ascending "ting" so you never confuse it with a rebound.


## King's Step (blink)
The blink must feel instant but readable:
- **Afterimages**: 4 gold ghost copies of you along the 2 m path, fading one after another (30 ms apart) and stretching thin.
- **Light streak** from start to end that flares and fades in 0.15 s.
- **Crown flash**: a small gold crown pops above the arrival point, spins and floats up as it fades (0.35 s).
- A soft burst at the arrival point and a light, airy "ting". **No camera movement**: the FOV kick was removed because it was headache-inducing.
- **Cooldown clock**: a small clock face appears over your head after a blink, and its red hand sweeps round until you can blink again (0.5 s).
- **Check!**: a refused blink plays a low buzz and a red "CHECK!" pop instead.


## Curling into the Marble
- A **very fast spinning flip** (0.11 s): the Pawn front-flips and shrinks as the marble pops up to full size with a slight overshoot.
- **Control switches instantly**: the animation is visual only, so it never delays a move.
- Uncurling plays it in reverse: the marble shrinks as the Pawn flips back up.

## The Marble looks like a marble
- A clear glass sphere (transparent, glossy, with a rim highlight) with a coloured **cat's-eye twist** inside. The twist takes the colour of your latest piece.
- While charging, the marble spins up hard in the aim direction, and a big arrow (white, then cyan, then gold at full charge) plus a dotted path show exactly where it will go.

## Brakes
Flicking the stick the other way brakes hard (60 m/s²), with little sparks and a skid tick, so a sudden reversal feels deliberate.


## Blink cooldown icon
A gold disc drawn on the character (always facing the camera, drawn on top) fills **clockwise from empty** over the 0.3 s cooldown. It has no clock hand. When it's full it pops and disappears: that's "ready".

## Blinking through bars
Every bar you pass through wobbles (a quick decaying rock), throws a little star of sparks at the crossing point, and plays a light metallic ping. A "Slipped through!" pop confirms it.

## Placed checkers
Landing on one bumps it down 0.14 m in 0.05 s, then it springs back with a slight overshoot.


## Blink (updated 2026-11-24)
- A zip of about 0.06 s with a strong ease-out. A gold see-through ghost of the character is left every couple of frames along the path, each fading in about 0.3 s.
- Departure: a soft whoosh. Arrival: the crown pops, a light "ting", and a tiny squash-settle.
- Snapping onto a checker adds a gold burst at your feet and a second chime.
- The Marble is now deep cobalt glass with an amber swirl (it was too pale).
