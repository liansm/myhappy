extends SceneTree
const Fixture=preload("fixture.gd")
const SLOT="user://quality_test.ini"
var errors=0
var game

func _initialize():
	call_deferred("test")

func check(ok, label):
	if not ok: errors+=1
	print("PASS " if ok else "FAIL ",label)

func enter():
	game=load("res://Light.tscn").instantiate()
	game.PATH=SLOT
	root.add_child(game)
	game.debug_shots=true
	game.forward_time(24)
	await process_frame

func click(text):
	for child in game.ui.get_children():
		if child is Button and child.text.begins_with(text):
			child.pressed.emit()
			return
	check(false,"missing button "+text)

func test():
	Fixture.player(SLOT)
	await enter()
	click("画质")
	check(game.quality_menu,"open")
	await game.shot("quality")
	click("返回")
	check(not game.quality_menu,"close")
	var last=0
	var valley=game.valley
	for id in ["low","balanced","high","ultra"]:
		var preset=valley.Presets.data[id]
		click("画质")
		click(preset.name)
		var tufts=0
		var count=0
		for tile in valley.meadow.get_children():
			if tile is MultiMeshInstance3D:
				count+=1
				if tile.material_override==valley.meadow.grass_mat:
					tufts+=tile.multimesh.instance_count
		check(count==200 and tufts>last and valley.sun.directional_shadow_max_distance==preset.shadow_range and valley.village.tree_parts[0].visibility_range_end==preset.tree_range,id+" "+str(tufts))
		last=tufts
		game.action("yard")
		game.forward_time(64)
		await game.shot("field_"+id)
		game.action("home")
	click("画质")
	click("标准")
	game.queue_free()
	await process_frame
	await enter()
	check(game.valley.quality_id=="balanced","persist after restart")
	await Fixture.finish(self,errors)
