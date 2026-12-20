extends SceneTree
func _initialize():call_deferred("go")
func go():
	var capture=DisplayServer.get_name()!="headless"
	var g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	for i in 40:await physics_frame
	for j in range(3):
		g.restart()
		g.active=true
		g.hero.equip(j)
		g.foe.hp=1500
		g.foe.max=1500
		g.foe.state="wait"
		g.foe.t=16
		g.foe.span=16
		g.hero.position.x=-1.35
		for k in 4:
			g.combo=k%3
			g.combo_timeout=1.
			g.events["heavy" if k==3 else "light"]=.16
			await physics_frame
			var snap=false
			var prev=0
			while g.mode=="slash":
				if capture and prev==0 and g.hero.phase>g.move.beat-.13:
					prev=1
					RenderingServer.frame_post_draw.connect(save.bind(g.move.name+"_back"),CONNECT_ONE_SHOT)
				if capture and not snap and g.freeze>0:
					snap=true
					RenderingServer.frame_post_draw.connect(save.bind(g.move.name+"_hit"),CONNECT_ONE_SHOT)
				await physics_frame
			for i in 6:await physics_frame
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 15:await process_frame
	quit()
func save(key):root.get_texture().get_image().save_png("res://qa/"+key+".png")
