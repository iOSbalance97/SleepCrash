class_name ModelosObjetos
extends RefCounted
## Modelos de armas, objetos y decorados pequeños.
## Las armas tienen la empuñadura en el origen y se alargan hacia +Y,
## así el personaje las coge por el mango.

const P := Constructor.Patron
const OSCURO := Color(0.13, 0.1, 0.16)
const MADERA := Color(0.72, 0.5, 0.3)

const ARMAS := ["almohada", "almohada_mazo", "sarten", "rodillo", "maza_despertador", "lanzaosos", "zapatilla", "cojin"]
const OBJETOS := ["cafe", "energetica", "despertador", "oveja", "caja_musica", "leche", "antifaz", "colchon"]

const DATOS := {
	"almohada": {"nombre": "Almohada", "tipo": "Cuerpo a cuerpo", "detalle": "8 de sueño por golpe. Rápida y siempre contigo."},
	"almohada_mazo": {"nombre": "Almohada-mazo", "tipo": "Cuerpo a cuerpo", "detalle": "20 de sueño. Lenta, pero manda a volar."},
	"sarten": {"nombre": "Sartén de hierro", "tipo": "Cuerpo a cuerpo", "detalle": "25 de sueño y aturde 1 s con un ¡PUM!"},
	"rodillo": {"nombre": "Rodillo de cocina", "tipo": "Cuerpo a cuerpo", "detalle": "14 de sueño en barrido: puede dar a varios."},
	"maza_despertador": {"nombre": "Maza despertador", "tipo": "Cuerpo a cuerpo", "detalle": "15 de sueño. El timbre invierte los controles 2 s."},
	"lanzaosos": {"nombre": "Lanzaosos", "tipo": "Distancia", "detalle": "30 de sueño en área. 3 peluches por recarga."},
	"zapatilla": {"nombre": "Zapatilla de conejo", "tipo": "Arrojadiza", "detalle": "12 de sueño y vuelve como un bumerán."},
	"cojin": {"nombre": "Cojín de sofá", "tipo": "Escudo", "detalle": "Para golpes de frente. Aguanta 5."},
	"cafe": {"nombre": "Café", "tipo": "Objeto", "detalle": "Quita 40 de sueño y da velocidad 5 s."},
	"energetica": {"nombre": "Bebida energética", "tipo": "Objeto", "detalle": "No te entra sueño durante 4 s."},
	"despertador": {"nombre": "Despertador de bolsillo", "tipo": "Objeto", "detalle": "Te despierta una vez cuando te iban a dormir."},
	"oveja": {"nombre": "Oveja contadora", "tipo": "Objeto", "detalle": "Persigue al más cercano y hace ¡bee!: 25 de sueño."},
	"caja_musica": {"nombre": "Caja de música", "tipo": "Trampa", "detalle": "Toca una nana: +5 de sueño por segundo cerca."},
	"leche": {"nombre": "Leche calentita", "tipo": "Objeto", "detalle": "Deja un charco que resbala y da sueño."},
	"antifaz": {"nombre": "Antifaz", "tipo": "Objeto", "detalle": "Tapa la pantalla del rival 3 s."},
	"colchon": {"nombre": "Colchón hinchable", "tipo": "Objeto", "detalle": "Trampolín para escapar por los aires."},
}

static var _cache: Dictionary = {}


static func malla(id: String) -> ArrayMesh:
	if _cache.has(id):
		return _cache[id]
	var c := Constructor.new()
	match id:
		"almohada": _almohada(c)
		"almohada_mazo": _almohada_mazo(c)
		"sarten": _sarten(c)
		"rodillo": _rodillo(c)
		"maza_despertador": _maza_despertador(c)
		"lanzaosos": _lanzaosos(c)
		"zapatilla": _zapatilla(c)
		"cojin": _cojin(c)
		"cafe": _cafe(c)
		"energetica": _energetica(c)
		"despertador": _despertador(c, Color(0.35, 0.6, 0.95), 0.12)
		"oveja": _oveja(c)
		"caja_musica": _caja_musica(c)
		"leche": _leche(c)
		"antifaz": _antifaz(c)
		"colchon": _colchon(c)
		"saco": _saco(c)
		"caja_juguetes": _caja_juguetes(c)
		"osito": _osito(c, Color(0.72, 0.5, 0.32), 1.0)
		"pelota": _pelota(c)
		"bloque": c.caja(Vector3(0, 0.13, 0), Vector3(0.26, 0.26, 0.26), Color(0.95, 0.4, 0.35), P.LISO, 0.03)
		_: c.esfera(Vector3.ZERO, 0.2, Color(1, 0, 1))
	var m := c.malla()
	_cache[id] = m
	return m


