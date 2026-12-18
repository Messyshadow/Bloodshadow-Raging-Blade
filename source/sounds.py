"""Render original mono sample layers for the demo using only Python's standard library."""
import wave,random,struct,math,os
from math import sin,cos,pi,exp,tau
random.seed(33)
rate=32000
def sound(name,duration):
    values=[]
    low=high=mid=0
    for i in range(int(duration*rate)):
        t=i/rate
        u=t/duration
        noise=random.uniform(-1,1)
        low+=.023*(noise-low)
        mid+=.15*(noise-mid)
        high+=.41*(noise-high)
        hiss=noise-high
        if name=='rain':
            v=(mid*.33+hiss*.052+low*.31+sin(tau*54*t)*.024+sin(tau*81*t)*.018+sin(tau*109*t)*.008)*(1-.2*cos(tau*u*2))
        elif name=='hall':
            beat=t%1.5
            pulse=(sin(tau*56*beat)+sin(tau*83*beat)*.37+low*2)*exp(-beat*6)
            note=[216,324,378,432,486,432,324,243][int(t/1.5)]
            v=.48*pulse+.19*sum(sin(tau*note*beat*k)*exp(-beat*k*2.8)/k for k in (1,2,3,4))+.27*sin(54*t*tau)*sin(t*pi/12)
        elif name in ('slice','evade','heavy'):
            f={'slice':295,'evade':159,'heavy':96}[name]
            v=(low*3+mid*.93+hiss*.17+.11*sin(tau*(f*1.34*t-.62*f*u*t)))*sin(pi*u**.64)**3
        elif name in ('clang','shift','guard','blue','red'):
            f={'clang':1020,'shift':622,'guard':401,'blue':736,'red':202}[name]
            v=sum(sin(tau*(f*k*t+(70 if name in ('blue','red') else 0)*t*t))*exp(-u*4*k**.46)*a for k,a in [(1,.51),(1.506,.24),(2.69,.21),(4.32,.18),(5.27,.14)])
            v+=(mid+noise)*exp(-u*29)
        elif name=='step':
            v=low*4*exp(-u*6)+mid*exp(-u*17)
        else:
            f={'hit':85,'slam':53,'wood':111,'end':41}[name]
            v=sin(tau*f*t*(1.9-.74*u**.21))*exp(-u*6)*.84
            v+=(noise*.39+mid*1.46+low*3.96)*exp(-u*10)
            if name=='wood':v+=high*max(0,sin(t*123))*exp(-u*4)
            else:v+=.27*sin(t*9170)*exp(-u*11)+low*.71*exp(-u*4)
        values.append(v*min(1,i/30,(duration-t)*40))
    peak=max(map(abs,values))
    with wave.open(os.path.join(os.path.dirname(__file__),'../assets/'+name+'.wav'),'wb') as w:
        w.setparams((1,2,rate,0,'NONE',''))
        w.writeframes(b''.join(struct.pack('<h',int(31000*math.tanh(v*1.64/peak))) for v in values))
for key,d in dict(rain=6,hall=12,hit=.36,slam=.61,wood=.49,end=1.06,slice=.29,heavy=.48,evade=.36,clang=1.13,shift=.46,guard=.5,blue=.45,red=.53,step=.14).items():sound(key,d)
