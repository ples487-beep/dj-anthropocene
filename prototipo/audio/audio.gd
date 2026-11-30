extends Node

const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"
const SFX_VOICES := 8
const SILENT_DB := -60.0

var current_music: AudioStream

var _music: Array[AudioStreamPlayer] = []
var _active: int = 0
var _music_tween: Tween
var _sfx: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for index in 2:
		var player := AudioStreamPlayer.new()
		player.bus = MUSIC_BUS
		add_child(player)
		_music.append(player)
	for index in SFX_VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_sfx.append(player)


func play_music(source: Variant, fade: float = 1.0, volume_db: float = 0.0) -> void:
	var stream := _resolve(source)
	if stream == null or stream == current_music:
		return
	current_music = stream
	var old := _music[_active]
	_active = 1 - _active
	var new := _music[_active]
	new.stream = stream
	new.volume_db = SILENT_DB if fade > 0.0 else volume_db
	new.play()
	_crossfade(old, new, fade, volume_db)


func stop_music(fade: float = 1.0) -> void:
	current_music = null
	_crossfade(_music[_active], null, fade, 0.0)


func play_sfx(source: Variant, volume_db: float = 0.0, pitch_variance: float = 0.0) -> AudioStreamPlayer:
	var stream := _resolve(source)
	if stream == null:
		return null
	var player := _sfx[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	player.play()
	return player


func _crossfade(old: AudioStreamPlayer, new: AudioStreamPlayer, fade: float, volume_db: float) -> void:
	if _music_tween:
		_music_tween.kill()
	if fade <= 0.0:
		if old and old != new:
			old.stop()
		return
	_music_tween = create_tween().set_parallel()
	if old and old.playing and old != new:
		_music_tween.tween_property(old, ^"volume_db", SILENT_DB, fade)
		_music_tween.chain().tween_callback(old.stop)
	if new:
		_music_tween.tween_property(new, ^"volume_db", volume_db, fade)


func _resolve(source: Variant) -> AudioStream:
	if source is AudioStream:
		return source
	if source is String and ResourceLoader.exists(source):
		return load(source) as AudioStream
	return null
