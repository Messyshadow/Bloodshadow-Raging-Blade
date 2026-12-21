extends SceneTree
var g
var errors=[]
var visual=DisplayServer.get_name()!="headless"

func _initialize():call_deferred("go")
func check(ok,label):
	if not ok:errors.append(label)
	print("PASS " if ok else "FAIL ",label)
func snap(key):
	if visual:RenderingServer.frame_post_draw.connect(save.bind(key),CONNECT_ONE_SHOT)
func save(key):
	root.get_texture().get_image().save_png("res://qa/lens_"+key+".png")

func duel(w,style,side,sneak,skip=false):
	g.restart()
	g.foe.body.hide()
	g.wave=w
	g.upper=w>=2
	g.squad.begin(g)
	g.active=true
	var victim=g.foe
	var body=victim.body
	var tag=("sneak" if sneak else "finish")+str(w)+("_cut" if skip else "")
	body.facing=side if sneak else -side
	g.hero.facing=side
	g.hero.equip(style)
	g.hero.position=body.position-Vector3.RIGHT*side*1.32
	g.hero.crouching=sneak
	g.cam_base=g.hero.position+Vector3(.65*side,2.44,10.13)
	body.animate(0.)
	g.hero.animate(0.)
	if not sneak:
		g.stealth.alert(g)
		victim.armor=0.
		g.stagger(2.)
	for i in 18:await physics_frame
	check(g.stealth.target(g) if sneak else g.close_kill(),tag+" ready")
	var prev=g.cam.global_transform
	var nearest=20.
	var angle=0.
	var step=0.
	var turn=0.
	var in_view=true
	g.events.finish=.15
	await physics_frame
	check(g.mode==("ambush" if sneak else "cinema"),tag+" action")
	var shot=0
	var marks=[.25,.45,.63,.84] if sneak else [.13,.24,.39,.51,.62,.76,.92]
	for i in 222:
		if g.mode not in ["cinema","ambush"]:break
		var t=1.-g.remaining/g.duration
		if t>=.20 and t<=.70:
			for fighter in [body,g.hero]:
				var chest=fighter.trunk.global_position+Vector3.UP*.18
				var pixel=g.cam.unproject_position(chest)/g.get_viewport().get_visible_rect().size
				in_view=in_view and pixel.x>.02 and pixel.x<.98 and pixel.y>.07 and pixel.y<.93 and not g.cam.is_position_behind(chest)
		var xf=g.cam.global_transform
		nearest=minf(nearest,xf.origin.z)
		angle=maxf(angle,-side*xf.basis.z.x)
		step=maxf(step,prev.origin.distance_to(xf.origin))
		turn=maxf(turn,rad_to_deg(prev.basis.z.angle_to(xf.basis.z)))
		prev=xf
		if shot<marks.size() and t>=marks[shot]:
			if not skip:snap(tag+"_"+str(shot))
			shot+=1
		if skip and t>=.27:g.events.finish=.15
		await physics_frame
	print("LENS ",tag," minZ ",nearest," arc ",angle," maxStep ",step," maxTurn ",turn)
	check(nearest<4.5 and angle>.28 and in_view,tag+" subjects and mirrored camera")
	check(step<.78 and turn<5.,tag+" continuous")
	check(g.mode=="idle" and g.cam.position.z>8. and is_equal_approx(g.cam.fov,35.6) and is_equal_approx(g.stage.lens.dof_blur_far_distance,12.),tag+" return")
	check((victim.hp>0 and victim.hp<victim.max) if sneak and victim.rank else victim.hp==0,tag+" gameplay")
	for i in 14:await physics_frame

func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	for i in 10:await physics_frame
	await duel(4,1,1.,true)
	await duel(5,2,-1.,true)
	await duel(3,2,1.,false)
	await duel(8,1,-1.,false)
	await duel(8,1,1.,false,true)
	g.set_physics_process(false)
	for item in g.get_children():
		if item is AudioStreamPlayer:item.stop()
	for i in 12:await process_frame
	g.queue_free()
	await process_frame
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
