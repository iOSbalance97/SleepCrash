extends Node
## Ajustes del jugador que se guardan entre partidas (autoload "Ajustes").

const RUTA := "user://ajustes.cfg"

var personaje := "dormilon"
var sensibilidad := 1.0
var invertir_y := false
var mostrar_fps := false
var tamano_botones := 1.0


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


func guardar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jugador", "personaje", personaje)
	cfg.set_value("controles", "sensibilidad", sensibilidad)
	cfg.set_value("controles", "invertir_y", invertir_y)
	cfg.set_value("controles", "tamano_botones", tamano_botones)
	cfg.set_value("pantalla", "mostrar_fps", mostrar_fps)
	cfg.save(RUTA)
