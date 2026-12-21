extends RefCounted

# Unit action time, point of interest in metres from the mark, then
# (azimuth, elevation, distance). Keep the lens in front of the combat plane.
const FINISH=[
	[.00,Vector3(-.64,1.35,0),Vector3(-6,6,5.8)],
	[.13,Vector3(-.56,1.37,0),Vector3(-23,8,4.23)],
	[.24,Vector3(-.40,1.47,0),Vector3(-42,11,3.86)],
	[.34,Vector3(-.54,1.42,0),Vector3(-29,7,3.73)],
	[.49,Vector3(-.36,1.31,.06),Vector3(10,-4,3.91)],
	[.54,Vector3(-.11,1.26,.13),Vector3(15,-2,4.08)],
	[.65,Vector3(.75,1.09,.10),Vector3(17,23,4.71)],
	[.76,Vector3(.85,.79,0),Vector3(12,47,5.03)],
	[.90,Vector3(.82,.93,0),Vector3(6,17,6.12)],
	[1.,Vector3(.8,1.25,0),Vector3(0,5,7.2)]
]
const AMBUSH=[
	[.00,Vector3(-.65,1.36,0),Vector3(-18,11,5.7)],
	[.29,Vector3(-.45,1.34,.03),Vector3(-33,8,4.27)],
	[.45,Vector3(-.30,1.31,.06),Vector3(-18,4,3.76)],
	[.62,Vector3(-.28,1.24,.06),Vector3(4,3,3.94)],
	[.80,Vector3(-.28,1.12,0),Vector3(15,11,4.84)],
	[1.,Vector3(-.25,1.25,0),Vector3(2,9,6.70)]
]

var running=false
var last_phase=0.
var release=0.
var eye=Vector3.ZERO
var aim=Vector3.ZERO

func reset():
	running=false
	release=0.
	last_phase=0.

# Use time-aware splines so the camera keeps momentum across unevenly spaced
# keys, including the cut through the opponent and the rise over the fall.
func sample(keys,i,field,t):
	var a=keys[maxi(0,i-1)]
	var b=keys[i]
	var c=keys[i+1]
	var d=keys[mini(keys.size()-1,i+2)]
	return b[field].cubic_interpolate_in_time(c[field],a[field],d[field],
		inverse_lerp(b[0],c[0],t),c[0]-b[0],a[0]-b[0],d[0]-b[0])

func apply(g,dt,pos,focus):
	var blend=0.
	var roll=0.
	var sneak=g.mode=="ambush"
	if sneak or g.mode=="cinema":
		running=true
		release=0.
		var t=clampf(1.-g.remaining/g.duration,0.,1.)
		last_phase=t
		var keys=AMBUSH if sneak else FINISH
		var i=0
		while i<keys.size()-2 and keys[i+1][0]<t:i+=1
		var offset=sample(keys,i,1,t)
		var polar=sample(keys,i,2,t)
		var mark=g.foe.body.position if sneak else g.end_mark
		var side=g.hero.facing if sneak else g.end_side
		offset.x*=side
		# Keep the same screen direction even after the two bodies cross.
		var yaw=deg_to_rad(polar.x)*side
		var pitch=deg_to_rad(polar.y)
		var center=mark+offset
		var orbit=center+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*polar.z
		blend=smoothstep(0.,.34 if sneak else .19,t)*(1.-smoothstep(.62 if sneak else .77,1.,t))
		pos=pos.lerp(orbit,blend)
		focus=focus.lerp(center,blend)
		roll=-.026*side*smoothstep(.29,.48,t)*(1.-smoothstep(.55,.78,t))*blend
	else:
		if running:
			running=false
			if last_phase<.96 or g.ended!="":
				# Explicit skip, target removed, or end screen. The next
				# physics step may never arrive. Restore everything now.
				g.pulse=Vector3.ZERO
				g.shake=0.
				g.shake_time=0.
			else:
				release=.18
		# A newly selected enemy can be on the opposite side of the player.
		# Let the duel view settle onto them without a lateral jump.
		if release>0.:
			release=maxf(0.,release-dt)
			var settle=smoothstep(0.,.18,release)
			pos=pos.lerp(eye,settle)
			focus=focus.lerp(aim,settle)
	if release<=0.:
		eye=pos
		aim=focus
	g.cam.fov=lerpf(35.6,32.4,blend)
	g.stage.set_focus(blend)
	if g.no_shake:
		g.shake=0.
		g.pulse=Vector3.ZERO
	# Keep high-frequency shake subtle at the close-up's larger image scale.
	var gain=lerpf(1.,.31,blend)
	var jolt=Vector3(sin(g.timer*137.+g.freeze*108.),cos(g.timer*176.-g.freeze*136.),0.)*g.shake*gain
	var pulse=g.pulse*gain
	g.cam.position=pos+jolt+Vector3(pulse.x,pulse.y,-pulse.z)
	g.cam.look_at(focus+jolt*.59+Vector3(pulse.x,pulse.y,0.),Vector3.UP)
	g.cam.rotate_object_local(Vector3.BACK,roll)
	if g.shake_time>0.:g.shake=.092*g.shake_time/.12
	else:g.shake*=.814
	g.pulse=g.pulse.lerp(Vector3.ZERO,.142)