static func nombre(id: String) -> String:
	return DATOS[id]["nombre"] if DATOS.has(id) else id


# ---------------------------------------------------------------- armas

static func _almohada(c: Constructor) -> void:
	# Almohada blandita con funda de rayas, cogida por una esquina
	c.caja(Vector3(0, 0.32, 0), Vector3(0.46, 0.66, 0.17), Color(0.95, 0.96, 1.0), P.RAYAS, 0.085, Vector3(0, 0, 0))
	c.elipsoide(Vector3(0, 0.32, 0), Vector3(0.2, 0.28, 0.11), Color(0.95, 0.96, 1.0))
	for esquina: Vector3 in [Vector3(-0.22, 0.64, 0), Vector3(0.22, 0.64, 0), Vector3(0.22, 0.0, 0), Vector3(-0.22, 0.0, 0)]:
		c.esfera(esquina, 0.04, Color(0.7, 0.8, 1.0), P.LISO, 8)


static func _almohada_mazo(c: Constructor) -> void:
	c.tubo(Vector3(0, -0.08, 0), Vector3(0, 0.72, 0), 0.035, 0.032, MADERA)
	c.caja(Vector3(0, 0.82, 0), Vector3(0.62, 0.3, 0.3), Color(0.98, 0.9, 0.95), P.CUADROS, 0.12)
	c.elipsoide(Vector3(0, 0.82, 0), Vector3(0.27, 0.15, 0.15), Color(0.98, 0.9, 0.95))
	for x: float in [-0.16, 0.16]:
		c.toro(Vector3(x, 0.82, 0), 0.15, 0.018, Color(0.85, 0.35, 0.45), P.LISO, 16, 6, Vector3(0, 0, PI * 0.5))
	c.toro(Vector3(0, 0.05, 0), 0.04, 0.012, Color(0.85, 0.35, 0.45), P.LISO, 12, 6)


static func _sarten(c: Constructor) -> void:
	c.tubo(Vector3(0, -0.05, 0), Vector3(0, 0.32, 0), 0.035, 0.03, Color(0.25, 0.2, 0.2))
	c.toro(Vector3(0, -0.03, 0), 0.03, 0.01, Color(0.6, 0.6, 0.65), P.LISO, 10, 6, Vector3(PI * 0.5, 0, 0))
	# La sartén: un torno con fondo plano y borde, mirando hacia +Z
	c.empujar(Constructor.en(Vector3(0, 0.58, 0), Vector3(PI * 0.5, 0, 0)))
	c.torno(PackedVector2Array([
		Vector2(0.0, -0.03), Vector2(0.2, -0.03), Vector2(0.24, 0.0), Vector2(0.26, 0.05),
		Vector2(0.245, 0.06), Vector2(0.22, 0.02), Vector2(0.2, 0.0), Vector2(0.0, 0.0),
	]), Color(0.26, 0.26, 0.3), P.LISO, 26)
	c.cilindro(Vector3(0, 0.002, 0), 0.19, 0.008, Color(0.36, 0.36, 0.42), P.LISO, 0.003, 24)
	c.sacar()


static func _rodillo(c: Constructor) -> void:
	c.tubo(Vector3(0, -0.04, 0), Vector3(0, 0.14, 0), 0.03, 0.03, MADERA.darkened(0.15))
	c.cilindro(Vector3(0, 0.45, 0), 0.075, 0.56, MADERA, P.LISO, 0.03)
	c.tubo(Vector3(0, 0.75, 0), Vector3(0, 0.92, 0), 0.03, 0.03, MADERA.darkened(0.15))
	for y: float in [0.18, 0.72]:
		c.toro(Vector3(0, y, 0), 0.06, 0.012, Color(0.9, 0.3, 0.3), P.LISO, 14, 6)


