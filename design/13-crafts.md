# 13 — Crafts: Knit's tools, soft materials and paint worlds

## Knit, locked in (2026-11-24)
The reference art you made is now **the** Knit:
- A **crocheted mustard-yellow yarn creature** with chunky knit stitches.
- **Dark brown four-hole button eyes** sewn on with an X stitch, and a stitched smile.
- Chunky knitted arms and legs, and a loose strand of yarn for a tail.
- **Curling up:** it tucks into a ball, the yarn wraps round it, and it becomes a wound **ball of yarn** with the loose end trailing as it rolls.

Save the image as `design/ref/knit_reference.png` so it lives with the project. **C** cycles the yarn colour.

### The Blender model (built 2026-11-24)
- `art/blender/gen_textures.py` makes greyscale crochet and wound-yarn stitch textures (numpy + Pillow); the game tints them with the yarn colour.
- `art/blender/build_knit.py` builds Knit from the concept sheet in Blender 5.3 and exports `art/models/knit.glb`. It is one skinned mesh on a rig (root, torso, head, arms, thighs, shins, ball): a big knitted head, dark four-hole button eyes with a yellow X stitch, a stitched smile, a small body, chunky arms and legs, and a wound ball of thick plied yarn.
- **Clips (made in Blender):** idle, run, jump, fall, curl. The game advances the AnimationPlayer by hand each physics tick, so it stays deterministic. Run speed follows ground speed. The curl clip is scrubbed by the curl amount, so tucking in and unrolling are one animation played both ways.
- The game still adds its own squash, lean, flip and rolling spin on top.
- The head's stitch rows run over the top and down the face (its pinch points sit at the sides). The yarn tail uses the yarn colour.
- Rebuild: `blender.exe --background --factory-startup --python art/blender/build_knit.py -- <project root> [preview.png]`, then `--import` in Godot. If the glb is missing, the old primitive Knit is used.

## Decided: one character, Knit, with craft tools (built 2026-11-24)
**Tools are on the D-pad** (keys 1–4): up = pins, right = spare buttons, down = scissors, left = tape. **X uses the tool; B always blinks** (on foot).

### Tool rules (2026-11-25)
- **Pin:** Knit has one. X fires it, auto-aimed at the nearest cork / felt / paper in view (a green ring shows the target). X again pulls it back on its yarn. A pinned felt crate is dragged; a pinned **droppable plank** falls. There is no first-person mode.
- **Tape:** X on the ground. If a platform at the same height is in range across a gap, the tape bridges straight to it; otherwise you steer it. It starts a little slower.
- **Scissors:** X snips: the blades open and close three times, Knit lunges, paper confetti pops, and the dotted section falls away. A later step could be a short cut along the dotted line: Knit walks the blades down the line while the paper splits behind them.
- **Spare buttons:** X drops one in the air, tosses one on the ground.
- Knit visibly holds the selected tool in his right mitt. Three yarn curls on his head wobble with physics. Walk or run depends on how far the stick is pushed. **B / Q** uses the tool on foot (as the ball, B is still the charge). **X / E** stays Knit's yarn button: spin round, pull and hang from pins. Each course section hands you the right tool as you arrive. Built: **pins, spare buttons, snap, sticky tape (tool and dispenser), scissors, paint brush** (paint is on the tool wheel only, LB). Button and Taw are no longer playable; their code is kept for reference.

### The original proposal
Instead of switching characters, Knit could carry a **tool wheel** (hold LB to pick a tool, then use it with B). Every tool is a craft item:

