class_name ModelosPersonajes
extends RefCounted
## Modelos de los personajes. Cada personaje son 6 piezas animables:
## torso, cabeza, brazo_izq, brazo_der, pierna_izq, pierna_der.
## Las mallas se generan una vez y se comparten entre todos los que lleven ese pijama.
##
## Medidas (los pies tocan el suelo en y = 0):
##   cuerpo (pivote del torso) en y = 0.95; cabeza a +0.62 del cuerpo;
##   hombros a (±0.29, 0.25) del cuerpo; codos a -0.25 del hombro;
##   caderas a (±0.13, 0.6).

const P := Constructor.Patron
const PIEL := Color(0.98, 0.96, 0.93)
const OSCURO := Color(0.13, 0.1, 0.16)
const CABEZA := Vector3(0.34, 0.31, 0.31)

const PIEZAS := ["torso", "cabeza", "brazo_izq", "brazo_der", "antebrazo_izq", "antebrazo_der", "pierna_izq", "pierna_der"]
const CODO := -0.25

const LISTA := ["dormilon", "caballero", "pato", "abuelo", "boxeador", "dino"]

const DATOS := {
	"dormilon": {
		"nombre": "Dormilón",
		"descripcion": "El de toda la vida: pijama de rayas, gorro de dormir y cero ganas de madrugar.",
		"pijama": Color(0.6, 0.74, 0.98), "patron": P.RAYAS,
	},
	"caballero": {
		"nombre": "Caballero Dormilón",
		"descripcion": "Defiende su cama con un colador por casco. Nadie le ha dicho que no protege nada.",
		"pijama": Color(0.56, 0.62, 0.86), "patron": P.RAYAS,
	},
	"pato": {
		"nombre": "Pato Pesadilla",
		"descripcion": "Pijama de pato y zapatillas de conejo. Cuac primero, almohadazo después.",
		"pijama": Color(0.99, 0.82, 0.24), "patron": P.LISO,
	},
	"abuelo": {
		"nombre": "Abuelo Monigote",
		"descripcion": "Gafas, bigote y batín. Lleva sesenta años ganando guerras de almohadas.",
		"pijama": Color(0.7, 0.82, 0.95), "patron": P.RAYAS,
	},
	"boxeador": {
		"nombre": "Boxeador en Pijama",
		"descripcion": "Guantes puestos y cinta en la frente. Duerme con la guardia alta.",
		"pijama": Color(0.36, 0.52, 0.9), "patron": P.LUNARES,
	},
	"dino": {
		"nombre": "Dino",
		"descripcion": "Pijama de dinosaurio con cola incluida. Ruge en sueños.",
		"pijama": Color(0.46, 0.77, 0.37), "patron": P.LISO,
	},
}

static var _cache: Dictionary = {}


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
	match id:
		"dormilon": _dormilon(c, d)
		"caballero": _caballero(c, d)
		"pato": _pato(c, d)
		"abuelo": _abuelo(c, d)
		"boxeador": _boxeador(c, d)
		"dino": _dino(c, d)
	var resultado := {}
	for pieza in PIEZAS:
		resultado[pieza] = (c[pieza] as Constructor).malla()
	_cache[id] = resultado
	return resultado


# ---------------------------------------------------------------- base común

## Punto sobre la superficie de la cara (la cara mira hacia -Z).
static func cara(x: float, y: float, salida := 0.0) -> Vector3:
	var k := 1.0 - pow(x / CABEZA.x, 2) - pow(y / CABEZA.y, 2)
	return Vector3(x, y, -CABEZA.z * sqrt(maxf(k, 0.0)) - salida)


