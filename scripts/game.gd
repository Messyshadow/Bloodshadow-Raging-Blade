extends Node3D

const Elite=preload("res://scripts/elite.gd")
var stealth=preload("res://scripts/stealth.gd").new()
const Actor=preload("res://scripts/actor.gd")
const Stage=preload("res://scripts/foundry.gd")
const Overlay=preload("res://scripts/overlay.gd")
const FX=preload("res://scripts/impact.gd")
const NAMES=["巡炉卫","铜面监工","断桥校尉","听瀑卫","赤翎卫","镇关使","渡鸦刀客","悬灯判官","沉江使","玄甲将","天门督主 · 赤魇"]
const LEFT=[-6.,7.,19.65,39.4,51.6,63.3,79.2,93.,111.2,124.,143.1]
const RIGHT=[4.51,18.,33.2,50.5,62.3,72.95,92.4,106.6,123.4,138.65,152.45]
const Encounters=preload("res://scripts/encounters.gd")
var book=preload("res://scripts/journal.gd").new()
var arts=preload("res://scripts/arts.gd").new()
var squad=Encounters.new()
const PATTERNS=[["blue","red","plain"],["red","blue","plain","blue"],["blue","red","red","plain"],["red","plain","blue","red"],["blue","blue","red","plain"],["blue","red","red","plain","blue","plain"],["red","plain","blue"],["blue","plain","red"],["plain","red","blue"],["red","blue","plain","blue"],["blue","red","blue","plain","red"]]
var training=false
var drill="dummy"
var stepping=false
var single=false
var debug_shapes=false
var legacy=false
var no_shake=false
var subtle=false
var hit_count=0
var flight=preload("res://scripts/flight.gd").new()
var air_used=false
var plunged=false
var landing=false
var attack_tick=0.
var resolved=false
var enemy_path=[]
var next_strike=""
var blue_lift=0.
var knock=0.
var muted=false
var pair_test=false
var blade_last=Transform3D.IDENTITY
var trailing=false
const WEAPONS=["寒鸦刀","断魂双刀","斩马刀"]
const RANGE=[2.04,1.63,2.39]
var move=preload("res://scripts/moves.gd").new()
var swing_id=0
var launch=0.
var shove=0.
var pulse=Vector3.ZERO
var foot_index=0
var combo_timeout=0.
const BLUE=Color("53daff")
const RED=Color("ff3434")
const GOLD=Color("ffda89")
const JADE=Color("6dffde")
const PARRY=.10
const Slide=preload("res://scripts/slide.gd")
const EVADE=Slide.LAST/60.
var slide=Slide.new()
var sweep_left=0.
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
var walk_mode=false
var mode="idle"
var remaining=0.
var duration=0.
var timer=0.
var freeze=0.
var slow=0.
var shake=0.
var shake_time=0.
var counter=preload("res://scripts/counter.gd").new()
var below=false
var explored=0.
var secret_seen=false
var supplies=[1,1]

var vz=0.
var vx=0.
var dodge_dir=1.
var dodge_age=10.
var guard_age=10.
var lens=preload("res://scripts/cine_camera.gd").new()
# A guard press belongs only to the telegraph that had already appeared
# at input time. Queued guard events must not acquire a later opening.
var blue_source=null
var guard_source=null
var guard_pressed_at=-1.
var guard_buttons={}

var retreat_origin=0.
var retreat_distance=0.
var guarding=false
var combo=0
var chain=0
var chain_time=0.
var buffered=""
var buffer_time=0.
var heavy=false
var end_mark=Vector3.ZERO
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
var deflections=0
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
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		guard_buttons.clear()
		arts.clear_chord()
		book.axes.clear()
		events.erase("guard")
		cancel_guard_edge()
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
	bind("switch",[KEY_1],[JOY_BUTTON_DPAD_LEFT],MOUSE_BUTTON_WHEEL_UP)
	bind("previous",[KEY_2],[JOY_BUTTON_DPAD_RIGHT],MOUSE_BUTTON_WHEEL_DOWN)
	bind("heal",[KEY_R,KEY_3])
	bind("sneak",[KEY_C],[JOY_BUTTON_LEFT_STICK])
	bind("tonic",[KEY_T,KEY_4],[JOY_BUTTON_RIGHT_STICK])
	bind("reset_demo",[KEY_F12])
	bind("skill",[KEY_CTRL,KEY_U])
	bind("art1",[KEY_Q,KEY_Z])
	bind("art2",[KEY_X])
	add_child(stage)
	stage.setup()
	add_child(cam)
	cam.fov=35.6
	cam.current=true
	add_child(hero)
	hero.assemble(stage.meshes,false)
	squad.build(self)
	signal_lamp=stage.glow(Vector3.ZERO,BLUE,0,3.)
	follow_light=stage.glow(Vector3.ZERO,Color("e7edff"),2.24,3.08)
	add_child(fx)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.game=self
	for sound in ["hall","rain","clang","shift","guard","red","blue","end","step","heavy","evade","hit","hit_b","slam","wood","slice","step_b","step_c","step_d","land","draw","flick","iron_drop","disarm","skid","downcut","crosswind","parry","pass","bind_steel","unsheathe","finisher_wind","sheath","air1","air2","air3","dive","pound","spray","sky_hit1","sky_hit2","sky_hit3","sky_break","duel_ambush","duel_brace","duel_break","duel_crush","duel_moon","duel_spear","duel_spin","duel_qi"]:
		volumes[sound]=load("res://assets/"+sound+".wav")
	book.load_settings(self)
	play("hall",-17,true)
	play("rain",-23,true)
	restart()

func play(key,volume=-6.,loop=false):
	assert(volumes.has(key) and volumes[key]!=null,"Missing sound "+key)
	if DisplayServer.get_name()=="headless":return
	var a=AudioStreamPlayer.new()
	a.stream=volumes[key]
	a.set_meta("cue",key)
	if loop:
		a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		a.stream.loop_end=int(a.stream.get_length()*a.stream.mix_rate)
	else:
		a.pitch_scale=1. if key in ["red","blue","crosswind","downcut","finisher_wind"] else randf_range(.974,1.028)
		a.finished.connect(a.queue_free)
	a.volume_db=volume-2.
	add_child(a)
	a.play()

func fade_cues(keys=[]):
	for a in get_children():
		if a is AudioStreamPlayer and a.playing and not a.stream.loop_mode and (keys.is_empty() or a.get_meta("cue","") in keys):
			var fade=a.create_tween()
			fade.tween_property(a,"volume_db",-64.,.052)
			fade.tween_callback(a.queue_free)

func cancel_guard_edge():
	guard_source=null
	guard_age=10.

func restart():
	blue_source=null
	cancel_guard_edge()
	lens.reset()
	book.display.hide()
	walk_mode=false
	arts.reset()
	events.clear()
	hero.crouching=false
	hero.crouch=0.
	stealth.sentry=null
	hero.guard_line=0.
	hero.step_phase=-1.
	flight.camera_lift=0.
	flight.peak=0.
	fade_cues()
	training=false
	pair_test=false
	trailing=false
	stepping=false
	single=false
	debug_shapes=false
	clear_strings()
	hit_count=0
	attack_tick=0.
	blue_lift=0.
	knock=0.
	counter.reset(self)
	stage.stash.show()
	explored=-3.5
	secret_seen=false
	below=false
	supplies=[1,1]
	shake_time=0.
	stage.reset()
	fx.clear()
	hp=100
	energy=100
	wave=0
	ended=""
	paused=false
	active=false
	shove=0
	launch=0
	pulse=Vector3.ZERO
	combo_timeout=0
	recoil=0.
	upper=false
	climbing=false
	guarding=false
	hero.position=Vector3(-3.5,0,0)
	hero.facing=1.
	hero.equip(1)
	hero.pose="idle"
	hero.pace=0
	hero.rotation.z=0
	hero.hurt_light=0
	hero.flinch=0
	hero.animate(0)
	squad.reset(self)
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
	sweep_left=0.
	buffered=""
	chain=0
	chain_time=0
	combo=0
	cooldown=0
	parries=0
	evades=0
	executions=0
	deflections=0
	signal_lamp.light_energy=0.
	cam_base=Vector3(-1.48,2.44,10.13)
	update_camera(0)
	ui.reset()

