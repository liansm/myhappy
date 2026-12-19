extends Node

const Guide = preload("res://Audio/Guidance.gd")
const Mark = preload("res://Audio/SoundMark.gd")
# Saved preferences refer to positions in this list. Append new choices at the end.
const MINUTES = [1, 3, 5, 10, 15, 30, 45, 60]
const TRACKS = [preload("res://Assets/Audio/shore.ogg"), preload("res://Assets/Audio/hearth.ogg"), preload("res://Assets/Audio/window.ogg"), preload("res://Assets/Audio/moon.ogg")]
const LEVEL = [0., 0., 0., -7.]
# Stable IDs alternate female and male. Zero keeps the captions silent.
const VOICES = [["仅文字","轻柔","低沉","清亮","温厚","舒缓","清朗"],["Text only","Gentle","Deep","Bright","Warm","Soft","Clear"]]
const VOICE_KEYS = ["voice_zh", "voice_en"]
const NAMES = [["海浪","炉火","窗雨","无环境声"],["Waves","Fireplace","Rain","None"]]
const GUIDES = [["无引导","聆听周围","自然呼吸","善待自己"],["Off","Listening","Breathing","Self-kindness"]]

@onready var game = get_parent()
@onready var ui = game.ui
var curtain = preload("res://UI/DarkScreen.gd").new()
var previous = ""
var original_pose: Transform3D
var players = []
var scene = "setup"
var ambience = 0
var guide = 0
var length_index = 1
var lang: int:
	get: return game.language_index
var volume = [65, 0, 85]
var elapsed = 0.
var preview = false
var voice = 0
# The picker auditions a draft. Only confirmation changes the session's voice.
var candidate = -1
var sample_line = -1
var narration = AudioStreamPlayer.new()
var duck_db = 0.
var hidden_time = false
var show_help = false
var last_line = ""
var clock_label
var cue_label
var readout: Control
var fire
var preview_button
var left = 0.
var top = 0.

func _ready():
	ui.get_parent().add_child(curtain)
	add_child(narration)
	narration.finished.connect(sample_finished)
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
	var settings = game.prefs.settings.meditation
	length_index = clampi(int(settings.get("length_index",length_index)),0,MINUTES.size()-1)
	for key in ["ambience","guide"]:
		set(key, clampi(int(settings.get(key, get(key))), 0, 3))
	for i in volume.size():
		volume[i] = clampi(int(settings.get("volume%d"%i, volume[i])), 0, 100)
	scene = "setup"
	elapsed = 0.
	preview = false
	candidate = -1
	restore_voice()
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
	curtain.reset()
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
	for key in ["ambience","length_index","guide"]:
		game.prefs.settings.meditation[key]=get(key)
	for i in volume.size():
		game.prefs.settings.meditation["volume%d"%i]=volume[i]
	game.prefs.save_settings()

func restore_voice():
	var saved = int(game.prefs.settings.meditation.get(VOICE_KEYS[lang], 0))
	voice = saved if saved >= 0 and saved < VOICES[lang].size() else 0

func stop_voice():
	narration.stop()
	narration.stream_paused = false
	sample_line = -1
	last_line = ""

func speak(index):
	var speaker = candidate if candidate >= 0 else voice
	if game.mute or speaker == 0 or guide == 0 or volume[2] == 0:return
	var clip = load(Guide.clip_path(guide,lang,speaker,index))
	if scene=="playing":
		# After a mix change, wait for the next cue rather than cut a sentence short.
		var end_at = elapsed + clip.get_length()
		if end_at >= duration() or Guide.cue_index(end_at,duration()) != index:return
	narration.stream = clip
	narration.volume_linear = volume[2] * .01
	narration.play()

func sample_voice():
	if game.mute or not guide or volume[2] == 0:return
	if candidate > 0:
		preview = true
		sample_line = 0
		speak(sample_line)
	elif candidate < 0 and voice:
		preview = true
		speak(Guide.cue_index(elapsed, duration()))

func sample_finished():
	if sample_line < 0:return
	if sample_line == 0 and volume[2] > 0 and not game.mute:
		sample_line = 1
		speak(sample_line)
	else:
		sample_line = -1
		preview = false
	preview_status()

