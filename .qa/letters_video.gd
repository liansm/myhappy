extends SceneTree
const Fixture=preload("fixture.gd")
var game
var frame=0

func _initialize():
	game=load("res://Light.tscn").instantiate()
	game.PATH="user://letters_capture.ini"
	Fixture.player(game.PATH)
	# Start the recording just after a harvest on a disposable slot.
	var store=preload("res://Core/SaveStore.gd").new()
	store.open(game.PATH)
	var farm=preload("res://Gameplay/Garden.gd").new(store.progress.garden)
	for crop in ["plant_sunflower","plant_bluebell","plant_pumpkin","plant_sunflower"]:
		farm.sow("plot_01",crop,100.)
		farm.harvest("plot_01",160.)
	farm.decorate("harvest_sunflower")
	store.save_progress()
	root.add_child.call_deferred(game)

func _process(_dt):
	if not game.started:return false
	frame+=1
	match frame:
		1:
			game.debug_shots=true
			game.action("yard")
			game.note("今天收获了三种作物，去拜访杏桃吧。")
		46:
			game.action("bag")
			game.action("bag_harvest")
		106:game.action("choose_neighbor")
		166:game.action("visit_home")
		367:game.action("interact")
		418:game.action("interact")
		457:game.action("offer_gift")
		490:game.action("send_gift")
		616:game.action("gift1")
		640:game.action("offer_gift")
		660:game.action("send_gift")
		746:game.action("gift2")
		769:game.action("offer_gift")
		790:game.action("send_gift")
		892:game.action("close")
		894:game.note("杏桃把礼物放在了院门口。书店窗边也多了一封信。")
		988:
			if not game.valley.village.keepsakes.has("xingtao"):
				push_error("Capture did not reach keepsake")
				quit(1)
			game.action("home")
		1071:Fixture.finish(self,0)
	game.simulate(1./30.)
	return false
