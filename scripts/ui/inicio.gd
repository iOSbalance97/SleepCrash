extends Node3D
## Pantalla de inicio con fondo 3D en el dormitorio de La Casa.
## Pantallas: principal, personajes, galería (armas y objetos) y opciones.

# Puntos en metros de diseño de La Casa (se pasan a la casa real con Casa.mapear)
var CENTRO_FILA := Casa.mapear(Vector3(-7.25, 0.0, -5.0))
var PEDESTAL := Casa.mapear(Vector3(-3.5, 0.0, -5.2))

var casa: Casa
var camara: Camera3D
var _fila: Array[Node3D] = []   # todo lo de la escena del vestíbulo (se oculta en otras pantallas)
var _yo: Personaje
var _cojin: Node3D
var _saco_h: HombreDelSaco
var _pillo: Personaje      # el que empuja
var _pobre: Personaje      # al que venden al Hombre del Saco
var _luchador_a: Personaje
var _luchador_b: Personaje
var _tg := 0.0
var _paso_guion := 0
var _t_lucha := 0.0
var _turno_lucha := false
var _aviso: Label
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

	_crear_escena()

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
	Sonido.musica("menu")


# ---------------------------------------------------------------- escena del vestíbulo

func _d(x: float, z: float) -> Vector3:
	return Casa.mapear(Vector3(x, 0, z))


func _muneco(skin: String, pos: Vector3, rot_y: float) -> Personaje:
	var p := Personaje.new()
	p.skin = skin
	p.es_muneco = true
	p.ia = "guion"
	p.mostrar_etiqueta = false
	p.golpes_activos = false
	p.position = pos
	p.rotation.y = rot_y
	add_child(p)
	_fila.append(p)
	return p


func _crear_escena() -> void:
	var lista: Array = ModelosPersonajes.LISTA.duplicate()
	lista.erase(Ajustes.personaje)
	# Tú, sobre un almohadón gordo, a la izquierda
	var c := Constructor.new()
	c.elipsoide(Vector3(0, 0.16, 0), Vector3(0.95, 0.2, 0.8), Color(0.97, 0.94, 0.86), Constructor.Patron.LISO, 26)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		c.esfera(Vector3(cos(a) * 0.9, 0.16, sin(a) * 0.75), 0.11, Color(0.97, 0.94, 0.86), Constructor.Patron.LISO, 10)
	c.esfera(Vector3(0, 0.34, 0), 0.06, Color(0.85, 0.8, 0.95), Constructor.Patron.LISO, 10)
	_cojin = Estilo.instancia(c.malla(), CENTRO_FILA + Vector3(-1.75, 0, -0.9))
	add_child(_cojin)
	_fila.append(_cojin)
	var suelo_cojin := StaticBody3D.new()
	suelo_cojin.collision_layer = Estilo.CAPA_MUNDO
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.8
	cil.height = 0.34
	forma.shape = cil
	forma.position.y = 0.17
	suelo_cojin.add_child(forma)
	_cojin.add_child(suelo_cojin)
	_yo = _muneco(Ajustes.personaje, _cojin.position + Vector3(0, 0.4, 0), PI + 0.35)
	var etiqueta := Label3D.new()
	etiqueta.text = "TÚ (%s)\nNIVEL %d" % [Ajustes.apodo, Ajustes.nivel]
	etiqueta.font = Estilo.fuente_titulo()
	etiqueta.font_size = 64
	etiqueta.outline_size = 18
	etiqueta.modulate = Tema.AMARILLO
	etiqueta.outline_modulate = Tema.OSCURO
	etiqueta.pixel_size = 0.003
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.position = _cojin.position + Vector3(0, 2.55, 0)
	add_child(etiqueta)
	_fila.append(etiqueta)

	# Pelea de almohadas en medio del cuarto: «¡DUÉRMETE TÚ!»
	var centro := _d(-4.6, -7.3)
	_luchador_a = _muneco(lista[0], centro + Vector3(-0.55, 0.1, 0), -PI * 0.5)
	_luchador_b = _muneco(lista[1], centro + Vector3(0.55, 0.1, 0), PI * 0.5)

	# La jugarreta: uno vende al otro al Hombre del Saco
	var q := _d(-6.3, -7.2)
	_pobre = _muneco(lista[2], q + Vector3(0, 0.1, 0.6), PI)
	_pillo = _muneco(lista[3], q + Vector3(-1.3, 0.1, 2.1), 0.0)
	_saco_h = HombreDelSaco.new()
	add_child(_saco_h)
	_saco_h.position = q + Vector3(1.6, 0.05, -1.5)
	_fila.append(_saco_h)

	# Dos que ya duermen en su saco
	for datos in [[lista[4 % lista.size()], _d(-11.8, -4.6), 0.6], [lista[0], _d(-2.6, -8.6), -0.4]]:
		var tmp := Personaje.new()
		tmp.skin = datos[0]
		var saco := tmp._crear_saco()
		tmp.free()
		saco.position = datos[1]
		saco.rotation.y = datos[2]
		add_child(saco)
		_fila.append(saco)
	_tg = 0.0
	_paso_guion = 0


