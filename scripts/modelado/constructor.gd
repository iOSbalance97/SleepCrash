class_name Constructor
extends RefCounted
## Junta formas suaves (tornos, elipsoides, cápsulas, cajas redondeadas, toros...)
## en una sola malla con color y patrón por vértice. Una pieza = una malla = pocas
## llamadas de dibujo, que es lo que necesita el móvil.

enum Patron { LISO, RAYAS, LUNARES, MADERA, AZULEJOS, PAPEL, MOQUETA, CUADROS, AGUJEROS }
const ALFA_PATRON := [1.0, 0.85, 0.75, 0.65, 0.55, 0.45, 0.35, 0.25, 0.15]

var xf := Transform3D.IDENTITY
var _pila: Array[Transform3D] = []
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


# ---------------------------------------------------------------- transformaciones

func empujar(t: Transform3D) -> void:
	_pila.push_back(xf)
	xf = xf * t


func sacar() -> void:
	xf = _pila.pop_back()


static func en(pos: Vector3, rot := Vector3.ZERO, escala := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(escala), pos)


## Transformación cuyo eje Y va de a hacia b (para tubos y palos).
static func entre(a: Vector3, b: Vector3) -> Transform3D:
	var eje := (b - a)
	var y := eje.normalized()
	var x := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	return Transform3D(Basis(x, y, z), (a + b) * 0.5)


# ---------------------------------------------------------------- base

func _color(c: Color, patron: int) -> Color:
	return Color(c.r, c.g, c.b, ALFA_PATRON[patron])


## Añade una rejilla de filas x columnas ya colocada y cierra los triángulos
## orientándolos según las normales (así nunca salen caras del revés).
func _rejilla(pos: Array, nor: Array, filas: int, cols: int, color: Color, cerrar_cols: bool) -> void:
	var base := _v.size()
	var nb := xf.basis.inverse().transposed()
	for k in pos.size():
		_v.append(xf * (pos[k] as Vector3))
		_n.append((nb * (nor[k] as Vector3)).normalized())
		_c.append(color)
	var ncols := cols if cerrar_cols else cols - 1
	for f in filas - 1:
		for j in ncols:
			var j2 := (j + 1) % cols
			var a := base + f * cols + j
			var b := base + f * cols + j2
			var c := base + (f + 1) * cols + j
			var d := base + (f + 1) * cols + j2
			_tri(a, b, d)
			_tri(a, d, c)


func _tri(a: int, b: int, c: int) -> void:
	var pa := _v[a]
	var pb := _v[b]
	var pc := _v[c]
	var cruz := (pb - pa).cross(pc - pa)
	if cruz.length_squared() < 1e-14:
		return
	var media := _n[a] + _n[b] + _n[c]
	# Godot dibuja de frente los triángulos en sentido horario
	if cruz.dot(media) > 0.0:
		_i.append_array([a, c, b])
	else:
		_i.append_array([a, b, c])


# ---------------------------------------------------------------- formas

## Superficie de revolución alrededor del eje Y. perfil: puntos (radio, altura) de abajo arriba.
func torno(perfil: PackedVector2Array, color: Color, patron := Patron.LISO, lados := 20) -> void:
	var col := _color(color, patron)
	var pos := []
	var nor := []
	var n := perfil.size()
	for f in n:
		var p := perfil[f]
		var t := perfil[mini(f + 1, n - 1)] - perfil[maxi(f - 1, 0)]
		var n2 := Vector2(t.y, -t.x).normalized()
		if p.x < 0.0005:
			n2 = Vector2(0.0, -1.0 if f == 0 else 1.0)
		for j in lados:
			var ang := TAU * j / lados
			var cs := cos(ang)
			var sn := sin(ang)
			pos.append(Vector3(p.x * cs, p.y, p.x * sn))
			nor.append(Vector3(n2.x * cs, n2.y, n2.x * sn))
	_rejilla(pos, nor, n, lados, col, true)


func elipsoide(centro: Vector3, radios: Vector3, color: Color, patron := Patron.LISO, lados := 18, rot := Vector3.ZERO) -> void:
	var perfil := PackedVector2Array()
	var anillos := maxi(lados / 2, 6)
	for k in anillos + 1:
		var a := -PI * 0.5 + PI * k / anillos
		perfil.append(Vector2(cos(a), sin(a)))
	empujar(en(centro, rot, radios))
	torno(perfil, color, patron, lados)
	sacar()


func esfera(centro: Vector3, radio: float, color: Color, patron := Patron.LISO, lados := 16) -> void:
	elipsoide(centro, Vector3.ONE * radio, color, patron, lados)


## Cápsula vertical (eje Y) con radios distintos abajo y arriba.
func capsula(centro: Vector3, alto: float, radio_abajo: float, radio_arriba: float, color: Color, patron := Patron.LISO, lados := 16, rot := Vector3.ZERO) -> void:
	var perfil := PackedVector2Array()
	var h := alto * 0.5
	for k in 5:
		var a := -PI * 0.5 + PI * 0.5 * k / 4.0
		perfil.append(Vector2(cos(a) * radio_abajo, -h + sin(a) * radio_abajo + radio_abajo))
	for k in 5:
		var a := PI * 0.5 * k / 4.0
		perfil.append(Vector2(cos(a) * radio_arriba, h - radio_arriba + sin(a) * radio_arriba))
	empujar(en(centro, rot))
	torno(perfil, color, patron, lados)
	sacar()


