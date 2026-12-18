extends Node3D

const Actor=preload("res://scripts/actor.gd")
const Stage=preload("res://scripts/foundry.gd")
const Overlay=preload("res://scripts/overlay.gd")
const FX=preload("res://scripts/impact.gd")
const NAMES=["巡炉卫","铜面监工","镇关使 · 赤魇"]
const WEAPONS=["寒鸦刀","断魂双刃","斩炉重刃"]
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
const PARRY=.205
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
	bind("heal",[KEY_3],[],0,JOY_AXIS_TRIGGER_LEFT)
	bind("tonic",[KEY_4],[],0,JOY_AXIS_TRIGGER_RIGHT)
	bind("reset_demo",[KEY_R],[JOY_BUTTON_BACK])
	bind("menu",[KEY_ESCAPE],[JOY_BUTTON_START])
	add_child(stage)
	stage.setup()
	add_child(cam)
	cam.fov=35.6
	cam.current=true
	add_child(hero)
	hero.assemble(stage.meshes,false)
	for i in 3:
		var unit=Actor.new()
		add_child(unit)
		unit.assemble(stage.meshes,true)
		if i==2:unit.bone(unit.head,"Crest",Vector3.ZERO)
		unit.scale=Vector3.ONE*[1.23,1.27,1.32][i]
		enemies.append({"body":unit,"start":[Vector3(.72,0,0),Vector3(14.36,2,0),Vector3(26.1,5.4,0)][i],
			"max":[116,151,226][i]})
	signal_lamp=stage.glow(Vector3.ZERO,BLUE,0,3.)
	follow_light=stage.glow(Vector3.ZERO,Color("e7edff"),2.24,3.08)
	add_child(fx)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.game=self
	for sound in ["hall","rain","clang","shift","guard","red","blue","end","step","heavy","evade","hit","hit_b","slam","wood","slice","step_b","step_c","step_d","land","draw","flick","iron_drop","disarm","skid"]:
		volumes[sound]=load("res://assets/"+sound+".wav")
	play("hall",-17,true)
	play("rain",-23,true)
	restart()

func play(key,volume=-6.,loop=false):
	assert(volumes.has(key) and volumes[key]!=null,"Missing sound "+key)
	if DisplayServer.get_name()=="headless":return
	var a=AudioStreamPlayer.new()
	a.stream=volumes[key]
	if loop:
		a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		a.stream.loop_end=int(a.stream.get_length()*a.stream.mix_rate)
	else:
		a.pitch_scale=randf_range(.957,1.052)
		a.finished.connect(a.queue_free)
	a.volume_db=volume-2.
	add_child(a)
	a.play()

func restart():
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
	foe=enemies[0]
	for e in enemies:
		e.merge({"hp":e.max,"armor":100.,"state":"wait","t":.53,"span":.53,"attack":0,"brace_cd":0.,"braced":false,"type":"","lit":false},true)
		e.body.position=e.start
		e.body.facing=-1.
		e.body.rotation.z=0
		e.body.pose="idle"
		e.body.pace=0
		e.body.hurt_light=0
		e.body.flinch=0
		e.body.recovering=false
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
	for action in ["heal","tonic","evade","guard","light","heavy","finish","leap","switch","previous","menu","reset_demo"]:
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
	shake_time=maxf(0.,shake_time-real)
	if freeze>0:
		freeze-=real
		fx.advance(real*.33)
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
	elif mode in ["counter","brace"]:
		counter.advance(self,dt)
	else:
		play_hero(dt)
		if mode!="cinema" and not below:
			play_enemy(dt)
	explored=maxf(explored,hero.position.x)
	hero.animate(dt)
	if mode=="slash":sample_attack()
	if mode=="dodge" and slide.perfect:
		var f=Slide.frame(dodge_age)
		if f>=slide.next_ghost and f<=18:
			fx.ghost(hero)
			slide.next_ghost=f+3
	if hero.heel and hero.pose in ["idle","climb"] and absf(hero.pace)>1.:
		foot_index=(foot_index+1)%4
		play(["step","step_b","step_c","step_d"][foot_index],-22.4)
	foe.body.recovering=sweep_left<0. and foe.state=="stun"
	foe.body.animate(dt)
	if mode=="counter":counter.trail(self)
	elif mode=="cinema":cinematic_trail()
	elif foe.body.pose=="sweep" and foe.body.phase>-.146 and foe.body.phase<.35:
		var blade=foe.body.swords[0]
		var handle=blade.global_position
		fx.trail("sweep",[handle,handle,blade.to_global(Vector3(.49,0,0)),blade.to_global(Vector3(1.36,.31,0))],Color("ffc9a3"),.092)
	elif foe.state=="strike" and foe.body.phase<.655:
		var sword=foe.body.swords[0]
		var p=sword.global_position
		fx.trail("enemy", [p,p,p,sword.to_global(Vector3(1.21,.13,0))],RED if foe.type=="red" else BLUE if foe.type=="blue" else GOLD,.142)
	follow_light.position=hero.position+Vector3(-.67,2.16,1.37)
	update_camera(dt)

