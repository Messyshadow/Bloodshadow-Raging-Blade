extends RefCounted
const Pole=preload("res://scripts/polearm.gd")
const Names=["","赤甲刀卫","白狐枪使","玄铁狮将"]
const Progress={3:1,5:2,6:1,8:3,9:2}
const Schools=[[],[0],[1,2],[3,4,5]]
const Titles=["断门劈","穿云刺","扫落叶","碎城锤","铁门横江","狮王挑山"]
const TYPES=["blue","blue","red","blue","red","plain"]
const LINE=[2,0,-1,1,0,-1]
const DAMAGE=[22,23,26,31,30,27]
const BLOCK=[55,35,0,75,0,46]
const WIND=[.54,.44,.61,.81,.67,.56]
const RELEASE=[.49,.43,.53,.73,.61,.54]
const COOLDOWN=[2.9,2.65,4.1,5.3,4.6,3.2]
const DRIVE=[.58,.9,.36,.47,.67,.51]
const LIMIT=[100.,95.,120.,120.]
# Polearm keys: time, lean, twist, drop, stride, grip xyz, pitch, yaw, hip travel, heel.
const READY=[-1.,-.26,.11,.18,1.18,.51,-.09,.16,.13,-.14,0.,0.]
const REST=[1.,-.27,.12,.19,1.18,.52,-.09,.16,.13,-.14,0.,0.]
const FORMS=[
	[READY,[-.52,.12,-.68,.22,1.39,.021,.46,.34,2.32,1.21,-.1,.046],[-.23,-.14,-.5,.146,1.67,.18,.461,.31,1.67,1.11,-.05,.13],[0.,-.43,.26,.25,1.61,.57,-.074,.105,-.13,-.09,.14,0.],[.32,-.67,.73,.38,1.52,.55,-.31,-.12,-.63,-1.26,.18,0.],REST],
	[READY,[-.59,-.25,-.73,.36,1.41,-.21,.062,.28,.15,-.16,-.13,.06],[-.21,-.2,-.71,.32,1.53,-.17,.06,.25,.06,-.1,-.14,.11],[0.,-.68,.12,.284,1.82,.87,-.04,.03,.02,-.02,.19,0.],[.18,-.71,.23,.29,1.81,.86,-.05,.03,.04,-.05,.19,0.],[.56,-.32,-.52,.24,1.38,.17,-.089,.32,.18,.27,-.06,.04],REST],
	[READY,[-.58,-.32,.93,.299,1.44,.22,-.22,-.33,-.23,-2.74,-.09,.04],[-.22,-.48,.58,.41,1.52,.42,-.288,-.21,-.17,-1.96,.07,.13],[0.,-.54,-.21,.38,1.63,.67,-.25,.057,-.27,.02,.14,0.],[.33,-.26,-1.12,.23,1.46,.41,.01,.36,.18,2.57,.09,.063],REST],
	[READY,[-.57,.22,-.15,.081,1.23,-.063,.601,.16,2.81,.23,-.11,.19],[-.18,.16,-.1,.106,1.65,.051,.614,.178,2.54,.18,-.04,.23],[0.,-.61,.14,.306,1.68,.573,-.15,.12,-.25,-.04,.19,0.],[.18,-.82,.23,.414,1.76,.47,-.41,.16,-.62,-.06,.194,0.],[.45,-.81,.26,.417,1.73,.47,-.401,.17,-.62,-.06,.175,0.],REST],
	[READY,[-.56,-.11,-1.11,.27,1.45,-.12,.21,.413,.05,2.73,-.1,0.],[-.16,-.31,-.67,.26,1.58,.3,.18,.36,.07,1.75,.03,.125],[0.,-.38,.34,.23,1.63,.63,-.06,.17,-.11,-.06,.14,0.],[.32,-.29,.92,.23,1.49,.43,-.096,-.29,-.27,-2.09,.148,0.],REST],
	[READY,[-.52,-.61,-.6,.419,1.57,.21,-.386,.29,-1.16,.49,-.17,0.],[-.23,-.71,-.55,.44,1.61,.27,-.417,.31,-.91,.23,-.076,.02],[0.,-.39,.08,.34,1.66,.603,-.29,.17,-.23,-.14,.128,0.],[.29,.17,.48,.135,1.42,.41,.43,.157,1.33,-.36,.13,.11],REST]
]

static func equip(b,w,slot):
	var rank=Progress.get(w,0) if slot==0 else 0
	if rank:preload("res://scripts/heraldry.gd").fit(b,rank)
	return rank

static func ready(e):
	for skill in Schools[e.rank]:
		if e.cds.get(skill,0.)<=0.:return true
	return false

