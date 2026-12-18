extends SceneTree
var g
var frame=0

func _initialize():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://lotus_capture.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child.call_deferred(g)

func _process(_dt):
	if not g.started:return false
	frame+=1
	var p=g.lotus
	match frame:
		1:g.debug_shots=true
		35:g.action("lotus")
		72:
			p.action("0")
			p.seek(20.22)
		132:
			p.action("close")
			g.action("yard")
		150:
			g.ui.visible=false
			g.stick_pos=Vector2(0,-1)
		226:
			g.ui.visible=true
			g.action("lotus")
		254:
			p.action("1")
			p.seek(1.64)
		360:
			p.action("loop")
		423:p.action("close")
		444:
			g.ui.visible=false
			g.trip.reset()
			g.girl.position=Vector3(1,g.valley.meadow.ground(1,-9.6),-9.6)
			g.yaw=0.
			g.zoom=5.48
			g.tilt=.091
			g.compose(true)
			g.stick_pos=Vector2(0,-1)
		541:
			g.ui.visible=true
			g.action("lotus")
		595:
			p.action("2")
			p.seek(25.46)
		689:p.action("loop")
		768:p.action("close")
		795:
			g.ui.visible=false
			g.stick_pos=Vector2(0,-1)
		926:
			g.stick_pos=Vector2.ZERO
		966:
			g.ui.visible=true
			g.action("meditate")
			g.action("sound1")
		1083:g.action("begin")
		1283:quit()
	g.simulate(1./30.)
	return false
