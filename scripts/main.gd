extends Node3D
## Escena de prueba de la fase 2: un dormitorio con el jugador, tres muñecos
## de práctica y cojines y cajas que se pueden tirar por los aires.

const VERSION_TEXTO := "SleepCrash 0.1 · Fase 2: muñeco, cámara y controles"

var jugador: Personaje
var camara: CamaraTercera
var tactiles: ControlesTactiles
var _fps: Label
var _aviso_fijado: Label


func _ready() -> void:
	Controles.configurar()
	_crear_ambiente()
	_crear_dormitorio()
	_crear_objetos_sueltos()

	jugador = Personaje.new()
	jugador.nombre = "Tú"
	jugador.position = Vector3(0, 0.1, 4)
	add_child(jugador)
	jugador.add_to_group("personajes")

	var colores := [
		[Color(0.98, 0.84, 0.3), Color(1.0, 0.95, 0.7), Color(1.0, 0.6, 0.2)],      # Pato
		[Color(0.45, 0.78, 0.4), Color(0.7, 0.92, 0.6), Color(0.3, 0.6, 0.3)],      # Dino
		[Color(0.85, 0.55, 0.85), Color(0.95, 0.8, 0.95), Color(0.6, 0.35, 0.7)],   # Morado
	]
	var posiciones := [Vector3(-3, 0.1, -1), Vector3(0, 0.1, -3), Vector3(3, 0.1, -1)]
	for i in 3:
		var m := Personaje.new()
		m.es_muneco = true
		m.nombre = "Muñeco %d" % (i + 1)
		m.color_pijama = colores[i][0]
		m.color_rayas = colores[i][1]
		m.color_gorro = colores[i][2]
		m.position = posiciones[i]
		m.rotation.y = PI
		add_child(m)
		m.add_to_group("personajes")

	camara = CamaraTercera.new()
	camara.objetivo = jugador
	add_child(camara)
	jugador.camara = camara

	_crear_interfaz()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("fijar"):
		alternar_fijado()
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
	var rival := jugador.objetivo_fijado
	_aviso_fijado.visible = rival != null and is_instance_valid(rival)
	if _aviso_fijado.visible:
		_aviso_fijado.text = "Fijado: %s" % rival.nombre


## Fija la cámara en el rival más cercano; si ya hay uno, lo suelta.
func alternar_fijado() -> void:
	if jugador.objetivo_fijado:
		jugador.objetivo_fijado = null
		return
	var mejor: Personaje = null
	var mejor_d := 12.0
	for n in get_tree().get_nodes_in_group("personajes"):
		var p := n as Personaje
		if p == null or p == jugador:
			continue
		var d := p.global_position.distance_to(jugador.global_position)
		if d < mejor_d:
			mejor_d = d
			mejor = p
	jugador.objetivo_fijado = mejor


# ---------------------------------------------------------------- escena

func _crear_ambiente() -> void:
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_COLOR
	entorno.background_color = Color(0.16, 0.18, 0.32)
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.78, 0.8, 0.95)
	entorno.ambient_light_energy = 0.32
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var mundo := WorldEnvironment.new()
	mundo.environment = entorno
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 35, 0)
	sol.light_energy = 0.75
	sol.light_color = Color(1.0, 0.96, 0.88)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 30.0
	add_child(sol)

	# Luz cálida de la lamparita de la mesilla
	var lampara := OmniLight3D.new()
	lampara.position = Vector3(-6.3, 1.6, -7.0)
	lampara.light_color = Color(1.0, 0.8, 0.5)
	lampara.light_energy = 0.9
	lampara.omni_range = 6.0
	add_child(lampara)


