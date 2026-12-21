extends RefCounted

# Each key consists of wrist offset from sternum, sword pitch/yaw,
# torso lean, weight drop and shoulder rotation. Angles are in radians.
const REST=[.43,-.38,.24,-.46,.04,-.16,.079,.12]
const HIGH=[.04,.51,.09,2.39,.21,.18,.114,-.48]
const LOW=[.21,-.44,.28,-1.14,.32,-.49,.315,-.72]
const DRAW=[-.07,.04,.48,1.32,1.53,.07,.19,-.83]
const POINT=[.86,-.06,.035,-.13,-.026,-.32,.162,.14]
const GUARD=[.35,.09,.22,1.88,.16,-.11,.14,-.22]
const DOWN=[.57,-.24,.18,-.83,-.44,-.67,.339,.74]
const UP=[.45,.32,.07,1.29,-.54,-.13,.077,.71]
const THROUGH=[.56,-.06,-.32,-.32,-1.88,-.33,.192,1.17]
const CHAMBER=[-.18,-.24,.39,-.03,.03,.07,.28,-.94]
const GRAND=[-.22,.417,.17,2.66,.21,.32,.18,-.49]
const DROP=[.64,-.29,.08,-.48,-.08,-.62,.362,.25]
const SPIN=[-.44,.02,.38,.03,2.56,-.11,.24,-1.5]
const SWEEP=[.61,-.11,.02,.01,.0,-.26,.212,.14]
const DRAG=[-.29,-.42,.31,-.43,2.69,-.24,.18,-.51]
const CHEST=[.81,.129,.081,.07,-.09,-.36,.159,.29]
const WAIST=[.79,-.084,.113,-.07,.016,-.43,.209,.34]
const SCYTHE=[.78,-.163,.19,.402,-.373,-.391,.189,.334]
const AIR_CUT=[.722,-.302,.107,-.61,-.03,-.491,.183,.32]
# Cleaver curves use Polearm.sample's monotone Hermite interpolation.
# Phase, palm xyz from the chest, pitch/yaw, lean/dip/twist, hip travel,
# forward and rear boot positions from the root, and each ankle's lift.
const CLEAVER_DIVE=[
	[0.,.45,.01,.12,.85,-.09,-.23,.15,.04,0.,.29,-.33,.31,.29],
	[.16,.44,.38,.18,1.77,-.16,-.05,.14,-.31,-.04,.29,-.33,.39,.32],
	[.37,.10,.55,.13,2.74,-.18,.22,.12,-.64,-.09,.23,-.35,.47,.31],
	[.49,.09,.55,.14,2.78,-.18,.16,.11,-.54,-.06,.27,-.39,.43,.29],
	[.64,.36,.46,.17,2.02,-.14,-.21,.14,-.21,.01,.37,-.49,.29,.22],
	[.78,.60,.21,.12,.63,-.11,-.51,.17,.12,.08,.48,-.54,.12,.15],
	[.89,.64,-.09,.08,-.26,-.08,-.70,.23,.32,.11,.53,-.54,.04,.08],
	[1.,.60,-.17,.07,-.69,-.06,-.78,.33,.40,.13,.53,-.54,0.,0.]
]
const CLEAVER_SETTLE=[
	[0.,.60,-.17,.07,-.69,-.06,-.78,.33,.40,.13,.53,-.54,0.,0.],
	[.13,.58,-.15,.06,-.56,-.04,-.90,.46,.47,.16,.53,-.54,0.,0.],
	[.29,.57,-.15,.06,-.56,-.05,-.87,.45,.45,.15,.53,-.54,0.,0.],
	[.54,.49,-.16,.09,-.50,-.10,-.60,.31,.28,.06,.53,-.54,0.,0.],
	[.77,.43,-.19,.12,-.15,-.11,-.40,.22,.18,.02,.53,-.49,0.,.07],
	[1.,.39,-.27,.14,.08,-.06,-.32,.17,.14,0.,.46,-.46,0.,0.]
]
const CLEAVER_HEAVY=[
	[0.,.39,-.27,.14,.08,-.06,-.32,.17,.14,0.,.46,-.46,0.,0.],
	[.16,.46,.17,.19,1.35,-.22,-.31,.26,-.29,-.04,.54,-.38,0.,0.],
	[.36,.09,.54,.15,2.67,-.15,.15,.27,-.65,-.08,.57,-.34,.07,0.],
	[.46,.07,.55,.16,2.76,-.15,.11,.25,-.57,-.05,.58,-.39,.17,0.],
	[.55,.47,.38,.12,1.56,-.13,-.24,.21,-.21,.04,.58,-.44,.09,0.],
	[.62,.68,.04,.10,-.03,-.05,-.56,.26,.26,.11,.55,-.53,0.,.03],
	[.71,.60,-.17,.07,-.63,-.06,-.80,.40,.48,.13,.53,-.54,0.,0.],
	[.80,.57,-.16,.09,-.58,-.08,-.71,.36,.44,.10,.53,-.54,0.,0.],
	[.91,.46,-.21,.12,-.23,-.10,-.46,.26,.23,.04,.51,-.50,0.,.05],
	[1.,.39,-.27,.14,.08,-.06,-.32,.17,.14,0.,.46,-.46,0.,0.]
]
const POSES={
	"moon_up":[DRAG,SCYTHE,UP],"moon_cross":[HIGH,CHEST,THROUGH],
	"shade_draw":[DRAW,WAIST,THROUGH],"shade_spin":[SPIN,SWEEP,THROUGH],
	"summit":[[-.17,.54,.16,2.77,.19,.29,.15,-.73],CHEST,DROP],
	"tide_lift":[DRAG,SCYTHE,UP],"tide_turn":[SPIN,WAIST,THROUGH],
	"tide_drop":[GRAND,WAIST,[.54,-.35,.12,-.86,-.02,-.84,.39,.44]],
	"L1":[HIGH,CHEST,DOWN],"L2":[DRAW,WAIST,THROUGH],"L3":[LOW,SWEEP,UP],
	"H1":[GRAND,CHEST,DOWN],"H2":[LOW,SWEEP,UP],
	"M2":[HIGH,CHEST,DROP],"M3":[DRAW,WAIST,THROUGH],
	"M4":[[.053,-.241,.632,-.74,1.32,-.17,.275,-.26],SCYTHE,THROUGH],
	"Blue":[CHAMBER,CHEST,POINT],"Red":[DRAW,SWEEP,THROUGH],
	"A1":[LOW,[.68,-.223,.086,-.31,.09,-.21,.117,.1],UP],
	"A2":[DRAW,AIR_CUT,THROUGH],"A3":[HIGH,AIR_CUT,DOWN],
	"Dive":[GRAND,LOW,DOWN],
	"draw":[DRAW,POINT,DOWN],
	"rise":[LOW,SWEEP,UP],
	"pierce":[CHAMBER,[.97,-.051,.051,.048,-.036,-.56,.24,.26],[.91,-.1,.0,-.11,-.29,-.62,.26,.36]],
	"breaker":[GRAND,[.83,.12,.08,.11,-.08,-.41,.202,.16],DROP],
	"cross":[DRAW,SWEEP,THROUGH],
	"reverse":[LOW,POINT,UP],
	"scissor":[[.12,.34,.43,1.65,.74,.0,.118,-.57],POINT,DOWN],
	"whirl":[SPIN,SWEEP,THROUGH],
	"chop":[HIGH,POINT,DOWN],
	"heave":[DRAG,SWEEP,UP],
	"wheel":[SPIN,SWEEP,THROUGH],
	"mountain":[GRAND,[.78,.16,.064,.024,0.,-.39,.158,.08],DROP],
	"bind":[GUARD,[.61,.03,.09,1.37,.17,-.32,.169,.16],HIGH],
	"sever":[CHAMBER,SWEEP,THROUGH],
	"salute":[DOWN,GUARD,DRAG]
}

