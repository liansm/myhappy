extends SceneTree
const Fixture=preload("fixture.gd")
var game
var frame=0

func _initialize():
	game=load("res://Light.tscn").instantiate()
	game.PATH="user://garden_capture.ini"
	Fixture.player(game.PATH)
	root.add_child.call_deferred(game)

func _process(_dt):
	if not game.started:return false
	frame+=1
	var village=game.valley.village
	match frame:
		1:
			game.debug_shots=true
			game.action("yard")
		50:game.action("bag")
		115:game.action("use_item")
		194:game.action("interact")
		244:game.action("seed0")
		292:game.action("interact")
		469:game.action("interact")
		526:game.action("bag")
		578:game.action("use_item")
		659:game.action("close")
		666:
			if village.state.data.window_item!="harvest_sunflower":
				push_error("Capture did not reach decoration")
				quit(1)
			game.action("home")
		735:Fixture.finish(self,0)
	# Compress the wait in this disposable recording only.
	if frame>=244 and frame<469:
		var elapsed=clampf((frame-244)/30.,0.,2.)+clampf((frame-307)/116.,0.,1.)*40.
		village.state.data.plants.plot_01.planted_at=Time.get_unix_time_from_system()-elapsed
		if frame==310:game.note("演示加速中   ·   田里的向日葵慢慢开花了。")
		if frame>=293 and frame<425:
			var t=smoothstep(293.,425.,frame)
			game.zoom=lerpf(5.16,4.41,t)
			game.yaw=lerpf(-1.02,-.84,t)
	game.simulate(1./30.)
	return false
