extends Node3D

var live=[]
var ribbons=[]
var edge_glow:MeshInstance3D
var point_glow:MeshInstance3D
var stroke=preload("res://assets/stroke.gdshader")


func clear():
	clear_charge()
	for s in live:s.node.queue_free()
	live.clear()
	for r in ribbons:r.node.queue_free()
	ribbons.clear()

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
		m.mesh.size=Vector3(randf_range(.032,.184),.008,.009)
		m.material_override=unlit(tint.lerp(Color.WHITE,randf()*.39)*Color(1.52,1.52,1.52,1))
		var a=randf()*TAU
		m.position=at+Vector3(cos(a),sin(a),.25)*randf_range(.034,.26)
		m.rotation.z=a
		retain(m,randf_range(.115,.416),Vector3(cos(a),sin(a),randf_range(-.47,.47))*randf_range(1.,7.7))

func steel(at,side,perfect,reduced):
	# Short, gravity-driven flecks leave the actual blade contact in two fans.
	var count=(8 if perfect else 5) if not reduced else 3
	for i in count:
		var a=randf_range(-.55,.93)
		var dir=Vector3(cos(a)*side*(1. if i%3 else -1.),sin(a),randf_range(-.33,.48)).normalized()
		var m=MeshInstance3D.new()
		m.mesh=BoxMesh.new()
		m.mesh.size=Vector3(randf_range(.034,.125),.009,.009)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override=unlit(Color(2.3,1.19,.42).lerp(Color(1.8,1.65,1.3),randf()*.63))
		m.position=at+dir*.043
		m.rotation.z=atan2(dir.y,dir.x)
		retain(m,randf_range(.105,.203),dir*randf_range(2.16,5.2))

func ghost(actor):
	for body in [actor.head,actor.trunk]+actor.hips+actor.knees+actor.boots+actor.arms+actor.elbows+actor.swords:
		if not body.visible:continue
		var m=MeshInstance3D.new()
		m.mesh=body.mesh
		m.material_override=unlit(Color(.45,.68,.8,.044))
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		retain(m,.106)
		m.global_transform=body.global_transform

# Each ribbon is the swept surface of a real blade in world space.
func arc(key,points,color,life):
	# Interpolate a rigid edge around the moving hand instead of drawing
	# a chord between two distant tip positions during the turn.
	var start=points[1]-points[0]
	var end=points[3]-points[2]
	var n=clampi(ceili(start.angle_to(end)/.18),1,10)
	for j in range(1,n+1):
		var u=float(j)/n
		var palm=points[0].lerp(points[2],u)
		var edge=start.slerp(end,u)
		trail(key,[palm,palm,palm+edge*.34,palm+edge],color,life,(1.-u)/60.,j==n)

func trail(key,points,color,life,age=0.,flush=true):
	var batch=null
	for b in ribbons:
		if b.key==key:batch=b
	if batch==null:
		var n=MeshInstance3D.new()
		n.mesh=ImmediateMesh.new()
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat=ShaderMaterial.new()
		mat.shader=stroke
		mat.set_shader_parameter("pigment",color)
		n.material_override=mat
		add_child(n)
		batch={"node":n,"key":key,"tail":[],"life":life}
		ribbons.append(batch)
	batch.tail.append([points[2],points[3],age])
	if flush:render(batch)

func render(batch):
	var mesh=batch.node.mesh
	mesh.clear_surfaces()
	if batch.tail.size()<2:return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for pair in batch.tail:
		var v=pair[2]/batch.life
		mesh.surface_set_uv(Vector2(0.,v))
		mesh.surface_add_vertex(pair[0].lerp(pair[1],.08))
		mesh.surface_set_uv(Vector2(1.,v))
		mesh.surface_add_vertex(pair[1])
	mesh.surface_end()

func split(at,dir,force):
	# A cone of hot metal, followed by a softer ink spray.
	for i in range(22 if force else 11):
		var a=randf_range(-.63,.74)
		var v=Vector3(dir*cos(a),sin(a),randf_range(-.38,.38))*randf_range(2.8,9.1)
		var m=MeshInstance3D.new()
		m.position=at+v*.034
		m.mesh=BoxMesh.new()
		var hot=i%3==0
		m.mesh.size=Vector3(randf_range(.068,.32),.008 if hot else .022,.013)
		m.rotation.z=atan2(v.y,v.x)
		m.material_override=unlit(Color(2.,.68,.21,.95) if hot else Color(.34,.006,.007,.96))
		if not hot:m.material_override.blend_mode=BaseMaterial3D.BLEND_MODE_MIX
		retain(m,randf_range(.173,.371),v)

func advance(dt):
	for j in range(ribbons.size()-1,-1,-1):
		var r=ribbons[j]
		for pair in r.tail:pair[2]+=dt
		while not r.tail.is_empty() and r.tail.front()[2]>=r.life:r.tail.pop_front()
		if r.tail.is_empty():
			r.node.queue_free()
			ribbons.remove_at(j)
		else:render(r)
	for i in range(live.size()-1,-1,-1):
		var s=live[i]
		s.t-=dt
		if s.has("surge"):
			var p=1.-maxf(0.,s.t/s.span)
			var radius=s.surge*(1.-pow(1.-p,3.))
			s.node.scale=Vector3(.11+radius,.33,.11+radius)
		if s.has("ring"):s.node.scale=Vector3.ONE*lerpf(.084,.795,1.-pow(maxf(0.,s.t/s.span),2.))
		if s.t<=0:
			s.node.queue_free()
			live.remove_at(i)
			continue
		if s.v!=Vector3.ZERO:
			s.v.y-=dt*10
			s.node.position+=s.v*dt
			s.node.rotation.z=atan2(s.v.y,s.v.x)
		s.node.material_override.albedo_color.a=s.alpha*s.t/s.span