static func _despertador(c: Constructor, color: Color, r: float) -> void:
	# Despertador clásico de campanas (mirando hacia -Z)
	c.empujar(Constructor.en(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)))
	c.cilindro(Vector3.ZERO, r, r * 0.6, color, P.LISO, r * 0.2, 24)
	c.cilindro(Vector3(0, -r * 0.31, 0), r * 0.82, 0.01, Color(0.98, 0.97, 0.92), P.LISO, 0.004, 24)
	c.sacar()
	c.tubo(Vector3(0, 0, -r * 0.34), Vector3(0, r * 0.55, -r * 0.34), 0.008, 0.006, OSCURO, P.LISO, 6)
	c.tubo(Vector3(0, 0, -r * 0.34), Vector3(r * 0.4, -r * 0.1, -r * 0.34), 0.008, 0.006, OSCURO, P.LISO, 6)
	for lado: float in [-1.0, 1.0]:
		c.elipsoide(Vector3(r * 0.62 * lado, r * 0.98, 0), Vector3(r * 0.42, r * 0.3, r * 0.42), Color(0.95, 0.8, 0.3), P.LISO, 14, Vector3(0, 0, -0.5 * lado))
		c.tubo(Vector3(r * 0.6 * lado, -r * 0.8, 0), Vector3(r * 0.85 * lado, -r * 1.2, 0), r * 0.08, r * 0.06, OSCURO, P.LISO, 6)
	c.tubo(Vector3(0, r * 1.05, 0), Vector3(0, r * 1.35, 0), r * 0.06, r * 0.05, OSCURO, P.LISO, 6)


static func _maza_despertador(c: Constructor) -> void:
	c.tubo(Vector3(0, -0.06, 0), Vector3(0, 0.62, 0), 0.032, 0.03, MADERA.darkened(0.2))
	c.empujar(Constructor.en(Vector3(0, 0.82, 0)))
	_despertador(c, Color(0.92, 0.25, 0.25), 0.2)
	c.sacar()


static func _lanzaosos(c: Constructor) -> void:
	var tubo := Color(0.45, 0.55, 0.32)
	# Bazuca apoyada en vertical: el tubo sube y el oso asoma por arriba
	c.cilindro(Vector3(0, 0.42, 0.0), 0.12, 0.95, tubo, P.LISO, 0.03, 22)
	for y: float in [0.0, 0.42, 0.86]:
		c.toro(Vector3(0, y, 0), 0.125, 0.022, Color(0.85, 0.68, 0.3), P.LISO, 22)
	c.toro(Vector3(0, 0.9, 0), 0.1, 0.02, OSCURO, P.LISO, 22)
	c.caja(Vector3(0, 0.12, -0.16), Vector3(0.06, 0.18, 0.08), MADERA, P.LISO, 0.02, Vector3(0.3, 0, 0))
	c.caja(Vector3(0, 0.5, -0.15), Vector3(0.05, 0.06, 0.1), OSCURO, P.LISO, 0.015)
	c.empujar(Constructor.en(Vector3(0, 0.98, 0), Vector3(0, 0, 0), Vector3.ONE * 0.55))
	_osito(c, Color(0.72, 0.5, 0.32), 1.0, true)
	c.sacar()


static func _zapatilla(c: Constructor) -> void:
	var rosa := Color(1.0, 0.72, 0.82)
	c.empujar(Constructor.en(Vector3(0, 0.15, 0), Vector3(-PI * 0.5, 0, 0)))
	c.elipsoide(Vector3(0, 0, 0), Vector3(0.13, 0.085, 0.2), rosa)
	c.elipsoide(Vector3(0, 0.05, 0.06), Vector3(0.09, 0.03, 0.1), Color(0.98, 0.95, 0.96))
	for lado: float in [-1.0, 1.0]:
		c.capsula(Vector3(0.05 * lado, 0.12, -0.08), 0.2, 0.03, 0.035, Color(1.0, 0.82, 0.9), P.LISO, 8, Vector3(0.5, 0, 0.3 * lado))
		c.esfera(Vector3(0.045 * lado, 0.06, -0.16), 0.018, OSCURO, P.LISO, 6)
	c.esfera(Vector3(0, 0.035, -0.2), 0.025, Color(1.0, 0.45, 0.6), P.LISO, 8)
	c.sacar()


