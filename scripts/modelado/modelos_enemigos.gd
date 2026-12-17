class_name ModelosEnemigos
extends RefCounted
## Modelos de los enemigos. De momento, el Hombre del Saco.
##
## Medidas del Hombre del Saco (pies en y = 0, mide unos 2,6 m):
##   cadera (pivote del torso) en y = 1.0; cuello a +1.08 del torso;
##   hombros a (±0.5, 0.85) del torso; caderas de las piernas a (±0.2, 1.0).

const P := Constructor.Patron
const ABRIGO := Color(0.42, 0.33, 0.27)
const PIEL := Color(0.72, 0.75, 0.62)
const OSCURO := Color(0.13, 0.1, 0.16)
const SACO := Color(0.78, 0.66, 0.45)

static var _cache: Dictionary = {}


static func hombre_del_saco() -> Dictionary:
	if _cache.has("saco"):
		return _cache["saco"]
	var piezas := {}
	for k in ["torso", "cabeza", "brazo_izq", "brazo_der", "pierna_izq", "pierna_der", "saco", "farol"]:
		piezas[k] = Constructor.new()

	# Abrigo largo y raído, con remiendos y una cuerda por cinturón
	var t: Constructor = piezas["torso"]
	t.torno(PackedVector2Array([
		Vector2(0.0, -0.78), Vector2(0.56, -0.78), Vector2(0.58, -0.7), Vector2(0.52, -0.4),
		Vector2(0.47, 0.1), Vector2(0.46, 0.45), Vector2(0.42, 0.72), Vector2(0.32, 0.92),
		Vector2(0.18, 1.03), Vector2(0.0, 1.08),
	]), ABRIGO, P.LISO, 22)
	t.toro(Vector3(0, 0.12, 0), 0.47, 0.035, Color(0.6, 0.5, 0.35), P.LISO, 24, 6)
	t.caja(Vector3(0.22, -0.25, -0.45), Vector3(0.2, 0.22, 0.04), Color(0.55, 0.45, 0.6), P.CUADROS, 0.02, Vector3(0, -0.4, 0.2))
	t.caja(Vector3(-0.3, 0.45, -0.38), Vector3(0.16, 0.18, 0.04), Color(0.35, 0.5, 0.45), P.CUADROS, 0.02, Vector3(0, 0.5, -0.3))
	for k in 4:
		t.esfera(Vector3(0, 0.6 - k * 0.28, -0.465 + k * 0.012), 0.035, Color(0.85, 0.75, 0.45), P.LISO, 8)
	# Bufanda
	t.toro(Vector3(0, 0.98, -0.02), 0.2, 0.08, Color(0.6, 0.18, 0.2), P.RAYAS, 20, 8)
	t.capsula(Vector3(0.12, 0.75, -0.28), 0.4, 0.07, 0.06, Color(0.6, 0.18, 0.2), P.RAYAS, 10, Vector3(0.3, 0, 0.2))

	# Cabeza: narizota, ojos amarillos que brillan, barba desaliñada y sombrero
	var c: Constructor = piezas["cabeza"]
	c.elipsoide(Vector3(0, 0.28, -0.03), Vector3(0.3, 0.34, 0.3), PIEL, P.LISO, 22)
	c.elipsoide(Vector3(0, 0.24, -0.33), Vector3(0.09, 0.13, 0.14), PIEL.darkened(0.08), P.LISO, 14, Vector3(0.4, 0, 0))
	c.esfera(Vector3(0.0, 0.14, -0.4), 0.05, PIEL.darkened(0.12), P.LISO, 10)
	for lado: float in [-1.0, 1.0]:
		c.elipsoide(Vector3(0.12 * lado, 0.36, -0.25), Vector3(0.06, 0.045, 0.04), Color(1.0, 0.92, 0.35))
		c.esfera(Vector3(0.12 * lado, 0.36, -0.285), 0.02, OSCURO, P.LISO, 8)
		c.tubo(Vector3(0.04 * lado, 0.44, -0.27), Vector3(0.2 * lado, 0.47, -0.22), 0.03, 0.022, OSCURO)
		c.elipsoide(Vector3(0.3 * lado, 0.28, 0.0), Vector3(0.05, 0.09, 0.06), PIEL.darkened(0.05))
	# Sonrisa torcida con dientes
	c.elipsoide(Vector3(0, 0.07, -0.25), Vector3(0.14, 0.035, 0.06), Color(0.3, 0.1, 0.12), P.LISO, 14, Vector3(0, 0, 0.12))
	for k in 4:
		c.caja(Vector3(-0.07 + k * 0.045, 0.085, -0.29), Vector3(0.03, 0.03, 0.02), Color(0.95, 0.92, 0.75), P.LISO, 0.006)
	# Barba
	for k in 7:
		var a := -0.9 + k * 0.3
		c.cono(Vector3(sin(a) * 0.22, -0.02, -0.14 + absf(sin(a)) * 0.1), 0.07, 0.22, Color(0.32, 0.3, 0.3), P.LISO, 8, Vector3(PI + 0.2, 0, sin(a) * 0.5))
	# Sombrero de ala ancha, algo caído
	c.empujar(Constructor.en(Vector3(0, 0.56, 0.02), Vector3(-0.12, 0, 0.08)))
	c.cilindro(Vector3.ZERO, 0.58, 0.05, Color(0.22, 0.18, 0.18), P.LISO, 0.02, 28)
	c.torno(PackedVector2Array([Vector2(0, 0.0), Vector2(0.33, 0.0), Vector2(0.3, 0.3), Vector2(0.24, 0.42), Vector2(0.0, 0.44)]), Color(0.25, 0.2, 0.2), P.LISO, 22)
	c.toro(Vector3(0, 0.07, 0), 0.325, 0.03, Color(0.55, 0.15, 0.2), P.LISO, 22, 6)
	c.sacar()

	# Brazos largos con manazas (el izquierdo lleva el farol)
	for lado: float in [-1.0, 1.0]:
		var b: Constructor = piezas["brazo_der" if lado > 0 else "brazo_izq"]
		b.tubo(Vector3(0, 0, 0), Vector3(0, -0.8, 0), 0.13, 0.11, ABRIGO)
		b.toro(Vector3(0, -0.84, 0), 0.11, 0.035, ABRIGO.darkened(0.2), P.LISO, 14, 6)
		b.elipsoide(Vector3(0, -1.0, -0.02), Vector3(0.14, 0.15, 0.1), PIEL)
		for k in 4:
			b.capsula(Vector3(-0.08 + k * 0.055, -1.15, -0.03), 0.16, 0.025, 0.022, PIEL, P.LISO, 6, Vector3(0.2, 0, 0))
		b.capsula(Vector3(-0.12 * lado, -1.0, -0.08), 0.14, 0.03, 0.025, PIEL, P.LISO, 6, Vector3(0.5, 0, 0.7 * lado))

	# Piernas cortas bajo el abrigo y botazas
	for lado: float in [-1.0, 1.0]:
		var pi: Constructor = piezas["pierna_der" if lado > 0 else "pierna_izq"]
		pi.tubo(Vector3(0, 0, 0), Vector3(0, -0.72, 0), 0.13, 0.11, Color(0.28, 0.27, 0.32))
		pi.elipsoide(Vector3(0, -0.88, -0.08), Vector3(0.16, 0.12, 0.27), Color(0.3, 0.22, 0.16))
		pi.toro(Vector3(0, -0.78, 0), 0.12, 0.03, Color(0.3, 0.22, 0.16), P.LISO, 12, 6)

	# El saco: arpillera con remiendo y la boca atada
	var s: Constructor = piezas["saco"]
	s.torno(PackedVector2Array([
		Vector2(0, -0.55), Vector2(0.32, -0.52), Vector2(0.46, -0.3), Vector2(0.5, 0.0),
		Vector2(0.44, 0.3), Vector2(0.26, 0.5), Vector2(0.1, 0.6), Vector2(0.12, 0.72), Vector2(0.0, 0.76),
	]), SACO, P.CUADROS, 18)
	s.toro(Vector3(0, 0.6, 0), 0.11, 0.025, Color(0.5, 0.38, 0.25), P.LISO, 12, 6)
	s.caja(Vector3(0.2, 0.0, -0.44), Vector3(0.2, 0.2, 0.04), SACO.darkened(0.2), P.LISO, 0.02, Vector3(0.1, 0.3, 0))

	# Farol
	var f: Constructor = piezas["farol"]
	f.cilindro(Vector3(0, 0.0, 0), 0.1, 0.04, Color(0.25, 0.25, 0.28), P.LISO, 0.01, 12)
	f.cilindro(Vector3(0, 0.14, 0), 0.085, 0.24, Color(1.0, 0.85, 0.45), P.LISO, 0.02, 12)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		f.tubo(Vector3(cos(a) * 0.09, 0.02, sin(a) * 0.09), Vector3(cos(a) * 0.09, 0.27, sin(a) * 0.09), 0.012, 0.012, Color(0.25, 0.25, 0.28), P.LISO, 5)
	f.cono(Vector3(0, 0.33, 0), 0.11, 0.12, Color(0.25, 0.25, 0.28), P.LISO, 12)
	f.toro(Vector3(0, 0.43, 0), 0.06, 0.012, Color(0.25, 0.25, 0.28), P.LISO, 12, 5, Vector3(PI * 0.5, 0, 0))

	var mallas := {}
	for k in piezas:
		mallas[k] = (piezas[k] as Constructor).malla()
	_cache["saco"] = mallas
	return mallas
