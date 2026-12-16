extends Node3D
const Hero=preload("res://Xiaoman.gd")
const Valley=preload("res://Valley.gd")
const Look=preload("res://Look.gd")
const Screen=preload("res://Screen.gd")
const HOME=Vector3(-1.0,0,-2.10)
var PATH="user://Light.ini" if not OS.get_cmdline_user_args().has("--review") else "user://qa.ini"
var girl=Hero.new()
var valley=Valley.new()
var ui=Screen.new()
var meditation=preload("res://Meditation.gd").new()
var lotus=preload("res://Lotus.gd").new()
var trip=preload("res://FieldTrip.gd").new()
var cam=Camera3D.new()
var prefs=ConfigFile.new()
var music
var rain
var birds
var chime
var mode="title"
var step=0
var reply=0
var warmth=0.0
var target=0.0
var up=0.0
var lift=0.0
var scene_time=0.0
var total=0.0
var footspeed=0.0
var velocity=Vector3.ZERO
var yaw=0.0
var tilt=.19
var zoom=3.9
var got=0
var stick_id=-2
var look_id=-2
var stick_pos=Vector2.ZERO
var running=false
var auto_go=false
var auto_index=0
var notice_time=0.
var tea_tween:Tween
var saved=false
var mute=false
var debug_shots=false
var indoors=true
var done=false
var started=false
var looks=[]
var active_look=0
var drafts=[]
var selected=0
var tab_index=0
var turning=0.
var lit_preview=true

func _ready():
	prefs.load(PATH)
	load_looks()
	saved=prefs.get_value("play","lit",false)
	mute=prefs.get_value("play","mute",false)
	add_child(valley)
	valley.village.restore(prefs,PATH)
	add_child(trip)
	girl.name="Xiaoman"
	add_child(girl)
	add_child(cam)
	cam.near=.035
	cam.far=245
	cam.current=true
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.picked.connect(action)
	ui.tuned.connect(adjust_face)
	ui.turned.connect(func(dx):turning=wrapf(turning+dx*.0085,-PI,PI))
	get_viewport().size_changed.connect(refresh)
	music=sound(preload("res://music.wav"),-9)
	rain=sound(preload("res://rain.wav"),-6)
	birds=sound(preload("res://birds.wav"),-30)
	chime=sound(preload("res://chime.wav"),-9,false)
	AudioServer.set_bus_mute(0,mute)
	ui.muted=mute
	add_child(meditation)
	add_child(lotus)
	started=true
	opening()
	if OS.get_cmdline_user_args().has("--review"):review()
	if OS.has_feature("editor") and OS.get_cmdline_user_args().has("--model"):export_model()

func sound(stream,db,loop=true):
	var a=AudioStreamPlayer.new()
	a.stream=stream
	a.volume_db=db
	if loop:stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	if loop:stream.loop_end=int(stream.get_length()*stream.mix_rate)
	add_child(a)
	if loop and not OS.get_cmdline_user_args().has("--model"):a.play()
	return a

func opening():
	trip.reset()
	if started:valley.meadow.follow(HOME)
	if tea_tween:tea_tween.kill()
	mode="title";step=0;scene_time=0;reply=0
	velocity=Vector3.ZERO;up=0;lift=0;warmth=0;target=0
	indoor_reset()
	valley.cup.position=Vector3.ZERO
	girl.position=HOME
	girl.rotation=Vector3.ZERO
	girl.apply_look(looks[active_look])
	girl.pose(.054,0,0,0,0)
	valley.set_day(0)
	for b in valley.blooms:b.visible=false
	got=0;done=false;running=false;auto_go=false
	ui.resume=saved
	refresh()
	compose(true)

func indoor_reset():
	indoors=true
	valley.inside.visible=true
	stick_id=-2;look_id=-2;stick_pos=Vector2.ZERO
	yaw=0;tilt=.13;zoom=5.16

func refresh():
	if not started:return
	if mode!="walk" or trip.panel!="":ui.visible=true
	ui.auto_walk=auto_go
	match mode:
		"meditation":meditation.render()
		"title":ui.opening()
		"edit":ui.mirror(drafts[selected],selected,tab_index,lit_preview,drafts!=looks or selected!=active_look)
		"story":dialogue()
		"rise":ui.clear()
		"walk":
			ui.roam(got)
			ui.update_goal(got,indoors)
			ui.note("")
			trip.attach()
		"end":ui.ending()

