# Marble race one-shot effects

Original procedural synthesis for Rebound. Rebuild with `python tools/audio/make_marble_effects.py` (NumPy required). Assets are mono 44100 Hz / 16-bit PCM; no third-party recordings.

- `marble-impact.wav`: dry transient crack plus short inharmonic glass resonances. Plays only on sufficiently strong side or marble contacts, with closing-speed-dependent gain and a short retrigger cooldown. Sliding is quiet.
- `marble-jump-pulse.wav`: short airy/glassy pop on an actual jump, matching the expanding near-marble repel ring.

The rejected rolling loop, its player and source assets have been removed. B/Q has no race action. Only impacts, real jumps and the finish chime sound; shared on-foot sound assets are unchanged.

`--autotest-level 60 --effects-check` verifies real contact, B removal and jump repel. Run in a rendered window with `--record-effects` for actual mixer captures in ignored `output/kart/`: silent movement, side crack and jump pulse. The mixer checks require silent movement and nonzero one-shot output.
