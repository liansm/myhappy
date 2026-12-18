extends SceneTree

var errors = 0

func _initialize():
	call_deferred("test")

func check(condition, label):
	if not condition:
		errors += 1
	print("PASS " if condition else "FAIL ", label)

func test():
	var game = load("res://Light.tscn").instantiate()
	game.PATH = "user://layout_test.ini"
	preload("fixture.gd").player(game.PATH)
	var world = game.get_node("World")
	var home = world.get_node("Homes/xingtao")
	var shift = Vector3(-3, 0, -2)
	home.position += shift
	world.get_node("Yard/plot_01").position.x -= .5
	world.get_node("Windmill").position.x += 2.0
	world.windmill_scale = .9
	root.add_child(game)
	game.debug_shots = true
	game.action("yard")
	var layout = game.valley.layout
	var village = game.valley.village
	check(village.cottages[0].position.is_equal_approx(home.position), "house")
	check(village.gates[0].is_equal_approx(home.position + Vector3(1.69, 0, 10.09)), "lamp")
	check(layout.roads[0].back().is_equal_approx(home.position + Vector3(0, 0, 2)), "road end")
	check(not game.valley.passable(home.position), "collision")
	check(game.trip.STOPS[3].is_equal_approx(Vector2(-23, -26.62)), "arrival point")
	check(game.trip.STOPS[2].is_equal_approx(Vector2(2.92, -6.1)), "plot stop")
	check(game.valley.meadow.mill_root.position.x == 3 and game.trip.STOPS[6].x == -2, "windmill")
	game.trip.navigate(3)
	for frame in 1200:
		game.simulate(1./60.)
		if game.trip.target < 0:break
	game.forward_time(60)
	game.action("interact")
	check(village.lit[0] and game.trip.near == 4, "arrive and light relocated home")
	world.make_preview(layout)
	check(world.preview.village.cottages[0].position.is_equal_approx(home.position) and world.preview.owner == null, "transient preview")
	await process_frame
	await preload("fixture.gd").finish(self,errors)
