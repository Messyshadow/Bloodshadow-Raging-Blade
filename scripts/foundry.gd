extends Node3D

var meshes = {}
var cogs = []
var mist_nodes=[]
var lamps = []
var boxes = []
var shards = []
var native = false
var lens
var weather
var flicker = 0.
var stash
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
	glow(item.position+Vector3(0,-.18,.28),Color("ff631e"),1.15*size,3.55*size)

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
		var costume=key.begins_with("Shade") or key.begins_with("Warden") or key in ["Glaive","Coat","Gorget","Pilgrim","Crest","Veil"]
		var mesh=meshes[key]
		for j in mesh.get_surface_count():
			var mat=mesh.surface_get_material(j)
			if mat.emission_enabled:
				if costume or key in ["Fang","Hook","Cleaver"]:continue
				if not aged.has(mat):
					mat.emission_energy_multiplier*=.34 if key=="Kiln" else .398
					aged[mat]=mat
				continue
			var id=str(mat.get_instance_id(),"/",costume,"/",key=="Quay","/",key in ["Keep","Pagoda","Spires","Crag"])
			if not aged.has(id):
				var shader=ShaderMaterial.new()
				shader.shader=preload("res://assets/aged.gdshader")
				shader.set_shader_parameter("tint",mat.albedo_color)
				shader.set_shader_parameter("wear",wear)
				shader.set_shader_parameter("metal",mat.metallic)
				shader.set_shader_parameter("polish",mat.roughness)
				shader.set_shader_parameter("backdrop",key not in ["Quay","Stairs","Crate","Ladder"])
				shader.set_shader_parameter("distant",key in ["Keep","Pagoda","Spires","Crag"])
				shader.set_shader_parameter("paving",key=="Quay")
				shader.set_shader_parameter("costume",costume)
				aged[id]=shader
			mesh.surface_set_material(j,aged[id])
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://assets/night.gdshader")
	env.sky.sky_material=sky_mat
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("9eb1ce")
	env.ambient_light_energy= .465
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.91
	env.glow_enabled=true
	env.glow_intensity= .26
	env.glow_bloom=.07
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_sky_affect=0.
	env.fog_depth_begin=10.8
	env.fog_depth_end=61.
	env.fog_density=.87
	env.fog_depth_curve=.92
	env.fog_light_color=Color("788da7")
	env.fog_light_energy=.58
	env.ssao_enabled=true
	env.ssr_enabled=true
	env.ssr_max_steps=64
	var world=WorldEnvironment.new()
	world.environment=env
	world.camera_attributes=CameraAttributesPractical.new()
	lens=world.camera_attributes
	world.camera_attributes.dof_blur_far_enabled=true
	world.camera_attributes.dof_blur_far_distance=12.
	world.camera_attributes.dof_blur_far_transition=10.
	world.camera_attributes.dof_blur_amount= .009
	add_child(world)
	for j in 2:
		var sun=DirectionalLight3D.new()
		sun.rotation_degrees=[Vector3(-46,147,0),Vector3(-37,-36,0)][j]
		sun.light_color=[Color("d1e9f7"),Color("eedace")][j]
		sun.light_energy=[1.96,.68][j]
		sun.shadow_enabled=j==0
		sun.directional_shadow_max_distance=28
		add_child(sun)
	# Three depths of architecture, with clear gaps around the dueling spaces.
	for i in range(-3,10):
		prop("Spires",i*21,-10+sin(i)*2,-34,1.05)
	for x in [-18.,-4.,11.,22.,38.,55.]:
		var h=clampf((x-7.)*.24,0.,5.)
		prop("Pagoda",x,h-4.6,-32-2.*sin(x),1.26+.31*cos(x)).rotation.y=.32
	for i in range(-2,14):
		var x=i*12.+5.35
		var h=clampf((x-6.)*.22,0.,7.4)+clampf((x-75.)*.074,0.,6.)
		var top=h+3.36+cos(i*3.)*1.26
		prop("Crag",x,top,-18.,1.37).rotation.y=i*.49
		prop("Crag",x+1.3,top+.84,-24.,1.44)
		for ridge in 4:
			var toe=Vector3(x-2.87+ridge*1.76,top-1.86-.98*sin(ridge*4.12+i),-14.1)
			var rock=prop("Crag",toe.x,toe.y,toe.z,.41)
			rock.scale.y=.91
			rock.rotation.y=ridge*1.57
			prop("Maple",toe.x,toe.y-.17,toe.z,.22+.096*sin(ridge))
			if ridge%2==0:prop("Keep",toe.x+.284,toe.y-.09,toe.z,.32)
		prop("Keep",x+.82,top+.8,-24.,1.25).rotation.y=.26
		prop("Pagoda",x+2.9,top+.4,-24.5,.47).rotation.y=.18
		prop("Keep",x-.16,top+.12,-18.1,.89).rotation.y=.12
		for q in [-1.,1.]:
			prop("Keep",x+2.34*q,top-.51,-18.4,.59).rotation.y=q*.23
			prop("Maple",x+2.18*q,top-.41,-17.07,.41)
			prop("Pennant",x+.82*q,top-.35,-12.96,1.22+.21*q)
			ravine(Vector3(x+q*3.,top-1.05,-13.57),wear,1.38 if q<0 else 1.07)
		var bridge=prop("Skywalk",x+6.,h+2.55,-17.9,1.11)
		bridge.rotation.z=-.182*cos(3.*i)
		steam(Vector3(x+3.,h+.51,-9.))
	for row in [Vector2(-9.13,0.),Vector2(8.52,1.74),Vector2(19.2,5.4),Vector2(34.35,5.4)]:
		prop("Crag",row.x,row.y-.31,-7.41,.99)
		for level in 2:
			var wall=prop("Quay",row.x,row.y-.35-level*1.62,-4.16)
			wall.scale=Vector3(1.611,1.15,.757)
		prop("House",row.x,row.y-.49,-3.64,1.01)
		for delta in [-2.64,-1.58,1.58,2.64]:
			lantern(row.x+delta,row.y+3.11,-1.77,.65)
		prop("Chain",row.x+3.43,row.y+2.45,-1.71,1.23)
		prop("Chain",row.x-3.43,row.y+2.28,-1.68,1.29)
		prop("Pennant",row.x+3.,row.y+4.48,-1.97,.71)
		prop("Reeds",row.x+2.86,row.y,1.38,1.02)
	for x in [-13.,-7.6,7.,16.8,24.,35.,44.]:
		var y=0 if x<6 else (2. if x<19 else 5.4)
		prop("House",x,y-5.73,-12.5,1.16).rotation.y=.24*sin(x)
		prop("House",x,y-10.47,-12.5,1.16)
		steam(Vector3(x-.67,y-1.,-6.25))
	for row in [Vector3(-9.16,0,1.46),Vector3(7.41,0,1.3),Vector3(18.4,2,1.1),Vector3(33.7,5.4,1.48)]:
		var tree=prop("Maple",row.x,row.y-.79,-4.4,row.z)
		tree.rotation.y=PI if row.z<1 else 0.
		tree.rotation.z=.128 if row.z<1 else -.084
		particles(Vector3(row.x-1.,row.y+4.77,-1.4),86,6.,Vector3(3,.32,1.37),Vector3(.91,-1.21,.08),16.,Color(.44,.034,.013,.91),Vector2(.061,.024))
		mist_nodes.append(particles(Vector3(row.x,row.y+.26,-3.8),16,4.,Vector3(2.95,.38,1.26),Vector3(.66,.18,.01),11.,Color(.54,.62,.71,.168),Vector2(8.65,2.15)))
		fog_texture(mist_nodes.back())
	for row in [Vector2(8.34,2),Vector2(32.8,5.4)]:
		var gate=prop("Gate",row.x,row.y,-5.89,1.12)
		inscription("烬 雨 关",gate.position+Vector3(0,5.26,.48),.5,Color("af8756"))
		lantern(row.x+1.79,row.y+3.68,-5.15,.69)
		cable(Vector3(row.x-2.8,row.y+4.72,-5.4),Vector3(row.x+4.25,row.y+5.68,-6.08),1.1)
	for row in [Vector2(-5.,0),Vector2(3.,0),Vector2(11.,2),Vector2(17.,2),Vector2(22.,5.4),Vector2(30.,5.4)]:
		prop("Shrine",row.x,row.y,-1.51,.65)
		glow(Vector3(row.x,row.y+.94,-1.2),Color("ff7731"),1.34,2.18)
		prop("Reeds",row.x+.38,row.y,-1.37,.83)
		prop("Reeds",row.x-.6,row.y,1.92,.66)
		prop("Ivy",row.x+.62,row.y-.068,-1.83,.97)
	for row in [Vector2(6.1,.12),Vector2(18.,2.15),Vector2(33.,5.83)]:
		cogs.append(prop("Wheel",row.x,row.y-1.27,-3.87,.83))
		steam(Vector3(row.x,row.y-.59,-3.03))
	for i in 3:
		prop("Quay",-5+i*4,0,0)
		prop("Parapet",-5+i*4,0,-1.8)
	prop("Stairs",5,0,0)
	for i in 3:
		prop("Quay",11+i*4,2,0)
		prop("Parapet",11+i*4,2,-1.8)
	for i in 4:
		prop("Quay",21+i*4,5.4,0)
		prop("Parapet",21+i*4,5.4,-1.8)
	for i in range(10):
		var x=[-5.,-1.,3.,11.,15.,19.,21.,25.,29.,33.][i]
		var y=0. if i<3 else 2. if i<6 else 5.4
		prop("Ivy",x,y-.04,2.037)
		if i not in [1,2,3,4]:prop("Vault",x,y-5.35,1.37)
		lantern(x-1.07,y-3.31,1.73,.56)
	for x in [2.9,10.7]:
		prop("Hatch",x,0 if x<5 else 2,0.)
		prop("Ladder",x,-5.35,-.86)
		if x>5:prop("Ladder",x,-1.79,-.86)
	for i in range(4):
		var x=.9+4.*i
		prop("Quay",x,-5.35,0)
		prop("Vault",x,-5.35,-1.7)
		lantern(x+1.1,-3.16,-1.45,.91)
		prop("Chain",x-1.23,-3.31,-1.14,1.1)
		glow(Vector3(x,-4.14,.9),Color("ff9438"),1.47,3.77)
	stash=prop("Shrine",6.8,-5.35,-.57,.8)
	glow(Vector3(6.8,-4.22,0),Color("77dcff"),2.6,2.14)
	east_bridge(wear)
	north_pass(wear)
	prop("Ladder",18.47,2,-.43)
	glow(Vector3(18.4,4,.25),Color("ffa753"),2.,3.5)
	for at in [Vector2(-5.6,0),Vector2(3.88,0),Vector2(10.06,2),Vector2(16.82,2),Vector2(21,5.4),Vector2(30.63,5.4)]:
		boxes.append(prop("Crate",at.x,at.y,.05))
	for at in [Vector2(-6,0),Vector2(6,.4),Vector2(15,2),Vector2(24,5.4),Vector2(32,5.4)]:
		particles(Vector3(at.x,at.y-.72,1.88),19,3.,Vector3(1.9,.3,.79),Vector3(.7,2.,0.),25.,Color(1.19,.26,.05,.73),Vector2(.011,.018))
		glow(Vector3(at.x,at.y+.15,1.79),Color("fe4922"),.64,3.47)
	weather=particles(Vector3(-4,6,0),1670,1.,Vector3(13,1,7),Vector3(-2,-16,0),3.,Color(.62,.79,.85,.23),Vector2(.004,.112))
	reset()

