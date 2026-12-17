extends "res://scripts/partida.gd"
## Partida de verdad: «¡Sobrevive al Hombre del Saco!».
## 10 jugadores (tú + 9 bots) y el Hombre del Saco. Rondas 10 → 6 → 3 → 2;
## la final es en el dormitorio con las puertas cerradas: primero un duelo entre
## los dos últimos y luego el superviviente contra el Hombre del Saco
## (gana si lo duerme o si aguanta hasta que suene el despertador).

const RONDAS := [
	{"meta": 6, "tiempo": 75.0, "apagar": []},
	{"meta": 3, "tiempo": 70.0, "apagar": ["cocina"]},
	{"meta": 2, "tiempo": 60.0, "apagar": ["salon", "ninos"]},
]
const TIEMPO_FINAL := 75.0
const TIEMPO_DUELO := 45.0
const EVENTOS := ["apagon", "dobles", "prisa", "cafe"]
const VENTANA_VUELTA := 5.0
const SUENO_VUELTA := 80.0
const NOMBRES_BOTS := ["Bostezos", "Legañas", "Pantuflo", "Ronquidín", "Almohadón", "Modorro", "Siestecita", "Camisón", "Duermevela"]

var enemigo: HombreDelSaco
var jugadores: Array[Personaje] = []
var ronda := 0               ## 1..3 rondas; 4 = duelo; 5 = contra el Hombre del Saco
var fase := "intro"          ## intro, jugando, pausa_ronda, fin
var tiempo := 0.0
var eliminados: Array[Personaje] = []
var ganador: Personaje = null
var gana_enemigo := false

var _t_oscuridad := 0.0
var _marcador: Label
var _reloj: Label
var _cartel: Label
var _subcartel: Label
var _flecha: Label
var _barra_enemigo: ProgressBar
var _caja_enemigo: VBoxContainer
var _feed: VBoxContainer
var _resultados: Control
var _rondas_vivo := 0
var _evento_hecho := false
var _tiempo_ronda := 1.0
var _premio_texto := ""


func _crear_rivales(puntos: Array) -> void:
	jugador.nombre = "Tú"
	jugadores.append(jugador)
	var skins: Array = ModelosPersonajes.LISTA.duplicate()
	skins.erase(jugador.skin)
	skins.shuffle()
	var nombres: Array = NOMBRES_BOTS.duplicate()
	nombres.shuffle()
	for i in range(1, 10):
		var b := Personaje.new()
		b.es_muneco = true
		b.ia = "bot"
		b.dificultad = randf_range(0.1, 0.3)
		b.skin = skins[i % skins.size()]
		b.nombre = nombres[i - 1]
		b.position = puntos[i]
		b.rotation.y = randf() * TAU
		add_child(b)
		b.add_to_group("personajes")
		jugadores.append(b)
	for p in jugadores:
		p.eliminado.connect(_al_eliminar)
	enemigo = HombreDelSaco.new()
	add_child(enemigo)
	enemigo.position = Vector3(0, -50, 0)
	enemigo.capturo.connect(func(_v): pass)
	enemigo.se_durmio.connect(_al_dormir_enemigo)
	enemigo.rescatado.connect(func(v, por): _noticia("¡%s rescata a %s!" % [por.nombre if por is Personaje else "Alguien", v.nombre]))


func _empezar() -> void:
	Personaje.remate_libre = false
	jugador.golpe_acertado.connect(func(_f): Ajustes.sumar_mision("golpes"))
	_quietos(true)
	_siguiente_ronda()


func _texto_ayuda() -> String:
	return "¡Que no te pille el Hombre del Saco! Empuja a los demás para que caigan ellos"


func _texto_reiniciar() -> String:
	return "REVANCHA"


func _consejo_sonambulo() -> String:
	if not jugador.vuelta_usada and ronda <= 2:
		return "Si por tu culpa alguien queda grogui y el Saco se lo lleva enseguida, ¡vuelves a jugar!"
	return "Ronca (RONCAR) o asusta (¡BUU!) a los que siguen despiertos"


