extends RefCounted

# One-based simulation frames. Slow motion stretches playback, never the windows.
const SECONDS=.5
const METRES=3.55
const FIRST=4
const LAST=18
const CANCEL=23

var variant="dodge"
var start_x=0.
var previous=0
var turn=false
var perfect=false
var next_ghost=0
var turn_locked=false

static func frame(age):
	return 1+floori(age*60.+.0001)

static func safe(age):
	var f=frame(age)
	return f>=FIRST and f<=LAST

func begin(g,dx):
	var h=g.hero
	g.dodge_dir=signf(dx) if absf(dx)>.2 else (g.direction() if g.distance()<3.2 and not g.below else h.facing)
	var near=not g.below and g.distance()<3.2 and absf(g.foe.body.position.y-h.position.y)<1.4
	var airborne=h.position.y>g.ground(h.position.x)+.018 or g.vz>0.
	variant="dodge"
	if airborne:variant="air_step"
	elif absf(dx)<.2 and Input.is_action_pressed("descend"):variant="sidestep"
	elif near and g.dodge_dir!=g.direction():variant="retreat"
	h.facing=-g.dodge_dir if variant=="retreat" else g.dodge_dir
	start_x=h.position.x
	turn=false
	turn_locked=false
	previous=0
	perfect=false
	g.guard_age=10.
	g.dodge_age=0.
	g.vx=0.
	g.cooldown=.53
	g.play("evade",-7)
	g.action("dodge",SECONDS)
	g.buffered=""
	g.combo=0

func advance(g,on_floor):
	var h=g.hero
	var f=1.+60.*g.dodge_age
	var now=frame(g.dodge_age)
	var dir=g.dodge_dir
	var reach=METRES
	if variant=="retreat":reach=3.03
	elif variant=="sidestep":reach=0.
	var x=start_x+dir*reach*smoothstep(1.,23.,f)
	var before=h.position.x
	g.move_x(x-before,true)
	# Pass on the camera side of the opponent. Return to the combat plane
	# before the first cancel frame, even with slow motion active.
	var crossing=variant!="sidestep" and not g.below and absf(g.foe.body.position.y-h.position.y)<1.42 and (g.foe.body.position.x-start_x)*dir>0.
	var weight=smoothstep(2.,8.,f)*(1.-smoothstep(18.,23.,f))
	if variant=="sidestep":h.position.z=.92*weight
	elif crossing:h.position.z=.66*weight*(1.-smoothstep(.54,1.61,g.distance()))
	else:h.position.z=0.
	if now>=16 and not turn_locked:
		turn_locked=true
		turn=crossing and (g.foe.body.position.x-start_x)*dir<METRES-.05
	if turn and now>=22:
		turn=g.direction()!=dir
		if turn:h.facing=-dir
	h.slide_yaw=(PI if dir<0. else 0.)-dir*PI*smoothstep(16.,22.,f) if turn else (PI if dir<0. else 0.)
	h.phase=f/30.
	h.pose=variant
	if variant=="retreat":h.slide_yaw=PI if h.facing<0 else 0.
	if not on_floor or variant=="air_step":
		previous=now
		h.pose="air_step" if not on_floor else "idle"
		return
	if previous!=now:
		if now==5:g.play("skid",-11 if variant=="dodge" else -17)
		if now==21:
			g.play("land",-17)
			if variant!="dodge":g.fx.splash(h.position,dir)
		if variant=="dodge" and now in [4,5,6,7,8,9,10,12,14,16,18,20,21] and absf(before-h.position.x)>.001:
			var at=h.position-Vector3.RIGHT*dir*.21
			at.y=g.ground(h.position.x)
			g.fx.splash(at,-dir)
			if now in [5,7,11,18,20]:g.fx.wake(at,-dir)
		previous=now

