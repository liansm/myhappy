extends Node

const Guide = preload("res://Audio/Guidance.gd")
const Mark = preload("res://Audio/SoundMark.gd")
const MINUTES = [1, 3, 5, 10]
const TRACKS = [preload("res://Assets/Audio/shore.ogg"), preload("res://Assets/Audio/hearth.ogg"), preload("res://Assets/Audio/window.ogg"), preload("res://Assets/Audio/moon.ogg")]
const LEVEL = [0., 0., 0., -7.]
const VOICES = [["仅文字", "轻柔女声", "低沉男声"], ["Text only", "Soft female", "Deep male"]]
const NAMES = [["海浪","炉火","窗雨","无环境声"],["Waves","Fireplace","Rain","None"]]
const GUIDES = [["无引导","聆听周围","自然呼吸","善待自己"],["Off","Listening","Breathing","Self-kindness"]]

@onready var game = get_parent()
@onready var ui = game.ui
var previous = ""
var original_pose: Transform3D
var players = []
var scene = "setup"
var ambience = 0
var guide = 0
var length_index = 1
var lang = 0
var volume = [65, 0, 85]
var elapsed = 0.
var preview = false
var voice = 0
var narration = AudioStreamPlayer.new()
var duck_db = 0.
var hidden_time = false
var show_help = false
var last_line = ""
var clock_label
var cue_label
var preview_button
var left = 0.
var top = 0.

func _ready():
	add_child(narration)
	for stream in TRACKS:
		var p = AudioStreamPlayer.new()
		p.stream = stream
		stream.loop = true
		add_child(p)
		players.append(p)

func words(zh, en):
	return zh if lang == 0 else en

func duration():
	return MINUTES[length_index] * 60

func enter():
	previous = game.mode
	game.lotus.enter_session()
	original_pose = game.girl.transform
	game.mode = "meditation"
	game.stick_id = -2
	game.look_id = -2
	game.stick_pos = Vector2.ZERO
	game.velocity = Vector3.ZERO
	game.footspeed = 0.
	game.auto_go = false
	game.girl.position = game.HOME
	game.girl.rotation = Vector3.ZERO
	game.girl.movement = 0.
	game.valley.inside.visible = true
	get_tree().quit_on_go_back = false
	for p in [game.music, game.rain, game.birds, game.chime]:
		p.stream_paused = true
	for key in ["ambience","length_index","lang","guide"]:
		set(key, clampi(int(game.prefs.settings.meditation.get(key, get(key))), 0, 1 if key == "lang" else 3))
	for i in volume.size():
		volume[i] = clampi(int(game.prefs.settings.meditation.get("volume%d"%i, volume[i])), 0, 100)
	scene = "setup"
	elapsed = 0.
	preview = false
	voice = 0
	hidden_time = false
	show_help = false
	update_light()
	render()
	tick(0.)

func update_light():
	game.valley.set_day([.58,.31,.17,.44][ambience])
	if ambience == 1:
		game.valley.weather.visible = false
		game.valley.room_fill.light_color = Color("ffb56c")
		game.valley.room_fill.light_energy = .95
		game.valley.window_light.light_color = Color("ffaf67")

func leave():
	stop_audio()
	get_tree().quit_on_go_back = true
	game.mode = previous
	game.lotus.leave_session()
	game.valley.set_day(game.warmth)
	game.girl.transform = original_pose
	game.girl.resting = false
	game.girl.pose(0.,game.warmth,game.up,0.,game.lift)
	for p in [game.music, game.rain, game.birds, game.chime]:
		p.stream_paused = false
	game.refresh()
	game.compose(true)

func save_preferences():
	for key in ["ambience","length_index","lang","guide"]:
		game.prefs.settings.meditation[key]=get(key)
	for i in volume.size():
		game.prefs.settings.meditation["volume%d"%i]=volume[i]
	game.prefs.save_settings()

func stop_voice():
	narration.stop()
	narration.stream_paused = false
	last_line = ""

func speak(index):
	if game.mute or voice == 0 or guide == 0 or volume[2] == 0:return
	narration.stream = load(Guide.clip_path(guide,lang,voice,index))
	narration.volume_linear = volume[2] * .01
	narration.play()

func sample_voice():
	if voice and guide and not game.mute:
		preview = true
		speak(Guide.cue_index(elapsed, duration()))

func stop_audio():
	stop_voice()
	duck_db = 0.
	for p in players:
		p.stop()
	preview = false

