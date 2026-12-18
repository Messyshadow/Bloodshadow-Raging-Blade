"""Blender 4.2: generate the original mesh library in metres. Y is up in the game."""
import bpy,bmesh,random,math,os
from mathutils import Vector as V
from math import sin,cos,pi,tau
random.seed(42)
r=random.uniform
bpy.ops.wm.read_factory_settings(use_empty=True)
palette={}
def mat(n,h,m=0,rough=.7,em=0):
    a=bpy.data.materials.new(n)
    a.use_nodes=True
    p=a.node_tree.nodes.get('Principled BSDF')
    c=tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
    p.inputs['Base Color'].default_value=c
    p.inputs['Metallic'].default_value=m
    p.inputs['Roughness'].default_value=rough
    if em:
        p.inputs['Emission Color'].default_value=c
        p.inputs['Emission Strength'].default_value=em
    palette[n]=a
    return n
ink=mat('Soot','181922',.12)
robe=mat('Indigo','212431',.08)
ash=mat('Ash silk','928472')
cream=mat('Hemp','d8c19b')
scarf=mat('Vermilion','9a0f16',0,.5)
wine=mat('Blood','58161e')
leather=mat('Leather','4f3026')
iron=mat('Iron','343b43',.72,.35)
blade=mat('Blade','abc1cc',.92,.24)
edge=mat('Edge','ddfafa',.4,.2,.5)
brass=mat('Gold','ae834f',.7,.34)
bronze=mat('Bronze','6a4b34',.68,.45)
straw=mat('Bamboo','503a2d',.15)
red=mat('Flame','db3720',.1,.4,2.45)
orange=mat('Fire','ff9a41',0,.55,4)
jade=mat('Jade','54dfef',.2,.36,2)
stone=[mat('Stone'+str(i),c,.17,.39) for i,c in enumerate(('444750','53545a','393f48','4d5159','414548'))]
roof=mat('Tile','243342',.3,.38)
wood=mat('Timber','432526',.04)
plum=mat('Lacquer','3c1919',.25)
win=mat('Paper','ce824e',.05,.55,.82)
far=mat('Mist','233240')
verts=[];faces=[];colors=[]
def geo(v,f,m):
    o=len(verts)
    verts.extend((x,-z,y) for x,y,z in v)
    faces.extend(tuple(i+o for i in a) for a in f)
    colors.extend([m]*len(f))
def finish(n,bevel=0):
    mesh=bpy.data.meshes.new(n)
    mesh.from_pydata(verts,[],faces)
    keys=list(dict.fromkeys(colors))
    for m in keys:mesh.materials.append(palette[m])
    for p,c in zip(mesh.polygons,colors):p.material_index=keys.index(c)
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    if bevel:
        edges=[e for e in bm.edges if e.is_manifold and e.calc_face_angle()>.65]
        bmesh.ops.bevel(bm,geom=edges,offset=bevel,segments=2,affect='EDGES',clamp_overlap=True)
    for e in bm.edges:
        e.smooth=e.is_manifold and e.calc_face_angle(0)<.75
    for f in bm.faces:f.smooth=True
    bm.to_mesh(mesh);bm.free()
    ob=bpy.data.objects.new(n,mesh);bpy.context.collection.objects.link(ob)
    verts.clear();faces.clear();colors.clear()
    return ob
def tube(a,b,w,m,n=10,top=None,flat=1):
    a=V(a);b=V(b);d=(b-a).normalized()
    u=d.cross(V((0,0,1)) if abs(d.z)<.9 else V((0,1,0))).normalized()
    v=d.cross(u)*flat
    l=[c+rad*(cos(t*tau/n)*u+sin(t*tau/n)*v) for c,rad in ((a,w),(b,w if top==None else top)) for t in range(n)]
    geo(l,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n)),tuple(range(n,n*2))],m)
