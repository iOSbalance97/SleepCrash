extends Node3D
## Modo práctica en La Casa: tu personaje, un rival de sparring que se acerca
## muy despacio y te da almohadazos, y 8 muñecos de práctica que no atacan.
## Sirve para probar la fase 3: sueño, Grogui, Dormido y Sonámbulos.

var casa: Casa
var jugador: Personaje
var sparring: Personaje
var camara: CamaraTercera
var tactiles: ControlesTactiles
var _fps: Label
var _aviso_fijado: Label
var _barra_sueno: ProgressBar
var _estilo_barra: StyleBoxFlat
var _estado: Label
var _consejo: Label
var _velo: ColorRect
var _pausa: MenuPausa
var _fundido: ColorRect


func _ready() -> void:
	Controles.configurar()
	casa = Casa.new()
	add_child(casa)
	var puntos := Casa.apariciones()

	jugador = Personaje.new()
	jugador.nombre = "Tú"
	jugador.skin = Ajustes.personaje
	jugador.position = puntos[0]
	jugador.rotation.y = -PI * 0.5
	add_child(jugador)
	jugador.add_to_group("personajes")
	jugador.estado_cambiado.connect(_al_cambiar_estado)
	_crear_rivales(puntos)

	camara = CamaraTercera.new()
	camara.objetivo = jugador
	add_child(camara)
	jugador.camara = camara

	_crear_interfaz()
	_al_cambiar_estado(jugador.estado)
	jugador.golpe_acertado.connect(_al_acertar)
	jugador.golpe_recibido.connect(_al_recibir)
	Sonido.musica("partida")
	get_tree().create_timer(0.5).timeout.connect(casa.poner_trampas)
	_empezar()


## Práctica: un sparring lento y 8 muñecos. (La partida de verdad lo cambia.)
func _crear_rivales(puntos: Array) -> void:
	# El sparring: anda muy despacio hacia ti y te ataca
	sparring = Personaje.new()
	sparring.es_muneco = true
	sparring.ia = "sparring"
	sparring.skin = "boxeador" if Ajustes.personaje != "boxeador" else "pato"
	sparring.nombre = "Sparring"
	sparring.position = puntos[1]
	sparring.rotation.y = PI * 0.5
	add_child(sparring)
	sparring.add_to_group("personajes")
	sparring.objetivo_ia = jugador

	var skins: Array = ModelosPersonajes.LISTA.duplicate()
	for i in range(2, 10):
		var m := Personaje.new()
		m.es_muneco = true
		m.skin = skins[i % skins.size()]
		m.nombre = ModelosPersonajes.DATOS[m.skin]["nombre"]
		m.position = puntos[i]
		m.rotation.y = randf() * TAU
		add_child(m)
		m.add_to_group("personajes")


func _empezar() -> void:
	Personaje.remate_libre = true


