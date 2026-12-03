# Five biomes: instructions for ChatGPT

You are making the art **and** the playable levels for five new biomes of Rebound, a precise 3D platformer made of craft materials (Godot 4.7, code in `C:\GameDesign\rebound`). Read this file, then [LEVEL-GUIDE.md](LEVEL-GUIDE.md), then start.

## Keep going: do not pause
- **Never stop to ask for feedback, approval or "shall I continue?".** Finish one thing, start the next.
- When something is undecided, pick the most fun option, note it in one line in `design/chatgpt/PROGRESS.md`, and carry on.
- Image limit reached, or a picture keeps failing? Build levels with the art you have and come back to it later.
- A level problem you can't fix after three honest tries? Write down what is wrong, leave that level off the hub and the level list, and move on. Return to it at the end.
- Update `PROGRESS.md` after every finished art set and level: done, next, problems. If your session restarts, read it and continue from "next".
- Stop only when all 5 biomes are finished, or you truly can't do any more work. Then write a short summary.

## What to make
Each biome has **6 places**: 1 hub + 4 stages + 1 finale. That is 30 playable levels in total.

| Part | What it is |
|---|---|
| **Hub** | A small open world to explore freely. No fixed route. Doors to the stages are found by wandering, with secrets in between. Safe: few or no hazards. |
| **Stages 1-4** | Precise obstacle courses. Each is a **different location** with its own colours, landmark, props and main obstacle idea. |
| **Finale** | A big set-piece course that mixes the biome's ideas and ends at its largest landmark. |

**Order:** finish one biome completely before the next, so there is always something to play.
1. Art for the biome's shared kit and the hub, then build the hub.
2. Stage 1: art, put the art in the game, build, test, commit. Then stages 2, 3, 4 and the finale the same way.
3. Next biome.

Biome order: Paper Skies, Bead Reef, Lantern Quilt, Woolly Winter, Paintbox Falls.

## The biomes
The places below are a starting point. Keep the biome's name, material and tool. Change, swap or improve anything else if you have a better idea, as long as the six places stay clearly different from each other.

### 1. Paper Skies (level numbers 10-15)
Origami mountains, pop-up book clouds and paper planes. **Tool: scissors** open the way.

| No. | Place | Colours | Landmark | Main idea |
|---|---|---|---|---|
| 10 | Hub: **The Open Book** | Sky blue, cream, sunflower | A giant pop-up book whose pages are the land | Walk between pop-up scenes; cut paper doors to find secrets |
| 11 | **Crane Peaks** | Mint, white, gold | An origami crane as big as a mountain | Thin fold ridges and sharp peaks |
| 12 | **Paper Plane Harbour** | Cobalt, tangerine, cream | A paper plane parked on a ruler runway | Jump between plane wings; paper flaps |
| 13 | **Confetti Canyon** | Teal, violet, lemon | A hole-punch archway | Round paper stepping dots, cut-through walls |
| 14 | **Letter Post Cliffs** | Kraft brown, sky blue, coral | A tower of envelopes with wax seals | Vertical climb through envelope flaps |
| 15 | Finale: **The Great Pop-Up Castle** | All of the above, gold edges | A castle unfolding from a book | Climb page by page, cutting each page open |

### 2. Bead Reef (20-25)
Bead coral, sequin fish and shimmery ribbon water. **Tool: pins**: swing between them.

| No. | Place | Colours | Landmark | Main idea |
|---|---|---|---|---|
| 20 | Hub: **Ribbon Lagoon** | Turquoise, cream, coral orange | A spiral shell made of beads | Islands joined by ribbon currents |
| 21 | **Coral Towers** | Coral orange, aqua, yellow | A bead coral tree | Small bead tops, rising |
| 22 | **Sequin Shallows** | Silver, sea green, lilac | A whale covered in sequins | Swing pin to pin over ribbon water |
| 23 | **The Sunken Jewellery Box** | Deep navy, gold, emerald | An open jewellery box with a turning dancer | Clasps, chains and narrow ledges |
| 24 | **Kelp Thread Forest** | Leaf green, teal, amber | Braided kelp to the surface | Tall swings and thread tightropes |
| 25 | Finale: **The Pearl Throne** | Pearl, turquoise, gold | A giant oyster with a pearl | A long swing chain around the shell, then up to the pearl |

### 3. Lantern Quilt (30-35)
A patchwork town at night with glowing tissue-paper lanterns. **Tool: sticky tape** joins the rooftops.

| No. | Place | Colours | Landmark | Main idea |
|---|---|---|---|---|
| 30 | Hub: **Patchwork Square** | Indigo, amber, cream | A lantern clock tower | Streets and roofs to explore at will |
| 31 | **Rooftop Row** | Navy, tangerine, teal | A crooked chimney stack | Tape bridges between sloping roofs |
| 32 | **The Night Market** | Plum, gold, lime | A lantern fish over the stalls | Hop awnings and hanging signs |
| 33 | **Washing Line Lane** | Dusk blue, peach, mint | A giant quilt on a line | Tightropes and cloth platforms |
| 34 | **Moon Canal** | Midnight, silver, warm yellow | A button moon on the water | Boats, low bridges, long tape crossings |
| 35 | Finale: **Festival of Lanterns** | Every lantern colour on indigo | A lantern dragon wound round the town | Run along and over the dragon to its head |

