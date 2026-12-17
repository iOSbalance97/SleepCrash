class_name Personaje
extends CharacterBody3D
## Muñeco en pijama. Estados (fase 3):
##   DESPIERTO: anda, salta, hace la voltereta y da almohadazos. Los golpes suben el sueño.
##   GROGUI:    al llegar a 100 de sueño. Se tambalea 4 s; otro golpe lo duerme.
##              Si aguanta (o machaca «¡Despierta!») vuelve con 70 de sueño.
##   DORMIDO:   sale volando como un muñeco de trapo y acaba en un saco de dormir.
##   SONAMBULO: un fantasma sale del saco. No puede golpear, pero empuja cosas y ronca.
##
## Jerarquía del modelo:
##   _modelo (hacia donde mira) -> _rodar (pivote de la voltereta) -> _raiz
##     -> piernas, _cuerpo -> torso, cabeza, brazos -> antebrazos -> mano

signal estado_cambiado(nuevo: int)
## Se emite al quedar eliminado. por = quien lo eliminó (el enemigo, un jugador o null)
signal eliminado(victima: Personaje, por: Node)
## Para la sensación de impacto (micro-pausa, sacudida, vibración)
signal golpe_acertado(fuerte: bool)
signal golpe_recibido(fuerte: bool)

enum Estado { DESPIERTO, GROGUI, DORMIDO, SONAMBULO }

const VELOCIDAD := 6.2          # velocidad máxima (corriendo)
const VEL_ANDAR := 2.4          # joystick poco empujado
const VEL_CORRER := 6.2         # joystick a fondo
const ACELERACION := 32.0
const FRENADO := 26.0
const CONTROL_AIRE := 0.45
const FUERZA_SALTO := 5.2
const GRAVEDAD_CAIDA := 1.7
const VEL_VOLTERETA := 9.0
const DUR_VOLTERETA := 0.5
const RECARGA_VOLTERETA := 0.9
## Combo de tres golpes: derecha, revés y uno por encima que empuja más.
## carga/suelta: fracciones del golpe donde termina la carga y donde termina el latigazo.
## r/l: [brazo X, brazo Z, antebrazo X] del brazo derecho/izquierdo; ty: giro del torso; inc: inclinación.
const GOLPES := {
	"derecha": {"dur": 0.36, "carga": 0.32, "suelta": 0.62, "sueno": 5.0, "empuje": 6.5, "lado": -1.0, "embestida": 1.6,
		"ini": {"r": [1.2, 1.25, 0.7], "l": [0.7, -0.25, 0.6], "ty": -0.6, "inc": 0.05},
		"fin": {"r": [1.35, -0.75, 0.15], "l": [-0.3, -0.5, 0.4], "ty": 0.6, "inc": -0.15}},
	"reves": {"dur": 0.36, "carga": 0.32, "suelta": 0.62, "sueno": 5.0, "empuje": 6.5, "lado": 1.0, "embestida": 1.6,
		"ini": {"r": [1.35, -0.9, 1.6], "l": [0.2, -0.6, 0.4], "ty": 0.55, "inc": 0.05},
		"fin": {"r": [1.25, 1.35, 0.05], "l": [0.5, -0.2, 0.6], "ty": -0.6, "inc": -0.12}},
	"encima": {"dur": 0.5, "carga": 0.36, "suelta": 0.58, "sueno": 9.0, "empuje": 11.0, "lado": 0.0, "embestida": 2.6,
		"ini": {"r": [3.0, 0.5, 1.9], "l": [0.9, -0.35, 0.7], "ty": -0.5, "inc": 0.2},
		"fin": {"r": [0.3, -0.2, 0.0], "l": [-0.7, -0.2, 0.3], "ty": 0.55, "inc": -0.45}},
}
const COMBO := ["derecha", "reves", "encima"]
const VENTANA_COMBO := 0.45
const DUR_ATAQUE := 0.5
const ALCANCE := 1.5
const SUENO_ALMOHADA := 8.0
const EMPUJE_ALMOHADA := 6.5
const RADIO_AUTOAPUNTADO := 3.2
const ALTURA_PIVOTE := 0.55

# Sueño
const SUENO_MAX := 100.0
const ESPERA_RECUPERAR := 5.0
const RECUPERACION := 2.0
const DUR_GROGUI := 4.0
const SUENO_TRAS_GROGUI := 70.0
const DESPIERTA_POR_TOQUE := 0.3
const VEL_GROGUI := 0.4
# Sonámbulo
const VEL_SONAMBULO := 0.7
const RECARGA_RONQUIDO := 20.0
const SUENO_RONQUIDO := 6.0
const ALCANCE_RONQUIDO := 4.5
const VUELTA_BOT := 15.0
const RECARGA_BUU := 12.0
const SUENO_BUU := 4.0
const VENTANA_VOLVER := 5.0

## En práctica cualquiera remata a un grogui; en la partida solo quien lo tumbó (o el enemigo).
static var remate_libre := true
## Evento «¡Almohadas dobles!»: multiplica el sueño y el empuje de los golpes
static var multiplicador_golpes := 1.0

@export var nombre := "Jugador"
@export var skin := "dormilon"
@export var es_muneco := false
@export var mostrar_etiqueta := true
@export var golpes_activos := true
## "" = quieto (o controlado por el jugador), "sparring" = rival lento que ataca, "bot" = jugador de la IA
@export var ia := ""
## Dificultad de la IA (0 = muy fácil, 1 = normal)
var dificultad := 0.2
var puede_actuar := true

var camara: CamaraTercera
var objetivo_fijado: Personaje
var objetivo_ia: Personaje
## ia = "guion": lo mueve un guion (escenas de la pantalla de inicio)
var guion_dir := Vector3.ZERO
var guion_atacar := false
var _golpe_pedido := false

# Jugarretas, escondites y el saco
const ALCANCE_AGARRE := 1.6
const MAX_AGARRE := 2.6
const VEL_LANZAMIENTO := 10.5
const SUENO_LANZAMIENTO := 12.0
const MAX_ESCONDIDO := 14.0
var _agarrando: Personaje = null
var _agarrado_por: Personaje = null
var _t_agarre := 0.0
var _forcejeo := 0.0
var _t_lanzado := 0.0
var _en_saco: Node3D = null
var _escondite: Dictionary = {}
var _t_escondido := 0.0
var _t_trampa := 0.0
var _lanzar_hacia := Vector3.INF
var sueno := 0.0
var estado := Estado.DESPIERTO
var arma := "almohada"

var _modelo: Node3D
var _rodar: Node3D
var _raiz: Node3D
var _cuerpo: Node3D
var _cabeza: Node3D
var _brazo_izq: Node3D
var _brazo_der: Node3D
var _ante_izq: Node3D
var _ante_der: Node3D
var _pierna_izq: Node3D
var _pierna_der: Node3D
var _mano: Node3D
var _arma_malla: MeshInstance3D
var _etiqueta: Label3D
var _estrellas: Node3D

var _t_paso := 0.0
var _t_ataque := 0.0
var _impacto_hecho := false
var _embestida_hecha := false
var _t_volteretta := 0.0
var _recarga_volteretta := 0.0
var _dir_volteretta := Vector3.FORWARD
var _t_aturdido := 0.0
var _t_sin_golpes := 99.0
var _t_grogui := 0.0
var _t_estado := 0.0
var _recarga_ronquido := 0.0
var _recarga_buu := 0.0
var _t_frenado := 0.0
var _t_ruido := 0.0
var _golpe := "derecha"
var _combo := 0
var _t_desde_golpe := 9.0
var _dur_golpe := 0.36
var _tumbado_por: Node = null
var _t_grogui_inicio := -100.0
var vuelta_usada := false
var _capturado := false
var _orientacion := 0.0
var _origen := Vector3.ZERO
var _fase := randf() * TAU
var _vel_anterior := Vector3.ZERO

# Muelles de los brazos (cuelgan y se balancean con inercia). Índice 0 = izquierdo, 1 = derecho.
var _bx := [0.0, 0.0]
var _bvx := [0.0, 0.0]
var _bz := [0.0, 0.0]
var _bvz := [0.0, 0.0]
var _ax := [0.0, 0.0]
var _avx := [0.0, 0.0]

# Muñeco de trapo y saco
var _trapo: RigidBody3D
var _saco: Node3D

# IA
var _t_ia := 0.0
var _dir_ia := Vector3.ZERO
var _recarga_ia := 1.0
var _t_atascado := 0.0
var _ruta := PackedVector3Array()
var _destino_ruta := Vector3.INF
var _t_ruta := 0.0
var _t_decision := 0.0
var _plan := ""
var _destino := Vector3.ZERO
var _victima: Personaje = null
var _t_rodeo := 0.0
var _lado_rodeo := 1.0

# Voltereta: centro y radio de la "bola" del personaje encogido (se miden al crearlo)
var _raiz_bola := Vector3.ZERO
var _radio_bola := 0.6
var _muestras: Array = []
const ESCALA_BOLA := Vector3(0.88, 0.84, 0.88)

static var _material_fantasma: ShaderMaterial


func _ready() -> void:
	_configurar_colision(Estado.DESPIERTO)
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
		_etiqueta = Label3D.new()
		_etiqueta.position.y = 2.45
		_etiqueta.font = Estilo.fuente_texto(true)
		_etiqueta.font_size = 44
		_etiqueta.outline_size = 14
		_etiqueta.outline_modulate = Color(0.12, 0.09, 0.17)
		_etiqueta.pixel_size = 0.006
		_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		# Que no tape la pantalla cuando está pegado a la cámara
		_etiqueta.visibility_range_begin = 2.8
		_etiqueta.visibility_range_end = 14.0
		add_child(_etiqueta)
	_actualizar_etiqueta()


