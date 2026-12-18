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
	g.note("右边是花圃，左边是星愿树。打开地图可以去邻居家。")

func cancel():
	settle_time=0.
	target=-1
	route.clear()

func reset():
	cancel()
	panel=""
	near=-1

func attach():
	map_button=ui.button("map","原野地图",182,29,141,51,false,18)
	action_button=ui.button("interact","",ui.width*.5-135,ui.height-193,270,63,true,21)
	action_button.visible=false
	ui.run_button.text="步行" if g.running else "奔跑"
	if g.got==4 and not g.indoors:ui.goal.text="风铃原野   ·   离线漫游"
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
		action_button.visible=false
		ui.road_button.text="停下来" if target!=-1 or g.auto_go else ("去小院" if g.got==4 else "沿路走")
		return
	var pos=here()
	var status="风铃原野"
	if pos.x>-9. and pos.x<9. and pos.y> -15:status="我的小院"
	elif pos.distance_to(STOPS[6])<13:status="风车山"
	else:
		for i in 3:
			if pos.distance_to(Vector2(layout.homes[i].x,layout.homes[i].z+5.38))<10.8:status=village.NAMES[i]+"的小院"
	var lit=village.lit.count(true)
	if target!=-1:
		ui.goal.text="前往"+STOP_NAMES[target]+"    ·    "+str(ceili(pos.distance_to(destination_point)))+" 米"
	elif g.got==4:
		ui.goal.text=status+"     ·     已点灯  "+str(lit)+" / 3"
	action_button.visible=near!=-1 and target==-1
	if near==0:
		action_button.text="星愿树   ·   浇水" if water_delay<=0. else "星愿树   ·   喝饱啦"
	elif near>0 and near<=3:
		var crop=village.plant_ids[near-1]
		action_button.text="种下种子" if crop<0 else "看看"+village.TYPES[crop]
	elif near>=4:
		var i=near-4
		action_button.text=village.NAMES[i]+("   ·   灯已点亮" if village.lit[i] else "   ·   点亮院灯")
	if target!=-1 or g.got==4:
		ui.road_button.text="停下来" if target!=-1 else ("去点灯" if lit<3 else "回小院")

func interact():
	if g.indoors or near==-1:return
	match near:
		0:
			if water_delay>0.:
				g.note("树枝在风里轻轻晃着。过一会儿再来吧。")
				return
			water_delay=village.catalog.tree.cooldown
			village.water()
			g.girl.play_gesture("nod")
			g.chime.play()
			g.note("给星愿树浇了水，枝头的星星在轻轻晃动。")
		1,2,3:
			if village.plant_ids[near-1]<0:show_panel("seeds")
			else:
				var name_=village.TYPES[village.plant_ids[near-1]]
				g.note(name_+("还在慢慢长大。" if village.state.growth(village.catalog.plots[near-1],Time.get_unix_time_from_system())<.99 else "长大啦。风吹过来，叶子轻轻响。"))
		_:
			var i=near-4
			if village.lit[i]:
				g.note("你留的那盏灯，还在暖暖地亮着。")
				return
			village.light_gate(i)
			g.girl.play_gesture("nod")
			g.chime.play()
			g.note("你为"+village.NAMES[i]+"留了一盏灯，窗子也亮起来了。")

func show_panel(kind):
	seed_page=0
	panel=kind
	g.stick_pos=Vector2.ZERO;g.stick_id=-2;g.look_id=-2
	g.velocity=Vector3.ZERO;g.footspeed=0.
	g.auto_go=false
	cancel()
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
		ui.panel(cx-376,cy-152,752,304,"122846f9","e7ecff77",30)
		ui.text("想在这里种下什么？",cx-290,cy-119,580,60,29,ui.GOLD,true)
		var first=seed_page*3
		var amount=mini(village.TYPES.size()-first,3)
		for offset in amount:
			var i=first+offset
			ui.button("seed"+str(i),village.TYPES[i],cx-102+(offset-(amount-1)*.5)*220,cy-24,204,72,true,23)
		ui.button("close","下次再种",cx-92,cy+76,184,51,false,18)
		if seed_page>0:ui.button("prev_seeds","<",cx-318,cy+76,88,51,false,23)
		if first+amount<village.TYPES.size():ui.button("next_seeds",">",cx+230,cy+76,88,51,false,23)
		return
	ui.panel(cx-466,cy-318,932,636,"102944fa","ffe6ae99",35)
	ui.sparkle(cx-410,cy-263,15)
	ui.text("风铃原野",cx-380,cy-298,254,66,31,ui.GOLD)
	ui.text("离线邻居   ·   选择地点自动前往",cx-96,cy-291,375,54,19)
	ui.button("close","返回",cx+304,cy-290,127,52,false,19)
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
		var title=STOP_NAMES[i]
		if i in [3,4,5]:title+="  ·  "+("已亮" if village.lit[i-3] else "点灯")
		ui.button("travel"+str(i),title,pt.x-94,pt.y-32,188,64,i in [3,4,5] and not village.lit[i-3],20)
	ui.text("途中随时可以自己走。靠近花圃、树和院灯时，点击提示"+("。" if OS.has_feature("mobile") else "或按 E。"),cx-410,cy+240,820,48,18,"f2e7d0",true)

func handle(id):
	match id:
		"yard":start()
		"map":show_panel("map")
		"close":show_panel("")
		"prev_seeds","next_seeds":
			seed_page=clampi(seed_page+(1 if id=="next_seeds" else -1),0,ceili(village.TYPES.size()/3.)-1)
			g.refresh()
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
		_:
			if id.begins_with("travel"):
				show_panel("")
				navigate(id.right(1).to_int())
			elif id.begins_with("seed") and panel=="seeds" and near in [1,2,3]:
				var kind=id.trim_prefix("seed").to_int()
				if not village.sow(near-1,kind):return true
				show_panel("")
				g.note("种下了"+village.TYPES[kind]+"。离开的时候，它也会慢慢长大。")
				g.chime.play()
			else:return false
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

func navigate(index):
	if not grid:build_grid()
	var origin=Vector2i((here()*2.).round())
	var goal=STOPS[index]
	if index==2:
		var empty=village.plant_ids.find(-1)
		if empty>0:goal=Vector2(layout.plot_stops[empty].x,layout.plot_stops[empty].z)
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
		g.note("这条路暂时过不去。往旁边走几步再试试。")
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
		g.note("到了，"+STOP_NAMES[destination]+"。")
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
