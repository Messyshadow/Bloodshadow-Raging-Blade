extends Node2D

const CREAM=Color("f9ecd1")
const GOLD=Color("e6bc78")
const DARK=Color(.018,.025,.038,.84)
const FIRE=Color("dd3e28")
var game
var brush=SystemFont.new()
var sans=SystemFont.new()
var hint=""
var hold=0.
var hue=GOLD
var damage=0.
var flash=GOLD
var flare=0.
var full_cell=-1
var qi_glint=0.
var digits=[]
var shade=GradientTexture2D.new()

func _ready():
	brush.font_names=PackedStringArray(["KaiTi","Microsoft YaHei"])
	sans.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color(0,.009,.023,.79),Color(0,.006,.014,0)])
	shade.fill_from=Vector2.ZERO
	shade.fill_to=Vector2.DOWN

func reset():
	qi_glint=0.
	full_cell=-1
	hint=""
	hold=0
	damage=0
	flare=0
	digits.clear()
	queue_redraw()

func tick(dt):
	hold-=dt
	qi_glint=maxf(0.,qi_glint-dt)
	damage=maxf(0,damage-dt)
	flare=move_toward(flare,0,dt*.92)
	for d in digits:
		d.t-=dt
		d.at.y-=dt*82.
	digits=digits.filter(func(d):return d.t>0)
	queue_redraw()

func number(at,value):
	digits.append({"at":screen(at)+Vector2(randf_range(-42,42),-73),"value":str(value),"t":.57})

func announce(words,color):
	hint=words
	hue=color
	hold=.89

func screen(at):
	return game.cam.unproject_position(at)*Vector2(1600,900)/get_viewport_rect().size

func txt(text,x,y,size=24,color=CREAM,center=false,font=brush):
	var p=Vector2(x,y)
	if center:p.x-=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(.014,.013,.018,color.a*.82))
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func bar(x,y,w,h,f,col):
	var tilt=Vector2(7,0)
	var a=Vector2(x,y)
	var b=a+Vector2(w,0)
	var c=Vector2(0,h)-tilt
	draw_colored_polygon([a,b,b+c,a+c],DARK)
	draw_line(a-Vector2.UP*(h+2)-tilt,b-Vector2.UP*(h+2)-tilt,Color(.89,.7,.44,.63),1.2,true)
	if f<=0:return
	b=a+Vector2(w*minf(1,f),0)
	draw_colored_polygon([a,b,b+c,a+c],col)
	draw_line(a,b,col.lightened(.51),1.88,true)

func diamond(x,y,r,c):
	draw_colored_polygon([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)],c)

func map_point(x,y):
	return Vector2(1269.+(x+7.)*1.857,97.-y*4.61)

func qi_cells(g):
	for i in 3:
		var x=145.+i*38.
		var y=117.
		var level=clampf((g.arts.pure-i*100)/100.,0.,1.)
		var glint=qi_glint/.33 if i==full_cell else 0.
		if glint>0.:diamond(x,y,16.+(1.-glint)*7.,Color(1.,.83,.39,glint*.43))
		diamond(x,y,15.,GOLD if level>=1. else Color("9e8156"))
		diamond(x,y,13.,DARK)
		if level>0.:
			var r=11.
			var v=1.-2.*level
			var l=Vector2(x-r*(1.-absf(v)),y+r*v)
			var right=Vector2(2.*x-l.x,l.y)
			var poly=PackedVector2Array([Vector2(x,y+r)])
			if level>.5:poly.append(Vector2(x-r,y))
			poly.append(l)
			if level<1.:poly.append(right)
			if level>.5:poly.append(Vector2(x+r,y))
			draw_colored_polygon(poly,GOLD.lerp(CREAM,glint))
	txt("%d / 300"%g.arts.pure,249,123,17,GOLD,false,sans)

