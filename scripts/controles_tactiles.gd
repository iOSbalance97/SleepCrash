class_name ControlesTactiles
extends Control
## Joystick y botones táctiles dibujados a mano. Cada dedo se sigue por su índice:
## - Mitad izquierda: joystick que aparece donde pones el pulgar.
## - Botones a la derecha: Atacar, Saltar, Esquivar y Fijar.
## - Resto de la mitad derecha: girar la cámara.
## Se ocultan solos cuando se usa un mando y vuelven al tocar la pantalla.

const RADIO_JOY := 105.0
## Si el dedo se aleja más de esto, la base lo sigue (no hace falta llegar al borde de la pantalla)
const ARRASTRE_JOY := 1.6
const RADIO_MANDO_JOY := 42.0

var camara: CamaraTercera
var al_fijar: Callable
var al_pausar: Callable
var al_despertar: Callable
## "normal", "grogui", "dormido" o "sonambulo": cambia qué botones se ven
var modo := "normal":
	set(valor):
		if valor != modo:
			modo = valor
			# Suelta los botones (no el joystick: puedes seguir andando)
			for indice in _dedos.keys():
				if _dedos[indice]["rol"] != &"joy" and _dedos[indice]["rol"] != &"camara":
					_levantar(indice)
			if modo == "dormido":
				_soltar_todo()
		queue_redraw()
## Fracción cargada del ronquido (0 a 1) para dibujar su recarga
## Texto del botón AGARRAR según el momento: AGARRAR, ¡LANZAR!, ESCONDERSE, SALIR
var texto_agarrar := "AGARRAR":
	set(valor):
		if valor != texto_agarrar:
			texto_agarrar = valor
			queue_redraw()
var recarga_buu := 1.0:
	set(valor):
		if absf(valor - recarga_buu) > 0.01:
			recarga_buu = valor
			queue_redraw()
var recarga := 1.0:
	set(valor):
		if absf(valor - recarga) > 0.01:
			recarga = valor
			queue_redraw()

var _dedos: Dictionary = {}          # índice -> {rol, inicio, pos}
var _joy_centro := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _joy_activo := false
var _botones: Array = []             # [{accion, texto, centro, radio, color}]
var _pulsados: Dictionary = {}       # accion -> true
var _margen_izq := 0.0
var _margen_der := 0.0
var _fuente: Font
var _es_movil := false


func _ready() -> void:
	_es_movil = OS.has_feature("mobile")
	# En el móvil no queremos que el ratón emulado genere toques extra
	if _es_movil:
		Input.emulate_touch_from_mouse = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = Estilo.fuente_titulo()
	resized.connect(_colocar)
	_colocar()


func _colocar() -> void:
	# Respetar la isla dinámica y las esquinas del iPhone en horizontal
	var ventana := Vector2(DisplayServer.window_get_size())
	var segura := DisplayServer.get_display_safe_area()
	if ventana.x > 0.0 and segura.size.x > 0:
		var escala := size.x / ventana.x
		var izq := float(segura.position.x) * escala
		var der := (ventana.x - float(segura.end.x)) * escala
		var m := maxf(izq, der)
		_margen_izq = m
		_margen_der = m
	var s := size
	var e := Ajustes.tamano_botones
	var x0 := s.x - _margen_der
	_botones = [
		{"accion": &"atacar", "texto": "ATACAR", "centro": Vector2(x0 - 130 * e, s.y - 140 * e), "radio": 78.0 * e, "color": Color(1.0, 0.55, 0.35)},
		{"accion": &"saltar", "texto": "SALTAR", "centro": Vector2(x0 - 285 * e, s.y - 85 * e), "radio": 54.0 * e, "color": Color(0.45, 0.8, 1.0)},
		{"accion": &"esquivar", "texto": "ESQUIVAR", "centro": Vector2(x0 - 95 * e, s.y - 320 * e), "radio": 54.0 * e, "color": Color(0.6, 0.95, 0.55)},
		{"accion": &"agarrar", "texto": "AGARRAR", "centro": Vector2(x0 - 255 * e, s.y - 255 * e), "radio": 54.0 * e, "color": Color(1.0, 0.85, 0.35)},
		{"accion": &"pausa", "texto": "II", "centro": Vector2(x0 - 50, 50), "radio": 34.0, "color": Color(0.85, 0.85, 0.95)},
		{"accion": &"despertar", "texto": "DESPERTAR", "centro": Vector2(s.x * 0.5, 130), "radio": 58.0, "color": Color(1.0, 0.82, 0.3)},
	]
	queue_redraw()


