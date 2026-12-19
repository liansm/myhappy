extends Node

@onready var g=get_parent()
@onready var ui=g.ui
@onready var village=g.valley.village
@onready var layout=g.valley.layout
@onready var STOP_NAMES=["我的小院","星愿树","花圃"]+village.NAMES+["风车山"]
@onready var STOPS=layout.stops.map(func(v):return Vector2(v.x,v.z))
var route=PackedVector2Array()
var target=-1
var near=-1
var panel=""
var seed_page=0
var bag=preload("res://UI/Backpack.gd").new()
var book=preload("res://UI/LetterBook.gd").new()
var selected=0
var last_category="bag"
var plot_timer=0.
var action_button
var map_button
var water_delay=0.
var grid:AStarGrid2D
var arrival=-1
var settle_time=0.
var destination_point=Vector2.ZERO

func start():
	g.ui.visible=true
	g.mode="walk"
	g.saved=g.prefs.progress.story.lit
	g.step=0;g.scene_time=0.;g.lift=0.;g.up=1.
	g.warmth=1.;g.target=1.
	g.got=4;g.done=true
	g.indoors=false
	g.running=true
	g.yaw=0.;g.zoom=5.16;g.tilt=.106
	g.girl.position=layout.spawn
	g.girl.rotation=Vector3(0.,PI,0.)
	g.girl.pose(.18,1.,1.,0.,0.)
	g.valley.set_day(1.)
	for b in g.valley.blooms:b.visible=false
	village.visit()
	g.refresh()
	g.compose(true)
	g.note(ui.t("打开背包，选一粒种子去花圃。左边是星愿树。"))

func cancel():
	settle_time=0.
	target=-1
	route.clear()

func reset():
	cancel()
	panel=""
	near=-1

func previewing():
	return panel=="harvest"

func free_bed():
	return not g.indoors and near in [1,2,3] and village.plant_ids[near-1]<0

func at_home(index):
	return not g.indoors and not g.airborne and target==-1 and find_near()==index+4

func open_letters(index=-1,preferred=-1):
	if g.airborne:g.settle_jump()
	var nearby=find_near()-4
	if index<0 and nearby>=0 and not g.indoors:index=nearby
	if index<0 and preferred>=0:
		var item=village.catalog.plants[preferred].item_id
		index=village.catalog.neighbors.find_custom(func(h):return not village.state.received(h.id,item))
	if index<0:index=book.home_index
	book.choose(village,index,preferred)
	show_panel("letters")

func attach():
	if panel=="letters":
		book.render(ui,self)
		return
	if panel in ["bag","harvest"]:
		ui.clear()
		bag.render(ui,self)
		return
	ui.button("bag",ui.t("背包") if OS.has_feature("mobile") else ui.t("背包  B"),337,29,110,51,false,18)
	map_button=ui.button("map",ui.t("原野地图"),182,29,141,51,false,18)
	action_button=ui.button("interact","",ui.width*.5-135,ui.height-193,270,63,true,21)
	action_button.visible=false
	ui.run_button.text=ui.t("步行") if g.running else ui.t("奔跑")
	if g.got==4 and not g.indoors:ui.goal.text=ui.t("风铃原野   ·   离线漫游")
	overlay()

func here():
	return Vector2(g.girl.position.x,g.girl.position.z)

func find_near():
	var pos=here()
	var found=-1
	var best=999.
	for i in 7:
		var at=layout.tree if i==0 else (layout.plots[i-1] if i<4 else village.gates[i-4])
		var distance=pos.distance_to(Vector2(at.x,at.z))
		if distance<best and distance< (2.62 if i<4 else 3.04):
			found=i
			best=distance
	return found

