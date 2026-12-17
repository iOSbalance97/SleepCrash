class_name MenuPausa
extends Control
## Menú de pausa. Sigue funcionando con el juego pausado.

var _seguir: Button
var texto_reiniciar := "REINICIAR PRÁCTICA"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.04, 0.12, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var panel := PanelContainer.new()
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 18)
	caja.custom_minimum_size = Vector2(380, 0)
	panel.add_child(caja)
	var titulo := Tema.etiqueta("PAUSA", 46, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	_seguir = Tema.boton("SEGUIR", Tema.AMARILLO)
	_seguir.pressed.connect(cerrar)
	caja.add_child(_seguir)
	var reiniciar := Tema.boton(texto_reiniciar)
	reiniciar.pressed.connect(_reiniciar)
	caja.add_child(reiniciar)
	var salir := Tema.boton("VOLVER AL INICIO")
	salir.pressed.connect(_volver_inicio)
	caja.add_child(salir)


func abrir() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	_seguir.grab_focus()


func cerrar() -> void:
	visible = false
	get_tree().paused = false


func _input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed("pausa") or evento.is_action_pressed("ui_cancel"):
		cerrar()
		get_viewport().set_input_as_handled()


func _reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _volver_inicio() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/inicio.tscn")
