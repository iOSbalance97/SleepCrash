extends SceneTree
## Hojas de presentación de los diseños nuevos (personajes, caras y Hombre del Saco).

var raiz: Node3D
var cam: Camera3D
var capa: CanvasLayer
var f := 0
var paso := 0
var M2
var ME


func _initialize():
	M2 = load("res://scripts/modelado/modelos_personajes2.gd")
	ME = load("res://scripts/modelado/modelos_enemigos.gd")
	root.size = Vector2i(1600, 900)
	raiz = Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.19, 0.36)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.9)
	e.ambient_light_energy = 0.3
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.72
	env.environment = e
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.75, 0.5, 0)
	sol.light_energy = 0.75
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var contra := DirectionalLight3D.new()
	contra.rotation = Vector3(-0.3, PI + 0.6, 0)
	contra.light_energy = 0.3
	contra.light_color = Color(0.6, 0.7, 1.0)
	raiz.add_child(contra)
	cam = Camera3D.new()
	raiz.add_child(cam)
	capa = CanvasLayer.new()
	root.add_child(capa)


func _limpiar():
	for n in raiz.get_children():
		if n.has_meta("borrar"):
			n.free()
	for n in capa.get_children():
		n.free()


func _suelo(tam: Vector2, color: Color):
	var c = Constructor.new()
	c.cilindro(Vector3(0, -0.05, 0), 1.0, 0.1, color, Constructor.Patron.MOQUETA, 0.04, 48)
	var mi := MeshInstance3D.new()
	mi.mesh = c.malla()
	mi.scale = Vector3(tam.x, 1, tam.y)
	mi.set_meta("borrar", true)
	raiz.add_child(mi)


func _pieza(padre: Node3D, malla: Mesh, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	padre.add_child(p)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	p.add_child(mi)
	return p


func _personaje(id: String, pos: Vector3, rot_y: float, expresion := "", pose := 0) -> Node3D:
	var m: Dictionary = M2.mallas(id)
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	n.set_meta("borrar", true)
	raiz.add_child(n)
	var pi_ := _pieza(n, m["pierna_izq"], Vector3(-0.13, 0.6, 0))
	var pd := _pieza(n, m["pierna_der"], Vector3(0.13, 0.6, 0))
	var t := _pieza(n, m["torso"], Vector3(0, 0.95, 0))
	var c := _pieza(t, m["cabeza"], Vector3(0, 0.6, 0))
	if expresion == "":
		expresion = M2.DATOS[id]["ojos"]
	var cara := MeshInstance3D.new()
	cara.mesh = m["caras"][expresion]
	c.add_child(cara)
	if id == "astronauta":
		var casco := MeshInstance3D.new()
		casco.mesh = M2.casco_astronauta()
		casco.position.y = M2.CENTRO_CABEZA + 0.02
		c.add_child(casco)
	var bi := _pieza(t, m["brazo_izq"], Vector3(-0.3, 0.24, 0))
	var bd := _pieza(t, m["brazo_der"], Vector3(0.3, 0.24, 0))
	var ai := _pieza(bi, m["antebrazo_izq"], Vector3(0, M2.CODO, 0))
	var ad := _pieza(bd, m["antebrazo_der"], Vector3(0, M2.CODO, 0))
	# Pose simpática
	match pose:
		0:
			bi.rotation.z = -0.35; bd.rotation.z = 0.35
			ai.rotation.x = 0.5; ad.rotation.x = 0.3
			c.rotation.z = 0.08
		1:  # saluda
			bi.rotation.z = -0.3; bd.rotation.z = 2.4; ad.rotation.z = 0.5
			c.rotation.z = -0.1
		2:  # almohada en alto
			bi.rotation.x = 2.6; bd.rotation.x = 2.6; ai.rotation.x = 0.4; ad.rotation.x = 0.4
			t.rotation.x = 0.1
		3:  # asustado
			bi.rotation = Vector3(1.2, 0, -0.6); bd.rotation = Vector3(1.2, 0, 0.6)
			ai.rotation.x = 1.4; ad.rotation.x = 1.4
			t.rotation.x = -0.15
			pi_.rotation.x = 0.3
	if pose == 2:
		var almo = Constructor.new()
		almo.caja(Vector3.ZERO, Vector3(0.7, 0.18, 0.45), Color(0.98, 0.97, 0.94), Constructor.Patron.RAYAS, 0.08)
		var mi := MeshInstance3D.new()
		mi.mesh = almo.malla()
		mi.position = Vector3(0, 2.25, -0.05)
		n.add_child(mi)
	return n


func _saco(pos: Vector3, rot_y: float, escala := 0.85) -> Node3D:
	var m: Dictionary = ME.hombre_del_saco2()
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * escala
	n.set_meta("borrar", true)
	raiz.add_child(n)
	var pi_ := _pieza(n, m["pierna_izq"], Vector3(-0.22, 1.0, 0))
	var pd := _pieza(n, m["pierna_der"], Vector3(0.22, 1.0, 0))
	pi_.rotation.x = 0.3; pd.rotation.x = -0.25
	var t := _pieza(n, m["torso"], Vector3(0, 1.0, 0))
	t.rotation.x = -0.32
	var c := _pieza(t, m["cabeza"], Vector3(0, 1.1, -0.08))
	c.rotation.x = 0.35
	var ojos := MeshInstance3D.new()
	ojos.mesh = m["ojos"]
	c.add_child(ojos)
	var bi := _pieza(t, m["brazo_izq"], Vector3(-0.56, 0.82, 0))
	var bd := _pieza(t, m["brazo_der"], Vector3(0.56, 0.82, 0))
	bi.rotation = Vector3(0.9, 0, -0.15)
	bd.rotation = Vector3(1.25, 0, 0.25)
	var saco := _pieza(t, m["saco"], Vector3(0.1, 0.5, 0.75))
	saco.rotation = Vector3(0.35, 0, 0.2)
	var farol := _pieza(bi, m["farol"], Vector3(0, -1.48, -0.05))
	farol.rotation.x = -0.9
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.8, 0.45)
	luz.light_energy = 2.2
	luz.omni_range = 5.0
	luz.position.y = 0.15
	farol.add_child(luz)
	return n


