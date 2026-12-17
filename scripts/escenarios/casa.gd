class_name Casa
extends Node3D
## La Casa: cinco zonas amuebladas (dormitorio, cuarto de los niños, pasillo,
## salón y cocina), con paredes de dos caras, puertas, ventanas, luces cálidas,
## colisiones simplificadas y juguetes sueltos con física.
##
## Plano de diseño (vista desde arriba, -Z es el norte), en metros de diseño:
##   z -10..-2 : Dormitorio (x -14..0)  | Cuarto de los niños (x 0..14)
##   z  -2.. 2 : Pasillo (x -14..14)
##   z   2..10 : Salón (x -14..2)       | Cocina (x 2..14)
## La casa real es ESCALA veces más grande. Los muebles NO crecen: cada mueble
## (o conjunto) tiene un ancla; lo que está pegado a una pared sigue pegado y lo
## del centro se reparte por el espacio nuevo. Ver mapear().

const P := Constructor.Patron
const ESCALA := 1.35
const MARGEN_PARED := 2.0
const ALTO := 3.2
const GROSOR := 0.3
const MADERA := Color(0.7, 0.48, 0.3)
const BLANCO := Color(0.97, 0.96, 0.94)

const ZONAS := {
	"dormitorio": {"rect": Rect2(-14, -10, 14, 8), "pared": Color(0.72, 0.68, 0.9), "suelo": Color(0.78, 0.56, 0.36), "patron_suelo": P.MADERA},
	"ninos": {"rect": Rect2(0, -10, 14, 8), "pared": Color(0.98, 0.88, 0.6), "suelo": Color(0.55, 0.75, 0.95), "patron_suelo": P.MOQUETA},
	"pasillo": {"rect": Rect2(-14, -2, 28, 4), "pared": Color(0.66, 0.88, 0.78), "suelo": Color(0.72, 0.52, 0.34), "patron_suelo": P.MADERA},
	"salon": {"rect": Rect2(-14, 2, 16, 8), "pared": Color(0.98, 0.76, 0.66), "suelo": Color(0.8, 0.6, 0.4), "patron_suelo": P.MADERA},
	"cocina": {"rect": Rect2(2, 2, 12, 8), "pared": Color(0.7, 0.88, 0.96), "suelo": Color(0.45, 0.62, 0.85), "patron_suelo": P.AZULEJOS},
}
const FACHADA := Color(0.55, 0.58, 0.75)

## Puntos donde pueden aparecer los 10 jugadores (en metros de diseño; usa apariciones()).
const APARICIONES_DISENO := [
	Vector3(-9, 0.1, 0), Vector3(-2, 0.1, 0), Vector3(5, 0.1, 0), Vector3(11, 0.1, -0.5),
	Vector3(-5, 0.1, -5), Vector3(7, 0.1, -6), Vector3(-10, 0.1, 5.5), Vector3(-3, 0.1, 5),
	Vector3(10, 0.1, 6.5), Vector3(4.5, 0.1, 8),
]

var _c: Dictionary = {}          # zona -> Constructor de muebles y paredes
var _suelo := Constructor.new()  # suelos (sin contorno)
var _cuerpo: StaticBody3D
var _hay_ancla := false
var _luz_zona := {}
var apagadas := {}
var _puertas_dormitorio: Array[Node3D] = []
## Escondites: {"nombre", "oculto" (donde se queda), "entrada" (donde se entra), "ocupante"}
var escondites: Array[Dictionary] = []
var _ancla_vieja := Vector3.ZERO
var _ancla_nueva := Vector3.ZERO


func _ready() -> void:
	add_to_group("casa")
	for z in ZONAS:
		_c[z] = Constructor.new()
	_cuerpo = StaticBody3D.new()
	_cuerpo.collision_layer = Estilo.CAPA_MUNDO
	_cuerpo.collision_mask = 0
	add_child(_cuerpo)

	_suelos()
	_paredes()
	_dormitorio()
	_ninos()
	_pasillo()
	_salon()
	_cocina()
	_extras()
	_luces()

	for z in _c:
		var mi := MeshInstance3D.new()
		mi.mesh = (_c[z] as Constructor).malla()
		mi.name = "Malla_" + z
		add_child(mi)
	var suelo_mi := MeshInstance3D.new()
	suelo_mi.mesh = _suelo.malla()
	suelo_mi.mesh.surface_set_material(0, Estilo.material_toon_sin_contorno())
	suelo_mi.name = "Suelos"
	add_child(suelo_mi)
	_navegacion()


## Malla de navegación para el Hombre del Saco y los bots (se hornea al cargar, unos ms).
func _navegacion() -> void:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = Estilo.CAPA_MUNDO
	nm.agent_radius = 0.45
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.3
	nm.cell_size = 0.15
	nm.cell_height = 0.1
	var fuente := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, fuente, self)
	NavigationServer3D.bake_from_source_geometry_data(nm, fuente)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nm
	add_child(region)


# ---------------------------------------------------------------- partida

func _escondite(nombre: String, oculto: Vector3, entrada: Vector3) -> void:
	escondites.append({"nombre": nombre, "oculto": _p(oculto), "entrada": _p(entrada), "ocupante": null})


## El escondite libre más cercano (o vacío si no hay ninguno a mano).
func escondite_cercano(punto: Vector3, radio := 1.6) -> Dictionary:
	var mejor := {}
	var mejor_d := radio
	for e in escondites:
		if e["ocupante"] != null and is_instance_valid(e["ocupante"]):
			continue
		var d := Vector2(punto.x - e["entrada"].x, punto.z - e["entrada"].z).length()
		if d < mejor_d:
			mejor_d = d
			mejor = e
	return mejor


## Reparte trampas por el suelo para la partida.
func poner_trampas(bloques := 6, platanos := 3, trampolines := 3) -> void:
	for t in get_tree().get_nodes_in_group("trampas"):
		t.queue_free()
	var lista := []
	for k in bloques:
		lista.append("bloques")
	for k in platanos:
		lista.append("platano")
	for k in trampolines:
		lista.append("trampolin")
	var puestos: Array[Vector3] = []
	for tipo in lista:
		for intento in 12:
			var p := punto_aleatorio(false)
			var libre := true
			for q in puestos:
				if q.distance_to(p) < 2.5:
					libre = false
			for e in escondites:
				if e["entrada"].distance_to(p) < 1.8:
					libre = false
			if libre:
				puestos.append(p)
				add_child(Trampa.crear(tipo, p))
				break


## Punto al azar por la casa (opcionalmente solo en habitaciones con luz).
func punto_aleatorio(solo_encendidas := true) -> Vector3:
	var zonas := []
	for z in ZONAS:
		if not (solo_encendidas and apagadas.has(z)):
			zonas.append(z)
	if zonas.is_empty():
		zonas = ["dormitorio"]
	var r := _rect_real(zonas.pick_random()).grow(-1.5)
	var p := Vector3(randf_range(r.position.x, r.end.x), 0.0, randf_range(r.position.y, r.end.y))
	var mapa := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(mapa) > 0:
		p = NavigationServer3D.map_get_closest_point(mapa, p)
	return p


func zona_apagada(p: Vector3) -> bool:
	return apagadas.has(zona_de(p))


## Apaga una habitación: la luz parpadea y se va; el techo de sombra tapa la luna.
func apagar(zona: String, aviso := 3.0) -> void:
	if apagadas.has(zona):
		return
	apagadas[zona] = true
	Sonido.efecto("apagon")
	var luz: OmniLight3D = _luz_zona.get(zona)
	if luz:
		var t := create_tween()
		for k in int(aviso / 0.3):
			t.tween_property(luz, "light_energy", 0.2, 0.12)
			t.tween_property(luz, "light_energy", 1.3, 0.18)
		t.tween_property(luz, "light_energy", 0.0, 0.25)
	var techo := MeshInstance3D.new()
	var caja := BoxMesh.new()
	var r := _rect_real(zona)
	caja.size = Vector3(r.size.x + 0.6, 0.1, r.size.y + 0.6)
	techo.mesh = caja
	techo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	techo.position = Vector3(r.get_center().x, ALTO + 0.4, r.get_center().y)
	techo.name = "Oscuridad_" + zona
	techo.visible = false
	add_child(techo)
	get_tree().create_timer(aviso).timeout.connect(func(): techo.visible = true)


## Todas las luces fuera unos segundos (evento); las habitaciones ya apagadas siguen apagadas.
func apagon_total(segundos: float) -> void:
	Sonido.efecto("apagon")
	var luces_casa := []
	for z in _luz_zona:
		if not apagadas.has(z):
			luces_casa.append(_luz_zona[z])
			(_luz_zona[z] as OmniLight3D).light_energy = 0.05
	var luna := get_node_or_null("Luna") as DirectionalLight3D
	var energia_luna := luna.light_energy if luna else 0.0
	if luna:
		luna.light_energy = 0.25
	var antes := apagadas.duplicate()
	for z in ZONAS:
		apagadas[z] = true
	await get_tree().create_timer(segundos).timeout
	for l in luces_casa:
		l.light_energy = 1.3
	apagadas = antes
	if luna:
		luna.light_energy = energia_luna


