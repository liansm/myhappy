extends RefCounted

const Stamp = preload("res://UI/Postmark.gd")
const Icon = preload("res://UI/CropIcon.gd")
const INK = "243d50"
const RUST = "995237"
const MINT = "aee8cd"
var home_index = 0
var kind = 0
var confirming = false
var error = ""

func choose(village, index, preferred = -1):
	home_index = index
	confirming = false
	error = ""
	if preferred >= 0:
		kind = preferred
		return
	var home = village.catalog.neighbors[index].id
	var state = village.state
	var candidates = village.catalog.plants
	# Keep the chosen crop when switching households and arriving at the gate.
	var current = candidates[kind].item_id
	if state.count(current)>0 and not state.received(home,current):return
	# Prioritise a gift in the bag, then a letter that can already be read.
	var ready = candidates.find_custom(func(p): return state.count(p.item_id)>0 and not state.received(home,p.item_id))
	var read = candidates.find_custom(func(p): return state.received(home,p.item_id))
	kind = ready if ready >= 0 else maxi(0, read)

func write(ui, line, x, y, width, size, color = INK, centered = false):
	var label = ui.text(line, x, y, width, size+16, size, color, centered)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	return label

func render(ui, trip):
	ui.clear()
	var shade = ColorRect.new()
	shade.color = Color("06132c82")
	ui.place(shade, 0, 0, ui.width, ui.height)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var village = trip.village
	var state = village.state
	var homes = village.catalog.neighbors
	var plants = village.catalog.plants
	var home = homes[home_index]
	var sender = state.LETTERS.data[home.id]
	var plant = plants[kind]
	var x = ui.width*.5-533
	var y = ui.height*.5-321
	ui.panel(x, y, 1066, 642, "102942fa", "e5c38e", 34)
	ui.sparkle(x+47, y+55, 15)
	ui.text(ui.t("邻里来信"), x+74, y+20, 152, 66, 30, ui.GOLD)
	ui.text("%d / %d" % [state.letter_count(), homes.size()*plants.size()],x+226,y+28,102,54,20,MINT)
	for i in homes.size():
		var info = state.LETTERS.data[homes[i].id]
		var name_ = "%s   %d / %d" % [ui.t(info.author),state.letter_count(homes[i].id),plants.size()]
		ui.button("neighbor"+str(i), name_, x+342+i*171, y+28, 155, 53, i==home_index, 19)
	ui.button("close",ui.t("返回"),x+908,y+28,120,53,false,19)
	ui.text(ui.t("送给%s的礼物")%ui.t(sender.author),x+41,y+112,323,49,23,ui.WHITE)
	for i in plants.size():
		var p = plants[i]
		var top = y+176+i*126
		var selected = kind==i
		var b = ui.button("gift"+str(i),"",x+34,top,329,112)
		b.name = "gift"+str(i)
		for mode in ["normal","pressed","hover"]:
			var focus = selected or mode!="normal"
			var st = ui.style("274c60" if focus else "1b3754",ui.GOLD if focus else "7495a67f",20)
			st.set_border_width_all(2 if focus else 1)
			b.add_theme_stylebox_override(mode,st)
		var icon=Icon.new()
		icon.model=p.model
		ui.place(icon,x+51,top+16,96,96)
		icon.scale=Vector2.ONE*.83
		ui.text(ui.t(p.name),x+148,top+13,179,42,22,ui.WHITE)
		var received = state.received(home.id,p.item_id)
		var tag = ui.t("查看回信") if received else ui.t("背包  × ")+str(state.count(p.item_id))
		ui.text(tag,x+148,top+56,186,37,18,MINT if received else ui.GOLD)
		if received:ui.sparkle(x+329,top+36,10)
	var complete = state.letter_count(home.id)==plants.size()
	var caption = ui.t("书店窗边已挂上%s的信封")%ui.t(sender.author) if complete else ui.t("集齐三封信，窗边会挂上彩色信封")
	ui.text(caption,x+34,y+565,329,44,17,MINT if complete else "c7d9e9",true)
	var px=x+389
	var py=y+109
	ui.panel(px,py+5,642,495,"af976e","af976e",22)
	ui.panel(px,py,642,495,"fff3d9","fffdf3",22)
	ui.panel(px+12,py+12,618,471,"00000000","d7b988",15)
	var stamp=Stamp.new()
	stamp.roof=home.roof
	stamp.blossom=home.flower
	ui.place(stamp,px+497,py+31,106,121)
	stamp.rotation=.074
	if state.received(home.id,plant.item_id):
		var note=sender.replies[plant.item_id]
		write(ui,ui.t(note.title),px+43,py+32,407,30,RUST)
		write(ui,ui.t("%s，见字好。")%trip.g.nickname,px+44,py+107,378,21)
		var body=ui.t(note.body).split("\n")
		for i in body.size():
			write(ui,body[i],px+44,py+166+i*42,555,22)
		write(ui,ui.t("风铃原野    ·    %s")%ui.t(sender.author),px+300,py+345,306,19,RUST,true)
		ui.panel(px+35,py+401,572,59,"f1dfb9","e0c69b",13)
		var seed_name=state.kinds[sender.return_plant].name
		write(ui,ui.t("随信收到   %s种子  × 1")%ui.t(seed_name),px+39,py+410,565,21,"4a6350",true)
		return
	write(ui,ui.t("来自%s的便笺")%ui.t(sender.author),px+43,py+36,425,29,RUST)
	var lines = ui.t(sender.intro).split("\n")
	for i in lines.size():
		write(ui,lines[i],px+44,py+177+i*43,563,22)
	ui.panel(px+43,py+290,552,2,"dbbf8d","00000000",1)
	var id = "visit_home"
	var title = ui.t("前往%s")%ui.t(home.name)
	var hint = ui.t("到院门口点亮院灯，再送出礼物。")
	if state.count(plant.item_id)==0:
		id = "get_crop"
		if state.data.window_item==plant.item_id:
			title = ui.t("看看书店窗边")
			hint = ui.t("%s正在窗边展示，可以先把它取回背包。")%ui.t(plant.name)
		else:
			title = ui.t("前往花圃")
			hint = ui.t("先在花圃收获%s，再来送礼吧。")%ui.t(plant.name)
	elif trip.at_home(home_index):
		if not state.is_lit(home.id):
			id = "light_home"
			title = ui.t("点亮院灯")
		else:
			id = "offer_gift"
			title = ui.t("送给%s")%ui.t(sender.author)
			hint = ui.t("从背包里送出一份%s，会收到一封回信。")%ui.t(plant.name)
	elif state.is_lit(home.id):
		hint = ui.t("带一份%s去院门口，亲手交给%s。")%[ui.t(plant.name),ui.t(sender.author)]
	if confirming:
		hint = ui.t("送出 1 份%s后无法取回。")%ui.t(plant.name)
		ui.button("cancel_gift",ui.t("再想想"),px+44,py+390,196,66,false,21)
		ui.button("send_gift",ui.t("确认送出  ·  %s")%ui.t(plant.name),px+255,py+390,342,66,false,21)
	else:
		ui.button(id,title,px+44,py+390,553,66,false,22)
	write(ui,error if error else hint,px+35,py+322,572,19,RUST,true)
