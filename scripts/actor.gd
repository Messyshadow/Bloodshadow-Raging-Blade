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
var guard = false
var style = 0
var facing = 1.0
var stride = 0.0
var clock = 0.0
var library
var pose = "idle"
var phase = 0.0
var pace = 0.0
var cut = 0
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
		swords.append(bone(e,"Axe" if guard else "Fang",Vector3.DOWN*.342))
	if not guard:
		var ribbon = StandardMaterial3D.new()
		ribbon.albedo_color = Color("d01912")
		ribbon.cull_mode = BaseMaterial3D.CULL_DISABLED
		for j in 2:
			var strip = MeshInstance3D.new()
			strip.mesh = ImmediateMesh.new()
			strip.material_override = ribbon
			trunk.add_child(strip)
			strip.position = Vector3(-.124,.534,.08*j)
			silk.append(strip)
	equip(0)
	animate(0)

func equip(w):
	style = w
	swords[0].mesh = library["Axe" if guard else ["Fang","Hook","Cleaver"][w]]
	swords[1].visible = not guard and w == 1
	if not guard:
		swords[1].mesh = library["Hook"]

func animate(dt):
	clock += dt
	rotation.y = PI if facing < 0 else 0.
	hurt_light = maxf(0,hurt_light-dt*6)
	torso_glow.albedo_color.a = hurt_light
	var run = minf(1,absf(pace)/3.5)
	stride += dt*absf(pace)*3.15
	var walk = sin(stride)*run
	var lean = -.18-.22*run
	var dip = .079+.012*sin(clock*3)+run*(.031+.031*cos(stride*2))
	var arm = .51-.61*walk
	var fore = .91-.19*run
	var blade = (-.31-.17*run) if style==2 else (-.48-.24*run)
	var rear = -.44+.62*walk
	var back = .61
	var alt = -2.63
	var step = .58*(1.-run)+.81*walk
	var twist = .12
	var t = clampf(phase,0,1)
	var swing = smoothstep(.21,.49,t)
	var exit = smoothstep(.63,1,t)
	match pose:
		"block":
			arm = .97
			fore = 1.18
			blade = 1.94
			rear = .71
			back = 1.33
			dip += .085
			lean = -.19
		"wind":
			arm = 1.71+t*.85
			fore = .72
			blade = 2.25+t*.66
			rear = 1.08
			lean = .15*t
			dip += .08*t
		"slash":
			var reverse = cut%2==1
			var arc = 1.-swing if reverse else swing
			arm = lerpf(lerpf(2.63,1.19,arc),.37,exit)
			fore = lerpf(.41,.11,swing)+exit*.59
			blade = lerpf(lerpf(2.29,-.91,arc),-.54,exit)
			rear = lerpf(1.07,-1.52,swing)
			alt = -2.51+swing*2.21
			if style==1 and reverse:
				rear=arm
				back=fore
				alt=blade
				arm = -.87
				blade = -2.47
			elif style==2:
				rear=arm-.18
				back=fore+.36
			twist = lerpf(-.57,.59,swing)*(1.-exit)
			lean = lerpf(.128,-.48,swing)*(1.-exit)
			dip += .137*sin(PI*t)
			step = .49
		"dodge":
			dip = .38*sin(PI*t)+.085
			lean = -.9
			arm = -1.23
			blade = -2.86
			rear = .91
			step = .81-.52*t
		"stun","hurt","fall":
			lean = .46*(1.-t) if pose=="hurt" else -.59
			arm = -.52
			fore = .49
			dip = .33 if pose!="hurt" else .12
			blade = -.49
			if pose=="fall":
				lean = -1.2*t
				dip = .42*t
				rotation.z = -1.42*t*facing
				position.y += .16*t
		"air":
			step = .79
			lean = -.18
			rear = -1.08
			arm = 1.1
			blade = 1.04
		"climb":
			rotation.y = PI*.5
			lean = -.092
			arm = 2.28+.56*sin(stride)
			rear = 2.28-.56*sin(stride)
			fore = .54
			back = .54
			step = .03
			dip = .095
		"finish":
			arm = 1.62
			fore = .24
			blade = .1
			lean = -.33
			step = .52
			dip = .13
			rear = -1.04
	var stairs = position.x>4.79 and position.x<9.14 and position.y<2.1 and pose!="air"
	if stairs:
		dip+=.025
		if pose=="idle":
			blade=maxf(.096,blade)
			arm+=.19
	trunk.position.y = .965-dip
	trunk.rotation = Vector3(0,twist,lean)
	head.rotation.z = -lean*.67-.077
	for i in 2:
		var side = 1-i*2
		var aim = step*side
		var lift = maxf(0,side*cos(stride))*.205*run
		if pose=="climb":
			lift=.17+.156*sin(stride)*side
			aim=.14
		if pose=="air":
			lift=.27 if i==0 else .08
		var offset=aim*.389
		if stairs:
			var contact=position.x+facing*offset+.089
			var height=clampf(ceilf((contact-5.)*3.)/6.,0.,2.)
			lift+=(height-position.y)/scale.y
		var drop=.867-dip-lift
		var dist=clampf(Vector2(offset,drop).length(),.132,.8669)
		var bend=acos(clampf((dist*dist+.445*.445-.422*.422)/(.89*dist),-1,1))
		hips[i].position.y = trunk.position.y
		hips[i].rotation.z = atan2(offset,drop)+bend
		knees[i].rotation.z = -acos(clampf((dist*dist-.445*.445-.422*.422)/(2*.445*.422),-1,1))
		boots[i].rotation.z = -hips[i].rotation.z-knees[i].rotation.z-.23*maxf(0.,lift)
		var upper = arm if i==0 else rear
		var lower = fore if i==0 else back
		var damp=1. if dt==0 else 1.-exp(-dt*(55 if pose=="slash" else 29))
		arms[i].rotation.z=lerp_angle(arms[i].rotation.z,upper,damp)
		elbows[i].rotation.z=lerp_angle(elbows[i].rotation.z,lower,damp)
		swords[i].rotation.z=lerp_angle(swords[i].rotation.z,(blade if i==0 else alt)-lean-upper-lower,damp)
		swords[i].visible = pose!="climb" and (i==0 or (style==1 and not guard))
	for j in silk.size():
		var strip = silk[j].mesh
		strip.clear_surfaces()
		strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 17:
			var f = k/16.
			var p = Vector3(-f*(1.1-.32*j+.34*run),f*(.155*sin(clock*5-f*7+j)-.41+.29*run-.13*j),.082*sin(clock*4+f*6)*f)
			strip.surface_add_vertex(p)
			strip.surface_add_vertex(p+Vector3.DOWN*(.098-.045*j)*(1.-.79*f))
		strip.surface_end()