func splash(at,side):
	for j in 7:
		var m=MeshInstance3D.new()
		m.mesh=BoxMesh.new()
		m.mesh.size=Vector3(randf_range(.017,.058),.009,.009)
		m.material_override=unlit(Color(.62,.81,.97,.64))
		m.position=at+Vector3(randf_range(-.21,.17),.028,randf_range(-.13,.29))
		retain(m,randf_range(.096,.29),Vector3(side*randf_range(.7,3.9),randf_range(.54,2.55),randf_range(-1.,1.)))

func wake(at,side):
	# Ballistic fan behind the heels, fine mist above a short white crest.
	for j in 24:
		var m=MeshInstance3D.new()
		m.mesh=BoxMesh.new()
		m.mesh.size=Vector3(randf_range(.024,.084),.011,.012)
		m.material_override=unlit(Color(.59,.78,.94,.76))
		m.position=at+Vector3(randf_range(-.18,.17),.041,randf_range(-.134,.29))
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var v=Vector3(side*randf_range(.95,4.17),randf_range(1.38,3.74),randf_range(-1.,1.))
		m.rotation.z=atan2(v.y,v.x)
		retain(m,randf_range(.119,.282),v)


func clear_charge():
	if is_instance_valid(edge_glow):edge_glow.hide()
	if is_instance_valid(point_glow):point_glow.hide()

# The luminous cutting edge follows the actual curved guandao mesh.
func charge(blade,power,color,spear=false):
	if spear:
		if not is_instance_valid(point_glow):
			point_glow=MeshInstance3D.new()
			add_child(point_glow)
			point_glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var point=CylinderMesh.new()
			point.top_radius=.001
			point.bottom_radius=.071
			point.height=.524
			point.radial_segments=7
			point_glow.mesh=point
			point_glow.material_override=unlit(color)
		point_glow.global_transform=blade.global_transform*Transform3D(Basis(Vector3.BACK,-PI*.5),Vector3(1.42,0.,0.))
		point_glow.material_override.albedo_color=Color(color,.73*power)
		point_glow.show()
		return
	if not is_instance_valid(edge_glow):
		edge_glow=MeshInstance3D.new()
		add_child(edge_glow)
		edge_glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh=ImmediateMesh.new()
		edge_glow.mesh=mesh
		edge_glow.material_override=unlit(color)
		for side in [-1.,1.]:
			mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for j in 29:
				var u=j/28.
				var mid=.34*u*u*u
				var rim=.45*(.045+.144*pow(maxf(0,sin(PI*u)),.61))
				for h in [-.025,.028]:
					mesh.surface_add_vertex(Vector3(.52+.849*u,mid-rim+h,side*.034))
			mesh.surface_end()
	edge_glow.global_transform=blade.global_transform
	edge_glow.material_override.albedo_color=Color(color,power*.92)
	edge_glow.show()

func shock(at,color):
	var ring=MeshInstance3D.new()
	var torus=TorusMesh.new()
	torus.inner_radius=.97
	torus.outer_radius=1.
	torus.rings=56
	torus.ring_segments=6
	ring.mesh=torus
	ring.material_override=unlit(color.lerp(Color.WHITE,.32))
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation.x=PI*.5
	ring.position=at
	ring.scale=Vector3.ONE*.084
	retain(ring,.149)
	live.back().ring=true

# Low, spreading rings of spray on the bridge. Only an actual landing calls this.
func crash(at,strength):
	for i in 2:
		var crest=MeshInstance3D.new()
		var rim=TorusMesh.new()
		rim.inner_radius=.93 if i==0 else .98
		rim.outer_radius=1.
		rim.rings=48
		rim.ring_segments=6
		crest.mesh=rim
		crest.position=at+Vector3.UP*(.06+.032*i)
		crest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crest.material_override=unlit(Color(1.42,.81,.39,.84) if i==0 else Color(.76,.86,1.34,.83))
		crest.scale=Vector3.ONE*.12
		retain(crest,.22+.143*i)
		live.back().surge=(1.44+.6*i)*strength
	for i in 34:
		var chip=MeshInstance3D.new()
		chip.mesh=BoxMesh.new()
		chip.mesh.size=Vector3(randf_range(.032,.149),.014,.016)
		chip.material_override=unlit(Color(.84,1.24,1.59,.8) if i%4 else Color(1.95,.91,.43,.84))
		chip.position=at+Vector3(randf_range(-.28,.28),.066,randf_range(-.25,.21))
		var side=1 if i%2 else -1
		var launch=Vector3(side*randf_range(2.64,9.),randf_range(1.25,5.1),randf_range(-1.,1.))
		retain(chip,randf_range(.184,.354),launch*strength)
