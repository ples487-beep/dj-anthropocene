class_name Messenger
extends HSplitContainer

const ME_COLOR := "#2a6fd6"
const THEM_COLOR := "#c2185b"
const REPLY_HINT := "Click to reply..."
const REPLY_CHAR_TIME := 0.03

var _contacts: ItemList
var _log: RichTextLabel
var _typing: Label
var _reply: Button
var _typing_reply: bool = false
var _contact: String = ""


func _init() -> void:
	split_offset = 160

	_contacts = ItemList.new()
	_contacts.custom_minimum_size = Vector2(140.0, 0.0)
	_contacts.item_selected.connect(_on_contact_selected)
	add_child(_contacts)

	var column := VBoxContainer.new()
	add_child(column)

	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.meta_clicked.connect(_on_meta_clicked)
	column.add_child(_log)

	_typing = Label.new()
	_typing.modulate = Color(1.0, 1.0, 1.0, 0.6)
	column.add_child(_typing)

	_reply = Button.new()
	_reply.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_reply.focus_mode = Control.FOCUS_NONE
	_reply.clip_text = true
	_reply.custom_minimum_size = Vector2(0.0, 34.0)
	_reply.pressed.connect(_on_reply_pressed)
	column.add_child(_reply)

	

	
	
	
		
	


func _ready() -> void:
	Chat.message_added.connect(_on_message_added)
	Chat.typing_changed.connect(_on_typing_changed)
	Chat.reply_requested.connect(func(_contact_name: String, _text: String) -> void: _update_reply())
	Chat.reply_sent.connect(_update_reply)
	_refresh_contacts()


func select(contact: String) -> void:
	_contact = contact
	for index in _contacts.item_count:
		if _contacts.get_item_text(index) == contact:
			_contacts.select(index)
	_render()
	_update_reply()


func _refresh_contacts() -> void:
	_contacts.clear()
	for contact in Chat.contacts():
		_contacts.add_item(contact)
	if _contact.is_empty() and _contacts.item_count > 0:
		_contact = _contacts.get_item_text(0)
	select(_contact)


func _render() -> void:
	_log.clear()
	var messages := Chat.history(_contact)
	for index in messages.size():
		_log.append_text(_format(messages[index], index))


func _format(message: Dictionary, index: int) -> String:
	var sender: String = message.get("from", "")
	var mine := sender == Chat.ME
	var name := Chat.ME_NAME if mine else sender
	var color := ME_COLOR if mine else THEM_COLOR
	var line := "[color=%s][b]%s:[/b][/color] %s" % [color, _escape(name), _escape(message.get("text", ""))]
	var link: Dictionary = message.get("link", {})
	if not link.is_empty():
		line += " [url=%d][u]%s[/u][/url]" % [index, _escape(link.get("text", link.get("url", "link")))]
	return line + "\n"


func _update_reply() -> void:
	if _typing_reply:
		return
	var waiting: bool = not Chat.pending_reply.is_empty() and Chat.pending_reply.get("contact", "") == _contact
	_reply.disabled = not waiting
	_reply.text = REPLY_HINT if waiting else ""


func _on_reply_pressed() -> void:
	if _typing_reply or Chat.pending_reply.is_empty():
		return
	_typing_reply = true
	_reply.disabled = true
	var text: String = Chat.pending_reply.get("text", "")
	var start := Time.get_ticks_msec()
	var shown := 0
	while shown < text.length():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		shown = mini(int((Time.get_ticks_msec() - start) / 1000.0 / REPLY_CHAR_TIME), text.length())
		_reply.text = text.left(shown)
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	_typing_reply = false
	Chat.send_reply()
	_update_reply()


func _escape(text: String) -> String:
	return text.replace("[", "[lb]")


func _process(_delta: float) -> void:
	if Chat.unread > 0 and is_visible_in_tree() and _being_watched():
		Chat.mark_read()


func _being_watched() -> bool:
	var computer := get_tree().get_first_node_in_group(&"computer") as Computer
	return computer == null or computer.is_screen_open()


func _on_message_added(contact: String, message: Dictionary) -> void:
	if _contacts.item_count != Chat.contacts().size():
		_refresh_contacts()
	if contact == _contact:
		_log.append_text(_format(message, Chat.history(contact).size() - 1))


func _on_typing_changed(contact: String, typing: bool) -> void:
	_typing.text = "%s is typing..." % contact if typing else ""


func _on_contact_selected(index: int) -> void:
	select(_contacts.get_item_text(index))


func _on_meta_clicked(meta: Variant) -> void:
	Chat.open_link(_contact, int(str(meta)))
