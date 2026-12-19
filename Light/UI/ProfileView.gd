extends RefCounted

const Profile = preload("res://Core/CharacterProfile.gd")
const Hero = preload("res://Characters/Xiaoman.gd")
const HUES = ["819ccd","77bda0","e68690"]
const SUGGESTIONS = ["小雨","星野","铃兰","云舒","阿梨","晚枫","知夏","南枝","青禾","晴川","小满","初雪"]
var frames = []
var input: LineEdit
var feedback: Label
var count: Label

static func steps(ui, x, y, active):
	for i in 4:
		var left = x + i * 121
		var col = ui.GOLD if i <= active else "a1b3ce"
		if i > 0: ui.panel(left-28, y+15, 22, 1, "627796", "00000000", 0)
		ui.text("%02d  %s" % [i+1, [ui.t("形象"),ui.t("捏脸"),ui.t("取名"),ui.t("确认")][i]], left, y, 84, 32, 17, col, true)
		if i == active: ui.panel(left+16, y+36, 53, 3, ui.GOLD, "00000000", 2)

func render(ui, flow):
	ui.clear()
	frames.clear()
	input = null
	feedback = null
	ui.fade(false, "0e1e4082", .26)
	var x = ui.width - 566.
	var y = (ui.height-696.)*.5
	ui.preview(x)
	ui.button("cancel_create", ui.t("返回标题") if flow.stage=="profile" else ui.t("取消"), 41, 36, 132, 53, false, 19)
	ui.panel(x,y,524,696,"0e1d38f7","bbcfea9e",32)
	if flow.stage != "profile":
		steps(ui,x+37,y+27,["pick","face","name","confirm"].find(flow.stage))
	else:
		ui.sparkle(x+43,y+46,13)
		ui.text(ui.t("我的角色档案"),x+70,y+22,360,48,25,ui.GOLD)
	match flow.stage:
		"pick": pick(ui,flow,x,y)
		"name": naming(ui,flow,x,y)
		"confirm", "profile": summary(ui,flow,x,y)

func pick(ui,flow,x,y):
	ui.text(ui.t("选择你的形象"),x+32,y+85,455,59,32,ui.PAPER)
	ui.text(ui.t("任选一种造型，下一步可以自由捏脸。"),x+34,y+143,450,34,18,"c4d1e4")
	for i in 3:
		var left = x+32+i*157
		var b = ui.button("avatar_"+str(i),"",left,y+199,146,198)
		b.name = "Avatar%d"%i
		frames.append(b)
		portrait(ui,flow.game.drafts[i],left+6,y+205)
		ui.text(ui.t("造型  %02d")%(i+1),left,y+346,146,45,18,ui.WHITE,true)
	ui.text(ui.t("初始服装"),x+33,y+418,246,48,22,ui.PAPER)
	for i in 3:
		var left=x+32+i*157
		var b=ui.button("outfit_"+str(i),"",left,y+477,146,64)
		b.name = "Outfit%d"%i
		frames.append(b)
		ui.panel(left+17,y+497,24,24,HUES[i],"fff6dcc1",12)
		ui.text(ui.t(Profile.CLOTHES[i]),left+46,y+477,86,64,19,ui.WHITE,true)
	highlight(ui, flow.game.selected, flow.outfit)
	ui.panel(x+32,y+568,460,1,"ffffff32","00000000",0)
	ui.button("customize",ui.t("下一步   ·   捏脸"),x+32,y+596,460,65,true,22)

func highlight(ui, selected, outfit):
	for i in frames.size():
		var active = (selected == i if i<3 else outfit == i-3)
		for state in ["normal","hover","pressed"]:
			var bg = "425476" if active else ("233651" if state=="normal" else "334969")
			var style = ui.style(bg, ui.GOLD if active else "a7bed344", 20 if i < 3 else 32)
			style.set_border_width_all(3 if active else 1)
			frames[i].add_theme_stylebox_override(state,style)

# Small snapshots use the actual saved face, independent of the lighting in the main scene.
func portrait(ui, look, x, y):
	var viewport = SubViewport.new()
	viewport.size = Vector2i(240,248)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	ui.add_child(viewport)
	var camera = Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff3e1")
	camera.environment.ambient_light_energy = .81
	camera.position = Vector3(0,1.545,2.)
	camera.fov = 23.
	viewport.add_child(camera)
	var key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-34,-28,0)
	key.light_energy = .33
	viewport.add_child(key)
	var person = Hero.new()
	viewport.add_child(person)
	person.apply_look(look)
	person.pose(1.,1.,1.,0.,0.)
	var photo = TextureRect.new()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.texture = viewport.get_texture()
	ui.place(photo,x,y,134,139)

