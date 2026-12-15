class_name Estilo
extends RefCounted
## Materiales y efectos con el estilo de dibujo del juego.

const CAPA_MUNDO := 1
const CAPA_PERSONAJES := 2
const CAPA_OBJETOS := 4

static var _cache: Dictionary = {}


## Material mate con sombreado "toon" (sombras de dos tonos, como dibujo).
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


## Texto de cómic que aparece, sube y se desvanece (¡PUM!, ¡WHAM!...).
static func onomatopeya(padre: Node, posicion: Vector3, texto: String, color := Color(1.0, 0.85, 0.15)) -> void:
	var etiqueta := Label3D.new()
	etiqueta.text = texto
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
