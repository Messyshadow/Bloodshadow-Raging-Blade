extends SceneTree
func _initialize():call_deferred("go")
func go():
	var g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	var log=FileAccess.open("res://qa/polish.csv",FileAccess.WRITE)
	log.store_line("case,tick,state,phase,sim_time,speed,tip_x,tip_y,tip_z,entry,freeze,render_ms")
	for i in 28:await physics_frame
	for test in ["miss","blue","red","no_stop"]:
		g.restart()
		var blue=test!="red"
		var variant=g.get("training")!=null
		g.hero.position.x=-3. if test=="miss" else -1.09
		g.active=true
		g.play("blue" if blue else "red",-9)
		g.foe.type="blue" if blue else "red"
		g.enemy_state("wind",(.4 if blue else .5) if variant else (.79 if blue else .87))
		var pressed=false
		for f in 120:
			if test=="no_stop":g.freeze=0
			if not pressed and test!="miss" and g.foe.t<(.072 if blue else .108):
				pressed=true
				if blue:tap_guard(g)
				else:g.events.evade=.15
			await physics_frame
			if DisplayServer.get_name()!="headless" and variant and f in [6,13,17,20,22,23,24,26,29,31,36,42,48,55,61,70,82]:
				RenderingServer.frame_post_draw.connect(save.bind(test+str(f)),CONNECT_ONE_SHOT)
			var b=g.foe.body
			var tip=b.swords[0].to_global(Vector3(1.35,.31,0))
			log.store_line("%s,%d,%s,%.4f,%.4f,%.2f,%.4f,%.4f,%.4f,%.4f,%.4f,%.3f"%[test,f,b.pose,b.phase,g.timer,.42 if g.slow>0 else 1.,tip.x,tip.y,tip.z,b.entry,g.freeze,RenderingServer.get_frame_setup_time_cpu()])
			if variant and test in ["blue","red"] and g.mode!="cinema" and f==(39 if blue else 50):g.events["light"]=.15
			if test=="miss" and f==58:break
			if f>=90:break
	log.close()
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 12:await process_frame
	g.queue_free()
	await process_frame
	quit()
func save(key):
	if DisplayServer.get_name()!="headless":root.get_texture().get_image().save_png("res://qa/"+key+".png")

func tap_guard(g):
	var e=InputEventKey.new()
	e.physical_keycode=KEY_K
	e.keycode=KEY_K
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