## Tubo redondeado entre dos puntos (brazos, palos, asas).
func tubo(a: Vector3, b: Vector3, radio_a: float, radio_b: float, color: Color, patron := Patron.LISO, lados := 12) -> void:
	var largo := a.distance_to(b) + radio_a + radio_b
	empujar(entre(a, b))
	var perfil := PackedVector2Array()
	var h := largo * 0.5
	for k in 4:
		var ang := -PI * 0.5 + PI * 0.5 * k / 3.0
		perfil.append(Vector2(cos(ang) * radio_a, -h + radio_a + sin(ang) * radio_a))
	for k in 4:
		var ang := PI * 0.5 * k / 3.0
		perfil.append(Vector2(cos(ang) * radio_b, h - radio_b + sin(ang) * radio_b))
	torno(perfil, color, patron, lados)
	sacar()


## Cilindro con el borde biselado (queda blandito, como de dibujo).
func cilindro(centro: Vector3, radio: float, alto: float, color: Color, patron := Patron.LISO, bisel := 0.02, lados := 20, rot := Vector3.ZERO) -> void:
	var h := alto * 0.5
	var b := minf(bisel, minf(radio, h) * 0.9)
	var perfil := PackedVector2Array([
		Vector2(0, -h), Vector2(radio - b, -h),
		Vector2(radio - b * 0.3, -h + b * 0.3), Vector2(radio, -h + b),
		Vector2(radio, h - b), Vector2(radio - b * 0.3, h - b * 0.3),
		Vector2(radio - b, h), Vector2(0, h),
	])
	empujar(en(centro, rot))
	torno(perfil, color, patron, lados)
	sacar()


func cono(centro: Vector3, radio: float, alto: float, color: Color, patron := Patron.LISO, lados := 14, rot := Vector3.ZERO) -> void:
	var h := alto * 0.5
	var perfil := PackedVector2Array([
		Vector2(0, -h), Vector2(radio * 0.9, -h), Vector2(radio, -h + alto * 0.06),
		Vector2(radio * 0.5, 0.0), Vector2(radio * 0.08, h - alto * 0.04), Vector2(0, h),
	])
	empujar(en(centro, rot))
	torno(perfil, color, patron, lados)
	sacar()


## Caja con aristas redondeadas.
func caja(centro: Vector3, tam: Vector3, color: Color, patron := Patron.LISO, radio := 0.03, rot := Vector3.ZERO) -> void:
	var r := minf(radio, minf(tam.x, minf(tam.y, tam.z)) * 0.49)
	var interior := tam * 0.5 - Vector3.ONE * r
	var muestras := []
	for eje in 3:
		var lista := PackedFloat32Array()
		var lado: float = interior[eje]
		for k in 4:
			lista.append(-lado - r * cos(PI * 0.5 * k / 3.0))
		lista.append(lado * -0.33)
		lista.append(lado * 0.33)
		for k in 4:
			lista.append(lado + r * sin(PI * 0.5 * k / 3.0))
		muestras.append(lista)
	var col := _color(color, patron)
	empujar(en(centro, rot))
	# Seis caras: (eje fijo, signo)
	for eje in 3:
		for signo in [-1.0, 1.0]:
			var u_eje := (eje + 1) % 3
			var v_eje := (eje + 2) % 3
			var us: PackedFloat32Array = muestras[u_eje]
			var vs: PackedFloat32Array = muestras[v_eje]
			var pos := []
			var nor := []
			for vi in vs.size():
				for ui in us.size():
					var p := Vector3.ZERO
					p[eje] = signo * (interior[eje] + r)
					p[u_eje] = us[ui]
					p[v_eje] = vs[vi]
					var pinz := p.clamp(-interior, interior)
					var dir := (p - pinz).normalized()
					pos.append(pinz + dir * r)
					nor.append(dir)
			_rejilla(pos, nor, vs.size(), us.size(), col, false)
	sacar()


## Toro (aro) tumbado en el plano XZ.
func toro(centro: Vector3, radio: float, grosor: float, color: Color, patron := Patron.LISO, lados := 20, seccion := 8, rot := Vector3.ZERO, arco := TAU) -> void:
	var col := _color(color, patron)
	var pos := []
	var nor := []
	var cerrado := absf(arco - TAU) < 0.001
	var filas := lados if cerrado else lados + 1
	for f in filas:
		var a := arco * f / lados
		var dir := Vector3(cos(a), 0.0, sin(a))
		for j in seccion:
			var b := TAU * j / seccion
			var n := dir * cos(b) + Vector3.UP * sin(b)
			pos.append(dir * radio + n * grosor)
			nor.append(n)
	empujar(en(centro, rot))
	if cerrado:
		# Repetimos la primera fila al final para cerrar el aro
		for j in seccion:
			pos.append(pos[j])
			nor.append(nor[j])
		filas += 1
	_rejilla(pos, nor, filas, seccion, col, true)
	sacar()


# ---------------------------------------------------------------- resultado

func vacio() -> bool:
	return _v.is_empty()


func malla() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	if not _v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, Estilo.material_toon())
	return m
