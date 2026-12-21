extends RefCounted

const PAGES=["系统","地图","行囊","装备","武学"]
const TABS=[["暂停","设置","操作"],["山关","战绩"],["丹药","行囊"],["兵器","饰品"],["心法","绝学"]]
const ORDER=[0,1,3,4,2]
const CHARMS=["青玉扣","赤铜印","玄铁环"]
const EFFECTS=["内力每秒多恢复 4 点","精准闪避后恢复 8 点普通内力","格挡后滑距离减少 15 厘米"]
var settings_file="user://bloodshadow.cfg"
var display=preload("res://scripts/showcase.gd").new()
var focus={}
var charm=0
var transition=1.
var page=0
var tab=0
var row=0
var confirm=""
var axes={}
var suppress_lb=false
var note=""

func load_settings(g):
	g.arts.load_forge()
	var file=ConfigFile.new()
	if file.load(settings_file)!=OK:return
	g.no_shake=file.get_value("options","still",false)
	g.subtle=file.get_value("options","subtle",false)
	g.muted=file.get_value("options","mute",false)
	AudioServer.set_bus_mute(0,g.muted)
	if file.get_value("options","fullscreen",false) and DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func save_settings(g):
	var file=ConfigFile.new()
	var flags={"still":g.no_shake,"subtle":g.subtle,"mute":g.muted,"fullscreen":fullscreen()}
	for flag in flags:file.set_value("options",flag,flags[flag])
	if file.save(settings_file)!=OK:note="设置未能写入"

func remember():
	if confirm=="":focus[Vector2i(page,tab)]=row
	focus[page]=tab

func update(g,dt):
	transition=minf(1.,transition+dt*6.)
	if page==3:display.tick(g,dt,row if tab==0 else g.hero.style)
	else:display.hide()
	g.ui.queue_redraw()

func show_page(g,index):
	if g.paused:remember()
	g.paused=true
	g.arts.clear_chord()
	g.events.clear()
	page=posmod(index,PAGES.size())
	tab=focus.get(page,1 if page==0 else 0)
	select(g)

func select(g):
	note=""
	confirm=""
	transition=0.
	row=focus.get(Vector2i(page,tab),(g.hero.style if tab==0 else charm) if page==3 else (g.arts.talent if page==4 and tab==0 else 0))
	g.ui.queue_redraw()

func close(g):
	remember()
	display.hide()
	g.paused=false
	g.events.clear()
	g.ui.queue_redraw()

