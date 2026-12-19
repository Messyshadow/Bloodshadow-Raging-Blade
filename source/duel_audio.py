"""Render original 48 kHz stereo cues. No sample input or external sound banks."""
from pathlib import Path
import wave
import numpy as np

R = 48000
OUT = Path(__file__).resolve().parents[1] / 'assets'
rng = np.random.default_rng(14217)
t = np.arange(2*R)/R
pi = np.pi
def env(at, life, rise=.001):
    u = np.maximum(0,t-at)
    return np.exp(-u/life)*(-np.expm1(-u/rise))
def air(lo,hi):
    hz = np.fft.rfftfreq(t.size,1/R)
    s = np.fft.rfft(rng.normal(size=t.size))
    a = np.fft.irfft(s*np.exp(-(hz/hi)**4)*(1-np.exp(-(hz/lo)**4)))
    return a/a.std()
def swell(at,width):
    return np.exp(-((t-at)/width)**2)
def tone(f):
    return np.sin(2*pi*np.cumsum(np.broadcast_to(f,t.shape))/R)
def thump(at,base,life=.105):
    f = base+138*np.exp(-np.maximum(t-at,0)/.019)
    return (tone(f)+.31*tone(f*1.97))*env(at,life,.002)+.32*air(65,214)*env(at,life*.7)
def ring(at,base,life):
    out = np.zeros_like(t)
    for r,a in [(1,1), (1.49,.54), (2.23,.36), (3.79,.25), (4.92,.18), (7.18,.08)]:
        f=base*r
        bell=tone(f)+.29*tone(f+rng.uniform(3,10))
        out += a*bell*env(at,life/r**.58,.0008)
    return out
def crack(at):
    return (.8*air(1200,8200)*env(at,.011)+air(313,1710)*env(at+.004,.024)+
            .47*air(460,4300)*env(at+.024,.013))
def rush(at,width,center):
    # Continuous spectral sweep from cloth noise to a short cutting whistle.
    return (air(92,584)*swell(at+.023,width*1.32)*.82+
            air(590,2270)*swell(at,width)*.55+
            air(2600,7800)*swell(at-.012,width*.48)*.24+
            tone(center*(1.-.47*np.tanh((t-at)/width)))*swell(at,width*.77)*.23)
def save(name,x,duration,pan=0):
    # Scattered stereo stone reflections. Soft limit transients, fade tails.
    tracks=[]
    for side in (-1,1):
        y=x*np.sqrt(1+side*pan*np.tanh((t-.11)/.067))
        for i in range(18):
            offset=int(R*(.021+.012*i+rng.uniform(-.005,.005)))
            y[offset:]+=x[:-offset]*.097*(-1)**i*np.exp(-i*.105)
        tracks.append(y)
    a=np.array(tracks).T[:round(R*duration)]
    a[:32]*=np.linspace(0,1,32)[:,None]
    a[-2400:]*=np.linspace(1,0,2400)[:,None]
    a=.87*np.tanh(a*1.38/np.percentile(abs(a),99.96))
    with wave.open(str(OUT/(name+'.wav')),'wb') as w:
        w.setparams((2,2,R,0,'NONE',''))
        w.writeframes((32767*a).astype('<i2').tobytes())

# Bright double chime precedes the overhead strike. Low rasp for the sweep.
save('blue',.51*crack(.012)+ring(.018,892,.27)+.26*tone(712+481*t)*swell(.083,.054)+.54*ring(.148,1338,.196)+.27*rush(.29,.19,593),.83)
save('red',.72*thump(.012,86,.175)+.53*air(146,532)*env(.033,.19,.046)+
     .41*ring(.029,211,.148)+.52*thump(.122,78)+.32*rush(.38,.184,233),.823)
save('downcut',rush(.168,.068,1369)+.64*rush(.117,.101,363)+.46*thump(.18,87),.493,.24)
save('crosswind',rush(.141,.098,599)+.47*rush(.217,.066,326)+.69*air(60,282)*swell(.188,.124),.574,.56)
save('parry',1.18*crack(.002)+1.48*thump(.004,124,.064)+.92*ring(.006,1286,.308)+
     .53*ring(.019,991,.171)+.21*air(2120,7860)*env(.041,.109),1.014)
save('pass',.55*rush(.063,.047,966)+.24*air(1440,6750)*env(.038,.106,.033)+
     .51*thump(.011,69,.065),.419,-.47)
save('bind_steel',crack(0)+.82*ring(.007,673,.165)+.48*ring(.037,1113,.123)+
     .81*thump(.003,103)+.32*air(550,3790)*swell(.164,.098),.618)
save('unsheathe',.68*ring(.021,821,.28)+.58*rush(.084,.093,709)+.31*crack(.026),.653,.17)
save('finisher_wind',rush(.122,.083,1041)+.55*rush(.169,.05,1472)+.66*air(46,189)*swell(.13,.115),.46,.51)
save('end',1.36*crack(.001)+.86*crack(.046)+1.93*thump(.006,58,.213)+
     .75*thump(.103,87,.148)+.68*ring(.019,422,.319)+.42*ring(.078,1103,.27)+
     .32*air(100,557)*env(.109,.324,.048)+.33*rush(.058,.042,1330),1.622,.21)
save('sheath',.66*air(880,4200)*swell(.061,.04)+crack(.112)+ring(.114,737,.167)+.73*thump(.116,133,.043),.516)

for i in range(3):
    save('air'+str(i+1),rush(.052,.029+.016*i,1198-169*i)+(.11+.2*i)*air(85,419)*swell(.084,.041),.32,(-1)**i*.37)
save('dive',rush(.145,.119,466)+.36*air(197,871)*swell(.222,.14),.51)
save('pound',1.62*thump(.006,53,.174)+crack(.0)+.478*ring(.014,315,.173),.776)
save('spray',air(814,6280)*env(.011,.089,.027)+.42*air(113,667)*env(0,.092,.022),.44,.36)
