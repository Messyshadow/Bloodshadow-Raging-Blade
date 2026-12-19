extends SceneTree

var errors=[]
var g
func _initialize():
	call_deferred("test")

func check(ok,desc):
	if not ok:
		print("FAIL ",desc)
		errors.append(desc)

func test():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	for style in 3:
		for i in 4:
			for side in [-1.,1.]:
				for gap in [.85,1.45,4.5]:
					g.restart()
					g.foe.max=900
					g.foe.hp=900
					g.foe.state="stun"
					g.foe.t=9.
					g.foe.span=9.
					g.hero.equip(style)
					g.hero.position.x=g.foe.body.position.x-side*gap
					g.hero.facing=side
					g.combo=i%3
					g.combo_timeout=1.
					if style==1 and i in [1,2]:g.start_move("L2" if i==1 else "L3")
					else:g.events["heavy" if i==3 else "light"]=.15
					await physics_frame
					var receipts=0
					var last=g.foe.hp
					for j in 84:
						await physics_frame
						if g.foe.hp<last:
							last=g.foe.hp
							receipts+=1
						if g.mode=="idle":break
					var label="%s %.2fm facing %d" % [g.move.name,gap,side]
					check(receipts==(1 if gap<2 else 0),label+" count "+str(receipts))
					check(g.hero.position.is_finite() and g.hero.swords[0].global_position.is_finite(),label+" pose")
			print("checked ",g.move.name)
	g.restart()
	g.hero.equip(0)
	g.foe.hp=900
	g.foe.state="stun"
	g.foe.t=10.
	g.foe.span=10.
	g.hero.position.x=-.5
	var sequence=[]
	g.events["light"]=.15
	for i in 185:
		await physics_frame
		if g.mode=="slash":
			if not g.move.name in sequence:sequence.append(g.move.name)
			if g.hero.phase>.48 and g.hero.phase<.59 and g.freeze<=0 and g.move.name!="pierce":
				g.events["light"]=.15
	check(sequence==["draw","rise","pierce"],"input queue "+str(sequence))
	for style in 3:
		g.restart()
		g.hero.position.x=-.69
		g.hero.equip(style)
		g.foe.armor=100
		g.enemy_state("deflect",.67)
		g.events["light"]=.15
		var hp=g.foe.hp
		for i in 26:
			await physics_frame
			if g.deflections==1:break
		check(g.deflections==1 and g.foe.hp==hp and g.mode=="bounce","Enemy guard "+str(style))
		g.events["heavy"]=.15
		for i in 68:await physics_frame
		check(g.foe.hp<hp and g.foe.state=="stun","Heavy punishes guard "+str(style))
	print("72 attack cases, follow-up combo ",sequence,", errors ",errors.size())
	quit(0 if errors.is_empty() else 1)