static func _base(c: Dictionary, d: Dictionary) -> void:
	var pijama: Color = d["pijama"]
	var patron: int = d["patron"]
	var torso: Constructor = c["torso"]
	torso.torno(PackedVector2Array([
		Vector2(0.0, -0.42), Vector2(0.18, -0.415), Vector2(0.26, -0.36), Vector2(0.29, -0.22),
		Vector2(0.285, -0.02), Vector2(0.26, 0.14), Vector2(0.21, 0.27), Vector2(0.13, 0.35),
		Vector2(0.08, 0.4), Vector2(0.0, 0.43),
	]), pijama, patron, 22)
	# Botones del pijama
	for k in 3:
		torso.esfera(Vector3(0, 0.12 - k * 0.15, -0.283 + k * 0.004), 0.022, Color(0.97, 0.97, 1.0))

	var cabeza: Constructor = c["cabeza"]
	cabeza.elipsoide(Vector3.ZERO, CABEZA, PIEL, P.LISO, 24)

	for lado: float in [-1.0, 1.0]:
		# Brazo (del hombro al codo) y antebrazo (del codo a la mano, en coordenadas del codo)
		var brazo: Constructor = c["brazo_der" if lado > 0 else "brazo_izq"]
		brazo.tubo(Vector3(0, 0, 0), Vector3(0, CODO, 0), 0.08, 0.075, pijama, patron)
		var ante: Constructor = c["antebrazo_der" if lado > 0 else "antebrazo_izq"]
		ante.tubo(Vector3(0, 0.0, 0), Vector3(0, -0.19, 0), 0.075, 0.07, pijama, patron)
		ante.toro(Vector3(0, -0.22, 0), 0.068, 0.018, pijama.lightened(0.25))
		ante.esfera(Vector3(0, -0.29, 0), 0.09, PIEL)
		var pierna: Constructor = c["pierna_der" if lado > 0 else "pierna_izq"]
		pierna.tubo(Vector3(0, 0.02, 0), Vector3(0, -0.45, 0), 0.105, 0.085, pijama, patron)
		pierna.elipsoide(Vector3(0, -0.5, -0.05), Vector3(0.1, 0.065, 0.15), PIEL)


static func _cara(cabeza: Constructor, estilo := "dormido") -> void:
	for lado: float in [-1.0, 1.0]:
		var ojo := cara(0.11 * lado, 0.03, -0.006)
		cabeza.elipsoide(ojo, Vector3(0.042, 0.056, 0.026), OSCURO)
		cabeza.esfera(ojo + Vector3(0.013, 0.02, -0.022), 0.013, Color(1, 1, 1), P.LISO, 8)
		match estilo:
			"dormido":
				# Párpado caído: ojos medio cerrados
				cabeza.elipsoide(cara(0.11 * lado, 0.068, -0.008), Vector3(0.06, 0.036, 0.03), PIEL.darkened(0.08))
			"enfadado":
				cabeza.tubo(cara(0.06 * lado, 0.12, -0.012), cara(0.17 * lado, 0.15, -0.006), 0.016, 0.014, OSCURO)
			"cejas_grises":
				cabeza.tubo(cara(0.05 * lado, 0.13, -0.014), cara(0.18 * lado, 0.12, -0.008), 0.026, 0.022, Color(0.86, 0.86, 0.88))
		cabeza.elipsoide(cara(0.2 * lado, -0.07, -0.004), Vector3(0.055, 0.03, 0.014), Color(1.0, 0.72, 0.76))
	cabeza.elipsoide(cara(0.0, -0.135, -0.004), Vector3(0.045, 0.022, 0.016), Color(0.42, 0.14, 0.18))


# ---------------------------------------------------------------- personajes

static func _dormilon(c: Dictionary, d: Dictionary) -> void:
	var cabeza: Constructor = c["cabeza"]
	_cara(cabeza, "dormido")
	# Gorro de dormir que cae hacia atrás
	var gorro := Color(0.38, 0.52, 0.92)
	cabeza.toro(Vector3(0, 0.19, 0.04), 0.265, 0.05, Color(0.97, 0.97, 1.0), P.LISO, 24, 8, Vector3(-0.35, 0, 0))
	for k in 8:
		var t := k / 7.0
		var pos := Vector3(0.04 * t, 0.24 + 0.22 * sin(t * 1.6), 0.06 + 0.34 * t * t)
		cabeza.esfera(pos, lerpf(0.25, 0.06, t), gorro, P.RAYAS)
	cabeza.esfera(Vector3(0.05, 0.36, 0.48), 0.08, Color(1, 1, 1))


