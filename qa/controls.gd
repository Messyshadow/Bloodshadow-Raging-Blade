extends SceneTree
# Run at 60 Hz. Dispatch through Godot so physical key bindings, held actions
# and axis thresholds participate in exactly the same decision as _input.

const LT=JOY_AXIS_TRIGGER_LEFT
const RT=JOY_AXIS_TRIGGER_RIGHT
const LB=JOY_BUTTON_LEFT_SHOULDER
const RB=JOY_BUTTON_RIGHT_SHOULDER
var g
var errors=[]
var ctrl_down=false

func _initialize():call_deferred("go")

func check(ok,label):
	if not ok:errors.append(label)
	print("PASS " if ok else "FAIL ",label)

func frames(n):
	for i in n:await physics_frame

func send(event):
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func key(code,down,echo=false):
	if code==KEY_CTRL:ctrl_down=down
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.ctrl_pressed=ctrl_down
	e.pressed=down
	e.echo=echo
	send(e)

func tap(code):
	key(code,true)
	key(code,false)

func button(code,down):
	var e=InputEventJoypadButton.new()
	e.button_index=code
	e.pressed=down
	send(e)

func press(code):
	button(code,true)
	button(code,false)

func axis(code,value):
	var e=InputEventJoypadMotion.new()
	e.axis=code
	e.axis_value=value
	send(e)

func place(level=0,charge=300):
	g.practice("dummy")
	g.debug_shapes=false
	g.training=false
	# Whiffs isolate what the button spent from what a successful hit earns.
	g.hero.position.x=-4.8
	g.arts.levels.fill(0)
	g.arts.levels[g.hero.style]=level
	g.arts.pure=charge

func chord(pad,reverse,delay,level,charge=300):
	place(level,charge)
	var order=[LT,RT] if pad else [KEY_Q,KEY_CTRL]
	if reverse:order.reverse()
	var label=("pad" if pad else "keyboard")+" reverse=%s gap=%d level=%d qi=%d"%[reverse,delay,level,charge]
	if pad:axis(order[0],.88)
	else:key(order[0],true)
	await frames(delay)
	check(g.mode=="idle" and g.arts.pure==charge and g.energy==100,"no early single "+label)
	if pad:axis(order[1],.94)
	else:key(order[1],true)
	await frames(2)
	if pad:
		# Neither trigger returns to neutral. Crossing the press threshold
		# again must not count as another press.
		for pressure in [.49,.85,.52,.93]:
			axis(LT,pressure)
			axis(RT,pressure)
	else:
		key(KEY_Q,true,true)
	await frames(7)
	if pad:
		axis(order[1],0.)
		axis(order[0],0.)
	else:
		key(order[1],false)
		key(order[0],false)
	var allowed=level==20 and charge>=200
	check(g.arts.kind==(2 if allowed else -1) and g.mode==("slash" if allowed else "idle"),"ultimate only "+label)
	check(g.hero.style==1 and g.arts.pure==charge-(200 if allowed else 0) and g.energy==100 and not g.guarding,"exact charge "+label)
	await frames(12)
	check(g.events.is_empty() and g.arts.pure==charge-(200 if allowed else 0) and g.energy==100,"no delayed fallback "+label)

func combat():
	for pad in [true,false]:
		for reverse in [false,true]:
			for delay in [0,2,5]:
				await chord(pad,reverse,delay,20)
			await chord(pad,reverse,2,19)
			await chord(pad,reverse,2,20,199)
		for skill in [false,true]:
			place()
			if pad:
				var trigger=RT if skill else LT
				axis(trigger,.9)
				axis(trigger,0.)
			else:tap(KEY_CTRL if skill else KEY_Q)
			await frames(9)
			check(g.hero.style==1 and g.arts.kind==(0 if skill else 1) and g.arts.pure==(300 if skill else 200) and g.energy==(75 if skill else 100),"single pad=%s skill=%s"%[pad,skill])
	place(20)
	button(LB,true)
	await frames(2)
	check(g.guarding and g.hero.pose=="block","LB guards")
	axis(LT,1.)
	axis(LT,0.)
	await frames(9)
	button(LB,false)
	check(g.arts.kind!=2 and g.arts.pure>=200,"LB plus LT cannot use the ultimate")

func movement():
	for direction in [0.,-1.,1.]:
		place()
		axis(JOY_AXIS_LEFT_X,direction)
		press(JOY_BUTTON_B)
		await frames(4)
		check(g.mode=="idle" and g.cooldown<=0. and g.executions==0,"no target B direction "+str(direction))
		axis(JOY_AXIS_LEFT_X,0.)
	place()
	press(RB)
	await frames(3)
	check(g.mode=="dodge","RB dodges")
	for direction in [-1.,1.]:
		place()
		g.hero.position.x=-2.6
		button(LB,true)
		await frames(3)
		var facing=g.hero.facing
		var x=g.hero.position.x
		axis(JOY_AXIS_LEFT_X,direction)
		press(JOY_BUTTON_B)
		await frames(8)
		check(g.mode=="blink" and g.hero.pose=="block" and g.hero.facing==facing and (g.hero.position.x-x)*direction>.5,"guard blink "+str(direction))
		axis(JOY_AXIS_LEFT_X,0.)
		await frames(12)
		check(g.guarding and g.mode!="dodge","guard restored")
		button(LB,false)

func menus():
	place(20)
	var mute=g.muted
	axis(LT,1.)
	await frames(2)
	tap(KEY_M)
	await frames(2)
	check(g.paused and g.book.page==1 and g.muted==mute,"M opens map without muting")
	var tab=g.book.tab
	axis(RT,.9)
	await frames(2)
	check(g.book.tab!=tab,"RT changes subpage")
	tap(KEY_M)
	await frames(2)
	check(not g.paused and g.muted==mute,"M closes map")
	axis(LT,.83)
	axis(RT,.84)
	await frames(12)
	axis(LT,0.)
	axis(RT,0.)
	check(g.mode=="idle" and g.arts.pure==300 and g.energy==100 and g.events.is_empty(),"menu cancels pending attacks and consumes held triggers")
	place()
	g.hp=31
	g.energy=17
	tap(KEY_R)
	await frames(2)
	check(g.hp==73 and g.supplies==[0,1] and g.active,"R heals without restarting")
	tap(KEY_T)
	await frames(2)
	check(g.energy==100 and g.supplies==[0,0],"T restores ordinary energy")
	tap(KEY_1)
	await frames(2)
	check(g.hero.style==2 and g.arts.pure==300,"1 switches to cleaver")
	tap(KEY_C)
	await frames(4)
	check(g.hero.crouching,"C enters stealth")
	tap(KEY_F12)
	await frames(2)
	check(not g.active and not g.hero.crouching and g.hp==100 and g.supplies==[1,1] and g.arts.pure==0,"F12 restarts")

func go():
	g=load("res://stage.tscn").instantiate()
	g.arts.progress_file="user://qa_controls_forge.cfg"
	g.book.settings_file="user://qa_controls_settings.cfg"
	root.add_child(g)
	await frames(12)
	await combat()
	await movement()
	await menus()
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	await frames(12)
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
