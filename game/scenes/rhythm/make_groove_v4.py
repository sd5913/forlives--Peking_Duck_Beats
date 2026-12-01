"""Unchanged clear melody with a fuller supporting groove, 100 BPM."""
from pathlib import Path
import wave
import numpy as np

SR = 44100
BEAT = .6
DURATION = 42.0
rng = np.random.default_rng(5913)
mix = np.zeros((int(SR * DURATION), 2), dtype=np.float64)

def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)

def add(sound, when, gain=1, pan=0):
    begin = round(when * SR)
    if begin < 0 or begin >= len(mix):
        return
    n = min(len(sound), len(mix)-begin)
    angle = (pan+1)*np.pi/4
    mix[begin:begin+n, 0] += sound[:n]*gain*np.cos(angle)
    mix[begin:begin+n, 1] += sound[:n]*gain*np.sin(angle)

def instrument(note, duration, kind):
    t = np.arange(int(SR*duration))/SR
    f = hz(note)
    attack = np.minimum(1, t/.007)
    release = np.minimum(1, (duration-t)/.045)
    if kind == 'bass':
        return (np.sin(2*np.pi*f*t) + .24*np.sin(4*np.pi*f*t))*attack*release*np.exp(-t*4)
    if kind == 'chord':
        return (np.sin(2*np.pi*f*t)+.22*np.sin(2*np.pi*f*2*t)*np.exp(-t*10))*attack*release*np.exp(-t*5)
    if kind == 'pad':
        env=np.minimum(1,t/.16)*np.minimum(1,(duration-t)/.25)
        return (np.sin(2*np.pi*f*t)+.16*np.sin(2*np.pi*f*1.002*t))*env*.65
    # A warm mallet/plucked lead, with a soft transient and decaying harmonics.
    return (np.sin(2*np.pi*f*t)*np.exp(-t*2.8)+.20*np.sin(2*np.pi*f*2*t)*np.exp(-t*12)+.05*np.sin(2*np.pi*f*3*t)*np.exp(-t*20))*attack*release

def note(midi, when, duration, gain, kind='lead', pan=0, echo=False):
    sound = instrument(midi, duration, kind)
    add(sound, when, gain, pan)
    if echo:
        add(sound, when+BEAT*.75, gain*.16, -pan)
        add(sound, when+BEAT*1.5, gain*.06, pan)

def kick(when, gain=.7):
    t=np.arange(int(SR*.27))/SR
    phase=2*np.pi*(48*t+3.6*(1-np.exp(-t*38)))
    s=np.sin(phase)*np.exp(-t*18)
    s+=rng.uniform(-1,1,len(t))*.11*np.exp(-t*180)
    add(s,when,gain)

def clap(when, gain=.31):
    t=np.arange(int(SR*.18))/SR
    noise=rng.uniform(-1,1,len(t))
    noise=noise-np.roll(noise,1)*.7
    env=sum(np.exp(-np.maximum(0,t-d)*65)*(t>=d) for d in [0,.013,.026])
    add(noise*env,when,gain,-.1)
    add(np.sin(2*np.pi*185*t)*np.exp(-t*26),when,gain*.45)

def hat(when, gain=.075, opened=False, pan=.35):
    length=.16 if opened else .045
    t=np.arange(int(SR*length))/SR
    n=rng.uniform(-1,1,len(t))
    s=(n-np.roll(n,1))*.5*np.exp(-t*(24 if opened else 85))
    add(s,when,gain,pan)

def percussion(when, gain=.08, pan=-.5, high=False):
    # Quiet wood/conga-like support, below the lead's register.
    t=np.arange(int(SR*.12))/SR
    f=390 if high else 230
    sound=(np.sin(2*np.pi*f*t)+.3*np.sin(2*np.pi*f*1.48*t))*np.exp(-t*45)
    sound+=rng.uniform(-1,1,len(t))*.08*np.exp(-t*100)
    add(sound,when,gain,pan)

