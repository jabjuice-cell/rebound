# Needle Rush

A new, standalone expert course for Knit. Five linked movement phrases over roughly 200 metres of open air. There are no scissors, tape, painting, crates, button platforms, consumables or pin-throwing tasks. Fixed floor and overhead pins are traversal anchors. The previous Sewing Box extension has been removed.

Start with **X / E on the opening menu**, **F2 > Needle Rush**, or `Godot --path . -- --board 2`.

## Movement design

| Phrase | Chain | Execution pressure |
|---|---|---|
| Cast On | Run/jump, double jump, directional hop, curl, air charge, brake | A 23 m gap from the ribbon lip to a 4.5 m catch; early jumps or a poor charge angle spend the height needed for the landing. |
| Rebound Relay | Curled drop, timed perfect, diagonal charge, timed perfect, pop/double jump, second charge | Two 3 m blue pads are the only contacts. Each perfect replenishes the next air charge. The second exit needs height as well as distance. |
| Flywheel | Floor orbit, tangent fling, jump, overhead catch, pendulum release, pop/double jump, short charge, brake | Release the orbit facing down the chasm. The overhead catch is within an 8 m reach; carrying speed gets you there before you fall below it. A short exit charge rewards restraint. |
| Wall Note | Jump, curl, charge right, wall perfect, pop, double jump, air hop, redirected air charge | The wall converts an eastward dash into an exit toward the high shelf ahead. Its perfect refreshes the next charge; a late double jump preserves more height. |
| Last Thread | Blink, jump, neutral stamp, curl dive, jelly rebound, pop, late double jump, hop, air charge | Break the glass with the stamp, then curl, aim down and release RT into the jelly. Spend that rebound's height on the long final flight. |

Teal pads absorb landings and bank checkpoints only once Knit actually lands. Blue pads and the coral wall require a timed tap; pink jelly supplies a reliable launch for the final long chain. Gold rings show intended flight lines and have no collision or movement assist. Launches now have player-selected heading and elevation. Air steering and braking are deliberately weak; the committed shot supplies the distance.

Checkpoints let the player practice each phrase, while the route connects for full runs. Airborne RT now charges automatically; releasing it launches a committed ball flight until the next impact. Ground RT remains curl/roll, and B remains ground charge / on-foot blink. There are no timed doors, moving platforms or setup puzzles. The HUD tracks time, deaths, current chain and best chain. X remains a pure swing input on this course: an early press does not enter item aiming, and tool selection/the tool wheel cannot interrupt movement.

## Controller transitions

Curl can cancel an airborne stamp into air charge; aim down and release RT to turn the glass break into a jelly rebound. A rising rebound is treated as airborne even when Godot still reports the previous floor contact; it preserves the perfect chain and permits a pop on the following beat. Other levels keep their normal craft controls.

The entire Knit model extends and points head-first along the chosen launch vector; the old small air-aim arrow is hidden. While charging, stick/WASD selects heading and right-stick vertical/Up-Down selects elevation up to 85 degrees. The camera retains the player's chosen yaw/pitch. Movement, checkpoints, respawn, tape heading and old camera zones never steer it. Position follows smoothly; manual horizontal orbit remains responsive while charging, and vertical look controls the launch angle until the charge ends. Wall clearance uses a sphere sweep with smooth extension.

## Verification

- `Godot --headless --path . -- --autotest-level 2`: continuous route through all five phrases. Ordinary InputFrames only; no transforms, velocities or resources are changed by the replay driver. Checkpoint positioning uses movement inputs. `--trace` logs the flight states; `--rush-stage N` isolates a phrase.
- `Godot --headless --path . tests/needle_rush_controls_test.tscn`: item-input suppression and earned-checkpoint retry behavior.
- `Godot --headless --path . tests/knit_camera_test.tscn`: player ownership, smoothing and wall clearance.
- `Godot --headless --path . -- --autotest`: existing Move Lab movement regression.

The 5 December 2026 replay with automatic RT charging completed all five phrases in 2,723 physics/input ticks with zero deaths and a best chain of 11. It used nine charges, four perfect contacts, two flings, six double jumps, three directional hops, four pops, one stamp and one blink. The driver only emits normal inputs, including charge-pitch stick input; it never changes physics values, player positions or velocity. All 15 continuous route checks passed. The final finish requires landing on its platform. Recorded inputs/positions: `output/needle-rush/replay--1.json`.

`tests/combo_feel_test.tscn` verifies grounded RT and B, airborne RT auto-charge, release-to-launch commitment, weak air steering/braking, 8% world time, real-time charging, full-body elevation aim, responsive camera controls, global freeze, buffered taps, the double-jump exception, held-wall perfects, menu pause ownership and cleanup. All 24 checks passed, alongside nine camera checks, five course controls/checkpoint checks and two Move Lab movement checks (55 total). Ten additional keyboard/gamepad debug-menu checks passed, including pause/resume and scene changes (65 checks overall).

Air charge slows the entire world to 8%; power fills in half a real second. Combo beats freeze gameplay for 25-75 real milliseconds; double jumps never request a freeze. Late-perfect windows cannot leak across form changes or new charges. Timed pauses preserve queued presses/releases and clear on respawn or scene exit.

Gameplay views and the angled full-body aim pose were inspected with the compatibility renderer. Human controller feel and human difficulty grading remain unverified. Some automated runs report existing Godot shutdown resource/instance warnings after their checks pass.