func _bocadillo(quien: Node3D, texto: String, alto := 2.3) -> void:
	Estilo.onomatopeya(self, quien.global_position + Vector3(0, alto, 0), texto, Color.WHITE)


## Bucle de escenas del fondo (unos 14 s).
func _guion(delta: float) -> void:
	_tg += delta
	var q := _d(-6.3, -7.2)
	# El Hombre del Saco pasea por el fondo con su farol, buscando
	if _paso_guion < 2:
		var ida := fmod(_tg, 8.0) < 4.0
		_saco_h.guion_dir = Vector3(-1 if ida else 1, 0, 0) * 0.7
	# La pelea de la cama no para
	_t_lucha -= delta
	if _t_lucha <= 0.0:
		_t_lucha = randf_range(0.55, 0.9)
		_turno_lucha = not _turno_lucha
		var quien := _luchador_a if _turno_lucha else _luchador_b
		var otro := _luchador_b if _turno_lucha else _luchador_a
		quien.mirar_hacia(otro.global_position)
		quien.guion_atacar = true
		if randf() < 0.18:
			_bocadillo(quien, "¡DUÉRMETE TÚ!" if randf() < 0.6 else "¡ZAS!")
		if randf() < 0.25:
			# Brinco en la cama
			otro.velocity.y = 3.5
	match _paso_guion:
		0:
			if _tg > 4.0:
				_paso_guion = 1
				_pillo.guion_dir = (q + Vector3(0, 0, 1.55) - _pillo.global_position).normalized() * 0.35
		1:
			var hasta := q + Vector3(0, 0, 1.55) - _pillo.global_position
			hasta.y = 0.0
			if hasta.length() < 0.25 or _tg > 9.0:
				_pillo.guion_dir = Vector3.ZERO
				_pillo.mirar_hacia(_pobre.global_position)
				_pillo.guion_atacar = true
				_paso_guion = 2
				_tg = 0.0
				# El Hombre del Saco se coloca detrás del pobre
				_saco_h.guion_dir = Vector3.ZERO
				_saco_h.global_position = Vector3(q.x, _saco_h.global_position.y, _saco_h.global_position.z)
				_saco_h.guion_mirar = PI
		2:
			if _tg > 0.32:
				_bocadillo(_pillo, "¡PERDÓN!")
				_pobre.velocity = Vector3(0, 3.0, -6.5)
				_pobre.recibir_sueno(200.0, _pillo)
				_bocadillo(_pobre, "¡EH!", 2.0)
				_paso_guion = 3
				_tg = 0.0
		3:
			if _tg > 0.9:
				_saco_h.agarrar(_pobre)
				_paso_guion = 4
				_tg = 0.0
		4:
			if _tg > 1.2:
				_bocadillo(_pillo, "¡JE, JE!")
				_pillo.guion_dir = Vector3(-0.4, 0, 1).normalized() * 0.95
				_paso_guion = 5
				_tg = 0.0
		5:
			if _tg > 1.6:
				_pillo.guion_dir = Vector3.ZERO
				_pillo.mirar_hacia(camara.global_position)
			if _tg > 6.0:
				_reiniciar_guion()


