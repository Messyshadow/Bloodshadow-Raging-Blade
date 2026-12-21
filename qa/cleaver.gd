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
func save(key):root.get_texture().get_image().save_png("res://qa/"+key+".png")
func mark(key):print("CHAPTER ",Engine.get_physics_frames()," ",key)
func frames(n):
	for i in n:await physics_frame

func button(b):
	var e=InputEventJoypadButton.new()
	e.button_index=b
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
func place(w,gap,hidden=false):
	g.restart()
	g.wave=w
	g.upper=w>=2
	g.active=true
	g.squad.begin(g)
	var x=g.foe.body.position.x-gap
	g.hero.position=Vector3(x,g.ground(x),0.)
	g.cam_base=g.hero.position+Vector3(gap*.5,2.21,9.46)
	g.explored=x
	g.pad=true
	# Isolate one opponent so escorts cannot take the intended attack window.
	for e in g.squad.active:
		if e!=g.foe:e.body.hide()
	g.squad.deployed=true
	if not hidden:g.stealth.alert(g)
	g.foe.body.facing=1. if hidden else -1.
	g.foe.body.animate(0.)
	g.hero.animate(0.)


func switch_blade(gap,side):
	place(0,gap)
	g.foe.hp=360
	g.foe.max=360
	g.foe.limit=400.
	g.foe.armor=400.
	g.hero.position.x=g.foe.body.position.x-gap*side
	g.hero.facing=side
	g.foe.body.facing=-side
	g.cam_base.x=g.hero.position.x+side*.65
	g.hero.animate(0.)
	g.foe.body.animate(0.)
	g.enemy_state("dummy",100.)
	button(JOY_BUTTON_DPAD_LEFT)
	await frames(11)
	check(g.hero.style==2 and g.arts.pure==0,"switch from starting weapon")

func dive(gap,side,ticks,label):
	await switch_blade(gap,side)
	await frames(21 if ticks>20 else 13)
	mark(label)
	button(JOY_BUTTON_A)
	await frames(ticks)
	button(JOY_BUTTON_Y)
	await frames(1)
	check(g.mode=="slash" and g.flight.in_dive and g.move.name=="Dive" and g.move.length==1.4,"cleaver uses plunge "+label)
	var prior=0.
	var speed=0.
	var frames_down=0
	var land_tick=-1
	var direct_hits=0
	var prior_hp=360
	var smooth=true
	var grip_error=0.
	var high=ticks>20
	var take=high and side>0. and gap<3.
	for f in 82:
		await physics_frame
		grip_error=maxf(grip_error,g.hero.swords[1].global_position.distance_to(g.hero.swords[0].to_global(Vector3(-.19,0.,0.))))
		if g.foe.hp<prior_hp:
			check(g.foe.body.crushed<.25,"contact before collapse")
			prior_hp=g.foe.hp
			direct_hits+=1
		if g.mode=="land":
			land_tick=f
			if take:snap("cleaver_floor")
			break
		smooth=smooth and g.hero.phase>=prior and g.hero.position.y>=g.ground(g.hero.position.x)
		prior=g.hero.phase
		if g.flight.descent>0.:
			smooth=smooth and -g.vz>=speed
			speed=-g.vz
			frames_down+=1
		if take and f in [8,15,19]:snap("cleaver"+str(f))
	var damage=360-g.foe.hp
	print("CLEAVER ",label," grip error ",grip_error," speed ",g.flight.landing_speed," ticks ",land_tick," peak ",g.flight.peak," damage ",damage," contacts ",direct_hits," qi ",g.arts.pure)
	check(smooth and land_tick>0 and frames_down>1 and g.hero.pose=="land","descends until actual ground "+label)
	check(g.flight.landing_speed>(24. if high else 7.),"downward speed "+label)
	check(direct_hits==(1 if gap<3. else 0) and damage==(54 if gap<3. else 0),"no double hit "+label)
	check(g.energy==100 and g.arts.pure==((8 if high else 10) if gap<3. else 0),"free heavy and one award "+label)
	check(g.freeze>.07 if gap<3. else g.freeze<=0.,"hitstop only on contact "+label)
	await frames(11)
	if gap<3.:check(g.foe.body.crushed>.56,"cleaver drives target down")
	check(grip_error<.024 and g.hero.swords[1].global_position.distance_to(g.hero.swords[0].to_global(Vector3(-.19,0.,0.)))<.024,"shared grip through recovery")
	await frames(29)
	check(g.mode=="idle" and g.hero.position.y==g.ground(g.hero.position.x),"recovers grounded "+label)

func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	if visual:root.unfocusable=true
	await frames(12)
	mark("初始换武  ·  斩马刀地面重击")
	await switch_blade(1.81,1.)
	await frames(14)
	button(JOY_BUTTON_Y)
	await frames(74)
	check(g.foe.hp==308 and g.mode=="idle" and g.energy==100,"ground cleaver single hit")
	await dive(1.85,1.,29,"最高点下劈  ·  双手压刀")
	await dive(1.43,-1.,7,"反向低跳  ·  短蓄力下劈")
	mark("结束")
	await dive(4.24,1.,29,"whiff")
	await dive(1.74,-1.,26,"reverse")
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	await frames(12)
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
