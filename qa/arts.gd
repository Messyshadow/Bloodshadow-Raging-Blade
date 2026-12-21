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
func button(index):
	var e=InputEventJoypadButton.new()
	e.button_index=index
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
func trigger(axis,amount=1.):
	var e=InputEventJoypadMotion.new()
	e.axis=axis
	e.axis_value=amount
	g._input(e)
func wait_frames(count):
	for i in count:await physics_frame
func place(kind="dummy"):
	g.practice(kind)
	g.debug_shapes=false
	g.training=false
	g.hero.position.x=-1.04
	g.cam_base=Vector3(-.16,2.44,9.3)
	g.foe.hp=185
	g.foe.max=185
	g.foe.armor=120.
	g.pad=true

func go():
	g=load("res://stage.tscn").instantiate()
	g.book.settings_file="user://qa_arts_settings.cfg"
	g.arts.progress_file="user://qa_arts_forge.cfg"
	check(ConfigFile.new().save(g.book.settings_file)==OK,"isolated settings save")
	root.add_child(g)
	g.set_process_input(false)
	if visual:root.unfocusable=true
	await wait_frames(15)
	place()
	await wait_frames(8)
	var start=g.timer
	print("MENU ",Engine.get_physics_frames())
	button(JOY_BUTTON_START)
	await wait_frames(24)
	snap("pause")
	await wait_frames(20)
	check(g.book.tab==1 and g.paused,"start / settings")
	button(JOY_BUTTON_A)
	g.no_shake=false
	g.book.load_settings(g)
	check(g.no_shake,"saved shake setting")
	button(JOY_BUTTON_A)
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	check(g.book.tab==2,"RT controls")
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_DPAD_DOWN)
	check(g.book.items(g)[g.book.row]=="潜行" and "LS" in g.book.details(g)[0] and "C" in g.book.details(g)[0],"controls teach ambush")
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.)
	await wait_frames(26)
	snap("journal_sneak")
	await wait_frames(11)
	button(JOY_BUTTON_B)
	button(JOY_BUTTON_BACK)
	check(g.book.page==1 and g.paused,"view map")
	snap("journal_map")
	await wait_frames(40)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	print("GEAR ",Engine.get_physics_frames())
	await wait_frames(22)
	snap("gear")
	trigger(JOY_AXIS_RIGHT_X,.74)
	await wait_frames(66)
	trigger(JOY_AXIS_RIGHT_X,0.)
	button(JOY_BUTTON_RIGHT_STICK)
	trigger(JOY_AXIS_RIGHT_X,-.72)
	await wait_frames(48)
	snap("weapon")
	await wait_frames(24)
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_A)
	await wait_frames(39)
	button(JOY_BUTTON_RIGHT_STICK)
	trigger(JOY_AXIS_RIGHT_X,0.)
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.)
	await wait_frames(32)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	print("TALENT ",Engine.get_physics_frames())
	await wait_frames(35)
	check(g.book.page==4 and g.timer==start,"RB + freeze")
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_A)
	check(g.arts.talent==1,"talent")
	trigger(JOY_AXIS_TRIGGER_LEFT)
	check(g.book.tab==1,"LT subpage")
	button(JOY_BUTTON_DPAD_DOWN)
	button(JOY_BUTTON_DPAD_DOWN)
	await wait_frames(24)
	snap("journal_arts")
	await wait_frames(14)
	button(JOY_BUTTON_LEFT_SHOULDER)
	check(g.book.page==3 and g.book.tab==1,"LB page / focus")
	button(JOY_BUTTON_B)
	trigger(JOY_AXIS_TRIGGER_LEFT)
	await wait_frames(9)
	trigger(JOY_AXIS_TRIGGER_LEFT,0.)
	check(g.hero.style==2 and g.arts.pure==300 and g.events.is_empty(),"equip / no trigger bleed")
	for line in [1,0,-1,2]:
		print("BLOCK ",line," ",Engine.get_physics_frames())
		place("blue" if line==1 else "plain")
		g.foe.body.attack_line=line
		Input.action_press("guard")
		g.events.guard=.15
		for i in 62:
			await physics_frame
			if g.mode=="brace" and g.freeze>.055:snap("angle"+str(line))
		check(g.counter.line==line and g.hp==100 and g.energy==75,"angle "+str(line))
		Input.action_release("guard")
	print("BLINK ",Engine.get_physics_frames())
	place()
	g.hero.position.x=-2.6
	Input.action_press("guard")
	g.events.guard=.15
	await wait_frames(14)
	for key in ["east","west","ascend","descend"]:
		var origin=g.hero.position.x
		Input.action_press(key)
		button(JOY_BUTTON_B)
		await physics_frame
		Input.action_release(key)
		await wait_frames(7)
		snap("blink"+key)
		check(g.mode=="blink" and g.hero.pose=="block" and (absf(g.hero.position.z)>.84 if key in ["ascend","descend"] else absf(g.hero.position.x-origin)>.85),"step "+key)
		await wait_frames(21)
		check(g.hero.position.z==0. and g.guarding,"return "+key)
	Input.action_release("guard")
	for style in 3:
		for kind in 3:
			place()
			g.hero.equip(style)
			g.arts.levels[style]=g.arts.MAX_LEVEL if kind==2 else 0
			print("ART ",style," ",kind," ",Engine.get_physics_frames())
			await wait_frames(9)
			trigger(JOY_AXIS_TRIGGER_RIGHT if kind==0 else JOY_AXIS_TRIGGER_LEFT)
			if kind==2:
				await wait_frames(2)
				trigger(JOY_AXIS_TRIGGER_RIGHT)
				trigger(JOY_AXIS_TRIGGER_RIGHT,0.)
			trigger(JOY_AXIS_TRIGGER_RIGHT if kind==0 else JOY_AXIS_TRIGGER_LEFT,0.)
			await wait_frames(8)
			check(g.arts.kind==kind and g.arts.pure==[300,200,100][kind] and g.energy==(75 if kind==0 else 100),"spend %d/%d"%[style,kind])
			var hits=0
			for i in 162:
				await physics_frame
				if g.hit_count>hits:
					hits=g.hit_count
					snap("cut%d%d_%d"%[style,kind,hits])
				if g.mode=="idle":break
			print("HITS ",hits," dmg ",185-g.foe.hp)
			check(hits>0 and g.mode=="idle" and g.arts.kind==-1,"contacts %d/%d"%[style,kind])
			await wait_frames(9)
	print("END ",Engine.get_physics_frames())
	place()
	g.energy=2
	g.arts.pure=0
	g.events.art1=.15
	await physics_frame
	check(g.mode=="idle","empty pool")
	g.events.heavy=.15
	await physics_frame
	check(g.mode=="slash" and g.energy>=2,"free heavy")
	place()
	g.arts.levels[1]=g.arts.MAX_LEVEL
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	await wait_frames(2)
	trigger(JOY_AXIS_TRIGGER_LEFT)
	trigger(JOY_AXIS_TRIGGER_RIGHT,0.)
	trigger(JOY_AXIS_TRIGGER_LEFT,0.)
	await wait_frames(2)
	check(g.arts.kind==2 and not g.guarding and g.arts.pure==100,"RT first chord consumes both triggers")
	place()
	g.arts.levels[1]=g.arts.MAX_LEVEL
	button(JOY_BUTTON_LEFT_SHOULDER)
	trigger(JOY_AXIS_TRIGGER_LEFT)
	trigger(JOY_AXIS_TRIGGER_LEFT,0.)
	await wait_frames(9)
	check(g.arts.kind==1 and g.arts.pure==200,"LB is not a trigger")
	# Pay when the move starts, earn only on a real, unique blade contact.
	for key in ["light","heavy","skill","art1","art2"]:
		place()
		g.arts.levels[1]=g.arts.MAX_LEVEL
		g.hero.position.x=g.foe.body.position.x-7.
		g.arts.pure=230
		g.events[key]=.15
		await physics_frame
		check(g.mode=="slash" and g.energy==(75 if key=="skill" else 100),"ordinary cost "+key)
		await wait_frames(146)
		var cost={"art1":100,"art2":200}.get(key,0)
		print("MISS ",key," ",g.distance()," ",g.foe.hp," ",g.arts.pure," ",g.hero.style)
		check(g.foe.hp==185 and g.arts.pure==230-cost,"miss gives no charge "+key)
	for delay in [5,76]:
		place()
		g.arts.pure=0
		button(JOY_BUTTON_DPAD_RIGHT)
		await wait_frames(delay)
		check(g.hero.style==0 and g.arts.pure==0,"weapon swap alone")
		button(JOY_BUTTON_X)
		await wait_frames(38)
		print("SWAP ",delay," ",g.arts.pure," ",g.foe.hp)
		check(g.foe.hp<185 and g.arts.pure==(10 if delay==5 else 3),"swap hit window "+str(delay))
	for key in ["light","heavy"]:
		place()
		g.arts.pure=0
		g.hero.position.x=g.foe.body.position.x-1.28
		g.events.leap=.15
		await wait_frames(5)
		g.events[key]=.15
		await wait_frames(53)
		print("AIR ",key," ",g.foe.hp," ",g.arts.pure," ",g.move.name," ",g.distance())
		check(g.foe.hp<185 and g.arts.pure==(4 if key=="light" else 8),"air charge "+key)
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	await wait_frames(13)
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
