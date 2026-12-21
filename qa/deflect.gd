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

func guard(down):
	var e=InputEventJoypadButton.new()
	e.button_index=JOY_BUTTON_LEFT_SHOULDER
	e.pressed=down
	g._input(e)
	if down:Input.action_press("guard")
	else:Input.action_release("guard")

func trial(w,label,held=false,follow=false,crack=false):
	place(w,1.48)
	g.hero.facing=1.
	g.foe.brace_cd=3.
	g.foe.t=.46
	if crack:g.foe.armor=35.
	mark(label)
	await frames(10)
	guard(true)
	var sent=false
	var lifted=false
	for f in 118:
		await physics_frame
		if g.foe.state=="wind":
			if not held and g.foe.t<.18 and not lifted:
				guard(false)
				lifted=true
			if g.foe.t<.058 and not sent:
				check(g.blue_source==g.foe.body,"active blue "+str(w))
				guard(true) # also test duplicate down while held
				sent=true
		if g.mode in ["riposte","brace","hurt"]:break
	guard(false)
	print("CONTACT ",w," ",g.mode," age ",g.guard_age," energy ",g.energy," t ",g.foe.t," pos ",g.distance()," pure ",g.arts.pure)
	check(sent and g.hp==100 and g.arts.pure==0,"no damage or free charge "+label)
	if held:
		check(g.parries==0 and g.mode=="brace" and g.energy==75,"held before cue never parries")
		snap("held_guard")
		await frames(57)
		return
	check(g.parries==1 and g.mode=="riposte" and absf(g.freeze-.05)<.0001,"repress freezes for three ticks "+label)
	check(g.foe.armor==(0. if crack else g.foe.limit-35.),"posture loss "+label)
	var x=g.foe.body.position.x
	snap("clash"+str(w))
	await frames(3)
	check(g.foe.body.position.x==x,"hitstop preserves contact "+label)
	await frames(10)
	if follow:
		button(JOY_BUTTON_X)
		await frames(46)
		check(g.foe.hp<g.foe.max and g.arts.pure==12,"manual riposte earns twelve")
	else:
		await frames(7)
		check(absf(g.foe.body.position.x-x-(.15 if w==8 else .30))<.002,"real retreat "+label)
		snap("recoil"+str(w))
		await frames(14)
		check(g.foe.state=="stun" and g.foe.skill<0 and not g.foe.braced,"no attack or guard through tick 31 "+label)
		await frames(12)
		check(g.ready_kill()==crack and (g.foe.state=="wait" or crack),"recovery or break "+label)
		await frames(10)
		if crack:
			var body=g.foe.body
			var front=body.knees[0].global_position.y-body.position.y
			var rear=body.knees[1].global_position.y-body.position.y
			print("KNEEL ",x," -> ",body.position.x," knee heights ",front," ",rear)
			check(body.pose=="stun" and front>.44 and rear>0. and rear<.18,"rear knee down and lead leg planted")
			await frames(24)
			mark("B 处决  ·  回到横版")
			button(JOY_BUTTON_B)
			await frames(3)
			check(g.mode=="cinema","execute after parry break")
			await frames(193)
			check(g.executions==1 and g.mode=="idle","back to side view after the kill")

func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	if visual:root.unfocusable=true
	await frames(15)
	await trial(0,"蓝光前按住 LB  ·  普通格挡",true)
	await trial(0,"蓝光后松开再按 LB  ·  精准弹反")
	await trial(0,"弹反后按 X  ·  追刺回气")
	await trial(3,"赤甲刀卫  ·  断门劈")
	await trial(5,"白狐枪使  ·  穿云刺")
	await trial(8,"架势 120 → 85  ·  退步失衡后恢复")
	await trial(8,"架势 35 → 0  ·  破势后可处决",false,false,true)
	mark("结束")
	place(0,1.48)
	g.foe.attack=1
	guard(true)
	await frames(64)
	check(g.parries==0 and g.hp<100 and g.arts.pure==5,"red bypasses guard and charges once on hurt")
	guard(false)
	place(0,1.48)
	g.foe.t=.3
	await frames(36)
	g.events.guard=.15
	await frames(10)
	check(g.parries==0 and g.hp==100,"synthetic buffered guard is not a fresh edge")
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
