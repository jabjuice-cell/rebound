# 07 — Automated Playtester (the Test Pawn)

The playtester is a bot that knows every move and every piece. It plays every generated level before a human does. It has three jobs:
1. **Fair**: prove a skilled human can beat it, with no blind jumps, no luck and no softlocks.
2. **Tricky**: prove it is as tight as its tier allows, and that it really needs its pieces.
3. **Tune**: adjust beat parameters until both are true, instead of the generator guessing.

In the game's story it is the designer's **Test Pawn**. Its solution is the ghost you can watch after 20 deaths in a section, and its best time is the one you race.

## Golden rule: same code, no copies
The bot drives **the real player controller**, not a model of it. It cannot drift out of sync with the game.
- The controller reads input from an `InputSource` (human gamepad, or bot input file), one `InputFrame` per physics tick.
- Physics runs at a fixed 120 Hz with no frame-time dependence and no randomness, so the same inputs always give the same result.
- The Pawn and the Marble use **custom kinematic movement** (CharacterBody3D plus our own maths), not RigidBody, for determinism and so the simulation can run many times faster than real time.
- Headless Godot runs simulations with no rendering, and several processes run in parallel.

## How it plays: macro-action search
Raw frame-by-frame input is too big to search, so the bot plans in **macro actions**, each expanding into input frames:

| Macro | Parameters |
|---|---|
| `run_to` | target point, speed |
| `jump` | takeoff frame, hold time, stick direction |
| `curl` / `pop` | frame |
| `charge_launch` | charge time, direction |
| `prime` | offset from predicted contact (frames) |
| `air_charge` | start frame, hold time, aim direction |
| `slam` | frame |
| `ability` | piece, frame, direction |
| `swap` | to piece, frame |
| `wait` | frames (for moving platforms and turn timings) |

**Search** is a beam search over states `(surface, position, velocity, piece, charges, time)`:
1. **Analytic prune**: use the reach envelopes (`physics.json` + `pieces.json`) to list which surfaces could plausibly be reached next. This is fast and cuts the search to a few candidates.
2. **Simulated rollout**: try macro sequences toward each candidate in the real controller and keep the ones that land.
3. **Heuristic**: progress along the golden line, minus time.

The result is a **solution**: an exact input file that beats the section. It doubles as the ghost replay.

## Measuring "fair": execution windows and skill profiles
For each critical input in the solution, the bot perturbs it (timing ± frames, stick angle ± degrees, takeoff position ± cm) and finds the **execution window**: how much error still succeeds. Then it replays the whole section with **human-like noise**:

| Profile | Reaction time | Timing noise (σ) | Stick noise (σ) | Perfect rebound rate |
|---|---|---|---|---|
| Novice | 350 ms | 45 ms | 8° | 30 % |
| Skilled | 250 ms | 25 ms | 4° | 65 % |
| Expert | 200 ms | 15 ms | 2° | 85 % |

100 Monte-Carlo runs per profile give a **success rate** per beat and per section, plus a **death heatmap**.

## Fairness rules (hard rejects)
A level fails if any of these is broken:
1. **Window floor**: every critical input has a window of at least the tier minimum (table below).
2. **Expert can do it**: expert success is at least the tier minimum on every beat.
3. **Telegraphed**: the cue for every required input (landing, hazard, moving part, flip state) is on screen at least one *skilled* reaction time (250 ms) before the input is needed. No blind jumps, no surprise hazards.
4. **No luck**: nothing random affects the route. Moving parts and turn timings are periodic and start in the same state on every attempt.
5. **No softlocks**: the bot explores off-route. If it finds a place where you're alive but can neither progress nor die, the level gets a kill volume or an exit there.
6. **Safe respawn**: nothing can hit you within 1.5 s of standing still on the section start pad.
7. **Pieces are required**: ablation test. With the board's new piece removed, the end must be unreachable. Combo boards are checked twice, once with each piece removed.

