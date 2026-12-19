extends SceneTree
var game
var frame = 0

func _initialize():
	game = load("res://Light.tscn").instantiate()
	game.PATH="user://window_capture.ini"
	preload("fixture.gd").player(game.PATH)
	root.add_child.call_deferred(game)

func _process(_dt):
	if not game.started:return false
	frame += 1
	match frame:
		1:game.action("meditate")
		12:game.action("sound2")
		39:game.action("guide3")
		52:game.action("voice1")
		263:game.action("voice2")
		459:
			game.action("language")
			game.action("guide1")
		630:game.action("voice1")
		821:
			game.action("voice0")
			game.action("language")
			game.action("guide3")
			game.action("sound1")
			for control in game.ui.get_children():
				if control is HSlider:control.value=52
			game.action("length5")
		857:
			game.action("voice1")
			game.action("begin")
		989:game.action("dark")
		1302:
			var key=InputEventKey.new()
			key.pressed=true
			key.keycode=KEY_SPACE
			root.push_input(key,true)
		1412:game.action("pause")
		1424:
			game.meditation.stop_audio()
			for p in [game.music,game.rain,game.birds,game.chime]:p.stop()
		1437:quit()
	return false
