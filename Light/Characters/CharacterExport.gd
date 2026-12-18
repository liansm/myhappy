extends RefCounted

# Only export the skeleton and its two meshes. Live controls and lights stay in Godot.
static func write(game, output_path):
	var hero = game.Hero.new()
	game.add_child(hero)
	hero.clock = .61
	hero.pose(0., 1., 1., 0., 0.)
	var rig = hero.rig
	rig.bind_details(hero)
	var library = AnimationLibrary.new()
	var flight = 2. * game.JUMP_SPEED / game.GRAVITY
	var durations = {
		"Idle": TAU / 1.94,
		"Walk": TAU / (6.8 + 2.02 * 1.36),
		"Run": TAU / (6.8 + 4.95 * 1.36),
		"Wave": hero.WAVE_SECONDS, "Nod": hero.NOD_SECONDS,
		"Jump": flight + game.LAND_TIME
	}
	var channels = {}
	for clip in durations:
		library.add_animation(clip, _bake(game, hero, clip, durations[clip], channels))
	# Key the default in every other clip too, so switching mid-wave resets the face.
	for clip in durations:
		var anim = library.get_animation(clip)
		for path in channels:
			for kind in channels[path]:
				if anim.find_track(path, kind) < 0:
					var index = anim.add_track(kind)
					anim.track_set_path(index, path)
					anim.track_insert_key(index, 0., channels[path][kind])
					anim.track_insert_key(index, anim.length, channels[path][kind])
	rig.reset_bone_poses()
	var model = Node3D.new()
	model.name = "Xiaoman"
	hero.remove_child(rig)
	model.add_child(rig)
	var player = AnimationPlayer.new()
	model.add_child(player)
	player.add_animation_library("", library)
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	var result = doc.append_from_scene(model, state)
	if result == OK:
		result = doc.write_to_filesystem(state, output_path)
	model.free()
	hero.free()
	return result

static func _bake(game, hero, clip, duration, channels):
	var rig = hero.rig
	var anim = Animation.new()
	anim.length = duration
	var loop = clip in ["Idle", "Walk", "Run"]
	if loop:
		anim.loop_mode = Animation.LOOP_LINEAR
	var speed = {"Walk": 2.02, "Run": 4.95}.get(clip, 0.)
	hero.play_gesture(clip.to_lower() if clip in ["Wave","Nod"] else "")
	hero.movement = clampf(speed / 2.7, 0., 1.)
	var steps = maxi(32, ceili(duration * 30.))
	var samples = []
	for frame in steps + 1:
		var t = frame / float(steps)
		var seconds = duration * t
		hero.clock = .61 + (.14 * sin(t * TAU) if speed > 0. else seconds)
		hero.phase = t * TAU
		hero.gesture_time = seconds
		hero.pose(0., 1., 1., speed, 0.)
		if clip == "Jump":
			# In-place clip. The game controller supplies the actual vertical travel.
			var height = (game.JUMP_SPEED - .5 * game.GRAVITY * seconds) * seconds
			var air = smoothstep(0., .12, seconds) * smoothstep(0., .37, height)
			var fall = clampf((game.GRAVITY * seconds - game.JUMP_SPEED) / 5., 0., 1.)
			var land = sin(PI * clampf((duration - seconds) / game.LAND_TIME, 0., 1.))
			hero.jump_pose(air, fall, land)
		var pose = []
		for i in rig.get_bone_count():
			var bone_pose = rig.get_bone_pose(i)
			# Close the loop smoothly even for the slower secondary motion of hair and eyes.
			if clip == "Idle" and t > .85:
				bone_pose = bone_pose.interpolate_with(samples[0][i], smoothstep(.85, 1., t))
			pose.append(bone_pose)
		samples.append(pose)
	for i in rig.get_bone_count():
		var path = NodePath(str(rig.name) + ":" + str(rig.get_bone_name(i)))
		for kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			var rest = _value(rig.get_bone_rest(i), kind)
			var values = samples.map(func(sample): return _value(sample[i], kind))
			if values.all(func(v): return v.is_equal_approx(rest)):
				continue
			if not channels.has(path):
				channels[path] = {}
			channels[path][kind] = rest
			var track = anim.add_track(kind)
			anim.track_set_path(track, path)
			for frame in values.size():
				anim.track_insert_key(track, duration * frame / steps, values[frame])
	return anim

static func _value(pose: Transform3D, kind):
	match kind:
		Animation.TYPE_POSITION_3D: return pose.origin
		Animation.TYPE_ROTATION_3D: return pose.basis.get_rotation_quaternion()
		_: return pose.basis.get_scale()