def box(c,s,m,ang=0):
    x,y,z=c;a,b,d=[v/2 for v in s]
    geo([(x+i*cos(ang)-j*sin(ang),y+i*sin(ang)+j*cos(ang),z+k) for k in (-d,d) for i,j in [(-a,-b),(a,-b),(a,b),(-a,b)]],[(0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m)
def ring(x,y,z,rad,w,m,vertical=False,n=48,k=6):
    v=[];f=[]
    for i in range(n):
        a=i*tau/n
        for j in range(k):
            b=j*tau/k;u=(rad+w*cos(b))*cos(a);q=(rad+w*cos(b))*sin(a);p=w*sin(b)
            v.append((x+u,y+(q if vertical else p),z+(p if vertical else q)))
            t=i*k+j;l=i*k+(j+1)%k
            f.append((t,l,(l+k)%(n*k),(t+k)%(n*k)))
    geo(v,f,m)
def cloth(profile,m,n=32,pleat=0):
    # height, front and side radii, optional forward offset
    v=[];f=[]
    for j,row in enumerate(profile):
        y,x,z,*off=row
        for i in range(n):
            a=i*tau/n
            w=1+pleat*(sin(a*9+j*.26)+.4*cos(5*a-j*.4))
            v.append((x*cos(a)*w+(off[0] if off else 0),y,z*sin(a)*w))
            if j:
                u=(j-1)*n+i;t=(j-1)*n+(i+1)%n
                f.append((u,t,t+n,u+n))
    geo(v,f+[tuple(range(n)),tuple(range(len(v)-n,len(v)))],m)
def band(y,a,b,h,m):cloth([(y-h/2,a,b),(y+h/2,a,b)],m)
with open(os.path.join(os.path.dirname(__file__),'warriors.py'),encoding='utf8') as warriors:
    exec(compile(warriors.read(),'warriors.py','exec'))
# Blade origins at palm, tip along local X
for name,L,W in [('Fang',1.19,.087),('Cleaver',1.4,.189),('Axe',1.23,.158)]:
    tube((-.29,0,0),(.145,0,0),.033,ink,12)
    for j in range(12):tube((-.28+j*.033,0,0),(-.27+j*.033,0,0),.035,scarf if j%3 else brass)
    tube((-.33,0,0),(-.279,0,0),.047,brass)
    tube((.11,0,0),(.15,0,0),.111,brass,16,flat=.69)
    for j in range(20):
        t=j/20
        x=.14+(L-.14)*t;d=(L-.14)/20
        h=t**3*.14
        w=(W*.76 if name=="Fang" else W)*(min(1,(1-t)*6) if name!='Axe' else .6+t**4*1.7)
        a=math.atan(.42*t**2/(L-.14))
        box((x,h,0),(d*1.13,w,.028),blade if name!='Axe' else iron,a)
        box((x,h-w*.45,0),(d*1.16,.019,.03),edge if name!='Axe' else orange,a)
        if name in ('Cleaver','Axe') and j%3==0:box((x,h+.052,0),(.037,.082,.039),bronze,a)
    finish(name,.002)
# Industrial temple architecture
for i in range(5):
    for j in range(6):
        box(((i-2)*.8,-.11+r(-.01,0),(j-2.5)*.72),(.793,.22,.711),random.choice(stone))
for j in range(4):
    box((0,-.23-j*.34,0),(3.99,.324,3.97),stone[2])
    for i in range(5):
        box(((i-2)*.8,-.39-j*.34,2),(.793,.323,.22),random.choice(stone))
for y in (-.28,-1.37):
    box((0,y,2.13),(3.999,.123,.13),iron)
    for i in range(16):tube((-1.86+i*.25,y,2.17),(-1.86+i*.25,y,2.222),.033,bronze,8)
tube((-2,-.82,2.167),(2,-.82,2.167),.127,bronze,24)
for x in (-1.83,-.1,1.82):
    tube((x,-.82,2.167),(x+.11,-.82,2.167),.167,iron,24)
finish('Quay',.013)
for j in range(12):
    x=(j+.5)/3;y=(j+1)/6
    box((x,y/2-1,0),(.333,y+2,4.23),random.choice(stone))
    box((x-.016,y-.035,0),(.354,.074,4.31),stone[1])
    box((x,y-.16,2.127),(.321,.135,.089),bronze)
finish('Stairs',.01)
for s in (-1,1):
    box((.36*s,1.92,0),(.086,4.1,.124),wood)
    for i in range(5):box((.36*s,i*.94,0),(.104,.11,.14),brass)
for j in range(12):tube((-.39,j*.305,.02),(.39,j*.305,.02),.035,bronze,12)
finish('Ladder',.007)
for i in range(6):
    box((-.375+i*.15,.472,0),(.142,.916,.862),straw if i%2 else leather)
for y in (.076,.846):
    box((0,y,0),(.938,.084,.927),iron)
    for i in range(6):tube((i*.15-.375,y,.46),(i*.15-.375,y,.48),.019,brass)
box((0,.462,.446),(1.111,.084,.072),bronze,.713)
finish('Crate',.009)
for rad,w,m in [(1.92,.12,bronze),(1.72,.056,brass),(.52,.136,iron),(.36,.055,brass)]:
    ring(0,0,0,rad,w,m,True,96,10)
tube((0,0,-.224),(0,0,.224),.42,iron,32)
tube((0,0,.22),(0,0,.274),.27,bronze,12)
for j in range(40):
    a=j*tau/40
    box((2.05*cos(a),2.05*sin(a),0),(.31,.17,.245),iron,a)
    if j%5==0:
        box((1.18*cos(a),1.18*sin(a),0),(1.3,.21,.171),bronze,a)
        tube((1.79*cos(a),1.79*sin(a),0),(1.79*cos(a),1.79*sin(a),.134),.079,brass,8)
finish('Wheel',.019)
for i in range(6):
    x=-2.5+i
    box((x,2,0),(.981,4,.353),wood)
    for j in (0,1):
        y=1.96+j*1.2
        box((x,y,.19),(.81,1.07,.031),win if random.random()<.62 else ink)
        for k in range(5):box((x-.39+.195*k,y,.235),(.034,1.09,.042),wood)
        for k in range(4):box((x,y-.41+.269*k,.234),(.832,.032,.041),wood)
for x in (-2.93,-1,1,2.93):
    tube((x,0,.37),(x,4.24,.37),.136,plum,16)
    for y in (.23,.37,3.69,3.83,3.99):tube((x,y,.37),(x,y+.085,.37),.168,bronze)
for y in (.47,1.33,3.85,4.15):box((0,y,.473),(6.4,.137,.15),wood)
for j in range(11):
    x=j*.61-3.05
    box((x,4.06,.726),(.17,.16,.831),plum)
    box((x,4.23,.818),(.39,.125,.981),wood)
# Sweeping eaves with individual glazed tiles
for side in (-1,1):
    for i in range(51):
        a=(i-25)*.145;x=abs(a)/3.625
        for j in range(5):
            u=j/5;v=(j+1)/5
            p=(a,4.36+.99*u*u+.77*x**5*(1-u*.45),(1.96-2.24*u)*side)
            q=(a,4.36+.99*v*v+.77*x**5*(1-v*.45),(1.96-2.24*v)*side)
            tube(p,q,.093,roof,7,.095)
            if j==0:
                tube(p,(a,p[1],p[2]+.066*side),.09,bronze if i%5==0 else iron,10)
        if i%50==0:tube(p,(a,p[1]+.66,p[2]),.107,bronze,8,.01)
box((0,5.385,0),(7.4,.188,.341),iron)
finish('House')
tube((0,-3,0),(0,6,0),.725,iron,32,.544)
for j in range(16):
    y=j*.542-2.87
    tube((0,y,0),(0,y+.068,0),.765-.01*j,bronze,28)
for j in range(12):
    a=tau*j/12
    x,z=.641*cos(a),.641*sin(a)
    tube((x,-2,z),(x,3.94,z),.079,bronze)
    tube((x,4.0,z),(x,4.71,z),.061,orange)
tube((0,5.8,0),(0,6,0),.85,bronze,32)
finish('Kiln')
for y in (.46,1.15):box((0,y,0),(4.01,.094,.123),wood)
for j in range(16):
    box((j/4-1.9,.817,0),(.044,.667,.071),plum)
for x in (-2,0,2):
    box((x,.61,0),(.141,1.3,.17),wood)
    box((x,1.308,0),(.19,.085,.19),bronze)
finish('Rail',.008)
cloth([(-.35,.123,.123),(-.28,.184,.184),(-.12,.216,.216),(.12,.216,.216),(.28,.184,.184),(.35,.123,.123)],red)
for i in range(13):ring(0,-.30+i*.05,0,.217-max(0,abs(i-6)-2)**2*.0028,.006,wine)
for y in (-.35,.35):band(y,.142,.142,.075,bronze)
tube((0,-.48,0),(0,-.36,0),.024,brass)
tube((0,-.71,0),(0,-.45,0),.046,scarf,9,.021)
tube((0,.35,0),(0,1.52,0),.009,ink)
finish('Lantern')
# Gate with bronze rivets
for s in (-1,1):
    x=2.19*s
    tube((x,-2,0),(x,5.43,0),.214,plum,20)
    for y in (-.17,.13,.36,4.12,4.49,4.86):tube((x,y,0),(x,y+.128,0),.279,bronze,18)
    for j in range(5):box((x,4.63+j*.125,0),(.52+j*.26,.156,.67),wood if j%2 else plum)
for y in (4.15,4.7,5.13):box((0,y,0),(5.92,.223,.287),wood)
for j in range(45):
    x=(j-22)*.147;y=5.227+(abs(x)/3.24)**5*.69
    tube((x,y,.81),(x,y+.463,-.67),.1,roof,10)
    tube((x,y,.81),(x,y,.86),.077,bronze)
box((0,4.716,.246),(2.26,.839,.132),brass)
box((0,4.716,.291),(2.17,.751,.136),ink)
finish('Gate',.009)
for i in range(22):
    x=i*.933-10
    h=r(2.1,6.3)
    box((x,h*.5,0),(.953,h,r(1,4)),far)
    tube((x,h-.16,0),(x,h+r(.56,4),0),r(.13,.35),far,8)
    if i%3==0:
        for j in range(4):
            y=h+j*1.11;w=1.71-.211*j
            box((x,y,0),(w,1.27,w),far)
            tube((x,y+.48,0),(x,y+1.32,0),w*1.16,far,6,w*.28)
            for s in (-1,1):tube((x+s*w*.78,y+.55,0),(x+s*w*1.27,y+.919,0),.179,far,5,.01)
finish('Spires')
with open(os.path.join(os.path.dirname(__file__),'pass_art.py'),encoding='utf8') as supplement:
    exec(compile(supplement.read(),'pass_art.py','exec'))
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Store pieces separately in the .blend for inspection, export with zero pivots.
for i,o in enumerate(bpy.context.scene.objects):
    o.location=((i%6)*10,(i//6)*10,0)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=root+'/source/Foundry.blend',compress=True)
for o in bpy.context.scene.objects:o.location=(0,0,0)
bpy.ops.export_scene.gltf(filepath=root+'/assets/foundry.glb',export_format='GLB',export_yup=True,export_cameras=False,export_lights=False)
print('LIBRARY READY')