func _despertar_jugador() -> void:
	pass   # En la partida de verdad no se puede despertar a voluntad


func vivos() -> Array[Personaje]:
	var r: Array[Personaje] = []
	for p in jugadores:
		if p.esta_en_juego():
			r.append(p)
	return r


func _quietos(si: bool) -> void:
	for p in jugadores:
		p.puede_actuar = (not si) or (p.estado == Personaje.Estado.SONAMBULO and ronda < 4)


# ---------------------------------------------------------------- rondas

func _siguiente_ronda() -> void:
	ronda += 1
	fase = "intro"
	enemigo.activar(false)
	if ronda <= RONDAS.size():
		var r: Dictionary = RONDAS[ronda - 1]
		tiempo = r["tiempo"]
		_tiempo_ronda = tiempo
		_evento_hecho = false
		Personaje.multiplicador_golpes = 1.0
		for z in r["apagar"]:
			casa.apagar(z)
		enemigo.ronda = ronda
		var quedan := vivos().size()
		_anunciar("RONDA %d" % ronda, "Quedan %d · el Saco se lleva a %d" % [quedan, quedan - int(r["meta"])])
		if not (r["apagar"] as Array).is_empty():
			_noticia("¡Se apagan las luces! A oscuras da más sueño")
		await get_tree().create_timer(2.5).timeout
		if ronda == 1:
			enemigo.aparecer(_punto_lejos(), 0.0)
		else:
			enemigo.global_position = _punto_lejos()
		_quietos(false)
		await get_tree().create_timer(1.0).timeout
		enemigo.activar(true)
		fase = "jugando"
	elif ronda == 4:
		_preparar_final()
	elif ronda == 5:
		_contra_el_saco()


func _preparar_final() -> void:
	_quietos(true)
	Sonido.musica("final")
	Personaje.remate_libre = true
	enemigo.global_position = Vector3(0, -50, 0)
	var dos := vivos()
	var centro := casa.centro_dormitorio()
	_fundir()
	await get_tree().create_timer(0.4).timeout
	for i in dos.size():
		var p := dos[i]
		p.global_position = centro + Vector3(-2.5 + 5.0 * i, 0.2, 0)
		p.velocity = Vector3.ZERO
		p.mirar_hacia(centro)
		p.sueno = 0.0
	# Los sonámbulos solo miran (fuera del dormitorio)
	for p in jugadores:
		if p.estado == Personaje.Estado.SONAMBULO:
			p.puede_actuar = false
			if casa.zona_de(p.global_position) == "dormitorio":
				p.global_position = casa.punto_aleatorio(false)
	casa.cerrar_dormitorio()
	_anunciar("¡LA FINAL!", "%s contra %s · solo puede quedar uno" % [dos[0].nombre, dos[1].nombre])
	await get_tree().create_timer(3.0).timeout
	for p in dos:
		p.puede_actuar = true
	tiempo = TIEMPO_DUELO
	fase = "jugando"


func _contra_el_saco() -> void:
	fase = "intro"
	Sonido.musica("final")
	var ultimo := vivos()[0]
	ultimo.puede_actuar = false
	Personaje.remate_libre = false
	_anunciar("¡EL HOMBRE DEL SACO!", "Duérmelo a almohadazos o aguanta %d s" % int(TIEMPO_FINAL))
	await get_tree().create_timer(1.5).timeout
	enemigo.ronda = 1
	enemigo.aparecer(casa.punto_armario(), PI * 0.5)
	enemigo.empezar_final()
	await get_tree().create_timer(1.5).timeout
	ultimo.puede_actuar = true
	ultimo.sueno = minf(ultimo.sueno, 30.0)
	enemigo.activar(true)
	tiempo = TIEMPO_FINAL
	fase = "jugando"


