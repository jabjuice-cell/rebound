# Character movesets

Updated 6 December 2026. Movesets and shared controls only; levels remain unchanged. Tuning lives in `data/rules/physics.json`.

## Shared controls

LB cycles backward and RB cycles forward through Knit, Yeo-Yo and Taw, wrapping at each end. One press changes once; holding does not repeat. Both pressed together cancel. These bumpers no longer toggle rolling or open the tool wheel; Tab and R retain those keyboard shortcuts. Switching safely cancels the active traversal or charge.

B / Q blinks with every character in either form. It cancels charge, yarn traversal, hooks and hover cleanly. A jump pressed during blink is buffered. Character switch and respawn reset traversal and slow motion. Combo beats have brief hit-stop; double jumps do not.

## Knit: ground yarn and Needlecast

Ground RT / Shift turns Knit into his original curled yarn-ball model. The ball now travels with the smaller needle as the movement stick / WASD steers horizontally at 5 m/s with 1.8 rad/s turning. It rotates and shrinks to show the remaining 28 m yarn budget. Its visual radius follows the shrinking size so the bottom remains on the supporting floor. The needle is 65% of its earlier size. Release to ravel where the bear fits; exhaustion or an unsafe exit returns to the source. Ground-steered needles cannot attach.

Fresh airborne RT enters **Needlecast**, a full-direction slow-motion spear aim. Right stick / arrows chooses heading and elevation; the bear pitches and banks in real time. Release RT throws, while Knit stays a bear until a valid soft-material hit. A never throws it.

Needlecast has a strict 12 m total flight-arc budget, including diving casts. The aim preview ends at that range. A refused hit, miss or exhausted cast returns to the release position. Cork, felt, paper, fabric, foam and card accept the needle. Glass, metal and wood refuse it.

After attachment, Knit curls into a grounded yarn ball and unwinds. Yarn progressively traces the needle's recorded ballistic arc at 18 m/s, while the ball spins and shrinks. Knit reforms at the safe attachment endpoint only after the yarn reaches it. Arrival has a short ravel, ring, burst and chime. The actor does not follow a straight line through the level during the trace.

## Yeo-Yo: roll, pendulum, reel and hover

- **Ground RT / Shift:** hold for a slow, rocking roll; release to uncurl. Rolling matches Button: 7 m/s speed, 14.4 m/s² acceleration, 11.2 rad/s turning and a speed-sensitive 9 Hz wobble. Tab remains an optional keyboard toggle.
- **Fresh airborne RT:** throw the cord at an unobstructed hook, hold to swing, release to fling. A ground roll held through a jump remains a roll until RT is released and pressed again.
- **After a fling, press RT again:** one reel tug toward the previous hook. This pulls along the actual cord direction, helping gain height when the hook is above and redirecting momentum toward it. It requires the hook to remain within 18 m and unobstructed. Holding cannot repeat the impulse. Y has no moveset action.
- **Held A / Space while descending:** lay the discs flat on their side and spin at 100 rad/s. Falling acceleration is reduced to 75%, with a 10 m/s downward cap. Horizontal momentum remains. Release A to resume ordinary falling. A press retains jump/double-jump priority; hover adds no lift.

Swing simulation uses gravity, a maximum-length rope, three small integration steps and radial tension correction. Movement pumps only tangentially at 5 m/s²; light damping removes energy. Rope can go slack. Releasing preserves the exact swing velocity: no multiplier, upward kick or minimum launch height. A post-fling reel adds one 7 m/s impulse toward the hook. Existing overhead pins still work as hooks.

## Taw: ground and air charge

Taw always remains a marble. Hold RT / Shift on the ground to charge in place; release to launch. A cancels a ground charge and performs a normal jump rather than launching a shot. Holding RT through that jump does not automatically start air aim; release and freshly press RT in the air.

Fresh airborne RT after a jump charges in 8% time. The whole marble stretches into a thin directional oblong and slowly falls. Movement chooses heading and right-stick vertical / arrows elevation. Release RT launches; A never fires. B blinks and never charges. Ground charge uses the existing 18–32 m/s power range and 0.6 s charge time; air uses 22–38 m/s and 0.5 real seconds.

Launch direction is committed. Rebounds dissipate energy: 0.50 normal restitution, 0.72 for perfect timing and 0.94 tangential retention. No automatic upward kick, minimum wall speed or perfect speed boost. Authored jelly remains an explicit bounce surface. Timed post-launch landing A retains its combo, circular ground flash and charge refill. Taw smashes glass.

## Verification and levels

