extends SceneTree
var g
var errors=[]
var visual=DisplayServer.get_name()!="headless"
func _initialize():call_deferred("go")
func check(ok,label):
	if not ok:errors.append(label)
	print("PASS " if ok else "FAIL ",label)
func snap(key):
	if visual:RenderingServer.frame_post_draw.connect(save.bind(key),CONNECT_ONE_SHOT)
func save(key):
	root.get_texture().get_image().save_png("res://qa/"+key+".png")

func place(w,x):
	Input.action_release("east")
	Input.action_release("west")
	Input.action_release("guard")
	g.restart()
	g.wave=w
	g.upper=w>=2
	g.active=true
	g.squad.begin(g)
	g.hero.position=Vector3(x,g.ground(x),0.)
	g.cam_base=g.hero.position+Vector3(0.,2.44,10.13)
	g.explored=x
	print("TAKE ",w," frame ",Engine.get_physics_frames())

func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	if visual:root.unfocusable=true
	for i in 14:await physics_frame
	for style in [2,1,0]:
		place(2,15.9)
		g.upper=false
		g.hero.position.y=2.
		g.hero.facing=-1. if style!=1 else 1.
		g.hero.equip(style)
		g.cam_base=g.hero.position+Vector3(0.,2.44,10.13)
		Input.action_press("guard")
		g.events["guard"]=.15
		for i in 13:await physics_frame
		for key in ["west","east"]:
			Input.action_press(key)
			var lift=[0.,0.]
			var heels=0
			var start=g.hero.position.x
			var planted=0
			var prev=[]
			for i in 54:
				await physics_frame
				if g.hero.heel:heels+=1
				var current=[]
				for foot in 2:
					var p=g.hero.boots[foot].global_position
					current.append(p)
					lift[foot]=maxf(lift[foot],p.y-2.098)
					if i>10 and absf(p.x-prev[foot].x)<.002 and p.y<2.113:planted+=1
				prev=current
				if style==2 and i in [6,13,19,26,33,40,48]:snap("guard"+key+str(i))
			Input.action_release(key)
			print("GUARD ",style," ",key," peak ",lift," plants ",planted," steps ",heels)
			check(g.hero.pose=="block" and absf(start-g.hero.position.x)>1.27 and lift.min()>.105 and heels>=3 and planted>=32,"guard gait "+str(style)+" "+key)
		for i in 19:await physics_frame
		check(g.hero.guard_blend<.01 and absf(g.hero.pace)<.01,"settle "+str(style))
		if visual:break
	place(7,98.25)
	var turns=[]
	var active_ticks=0
	var groups=0
	for i in 295:
		await physics_frame
		if g.foe.state=="wind" and g.foe.slot not in turns:turns.append(g.foe.slot)
		if g.foe.state=="wind" and g.foe.t<.092 and g.foe.t>.067 and g.foe.type!="red":g.events["guard"]=.15
		var attacking=0
		var together=0
		for e in g.squad.active:
			if e.body.visible and absf(g.hero.position.x-e.body.position.x)<4.68:together+=1
			if e.state in ["wind","strike"]:attacking+=1
		groups=maxi(together,groups)
		active_ticks=maxi(active_ticks,attacking)
		if i in [18,39,61,88,127,159,184,246,280]:snap("team"+str(i))
	print("ATTACKERS ",turns," rotations ",g.squad.rotations," count ",groups)
	check(active_ticks==1 and turns.size()>=2 and groups==3,"coordinated group")
	for w in [6,8,9,10]:
		place(w,g.Encounters.X[w]-2.05)
		for i in 62:
			if i==16:g.events["heavy"]=.15
			await physics_frame
			if i in [12,33,45,58]:snap("zone"+str(w)+"f"+str(i))
	check(is_equal_approx(g.RIGHT.back()+6.55,159.) and is_equal_approx(g.ground(152.45),13.4),"extended course")
	place(10,151.96)
	Input.action_press("guard")
	Input.action_press("east")
	g.events["guard"]=.15
	for i in 36:await physics_frame
	check(is_equal_approx(g.hero.position.x,152.45) and g.hero.guard_blend==0.,"wall no treadmill")
	Input.action_release("east")
	Input.action_release("guard")
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 12:await process_frame
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