func _punto_lejos() -> Vector3:
	var mejor := casa.punto_aleatorio(true)
	var mejor_d := -1.0
	for k in 12:
		var p := casa.punto_aleatorio(true)
		var dmin := INF
		for v in vivos():
			dmin = minf(dmin, v.global_position.distance_to(p))
		if dmin > mejor_d:
			mejor_d = dmin
			mejor = p
	return mejor


func _process(delta: float) -> void:
	super(delta)
	_actualizar_hud()
	# Música dinámica: cuanto más cerca el Hombre del Saco, más suena la versión de peligro
	var nivel := 0.0
	if enemigo.activo and jugador.esta_en_juego() and ronda <= 3:
		nivel = clampf((13.0 - enemigo.global_position.distance_to(jugador.global_position)) / 9.0, 0.0, 1.0)
	Sonido.peligro(nivel)
	if fase != "jugando":
		return
	tiempo -= delta
	# A oscuras entra sueño
	_t_oscuridad -= delta
	if _t_oscuridad <= 0.0:
		_t_oscuridad = 0.5
		for p in vivos():
			if p.estado == Personaje.Estado.DESPIERTO and casa.zona_apagada(p.global_position):
				p.sumar_sueno_suave(0.9)
	if ronda <= 3 and not _evento_hecho and tiempo < _tiempo_ronda * 0.55:
		_evento_hecho = true
		_evento(EVENTOS.pick_random())
	if tiempo <= 0.0:
		_se_acabo_el_tiempo()


## Eventos sorpresa a mitad de ronda.
func _evento(cual: String) -> void:
	match cual:
		"apagon":
			_anunciar("¡APAGÓN TOTAL!", "10 segundos a oscuras... ¡cuidado!")
			casa.apagon_total(10.0)
		"dobles":
			_anunciar("¡ALMOHADAS DOBLES!", "15 segundos: los golpes dan el doble de sueño")
			Personaje.multiplicador_golpes = 2.0
			get_tree().create_timer(15.0).timeout.connect(func(): Personaje.multiplicador_golpes = 1.0)
		"prisa":
			_anunciar("¡EL SACO TIENE PRISA!", "Corre más durante 12 segundos")
			enemigo.prisa = 1.4
			get_tree().create_timer(12.0).timeout.connect(func(): enemigo.prisa = 1.0)
		"cafe":
			_anunciar("¡HA LLEGADO EL CAFÉ!", "Coge una taza: quita sueño")
			for k in 3:
				casa.add_child(Trampa.crear("cafe", casa.punto_aleatorio(true)))


func _se_acabo_el_tiempo() -> void:
	if ronda <= 3:
		# El Saco se lleva al que más sueño tiene hasta llegar a la meta
		var meta: int = RONDAS[ronda - 1]["meta"]
		var lista := vivos()
		lista.sort_custom(func(a, b): return a.sueno > b.sueno)
		_noticia("¡Se acabó el tiempo! El Saco se lleva a los más dormidos")
		for p in lista:
			if vivos().size() <= meta:
				break
			p.recibir_sueno(200.0, enemigo)
			p.capturar(enemigo)
	elif ronda == 4:
		# Duelo sin ganador: pierde el que más sueño tiene
		var lista := vivos()
		lista.sort_custom(func(a, b): return a.sueno > b.sueno)
		lista[0].recibir_sueno(200.0)
		lista[0].recibir_golpe(lista[1], Vector3(0, 3, 0), 10.0)
	elif ronda == 5:
		# ¡RIIING! Suena el despertador: has aguantado
		fase = "fin"
		ganador = vivos()[0] if not vivos().is_empty() else null
		enemigo.activar(false)
		Estilo.onomatopeya(self, enemigo.global_position + Vector3(0, 3.0, 0), "¡RIIIING!", Color(1.0, 0.9, 0.4))
		Sonido.efecto("despertador")
		_terminar()