func dialogue():
	match step:
		0:ui.dialogue("小满","……门没锁，你也来躲雨吗？\n如果你也累了，这里还有个空位。",["嗯，想陪你坐坐","安静地坐到她身边"],"",1)
		1:ui.dialogue("小满","我以前喜欢给每一场雨起名字。最近连提笔的力气都没有。\n我是不是把这一天又浪费掉了？",["累了，就让纸先空着吧","我也有这样的日子"],"",1)
		2:ui.dialogue("窗边","小满松开了握着的纸星星。书上那杯茶还冒着热气。\n也许可以把它挪近一点。",["把热茶递给她"],"递给小满",1)
		3:ui.dialogue("小满",("谢谢。有人愿意等我，" if reply==0 else "谢谢。原来你也会这样，")+"茶喝起来都暖和了。\n如果这一页只记一件今天发生过的小事呢？",["有人陪我听雨","我们分了一杯茶"],"",1)
		4:ui.dialogue("小满","等等……你看，没有写字的纸星星，里面也有光。\n要一起把它点亮吗？",["轻触掌心的星星"],"点亮",1)
		5:ui.dialogue("小满","窗上的倒影……你抬头的时候，我也抬起了头。\n也许，我就是那个累了很久的你。",["听她说下去"],"",1)
		6:ui.dialogue("小满","你说，累了就让纸空着。今天没做完的事，你也可以先放一放。" if reply==0 else "原来你也有这样的日子。那就轮到我了。今天，换我陪着你。",["一起去外面透口气"],"",1)

func toggle_mute():
	mute=not mute
	AudioServer.set_bus_mute(0,mute)
	ui.muted=mute
	if is_instance_valid(ui.weather):ui.weather.text="开声音" if mute else "静音"
	prefs.set_value("play","mute",mute)
	prefs.save(PATH)

func action(id):
	if lotus.opened:return
	if id=="lotus":
		lotus.open()
		return
	if mode=="walk" or (mode=="title" and id=="yard"):
		if trip.handle(id):return
	if mode=="meditation":
		meditation.select(id)
		return
	if mode=="edit":
		editor_action(id)
		return
	match id:
		"meditate":
			trip.cancel()
			if mode in ["title","walk"]:meditation.enter()
		"edit":
			mode="edit"
			drafts=looks.duplicate(true)
			selected=active_look
			tab_index=0
			turning=0.
			lit_preview=true
			valley.set_day(.48)
			refresh()
			pose_for_mirror(0.)
			compose(true)
		"home":opening()
		"quit":
			for a in [music,birds,rain,chime]:a.stop()
			get_tree().quit()
		"audio":toggle_mute()
		"start","replay":
			mode="story";step=0;scene_time=0
			if id=="start" and saved:
				target=1;warmth=1;lift=1;step=6
				valley.set_day(1)
				valley.cup.position=Vector3(.193,0,.081)
			refresh()
		"choice0","choice1":
			if mode=="end":
				if id=="choice1":
					girl.position=Vector3(1.8,0,-.7)
					girl.rotation.y=0
					indoor_reset()
				running=false;stick_pos=Vector2.ZERO;stick_id=-2;look_id=-2
				mode="walk";refresh();return
			if mode!="story":return
			if step==1:reply=int(id=="choice1")
			if step==6:
				mode="rise";scene_time=0;refresh()
				return
			step+=1;scene_time=0
			target=[0,.057,.13,.23,.35,1.,1.][step]
			if step==3:
				var t=create_tween()
				tea_tween=t
				t.tween_property(valley.cup,"position",Vector3(.13,.159,.083),.43).set_trans(Tween.TRANS_SINE)
				t.tween_property(valley.cup,"position",Vector3(.193,.0,.081),.51).set_trans(Tween.TRANS_SINE)
			if step==5:
				saved=true
				prefs.set_value("play","lit",true);prefs.save(PATH)
				chime.play()
			refresh()
		"run":
			running=not running
			for child in ui.get_children():
				if child is Button and child.text in ["奔跑","步行"]:child.text="步行" if running else "奔跑"
		"auto":
			auto_go=not auto_go
			auto_index=0
			if girl.position.z< -2.56:auto_index=2
			if auto_go and got==4:
				auto_go=false
				note("已经集齐啦。可以自由走走，也可以回到屋子。")
			ui.auto_walk=auto_go
			ui.update_goal(got,indoors)

