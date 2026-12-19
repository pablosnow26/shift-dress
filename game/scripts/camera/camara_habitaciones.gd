extends Camera2D

## Cámara 2D cenital versátil:
## - Modo plano general (Niveles 1-3) o modo exploración dinámica con seguimiento suave,
##   anticipación de movimiento y vista panorámica instantánea con [Tab] / [V] (Nivel 4).
## - Transiciones cinematográficas con Tween para entrada/salida y paneos de eventos (ej. apertura de reja).

signal vista_mapa_cambiada(activa: bool)

@export var duracion_transicion: float = 0.65
@export var zoom_seguimiento: Vector2 = Vector2(1.28, 1.28)
@export var zoom_general: Vector2 = Vector2(0.95, 0.95)
@export var velocidad_seguimiento: float = 7.2
@export var anticipacion_px: float = 34.0
@export var limites_tienda: Rect2i = Rect2i(0, 0, 1280, 720)

var objetivo_seguimiento: Node2D = null
var siguiendo: bool = false
var modo_exploracion_activo: bool = false
var _vista_general_toggle: bool = false
var _vista_general_manteniendo: bool = false
var _bloqueado_por_mapa: bool = false
var _en_vista_mapa_anterior: bool = false
var _pausada_por_cinematica: bool = false
var tween_activo: Tween = null


func _ready() -> void:
	limit_smoothed = true


func _unhandled_input(event: InputEvent) -> void:
	if not modo_exploracion_activo or _pausada_por_cinematica or get_tree().paused:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.keycode == KEY_TAB and not kev.echo:
			_vista_general_manteniendo = kev.pressed
			_actualizar_bloqueo_por_mapa()
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_V and kev.pressed and not kev.echo:
			_vista_general_toggle = not _vista_general_toggle
			GestorSFX.reproducir("boton", -12.0, 1.18 if _vista_general_toggle else 0.92)
			_actualizar_bloqueo_por_mapa()
			get_viewport().set_input_as_handled()


func _actualizar_bloqueo_por_mapa() -> void:
	var en_mapa: bool = modo_exploracion_activo and (_vista_general_manteniendo or _vista_general_toggle)
	if en_mapa == _en_vista_mapa_anterior:
		return
	_en_vista_mapa_anterior = en_mapa

	if en_mapa:
		if objetivo_seguimiento != null and is_instance_valid(objetivo_seguimiento) and "puede_moverse" in objetivo_seguimiento:
			if objetivo_seguimiento.puede_moverse:
				objetivo_seguimiento.puede_moverse = false
				if "velocity" in objetivo_seguimiento:
					objetivo_seguimiento.velocity = Vector2.ZERO
				_bloqueado_por_mapa = true
	else:
		_liberar_bloqueo_mapa()

	vista_mapa_cambiada.emit(en_mapa)


func _liberar_bloqueo_mapa() -> void:
	if _bloqueado_por_mapa:
		_bloqueado_por_mapa = false
		if objetivo_seguimiento != null and is_instance_valid(objetivo_seguimiento) and "puede_moverse" in objetivo_seguimiento:
			objetivo_seguimiento.puede_moverse = true


func _process(delta: float) -> void:
	if not siguiendo or _pausada_por_cinematica:
		return
	if objetivo_seguimiento == null or not is_instance_valid(objetivo_seguimiento):
		return

	var en_panoramica: bool = modo_exploracion_activo and (_vista_general_manteniendo or _vista_general_toggle)
	var zoom_meta: Vector2 = zoom_general if en_panoramica else zoom_seguimiento
	zoom = zoom.lerp(zoom_meta, minf(1.0, delta * 6.5))

	var pos_objetivo: Vector2
	if en_panoramica:
		pos_objetivo = Vector2(
			float(limites_tienda.position.x) + float(limites_tienda.size.x) * 0.5,
			float(limites_tienda.position.y) + float(limites_tienda.size.y) * 0.5
		)
	else:
		var offset_look: Vector2 = Vector2.ZERO
		if "velocidad_real_estimada" in objetivo_seguimiento:
			var vel: Vector2 = objetivo_seguimiento.velocidad_real_estimada
			if vel.length() > 14.0:
				offset_look = vel.normalized() * minf(anticipacion_px, vel.length() * 0.22)
		pos_objetivo = _clamping_a_limites_para_zoom(objetivo_seguimiento.global_position + offset_look, zoom)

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
		var pos_inicial_seg: Vector2 = _clamping_a_limites_para_zoom(objetivo.global_position, zoom_seguimiento)
		tween_activo = create_tween()
		tween_activo.set_parallel(true)
		tween_activo.set_trans(Tween.TRANS_CUBIC)
		tween_activo.set_ease(Tween.EASE_IN_OUT)
		tween_activo.tween_property(self, "zoom", zoom_seguimiento, 0.72)
		tween_activo.tween_property(self, "global_position", pos_inicial_seg, 0.72)
		tween_activo.chain().tween_callback(func() -> void: siguiendo = true)
	else:
		zoom = zoom_seguimiento
		siguiendo = true