func clear_strings():
	flight.reset()
	air_used=false
	plunged=false
	landing=false
	next_strike=""
	buffered=""
	combo=0

func practice(kind):
	restart()
	training=true
	arts.pure=300
	debug_shapes=true
	drill=kind
	hero.position.x=-.66
	foe.hp=100
	foe.armor=60.
	active=true
	foe.type=kind
	if kind=="dummy":enemy_state("dummy",999.)
	else:
		enemy_state("wind",wind_time(kind))
		if kind!="plain":play(kind,-10)
	ui.queue_redraw()

func _input(event):
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and abs(event.axis_value)>.35):
		pad=true
		pad_id=event.device
	elif event is InputEventKey or event is InputEventMouseButton:pad=false
	var fresh_guard=false
	if event.is_action("guard"):
		var button="key"
		if event is InputEventMouseButton:button="mouse"
		elif event is InputEventJoypadButton:button="pad"+str(event.device)
		if event.is_released():
			guard_buttons.erase(button)
		elif event.is_action_pressed("guard"):
			fresh_guard=guard_buttons.is_empty()
			guard_buttons[button]=true
	if book.handle(self,event):
		if paused:cancel_guard_edge()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1:practice("dummy")
			KEY_F2:practice("plain")
			KEY_F3:practice("blue")
			KEY_F4:practice("red")
			KEY_F5:
				if training:practice(drill)
			KEY_G:
				if training and drill=="dummy":
					pair_test=not pair_test
					var second=enemies[1]
					second.body.visible=pair_test
					second.body.position=foe.body.position+Vector3(.17,0,-.28) if pair_test else second.start
					second.hp=100
			KEY_F6:stepping=not stepping
			KEY_F7:
				stepping=true
				single=true
			KEY_F8:legacy=not legacy
			KEY_F9:debug_shapes=not debug_shapes
			KEY_F10:no_shake=not no_shake
			KEY_V:subtle=not subtle
			KEY_ALT:
				if not event.ctrl_pressed:walk_mode=not walk_mode
			KEY_N:
				muted=not muted
				AudioServer.set_bus_mute(0,muted)
		ui.queue_redraw()
	if event is InputEventKey and event.pressed and event.keycode==KEY_F11 and not event.echo:
		var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_N,KEY_F10,KEY_V,KEY_F11]:book.save_settings(self)
	if event is InputEventMouseMotion:return
	for action in ["sneak","heal","tonic","evade","guard","light","heavy","finish","leap","switch","previous","skill","art1","art2","reset_demo"]:
		if event.is_action_pressed(action):
			if action=="art2":
				arts.queue_ultimate(self)
				return
			if action in ["art1","skill"]:
				if event is InputEventKey and action=="art1" and event.ctrl_pressed:
					arts.queue_ultimate(self)
				else:arts.trigger(self,action,"keyboard")
				return
			if action=="guard":
				if not fresh_guard:return
				guard_source=blue_source
				guard_pressed_at=timer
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
	if paused:book.update(self,real)
	if paused or ended!="":
		events.clear()
		return
	arts.advance_input(self,real)
	if stepping and not single:return
	single=false
	ui.tick(real)
	shake_time=maxf(0.,shake_time-real)
	if freeze>0:
		freeze-=real
		fx.advance(real*.33)
		update_camera(0.)
		return
	slow=maxf(0,slow-real)
	var dt=real*(.42 if slow>0 else 1.)
	timer+=dt
	arts.tick(dt)
	var qi_before=arts.pure
	for key in events.keys():
		events[key]-=real
		if events[key]<=0: events.erase(key)
	stage.advance(dt,hero.position)
	fx.advance(dt)
	signal_lamp.light_energy=0.
	fx.clear_charge()
	for e in squad.active:
		for id in e.cds:e.cds[id]=maxf(0.,e.cds[id]-dt)
	if mode=="ambush":
		stealth.advance(self,dt)
	elif mode=="cinema":
		if not foe.body.visible or (take("finish") and duration-remaining>.3):
			fade_cues()
			remaining=.001
			if finishing_hit<3:
				if foe.body.visible:hp=mini(100,hp+16)
				foe.hp=0
			finishing_hit=5
		cinema(dt)
	elif mode in ["counter","brace"]:
		counter.advance(self,dt)
	else:
		play_hero(dt)
		if mode not in ["ambush","cinema"] and not below:
			stealth.observe(self,dt)
			squad.advance(self,dt)
			play_enemy(dt)
	explored=maxf(explored,hero.position.x)
	hero.animate(dt)
	if mode=="slash":sample_attack()
	if landing:finish_dive()
	if mode=="dodge" and slide.perfect:
		var f=Slide.frame(dodge_age)
		if f>=slide.next_ghost and f<=18:
			fx.ghost(hero)
			slide.next_ghost=f+3
	if hero.heel and hero.pose in ["idle","climb","block"] and absf(hero.pace)>.22:
		foot_index=(foot_index+1)%4
		play(["step","step_b","step_c","step_d"][foot_index],-26. if hero.pose=="block" else (-38. if hero.crouching else -22.4))
	foe.body.recovering=sweep_left<0. and foe.state=="stun"
	foe.body.animate(dt)
	if not foe.body.pose in ["cleave","sweep"]:trailing=false
	if mode=="counter":counter.trail(self)
	elif mode=="cinema":cinematic_trail()
	elif foe.body.pose in ["cleave","sweep"]:
		var blade=foe.body.swords[0]
		var handle=blade.global_position
		var blue=foe.type=="blue"
		var phase=foe.body.phase
		var tip=blade.to_global(Vector3(1.35,.31,0))
		var edge=blade.to_global(Vector3(.88,-.04,0))
		var energy_color=Color(0.17,.82,2.34) if blue else Color(2.29,.065,.016)
		if phase<.29:
			var power=(.44 if subtle else 1.)*smoothstep(-1.,-.67,phase)*(1.-smoothstep(.025,.29,phase))
			signal_lamp.position=edge+Vector3(0.,.098,.216)
			signal_lamp.light_color=BLUE if blue else RED
			signal_lamp.light_energy=power*(3.24+1.13*sin(timer*34.))
			fx.charge(blade,power,energy_color)
			if phase>-.27:
				for j in range(1,5):
					var mat=blade_last.interpolate_with(blade.global_transform,j*.25) if trailing else blade.global_transform
					fx.trail("cleave" if blue else "sweep",[handle,handle,mat*Vector3(.684,.01,0),mat*Vector3(1.35,.31,0)],energy_color,.093 if blue else .106)
			blade_last=blade.global_transform
			trailing=true
	elif foe.state=="strike" and foe.body.pose!="elite" and foe.body.phase<.655:
		var sword=foe.body.swords[0]
		var p=sword.global_position
		fx.trail("enemy", [p,p,p,sword.to_global(Vector3(1.21,.13,0))],RED if foe.type=="red" else BLUE if foe.type=="blue" else GOLD,.142)
	if mode not in ["counter","brace","cinema","ambush"] and not below:
		if foe.skill>=0 and foe.state in ["wind","strike"]:Elite.sweep(self)
		else:enemy_sweep()
	# The blade and HUD have reached their first telegraph sample.
	if foe.type=="blue" and foe.state=="wind" and foe.body.visible and not below and not climbing:
		blue_source=foe.body
	if floori(arts.pure/100.)>floori(qi_before/100.):
		ui.full_cell=floori(arts.pure/100.)-1
		ui.qi_glint=.33
		play("duel_qi",-16.)
	follow_light.position=hero.position+Vector3(-.67,2.16,1.37)
	update_camera(dt)

