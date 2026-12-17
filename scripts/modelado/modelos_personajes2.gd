class_name ModelosPersonajes2
extends RefCounted
## Propuesta de diseño 2: cabezas grandes, caras con expresiones (malla aparte que
## se cambia), más detalle en pijamas y complementos. Mismas piezas y articulaciones
## que ModelosPersonajes, así que las animaciones siguen valiendo.
##
## Medidas: cuerpo (pivote del torso) en y = 0.95; cuello a +0.6 del cuerpo;
## la cabeza es un elipsoide de radios CABEZA centrado a +CENTRO_CABEZA del cuello.

const P := Constructor.Patron
const PIEL := Color(0.99, 0.91, 0.84)
const OSCURO := Color(0.13, 0.1, 0.16)
const BLANCO := Color(0.99, 0.99, 1.0)
const MEJILLA := Color(1.0, 0.68, 0.72)
const CABEZA := Vector3(0.41, 0.37, 0.37)
const CENTRO_CABEZA := 0.12
const CODO := -0.23

const PIEZAS := ["torso", "cabeza", "brazo_izq", "brazo_der", "antebrazo_izq", "antebrazo_der", "pierna_izq", "pierna_der"]
const EXPRESIONES := ["normal", "sueno", "susto", "enfado", "risa", "dormido"]
const LISTA := ["dormilon", "caballero", "pato", "abuelo", "boxeador", "dino", "rulos", "astronauta"]

const DATOS := {
	"dormilon": {"nombre": "Dormilón", "pijama": Color(0.55, 0.7, 0.98), "patron": P.RAYAS, "ojos": "sueno",
		"descripcion": "Pijama de rayas, gorro con pompón y ojeras de campeonato."},
	"caballero": {"nombre": "Sir Colador", "pijama": Color(0.6, 0.62, 0.9), "patron": P.CUADROS, "ojos": "enfado",
		"descripcion": "Colador por casco, tapadera por escudo y una toalla de capa."},
	"pato": {"nombre": "Pato Pesadilla", "pijama": Color(1.0, 0.83, 0.25), "patron": P.LISO, "ojos": "risa",
		"descripcion": "Mono de pato con pico en la capucha y patas de goma."},
	"abuelo": {"nombre": "Abuelo Batín", "pijama": Color(0.62, 0.22, 0.3), "patron": P.LISO, "ojos": "normal",
		"descripcion": "Batín de terciopelo, gafas en la punta de la nariz y bigote de general."},
	"boxeador": {"nombre": "Puños de Algodón", "pijama": Color(0.3, 0.48, 0.92), "patron": P.LUNARES, "ojos": "enfado",
		"descripcion": "Cinta en la frente, guantes rojos y un ojo morado de la última pelea."},
	"dino": {"nombre": "Dino Siesta", "pijama": Color(0.45, 0.78, 0.38), "patron": P.LISO, "ojos": "risa",
		"descripcion": "Capucha de dinosaurio con dientes de fieltro, púas y cola."},
	"rulos": {"nombre": "Doña Rulos", "pijama": Color(0.98, 0.6, 0.78), "patron": P.LUNARES, "ojos": "enfado",
		"descripcion": "Nueva. Rulos, antifaz en la frente y mascarilla de pepino. No la despiertes."},
	"astronauta": {"nombre": "Peque Cohete", "pijama": Color(0.25, 0.3, 0.55), "patron": P.LUNARES, "ojos": "susto",
		"descripcion": "Nuevo. Pijama de estrellas y casco de pecera para dormir en órbita."},
}

static var _cache: Dictionary = {}


## Punto de la superficie de la cara (mira hacia -Z), en coordenadas del cuello.
static func cara(x: float, y: float, salida := 0.0) -> Vector3:
	var k := 1.0 - pow(x / CABEZA.x, 2) - pow(y / CABEZA.y, 2)
	return Vector3(x, y + CENTRO_CABEZA, -CABEZA.z * sqrt(maxf(k, 0.0)) - salida)


