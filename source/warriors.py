"""Joint-local costumes in metres. See actor.gd for pivots."""
random.seed(742)
clothblack=mat("Coal","14151b")
flax=mat("Cloth","3e4047")
bronzed=mat("Verdigris","78624b",.69,.38)
steel=mat("Gunmetal","4b4e52",.62,.34)
patina=mat("Copper","ac8957",.55,.36)
flesh=mat("Skin","ac7861")
blood=mat("Brocade","641923")
shadow=mat("Hollow","0d0b0b")
hair=mat("Silk","121015",.19,.53)
def line(points,w,m):
    for a,b in zip(points,points[1:]):tube(a,b,w,m,6)
def stud(p,rad,m=patina):
    x,y,z=p
    tube((x,y-rad*.62,z),(x,y+rad*.62,z),rad,m,8,rad*.77)
def plate(a,b,y,h,w,d,rim=True):
    # flared lamellar plate, gilt perimeter and paired fasteners
    def point(u,v,depth=0):
        t=a+u*w
        rad=b+v*d+depth
        return (rad*cos(t)-v*d*.23,y-v*h+.017*u*u,rad*sin(t)*1.12)
    outer=[point(u,v) for v in (0,1) for u in (-1,0,1)]
    inner=[point(u,v,-.018) for v in (0,1) for u in (-1,0,1)]
    geo(outer+inner,[(0,1,4,3),(1,2,5,4),(6,7,10,9),(7,8,11,10),(0,3,9,6),(2,5,11,8),
         (0,1,7,6),(1,2,8,7),(3,4,10,9),(4,5,11,10)],random.choice([steel,iron,iron]))
    line(outer[3:],.005,patina if rim else bronzed)
    for s in (-1,1):stud(point(s*.54,.64,.003),.008 if rim else .006)