func upper_ground(x):
	var y=5.4
	for start in [35.,75.,107.,139.]:
		y+=clampf((x-start)*.5,0.,2.)
	return y

func ground(x):
	if below:return -5.35
	return upper_ground(x) if upper else clampf((x-5.)*.5,0.,2.)

func distance():
	return absf(foe.body.position.x-hero.position.x)

func direction():
	return 1. if foe.body.position.x>=hero.position.x else -1.

func ready_kill(e=null):
	if e==null:e=foe
	if training:return e==foe and drill!="dummy" and e.armor<=0. and e.state=="stun" and e.hp>0
	if not e.body.visible or e.hp<=0 or e.state=="fall" or Elite.armored(e):return false
	return e.hp<=e.max*.245 or (e.state=="stun" and e.armor<=0.)

func execution_target():
	if below or climbing or mode in ["cinema","ambush"]:return null
	var best=null
	var limit=1.5 if training else 2.29
	for e in squad.active:
		if not ready_kill(e) or absf(hero.position.y-e.body.position.y)>=1.1:continue
		var dx=absf(hero.position.x-e.body.position.x)
		if dx>limit:continue
		limit=dx
		best=e
	return best

func close_kill():
	return execution_target()!=null

func move_x(change,through=false):
	var p=hero.position
	if below:
		hero.position.x=clampf(p.x+change,2.17,11.43)
		return
	var goal=clampf(p.x+change,19.31 if upper else -6.55,RIGHT[wave] if upper else 18.6)
	if wave>=3:goal=maxf(goal,19.31)
	if wave==0:goal=minf(goal,4.69)
	if not through and foe.hp>0 and absf(p.y-foe.body.position.y)<1.23 and distance()<1.45:
		if change*direction()>0:
			goal=p.x+direction()*minf(absf(change),maxf(0,distance()-.983))
	hero.position.x=goal

func action(state,span):
	if state!="idle":hero.crouching=false
	if state!="slash":arts.stop()
	if mode=="blink":
		hero.step_phase=-1.
		hero.position.z=0.
	if state!="slash" and flight.in_dive:
		flight.in_dive=false
		fade_cues(["dive"])
	mode=state
	duration=span
	remaining=span
	hero.phase=0

func hatch():
	if wave!=1 or climbing:return 0.
	for x in [2.9,10.7]:
		if absf(hero.position.x-x)<.67:return x
	return 0.

func supplies_and_passage(dy):
	if take("heal") and supplies[0]>0 and hp<100:
		supplies[0]-=1
		hp=mini(100,hp+42)
		play("shift",-8)
		ui.announce("回 春",GOLD)
	if take("tonic") and supplies[1]>0 and energy<100:
		supplies[1]-=1
		energy=100
		play("shift",-8)
		ui.announce("归 元",JADE)
	var x=hatch()
	if x!=0 and absf(hero.position.y-ground(x))<.06 and ((below and dy>.6) or (not below and dy<-.6 and distance()>3.)):
		below=not below
		secret_seen=true
		hero.position=Vector3(x,ground(x),0.)
		cam_base=hero.position+Vector3(0,2.44,10.13)
		vz=0.
		vx=0.
		play("land",-13)
	if below and stage.stash.visible and absf(hero.position.x-6.8)<.72:
		stage.stash.hide()
		supplies[0]+=1
		supplies[1]+=1
		fx.burst(hero.position+Vector3.UP,JADE,19)
		play("shift",-6)
		ui.announce("拾得丹药",JADE)

func start_move(key):
	move.sequence(key)
	if key=="Dive" and hero.style==2:move.cleaver_dive()
	if key=="Blue":move.length=move.LENGTH[hero.style]
	heavy=move.strong
	swing_id+=1
	combo=0
	hero.technique=key
	hero.contact_phase=move.beat
	if distance()<3.37 and absf(hero.position.y-foe.body.position.y)<1.95:hero.facing=direction()
	action("slash",move.seconds)
	buffered=""
	next_strike=""
	if key.begins_with("A") or key=="Dive":
		if key=="Dive":plunged=true
		else:air_used=true
		flight.attack(self,key)
	else:vx=0.

func finish_dive():
	landing=false
	hit_second([],true)
	squad.hit(self,[],true)
	var at=hero.position
	var cleaver=flight.cleaver
	if foe.hp>0 and not move.touched.has(foe.body) and distance()<=1.6 and absf(at.y-foe.body.position.y)<.66:
		move.damage=24 if cleaver else 20
		move.touched[foe.body]=true
		do_hit(foe.body.position+Vector3.UP*.35)
	var force=clampf(flight.landing_speed/26.,.44,1.)
	if cleaver:
		# The plume starts at the blade rather than the centre of the boots.
		var edge=hero.swords[0].to_global(Vector3(move.length,.11,0.))
		at.x+=clampf(edge.x-at.x,-1.72,1.72)
		at.y=ground(at.x)
		if not move.touched.is_empty():
			freeze=maxf(freeze,5./60.-.00001)
		shake_time=.12*force
		play("duel_crush",-9. if move.touched.is_empty() else -6.)
		if pad:Input.start_joy_vibration(pad_id,.34*force,.81*force,.13)
	for side in [-1.,1.]:fx.wake(at,side)
	fx.burst(at+Vector3.UP*.084,GOLD,16 if cleaver else 28)
	fx.crash(at,force if cleaver else clampf(flight.landing_speed/22.,.46,1.))
	shake=maxf(shake,.082*force if cleaver else .074)
	play("pound",-10 if cleaver else -5)
	play("spray",-10)
	pulse=Vector3(.045*hero.facing,-.159,.57)*force if cleaver else Vector3(0.,-.092,.39)
	action("land",(26. if cleaver else 20.)/60.)
	hero.pose="land"
	buffered=""
	next_strike=""
	air_used=false
	plunged=false

