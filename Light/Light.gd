extends Node3D
const Hero=preload("res://Characters/Xiaoman.gd")
const Valley=preload("res://World/Valley.gd")
const Look=preload("res://Characters/Look.gd")
const Screen=preload("res://UI/Screen.gd")
const HOME=Vector3(-1.0,0,-2.10)
const GRAVITY=17.0
const JUMP_SPEED=5.8
const LAND_TIME=.21
var PATH="user://Light.ini" if not OS.get_cmdline_user_args().has("--review") else "user://qa.ini"
var girl=Hero.new()
var valley=Valley.new()
var ui=Screen.new()
var languages=preload("res://UI/LanguageMenu.gd").new()
var meditation=preload("res://Audio/Meditation.gd").new()
var lotus=preload("res://Audio/Lotus.gd").new()
var trip=preload("res://Gameplay/FieldTrip.gd").new()
var cam=Camera3D.new()
const SaveStore = preload("res://Core/SaveStore.gd")
const Dialogue = preload("res://Data/dialogues.json")
var prefs=SaveStore.new()
const Profile=preload("res://Core/CharacterProfile.gd")
var creator=preload("res://Gameplay/CharacterCreator.gd").new()
# Audio tables are ordered Chinese, English.
var language_index: int:
	get: return int(prefs.settings.language=="en")
var nickname: String:
	get: return prefs.progress.character.get("name","")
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
var airborne=false
var vertical_speed=0.
var jump_height=0.
var flight_time=0.
var landing_left=0.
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
var quality_menu=false

func _ready():
	if PATH.is_empty() or OS.get_cmdline_user_args().has("--model"):
		prefs.defaults()
	else:
		prefs.open(PATH)
	apply_language(prefs.settings.language)
	load_looks()
	saved=prefs.progress.story.lit
	mute=prefs.settings.mute
	valley.set_quality(prefs.settings.get("quality",""))
	valley.layout=$World.snapshot()
	add_child(valley)
	valley.village.restore(prefs.progress.garden,prefs.save_garden)
	valley.village.changed.connect(save_progress)
	add_child(trip)
	add_child(creator)
	girl.name="Player"
	add_child(girl)
	add_child(cam)
	cam.near=.035
	cam.far=245
	cam.current=true
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	layer.add_child(languages)
	languages.hide()
	languages.picked.connect(close_languages)
	ui.picked.connect(action)
	ui.tuned.connect(adjust_face)
	ui.turned.connect(func(dx):turning=wrapf(turning+dx*.0085,-PI,PI))
	get_viewport().size_changed.connect(refresh)
	music=sound(preload("res://Assets/Audio/music.wav"),-9)
	rain=sound(preload("res://Assets/Audio/rain.wav"),-6)
	birds=sound(preload("res://Assets/Audio/birds.wav"),-30)
	chime=sound(preload("res://Assets/Audio/chime.wav"),-9,false)
	AudioServer.set_bus_mute(0,mute)
	ui.muted=mute
	add_child(meditation)
	add_child(lotus)
	started=true
	opening()
	if OS.get_cmdline_user_args().has("--review"):review()
	if OS.has_feature("editor") and OS.get_cmdline_user_args().has("--model"):export_model()

func apply_language(code):
	prefs.settings.language=code
	TranslationServer.set_locale(code)
	get_window().title="Light" if code=="en" else ProjectSettings.get_setting("application/config/name")

func close_languages(code=""):
	languages.hide()
	get_tree().quit_on_go_back=true
	if code in ["zh","en"] and code!=prefs.settings.language:
		apply_language(code)
		prefs.save_settings()
		refresh()
		if mode=="walk":trip.update(0.)

func sound(stream,db,loop=true):
	var a=AudioStreamPlayer.new()
	a.stream=stream
	a.volume_db=db
	if loop:stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	if loop:stream.loop_end=int(stream.get_length()*stream.mix_rate)
	add_child(a)
	if loop and not PATH.is_empty() and not OS.get_cmdline_user_args().has("--model"):a.play()
	return a