## Trickiness rules (targets)
These push the level to be hard, never unfair:
- **Window ceiling**: if a beat's window is wider than the tier maximum, tighten it (smaller landing, wider gap, faster mover).
- **Smooth curve**: no beat's skilled success rate may be below half that of its neighbours (no difficulty spikes), except in the finale section.
- **The obvious route lies**: in at least one beat per section, the bot's greedy first try (straight line, no tech) must fail while the planned route succeeds. This creates "aha" moments, as long as rule 3 (telegraphed) still holds.
- **Decision density**: 1.5–4 meaningful inputs per second in tension beats, below 1.5 in release beats.
- **Combo boards**: at least 2 beats per section must be impossible without a mid-air swap.

| Tier | Min window | Max window | Expert beat success (min) | Skilled section success (target) |
|---|---|---|---|---|
| 1 | 10 frames (83 ms @120 Hz) | 24 frames | 95 % | 40–70 % |
| 2 | 8 frames | 20 frames | 92 % | 25–50 % |
| 3 | 7 frames | 16 frames | 90 % | 15–35 % |
| 4 | 6 frames | 13 frames | 87 % | 8–20 % |
| 5 | 5 frames | 10 frames | 85 % | 3–12 % |

"Skilled section success" is per *attempt*. With instant warp, 10 % per attempt means about 10 tries on average, which is precision-hard but fine because each try takes seconds.

## The tuning loop (generator ↔ playtester)
```
for each section:
  generator proposes beats (with parameters)
  repeat (max 12):
    playtester solves → measures windows + success rates
    if impossible or below floor  → loosen the worst beat's parameter
    if above ceiling              → tighten the loosest beat's parameter
    (binary search on one parameter per beat: gap, landing size, mover speed, timing offset)
  if still failing → regenerate the section from a new sub-seed
```
The generator no longer *guesses* difficulty: every beat ends up exactly as tight as its tier allows, measured by the bot.

## Sequence breaks and shortcuts
The bot also searches **without** the golden line, looking for routes that skip beats:
- If a skip still uses the board's pieces in a clever way, it is kept and **labelled as a shortcut** (a speedrun route, shown on the pinboard once found).
- If a skip avoids the board's new piece, geometry is added to block it, or the section is regenerated.

## Secrets
Each Token gets its own solve at **tier + 1**. The bot also checks that it can get from the Token back to the main route (unless the secret is flagged one-way), and that the secret's tell is visible from the golden line.

## Outputs
Each validated level produces `output/playtest/<seed>/<node>.json`, containing:
- per-beat windows, success rates by profile, and a difficulty score
- the death heatmap, the solution input file (the ghost) and the shortcut routes
- any rule flags

The **generator preview scene** overlays all of this: colour-coded beats, ghost playback, heatmap.

## Assist
Assist options only widen windows, so levels fair at default stay beatable. One extra smoke-test run with every assist maxed (`assist_max` profile) checks for softlocks that extra help could create.

## Calibration and regression
- **Human data**: playtests record inputs and deaths. Profile noise values are fitted so the bot's predicted death rates match real players. Better data means better fairness.
- **Regression**: whenever `physics.json` or `pieces.json` changes, re-run TL-01 and a fixed bank of seeds and diff the reports. A tuning change that makes 30 % of levels unbeatable gets caught before it ships.

## Performance budget
- Target: **under 3 s of CPU per section** for solve + Monte Carlo, run in parallel headless processes.
- Boards are generated and tested when they **unlock** on the pinboard (in the background) and cached by seed, so players never wait.
- If GDScript is too slow for the search, move the planner (not the controller) to a GDExtension later.

## Code layout
```
scripts/player/input_source.gd     # human / bot input, one InputFrame per tick
scripts/playtester/
  sim_runner.gd       # headless deterministic simulation of a section
  macro_actions.gd    # macro → InputFrames
  planner.gd          # beam search
  window_probe.gd     # execution-window measurement
  skill_profile.gd    # noise models (data/rules/playtester.json)
  fairness.gd         # hard rules
  tuner.gd            # tuning loop with the generator
  report.gd           # JSON report + ghost file
tools/playtest.gd     # CLI: godot --headless --script tools/playtest.gd -- --seed 123 --node n_domino
```
