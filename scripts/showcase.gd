extends RefCounted

var view:SubViewport
var pivot:Node3D
var model
var pieces=[]
var yaw=-.72
var spin=0.
var zoom=false

func build(g):
	view=SubViewport.new()
	view.size=Vector2i(736,736)
	view.own_world_3d=true
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	g.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.88
	cam.position=Vector3(0.,.34,4.)
	cam.look_at(Vector3.ZERO)
	cam.current=true
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("cfdbed")
	cam.environment.ambient_light_energy=.65
	for key in [true,false]:
		var lamp=DirectionalLight3D.new()
		view.add_child(lamp)
		lamp.light_color=Color("ffdeb0") if key else Color("a8dfff")
		lamp.light_energy=2.65 if key else 4.6
		lamp.rotation_degrees=Vector3(-31,-37,0) if key else Vector3(-22,148,0)
	pivot=Node3D.new()
	view.add_child(pivot)
	model=g.Actor.new()
	pivot.add_child(model)
	model.assemble(g.stage.meshes,false)
	model.position.y=-.85
	for i in 2:
		var piece=MeshInstance3D.new()
		pivot.add_child(piece)
		pieces.append(piece)

func hide():
	spin=0.
	if view:view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func tick(g,dt,style):
	if not view:build(g)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	yaw+=dt*(spin*2.85+2.25*(float(Input.is_key_pressed(KEY_L))-float(Input.is_key_pressed(KEY_J))))
	pivot.rotation.y=yaw
	model.visible=not zoom
	if model.style!=style:model.equip(style)
	if not zoom:
		model.animate(dt)
	for i in 2:
		var blade=pieces[i]
		blade.visible=zoom and (i==0 or style==1)
		if not blade.visible:continue
		blade.mesh=model.swords[i].mesh
		blade.rotation.z=.91 if i==0 else 2.23
		blade.position=-(blade.basis*blade.mesh.get_aabb().get_center())+Vector3(0.,0.,.058*i)
