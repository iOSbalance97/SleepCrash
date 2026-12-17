class_name CamaraTercera
extends Node3D
## Cámara en tercera persona detrás del personaje. Se gira deslizando el dedo
## por la mitad derecha de la pantalla o con el stick derecho del mando.
## Con un objetivo fijado, se coloca sola para ver al jugador y al rival.

const SENS_TACTIL := 0.0055
const SENS_MANDO := 2.8
const PITCH_MIN := -1.05
const PITCH_MAX := 0.3
const DISTANCIA := 4.3
const ALTURA := 1.45

var objetivo: Personaje
var yaw := 0.0
var pitch := -0.32

var _brazo: SpringArm3D
var _camara: Camera3D
var _sin_tocar := 0.0
var _sacudida := 0.0


## Tiembla la cámara (golpes fuertes, capturas...).
func sacudir(fuerza: float) -> void:
	_sacudida = maxf(_sacudida, fuerza)


func _ready() -> void:
	top_level = true
	_brazo = SpringArm3D.new()
	_brazo.spring_length = DISTANCIA
	_brazo.collision_mask = Estilo.CAPA_MUNDO
	_brazo.margin = 0.2
	var esfera := SphereShape3D.new()
	esfera.radius = 0.25
	_brazo.shape = esfera
	_brazo.position = Vector3(0.35, 0.0, 0.0)
	add_child(_brazo)
	_camara = Camera3D.new()
	_camara.fov = 68.0
	_camara.near = 0.1
	_camara.far = 200.0
	_brazo.add_child(_camara)
	_camara.current = true
	if objetivo:
		global_position = objetivo.global_position + Vector3(0, ALTURA, 0)
		centrar()


func rotar_tactil(relativo: Vector2) -> void:
	var s := SENS_TACTIL * Ajustes.sensibilidad
	yaw -= relativo.x * s
	pitch = clampf(pitch - relativo.y * s * (-1.0 if Ajustes.invertir_y else 1.0), PITCH_MIN, PITCH_MAX)
	_sin_tocar = 0.0


func centrar() -> void:
	if objetivo:
		var f := objetivo.direccion_frente()
		yaw = atan2(-f.x, -f.z)
		pitch = -0.32


func _process(delta: float) -> void:
	var stick := Input.get_vector("camara_izq", "camara_der", "camara_arriba", "camara_abajo")
	if stick != Vector2.ZERO:
		var s := SENS_MANDO * Ajustes.sensibilidad
		yaw -= stick.x * s * delta
		pitch = clampf(pitch - stick.y * s * 0.7 * delta * (-1.0 if Ajustes.invertir_y else 1.0), PITCH_MIN, PITCH_MAX)
		_sin_tocar = 0.0
	else:
		_sin_tocar += delta

	if Input.is_action_just_pressed("centrar_camara"):
		centrar()

	if objetivo:
		var rival := objetivo.objetivo_fijado
		if rival and is_instance_valid(rival) and rival.esta_en_juego():
			# Mirar desde detrás del jugador hacia el rival fijado
			var hacia := rival.global_position - objetivo.global_position
			hacia.y = 0.0
			if hacia.length() > 0.5:
				var deseado := atan2(-hacia.x, -hacia.z)
				yaw = lerp_angle(yaw, deseado, 1.0 - exp(-6.0 * delta))
				pitch = lerpf(pitch, -0.28, 1.0 - exp(-4.0 * delta))
		var destino := objetivo.punto_camara() + Vector3(0, ALTURA, 0)
		global_position = global_position.lerp(destino, 1.0 - exp(-14.0 * delta))

	rotation = Vector3(pitch, yaw, 0.0)
	if _sacudida > 0.001:
		_sacudida = move_toward(_sacudida, 0.0, delta * 2.5)
		var t := Time.get_ticks_msec() * 0.001
		# Con h_offset/v_offset: la posición de la cámara la controla el brazo (SpringArm3D)
		_camara.h_offset = sin(t * 61.0) * _sacudida * 0.12
		_camara.v_offset = cos(t * 53.0) * _sacudida * 0.12
	else:
		_camara.h_offset = 0.0
		_camara.v_offset = 0.0