static func armored(e):
	return e.rank>0 and e.skill>=0 and e.state in ["wind","strike"] and e.rank==3 and e.armor>0

static func start(g):
	var e=g.foe
	var choices=Schools[e.rank]
	for j in choices.size():
		var index=(e.cursor+j)%choices.size()
		var skill=choices[index]
		if e.cds.get(skill,0.)>0.:continue
		e.cursor=(index+1)%choices.size()
		e.skill=skill
		e.cds[skill]=COOLDOWN[skill]
		e.type=TYPES[skill]
		g.enemy_state("wind",WIND[skill])
		e.body.attack_line=LINE[skill]
		e.body.pose="elite"
		e.body.phase=-1.
		e.body.skill=skill
		e.body.facing=-g.direction()
		if e.type!="plain":g.play(e.type,-10)
		return true
	return false

static func tick(g,dt):
	var e=g.foe
	var b=e.body
	var id=e.skill
	b.pose="elite"
	b.skill=id
	if e.state=="wind":
		b.phase-=1.
		if b.phase<-.39:b.facing=-g.direction()
		if e.t<=.17 and not e.swung:
			e.swung=true
			g.play("duel_spear" if id==1 else ("downcut" if id in [0,3] else "crosswind"),-5)
		var step=smoothstep(-.33,0.,b.phase)-smoothstep(-.33,0.,b.phase-dt/e.span)
		if g.direction()!=b.facing and g.distance()>1.05:
			b.position.x+=b.facing*minf(g.distance()-1.05,DRIVE[id]*step)
			b.position.y=g.ground(b.position.x)
		if e.t<=.00001:
			b.phase=0.
			g.enemy_state("strike",RELEASE[id])
	else:
		if e.t<=0.:
			g.enemy_state("wait",.36)
			g.squad.relay=true

static func sweep(g):
	var e=g.foe
	var id=e.skill
	var b=e.body
	var sword=b.swords[0]
	var root=sword.to_global(Vector3(.11,0.,0.))
	var tip=sword.to_global(Vector3(1.145,-.32,0.) if e.rank==3 else (Vector3(1.66,0.,0.) if e.rank==2 else Vector3(1.35,.31,0.)))
	var prev=g.enemy_path if g.enemy_path.size()==2 else [root,tip]
	g.enemy_path=[root,tip]
	var col=g.RED if e.type=="red" else (g.BLUE if e.type=="blue" else g.GOLD)
	if b.phase<0.:
		var power=smoothstep(-.76,-.16,b.phase)*(.44 if g.subtle else 1.)
		if e.rank!=3:g.fx.charge(sword,power,col,e.rank==2)
		g.signal_lamp.position=tip.lerp(root,.19)+Vector3(0.,.056,.14)
		g.signal_lamp.light_color=col
		g.signal_lamp.light_energy=power*(2.91+.72*sin(g.timer*34.))
	if b.phase>-.25 and b.phase<.32:
		g.fx.arc("elite"+str(id),[prev[0],prev[1],root,tip],col,.127)
	if e.state!="strike" or b.phase>.26:return
	# A parried hammer never completes its floor slam.
	if id==3 and b.phase>=.09 and not e.landed:
		e.landed=true
		var floor_at=Vector3(tip.x,g.ground(tip.x),0.)
		g.fx.crash(floor_at,.93)
		g.play("pound",-8)
		g.shake=.072
	if g.resolved:return
	var base=g.hero.position
	for i in 9:
		var u=i/8.
		var pair=Geometry3D.get_closest_points_between_segments(prev[0].lerp(root,u),prev[1].lerp(tip,u),base+Vector3.UP*.2,base+Vector3.UP*1.77)
		if pair[0].distance_to(pair[1])<.49:
			g.resolved=true
			g.resolve_attack(pair[1])
			return

static func pose(b):
	if b.pose=="elite":return Pole.grip(Pole.sample(FORMS[b.skill],b.phase))
	var t=b.phase
	var k=REST.duplicate()
	if b.pose=="stun":
		var fall=smoothstep(0.,.14,t)*(1.-smoothstep(.86,1.,t))
		k=Pole.sample([READY,[0.,-.68,.33,.535,1.61,.41,-.153,.24,1.39,-.24,.05,.0]],fall-1.)
	else:
		var recoil=sin(PI*pow(t,.55))
		k[1]+=[0.,.54,-.38,.28][b.elite]*recoil
		k[2]+=[0.,-.62,.84,-.32][b.elite]*recoil
		k[3]+=[0.,.061,.134,.077][b.elite]*recoil
		k[6]+=[0.,.24,-.18,-.28][b.elite]*recoil
		k[8]+=[0.,.77,-.81,.34][b.elite]*recoil
	return Pole.grip(k)