func play_hero(dt):
	if mode=="slash" and next_strike!="":
		start_move(next_strike)
		remaining+=dt

	guard_age+=dt
	dodge_age+=dt
	chain_time-=dt
	cooldown-=dt
	buffer_time-=dt
	combo_timeout-=dt
	remaining=maxf(0.,remaining-dt)
	if mode=="blink":
		arts.step(self,dt)
		return
	if mode=="slash" and arts.kind>=0 and remaining<.00001:
		if arts.sequence.is_empty():arts.stop()
		else:arts.cut(self)
	if chain_time<=0:chain=0
	if combo_timeout<=0:combo=0
	if buffer_time<=0:buffered=""
	if mode=="dodge" and slide.perfect and foe.type=="red" and Slide.frame(dodge_age)>=19 and Slide.frame(dodge_age)<=26 and take("light"):
		hero.position.z=0.
		hero.facing=direction()
		start_move("Red")
	if mode=="dodge":
		if Slide.frame(dodge_age)>30 or (Slide.frame(dodge_age)>=Slide.CANCEL and (events.has("light") or events.has("heavy"))):
			hero.position.z=0.
			mode="idle"
	elif mode!="idle" and remaining<.00001:
		mode="idle"
		buffered=""
		next_strike=""
	if mode=="land" and (duration-remaining)*60.<13.999:
		hero.phase=1.-remaining/duration
		hero.pose="land"
		return
	if mode=="land" and events.has("evade"):mode="idle"
	if mode=="land":
		hero.pose="land"
		hero.phase=1.-remaining/duration
		return
	if mode=="riposte":
		hero.pose="parry"
		hero.phase=1.-remaining/duration
		if take("light") and hero.phase*21.>=7.999:start_move("Blue")
		else:return
	var dx=Input.get_axis("west","east")
	var dy=Input.get_axis("descend","ascend")
	if Input.is_action_pressed("guard"):
		if Input.is_joy_button_pressed(pad_id,JOY_BUTTON_DPAD_LEFT):dx=-1.
		if Input.is_joy_button_pressed(pad_id,JOY_BUTTON_DPAD_RIGHT):dx=1.
		if events.has("finish") and maxf(absf(dx),absf(dy))>.22:
			events.erase("finish")
			cancel_guard_edge()
			events.blink=.15
			events.erase("guard")
	if arts.kind<0 and mode not in ["hurt","dodge"] and (mode!="bounce" or remaining<.087) and take("finish"):
		if stealth.target(self):
			stealth.begin(self)
			return
		var victim=execution_target()
		if victim!=null:
			if victim!=foe:squad.focus_execution(self,victim)
			start_execution()
			return
	if mode=="idle" and hero.crouching and (events.has("leap") or Input.is_action_pressed("guard")):hero.crouching=false
	if not active and (absf(dx)>.1 or not events.is_empty() or absf(dy)>.1):
		active=true
	if take("sneak") and mode=="idle" and not climbing and hero.position.y<=ground(hero.position.x)+.04:
		hero.crouching=not hero.crouching
	if mode=="idle" and not climbing and not events.has("evade") and not events.has("blink"):supplies_and_passage(0. if Input.is_action_pressed("guard") else dy)
	if not climbing and not events.has("evade") and not Input.is_action_pressed("guard") and wave==2 and mode=="idle" and ((not upper and hero.position.x>17.77 and dy>.3) or (upper and hero.position.x<19.85 and dy<-.3 and distance()>3)):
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
	if mode=="bounce" and events.has("heavy"):
		buffered="heavy"
		buffer_time=.26
		events.erase("heavy")
	if mode in ["idle","block"] and hero.position.y<=ground(hero.position.x)+.018:
		if take("art2"):arts.request(self,2)
		elif take("art1"):arts.request(self,1)
		elif take("skill"):arts.request(self,0)
	if arts.kind<0 and mode not in ["hurt","dodge"] and (mode!="bounce" or remaining<.087):
		var swap=int(take("switch"))-int(take("previous"))
		if swap:
			if mode=="slash":
				action("idle",0)
				next_strike=""
				buffered=""
			combo=0
			hero.equip(posmod(hero.style+swap,3))
			arts.on_swap()
			play("shift",-9)
			fx.burst(hero.position+Vector3.UP,JADE,9)
		if take("light"):
			buffered="light"
			buffer_time=8./60.
		if take("heavy"):
			buffered="heavy"
			buffer_time=8./60.
		var frame=move.frame(1.-remaining/duration) if mode=="slash" else 0
		var locked=mode=="slash" and not move.spec.is_empty() and frame<move.spec[5]
		if cooldown<=0 and not locked and take("blink") and Input.is_action_pressed("guard") and maxf(absf(dx),absf(dy))>.22 and hero.position.y<=ground(hero.position.x)+.018:
			events.erase("guard")
			arts.blink(self,dx,dy)
			arts.step(self,dt)
			return
		elif cooldown<=0 and not locked and take("evade"):
			slide.begin(self,dx)
		elif not locked and take("guard"):
			guard_age=maxf(0.,timer-guard_pressed_at-dt)
			buffered=""
			if distance()<3.3:hero.facing=direction()
			action("block",.192)
		elif not locked and take("leap") and hero.position.y<=ground(hero.position.x)+.03:
			flight.jump(self)
			play("evade",-16)
			action("idle",0.)
		elif buffered!="" and hero.style==1 and mode=="slash":
			var link=move.branch(1.-remaining/duration,buffered)
			if link!="":
				next_strike=link
				buffered=""
		elif buffered=="heavy" and hero.style==2 and not plunged and (hero.position.y>ground(hero.position.x)+.025 or vz>0.) and (mode in ["idle","block","bounce"] or (mode=="slash" and move.can_chain(1.-remaining/duration))):
			start_move("Dive")
		elif buffered!="" and hero.style==1 and mode in ["idle","block","bounce"]:
			var airborne=hero.position.y>ground(hero.position.x)+.025 or vz>0.
			if airborne:
				if buffered=="heavy" and not plunged:start_move("Dive")
				elif buffered=="light" and not air_used:start_move("A1")
				buffered=""
			else:
				start_move("H1" if buffered=="heavy" else "L1")
		elif buffered!="" and (mode in ["idle","block","bounce"] or (mode=="slash" and move.can_chain(1.-remaining/duration))):
			heavy=buffered=="heavy"
			buffered=""
			hero.cut=3 if heavy else combo%3
			combo=0 if heavy else (combo+1)%3
			move.begin(hero.style,hero.cut)
			combo_timeout=move.seconds+.39
			swing_id+=1
			hero.technique=move.name
			hero.contact_phase=move.beat
			if distance()<3.37 and absf(hero.position.y-foe.body.position.y)<1.7:hero.facing=direction()
			action("slash",move.seconds)
			vx=0.
	guarding=mode=="block" or (mode=="idle" and Input.is_action_pressed("guard") and not book.suppress_lb)
	var incoming=0.
	hero.oblique=foe.body.attack_line==2
	if guarding and foe.state in ["wind","strike"] and distance()<3.1 and foe.type!="red":
		incoming=(.46 if hero.oblique else float(foe.body.attack_line))*smoothstep(.34,.89,1.-foe.t/foe.span) if foe.state=="wind" else (.46 if hero.oblique else float(foe.body.attack_line))
	hero.guard_line=move_toward(hero.guard_line,incoming,dt*12.)
	if not guarding and arts.kind!=0:energy=minf(100,energy+dt*((21 if book.charm==0 else 17)+(3 if arts.talent==0 else 0)))
	hero.phase=1.-remaining/maxf(duration,.001)
	hero.pose=mode
	hero.pace=0.
	hero.aerial=false
	var on_floor=hero.position.y<=ground(hero.position.x)+.018 and vz<=0
	if mode=="dodge":
		slide.advance(self,on_floor)
	elif mode=="slash" and move.name=="Dive":
		flight.plunge(self,dt)
		return
	elif mode=="slash":
		hero.aerial=move.name.begins_with("A")
		if hero.aerial:
			vx=move_toward(vx,dx*3.9,dt*15.)
			move_x(vx*.46*dt)
		move_x(hero.facing*(move.step_at(hero.phase)-move.step_at(maxf(0.,hero.phase-dt/duration))))
		if not move.sounded and hero.phase*duration>=move.beat*duration-(.135 if heavy else .066):
			move.sounded=true
			if hero.aerial:play("air"+move.name.right(1),-9)
			elif move.name in ["shade_spin","moon_cross","tide_turn"]:play("duel_spin",-8)
			else:play("heavy" if heavy or hero.style==2 else ("flick" if hero.style==1 else "slice"),-9)
	elif mode=="bounce":
		move_x(-hero.facing*dt*1.38)
	elif mode=="hurt":
		move_x(vx*dt)
		vx*=.87
	else:
		if guarding:
			hero.pose="block"
			if distance()<3.7:hero.facing=direction()
		elif absf(dx)>.1:
			hero.facing=signf(dx)
		var speed=2.58 if walk_mode and not pad else 5.29
		if on_floor and Input.is_action_pressed("evade"):speed=6.42
		vx=move_toward(vx,dx*(1.62 if guarding else (1.98 if hero.crouching else speed)),dt*39)
		var previous_x=hero.position.x
		move_x(vx*dt)
		hero.pace=(hero.position.x-previous_x)/dt if dt>0. else 0.
		if not on_floor:hero.pose="air"
	if on_floor: hero.position.y=ground(hero.position.x)
	flight.step(self,dt)
	if hero.position.y<=ground(hero.position.x):
		if vz < -4.5:play("land",-16)
		if hero.aerial or (not on_floor and mode=="idle"):
			action("land",4./60.)
			hero.pose="land"
			clear_strings()
		air_used=false
		plunged=false
		hero.position.y=ground(hero.position.x)
		vz=0

