extends Node3D

var meshes = {}
var cogs = []
var lamps = []
var boxes = []
var shards = []
var native = false
var weather
var flicker = 0.
var brush = SystemFont.new()

func prop(key, x, y, z, size=1.):
	var node = MeshInstance3D.new()
	node.mesh = meshes[key]
	node.position=Vector3(x,y,z)
	node.scale=Vector3.ONE*size
	add_child(node)
	return node

func glow(pos, color, strength, radius):
	var lamp = OmniLight3D.new()
	add_child(lamp)
	lamp.position=pos
	lamp.light_color=color
	lamp.light_energy=strength
	lamp.omni_range=radius
	lamp.omni_attenuation=1.36
	return lamp

func lantern(x,y,z,size=1.):
	var item=prop("Lantern",x,y,z,size)
	lamps.append(item)
	glow(item.position+Vector3(0,-.18,.28),Color("ff631e"),1.75*size,3.55*size)

func inscription(word,at,size,tint):
	var l=Label3D.new()
	l.text=word
	l.font=brush
	l.position=at
	l.pixel_size=size/96.
	l.font_size=96
	l.modulate=tint
	l.outline_size=0
	l.double_sided=false
	add_child(l)

func cable(a,b,drop):
	var line=CSGPolygon3D.new()
	var path=Path3D.new()
	path.curve=Curve3D.new()
	add_child(path)
	path.add_child(line)
	for j in 21:
		var f=j/20.
		path.curve.add_point(a.lerp(b,f)+Vector3.DOWN*(drop*sin(PI*f)))
	line.polygon=PackedVector2Array([Vector2(-.014,0),Vector2(0,-.014),Vector2(.014,0),Vector2(0,.014)])
	line.mode=CSGPolygon3D.MODE_PATH
	line.path_node=NodePath("..")
	var m=StandardMaterial3D.new()
	m.albedo_color=Color("140e19")
	line.material=m

func particles(pos, count, life, area, velocity, wind, tint, size):
	var emitter=GPUParticles3D.new()
	var p=ParticleProcessMaterial.new()
	var mesh=QuadMesh.new()
	var material=StandardMaterial3D.new()
	p.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents=area
	p.direction=velocity.normalized()
	p.initial_velocity_min=velocity.length()*.77
	p.initial_velocity_max=velocity.length()
	p.spread=wind
	p.gravity=Vector3.ZERO
	p.scale_min=.44
	p.scale_max=1.4
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=tint
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mesh.size=size
	mesh.material=material
	emitter.draw_pass_1=mesh
	emitter.process_material=p
	emitter.position=pos
	emitter.amount=count
	emitter.lifetime=life
	emitter.preprocess=life
	emitter.visibility_aabb=AABB(-area-Vector3.ONE*14,area*2+Vector3.ONE*28)
	add_child(emitter)
	return emitter