func _caja(pos: Vector3, tam: Vector3, color: Color, solida := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = tam
	mi.mesh = malla
	mi.material_override = Estilo.material(color)
	if not solida:
		mi.position = pos
		add_child(mi)
		return mi
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Estilo.CAPA_MUNDO
	cuerpo.collision_mask = 0
	cuerpo.position = pos
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = tam
	forma.shape = bx
	cuerpo.add_child(forma)
	cuerpo.add_child(mi)
	add_child(cuerpo)
	return cuerpo


func _crear_dormitorio() -> void:
	var ancho := 16.0
	var fondo := 16.0
	var alto := 4.0
	var pared := Color(0.62, 0.72, 0.9)
	# Suelo de madera con tablas
	_caja(Vector3(0, -0.25, 0), Vector3(ancho, 0.5, fondo), Color(0.78, 0.58, 0.38))
	for i in range(-7, 8, 2):
		_caja(Vector3(i, 0.005, 0), Vector3(0.04, 0.01, fondo), Color(0.66, 0.47, 0.3), false)
	# Paredes
	_caja(Vector3(0, alto * 0.5, -fondo * 0.5 - 0.25), Vector3(ancho, alto, 0.5), pared)
	_caja(Vector3(0, alto * 0.5, fondo * 0.5 + 0.25), Vector3(ancho, alto, 0.5), pared)
	_caja(Vector3(-ancho * 0.5 - 0.25, alto * 0.5, 0), Vector3(0.5, alto, fondo), pared)
	_caja(Vector3(ancho * 0.5 + 0.25, alto * 0.5, 0), Vector3(0.5, alto, fondo), pared)
	# Rodapié
	_caja(Vector3(0, 0.12, -fondo * 0.5 + 0.02), Vector3(ancho, 0.24, 0.06), Color(0.95, 0.95, 1.0), false)
	# Alfombra
	_caja(Vector3(0, 0.01, 1), Vector3(6, 0.02, 4.5), Color(0.55, 0.45, 0.75), false)

	# Cama grande al fondo, con colcha morada y estrellas
	_caja(Vector3(-3.5, 0.35, -5.8), Vector3(3.4, 0.7, 4.0), Color(0.6, 0.4, 0.25))
	_caja(Vector3(-3.5, 0.85, -5.6), Vector3(3.2, 0.3, 3.6), Color(0.52, 0.38, 0.78))
	_caja(Vector3(-3.5, 1.4, -7.85), Vector3(3.4, 1.4, 0.2), Color(0.55, 0.36, 0.22))
	_caja(Vector3(-4.3, 1.1, -7.2), Vector3(1.2, 0.25, 0.6), Color(0.96, 0.96, 1.0))
	_caja(Vector3(-2.7, 1.1, -7.2), Vector3(1.2, 0.25, 0.6), Color(0.96, 0.96, 1.0))
	for e in [Vector3(-4.2, 1.01, -5.0), Vector3(-2.8, 1.01, -4.5), Vector3(-3.6, 1.01, -6.1)]:
		_caja(e, Vector3(0.22, 0.02, 0.22), Color(1.0, 0.88, 0.35), false)
	# Mesilla con lámpara
	_caja(Vector3(-6.3, 0.45, -7.0), Vector3(1.0, 0.9, 0.9), Color(0.62, 0.42, 0.26))
	_caja(Vector3(-6.3, 1.1, -7.0), Vector3(0.18, 0.4, 0.18), Color(0.3, 0.3, 0.4), false)
	_caja(Vector3(-6.3, 1.45, -7.0), Vector3(0.55, 0.35, 0.55), Color(0.4, 0.6, 0.9), false)
	# Armario a la derecha
	_caja(Vector3(6.6, 1.5, -5.0), Vector3(1.4, 3.0, 3.0), Color(0.7, 0.5, 0.32))
	_caja(Vector3(5.88, 1.5, -5.0), Vector3(0.04, 2.8, 0.05), Color(0.4, 0.28, 0.18), false)
	# Escritorio y silla
	_caja(Vector3(5.5, 0.8, 3.5), Vector3(2.4, 0.12, 1.2), Color(0.85, 0.7, 0.5))
	_caja(Vector3(4.5, 0.4, 3.0), Vector3(0.12, 0.8, 0.12), Color(0.6, 0.45, 0.3))
	_caja(Vector3(6.5, 0.4, 3.0), Vector3(0.12, 0.8, 0.12), Color(0.6, 0.45, 0.3))
	_caja(Vector3(4.5, 0.4, 4.0), Vector3(0.12, 0.8, 0.12), Color(0.6, 0.45, 0.3))
	_caja(Vector3(6.5, 0.4, 4.0), Vector3(0.12, 0.8, 0.12), Color(0.6, 0.45, 0.3))
	# Literas de saco de dormir en el suelo (decorado de la zona de dormidos)
	for i in 3:
		_caja(Vector3(-5.8, 0.12, 2.0 + i * 1.3), Vector3(2.2, 0.24, 1.0), [Color(0.95, 0.45, 0.4), Color(0.4, 0.6, 0.95), Color(0.95, 0.75, 0.3)][i])
	# Ventana con cortinas
	_caja(Vector3(2.0, 2.3, -7.98), Vector3(2.4, 1.6, 0.04), Color(0.55, 0.8, 1.0), false)
	_caja(Vector3(0.6, 2.2, -7.95), Vector3(0.4, 2.2, 0.06), Color(0.6, 0.3, 0.55), false)
	_caja(Vector3(3.4, 2.2, -7.95), Vector3(0.4, 2.2, 0.06), Color(0.6, 0.3, 0.55), false)
	# Una plataforma baja (baúl de juguetes) para probar los saltos
	_caja(Vector3(2.5, 0.35, 5.5), Vector3(1.8, 0.7, 1.1), Color(0.9, 0.35, 0.35))


func _crear_objetos_sueltos() -> void:
	var colores := [Color(1, 0.6, 0.6), Color(0.6, 0.85, 1), Color(1, 0.9, 0.5), Color(0.75, 1, 0.7)]
	for i in 8:
		var cuerpo := RigidBody3D.new()
		cuerpo.collision_layer = Estilo.CAPA_OBJETOS
		cuerpo.collision_mask = Estilo.CAPA_MUNDO | Estilo.CAPA_PERSONAJES | Estilo.CAPA_OBJETOS
		var es_cojin := i % 2 == 0
		var tam := Vector3(0.7, 0.25, 0.7) if es_cojin else Vector3(0.6, 0.6, 0.6)
		cuerpo.mass = 0.6 if es_cojin else 1.5
		var forma := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = tam
		forma.shape = bx
		cuerpo.add_child(forma)
		var mi := MeshInstance3D.new()
		var malla := BoxMesh.new()
		malla.size = tam
		mi.mesh = malla
		mi.material_override = Estilo.material(colores[i % colores.size()])
		cuerpo.add_child(mi)
		var angulo := TAU * i / 8.0
		cuerpo.position = Vector3(cos(angulo) * 5.0, 0.6 + i * 0.05, sin(angulo) * 4.0 + 0.5)
		cuerpo.rotation.y = angulo
		add_child(cuerpo)


# ---------------------------------------------------------------- interfaz

func _crear_interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)

	tactiles = ControlesTactiles.new()
	tactiles.camara = camara
	tactiles.al_fijar = alternar_fijado
	capa.add_child(tactiles)

	var titulo := Label.new()
	titulo.text = VERSION_TEXTO
	titulo.position = Vector2(24, 16)
	titulo.add_theme_font_size_override("font_size", 20)
	titulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	titulo.add_theme_constant_override("outline_size", 6)
	capa.add_child(titulo)

	_fps = Label.new()
	_fps.position = Vector2(24, 44)
	_fps.add_theme_font_size_override("font_size", 16)
	_fps.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_fps.add_theme_constant_override("outline_size", 5)
	capa.add_child(_fps)

	_aviso_fijado = Label.new()
	_aviso_fijado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso_fijado.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso_fijado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_fijado.position.y = 20
	_aviso_fijado.add_theme_font_size_override("font_size", 22)
	_aviso_fijado.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_aviso_fijado.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_aviso_fijado.add_theme_constant_override("outline_size", 6)
	capa.add_child(_aviso_fijado)

	# Ayuda breve que desaparece sola
	var ayuda := Label.new()
	ayuda.text = "Joystick a la izquierda · desliza a la derecha para mirar · dale almohadazos a los muñecos"
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ayuda.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ayuda.add_theme_font_size_override("font_size", 22)
	ayuda.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	ayuda.add_theme_constant_override("outline_size", 7)
	capa.add_child(ayuda)
	ayuda.position.y = 90
	var t := create_tween()
	t.tween_interval(5.0)
	t.tween_property(ayuda, "modulate:a", 0.0, 1.0)
	t.tween_callback(ayuda.queue_free)
