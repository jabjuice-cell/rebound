# Biome progress

ChatGPT keeps this up to date. Plan: [BIOMES.md](BIOMES.md).

**Next:** The Great Pop-Up Castle (15): art, eight-section finale mixing the paper routes, full tests and biome regression checks. Then Bead Reef.

## Done

- Paper Skies shared kit: key art, six-place map, material sheet and prop sheet saved with prompts under `output/imagegen/biomes/paper-skies/shared/` (built-in imagegen).
- 10 The Open Book: all seven images saved; 100 m open hub with miniature stage previews, five secrets, local fall recovery and only currently existing stage doors. `--autotest-level 10`: 15 checks, failed=0 (the one deliberate fall verifies recovery). Rendered and inspected.
- 11 Crane Peaks: all seven images saved and deployed. Six checkpoint sections, fold ridges over paper mountains, dotted cut gates, twenty route pips per section, three optional out-and-back secret routes, finish card returning to The Open Book. `--autotest-level 11`: 15 checks, failed=0, no deaths; includes all six sections, actual secret collection and a continuous start-to-finish run (8,318 physics ticks). Rendered and inspected.
- Shared biome scenery, hub and level classes; route test driver sends ordinary controller input and records it under `output/biome-route-*.json`. F2 level list now scrolls and follows gamepad focus.
- 12 Paper Plane Harbour: seven images saved and deployed; six sections turn across wing-shaped platforms, descending folds, cut gates and a final runway. All six section routes, three secrets and the continuous run passed: 15 checks, failed=0, zero deaths (continuous run 8,193 ticks). Rendered and inspected.
- Existing regressions after shared framework: `--autotest-board` 10 checks, `--autotest` 1 check, `--autotest-debug` passed every menu/character/level switch; all failed=0, no script errors. Existing shutdown resource warnings remain.
- 13 Confetti Canyon: seven images saved and deployed, six sections on a rising circular chain of round punched-paper dots, cut gates, arch landmark, three secrets. All sections, secrets and continuous run passed: 15 checks, failed=0, zero deaths (10,286 continuous ticks). Rendered and inspected; moved distant cutouts back to the boundary after spotting an obstructed sightline.
- 14 Letter Post Cliffs: seven images saved and deployed; six sections climb envelope stacks in three-direction switchbacks. All six sections, three secrets and the continuous route passed after camera guidance was added: 15 checks, failed=0, zero deaths (8,613 continuous ticks). A middle-section render was inspected to check the turned view and stacked route.

## Choices made

- 2026-12-03: Warm ambient light and a calm top-surface shader suppress decorative artwork on landing faces; patterns stay on sides and backdrops. Initial render was too busy; corrected before saving.
- 2026-12-03: Ten route beats per section produce approximately 10–14 second sections in Crane Peaks. No physics, player controls, or reserved gameplay materials changed.
- 2026-12-03: Hub doors are installed as their real scenes arrive. Final hub test will be rerun when all five courses and the next hub exist.
- 2026-12-03: Original generated images and prompts remain in ignored `output/`; only deployed assets enter `art/biomes/`. Tile boundaries are blended into matching edges during import preparation, leaving originals intact.
- 2026-12-03: Another task is editing kart racing in this shared checkout. Its files and staged changes are preserved; biome commits explicitly name their own files.
- 2026-12-03: Raised walking bridges now meet the near edge of their landing, and cut gates sit on level bridge spans. This fixes the little vertical lip that blocked the original Confetti Canyon gate test.
- 2026-12-03: Turning courses now orient the camera and spawn toward the outgoing route, with gentle guidance at landings. The test driver converts its intended world direction into normal camera-relative stick input. Tests retain the real controls and movement rules.

## Problems

- Remaining 25 places and their artwork are not yet finished. No missing scenes are exposed through hub doors.
