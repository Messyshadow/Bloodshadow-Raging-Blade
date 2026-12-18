extends SceneTree
var g
var errors=[]
var visual=DisplayServer.get_name()!="headless"
var pictures={}
func _initialize():call_deferred("run")

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:errors.append(label)

func snap(key):
	if pictures.has(key):return
	pictures[key]=true
	if visual:RenderingServer.frame_post_draw.connect(save.bind(key),CONNECT_ONE_SHOT)
func save(key):root.get_texture().get_image().save_png("res://qa/"+key+".png")

func stage(side,gap=1.91):
	g.restart()
	g.hero.position.x=g.foe.start.x-side*gap
	g.hero.facing=side
	g.foe.body.facing=-side
	g.foe.type="red"
	g.active=true
	g.enemy_state("wind",.87)

func run():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	for i in 26:await physics_frame
	for side in [1.,-1.]:
		stage(side)
		var prefix="slide" if side>0 else "mirror"
		var ghost=false
		var depth=0.
		var recovered=false
		for i in 122:
			await physics_frame
			if g.foe.state=="wind" and g.foe.t<.271:snap(prefix+"0")
			if g.foe.state=="wind" and g.foe.t<.143 and g.mode=="idle":
				g.events["evade"]=.15
			if g.mode=="dodge":
				var f=g.Slide.frame(g.dodge_age)
				for j in 4:
					if f>=[4,9,14,22][j]:snap(prefix+str(j+1))
				depth=maxf(depth,g.hero.position.z)
				if g.slow>0. and g.slide.next_ghost>11:ghost=true
			elif g.evades and not recovered:
				recovered=true
				check(g.hp==100 and g.evades==1 and ghost,"perfect dodge and ghost "+prefix)
				check(depth>.52 and g.hero.position.z==0. and g.hero.facing==-side and g.direction()==-side,"side swap "+prefix)
				check(absf(absf(g.hero.position.x-g.slide.start_x)-3.55)<.001,"3.55 m "+prefix)
			if recovered and i>99:snap(prefix+"5")
		check(recovered,"completed "+prefix)
	check(pictures.size()==12,"two full storyboards")
	for variant in ["retreat","sidestep","air_step"]:
		stage(1.)
		g.enemy_state("wait",8.)
		if variant=="retreat":Input.action_press("west")
		if variant=="sidestep":Input.action_press("descend")
		if variant=="air_step":
			g.hero.position.y=.81
			g.vz=2.3
		var x=g.hero.position.x
		g.events["evade"]=.15
		for j in 11:await physics_frame
		snap(variant)
		check(g.hero.pose==variant and g.hero.swords[0].global_transform.is_finite(),"pose "+variant)
		if variant=="retreat":check(g.hero.position.x<x and g.hero.facing==1.,"backstep faces foe")
		if variant=="sidestep":check(g.hero.position.z>.81 and g.hero.position.x==x,"sidestep depth")
		Input.action_release("descend")
		Input.action_release("west")
		for j in 21:await physics_frame
		check(g.hero.position.z==0. and g.mode=="idle","settle "+variant)
	if not visual:
		for f in range(1,31):
			stage(1.)
			g.mode="dodge"
			g.dodge_age=(f-1)/60.
			g.resolve_attack()
			if (g.hp==100)!=(f>=4 and f<=18):errors.append("invulnerability "+str(f))
		check(errors.is_empty(),"damage boundary frames 1 through 30")
		for attack in ["","light","heavy"]:
			stage(1.)
			g.enemy_state("wait",9.)
			g.events["evade"]=.15
			var ticks=0
			for i in 34:
				await physics_frame
				if g.mode!="dodge":break
				ticks+=1
				if ticks==21 and attack!="":g.events[attack]=.15
			check(ticks==(30 if attack=="" else 22) and (g.mode=="idle" if attack=="" else g.mode=="slash" and g.heavy==(attack=="heavy")),"duration and cancel "+attack+" ticks "+str(ticks))
		stage(-1.)
		g.hero.position.x=-6.39
		Input.action_press("west")
		g.events["evade"]=.15
		for j in 31:await physics_frame
		Input.action_release("west")
		check(is_equal_approx(g.hero.position.x,-6.55) and g.hero.position.z==0.,"wall clamp")
	print("RESULT ",errors)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 15:await process_frame
	quit(0 if errors.is_empty() else 1)