func update(dt):
	water_delay=maxf(0.,water_delay-dt)
	g.valley.meadow.follow(g.girl.position)
	near=find_near()
	if settle_time>0.:
		settle_time-=dt
		var view=[0.,1.01,-1.02,-.096,-.096,-.096,PI+.18][arrival]
		var pitch=[.13,.12,.41,.086,.086,.086,.22][arrival]
		g.yaw=lerp_angle(g.yaw,view,1.-exp(-dt*5.6))
		g.tilt=lerpf(g.tilt,pitch,1.-exp(-dt*6.))
		var facing=PI+view
		if arrival==1:facing=-PI*.5
		if arrival==2:facing=PI*.5
		g.girl.rotation.y=lerp_angle(g.girl.rotation.y,facing,1.-exp(-dt*6.))
	if panel!="" or not is_instance_valid(action_button):return
	if g.indoors:
		action_button.visible=target==-1 and not g.auto_go and here().distance_to(Vector2(village.WINDOW.x,village.WINDOW.z))<2.25
		action_button.text=ui.t("装饰书店窗边")
		ui.road_button.text=ui.t("停下来") if target!=-1 or g.auto_go else (ui.t("去小院") if g.got==4 else ui.t("沿路走"))
		return
	var pos=here()
	var status=ui.t("风铃原野")
	if pos.x>-9. and pos.x<9. and pos.y> -15:status=ui.t("我的小院")
	elif pos.distance_to(STOPS[6])<13:status=ui.t("风车山")
	else:
		for i in 3:
			if pos.distance_to(Vector2(layout.homes[i].x,layout.homes[i].z+5.38))<10.8:status=ui.t("%s的小院")%ui.t(village.NAMES[i])
	var lit=village.lit.count(true)
	if target!=-1:
		ui.goal.text=ui.t("前往%s    ·    %d 米")%[ui.t(STOP_NAMES[target]),ceili(pos.distance_to(destination_point))]
	elif g.got==4:
		ui.goal.text=ui.t("%s     ·     已点灯  %d / 3")%[status,lit]
	action_button.visible=near!=-1 and target==-1
	if near==0:
		action_button.text=ui.t("星愿树   ·   浇水") if water_delay<=0. else ui.t("星愿树   ·   喝饱啦")
	elif near>0 and near<=3:
		var i=near-1
		var kind=village.plant_ids[i]
		if kind<0:
			action_button.text=ui.t("种下种子")
		else:
			var plot=village.catalog.plots[i]
			var garden=village.state
			var now=Time.get_unix_time_from_system()
			var left=ceili(garden.remaining(plot,now))
			var label=ui.t(village.TYPES[kind])
			if left==0:
				if target==-1:ui.goal.text=ui.t("花圃 %d    ·    %s成熟了") % [near,label]
				action_button.text=ui.t("收获   ·   %s")%label
			else:
				var watered=garden.data.plants[plot].get("watered",false)
				var step=ui.t(garden.STAGES[garden.stage(plot,now)])
				if target==-1:ui.goal.text=ui.t("花圃 %d    ·    %s    ·    %d 秒后成熟") % [near,step,left]
				action_button.text=label+(ui.t("   ·   已浇水") if watered else ui.t("   ·   浇水"))
	elif near>=4:
		var i=near-4
		action_button.text=ui.t(village.NAMES[i])+(ui.t("   ·   送礼与回信") if village.lit[i] else ui.t("   ·   点亮院灯"))
	if target!=-1 or g.got==4:
		ui.road_button.text=ui.t("停下来") if target!=-1 else (ui.t("去点灯") if lit<3 else ui.t("回小院"))