func sample_attack():
	var t=hero.phase
	var idx=hero.style
	var diving=move.name=="Dive"
	if not diving and (t<move.beat-.22 or t>move.beat+.255):return
	if diving and t<.37:return
	var tint=[Color("ffcc87"),Color("d2e6f2"),Color("ec532c")][idx]
	if arts.kind>=0:tint=[JADE,Color(1.6,1.04,.43),Color(1.84,.32,.16)][arts.kind]
	if move.name in ["moon_up","moon_cross"]:tint=Color(.73,1.36,1.83)
	if move.name in ["tide_lift","tide_turn","tide_drop"]:tint=Color(.18,.99,1.66)
	for hand in 2:
		if hand!=move.hand and not hero.motion.dual:continue
		var points=move.sample(hero,hand)
		if arts.kind>=0:
			fx.arc(str(swing_id,"/",hand),points,tint,.163)
		elif hero.aerial:
			var life=.089 if diving else (.112 if move.name=="A3" else .079)
			fx.arc(str(swing_id,"/",hand),points,Color("fae1ba") if diving else Color("bee0ec"),life)
		else:fx.trail(str(swing_id,"/",hand),points,tint,.155 if heavy else .105)
		if diving and t<.65 and not landing:continue
		if not move.spec.is_empty():
			if not diving and (move.frame(t)<move.spec[1] or move.frame(t)>move.spec[2]):continue
		elif t<move.beat-.048 or t>move.beat+.138:continue
		if not move.box_checked and t>=move.beat:
			move.box_checked=true
			if stage.break_at(hero.position,hero.facing,RANGE[idx]+(.15 if heavy else 0.)):
				play("wood",-7)
				impact(hero.position+Vector3(hero.facing,1,0),GOLD,.032,.035)
		squad.hit(self,points)
		if foe.hp<=0 or distance()>RANGE[idx]+.12 or (direction()!=hero.facing and distance()>.36):continue
		hit_second(points)
		var point=move.contact(foe.body,points)
		if point!=null:do_hit(point)

func hit_second(points,blast=false):
	if not pair_test:return
	var e=enemies[1]
	var point=move.contact(e.body,points) if not blast else null
	if blast and not move.touched.has(e.body) and hero.position.distance_to(e.body.position)<=1.6:
		point=e.body.position+Vector3.UP*.36
		move.touched[e.body]=true
	if point!=null:
		var dmg=(24 if flight.cleaver else 20) if blast else move.damage
		e.hp=maxi(0,e.hp-dmg)
		hit_count+=1
		ui.number(point,dmg)
		fx.burst(point,GOLD,12)
		freeze=maxf(freeze,move.stop)

func do_hit(point):
	if not foe.aware:stealth.alert(self)
	if foe.state=="deflect" and not foe.braced and foe.armor>9. and not heavy and move.index!=2 and foe.body.facing==-hero.facing:
		# Resolve on the attacker's blade. A blocked stroke cannot also deal HP damage.
		deflections+=1
		foe.braced=true
		foe.armor-=9
		var blade=hero.swords[move.hand]
		var shaft=foe.body.swords[0]
		var touching=Geometry3D.get_closest_points_between_segments(
			blade.global_position,blade.to_global(Vector3(move.length,.11,0)),
			shaft.to_global(Vector3(-.97,0.,0)),shaft.to_global(Vector3(1.3,.27,0)))
		var contact=touching[0].lerp(touching[1],.5)
		clash(contact,false)
		play("guard",-3.5)
		chain_time=0
		combo_timeout=0
		buffered=""
		action("bounce",.193)
		hero.pose="bounce"
		enemy_state("deflect",.748)
		ui.announce("招 架",GOLD)
		return
	if foe.state=="deflect" and (heavy or move.index==2 or foe.armor<=9.):
		stagger(1.16)
		ui.announce("破 招",GOLD)
	elif foe.state=="deflect":enemy_state("wait",.18)
	var force=heavy or move.index==2 or hero.style==2
	var exposed=foe.state=="stun"
	var damage=roundi(move.damage*(1.26 if exposed and move.spec.is_empty() else 1.))
	hit_count+=1
	arts.on_hit(self)
	var dummy=training and drill=="dummy"
	if training:damage=move.damage
	var was_low=ready_kill()
	var versus_plate=Elite.armored(foe)
	var start_hp=foe.hp
	foe.hp=maxi(0,foe.hp-damage)
	if not training and not was_low and foe.hp<=foe.max*.245 and not Elite.armored(foe):
		foe.hp=maxi(1,foe.hp)
		stagger(1.9)
		# Leave time for an intentional execution after a buffered string.
		buffered=""
	elif dummy:
		knock=(move.spec[10] if not move.spec.is_empty() else 12)/60.
	elif foe.hp>0 and foe.armor>0.:
		foe.armor-=(30 if heavy else 6) if training else move.poise
		if foe.armor<=0:
			if foe.rank:
				fx.shock(point,GOLD)
				play("duel_break",-6)
				ui.announce("破 势",GOLD)
			stagger(2. if training or foe.rank else 1.46)
		elif not exposed and (foe.state not in ["wind","strike"] or (foe.rank and not Elite.armored(foe) and force)):
			if foe.state in ["wind","strike"]:enemy_state("wait",.43)
			recoil=.32 if force else .174
			foe.body.pose="hurt"
			foe.body.phase=0.
	var armored=foe.state in ["wind","strike"]
	var lift=move.name in ["rise","heave","reverse","tide_lift","moon_up"]
	foe.body.flinch=.27 if armored else .85
	foe.body.impact_pitch=.66 if lift else (-.46 if heavy else .35)
	shove=move.push*hero.facing*(.065 if armored else (1.19 if force else 1.))
	if lift and not armored and not dummy:launch=2.96 if hero.style==2 else 2.13
	if heavy and not armored:launch=-4.2
	if move.name in ["A1","A2","A3","Dive"]:
		flight.connect_hit(self,armored)
	chain+=1
	chain_time=1.39
	foe.body.hurt_light=.37 if force else .21
	var center=point+Vector3(0,.0,.096)
	if move.name=="Dive" and flight.cleaver:
		center.y=minf(center.y,foe.body.head.global_position.y+.04)
	fx.split(center,hero.facing,force)
	var crush=move.name in ["summit","tide_drop"]
	if crush:
		fx.crash(Vector3(point.x,ground(point.x),0.),.96)
		for side in [-1.,1.]:fx.splash(Vector3(point.x,ground(point.x),0.),side)
	if arts.kind>0 and arts.sequence.is_empty():
		fx.shock(center,Color("92ddff") if move.name in ["moon_cross","tide_drop"] else (RED if arts.kind==2 else GOLD))
	impact(center,GOLD,move.stop+(.018 if crush else 0.),.119 if force else .044)
	pulse=Vector3(hero.facing*.061,.073 if lift else -.041,.57 if heavy else .193)
	if move.name in ["A1","A2","A3"]:
		pulse=Vector3(hero.facing*.039,.048 if move.name!="A3" else -.056,.151 if move.name!="A3" else .34)
	if move.name=="Dive":pulse=Vector3(0.,-.086,.36)
	if move.name in ["A1","A2","A3"]:play("sky_hit"+move.name.right(1),-5)
	elif move.name=="Dive":
		if move.damage==32:play("sky_break",-5)
		elif move.damage==54:play("iron_drop",-9)
	elif crush:play("duel_crush",-4)
	elif versus_plate and foe.armor>0.:play("duel_brace",-5)
	elif arts.kind>0 and hero.style==1:play("duel_moon",-5)
	elif hero.style==2 and move.name=="mountain":
		play("duel_crush",-5)
		pulse=Vector3(hero.facing*.081,-.123,.55)
		shake_time=.116
	else:play("slam" if force else ("hit_b" if move.index==1 else "hit"),-5)
	ui.number(center,start_hp-foe.hp)
	if foe.hp<=0:die()

