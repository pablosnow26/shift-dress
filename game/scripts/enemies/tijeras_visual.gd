class_name TijerasVisual
extends Node2D

## Componente visual vectorial de tijeras de sastrería boutique:
## - Se usa tanto en tamaño pequeño en manos de la modista como en tamaño grande
##   durante la cinemática de corte sobre el vestido.
@export var apertura_grados: float = 28.0:
	set(valor):
		apertura_grados = valor
		queue_redraw()

@export var intensidad_destello: float = 0.0:
	set(valor):
		intensidad_destello = clampf(valor, 0.0, 1.0)
		queue_redraw()

@export var color_acero_claro: Color = Color(0.93, 0.96, 1.0, 1.0)
@export var color_acero_sombra: Color = Color(0.68, 0.74, 0.84, 1.0)
@export var color_mango_oro: Color = Color(0.88, 0.66, 0.20, 1.0)
@export var color_borde: Color = Color(0.24, 0.11, 0.17, 0.96)


func _draw() -> void:
	var semi_rad: float = deg_to_rad(apertura_grados * 0.5)

	# 1. Hoja inferior + ojo superior del mango
	_dibujar_mitad_tijera(semi_rad, 1.0)
	# 2. Hoja superior + ojo inferior del mango
	_dibujar_mitad_tijera(-semi_rad, -1.0)

	# 3. Tornillo central de latón dorado en el eje de giro
	draw_circle(Vector2.ZERO, 5.2, color_borde)
	draw_circle(Vector2.ZERO, 3.8, color_mango_oro)
	draw_circle(Vector2(-1.0, -1.0), 1.4, Color(1.0, 0.96, 0.80, 0.95))

	# 4. Destello de corte ("¡Chas!") cuando las hojas se cierran
	if intensidad_destello > 0.01:
		var a: float = intensidad_destello
		var centro_corte := Vector2(24.0, 0.0)
		var largo_linea: float = 42.0 * (0.6 + 0.4 * a)
		draw_line(
			centro_corte + Vector2(-largo_linea, -largo_linea * 0.35),
			centro_corte + Vector2(largo_linea, largo_linea * 0.35),
			Color(1.0, 0.98, 0.90, a * 0.92),
			3.0,
			true
		)
		draw_line(
			centro_corte + Vector2(-largo_linea * 0.5, largo_linea * 0.55),
			centro_corte + Vector2(largo_linea * 0.5, -largo_linea * 0.55),
			Color(1.0, 0.86, 0.92, a * 0.85),
			2.2,
			true
		)
		draw_circle(centro_corte, 9.0 * a, Color(1.0, 0.97, 0.82, a * 0.75))


func _dibujar_mitad_tijera(angulo: float, signo_y: float) -> void:
	draw_set_transform(Vector2.ZERO, angulo, Vector2.ONE)

	# Hoja de acero afilada hacia +X
	var hoja_borde := PackedVector2Array([
		Vector2(-6.0, -4.5 * signo_y),
		Vector2(54.0, -1.2 * signo_y),
		Vector2(45.0, 6.2 * signo_y),
		Vector2(-6.0, 5.2 * signo_y)
	])
	var hoja_acero := PackedVector2Array([
		Vector2(-4.0, -2.8 * signo_y),
		Vector2(50.0, -0.8 * signo_y),
		Vector2(42.5, 4.4 * signo_y),
		Vector2(-4.0, 3.6 * signo_y)
	])
	var hoja_bisel := PackedVector2Array([
		Vector2(-2.0, -2.2 * signo_y),
		Vector2(48.0, -0.6 * signo_y),
		Vector2(43.0, 1.5 * signo_y),
		Vector2(-2.0, 0.8 * signo_y)
	])

	draw_colored_polygon(hoja_borde, color_borde)
	draw_colored_polygon(hoja_acero, color_acero_sombra)
	draw_colored_polygon(hoja_bisel, color_acero_claro)

	# Espiga y anillo dorado del mango hacia -X
	var tallo_borde := PackedVector2Array([
		Vector2(-3.0, -3.5 * signo_y),
		Vector2(-21.0, -10.5 * signo_y),
		Vector2(-23.0, -4.2 * signo_y),
		Vector2(-4.0, 2.5 * signo_y)
	])
	var tallo_oro := PackedVector2Array([
		Vector2(-4.0, -2.0 * signo_y),
		Vector2(-20.5, -8.8 * signo_y),
		Vector2(-21.8, -5.4 * signo_y),
		Vector2(-4.8, 1.0 * signo_y)
	])
	draw_colored_polygon(tallo_borde, color_borde)
	draw_colored_polygon(tallo_oro, color_mango_oro)

	var centro_ojo := Vector2(-30.0, -12.5 * signo_y)
	draw_arc(centro_ojo, 10.5, 0.0, TAU, 24, color_borde, 6.4, true)
	draw_arc(centro_ojo, 10.5, 0.0, TAU, 24, color_mango_oro, 3.6, true)
	draw_arc(centro_ojo, 11.2, -0.8, 1.2, 12, Color(1.0, 0.94, 0.72, 0.85), 1.4, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
