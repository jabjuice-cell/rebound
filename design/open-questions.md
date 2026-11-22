# Open questions

Decide these as we go. Move each to the relevant doc once answered.

## Transformations
1. **Which 6 hats form the first ring?** Recommended: Propeller, Firework, Bubble, Anvil, Magnet, Lantern (see `02-transformations.md`). Swap any from the bench.
2. **Which hat do we prototype first?** Recommended: **Firework** (simplest to build, combos hardest with the Rebound Ball) or **Bubble** (most unique).
3. **Combo nodes: stack both hats, or swap at pedestals?** Recommended: stack (X + B), pedestals only for the Crown finale.
4. Do air hats refresh on *any* perfect rebound? (Currently yes — rewards the core skill everywhere.)

## Moveset
5. Is the ball a hold (RT held = ball) or a toggle? Hold is more expressive; toggle is easier on the hands for long rolls.
6. Should there be any move that's always available for recovery (e.g. a tiny air-dash), or is the base set pure?

## Structure
7. Should the web itself be generated per seed (different hat order/combos) or always the same ring?
8. Does an assist mode exist (slower game speed, wider perfect window)? It doesn't change the generator, only `physics.json` multipliers.
9. What does clearing a node unlock besides its hat — cosmetics, web shortcuts, a time trial?

## Generator
10. Levels: built from **procedural primitive shapes** (rounded boxes with glossy shaders — fast, consistent) or **modular art kits** (more character, much more art)? Recommended: primitives first, kits later per biome.
11. When the validator can't build a valid level for a seed after N retries — fall back to a new sub-seed silently, or flag for review?