func _configurar_colision(e: int) -> void:
	match e:
		Estado.SONAMBULO:
			collision_layer = Estilo.CAPA_SONAMBULOS
			collision_mask = Estilo.CAPA_MUNDO | Estilo.CAPA_OBJETOS
		Estado.DORMIDO:
			collision_layer = 0
			collision_mask = Estilo.CAPA_MUNDO
		_:
			collision_layer = Estilo.CAPA_PERSONAJES
			collision_mask = Estilo.CAPA_MUNDO | Estilo.CAPA_PERSONAJES | Estilo.CAPA_OBJETOS | Estilo.CAPA_ENEMIGO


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
	_ante_izq = _pieza(_brazo_izq, m["antebrazo_izq"], Vector3(0, ModelosPersonajes.CODO, 0))
	_ante_der = _pieza(_brazo_der, m["antebrazo_der"], Vector3(0, ModelosPersonajes.CODO, 0))
	_mano = Node3D.new()
	_mano.position = Vector3(0, -0.3, -0.02)
	_mano.rotation.x = PI * 0.8
	_ante_der.add_child(_mano)
	_calibrar_voltereta()
	equipar(arma)

	# Estrellitas del grogui
	_estrellas = Node3D.new()
	_estrellas.position = Vector3(0, 0.5, 0)
	_estrellas.visible = false
	_cabeza.add_child(_estrellas)
	var c := Constructor.new()
	c.cilindro(Vector3.ZERO, 0.08, 0.03, Color(1.0, 0.88, 0.3), Constructor.Patron.LISO, 0.01, 5, Vector3(PI * 0.5, 0, 0))
	var estrella := c.malla()
	for k in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = estrella
		var a := TAU * k / 3.0
		mi.position = Vector3(cos(a) * 0.38, 0, sin(a) * 0.38)
		_estrellas.add_child(mi)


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


## Postura encogida de la voltereta (encogido de 0 a 1).
func _postura_bola(encogido: float) -> void:
	_cuerpo.rotation = Vector3(lerpf(0.0, -0.95, encogido), 0, 0)
	_cabeza.rotation = Vector3(lerpf(0.0, -0.6, encogido), 0, 0)
	_pierna_izq.rotation = Vector3(lerpf(0.0, 2.0, encogido), 0, 0)
	_pierna_der.rotation = Vector3(lerpf(0.0, 2.0, encogido), 0, 0)
	_brazo_der.rotation = Vector3(lerpf(0.3, 1.5, encogido), 0, 0.15)
	_brazo_izq.rotation = Vector3(lerpf(0.3, 1.5, encogido), 0, -0.15)
	_ante_der.rotation = Vector3(lerpf(0.2, 1.3, encogido), 0, 0)
	_ante_izq.rotation = Vector3(lerpf(0.2, 1.3, encogido), 0, 0)


## Mide el modelo encogido: dónde queda su centro y qué radio tiene al girar sobre X.
## Así la voltereta rueda sobre ese centro y nunca atraviesa el suelo.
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
	_postura_bola(0.0)
	_rodar.scale = Vector3.ONE
	_raiz.position = Vector3(0, -ALTURA_PIVOTE, 0)


# ---------------------------------------------------------------- lógica

func _physics_process(delta: float) -> void:
	_t_estado += delta
	_recarga_volteretta = maxf(_recarga_volteretta - delta, 0.0)
	_recarga_ronquido = maxf(_recarga_ronquido - delta, 0.0)
	_recarga_buu = maxf(_recarga_buu - delta, 0.0)
	_t_aturdido = maxf(_t_aturdido - delta, 0.0)
	_t_frenado = maxf(_t_frenado - delta, 0.0)
	_t_sin_golpes += delta
	_t_desde_golpe += delta

	if estado == Estado.DORMIDO:
		_proceso_dormido()
		return

	# Recuperar sueño poco a poco si nadie te pega
	if estado == Estado.DESPIERTO and _t_sin_golpes > ESPERA_RECUPERAR and sueno > 0.0:
		sueno = maxf(sueno - RECUPERACION * delta, 0.0)
		_actualizar_etiqueta()

	_t_trampa = maxf(_t_trampa - delta, 0.0)
	_t_lanzado = maxf(_t_lanzado - delta, 0.0)
	if _en_saco:
		_proceso_en_saco(delta)
		return

	if estado == Estado.GROGUI and _agarrado_por == null:
		_t_grogui -= delta
		if _t_grogui <= 0.0:
			_salir_de_grogui()

	if _agarrado_por:
		_proceso_agarrado(delta)
		return
	if not _escondite.is_empty():
		_proceso_escondido(delta)
		return

	# Los rivales de práctica vuelven a estar despiertos al rato
	if estado == Estado.SONAMBULO and es_muneco and ia != "bot" and _t_estado > VUELTA_BOT:
		revivir(true)
		return

	var en_suelo := is_on_floor()
	if not en_suelo:
		var g := get_gravity() * (GRAVEDAD_CAIDA if velocity.y < 0.0 else 1.0)
		if estado == Estado.SONAMBULO:
			g *= 0.4
		velocity += g * delta

	# Decidir qué quiere hacer (jugador o IA)
	var dir := Vector3.ZERO
	var quiere_atacar := false
	var quiere_saltar := false
	var quiere_rodar := false
	var quiere_agarrar := false
	if not puede_actuar:
		pass
	elif not es_muneco:
		dir = _direccion_entrada()
		quiere_atacar = Input.is_action_just_pressed("atacar")
		quiere_saltar = Input.is_action_just_pressed("saltar")
		quiere_rodar = Input.is_action_just_pressed("esquivar")
		quiere_agarrar = Input.is_action_just_pressed("agarrar")
	else:
		var decision := _pensar(delta)
		dir = decision[0]
		quiere_atacar = decision[1]
		if decision.size() > 2:
			quiere_saltar = decision[2]

	var factor := 1.0
	match estado:
		Estado.GROGUI:
			factor = VEL_GROGUI
			if quiere_atacar:
				_t_grogui -= DESPIERTA_POR_TOQUE
				_estirar(Vector3(1.1, 0.92, 1.1))
			quiere_atacar = false
			quiere_saltar = false
			quiere_rodar = false
		Estado.SONAMBULO:
			factor = VEL_SONAMBULO
			if quiere_atacar:
				roncar()
			if quiere_saltar:
				asustar()
			quiere_atacar = false
			quiere_saltar = false
			quiere_rodar = false
			_escalofrio()
	if _t_frenado > 0.0:
		factor *= 0.45
	if _agarrando:
		factor *= 0.6
		_t_agarre += delta
		if quiere_atacar or quiere_agarrar or _t_agarre > MAX_AGARRE:
			lanzar()
		quiere_atacar = false
		quiere_agarrar = false
		quiere_rodar = false
	if quiere_agarrar and estado == Estado.DESPIERTO:
		agarrar()

	if quiere_saltar and en_suelo and _t_volteretta <= 0.0 and _t_aturdido <= 0.0:
		velocity.y = FUERZA_SALTO
		_estirar(Vector3(0.85, 1.2, 0.85))
	if quiere_rodar and en_suelo and _recarga_volteretta <= 0.0 and _t_volteretta <= 0.0:
		_empezar_volteretta(dir)
	if quiere_atacar:
		atacar()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if _t_volteretta > 0.0:
		_t_volteretta -= delta
		var p := 1.0 - _t_volteretta / DUR_VOLTERETA
		horizontal = _dir_volteretta * VEL_VOLTERETA * lerpf(1.15, 0.35, p)
	elif _t_aturdido > 0.0:
		horizontal = horizontal.move_toward(Vector3.ZERO, FRENADO * 0.5 * delta)
	else:
		var empuje := minf(dir.length(), 1.0)
		var objetivo := Vector3.ZERO
		if empuje > 0.01:
			objetivo = dir / dir.length() * rapidez_para(empuje) * factor
		if _t_ataque > 0.0:
			objetivo *= 0.35
		var acel := (ACELERACION if dir != Vector3.ZERO else FRENADO) * (1.0 if en_suelo else CONTROL_AIRE)
		horizontal = horizontal.move_toward(objetivo, acel * delta)
		if dir.length() > 0.1 and _t_ataque <= 0.0:
			var giro := 14.0 if estado == Estado.DESPIERTO else 5.0
			_orientacion = lerp_angle(_orientacion, atan2(-dir.x, -dir.z), 1.0 - exp(-giro * delta))

	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var vel_previa := velocity
	move_and_slide()
	_empujar_objetos(vel_previa)

	# Correr hace ruido (el Hombre del Saco lo oye)
	if estado == Estado.DESPIERTO and Vector2(velocity.x, velocity.z).length() > VEL_ANDAR + 1.0:
		_t_ruido -= delta
		if _t_ruido <= 0.0:
			_t_ruido = 0.6
			hacer_ruido(global_position, 0.35)

	if _t_ataque > 0.0:
		_t_ataque -= delta
		var g: Dictionary = GOLPES[_golpe]
		var p_golpe := 1.0 - _t_ataque / _dur_golpe
		if not _embestida_hecha and p_golpe >= g["carga"]:
			# Paso adelante al soltar el golpe: le da peso
			_embestida_hecha = true
			velocity += direccion_frente() * float(g["embestida"])
		if not _impacto_hecho and p_golpe >= (float(g["carga"]) + float(g["suelta"])) * 0.5:
			_impacto_hecho = true
			_resolver_impacto()
		if _golpe_pedido and p_golpe >= float(g["suelta"]):
			_golpe_pedido = false
			atacar()
		elif _t_ataque <= 0.0:
			_t_desde_golpe = 0.0

	if global_position.y < -10.0:
		global_position = _origen
		velocity = Vector3.ZERO

	if _agarrando:
		_sujetar()

	_animar(delta, en_suelo)
	_vel_anterior = velocity


