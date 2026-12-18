extends SceneTree
var g
var frame=0
func _initialize():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://mirror_capture.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child.call_deferred(g)

func _process(_dt):
	if not g.started:return false
	frame+=1
	match frame:
		45:g.action("edit")
		115:g.action("slot1")
		146:g.action("tab1")
		217:g.action("iris3")
		241:g.action("slot2")
		266:g.action("tab2")
		352:g.action("expression")
		391:g.action("expression")
		439:g.action("save_face")
		491:
			for a in [g.rain,g.birds,g.music]:a.stop()
		496:quit()
	if frame in range(51,112):
		g.ui.get_node("Adjust_jaw").value=50+40*sin(TAU*(frame-51)/60.)
	if frame in range(152,212):
		g.ui.get_node("Adjust_size").value=72.-41*sin(PI*(frame-152)/60.)
	if frame in range(272,350):
		g.turning=.78*sin(TAU*(frame-272)/77.)
	if frame in range(53,100):g.turning=.22*sin(PI*(frame-53)/47.)
	return false
