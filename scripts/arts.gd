extends RefCounted

# Each cut runs through the normal swept-blade hit test and has its own victim set.
const NAMES=[["掠影","寒鸦渡","一线断江"],["错锋","断月","血影回旋"],["震山","摧岳","沧浪翻天"]]
const COST=[25,50,100]
const HIT=5
const PARRY=22
const PERFECT=18
var paid_swing=-1
const SEQUENCES=[
	[[2],[0,1,2],[2,3]],
	[[2],[1,2],[0,3,1,3]],
	[[1],[3],[1,2,3]]]
const TALENTS=["回澜","听雨","藏锋"]
const NOTES=["刀锋命中额外积攒 3 点精纯内力","普通格挡少消耗 5 点内力","绝学伤害提高 15%"]
var pure=100
var talent=0
var kind=-1
var sequence=[]
var pending=0.
var stride=Vector2.ZERO
var echo=0
var line=0

func reset():
	pure=0
	paid_swing=-1
	talent=0
	pending=0.
	stop()

func stop():
	kind=-1
	sequence.clear()

func on_hit(id):
	if id==paid_swing or kind>0:return
	paid_swing=id
	gain(HIT+(3 if talent==0 else 0))

func gain(amount):
	pure=mini(100,pure+amount)

func request(g,which):
	if which==0:
		if g.energy<COST[0]:
			g.ui.announce("内力不足",g.JADE)
			return
		g.energy-=COST[0]
	else:
		if pure<COST[which]:
			g.ui.announce("精纯内力不足",g.GOLD)
			return
		pure-=COST[which]
	kind=which
	sequence=SEQUENCES[g.hero.style][kind].duplicate()
	g.ui.announce(NAMES[g.hero.style][kind],g.JADE if kind==0 else g.GOLD)
	g.play("draw" if kind==0 else "unsheathe",-10)
	g.combo=0
	g.buffered=""
	g.next_strike=""
	g.guard_age=10.
	g.vx=0.
	cut(g)

func cut(g):
	var h=g.hero
	var m=g.move
	h.cut=sequence.pop_front()
	m.begin(h.style,h.cut)
	var final=sequence.is_empty()
	if kind>0 and h.style>0:
		var keys=[[],[[],["moon_up","moon_cross"],["shade_draw","shade_spin","moon_up","shade_spin"]],[[],["summit"],["tide_lift","tide_turn","tide_drop"]]]
		var order=keys[h.style][kind]
		m.name=order[order.size()-sequence.size()-1]
		if m.name=="summit":
			m.seconds=1.03
			m.damage=72
			m.poise=78
		if m.name=="shade_spin":
			m.seconds=.52
			m.beat=.59
		if m.name=="moon_cross":m.damage=34
	m.seconds*=.82 if final else .69
	m.travel+=.56 if kind==0 else .31
	m.damage=roundi(m.damage*([1.14,1.28,1.66][kind])*(1.15 if kind>0 and talent==2 else 1.))
	m.poise+=12 if final else 6
	if not final:
		m.push*=.24
		m.stop*=.62
	elif kind>0:
		m.stop+=.018
		m.push+=.29
		m.strong=true
	g.heavy=m.strong
	g.swing_id+=1
	h.technique=m.name
	h.contact_phase=m.beat
	if g.distance()<3.76:h.facing=g.direction()
	g.action("slash",m.seconds)
	if kind>0:
		g.fx.ghost(h)
		if final:g.play("finisher_wind",-11)

func blink(g,x,y):
	stride=Vector2(signf(x),0.) if absf(x)>=absf(y) else Vector2(0.,-signf(y))
	g.action("blink",.24)
	g.hero.step_side=stride.x*g.hero.facing if stride.x else -stride.y
	g.cooldown=.39
	g.buffered=""
	g.vx=0.
	g.guard_age=10.
	g.guarding=true
	g.play("evade",-13)
	g.fx.ghost(g.hero)
	echo=1

func step(g,dt):
	var h=g.hero
	var t=1.-g.remaining/g.duration
	var slide=smoothstep(0.,.91,t)-smoothstep(0.,.91,t-dt/g.duration)
	var prev=h.position.x
	g.move_x(stride.x*1.92*slide)
	h.position.y=g.ground(h.position.x)
	h.position.z=stride.y*.96*pow(sin(PI*t),2.)
	h.step_phase=t
	h.pose="block"
	h.pace=clampf((h.position.x-prev)/dt,-3.8,3.8) if stride.x else -stride.y*3.8
	if t>=.235*echo and echo<=3:
		g.fx.ghost(h)
		g.fx.splash(h.position,-stride.x if stride.x else -h.facing)
		echo+=1
	if t>=1.:
		h.position.z=0.
		h.pace=0.
		g.action("idle",0.)
