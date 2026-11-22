# Rebound (working title)

Precision-hard 3D platformer. Curl into a ball, charge, rebound off everything. Collect hats that each add one new way to move. Every level is generated from rules and proven beatable before you play it.

- Engine: Godot 4.7 (Forward+, Jolt)
- Start reading: [design/00-vision.md](design/00-vision.md)

```
design/      design docs (vision, moveset, hats, world web, generator, test level, open questions)
data/rules/  generator rules: physics, platforming, design, secrets, biomes/
data/hats/   hat definitions
data/web/    world web
data/levels/ hand-authored level specs (fixtures)
scenes/      player, levels, gym, ui
scripts/     player, hats, camera, generator, world
shaders/ art/ audio/ fonts/ addons/ tools/ tests/
```