## Poco empujado = andar; a fondo = correr.
static func rapidez_para(empuje: float) -> float:
	return VEL_ANDAR * smoothstep(0.05, 0.45, empuje) + (VEL_CORRER - VEL_ANDAR) * smoothstep(0.7, 0.92, empuje)


func _direccion_entrada() -> Vector3:
	# Zona muerta pequeña: así se aprovecha todo el recorrido del joystick (andar / correr)
	var v := Input.get_vector("mover_izq", "mover_der", "mover_arriba", "mover_abajo", 0.12)
	if v == Vector2.ZERO:
		return Vector3.ZERO
	var yaw := camara.yaw if camara else 0.0
	return Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, yaw)


func direccion_frente() -> Vector3:
	return Vector3(-sin(_orientacion), 0.0, -cos(_orientacion))


func mirar_hacia(punto: Vector3) -> void:
	var hacia := punto - global_position
	_orientacion = atan2(-hacia.x, -hacia.z)


## Punto que sigue la cámara (el muñeco de trapo mientras vuela).
func punto_camara() -> Vector3:
	if _trapo and is_instance_valid(_trapo):
		return _trapo.global_position
	return global_position


func esta_rodando() -> bool:
	return _t_volteretta > 0.0


func esta_dormido() -> bool:
	return estado == Estado.DORMIDO


## Despierto o grogui: se le puede golpear para sumar sueño.
func esta_en_juego() -> bool:
	return estado == Estado.DESPIERTO or estado == Estado.GROGUI


func fraccion_grogui() -> float:
	return clampf(_t_grogui / DUR_GROGUI, 0.0, 1.0)


func fraccion_ronquido() -> float:
	return 1.0 - _recarga_ronquido / RECARGA_RONQUIDO


func _empezar_volteretta(dir: Vector3) -> void:
	_dir_volteretta = dir.normalized() if dir.length() > 0.1 else direccion_frente()
	_orientacion = atan2(-_dir_volteretta.x, -_dir_volteretta.z)
	_t_volteretta = DUR_VOLTERETA
	_recarga_volteretta = RECARGA_VOLTERETA
	_t_ataque = 0.0


func atacar() -> void:
	if estado != Estado.DESPIERTO or _t_volteretta > 0.0 or _t_aturdido > 0.0:
		return
	if _t_ataque > 0.0:
		# Se puede encadenar en la recuperación del golpe anterior
		var g: Dictionary = GOLPES[_golpe]
		if 1.0 - _t_ataque / _dur_golpe < float(g["suelta"]):
			_golpe_pedido = true   # se guarda y sale en cuanto se pueda
			return
		_combo = (_combo + 1) % COMBO.size()
	elif _t_desde_golpe < VENTANA_COMBO:
		_combo = (_combo + 1) % COMBO.size()
	else:
		_combo = 0
	_golpe_pedido = false
	_golpe = COMBO[_combo]
	_dur_golpe = float(GOLPES[_golpe]["dur"])
	_t_ataque = _dur_golpe
	_impacto_hecho = false
	_embestida_hecha = false
	hacer_ruido(global_position, 0.25)
	Sonido.efecto("zas", global_position, 1.0 + 0.08 * _combo, 0.6)
	var rival := _buscar_rival()
	if rival:
		mirar_hacia(rival.global_position)


## Nombre del golpe en curso ("derecha", "reves", "encima") o "" si no está golpeando.
func golpe_actual() -> String:
	return _golpe if _t_ataque > 0.0 else ""


## Avisa a quien escuche (el Hombre del Saco) de un ruido en ese punto.
func hacer_ruido(punto: Vector3, fuerza: float) -> void:
	get_tree().call_group("oyentes", "oir", punto, fuerza, self)


## Rival al que orientar el golpe: el fijado o el más cercano delante.
func _buscar_rival() -> Personaje:
	if objetivo_fijado and is_instance_valid(objetivo_fijado) and objetivo_fijado.esta_en_juego() \
			and objetivo_fijado.global_position.distance_to(global_position) < RADIO_AUTOAPUNTADO * 1.5:
		return objetivo_fijado
	var mejor: Personaje = null
	var mejor_puntos := -INF
	var frente := direccion_frente()
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == self or not p.esta_en_juego():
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
	consulta.collision_mask = Estilo.CAPA_PERSONAJES | Estilo.CAPA_OBJETOS | Estilo.CAPA_SONAMBULOS | Estilo.CAPA_ENEMIGO
	consulta.exclude = [get_rid()]
	var g: Dictionary = GOLPES[_golpe]
	# Derecha empuja hacia tu izquierda, revés hacia tu derecha, por encima hacia delante
	var lateral := frente.cross(Vector3.UP) * float(g["lado"])
	var empuje := (frente * (1.0 - absf(float(g["lado"])) * 0.4) + lateral * 0.8).normalized() * float(g["empuje"]) + Vector3(0, 2.5 if _golpe != "encima" else 5.0, 0)
	var acerto := false
	var fuerte := _golpe == "encima"
	for r in get_world_3d().direct_space_state.intersect_shape(consulta, 16):
		var c: Object = r["collider"]
		if c is RigidBody3D:
			(c as RigidBody3D).apply_central_impulse((empuje * 0.8) * (c as RigidBody3D).mass)
			acerto = true
		elif c is Node3D and c.has_method("recibir_golpe"):
			if not _hay_vision(c as Node3D):
				continue
			c.recibir_golpe(self, empuje * (1.0 + (multiplicador_golpes - 1.0) * 0.5), float(g["sueno"]) * multiplicador_golpes)
			hacer_ruido((c as Node3D).global_position, 1.0 if fuerte else 0.7)
			acerto = true
	if acerto:
		Estilo.plumas(get_parent(), centro)
		var textos := ["¡ZAS!", "¡PLOF!", "¡PAF!"] if not fuerte else ["¡WHAM!", "¡PUM!"]
		Estilo.onomatopeya(get_parent(), centro + Vector3(0, 0.6, 0), textos.pick_random())
		Sonido.efecto("golpe", centro, 0.85 if fuerte else 1.05)
		golpe_acertado.emit(fuerte)


## Que no haya una pared entre los dos (si no, el golpe atravesaría tabiques).
func _hay_vision(otro: Node3D) -> bool:
	var desde := global_position + Vector3(0, 1.0, 0)
	var hasta := otro.global_position + Vector3(0, 1.0, 0)
	var rayo := PhysicsRayQueryParameters3D.create(desde, hasta, Estilo.CAPA_MUNDO)
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


# ---------------------------------------------------------------- sueño y estados

func recibir_golpe(atacante: Node, empuje: Vector3, sueno_extra: float) -> void:
	if estado == Estado.DORMIDO or _t_volteretta > 0.0:
		return
	if estado == Estado.SONAMBULO:
		# A un sonámbulo el almohadazo solo lo aparta
		velocity = Vector3(empuje.x, 1.5, empuje.z) * 1.2
		_t_aturdido = 0.3
		return
	golpe_recibido.emit(empuje.length() > 7.0)
	if estado == Estado.GROGUI:
		# Solo te remata quien te tumbó (en práctica, cualquiera)
		if remate_libre or (atacante != null and atacante == _tumbado_por):
			_dormir(empuje, atacante)
		else:
			velocity = Vector3(empuje.x, 1.5, empuje.z)
			_t_aturdido = 0.3
		return
	velocity = Vector3(empuje.x, maxf(velocity.y, empuje.y), empuje.z)
	_t_aturdido = 0.35
	_t_ataque = 0.0
	_estirar(Vector3(1.25, 0.8, 1.25))
	# El golpe sacude los brazos
	_bvx[0] += randf_range(-8, 8)
	_bvx[1] += randf_range(-8, 8)
	_sumar_sueno(sueno_extra, atacante)


## Sueño que no viene de un almohadazo (ronquidos, objetos lanzados, arena...).
func recibir_sueno(cantidad: float, por: Node = null) -> void:
	if estado == Estado.GROGUI:
		if remate_libre:
			_dormir(Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)) * 2.0, por)
		return
	if estado != Estado.DESPIERTO:
		return
	_estirar(Vector3(1.1, 0.9, 1.1))
	_sumar_sueno(cantidad, por)


## Sueño poco a poco (nana del Hombre del Saco, habitaciones a oscuras), sin sacudidas.
func sumar_sueno_suave(cantidad: float, por: Node = null) -> void:
	if estado == Estado.DESPIERTO:
		_sumar_sueno(cantidad, por)


func _sumar_sueno(cantidad: float, por: Node = null) -> void:
	sueno = minf(sueno + cantidad, SUENO_MAX)
	_t_sin_golpes = 0.0
	if sueno >= SUENO_MAX:
		_tumbado_por = por
		_t_grogui_inicio = Time.get_ticks_msec() * 0.001
		_entrar_grogui()
	_actualizar_etiqueta()


## Quién te dejó grogui y hace cuántos segundos (para la vuelta de los sonámbulos).
func tumbado_por() -> Node:
	return _tumbado_por if estado == Estado.GROGUI else null


func segundos_en_grogui() -> float:
	return Time.get_ticks_msec() * 0.001 - _t_grogui_inicio


## El Hombre del Saco te atrapa (solo si estás grogui): directo a su saco.
func capturar(por: Node) -> bool:
	if estado != Estado.GROGUI:
		return false
	_en_saco = null
	_capturado = true
	_cambiar_estado(Estado.DORMIDO)
	sueno = SUENO_MAX
	velocity = Vector3.ZERO
	_t_ataque = 0.0
	objetivo_fijado = null
	_modelo.visible = false
	Estilo.plumas(get_parent(), global_position + Vector3(0, 1.0, 0))
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "¡AL SACO!", Color(1.0, 0.55, 0.45))
	Sonido.efecto("saco", global_position)
	eliminado.emit(self, por)
	return true