for heavy in [False,True]:
    pre='Warden' if heavy else 'Shade'
    base=clothblack if heavy else robe
    cloth([(-.1,.131,.169),(.07,.12,.155),(.31,.161,.229),(.417,.14,.225),(.5,.073,.092)],base,48,.07)
    cloth([(-.21,.196,.224,-.041),(-.071,.154,.188),(.066,.128,.161)],wine if heavy else ink,56,.085)
    for j in range(48):
        a=tau*j/48
        length=r(.43,.61) if heavy else r(.33,.49)
        if not heavy:length-=cos(a)*.114
        def hem(v,u):
            t=a+.075*u
            f=(.17+v*(.279 if heavy else .162))*(1+.05*sin(13*t+v))
            return (f*cos(t)-v*v*.129,-v*(length+.043*u),1.12*f*sin(t))
        p=[hem(v,u) for v in (0,.49,1) for u in (-1,1)]
        geo(p+[V(q)+V((.005,0,.005)) for q in p],[(0,1,3,2),(2,3,5,4),(6,7,9,8),(8,9,11,10),(4,5,11,10),(0,2,8,6),(2,4,10,8),(1,3,9,7),(3,5,11,9),(0,1,7,6)],
            random.choice([wine,blood,ink]) if heavy else random.choice([clothblack,ink,flax,robe]))
    if heavy:
        for j in range(5):
            for i in range(16):plate(tau*i/16,.142+.013*j,.177+.066*j,.104,.19,.032,j==4)
        for j in range(4):
            for i in range(16):plate(tau*i/16,.178+.061*j,-.019-.077*j,.122,.185,.085,j==3)
        for s in [-1,1]:
            for j in range(4):
                z=s*(.167+j*.014)
                tube((-.153,.378-j*.039,z),(.159,.373-j*.046,z),.026,bronzed,7,.019)
    else:
        for s in (-1,1):
            tube((.083,.479,s*.141),(.147,.161,-s*.112),.043,flax,9,.023)
            line([(.098,.471,s*.164),(.168,.327,0),(.137,.148,-s*.131)],.012,leather)
            for j in range(3):
                tube((-.1,.48-j*.018,s*.134),(.132,.512-j*.039,s*.054),.038,wine if j==1 else scarf,12)
        for i in range(8):
            band(.054+.009*i,.141+r(-.002,.009),.173,.013,ink if i%3 else wine)
    for y,x,z,h,m in [(.013,.157,.197,.092,leather),(.052,.159,.199,.01,bronzed),(-.026,.166,.208,.009,bronzed),(.498,.14,.151,.079,iron if heavy else wine)]:
        band(y,x,z,h,m)
    for i in range(16):
        a=tau*i/16
        stud((.159*cos(a),.013,.201*sin(a)),.014)
    tube((.151,.014,0),(.181,.014,0),.061,patina,12)
    tube((.18,.014,0),(.19,.014,0),.043,iron,8)
    finish(pre+"Body")
    if not heavy:
        cloth([(-.05,.071,.061,.021),(.045,.108,.09,.018),(.125,.111,.10),(.19,.09,.08)],flesh)
        cloth([(-.053,.084,.079,.018),(-.011,.108,.095,.02),(.061,.124,.102,.012)],clothblack,36,.023)
        for side in (-1,1):
            tube((.13,.084,.019*side),(.088,.106,.085*side),.01,hair)
            tube((.121,.076,.031*side),(.104,.084,.062*side),.004,ash)
            tube((-.141,.145,side*.132),(.045,-.078,side*.058),.005,leather)
            for i in range(15):
                tube((-.035,.124,side*.084),(-r(.08,.16),r(-.19,.01),side*r(.07,.109)),.017,hair,6,.002)
        # Douli: slightly concave reed panels over a stitched black rim.
        cloth([(.131,.443,.443),(.151,.444,.444),(.192,.316,.316),(.315,.093,.093),(.336,.054,.054)],straw,96,.006)
        for j in range(32):
            a=.445-.012*j
            ring(0,.148+(.445-a)*.36+max(0,.32-a)*.18,0,a,.004,leather if j%3 else bronzed,n=64)
        for j in range(48):
            a=j*tau/48
            line([(d*cos(a),y,d*sin(a)) for d,y in ((.444,.152),(.316,.198),(.053,.339))],.004,bronzed if j%4 else ash)
        ring(0,.14,0,.446,.012,clothblack,n=96)
        band(.33,.07,.07,.022,ink)
        ring(0,.343,0,.056,.007,bronzed)
        tube((-.084,.034,0),(-.214,.069,0),.069,hair,14,.048)
        tube((-.176,.055,0),(-.213,.069,0),.056,blood)
        for i in range(25):
            a=r(-.043,.043)
            q=(-.208,.066,a)
            for j in range(7):
                f=(j+1)/7
                p=(-.211-.49*f+r(-.015,.015),.065+.057*sin(6*f)-f*f*r(.16,.221),a+.04*f)
                tube(q,p,.015*(1-f*.65),hair,5,.014*(1-f*.88))
                q=p
    else:
        cloth([(-.047,.117,.108),(.095,.143,.138),(.205,.121,.124),(.243,.052,.051)],iron)
        cloth([(.205,.055,.055),(.352,.07,.059,-.025)],bronzed,12)
        band(.345,.079,.069,.012,patina)
        for j in range(3):band(.149+j*.017,.156-j*.009,.151-j*.009,.014,patina if j==0 else steel)
        # Sculpted gilded mask, hollow eyes, fangs and hanging cheek plates.
        cloth([(-.066,.062,.059,.074),(.0,.071,.083,.08),(.067,.067,.116,.079),(.135,.051,.099,.084)],bronzed,32)
        tube((.148,.114,0),(.192,.018,0),.014,patina,7,.032)
        for s in (-1,1):
            tube((.165,.082,.022*s),(.123,.1,.091*s),.026,shadow,10)
            tube((.168,.069,.021*s),(.159,.085,.067*s),.005,orange)
            line([(.17,.098,.012*s),(.165,.127,.069*s),(.101,.141,.126*s)],.017,patina)
            line([(.171,.012,.027*s),(.144,.052,.102*s),(.098,.084,.113*s)],.021,patina)
            tube((.148,-.011,.042*s),(.164,-.063,.032*s),.012,patina,7,.001)
            for j in range(4):
                tube((.062,.125-j*.046,s*.125),(-.133-j*.016,.088-j*.054,s*.137),.033,iron,8,.047)
                tube((.06,.112-j*.046,s*.154),(-.133-j*.016,.067-j*.054,s*.181),.005,bronzed)
        for i in range(19):
            q=(-.064,.26,0)
            l=r(.39,.67)
            for j in range(10):
                t=(j+1)/10
                p=(-.061-t*l,.27+.061*sin(5*t)-t*t*.152+r(-.01,.01),r(-.03,.03))
                tube(q,p,.015,wine if i%2 else scarf,5,.014*(1-t*.91))
                q=p
    finish(pre+"Head")
    for part,length,width in [('Arm',.324,.081),('Wrist',.342,.064),('Thigh',.445,.104),('Shin',.422,.073)]:
        w=width*(1.122 if heavy else 1.)
        profile=[]
        for j in range(23):
            t=j/22
            d=w*(.72+.46*sin(t*pi)+.086*sin(41*t)+.28*math.exp(-((t-.79)*12)**2))
            profile.append((.054-t*(length+.086),d,d))
        cloth(profile,base if part!='Thigh' else (clothblack if heavy else flax),40,.08)
        if heavy and part=="Arm":
            for i in range(4):
                y=-i*.061
                b=.175-i*.014
                cloth([(y-.065,b,b),(y-.014,b*.94,b*.94),(y+.061,.095,.096),(y+.106,.06,.06)],steel if i==0 else iron,32)
                band(y-.058,b+.002,b+.002,.011,patina)
                for j in range(14):
                    a=tau*j/14
                    stud((b*cos(a),y-.03,b*sin(a)),.008)
        if part in ["Wrist","Shin"]:
            for j in range(7):
                y=-length*(.23+.094*j)
                d=w*(1.36-.047*j)
                cloth([(y-.027,d,d),(y+.021,d+.009,d+.009)],iron if heavy else leather if j in [0,5] else clothblack)
                band(y+.021,d+.009,d+.009,.006,bronzed if j%3 or heavy else flax)
            if part=="Shin":
                cloth([(-.136,w*1.26,w*1.22,.019),(-.031,w*1.43,w*1.36,.032),(.048,w*1.13,w*1.18,.014)],steel if heavy else ink)
        if part=="Wrist":
            cloth([(-.389,.041,.039),(-.352,.061,.053),(-.315,.054,.054),(-.271,.043,.048)],leather)
            for j in range(4):
                tube((.036,-.341,(j-1.5)*.024),(.015,-.395,(j-1.5)*.024),.015,ink,7,.011)
            tube((.037,-.317,.039),(.04,-.361,-.024),.022,bronzed if heavy else leather,7,.012)
        finish(pre+part)
    cloth([(-.099,.144,.068,.057),(-.067,.153,.074,.057),(-.033,.144,.069,.056),(.032,.082,.066,.009),(.117,.069,.067)],ink)
    cloth([(-.098,.147,.069,.057),(-.079,.151,.072,.057)],leather)
    for j in range(4):band(.016+j*.022,.095-.005*j,.078,.015,iron if heavy else clothblack)
    finish(pre+"Boot")
# Boss plume
for j in range(24):
    q=(0,.33,0)
    h=r(.13,.238)
    for i in range(9):
        t=(i+1)/9
        p=(-.46*t,.34+h*sin(t*2.97),r(-.022,.022))
        tube(q,p,.013,wine if j%2 else scarf,6,.011*(1-.94*t))
        q=p
finish("Crest")
# Single continuous bevels on both blades
tube((-.216,0,0),(.076,0,0),.024,leather,10)
for i in range(12):tube((-.215+i*.023,0,0),(-.205+i*.023,0,0),.026,ink if i%4 else bronzed)
tube((.067,0,0),(.102,0,0),.079,bronzed,14,.073,.43)
for i in range(30):
    def cross(t):
        x=.1+t*.805
        y=.064*t**4
        w=.033*(1.-.29*t)*min(1,(1-t)*8)
        return [(x,y+w,0),(x,y,.013),(x,y-w,0),(x,y,-.013)]
    p=cross(i/30)+cross((i+1)/30)
    for j in range(4):
        k=(j+1)%4
        geo([p[j],p[k],p[k+4],p[j+4]],[(0,1,2,3),(3,2,1,0)],edge if j in [1,2] else blade)
finish("Hook")
