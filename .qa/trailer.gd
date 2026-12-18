extends SceneTree
var scene
var frame=0
func _initialize():
	scene=load("res://Light.tscn").instantiate()
	scene.PATH="user://trailer.ini"
	preload("fixture.gd").player(scene.PATH)
	root.add_child.call_deferred(scene)
func _process(delta):
	if scene==null or not scene.started:return false
	frame+=1
	match frame:
		1:
			scene.saved=false
			scene.opening()
		72:scene.action("start")
		144:scene.action("choice1")
		224:scene.action("choice0")
		304:scene.action("choice0")
		380:scene.action("choice1")
		452:scene.action("choice0")
		552:scene.action("choice0")
		628:scene.action("choice0")
		721:scene.action("auto")
		807:scene.action("run")
		1002:quit()
	return false
