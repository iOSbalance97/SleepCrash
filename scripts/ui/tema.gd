class_name Tema
extends RefCounted
## Tema visual de los menús: botones gordotes con borde oscuro, tipografía
## Archivo Black para títulos y botones, Montserrat para textos.

const OSCURO := Color(0.12, 0.09, 0.17)
const AMARILLO := Color(1.0, 0.82, 0.3)
const AZUL := Color(0.45, 0.66, 1.0)
const BLANCO := Color(0.98, 0.97, 1.0)
const LILA := Color(0.36, 0.32, 0.6)

static var _tema: Theme


static func crear() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = Estilo.fuente_texto(true)
	t.default_font_size = 24

	t.set_font("font", "Button", Estilo.fuente_titulo())
	t.set_font_size("font_size", "Button", 30)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(estado, "Button", OSCURO)
	t.set_color("font_disabled_color", "Button", Color(OSCURO, 0.4))
	t.set_stylebox("normal", "Button", caja(BLANCO, 0))
	t.set_stylebox("hover", "Button", caja(BLANCO.lerp(AMARILLO, 0.35), 0))
	t.set_stylebox("pressed", "Button", caja(AMARILLO.darkened(0.08), 4))
	t.set_stylebox("focus", "Button", caja_foco())
	t.set_stylebox("disabled", "Button", caja(Color(0.8, 0.8, 0.85), 0))

	t.set_color("font_color", "Label", BLANCO)
	t.set_color("font_outline_color", "Label", OSCURO)
	t.set_constant("outline_size", "Label", 8)

	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "Panel", panel())

	# Deslizadores y casillas
	var raya := StyleBoxFlat.new()
	raya.bg_color = Color(1, 1, 1, 0.25)
	raya.set_corner_radius_all(8)
	raya.content_margin_top = 8
	raya.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", raya)
	var lleno := raya.duplicate() as StyleBoxFlat
	lleno.bg_color = AMARILLO
	t.set_stylebox("grabber_area", "HSlider", lleno)
	t.set_stylebox("grabber_area_highlight", "HSlider", lleno)
	t.set_icon("grabber", "HSlider", _circulo(30, BLANCO))
	t.set_icon("grabber_highlight", "HSlider", _circulo(34, AMARILLO))
	t.set_font("font", "CheckButton", Estilo.fuente_texto(true))
	t.set_color("font_color", "CheckButton", BLANCO)
	t.set_color("font_hover_color", "CheckButton", AMARILLO)
	t.set_color("font_pressed_color", "CheckButton", BLANCO)
	t.set_color("font_focus_color", "CheckButton", AMARILLO)
	for estado in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		t.set_stylebox(estado, "CheckButton", StyleBoxEmpty.new())
	t.set_icon("checked", "CheckButton", _interruptor(true))
	t.set_icon("unchecked", "CheckButton", _interruptor(false))
	_tema = t
	return t


static func caja(color: Color, hundido: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(22)
	s.set_border_width_all(5)
	s.border_color = OSCURO
	s.shadow_color = Color(OSCURO, 0.9)
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 7 - hundido)
	s.expand_margin_bottom = 0
	s.content_margin_left = 34
	s.content_margin_right = 34
	s.content_margin_top = 12 + hundido
	s.content_margin_bottom = 12 - hundido
	# Sombra dura hacia abajo, como de pegatina
	s.shadow_size = 1
	return s


static func caja_foco() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_corner_radius_all(26)
	s.set_border_width_all(5)
	s.border_color = AMARILLO
	s.expand_margin_left = 7
	s.expand_margin_right = 7
	s.expand_margin_top = 7
	s.expand_margin_bottom = 7
	return s


static func panel() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(LILA, 0.92)
	s.set_corner_radius_all(30)
	s.set_border_width_all(5)
	s.border_color = OSCURO
	s.content_margin_left = 36
	s.content_margin_right = 36
	s.content_margin_top = 26
	s.content_margin_bottom = 28
	return s


static func _circulo(tam: int, color: Color) -> ImageTexture:
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var c := Vector2(tam, tam) * 0.5
	for y in tam:
		for x in tam:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= tam * 0.5 - 0.5:
				img.set_pixel(x, y, OSCURO if d > tam * 0.5 - 4.5 else color)
	return ImageTexture.create_from_image(img)


## Interruptor grande (encendido amarillo, apagado gris) para tocarlo bien con el dedo.
static func _interruptor(encendido: bool) -> ImageTexture:
	var ancho := 84
	var alto := 44
	var img := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	var fondo := AMARILLO if encendido else Color(0.75, 0.75, 0.82)
	var r := alto * 0.5
	var bola := Vector2(ancho - r, r) if encendido else Vector2(r, r)
	for y in alto:
		for x in ancho:
			var p := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(p.x, r, ancho - r)
			var d := p.distance_to(Vector2(cx, r))
			if d <= r - 0.5:
				img.set_pixel(x, y, OSCURO if d > r - 4.0 else fondo)
			var db := p.distance_to(bola)
			if db <= r - 7.0:
				img.set_pixel(x, y, OSCURO if db > r - 10.0 else BLANCO)
	return ImageTexture.create_from_image(img)


## Botón grande con color de fondo propio.
static func boton(texto: String, color := BLANCO, tam_fuente := 30) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", tam_fuente)
	if color != BLANCO:
		b.add_theme_stylebox_override("normal", caja(color, 0))
		b.add_theme_stylebox_override("hover", caja(color.lightened(0.15), 0))
		b.add_theme_stylebox_override("pressed", caja(color.darkened(0.1), 4))
	b.focus_mode = Control.FOCUS_ALL
	return b


static func etiqueta(texto: String, tam := 24, titulo := false, color := BLANCO) -> Label:
	var l := Label.new()
	l.text = texto
	if titulo:
		l.add_theme_font_override("font", Estilo.fuente_titulo())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", maxi(6, tam / 5))
	return l
