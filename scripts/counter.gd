extends RefCounted
# Seconds, then torso lean / yaw / drop / stride, then two wrist targets
# relative to the breastbone with pitch and yaw in the fighter's own space.
const CROSS=[-.28,.13,.283,1.44, .71,.054,.091,2.03,.36, .344,.03,-.107,.68,.27]
const RECOIL=[.193,-.18,.337,1.53, .401,.011,.147,1.82,.16, .23,-.012,-.136,.62,.28]
const SET=[-.31,.07,.224,1.26, .625,.05,.161,1.94,.22, .333,.066,-.138,.67,.14]
const RISE=[.076,-.18,.155,1.35, .383,.526,.124,1.05,-.26, .49,.444,-.118,.68,.19]
const LOAD=[-.905,-.29,.414,1.82, -.232,-.221,.39,-2.91,.0, -.312,-.128,-.266,-2.985,-.17]
const THRUST=[-.691,.21,.328,1.76, .899,.105,.131,.067,-.15, .786,.021,-.104,.09,.052]
const SWEEP=[-.47,.38,.334,1.61, .69,-.219,.217,-.79,-.23, .533,-.233,-.241,-.53,-.08]
const LIFT=[-.188,.024,.099,1.02, .594,.354,.114,.69,.08, .594,.245,-.102,.63,-.06]
const FINISH=[-.331,.193,.231,1.42, .557,-.245,.261,-.45,-.14, -.356,-.256,-.234,-2.58,.0]
const LOCK=[-.377,.06,.192,1.21, .492,-.126,.16,-.088,-.08, -.024,-.08,.201,-.088,-.08]
const FLUNG=[.445,-.39,.186,1.42, -.352,.344,.423,.21,0., .44,.239,-.384,.79,0.]
const CRUSH=[-.56,.411,.297,1.42, .415,-.291,.308,.14,0., .349,-.318,-.271,.0,.0]
const AIR=[.373,-.28,.13,.67, -.261,.226,.478,.13,0., .46,.202,-.361,.0,.0]
const KNEEL=[-.627,.3,.502,1.17, .584,.063,.14,1.54,.0, .179,-.434,-.216,.0,.0]
const HERO_KEYS=[[0.,CROSS],[.284,RISE],[.54,LOAD],[.613,LOAD],[.77,THRUST],[.847,THRUST],[.995,SWEEP],[1.17,LIFT],[1.31,RISE],[1.62,FINISH]]
const FOE_KEYS=[[0.,LOCK],[.38,FLUNG],[.738,[.25,-.16,.218,1.38,-.251,.142,.39,.11,0.,.41,.139,-.293,.36,0.]],[.854,CRUSH],[1.077,[-.42,.312,.36,1.54,.35,-.34,.33,.14,0.,.28,-.35,-.279,.0,.0]],[1.264,AIR],[1.45,AIR],[1.61,KNEEL]]
const BLOCK_KEYS=[[0.,CROSS],[.085,RECOIL],[.157,RECOIL],[.25,SET]]
var origin:Vector3
var anchor:Vector3
var axis:Vector3
var release:Transform3D
var weapon:MeshInstance3D
var beat=0
var slide=.0
var line=0

func interpolate(keys,t):
	for i in range(1,keys.size()):
		if t<=keys[i][0]:
			var u=smoothstep(keys[i-1][0],keys[i][0],t)
			var frame=[]
			for j in 14:frame.append(lerpf(keys[i-1][1][j],keys[i][1][j],u))
			return frame
	return keys.back()[1].duplicate()

func reset(g):
	if is_instance_valid(weapon):weapon.queue_free()
	weapon=null
	g.hero.form=[]
	for e in g.enemies:
		e.body.disarmed=false
		e.body.form=[]

func contact(g):
	var shaft=g.foe.body.swords[0]
	var point=Vector3.ZERO
	var distance=INF
	for i in (2 if g.hero.style==1 else 1):
		var edge=g.hero.swords[i]
		var pair=Geometry3D.get_closest_points_between_segments(edge.global_position,edge.to_global(Vector3(g.move.LENGTH[g.hero.style],.11,0.)),shaft.to_global(Vector3(-.33,0.,0.)),shaft.to_global(Vector3(1.66,0,0) if g.foe.rank==2 else Vector3(1.355,.31,0.)))
		var gap=pair[0].distance_to(pair[1])
		if gap<distance:
			distance=gap
			point=pair[0].lerp(pair[1],.5) if gap<.41 else pair[0]
	return point

func start(g,perfect):
	g.action("counter" if perfect else "brace",1.79 if perfect else .25)
	g.buffered=""
	g.combo=0
	g.vx=0.
	g.vz=0.
	g.shove=0.
	g.launch=0.
	g.recoil=0.
	g.hero.facing=g.direction()
	g.hero.pace=0.
	g.foe.body.pace=0.
	g.foe.body.facing=-g.direction()
	origin=g.hero.position
	anchor=g.foe.body.position
	axis=Vector3.RIGHT*g.direction()
	beat=0
	slide=.55 if g.book.charm==2 else .7
	line=g.foe.body.attack_line
	advance(g,0.)
	g.hero.animate(0)
	g.foe.body.animate(0)
	var impact=contact(g)
	g.fx.burst(impact,Color(2.6,1.33,.55),35)
	g.impact(impact,g.GOLD,.0666,.109)
	g.shake_time=.12
	if not perfect:
		g.play("skid",-9)
	if perfect:
		g.fx.burst(impact,g.BLUE,15)
		g.slow=.044
		g.fx.shock(impact,g.BLUE)
		weapon=MeshInstance3D.new()
		weapon.mesh=g.stage.meshes.Glaive
		g.add_child(weapon)
		release=g.foe.body.swords[0].global_transform
		weapon.global_transform=release
		g.play("disarm",-10)
		weapon.hide()

