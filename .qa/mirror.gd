extends SceneTree
var game
var errors=0
var path="user://mirror_test.ini"

func _initialize():
	call_deferred("test")

func check(ok,label):
	if not ok:
		errors+=1
		printerr("FAIL ",label)
	else:print("PASS ",label)

func enter():
	game=load("res://Light.tscn").instantiate()
	game.PATH=path
	root.add_child(game)
	game.debug_shots=true
	game.forward_time(52)
	await process_frame

func mouse(pos,down):
	var event=InputEventMouseButton.new()
	event.position=pos
	event.global_position=pos
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	root.push_input(event,true)

func move(at,offset):
	var motion=InputEventMouseMotion.new()
	motion.position=at
	motion.global_position=at
	motion.relative=offset
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)

func click(title):
	for child in game.ui.get_children():
		if child is Button and child.text==title:
			var at=child.position+child.size/2
			mouse(at,true)
			mouse(at,false)
			return
	check(false,title)

func test():
	var before=ConfigFile.new()
	before.set_value("play","lit",true)
	before.set_value("play","mute",true)
	preload("fixture.gd").player(path,before)
	await enter()
	await game.shot("mirror_title")
	click("角色捏脸")
	await process_frame
	check(game.mode=="edit","title button")
	if game.mode!="edit":quit(1);return
	game.forward_time(6)
	await game.shot("mirror_default")
	var s=game.ui.get_node("Adjust_jaw")
	var center=s.position+s.size/2
	mouse(center,true)
	move(center+Vector2(89,0),Vector2(89,0))
	mouse(center+Vector2(89,0),false)
	check(game.girl.style.jaw>72,"drag slider")
	var c=Vector2(346,364)
	mouse(c,true)
	move(c+Vector2(92,0),Vector2(92,0))
	mouse(c+Vector2(92,0),false)
	check(abs(game.turning)>.4,"drag preview")
	click("回正")
	check(game.turning==0.,"reset yaw")
	click("造型  02")
	click("五官")
	game.forward_time(13)
	await game.shot("mirror_eyes")
	click("造型  03")
	click("发型")
	game.forward_time(10)
	await game.shot("mirror_hair")
	click("预览初遇")
	game.forward_time(5)
	await game.shot("mirror_sad")
	click("随机捏脸")
	check(game.drafts[2]!=game.looks[2],"random")
	click("恢复原版")
	check(game.girl.style==game.looks[0],"restore default")
	click("取消")
	check(game.mode=="title" and game.girl.style.jaw==50,"cancel")
	click("角色捏脸")
	click("造型  02")
	game.adjust_face("width",75)
	click("雀斑")
	click("发型")
	var swatch=game.ui.get_node("hair6")
	var point=swatch.position+swatch.size/2
	mouse(point,true)
	mouse(point,false)
	game.forward_time(15)
	check(game.girl.style.hair==6 and game.girl.mat("414576").albedo_color==Color.WHITE,"white hair swatch")
	await game.shot("white_hair")
	var expected=game.girl.style.duplicate()
	click("保存并使用")
	check(game.active_look==1 and game.mode=="title" and game.girl.style.width==75,"save")
	game.queue_free()
	await process_frame
	await process_frame
	await enter()
	check(game.active_look==1 and game.girl.style==expected and game.saved and game.mute,"restart and preserve story")
	click("重温故事")
	game.forward_time(26)
	check(game.mode=="story" and game.girl.style==expected,"story")
	await game.shot("white_rain")
	for i in 5:game.action("choice0")
	game.forward_time(122)
	await game.shot("white_sun")
	for i in 2:game.action("choice0")
	game.forward_time(190)
	game.action("auto")
	game.forward_time(212)
	await game.shot("mirror_walk")
	check(game.mode=="walk" and not game.indoors and game.girl.style==expected,"outdoors")
	game.opening()
	game.action("edit")
	for k in [0,100]:
		for prop in game.Look.SLIDERS:game.adjust_face(prop,k)
		game.action("skin"+str(5 if k else 1))
		game.forward_time(5)
		await game.shot("mirror_edge"+str(k))
	print("MIRROR CHECKS ",errors," errors")
	await preload("fixture.gd").finish(self,1 if errors else 0)
