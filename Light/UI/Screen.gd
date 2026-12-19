extends Control
signal picked(id)
const INK="172644"
const PAPER="fff2d6"
const GOLD="ffdb91"
const WHITE="fff9ed"
const BLUE="172644ea"
var regular=preload("res://Assets/Fonts/noto.ttf")
const TITLES = {
	"zh": preload("res://Assets/Textures/title_zh.svg"),
	"en": preload("res://Assets/Textures/title_en.svg")
}
var serif=SystemFont.new()
var width=1366.0
var height=768.0
var stick
var mirror_x=0.
var edit_status
var preview_area
signal tuned(key,value)
signal turned(distance)
const Look=preload("res://Characters/Look.gd")
var knob
var hint
var tea_mark
var goal
var tip
var message
var task
var weather
var road_button
var run_button
var jump_button
var muted=false
var resume=false
var auto_walk=false

# Translate authored copy only. Player names and formatted text must stay literal.
func t(source: String) -> String:
	return TranslationServer.translate(source)

func localized_texture(variants: Dictionary) -> Texture2D:
	return variants.get(TranslationServer.get_locale(), variants.zh)

func _ready():
	auto_translate_mode=AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE

	serif.font_names=PackedStringArray(["SimSun","Songti SC","Noto Serif CJK SC"])
	get_viewport().size_changed.connect(adapt)
	adapt()

func adapt():
	width=maxf(1366,size.x)
	height=maxf(768,size.y)

func clear():
	for child in get_children():
		remove_child(child)
		child.queue_free()
	preview_area=null
	edit_status=null
	tea_mark=null
	stick=null
	knob=null
	goal=null
	hint=null
	task=null
	message=null
	tip=null
	weather=null
	adapt()

func style(col,border="00000000",radius=22):
	var st=StyleBoxFlat.new()
	st.bg_color=Color(col)
	st.border_color=Color(border)
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.anti_aliasing=true
	st.anti_aliasing_size=1.5
	return st

func place(n,x,y,w,h):
	add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.mouse_filter=MOUSE_FILTER_IGNORE
	return n

func panel(x,y,w,h,bg=BLUE,bd="ebebff54",r=22):
	var n=Panel.new()
	n.add_theme_stylebox_override("panel",style(bg,bd,r))
	return place(n,x,y,w,h)

func fade(left,solid,amount=.62):
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color(solid),Color("10153300")])
	var tex=GradientTexture2D.new()
	tex.gradient=gradient
	tex.fill_from=Vector2.ZERO if left else Vector2(0,1)
	tex.fill_to=Vector2(1,0) if left else Vector2.ZERO
	var rect=TextureRect.new()
	rect.texture=tex
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	return place(rect,0,0 if left else height*(1-amount),width*amount if left else width,height if left else height*amount)

func text(strg,x,y,w,h,sz,c=WHITE,cent=false,font=null):
	var l=Label.new()
	l.text=strg
	l.add_theme_font_override("font",regular if font==null else font)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color(c))
	l.add_theme_color_override("font_shadow_color",Color("061028aa"))
	l.add_theme_constant_override("shadow_offset_y",2)
	l.add_theme_constant_override("shadow_outline_size",4)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if cent else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return place(l,x,y,w,h)

func fitted_size(value, width_limit, size_hint):
	var result=size_hint
	while result>15 and regular.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,result).x>width_limit:
		result-=1
	return result

func button(id,title,x,y,w,h,light=false,sz=20):
	var b=Button.new()
	b.text=title
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",regular)
	b.add_theme_font_size_override("font_size",fitted_size(title,w-20,sz))
	for mode in ["normal","hover","pressed","focus","disabled"]:
		var f=mode=="hover" or mode=="pressed"
		var st=style(("fffcef" if f else PAPER) if light else ("354e72f1" if f else "142746d8"),"ffdb96" if light or f else "fff5de78",int(h*.5))
		b.add_theme_stylebox_override(mode,st)
		b.add_theme_color_override("font_"+mode+"_color",Color(INK if light else WHITE))
	b.add_theme_color_override("font_color",Color(INK if light else WHITE))
	b.pressed.connect(func(): picked.emit(id))
	place(b,x,y,w,h)
	b.mouse_filter=MOUSE_FILTER_STOP
	return b

func sparkle(x,y,r):
	var p=Polygon2D.new()
	var points=PackedVector2Array()
	for i in 8:
		var a=i*PI/4
		points.append(Vector2(sin(a)*.77,cos(a))*r*(.29 if i%2 else 1.))
	p.polygon=points
	p.color=Color(GOLD)
	add_child(p)
	p.position=Vector2(x,y)
	return p