var _habia_especial := false


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("fijar") and jugador.estado == Personaje.Estado.DESPIERTO:
		alternar_fijado()
	_fps.visible = Ajustes.mostrar_fps
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	var rival := jugador.objetivo_fijado
	if rival and (not is_instance_valid(rival) or not rival.esta_en_juego()):
		jugador.objetivo_fijado = null
		rival = null
	_aviso_fijado.visible = rival != null
	if rival:
		_aviso_fijado.text = "Fijado: %s" % rival.nombre

	# Barra de sueño y efectos de pantalla
	_barra_sueno.value = jugador.sueno
	match jugador.estado:
		Personaje.Estado.GROGUI:
			_barra_sueno.value = 100.0 * jugador.fraccion_grogui()
			_estilo_barra.bg_color = Color(1.0, 0.7, 0.25)
			_velo.color = Color(0.1, 0.05, 0.2, 0.35 + 0.1 * sin(Time.get_ticks_msec() * 0.01))
		Personaje.Estado.SONAMBULO:
			_estilo_barra.bg_color = Color(0.7, 0.8, 1.0)
			_velo.color = Color(0.3, 0.45, 0.8, 0.18)
			tactiles.recarga = jugador.fraccion_ronquido()
			tactiles.recarga_buu = jugador.fraccion_buu()
			_consejo.text = _consejo_sonambulo()
		Personaje.Estado.DORMIDO:
			_velo.color = Color(0.03, 0.02, 0.08, 0.55)
		_:
			var s := jugador.sueno / Personaje.SUENO_MAX
			_estilo_barra.bg_color = Color(0.55, 0.85, 1.0).lerp(Color(0.6, 0.45, 1.0), s)
			_velo.color = Color(0.08, 0.04, 0.2, maxf(s - 0.5, 0.0) * 0.7)
			if jugador.esta_escondido():
				_velo.color = Color(0.02, 0.02, 0.06, 0.55)
	tactiles.texto_agarrar = jugador.texto_agarrar()
	var especial := jugador.esta_escondido() or jugador._agarrado_por != null or jugador.en_el_saco()
	if _habia_especial and not especial:
		_al_cambiar_estado(jugador.estado)
	_habia_especial = especial
	if jugador.esta_escondido():
		_estado.text = "Escondido"
		_consejo.text = "Aquí no te ve, pero entra sueño. Pulsa SALIR para salir"
	elif jugador._agarrado_por:
		_estado.text = "¡Te han agarrado!"
		_consejo.text = "¡Machaca ATACAR para escaparte!"
	elif jugador.en_el_saco():
		_estado.text = "¡En el saco!"
		_consejo.text = "¡Que alguien le pegue al Hombre del Saco para rescatarte!"


## Sensación de impacto: parón cortito, la cámara tiembla y el móvil vibra.
func _al_acertar(fuerte: bool) -> void:
	camara.sacudir(0.35 if fuerte else 0.18)
	Sonido.vibrar(30 if fuerte else 15)
	_paron(0.07 if fuerte else 0.04)


func _al_recibir(fuerte: bool) -> void:
	camara.sacudir(0.7 if fuerte else 0.4)
	Sonido.vibrar(60 if fuerte else 30)
	_paron(0.06)


func _paron(segundos: float) -> void:
	if Engine.time_scale < 0.99:
		return
	Engine.time_scale = 0.08
	await get_tree().create_timer(segundos, true, false, true).timeout
	Engine.time_scale = 1.0


func _consejo_sonambulo() -> String:
	return "Ronca (RONCAR) o asusta (¡BUU!) a los despiertos; empuja cosas contra ellos"


func _al_cambiar_estado(e: int) -> void:
	if tactiles == null:
		return
	match e:
		Personaje.Estado.GROGUI:
			tactiles.modo = "grogui"
			_estado.text = "¡GROGUI! Machaca «¡DESPIERTA!»"
			_consejo.text = "Si te dan otro golpe ahora, te duermes"
		Personaje.Estado.DORMIDO:
			tactiles.modo = "dormido"
			_estado.text = "Zzz... Te han dormido"
			_consejo.text = ""
		Personaje.Estado.SONAMBULO:
			tactiles.modo = "sonambulo"
			_estado.text = "Eres un Sonámbulo"
		_:
			tactiles.modo = "normal"
			_estado.text = "Despierto"
			_consejo.text = ""


## Fija la cámara en el rival más cercano; si ya hay uno, lo suelta.
func alternar_fijado() -> void:
	if jugador.objetivo_fijado:
		jugador.objetivo_fijado = null
		return
	var mejor: Personaje = null
	var mejor_d := 12.0
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == jugador or not p.esta_en_juego():
			continue
		var d := p.global_position.distance_to(jugador.global_position)
		if d < mejor_d:
			mejor_d = d
			mejor = p
	jugador.objetivo_fijado = mejor


func _despertar_jugador() -> void:
	jugador.revivir(false)