func _unhandled_input(e):
	if lotus.opened:return
	if mode=="walk" and trip.panel!="":
		if e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE,KEY_M]:action("close")
		return
	if mode=="meditation":
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE:meditation.select("leave")
			if e.keycode==KEY_SPACE:meditation.select("pause")
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:opening()
			KEY_F11:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_SPACE,KEY_ENTER:
				if mode=="title":action("start")
				elif mode=="story" or mode=="end":action("choice0")
			KEY_R:yaw=0;tilt=.13;zoom=5.16
			KEY_E:if mode=="walk":action("interact")
			KEY_M:if mode=="walk":action("map")
			KEY_H:if mode=="walk":ui.visible=not ui.visible
			KEY_2:if mode=="story" and step in [0,1,3]:action("choice1")
	if mode=="story" and step in [2,4] and ((e is InputEventMouseButton and e.button_index==1 and e.pressed) or (e is InputEventScreenTouch and e.pressed)):
		var loc=girl.spark.global_position if step==4 else Vector3(-1.68,.77,-1.962)
		if e.position.distance_to(cam.unproject_position(loc))<84.0:
			action("choice0")
			get_viewport().set_input_as_handled()
			return
	if mode!="walk":return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom=clamp(zoom+(-.35 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .35),2.1,6.65)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		touch(-1,e.position,e.pressed)
	if e is InputEventScreenTouch:touch(e.index,e.position,e.pressed)
	if e is InputEventScreenDrag:drag(e.index,e.position,e.relative)
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:drag(-1,e.position,e.relative)

func _input(e):
	if lotus.opened:
		lotus.handle_key(e)
		return
	if mode!="walk":return
	if e is InputEventScreenTouch and not e.pressed:touch(e.index,e.position,false)
	if e is InputEventMouseButton and e.button_index==1 and not e.pressed:touch(-1,e.position,false)

func touch(id,pos,down):
	if not down:
		if id==stick_id:stick_id=-2;stick_pos=Vector2.ZERO
		if id==look_id:look_id=-2
	elif pos.distance_to(ui.stick.position+Vector2(79,79))<132 and stick_id==-2:
		stick_id=id;drag(id,pos,Vector2.ZERO)
	elif look_id==-2:look_id=id

func drag(id,pos,rel):
	if id==stick_id:stick_pos=((pos-ui.stick.position-Vector2(79,79))/61).limit_length()
	elif id==look_id and not indoors:
		yaw-=rel.x*.005;tilt=clampf(tilt+rel.y*.004,.006,.89)
		auto_go=false
		trip.cancel()

func note(value):
	notice_time=3.55
	ui.note(value)

func moving(dt):
	if trip.panel!="":return
	var input=Input.get_vector("ui_left","ui_right","ui_up","ui_down")+stick_pos
	input.x+=int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	input.y+=int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	var dir=Vector3(input.x,0,input.y).limit_length().rotated(Vector3.UP,yaw)
	if dir.length()>.088:
		auto_go=false
		trip.cancel()
	elif trip.target!=-1:
		dir=trip.steer(dt)
	elif auto_go:
		var dest
		if auto_index==0:
			dest=Vector3(1.826,0,-1.10)
		elif auto_index==1:dest=Vector3(1.826,0,-3.86)
		else:
			var closest=100.0
			for i in range(4):
				if not valley.blooms[i].visible:continue
				var d=absf(girl.position.z-valley.blooms[i].position.z)
				if d<closest:
					closest=d;dest=valley.blooms[i].position
			if dest==null:auto_go=false;return
			dest.y=0
			if closest>1.68:dest=Vector3(valley.road(girl.position.z+sign(dest.z-girl.position.z)*1.24),0,girl.position.z+sign(dest.z-girl.position.z)*1.24)
		dir=dest-girl.position
		if dir.length()<.23:auto_index+=1
		dir=dir.normalized()
		yaw=lerp_angle(yaw,0,dt*3)
	var fast=running or Input.is_key_pressed(KEY_SHIFT)
	var speed=(5.95 if not indoors and not auto_go else 4.95) if fast else 2.02
	# The grid includes safe turns around fences. Inertia could cut through a gatepost.
	velocity=dir*speed if trip.target!=-1 else velocity.move_toward(dir*speed,dt*15.8)
	var old=girl.position
	var delta=velocity*dt
	var nx=old+Vector3(delta.x,0,0)
	if valley.passable(nx):girl.position=nx
	var nz=girl.position+Vector3(0,0,delta.z)
	if valley.passable(nz):girl.position=nz
	girl.position.y=valley.meadow.ground(girl.position.x,girl.position.z)
	footspeed=old.distance_to(girl.position)/maxf(.0001,dt)
	if dir.length()>.05:
		girl.rotation.y=lerp_angle(girl.rotation.y,atan2(dir.x,dir.z),1-exp(-dt*11))
	if indoors and not valley.in_house(girl.position):
		indoors=false
		valley.village.visit()
		note("小满  ·  原来雨后的风，是青草的味道。")
	elif not indoors and valley.in_house(girl.position):
		indoor_reset()
		note("小满  ·  回来啦。窗边的位子还在。")
	ui.auto_walk=auto_go
	ui.update_goal(got,indoors)
	trip.update(dt)
	ui.knob.position=ui.stick.position+Vector2(51,51)+stick_pos*52
	if (auto_go or trip.target!=-1) and footspeed<.07 and velocity.length()>.5:
		trip.cancel()
		auto_go=false
		note("前面有东西挡住了，换个方向走走吧。")
	for i in 4:
		var b=valley.blooms[i]
		if trip.target==-1 and b.visible and b.position.distance_to(girl.position+Vector3.UP)<.92:
			b.visible=false;got+=1;chime.play()
			note(["好像踩进了一小片阳光。","你听，树上有只鸟在唱歌。","想跑就跑吧，不用赶到哪里去。","把今天的风，夹进雨声手记。"][got-1])
			if got==4:
				auto_go=false;done=true
				velocity=Vector3.ZERO
				mode="end";scene_time=0;refresh()

