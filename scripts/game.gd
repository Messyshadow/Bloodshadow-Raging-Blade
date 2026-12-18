extends Node3D

const Actor=preload("res://scripts/actor.gd")
const Stage=preload("res://scripts/foundry.gd")
const Overlay=preload("res://scripts/overlay.gd")
const FX=preload("res://scripts/impact.gd")
const NAMES=["巡炉卫","铜面监工","镇关使 · 赤魇"]
const WEAPONS=["寒鸦刀","断魂双刃","斩炉重刃"]
const RANGE=[2.04,1.63,2.39]
const SPEED=[.357,.248,.544]
const POWER=[16,11,26]
const BLUE=Color("53daff")
const RED=Color("ff3434")
const GOLD=Color("ffda89")
const JADE=Color("6dffde")
const PARRY=.205
const EVADE=.24
var stage=Stage.new()
var cam=Camera3D.new()
var hero=Actor.new()
var fx=FX.new()
var ui=Overlay.new()
var enemies=[]
var foe
var wave=0
var hp=100
var energy=100.
var active=false
var ended=""
var paused=false
var pad=false
var pad_id=0
var mode="idle"
var remaining=0.
var duration=0.
var timer=0.
var freeze=0.
var slow=0.
var shake=0.

var vz=0.
var vx=0.
var dodge_dir=1.
var dodge_age=10.
var guard_age=10.
var guarding=false
var combo=0
var chain=0
var chain_time=0.
var step_time=0.
var buffered=""
var buffer_time=0.
var heavy=false
var landed=false
var upper=false
var climbing=false
var cooldown=0.
var cam_base=Vector3.ZERO
var end_start=Vector3.ZERO
var end_goal=Vector3.ZERO
var end_side=1.
var finishing_hit=0
var recoil=0.
var parries=0
var evades=0
var executions=0
var events={}
var volumes={}
var signal_lamp
var follow_light


func bind(id,keys,buttons=[],mouse=0,axis=-1,side=1.):
	if InputMap.has_action(id):return
	InputMap.add_action(id,.24)
	for code in keys:
		var k=InputEventKey.new()
		k.physical_keycode=code
		InputMap.action_add_event(id,k)
	for code in buttons:
		var b=InputEventJoypadButton.new()
		b.button_index=code
		InputMap.action_add_event(id,b)
	if mouse:
		var m=InputEventMouseButton.new()
		m.button_index=mouse
		InputMap.action_add_event(id,m)
	if axis>=0:
		var a=InputEventJoypadMotion.new()
		a.axis=axis
		a.axis_value=side
		InputMap.action_add_event(id,a)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		for node in get_children():
			if node is AudioStreamPlayer:node.stop()
		await get_tree().create_timer(.12).timeout
		get_tree().quit()