func header(home=true, walking=false):
	if walking:
		button("languages", "EN" if TranslationServer.get_locale()=="zh" else "中",width-470,29,52,51,false,18)
	else:
		button("languages",t("语言  ·  EN"),width-(390 if home else 725),29,135,51,false,18)
	if home:button("home",t("返回标题"),34,29,132,51,false,18)
	button("lotus",t("音乐"),width-243,29,102,51,false,19)
	weather=button("audio",t("开声音") if muted else t("静音"),width-129,29,93,51,false,18)

func opening(quality, nickname, legacy):
	clear()
	fade(true,"081333f8",.616)
	fade(false,"070e2880",.27)
	header(false)
	button("quality",t("画质  ·  %s")%t(quality),width-578,29,159,51,false,18)
	button("meditate",t("窗边冥想"),width-406,29,151,51,false,19)
	var cx=width*.231
	var cy=height*.426
	for shadow in [true, false]:
		var logo=TextureRect.new()
		logo.texture=localized_texture(TITLES)
		logo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		logo.modulate=Color("06102885" if shadow else WHITE)
		place(logo,cx-174,cy-165+(3 if shadow else 0),348,146)
	var spread=24 if TranslationServer.get_locale()=="en" else 0
	sparkle(cx+166+spread,cy-118,24)
	sparkle(cx-145-spread,cy-65,12)
	sparkle(cx+190+spread,cy-153,7)
	for x in [cx-155,cx+88]:panel(x,cy+7,67,2,"fbd48baf","00000000",0)
	if TranslationServer.get_locale()=="en":
		text("RAIN JOURNAL",cx-75,cy-19,150,52,16,GOLD,true)
	else:
		text("L  I  G  H  T",cx-118,cy-19,236,52,23,GOLD,true,serif)
	if nickname.is_empty():
		text(t("在雨声里，写下自己的故事。"),cx-233,cy+54,466,61,23,WHITE,true)
		button("start",t("沿用造型  ·  取名") if legacy else t("创 建 角 色"),cx-148,cy+148,296,67,true,23)
		button("yard",t("取名后直达小院") if legacy else t("创建并直达小院"),cx-148,cy+232,296,57,false,19)
		text(t("已保留原来的造型与进度") if legacy else t("角色档案保存在本机"),cx-205,cy+304,410,40,17,"cfdbed",true)
	else:
		button("profile",t("%s   ·   角色档案")%nickname,cx-223,cy+64,446,60,false,20)
		button("start",t("回 到 窗 边") if resume else t("开 始 故 事"),cx-137,cy+157,274,64,true,23)
		button("edit",t("角色捏脸"),cx-137,cy+237,131 if resume else 274,54,false,19)
		if resume:button("replay",t("重温故事"),cx+6,cy+237,131,54,false,19)
		button("yard",t("去小院   ·   风铃原野"),cx-137,cy+305,274,57,false,20)
	text(t("风 铃 原 野   /   雨 声 手 记"),46,height-74,430,42,17,"e9def5")
	button("quit",t("退出"),width-148,height-86,112,51,false,18)

func quality_panel(presets, selected):
	clear()
	fade(true,"081333f8",.616)
	fade(false,"070e2880",.27)
	text(t("风 铃 原 野   /   雨 声 手 记"),46,height-74,430,42,17,"e9def5")
	var x=width*.25-272
	var y=(height-371)*.5
	panel(x,y,544,371,"111e38fa","ffdb915c",28)
	sparkle(x+42,y+44,14)
	text(t("原野画质"),x+66,y+20,240,48,26,WHITE)
	button("quality",t("返回"),x+405,y+19,108,48,false,18)
	for i in presets.size():
		var id=presets.keys()[i]
		var preset=presets[id]
		var top=y+91+int(i/2.0)*124
		var left=x+30+(i%2)*250
		button("preset_"+id,t(preset.name)+(t("   ·   使用中") if id==selected else ""),left,top,234,64,id==selected,21)
		text(t("草地 %d 米    阴影 %d 米")%[preset.grass_range,preset.shadow_range],left,top+67,234,40,16,GOLD,true)
	panel(x+32,y+77,480,1,"ffdb913a","00000000",0)