| Tool | Use | Works on |
|---|---|---|
| **Pins** (built) | Aim in first person, fire. Pins become swing points; two pins close together are **stitched** into a tightrope; a pin **holds down** moving paper or felt; **X pulls** pins back or drags felt crates | Soft materials only: cork, felt, paper, fabric, foam. Glass, metal and wood bounce them off (*tink*) |
| **Spare buttons** (built, now on Button) | Drop one under your feet in the air; toss one ahead on the ground; stack two for a spring; **snap** (press-stud) onto one exactly | Anywhere |
| **Sticky tape** (built as a dispenser) | Lay a strip and steer it round corners until it sticks to the next ledge; it becomes a walkway | Any ledge |
| **Scissors** | Cut along dotted lines: a door in a paper wall, a thread holding a platform, a rope bridge behind you | Paper, card, thread |
| **Paint brush** | Paint a path on a paper wall and jump **into** it as a flat 2D section; paint a colour to make matching platforms solid | Paper and poster walls |
| **Pencil and eraser** | Draw a short ledge (limited lead); rub out a drawn hazard | Paper |
| **Glue** | Make a surface sticky to climb; glue a loose piece into a bridge | Card, wood |

What this means:
- **Button and Taw** would become tools or skins rather than characters: Button's snap and spare buttons move onto the tool wheel.
- **Levels signal their tool through material.** Cork means pins, paper means scissors or paint, a dotted line means cut here.
- **Speed vs precision** becomes a choice of tool, not of character: pins and swings for speed, buttons and the snap for precise moves, tape and paint for puzzles.

## Soft-material language (all levels)
| Material | Look | Pins | Other tools |
|---|---|---|---|
| Cork | Warm brown, speckled | Stick | — |
| Felt | Matte, fuzzy | Stick | — |
| Paper | Off-white, thin | Stick (and pin it still) | Scissors cut it, paint works on it |
| Glass | Clear | Bounce (*tink*) | — |
| Wood / plastic | Glossy | Bounce | Glue works |

## Paint brush prototype (built 2026-12-01)
**Paint changes what a surface does, using the global surface rules.** No new physics: paint swaps one known surface for another.
- **What it paints:** only **primed felt pads**: pale felt with a **dashed pink border** (the same look in every biome). Group `paintable`, built with `LevelBuilder.paint_pad()`.
- **X on foot:** paints the pad you stand on or face (reach `paint.reach` in `physics.json`, 1.6 m) into **pink jelly**. X again **washes** it back to felt. Paint washes off when you die (the pad is `resettable`).
- **Why it matters:** felt deadens the Marble; jelly always bounces it perfectly and high (`surfaces.jelly`). So paint turns a dead floor into a trampoline.
- **Model:** a procedural brush in Knit's mitt (wooden handle, pink knob, silver ferrule, pink bristles, from the felt tool-badge sheet), held tip-up. X plays a stroke: the tip swings down to the floor and back.
- **Practice spot:** craft yard, north-west corner: paint the pad, jump, curl, bounce to the 5 m ledge with a token.
- **Autotest:** `--autotest-paint` bounces on the felt (dead, about 2.9 m), paints it, bounces on the jelly (about 8.6 m). Prints `PAINT OK`.

Next ideas (not built):
- **Paint pots** load the brush with a colour: pink = jelly, amber = sticky (Knit clings to a painted wall and slides slowly), blue = slippery (ice).
- Limited paint per pot, so a section is a small puzzle about where to spend it.
- Paint on paper walls is still the way into the 2D paint worlds below.

## Paint worlds (next big idea, not built)
Paper and poster walls are **2D painted worlds**. Paint a doorway, or jump into an existing painting, and you become a flat painted Knit running along a side-on painting. It's a change of pace between 3D sections and a natural home for the pencil, eraser and scissors. The prototype plan:
1. Lock movement to the wall's plane.
2. Switch to a side-on orthographic camera.
3. Flatten Knit with a painted outline shader.
4. Use painted platforms flush with the wall.

## Built in the arena's craft yard (north of the arena, through the gap in the rim)
- A cork wall and a cork ceiling (the pin gallery), and a glass wall that pins bounce off.
- A flapping paper bridge: pin it while it's flat, then walk across.
- A felt crate with a pin handle: pull it under the ledge with X, then climb.
- A sticky-tape dispenser: press Y / F, steer round the wall to the far ledge.