func strike(g,second):
	var e=g.foe
	var at=e.body.position+Vector3(-axis.x*.17,(1.27 if second else .906)*e.body.scale.y,.124)
	var amount=mini(e.hp-1,23 if second else 16)
	e.hp-=amount
	g.chain+=1
	g.chain_time=1.51
	e.body.hurt_light=.39
	g.fx.split(at,axis.x,second)
	g.impact(at,g.GOLD,.091 if second else .061,.102 if second else .064)
	g.pulse=Vector3(.039*axis.x,.056 if second else -.019,.31)
	g.play("slam" if second else "hit_b",-4)
	if amount>0:g.ui.number(at,amount)

func advance(g,dt):
	g.remaining=maxf(0.,g.remaining-dt)
	var t=g.duration-g.remaining
	var h=g.hero
	var e=g.foe.body
	h.pose=g.mode
	e.pose="duel"
	h.phase=t/g.duration
	e.phase=h.phase
	g.guard_age+=dt
	if g.mode=="brace":
		h.form=interpolate(BLOCK_KEYS,t)
		var bias=(.46 if line==2 else float(line))*(1.-smoothstep(.14,.25,t))
		h.form[1]+=.24*bias
		h.form[2]+=.11*maxf(-bias,0.)
		for j in [4,9]:
			h.form[j]-=.09*maxf(0.,bias)
			h.form[j+1]+=.334*bias
			h.form[j+3]-=.27*bias
		if line==2:
			h.form[1]-=.74*bias
			h.form[7]+=.67*bias
			h.form[8]+=.92*bias
			h.form[12]-=.42*bias
		if h.style==2:
			var grip=Basis(Vector3.UP,-h.form[8])*Basis(Vector3.BACK,h.form[7])
			for j in 3:h.form[9+j]=h.form[4+j]-grip.x[j]*.19
		e.form=LOCK+[.109*(1.-smoothstep(.0,.23,t)),0.]
		e.form[5]+=.114*bias
		e.form[7]+=.17*bias
		var prev=h.position.x
		var x=origin.x-axis.x*slide*(1.-pow(1.-smoothstep(.013,.249,t),1.64))
		g.move_x(x-prev,true)
		if absf(prev-h.position.x)>.012:
			g.fx.splash(h.position-axis*.31,-axis.x)
		if g.remaining<=0:
			g.enemy_state("wait",.47)
			g.squad.relay=true
			e.pose="idle"
	else:
		h.form=interpolate(HERO_KEYS,t)
		e.form=interpolate(FOE_KEYS,t)
		if t<.067:e.form.append_array([.109*(1.-smoothstep(0.,.067,t)),0.])
		var push=smoothstep(.09,.414,t)
		var lift=clampf((t-1.135)/.451,0.,1.)
		e.position.x=clampf(anchor.x+axis.x*(.535*push+.18*smoothstep(.783,.964,t)+.294*lift),g.LEFT[g.wave],g.RIGHT[g.wave])
		e.position.y=g.ground(e.position.x)+2.89*lift*(1.-lift)
		var rush=smoothstep(.571,.771,t)
		var gap=lerpf(1.39,1.136,smoothstep(.867,1.148,t))+.395*smoothstep(1.31,1.67,t)
		var x=lerpf(origin.x-.151*axis.x*push,e.position.x-axis.x*gap,rush)
		g.move_x(x-h.position.x,true)
		if t<.067:release=e.swords[0].global_transform
		var spin=clampf((t-.067)/1.507,0.,1.)
		if spin>0.:
			e.disarmed=true
			weapon.show()
			var land=e.position-axis*.75
			land.y=g.ground(land.x)+1.14*e.scale.y
			land.z=-.19
			weapon.position=release.origin.lerp(land,spin)+Vector3.UP*(5.52*spin*(1.-spin))
			weapon.position.x+=axis.x*1.17*sin(spin*PI)
			var rotation=Basis(Vector3.UP,PI if axis.x>0. else 0.)
			var turn=TAU+PI*.5
			weapon.basis=rotation*Basis(Vector3.BACK,lerpf(-.088,turn,spin))
			weapon.scale=e.scale
			if spin>=1.:
				e.disarmed=false
				weapon.hide()
		if beat==0 and t>=.584:
			g.play("flick",-5)
			beat=1
		elif beat==1 and t>=.751:
			strike(g,false)
			beat=2
		elif beat==2 and t>=1.01:
			g.play("heavy",-7)
			beat=3
		elif beat==3 and t>=1.124:
			strike(g,true)
			beat=4
		elif beat==4 and t>=1.572:
			g.play("iron_drop",-6)
			g.play("land",-8)
			g.fx.splash(e.position,axis.x)
			g.fx.splash(e.position,-axis.x)
			beat=5
		if g.remaining<=0:g.stagger(1.22)
	h.position.y=g.ground(h.position.x)
	if g.remaining<=0:
		reset(g)
		g.action("idle",0.)
		h.pose="idle"
		g.guarding=false

func trail(g):
	var t=g.duration-g.remaining
	if t<.022 or (t>.31 and t<.615) or (t>.806 and t<.963) or t>1.344:return
	for j in 2:
		var s=g.hero.swords[j]
		var p=s.global_position
		g.fx.trail("riposte"+str(j),[p,p,p,s.to_global(Vector3(.90,.066,0))],Color("ffdfb4") if j else Color("ace8ff"),.159)
