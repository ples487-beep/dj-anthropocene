extends Node

const DIR := "res://audio/sounds"

const VENTO := ["%s/wind_turbine.wav" % DIR, -34.0]
const VENTO_DIST := 6.0
const BOOT := ["%s/computer_startup.wav" % DIR, -12.0]
const STARTUP := ["%s/startup.wav" % DIR, -10.0]
const CLIQUE := ["%s/mouse_click.wav" % DIR, -8.0]
const NOTIF := ["%s/notification_1.wav" % DIR, -6.0]
const GLITCH := ["%s/glitch1.wav" % DIR, -10.0]
const TICK := ["%s/text_tick.wav" % DIR, -14.0]
const TICK_CADA := 2

const TECLAS := [
	"%s/type_1.wav" % DIR, "%s/type_2.wav" % DIR, "%s/type_3.wav" % DIR,
	"%s/type_4.wav" % DIR, "%s/type_5.wav" % DIR,
]
const PASSOS := [
	"%s/step_1.wav" % DIR, "%s/step_2.wav" % DIR,
	"%s/step_3.wav" % DIR, "%s/step_4.wav" % DIR,
]

var _vento: AudioStreamPlayer
var _boot: AudioStreamPlayer
var _foi_ligado := false
var _espera_fim := false
var _unread := 0
var _notif_ms := 0
var _passo_ms := 0
var _ult_pos: Vector3
var _tem_pos := false
var _ult_char := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_vento = AudioStreamPlayer.new()
	_vento.bus = Audio.MUSIC_BUS
	_vento.volume_db = Audio.SILENT_DB
	var w := load(VENTO[0]) as AudioStreamWAV
	if w:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_vento.stream = w
	add_child(_vento)

	_boot = AudioStreamPlayer.new()
	_boot.bus = Audio.SFX_BUS
	_boot.volume_db = BOOT[1]
	_boot.stream = load(BOOT[0])
	add_child(_boot)

	Chat.unread_changed.connect(_on_unread)
	if Web.has_signal(&"message_received"):
		Web.message_received.connect(_on_web)


func _process(_delta: float) -> void:
	var pc := _pc()
	if pc:
		if pc.powered and not _foi_ligado:
			if _boot.stream:
				_boot.play()
			_espera_fim = true
		elif not pc.powered:
			_espera_fim = false
		if _espera_fim and not (pc.get("booting") == true or pc.get("is_booting") == true):
			_espera_fim = false
			_sfx(STARTUP)
		_foi_ligado = pc.powered

	_vento_tick(pc)
	_passos_tick(pc)
	_dialogo_tick()


func _input(event: InputEvent) -> void:
	var pc := _pc()
	if pc == null or not pc.is_screen_open():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_sfx(CLIQUE)
	elif event is InputEventKey and event.pressed and not event.echo:
		Audio.play_sfx(TECLAS.pick_random(), -10.0, 0.05)


func _on_unread(n: int) -> void:
	var t := Time.get_ticks_msec()
	if n > _unread and t - _notif_ms > 800:
		_notif_ms = t
		_sfx(NOTIF)
	_unread = n


func _on_web(a: Variant = null, b: Variant = null) -> void:
	if (a is Dictionary and a.get("type") == "glitch") or (b is Dictionary and b.get("type") == "glitch") or a == "glitch" or b == "glitch":
		_sfx(GLITCH)


func _vento_tick(pc: Computer) -> void:
	if not _vento.stream:
		return
	var p := _player()
	var z := _zona()
	var f := 0.0
	if p and z and (pc == null or not pc.is_screen_open()):
		f = clampf(1.0 - p.global_position.distance_to(z.global_position) / VENTO_DIST, 0.0, 1.0)
	if f > 0.01:
		if not _vento.playing:
			_vento.play()
		_vento.volume_db = move_toward(_vento.volume_db, lerpf(Audio.SILENT_DB, VENTO[1], f), 0.6)
	else:
		_vento.volume_db = move_toward(_vento.volume_db, Audio.SILENT_DB, 0.8)
		if _vento.volume_db <= Audio.SILENT_DB + 0.5 and _vento.playing:
			_vento.stop()


func _passos_tick(pc: Computer) -> void:
	var p := _player()
	if p == null or (pc and pc.is_screen_open()):
		return
	var pos := p.global_position
	if not _tem_pos:
		_ult_pos = pos
		_tem_pos = true
		return
	var d := Vector2(pos.x - _ult_pos.x, pos.z - _ult_pos.z).length()
	_ult_pos = pos
	var t := Time.get_ticks_msec()
	if d > 0.015 and t - _passo_ms >= 380:
		_passo_ms = t
		Audio.play_sfx(PASSOS.pick_random(), -12.0, 0.08)


func _dialogo_tick() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		if n.get("_typing") != null and n.get("_text") != null:
			if not n.get("_typing"):
				_ult_char = 0
				return
			var lbl := n.get("_text") as Label
			if lbl and lbl.visible_characters > 0 and lbl.visible_characters != _ult_char:
				_ult_char = lbl.visible_characters
				if _ult_char % TICK_CADA == 0:
					_sfx(TICK, 0.06)
			return


func _sfx(s: Array, pvar: float = 0.05) -> void:
	if ResourceLoader.exists(s[0]):
		Audio.play_sfx(s[0], s[1], pvar)


func _pc() -> Computer:
	return get_tree().get_first_node_in_group(&"computer") as Computer


func _player() -> Node3D:
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	return p if p else get_tree().root.find_child("Player", true, false) as Node3D


func _zona() -> Node3D:
	var z := get_tree().get_first_node_in_group(&"wind_zone") as Node3D
	if z:
		return z
	for nome in ["Window", "window", "Janela", "janela"]:
		var achado := get_tree().root.find_child(nome, true, false) as Node3D
		if achado:
			return achado
	return null
