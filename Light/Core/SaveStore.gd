extends RefCounted

# The legacy numbers are fixed to the release that wrote them, independent of catalog order.
const OLD_PLANTS = ["plant_sunflower", "plant_bluebell", "plant_pumpkin"]
const OLD_HOMES = ["xingtao", "qinghe", "ziteng"]
const OLD_PLOTS = ["plot_01", "plot_02", "plot_03"]
const Profile = preload("res://Core/CharacterProfile.gd")
const Garden = preload("res://Gameplay/Garden.gd")
const PROGRESS_VERSION = 3
const SETTINGS_VERSION = 1

var progress: Dictionary
var settings: Dictionary
var stem: String
var locked := {}
var recovered := {}
var failed := {}

func defaults():
	# Read-only in-memory defaults for model exports, never read player data.
	progress = _progress_from(ConfigFile.new())
	settings = _settings_from(ConfigFile.new())
	locked = {"progress": true, "settings": true}

func open(legacy_path: String):
	stem = legacy_path.get_basename()
	locked.clear()
	recovered.clear()
	failed.clear()
	var old = ConfigFile.new()
	var migrate = false
	for kind in ["progress", "settings"]:
		var path = stem + "." + kind + ".json"
		if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
			migrate = true
	if migrate and FileAccess.file_exists(legacy_path) and old.load(legacy_path) != OK:
		push_warning("Could not read legacy save. Original left untouched.")
		for kind in ["progress", "settings"]:
			var path = stem + "." + kind + ".json"
			if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
				locked[kind] = true
	progress = _load("progress", _progress_from(old))
	settings = _load("settings", _settings_from(old))
	# Old saves only had a per-session meditation language.
	if settings.get("language") not in ["zh", "en"]:
		settings.language = "zh"

func _progress_from(old: ConfigFile) -> Dictionary:
	var garden = {
		"started_at": old.get_value("garden", "start", 0.0),
		"care": old.get_value("garden", "care", 0.0),
		"plants": {}, "lamps": {}, "bag": Garden.starter_bag(), "window_item": ""
	}
	for i in OLD_PLOTS.size():
		var kind = int(old.get_value("garden", "plant%d" % i, -1))
		if kind >= 0 and kind < OLD_PLANTS.size():
			garden.plants[OLD_PLOTS[i]] = {
				"id": OLD_PLANTS[kind], "planted_at": old.get_value("garden", "sown%d" % i, 0.0)
			}
		if old.get_value("garden", "lamp%d" % i, false):
			garden.lamps[OLD_HOMES[i]] = true
	var appearance = {"active": old.get_value("appearance", "active", 0)}
	for i in 3:
		var key = "slot%d" % i
		if old.has_section_key("appearance", key):
			appearance[key] = old.get_value("appearance", key)
	return {"save_version": PROGRESS_VERSION, "character": {}, "story": {"lit": old.get_value("play", "lit", false)},
		"appearance": appearance, "garden": garden}

func _settings_from(old: ConfigFile) -> Dictionary:
	var result = {"save_version": SETTINGS_VERSION, "mute": old.get_value("play", "mute", false),
		"language": "zh", "music": {}, "meditation": {}}
	for section in ["music", "meditation"]:
		if old.has_section(section):
			for key in old.get_section_keys(section):
				result[section][key] = old.get_value(section, key)
	return result

func _load(kind: String, initial: Dictionary) -> Dictionary:
	var path = stem + "." + kind + ".json"
	var found = false
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		found = true
		var parser = JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate)) != OK:
			continue
		var record = parser.data
		if not record is Dictionary:
			continue
		# Upgrade v0.7 in memory. The original remains available until a successful save.
		var version = PROGRESS_VERSION if kind == "progress" else SETTINGS_VERSION
		if kind == "progress" and record.get("save_version") == 1:
			record.save_version = 2
			record.character = {}
		if kind == "progress" and record.get("save_version") == 2 and record.get("garden") is Dictionary:
			record.save_version = PROGRESS_VERSION
			record.garden.bag = Garden.starter_bag()
			record.garden.window_item = ""
		if record.has("save_version") and record.save_version != version:
			break # Don't roll a newer save back to an older backup.
		if not _valid(kind, record):
			continue
		if candidate != path:
			recovered[kind] = true
			push_warning("Reading backup of " + path)
		return record
	if found:
		locked[kind] = true
		push_warning("Unrecognized save. Writes disabled for " + path)
	elif not locked.has(kind):
		if not _valid(kind, initial):
			locked[kind] = true
			return _progress_from(ConfigFile.new()) if kind == "progress" else _settings_from(ConfigFile.new())
		_write(kind, initial)
	return initial