static func _cojin(c: Constructor) -> void:
	c.caja(Vector3(0, 0.3, 0), Vector3(0.58, 0.58, 0.2), Color(0.95, 0.65, 0.35), P.CUADROS, 0.09)
	c.elipsoide(Vector3(0, 0.3, 0), Vector3(0.25, 0.25, 0.12), Color(0.95, 0.65, 0.35))
	c.esfera(Vector3(0, 0.3, -0.12), 0.035, Color(0.85, 0.4, 0.25), P.LISO, 8)
	c.esfera(Vector3(0, 0.3, 0.12), 0.035, Color(0.85, 0.4, 0.25), P.LISO, 8)


# ---------------------------------------------------------------- objetos

static func _cafe(c: Constructor) -> void:
	c.torno(PackedVector2Array([
		Vector2(0, 0), Vector2(0.09, 0), Vector2(0.105, 0.02), Vector2(0.11, 0.18),
		Vector2(0.1, 0.19), Vector2(0.095, 0.17), Vector2(0.09, 0.16), Vector2(0.0, 0.16),
	]), Color(0.97, 0.96, 0.94), P.LISO, 22)
	c.cilindro(Vector3(0, 0.155, 0), 0.093, 0.01, Color(0.45, 0.27, 0.15), P.LISO, 0.003)
	c.toro(Vector3(0.12, 0.095, 0), 0.05, 0.016, Color(0.97, 0.96, 0.94), P.LISO, 14, 6, Vector3(PI * 0.5, 0, 0), PI * 1.2)
	c.cilindro(Vector3(0, 0.1, 0), 0.112, 0.04, Color(0.85, 0.3, 0.3), P.LISO, 0.01)
	# Vaho
	for k in 3:
		c.esfera(Vector3(sin(k * 1.7) * 0.03, 0.24 + k * 0.06, 0), 0.03 - k * 0.006, Color(1, 1, 1), P.LISO, 8)


static func _energetica(c: Constructor) -> void:
	c.cilindro(Vector3(0, 0.11, 0), 0.06, 0.22, Color(0.25, 0.75, 0.35), P.LISO, 0.015, 20)
	c.cilindro(Vector3(0, 0.11, 0), 0.062, 0.07, Color(1.0, 0.85, 0.2), P.LISO, 0.005, 20)
	c.cilindro(Vector3(0, 0.222, 0), 0.05, 0.01, Color(0.8, 0.8, 0.85), P.LISO, 0.004, 16)
	c.toro(Vector3(0.015, 0.23, 0), 0.015, 0.004, Color(0.8, 0.8, 0.85), P.LISO, 8, 4)
	# Rayo dibujado con dos cuñas
	c.caja(Vector3(0, 0.12, -0.062), Vector3(0.02, 0.06, 0.006), Color(0.95, 0.3, 0.2), P.LISO, 0.002, Vector3(0, 0, 0.5))
	c.caja(Vector3(0.008, 0.095, -0.062), Vector3(0.02, 0.05, 0.006), Color(0.95, 0.3, 0.2), P.LISO, 0.002, Vector3(0, 0, -0.5))


static func _oveja(c: Constructor) -> void:
	var lana := Color(0.98, 0.97, 0.95)
	c.empujar(Constructor.en(Vector3(0, 0.0, 0)))
	for p: Vector3 in [Vector3(0, 0.33, 0), Vector3(0.12, 0.36, 0.1), Vector3(-0.12, 0.36, 0.1), Vector3(0.12, 0.34, -0.08),
			Vector3(-0.12, 0.34, -0.08), Vector3(0, 0.45, 0.02), Vector3(0, 0.36, 0.18)]:
		c.esfera(p, 0.15, lana, P.LISO, 14)
	c.elipsoide(Vector3(0, 0.38, -0.24), Vector3(0.1, 0.11, 0.12), OSCURO.lightened(0.15))
	for lado: float in [-1.0, 1.0]:
		c.elipsoide(Vector3(0.12 * lado, 0.42, -0.22), Vector3(0.07, 0.03, 0.04), OSCURO.lightened(0.15), P.LISO, 10, Vector3(0, 0, 0.5 * lado))
		c.esfera(Vector3(0.045 * lado, 0.41, -0.33), 0.022, Color(1, 1, 1), P.LISO, 8)
		c.esfera(Vector3(0.045 * lado, 0.41, -0.35), 0.011, OSCURO, P.LISO, 6)
		for z: float in [-0.1, 0.12]:
			c.tubo(Vector3(0.08 * lado, 0.22, z), Vector3(0.08 * lado, 0.02, z), 0.03, 0.03, OSCURO.lightened(0.15), P.LISO, 8)
	c.esfera(Vector3(0, 0.5, -0.17), 0.06, lana, P.LISO, 10)
	c.sacar()