static func _caballero(c: Dictionary, d: Dictionary) -> void:
	var cabeza: Constructor = c["cabeza"]
	_cara(cabeza, "dormido")
	var metal := Color(0.76, 0.79, 0.85)
	# Colador por casco: cúpula con agujeros, borde y asas
	var perfil := PackedVector2Array()
	for k in 9:
		var a := PI * 0.5 * k / 8.0
		perfil.append(Vector2(cos(a) * 0.36, sin(a) * 0.33))
	cabeza.empujar(Constructor.en(Vector3(0, 0.06, 0.02), Vector3(-0.12, 0, 0)))
	cabeza.torno(perfil, metal, P.AGUJEROS, 26)
	cabeza.toro(Vector3(0, 0.0, 0), 0.36, 0.028, metal.darkened(0.1), P.LISO, 26)
	for lado: float in [-1.0, 1.0]:
		cabeza.toro(Vector3(0.4 * lado, 0.06, 0), 0.06, 0.016, metal.darkened(0.2), P.LISO, 14, 6, Vector3(0, 0, PI * 0.5))
	cabeza.esfera(Vector3(0, 0.34, 0), 0.04, metal.darkened(0.2))
	cabeza.sacar()
	# Hombreras de cacerola
	for pieza in ["brazo_izq", "brazo_der"]:
		var brazo: Constructor = c[pieza]
		brazo.elipsoide(Vector3(0, 0.02, 0), Vector3(0.13, 0.09, 0.13), metal)


static func _pato(c: Dictionary, d: Dictionary) -> void:
	var cabeza: Constructor = c["cabeza"]
	var amarillo: Color = d["pijama"]
	_cara(cabeza, "dormido")
	# Capucha: elipsoide más grande y retrasado, así la cara asoma por delante
	cabeza.elipsoide(Vector3(0, 0.05, 0.11), Vector3(0.39, 0.37, 0.33), amarillo, P.LISO, 24)
	cabeza.elipsoide(Vector3(0, 0.31, -0.13), Vector3(0.15, 0.05, 0.13), Color(1.0, 0.55, 0.15))
	cabeza.elipsoide(Vector3(0, 0.27, -0.13), Vector3(0.13, 0.035, 0.11), Color(0.95, 0.45, 0.1))
	for lado: float in [-1.0, 1.0]:
		cabeza.esfera(Vector3(0.14 * lado, 0.36, -0.06), 0.065, Color(1, 1, 1))
		cabeza.esfera(Vector3(0.14 * lado, 0.37, -0.115), 0.03, OSCURO)
	cabeza.cono(Vector3(0, 0.44, 0.02), 0.05, 0.12, amarillo, P.LISO, 10, Vector3(-0.4, 0, 0))
	# Colita de pato
	var torso: Constructor = c["torso"]
	torso.cono(Vector3(0, -0.22, 0.31), 0.12, 0.2, amarillo.darkened(0.05), P.LISO, 12, Vector3(1.9, 0, 0))
	torso.elipsoide(Vector3(0, -0.05, -0.2), Vector3(0.2, 0.25, 0.1), Color(1.0, 0.95, 0.75))
	# Zapatillas de conejo rosas
	for pieza in ["pierna_izq", "pierna_der"]:
		var pierna: Constructor = c[pieza]
		pierna.elipsoide(Vector3(0, -0.49, -0.06), Vector3(0.13, 0.085, 0.19), Color(1.0, 0.72, 0.82))
		for lado: float in [-1.0, 1.0]:
			pierna.capsula(Vector3(0.05 * lado, -0.37, -0.14), 0.18, 0.03, 0.035, Color(1.0, 0.8, 0.88), P.LISO, 8, Vector3(0.5, 0, 0.3 * lado))
			pierna.esfera(Vector3(0.045 * lado, -0.44, -0.22), 0.018, OSCURO, P.LISO, 6)
		pierna.esfera(Vector3(0, -0.47, -0.25), 0.025, Color(1.0, 0.45, 0.6), P.LISO, 8)