# ---------------------------------------------------------------- jugarretas

## Botón AGARRAR: agarra a quien tengas delante; si no hay nadie y hay un escondite, te escondes.
func agarrar() -> void:
	if not _escondite.is_empty():
		salir_del_escondite()
		return
	if _agarrando:
		lanzar()
		return
	if estado != Estado.DESPIERTO or _t_ataque > 0.0 or _t_volteretta > 0.0 or _t_aturdido > 0.0:
		return
	var presa := _presa_cercana()
	if presa:
		_agarrando = presa
		presa._agarrado_por = self
		presa._forcejeo = 0.0
		presa._t_ataque = 0.0
		presa._t_volteretta = 0.0
		_t_agarre = 0.0
		mirar_hacia(presa.global_position)
		Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.3, 0), "¡TE PILLÉ!", Color(1.0, 0.85, 0.4))
		Sonido.efecto("zas", global_position, 0.8)
		hacer_ruido(global_position, 0.4)
		return
	var casa := get_tree().get_first_node_in_group("casa")
	if casa:
		var e: Dictionary = casa.escondite_cercano(global_position)
		if not e.is_empty():
			esconderse(e)


func _presa_cercana() -> Personaje:
	var frente := direccion_frente()
	var mejor: Personaje = null
	var mejor_d := ALCANCE_AGARRE
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == self or not p.esta_en_juego() or p._agarrado_por or p._agarrando \
				or not p._escondite.is_empty() or p._en_saco or p.esta_rodando():
			continue
		var hacia := p.global_position - global_position
		hacia.y = 0.0
		var d := hacia.length()
		if d < mejor_d and (d < 0.8 or frente.dot(hacia / d) > 0.3) and _hay_vision(p):
			mejor_d = d
			mejor = p
	return mejor


## Qué haría ahora el botón AGARRAR (para su texto en pantalla).
func texto_agarrar() -> String:
	if not _escondite.is_empty():
		return "SALIR"
	if _agarrando:
		return "¡LANZAR!"
	if estado == Estado.DESPIERTO and _presa_cercana() == null:
		var casa := get_tree().get_first_node_in_group("casa")
		if casa and not casa.escondite_cercano(global_position).is_empty():
			return "ESCONDERSE"
	return "AGARRAR"


## Mantiene a la presa delante, en alto, pataleando.
func _sujetar() -> void:
	var p := _agarrando
	if p == null or not is_instance_valid(p) or p._agarrado_por != self:
		_agarrando = null
		return
	var frente := direccion_frente()
	p.global_position = global_position + frente * 0.8 + Vector3(0, 0.55, 0)
	p.velocity = Vector3.ZERO
	p._orientacion = _orientacion + PI


## Lanza a quien tienes agarrado hacia delante (o hacia donde diga la IA).
func lanzar() -> void:
	var p := _agarrando
	if p == null or not is_instance_valid(p):
		_agarrando = null
		return
	var dir := direccion_frente()
	if _lanzar_hacia != Vector3.INF:
		var h := _lanzar_hacia - global_position
		h.y = 0.0
		if h.length() > 0.1:
			dir = h.normalized()
		_lanzar_hacia = Vector3.INF
	_soltar(false)
	p.global_position = global_position + dir * 1.0 + Vector3(0, 0.7, 0)
	p.velocity = dir * VEL_LANZAMIENTO + Vector3(0, 5.5, 0)
	p._t_aturdido = 0.9
	p._t_lanzado = 1.2
	p._estirar(Vector3(0.8, 1.3, 0.8))
	p._sumar_sueno(SUENO_LANZAMIENTO * multiplicador_golpes, self)
	p.golpe_recibido.emit(true)
	golpe_acertado.emit(true)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.4, 0), "¡ALLÁ VA!", Color(1.0, 0.7, 0.35))
	Sonido.efecto("zas", global_position, 0.7, 1.0)
	hacer_ruido(global_position, 0.8)


## Suelta a la presa (si se escapa, el que agarraba se queda un momento tonto).
func _soltar(se_escapa: bool) -> void:
	var p := _agarrando
	_agarrando = null
	_t_agarre = 0.0
	if p and is_instance_valid(p):
		p._agarrado_por = null
		p._forcejeo = 0.0
		if se_escapa:
			p.velocity = -direccion_frente() * -3.0 + Vector3(0, 3.0, 0)
			Estilo.onomatopeya(get_parent(), p.global_position + Vector3(0, 2.2, 0), "¡ME ESCAPO!", Color(0.6, 1.0, 0.6))
			_t_aturdido = 0.6


## Agarrado: patalea (machacar ATACAR para escapar).
func _proceso_agarrado(delta: float) -> void:
	if _agarrado_por == null or not is_instance_valid(_agarrado_por) or _agarrado_por._agarrando != self:
		_agarrado_por = null
		return
	var forcejea := false
	if not es_muneco and puede_actuar:
		forcejea = Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("saltar") or Input.is_action_just_pressed("agarrar")
	elif es_muneco and estado == Estado.DESPIERTO:
		forcejea = randf() < (0.025 + 0.04 * dificultad)
	if forcejea and estado == Estado.DESPIERTO:
		_forcejeo += 0.22
		_estirar(Vector3(1.15, 0.9, 1.15))
	if _forcejeo >= 1.0:
		_agarrado_por._soltar(true)
		return
	_animar(delta, false)


# ---------------------------------------------------------------- escondites

func esconderse(e: Dictionary) -> void:
	_escondite = e
	e["ocupante"] = self
	_t_escondido = 0.0
	velocity = Vector3.ZERO
	global_position = e["oculto"]
	_modelo.visible = false
	if _etiqueta:
		_etiqueta.visible = false
	collision_layer = 0
	collision_mask = 0
	Estilo.plumas(get_parent(), e["entrada"] + Vector3(0, 0.6, 0))
	Sonido.efecto("zas", e["entrada"], 1.3, 0.5)


func salir_del_escondite() -> void:
	if _escondite.is_empty():
		return
	var e := _escondite
	_escondite = {}
	if e.get("ocupante") == self:
		e["ocupante"] = null
	global_position = e["entrada"] + Vector3(0, 0.1, 0)
	mirar_hacia(e["entrada"] * 2.0 - e["oculto"])
	_modelo.visible = true
	if _etiqueta:
		_etiqueta.visible = mostrar_etiqueta
	_configurar_colision(estado)
	_estirar(Vector3(0.85, 1.2, 0.85))


func esta_escondido() -> bool:
	return not _escondite.is_empty()


## Escondido no te ven, pero el escondite da gustito y entra sueño; si el Saco
## husmea justo al lado, te encuentra.
func _proceso_escondido(delta: float) -> void:
	_t_escondido += delta
	sueno = minf(sueno + 1.3 * delta, SUENO_MAX - 1.0)
	_actualizar_etiqueta()
	var salir := false
	if puede_actuar and not es_muneco:
		salir = Input.is_action_just_pressed("agarrar") or Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("saltar")
	if es_muneco and _t_escondido > 7.0 and randf() < 0.02:
		salir = true
	if salir or _t_escondido > MAX_ESCONDIDO:
		salir_del_escondite()


## El Hombre del Saco te saca del escondite: susto y grogui.
func descubierto(por: Node) -> void:
	if _escondite.is_empty():
		return
	salir_del_escondite()
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.3, 0), "¡TE ENCONTRÉ!", Color(1.0, 0.5, 0.4))
	_sumar_sueno(SUENO_MAX, por)


# ---------------------------------------------------------------- el saco

## El Hombre del Saco te mete en el saco: tienes unos segundos para que te rescaten.
func meter_en_saco(por: Node3D) -> void:
	if _agarrado_por:
		_agarrado_por._soltar(false)
	_en_saco = por
	velocity = Vector3.ZERO
	_modelo.visible = false
	_estrellas.visible = false
	collision_layer = 0
	collision_mask = 0
	if _etiqueta:
		_etiqueta.text = "¡SOCORRO!"
		_etiqueta.visible = true
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "¡SOCORRO!", Color(1.0, 0.6, 0.5))
	Sonido.efecto("saco", global_position)


func en_el_saco() -> bool:
	return _en_saco != null


func _proceso_en_saco(_delta: float) -> void:
	if not is_instance_valid(_en_saco):
		_en_saco = null
		return
	global_position = _en_saco.global_position + Vector3(0, 0.3, 0)


## ¡Rescatado! Sale del saco algo dormido pero en juego.
func liberar() -> void:
	if _en_saco == null:
		return
	var desde := _en_saco.global_position
	_en_saco = null
	_modelo.visible = true
	_t_grogui = 0.0
	_salir_de_grogui()
	sueno = 55.0
	var lado := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	global_position = desde + lado * 1.3 + Vector3(0, 0.6, 0)
	velocity = lado * 4.0 + Vector3(0, 5.0, 0)
	if _etiqueta:
		_etiqueta.visible = mostrar_etiqueta
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.3, 0), "¡LIBRE!", Color(0.6, 1.0, 0.6))


# ---------------------------------------------------------------- trampas

