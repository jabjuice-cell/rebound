# Level engine (biome courses)

`BiomeLevel._build()` no longer lays out a line of near-identical pads. Each JSON section is expanded by `scripts/world/biomes/course_planner.gd` (`CoursePlanner`) into a beat-based course. Same level id gives the same course: the RNG seed is `hash("<level id>:<section index>:<GENERATOR_VERSION>")`; no global randomness. Bump `GENERATOR_VERSION` to reshuffle every course.

## Flow of a section
1. **Teach**: the section's key mode (its first non-jump step in the JSON) on a wide approach pad, at 55% of the section's difficulty. A section with no special mode opens with a calm beat.
2. **Develop**: fillers and the remaining anchors, picked so tension and release alternate and no beat repeats back to back (or three times in a row).
3. **Twist**: the hardest beat, at difficulty x1.15 + 0.1. Swing sections twist into a swing chain (two pins in a row).
4. **Rest**: a 7 x 7 pad, which is also the next section's checkpoint pad.

Anchors are the JSON steps whose `mode` is not `jump`/`roll` (walk, cut, tape, swing, thread, paint, charge, roll_down, duck, scarf). They are always built, in the order written, so the autotests (`used_swing`, `used_tape`...) still prove them. Fillers use the section's `jump` or `roll` mode.

## Difficulty curve (`data/rules/design.json` -> `course`)
- Level position `t = section / (sections - 1)`, minus `dip` right after every third (hard) section: a sawtooth.
- The level's tier (0 = Paper Skies first level, 1 = Paintbox finale) sets where the ramps end: gap 0.45 -> 0.62..0.80 of the flat jump range, pad size 5 -> 3.6..2.5 m, climb per step 0.25 -> 0.5..0.8 of jump height. Marble (`roll`) sections are capped (`roll_*`).
- Nothing exceeds `gap_hard_cap` (0.84).

## Beats
Fillers: `stairs`, `long_jump`, `zigzag`, `drop_climb`, `tightrope` (narrow walk, foot only), `strip_run` (long narrow pad), `hazard_hop` (pins in a gap), `sweep` (long curve of round pads), `hairpin` (U-turn), `fork` (safe arc plus a harder shortcut pad with a pip), `tall_step`.
Anchors: `paint` (jelly bounce to a high ledge), `thread` (blink), `cut`, `tape`, `swing` (+ chain), `charge`, `roll_down`, `scarf`, `duck`, `walk`.
Not built (no mover exists in LevelBuilder): moving platforms, crumbling glass pads.

## Path shape
Heading = layout base (ring/spiral/switchback/harbour/roofs/market/zigzag/forest, else a gentle lean per section) + bounded wander (`wander_max`, relaxing back each pad) + beat offsets. Height steers toward `net_climb` metres per section for the layout (ascent climbs, descent falls). `BiomeLevel` keeps a footprint list of every pad: a pad that would intersect, or sit within `head_clearance` above or below, an earlier pad turns until it is clear. Rects are turned to face the way you travel.

## Extras
- Pips: 2 per pad. Secrets: 3 per level, out-and-back from a checkpoint (side chosen clear of other pads).
- Balloons: 0-2 packs per section from section 2, beside the route (>= `clearance` m from every route line, so the ~2.5 m leash never reaches the bot). Needs `LevelBuilder.balloon_pack`.
- The route bot (`biome_route_input.gd`) reads each pad's `shape` and `yaw`.
