# Marble rolling textures

Original procedural sound effects created for Rebound, not sampled from recordings or third-party libraries. Rebuild with `python tools/audio/make_marble_rolling.py` (NumPy required).

The three files are seamless four-second mono 22050 Hz / 16-bit loops. Seeded filtered noise and periodic contact modulation produce a wooden rumble, drier tape rubbing and soft felt roll. Runtime floor contact crossfades the loops; tangential speed changes pitch and level. Positional attenuation lets nearby rivals be heard. Airborne/stationary marbles fade out; reset stops every loop.

Mixing controls live in `data/rules/kart.json`. `--autotest-level 60 --sound-finish-check` checks real bodies and playback state. Run with a rendered window and add `--record-rolling` to record the actual mixer into ignored `output/kart/rolling-*.wav` and check nonzero output, speed-dependent energy and airborne silence.
