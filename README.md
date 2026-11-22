# Rebound (working title)

Precision-hard 3D platformer set on a game designer's workbench. You are a Pawn testing prototype board games: curl into a Marble, charge, rebound off everything, ride marble-run track, and get promoted into new pieces that each add a new way to move. Every board is generated from rules, then solved and tuned by an automated playtester before you play it.

- Engine: Godot 4.7 (Forward+, Jolt)
- Start reading: [design/00-vision.md](design/00-vision.md)

```
design/       design docs (vision, moveset, pieces, world web, generator, test level,
              setting, playtester, marble run, open questions)
data/rules/   physics, platforming, design, secrets, track pieces, playtester, biomes/
data/pieces/  piece definitions and swap rules
data/web/     world web (the pinboard)
data/levels/  hand-authored level specs (fixtures)
scenes/       player, levels, gym, ui
scripts/      player, pieces, camera, generator, playtester, world
shaders/ art/ audio/ fonts/ addons/ tools/ tests/
```