func interact():
	if g.airborne or target!=-1:return
	if g.indoors:
		if action_button.visible:
			var current=village.state.data.window_item
			var kind=village.catalog.plants.find_custom(func(p):return p.item_id==current)
			if kind>=0:selected=kind
			show_panel("harvest")
		return
	near=find_near()
	if near==-1:return
	match near:
		0:
			if water_delay>0.:
				g.note(ui.t("树枝在风里轻轻晃着。过一会儿再来吧。"))
				return
			water_delay=village.catalog.tree.cooldown
			village.water()
			g.girl.play_gesture("nod")
			g.chime.play()
			g.note(ui.t("给星愿树浇了水，枝头的星星在轻轻晃动。"))
		1,2,3:
			var i=near-1
			var kind=village.plant_ids[i]
			if kind<0:
				show_panel("seeds")
				return
			var plot=village.catalog.plots[i]
			var garden=village.state
			var now=Time.get_unix_time_from_system()
			var harvest=garden.remaining(plot,now)<=0.
			var label=ui.t(village.TYPES[kind])
			if not harvest and garden.data.plants[plot].get("watered",false):
				g.note(ui.t("%s已经浇过水了。离开时也会生长，成熟后不会枯萎。")%label)
				return
			if not village.tend(i,harvest):
				g.note(ui.t("操作未保存，请重试。"))
				return
			selected=kind
			if harvest:
				last_category="harvest"
				g.note(ui.t("%s × 1，种子 × %d。可以装饰窗边，也能送给邻居。") % [label,village.catalog.crops.seeds_per_harvest])
			else:
				g.note(ui.t("%s喝饱了水，最多能提前 %d 秒成熟。") % [label,village.catalog.crops.water_seconds])
			g.girl.play_gesture("nod")
			g.chime.play()
		_:
			var i=near-4
			if village.lit[i]:
				open_letters(i)
				return
			if not village.light_gate(i):
				g.note(ui.t("点灯未保存，请重试。"))
				return
			g.girl.play_gesture("nod")
			g.chime.play()
			g.note(ui.t("%s的灯亮了。再点一次，可以送礼和读信。")%ui.t(village.NAMES[i]))

func show_panel(kind):
	var was_bag=panel in ["bag","harvest"]
	panel=kind
	get_tree().quit_on_go_back=panel==""
	bag.feedback=""
	seed_page=0
	if panel in ["bag","harvest"]:
		near=find_near()
		seed_page=floori(selected/3.)
		last_category=panel
	g.stick_pos=Vector2.ZERO;g.stick_id=-2;g.look_id=-2
	g.velocity=Vector3.ZERO;g.footspeed=0.
	g.auto_go=false
	cancel()
	g.refresh()
	if was_bag or panel in ["bag","harvest"]:g.compose(true)

func tick_panel(dt):
	if panel!="bag":return
	plot_timer-=dt
	if plot_timer<=0.:
		plot_timer=.25
		bag.update_plots(ui, village)

func plant_here(kind):
	if g.airborne or not free_bed():return
	var planted=village.sow(near-1,kind)
	show_panel("")
	if not planted:
		g.note(ui.t("种植未保存，请检查种子数量后重试。"))
		return
	selected=kind
	last_category="bag"
	g.note(ui.t("种下了%s。浇水可以让它更快成熟。")%ui.t(village.TYPES[kind]))
	g.chime.play()

func use_item():
	var plant=village.catalog.plants[selected]
	if panel=="bag":
		if village.state.count(plant.seed_id)<1:return
		if free_bed():
			plant_here(selected)
		elif village.plant_ids.has(-1):
			show_panel("")
			navigate(2)
		return
	var take=village.state.data.window_item==plant.item_id
	var old=village.state.displayed()
	if not village.decorate("" if take else plant.item_id):
		bag.feedback=ui.t("操作未保存，请重试。")
	else:
		bag.feedback=ui.t("%s已放回背包。")%ui.t(plant.name) if take else ui.t("窗边摆好了%s。")%ui.t(plant.name)
		if not take and not old.is_empty():bag.feedback=ui.t("窗边摆好了%s。%s已放回背包。")%[ui.t(plant.name),ui.t(old.name)]
		g.chime.play()
	g.refresh()

