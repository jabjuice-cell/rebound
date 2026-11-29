"""Synthesises audio/sfx/snip.wav: one scissors snip (blades slide, close with a click and a metallic ring).
Run: python art/audio/gen_snip.py  (from the repo root; needs numpy)."""
import numpy as np, wave

SR = 44100
rng = np.random.default_rng(7)


def bandpass(x, lo, hi):
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    f[(fr < lo) | (fr > hi)] = 0
    return np.fft.irfft(f, len(x))


n = int(SR * 0.22)
t = np.arange(n) / SR
out = np.zeros(n)
close = int(SR * 0.045)  # blades meet here
# blades sliding: hissy noise that swells up to the close
slide = bandpass(rng.standard_normal(n), 2500, 9000)
env = np.clip(t / 0.045, 0, 1) ** 2 * (t < 0.045)
out += slide * env * 0.25
# the close: a sharp click
tc = t - t[close]
click = bandpass(rng.standard_normal(n), 1500, 12000) * np.exp(-np.clip(tc, 0, None) / 0.004) * (tc >= 0)
out += click * 1.0
# shhk: bright noise with a quick decay
shk = bandpass(rng.standard_normal(n), 3000, 10000) * np.exp(-np.clip(tc, 0, None) / 0.03) * (tc >= 0)
out += shk * 0.45
# metallic ring of the blades
for fq, a, d in [(3150, 0.18, 0.07), (4720, 0.12, 0.05), (6890, 0.08, 0.04), (9400, 0.05, 0.03)]:
    out += a * np.sin(2 * np.pi * fq * tc) * np.exp(-np.clip(tc, 0, None) / d) * (tc >= 0)
# a small body thunk
out += 0.25 * np.sin(2 * np.pi * 210 * tc) * np.exp(-np.clip(tc, 0, None) / 0.015) * (tc >= 0)
out /= np.max(np.abs(out)) * 1.1
pcm = (out * 32767).astype(np.int16)
with wave.open("audio/sfx/snip.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(pcm.tobytes())
print("wrote audio/sfx/snip.wav", n, "samples")
