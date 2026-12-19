extends SceneTree
const FOLDER = "res://../Exports/Data"

func _initialize():
	call_deferred("run")

func run():
	var directory = ProjectSettings.globalize_path(FOLDER).simplify_path()
	var world = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("world.json")))
	if not world is Dictionary or world.get("format") != 2 or world.get("character") != "../Characters/xiaoman.glb":
		printerr("FAIL invalid world manifest")
		quit(1)
		return
	var files = [world.character, world.bookshop, world.mill.file, world.tree.file, world.bed_model]
	for house in world.houses.values():
		files.append(house.file)
	for tree in world.trees:
		files.append(tree.file)
	for kind in ["garden", "quality", "dialogues", "letters"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join(kind+".json")))
		if data != load("res://Data/"+kind+".json").data:
			printerr("FAIL data ",kind)
			quit(2)
			return
	for plant in preload("res://Data/garden.json").data.plants:
		if world.plants.get(plant.id) != "../Environment/" + plant.model + ".glb":
			printerr("FAIL plant mapping ", plant.id)
			quit(2)
			return
		files.append(world.plants[plant.id])
	for filename in files:
		if filename != world.character and filename != "../Environment/" + filename.get_file():
			printerr("FAIL model location ", filename)
			quit(3)
			return
		var doc = GLTFDocument.new()
		var state = GLTFState.new()
		if doc.append_from_file(directory.path_join(filename).simplify_path(),state) != OK:
			printerr("FAIL load ",filename)
			quit(3)
			return
		var node = doc.generate_scene(state)
		if not node or node.find_children("*","MeshInstance3D",true,false).is_empty():
			printerr("FAIL mesh ",filename)
			quit(4)
			return
		if filename == world.character:
			var players = node.find_children("*","AnimationPlayer",true,false)
			var rigs = node.find_children("*","Skeleton3D",true,false)
			if players.size() != 1 or rigs.size() != 1 or rigs[0].find_bone("RightHand") < 0:
				printerr("FAIL character skeleton or animation player")
				quit(5)
				return
			for mesh in node.find_children("*","MeshInstance3D",true,false):
				if not mesh.skin or mesh.skin.get_bind_count() != rigs[0].get_bone_count():
					printerr("FAIL unbound mesh ",mesh)
					quit(5)
					return
			var player = players[0]
			for clip in ["Idle","Walk","Run","Wave","Nod","Jump"]:
				if not player.has_animation(clip) or player.get_animation(clip).get_track_count() < 20:
					printerr("FAIL missing tracks ",clip)
					quit(5)
					return
			root.add_child(node)
			if not check_motion(player, rigs[0]):
				printerr("FAIL greeting or animation transition")
				quit(6)
				return
		node.free()
	print("PASS reimported ",files.size()," GLBs, avatar animations and data")
	quit()

func check_motion(player, rig):
	var wrist = rig.find_bone("RightHand")
	var brow = rig.find_bone("BrowR")
	var mouth = rig.find_bone("Smile")
	if brow < 0 or mouth < 0: return false
	player.play("Wave")
	player.seek(.8, true)
	var hand = rig.get_bone_global_pose(wrist).origin
	var smile = rig.get_bone_pose_scale(mouth).y
	var lifted = rig.get_bone_pose_position(brow).y
	player.play("Idle")
	player.seek(.2, true)
	var resting = rig.get_bone_global_pose(wrist).origin
	var neutral = rig.get_bone_pose_scale(mouth).y
	var lowered = rig.get_bone_pose_position(brow).y
	print("Reimported wrist heights ", hand.y, " / ", resting.y, " mouth scales ", smile, " / ", neutral, " brow lift ", lifted - lowered)
	return hand.y > 1.35 and resting.y < 1.0 and smile > neutral + .3 and lifted > lowered + .006