# Each row gives frame, lean, twist, hip drop, two foot offsets, then
# near/far wrist offsets from the breastbone and blade pitch/yaw.
const KEYS=[
	[1,-.29,.14,.18,.45,-.43, .56,-.23,.21,-.24,-.06, -.36,-.26,-.25,-2.61,0.],
	[4,.29,-.08,.485,.75,-.35, .063,-.473,.333,-.344,-.11, .254,-.27,-.25,-.25,.19],
	[7,1.079,-.184,.738,.843,.604, -.216,-.402,.29,-.107,.054, .116,-.217,-.234,-.029,.064],
	[10,1.291,-.16,.792,.873,.812, -.248,-.415,.292,-.064,.021, .133,-.246,-.211,.033,-.19],
	[15,1.245,-.089,.781,.856,.828, -.221,-.39,.309,-.087,.091, .098,-.275,-.243,.029,.121],
	[18,.424,-.53,.641,.752,.218, .113,-.414,.446,-.12,.22, .36,-.207,-.208,-.24,-.32],
	[21,-.652,-.322,.481,.485,-.567, .489,-.409,.298,-.448,.18, -.273,-.31,-.323,-2.751,-.14],
	[23,-.61,-.22,.463,.514,-.59, .554,-.352,.292,-.397,.156, -.289,-.323,-.314,-2.69,-.17],
	[27,-.403,.067,.281,.512,-.508, .59,-.297,.25,-.421,-.14, -.344,-.271,-.251,-2.694,.11],
	[30,-.32,.14,.175,.45,-.446, .57,-.226,.209,-.276,-.06, -.38,-.237,-.254,-2.61,0.]
]

const RETREAT=[
	KEYS[0],
	[5,-.47,.29,.328,.591,-.345, .531,-.198,.25,.42,-.32, .24,-.127,-.239,1.31,.39],
	[12,-.21,.32,.181,.556,-.38, .584,-.105,.196,.68,-.29, .353,-.076,-.211,1.36,.19],
	[20,-.52,.25,.333,.647,-.419, .594,-.157,.199,.238,-.14, .209,-.23,-.23,1.91,.23],
	KEYS[-1]
]
const SIDE=[
	KEYS[0],
	[6,-.18,1.02,.24,.391,-.39, .392,-.33,.49,.78,-.21, -.243,-.26,-.34,-2.18,.06],
	[13,.263,1.24,.319,.476,-.453, .36,-.073,.469,1.24,-.16, -.166,-.319,-.37,-2.74,.21],
	[20,-.21,.61,.296,.53,-.42, .583,-.193,.199,.12,-.16, -.321,-.24,-.262,-2.9,.16],
	KEYS[-1]
]
const FLOAT=[
	KEYS[0],
	[8,-.896,-.46,.147,.32,-.52, -.235,-.194,.44,-2.97,.024, .731,-.106,-.095,.188,.14],
	[15,-.723,.17,.197,.46,-.371, -.143,-.312,.423,-2.73,.02, .67,-.21,-.174,.069,.1],
	KEYS[-1]
]
const FORMS={"dodge":KEYS,"air_step":FLOAT,"sidestep":SIDE,"retreat":RETREAT}

static func sample(keys,t):
	for i in range(1,keys.size()):
		var a=keys[i-1]
		var b=keys[i]
		if t<=b[0]:
			var u=smoothstep(a[0],b[0],t)
			var k=[]
			for j in a.size():k.append(lerpf(a[j],b[j],u))
			return k
	return keys.back().duplicate()

# Polearm is cocked across the back, swings through depth, then extends
# parallel to the ground. The support hand follows the same shaft.
const SWEEP=[
	[-1.,-.26,.14,.185,1.15, .53,-.09,.193,.14,-.16],
	[-.45,-.13,-.84,.224,1.47, .18,.076,.332,.38,2.94],
	[-.215,-.18,-.72,.271,1.51, .153,.02,.378,.268,2.982],
	[-.092,-.292,-.12,.25,1.52, .428,-.002,.37,.032,1.44],
	[0.,-.444,.243,.225,1.57, .721,-.107,.121,-.118,-.07],
	[.22,-.553,.43,.269,1.637, .778,-.127,.046,-.093,-.29],
	[.54,-.456,.35,.26,1.54, .712,-.135,.077,-.09,-.27],
	[1.,-.26,.14,.185,1.15, .53,-.09,.193,.14,-.16]
]

static func sweep_pose(phase):
	var k=sample(SWEEP,phase)
	var rot=Basis(Vector3.UP,-k[9])*Basis(Vector3.BACK,k[8])
	var back=Vector3(k[5],k[6],k[7])-rot.x*.512
	return [k[1],k[2],k[3],k[4],k[5],k[6],k[7],k[8],k[9],back.x,back.y,back.z,k[8],k[9]]