func _ready():
	get_tree().auto_accept_quit=false
	bind("west",[KEY_A,KEY_LEFT],[],0,JOY_AXIS_LEFT_X,-1.)
	bind("east",[KEY_D,KEY_RIGHT],[],0,JOY_AXIS_LEFT_X)
	bind("ascend",[KEY_W,KEY_UP],[JOY_BUTTON_DPAD_UP],0,JOY_AXIS_LEFT_Y,-1.)
	bind("descend",[KEY_S,KEY_DOWN],[JOY_BUTTON_DPAD_DOWN],0,JOY_AXIS_LEFT_Y)
	bind("light",[KEY_J],[JOY_BUTTON_X],MOUSE_BUTTON_LEFT)
	bind("heavy",[KEY_F],[JOY_BUTTON_Y])
	bind("finish",[KEY_E],[JOY_BUTTON_B])
	bind("guard",[KEY_K],[JOY_BUTTON_LEFT_SHOULDER],MOUSE_BUTTON_RIGHT)
	bind("evade",[KEY_SHIFT],[JOY_BUTTON_RIGHT_SHOULDER])
	bind("leap",[KEY_SPACE],[JOY_BUTTON_A])
	bind("switch",[KEY_1,KEY_Q],[JOY_BUTTON_DPAD_LEFT],MOUSE_BUTTON_WHEEL_UP)
	bind("previous",[KEY_2],[JOY_BUTTON_DPAD_RIGHT],MOUSE_BUTTON_WHEEL_DOWN)
	bind("reset_demo",[KEY_R],[JOY_BUTTON_BACK])
	bind("menu",[KEY_ESCAPE],[JOY_BUTTON_START])
	add_child(stage)
	stage.setup()
	add_child(cam)
	cam.fov=30
	cam.current=true
	add_child(hero)
	hero.assemble(stage.meshes,false)
	for i in 3:
		var unit=Actor.new()
		add_child(unit)
		unit.assemble(stage.meshes,true)
		if i==2:unit.bone(unit.head,"Crest",Vector3.ZERO)
		unit.scale=Vector3.ONE*[1.,1.065,1.16][i]
		enemies.append({"body":unit,"start":[Vector3(.72,0,0),Vector3(14.36,2,0),Vector3(26.1,5.4,0)][i],
			"max":[116,151,226][i]})
	signal_lamp=stage.glow(Vector3.ZERO,BLUE,0,3.)
	follow_light=stage.glow(Vector3.ZERO,Color("b4e2ff"),1.66,3.08)
	add_child(fx)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.game=self
	for sound in ["hall","rain","clang","shift","guard","red","blue","end","step","heavy","evade","hit","slam","wood","slice"]:
		volumes[sound]=load("res://assets/"+sound+".wav")
	play("hall",-21,true)
	play("rain",-26,true)
	restart()

func play(key,volume=-6.,loop=false):
	if DisplayServer.get_name()=="headless":return
	var a=AudioStreamPlayer.new()
	a.stream=volumes[key]
	if loop:
		a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		a.stream.loop_end=int(a.stream.get_length()*a.stream.mix_rate)
	else:
		a.pitch_scale=randf_range(.957,1.052)
		a.finished.connect(a.queue_free)
	a.volume_db=volume
	add_child(a)
	a.play()

func restart():
	stage.reset()
	fx.clear()
	hp=100
	energy=100
	wave=0
	ended=""
	paused=false
	active=false
	recoil=0.
	upper=false
	climbing=false
	guarding=false
	hero.position=Vector3(-3.5,0,0)
	hero.facing=1.
	hero.equip(0)
	hero.pose="idle"
	hero.pace=0
	hero.rotation.z=0
	hero.hurt_light=0
	hero.animate(0)
	foe=enemies[0]
	for e in enemies:
		e.merge({"hp":e.max,"armor":100.,"state":"wait","t":.53,"span":.53,"attack":0,"type":"","lit":false},true)
		e.body.position=e.start
		e.body.facing=-1.
		e.body.rotation.z=0
		e.body.pose="idle"
		e.body.pace=0
		e.body.hurt_light=0
		e.body.show()
		e.body.animate(0)
	mode="idle"
	timer=0
	remaining=0
	freeze=0
	slow=0
	shake=0
	vx=0
	vz=0
	guard_age=10.
	dodge_age=10.
	buffered=""
	chain=0
	chain_time=0
	combo=0
	cooldown=0
	parries=0
	evades=0
	executions=0
	signal_lamp.light_energy=0.
	cam_base=Vector3(-1.48,2.08,10.)
	update_camera(0)
	ui.reset()

func _input(event):
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and abs(event.axis_value)>.35):
		pad=true
		pad_id=event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		pad=false
	if event is InputEventKey and event.pressed and event.keycode==KEY_F11 and not event.echo:
		var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if event is InputEventMouseMotion:return
	for action in ["evade","guard","light","heavy","finish","leap","switch","previous","menu","reset_demo"]:
		if event.is_action_pressed(action):
			events[action]=.15

func take(action):
	return events.erase(action)

