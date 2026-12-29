"""Offline sound design for Whalefall Post 0.8.

From the project root, python tools/foley_mix.py --check audits the shipped
Ogg files. For authoring, --render builds candidates outside the game, using
the separately held Sound recordings and Earshot 1.0.0. Runtime and export
use only the reviewed Ogg files in the repository. No network or game RNG.
"""
from pathlib import Path
import argparse
import io
import json
import hashlib
import math
import os
import re
import subprocess
import sys
from functools import lru_cache
from fractions import Fraction

ROOT = Path.cwd()
BASE = ROOT / ".work/echo080"
SRC = ROOT / "game/assets/audio"
PREVIOUS = "b73a03fc0824ab087af04ff1c06c111846321f2b"
PIN = "613c86743cc912c1dbbbf7a8c54ac472184b5b05"
if not SRC.exists():
    raise SystemExit("Run this tool at the repository root.")
sys.path.append(str(ROOT / ".work/packages"))
sys.path[:0] = [str(BASE / "earshot"), str(BASE / "deps")]
import numpy as np
import soundfile as sf
from scipy import signal as sg

SR = 48000
RATE = 32000
TAKE = BASE / "raw"
MASTERS = BASE / "masters"
OUT = BASE / "candidates"
LEVELS = {}
INPUTS = {}
DESIGNS = {}


def amp(db):
    return 10.0 ** (db / 20.0)


def db(level):
    return round(float(20*np.log10(max(level, 1e-8))), 2)


def ms(t):
    return round(t * SR / 1000)


def filter_band(x, low, high, order=2):
    if low:
        x=sg.sosfilt(sg.butter(order, low, fs=SR, btype="high", output="sos"), x)
    if high:
        x=sg.sosfilt(sg.butter(order, high, fs=SR, btype="low", output="sos"), x)
    return x


def power(x, window):
    roll=np.cumsum(np.r_[0., x*x])
    n=min(window,len(x))
    return np.sqrt(np.maximum(0., (roll[n:]-roll[:-n])/n))


def respeed(x, speed):
    if speed==1:
        return x
    scale=Fraction(1/speed).limit_denominator(200)
    return sg.resample_poly(x, scale.numerator, scale.denominator)


def fade(x, start, end):
    x=x.copy()
    for y,t in [(x,start),(x[::-1],end)]:
        length=min(len(y),ms(t))
        y[:length]*=np.sin(np.linspace(0,math.pi/2,length))**2
    return x


@lru_cache(maxsize=None)
def fetch(key):
    if key.startswith("@"):
        path=MASTERS/(key[1:]+".wav")
        if not path.is_file():
            raise FileNotFoundError("Missing private Sound master: "+key)
    elif key.startswith("~"):
        n=key[1:]+".ogg"
        path=BASE/"prior"/n
        if not path.is_file():
            data=subprocess.check_output(["git","show",PREVIOUS+":game/assets/audio/"+n])
            path=io.BytesIO(data)
    else:
        path=TAKE/(key+".wav")
        match=re.fullmatch(r"(.+?)(?:_(\d))?",key)
        family=match[1].replace("-","/")
        seed=8049+19*int(match[2] or "0")
        DESIGNS[key]=[family,seed]
        if not path.exists():
            from earshot import sounds
            y,meta=sounds.render(family,seed=seed,peak_db=-3)
            sf.write(path,y,SR,subtype="PCM_24")
    a,s=sf.read(path,always_2d=True)
    return respeed(a.mean(1),s/SR)


def read(key, start, end):
    x=fetch(key)
    if start is None:
        rms=power(x,ms(3))
        head=np.flatnonzero(rms>max(rms.max()*.079,1e-6))[0]
        start=max(0,head-ms(2))/SR*1000
    x=x[ms(start):None if end is None else ms(end)]
    if len(x)<ms(3) or abs(x).max()<.00004:
        raise ValueError((key,start,end))
    return x


class Cue:
    """A cue combines close foley, its resonating object, and a small room.
    All offsets and fades are measured in milliseconds, before pitch changes.
    """
    def __init__(self,name,duration,window=-15.3,ceiling=-3,room=0):
        self.key=name
        self.wave=np.zeros(ms(duration))
        self.window=window
        self.ceiling=ceiling
        self.room=room
        self.rng=np.random.default_rng(int(hashlib.sha256(name.encode()).hexdigest()[:8],16))
        INPUTS[name]=[]

    def mix(self,t,x,gain):
        at=ms(t)
        if at<0:
            x=x[-at:]
            at=0
        n=min(len(x),len(self.wave)-at)
        assert n>0,self.key
        # Match short attacks by their energy rather than the single largest spike.
        active=max(np.max(power(x,ms(13))),np.max(np.abs(x))*.20)
        self.wave[at:at+n]+=amp(gain)*x[:n]/max(1e-7,active)
        return self

    def part(self,key,t=0,gain=0,speed=1.,lo=65,hi=14000,trim=None,tail=22,attack=.7,rev=False):
        INPUTS[self.key].append(key)
        x=read(key,*(trim or (None,None)))
        if rev:x=x[::-1]
        x=filter_band(respeed(x,speed),lo,hi)
        return self.mix(t,fade(x,attack,tail),gain)

    def body(self,t,gain,frequencies,span=170,drop=.032,hardness=.74):
        # Free decay of struck hardwood, bronze or glass. No sequenced notes.
        u=np.arange(ms(span))/SR
        a=np.zeros_like(u)
        for j,f in enumerate(frequencies):
            decay=(4.+j*hardness)/(span*.001)
            ph=math.tau*f*(u+.027*drop*(1.-np.exp(-u/.027)))
            a+=np.sin(ph+self.rng.uniform(-.3,.3))*np.exp(-u*decay)/(j+1)**hardness
        return self.mix(t,fade(a,1.15,span*.22),gain)

    def rush(self,t,gain,span,lo,hi,rise=.16):
        x=filter_band(self.rng.standard_normal(ms(span)),lo,hi,3)
        return self.mix(t,fade(x,rise*span,(1.-rise)*span),gain)

    def make(self):
        x=self.wave
        if self.room>0:
            # Tiny, irregular early reflections make very different materials
            # feel as if they hit the same wooden deck. No long global reverb.
            q=filter_band(x,190,4800)
            for t,g in [(13.2,.31),(23.1,-.27),(36.9,.21),(48.1,.16),(79.2,-.11),(106.,.055)]:
                if ms(t)<len(x):
                    x[ms(t):]+=self.room*g*q[:-ms(t)]
        x=filter_band(x,48,13900)
        x=fade(x,.95,min(61.,len(x)/SR*235.))
        x=sg.resample_poly(x,2,3)
        rms=max(power(x,round(RATE*.074)))
        pk=amp(self.ceiling)
        x=x*min(amp(self.window)/rms,pk*1.8/max(abs(x)))
        # Round the highest peaks only. Do not flatten quiet cloth and paper.
        y=np.abs(x)/pk
        x=pk*np.sign(x)*np.where(y<.72,y,.72+.28*np.tanh((y-.72)/.28))
        path=OUT/(self.key+".ogg")
        sf.write(path,x,RATE,format='OGG',subtype='VORBIS',compression_level=.55)
        z,r=sf.read(path)
        assert r==RATE and len(z)==len(x)
        LEVELS[self.key]=stats(z)
        return self


