# Biome progress

ChatGPT keeps this up to date. Plan: [BIOMES.md](BIOMES.md).

**Complete:** All five biomes, both bonus courses, artwork, visual review and final verification are finished and saved. Start through the Move Lab portal or use F2 to choose a level.

## Done

- Paper Skies shared kit: key art, six-place map, material sheet and prop sheet saved with prompts under `output/imagegen/biomes/paper-skies/shared/` (built-in imagegen).
- 10 The Open Book: all seven images saved; 100 m open hub with miniature stage previews, five secrets, local fall recovery and only currently existing stage doors. `--autotest-level 10`: 15 checks, failed=0 (the one deliberate fall verifies recovery). Rendered and inspected.
- 11 Crane Peaks: all seven images saved and deployed. Six checkpoint sections, fold ridges over paper mountains, dotted cut gates, twenty route pips per section, three optional out-and-back secret routes, finish card returning to The Open Book. `--autotest-level 11`: 15 checks, failed=0, no deaths; includes all six sections, actual secret collection and a continuous start-to-finish run (8,318 physics ticks). Rendered and inspected.
- Shared biome scenery, hub and level classes; route test driver sends ordinary controller input and records it under `output/biome-route-*.json`. F2 level list now scrolls and follows gamepad focus.
- 12 Paper Plane Harbour: seven images saved and deployed; six sections turn across wing-shaped platforms, descending folds, cut gates and a final runway. All six section routes, three secrets and the continuous run passed: 15 checks, failed=0, zero deaths (continuous run 8,193 ticks). Rendered and inspected.
- Existing regressions after shared framework: `--autotest-board` 10 checks, `--autotest` 1 check, `--autotest-debug` passed every menu/character/level switch; all failed=0, no script errors. Existing shutdown resource warnings remain.
- 13 Confetti Canyon: seven images saved and deployed, six sections on a rising circular chain of round punched-paper dots, cut gates, arch landmark, three secrets. All sections, secrets and continuous run passed: 15 checks, failed=0, zero deaths (10,286 continuous ticks). Rendered and inspected; moved distant cutouts back to the boundary after spotting an obstructed sightline.
- 14 Letter Post Cliffs: seven images saved and deployed; six sections climb envelope stacks in three-direction switchbacks. All six sections, three secrets and the continuous route passed after camera guidance was added: 15 checks, failed=0, zero deaths (8,613 continuous ticks). A middle-section render was inspected to check the turned view and stacked route.
- 15 The Great Pop-Up Castle: seven images saved and deployed; eight sections climb a spiral of the biome's craft shapes into a real 3D castle entrance. All eight sections, three secrets and the continuous run passed: 17 checks, failed=0, zero deaths (13,926 continuous ticks). Start and final-section renders inspected. The castle was rotated to meet the incoming route after its original book edge obstructed the approach.
- **Paper Skies complete:** all six playable places; 46 art slots plus three corrected plain-floor variants; 36 deployed assets. Full biome suite passed 100 checks, failed=0. Board 1, Move Lab movement, debug menu and arena regressions passed. Compact evidence: `design/chatgpt/test-results/paper-skies.json`; art checks and concept/game review: `output/biome-review/paper-skies/` (no dimension or tile-edge issues).
- Crane Peaks was improved with narrow connecting fold ridges and retested fully; all routes remain death-free. A Paper Skies portal now connects from the Move Lab arena.
- Bead Reef shared kit: key art, six-place map, materials and prop sheet saved with prompts.
- 20 Ribbon Lagoon: all seven images saved and deployed. Open ribbon paths, a climbable bead-spiral shell, stage miniatures, two hidden nooks and three raised secret routes. Full hub checks passed (15 checks with the first stage door present, failed=0; the deliberate fall verifies local recovery). The new onward door from Paper Skies also passed in the 25-check hub run. Rendered and inspected.
- 21 Coral Towers: all seven images saved and deployed. Six sections climb round bead towers in a spiral, with two pin-swing chasms. All sections, three secrets and continuous run passed: 18 checks, failed=0, zero deaths (8,020 continuous ticks); tests also verify a real latch and swing. Render inspection caught a decorative bead protruding through the opening floor; moved every support below its landing before saving.
- 22 Sequin Shallows: seven images saved and deployed. Six silver/lilac sections swing across open ribbon-water chasms between low sequin pads, around a sequin whale. All sections, secrets and continuous run passed: 22 checks, failed=0, zero deaths (8,095 continuous ticks), including real swing checks in every section. Rendered and inspected.
- 23 The Sunken Jewellery Box: seven images saved and deployed. Six rising switchback sections of gold clasps and chain-trimmed ledges, two swing chasms, three secrets, and a clockwork flower dancer in the open box. Full test: 18 checks, failed=0, zero deaths (7,935 continuous ticks). Rendered and inspected; dancer motion is driven by physics ticks and resets with each attempt.
- 24 Kelp Thread Forest: seven images saved and deployed. Six rising green/amber sections mix tall swings and the game's real 0.3 m yarn tightropes. The fixed strands survive checkpoint resets. All section routes, three secrets and continuous run passed: 22 checks, failed=0, zero deaths (8,103 continuous ticks); each section verifies a real swing. Rendered and inspected.
- 25 The Pearl Throne: all seven images saved and deployed. Eight sections combine bead tops, long swings, chain ledges and a tightrope; a four-step approach ends on the real pearl's crown. Full test: 26 checks, failed=0, zero deaths. The continuous run also passed after rotating the finish flag to face the approach (11,352 ticks; four follow-up checks). Start and pearl-crown views inspected.
- **Bead Reef complete:** six playable places, 46 art slots and 36 deployed assets. All 129 biome checks passed, as did Board 1, movement and debug-menu regressions. Evidence: `design/chatgpt/test-results/bead-reef.json`. Shared sheets, concepts, in-game views and repeated-tile previews were inspected; dimension and edge checks report zero issues in `output/biome-review/bead-reef/`.
- Lantern Quilt shared kit: all four images saved, explicitly set at night with warm, readable paths.
- 30 Patchwork Square: seven images saved and deployed. A night town with real sloping roof collision, a lantern clock tower, five secrets including a rooftop route, and stage-preview miniatures. All initial exploration checks passed (13 checks, failed=0; one deliberate fall). The new onward connection from Ribbon Lagoon also passed. Arrival view rendered and inspected; street lamps and pips were moved off the central sightline.
- 31 Rooftop Row: seven images saved and deployed. Six navy/tangerine/teal sections cross chimney roofs and lay tape over increasing alley gaps. Every section, three secrets and the continuous route passed: 22 checks, failed=0, zero deaths (10,914 continuous ticks), with actual tape-laying checks in every section. Rendered and inspected with warm, plain landing faces against the night sky.