func handle(g,e):
	if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_LEFT_SHOULDER:
		suppress_lb=e.pressed and g.paused
	elif (e is InputEventKey or e is InputEventMouseButton) and e.is_action("guard"):
		suppress_lb=false
	if g.paused and page==3:
		if tab==0 and confirm=="" and e.is_action_pressed("heavy"):
			if g.arts.unlocked(row):
				note="此兵器已强化至上限"
			elif g.arts.forge(row):
				note=g.WEAPONS[row]+"  +%d"%g.arts.levels[row]
				if g.arts.unlocked(row):note+="    已解锁 · "+g.arts.NAMES[row][2]
				g.play("shift",-15)
			else:note="无法保存，本次强化未生效"
			g.ui.queue_redraw()
			return true
		if e is InputEventJoypadMotion and e.axis==JOY_AXIS_RIGHT_X:
			display.spin=e.axis_value if absf(e.axis_value)>.16 else 0.
			return true
		if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
			display.yaw+=e.relative.x*.012
			return true
		if (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_RIGHT_STICK) or (e is InputEventKey and e.keycode==KEY_V and e.pressed and not e.echo):
			display.zoom=not display.zoom
			return true
	var key=KEY_NONE
	if e is InputEventKey and e.pressed and not e.echo:key=KEY_TAB if e.keycode==KEY_M else e.keycode
	if e is InputEventJoypadButton and e.pressed:
		key={JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_BACK:KEY_TAB,JOY_BUTTON_A:KEY_ENTER,
			JOY_BUTTON_B:KEY_BACKSPACE,JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
			JOY_BUTTON_DPAD_UP:KEY_W,JOY_BUTTON_DPAD_DOWN:KEY_S,
			JOY_BUTTON_DPAD_LEFT:KEY_A,JOY_BUTTON_DPAD_RIGHT:KEY_D}.get(e.button_index,KEY_NONE)
		if not g.paused and e.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT] and Input.is_action_pressed("guard"):return true
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_LEFT_Y]:
		var axis=e.axis
		var value=e.axis_value
		var id=Vector2i(e.device,axis)
		if absf(value)<.27:axes.erase(id)
		if absf(value)>.58 and axes.get(id,0)!=signf(value):
			axes[id]=signf(value)
			if axis==JOY_AXIS_LEFT_Y:key=KEY_S if value>0. else KEY_W
			elif value>0.:
				if g.paused:key=KEY_A if axis==JOY_AXIS_TRIGGER_LEFT else KEY_D
				else:
					var other=JOY_AXIS_TRIGGER_RIGHT if axis==JOY_AXIS_TRIGGER_LEFT else JOY_AXIS_TRIGGER_LEFT
					if g.arts.pending>0. or axes.get(Vector2i(e.device,other),0)<=0:
						g.arts.trigger(g,"art1" if axis==JOY_AXIS_TRIGGER_LEFT else "skill","pad"+str(e.device))
	if not g.paused:
		if key in [KEY_ESCAPE,KEY_TAB] and g.ended=="":
			show_page(g,0 if key==KEY_ESCAPE else 1)
			return true
		return false
	if key==KEY_NONE:return true
	g.ui.queue_redraw()
	note=""
	if key in [KEY_ESCAPE,KEY_BACKSPACE,KEY_TAB]:
		if confirm!="":select(g)
		elif key==KEY_TAB and page!=1:show_page(g,1)
		else:close(g)
	elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
		row=posmod(row+(-1 if key in [KEY_W,KEY_UP] else 1),items(g).size())
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:choose(g)
	elif confirm=="":
		if key in [KEY_Q,KEY_E]:show_page(g,ORDER[posmod(ORDER.find(page)+(-1 if key==KEY_Q else 1),5)])
		if key in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
			remember()
			tab=posmod(tab+(-1 if key in [KEY_A,KEY_LEFT] else 1),TABS[page].size())
			select(g)
	return true

func items(g):
	if confirm!="":return ["取消",confirm]
	match page:
		0:return [["继续游戏","系统设置","重新开始","退出游戏"],["镜头震动","减弱闪光","静音","全屏"],["战斗","身法","潜行","行囊"]][tab]
		1:return ["当前关隘"] if tab==0 else ["战斗记录"]
		2:return ["回春丹     × %d"%g.supplies[0],"归元丹     × %d"%g.supplies[1]] if tab==0 else ["暗渠补给"]
		3:return g.WEAPONS if tab==0 else CHARMS
		_:return g.arts.TALENTS if tab==0 else g.arts.NAMES[g.hero.style]

func fullscreen():
	return DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN

func choose(g):
	if confirm!="":
		if row==0:select(g)
		elif confirm=="退出游戏":g.get_tree().quit()
		else:g.restart()
		return
	if page==0:
		if tab==0:
			match row:
				0:close(g)
				1:
					tab=1
					select(g)
				_:
					confirm=items(g)[row]
					row=0
		elif tab==1:
			match row:
				0:g.no_shake=not g.no_shake
				1:g.subtle=not g.subtle
				2:
					g.muted=not g.muted
					AudioServer.set_bus_mute(0,g.muted)
				3:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen() else DisplayServer.WINDOW_MODE_FULLSCREEN)
			save_settings(g)
	elif page==4 and tab==0:
		g.arts.talent=row
		note="已运转 · "+g.arts.TALENTS[row]
	elif page==3 or (page==2 and tab==0):
		if g.mode not in ["idle","block"] or g.climbing:
			note="请在收招后使用"
		elif page==3 and tab==1:
			charm=row
			note="已佩戴 · "+CHARMS[row]
		elif page==3:
			if row!=g.hero.style:g.arts.on_swap()
			g.hero.equip(row)
			g.combo=0
			g.play("shift",-11)
			note="已装备 · "+g.WEAPONS[row]
		elif g.supplies[row]==0:note="丹药已用尽"
		elif (g.hp if row==0 else g.energy)>=100:note="已满，无需服用"
		else:
			close(g)
			g.events["heal" if row==0 else "tonic"]=.15

