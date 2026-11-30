extends Control

@onready var janela = $broswer
@onready var barra = $broswer/titlebar
@onready var botao = $browsericon/TextureButton

var a_arrastar = false


func _ready():
	print("desktop pronto")
	janela.visible = false
	barra.mouse_filter = Control.MOUSE_FILTER_STOP
	botao.pressed.connect(abrir)
	barra.gui_input.connect(na_barra)


func abrir():
	janela.visible = true
	janela.move_to_front()


func na_barra(evento):
	print("barra recebeu")
	if evento is InputEventMouseButton:
		a_arrastar = evento.pressed
	if evento is InputEventMouseMotion and a_arrastar:
		janela.position += evento.relative
