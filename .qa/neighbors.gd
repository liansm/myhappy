extends SceneTree
const Fixture=preload("fixture.gd")
const Garden=preload("res://Gameplay/Garden.gd")
const SLOT="user://neighbors_test.ini"
const SAVE="user://neighbors_test.progress.json"
var g
var v
var errors=0

func _initialize():call_deferred("test")

func check(ok,label):
	if not ok:errors+=1
	print("PASS " if ok else "FAIL ",label)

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

func arrive(index):
	var steps=0
	while g.trip.target!=-1 and steps<1800:
		steps+=1
		g.simulate(1./60.)
	g.forward_time(98)
	check(g.trip.at_home(index) and steps<1800,"arrive at "+v.NAMES[index])

func rule_checks():
	var garden=Garden.new()
	var item="harvest_sunflower"
	garden.data.bag[item]=2
	check(not garden.give("unknown",item) and not garden.give("xingtao",item),"no unknown or unlit recipient")
	garden.light_gate("xingtao")
	check(not garden.give("xingtao","seed_pumpkin") and not garden.give("xingtao","harvest_pumpkin"),"no seeds or missing gifts")
	check(garden.give("xingtao",item) and not garden.give("xingtao",item) and garden.count(item)==1 and garden.count("seed_sunflower")==4,"one gift, one packet, one letter")
	check(garden.decorate(item) and garden.light_gate("qinghe") and not garden.give("qinghe",item),"window item protected")
	check(garden.data.window_item==item and garden.letter_count()==1 and Garden.valid_items(garden.data),"independent garden state")
	for bad in [false,{"unknown":{}},{"xingtao":{"missing":true}},{"ziteng":{item:true}},{"xingtao":{item:false}}]:
		garden.data.letters=bad
		check(not Garden.valid_items(garden.data),"invalid receipt rejected")

func test():
	rule_checks()
	Fixture.player(SLOT)
	var old=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var id=old.character.character_id
	old.garden.erase("letters")
	old.garden.lamps.ziteng=true
	old.garden.window_item="harvest_pumpkin"
	old.garden.bag.harvest_sunflower=3
	old.garden.bag.harvest_bluebell=3
	old.garden.bag.harvest_pumpkin=3
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	await enter()
	check(v.state.letter_count()==0 and v.lit[2] and v.state.count("harvest_sunflower")==3 and v.state.data.window_item=="harvest_pumpkin","v0.8.1 bag, window, lit lamp retained")
	g.action("yard")
	g.forward_time(180)
	key(KEY_L)
	check(g.trip.panel=="letters" and not g.trip.at_home(0),"L opens journal")
	g.action("send_gift")
	check(v.state.letter_count()==0,"cannot send remotely")
	key(KEY_ESCAPE)
	key(KEY_B)
	click("收 获")
	click("item1")
	click("送给邻居")
	check(g.trip.panel=="letters" and g.girl.visible and g.trip.book.kind==1,"backpack entry restores player")
	await g.shot("neighbors_visit")
	click("前往杏桃家")
	arrive(0)
	g.prefs.locked.progress=true
	key(KEY_E)
	check(not v.lit[0] and not v.state.is_lit("xingtao"),"failed lamp save")
	g.prefs.locked.erase("progress")
	key(KEY_E)
	g.forward_time(60)
	key(KEY_E)
	check(g.trip.panel=="letters" and g.trip.book.home_index==0,"light and open gift selector")
	check(g.trip.book.kind==1,"keep bluebell selected on arrival")
	click("gift0")
	await g.shot("neighbors_offer")
	click("送给杏桃")
	check(g.trip.book.confirming and v.state.count("harvest_sunflower")==3,"confirm before spending")
	await g.shot("neighbors_confirm")
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not g.trip.book.confirming and g.trip.panel=="letters","Android back cancels")
	click("送给杏桃")
	g.action("neighbor1")
	g.action("send_gift")
	check(not g.trip.book.confirming and v.state.letter_count()==0,"switching recipient cancels offer")
	g.action("neighbor0")
	click("送给杏桃")
	g.prefs.locked.progress=true
	click("确认送出  ·  向日葵")
	check(not g.trip.book.error.is_empty() and v.state.count("harvest_sunflower")==3 and v.state.letter_count()==0 and v.gift_shelves.is_empty(),"failed write keeps gift, no shelf")
	g.prefs.locked.erase("progress")
	click("送给杏桃")
	click("确认送出  ·  向日葵")
	g.action("send_gift")
	check(v.state.count("harvest_sunflower")==2 and v.state.count("seed_sunflower")==4 and v.state.letter_count()==1,"flower exchanged, repeat click ignored")
	await g.shot("neighbors_letter")
	key(KEY_L)
	g.forward_time(12)
	check(g.trip.panel=="" and v.gift_shelves[0].has_node("harvest_sunflower"),"gift appears on fence")
	await g.shot("neighbors_first")
	key(KEY_M)
	await g.shot("neighbors_map")
	click("邻里来信  L")
	check(g.trip.panel=="letters" and g.trip.book.home_index==0,"map entry")
	for i in 3:
		if i>0:
			g.action("neighbor"+str(i))
			g.action("visit_home")
			arrive(i)
			key(KEY_E)
			if g.trip.panel=="":key(KEY_E)
		for j in 3:
			click("gift"+str(j))
			if i!=0 or j!=0:
				g.action("offer_gift")
				g.action("send_gift")
			var item=v.catalog.plants[j].item_id
			check(v.state.received(v.catalog.neighbors[i].id,item) and g.trip.book.home_index==i,"received "+item+" at "+str(i))
		if i==0:
			g.action("close")
			g.forward_time(24)
			await g.shot("neighbors_fence")
			g.action("letters")
	await g.shot("neighbors_complete")
	check(v.state.letter_count()==9 and v.gift_shelves.size()==3 and v.keepsakes.size()==3,"all 9 gifts, 3 keepsakes")
	for plant in v.catalog.plants:
		check(v.state.count(plant.item_id)==0 and v.state.count(plant.seed_id)==6,"balanced "+plant.id)
	await close_game()
	await enter()
	check(v.state.letter_count()==9 and g.prefs.progress.character.character_id==id and v.state.data.window_item=="harvest_pumpkin","restart retains letters, character and window")
	check(v.keepsakes.size()==3,"keepsakes restored")
	await g.shot("neighbors_title")
	g.action("yard")
	g.forward_time(12)
	g.action("letters")
	for i in 3:
		g.action("neighbor"+str(i))
		for j in 3:
			g.action("gift"+str(j))
			var home=v.catalog.neighbors[i].id
			var plant=v.catalog.plants[j]
			var title=Garden.LETTERS.data[home].replies[plant.item_id].title
			var labels=g.ui.get_children().filter(func(c):return c is Label)
			check(labels.any(func(c):return c.text==title) and labels.any(func(c):return c.text.begins_with(g.nickname)) and v.gift_shelves[i].has_node(plant.item_id),"reread "+title+" after restart")
			g.action("offer_gift")
			g.action("send_gift")
	check(v.state.letter_count()==9 and v.state.count("seed_bluebell")==6,"rereading gives no extra seeds")
	g.action("close")
	g.action("home")
	await close_game()
	Fixture.player(SLOT)
	await enter()
	g.action("yard")
	g.action("letters")
	click("前往花圃")
	check(g.trip.target==2,"guide empty bag to garden")
	print("Neighbor failures ",errors)
	await Fixture.finish(self,errors)