func _valid(kind: String, record: Dictionary) -> bool:
	if record.get("save_version") != (PROGRESS_VERSION if kind == "progress" else SETTINGS_VERSION):
		return false
	if kind == "settings":
		if not (record.get("music") is Dictionary and record.get("meditation") is Dictionary and record.get("mute") is bool):
			return false
		if not record.music.get("repeat", false) is bool:
			return false
		for value in record.meditation.values() + [record.music.get("volume", 76)]:
			if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
				return false
		return true
	if not Profile.valid(record.get("character")):
		return false
	var garden = record.get("garden")
	if not (record.get("story") is Dictionary and record.story.get("lit") is bool and record.get("appearance") is Dictionary):
		return false
	if not (garden is Dictionary and garden.get("plants") is Dictionary and garden.get("lamps") is Dictionary):
		return false
	if typeof(record.appearance.get("active", 0)) not in [TYPE_FLOAT, TYPE_INT]:
		return false
	for lit in garden.lamps.values():
		if not lit is bool:
			return false
	for key in ["started_at", "care"]:
		if typeof(garden.get(key)) not in [TYPE_FLOAT, TYPE_INT] or garden[key] < 0:
			return false
	return Garden.valid_items(garden)

func has_legacy_progress() -> bool:
	var garden = progress.garden
	return progress.story.lit or progress.appearance.size() > 1 or garden.started_at > 0 \
		or not garden.plants.is_empty() or not garden.lamps.is_empty()

# Commit identity and all three looks together. Garden state stays shared with the live scene.
func save_character(label: String, selected: int, outfit: int, looks: Array) -> Error:
	if not Profile.name_error(label).is_empty() or selected < 0 or selected >= Profile.AVATARS.size() \
		or outfit < 0 or outfit >= Profile.OUTFITS.size() or looks.size() != Profile.AVATARS.size():
		return ERR_INVALID_DATA
	var next = progress.duplicate()
	next.character = Profile.create(progress.character, label, selected, outfit)
	next.appearance = {"active": selected}
	for i in looks.size():
		next.appearance["slot%d" % i] = looks[i].duplicate()
	var error = _write("progress", next)
	if error == OK:
		progress = next
	return error

# Debits, harvests and the windowsill must reach disk together before updating the scene.
func save_garden(garden: Dictionary) -> Error:
	var next = progress.duplicate()
	next.garden = garden
	var error = _write("progress", next)
	if error == OK:
		progress = next
	return error

func save_progress() -> Error:
	return _write("progress", progress)

func save_settings() -> Error:
	return _write("settings", settings)

func _write(kind: String, data: Dictionary) -> Error:
	var result = _commit(kind, data)
	if result == OK:
		failed.erase(kind)
	else:
		failed[kind] = result
	return result

func _commit(kind: String, data: Dictionary) -> Error:
	if locked.has(kind) or not _valid(kind, data):
		return ERR_INVALID_DATA
	var path = stem + "." + kind + ".json"
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t", true, true))
	file.flush()
	var error = file.get_error()
	file.close()
	if error != OK:
		return error
	# Preserve the last readable copy even after loading from a damaged primary.
	if FileAccess.file_exists(path) and not recovered.has(kind):
		error = DirAccess.copy_absolute(path, path + ".bak")
		if error != OK:
			return error
	error = DirAccess.rename_absolute(path + ".tmp", path)
	if error == OK:
		recovered.erase(kind)
	return error
