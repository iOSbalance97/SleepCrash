class_name ControlesTactiles
extends Control
## Joystick y botones táctiles dibujados a mano. Cada dedo se sigue por su índice:
## - Mitad izquierda: joystick que aparece donde pones el pulgar.
## - Botones a la derecha: Atacar, Saltar, Esquivar y Fijar.
## - Resto de la mitad derecha: girar la cámara.
## Se ocultan solos cuando se usa un mando y vuelven al tocar la pantalla.

const RADIO_JOY := 95.0
const RADIO_MANDO_JOY := 42.0

var camara: CamaraTercera
var al_fijar: Callable

var _dedos: Dictionary = {}          # índice -> {rol, inicio, pos}
var _joy_centro := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _joy_activo := false
var _botones: Array = []             # [{accion, texto, centro, radio, color}]
var _pulsados: Dictionary = {}       # accion -> true
var _margen_izq := 0.0
var _margen_der := 0.0
var _fuente: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = ThemeDB.fallback_font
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
	var x0 := s.x - _margen_der
	_botones = [
		{"accion": &"atacar", "texto": "ATACAR", "centro": Vector2(x0 - 130, s.y - 140), "radio": 78.0, "color": Color(1.0, 0.55, 0.35)},
		{"accion": &"saltar", "texto": "SALTAR", "centro": Vector2(x0 - 285, s.y - 85), "radio": 54.0, "color": Color(0.45, 0.8, 1.0)},
		{"accion": &"esquivar", "texto": "ESQUIVAR", "centro": Vector2(x0 - 95, s.y - 320), "radio": 54.0, "color": Color(0.6, 0.95, 0.55)},
		{"accion": &"fijar", "texto": "FIJAR", "centro": Vector2(x0 - 250, s.y - 260), "radio": 44.0, "color": Color(1.0, 0.85, 0.35)},
	]
	queue_redraw()


func _input(evento: InputEvent) -> void:
	if evento is InputEventJoypadButton or (evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.5):
		if visible:
			visible = false
			_soltar_todo()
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


func _tocar(indice: int, pos: Vector2) -> void:
	for b in _botones:
		if pos.distance_to(b["centro"]) <= b["radio"] * 1.15:
			_dedos[indice] = {"rol": b["accion"]}
			_pulsados[b["accion"]] = true
			if b["accion"] == &"fijar":
				if al_fijar.is_valid():
					al_fijar.call()
			else:
				Input.action_press(b["accion"])
			queue_redraw()
			return
	if pos.x < size.x * 0.45:
		if not _joy_activo:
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
		return
	var rol: StringName = _dedos[indice]["rol"]
	if rol == &"joy":
		_joy_pos = pos
		# Si el pulgar se aleja mucho, el joystick lo sigue
		var hacia := _joy_pos - _joy_centro
		if hacia.length() > RADIO_JOY * 1.4:
			_joy_centro = _joy_pos - hacia.normalized() * RADIO_JOY * 1.4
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
		if rol != &"fijar":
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


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_soltar_todo()


func _draw() -> void:
	# Joystick: base translúcida y pomo
	var base := _joy_centro if _joy_activo else Vector2(_margen_izq + 170, size.y - 150)
	var pomo := base
	if _joy_activo:
		var hacia := _joy_pos - _joy_centro
		pomo = base + hacia.limit_length(RADIO_JOY)
	draw_circle(base, RADIO_JOY, Color(1, 1, 1, 0.12 if _joy_activo else 0.07))
	draw_arc(base, RADIO_JOY, 0.0, TAU, 48, Color(1, 1, 1, 0.45), 3.0, true)
	draw_circle(pomo, RADIO_MANDO_JOY, Color(1, 1, 1, 0.55 if _joy_activo else 0.3))

	# Botones
	for b in _botones:
		var pulsado: bool = _pulsados.has(b["accion"])
		var c: Color = b["color"]
		var r: float = b["radio"]
		draw_circle(b["centro"], r, Color(c, 0.55 if pulsado else 0.28))
		draw_arc(b["centro"], r, 0.0, TAU, 48, Color(1, 1, 1, 0.8), 3.0, true)
		var tam := 22 if r > 60.0 else 17
		var ancho := _fuente.get_string_size(b["texto"], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string_outline(_fuente, b["centro"] + Vector2(-ancho * 0.5, tam * 0.35), b["texto"], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0, 0, 0, 0.6))
		draw_string(_fuente, b["centro"] + Vector2(-ancho * 0.5, tam * 0.35), b["texto"], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1))
