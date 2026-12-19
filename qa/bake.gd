extends SceneTree
# Save local transforms from the same rig that draws the playable characters.
const DT=1./60.
func _initialize():call_deferred("go")
func frame(a,offset=Vector3.ZERO):
	var bones=[a,a.trunk,a.head]+a.arms+a.elbows+a.swords+a.hips+a.knees+a.boots
	var out=[]
	for joint in bones:
		var p=joint.position if joint!=a else offset
		var q=joint.basis.orthonormalized().get_rotation_quaternion()
		out.append([p.x,p.y,p.z,q.w,q.x,q.y,q.z])
	return out

func reset(a):
	a.facing=1.
	a.rotation=Vector3.ZERO
	a.form=[]
	a.pose="idle"
	a.aerial=false
	a.rise_speed=0.
	a.braking=0.
	a.toss=0.
	a.tumble=0.
	a.crushed=0.
	a.phase=0.
	a.pace=0.
	a.clock=0.
	a.animate(0.)

func go():
	var g=load("res://stage.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var result={"Shadow":{},"Warden":{}}
	var h=g.hero
	var b=g.foe.body
	h.equip(1)
	for key in g.move.rows:
		reset(h)
		var spec=g.move.rows[key]
		h.technique=key
		h.pose="slash"
		h.contact_phase=(spec[1]-1.)/spec[0]
		h.aerial=key.begins_with("A") or key=="Dive"
		var frames=[]
		for f in spec[0]:
			h.phase=float(f)/spec[0]
			if key=="Dive":
				# The in-place action uses a jump from the bridge apex.
				var elapsed=f*DT
				h.phase=.37*minf(elapsed/.156,1.)+.63*smoothstep(.0,.111,maxf(0.,elapsed-.15))
				h.rise_speed=-minf(24.,maxf(0.,elapsed-.15)*94.)
				h.braking=smoothstep(18.,23.,f)
			h.animate(DT)
			frames.append(frame(h))
		result.Shadow[key]=frames
	for row in [["Shadow","dodge",30],["Shadow","parry",21],["Shadow","land",20],["Shadow","block",24],["Warden","sweep",60],["Warden","cleave",52],["Warden","rebound",32],["Warden","hurt",16],["Warden","fall",39],["Warden","deflect",32]]:
		var a=h if row[0]=="Shadow" else b
		reset(a)
		a.pose=row[1]
		var frames=[]
		for f in row[2]:
			a.phase=float(f)/(row[2]-1)
			if row[1] in ["cleave","sweep"]:
				var cut=24 if row[1]=="cleave" else 30
				a.phase=float(f-cut)/(cut if f<=cut else row[2]-cut-1)
			a.position.y=0.
			a.animate(DT)
			frames.append(frame(a,Vector3.UP*a.position.y))
		a.position.y=0.
		result[row[0]][row[1]]=frames
	reset(h)
	reset(b)
	h.position=b.position-Vector3.RIGHT*1.55
	var origin=b.position
	g.start_execution()
	result.Shadow["Execute"]=[]
	result.Warden["Execute"]=[]
	for f in 150:
		g.cinema(0. if f==0 else DT)
		h.animate(DT)
		b.animate(DT)
		result.Shadow.Execute.append(frame(h,h.position-origin))
		result.Warden.Execute.append(frame(b,b.position-origin))
	# Synchronized world-space takes for reviewing contact timing in Blender.
	for pair in [["SkyChain","LLL",5],["SkyDive","LLH",6],["Apex","H",29]]:
		g.practice("dummy")
		h.position.x=b.position.x-1.29
		var start=b.position
		var sent=0
		var used=[]
		var actor_frames=[]
		var target_frames=[]
		g.events["leap"]=.15
		for tick in 100:
			if sent<pair[1].length() and ((sent==0 and tick==pair[2]) or (sent>0 and g.mode=="slash" and used.size()==sent and g.move.frame(h.phase)>=g.move.spec[3]-2)):
				g.events["light" if pair[1][sent]=="L" else "heavy"]=.15
				sent+=1
			g._physics_process(DT)
			actor_frames.append(frame(h,h.position-start))
			target_frames.append(frame(b,b.position-start))
			if g.mode=="slash" and g.move.name not in used:used.append(g.move.name)
			if tick>5 and h.position.y==0 and g.mode=="idle":break
		result.Shadow[pair[0]]=actor_frames
		result.Warden[pair[0]]=target_frames
	var file=FileAccess.open("res://qa/motion.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"",false))
	file.close()
	print("BAKED ",result.Shadow.size()+result.Warden.size())
	quit()