def stats(x):
    assert np.all(np.isfinite(x)) and x.ndim==1
    rms=power(x,round(RATE*.005))
    top=np.max(rms)
    a=int(np.argmax(rms>top*.235))
    end=int(len(x)-np.where(np.abs(x[::-1])>.001)[0][0])
    return {'length':round(len(x)*1000/RATE),'onset':round((a+32)*1000/RATE),
            'crest':round(np.argmax(rms)*1000/RATE),'peak':db(np.max(np.abs(x))),
            'short':db(np.max(power(x,round(RATE*.08)))),'last':end,
            'tail':db(np.mean(x[-round(RATE*.01):]**2)**.5),
            'tp':db(np.max(np.abs(sg.resample_poly(x,4,1))))}


def table():
    # Finger on lacquer, dry card over cloth, fan, page, turn, retrieval.
    for i,key in enumerate(("click","click2","click3")):
        z=['','_1','_2'][i]
        speed=[1.,1.07,.94][i]
        c=Cue(key,102,-21.3,-6,.15)
        c.part('tick-wood'+z,0,-4,.78*speed,160,7500)
        c.part("clip-snap",2,-9,1.01,500,5100,tail=45)
        c.body(1,-5,[693*speed,1110,2429],81)
        c.part("@counter",14,-18,speed,1200,5400,(4030,4140))
        c.make()
    for i,key in enumerate(("papermix","papermix2","papermix3")):
        d=[.89,1.06,.97][i]
        z=['','_1','_2'][i]
        c=Cue(key,188,-19.6,-5,.17)
        c.part("paper-card"+z,0,-4,d,260,10800)
        c.part("slide-paper",4,-2,1.52*d,820,10800,(83+18*i,242))
        c.part("book-close",57,-5,1.62*d,115,4000)
        c.body(56,-8,[227,430,714],104,drop=.14)
        c.make()
    c=Cue("draw",266,-18.7,-5,.19)
    c.part("slide-paper",0,-3,1.45,650,9970,(81,262))
    for t,s in [(5,1.46),(49,1.30),(84,1.6)]:
        c.part("paper-card",t,-5,s,600,9380,(114,234))
    c.part("next-page",93,-9,2.15,300,6400)
    c.make()
    c=Cue("card",222,-19.8,-5,.1)
    c.part("@counter",0,0,1.22,405,9800,(318,510))
    c.part("slide-paper",2,-6,1.05,810,9000,(90,274))
    c.body(42,-10,[378,831,1621],68,drop=.06)
    c.make()
    c=Cue("discard",256,-21.8,-6,.12)
    c.part("paper-page",1,-2,1.53,320,7300,(117,398))
    c.part("flick-paper",34,-5,1.45,420,6600,(282,501))
    c.part("leather-grab",86,-8,1.12,120,3100)
    c.make()
    c=Cue("folio",410,-19,-5,.20)
    c.part("book-open",0,-2,1.32,220,9400,(335,807))
    c.part("paper-page",4,-3,1.10,440,7210,(113,384))
    c.part("book-place",207,-4,1.31,60,4300)
    c.make()
    c=Cue("stamp",255,-16.5,-3.4,.25)
    c.part("stamp-press",1,0,.74,100,5200)
    c.part("@counter",2,-4,1.,350,9800,(2968,3101))
    c.part("book-shut",2,-5,1.07,73,3620)
    c.body(2,-3,[167,334,709,1279],150,drop=.18)
    c.part("tick-wood",59,-10,.79,450,7300)
    c.make()
    c=Cue("recall",296,-18.2,-4.1,.3)
    c.part("slide-paper",0,-3,1.23,410,9600,(72,261),rev=True)
    c.part("@blade",53,-6,1.32,1100,11900,(302,540))
    c.part("paper-card",116,-4,1.65,203,7200,(131,230))
    c.make()
    c=Cue("woodbell",215,-18.4,-4.9,.3)
    c.part("glass-knock",1,-6,1.29,165,6800,(11,157))
    c.part("tick-wood",2,-3,.97,420,5380)
    c.body(3,-5,[852,1582,2239],209,drop=.004)
    c.make()
    c=Cue("coin",350,-17.8,-4.7,.4)
    c.part("coin-cup",0,-1,.74,360,11400,(53,276))
    c.part("coins-floor",6,-3,1.12,700,9520,(71,362))
    c.part("coin-drop",5,-10,.8,225,7600)
    c.body(8,-9,[1562,3791],217,drop=0.)
    c.make()
    c=Cue("sweet",530,-17.5,-4.7,.56)
    c.part("@counter",0,-2,.82,850,11800,(4018,4314))
    c.part("glass-clink",16,-9,.63,300,7600)
    c.body(6,-8,[1313,2537,3587],460,drop=0.)
    c.part("coin-flip",124,-10,.83,740,9100)
    c.make()
    for i,key in enumerate(('heel','heel2','softstep')):
        d=[1.,.87,1.7][i]
        c=Cue(key,218 if i<2 else 155,-17.8 if i<2 else -21.,-4 if i<2 else -6,.37)
        c.part("step-floorboard",1,0 if i<2 else -9,d,80,4150,(13,186))
        c.part('step-heels',3,-5 if i<2 else -13,d,153,7200)
        c.part('cloth-rustle',14,-5,1.1*d,240,7200)
        c.body(5,-5 if i<2 else -10,[129*d,235*d,492],150)
        c.make()

