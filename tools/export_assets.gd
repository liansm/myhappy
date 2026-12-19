extends SceneTree

# Run with Godot --path Light --script <absolute path to this file>.
# Output lives outside res:// so importing the project never duplicates its own exports.
const Game = preload("res://Light.gd")
const ENVIRONMENT = "Environment"
var directory = ProjectSettings.globalize_path(Game.EXPORT_ROOT).simplify_path()
var data_dir = directory.path_join("Data")
var environment_dir = directory.path_join(ENVIRONMENT)
var errors = 0

func _initialize():
	call_deferred("run")

func xyz(point):
	return [snappedf(point.x, 0.0001), snappedf(point.y, 0.0001), snappedf(point.z, 0.0001)]

func write_json(filename, data):
	var file = FileAccess.open(data_dir.path_join(filename), FileAccess.WRITE)
	if file == null:
		errors += 1
		return
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()

func model(node, filename, excluded=[]):
	# Preserve pivots. Bake the tint of Godot-only canopy shaders into a plain material.
	var asset = node.duplicate(0)
	var children = asset.get_children()
	for piece in excluded:
		children[piece.get_index()].free()
	asset.name = filename
	asset.transform = Transform3D.IDENTITY
	for part in asset.find_children("*", "MeshInstance3D", true, false):
		if part.material_override is ShaderMaterial:
			var plain = StandardMaterial3D.new()
			plain.albedo_color = part.material_override.get_shader_parameter("tint")
			part.material_override = plain
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	var result = doc.append_from_scene(asset, state)
	if result == OK:
		result = doc.write_to_filesystem(state, environment_dir.path_join(filename + ".glb"))
	if result != OK:
		push_error("Export failed: " + filename)
		errors += 1
	asset.free()
	return "../" + ENVIRONMENT.path_join(filename + ".glb")

func run():
	for path in [data_dir, environment_dir]:
		if DirAccess.make_dir_recursive_absolute(path) != OK:
			push_error("Cannot create " + path)
			quit(1)
			return
	var game = load("res://Light.tscn").instantiate()
	game.PATH = ""
	game.debug_shots = true
	root.add_child(game)
	var land = game.valley.meadow
	var village = game.valley.village
	var layout = game.valley.layout
	var info = {
		# Paths in the manifest are relative to Data/world.json.
		"format": 2, "character": "../" + Game.CHARACTER_FILE, "plants": {},
		"units": "metres", "axes": "right-handed, Y up, forward -Z",
		"spawn": xyz(layout.spawn), "yard_arrival": xyz(layout.stops[0]),
		"sun_degrees": xyz(layout.sun_angles), "grass_density": layout.density,
		"tree": {"at": xyz(layout.tree), "arrival": xyz(layout.stops[1])},
		"mill": {"file": model(land.mill_root, "windmill"), "at": xyz(layout.mill),
			"arrival": xyz(layout.stops.back()), "scale": layout.mill_scale},
		"plots": {}, "houses": {}, "roads": [], "trees": []
	}
	for i in village.cottages.size():
		var id = village.catalog.neighbors[i].id
		info.houses[id] = {"file": model(village.cottages[i], id), "at": xyz(layout.homes[i]),
			"arrival": xyz(layout.stops[3+i]), "lamp": xyz(layout.lamps[i])}
	for i in layout.plots.size():
		info.plots[village.catalog.plots[i]] = {"at": xyz(layout.plots[i]), "arrival": xyz(layout.plot_stops[i])}
	for road in layout.roads:
		info.roads.append(road.map(xyz))
	for i in village.groves.size():
		var tree = village.groves[i]
		info.trees.append({"file": model(tree,"tree_%02d" % (i+1)), "at": xyz(tree.position)})
	info.bed_model = model(village.beds[0], "seed_bed", [village.garden_props[0]])
	for i in village.catalog.plants.size():
		village.sprout(1, i)
		var plant = village.catalog.plants[i]
		info.plants[plant.id] = model(village.plants[1], plant.model)
	info.bookshop = model(game.valley.inside, "bookshop")
	# Only the static canopy and trunk belong to the reusable tree.
	info.tree.file = model(village.tree_root, "wish_tree", village.fruit)
	if game.write_model() != OK:
		errors += 1
	write_json("world.json",info)
	for data in ["garden", "dialogues", "quality", "letters"]:
		write_json(data+".json", load("res://Data/"+data+".json").data)
	print("World assets ", directory, " failures ", errors)
	quit(errors)
