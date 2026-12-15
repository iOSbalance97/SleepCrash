class_name Personaje
extends CharacterBody3D
## Muñeco en pijama: se mueve respecto a la cámara, salta, hace voltereta
## y da almohadazos. Si es_muneco = true no lee los controles (muñeco de práctica).

signal golpeado(por: Personaje)

const VELOCIDAD := 5.5
const ACELERACION := 32.0
const FRENADO := 26.0
const CONTROL_AIRE := 0.45
const FUERZA_SALTO := 5.2
const GRAVEDAD_CAIDA := 1.7
const VEL_VOLTERETA := 11.0
const DUR_VOLTERETA := 0.38
const RECARGA_VOLTERETA := 1.0
const DUR_ATAQUE := 0.34
const MOMENTO_IMPACTO := 0.12
const ALCANCE := 1.5
const SUENO_ALMOHADA := 8.0
const EMPUJE_ALMOHADA := 6.5
const RADIO_AUTOAPUNTADO := 3.2

@export var nombre := "Jugador"
@export var color_pijama := Color(0.56, 0.71, 0.96)
@export var color_rayas := Color(0.86, 0.91, 1.0)
@export var color_gorro := Color(0.4, 0.55, 0.9)
@export var es_muneco := false

var camara: CamaraTercera
var objetivo_fijado: Personaje
var sueno := 0.0

var _modelo: Node3D
var _cuerpo: Node3D
var _cabeza: Node3D
var _brazo_izq: Node3D
var _brazo_der: Node3D
var _pierna_izq: Node3D
var _pierna_der: Node3D
var _almohada: MeshInstance3D
var _etiqueta_sueno: Label3D

var _t_paso := 0.0
var _t_ataque := 0.0
var _impacto_hecho := false
var _t_volteretta := 0.0
var _recarga_volteretta := 0.0
var _dir_volteretta := Vector3.FORWARD
var _t_aturdido := 0.0
var _t_dormido := 0.0
var _orientacion := 0.0
var _origen := Vector3.ZERO


func _ready() -> void:
	collision_layer = Estilo.CAPA_PERSONAJES
	collision_mask = Estilo.CAPA_MUNDO | Estilo.CAPA_PERSONAJES | Estilo.CAPA_OBJETOS
	floor_snap_length = 0.3
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.36
	capsula.height = 1.75
	forma.shape = capsula
	forma.position.y = 0.875
	add_child(forma)
	_construir_modelo()
	_orientacion = rotation.y
	rotation.y = 0.0
	_modelo.rotation.y = _orientacion
	_origen = global_position
	if es_muneco:
		_etiqueta_sueno = Label3D.new()
		_etiqueta_sueno.position.y = 2.35
		_etiqueta_sueno.font_size = 48
		_etiqueta_sueno.outline_size = 14
		_etiqueta_sueno.pixel_size = 0.006
		_etiqueta_sueno.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_etiqueta_sueno)
		_actualizar_etiqueta()


# ---------------------------------------------------------------- modelo

