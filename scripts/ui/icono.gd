class_name Icono
extends Control
## Iconos dibujados a mano (sin imágenes): almohada, gema, café, engranaje,
## carta, trofeo, regalo, percha, sartén, amigos, luna, más, jugar...

const O := Color(0.12, 0.09, 0.17)

var tipo := "almohada"


static func crear(t: String, tam := 48.0) -> Icono:
	var i := Icono.new()
	i.tipo = t
	i.custom_minimum_size = Vector2(tam, tam)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	var k := s / 48.0
	match tipo:
		"almohada":
			_redondo(Rect2(c - Vector2(20, 13) * k, Vector2(40, 26) * k), 10 * k, Color(0.98, 0.97, 0.94))
			draw_line(c + Vector2(-12, -4) * k, c + Vector2(12, -4) * k, Color(0.75, 0.8, 0.95), 2.5 * k)
		"gema":
			var p := PackedVector2Array([c + Vector2(-18, -6) * k, c + Vector2(-9, -16) * k, c + Vector2(9, -16) * k, c + Vector2(18, -6) * k, c + Vector2(0, 18) * k])
			_poligono(p, Color(0.78, 0.4, 1.0))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -16) * k, c + Vector2(0, -6) * k, c + Vector2(9, -16) * k]), Color(0.95, 0.75, 1.0))
			draw_line(c + Vector2(-18, -6) * k, c + Vector2(18, -6) * k, O, 2.0 * k)
		"cafe":
			_redondo(Rect2(c + Vector2(-15, -10) * k, Vector2(24, 26) * k), 5 * k, Color(0.98, 0.95, 0.9))
			draw_arc(c + Vector2(11, 2) * k, 6 * k, -PI * 0.5, PI * 0.5, 12, O, 4 * k)
			draw_rect(Rect2(c + Vector2(-12, -7) * k, Vector2(18, 5) * k), Color(0.45, 0.28, 0.18))
			for dx in [-7.0, 1.0]:
				draw_arc(c + Vector2(dx, -17) * k, 3 * k, PI * 0.5, PI * 1.5, 8, Color(1, 1, 1, 0.8), 2 * k)
		"engranaje":
			for n in 8:
				var a := TAU * n / 8.0
				var d := Vector2(cos(a), sin(a))
				draw_line(c + d * 10 * k, c + d * 19 * k, O, 10 * k)
				draw_line(c + d * 10 * k, c + d * 17 * k, Color(0.6, 0.72, 0.9), 6 * k)
			draw_circle(c, 13 * k, O)
			draw_circle(c, 10.5 * k, Color(0.6, 0.72, 0.9))
			draw_circle(c, 5 * k, O)
		"carta":
			_redondo(Rect2(c - Vector2(20, 13) * k, Vector2(40, 26) * k), 3 * k, Color(0.96, 0.96, 1.0))
			draw_polyline(PackedVector2Array([c + Vector2(-19, -11) * k, c + Vector2(0, 3) * k, c + Vector2(19, -11) * k]), O, 2.5 * k)
		"trofeo":
			_poligono(PackedVector2Array([c + Vector2(-13, -17) * k, c + Vector2(13, -17) * k, c + Vector2(9, 2) * k, c + Vector2(-9, 2) * k]), Color(1.0, 0.76, 0.2))
			draw_arc(c + Vector2(-13, -9) * k, 6 * k, PI * 0.5, PI * 1.5, 10, O, 3 * k)
			draw_arc(c + Vector2(13, -9) * k, 6 * k, -PI * 0.5, PI * 0.5, 10, O, 3 * k)
			draw_rect(Rect2(c + Vector2(-3, 2) * k, Vector2(6, 8) * k), Color(1.0, 0.76, 0.2))
			_redondo(Rect2(c + Vector2(-11, 10) * k, Vector2(22, 7) * k), 2 * k, Color(0.75, 0.45, 0.2))
		"regalo":
			_redondo(Rect2(c + Vector2(-17, -5) * k, Vector2(34, 22) * k), 3 * k, Color(1.0, 0.78, 0.25))
			_redondo(Rect2(c + Vector2(-19, -12) * k, Vector2(38, 9) * k), 3 * k, Color(1.0, 0.85, 0.35))
			draw_rect(Rect2(c + Vector2(-3.5, -12) * k, Vector2(7, 29) * k), Color(0.92, 0.25, 0.3))
			draw_circle(c + Vector2(-6, -15) * k, 5 * k, Color(0.92, 0.25, 0.3))
			draw_circle(c + Vector2(6, -15) * k, 5 * k, Color(0.92, 0.25, 0.3))
		"percha":
			draw_arc(c + Vector2(0, -12) * k, 4 * k, PI, TAU + PI * 0.5, 12, Color.WHITE, 3 * k)
			draw_polyline(PackedVector2Array([c + Vector2(0, -8) * k, c + Vector2(-20, 10) * k, c + Vector2(20, 10) * k, c + Vector2(0, -8) * k]), Color.WHITE, 3.5 * k)
		"armas":
			_redondo(Rect2(c + Vector2(-21, -3) * k, Vector2(22, 15) * k), 6 * k, Color(0.98, 0.97, 0.94))
			draw_line(c + Vector2(6, 4) * k, c + Vector2(18, -14) * k, O, 6 * k)
			draw_circle(c + Vector2(6, 6) * k, 10 * k, O)
			draw_circle(c + Vector2(6, 6) * k, 7.5 * k, Color(0.35, 0.35, 0.4))
		"amigos":
			for d in [[-13.0, 2.0, 0.85], [13.0, 2.0, 0.85], [0.0, -2.0, 1.0]]:
				var e: float = d[2]
				var b := c + Vector2(d[0], d[1]) * k
				draw_circle(b + Vector2(0, -7) * k * e, 7.5 * k * e, O)
				draw_circle(b + Vector2(0, -7) * k * e, 6 * k * e, Color.WHITE)
				_redondo(Rect2(b + Vector2(-9, 2) * k * e, Vector2(18, 13) * k * e), 7 * k * e, Color.WHITE)
		"luna":
			draw_circle(c, 17 * k, O)
			draw_circle(c, 15 * k, Color(1.0, 0.85, 0.35))
			draw_circle(c + Vector2(7, -5) * k, 13 * k, Color(0.55, 0.35, 0.85))
		"mas":
			_redondo(Rect2(c - Vector2(14, 14) * k, Vector2(28, 28) * k), 7 * k, Color(0.35, 0.8, 0.35))
			draw_line(c + Vector2(-7, 0) * k, c + Vector2(7, 0) * k, Color.WHITE, 4 * k)
			draw_line(c + Vector2(0, -7) * k, c + Vector2(0, 7) * k, Color.WHITE, 4 * k)
		"jugar":
			draw_circle(c, 21 * k, O)
			draw_circle(c, 18.5 * k, Color.WHITE)
			_poligono(PackedVector2Array([c + Vector2(-6, -10) * k, c + Vector2(11, 0) * k, c + Vector2(-6, 10) * k]), Color(1.0, 0.6, 0.2))
		"modo":
			draw_circle(c, 20 * k, Color(0.35, 0.3, 0.55))
			draw_circle(c + Vector2(-6, -4) * k, 4 * k, Color(1, 0.92, 0.35))
			draw_circle(c + Vector2(6, -4) * k, 4 * k, Color(1, 0.92, 0.35))
			draw_arc(c + Vector2(0, 4) * k, 8 * k, 0.2, PI - 0.2, 10, Color.WHITE, 3 * k)


func _redondo(r: Rect2, radio: float, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radio))
	sb.set_border_width_all(maxi(int(radio * 0.0 + 2.5 * size.x / 48.0), 2))
	sb.border_color = O
	draw_style_box(sb, r)


func _poligono(p: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(p, color)
	var cerrado := p.duplicate()
	cerrado.append(p[0])
	draw_polyline(cerrado, O, 2.5 * size.x / 48.0, true)
