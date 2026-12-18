extends SceneTree
const Fixture = preload("fixture.gd")
var game
var frame = 0

func _initialize():
	game = load("res://Light.tscn").instantiate()
	game.PATH = "user://character_capture.ini"
	Fixture.reset(game.PATH)
	root.add_child.call_deferred(game)

func _process(_dt):
	if not game.started: return false
	frame += 1
	match frame:
		1: game.debug_shots = true
		40: game.action("start")
		83: game.action("avatar_1")
		102: game.action("outfit_1")
		145: game.action("avatar_2")
		160: game.action("outfit_2")
		204: game.action("customize")
		231: game.action("cheek1")
		247: game.action("tab2")
		273: game.action("hair1")
		299: game.action("bangs1")
		331: game.action("save_face")
		350: game.creator.view.set_name_text(game.creator,"初")
		366: game.creator.view.set_name_text(game.creator,"初晴")
		397: game.action("check_name")
		483: game.action("confirm_character")
		544: game.action("home")
		587: game.action("yard")
		602: game.action("wave")
		691: Fixture.finish(self, 0)
	if frame >= 109 and frame <= 144:
		game.turning = .41 * sin(PI * (frame-109)/35.)
	if frame >= 282 and frame <= 325:
		game.turning = -.49 * sin(PI * (frame-282)/43.)
	if frame >= 211 and frame <= 235:
		game.ui.get_node("Adjust_jaw").value = lerpf(22.,62.,smoothstep(211.,235.,frame))
	game.simulate(1./30.)
	return false
