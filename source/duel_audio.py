"""Render original 48 kHz stereo cues. No sample input or external sound banks."""
from pathlib import Path
import wave
import sys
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
    if '--qi-only' in sys.argv and name != 'duel_qi':
        return
    if '--new-only' in sys.argv and not name.startswith('duel_'):
        return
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

# Blue telegraph: tension in the haft, steel pulled along steel, then air.
# The six resonances are struck together, never replayed as a second chime.
# Retain the draw order of the shared seeded renderer for unrelated cues.
def lift_blade():
    grip = (.61*air(114,490)*env(.005,.047,.003)
            +.32*air(570,2630)*env(.009,.022,.002)
            +.12*air(2100,6170)*env(.018,.041,.004))
    modes = [(293,.32,.133),(547,.43,.145),(822,.37,.145),
             (1382,.31,.127),(2038,.16,.116),(3243,.092,.082)]
    offsets = rng.uniform(-4.,4.,len(modes))
    phases = rng.uniform(-pi,pi,len(modes))
    steel = np.zeros_like(t)
    for (hz,gain,decay),offset,phase in zip(modes,offsets,phases):
        # A slight pitch release across the first few milliseconds.
        angle = 2*pi*(hz*t+.00035*hz*(1.-np.exp(-t/.017)))+phase
        steel += gain*(np.sin(angle)+.43*np.sin(angle+2*pi*offset*t))*env(.012,decay,.0025)
    lift = np.clip((t-.024)/.211,0,1)
    rasp = (air(260,960)*(.41-.36*lift)+air(920,2760)*.34+
            air(2830,5390)*.17*lift)*swell(.161,.091)
    return grip + steel + .54*rasp + .18*tone(309+133*lift)*swell(.126,.070)

def falling_edge():
    # The game starts this sound 150 ms before contact. Leave the impact
    # itself to guard, parry, armour or wet stone, depending on the result.
    belly = air(56,228)*swell(.150,.062)+.44*air(226,573)*swell(.122,.063)
    slice_air = (.36*air(623,1530)*swell(.11,.056)
                 +.31*air(1390,3210)*swell(.124,.026)
                 +.14*air(3300,6320)*swell(.131,.016))
    wake = .37*air(90,421)*swell(.185,.058)+.19*air(364,1026)*swell(.149,.026)
    pull = .52*tone(83+128*(1.-np.tanh((t-.114)/.042)))*swell(.132,.056)
    return belly+slice_air+wake+pull

save('blue',lift_blade(),.446)
save('red',.72*thump(.012,86,.175)+.53*air(146,532)*env(.033,.19,.046)+
     .41*ring(.029,211,.148)+.52*thump(.122,78)+.32*rush(.38,.184,233),.823)
save('downcut',falling_edge(),.362,.14)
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

# Short edge contacts are independent of the swing cues (misses stay quiet).
rng = np.random.default_rng(331907)
for i,hz in enumerate((1373, 1671, 1037)):
    bite = .83*crack(.002) + .53*air(750,4050)*env(.003,.036)
    body = (.77+.22*i)*thump(.005,138-24*i,.062+.012*i)
    steel = .42*ring(.005,hz,.084)+.18*ring(.014,hz*.62,.071)
    save('sky_hit'+str(i+1),bite+body+steel,.346+.039*i,.12*(-1)**i)
save('sky_break',1.33*thump(.008,74,.14)+1.06*crack(.001)+.54*crack(.027)+
     .42*air(129,492)*env(.009,.122)+.36*ring(.009,524,.154),.597)

# Steel, silk and broken lamellar fittings. Each weapon's wind-up is triggered
# before contact. The remaining cues only play on actual blade intersections.
rng = np.random.default_rng(35017)

def plates(base,tail):
    v=np.zeros_like(t)
    for i,ratio in enumerate([1.,1.24,1.91,2.83,3.16,4.57,6.2,8.54]):
        onset=.001+.0024*(i%3)
        f=base*ratio
        # Inharmonic pairs drift apart as tension leaves the blade.
        v+=(tone(f+21*np.exp(-t/.008))+.37*tone(f*1.012))*env(onset,tail/(1+i*.2),.00067)/(1+.29*i)
    return v

edge=.69*air(2400,8140)*env(.0004,.007,.00033)+.55*air(470,2920)*env(.006,.016)
save('duel_moon',edge+.68*plates(584,.093)+.47*plates(798,.064)*swell(.039,.026)
     +.90*thump(.004,128,.073)+.26*rush(.052,.034,1406),.386,.21)
save('duel_spin',.95*rush(.048,.041,938)+.47*rush(.121,.045,703)
     +.43*air(95,290)*swell(.083,.055),.31,-.77)
save('duel_crush',1.53*thump(.004,61,.147)+.61*thump(.049,83,.10)+1.11*crack(.0007)
     +.36*plates(326,.174)+.67*air(98,391)*env(.018,.14)+.26*air(711,4830)*env(.078,.063),.735,.18)
save('duel_brace',.57*plates(389,.104)+1.01*thump(.004,109,.069)
     +.69*air(711,3900)*env(.001,.013)+.39*crack(.031),.36)
splinters=np.zeros_like(t)
for at in [.021,.042,.068,.103,.149,.208]:
    f=rng.uniform(950,2830)
    splinters+=(tone(f)+tone(1.43*f)+.84*air(1734,6250))*env(at,.031,.0004)*np.exp(-at*5)
save('duel_break',.96*crack(.0)+.72*plates(534,.138)+.88*thump(.009,95,.131)+.52*splinters,.648,-.24)
save('duel_ambush',.81*thump(.003,94,.086)+.46*plates(643,.089)+.95*crack(.0)
     +.59*air(256,1181)*env(.022,.079,.013)+.43*air(1449,5129)*swell(.084,.034),.412,-.39)
save('duel_spear',rush(.119,.042,1422)+.59*air(170,713)*swell(.105,.072)
     +.22*air(2700,7110)*swell(.136,.039),.38,.57)
# Soft bronze partials and a second higher bead for a full qi cell.
save('duel_qi',.54*ring(0,584,.13)+.29*ring(.048,876,.119)+.1*air(690,2150)*env(.003,.04),.519,.08)