var key=[]
var secondary=[]
var amount=0.
var mirror=false
var dual=false
var offhand=false
var weight=0.
var turn=0.

func mix_key(a,b,u):
	var out=[]
	for j in 8:out.append(lerpf(a[j],b[j],u))
	return out

func sample(name,t,beat):
	var poses=POSES[name]
	var ramp=.2 if name in ["whirl","wheel","mountain","sever"] else .169
	if t<beat:
		return mix_key(poses[0],poses[1],smoothstep(beat-ramp,beat,t))
	return mix_key(poses[1],poses[2],smoothstep(beat,beat+.198,t))

# Air chains carry the previous follow-through into the next chamber.
# Both wrists have a path even when only the lead edge deals damage.
const SKY={
	"A1":[[-.17,-.41,.37,-1.95,.18,-.48,.164,-.89],
		[.61,-.34,.09,-.66,.15,-.45,.123,.15],[.33,.37,.17,1.29,.23,-.05,.09,.99]],
	"A2":[[.03,.36,.43,.69,1.49,-.12,.116,1.08],
		[.72,-.16,.135,-.46,.01,-.48,.151,-.17],[.29,-.235,-.3,-.28,-1.93,-.33,.123,-1.12]],
	"A3":[[-.163,.47,.21,2.44,-.06,.06,.094,-.94],
		[.69,-.293,.08,-.46,.017,-.56,.154,.18],[.32,-.468,.19,-1.42,-.39,-.684,.213,.96]]
}
func sky_move(name,t,beat):
	var poses=SKY[name]
	var before=smoothstep(-.032,beat+.036,t)
	var after=smoothstep(beat-.03,beat+.31,t)
	key=mix_key(mix_key(poses[0],poses[1],before),poses[2],after)
	amount=1.-smoothstep(.63,1.,t)
	weight=sin(PI*minf(1.,t*1.37))
	if name=="A2":
		turn=.72*sin(PI*smoothstep(0.,.53,t))
	elif name=="A3":
		turn=-TAU*smoothstep(-.037,beat+.029,t)
	else:turn=.29*sin(PI*smoothstep(0.,.67,t))

