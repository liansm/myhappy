extends SceneTree
var g
var frame=0

func _initialize():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://windmill_capture.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child.call_deferred(g)

func place(x,z,yaw,tilt,zoom):
	g.trip.reset()
	g.velocity=Vector3.ZERO
	g.stick_pos=Vector2.ZERO
	g.girl.position=Vector3(x,g.valley.meadow.ground(x,z),z)
	g.girl.rotation.y=PI+yaw
	g.yaw=yaw;g.tilt=tilt;g.zoom=zoom
	g.compose(true)

func _process(dt):
	if not g.started:return false
	frame+=1
	match frame:
		1:
			g.debug_shots=true
			g.action("yard")
			g.ui.visible=false
		138:
			g.ui.visible=true
			g.compose(true)
		196:g.action("map")
		243:g.action("travel2")
		317:g.action("interact")
		356:g.action("seed0")
		429:
			place(-1.52,-8.8,1.14,.11,5.53)
			g.girl.rotation.y=-PI*.5
			g.ui.note("")
		463:g.action("interact")
		557:
			g.ui.visible=false
			place(1.,-9.6,0.,.091,5.48)
			g.stick_pos=Vector2(0,-1)
		710:g.stick_pos=Vector2.ZERO
		731:
			g.ui.visible=true
			g.action("map")
		775:g.action("travel3")
		994:
			print("Arrival ",g.trip.near," ",g.girl.position)
			g.action("interact")
		1090:
			g.ui.visible=false
			place(-6.5,-34.5,-.234,.088,5.3)
			g.stick_pos=Vector2(0,-1)
		1258:
			g.stick_pos=Vector2.ZERO
			g.velocity=Vector3.ZERO
			place(-4.,-54.,PI+.18,.21,5.15)
		1380:
			for a in [g.rain,g.birds,g.music,g.chime]:a.stop()
		1386:quit()
	g.simulate(1./30.)
	if frame<138:
		var t=frame/138.
		g.cam.position=Vector3(3.-3.8*t,4.9-1.04*t,-18.+2.77*t)
		g.cam.look_at(Vector3(0,2.03,-4.56))
		g.cam.fov=47.
	if frame==76:g.shot("porch")
	if frame==649:g.shot("meadow")
	if frame==1055:g.shot("lamp")
	if frame==1189:g.shot("slope")
	return false
