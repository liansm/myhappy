extends "res://UI/Screen.gd"

const Art = preload("res://UI/LotusArt.gd")
var deck
var time_label
var timeline
var seeking = false

func tr_ui(zh,en):
	return zh if deck.language() == 0 else en

func clock(seconds):
	return "%02d:%02d" % [floori(seconds/60.),floori(seconds)%60]

func slider(x,y,w,limit,value_):
	var bar = HSlider.new()
	bar.focus_mode = FOCUS_NONE
	bar.max_value = limit
	bar.value = value_
	bar.add_theme_constant_override("center_grabber",1)
	for part in ["slider","grabber_area","grabber_area_highlight"]:
		var st = style("506484" if part=="slider" else GOLD,"00000000",4)
		st.content_margin_top = 3
		st.content_margin_bottom = 3
		bar.add_theme_stylebox_override(part,st)
	place(bar,x,y,w,48)
	bar.mouse_filter = MOUSE_FILTER_STOP
	return bar

func render():
	clear()
	seeking = false
	var shade = ColorRect.new()
	shade.color = Color("061128a6")
	place(shade,0,0,width,height)
	shade.mouse_filter = MOUSE_FILTER_STOP
	var x = (width-984)*.5
	var y = (height-602)*.5
	var active = deck.selected >= 0
	var index = maxi(deck.selected,0)
	var session = deck.game.mode=="meditation"
	var muted_ = deck.game.mute
	var playing = active and not deck.paused and not muted_ and (not session or deck.med.preview)
	panel(x+3,y+10,984,602,"08132870","00000000",32)
	panel(x,y,984,602,"122541fb","ffefc660",32)
	sparkle(x+52,y+51,15)
	text(tr_ui("莲音","Lotus"),x+82,y+21,126,55,32,GOLD)
	text(tr_ui("佛乐唱诵","Buddhist chants"),x+196,y+27,308,48,19,"ccd9e7")
	button("mute",tr_ui("开启声音","Unmute") if muted_ else tr_ui("全局静音","Mute all"),x+701,y+25,129,50,false,18)
	button("close",tr_ui("收起","Close"),x+844,y+25,102,50,false,18)
	var cover = Art.new()
	cover.song = index
	cover.clip_contents = true
	place(cover,x+38,y+99,356,310)
	panel(x+38,y+99,356,310,"00000000","edddb16a",1)
	text(deck.title(),x+43,y+322,346,52,29,WHITE,true)
	var status = tr_ui("待播放","Ready")
	if active:status = tr_ui("播放中","Playing") if playing else tr_ui("已暂停","Paused")
	if muted_:status = tr_ui("已静音","Muted")
	text(status,x+43,y+367,346,29,16,GOLD,true)
	var rx = x+429
	text(tr_ui("离线曲单","Offline playlist"),rx,y+99,240,46,21,WHITE)
	if active:
		button("original",tr_ui("换回钢琴","Use piano") if session else tr_ui("恢复原配乐","Game music"),rx+359,y+97,158,49,false,18)
	else:
		text(tr_ui("共 3 首","3 tracks"),rx+440,y+99,77,46,17,"bccfe5",true)
	for i in deck.SONGS.size():
		var sy = y+159+i*86
		var choice = i==deck.selected
		var b = button(str(i),"",rx,sy,517,77)
		for state in ["normal","hover","pressed"]:
			var bg = ("314d65" if choice else "1c3351") if state=="normal" else "375475"
			b.add_theme_stylebox_override(state,style(bg,GOLD if choice else "5167826b",16))
		text("%02d"%(i+1),rx+8,sy,51,77,18,GOLD if choice else "b0c4db",true)
		text(deck.TITLES[deck.language()][i],rx+69,sy+5,358,35,21,GOLD if choice else WHITE)
		text(deck.CREDITS[deck.language()][i],rx+69,sy+38,380,31,16,"c7d9ed")
		text(clock(deck.SONGS[i].get_length()),rx+427,sy,83,77,17,GOLD if choice else "c7d9ed",true)
	var length_ = deck.SONGS[index].get_length()
	time_label = text("00:00",x+38,y+429,70,48,18,GOLD)
	text(clock(length_),x+889,y+429,72,48,18,"c7d9ed")
	timeline = slider(x+111,y+429,759,length_,0)
	timeline.step = .1
	timeline.editable = active
	timeline.drag_started.connect(func():seeking = true)
	timeline.value_changed.connect(func(v):
		time_label.text = clock(v)
		if not seeking:deck.seek(v))
	timeline.drag_ended.connect(func(changed):
		seeking = false
		if changed:deck.seek(timeline.value))
	if active:progress(deck.position_seconds())
	var by = y+502
	button("loop",tr_ui("单曲循环","Repeat one") if deck.repeat_one else tr_ui("列表循环","Repeat all"),x+38,by,144,55,false,18)
	button("prev",tr_ui("上一首","Previous"),x+275,by,115,55,false,18)
	var play_label = tr_ui("暂停","Pause") if playing else tr_ui("播放","Play")
	button("play",tr_ui("开启声音","Unmute") if muted_ else play_label,x+409,by-5,166,65,true,22)
	button("next",tr_ui("下一首","Next"),x+594,by,115,55,false,18)
	text(tr_ui("音量","Vol."),x+748,by,49,55,17)
	var value_label = text(str(deck.volume),x+908,by,44,55,17,GOLD,true)
	var vol = slider(x+798,by+4,103,100,deck.volume)
	vol.value_changed.connect(func(v):
		deck.volume = roundi(v)
		value_label.text = str(deck.volume))

func progress(at):
	if seeking:return
	timeline.set_value_no_signal(at)
	time_label.text = clock(at)