`tests/character_movesets_test.tscn` uses isolated fixtures to check grounded yarn movement/shrink/rollback, smaller needle, finite diving arc, recorded trajectory tracing and safe endpoint ravel, RT hook/reel, passive pendulum energy and release momentum, Button-like rolling and flat hover, ground/air charge, glass and dissipative rebounds, jump buffering and universal blink. Camera checks use `tests/knit_camera_test.tscn`.

All 157 existing level/world/data files remain unchanged. Controller feel still needs hands-on playtesting. Godot may report resource cleanup warnings after test completion.

## Latest feel revision

This revision supersedes the earlier Needlecast attachment/trace and RT-reel descriptions above. Knit now shrinks while travelling in a Superman pose during the airborne cast, with an 8 m arc cap and a 35%-scale needle. A soft hit starts a half-second recreation at the endpoint. Ground traversal displays shrinking Knit moving with the needle instead of a following yarn-ball proxy. The recreation yarn ball shares the needle's height rather than being projected onto the floor.

Yeo-Yo remains hooked when RT is released. A fresh press casts to another visible hook, preserving momentum while the cord travels; the previous hook is excluded. Tangential pumping supports left/right movement. The cord has a thicker tube and a metal attachment hoop. Hover reduces gravity to 22% and caps downward speed at 3 m/s; the spinning wheel lies flat while body, face and boots remain upright. Four hooks were added to Move Lab at 12 m forward intervals with lateral offsets. Other levels were not retuned.

Taw ground-charge heading turns at at most 1.5 radians per second. Air aiming retains its prior control.

`tests/latest_traversal_test.tscn` passes eight targeted checks for this revised flow. Older moveset assertions about stationary Knit, post-attachment tracing, RT release-fling and RT reel describe superseded behavior and are not acceptance checks for this revision. Visual/controller feel still needs hands-on review.

## Reticle and pose correction

Needlecast flight uses the original curled yarn-ball model, spinning and shrinking at the needle's height. The Superman flight pose is removed. Right stick orbits the aiming camera and its centre reticle; the cast uses that reticle's world ray, with ballistic elevation compensation, rather than a separately steered heading or ground marker. The half-second endpoint recreation remains.

Yeo-Yo pitches horizontally during hover and spins the wheel about its native horizontal X axle, without the prior 90-degree sideways wheel transform that made it spin flat around a vertical axis. Limbs retain their upright basis and the face stays directed forward. The focused latest traversal test covers yarn-ball visibility/shrink/height, reticle trajectory and horizontal hover axle orientation, in addition to hook transfers and charge steering.

## Current hover-axis and attachment correction

The hover discs now lie flat: the body uses a 90-degree Z rotation, with wheel spin applied separately around the yo-yo's native X axle. This keeps the axle through both disc centres fixed while the rim rotates, rather than mixing Euler rotations. The limbs retain an upright orientation. This supersedes the prior horizontal-axle description.

During airborne aim the entire small needle is displayed in front of the aiming camera, below/right of the reticle, and points toward its world target. Needlecast temporarily accepts all physical surface materials, including glass, metal and wood; airborne activation, range and safe recreation checks still apply.

## Current stationary ground yarn and readable expression

Ground RT shows the original wound yarn-ball model at 135% scale, stationary at the source. Its visual pivot is corrected by -0.25 m so it stays grounded as it spins and shrinks. Only the needle travels. This supersedes the moving/shrinking-bear ground pose. Airborne Needlecast is unchanged.

Knit now has a thicker, raised, downturned stitched mouth with a central nose seam, giving a traditional sad teddy expression. Yeo-Yo's eyes, eyebrows and mouth share a separate expression root: the shell retains its 100 rad/s hover spin while the face gently sways within 0.18 radians at a much slower 0.8 rad/s phase, remaining readable and forward-facing.

## Leading needle and continuous expression turn

The downturned mouth now uses the exact same black material as the nose. During airborne aim the actual needle tip lies on the reticle ray, with its eye connected to yarn and the ball behind and to the side so it cannot hide the needle. Release starts the flight from that tip. Flight yarn also terminates at the needle eye rather than at the tip/centre. Yeo-Yo's entire expression now rotates continuously at 0.8 rad/s; the previous bounded sway is removed, while the shell still spins much faster.

## Fast yarn reconstruction

A successful airborne Needlecast now reconstructs Knit in 0.20 seconds rather than a half-second whole-model scale-up. Loose yarn helices wind into the feet, torso, arms, head and ears; a stitch-edged reveal replaces those coils with the full-size knitted surfaces. The idle pose is held during reconstruction and ordinary materials and animation are restored afterward. Ground ravel timing is unchanged. Interruption, respawn and character changes also restore temporary materials and hide the reconstruction strands. Four intermediate rendered frames and the latest traversal regression cover the reveal and cleanup.

