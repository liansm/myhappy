extends SceneTree

var g
var frame=0

func _initialize():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://jump_capture.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child.call_deferred(g)

func follow_run(x,z,angle,distance):
	g.girl.position=Vector3(x,g.valley.meadow.ground(x,z),z)
	g.girl.rotation.y=PI
	g.velocity=Vector3.FORWARD*5.95
	g.yaw=angle
	g.tilt=.15
	g.zoom=distance
	g.stick_pos=Vector2.UP.rotated(angle)
	g.compose(true)

func _process(_dt):
	if not g.started:return false
	frame+=1
	match frame:
		1:
			g.debug_shots=true
			g.action("yard")
			g.ui.note("")
		26,78,130,196,243,319:g.action("jump")
		55:g.stick_pos=Vector2.UP
		106:g.ui.visible=false
		174:follow_run(3.54,-8.5,-1.26,4.95)
		230:assert(g.girl.position.z < -17.)
		284:follow_run(-4.,-30.,-2.40,4.45)
		365:g.stick_pos=Vector2.ZERO
		391:quit()
	g.simulate(1./30.)
	return false