- 32 The Night Market: seven images saved and deployed. Six plum/gold/lime market sections hop stall awnings and lay tape across alleys, with a glowing lantern fish landmark. All sections, three secrets and the continuous route passed: 22 checks, failed=0, zero deaths (10,783 continuous ticks). Imported, rendered and inspected.

- 33 Washing Line Lane: seven images saved and deployed. Hanging duvet platforms, peg details and two narrow washing lines per section contrast with the market stalls. All sections, three secrets and the continuous route passed: 22 checks, failed=0, zero deaths (11,838 continuous ticks). Imported, rendered and inspected.

- 34 Moon Canal: seven images saved and deployed. Six low midnight/silver sections cross boat decks and longer tape gaps, curling under real low bridges above a blue cloth canal. All sections, three secrets and the continuous route passed: 29 checks, failed=0, zero deaths (11,775 continuous ticks); the first section also passed a four-check follow-up after scenery changes. Imported, rendered and inspected.

- 35 Festival of Lanterns: seven images saved and deployed. Eight spiral sections combine roofs, market stalls, washing lines, low bridges and a glowing dragon spine, ending on its head. All sections, three secrets and the continuous route passed: 28 checks, failed=0, zero deaths (16,498 continuous ticks). Start and crown views inspected; lowered side fins and shortened the head decoration after spotting overlap with the approach.
- **Lantern Quilt complete:** six playable places, 46 art slots and 36 deployed assets. All 146 biome checks passed, plus Board 1, movement and debug-menu regressions. Earlier tape courses and all five hub doors were rechecked. Evidence: `design/chatgpt/test-results/lantern-quilt.json`; shared art, per-place art and repeated-tile previews inspected, with zero dimension or edge issues in `output/biome-review/lantern-quilt/`.