func advance_reaction(dt):
	var b=foe.body
	if absf(shove)>.001:
		var portion=shove*(1.-exp(-dt*13.))
		b.position.x=clampf(b.position.x+portion,minf(b.position.x,LEFT[wave]),maxf(b.position.x,RIGHT[wave]))
		shove-=portion
	launch-=dt*24.
	var height=ground(b.position.x)
	b.position.y=maxf(height,b.position.y+launch*dt)
	if b.position.y<=height:launch=0.

func clash(at,perfect):
	freeze=maxf((3. if perfect else 4.)/60.-.00001,freeze)
	shake=maxf(.053 if perfect else .033,shake)
	fx.steel(at,hero.facing,perfect,subtle)
	fx.clear_charge()
	signal_lamp.light_energy=0.
	if pad:Input.start_joy_vibration(pad_id,.39 if perfect else .24,.18,.088)

func impact(at,tint,stop,strength):
	freeze=maxf(stop,freeze)
	shake=maxf(strength*.72,shake)
	fx.burst(at,tint,33 if strength>.09 else 19)
	ui.flash=tint
	ui.flare=strength*(.089 if subtle else .49)
	if pad:Input.start_joy_vibration(pad_id,minf(strength*7,1),minf(strength*5,1),stop+.058)

func wind_time(kind):
	return .4 if kind=="blue" else (.5 if kind=="red" else .55)

func enemy_state(state,time):
	if state!="strike":
		blue_source=null
		guard_source=null
	if state not in ["wind","strike"]:foe.skill=-1
	sweep_left=0.
	foe.state=state
	foe.t=time
	foe.span=time
	foe.lit=false
	foe.swung=false
	if state=="wind":
		foe.body.attack_line=1 if foe.type=="blue" else (0 if foe.type=="red" else [-1,0,2][(wave+foe.attack+foe.slot+floori(timer*.17))%3])
		attack_tick=1.
		resolved=false
		enemy_path.clear()
		foe.landed=false

func stagger(time):
	blue_lift=0.
	if foe.type=="blue" and foe.state in ["wind","strike"]:fade_cues(["red","blue","downcut","crosswind"])
	enemy_state("stun",time)
	foe.armor=0.
	foe.body.pose="stun"

func play_enemy(dt):
	var body=foe.body
	body.pace=0.
	if not foe.aware:return
	if not active or climbing or (wave==2 and not upper) or (wave==1 and hero.position.x<7.):
		return
	if wave>=3 and not squad.deployed and hero.position.x<LEFT[wave] and foe.state=="wait":return
	if foe.state in ["wind","strike"]:attack_tick+=dt*60.
	if foe.state!="fall":
		advance_reaction(dt)
		flight.reaction(self,body,dt)
	if foe.state=="dummy":
		knock=maxf(0.,knock-dt)
		body.pose="hurt" if knock>0. else "idle"
		body.phase=1.-minf(1.,knock/.34)
		return
	foe.brace_cd-=dt
	foe.t-=dt
	body.phase=clampf(1.-foe.t/foe.span,0,1)
	if foe.skill>=0 and foe.state in ["wind","strike"]:
		Elite.tick(self,dt)
		return
	match foe.state:
		"wait":
			body.pose="idle"
			body.facing=-direction()
			if recoil>0:
				recoil-=dt
				body.pose="hurt"
				body.phase=maxf(0.,1.-recoil/.32)
				return
			if distance()>1.74 and distance()<8.15:
				body.pace=body.facing*minf(4.14,2.02+wave*.39)
				body.position.x+=body.pace*dt
				body.position.y=ground(body.position.x)
			if foe.rank and distance()<2.42 and foe.t<=0. and Elite.start(self):return
			if not Elite.ready(foe) and distance()<2.24 and foe.brace_cd<=0. and not ready_kill() and (wave>0 or foe.attack>=2):
				enemy_state("deflect",.48+.031*minf(wave,5))
				foe.braced=false
				foe.brace_cd=3.72
				body.pose="deflect"
				body.phase=0.
				return
			if distance()<2.05 and foe.t<=0:
				foe.type=PATTERNS[wave][foe.attack%PATTERNS[wave].size()]
				foe.attack+=1
				enemy_state("wind",wind_time(foe.type))
				if foe.type!="plain":play(foe.type,-9)
		"deflect":
			body.facing=-direction()
			body.pose="deflect"
			if foe.t<=0:enemy_state("wait",.034)
		"wind":
			body.pose="wind"
			if foe.type!="plain":
				body.pose="sweep" if foe.type=="red" else "cleave"
				body.phase-=1.
				if foe.t<=(.165 if foe.type=="blue" else .144) and not foe.swung:
					foe.swung=true
					play("downcut" if foe.type=="blue" else "crosswind",-5)
			if attack_tick<(19. if foe.type=="blue" else 24.):body.facing=-direction()
			if foe.type!="plain":
				if foe.t<=(PARRY if foe.type=="blue" else EVADE) and not foe.lit:
					foe.lit=true
					if foe.type=="red":fx.burst(body.swords[0].to_global(Vector3(1.14,.108,0)),RED,8)
			if foe.t<=.00001:
				body.technique="chop"
				body.contact_phase=.4
				body.pose="slash"
				body.phase=.39
				enemy_state("strike",27./60. if foe.type=="blue" else 29./60.)
				if foe.type!="plain":
					body.pose="sweep" if foe.type=="red" else "cleave"
					body.phase=0.
				else:
					body.pose="swing"
					body.phase=0.
					resolve_attack()
		"strike":
			body.pose="slash"
			if foe.type!="plain":body.pose="sweep" if foe.type=="red" else "cleave"
			else:body.pose="swing"
			if foe.type=="blue" and attack_tick>=27.999 and not foe.landed and not resolved:
				foe.landed=true
				var at=body.swords[0].to_global(Vector3(1.25,.2,0))
				at.y=ground(at.x)+.03
				fx.wake(at,body.facing)
				fx.burst(at,BLUE,12)
				play("pound",-12)
				play("spray",-13)
			if foe.t<=.00001:
				enemy_state("dummy" if training else "wait",maxf(.22,.49-.054*wave))
				squad.relay=true
		"stun":
			body.pose="stun"
			if blue_lift>0.:
				blue_lift=maxf(0.,blue_lift-dt)
				if blue_lift<.00001:
					blue_lift=0.
					# A broken opponent plants both feet before easing to one knee.
					if foe.armor<=0.:foe.span=maxf(dt,foe.t)
				body.pose="rebound"
				body.phase=1.-blue_lift/(32./60.)
				if body.phase<=.56:
					var advance=smoothstep(0.,.5,body.phase)
					body.position.x=retreat_origin+retreat_distance*advance
					body.position.y=ground(body.position.x)
					body.recoil_step=absf(retreat_distance)/body.scale.x
			elif sweep_left>0.:
				sweep_left-=dt
				body.pose="sweep"
				body.phase=minf(1.,1.-sweep_left*60./29.)
				if sweep_left<=0.:sweep_left=-1.
			elif sweep_left<0.:
				# Recover the blade and face the player while still vulnerable.
				body.pose="idle"
				body.facing=-direction()
			if foe.t<=0:
				if foe.armor<=0.:foe.armor=60. if training else foe.limit
				enemy_state("dummy" if training else "wait",.32)
		"fall":
			body.pose="fall"
			body.position.y=ground(body.position.x)
			if foe.t<=0:next_wave()

