extends RefCounted

var sentry
var origin=Vector3.ZERO
var connected=false

func alert(g):
	for e in g.squad.active:e.aware=true

func observe(g,dt):
	var e=g.foe
	if e.aware or g.climbing or g.below or g.mode=="ambush":return
	var gap=g.distance()
	if gap>7.:
		e.notice=move_toward(e.notice,0.,.45*dt)
		return
	var back=e.body.facing==g.direction()
	var loud=g.mode in ["slash","dodge","blink"] or absf(g.vz)>1.
	var moving=absf(g.hero.pace)>.17
	var quiet=g.hero.crouching
	var rate=-.45
	if loud and gap<5.9:rate=10.
	elif not back and gap<(3.8 if quiet else 6.):rate=3.3 if quiet else 8.
	elif gap<.9:rate=2.
	elif moving and gap<(1.2 if quiet else 4.95):rate=.16 if quiet else 2.7
	e.notice=clampf(e.notice+dt*rate,0.,1.)
	if e.notice>=1.:alert(g)

func target(g):
	var e=g.foe
	if absf(g.vz)>.1 or absf(g.hero.position.y-g.ground(g.hero.position.x))>.04:return false
	return not g.training and not g.climbing and not g.below and g.mode in ["idle","block"] and not e.aware and not e.boss and e.hp>0 and e.body.facing==g.direction() and g.distance()<=1.66 and absf(g.hero.position.y-e.body.position.y)<.42

func begin(g):
	sentry=g.foe
	origin=g.hero.position
	connected=false
	g.action("ambush",1.08)
	g.hero.facing=g.direction()
	g.hero.crouching=false
	g.hero.pace=0.
	g.vx=0.
	g.vz=0.
	g.guarding=false
	g.events.clear()
	g.buffered=""
	g.play("unsheathe",-12)
	g.ui.announce("偷 袭" if sentry.rank else "暗 杀",g.GOLD)

func advance(g,dt):
	g.remaining=maxf(0.,g.remaining-dt)
	var t=1.-g.remaining/g.duration
	var h=g.hero
	var b=sentry.body
	h.pose="slash"
	h.technique="sever" if h.style!=2 else "mountain"
	h.phase=t
	h.contact_phase=.45
	h.position=origin.lerp(b.position-Vector3.RIGHT*h.facing*.79,smoothstep(.04,.41,t))
	h.position.y=g.ground(h.position.x)
	if t>.35 and t<.67:
		var blade=h.swords[0]
		var p=blade.global_position
		var q=blade.to_global(Vector3(g.move.LENGTH[h.style],.1,0))
		g.fx.trail("ambush",[p,p,p,q],g.GOLD,.08)
	if t>=.45 and not connected:
		connected=true
		var at=b.position+Vector3.UP*1.15
		var loss=mini(sentry.hp-1,roundi(sentry.max*.25)) if sentry.rank else sentry.hp
		sentry.hp-=loss
		if sentry.rank:sentry.armor=maxf(0.,sentry.armor-20.)
		b.hurt_light=.47
		g.ui.number(at,loss)
		g.impact(at,g.GOLD,.098,.1)
		g.fx.split(at,h.facing,true)
		g.play("duel_ambush",-5)
	if connected:
		b.pose="hurt" if sentry.rank else "fall"
		b.phase=smoothstep(.45,1.,t)
		b.position.y=g.ground(b.position.x)
	if g.remaining<=.00001:
		alert(g)
		g.action("idle",0.)
		h.pose="idle"
		if sentry.rank:
			if sentry.armor<=0.:g.stagger(2.)
			else:g.enemy_state("wait",.59)
		else:g.next_wave()
		sentry=null