## Devuelve true si la trampa hizo efecto.
func pisar_trampa(tipo: String, donde: Vector3) -> bool:
	if estado == Estado.DORMIDO or _agarrado_por or _en_saco:
		return false
	match tipo:
		"trampolin":
			velocity.y = 10.5
			_estirar(Vector3(0.75, 1.35, 0.75))
			Estilo.onomatopeya(get_parent(), donde + Vector3(0, 1.4, 0), "¡BOING!", Color(1.0, 0.6, 0.85))
			Sonido.efecto("boing", donde)
			return true
		"bloques":
			if estado != Estado.DESPIERTO or _t_trampa > 0.0 or esta_rodando():
				return false
			_t_trampa = 1.5
			velocity.y = 4.0
			frenar(0.9)
			_sumar_sueno(3.0)
			hacer_ruido(global_position, 1.0)
			Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "¡AY, AY, AY!", Color(1.0, 0.5, 0.4))
			Sonido.efecto("golpe", donde, 1.6, 0.7)
			return true
		"platano":
			if estado != Estado.DESPIERTO or _t_trampa > 0.0:
				return false
			_t_trampa = 1.5
			var frente := direccion_frente()
			velocity = frente * 7.5 + Vector3(0, 4.0, 0)
			_t_aturdido = 1.1
			_t_ataque = 0.0
			_sumar_sueno(6.0)
			hacer_ruido(global_position, 0.8)
			_empezar_volteretta(frente)
			Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "¡ZIUUUM!", Color(1.0, 0.9, 0.35))
			Sonido.efecto("resbalon", donde)
			return true
		"cafe":
			if estado == Estado.SONAMBULO:
				return false
			sueno = maxf(sueno - 45.0, 0.0)
			if estado == Estado.GROGUI:
				_t_grogui = 0.0
			_actualizar_etiqueta()
			Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "¡CAFÉ!", Color(0.9, 0.7, 0.45))
			Sonido.efecto("cafe", donde)
			return true
	return false


## Te frenan un momento (escalofrío al atravesar un sonámbulo).
func frenar(segundos: float) -> void:
	if estado == Estado.DESPIERTO:
		_t_frenado = maxf(_t_frenado, segundos)


## Susto de un sonámbulo: te quedas tieso, te echa hacia atrás y te da algo de sueño.
func recibir_susto(por: Node, desde: Vector3) -> void:
	if estado != Estado.DESPIERTO or _t_volteretta > 0.0:
		return
	var lejos := global_position - desde
	lejos.y = 0.0
	velocity = lejos.normalized() * 4.0 + Vector3(0, 3.0, 0)
	_t_aturdido = 0.8
	_t_ataque = 0.0
	_estirar(Vector3(0.8, 1.35, 0.8))
	_sumar_sueno(SUENO_BUU, por)


func _cambiar_estado(e: int) -> void:
	if _agarrando and e != Estado.DESPIERTO:
		_soltar(false)
	if _agarrado_por and (e == Estado.DORMIDO or e == Estado.SONAMBULO):
		_agarrado_por._soltar(false)
	if not _escondite.is_empty() and e != Estado.DESPIERTO:
		salir_del_escondite()
	estado = e
	_t_estado = 0.0
	_configurar_colision(e)
	_estrellas.visible = e == Estado.GROGUI
	_actualizar_etiqueta()
	estado_cambiado.emit(e)


func _entrar_grogui() -> void:
	_t_grogui = DUR_GROGUI
	_t_ataque = 0.0
	_cambiar_estado(Estado.GROGUI)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.3, 0), "¡GROGUI!", Color(1.0, 0.75, 0.3))
	Sonido.efecto("grogui", global_position)


func _salir_de_grogui() -> void:
	sueno = SUENO_TRAS_GROGUI
	_t_sin_golpes = 0.0
	_cambiar_estado(Estado.DESPIERTO)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.3, 0), "¡DESPIERTO!", Color(0.6, 1.0, 0.6))


## Se duerme: sale volando como un muñeco de trapo.
func _dormir(empuje: Vector3, por: Node = null) -> void:
	_capturado = false
	_cambiar_estado(Estado.DORMIDO)
	sueno = SUENO_MAX
	velocity = Vector3.ZERO
	_t_ataque = 0.0
	_t_volteretta = 0.0
	objetivo_fijado = null
	_trapo = RigidBody3D.new()
	_trapo.collision_layer = Estilo.CAPA_OBJETOS
	_trapo.collision_mask = Estilo.CAPA_MUNDO | Estilo.CAPA_OBJETOS
	_trapo.mass = 1.0
	var fisica := PhysicsMaterial.new()
	fisica.bounce = 0.35
	fisica.friction = 0.9
	_trapo.physics_material_override = fisica
	_trapo.angular_damp = 1.5
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.5
	forma.shape = esfera
	forma.position.y = 0.8
	_trapo.add_child(forma)
	get_parent().add_child(_trapo)
	_trapo.global_position = global_position
	_modelo.reparent(_trapo)
	_postura_trapo()
	var h := Vector3(empuje.x, 0, empuje.z)
	_trapo.linear_velocity = h * 1.3 + Vector3(0, 4.5, 0)
	_trapo.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "¡KO!", Color(1.0, 0.5, 0.5))
	eliminado.emit(self, por)


func _postura_trapo() -> void:
	_rodar.rotation = Vector3.ZERO
	_rodar.position.y = ALTURA_PIVOTE
	_rodar.scale = Vector3.ONE
	_raiz.position = Vector3(0, -ALTURA_PIVOTE, 0)
	_cuerpo.rotation = Vector3(0.3, 0, 0)
	_cabeza.rotation = Vector3(0.5, 0, 0.3)
	_brazo_izq.rotation = Vector3(0.4, 0, -1.3)
	_brazo_der.rotation = Vector3(0.6, 0, 1.2)
	_ante_izq.rotation = Vector3(0.6, 0, 0)
	_ante_der.rotation = Vector3(0.4, 0, 0)
	_pierna_izq.rotation = Vector3(0.5, 0, -0.4)
	_pierna_der.rotation = Vector3(-0.2, 0, 0.35)
	_mano.visible = false
	_estrellas.visible = false


func _proceso_dormido() -> void:
	if _trapo and is_instance_valid(_trapo):
		# Cuando el muñeco de trapo se para (o pasa un rato), ¡puf!, al saco
		var parado := _trapo.linear_velocity.length() < 0.4 and _t_estado > 0.7
		if parado or _t_estado > 2.2:
			_al_saco()
	elif _t_estado > 1.6 and _saco:
		_hacerse_sonambulo()
	elif _capturado and _t_estado > 2.5:
		# Se escapa del saco del Hombre del Saco... como fantasma
		_capturado = false
		_hacerse_sonambulo()


func _al_saco() -> void:
	var donde := _trapo.global_position
	var suelo_y := 0.0
	var rayo := PhysicsRayQueryParameters3D.create(donde + Vector3(0, 1.0, 0), donde + Vector3(0, -4.0, 0), Estilo.CAPA_MUNDO)
	var r := get_world_3d().direct_space_state.intersect_ray(rayo)
	if r:
		suelo_y = (r["position"] as Vector3).y
	donde.y = suelo_y
	_modelo.reparent(self)
	_modelo.transform = Transform3D(Basis(Vector3.UP, _orientacion), Vector3.ZERO)
	_modelo.visible = false
	_trapo.queue_free()
	_trapo = null
	global_position = donde + Vector3(0, 0.05, 0)
	_t_estado = 0.0
	_saco = _crear_saco()
	get_parent().add_child(_saco)
	_saco.global_position = donde
	_saco.rotation.y = randf() * TAU
	Estilo.plumas(get_parent(), donde + Vector3(0, 0.4, 0))
	Estilo.onomatopeya(get_parent(), donde + Vector3(0, 1.0, 0), "¡PUF!", Color(0.85, 0.9, 1.0))


## Saco de dormir con la cabeza del personaje asomando y unas Z que suben.
func _crear_saco() -> Node3D:
	var s := Node3D.new()
	s.name = "Saco_" + nombre.validate_node_name()
	var mi := MeshInstance3D.new()
	mi.mesh = ModelosObjetos.malla("saco")
	s.add_child(mi)
	var cabeza := MeshInstance3D.new()
	cabeza.mesh = ModelosPersonajes.mallas(skin)["cabeza"]
	cabeza.position = Vector3(0, 0.38, -0.5)
	cabeza.rotation = Vector3(1.25, 0, 0)
	cabeza.scale = Vector3.ONE * 0.9
	s.add_child(cabeza)
	var zzz := Label3D.new()
	zzz.text = "Zzz"
	zzz.font = Estilo.fuente_titulo()
	zzz.font_size = 72
	zzz.outline_size = 18
	zzz.modulate = Color(0.8, 0.88, 1.0)
	zzz.outline_modulate = Color(0.12, 0.09, 0.17)
	zzz.pixel_size = 0.006
	zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	zzz.position = Vector3(0.2, 1.0, -0.5)
	s.add_child(zzz)
	var t := zzz.create_tween().set_loops()
	t.tween_property(zzz, "position:y", 1.35, 1.3).set_trans(Tween.TRANS_SINE)
	t.tween_property(zzz, "position:y", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	return s


func _hacerse_sonambulo() -> void:
	_cambiar_estado(Estado.SONAMBULO)
	sueno = SUENO_MAX
	_recarga_ronquido = 3.0
	_modelo.visible = true
	_mano.visible = false
	_aplicar_fantasma(true)
	velocity = Vector3(0, 2.0, 0)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.2, 0), "Uuuh...", Color(0.75, 0.85, 1.0))


func _aplicar_fantasma(activar: bool) -> void:
	if _material_fantasma == null:
		_material_fantasma = ShaderMaterial.new()
		_material_fantasma.shader = load("res://shaders/fantasma.gdshader")
	for mi in _modelo.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _material_fantasma if activar else null


## Vuelve a estar despierto (para probar). en_origen: vuelve a su punto de salida.
func revivir(en_origen := false) -> void:
	if _trapo and is_instance_valid(_trapo):
		_modelo.reparent(self)
		_trapo.queue_free()
		_trapo = null
	if _saco and is_instance_valid(_saco):
		_saco.queue_free()
	_saco = null
	_aplicar_fantasma(false)
	_capturado = false
	_tumbado_por = null
	_en_saco = null
	if not _escondite.is_empty():
		salir_del_escondite()
	_modelo.transform = Transform3D(Basis(Vector3.UP, _orientacion), Vector3.ZERO)
	_modelo.visible = true
	_mano.visible = true
	sueno = 0.0
	velocity = Vector3.ZERO
	if en_origen:
		global_position = _origen
	_cambiar_estado(Estado.DESPIERTO)


