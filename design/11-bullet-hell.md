# 11 — Bullet Hell Moments

Short, intense stretches where the board fills with bullets and the **King's Step is the answer**. The blink gives brief invulnerability, so instead of dodging around bullets you **blink through** them. This is a skill-check for the King's timing, the opposite rhythm to the Marble's flowing bounce.

## Rook turrets (the emitters)
Castle-tower pieces that fire patterns of glowing red marbles. In the story, the designer is play-testing a "siege" variant of chess.

| Pattern | What it does | How you beat it |
|---|---|---|
| **Wall** | A full grid of bullets (too tall to jump, too wide to dodge) marching down a corridor | Blink **through** each wall just before it reaches you. Ground blinks recharge in 0.3 s, so walls come in a rhythm you can learn |
| **Spiral** | Rotating arms of bullets from a central turret | Slip between the arms; blink across an arm when it would trap you |
| *Fan* (planned) | A spread of bullets with gaps | Read the gaps; blink when the gap is too small |
| *Crossfire* (planned) | Two turrets firing across each other's lines | A lattice with moving holes: blink into the holes |
| *Checkerboard* (planned) | Bullets falling on alternating squares on a beat | Blink diagonally to the safe colour (a Bishop combo later) |

## Rules (for the generator and playtester)
1. **Deterministic.** Turrets run on the fixed 120 Hz tick: fixed period, phase and speed, no aiming at the player, no randomness. Every attempt plays out identically, and the playtester can solve it.
2. **Resets on death.** Turrets restart their clock and clear their bullets when you die, so the first wall always arrives at the same moment.
3. **Telegraphed.** Bullets are big, bright and slow (5–6 m/s). Each wall is visible for well over the skilled reaction time before it arrives.
4. **"Can't move into check" applies to bullets.** A blink that would land on a bullet is refused, so the safe play is to blink when the wall is right in front of you, not inside it.
5. **Never unbeatable on rhythm.** The time between walls reaching you must exceed the blink cooldown (0.3 s on the ground) by at least the tier's timing window. The playtester measures this.
6. **Safe start.** Bullets never reach a section's start pad (rule 6 of the playtester: safe respawn).
7. **Short.** A bullet-hell stretch lasts 10–20 s; then the board goes back to platforming.
8. **Patterns never touch.** Two turrets' bullet areas stay at least 2 m apart (`data/rules/design.json`, `bullets.min_pattern_gap`), so one threat is read at a time.
9. **Density cap.** At most ~400 live bullets per section, for performance on Steam Deck-class hardware later.

## How it's built
`scripts/world/bullet_emitter.gd`: bullets are positions on a fixed tick, drawn with one MultiMesh and hit-tested against the player's body shape directly. They are not physics bodies, so they are cheap and exact. The King's blink asks every emitter whether its landing spot is clear.

## In TL-00 Move Lab
- **Section 10, Bullet Hell**: a corridor of bullet walls (blink through about four of them), then a spinning turret's platform before the finish flag.
- **Practice arena**: a wall-turret lane and a spinning turret, to practise without dying back to a section start.


## Readability changes (2026-11-23)
Blinking through bullets was too hard to judge, so:
- Bullets **flash white** when they're within 2.8 m and heading toward you. That's the "blink now" cue.
- If a blink would land inside the wall, it **carries you through** to the first clear spot, up to 2 m further.
- Invulnerability after a blink is now 0.25 s, so the wall passing behind you can't clip you.
- Walls are slower and further apart: section 10 is 4.5 m/s every 1.6 s; the arena lane is 4 m/s every 1.8 s.
