extends Node
## Ajustes del jugador que se guardan entre partidas (autoload "Ajustes").

const RUTA := "user://ajustes.cfg"

var personaje := "dormilon"
var sensibilidad := 1.0
var invertir_y := false
var mostrar_fps := false
var tamano_botones := 1.0

# Progreso del jugador
var apodo := "Dormilón"
var almohadas := 0
var gemas := 0
var nivel := 1
var experiencia := 0
var partidas := 0
var victorias := 0
# Misiones diarias: {"dia": "2026-12-17", "rondas": 0, "golpes": 0}
var misiones := {}
const MISIONES := [
	{"id": "rondas", "texto": "Sobrevive 3 rondas", "meta": 3},
	{"id": "golpes", "texto": "Da 10 almohadazos", "meta": 10},
]


func _ready() -> void:
	cargar()


func cargar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA) != OK:
		return
	personaje = cfg.get_value("jugador", "personaje", personaje)
	if not ModelosPersonajes.DATOS.has(personaje):
		personaje = "dormilon"
	sensibilidad = clampf(cfg.get_value("controles", "sensibilidad", sensibilidad), 0.4, 2.5)
	invertir_y = cfg.get_value("controles", "invertir_y", invertir_y)
	tamano_botones = clampf(cfg.get_value("controles", "tamano_botones", tamano_botones), 0.7, 1.4)
	mostrar_fps = cfg.get_value("pantalla", "mostrar_fps", mostrar_fps)
	apodo = cfg.get_value("progreso", "apodo", apodo)
	almohadas = cfg.get_value("progreso", "almohadas", almohadas)
	gemas = cfg.get_value("progreso", "gemas", gemas)
	nivel = cfg.get_value("progreso", "nivel", nivel)
	experiencia = cfg.get_value("progreso", "experiencia", experiencia)
	partidas = cfg.get_value("progreso", "partidas", partidas)
	victorias = cfg.get_value("progreso", "victorias", victorias)
	misiones = cfg.get_value("progreso", "misiones", misiones)


func guardar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jugador", "personaje", personaje)
	cfg.set_value("controles", "sensibilidad", sensibilidad)
	cfg.set_value("controles", "invertir_y", invertir_y)
	cfg.set_value("controles", "tamano_botones", tamano_botones)
	cfg.set_value("pantalla", "mostrar_fps", mostrar_fps)
	cfg.set_value("progreso", "apodo", apodo)
	cfg.set_value("progreso", "almohadas", almohadas)
	cfg.set_value("progreso", "gemas", gemas)
	cfg.set_value("progreso", "nivel", nivel)
	cfg.set_value("progreso", "experiencia", experiencia)
	cfg.set_value("progreso", "partidas", partidas)
	cfg.set_value("progreso", "victorias", victorias)
	cfg.set_value("progreso", "misiones", misiones)
	cfg.save(RUTA)


static func exp_para(n: int) -> int:
	return 100 + 50 * (n - 1)


func fraccion_nivel() -> float:
	return float(experiencia) / float(exp_para(nivel))


## Suma experiencia y almohadas al acabar una partida. Devuelve true si sube de nivel.
func premiar(exp_ganada: int, almohadas_ganadas: int) -> bool:
	almohadas += almohadas_ganadas
	experiencia += exp_ganada
	var subio := false
	while experiencia >= exp_para(nivel):
		experiencia -= exp_para(nivel)
		nivel += 1
		gemas += 5
		subio = true
	guardar()
	return subio


func _misiones_de_hoy() -> Dictionary:
	var hoy := Time.get_date_string_from_system()
	if misiones.get("dia", "") != hoy:
		misiones = {"dia": hoy, "rondas": 0, "golpes": 0}
	return misiones


func progreso_mision(id: String) -> int:
	return int(_misiones_de_hoy().get(id, 0))


func sumar_mision(id: String, cantidad := 1) -> void:
	var m := _misiones_de_hoy()
	m[id] = int(m.get(id, 0)) + cantidad