## Vuelve a encender toda la casa (nueva partida).
func encender_todo() -> void:
	for z in apagadas.keys():
		var luz: OmniLight3D = _luz_zona.get(z)
		if luz:
			luz.light_energy = 1.3
		var techo := get_node_or_null("Oscuridad_" + z)
		if techo:
			techo.queue_free()
	apagadas.clear()


## Para la final: cierra las puertas del dormitorio.
func cerrar_dormitorio() -> void:
	for datos in [[true, -2.0, -7.0], [false, 0.0, -4.6]]:
		var eje_x: bool = datos[0]
		var punto := Vector3(datos[2], 0, datos[1]) if eje_x else Vector3(datos[1], 0, datos[2])
		var real := mapear(punto)
		var centro := Vector3(real.x, 1.1, datos[1] * ESCALA) if eje_x else Vector3(datos[1] * ESCALA, 1.1, real.z)
		var puerta := StaticBody3D.new()
		puerta.collision_layer = Estilo.CAPA_MUNDO
		var forma := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(2.5, 2.3, 0.2) if eje_x else Vector3(0.2, 2.3, 2.5)
		forma.shape = bx
		puerta.add_child(forma)
		var c := Constructor.new()
		c.caja(Vector3.ZERO, bx.size, Color(0.72, 0.48, 0.3), P.LISO, 0.04)
		var tablero := Vector3(1.9, 0.75, 0.04) if eje_x else Vector3(0.04, 0.75, 1.9)
		for dy in [-0.5, 0.45]:
			c.caja(Vector3(0, dy, 0), tablero + (Vector3(0, 0, 0.2) if eje_x else Vector3(0.2, 0, 0)), Color(0.62, 0.4, 0.25), P.LISO, 0.03)
		c.esfera(Vector3(0.8, 0.0, 0.14) if eje_x else Vector3(0.14, 0.0, 0.8), 0.06, Color(0.95, 0.8, 0.4))
		var mi := MeshInstance3D.new()
		mi.mesh = c.malla()
		puerta.add_child(mi)
		puerta.position = centro
		add_child(puerta)
		_puertas_dormitorio.append(puerta)


func abrir_dormitorio() -> void:
	for p in _puertas_dormitorio:
		p.queue_free()
	_puertas_dormitorio.clear()


## Delante del armario del dormitorio (por aquí aparece el Hombre del Saco en la final).
func punto_armario() -> Vector3:
	return mapear(Vector3(-13.85, 0, -4.0)) + Vector3(1.4, 0, 0)


func centro_dormitorio() -> Vector3:
	return mapear(Vector3(-6.0, 0, -5.0))


# ---------------------------------------------------------------- escala

static func _rect_real(z: String) -> Rect2:
	var r: Rect2 = ZONAS[z]["rect"]
	return Rect2(r.position * ESCALA, r.size * ESCALA)


## Pasa un punto del plano de diseño a la casa real: lo pegado a una pared
## sigue a la misma distancia de esa pared; lo del centro se reparte.
static func mapear(p: Vector3) -> Vector3:
	var zona := _zona_diseno(p)
	if zona == "":
		return Vector3(p.x * ESCALA, p.y, p.z * ESCALA)
	var r: Rect2 = ZONAS[zona]["rect"]
	return Vector3(_eje(p.x, r.position.x, r.end.x), p.y, _eje(p.z, r.position.y, r.end.y))


static func _eje(v: float, a: float, b: float) -> float:
	var m := minf(MARGEN_PARED, (b - a) * 0.3)
	var na := a * ESCALA
	var nb := b * ESCALA
	if v - a <= m:
		return na + (v - a)
	if b - v <= m:
		return nb - (b - v)
	return lerpf(na + m, nb - m, (v - (a + m)) / ((b - m) - (a + m)))


static func _zona_diseno(p: Vector3) -> String:
	for z in ZONAS:
		if (ZONAS[z]["rect"] as Rect2).has_point(Vector2(p.x, p.z)):
			return z
	return ""


static func apariciones() -> Array:
	var lista := []
	for a in APARICIONES_DISENO:
		lista.append(mapear(a))
	return lista


## Las posiciones siguientes se mueven junto con el ancla (para muebles de varias piezas).
func _ancla(a: Vector3) -> void:
	_hay_ancla = true
	_ancla_vieja = a
	_ancla_nueva = mapear(a)


func _sin_ancla() -> void:
	_hay_ancla = false


## Punto de diseño -> punto real (con el ancla actual si la hay).
func _p(v: Vector3) -> Vector3:
	if _hay_ancla:
		return v - _ancla_vieja + _ancla_nueva
	return mapear(v)


# ---------------------------------------------------------------- utilidades

func zona_de(p: Vector3) -> String:
	for z in ZONAS:
		if _rect_real(z).has_point(Vector2(p.x, p.z)):
			return z
	return ""


func _colision(centro: Vector3, tam: Vector3, giro_y := 0.0) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position = _p(centro)
	forma.rotation.y = giro_y
	_cuerpo.add_child(forma)


func _colision_real(centro: Vector3, tam: Vector3) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position = centro
	_cuerpo.add_child(forma)


## Caja decorativa con colisión opcional.
func _caja(zona: String, centro: Vector3, tam: Vector3, color: Color, patron := P.LISO, radio := 0.04, giro_y := 0.0, solida := true) -> void:
	(_c[zona] as Constructor).caja(_p(centro), tam, color, patron, radio, Vector3(0, giro_y, 0))
	if solida:
		_colision(centro, tam, giro_y)


