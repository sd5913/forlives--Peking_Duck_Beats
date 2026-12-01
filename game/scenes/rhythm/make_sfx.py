"""Quiet original feedback tones; no borrowed sound samples."""
from pathlib import Path
import math
import struct
import wave
root=Path(__file__).resolve().parents[2]/'assets/rhythm'
root.mkdir(parents=True, exist_ok=True)
sr=44100
for name,duration,tones in [
    ('success',.23,[(0,1046.5,.48),(.055,1568,.25)]),
    ('roll',.38,[(0,659.25,.32),(.055,830.61,.30),(.11,987.77,.28)]),
    ('error',.15,[(0,196,.30),(.025,146.83,.15)]),
]:
    values=[]
    for i in range(round(duration*sr)):
        t=i/sr
        v=0.0
        for start,freq,gain in tones:
            if t>=start:
                u=t-start
                v+=math.sin(2*math.pi*freq*u)*gain*min(1,u/.004)*math.exp(-u*25)
        v*=min(1,(duration-t)/.025)
        values.append(v)
    with wave.open(str(root/(name+'.wav')),'wb') as out:
        out.setparams((1,2,sr,0,'NONE','not compressed'))
        out.writeframes(b''.join(struct.pack('<h',round(v*32767)) for v in values))