func _physics_process(real):
	if take("reset_demo") or (ended!="" and (take("leap") or take("light"))):
		events.clear()
		restart()
		return
	if take("menu") and ended=="":
		paused=not paused
		events.clear()
		ui.queue_redraw()
	if paused or ended!="":
		events.clear()
		return
	ui.tick(real)
	if freeze>0:
		freeze-=real
		update_camera(0.)
		return
	slow=maxf(0,slow-real)
	var dt=real*(.42 if slow>0 else 1.)
	timer+=dt
	for key in events.keys():
		events[key]-=real
		if events[key]<=0: events.erase(key)
	stage.advance(dt,hero.position)
	fx.advance(dt)
	signal_lamp.light_energy=0.
	if mode=="cinema":
		cinema(dt)
	else:
		play_hero(dt)
		if mode!="cinema":
			play_enemy(dt)
	hero.animate(dt)
	foe.body.animate(dt)
	follow_light.position=hero.position+Vector3(-.67,2.16,1.37)
	update_camera(dt)

func ground(x):
	return 5.4 if upper else clampf((x-5.)*.5,0.,2.)

func distance():
	return absf(foe.body.position.x-hero.position.x)

func direction():
	return 1. if foe.body.position.x>=hero.position.x else -1.

func ready_kill():
	return foe.hp>0 and foe.hp<=foe.max*.245 and foe.state!="fall"

func close_kill():
	return ready_kill() and distance()<=2.29 and absf(hero.position.y-foe.body.position.y)<1.1

func move_x(change,through=false):
	var p=hero.position
	var goal=clampf(p.x+change,19.31 if upper else -6.55,33.2 if upper else 18.6)
	if wave==0:goal=minf(goal,4.69)
	if not through and foe.hp>0 and absf(p.y-foe.start.y)<1.23 and distance()<1.45:
		if change*direction()>0:
			goal=p.x+direction()*minf(absf(change),maxf(0,distance()-.81))
	hero.position.x=goal

func action(state,span):
	mode=state
	duration=span
	remaining=span
	hero.phase=0

func play_hero(dt):
	guard_age+=dt
	dodge_age+=dt
	chain_time-=dt
	cooldown-=dt
	buffer_time-=dt
	step_time-=dt
	remaining=maxf(0.,remaining-dt)
	if chain_time<=0:
		chain=0
		combo=0
	if buffer_time<=0:buffered=""
	if mode!="idle" and remaining<=0:mode="idle"
	var dx=Input.get_axis("west","east")
	var dy=Input.get_axis("descend","ascend")
	if not active and (absf(dx)>.1 or not events.is_empty() or absf(dy)>.1):
		active=true
	if not climbing and wave==2 and mode=="idle" and ((not upper and hero.position.x>17.77 and dy>.3) or (upper and hero.position.x<19.85 and dy<-.3 and distance()>3)):
		climbing=true
		hero.position.x=18.47
		hero.position.y=5.37 if upper else 2.05
		upper=false
		vz=0.
		vx=0.
	if climbing:
		events.clear()
		hero.pose="climb"
		hero.pace=dy*2.54
		hero.position.y+=dy*dt*2.54
		if hero.position.y>=5.4 or hero.position.y<=2.:
			upper=hero.position.y>=5.4
			climbing=false
			hero.position.x=19.34 if upper else 18.47
			hero.position.y=ground(hero.position.x)
		return
	if mode not in ["hurt","dodge"]:
		var swap=int(take("switch"))-int(take("previous"))
		if swap:
			if mode=="slash":action("idle",0)
			hero.equip(posmod(hero.style+swap,3))
			play("shift",-9)
			fx.burst(hero.position+Vector3.UP,JADE,9)
		if close_kill() and (take("finish") or take("heavy")):
			start_execution()
			return
		if take("light"):
			buffered="light"
			buffer_time=.19
		if take("heavy"):
			buffered="heavy"
			buffer_time=.23
		if cooldown<=0 and take("evade"):
			dodge_dir=signf(dx) if absf(dx)>.2 else (direction() if distance()<3.2 else hero.facing)
			hero.facing=dodge_dir
			dodge_age=0
			cooldown=.53
			play("evade",-6)
			action("dodge",.344)
			buffered=""
		elif take("guard"):
			guard_age=0
			buffered=""
			if distance()<3.3:hero.facing=direction()
			action("block",.192)
		elif take("leap") and hero.position.y<=ground(hero.position.x)+.03:
			vz=7.49
			play("evade",-13)
			action("idle",0.)
		elif buffered!="" and (mode in ["idle","block"] or (mode=="slash" and remaining<duration*.21)):
			heavy=buffered=="heavy"
			buffered=""
			landed=false
			hero.cut=0 if heavy else combo%3
			combo=(combo+1)%3
			if distance()<3.37 and absf(hero.position.y-foe.body.position.y)<1.7:hero.facing=direction()
			action("slash",SPEED[hero.style]*(1.42 if heavy else 1.))
			play("heavy" if heavy or hero.style==2 else "slice",-6.)
	guarding=mode=="block" or (mode=="idle" and Input.is_action_pressed("guard"))
	if not guarding:energy=minf(100,energy+dt*17)
	hero.phase=1.-remaining/maxf(duration,.001)
	hero.pose=mode
	hero.pace=0.
	var on_floor=hero.position.y<=ground(hero.position.x)+.018 and vz<=0
	if mode=="dodge":
		move_x(dodge_dir*dt*(10.7-7.*hero.phase),true)
		if int(hero.phase*10)!=int((hero.phase-dt/duration)*10):
			fx.ghost(hero)
	elif mode=="slash":
		if hero.phase<.48:
			move_x(hero.facing*dt*(1.76 if heavy else 2.04))
		if not landed and hero.phase>=.358:
			landed=true
			do_hit()
	elif mode=="hurt":
		move_x(vx*dt)
		vx*=.87
	else:
		if guarding:
			hero.pose="block"
			if distance()<3.7:hero.facing=direction()
		elif absf(dx)>.1:
			hero.facing=signf(dx)
		vx=move_toward(vx,dx*(1.62 if guarding else 5.29),dt*39)
		move_x(vx*dt)
		hero.pace=vx
		if absf(vx)>1. and step_time<=0 and on_floor:
			play("step",-17)
			step_time=.185
		if not on_floor:hero.pose="air"
	if on_floor: hero.position.y=ground(hero.position.x)
	vz-=20.3*dt
	hero.position.y+=vz*dt
	if hero.position.y<=ground(hero.position.x):
		if vz < -4.5:play("step",-10)
		hero.position.y=ground(hero.position.x)
		vz=0