static func _caja_musica(c: Constructor) -> void:
	var madera := Color(0.75, 0.42, 0.45)
	var oro := Color(0.95, 0.78, 0.35)
	c.caja(Vector3(0, 0.1, 0), Vector3(0.34, 0.2, 0.24), madera, P.LISO, 0.025)
	c.caja(Vector3(0, 0.11, 0), Vector3(0.355, 0.03, 0.255), oro, P.LISO, 0.01)
	# Tapa abierta hacia atrás
	c.caja(Vector3(0, 0.28, 0.16), Vector3(0.34, 0.2, 0.03), madera, P.LISO, 0.015, Vector3(-0.35, 0, 0))
	c.cilindro(Vector3(0, 0.215, 0), 0.07, 0.02, oro, P.LISO, 0.005)
	c.cono(Vector3(0, 0.29, 0), 0.04, 0.12, Color(1.0, 0.75, 0.85), P.LISO, 10)
	c.esfera(Vector3(0, 0.37, 0), 0.03, Color(0.98, 0.96, 0.93), P.LISO, 10)
	c.tubo(Vector3(0.17, 0.1, 0), Vector3(0.24, 0.1, 0), 0.012, 0.012, oro, P.LISO, 6)
	c.tubo(Vector3(0.24, 0.1, 0), Vector3(0.24, 0.17, 0), 0.012, 0.012, oro, P.LISO, 6)
	c.esfera(Vector3(0.24, 0.18, 0), 0.02, oro, P.LISO, 8)


static func _leche(c: Constructor) -> void:
	c.torno(PackedVector2Array([
		Vector2(0, 0), Vector2(0.065, 0), Vector2(0.075, 0.02), Vector2(0.075, 0.2),
		Vector2(0.068, 0.22), Vector2(0.0, 0.22),
	]), Color(0.98, 0.98, 1.0), P.LISO, 20)
	for y: float in [0.07, 0.12, 0.17]:
		c.toro(Vector3(0, y, 0), 0.075, 0.004, Color(0.6, 0.75, 0.95), P.LISO, 20, 4)
	c.cilindro(Vector3(0, 0.235, 0), 0.07, 0.04, Color(0.45, 0.7, 1.0), P.LISO, 0.012)
	c.torno(PackedVector2Array([
		Vector2(0, 0.25), Vector2(0.04, 0.25), Vector2(0.035, 0.28), Vector2(0.02, 0.31),
		Vector2(0.022, 0.33), Vector2(0.0, 0.345),
	]), Color(1.0, 0.85, 0.6), P.LISO, 14)


static func _antifaz(c: Constructor) -> void:
	var rosa := Color(0.95, 0.55, 0.75)
	c.empujar(Constructor.en(Vector3(0, 0.1, 0), Vector3(PI * 0.5, 0, 0)))
	for lado: float in [-1.0, 1.0]:
		c.elipsoide(Vector3(0.09 * lado, 0, 0), Vector3(0.11, 0.025, 0.08), rosa)
		# Ojo cerrado dibujado
		c.toro(Vector3(0.09 * lado, -0.024, 0.01), 0.04, 0.007, OSCURO, P.LISO, 10, 4, Vector3(0, 0, 0), PI)
	c.elipsoide(Vector3(0, -0.005, -0.03), Vector3(0.05, 0.02, 0.03), rosa.lightened(0.1))
	c.toro(Vector3(0, 0, 0.02), 0.17, 0.01, Color(0.3, 0.3, 0.35), P.LISO, 24, 4, Vector3(0, 0, 0), PI)
	c.sacar()


static func _colchon(c: Constructor) -> void:
	var azul := Color(0.45, 0.7, 1.0)
	for k in 4:
		c.capsula(Vector3(-0.27 + k * 0.18, 0.08, 0), 0.9, 0.09, 0.09, azul, P.LISO, 14, Vector3(PI * 0.5, 0, 0))
	c.caja(Vector3(0, 0.08, -0.38), Vector3(0.62, 0.16, 0.22), azul.lightened(0.15), P.LISO, 0.07)
	c.cilindro(Vector3(0.3, 0.12, 0.4), 0.025, 0.06, Color(0.95, 0.9, 0.3), P.LISO, 0.008, 10, Vector3(0, 0, 0.6))