func opening():
	languages.hide()
	creator.stage=""
	get_tree().quit_on_go_back=true
	girl.play_gesture("")
	quality_menu=false
	trip.reset()
	reset_jump()
	if started:valley.meadow.follow(HOME)
	if tea_tween:tea_tween.kill()
	mode="title";step=0;scene_time=0;reply=0
	velocity=Vector3.ZERO;up=0;lift=0;warmth=0;target=0
	indoor_reset()
	valley.cup.position=Vector3.ZERO
	girl.position=HOME
	girl.rotation=Vector3.ZERO
	girl.apply_look(looks[active_look])
	girl.apply_outfit(Profile.outfit_index(prefs.progress.character))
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
		"title":
			if quality_menu:ui.quality_panel(valley.Presets.data,valley.quality_id)
			else:ui.opening(valley.quality.name,nickname,prefs.has_legacy_progress())
			if not prefs.locked.is_empty() or not prefs.failed.is_empty():
				ui.text(ui.t("保存失败，请重试"),ui.width-490,ui.height-86,320,51,19,ui.GOLD,true)
		"create":creator.view.render(ui,creator)
		"edit":ui.mirror(drafts[selected],selected,tab_index,lit_preview,drafts!=looks or selected!=active_look,nickname,creator.stage=="face")
		"story":dialogue()
		"rise":ui.clear()
		"walk":
			if trip.panel not in ["bag","harvest","letters"]:
				ui.roam(got)
				ui.update_goal(got,indoors)
				ui.note("")
			trip.attach()
		"end":ui.ending(nickname)
	if languages.visible:languages.render()

func dialogue():
	var scene=Dialogue.data[step]
	ui.dialogue(nickname if scene.speaker=="player" else ui.t(scene.speaker),scene.lines[mini(reply,scene.lines.size()-1)],scene.choices,scene.action,1)

func save_progress():
	if prefs.save_progress()!=OK:
		note(ui.t("保存失败，请重试"))

func toggle_mute():
	mute=not mute
	AudioServer.set_bus_mute(0,mute)
	ui.muted=mute
	if is_instance_valid(ui.weather):ui.weather.text=ui.t("开声音") if mute else ui.t("静音")
	prefs.settings.mute=mute
	prefs.save_settings()

func action(id):
	if lotus.opened or languages.visible:return
	if id=="languages" and not quality_menu and (mode in ["title","story","end"] or (mode=="walk" and trip.panel=="")):
		stick_id=-2
		look_id=-2
		stick_pos=Vector2.ZERO
		get_tree().quit_on_go_back=false
		languages.render()
		return
	if mode=="title" and id=="quality":
		quality_menu=not quality_menu
		refresh()
		return
	if quality_menu:
		if id.begins_with("preset_"):
			valley.set_quality(id.trim_prefix("preset_"))
			prefs.settings.quality=valley.quality_id
			prefs.save_settings()
			quality_menu=false
			refresh()
		return
	if mode=="create":
		creator.handle(id)
		return
	if mode=="title" and id in ["start","yard","edit","replay","profile"]:
		if nickname.is_empty() or id=="profile":
			creator.begin("yard" if id=="yard" else ("start" if nickname.is_empty() else "profile"))
			return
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
		"jump":jump()
		"wave":
			if mode=="walk" and trip.panel=="" and not airborne and landing_left<=0. and footspeed<.08 and trip.target<0 and not auto_go:
				girl.play_gesture("wave")
		"meditate":
			girl.play_gesture("")
			trip.cancel()
			if mode=="walk" and airborne:
				settle_jump()
			if mode in ["title","walk"]:meditation.enter()
		"edit":
			mode="edit"
			get_tree().quit_on_go_back=false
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
				prefs.progress.story.lit=true
				save_progress()
				chime.play()
			refresh()
		"run":
			running=not running
			ui.run_button.text=ui.t("步行") if running else ui.t("奔跑")
		"auto":
			auto_go=not auto_go
			auto_index=0
			if girl.position.z< -2.56:auto_index=2
			if auto_go and got==4:
				auto_go=false
				note(ui.t("已经集齐啦。可以自由走走，也可以回到屋子。"))
			ui.auto_walk=auto_go
			ui.update_goal(got,indoors)

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and not lotus.opened:
		if languages.visible:close_languages()
		elif not creator.stage.is_empty():creator.back()
		elif mode=="edit":opening()
		elif mode=="walk" and trip.panel!="":action("close")

