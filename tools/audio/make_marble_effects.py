"""Original one-shot glass impact and jump-pulse synthesis. No rolling loop."""
from pathlib import Path
import wave
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
RATE=44100
rng=np.random.default_rng(802)
for kind, duration in [('impact',0.24),('jump-pulse',0.28)]:
    t=np.arange(round(RATE*duration))/RATE
    white=rng.normal(size=len(t))
    high=white-np.convolve(white,np.ones(15)/15,mode='same')
    if kind=='impact':
        # A dry, sharp contact snap followed by short inharmonic glass resonances.
        attack=(1-np.exp(-t/0.00015))
        sound=high*np.exp(-t/0.006)*0.65
        for freq, decay, weight in [(210,0.018,0.32),(650,0.013,0.2),(2320,0.026,0.16),(3770,0.018,0.12),(5910,0.011,0.07)]:
            sound+=weight*np.sin(2*np.pi*freq*t)*np.exp(-t/decay)
        sound*=attack
    else:
        # A compact airy pop, distinct from collision crack, with a light outward sweep.
        phase=2*np.pi*(520*t-360*t*t)
        sound=(np.sin(phase)*0.6+0.25*np.sin(phase*1.51))*np.exp(-t/0.045)
        sound+=high*0.3*np.exp(-t/0.018)
        sound*=(1-np.exp(-t/0.0008))
    sound*=np.minimum(1,(duration-t)/0.02)
    sound*=0.85/np.max(np.abs(sound))
    target=ROOT/'audio'/'sfx'/f'marble-{kind}.wav'
    with wave.open(str(target),'wb') as wav:
        wav.setnchannels(1);wav.setsampwidth(2);wav.setframerate(RATE)
        wav.writeframes(np.rint(sound*32767).astype('<i2').tobytes())
    print(target.name)
