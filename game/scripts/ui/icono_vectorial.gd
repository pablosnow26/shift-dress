class_name IconoVectorial
extends Control

## Renderizador vectorial anti-aliased para símbolos y flechas de interfaz.
## Sustituye glifos Unicode/emoji borrosos de fuentes del sistema por formas geométricas nítidas.

@export var tipo: String = "rombo"
@export var color_icono: Color = Color(0.95, 0.80, 0.44, 1.0)
@export var color_borde: Color = Color(0.14, 0.06, 0.16, 0.65)
@export var tamano_icono: float = 20.0


static func crear(p_tipo: String, p_tamano: float = 20.0, p_color: Color = Color(0.95, 0.80, 0.44, 1.0)) -> IconoVectorial:
	var ic := IconoVectorial.new()
	ic.tipo = p_tipo
	ic.tamano_icono = p_tamano
	ic.color_icono = p_color
	ic.custom_minimum_size = Vector2(p_tamano, p_tamano)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.42
	if r <= 1.0:
		r = tamano_icono * 0.42

	match tipo:
		"play":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.65, -r * 0.88),
				c + Vector2(r * 0.92, 0.0),
				c + Vector2(-r * 0.65, r * 0.88)
			])
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.4)

		"flecha_arriba":
			var pts := PackedVector2Array([
				c + Vector2(0.0, -r * 0.92),
				c + Vector2(r * 0.86, r * 0.12),
				c + Vector2(r * 0.34, r * 0.12),
				c + Vector2(r * 0.34, r * 0.88),
				c + Vector2(-r * 0.34, r * 0.88),
				c + Vector2(-r * 0.34, r * 0.12),
				c + Vector2(-r * 0.86, r * 0.12)
			])
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.2)

		"flecha_abajo":
			var pts := PackedVector2Array([
				c + Vector2(0.0, r * 0.92),
				c + Vector2(r * 0.86, -r * 0.12),
				c + Vector2(r * 0.34, -r * 0.12),
				c + Vector2(r * 0.34, -r * 0.88),
				c + Vector2(-r * 0.34, -r * 0.88),
				c + Vector2(-r * 0.34, -r * 0.12),
				c + Vector2(-r * 0.86, -r * 0.12)
			])
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.2)

		"flecha_izq":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.92, 0.0),
				c + Vector2(r * 0.12, -r * 0.86),
				c + Vector2(r * 0.12, -r * 0.34),
				c + Vector2(r * 0.88, -r * 0.34),
				c + Vector2(r * 0.88, r * 0.34),
				c + Vector2(r * 0.12, r * 0.34),
				c + Vector2(r * 0.12, r * 0.86)
			])
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.2)

		"flecha_der":
			var pts := PackedVector2Array([
				c + Vector2(r * 0.92, 0.0),
				c + Vector2(-r * 0.12, -r * 0.86),
				c + Vector2(-r * 0.12, -r * 0.34),
				c + Vector2(-r * 0.88, -r * 0.34),
				c + Vector2(-r * 0.88, r * 0.34),
				c + Vector2(-r * 0.12, r * 0.34),
				c + Vector2(-r * 0.12, r * 0.86)
			])
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.2)

		"rombo":
			var pts := PackedVector2Array([
				c + Vector2(0.0, -r * 0.96),
				c + Vector2(r * 0.42, -r * 0.32),
				c + Vector2(r * 0.96, 0.0),
				c + Vector2(r * 0.42, r * 0.32),
				c + Vector2(0.0, r * 0.96),
				c + Vector2(-r * 0.42, r * 0.32),
				c + Vector2(-r * 0.96, 0.0),
				c + Vector2(-r * 0.42, -r * 0.32)
			])
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.1)

		"estrella":
			var pts := PackedVector2Array()
			for i in range(10):
				var ang: float = -PI * 0.5 + float(i) * PI * 0.2
				var rad: float = r * (0.98 if i % 2 == 0 else 0.44)
				pts.append(c + Vector2(cos(ang) * rad, sin(ang) * rad))
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.2)

		"estrella_vacia":
			var pts := PackedVector2Array()
			for i in range(10):
				var ang: float = -PI * 0.5 + float(i) * PI * 0.2
				var rad: float = r * (0.92 if i % 2 == 0 else 0.42)
				pts.append(c + Vector2(cos(ang) * rad, sin(ang) * rad))
			draw_colored_polygon(pts, Color(color_icono.r, color_icono.g, color_icono.b, 0.26))
			pts.append(pts[0])
			draw_polyline(pts, Color(color_icono.r, color_icono.g, color_icono.b, 0.52), 1.6, true)

		"cerrar":
			var d: float = r * 0.68
			draw_line(c + Vector2(-d, -d), c + Vector2(d, d), color_icono, 2.8, true)
			draw_line(c + Vector2(d, -d), c + Vector2(-d, d), color_icono, 2.8, true)

		"reiniciar":
			draw_arc(c, r * 0.72, -PI * 0.25, PI * 1.45, 22, color_icono, 2.8, true)
			var tip := c + Vector2(cos(-PI * 0.25), sin(-PI * 0.25)) * (r * 0.72)
			var tri := PackedVector2Array([
				tip + Vector2(r * 0.28, -r * 0.36),
				tip + Vector2(r * 0.34, r * 0.30),
				tip + Vector2(-r * 0.34, r * 0.08)
			])
			draw_colored_polygon(tri, color_icono)

		"casa":
			var techo := PackedVector2Array([
				c + Vector2(0.0, -r * 0.90),
				c + Vector2(r * 0.95, -r * 0.04),
				c + Vector2(-r * 0.95, -r * 0.04)
			])
			draw_colored_polygon(techo, color_icono)
			draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.06), Vector2(r * 1.24, r * 0.92)), color_icono)
			draw_rect(Rect2(c + Vector2(-r * 0.20, r * 0.26), Vector2(r * 0.40, r * 0.60)), color_borde)

		"interrogacion":
			draw_arc(c + Vector2(0.0, -r * 0.30), r * 0.46, PI * 1.05, TAU + PI * 0.25, 18, color_icono, 3.0, true)
			draw_line(c + Vector2(r * 0.30, 0.0), c + Vector2(0.0, r * 0.32), color_icono, 3.0, true)
			draw_circle(c + Vector2(0.0, r * 0.76), r * 0.18, color_icono)

		"llama":
			var pts := PackedVector2Array([
				c + Vector2(0.0, -r * 0.98),
				c + Vector2(r * 0.56, -r * 0.16),
				c + Vector2(r * 0.72, r * 0.36),
				c + Vector2(r * 0.38, r * 0.88),
				c + Vector2(0.0, r * 0.96),
				c + Vector2(-r * 0.42, r * 0.84),
				c + Vector2(-r * 0.72, r * 0.32),
				c + Vector2(-r * 0.44, -r * 0.22)
			])
			draw_colored_polygon(pts, color_icono)
			var centro_pts := PackedVector2Array([
				c + Vector2(0.0, -r * 0.22),
				c + Vector2(r * 0.28, r * 0.40),
				c + Vector2(0.0, r * 0.74),
				c + Vector2(-r * 0.28, r * 0.40)
			])
			draw_colored_polygon(centro_pts, Color(1.0, 0.94, 0.68, 0.95))

		"ia":
			# Nodo de grafo/malla de navegación (3 vértices conectados + punto central)
			var p1 := c + Vector2(0.0, -r * 0.80)
			var p2 := c + Vector2(r * 0.78, r * 0.56)
			var p3 := c + Vector2(-r * 0.78, r * 0.56)
			draw_line(p1, p2, color_icono, 2.2, true)
			draw_line(p2, p3, color_icono, 2.2, true)
			draw_line(p3, p1, color_icono, 2.2, true)
			draw_circle(p1, r * 0.24, color_icono)
			draw_circle(p2, r * 0.24, color_icono)
			draw_circle(p3, r * 0.24, color_icono)
			draw_circle(c + Vector2(0.0, r * 0.12), r * 0.18, Color.WHITE)

		"escudo":
			var pts := PackedVector2Array([
				c + Vector2(0.0, -r * 0.95),
				c + Vector2(r * 0.82, -r * 0.55),
				c + Vector2(r * 0.68, r * 0.30),
				c + Vector2(0.0, r * 0.96),
				c + Vector2(-r * 0.68, r * 0.30),
				c + Vector2(-r * 0.82, -r * 0.55)
			])
			draw_colored_polygon(pts, color_icono)
			_trazar_contorno(pts, 1.3)

		"nota":
			draw_circle(c + Vector2(-r * 0.48, r * 0.52), r * 0.30, color_icono)
			draw_circle(c + Vector2(r * 0.44, r * 0.36), r * 0.30, color_icono)
			draw_line(c + Vector2(-r * 0.22, r * 0.48), c + Vector2(-r * 0.22, -r * 0.68), color_icono, 2.5, true)
			draw_line(c + Vector2(r * 0.70, r * 0.32), c + Vector2(r * 0.70, -r * 0.84), color_icono, 2.5, true)
			draw_line(c + Vector2(-r * 0.26, -r * 0.64), c + Vector2(r * 0.74, -r * 0.82), color_icono, 3.6, true)

		"nota_off":
			draw_circle(c + Vector2(-r * 0.48, r * 0.52), r * 0.28, color_icono)
			draw_circle(c + Vector2(r * 0.44, r * 0.36), r * 0.28, color_icono)
			draw_line(c + Vector2(-r * 0.22, r * 0.48), c + Vector2(-r * 0.22, -r * 0.68), color_icono, 2.2, true)
			draw_line(c + Vector2(r * 0.70, r * 0.32), c + Vector2(r * 0.70, -r * 0.84), color_icono, 2.2, true)
			draw_line(c + Vector2(-r * 0.26, -r * 0.64), c + Vector2(r * 0.74, -r * 0.82), color_icono, 3.2, true)
			draw_line(c + Vector2(-r * 0.82, -r * 0.78), c + Vector2(r * 0.82, r * 0.78), Color(0.95, 0.34, 0.36, 1.0), 2.8, true)


func _trazar_contorno(pts: PackedVector2Array, grosor: float) -> void:
	var cerrado := PackedVector2Array(pts)
	cerrado.append(pts[0])
	draw_polyline(cerrado, color_borde, grosor, true)
