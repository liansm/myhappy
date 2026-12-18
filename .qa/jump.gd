extends SceneTree

var g
var fails=0

func _initialize():call_deferred("test")

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:fails+=1

func space():
	for pressed in [true,false]:
		var key=InputEventKey.new()
		key.keycode=KEY_SPACE
		key.pressed=pressed
		root.push_input(key,true)

func tap(index,pos,down):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.position=pos
	e.pressed=down
	root.push_input(e,true)

func place(x,z):
	g.girl.position=Vector3(x,g.valley.meadow.ground(x,z),z)
	g.indoors=g.valley.in_house(g.girl.position)
	g.velocity=Vector3.ZERO
	g.stick_pos=Vector2.ZERO
	g.yaw=0.
	g.forward_time(3)

func grounded():
	var pos=g.girl.position
	return not g.airborne and is_equal_approx(pos.y,g.valley.meadow.ground(pos.x,pos.z))

func test():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://jump_test.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child(g)
	g.debug_shots=true
	await process_frame
	space()
	check(g.mode=="story" and not g.airborne,"title keeps Space")
	g.action("home")
	g.action("yard")
	g.forward_time(32)
	space()
	g.forward_time(20)
	check(g.airborne and absf(g.girl.position.y-.99)<.02 and g.footspeed==0.,"standing jump")
	check(absf(g.valley.meadow.shadow.position.y-.048)<.01,"shadow stays on terrain")
	await g.shot("jump_ui")
	var speed=g.vertical_speed
	space()
	check(g.vertical_speed==speed,"no air jump")
	g.forward_time(22)
	check(grounded() and g.landing_left>0.,"soft landing")
	g.forward_time(16)
	check(g.landing_left==0.,"settle")
	var stick=g.ui.stick.position+Vector2(79,19)
	var jump=g.ui.jump_button.get_global_rect().get_center()
	tap(0,stick,true)
	g.forward_time(24)
	tap(1,jump,true)
	g.forward_time(18)
	tap(1,jump,false)
	check(g.airborne and g.stick_id==0 and g.footspeed>4.5,"jump while holding joystick")
	g.yaw=1.22
	g.zoom=3.9
	g.compose(true)
	await g.shot("jump_side")
	tap(0,stick,false)
	g.forward_time(60)
	check(grounded() and g.stick_id==-2,"touch release")
	g.action("map")
	space()
	check(not g.airborne and g.trip.panel=="map","map blocks jump")
	g.action("close")
	g.action("lotus")
	space()
	check(not g.airborne and g.lotus.selected==0,"music keeps Space")
	g.lotus.action("original")
	g.lotus.action("close")
	place(1.83,-.4)
	g.stick_pos=Vector2.UP
	g.forward_time(11)
	g.action("jump")
	g.forward_time(15)
	check(g.airborne and g.jump_height<.59,"indoor hop")
	await g.shot("jump_inside")
	g.forward_time(28)
	check(not g.indoors and grounded(),"out through door")
	place(1.83,-5.)
	g.stick_pos=Vector2.DOWN
	g.forward_time(13)
	g.action("jump")
	g.forward_time(22)
	check(g.indoors and g.girl.position.y<=.58,"under lintel")
	g.forward_time(25)
	check(grounded(),"indoor landing")
	place(-3.,-12.)
	g.stick_pos=Vector2.UP
	g.forward_time(48)
	check(g.girl.position.z> -14.6,"walking stops at fence")
	g.action("jump")
	g.forward_time(47)
	check(g.girl.position.z< -15. and grounded(),"jump over fence")
	place(-3.,-12.)
	g.stick_pos=Vector2.UP
	g.forward_time(48)
	g.action("jump")
	g.forward_time(17)
	g.stick_pos=Vector2.ZERO
	g.velocity=Vector3.ZERO
	g.forward_time(38)
	check(not g.airborne and g.jump_height>.7,"land on rail")
	g.stick_pos=Vector2.DOWN
	g.forward_time(40)
	check(grounded(),"step off rail")
	for sign_ in [1.,-1.]:
		place(0,-29.)
		g.stick_pos=Vector2(0,sign_)
		g.forward_time(25)
		var origin=g.girl.position
		g.action("jump")
		g.forward_time(18)
		check(absf(g.girl.position.y-origin.y-.975)<.01,"ballistic arc")
		g.forward_time(44)
		check(grounded() and absf(g.girl.position.z-origin.z)>4.,"terrain landing")
	g.action("jump")
	g.forward_time(10)
	g.action("meditate")
	g.action("begin")
	space()
	check(g.meditation.scene=="paused" and not g.airborne,"meditation keeps Space")
	g.action("leave")
	check(grounded(),"return to ground")
	place(1.41,-8.)
	g.action("jump")
	g.forward_time(15)
	g.action("home")
	g.action("yard")
	check(grounded(),"reset on home")
	var star=g.valley.blooms[3]
	place(star.position.x,star.position.z)
	g.got=3
	g.done=false
	star.visible=true
	g.action("jump")
	g.forward_time(18)
	check(g.got==4 and g.mode=="walk","collect final light in air")
	g.forward_time(32)
	check(g.mode=="end" and grounded(),"ending waits for touchdown")
	print("Total failures ",fails)
	await preload("fixture.gd").finish(self,fails)