# Simple triads leave space for the melody. Align the tune to the chord bar.
chords=[[62,66,69],[59,62,66],[55,59,62],[57,61,64]]
basses=[38,35,31,33]
# One recurring four-bar theme. Longer notes and a rest at each phrase ending.
motifs=[
 [(0,74),(1,78),(2,81),(3,78)],
 [(0,78),(1,81),(2,83),(3,81)],
 [(0,83),(1,81),(2,79),(3,78)],
 [(0,76),(1,78),(2,76),(3,73)],
]

for bar in range(17):
    base=bar*4*BEAT
    chord=chords[bar%4]
    bass=basses[bar%4]
    intro=bar<2
    breakdown=bar==10
    ending=bar==16
    for beat in range(4):
        when=base+beat*BEAT
        if not breakdown or beat in [0,2]:
            kick(when,.59 if intro else .72)
        if beat in [1,3] and bar>0:
            clap(when,.20 if intro else .28)
        hat(when,.055)
        hat(when+.5*BEAT,.10,opened=(beat==3 and not intro),pan=.45)
        if bar>0 and not breakdown:
            note(bass,when,.24,.27,'bass')
            if not intro and beat in [0,2]:
                note(bass+12,when+.75*BEAT,.14,.10,'bass')
            if bar>=6 and beat==3:
                note(bass+7,when+.5*BEAT,.14,.08,'bass')
        if not intro and not breakdown:
            percussion(when+.75*BEAT,.055,-.55,high=beat%2==0)
            if bar>=6 and beat in [1,3]:
                hat(when+.75*BEAT,.032,pan=-.35)
    # Two quiet chord stabs per bar; the lead is the only melodic foreground.
    for off in ([0,2] if intro or breakdown else [.5,2.5]):
        for j,pitch in enumerate(chord):
            note(pitch,base+off*BEAT,.48,.045 if intro else .055,'chord',-.4+j*.4)
    if not intro:
        # Low, sustained stereo harmony fills the gaps without another tune.
        for j,pitch in enumerate(chord):
            note(pitch-12,base,2.28,.022 if breakdown else .029,'pad',-.65+j*.65)
    if bar>=6 and not breakdown and not ending:
        # Soft extra offbeat comping appears only after the theme is established.
        for j,pitch in enumerate(chord):
            note(pitch,base+3.5*BEAT,.20,.028,'chord',-.4+j*.4)
    if not intro:
        for off,pitch in motifs[bar%4]:
            if ending and off>2:
                continue
            note(pitch,base+off*BEAT,.43,.19 if not breakdown else .13,pan=0,echo=False)
    else:
        for off,pitch in [(0,chord[0]+12),(2,chord[1]+12)]:
            note(pitch,base+off*BEAT,.48,.10,pan=0,echo=False)
    if bar in [7,15]:
        for k in range(2):
            clap(base+(3.5+k*.25)*BEAT,.045+.015*k)
    if ending:
        for j,pitch in enumerate([62,66,69,74]):
            note(pitch,40.2+j*.015,1.5,.12,'chord',-.4+j*.26)

# Short stereo room tail and gentle saturation. Keep transients below full scale.
dry=mix.copy()
for seconds,gain in [(.047,.055),(.083,.025)]:
    delay=round(seconds*SR)
    mix[delay:] += dry[:-delay,::-1]*gain
mix=np.tanh(mix*1.15)
fade=np.minimum(1,np.arange(len(mix))/(SR*.025))
fade*=np.minimum(1,(len(mix)-np.arange(len(mix)))/(SR*.65))
mix*=fade[:,None]
mix*=.89/np.max(np.abs(mix))
out=Path(__file__).resolve().parents[2]/'assets/rhythm/beat_groove_v4.wav'
out.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(out),'wb') as f:
    f.setparams((2,2,SR,0,'NONE','not compressed'))
    f.writeframes((mix*32767).astype('<i2').tobytes())
assert np.isfinite(mix).all()
print(f'{out.name}: {DURATION}s, 100 BPM, stereo {SR}Hz; peak={np.max(np.abs(mix)):.3f}; RMS={np.sqrt(np.mean(mix**2)):.3f}')
