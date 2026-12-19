extends RefCounted

# The leader and escorts share one attack window. They trade places after a
# swing, never while a tell, a player response or an execution is underway.
const COUNT=[1,2,2,3,2,2,2,3,2,3,3]
const TITLE=["烬 雨 关","登 阶","登 楼","渡 云 桥","听 瀑","镇 关 台","渡 鸦 坞","悬 灯 廊","断 魂 渡","听 风 台","天 门 关"]
const X=[.72,14.36,26.1,44.9,56.9,68.1,85.6,100.2,117.2,131.7,147.3]
const HP=[116,137,152,162,183,196,156,168,184,192,226]
const SIZE=[1.23,1.27,1.28,1.21,1.26,1.31,1.22,1.26,1.23,1.27,1.32]
const POWER=[11,12,13,14,15,16,14,15,15,16,17]
var groups=[]
var active=[]
var relay=false
var wide=0.
var deployed=false
var defeated=0
var rotations=0
var total=0
var elapsed=0.

func build(g):
	for i in COUNT.size():
		var team=[]
		var y=0. if i==0 else (2. if i==1 else g.upper_ground(X[i]))
		for j in COUNT[i]:
			var unit=g.Actor.new()
			g.add_child(unit)
			unit.assemble(g.stage.meshes,true)
			if j==0 and i in [5,9,10]:unit.bone(unit.head,"Crest",Vector3.ZERO)
			unit.scale=Vector3.ONE*(SIZE[i] if j==0 else (1.09+.065*j))
			var e={"body":unit,"start":Vector3(X[i]+[0.,2.26,-3.8][j],y,0.),
				"max":HP[i] if j==0 else 64+i*3+8*j,"slot":j,
				"title":g.NAMES[i] if j==0 else ("执戟卫" if j==1 else "夜巡卫")}
			team.append(e)
			if j==0:g.enemies.append(e)
			total+=1
		groups.append(team)

func reset(g):
	defeated=0
	rotations=0
	for team in groups:
		for e in team:
			e.merge({"hp":e.max,"armor":100.,"state":"wait","t":.46,"span":.46,
				"attack":e.slot,"brace_cd":0. if e.slot==0 else 2.6,"braced":false,
				"type":"","lit":false,"swung":false,"hit_time":0.,"fall_time":0.,
				"crossing":0.,"waited":0.,"push":0.,"up":0.,"counted":false},true)
			var b=e.body
			b.position=e.start
			b.facing=-1.
			b.rotation.z=0.
			b.pose="idle"
			b.form=[]
			b.disarmed=false
			b.pace=0.
			b.hurt_light=0.
			b.toss=0.
			b.tumble=0.
			b.crushed=0.
			b.flinch=0.
			b.recovering=false
			b.hide()
			b.animate(0.)
	begin(g)

func begin(g):
	wide=0.
	active=groups[g.wave]
	g.foe=active[0]
	g.foe.body.show()
	relay=false
	deployed=false
	elapsed=0.
	if active.size()>1:
		active[1].body.show()
		active[1].body.position.z=-.31

func count_live():
	var count=0
	for e in active:
		if e.hp>0:count+=1
	return count

func mark(e):
	if not e.counted:
		e.counted=true
		defeated+=1

func change(g,e):
	# Per-attack state belongs exclusively to the new active attacker.
	g.foe=e
	relay=false
	elapsed=0.
	e.waited=0.
	e.crossing=0.
	e.body.position.z=0.
	e.body.facing=-g.direction()
	e.body.pace=0.
	g.launch=e.up
	g.shove=e.push/12.
	e.up=0.
	e.push=0.
	g.recoil=e.hit_time
	e.hit_time=0.
	g.trailing=false
	g.blue_lift=0.
	g.sweep_left=0.
	g.flight.driving=false
	g.enemy_path.clear()
	g.resolved=false
	g.attack_tick=0.
	g.enemy_state("wait",.19)
	e.brace_cd=maxf(e.brace_cd,1.1)
	if g.ready_kill():g.stagger(1.13)

func after_kill(g):
	g.foe.hp=0
	mark(g.foe)
	var near=null
	var distance=INF
	for e in active:
		if e.hp<=0:
			e.body.hide()
			continue
		var gap=absf(e.body.position.x-g.hero.position.x)
		if gap<distance:
			near=e
			distance=gap
	if near==null:return false
	near.body.show()
	change(g,near)
	return true

