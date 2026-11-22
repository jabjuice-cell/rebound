# Open questions

Decide these as we go. Move each to the relevant doc once answered.

## Pieces
1. **Which 6 pieces form the first ring?** Recommended: Spinning Top, Tiddlywink, Domino, Die, Jigsaw Piece, Reversi Disc (see `02-pieces.md`). The Knight is the strongest bench pick to swap in.
2. **Which piece do we prototype first?** Recommended: **Domino** (most unique, and placing a wall to rebound off shows off the Marble) or **Tiddlywink** (simplest to build).
3. Do air abilities refresh on *any* perfect rebound? (Currently yes, which rewards the core skill everywhere.)
4. On the finale board, is direct select (D-pad + bumpers) comfortable mid-jump, or is a radial wheel better?

## Moveset
5. Is the Marble a hold (RT held = marble) or a toggle? Hold is more expressive; toggle is easier on the hands for long rolls.
6. Should there be any move that's always available for recovery (e.g. a tiny air-dash), or is the base set pure?

## Structure
7. Should the web itself be generated per seed (different piece order/combos) or always be the same ring?
8. Does an assist mode exist (slower game speed, wider perfect window)? It doesn't change the generator, only `physics.json` multipliers, but the playtester would need an assist profile.
9. What does clearing a board unlock besides its promotion: cosmetics, pinboard shortcuts, a time trial?
10. Is the designer ever seen or heard (hands, voice, notes pinned to boards), or always absent?

## Generator & playtester
11. Levels: built from **procedural primitive shapes** (card, wooden blocks, rulers: simple shapes that suit the workshop setting) or **modular art kits**? Recommended: primitives first, kits later per biome.
12. When the playtester can't make a valid board for a seed after all retries, fall back to a new sub-seed silently, or flag it for review?
13. Do shortcut routes the playtester finds get shown to players, or stay hidden for speedrunners to discover?
