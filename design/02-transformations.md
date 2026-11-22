# 02 — Transformations (Hats)

## Rules for every hat
1. **One hat = one new verb.** If it needs two buttons to explain, it is two hats.
2. **It must change how you see a level**, not just make you faster. A good hat makes you look back at old nodes and spot new routes.
3. **It must combine with the Rebound Ball.** Every hat says what it does while curled.
4. **It must declare a reach envelope** (how much further/higher it lets you go) so the generator can build fair gaps for it. See `data/hats/hats.json`.
5. **It must have a surface or object** the generator can place to "ask" for it (a hat-specific surface, anchor or gate).
6. Hats have a **visible charge pip** on the hat itself. Air abilities refresh on touching ground *or* on any perfect rebound — this rewards the core skill in every node.

## Recommended first ring (6 hats)
Chosen for very different verbs (air control, burst, placement, weight, attachment, perception) and strong pair combos with their ring neighbours.

| # | Hat | Verb | On foot | In ball | Asks for it | Charges |
|---|---|---|---|---|---|---|
| 1 | **Propeller Beanie** | Hover | Hold X: hover/slow fall up to 1.2 s | Spin-glide: ball keeps horizontal speed, falls slowly | Long voids, updraft fans (rise while hovering) | Meter, refills on ground/perfect |
| 2 | **Firework Party Hat** | Burst | X + stick: 8-direction air dash, 5 m | Rocket the ball in stick direction mid-air — redirect a rebound | Dash-through rings, sharp corners in the air | 1 burst, refills on ground/perfect |
| 3 | **Bubble Bonnet** | Place | X: blow a bubble platform where you are (1 at a time, pops after 3 s or one use) | Bubble is **jelly** — always a perfect rebound | Tall gaps with nothing to land on, height walls | 1 bubble alive at a time |
| 4 | **Anvil Pot** | Weight | Toggle heavy: walk underwater, ignore wind/conveyors, press heavy switches | **Wrecking ball**: no rebound, but smashes cracked blocks and keeps momentum through them | Cracked blocks, wind tunnels, heavy plates, water | Toggle (no limit) |
| 5 | **Magnet Helm** | Attach | Walk on blue-steel surfaces (walls, ceilings) | Ball sticks to and rolls along magnetic rails, then flings off the end | Magnetic rails/plates, ceiling routes | Unlimited, but only on magnetic surfaces |
| 6 | **Lantern Cap** | Reveal | X: cone of light. **Phantom platforms** exist only inside the beam | Ball glows in a radius — phantom platforms appear as you approach at speed | Phantom routes, dark sections, *lots* of secrets | Unlimited, but beam drains while on (2 s) |

### Ring order and adjacent combos
The ring order is chosen so each neighbouring pair makes a great combo node:

```
           Propeller
        /             \
   Lantern            Firework
      |                   |
   Magnet              Bubble
        \             /
            Anvil
```

| Combo node | Hats | The new trick |
|---|---|---|
| **Jetstream** | Propeller + Firework | Dash then hover — long sweeping lines over open void |
| **Pop Rocket** | Firework + Bubble | Place a bubble mid-air, dash into it, perfect rebound for a huge launch |
| **Catapult** | Bubble + Anvil | Anvil slam onto a bubble = mega bounce; heavy bubbles sink through water |
| **Foundry** | Anvil + Magnet | Heavy on a magnet plate flips its polarity; smash through blocks along ceiling rails |
| **Ghost Rail** | Magnet + Lantern | Magnetic rails that only exist in your light |
| **Night Flight** | Lantern + Propeller | Slow hover while lighting the phantom path below you |

Opposite pairs (third ring, hardest): **Propeller + Anvil** (light/heavy toggling), **Firework + Magnet** (dash between magnet plates), **Bubble + Lantern** (bubbles that light up phantom routes).

## Bench — more hat ideas
Swap any of these into the ring, or keep them for a second ring / expansion.

| Hat | Verb | Ball interaction | Notes |
|---|---|---|---|
| **Frost Crown** | Freeze water/goo into platforms | Ball becomes an ice puck: zero friction, keeps speed | Great biome hook (glacier) |
| **Top Hat** | Throw hat, teleport to it | Throw while rebounding, warp mid-chain | Very strong; needs strict range |
| **Gecko Cap** | Wall cling + wall jump | Ball can stick to any wall for 0.5 s then launch | Overlaps with ball wall-rebound — maybe too similar |
| **Lasso Stetson** | Grapple + swing on hook posts | Swing the ball like a flail, release at the top | Classic, very satisfying |
| **Gravity Halo** | Flip gravity (on flip-pads or anywhere) | Rebounds off ceilings | Camera headache; fixed cam only |
| **Paper Crown** | Fold flat: slide through slits, ride updrafts | Ball becomes paper wheel: rolls on edge on thin rails | Lovely visual |
| **Balloon Hat** | Inflate: rise slowly, deflate = drop | Ball becomes a beach ball: bouncy, floaty | Overlaps with Propeller |
| **Drill Helmet** | Burrow into soft ground, pop out elsewhere | Ball drills through soft walls | Good for hidden-nook secrets |
| **Snorkel Mask** | Fast swim, water jets | Ball skims across water surface | Needs water biomes |
| **Mirror Visor** | Spawn a mirrored clone that copies your inputs | Clone rebounds too | Puzzle-leaning; maybe one late node |
| **Witch Hat** | Phase between world layer A/B | Swap layer mid-bounce | Strong combo hat |
| **Hourglass Hat** | Slow time in a bubble for 1 s | Slow-mo perfect rebounds | Risky: can trivialise precision |
| **Chef's Toque** | Throw sticky dough that becomes a ledge | Dough is felt (stops rebounds) | Placement like Bubble but opposite |

### Hat-stacking (the gimmick)
In combo nodes you **wear both hats stacked on your head** — slot 1 on X, slot 2 on B. The stack wobbles with squash & stretch. Lost Hats (cosmetic) sit on top of the stack. Third-ring nodes could stack three. *(Open question: stack vs. hat-swap pedestals — see `open-questions.md`.)*
