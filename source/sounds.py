"""Synthetic rain, resonant metal, cloth and score. No audio inputs.
Run with Blender 4.2 bundled Python or Python 3 + NumPy.
"""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets"
SR = 48000
rng = np.random.default_rng(7619)

def time(seconds):
    return np.arange(round(seconds*SR))/SR

def noise(t, low, high):
    # Shape white noise in the frequency domain, including a high-pass on each layer.
    f=np.fft.rfftfreq(t.size,1/SR)
    a=np.fft.rfft(rng.normal(size=t.size))
    a*=np.exp(-(f/high)**4)*(1.-np.exp(-(f/low)**4))
    x=np.fft.irfft(a,n=t.size)
    return x/max(1e-8,x.std())

def sine(freq,t):
    return np.sin(np.pi*2*freq*t)

def fall(t,decay,rise=.001):
    return np.exp(-t/decay)*(-np.expm1(-t/rise))

def chirp(t,base,drop,decay):
    return sine(1.,base*t+drop*decay*(-np.expm1(-t/decay)))

def delay(x,dt):
    d=int(SR*dt)
    return np.pad(x,(d,0))[:len(x)]

def export(name,x,peak=.88,space=0.,loop=False):
    track=[]
    for side in (0,1):
        v=x.copy()
        if space:
            for i in range(21):
                lag=.016+.009*i+rng.uniform(.001,.011)
                v+=delay(x,lag)*space*np.exp(-i*.152)*(-1 if i%3==0 else 1)
        if not loop:
            v[-960:]*=np.linspace(1.,0.,960)
            v[:15]*=np.linspace(0.,1.,15)
        track.append(v)
    x=np.stack(track,axis=1)
    x=np.tanh(x*1.65/np.max(np.abs(x)))*peak
    with wave.open(str(OUT/(name+".wav")),"wb") as w:
        w.setparams((2,2,SR,0,"NONE",""))
        w.writeframes((x*32764).astype("<i2").tobytes())

def steel(t,f,life):
    return sum(a*sine(f*k,t)*fall(t,life/k**.68,.00065)
               for k,a in [(1,.82),(1.438,.38),(2.154,.43),(2.893,.21),(4.36,.12),(6.523,.068)])

# Dry leather on wet stone: two short contacts, no bass drum or pitched click.
for j,key in enumerate(("step","step_b","step_c","step_d","land")):
    t=time(.23)
    heel=noise(t,105,377+33*j)*fall(t,.018,.004)*.7
    toe=noise(t,300,1130)*fall(t,.026,.01)*.28
    wet=noise(t,1550,4600)*fall(t,.032,.011)*.093
    export(key,heel+delay(toe,.026+.004*j)+delay(wet,.018),.36 if j<4 else .53)

for key,dur,center,low,hi in (("slice",.24,.066,420,6400),("flick",.176,.044,800,8150),
        ("heavy",.45,.135,118,3490),("evade",.39,.126,210,1440),("draw",.54,.074,540,5600)):
    t=time(dur)
    s=t/center
    rush=noise(t,low,hi)*np.exp(-((s-.84)/.59)**2)
    body=noise(t,57,low+135)*np.exp(-((s-1.29)/.71)**2)
    trail=chirp(t,low/2,hi*.31,center*.92)*np.exp(-((s-1.)/.56)**2)
    export(key,.42*rush+body+.16*trail,.76,.076)

for key,base,pitch,weight in (("hit",100,881,.42),("hit_b",117,1195,.51),("slam",61,572,.78),
                              ("end",47,650,1.12),("wood",143,240,.41),("guard",137,539,.49)):
    t=time(weight+.39)
    crush=noise(t,181,1847)*fall(t,.026)*.54
    bite=noise(t,840,8300)*fall(t,.012)*.49
    mass=chirp(t,base,137,.013)*fall(t,weight*.145,.002)*1.33
    echo=noise(t,40,153)*fall(t,weight*.246,.019)*.29
    if key=="wood":
        ring=sum(delay(noise(t,170,2500)*fall(t,.024),u)*.33 for u in (.02,.067,.114,.153))
    else:
        ring=steel(t,pitch,weight*.29)*(.76 if key=="guard" else .31)
    export(key,bite+delay(mass,.008)+delay(crush,.004)+delay(ring,.015)+echo,.96,.137)

for key,f,life in (("clang",1345,.43),("shift",1644,.107),("blue",1113,.19),("red",346,.18)):
    t=time(life*4.4)
    strike=noise(t,770,8100)*fall(t,.018)*.48
    if key in ("blue","red"):
        strike=chirp(t,f*.76,f*.36,.071)*fall(t,.096,.014)
    export(key,steel(t,f,life)+delay(steel(t,f*1.018,life*.54),.006)*.49+strike,.86,.184)

# Cyclic filtered rain, distant drops and a sparse pentatonic soundscape.
t=time(8.)
rain=(noise(t,800,8500)*.14+noise(t,124,1110)*.24+noise(t,44,243)*.28)*(.87+.13*sine(.25,t))
for _ in range(175):
    i=rng.integers(0,len(t)-4000)
    u=t[:3900]
    rain[i:i+3900]+=.31*chirp(u,rng.uniform(600,1600),-390,.009)*fall(u,.013,.001)
export("rain",rain,.64,loop=True)
t=time(24.)
music=(sine(49,t)+.29*sine(73.5,t)+.26*sine(98.125,t))*(.12+.061*sine(.125,t))
music+=.062*noise(t,60,128)
for start,note in [(0,147),(3.57,220.5),(4.03,196),(7.5,130.67),(11,98),(13.92,294),(14.42,261.33),(16,196),(20.5,110.25)]:
    u=time(5.)
    pluck=sum((1/k**1.29)*chirp(u,note*k*(1+.0006*k*k),k*3,.14)*fall(u,1.58/k**.55,.009)
              for k in range(1,11))
    pluck+=.04*noise(u,478,3720)*fall(u,.044)
    for dt,gain in [(0,.49),(.152,.095),(.381,.059),(.69,.032)]:
        music[(np.arange(u.size)+round((start+dt)*SR))%len(t)]+=gain*pluck
export("hall",music,.74,loop=True)

# Guard slide, rotating polearm and a two-stage landing on wet stone.
rng=np.random.default_rng(6312)
t=time(.41)
scrape=.57*noise(t,143,1160)+.21*noise(t,2100,5900)
wet=scrape*np.exp(-((t-.13)/.081)**2)*(.83+.17*sine(19,t))
for _ in range(56):
    u=time(.041)
    drop=chirp(u,rng.uniform(940,3670),-565,.005)*fall(u,.007)
    i=int(SR*rng.uniform(.051,.324))
    wet[i:i+u.size]+=drop*rng.uniform(.031,.16)
export("skid",wet,.54,.054)
t=time(1.41)
spin=np.zeros_like(t)
for peak,power in [(.047,1),(.453,.64),(.876,.48),(1.219,.39)]:
    spin+=power*noise(t,236,1930)*np.exp(-((t-peak)/.061)**2)
spin+=steel(t,768,.189)*.51
export("disarm",spin,.62,.13)
t=time(.83)
clank=steel(t,461,.137)*.62+steel(t,1283,.069)*.52+noise(t,406,3650)*fall(t,.019)
clank+=delay(clank,.112)*.47+delay(clank,.179)*.16
export("iron_drop",clank+chirp(t,69,126,.022)*fall(t,.063)*.9,.85,.129)
