extends "res://UI/Screen.gd"

# Keep the current scene, camera and controls intact while choosing a language.
func render():
	clear()
	show()
	var shade = Button.new()
	shade.focus_mode = FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		shade.add_theme_stylebox_override(state, style("07112899", "00000000", 0))
	place(shade, 0, 0, width, height)
	shade.mouse_filter = MOUSE_FILTER_STOP
	shade.pressed.connect(func(): picked.emit(""))
	var x = (width - 462) * .5
	var y = (height - 308) * .5
	panel(x, y, 462, 308, "10213efc", "f5d295aa", 30).mouse_filter = MOUSE_FILTER_STOP
	sparkle(x+45, y+54, 14)
	text("语言   /   Language", x+72, y+23, 250, 60, 24, GOLD)
	button("", t("返回"), x+330, y+29, 103, 50, false, 18)
	var english = TranslationServer.get_locale() == "en"
	var zh = button("zh", "简体中文", x+36, y+105, 390, 68, not english, 23)
	var en = button("en", "English", x+36, y+194, 390, 68, english, 23)
	for option in [zh, en]:
		option.focus_mode = FOCUS_ALL
		option.add_theme_stylebox_override("focus", style("00000000", GOLD, 34))
	(en if english else zh).grab_focus()
