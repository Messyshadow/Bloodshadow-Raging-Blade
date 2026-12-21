extends SceneTree

var g
var errors=[]
var shots={}
func _initialize():call_deferred("start")
func snap(key):
	if shots.has(key):return
	shots[key]=true
	if DisplayServer.get_name()!="headless":
		RenderingServer.frame_post_draw.connect(save.bind(key),CONNECT_ONE_SHOT)
func save(key):
	root.get_texture().get_image().save_png("res://qa/"+key+".png")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:errors.append(label)

func start():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	for i in 46:await physics_frame
	snap("opening")
	await physics_frame
	for perfect in [false,true]:
		g.restart()
		g.hero.position.x=-1.19
		g.active=true
		g.foe.type="blue" if perfect else "plain"
		g.legacy=true
		g.training=perfect
		g.enemy_state("wind",.4 if perfect else .77)
		var spread=0.
		var frozen=0
		var height=0.
		for i in 212:
			await physics_frame
			if g.foe.state=="wind":
				if g.foe.t<.289 and not perfect:
					snap("guard0")
					Input.action_press("guard")
				if g.foe.t<.079 and perfect and g.guard_age>1.:tap_guard()
				if g.foe.t<.044 and not perfect:snap("guard1")
			if g.mode=="brace":
				if g.freeze>0:frozen+=1
				snap("guard2")
				if g.remaining<.161:snap("guard3")
				if g.remaining<.064:snap("guard4")
				spread=absf(-1.19-g.hero.position.x)
			if not perfect and i==76:
				snap("guard5")
				await physics_frame
				break
			if g.mode=="counter":
				var t=g.duration-g.remaining
				height=maxf(height,g.foe.body.position.y)
				for j in 6:
					if t>=[0.,.29,.543,.758,1.23,1.635][j]:snap("counter"+str(j))
			if perfect and i>60 and g.mode=="idle":break
		if perfect:
			check(g.foe.hp==77 and g.parries==1 and height>.69 and g.foe.body.swords[0].visible,"riposte damages twice, launches, lands and returns weapon")
		else:
			check(frozen==4 and spread>.69 and spread<.71 and g.energy==75 and g.hp==100,"4 frames of hitstop and 70cm backslide")
		Input.action_release("guard")
	g.restart()
	g.next_wave()
	g.active=true
	g.hero.position.x=2.9
	Input.action_press("descend")
	for j in 7:await physics_frame
	Input.action_release("descend")
	check(g.below and g.secret_seen,"enter underpass")
	Input.action_press("east")
	for j in 91:
		await physics_frame
		if g.hero.position.x>=6.12:snap("tunnel")
		if g.hero.position.x>10.34:break
	Input.action_release("east")
	check(g.supplies==[2,2],"collect one cache")
	Input.action_press("ascend")
	for j in 5:await physics_frame
	Input.action_release("ascend")
	check(not g.below and g.hero.position.y==2.,"exit uphill")
	g.hp=44
	g.energy=11
	g.events["heal"]=.15
	g.events["tonic"]=.15
	await physics_frame
	check(g.hp==86 and g.energy==100 and g.supplies==[1,1],"quick slots")
	check(shots.size()==14,"captured both sequences")
	print("RESULT ",errors)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 15:await process_frame
	quit(0 if errors.is_empty() else 1)

func tap_guard():
	var e=InputEventKey.new()
	e.physical_keycode=KEY_K
	e.keycode=KEY_K
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