func overlay():
	if panel=="":return
	var shade=ColorRect.new()
	shade.color=Color("08152e88")
	ui.place(shade,0,0,ui.width,ui.height)
	shade.mouse_filter=Control.MOUSE_FILTER_STOP
	var cx=ui.width*.5
	var cy=ui.height*.5
	if panel=="seeds":
		bag.picker(ui,self)
		return
	ui.panel(cx-466,cy-318,932,636,"102944fa","ffe6ae99",35)
	ui.sparkle(cx-410,cy-263,15)
	ui.text(ui.t("风铃原野"),cx-380,cy-298,283,66,26,ui.GOLD)
	ui.text(ui.t("离线邻居   ·   选地点前往"),cx-105,cy-291,201,54,16)
	ui.button("letters",ui.t("邻里来信") if OS.has_feature("mobile") else ui.t("邻里来信  L"),cx+102,cy-290,184,52,false,19)
	ui.button("close",ui.t("返回"),cx+304,cy-290,127,52,false,19)
	var marks=[Vector2(0,168),Vector2(-232,168),Vector2(230,168),Vector2(-289,-10),Vector2(99,-46),Vector2(303,-163),Vector2(-105,-180)]
	var center=Vector2(cx,cy)
	for trail in [[0,1],[0,2],[0,3],[0,4],[0,6],[4,5]]:
		var line=Line2D.new()
		line.default_color=Color("9adbb992")
		line.width=3
		line.points=PackedVector2Array([center+marks[trail[0]],center+marks[trail[1]]])
		ui.add_child(line)
	for i in marks.size():
		var pt=marks[i]+center
		var title=ui.t(STOP_NAMES[i])
		if i in [3,4,5]:
			var count=village.state.letter_count(village.catalog.neighbors[i-3].id)
			title+="  ·  "+((ui.t("信 %d/%d") % [count,village.catalog.plants.size()]) if count>0 else (ui.t("送礼") if village.lit[i-3] else ui.t("点灯")))
		ui.button("travel"+str(i),title,pt.x-102,pt.y-32,204,64,i in [3,4,5] and not village.lit[i-3],20)
	ui.text(ui.t("途中随时可以自己走。靠近花圃、树和院灯时，点击提示。") if OS.has_feature("mobile") else ui.t("途中随时可以自己走。靠近花圃、树和院灯时，点击提示或按 E。"),cx-410,cy+240,820,48,18,"f2e7d0",true)

func handle_letters(id):
	var index=book.home_index
	var home=village.catalog.neighbors[index]
	var plant=village.catalog.plants[book.kind]
	book.error=""
	match id:
		"neighbor0","neighbor1","neighbor2":
			book.choose(village,id.right(1).to_int())
		"gift0","gift1","gift2":
			book.choose(village,index,id.right(1).to_int())
		"visit_home":
			show_panel("")
			navigate(index+3)
			return
		"get_crop":
			selected=book.kind
			if village.state.data.window_item==plant.item_id:
				show_panel("harvest")
			else:
				show_panel("")
				var bed=village.plant_ids.find(selected)
				navigate(2,bed)
			return
		"light_home":
			if not at_home(index) or village.lit[index]:return
			if village.light_gate(index):g.chime.play()
			else:book.error=ui.t("点灯未保存，请重试。")
		"offer_gift":
			if not at_home(index) or not village.lit[index] or village.state.received(home.id,plant.item_id) or village.state.count(plant.item_id)<1:return
			book.confirming=true
		"cancel_gift":
			book.confirming=false
		"send_gift":
			if not book.confirming or not at_home(index):return
			book.confirming=false
			if village.give(index,book.kind):
				g.chime.play()
			else:book.error=ui.t("送礼未保存，物品仍在背包里。")
		_:return
	g.refresh()

func handle_panel(id):
	bag.feedback=""
	if id=="close":
		if panel=="letters" and book.confirming:
			handle_letters("cancel_gift")
		else:show_panel("")
	elif panel=="letters":handle_letters(id)
	elif panel in ["map","bag","harvest"] and id=="letters":open_letters()
	elif panel=="map" and id.begins_with("travel"):
		show_panel("")
		navigate(id.right(1).to_int())
	elif id in ["prev_seeds","next_seeds"]:
		seed_page=clampi(seed_page+(1 if id=="next_seeds" else -1),0,ceili(village.TYPES.size()/3.)-1)
		selected=seed_page*3
		g.refresh()
	elif panel=="seeds" and id.begins_with("seed"):
		plant_here(id.trim_prefix("seed").to_int())
	elif panel in ["bag","harvest"]:
		if id=="bag_seeds":show_panel("bag")
		elif id=="bag_harvest":show_panel("harvest")
		elif id=="use_item":use_item()
		elif id=="choose_neighbor":open_letters(-1,selected)
		elif id.begins_with("item"):
			selected=id.trim_prefix("item").to_int()
			g.refresh()
		elif id.begins_with("plot") and panel=="bag":
			show_panel("")
			navigate(2,id.right(1).to_int())