func sync_audio(dt):
	var audible = preview or scene == "playing"
	var fade = minf(1., (duration()-elapsed)/3.) if scene=="playing" else 1.
	var speaking = narration.playing and not narration.stream_paused and volume[2] > 0
	# The clips start with a short lead-in. Lower both beds before the first
	# syllable, then ease them back up after the last one.
	if audible:
		var tau = .095 if speaking else .85
		duck_db = lerpf(duck_db, -7.5 if speaking else 0., 1. - exp(-dt/tau))
	game.lotus.session_gain = db_to_linear(duck_db) * fade if audible else 0.
	for i in players.size():
		var p = players[i]
		var vol = volume[1] if i==3 else (volume[0] if ambience==i else 0)
		if i == 3 and game.lotus.selected >= 0:vol = 0
		var goal = db_to_linear(LEVEL[i] + duck_db) * vol * .01 * fade if audible and not game.mute else 0.
		if goal > 0 and not p.playing:
			p.volume_db = -80.
			p.play()
		if not p.playing:continue
		p.stream_paused = not audible or game.mute
		if p.stream_paused:continue
		var gain = move_toward(p.volume_linear, goal, dt*(5.0 if speaking else 1.1))
		if gain <= .0001 and goal == 0:
			p.stop()
		else:
			p.volume_linear = maxf(.0001, gain)

func _notification(what):
	if not is_node_ready() or game.mode != "meditation":return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not game.lotus.opened:leave()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if scene=="playing":
			select("pause")
		elif preview:
			select("preview")

func select(id):
	match id:
		"help":
			stop_voice()
			show_help = not show_help
			preview = false
		"leave":
			leave()
			return
		"language":
			lang = 1-lang
			stop_voice()
			save_preferences()
		"mute":
			game.toggle_mute()
			stop_voice()
		"piano":
			game.lotus.restore()
			preview = true
		"preview":
			preview = not preview
			stop_voice()
			if preview:sample_voice()
		"begin":
			save_preferences()
			stop_voice()
			preview = false
			scene = "playing"
		"pause":
			if scene not in ["playing","paused"]:return
			scene = "paused" if scene=="playing" else "playing"
			narration.stream_paused = scene=="paused"
		"adjust":
			stop_voice()
			scene = "adjust"
		"again":
			elapsed = 0.
			scene = "setup"
		"time":
			hidden_time = not hidden_time
		_:
			var index = id.right(1).to_int()
			if id.begins_with("sound"):
				ambience = index
				preview = true
				update_light()
			elif id.begins_with("guide"):
				stop_voice()
				guide = index
				if guide == 0:voice = 0
				else:sample_voice()
			elif id.begins_with("voice") and guide:
				stop_voice()
				voice = index
				sample_voice()
			elif id.begins_with("length") and scene=="setup":
				length_index = index
	sync_audio(0.)
	render()
	tick(0.)

func tick(dt):
	if scene=="playing":
		elapsed = minf(duration(), elapsed + dt)
		if elapsed >= duration():
			stop_audio()
			scene = "done"
			render()
	sync_audio(dt)
	game.girl.resting = scene in ["playing","paused"]
	game.girl.pose(minf(dt,.06)*.68,.88,0.,0.,0.)
	game.girl.spark.visible = false
	if scene not in ["playing","paused"]:return
	var remain = ceili(duration() - elapsed)
	clock_label.text = "%02d:%02d" % [floori(remain/60.),remain%60]
	if scene=="playing" and guide:
		var line = Guide.cue(guide,lang,elapsed,duration())
		cue_label.text = line
		if line!=last_line:
			last_line = line
			speak(Guide.cue_index(elapsed, duration()))

func render():
	ui.clear()
	top = (ui.height-768)*.5
	left = maxf(50,ui.width*.25-298)
	game.cam.h_offset = 0
	game.cam.fov = 40
	game.cam.position = game.HOME+Vector3(-.49,1.25,2.25)
	game.cam.look_at(game.HOME+Vector3(-.49,.966,.04))
	game.cam.h_offset = -.066 - .32*(ui.width/ui.height - 1.33)
	ui.fade(true,"0b1932ff",.78)
	ui.fade(true,"0d193af4",.62)
	ui.button("leave",words("退出冥想","Exit"),34,27,130,52,false,19)
	ui.button("mute",words("开启声音","Unmute") if game.mute else words("全局静音","Mute all"),ui.width-176,27,140,52,false,18)
	if scene in ["setup","adjust"]:
		ui.button("lotus",words("音乐","Music"),ui.width-442,27,118,52,false,18)
		ui.button("language",words("English","中文"),ui.width-309,27,118,52,false,18)
		if show_help:
			help_page()
		else:
			ui.button("help",words("练习说明","About"),178,27,133,52,false,19)
			setup()
	else:
		session()