func compose(snap=false):
	var aim
	var pos
	var fov
	var hero=girl.position
	var focus=hero+Vector3(0,.96,0)
	cam.h_offset=0.0
	if mode=="edit":
		# Keep the face front-on and shift the lens to leave room for the tools.
		pos=hero+Vector3(0,1.18,1.73)
		aim=hero+Vector3(0,1.15,.04)
		fov=32.
		cam.h_offset=(ui.width*.5-ui.mirror_x)*2.*1.57*tan(deg_to_rad(fov*.5))/ui.height
	elif mode in ["title","story"]:
		var start=mode=="title"
		aim=hero+Vector3(-.64 if start else -.12,.984 if start else .80,.04)
		var pan=.056*sin(total*.45)
		pos=hero+Vector3((-.62 if start else -.374)+pan,1.312 if start else 1.195,2.25 if start else 2.48)
		fov=42 if start else 43
		if not start and step in [4,5,6]:
			pos=hero+Vector3(.021+pan,1.184,2.076)
			aim=hero+Vector3(0,.906,.03)
			fov=38
	elif mode=="rise":
		pos=hero+Vector3(.106,1.417+up*.48,2.12+up*1.21)
		aim=hero+Vector3(0,.915+up*.08,0)
		fov=40+up*13
	elif mode=="end":
		pos=hero+Vector3(-1.27,1.58,-2.87)
		aim=hero+Vector3(0,.716,0)
		fov=42
	else:
		fov=53 if indoors else 55+minf(4.,footspeed*.69)
		if indoors:
			var dst=clampf(3.53-hero.z,.59,3.22)
			pos=hero+Vector3(.03,2.38 if dst>1.6 else 2.71,dst)
			aim=hero+Vector3(0,.91,0)
		else:
			aim=focus+Vector3(0,.31,0)
			pos=valley.safe_camera(aim,aim+Vector3(0,sin(tilt),cos(tilt)).rotated(Vector3.UP,yaw)*zoom)
	var a=1.0 if snap else 1.0-exp(-get_process_delta_time()*6.2)
	cam.position=cam.position.lerp(pos,a)
	var dest=cam.global_transform.looking_at(aim,Vector3.UP)
	cam.quaternion=cam.quaternion.slerp(dest.basis.get_rotation_quaternion(),a).normalized()
	cam.fov=lerpf(cam.fov,fov,a)
	valley.inside.visible=indoors or cam.position.z< -3.29 or abs(cam.position.x)>4.68 or cam.position.z>4.4
	if is_instance_valid(ui.tea_mark):
		var point=girl.spark.global_position if step==4 else Vector3(-1.68,.82,-1.962)
		ui.tea_mark.position=cam.unproject_position(point)+Vector2(-178,-45)

func _process(delta):
	if debug_shots:return
	simulate(delta if mode=="meditation" else minf(delta,.05))