func _objeto(id: String, pos: Vector3, rot := Vector3.ZERO, escala := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ModelosObjetos.malla(id)
	mi.position = _p(pos)
	mi.rotation = rot
	mi.scale = Vector3.ONE * escala
	add_child(mi)
	return mi


## Juguete o cojín suelto que sale volando con los golpes.
func _suelto(id: String, pos: Vector3, tam: Vector3, centro_forma: Vector3, masa := 0.8, giro_y := 0.0) -> RigidBody3D:
	var cuerpo := RigidBody3D.new()
	cuerpo.collision_layer = Estilo.CAPA_OBJETOS
	cuerpo.collision_mask = Estilo.CAPA_MUNDO | Estilo.CAPA_PERSONAJES | Estilo.CAPA_OBJETOS
	cuerpo.mass = masa
	cuerpo.position = _p(pos)
	cuerpo.rotation.y = giro_y
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	forma.position = centro_forma
	cuerpo.add_child(forma)
	var mi := MeshInstance3D.new()
	mi.mesh = ModelosObjetos.malla(id)
	cuerpo.add_child(mi)
	add_child(cuerpo)
	# Si un sonámbulo lo lanza y le da a alguien despierto, a ese le entra sueño
	cuerpo.contact_monitor = true
	cuerpo.max_contacts_reported = 2
	cuerpo.body_entered.connect(_al_chocar_objeto.bind(cuerpo))
	return cuerpo


func _al_chocar_objeto(otro: Node, cuerpo: RigidBody3D) -> void:
	if not (otro is Personaje) or not cuerpo.has_meta("lanzado_por"):
		return
	if Time.get_ticks_msec() - int(cuerpo.get_meta("lanzado_en")) > 3000:
		return
	if cuerpo.linear_velocity.length() < 2.0 or cuerpo.get_meta("lanzado_por") == otro:
		return
	cuerpo.remove_meta("lanzado_por")
	(otro as Personaje).recibir_sueno(5.0)
	Estilo.onomatopeya(self, cuerpo.global_position + Vector3(0, 0.6, 0), "¡TOC!")


# ---------------------------------------------------------------- estructura

func _suelos() -> void:
	for z in ZONAS:
		var r := _rect_real(z)
		var centro := Vector3(r.get_center().x, -0.15, r.get_center().y)
		_suelo.caja(centro, Vector3(r.size.x, 0.3, r.size.y), ZONAS[z]["suelo"], ZONAS[z]["patron_suelo"], 0.01)
	var suelo := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(28.6 * ESCALA, 0.3, 20.6 * ESCALA)
	suelo.shape = caja
	suelo.position = Vector3(0, -0.15, 0)
	_cuerpo.add_child(suelo)
	# Césped de fuera, para que no flote en el vacío
	_suelo.caja(Vector3(0, -0.35, 0), Vector3(90, 0.3, 70), Color(0.28, 0.45, 0.35), P.LISO, 0.01)


func _color_lado(p: Vector3) -> Color:
	var z := zona_de(p)
	return ZONAS[z]["pared"] if z != "" else FACHADA


## Pared recta con huecos para puertas. Cada lado lleva el color de su habitación.
## eje_x = true: la pared va a lo largo de X en z = fijo; si no, a lo largo de Z en x = fijo.
func _pared(eje_x: bool, fijo_d: float, desde_d: float, hasta_d: float, puertas_d: Array = []) -> void:
	# Pasar de metros de diseño a metros reales (las puertas mantienen su ancho)
	var fijo := fijo_d * ESCALA
	var desde := desde_d * ESCALA
	var hasta := hasta_d * ESCALA
	var puertas := []
	for pd in puertas_d:
		var punto := Vector3(pd[0], 0, fijo_d) if eje_x else Vector3(fijo_d, 0, pd[0])
		var real := mapear(punto)
		puertas.append([real.x if eje_x else real.z, pd[1]])
	var tramos := []
	var inicio := desde
	var ordenadas := puertas.duplicate()
	ordenadas.sort_custom(func(a, b): return a[0] < b[0])
	for p in ordenadas:
		tramos.append([inicio, p[0] - p[1] * 0.5])
		inicio = p[0] + p[1] * 0.5
	tramos.append([inicio, hasta])

	for lado: float in [-1.0, 1.0]:
		var muestra := Vector3(0, 1, 0)
		var normal := Vector3(0, 0, lado) if eje_x else Vector3(lado, 0, 0)
		for t in tramos:
			var a: float = t[0]
			var b: float = t[1]
			if b - a < 0.05:
				continue
			var medio := (a + b) * 0.5
			var pos := Vector3(medio, ALTO * 0.5, fijo) if eje_x else Vector3(fijo, ALTO * 0.5, medio)
			pos += normal * GROSOR * 0.25
			var tam := Vector3(b - a, ALTO, GROSOR * 0.5) if eje_x else Vector3(GROSOR * 0.5, ALTO, b - a)
			muestra = pos + normal * 0.5
			var zona := zona_de(muestra)
			var destino := zona if zona != "" else _zona_cercana(pos)
			var color := _color_lado(muestra)
			(_c[destino] as Constructor).caja(pos, tam, color, P.PAPEL if zona != "" else P.LISO, 0.015)
			if zona != "":
				# Rodapié blanco
				var r_pos := pos + normal * (GROSOR * 0.25 + 0.02)
				r_pos.y = 0.08
				var r_tam := Vector3(b - a, 0.16, 0.04) if eje_x else Vector3(0.04, 0.16, b - a)
				(_c[destino] as Constructor).caja(r_pos, r_tam, BLANCO, P.LISO, 0.01)
		# Dinteles encima de las puertas y marcos blancos
		for p in puertas:
			var c: float = p[0]
			var w: float = p[1]
			var pos := Vector3(c, 2.7, fijo) if eje_x else Vector3(fijo, 2.7, c)
			pos += normal * GROSOR * 0.25
			var tam := Vector3(w, 1.0, GROSOR * 0.5) if eje_x else Vector3(GROSOR * 0.5, 1.0, w)
			var m := pos + normal * 0.5
			var zona := zona_de(m)
			var destino := zona if zona != "" else _zona_cercana(pos)
			(_c[destino] as Constructor).caja(pos, tam, _color_lado(m), P.PAPEL, 0.015)
			if zona != "":
				for extremo: float in [-1.0, 1.0]:
					var mp := Vector3(c + extremo * (w * 0.5 + 0.05), 1.1, fijo) if eje_x else Vector3(fijo, 1.1, c + extremo * (w * 0.5 + 0.05))
					mp += normal * (GROSOR * 0.5)
					(_c[destino] as Constructor).caja(mp, Vector3(0.12, 2.2, 0.06) if eje_x else Vector3(0.06, 2.2, 0.12), BLANCO, P.LISO, 0.02)
				var mt := pos + normal * (GROSOR * 0.25)
				mt.y = 2.22
				(_c[destino] as Constructor).caja(mt, Vector3(w + 0.3, 0.12, 0.06) if eje_x else Vector3(0.06, 0.12, w + 0.3), BLANCO, P.LISO, 0.02)

	# Colisión de la pared entera (sin las puertas) y de los dinteles
	for t in tramos:
		var a: float = t[0]
		var b: float = t[1]
		if b - a < 0.05:
			continue
		var medio := (a + b) * 0.5
		_colision_real(Vector3(medio, ALTO * 0.5, fijo) if eje_x else Vector3(fijo, ALTO * 0.5, medio),
			Vector3(b - a, ALTO, GROSOR) if eje_x else Vector3(GROSOR, ALTO, b - a))
	for p in puertas:
		_colision_real(Vector3(p[0], 2.7, fijo) if eje_x else Vector3(fijo, 2.7, p[0]),
			Vector3(p[1], 1.0, GROSOR) if eje_x else Vector3(GROSOR, 1.0, p[1]))
	# Remate superior oscuro, como el corte de una casa de muñecas
	var largo := hasta - desde
	var medio_total := (desde + hasta) * 0.5
	var zona_r := _zona_cercana(Vector3(medio_total, 0, fijo) if eje_x else Vector3(fijo, 0, medio_total))
	(_c[zona_r] as Constructor).caja(Vector3(medio_total, ALTO + 0.03, fijo) if eje_x else Vector3(fijo, ALTO + 0.03, medio_total),
		Vector3(largo + GROSOR, 0.06, GROSOR + 0.02) if eje_x else Vector3(GROSOR + 0.02, 0.06, largo + GROSOR),
		Color(0.32, 0.28, 0.42), P.LISO, 0.01)


func _zona_cercana(p: Vector3) -> String:
	var mejor := "pasillo"
	var mejor_d := INF
	for z in ZONAS:
		var r := _rect_real(z)
		var d := r.get_center().distance_to(Vector2(p.x, p.z))
		if d < mejor_d:
			mejor_d = d
			mejor = z
	return mejor


func _ventana(zona: String, centro: Vector3, hacia_dentro: Vector3, ancho := 2.0) -> void:
	var c: Constructor = _c[zona]
	var lateral := hacia_dentro.cross(Vector3.UP).normalized()
	var base := mapear(centro) + hacia_dentro * (GROSOR * 0.5 + 0.02)
	var tam_vidrio := Vector3(absf(lateral.x) * ancho + absf(hacia_dentro.x) * 0.04, 1.4, absf(lateral.z) * ancho + absf(hacia_dentro.z) * 0.04)
	c.caja(base + Vector3(0, 1.85, 0), tam_vidrio, Color(0.16, 0.2, 0.42), P.LISO, 0.01)
	# Luna y estrellas pintadas en el cristal
	c.esfera(base + Vector3(0, 2.15, 0) + lateral * (ancho * 0.25) + hacia_dentro * 0.02, 0.17, Color(1.0, 0.93, 0.6), P.LISO, 12)
	for k in 4:
		c.esfera(base + Vector3(0, 1.5 + (k % 2) * 0.45, 0) + lateral * (-ancho * 0.35 + k * 0.2) + hacia_dentro * 0.02, 0.03, Color(1, 1, 0.85), P.LISO, 6)
	# Marco y cruz
	var marco := BLANCO
	for dy: float in [1.15, 2.55]:
		c.caja(base + Vector3(0, dy, 0) + hacia_dentro * 0.03, Vector3(absf(lateral.x) * (ancho + 0.2) + absf(hacia_dentro.x) * 0.08, 0.1, absf(lateral.z) * (ancho + 0.2) + absf(hacia_dentro.z) * 0.08), marco, P.LISO, 0.02)
	for lx: float in [-0.5, 0.0, 0.5]:
		c.caja(base + Vector3(0, 1.85, 0) + lateral * (ancho * lx) + hacia_dentro * 0.03, Vector3(absf(lateral.x) * 0.08 + absf(hacia_dentro.x) * 0.06, 1.4, absf(lateral.z) * 0.08 + absf(hacia_dentro.z) * 0.06), marco, P.LISO, 0.02)
	c.caja(base + Vector3(0, 1.85, 0) + hacia_dentro * 0.03, Vector3(absf(lateral.x) * ancho + absf(hacia_dentro.x) * 0.05, 0.06, absf(lateral.z) * ancho + absf(hacia_dentro.z) * 0.05), marco, P.LISO, 0.015)
	# Cortinas recogidas
	var cortina: Color = (ZONAS[zona]["pared"] as Color).darkened(0.35)
	for lado: float in [-1.0, 1.0]:
		var pc := base + Vector3(0, 1.75, 0) + lateral * lado * (ancho * 0.5 + 0.22) + hacia_dentro * 0.12
		c.capsula(pc, 1.9, 0.16, 0.12, cortina, P.RAYAS, 12)
		c.toro(pc + Vector3(0, -0.2, 0), 0.15, 0.025, Color(0.95, 0.8, 0.4), P.LISO, 14, 6)
	c.cilindro(base + Vector3(0, 2.75, 0) + hacia_dentro * 0.12, 0.03, ancho + 1.0, Color(0.55, 0.4, 0.3), P.LISO, 0.01, 8,
		Vector3(0, 0, PI * 0.5) if absf(lateral.x) > 0.5 else Vector3(PI * 0.5, 0, 0))


func _paredes() -> void:
	# Exteriores
	_pared(true, -10.0, -14.15, 14.15)
	_pared(true, 10.0, -14.15, 14.15)
	_pared(false, -14.0, -10.0, 10.0)
	_pared(false, 14.0, -10.0, 10.0)
	# Interiores con puertas [centro, ancho]
	_pared(true, -2.0, -14.0, 14.0, [[-7.0, 2.4], [7.0, 2.4]])
	_pared(true, 2.0, -14.0, 14.0, [[-6.0, 3.4], [8.0, 2.4]])
	_pared(false, 0.0, -10.0, -2.0, [[-4.6, 2.0]])
	_pared(false, 2.0, 2.0, 10.0, [[6.0, 2.4]])
	# Ventanas
	_ventana("dormitorio", Vector3(-4.0, 0, -10.0), Vector3(0, 0, 1))
	_ventana("ninos", Vector3(9.0, 0, -10.0), Vector3(0, 0, 1))
	_ventana("salon", Vector3(-14.0, 0, 6.0), Vector3(1, 0, 0), 2.4)
	_ventana("salon", Vector3(-3.5, 0, 10.0), Vector3(0, 0, -1))
	_ventana("cocina", Vector3(14.0, 0, 6.5), Vector3(-1, 0, 0))
	_ventana("dormitorio", Vector3(-14.0, 0, -7.0), Vector3(1, 0, 0), 1.6)


# ---------------------------------------------------------------- muebles comunes

func _silla(zona: String, pos: Vector3, giro: float, color: Color) -> void:
	var c: Constructor = _c[zona]
	c.empujar(Constructor.en(_p(pos), Vector3(0, giro, 0)))
	c.caja(Vector3(0, 0.48, 0), Vector3(0.5, 0.08, 0.5), color, P.LISO, 0.03)
	c.caja(Vector3(0, 0.85, 0.22), Vector3(0.5, 0.6, 0.07), color, P.LISO, 0.03)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			c.cilindro(Vector3(x, 0.22, z), 0.03, 0.44, color.darkened(0.15), P.LISO, 0.01, 8)
	c.sacar()
	_colision(pos + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5), giro)


