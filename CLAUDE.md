# Rebound — project notes

Precision-hard 3D platformer, Godot 4.7 (Forward+, Jolt, 120 Hz physics). PC + gamepad first.
Also follow `C:\GameDesign\CLAUDE.md` (engine source reference, git workflow).

## Where things are
- `design/` — design docs. Start at `design/00-vision.md`. Undecided items live in `design/open-questions.md`.
- `data/rules/physics.json` — **single source of truth** for movement numbers. The player controller AND the level generator both read it. Never hard-code a jump height or speed anywhere else.
- `data/rules/*.json` — generator rule families: platforming, design, secrets, biomes/.
- `data/hats/hats.json` — hat (transformation) definitions, including each hat's reach envelope for the generator.
- `data/web/web.json` — the world web (nodes, edges, which hats each node needs).
- `data/levels/` — hand-authored level specs written in the generator's beat vocabulary (test fixtures).
- `scripts/generator/` — level generator pipeline. `scripts/player/`, `scripts/hats/`, `scripts/camera/` — gameplay.

## Rules of thumb
- Every generated level must pass the validator (reachability with the declared verbs) before it is shown to a player.
- Generation is deterministic: `hash(world_seed, node_id, generator_version)`. Same inputs → same level.
- Surface language is global, not per-biome: a bounce surface / magnetic surface / hazard looks the same in every biome.
