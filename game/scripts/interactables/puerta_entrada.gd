extends Node2D

## Puerta de entrada de los niveles 2+ (en la pared izquierda, enlazando con la salida del nivel anterior).
## Soporta apertura abatible (boutique) o doble reja deslizante en pasaje rocoso (cavernas).
@export var apertura_deslizante: bool = false
@export var color_luz_entrada: Color = Color(1.0, 0.96, 0.78, 0.34)

@onready var hoja_puerta: Node2D = $HojaPuerta
@onready var hoja_puerta_2: Node2D = get_node_or_null("HojaPuerta2")
@onready var luz_exterior: Polygon2D = get_node_or_null("LuzExterior")

var _y_hoja1_cerrada: float = 0.0
var _y_hoja2_cerrada: float = 0.0
var _posiciones_guardadas: bool = false


func _asegurar_posiciones_base() -> void:
	if _posiciones_guardadas:
		return
	_posiciones_guardadas = true
	if hoja_puerta != null:
		_y_hoja1_cerrada = hoja_puerta.position.y
	if hoja_puerta_2 != null:
		_y_hoja2_cerrada = hoja_puerta_2.position.y


func preparar_abierta() -> void:
	_asegurar_posiciones_base()
	if apertura_deslizante:
		if hoja_puerta != null:
			hoja_puerta.position.y = _y_hoja1_cerrada - 42.0
		if hoja_puerta_2 != null:
			hoja_puerta_2.position.y = _y_hoja2_cerrada + 42.0
	elif hoja_puerta != null:
		hoja_puerta.rotation = -1.25
	if luz_exterior != null:
		luz_exterior.show()
		luz_exterior.color = color_luz_entrada


func cerrar_puerta() -> void:
	_asegurar_posiciones_base()
	GestorSFX.reproducir("ascensor_reja" if apertura_deslizante else "puerta_abrir", -8.0, 0.95)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_IN_OUT)
	if apertura_deslizante:
		if hoja_puerta != null:
			tw.tween_property(hoja_puerta, "position:y", _y_hoja1_cerrada, 0.38)
		if hoja_puerta_2 != null:
			tw.tween_property(hoja_puerta_2, "position:y", _y_hoja2_cerrada, 0.38)
	elif hoja_puerta != null:
		tw.tween_property(hoja_puerta, "rotation", 0.0, 0.36)
	if luz_exterior != null:
		tw.tween_property(luz_exterior, "color", Color(color_luz_entrada.r, color_luz_entrada.g, color_luz_entrada.b, 0.0), 0.34)
		tw.chain().tween_callback(luz_exterior.hide)
