extends Node
## Passive director: the gameplay controller owns the clock, HUD and input.
## Story beat: {who, text, seconds, gesture}; optional shot, subject and foley.
## subject = actor/partner; shot = wide/two/close/reaction. No UI is spawned.

var subtitle: String = ""
var speaker: String = ""

var _camera: Camera3D
var _actors: Array[Node3D] = []
var _marks: Array[Vector3] = []
var _heights: Array[float] = []
var _heads: Array[Node3D] = []
var _saved: Array[Transform3D] = []
var _camera_local: Transform3D
var _lens: float
var _projection: int
var _offset: Vector2
var _saved_environment: Environment
var _previous_camera: Camera3D
var _roll: Array[Dictionary] = []
var _names: Dictionary = {}
var _index := -1
var _time := 0.0
var _duration := 1.0
var _chapter := 0
var _subject := 0
var _offscreen := false
var _shot := ""
var _action := ""
var _cue := ""
var _cued := false
var _stage: Node3D
var _key: OmniLight3D
var _rim: OmniLight3D
var _sound: AudioStreamPlayer
var _samples: Dictionary = {}
var _across := Vector3.RIGHT
var _front := Vector3.FORWARD

func start(camera: Camera3D, actor: Node3D, partner: Node3D, beats: Array, chapter: int) -> void:
	skip()
	if not is_instance_valid(camera) or not is_instance_valid(actor) or not camera.is_inside_tree() or not actor.is_inside_tree():
		return
	for item in beats:
		if item is Dictionary:
			_roll.append(item)
		elif item is Array and item.size() >= 2:
			_roll.append({"speaker":item[0], "text":item[1]})
		elif item is String and not item.is_empty():
			_roll.append({"text":item})
	if _roll.is_empty():
		return
	_camera = camera
	_previous_camera = camera.get_viewport().get_camera_3d()
	_camera_local = camera.transform
	_lens = camera.fov
	_projection = camera.projection
	_offset = Vector2(camera.h_offset, camera.v_offset)
	_saved_environment = camera.environment
	var env := camera.environment if camera.environment else camera.get_world_3d().environment
	if env:
		# Grade only the borrowed lens. Never edit the shared region sky or lights.
		var graded := env.duplicate() as Environment
		graded.ambient_light_energy *= 0.73
		graded.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		graded.tonemap_exposure *= 0.86
		graded.tonemap_white = 2.4
		camera.environment = graded
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.h_offset = 0
	camera.v_offset = 0
	camera.make_current()
	_chapter = chapter
	_actors.append(actor)
	if is_instance_valid(partner) and partner != actor and partner.is_inside_tree():
		_actors.append(partner)
	for performer in _actors:
		_saved.append(performer.transform)
		_marks.append(performer.global_position)
		_heights.append(_standing_height(performer))
		_heads.append(performer.find_child("Head", true, false) as Node3D)
	var forward := -actor.global_basis.z
	forward.y = 0
	_front = forward.normalized() if forward.length_squared() > 0.001 else Vector3.FORWARD
	_across = _front.cross(Vector3.UP).normalized()
	if _actors.size() == 2:
		var baseline := _marks[1] - _marks[0]
		baseline.y = 0
		if baseline.length_squared() > 0.04:
			_across = baseline.normalized()
			var normal := Vector3.UP.cross(_across).normalized()
			# Hold one side of the line for the entire conversation.
			_front = normal if normal.dot(_front) >= 0 else -normal
		# Keep the original marks if they already constitute a usable stage.
		var gap := clampf(baseline.length(), 1.2, 2.9)
		_marks[1] = _marks[0] + _across * gap + Vector3.UP * clampf(partner.global_position.y - actor.global_position.y, -0.35, 0.35)
	_make_rig()
	_index = 0
	_enter()
	_frame()

func advance(dt: float) -> bool:
	if _index < 0:
		return false
	if not is_instance_valid(_camera) or not _camera.is_inside_tree():
		skip()
		return false
	for performer in _actors:
		if not is_instance_valid(performer) or not performer.is_inside_tree():
			skip()
			return false
	_time += maxf(dt, 0.0)
	while _time >= _duration:
		_time -= _duration
		_index += 1
		if _index >= _roll.size():
			skip()
			return false
		_enter()
	_frame()
	return true

