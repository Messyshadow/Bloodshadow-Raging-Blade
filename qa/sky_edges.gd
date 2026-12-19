extends SceneTree
var g
var errors=[]
func _initialize():call_deferred("go")
func check(ok,label):
	if not ok:errors.append(label)
func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	for delay in [1,3,5,7,9,11,14,18,25,39,46,51]:
		g.practice("dummy")
		g.events["leap"]=.15
		for i in delay:await physics_frame
		var sent=0
		var seq=[]
		for i in 125:
			if sent==0 or (g.mode=="slash" and sent<3 and seq.size()==sent and g.move.frame(g.hero.phase)>=g.move.spec[3]-2):
				g.events["light"]=.15
				sent+=1
			await physics_frame
			if g.mode=="slash" and g.move.name not in seq:seq.append(g.move.name)
		print(delay," ",seq," hp ",g.foe.hp)
		check(g.mode=="idle" and g.hero.position.y==0 and not g.air_used,"land "+str(delay))
		if delay in [3,5,7]:check(g.foe.hp==68,"rapid "+str(delay))
	for test in ["low","wall","switch","interrupt","step","far","single","live"]:
		g.practice("dummy")
		if test=="wall":g.hero.position.x=-6.54
		if test=="step":
			g.wave=1
			g.hero.position=Vector3(6.,.5,0.)
		if test=="far":g.hero.position.x=-4.6
		if test=="live":
			g.training=false
			g.foe.max=100
			g.enemy_state("wait",.35)
		g.events["leap"]=.15
		for i in (2 if test=="low" else 5 if test=="single" or test=="live" else 28):await physics_frame
		g.events["light" if test=="single" or test=="live" else "heavy"]=.15
		for i in 4:await physics_frame
		if test=="switch":g.events["switch"]=.15
		if test=="interrupt":
			g.foe.type="red"
			g.action("hurt",.3)
		if test=="live":
			for i in 5:await physics_frame
			g.events["light"]=.15
			for i in 11:await physics_frame
			g.events["light"]=.15
		for i in 90:await physics_frame
		print(test," ",g.mode," ",g.hero.position," hp ",g.foe.hp)
		check(is_equal_approx(g.hero.position.y,g.ground(g.hero.position.x)) and not g.flight.in_dive and not g.landing and not g.plunged,"rest "+test)
		if test in ["switch","interrupt","far"]:check(g.foe.hp==100,"no ghost "+test)
		if test=="single":check(g.foe.hp==92,"one stroke")
		if test=="live":check(g.foe.hp==68,"live combat")
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