func reset():
	for b in boxes:
		b.show()
	for sh in shards: sh.queue_free()
	shards.clear()
	native=ClassDB.class_exists("FoundryPhysics") and ClassDB.class_call_static("FoundryPhysics","reset_world").x>0
	if not native:push_warning("PhysX unavailable, using break effects only")
	if native:
		for a in [Vector3(-1,-.5,6),Vector3(15,1.5,6),Vector3(27,4.9,8),Vector3(57,6.9,18),Vector3(93,8.9,14),Vector3(125,10.9,14),Vector3(149,12.9,6)]:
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
	weather.visible=hero.y>-2.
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
	var jet=particles(at,28,2.9,Vector3(.16,.07,.13),Vector3(.69,1.36,.06),17.,Color(.56,.66,.71,.062),Vector2(1.8,1.54))
	fog_texture(jet)

func fog_texture(jet):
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

func set_focus(amount):
	lens.dof_blur_far_distance=lerpf(12.,4.8,amount)
	lens.dof_blur_far_transition=lerpf(10.,5.,amount)
	lens.dof_blur_amount=lerpf(.009,.074,amount)

func ravine(at,wear,width):
	var cascade=MeshInstance3D.new()
	add_child(cascade)
	cascade.position=at+Vector3.DOWN*5.3
	cascade.mesh=QuadMesh.new()
	cascade.mesh.size=Vector2(width,10.6)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://assets/ravine.gdshader")
	mat.set_shader_parameter("spray",wear)
	cascade.material_override=mat
	cascade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func east_bridge(wear):
	prop("Stairs",35,5.4,0)
	for i in 9:
		var x=41.+4.*i
		prop("Quay",x,7.4,0)
		prop("Ivy",x,7.36,2.05)
		prop("Parapet",x,7.4,-1.82)
		prop("Vault",x,2.05,1.32)
		lantern(x-.78,4.61,1.82,.55)
		if i%3==0:
			prop("Shrine",x,7.4,-1.31,.72)
			prop("Reeds",x+.69,7.4,1.8,.74)
			boxes.append(prop("Crate",x-.66,7.4,.12))
			glow(Vector3(x,8.46,-1.),Color("ff7728"),1.74,3.21)
	for x in [39.7,51.,62.1,75.1]:
		prop("Maple",x,6.84,-4.83,1.11).rotation.y=.86*x
		prop("House",x,5.45,-8.4,1.27)
		prop("Crag",x,5.33,-8.41,1.38)
		prop("Pennant",x-.85,11.84,-2.08,.84)
		for side in [-1.,1.]:
			prop("Chain",x+side*1.64,10.21,-2.35,1.34)
			prop("Keep",x+side*2.84,3.07,-11.3,.98)
			lantern(x+side*2.14,10.07,-4.68,.68)
		cable(Vector3(x-4.,12.73,-2.62),Vector3(x+4.,12.73,-2.62),.88)
		var mist=particles(Vector3(x,7.75,-4.),21,6.,Vector3(4.8,.4,1.),Vector3(.64,.09,.1),12.,Color(.52,.64,.72,.139),Vector2(8.7,2.17))
		fog_texture(mist)
	for x in [42.1,59.2,60.4,70.7]:
		ravine(Vector3(x,12.72,-11.85),wear,1.77)
		steam(Vector3(x,6.62,-8.5))
	for x in [37.,63.,74.]:
		prop("Gate",x,7.36,-4.77,1.02)
		for side in [-1.,1.]:lantern(x+side*1.7,10.88,-4.13,.84)
		inscription("听 瀑 台" if x<60. else "镇 关 楼",Vector3(x,12.16,-4.32),.431,Color("ceae7b"))