static func mallas(id: String) -> Dictionary:
	if not DATOS.has(id):
		id = "dormilon"
	if _cache.has(id):
		return _cache[id]
	var c := {}
	for pieza in PIEZAS:
		c[pieza] = Constructor.new()
	var d: Dictionary = DATOS[id]
	_base(c, d)
	_vestir(id, c, d)
	var r := {}
	for pieza in PIEZAS:
		r[pieza] = (c[pieza] as Constructor).malla()
	# Caras: una malla por expresión
	var caras := {}
	for e in EXPRESIONES:
		var cc := Constructor.new()
		_cara(cc, e, id)
		caras[e] = cc.malla()
	r["caras"] = caras
	_cache[id] = r
	return r


static func _vestir(id: String, c: Dictionary, d: Dictionary) -> void:
	match id:
		"dormilon": _dormilon(c, d)
		"caballero": _caballero(c, d)
		"pato": _pato(c, d)
		"abuelo": _abuelo(c, d)
		"boxeador": _boxeador(c, d)
		"dino": _dino(c, d)
		"rulos": _rulos(c, d)
		"astronauta": _astronauta(c, d)


# ---------------------------------------------------------------- cuerpo base

static func _base(c: Dictionary, d: Dictionary) -> void:
	var pijama: Color = d["pijama"]
	var patron: int = d["patron"]
	var torso: Constructor = c["torso"]
	# Cuerpo de pera, barriguita
	torso.torno(PackedVector2Array([
		Vector2(0.0, -0.44), Vector2(0.2, -0.43), Vector2(0.29, -0.36), Vector2(0.32, -0.2),
		Vector2(0.31, -0.02), Vector2(0.27, 0.14), Vector2(0.2, 0.27), Vector2(0.12, 0.34),
		Vector2(0.0, 0.37),
	]), pijama, patron, 24)
	# Cuello del pijama, botones y bolsillo con remiendo
	torso.toro(Vector3(0, 0.33, 0), 0.13, 0.04, pijama.lightened(0.3), P.LISO, 20, 8)
	for k in 3:
		torso.esfera(Vector3(0, 0.16 - k * 0.15, -0.3 + k * 0.012), 0.024, BLANCO, P.LISO, 8)
	torso.caja(Vector3(-0.15, 0.05, -0.275), Vector3(0.12, 0.11, 0.02), pijama.lightened(0.2), P.CUADROS, 0.02, Vector3(0, 0.45, 0))
	torso.toro(Vector3(0, -0.4, 0), 0.24, 0.03, pijama.lightened(0.25), P.LISO, 20, 6)

	var cabeza: Constructor = c["cabeza"]
	cabeza.elipsoide(Vector3(0, CENTRO_CABEZA, 0), CABEZA, PIEL, P.LISO, 28)
	for lado: float in [-1.0, 1.0]:
		cabeza.elipsoide(Vector3(0.4 * lado, CENTRO_CABEZA - 0.02, 0.02), Vector3(0.05, 0.08, 0.06), PIEL.darkened(0.04))

	for lado: float in [-1.0, 1.0]:
		var brazo: Constructor = c["brazo_der" if lado > 0 else "brazo_izq"]
		brazo.esfera(Vector3(0, 0, 0), 0.1, pijama, patron, 14)
		brazo.tubo(Vector3(0, 0, 0), Vector3(0, CODO, 0), 0.09, 0.08, pijama, patron)
		var ante: Constructor = c["antebrazo_der" if lado > 0 else "antebrazo_izq"]
		ante.tubo(Vector3(0, 0.0, 0), Vector3(0, -0.17, 0), 0.08, 0.085, pijama, patron)
		ante.toro(Vector3(0, -0.19, 0), 0.08, 0.025, pijama.lightened(0.3), P.LISO, 14, 6)
		# Manita redonda con pulgar
		ante.elipsoide(Vector3(0, -0.28, 0), Vector3(0.095, 0.1, 0.085), PIEL)
		ante.esfera(Vector3(-0.07 * lado, -0.24, -0.05), 0.04, PIEL, P.LISO, 8)
		var pierna: Constructor = c["pierna_der" if lado > 0 else "pierna_izq"]
		pierna.tubo(Vector3(0, 0.02, 0), Vector3(0, -0.4, 0), 0.115, 0.1, pijama, patron)
		pierna.toro(Vector3(0, -0.41, 0), 0.1, 0.03, pijama.lightened(0.3), P.LISO, 14, 6)
		# Zapatilla de casa con pompón
		pierna.elipsoide(Vector3(0, -0.5, -0.06), Vector3(0.12, 0.075, 0.18), Color(0.95, 0.9, 0.82))
		pierna.esfera(Vector3(0, -0.46, -0.2), 0.05, Color(0.85, 0.75, 0.95), P.LISO, 10)