func _texto(t: String, pos3: Vector3, tam := 26, color := Color.WHITE):
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", load("res://fuentes/ArchivoBlack-Regular.ttf"))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.16))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(380, 40)
	var p := cam.unproject_position(pos3)
	l.position = p - Vector2(190, 0)
	capa.add_child(l)


func _titulo(t: String):
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", load("res://fuentes/ArchivoBlack-Regular.ttf"))
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	l.add_theme_constant_override("outline_size", 14)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.16))
	l.position = Vector2(40, 24)
	capa.add_child(l)


func _process(_d):
	f += 1
	if f == 2 or f == 8:
		if f == 8:
			root.get_texture().get_image().save_png("/home/claude/disenos/1_personajes_a.png")
			_limpiar()
		var grupo: Array = M2.LISTA.slice(0, 4) if f == 2 else M2.LISTA.slice(4, 8)
		_suelo(Vector2(5.2, 2.0), Color(0.3, 0.26, 0.45))
		for i in grupo.size():
			var pos := Vector3(-3.45 + i * 2.3, 0, 0)
			_personaje(grupo[i], pos, PI + 0.3 - i * 0.12, "", [0, 0, 1, 3][i] if f == 8 else [0, 0, 1, 0][i])
		cam.position = Vector3(0, 1.9, 7.4)
		cam.look_at(Vector3(0, 1.05, 0), Vector3.UP)
		cam.fov = 48
	if f == 4 or f == 10:
		_titulo("Propuesta de personajes (%d/2)" % (1 if f == 4 else 2) + ("   ★ = nuevos" if f == 10 else ""))
		var grupo: Array = M2.LISTA.slice(0, 4) if f == 4 else M2.LISTA.slice(4, 8)
		for i in grupo.size():
			var pos := Vector3(-3.45 + i * 2.3, -0.1, 0.5)
			var nuevo: bool = grupo[i] in ["rulos", "astronauta"]
			_texto(M2.DATOS[grupo[i]]["nombre"] + (" ★" if nuevo else ""), pos, 23, Color(1.0, 0.85, 0.3) if nuevo else Color.WHITE)
			var l := Label.new()
			l.text = M2.DATOS[grupo[i]]["descripcion"].replace("Nueva. ", "").replace("Nuevo. ", "")
			l.add_theme_font_size_override("font_size", 16)
			l.add_theme_constant_override("outline_size", 6)
			l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.16))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			capa.add_child(l)
			l.custom_minimum_size = Vector2(270, 0)
			l.size = Vector2(270, 80)
			l.position = cam.unproject_position(pos) + Vector2(-135, 44)
	if f == 14:
		root.get_texture().get_image().save_png("/home/claude/disenos/1_personajes_b.png")
		_limpiar()
		# 2) Caras del Dormilón y del Pato
		var ex: Array = M2.EXPRESIONES
		var nombres := {"normal": "Normal", "sueno": "Con sueño", "susto": "¡Susto!", "enfado": "Enfadado", "risa": "Jugarreta", "dormido": "Dormido"}
		for i in ex.size():
			_personaje("dormilon" if i % 2 == 0 else "pato", Vector3(-3.15 + i * 1.26, 0, 0), PI, ex[i])
		cam.position = Vector3(0, 1.55, 5.6)
		cam.look_at(Vector3(0, 1.45, 0), Vector3.UP)
		cam.fov = 40
	if f == 16:
		_titulo("Caras: cambian según lo que pasa")
		var ex: Array = M2.EXPRESIONES
		var nombres := {"normal": "Normal", "sueno": "Con sueño", "susto": "¡Susto!", "enfado": "Enfadado", "risa": "Jugarreta", "dormido": "Dormido"}
		for i in ex.size():
			_texto(nombres[ex[i]], Vector3(-3.15 + i * 1.26, 2.45, 0), 24)
	if f == 20:
		root.get_texture().get_image().save_png("/home/claude/disenos/2_caras.png")
		_limpiar()
		# 3) El Hombre del Saco nuevo, con un Dormilón asustado al lado para la escala
		_suelo(Vector2(6, 4), Color(0.2, 0.18, 0.28))
		_saco(Vector3(0.4, 0, 0), PI + 0.2, 1.1)
		_saco(Vector3(3.9, 0, -1.2), PI * 0.5 + 0.2, 1.1)
		_personaje("dormilon", Vector3(-1.9, 0, 0.6), PI - 0.45, "susto", 3)
		cam.position = Vector3(0.4, 1.1, 7.8)
		cam.look_at(Vector3(0.6, 1.75, 0), Vector3.UP)
		cam.fov = 52
		var e: Environment = raiz.get_child(0).environment
		e.background_color = Color(0.07, 0.07, 0.15)
		e.ambient_light_energy = 0.35
	if f == 22:
		_titulo("El Hombre del Saco")
	if f == 26:
		root.get_texture().get_image().save_png("/home/claude/disenos/3_hombre_del_saco.png")
		quit()
	return false