func _lampara_mesa(zona: String, pos: Vector3, color: Color) -> void:
	var c: Constructor = _c[zona]
	c.cilindro(_p(pos) + Vector3(0, 0.04, 0), 0.12, 0.08, Color(0.85, 0.75, 0.55), P.LISO, 0.02, 14)
	c.cilindro(_p(pos) + Vector3(0, 0.25, 0), 0.025, 0.4, Color(0.85, 0.75, 0.55), P.LISO, 0.01, 8)
	c.empujar(Constructor.en(_p(pos)))
	c.torno(PackedVector2Array([Vector2(0.0, 0.4), Vector2(0.23, 0.4), Vector2(0.24, 0.42), Vector2(0.15, 0.68), Vector2(0.0, 0.68)]), color, P.LISO, 16)
	c.sacar()


func _maceta(zona: String, pos: Vector3, escala := 1.0) -> void:
	var c: Constructor = _c[zona]
	c.empujar(Constructor.en(_p(pos), Vector3.ZERO, Vector3.ONE * escala))
	c.torno(PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.27, 0.45), Vector2(0.29, 0.47), Vector2(0, 0.47)]), Color(0.85, 0.5, 0.35), P.LISO, 14)
	var verde := Color(0.35, 0.68, 0.4)
	for k in 7:
		var a := TAU * k / 7.0
		c.elipsoide(Vector3(cos(a) * 0.15, 0.85 + (k % 3) * 0.08, sin(a) * 0.15), Vector3(0.12, 0.38, 0.06), verde.lightened((k % 2) * 0.12), P.LISO, 10, Vector3(sin(a) * 0.5, -a, cos(a) * 0.5))
	c.sacar()
	_colision(pos + Vector3(0, 0.45 * escala, 0), Vector3(0.55, 0.9, 0.55) * escala)


func _cuadro(zona: String, pos: Vector3, hacia_dentro: Vector3, ancho: float, alto: float, color: Color) -> void:
	var c: Constructor = _c[zona]
	var lateral := hacia_dentro.cross(Vector3.UP).normalized()
	var base := _p(pos) + hacia_dentro * (GROSOR * 0.5 + 0.03)
	var tam := Vector3(absf(lateral.x) * ancho + absf(hacia_dentro.x) * 0.05, alto, absf(lateral.z) * ancho + absf(hacia_dentro.z) * 0.05)
	c.caja(base, tam, Color(0.95, 0.78, 0.4), P.LISO, 0.02)
	c.caja(base + hacia_dentro * 0.02, tam * Vector3(0.82, 0.78, 0.82) + hacia_dentro.abs() * 0.01, color, P.LISO, 0.01)
	c.esfera(base + hacia_dentro * 0.04 + Vector3(0, alto * 0.1, 0), alto * 0.17, color.lightened(0.45), P.LISO, 10)


func _alfombra(zona: String, centro_d: Vector3, tam_d: Vector2, color: Color, redonda := false) -> void:
	var c: Constructor = _c[zona]
	var centro := _p(centro_d)
	var tam := tam_d * 1.3
	if redonda:
		c.cilindro(centro + Vector3(0, 0.015, 0), tam.x * 0.5, 0.03, color, P.MOQUETA, 0.012, 32)
		c.toro(centro + Vector3(0, 0.03, 0), tam.x * 0.5 - 0.12, 0.03, color.lightened(0.3), P.LISO, 32, 6)
	else:
		c.caja(centro + Vector3(0, 0.015, 0), Vector3(tam.x, 0.03, tam.y), color, P.MOQUETA, 0.012)
		c.caja(centro + Vector3(0, 0.02, 0), Vector3(tam.x - 0.3, 0.03, tam.y - 0.3), color.lightened(0.2), P.LISO, 0.012)
		c.caja(centro + Vector3(0, 0.025, 0), Vector3(tam.x - 0.5, 0.03, tam.y - 0.5), color, P.MOQUETA, 0.012)


# ---------------------------------------------------------------- habitaciones

