extends SceneTree

func _initialize():call_deferred("go")
func shot(key):
	if DisplayServer.get_name()!="headless":
		RenderingServer.frame_post_draw.connect(save.bind(key),CONNECT_ONE_SHOT)
func save(key):
	root.get_texture().get_image().save_png("res://qa/"+key+".png")
func go():
	var g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	for i in 10:await physics_frame
	for row in [["LLL",false,"横切 · 反撩 · 交剪",60],["HH",false,"沉刀 · 上挑",38],["LHLH",false,"轻重交替",28],["LLL",true,"空中三连",68],["LLH",true,"凌空坠击",51]]:
		g.practice("dummy")
		g.debug_shapes=false
		g.training=false
		g.foe.max=100
		g.foe.armor=999
		g.hero.position.x=g.foe.body.position.x-1.28
		g.ui.announce(row[2],g.GOLD)
		for i in 24:await physics_frame
		if row[1]:
			g.events["leap"]=.15
			for i in 5:await physics_frame
		var sent=0
		var used=[]
		var hp=100
		for i in 175:
			if sent==0 or (g.mode=="slash" and sent<row[0].length() and used.size()==sent and g.move.frame(g.hero.phase)>=g.move.spec[3]-2):
				g.events["light" if row[0][sent]=="L" else "heavy"]=.15
				sent+=1
			await physics_frame
			if g.mode=="slash" and g.move.name not in used:used.append(g.move.name)
			if g.foe.hp!=hp:
				hp=g.foe.hp
				shot("demo"+g.move.name)
			if i>8 and g.mode=="idle" and g.hero.position.y<=0.:break
		print(row[2]," ",used," ",hp)
		for i in 19:await physics_frame
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 10:await process_frame
	g.queue_free()
	await process_frame
	quit()
