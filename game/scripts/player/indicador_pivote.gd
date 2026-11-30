extends Node2D

## Indicador visual del pivote:
## - Activo (pulsando Arriba/Abajo): anillo dorado pulsante.
## - Modo tutorial (dentro del probador): parpadeo suave en ambos pivotes para guiar al jugador.
## - Normal inactivo: punto discreto.
@export var color_activo: Color = Color(1.0, 0.90, 0.42, 0.92)
@export var color_tutorial: Color = Color(1.0, 0.94, 0.65, 0.85)
@export var color_inactivo: Color = Color(1.0, 0.96, 0.88, 0.22)
@export var radio_activo: float = 6.0
@export var radio_inactivo: float = 2.0

var activo: bool = false
var modo_tutorial: bool = false
var _tiempo: float = 0.0


func establecer_activo(es_activo: bool) -> void:
	if activo != es_activo:
		activo = es_activo
		queue_redraw()


func establecer_modo_tutorial(en_tutorial: bool) -> void:
	if modo_tutorial != en_tutorial:
		modo_tutorial = en_tutorial
		queue_redraw()


func _process(delta: float) -> void:
	if activo or modo_tutorial:
		_tiempo += delta
		queue_redraw()


func _draw() -> void:
	if activo:
		var pulso: float = 1.0 + 0.14 * sin(_tiempo * 8.0)
		var radio_exterior: float = radio_activo * pulso
		draw_circle(Vector2.ZERO, radio_exterior + 2.0, Color(color_activo.r, color_activo.g, color_activo.b, 0.20))
		draw_arc(Vector2.ZERO, radio_exterior, 0.0, TAU, 24, color_activo, 1.6, true)
		draw_circle(Vector2.ZERO, 2.2, Color(1.0, 1.0, 1.0, 0.92))
	elif modo_tutorial:
		# Parpadeo suave mientras el vestido está dentro del probador
		var onda: float = 0.5 + 0.5 * sin(_tiempo * 5.0)
		var alpha_anillo: float = lerpf(0.20, color_tutorial.a, onda)
		var radio_tut: float = lerpf(4.2, 6.2, onda)
		draw_circle(Vector2.ZERO, radio_tut + 1.5, Color(color_tutorial.r, color_tutorial.g, color_tutorial.b, alpha_anillo * 0.22))
		draw_arc(Vector2.ZERO, radio_tut, 0.0, TAU, 24, Color(color_tutorial.r, color_tutorial.g, color_tutorial.b, alpha_anillo), 1.4, true)
		draw_circle(Vector2.ZERO, 2.0, Color(1.0, 1.0, 1.0, alpha_anillo))
	else:
		draw_circle(Vector2.ZERO, radio_inactivo, color_inactivo)
