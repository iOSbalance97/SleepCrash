class_name HombreDelSaco
extends CharacterBody3D
## El enemigo común. Sigue el ruido, persigue a quien ve, sopla arena del sueño,
## su nana da sueño a quien esté cerca y se lleva en el saco a los que están grogui.
## En la final tiene su propia barra de sueño: si se la llenas, se duerme y ganas.

signal capturo(victima: Personaje)
signal se_durmio
signal rescatado(victima: Personaje, por: Node)

enum Estado { QUIETO, PATRULLA, INVESTIGAR, PERSEGUIR, ARENA, CAPTURA, ATURDIDO, DORMIDO }

const ALCANCE_ARENA := 6.5
const ALCANCE_NANA := 3.5
const ALCANCE_CAPTURA := 1.7
const ALCANCE_MANOTAZO := 1.5
const VISTA := 12.0
## Segundos que tarda en atar el saco: si le pegan antes, suelta a la víctima
const TIEMPO_RESCATE := 2.6

## 0 = muy fácil (para probar), 1 = normal
var dificultad := 0.2
var ronda := 1
var activo := false
var modo_final := false
var sueno := 0.0
var estado := Estado.QUIETO
var capturados := 0
## Evento «¡El Saco tiene prisa!»
var prisa := 1.0

var _modelo: Node3D
var _torso: Node3D
var _cabeza: Node3D
var _brazo_izq: Node3D
var _brazo_der: Node3D
var _pierna_izq: Node3D
var _pierna_der: Node3D
var _saco: Node3D
var _farol_luz: OmniLight3D
var _zzz: Label3D

var _orientacion := 0.0
var _t_estado := 0.0
var _t_percepcion := 0.0
var _t_nana := 0.0
var _recarga_arena := 4.0
var _recarga_manotazo := 0.0
var _inmune_aturdir := 0.0
var _t_sin_golpes := 0.0
var _t_paso := 0.0
var _objetivo: Personaje
var _interes := Vector3.INF
var _fuerza_interes := 0.0
var _destino := Vector3.ZERO
var _ruta := PackedVector3Array()
var _destino_ruta := Vector3.INF
var _t_ruta := 0.0
var _arena_lanzada := false
var _captura_hecha := false
var _victima: Personaje
## Para las escenas de la pantalla de inicio: andar a mano sin la IA
var guion_dir := Vector3.ZERO
var guion_mirar := INF
var _t_atasco := 0.0
var _t_rodeo := 0.0
var _lado_rodeo := 1.0


func _ready() -> void:
	add_to_group("enemigo")
	add_to_group("oyentes")
	collision_layer = Estilo.CAPA_ENEMIGO
	collision_mask = Estilo.CAPA_MUNDO | Estilo.CAPA_OBJETOS
	floor_snap_length = 0.3
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.4
	capsula.height = 2.0   # cabe por debajo de los dinteles (2,2 m); agacha la cabeza
	forma.shape = capsula
	forma.position.y = 1.0
	add_child(forma)
	_construir()


func _construir() -> void:
	var m := ModelosEnemigos.hombre_del_saco()
	_modelo = Node3D.new()
	add_child(_modelo)
	_pierna_izq = _pieza(_modelo, m["pierna_izq"], Vector3(-0.2, 1.0, 0))
	_pierna_der = _pieza(_modelo, m["pierna_der"], Vector3(0.2, 1.0, 0))
	_torso = _pieza(_modelo, m["torso"], Vector3(0, 1.0, 0))
	_cabeza = _pieza(_torso, m["cabeza"], Vector3(0, 1.08, -0.05))
	_brazo_izq = _pieza(_torso, m["brazo_izq"], Vector3(-0.5, 0.85, 0))
	_brazo_der = _pieza(_torso, m["brazo_der"], Vector3(0.5, 0.85, 0))
	_saco = _pieza(_torso, m["saco"], Vector3(0.05, 0.55, 0.55))
	_saco.rotation = Vector3(0.3, 0, 0.15)
	var farol := _pieza(_brazo_izq, m["farol"], Vector3(0, -1.2, -0.02))
	farol.rotation.x = -0.2
	_farol_luz = OmniLight3D.new()
	_farol_luz.light_color = Color(1.0, 0.8, 0.45)
	_farol_luz.light_energy = 1.4
	_farol_luz.omni_range = 6.0
	_farol_luz.position.y = 0.15
	farol.add_child(_farol_luz)
	_zzz = Label3D.new()
	_zzz.text = "Zzz"
	_zzz.font = Estilo.fuente_titulo()
	_zzz.font_size = 96
	_zzz.outline_size = 22
	_zzz.modulate = Color(0.8, 0.88, 1.0)
	_zzz.outline_modulate = Color(0.12, 0.09, 0.17)
	_zzz.pixel_size = 0.007
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.position = Vector3(0, 3.0, 0)
	_zzz.visible = false
	add_child(_zzz)