func _unhandled_input(e):
	if languages.visible:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:close_languages()
		return
	if quality_menu:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:action("quality")
		return
	if lotus.opened:return
	if mode=="create" or mode=="edit":
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE:
				if creator.stage.is_empty():opening()
				else:creator.back()
			elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				if mode=="edit":action("save_face")
				elif creator.stage=="pick":action("customize")
				elif creator.stage=="name":action("check_name")
				elif creator.stage=="confirm":action("confirm_character")
		return
	if mode=="walk" and trip.panel!="":
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode in [KEY_ESCAPE,KEY_M,KEY_B]:action("close")
			elif e.keycode==KEY_L:action("close" if trip.panel=="letters" else "letters")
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
				elif mode=="walk" and e.keycode==KEY_SPACE:jump()
			KEY_R:yaw=0;tilt=.13;zoom=5.16
			KEY_E:if mode=="walk":action("interact")
			KEY_M:if mode=="walk":action("map")
			KEY_B:if mode=="walk":action("bag")
			KEY_L:if mode=="walk":action("letters")
			KEY_G:if mode=="walk":action("wave")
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
	if languages.visible:return
	if mode=="meditation" and meditation.curtain.consume(e):
		get_viewport().set_input_as_handled()
		return
	if lotus.opened:
		lotus.handle_key(e)
		return
	if mode!="walk":return
	# A second finger doesn't generate a mouse press while the stick is held.
	if e is InputEventScreenTouch and e.pressed and ui.visible and trip.panel=="":
		if ui.jump_button.get_global_rect().has_point(e.position):
			jump()
			get_viewport().set_input_as_handled()
			return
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

func reset_jump():
	airborne=false
	vertical_speed=0.
	jump_height=0.
	flight_time=0.
	landing_left=0.

func jump():
	if mode!="walk" or airborne or lotus.opened or trip.panel!="":return
	airborne=true
	flight_time=0.
	landing_left=0.
	vertical_speed=4.35 if indoors else JUMP_SPEED

func settle_jump():
	reset_jump()
	var ground_y=valley.meadow.ground(girl.position.x,girl.position.z)
	girl.position.y=maxf(ground_y,valley.fence_top(girl.position))
	jump_height=girl.position.y-ground_y

func update_height(dt):
	var ground_y=valley.meadow.ground(girl.position.x,girl.position.z)
	var floor_y=maxf(ground_y,valley.fence_top(girl.position))
	landing_left=maxf(0.,landing_left-dt)
	# A player who stops on a railing can step off either side.
	if not airborne and jump_height>0. and floor_y<girl.position.y-.1:
		airborne=true
		landing_left=0.
	if not airborne:
		girl.position.y=floor_y
		jump_height=floor_y-ground_y
		return
	# Integrate in world space so the trajectory doesn't follow the hills.
	flight_time+=dt
	girl.position.y+=(vertical_speed-.5*GRAVITY*dt)*dt
	vertical_speed-=GRAVITY*dt
	# The low timber lintel spans the doorway at z = -2.8.
	if absf(girl.position.z+2.8)<.46 and absf(girl.position.x-1.83)<.9 and girl.position.y>.58:
		girl.position.y=.58
		vertical_speed=minf(0.,vertical_speed)
	jump_height=girl.position.y-ground_y
	if girl.position.y<=floor_y:
		settle_jump()
		landing_left=LAND_TIME