func choose_voice(index):
	stop_voice()
	voice = index
	game.prefs.settings.meditation[VOICE_KEYS[lang]] = voice
	game.prefs.save_settings()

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
		if curtain.visible:curtain.wake()
		elif not game.lotus.opened:select("leave")
	# Let the session and preview play across window switches. Only suspend with the app.
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		curtain.reset()
		if scene=="playing":
			select("pause")
		elif preview:
			select("preview")

func select(id):
	if scene not in ["setup","adjust"]:
		if id in ["language","begin","preview"] or id.begins_with("voice") or id.begins_with("guide"):return
	match id:
		"dark":
			if scene=="playing":curtain.darken()
			return
		"help":
			stop_voice()
			show_help = not show_help
			preview = false
		"leave":
			if candidate < 0:
				leave()
				return
			stop_audio()
			candidate = -1
		"voices":
			if not guide:return
			stop_audio()
			candidate = voice
		"use_voice":
			if candidate <= 0:return
			stop_audio()
			choose_voice(candidate)
			candidate = -1
		"language":
			if candidate >= 0:return
			game.apply_language("en" if lang == 0 else "zh")
			stop_voice()
			restore_voice()
			save_preferences()
		"mute":
			game.toggle_mute()
			stop_voice()
			if candidate >= 0:preview = false
		"piano":
			game.lotus.restore()
			preview = true
		"preview":
			preview = not preview
			stop_voice()
			if preview:sample_voice()
		"begin":
			if candidate >= 0:return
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
			elif id.begins_with("guide") and candidate < 0:
				stop_voice()
				guide = index
				if guide:sample_voice()
			elif id.begins_with("voice") and guide:
				if id != "voice%d"%index or index >= VOICES[lang].size():return
				if candidate >= 0:
					stop_voice()
					candidate = index
				else:
					choose_voice(index)
				sample_voice()
			elif id.begins_with("length") and scene=="setup":
				length_index = index
	sync_audio(0.)
	render()
	tick(0.)

func tick(dt):
	curtain.advance(dt)
	if scene=="playing":
		elapsed = minf(duration(), elapsed + dt)
		if elapsed >= duration():
			curtain.wake()
			stop_audio()
			scene = "done"
			render()
	sync_audio(dt)
	if curtain.opacity<1.:
		game.girl.resting = scene in ["playing","paused"]
		game.girl.pose(minf(dt,.06)*.68,.88,0.,0.,0.)
		game.girl.spark.visible = false
	if scene not in ["playing","paused"]:return
	position_readout()
	if fire:fire.burn(elapsed)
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
	ui.button("leave",words("返回设置","Back") if candidate >= 0 else words("退出冥想","Exit"),34,27,130,52,false,19)
	ui.button("mute",words("开启声音","Unmute") if game.mute else words("全局静音","Mute all"),ui.width-176,27,140,52,false,18)
	if candidate >= 0:
		voice_picker()
	elif scene in ["setup","adjust"]:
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
		words("可以只看文字，或试听六种合成配音。选好后，整段引导都用同一个声音。人声响起时背景会自动变轻。所有声音都在本机播放，游戏不录音。","Try six synthesized voices or choose text only. Your choice stays the same throughout the session. The background softens during speech. All audio plays offline. Nothing is recorded.")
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
	return mark