func setup():
	brush.font_names=PackedStringArray(["KaiTi","Microsoft YaHei"])
	var assets=preload("res://assets/foundry.glb").instantiate()
	for child in assets.get_children():
		if child is MeshInstance3D:
			meshes[child.name]=child.mesh
	assets.free()
	var wear=NoiseTexture2D.new()
	wear.width=512
	wear.height=512
	wear.seamless=true
	wear.noise=FastNoiseLite.new()
	wear.noise.frequency=.043
	wear.noise.fractal_octaves=6
	var aged={}
	for key in meshes:
		if key not in ["Quay","Stairs","Rail","Ladder","House","Gate","Kiln","Wheel","Crate","Lantern"]: continue
		var mesh=meshes[key]
		for j in mesh.get_surface_count():
			var mat=mesh.surface_get_material(j)
			if mat.emission_enabled:
				if not aged.has(mat):
					mat.emission_energy_multiplier*=.34 if key=="Kiln" else .49
					aged[mat]=mat
				continue
			if not aged.has(mat):
				var shader=ShaderMaterial.new()
				shader.shader=preload("res://assets/aged.gdshader")
				shader.set_shader_parameter("tint",mat.albedo_color)
				shader.set_shader_parameter("wear",wear)
				shader.set_shader_parameter("metal",mat.metallic)
				shader.set_shader_parameter("polish",mat.roughness)
				shader.set_shader_parameter("backdrop",key not in ["Quay","Stairs","Crate","Ladder"])
				aged[mat]=shader
			mesh.surface_set_material(j,aged[mat])
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://assets/night.gdshader")
	env.sky.sky_material=sky_mat
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("adc5df")
	env.ambient_light_energy=.31
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.91
	env.glow_enabled=true
	env.glow_intensity=.58
	env.glow_bloom=.07
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=10.7
	env.fog_depth_end=53.
	env.fog_density=.93
	env.fog_depth_curve=.69
	env.fog_light_color=Color("284858")
	env.fog_light_energy=.55
	env.ssao_enabled=true
	var world=WorldEnvironment.new()
	world.environment=env
	world.camera_attributes=CameraAttributesPractical.new()
	world.camera_attributes.dof_blur_far_enabled=true
	world.camera_attributes.dof_blur_far_distance=12.
	world.camera_attributes.dof_blur_far_transition=10.
	world.camera_attributes.dof_blur_amount=.13
	add_child(world)
	for j in 2:
		var sun=DirectionalLight3D.new()
		sun.rotation_degrees=[Vector3(-46,147,0),Vector3(-37,-36,0)][j]
		sun.light_color=[Color("a6edff"),Color("ffce9a")][j]
		sun.light_energy=[1.44,.54][j]
		sun.shadow_enabled=j==0
		sun.directional_shadow_max_distance=28
		add_child(sun)
	for i in range(-3,5):
		prop("Spires",i*22,-9+sin(i)*3,-39,1.37)
		prop("Spires",i*20+7,-9+cos(i)*2,-26,1.0)
	for x in [-14,-7,9,16,24,36,43]:
		var y=0 if x<10 else (1.5 if x<19 else 4.7)
		prop("House",x,y-3,-12,1.28)
		prop("House",x,y-8.4,-12,1.28)
		prop("Kiln",x+3.8,y-2,-15,1.31)
	for x in [-10,-2.4,6.7,14,21,30,38]:
		var y=0 if x<5 else (2 if x<19 else 5.4)
		prop("Kiln",x-1.78,y-2,-6.8,1.15)
		steam(Vector3(x+1.14,y-.55,-2.65))
		var gear=prop("Wheel",x,y+.67,-5.5,1.15)
		cogs.append(gear)
		cogs.append(prop("Wheel",x+2.94,y-.34,-5.42,.542))
		var q=prop("Gate",x,y,-3.8,1.04)
		inscription("烬 雨 关",q.position+Vector3(0,4.89,.47),.54,Color("ffd584"))
		for s in [-1,1]:
			lantern(x+1.86*s,y+3.36,-3.28)
		cable(Vector3(x-2,y+4.37,-2.97),Vector3(x+7,y+5.5,-3.4),1.65)
		lantern(x+3.62,y+2.93,-3.22,.73)
		lantern(x+4.13,y+3.11,-3.28,.6)
	for i in 3:
		prop("Quay",-5+i*4,0,0)
		prop("Rail",-5+i*4,0,-1.8)
	prop("Stairs",5,0,0)
	for i in 3:
		prop("Quay",11+i*4,2,0)
		prop("Rail",11+i*4,2,-1.8)
	for i in 4:
		prop("Quay",21+i*4,5.4,0)
		prop("Rail",21+i*4,5.4,-1.8)
	prop("Ladder",18.47,2,-.43)
	glow(Vector3(18.4,4,.25),Color("ffa753"),2.,3.5)
	for at in [Vector2(-5.6,0),Vector2(3.88,0),Vector2(10.06,2),Vector2(16.82,2),Vector2(21,5.4),Vector2(30.63,5.4)]:
		boxes.append(prop("Crate",at.x,at.y,.05))
	for at in [Vector2(-6,0),Vector2(6,.4),Vector2(15,2),Vector2(24,5.4),Vector2(32,5.4)]:
		particles(Vector3(at.x,at.y-.72,1.88),75,3.,Vector3(1.9,.3,.79),Vector3(.7,2.,0.),25.,Color(3.,.69,.12,.87),Vector2(.019,.036))
		glow(Vector3(at.x,at.y+.15,1.79),Color("ff5522"),1.68,3.47)
	weather=particles(Vector3(-4,6,0),2350,1.,Vector3(13,1,7),Vector3(-2,-16,0),3.,Color(.6,.82,1,.13),Vector2(.007,.167))
	reset()