func ground(x):
	if below:return -5.35
	return 5.4 if upper else clampf((x-5.)*.5,0.,2.)

func distance():
	return absf(foe.body.position.x-hero.position.x)

func direction():
	return 1. if foe.body.position.x>=hero.position.x else -1.

func ready_kill():
	return foe.hp>0 and foe.hp<=foe.max*.245 and foe.state!="fall"

func close_kill():
	return not below and ready_kill() and distance()<=2.29 and absf(hero.position.y-foe.body.position.y)<1.1

func move_x(change,through=false):
	var p=hero.position
	if below:
		hero.position.x=clampf(p.x+change,2.17,11.43)
		return
	var goal=clampf(p.x+change,19.31 if upper else -6.55,33.2 if upper else 18.6)
	if wave==0:goal=minf(goal,4.69)
	if not through and foe.hp>0 and absf(p.y-foe.body.position.y)<1.23 and distance()<1.45:
		if change*direction()>0:
			goal=p.x+direction()*minf(absf(change),maxf(0,distance()-.983))
	hero.position.x=goal

func action(state,span):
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

func play_hero(dt):
	guard_age+=dt
	dodge_age+=dt
	chain_time-=dt
	cooldown-=dt
	buffer_time-=dt
	combo_timeout-=dt
	remaining=maxf(0.,remaining-dt)
	if chain_time<=0:chain=0
	if combo_timeout<=0:combo=0
	if buffer_time<=0:buffered=""
	if mode=="dodge":
		if Slide.frame(dodge_age)>30 or (Slide.frame(dodge_age)>=Slide.CANCEL and (events.has("light") or events.has("heavy"))):
			hero.position.z=0.
			mode="idle"
	elif mode!="idle" and remaining<=0:mode="idle"
	var dx=Input.get_axis("west","east")
	var dy=Input.get_axis("descend","ascend")
	if not active and (absf(dx)>.1 or not events.is_empty() or absf(dy)>.1):
		active=true
	if mode=="idle" and not climbing and not events.has("evade"):supplies_and_passage(dy)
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
	if mode=="bounce" and events.has("heavy"):
		buffered="heavy"
		buffer_time=.26
		events.erase("heavy")
	if mode not in ["hurt","dodge"] and (mode!="bounce" or remaining<.087):
		var swap=int(take("switch"))-int(take("previous"))
		if swap:
			if mode=="slash":action("idle",0)
			combo=0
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
			slide.begin(self,dx)
		elif take("guard"):
			guard_age=0
			buffered=""
			if distance()<3.3:hero.facing=direction()
			action("block",.192)
		elif take("leap") and hero.position.y<=ground(hero.position.x)+.03:
			vz=7.49
			play("evade",-13)
			action("idle",0.)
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
	guarding=mode=="block" or (mode=="idle" and Input.is_action_pressed("guard"))
	if not guarding:energy=minf(100,energy+dt*17)
	hero.phase=1.-remaining/maxf(duration,.001)
	hero.pose=mode
	hero.pace=0.
	var on_floor=hero.position.y<=ground(hero.position.x)+.018 and vz<=0
	if mode=="dodge":
		slide.advance(self,on_floor)
	elif mode=="slash":
		move_x(hero.facing*(move.step_at(hero.phase)-move.step_at(maxf(0.,hero.phase-dt/duration))))
		if not move.sounded and hero.phase*duration>=move.beat*duration-(.135 if heavy else .066):
			move.sounded=true
			play("heavy" if heavy or hero.style==2 else ("flick" if hero.style==1 else "slice"),-9)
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
		vx=move_toward(vx,dx*(1.62 if guarding else 5.29),dt*39)
		move_x(vx*dt)
		hero.pace=vx
		if not on_floor:hero.pose="air"
	if on_floor: hero.position.y=ground(hero.position.x)
	vz-=20.3*dt
	hero.position.y+=vz*dt
	if hero.position.y<=ground(hero.position.x):
		if vz < -4.5:play("land",-16)
		hero.position.y=ground(hero.position.x)
		vz=0

