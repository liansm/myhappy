extends Node

# The listening room is opt-in. Only mixer settings survive an application restart.
const SONGS = [
	preload("res://Assets/Audio/Lotus/heart.ogg"),
	preload("res://Assets/Audio/Lotus/compassion.ogg"),
	preload("res://Assets/Audio/Lotus/refuge.ogg")
]
const TITLES = [["般若心经","大悲咒","三皈依"],["Heart Sutra","Great Compassion","Three Refuges"]]
const CREDITS = [
	["普通话   ·   真人男声独诵","汉语音译   ·   合成女声唱诵","巴利语   ·   男声领唱与女声合诵"],
	["Mandarin   ·   Solo recitation","Chinese   ·   Synthesized female chant","Pali   ·   Lead vocal and chorus"]
]
@onready var game = get_parent()
@onready var med = game.meditation
var panel = preload("res://UI/ListeningRoom.gd").new()
var player = AudioStreamPlayer.new()
var opened = false
var selected = -1
var paused = false
var pending_seek = -1.
var volume = 76
var repeat_one = false
var session_gain = 0.
var bookmark = {}
var mix = 0.

func _ready():
	add_child(player)
	player.finished.connect(finished)
	var layer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	layer.add_child(panel)
	panel.hide()
	panel.deck = self
	panel.picked.connect(action)
	get_viewport().size_changed.connect(redraw)
	volume = clampi(int(game.prefs.settings.music.get("volume",76)),0,100)
	repeat_one = game.prefs.settings.music.get("repeat",false)

func language():
	return med.lang if game.mode == "meditation" else 0

func title():
	return TITLES[language()][maxi(0,selected)]

func open():
	opened = true
	game.stick_id = -2
	game.look_id = -2
	game.stick_pos = Vector2.ZERO
	get_tree().quit_on_go_back = false
	panel.show()
	redraw()

func close():
	opened = false
	panel.hide()
	panel.clear()
	get_tree().quit_on_go_back = game.mode != "meditation"
	game.prefs.settings.music["volume"]=volume
	game.prefs.settings.music["repeat"]=repeat_one
	game.prefs.save_settings()
	if game.mode == "meditation":
		med.render()
		med.tick(0.)

func redraw():
	if opened:panel.render()

func _notification(what):
	if not is_node_ready():return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and opened:
		# Let the meditation scene see the modal before handling Android Back.
		close.call_deferred()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if selected >= 0 and game.mode != "meditation":
			paused = true
			sync()
			redraw()

func handle_key(e):
	if not e is InputEventKey or not e.pressed or e.echo:return
	match e.keycode:
		KEY_ESCAPE:close()
		KEY_SPACE:action("play")
		KEY_LEFT:action("prev")
		KEY_RIGHT:action("next")
		_:return
	get_viewport().set_input_as_handled()

func enter_session():
	bookmark = {"index":selected,"position":position_seconds(),"paused":paused}
	session_gain = 0.
	if selected >= 0:player.stream_paused = true

func leave_session():
	restore()
	if bookmark.index >= 0:
		start(bookmark.index,bookmark.position,bookmark.paused)
	bookmark.clear()

func restore():
	player.stop()
	pending_seek = -1.
	selected = -1
	paused = false

func start(index, at=0., pause_after=false):
	pending_seek = -1.
	selected = index
	paused = pause_after
	player.stream = SONGS[index]
	player.volume_db = -80.
	player.play(clampf(at,0.,player.stream.get_length()-.05))
	sync()
	if player.stream_paused:pending_seek = at

func finished():
	if selected < 0:return
	start(selected if repeat_one else (selected + 1) % SONGS.size())
	if game.mode == "meditation" and not repeat_one and not opened:med.render()
	redraw()

func position_seconds():
	return pending_seek if pending_seek >= 0. else player.get_playback_position()

func seek(seconds):
	if selected < 0:return
	# A paused Vorbis stream reports its old audio frame until mixing resumes.
	pending_seek = clampf(seconds,0.,player.stream.get_length()-.05)
	sync()

func action(id):
	var was_playing = selected >= 0 and not paused and not game.mute and (game.mode != "meditation" or med.preview)
	match id:
		"close":
			close()
			return
		"mute":
			game.toggle_mute()
			if game.mode == "meditation":med.stop_voice()
		"loop":repeat_one = not repeat_one
		"original":restore()
		_:
			if game.mode == "meditation":
				med.stop_voice()
				med.preview = true
			if game.mute and id == "play":game.toggle_mute()
			match id:
				"play":
					if selected < 0:start(0)
					else:paused = was_playing
				"prev":start(posmod(maxi(0,selected)-1,SONGS.size()))
				"next":start((selected+1) % SONGS.size())
				_:start(id.to_int())
	sync()
	redraw()

func sync():
	if selected < 0:return
	player.stream_paused = paused or game.mute or (game.mode == "meditation" and session_gain <= 0.)
	if not player.stream_paused and pending_seek >= 0.:
		player.seek(pending_seek)
		pending_seek = -1.

func _process(dt):
	var session = game.mode == "meditation"
	if session and opened:med.sync_audio(dt)
	if not session:
		mix = move_toward(mix,1. if selected >= 0 else 0.,dt*3.5)
		game.rain.volume_db = -5 - 55*game.warmth - 16*mix
		game.birds.volume_db = -45 + 39*game.warmth - 13*mix
		game.music.volume_linear = db_to_linear(-10+game.warmth*2) * (1.-mix)
		game.music.stream_paused = mix >= 1.
	if selected >= 0:
		sync()
		var target = volume*.01 * (session_gain if session else mix)
		player.volume_linear = move_toward(player.volume_linear,target,dt*3.5)
		if opened:panel.progress(position_seconds())
