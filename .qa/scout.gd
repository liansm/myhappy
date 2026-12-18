extends SceneTree
var g
func _initialize():call_deferred("show")
func show():
	var before=Time.get_ticks_msec()
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://scout.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child(g)
	g.debug_shots=true
	print("started in ms ",Time.get_ticks_msec()-before)
	await process_frame
	g.action("yard")
	g.ui.visible=false
	var v=g.valley.village
	for i in 3:
		v.sow(i,i)
		v.state.data.plants[v.catalog.plots[i]].planted_at-=65
	v.state.data.started_at-=750.
	v.update_age(0.,true)
	g.girl.position=Vector3(.79,0,-8.16)
	g.girl.rotation.y=PI-.38
	g.girl.pose(.04,1.,1.,0.,0.)
	g.valley.inside.visible=true
	g.cam.position=Vector3(3.14,5.12,-19.48)
	g.cam.look_at(Vector3(.32,1.82,-6.94))
	g.cam.fov=52.
	await g.shot("grown")
	for item in [["home",1.9,-9,0.,.19],["road",2,-20,0.,.16],["wind",-7,-31,-.07,.1],["lamp",-20,-24,0.,.11],["cabin",0,-13,PI,.12]]:
		var at=Vector3(item[1],g.valley.meadow.ground(item[1],item[2]),item[2])
		g.girl.position=at
		g.girl.rotation.y=PI+item[3]
		g.girl.pose(.1,1.,1.,0.,0.)
		g.cam.position=at+Vector3(0,1.12+5.1*sin(item[4]),5.1*cos(item[4])).rotated(Vector3.UP,item[3])
		g.cam.look_at(at+Vector3.UP*1.18)
		g.cam.fov=57.
		await g.shot("scout_"+item[0])
		print("frame ",item[0]," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
