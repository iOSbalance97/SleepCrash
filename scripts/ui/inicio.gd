extends Node3D
## Pantalla de inicio con fondo 3D en el dormitorio de La Casa.
## Pantallas: principal, personajes, galería (armas y objetos) y opciones.

# Puntos en metros de diseño de La Casa (se pasan a la casa real con Casa.mapear)
var CENTRO_FILA := Casa.mapear(Vector3(-7.25, 0.0, -5.0))
var PEDESTAL := Casa.mapear(Vector3(-3.5, 0.0, -5.2))

var casa: Casa
var camara: Camera3D
var _fila: Array[Personaje] = []
var _vista: Personaje
var _objeto_vista: MeshInstance3D
var _pedestal: MeshInstance3D

var _ui: Control
var _pantallas := {}
var _actual := ""
var _cam_destino := Transform3D()
var _t := 0.0
var _t_golpe := 2.0

# Personajes
var _indice_personaje := 0
var _nombre_personaje: Label
var _desc_personaje: Label
var _boton_elegir: Button

# Galería
var _lista_galeria: Array = []
var _indice_galeria := 0
var _pestana := "armas"
var _nombre_objeto: Label
var _tipo_objeto: Label
var _detalle_objeto: Label
var _boton_armas: Button
var _boton_objetos: Button


func _ready() -> void:
	Controles.configurar()
	casa = Casa.new()
	add_child(casa)

	# Los seis personajes en fila sobre la alfombra del dormitorio
	var n := ModelosPersonajes.LISTA.size()
	for i in n:
		var p := Personaje.new()
		p.skin = ModelosPersonajes.LISTA[i]
		p.es_muneco = true
		p.mostrar_etiqueta = false
		p.golpes_activos = false
		p.position = CENTRO_FILA + Vector3((i - (n - 1) * 0.5) * 1.05, 0.1, absf(i - (n - 1) * 0.5) * -0.12)
		p.rotation.y = PI + (i - (n - 1) * 0.5) * 0.1
		add_child(p)
		_fila.append(p)

	# Pedestal para enseñar personajes y objetos de cerca
	var c := Constructor.new()
	c.cilindro(Vector3(0, 0.12, 0), 0.75, 0.24, Color(1.0, 0.82, 0.3), Constructor.Patron.LISO, 0.06, 32)
	c.cilindro(Vector3(0, 0.25, 0), 0.6, 0.04, Color(1.0, 0.92, 0.6), Constructor.Patron.LISO, 0.015, 32)
	_pedestal = Estilo.instancia(c.malla(), PEDESTAL)
	_pedestal.visible = false
	add_child(_pedestal)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Estilo.CAPA_MUNDO
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.75
	cil.height = 0.27
	forma.shape = cil
	forma.position.y = 0.135
	forma.disabled = true
	forma.name = "Forma"
	cuerpo.add_child(forma)
	_pedestal.add_child(cuerpo)

	camara = Camera3D.new()
	camara.fov = 62.0
	add_child(camara)
	camara.current = true
	_cam_destino = _plano_principal()
	camara.global_transform = _cam_destino

	_crear_ui()
	_mostrar("principal")


func _plano_principal() -> Transform3D:
	var desde := CENTRO_FILA + Vector3(0.0, 2.0, 3.25)
	return Transform3D().looking_at(CENTRO_FILA + Vector3(0, 1.3, 0) - desde, Vector3.UP).translated(desde)


func _plano_pedestal() -> Transform3D:
	var desde := PEDESTAL + Vector3(1.1, 1.45, 2.85)
	return Transform3D().looking_at(PEDESTAL + Vector3(1.1, 1.0, 0) - desde, Vector3.UP).translated(desde)


func _process(delta: float) -> void:
	_t += delta
	# Cámara suave con un leve balanceo
	var objetivo := _cam_destino
	objetivo.origin += Vector3(sin(_t * 0.35) * 0.08, sin(_t * 0.5) * 0.04, 0)
	camara.global_transform = camara.global_transform.interpolate_with(objetivo, 1.0 - exp(-4.0 * delta))

	if _actual == "principal":
		# De vez en cuando alguno da un almohadazo al aire
		_t_golpe -= delta
		if _t_golpe <= 0.0:
			_t_golpe = randf_range(0.8, 2.0)
			_fila.pick_random().atacar()
	if _vista:
		# Se balancea mirando a la cámara para que se le vea bien la cara
		_vista._orientacion = PI + 0.35 + sin(_t * 0.7) * 0.75
	if _objeto_vista:
		_objeto_vista.rotation.y += delta * 0.8


