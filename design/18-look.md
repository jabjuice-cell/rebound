# 18 - The look

Goal: a glossy, lit toy diorama. The route is loudest; the background is calm. All numbers: `data/rules/look.json` (per-biome overrides under `tints`, keyed by slug).

## Rules
- Lighting: warm sun at 45 degrees with soft (PCSS) shadows, cool sky ambient, AgX tonemap, gentle SSAO and glow, depth haze in the sky colour. Tilt-shift is off (`camera.tilt_shift`).
- Route pieces are bevelled boxes in one of five surfaces: felt, wood, paper, plastic, glass. Colour and meaning of jelly / felt / glass / hazard stay global.
- Ground is a soft low-contrast cloth, never noisy grass. Scenery is darker and less saturated than the route; fog does the rest.
- Camera sits closer (distance 6.0, FOV 56) so the character reads bigger.
- Balloons and hazard pins carry an outline; characters can later.

## LookKit (`scripts/world/look_kit.gd`)
- `apply_environment(parent, biome_slug="")` - environment + sun (called by `LevelBuilder.environment()`). After a level changes sky colours call `LookKit.sync_fog(node)` (BoardBase does it once, deferred).
- `rounded_box_mesh(size, radius=-1)` - cached bevelled visual mesh; collision stays the exact box.
- `material(kind, color)` - cached shared surface (`shaders/look_surface.gdshader`: world-space procedural noise, fresnel rim, per-kind roughness).
- `ground_material(color?)` - the cloth ground.
- `calm_background(node)` - darkens/desaturates StandardMaterial3D copies under `node` (use on scenery).
- `outline_material(color?, width?)` - inverted-hull; assign to a material's `next_pass`.

Not yet routed through LookKit: biome_scenery's own materials, ground and sky/ambient overrides (it overwrites ambient colour and sun energy after load).
