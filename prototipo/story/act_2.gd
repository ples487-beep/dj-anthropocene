extends Node

const HUB_URL := "res://sites/apocapedia/hub/hub.html"
const REVEAL_URL := "res://sites/apocapedia/apocapedia_reveal/index.html"
const CHAT := &"misaki_day2"
const BOOT_TIME := 0.8
const THOUGHTS: Dictionary[String, Array] = {
	"reveal_index": [&"saw_reveal", &"reveal_index"],
	"reveal_venus": [&"saw_2036", &"reveal_venus"],
}

@export var computer: Computer
@export var player_start: Marker3D


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	Story.act_changed.connect(_on_act_changed)
	Story.flag_changed.connect(_on_flag_changed)
	Web.message_received.connect(_on_web_message)
	computer.power_changed.connect(_on_power_changed)
	if Story.act == 2:
		_start.call_deferred()


func _on_act_changed(act: int) -> void:
	if act == 2:
		_start()


func _start() -> void:
	computer.desktop.home_url = HUB_URL
	if not Story.has_flag(&"day2_pc_on"):
		computer.set_powered(false)
	if not Story.has_flag(&"day2_morning"):
		Cutscene.play(_morning)
	elif Story.has_flag(&"explored_hub"):
		_misaki()


func _morning() -> void:
	while Scenes.is_changing():
		await get_tree().process_frame
	if not Fx.is_faded():
		await Fx.fade_out(0.3)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player and player_start:
		player.global_transform = player_start.global_transform
	await Fx.title(GameData.text(&"day_2_title")[0])
	await Cutscene.lines(GameData.text(&"day_2_morning"))
	Story.set_flag(&"day2_morning")
	await Fx.fade_in(1.2)


func _on_power_changed(powered: bool) -> void:
	if powered and Story.act == 2 and not Story.has_flag(&"day2_pc_on"):
		_fast_boot()


func _fast_boot() -> void:
	var desktop := computer.desktop
	var start := Time.get_ticks_msec()
	var elapsed := 0.0
	while elapsed < BOOT_TIME:
		desktop.set_boot_progress(elapsed / BOOT_TIME)
		await get_tree().process_frame
		elapsed = (Time.get_ticks_msec() - start) / 1000.0
	desktop.set_boot_progress(1.0)
	desktop.open_browser(HUB_URL)
	Story.set_flag(&"day2_pc_on")
	while not computer.is_screen_open():
		await computer.get_tree().process_frame
	await _dialogue_idle()
	await Dialogue.say_lines(GameData.text(&"day_2_fast_boot"))


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if value and flag == &"explored_hub":
		_misaki()


func _misaki() -> void:
	if Story.has_flag(&"misaki_day2_done"):
		return
	computer.desktop.open_app(&"messenger")
	await Chat.play(CHAT)
	if not Chat.has_played(CHAT):
		return
	Story.set_flag(&"misaki_day2_done")
	await get_tree().create_timer(1.2).timeout
	computer.desktop.open_browser(REVEAL_URL)


func _on_web_message(type: String, data: Variant) -> void:
	if type != "page" or Story.act != 2 or not THOUGHTS.has(str(data)):
		return
	var thought: Array = THOUGHTS[str(data)]
	if Story.has_flag(thought[0]):
		return
	Story.set_flag(thought[0])
	await _dialogue_idle()
	await Dialogue.say_lines(GameData.text(thought[1]))


func _dialogue_idle() -> void:
	while Dialogue.is_active():
		await Dialogue.finished