def contact():
    # A weapon in flight must not sound like a second impact. Lead-in is
    # separate from the stroke, so a late contact can stay against the image.
    c=Cue("sweep",154,-17.1,-4,.21)
    c.part("@blade",0,0,1.03,135,13200,(1761,1896))
    c.part("whoosh-plank",0,-6,1.55,170,8900)
    c.make()
    for i,key in enumerate(("blade","slash","point")):
        rate=[1.,.89,1.19][i]
        c=Cue(key,[376,280,304][i],-14.9,-3.35,.48)
        c.part("@blade",0,[-1.,-9.,-4.][i],rate,465,11700,(4675,5024))
        c.part("sword-cut"+["","_1","_2"][i],-7,[-6,-4,-8][i],rate,248,7900,(72,386))
        c.part("hit-slap",1,-6,rate*.75,120,7730)
        c.part("hit-punch",1,-2,rate*.99,95,1200)
        c.body(4,-5,[144*rate,265,548,1075],151,drop=.24)
        if i==0:
            c.part("@blade",11,-5,.81,1800,9100,(343,620))
        elif i==1:
            c.part("paper-rip",3,-3,1.47,400,10200,(128,271))
            c.rush(0,-10,86,880,3400,.032)
        else:
            c.part("clash-sword",3,-3,1.17,1100,10300,(62,291))
            c.part("whoosh-pipe",1,-6,1.74,260,7260,(153,386))
        c.make()
    c=Cue("anchor",474,-14.1,-3.5,.57)
    c.part("@deck",0,-3,.82,65,8600,(364,847))
    c.part("hammer-drop",0,-4,.78,120,9200)
    c.part("land-wood",0,-3,.83,70,3140)
    c.part("chain-rattle",16,-4,.82,783,9960,(176,490))
    c.body(0,-4,[86,159,361,1127,1698],254,drop=.16)
    c.part("metal-drop",8,-9,.60,436,4800,(97,310))
    c.make()
    c=Cue("haul",300,-18.2,-4.5,.25)
    c.part("chain-rattle_1",0,0,.86,235,8500,(153,387))
    c.part("@foundry",13,-4,.82,150,7000,(4816,5008))
    c.body(9,-7,[248,524,1410],138)
    c.make()
    c=Cue("cannon",818,-13.4,-3.65,.75)
    c.part("break-rock",0,-3,.75,69,9300)
    c.part("boom-short",1,-2,.84,51,4960)
    c.part("impact-slam",3,-4,.70,100,4600)
    c.part("@deck",8,-2,.97,130,8280,(5016,5970))
    c.part("chain-rattle",71,-12,.72,550,8500,(175,603))
    c.part("pro_impact-rumble",39,-6,1.06,58,1680)
    c.body(4,-2,[103,163,286],456,drop=.49)
    c.rush(6,-8,276,122,1710,.062)
    c.make()
    c=Cue("ink",378,-15.,-3.7,.35)
    c.part("@lake",0,-1,1.03,345,7320,(293,487))
    c.part("@lake",11,-12,1.1,165,4470,(2851,3246))
    c.part("splash-plunge",0,-5,1.48,251,6070,(122,458))
    c.part("punch-body",0,-5,.97,115,4590)
    c.part("swipe-cloth",1,-7,1.32,225,6740)
    c.body(3,-5,[193,391,647],179,drop=.37)
    c.body(19,-11,[957,2143,3483],336,drop=.012)
    c.rush(2,-7,194,342,2950,.19)
    c.make()
    # 延迟墨伤在轮末洇开，留给敌人起势的间隙约 180 毫秒。
    c=Cue("silt",332,-16.9,-4.15,.24)
    c.part("@lake",1,-3,1.25,129,5820,(2855,3117))
    c.part("splash-plunge",0,-4,1.46,334,7350,(137,398))
    c.part("@lake",33,-9,1.1,421,7820,(4399,4835))
    c.rush(0,-5,183,410,3800,.16)
    c.body(7,-5,[212,414,711],180,drop=.32)
    c.make()
    c=Cue("brush",175,-18.,-4,.15)
    c.part("@lake",0,-1,1.,320,9000,(277,462))
    c.part("swipe-cloth",3,-7,1.19,185,7900)
    c.rush(1,-7,142,511,2150,.47)
    c.make()
    c=Cue("whirlpool",534,-15.3,-4,.54)
    c.part("@deck",0,-1,1.06,106,8310,(5012,5583))
    c.part("@lake",11,-4,.81,100,6540,(2884,3256))
    c.part("splash-plunge",60,-7,.86,250,8600,(94,541))
    c.part("@lake",48,-8,1.12,740,8000,(4349,4841))
    c.body(9,-6,[121,363,555],254,drop=.5)
    c.make()
    c=Cue("spirit",543,-17.3,-5,.54)
    c.part("@lake",1,-3,.81,480,8860,(4414,4876))
    c.part("ice-cubes",15,-13,.75,550,6100,(152,366))
    c.part("@lake",6,-12,1.44,130,5200,(2842,3078))
    c.body(3,-4,[820,1673,2469],486,drop=-.002)
    c.rush(0,-10,243,420,3400,.27)
    c.make()
    c=Cue("paw",234,-15.6,-4,.21)
    c.part("hit-slap",1,-1,1.29,130,4900)
    c.part("@lake",0,-1,1.15,700,11000,(293,449))
    c.part("cloth-tear",4,-5,1.26,730,7700)
    c.part("hit-wood",4,-5,1.27,92,1200)
    c.part("@counter",26,-10,.94,1000,10600,(4016,4270))
    c.body(2,-7,[202,419,618],144,drop=.17)
    c.make()
    c=Cue("fin",238,-15.1,-4,.43)
    c.part("twigs-snap",0,-1,1.13,360,8600)
    c.part("tick-wood",0,-5,.73,216,4900)
    c.part("hit-slap",1,-4,1.,190,3600)
    c.part("coin-flip",3,-9,1.03,760,8900)
    c.part("tock-wood",3,-4,.74,83,5600)
    c.body(0,-6,[187,500,956,1820],145,drop=.27)
    c.make()
    c=Cue("bell",546,-17.2,-5,.40)
    c.part("@counter",0,-1,.79,632,10300,(4018,4320))
    c.part("bicycle_bell-ring",1,-8,.62,1200,7300)
    c.body(4,-5,[1290,2356,3494,4570],382,drop=.006)
    c.part("keys-jingle",92,-12,.93,735,9760,(255,479))
    c.make()
    c=Cue("burst",322,-15.4,-3.8,.35)
    c.part("@blade",0,-2,.88,260,9080,(348,615))
    c.part("impact-slam",0,-3,1.34,109,3400)
    c.part("flick-paper",8,-4,1.32,340,9500,(245,534))
    c.rush(5,-6,185,328,3070,.08)
    c.make()
    for i,key in enumerate(("impact","impact2","impact3")):
        c=Cue(key,[209,242,210][i],-15.8,-3.8,.32)
        d=(.92,1.11,.84)[i]
        c.part("punch-body"+["","_1","_2"][i],1,-4,d,160,7100)
        c.part("hit-punch",0,-2,d,65,2870)
        c.part("land-wood",3,-5,.86*d,121,3950)
        c.part("leather-grab",14,-8,1.54*d,220,8140)
        c.body(1,-6,[127*d,212,406,809],138,drop=.28)
        c.make()
    c=Cue("heavy",431,-13.5,-3.6,.51)
    c.part("impact-slam",2,-2,.83,95,5410)
    c.part("break-rock",2,-4,.89,121,7210)
    c.part("@deck",2,-5,1.06,95,6500,(3470,3990))
    c.part("land-heavy",3,-8,1.11,54,1750)
    c.body(4,-5,[88,174,330],219,drop=.39)
    c.make()
    c=Cue("parry",363,-16.3,-4,.41)
    c.part("shield-block",2,-1,.83,125,6910)
    c.part("clash-sword",0,-6,.75,540,10600,(53,296))
    c.part("glass-knock",1,-6,1.02,259,7100,(15,157))
    c.body(0,-4,[382,909,1902,2585],298,drop=.025)
    c.make()
    c=Cue("shield",298,-16,-4,.4)
    c.part("shield-block",1,-3,1.11,182,6300)
    c.part("book-shut",0,-4,.82,86,3250)
    c.part("metal-drop",4,-9,.62,220,6620,(108,289))
    c.body(1,-5,[242,598,1210],276)
    c.make()
    c=Cue("brace",301,-17.1,-4,.29)
    c.part("leather-grab",0,-4,1.07,245,6210)
    c.part("lock-latch",15,-3,1.26,300,5860)
    c.part("book-place",7,-5,.9,65,2950)
    c.body(18,-5,[318,680,1084],259)
    c.make()
    c=Cue("guardbreak",422,-15.15,-3.8,.32)
    c.part("ice-crack",0,-1,1.02,237,8200,(299,653))
    c.part("glass-break",1,-5,.84,300,10700,(59,473))
    c.part("break-crate",2,-3,1.21,123,7210)
    c.part("impact-punch",8,-4,1.32,80,4110)
    c.body(1,-7,[148,335,912],168,drop=.25)
    c.make()
    c=Cue("interrupt",314,-15.6,-4,.33)
    c.part("@blade",1,-3,.95,333,9820,(4675,4934))
    c.part("stamp-press",0,-5,.88,116,4300)
    c.part("trap-snap",27,-6,1.27,510,6200)
    c.body(1,-7,[362,876,1515],116,drop=.12)
    c.make()