static func _abuelo(c: Dictionary, d: Dictionary) -> void:
	var cabeza: Constructor = c["cabeza"]
	_cara(cabeza, "cejas_grises")
	var canas := Color(0.88, 0.88, 0.9)
	for lado: float in [-1.0, 1.0]:
		cabeza.elipsoide(Vector3(0.3 * lado, 0.05, 0.08), Vector3(0.09, 0.13, 0.17), canas)
		cabeza.elipsoide(Vector3(0.26 * lado, 0.16, 0.14), Vector3(0.07, 0.07, 0.1), canas)
		# Gafas redondas
		cabeza.toro(cara(0.11 * lado, 0.03, -0.03), 0.075, 0.013, Color(0.25, 0.2, 0.18), P.LISO, 18, 6, Vector3(PI * 0.5, 0, 0))
		cabeza.tubo(cara(0.185 * lado, 0.05, -0.02), Vector3(0.32 * lado, 0.06, -0.02), 0.012, 0.012, Color(0.25, 0.2, 0.18), P.LISO, 6)
		# Bigote
		cabeza.elipsoide(cara(0.055 * lado, -0.085, -0.025), Vector3(0.07, 0.03, 0.03), Color(0.96, 0.96, 0.97), P.LISO, 12, Vector3(0, 0, -0.35 * lado))
	cabeza.tubo(cara(-0.035, 0.035, -0.035), cara(0.035, 0.035, -0.035), 0.012, 0.012, Color(0.25, 0.2, 0.18), P.LISO, 6)
	cabeza.elipsoide(cara(0.0, -0.03, -0.02), Vector3(0.045, 0.05, 0.045), Color(1.0, 0.85, 0.82))
	# Batín granate con cinturón
	var bata := Color(0.62, 0.24, 0.3)
	var torso: Constructor = c["torso"]
	torso.torno(PackedVector2Array([
		Vector2(0.0, -0.6), Vector2(0.3, -0.6), Vector2(0.335, -0.56), Vector2(0.315, -0.3),
		Vector2(0.3, -0.05), Vector2(0.275, 0.14), Vector2(0.22, 0.28), Vector2(0.14, 0.35),
		Vector2(0.09, 0.39), Vector2(0.0, 0.41),
	]), bata, P.LISO, 22)
	torso.toro(Vector3(0, -0.12, 0), 0.31, 0.03, Color(0.9, 0.75, 0.4), P.LISO, 24)
	torso.elipsoide(Vector3(0.1, -0.18, -0.3), Vector3(0.04, 0.08, 0.03), Color(0.9, 0.75, 0.4))
	torso.caja(Vector3(0.0, 0.05, -0.29), Vector3(0.16, 0.36, 0.03), Color(0.72, 0.82, 0.95), P.RAYAS, 0.01)
	for pieza in ["brazo_izq", "brazo_der"]:
		var brazo: Constructor = c[pieza]
		brazo.tubo(Vector3(0, 0.0, 0), Vector3(0, CODO, 0), 0.095, 0.09, bata)
	for pieza in ["antebrazo_izq", "antebrazo_der"]:
		var ante: Constructor = c[pieza]
		ante.tubo(Vector3(0, 0.0, 0), Vector3(0, -0.13, 0), 0.09, 0.085, bata)
		ante.toro(Vector3(0, -0.15, 0), 0.085, 0.025, Color(0.9, 0.75, 0.4))
	for pieza in ["pierna_izq", "pierna_der"]:
		var pierna: Constructor = c[pieza]
		pierna.elipsoide(Vector3(0, -0.5, -0.06), Vector3(0.115, 0.07, 0.17), Color(0.45, 0.3, 0.22))


