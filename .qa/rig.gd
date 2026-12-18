extends SceneTree
const Fixture = preload("fixture.gd")
var errors = 0

func _initialize():
	call_deferred("run")

func check(ok,label):
	if not ok: errors+=1
	print("PASS " if ok else "FAIL ",label)

func run():
	var g=load("res://Light.tscn").instantiate()
	g.PATH="user://rig_test.ini"
	Fixture.player(g.PATH)
	root.add_child(g)
	g.debug_shots=true
	var hero=g.girl
	var rig=hero.rig
	var profile=SkeletonProfileHumanoid.new()
	var mapped=true
	for i in profile.bone_size:
		if not profile.is_required(i):continue
		var bone=rig.find_bone(profile.get_bone_name(i))
		if bone<0 or rig.get_bone_parent(bone)!=rig.find_bone(profile.get_bone_parent(i)):mapped=false
	check(mapped,"humanoid bone hierarchy")
	check(rig.body.skin.get_bind_count()==rig.get_bone_count(),"skin bind count")
	var weighted=0
	var valid=true
	for surface in rig.body.mesh.get_surface_count():
		var weights=rig.body.mesh.surface_get_arrays(surface)[Mesh.ARRAY_WEIGHTS]
		for j in range(0,weights.size(),4):
			if absf(weights[j]+weights[j+1]-1.)>.001:valid=false
			if weights[j+1]>.01:weighted+=1
	check(valid and weighted>50,"blended weights "+str(weighted))
	g.forward_time(55)
	await g.shot("rig_title")
	g.action("yard")
	g.forward_time(90)
	var origin=hero.position
	var key=InputEventKey.new()
	key.keycode=KEY_G
	key.pressed=true
	root.push_input(key,true)
	g.forward_time(47)
	check(hero.gesture=="wave","G starts wave")
	var hand=rig.get_bone_global_pose(rig.find_bone("RightHand")).origin
	check(hand.y>1.35 and hand.x<-.20,"wrist lifted "+str(hand))
	check(hero.position.is_equal_approx(origin),"stationary greeting")
	await g.shot("wave_ui")
	g.ui.visible=false
	g.cam.position=hero.position+Vector3(-.22,1.38,2.68)
	g.cam.look_at(hero.position+Vector3(0,.94,0))
	g.cam.fov=45.
	await g.shot("wave")
	g.forward_time(125)
	check(hero.gesture=="" and absf(hero.arms[0][2].rotation.y)<.001,"restored wrist")
	g.ui.visible=true
	for button in g.ui.find_children("*","Button",true,false):
		if button.text!="挥手":continue
		for down in [true,false]:
			var click=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.position=button.get_global_rect().get_center()
			click.pressed=down
			root.push_input(click,true)
	g.forward_time(35)
	check(hero.gesture=="wave","greeting button starts wave")
	g.action("jump")
	g.forward_time(8)
	check(hero.gesture=="" and g.airborne,"jump interrupts wave")
	g.forward_time(61)
	g.action("wave")
	g.stick_pos=Vector2.UP
	g.forward_time(8)
	check(hero.gesture=="","walking interrupts wave")
	g.stick_pos=Vector2.ZERO
	g.forward_time(40)
	g.girl.position=g.valley.layout.stops[1]
	g.forward_time(3)
	g.action("interact")
	g.forward_time(23)
	check(hero.gesture=="nod","water triggers nod")
	g.action("meditate")
	check(hero.gesture=="","meditation cancels gesture")
	g.action("leave")
	g.girl.position=g.valley.layout.stops[3]
	g.forward_time(3)
	g.action("interact")
	g.forward_time(23)
	check(hero.gesture=="nod" and g.valley.village.lit[0],"first lamp triggers nod")
	g.forward_time(60)
	g.action("interact")
	g.forward_time(12)
	check(hero.gesture=="","already lit lamp does not trigger nod")
	await Fixture.finish(self,errors)
