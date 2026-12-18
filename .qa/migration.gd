extends SceneTree
const Store = preload("res://Core/SaveStore.gd")
const Garden = preload("res://Gameplay/Garden.gd")
const Fixture = preload("fixture.gd")
const SLOT = "user://migration_test.ini"
const PROFILE = "user://migration_test.progress.json"
const SETTINGS = "user://migration_test.settings.json"
var failures = 0

func check(value, label):
	if not value:
		failures += 1
	print("PASS " if value else "FAIL ", label)

func put(path, content):
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func _initialize():
	var ini = ConfigFile.new()
	ini.set_value("play", "mute", true)
	ini.set_value("play", "lit", true)
	ini.set_value("appearance", "slot2", {"jaw": 71, "hair": 6})
	ini.set_value("appearance", "active", 2)
	ini.set_value("music", "volume", 41)
	ini.set_value("meditation", "lang", 1)
	ini.set_value("garden", "start", 100)
	ini.set_value("garden", "care", 85)
	ini.set_value("garden", "lamp1", true)
	ini.set_value("garden", "plant0", 2)
	ini.set_value("garden", "sown0", 123)
	Fixture.reset(SLOT, ini)
	var original = FileAccess.get_file_as_string(SLOT)
	var store = Store.new()
	store.open(SLOT)
	var garden = Garden.new(store.progress.garden)
	check(store.progress.story.lit and store.progress.appearance.slot2.hair == 6 and store.progress.appearance.active == 2, "story and appearance")
	check(store.settings.mute and store.settings.music.volume == 41 and store.settings.meditation.lang == 1, "audio preferences")
	check(not store.progress.has("meditation") and not store.settings.has("appearance"), "separate settings")
	check(garden.is_lit("qinghe") and not garden.light_gate("qinghe") and not garden.light_gate("unknown"), "lights idempotent")
	check(garden.data.plants.plot_01.id == "plant_pumpkin" and garden.age(150) == 135, "stable ID and tree age")
	check(garden.growth("plot_01", 100) == 0 and garden.growth("plot_01", 179) == 1, "growth and clock rollback")
	check(not garden.sow("plot_01", "plant_sunflower", 145) and garden.sow("plot_02", "plant_bluebell", 145), "sow only once")
	check(store.save_progress() == OK, "write")
	store.open(SLOT)
	check(store.progress.garden.plants.plot_02.planted_at == 145 and FileAccess.get_file_as_string(SLOT) == original, "restart preserves changes and legacy file")
	store.progress.garden.care = 170
	check(store.save_progress() == OK, "backup")
	put(PROFILE, "{")
	store.open(SLOT)
	check(store.recovered.has("progress") and store.progress.garden.care == 85 and store.save_progress() == OK, "restore backup")
	var future = '{"save_version":99}'
	put(PROFILE, future)
	store.open(SLOT)
	check(store.save_progress() != OK and FileAccess.get_file_as_string(PROFILE) == future, "refuse downgrade")
	Fixture.reset(SLOT)
	DirAccess.remove_absolute(SLOT)
	print("Migration failures ", failures)
	quit(failures)
