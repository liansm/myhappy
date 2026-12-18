extends RefCounted

# Start each test run with its own fresh legacy fixture, never the player's slot.
static func reset(path: String, fixture = ConfigFile.new()):
	if not path.begins_with("user://") or path.get_file().to_lower() == "light.ini" or ".." in path:
		push_error("Invalid fixture path")
		return
	for kind in ["progress", "settings"]:
		for suffix in [".json", ".json.bak", ".json.tmp"]:
			var file = path.get_basename() + "." + kind + suffix
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
	fixture.save(path)

# Allow the dummy audio driver to retire playing streams before engine teardown.
static func finish(tree, code):
	for player in tree.root.find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	await tree.create_timer(.55).timeout
	tree.quit(code)
