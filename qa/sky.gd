extends SceneTree
var g
var failures=[]
var visual=DisplayServer.get_name()!="headless"
var csv
func _initialize():call_deferred("go")
func photo(name):
	if visual:RenderingServer.frame_post_draw.connect(save.bind(name),CONNECT_ONE_SHOT)
func save(key):
	root.get_texture().get_image().save_png("res://qa/"+key+".png")
func expect(ok,label):
	if not ok:failures.append(label)
func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	# Only feed scripted inputs during a take. Do not capture desktop keystrokes.
	g.set_process_input(false)
	if visual:root.unfocusable=true
	csv=FileAccess.open("res://qa/sky.csv" if visual else "res://qa/sky-sim.csv",FileAccess.WRITE)
	csv.store_line("take,tick,key,frame,y,vy,enemy_y,damage,pose,freeze")
	for i in 15:await physics_frame
	for row in [["arc","",0,1.,0,"踏 月"],["rapid","LLL",5,1.,32,"凌 空 三 斩"],["dive","H",29,1.,32,"坠 星"],["mix","LLH",6,-1.,49,"回 风 · 坠 星"],["end","LLLH",4,1.,64,"追 月 · 四 连"]]:
		g.practice("dummy")
		g.debug_shapes=false
		g.training=false
		g.foe.max=100
		g.foe.armor=100.
		g.hero.facing=row[3]
		g.foe.body.facing=-row[3]
		g.hero.position.x=g.foe.body.position.x-row[3]*1.29
		g.hero.animate(0.)
		g.foe.body.animate(0.)
		if row[0]=="rapid":g.enemy_state("wait",.88)
		g.ui.announce("",g.GOLD)
		print("TAKE ",row[0]," frame ",Engine.get_physics_frames())
		for i in 28:await physics_frame
		g.events["leap"]=.15
		var sent=0
		var moves=[]
		var land=-1
		var height=0.
		var velocity=0.
		var max_foe=0.
		var cmds=row[1]
		for i in 175:
			if sent<cmds.length() and ((sent==0 and i==row[2]) or (sent>0 and g.mode=="slash" and moves.size()==sent and g.move.frame(g.hero.phase)>=g.move.spec[3]-2)):
				g.events["light" if cmds[sent]=="L" else "heavy"]=.15
				sent+=1
			await physics_frame
			height=maxf(height,g.hero.position.y)
			max_foe=maxf(max_foe,g.foe.body.position.y)
			velocity=maxf(velocity,-g.vz)
			if g.mode=="slash" and g.move.name not in moves:moves.append(g.move.name)
			if i>4 and g.hero.position.y<=0. and land<0:land=i+1
			if i%3==0:photo(row[0]+str(i))
			csv.store_line("%s,%d,%s,%d,%.4f,%.4f,%.4f,%d,%s,%.4f"%[row[0],i,g.move.name if g.mode=="slash" else g.mode,roundi((g.duration-g.remaining)*60.)+1,g.hero.position.y,g.vz,g.foe.body.position.y,100-g.foe.hp,g.hero.pose,g.freeze])
			if land>0 and g.mode=="idle":break
		var damage=100-g.foe.hp
		print("%s %s peak %.3f land %d speed %.3f launch %.3f damage %d"%[row[0],moves,height,land,velocity,max_foe,damage])
		expect(damage==row[4],row[0]+" damage "+str(damage))
		expect(land>0 and g.mode=="idle" and g.hero.position.y==0.,row[0]+" settle")
		if row[0]=="arc":expect(height>2.6 and height<3.2,"apex")
		if row[0]=="dive":expect(velocity>18.,"acceleration")
		if row[0]=="rapid":expect(max_foe>.44,"launcher")
		for i in 31:await physics_frame
	csv.close()
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 9:await process_frame
	g.queue_free()
	await process_frame
	print("RESULT ",failures)
	quit(0 if failures.is_empty() else 1)