func _al_eliminar(victima: Personaje, por: Node) -> void:
	if eliminados.has(victima):
		return
	eliminados.append(victima)
	var quien: String = "el Hombre del Saco" if por == enemigo else (por.nombre if por is Personaje else "el sueño")
	_noticia("%s → %s" % [quien, victima.nombre])
	# Regla de vuelta de los sonámbulos
	var tumbador = victima.get("_tumbado_por")
	if por == enemigo and ronda <= 2 and tumbador is Personaje:
		var s := tumbador as Personaje
		if s.estado == Personaje.Estado.SONAMBULO and not s.vuelta_usada and victima.segundos_en_grogui() <= VENTANA_VUELTA:
			s.volver_a_la_partida(SUENO_VUELTA)
			_noticia("¡%s vuelve a la partida en lugar de %s!" % [s.nombre, victima.nombre])
			eliminados.erase(s)
	if victima == jugador and ronda < 5:
		_anunciar("¡TE HAN PILLADO!", "Ahora eres un Sonámbulo: ¡a molestar!")
	_comprobar_ronda.call_deferred()


func _comprobar_ronda() -> void:
	if fase != "jugando":
		return
	var n := vivos().size()
	if ronda <= 3 and n <= int(RONDAS[ronda - 1]["meta"]):
		fase = "pausa_ronda"
		enemigo.activar(false)
		if jugador.esta_en_juego():
			_rondas_vivo += 1
			Ajustes.sumar_mision("rondas")
		_anunciar("¡FIN DE LA RONDA %d!" % ronda, "Siguen %d" % n)
		await get_tree().create_timer(3.0).timeout
		_siguiente_ronda()
	elif ronda == 4 and n <= 1:
		fase = "pausa_ronda"
		if n == 0:
			gana_enemigo = true
			fase = "fin"
			_terminar()
			return
		_anunciar("¡%s GANA EL DUELO!" % vivos()[0].nombre.to_upper(), "Pero algo se mueve en el armario...")
		await get_tree().create_timer(3.0).timeout
		_siguiente_ronda()
	elif ronda == 5 and n == 0:
		fase = "fin"
		gana_enemigo = true
		enemigo.activar(false)
		_terminar()


func _al_dormir_enemigo() -> void:
	if ronda == 5 and fase == "jugando":
		fase = "fin"
		ganador = vivos()[0] if not vivos().is_empty() else null
		_terminar()


func _terminar() -> void:
	for p in jugadores:
		p.puede_actuar = false
	var titulo := ""
	if gana_enemigo or ganador == null:
		titulo = "¡GANA EL HOMBRE DEL SACO!"
	elif ganador == jugador:
		titulo = "¡HAS GANADO!"
	else:
		titulo = "¡GANA %s!" % ganador.nombre.to_upper()
	Sonido.musica("")
	Sonido.efecto("victoria" if ganador == jugador else "derrota")
	_premios()
	await get_tree().create_timer(2.5).timeout
	_mostrar_resultados(titulo)


# ---------------------------------------------------------------- interfaz