# ---------------------------------------------------------------- interfaz

func _crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Tema.crear()
	capa.add_child(raiz)

	# Oscurece los bordes cuanto más sueño tienes
	_velo = ColorRect.new()
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sombra := ShaderMaterial.new()
	sombra.shader = load("res://shaders/vineta.gdshader")
	_velo.material = sombra
	_velo.color = Color(0, 0, 0, 0)
	raiz.add_child(_velo)

	tactiles = ControlesTactiles.new()
	tactiles.camara = camara
	tactiles.al_fijar = alternar_fijado
	tactiles.al_pausar = abrir_pausa
	tactiles.al_despertar = _despertar_jugador
	raiz.add_child(tactiles)

	# Ficha del jugador arriba a la izquierda: nombre, barra de sueño y estado
	var ficha := VBoxContainer.new()
	ficha.position = Vector2(28, 18)
	ficha.add_theme_constant_override("separation", 4)
	ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(ficha)
	ficha.add_child(Tema.etiqueta(ModelosPersonajes.DATOS[jugador.skin]["nombre"], 22, true))
	_barra_sueno = ProgressBar.new()
	_barra_sueno.custom_minimum_size = Vector2(300, 26)
	_barra_sueno.max_value = 100.0
	_barra_sueno.show_percentage = false
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(1, 1, 1, 0.3)
	fondo.set_corner_radius_all(13)
	fondo.set_border_width_all(3)
	fondo.border_color = Tema.OSCURO
	_estilo_barra = StyleBoxFlat.new()
	_estilo_barra.bg_color = Color(0.55, 0.85, 1.0)
	_estilo_barra.set_corner_radius_all(13)
	_barra_sueno.add_theme_stylebox_override("background", fondo)
	_barra_sueno.add_theme_stylebox_override("fill", _estilo_barra)
	_barra_sueno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ficha.add_child(_barra_sueno)
	_estado = Tema.etiqueta("Despierto", 18)
	ficha.add_child(_estado)
	_fps = Tema.etiqueta("", 16)
	ficha.add_child(_fps)

	_aviso_fijado = Tema.etiqueta("", 24, true, Tema.AMARILLO)
	_aviso_fijado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso_fijado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso_fijado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_fijado.position.y = 22
	raiz.add_child(_aviso_fijado)

	_consejo = Tema.etiqueta("", 20)
	_consejo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_consejo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_consejo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consejo.position.y = 62
	raiz.add_child(_consejo)


	var ayuda := Tema.etiqueta(_texto_ayuda(), 24)
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ayuda.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.position.y = 150
	raiz.add_child(ayuda)
	var t := create_tween()
	t.tween_interval(5.0)
	t.tween_property(ayuda, "modulate:a", 0.0, 1.0)
	t.tween_callback(ayuda.queue_free)

	_interfaz_extra(raiz)

	_pausa = MenuPausa.new()
	_pausa.texto_reiniciar = _texto_reiniciar()
	raiz.add_child(_pausa)

	_fundido = ColorRect.new()
	_fundido.color = Tema.OSCURO
	_fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_fundido)
	create_tween().tween_property(_fundido, "modulate:a", 0.0, 0.6)


func _texto_ayuda() -> String:
	return "Práctica · el Sparring viene despacio a por ti: ¡duérmelo tú antes!"


func _texto_reiniciar() -> String:
	return "REINICIAR PRÁCTICA"


func _interfaz_extra(_raiz: Control) -> void:
	pass


func abrir_pausa() -> void:
	_pausa.abrir()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") and not get_tree().paused:
		abrir_pausa()
		get_viewport().set_input_as_handled()
	# Con mando: «Triángulo» para despertar cuando eres sonámbulo en práctica
	if jugador.estado == Personaje.Estado.SONAMBULO and evento is InputEventJoypadButton and evento.pressed \
			and (evento as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
		_despertar_jugador()
