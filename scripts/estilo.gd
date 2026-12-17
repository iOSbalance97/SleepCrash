class_name Estilo
extends RefCounted
## Materiales y efectos con el estilo de dibujo del juego.

const CAPA_MUNDO := 1
const CAPA_PERSONAJES := 2
const CAPA_OBJETOS := 4
const CAPA_SONAMBULOS := 8
const CAPA_ENEMIGO := 16

static var _cache: Dictionary = {}
static var _toon: ShaderMaterial
static var _toon_sin_contorno: ShaderMaterial
static var _fuente_titulo: Font
static var _fuente_texto: Font
static var _fuente_texto_negrita: Font


## Material de dibujo animado con contorno negro (lo usan todas las mallas del constructor).
static func material_toon() -> ShaderMaterial:
	if _toon == null:
		_toon = ShaderMaterial.new()
		_toon.shader = load("res://shaders/toon.gdshader")
		var contorno := ShaderMaterial.new()
		contorno.shader = load("res://shaders/contorno.gdshader")
		_toon.next_pass = contorno
	return _toon


## Igual pero sin contorno (suelos grandes, donde el contorno no aporta).
static func material_toon_sin_contorno() -> ShaderMaterial:
	if _toon_sin_contorno == null:
		_toon_sin_contorno = ShaderMaterial.new()
		_toon_sin_contorno.shader = load("res://shaders/toon.gdshader")
	return _toon_sin_contorno


## Material mate simple de un color (para cosas sueltas sin constructor).
static func material(color: Color) -> StandardMaterial3D:
	var clave := color.to_html()
	if _cache.has(clave):
		return _cache[clave]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_cache[clave] = m
	return m


static func fuente_titulo() -> Font:
	if _fuente_titulo == null:
		_fuente_titulo = load("res://fuentes/ArchivoBlack-Regular.ttf")
	return _fuente_titulo


static func fuente_texto(negrita := false) -> Font:
	if negrita:
		if _fuente_texto_negrita == null:
			var v := FontVariation.new()
			v.base_font = load("res://fuentes/Montserrat.ttf")
			v.variation_opentype = {"weight": 800}
			_fuente_texto_negrita = v
		return _fuente_texto_negrita
	if _fuente_texto == null:
		var v := FontVariation.new()
		v.base_font = load("res://fuentes/Montserrat.ttf")
		v.variation_opentype = {"weight": 600}
		_fuente_texto = v
	return _fuente_texto


## Instancia una malla del constructor.
static func instancia(malla: Mesh, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.position = pos
	return mi


## Texto de cómic que aparece, sube y se desvanece (¡PUM!, ¡WHAM!...).
static func onomatopeya(padre: Node, posicion: Vector3, texto: String, color := Color(1.0, 0.85, 0.15)) -> void:
	var etiqueta := Label3D.new()
	etiqueta.text = texto
	etiqueta.font = fuente_titulo()
	etiqueta.font_size = 96
	etiqueta.outline_size = 24
	etiqueta.modulate = color
	etiqueta.outline_modulate = Color(0.1, 0.05, 0.15)
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.no_depth_test = true
	etiqueta.pixel_size = 0.006
	etiqueta.rotation.z = randf_range(-0.25, 0.25)
	padre.add_child(etiqueta)
	etiqueta.global_position = posicion
	etiqueta.scale = Vector3.ONE * 0.4
	var t := etiqueta.create_tween()
	t.set_parallel(true)
	t.tween_property(etiqueta, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(etiqueta, "global_position", posicion + Vector3(0, 0.9, 0), 0.7)
	t.tween_property(etiqueta, "modulate:a", 0.0, 0.3).set_delay(0.45)
	t.tween_property(etiqueta, "outline_modulate:a", 0.0, 0.3).set_delay(0.45)
	t.chain().tween_callback(etiqueta.queue_free)


## Nube de plumas al dar un almohadazo.
static func plumas(padre: Node, posicion: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -2.0, 0)
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var malla := QuadMesh.new()
	malla.size = Vector2(0.12, 0.05)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	malla.material = m
	p.mesh = malla
	padre.add_child(p)
	p.global_position = posicion
	p.emitting = true
	p.finished.connect(p.queue_free)