func do_hit():
	var idx=hero.style
	var force=heavy or idx==2
	var reach=RANGE[idx]+(.23 if heavy else 0.)
	fx.arc(hero.position,hero.facing,reach,hero.cut%2==1,[GOLD,JADE,Color("ff712d")][idx],force)
	if stage.break_at(hero.position,hero.facing,reach):
		play("wood",-5)
		impact(hero.position+Vector3(hero.facing,1,0),GOLD,.035,.048)
	if foe.hp<=0 or distance()>reach or absf(foe.body.position.y-hero.position.y)>1.48 or (direction()!=hero.facing and distance()>.43):
		return
	var exposed=foe.state=="stun"
	var damage=roundi(POWER[idx]*(1.82 if heavy else (1.29 if hero.cut==2 else 1.))*(1.32 if exposed else 1.))
	var was_low=ready_kill()
	foe.hp=maxi(0,foe.hp-damage)
	if not was_low and foe.hp<=foe.max*.245:
		foe.hp=maxi(1,foe.hp)
		stagger(1.9)
	elif foe.hp>0 and not exposed:
		foe.armor-=POWER[idx]*(1.91 if heavy else .79)
		if foe.armor<=0:
			stagger(1.46)
		elif foe.state not in ["wind","strike"]:
			recoil=.171
			foe.body.pose="hurt"
			foe.body.phase=0.
			foe.body.position.x=clampf(foe.body.position.x+hero.facing*(.25 if force else .078),[-6.,7.,19.65][wave],[4.51,18.,32.71][wave])
			foe.body.position.y=ground(foe.body.position.x)
	chain+=1
	chain_time=1.39
	foe.body.hurt_light=.71
	var center=foe.body.position+Vector3(0,1.24,.28)
	impact(center,GOLD,.092 if force else .054,.114 if force else .061)
	play("slam" if force else "hit",-3)
	ui.number(center,damage)
	if foe.hp<=0:die()