func help_page():
	var y = top+104
	ui.text(words("按自己的节奏来","At your own pace"),left,y,596,61,35,ui.GOLD)
	var lines = [
		words("可以只听声音。把音量调低一些，找一个方便休息的地方。睁眼、走神、动一动都可以。","Try listening at low volume in a place where you can rest. You can move, keep your eyes open or let your mind wander."),
		words("如果注意呼吸让你紧张，随时可以停下，看看周围熟悉的东西。不必等到倒计时结束。","If noticing your breath feels unsettling, stop and look at something familiar. You can leave before the timer ends."),
		words("如果难受一直没有缓解，或影响了睡眠、上学或工作，可以告诉信任的人，寻求专业帮助。青少年也可以先找信任的大人聊聊。","If distress continues or affects sleep, school or work, tell someone you trust and seek professional support. If you are a teen, consider talking to a trusted adult."),
		words("可以只看文字，或试听两种合成配音。人声响起时背景会自动变轻。所有声音都在本机播放，游戏不录音。","Choose text only or try two synthesized voices. The background softens during speech. All audio plays offline. Nothing is recorded.")
	]
	for i in lines.size():
		var h = y+78+i*113
		ui.sparkle(left+10,h+26,9)
		var label = ui.text("",left+38,h,558,110,19)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label.text = lines[i]
	ui.button("help",words("回到设置","Back to settings"),left,y+548,596,62,true,21)

func icon(kind,x,y,w,selected=false):
	var mark = Mark.new()
	mark.kind = kind
	if selected:mark.ink = Color("243957")
	ui.place(mark,x,y,w,w)

func setup():
	var x = left
	var y = top+96
	ui.sparkle(x+13,y+28,15)
	ui.text(words("窗边冥想","By the window"),x+41,y-4,372,60,38)
	preview_button = ui.button("preview","",x+456,y+3,140,50,false,19)
	preview_status()
	for i in 4:
		var a = x+i*152
		var b = ui.button("sound%d"%i,"",a,y+76,140,106,ambience==i)
		for state in ["normal","hover","pressed"]:
			b.get_theme_stylebox(state).set_corner_radius_all(21)
		icon(i,a+49,y+88,42,ambience==i)
		var name_label = ui.text(NAMES[lang][i],a,y+131,140,42,19,"172644" if ambience==i else "fff9ed",true)
		name_label.remove_theme_color_override("font_shadow_color")
	mixer(0,words("环境声","Ambience"),x,y+197)
	if game.lotus.selected < 0:
		mixer(1,words("月光钢琴","Piano"),x,y+250)
	else:
		var title = game.lotus.title()
		if game.lotus.paused:title += words(" · 已暂停"," · Paused")
		ui.text(title,x,y+250,308,53,19,ui.GOLD)
		ui.button("lotus",words("切换音乐","Music"),x+318,y+252,130,49,false,18)
		ui.button("piano",words("换回钢琴","Use piano"),x+462,y+252,134,49,false,18)
	ui.panel(x,y+309,596,1,"dce8ff55","00000000",0)
	ui.text(words("引导词","Guidance"),x,y+323,92,53,19,ui.GOLD)
	for i in 4:
		ui.button("guide%d"%i,GUIDES[lang][i],x+94+128*i,y+323,118,53,guide==i,17)
	if guide:
		for i in 3:
			ui.button("voice%d"%i,VOICES[lang][i],x+i*119,y+390,110,50,voice==i,17)
		if voice:
			mixer(2,words("人声","Voice"),x+366,y+388)
		else:
			ui.text(words("点击音色试听","Pick a voice to listen"),x+355,y+391,241,49,17,"dfebff",true)
	else:
		ui.text(words("只听声音。选择一组引导词，还可以试听两种配音。","Listen only, or pick a guide to try two voices."),x,y+391,596,49,17,"dfebff",true)
	if scene=="setup":
		ui.text(words("时长","Time"),x,y+458,92,53,21,ui.GOLD)
		for i in 4:
			ui.button("length%d"%i,str(MINUTES[i])+words(" 分钟"," min"),x+94+128*i,y+458,118,53,length_index==i,18)
	else:
		ui.text(words("计时已暂停，更换声音或引导后可继续。","Timer paused. Change your mix or guide, then resume."),x,y+458,596,53,18,"dfebff",true)
	ui.button("begin",words("开始冥想","Start") if scene=="setup" else words("继续冥想","Resume"),x,y+537,596,63,true,24)
	ui.text(words("不舒服就停下来，看看周围。仅供放松，不能替代专业诊疗。","Stop if uncomfortable and look around. For relaxation only."),x-10,y+612,616,40,17,"e3eafa",true)