func _dormitorio() -> void:
	_sin_ancla()
	var z := "dormitorio"
	var c: Constructor = _c[z]
	_alfombra(z, Vector3(-7.5, 0, -4.8), Vector2(5.0, 5.0), Color(0.62, 0.5, 0.85), true)
	# Cama de matrimonio con colcha de estrellas
	var cama := Vector3(-9.5, 0, -7.6)
	_ancla(Vector3(-9.5, 0, -9.7))
	_caja(z, cama + Vector3(0, 0.3, 0), Vector3(3.3, 0.6, 4.1), MADERA, P.LISO, 0.08)
	c.caja(_p(cama + Vector3(0, 0.72, 0.1)), Vector3(3.1, 0.3, 3.8), BLANCO, P.LISO, 0.12)
	c.caja(_p(cama + Vector3(0, 0.82, 0.55)), Vector3(3.2, 0.22, 2.9), Color(0.5, 0.36, 0.78), P.CUADROS, 0.1)
	c.cilindro(_p(cama + Vector3(0, 0.92, -0.9)), 0.18, 3.15, Color(0.45, 0.32, 0.72), P.LISO, 0.08, 16, Vector3(0, 0, PI * 0.5))
	for x: float in [-0.8, 0.8]:
		c.caja(_p(cama + Vector3(x, 1.02, -1.55)), Vector3(1.2, 0.28, 0.65), BLANCO, P.RAYAS, 0.12)
	for e: Vector3 in [Vector3(-0.9, 0.94, 0.2), Vector3(0.7, 0.94, 1.1), Vector3(-0.2, 0.94, 1.6), Vector3(1.0, 0.94, 0.0)]:
		c.cilindro(_p(cama + e), 0.12, 0.02, Color(1.0, 0.88, 0.35), P.LISO, 0.005, 5)
	_colision(cama + Vector3(0, 0.75, 0), Vector3(3.2, 0.3, 4.0))
	_escondite("debajo de la cama", cama + Vector3(0, 0.05, 0), cama + Vector3(2.25, 0, 0.6))
	# Cabecero
	_caja(z, cama + Vector3(0, 1.2, -2.05), Vector3(3.5, 2.0, 0.2), MADERA.darkened(0.1), P.LISO, 0.1)
	c.caja(_p(cama + Vector3(0, 1.4, -1.94)), Vector3(2.8, 1.2, 0.06), Color(0.6, 0.45, 0.8), P.LUNARES, 0.05)
	_objeto("osito", cama + Vector3(1.0, 0.9, -1.0), Vector3(0, 0.4, 0), 1.3)
	# Mesillas con lámparas
	for x: float in [-11.75, -7.25]:
		_caja(z, Vector3(x, 0.4, -9.35), Vector3(0.9, 0.8, 0.8), MADERA, P.LISO, 0.06)
		c.caja(_p(Vector3(x, 0.42, -8.94)), Vector3(0.7, 0.25, 0.03), MADERA.lightened(0.15), P.LISO, 0.02)
		c.esfera(_p(Vector3(x, 0.42, -8.91)), 0.04, Color(0.95, 0.8, 0.4), P.LISO, 8)
		_lampara_mesa(z, Vector3(x, 0.8, -9.35), Color(1.0, 0.85, 0.55))
	_objeto("despertador", Vector3(-7.0, 0.92, -9.1), Vector3(0, 0.3, 0), 0.9)
	# Armario
	_ancla(Vector3(-13.85, 0, -4.0))
	_escondite("en el armario", Vector3(-13.2, 0.1, -4.0), Vector3(-12.0, 0, -4.0))
	_caja(z, Vector3(-13.2, 1.3, -4.0), Vector3(1.2, 2.6, 2.6), MADERA.lightened(0.05), P.LISO, 0.06)
	c.caja(_p(Vector3(-12.58, 1.3, -4.0)), Vector3(0.04, 2.3, 0.04), MADERA.darkened(0.3), P.LISO, 0.01)
	for dz: float in [-0.15, 0.15]:
		c.esfera(_p(Vector3(-12.55, 1.3, -4.0 + dz)), 0.05, Color(0.95, 0.8, 0.4), P.LISO, 8)
	c.caja(_p(Vector3(-13.2, 2.65, -4.0)), Vector3(1.3, 0.1, 2.7), MADERA.darkened(0.1), P.LISO, 0.03)
	# Cómoda con espejo
	_ancla(Vector3(-2.0, 0, -9.9))
	_caja(z, Vector3(-2.0, 0.55, -9.45), Vector3(2.2, 1.1, 0.8), Color(0.92, 0.88, 0.95), P.LISO, 0.05)
	for k in 3:
		c.caja(_p(Vector3(-2.0, 0.25 + k * 0.33, -9.04)), Vector3(2.0, 0.27, 0.03), Color(0.85, 0.8, 0.92), P.LISO, 0.02)
		c.esfera(_p(Vector3(-2.0, 0.25 + k * 0.33, -9.0)), 0.04, Color(0.95, 0.8, 0.4), P.LISO, 8)
	c.caja(_p(Vector3(-2.0, 1.75, -9.7)), Vector3(1.3, 1.1, 0.06), Color(0.75, 0.88, 0.98), P.LISO, 0.03)
	c.toro(_p(Vector3(-2.0, 1.75, -9.66)), 0.62, 0.04, Color(0.95, 0.8, 0.4), P.LISO, 24, 6, Vector3(PI * 0.5, 0, 0))
	_objeto("caja_musica", Vector3(-1.2, 1.1, -9.4), Vector3(0, 0.3, 0))
	_sin_ancla()
	_objeto("caja_juguetes", Vector3(-1.4, 0, -3.3), Vector3(0, -0.2, 0))
	_escondite("en la caja de juguetes", Vector3(-1.4, 0.1, -3.3), Vector3(-1.4, 0, -2.3))
	_colision(Vector3(-1.4, 0.33, -3.3), Vector3(1.16, 0.66, 0.76), -0.2)
	_maceta(z, Vector3(-0.8, 0, -7.0))
	_cuadro(z, Vector3(-5.0, 1.9, -2.0), Vector3(0, 0, -1), 1.0, 0.8, Color(0.5, 0.7, 0.95))
	_suelto("cojin", Vector3(-2.6, 0.4, -7.2), Vector3(0.58, 0.58, 0.2), Vector3(0, 0.3, 0), 0.5, 0.6)
	_suelto("pelota", Vector3(-3.0, 0.3, -3.2), Vector3(0.34, 0.34, 0.34), Vector3(0, 0.18, 0), 0.4)


func _ninos() -> void:
	_sin_ancla()
	var z := "ninos"
	var c: Constructor = _c[z]
	_alfombra(z, Vector3(6.5, 0, -6.0), Vector2(4.5, 3.5), Color(0.98, 0.7, 0.4))
	# Literas contra la pared este
	var l := Vector3(12.55, 0, -7.6)
	_ancla(Vector3(13.4, 0, -7.6))
	var poste := Color(0.95, 0.55, 0.45)
	for dx: float in [-0.75, 0.75]:
		for dz: float in [-1.9, 1.9]:
			c.cilindro(_p(l + Vector3(dx, 1.25, dz)), 0.07, 2.5, poste, P.LISO, 0.02, 10)
	for nivel: float in [0.45, 1.75]:
		c.caja(_p(l + Vector3(0, nivel, 0)), Vector3(1.6, 0.2, 3.9), poste.darkened(0.1), P.LISO, 0.05)
		c.caja(_p(l + Vector3(0, nivel + 0.2, 0.1)), Vector3(1.45, 0.22, 3.6), BLANCO, P.LISO, 0.08)
		c.caja(_p(l + Vector3(0, nivel + 0.28, 0.45)), Vector3(1.5, 0.16, 2.8), [Color(0.4, 0.65, 1.0), Color(0.45, 0.82, 0.5)][int(nivel > 1.0)], P.CUADROS, 0.07)
		c.caja(_p(l + Vector3(0, nivel + 0.36, -1.45)), Vector3(1.0, 0.2, 0.55), BLANCO, P.RAYAS, 0.08)
		_colision(l + Vector3(0, nivel + 0.15, 0), Vector3(1.6, 0.5, 3.9))
	c.caja(_p(l + Vector3(0.75, 2.15, 0.6)), Vector3(0.06, 0.25, 2.4), poste, P.LISO, 0.02)
	# Escalera
	for k in 5:
		c.cilindro(_p(l + Vector3(-0.85, 0.35 + k * 0.35, 1.5)), 0.03, 0.5, poste.lightened(0.2), P.LISO, 0.01, 8, Vector3(PI * 0.5, 0, 0))
	for dz: float in [1.25, 1.75]:
		c.cilindro(_p(l + Vector3(-0.85, 1.0, dz)), 0.04, 2.0, poste, P.LISO, 0.01, 8)
	# Tienda india de juegos
	_sin_ancla()
	var t := Vector3(2.4, 0, -8.0)
	c.empujar(Constructor.en(_p(t)))
	c.torno(PackedVector2Array([Vector2(0, 0.0), Vector2(1.05, 0.0), Vector2(1.0, 0.1), Vector2(0.12, 2.0), Vector2(0, 2.05)]), Color(0.95, 0.9, 0.7), P.RAYAS, 7)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		c.tubo(Vector3(cos(a) * 0.05, 1.9, sin(a) * 0.05), Vector3(cos(a) * 0.3, 2.45, sin(a) * 0.3), 0.025, 0.02, MADERA, P.LISO, 6)
	c.esfera(Vector3(0, 2.1, 0), 0.08, Color(1.0, 0.45, 0.45), P.LISO, 8)
	c.sacar()
	_colision(t + Vector3(0, 0.6, 0), Vector3(1.6, 1.2, 1.6))
	# Mesita redonda con sillitas
	var m := Vector3(6.5, 0, -6.0)
	_ancla(m)
	c.cilindro(_p(m + Vector3(0, 0.55, 0)), 0.75, 0.08, Color(1.0, 0.85, 0.35), P.LISO, 0.03, 24)
	c.cilindro(_p(m + Vector3(0, 0.27, 0)), 0.08, 0.5, Color(1.0, 0.85, 0.35).darkened(0.15), P.LISO, 0.02, 10)
	_colision(m + Vector3(0, 0.3, 0), Vector3(1.4, 0.6, 1.4))
	_silla(z, m + Vector3(-1.2, 0, 0.2), PI * 0.5, Color(0.45, 0.75, 1.0))
	_silla(z, m + Vector3(1.2, 0, -0.2), -PI * 0.5, Color(0.5, 0.85, 0.5))
	_objeto("leche", m + Vector3(0.2, 0.6, 0.1))
	_objeto("antifaz", m + Vector3(-0.3, 0.58, -0.2), Vector3(-PI * 0.5, 0.4, 0))
	# Estantería de juguetes
	_ancla(Vector3(7.5, 0, -9.9))
	_caja(z, Vector3(7.5, 0.9, -9.6), Vector3(2.6, 1.8, 0.6), BLANCO, P.LISO, 0.05)
	for k in 3:
		c.caja(_p(Vector3(7.5, 0.3 + k * 0.6, -9.3)), Vector3(2.5, 0.05, 0.05), Color(0.85, 0.85, 0.9), P.LISO, 0.01)
	_objeto("osito", Vector3(6.7, 1.22, -9.5), Vector3(0, 0.2, 0), 0.9)
	_objeto("oveja", Vector3(7.9, 1.21, -9.5), Vector3(0, -0.3, 0), 0.7)
	_objeto("despertador", Vector3(8.5, 0.68, -9.4), Vector3(0, -0.2, 0), 0.9)
	_objeto("bloque", Vector3(6.8, 0.62, -9.4))
	_sin_ancla()
	_objeto("caja_juguetes", Vector3(3.6, 0, -3.2), Vector3(0, 0.1, 0))
	_escondite("en la caja de juguetes", Vector3(3.6, 0.1, -3.2), Vector3(3.6, 0, -2.2))
	_colision(Vector3(3.6, 0.33, -3.2), Vector3(1.16, 0.66, 0.76), 0.1)
	_cuadro(z, Vector3(14.0, 1.9, -3.8), Vector3(-1, 0, 0), 1.0, 0.8, Color(0.95, 0.55, 0.6))
	# Juguetes sueltos
	_ancla(Vector3(5.0, 0, -4.0))
	for k in 6:
		_suelto("bloque", Vector3(4.5 + (k % 3) * 0.5, 0.2 + (k / 3) * 0.3, -4.2 + (k % 2) * 0.3), Vector3(0.26, 0.26, 0.26), Vector3(0, 0.13, 0), 0.3, k * 0.4)
	_sin_ancla()
	_suelto("pelota", Vector3(9.5, 0.3, -4.0), Vector3(0.34, 0.34, 0.34), Vector3(0, 0.18, 0), 0.4)
	_suelto("osito", Vector3(10.0, 0.3, -6.5), Vector3(0.36, 0.55, 0.3), Vector3(0, 0.27, 0), 0.5, 2.5)