func handle(id):
	if panel!="":
		handle_panel(id)
		return true
	match id:
		"yard":start()
		"map":show_panel("map")
		"letters":open_letters()
		"bag":
			if g.airborne:g.settle_jump()
			show_panel(last_category)
		"interact":interact()
		"auto":
			if target!=-1:
				cancel()
				return true
			if g.got<4:return false
			if g.indoors:
				navigate(0)
				return true
			var next=village.lit.find(false)
			navigate(0 if next==-1 else 3+next)
		_:return false
	return true

func build_grid():
	grid=AStarGrid2D.new()
	grid.region=Rect2i(-107,-155,214,199)
	grid.cell_size=Vector2(.5,.5)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var blocks=g.valley.obstructions.duplicate()
	blocks.append_array(g.valley.fences.keys())
	blocks.append_array([Rect2(-4.45,-3,5.32,.21),Rect2(2.8,-3,1.62,.21),Rect2(-4.46,-3,.31,7.16),Rect2(4.1,-3,.37,7.16),Rect2(-4.43,3.79,8.88,.29)])
	for shape in blocks:
		var rect=shape.grow(.48)
		var start=Vector2i((rect.position*2).ceil())
		var end=Vector2i((rect.end*2).floor())
		if end.x>=start.x and end.y>=start.y:
			grid.fill_solid_region(Rect2i(start,end-start+Vector2i.ONE),true)

func navigate(index,bed=-1):
	if not grid:build_grid()
	var origin=Vector2i((here()*2.).round())
	var goal=STOPS[index]
	if index==2:
		if bed<0:bed=village.plant_ids.find(-1)
		if bed<0:
			var now=Time.get_unix_time_from_system()
			for i in village.catalog.plots.size():
				if village.state.remaining(village.catalog.plots[i],now)==0.:
					bed=i
					break
		if bed>=0:goal=Vector2(layout.plot_stops[bed].x,layout.plot_stops[bed].z)
	var best=100.
	var start=origin
	for j in range(-2,3):
		for i in range(-2,3):
			var cell=origin+Vector2i(i,j)
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):continue
			var dist=here().distance_to(Vector2(cell)*.5)
			if dist<best:best=dist;start=cell
	var end=Vector2i((goal*2.).round())
	route=grid.get_point_path(start,end) if grid.is_in_boundsv(end) and not grid.is_point_solid(end) else PackedVector2Array()
	if route.is_empty():
		g.note(ui.t("这条路暂时过不去。往旁边走几步再试试。"))
		return
	g.auto_go=false
	g.velocity=Vector3.ZERO
	destination_point=goal
	target=index
	g.running=true
	g.refresh()

func steer(dt):
	while not route.is_empty() and here().distance_to(route[0])<.155:
		route.remove_at(0)
	if route.is_empty():
		var destination=target
		cancel()
		arrival=destination
		settle_time=1.4
		g.velocity=Vector3.ZERO
		if destination==2:
			g.note(ui.t("到花圃了。走近花圃，点下方按钮就能照料它。"))
		elif destination in [3,4,5]:
			g.note(ui.t("到了，%s。点院门口的提示送礼或读信。" if village.lit[destination-3] else "到了，%s。先给邻居点亮院灯吧。")%ui.t(STOP_NAMES[destination]))
		else:
			g.note(ui.t("到了，%s。")%ui.t(STOP_NAMES[destination]))
		return Vector3.ZERO
	var delta=route[0]-here()
	var direction=Vector3(delta.x,0.,delta.y).normalized()
	if not g.indoors:
		var look=route[mini(9,route.size()-1)]-here()
		var next_angle=atan2(-look.x,-look.y)
		if target in [3,4,5] and route.size()<=6:next_angle=0.
		g.yaw=lerp_angle(g.yaw,next_angle,1.-exp(-dt*5.))
		g.tilt=lerpf(g.tilt,.141,dt*2.)
	return direction