func _parte(padre: Node3D, malla: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = Estilo.material(color)
	mi.position = pos
	padre.add_child(mi)
	return mi


func _construir_modelo() -> void:
	_modelo = Node3D.new()
	add_child(_modelo)

	# Cuerpo (pijama con rayas)
	_cuerpo = Node3D.new()
	_cuerpo.position.y = 0.95
	_modelo.add_child(_cuerpo)
	var torso := CapsuleMesh.new()
	torso.radius = 0.3
	torso.height = 0.85
	_parte(_cuerpo, torso, color_pijama, Vector3.ZERO)
	for i in 3:
		var raya := CylinderMesh.new()
		raya.top_radius = 0.305
		raya.bottom_radius = 0.305
		raya.height = 0.06
		_parte(_cuerpo, raya, color_rayas, Vector3(0, -0.2 + i * 0.18, 0))

	# Cabeza: bola blanca con ojos medio cerrados y gorro de dormir
	_cabeza = Node3D.new()
	_cabeza.position.y = 0.68
	_cuerpo.add_child(_cabeza)
	var cara := SphereMesh.new()
	cara.radius = 0.3
	cara.height = 0.6
	_parte(_cabeza, cara, Color(0.98, 0.97, 0.95), Vector3.ZERO)
	var ojo := SphereMesh.new()
	ojo.radius = 0.045
	ojo.height = 0.05
	_parte(_cabeza, ojo, Color(0.1, 0.1, 0.15), Vector3(-0.11, 0.04, -0.27))
	_parte(_cabeza, ojo, Color(0.1, 0.1, 0.15), Vector3(0.11, 0.04, -0.27))
	var parpado := BoxMesh.new()
	parpado.size = Vector3(0.12, 0.03, 0.03)
	_parte(_cabeza, parpado, Color(0.85, 0.8, 0.78), Vector3(-0.11, 0.08, -0.28))
	_parte(_cabeza, parpado, Color(0.85, 0.8, 0.78), Vector3(0.11, 0.08, -0.28))
	var gorro := CylinderMesh.new()
	gorro.top_radius = 0.0
	gorro.bottom_radius = 0.29
	gorro.height = 0.55
	var mg := _parte(_cabeza, gorro, color_gorro, Vector3(0, 0.33, 0.06))
	mg.rotation.x = 0.55
	var borla := SphereMesh.new()
	borla.radius = 0.08
	borla.height = 0.16
	_parte(_cabeza, borla, Color(1, 1, 1), Vector3(0, 0.55, 0.24))

	# Brazos (pivote en el hombro)
	var brazo := CapsuleMesh.new()
	brazo.radius = 0.08
	brazo.height = 0.6
	_brazo_izq = Node3D.new()
	_brazo_izq.position = Vector3(-0.36, 0.28, 0)
	_cuerpo.add_child(_brazo_izq)
	_parte(_brazo_izq, brazo, color_pijama, Vector3(0, -0.26, 0))
	_brazo_der = Node3D.new()
	_brazo_der.position = Vector3(0.36, 0.28, 0)
	_cuerpo.add_child(_brazo_der)
	_parte(_brazo_der, brazo, color_pijama, Vector3(0, -0.26, 0))
	var mano := SphereMesh.new()
	mano.radius = 0.09
	mano.height = 0.18
	_parte(_brazo_izq, mano, Color(0.98, 0.97, 0.95), Vector3(0, -0.58, 0))
	_parte(_brazo_der, mano, Color(0.98, 0.97, 0.95), Vector3(0, -0.58, 0))

	# Almohada en la mano derecha
	var cojin := BoxMesh.new()
	cojin.size = Vector3(0.62, 0.16, 0.42)
	_almohada = _parte(_brazo_der, cojin, Color(0.95, 0.96, 1.0), Vector3(0, -0.7, -0.22))
	_almohada.rotation.x = 1.2

	# Piernas (pivote en la cadera)
	var pierna := CapsuleMesh.new()
	pierna.radius = 0.11
	pierna.height = 0.62
	_pierna_izq = Node3D.new()
	_pierna_izq.position = Vector3(-0.14, 0.58, 0)
	_modelo.add_child(_pierna_izq)
	_parte(_pierna_izq, pierna, color_pijama, Vector3(0, -0.28, 0))
	_pierna_der = Node3D.new()
	_pierna_der.position = Vector3(0.14, 0.58, 0)
	_modelo.add_child(_pierna_der)
	_parte(_pierna_der, pierna, color_pijama, Vector3(0, -0.28, 0))
	var pie := BoxMesh.new()
	pie.size = Vector3(0.18, 0.1, 0.3)
	_parte(_pierna_izq, pie, Color(0.98, 0.97, 0.95), Vector3(0, -0.56, -0.05))
	_parte(_pierna_der, pie, Color(0.98, 0.97, 0.95), Vector3(0, -0.56, -0.05))


# ---------------------------------------------------------------- lógica

func _physics_process(delta: float) -> void:
	_recarga_volteretta = maxf(_recarga_volteretta - delta, 0.0)
	_t_aturdido = maxf(_t_aturdido - delta, 0.0)

	if _t_dormido > 0.0:
		_t_dormido -= delta
		if _t_dormido <= 0.0:
			_despertar()

	var en_suelo := is_on_floor()
	var g := get_gravity()
	if not en_suelo:
		velocity += g * delta * (GRAVEDAD_CAIDA if velocity.y < 0.0 else 1.0)

	var dir := Vector3.ZERO
	if not es_muneco and _t_dormido <= 0.0:
		dir = _direccion_entrada()
		if Input.is_action_just_pressed("saltar") and en_suelo and _t_volteretta <= 0.0 and _t_aturdido <= 0.0:
			velocity.y = FUERZA_SALTO
			_estirar(Vector3(0.85, 1.2, 0.85))
		if Input.is_action_just_pressed("esquivar") and _recarga_volteretta <= 0.0 and _t_volteretta <= 0.0:
			_empezar_volteretta(dir)
		if Input.is_action_just_pressed("atacar") and _t_ataque <= 0.0 and _t_volteretta <= 0.0 and _t_aturdido <= 0.0:
			_empezar_ataque()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if _t_volteretta > 0.0:
		_t_volteretta -= delta
		horizontal = _dir_volteretta * VEL_VOLTERETA
	elif _t_aturdido > 0.0 or _t_dormido > 0.0:
		horizontal = horizontal.move_toward(Vector3.ZERO, FRENADO * 0.5 * delta)
	else:
		var objetivo := dir * VELOCIDAD
		if _t_ataque > 0.0:
			objetivo *= 0.45
		var acel := (ACELERACION if dir != Vector3.ZERO else FRENADO) * (1.0 if en_suelo else CONTROL_AIRE)
		horizontal = horizontal.move_toward(objetivo, acel * delta)
		if dir.length() > 0.1 and _t_ataque <= 0.0:
			_orientacion = lerp_angle(_orientacion, atan2(-dir.x, -dir.z), 1.0 - exp(-14.0 * delta))

	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var vel_previa := velocity
	move_and_slide()
	_empujar_objetos(vel_previa)

	if _t_ataque > 0.0:
		_t_ataque -= delta
		if not _impacto_hecho and _t_ataque <= DUR_ATAQUE - MOMENTO_IMPACTO:
			_impacto_hecho = true
			_resolver_impacto()

	if es_muneco and global_position.y < -10.0:
		global_position = _origen
		velocity = Vector3.ZERO

	_animar(delta, en_suelo)


func _direccion_entrada() -> Vector3:
	var v := Input.get_vector("mover_izq", "mover_der", "mover_arriba", "mover_abajo")
	if v == Vector2.ZERO:
		return Vector3.ZERO
	var yaw := camara.yaw if camara else 0.0
	return Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, yaw)