func _interfaz_extra(raiz: Control) -> void:
	tactiles.al_despertar = Callable()
	_marcador = Tema.etiqueta("", 26, true)
	_marcador.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_marcador.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_marcador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marcador.position.y = 14
	raiz.add_child(_marcador)
	_reloj = Tema.etiqueta("", 34, true, Tema.AMARILLO)
	_reloj.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_reloj.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reloj.position.y = 46
	raiz.add_child(_reloj)
	_consejo.position.y = 96
	_aviso_fijado.position.y = 130

	_cartel = Tema.etiqueta("", 64, true, Tema.AMARILLO)
	_cartel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_cartel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cartel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartel.position.y -= 90
	_cartel.modulate.a = 0.0
	raiz.add_child(_cartel)
	_subcartel = Tema.etiqueta("", 28, true)
	_subcartel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_subcartel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_subcartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subcartel.position.y -= 10
	_subcartel.modulate.a = 0.0
	raiz.add_child(_subcartel)

	# Aviso de espalda: ¡el Saco está cerca y no lo ves!
	_flecha = Tema.etiqueta("!", 60, true, Color(1.0, 0.45, 0.35))
	_flecha.visible = false
	raiz.add_child(_flecha)

	# Barra de sueño del Hombre del Saco (solo en la final)
	_caja_enemigo = VBoxContainer.new()
	_caja_enemigo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_caja_enemigo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caja_enemigo.position.y = 150
	_caja_enemigo.visible = false
	_caja_enemigo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_caja_enemigo)
	var nombre_e := Tema.etiqueta("Sueño del Hombre del Saco", 20, true)
	nombre_e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja_enemigo.add_child(nombre_e)
	_barra_enemigo = ProgressBar.new()
	_barra_enemigo.custom_minimum_size = Vector2(420, 22)
	_barra_enemigo.show_percentage = false
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(1, 1, 1, 0.3)
	fondo.set_corner_radius_all(11)
	fondo.set_border_width_all(3)
	fondo.border_color = Tema.OSCURO
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Color(0.75, 0.55, 1.0)
	lleno.set_corner_radius_all(11)
	_barra_enemigo.add_theme_stylebox_override("background", fondo)
	_barra_enemigo.add_theme_stylebox_override("fill", lleno)
	_caja_enemigo.add_child(_barra_enemigo)

	_feed = VBoxContainer.new()
	_feed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.position = Vector2(-30, 100)
	_feed.alignment = BoxContainer.ALIGNMENT_END
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_feed)


func _actualizar_hud() -> void:
	if _marcador == null:
		return
	var n := vivos().size()
	match ronda:
		1, 2, 3:
			_marcador.text = "Ronda %d · despiertos %d → %d" % [ronda, n, int(RONDAS[ronda - 1]["meta"])]
		4:
			_marcador.text = "Final · el duelo"
		5:
			_marcador.text = "Final · contra el Hombre del Saco"
		_:
			_marcador.text = ""
	_reloj.text = "%d" % ceili(maxf(tiempo, 0.0)) if fase == "jugando" else ""
	_reloj.modulate = Color(1, 0.5, 0.4) if tiempo < 10.0 else Color.WHITE
	_caja_enemigo.visible = ronda == 5 and fase != "fin"
	_barra_enemigo.value = enemigo.sueno
	_actualizar_flecha()


func _actualizar_flecha() -> void:
	_flecha.visible = false
	if not enemigo.activo or not jugador.esta_en_juego() or camara == null:
		return
	var d := enemigo.global_position.distance_to(jugador.global_position)
	if d > 9.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var punto := enemigo.global_position + Vector3(0, 1.5, 0)
	var tam := get_viewport().get_visible_rect().size
	var en_pantalla := not cam.is_position_behind(punto)
	var pos := cam.unproject_position(punto)
	if en_pantalla and Rect2(Vector2.ZERO, tam).grow(-40).has_point(pos):
		return
	# Hacia dónde está, en el plano de la cámara
	var local := cam.global_transform.affine_inverse() * punto
	var dir := Vector2(local.x, -local.y)
	if local.z > 0.0:
		dir = Vector2(local.x, absf(local.y) + 2.0)
	dir = dir.normalized()
	var c := tam * 0.5
	var borde := c + dir * minf(c.x - 60.0, c.y - 60.0) / maxf(absf(dir.x), absf(dir.y)) * Vector2(absf(dir.x), absf(dir.y)).length()
	borde = borde.clamp(Vector2(40, 40), tam - Vector2(80, 90))
	_flecha.visible = true
	_flecha.position = borde
	_flecha.text = "¡!" if d < 4.5 else "!"
	_flecha.scale = Vector2.ONE * (1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.015))


