extends Node

const Profile = preload("res://Core/CharacterProfile.gd")
var view = preload("res://UI/ProfileView.gd").new()
@onready var game = get_parent()

var stage = ""
var destination = ""
var nickname = ""
var outfit = 0
var legacy = false
var editing = false
var error = ""

func begin(target: String):
	destination = target
	var character = game.prefs.progress.character
	nickname = character.get("name", "")
	outfit = Profile.outfit_index(character)
	editing = not character.is_empty()
	legacy = not editing and game.prefs.has_legacy_progress()
	game.drafts = game.looks.duplicate(true)
	game.selected = game.active_look
	game.tab_index = 0
	game.lit_preview = true
	get_tree().quit_on_go_back = false
	show_stage("profile" if editing else ("name" if legacy else "pick"))

func show_stage(next: String):
	error = ""
	stage = next
	game.turning = 0.
	game.girl.play_gesture("")
	game.girl.apply_look(game.drafts[game.selected])
	game.girl.apply_outfit(outfit)
	game.mode = "edit" if stage == "face" else "create"
	if stage == "face":
		game.girl.position = game.HOME
		game.valley.set_day(.48)
		game.pose_for_mirror(0.)
	else:
		var start = game.valley.layout.spawn
		start.y = game.valley.meadow.ground(start.x, start.z)
		game.girl.position = start
		game.valley.meadow.follow(start)
		game.valley.set_day(1.)
		if stage == "confirm": game.girl.play_gesture("wave")
		pose(0.)
	game.refresh()
	game.compose(true)

func pose(dt):
	game.girl.rotation.y = game.turning
	game.girl.pose(dt, 1., 1., 0., 0.)

func back():
	match stage:
		"pick", "profile": game.opening()
		"face": show_stage("pick")
		"name": show_stage("face")
		"confirm": show_stage("name")

func handle(id):
	match id:
		"cancel_create": game.opening()
		"previous": back()
		"front": game.turning = 0.
		"choose": show_stage("pick")
		"customize": show_stage("face")
		"name_character": show_stage("name")
		"check_name":
			if stage != "name": return
			nickname = view.input.text
			error = Profile.name_error(nickname)
			if not error.is_empty():
				view.show_error(game.ui.t(error))
				return
			nickname = nickname.strip_edges()
			show_stage("confirm")
		"confirm_character":
			if stage != "confirm": return
			if game.prefs.save_character(nickname, game.selected, outfit, game.drafts) != OK:
				error = "未能保存，请检查存档后重试"
				view.show_error(game.ui.t(error))
				return
			game.load_looks()
			game.opening()
			if destination != "profile": game.action(destination)
		_:
			if stage != "pick": return
			if id.begins_with("avatar_"):
				game.selected = int(id.right(1))
				game.girl.apply_look(game.drafts[game.selected])
			elif id.begins_with("outfit_"):
				outfit = int(id.right(1))
				game.girl.apply_outfit(outfit)
			else: return
			game.turning = 0.
			game.girl.play_gesture("nod")
			view.highlight(game.ui, game.selected, outfit)