func direccion_frente() -> Vector3:
	return Vector3(-sin(_orientacion), 0.0, -cos(_orientacion))


func _empezar_volteretta(dir: Vector3) -> void:
	_dir_volteretta = dir.normalized() if dir.length() > 0.1 else direccion_frente()
	_orientacion = atan2(-_dir_volteretta.x, -_dir_volteretta.z)
	_t_volteretta = DUR_VOLTERETA
	_recarga_volteretta = RECARGA_VOLTERETA
	_t_ataque = 0.0


func _empezar_ataque() -> void:
	_t_ataque = DUR_ATAQUE
	_impacto_hecho = false
	var rival := _buscar_rival()
	if rival:
		var hacia := rival.global_position - global_position
		_orientacion = atan2(-hacia.x, -hacia.z)


## Rival al que orientar el golpe: el fijado o el más cercano delante.
func _buscar_rival() -> Personaje:
	if objetivo_fijado and is_instance_valid(objetivo_fijado) \
			and objetivo_fijado.global_position.distance_to(global_position) < RADIO_AUTOAPUNTADO * 1.5:
		return objetivo_fijado
	var mejor: Personaje = null
	var mejor_puntos := -INF
	var frente := direccion_frente()
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == self or p.esta_dormido():
			continue
		var hacia := p.global_position - global_position
		hacia.y = 0.0
		var d := hacia.length()
		if d > RADIO_AUTOAPUNTADO or d < 0.01:
			continue
		var alineado := frente.dot(hacia / d)
		if alineado < 0.2:
			continue
		var puntos := alineado * 2.0 - d
		if puntos > mejor_puntos:
			mejor_puntos = puntos
			mejor = p
	return mejor