func impact(at,tint,stop,strength):
	freeze=maxf(stop,freeze)
	shake=maxf(strength,shake)
	fx.burst(at,tint,33 if strength>.09 else 19)
	ui.flash=tint
	ui.flare=strength*.69
	if pad:Input.start_joy_vibration(pad_id,minf(strength*7,1),minf(strength*5,1),stop+.058)

func enemy_state(state,time):
	foe.state=state
	foe.t=time
	foe.span=time
	foe.lit=false

func stagger(time):
	enemy_state("stun",time)
	foe.armor=0.
	foe.body.pose="stun"

func play_enemy(dt):
	var body=foe.body
	body.pace=0.
	if not active or climbing or (wave==2 and not upper) or (wave==1 and hero.position.x<7.):
		return
	foe.t-=dt
	body.phase=clampf(1.-foe.t/foe.span,0,1)
	match foe.state:
		"wait":
			body.pose="idle"
			body.facing=-direction()
			if recoil>0:
				recoil-=dt
				body.pose="hurt"
				body.phase=1.-recoil/.171
				return
			if distance()>1.74 and distance()<7.3:
				body.pace=body.facing*(1.78+wave*.41)
				body.position.x+=body.pace*dt
				body.position.y=ground(body.position.x)
			if distance()<2.05 and foe.t<=0:
				foe.type=[["blue","red","plain"],["red","blue","plain","blue"],["blue","red","red","plain","blue","plain"]][wave][foe.attack%[3,4,6][wave]]
				foe.attack+=1
				enemy_state("wind",(.87 if foe.type=="red" else (.79 if foe.type=="blue" else .55))-.052*wave)
				if foe.type!="plain":play(foe.type,-12)
		"wind":
			body.pose="wind"
			if foe.t>.286:body.facing=-direction()
			if foe.type!="plain":
				signal_lamp.position=body.position+Vector3(.24*body.facing,1.76,.63)
				signal_lamp.light_color=BLUE if foe.type=="blue" else RED
				signal_lamp.light_energy=4.1+9.*body.phase
				if foe.t<=(PARRY if foe.type=="blue" else EVADE) and not foe.lit:
					foe.lit=true
					fx.burst(body.position+Vector3.UP*1.76,signal_lamp.light_color,11)
			if foe.t<=0:
				body.pose="slash"
				body.phase=.39
				enemy_state("strike",.32)
				resolve_attack()
		"strike":
			body.pose="slash"
			body.phase=.39+.61*body.phase
			if foe.t<=0:enemy_state("wait",.57-.096*wave)
		"stun":
			body.pose="stun"
			if foe.t<=0:
				foe.armor=100.
				enemy_state("wait",.32)
		"fall":
			body.pose="fall"
			body.position.y=ground(body.position.x)
			if foe.t<=0:next_wave()

func resolve_attack():
	var b=foe.body
	var kind=foe.type
	var tint=RED if kind=="red" else (BLUE if kind=="blue" else GOLD)
	fx.arc(b.position,b.facing,2.45,false,tint,true)
	play("heavy",-5)
	if absf(b.position.y-hero.position.y)>1.32:return
	var at=hero.position+Vector3(0,1.12,.19)
	if dodge_age<=EVADE and distance()<3.59:
		impact(at,JADE,.052,.055)
		slow=.39
		evades+=1
		play("shift",-3)
		ui.announce("鬼 步",JADE)
		if kind=="red":stagger(1.55)
		return
	if distance()>2.54 or (direction()==b.facing and distance()>.52):return
	if dodge_age<.31:return
	if kind!="red" and guard_age<=PARRY and mode not in ["hurt","slash"]:
		parries+=1
		energy=minf(100,energy+32)
		play("clang",-1)
		impact(at+Vector3(direction()*.59,.16,0),BLUE,.123,.145)
		slow=.24
		ui.announce("弹 反",BLUE)
		if kind=="blue" or foe.armor<=49:
			stagger(1.63)
		else:
			foe.armor-=49
		return
	if guarding and kind!="red":
		energy-=45 if kind=="blue" else 19
		play("guard",-4)
		impact(at,GOLD,.046,.048)
		if energy>0:
			ui.announce("格 挡",GOLD)
			return
		energy=0
		ui.announce("破 防",RED)
	hp=maxi(0,hp-([11,14,17][wave]+(5 if kind=="red" else 0)))
	hero.hurt_light=.89
	vx=-direction()*4.4
	action("hurt",.31)
	chain_time=0.
	impact(at,RED,.079,.13)
	play("slam",-3)
	ui.damage=.54
	if hp<=0:
		ended="败"
		hero.pose="stun"