def world():
    c=Cue("wing",381,-16.8,-4.4,.34)
    c.part("@sky",0,-2,1.28,86,8710,(291,767))
    c.part("swipe-cloth",8,-7,.92,370,7600)
    c.rush(3,-4,339,343,4620,.31)
    c.make()
    c=Cue("tide",620,-16.6,-4.4,.45)
    c.part("@deck",0,-4,1.15,89,6800,(5008,5820))
    c.part("splash-plunge",6,-4,.86,165,7350,(86,511))
    c.rush(0,-4,491,157,2520,.16)
    c.rush(8,-9,578,3500,9500,.21)
    c.make()
    c=Cue("bite",303,-15.2,-4.0,.33)
    c.part("trap-snap",1,-3,.75,215,7500)
    c.part("twigs-snap",3,-3,.7,270,6900)
    c.part("break-crate",16,-6,1.67,130,5310)
    c.part("punch-body",0,-3,.78,98,4300)
    c.body(1,-7,[173,280,713],165,drop=.23)
    c.make()
    c=Cue("fire",490,-16.,-4.2,.35)
    c.part("@furnace",0,-1,1.47,100,7300,(4950,5650))
    c.part("match-strike",5,-5,.9,723,9700)
    c.part("paper-rip",29,-10,.74,424,7200)
    c.rush(3,-6,330,130,940,.15)
    c.make()
    c=Cue("roar",1190,-15.7,-4.5,.61)
    c.part("@furnace",1,-3,1.1,57,4690,(520,1910),170)
    c.part("@deck",10,-7,1.2,120,6630,(5016,5908))
    c.part("break-rock",3,-8,.60,140,4900)
    c.body(12,-5,[79,145,300],613,drop=.32)
    c.make()
    c=Cue("evolve",989,-15.8,-4.9,.65)
    c.part("@foundry",5,0,.94,90,6600,(224,1450))
    c.part("@sky",27,-4,.92,142,6930,(303,888))
    c.part("@deck",110,-5,1.13,145,6920,(5012,5908))
    c.part("chain-rattle",32,-8,.92,380,9420,(192,665))
    c.make()
    c=Cue("clamp",250,-15.5,-3.8,.3)
    c.part("hammer-drop",0,-2,1.06,150,8860)
    c.part("trap-snap",1,-3,.95,124,6310)
    c.part("hit-wood",0,-3,1.17,106,2610)
    c.body(3,-4,[260,799,1370],136,.07)
    c.make()
    c=Cue("flywheel",355,-16.8,-4.2,.48)
    c.part("@foundry",0,-2,1.2,100,6350,(2856,3373))
    c.part("ratchet-wrench",3,-5,.89,390,11350)
    c.part("lock-latch",11,-5,.68,163,6210)
    c.body(1,-6,[194,505,1340],216)
    c.make()
    c=Cue("thread",335,-17.,-4.5,.27)
    c.part("@foundry",2,-5,.82,394,6030,(5466,5649))
    c.part("cloth-tear",0,-4,1.26,465,10500)
    c.part("whoosh-rope",14,-6,1.32,140,5300,(124,508))
    c.body(7,-8,[676,1340,2371],201,drop=.33)
    c.make()
    c=Cue("pin",174,-17.9,-4.8,.42)
    c.part("swish-blade",2,-4,1.37,269,6600)
    c.part("scissors-snip",1,-5,1.23,760,8510)
    c.part("whoosh-pipe",0,-6,1.08,361,7960,(170,387))
    c.body(4,-6,[938,1401,2412],150,.52)
    c.make()
    c=Cue("spark",276,-16.7,-5,.35)
    c.part("ice-crack",0,0,1.33,278,9300,(281,630))
    c.part("paper-rip",13,-6,1.57,1200,8900)
    c.part("@lake",32,-4,1.32,329,5400,(2899,3180))
    c.body(3,-6,[209,846,1398],141,1.1)
    c.make()
    c=Cue("bowwave",310,-16.1,-4.2,.48)
    c.part("whoosh-plank",0,-5,.83,155,6400,(52,340))
    c.part("step-puddle",10,-6,1.66,335,9700)
    c.part("tock-wood",1,-4,.68,60,4320)
    c.part("nail-drop",2,-6,.53,530,9300)
    c.body(3,-6,[198,612,1340],188,.24)
    c.make()
    c=Cue("bellstrike",293,-16.,-4.4,.25)
    c.part("hit-punch",1,-1,1.31,103,4900)
    c.part("coin-cup",0,-3,1.03,765,10050,(64,177))
    c.part("@counter",3,-6,.87,1160,11070,(4015,4223))
    c.body(0,-8,[870,1570,3170],231,.06)
    c.make()
    c=Cue("fresh",388,-17.9,-4.3,.37)
    c.part("@lake",0,-3,1.37,237,7300,(2921,3243))
    c.part("splash-plunge",9,-8,.91,327,6870)
    c.body(3,-7,[987,1960,3576],366,-.055)
    c.make()
    c=Cue("lock",375,-17.2,-4.5,.24)
    c.part("chain-rattle",0,-3,.79,312,8650,(172,376))
    c.part("@foundry",84,-3,.85,122,6650,(2846,3223))
    c.part("hammer-drop",89,-6,.76,232,6180)
    c.body(87,-3,[166,478,910],203,.15)
    c.make()
    c=Cue("unlock",324,-17.6,-4.5,.3)
    c.part("clip-snap",0,-4,1.27,208,6100)
    c.part("lock-latch",2,-3,1.52,288,6800)
    c.part("chain-rattle",27,-6,1.04,814,7285,(205,506))
    c.body(13,-8,[720,1560,2945],291,.01)
    c.make()
    c=Cue("burn",459,-18.4,-4.8,.18)
    c.part("match-strike",0,-6,1.21,528,9660)
    c.part("@furnace",0,-3,1.21,585,8300,(5060,5680))
    c.part("paper-rip",21,-8,.85,1040,8230,(82,303))
    c.part("twigs-snap",212,-10,1.34,752,8400)
    c.make()
    c=Cue("snag",264,-17.8,-5,.42)
    c.part("@lake",0,-2,1.04,225,6340,(2930,3280))
    c.part("paper-crumple",19,-7,1.47,325,8300)
    c.part("slide-paper",83,-9,1.37,245,6600)
    c.make()
    c=Cue("press",428,-17.7,-4.5,.54)
    c.part("stamp-press",1,-2,.89,100,8200)
    c.part("flick-paper",4,-4,1.28,416,8000,(292,505))
    c.part("@lake",39,-7,1.25,427,9020,(4399,4860))
    c.body(39,-8,[670,1425,2512],366,.01)
    c.make()
    c=Cue("hull",622,-14.2,-4.25,.7)
    c.part("@deck",0,-4,.87,82,6580,(3205,3896))
    c.part("land-heavy",0,-4,.9,66,1900)
    c.part("break-rock",2,-4,.86,175,6490)
    c.part("step-floorboard",37,-4,.68,110,4680)
    c.body(4,-4,[94,165,283,451],346,.18)
    c.part("chain-rattle",84,-11,.65,540,7140,(188,582))
    c.make()
    c=Cue("shards",579,-15.5,-4,.49)
    c.part("ice-crack",0,-4,.75,189,7800,(302,682))
    c.part("break-rock",2,-3,.84,111,5770)
    c.part("glass-break",23,-7,.85,711,11700)
    c.body(1,-7,[136,246,721],285,.34)
    c.make()
    c=Cue("fall",380,-16,-4.4,.45)
    c.part("land-wood",4,-2,.74,70,3100)
    c.part("cloth-rustle",7,-3,1.12,315,7900)
    c.part("step-floorboard",26,-6,.73,141,5020)
    c.body(7,-6,[116,286,468],249,.27)
    c.make()