func enemy_sweep():
	if foe.state not in ["wind","strike"]:return
	var blade=foe.body.swords[0]
	var root=blade.to_global(Vector3(.17,0,0))
	var tip=blade.to_global(Vector3(1.355,.31,0))
	var last=enemy_path if enemy_path.size()==2 else [root,tip]
	enemy_path=[root,tip]
	if foe.state!="strike" or resolved:return
	var blue=foe.type=="blue"
	if foe.type=="plain":return
	var frame=roundi(attack_tick)
	if frame>(28 if blue else 36):return
	var base=hero.position
	base.z=0.
	var p=base+Vector3.UP*.26
	var q=base+Vector3.UP*1.67
	for j in range(9):
		var u=j/8.
		var pair=Geometry3D.get_closest_points_between_segments(last[0].lerp(root,u),last[1].lerp(tip,u),p,q)
		if pair[0].distance_to(pair[1])<=.445:
			resolved=true
			resolve_attack()
			break

func resolve_attack(contact_point=null):
	if mode=="blink" and duration-remaining<=.19:return
	var b=foe.body
	var kind=foe.type
	var tint=RED if kind=="red" else (BLUE if kind=="blue" else GOLD)
	var sword=b.swords[0]
	var start=sword.global_position
	if kind=="plain":
		fx.trail("enemy",[start,start,start,sword.to_global(Vector3(1.22,.127,0))],tint,.14)
		play("heavy",-5)
	if absf(b.position.y-hero.position.y)>1.32:return
	var at=hero.position+Vector3(0,1.12,.19) if contact_point==null else contact_point
	var passed=(slide.start_x-b.position.x)*b.facing>0. and direction()==b.facing and absf(slide.start_x-b.position.x)<2.55
	if mode=="dodge" and Slide.safe(dodge_age) and (distance()<=2.54 or passed):
		if Slide.frame(dodge_age)>8:return
		slide.perfect=true
		slide.next_ghost=Slide.frame(dodge_age)+1
		shake=.021
		slow=.34
		if pad:Input.start_joy_vibration(pad_id,.27,.11,.098)
		evades+=1
		if book.charm==1:energy=minf(100,energy+8)
		play("pass",-6)
		ui.announce("鬼 步",JADE)
		if kind=="red":
			enemy_state("stun",1.55)
			sweep_left=(1.-b.phase)*29./60.
			b.pose="sweep"
		return
	if distance()>2.54 or (direction()==b.facing and distance()>.52):return
	if mode in ["blink","dodge"]:hero.position.z=0.
	if mode=="slash":
		buffered=""
		next_strike=""
	if kind=="blue" and blue_source==b and guard_source==b and guarding and mode=="block" and guard_age<PARRY-.00001 and hero.facing==direction():
		parries+=1
		var plated=Elite.armored(foe)
		energy=minf(100,energy+32)
		play("parry",-3)
		if training and legacy and not foe.boss and foe.rank==0 and hero.style==1 and hero.position.y<=ground(hero.position.x)+.06 and not ready_kill():
			stagger(1.63)
			counter.start(self,true)
			ui.announce("弹 反",BLUE)
			return
		var contact=counter.contact(self)
		clash(contact,true)
		slow=0.
		ui.announce("弹 反",BLUE)
		foe.armor=maxf(0.,foe.armor-35.)
		fade_cues(["blue","downcut"])
		enemy_state("stun",2. if foe.armor<=0. else 32./60.)
		blue_lift=32./60.
		shove=0.
		retreat_origin=b.position.x
		var retreat=.15 if plated else .30
		retreat_distance=clampf(retreat_origin+direction()*retreat,minf(retreat_origin,LEFT[wave]),maxf(retreat_origin,RIGHT[wave]))-retreat_origin
		if foe.armor<=0.:
			play("duel_break",-7)
			ui.announce("破 势",GOLD)
		b.pose="rebound"
		b.phase=0.
		action("riposte",21./60.)
		hero.pose="parry"
		hero.phase=0.
		buffered=""
		vx=0.
		return
	if guarding and kind!="red" and hero.facing==direction():
		energy-=(Elite.BLOCK[foe.skill] if foe.skill>=0 else 25)-(5 if arts.talent==1 else 0)
		play("guard",-4)
		if energy>0:
			counter.start(self,false)
			ui.announce("格 挡",GOLD)
			return
		energy=0
		ui.announce("破 防",RED)
	hp=maxi(0,hp-(Elite.DAMAGE[foe.skill] if foe.skill>=0 else Encounters.POWER[wave]+(5 if kind=="red" else 0)))
	arts.gain(5)
	hero.struck_line=b.attack_line
	hero.hurt_light=.56
	var crushing=foe.skill>=0
	vx=-direction()*(6.1 if crushing else 4.4)
	fx.split(at,-direction(),crushing)
	if crushing:
		fx.splash(hero.position,-direction())
		pulse=Vector3(-direction()*.085,-.064,.23)
	action("hurt",.75 if energy==0 and guarding and kind!="red" else .31)
	hero.pose="hurt"
	hero.phase=0.
	chain_time=0.
	impact(at,RED,.095 if crushing else .079,.13)
	play("slam",-3)
	ui.damage=.54
	if hp<=0:
		ended="败"
		hero.pose="stun"

