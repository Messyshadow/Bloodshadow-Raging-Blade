extends SceneTree
var g
var errors=[]
func _initialize():call_deferred("go")
func check(ok,label):
	if not ok:errors.append(label)
	print("PASS " if ok else "FAIL ",label)
func chain(commands,air,side,gap=1.28):
	g.practice("dummy")
	g.hero.facing=side
	g.hero.position.x=g.foe.body.position.x-gap*side
	g.foe.body.facing=-side
	if air:
		g.events["leap"]=.15
		for i in 5:await physics_frame
	var sent=0
	var receipts=[]
	var prior=100
	var used=[]
	for i in 175:
		if sent==0 or (g.mode=="slash" and sent<commands.length() and used.size()==sent and g.move.frame(g.hero.phase)>=g.move.spec[3]-2):
			g.events["light" if commands[sent]=="J" else "heavy"]=.15
			sent+=1
		await physics_frame
		if g.mode=="slash" and g.move.name not in used:used.append(g.move.name)
		if g.foe.hp!=prior:
			prior=g.foe.hp
			receipts.append(prior)
		if i>8 and g.mode=="idle" and g.hero.position.y<=0.:break
	print(commands," ",used," ",receipts)
	return receipts
func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	for side in [1.,-1.]:
		for row in [["J",false,[90]],["JJJ",false,[90,78,60]],["KK",false,[74,38]],["JKJK",false,[90,70,60,28]],["JJJ",true,[92,83,68]],["JJK",true,[92,83,51]],["K",true,[68]],["JJJ",false,[],4.9]]:
			var hp=await chain(row[0],row[1],side,row[3] if row.size()==4 else 1.28)
			check(hp==row[2],str(row[0]," air=",row[1]," dir=",side," hp=",hp))
	# A victim entering behind the diver is outside both blades but inside the landing radius.
	g.practice("dummy")
	g.hero.position.x=g.foe.body.position.x-4.
	g.events["leap"]=.15
	for i in 14:await physics_frame
	g.events["heavy"]=.15
	await physics_frame
	g.foe.body.position.x=g.hero.position.x-1.48
	for i in 36:await physics_frame
	var splash=[g.foe.hp]
	check(splash==[80],"splash only "+str(splash))
	g.practice("dummy")
	g.pair_test=true
	g.enemies[1].hp=100
	g.enemies[1].body.position=g.foe.body.position+Vector3(.1,0,-.14)
	g.events["light"]=.15
	for i in 26:await physics_frame
	check(g.foe.hp==90 and g.enemies[1].hp==90 and g.hit_count==2,"two independent victims")
	for f in [6,7]:
		g.practice("blue")
		await physics_frame
		tap_guard()
		for j in f:await physics_frame
		g.resolve_attack()
		check(g.parries==int(f==6) and g.hp==100,"guard "+str(f))
		for i in 31:await physics_frame
		check(g.foe.hp==100,"no auto-counter")
	for f in [3,4,8,9,18,19]:
		g.practice("red")
		g.mode="dodge"
		g.dodge_age=(f-1)/60.
		g.resolve_attack()
		check((g.hp==100)==(f>=4 and f<=18) and g.evades==int(f>=4 and f<=8),"red "+str(f))
	for kind in ["blue","red"]:
		g.practice(kind)
		var countered=false
		for i in 109:
			if i==(20 if kind=="blue" else 24):
				if kind=="blue":tap_guard()
				else:g.events.evade=.15
			if i==(40 if kind=="blue" else 52):g.events["light"]=.15
			await physics_frame
			if g.mode=="slash" and g.move.name==kind.capitalize():countered=true
		check(countered and g.foe.hp==(78 if kind=="blue" else 80),kind+" manual riposte "+str(g.foe.hp))
	for method in ["finish","skip","gone"]:
		g.practice("plain")
		g.enemy_state("dummy",999.)
		g.hp=50
		g.hero.position.x=g.foe.body.position.x-1.15
		for key in ["H1","H2"]:
			g.start_move(key)
			for i in 55:await physics_frame
		check(g.foe.armor==0 and g.foe.span==2. and g.ready_kill(),"posture break "+method)
		g.hero.position.x=g.foe.body.position.x-1.15
		g.events["finish"]=.15
		for i in 38:await physics_frame
		check(g.mode=="cinema","start "+method)
		if method=="skip":g.events["finish"]=.15
		if method=="gone":g.foe.body.hide()
		for i in (153 if method=="finish" else 12):await physics_frame
		check(g.mode=="idle" and g.foe.hp==0 and g.hero.position.z==0 and g.cam.position.z>8 and g.hp==(50 if method=="gone" else 66),"return "+method)
	g.practice("dummy")
	g.stepping=true
	g.events["leap"]=.15
	for i in 4:await physics_frame
	check(g.hero.position.y==0.,"hold frame")
	g.single=true
	await physics_frame
	check(g.hero.position.y>0. and not g.single,"single step")
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)

func tap_guard():
	var e=InputEventKey.new()
	e.physical_keycode=KEY_K
	e.keycode=KEY_K
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
