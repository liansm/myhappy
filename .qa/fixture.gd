extends RefCounted

# Start each test run with its own fresh legacy fixture, never the player's slot.
static func reset(path: String, fixture = ConfigFile.new()):
	if not path.begins_with("user://") or path.get_file().to_lower() == "light.ini" or ".." in path:
		push_error("Invalid fixture path")
		return false
	for kind in ["progress", "settings"]:
		for suffix in [".json", ".json.bak", ".json.tmp"]:
			var file = path.get_basename() + "." + kind + suffix
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
	return fixture.save(path) == OK

# Returning player fixture for gameplay tests that start beyond the creation screen.
static func player(path: String, fixture = ConfigFile.new()):
	if not reset(path, fixture): return
	var store = preload("res://Core/SaveStore.gd").new()
	var look = preload("res://Characters/Look.gd")
	store.open(path)
	var slots = []
	for i in 3:
		slots.append(look.read(store.progress.appearance.get("slot%d" % i, look.SEEDS[i])))
	var result = store.save_character("小雨", int(store.progress.appearance.active), 0, slots)
	assert(result == OK)

# Allow the dummy audio driver to retire playing streams before engine teardown.
static func finish(tree, code):
	for player in tree.root.find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	await tree.create_timer(.55).timeout
	tree.quit(code)
