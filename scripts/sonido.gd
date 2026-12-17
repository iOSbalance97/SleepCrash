extends Node
## Música y efectos (autoload "Sonido"). Todo está sintetizado por nosotros.
##   Sonido.musica("menu" | "partida" | "final" | "")
##   Sonido.efecto("golpe", posicion_opcional)

const EFECTOS := ["golpe", "zas", "ronquido", "buu", "grogui", "saco", "arena", "campana",
	"despertador", "apagon", "boton", "jojojo", "victoria", "derrota", "boing", "resbalon", "cafe"]

var volumen_musica := 0.7
var volumen_efectos := 1.0

var _musica_a: AudioStreamPlayer
var _musica_b: AudioStreamPlayer
## Capa de peligro: misma música en menor con latido; sube cuando el Hombre del Saco se acerca
var _peligro: AudioStreamPlayer
var _nivel_peligro := 0.0
var _peligro_objetivo := 0.0
var _actual := ""
var _flujos := {}
var _libres: Array[AudioStreamPlayer] = []
var _libres_3d: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_musica_a = AudioStreamPlayer.new()
	_musica_b = AudioStreamPlayer.new()
	_peligro = AudioStreamPlayer.new()
	_peligro.volume_db = -80.0
	add_child(_peligro)
	for m in [_musica_a, _musica_b]:
		m.volume_db = -80.0
		add_child(m)
	for k in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_libres.append(p)
	for k in 16:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		p.max_distance = 35.0
		add_child(p)
		_libres_3d.append(p)


func _flujo(nombre: String) -> AudioStream:
	if not _flujos.has(nombre):
		var ruta := "res://sonidos/%s.ogg" % nombre
		if not ResourceLoader.exists(ruta):
			ruta = "res://sonidos/%s.wav" % nombre
		var s: AudioStream = load(ruta) if ResourceLoader.exists(ruta) else null
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = nombre.begins_with("musica_")
		if s is AudioStreamWAV and nombre.begins_with("musica_"):
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = w.data.size() / 2
		_flujos[nombre] = s
	return _flujos[nombre]


## Cambia de música con un fundido.
func musica(nombre: String) -> void:
	if nombre == _actual:
		return
	_actual = nombre
	var sale := _musica_a
	var entra := _musica_b
	_musica_a = entra
	_musica_b = sale
	var t := create_tween().set_parallel(true)
	t.tween_property(sale, "volume_db", -60.0, 0.8)
	if nombre != "":
		entra.stream = _flujo("musica_" + nombre)
		entra.volume_db = -50.0
		entra.play()
		t.tween_property(entra, "volume_db", linear_to_db(maxf(volumen_musica, 0.001)) - 4.0, 0.8)
	t.chain().tween_callback(sale.stop)
	# La capa de peligro va sincronizada con la música de la partida
	_peligro.stop()
	_nivel_peligro = 0.0
	_peligro_objetivo = 0.0
	_peligro.volume_db = -80.0
	if nombre == "partida":
		_peligro.stream = _flujo("musica_peligro")
		_peligro.play()


## 0 = tranquilo, 1 = el Hombre del Saco encima: mezcla la música alegre con la de peligro.
func peligro(nivel: float) -> void:
	_peligro_objetivo = clampf(nivel, 0.0, 1.0)


func _process(delta: float) -> void:
	if not _peligro.playing:
		return
	_nivel_peligro = move_toward(_nivel_peligro, _peligro_objetivo, delta * 0.8)
	var base := linear_to_db(maxf(volumen_musica, 0.001)) - 4.0
	_peligro.volume_db = base + linear_to_db(maxf(_nivel_peligro, 0.001))
	# La alegre baja un poco cuando hay peligro
	if _musica_a.playing and _actual == "partida":
		_musica_a.volume_db = base + linear_to_db(maxf(1.0 - _nivel_peligro * 0.85, 0.001))
		# Mantener las dos pistas a la par
		var dif := absf(_peligro.get_playback_position() - _musica_a.get_playback_position())
		if dif > 0.08 and dif < 30.0:
			_peligro.seek(_musica_a.get_playback_position())


func efecto(nombre: String, donde: Variant = null, tono := 1.0, volumen := 1.0) -> void:
	var s := _flujo(nombre)
	if s == null or volumen_efectos <= 0.0:
		return
	var vol := linear_to_db(maxf(volumen * volumen_efectos, 0.001))
	if donde is Vector3:
		var p: AudioStreamPlayer3D = _libres_3d.pop_front()
		_libres_3d.append(p)
		p.stream = s
		p.global_position = donde
		p.pitch_scale = tono * randf_range(0.94, 1.06)
		p.volume_db = vol
		p.play()
	else:
		var p: AudioStreamPlayer = _libres.pop_front()
		_libres.append(p)
		p.stream = s
		p.pitch_scale = tono
		p.volume_db = vol
		p.play()


## Vibración del móvil (si está disponible).
func vibrar(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
