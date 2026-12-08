extends Node

# =====================================================
# 1. OS SONS: [ficheiro, volume]
#    volume: mais negativo = mais baixo
# =====================================================
const VENTO := ["res://audio/sounds/wind_turbine.wav", -14.0]
const ZUMBIDO := ["res://audio/sounds/computer_idle.wav", -18.0]
const CLIQUE := ["res://audio/sounds/mouse_click.wav", -8.0]
const NOTIFICACAO := ["res://audio/sounds/notification_1.wav", -6.0]

const TECLA_DB := -10.0
const TECLAS := [
	"res://audio/sounds/type_1.wav", "res://audio/sounds/type_2.wav", "res://audio/sounds/type_3.wav",
	"res://audio/sounds/type_4.wav", "res://audio/sounds/type_5.wav",
]

# =====================================================
# 2. QUANDO TOCA CADA UM
#    vento       -> assim que o quarto aparece (fica sempre)
#    zumbido     -> enquanto o PC está ligado
#    clique      -> clique do rato com o ecrã do PC aberto
#    tecla       -> tecla premida com o ecrã do PC aberto
#    notificação -> chega uma mensagem nova no chat
# =====================================================

var _vento_a_tocar := false
var _zumbido: AudioStreamPlayer
var _ultimo_unread := 0
var _ultima_notif := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_carregar_loop(VENTO[0])
	_zumbido = AudioStreamPlayer.new()
	_zumbido.stream = _carregar_loop(ZUMBIDO[0])
	_zumbido.volume_db = ZUMBIDO[1]
	_zumbido.bus = &"SFX"
	add_child(_zumbido)
	Chat.unread_changed.connect(_on_chat_unread)


func _process(_delta: float) -> void:
	var pc := _pc()
	if pc == null:
		return
	# vento: começa uma vez, quando o quarto existe
	if not _vento_a_tocar:
		_vento_a_tocar = true
		Audio.play_music(VENTO[0], 2.0, VENTO[1])
	# zumbido: segue o estado do PC
	if pc.powered and _zumbido.stream != null and not _zumbido.playing:
		_zumbido.play()
	elif not pc.powered and _zumbido.playing:
		_zumbido.stop()


func _input(event: InputEvent) -> void:
	var pc := _pc()
	if pc == null or not pc.is_screen_open():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tocar(CLIQUE)
	elif event is InputEventKey and event.pressed and not event.echo:
		Audio.play_sfx(TECLAS.pick_random(), TECLA_DB, 0.05)


func _on_chat_unread(n: int) -> void:
	var agora := Time.get_ticks_msec()
	if n > _ultimo_unread and agora - _ultima_notif > 800:
		_ultima_notif = agora
		_tocar(NOTIFICACAO)
	_ultimo_unread = n


# ---------- ferramentas (não precisas de mexer aqui) ----------

func _tocar(som: Array) -> void:
	Audio.play_sfx(som[0], som[1], 0.05)


func _pc() -> Computer:
	return get_tree().get_first_node_in_group(&"computer") as Computer


func _carregar_loop(caminho: String) -> AudioStream:
	var stream := load(caminho) as AudioStreamWAV
	if stream == null:
		push_error("Sounds: não encontrei %s" % caminho)
		return null
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream
