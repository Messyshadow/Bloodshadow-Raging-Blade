extends RefCounted
# Metres and seconds. This clock advances only on playable physics ticks.
const JUMP=11.65
const GRAVITY=24.
const TERMINAL=24.
const DRIVE=94.
var held=0.
var windup=0.
var landing_speed=0.
var descent=0.
var in_dive=false
var drop_height=0.
var cleaver=false
var crushed_target=null
var camera_lift=0.
var airborne_ticks=0
var peak=0.
var driving=false

func reset():
	held=0.
	in_dive=false
	cleaver=false
	crushed_target=null
	landing_speed=0.
	descent=0.
	airborne_ticks=0
	driving=false

func jump(g):
	reset()
	peak=0.
	g.vz=JUMP
	g.hero.braking=0.
	g.fx.splash(g.hero.position,-g.hero.facing)

func attack(g,key):
	var h=g.hero
	var height=h.position.y-g.ground(h.position.x)
	if key=="Dive":
		in_dive=true
		cleaver=h.style==2
		drop_height=height
		landing_speed=0.
		descent=0.
		windup=lerpf(.033,.156,smoothstep(.3,1.68,height))
		# Compress upward travel without teleporting or resetting horizontal momentum.
		g.vz=clampf(g.vz*.24,-2.6,2.3)
		if cleaver:
			windup=lerpf(.09,.182,smoothstep(.25,2.28,height))
			g.vz=clampf(g.vz,-.96,1.5)
		elif height<.8:g.vz=minf(g.vz,-1.1)
		held=0.
		g.play("draw" if cleaver else "dive",-14 if cleaver else -9)
	else:
		# Each stroke spends a finite part of its travel suspended.
		g.vz=clampf(g.vz*(.74 if key=="A1" else .63),-3.6,6.8)
		held=[.121,.128,.065][int(key.right(1))-1]

func step(g,dt):
	var h=g.hero
	var ascending=g.vz>0.
	var gravity=GRAVITY if ascending else 30.
	if h.aerial:
		var ready=smoothstep(0.,.055,held)
		g.vz=move_toward(g.vz,0.,dt*ready*15.)
		gravity=lerpf(19. if g.move.name!="A3" else 32.,3.5,ready)
		held=maxf(0.,held-dt)
	elif absf(g.vz)<1.5:
		gravity=18.
	g.vz-=gravity*dt
	h.position.y+=g.vz*dt
	update_height(g)

func update_height(g):
	var height=maxf(0.,g.hero.position.y-g.ground(g.hero.position.x))
	if height>0.:airborne_ticks+=1
	peak=maxf(height,peak)
	g.hero.rise_speed=g.vz
	g.hero.braking=1.-smoothstep(.0,.92,height) if g.vz<0 else 0.

func plunge(g,dt):
	var h=g.hero
	var elapsed=g.duration-g.remaining
	var charge=clampf(elapsed/windup,0.,1.)
	if elapsed<windup:
		g.vz=move_toward(g.vz,0.,dt*17.)
	else:
		descent+=dt
		if cleaver:
			if descent<=dt:g.play("dive",-7)
			var drive=lerpf(81.,168.,smoothstep(.0,.115,descent))
			g.vz=maxf(-30.,g.vz-drive*dt)
		else:g.vz=maxf(-TERMINAL,g.vz-DRIVE*dt*(.62+.65*smoothstep(.0,.093,descent)))
	g.vx=move_toward(g.vx,0.,dt*17.)
	g.move_x(g.vx*dt)
	var ground_y=g.ground(h.position.x)
	var height=h.position.y-ground_y
	h.position.y=maxf(ground_y,h.position.y+g.vz*dt)
	if cleaver:
		# Spend the first third gathering the blade. Tie the cutting arc to
		# actual descent so it cannot finish at the apex or hang mid-air.
		drop_height=maxf(drop_height,height)
		var fall=clampf(1.-(h.position.y-ground_y)/maxf(.02,drop_height),0.,1.)
		h.phase=.37*charge+.63*(.24*smoothstep(0.,.16,descent)+.76*fall) if descent>0. else .37*charge
	else:h.phase=.37*charge+.63*maxf(smoothstep(.0,.111,descent),smoothstep(.0,.8,1.-height))
	h.aerial=true
	update_height(g)
	if h.position.y<=ground_y:
		h.phase=1.
		landing_speed=-g.vz
		g.vz=0.
		g.landing=true
		in_dive=false

func connect_hit(g,armored):
	var key=g.move.name
	var body=g.foe.body
	var lift=key in ["A1","A2"]
	var drop=key=="Dive"
	if lift:
		held=maxf(held,.111)
		var h=g.hero.position.y-g.ground(g.hero.position.x)
		var rebound=clampf((2.48-h)*6.3,.2,6.35) if key=="A1" else clampf((2.44-h)*4.,.16,2.6)
		g.vz=maxf(rebound,g.vz*.63)
	if armored:return
	body.impact_pitch=.76 if lift else -.81
	if lift:
		g.launch=7.4 if key=="A1" else 3.62
		driving=false
	else:
		g.launch=(-18. if cleaver else -13.) if drop else -8.2
		driving=true
		if drop and cleaver:
			# The first two hit-stop frames preserve the contact silhouette.
			# Fold the torso under the blade as it drives through to the ground.
			crushed_target=body
			body.crushed=.10
		else:body.crushed=.93 if drop else .63
	if g.foe.state=="dummy":g.knock=.26 if lift else .38
	if g.foe.state in ["wait","deflect"]:
		g.recoil=.3 if lift else .37
		g.foe.t=maxf(g.foe.t,g.recoil)
		body.pose="hurt"
		body.phase=0.

func reaction(g,body,dt):
	var alt=maxf(0.,body.position.y-g.ground(body.position.x))
	var air=smoothstep(0.,.56,alt)
	body.toss=lerpf(body.toss,air,1.-exp(-dt*22.))
	body.tumble=move_toward(body.tumble,1. if driving else 0.,dt*10.)
	if crushed_target==body:
		body.crushed=move_toward(body.crushed,.93,dt*16.6)
		if body.crushed>=.929:crushed_target=null
	else:
		crushed_target=null
		body.crushed=move_toward(body.crushed,0.,dt*3.3)
	if alt<=.001 and driving:
		driving=false
		for side in [-1.,1.]:g.fx.splash(body.position,side)
