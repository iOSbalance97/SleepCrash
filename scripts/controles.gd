class_name Controles
extends RefCounted
## Define todas las acciones de entrada (teclado, mando y táctil) desde código,
## así no dependemos de editar el mapa de entrada a mano.

const ZONA_MUERTA := 0.2


static func configurar() -> void:
	# Movimiento: WASD / flechas / stick izquierdo
	_accion("mover_izq", [_tecla(KEY_A), _tecla(KEY_LEFT), _eje(JOY_AXIS_LEFT_X, -1.0)])
	_accion("mover_der", [_tecla(KEY_D), _tecla(KEY_RIGHT), _eje(JOY_AXIS_LEFT_X, 1.0)])
	_accion("mover_arriba", [_tecla(KEY_W), _tecla(KEY_UP), _eje(JOY_AXIS_LEFT_Y, -1.0)])
	_accion("mover_abajo", [_tecla(KEY_S), _tecla(KEY_DOWN), _eje(JOY_AXIS_LEFT_Y, 1.0)])

	# Cámara: stick derecho / J-L-I-K
	_accion("camara_izq", [_tecla(KEY_J), _eje(JOY_AXIS_RIGHT_X, -1.0)])
	_accion("camara_der", [_tecla(KEY_L), _eje(JOY_AXIS_RIGHT_X, 1.0)])
	_accion("camara_arriba", [_tecla(KEY_I), _eje(JOY_AXIS_RIGHT_Y, -1.0)])
	_accion("camara_abajo", [_tecla(KEY_K), _eje(JOY_AXIS_RIGHT_Y, 1.0)])

	# Acciones. En DualSense: R2 atacar, X saltar, círculo esquivar, L2 fijar objetivo.
	_accion("atacar", [_tecla(KEY_F), _eje(JOY_AXIS_TRIGGER_RIGHT, 1.0), _boton(JOY_BUTTON_RIGHT_SHOULDER)])
	_accion("saltar", [_tecla(KEY_SPACE), _boton(JOY_BUTTON_A)])
	_accion("esquivar", [_tecla(KEY_SHIFT), _boton(JOY_BUTTON_B)])
	_accion("fijar", [_tecla(KEY_Q), _eje(JOY_AXIS_TRIGGER_LEFT, 1.0), _boton(JOY_BUTTON_LEFT_SHOULDER)])
	# Agarrar / lanzar / esconderse: cuadrado del DualSense
	_accion("agarrar", [_tecla(KEY_E), _boton(JOY_BUTTON_X)])
	_accion("centrar_camara", [_tecla(KEY_C), _boton(JOY_BUTTON_RIGHT_STICK)])
	_accion("pausa", [_tecla(KEY_ESCAPE), _tecla(KEY_P), _boton(JOY_BUTTON_START)])


static func _accion(nombre: StringName, eventos: Array) -> void:
	if InputMap.has_action(nombre):
		InputMap.erase_action(nombre)
	InputMap.add_action(nombre, ZONA_MUERTA)
	for ev in eventos:
		InputMap.action_add_event(nombre, ev)


static func _tecla(codigo: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = codigo
	return ev


static func _boton(boton: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = boton
	ev.device = -1
	return ev


static func _eje(eje: JoyAxis, valor: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.axis = eje
	ev.axis_value = valor
	ev.device = -1
	return ev
