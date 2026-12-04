# Biome progress

ChatGPT keeps this up to date. Plan: [BIOMES.md](BIOMES.md).

**Next:** The Pearl Throne (25), then finish Bead Reef's art review and regression checks before Lantern Quilt.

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

## Problems

- Remaining 19 places and their artwork are not yet finished. No missing scenes are exposed through hub doors.