func _unhandled_input(evento: InputEvent) -> void:
	if _actual == "personajes":
		if evento.is_action_pressed("ui_left") or evento.is_action_pressed("mover_izq"):
			_cambiar_personaje(-1)
		elif evento.is_action_pressed("ui_right") or evento.is_action_pressed("mover_der"):
			_cambiar_personaje(1)
	elif _actual == "galeria":
		if evento.is_action_pressed("ui_left") or evento.is_action_pressed("mover_izq"):
			_cambiar_objeto(-1)
		elif evento.is_action_pressed("ui_right") or evento.is_action_pressed("mover_der"):
			_cambiar_objeto(1)
	if _actual != "principal" and evento.is_action_pressed("ui_cancel"):
		_volver()


# ---------------------------------------------------------------- interfaz

func _crear_ui() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.theme = Tema.crear()
	capa.add_child(_ui)
	_pantallas["principal"] = _pantalla_principal()
	_pantallas["personajes"] = _pantalla_personajes()
	_pantallas["galeria"] = _pantalla_galeria()
	_pantallas["opciones"] = _pantalla_opciones()
	for p in _pantallas.values():
		_ui.add_child(p)

	var fundido := ColorRect.new()
	fundido.name = "Fundido"
	fundido.color = Tema.OSCURO
	fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(fundido)
	create_tween().tween_property(fundido, "modulate:a", 0.0, 0.8)


func _base() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _margen(control: Control, izq: float, arr: float, der: float, aba: float) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", int(izq))
	m.add_theme_constant_override("margin_top", int(arr))
	m.add_theme_constant_override("margin_right", int(der))
	m.add_theme_constant_override("margin_bottom", int(aba))
	m.add_child(control)
	return m


func _logo() -> Control:
	var caja := Control.new()
	caja.custom_minimum_size = Vector2(640, 170)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sombra := Tema.etiqueta("SLEEPCRASH", 112, true, Tema.OSCURO)
	sombra.position = Vector2(8, 12)
	caja.add_child(sombra)
	var titulo := Tema.etiqueta("SLEEPCRASH", 112, true, Tema.AMARILLO)
	titulo.add_theme_constant_override("outline_size", 26)
	caja.add_child(titulo)
	var zzz := Tema.etiqueta("Zzz", 54, true, Tema.BLANCO)
	zzz.position = Vector2(700, -12)
	zzz.rotation = -0.25
	caja.add_child(zzz)
	var lema := Tema.etiqueta("¡El último que quede despierto gana!", 26)
	lema.position = Vector2(14, 140)
	caja.add_child(lema)
	# El logo respira y las Z suben y bajan
	var t := caja.create_tween().set_loops()
	t.tween_property(zzz, "position:y", -26.0, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(zzz, "position:y", -12.0, 1.2).set_trans(Tween.TRANS_SINE)
	return caja


func _pantalla_principal() -> Control:
	var p := _base()
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	p.add_child(_margen(col, 70, 40, 70, 40))
	var arriba := CenterContainer.new()
	arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arriba.add_child(_logo())
	col.add_child(arriba)
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hueco)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 22)
	col.add_child(fila)
	var jugar := Tema.boton("JUGAR", Tema.AMARILLO, 40)
	jugar.custom_minimum_size = Vector2(250, 0)
	jugar.name = "Jugar"
	jugar.pressed.connect(_jugar)
	fila.add_child(jugar)
	for datos in [["PERSONAJES", "personajes"], ["GALERÍA", "galeria"], ["OPCIONES", "opciones"]]:
		var b := Tema.boton(datos[0], Tema.BLANCO, 28)
		b.pressed.connect(_mostrar.bind(datos[1]))
		fila.add_child(b)
	var version := Tema.etiqueta("v%s · versión de prueba" % ProjectSettings.get_setting("application/config/version"), 16)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.position -= Vector2(24, 10)
	p.add_child(version)
	return p


func _cabecera(texto: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 24)
	var volver := Tema.boton("< VOLVER", Tema.BLANCO, 24)
	volver.pressed.connect(_volver)
	fila.add_child(volver)
	fila.add_child(Tema.etiqueta(texto, 52, true))
	return fila