## Modo exploración dinámica para el Nivel 4: acerca la cámara al vestido con anticipación
## y permite consultar el mapa completo en cualquier momento con [Tab] o [V].
func activar_modo_exploracion(objetivo: Node2D, zoom_cerca: float = 1.32, zoom_mapa: float = 0.95) -> void:
	zoom_seguimiento = Vector2(zoom_cerca, zoom_cerca)
	zoom_general = Vector2(zoom_mapa, zoom_mapa)
	modo_exploracion_activo = true
	_vista_general_toggle = false
	_vista_general_manteniendo = false
	iniciar_seguimiento(objetivo, true)


## Abre suavemente al plano general completo del nivel (ej. al vestir el maniquí)
func abrir_plano_general(duracion: float = 0.85) -> void:
	modo_exploracion_activo = false
	_vista_general_toggle = false
	_vista_general_manteniendo = false
	_en_vista_mapa_anterior = false
	_liberar_bloqueo_mapa()
	vista_mapa_cambiada.emit(false)
	siguiendo = false
	_pausada_por_cinematica = false
	_aplicar_limites_tienda(false)

	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()

	var centro := Vector2(
		float(limites_tienda.position.x) + float(limites_tienda.size.x) * 0.5,
		float(limites_tienda.position.y) + float(limites_tienda.size.y) * 0.5
	)
	tween_activo = create_tween()
	tween_activo.set_parallel(true)
	tween_activo.set_trans(Tween.TRANS_CUBIC)
	tween_activo.set_ease(Tween.EASE_IN_OUT)
	tween_activo.tween_property(self, "global_position", centro, duracion)
	tween_activo.tween_property(self, "zoom", zoom_general, duracion)


## Paneo cinematográfico hacia un evento importante (ej. reja dorada abriéndose) y vuelta suave al jugador
func enfocar_evento_cinematico(pos_evento: Vector2, zoom_evento: float, duracion_ida: float, espera_climax: float, al_llegar: Callable = Callable()) -> void:
	var estaba_siguiendo: bool = siguiendo
	var estaba_explorando: bool = modo_exploracion_activo
	var pos_previa: Vector2 = global_position
	var zoom_previo: Vector2 = zoom

	_pausada_por_cinematica = true
	siguiendo = false
	_aplicar_limites_tienda(false)

	if tween_activo != null and tween_activo.is_running():
		tween_activo.kill()

	var zoom_obj := Vector2(zoom_evento, zoom_evento)
	var pos_clamped: Vector2 = _clamping_a_limites_para_zoom(pos_evento, zoom_obj)

	tween_activo = create_tween()
	tween_activo.set_parallel(true)
	tween_activo.set_trans(Tween.TRANS_CUBIC)
	tween_activo.set_ease(Tween.EASE_IN_OUT)
	tween_activo.tween_property(self, "global_position", pos_clamped, duracion_ida)
	tween_activo.tween_property(self, "zoom", zoom_obj, duracion_ida)
	await tween_activo.finished

	if al_llegar.is_valid():
		al_llegar.call()

	await get_tree().create_timer(espera_climax).timeout
	if not is_inside_tree():
		return

	var pos_vuelta: Vector2 = pos_previa
	var zoom_vuelta: Vector2 = zoom_seguimiento if estaba_explorando else zoom_previo
	if objetivo_seguimiento != null and is_instance_valid(objetivo_seguimiento) and estaba_siguiendo:
		pos_vuelta = _clamping_a_limites_para_zoom(objetivo_seguimiento.global_position, zoom_vuelta)

	tween_activo = create_tween()
	tween_activo.set_parallel(true)
	tween_activo.set_trans(Tween.TRANS_CUBIC)
	tween_activo.set_ease(Tween.EASE_IN_OUT)
	tween_activo.tween_property(self, "global_position", pos_vuelta, duracion_ida * 0.92)
	tween_activo.tween_property(self, "zoom", zoom_vuelta, duracion_ida * 0.92)
	await tween_activo.finished

	_pausada_por_cinematica = false
	if estaba_siguiendo:
		_aplicar_limites_tienda(true)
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
	modo_exploracion_activo = false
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


func _clamping_a_limites_para_zoom(pos: Vector2, z: Vector2) -> Vector2:
	var z_seguro := Vector2(maxf(0.25, z.x), maxf(0.25, z.y))
	var tam_vista: Vector2 = get_viewport_rect().size / z_seguro
	var medio: Vector2 = tam_vista * 0.5
	var min_x: float = float(limites_tienda.position.x) + medio.x
	var max_x: float = float(limites_tienda.position.x + limites_tienda.size.x) - medio.x
	var min_y: float = float(limites_tienda.position.y) + medio.y
	var max_y: float = float(limites_tienda.position.y + limites_tienda.size.y) - medio.y

	var x_final: float = clampf(pos.x, min_x, max_x) if min_x <= max_x else float(limites_tienda.position.x) + float(limites_tienda.size.x) * 0.5
	var y_final: float = clampf(pos.y, min_y, max_y) if min_y <= max_y else float(limites_tienda.position.y) + float(limites_tienda.size.y) * 0.5
	return Vector2(x_final, y_final)