func setup():
	var x = left
	var y = top+96
	ui.sparkle(x+13,y+28,15)
	ui.text(words("窗边冥想","By the window"),x+41,y-4,372,60,38)
	preview_button = ui.button("preview","",x+456,y+3,140,50,false,19)
	preview_status()
	for i in 4:
		var a = x+i*152
		var b = ui.button("sound%d"%i,"",a,y+69,140,100,ambience==i)
		for state in ["normal","hover","pressed"]:
			b.get_theme_stylebox(state).set_corner_radius_all(21)
		icon(i,a+49,y+79,42,ambience==i)
		var name_label = ui.text(NAMES[lang][i],a,y+120,140,42,19,"172644" if ambience==i else "fff9ed",true)
		name_label.remove_theme_color_override("font_shadow_color")
	mixer(0,words("环境声","Ambience"),x,y+176)
	if game.lotus.selected < 0:
		mixer(1,words("月光钢琴","Piano"),x,y+227)
	else:
		var title = game.lotus.title()
		if game.lotus.paused:title += words(" · 已暂停"," · Paused")
		ui.text(title,x,y+227,308,53,19,ui.GOLD)
		ui.button("lotus",words("切换音乐","Music"),x+318,y+229,130,49,false,18)
		ui.button("piano",words("换回钢琴","Use piano"),x+462,y+229,134,49,false,18)
	ui.panel(x,y+285,596,1,"dce8ff55","00000000",0)
	ui.text(words("引导词","Guidance"),x,y+297,92,50,19,ui.GOLD)
	for i in 4:
		ui.button("guide%d"%i,GUIDES[lang][i],x+94+128*i,y+297,118,50,guide==i,17)
	if guide:
		ui.text(words("配音","Voice"),x,y+358,92,50,19,ui.GOLD)
		ui.button("voice0",VOICES[lang][0],x+94,y+358,118,50,voice==0,17)
		var title = voice_title(voice) if voice else words("选择音色","Voices")
		ui.button("voices",title,x+222,y+358,150,50,voice!=0,17)
		if voice:
			mixer(2,words("音量","Vol."),x+382,y+356)
		else:
			ui.text(words("可试听 3 女声、3 男声","3 female · 3 male"),x+382,y+359,214,49,17,"dfebff",true)
	else:
		ui.text(words("选一组引导词，就能试听 3 种女声和 3 种男声。","Pick a guide to try three female and three male voices."),x,y+359,596,49,17,"dfebff",true)
	if scene=="setup":
		ui.text(words("时长","Time"),x,y+420,92,110,21,ui.GOLD)
		for i in MINUTES.size():
			var pos_x = x+94+128*(i%4)
			var pos_y = y+420+60*floori(i/4.)
			ui.button("length%d"%i,str(MINUTES[i])+words(" 分钟"," min"),pos_x,pos_y,118,50,length_index==i,18)
	else:
		ui.text(words("计时已暂停，更换声音或引导后可继续。","Timer paused. Change your mix or guide, then resume."),x,y+458,596,53,18,"dfebff",true)
	ui.button("begin",words("开始冥想","Start") if scene=="setup" else words("继续冥想","Resume"),x,y+546,596,60,true,24)
	ui.text(words("不舒服就停下来，看看周围。仅供放松，不能替代专业诊疗。","Stop if uncomfortable and look around. For relaxation only."),x-10,y+614,616,40,17,"e3eafa",true)

func voice_title(index):
	var group = words("女声","Female") if index%2 else words("男声","Male")
	return group+" · "+VOICES[lang][index]

func voice_picker():
	var x = left
	var y = top+96
	ui.sparkle(x+13,y+28,15)
	ui.text(words("选择音色","Choose a voice"),x+41,y-4,396,60,36)
	preview_button = ui.button("preview","",x+456,y+3,140,50,false,19)
	preview_status()
	ui.text(words("点选音色，试听「%s」的前两句。"%GUIDES[lang][guide],"Tap a voice to hear the first two lines of %s."%GUIDES[lang][guide]),x,y+60,596,44,19,"dfebff")
	for row in 2:
		var h = y+120+row*133
		ui.text(words("女声","Female") if row==0 else words("男声","Male"),x,h,90,38,20,ui.GOLD)
		ui.panel(x+90,h+19,506,1,"dce8ff55","00000000",0)
		for col in 3:
			var index = 1+row+col*2
			var title = "%d  ·  %s"%[col+1,VOICES[lang][index]]
			ui.button("voice%d"%index,title,x+col*204,h+48,188,68,candidate==index,22)
	mixer(2,words("人声音量","Volume"),x,y+396,true)
	ui.text(words("确认后，整段冥想都会用这个声音。","This voice will guide the whole session."),x,y+472,596,50,19,"dfebff",true)
	ui.button("leave",words("取消","Cancel"),x,y+546,162,60,false,21)
	var apply = words("请先选择音色","Choose a voice above")
	if candidate:
		apply = words("选用「%s」%s"%[VOICES[lang][candidate],"女声" if candidate%2 else "男声"],"Use "+voice_title(candidate))
	ui.button("use_voice",apply,x+178,y+546,418,60,candidate>0,22).disabled = candidate==0

func preview_status():
	preview_button.text = words("已静音","Muted") if game.mute else (words("停止试听","Stop") if preview else words("试听","Preview"))
	preview_button.disabled = game.mute or candidate==0 or (candidate>0 and volume[2]==0 and not preview)