func sample_attack():
	var t=hero.phase
	var idx=hero.style
	if t<move.beat-.22 or t>move.beat+.255:return
	var tint=[Color("ffcc87"),Color("70c9cc"),Color("ec532c")][idx]
	for hand in 2:
		if hand!=move.hand and not hero.motion.dual:continue
		var points=move.sample(hero,hand)
		fx.trail(str(swing_id,"/",hand),points,tint,.155 if heavy else .105)
		if t<move.beat-.048 or t>move.beat+.138:continue
		if not move.box_checked and t>=move.beat:
			move.box_checked=true
			if stage.break_at(hero.position,hero.facing,RANGE[idx]+(.15 if heavy else 0.)):
				play("wood",-7)
				impact(hero.position+Vector3(hero.facing,1,0),GOLD,.032,.035)
		if foe.hp<=0 or distance()>RANGE[idx]+.12 or (direction()!=hero.facing and distance()>.36):continue
		var point=move.contact(foe.body,points)
		if point!=null:do_hit(point)

func do_hit(point):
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
		impact(contact,GOLD,.082,.084)
		fx.split(contact,-hero.facing,false)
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
	var damage=roundi(move.damage*(1.26 if exposed else 1.))
	var was_low=ready_kill()
	var start_hp=foe.hp
	foe.hp=maxi(0,foe.hp-damage)
	if not was_low and foe.hp<=foe.max*.245:
		foe.hp=maxi(1,foe.hp)
		stagger(1.9)
		# Leave time for an intentional execution after a buffered string.
		buffered=""
	elif foe.hp>0 and not exposed:
		foe.armor-=move.poise
		if foe.armor<=0:
			stagger(1.46)
		elif foe.state not in ["wind","strike"]:
			recoil=.22 if force else .122
			foe.body.pose="hurt"
			foe.body.phase=0.
	var armored=foe.state in ["wind","strike"]
	var lift=move.name in ["rise","heave","reverse"]
	foe.body.flinch=.27 if armored else .85
	foe.body.impact_pitch=.66 if lift else (-.46 if heavy else .35)
	shove=move.push*hero.facing*(.19 if armored else 1.)
	if lift and not armored:launch=2.96 if hero.style==2 else 2.13
	if heavy and not armored:launch=-4.2
	chain+=1
	chain_time=1.39
	foe.body.hurt_light=.37 if force else .21
	var center=point+Vector3(0,.0,.096)
	fx.split(center,hero.facing,force)
	impact(center,GOLD,move.stop,.101 if force else .044)
	pulse=Vector3(hero.facing*.061,.073 if lift else -.041,.57 if heavy else .193)
	play("slam" if force else ("hit_b" if move.index==1 else "hit"),-5)
	ui.number(center,start_hp-foe.hp)
	if foe.hp<=0:die()

func advance_reaction(dt):
	var b=foe.body
	if absf(shove)>.001:
		var portion=shove*(1.-exp(-dt*13.))
		b.position.x=clampf(b.position.x+portion,[-6.,7.,19.65][wave],[4.51,18.,32.71][wave])
		shove-=portion
	launch-=dt*24.
	var height=ground(b.position.x)
	b.position.y=maxf(height,b.position.y+launch*dt)
	if b.position.y<=height:launch=0.

func impact(at,tint,stop,strength):
	freeze=maxf(stop,freeze)
	shake=maxf(strength*.72,shake)
	fx.burst(at,tint,33 if strength>.09 else 19)
	ui.flash=tint
	ui.flare=strength*.49
	if pad:Input.start_joy_vibration(pad_id,minf(strength*7,1),minf(strength*5,1),stop+.058)

