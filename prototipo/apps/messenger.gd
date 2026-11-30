class_name Messenger
extends HSplitContainer

const ME_COLOR := "#7fb2ff"
const THEM_COLOR := "#ff7eb3"

var _contacts: ItemList
var _log: RichTextLabel
var _typing: Label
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


func _ready() -> void:
	Chat.message_added.connect(_on_message_added)
	Chat.typing_changed.connect(_on_typing_changed)
	_refresh_contacts()


func select(contact: String) -> void:
	_contact = contact
	for index in _contacts.item_count:
		if _contacts.get_item_text(index) == contact:
			_contacts.select(index)
	_render()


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
	var name := "me" if mine else sender
	var color := ME_COLOR if mine else THEM_COLOR
	var line := "[color=%s][b]%s:[/b][/color] %s" % [color, _escape(name), _escape(message.get("text", ""))]
	var link: Dictionary = message.get("link", {})
	if not link.is_empty():
		line += " [url=%d][u]%s[/u][/url]" % [index, _escape(link.get("text", link.get("url", "link")))]
	return line + "\n"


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