func moving(dt):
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
			if dest==null:
				auto_go=false
				dest=girl.position
			elif closest>1.68:dest=Vector3(valley.road(girl.position.z+sign(dest.z-girl.position.z)*1.24),0,girl.position.z+sign(dest.z-girl.position.z)*1.24)
		dir=dest-girl.position
		dir.y=0.
		if dir.length()<.23:auto_index+=1
		dir=dir.normalized()
		yaw=lerp_angle(yaw,0,dt*3)
	var fast=running or Input.is_key_pressed(KEY_SHIFT)
	var speed=(5.95 if not indoors and not auto_go else 4.95) if fast else 2.02
	# The grid includes safe turns around fences. Inertia could cut through a gatepost.
	var acceleration=8. if airborne and not auto_go else 15.8
	velocity=dir*speed if trip.target!=-1 else velocity.move_toward(dir*speed,dt*acceleration)
	var old=girl.position
	var delta=velocity*dt
	var nx=old+Vector3(delta.x,0,0)
	if valley.passable(nx):girl.position=nx
	var nz=girl.position+Vector3(0,0,delta.z)
	if valley.passable(nz):girl.position=nz
	footspeed=old.distance_to(girl.position)/maxf(.0001,dt)
	update_height(dt)
	if dir.length()>.05:
		girl.rotation.y=lerp_angle(girl.rotation.y,atan2(dir.x,dir.z),1-exp(-dt*11))
	if indoors and not valley.in_house(girl.position):
		indoors=false
		valley.village.visit()
		note(nickname+ui.t("  ·  原来雨后的风，是青草的味道。"))
	elif not indoors and valley.in_house(girl.position):
		indoor_reset()
		note(nickname+ui.t("  ·  回来啦。窗边的位子还在。"))
	ui.auto_walk=auto_go
	ui.update_goal(got,indoors)
	trip.update(dt)
	ui.knob.position=ui.stick.position+Vector2(51,51)+stick_pos*52
	if (auto_go or trip.target!=-1) and footspeed<.07 and velocity.length()>.5:
		trip.cancel()
		auto_go=false
		note(ui.t("前面有东西挡住了，换个方向走走吧。"))
	var reach=girl.position+Vector3.UP*(1.-jump_height)
	for i in 4:
		var b=valley.blooms[i]
		if trip.target==-1 and b.visible and b.position.distance_to(reach)<.92:
			b.visible=false;got+=1;chime.play()
			note(ui.t(["好像踩进了一小片阳光。","你听，树上有只鸟在唱歌。","想跑就跑吧，不用赶到哪里去。","把今天的风，夹进雨声手记。"][got-1]))
			if got==4:auto_go=false
	if got==4 and not done and not airborne:
		done=true
		velocity=Vector3.ZERO
		mode="end";scene_time=0;refresh()

func compose(snap=false):
	var aim
	var pos
	var fov
	var hero=girl.position
	var focus=hero+Vector3(0,.96,0)
	cam.h_offset=0.0
	var preview=mode=="walk" and trip.previewing()
	girl.visible=not preview
	if preview:
		aim=valley.village.WINDOW+Vector3(0,.39,0)
		pos=aim+Vector3(-.18,.085,1.61)
		fov=rad_to_deg(2.*atan(tan(deg_to_rad(21.))*ui.height/768.))
		cam.h_offset=(trip.bag.WIDTH+trip.bag.MARGIN)*1.61*tan(deg_to_rad(fov*.5))/ui.height
	elif mode=="create":
		var close=creator.stage=="name"
		var distance=1.95 if close else 3.22
		aim=hero+Vector3(0,1.32 if close else .87,0)
		pos=aim+Vector3(0,.21,distance)
		fov=40. if close else 44.
		cam.h_offset=(ui.width*.5-ui.mirror_x)*2.*distance*tan(deg_to_rad(fov*.5))/ui.height
	elif mode=="edit":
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
		# Follow only part of the arc to keep the horizon steady.
		focus.y-=jump_height*.68
		if indoors:
			hero.y-=jump_height*.55
			var dst=clampf(3.53-hero.z,.59,3.22)
			pos=hero+Vector3(.03,2.38 if dst>1.6 else 2.71,dst)
			aim=hero+Vector3(0,.91,0)
		else:
			aim=focus+Vector3(0,.31,0)
			pos=valley.safe_camera(aim,aim+Vector3(0,sin(tilt),cos(tilt)).rotated(Vector3.UP,yaw)*zoom)
		if trip.panel=="bag":
			# Pan the lens without moving the camera through nearby walls.
			var offset=(trip.bag.WIDTH+trip.bag.MARGIN)*tan(deg_to_rad(fov*.5))/ui.height
			aim+=(aim-pos).normalized().cross(Vector3.UP).normalized()*aim.distance_to(pos)*offset
	var a=1.0 if snap else 1.0-exp(-get_process_delta_time()*6.2)
	cam.position=cam.position.lerp(pos,a)
	var dest=cam.global_transform.looking_at(aim,Vector3.UP)
	cam.quaternion=cam.quaternion.slerp(dest.basis.get_rotation_quaternion(),a).normalized()
	cam.fov=lerpf(cam.fov,fov,a)
	valley.inside.visible=mode!="create" and (preview or indoors or cam.position.z< -3.29 or abs(cam.position.x)>4.68 or cam.position.z>4.4)
	if is_instance_valid(ui.tea_mark):
		var point=girl.spark.global_position if step==4 else Vector3(-1.68,.82,-1.962)
		ui.tea_mark.position=cam.unproject_position(point)+Vector2(-178,-45)

