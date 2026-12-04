"""Original Halden room tones / mechanical Foley. No samples or dependencies
besides NumPy. Loops carry standard RIFF smpl forward loop points (inclusive).
Run from any folder with python tools/night_cast_audio.py.
"""
import struct
import wave
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets/night/audio"
SR = 32000
rng = np.random.default_rng(2214)


def times(seconds):
    return np.arange(round(seconds*SR), dtype=float)/SR


def sine(freq,t,phase=0):
    return np.sin(2*np.pi*freq*t+phase)


def noise(t,lo,hi):
    # Spectral synthesis yields periodic noise. No crossfade to silence at
    # loop ends, no repeated click. Filter skirts are smooth and phase-free.
    f=np.fft.rfftfreq(len(t),1/SR)
    window=(1-np.exp(-(f/lo)**4))*np.exp(-(f/hi)**4)
    spec=np.fft.rfft(rng.standard_normal(len(t))) * window
    raw=np.fft.irfft(spec,n=len(t))
    return raw/(np.std(raw)+1e-8)


def hit(t,start,attack,decay):
    x=np.maximum(t-start,0)
    return (1-np.exp(-x/attack))*np.exp(-x/decay)


def foley(name):
    t=times({"step":.31,"buzzer":.92,"recorder":.39}[name])
    if name=="step":
        # Rubber heel on damp lino, delayed sole compression and fabric scuff.
        a=hit(t,.009,.003,.042)*(.60*sine(91,t)+.45*noise(t,100,430))
        a+=hit(t,.058,.007,.038)*(.33*noise(t,520,1850)+.16*sine(142,t))
        a+=.12*hit(t,.105,.009,.040)*noise(t,1400,3200)
    elif name=="buzzer":
        a=np.zeros_like(t)
        for start,end in ((.035,.267),(.385,.735)):
            gate=np.clip((t-start)/.011,0,1)*np.clip((end-t)/.048,0,1)
            voice=sum(sine(176*i,t,i/8)/(i**1.25) for i in range(1,11))
            a+=gate*voice*(.88+.12*sine(49,t))
            a+=hit(t,end,.001,.025)*(.13*noise(t,450,2550)+.14*sine(343,t))
    else:
        # The recorder latches in two parts: plastic rocker, metal capstan.
        a=hit(t,.016,.001,.011)*(.4*noise(t,900,4400)+.8*sine(714,t))
        a+=hit(t,.053,.001,.019)*(.48*noise(t,700,2450)+.6*sine(367,t))
        a+=hit(t,.068,.025,.071)*(.22*sine(196,t)+.20*noise(t,350,1200))
    a*=np.minimum(1,np.maximum(0,(t[-1]-t)/.022))
    return a


def bed(name):
    # Every oscillator/modulator has an integer cycle count over the period.
    sec={"archive":12,"ambient_courtyard":16,"ambient_floor":12}[name]
    t=times(sec)
    if name=="archive":
        v=.44*sine(50,t)+.20*sine(100,t,.9)+.06*sine(250,t)
        v+=.29*noise(t,75,275)*(.8+.20*sine(2/sec,t,1))
        v+=.06*noise(t,900,2000)+.05*sine(380,t)*(1+sine(1/sec,t))
    elif name=="ambient_floor":
        v=.27*sine(100,t)+.12*sine(200,t,.9)+.10*sine(400,t,.4)
        v+=.45*noise(t,85,780)*(.80+.15*sine(1/sec,t)+.05*sine(4/sec,t))
        v+=.05*noise(t,1200,2700)
    else:
        v=.35*noise(t,130,720)*(.8+.18*sine(1/sec,t))
        v+=.16*noise(t,1300,5200)*(.8+.15*sine(3/sec,t))
        v+=.055*sine(62.5,t)+.08*sine(93.75,t)
        for at in (.9,2.38,4.84,5.08,8.35,11.67,14.20):
            v+=hit(t,at,.002,.023)*(.23*sine(rng.uniform(653,980),t)+.19*noise(t,690,3000))
    return v


def chunk(tag,b):
    return tag+struct.pack("<I",len(b))+b+(b"\0" if len(b)%2 else b"")


def save(name,v,level,loop):
    v=v-np.mean(v)
    pcm=np.rint(v/max(abs(v))*level*32767).astype("<i2")
    fmt=struct.pack("<HHIIHH",1,1,SR,SR*2,2,16)
    body=b"WAVE"+chunk(b"fmt ",fmt)
    if loop:
        body+=chunk(b"smpl",struct.pack("<15I",0,0,round(1e9/SR),60,0,0,0,1,0,0,0,0,len(v)-1,0,0))
    body+=chunk(b"data",pcm.tobytes())
    path=OUT/f"{name}.wav"
    path.write_bytes(b"RIFF"+struct.pack("<I",len(body))+body)
    with wave.open(str(path),"rb") as w:
        assert (w.getnchannels(),w.getframerate(),w.getnframes())==(1,SR,len(v))
    rms=np.sqrt(np.mean((pcm.astype(float)/32768)**2))
    if loop:
        assert abs(float(pcm[0])-pcm[-1]) < np.max(np.abs(np.diff(pcm.astype(float))))
    print(f"{name}: {len(v)/SR:.2f} s, {20*np.log10(rms):.1f} dBFS RMS, loop={loop}")


if __name__=="__main__":
    OUT.mkdir(exist_ok=True,parents=True)
    for nm,peak in (("step",.56),("buzzer",.68),("recorder",.62)):
        save(nm,foley(nm),peak,False)
    for nm,peak in (("archive",.23),("ambient_courtyard",.24),("ambient_floor",.21)):
        save(nm,bed(nm),peak,True)