- Woolly Winter shared kit: key art, six-place map, material sheet and props saved with exact prompts.
- 40 Mitten Village: seven images saved and deployed. Open snowy knit hub, two rolling hills, five secrets including a real Marble hill ascent and a stepped climb onto the physical mitten thumb. Full hub test passed 14 checks, failed=0 (one deliberate recovery fall); the onward Lantern Quilt door passed its 25-check hub run. Imported, rendered and inspected.

- 41 Pom-Pom Slopes: seven images saved and deployed. Six white/mint/tangerine descending sections with real rolling ramps, charged gaps, broad launch rest pads and pom-pom supports. All sections, three secrets and continuous route passed: 29 checks, failed=0, zero deaths (9,076 continuous ticks); real charge and launch are asserted. Imported, rendered and inspected.

- 42 Icicle Loom: seven images saved and deployed. Six pale-blue/silver/violet rising sections alternate rolling platforms with narrow beam bridges and real thin-thread barriers. All sections, three secrets and continuous route passed: 29 checks, failed=0, zero deaths (9,299 continuous ticks); actual foot blinks are asserted in every section. Imported, rendered and inspected.

- 43 Scarf Railway: seven images saved and deployed. Six forest-green/mustard/cream sections roll along three narrow wool scarf roads per section, hop train-car landings and charge over drops. The locomotive has a rounded boiler, cab windows, wheels and wool smoke. All sections, three secrets and continuous route passed: 29 checks, failed=0, zero deaths (9,628 continuous ticks). Imported, rendered and inspected.

- 44 Aurora Cardigan: seven images saved and deployed, with explicit night skies and green/lilac aurora ribbons. Six climbing sections use round button landings and foot jumps; upright button flowers mark the sides without suggesting false landing pads. The real 3D cardigan has a placket, pockets and four-hole buttons. All sections, three secrets and continuous route passed: 15 checks, failed=0, zero deaths (8,003 continuous ticks). Imported, rendered and inspected.

- 45 The Knitted Yeti: seven images saved and deployed. Eight spiral sections mix rolling launches, real thread blinks, scarf roads and a foot-jump button section. Four final steps reach the sleeping yeti's hat pom-pom. All sections, three secrets and continuous route passed: 36 checks, failed=0, zero deaths (11,829 continuous ticks). Start and crown views inspected.
- **Woolly Winter complete:** six playable places, 46 art slots and 36 deployed assets. All 162 biome checks passed, plus Board 1, movement and debug-menu regressions. All five hub doors and actual Marble hill exploration were verified. Evidence: `design/chatgpt/test-results/woolly-winter.json`; shared/per-place art and repeated tiles inspected, with zero dimension or edge issues in `output/biome-review/woolly-winter/`.

- Paintbox Falls shared kit: all four images saved with exact prompts.
- 50 The Palette: seven images saved and deployed. Eight paint colours, five coloured stage approaches, a real palette sculpture, paintbrush groves and five secrets. One secret requires painting a primed pad and taking an actual jelly bounce. Full exploration passed 14 checks, failed=0 (one deliberate fall); the new onward door from Mitten Village passed its 26-check hub run. Imported, rendered and inspected.

- 51 Tube Falls: seven images saved and deployed. Six cobalt/aqua climbing sections paint primed pads and bounce above falling paint streams; the tilted tube has a connected nozzle and coloured label. All sections, three secrets and continuous route passed: 22 checks, failed=0, zero deaths (9,085 continuous ticks). Imported, rendered and inspected.

- 52 Brush Forest: seven images saved and deployed. Six green/ochre/cream turning sections hop bristle crowns and handle supports, with painted springs climbing through a tall brush grove. All sections, three secrets and continuous route passed: 22 checks, failed=0, zero deaths (8,978 continuous ticks). Imported, rendered and inspected.

