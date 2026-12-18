extends SceneTree
var g
var errors=0
func _initialize():call_deferred("run_test")
func run_test():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://field_routes.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child(g)
	g.debug_shots=true
	g.action("yard")
	var starts=g.trip.STOPS.duplicate()
	starts.append(Vector2(1.8,-.7))
	for start in starts.size():
		for end in 7:
			if end==start:continue
			g.girl.position=Vector3(starts[start].x,0.,starts[start].y)
			g.indoors=g.valley.in_house(g.girl.position)
			g.trip.navigate(end)
			var steps=0
			while g.trip.target!=-1 and steps<1050:
				g.moving(1./30.)
				steps+=1
			if steps==1050 or g.trip.here().distance_to(g.trip.STOPS[end])>.5:
				print("FAIL ",start," -> ",end," at ",g.girl.position, " steps ",steps)
				errors+=1
	print("49 routes, ",errors," errors")
	await preload("fixture.gd").finish(self,errors)