func advance(g,dt):
	if g.training or active.size()<2 or g.below or g.climbing or not g.active or g.ended!="":return
	if g.wave>=2 and not g.upper:return
	var x=g.hero.position.x
	if not deployed:
		if g.distance()>5.25 or (g.wave>=3 and x<g.LEFT[g.wave]):return
		deployed=true
		if active.size()>2 and active[2].hp>0:
			var flank=active[2]
			flank.body.position.x=maxf(19.36 if g.upper else 7.8,x-5.65)
			flank.body.position.y=g.ground(flank.body.position.x)
			flank.body.show()
	elapsed+=dt
	var best=null
	var score=-INF
	var lanes=[0,0]
	for e in active:
		if e==g.foe or not e.body.visible:continue
		var b=e.body
		if e.hp<=0:
			e.fall_time+=dt
			b.pose="fall"
			b.phase=minf(1.,e.fall_time/.64)
			b.position.y=g.ground(b.position.x)
			b.animate(dt)
			if b.phase>=1.:b.hide()
			continue
		e.waited+=dt
		e.hit_time=maxf(0.,e.hit_time-dt)
		e.brace_cd-=dt
		b.facing=1. if b.position.x<x else -1.
		var side=-b.facing
		var lane=0 if side<0. else 1
		lanes[lane]+=1
		var same=side==g.direction() and g.foe.hp>0
		var spacing=(2.38 if not same else maxf(3.25,minf(4.18,g.distance()+1.48)))+1.42*(lanes[lane]-1)
		var lo=19.36 if g.upper else 8.95
		var hi=g.RIGHT[g.wave]
		# Give the lead attacker priority on the combat plane. When the far
		# rank runs out of bridge it circles behind, never through the player.
		if e.crossing==0. and same and (hi-x if side>0 else x-lo)<spacing-.55 and lanes[1-lane]==0 and e.hit_time<=0.:
			e.crossing=-side
		var goal=clampf(x+side*spacing,lo,hi)
		var depth=-.34 if same else -.14
		if e.crossing!=0.:
			depth=-1.04
			goal=clampf(x+e.crossing*2.38,lo,hi)
			if (b.position.x-x)*e.crossing>1.42:e.crossing=0.
			elif b.position.z>-.72:goal=b.position.x
		elif same and absf(g.foe.body.position.x-b.position.x)<1.02:
			depth=-.91
		var before=b.position.x
		b.pose="idle"
		if e.hit_time>0.:
			b.pose="hurt"
			b.phase=1.-minf(1.,e.hit_time/.31)
			b.position.x=clampf(before+e.push*dt,lo,hi)
			e.push*=exp(-dt*12.)
		else:
			b.position.x=move_toward(before,goal,dt*(3.37 if e.crossing!=0. else (2.33 if absf(goal-before)>1.3 else 1.54)))
		b.pace=(b.position.x-before)/dt
		b.position.z=move_toward(b.position.z,depth,dt*3.7)
		e.up-=24.*dt
		var floor_y=g.ground(b.position.x)
		b.position.y=maxf(floor_y,b.position.y+e.up*dt)
		if b.position.y<=floor_y:e.up=0.
		b.toss=smoothstep(.0,.6,b.position.y-floor_y)
		b.animate(dt)
		var gap=absf(b.position.x-x)
		var rating=e.waited*.62-gap
		if e.hp<=e.max*.245 and gap<2.22:rating+=8.
		if e.hit_time<=0. and e.crossing==0. and b.position.z>-.63 and gap<=4.4 and rating>score:
			best=e
			score=rating
	if best==null or g.foe.state!="wait" or g.foe.hp<=0 or g.ready_kill():return
	if g.mode not in ["idle","block"] or g.recoil>0 or g.launch>0. or absf(g.shove)>.05:return
	var gap=absf(best.body.position.x-x)
	if relay or (elapsed>1.2 and gap+1.1<g.distance()) or (best.hp<=best.max*.245 and gap<2.22):
		var previous=g.foe
		previous.waited=0.
		previous.up=0.
		previous.push=0.
		previous.hit_time=0.
		rotations+=1
		change(g,best)

func yield_space(g,dt):
	for e in active:
		if e==g.foe or not e.body.visible or e.hp<=0:continue
		var b=e.body
		var side=1. if b.position.x>g.end_mark.x else -1.
		var desired=clampf(g.end_mark.x+side*3.94,19.36 if g.upper else 8.95,g.RIGHT[g.wave])
		var previous=b.position.x
		b.position.x=move_toward(previous,desired,dt*2.15)
		b.position.z=move_toward(b.position.z,-1.14,dt*2.16)
		b.position.y=move_toward(b.position.y,g.ground(b.position.x),dt*4.)
		b.pace=(b.position.x-previous)/dt
		b.facing=-side
		b.pose="idle"
		b.animate(dt)

func hit(g,points,blast=false):
	if g.training or active.size()<2:return
	for e in active:
		if e==g.foe or e.hp<=0 or not e.body.visible or g.move.touched.has(e.body):continue
		var b=e.body
		var at=null
		if blast:
			if g.hero.position.distance_to(b.position)>1.6:continue
			g.move.touched[b]=true
			at=b.position+Vector3.UP*.36
		else:
			at=g.move.contact(b,points)
		if at==null:continue
		var damage=mini(e.hp,20 if blast else g.move.damage)
		e.hp-=damage
		e.hit_time=.32 if g.heavy else .22
		var side=signf(b.position.x-g.hero.position.x)
		e.push=side*minf(5.6,g.move.push*11.)
		if g.move.name in ["A1","A2"]:e.up=5.8
		if g.move.name in ["A3","Dive"]:e.up=-9.
		var force=g.heavy or g.move.index==2
		if not blast and g.move.name in ["heave","rise","reverse"]:e.up=3.45
		if force and e.up<=0.:e.hit_time=.36
		b.hurt_light=.41 if force else .23
		b.impact_pitch=-.54 if g.heavy else .45
		b.flinch=.92 if force else .64
		g.hit_count+=1
		g.ui.number(at,damage)
		g.fx.split(at,side,force)
		if g.arts.kind<=0:g.arts.gain(8 if g.arts.talent==0 else 5)
		if g.freeze<=0.:
			g.impact(at,g.GOLD,g.move.stop,.083 if force else .038)
			g.pulse=Vector3(.038*side,-.047 if force else .024,.31 if force else .12)
			g.play("slam" if force else "hit",-8)
		else:g.fx.burst(at,g.GOLD,12)
		g.freeze=maxf(g.freeze,g.move.stop)
		if e.hp==0:mark(e)