func start_execution():
	fade_cues(["blue","red","crosswind","downcut"])
	stealth.alert(self)
	foe.skill=-1
	action("cinema",2.5)
	events.clear()
	buffered=""
	hero.pace=0
	foe.body.pace=0
	vz=0
	vx=0
	shove=0
	launch=0
	slow=0
	end_side=direction()
	hero.facing=end_side
	foe.body.facing=-end_side
	end_start=hero.position
	end_mark=foe.body.position
	var bound=LEFT[wave] if wave==0 or end_mark.x>=LEFT[wave] else (19.31 if upper else 8.96)
	end_mark.x=clampf(end_mark.x,bound+1.6,RIGHT[wave]-1.65)
	end_mark.y=ground(end_mark.x)
	end_goal=end_mark-Vector3.RIGHT*end_side*1.29
	finishing_hit=0
	executions+=1
	foe.body.pose="block"
	play("unsheathe",-6)
	ui.announce("",GOLD)

func cinema(dt):
	if dt>0.:squad.yield_space(self,dt)
	remaining-=dt
	var t=(duration-remaining)*1.216
	var body=foe.body
	var stride=smoothstep(1.42,1.886,t)
	var axis=Vector3.RIGHT*end_side
	hero.position=end_start.lerp(end_goal,smoothstep(0,.371,t))
	body.position=body.position.lerp(end_mark,minf(1.,dt*16.)) if t<.41 else end_mark
	hero.pose="slash"
	hero.technique="bind"
	hero.contact_phase=.47
	hero.phase=clampf(t/.796,0.,1.)
	body.pose="block"
	body.phase=0.
	if t>=.371 and finishing_hit==0:
		finishing_hit=1
		play("bind_steel",-4)
		clash(counter.contact(self),false)
	if t>.412:
		body.pose="pinned"
		body.phase=smoothstep(.49,1.4,t)
		body.position+=axis*.146*smoothstep(.4,.72,t)
	if t>.76:
		hero.technique=["sever","whirl","mountain"][hero.style]
		hero.contact_phase=.57
		hero.phase=clampf((t-.76)/1.423,0.,1.)
		hero.position-=axis*.16*sin(PI*smoothstep(.76,1.49,t))
		hero.position+=axis*2.84*stride
		hero.position.z=.74*sin(PI*stride)
	if t>1.394 and finishing_hit==1:
		finishing_hit=2
		play("finisher_wind",-5)
	if t>1.549 and finishing_hit==2:
		finishing_hit=3
		var hit=end_mark+Vector3(.02,1.16,.18)
		fx.split(hit,end_side,true)
		impact(hit,Color("ffbd8e"),.124,.101)
		pulse=Vector3(end_side*.06,-.04,.14)
		play("end",-3)
		play("bind_steel",-10)
		hp=mini(100,hp+16)
		foe.hp=0
	if t>1.576:
		body.pose="fall"
		body.phase=smoothstep(1.605,2.52,t)
		body.position+=axis*(.146+.19*body.phase)
		body.position.z=-.18*body.phase
		signal_lamp.light_color=Color("ed3720")
		signal_lamp.position=end_mark+Vector3(0.,1.37,-.9)
		signal_lamp.light_energy=10.*(1.-smoothstep(1.57,2.45,t))
	if t>2.09:
		hero.technique="salute"
		hero.contact_phase=.51
		hero.phase=clampf((t-2.09)/.86,0.,1.)
		if finishing_hit==3:
			finishing_hit=4
			play("sheath",-10)
			play("pound",-9)
			play("spray",-8)
	if remaining<=.00001:
		hero.position.z=0.
		hero.position.x=clampf(hero.position.x,19.31 if upper else -6.55,RIGHT[wave] if upper else (4.69 if wave==0 else 18.6))
		hero.position.y=ground(hero.position.x)
		action("idle",0)
		hero.pose="idle"
		events.clear()
		next_wave()

func cinematic_trail():
	var t=(duration-remaining)*1.216
	if t<.254 or (t>.606 and t<1.375) or t>1.87:return
	for j in (2 if hero.style==1 else 1):
		var sword=hero.swords[j]
		var p=sword.global_position
		var q=sword.to_global(Vector3(move.LENGTH[hero.style],.134,0))
		fx.trail(str("end/",j),[p,q,p,q],Color("ffaf71") if t<1. else Color("d7ae87"),.167)

func die():
	enemy_state("fall",.71)
	foe.body.phase=0

func next_wave():
	if training:
		foe.body.hide()
		enemy_state("dummy",999.)
		return
	foe.body.hide()
	launch=0
	shove=0
	recoil=0.
	chain_time=0.
	if squad.after_kill(self):return
	if wave==enemies.size()-1:
		ended="胜"
		ui.queue_redraw()
		return
	wave+=1
	squad.begin(self)
	ui.announce(Encounters.TITLE[wave],GOLD)

func update_camera(dt):
	var x=hero.position.x
	var y=hero.position.y
	var interest=clampf((foe.body.position.x-x)*.4,-1.71,1.71)
	if climbing:interest=.42
	if below:interest=0.
	var height=maxf(0.,y-ground(x))
	flight.camera_lift=lerpf(flight.camera_lift,height,1.-exp(-dt*11.))
	var target=Vector3(x+interest,ground(x)+2.44+flight.camera_lift*.47,10.13+flight.camera_lift*.44)
	if climbing:target.y=y+2.06
	elif below:target.y=y+1.86
	cam_base=cam_base.lerp(target,1.-exp(-dt*8.6))
	var focus=cam_base-Vector3(0,.52,10.13)
	var pos=cam_base
	if active and not below and not climbing and (wave<2 or upper):
		var duel=1.-smoothstep(2.6,4.3,distance())
		var aim=(hero.position+foe.body.position)*.5+Vector3.UP*1.57
		aim.y+=.46*(flight.camera_lift-height)-.34*maxf(0.,foe.body.position.y-ground(foe.body.position.x))
		pos=pos.lerp(aim+Vector3(0,.535,8.95+.64*flight.camera_lift),duel*.84)
		focus=focus.lerp(aim,duel*.84)
	if squad.deployed and not training and not below:
		var multi=1. if squad.count_live()>1 else 0.
		squad.wide=lerpf(squad.wide,multi,1.-exp(-dt*5.))
		var spread=squad.wide
		pos.x=lerpf(pos.x,x,.61*spread)
		focus.x=lerpf(focus.x,x,.61*spread)
		pos.z+=1.07*spread
	if mode in ["counter","brace"]:
		var t=duration-remaining
		var weight=smoothstep(0.,.232,t)*(1.-smoothstep(1.385,1.79,t)) if mode=="counter" else 0.
		var aim=(hero.position+foe.body.position)*.5+Vector3.UP*1.31
		pos=pos.lerp(aim+Vector3(-hero.facing*.65,.32,6.96),weight)
		focus=focus.lerp(aim,weight)
	if mode=="dodge" and slide.variant=="dodge" and not below and absf(foe.body.position.y-y)<1.42 and (foe.body.position.x-slide.start_x)*dodge_dir>0.:
		var frame=dodge_age*60.
		var amount=smoothstep(0.,7.,frame)*(1.-smoothstep(17.,29.,frame))*(1.-smoothstep(2.4,4.1,distance()))
		var aim=Vector3(foe.body.position.x+dodge_dir*lerpf(-.863,.672,smoothstep(5.,23.,frame)),y+1.38,0)
		pos=pos.lerp(aim+Vector3(0,.47,8.56),amount)
		focus=focus.lerp(aim,amount)
	lens.apply(self,dt,pos,focus)
