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

func click(pos, end=Vector2.ZERO):
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.position=pos
	press.pressed=true
	root.push_input(press,true)
	if end!=Vector2.ZERO:
		var motion=InputEventMouseMotion.new()
		motion.position=end
		motion.relative=end-pos
		motion.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion,true)
		press.position=end
	press.pressed=false
	root.push_input(press,true)

func test():
	g=load("res://Light.tscn").instantiate()
	g.PATH="user://song_test.ini"
	preload("fixture.gd").player(g.PATH)
	root.add_child(g)
	g.debug_shots=true
	g.forward_time(22)
	var p=g.lotus
	var m=g.meditation
	await g.shot("music_title")
	check(p.selected==-1 and g.music.playing,"original by default")
	click(Vector2(g.ui.width-190,52))
	check(p.opened,"music button opens")
	await g.shot("music_list")
	var origin=Vector2((g.ui.width-984)*.5,(g.ui.height-602)*.5)
	click(origin+Vector2(550,202))
	check(p.selected==0,"select first row")
	p._process(.75)
	p.seek(32)
	await g.shot("music_heart")
	check(p.selected==0 and p.player.playing and g.music.stream_paused,"heart instead of original")
	click(origin+Vector2(483,534))
	click(origin+Vector2(292,450),origin+Vector2(551,450))
	await g.shot("music_pause")
	check(p.paused and p.player.stream_paused and abs(p.panel.timeline.value-80)<1.,"seek while paused")
	p.action("play")
	await create_timer(.17).timeout
	check(abs(p.player.get_playback_position()-80)<1.,"resume at chosen position")
	click(origin+Vector2(650,534))
	p.seek(90.)
	await g.shot("music_second")
	check(p.selected==1 and p.player.get_playback_position()>=89,"next and seek")
	p.action("mute")
	check(g.mute and p.player.stream_paused,"mute")
	p.action("play")
	check(not g.mute and not p.player.stream_paused,"play when muted")
	p.action("loop")
	p.seek(p.player.stream.get_length()-.15)
	await create_timer(.65).timeout
	check(p.player.get_playback_position()<2. and p.selected==1,"real end repeat")
	p.action("loop")
	p.seek(p.player.stream.get_length()-.15)
	await create_timer(.65).timeout
	check(p.selected==2 and p.player.get_playback_position()<2.,"real end advance")
	p.action("prev")
	check(p.selected==1,"previous")
	p.action("2")
	p.volume=67
	p.action("loop")
	p.action("close")
	check(not p.opened and g.prefs.settings.music.volume==67 and g.prefs.settings.music.repeat==true,"save volume and mode")
	g.action("yard")
	g.forward_time(30)
	await g.shot("music_yard")
	check(p.selected==2 and p.player.playing and g.mode=="walk","continues in yard")
	p.seek(60.)
	g.action("meditate")
	await process_frame
	check(p.player.stream_paused and not m.preview,"quiet meditation entry")
	g.action("lotus")
	p.action("1")
	await g.shot("music_meditate")
	p.action("close")
	await g.shot("music_mix")
	check(m.preview and p.selected==1 and not p.player.stream_paused and not m.players[3].playing,"audition with no piano")
	g.action("language")
	g.action("lotus")
	await g.shot("music_en")
	p.action("close")
	g.action("language")
	g.action("length0")
	g.action("guide1")
	g.action("voice1")
	g.action("begin")
	g.simulate(.65)
	p._process(.65)
	check(p.player.volume_linear<.37 and m.narration.playing,"guide ducks vocal")
	g.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var position_before = p.player.get_playback_position()
	await create_timer(.35).timeout
	check(not p.paused and not p.player.stream_paused and p.player.get_playback_position()>position_before,"meditation music advances without focus")
	# Timer callbacks run after node processing. Resume input before the next mixer tick.
	await process_frame
	g.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	g.action("pause")
	await process_frame
	check(p.player.stream_paused,"pause in meditation")
	g.action("pause")
	g.simulate(61)
	await process_frame
	check(m.scene=="done" and p.player.stream_paused,"timer stops vocal")
	g.action("leave")
	await process_frame
	check(p.selected==2 and p.player.get_playback_position()>=59 and p.player.get_playback_position()<62,"return to earlier track")
	g.action("lotus")
	p.action("original")
	p.action("close")
	p._process(.75)
	check(p.selected==-1 and not g.music.stream_paused and not p.player.playing,"restore original")
	print("Music test failures ",failures)
	await preload("fixture.gd").finish(self,failures)
