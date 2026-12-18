extends SceneTree
const Fixture=preload("fixture.gd")
const Garden=preload("res://Gameplay/Garden.gd")
const SLOT="user://harvest_test.ini"
const SAVE="user://harvest_test.progress.json"
var g
var v
var errors=0

func _initialize():call_deferred("test")

func check(ok,label):
	if not ok:errors+=1
	print("PASS " if ok else "FAIL ",label)

func rules():
	var farm=Garden.new()
	var plot="plot_01"
	var kind="plant_sunflower"
	var seed_id="seed_sunflower"
	var item="harvest_sunflower"
	check(farm.count(seed_id)==3 and not farm.harvest(plot,100) and not farm.water_crop(plot,100),"empty plot")
	check(not farm.sow("plot_X",kind,100) and not farm.sow(plot,"missing",100),"unknown IDs rejected")
	check(farm.sow(plot,kind,100) and not farm.sow(plot,kind,101) and farm.count(seed_id)==2,"one seed only")
	check(farm.remaining(plot,87)==55 and farm.stage(plot,101)==0 and farm.stage(plot,117)==1 and farm.stage(plot,139)==2 and farm.stage(plot,155)==3,"clock rollback and four stages")
	check(farm.water_crop(plot,120) and not farm.water_crop(plot,120) and farm.remaining(plot,120)==20,"water once")
	check(not farm.harvest(plot,139.99) and farm.harvest(plot,140) and not farm.harvest(plot,141),"maturity boundary, cannot double collect")
	check(farm.count(item)==1 and farm.count(seed_id)==4 and not farm.decorate(seed_id) and not farm.decorate("missing"),"yield and invalid decor")
	check(farm.sow(plot,kind,150) and not farm.water_crop(plot,220) and farm.harvest(plot,1000000) and farm.count(item)==2,"repeat crop, no withering")
	farm.data.bag={}
	check(not farm.sow(plot,kind,300) and not farm.decorate(item) and Garden.new(farm.data).count(seed_id)==0,"no free refills on empty bag")
	for invalid in [-1,1.2,"3",false]:
		farm.data.bag[seed_id]=invalid
		check(not Garden.valid_items(farm.data),"reject invalid inventory count "+str(invalid))

func enter():
	g=load("res://Light.tscn").instantiate()
	g.PATH=SLOT
	root.add_child(g)
	v=g.valley.village
	g.debug_shots=true
	g.forward_time(45)
	await process_frame

func close_game():
	for p in g.find_children("*","AudioStreamPlayer",true,false):p.stop()
	g.queue_free()
	await process_frame
	await process_frame

func click(label):
	for b in g.ui.get_children():
		if b is Button and (b.text==label or b.name==label) and not b.disabled:
			var point=b.get_global_rect().get_center()
			for down in [true,false]:
				var e=InputEventMouseButton.new()
				e.position=point
				e.global_position=point
				e.button_index=MOUSE_BUTTON_LEFT
				e.pressed=down
				root.push_input(e,true)
			return
	check(false,"missing button "+label)

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)

func arrive(i):
	var n=0
	while g.trip.target!=-1 and n<1600:
		n+=1
		g.simulate(1./60.)
	g.forward_time(98)
	check(g.trip.near==i+1 and n<1600,"walk to plot "+str(i+1))

