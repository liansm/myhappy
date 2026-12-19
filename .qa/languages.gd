extends SceneTree
const Fixture = preload("fixture.gd")
const SLOT = "user://languages_test.ini"
var g
var failures = 0
var han = RegEx.new()

func _initialize():
	han.compile("[一-鿿]")
	call_deferred("test")

func check(ok, label):
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func enter():
	g = load("res://Light.tscn").instantiate()
	g.PATH = SLOT
	root.add_child(g)
	g.debug_shots = true
	g.forward_time(40)
	await process_frame

func click(title):
	var panel = g.languages if g.languages.visible else g.ui
	for b in panel.get_children():
		if b is Button and b.text == title and b.visible and not b.disabled:
			for down in [true, false]:
				var event = InputEventMouseButton.new()
				event.position = b.get_global_rect().get_center()
				event.global_position = event.position
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				root.push_input(event, true)
			return
	check(false, "No button " + title)

func has_text(value):
	for n in g.ui.get_children():
		if (n is Label or n is Button) and n.text == value: return true
	return false

func has_texture(code):
	for n in g.ui.get_children():
		if n is TextureRect and n.texture.resource_path.ends_with("title_" + code + ".svg"): return true
	return false

func english(page, panel = null):
	if panel == null: panel = g.ui
	for node in panel.get_children():
		if not (node is Label or node is Button) or not node.visible: continue
		if node.text in ["中文", "中", ""]: continue # Language controls
		check(not han.search(node.text), page + " untranslated " + node.text)
		if node is Label and node.autowrap_mode != TextServer.AUTOWRAP_OFF:
			check(node.get_line_count() <= 2 or node.size.y > 100, page + " wrapped " + node.text)
		if node.position.x + node.size.x > g.ui.width + 1:
			check(false, page + " offscreen " + node.text)

func test():
	Fixture.reset(SLOT)
	await enter()
	check(has_text("创 建 角 色") and has_texture("zh"), "Chinese by default")
	click("语言  ·  EN")
	check(g.languages.visible, "language picker")
	await g.shot("lang_menu")
	var esc = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc, true)
	check(not g.languages.visible and has_texture("zh"), "Esc dismisses without switching")
	click("语言  ·  EN")
	click("English")
	check(has_text("Create character") and has_texture("en"), "English UI and logo")
	await g.shot("lang_en")
	english("title")
	g.action("quality")
	english("quality")
	await g.shot("lang_quality")
	g.action("preset_balanced")
	click("Create character")
	english("pick")
	g.action("customize")
	for i in 3:
		g.action("tab"+str(i))
		english("face")
	g.action("save_face")
	english("naming")
	g.creator.view.set_name_text(g.creator, "?!")
	english("name error")
	g.creator.view.set_name_text(g.creator, "Rain")
	g.action("check_name")
	english("confirm")
	g.action("confirm_character")
	check(g.mode == "story", "story entered")
	english("story")
	await g.shot("lang_story")
	g.action("choice1")
	g.action("choice1")
	click("Language")
	click("简体中文")
	check(g.step == 2 and g.reply == 1 and has_text("捧起热茶"), "story progress survives switching")
	click("语言  ·  EN")
	click("English")
	check(has_text("Hold the cup"), "translated interaction")
	for i in 5:
		english("chapter")
		g.action("choice0")
	g.forward_time(130)
	english("walk")
	g.action("home")
	await g.shot("lang_profile")
	g.action("yard")
	g.forward_time(12)
	english("yard")
	await g.shot("lang_yard")
	var pos = g.girl.position
	click("中")
	g.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not g.languages.visible and has_text("Map"), "Android back closes only the picker")
	click("中")
	g.action("jump")
	g.forward_time(20)
	check(not g.airborne and pos == g.girl.position, "picker blocks movement")
	click("简体中文")
	check(g.mode == "walk" and has_text("原野地图"), "Chinese yard")
	click("EN")
	click("English")
	click("Walk")
	check(not g.running and has_text("Run"), "localized run button")
	click("Map")
	english("map")
	await g.shot("lang_map")
	g.action("close")
	g.action("bag")
	english("bag")
	await g.shot("lang_bag")
	g.action("bag_harvest")
	english("harvest")
	g.action("letters")
	english("letter preview")
	await g.shot("lang_intro")
	var state = g.trip.village.state
	for i in 3:
		var home = g.trip.village.catalog.neighbors[i]
		state.light_gate(home.id)
		g.action("neighbor" + str(i))
		for j in 3:
			var item = g.trip.village.catalog.plants[j].item_id
			state.data.bag[item] = 1
			check(state.give(home.id, item), "letter earned")
			g.action("gift" + str(j))
			english("reply")
			check(has_text("Dear Rain,"), "player name in letter")
			if i == 0 and j == 0: await g.shot("lang_reply")
			if i == 2 and j == 2: await g.shot("lang_reply9")
	g.action("close")
	click("中")
	click("简体中文")
	g.action("letters")
	g.action("neighbor2")
	g.action("gift2")
	check(has_text("月亮的另一面") and state.letter_count() == 9, "reread the same nine letters in Chinese")
	g.action("close")
	click("EN")
	click("English")
	g.action("lotus")
	english("music", g.lotus.panel)
	check(g.lotus.title() == "Heart Sutra", "music uses locale")
	g.lotus.action("close")
	g.action("meditate")
	english("meditation")
	g.action("guide1")
	g.action("voices")
	english("voice picker")
	g.action("voice3")
	g.action("use_voice")
	g.action("begin")
	g.simulate(.5)
	var m = g.meditation
	check(m.narration.stream.resource_path.ends_with("en2_00.ogg") and m.cue_label.text == m.Guide.LISTEN[0][1], "English captions and voice")
	await g.shot("lang_voice")
	g.action("leave")
	g.action("home")
	g.queue_free()
	await process_frame
	await process_frame
	await enter()
	check(g.prefs.settings.language == "en" and has_texture("en") and g.nickname == "Rain", "English after relaunch")
	g.prefs.progress.character.name = "返回"
	g.action("profile")
	check(has_text("返回"), "do not translate a player's name")
	g.action("cancel_create")
	g.action("meditate")
	check(g.meditation.voice == 3, "English voice restored")
	g.action("language")
	g.action("voice2")
	check(g.meditation.narration.stream.resource_path.ends_with("zh1_00.ogg"), "Chinese voice")
	g.action("leave")
	check(g.prefs.settings.language == "zh" and has_texture("zh"), "meditation selects global language")
	for bad in [null, "unknown"]:
		if bad == null: g.prefs.settings.erase("language")
		else: g.prefs.settings.language = bad
		g.prefs.save_settings()
		var store = g.SaveStore.new()
		store.open(SLOT)
		check(store.settings.language == "zh" and store.settings.meditation.voice_en == 3 and store.settings.meditation.voice_zh == 2, "old and unknown locales fall back safely")
	print("Language failures ", failures)
	await Fixture.finish(self, failures)