## Caras: ojos grandes con brillo, cejas, boca y mofletes según la expresión.
static func _cara(c: Constructor, e: String, id: String) -> void:
	var tinte := OSCURO
	for lado: float in [-1.0, 1.0]:
		var x := 0.13 * lado
		var ojo := cara(x, 0.0, -0.004)
		match e:
			"dormido":
				c.toro(cara(x, -0.01, -0.012), 0.058, 0.02, tinte, P.LISO, 16, 6, Vector3(PI * 0.5, 0, PI), PI)
			"sueno":
				c.elipsoide(ojo, Vector3(0.06, 0.07, 0.03), BLANCO, P.LISO, 14)
				c.elipsoide(ojo + Vector3(0, -0.012, -0.018), Vector3(0.036, 0.042, 0.02), tinte, P.LISO, 12)
				# Párpado pesado y ojeras
				c.elipsoide(cara(x, 0.038, -0.012), Vector3(0.068, 0.04, 0.03), PIEL.darkened(0.08), P.LISO, 14)
				c.toro(cara(x, -0.075, -0.004), 0.05, 0.01, Color(0.75, 0.62, 0.8), P.LISO, 14, 6, Vector3(PI * 0.5, 0, PI), PI * 0.8)
			"susto":
				c.elipsoide(ojo + Vector3(0, 0.01, 0), Vector3(0.08, 0.095, 0.035), BLANCO, P.LISO, 16)
				c.esfera(ojo + Vector3(0, 0.0, -0.03), 0.022, tinte, P.LISO, 10)
				c.tubo(cara(0.06 * lado, 0.15, -0.012), cara(0.18 * lado, 0.13, -0.008), 0.014, 0.012, tinte)
			"enfado":
				c.elipsoide(ojo, Vector3(0.062, 0.06, 0.03), BLANCO, P.LISO, 14)
				c.elipsoide(ojo + Vector3(-0.01 * lado, -0.008, -0.02), Vector3(0.035, 0.04, 0.02), tinte, P.LISO, 12)
				c.tubo(cara(0.05 * lado, 0.11, -0.02), cara(0.2 * lado, 0.14, -0.012), 0.022, 0.016, tinte)
			"risa":
				c.toro(cara(x, -0.02, -0.012), 0.055, 0.02, tinte, P.LISO, 16, 6, Vector3(PI * 0.5, 0, 0), PI)
			_:
				c.elipsoide(ojo, Vector3(0.065, 0.075, 0.03), BLANCO, P.LISO, 14)
				c.elipsoide(ojo + Vector3(0.005 * lado, -0.005, -0.02), Vector3(0.04, 0.048, 0.02), tinte, P.LISO, 12)
				c.esfera(ojo + Vector3(0.018, 0.022, -0.035), 0.014, BLANCO, P.LISO, 6)
				c.tubo(cara(0.07 * lado, 0.12, -0.012), cara(0.18 * lado, 0.125, -0.008), 0.013, 0.011, tinte)
		if e in ["sueno", "enfado", "normal"]:
			c.esfera(ojo + Vector3(0.02, 0.025, -0.04), 0.013, BLANCO, P.LISO, 6)
		# Mofletes
		c.elipsoide(cara(0.24 * lado, -0.1, -0.003), Vector3(0.06, 0.035, 0.014), MEJILLA, P.LISO, 10)
	# Boca
	match e:
		"susto":
			c.elipsoide(cara(0, -0.16, -0.008), Vector3(0.045, 0.06, 0.02), Color(0.35, 0.1, 0.15), P.LISO, 12)
		"risa":
			# Sonrisa pícara de lado
			c.elipsoide(cara(0.02, -0.17, -0.006), Vector3(0.11, 0.045, 0.02), Color(0.35, 0.1, 0.15), P.LISO, 14, Vector3(0, 0, -0.15))
			c.elipsoide(cara(0.03, -0.19, -0.012), Vector3(0.05, 0.02, 0.012), Color(1.0, 0.5, 0.55), P.LISO, 10)
			c.caja(cara(0.02, -0.142, -0.016), Vector3(0.13, 0.02, 0.01), BLANCO, P.LISO, 0.005, Vector3(0, 0, -0.15))
		"enfado":
			c.toro(cara(0, -0.2, -0.01), 0.05, 0.017, tinte, P.LISO, 14, 6, Vector3(PI * 0.5, 0, 0), PI)
		"dormido":
			c.elipsoide(cara(0.02, -0.16, -0.006), Vector3(0.03, 0.025, 0.012), Color(0.35, 0.1, 0.15), P.LISO, 10)
			# Pompa de moco
			c.esfera(cara(0.07, -0.05, -0.05), 0.05, Color(0.75, 0.9, 1.0), P.LISO, 12)
		"sueno":
			c.elipsoide(cara(0, -0.16, -0.008), Vector3(0.05, 0.03, 0.015), Color(0.35, 0.1, 0.15), P.LISO, 12)
		_:
			c.toro(cara(0, -0.14, -0.01), 0.06, 0.017, tinte, P.LISO, 16, 6, Vector3(PI * 0.5, 0, PI), PI)


