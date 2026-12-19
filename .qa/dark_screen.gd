extends SceneTree
const Fixture=preload("fixture.gd")
var g
var m
var failures=0

func _initialize():call_deferred("test")

func check(ok,label):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func hit(title):
	for child in g.ui.get_children():
		if child is Button and child.text==title:
			for down in [true,false]:
				var e=InputEventMouseButton.new()
				e.button_index=MOUSE_BUTTON_LEFT
				e.pressed=down
				e.position=child.get_global_rect().get_center()
				e.global_position=e.position
				root.push_input(e,true)
			return
	check(false,"missing button "+title)

func press(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	root.push_input(e,true)

func test():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://dark_screen_test.ini"
	Fixture.player(g.PATH)
	root.add_child(g)
	g.debug_shots=true
	await process_frame
	m=g.meditation
	g.action("meditate")
	g.action("sound1")
	for control in g.ui.get_children():
		if control is HSlider:control.value=52
	g.action("guide3")
	g.action("voice1")
	g.action("length0")
	g.action("begin")
	var original_mode=Input.mouse_mode
	var shade=m.curtain
	await g.shot("dark_start")
	hit("黑屏聆听")
	g.simulate(.5)
	check(shade.visible and shade.opacity>0. and shade.opacity<1. and m.scene=="playing","fade out")
	g.simulate(.6)
	await g.shot("dark_black")
	var pic=root.get_texture().get_image()
	var dark=true
	var lit=0
	for x in range(0,pic.get_width(),5):
		for y in range(0,pic.get_height(),5):
			var c=pic.get_pixel(x,y)
			if c.r+c.g+c.b>.0001:
				if absf(x-pic.get_width()*.5)>pic.get_width()*.25 or absf(y-pic.get_height()*.5)>pic.get_height()*.32:dark=false
				else:lit+=1
	check(dark and lit>100 and root.disable_3d and shade.visible,"only the central readout remains visible, 3D disabled")
	check(m.fire!=null and m.clock_label.text=="00:59" and not m.cue_label.text.is_empty(),"dark fireplace with timer and guidance")
	var center=Vector2i(m.fire.get_viewport_transform()*m.fire.get_global_transform()*Vector2(96,96))
	g.simulate(.45)
	await g.shot("dark_fire")
	var next=root.get_texture().get_image()
	var changed=0
	for x in range(center.x-32,center.x+32):
		for y in range(center.y-32,center.y+32):
			if absf(pic.get_pixel(x,y).g-next.get_pixel(x,y).g)>.1:changed+=1
	check(changed>30,"flames move inside the rings")
	g.refresh()
	g.simulate(9.1)
	check(m.elapsed>10 and m.players[1].playing and not m.players[1].stream_paused and m.narration.stream.resource_path.ends_with("zh0_25.ogg") and shade.visible,"clock, voice and ambience continue through HUD refresh")
	await g.shot("dark_kindness")
	press(KEY_SPACE)
	check(m.scene=="playing" and shade.waking and not root.disable_3d,"space wakes without pause")
	g.simulate(.39)
	await g.shot("dark_wake")
	g.simulate(1.1)
	check(not shade.visible and Input.mouse_mode==original_mode and not m.cue_label.text.is_empty(),"restore cursor and subtitle")
	for key in [KEY_ESCAPE,KEY_K,KEY_ENTER,KEY_SHIFT]:
		g.action("dark")
		g.simulate(1.)
		press(key)
		g.simulate(1.3)
		check(not shade.visible and g.mode=="meditation" and m.scene=="playing","wake "+str(key))
	hit("黑屏聆听")
	g.simulate(1.)
	hit("退出冥想")
	g.simulate(1.5)
	check(g.mode=="meditation" and not shade.visible,"no click-through")
	g.action("dark")
	g.simulate(.4)
	var tap=InputEventScreenTouch.new()
	tap.pressed=true
	tap.position=Vector2(66,48)
	root.push_input(tap,true)
	g.simulate(1.3)
	check(g.mode=="meditation" and not shade.visible,"touch during fade")
	g.action("dark")
	g.simulate(1.1)
	m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	g.simulate(1.4)
	check(g.mode=="meditation" and not shade.visible,"Android back wakes")
	g.action("dark")
	g.simulate(1.)
	var time=m.elapsed
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.simulate(1.)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(m.scene=="playing" and m.elapsed>time and shade.visible and not shade.waking and root.disable_3d and not m.players[1].stream_paused,"focus change keeps dark listening active")
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	time=m.elapsed
	g.simulate(1.)
	check(m.scene=="paused" and not shade.visible and m.elapsed==time and not root.disable_3d,"system suspension restores screen and pauses")
	g.action("adjust")
	g.action("language")
	g.action("guide0")
	g.action("sound2")
	g.action("begin")
	g.action("time")
	hit("Dark screen")
	g.simulate(1.3)
	check(not m.clock_label.visible and m.cue_label.text=="" and m.fire==null and shade.visible,"hidden time, no guide and rain respected in dark mode")
	g.simulate(60.)
	g.simulate(1.5)
	check(m.scene=="done" and not root.disable_3d and not shade.visible and not m.narration.playing,"ending wakes automatically")
	g.action("again")
	g.action("begin")
	g.action("dark")
	g.simulate(1.1)
	g.action("leave")
	check(g.mode=="title" and not root.disable_3d and not shade.visible and Input.mouse_mode==original_mode,"exit resets all")
	print("Black screen failures ",failures)
	await Fixture.finish(self,failures)