func start_execution():
	action("cinema",2.12)
	events.clear()
	buffered=""
	hero.pace=0
	foe.body.pace=0
	vz=0
	vx=0
	slow=0
	end_side=direction()
	hero.facing=end_side
	foe.body.facing=-end_side
	end_start=hero.position
	end_goal=foe.body.position-Vector3.RIGHT*end_side*1.07
	finishing_hit=0
	executions+=1
	foe.body.pose="stun"
	play("shift",-4)
	ui.announce("",GOLD)

func cinema(dt):
	remaining-=dt
	var t=duration-remaining
	hero.position=end_start.lerp(end_goal,smoothstep(0,.43,t))
	hero.pose="wind"
	hero.phase=minf(t/.5,1.)
	if t>.47:
		hero.pose="finish"
		hero.position.x+=end_side*.24*smoothstep(.47,.61,t)
	if t>.56 and finishing_hit==0:
		finishing_hit=1
		play("hit",-2)
		impact(foe.body.position+Vector3.UP*1.08,GOLD,.112,.074)
	if t>1.02:
		hero.pose="slash"
		hero.cut=1
		hero.phase=clampf((t-1.02)*1.61,0,1)
		hero.position.x+=end_side*2.01*smoothstep(1.23,1.59,t)
		hero.position.z=.695*sin(PI*smoothstep(1.09,1.76,t))
	if t>1.245 and finishing_hit==1:
		finishing_hit=2
		impact(foe.body.position+Vector3.UP*1.26,RED,.146,.14)
		fx.arc(hero.position,end_side,2.36,true,GOLD,true)
		play("end",-1)
		play("clang",-6)
		hp=mini(100,hp+16)
		foe.hp=0
	if t>1.29:
		foe.body.pose="fall"
		foe.body.position.y=ground(foe.body.position.x)
		foe.body.phase=smoothstep(1.31,1.99,t)
	if remaining<=0:
		hero.position.z=0.
		hero.position.x=clampf(hero.position.x,19.31 if upper else -6.55,33. if upper else (4.69 if wave==0 else 18.6))
		hero.position.y=ground(hero.position.x)
		action("idle",0)
		hero.pose="idle"
		events.clear()
		next_wave()

func die():
	enemy_state("fall",.71)
	foe.body.phase=0

func next_wave():
	foe.body.hide()
	recoil=0.
	chain_time=0.
	if wave==2:
		ended="胜"
		ui.queue_redraw()
		return
	wave+=1
	foe=enemies[wave]
	ui.announce("登 阶" if wave==1 else "登 楼",GOLD)

func update_camera(dt):
	var x=hero.position.x
	var y=hero.position.y
	var interest=clampf((foe.body.position.x-x)*.4,-1.71,1.71)
	if climbing:interest=.42
	var target=Vector3(x+interest,y+2.09-maxf(0.,y-ground(x))*.48,10.13)
	if climbing:target.y=y+2.06
	cam_base=cam_base.lerp(target,1.-exp(-dt*8.6))
	var focus=cam_base-Vector3(0,.52,10.13)
	var pos=cam_base
	if mode=="cinema":
		var t=duration-remaining
		var blend=smoothstep(0,.44,t)*(1.-smoothstep(1.56,2.105,t))
		var center=foe.body.position+Vector3(lerpf(-.46,.26,smoothstep(1.16,1.63,t))*end_side,1.16,.12)
		var angle=(-1.16+t*.86)*end_side
		var orbit=Vector3(sin(angle)*4.49,.02+.79*cos(3.05*t),cos(angle)*4.49)
		pos=pos.lerp(center+orbit,blend)
		focus=focus.lerp(center,blend)
	shake=move_toward(shake,0,.011)
	cam.position=pos+Vector3(randf_range(-shake,shake),randf_range(-shake,shake),0)
	cam.look_at(focus,Vector3.UP)