func _resolver_impacto() -> void:
	var frente := direccion_frente()
	var centro := global_position + Vector3(0, 1.0, 0) + frente * (ALCANCE * 0.6)
	var consulta := PhysicsShapeQueryParameters3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.85
	consulta.shape = esfera
	consulta.transform = Transform3D(Basis(), centro)
	consulta.collision_mask = Estilo.CAPA_PERSONAJES | Estilo.CAPA_OBJETOS
	consulta.exclude = [get_rid()]
	var acerto := false
	for r in get_world_3d().direct_space_state.intersect_shape(consulta, 16):
		var c: Object = r["collider"]
		if c is Personaje:
			(c as Personaje).recibir_golpe(self, frente * EMPUJE_ALMOHADA + Vector3(0, 2.5, 0), SUENO_ALMOHADA)
			acerto = true
		elif c is RigidBody3D:
			(c as RigidBody3D).apply_central_impulse((frente * 5.0 + Vector3(0, 2.5, 0)) * (c as RigidBody3D).mass)
			acerto = true
	if acerto:
		Estilo.plumas(get_parent(), centro)
		Estilo.onomatopeya(get_parent(), centro + Vector3(0, 0.6, 0), ["¡WHAM!", "¡PUM!", "¡PLOF!", "¡ZAS!"].pick_random())


func recibir_golpe(atacante: Personaje, empuje: Vector3, sueno_extra: float) -> void:
	if _t_dormido > 0.0 or _t_volteretta > 0.0:
		return
	velocity = Vector3(empuje.x, maxf(velocity.y, empuje.y), empuje.z)
	_t_aturdido = 0.35
	_t_ataque = 0.0
	sueno = minf(sueno + sueno_extra, 100.0)
	_estirar(Vector3(1.25, 0.8, 1.25))
	golpeado.emit(atacante)
	if sueno >= 100.0:
		_dormir()
	_actualizar_etiqueta()


func esta_dormido() -> bool:
	return _t_dormido > 0.0


func _dormir() -> void:
	# Fase 2: el muñeco de práctica cae 3 s y se levanta. El Grogui y los sacos llegan en la fase 3.
	_t_dormido = 3.0
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "Zzz...", Color(0.7, 0.85, 1.0))


func _despertar() -> void:
	sueno = 0.0
	_t_dormido = 0.0
	_actualizar_etiqueta()


func _actualizar_etiqueta() -> void:
	if _etiqueta_sueno == null:
		return
	if esta_dormido():
		_etiqueta_sueno.text = "Zzz"
	else:
		_etiqueta_sueno.text = "Sueño %d" % int(sueno)
	_etiqueta_sueno.modulate = Color(1, 1, 1).lerp(Color(0.6, 0.6, 1.0), sueno / 100.0)


func _empujar_objetos(vel_previa: Vector3) -> void:
	var rapidez := maxf(Vector2(vel_previa.x, vel_previa.z).length(), 1.0)
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var cuerpo := col.get_collider() as RigidBody3D
		if cuerpo:
			var n := -col.get_normal()
			n.y = 0.0
			cuerpo.apply_central_impulse(n * rapidez * 0.08 * cuerpo.mass)


# ---------------------------------------------------------------- animación