func preview_status():
	preview_button.text = words("已静音","Muted") if game.mute else (words("停止试听","Stop") if preview else words("试听","Preview"))
	preview_button.disabled = game.mute

func mixer(channel, title, x, y):
	var speech = channel==2
	ui.text(title,x,y,60 if speech else 120,53,18 if speech else 19)
	var slider = HSlider.new()
	slider.value = volume[channel]
	slider.focus_mode = Control.FOCUS_NONE
	slider.add_theme_stylebox_override("slider",ui.style("aabedd70","00000000",5))
	slider.add_theme_constant_override("center_grabber",1)
	for part in ["grabber_area","grabber_area_highlight"]:
		var bar = ui.style("ffda98","00000000",5)
		bar.content_margin_top = 4
		bar.content_margin_bottom = 4
		slider.add_theme_stylebox_override(part,bar)
	slider.get_theme_stylebox("slider").content_margin_top = 4
	slider.get_theme_stylebox("slider").content_margin_bottom = 4
	ui.place(slider,x+(58 if speech else 126),y,129 if speech else 404,53)
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	var label = ui.text(str(volume[channel]),x+(189 if speech else 535),y,44 if speech else 61,53,18,ui.GOLD,true)
	slider.value_changed.connect(func(v):
		volume[channel] = roundi(v)
		label.text = str(volume[channel])
		if speech:
			narration.volume_linear = v * .01
			if not narration.playing:sample_voice()
		elif not game.mute:preview = true
		preview_status())

func session():
	var x = left
	var y = top
	var cx = x+298
	var done = scene=="done"
	var paused = scene=="paused"
	var name_ = NAMES[lang][ambience] if ambience!=3 and volume[0]>0 else ""
	if game.lotus.selected >= 0:
		if not game.lotus.paused and game.lotus.volume > 0:
			name_ += ("  ·  " if name_!="" else "") + game.lotus.title()
	elif volume[1]>0:
		name_ += ("  ·  " if name_!="" else "") + words("月光钢琴","Piano")
	if game.mute or name_=="":name_ = words("静谧","Quiet")
	if done:name_ = words("窗边小憩","A moment of rest")
	ui.text(name_,x,y+122,596,58,30,ui.GOLD,true)
	var halo = Control.new()
	ui.place(halo,cx-96,y+197,192,192)
	halo.draw.connect(func():
		for r in [63,76,91]:
			halo.draw_circle(Vector2(96,96),r,Color("ffeece09"),true,-1,true)
			halo.draw_circle(Vector2(96,96),r,Color("ffdf9e75"),false,1.2,true))
	ui.sparkle(cx+56,y+243,11)
	ui.sparkle(cx-89,y+316,7)
	ui.sparkle(cx-32,y+221,5)
	if done or paused:ui.sparkle(cx,y+293,32)
	else:
		var symbol = ambience if volume[0]>0 else 3
		if symbol==3 and volume[1]>0:symbol = 4
		icon(3 if game.mute else symbol,cx-33,y+260,66)
	clock_label = ui.text("",x,y+396,596,41,22,"ffebc7",true)
	clock_label.visible = not hidden_time and not done
	cue_label = ui.text("",x-27,y+447,650,110,25,"fff9ed",true)
	if done:
		cue_label.text = words("今天就先到这里。\n想回去时，我们再出发。","We can stop here for today.\nHead back whenever you like.")
		ui.button("again",words("再坐一会儿","Another session"),x+60,y+610,232,61,false,20)
		ui.button("leave",words("返回游戏","Return to game"),x+306,y+610,232,61,true,20)
	else:
		if paused:cue_label.text = words("已暂停，想继续时再回来。","Paused. Come back whenever you like.")
		ui.button("time",words("显示时间","Show timer") if hidden_time else words("隐藏时间","Hide timer"),x+7,y+615,176,58,false,19)
		ui.button("pause",words("继续","Resume") if paused else words("暂停","Pause"),x+195,y+612,206,64,true,22)
		ui.button("adjust",words("声音与引导","Mix & guide"),x+413,y+615,176,58,false,19)
		ui.text(words("想动一动也可以，随时都能离开。","Move as you like. You can leave at any time."),x,y+697,596,38,17,"deeaff",true)