def signatures():
    # Three-colour impressions land after the third card. Use the same
    # steel, ship, porcelain and small bells as the smaller gestures.
    c=Cue("returning",768,-14.3,-3.9,.6)
    c.part("@blade",0,-7,1.24,802,11000,(4669,4916))
    c.part("punch-body",0,-4,.82,115,3700)
    c.part("sword-cut",0,-3,.84,211,7910,(69,389))
    c.part("@blade",39,-3,.77,123,9900,(1748,2000))
    c.part("@sky",21,-5,1.05,140,8270,(316,890))
    c.part("@blade",52,-7,.79,1120,9760,(326,751))
    c.part("@blade",143,-3,1.14,272,10580,(3042,3349))
    c.part("@sky",182,-6,1.46,312,8240,(344,787),rev=True)
    c.rush(4,-4,177,120,2119,.19)
    c.rush(92,-6,350,1700,7530,.31)
    c.body(2,-5,[136,270,619],253,.24)
    c.body(12,-10,[1211,2521,3723],664,.012)
    c.make()
    c=Cue("mirror",847,-15.3,-4.3,.65)
    c.part("@lake",0,-4,.75,423,7370,(4372,4931))
    c.part("splash-plunge",0,-1,.98,204,7310,(105,526))
    c.part("ice-cubes",3,-7,.92,1120,8110,(162,381))
    c.part("@lake",27,-8,1.04,210,9700,(299,529))
    c.part("@lake",59,-9,.88,300,7900,(2871,3197),rev=True)
    c.part("@lake",140,-6,1.08,547,10600,(4389,4877),rev=True)
    c.part("@sky",178,-7,.83,123,3300,(366,859))
    c.rush(9,-6,550,318,1900,.24)
    c.rush(61,-9,585,2900,7980,.32)
    c.body(1,-5,[117,256,559],284,.38)
    c.body(8,-5,[720,1482,2740],783,-.015)
    c.make()
    c=Cue("lucky",655,-16.3,-5.4,.5)
    c.part("coin-cup",0,-2,.79,425,9100,(65,289))
    c.part("coins-floor",35,-5,.86,819,9410,(63,460))
    c.part("@counter",61,-3,1.1,1630,10630,(4013,4404))
    c.part("step-wood",1,-2,1.46,93,2480)
    c.part("flick-paper",102,-5,1.16,330,8000,(296,545))
    c.body(5,-4,[336,715,1250],177,.06)
    c.body(72,-7,[1533,2740,4001],423,.01)
    c.make()
    # Four tactile entrances for courier selection. Short movements that
    # leave the existing character battle music and victory theme alone.
    c=Cue("hero0",1170,-16.1,-3.8,.58)
    c.part("@blade",0,-1,1.09,286,9630,(262,740))
    c.part("leather-grab",8,-5,.9,145,3900)
    c.part("sword-draw_2",0,-6,.93,660,9160,(220,788))
    c.part("@blade",347,-3,.86,186,9400,(1747,1936))
    c.part("sword-cut",492,-5,.79,460,10250)
    c.body(558,-9,[916,2120,3108],595,.003)
    c.make()
    c=Cue("hero1",1386,-15.8,-4.3,.65)
    c.part("@deck",4,-1,.92,73,7900,(354,1446))
    c.part("chain-rattle_2",73,-4,.87,451,8930,(115,704))
    c.part("@foundry",474,-4,1.24,80,5500,(199,1416))
    c.part("step-floorboard",480,-2,.81,79,3870)
    c.part("splash-plunge",628,-8,.68,335,8210)
    c.make()
    c=Cue("hero2",1393,-17.2,-4.1,.56)
    c.part("@lake",3,-4,.86,295,9550,(265,452))
    c.part("@lake",138,-6,.78,300,10300,(1560,2230))
    c.part("splash-plunge",62,-7,1.06,146,7400)
    c.part("@lake",177,-2,1.24,217,7390,(2794,3302))
    c.part("@lake",510,-5,.83,612,8110,(4365,5105))
    c.body(171,-4,[688,1308,2679],899,-.022)
    c.rush(0,-7,679,165,2369,.43)
    c.make()
    c=Cue("hero3",1027,-17.7,-4.7,.42)
    for t,d in [(0,1.45),(135,1.18)]:
        c.part("step-wood",t,-3,d,118,5820)
        c.part("cloth-rustle",t+15,-7,d,223,7100)
    c.part("@counter",102,-5,1.,1265,9320,(4008,4310))
    c.part("coin-cup",256,-4,.9,334,7940,(55,362))
    c.part("coins-floor",315,-8,1.11,450,8740)
    c.body(280,-5,[1205,2669,3812],590,.003)
    c.make()