func _anunciar(titulo: String, sub := "") -> void:
	Sonido.efecto("campana")
	_cartel.text = titulo
	_subcartel.text = sub
	for e in [_cartel, _subcartel]:
		var t := create_tween()
		e.scale = Vector2.ONE * 1.3
		e.pivot_offset = e.size * 0.5
		t.tween_property(e, "modulate:a", 1.0, 0.2)
		t.parallel().tween_property(e, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(2.2)
		t.tween_property(e, "modulate:a", 0.0, 0.4)


func _noticia(texto: String) -> void:
	var l := Tema.etiqueta(texto, 18, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_feed.add_child(l)
	if _feed.get_child_count() > 5:
		_feed.get_child(0).queue_free()
	var t := create_tween()
	t.tween_interval(5.0)
	t.tween_property(l, "modulate:a", 0.0, 0.6)
	t.tween_callback(l.queue_free)


func _fundir() -> void:
	var t := create_tween()
	t.tween_property(_fundido, "modulate:a", 1.0, 0.35)
	t.tween_interval(0.2)
	t.tween_property(_fundido, "modulate:a", 0.0, 0.5)


func _mostrar_resultados(titulo: String) -> void:
	_resultados = Control.new()
	_resultados.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pausa.get_parent().add_child(_resultados)
	_pausa.get_parent().move_child(_resultados, _pausa.get_index())
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.04, 0.12, 0.65)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_resultados.add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_resultados.add_child(centro)
	var panel := PanelContainer.new()
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	caja.custom_minimum_size = Vector2(560, 0)
	panel.add_child(caja)
	var t := Tema.etiqueta(titulo, 44, true, Tema.AMARILLO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(t)
	# Clasificación: el ganador, luego al revés de como cayeron
	var orden: Array[Personaje] = []
	for p in vivos():
		orden.append(p)
	var caidos := eliminados.duplicate()
	caidos.reverse()
	for p in caidos:
		if not orden.has(p):
			orden.append(p)
	var titulos := _titulos_graciosos()
	for i in orden.size():
		var p := orden[i]
		var linea := "%d. %s" % [i + 1, p.nombre]
		if titulos.has(p):
			linea += "  ·  " + titulos[p]
		var l := Tema.etiqueta(linea, 20 if i > 0 else 24, i == 0, Tema.AMARILLO if p == jugador else Color.WHITE)
		caja.add_child(l)
	var premio := Tema.etiqueta(_premio_texto, 20, true, Color(0.6, 1.0, 0.65))
	premio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(premio)
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 18)
	caja.add_child(botones)
	var otra := Tema.boton("REVANCHA", Tema.AMARILLO)
	otra.pressed.connect(func(): get_tree().reload_current_scene())
	botones.add_child(otra)
	var inicio := Tema.boton("INICIO")
	inicio.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/inicio.tscn"))
	botones.add_child(inicio)
	otra.grab_focus()


func _premios() -> void:
	var gano := ganador == jugador and not gana_enemigo
	var exp_g := 20 + 25 * _rondas_vivo + (80 if gano else 0)
	var alm := 10 + 15 * _rondas_vivo + (60 if gano else 0)
	Ajustes.partidas += 1
	if gano:
		Ajustes.victorias += 1
	var subio := Ajustes.premiar(exp_g, alm)
	_premio_texto = "+%d almohadas · +%d de experiencia" % [alm, exp_g]
	if subio:
		_premio_texto += " · ¡NIVEL %d!" % Ajustes.nivel


func _titulos_graciosos() -> Dictionary:
	var r := {}
	if not eliminados.is_empty():
		r[eliminados[0]] = "El primero en roncar"
	for p in jugadores:
		if p.vuelta_usada:
			r[p] = "Resucitado del pijama"
	if ganador:
		r[ganador] = "Insomne profesional"
	elif gana_enemigo and not eliminados.is_empty():
		r[eliminados[-1]] = "Casi, casi..."
	return r
