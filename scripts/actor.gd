extends Node3D

# Segmented rig. All joint transforms are local to the facing direction.
var trunk: Node3D
var head: Node3D
var arms = []
var elbows = []
var hips = []
var knees = []
var boots = []
var swords = []
var silk = []
var rig=preload("res://scripts/rig.gd").new()
var elite=0
var skill=0
var struck_line=0
var crouching=false
var crouch=0.
var guard = false
var style = 0
var facing = 1.0
var stride = 0.0
var clock = 0.0
var library
var pose = "idle"
var phase = 0.0
var pace = 0.0
var recoil_step=0.
var cut = 0
var motion=preload("res://scripts/sword_pose.gd").new()
var technique="draw"
var contact_phase=.36
var flinch=0.
var impact_pitch=0.
var heel=false
var guard_line=0.
var attack_line=0
var oblique=false
var step_phase=-1.
var step_side=1.
var guard_phase=0.
var guard_blend=0.
const GUARD_STRIDE=.77
var speed_blend=0.
var turn_timer=0.
var last_facing=1.
var last_action=""
var entry=0.
var leg_stance=.98
var entry_rot=[]
var arm_chain=[]
var mantle=[]
const Slide=preload("res://scripts/slide.gd")
const Polearm=preload("res://scripts/polearm.gd")
var slide_yaw=0.
var recovering=false
var aerial=false
var braking=0.
var rise_speed=0.
var toss=0.
var tumble=0.
var crushed=0.
var tail_wind=0.
var form=[]
var disarmed=false
var torso_state=Vector3.ZERO
var hurt_light = 0.0
var torso_glow = StandardMaterial3D.new()

func bone(parent, key, at):
	var part = MeshInstance3D.new()
	part.mesh = library[key]
	parent.add_child(part)
	part.position = at
	return part

func assemble(meshes, hostile):
	library = meshes
	guard = hostile
	var prefix = "Warden" if guard else "Shade"
	trunk = bone(self,prefix+"Body",Vector3.UP*.965)
	head = bone(trunk,prefix+"Head",Vector3(.036,.587,0))
	bone(trunk,"Gorget",Vector3.ZERO)
	if not guard:
		bone(trunk,"Pilgrim",Vector3.ZERO)
		bone(trunk,"Coat",Vector3.ZERO)
		bone(head,"Veil",Vector3.ZERO)
	torso_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	torso_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torso_glow.albedo_color = Color(1,.71,.39,0)
	trunk.material_overlay = torso_glow
	for s in [1,-1]:
		var a = bone(trunk,prefix+"Arm",Vector3(.006,.394,.234*s))
		var e = bone(a,prefix+"Wrist",Vector3.DOWN*.324)
		arms.append(a)
		elbows.append(e)
		var h = bone(self,prefix+"Thigh",Vector3(0,.966,.116*s))
		hips.append(h)
		knees.append(bone(h,prefix+"Shin",Vector3.DOWN*.445))
		boots.append(bone(knees.back(),prefix+"Boot",Vector3.DOWN*.422))
		swords.append(bone(e,"Glaive" if guard else "Fang",Vector3.DOWN*.342))
	if not guard:
		var ribbon = StandardMaterial3D.new()
		ribbon.albedo_color = Color("96151a")
		ribbon.cull_mode = BaseMaterial3D.CULL_DISABLED
		for j in 2:
			var strip = MeshInstance3D.new()
			strip.mesh = ImmediateMesh.new()
			strip.material_override = ribbon
			trunk.add_child(strip)
			strip.position = Vector3(-.124,.534,.08*j)
			silk.append(strip)
		for j in 4:
			var coat=MeshInstance3D.new()
			coat.mesh=ImmediateMesh.new()
			var wool=StandardMaterial3D.new()
			wool.cull_mode=BaseMaterial3D.CULL_DISABLED
			wool.albedo_color=[Color("171921"),Color("262935"),Color("252335"),Color("391920")][j]
			coat.material_override=wool
			trunk.add_child(coat)
			coat.position=Vector3(-.074,-.02,.106*(j-1.5))
			mantle.append(coat)
	arm_chain=arms+elbows+swords
	equip(0)
	rig.mount(self)
	animate(0)

