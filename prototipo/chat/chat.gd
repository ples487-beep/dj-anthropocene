extends Node

signal message_added(contact: String, message: Dictionary)
signal typing_changed(contact: String, typing: bool)
signal unread_changed(count: int)
signal reply_requested(contact: String, text: String)
signal reply_sent

const ME := "me"
const ME_NAME := "SANAISHERE"
const DEFAULT_DELAY := 1.2
const ALERT_SOUND := "res://audio/sfx/message.ogg"

var unread: int = 0:
	set(value):
		unread = maxi(value, 0)
		unread_changed.emit(unread)

var pending_reply: Dictionary = {}

var _history: Dictionary[String, Array] = {}
var _progress: Dictionary[String, int] = {}
var _playing: Dictionary[String, bool] = {}
var _session: int = 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func contacts() -> Array[String]:
	var result: Array[String] = []
	result.assign(_history.keys())
	return result


func history(contact: String) -> Array:
	return _history.get(contact, [])


func has_played(conversation: StringName) -> bool:
	var total: int = GameData.chat(conversation).get("messages", []).size()
	return _progress.get(String(conversation), 0) >= total


func post(contact: String, message: Dictionary, alert: bool = true) -> void:
	if not _history.has(contact):
		_history[contact] = []
	_history[contact].append(message)
	if alert and message.get("from", "") != ME:
		unread += 1
		Audio.play_sfx(ALERT_SOUND)
	message_added.emit(contact, message)


func play(conversation: StringName, missed: bool = false) -> void:
	var id := String(conversation)
	if _playing.has(id) or has_played(conversation):
		return
	_playing[id] = true
	var session := _session
	var data := GameData.chat(conversation)
	var contact: String = data.get("contact", id)
	var messages: Array = data.get("messages", [])
	for index in range(_progress.get(id, 0), messages.size()):
		var message: Dictionary = messages[index]
		if not missed:
			if message.get("from", "") == ME:
				pending_reply = {"contact": contact, "text": str(message.get("text", ""))}
				reply_requested.emit(contact, pending_reply["text"])
				await reply_sent
			else:
				typing_changed.emit(contact, true)
				await get_tree().create_timer(float(message.get("delay", DEFAULT_DELAY))).timeout
				typing_changed.emit(contact, false)
			if session != _session or not _playing.has(id):
				return
		_progress[id] = index + 1
		post(contact, message, not missed)
		if missed and message.get("from", "") != ME:
			unread += 1
	_playing.erase(id)
	if missed:
		Audio.play_sfx(ALERT_SOUND)


func open_link(contact: String, index: int) -> void:
	var messages := history(contact)
	if index < 0 or index >= messages.size():
		return
	var link: Dictionary = messages[index].get("link", {})
	if link.has("flag"):
		Story.set_flag(StringName(link["flag"]))
	if link.has("url"):
		Web.open(link["url"])


func send_reply() -> void:
	if pending_reply.is_empty():
		return
	pending_reply = {}
	reply_sent.emit()


func _cancel_playing() -> void:
	_session += 1
	_playing.clear()
	if not pending_reply.is_empty():
		pending_reply = {}
		reply_sent.emit()


func mark_read() -> void:
	unread = 0


func to_dict() -> Dictionary:
	return {"history": _history.duplicate(true), "progress": _progress.duplicate(), "unread": unread}


func from_dict(data: Dictionary) -> void:
	_history.clear()
	var saved: Dictionary = data.get("history", {})
	for contact in saved:
		_history[str(contact)] = saved[contact]
	_progress.clear()
	_cancel_playing()
	var progress: Dictionary = data.get("progress", {})
	for conversation in progress:
		_progress[str(conversation)] = int(progress[conversation])
	unread = int(data.get("unread", 0))


func reset() -> void:
	_history.clear()
	_progress.clear()
	_cancel_playing()
	unread = 0
