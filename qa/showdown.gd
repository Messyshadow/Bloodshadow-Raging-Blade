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
func keypress(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	g._input(e)
func ultimate(second):
	var e=InputEventJoypadMotion.new()
	e.axis=JOY_AXIS_TRIGGER_LEFT
	e.axis_value=1.
	g._input(e)
	if second:
		e.axis=JOY_AXIS_TRIGGER_RIGHT
		g._input(e)
		e.axis_value=0.
		g._input(e)
		e.axis=JOY_AXIS_TRIGGER_LEFT
	e.axis_value=0.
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
func dummy(style):
	place(0,1.55)
	g.foe.max=420
	g.foe.hp=420
	g.foe.armor=500.
	g.foe.limit=500.
	g.enemy_state("dummy",100.)
	g.hero.equip(style)
	g.hero.animate(0.)

func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	if visual:root.unfocusable=true
	await frames(14)
	check(g.hero.rig.get_bone_count()==14 and g.foe.body.rig.get_bone_count()==14,"actor skeletons")
	for w in 3:
		check(g.squad.groups[w][0].rank==0,"no elite "+str(w))
	for style in [1,2]:
		for second in [false,true]:
			dummy(style)
			g.arts.levels[style]=g.arts.MAX_LEVEL if second else 0
			g.arts.pure=300
			mark(g.arts.NAMES[style][2 if second else 1])
			await frames(20)
			ultimate(second)
			await frames(8)
			check(g.arts.pure==(100 if second else 200),"cost "+str(style,second))
			var hits=0
			for i in 182:
				await physics_frame
				if g.hit_count>hits:
					hits=g.hit_count
					snap("art"+str(style,int(second),hits))
				if g.mode=="idle":break
			check(g.mode=="idle" and hits==[[2,4],[1,3]][style-1][int(second)],"distinct blade hits "+str(style,second,hits))
			await frames(19)
	dummy(1)
	check(g.arts.pure==0,"empty on restart")
	g.arts.pure=70
	mark("养气 · 起始 70")
	await frames(13)
	for i in 5:
		if i<3:button(JOY_BUTTON_X)
		elif i==3:
			mark("武技 +15")
			keypress(KEY_CTRL)
		else:
			mark("重击 +6")
			button(JOY_BUTTON_Y)
		await frames(8 if i==3 else 3)
		for j in 70:
			await physics_frame
			if g.mode=="idle" and g.freeze<=0.:break
		print("POOL ",g.arts.pure)
		check(g.arts.pure==[73,76,79,94,100][i],"blade award "+str(i))
	snap("pool")
	await frames(24)
	mark("释放")
	ultimate(false)
	await frames(80)
	check(g.arts.pure==0,"no ultimate refund")
	for w in [3,5,8]:
		var rank=g.squad.groups[w][0].rank
		for slot in rank:
			place(w,1.91)
			g.foe.cursor=slot
			var id=g.Elite.Schools[rank][slot]
			g.foe.t=.34
			mark(g.Elite.Titles[id])
			for i in 21:await physics_frame
			check(g.foe.skill==id and g.foe.cds[id]>0.,"AI skill "+str(id))
			var took=false
			for i in 117:
				await physics_frame
				if i==15:snap("wind"+str(id))
				if g.hp<100 and not took:
					took=true
					snap("skill"+str(id))
				if g.foe.state=="wait" and i>35:break
			print("SKILL ",id," HP ",g.hp)
			check(took and g.hp==100-g.Elite.DAMAGE[id],"damage "+str(id))
			check(g.foe.cds[id]>0.,"independent cooldown "+str(id))
			await frames(12)
	place(8,1.58)
	g.foe.t=.19
	g.foe.armor=29.
	mark("霸体")
	await frames(15)
	button(JOY_BUTTON_X)
	await frames(14)
	check(g.foe.hp<g.foe.max and g.Elite.armored(g.foe) and g.foe.state=="wind","armour takes HP without interrupt")
	snap("poise")
	await frames(1)
	button(JOY_BUTTON_Y)
	for i in 70:
		await physics_frame
		if g.foe.state=="stun":break
	check(g.foe.state=="stun" and g.ready_kill() and g.foe.hp>g.foe.max*.245,"posture broken at high HP")
	mark("破势")
	await frames(39)
	snap("kneel")
	await frames(12)
	check(g.close_kill(),"near execute")
	button(JOY_BUTTON_B)
	await frames(2)
	check(g.mode=="cinema","execution has priority over dodge")
	mark("处决")
	await frames(49)
	snap("cinema35")
	await frames(147)
	check(g.mode=="idle" and g.cam.position.z>8.,"return side view")
	for w in [4,5]:
		place(w,4.72,true)
		mark("潜行" if w==4 else "偷袭")
		await frames(12)
		if w==4:keypress(KEY_C)
		else:button(JOY_BUTTON_LEFT_STICK)
		await frames(18)
		Input.action_press("east")
		await frames(50)
		snap("sneak"+str(w))
		await frames(49)
		Input.action_release("east")
		await frames(9)
		check(g.hero.crouch>.99 and g.stealth.target(g),"silent approach "+str(w))
		snap("prompt"+str(w))
		if w==4:
			mark("提示")
			await frames(23)
			var axis=InputEventJoypadMotion.new()
			axis.axis=JOY_AXIS_RIGHT_X
			axis.axis_value=.7
			g._input(axis)
			await frames(23)
			check(g.pad and g.stealth.target(g),"B prompt")
			snap("promptB")
			await frames(12)
			axis.axis_value=0.
			g._input(axis)
			keypress(KEY_H)
			await frames(24)
			check(not g.pad and g.stealth.target(g),"E prompt")
			snap("promptE")
			await frames(10)
		var victim=g.foe
		mark("暗杀" if w==4 else "重创")
		if w==4:keypress(KEY_E)
		else:button(JOY_BUTTON_B)
		await frames(3)
		check(g.mode=="ambush","ambush priority")
		await frames(31)
		snap("ambush"+str(w))
		await frames(60)
		check(victim.hp==0 if w==4 else (victim.hp>0 and victim.hp<victim.max and victim.aware),"stealth outcome "+str(w))
	for w in [3,5,8]:
		place(w,1.45)
		g.foe.t=1.55
		g.foe.brace_cd=2.
		mark("受击"+str(g.foe.rank))
		await frames(11)
		button(JOY_BUTTON_Y)
		await frames(30)
		snap("reaction"+str(w))
		check(g.foe.hp<g.foe.max and g.foe.body.pose=="hurt","elite recoil "+str(w))
		await frames(31)
	place(0,4.14)
	g.active=true
	g.enemy_state("dummy",120.)
	mark("起落")
	await frames(11)
	keypress(KEY_C)
	await frames(24)
	keypress(KEY_C)
	await frames(20)
	check(g.hero.crouch==0. and not g.hero.crouching,"stand back up")
	mark("单按 B  ·  无目标保持原位")
	button(JOY_BUTTON_B)
	await frames(38)
	check(g.mode=="idle","B alone never dodges")
	mark("RB  ·  普通闪避")
	button(JOY_BUTTON_RIGHT_SHOULDER)
	await frames(44)
	mark("LB + 方向 + B  ·  格挡瞬步")
	Input.action_press("guard")
	Input.action_press("west")
	await frames(14)
	button(JOY_BUTTON_B)
	await frames(17)
	Input.action_release("west")
	await frames(18)
	Input.action_release("guard")
	mark("结束")
	place(10,1.38,true)
	check(not g.stealth.target(g),"no boss ambush")
	button(JOY_BUTTON_B)
	await frames(2)
	check(g.mode=="idle","B with no interaction stays idle")
	place(4,1.45,true)
	Input.action_press("guard")
	Input.action_press("east")
	button(JOY_BUTTON_B)
	await frames(2)
	check(g.mode=="blink" and g.foe.hp==g.foe.max,"blink over ambush")
	Input.action_release("guard")
	Input.action_release("east")
	place(4,4.6,true)
	Input.action_press("east")
	await frames(38)
	Input.action_release("east")
	check(g.foe.aware,"running alerts sentry")
	place(0,1.45)
	g.arts.levels[1]=g.arts.MAX_LEVEL
	g.arts.pure=100
	ultimate(true)
	await frames(10)
	check(g.arts.pure==100 and g.mode!="slash","no first art fallback")
	place(8,1.68)
	g.foe.t=.12
	Input.action_press("guard")
	for i in 80:
		await physics_frame
		if g.mode=="brace":break
	check(g.hp==100 and g.energy==25,"lion heavy guard takes 75")
	Input.action_release("guard")
	place(5,1.6)
	g.foe.t=.02
	await frames(4)
	var prior=g.foe.skill
	g.enemy_state("wait",0.)
	await frames(2)
	check(prior==1 and g.foe.skill==2,"AI rotates off cooling move")
	place(0,1.5)
	g.move.sequence("L1")
	g.heavy=false
	g.swing_id+=1
	g.arts.on_hit(g)
	g.arts.on_hit(g)
	check(g.arts.pure==3,"one charge per swing")
	g.arts.gain(300)
	check(g.arts.pure==300,"pure capped at three cells")
	place(4,1.35,true)
	g.foe.body.facing=-1.
	check(not g.stealth.target(g),"front cannot assassinate")
	place(8,1.4)
	g.foe.hp=1
	Input.action_press("guard")
	Input.action_press("west")
	button(JOY_BUTTON_B)
	await frames(2)
	check(g.mode=="blink" and g.executions==0,"blink overrides execution")
	Input.action_release("west")
	Input.action_release("guard")
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	await frames(12)
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