func _reiniciar_guion() -> void:
	var q := _d(-6.3, -7.2)
	_pobre.revivir(false)
	_pobre.global_position = q + Vector3(0, 0.1, 0.6)
	_pobre.mirar_hacia(q + Vector3(0, 0, 3))
	_pillo.global_position = q + Vector3(-1.3, 0.1, 2.1)
	_pillo.guion_dir = Vector3.ZERO
	_saco_h.guion_mirar = INF
	Estilo.plumas(self, _pobre.global_position + Vector3(0, 1, 0))
	_paso_guion = 0
	_tg = 0.0


func _plano_principal() -> Transform3D:
	var desde := CENTRO_FILA + Vector3(0.0, 1.95, 3.6)
	return Transform3D().looking_at(CENTRO_FILA + Vector3(0, 1.25, -1.5) - desde, Vector3.UP).translated(desde)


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
		_guion(delta)
		# Tú saludas de vez en cuando con la almohada
		_t_golpe -= delta
		if _t_golpe <= 0.0:
			_t_golpe = randf_range(2.5, 4.5)
			_yo.guion_atacar = true
		_yo._orientacion = lerp_angle(_yo._orientacion, PI + 0.35 + sin(_t * 0.6) * 0.2, 1.0 - exp(-3.0 * delta))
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


var _modo := "partida"
var _texto_modo: Label
var _detalle_modo: Label


static func _panel_azul(color := Color(0.27, 0.45, 0.82), radio := 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radio)
	sb.set_border_width_all(4)
	sb.border_color = Tema.OSCURO
	sb.shadow_color = Color(Tema.OSCURO, 0.85)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _barra(fraccion: float, ancho: float, alto: float, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(ancho, alto)
	b.max_value = 1.0
	b.value = fraccion
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.08, 0.1, 0.25, 0.85)
	fondo.set_corner_radius_all(int(alto * 0.5))
	fondo.set_border_width_all(2)
	fondo.border_color = Tema.OSCURO
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = color
	lleno.set_corner_radius_all(int(alto * 0.5))
	b.add_theme_stylebox_override("background", fondo)
	b.add_theme_stylebox_override("fill", lleno)
	return b


