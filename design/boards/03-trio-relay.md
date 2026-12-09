# Trio Relay: character combo test

Open F2 > **Trio Relay - character combo test**, or launch with `-- --board 3`.

The course tests momentum carried across LB/RB character changes, with no consumable items. Gold landmarks belong to Knit, pink hooks to Yeo-Yo, blue glass runs to Taw. Four grounded checkpoints give short retries and restore the phrase's starting character. The right stick always owns the camera.

1. Knit ground yarn: hold RT, hold forward through a 0.5 m opening, stop by releasing forward and release RT at a safe exit. Constant needle speed is 12 m/s of simulation, with 35% time: 4.2 m/s real travel versus the previous 3.25 m/s. Stick intensity does not change speed; sideways input alone cannot advance.
2. Knit > Yeo-Yo > Taw: switch to Yeo-Yo, catch the first hook and transfer to the second. A swing-jumps; switch to Taw while airborne, freshly press RT, then aim/release through glass onto the catch pad. Air switching now preserves the chain and momentum and lets Taw enter air charge; it does not refill spent charges.
3. Taw > Knit: switch to Knit and use the bounded 8 m airborne Needlecast to the gold wall, reconstruct, then walk around its right edge onto the checkpoint shelf.
4. Full phrase: use the staggered hook pair, A swing-jump, switch to Taw, air charge through the second glass gate and time the landing rebound into the finish.

Geometry: ground corridor y=2, first hook pair (-2,10,-18)/(3,11,-28), first glass/catch deck y=3.5, Needlecast receiver wall at z=-49.5, final hook pair (-2,11,-61)/(4,12,-73), finish deck y=3. Hook transfers are below 18 m; the receiver face is about 6.3 m from the launch edge, inside Knit's 8 m arc budget. Checkpoint triggers bank only after standing on their actual pad.

`tests/trio_relay_test.tscn` checks level registration and construction, actual yarn passage through the aperture, constant speed/stop behavior, airborne role switching and immediate Taw charge, checkpoint respawns, hook ranges and finish retry. The existing focused traversal and camera regressions are also run. These checks do not establish a complete human-paced route clear; this is a playtest course for tuning difficulty and feel.
