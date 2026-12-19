extends SceneTree

var g
var shots={}
var visual=DisplayServer.get_name()!="headless"
var errors=[]
func _initialize():
	call_deferred("start")
func photo(name):
	if not visual or shots.has(name):return
	shots[name]=true
	RenderingServer.frame_post_draw.connect(save.bind(name),CONNECT_ONE_SHOT)
func save(key):
	root.get_texture().get_image().save_png("res://qa/"+key+".png")

func check(test,label):
	if not test:errors.append(label)
	print("PASS " if test else "FAIL ",label)

func press(button):
	var ev=InputEventJoypadButton.new()
	ev.button_index=button
	ev.pressed=true
	Input.parse_input_event(ev)
	ev=ev.duplicate()
	ev.pressed=false
	Input.parse_input_event(ev)

func start():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	for i in 23:await physics_frame
	photo("opening")
	check(g.stage.native,"PhysX ready")
	var swap=0
	var last_wave=-1
	var climbed=false
	var stairs=false
	var switched=false
	var in_cinema=false
	var back=false
	for f in 19800:
		await physics_frame
		if f<78:continue
		if f%1800==0:print("PROGRESS ",f," ",g.wave," ",g.hero.position," foe ",g.foe.body.position," ",g.foe.state," ",g.foe.hp," casualties ",g.squad.defeated)
		if g.ended!="":break
		if g.wave!=last_wave:
			print("WAVE ",g.wave," hp ",g.hp," frame ",f," pos ",g.hero.position)
			last_wave=g.wave
			if g.wave>0:
				back=g.cam.position.z>9.
				press(JOY_BUTTON_DPAD_LEFT)
				swap+=1
		if g.mode=="cinema":
			if g.executions>2 and g.remaining<2.03 and g.wave<10:press(JOY_BUTTON_B)
			in_cinema=in_cinema or g.cam.position.z<5
			if g.remaining<1.84:photo("bind")
			if g.remaining<1.46:photo("finisher")
			if g.remaining<1.23:photo("execute")
			if g.remaining<.39:photo("after")
			if g.wave==10 and g.remaining<1.23:photo("boss_cut")
			continue
		var e=g.foe
		var beat=e.state=="wind"
		var red=e.type=="red"
		var blue=e.type=="blue"
		var wait_for_defense=(g.wave==0 and (g.evades<1 or g.parries<1))
		var go=g.distance()>1.41 and (not beat and g.mode!="dodge")
		if go:Input.action_press("east" if g.direction()>0 else "west")
		if not go or g.direction()<0:Input.action_release("east")
		if not go or g.direction()>0:Input.action_release("west")
		if g.hero.position.x>5.5 and g.hero.position.x<8.3:
			stairs=true
			photo("stairs")
		if g.wave==2 and not g.upper and g.hero.position.x>17.85:
			Input.action_press("ascend")
			if g.hero.position.y>3.2:
				climbed=true
				photo("ladder")
			continue
		Input.action_release("ascend")
		if g.wave==3 and g.hero.position.x>39.:photo("east")
		if g.wave==10 and g.hero.position.x>145.:photo("last")
		if beat and e.t<.22 and blue:photo("blue")
		if beat and e.t<.39 and red:photo("red")
		if g.mode=="bounce":photo("deflect")
		if g.freeze>0 and g.parries:photo("parry")
		if g.mode=="dodge" and g.evades:photo("dodge")
		if g.chain>0 and g.freeze>0:photo("attack")
		if g.wave==2 and beat:photo("boss")
		if g.mode=="riposte" and g.hero.phase>.49:
			press(JOY_BUTTON_X)
		elif g.mode=="dodge" and g.slide.perfect and g.dodge_age>.31:
			press(JOY_BUTTON_X)
		elif g.close_kill():
			press(JOY_BUTTON_B)
		elif beat and e.t<(.107 if red else .077) and e.t>.039 and g.dodge_age>.48 and g.guard_age>.45:
			press(JOY_BUTTON_RIGHT_SHOULDER if red else JOY_BUTTON_LEFT_SHOULDER)
		elif not wait_for_defense and g.mode=="idle" and g.distance()<1.6 and not (beat and e.t<.24):
			press(JOY_BUTTON_Y if (g.combo==2 and g.wave==2) or (e.state=="deflect" and g.wave==1) else JOY_BUTTON_X)
		elif g.wave==1 and g.hero.position.x>8.84 and g.hero.position.x<9.59 and g.mode=="idle":
			press(JOY_BUTTON_Y)
		if g.mode=="slash" and g.hero.phase>g.move.beat+.075:
			photo(g.move.name)
		if g.hero.style==2:switched=true
	check(g.parries>=1,"blue parry")
	check(g.evades>=1,"red dodge")
	check(g.executions>=6 and g.squad.defeated==g.squad.total,"finishers %d, defeated %d of %d"%[g.executions,g.squad.defeated,g.squad.total])
	check(in_cinema and back,"camera close and restore")
	check(stairs and climbed and g.upper,"stairs and ladder")
	check(switched and swap==10,"switch three weapons")
	check(g.stage.shards.size()>0,"runtime debris")
	check(g.ended=="胜","stage complete")
	print("RESULT ",errors," hp ",g.hp," shards ",g.stage.shards.size())
	photo("victory")
	for i in 55:await process_frame
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 15:await process_frame
	quit(0 if errors.is_empty() else 1)
