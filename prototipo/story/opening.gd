extends Node

const BOOT_TIME := 30.0
const LOOK_BONUS := 8.0
const LOOK_FLAGS: Array[StringName] = [&"looked_pc_tower", &"looked_desk_stuff", &"looked_shelf", &"looked_nightstand", &"looked_bed"]
const CHAT := &"misaki_intro"

@export var computer: Computer
@export var pc_shot: CameraShot
@export var player_start: Marker3D


func _ready() -> void:
	if Story.has_flag(&"pc_booted"):
		Chat.play(CHAT, true)
	if Story.has_flag(&"opening_done"):
		return
	_run.call_deferred()


func _run() -> void:
	if not Story.has_flag(&"pc_booted"):
		await Fx.show_cg("res://assets/sana.webp", 0.5)
		await Cutscene.lines(GameData.text(&"opening_cg"))
		await Fx.hide_cg()
		await Cutscene.play(_intro)
		await _boot()
		await _wait_for_room()
		await Cutscene.play(_booted)
	else:
		computer.desktop.open_app(&"messenger")
	await Story.wait_for(&"opened_apocapedia")
	await Story.wait_for(&"saw_login")
	if computer.is_screen_open():
		await computer.screen_closed
	await Cutscene.play(_need_login)


func _intro() -> void:
	computer.desktop.set_boot_progress(0.0)
	if player_start:
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player:
			player.global_transform = player_start.global_transform
	await Cutscene.cut(pc_shot)
	await Cutscene.wait(0.6)
	await Cutscene.lines(GameData.text(&"opening_wait"))
	await Cutscene.release_camera()


func _boot() -> void:
	var remaining := BOOT_TIME
	var looked := _looked_count()
	var last := Time.get_ticks_msec()
	while remaining > 0.0:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		if not Dialogue.is_active() and not Pause.is_open():
			remaining -= (now - last) / 1000.0
		last = now
		var count := _looked_count()
		if count > looked:
			remaining -= LOOK_BONUS * (count - looked)
			looked = count
		computer.desktop.set_boot_progress(1.0 - maxf(remaining, 0.0) / BOOT_TIME)
	computer.desktop.set_boot_progress(1.0)
	Chat.play(CHAT, true)
	computer.desktop.open_app(&"messenger")
	Story.set_flag(&"pc_booted")


func _booted() -> void:
	if not computer.is_screen_open():
		await Cutscene.shot(pc_shot)
		await Cutscene.lines(GameData.text(&"opening_booted"))
		await Cutscene.release_camera()


func _need_login() -> void:
	await Cutscene.lines(GameData.text(&"opening_need_login"))
	Story.set_flag(&"need_credentials")
	Story.set_flag(&"opening_done")


func _wait_for_room() -> void:
	while Dialogue.is_active() or (Interactable.current and Interactable.current.get_parent() != computer):
		await get_tree().process_frame


func _looked_count() -> int:
	var count := 0
	for flag in LOOK_FLAGS:
		if Story.has_flag(flag):
			count += 1
	return count