## Ronquido del sonámbulo: un cono de Z delante que da sueño a los despiertos.
func roncar() -> void:
	if estado != Estado.SONAMBULO or _recarga_ronquido > 0.0:
		return
	_recarga_ronquido = RECARGA_RONQUIDO
	var frente := direccion_frente()
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == self or not p.esta_en_juego():
			continue
		var hacia := p.global_position - global_position
		hacia.y = 0.0
		var d := hacia.length()
		if d < ALCANCE_RONQUIDO and (d < 0.6 or frente.dot(hacia / d) > 0.6):
			p.recibir_sueno(SUENO_RONQUIDO, self)
	# El ronquido hace mucho ruido: atrae al Hombre del Saco hacia aquí
	hacer_ruido(global_position + frente * 2.0, 1.0)
	Sonido.efecto("ronquido", global_position)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.0, 0) + frente * 0.5, "¡RONC!", Color(0.7, 0.8, 1.0))
	for k in 5:
		var z := Label3D.new()
		z.text = "Z"
		z.font = Estilo.fuente_titulo()
		z.font_size = 90
		z.outline_size = 20
		z.modulate = Color(0.7, 0.82, 1.0)
		z.outline_modulate = Color(0.12, 0.09, 0.17)
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.pixel_size = 0.006
		get_parent().add_child(z)
		var inicio := global_position + Vector3(0, 1.6, 0) + frente * 0.4
		z.global_position = inicio
		var lado := frente.cross(Vector3.UP) * randf_range(-1.2, 1.2)
		var t := z.create_tween().set_parallel(true)
		t.tween_property(z, "global_position", inicio + frente * ALCANCE_RONQUIDO + lado + Vector3(0, randf_range(-0.4, 0.6), 0), 0.9).set_delay(k * 0.06)
		t.tween_property(z, "modulate:a", 0.0, 0.4).set_delay(0.5 + k * 0.06)
		t.tween_property(z, "outline_modulate:a", 0.0, 0.4).set_delay(0.5 + k * 0.06)
		t.chain().tween_callback(z.queue_free)


## «¡Buu!» del sonámbulo: asusta al vivo más cercano que tenga delante.
func asustar() -> void:
	if estado != Estado.SONAMBULO or _recarga_buu > 0.0:
		return
	var frente := direccion_frente()
	var mejor: Personaje = null
	var mejor_d := 3.0
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == self or p.estado != Estado.DESPIERTO:
			continue
		var hacia := p.global_position - global_position
		hacia.y = 0.0
		var d := hacia.length()
		if d < mejor_d and (d < 1.0 or frente.dot(hacia / d) > 0.3):
			mejor_d = d
			mejor = p
	_recarga_buu = RECARGA_BUU if mejor else 2.0
	Sonido.efecto("buu", global_position)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.1, 0) + frente * 0.6, "¡BUU!", Color(0.75, 0.85, 1.0))
	_bvx[0] = 2.6
	_bvx[1] = 2.6
	if mejor:
		mejor.recibir_susto(self, global_position)
		hacer_ruido(mejor.global_position, 0.6)


## Atravesar a un vivo le da un escalofrío que lo frena.
func _escalofrio() -> void:
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == self or p.estado != Estado.DESPIERTO:
			continue
		if p.global_position.distance_to(global_position) < 0.75:
			p.frenar(0.6)


func fraccion_buu() -> float:
	return 1.0 - _recarga_buu / RECARGA_BUU


## Vuelve a la partida quitándole el sitio a otro (regla de los sonámbulos).
func volver_a_la_partida(cantidad_sueno: float) -> void:
	vuelta_usada = true
	revivir(false)
	sueno = cantidad_sueno
	_t_sin_golpes = 0.0
	_actualizar_etiqueta()
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.3, 0), "¡HE VUELTO!", Color(0.6, 1.0, 0.6))


func _actualizar_etiqueta() -> void:
	if _etiqueta == null:
		return
	match estado:
		Estado.GROGUI:
			_etiqueta.text = "¡GROGUI!"
			_etiqueta.modulate = Color(1.0, 0.75, 0.3)
			_etiqueta.visible = true
		Estado.DORMIDO:
			_etiqueta.visible = false
		Estado.SONAMBULO:
			_etiqueta.text = "Sonámbulo"
			_etiqueta.modulate = Color(0.75, 0.85, 1.0)
			_etiqueta.visible = true
		_:
			_etiqueta.visible = sueno > 0.5 or ia != ""
			_etiqueta.text = nombre if ia == "bot" else ("%s · " % nombre if ia != "" else "") + "Sueño %d" % int(sueno)
			_etiqueta.modulate = Color(1, 1, 1).lerp(Color(0.6, 0.65, 1.0), sueno / SUENO_MAX)


func _empujar_objetos(vel_previa: Vector3) -> void:
	var rapidez := maxf(Vector2(vel_previa.x, vel_previa.z).length(), 1.0)
	var fuerza := 0.5 if estado == Estado.SONAMBULO else 0.08
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var cuerpo := col.get_collider() as RigidBody3D
		if cuerpo:
			var n := -col.get_normal()
			n.y = 0.0
			if estado == Estado.SONAMBULO:
				# Los sonámbulos lanzan las cosas: si dan a alguien despierto, le entra sueño
				n.y = 0.35
				cuerpo.set_meta("lanzado_por", self)
				cuerpo.set_meta("lanzado_en", Time.get_ticks_msec())
			cuerpo.apply_central_impulse(n * rapidez * fuerza * cuerpo.mass)


# ---------------------------------------------------------------- IA

## Devuelve [dirección, quiere_atacar] para los personajes que no controla el jugador.
func _pensar(delta: float) -> Array:
	_recarga_ia = maxf(_recarga_ia - delta, 0.0)
	if ia == "bot":
		return _pensar_bot(delta)
	if ia == "guion":
		var a := guion_atacar
		guion_atacar = false
		return [guion_dir, a]
	if estado == Estado.SONAMBULO:
		# Los sonámbulos de la IA deambulan despacio
		_t_ia -= delta
		if _t_ia <= 0.0:
			_t_ia = randf_range(1.5, 3.5)
			var a := randf() * TAU
			_dir_ia = Vector3(cos(a), 0, sin(a)) * randf_range(0.0, 0.6)
		return [_dir_ia, false]
	if ia != "sparring" or estado != Estado.DESPIERTO:
		return [Vector3.ZERO, false]
	# Sparring: va muy despacio hacia el objetivo y le da almohadazos
	if objetivo_ia == null or not is_instance_valid(objetivo_ia) or not objetivo_ia.esta_en_juego():
		return [Vector3.ZERO, false]
	var hacia := objetivo_ia.global_position - global_position
	hacia.y = 0.0
	var d := hacia.length()
	if d < 0.01:
		return [Vector3.ZERO, false]
	if d < 1.7:
		mirar_hacia(objetivo_ia.global_position)
		var atacar_ahora := false
		if _recarga_ia <= 0.0 and _t_ataque <= 0.0:
			_recarga_ia = 1.8
			atacar_ahora = true
		return [Vector3.ZERO, atacar_ahora]
	var dir := hacia / d
	# Si choca con un mueble y no avanza, lo rodea un momento
	if Vector2(velocity.x, velocity.z).length() < 0.3 and _t_aturdido <= 0.0:
		_t_atascado += delta
	else:
		_t_atascado = 0.0
	if _t_atascado > 0.5:
		_t_atascado = 0.0
		_t_rodeo = 1.2
		_lado_rodeo = -_lado_rodeo
	if _t_rodeo > 0.0:
		_t_rodeo -= delta
		dir = (dir * 0.3 + dir.cross(Vector3.UP) * _lado_rodeo).normalized()
	return [dir * 0.25, false]