# ---------------------------------------------------------------- decorado y partida

## Saco de dormir: aquí acaban los que caen dormidos.
static func _saco(c: Constructor) -> void:
	c.caja(Vector3(0, 0.13, 0.1), Vector3(0.9, 0.26, 1.9), Color(0.45, 0.6, 0.95), P.LISO, 0.12)
	c.caja(Vector3(0, 0.15, 0.35), Vector3(0.86, 0.27, 1.4), Color(0.38, 0.52, 0.9), P.CUADROS, 0.12)
	c.cilindro(Vector3(0, 0.14, 1.05), 0.16, 0.92, Color(0.35, 0.48, 0.85), P.LISO, 0.08, 18, Vector3(0, 0, PI * 0.5))
	c.caja(Vector3(0, 0.12, -0.62), Vector3(0.7, 0.16, 0.42), Color(0.97, 0.97, 1.0), P.LISO, 0.07)
	c.tubo(Vector3(0.43, 0.24, -0.4), Vector3(0.43, 0.24, 0.9), 0.012, 0.012, Color(0.9, 0.85, 0.4), P.LISO, 6)


static func _caja_juguetes(c: Constructor) -> void:
	var rojo := Color(0.88, 0.32, 0.3)
	c.caja(Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 0.7), rojo, P.LISO, 0.06)
	c.caja(Vector3(0, 0.62, 0), Vector3(1.16, 0.08, 0.76), rojo.lightened(0.15), P.LISO, 0.035)
	for x: float in [-0.4, 0.0, 0.4]:
		c.caja(Vector3(x, 0.3, -0.355), Vector3(0.22, 0.22, 0.02), [Color(0.4, 0.6, 1.0), Color(1.0, 0.85, 0.3), Color(0.45, 0.85, 0.45)][int(x * 2.5 + 1)], P.LISO, 0.01)
	# Estrella en la tapa
	c.cilindro(Vector3(0, 0.665, 0), 0.1, 0.01, Color(1.0, 0.85, 0.3), P.LISO, 0.003, 5)


static func _osito(c: Constructor, color: Color, escala: float, solo_cabeza := false) -> void:
	var claro := color.lightened(0.3)
	c.empujar(Constructor.en(Vector3.ZERO, Vector3.ZERO, Vector3.ONE * escala))
	var y0 := 0.0 if solo_cabeza else 0.3
	if not solo_cabeza:
		c.elipsoide(Vector3(0, 0.15, 0), Vector3(0.15, 0.17, 0.13), color)
		c.elipsoide(Vector3(0, 0.14, -0.08), Vector3(0.09, 0.1, 0.06), claro)
		for lado: float in [-1.0, 1.0]:
			c.esfera(Vector3(0.1 * lado, 0.03, -0.04), 0.065, color, P.LISO, 12)
			c.esfera(Vector3(0.15 * lado, 0.2, -0.02), 0.055, color, P.LISO, 12)
	c.esfera(Vector3(0, y0 + 0.12, 0), 0.14, color, P.LISO, 16)
	c.elipsoide(Vector3(0, y0 + 0.09, -0.11), Vector3(0.06, 0.045, 0.05), claro)
	c.esfera(Vector3(0, y0 + 0.11, -0.16), 0.022, OSCURO, P.LISO, 8)
	for lado: float in [-1.0, 1.0]:
		c.esfera(Vector3(0.1 * lado, y0 + 0.24, 0), 0.05, color, P.LISO, 10)
		c.esfera(Vector3(0.1 * lado, y0 + 0.24, -0.02), 0.03, claro, P.LISO, 8)
		c.esfera(Vector3(0.05 * lado, y0 + 0.16, -0.125), 0.018, OSCURO, P.LISO, 6)
	c.sacar()


static func _pelota(c: Constructor) -> void:
	c.esfera(Vector3(0, 0.18, 0), 0.18, Color(0.95, 0.35, 0.35), P.LISO, 18)
	c.toro(Vector3(0, 0.18, 0), 0.178, 0.02, Color(0.98, 0.97, 0.95), P.LISO, 22, 6)
	c.toro(Vector3(0, 0.18, 0), 0.178, 0.02, Color(1.0, 0.85, 0.3), P.LISO, 22, 6, Vector3(PI * 0.5, 0, 0))
