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
	hint=""
	hold=0
	damage=0
	flare=0
	digits.clear()
	queue_redraw()

func tick(dt):
	hold-=dt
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

func _draw():
	if not game or not game.foe:return
	var g=game
	var e=g.foe
	var pad=g.pad
	var all=Rect2(0,0,1600,900)
	if flare>0:draw_rect(all,Color(flash,flare))
	if damage>0:draw_rect(all,Color(.64,.015,.01,.23*damage))
	if g.mode=="cinema":
		var t=g.duration-g.remaining
		var h=92.*smoothstep(0,.31,t)*(1.-smoothstep(2.5,3.02,t))
		draw_rect(Rect2(0,0,1600,h),Color.BLACK)
		draw_rect(Rect2(0,900-h,1600,h),Color.BLACK)
		if t>1.55 and t<2.725:
			var a=smoothstep(1.55,1.79,t)*(1.-smoothstep(2.31,2.725,t))
			var edge=156 if g.end_side>0 else 1444
			var name=["断雨","双绝","摧山"][g.hero.style]
			draw_rect(Rect2(edge-24,302,48,39),Color(.47,.044,.027,.9*a))
			txt("影刹",edge,329,22,Color(CREAM,a),true)
			txt(name[0],edge,425,77,Color(CREAM,a),true)
			txt(name[1],edge,505,77,Color(CREAM,a),true)
			draw_line(Vector2(edge,542),Vector2(edge,588),Color(GOLD,a),1.5,true)
		if g.paused:txt("暂  停",800,79,32,CREAM,true)
		return
	draw_texture_rect(shade,Rect2(0,0,1600,185),false)
	draw_set_transform(Vector2(1600,900),PI)
	draw_texture_rect(shade,Rect2(0,0,1600,152),false)
	draw_set_transform(Vector2.ZERO)
	diamond(79,77,44,GOLD)
	diamond(79,77,41,DARK)
	diamond(79,77,35,Color("86241c"))
	txt("刹",79,92,44,CREAM,true)
	txt("影 刹",135,56,31)
	txt(g.WEAPONS[g.hero.style],252,54,21,GOLD,false,sans)
	bar(136,71,329,15,g.hp/100.,FIRE)
	bar(132,96,247,6,g.energy/100.,Color("66cfcb"))
	txt("烬 雨 关",1456,59,33,CREAM,true)
	for i in 3:diamond(1425+i*32,85,7,GOLD if i<=g.wave else Color(.45,.45,.46,.63))
	txt(["雾港栈桥","炉前石阶","天井悬台"][g.wave],1456,123,18,GOLD,true,sans)
	if g.active and g.distance()<5.9 and e.hp>0 and not g.climbing and (g.wave!=2 or g.upper):
		var p=screen(e.body.position+Vector3.UP*(2.29*e.body.scale.x))
		p.x=clampf(p.x,160,1440)
		p.y=maxf(p.y,166)
		txt(g.NAMES[g.wave],p.x,p.y-15,24,CREAM,true)
		bar(p.x-95,p.y,190,8,float(e.hp)/e.max,FIRE)
		bar(p.x-96,p.y+15,185,4,e.armor/100.,GOLD)
		if g.ready_kill():
			txt(("B  处决" if pad else "F  处决") if g.close_kill() else "靠近处决",p.x,p.y-62,36,GOLD,true)
		elif e.state=="wind" and e.type!="plain":
			var blue=e.type=="blue"
			var ink=g.BLUE if blue else g.RED
			var key=("LB" if pad else "右键") if blue else ("RB" if pad else "Shift")
			var at=screen(e.body.position+Vector3.UP*1.53)
			var r=49+69*e.t/e.span
			draw_circle(at,48,Color(.014,.024,.03,.67))
			draw_arc(at,r,0,TAU,64,ink,4,true)
			draw_arc(at,49,0,TAU,64,Color(ink,.68),2,true)
			txt("反" if blue else "闪",at.x,at.y+18,57,ink,true)
			txt(key,p.x,p.y-59,30,ink,true,sans)
		elif e.state=="deflect":
			txt("Y  破招" if pad else "F  破招",p.x,p.y-59,27,GOLD,true)
		elif e.state=="stun":
			txt("破 势",p.x,p.y-58,28,GOLD,true)
	if g.chain>=2 and g.chain_time>0:
		txt("%02d" % g.chain,104,384,62,GOLD,true)
		txt("连 斩",103,421,25,CREAM,true)
	for d in digits:txt(d.value,d.at.x,d.at.y,36,Color(CREAM,minf(d.t*4,1)),true)
	if hold>0:txt(hint,800,158,53,Color(hue,minf(1,hold*3)),true)
	if not g.active:
		txt("血 影 狂 刀",700,89,55,CREAM,true)
		txt("烬  雨  关    ·    试  刀",700,127,21,GOLD,true)
		txt("左摇杆移动，向右迎战" if pad else "按  D  向右迎战",800,743,31,CREAM,true)
	elif g.wave==2 and not g.upper:
		txt(("左摇杆向上" if pad else "按住 W") + "  攀上木梯",800,759,28,GOLD,true)
	elif g.wave==1 and g.hero.position.x<8:
		txt("向右登上石阶",800,755,26,GOLD,true)
	var keys="X 轻击    Y 重击    LB 格挡    RB 闪避    A 跳跃    十字键左右 换武    B 处决" if pad else "左键 轻击    F 重击    右键 格挡    Shift 闪避    空格 跳跃    滚轮 换武    F 处决"
	if not g.active or g.paused:txt(keys,800,861,21,CREAM,true,sans)
	if not g.active or g.wave==0 or g.paused:
		txt("蓝光 · 弹反",672,820,24,g.BLUE,true)
		txt("红光 · 闪避",928,820,24,Color("ff7663"),true)
		diamond(800,811,5,GOLD)
	txt("Start 暂停" if pad else "Esc 暂停",1432,859,17,GOLD,false,sans)
	if g.paused or g.ended!="":
		draw_rect(all,Color(.005,.011,.023,.77))
		var title="暂  停" if g.paused else ("关  门  已  破" if g.ended=="胜" else "折  戟")
		txt(title,800,336,72,CREAM,true)
		txt("弹反  %d      鬼步  %d      处决  %d" % [g.parries,g.evades,g.executions],800,424,29,GOLD,true)
		txt("蓝光收圈时按格挡，红光收圈时按闪避。破势后连续进攻。",800,509,23,CREAM,true,sans)
		txt(("Start 继续    Back 重试" if pad else "Esc 继续    R 重试    F11 全屏") if g.paused else ("A 再战" if pad else "空格  再战"),800,613,31,GOLD,true)