func _pasillo() -> void:
	_sin_ancla()
	var z := "pasillo"
	var c: Constructor = _c[z]
	_alfombra(z, Vector3(0, 0, 0), Vector2(24.0, 1.7), Color(0.75, 0.3, 0.35))
	_ancla(Vector3(0.5, 0, -1.85))
	_caja(z, Vector3(0.5, 0.4, -1.55), Vector3(1.8, 0.8, 0.55), MADERA, P.LISO, 0.05)
	_objeto("energetica", Vector3(0.0, 0.8, -1.5))
	_objeto("cafe", Vector3(1.0, 0.8, -1.55), Vector3(0, 1.0, 0))
	_sin_ancla()
	_maceta(z, Vector3(-13.3, 0, 1.4), 1.1)
	_maceta(z, Vector3(13.3, 0, -1.4), 1.0)
	var colores := [Color(0.55, 0.75, 0.98), Color(0.98, 0.7, 0.5), Color(0.7, 0.9, 0.6), Color(0.95, 0.6, 0.75)]
	for k in 4:
		_cuadro(z, Vector3(-11.0 + k * 3.2, 1.8, 2.0), Vector3(0, 0, -1), 0.9 + (k % 2) * 0.3, 0.7 + (k % 2) * 0.2, colores[k])
	_cuadro(z, Vector3(3.5, 1.8, -2.0), Vector3(0, 0, 1), 1.2, 0.8, colores[1])
	_cuadro(z, Vector3(11.5, 1.8, -2.0), Vector3(0, 0, 1), 0.8, 0.9, colores[2])
	# Perchero con abrigos
	var p := Vector3(12.8, 0, 1.4)
	_ancla(p)
	c.cilindro(_p(p + Vector3(0, 0.03, 0)), 0.25, 0.06, MADERA.darkened(0.2), P.LISO, 0.02, 14)
	c.cilindro(_p(p + Vector3(0, 0.95, 0)), 0.04, 1.9, MADERA.darkened(0.2), P.LISO, 0.01, 8)
	c.elipsoide(_p(p + Vector3(0.12, 1.45, 0)), Vector3(0.14, 0.4, 0.1), Color(0.85, 0.45, 0.35))
	c.elipsoide(_p(p + Vector3(-0.1, 1.5, 0.05)), Vector3(0.13, 0.35, 0.1), Color(0.35, 0.5, 0.8))
	_colision(p + Vector3(0, 0.95, 0), Vector3(0.4, 1.9, 0.4))


func _salon() -> void:
	_sin_ancla()
	var z := "salon"
	var c: Constructor = _c[z]
	_alfombra(z, Vector3(-8.0, 0, 6.3), Vector2(6.5, 4.6), Color(0.45, 0.65, 0.75))
	# Sofá en L
	var tela := Color(0.38, 0.55, 0.78)
	_ancla(Vector3(-8.0, 0, 9.85))
	_caja(z, Vector3(-8.0, 0.25, 9.1), Vector3(5.0, 0.5, 1.2), tela.darkened(0.1), P.LISO, 0.12)
	_escondite("entre los cojines del sofá", Vector3(-8.0, 0.2, 9.1), Vector3(-8.0, 0, 7.9))
	_caja(z, Vector3(-8.0, 0.8, 9.55), Vector3(5.0, 1.1, 0.35), tela, P.LISO, 0.15)
	_caja(z, Vector3(-11.1, 0.25, 7.4), Vector3(1.2, 0.5, 3.4), tela.darkened(0.1), P.LISO, 0.12)
	_caja(z, Vector3(-11.55, 0.8, 7.4), Vector3(0.35, 1.1, 3.4), tela, P.LISO, 0.15)
	for k in 4:
		c.caja(_p(Vector3(-9.6 + k * 1.15, 0.6, 8.95)), Vector3(1.05, 0.22, 0.95), tela.lightened(0.1), P.LISO, 0.1)
	for k in 2:
		c.caja(_p(Vector3(-11.05, 0.6, 6.4 + k * 1.15)), Vector3(0.95, 0.22, 1.05), tela.lightened(0.1), P.LISO, 0.1)
	c.caja(_p(Vector3(-5.45, 0.65, 9.1)), Vector3(0.3, 0.75, 1.2), tela, P.LISO, 0.12)
	_suelto("cojin", Vector3(-9.0, 1.0, 9.1), Vector3(0.58, 0.58, 0.2), Vector3(0, 0.3, 0), 0.5, 0.2)
	_suelto("cojin", Vector3(-7.0, 1.0, 9.0), Vector3(0.58, 0.58, 0.2), Vector3(0, 0.3, 0), 0.5, -0.3)
	_suelto("cojin", Vector3(-11.0, 1.0, 7.0), Vector3(0.58, 0.58, 0.2), Vector3(0, 0.3, 0), 0.5, 1.4)
	# Mesa de centro
	_ancla(Vector3(-8.0, 0, 6.2))
	_caja(z, Vector3(-8.0, 0.4, 6.2), Vector3(2.0, 0.1, 1.1), MADERA.lightened(0.1), P.LISO, 0.04)
	for x: float in [-0.85, 0.85]:
		for dz: float in [-0.45, 0.45]:
			c.cilindro(_p(Vector3(-8.0 + x, 0.18, 6.2 + dz)), 0.05, 0.36, MADERA.darkened(0.15), P.LISO, 0.01, 8)
	_colision(Vector3(-8.0, 0.22, 6.2), Vector3(2.0, 0.44, 1.1))
	_objeto("cafe", Vector3(-8.4, 0.45, 6.1))
	_objeto("cafe", Vector3(-7.6, 0.45, 6.35), Vector3(0, 2.0, 0))
	# Mueble de la tele
	_ancla(Vector3(-8.0, 0, 2.2))
	_caja(z, Vector3(-8.0, 0.35, 2.55), Vector3(2.8, 0.7, 0.7), Color(0.4, 0.32, 0.3), P.LISO, 0.05)
	c.caja(_p(Vector3(-8.0, 1.35, 2.45)), Vector3(2.4, 1.3, 0.12), Color(0.15, 0.15, 0.2), P.LISO, 0.05)
	c.caja(_p(Vector3(-8.0, 1.35, 2.52)), Vector3(2.2, 1.1, 0.02), Color(0.2, 0.35, 0.55), P.LISO, 0.01)
	c.esfera(_p(Vector3(-8.5, 1.45, 2.54)), 0.18, Color(0.35, 0.55, 0.85), P.LISO, 10)
	_colision(Vector3(-8.0, 1.35, 2.45), Vector3(2.4, 1.3, 0.15))
	# Butaca
	_sin_ancla()
	var b := Vector3(-3.3, 0, 8.4)
	c.empujar(Constructor.en(_p(b), Vector3(0, -0.6, 0)))
	c.caja(Vector3(0, 0.3, 0), Vector3(1.2, 0.6, 1.1), Color(0.9, 0.55, 0.35), P.LISO, 0.15)
	c.caja(Vector3(0, 0.85, 0.42), Vector3(1.2, 1.0, 0.3), Color(0.92, 0.6, 0.38), P.LISO, 0.15)
	for x: float in [-0.55, 0.55]:
		c.caja(Vector3(x, 0.6, 0.0), Vector3(0.22, 0.5, 1.1), Color(0.92, 0.6, 0.38), P.LISO, 0.1)
	c.sacar()
	_colision(b + Vector3(0, 0.5, 0), Vector3(1.2, 1.0, 1.1), -0.6)
	# Librería
	_ancla(Vector3(-13.85, 0, 3.8))
	_caja(z, Vector3(-13.55, 1.2, 3.8), Vector3(0.6, 2.4, 2.4), MADERA.darkened(0.1), P.LISO, 0.05)
	var libros := [Color(0.9, 0.35, 0.35), Color(0.35, 0.55, 0.9), Color(0.95, 0.8, 0.35), Color(0.45, 0.75, 0.45), Color(0.75, 0.5, 0.85)]
	for fila in 3:
		for k in 8:
			c.caja(_p(Vector3(-13.22, 0.45 + fila * 0.75, 2.85 + k * 0.26)), Vector3(0.05, 0.42 + (k % 3) * 0.06, 0.2), libros[(k + fila) % 5], P.LISO, 0.01)
	# Lámpara de pie
	_sin_ancla()
	var lp := Vector3(-12.9, 0, 9.3)
	c.cilindro(_p(lp + Vector3(0, 0.03, 0)), 0.25, 0.06, Color(0.3, 0.3, 0.35), P.LISO, 0.02, 14)
	c.cilindro(_p(lp + Vector3(0, 0.9, 0)), 0.03, 1.8, Color(0.3, 0.3, 0.35), P.LISO, 0.01, 8)
	c.empujar(Constructor.en(_p(lp + Vector3(0, 1.55, 0))))
	c.torno(PackedVector2Array([Vector2(0, 0.1), Vector2(0.35, 0.1), Vector2(0.36, 0.12), Vector2(0.22, 0.55), Vector2(0, 0.55)]), Color(1.0, 0.88, 0.6), P.LISO, 16)
	c.sacar()
	_colision(lp + Vector3(0, 0.9, 0), Vector3(0.4, 1.8, 0.4))
	_maceta(z, Vector3(1.2, 0, 9.2), 1.2)
	_cuadro(z, Vector3(-14.0, 1.9, 8.6), Vector3(1, 0, 0), 1.0, 0.7, Color(0.95, 0.75, 0.45))
	# Rincón de los sacos de dormir (aquí acabarán los dormidos)
	_ancla(Vector3(-0.55, 0, 5.8))
	for k in 3:
		_objeto("saco", Vector3(-1.6 + k * 1.05, 0.0, 5.7), Vector3(0, 0.0, 0), 1.0)
	_colision(Vector3(-0.55, 0.13, 5.8), Vector3(3.2, 0.26, 1.9))
	_sin_ancla()