func details(g):
	if confirm!="":return ["本次闯关进度将丢失。","确认后立即"+confirm+"。"]
	match page:
		0:
			if tab==0:return [["月夜雨急，前路尚远。","继续当前战斗。"],["调整画面、镜头与音量。"],["从烬雨关重新出发。"],["离开烬雨关，返回桌面。"]][row]
			if tab==1:return [["命中时镜头随刀势震动。"],["降低红蓝蓄力和命中闪光。"],["关闭全部游戏声音。"],["在窗口与全屏之间切换。"]][row]
			return [
				["X 轻击    Y 重击    B 处决或暗杀","RT 武技    LT 绝技    LT + RT 终极绝技","键鼠    左键 / F / E      Ctrl / Q / Ctrl + Q","在装备页按 Y 或 F 强化选中的兵器，+20 解锁该兵器的终极绝技。"],
				["LB 格挡    RB 闪避    A 跳跃","按住 LB，推方向按 B 优先瞬步。B 只在有目标时互动。","键鼠    右键 / Shift / 空格     瞬步用右键 + 方向 + E"],
				["按 LS 或 C 蹲下，再按一次起身。从背后轻步靠近。","看到白色圆标，按 B 或 E 暗杀。精英受重创，首领免疫。","击破精英架势后，靠近跪地目标按 B 或 E 处决。"],
				["十字键左右换武    R3 归元    回春丹在行囊使用","Menu 系统设置    View 地图与行囊","键鼠    1 换武    R 回春    T 归元    Esc 系统    M 地图"]
			][row]
		1:return ["第 %02d 关   ·   %s"%[g.wave+1,g.Encounters.TITLE[g.wave]],"已击败   %d / %d"%[g.squad.defeated,g.squad.total],"弹反   %d      鬼步   %d      处决   %d"%[g.parries,g.evades,g.executions]]
		2:
			if tab==1:return ["井口向下，沿暗渠寻找蓝灯。","补给已取" if not g.stage.stash.visible else "补给尚在"]
			return [["恢复 42 点生命。","行囊确认使用  /  R"],["补满内力，不回复精纯内力。","快捷使用    R3  /  T"]][row]
		3:
			if tab==0:return [["单刀轻进，回身挑起，直刺破阵。"],["双刀交错，可衔接空中三斩与坠击。"],["蓄势劈落，擅长破架与击退。"]][row]+["刀身长度    %.2f 米"%g.move.LENGTH[row],"已装备" if row==g.hero.style else "确认换武"]
			return ["RT        "+g.arts.NAMES[row][0],"LT        "+g.arts.NAMES[row][1],"LT + RT    "+g.arts.NAMES[row][2]]
		_:
			if tab==0:return [g.arts.NOTES[row],"当前心法    "+g.arts.TALENTS[g.arts.talent],"三选一，确认切换心法。"]
			var forms=[
				["突进一刀，抢占身位。","三刀连进，收势直刺。","起刀逼近，重斩收势。"],
				["交错进刀，贴身抢攻。","斜挑接横斩，两刀追身。","四刀连环，旋身斩出最后一击。"],
				["肩胯前送，重刀压阵。","蓄力劈落，一刀重创架势。","挑起、转体、下劈，三刀逐浪。"]
			]
			var style=g.hero.style
			var cost="消耗 25 内力" if row==0 else "消耗 %d 格精纯内力"%row
			if row==1:cost+="    无需强化"
			if row==2:cost+="    "+forge_status(g,style)
			var tip="每格 100 点，最多三格。绝技命中不会积攒精纯内力。"
			if row==2 and not g.arts.unlocked(style):tip="在装备页选中这把兵器，按 Y 或 F 强化。"
			return [g.WEAPONS[style]+"  +%d    "%g.arts.levels[style]+["RT / Ctrl","LT / Q","LT + RT / Ctrl + Q"][row],cost,forms[style][row],tip]

func forge_status(g,style):
	return "终极绝技已解锁" if g.arts.unlocked(style) else "强化至 +%d 解锁终极绝技"%g.arts.MAX_LEVEL