func enemy_state(state,time):
	sweep_left=0.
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
	if foe.state!="fall":advance_reaction(dt)
	foe.brace_cd-=dt
	foe.t-=dt
	body.phase=clampf(1.-foe.t/foe.span,0,1)
	match foe.state:
		"wait":
			body.pose="idle"
			body.facing=-direction()
			if recoil>0:
				recoil-=dt
				body.pose="hurt"
				body.phase=1.-recoil/.22
				return
			if distance()>1.74 and distance()<7.3:
				body.pace=body.facing*(1.78+wave*.41)
				body.position.x+=body.pace*dt
				body.position.y=ground(body.position.x)
			if distance()<2.24 and foe.brace_cd<=0. and not ready_kill() and (wave>0 or foe.attack>=2):
				enemy_state("deflect",.57+.052*wave)
				foe.braced=false
				foe.brace_cd=3.46
				body.pose="deflect"
				body.phase=0.
				return
			if distance()<2.05 and foe.t<=0:
				foe.type=[["blue","red","plain"],["red","blue","plain","blue"],["blue","red","red","plain","blue","plain"]][wave][foe.attack%[3,4,6][wave]]
				foe.attack+=1
				enemy_state("wind",(.87 if foe.type=="red" else (.79 if foe.type=="blue" else .55))-.052*wave)
				if foe.type!="plain":play(foe.type,-12)
		"deflect":
			body.facing=-direction()
			body.pose="deflect"
			if foe.t<=0:enemy_state("wait",.034)
		"wind":
			body.pose="wind"
			if foe.type=="red":
				body.pose="sweep"
				body.phase-=1.
			if foe.t>.286:body.facing=-direction()
			if foe.type!="plain":
				signal_lamp.position=body.position+Vector3(.24*body.facing,1.76,.63)
				signal_lamp.light_color=BLUE if foe.type=="blue" else RED
				signal_lamp.light_energy=lerpf(2.7,7.8,1.-foe.t/foe.span)
				if foe.t<=(PARRY if foe.type=="blue" else EVADE) and not foe.lit:
					foe.lit=true
					fx.burst(body.position+Vector3.UP*1.76,signal_lamp.light_color,11)
			if foe.t<=0:
				body.technique="chop"
				body.contact_phase=.4
				body.pose="slash"
				body.phase=.39
				enemy_state("strike",.32)
				if foe.type=="red":
					body.pose="sweep"
					body.phase=0.
				resolve_attack()
		"strike":
			body.pose="slash"
			if foe.type=="red":body.pose="sweep"
			else:body.phase=.39+.61*body.phase
			if foe.t<=0:enemy_state("wait",.57-.096*wave)
		"stun":
			body.pose="stun"
			if sweep_left>0.:
				sweep_left-=dt
				body.pose="sweep"
				body.phase=minf(1.,1.-sweep_left/.32)
				if sweep_left<=0.:sweep_left=-1.
			elif sweep_left<0.:
				# Recover the blade and face the player while still vulnerable.
				body.pose="idle"
				body.facing=-direction()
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
	var sword=b.swords[0]
	var start=sword.global_position
	fx.trail("enemy",[start,start,start,sword.to_global(Vector3(1.22,.127,0))],tint,.14)
	play("heavy",-5)
	if absf(b.position.y-hero.position.y)>1.32:return
	var at=hero.position+Vector3(0,1.12,.19)
	var passed=(slide.start_x-b.position.x)*b.facing>0. and direction()==b.facing and absf(slide.start_x-b.position.x)<2.55
	if mode=="dodge" and Slide.safe(dodge_age) and (distance()<=2.54 or passed):
		slide.perfect=true
		slide.next_ghost=Slide.frame(dodge_age)+1
		shake=.021
		slow=.34
		if pad:Input.start_joy_vibration(pad_id,.27,.11,.098)
		evades+=1
		play("shift",-3)
		ui.announce("鬼 步",JADE)
		if kind=="red":
			stagger(1.55)
			sweep_left=.32
			b.pose="sweep"
			b.phase=0.
		return
	if distance()>2.54 or (direction()==b.facing and distance()>.52):return
	if mode=="dodge":hero.position.z=0.
	if kind!="red" and guard_age<=PARRY and mode not in ["hurt","slash"]:
		parries+=1
		energy=minf(100,energy+32)
		play("clang",-1)
		if kind=="blue" and hero.style==1 and hero.position.y<=ground(hero.position.x)+.06 and not ready_kill():
			stagger(1.63)
			counter.start(self,true)
			ui.announce("弹 反",BLUE)
			return
		impact(at+Vector3(direction()*.59,.16,0),BLUE,.123,.145)
		slow=.24
		ui.announce("弹 反",BLUE)
		if kind=="blue" or foe.armor<=49:
			stagger(1.63)
		else:
			foe.armor-=49
		return
	if guarding and kind!="red":
		energy-=30 if kind=="blue" else 25
		play("guard",-4)
		if energy>0:
			counter.start(self,false)
			ui.announce("格 挡",GOLD)
			return
		energy=0
		ui.announce("破 防",RED)
	hp=maxi(0,hp-([11,14,17][wave]+(5 if kind=="red" else 0)))
	hero.hurt_light=.89
	vx=-direction()*4.4
	action("hurt",.31)
	hero.pose="hurt"
	hero.phase=0.
	chain_time=0.
	impact(at,RED,.079,.13)
	play("slam",-3)
	ui.damage=.54
	if hp<=0:
		ended="败"
		hero.pose="stun"

func start_execution():
	action("cinema",3.04)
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
	end_mark.x=clampf(end_mark.x,[-5.,9.2,21.2][wave],[3.,17.,31.3][wave])
	end_mark.y=ground(end_mark.x)
	end_goal=end_mark-Vector3.RIGHT*end_side*1.29
	finishing_hit=0
	executions+=1
	foe.body.pose="block"
	play("draw",-6)
	ui.announce("",GOLD)

