extends SceneTree
var g
var failures=[]
func _initialize():call_deferred("go")
func check(ok,description):
	if not ok:failures.append(description)
	print("PASS " if ok else "FAIL ",description)

func frames(n):
	for i in n:await physics_frame

func press_b():
	var button=InputEventJoypadButton.new()
	button.pressed=true
	button.button_index=JOY_BUTTON_B
	g._input(button)

func keyboard(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.physical_keycode=key
	e.pressed=true
	g._input(e)

func place(w,x):
	g.restart()
	g.foe.body.hide()
	g.wave=w
	g.upper=w>=2
	g.squad.begin(g)
	g.hero.position=Vector3(x,g.ground(x),0.)
	g.active=true

func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	await frames(4)
	place(8,116.13)
	var lion=g.foe
	var escort=g.squad.active[1]
	await frames(9)
	check(not lion.aware and not escort.aware and escort.body.facing==1. and absf(escort.body.rotation.y)<.01,"sleeping patrol faces away")
	g.hero.position.y+=.2
	g.vz=-3.
	check(not g.stealth.target(g),"no airborne ambush")
	g.hero.position.y=g.ground(g.hero.position.x)
	g.vz=0.
	g.stealth.alert(g)
	g.squad.advance(g,.017)
	g.squad.change(g,escort)
	g.foe.t=1.4
	g.hero.facing=1.
	lion.armor=4.
	g.start_move("L1")
	await frames(29)
	print("FIELD ",g.foe.title," ",lion.armor," ",lion.hp," ",lion.state," ",lion.body.pose," ",lion.body.position-g.hero.position," ",g.mode," hits ",g.hit_count)
	check(g.foe==escort and lion.armor==0 and lion.state=="stun" and lion.body.pose=="stun","off-turn elite kneels when broken")
	check(g.execution_target()==lion and g.close_kill(),"off-turn elite selectable")
	press_b()
	await frames(3)
	check(g.mode=="cinema" and g.foe==lion,"B executes the kneeling target")
	await frames(27)
	press_b()
	await frames(5)
	check(g.foe==escort and g.squad.defeated==1 and escort.hp>0 and g.mode=="idle","control returns after execution")
	place(8,115.6)
	g.stealth.alert(g)
	g.foe.body.facing=-1.
	g.foe.type="red"
	g.mode="dodge"
	g.dodge_age=.092
	g.resolve_attack()
	check(g.evades==1 and not g.ready_kill() and g.foe.armor==120.,"perfect red dodge cannot bypass posture")
	place(8,115.6)
	g.stealth.alert(g)
	g.foe.body.facing=-1.
	g.foe.type="blue"
	g.enemy_state("wind",.38)
	await frames(2)
	tap_guard()
	await frames(3)
	g.resolve_attack()
	await frames(43)
	check(g.foe.armor==85. and not g.ready_kill(),"short parry recovery retains poise loss")
	g.foe.type="blue"
	g.enemy_state("wind",.44)
	await frames(2)
	tap_guard()
	await frames(3)
	g.resolve_attack()
	check(g.foe.armor==50.,"successive parries accumulate")
	g.start_move("L1")
	g.do_hit(g.foe.body.position+Vector3.UP)
	check(g.foe.armor==38.,"riposte also damages posture")
	place(8,115.6)
	g.stealth.alert(g)
	g.foe.hp=12
	g.Elite.start(g)
	check(g.Elite.armored(g.foe) and not g.ready_kill(),"low HP does not override hyper armour")
	place(0,-3.5)
	press_b()
	keyboard(KEY_H)
	await physics_frame
	check(g.mode=="idle","B never dodges if device changes")
	place(0,-3.5)
	keyboard(KEY_E)
	var motion=InputEventJoypadMotion.new()
	motion.axis=JOY_AXIS_RIGHT_X
	motion.axis_value=.75
	g._input(motion)
	await physics_frame
	check(g.mode=="idle","E never becomes dodge")
	place(1,2.9)
	Input.action_press("descend")
	press_b()
	await physics_frame
	Input.action_release("descend")
	check(g.below and g.mode!="dodge","down near hatch enters passage even with B")
	place(2,18.4)
	g.upper=false
	g.hero.position.y=2.
	Input.action_press("ascend")
	press_b()
	await physics_frame
	Input.action_release("ascend")
	check(g.climbing and g.mode!="dodge","up near ladder climbs even with B")
	place(4,g.Encounters.X[4]-4.4)
	keyboard(KEY_C)
	await frames(16)
	Input.action_press("east")
	await frames(96)
	Input.action_release("east")
	await frames(7)
	check(g.stealth.target(g) and not g.squad.deployed,"unmodified patrol allows crouched approach")
	keyboard(KEY_E)
	await frames(86)
	check(g.squad.defeated==1 and g.foe.aware and g.foe.body.visible and g.foe.slot==1,"remaining guard alerted by ambush")
	print("RESULT ",failures)
	quit(0 if failures.is_empty() else 1)

func tap_guard():
	var e=InputEventKey.new()
	e.physical_keycode=KEY_K
	e.keycode=KEY_K
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