## Botón de bloque: icono grande arriba y texto debajo (columna izquierda, amigos...).
func _boton_bloque(icono: String, texto: String, tam: Vector2, accion: Callable, color := Color(0.27, 0.5, 0.88)) -> Button:
	var b := Button.new()
	b.custom_minimum_size = tam
	for estado in ["normal", "hover", "pressed", "focus"]:
		var sb := _panel_azul(color.lightened(0.12) if estado == "hover" else color.darkened(0.1) if estado == "pressed" else color)
		if estado == "focus":
			sb.border_color = Tema.AMARILLO
		b.add_theme_stylebox_override(estado, sb)
	b.pressed.connect(accion)
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 2)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caja)
	var ic := Icono.crear(icono, minf(tam.y * 0.5, 52.0))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(ic)
	var l := Tema.etiqueta(texto, 15, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(l)
	return b


## Icono pequeño con texto debajo, sin caja (arriba a la derecha).
func _boton_icono(icono: String, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(92, 74)
	for estado in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.12 if estado == "hover" else 0.0)
		sb.set_corner_radius_all(14)
		if estado == "focus":
			sb.set_border_width_all(3)
			sb.border_color = Tema.AMARILLO
		b.add_theme_stylebox_override(estado, sb)
	b.pressed.connect(accion)
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 0)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(caja)
	var ic := Icono.crear(icono, 44.0)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(ic)
	var l := Tema.etiqueta(texto, 14, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(l)
	return b


func _moneda(icono: String, titulo: String, valor: String, con_mas: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Tema.etiqueta(titulo, 13, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 0)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(fila)
	fila.add_child(Icono.crear(icono, 40.0))
	var pastilla := PanelContainer.new()
	pastilla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _panel_azul(Color(0.1, 0.14, 0.32, 0.85), 14)
	sb.shadow_size = 0
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pastilla.add_theme_stylebox_override("panel", sb)
	pastilla.custom_minimum_size = Vector2(118, 0)
	fila.add_child(pastilla)
	var v := Tema.etiqueta(valor, 20, true)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pastilla.add_child(v)
	if con_mas:
		var mas := Button.new()
		mas.flat = true
		mas.custom_minimum_size = Vector2(34, 34)
		mas.add_child(Icono.crear("mas", 34.0))
		mas.pressed.connect(_proximamente.bind("La tienda"))
		fila.add_child(mas)
	return col


func _pantalla_principal() -> Control:
	var p := _base()

	# --- Perfil (arriba a la izquierda)
	var perfil := PanelContainer.new()
	perfil.add_theme_stylebox_override("panel", _panel_azul())
	perfil.position = Vector2(18, 14)
	perfil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(perfil)
	var fila_perfil := HBoxContainer.new()
	fila_perfil.add_theme_constant_override("separation", 10)
	fila_perfil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perfil.add_child(fila_perfil)
	var avatar := TextureRect.new()
	avatar.texture = load("res://icono.png")
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.custom_minimum_size = Vector2(62, 62)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_perfil.add_child(avatar)
	var datos := VBoxContainer.new()
	datos.add_theme_constant_override("separation", 4)
	datos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_perfil.add_child(datos)
	datos.add_child(Tema.etiqueta(Ajustes.apodo.to_upper(), 22, true))
	var fila_nivel := HBoxContainer.new()
	fila_nivel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	datos.add_child(fila_nivel)
	fila_nivel.add_child(Tema.etiqueta("★%d" % Ajustes.nivel, 16, true, Tema.AMARILLO))
	fila_nivel.add_child(_barra(Ajustes.fraccion_nivel(), 150, 16, Tema.AMARILLO))

	# --- Monedas (arriba en el centro)
	var monedas := HBoxContainer.new()
	monedas.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	monedas.grow_horizontal = Control.GROW_DIRECTION_BOTH
	monedas.position.y = 10
	monedas.add_theme_constant_override("separation", 20)
	p.add_child(monedas)
	monedas.add_child(_moneda("almohada", "ALMOHADAS", str(Ajustes.almohadas), true))
	monedas.add_child(_moneda("gema", "GEMAS SUEÑO", str(Ajustes.gemas), true))
	monedas.add_child(_moneda("cafe", "ENERGÍA / CAFÉ", "10/10", false))

	# --- Ajustes, mensajes, clasificación (arriba a la derecha)
	var iconos := HBoxContainer.new()
	iconos.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	iconos.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	iconos.position = Vector2(-16, 8)
	iconos.add_theme_constant_override("separation", 2)
	p.add_child(iconos)
	iconos.add_child(_boton_icono("engranaje", "Ajustes", _mostrar.bind("opciones")))
	iconos.add_child(_boton_icono("carta", "Mensajes", _proximamente.bind("Los mensajes")))
	iconos.add_child(_boton_icono("trofeo", "Clasificación", _proximamente.bind("La clasificación")))

	# --- Columna izquierda
	var izq := VBoxContainer.new()
	izq.position = Vector2(22, 116)
	izq.add_theme_constant_override("separation", 14)
	p.add_child(izq)
	izq.add_child(_boton_bloque("regalo", "TIENDA", Vector2(178, 108), _proximamente.bind("La tienda")))
	var pijamas := _boton_bloque("percha", "PIJAMAS / SKINS", Vector2(178, 108), _mostrar.bind("personajes"))
	izq.add_child(pijamas)
	izq.add_child(_boton_bloque("armas", "ARMAS Y TRAMPAS", Vector2(178, 108), _mostrar.bind("galeria")))

	# --- Pase de sueño (abajo a la izquierda)
	var pase := Button.new()
	pase.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	pase.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pase.position = Vector2(22, -96)
	pase.custom_minimum_size = Vector2(270, 78)
	pase.size = pase.custom_minimum_size
	for estado in ["normal", "hover", "pressed", "focus"]:
		var sb := _panel_azul(Color(0.62, 0.42, 0.95) if estado != "hover" else Color(0.7, 0.5, 1.0))
		if estado == "focus":
			sb.border_color = Tema.AMARILLO
		pase.add_theme_stylebox_override(estado, sb)
	pase.pressed.connect(_proximamente.bind("El Pase de Sueño"))
	var fp := HBoxContainer.new()
	fp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fp.add_theme_constant_override("separation", 8)
	fp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pase.add_child(fp)
	var icl := Icono.crear("luna", 56.0)
	icl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fp.add_child(icl)
	var cp := VBoxContainer.new()
	cp.alignment = BoxContainer.ALIGNMENT_CENTER
	cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fp.add_child(cp)
	cp.add_child(Tema.etiqueta("PASE DE SUEÑO", 18, true))
	cp.add_child(_barra(0.35, 170, 14, Tema.AMARILLO))
	p.add_child(pase)

	# --- Columna derecha: amigos y misiones
	var der := VBoxContainer.new()
	der.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	der.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	der.position = Vector2(-22, 116)
	der.add_theme_constant_override("separation", 14)
	p.add_child(der)
	der.add_child(_boton_bloque("amigos", "AMIGOS (0/15)", Vector2(200, 96), _proximamente.bind("Jugar con amigos")))
	var misiones := PanelContainer.new()
	misiones.add_theme_stylebox_override("panel", _panel_azul())
	misiones.mouse_filter = Control.MOUSE_FILTER_IGNORE
	der.add_child(misiones)
	var cm := VBoxContainer.new()
	cm.add_theme_constant_override("separation", 4)
	cm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	misiones.add_child(cm)
	cm.add_child(Tema.etiqueta("MISIONES DIARIAS", 16, true, Tema.AMARILLO))
	for m in Ajustes.MISIONES:
		var hecho := mini(Ajustes.progreso_mision(m["id"]), m["meta"])
		cm.add_child(Tema.etiqueta("%s  %d/%d" % [m["texto"], hecho, m["meta"]], 14, true))
		cm.add_child(_barra(float(hecho) / m["meta"], 176, 12, Color(0.45, 0.85, 0.5)))

	# --- Tarjeta del modo de juego (abajo en el centro)
	var tarjeta := PanelContainer.new()
	tarjeta.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tarjeta.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tarjeta.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tarjeta.position += Vector2(-40, -16)
	tarjeta.add_theme_stylebox_override("panel", _panel_azul(Color(0.16, 0.2, 0.45)))
	p.add_child(tarjeta)
	var ft := HBoxContainer.new()
	ft.add_theme_constant_override("separation", 12)
	tarjeta.add_child(ft)
	var ct := VBoxContainer.new()
	ct.add_theme_constant_override("separation", 0)
	ct.custom_minimum_size = Vector2(250, 0)
	ft.add_child(ct)
	ct.add_child(Tema.etiqueta("MODO DE JUEGO:", 13, true, Tema.AMARILLO))
	_texto_modo = Tema.etiqueta("", 20, true)
	_texto_modo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ct.add_child(_texto_modo)
	_detalle_modo = Tema.etiqueta("", 13, true)
	ct.add_child(_detalle_modo)
	var cambiar := Tema.boton("CAMBIAR\nMODO", Color(0.45, 0.66, 1.0), 15)
	cambiar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cambiar.pressed.connect(_cambiar_modo)
	ft.add_child(cambiar)
	_actualizar_modo()

	# --- ¡JUGAR! (abajo a la derecha) y grupo
	var jugar := Button.new()
	jugar.name = "Jugar"
	jugar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	jugar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	jugar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	jugar.custom_minimum_size = Vector2(250, 104)
	jugar.size = jugar.custom_minimum_size
	jugar.position = Vector2(-128 - 250, -132)
	for estado in ["normal", "hover", "pressed", "focus"]:
		var sb := _panel_azul(Tema.AMARILLO if estado != "pressed" else Tema.AMARILLO.darkened(0.1), 34)
		sb.set_border_width_all(5)
		sb.shadow_offset = Vector2(0, 8 if estado != "pressed" else 3)
		if estado == "focus":
			sb.border_color = Color(1.0, 0.55, 0.2)
		jugar.add_theme_stylebox_override(estado, sb)
	jugar.pressed.connect(_jugar)
	var fj := HBoxContainer.new()
	fj.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fj.alignment = BoxContainer.ALIGNMENT_CENTER
	fj.add_theme_constant_override("separation", 10)
	fj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jugar.add_child(fj)
	var icj := Icono.crear("jugar", 54.0)
	icj.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fj.add_child(icj)
	var tj := Tema.etiqueta("¡JUGAR!", 36, true, Color.WHITE)
	tj.add_theme_constant_override("outline_size", 14)
	fj.add_child(tj)
	p.add_child(jugar)
	var latido := jugar.create_tween().set_loops()
	latido.tween_property(jugar, "scale", Vector2(1.04, 1.04), 0.6).set_trans(Tween.TRANS_SINE)
	latido.tween_property(jugar, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	jugar.pivot_offset = jugar.custom_minimum_size * 0.5
	var cola := Tema.etiqueta("CONTRA BOTS · EL ONLINE LLEGARÁ", 13, true)
	cola.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cola.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cola.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cola.position = Vector2(-128 - 250 + 10, -22)
	p.add_child(cola)
	var grupo := _boton_bloque("amigos", "GRUPO (+)", Vector2(96, 96), _proximamente.bind("Jugar en grupo"))
	grupo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	grupo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grupo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	grupo.position = Vector2(-22 - 96, -128)
	grupo.size = grupo.custom_minimum_size
	p.add_child(grupo)

	var version := Tema.etiqueta("v%s" % ProjectSettings.get_setting("application/config/version"), 12)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.position = Vector2(300, -20)
	p.add_child(version)

	_aviso = Tema.etiqueta("", 30, true, Tema.AMARILLO)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.modulate.a = 0.0
	p.add_child(_aviso)
	return p


func _actualizar_modo() -> void:
	if _modo == "practica":
		_texto_modo.text = "PRÁCTICA LIBRE"
		_detalle_modo.text = "Un sparring lento y muñecos para probar"
	else:
		_texto_modo.text = "¡SOBREVIVE AL HOMBRE DEL SACO!"
		_detalle_modo.text = "RONDAS: 3 + FINAL · 10 JUGADORES"


func _cambiar_modo() -> void:
	_modo = "practica" if _modo == "partida" else "partida"
	_actualizar_modo()


func _proximamente(que: String) -> void:
	Sonido.efecto("boton")
	_aviso.text = "%s… ¡Próximamente!" % que
	var t := create_tween()
	_aviso.modulate.a = 1.0
	t.tween_interval(1.4)
	t.tween_property(_aviso, "modulate:a", 0.0, 0.4)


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
	Sonido.efecto("boton")
	var fundido := _ui.get_node("Fundido") as ColorRect
	var t := create_tween()
	t.tween_property(fundido, "modulate:a", 1.0, 0.4)
	var escena := "res://scenes/practica.tscn" if _modo == "practica" else "res://scenes/juego.tscn"
	t.tween_callback(func(): get_tree().change_scene_to_file(escena))