func dialogue(name_,line,choices,object_name="",mode=0):
	clear()
	fade(false,"080f27bc",.34)
	header()
	var x=(width-1120)*.5
	var y=height-207
	panel(x,y,1120,166,"101c3be8","fff3d765",25)
	sparkle(x+43,y+42,13)
	text(name_,x+69,y+15,450,53,25,GOLD)
	panel(x+95+regular.get_string_size(name_,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x,y+42,111,1,"f3d58a76","00000000",0)
	var l=text(t(line),x+42,y+62,690,88,23)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing",6)
	for i in choices.size():
		button("choice"+str(i),t(choices[i]),x+762,y+(55 if choices.size()==1 else 21+67*i),322,55,i==0 and choices.size()==1,20)
	if object_name!="":
		tea_mark=button("choice0",t(object_name),0,0,145,48,true,17)
	if mode>0:
		text(t("第 一 章    ·    听 雨 的 人"),194,30,400,51,17)

func roam(got):
	clear()
	header(true,true)
	button("meditate",t("窗边冥想"),width-406,29,151,51,false,19)
	task=panel((width-370)/2,27,370,58,"132441cc","fff2d244",30)
	goal=text("",(width-370)/2,27,370,58,20,GOLD,true)
	stick=panel(66,height-227,158,158,"17264268","fffcf29c",79)
	knob=panel(117,height-176,56,56,"fff5d9cf","ffffffff",29)
	text(t("移动") if OS.has_feature("mobile") else t("W A S D   移动"),49,height-68,191,43,17,WHITE,true)
	run_button=button("run",t("奔跑"),width-171,height-195,114,114,true,23)
	jump_button=button("jump",t("跳跃"),width-166,height-318,104,104,false,22)
	jump_button.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
	button("wave",t("挥手"),width-293,height-302,102,65,false,20)
	road_button=button("auto",t("沿路走"),width-348,height-159,152,59)
	if not OS.has_feature("mobile"):
		text(t("G  挥手    ·    空格  跳跃    ·    Shift  奔跑"),width-403,height-67,363,39,17,WHITE,true)
	message=panel((width-580)/2,height-114,580,62,"172644dc","ffe8ab75",31)
	tip=text("",(width-580)/2,height-114,580,62,19,WHITE,true)
	hint=text(t("拖动空白处转动视角") if OS.has_feature("mobile") else t("拖动空白处转动视角    ·    R 视角归位    ·    H 隐藏界面"),width*.5-297,height-53,594,42,16,"fff4d5",true)
	update_goal(got,true)

func update_goal(got,indoors):
	if not is_instance_valid(goal):return
	hint.visible=not indoors
	goal.text=t("穿过敞开的门") if indoors else (t("沿小路拾起星光     %d  /  4")%got if got<4 else t("花园漫游    ·    星光已集齐"))
	road_button.text=t("停下来") if auto_walk else t("沿路走")

func note(value):
	if not is_instance_valid(tip):return
	tip.text=value
	if value!="":tip.add_theme_font_size_override("font_size",fitted_size(value,tip.size.x-32,19))
	message.visible=value!=""
	tip.visible=value!=""

func ending(nickname):
	dialogue(nickname,"跑起来的时候，风把我的头发都吹乱了。\n下次下雨，也可以再来这里。",["再逛一会儿","回屋喝茶"])

# The face editor and the full body preview share drag and touch controls.
func preview(x):
	mirror_x=x*.5
	preview_area=place(Control.new(),0,0,x,height)
	preview_area.mouse_filter=Control.MOUSE_FILTER_STOP
	preview_area.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:turned.emit(e.relative.x)
		if e is InputEventScreenDrag and not Input.emulate_mouse_from_touch:turned.emit(e.relative.x)
	)
	var cx=mirror_x
	panel(cx-205,height-105,410,62,"0e1e40d6","ffffff42",31)
	text(t("左右拖动，转动角色"),cx-135,height-105,270,62,18,WHITE,true)
	button("front",t("回正"),cx+99,height-98,96,48,false,17)
	sparkle(cx-163,height-74,11)

