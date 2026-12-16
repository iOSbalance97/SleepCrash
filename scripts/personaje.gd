class_name Personaje
extends CharacterBody3D
## Muñeco en pijama: se mueve respecto a la cámara, salta, hace la voltereta
## y da almohadazos. Si es_muneco = true no lee los controles (muñeco de práctica).
##
## Jerarquía del modelo:
##   _modelo (giro hacia donde mira)
##     _rodar (pivote en el centro del cuerpo: aquí gira la voltereta)
##       _raiz (devuelve los pies al suelo)
##         pierna_izq, pierna_der, _cuerpo -> torso, cabeza, brazo_izq, brazo_der -> mano

signal golpeado(por: Personaje)

const VELOCIDAD := 5.5
const ACELERACION := 32.0
const FRENADO := 26.0
const CONTROL_AIRE := 0.45
const FUERZA_SALTO := 5.2
const GRAVEDAD_CAIDA := 1.7
const VEL_VOLTERETA := 9.0
const DUR_VOLTERETA := 0.5
const RECARGA_VOLTERETA := 0.9
const DUR_ATAQUE := 0.34
const MOMENTO_IMPACTO := 0.12
const ALCANCE := 1.5
const SUENO_ALMOHADA := 8.0
const EMPUJE_ALMOHADA := 6.5
const RADIO_AUTOAPUNTADO := 3.2
const ALTURA_PIVOTE := 0.55

@export var nombre := "Jugador"
@export var skin := "dormilon"
@export var es_muneco := false
@export var mostrar_etiqueta := true
@export var golpes_activos := true

var camara: CamaraTercera
var objetivo_fijado: Personaje
var sueno := 0.0
var arma := "almohada"

var _modelo: Node3D
var _rodar: Node3D
var _raiz: Node3D
var _cuerpo: Node3D
var _cabeza: Node3D
var _brazo_izq: Node3D
var _brazo_der: Node3D
var _pierna_izq: Node3D
var _pierna_der: Node3D
var _mano: Node3D
var _arma_malla: MeshInstance3D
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
var _fase_reposo := randf() * TAU
# Voltereta: centro y radio de la "bola" que forma el personaje encogido (se miden al crearlo)
var _raiz_bola := Vector3.ZERO
var _radio_bola := 0.6
const ESCALA_BOLA := Vector3(0.88, 0.84, 0.88)
var _muestras: Array = []   # [MeshInstance3D, PackedVector3Array] con unos pocos vértices de cada pieza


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
	if es_muneco and mostrar_etiqueta:
		_etiqueta_sueno = Label3D.new()
		_etiqueta_sueno.position.y = 2.45
		_etiqueta_sueno.font = Estilo.fuente_texto(true)
		_etiqueta_sueno.font_size = 44
		_etiqueta_sueno.outline_size = 14
		_etiqueta_sueno.outline_modulate = Color(0.12, 0.09, 0.17)
		_etiqueta_sueno.pixel_size = 0.006
		_etiqueta_sueno.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_etiqueta_sueno)
		_actualizar_etiqueta()


# ---------------------------------------------------------------- modelo

func _construir_modelo() -> void:
	var m := ModelosPersonajes.mallas(skin)
	_modelo = Node3D.new()
	add_child(_modelo)
	_rodar = Node3D.new()
	_rodar.position.y = ALTURA_PIVOTE
	_modelo.add_child(_rodar)
	_raiz = Node3D.new()
	_raiz.position.y = -ALTURA_PIVOTE
	_rodar.add_child(_raiz)

	_pierna_izq = _pieza(_raiz, m["pierna_izq"], Vector3(-0.13, 0.6, 0))
	_pierna_der = _pieza(_raiz, m["pierna_der"], Vector3(0.13, 0.6, 0))
	_cuerpo = _pieza(_raiz, m["torso"], Vector3(0, 0.95, 0))
	_cabeza = _pieza(_cuerpo, m["cabeza"], Vector3(0, 0.62, 0))
	_brazo_izq = _pieza(_cuerpo, m["brazo_izq"], Vector3(-0.29, 0.25, 0))
	_brazo_der = _pieza(_cuerpo, m["brazo_der"], Vector3(0.29, 0.25, 0))
	_mano = Node3D.new()
	_mano.position = Vector3(0, -0.55, -0.02)
	_mano.rotation.x = PI * 0.8
	_brazo_der.add_child(_mano)
	_calibrar_voltereta()
	equipar(arma)


