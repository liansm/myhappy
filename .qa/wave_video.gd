extends SceneTree

# Reproducible 30 fps greeting preview, with a camera push-in for the face.
var game
var frame = 0
var wide: Transform3D
var wide_fov: float

func _initialize():
	game = load("res://Light.tscn").instantiate()
	game.PATH = "user://wave_capture.ini"
	preload("fixture.gd").player(game.PATH)
	root.add_child.call_deferred(game)

func _process(_dt):
	if not game.started: return false
	frame += 1
	if frame == 1:
		game.debug_shots = true
		game.action("yard")
		game.ui.note("")
		game.compose(true)
		wide = game.cam.transform
		wide_fov = game.cam.fov
	if frame == 44: game.action("wave")
	game.simulate(1. / 30.)
	var close = smoothstep(14., 51., frame) * (1. - smoothstep(118., 150., frame))
	game.ui.visible = close == 0.
	var focus = game.girl.position + Vector3(0., .94, 0.)
	var target = Transform3D(Basis.IDENTITY, game.girl.position + Vector3(-.22, 1.38, 2.68))
	game.cam.transform = wide.interpolate_with(target.looking_at(focus, Vector3.UP), close)
	game.cam.fov = lerpf(wide_fov, 45., close)
	if frame == 159: preload("fixture.gd").finish(self, 0)
	return false