func simulate(dt):
	if lotus.opened:return
	if mode=="meditation":
		meditation.tick(dt)
		return
	total+=dt;scene_time+=dt
	if mode=="edit":
		pose_for_mirror(dt)
		compose(true)
		return
	var prev=warmth
	warmth=move_toward(warmth,target,dt*.45)
	if prev!=warmth:valley.set_day(warmth)
	if mode=="story":
		lift=move_toward(lift,1. if step>=4 else 0.,dt*.95)
	elif mode=="rise":
		up=smoothstep(.07,1.76,scene_time)
		lift=1.-up
		girl.position=HOME+Vector3(0,0,.785*up)
		girl.rotation.y=1.32*up
		if up>=1:
			for b in valley.blooms:b.visible=true
			mode="walk";refresh()
			note("向右走到门口，或点「沿路走」自动出门。")
	elif mode=="walk":
		notice_time-=dt
		if notice_time<=0:ui.note("")
		moving(dt)
	elif mode=="end":
		girl.rotation.y=lerp_angle(girl.rotation.y,PI+.38,dt*4.2)
	girl.pose(dt,warmth,up,footspeed if mode=="walk" else .0,lift)
	compose()


func export_model():
	debug_shots=true
	girl.position=Vector3.ZERO;girl.rotation=Vector3.ZERO
	bake_clips()
	girl.pose(1.32,1.0,1.0,0.,0.)
	girl.lap.free();girl.spark.free();girl.light.free()
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	var err=doc.append_from_scene(girl,state)
	if err==OK:
		err=doc.write_to_filesystem(state,ProjectSettings.globalize_path("res://../Build/Xiaoman.glb"))
	print("Model export: ",err)
	get_tree().quit()

func shot(label):
	for i in 4:await get_tree().process_frame
	var dir=ProjectSettings.globalize_path("res://../.qa") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("../.qa")
	if DirAccess.dir_exists_absolute(dir):get_viewport().get_texture().get_image().save_png(dir.path_join(label+".png"))

func forward_time(frames):
	for i in frames:simulate(1./60.)
	compose(true)

func review():
	debug_shots=true
	saved=false;opening()
	action("edit")
	action("slot1")
	action("reset_face")
	adjust_face("jaw",75)
	action("hair2")
	action("tab1")
	action("iris1")
	forward_time(34)
	await shot("mirror_pack")
	action("save_face")
	prefs=ConfigFile.new()
	prefs.load(PATH)
	load_looks()
	if active_look!=1 or looks[1].jaw!=75 or looks[1].iris!=1:
		get_tree().quit(5)
		return
	action("edit")
	action("random_face")
	action("cancel_face")
	if girl.style!=looks[1]:
		get_tree().quit(6)
		return
	print("CHECK appearance save and cancel passed")
	action("edit")
	action("slot0")
	action("reset_face")
	action("save_face")
	forward_time(72);await shot("title")
	action("lotus")
	for i in lotus.SONGS.size():
		lotus.action(str(i))
		lotus.seek(20.)
		await shot("lotus%d"%i)
		if lotus.selected!=i or not lotus.player.playing or lotus.player.get_playback_position()<19.:
			get_tree().quit(11)
			return
	lotus.action("original")
	lotus.action("close")
	print("CHECK bundled music passed")
	if prefs.has_section("meditation"):prefs.erase_section("meditation")
	action("meditate")
	action("sound0")
	action("guide1")
	action("voice1")
	action("length0")
	action("begin")
	simulate(12.)
	if not meditation.narration.playing or not meditation.narration.stream.resource_path.ends_with("zh0_01.ogg"):
		get_tree().quit(9)
		return
	print("CHECK bundled voice passed")
	action("pause")
	simulate(30.)
	if meditation.elapsed!=12 or meditation.scene!="paused":
		get_tree().quit(7)
		return
	action("pause")
	simulate(48.)
	if meditation.scene!="done":
		get_tree().quit(8)
		return
	action("leave")
	print("CHECK meditation completed and returned")
	action("start")
	forward_time(40);await shot("greet")
	action("choice1");action("choice0")
	forward_time(50);await shot("cup")
	action("choice0");action("choice0")
	forward_time(95);await shot("touch")
	action("choice0")
	forward_time(130);await shot("dawn")
	action("choice0");action("choice0")
	forward_time(156);await shot("walk")
	action("auto")
	forward_time(170);await shot("door")
	action("run")
	forward_time(71);await shot("garden")
	forward_time(185);await shot("arrive")
	print("CHECK ",mode," ",girl.position," lights:",got)
	if mode!="end" or got!=4:
		get_tree().quit(2)
		return
	action("choice1")
	if not indoors or mode!="walk":
		get_tree().quit(3)
		return
	var kp=InputEventKey.new()
	kp.physical_keycode=KEY_W;kp.pressed=true
	Input.parse_input_event(kp)
	await get_tree().process_frame
	forward_time(110)
	kp.pressed=false;Input.parse_input_event(kp)
	await get_tree().process_frame
	if indoors:
		get_tree().quit(4)
		return
	print("CHECK return and manual exit passed")
	opening()
	action("yard")
	action("map")
	action("travel3")
	forward_time(525)
	if trip.near!=4 or trip.target!=-1:
		get_tree().quit(10)
		return
	action("interact")
	if not valley.village.lit[0]:
		get_tree().quit(11)
		return
	print("CHECK meadow and lamp passed")
	get_tree().quit()