func skip() -> void:
	if is_instance_valid(_camera):
		_camera.transform = _camera_local
		_camera.fov = _lens
		_camera.projection = _projection as Camera3D.ProjectionType
		_camera.h_offset = _offset.x
		_camera.v_offset = _offset.y
		_camera.environment = _saved_environment
		if _camera.is_inside_tree():
			_camera.reset_physics_interpolation()
			if is_instance_valid(_previous_camera) and _previous_camera.is_inside_tree():
				_previous_camera.make_current()
			elif _camera.current:
				_camera.clear_current(false)
	for i in _actors.size():
		if is_instance_valid(_actors[i]):
			_pose(_actors[i], "idle", 0.0)
			_actors[i].transform = _saved[i]
			if _actors[i].is_inside_tree():
				_actors[i].reset_physics_interpolation()
	if is_instance_valid(_sound):
		_sound.stop()
	if is_instance_valid(_stage):
		_stage.hide()
		_stage.queue_free()
	_stage = null
	_sound = null
	_camera = null
	_previous_camera = null
	_saved_environment = null
	_index = -1
	_time = 0.0
	_roll.clear()
	_actors.clear()
	_saved.clear()
	_marks.clear()
	_heights.clear()
	_heads.clear()
	_names.clear()
	subtitle = ""
	speaker = ""

func _exit_tree() -> void:
	skip()

func _standing_height(model: Node3D) -> float:
	# Sample transformed mesh bounds once, not on each cinematic frame.
	var high := 0.0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh and mesh.is_visible_in_tree():
			var box := mesh.global_transform * mesh.get_aabb()
			high = maxf(high, box.end.y - model.global_position.y)
	return clampf(high, 0.65, 3.0) if high > 0.2 else 1.8

func _make_rig() -> void:
	_stage = Node3D.new()
	_camera.add_child(_stage)
	_stage.top_level = true
	_stage.global_transform = Transform3D.IDENTITY
	_key = OmniLight3D.new()
	_rim = OmniLight3D.new()
	_stage.add_child(_key)
	_stage.add_child(_rim)
	_key.omni_range = 6.5
	_key.light_color = Color("ffdcc0") if posmod(_chapter, 3) != 1 else Color("d8edff")
	_rim.omni_range = 6.0
	_rim.light_energy = 0.56
	_rim.light_color = Color("8dc1da") if posmod(_chapter, 3) != 1 else Color("eeb482")
	_sound = AudioStreamPlayer.new()
	_stage.add_child(_sound)
	_sound.volume_db = -12.0

func _enter() -> void:
	var beat := _roll[_index]
	speaker = str(beat.get("who", beat.get("speaker", "")))
	subtitle = str(beat.get("text", beat.get("line", beat.get("subtitle", ""))))
	_duration = maxf(0.05, float(beat.get("duration", beat.get("seconds", maxf(2.4, 1.0 + subtitle.length() / 15.0)))))
	var who := speaker.strip_edges().to_lower()
	if not _names.has(who) and not who.is_empty():
		var slot := _names.size()
		for i in _actors.size():
			if who == str(_actors[i].name).to_lower() or who == str(_actors[i].get_meta("speaker", "")).to_lower():
				slot = i
		_names[who] = slot
	_subject = int(_names.get(who, 0))
	match str(beat.get("subject", "")).to_lower():
		"actor", "hero", "0": _subject = 0
		"partner", "1": _subject = 1
	_offscreen = _subject >= _actors.size()
	_subject = mini(_subject, _actors.size() - 1)
	_shot = str(beat.get("shot", "")).to_lower()
	if _shot.is_empty():
		if _offscreen: _shot = "two"
		elif _index == 0 and _chapter in [4, 5, 6]: _shot = "close"
		elif _index == 0: _shot = "wide" if _chapter % 2 == 0 else "two"
		elif _index == _roll.size() - 1 and _roll.size() > 2: _shot = "two"
		elif _index % 4 == 3: _shot = "reaction"
		else: _shot = "close"
	_action = str(beat.get("gesture", beat.get("action", beat.get("pose", "talk" if not subtitle.is_empty() else "idle"))))
	var sound_mark := "boot" if _index == 0 else ""
	if "knocks" in subtitle.to_lower(): sound_mark = "knock"
	elif "scratch" in subtitle.to_lower(): sound_mark = "scratch"
	elif _action == "guard" or _shot == "reaction": sound_mark = "cloth"
	elif "contacts" in subtitle.to_lower(): sound_mark = "latch"
	elif _chapter == 7: sound_mark = ""
	_cue = str(beat.get("foley", sound_mark)).to_lower()
	_cued = false

func _pose(model: Node3D, action: String, phase: float) -> void:
	if model.has_method("pose"):
		model.call("pose", action, clampf(phase, 0.0, 1.0))

