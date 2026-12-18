extends SceneTree
var g
var failures = 0

func _initialize():
	call_deferred("test")

func check(ok, label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)
	else:print("PASS ",label)

func test():
	g = load("res://Light.tscn").instantiate()
	g.PATH="user://window_test.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child(g)
	g.debug_shots=true
	g.forward_time(22)
	await process_frame
	g.action("meditate")
	var m = g.meditation
	check(m.guide==0 and not m.preview and g.music.stream_paused,"quiet entry")
	await g.shot("window")
	g.action("help")
	await g.shot("guide_help")
	g.action("language")
	await g.shot("en_help")
	g.action("language")
	g.action("help")
	g.action("sound1")
	for c in g.ui.get_children():
		if c is HSlider:c.value=52
	g.simulate(.95)
	check(m.players[1].playing and m.players[3].playing,"mix fire and piano")
	g.action("guide2")
	g.action("length0")
	g.action("voice1")
	check(m.preview and m.narration.playing and m.narration.stream.resource_path.ends_with("zh0_12.ogg"),"voice sample")
	g.simulate(.48)
	check(m.duck_db < -7 and m.players[1].volume_db < -12,"preview ducks background")
	g.action("preview")
	check(not m.narration.playing and not m.preview,"stop preview")
	await g.shot("fire")
	g.action("begin")
	check(m.narration.playing and m.narration.volume_linear>.8,"default narrator gain")
	g.action("pause")
	check(m.narration.stream_paused,"pause voice")
	g.action("pause")
	check(not m.narration.stream_paused,"resume voice")
	g.simulate(14.)
	await g.shot("listen")
	check(m.elapsed==14 and not m.cue_label.text.is_empty() and m.narration.stream.resource_path.ends_with("zh0_13.ogg"),"timed captions and voice")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.simulate(30.)
	check(m.scene=="paused" and m.elapsed==14 and m.players[1].stream_paused,"background stops time and sound")
	g.action("adjust")
	g.action("language")
	g.action("guide3")
	g.action("voice2")
	check(m.narration.stream.resource_path.ends_with("en1_25.ogg"),"English and second voice")
	g.action("sound2")
	await g.shot("english")
	g.action("begin")
	g.action("time")
	g.simulate(20.)
	await g.shot("kindness")
	check(m.elapsed==34 and not m.clock_label.visible and not m.players[1].playing,"switch mid session")
	g.action("mute")
	check(g.mute and m.players[2].stream_paused and not m.narration.playing,"mute")
	g.action("mute")
	g.simulate(26.)
	await g.shot("rested")
	check(m.scene=="done" and not m.players[3].playing,"automatic ending")
	g.action("again")
	g.action("language")
	g.action("voice0")
	check(not m.narration.playing,"disable narration")
	g.action("guide0")
	g.action("begin")
	g.simulate(1.)
	check(m.elapsed==1 and m.cue_label.text=="","restart without guidance")
	g.action("leave")
	check(g.mode=="title" and not g.music.stream_paused,"restore title")
	g.mode="walk"
	g.indoors=false
	g.girl.position=Vector3(2.,0.,-8.)
	g.got=2
	g.action("meditate")
	g.action("begin")
	g.action("leave")
	check(g.mode=="walk" and not g.indoors and g.got==2 and g.girl.position.z==-8.,"restore garden")
	var valid = true
	for lang in 2:
		for guide in range(1,4):
			for voice in [1,2]:
				for idx in 12:
					var stream = load(m.Guide.clip_path(guide, lang, voice, idx))
					if not stream or stream.loop or stream.get_length()>=9:valid=false
			for minutes in m.MINUTES:
				var count = 0
				var old = ""
				for sec in range(60*minutes):
					var line = m.Guide.cue(guide,lang,sec,minutes*60)
					for row in line.split("\n"):
						if g.ui.regular.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x>648:valid=false
					if old != line:count+=1
					old=line
				if count!=(6 if minutes==1 else 12):valid=false
	check(valid,"all 144 clips, timings and line widths")
	await preload("fixture.gd").finish(self,failures)