func _input(evento: InputEvent) -> void:
	if evento is InputEventJoypadButton or (evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.5):
		if visible:
			visible = false
			_soltar_todo()
		return

	# Los toques "emulados" (del ratón) no cuentan en el móvil: evitan dedos fantasma
	if (evento is InputEventScreenTouch or evento is InputEventScreenDrag) \
			and evento.device == InputEvent.DEVICE_ID_EMULATION and _es_movil:
		return

	if evento is InputEventScreenTouch:
		visible = true
		var t := evento as InputEventScreenTouch
		if t.pressed:
			_tocar(t.index, t.position)
		else:
			_levantar(t.index)
		get_viewport().set_input_as_handled()
	elif evento is InputEventScreenDrag:
		var d := evento as InputEventScreenDrag
		_arrastrar(d.index, d.position, d.relative)
		get_viewport().set_input_as_handled()


func _visible(b: Dictionary) -> bool:
	match b["accion"]:
		&"pausa":
			return true
		&"despertar":
			return modo == "sonambulo" and al_despertar.is_valid()
		&"atacar":
			return modo != "dormido"
		&"saltar":
			return modo == "normal" or modo == "sonambulo"
		_:
			return modo == "normal"


func _texto(b: Dictionary) -> String:
	if b["accion"] == &"atacar":
		match modo:
			"grogui": return "¡DESPIERTA!"
			"sonambulo": return "RONCAR"
	if b["accion"] == &"saltar" and modo == "sonambulo":
		return "¡BUU!"
	if b["accion"] == &"agarrar":
		return texto_agarrar
	return b["texto"]


func _tocar(indice: int, pos: Vector2) -> void:
	# Si este dedo ya estaba registrado, su levantamiento se perdió: lo soltamos primero
	if _dedos.has(indice):
		_levantar(indice)
	for b in _botones:
		if not _visible(b):
			continue
		if pos.distance_to(b["centro"]) <= b["radio"] * 1.15:
			_dedos[indice] = {"rol": b["accion"]}
			_pulsados[b["accion"]] = true
			if b["accion"] == &"fijar":
				if al_fijar.is_valid():
					al_fijar.call()
			elif b["accion"] == &"pausa":
				if al_pausar.is_valid():
					al_pausar.call()
			elif b["accion"] == &"despertar":
				al_despertar.call()
			else:
				Input.action_press(b["accion"])
			queue_redraw()
			return
	if pos.x < size.x * 0.5 and modo != "dormido":
		# Un dedo nuevo en la zona del joystick siempre toma el control: si el anterior
		# se quedó "pegado" (iOS no avisó al levantarlo), queda liberado aquí.
		for otro in _dedos.keys():
			if _dedos[otro]["rol"] == &"joy":
				_dedos.erase(otro)
		_dedos[indice] = {"rol": &"joy"}
		_joy_activo = true
		_joy_centro = pos
		_joy_pos = pos
		_aplicar_joy()
		queue_redraw()
		return
	_dedos[indice] = {"rol": &"camara"}


func _arrastrar(indice: int, pos: Vector2, relativo: Vector2) -> void:
	if not _dedos.has(indice):
		# Un dedo que arrastra sin haberse registrado (iOS perdió su toque o lo dio por
		# cancelado): si está en la mitad izquierda, recupera el joystick sin soltarlo.
		if pos.x < size.x * 0.5 and not _joy_activo and modo != "dormido":
			_dedos[indice] = {"rol": &"joy"}
			_joy_activo = true
			_joy_centro = pos - relativo.limit_length(RADIO_JOY * 0.5)
		else:
			return
	var rol: StringName = _dedos[indice]["rol"]
	if rol == &"joy":
		# La base se queda fija donde pusiste el dedo; solo si te alejas mucho, te sigue
		_joy_pos = pos
		var hacia := _joy_pos - _joy_centro
		var limite := RADIO_JOY * ARRASTRE_JOY
		if hacia.length() > limite:
			_joy_centro = _joy_pos - hacia.normalized() * limite
		_aplicar_joy()
		queue_redraw()
	elif rol == &"camara":
		if camara:
			camara.rotar_tactil(relativo)


