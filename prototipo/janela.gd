extends Control

@onready var barra = $titlebar

var a_arrastar = false


func _ready():
	print("janela pronta")
	barra.mouse_filter = Control.MOUSE_FILTER_STOP
	barra.gui_input.connect(na_barra)


func na_barra(evento):
	print("barra recebeu: ", evento)
	if evento is InputEventMouseButton:
		a_arrastar = evento.pressed
		move_to_front()
	if evento is InputEventMouseMotion and a_arrastar:
		position += evento.relative