func _pieza(padre: Node3D, malla: Mesh, pos: Vector3) -> Node3D:
	var pivote := Node3D.new()
	pivote.position = pos
	padre.add_child(pivote)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	pivote.add_child(mi)
	return pivote


# ---------------------------------------------------------------- control desde la partida

func aparecer(donde: Vector3, mirando := 0.0) -> void:
	global_position = donde
	_orientacion = mirando
	velocity = Vector3.ZERO
	_cambiar(Estado.QUIETO)
	Estilo.plumas(get_parent(), donde + Vector3(0, 1.2, 0))
	Estilo.onomatopeya(get_parent(), donde + Vector3(0, 3.0, 0), "¡JO, JO, JO!", Color(1.0, 0.85, 0.4))
	Sonido.efecto("jojojo", donde)


func activar(si: bool) -> void:
	activo = si
	if si and estado == Estado.QUIETO:
		_cambiar(Estado.PATRULLA)
	if not si:
		_cambiar(Estado.QUIETO)


func empezar_final() -> void:
	modo_final = true
	sueno = 0.0
	_t_sin_golpes = 0.0


func _cambiar(e: int) -> void:
	estado = e
	_t_estado = 0.0
	_arena_lanzada = false
	_captura_hecha = false


# ---------------------------------------------------------------- percepción

## Ruido de la partida: golpes, carreras, ronquidos... Va a por el más fuerte.
func oir(punto: Vector3, fuerza: float, _fuente: Node) -> void:
	if not activo or estado in [Estado.DORMIDO, Estado.CAPTURA, Estado.ARENA]:
		return
	var d := punto.distance_to(global_position)
	var percibido := fuerza / (1.0 + d / 9.0)
	if percibido > _fuerza_interes:
		_fuerza_interes = percibido
		_interes = punto
		if estado == Estado.PATRULLA:
			_cambiar(Estado.INVESTIGAR)


func _ve_a(p: Personaje) -> bool:
	var hacia := p.global_position - global_position
	hacia.y = 0.0
	var d := hacia.length()
	if d < 3.0:
		return true
	if d > VISTA:
		return false
	var frente := Vector3(-sin(_orientacion), 0, -cos(_orientacion))
	if frente.dot(hacia / d) < 0.1:
		return false
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.8, 0), p.global_position + Vector3(0, 1.0, 0), Estilo.CAPA_MUNDO)
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


func _elegir_objetivo() -> Personaje:
	var mejor: Personaje = null
	var mejor_puntos := -INF
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or not p.esta_en_juego() or p.esta_escondido() or p.en_el_saco():
			continue
		var d := p.global_position.distance_to(global_position)
		var grogui := p.estado == Personaje.Estado.GROGUI
		if not (_ve_a(p) or (grogui and d < 6.0)):
			continue
		# Prefiere a los grogui y a los cercanos
		var puntos := -d + (8.0 if grogui else 0.0) + p.sueno * 0.03
		if puntos > mejor_puntos:
			mejor_puntos = puntos
			mejor = p
	return mejor


# ---------------------------------------------------------------- lógica

func _velocidad(base: float) -> float:
	var v := (base * (0.8 + 0.35 * dificultad) + 0.25 * (ronda - 1)) * prisa
	var casa := get_tree().get_first_node_in_group("casa")
	if casa and casa.zona_apagada(global_position):
		v *= 1.25
	return v


