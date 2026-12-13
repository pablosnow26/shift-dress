extends Node2D

## Puerta de entrada de los niveles 2+ (en la pared izquierda, enlazando con la salida del nivel anterior).
## Comienza abierta para dejar entrar al vestido y se cierra suavemente detrás de él.
@onready var hoja_puerta: Node2D = $HojaPuerta
@onready var luz_exterior: Polygon2D = get_node_or_null("LuzExterior")


func preparar_abierta() -> void:
	if hoja_puerta != null:
		hoja_puerta.rotation = -1.25
	if luz_exterior != null:
		luz_exterior.show()
		luz_exterior.color = Color(1.0, 0.96, 0.78, 0.34)


func cerrar_puerta() -> void:
	GestorSFX.reproducir("puerta_abrir", -8.0, 0.85)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_IN_OUT)
	if hoja_puerta != null:
		tw.tween_property(hoja_puerta, "rotation", 0.0, 0.36)
	if luz_exterior != null:
		tw.tween_property(luz_exterior, "color", Color(1.0, 0.96, 0.78, 0.0), 0.32)
		tw.chain().tween_callback(luz_exterior.hide)