func mirror(data,slot,tab,lit,changed,nickname,creating):
	clear()
	fade(false,"0c163ea1",.27)
	var x=width-566.
	var y=(height-696.)*.5
	preview(x)
	button("cancel_face",t("上一步") if creating else t("取消"),41,36,118,53,false,19)
	button("expression",t("预览初遇") if lit else t("预览微笑"),x-193,36,156,53,false,19)
	panel(x,y,524,696,"101d3afa","bdcced75",32)
	sparkle(x+41,y+46,15)
	text(t("角色捏脸"),x+68,y+18,250,54,28,PAPER)
	edit_status=text(t("造型  %02d")%(slot+1) if creating else (t("未保存") if changed else nickname),x+213,y+22,280,49,17,"c5d2eb",true)
	if creating:
		preload("res://UI/ProfileView.gd").steps(self,x+37,y+90,1)
	else:
		for i in 3:
			var b=button("slot"+str(i),t("造型  %02d")%(i+1),x+28+i*159,y+86,149,52,i==slot,19)
			b.name="Slot"+str(i)
	for i in 3:
		var active=i==tab
		var b=button("tab"+str(i),[t("脸型"),t("五官"),t("发型")][i],x+28+i*159,y+153,149,52,false,20)
		b.name="Tab"+str(i)
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		b.add_theme_color_override("font_color",Color(GOLD if active else "c1cde5"))
		if active:panel(x+58+i*159,y+204,89,3,GOLD,"00000000",2)
	panel(x+28,y+207,467,1,"ffffff27","00000000",0)
	var left=x+33
	match tab:
		0:
			for i in 3:
				var k=["width","jaw","chin"][i]
				slider(k,[t("脸宽"),t("下颌饱满度"),t("下巴长度")][i],data[k],left,y+224+i*62)
			swatches("skin",t("肤色"),Look.SKINS,data.skin,left,y+418)
			variants("cheek",t("脸颊"),[t("腮红"),t("雀斑"),t("星星")],data.cheek,left,y+492)
		1:
			for i in 5:
				var k=["size","distance","tilt","brow","smile"][i]
				slider(k,[t("眼睛大小"),t("眼距"),t("眼尾角度"),t("眉形"),t("嘴巴宽度")][i],data[k],left,y+222+i*55)
			swatches("iris",t("瞳色"),Look.IRIS,data.iris,left,y+496)
		2:
			variants("bangs",t("刘海"),[t("自然"),t("中分"),t("短刘海")],data.bangs,left,y+258)
			slider("length",t("发长"),data.length,left,y+350)
			swatches("hair",t("发色"),Look.HAIR,data.hair,left,y+450)
	panel(x+28,y+568,467,1,"ffffff29","00000000",0)
	button("reset_face",t("恢复预设") if creating else t("恢复原版"),x+28,y+598,132,62,false,18)
	button("random_face",t("随机捏脸"),x+171,y+598,132,62,false,18)
	button("save_face",t("下一步  ·  取名") if creating else t("保存并使用"),x+314,y+598,181,62,true,20)

func slider(key,title,amount,x,y):
	text(title,x,y,126,52,19)
	var value=text(str(amount),x+400,y,59,52,18,GOLD,true)
	var s=HSlider.new()
	s.name="Adjust_"+key
	s.min_value=0;s.max_value=100;s.step=1
	s.value=amount
	s.focus_mode=Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider",style("445479","00000000",4))
	s.get_theme_stylebox("slider").content_margin_top=4.
	s.get_theme_stylebox("slider").content_margin_bottom=4.
	var fill=style("eebd73","00000000",4)
	for state in ["grabber_area","grabber_area_highlight"]:s.add_theme_stylebox_override(state,fill)
	# Generate a soft ivory knob for the native slider, preserving its drag hit area.
	var thumb=GradientTexture2D.new()
	thumb.width=26;thumb.height=26;thumb.fill=GradientTexture2D.FILL_RADIAL
	thumb.fill_from=Vector2(.5,.5);thumb.fill_to=Vector2(1,.5)
	thumb.gradient=Gradient.new()
	thumb.gradient.offsets=PackedFloat32Array([0,.69,.72,.88,.97])
	thumb.gradient.colors=PackedColorArray([Color(PAPER),Color(PAPER),Color("e3ad60"),Color("f6da9b"),Color("ffdb9100")])
	s.add_theme_icon_override("grabber",thumb)
	s.add_theme_icon_override("grabber_highlight",thumb)
	place(s,x+116,y+1,281,50)
	s.mouse_filter=Control.MOUSE_FILTER_STOP
	s.value_changed.connect(func(v):
		value.text=str(int(v))
		tuned.emit(key,int(v))
	)

func variants(key,title,options,chosen,x,y):
	text(title,x,y,100,54,19)
	for i in options.size():
		button(key+str(i),options[i],x+104+i*122,y,111,52,i==chosen,18)

func swatches(key,title,colors,chosen,x,y):
	text(title,x,y,100,54,19)
	var spacing=minf(61.,342./(colors.size()-1))
	for i in colors.size():
		var b=button(key+str(i),"",x+411-(colors.size()-1-i)*spacing,y,52,52)
		b.name=key+str(i)
		for state in ["normal","hover","pressed"]:
			var border=GOLD if chosen==i else ("ffffff65" if state=="normal" else WHITE)
			var st=style(colors[i],border,26)
			st.set_border_width_all(4 if i==chosen else 1)
			b.add_theme_stylebox_override(state,st)
		if i==chosen:
			panel(b.position.x+19,b.position.y+19,14,14,INK,WHITE,7)
