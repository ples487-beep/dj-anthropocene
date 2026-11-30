extends Control

@onready var janela = $broswer
@onready var barra = $broswer/titlebar
@onready var botao = $browsericon/TextureButton
@onready var btn_fechar = $broswer/titlebar/Button 
@

var a_arrastar = false


func _ready():
	print("desktop pronto")
	janela.visible = false
	barra.mouse_filter = Control.MOUSE_FILTER_STOP
	botao.pressed.connect(abrir)
	btn_fechar.pressed.connect(fechar)
	barra.gui_input.connect(na_barra)


func abrir():
	janela.visible = true
	janela.move_to_front()


func fechar():
	janela.visible = false


func na_barra(evento):
	if evento is InputEventMouseButton:
		a_arrastar = evento.pressed
	if evento is InputEventMouseMotion and a_arrastar:
		janela.position += evento.relative