# ---------------------------------------------------------------- personajes

static func _dormilon(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var gorro := Color(0.34, 0.48, 0.92)
	cab.toro(Vector3(0, CENTRO_CABEZA + 0.24, 0.03), 0.34, 0.065, BLANCO, P.LISO, 26, 10, Vector3(-0.3, 0, 0))
	for k in 10:
		var t := k / 9.0
		var pos := Vector3(0.12 * t, CENTRO_CABEZA + 0.3 + 0.26 * sin(t * 1.7), 0.08 + 0.48 * t * t)
		cab.esfera(pos, lerpf(0.32, 0.07, t), gorro, P.RAYAS, 16)
	cab.esfera(Vector3(0.13, CENTRO_CABEZA + 0.36, 0.66), 0.1, BLANCO, P.LISO, 12)
	# Peluche de conejo bajo el brazo izquierdo
	var ante: Constructor = c["antebrazo_izq"]
	ante.elipsoide(Vector3(0.1, -0.2, -0.08), Vector3(0.09, 0.12, 0.08), Color(0.85, 0.8, 0.72))
	ante.esfera(Vector3(0.1, -0.06, -0.08), 0.07, Color(0.85, 0.8, 0.72), P.LISO, 12)
	for l: float in [-1.0, 1.0]:
		ante.capsula(Vector3(0.1 + 0.035 * l, 0.06, -0.08), 0.14, 0.022, 0.018, Color(0.85, 0.8, 0.72), P.LISO, 8, Vector3(0, 0, 0.2 * l))


static func _caballero(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var metal := Color(0.78, 0.8, 0.86)
	var perfil := PackedVector2Array()
	for k in 10:
		var a := PI * 0.5 * k / 9.0
		perfil.append(Vector2(cos(a) * 0.44, sin(a) * 0.36))
	cab.empujar(Constructor.en(Vector3(0, CENTRO_CABEZA + 0.07, 0.03), Vector3(-0.15, 0, 0.08)))
	cab.torno(perfil, metal, P.AGUJEROS, 28)
	cab.toro(Vector3.ZERO, 0.44, 0.03, metal.darkened(0.12), P.LISO, 28)
	cab.capsula(Vector3(0.0, 0.0, 0.62), 0.4, 0.035, 0.03, Color(0.3, 0.3, 0.33), P.LISO, 8, Vector3(PI * 0.5, 0, 0))
	cab.esfera(Vector3(0, 0.37, 0), 0.05, Color(0.95, 0.3, 0.3), P.LISO, 10)
	cab.sacar()
	# Capa de toalla roja y tapadera de escudo
	var torso: Constructor = c["torso"]
	torso.caja(Vector3(0, -0.05, 0.3), Vector3(0.58, 0.8, 0.04), Color(0.9, 0.25, 0.28), P.RAYAS, 0.03, Vector3(0.12, 0, 0))
	var ante: Constructor = c["antebrazo_izq"]
	ante.cilindro(Vector3(-0.12, -0.2, 0), 0.24, 0.04, metal, P.LISO, 0.02, 24, Vector3(0, 0, PI * 0.5))
	ante.esfera(Vector3(-0.15, -0.2, 0), 0.04, OSCURO, P.LISO, 8)
	for pieza in ["brazo_izq", "brazo_der"]:
		(c[pieza] as Constructor).elipsoide(Vector3(0, 0.03, 0), Vector3(0.14, 0.09, 0.14), metal)


static func _pato(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var am: Color = d["pijama"]
	cab.elipsoide(Vector3(0, CENTRO_CABEZA + 0.05, 0.12), Vector3(0.46, 0.43, 0.38), am, P.LISO, 26)
	cab.elipsoide(Vector3(0, CENTRO_CABEZA + 0.34, -0.15), Vector3(0.18, 0.06, 0.16), Color(1.0, 0.55, 0.15))
	cab.elipsoide(Vector3(0, CENTRO_CABEZA + 0.3, -0.15), Vector3(0.16, 0.04, 0.14), Color(0.95, 0.42, 0.1))
	for l: float in [-1.0, 1.0]:
		cab.esfera(Vector3(0.15 * l, CENTRO_CABEZA + 0.41, -0.06), 0.075, BLANCO, P.LISO, 12)
		cab.esfera(Vector3(0.15 * l, CENTRO_CABEZA + 0.42, -0.125), 0.035, OSCURO, P.LISO, 8)
	for k in 3:
		cab.cono(Vector3(-0.04 + k * 0.04, CENTRO_CABEZA + 0.5, 0.05), 0.03, 0.12, am, P.LISO, 8, Vector3(-0.3, 0, -0.4 + k * 0.4))
	var torso: Constructor = c["torso"]
	torso.elipsoide(Vector3(0, -0.06, -0.22), Vector3(0.22, 0.26, 0.11), Color(1.0, 0.96, 0.78))
	torso.cono(Vector3(0, -0.25, 0.33), 0.13, 0.2, am.darkened(0.05), P.LISO, 12, Vector3(1.9, 0, 0))
	for pieza in ["brazo_izq", "brazo_der"]:
		(c[pieza] as Constructor).elipsoide(Vector3(0, -0.12, 0.08), Vector3(0.05, 0.14, 0.12), am.darkened(0.06))
	for pieza in ["pierna_izq", "pierna_der"]:
		var p: Constructor = c[pieza]
		p.elipsoide(Vector3(0, -0.51, -0.1), Vector3(0.15, 0.05, 0.24), Color(1.0, 0.55, 0.15))
		for k in 3:
			p.elipsoide(Vector3(-0.09 + k * 0.09, -0.51, -0.3), Vector3(0.05, 0.04, 0.06), Color(1.0, 0.55, 0.15))


static func _abuelo(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var canas := Color(0.9, 0.9, 0.92)
	for l: float in [-1.0, 1.0]:
		cab.elipsoide(Vector3(0.36 * l, CENTRO_CABEZA + 0.04, 0.1), Vector3(0.1, 0.15, 0.2), canas)
		cab.elipsoide(Vector3(0.3 * l, CENTRO_CABEZA + 0.2, 0.18), Vector3(0.08, 0.08, 0.11), canas)
		cab.toro(cara(0.13 * l, 0.0, -0.035), 0.085, 0.014, Color(0.3, 0.22, 0.18), P.LISO, 18, 6, Vector3(PI * 0.5, 0, 0))
		cab.tubo(cara(0.215 * l, 0.02, -0.02), Vector3(0.4 * l, CENTRO_CABEZA + 0.03, 0.0), 0.012, 0.012, Color(0.3, 0.22, 0.18), P.LISO, 6)
		cab.elipsoide(cara(0.07 * l, -0.085, -0.03), Vector3(0.09, 0.035, 0.035), BLANCO, P.LISO, 12, Vector3(0, 0, -0.4 * l))
	cab.tubo(cara(-0.045, 0.01, -0.04), cara(0.045, 0.01, -0.04), 0.012, 0.012, Color(0.3, 0.22, 0.18), P.LISO, 6)
	cab.elipsoide(cara(0.0, -0.04, -0.02), Vector3(0.055, 0.06, 0.055), Color(1.0, 0.8, 0.78))
	# Gorro de lana granate pequeño
	cab.elipsoide(Vector3(0, CENTRO_CABEZA + 0.3, 0.05), Vector3(0.2, 0.1, 0.2), Color(0.45, 0.6, 0.45), P.RAYAS)
	var bata: Color = d["pijama"]
	var torso: Constructor = c["torso"]
	torso.torno(PackedVector2Array([
		Vector2(0.0, -0.62), Vector2(0.33, -0.62), Vector2(0.36, -0.56), Vector2(0.34, -0.3),
		Vector2(0.33, -0.05), Vector2(0.29, 0.14), Vector2(0.22, 0.27), Vector2(0.13, 0.34), Vector2(0.0, 0.37),
	]), bata, P.LISO, 24)
	torso.toro(Vector3(0, -0.12, 0), 0.335, 0.032, Color(0.95, 0.78, 0.4), P.LISO, 24)
	torso.caja(Vector3(0.0, 0.08, -0.3), Vector3(0.18, 0.34, 0.03), Color(0.72, 0.82, 0.95), P.RAYAS, 0.01)
	for l: float in [-1.0, 1.0]:
		torso.caja(Vector3(0.12 * l, 0.12, -0.29), Vector3(0.08, 0.3, 0.03), bata.lightened(0.15), P.LISO, 0.01, Vector3(0, 0, -0.35 * l))
	# Bastón (mano derecha)
	var ante: Constructor = c["antebrazo_der"]
	ante.tubo(Vector3(0, -0.28, -0.05), Vector3(0, -1.05, -0.05), 0.025, 0.025, Color(0.45, 0.3, 0.2))
	ante.toro(Vector3(0, -0.24, -0.12), 0.07, 0.025, Color(0.45, 0.3, 0.2), P.LISO, 12, 6, Vector3(0, PI * 0.5, 0), PI)
	for pieza in ["pierna_izq", "pierna_der"]:
		(c[pieza] as Constructor).elipsoide(Vector3(0, -0.5, -0.06), Vector3(0.125, 0.075, 0.19), Color(0.5, 0.38, 0.3), P.CUADROS)


static func _boxeador(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var rojo := Color(0.92, 0.22, 0.2)
	cab.toro(Vector3(0, CENTRO_CABEZA + 0.16, 0.0), 0.4, 0.04, rojo, P.LISO, 28, 8, Vector3(-0.1, 0, 0))
	cab.capsula(Vector3(0.1, CENTRO_CABEZA + 0.12, 0.44), 0.26, 0.035, 0.03, rojo, P.LISO, 8, Vector3(1.2, 0, -0.4))
	cab.capsula(Vector3(-0.07, CENTRO_CABEZA + 0.1, 0.45), 0.24, 0.035, 0.03, rojo, P.LISO, 8, Vector3(1.4, 0, 0.5))
	# Ojo morado y tirita
	cab.elipsoide(cara(-0.13, -0.01, -0.001), Vector3(0.085, 0.09, 0.02), Color(0.55, 0.42, 0.75), P.LISO, 14)
	cab.caja(cara(0.2, 0.12, -0.01), Vector3(0.12, 0.04, 0.01), Color(0.95, 0.8, 0.65), P.LISO, 0.01, Vector3(0, 0, 0.5))
	# Pelo de punta
	for k in 5:
		cab.cono(Vector3(-0.16 + k * 0.08, CENTRO_CABEZA + 0.33, 0.05), 0.06, 0.14, Color(0.3, 0.2, 0.15), P.LISO, 8, Vector3(-0.4, 0, -0.3 + k * 0.15))
	for pieza in ["antebrazo_izq", "antebrazo_der"]:
		var a: Constructor = c[pieza]
		a.elipsoide(Vector3(0, -0.32, -0.03), Vector3(0.17, 0.18, 0.19), rojo)
		a.cilindro(Vector3(0, -0.2, 0), 0.11, 0.09, BLANCO, P.LISO, 0.02, 16)
		a.elipsoide(Vector3(0.09, -0.3, -0.12), Vector3(0.055, 0.08, 0.07), rojo.lightened(0.15))
	var torso: Constructor = c["torso"]
	torso.toro(Vector3(0, -0.2, 0), 0.32, 0.06, Color(1.0, 0.85, 0.3), P.LISO, 24, 8)
	torso.cilindro(Vector3(0, -0.2, -0.33), 0.09, 0.04, Color(0.95, 0.95, 1.0), P.LISO, 0.01, 18, Vector3(PI * 0.5, 0, 0))


static func _dino(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var verde: Color = d["pijama"]
	cab.elipsoide(Vector3(0, CENTRO_CABEZA + 0.05, 0.12), Vector3(0.46, 0.43, 0.38), verde, P.LISO, 26)
	cab.elipsoide(Vector3(0, CENTRO_CABEZA + 0.33, -0.17), Vector3(0.27, 0.12, 0.2), verde.lightened(0.05))
	for k in 6:
		var x := -0.15 + k * 0.06
		cab.cono(Vector3(x, CENTRO_CABEZA + 0.24, -0.27 + absf(x) * 0.3), 0.025, 0.07, BLANCO, P.LISO, 6, Vector3(PI, 0, 0))
	for l: float in [-1.0, 1.0]:
		cab.esfera(Vector3(0.14 * l, CENTRO_CABEZA + 0.45, -0.12), 0.065, BLANCO, P.LISO, 12)
		cab.esfera(Vector3(0.14 * l, CENTRO_CABEZA + 0.46, -0.18), 0.03, OSCURO, P.LISO, 8)
		cab.esfera(Vector3(0.07 * l, CENTRO_CABEZA + 0.38, -0.36), 0.018, OSCURO, P.LISO, 6)
	var pua := Color(1.0, 0.6, 0.25)
	for k in 4:
		cab.cono(Vector3(0, CENTRO_CABEZA + 0.44 - k * 0.12, 0.18 + k * 0.09), 0.07, 0.14, pua, P.LISO, 8, Vector3(-0.6 - k * 0.3, 0, 0))
	var torso: Constructor = c["torso"]
	for k in 3:
		torso.cono(Vector3(0, 0.2 - k * 0.17, 0.28), 0.06, 0.13, pua, P.LISO, 8, Vector3(-1.4, 0, 0))
	torso.elipsoide(Vector3(0, -0.08, -0.19), Vector3(0.22, 0.27, 0.13), Color(0.8, 0.93, 0.55), P.RAYAS)
	for k in 8:
		var t := k / 7.0
		torso.esfera(Vector3(0, -0.32 - t * 0.1, 0.27 + t * 0.55), lerpf(0.18, 0.05, t), verde, P.LISO, 12)
	for pieza in ["pierna_izq", "pierna_der"]:
		var p: Constructor = c[pieza]
		p.elipsoide(Vector3(0, -0.5, -0.06), Vector3(0.13, 0.08, 0.19), verde.darkened(0.08))
		for k in 3:
			p.cono(Vector3(-0.06 + k * 0.06, -0.5, -0.24), 0.022, 0.07, BLANCO, P.LISO, 6, Vector3(-PI * 0.5, 0, 0))


static func _rulos(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var pelo := Color(0.55, 0.32, 0.2)
	cab.elipsoide(Vector3(0, CENTRO_CABEZA + 0.08, 0.06), Vector3(0.43, 0.38, 0.36), pelo)
	var colores := [Color(0.5, 0.75, 1.0), Color(1.0, 0.75, 0.4), Color(0.6, 0.9, 0.6), Color(1.0, 0.55, 0.7)]
	for k in 9:
		var a := -1.2 + k * 0.3
		cab.cilindro(Vector3(sin(a) * 0.36, CENTRO_CABEZA + 0.25 + cos(a) * 0.1, 0.05 + absf(sin(a)) * 0.08), 0.075, 0.2, colores[k % 4], P.AGUJEROS, 0.02, 12, Vector3(0, 0, PI * 0.5))
	# Antifaz de dormir en la frente
	cab.caja(cara(0, 0.17, -0.02), Vector3(0.42, 0.1, 0.04), Color(0.4, 0.25, 0.55), P.LISO, 0.04)
	for l: float in [-1.0, 1.0]:
		cab.elipsoide(cara(0.1 * l, 0.17, -0.045), Vector3(0.06, 0.03, 0.01), Color(1.0, 0.85, 0.4), P.LISO, 10)
		# Rodajas de pepino
		cab.cilindro(cara(0.2 * l, -0.02, -0.02), 0.045, 0.012, Color(0.7, 0.9, 0.5), P.LISO, 0.005, 12, Vector3(PI * 0.5, 0, 0))
	var torso: Constructor = c["torso"]
	torso.torno(PackedVector2Array([
		Vector2(0.0, -0.6), Vector2(0.36, -0.6), Vector2(0.38, -0.55), Vector2(0.34, -0.3),
		Vector2(0.32, -0.02), Vector2(0.28, 0.14), Vector2(0.21, 0.27), Vector2(0.13, 0.34), Vector2(0.0, 0.37),
	]), d["pijama"], P.LUNARES, 24)
	torso.toro(Vector3(0, -0.6, 0), 0.36, 0.04, BLANCO, P.LISO, 24, 8)


static func _astronauta(c: Dictionary, d: Dictionary) -> void:
	var cab: Constructor = c["cabeza"]
	var pelo := Color(0.95, 0.7, 0.3)
	for k in 6:
		cab.cono(Vector3(-0.2 + k * 0.08, CENTRO_CABEZA + 0.33, 0.05), 0.07, 0.12, pelo, P.LISO, 8, Vector3(-0.5, 0, -0.3 + k * 0.12))
	var torso: Constructor = c["torso"]
	# Estrellas y un cohete bordado
	for k in 6:
		var a := TAU * k / 6.0
		torso.cilindro(Vector3(sin(a) * 0.28, -0.1 + cos(a * 2.0) * 0.15, cos(a) * 0.28), 0.04, 0.01, Color(1.0, 0.9, 0.35), P.LISO, 0.003, 5, Vector3(PI * 0.5, a, 0))
	torso.capsula(Vector3(0.0, -0.05, -0.31), 0.22, 0.05, 0.03, BLANCO, P.LISO, 10)
	torso.cono(Vector3(0.0, -0.18, -0.31), 0.04, 0.06, Color(1.0, 0.5, 0.2), P.LISO, 8, Vector3(PI, 0, 0))
	# Mochila-cohete (almohada con forma de cohete)
	torso.capsula(Vector3(0, 0.0, 0.33), 0.5, 0.13, 0.11, Color(0.95, 0.95, 1.0), P.LISO, 14)
	torso.cono(Vector3(0, 0.3, 0.33), 0.11, 0.14, Color(0.95, 0.3, 0.3), P.LISO, 12)
	for l: float in [-1.0, 1.0]:
		torso.cono(Vector3(0.12 * l, -0.2, 0.33), 0.05, 0.14, Color(0.95, 0.3, 0.3), P.LISO, 8, Vector3(0, 0, -0.5 * l))


## El casco de pecera del astronauta va aparte porque es transparente.
static func casco_astronauta() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.52
	s.height = 1.0
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.9, 1.0, 0.22)
	m.roughness = 0.05
	m.metallic_specular = 1.0
	m.rim_enabled = true
	m.rim = 0.6
	s.material = m
	return s