# Build portable transform clips for the separate glTF, independent of the runtime state machine.
func bake_clips():
	var player=AnimationPlayer.new()
	girl.add_child(player)
	var lib=AnimationLibrary.new()
	player.add_animation_library("",lib)
	var driven=[girl.hips,girl.chest,girl.head,girl.hair_tail,girl.skirt,girl.clip,girl.mouth]
	for pair in girl.legs+girl.arms:driven.append_array(pair)
	driven.append_array(girl.eyes+girl.ribbons+girl.brows)
	for clip in ["Idle","Walk","Run"]:
		var speed={"Idle":0.0,"Walk":2.02,"Run":4.95}[clip]
		var period=3.5 if speed==0 else TAU/(6.8+speed*1.36)
		var anim=Animation.new()
		anim.length=period
		anim.loop_mode=Animation.LOOP_LINEAR
		var tracks=[]
		for n in driven:
			for kind in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:
				var idx=anim.add_track(kind)
				anim.track_set_path(idx,girl.get_path_to(n))
				tracks.append([idx,n,kind])
		for k in 49:
			var t=k/48.0
			girl.clock=.61+(t if k<48 else .0)*period
			girl.phase=t*TAU
			girl.movement=clampf(speed/2.7,0,1)
			girl.pose(0.,1.,1.,speed,0.)
			for track in tracks:
				var n=track[1]
				var value=n.position if track[2]==Animation.TYPE_POSITION_3D else (n.quaternion if track[2]==Animation.TYPE_ROTATION_3D else n.scale)
				anim.track_insert_key(track[0],t*period,value)
		lib.add_animation(clip,anim)


func load_looks():
	looks.clear()
	for i in 3:
		looks.append(Look.read(prefs.get_value("appearance","slot"+str(i),Look.SEEDS[i])))
	active_look=clampi(int(prefs.get_value("appearance","active",0)),0,2)

func pose_for_mirror(dt):
	girl.pose(dt,1. if lit_preview else .0,0.,.0,.0)
	girl.rotation.y=turning
	girl.chest.rotation.x=.058
	girl.head.rotation.x=-.044+.012*sin(girl.clock*1.84)
	girl.head.rotation.y=.025*sin(girl.clock*.92)
	girl.head.rotation.z=.013*cos(girl.clock*.83)
	girl.spark.visible=false
	girl.light.light_energy=.225

func adjust_face(key,value):
	if mode!="edit":return
	drafts[selected][key]=value
	girl.apply_look(drafts[selected])
	ui.edit_status.text="未保存" if drafts!=looks or selected!=active_look else "小满"

func editor_action(id):
	match id:
		"cancel_face":
			opening()
			return
		"save_face":
			for i in 3:prefs.set_value("appearance","slot"+str(i),drafts[i])
			prefs.set_value("appearance","active",selected)
			if prefs.save(PATH)!=OK:
				ui.edit_status.text="保存失败，请重试"
				for i in 3:prefs.set_value("appearance","slot"+str(i),looks[i])
				prefs.set_value("appearance","active",active_look)
				return
			active_look=selected
			looks=drafts.duplicate(true)
			opening()
			return
		"expression":lit_preview=not lit_preview
		"front":turning=0.
		"random_face":drafts[selected]=Look.randomize_look(drafts[selected])
		"reset_face":drafts[selected]=Look.read({})
		_:
			var key=id.left(-1)
			var idx=int(id.right(1))
			if key=="slot":selected=idx
			elif key=="tab":tab_index=idx
			elif Look.OPTIONS.has(key):drafts[selected][key]=idx
			else:return
	girl.apply_look(drafts[selected])
	refresh()
