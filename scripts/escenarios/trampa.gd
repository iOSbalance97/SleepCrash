class_name Trampa
extends Area3D
## Cosas del suelo que dan juego:
##   bloques   — piezas de construcción: ¡AY! saltito, frena y hace ruido (atrae al Saco)
##   platano   — piel de plátano: resbalón y tortazo (un solo uso, vuelve a salir al rato)
##   trampolin — cojín gordo: ¡BOING! te lanza por los aires
##   cafe      — taza de café: quita sueño (un solo uso, la sacan los eventos)

const P := Constructor.Patron

var tipo := "bloques"
var _malla: MeshInstance3D
var _usada := false


static func crear(t: String, donde: Vector3) -> Trampa:
	var tr := Trampa.new()
	tr.tipo = t
	tr.position = donde
	return tr


func _ready() -> void:
	add_to_group("trampas")
	collision_layer = 0
	collision_mask = Estilo.CAPA_PERSONAJES | Estilo.CAPA_SONAMBULOS
	monitorable = false
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.75 if tipo == "trampolin" else 0.55
	cil.height = 0.6
	forma.shape = cil
	forma.position.y = 0.3
	add_child(forma)
	_malla = MeshInstance3D.new()
	_malla.mesh = _modelo()
	_malla.rotation.y = randf() * TAU
	add_child(_malla)
	body_entered.connect(_al_pisar)
	if tipo == "cafe":
		var t := create_tween().set_loops()
		t.tween_property(_malla, "position:y", 0.25, 0.6).set_trans(Tween.TRANS_SINE)
		t.tween_property(_malla, "position:y", 0.05, 0.6).set_trans(Tween.TRANS_SINE)


func _modelo() -> Mesh:
	var c := Constructor.new()
	match tipo:
		"bloques":
			var colores := [Color(0.95, 0.3, 0.3), Color(0.3, 0.55, 0.95), Color(1.0, 0.85, 0.25), Color(0.35, 0.8, 0.45)]
			for k in 6:
				var a := TAU * k / 6.0 + randf() * 0.5
				var r := randf_range(0.1, 0.42)
				var p := Vector3(cos(a) * r, 0.06, sin(a) * r)
				c.caja(p, Vector3(0.18, 0.11, 0.09), colores[k % 4], P.LISO, 0.02, Vector3(0, randf() * TAU, 0))
				for dx: float in [-0.045, 0.045]:
					c.cilindro(p + Vector3(0, 0.07, 0).rotated(Vector3.UP, 0) + Vector3(dx, 0, 0).rotated(Vector3.UP, 0), 0.025, 0.03, colores[k % 4].lightened(0.1), P.LISO, 0.005, 8)
		"platano":
			c.toro(Vector3(0, 0.03, 0), 0.16, 0.045, Color(1.0, 0.85, 0.25), P.LISO, 16, 6, Vector3.ZERO, 3.6)
			for k in 3:
				var a := -0.8 + k * 0.8
				c.elipsoide(Vector3(cos(a) * 0.28, 0.02, sin(a) * 0.28 + 0.1), Vector3(0.07, 0.02, 0.16), Color(1.0, 0.8, 0.2), P.LISO, 10, Vector3(0, -a, 0))
			c.esfera(Vector3(-0.15, 0.04, 0.0), 0.03, Color(0.4, 0.3, 0.15), P.LISO, 8)
		"trampolin":
			c.elipsoide(Vector3(0, 0.22, 0), Vector3(0.72, 0.24, 0.72), Color(0.95, 0.55, 0.75), P.LUNARES, 24)
			c.toro(Vector3(0, 0.2, 0), 0.68, 0.06, Color(0.85, 0.4, 0.62), P.LISO, 24, 6)
			c.esfera(Vector3(0, 0.45, 0), 0.06, Color(1.0, 0.9, 0.95), P.LISO, 10)
		"cafe":
			c.cilindro(Vector3(0, 0.25, 0), 0.16, 0.3, Color(0.98, 0.95, 0.9), P.LISO, 0.03, 16)
			c.cilindro(Vector3(0, 0.39, 0), 0.13, 0.02, Color(0.45, 0.28, 0.18), P.LISO, 0.005, 16)
			c.toro(Vector3(0.18, 0.26, 0), 0.07, 0.02, Color(0.98, 0.95, 0.9), P.LISO, 12, 6, Vector3(PI * 0.5, 0, 0))
			c.cilindro(Vector3(0, 0.08, 0), 0.24, 0.03, Color(0.95, 0.9, 0.85), P.LISO, 0.01, 16)
	return c.malla()


func _al_pisar(cuerpo: Node3D) -> void:
	if _usada or not cuerpo.has_method("pisar_trampa"):
		return
	if not cuerpo.pisar_trampa(tipo, global_position):
		return
	match tipo:
		"platano":
			_gastar(12.0)
		"cafe":
			_gastar(-1.0)
		"trampolin":
			var t := create_tween()
			_malla.scale = Vector3(1.25, 0.55, 1.25)
			t.tween_property(_malla, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Desaparece; si vuelve > 0, reaparece al cabo de esos segundos.
func _gastar(vuelve: float) -> void:
	_usada = true
	_malla.visible = false
	if vuelve > 0.0:
		await get_tree().create_timer(vuelve).timeout
		if is_inside_tree():
			_usada = false
			_malla.visible = true
	else:
		queue_free()