Night means a dark **sky**, never a dark path. Light every platform warmly.

### 4. Woolly Winter (40-45)
Knitted hills, pom-pom snow and icicle threads. **Main move: the Marble** (roll, charge, bounce) plus any tool.

| No. | Place | Colours | Landmark | Main idea |
|---|---|---|---|---|
| 40 | Hub: **Mitten Village** | Cream, berry purple, sky | A house made from a mitten | Knitted hills to roll down |
| 41 | **Pom-Pom Slopes** | White, mint, tangerine | A bobble hat mountain | Roll down, launch, land small |
| 42 | **Icicle Loom** | Pale blue, silver, violet | A loom hung with icicle threads | Blink through threads, narrow beams |
| 43 | **Scarf Railway** | Forest green, mustard, cream | A knitted steam train | A long scarf road over drops |
| 44 | **Aurora Cardigan** | Navy, aurora green, lilac | Giant cardigan buttons under northern lights | Button steps up a cardigan front |
| 45 | Finale: **The Knitted Yeti** | White, turquoise, gold | A friendly sleeping yeti | Climb from its feet to its hat without a slip |

There is no slippery-ice surface in the game. Don't fake one.

### 5. Paintbox Falls (50-55)
Watercolour islands and waterfalls pouring from paint tubes. **Tool: paint brush** turns primed pads into jelly.

| No. | Place | Colours | Landmark | Main idea |
|---|---|---|---|---|
| 50 | Hub: **The Palette** | White paper, all paints in small pools | An artist's palette lake | Colour pools lead to each stage |
| 51 | **Tube Falls** | Cobalt, aqua, white | A paint tube pouring a waterfall | Paint a pad, bounce up the falls |
| 52 | **Brush Forest** | Leaf green, ochre, cream | A forest of standing paintbrushes | Hop bristle tops and handles |
| 53 | **Washout Islands** | Soft peach, lilac, sea green | A half-finished painted island | Watercolour islands that fade to paper |
| 54 | **Chalk Quarry** | Slate, lemon, sky, mint | A tower of pastel sticks | Chalk pillars and ledges |
| 55 | Finale: **The Unfinished Masterpiece** | Starts white, ends full colour | A huge canvas on an easel | Climb the easel; the world gets more colourful as you rise |

## Art to make
**Once per biome (4 images):** key art of the whole biome, a map-like view of all 6 places, a shared material swatch sheet, a shared prop sheet.

**For every place (7 images, 30 places):**

| File | What | Format |
|---|---|---|
| `01-concept` | The place as the player sees it | 16:9 |
| `02-wall` | Backdrop wall, straight on | 16:9, left edge meets right edge |
| `03-sky` | Sky or far distance | Wide 3:1 strip, left meets right, detail spread over the full height |
| `04-top` | Plain surface to stand on | Square, calm, seamless |
| `05-side` | Decorated surface for platform sides | Square, seamless |
| `06-props` | 6-8 separate props, not touching | Pure white background |
| `07-landmark` | The landmark, whole, front view | Pure white background |

### Variety check
Before starting a place, compare it with the ones already made. It must differ in **at least four** of: main colours, time of day or weather, landmark shape, prop set, pattern, layout (climb, descent, ring, line, islands). Never recolour an old image and call it new.

### Style block: start every image prompt with this
> Art for a bright, very colourful 3D platformer video game. Everything is handmade from real craft materials at toy scale, with visible fibres, folds, stitches, beads or brush marks. Rich saturated colours, soft fuzzy edges, clear simple shapes. Cheerful, cosy and full of wonder. Places to stand are plain and clean; decoration sits on walls, sides, backdrops and props. No text, no letters, no logos, no watermark, no people and no characters from existing games.

Then add the biome's material, the place's colours and the item. For `02` to `05` also add: *"Flat even lighting, no shadows, no perspective, fills the whole frame, seamless repeating pattern."* For scenes, add warm light and a tilt-shift miniature feel.

### Art rules
- **Hazard red + black, and jelly pink, are reserved** for gameplay. Don't use them as decoration.
- Jelly, felt, glass and hazards look the same in every biome. Never redesign them.
- Seams were the main problem last time, mostly on walls. Check by putting the image next to itself. Fix by shifting it half its width and blending the join. Avoid diagonal stripes.
- Props need a clean outline and no shadow on the white background.
- References: `design/ref/scenery/` (the felt and embroidery look to match in quality).

### Where files go
- **Originals:** `output/imagegen/biomes/<biome>/<level number>-<place>/01-concept-v1.png`, with the prompt beside it as `01-concept-v1.prompt.txt`. Shared images go in `<biome>/shared/`. This folder is not in git.
- First, create an empty file `output/.gdignore` so Godot doesn't import all the originals.
- **In the game:** copy only what a level uses to `art/biomes/<biome>/<place>/`, as JPG (or PNG for cut-outs), longest side 1024 px, 2048 px for skies. Add a line to `art/textures/CREDITS.md`.

## When everything is done
Replay the weakest levels and improve them, then add bonus stages to whichever biome is most fun (numbers 16-19, 26-29 and so on).