func _estirar(escala: Vector3) -> void:
	_cuerpo.scale = escala
	var t := create_tween()
	t.tween_property(_cuerpo, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _animar(delta: float, en_suelo: bool) -> void:
	_modelo.rotation.y = _orientacion
	var vel_h := Vector2(velocity.x, velocity.z).length()
	var suave := 1.0 - exp(-16.0 * delta)

	# Dormido: tumbado en el suelo
	if _t_dormido > 0.0:
		_modelo.rotation.x = lerpf(_modelo.rotation.x, -PI * 0.5, suave)
		_modelo.position.y = lerpf(_modelo.position.y, 0.3, suave)
		return
	_modelo.position.y = lerpf(_modelo.position.y, 0.0, suave)

	# Voltereta: giro completo hacia delante
	if _t_volteretta > 0.0:
		_modelo.rotation.x = -TAU * (1.0 - _t_volteretta / DUR_VOLTERETA)
		_modelo.position.y = 0.35 * sin(PI * (1.0 - _t_volteretta / DUR_VOLTERETA))
		_brazos_reposo(suave)
		return
	_modelo.rotation.x = lerpf(wrapf(_modelo.rotation.x, -PI, PI), 0.0, suave)

	# Pasos
	if en_suelo and vel_h > 0.3:
		_t_paso += delta * (6.0 + vel_h * 1.4)
	else:
		_t_paso = lerpf(_t_paso, roundf(_t_paso / PI) * PI, suave)
	var balanceo := sin(_t_paso) * clampf(vel_h / VELOCIDAD, 0.0, 1.0)
	_pierna_izq.rotation.x = balanceo * 0.8
	_pierna_der.rotation.x = -balanceo * 0.8
	_cuerpo.position.y = 0.95 + absf(sin(_t_paso)) * 0.06 * clampf(vel_h / VELOCIDAD, 0.0, 1.0)
	if not en_suelo:
		_pierna_izq.rotation.x = 0.5
		_pierna_der.rotation.x = -0.3
	_cuerpo.rotation.x = lerpf(_cuerpo.rotation.x, -0.12 * clampf(vel_h / VELOCIDAD, 0.0, 1.0), suave)

	# Aturdido: se tambalea
	if _t_aturdido > 0.0:
		_cuerpo.rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.25
	else:
		_cuerpo.rotation.z = lerpf(_cuerpo.rotation.z, 0.0, suave)

	# Almohadazo: el brazo derecho sube por encima de la cabeza y baja de golpe
	if _t_ataque > 0.0:
		var p := 1.0 - _t_ataque / DUR_ATAQUE
		var angulo: float
		if p < 0.3:
			angulo = lerpf(0.35, 3.6, p / 0.3)
		elif p < 0.55:
			angulo = lerpf(3.6, 0.5, (p - 0.3) / 0.25)
		else:
			angulo = lerpf(0.5, 0.35, (p - 0.55) / 0.45)
		_brazo_der.rotation.x = angulo
		_brazo_der.rotation.z = 0.25
		_brazo_izq.rotation.x = -balanceo * 0.6
		_cuerpo.rotation.y = lerpf(0.0, -0.35, sin(p * PI))
	else:
		_cuerpo.rotation.y = lerpf(_cuerpo.rotation.y, 0.0, suave)
		_brazo_der.rotation.x = lerpf(_brazo_der.rotation.x, balanceo * 0.6 + 0.35, suave)
		_brazo_der.rotation.z = lerpf(_brazo_der.rotation.z, 0.12, suave)
		_brazo_izq.rotation.x = lerpf(_brazo_izq.rotation.x, -balanceo * 0.6, suave)
		_brazo_izq.rotation.z = lerpf(_brazo_izq.rotation.z, -0.12, suave)
	if not en_suelo and _t_ataque <= 0.0:
		_brazo_izq.rotation.z = lerpf(_brazo_izq.rotation.z, -1.2, suave)
		_brazo_der.rotation.z = lerpf(_brazo_der.rotation.z, 1.2, suave)

	# Respiración en reposo
	if vel_h < 0.3 and en_suelo:
		_cabeza.position.y = 0.68 + sin(Time.get_ticks_msec() * 0.003) * 0.015


func _brazos_reposo(suave: float) -> void:
	_brazo_der.rotation.x = lerpf(_brazo_der.rotation.x, 2.5, suave)
	_brazo_izq.rotation.x = lerpf(_brazo_izq.rotation.x, 2.5, suave)
	_pierna_izq.rotation.x = lerpf(_pierna_izq.rotation.x, 1.2, suave)
	_pierna_der.rotation.x = lerpf(_pierna_der.rotation.x, 1.2, suave)