func evaluate(name,t,beat,style):
	key=sample(name,t,beat)
	amount=smoothstep(0,beat*.51,t)*(1.-smoothstep(beat+.21,1.,t))
	mirror=name in ["reverse","L2","A2","M3"]
	dual=style==1 and name in ["moon_up","moon_cross","shade_draw","shade_spin","whirl","scissor","sever","bind","H1","H2","M2","M4","Dive"]
	offhand=style==2 or name in ["breaker","mountain"]
	if dual:
		secondary=sample("rise" if name=="scissor" else "cross",t,beat+.049)
	if name in ["H1","H2","M2","M4"]:
		secondary=sample(name,t,beat+.017)
		if name=="M4":secondary[3]=-key[3]
		if name=="H1" and t<.25:
			key=mix_key(DRAG,GRAND,smoothstep(0.,.25,t))
			secondary=key.duplicate()
	if name in ["moon_up","moon_cross","shade_spin","shade_draw"]:
		secondary=sample("moon_up" if name=="moon_cross" else name,t,beat+.065)
	if name in SKY:
		sky_move(name,t,beat)
		return
	if name=="Dive":
		amount=1.
		weight=1.
		var gather=mix_key([-.18,.124,.4,2.89,.38,-.46,.263,-.92],GRAND,smoothstep(0.,.37,t))
		key=mix_key(gather,[.53,-.128,.15,-1.41,.043,-.895,.18,.34],smoothstep(.37,.899,t))
		secondary=mix_key(gather,[.48,-.137,.157,-1.643,.0,-.89,.18,.27],smoothstep(.394,.95,t))
		turn=.37*sin(PI*minf(1.,t*1.2))
		return
	weight=smoothstep(.0,beat,t)*(1.-smoothstep(beat+.12,1.,t))
	turn=0.
	if name in ["wheel","whirl","shade_spin","tide_turn"]:
		turn=-TAU*smoothstep(0,beat-.062,t)
	if name=="pierce":weight*=1.3

# Analytic two-bone solve, including the support hand's grip on the long hilt.
func reach(actor,i,target,rotation,blend):
	var a=actor.arms[i]
	var e=actor.elbows[i]
	var sword=actor.swords[i]
	var space=actor.trunk.transform
	var shoulder=space*a.position
	var axis=(target-shoulder).normalized()
	var distance=clampf(shoulder.distance_to(target),.074,.664)
	var d=(.324*.324-.342*.342+distance*distance)/(2.*distance)
	var bend=Vector3(-.65,-.68,.54*(1-i*2)).slide(axis).normalized()
	var joint=shoulder+axis*d+bend*sqrt(maxf(0,.324*.324-d*d))
	var end=shoulder+axis*distance
	var humerus=Basis(Quaternion(Vector3.DOWN,(joint-shoulder).normalized()))
	var wrist=Basis(Quaternion(Vector3.DOWN,(end-joint).normalized()))
	a.basis=a.basis.slerp(space.basis.inverse()*humerus,blend).orthonormalized()
	e.basis=e.basis.slerp(humerus.inverse()*wrist,blend).orthonormalized()
	sword.basis=sword.basis.slerp(wrist.inverse()*rotation,blend).orthonormalized()

# The two palms share a single rigid hilt. Project the front hand into
# both arms' reach before solving the elbows, especially at full extension.
func cleaver_grip(actor,wrist,pitch,yaw):
	var lead=actor.trunk.position+Vector3.UP*.355+wrist
	var rot=Basis(Vector3.UP,-yaw)*Basis(Vector3.BACK,pitch)
	var grip=rot.x*.19
	for pass_id in 3:
		for i in 2:
			var anchor=actor.trunk.transform*actor.arms[i].position+grip*i
			lead=anchor+(lead-anchor).limit_length(.655)
	reach(actor,0,lead,rot,1.)
	reach(actor,1,lead-grip,rot,1.)

func solve(actor):
	var center=Vector3(0,actor.trunk.position.y+.355,0)
	var side=-1. if mirror else 1.
	var goal=center+Vector3(key[0],key[1],key[2]*side)
	var rot=Basis(Vector3.UP,-key[4]*side)*Basis(Vector3.BACK,key[3])
	var hand=1 if mirror else 0
	reach(actor,hand,goal,rot,amount)
	if offhand:
		var actual=actor.trunk.transform*actor.arms[0].transform*actor.elbows[0].transform*actor.swords[0].transform
		reach(actor,1,actual.origin-actual.basis.x*.183,rot,amount)
	elif dual:
		var v=secondary
		reach(actor,1,center+Vector3(v[0],v[1],-v[2]),Basis(Vector3.UP,v[4])*Basis(Vector3.BACK,v[3]),amount)
	else:
		reach(actor,1-hand,center+Vector3(-.33-.13*weight,-.39+.25*weight,-side*.366),
			Basis(Vector3.BACK,-2.81),amount)