func draw(u,g):
	var gold=u.GOLD
	var paper=u.CREAM
	var ink=Color("0a1019")
	var dim=Color("9da7ab")
	var line=Color(.86,.71,.45,.45)
	var pad=g.pad
	u.draw_rect(Rect2(0,0,1600,900),Color(.009,.017,.032,.77))
	u.draw_rect(Rect2(0,0,1600,157),Color(ink,.87))
	u.draw_rect(Rect2(95,63,48,48),Color("912e23"))
	u.txt("刹",119,100,34,paper,true)
	u.txt("血影狂刀",168,104,39,paper)
	u.txt("LB" if pad else "Q",507,97,22,gold,true,u.sans)
	for slot in ORDER.size():
		var i=ORDER[slot]
		var x=626+slot*172
		u.txt(PAGES[i],x,102,34,gold if page==i else dim,true)
		if page==i:
			u.draw_line(Vector2(x-66,132),Vector2(x+66,132),gold,2.)
			u.diamond(x,132,6,gold)
	u.txt("RB" if pad else "E",1436,97,22,gold,true,u.sans)
	u.draw_set_transform(Vector2(0.,22.*pow(1.-transition,3.)))
	u.txt("LT" if pad else "A",133,224,22,gold,true,u.sans)
	for i in TABS[page].size():
		u.txt(TABS[page][i],254+i*149,225,30,paper if tab==i else dim,true)
		if tab==i:u.diamond(254+i*149,248,5,gold)
	u.txt("RT" if pad else "D",258+TABS[page].size()*149,224,22,gold,true,u.sans)
	u.txt("影 刹     /     "+g.WEAPONS[g.hero.style],1282,223,24,gold)
	u.draw_line(Vector2(100,271),Vector2(1500,271),line,1.)
	if page==3:
		draw_gear(u,g)
		footer(u,g)
		return
	u.draw_rect(Rect2(100,305,433,438),Color(ink,.76))
	u.draw_rect(Rect2(566,305,934,438),Color(ink,.59))
	var list=items(g)
	for i in list.size():
		var y=394+86*i
		if row==i:
			u.draw_rect(Rect2(102,y-48,430,69),Color(.49,.127,.077,.64))
			u.draw_rect(Rect2(101,y-48,4,69),gold)
			u.diamond(151,y-12,7,gold)
		u.txt(list[i],188,y,32,paper if i==row else dim)
		if page==4 and tab==1 and i==2:
			var ready=g.arts.unlocked(g.hero.style)
			u.txt("已解锁" if ready else "未解锁",446,y,21,gold if ready else dim,true,u.sans)
		if page==0 and tab==1:
			u.txt("开" if [not g.no_shake,g.subtle,g.muted,fullscreen()][i] else "关",454,y,27,gold)
	u.txt(list[row] if confirm=="" else confirm,635,406,46,gold)
	u.draw_line(Vector2(636,435),Vector2(1428,435),line,1.)
	var lines=details(g)
	var spacing=46 if lines.size()>3 else 54
	for i in lines.size():u.txt(lines[i],636,498+spacing*i,24,paper,false,u.sans)
	if page==1 and tab==0:
		for i in 11:
			var x=650+75*i
			var y=697-5*i
			if i!=0:u.draw_line(Vector2(x-75,y+5),Vector2(x,y),line,2.)
			u.diamond(x,y,12 if i==g.wave else 7,gold if i<=g.wave else dim)
			if i==g.wave:u.diamond(x,y,7,u.FIRE)
	elif page==4 and tab==0:
		for i in 3:
			var x=703+208*i
			if i>0:u.draw_line(Vector2(x-208,677),Vector2(x,677),line,2.)
			u.diamond(x,677,27,gold if i==g.arts.talent else dim)
			u.diamond(x,677,24,u.FIRE if i==g.arts.talent else ink)
			u.txt(g.arts.TALENTS[i][0],x,686,26,paper,true)
	else:
		u.txt("生命  %d       内力  %d       精纯内力  %d / %d"%[g.hp,int(g.energy),g.arts.pure,g.arts.CAP],638,690,23,gold)
	footer(u,g)

func footer(u,g):
	var gold=u.GOLD
	var paper=u.CREAM
	var line=Color(.86,.71,.45,.45)
	var pad=g.pad
	u.draw_set_transform(Vector2.ZERO)
	u.draw_line(Vector2(100,790),Vector2(1500,790),line,1.)
	u.txt(note if note!="" else "烬雨关    /    "+g.Encounters.TITLE[g.wave],108,848,25,gold)
	if page==3 and tab==0:
		u.txt("已达上限" if g.arts.unlocked(row) else ("Y  强化一级" if pad else "F  强化一级"),670,848,22,gold,true,u.sans)
	u.txt("十字键上下  选择       A  确认       B  返回" if pad else "W / S  选择       Enter  确认       Esc  返回",1133,848,22,paper,true,u.sans)