func _physics_process(delta: float) -> void:
	_t_estado += delta
	_recarga_arena = maxf(_recarga_arena - delta, 0.0)
	_recarga_manotazo = maxf(_recarga_manotazo - delta, 0.0)
	_inmune_aturdir = maxf(_inmune_aturdir - delta, 0.0)
	_t_sin_golpes += delta
	_fuerza_interes = maxf(_fuerza_interes - delta * 0.15, 0.0)
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Barra de sueño de la final: se recupera si dejas de pegarle
	if modo_final and estado != Estado.DORMIDO and _t_sin_golpes > 3.0:
		sueno = maxf(sueno - 1.5 * delta, 0.0)

	var dir := Vector3.ZERO
	var rapidez := 0.0
	if activo:
		_nana(delta)
		_t_percepcion -= delta
		if _t_percepcion <= 0.0 and estado in [Estado.PATRULLA, Estado.INVESTIGAR, Estado.PERSEGUIR]:
			_t_percepcion = lerpf(0.5, 0.2, dificultad)
			_husmear_escondites()
			var o := _elegir_objetivo()
			if o:
				_objetivo = o
				if estado != Estado.PERSEGUIR:
					_cambiar(Estado.PERSEGUIR)
			elif estado == Estado.PERSEGUIR and _t_estado > 2.0:
				_interes = _objetivo.global_position if _objetivo and is_instance_valid(_objetivo) else _interes
				_cambiar(Estado.INVESTIGAR)

		match estado:
			Estado.PATRULLA:
				if _t_estado > 6.0 or global_position.distance_to(_destino) < 1.5 or _t_estado < delta * 1.5:
					var casa := get_tree().get_first_node_in_group("casa")
					_destino = casa.punto_aleatorio(false) if casa else global_position
					_t_estado = delta * 2.0
				dir = _dir_hacia(_destino, delta)
				rapidez = _velocidad(1.5)
			Estado.INVESTIGAR:
				if _interes == Vector3.INF or global_position.distance_to(_interes) < 1.5 or _t_estado > 8.0:
					_fuerza_interes = 0.0
					_cambiar(Estado.PATRULLA)
				else:
					dir = _dir_hacia(_interes, delta)
					rapidez = _velocidad(2.2)
			Estado.PERSEGUIR:
				if _objetivo == null or not is_instance_valid(_objetivo) or not _objetivo.esta_en_juego():
					_cambiar(Estado.PATRULLA)
				else:
					var d := _objetivo.global_position.distance_to(global_position)
					if _objetivo.estado == Personaje.Estado.GROGUI and d < ALCANCE_CAPTURA:
						_victima = _objetivo
						_cambiar(Estado.CAPTURA)
					elif _objetivo.estado == Personaje.Estado.DESPIERTO and d < ALCANCE_MANOTAZO and _recarga_manotazo <= 0.0:
						_manotazo(_objetivo)
					elif d > 2.5 and d < ALCANCE_ARENA and _recarga_arena <= 0.0 and _ve_a(_objetivo):
						_cambiar(Estado.ARENA)
					else:
						dir = _dir_hacia(_objetivo.global_position, delta)
						rapidez = _velocidad(3.3)
			Estado.ARENA:
				_proceso_arena()
			Estado.CAPTURA:
				_proceso_captura()
			Estado.ATURDIDO:
				if _t_estado > 0.6:
					_cambiar(Estado.PERSEGUIR if _objetivo else Estado.PATRULLA)
	elif estado == Estado.CAPTURA:
		_proceso_captura()
	elif guion_dir != Vector3.ZERO:
		dir = guion_dir.normalized()
		rapidez = 1.3 * guion_dir.length()
	if not activo and guion_mirar != INF and dir == Vector3.ZERO:
		_orientacion = lerp_angle(_orientacion, guion_mirar, 1.0 - exp(-4.0 * delta))
	if estado == Estado.DORMIDO:
		dir = Vector3.ZERO

	# Si se atasca contra algo, rodea un momento y recalcula la ruta
	if rapidez > 0.5 and Vector2(velocity.x, velocity.z).length() < 0.3:
		_t_atasco += delta
		if _t_atasco > 0.7:
			_t_atasco = 0.0
			_t_rodeo = 0.8
			_lado_rodeo = -_lado_rodeo
			_ruta = PackedVector3Array()
	else:
		_t_atasco = 0.0
	if _t_rodeo > 0.0 and dir != Vector3.ZERO:
		_t_rodeo -= delta
		dir = (dir * 0.4 + dir.cross(Vector3.UP) * _lado_rodeo).normalized()

	var horizontal := Vector3(velocity.x, 0, velocity.z)
	horizontal = horizontal.move_toward(dir * rapidez, 12.0 * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if dir.length() > 0.1:
		_orientacion = lerp_angle(_orientacion, atan2(-dir.x, -dir.z), 1.0 - exp(-5.0 * delta))
	elif _objetivo and is_instance_valid(_objetivo) and estado in [Estado.ARENA, Estado.CAPTURA]:
		var h := _objetivo.global_position - global_position
		_orientacion = lerp_angle(_orientacion, atan2(-h.x, -h.z), 1.0 - exp(-8.0 * delta))
	move_and_slide()
	_animar(delta)


## Al pasar junto a un escondite ocupado, husmea y a veces encuentra a quien está dentro.
func _husmear_escondites() -> void:
	var casa := get_tree().get_first_node_in_group("casa")
	if casa == null:
		return
	for e in casa.escondites:
		var quien = e["ocupante"]
		if quien == null or not is_instance_valid(quien):
			continue
		var d := Vector2(global_position.x - e["entrada"].x, global_position.z - e["entrada"].z).length()
		if d < 2.2:
			if randf() < 0.12:
				Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.9, 0), "*snif, snif*", Color(0.9, 0.85, 0.7))
			if randf() < lerpf(0.18, 0.35, dificultad):
				quien.descubierto(self)
				_objetivo = quien
				_cambiar(Estado.PERSEGUIR)
				return