## Jugadores de la IA (dificultad baja por defecto): huyen del Hombre del Saco,
## pasean, a veces pegan a quien tienen al lado y rematan a quien dejaron grogui.
func _pensar_bot(delta: float) -> Array:
	var d := dificultad
	var casa := get_tree().get_first_node_in_group("casa")
	var enemigo := get_tree().get_first_node_in_group("enemigo") as Node3D
	match estado:
		Estado.GROGUI:
			return [Vector3.ZERO, randf() < 0.03 + 0.07 * d]
		Estado.SONAMBULO:
			# Molestar de vez en cuando a los vivos cercanos
			var vivo := _vivo_cercano(3.5)
			if vivo and randf() < 0.01 + 0.02 * d:
				mirar_hacia(vivo.global_position)
				if _recarga_ronquido <= 0.0:
					return [Vector3.ZERO, true, false]
				if _recarga_buu <= 0.0:
					return [Vector3.ZERO, false, true]
			_t_ia -= delta
			if _t_ia <= 0.0:
				_t_ia = randf_range(2.0, 4.0)
				_destino = casa.punto_aleatorio(false) if casa else global_position
			return [_dir_hacia(_destino, delta) * 0.5, false, false]
		Estado.DORMIDO:
			return [Vector3.ZERO, false]

	var saco_activo: bool = enemigo != null and enemigo.get("activo")
	# Tiene a alguien agarrado: se gira hacia el Hombre del Saco y ¡allá va!
	if _agarrando:
		if saco_activo:
			_lanzar_hacia = enemigo.global_position
			mirar_hacia(enemigo.global_position)
		if _t_agarre > 0.7:
			lanzar()
		return [Vector3.ZERO, false]

	_t_decision -= delta
	if _t_decision <= 0.0 and _plan == "esconderse":
		_t_decision = 0.3
	elif _t_decision <= 0.0 and saco_activo and enemigo.call("con_alguien_en_el_saco") \
			and enemigo.global_position.distance_to(global_position) < 9.0 and randf() < 0.35 + 0.4 * d:
		# ¡Rescate! (o no...)
		_t_decision = 1.5
		_plan = "rescatar"
	if _t_decision <= 0.0:
		_t_decision = randf_range(0.4, 0.9) - 0.2 * d
		var cerca_enemigo := false
		if enemigo and enemigo.get("activo"):
			var de := enemigo.global_position.distance_to(global_position)
			cerca_enemigo = de < 6.0 + 3.0 * d and (de < 4.0 or _hay_vision(enemigo))
		var escondite: Dictionary = casa.escondite_cercano(global_position, 4.5) if casa else {}
		if cerca_enemigo and not escondite.is_empty() and randf() < 0.3:
			_plan = "esconderse"
			_destino = escondite["entrada"]
		elif cerca_enemigo:
			_plan = "huir"
			var lejos := global_position - enemigo.global_position
			lejos.y = 0.0
			_destino = global_position + lejos.normalized() * 7.0
		elif casa and casa.zona_apagada(global_position):
			_plan = "salir"
			_destino = casa.punto_aleatorio(true)
		else:
			_victima = null
			for n in get_tree().get_nodes_in_group("personajes"):
				var p := n as Personaje
				if p and p != self and p.tumbado_por() == self and p.global_position.distance_to(global_position) < 9.0:
					_victima = p
			var duelo: bool = remate_libre and enemigo == null or remate_libre and not enemigo.get("activo")
			if duelo:
				# Final: a por el otro
				_victima = _vivo_cercano(40.0) if _victima == null else _victima
				if _victima:
					_plan = "rematar" if _victima.estado == Estado.GROGUI else "pegar"
			elif _victima and randf() < 0.45 + 0.5 * d:
				_plan = "rematar"
			else:
				var vecino := _vivo_cercano(2.8)
				if vecino and _recarga_ia <= 0.0 and randf() < 0.18 + 0.4 * d:
					_plan = "pegar"
					_victima = vecino
				elif _plan not in ["pasear", "pasear_rapido"] or global_position.distance_to(_destino) < 1.5:
					_plan = "pasear_rapido" if randf() < 0.2 else "pasear"
					_destino = casa.punto_aleatorio(true) if casa else global_position

	match _plan:
		"huir", "salir":
			return [_dir_hacia(_destino, delta) * 1.0, false]
		"esconderse":
			if Vector2(_destino.x - global_position.x, _destino.z - global_position.z).length() < 0.9:
				_plan = ""
				if casa:
					var e: Dictionary = casa.escondite_cercano(global_position, 1.4)
					if not e.is_empty():
						esconderse(e)
				return [Vector3.ZERO, false]
			return [_dir_hacia(_destino, delta) * 1.0, false]
		"rescatar":
			if not saco_activo or not enemigo.call("con_alguien_en_el_saco"):
				_plan = ""
				return [Vector3.ZERO, false]
			var de := enemigo.global_position.distance_to(global_position)
			if de < 1.9:
				mirar_hacia(enemigo.global_position)
				return [Vector3.ZERO, _t_ataque <= 0.0]
			return [_dir_hacia(enemigo.global_position, delta) * 1.0, false]
		"rematar", "pegar":
			if _victima == null or not is_instance_valid(_victima) or not _victima.esta_en_juego():
				_plan = ""
				return [Vector3.ZERO, false]
			var dist := _victima.global_position.distance_to(global_position)
			if dist < 1.5:
				mirar_hacia(_victima.global_position)
				# Jugarreta: a veces lo agarra para lanzárselo al Hombre del Saco
				if _plan == "pegar" and saco_activo and _recarga_ia <= 0.0 and randf() < 0.3 + 0.3 * d \
						and enemigo.global_position.distance_to(global_position) < 14.0:
					_recarga_ia = lerpf(4.0, 2.0, d)
					_plan = ""
					agarrar()
					return [Vector3.ZERO, false]
				var listo := _recarga_ia <= 0.0 and _t_ataque <= 0.0
				if listo:
					_recarga_ia = lerpf(3.5, 1.4, d) if _plan == "pegar" else 0.6
					if remate_libre:
						_recarga_ia = lerpf(1.2, 0.6, d)
					if _plan == "pegar":
						_plan = ""
				return [Vector3.ZERO, listo]
			if dist > (40.0 if remate_libre else 7.0):
				_plan = ""
			return [_dir_hacia(_victima.global_position, delta) * 0.95, false]
		"pasear_rapido":
			return [_dir_hacia(_destino, delta) * 0.95, false]
		_:
			return [_dir_hacia(_destino, delta) * 0.5, false]


func _vivo_cercano(radio: float) -> Personaje:
	var mejor: Personaje = null
	var mejor_d := radio
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == self or p.estado != Estado.DESPIERTO or p.esta_escondido():
			continue
		var dd := p.global_position.distance_to(global_position)
		if dd < mejor_d:
			mejor_d = dd
			mejor = p
	return mejor


## Dirección para ir hacia un punto siguiendo la malla de navegación (esquiva muebles y busca puertas).
func _dir_hacia(destino: Vector3, delta: float) -> Vector3:
	_t_ruta -= delta
	if _t_ruta <= 0.0 or destino.distance_to(_destino_ruta) > 1.0 or _ruta.is_empty():
		_t_ruta = 0.7
		_destino_ruta = destino
		var mapa := get_world_3d().navigation_map
		_ruta = NavigationServer3D.map_get_path(mapa, global_position, destino, true)
	while _ruta.size() > 1 and Vector2(_ruta[0].x - global_position.x, _ruta[0].z - global_position.z).length() < 0.5:
		_ruta.remove_at(0)
	var siguiente := destino if _ruta.is_empty() else _ruta[0]
	var hacia := siguiente - global_position
	hacia.y = 0.0
	if hacia.length() < 0.3:
		return Vector3.ZERO
	return hacia.normalized()


# ---------------------------------------------------------------- animación

