extends Node

const CLUES: Array[StringName] = [&"found_username", &"found_password"]

@export var computer: Computer
@export var pc_shot: CameraShot

var _night_started: bool = false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	Story.flag_changed.connect(_on_flag_changed)
	Web.message_received.connect(_on_web_message)
	if Story.act == 1 and Story.has_flag(&"venus_glitch"):
		_night_started = true
		Cutscene.play.call_deferred(_night)


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if not value:
		return
	match flag:
		&"pc_hacked":
			Cutscene.play(_hacked)
		&"found_username", &"found_password":
			_combine_clues()
		&"venus_glitch":
			_start_night()


func _on_web_message(type: String, data: Variant) -> void:
	if type == "page" and str(data) == "articlevenus" and Story.act == 1 and not Story.has_flag(&"read_venus"):
		Story.set_flag(&"read_venus")
		await _dialogue_idle()
		await Dialogue.say_lines(GameData.text(&"venus_vague"))


func _combine_clues() -> void:
	if Story.has_flag(&"found_credentials"):
		return
	for clue in CLUES:
		if not Story.has_flag(clue):
			return
	Story.set_flag(&"found_credentials")
	await _room_idle()
	await Dialogue.say_lines(GameData.text(&"credentials_combined"))


func _start_night() -> void:
	if _night_started or Story.act != 1:
		return
	_night_started = true
	while not computer.is_screen_open():
		await get_tree().process_frame
	await _dialogue_idle()
	Cutscene.play(_night)


func _night() -> void:
	await Fx.glitch(1.4)
	computer.set_powered(false)
	await Cutscene.wait(0.8)
	await Cutscene.lines(GameData.text(&"night_spooked"))
	await Fx.fade_out(1.5)
	Story.set_flag(&"day_2")
	Story.act = 2


func _hacked() -> void:
	await Cutscene.glitch(1.2)
	await Cutscene.cut(pc_shot)
	computer.set_powered(false)
	await Cutscene.wait(1.0)
	await Cutscene.say("", "(...what just happened?)")
	await Cutscene.release_camera()


func _room_idle() -> void:
	await get_tree().process_frame
	while Dialogue.is_active() or Interactable.current:
		await get_tree().process_frame


func _dialogue_idle() -> void:
	while Dialogue.is_active():
		await Dialogue.finished