## La nana: quien esté cerca va cogiendo sueño poco a poco.
func _nana(delta: float) -> void:
	_t_nana -= delta
	if _t_nana > 0.0:
		return
	_t_nana = 0.5
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p and p.estado == Personaje.Estado.DESPIERTO and p.global_position.distance_to(global_position) < ALCANCE_NANA:
			p.sumar_sueno_suave(lerpf(2.2, 3.2, dificultad), self)


func _manotazo(p: Personaje) -> void:
	_recarga_manotazo = lerpf(1.8, 1.2, dificultad)
	var hacia := p.global_position - global_position
	hacia.y = 0.0
	p.recibir_golpe(self, hacia.normalized() * 7.0 + Vector3(0, 3.0, 0), lerpf(16.0, 22.0, dificultad))
	Estilo.onomatopeya(get_parent(), p.global_position + Vector3(0, 2.0, 0), "¡ZAPLAF!", Color(1.0, 0.6, 0.4))
	Sonido.efecto("golpe", p.global_position, 0.7)
	_brazo_der.rotation.x = 2.2


func _proceso_arena() -> void:
	var preparacion := lerpf(1.1, 0.7, dificultad)
	if not _arena_lanzada and _t_estado >= preparacion:
		_arena_lanzada = true
		_recarga_arena = lerpf(5.0, 3.5, dificultad)
		var frente := Vector3(-sin(_orientacion), 0, -cos(_orientacion))
		for n in get_tree().get_nodes_in_group("personajes"):
			var p := n as Personaje
			if p == null or p.estado != Personaje.Estado.DESPIERTO or p.esta_rodando():
				continue
			var hacia := p.global_position - global_position
			hacia.y = 0.0
			var d := hacia.length()
			if d < ALCANCE_ARENA and d > 0.01 and frente.dot(hacia / d) > 0.72:
				p.recibir_sueno(lerpf(30.0, 40.0, dificultad) * (0.65 if modo_final else 1.0), self)
		_soplar_arena(frente)
	if _t_estado > preparacion + 0.5:
		_cambiar(Estado.PERSEGUIR if _objetivo else Estado.PATRULLA)


func _soplar_arena(frente: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 60
	p.lifetime = 0.9
	p.explosiveness = 0.9
	p.direction = Vector3(0, 0.1, -1)
	p.spread = 22.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, -1.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var malla := SphereMesh.new()
	malla.radius = 0.04
	malla.height = 0.08
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malla.material = mat
	p.mesh = malla
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 1.9, 0) + frente * 0.5
	p.global_basis = Basis.looking_at(frente, Vector3.UP)
	p.emitting = true
	p.finished.connect(p.queue_free)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 2.8, 0) + frente * 1.5, "¡FFFUUU!", Color(1.0, 0.88, 0.45))
	Sonido.efecto("arena", global_position)