## Postura encogida de la voltereta (encogido de 0 a 1).
func _postura_bola(encogido: float) -> void:
	_cuerpo.rotation.x = lerpf(0.0, -0.95, encogido)
	_cabeza.rotation.x = lerpf(0.0, -0.6, encogido)
	_pierna_izq.rotation.x = lerpf(0.0, 2.0, encogido)
	_pierna_der.rotation.x = lerpf(0.0, 2.0, encogido)
	_brazo_der.rotation.x = lerpf(0.3, 1.7, encogido)
	_brazo_izq.rotation.x = lerpf(0.3, 1.7, encogido)
	_brazo_der.rotation.z = 0.15
	_brazo_izq.rotation.z = -0.15


## Mide el modelo encogido: dónde queda su centro y qué radio tiene al girar sobre X.
## Así la voltereta rueda sobre ese centro y nunca atraviesa el suelo, lleve el gorro que lleve.
func _calibrar_voltereta() -> void:
	_postura_bola(1.0)
	_rodar.position = Vector3(0, ALTURA_PIVOTE, 0)
	_rodar.scale = ESCALA_BOLA
	_raiz.position = Vector3.ZERO
	var inversa := _modelo.global_transform.affine_inverse()
	var puntos := PackedVector3Array()
	for mi in _raiz.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var malla := m.mesh as ArrayMesh
		if malla == null or malla.get_surface_count() == 0:
			continue
		var t := inversa * m.global_transform
		var verts: PackedVector3Array = malla.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var pocos := PackedVector3Array()
		var salto := maxi(verts.size() / 400, 1)
		for k in range(0, verts.size(), 2):
			puntos.append(t * verts[k])
			if k % salto == 0:
				pocos.append(verts[k])
		_muestras.append([m, pocos])
	var minimo := Vector3.INF
	var maximo := -Vector3.INF
	for p in puntos:
		minimo = minimo.min(p)
		maximo = maximo.max(p)
	var centro := (minimo + maximo) * 0.5
	var radio := 0.0
	for p in puntos:
		radio = maxf(radio, Vector2(p.y - centro.y, p.z - centro.z).length())
	_radio_bola = radio + 0.01
	_raiz_bola = -(centro - _rodar.position) / ESCALA_BOLA
	_raiz_bola.x = 0.0
	# Volver a la postura normal
	_postura_bola(0.0)
	_rodar.scale = Vector3.ONE
	_raiz.position = Vector3(0, -ALTURA_PIVOTE, 0)


func _pieza(padre: Node3D, malla: Mesh, pos: Vector3) -> Node3D:
	var pivote := Node3D.new()
	pivote.position = pos
	padre.add_child(pivote)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	pivote.add_child(mi)
	return pivote


## Pone en la mano el arma o el objeto indicado ("" = manos vacías).
func equipar(id: String) -> void:
	arma = id
	if _arma_malla:
		_arma_malla.queue_free()
		_arma_malla = null
	if id == "" or _mano == null:
		return
	_arma_malla = MeshInstance3D.new()
	_arma_malla.mesh = ModelosObjetos.malla(id)
	_mano.add_child(_arma_malla)


# ---------------------------------------------------------------- lógica

