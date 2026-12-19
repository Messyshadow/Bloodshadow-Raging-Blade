"""Blender 4.2. Run qa/bake.gd first. The resulting clips keep game axes and 60 Hz timing."""
import json
from pathlib import Path
import bpy
from mathutils import Quaternion, Vector, Matrix

src = Path(__file__).resolve().parent
clips = json.loads((src.parent / "qa/motion.json").read_text(encoding="utf8"))
bpy.ops.wm.open_mainfile(filepath=str(src / "Foundry.blend"))
scene = bpy.context.scene
meshes = {o.name:o.data for o in scene.objects if o.type=="MESH"}
for o in list(scene.objects):
    bpy.data.objects.remove(o, do_unlink=True)
scene.render.fps = 60
scene.frame_start, scene.frame_end = 1,150
parents = [-1,0,1,1,1,3,4,5,6,0,0,9,10,11,12]
names = "Root Body Head Arm.R Arm.L Wrist.R Wrist.L Steel.R Steel.L Thigh.R Thigh.L Shin.R Shin.L Boot.R Boot.L".split()
def pos(v):
    return Vector((v[0],-v[2],v[1]))

for tag, actions in clips.items():
    hero = tag=="Shadow"
    arm = bpy.data.armatures.new(tag)
    rig = bpy.data.objects.new(tag,arm)
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode="EDIT")
    rest = [pos(p) for p in next(iter(actions.values()))[0]]
    heads = []
    for i,n in enumerate(names):
        bone = arm.edit_bones.new(n)
        par = parents[i]
        if par>=0:
            bone.parent = arm.edit_bones[names[par]]
        heads.append(rest[i]+(heads[par] if par>=0 else Vector()))
        bone.head = heads[i]
        bone.tail = bone.head+Vector((0,.135,0))
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.display_type="STICK"
    def skin(key,i):
        mesh=meshes[key].copy()
        mesh.transform(Matrix.Translation(heads[i]))
        obj=bpy.data.objects.new(tag+"."+key+"."+names[i],mesh)
        scene.collection.objects.link(obj)
        obj.parent=rig
        obj.vertex_groups.new(name=names[i]).add(list(range(len(mesh.vertices))),1.,"REPLACE")
        obj.modifiers.new("Rig","ARMATURE").object=rig
    for i,n in enumerate(names[1:],1):
        if n.startswith("Steel"):
            if hero or i==7:skin("Hook" if hero else "Glaive",i)
        else:
            skin(("Shade" if hero else tag)+n.split(".")[0],i)
    skin("Gorget",1)
    if hero:
        skin("Pilgrim",1)
        skin("Coat",1)
        skin("Veil",2)
    anim=rig.animation_data_create()
    for label,frames in actions.items():
        action=bpy.data.actions.new(tag+"_"+label)
        anim.action=action
        action.use_fake_user=True
        prev={}
        for f,frame in enumerate(frames,1):
            for i,v in enumerate(frame):
                b=rig.pose.bones[names[i]]
                b.location=pos(v)-rest[i]
                q=Quaternion((v[3],v[4],-v[6],v[5]))
                if i in prev and prev[i].dot(q)<0:q.negate()
                prev[i]=q
                b.rotation_quaternion=q
                for prop in ("location","rotation_quaternion"):
                    b.keyframe_insert(prop,frame=f,group=b.name)
        for curve in action.fcurves:
            for k in curve.keyframe_points:k.interpolation="LINEAR"
        anim.action=None
        track=anim.nla_tracks.new()
        track.name=action.name
        track.strips.new(action.name,1,action)
        track.mute=label!="Execute"
scene.frame_set(36)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(src/"MoonBridge.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=str(src/"MoonBridge.glb"),export_format="GLB",export_animation_mode="NLA_TRACKS",export_force_sampling=True,export_anim_slide_to_zero=True)
print("EXPORTED MOON BRIDGE")