func _proceso_captura() -> void:
	# 1) La agarra y la mete en el saco; 2) unos segundos atándolo (¡se le puede rescatar!);
	# 3) se la lleva.
	if not _captura_hecha and _t_estado > 0.35:
		_captura_hecha = true
		if _victima and is_instance_valid(_victima) and _victima.estado == Personaje.Estado.GROGUI \
				and _victima.global_position.distance_to(global_position) < ALCANCE_CAPTURA + 0.6:
			_victima.meter_en_saco(_saco)
		else:
			_victima = null
	var con_victima := _victima != null and is_instance_valid(_victima) and _victima.en_el_saco()
	if con_victima:
		# El saco patalea
		_saco.rotation.z = 0.15 + sin(_t_estado * 22.0) * 0.18
		_saco.scale = Vector3.ONE * (1.0 + 0.1 * capturados) * (1.0 + 0.06 * sin(_t_estado * 17.0))
	if _t_estado > TIEMPO_RESCATE + 0.35:
		if con_victima and _victima.capturar(self):
			capturados += 1
			_saco.scale = Vector3.ONE * (1.0 + 0.1 * capturados)
			Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 3.1, 0), "¡JO, JO, JO!", Color(1.0, 0.85, 0.4))
			Sonido.efecto("jojojo", global_position)
			capturo.emit(_victima)
		_victima = null
		_objetivo = null
		_cambiar(Estado.PATRULLA if activo else Estado.QUIETO)
	elif not con_victima and _t_estado > 1.1:
		_objetivo = null
		_cambiar(Estado.PATRULLA if activo else Estado.QUIETO)


## ¿Tiene a alguien en el saco ahora mismo? (para que los demás lo rescaten)
func con_alguien_en_el_saco() -> bool:
	return estado == Estado.CAPTURA and _victima != null and is_instance_valid(_victima) and _victima.en_el_saco()


## Le pegan: en la final, le entra sueño; siempre se queda un momento aturdido.
func recibir_golpe(atacante: Node, empuje: Vector3, sueno_extra: float) -> void:
	if estado == Estado.DORMIDO:
		return
	_t_sin_golpes = 0.0
	if modo_final:
		sueno = minf(sueno + sueno_extra * 0.9, 100.0)
		if sueno >= 100.0:
			_dormirse()
			return
	if con_alguien_en_el_saco():
		# ¡Rescate!
		var v := _victima
		_victima = null
		v.liberar()
		_saco.scale = Vector3.ONE * (1.0 + 0.1 * capturados)
		Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 3.0, 0), "¡RESCATE!", Color(0.6, 1.0, 0.6))
		Sonido.efecto("golpe", global_position, 0.6)
		rescatado.emit(v, atacante)
		_inmune_aturdir = 3.0
		_cambiar(Estado.ATURDIDO)
		_t_estado = -0.9   # aturdido algo más de lo normal
		return
	if _inmune_aturdir <= 0.0 and estado != Estado.CAPTURA:
		_inmune_aturdir = 3.0
		_cambiar(Estado.ATURDIDO)
		velocity += Vector3(empuje.x, 0, empuje.z) * 0.15
		Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 3.0, 0), "¡AY!", Color(1.0, 0.7, 0.5))
	if atacante is Personaje and activo:
		_objetivo = atacante
		if estado != Estado.ATURDIDO:
			_cambiar(Estado.PERSEGUIR)


func _dormirse() -> void:
	_cambiar(Estado.DORMIDO)
	activo = false
	_zzz.visible = true
	var t := _zzz.create_tween().set_loops()
	t.tween_property(_zzz, "position:y", 3.4, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(_zzz, "position:y", 3.0, 1.2).set_trans(Tween.TRANS_SINE)
	Estilo.onomatopeya(get_parent(), global_position + Vector3(0, 3.2, 0), "¡RONC!", Color(0.8, 0.88, 1.0))
	se_durmio.emit()


## Escena: se lleva a alguien al saco aunque la IA esté apagada.
func agarrar(p: Personaje) -> void:
	_victima = p
	_objetivo = p
	_cambiar(Estado.CAPTURA)


func fraccion_sueno() -> float:
	return sueno / 100.0


# ---------------------------------------------------------------- navegación

func _dir_hacia(destino: Vector3, delta: float) -> Vector3:
	_t_ruta -= delta
	if _t_ruta <= 0.0 or destino.distance_to(_destino_ruta) > 1.0 or _ruta.is_empty():
		_t_ruta = 0.5
		_destino_ruta = destino
		_ruta = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, destino, true)
	while _ruta.size() > 1 and Vector2(_ruta[0].x - global_position.x, _ruta[0].z - global_position.z).length() < 0.6:
		_ruta.remove_at(0)
	var siguiente := destino if _ruta.is_empty() else _ruta[0]
	var hacia := siguiente - global_position
	hacia.y = 0.0
	if hacia.length() < 0.3:
		return Vector3.ZERO
	return hacia.normalized()


