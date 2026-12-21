"""Blender 4.2 background build. Local +X follows the long-weapon grip."""
import math
from pathlib import Path
import bpy
from mathutils import Vector

here = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
mats = {}
for tag, rgb, metal, rough in [
    ("Blackened iron", (.075,.081,.094), .86, .31),
    ("Hammered bronze", (.42,.219,.078), .83, .31),
    ("Worn edges", (.47,.477,.482), .89, .24),
    ("Oxblood leather", (.098,.014,.009), .10, .63),
    ("Ash wood", (.044,.022,.017), .1, .69),
    ("Inlay", (.125,.187,.166), .56, .42)
]:
    mat=bpy.data.materials.new(tag)
    mat.use_nodes=True
    node=mat.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value=(*rgb,1)
    node.inputs["Metallic"].default_value=metal
    node.inputs["Roughness"].default_value=rough
    mats[len(mats)]=mat

def finish(index, bevel=0):
    obj=bpy.context.object
    obj.data.materials.append(mats[index])
    if bevel:
        mod=obj.modifiers.new("Forged chamfer","BEVEL")
        mod.width=bevel
        mod.segments=2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj

def rod(p,q,r,mat,sides=12,r2=None,bevel=.002):
    a,b=Vector(p),Vector(q)
    bpy.ops.mesh.primitive_cone_add(vertices=sides,radius1=r,radius2=r if r2 is None else r2,
        depth=(a-b).length,location=(a+b)*.5, rotation=(b-a).to_track_quat("Z","Y").to_euler())
    return finish(mat,bevel)

def collar(a,b,r,mat,sides=16):
    rod((a,0,0),(b,0,0),r,mat,sides)

def facet(p,scale,mat,angle=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1,location=p)
    o=finish(mat)
    o.scale=scale
    o.rotation_euler.y=angle

collar(-1.12,1.45,.038,4)
collar(-.92,.46,.043,3)
for x in [-1.13,-1.09,-.95,-.88,-.56,-.29,.22,.42,.47,.68,.79,.91,1.38]:
    collar(x,x+.032,.055,1)
for i in range(25):
    collar(-.87+i*.051,-.857+i*.051,.044,0)
rod((-.99,0,0),(-1.18,0,0),.047,0,10,.071)
collar(-1.181,-1.151,.075,1)
rod((.48,0,0),(.96,0,0),.046,0,10,.084)
for j in range(6):
    a=j*math.pi/3
    rod((.71,.06*math.cos(a),.06*math.sin(a)),(1.,.125*math.cos(a),.125*math.sin(a)),.015,1,6,.026)
# Ribbed octagonal head and paired striking faces.
x=1.145
for a,b,r,m in [(-.23,.23,.238,0),(-.14,.14,.245,1),(-.119,.119,.251,0)]:
    rod((x,0,a),(x,0,b),r,m,8,bevel=.008)
for side in (-1,1):
    def up(a,b,r,m,r2=None):
        rod((x,0,side*a),(x,0,side*b),r,m,8,r2,.005)
    up(.165,.196,.247,1)
    up(.208,.255,.258,0,.219)
    up(.251,.276,.222,1)
    up(.27,.347,.214,0,.24)
    up(.335,.369,.244,2,.221)
    up(.368,.371,.17,0)
    # Lion escutcheon on both cheeks.
    y=side*.236
    rod((x,y,0),(x,y*1.14,0),.144,1,12,.139)
    rod((x,y*1.14,0),(x,y*1.16,0),.117,0,12)
    for j in range(12):
        a=j*math.pi/6
        facet((x+.132*math.cos(a),y*1.13,.132*math.sin(a)),(.035,.017,.021),1,-a)
    facet((x,y*1.155,.007),(.084,.039,.091),1)
    for k in (-1,1):
        facet((x+.047*k,y*1.29,.053),(.057,.018,.022),1,-.47*k)
        facet((x+.045*k,y*1.318,.022),(.021,.009,.012),5,-.35*k)
        facet((x+.026*k,y*1.27,-.029),(.035,.023,.027),1)
        rod((x+.041*k,y*1.26,-.045),(x+.036*k,y*1.29,-.086),.011,2,7,.003)
    facet((x,y*1.35,-.009),(.029,.018,.017),0)
    for a in [-1,1]:
        for b in [-1,1]:
            facet((x+a*.138,y*.86,b*.151),(.017,.015,.017),1)

bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
bpy.ops.object.join()
maul=bpy.context.object
maul.name="LionMaul"
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/"LionMaul.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=str(here.parent/"assets"/"lion_maul.glb"),export_format='GLB',
    use_selection=True,export_yup=True,export_animations=False)
print("LION_MAUL",len(maul.data.vertices))