func equip(w):
	style = w
	swords[0].mesh = library["Glaive" if guard else ["Fang","Hook","Cleaver"][w]]
	swords[1].visible = not guard and w == 1
	if not guard:
		swords[1].mesh = library["Hook"]

func animate(dt):
	var stance=[] if pose in ["parry","rebound"] else form
	var feet=[]
	var glide=0.
	if elite and pose in ["elite","hurt","stun"] and toss<.01 and crushed<.01:
		stance=preload("res://scripts/elite.gd").pose(self)
	elif Slide.FORMS.has(pose):
		var f=phase*30.
		var k=Slide.sample(Slide.FORMS[pose],f)
		feet=[k[4],k[5]]
		stance=[k[1],k[2],k[3],1.19]+k.slice(6)
		if pose=="dodge":glide=smoothstep(3.,8.,f)*(1.-smoothstep(15.,21.,f))
		if style==2:
			var rot=Basis(Vector3.UP,-k[10])*Basis(Vector3.BACK,k[9])
			var off=Vector3(k[6],k[7],k[8])-rot.x*.18
			stance[9]=off.x
			stance[10]=off.y
			stance[11]=off.z
	elif pose=="parry":
		var start=[-.28,.13,.283,1.44,.71,.054,.091,2.03,.36,.344,.03,-.107,.68,.27]
		var lift=[.076,-.18,.155,1.35,.383,.526,.124,1.05,-.26,.49,.444,-.118,.68,.19]
		var finish=[-.31,.07,.224,1.26,.625,.05,.161,1.94,.22,.333,.066,-.138,.67,.14]
		var u=phase/.48
		for j in 14:stance.append(lerpf(start[j],lift[j],smoothstep(0.,1.,u)) if u<=1. else lerpf(lift[j],finish[j],smoothstep(.48,1.,phase)))
		if style==2:
			var grip=Basis(Vector3.UP,-stance[8])*Basis(Vector3.BACK,stance[7])
			var off=Vector3(stance[4],stance[5],stance[6])-grip.x*.18
			for component in 3:stance[9+component]=off[component]
	elif pose=="rebound":
		var k=Polearm.sample(Polearm.REBOUND,phase)
		stance=Polearm.grip(k)
	elif guard and pose in ["wind","swing"]:
		# The low cut dips at the knees, the lateral cut opens the shoulders.
		var timing=phase-1. if pose=="wind" else phase
		var k=Polearm.sample(Polearm.RED,timing)
		var amount=smoothstep(-.74,-.13,timing)*(1.-smoothstep(.28,.91,timing))
		k[3]+=.105*amount if attack_line<0 else 0.
		k[6]+=amount*(-.17 if attack_line<0 else .03)
		k[8]+=amount*(-.195 if attack_line<0 else .077)
		if attack_line==2:
			k[6]+=.25*amount
			k[8]+=.86*smoothstep(-.84,-.53,timing)-1.04*smoothstep(-.33,.05,timing)+.18*smoothstep(.1,.88,timing)
			k[2]-=.34*amount
		stance=Polearm.grip(k)
	elif pose in ["sweep","cleave"]:stance=Polearm.pose(self)
	elif guard and pose in ["idle","hurt","stun"] and (toss>.01 or crushed>.01):
		# A rising torso opens the guard. A piledriver folds the knees and
		# carries the glaive down with the hands, even on the receiving side.
		var back=toss*(1.-tumble)
		var down=maxf(crushed,toss*tumble)
		stance=Polearm.grip([0.,-.26+.92*back-.59*down,.14-.74*back+.46*down,
			.184+.082*toss+.23*down,1.15-.33*toss+.15*down,
			.53-.22*back,-.09+.28*back-.168*down,.193,
			.14+.912*back-.52*down,-.16+.39*toss,-.072*back,.0])
	clock += dt
	var action=technique if pose=="slash" else pose
	var cleaver=[]
	if style==2 and not guard and stance.is_empty():
		if action=="Dive":
			cleaver=Polearm.sample(motion.CLEAVER_DIVE,phase)
		elif action=="mountain" and contact_phase>.5:
			# The short stealth strike also uses "mountain" with an earlier beat.
			cleaver=Polearm.sample(motion.CLEAVER_HEAVY,phase)
		elif pose=="land" and last_action in ["Dive","settle"]:
			action="settle"
			cleaver=Polearm.sample(motion.CLEAVER_SETTLE,phase)
	if last_action!=action or dt<=0:
		entry_rot.clear()
		for joint in arm_chain:entry_rot.append(joint.basis)
		last_action=action
		entry=0. if dt>0 else 1.
	var duration=.056 if pose=="slash" else (.097 if pose in ["block","deflect","hurt","bounce"] else .142)
	entry=minf(1.,entry+dt/duration)
	if last_facing!=facing and dt>0. and pose=="idle":
		turn_timer=.143
	if dt==0. or pose!="idle":turn_timer=0.
	turn_timer=maxf(0.,turn_timer-dt)
	last_facing=facing
	rotation.y = (PI if facing < 0 else 0.) + PI*smoothstep(0.,.143,turn_timer)
	if Slide.FORMS.has(pose):rotation.y=slide_yaw
	hurt_light = maxf(0,hurt_light-dt*6)
	torso_glow.albedo_color.a = hurt_light
	var weight_time=clock*(1.84 if guard else 2.31)+(1.26 if guard else 0.)
	var breath=sin(weight_time)
	var shift=sin(weight_time*.53)
	speed_blend=move_toward(speed_blend,minf(1,absf(pace)/4.32),dt*6.7) if dt>0 else 0.
	var run=speed_blend if pose=="idle" or pose=="climb" else 0.
	var prior_step=floori((stride-PI*.5)/PI)
	stride+=dt*absf(pace)*3.69
	heel=prior_step!=floori((stride-PI*.5)/PI)
	# Signed distance, not stick input: the planted boot stays fixed in world
	# space for half a cycle, including during a backwards retreat.
	var braced=pose=="block" and not guard
	if braced and dt>0.:
		var previous=guard_phase
		guard_phase+=dt*pace*facing/GUARD_STRIDE
		guard_blend=move_toward(guard_blend,clampf(absf(pace)*2.8,0.,1.),dt*10.)
		heel=floori(previous*2.)!=floori(guard_phase*2.) and guard_blend>.65
	else:
		guard_phase=0.
		guard_blend=0.
	var guard_weight=sin(TAU*guard_phase)*guard_blend
	var walk=sin(stride)*run
	var lean=(-.26 if guard else -.32)-.249*run+.036*breath+.023*shift-.031*walk
	var dip=(.184 if guard else .17)+.018*breath+.022*shift+run*(.019+.052*cos(stride*2.))
	var arm = .51-.61*walk
	var fore = .91-.19*run
	var blade = (-.31-.17*run) if style==2 else (-.48-.24*run)
	var rear = -.44+.62*walk
	var back = .61
	var alt = -2.63
	var step = (1.17+.073*shift)*(1.-run)+1.11*walk
	var twist = .144+.078*shift-.22*walk
	var t = clampf(phase,0,1)
	var striking=pose=="slash"
	match pose:
		"deflect":
			var lift=smoothstep(0.,.28,t)*(1.-smoothstep(.59,1.,t))
			lean=.14*lift-.32
			dip=.21+.12*lift
			step=1.22
			twist=-.43+.65*lift
		"bounce":
			lean=.18*(1.-t)
			twist=-.37
			arm=2.17-.99*t
			fore=.67
			blade=1.84-1.54*t
			dip=.185
		"block":
			arm = .97
			fore = 1.18
			blade = 1.94
			rear = .71
			back = 1.33
			dip += .085+(.049-.047*absf(guard_weight))*guard_blend
			lean = -.19-.043*guard_blend*signf(pace*facing)
			twist+=guard_weight*.089+(-.42 if oblique else .19)*guard_line
			if step_phase>=0.:
				lean=-.19
				twist=.14
				dip=.25+.082*sin(PI*step_phase)+.036*sin(3.*PI*step_phase)
			dip+=.113*maxf(0.,-guard_line)
		"wind":
			arm = 1.71+t*.85
			fore = .72
			blade = 2.25+t*.66
			rear = 1.08
			lean = .166*sin(t*PI)-.391*smoothstep(.77,1.,t)
			dip += .08*t
		"slash":
			if cleaver.is_empty():
				motion.evaluate(technique,t,contact_phase,style)
				var k=motion.key
				lean=lerpf(lean,k[5],motion.amount)
				dip=lerpf(dip,k[6],motion.amount)
				twist=lerpf(twist,k[7],motion.amount)
				step=.96+.68*motion.weight
				dip+=.062+.066*motion.weight
				rotation.y+=motion.turn
			else:
				motion.dual=false
				motion.weight=smoothstep(.36,.77,t)
			rear=-.69
			arm=.41
		"pinned":
			lean=.38-.57*t
			dip=.215+.154*t
			twist=-.35
			arm=-.58
			blade=-1.82
			rear=-.95
			back=.31
		"stun","hurt","fall":
			lean = .46*(1.-t) if pose=="hurt" else -.59
			arm = -.52
			fore = .49
			dip = .33 if pose!="hurt" else .12
			blade = -.49
			if pose=="hurt" and not guard:
				var kick=sin(PI*pow(t,.53))
				var sink=smoothstep(.17,.52,t)*(1.-smoothstep(.53,1.,t))
				var high=struck_line==1
				lean=-.24+(.79 if not high else -.56)*kick
				twist=-.57*kick if struck_line==2 else .41*kick
				dip=.17+(.24 if high else .11)*kick+.088*sink
				step=1.24+.44*sink
				arm=.72-1.17*kick
				fore=.89+.48*kick
				blade=-.62-1.21*sin(PI*pow(t,.81))
				alt=-2.48+.83*kick
			if pose=="fall":
				# Fold at the hips, then roll back onto the shoulder. Local Z already follows facing.
				lean = -.54*sin(PI*t)+.095*t
				dip = .36*sin(PI*t)+.097*t
				step = lerpf(step,.52,t)
				rotation.z = 1.448*smoothstep(.14,.87,t)
				position.y += (.24*t+.061*sin(PI*t))*scale.y
		"land":
			dip=.465-.291*smoothstep(.08,.98,t)
			step=1.47-.32*t
			lean=-.68+.356*t
			arm=.75
			blade=-1.07+.69*t
			rear=.34
			alt=-1.91-.73*t
		"air":
			var reach=smoothstep(-8.,9.,rise_speed)
			step=.82+.28*reach
			lean=-.13-.32*reach
			twist=.44-.92*reach
			rear=-1.32+.43*reach
			arm=.68+.49*reach
			blade=.84-1.56*reach
			dip=.114+.18*braking
		"climb":
			rotation.y = PI*.5
			lean = -.092
			arm = 2.28+.56*sin(stride)
			rear = 2.28-.56*sin(stride)
			fore = .54
			back = .54
			step = .03
			dip = .095
	if not cleaver.is_empty():
		lean=cleaver[6]
		dip=cleaver[7]
		twist=cleaver[8]
	var rise=0.
	var foot_x=position.x
	for stair in [35.,75.,107.,139.]:
		if absf(position.x-stair-2.)<3.:
			rise=5.4 if stair==35. else 7.4+2.*floorf((stair-75.)/32.)
			foot_x=position.x-stair+5.
			break
	var stairs=foot_x>4.49 and foot_x<9.51 and position.y>=rise and position.y<rise+2.1 and pose!="air" and not (action=="Dive" and style==2 and t<1.)
	if stairs:
		dip+=.025
		if pose=="idle":
			blade=maxf(.096,blade)
			arm+=.19
	if pose=="idle":
		arm=.54+.14*breath-.82*walk
		fore=.94+.16*shift+.19*walk
		rear=-.64+.84*walk
		blade=-.23+.11*breath-.25*run
		if stairs:blade=.16
	crouch=move_toward(crouch,1. if crouching and pose=="idle" else 0.,dt*(5.1 if crouching else 6.2))
	if pose=="idle" and crouch>0.:
		var weight=smoothstep(0.,1.,crouch)
		dip=lerpf(dip,.463+.034*cos(2.*stride),weight)
		lean=lerpf(lean,-.766+.049*sin(stride),weight)
		step=lerpf(step,1.38+.13*sin(stride),weight)
		twist-=.26*weight
	flinch=move_toward(flinch,0.,dt*4.6)
	lean+=flinch*impact_pitch
	twist-=flinch*.38
	if not stance.is_empty():
		lean=stance[0]
		twist=stance[1]
		dip=stance[2]
		step=stance[3]
	var blend=1. if dt==0. else 1.-exp(-dt*(48. if striking or pose in ["hurt","fall","deflect"] else 19.))
	if not stance.is_empty() or not cleaver.is_empty():blend=1.
	torso_state=torso_state.lerp(Vector3(lean,twist,dip),blend)
	var shift_x=stance[14] if stance.size()>14 else 0.
	trunk.position.x=shift_x if stance.size()>14 else move_toward(trunk.position.x,0.,dt*1.8) if dt>0 else 0.
	if not cleaver.is_empty():trunk.position.x=cleaver[9]
	trunk.position.y=.965-torso_state.z
	if pose=="retreat":trunk.position.y+=.132*sin(PI*clampf((phase*30.-5.)/14.,0.,1.))
	dip=torso_state.z
	trunk.rotation=Vector3(.044*guard_weight+.029*walk-.036*breath,torso_state.y,torso_state.x)
	head.rotation.z = -torso_state.x*.73-.077+.022*sin(weight_time+.76)+.25*flinch
	head.rotation.y=-torso_state.y*.62
	head.rotation.z-=.182*glide
	leg_stance=lerpf(leg_stance,step,1. if dt==0 else (1.-exp(-dt*(49. if run>.1 or striking else 18.))))
	for i in 2:
		var side = 1-i*2
		var aim = leg_stance*side
		var lift=maxf(0,side*cos(stride))*.265*run
		# Ease from the wide stance to a planted support foot and an airborne swing.
		var sweep=asin(clampf(side*sin(stride),-1.,1.))*2./PI
		if pose=="idle":
			aim=lerpf(aim,sweep*1.081,run)
		if striking:
			aim*=1.15 if i==1 else .87
			lift=.092*sin(PI*smoothstep(.0,contact_phase,t)) if i==0 else .0
		if crouch>0. and pose=="idle":
			aim=lerpf(aim,.95*side+.56*sin(stride)*side*clampf(absf(pace),0.,1.),crouch)
			lift+=crouch*.083*maxf(0.,cos(stride)*side)*clampf(absf(pace),0.,1.)
		if pose=="climb":
			lift=.17+.156*sin(stride)*side
			aim=.14
		if pose=="air" or (striking and aerial):
			var stride_air=smoothstep(-7.,8.,rise_speed)
			aim*=.84
			lift=(.246+.17*stride_air if i==0 else .36-.23*stride_air)
			if striking:
				var cross=sin(t*PI)
				if technique=="A2":cross=-cross
				lift=.328+.144*side*cross
				aim*=.74+.34*side*cross
				if technique=="Dive":
					aim*=lerpf(.56,1.,t)
					lift=.411-.18*t+.105*side*(1.-t)
			lift*=1.-braking
		if pose=="stun" and elite:lift+=.22*maxf(0.,-side)*smoothstep(.28,.48,dip)
		if pose=="hurt" and not guard and i==1:
			lift+=.135*sin(PI*clampf(t/.65,0.,1.))
			aim-=.32*sin(t*PI)
		if pose=="air_step":lift=.34 if i==0 else .17
		var offset=aim*.389 if feet.is_empty() else feet[i]
		var toe_roll=0.
		if not cleaver.is_empty():
			# Feet are authored relative to the root so the hips can fold
			# through the landing while both soles remain planted.
			offset=cleaver[10+i]-trunk.position.x
			lift=cleaver[12+i]
			toe_roll=lift*(.47 if i==0 else -1.1)
		if pose=="rebound":
			# Move the rear foot first. Cancel root travel on the support foot.
			var progress=clampf((phase-.29)/.39,0.,1.) if i==0 else clampf(phase/.31,0.,1.)
			var lift_arc=sin(PI*progress)
			offset=side*.44+recoil_step*(smoothstep(0.,.5,phase)-smoothstep(0.,1.,progress))
			lift=.121*lift_arc
			toe_roll=.21*lift_arc*(1.-2.*progress)
		if braced:
			var u=fposmod(guard_phase+.5*i,1.)
			var swing=sin(PI*minf(u*2.,1.))
			var travel=GUARD_STRIDE*(smoothstep(0.,.5,u)-u-.25)
			offset=lerpf(offset,side*.321+travel,guard_blend)
			lift+=(.175 if stairs else .132)*swing*swing*guard_blend
			toe_roll=-.24*sin(4.*PI*u)*swing*guard_blend*signf(pace*facing)
		if braced and step_phase>=0.:
			var p=step_phase if side==step_side else step_phase-.39
			var air=sin(PI*clampf((p-.07)/.52,0.,1.))
			offset=side*.32+step_side*(.173*air-.085*sin(TAU*step_phase))
			lift=.173*air
			toe_roll=-.39*step_side*air*cos(PI*p)
		lift+=glide*(.023 if i==0 else .059)
		if guard:
			if toss>0.:
				lift+=toss*(.116 if i==0 else .267)
				offset+=toss*(.22 if i==0 else .11)
			offset-=trunk.position.x
			if stance.size()>15 and i==0 and pose!="rebound":lift+=stance[15]
		if stairs:
			var contact=foot_x+facing*(offset+(0. if cleaver.is_empty() else trunk.position.x))+.089
			var height=clampf(ceilf((contact-5.)*3.)/6.,0.,2.)
			lift+=(height+rise-position.y)/scale.y
		var drop=.867-dip-lift
		if absf(drop)<.867:
			var max_step=sqrt(.867*.867-drop*drop)
			offset=clampf(offset,-max_step,max_step)
		var dist=clampf(Vector2(offset,drop).length(),.132,.8669)
		var bend=acos(clampf((dist*dist+.445*.445-.422*.422)/(.89*dist),-1,1))
		hips[i].position.x=trunk.position.x
		hips[i].position.y = trunk.position.y
		hips[i].rotation.z = atan2(offset,drop)+bend
		knees[i].rotation.z = -acos(clampf((dist*dist-.445*.445-.422*.422)/(2*.445*.422),-1,1))
		boots[i].rotation.z = -hips[i].rotation.z-knees[i].rotation.z-.23*maxf(0.,lift)+.99*glide+toe_roll
		var upper = arm if i==0 else rear
		var lower = fore if i==0 else back
		var damp=1. if dt==0 else 1.-exp(-dt*(55 if pose=="slash" else 29))
		if striking:damp=1.
		arms[i].basis=arms[i].basis.slerp(Basis(Vector3.BACK,upper),damp).orthonormalized()
		elbows[i].basis=elbows[i].basis.slerp(Basis(Vector3.BACK,lower),damp).orthonormalized()
		swords[i].basis=swords[i].basis.slerp(Basis(Vector3.BACK,(blade if i==0 else alt)-lean-upper-lower),damp).orthonormalized()
		swords[i].visible = pose!="climb" and (i==0 or (style==1 and not guard))
	if not stance.is_empty():
		for i in 2:
			var j=4+i*5
			var goal=Vector3(stance[j],trunk.position.y+.355+stance[j+1],stance[j+2])
			if stance.size()>14:
				goal.x+=trunk.position.x
				var shaft=Basis(Vector3.UP,-stance[8])*Basis(Vector3.BACK,stance[7])
				var lead=goal+shaft.x*(.512*i)
				# Keep both grips attached to one shaft even at full extension.
				for attempt in 3:
					for hand in 2:
						var anchor=trunk.transform*arms[hand].position+shaft.x*(.512*hand)
						lead=anchor+(lead-anchor).limit_length(.659)
				goal=lead-shaft.x*(.512*i)
			motion.reach(self,i,goal,Basis(Vector3.UP,-stance[j+4])*Basis(Vector3.BACK,stance[j+3]),1.)
		swords[0].visible=not disarmed
	elif not cleaver.is_empty():
		motion.cleaver_grip(self,Vector3(cleaver[1],cleaver[2],cleaver[3]),cleaver[4],cleaver[5])
	elif pose=="air" and style==2 and not guard:
		var raise=1.-smoothstep(.1,10.,absf(rise_speed))
		var hand=Vector3(.39,-.27,.14).lerp(Vector3(.45,.01,.12),raise)
		motion.cleaver_grip(self,hand,lerpf(.08,.85,raise),-.09)
	elif striking:
		motion.solve(self)
	elif pose in ["idle","deflect","block","wind"]:
		var mid=Vector3(0,trunk.position.y+.355,0)
		var left=guard or style==2
		var wrist=Vector3(.594-.17*walk,-.203+.058*breath+.038*walk,.21)
		var pitch=blade
		var yaw=.059*shift-.06
		if pose=="idle":
			if guard:
				wrist=Vector3(.54+.051*shift,-.089+.052*breath,.193)
				pitch=.146+.11*breath-.08*walk
				yaw=-.164
				if recovering:
					wrist=Vector3(.375,-.199+.036*breath,.226)
					yaw=1.079
					pitch=-.087
			elif style!=2 and not stairs:
				wrist=wrist.lerp(Vector3(-.28-.09*walk,-.423,.331),run)
				pitch=lerpf(pitch,-2.992,run)
				yaw+=.11*run
			elif style==2:
				wrist=Vector3(.392,-.276+.041*breath,.136)
				pitch=.081+.096*breath
		elif pose=="wind":
			var raise=smoothstep(0.,.68,t)
			var cut_through=smoothstep(.79,1.,t)
			pitch=lerpf(.18,2.82,raise)-2.79*cut_through
			wrist=Vector3(.54-.774*raise+.675*cut_through,.09+.511*raise-.653*cut_through,.157)
			yaw=-.12
		else:
			wrist=Vector3(.56,.064+.147*sin(t*PI),.115)
			pitch=1.036+.32*sin(t*PI)
			yaw=.12
			if not guard and style==1:
				wrist=Vector3(.683,.018+.035*breath,.115)
				pitch=2.07+.05*breath
				yaw=.45
		if pose=="block" and not guard:
			wrist.y+=.335*guard_line
			wrist.x-=.112*maxf(0.,guard_line)
			pitch-=.29*guard_line
			yaw-=.22*guard_line
			if oblique:
				yaw+=.75*guard_line
				pitch+=.59*guard_line
		if pose=="idle" and crouch>0.:
			wrist=wrist.lerp(Vector3(.46,-.21,.27),crouch)
			pitch=lerpf(pitch,-.24,crouch)
		var rot=Basis(Vector3.UP,-yaw)*Basis(Vector3.BACK,pitch)
		motion.reach(self,0,mid+wrist,rot,1.)
		if left:
			var grip=.54 if guard else .19
			motion.reach(self,1,mid+wrist-rot.x*grip,rot,1.)
		elif pose=="block":
			motion.reach(self,1,mid+Vector3(.311,.015+.31*guard_line,-.11),Basis(Vector3.UP,-.29)*Basis(Vector3.BACK,.72-.25*guard_line),1.)
		elif pose!="wind":
			motion.reach(self,1,mid+Vector3(-.379+.32*walk,-.249+.073*breath,-.253),
				Basis(Vector3.BACK,-2.66+.168*walk+.093*shift),.94)
	if entry<1. and pose in ["parry","rebound"]:
		# Preserve the incoming grip on the impact frame, release over three ticks.
		for i in arm_chain.size():
			var joint=arm_chain[i]
			joint.basis=entry_rot[i].slerp(joint.basis,smoothstep(0.,.39,entry)).orthonormalized()
	elif entry<1. and stance.is_empty() and cleaver.is_empty() and not (pose=="air" and style==2):
		for i in arm_chain.size():
			var joint=arm_chain[i]
			joint.basis=entry_rot[i].slerp(joint.basis,smoothstep(0.,1.,entry)).orthonormalized()
	tail_wind=lerpf(tail_wind,clampf(-rise_speed/14.,-.55,1.) if pose=="air" or (aerial and striking) else 0.,1.-exp(-dt*21.) if dt>0 else 1.)
	for j in mantle.size():
		var cloth=mantle[j].mesh
		cloth.clear_surfaces()
		cloth.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 13:
			var u=k/12.
			var furl=(.75*run+(.58 if pose in ["counter","brace"] else 0.)+(.58*motion.weight if striking else .0))
			var tail=Vector3(-u*(.53+.22*furl+.076*sin(j*1.91)),u*(-.523+.426*furl+.089*sin(6.*clock+j*.67-u*4.)),u*.102*(j-1.5))
			tail.y+=tail_wind*u*.62
			for s in [-1.,1.]:
				if glide>0.:
					var wind=Vector3(-u*.73,.062*u+.032*sin(5.*u+j)*u,u*.092*(j-1.5))
					tail=tail.lerp(trunk.basis.inverse()*wind,glide)
				cloth.surface_set_normal(Vector3(0,.85,.45))
				cloth.surface_add_vertex(tail+Vector3(0,.023*s*sin(k*.29),s*(.098-.063*u)))
		cloth.surface_end()
	for j in silk.size():
		var strip = silk[j].mesh
		strip.clear_surfaces()
		strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 17:
			var f = k/16.
			var p = Vector3(-f*(.94-.26*j+.38*run+(.35*motion.weight if striking else 0.)),f*(.155*sin(clock*5-f*7+j)-.22+.23*run-.13*j),.082*sin(clock*4+f*6)*f)
			if absf(tail_wind)>.001:
				var air_dir=Vector3(-.57*f,(1.12-.15*j)*signf(tail_wind)*f+.06*sin(8.*f+clock*16.),.061*sin(f*9.))
				p=p.lerp(trunk.basis.inverse()*air_dir,absf(tail_wind))
			if glide>0.:
				var wind=Vector3(-f*(1.26-.23*j),f*(.172+.121*sin(clock*8-f*8+j)),p.z)
				p=p.lerp(trunk.basis.inverse()*wind,glide)
			strip.surface_add_vertex(p)
			strip.surface_add_vertex(p+Vector3.DOWN.lerp(trunk.basis.inverse()*Vector3.DOWN,glide)*(.098-.045*j)*(1.-.79*f))
		strip.surface_end()
	rig.solve()