# ---------------------------------------------------------------- animación

func _animar(delta: float) -> void:
	_modelo.rotation.y = _orientacion
	var vel := Vector2(velocity.x, velocity.z).length()
	var marcha := clampf(vel / 3.0, 0.0, 1.0)
	var suave := 1.0 - exp(-10.0 * delta)
	var ahora := Time.get_ticks_msec() * 0.001
	if vel > 0.2:
		_t_paso += delta * (3.0 + vel * 1.3)
	var paso := sin(_t_paso)

	# Andar pesado y encorvado, balanceándose
	var incl := -0.3 - 0.1 * marcha
	var torso_z := paso * 0.1 * marcha + sin(ahora * 0.8) * 0.03
	var bd_x := 0.4 + paso * 0.25 * marcha     # brazo derecho (manaza) por delante
	var bi_x := 0.9                             # brazo izquierdo sujeta el farol
	var bd_z := 0.15
	var bi_z := -0.15
	var cab_x := 0.25 + sin(ahora * 1.1) * 0.05
	var piernas := paso * 0.5 * marcha

	match estado:
		Estado.PERSEGUIR:
			bd_x = 1.3 + paso * 0.15
			incl -= 0.1
		Estado.ARENA:
			# Levanta la mano, se carga y sopla
			var p := clampf(_t_estado / lerpf(1.1, 0.7, dificultad), 0.0, 1.0)
			bd_x = lerpf(0.4, 2.8, p) if not _arena_lanzada else 1.2
			bd_z = 0.4
			incl = lerpf(-0.3, 0.05, p) if not _arena_lanzada else -0.5
			cab_x = -0.1 if not _arena_lanzada else 0.3
		Estado.CAPTURA:
			var p := _t_estado / 1.1
			bd_x = 1.6 if p < 0.35 else lerpf(1.6, 3.0, (p - 0.35) / 0.65)
			bi_x = 1.6 if p < 0.35 else 1.0
			incl = -0.6 if p < 0.35 else -0.2
		Estado.ATURDIDO:
			torso_z = sin(ahora * 20.0) * 0.2
			cab_x = -0.3
		Estado.DORMIDO:
			incl = -0.75
			bd_x = 0.1
			bi_x = 0.1
			bd_z = 0.3
			bi_z = -0.3
			cab_x = 0.7 + sin(ahora * 1.5) * 0.05
			piernas = 0.0
			_modelo.position.y = lerpf(_modelo.position.y, -0.4, suave * 0.3)
		Estado.QUIETO:
			incl = -0.35 + sin(ahora * 1.2) * 0.03

	_torso.rotation.x = lerpf(_torso.rotation.x, incl, suave)
	_torso.rotation.z = lerpf(_torso.rotation.z, torso_z, suave)
	_torso.position.y = 1.0 + absf(cos(_t_paso)) * 0.06 * marcha
	_cabeza.rotation.x = lerpf(_cabeza.rotation.x, cab_x, suave)
	_brazo_der.rotation.x = lerpf(_brazo_der.rotation.x, bd_x, suave)
	_brazo_der.rotation.z = lerpf(_brazo_der.rotation.z, bd_z, suave)
	_brazo_izq.rotation.x = lerpf(_brazo_izq.rotation.x, bi_x, suave)
	_brazo_izq.rotation.z = lerpf(_brazo_izq.rotation.z, bi_z, suave)
	_pierna_izq.rotation.x = lerpf(_pierna_izq.rotation.x, piernas, suave * 1.5)
	_pierna_der.rotation.x = lerpf(_pierna_der.rotation.x, -piernas, suave * 1.5)
	_saco.rotation.z = 0.15 + sin(_t_paso) * 0.06 * marcha
	# El farol titila
	_farol_luz.light_energy = 1.3 + sin(ahora * 13.0) * 0.08 + sin(ahora * 7.3) * 0.06
