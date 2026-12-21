extends SceneTree

var g
var failed=[]
func check(condition,what):
	print("OK " if condition else "FAIL ",what)
	if not condition:failed.append(what)

func _initialize():
	call_deferred("run")

func setup(kind):
	g.restart()
	g.hero.position.x=g.foe.start.x-1.4
	g.foe.type=kind
	g.foe.body.facing=-1.
	g.active=true

func run():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	setup("blue")
	g.guard_age=.215
	g.guarding=true
	g.resolve_attack()
	check(g.hp==100 and g.parries==0 and g.energy==75,"early blue block drains stamina")
	setup("blue")
	g.enemy_state("wind",.4)
	await physics_frame
	tap_guard()
	for f in 5:await physics_frame
	g.resolve_attack()
	check(g.parries==1 and g.foe.state=="stun","timed blue block breaks guard")
	setup("red")
	g.guard_age=.1
	g.guarding=true
	g.resolve_attack()
	check(g.hp<100 and g.parries==0,"red pierces block")
	setup("red")
	g.mode="dodge"
	g.dodge_age=.095
	g.resolve_attack()
	check(g.evades==1 and g.hp==100 and g.foe.state=="stun","timed evade breaks guard")
	setup("plain")
	g.guarding=true
	g.resolve_attack()
	check(g.hp==100 and g.energy==75,"normal block")
	setup("plain")
	g.hp=1
	g.resolve_attack()
	check(g.ended=="败","defeat")
	g.events["reset_demo"]=.15
	await physics_frame
	check(g.ended=="" and g.hp==100 and g.foe.hp==116,"replay")
	setup("blue")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_RIGHT
	click.pressed=true
	g._input(click)
	await physics_frame
	check(g.guard_age<.04 and g.guarding,"right mouse guard")
	setup("red")
	g.foe.hp=12
	var key=InputEventKey.new()
	key.physical_keycode=KEY_F
	key.pressed=true
	g._input(key)
	await physics_frame
	check(g.mode=="slash" and g.heavy,"F remains heavy near execution")
	setup("red")
	g.foe.hp=12
	key.physical_keycode=KEY_E
	g._input(key)
	await physics_frame
	check(g.mode=="cinema","E prioritizes execution")
	key.physical_keycode=KEY_F
	setup("red")
	g._input(key)
	await physics_frame
	check(g.heavy and g.mode=="slash","F heavy attack")
	setup("red")
	g.active=false
	g.events["leap"]=.15
	for i in 10:await physics_frame
	check(g.hero.position.y>.45,"jump")
	g.events["menu"]=.15
	await physics_frame
	var at=g.hero.position
	for j in 12:await physics_frame
	check(g.paused and g.hero.position==at,"pause stops simulation")
	g.restart()
	g.wave=2
	g.foe=g.enemies[2]
	g.upper=true
	g.active=true
	g.hero.position=Vector3(19.37,5.4,0.)
	Input.action_press("descend")
	for j in 92:await physics_frame
	Input.action_release("descend")
	check(not g.upper and not g.climbing and g.hero.position.y==2.,"descend ladder")
	g.restart()
	check(g.stage.break_at(Vector3(3.12,0,0),1.,1.4),"break crate")
	for j in 90:await physics_frame
	check(g.stage.shards.size()==16 and g.stage.shards[0].quaternion.is_normalized(),"PhysX simulated 16 shards")
	g.restart()
	check(g.stage.shards.is_empty() and g.stage.boxes[1].visible,"reset shards")
	print("FAILED ",failed)
	quit(0 if failed.is_empty() else 1)

func tap_guard():
	var e=InputEventKey.new()
	e.physical_keycode=KEY_K
	e.keycode=KEY_K
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