func _flechas(accion: Callable) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	var izq := Tema.boton("<", Tema.AZUL, 30)
	izq.pressed.connect(accion.bind(-1))
	var der := Tema.boton(">", Tema.AZUL, 30)
	der.pressed.connect(accion.bind(1))
	fila.add_child(izq)
	fila.add_child(der)
	return fila


func _pantalla_personajes() -> Control:
	var p := _base()
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_margen(col, 60, 34, 60, 40))
	col.add_child(_cabecera("PERSONAJES"))
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hueco)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(fila)
	var espacio := Control.new()
	espacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espacio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(espacio)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(470, 0)
	fila.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	panel.add_child(caja)
	_nombre_personaje = Tema.etiqueta("", 36, true, Tema.AMARILLO)
	caja.add_child(_nombre_personaje)
	_desc_personaje = Tema.etiqueta("", 20)
	_desc_personaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_personaje.custom_minimum_size = Vector2(400, 90)
	caja.add_child(_desc_personaje)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 18)
	botones.add_child(_flechas(_cambiar_personaje))
	_boton_elegir = Tema.boton("ELEGIR", Tema.AMARILLO, 28)
	_boton_elegir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton_elegir.pressed.connect(_elegir_personaje)
	botones.add_child(_boton_elegir)
	caja.add_child(botones)
	return p


func _pantalla_galeria() -> Control:
	var p := _base()
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_margen(col, 60, 34, 60, 40))
	var cab := _cabecera("GALERÍA")
	_boton_armas = Tema.boton("ARMAS", Tema.AMARILLO, 22)
	_boton_armas.pressed.connect(_pestana_galeria.bind("armas"))
	_boton_objetos = Tema.boton("OBJETOS", Tema.BLANCO, 22)
	_boton_objetos.pressed.connect(_pestana_galeria.bind("objetos"))
	cab.add_child(_boton_armas)
	cab.add_child(_boton_objetos)
	col.add_child(cab)
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hueco)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(fila)
	var espacio := Control.new()
	espacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espacio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(espacio)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(470, 0)
	fila.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	panel.add_child(caja)
	_tipo_objeto = Tema.etiqueta("", 18, false, Color(0.8, 0.85, 1.0))
	caja.add_child(_tipo_objeto)
	_nombre_objeto = Tema.etiqueta("", 34, true, Tema.AMARILLO)
	caja.add_child(_nombre_objeto)
	_detalle_objeto = Tema.etiqueta("", 21)
	_detalle_objeto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detalle_objeto.custom_minimum_size = Vector2(400, 60)
	caja.add_child(_detalle_objeto)
	caja.add_child(_flechas(_cambiar_objeto))
	return p


func _pantalla_opciones() -> Control:
	var p := _base()
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 22)
	p.add_child(_margen(col, 60, 34, 60, 40))
	col.add_child(_cabecera("OPCIONES"))
	var centro := CenterContainer.new()
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(centro)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 0)
	centro.add_child(panel)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 30)
	rejilla.add_theme_constant_override("v_separation", 20)
	panel.add_child(rejilla)

	rejilla.add_child(Tema.etiqueta("Sensibilidad de cámara", 22))
	rejilla.add_child(_deslizador(0.4, 2.5, Ajustes.sensibilidad, func(v): Ajustes.sensibilidad = v))
	rejilla.add_child(Tema.etiqueta("Tamaño de los botones", 22))
	rejilla.add_child(_deslizador(0.7, 1.4, Ajustes.tamano_botones, func(v): Ajustes.tamano_botones = v))
	rejilla.add_child(Tema.etiqueta("Invertir cámara vertical", 22))
	rejilla.add_child(_casilla(Ajustes.invertir_y, func(v): Ajustes.invertir_y = v))
	rejilla.add_child(Tema.etiqueta("Mostrar FPS", 22))
	rejilla.add_child(_casilla(Ajustes.mostrar_fps, func(v): Ajustes.mostrar_fps = v))
	return p