func _process(delta):
	if debug_shots:return
	simulate(delta if mode=="meditation" else minf(delta,.05))

func simulate(dt):
	if lotus.opened or languages.visible:return
	if mode=="meditation":
		meditation.tick(dt)
		return
	total+=dt;scene_time+=dt
	if mode=="create":
		creator.pose(dt)
		compose(true)
		return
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
			note(ui.t("向右走到门口，或点「沿路走」自动出门。"))
	elif mode=="walk":
		notice_time-=dt
		if notice_time<=0:ui.note("")
		if trip.panel!="":trip.tick_panel(dt)
		else:moving(dt)
		if airborne or trip.target>=0 or trip.panel!="":
			girl.play_gesture("")
		if girl.gesture=="wave":
			var facing=cam.position-girl.position
			girl.rotation.y=lerp_angle(girl.rotation.y,atan2(facing.x,facing.z),1.-exp(-dt*10.))
	elif mode=="end":
		girl.rotation.y=lerp_angle(girl.rotation.y,PI+.38,dt*4.2)
	girl.pose(dt,warmth,up,footspeed if mode=="walk" else .0,lift)
	if mode=="walk" and (airborne or landing_left>0.):
		var air=smoothstep(0.,.12,flight_time)*smoothstep(0.,.37,jump_height)
		girl.jump_pose(air,clampf(-vertical_speed/5.,0.,1.),sin(PI*landing_left/LAND_TIME))
	compose()


const EXPORT_ROOT="res://../Exports"
const CHARACTER_FILE="Characters/xiaoman.glb"

func export_model():
	var err=write_model()
	print("Model export: ",err)
	get_tree().quit(err)