func cinema(dt):
	remaining-=dt
	var t=duration-remaining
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
		play("clang",-6)
		impact(end_mark-axis*.654+Vector3(0,1.39,.094),GOLD,.079,.059)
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
		play("heavy",-5)
	if t>1.549 and finishing_hit==2:
		finishing_hit=3
		var hit=end_mark+Vector3(.02,1.16,.18)
		fx.split(hit,end_side,true)
		impact(hit,Color("ffbd8e"),.124,.101)
		pulse=Vector3(end_side*.06,-.04,.14)
		play("end",-3)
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
			play("shift",-15)
	if remaining<=0:
		hero.position.z=0.
		hero.position.x=clampf(hero.position.x,19.31 if upper else -6.55,33. if upper else (4.69 if wave==0 else 18.6))
		hero.position.y=ground(hero.position.x)
		action("idle",0)
		hero.pose="idle"
		events.clear()
		next_wave()

func cinematic_trail():
	var t=duration-remaining
	if t<.254 or (t>.606 and t<1.375) or t>1.87:return
	for j in (2 if hero.style==1 else 1):
		var sword=hero.swords[j]
		var p=sword.global_position
		var q=sword.to_global(Vector3(move.LENGTH[hero.style],.134,0))
		fx.trail(str("end/",j),[p,q,p,q],Color("ffaf71") if t<1. else Color("e23020"),.167)

func die():
	enemy_state("fall",.71)
	foe.body.phase=0

func next_wave():
	foe.body.hide()
	launch=0
	shove=0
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
	if below:interest=0.
	var target=Vector3(x+interest,y+2.44-maxf(0.,y-ground(x))*.48,10.13)
	if climbing:target.y=y+2.06
	elif below:target.y=y+1.86
	cam_base=cam_base.lerp(target,1.-exp(-dt*8.6))
	var focus=cam_base-Vector3(0,.52,10.13)
	var pos=cam_base
	var blend=0.
	var roll=0.
	if active and not below and mode!="cinema" and not climbing and (wave<2 or upper):
		var duel=1.-smoothstep(2.6,4.3,distance())
		var aim=(hero.position+foe.body.position)*.5+Vector3.UP*1.57
		pos=pos.lerp(aim+Vector3(0,.535,8.95),duel*.84)
		focus=focus.lerp(aim,duel*.84)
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
	if mode=="cinema":
		var t=duration-remaining
		blend=smoothstep(.0,.337,t)*(1.-smoothstep(2.477,3.032,t))
		var axis=Vector3.RIGHT*end_side
		var aim=end_mark-axis*.59+Vector3.UP*1.31
		var orbit=aim+Vector3(-end_side*1.49,.33,4.52)
		if t<.745:
			# The lock. Track the gap between guards from slightly below shoulder height.
			aim.y+=.258
			orbit+=Vector3(end_side*t*2.2,-.39*t,-.52*t)
			roll=-.054*t*end_side
		elif t<1.519:
			# Eye line from the opponent's side. Keep the camera clear of the mask.
			var u=smoothstep(.745,1.518,t)
			aim=hero.position+Vector3(.135*end_side,1.373,.11)
			orbit=aim+Vector3((1.16-.46*u)*end_side,-.228,.0)+Vector3.BACK*(1.955+.62*u)
			roll=.058*end_side
		else:
			# Cross the action on a wider lens, then follow the survivor.
			var u=smoothstep(1.519,2.41,t)
			aim=end_mark+axis*(-.166+1.075*u)+Vector3.UP*(1.046+.091*u)
			orbit=aim+Vector3((-.64+2.42*u)*end_side,-.46+.58*u,4.57-.79*u)
			roll=-.064*(1.-u)*end_side
		pos=pos.lerp(orbit,blend)
		focus=focus.lerp(aim,blend)
	cam.fov=lerpf(35.6,31.5,blend)
	stage.set_focus(blend)
	var jolt=Vector3(sin(timer*137.+freeze*108.),cos(timer*176.-freeze*136.),0.)*shake
	cam.position=pos+jolt+Vector3(pulse.x,pulse.y,-pulse.z)
	cam.look_at(focus+jolt*.59+Vector3(pulse.x,pulse.y,0.),Vector3.UP)
	cam.rotate_object_local(Vector3.BACK,roll*blend)
	if shake_time>0.:
		shake=.092*shake_time/.12
	else:shake*=.814
	pulse=pulse.lerp(Vector3.ZERO,.142)
