extends Node3D
## Modo práctica en La Casa: tu personaje y 9 muñecos de práctica con todos
## los pijamas, repartidos por las habitaciones. Base de la futura partida de 10.

var casa: Casa
var jugador: Personaje
var camara: CamaraTercera
var tactiles: ControlesTactiles
var _fps: Label
var _aviso_fijado: Label
var _barra_sueno: ProgressBar
var _pausa: MenuPausa
var _fundido: ColorRect


func _ready() -> void:
	Controles.configurar()
	casa = Casa.new()
	add_child(casa)

	jugador = Personaje.new()
	jugador.nombre = "Tú"
	jugador.skin = Ajustes.personaje
	jugador.position = Casa.APARICIONES[0]
	jugador.rotation.y = -PI * 0.5
	add_child(jugador)
	jugador.add_to_group("personajes")

	var skins: Array = ModelosPersonajes.LISTA.duplicate()
	for i in range(1, 10):
		var m := Personaje.new()
		m.es_muneco = true
		m.skin = skins[i % skins.size()]
		m.nombre = ModelosPersonajes.DATOS[m.skin]["nombre"]
		m.position = Casa.APARICIONES[i]
		m.rotation.y = randf() * TAU
		add_child(m)
		m.add_to_group("personajes")

	camara = CamaraTercera.new()
	camara.objetivo = jugador
	add_child(camara)
	jugador.camara = camara

	_crear_interfaz()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("fijar"):
		alternar_fijado()
	_fps.visible = Ajustes.mostrar_fps
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	var rival := jugador.objetivo_fijado
	_aviso_fijado.visible = rival != null and is_instance_valid(rival)
	if _aviso_fijado.visible:
		_aviso_fijado.text = "Fijado: %s" % rival.nombre
	_barra_sueno.value = jugador.sueno


## Fija la cámara en el rival más cercano; si ya hay uno, lo suelta.
func alternar_fijado() -> void:
	if jugador.objetivo_fijado:
		jugador.objetivo_fijado = null
		return
	var mejor: Personaje = null
	var mejor_d := 12.0
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == jugador:
			continue
		var d := p.global_position.distance_to(jugador.global_position)
		if d < mejor_d:
			mejor_d = d
			mejor = p
	jugador.objetivo_fijado = mejor


# ---------------------------------------------------------------- interfaz

func _crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Tema.crear()
	capa.add_child(raiz)

	tactiles = ControlesTactiles.new()
	tactiles.camara = camara
	tactiles.al_fijar = alternar_fijado
	tactiles.al_pausar = abrir_pausa
	raiz.add_child(tactiles)

	# Ficha del jugador arriba a la izquierda: nombre y barra de sueño
	var ficha := VBoxContainer.new()
	ficha.position = Vector2(28, 18)
	ficha.add_theme_constant_override("separation", 4)
	ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(ficha)
	ficha.add_child(Tema.etiqueta(ModelosPersonajes.DATOS[jugador.skin]["nombre"], 22, true))
	_barra_sueno = ProgressBar.new()
	_barra_sueno.custom_minimum_size = Vector2(260, 22)
	_barra_sueno.max_value = 100.0
	_barra_sueno.show_percentage = false
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(1, 1, 1, 0.3)
	fondo.set_corner_radius_all(11)
	fondo.set_border_width_all(3)
	fondo.border_color = Tema.OSCURO
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Color(0.55, 0.6, 1.0)
	lleno.set_corner_radius_all(11)
	_barra_sueno.add_theme_stylebox_override("background", fondo)
	_barra_sueno.add_theme_stylebox_override("fill", lleno)
	_barra_sueno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ficha.add_child(_barra_sueno)
	var leyenda := Tema.etiqueta("Despierto · Sueño", 15)
	ficha.add_child(leyenda)
	_fps = Tema.etiqueta("", 16)
	ficha.add_child(_fps)

	_aviso_fijado = Tema.etiqueta("", 24, true, Tema.AMARILLO)
	_aviso_fijado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso_fijado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso_fijado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_fijado.position.y = 22
	raiz.add_child(_aviso_fijado)

	var ayuda := Tema.etiqueta("Modo práctica · dale almohadazos a los muñecos", 24)
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ayuda.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.position.y = 90
	raiz.add_child(ayuda)
	var t := create_tween()
	t.tween_interval(4.0)
	t.tween_property(ayuda, "modulate:a", 0.0, 1.0)
	t.tween_callback(ayuda.queue_free)

	_pausa = MenuPausa.new()
	raiz.add_child(_pausa)

	_fundido = ColorRect.new()
	_fundido.color = Tema.OSCURO
	_fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_fundido)
	create_tween().tween_property(_fundido, "modulate:a", 0.0, 0.6)


func abrir_pausa() -> void:
	_pausa.abrir()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") and not get_tree().paused:
		abrir_pausa()
		get_viewport().set_input_as_handled()


func _volver_inicio() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/inicio.tscn")