func minimap(g):
	var rooms=[[-7,0,5,0],[5,0,9,2],[9,2,18.47,2],[18.47,2,19.35,5.4],[19.35,5.4,35.,5.4],[35.,5.4,39.,7.4],[39.,7.4,50.5,7.4],[50.5,7.4,62.3,7.4],[62.3,7.4,75.,7.4],[75.,7.4,79.,9.4],[79.,9.4,92.4,9.4],[92.4,9.4,107.,9.4],[107.,9.4,111.,11.4],[111.,11.4,123.4,11.4],[123.4,11.4,139.,11.4],[139.,11.4,143.,13.4],[143.,13.4,152.45,13.4]]
	if g.secret_seen:rooms.append_array([[2.9,0,2.9,-5.35],[2.9,-5.35,10.7,-5.35],[10.7,-5.35,10.7,2]])
	for r in rooms:
		var a=map_point(r[0],r[1])
		var b=map_point(r[2],r[3])
		var d=Vector2(0.,6.) if absf(b.x-a.x)>3. else Vector2(2.5,0.)
		var v=PackedVector2Array([a-d,b-d,b+d,a+d,a-d])
		draw_colored_polygon(v,Color(.019,.02,.029,.69))
		var reached=g.explored>=r[0] or r[1]<0.
		if reached:draw_colored_polygon(v,Color(.66,.62,.51,.31))
		draw_polyline(v,Color(GOLD,.91 if reached else .42),1.4,true)
	var p=map_point(g.hero.position.x,g.hero.position.y)
	draw_circle(p,8.,Color(1.,.63,.24,.28))
	draw_circle(p,4.7,GOLD)
	draw_circle(p,3.1,CREAM)

func slots(g):
	for i in 2:
		var x=78+i*81
		var y=795
		diamond(x,y,43,GOLD)
		diamond(x,y,41,Color("151419"))
		var c=Color("d38645") if i==0 else Color("80b7ac")
		if g.supplies[i]==0:c=Color("4e504e")
		for j in 2:
			var p=Vector2(x,y+7-16*j)
			var r=13-4*j
			draw_circle(p,r,Color("413431"))
			draw_circle(p,r-1,c.darkened(.29))
			draw_circle(p+Vector2(-2,-2),r*.67,c)
			draw_circle(p+Vector2(-4,-4),r*.24,CREAM)
		draw_rect(Rect2(x-4,y-23,8,7),GOLD)
		draw_line(Vector2(x-9,y-3),Vector2(x+10,y-3),FIRE,3,true)
		txt(str(g.supplies[i]),x+16,y+24,17,CREAM,true,sans)
		txt((["行囊","R3"] if g.pad else ["R","T"])[i],x,y+59,16,GOLD,true,sans)

func crest():
	var p=Vector2(79,74)
	draw_circle(p,47,Color(.025,.027,.035,.93))
	for j in 4:
		draw_arc(p,44+j*1.8,j*1.41,3.21+j*1.41,34,Color(GOLD,.88-j*.18),1.5,true)
	# Brush strokes in the shape of a traveller beneath his hat.
	draw_colored_polygon([p+Vector2(-31,-3),p+Vector2(-4,-22),p+Vector2(31,-6),p+Vector2(4,-7)],CREAM)
	draw_line(p+Vector2(-25,1),p+Vector2(22,-4),GOLD,2,true)
	draw_colored_polygon([p+Vector2(-10,4),p+Vector2(12,-1),p+Vector2(4,9),p+Vector2(24,24),p+Vector2(-23,19),p+Vector2(-5,11)],CREAM)
	draw_line(p+Vector2(8,7),p+Vector2(-29,13),FIRE,4,true)

func interaction_prompt(p,pad,action_label):
	var button=p+Vector2(0,-83)
	draw_circle(button,31,Color(.02,.02,.025,.7),true,-1.,true)
	draw_circle(button,28,Color.WHITE,true,-1.,true)
	var label="B" if pad else "E"
	var width=sans.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,34).x
	var pos=button+Vector2(-width*.5,12)
	draw_string_outline(sans,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,34,3,Color.BLACK)
	draw_string(sans,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,34,Color.BLACK)
	txt(action_label,button.x+72,button.y+8,23,CREAM,true)