func _physics_process(delta: float) -> void:
	_recarga_volteretta = maxf(_recarga_volteretta - delta, 0.0)
	_t_aturdido = maxf(_t_aturdido - delta, 0.0)

	if _t_dormido > 0.0:
		_t_dormido -= delta
		if _t_dormido <= 0.0:
			_despertar()

	var en_suelo := is_on_floor()
	if not en_suelo:
		velocity += get_gravity() * delta * (GRAVEDAD_CAIDA if velocity.y < 0.0 else 1.0)

	var dir := Vector3.ZERO
	if not es_muneco and _t_dormido <= 0.0:
		dir = _direccion_entrada()
		if Input.is_action_just_pressed("saltar") and en_suelo and _t_volteretta <= 0.0 and _t_aturdido <= 0.0:
			velocity.y = FUERZA_SALTO
			_estirar(Vector3(0.85, 1.2, 0.85))
		if Input.is_action_just_pressed("esquivar") and en_suelo and _recarga_volteretta <= 0.0 and _t_volteretta <= 0.0:
			_empezar_volteretta(dir)
		if Input.is_action_just_pressed("atacar") and _t_ataque <= 0.0 and _t_volteretta <= 0.0 and _t_aturdido <= 0.0:
			_empezar_ataque()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if _t_volteretta > 0.0:
		_t_volteretta -= delta
		# Arranca rápido y frena al final, como una voltereta de verdad
		var p := 1.0 - _t_volteretta / DUR_VOLTERETA
		horizontal = _dir_volteretta * VEL_VOLTERETA * lerpf(1.15, 0.35, p)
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

	if global_position.y < -10.0:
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


func mirar_hacia(punto: Vector3) -> void:
	var hacia := punto - global_position
	_orientacion = atan2(-hacia.x, -hacia.z)


func _empezar_volteretta(dir: Vector3) -> void:
	_dir_volteretta = dir.normalized() if dir.length() > 0.1 else direccion_frente()
	_orientacion = atan2(-_dir_volteretta.x, -_dir_volteretta.z)
	_t_volteretta = DUR_VOLTERETA
	_recarga_volteretta = RECARGA_VOLTERETA
	_t_ataque = 0.0


func esta_rodando() -> bool:
	return _t_volteretta > 0.0


func atacar() -> void:
	if _t_ataque <= 0.0 and _t_volteretta <= 0.0 and _t_aturdido <= 0.0 and _t_dormido <= 0.0:
		_empezar_ataque()


func _empezar_ataque() -> void:
	_t_ataque = DUR_ATAQUE
	_impacto_hecho = false
	var rival := _buscar_rival()
	if rival:
		mirar_hacia(rival.global_position)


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
	if not golpes_activos:
		return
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
	_etiqueta_sueno.visible = sueno > 0.0 or esta_dormido()
	_etiqueta_sueno.text = "Zzz" if esta_dormido() else "Sueño %d" % int(sueno)
	_etiqueta_sueno.modulate = Color(1, 1, 1).lerp(Color(0.6, 0.65, 1.0), sueno / 100.0)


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


## Punto más bajo del modelo (lo usan las pruebas de la voltereta).
func punto_mas_bajo() -> float:
	var minimo := INF
	for mi in _modelo.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var malla := m.mesh as ArrayMesh
		if malla == null or malla.get_surface_count() == 0 or not m.is_visible_in_tree():
			continue
		var verts: PackedVector3Array = malla.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var t := m.global_transform
		for k in range(0, verts.size(), 3):
			minimo = minf(minimo, (t * verts[k]).y)
	return minimo - global_position.y


