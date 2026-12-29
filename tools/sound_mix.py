"""Prepare loopable game Ogg streams from the locally retained Sound WAV masters."""
from pathlib import Path
import sys
import re
import soundfile as sf
import numpy as np
from scipy.signal import resample_poly, butter, sosfilt

root=Path(__file__).resolve().parents[1]
masters=root/'.masters/sound'
dest=root/'game/assets/audio'
dest.mkdir(exist_ok=True, parents=True)
# The score still uses the original victory theme. Other entries in the
# current foley ledger have their own mix and must survive a legacy rebuild.
ledger=root/'game/scripts/foley_onsets.gd'
foley=set(re.findall(r'"(\w+)":\d+',ledger.read_text('utf8')))-{'victory'}

def write(name,a,sr,target=.11,loop=False):
    if name in foley:return
    assert sr==48000
    if '--new-only' in sys.argv and (dest/(name+'.ogg')).exists():
        return
    # Leave the harmonic and stereo image intact, but remove subsonics and
    # very high hiss from close-foley transients before balancing headroom.
    lo=35 if loop else 48
    a=sosfilt(butter(2,lo,btype="highpass",fs=sr,output="sos"),a,axis=0)
    if loop:
        n=int(sr*.24)
        ramp=np.linspace(0,1,n)[:,None]
        seam=a[-n:]*(1-ramp)+a[:n]*ramp
        a=np.concatenate([a[n:-n],seam])
    else:
        n=int(sr*.012)
        a[:n]*=np.linspace(0,1,n)[:,None]
        a[-n:]*=np.linspace(1,0,n)[:,None]
    a=resample_poly(a,2,3,axis=0)
    a*=min(.86/max(.001,max(abs(a).max(),.0001)),target/np.sqrt(np.mean(a**2)+1e-9))
    with sf.SoundFile(dest/(name+'.ogg'),'w',samplerate=32000,channels=a.shape[1],format='OGG',subtype='VORBIS') as stream:
        for j in range(0,len(a),2048):
            stream.write(a[j:j+2048])
    result,rate=sf.read(dest/(name+'.ogg'),always_2d=True)
    assert abs(result).max()<1 and rate==32000 and len(result)==len(a)
    print(name,len(a)/32000,round(float(abs(result).max()),2),round(float(np.mean(result**2)**.5),3))
for name in ['harbor','eclipse','route','letter','theatre','victory']:
    f=masters/(name+'.wav')
    if not f.exists():continue
    a,sr=sf.read(f,always_2d=True)
    if name=='victory':a=a[:int(sr*4.8)]
    write(name,a,sr,.09,name!='victory')
s,sr=sf.read(masters/'foley.wav',always_2d=True)
for name,t0,t1 in [('card',.32,.84),('stamp',2.75,3.36),('impact',5.13,5.84),('parry',6.19,7.48),('slash',7.52,8.03),('burst',9.97,10.66),('click',12.25,12.87),('bell',13.77,15.60)]:
    write(name,s[int(t0*sr):int(t1*sr)].copy(),sr,.105)
cast,sr=sf.read(masters/'couriers.wav',always_2d=True)
for i,length in enumerate([1.6,3.0,2.6,2.0]):
    write('hero'+str(i),cast[3*i*sr:int((3*i+length)*sr)].copy(),sr,.088)
call,sr=sf.read(masters/'leviathan.wav',always_2d=True)
write('leviathan',call,sr,.10)
for name in ['blade','anchor','ink','paw','cannon','shield','wing','bite','roar','spirit','coin','fire','guardbreak','tide','evolve','heavy','draw','papermix','woodbell','whirlpool','sweet']+[p.stem for p in sorted(masters.glob('headhit*.wav'))]:
    if not (masters/(name+'.wav')).exists():continue
    a,sr=sf.read(masters/(name+'.wav'),always_2d=True)
    # Retain a few milliseconds of the pickup before the transient. The sound
    # designer can now time each note from its actual attack.
    energy=np.max(abs(a),axis=1)
    active=np.flatnonzero(energy>=max(.001,energy.max()*.022))
    assert len(active),name
    start=max(0,active[0]-int(.017*sr))
    end=min(len(a),active[-1]+int(.18*sr))
    if name=='sweet':start+=int(.28*sr)
    if name=='draw':end=min(end,start+int(.22*sr))
    target={'woodbell':.073,'guardbreak':.082,'papermix':.073,'draw':.078,'heavy':.10,'tide':.089}.get(name,.105)
    if name=='guardbreak':
        a=sosfilt(butter(2,6800,btype='lowpass',fs=sr,output='sos'),a,axis=0)
    if name in ('headhit12','headhit102'):
        # Two piercing bird cries need less upper-mid energy than a bell.
        target=.068 if name=='headhit12' else .063
        a=sosfilt(butter(2,5050,btype='lowpass',fs=sr,output='sos'),a,axis=0)
    elif name.startswith('headhit'):
        target=.079 if name in ('headhit103','headhit105','headhit110') else .091
    write(name,a[start:end].copy(),sr,target)
for path in sorted(masters.glob('boss*.wav'))+sorted(masters.glob('field*.wav'))+[masters/(key+'.wav') for key in ['moor','storm','subsea']]:
    if not path.exists():continue
    music=path.stem.startswith(('boss','field'))
    a,sr=sf.read(path,always_2d=True)
    # Slow gain control prevents one loud bar from burying the next move.
    length=len(a)
    times=np.arange(0,length,int(sr*.20))
    env=np.array([np.sqrt((a[max(0,i-sr//3):i+sr//3]**2).mean()) for i in times])
    profile=np.clip((np.median(env)/np.maximum(env,.002))**.29,.76,1.19)
    a*=np.interp(np.arange(length),times,profile)[:,None]
    write(path.stem,a,sr,.088 if music else .064,True)