func _draw():
	if not game or not game.foe:return
	var g=game
	var e=g.foe
	var pad=g.pad
	if g.paused:
		g.book.draw(self,g)
		return
	var all=Rect2(0,0,1600,900)
	if flare>0:draw_rect(all,Color(flash,flare))
	if damage>0:draw_rect(all,Color(.64,.015,.01,.23*damage))
	if g.mode in ["cinema","ambush"]:
		var t=(g.duration-g.remaining)*3.04/g.duration
		var h=92.*smoothstep(0,.31,t)*(1.-smoothstep(2.5,3.02,t))
		draw_rect(Rect2(0,0,1600,h),Color.BLACK)
		draw_rect(Rect2(0,900-h,1600,h),Color.BLACK)
		if g.mode=="ambush":return
		if t>1.55 and t<2.725:
			var a=smoothstep(1.55,1.79,t)*(1.-smoothstep(2.31,2.725,t))
			var edge=156 if g.end_side>0 else 1444
			var name=["断雨","双绝","摧山"][g.hero.style]
			draw_rect(Rect2(edge-24,302,48,39),Color(.47,.044,.027,.9*a))
			txt("影刹",edge,329,22,Color(CREAM,a),true)
			txt(name[0],edge,425,77,Color(CREAM,a),true)
			txt(name[1],edge,505,77,Color(CREAM,a),true)
			draw_line(Vector2(edge,542),Vector2(edge,588),Color(GOLD,a),1.5,true)
		return
	draw_texture_rect(shade,Rect2(0,0,1600,185),false)
	draw_set_transform(Vector2(1600,900),PI)
	draw_texture_rect(shade,Rect2(0,0,1600,152),false)
	draw_set_transform(Vector2.ZERO)
	crest()
	txt("影 刹",136,45,26)
	txt(g.WEAPONS[g.hero.style]+"  +%d"%g.arts.levels[g.hero.style],226,44,18,GOLD,false,sans)
	bar(133,59,329,12,g.hp/100.,Color("b13623"))
	bar(132,83,247,9,g.energy/100.,Color("439385"))
	qi_cells(g)
	if g.hero.crouching:txt("潜 行",177,149,23,g.JADE,true)
	minimap(g)
	slots(g)
	var focus=g.execution_target()
	var ghost_step=g.mode=="dodge" and g.slide.perfect
	if g.active and not ghost_step and not g.below and g.mode not in ["counter","brace"] and g.distance()<5.9 and e.hp>0 and not g.climbing and (g.wave!=2 or g.upper):
		var p=screen(e.body.position+Vector3.UP*(2.29*e.body.scale.x))
		# Leave the space between both fighters clear during a launcher.
		if e.state!="wind":
			var reach=smoothstep(.23,1.51,g.flight.camera_lift)*(1.-smoothstep(1.75,3.2,g.distance()))
			p.x+=g.direction()*167.*reach
		p.x=clampf(p.x,160,1440)
		p.y=maxf(p.y,166)
		txt(e.title,p.x,p.y-15,24,CREAM,true)
		bar(p.x-95,p.y,190,8,float(e.hp)/(100 if g.training else e.max),FIRE)
		bar(p.x-96,p.y+15,185,5,e.armor/e.limit,GOLD)
		if e.rank and e.skill>=0 and e.state in ["wind","strike"]:
			txt(g.Elite.Titles[e.skill]+("  ·  霸体" if g.Elite.armored(e) else ""),p.x,p.y+51,22,GOLD,true)
		if not e.aware and e.notice>0.:bar(p.x-66,p.y+30,132,4,e.notice,FIRE)
		if g.stealth.target(g) or focus==e:
			interaction_prompt(p,pad,("偷袭" if e.rank else "暗杀") if g.stealth.target(g) else "处决")
		elif g.ready_kill() and focus==null:txt("靠近处决",p.x,p.y-62,31,GOLD,true)
		elif e.state=="wind" and e.type!="plain":
			var blue=e.type=="blue"
			var ink=g.BLUE if blue else g.RED
			var key=("LB" if pad else "右键") if blue else ("RB" if pad else "Shift")
			var at=p+Vector2(0,-109)
			at.y=maxf(88,at.y)
			var point=e.body.swords[0].to_global(Vector3(1.07,.09,0.))
			var center=screen(point)
			var radius=48.+22.*e.t/e.span
			if blue:draw_arc(center,radius,0,TAU,64,Color(ink,.86),2.6,true)
			else:
				var tri=PackedVector2Array()
				for n in 4:tri.append(center+Vector2.UP.rotated(n*TAU/3.)*radius)
				draw_polyline(tri,Color(ink,.92),3.,true)
			var r=38+47*e.t/e.span
			draw_circle(at,37,Color(.014,.024,.03,.67))
			draw_arc(at,r,0,TAU,64,ink,4,true)
			draw_arc(at,38,0,TAU,64,Color(ink,.68),2,true)
			txt("反" if blue else "闪",at.x,at.y+14,43,ink,true)
			txt(key,at.x+96 if at.x<1320 else at.x-96,at.y+9,25,ink,true,sans)
		elif e.state=="deflect":
			txt("Y  破招" if pad else "F  破招",p.x,p.y-59,27,GOLD,true)
		elif e.state=="stun":
			txt("破 势" if e.armor<=0. else "失 衡",p.x,p.y-58,28,GOLD,true)
	if not g.training and g.squad.deployed and not g.below and not g.climbing and not ghost_step:
		for other in g.squad.active:
			if other==e or other.hp<=0 or not other.body.visible:continue
			var tag=screen(other.body.position+Vector3.UP*other.body.scale.x*2.08)
			if tag.x<55. or tag.x>1545.:continue
			tag.y=maxf(152.,tag.y)
			bar(tag.x-52.,tag.y,104.,5.,float(other.hp)/other.max,Color("bb7659"))
			if other.rank:bar(tag.x-52.,tag.y+10.,104.,3.,other.armor/other.limit,GOLD)
			if other==focus:interaction_prompt(tag+Vector2.DOWN*14.,pad,"处决")
			elif other.state=="stun":txt("破势" if other.armor<=0. else "失衡",tag.x,tag.y-15.,21,GOLD,true)
	if g.chain>=2 and g.chain_time>0:
		txt("%02d" % g.chain,104,384,62,GOLD,true)
		txt("连 斩",103,421,25,CREAM,true)
	for d in digits:txt(d.value,d.at.x,d.at.y,36,Color(CREAM,minf(d.t*4,1)),true)
	if hold>0:txt(hint,675 if hint=="鬼 步" else 800,142,39,Color(hue,minf(1,hold*3)),true)
	if not g.active:
		txt("血 影 狂 刀",700,89,55,CREAM,true)
		txt("烬  雨  关    ·    试  刀",700,127,21,GOLD,true)
		txt("左摇杆移动，向右迎战" if pad else "按  D  向右迎战",800,743,31,CREAM,true)
	elif g.below:
		txt("暗 渠   ·   井口向上返回" if pad else "暗 渠   ·   井口按 W 返回",800,808,24,GOLD,true)
	elif g.hatch()!=0 and g.distance()>3.:
		txt("向下进入密道" if pad else "按 S 进入密道",800,773,26,GOLD,true)
	elif g.wave==2 and not g.upper:
		txt(("左摇杆向上" if pad else "按住 W") + "  攀上木梯",800,759,28,GOLD,true)
	elif g.wave==1 and g.hero.position.x<8:
		txt("向右登上石阶",800,755,26,GOLD,true)
	var keys="X 轻击    Y 重击    LB 格挡    RB 闪避    A 跳跃    十字键左右 换武    LS 潜行    B 互动" if pad else "左键 轻击    F 重击    右键 格挡    Shift 闪避    空格 跳跃    1 换武    C 潜行    E 互动"
	if not g.active:txt(keys,800,861,21,CREAM,true,sans)
	if not g.active:
		txt("蓝光 · 弹反",672,820,24,g.BLUE,true)
		txt("红光 · 闪避",928,820,24,Color("ff7663"),true)
		diamond(800,811,5,GOLD)
	if not g.active:txt("Menu / View" if pad else "Esc / M",1415,859,17,GOLD,false,sans)
	if g.training or g.stepping or g.debug_shapes:
		draw_rect(Rect2(244,773,1112,112),DARK)
		var label="训练 · "+str(g.drill) if g.training else "演武"
		txt("%s   %s  F%d    敌 %s  F%d    HP %d    命中 %d    缓存 %s    停 %d" % [label,g.move.name if g.mode=="slash" else g.mode,1+floori((g.duration-g.remaining)*60.+.001),e.type,roundi(g.attack_tick),e.hp,g.hit_count,g.buffered,ceili(g.freeze*60)],800,811,20,CREAM,true,sans)
		txt("F1 木桩   F2 普通   F3 蓝   F4 红   F5 重置   F6 定格   F7 单帧   F8 旧反击   F9 判定   F12 返回",800,852,19,GOLD,true,sans)
		if g.debug_shapes:
			for actor in [g.hero,e.body]:
				var a=screen(actor.position+Vector3.UP*.45)
				var b=screen(actor.position+Vector3.UP*1.68*actor.scale.y)
				draw_line(a,b,Color(.2,.86,1.,.19),113.*actor.scale.x,true)
				for sword in actor.swords:
					if sword.visible:draw_line(screen(sword.global_position),screen(sword.to_global(Vector3(1.35 if actor.guard else g.move.LENGTH[actor.style],.12,0))),GOLD,3,true)
	if g.ended!="":
		draw_rect(all,Color(.005,.011,.023,.77))
		var title=("关  门  已  破" if g.ended=="胜" else "折  戟")
		txt(title,800,336,72,CREAM,true)
		txt("弹反  %d      鬼步  %d      处决  %d" % [g.parries,g.evades,g.executions],800,424,29,GOLD,true)
		txt("蓝光亮起后，松开再按格挡可弹反。红光收圈时闪避。",800,509,23,CREAM,true,sans)
		txt(("A 再战" if pad else "空格  再战"),800,613,31,GOLD,true)
