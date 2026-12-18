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
		10:game.action("preview")
		139:game.action("guide3")
		180:game.action("voice1")
		360:game.action("sound1")
		534:game.action("voice2")
		718:game.action("sound2")
		820:game.action("voice0")
		856:game.action("guide2")
		886:game.action("length0")
		925:
			game.action("voice1")
			game.action("begin")
		1400:game.action("pause")
		1410:
			game.meditation.stop_audio()
			for p in [game.music, game.rain, game.birds, game.chime]:p.stop()
		1422:quit()
	return false