func _cocina() -> void:
	_sin_ancla()
	var z := "cocina"
	var c: Constructor = _c[z]
	var mueble := Color(0.95, 0.95, 0.98)
	var encimera := Color(0.55, 0.6, 0.7)
	# Encimera en L: pared sur y pared este (anclada en su esquina)
	_ancla(Vector3(13.85, 0, 9.85))
	_caja(z, Vector3(8.5, 0.45, 9.45), Vector3(9.8, 0.9, 0.8), mueble, P.LISO, 0.04)
	_caja(z, Vector3(13.45, 0.45, 6.3), Vector3(0.8, 0.9, 5.5), mueble, P.LISO, 0.04)
	c.caja(_p(Vector3(8.5, 0.93, 9.42)), Vector3(9.9, 0.07, 0.9), encimera, P.LISO, 0.02)
	c.caja(_p(Vector3(13.42, 0.93, 6.3)), Vector3(0.9, 0.07, 5.6), encimera, P.LISO, 0.02)
	for k in 9:
		var x := 4.1 + k * 1.05
		c.caja(_p(Vector3(x, 0.45, 9.03)), Vector3(0.95, 0.75, 0.03), mueble.darkened(0.05), P.LISO, 0.02)
		c.caja(_p(Vector3(x, 0.7, 9.0)), Vector3(0.25, 0.04, 0.04), Color(0.5, 0.5, 0.55), P.LISO, 0.01)
		# Armarios altos
		c.caja(_p(Vector3(x, 2.25, 9.62)), Vector3(0.98, 0.8, 0.45), Color(0.6, 0.82, 0.95), P.LISO, 0.04)
		c.caja(_p(Vector3(x, 2.0, 9.38)), Vector3(0.25, 0.04, 0.04), Color(0.5, 0.5, 0.55), P.LISO, 0.01)
	# Fogones
	for dx: float in [-0.25, 0.25]:
		for dz: float in [-0.2, 0.2]:
			c.cilindro(_p(Vector3(6.0 + dx, 0.975, 9.4 + dz)), 0.13, 0.02, Color(0.15, 0.15, 0.18), P.LISO, 0.005, 16)
	c.caja(_p(Vector3(6.0, 0.45, 9.03)), Vector3(0.9, 0.55, 0.04), Color(0.2, 0.2, 0.25), P.LISO, 0.02)
	# Fregadero
	c.caja(_p(Vector3(9.5, 0.95, 9.4)), Vector3(0.9, 0.04, 0.55), Color(0.75, 0.78, 0.82), P.LISO, 0.02)
	c.tubo(_p(Vector3(9.5, 0.95, 9.7)), _p(Vector3(9.5, 1.3, 9.7)), 0.03, 0.03, Color(0.75, 0.78, 0.82), P.LISO, 8)
	c.tubo(_p(Vector3(9.5, 1.3, 9.7)), _p(Vector3(9.5, 1.3, 9.45)), 0.03, 0.025, Color(0.75, 0.78, 0.82), P.LISO, 8)
	# Nevera
	_ancla(Vector3(13.8, 0, 2.55))
	_caja(z, Vector3(13.3, 1.05, 3.05), Vector3(1.0, 2.1, 1.0), Color(0.98, 0.98, 1.0), P.LISO, 0.12)
	c.caja(_p(Vector3(12.79, 1.45, 3.05)), Vector3(0.04, 0.04, 0.85), Color(0.75, 0.75, 0.8), P.LISO, 0.01)
	c.tubo(_p(Vector3(12.75, 1.6, 2.7)), _p(Vector3(12.75, 1.9, 2.7)), 0.025, 0.025, Color(0.7, 0.7, 0.75), P.LISO, 6)
	c.tubo(_p(Vector3(12.75, 0.9, 2.7)), _p(Vector3(12.75, 1.25, 2.7)), 0.025, 0.025, Color(0.7, 0.7, 0.75), P.LISO, 6)
	for k in 3:
		c.caja(_p(Vector3(12.79, 1.75 + k * 0.08, 3.2 + k * 0.1)), Vector3(0.03, 0.08, 0.08), [Color(1, 0.4, 0.4), Color(0.4, 0.7, 1), Color(1, 0.85, 0.3)][k], P.LISO, 0.01)
	# Mesa con cuatro sillas
	var m := Vector3(7.0, 0, 5.6)
	_ancla(m)
	_caja(z, m + Vector3(0, 0.78, 0), Vector3(2.4, 0.08, 1.3), MADERA.lightened(0.1), P.LISO, 0.03)
	c.caja(_p(m + Vector3(0, 0.83, 0)), Vector3(2.1, 0.02, 1.0), Color(0.95, 0.5, 0.5), P.CUADROS, 0.01)
	for x: float in [-1.05, 1.05]:
		for dz: float in [-0.5, 0.5]:
			c.cilindro(_p(m + Vector3(x, 0.38, dz)), 0.05, 0.76, MADERA.darkened(0.1), P.LISO, 0.01, 8)
	_colision(m + Vector3(0, 0.4, 0), Vector3(2.4, 0.8, 1.3))
	for x: float in [-0.6, 0.6]:
		_silla(z, m + Vector3(x, 0, -1.05), 0.0, Color(0.95, 0.75, 0.4))
		_silla(z, m + Vector3(x, 0, 1.05), PI, Color(0.95, 0.75, 0.4))
	_objeto("rodillo", m + Vector3(-0.5, 0.92, 0.1), Vector3(0, 0, PI * 0.5))
	_objeto("cafe", m + Vector3(0.6, 0.84, -0.2))
	_objeto("leche", m + Vector3(0.9, 0.84, 0.3))
	# Sartenes colgadas sobre la encimera
	_ancla(Vector3(13.85, 0, 9.85))
	for k in 3:
		_objeto("sarten", Vector3(4.6 + k * 0.7, 1.15 - k * 0.04, 9.78), Vector3(0, 0, PI), 0.9 - k * 0.1)
	c.cilindro(_p(Vector3(5.3, 1.48, 9.8)), 0.02, 2.4, Color(0.5, 0.5, 0.55), P.LISO, 0.005, 8, Vector3(0, 0, PI * 0.5))
	_objeto("energetica", Vector3(13.3, 0.97, 4.8))
	_objeto("cafe", Vector3(13.3, 0.97, 5.4), Vector3(0, -1.2, 0))
	_sin_ancla()
	_maceta(z, Vector3(2.7, 0, 9.4), 0.9)


