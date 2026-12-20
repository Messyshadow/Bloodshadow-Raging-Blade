extends Skeleton3D
# The IK targets stay queryable immediately by swept hit tests. Rigid armour
# and weapon meshes follow the corresponding articulated bones for rendering.
var joints=[]
var pieces=[]

func link(node,label,parent=-1):
	var id=get_bone_count()
	add_bone(label)
	set_bone_parent(id,parent)
	set_bone_rest(id,node.transform)
	set_bone_pose(id,node.transform)
	var socket=BoneAttachment3D.new()
	add_child(socket)
	socket.bone_idx=id
	var visual=MeshInstance3D.new()
	visual.mesh=node.mesh
	visual.material_overlay=node.material_overlay
	visual.material_override=node.material_override
	socket.add_child(visual)
	node.layers=0
	joints.append(node)
	pieces.append(visual)
	return id

func mount(h):
	name="CombatRig"
	h.add_child(self)
	var spine=link(h.trunk,"Spine")
	link(h.head,"Head",spine)
	for i in 2:
		var side=["R","L"][i]
		var shoulder=link(h.arms[i],"Arm"+side,spine)
		var elbow=link(h.elbows[i],"Forearm"+side,shoulder)
		link(h.swords[i],"Blade"+side,elbow)
		var thigh=link(h.hips[i],"Thigh"+side)
		var shin=link(h.knees[i],"Shin"+side,thigh)
		link(h.boots[i],"Boot"+side,shin)
	solve()

func solve():
	for i in joints.size():
		set_bone_pose(i,joints[i].transform)
		if pieces[i].mesh!=joints[i].mesh:pieces[i].mesh=joints[i].mesh
		pieces[i].visible=joints[i].visible
		pieces[i].material_override=joints[i].material_override
