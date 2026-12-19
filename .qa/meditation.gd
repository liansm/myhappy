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

func tap(title):
	for child in g.ui.get_children():
		if child is Button and child.text==title and not child.disabled:
			child.pressed.emit()
			return
	check(false,"button "+title)

func voice_choices(m):
	for lang in 2:
		if m.lang!=lang:g.action("language")
		g.action("guide2")
		g.action("length1")
		g.action("voice0")
		tap(m.words("选择音色","Voices"))
		check(m.candidate==0 and not m.preview,"silent until audition")
		for id in range(1,7):
			var number = floori((id-1)/2.) + 1
			var key = ["zh","en"][lang]+str(id-1)
			tap("%d  ·  %s"%[number,m.VOICES[lang][id]])
			check(m.voice==0 and m.sample_line==0 and m.narration.stream.resource_path.ends_with(key+"_12.ogg"),key+" previews without committing")
			# Let the player finish the clip itself so the preview transition is tested.
			m.narration.seek(m.narration.stream.get_length()-.12)
			await create_timer(.45).timeout
			check(m.sample_line==1 and m.narration.stream.resource_path.ends_with(key+"_13.ogg"),key+" same second sample")
			if id==1:
				m.narration.seek(m.narration.stream.get_length()-.12)
				await create_timer(.45).timeout
				check(not m.preview and not m.narration.playing and m.sample_line==-1,"two-line sample ends automatically")
		g.action("leave")
		check(m.voice==0 and m.candidate==-1 and not m.narration.playing and not m.preview,"cancel stops both samples")
		for id in range(1,7):
			var key = ["zh","en"][lang]+str(id-1)
			g.action("voices")
			g.action("voice%d"%id)
			g.action("use_voice")
			check(m.candidate==-1 and m.voice==id and not m.preview,key+" confirmed")
			g.action("begin")
			var valid = true
			# Skip to each cue, including the last ten seconds.
			for i in 12:
				if i==1:
					g.action("pause")
					g.action("voice0")
					g.action("pause")
				if i==2:g.action("language")
				if i==3:
					g.action("adjust")
					g.action("voices")
					g.action("voice%d"%(id%6+1))
					g.action("leave")
					g.action("begin")
				if i>0:g.simulate(10. if i==1 else 16.)
				if not m.narration.playing or not m.narration.stream.resource_path.ends_with(key+"_%02d.ogg"%(12+i)):valid=false
			check(valid,key+" stays fixed for twelve cues, pause and cancelled change")
			g.simulate(10.)
			g.action("again")
		g.action("voice%d"%(5+lang))
	g.action("begin")
	g.action("leave")
	g.prefs.open(g.PATH)
	g.action("meditate")
	check(m.lang==1 and m.voice==6 and not m.preview,"English voice remembered without autoplay")
	g.action("language")
	check(m.voice==5,"separate Chinese voice remembered")
	g.action("guide0")
	g.action("guide1")
	check(m.voice==5,"guide changes keep the speaker")
	g.action("leave")

func durations(m):
	g.action("meditate")
	g.action("guide3")
	for minutes in [1,3,5,10,15,30,45,60]:
		var label = str(minutes)+m.words(" 分钟"," min")
		var found = false
		for child in g.ui.get_children():
			if child is Button and child.text==label:
				found = true
				child.pressed.emit()
				break
		check(found and m.duration()==minutes*60,"select "+label)
		if minutes==60:await g.shot("hour_setup")
		g.action("begin")
		check(m.clock_label.text=="%02d:00"%minutes,"initial time "+label)
		g.simulate(minutes*60-10.)
		check(m.clock_label.text=="00:10" and m.cue_label.text==m.Guide.KIND[11][m.lang],"closing cue "+label)
		g.simulate(10.)
		check(m.scene=="done","complete "+label)
		g.action("leave")
		g.prefs.open(g.PATH)
		m.length_index = 0
		g.action("meditate")
		check(m.duration()==minutes*60,"remember "+label)
		g.action("language")
	g.action("leave")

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
	check(m.duration()==180,"default is still three minutes")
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
	await g.shot("choose_voice")
	tap("选择音色")
	tap("1  ·  轻柔")
	await g.shot("voices_zh")
	g.action("use_voice")
	tap(m.voice_title(1))
	g.action("voice2")
	g.action("preview")
	check(not m.narration.playing and m.sample_line==-1,"stop audition cancels second line")
	g.action("leave")
	check(m.voice==1,"cancel retains confirmed voice")
	g.action("voice1")
	check(m.preview and m.narration.playing and m.narration.stream.resource_path.ends_with("zh0_12.ogg"),"voice sample")
	g.simulate(.48)
	check(m.duck_db < -7 and m.players[1].volume_db < -12,"preview ducks background")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(m.preview and m.narration.playing and not m.narration.stream_paused,"preview continues without focus")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	g.action("preview")
	check(not m.narration.playing and not m.preview,"stop preview")
	await g.shot("fire")
	g.action("begin")
	check(m.narration.playing and m.narration.volume_linear>.8,"default narrator gain")
	g.action("pause")
	check(m.narration.stream_paused,"pause voice")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.simulate(1.)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(m.scene=="paused" and m.elapsed==0 and m.narration.stream_paused,"manual pause survives focus changes")
	g.action("pause")
	check(not m.narration.stream_paused,"resume voice")
	g.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.simulate(10.)
	check(m.scene=="playing" and m.elapsed==10 and m.narration.playing and not m.narration.stream_paused and m.narration.stream.resource_path.ends_with("zh0_13.ogg"),"next voice cue starts while unfocused")
	check(m.players[1].playing and not m.players[1].stream_paused and m.players[3].playing and not m.players[3].stream_paused,"ambience and piano continue without focus")
	g.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	g.simulate(4.)
	await g.shot("listen")
	check(m.elapsed==14 and not m.cue_label.text.is_empty() and m.narration.stream.resource_path.ends_with("zh0_13.ogg"),"timed captions and voice")
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	g.simulate(30.)
	check(m.scene=="paused" and m.elapsed==14 and m.players[1].stream_paused,"system suspension pauses time and sound")
	g.action("adjust")
	g.action("language")
	g.action("guide3")
	g.action("voices")
	g.action("voice2")
	await g.shot("voices_en")
	g.action("use_voice")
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
	g.action("guide1")
	g.action("voice1")
	g.action("begin")
	g.simulate(9.6)
	g.action("adjust")
	g.action("voice2")
	g.action("begin")
	check(not m.narration.playing,"skip a changed cue if it would be cut short")
	g.simulate(.45)
	check(m.narration.playing,"resume at next full sentence")
	g.action("leave")
	check(g.mode=="walk" and not g.indoors and g.got==2 and g.girl.position.z==-8.,"restore garden")
	await durations(m)
	g.action("meditate")
	await voice_choices(m)
	var valid = true
	for lang in 2:
		for guide in range(1,4):
			for voice in range(1,7):
				for idx in 12:
					var stream = load(m.Guide.clip_path(guide, lang, voice, idx))
					if not stream or stream.loop or stream.get_length()>=9:valid=false
			for minutes in m.MINUTES:
				var count = 0
				var old = ""
				for sec in range(60*minutes):
					var line = m.Guide.cue(guide,lang,sec,minutes*60)
					if old==line:continue
					for row in line.split("\n"):
						if g.ui.regular.get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x>648:
							if valid:printerr("FAIL too wide: "+row)
							valid=false
					count+=1
					old=line
				if count!=(6 if minutes==1 else 12):valid=false
	check(valid,"all 432 clips, timings and line widths")
	await preload("fixture.gd").finish(self,failures)
