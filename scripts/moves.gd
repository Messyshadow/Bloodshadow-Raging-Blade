extends RefCounted
# One row per move. Contact is normalized to the move's own clock.
# Named body arcs are shared with the finisher director.
const BOOK = [
	[["draw",.34,.35,.32,16,13,.048,.19],["rise",.36,.39,.4,18,16,.057,.27],
	 ["pierce",.47,.43,.72,24,27,.078,.54],["breaker",.696,.558,.77,35,46,.11,.83]],
	[["cross",.242,.365,.29,11,9,.034,.126],["reverse",.252,.384,.33,12,10,.037,.162],
	 ["scissor",.392,.468,.52,19,18,.061,.34],["whirl",.565,.532,.75,29,38,.092,.66]],
	[["chop",.491,.424,.51,26,22,.072,.38],["heave",.527,.47,.58,28,29,.084,.51],
	 ["wheel",.646,.53,.69,35,39,.093,.69],["mountain",.845,.618,.87,52,66,.137,1.17]]
]
const LENGTH = [1.19,.905,1.4]
var rows=preload("res://assets/combat.tres").rows
var spec=[]
var name=""
var seconds=0.
var beat=0.
var travel=0.
var damage=0
var poise=0
var stop=0.
var push=0.
var hand=0
var length=0.
var touched={}
var paths={}
var box_checked=false
var sounded=false
var strong=false
var index=0

func begin(style,cut):
	spec=[]
	var row=BOOK[style][cut]
	name=row[0]
	seconds=row[1]
	beat=row[2]
	travel=row[3]
	damage=row[4]
	poise=row[5]
	stop=row[6]
	push=row[7]
	hand=1 if name=="reverse" else 0
	strong=cut==3
	index=cut
	length=LENGTH[style]
	box_checked=false
	sounded=false
	touched.clear()
	paths.clear()

func sequence(key):
	begin(1,0)
	spec=rows[key]
	name=key
	seconds=spec[0]/60.
	beat=(spec[1]-1.)/spec[0]
	damage=spec[6]
	stop=spec[7]/60.-.00001
	travel=spec[8]
	push=spec[9]
	strong=key in ["H1","H2","M2","M4","Dive"]
	poise=31 if strong else 12
	hand=1 if key in ["L2","A2","M3"] else 0
	index=2 if key in ["L3","A3","M4"] else (3 if strong else hand)

func cleaver_dive():
	# Use a private timing row. The dual-blade air chain shares rows["Dive"].
	spec=spec.duplicate()
	spec[0]=60
	spec[5]=61
	spec[10]=31
	seconds=1.
	beat=.81
	damage=54
	poise=62
	push=.79
	length=LENGTH[2]
	stop=2./60.-.00001

func frame(phase):
	return floori(phase*seconds*60.+.0001)+1

func branch(phase,input):
	var f=frame(phase)
	if spec.is_empty() or f<spec[3] or f>spec[4]:return ""
	return spec[11 if input=="light" else 12]

func can_chain(phase):
	return phase>beat+(.195 if strong else .252)

func step_at(t):
	if not spec.is_empty():return travel*smoothstep(0.,float(spec[2]-1)/spec[0],t)
	var drive=smoothstep(beat-.21,beat+.085,t)
	return travel*drive-(.155 if strong else .044)*sin(PI*smoothstep(.0,beat,t))

# A stroke owns a set of victims. Sweeps interpolate both ends between simulation
# samples so that a fast cut cannot tunnel past a narrow hurt capsule.
func sample(actor,i):
	var sword=actor.swords[i]
	var hilt=sword.global_position
	var tip=sword.to_global(Vector3(length,.117,0))
	var last=paths.get(i,[hilt,tip])
	paths[i]=[hilt,tip]
	return [last[0],last[1],hilt,tip]

func contact(victim,points):
	if touched.has(victim):return null
	var center=victim.global_position
	var top=center+Vector3.UP*1.68*victim.scale.y
	var low=center+Vector3.UP*.48
	var radius=.372*victim.scale.x+.078
	var steps=clampi(ceili(points[1].distance_to(points[3])/.105),1,22)
	for i in range(steps+1):
		var u=float(i)/steps
		var a=points[0].lerp(points[2],u)
		var b=points[1].lerp(points[3],u)
		var nearest=Geometry3D.get_closest_points_between_segments(a,b,low,top)
		if nearest[0].distance_squared_to(nearest[1])<=radius*radius:
			touched[victim]=true
			return nearest[0]
	return null
