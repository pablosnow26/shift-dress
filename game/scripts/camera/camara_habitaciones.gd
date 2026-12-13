extends Camera2D

## Cámara 2D cenital versátil:
## - Modo seguimiento cercano sobre el vestido (con límites pegados a las paredes de la tienda).
## - Transiciones suaves con Tween para entrada por puerta, salida de habitación y cinemáticas.
@export var duracion_transicion: float = 0.65
@export var zoom_seguimiento: Vector2 = Vector2(1.28, 1.28)
@export var velocidad_seguimiento: float = 7.5
@export var limites_tienda: Rect2i = Rect2i(0, 0, 1280, 720)

var objetivo_seguimiento: Node2D = null
var siguiendo: bool = false
var _pausada_por_cinematica: bool = false
var tween_activo: Tween = null


func _ready() -> void:
	limit_smoothed = true


func _process(delta: float) -> void:
	if not siguiendo or _pausada_por_cinematica:
		return
	if objetivo_seguimiento == null or not is_instance_valid(objetivo_seguimiento):
		return

	var pos_objetivo: Vector2 = _clamping_a_limites(objetivo_seguimiento.global_position)
	global_position = global_position.lerp(pos_objetivo, minf(1.0, delta * velocidad_seguimiento))


## Activa el seguimiento cercano cenital sobre el vestido (con acercamiento suave opcional)
func iniciar_seguimiento(objetivo: Node2D, con_transicion_zoom: bool = true) -> void:
	objetivo_seguimiento = objetivo
	_pausada_por_cinematica = false
	_aplicar_limites_tienda(true)

	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()

	if con_transicion_zoom and objetivo != null and is_instance_valid(objetivo):
		siguiendo = false
		var pos_inicial_seg: Vector2 = _clamping_a_limites(objetivo.global_position)
		tween_activo = create_tween()
		tween_activo.set_parallel(true)
		tween_activo.set_trans(Tween.TRANS_CUBIC)
		tween_activo.set_ease(Tween.EASE_IN_OUT)
		tween_activo.tween_property(self, "zoom", zoom_seguimiento, 0.55)
		tween_activo.tween_property(self, "global_position", pos_inicial_seg, 0.55)
		tween_activo.chain().tween_callback(func() -> void: siguiendo = true)
	else:
		zoom = zoom_seguimiento
		siguiendo = true


## Pausa temporalmente el seguimiento (ej. durante la cinemática de tijeras de la modista)
func pausar_seguimiento(pausar: bool) -> void:
	_pausada_por_cinematica = pausar
	if pausar:
		_aplicar_limites_tienda(false)
	else:
		_aplicar_limites_tienda(true)


## Desplaza suavemente la cámara cenital hacia el centro de la nueva habitación / puerta de salida
func mover_a_habitacion(nueva_posicion: Vector2) -> void:
	siguiendo = false
	_pausada_por_cinematica = false
	_aplicar_limites_tienda(false)

	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()

	tween_activo = create_tween()
	tween_activo.set_parallel(true)
	tween_activo.set_trans(Tween.TRANS_CUBIC)
	tween_activo.set_ease(Tween.EASE_IN_OUT)
	tween_activo.tween_property(self, "global_position", nueva_posicion, duracion_transicion)
	tween_activo.tween_property(self, "zoom", Vector2(1.02, 1.02), duracion_transicion)


func _aplicar_limites_tienda(activos: bool) -> void:
	if activos:
		limit_left = limites_tienda.position.x
		limit_top = limites_tienda.position.y
		limit_right = limites_tienda.position.x + limites_tienda.size.x
		limit_bottom = limites_tienda.position.y + limites_tienda.size.y
	else:
		limit_left = -10000000
		limit_top = -10000000
		limit_right = 10000000
		limit_bottom = 10000000


func _clamping_a_limites(pos: Vector2) -> Vector2:
	var tam_vista: Vector2 = get_viewport_rect().size / zoom_seguimiento
	var medio: Vector2 = tam_vista * 0.5
	var min_x: float = float(limites_tienda.position.x) + medio.x
	var max_x: float = float(limites_tienda.position.x + limites_tienda.size.x) - medio.x
	var min_y: float = float(limites_tienda.position.y) + medio.y
	var max_y: float = float(limites_tienda.position.y + limites_tienda.size.y) - medio.y

	var x_final: float = clampf(pos.x, min_x, max_x) if min_x <= max_x else float(limites_tienda.position.x) + float(limites_tienda.size.x) * 0.5
	var y_final: float = clampf(pos.y, min_y, max_y) if min_y <= max_y else float(limites_tienda.position.y) + float(limites_tienda.size.y) * 0.5
	return Vector2(x_final, y_final)