func _deslizador(minimo: float, maximo: float, valor: float, al_cambiar: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = 0.05
	s.value = valor
	s.custom_minimum_size = Vector2(260, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(al_cambiar)
	return s


func _casilla(valor: bool, al_cambiar: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.button_pressed = valor
	c.toggled.connect(al_cambiar)
	return c


# ---------------------------------------------------------------- navegación

func _mostrar(nombre: String) -> void:
	if _actual == "opciones":
		Ajustes.guardar()
	_actual = nombre
	for k in _pantallas:
		(_pantallas[k] as Control).visible = k == nombre
	var en_pedestal := nombre in ["personajes", "galeria"]
	for p in _fila:
		p.visible = not en_pedestal
	_pedestal.visible = en_pedestal
	(_pedestal.find_child("Forma", true, false) as CollisionShape3D).set_deferred("disabled", not en_pedestal)
	_cam_destino = _plano_pedestal() if en_pedestal else _plano_principal()
	_quitar_vista()
	match nombre:
		"principal":
			(_pantallas["principal"].find_child("Jugar", true, false) as Button).grab_focus()
		"personajes":
			_indice_personaje = maxi(ModelosPersonajes.LISTA.find(Ajustes.personaje), 0)
			_cambiar_personaje(0)
			_boton_elegir.grab_focus()
		"galeria":
			_pestana_galeria("armas")
		"opciones":
			var primero: Array = _pantallas["opciones"].find_children("*", "HSlider", true, false)
			if primero.size() > 0:
				(primero[0] as Control).grab_focus()


func _volver() -> void:
	_mostrar("principal")


func _quitar_vista() -> void:
	if _vista:
		_vista.queue_free()
		_vista = null
	if _objeto_vista:
		_objeto_vista.queue_free()
		_objeto_vista = null


func _cambiar_personaje(paso: int) -> void:
	var lista := ModelosPersonajes.LISTA
	_indice_personaje = wrapi(_indice_personaje + paso, 0, lista.size())
	var id: String = lista[_indice_personaje]
	_quitar_vista()
	_vista = Personaje.new()
	_vista.skin = id
	_vista.es_muneco = true
	_vista.mostrar_etiqueta = false
	_vista.golpes_activos = false
	_vista.position = PEDESTAL + Vector3(0, 0.3, 0)
	_vista.rotation.y = PI - 0.4
	add_child(_vista)
	var d: Dictionary = ModelosPersonajes.DATOS[id]
	_nombre_personaje.text = d["nombre"]
	_desc_personaje.text = d["descripcion"]
	var elegido := id == Ajustes.personaje
	_boton_elegir.text = "ELEGIDO" if elegido else "ELEGIR"
	_boton_elegir.disabled = false


func _elegir_personaje() -> void:
	Ajustes.personaje = ModelosPersonajes.LISTA[_indice_personaje]
	Ajustes.guardar()
	_boton_elegir.text = "ELEGIDO"
	if _vista:
		_vista.atacar()


func _pestana_galeria(pestana: String) -> void:
	_pestana = pestana
	_lista_galeria = ModelosObjetos.ARMAS if pestana == "armas" else ModelosObjetos.OBJETOS
	_indice_galeria = 0
	_boton_armas.add_theme_stylebox_override("normal", Tema.caja(Tema.AMARILLO if pestana == "armas" else Tema.BLANCO, 0))
	_boton_objetos.add_theme_stylebox_override("normal", Tema.caja(Tema.AMARILLO if pestana == "objetos" else Tema.BLANCO, 0))
	_cambiar_objeto(0)
	(_boton_armas if pestana == "armas" else _boton_objetos).grab_focus()


func _cambiar_objeto(paso: int) -> void:
	_indice_galeria = wrapi(_indice_galeria + paso, 0, _lista_galeria.size())
	var id: String = _lista_galeria[_indice_galeria]
	_quitar_vista()
	_objeto_vista = MeshInstance3D.new()
	_objeto_vista.mesh = ModelosObjetos.malla(id)
	# Que todos se vean de un tamaño parecido sobre el pedestal
	var caja := _objeto_vista.mesh.get_aabb()
	var mayor := maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	var escala := clampf(0.95 / maxf(mayor, 0.01), 0.6, 4.0)
	_objeto_vista.scale = Vector3.ONE * escala
	_objeto_vista.position = PEDESTAL + Vector3(0, 0.3 - caja.position.y * escala + 0.15, 0)
	add_child(_objeto_vista)
	var d: Dictionary = ModelosObjetos.DATOS[id]
	_nombre_objeto.text = d["nombre"]
	_tipo_objeto.text = "%s · %d de %d" % [d["tipo"], _indice_galeria + 1, _lista_galeria.size()]
	_detalle_objeto.text = d["detalle"]


func _jugar() -> void:
	var fundido := _ui.get_node("Fundido") as ColorRect
	var t := create_tween()
	t.tween_property(fundido, "modulate:a", 1.0, 0.4)
	t.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/partida.tscn"))
