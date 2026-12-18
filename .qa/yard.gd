extends SceneTree
var g
var fails=0
func _initialize():call_deferred("test")

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:fails+=1

func go(i):
	g.action("map")
	g.action("travel"+str(i))
	var t=0
	while g.trip.target!=-1 and t<1900:
		t+=1
		g.simulate(1./60.)
	g.forward_time(82)
	print("travel ",i," -> ",g.girl.position," frames ",t," nearest ",g.trip.near)
	check(t<1900 and g.trip.here().distance_to(g.trip.STOPS[i])< (6. if i==2 else 1.1),"route "+str(i))

func enter():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://fields_check.ini"
	root.add_child(g)
	g.debug_shots=true
	await process_frame
	g.forward_time(50)

func test():
	preload("fixture.gd").player("user://fields_check.ini")
	await enter()
	await g.shot("field_title")
	g.action("yard")
	g.forward_time(219)
	await g.shot("yard")
	g.action("map")
	await g.shot("map")
	g.action("close")
	for i in 3:
		go(2)
		g.action("interact")
		if i==0:await g.shot("seeds")
		g.action("seed"+str(i))
		g.forward_time(35)
		g.valley.village.update_age(1.)
		if i==2:await g.shot("sown")
	check(g.valley.village.plant_ids==[0,1,2],"all beds")
	go(1)
	var size=g.valley.village.tree_root.scale.y
	g.action("interact")
	g.forward_time(126)
	g.valley.village.update_age(2.)
	await g.shot("tree")
	check(g.valley.village.tree_root.scale.y>size+.04,"growth")
	go(3)
	await g.shot("arrival")
	g.action("interact")
	g.forward_time(110)
	await create_timer(.85).timeout
	await g.shot("lit")
	go(4)
	g.action("interact")
	go(5)
	g.action("interact")
	check(g.valley.village.lit==[true,true,true],"all lights")
	go(6)
	await g.shot("windmill")
	go(0)
	g.action("meditate");g.action("leave")
	check(g.mode=="walk" and not g.indoors,"meditation")
	g.queue_free()
	await process_frame
	await enter()
	check(g.valley.village.lit==[true,true,true] and g.valley.village.plant_ids==[0,1,2] and g.valley.village.state.data.care>=85.,"persistence")
	g.action("yard")
	go(3)
	go(0)
	g.action("map");g.action("travel4")
	g.forward_time(103)
	g.touch(2,Vector2(580,350),true)
	g.drag(2,Vector2(600,354),Vector2(20,4))
	g.touch(2,Vector2.ZERO,false)
	check(g.trip.target==-1,"take control")
	print("TOTAL FAILURES ",fails)
	await preload("fixture.gd").finish(self,fails)
