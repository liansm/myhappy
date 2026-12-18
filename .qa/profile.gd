extends SceneTree
const Fixture=preload("fixture.gd")
const SLOT="user://creation_test.ini"
const SAVE="user://creation_test.progress.json"
var g
var errors=0

func _initialize(): call_deferred("test")

func check(ok,label):
	if not ok: errors+=1
	print("PASS " if ok else "FAIL ", label)

func enter():
	g=load("res://Light.tscn").instantiate()
	g.PATH=SLOT
	root.add_child(g)
	g.debug_shots=true
	g.forward_time(42)
	await process_frame

func close_game():
	for p in g.find_children("*","AudioStreamPlayer",true,false): p.stop()
	g.queue_free()
	await process_frame
	await process_frame

func click(label):
	for b in g.ui.get_children():
		if b is Button and (b.text==label or b.name==label):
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

func type_name(label):
	var field=g.ui.get_node("CharacterName")
	field.grab_focus()
	field.clear()
	field.insert_text_at_caret(label)
	check(field.text==label,"typed name")

func has_label(value):
	for item in g.ui.get_children():
		if item is Label and item.text==value: return true
	return false

func test():
	Fixture.reset(SLOT)
	await enter()
	check(g.nickname.is_empty(),"new player has no fixed name")
	await g.shot("create_title")
	click("创 建 角 色")
	g.forward_time(38)
	check(g.creator.stage=="pick","entry opens template picker")
	await g.shot("create_pick")
	click("Avatar1")
	click("Outfit1")
	g.forward_time(38)
	check(g.selected==1 and g.girl.outfit==1 and g.girl.scarf.visible,"template and scarf")
	await g.shot("create_grove")
	click("Avatar2")
	click("Outfit2")
	g.forward_time(22)
	check(g.selected==2 and g.girl.satchel.visible and not g.girl.scarf.visible,"satchel")
	await g.shot("create_berry")
	click("下一步   ·   捏脸")
	g.adjust_face("jaw",72)
	click("发型")
	click("hair6")
	g.forward_time(24)
	check(g.girl.style.jaw==72 and g.girl.style.hair==6,"live appearance")
	await g.shot("create_face")
	click("下一步  ·  取名")
	g.forward_time(16)
	await g.shot("create_name")
	click("预览角色")
	check(g.creator.stage=="name" and not g.creator.error.is_empty(),"empty name blocked")
	if g.creator.stage!="name":quit(1);return
	for invalid in ["   ","错 名","1234567890123","<name>","A/B"]:
		type_name(invalid)
		click("预览角色")
		check(g.creator.stage=="name" and not g.creator.error.is_empty(),"reject "+invalid)
	click("星野")
	check(g.creator.nickname=="星野","name suggestion")
	type_name("  沐曦Luna7  ")
	click("预览角色")
	g.forward_time(43)
	check(g.creator.stage=="confirm" and g.creator.nickname=="沐曦Luna7" and g.nickname=="","valid name trimmed and pending")
	await g.shot("create_confirm")
	click("上一步")
	check(g.creator.view.input.text=="沐曦Luna7","back retains name")
	click("上一步")
	click("上一步")
	check(g.girl.style.jaw==72 and g.girl.outfit==2,"back retains draft")
	click("取消")
	check(g.nickname=="" and g.girl.outfit==0 and g.girl.style.jaw==50,"cancel rolls back")
	click("创 建 角 色")
	click("Avatar1")
	click("Outfit1")
	click("下一步   ·   捏脸")
	g.adjust_face("jaw",75)
	click("下一步  ·  取名")
	type_name("初晴")
	click("预览角色")
	g.prefs.locked["progress"]=true
	click("确认并进入")
	check(g.nickname=="" and g.creator.stage=="confirm" and g.prefs.progress.appearance.active==0,"failed write is atomic")
	g.prefs.locked.erase("progress")
	click("确认并进入")
	g.forward_time(56)
	check(g.nickname=="初晴" and g.mode=="story" and has_label("初晴"),"story uses confirmed name")
	await g.shot("create_story")
	var id=g.prefs.progress.character.character_id
	check(id.length()==32 and g.prefs.progress.character.avatar_id=="hazel","local ID")
	g.action("home")
	await close_game()
	await enter()
	check(g.mode=="title" and g.nickname=="初晴" and g.girl.style.jaw==75 and g.girl.outfit==1,"restart restores character")
	await g.shot("profile_title")
	click("初晴   ·   角色档案")
	g.forward_time(26)
	await g.shot("profile_summary")
	click("修改名字")
	type_name("云舒")
	await process_frame
	var enter_key=InputEventKey.new()
	enter_key.keycode=KEY_ENTER
	enter_key.pressed=true
	root.push_input(enter_key,true)
	await process_frame
	check(g.creator.stage=="confirm" and g.nickname=="初晴","Enter previews without skipping confirmation")
	click("保存修改")
	check(g.nickname=="云舒" and g.prefs.progress.character.character_id==id,"rename keeps ID")
	click("云舒   ·   角色档案")
	click("换装与捏脸")
	click("Outfit2")
	click("下一步   ·   捏脸")
	click("下一步  ·  取名")
	click("预览角色")
	click("保存修改")
	check(g.girl.outfit==2 and g.prefs.progress.character.character_id==id,"change clothes keeps ID")
	click("去小院   ·   风铃原野")
	check(g.mode=="walk" and g.girl.outfit==2,"return to yard")
	await close_game()
	var old=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	old.erase("character")
	old.save_version=1
	old.garden.lamps.xingtao=true
	old.story.lit=true
	var f=FileAccess.open(SAVE,FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var untouched=FileAccess.get_file_as_string(SAVE)
	await enter()
	click("取名后直达小院")
	check(g.creator.legacy and g.creator.stage=="name" and g.girl.style.jaw==75,"v0.7 quick naming")
	await g.shot("legacy_name")
	click("取消")
	check(FileAccess.get_file_as_string(SAVE)==untouched,"legacy untouched until confirmed")
	g.action("yard")
	type_name("林间")
	click("预览角色")
	click("确认并进入")
	check(g.mode=="walk" and g.saved and g.valley.village.lit[0] and g.girl.style.jaw==75,"legacy yard and story")
	await close_game()
	await enter()
	check(g.nickname=="林间" and g.prefs.progress.save_version==g.prefs.PROGRESS_VERSION and g.saved and g.valley.village.lit[0],"upgraded profile restored")
	await close_game()
	Fixture.reset(SLOT)
	await enter()
	click("创建并直达小院")
	click("下一步   ·   捏脸")
	click("下一步  ·  取名")
	type_name("春夏秋冬风花雪月云海星辰")
	await process_frame
	click("预览角色")
	check(g.creator.stage=="confirm","maximum length")
	click("确认并进入")
	check(g.mode=="walk" and g.nickname=="春夏秋冬风花雪月云海星辰","first time create straight to yard")
	g.action("home")
	g.action("start")
	await g.shot("profile_long")
	print("Profile failures ",errors)
	await Fixture.finish(self,errors)