def keepers():
    # The sound mark belongs to a specific guardian. Phase two uses the
    # same mark, paced against the curtain rather than another signature.
    def begin(n,length):
        return Cue("headhit"+str(n) if n!=15 else "leviathan",length,-16.65,-4,.44)
    c=begin(11,1732)
    c.part("@foundry",3,0,1.,61,6860,(192,2240))
    c.part("metal-drop",2,-8,.68,624,6880,(79,407))
    c.part("chain-rattle",88,-8,.84,610,9200,(110,487))
    c.body(62,-11,[258,527,1074],1432,.01)
    c.make()
    c=begin(100,1540)
    c.part("@foundry",0,-2,.76,68,4820,(204,1860))
    c.part("coins-floor",21,-4,.72,390,6670)
    c.part("coin-cup",126,-5,.65,552,8100)
    c.part("~headhit100",39,-8,1.05,125,4520)
    c.part("heavy_drop-floor",174,-6,1.04,80,3700)
    c.make()
    c=begin(101,1320)
    c.part("@deck",0,-1,.80,118,5500,(5025,6122))
    c.part("whoosh-plank",13,-3,.72,67,3750)
    c.part("@foundry",232,-4,1.2,230,7030,(2837,3870))
    c.part("~headhit101",164,-6,.96,108,4140)
    c.make()
    c=begin(12,1610)
    c.part("@sky",0,-1,1.1,92,8400,(304,887))
    c.part("cloth-rustle",22,-7,1.,230,8410)
    c.part("@sky",228,-5,.81,510,5120,(2003,3232))
    c.part("@blade",157,-8,.76,1160,8010,(337,620))
    c.body(3,-6,[103,222,689],390,.30)
    c.make()
    c=begin(102,1377)
    c.part("@furnace",0,-1,.91,98,8220,(4935,5861))
    c.part("@sky",76,-7,1.07,343,5260,(2011,2866))
    c.part("@sky",111,-5,.96,168,7320,(4300,5050))
    c.part("thunder-crack",113,-5,1.39,75,4830,(185,1132))
    c.make()
    c=begin(103,1110)
    c.part("@sky",4,-3,1.39,142,7930,(4309,5180))
    c.part("scissors-snip",36,-2,.73,610,8620)
    c.part("paper-rip",119,-4,1.23,531,9400)
    c.part("@blade",327,-5,.96,621,9530,(4677,5280))
    c.part("cloth-flag",268,-7,1.41,157,4120)
    c.make()
    c=begin(13,1239)
    c.part("~headhit13",0,-2,.91,214,7390,(91,1043))
    c.part("tock-wood",1,-2,.61,224,4600)
    c.part("@foundry",139,-5,1.,80,7300,(4785,5693))
    c.part("whoosh-rope",31,-6,.65,255,7490)
    c.body(193,-9,[424,863,1321],442,.18)
    c.make()
    c=begin(104,1204)
    c.part("glass-knock",0,-3,.79,209,6300,(12,245))
    c.part("glass-knock",126,-4,.95,195,6380,(12,223))
    c.part("~headhit104",0,-7,.94,174,7200,(93,956))
    c.part("whoosh-rope",318,-5,.8,155,6630)
    c.part("lock-latch",479,-3,.78,233,8100)
    c.body(147,-8,[275,836,1253],543,.1)
    c.make()
    c=begin(105,1192)
    c.part("cloth-tear",0,-2,.81,470,9100)
    c.part("~headhit105",5,-6,.68,440,5500,(110,937))
    c.part("nail-drop",126,-5,.84,872,10000)
    c.part("whoosh-rope",244,-3,.73,110,8920,(121,683))
    c.part("@foundry",390,-7,.97,158,5320,(4810,5126))
    c.make()
    c=begin(14,1454)
    c.part("@foundry",0,-2,.80,81,7330,(2845,3984))
    c.part("~headhit14",43,-5,1.,66,4120,(52,1320))
    c.part("ratchet-wrench",149,-6,.91,270,7530)
    c.part("@deck",285,-6,.78,100,4420,(3468,4297))
    c.make()
    c=begin(106,1465)
    c.part("ice-cubes",2,-5,1.47,780,8500)
    c.part("glass-clink",0,-5,.55,351,6050)
    c.part("~headhit106",11,-3,1.12,130,4170,(21,1060))
    c.part("metal-drop",180,-7,.59,198,5010)
    c.rush(8,-5,940,1105,7140,.20)
    c.make()
    c=begin(107,1051)
    c.part("stamp-press",0,-4,.72,146,7370)
    c.part("~headhit107",0,-4,.72,91,4650,(24,787))
    c.part("hammer-drop",19,-4,.72,210,7220)
    c.part("@foundry",96,-5,.96,251,5720,(2827,3744))
    c.body(2,-5,[111,271,408],255,.22)
    c.make()
    c=begin(15,2200)
    c.part("~leviathan",0,-1,1.,53,6790,(28,2228),tail=310)
    c.part("splash-plunge",0,-6,.64,194,7100)
    c.part("@deck",12,-7,.68,113,5200,(5077,6100))
    c.make()
    c=begin(108,1370)
    c.part("break-crate",1,-4,.69,128,9710)
    c.part("@deck",0,-3,.69,113,5500,(5022,5988))
    c.part("~headhit108",77,-4,.83,98,4300,(75,1148))
    c.part("step-floorboard",135,-5,.60,78,4230)
    c.part("chain-rattle",293,-6,.67,260,7100,(144,647))
    c.make()
    c=begin(109,1587)
    c.part("~headhit109",0,-2,.88,174,4980,(25,1421))
    c.part("@lake",2,-4,1.,111,5100,(2826,3221))
    c.part("@lake",351,-9,.69,290,8700,(4313,5028))
    c.rush(0,-9,1015,290,2910,.49)
    c.make()
    c=begin(16,1922)
    c.part("@furnace",0,-1,1.12,68,5900,(490,2743))
    c.part("@deck",2,-4,.83,114,7100,(5017,6000))
    c.part("~headhit16",107,-6,1.,54,4600)
    c.body(8,-5,[87,178,327],450,.55)
    c.make()
    c=begin(110,1653)
    c.part("ice-crack",0,-1,.63,155,8800,(308,822))
    c.part("~headhit110",49,-6,1.,162,7120)
    c.part("@furnace",80,-6,1.33,71,3580,(701,2845))
    c.part("glass-break",348,-9,.82,517,6500)
    c.make()
    c=begin(111,1680)
    c.part("@furnace",5,-1,.75,128,7410,(4960,6050))
    c.part("~headhit111",120,-7,.78,110,4390,(76,1242))
    c.part("thunder-crack",122,-6,1.19,103,4610,(103,1300))
    c.part("match-strike",10,-5,.8,588,7810)
    c.make()

    # A heavy carved seal pressing the counter, a short pull of paper,
    # and the resonance returning up through the metal base.
    c=begin(112,1554)
    c.part("stamp-press",0,-1,.55,88,7200)
    c.part("book-shut",1,-3,.64,65,4600)
    c.part("impact-slam",2,-5,.74,73,1660)
    c.part("@foundry",9,-7,.85,445,4600,(186,1920))
    c.part("@counter",24,-6,.74,146,8020,(2967,3174))
    c.part("slide-paper",198,-8,.64,305,6800,(80,426))
    c.body(3,-4,[84,173,362,515],741,.18)
    c.body(6,-6,[217,462,674,1091],1530,.002)
    c.rush(3,-8,773,125,1440,.06)
    c.make()