func naming(ui,flow,x,y):
	ui.text(ui.t("写下你的名字"),x+34,y+89,455,58,32,ui.PAPER)
	var prompt = ui.t("名字会出现在故事和角色档案里。")
	if flow.legacy: prompt = ui.t("已找回原有进度。取个名字，继续这段旅程。")
	ui.text(prompt,x+35,y+148,465,43,18,"c4d1e4")
	input = LineEdit.new()
	input.name = "CharacterName"
	input.placeholder_text = ui.t("输入角色名")
	input.text = flow.nickname
	input.caret_column = input.text.length()
	input.virtual_keyboard_enabled = true
	input.add_theme_font_override("font",ui.regular)
	input.add_theme_font_size_override("font_size",29)
	input.add_theme_color_override("font_color",Color(ui.WHITE))
	input.add_theme_color_override("caret_color",Color(ui.GOLD))
	input.add_theme_color_override("font_placeholder_color",Color("99aac6"))
	for state in ["normal","focus"]:
		var frame = ui.style("091831",ui.GOLD if state=="focus" else "a5bbda9a",17)
		frame.content_margin_left=19
		frame.content_margin_right=16
		input.add_theme_stylebox_override(state,frame)
	ui.place(input,x+32,y+213,460,78)
	input.mouse_filter = Control.MOUSE_FILTER_STOP
	count = ui.text("",x+398,y+300,90,40,17,"c1d0e5",true)
	feedback = ui.text("",x+35,y+300,370,40,17,"c1d0e5")
	var field = input
	input.text_changed.connect(func(value):
		if input==field and field.is_inside_tree(): update_name(flow,value))
	input.text_submitted.connect(func(_value):
		# Consuming Enter here prevents the new confirmation page seeing the same key.
		ui.get_viewport().set_input_as_handled()
		ui.picked.emit("check_name"))
	update_name(flow,input.text)
	ui.panel(x+34,y+375,455,1,"ffffff32","00000000",0)
	ui.text(ui.t("名字灵感"),x+34,y+396,240,46,21,ui.PAPER)
	var suggestions = SUGGESTIONS.map(ui.t)
	var shuffle = ui.button("suggest",ui.t("换一个"),x+379,y+395,114,46,false,17)
	shuffle.pressed.connect(func():
		var options = suggestions.duplicate()
		options.erase(input.text)
		set_name_text(flow,options.pick_random()))
	for i in 3:
		var option = suggestions[i]
		var b=ui.button("suggest",option,x+32+157*i,y+470,146,58,false,20)
		b.pressed.connect(set_name_text.bind(flow,option))
	ui.button("previous",ui.t("上一步"),x+32,y+596,149,65,false,20)
	ui.button("check_name",ui.t("预览角色"),x+195,y+596,297,65,true,22)
	if not OS.has_feature("mobile"): input.grab_focus()

func set_name_text(flow,value):
	input.text=value
	input.caret_column=value.length()
	update_name(flow,value)

func update_name(flow,value):
	flow.nickname=value
	count.text="%d / %d" % [value.strip_edges().length(),Profile.MAX_NAME]
	flow.error=Profile.name_error(value) if not value.is_empty() else ""
	if flow.error.is_empty():
		feedback.text=flow.game.ui.t("可用汉字、英文字母或数字")
		feedback.add_theme_color_override("font_color",Color("c1d0e5"))
	else: show_error(flow.game.ui.t(flow.error))

func show_error(message):
	feedback.text=message
	feedback.add_theme_color_override("font_color",Color("ffb4a4"))

func summary(ui,flow,x,y):
	var profile = flow.stage == "profile"
	var name_title = ui.t("雨 声 手 记") if profile else ui.t("准 备 好 了 吗")
	ui.sparkle(x+262,y+137,23)
	ui.text(name_title,x+20,y+164,484,44,19,ui.GOLD,true)
	ui.text(flow.nickname,x+21,y+219,482,72,35,ui.PAPER,true)
	ui.panel(x+42,y+324,440,1,"ffffff34","00000000",0)
	var labels=[ui.t("人物形象"),ui.t("当前服装"),ui.t("旅程")]
	var values=[ui.t("造型  %02d")%(flow.game.selected+1),ui.t(Profile.CLOTHES[flow.outfit]),ui.t("风铃原野") if flow.destination=="yard" else (ui.t("已点亮星星") if flow.game.saved else ui.t("雨中的书店"))]
	for i in 3:
		var top=y+338+i*60
		ui.text(labels[i],x+55,top,178,55,20,"b7cae5")
		var value=ui.text(values[i],x+214,top,250,55,21,ui.WHITE)
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.panel(x+42,y+528,440,1,"ffffff34","00000000",0)
	feedback=ui.text(ui.t("角色与进度保存在本机"),x+30,y+540,464,44,17,"cad6e6",true)
	if profile:
		ui.button("choose",ui.t("换装与捏脸"),x+32,y+596,233,65,true,20)
		ui.button("name_character",ui.t("修改名字"),x+278,y+596,214,65,false,20)
	else:
		ui.button("previous",ui.t("上一步"),x+32,y+596,149,65,false,20)
		ui.button("confirm_character",ui.t("保存修改") if flow.editing else ui.t("确认并进入"),x+195,y+596,297,65,true,22)