- 53 Washout Islands: seven images saved and deployed. Six peach/lilac/sea-green sections descend along layered paper shelves between painted springs. Tops and sides progressively fade to mostly blank paper. All sections, three secrets and continuous route passed: 22 checks, failed=0, zero deaths (8,835 continuous ticks). Imported and inspected in start and finish renders, including the live fade shader.

- 54 Chalk Quarry: seven images saved and deployed. Six slate/lemon/sky sections rise through pastel pillars and three-direction switchbacks, with painted springs between the ledges. All sections, three secrets and continuous route passed: 22 checks, failed=0, zero deaths (9,131 continuous ticks). Start and third-section renders inspected.

- 55 The Unfinished Masterpiece: seven images saved and deployed. Eight spiral sections climb painted springs and the biome's craft shapes to the easel crown. Foreground surfaces and the backdrop gain colour with height, from blank paper to full colour. All sections, three secrets and continuous route passed: 26 checks, failed=0, zero deaths (12,746 continuous ticks). Start and crown views inspected; no shader errors.
- **Paintbox Falls complete:** six playable places, 46 art slots and 36 deployed assets. All 138 biome checks passed, plus Board 1, movement and debug-menu regressions. All five hub doors and the paint-and-bounce secret were checked. Evidence: `design/chatgpt/test-results/paintbox-falls.json`; shared/per-place art and repeated tiles inspected, with zero dimension or edge issues.
- **All five core biomes complete:** 30 playable places, 230 art slots plus three retained corrected variants, and 180 deployed assets. Final replay and bonus work follow below.

- Weakest-course replay: Tube Falls passed all 22 checks again after the shared paint-input refinements; its continuous run remains death-free (9,079 ticks). Chalk Quarry also passed after the overhead landmark correction.
- 26 The Chime Current: seven new images, a giant bead-bell wind chime, six circular sections with paired pin swings and fixed thread bridges, three secrets. Full course passed 22 checks, failed=0, zero deaths (8,315 continuous ticks). The new Ribbon Lagoon door passed its full 27-check hub test after routing around a raised secret shelf. Imported, rendered and inspected; Bead Reef art checks report 53 slots, 42 deployed assets, zero issues.

- 27 Compass Crossing: seven new images, a real sequin compass rose, six broad-turn sections with paired swings and narrow needle walks, three secrets. Full course passed 22 checks, failed=0, zero deaths (8,250 continuous ticks). Ribbon Lagoon passed all 29 checks with both bonus doors. Imported, rendered and inspected; Bead Reef now has 60 art slots and 48 deployed assets, with zero art-check issues.
- All artwork complete: 244 art slots across 32 places and five shared kits; three earlier corrected variants retained. The debug level list now sorts by level number and remains scrollable with gamepad focus.

- **Final verification (2026-12-05):** all 32 places passed the complete replay: 731 biome checks, plus 22 existing regression checks, 753 total, zero failures and no script or shader errors. Every course finished death-free. Five intentional hub falls verified local recovery. Final evidence: `design/chatgpt/test-results/all-biomes.json`; per-biome reports have been refreshed from this replay.
- **Final art inventory:** 244 art slots, 247 original PNGs including three retained corrected variants, 192 deployed JPGs, exact prompt sidecars for every original, no dimension, aspect or tile-edge issues. Built-in ChatGPT imagegen originals remain in `output/imagegen/biomes/`. Review gallery: `output/biome-review/index.html`.

## Choices made