def falls():
    # All six share a quiet impact through the deck. The tail belongs
    # to the landing material. A single channel carries the entire fall.
    def landing(name,length,weight):
        c=Cue(name,length,-15.8,-4,.45)
        c.part("land-heavy",1,-4,weight,60,2200)
        c.part("@deck",0,-5,weight,92,4370,(3203,3710))
        c.body(4,-6,[102*weight,185*weight,320*weight],255,.17)
        return c
    c=landing("bronze",697,.92)
    c.part("metal-drop",1,-5,.53,410,8900,(81,375))
    c.part("@foundry",6,-6,.97,157,6350,(205,878))
    c.body(1,-4,[264,570,863,1663],686,.03)
    c.make()
    c=landing("plume",555,1.13)
    c.part("@sky",6,-1,1.1,110,8710,(269,857))
    c.part("swipe-cloth",41,-6,.84,284,8150)
    c.part("cloth-rustle",145,-7,1.15,710,8360)
    c.rush(7,-4,411,320,4850,.16)
    c.make()
    c=landing("mask",484,1.18)
    c.part("hit-wood",0,-2,1.07,133,7510)
    c.part("tock-wood",64,-4,.93,330,7540)
    c.part("tick-wood",174,-7,.64,244,7020)
    c.part("tick-wood",238,-11,.87,322,7480)
    c.part("cloth-rustle",100,-10,.79,625,7410)
    c.body(44,-6,[487,1120,1681],194,.026)
    c.make()
    c=landing("escapement",676,.76)
    c.part("hammer-drop",0,-4,.82,327,7000)
    c.part("@foundry",23,-3,.96,157,7350,(2845,3427))
    c.part("ratchet-wrench",60,-7,.84,553,8130)
    c.part("chain-rattle",193,-8,.71,572,8110,(112,423))
    c.body(4,-5,[136,343,664],570,.054)
    c.make()
    c=landing("breaker",777,.72)
    c.part("@deck",3,-3,.83,95,6810,(5007,5912))
    c.part("splash-plunge",43,-2,.81,210,6110,(100,564))
    c.part("step-floorboard",56,-6,.58,100,7100)
    c.rush(17,-6,708,170,2140,.16)
    c.body(6,-5,[78,133,231],574,.32)
    c.make()
    c=landing("scales",692,.82)
    c.part("break-rock",3,-4,.85,101,7400)
    c.part("@furnace",26,-5,1.08,128,5130,(489,1181))
    c.part("chain-rattle",23,-5,.8,376,8820,(196,707))
    c.part("ice-crack",58,-8,.69,511,7300,(318,632))
    c.body(10,-4,[91,148,301],536,.34)
    c.make()