func _estirar(escala: Vector3) -> void:
	_cuerpo.scale = escala
	var t := create_tween()
	t.tween_property(_cuerpo, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Punto más bajo del modelo visible (lo usan las pruebas de la voltereta).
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


static func _suave(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Muelle amortiguado: devuelve [posición, velocidad].
static func _muelle(x: float, v: float, objetivo: float, rigidez: float, amort: float, delta: float) -> Array:
	v += ((objetivo - x) * rigidez - v * amort) * delta
	x += v * delta
	return [x, v]


func _animar(delta: float, en_suelo: bool) -> void:
	_modelo.rotation.y = _orientacion
	var vel_h := Vector2(velocity.x, velocity.z).length()
	var suave := 1.0 - exp(-12.0 * delta)
	var ahora := Time.get_ticks_msec() * 0.001

	# Voltereta: se encoge en bola, gira sobre el centro del cuerpo y se levanta
	if _t_volteretta > 0.0:
		var p := 1.0 - _t_volteretta / DUR_VOLTERETA
		var encogido := clampf(minf(p / 0.12, (1.0 - p) / 0.15), 0.0, 1.0)
		var giro := _suave(clampf((p - 0.12) / 0.73, 0.0, 1.0))
		_rodar.rotation.x = -TAU * giro
		_rodar.position.y = lerpf(ALTURA_PIVOTE, _radio_bola, encogido)
		_rodar.scale = Vector3.ONE.lerp(ESCALA_BOLA, encogido)
		_raiz.position = Vector3(0, -ALTURA_PIVOTE, 0).lerp(_raiz_bola, encogido)
		_postura_bola(encogido)
		_mano.visible = false
		_no_atravesar_suelo()
		_copiar_brazos_a_muelles()
		return
	if estado != Estado.SONAMBULO:
		_mano.visible = true
	_rodar.rotation.x = lerpf(wrapf(_rodar.rotation.x, -PI, PI), 0.0, suave)
	_rodar.scale = _rodar.scale.lerp(Vector3.ONE, suave)
	_raiz.position = _raiz.position.lerp(Vector3(0, -ALTURA_PIVOTE, 0), suave)

	# marcha: 0 quieto -> 1 andando; carrera: 0 andando -> 1 corriendo a tope
	var marcha := clampf(vel_h / VEL_ANDAR, 0.0, 1.0)
	var carrera := clampf((vel_h - VEL_ANDAR) / (VEL_CORRER - VEL_ANDAR), 0.0, 1.0)
	if en_suelo and vel_h > 0.3:
		_t_paso += delta * (4.2 + vel_h * 1.5)
	else:
		_t_paso = lerpf(_t_paso, roundf(_t_paso / PI) * PI, suave)
	var paso := sin(_t_paso)
	var bote := absf(cos(_t_paso))

	# ---- Cuerpo: encorvado hacia atrás, barriga fuera, balanceo perezoso.
	# Corriendo se echa mucho más atrás y rebota a cada zancada.
	var inclinacion := 0.08 + 0.12 * marcha + 0.3 * carrera
	var balanceo_z := paso * (0.09 * marcha + 0.05 * carrera)
	var giro_y := paso * (0.12 * marcha + 0.08 * carrera)
	var altura := 0.95 + bote * (0.045 * marcha + 0.07 * carrera) - 0.025 * marcha - 0.03 * carrera
	var cabeza_x := -0.06 - 0.14 * marcha - 0.3 * carrera + sin(_t_paso * 2.0) * (0.03 * marcha + 0.12 * carrera)
	var cabeza_z := -balanceo_z * (0.7 + 0.8 * carrera)
	var flotar := 0.0
	# Cabezada de sueño cuando está quieto
	if marcha < 0.1:
		cabeza_x += pow(maxf(sin(ahora * 0.55 + _fase), 0.0), 10.0) * 0.4
		altura += sin(ahora * 2.2 + _fase) * 0.01

	var piernas := paso * (0.5 * marcha + 0.45 * carrera)
	var pierna_izq := piernas
	var pierna_der := -piernas
	if not en_suelo:
		pierna_izq = 0.55
		pierna_der = -0.25

	# Brazos: objetivo de los muelles (cuelgan en vertical aunque el cuerpo vaya echado atrás).
	# Corriendo van "muertos": muelles muy blandos, arrastrados hacia atrás y botando.
	var colgar := -inclinacion
	var arrastre := -0.35 * carrera
	var obj_bx := [colgar + arrastre + paso * 0.16 * marcha * (1.0 - carrera), colgar + arrastre - paso * 0.16 * marcha * (1.0 - carrera)]
	var obj_bz := [-0.07 - 0.1 * carrera - balanceo_z, 0.07 + 0.1 * carrera - balanceo_z]
	var obj_ax := [0.12 + 0.12 * marcha - 0.15 * carrera, 0.12 + 0.12 * marcha - 0.15 * carrera]
	var rigidez := lerpf(40.0, 7.0, carrera)
	var amort := lerpf(4.5, 1.1, carrera)
	if carrera > 0.0 and en_suelo:
		# Cada zancada sacude los brazos como si fueran de trapo
		var golpe := cos(_t_paso * 2.0) * 26.0 * carrera * delta
		_bvx[0] += golpe + paso * 9.0 * carrera * delta
		_bvx[1] += golpe - paso * 9.0 * carrera * delta
		_bvz[0] -= paso * 7.0 * carrera * delta
		_bvz[1] -= paso * 7.0 * carrera * delta
		_avx[0] += golpe * 1.4
		_avx[1] += golpe * 1.4

	match estado:
		Estado.GROGUI:
			# Se tambalea: todo flojo
			var t := ahora * 5.0
			balanceo_z = sin(t) * 0.28
			inclinacion = 0.15 + sin(t * 0.7) * 0.15
			cabeza_x = 0.2 + sin(t * 1.3) * 0.2
			cabeza_z = -sin(t * 0.9) * 0.35
			altura = 0.9
			obj_bx = [colgar - 0.1, colgar + 0.15]
			obj_bz = [-0.35 - balanceo_z, 0.35 - balanceo_z]
			obj_ax = [0.5, 0.5]
			rigidez = 14.0
			amort = 2.0
			_estrellas.rotation.y += delta * 4.0
		Estado.SONAMBULO:
			# Flota con los brazos estirados hacia delante y la cara hacia el cielo
			flotar = 0.25 + sin(ahora * 2.0 + _fase) * 0.08
			inclinacion = 0.14
			balanceo_z = sin(ahora * 1.3 + _fase) * 0.08
			giro_y = 0.0
			cabeza_x = 0.25
			cabeza_z = sin(ahora * 0.9) * 0.1
			obj_bx = [1.45 + sin(ahora * 1.7) * 0.06, 1.45 + sin(ahora * 1.7 + 1.0) * 0.06]
			obj_bz = [-0.12, 0.12]
			obj_ax = [0.08, 0.08]
			pierna_izq = 0.25 + sin(ahora * 1.6) * 0.15
			pierna_der = 0.15 + sin(ahora * 1.6 + 1.5) * 0.15

	if not en_suelo and estado == Estado.DESPIERTO:
		obj_bx = [0.5, 0.5]
		obj_bz = [-1.1, 1.1]
		obj_ax = [0.6, 0.6]

	# Inercia: al acelerar o frenar, los brazos se quedan atrás o se van hacia delante
	var acel := (velocity - _vel_anterior) / maxf(delta, 0.001)
	var acel_frente := acel.dot(direccion_frente())
	for i in 2:
		_bvx[i] -= acel_frente * 0.5 * delta

	# ---- Almohadazo del combo (se superpone a lo anterior)
	var atq_cuerpo_y := 0.0
	var atq_incl := 0.0
	var g: Dictionary = GOLPES[_golpe]
	var carga: float = g["carga"]
	var suelta: float = g["suelta"]
	var p_ataque := 1.0 - _t_ataque / _dur_golpe if _t_ataque > 0.0 else 1.0
	if _t_ataque > 0.0:
		var ini: Dictionary = g["ini"]
		var fin: Dictionary = g["fin"]
		var p := p_ataque
		if p < carga:
			# Carga: el brazo se prepara (detrás de la cabeza, abierto o cruzado), hombros girados
			var k := 1.0 - pow(1.0 - p / carga, 3.0)
			for i in 2:
				var objetivo: Array = ini["l" if i == 0 else "r"]
				_bx[i] = lerpf(_bx[i], objetivo[0], k)
				_bz[i] = lerpf(_bz[i], objetivo[1], k)
				_ax[i] = lerpf(_ax[i], objetivo[2], k)
				_bvx[i] = 0.0
				_bvz[i] = 0.0
				_avx[i] = 0.0
			atq_cuerpo_y = float(ini["ty"]) * k
			atq_incl = float(ini["inc"]) * k
			cabeza_x -= 0.08 * k
		elif p < suelta:
			# Golpe: latigazo con la cadera, el codo se estira algo después que el hombro
			var k := pow((p - carga) / (suelta - carga), 1.6)
			var k_codo := minf(k * 1.4, 1.0)
			for i in 2:
				var a: Array = ini["l" if i == 0 else "r"]
				var b: Array = fin["l" if i == 0 else "r"]
				var bx_prev: float = _bx[i]
				var bz_prev: float = _bz[i]
				_bx[i] = lerpf(a[0], b[0], k)
				_bz[i] = lerpf(a[1], b[1], k)
				_ax[i] = lerpf(a[2], b[2], k_codo if i == 1 else k)
				_bvx[i] = (_bx[i] - bx_prev) / maxf(delta, 0.001)
				_bvz[i] = (_bz[i] - bz_prev) / maxf(delta, 0.001)
			atq_cuerpo_y = lerpf(float(ini["ty"]), float(fin["ty"]), k)
			atq_incl = lerpf(float(ini["inc"]), float(fin["inc"]), k)
			cabeza_x += 0.1 * k
			altura -= 0.04 * k
		else:
			# Recuperación: el cuerpo vuelve y los brazos caen por su peso (muelles)
			var k := _suave((p - suelta) / (1.0 - suelta))
			atq_cuerpo_y = lerpf(float(fin["ty"]), 0.0, k)
			atq_incl = lerpf(float(fin["inc"]), 0.0, k)

	# Muelles de los brazos (fuera de la carga y el golpe)
	var en_golpe := _t_ataque > 0.0 and p_ataque < suelta
	for i in 2:
		if en_golpe:
			continue
		var r: Array = _muelle(_bx[i], _bvx[i], obj_bx[i], rigidez, amort, delta)
		_bx[i] = r[0]
		_bvx[i] = r[1]
		r = _muelle(_bz[i], _bvz[i], obj_bz[i], rigidez, amort, delta)
		_bz[i] = r[0]
		_bvz[i] = r[1]
		# El antebrazo va con retraso respecto al brazo: latigazo natural
		_avx[i] -= _bvx[i] * 2.5 * delta
		r = _muelle(_ax[i], _avx[i], obj_ax[i], rigidez * 1.3, amort, delta)
		_ax[i] = clampf(r[0], -0.1, 2.4)
		_bx[i] = clampf(_bx[i], -1.6, 3.4)
		_bz[i] = clampf(_bz[i], -1.4, 1.4)
		_avx[i] = r[1]

	# Aplicar
	var directo := _t_ataque > 0.0
	_cuerpo.position.y = lerpf(_cuerpo.position.y, altura, suave * 1.5)
	_cuerpo.rotation.x = lerpf(_cuerpo.rotation.x, inclinacion + atq_incl, 1.0 if directo else suave)
	_cuerpo.rotation.y = lerpf(_cuerpo.rotation.y, giro_y + atq_cuerpo_y, 1.0 if directo else suave)
	var zz := balanceo_z if _t_aturdido <= 0.0 else sin(ahora * 30.0) * 0.25
	_cuerpo.rotation.z = lerpf(_cuerpo.rotation.z, zz, suave)
	_cabeza.rotation.x = lerpf(_cabeza.rotation.x, cabeza_x, suave)
	_cabeza.rotation.z = lerpf(_cabeza.rotation.z, cabeza_z, suave * 0.6)
	_rodar.position.y = lerpf(_rodar.position.y, ALTURA_PIVOTE + flotar, suave)
	_pierna_izq.rotation.x = lerpf(_pierna_izq.rotation.x, pierna_izq, minf(suave * 1.6, 1.0))
	_pierna_der.rotation.x = lerpf(_pierna_der.rotation.x, pierna_der, minf(suave * 1.6, 1.0))
	_pierna_izq.rotation.z = lerpf(_pierna_izq.rotation.z, 0.0, suave)
	_pierna_der.rotation.z = lerpf(_pierna_der.rotation.z, 0.0, suave)
	_brazo_izq.rotation = Vector3(_bx[0], 0, _bz[0])
	_brazo_der.rotation = Vector3(_bx[1], 0, _bz[1])
	_ante_izq.rotation = Vector3(_ax[0], 0, 0)
	_ante_der.rotation = Vector3(_ax[1], 0, 0)


func _copiar_brazos_a_muelles() -> void:
	_bx = [_brazo_izq.rotation.x, _brazo_der.rotation.x]
	_bz = [_brazo_izq.rotation.z, _brazo_der.rotation.z]
	_ax = [_ante_izq.rotation.x, _ante_der.rotation.x]
	_bvx = [0.0, 0.0]
	_bvz = [0.0, 0.0]
	_avx = [0.0, 0.0]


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
