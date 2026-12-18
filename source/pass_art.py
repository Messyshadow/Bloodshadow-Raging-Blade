"""Mesh additions for the mountain pass. Uses the generator context in model.py."""
random.seed(207)
bark=mat("Charred","1c191c")
cinder=mat("Pine","20242a")
lacquer=mat("Sunless","331622")
felt=mat("Hood","20212a")
stitch=mat("Border","5c4b43",.36)
ruby=mat("Maple","862222")
leaf=mat("Rust","531825")
paper=mat("Wax","ff8536",.08,.48,2.2)
offwhite=mat("PaperStrip","ad9377")
distant=mat("Distant","151923")

# A curved, layered roof with ridges and corner finials.
def roof_layer(y,radius,m):
    def point(a,t):
        ca,sa=cos(a),sin(a)
        edge=max(abs(ca),abs(sa))
        radial=radius*(1.-.79*t)/edge
        h=y+radius*(.48*t*t+.21*(sin(2*a)**10)*(1.-t))
        return V((ca*radial,h,sa*radial))
    for i in range(80):
        a=tau*i/80;b=tau*(i+1)/80
        for k in range(4):
            p,q=point(a,k/4),point(b,k/4)
            u,v=point(a,(k+1)/4),point(b,(k+1)/4)
            thick=V((0,.085*radius,0))
            geo([p,q,v,u,p-thick,q-thick,v-thick,u-thick],
                [(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m)
            if i%20==10:
                tube(p,u,.044*radius,m,7)
                if k==0:
                    end=p+V((.135*p.x,.283*radius,.135*p.z))
                    tube(p,end,.054*radius,m,8,.006)
        if i%4==0:
            p=point(a,0)
            tube(p,p+V((0,-.175*radius,0)),radius*.015,bronze,5)
box((0,-3,0),(2.31,7,2.31),distant)
for j in range(6):
    y=1.4*j;rad=2.13-.202*j
    box((0,y,0),(rad*1.02,1.6,rad*1.02),distant)
    for k in range(9):
        x=(k-4)*.102*rad
        if r(0,1)<.31:box((x,y,.53*rad),(.046*rad,.362,.049),win)
    roof_layer(y+.35,rad,distant)
tube((0,7,0),(0,9.91,0),.105,distant,8,.009)
for j in range(7):band(8.12+j*.163,.242-.023*j,.242-.023*j,.081,distant)
finish('Pagoda')

def twig(p,angle,size,w,depth,zdrift):
    q=p
    for i in range(3):
        angle+=r(-.24,.24)
        tip=q+V((cos(angle)*size/3,sin(angle)*size/3,zdrift*size/3))
        tube(q,tip,w*(1-i*.12),bark,8,w*(.93-i*.134))
        if i==1 and depth>0:
            twig(tip,angle+r(.54,1.24)*random.choice([-1,1]),size*.52,w*.52,depth-1,r(-.58,.58))
        q=tip
    if depth>0:
        for s in [-1,1]:
            twig(q,angle+s*r(.22,.82),size*r(.55,.82),w*r(.45,.71),depth-1,r(-.59,.59))
    elif r(0,1)>.34:
        for _ in range(24):
            a=r(-1.55,1.55)
            origin=q+V((r(-.16,.16),r(-.13,.13),r(-.11,.11)))
            d=V((cos(a),sin(a),r(-.5,.5)))*r(.036,.138)
            n=V((-sin(a),cos(a),.21))*.018
            geo([origin-d,origin+n,origin+d,origin-n,origin+V((0,0,.018))],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(3,2,1,0)],random.choice([cinder,cinder,bark]))
trunk=[(0,-2,0),(-.16,.54,.12),(.18,1.61,-.1),(-.14,2.6,0),(.17,3.11,0),(.34,4.5,-.17)]
for i in range(5):
    tube(trunk[i],trunk[i+1],.44-i*.072,bark,13,.39-i*.071)
for i,a in enumerate((.27,2.95,.9,2.28,1.18)):
    twig(V(trunk[min(i+2,5)]),a,1.79-i*.175,.16-i*.021,4,r(-.23,.17))
for j in range(8):
    tube((0,.52,.1),(r(-1.21,1.4),-.22,r(-.5,.5)),.148,bark,8,.02)
finish('Maple')

# Shrine lantern, cracked balustrade, tufts of grass.
for y,w,h in [(.083,.32,.17),(.204,.261,.073),(.79,.235,.12),(.924,.31,.142)]:
    box((0,y,0),(w*2,h,w*2),stone[2])
tube((0,.19,0),(0,.86,0),.185,stone[0],8,.123)
box((0,1.194,0),(.298,.371,.298),paper)
for x in [-.167,.167]:
    for z in [-.167,.167]:box((x,1.21,z),(.057,.44,.057),stone[2])
roof_layer(1.46,.415,stone[2])
tube((0,1.59,0),(0,1.91,0),.1,stone[0],8,.009)
finish("Shrine")
for j in range(3):
    x=j*1.96-1.96
    box((x,.36,0),(.205,.73,.235),stone[3])
    box((x,.716,0),(.285,.099,.304),stone[1])
    tube((x,.755,0),(x,.943,0),.117,stone[0],8,.028)
for y,w in [(.072,.138),(.495,.073)]:box((0,y,0),(4,w,.135),stone[2])
for j in range(7):
    if j!=3:box(((j-3)*.49,.274,0),(.084,.481,.099),stone[0])
finish('Parapet',.012)
for j in range(104):
    x=r(-.72,.72);z=r(-.35,.35);h=r(.06,.42)
    tube((x,0,z),(x+r(.0,.43),h,z+r(-.13,.13)),.018,cinder,4,.001)
finish("Reeds")

# Cloth layers, torn hems and lapped armour trim.
for s in [-1,1]:
    for i in range(12):
        a=.18+i*.224
        x=.156*cos(a)-.037
        z=s*.199*sin(a)
        tail=.22+.29*(1-cos(a))*.5+r(-.05,.055)
        pts=[(x-.072,.02,z),(x+.046,.02,z),(x*1.28+.052-tail*.21,-tail+.045,z*1.45),
            (x*1.3-.087-tail*.27,-tail,z*1.53)]
        geo(pts+[tuple(V(p)+V((0,0,s*.008))) for p in pts],
            [(0,1,2,3),(4,5,6,7),(0,4,7,3),(1,5,6,2),(2,6,7,3),(0,1,5,4)],ink if i%3 else felt)
        tube(pts[2],pts[3],.006,stitch,5)
    for i in range(6):
        tube((-.088,.46,s*.08),(-.245-r(.01,.115),.262+r(-.072,.081),s*r(.085,.25)),.023,ink,6,.006)
    tube((.084,.454,s*.175),(-.163,.173,s*.186),.018,leather)
    for i in range(7):tube((.075-.035*i,.45-.04*i,s*.196),(.066-.035*i,.435-.04*i,s*.199),.009,stitch,6)
finish("Coat")
# Thin plates around the neck and the weather-beaten hat brim.
for j in range(3):
    band(.457-j*.037,.172+j*.013,.22+j*.022,.047,felt)
    band(.439-j*.037,.175+j*.013,.223+j*.022,.008,stitch)
finish("Gorget")
for side in (-1,1):
    for j in range(18):
        a=r(1.17,2.88)
        x=.373*cos(a);z=side*.378*sin(a)
        tube((x,.14,z),(x-.05,r(-.136,.12),z),.0028,leather,4,.0018)
    for j in range(12):
        tube((-.021,.114,side*.10),(-.16-r(.056,.16),r(-.38,-.07),side*r(.02,.106)),.012,ink,6,.001)
finish('Veil')


# Wind eroded rock islands. The crest receives a temple and the right lip spills water.
cliff=mat("Slate","32373b",.065,.67)
for i in range(23):
    a=i*2.4;spread=math.sqrt(i/22)
    x=cos(a)*spread*3.44
    z=sin(a)*spread*2.41
    radius=r(.5,1.4)
    y=-spread*r(.27,1.23)
    points=[];sides=[]
    ridges=[r(.73,1.27) for _ in range(13)]
    for k in range(13):
        for j in range(13):
            radius_j=radius*ridges[j]*(.46 if not k else 1.+k*.027)*r(.87,1.15)
            points.append((x+radius_j*cos(j*tau/13)+k*.083,
                y-k*1.19+r(-.35,.29) if k else y,
                z+radius_j*sin(j*tau/13)))
            v=k*13+j;n=k*13+(j+1)%13
            if k:sides.extend([(v-13,n-13,n),(v-13,n,v)])
    geo(points,sides+[tuple(range(13)),tuple(range(156,169))],cliff)
finish("Crag")
for j in range(65):
    x=(j-32)*.152
    h=.018*x*x
    box((x,h,0),(.143,.087,.8),bark,.036*x)
    for side in [-1,1]:
        if j%4==0:
            tube((x,h-.11,side*.36),(x,h+.65,side*.36),.024,cinder,6)
        for y in [.12,.56]:
            tube((x,h+y,side*.36),(x+.154,h+y+x*.0054,side*.36),.021,bark,6)
    if j%16==0:
        box((x,h-.18,0),(.135,.25,1.07),bark)
        tube((x,h-.18,0),(x,h-r(.5,2.),0),.061,bark,8)
finish('Skywalk')
for j in range(10):
    v=[];f=[]
    for i in range(24):
        a=tau*i/24
        for k in range(6):
            b=tau*k/6
            x=(.066+.017*cos(b))*cos(a)
            z=.017*sin(b)
            v.append((x if j%2 else z,.156*j+(.104+.017*cos(b))*sin(a),z if j%2 else x))
            n=i*6+k;m=i*6+(k+1)%6
            f.append((n,m,(m+6)%144,(n+6)%144))
    geo(v,f,iron)
for j in range(16):
    def hook(t):return (.113*cos(2.1+t*4.7)+.055,-.18+.13*sin(2.1+t*4.7),0)
    tube(hook(j/16),hook((j+1)/16),.028,bronzed,7,.028 if j<14 else .007)
finish('Chain')
for j in range(7):
    x=.1*j-.3
    length=r(2.63,3.22)
    h=.07*sin(j)
    box((x,-length/2,h),(.103,length,.018),wine)
    box((x,-.18,h+.015),(.102,.036,.023),brass)
    for k in range(2):
        tube((x,-length,h),(x+r(-.16,.16),-length-r(.15,.6),h),.023,wine,5,.001)
tube((-.59,0,0),(.59,0,0),.043,bronze)
finish("Pennant")
# White-jade half ring, red knot, and gourd. A folded travelling mantle.
green=mat('Heirloom','82a496',.38,.31)
ring(-.123,-.109,.23,.055,.012,green,True,22)
tube((-.123,.02,.21),(-.123,-.2,.233),.008,scarf)
for i in range(9):
    tube((-.123,-.176,.234),(-.19+r(-.016,.021),r(-.35,-.26),.272),.007,wine if i%2 else scarf,6,.005)
for i in range(14):
    x=-.165-.022*i
    tube((-.076,.479,.192),(-.32-r(.08,.26),.15-i*.033,.115+.064*sin(i)),.036,ink if i%3 else felt,7,.004)
for y,h,w,d in [(.012,.07,.02,.05),(-.047,.059,.049,.025),(-.095,.05,.024,.075),(-.146,.052,.075,.042)]:
    tube((-.197,y,-.17),(-.22,y-h,-.171),w,leather,12,d)
ring(-.211,-.096,-.17,.041,.009,brass)
finish("Pilgrim")
# Moon-edged guandao with ringed shaft
tube((-.989,0,0),(.598,0,0),.03,iron,14)
for i in range(29):
    x=-.94+i*.052
    tube((x,0,0),(x+.015,0,0),.034,bronze if i%5 else brass,12)
tube((-1.14,0,0),(-.975,0,0),.012,brass,8,.067)
for x in (.41,.52,.59):ring(x,.081,0,.065,.011,bronze,True,22)
for j in range(27):
    t=j/26
    x=.52+t*.849
    a=t**2*.27
    h=.34*(t**3)
    w=.045+.144*sin(pi*t)**.61
    box((x,h,0),(.048,w,.044),iron,t*t*.84)
    box((x,h-w*.45,0),(.054,.024,.048),edge,t*t*.84)
    box((x,h+w*.33,0),(.045,.016,.047),bronze,t*t*.84)
    if j%4==1:tube((x,h,-.03),(x,h,.031),.018,brass,8)
for j in range(8):
    tube((.54,.0,.02),(.28+r(-.065,.057),r(-.32,-.12),r(.0,.076)),.016,wine if j%2==0 else scarf,5,.004)
finish("Glaive")

# Mossy edge fragments and trailing runners along the cut stone
moss=mat("Moss","34392a")
for j in range(77):
    x=r(-1.96,1.96);z=r(-.18,.17)
    w=r(.026,.162)
    tube((x,-.122,z),(x,w*.59,z+.032),w,random.choice(stone+[moss]),6,w*.63)
    if j%4:continue
    p=V((x,.04,z))
    for k in range(random.randint(6,24)):
        q=p+V((r(-.068,.059),r(-.085,.006),r(.012,.064) if p.z<.27 else r(-.014,.013)))
        tube(p,q,.009,moss,5)
        tip=q+V((r(-.098,.098),r(-.09,.06),r(-.05,.07)))
        v=V((.033,.021,.012))
        geo([p,(p+tip)*.5+v,tip,(p+tip)*.5-v],[(0,1,2,3),(3,2,1,0)],moss)
        p=q
finish("Ivy")
# Palace with lantern-lit narrow pierced windows and stepped curved roofs.
for j in range(3):
    y=1.04*j
    w=1.97-.34*j
    box((0,y,0),(1.46*w,1.17,1.37*w),distant)
    for i in range(-9,10):
        if random.random()<.61:
            box((i*.074*w,y,.688*w),(.031*w,r(.089,.24),.04),paper if i%7==0 else win)
    box((0,y-.281,0),(1.76*w,.112,1.67*w),bark)
    roof_layer(y+.37,w,distant)
finish("Keep")
# Lantern vault with a recessed arch for each four-metre bay
for j in range(11):
    for i in range(6):
        box(((i-2.5)*.663,-.12+j*.382,-1.08),(.657,.374,.32),random.choice(stone))
for s in [-1,1]:
    for j in range(6):
        box((s*1.787,.157+j*.34,0),(.395,.334,.621),stone[j%4])
    for j in range(13):
        a=(j+.5)*pi/26.
        box((s*1.78*cos(a),1.96+1.78*sin(a),0),(.407,.209,.653),stone[j%5],s*a)
        box((s*1.58*cos(a),1.96+1.58*sin(a),.352),(.091,.192,.093),bronzed,s*a)
finish('Vault',.009)
for j in range(11):
    box(((j-5)*.092,.008,0),(.088,.019,.83),wood)
for z in (-.31,.31):box((0,.024,z),(1.04,.018,.081),iron)
ring(0,.035,.175,.081,.014,patina)
finish('Hatch')