func write_model():
	var path=ProjectSettings.globalize_path(EXPORT_ROOT).simplify_path().path_join(CHARACTER_FILE)
	var err=DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if err!=OK:return err
	return preload("res://Characters/CharacterExport.gd").write(self,path)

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
	# Exercise the packaged translation and logo, then run the usual Chinese review.
	action("languages")
	languages.picked.emit("en")
	if ui.t("返回标题")!="Main menu" or ui.localized_texture(ui.TITLES)!=ui.TITLES.en or meditation.lang!=1:
		get_tree().quit(23)
		return
	await shot("title_en")
	action("languages")
	languages.picked.emit("zh")
	print("CHECK bundled languages passed")
	if nickname.is_empty():
		action("start")
		if creator.stage=="pick":
			action("customize")
			action("save_face")
		creator.view.set_name_text(creator,"小雨")
		action("check_name")
		action("confirm_character")
		if nickname!="小雨" or mode!="story":
			get_tree().quit(14)
			return
		opening()
	print("CHECK local profile ",nickname)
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
	var check_store=SaveStore.new()
	check_store.open(PATH)
	prefs.progress.appearance=check_store.progress.appearance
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
	prefs.settings.meditation.clear()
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
	action("dark")
	propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	simulate(1.)
	if not get_viewport().disable_3d or meditation.elapsed!=13. or meditation.scene!="playing" or meditation.narration.stream_paused:
		get_tree().quit(19)
		return
	propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	print("CHECK unfocused meditation passed")
	var wake_key=InputEventKey.new()
	wake_key.keycode=KEY_ESCAPE
	wake_key.pressed=true
	get_viewport().push_input(wake_key,true)
	simulate(2.)
	if get_viewport().disable_3d or meditation.curtain.visible or mode!="meditation" or meditation.scene!="playing":
		get_tree().quit(20)
		return
	print("CHECK dark listening and wake passed")
	simulate(45.)
	if meditation.scene!="done":
		get_tree().quit(8)
		return
	action("again")
	action("length7")
	action("sound1")
	action("begin")
	action("dark")
	simulate(1.)
	if meditation.clock_label.text!="59:59" or not meditation.fire or not meditation.readout.is_visible_in_tree():
		get_tree().quit(21)
		return
	simulate(3599.)
	simulate(1.5)
	if meditation.scene!="done" or meditation.curtain.visible:
		get_tree().quit(22)
		return
	print("CHECK hour with fireplace passed")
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
	action("jump")
	forward_time(20)
	if not airborne or jump_height<.9:
		get_tree().quit(12)
		return
	forward_time(36)
	if airborne or jump_height!=0.:
		get_tree().quit(13)
		return
	print("CHECK jump and landing passed")
	action("map")
	action("travel3")
	forward_time(525)
	if trip.near!=4 or trip.target!=-1:
		get_tree().quit(10)
		return
	if not valley.village.lit[0]:action("interact")
	if not valley.village.lit[0]:
		get_tree().quit(11)
		return
	print("CHECK meadow and lamp passed")
	action("interact")
	if trip.panel!="letters" or not ui.has_node("gift2"):
		get_tree().quit(18)
		return
	action("close")
	print("CHECK neighbor letters passed")
	action("bag")
	if trip.panel!="bag" or not ui.has_node("item0"):
		get_tree().quit(15)
		return
	action("bag_harvest")
	forward_time(5)
	if not trip.previewing() or not valley.inside.visible or girl.visible:
		get_tree().quit(16)
		return
	action("close")
	if not girl.visible or trip.panel!="":
		get_tree().quit(17)
		return
	print("CHECK backpack and windowsill passed")
	for player in find_children("*","AudioStreamPlayer",true,false):player.stop()
	await get_tree().create_timer(.55).timeout
	get_tree().quit()


func load_looks():
	looks.clear()
	for i in 3:
		looks.append(Look.read(prefs.progress.appearance.get("slot"+str(i),Look.SEEDS[i])))
	active_look=clampi(int(prefs.progress.appearance.get("active",0)),0,2)

func pose_for_mirror(dt):
	girl.pose(dt,1. if lit_preview else .0,0.,.0,.0)
	girl.rotation.y=turning
	girl.chest.rotation.x=.058
	girl.head.rotation.x=-.044+.012*sin(girl.clock*1.84)
	girl.head.rotation.y=.025*sin(girl.clock*.92)
	girl.head.rotation.z=.013*cos(girl.clock*.83)
	girl.rig.sync(girl)
	girl.spark.visible=false
	girl.light.light_energy=.225

func adjust_face(key,value):
	if mode!="edit":return
	drafts[selected][key]=value
	girl.apply_look(drafts[selected])
	if creator.stage.is_empty():ui.edit_status.text=ui.t("未保存") if drafts!=looks or selected!=active_look else nickname

func editor_action(id):
	match id:
		"cancel_face":
			if creator.stage=="face":creator.back()
			else:opening()
			return
		"save_face":
			if creator.stage=="face":
				creator.show_stage("name")
				return
			if prefs.save_character(nickname,selected,girl.outfit,drafts)!=OK:
				ui.edit_status.text=ui.t("保存失败，请重试")
				return
			load_looks()
			opening()
			return
		"expression":lit_preview=not lit_preview
		"front":turning=0.
		"random_face":drafts[selected]=Look.randomize_look(drafts[selected])
		"reset_face":drafts[selected]=Look.read(Look.SEEDS[selected] if creator.stage=="face" else {})
		_:
			var key=id.left(-1)
			var idx=int(id.right(1))
			if key=="slot":selected=idx
			elif key=="tab":tab_index=idx
			elif Look.OPTIONS.has(key):drafts[selected][key]=idx
			else:return
	girl.apply_look(drafts[selected])
	refresh()
