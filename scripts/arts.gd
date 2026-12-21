extends RefCounted

# Each cut runs through the normal swept-blade hit test and has its own victim set.
const NAMES=[["掠影","寒鸦渡","一线断江"],["错锋","断月","血影回旋"],["震山","摧岳","沧浪翻天"]]
const CELL=100
const CAP=3*CELL
const COST=[25,CELL,2*CELL]
const MAX_LEVEL=20
const WEAPON_IDS=["fang","hooks","cleaver"]
var levels=[0,0,0]
var progress_file="user://bloodshadow_forge.cfg"
const SWAP_WINDOW=1.2
var swapped=false
var swap_time=0.
var paid_swing=-1
const SEQUENCES=[
	[[2],[0,1,2],[2,3]],
	[[2],[1,2],[0,3,1,3]],
	[[1],[3],[1,2,3]]]
const TALENTS=["回澜","听雨","藏锋"]
const NOTES=["普通内力每秒额外恢复 3 点","普通格挡少消耗 5 点内力","绝学伤害提高 15%"]
var pure=0
var talent=0
var kind=-1
var sequence=[]
const CHORD_WINDOW=.09
var pending=0.
var pending_action=""
var pending_device=""
var stride=Vector2.ZERO
var echo=0
var line=0

func load_forge():
	# Persistent weapon progress is independent of run state and system settings.
	var file=ConfigFile.new()
	levels.fill(0)
	if file.load(progress_file)!=OK:return
	for i in WEAPON_IDS.size():
		var value=file.get_value("forge",WEAPON_IDS[i],0)
		if value is int:levels[i]=clampi(value,0,MAX_LEVEL)

func unlocked(style):
	return levels[style]>=MAX_LEVEL

func forge(style):
	if unlocked(style):return false
	var file=ConfigFile.new()
	for i in WEAPON_IDS.size():
		file.set_value("forge",WEAPON_IDS[i],levels[i]+int(i==style))
	if file.save(progress_file)!=OK:return false
	levels[style]+=1
	return true

func reset():
	pure=0
	paid_swing=-1
	swapped=false
	swap_time=0.
	talent=0
	clear_chord()
	stop()

func stop():
	kind=-1
	sequence.clear()

func on_swap():
	swapped=true
	swap_time=SWAP_WINDOW

func tick(dt):
	if not swapped:return
	swap_time=maxf(0.,swap_time-dt)
	if swap_time<=.00001:swapped=false

func on_hit(g):
	# The whole sweep (including a landing shockwave) owns a single award.
	if g.swing_id==paid_swing:return
	paid_swing=g.swing_id
	var first_after_swap=swapped and swap_time>0.
	swapped=false
	swap_time=0.
	if kind>0:return
	if kind==0:gain(15)
	elif g.move.name in ["Blue","Red"]:gain(12)
	elif first_after_swap:gain(10)
	elif g.move.name=="Dive":gain(8)
	elif g.move.name in ["A1","A2","A3"]:gain(4)
	else:gain(6 if g.heavy else 3)

func gain(amount):
	pure=clampi(pure+amount,0,CAP)

func clear_chord():
	pending=0.
	pending_action=""
	pending_device=""

func trigger(g,action,device):
	# Both triggers need the same grace period. A second controller or
	# keyboard cannot complete an unrelated player's input.
	if g.events.has("art2"):return
	if pending>0.:
		if device==pending_device and action!=pending_action:queue_ultimate(g)
		return
	pending=CHORD_WINDOW
	pending_action=action
	pending_device=device

func advance_input(g,real):
	if pending<=0.:return
	pending-=real
	if pending<=.00001:
		g.events[pending_action]=.15
		clear_chord()

func consume_chord(g):
	clear_chord()
	g.events.erase("art1")
	g.events.erase("skill")

func queue_ultimate(g):
	consume_chord(g)
	g.events.art2=.15

func request(g,which):
	if which==2:
		consume_chord(g)
		if not unlocked(g.hero.style):
			g.ui.announce("%s +%d  ·  强化至 +%d 解锁%s"%[g.WEAPONS[g.hero.style],levels[g.hero.style],MAX_LEVEL,NAMES[g.hero.style][2]],g.GOLD)
			return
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