static func _boxeador(c: Dictionary, d: Dictionary) -> void:
	var cabeza: Constructor = c["cabeza"]
	_cara(cabeza, "enfadado")
	var rojo := Color(0.92, 0.22, 0.2)
	cabeza.toro(Vector3(0, 0.13, 0.0), 0.33, 0.035, rojo, P.LISO, 26, 8, Vector3(-0.12, 0, 0))
	cabeza.capsula(Vector3(0.08, 0.1, 0.38), 0.22, 0.03, 0.025, rojo, P.LISO, 8, Vector3(1.2, 0, -0.4))
	cabeza.capsula(Vector3(-0.06, 0.08, 0.39), 0.2, 0.03, 0.025, rojo, P.LISO, 8, Vector3(1.4, 0, 0.5))
	for pieza in ["antebrazo_izq", "antebrazo_der"]:
		var ante: Constructor = c[pieza]
		ante.elipsoide(Vector3(0, -0.33, -0.02), Vector3(0.15, 0.16, 0.17), rojo)
		ante.cilindro(Vector3(0, -0.21, 0), 0.1, 0.08, Color(0.97, 0.97, 1.0), P.LISO, 0.02, 16)
		ante.elipsoide(Vector3(0.08, -0.31, -0.1), Vector3(0.05, 0.07, 0.06), rojo.lightened(0.15))


static func _dino(c: Dictionary, d: Dictionary) -> void:
	var cabeza: Constructor = c["cabeza"]
	var verde: Color = d["pijama"]
	_cara(cabeza, "dormido")
	cabeza.elipsoide(Vector3(0, 0.05, 0.11), Vector3(0.39, 0.37, 0.33), verde, P.LISO, 24)
	# Hocico del dino sobre la frente, con dientes
	cabeza.elipsoide(Vector3(0, 0.29, -0.14), Vector3(0.22, 0.1, 0.17), verde.lightened(0.05))
	for k in 5:
		var x := -0.12 + k * 0.06
		cabeza.cono(Vector3(x, 0.21, -0.23 + absf(x) * 0.3), 0.025, 0.06, Color(1, 1, 1), P.LISO, 6, Vector3(PI, 0, 0))
	for lado: float in [-1.0, 1.0]:
		cabeza.esfera(Vector3(0.12 * lado, 0.39, -0.1), 0.055, Color(1, 1, 1))
		cabeza.esfera(Vector3(0.12 * lado, 0.4, -0.145), 0.025, OSCURO)
		cabeza.esfera(Vector3(0.06 * lado, 0.33, -0.3), 0.015, OSCURO, P.LISO, 6)
	# Púas en la espalda
	var pua := Color(1.0, 0.62, 0.25)
	for k in 4:
		cabeza.cono(Vector3(0, 0.38 - k * 0.1, 0.16 + k * 0.08), 0.06, 0.12, pua, P.LISO, 8, Vector3(-0.6 - k * 0.3, 0, 0))
	var torso: Constructor = c["torso"]
	for k in 4:
		torso.cono(Vector3(0, 0.25 - k * 0.16, 0.25 + 0.02 * k), 0.06, 0.13, pua, P.LISO, 8, Vector3(-1.4, 0, 0))
	torso.elipsoide(Vector3(0, -0.08, -0.17), Vector3(0.21, 0.27, 0.13), Color(0.78, 0.92, 0.55))
	# Cola: bolas cada vez más pequeñas hacia atrás
	for k in 7:
		var t := k / 6.0
		torso.esfera(Vector3(0, -0.32 - t * 0.12, 0.25 + t * 0.5), lerpf(0.17, 0.05, t), verde)
	torso.cono(Vector3(0, -0.45, 0.8), 0.05, 0.1, pua, P.LISO, 8, Vector3(1.6, 0, 0))
	for pieza in ["pierna_izq", "pierna_der"]:
		var pierna: Constructor = c[pieza]
		pierna.elipsoide(Vector3(0, -0.5, -0.06), Vector3(0.12, 0.075, 0.17), verde.darkened(0.08))
		for k in 3:
			pierna.cono(Vector3(-0.06 + k * 0.06, -0.5, -0.22), 0.022, 0.06, Color(1, 1, 1), P.LISO, 6, Vector3(-PI * 0.5, 0, 0))
	for pieza in ["antebrazo_izq", "antebrazo_der"]:
		var ante: Constructor = c[pieza]
		ante.esfera(Vector3(0, -0.29, 0), 0.095, verde.darkened(0.05))
