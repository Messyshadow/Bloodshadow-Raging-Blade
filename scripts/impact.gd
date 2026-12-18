extends Node3D

var live=[]

func clear():
	for s in live:s.node.queue_free()
	live.clear()

func unlit(tint):
	var m=StandardMaterial3D.new()
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color=tint
	return m

func retain(node,duration,v=Vector3.ZERO):
	add_child(node)
	live.append({"node":node,"span":duration,"t":duration,"v":v,"alpha":node.material_override.albedo_color.a})

func burst(at,tint,count):
	for j in count:
		var m=MeshInstance3D.new()
		m.mesh=BoxMesh.new()
		m.mesh.size=Vector3(randf_range(.049,.315),.013,.014)
		m.material_override=unlit(tint.lerp(Color.WHITE,randf()*.72)*Color(3.9,3.9,3.9,1))
		m.position=at
		var a=randf()*TAU
		m.rotation.z=a
		retain(m,randf_range(.115,.416),Vector3(cos(a),sin(a),randf_range(-.47,.47))*randf_range(1.,7.7))

func arc(at,face,reach,reverse,tint,thick):
	for j in 3:
		var n=MeshInstance3D.new()
		var mesh=ImmediateMesh.new()
		n.mesh=mesh
		n.position=at+Vector3(0,1.145,.25)
		var col=tint.lerp(Color.WHITE,.57 if j==0 else 0.)
		col.a=[.94,.32,.57][j]
		n.material_override=unlit(col)
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 35:
			var f=k/34.
			var angle=lerpf(1.52,-.77,f)*(-1. if reverse else 1.)
			var r=reach*(.914+.06*f)-[.0,.024,.24][j]
			var w=sin(f*PI)*[.066,.25,.019][j]*(1.43 if thick else 1.)
			for rr in [r,r-w]:
				mesh.surface_add_vertex(Vector3(face*rr*cos(angle),rr*sin(angle)*.74,.24*sin(f*PI)))
		mesh.surface_end()
		retain(n,.154 if thick else .117)

func ghost(actor):
	for body in [actor.head,actor.trunk,actor.hips[0],actor.hips[1]]:
		var m=MeshInstance3D.new()
		m.mesh=body.mesh
		m.material_override=unlit(Color(.25,.65,.79,.21))
		retain(m,.14)
		m.global_transform=body.global_transform

func advance(dt):
	for i in range(live.size()-1,-1,-1):
		var s=live[i]
		s.t-=dt
		if s.t<=0:
			s.node.queue_free()
			live.remove_at(i)
			continue
		if s.v!=Vector3.ZERO:
			s.v.y-=dt*10
			s.node.position+=s.v*dt
			s.node.rotation.z=atan2(s.v.y,s.v.x)
		s.node.material_override.albedo_color.a=s.alpha*s.t/s.span