def punctuation():
    c=Cue("fracture",316,-18.1,-4.8,.30)
    c.part("ice-crack",1,-4,.97,364,6570,(300,559))
    c.part("twigs-snap",12,-6,.91,194,6460)
    c.part("leather-grab",21,-9,.83,150,5500)
    c.body(3,-5,[345,667,1278],235,.46)
    c.make()
    c=Cue("wane",351,-18.,-4.8,.39)
    c.part("whoosh-rope",1,-3,.68,219,5770,(153,383))
    c.part("leather-grab",5,-6,.79,210,7260)
    c.body(6,-5,[207,407,833],308,.62)
    c.rush(14,-9,314,439,2580,.34)
    c.make()
    c=Cue("fan",266,-18.8,-4.7,.21)
    c.part("@sky",3,-2,1.48,154,7840,(296,733))
    c.part("swipe-cloth",0,-6,1.27,486,8700)
    c.rush(8,-5,225,279,4610,.31)
    c.make()
    c=Cue("clapper",230,-17.5,-4.8,.35)
    c.part("lock-latch",0,-4,.67,80,3910)
    c.part("@foundry",2,-5,1.18,199,6730,(4862,5135))
    c.part("step-floorboard",4,-5,1.18,85,3000,(24,204))
    c.body(2,-8,[319,771,1442],192)
    c.make()
    c=Cue("tear",331,-18.4,-4.7,.28)
    c.part("paper-rip",1,-2,1.04,474,8230)
    c.part("paper-tear",18,-5,.96,383,6770)
    c.part("tick-wood",154,-9,.81,256,4000)
    c.make()
    c=Cue("gust",185,-18.1,-4.7,.29)
    c.part("whoosh-pipe",0,-2,1.39,180,6800,(138,390))
    c.part("cloth-rustle",9,-5,1.72,432,6940)
    c.rush(1,-4,154,440,3240,.29)
    c.make()
    c=Cue("sparkle",190,-20.8,-5,.25)
    c.part("coin-cup",0,-5,1.20,550,9000,(54,193))
    c.part("tick-wood",2,-6,.79,350,4800)
    c.body(3,-6,[1074,2013,2995],176,.009)
    c.make()


def verify(folder, names):
    for name in names:
        x,sr=sf.read(folder/(name+'.ogg'),always_2d=True)
        if sr!=RATE or x.shape[1]!=1 or not len(x) or not np.isfinite(x).all():
            raise ValueError("Incorrect playback format for "+name)
        s=stats(x[:,0])
        if not (-27 < s['short'] < -11 and s['tp'] < -1 and s['tail'] < -42 and s['onset']<=90):
            raise ValueError((name,s))
        LEVELS[name]=s


def write_reports():
    blocks={}
    for name,r in LEVELS.items():
        blocks[name]={**r,'hash':hashlib.sha256((OUT/(name+'.ogg')).read_bytes()).hexdigest(),
                      'used':list(dict.fromkeys(INPUTS[name]))}
    (BASE/'measurements.json').write_text(json.dumps(blocks,indent=2,sort_keys=True),'utf8')
    (BASE/'sources.json').write_text(json.dumps(DESIGNS,indent=1,sort_keys=True),'utf8')
    marks=['extends RefCounted','## 起音按成品 Ogg 再解码复查。保留发声前的空气，不延后命中。','const START={']
    values=[f'"{name}":{r["onset"]}' for name,r in sorted(LEVELS.items())]+['"victory":138']
    for i in range(0,len(values),6):
        marks.append('\t'+','.join(values[i:i+6])+',')
    marks+=['}','']
    (BASE/'foley_onsets.gd').write_text('\n'.join(marks),'utf8',newline='\n')


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--render',action='store_true',help='Render to .work/echo080/candidates, never replace production files.')
    ap.add_argument('--check',action='store_true',help='Check packaged effects without private inputs or Earshot.')
    args=ap.parse_args()
    if args.render:
        TAKE.mkdir(exist_ok=True,parents=True)
        OUT.mkdir(exist_ok=True,parents=True)
        table()
        contact()
        world()
        signatures()
        keepers()
        falls()
        punctuation()
        write_reports()
        verify(OUT,list(LEVELS))
        print('Earshot designs',len({a[0] for a in DESIGNS.values()}),'renders',len(DESIGNS))
    elif args.check:
        text=(ROOT/'game/scripts/foley_onsets.gd').read_text('utf8')
        onset={k:int(t) for k,t in re.findall(r'"(\w+)":(\d+)',text) if k!='victory'}
        if len(onset)<80:raise ValueError('Incomplete foley manifest')
        verify(SRC,list(onset))
        for k,r in LEVELS.items():
            if abs(onset[k]-r['onset'])>2:raise ValueError('Timing changed for '+k)
    else:
        ap.error('Pass --check or --render')
    data=list(LEVELS.values())
    print('Verified',len(data),'cues. Loudest true peak',max(s['tp'] for s in data),
          'dBTP, highest 10 ms tail',max(s['tail'] for s in data),'dBFS')