func test():
	rules()
	Fixture.player(SLOT)
	var old=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var id=old.character.character_id
	old.save_version=2
	old.garden.erase("bag")
	old.garden.erase("window_item")
	old.garden.plants.plot_02={"id":"plant_bluebell","planted_at":Time.get_unix_time_from_system()-5600}
	old.garden.lamps.ziteng=true
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	await enter()
	check(g.nickname=="小雨" and g.prefs.progress.character.character_id==id and v.lit[2] and v.highlights[1].visible and v.state.count("seed_bluebell")==3,"upgrade 0.8.0 crop, profile, lights and bag")
	check(JSON.parse_string(FileAccess.get_file_as_string(SAVE)).save_version==2,"old save unmodified on load")
	g.action("yard")
	g.forward_time(200)
	key(KEY_B)
	g.forward_time(5)
	check(g.trip.panel=="bag","hotkey")
	await g.shot("garden_bag")
	click("前往空花圃")
	arrive(0)
	key(KEY_E)
	await g.shot("garden_seeds")
	click("seed0")
	g.forward_time(18)
	check(v.plant_ids[0]==0 and v.state.count("seed_sunflower")==2,"sow from picker")
	if v.plant_ids[0]!=0:
		await Fixture.finish(self,1)
		return
	await g.shot("garden_planted")
	key(KEY_E)
	g.forward_time(22)
	check(v.state.data.plants.plot_01.watered and not v.blossoms[0].visible,"seedling watered")
	await g.shot("garden_watered")
	# Only the disposable save's clock is advanced.
	v.state.data.plants.plot_01.planted_at-=80
	g.save_progress()
	await close_game()
	await enter()
	check(v.highlights[0].visible and v.blossoms[0].visible and v.state.data.plants.plot_01.watered and v.state.count("seed_sunflower")==2,"offline growth, water and debit persisted")
	g.action("yard")
	g.action("bag")
	g.action("plot0")
	arrive(0)
	await g.shot("garden_ripe")
	g.prefs.locked.progress=true
	g.action("interact")
	check(v.plant_ids[0]==0 and v.state.count("harvest_sunflower")==0,"failed write keeps crop")
	g.prefs.locked.erase("progress")
	key(KEY_E)
	g.forward_time(36)
	check(v.plant_ids[0]==-1 and v.state.count("harvest_sunflower")==1 and v.state.count("seed_sunflower")==4 and not v.highlights[0].visible,"harvest clears plot")
	await g.shot("garden_collected")
	key(KEY_B)
	check(g.trip.previewing() and not g.girl.visible,"open harvest tab")
	await g.shot("garden_before")
	click("摆到窗边")
	g.forward_time(10)
	check(v.state.data.window_item=="harvest_sunflower" and v.state.count("harvest_sunflower")==0,"decorate")
	await g.shot("garden_window")
	g.action("bag_seeds")
	g.forward_time(3)
	check(g.girl.visible and g.trip.free_bed(),"return from preview")
	click("item2")
	click("种在这里")
	check(v.plant_ids[0]==2 and v.state.count("seed_pumpkin")==2,"reuse plot from backpack")
	v.state.data.plants.plot_01.planted_at-=80
	g.action("interact")
	g.action("bag")
	g.action("use_item")
	check(v.state.count("harvest_sunflower")==1 and v.state.data.window_item=="harvest_pumpkin","swap returns flower")
	await g.shot("garden_pumpkin")
	g.action("use_item")
	check(v.state.count("harvest_pumpkin")==1 and v.state.data.window_item=="","take back")
	g.action("bag_seeds")
	g.action("plot1")
	arrive(1)
	g.action("interact")
	g.action("bag")
	g.action("use_item")
	await g.shot("garden_bluebell")
	check(v.state.data.window_item=="harvest_bluebell","old crop harvest and decorate")
	click("item0")
	g.prefs.locked.progress=true
	click("摆到窗边")
	check(v.state.data.window_item=="harvest_bluebell" and v.state.count("harvest_sunflower")==1,"failed swap keeps flower")
	g.prefs.locked.erase("progress")
	click("摆到窗边")
	await g.shot("garden_full")
	key(KEY_ESCAPE)
	check(g.trip.panel=="" and g.girl.visible and g.mode=="walk","esc restores walk")
	await close_game()
	await enter()
	check(v.state.count("harvest_pumpkin")==1 and v.state.data.window_item=="harvest_sunflower" and v.state.count("harvest_bluebell")==1 and v.state.count("harvest_sunflower")==0 and v.plant_ids==[-1,-1,-1],"window, bag and plots survive restart")
	await g.shot("garden_title")
	g.action("yard")
	g.indoor_reset()
	g.girl.position=Vector3(-1.25,0,-.95)
	g.forward_time(3)
	key(KEY_E)
	check(g.trip.previewing(),"window interaction indoors")
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(g.trip.panel=="" and g.indoors and g.girl.visible,"Android back restores position")
	print("Harvest failures ",errors)
	await Fixture.finish(self,errors)
