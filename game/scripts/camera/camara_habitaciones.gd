extends Camera2D

## Desplaza suavemente la cámara cenital hacia el centro de una nueva habitación al cruzar una puerta
@export var duracion_transicion: float = 0.65

var tween_activo: Tween = null


func mover_a_habitacion(nueva_posicion: Vector2) -> void:
	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()

	tween_activo = create_tween()
	tween_activo.set_trans(Tween.TRANS_CUBIC)
	tween_activo.set_ease(Tween.EASE_IN_OUT)
	tween_activo.tween_property(self, "global_position", nueva_posicion, duracion_transicion)