func draw_gear(u,g):
	var gold=u.GOLD
	var paper=u.CREAM
	var ink=Color("0d141d")
	var muted=Color("c3b49e")
	var line=Color(.85,.68,.46,.44)
	var style=row if tab==0 else g.hero.style
	var accessory=row if tab==1 else charm
	u.draw_rect(Rect2(92,301,357,451),Color(ink,.84))
	u.draw_rect(Rect2(1065,301,439,451),Color(ink,.89))
	for section in 2:
		var base=340+222*section
		var selected=g.hero.style if section==0 else charm
		u.txt("随身兵器" if section==0 else "护身饰品",121,base,23,gold)
		for i in 3:
			var y=base+51+51*i
			var active=tab==section and row==i
			if active:
				u.draw_rect(Rect2(104,y-34,334,45),Color("782b1c"))
				u.draw_rect(Rect2(104,y-34,3,45),gold)
			u.diamond(141,y-9,13,gold if active or selected==i else muted)
			u.diamond(141,y-9,10,ink)
			if section==0:
				for j in (2 if i==1 else 1):
					u.draw_line(Vector2(136+j*5,y-4),Vector2(144+j*5,y-15),gold,3. if i==2 else 1.4,true)
			else:u.draw_circle(Vector2(141,y-9),6,[g.JADE,u.FIRE,muted][i])
			u.txt((g.WEAPONS if section==0 else CHARMS)[i],174,y,24,paper if active else muted)
			if section==0:u.txt("+%d"%g.arts.levels[i],313,y,20,gold if g.arts.unlocked(i) or active else muted,true,u.sans)
			if selected==i:u.txt("已装",373,y,17,gold)
	var center=Vector2(755,503)
	for i in 30:
		u.draw_circle(center,251-7*i,Color(.42,.47,.52,.028))
	for i in 56:
		var a=.11*i
		u.draw_arc(center,195+sin(i*8.)*4.,a,a+.15,12,Color(.87,.73,.49,.14+.16*sin(i*.4)),2.+fmod(i*3.13,6.),true)
	u.draw_arc(center,209.,-.2,5.4,128,line,1.,true)
	if display.view:u.draw_texture_rect(display.view.get_texture(),Rect2(483,232,544,544),false)
	u.txt("右摇杆 旋转     R3 切换展示" if g.pad else "J / L 旋转     V 切换展示",755,759,20,gold,true,u.sans)
	u.txt(g.WEAPONS[style],1096,365,41,gold)
	u.txt("+%d"%g.arts.levels[style],1294,364,28,gold,false,u.sans)
	u.txt(["单刀","双刀","重刃"][style],1405,362,22,muted)
	u.draw_line(Vector2(1095,389),Vector2(1470,389),line,1.)
	var hits=g.move.BOOK[style]
	u.txt("轻斩  %d     重击  %d     刃长  %.2f m"%[g.move.rows.L1[6] if style==1 else hits[0][4],g.move.rows.H1[6] if style==1 else hits[3][4],g.move.LENGTH[style]],1095,431,21,paper)
	u.txt("连招",1096,485,23,gold)
	u.txt("轻 · 重 · 轻 · 重" if style==1 else "轻 · 轻 · 轻 · 重",1228,485,22,paper)
	for j in 3:
		var y=535+44*j
		var locked=j==2 and not g.arts.unlocked(style)
		u.txt(["武技","普通绝技","终极绝技"][j],1096,y,23,muted if locked else gold)
		u.txt(g.arts.NAMES[style][j],1228,y,23,muted if locked else paper)
		u.txt((["RT","LT","LT + RT"] if g.pad else ["Ctrl","Q","Ctrl + Q"])[j],1426,y,17,muted,true,u.sans)
	u.draw_line(Vector2(1095,651),Vector2(1470,651),line,1.)
	if tab==1:
		u.txt(CHARMS[accessory],1096,691,24,gold)
		u.txt(EFFECTS[accessory],1096,728,19,paper,false,u.sans)
	else:
		var level=g.arts.levels[style]
		u.txt(forge_status(g,style),1096,687,21,gold,false,u.sans)
		u.txt("%d / %d"%[level,g.arts.MAX_LEVEL],1432,687,20,paper,true,u.sans)
		for i in g.arts.MAX_LEVEL:
			u.draw_rect(Rect2(1097+18.6*i,710,15.,7.),gold if i<level else Color("434653"))