func mixer(channel, title, x, y, full_width=false):
	var compact = channel==2 and not full_width
	ui.text(title,x,y,50 if compact else 120,53,18 if compact else 19)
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
	ui.place(slider,x+(48 if compact else 126),y,118 if compact else 404,53)
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	var label = ui.text(str(volume[channel]),x+(170 if compact else 535),y,44 if compact else 61,53,18,ui.GOLD,true)
	slider.value_changed.connect(func(v):
		volume[channel] = roundi(v)
		label.text = str(volume[channel])
		if channel==2:
			narration.volume_linear = v * .01
			if not narration.playing:sample_voice()
		elif not game.mute:preview = true
		preview_status())

func position_readout():
	# Ease the live display into the center once the room has dimmed.
	var blend = smoothstep(.35,.99,curtain.opacity)
	var middle = 326. if guide else (284. if not hidden_time else 222.)
	readout.position = Vector2(left,top).lerp(Vector2(ui.width*.5-298,ui.height*.5-middle),blend)
	readout.modulate = Color.WHITE.lerp(Color(.77,.73,.68,1.),blend)
	if fire:fire.modulate = Color.WHITE.lerp(Color(1.17,1.13,1.08),blend)

func session():
	var x = left
	var y = top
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
	# Keep one set of labels and one animation across normal and dark listening.
	readout = Control.new()
	ui.place(readout,x,y,596,557)
	ui.text(name_,0,122,596,58,30,ui.GOLD,true).reparent(readout,false)
	var halo = Control.new()
	ui.place(halo,202,197,192,192).reparent(readout,false)
	halo.draw.connect(func():
		for r in [63,76,91]:
			halo.draw_circle(Vector2(96,96),r,Color("ffeece09"),true,-1,true)
			halo.draw_circle(Vector2(96,96),r,Color("ffdf9e75"),false,1.2,true))
	ui.sparkle(354,243,11).reparent(readout,false)
	ui.sparkle(209,316,7).reparent(readout,false)
	ui.sparkle(266,221,5).reparent(readout,false)
	fire = null
	if done or paused:ui.sparkle(298,293,32).reparent(readout,false)
	elif ambience==1 and volume[0]>0 and not game.mute:
		fire = preload("res://UI/Firelight.gd").new()
		ui.place(fire,202,197,192,192).reparent(readout,false)
		fire.burn(elapsed)
	else:
		var symbol = ambience if volume[0]>0 else 3
		if symbol==3 and volume[1]>0:symbol = 4
		icon(3 if game.mute else symbol,265,260,66).reparent(readout,false)
	clock_label = ui.text("",0,396,596,41,22,"ffebc7",true)
	clock_label.reparent(readout,false)
	clock_label.visible = not hidden_time and not done
	cue_label = ui.text("",-27,447,650,110,25,"fff9ed",true)
	cue_label.reparent(readout,false)
	if scene=="playing":
		readout.z_index = curtain.z_index+1
		position_readout()
	if done:
		cue_label.text = words("今天就先到这里。\n想回去时，我们再出发。","We can stop here for today.\nHead back whenever you like.")
		ui.button("again",words("再坐一会儿","Another session"),x+60,y+610,232,61,false,20)
		ui.button("leave",words("返回游戏","Return to game"),x+306,y+610,232,61,true,20)
	else:
		if not paused:
			ui.button("dark",words("专注","Focus"),ui.width-309,27,118,52,false,19)
		if paused:cue_label.text = words("已暂停，想继续时再回来。","Paused. Come back whenever you like.")
		ui.button("time",words("显示时间","Show timer") if hidden_time else words("隐藏时间","Hide timer"),x+7,y+615,176,58,false,19)
		ui.button("pause",words("继续","Resume") if paused else words("暂停","Pause"),x+195,y+612,206,64,true,22)
		ui.button("adjust",words("声音与引导","Mix & guide"),x+413,y+615,176,58,false,19)
		var hint = words("点「专注」让画面变暗，轻触屏幕或按任意键返回。","Focus dims the screen. Tap or press any key to return.")
		if paused:hint = words("想动一动也可以，随时都能离开。","Move as you like. You can leave at any time.")
		ui.text(hint,x,y+697,596,38,17,"deeaff",true)
