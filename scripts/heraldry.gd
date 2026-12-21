extends RefCounted
# Local fittings on the existing lamellar armour, head and weapon sockets.
static func steel(tint,metal=.72):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.metallic=metal
	m.roughness=.34
	return m

static func fitting(parent,mat,at,dimensions,tilt=0.,point=false):
	var node=MeshInstance3D.new()
	var mesh
	if point:
		mesh=CylinderMesh.new()
		mesh.radial_segments=7
		mesh.rings=1
		mesh.top_radius=0.
		mesh.bottom_radius=.5
		mesh.height=1.
	else:
		mesh=SphereMesh.new()
		mesh.radial_segments=14
		mesh.rings=7
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	node.scale=dimensions
	node.rotation.z=tilt
	return node

static func fit(b,rank):
	var trim=steel("c99a55")
	var dark=steel("262330")
	var armor=steel(["a51f18","e4e2db","957040"][rank-1],.49)
	var cord=steel("93151b",.05)
	b.elite=rank
	b.swords[0].material_override=steel(["d48c69","b7d4ea","d6b477"][rank-1])
	for s in [-1,1]:
		var arm=b.arms[0 if s==1 else 1]
		for j in 3:
			var size=.328-.038*j
			fitting(arm,armor if j!=1 else trim,Vector3(0,-.039*j,.055*s),Vector3(size,.135,size*.83),.13)
		if rank==1:
			for j in 4:
				fitting(b.head,cord,Vector3(-.09-j*.074,.232+.025*sin(j),.045*s),Vector3(.23,.061,.064),.36-.18*j)
			fitting(b.head,trim,Vector3(.039,.18,.105*s),Vector3(.079,.28,.068),-.38,true)
		elif rank==2:
			fitting(b.head,armor,Vector3(.032,.168,.086*s),Vector3(.118,.23,.067),.33,true)
			fitting(b.head,armor,Vector3(.105,.05,.062*s),Vector3(.11,.166,.083),.34)
			fitting(b.head,dark,Vector3(.149,.075,.066*s),Vector3(.044,.018,.06),-.22)
			for j in 4:
				fitting(b.trunk,armor,Vector3(-.09+j*.06,.493,.157*s),Vector3(.17,.154,.168))
		else:
			for j in 7:
				var a=j*.5
				fitting(b.head,trim if j%2==0 else armor,Vector3(.015+.107*cos(a),.024+.164*sin(a),.146*s),Vector3(.112,.24,.115),a-1.1,true)
			fitting(b.head,trim,Vector3(.14,.032,.059*s),Vector3(.154,.094,.092))
			fitting(b.head,armor,Vector3(.178,-.049,.054*s),Vector3(.043,.107,.045),PI,true)
			for j in 3:
				fitting(arm,trim,Vector3(.1*(j-1),.042,.122*s),Vector3(.09,.18,.095),.39*(1-j),true)
	for i in 4:
		fitting(b.trunk,armor,Vector3(.087,.112+i*.064,0),Vector3(.266,.127,.409-i*.014))
	if rank==2:
		var spear=CylinderMesh.new()
		spear.top_radius=.021
		spear.bottom_radius=.019
		spear.height=2.42
		spear.radial_segments=12
		var shaft=fitting(b.swords[0],dark,Vector3(.09,0,0),Vector3.ONE,-PI*.5)
		shaft.mesh=spear
		fitting(b.swords[0],trim,Vector3(1.17,0,0),Vector3(.091,.19,.091),-PI*.5)
		fitting(b.swords[0],steel("c9ecff"),Vector3(1.42,0,0),Vector3(.128,.51,.081),-PI*.5,true)
		fitting(b.swords[0],cord,Vector3(1.12,-.115,0),Vector3(.085,.29,.078),2.75,true)
		var socket=SphereMesh.new()
		socket.radius=.034
		socket.height=.076
		b.swords[0].mesh=socket
	elif rank==3:
		# The Blender origin is the forward fist. Let the existing weapon
		# bone carry the joined, multi-material mesh without an extra offset.
		var asset=preload("res://assets/lion_maul.glb").instantiate()
		var head=asset.find_child("LionMaul",true,false)
		assert(head is MeshInstance3D)
		b.swords[0].material_override=null
		b.swords[0].mesh=head.mesh
		asset.free()
