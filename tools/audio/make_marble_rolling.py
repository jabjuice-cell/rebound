"""Rebuild seamless procedural marble-on-wood/tape/felt loops (original synthesis)."""
from pathlib import Path
import wave
import numpy as np
ROOT = Path(__file__).resolve().parents[2]
RATE, SECONDS = 22050, 4
for seed, kind in enumerate(('wood','tape','felt'), 147):
    n = RATE * SECONDS
    rng = np.random.default_rng(seed)
    frequencies = np.fft.rfftfreq(n, 1/RATE)
    spectrum = np.fft.rfft(rng.normal(size=n))
    low, high = {'wood':(55,1800),'tape':(120,2800),'felt':(35,420)}[kind]
    envelope = (frequencies/(frequencies+low))**2 / (1+(frequencies/high)**4)
    if kind == 'wood':
        envelope *= 0.6 + 1.2*np.exp(-((frequencies-180)/90)**2) + 0.5*np.exp(-((frequencies-480)/150)**2)
    sound = np.fft.irfft(spectrum*envelope,n)
    t = np.arange(n)/RATE
    # Periodic, softly uneven contact texture; no tonal motor note or seam click.
    modulation = 0.85+0.1*np.sin(2*np.pi*13*t)+0.05*np.sin(2*np.pi*4.25*t)
    sound *= modulation
    sound *= 0.58 / np.max(np.abs(sound))
    pcm = np.rint(sound*32767).astype('<i2')
    target = ROOT/'audio'/'sfx'/f'marble-roll-{kind}.wav'
    with wave.open(str(target),'wb') as wav:
        wav.setnchannels(1); wav.setsampwidth(2); wav.setframerate(RATE); wav.writeframes(pcm.tobytes())
    print(target.name, 'RMS', round(float(np.sqrt(np.mean(sound**2))),4))