## Readable hover and assisted swing revision

Hover now has asymmetric cream/teal spokes and short rim streaks. Shell speed is 36 rad/s (fast but visually trackable); the complete expression rotates at 8 rad/s, ten times its previous rate. The flat-disc/native-axle orientation remains unchanged.

A pressed while hooked releases immediately and jumps upward with at least 11 m/s vertical velocity, retaining horizontal momentum and adding 2 m/s to an already rising release. The press is consumed so it cannot also trigger a double jump. Arms and legs are hidden while hooked or casting between hooks. Steering pumps tangentially at 12 m/s², damping is reduced to 0.04 and speed is capped at 26 m/s. An assisted catch redirects existing momentum tangentially into the new rope arc without adding speed. RT transfers and A swing-jumps can be chained.

## Needlecast lens and hover-drop polish

The ballistic preview is no longer drawn as a yarn strand, so visible yarn ends at the needle eye while aiming. Knit runs with both mitts tucked behind his torso and a tiny running bob. Needlecast applies a cool, contrasty vignette and subtle peripheral colour separation, easing in and out using real-time camera updates. Air aim retains 8% time; ground yarn now uses lighter 65% time, restoring normal speed on exit, interruption or switch.

Yeo-Yo retains the horizontal hover pose after A is released, while ordinary gravity resumes and the spin slows to 45% of hover speed. The pose resets on landing or hooking. A fresh ground RT press hooks when a valid hook is available; otherwise it starts the existing ground roll. On a low/grounded catch, a collision-checked 0.8 m lift clears the floor before rope length is measured. Camera orbit remains player-controlled.

## Constant-rate ground yarn and cross-character combos

Ground Needlecast now uses a fixed 12 m/s while the forward axis exceeds its deadzone. No forward input means no travel, including while steering sideways. Ground bullet time is deeper at 35%; effective real travel is 4.2 m/s, faster than the prior 3.25 m/s. Airborne LB/RB switches preserve the current combo count and momentum. Switching to Taw in the air enables a fresh RT charge if a charge remains; switching never replenishes spent charges.

The new board 3, **Trio Relay**, is available through F2 and `-- --board 3`. Its four checkpoint phrases combine yarn passage, hook transfers, swing-jump to Taw, glass smash, bounded Needlecast and a final hook/dash/landing chain. Route and validation details: `design/boards/03-trio-relay.md`.

## Yeo-Yo bash and gentler Taw steering

Taw's rolling acceleration is now 13.5 m/s² (0.75 base multiplier), turning 5.6 rad/s (0.8 multiplier), and ground-charge aim 1.1 rad/s. Felt resistance is capped below his drive acceleration so he can still get moving.

Yeo-Yo's X / E attack is a committed short forward lunge: 12 m/s with 3.5 m/s initial lift and 26 m/s² gravity, active for 0.28 s with a 0.6 s cooldown. It releases hooks and cancels hover, curls into a compact spinning form and hits once per target. A target exposes `take_bash(impulse: Vector3, damage: int)`; it receives one damage and directional knockback. Impact causes a small recoil and brief hit-stop. Walls stop the lunge and block attacks through them. Landing or hooking restores the once-per-airtime attack; holding X does not repeat it. Character switching, blink and respawn clear the attack.

A reusable three-hit practice opponent is beside Trio Relay's start, labelled BASH PRACTICE. It reacts to hits, falls over when defeated and resets on retry. `tests/yoyo_bash_test.tscn` checks the arc, cooldown, real target hit, wall occlusion, reset, and Taw steering/acceleration/felt movement.

## Tethered X attack correction

Yeo-Yo's bash now stays attached to a visible cord. From free movement its anchor is the launch point; when already hooked it retains the existing hook. X sends the body outward in the short arc, hits once and retracts along the same cord at 14 m/s. Reaching 3.2 m, a hit, a wall or the outbound timeout starts the return. The free-hop impact recoil is removed. A completed return restores the pre-attack movement, form and hooked swing; cooldown starts on completion. Walls also block the return, rather than teleporting the actor through geometry. Damage is applied on the outbound strike only.

## Faster, longer tether strike and rolling return

The X attack now throws forward at 18 m/s instead of 12, with 4.2 m maximum reach instead of 3.2. It still makes the short outbound arc and retains the cord. Return speed is 16 m/s. Ground-started returns settle onto the supporting floor and travel straight back in X/Z, with reverse wheel rotation and a fixed facing rather than turning around or wobbling. Airborne and hook-started attacks retain a straight three-dimensional return to their source and resume their prior momentum. The expanded bash test covers reach, speed, straight return, backward rotation, tether, hits, walls and hook preservation.