func _animar(delta: float, en_suelo: bool) -> void:
	_modelo.rotation.y = _orientacion
	var vel_h := Vector2(velocity.x, velocity.z).length()
	var suave := 1.0 - exp(-16.0 * delta)
	var ahora := Time.get_ticks_msec() * 0.001

	# Dormido: tumbado boca arriba
	if _t_dormido > 0.0:
		_rodar.rotation.x = lerpf(_rodar.rotation.x, PI * 0.5, suave)
		_rodar.position.y = lerpf(_rodar.position.y, 0.32, suave)
		_brazos_a(0.2, 0.2, 0.9, suave)
		return

	# Voltereta: se encoge en bola, gira sobre el centro del cuerpo y se levanta
	if _t_volteretta > 0.0:
		var p := 1.0 - _t_volteretta / DUR_VOLTERETA
		# Se encoge antes de girar y solo se estira cuando ya ha dado la vuelta entera
		var encogido := clampf(minf(p / 0.12, (1.0 - p) / 0.15), 0.0, 1.0)
		var giro := clampf((p - 0.12) / 0.73, 0.0, 1.0)
		giro = giro * giro * (3.0 - 2.0 * giro)
		_rodar.rotation.x = -TAU * giro
		_rodar.position.y = lerpf(ALTURA_PIVOTE, _radio_bola, encogido)
		_rodar.scale = Vector3.ONE.lerp(ESCALA_BOLA, encogido)
		_raiz.position = Vector3(0, -ALTURA_PIVOTE, 0).lerp(_raiz_bola, encogido)
		_postura_bola(encogido)
		_mano.visible = false
		_no_atravesar_suelo()
		return
	_mano.visible = true
	_rodar.rotation.x = lerpf(wrapf(_rodar.rotation.x, -PI, PI), 0.0, suave)
	_rodar.position.y = lerpf(_rodar.position.y, ALTURA_PIVOTE, suave)
	_rodar.scale = _rodar.scale.lerp(Vector3.ONE, suave)
	_raiz.position = _raiz.position.lerp(Vector3(0, -ALTURA_PIVOTE, 0), suave)
	_cabeza.rotation.x = lerpf(_cabeza.rotation.x, 0.0, suave)

	# Pasos
	var marcha := clampf(vel_h / VELOCIDAD, 0.0, 1.0)
	if en_suelo and vel_h > 0.3:
		_t_paso += delta * (6.0 + vel_h * 1.4)
	else:
		_t_paso = lerpf(_t_paso, roundf(_t_paso / PI) * PI, suave)
	var balanceo := sin(_t_paso) * marcha
	if en_suelo:
		_pierna_izq.rotation.x = lerpf(_pierna_izq.rotation.x, balanceo * 0.8, suave * 2.0)
		_pierna_der.rotation.x = lerpf(_pierna_der.rotation.x, -balanceo * 0.8, suave * 2.0)
	else:
		_pierna_izq.rotation.x = lerpf(_pierna_izq.rotation.x, 0.6, suave)
		_pierna_der.rotation.x = lerpf(_pierna_der.rotation.x, -0.3, suave)
	var respira := sin(ahora * 2.4 + _fase_reposo) * 0.012 * (1.0 - marcha)
	_cuerpo.position.y = 0.95 + absf(sin(_t_paso)) * 0.06 * marcha + respira
	_cuerpo.rotation.x = lerpf(_cuerpo.rotation.x, -0.12 * marcha, suave)

	# Aturdido: se tambalea
	if _t_aturdido > 0.0:
		_cuerpo.rotation.z = sin(ahora * 30.0) * 0.25
	else:
		_cuerpo.rotation.z = lerpf(_cuerpo.rotation.z, 0.0, suave)

	# Almohadazo: el brazo sube por detrás de la cabeza y baja de golpe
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
		_brazo_izq.rotation.x = lerpf(_brazo_izq.rotation.x, -0.4, suave)
		_cuerpo.rotation.y = lerpf(0.0, -0.35, sin(p * PI))
	else:
		_cuerpo.rotation.y = lerpf(_cuerpo.rotation.y, 0.0, suave)
		var abiertos := 1.0 if not en_suelo else 0.12
		_brazos_a(balanceo * 0.6 + 0.35, -balanceo * 0.6, abiertos, suave)


## Si algún punto del modelo queda bajo el suelo durante la voltereta, sube el cuerpo lo justo.
func _no_atravesar_suelo() -> void:
	var minimo := INF
	var base := global_position.y
	for par in _muestras:
		var m: MeshInstance3D = par[0]
		var t := m.global_transform
		for v in (par[1] as PackedVector3Array):
			minimo = minf(minimo, (t * v).y - base)
	if minimo < 0.01:
		_rodar.position.y += 0.01 - minimo


func _brazos_a(derecho: float, izquierdo: float, apertura: float, suave: float) -> void:
	_brazo_der.rotation.x = lerpf(_brazo_der.rotation.x, derecho, suave)
	_brazo_izq.rotation.x = lerpf(_brazo_izq.rotation.x, izquierdo, suave)
	_brazo_der.rotation.z = lerpf(_brazo_der.rotation.z, apertura, suave)
	_brazo_izq.rotation.z = lerpf(_brazo_izq.rotation.z, -apertura, suave)