## Muebles extra para que las salas grandes no queden vacías.
func _extras() -> void:
	_sin_ancla()
	_puff("dormitorio", Vector3(-5.2, 0, -8.7), Color(0.95, 0.6, 0.75))
	_puff("dormitorio", Vector3(-3.9, 0, -8.3), Color(0.6, 0.55, 0.95))
	_puff("salon", Vector3(-4.6, 0, 4.0), Color(1.0, 0.78, 0.35))
	_puff("salon", Vector3(-3.3, 0, 4.7), Color(0.45, 0.8, 0.6))
	_alfombra("ninos", Vector3(10.4, 0, -3.6), Vector2(2.6, 2.0), Color(0.6, 0.85, 0.55), true)
	_caballito("ninos", Vector3(10.4, 0, -3.6))
	_banco("pasillo", Vector3(-3.5, 0, -1.6))
	_banco("pasillo", Vector3(5.0, 0, 1.6))
	# Isla de cocina con taburetes
	var c: Constructor = _c["cocina"]
	_ancla(Vector3(10.8, 0, 4.6))
	_caja("cocina", Vector3(10.8, 0.45, 4.6), Vector3(2.4, 0.9, 1.1), Color(0.6, 0.82, 0.95), P.LISO, 0.05)
	c.caja(_p(Vector3(10.8, 0.93, 4.6)), Vector3(2.5, 0.07, 1.2), Color(0.55, 0.6, 0.7), P.LISO, 0.02)
	for x: float in [-0.7, 0.0, 0.7]:
		var t := _p(Vector3(10.8 + x, 0, 5.55))
		c.cilindro(t + Vector3(0, 0.66, 0), 0.22, 0.08, Color(0.95, 0.45, 0.4), P.LISO, 0.03, 16)
		c.cilindro(t + Vector3(0, 0.33, 0), 0.04, 0.62, Color(0.45, 0.45, 0.5), P.LISO, 0.01, 8)
		c.toro(t + Vector3(0, 0.25, 0), 0.14, 0.015, Color(0.45, 0.45, 0.5), P.LISO, 14, 6)
		_colision(Vector3(10.8 + x, 0.35, 5.55), Vector3(0.44, 0.7, 0.44))
	_objeto("energetica", Vector3(10.3, 0.97, 4.5))
	_objeto("cafe", Vector3(11.2, 0.97, 4.7), Vector3(0, 0.7, 0))
	# Aparador en la pared oeste de la cocina, con vajilla
	_ancla(Vector3(2.15, 0, 8.6))
	_caja("cocina", Vector3(2.55, 0.5, 8.6), Vector3(0.7, 1.0, 2.2), Color(0.95, 0.85, 0.6), P.LISO, 0.05)
	c.caja(_p(Vector3(2.55, 1.02, 8.6)), Vector3(0.8, 0.06, 2.3), MADERA, P.LISO, 0.02)
	for k in 4:
		c.cilindro(_p(Vector3(2.55, 1.07 + k * 0.03, 8.0)), 0.16, 0.025, Color(0.98, 0.98, 1.0), P.LISO, 0.008, 18)
	_objeto("leche", Vector3(2.55, 1.05, 9.1))
	_objeto("cafe", Vector3(2.5, 1.05, 8.6), Vector3(0, 0.4, 0))
	_sin_ancla()
	# Cubo de basura
	c.cilindro(_p(Vector3(2.6, 0.35, 3.0)), 0.25, 0.7, Color(0.45, 0.7, 0.5), P.LISO, 0.04, 18)
	c.cilindro(_p(Vector3(2.6, 0.72, 3.0)), 0.27, 0.06, Color(0.35, 0.6, 0.42), P.LISO, 0.02, 18)
	_colision(Vector3(2.6, 0.37, 3.0), Vector3(0.52, 0.74, 0.52))
	# Más cosas en el cuarto de los niños
	_puff("ninos", Vector3(1.0, 0, -5.6), Color(0.45, 0.75, 1.0))
	_puff("ninos", Vector3(1.0, 0, -4.4), Color(1.0, 0.6, 0.6))
	_ancla(Vector3(3.6, 0, -9.9))
	_caja("ninos", Vector3(3.6, 0.35, -9.55), Vector3(1.8, 0.7, 0.6), Color(0.45, 0.75, 1.0), P.LISO, 0.05)
	_objeto("pelota", Vector3(3.1, 0.7, -9.5))
	_objeto("osito", Vector3(4.1, 0.7, -9.5), Vector3(0, -0.3, 0), 0.8)
	_sin_ancla()


func _puff(zona: String, pos: Vector3, color: Color) -> void:
	var c: Constructor = _c[zona]
	var r := _p(pos)
	c.elipsoide(r + Vector3(0, 0.28, 0), Vector3(0.45, 0.3, 0.45), color, P.LISO, 20)
	c.esfera(r + Vector3(0, 0.575, 0), 0.04, color.darkened(0.25), P.LISO, 8)
	_colision(pos + Vector3(0, 0.27, 0), Vector3(0.8, 0.55, 0.8))


func _banco(zona: String, pos: Vector3) -> void:
	var c: Constructor = _c[zona]
	var r := _p(pos)
	c.caja(r + Vector3(0, 0.45, 0), Vector3(1.8, 0.08, 0.45), MADERA, P.LISO, 0.03)
	c.caja(r + Vector3(0, 0.53, 0), Vector3(1.7, 0.08, 0.4), Color(0.95, 0.75, 0.4), P.CUADROS, 0.035)
	for x: float in [-0.75, 0.75]:
		c.caja(r + Vector3(x, 0.22, 0), Vector3(0.08, 0.44, 0.4), MADERA.darkened(0.15), P.LISO, 0.02)
	_colision(pos + Vector3(0, 0.28, 0), Vector3(1.8, 0.56, 0.45))


func _caballito(zona: String, pos: Vector3) -> void:
	var c: Constructor = _c[zona]
	var r := _p(pos)
	var pelo := Color(0.98, 0.95, 0.85)
	var cuerpo := Color(0.95, 0.55, 0.4)
	c.empujar(Constructor.en(r, Vector3(0, 0.6, 0)))
	# Balancines: dos arcos de madera
	for lado: float in [-0.18, 0.18]:
		c.empujar(Constructor.en(Vector3(lado, 1.0, 0), Vector3(0, 0, -PI * 0.5)))
		c.toro(Vector3.ZERO, 1.0, 0.04, Color(0.7, 0.45, 0.3), P.LISO, 24, 6, Vector3(0, PI * 0.25, 0), PI * 0.5)
		c.sacar()
	c.elipsoide(Vector3(0, 0.62, 0), Vector3(0.22, 0.2, 0.45), cuerpo)
	c.elipsoide(Vector3(0, 0.95, -0.42), Vector3(0.13, 0.25, 0.13), cuerpo, P.LISO, 14, Vector3(-0.4, 0, 0))
	c.elipsoide(Vector3(0, 1.1, -0.58), Vector3(0.11, 0.1, 0.18), cuerpo)
	c.esfera(Vector3(0.07, 1.16, -0.62), 0.025, Color(0.13, 0.1, 0.16), P.LISO, 6)
	c.esfera(Vector3(-0.07, 1.16, -0.62), 0.025, Color(0.13, 0.1, 0.16), P.LISO, 6)
	for k in 4:
		c.esfera(Vector3(0, 1.15 - k * 0.12, -0.38 + k * 0.05), 0.07, pelo, P.LISO, 8)
	c.cono(Vector3(0, 0.7, 0.5), 0.08, 0.35, pelo, P.LISO, 8, Vector3(1.9, 0, 0))
	for x: float in [-0.12, 0.12]:
		for z: float in [-0.3, 0.3]:
			c.tubo(Vector3(x, 0.5, z), Vector3(x * 1.4, 0.1, z * 1.3), 0.04, 0.035, cuerpo.darkened(0.1), P.LISO, 8)
	c.sacar()
	_colision(pos + Vector3(0, 0.55, 0), Vector3(0.7, 1.1, 1.4))


func _luces() -> void:
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_COLOR
	entorno.background_color = Color(0.09, 0.1, 0.22)
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.68, 0.68, 0.92)
	entorno.ambient_light_energy = 0.5
	entorno.tonemap_mode = Environment.TONE_MAPPER_AGX
	entorno.tonemap_exposure = 1.05
	# Un pelín menos de saturación para que los colores no chillen
	entorno.adjustment_enabled = true
	entorno.adjustment_saturation = 0.95
	entorno.adjustment_contrast = 1.06
	var mundo := WorldEnvironment.new()
	mundo.environment = entorno
	add_child(mundo)

	var luna := DirectionalLight3D.new()
	luna.name = "Luna"
	luna.rotation_degrees = Vector3(-58, 28, 0)
	luna.light_energy = 1.05
	luna.light_color = Color(0.92, 0.92, 1.0)
	luna.shadow_enabled = true
	luna.directional_shadow_max_distance = 26.0
	luna.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(luna)

	# Una luz cálida por habitación
	for datos in [
		[Vector3(-9.5, 2.2, -8.8), Color(1.0, 0.82, 0.55)],
		[Vector3(7.0, 2.5, -6.0), Color(1.0, 0.9, 0.65)],
		[Vector3(0.0, 2.6, 0.0), Color(1.0, 0.86, 0.6)],
		[Vector3(-12.9, 2.2, 9.3), Color(1.0, 0.8, 0.5)],
		[Vector3(8.0, 2.6, 6.0), Color(0.95, 0.95, 1.0)],
	]:
		var l := OmniLight3D.new()
		l.position = mapear(datos[0])
		l.light_color = datos[1]
		l.light_energy = 1.3
		l.omni_range = 12.0
		l.omni_attenuation = 1.2
		add_child(l)
		_luz_zona[zona_de(l.position)] = l
