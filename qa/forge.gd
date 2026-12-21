extends SceneTree

var g
var errors=[]
var visual=DisplayServer.get_name()!="headless"

func _initialize():call_deferred("go")

func check(ok,label):
	if not ok:errors.append(label)
	print("PASS " if ok else "FAIL ",label)

func frames(n):
	for i in n:await physics_frame

func chapter(label):
	print("FORGE ",Engine.get_physics_frames()," ",label)

func snap(label):
	if visual:RenderingServer.frame_post_draw.connect(save.bind(label),CONNECT_ONE_SHOT)

func save(label):
	root.get_texture().get_image().save_png("res://qa/forge_"+label+".png")

func button(code):
	var e=InputEventJoypadButton.new()
	e.button_index=code
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func key(code,echo=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.echo=echo
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func trigger(axis=JOY_AXIS_TRIGGER_LEFT):
	var e=InputEventJoypadMotion.new()
	e.axis=axis
	e.axis_value=1.
	g._input(e)
	e.axis_value=0.
	g._input(e)

func setup():
	g.practice("dummy")
	g.training=false
	g.debug_shapes=false
	g.hero.position.x=-1.08
	g.foe.hp=490
	g.foe.max=490
	g.foe.armor=500.
	g.cam_base=Vector3(-.2,2.37,9.3)
	g.pad=true

func go():
	g=load("res://stage.tscn").instantiate()
	# Never overwrite player progress, even if this script is run by hand.
	g.arts.progress_file="user://qa_forge.cfg"
	g.book.settings_file="user://qa_forge_settings.cfg"
	check(ConfigFile.new().save(g.arts.progress_file)==OK,"isolated forge save")
	root.add_child(g)
	g.set_process_input(false)
	if visual:root.unfocusable=true
	await frames(16)
	setup()
	check(g.arts.levels==[0,0,0],"fresh save")
	chapter("断魂双刀 +0")
	await frames(14)
	trigger()
	await frames(4)
	check(g.arts.kind<0 and g.arts.pure==300,"LT waits for chord")
	await frames(5)
	check(g.arts.kind==1 and g.arts.pure==200,"LT at +0 spends one cell")
	await frames(86)
	setup()
	chapter("锁定不扣气")
	await frames(10)
	trigger()
	await frames(2)
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	await frames(12)
	check(g.mode=="idle" and g.arts.pure==300 and not g.guarding and "+20" in g.ui.hint,"locked chord has no fallback")
	snap("locked")
	await frames(41)
	chapter("兵器强化")
	button(JOY_BUTTON_BACK)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	await frames(35)
	check(g.book.page==3 and g.book.tab==0 and g.book.row==1,"opened equipped weapon")
	snap("start")
	for i in 19:
		button(JOY_BUTTON_Y)
		await frames(4)
	check(g.arts.levels==[0,19,0] and g.events.is_empty(),"Y upgrades only selected weapon")
	snap("19")
	await frames(39)
	button(JOY_BUTTON_B)
	key(KEY_Q)
	key(KEY_CTRL)
	await frames(14)
	check(g.arts.pure==300 and g.mode=="idle" and not g.guarding,"locked +19 Q then Ctrl consumes chord")
	await frames(37)
	chapter("双刀 +20")
	button(JOY_BUTTON_BACK)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	await frames(23)
	button(JOY_BUTTON_Y)
	await frames(13)
	check(g.arts.levels==[0,20,0],"Y unlocks at +20")
	snap("20")
	await frames(46)
	button(JOY_BUTTON_Y)
	button(JOY_BUTTON_DPAD_DOWN)
	await frames(24)
	check(g.book.row==2 and g.hero.style==1 and g.arts.levels==[0,20,0],"level capped and preview separate")
	snap("preview")
	await frames(26)
	button(JOY_BUTTON_DPAD_UP)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	button(JOY_BUTTON_DPAD_UP)
	await frames(26)
	check(g.book.row==2 and "已解锁" in g.book.details(g)[1],"martial page shows unlocked art")
	snap("unlocked_art")
	await frames(46)
	button(JOY_BUTTON_B)
	await frames(8)
	check(g.mode=="idle" and g.events.is_empty(),"Y and RT did not leak")
	chapter("血影回旋")
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	trigger()
	await frames(6)
	check(g.arts.kind==2 and g.arts.pure==100 and not g.guarding,"RT first succeeds on +20")
	await frames(133)
	chapter("独立进度")
	setup()
	button(JOY_BUTTON_DPAD_LEFT)
	await frames(12)
	check(g.hero.style==2 and not g.arts.unlocked(2),"swap to unenhanced weapon")
	trigger()
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	await frames(10)
	check(g.arts.pure==300 and g.mode=="idle" and not g.guarding and g.arts.pending==0.,"LT+RT with locked weapon spends nothing")
	await frames(36)
	button(JOY_BUTTON_BACK)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	button(JOY_BUTTON_RIGHT_SHOULDER)
	await frames(25)
	check("强化至 +20" in g.book.details(g)[1],"martial page shows locked weapon")
	snap("locked_art")
	await frames(32)
	chapter("结束")
	button(JOY_BUTTON_LEFT_SHOULDER)
	button(JOY_BUTTON_DPAD_DOWN)
	key(KEY_F)
	key(KEY_F,true)
	check(g.arts.levels==[0,20,1],"F upgrades once and ignores echo")
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	key(KEY_F)
	button(JOY_BUTTON_Y)
	check(g.arts.levels==[0,20,1] and g.events.is_empty(),"accessories cannot forge")
	button(JOY_BUTTON_B)
	g.book.save_settings(g)
	g.arts.levels.fill(0)
	g.book.load_settings(g)
	check(g.arts.levels==[0,20,1],"all weapons reload independently")
	setup()
	g.arts.pure=199
	key(KEY_X)
	await frames(10)
	check(g.mode=="idle" and g.arts.pure==199,"unlocked but insufficient energy")
	g.arts.pure=200
	key(KEY_X)
	await frames(5)
	check(g.arts.kind==2 and g.arts.pure==0,"keyboard ultimate at +20")
	setup()
	button(JOY_BUTTON_DPAD_RIGHT)
	await frames(3)
	trigger()
	await frames(3)
	trigger(JOY_AXIS_TRIGGER_RIGHT)
	await frames(11)
	check(g.hero.style==0 and g.arts.pure==300 and g.mode=="idle","single blade remains locked after other upgrades")
	var edited=ConfigFile.new()
	edited.set_value("forge","fang",-3)
	edited.set_value("forge","hooks",26)
	edited.set_value("forge","cleaver","bad")
	check(edited.save(g.arts.progress_file)==OK,"write malformed fixture")
	g.arts.load_forge()
	check(g.arts.levels==[0,20,0],"save values bounded per weapon")
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	await frames(12)
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
