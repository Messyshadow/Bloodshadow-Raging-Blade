extends SceneTree

var g
var errors=[]
func _initialize():call_deferred("go")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:errors.append(label)

func start_room(i):
	g.restart()
	g.foe.body.hide()
	g.wave=i
	g.upper=true
	g.squad.begin(g)
	g.active=true
	g.hero.position=Vector3(g.Encounters.X[i]-1.42,g.foe.start.y,0.)
	g.squad.advance(g,1./60.)

func go():
	g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	start_room(7)
	var team=g.squad.active
	var lead=g.foe
	var other=team[1]
	var third=team[2]
	other.body.position=lead.body.position+Vector3(.07,0,-.12)
	g.start_move("L1")
	var low=other.body.position+Vector3.UP
	var blade=[low-Vector3.RIGHT,low+Vector3.RIGHT,low-Vector3.RIGHT,low+Vector3.RIGHT]
	g.squad.hit(g,blade)
	g.squad.hit(g,blade)
	g.squad.hit(g,[],true)
	check(other.hp==other.max-10 and third.hp==third.max and lead.hp==lead.max,"single receipt per escort and no stray splash")
	g.move.sequence("Dive")
	g.squad.hit(g,[],true)
	g.squad.hit(g,[],true)
	check(other.hp==other.max-30,"splash uses one shared hit set")
	other.hp=2
	g.move.sequence("L2")
	g.squad.hit(g,blade)
	check(other.hp==0 and g.squad.defeated==1,"escort can die before leader")
	lead.hp=1
	g.start_execution()
	for i in 33:await physics_frame
	var previous_hp=g.hp
	g.events["finish"]=.15
	for i in 5:await physics_frame
	check(g.wave==7 and g.foe==third and g.foe.body.visible and g.mode=="idle" and g.squad.defeated==2,"skip hands off to last survivor")
	check(g.hp>=previous_hp and g.cam.position.z>8.,"execution safety and camera")
	g.foe.hp=0
	g.die()
	for i in 52:await physics_frame
	check(g.wave==8 and g.squad.defeated==3 and g.squad.count_live()==2,"gate opens only after entire patrol")
	g.restart()
	var visible=0
	for row in g.squad.groups:
		for e in row:
			if e.body.visible:visible+=1
	check(visible==1 and g.squad.defeated==0 and g.squad.total==25,"restart resets all patrols")
	for x in [35.,75.,107.,139.]:
		check(is_equal_approx(g.upper_ground(x+4.)-g.upper_ground(x),2.),"stairs "+str(x))
	g.practice("dummy")
	var ev=InputEventKey.new()
	ev.keycode=KEY_G
	ev.pressed=true
	g._input(ev)
	check(g.pair_test and g.enemies[1].body.visible,"training second target visible")
	g._input(ev)
	check(not g.pair_test and not g.enemies[1].body.visible,"training single target restored")
	print("RESULT ",errors)
	quit(0 if errors.is_empty() else 1)