func _frame() -> void:
	var p := clampf(_time / _duration, 0, 1)
	var drift := smoothstep(0.0, 1.0, p)
	var emphasis := sin(PI * smoothstep(0.06, 0.86, p))
	var paired := _actors.size() == 2
	for i in _actors.size():
		var performer := _actors[i]
		var toward := _across * (1.0 if i == 0 else -1.0) if paired else _across * 0.18
		var facing := (_front * (0.65 if paired else 1.0) + toward).normalized()
		var turn := (0.09 if i == _subject else -0.055) * emphasis
		var tip := -0.035 * emphasis if i == _subject else 0.023 * emphasis
		var basis := Basis.looking_at(facing.rotated(Vector3.UP, turn)) * Basis(Vector3.RIGHT, tip)
		var scale_world := performer.global_basis.get_scale()
		performer.global_transform = Transform3D(basis * Basis.from_scale(scale_world), _marks[i])
		_pose(performer, _action if i == _subject and not _offscreen else "idle", p if i == _subject else fmod(0.27 + p * 0.62, 1.0))
	var focus := 1 - _subject if paired and _shot == "reaction" else _subject
	var h := _heights[focus]
	var mid := (_marks[0] + _marks[_marks.size() - 1]) * 0.5
	var target: Vector3
	var eye: Vector3
	var lens: float
	match _shot:
		"wide", "establishing":
			var room := mid.distance_to(_marks[0])
			target = mid + Vector3.UP * h * 0.57
			eye = target + _front * (h * 1.95 + room - drift * 0.22) - _across * (0.7 - 0.23 * drift) + Vector3.UP * h * 0.37
			lens = 44.0
		"two", "two-shot", "two_shot", "twoshot":
			target = mid + Vector3.UP * h * (0.72 + 0.015 * drift)
			eye = target + _front * (h * 1.05 + mid.distance_to(_marks[0]) * 0.8 + 0.2 * drift) + _across * 0.28 + Vector3.UP * 0.06
			lens = 39.0
		_:
			# Leave looking-room toward the offscreen listener; never cross the eyeline.
			var inward := _across * (1.0 if focus == 0 else -1.0)
			var face := _marks[focus] + Vector3.UP * h * 0.84
			if is_instance_valid(_heads[focus]):
				# Crouches, crowns and raised props can put the mesh top far above the eyes.
				face = _heads[focus].global_position
			target = face + inward * h * 0.135
			eye = face + Vector3.UP * h * 0.06 + (_front * 0.85 + inward * 0.53).normalized() * h * (1.30 - 0.10 * drift)
			lens = 30.0
	_camera.global_position = eye
	_camera.look_at(target)
	_camera.fov = lens
	if _time <= 0.001: _camera.reset_physics_interpolation()
	_key.global_position = _marks[focus] + _front * 1.8 - _across * 1.3 + Vector3.UP * (h + 0.5)
	_key.light_energy = 0.74 + emphasis * 0.09
	_rim.global_position = mid - _front * 1.35 + _across * 0.95 + Vector3.UP * (h + 0.7)
	if not _cued and p >= 0.16:
		_cued = true
		if _cue in ["boot", "cloth", "knock", "latch", "scratch"]:
			_play_foley(_cue)

func _play_foley(kind: String) -> void:
	# Short, nonpitched material transients: friction, wood impact, or metal catch.
	# The double knock is two asymmetric impacts, not a loop or musical motif.
	if not _samples.has(kind):
		var rate := 22050
		var length := 0.48 if kind in ["knock", "boot"] else 0.31
		var data := PackedByteArray()
		var count := int(rate * length)
		data.resize(count * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 31079 + kind.hash()
		var soft := 0.0
		var prev := 0.0
		for n in count:
			var t := n / float(rate)
			var white := rng.randf_range(-1.0, 1.0)
			soft = lerpf(soft, white, 0.065)
			var grain := white - prev
			prev = white
			var sample := 0.0
			match kind:
				"scratch": sample = (grain * 0.36 + soft * 0.78) * (exp(-absf(t - 0.046) * 60) + 0.8 * exp(-absf(t - 0.208) * 43))
				"cloth": sample = (grain * 0.08 + soft * 0.9) * sin(PI * t / length) * (0.5 + 0.5 * sin(t * 31))
				"boot": sample = soft * 3.6 * exp(-t * 20) + grain * 0.14 * exp(-absf(t - 0.11) * 30)
				"latch": sample = grain * 0.46 * exp(-t * 122) + white * 0.31 * exp(-absf(t - 0.082) * 140)
				"knock": sample = (soft * 2.8 + white * 0.16) * (exp(-t * 41) + (0.75 * exp(-(t - 0.193) * 48) if t >= 0.193 else 0.0))
			data.encode_s16(n * 2, int(clampf(sample, -0.98, 0.98) * 32767 * minf(1.0, t * 1550)))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = rate
		wav.data = data
		_samples[kind] = wav
	_sound.stream = _samples[kind]
	_sound.play()