# Three elevated runs. Keep the centre of each fighting space open for silhouettes.
func north_pass(wear):
	for district in 3:
		var start=75.+32.*district
		var y=9.4+2.*district
		prop("Stairs",start,y-2.,0.)
		prop("Crag",start+.72,y-2.04,-6.16,1.59)
		for i in (3 if district==2 else 7):
			var x=start+6.+i*4.
			prop("Quay",x,y,0)
			prop("Ivy",x,y-.04,2.05)
			prop("Parapet",x,y,-1.79)
			prop("Vault",x,y-5.35,1.34)
			if i%2==0:
				lantern(x-.65,y-2.87,1.78,.64)
			if i in [0,3,6]:
				prop("Reeds",x-.52,y,1.86,.76)
				prop("Shrine",x,y,-1.36,.72)
				if i==3 or (i==0 and district!=2):boxes.append(prop("Crate",x-.92,y,.07))
				glow(Vector3(x,y+.85,-1.),Color("ff742a"),1.27,2.89)
			if i%3==0:
				prop("Maple",x-1.86,y-.64,-5.53,1.23).rotation.y=x*.29
				prop("House",x-2.,y-3.46,-10.74,1.46).rotation.y=sin(x)*.39
				prop("Chain",x-1.3,y+4.26,-3.4,1.7)
			if district==0:
				if i in [1,2,5]:
					ravine(Vector3(x-1.,y+5.66,-10.6),wear,2.87)
					steam(Vector3(x-1.,y-.77,-9.7))
				if i in [2,4]:prop("Skywalk",x,y+2.11,-13.67,1.25).rotation.z=.13
			elif district==1:
				var a=Vector3(x-2.,y+5.47,-4.)
				cable(a,a+Vector3.RIGHT*4.,.69)
				lantern(x,y+4.39,-4.,.68)
				if i%2==0:
					prop("Keep",x,y-3.24,-9.6,1.21)
					prop("Pennant",x+.7,y+4.76,-2.66,1.21)
					steam(Vector3(x-.72,y-.46,-5.))
			else:
				prop("Keep",x,y-3.01,-10.,1.53)
				prop("Pennant",x,y+5.29,-4.3,1.5)
				particles(Vector3(x,y-.56,1.02),27,2.6,Vector3(2.,.2,.7),Vector3(.21,2.16,.01),23.,Color(1.24,.41,.1,.79),Vector2(.01,.021))
		var gate_x=start+4.86
		prop("Gate",gate_x,y-.17,-4.72,1.15)
		inscription(["渡 鸦 坞","断 魂 渡","天 门 关"][district],Vector3(gate_x,y+5.26,-4.29),.49,Color("e3b97e"))
		for side in [-1.,1.]:
			lantern(gate_x+side*1.78,y+3.85,-4.18,.82)
			prop("Chain",gate_x+side*2.33,y+3.,-3.51,1.19)
		for j in (1 if district==2 else 3):
			var low=particles(Vector3(gate_x+5.+9.*j,y+.22,-3.94),18,4.8,Vector3(4.74,.39,.59),Vector3(.62,.08,.17),12.,Color(.51,.61,.72,.117),Vector2(6.67,1.4))
			fog_texture(low)
	prop("Gate",154.,13.4,-2.88,1.27)
	prop("Pagoda",150.6,12.54,-16.47,1.9)
	for side in [-1.,1.]:
		lantern(154.+side*2.19,17.31,-2.24,.93)
		prop("Crag",154.+side*2.8,11.81,-6.84,1.26)