func reset():
	for b in boxes:
		b.show()
	for sh in shards: sh.queue_free()
	shards.clear()
	native=ClassDB.class_exists("FoundryPhysics") and ClassDB.class_call_static("FoundryPhysics","reset_world").x>0
	if not native:push_warning("PhysX unavailable, using break effects only")
	if native:
		for a in [Vector3(-1,-.5,6),Vector3(15,1.5,6),Vector3(27,4.9,8)]:
			ClassDB.class_call_static("FoundryPhysics","add_floor",Vector3(a.x,a.y,0),Vector3(a.z,.5,2.16))

func break_at(pos,dir,reach):
	var broken=false
	for b in boxes:
		var delta=b.position-pos
		if b.visible and absf(delta.y)<1.44 and delta.x*dir>=-.55 and delta.x*dir<=reach+.37:
			b.hide()
			broken=true
			if native:
				for i in 16:
					var node=MeshInstance3D.new()
					node.mesh=BoxMesh.new()
					node.mesh.size=Vector3(.199,.44,.19)
					node.mesh.material=meshes.Crate.surface_get_material(i%meshes.Crate.get_surface_count())
					node.position=b.position+Vector3((i%4-1.5)*.216,.247+.46*(i%2),(-1.5+floori(i/4.))*.216)
					add_child(node)
					shards.append(node)
					ClassDB.class_call_static("FoundryPhysics","spawn",node.position,node.mesh.size*.5,Vector3(dir*randf_range(.8,5),randf_range(1,6),randf_range(-3,3)))
	return broken

func advance(dt,hero):
	flicker+=dt
	weather.position=hero+Vector3.UP*6
	for j in cogs.size():
		cogs[j].rotation.z+=dt*(.28 if j%2 else -.132)
	for item in lamps:
		item.rotation.z=.074*sin(flicker*2.1+item.position.x)
	if native and not shards.is_empty():
		ClassDB.class_call_static("FoundryPhysics","step")
		for i in shards.size():
			var key=Vector3(i,0,0)
			shards[i].position=ClassDB.class_call_static("FoundryPhysics","position",key)
			var v:Vector3=ClassDB.class_call_static("FoundryPhysics","rotation",key)
			shards[i].quaternion=Quaternion(v.x,v.y,v.z,sqrt(maxf(0.,1.-v.length_squared()))).normalized()

func _exit_tree():
	if native: ClassDB.class_call_static("FoundryPhysics","clear_world")

func steam(at):
	var jet=particles(at,28,2.9,Vector3(.16,.07,.13),Vector3(.69,1.36,.06),17.,Color(.64,.81,.87,.099),Vector2(1.8,1.54))
	var radial=GradientTexture2D.new()
	radial.gradient=Gradient.new()
	radial.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.39),Color.TRANSPARENT])
	radial.gradient.offsets=PackedFloat32Array([0,.44,1])
	radial.fill=GradientTexture2D.FILL_RADIAL
	radial.fill_from=Vector2(.5,.5)
	radial.fill_to=Vector2(.5,1)
	jet.draw_pass_1.material.albedo_texture=radial
	var fade=GradientTexture1D.new()
	fade.gradient=Gradient.new()
	fade.gradient.colors=PackedColorArray([Color.TRANSPARENT,Color.WHITE,Color.TRANSPARENT])
	fade.gradient.offsets=PackedFloat32Array([0,.24,1])
	jet.process_material.color_ramp=fade
	var expand=CurveTexture.new()
	expand.curve=Curve.new()
	expand.curve.add_point(Vector2(0,.17))
	expand.curve.add_point(Vector2(1,1))
	jet.process_material.scale_curve=expand