func _levantar(indice: int) -> void:
	if not _dedos.has(indice):
		return
	var rol: StringName = _dedos[indice]["rol"]
	_dedos.erase(indice)
	if rol == &"joy":
		_joy_activo = false
		_aplicar_joy()
	elif rol != &"camara":
		_pulsados.erase(rol)
		if rol != &"fijar" and rol != &"pausa" and rol != &"despertar":
			Input.action_release(rol)
	queue_redraw()


func _aplicar_joy() -> void:
	var v := Vector2.ZERO
	if _joy_activo:
		v = (_joy_pos - _joy_centro) / RADIO_JOY
		if v.length() > 1.0:
			v = v.normalized()
	_fuerza("mover_izq", maxf(-v.x, 0.0))
	_fuerza("mover_der", maxf(v.x, 0.0))
	_fuerza("mover_arriba", maxf(-v.y, 0.0))
	_fuerza("mover_abajo", maxf(v.y, 0.0))


func _fuerza(accion: StringName, valor: float) -> void:
	if valor > 0.05:
		Input.action_press(accion, valor)
	else:
		Input.action_release(accion)


func _soltar_todo() -> void:
	for indice in _dedos.keys():
		_levantar(indice)
	_dedos.clear()
	_joy_activo = false
	_aplicar_joy()
	for accion in [&"atacar", &"saltar", &"esquivar"]:
		Input.action_release(accion)
	_pulsados.clear()
	queue_redraw()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_PAUSED \
			or que == NOTIFICATION_EXIT_TREE:
		_soltar_todo()


func _draw() -> void:
	# Joystick: base translúcida y pomo
	if modo == "dormido":
		_dibujar_botones()
		return
	var base := _joy_centro if _joy_activo else Vector2(_margen_izq + 170, size.y - 150)
	var pomo := base
	if _joy_activo:
		var hacia := _joy_pos - _joy_centro
		pomo = base + hacia.limit_length(RADIO_JOY)
	draw_circle(base, RADIO_JOY, Color(1, 1, 1, 0.12 if _joy_activo else 0.07))
	draw_arc(base, RADIO_JOY, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 3.0, true)
	draw_circle(pomo, RADIO_MANDO_JOY, Color(1, 1, 1, 0.55 if _joy_activo else 0.3))

	_dibujar_botones()


func _dibujar_botones() -> void:
	for b in _botones:
		if not _visible(b):
			continue
		var pulsado: bool = _pulsados.has(b["accion"])
		var c: Color = b["color"]
		var r: float = b["radio"]
		var texto := _texto(b)
		if b["accion"] == &"atacar" and modo == "grogui":
			# Parpadea para que se machaque
			c = Color(1.0, 0.85, 0.3)
			r *= 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.02)
			queue_redraw()
		elif b["accion"] in [&"atacar", &"saltar"] and modo == "sonambulo":
			c = Color(0.6, 0.75, 1.0)
		draw_circle(b["centro"], r, Color(c, 0.55 if pulsado else 0.28))
		draw_arc(b["centro"], r, 0.0, TAU, 48, Color(1, 1, 1, 0.8), 3.0, true)
		var carga := recarga if b["accion"] == &"atacar" else recarga_buu
		if b["accion"] in [&"atacar", &"saltar"] and modo == "sonambulo" and carga < 1.0:
			draw_circle(b["centro"], r, Color(0.05, 0.05, 0.15, 0.45))
			draw_arc(b["centro"], r - 6.0, -PI * 0.5, -PI * 0.5 + TAU * carga, 48, Color(0.75, 0.85, 1.0), 8.0, true)
		var tam := 22 if r > 60.0 else 17
		if texto.length() > 9:
			tam -= 3
		var ancho := _fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string_outline(_fuente, b["centro"] + Vector2(-ancho * 0.5, tam * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0, 0, 0, 0.6))
		draw_string(_fuente, b["centro"] + Vector2(-ancho * 0.5, tam * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1))