- 2026-12-03: Warm ambient light and a calm top-surface shader suppress decorative artwork on landing faces; patterns stay on sides and backdrops. Initial render was too busy; corrected before saving.
- 2026-12-03: Ten route beats per section produce approximately 10–14 second sections in Crane Peaks. No physics, player controls, or reserved gameplay materials changed.
- 2026-12-03: Hub doors are installed as their real scenes arrive. Final hub test will be rerun when all five courses and the next hub exist.
- 2026-12-03: Original generated images and prompts remain in ignored `output/`; only deployed assets enter `art/biomes/`. Tile boundaries are blended into matching edges during import preparation, leaving originals intact.
- 2026-12-03: Another task is editing kart racing in this shared checkout. Its files and staged changes are preserved; biome commits explicitly name their own files.
- 2026-12-03: Raised walking bridges now meet the near edge of their landing, and cut gates sit on level bridge spans. This fixes the little vertical lip that blocked the original Confetti Canyon gate test.
- 2026-12-03: Turning courses now orient the camera and spawn toward the outgoing route, with gentle guidance at landings. The test driver converts its intended world direction into normal camera-relative stick input. Tests retain the real controls and movement rules.
- 2026-12-03: Hubs now mix sheltered ground secrets and stepped high secrets; large hub sculptures have matching collision hulls. Arrival terraces give a wider landmark view. Bead pins are grabbed after jumping, so a swing does not accidentally open pin-firing mode.
- 2026-12-04: Sky strips now use their full image rather than a magnified corner, and the camera's draw distance includes the whole backdrop. This removes the blank rectangular horizon gap on long courses. Distant art is softened to keep nearby landings distinct.
- 2026-12-04: World signs now show just the section name, placed outside the route; the HUD gives one short action and Help retains the full explanation. Finales have visible approaches onto their landmark crowns, and finish flags face the incoming path.
- 2026-12-04: Lantern Quilt uses a genuinely dark sky and ground horizon, cream-lit landings and warm paper lantern materials. Soft paper, wool and cloth surfaces accept pins; tiny decorative stage previews do not advertise fake pin targets.

- 2026-12-04: Tape seeks a landing corner automatically; the input driver now follows the actual visible ribbon rather than assuming a straight bridge to the platform centre. The first angled washing-line crossing failed before this correction; the full route now passes.

- 2026-12-04: Opening landmark previews now sit ahead of each course in its actual starting direction, so angled courses show their destination motif immediately.

- 2026-12-04: Winter scenery retains the global knit normal and roughness maps but uses neutral diffuse colour, preserving cream/lilac/blue instead of inheriting the orange wool photograph. Global felt and other gameplay materials are untouched. The winter arrival camera includes the full mitten; travel doors sit outside that view.
- 2026-12-04: Mitten secret routes follow the actual hill and spaced thumb steps. A buried hill token and overlapping early stairs were corrected before saving; the full exploration test passes.

- 2026-12-04: Winter launch pads allow a pause before and after a charge. The driver uses a controlled partial charge, uncurls to brake, and waits for the landing rebound window to pass. Full-charge overshoot and a late-section roll off the charging edge were fixed through route/controller-input choices, with no changes to player physics.

- 2026-12-04: The Yeti finale now mixes actual mechanics as well as scenery. Its button section uses ordinary foot-sized gaps, and the angled charge landings have broad rest pads. Both failing sections were isolated, corrected and rerun before the full death-free finish.

- 2026-12-04: Paintbox Falls uses the existing primed pad, jelly appearance and bounce rules. Its optional hub route teaches X to paint, then curl to bounce. The final hub ends the five-biome travel chain.

- 2026-12-04: The paint driver now lets the Marble settle before its deliberate hop. This avoids an unintended perfect rebound when curling onto a newly painted pad; the complete Tube Falls run passes with normal input.

- 2026-12-04: Tall opening previews now sit lower according to model height. Tube Falls was recaptured to verify its tube fits vertically; Brush Forest shows whole bristle silhouettes instead of cropped handles.

- 2026-12-05: A chalk landmark pillar overhung the third spring. The trace now identifies overhead bodies; moving the landmark beyond the course footprint cleared the obstruction. Angled spring landings also have clearance around the full primed pad, and the driver can finish walking onto a landing after the bounce. No controller or physics changes.

- 2026-12-05: The Masterpiece uses height-driven colour on plain tops, decorated sides and the backdrop. Global jelly, felt, threads and player physics keep their original behaviour and appearance.

- 2026-12-05: Chose Bead Reef for two bonus routes because its pin swings support paired-swing timing and changes of direction. Bonus art is appended after the original 230 manifest slots, preserving existing asset indices and masters.

- 2026-12-05: The final all-doors hub capture revealed that the Scarf Railway portal obscured the wider Winter arrival camera. Shortened that view, recaptured it with the full mitten visible, and reran all 26 hub checks successfully. The source physics and player controller were not changed.

## Problems

- None. All 32 places and their artwork are finished; final verification passed.
