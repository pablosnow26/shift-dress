class_name EnemigoTijeras
extends CharacterBody2D

## Modista enemiga para el Nivel 2+:
## - Patrulla constantemente entre PuntoA y PuntoB.
## - Proyecta un cono de visión dinámico que se recorta contra paredes y estanterías.
## - Si ve al vestido fuera del probador, va a por él esquivando muebles.
## - Al alcanzarlo, lanza una cinemática de tijeretazos que en funcionalidad solo le quita integridad,
##   dejando después un breve margen de enfriamiento para que el jugador pueda escapar.

signal estado_alerta_cambiado(nivel_alerta: int)
signal cinematica_tijeras_iniciada()
signal cinematica_tijeras_finalizada()

enum Estado {
	PATRULLA,
	INVESTIGANDO,
	PERSECUCION,
	CORTANDO,
	REGRESANDO
}

@export_group("Patrulla A-B")
@export var punto_a: Marker2D = null
@export var punto_b: Marker2D = null
@export var velocidad_patrulla: float = 105.0
@export var pausa_en_extremos: float = 0.35

@export_group("Visión y Persecución")
@export var velocidad_persecucion: float = 166.0
@export var velocidad_regreso: float = 118.0
@export var distancia_vision: float = 242.0
@export var angulo_vision_grados: float = 46.0
@export var radio_percepcion_cercana: float = 40.0
@export var tiempo_memoria_persecucion: float = 2.4

@export_group("Ataque y Cinemática de Tijeras")
@export var distancia_corte: float = 58.0
@export var dano_tijeras: int = 50
@export var devolver_al_inicio_tras_corte: bool = true
@export var punto_respawn_vestido: Marker2D = null
@export var tiempo_enfriamiento_corte: float = 2.4

@onready var visual_enemigo: Node2D = $VisualEnemigo
@onready var sprite: Sprite2D = $VisualEnemigo/Sprite2D
@onready var halo_alerta: Sprite2D = get_node_or_null("VisualEnemigo/HaloAlerta")
@onready var sombra: Sprite2D = get_node_or_null("VisualEnemigo/Sombra")
@onready var tijeras_mano: TijerasVisual = get_node_or_null("VisualEnemigo/TijerasMano")
@onready var cono_vision: Polygon2D = $ConoVision
@onready var borde_cono: Line2D = $BordeCono
@onready var nav_agent: NavigationAgent2D = get_node_or_null("NavigationAgent2D")
@onready var cartel_alerta: Node2D = get_node_or_null("CartelAlerta")
@onready var etiqueta_alerta_npc: Label = get_node_or_null("CartelAlerta/Fondo/Etiqueta")
@onready var fondo_alerta_npc: PanelContainer = get_node_or_null("CartelAlerta/Fondo")
@onready var particulas_hilos: GPUParticles2D = get_node_or_null("ParticulasHilos")

var estado_actual: Estado = Estado.PATRULLA
var vestido: Vestido = null

var _pos_a: Vector2 = Vector2.ZERO
var _pos_b: Vector2 = Vector2.ZERO
var _patrulla_inicializada: bool = false
var _yendo_a_b: bool = true
var _temporizador_pausa: float = 0.0

var _direccion_mirada: Vector2 = Vector2.DOWN
var _ultima_posicion_vista: Vector2 = Vector2.ZERO
var _tiempo_sin_ver: float = 0.0
var _tiempo_enfriamiento: float = 0.0
var _tiempo_anim: float = 0.0
var _en_cinematica: bool = false
var _puntos_investigacion: Array[Vector2] = []
var _pausa_investigacion: float = 0.0
var _objetivo_debug: Vector2 = Vector2.ZERO
var _ruta_nav_debug: PackedVector2Array = PackedVector2Array()

var _estilo_cartel_npc: StyleBoxFlat = null
var _hud_ref: Node = null


func _ready() -> void:
	add_to_group("enemigos")
	_configurar_cartel_alerta()
	call_deferred("_inicializar_referencias")


func _inicializar_referencias() -> void:
	if punto_a == null:
		punto_a = get_node_or_null("../PuntoA") as Marker2D
	if punto_b == null:
		punto_b = get_node_or_null("../PuntoB") as Marker2D

	_pos_a = punto_a.global_position if punto_a != null else global_position + Vector2(0, -160)
	_pos_b = punto_b.global_position if punto_b != null else global_position + Vector2(0, 160)

	var dir_inicial: Vector2 = (_pos_b - global_position)
	if dir_inicial.length_squared() > 4.0:
		_direccion_mirada = dir_inicial.normalized()

	var nodo_vestido: Node = get_tree().get_first_node_in_group("vestido")
	if nodo_vestido is Vestido:
		vestido = nodo_vestido as Vestido
		if not vestido.salio_del_probador.is_connected(_on_vestido_salio_probador):
			vestido.salio_del_probador.connect(_on_vestido_salio_probador)
		if vestido.has_signal("entrada_nivel_completada") and not vestido.entrada_nivel_completada.is_connected(_on_vestido_salio_probador):
			vestido.entrada_nivel_completada.connect(_on_vestido_salio_probador)

	if punto_respawn_vestido == null:
		punto_respawn_vestido = get_node_or_null("../SpawnEntrada") as Marker2D

	if get_tree().current_scene != null:
		_hud_ref = get_tree().current_scene.get_node_or_null("HUD")

	if nav_agent != null:
		nav_agent.path_desired_distance = 14.0
		nav_agent.target_desired_distance = 12.0

	_patrulla_inicializada = true
	_notificar_alerta_hud(0)
	_actualizar_cartel_npc("", Color.TRANSPARENT, false)


func _on_vestido_salio_probador() -> void:
	if _hud_ref != null and _hud_ref.has_method("mostrar_tutorial_enemigo_una_vez"):
		_hud_ref.mostrar_tutorial_enemigo_una_vez()
	_notificar_alerta_hud(0)


func _configurar_cartel_npc_fuente(lbl: Label) -> void:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	sf.font_weight = 800
	lbl.add_theme_font_override("font", sf)
	lbl.add_theme_font_size_override("font_size", 16)


func _configurar_cartel_alerta() -> void:
	if fondo_alerta_npc == null or etiqueta_alerta_npc == null:
		return
	_estilo_cartel_npc = StyleBoxFlat.new()
	_estilo_cartel_npc.bg_color = Color(0.86, 0.20, 0.26, 0.96)
	_estilo_cartel_npc.border_color = Color(1.0, 0.96, 0.90, 0.95)
	_estilo_cartel_npc.set_border_width_all(2)
	_estilo_cartel_npc.set_corner_radius_all(10)
	_estilo_cartel_npc.shadow_color = Color(0.18, 0.06, 0.10, 0.32)
	_estilo_cartel_npc.shadow_size = 4
	fondo_alerta_npc.add_theme_stylebox_override("panel", _estilo_cartel_npc)
	_configurar_cartel_npc_fuente(etiqueta_alerta_npc)
	etiqueta_alerta_npc.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95, 1.0))
	cartel_alerta.hide()


func _actualizar_cartel_npc(simbolo: String, color_fondo: Color, mostrar: bool) -> void:
	if cartel_alerta == null or etiqueta_alerta_npc == null:
		return
	if not mostrar:
		cartel_alerta.hide()
		return
	etiqueta_alerta_npc.text = simbolo
	if _estilo_cartel_npc != null:
		_estilo_cartel_npc.bg_color = color_fondo
	if not cartel_alerta.visible:
		cartel_alerta.show()
		cartel_alerta.scale = Vector2(0.5, 0.5)
		var tw: Tween = create_tween()
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(cartel_alerta, "scale", Vector2.ONE, 0.22)


func _notificar_alerta_hud(nivel: int, texto_extra: String = "") -> void:
	estado_alerta_cambiado.emit(nivel)
	if _hud_ref != null and vestido != null and not vestido._en_probador and _hud_ref.has_method("actualizar_alerta_enemigo"):
		_hud_ref.actualizar_alerta_enemigo(nivel, texto_extra)


func _physics_process(delta: float) -> void:
	if not _patrulla_inicializada:
		return

	if _tiempo_enfriamiento > 0.0:
		_tiempo_enfriamiento = maxf(0.0, _tiempo_enfriamiento - delta)

	if _en_cinematica or estado_actual == Estado.CORTANDO:
		velocity = Vector2.ZERO
		_actualizar_animacion_visual(delta, false)
		return

	var ve_al_vestido: bool = _puede_ver_vestido()

	match estado_actual:
		Estado.PATRULLA:
			if ve_al_vestido:
				_iniciar_persecucion()
			else:
				_procesar_patrulla(delta)

		Estado.INVESTIGANDO:
			if ve_al_vestido:
				_iniciar_persecucion()
			else:
				_procesar_investigacion(delta)

		Estado.PERSECUCION:
			if vestido == null or not is_instance_valid(vestido) or vestido.integridad <= 0 or not vestido.puede_moverse:
				_cambiar_a_regreso()
			else:
				if ve_al_vestido:
					_ultima_posicion_vista = vestido.global_position
					_tiempo_sin_ver = 0.0
					_actualizar_cartel_npc("!", Color(0.86, 0.18, 0.25, 0.96), true)
					_notificar_alerta_hud(2)
				else:
					_tiempo_sin_ver += delta
					_actualizar_cartel_npc("?", Color(0.90, 0.62, 0.14, 0.96), true)
					_notificar_alerta_hud(1)

				var dist_vestido: float = global_position.distance_to(vestido.global_position)
				if dist_vestido <= distancia_corte and _tiempo_enfriamiento <= 0.0 and (ve_al_vestido or _tiene_linea_directa(vestido.global_position)):
					_ejecutar_cinematica_tijeras()
					return
				elif _tiempo_sin_ver >= tiempo_memoria_persecucion:
					_iniciar_investigacion(_ultima_posicion_vista)
				else:
					var destino_caza: Vector2 = _calcular_punto_intercepcion() if ve_al_vestido else _ultima_posicion_vista
					_mover_hacia(destino_caza, velocidad_persecucion, delta)

		Estado.REGRESANDO:
			if ve_al_vestido:
				_iniciar_persecucion()
			else:
				var destino_patrulla: Vector2 = _pos_b if _yendo_a_b else _pos_a
				if global_position.distance_to(destino_patrulla) <= 16.0:
					estado_actual = Estado.PATRULLA
					_actualizar_cartel_npc("", Color.TRANSPARENT, false)
					_notificar_alerta_hud(0)
				else:
					_mover_hacia(destino_patrulla, velocidad_regreso, delta)
					if _tiempo_enfriamiento <= 0.0:
						_notificar_alerta_hud(0)

	_actualizar_cono_vision(ve_al_vestido)
	_actualizar_animacion_visual(delta, velocity.length_squared() > 25.0)


func _procesar_patrulla(delta: float) -> void:
	var objetivo: Vector2 = _pos_b if _yendo_a_b else _pos_a
	if _temporizador_pausa > 0.0:
		_temporizador_pausa -= delta
		velocity = Vector2.ZERO
		var dir_siguiente: Vector2 = (objetivo - global_position)
		if dir_siguiente.length_squared() > 4.0:
			_direccion_mirada = _direccion_mirada.slerp(dir_siguiente.normalized(), minf(1.0, delta * 7.5)).normalized()
		return

	if global_position.distance_to(objetivo) <= 12.0:
		_yendo_a_b = not _yendo_a_b
		_temporizador_pausa = pausa_en_extremos
		velocity = Vector2.ZERO
		return

	_mover_hacia(objetivo, velocidad_patrulla, delta)


func _iniciar_persecucion() -> void:
	var recien_detectado: bool = estado_actual != Estado.PERSECUCION
	estado_actual = Estado.PERSECUCION
	_tiempo_sin_ver = 0.0
	if vestido != null:
		_ultima_posicion_vista = vestido.global_position
	_actualizar_cartel_npc("!", Color(0.86, 0.18, 0.25, 0.96), true)
	_notificar_alerta_hud(2)

	if recien_detectado:
		GestorSFX.reproducir("alerta_modista", -3.0)
	if recien_detectado and visual_enemigo != null:
		# Pequeño salto cómico de "¡Ajá!" al descubrir al vestido
		var tw: Tween = create_tween()
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(visual_enemigo, "scale", Vector2(1.18, 0.86), 0.09)
		tw.tween_property(visual_enemigo, "scale", Vector2.ONE, 0.16)


func _cambiar_a_regreso() -> void:
	estado_actual = Estado.REGRESANDO
	# Elegir el punto de patrulla más cercano para retomar la ruta con fluidez
	if global_position.distance_to(_pos_a) < global_position.distance_to(_pos_b):
		_yendo_a_b = false
	else:
		_yendo_a_b = true
	_actualizar_cartel_npc("", Color.TRANSPARENT, false)
	_notificar_alerta_hud(1 if _tiempo_enfriamiento > 0.0 else 0)


## Alerta acústica (p. ej. chapoteo en charco): investiga la zona calculando puntos sobre el NavMesh
func alertar_por_evento(pos_evento: Vector2, radio_oido: float = 340.0) -> void:
	if _en_cinematica or estado_actual == Estado.PERSECUCION or estado_actual == Estado.CORTANDO:
		return
	if global_position.distance_to(pos_evento) > radio_oido:
		return
	_iniciar_investigacion(pos_evento)


func _iniciar_investigacion(centro: Vector2) -> void:
	estado_actual = Estado.INVESTIGANDO
	_pausa_investigacion = 0.0
	_puntos_investigacion.clear()
	_puntos_investigacion.append(_ajustar_a_navmesh(centro))
	# Añadir 2 puntos de rastreo tácticos cercanos validados sobre la Navigation Mesh
	for ang_deg in [-55.0, 65.0]:
		var dir_flanco: Vector2 = _direccion_mirada.rotated(deg_to_rad(ang_deg))
		_puntos_investigacion.append(_ajustar_a_navmesh(centro + dir_flanco * 95.0))
	_actualizar_cartel_npc("?", Color(0.90, 0.62, 0.14, 0.96), true)
	_notificar_alerta_hud(1, "[?] Modista: Investigando zona...")


func _procesar_investigacion(delta: float) -> void:
	if _puntos_investigacion.is_empty():
		_cambiar_a_regreso()
		return
	if _pausa_investigacion > 0.0:
		_pausa_investigacion -= delta
		velocity = Vector2.ZERO
		# Barrido visual buscando alrededor de la esquina
		_direccion_mirada = _direccion_mirada.rotated(sin(_tiempo_anim * 5.0) * delta * 2.8).normalized()
		return
	var objetivo: Vector2 = _puntos_investigacion[0]
	if global_position.distance_to(objetivo) <= 20.0:
		_puntos_investigacion.remove_at(0)
		_pausa_investigacion = 0.72
		velocity = Vector2.ZERO
		return
	_mover_hacia(objetivo, velocidad_regreso * 1.06, delta)


## Intercepción predictiva: proyecta la trayectoria futura del vestido sobre el NavMesh
func _calcular_punto_intercepcion() -> Vector2:
	if vestido == null or not is_instance_valid(vestido):
		return _ultima_posicion_vista
	var dist: float = global_position.distance_to(vestido.global_position)
	if dist < 85.0:
		return vestido.global_position
	var vel_v: Vector2 = vestido.velocidad_real_estimada if "velocidad_real_estimada" in vestido else Vector2.ZERO
	var t_adelanto: float = clampf(dist / maxf(80.0, velocidad_persecucion) * 0.48, 0.0, 0.55)
	return _ajustar_a_navmesh(vestido.global_position + vel_v * t_adelanto)


func _ajustar_a_navmesh(punto: Vector2) -> Vector2:
	if nav_agent != null:
		var mapa_nav: RID = nav_agent.get_navigation_map()
		if mapa_nav.is_valid() and NavigationServer2D.map_get_iteration_id(mapa_nav) > 0:
			return NavigationServer2D.map_get_closest_point(mapa_nav, punto)
	return punto


func obtener_ruta_nav_debug() -> PackedVector2Array:
	return _ruta_nav_debug


func obtener_objetivo_debug() -> Vector2:
	return _objetivo_debug


func obtener_etiqueta_estado_debug() -> String:
	match estado_actual:
		Estado.PATRULLA: return "IA: PATRULLA (NavMesh)"
		Estado.INVESTIGANDO: return "IA: INVESTIGANDO (A*)"
		Estado.PERSECUCION: return "IA: INTERCEPTANDO (A*)"
		Estado.CORTANDO: return "IA: CORTANDO"
		Estado.REGRESANDO: return "IA: REGRESANDO (A*)"
	return "IA"


## Movimiento prioritario sobre Navigation Mesh (A*) con sensores laterales suaves de refuerzo.
func _mover_hacia(destino: Vector2, velocidad: float, delta: float) -> void:
	var dir_deseada: Vector2 = (destino - global_position)
	if dir_deseada.length_squared() < 4.0:
		velocity = Vector2.ZERO
		return

	var destino_nav: Vector2 = _ajustar_a_navmesh(destino)
	_objetivo_debug = destino_nav
	var punto_guia: Vector2 = destino_nav

	if nav_agent != null:
		var mapa_nav: RID = nav_agent.get_navigation_map()
		if mapa_nav.is_valid() and NavigationServer2D.map_get_iteration_id(mapa_nav) > 0:
			nav_agent.target_position = destino_nav
			if not nav_agent.is_navigation_finished():
				var siguiente_nav: Vector2 = nav_agent.get_next_path_position()
				if siguiente_nav.distance_squared_to(global_position) > 9.0:
					punto_guia = siguiente_nav
			_ruta_nav_debug = nav_agent.get_current_navigation_path()

	var direccion_base: Vector2 = (punto_guia - global_position).normalized()
	var direccion_final: Vector2 = _aplicar_evasion_obstaculos(direccion_base)

	_direccion_mirada = _direccion_mirada.slerp(direccion_final, minf(1.0, delta * 10.0)).normalized()
	velocity = direccion_final * velocidad
	move_and_slide()


func _tiene_linea_directa(destino: Vector2) -> bool:
	var espacio: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var consulta := PhysicsRayQueryParameters2D.create(global_position, destino, 1)
	var excluidos: Array[RID] = [get_rid()]
	if vestido != null and is_instance_valid(vestido):
		excluidos.append(vestido.get_rid())
	consulta.exclude = excluidos
	return espacio.intersect_ray(consulta).is_empty()


func _tiene_pasillo_despejado(destino: Vector2) -> bool:
	var vector: Vector2 = destino - global_position
	if vector.length_squared() < 16.0:
		return true
	var perp: Vector2 = vector.normalized().orthogonal() * 16.0
	var espacio: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var excluidos: Array[RID] = [get_rid()]
	if vestido != null and is_instance_valid(vestido):
		excluidos.append(vestido.get_rid())

	for offset: Vector2 in [Vector2.ZERO, perp, -perp]:
		var q := PhysicsRayQueryParameters2D.create(global_position + offset, destino + offset, 1)
		q.exclude = excluidos
		if not espacio.intersect_ray(q).is_empty():
			return false
	return true


func _aplicar_evasion_obstaculos(dir_objetivo: Vector2) -> Vector2:
	var espacio: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var excluidos: Array[RID] = [get_rid()]
	if vestido != null and is_instance_valid(vestido):
		excluidos.append(vestido.get_rid())

	# Si el frente inmediato está libre, avanzamos directo
	var q_frente := PhysicsRayQueryParameters2D.create(global_position, global_position + dir_objetivo * 42.0, 1)
	q_frente.exclude = excluidos
	if espacio.intersect_ray(q_frente).is_empty():
		return dir_objetivo

	# Context steering en abanico para rodear esquinas suavemente
	var mejor_dir: Vector2 = dir_objetivo
	var mejor_puntuacion: float = -999.0
	for i in range(16):
		var ang: float = float(i) * (TAU / 16.0)
		var candidata: Vector2 = Vector2.RIGHT.rotated(ang)
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + candidata * 48.0, 1)
		q.exclude = excluidos
		var hit: Dictionary = espacio.intersect_ray(q)
		var despeje: float = 1.0
		if not hit.is_empty():
			var pos_hit: Vector2 = hit["position"]
			despeje = global_position.distance_to(pos_hit) / 48.0 - 1.2
		var afinidad: float = candidata.dot(dir_objetivo)
		var puntuacion: float = afinidad + despeje * 1.35
		if puntuacion > mejor_puntuacion:
			mejor_puntuacion = puntuacion
			mejor_dir = candidata
	return mejor_dir.normalized()


## Comprueba si el vestido está dentro del cono de visión y sin muebles ni paredes en medio
func _puede_ver_vestido() -> bool:
	if _tiempo_enfriamiento > 0.0 or _en_cinematica:
		return false
	if vestido == null or not is_instance_valid(vestido):
		return false
	if vestido.integridad <= 0 or not vestido.puede_moverse or vestido._en_probador:
		return false

	var al_vestido: Vector2 = vestido.global_position - global_position
	var distancia: float = al_vestido.length()
	if distancia > distancia_vision or distancia < 0.001:
		return false

	var dentro_de_angulo: bool = absf(_direccion_mirada.angle_to(al_vestido / distancia)) <= deg_to_rad(angulo_vision_grados * 0.5)
	var muy_cerca: bool = distancia <= radio_percepcion_cercana

	if not dentro_de_angulo and not muy_cerca:
		return false

	return _tiene_linea_directa(vestido.global_position)


## Construye el polígono del cono de visión en el suelo recortándolo contra paredes y estanterías
func _actualizar_cono_vision(viendo_vestido: bool) -> void:
	if cono_vision == null:
		return

	if _en_cinematica:
		cono_vision.hide()
		if borde_cono != null:
			borde_cono.hide()
		return

	cono_vision.show()
	if borde_cono != null:
		borde_cono.show()

	var rayos: int = 18
	var semi_ang: float = deg_to_rad(angulo_vision_grados * 0.5)
	var ang_central: float = _direccion_mirada.angle()
	var espacio: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var excluidos: Array[RID] = [get_rid()]
	if vestido != null and is_instance_valid(vestido):
		excluidos.append(vestido.get_rid())

	var puntos := PackedVector2Array()
	puntos.append(Vector2.ZERO)

	for i in range(rayos + 1):
		var t: float = float(i) / float(rayos)
		var ang: float = lerpf(ang_central - semi_ang, ang_central + semi_ang, t)
		var fin_global: Vector2 = global_position + Vector2.RIGHT.rotated(ang) * distancia_vision
		var q := PhysicsRayQueryParameters2D.create(global_position, fin_global, 1)
		q.exclude = excluidos
		var hit: Dictionary = espacio.intersect_ray(q)
		var p_global: Vector2 = hit["position"] if not hit.is_empty() else fin_global
		puntos.append(to_local(p_global))

	cono_vision.polygon = puntos
	if borde_cono != null:
		var puntos_borde := puntos.duplicate()
		puntos_borde.append(Vector2.ZERO)
		borde_cono.points = puntos_borde

	# Color del cono según estado (ámbar-naranja vivo en patrulla -> naranja intenso buscando -> rojo en persecución)
	if _tiempo_enfriamiento > 0.0:
		cono_vision.color = Color(0.76, 0.68, 0.75, 0.10)
		if borde_cono != null:
			borde_cono.default_color = Color(0.76, 0.68, 0.75, 0.22)
	elif estado_actual == Estado.PERSECUCION and viendo_vestido:
		var pulso: float = 0.34 + 0.10 * (0.5 + 0.5 * sin(_tiempo_anim * 10.0))
		cono_vision.color = Color(0.96, 0.16, 0.24, pulso)
		if borde_cono != null:
			borde_cono.default_color = Color(1.0, 0.22, 0.30, 0.88)
	elif estado_actual == Estado.PERSECUCION or estado_actual == Estado.INVESTIGANDO:
		cono_vision.color = Color(1.0, 0.44, 0.06, 0.38)
		if borde_cono != null:
			borde_cono.default_color = Color(1.0, 0.34, 0.04, 0.88)
	else:
		cono_vision.color = Color(1.0, 0.68, 0.08, 0.34)
		if borde_cono != null:
			borde_cono.default_color = Color(1.0, 0.52, 0.04, 0.80)


func _actualizar_animacion_visual(delta: float, en_marcha: bool) -> void:
	_tiempo_anim += delta
	if visual_enemigo == null or sprite == null:
		return

	if absf(_direccion_mirada.x) > 0.15:
		sprite.flip_h = _direccion_mirada.x < 0.0

	if en_marcha:
		var freq: float = 14.5 if estado_actual == Estado.PERSECUCION else 9.5
		var onda: float = sin(_tiempo_anim * freq)
		visual_enemigo.position = Vector2(0.0, -absf(onda) * 3.2)
		visual_enemigo.rotation = onda * 0.055
	else:
		var respiro: float = sin(_tiempo_anim * 3.0)
		visual_enemigo.position = Vector2(0.0, respiro * -1.2)
		visual_enemigo.rotation = lerpf(visual_enemigo.rotation, 0.0, minf(1.0, delta * 10.0))

	if sombra != null:
		sombra.position = Vector2(0.0, 22.0) - visual_enemigo.position * 0.5

	if halo_alerta != null:
		if estado_actual == Estado.PERSECUCION:
			halo_alerta.modulate = Color(0.95, 0.24, 0.30, 0.48)
		else:
			halo_alerta.modulate = Color(0.86, 0.52, 0.64, 0.26)

	if tijeras_mano != null:
		var dir_mano: float = -1.0 if sprite.flip_h else 1.0
		tijeras_mano.position = Vector2(18.0 * dir_mano, 4.0)
		tijeras_mano.rotation = _direccion_mirada.angle()
		if estado_actual == Estado.PERSECUCION:
			tijeras_mano.visible = true
			tijeras_mano.apertura_grados = 22.0 + 20.0 * (0.5 + 0.5 * sin(_tiempo_anim * 18.0))
		else:
			tijeras_mano.visible = true
			tijeras_mano.apertura_grados = 10.0


## ============================================================================
## CINEMÁTICA DE CORTE CON TIJERAS
## Funcionalmente solo quita integridad al vestido y permite continuar jugando.
## ============================================================================
func _ejecutar_cinematica_tijeras() -> void:
	if _en_cinematica or vestido == null or not is_instance_valid(vestido):
		return

	_en_cinematica = true
	estado_actual = Estado.CORTANDO
	velocity = Vector2.ZERO
	vestido.puede_moverse = false
	vestido.velocity = Vector2.ZERO

	_actualizar_cono_vision(false)
	_actualizar_cartel_npc("✂", Color(0.78, 0.14, 0.34, 0.98), true)
	_notificar_alerta_hud(3, "✂️ ¡CORTANDO VESTIDO!")
	GestorSFX.reproducir("atrapado_modista", -3.0)
	cinematica_tijeras_iniciada.emit()

	# Colocar a la modista encarando limpiamente al vestido sin solaparlo
	var pos_vestido: Vector2 = vestido.global_position
	var dir_desde_vestido: Vector2 = (global_position - pos_vestido)
	if dir_desde_vestido.length_squared() < 1.0:
		dir_desde_vestido = Vector2.LEFT
	dir_desde_vestido = dir_desde_vestido.normalized()
	_direccion_mirada = -dir_desde_vestido

	var pos_objetivo_npc: Vector2 = pos_vestido + dir_desde_vestido * 44.0
	if not test_move(Transform2D(0.0, pos_objetivo_npc), Vector2.ZERO):
		var tw_pos_npc: Tween = create_tween()
		tw_pos_npc.set_trans(Tween.TRANS_CUBIC)
		tw_pos_npc.set_ease(Tween.EASE_OUT)
		tw_pos_npc.tween_property(self, "global_position", pos_objetivo_npc, 0.16)

	# 1. Encuadre de cámara cinematográfico (pausa el seguimiento cercano y hace zoom hacia el vestido)
	var camara: Camera2D = get_viewport().get_camera_2d()
	var cam_pos_original: Vector2 = Vector2(640, 360)
	var cam_zoom_original: Vector2 = Vector2(1.28, 1.28)
	if camara != null:
		if camara.has_method("pausar_seguimiento"):
			camara.pausar_seguimiento(true)
		cam_pos_original = camara.global_position
		cam_zoom_original = camara.zoom
		var foco_cam: Vector2 = cam_pos_original.lerp(pos_vestido, 0.55)
		var tw_cam_in: Tween = create_tween()
		tw_cam_in.set_parallel(true)
		tw_cam_in.set_trans(Tween.TRANS_CUBIC)
		tw_cam_in.set_ease(Tween.EASE_OUT)
		tw_cam_in.tween_property(camara, "global_position", foco_cam, 0.24)
		tw_cam_in.tween_property(camara, "zoom", cam_zoom_original * 1.22, 0.24)

	# 2. Bandas negras/ciruela de cinemática + rótulo dramático
	var capa_cine: CanvasLayer = _crear_overlay_cinematica()
	get_tree().current_scene.add_child(capa_cine)

	# 3. Tijeras protagonistas sobre el vestido dando 3 tijeretazos rápidos ("¡Chas!")
	var tijeras_cine := TijerasVisual.new()
	tijeras_cine.z_index = 20
	tijeras_cine.global_position = pos_vestido + Vector2(-14.0, -8.0)
	tijeras_cine.scale = Vector2.ZERO
	tijeras_cine.apertura_grados = 48.0
	get_tree().current_scene.add_child(tijeras_cine)

	var tw_entrada_tijeras: Tween = create_tween()
	tw_entrada_tijeras.set_trans(Tween.TRANS_BACK)
	tw_entrada_tijeras.set_ease(Tween.EASE_OUT)
	tw_entrada_tijeras.tween_property(tijeras_cine, "scale", Vector2(1.18, 1.18), 0.18)
	await tw_entrada_tijeras.finished

	var cortes: Array[Dictionary] = [
		{"offset": Vector2(-10.0, -7.0), "rot": -0.42, "texto": "¡Chas!"},
		{"offset": Vector2(11.0, 6.0), "rot": 0.48, "texto": "¡Chas!"},
		{"offset": Vector2(0.0, -1.0), "rot": -0.08, "texto": "¡Recorte! (-%d%%)" % dano_tijeras}
	]

	for idx in range(cortes.size()):
		if not is_inside_tree() or vestido == null or not is_instance_valid(vestido):
			break
		var datos: Dictionary = cortes[idx]
		var es_ultimo: bool = (idx == cortes.size() - 1)

		var tw_abrir: Tween = create_tween()
		tw_abrir.set_parallel(true)
		tw_abrir.tween_property(tijeras_cine, "global_position", pos_vestido + (datos["offset"] as Vector2), 0.10)
		tw_abrir.tween_property(tijeras_cine, "rotation", float(datos["rot"]), 0.10)
		tw_abrir.tween_property(tijeras_cine, "apertura_grados", 50.0, 0.10)
		tw_abrir.tween_property(tijeras_cine, "intensidad_destello", 0.0, 0.08)
		await tw_abrir.finished

		if not is_inside_tree():
			break

		# Cierre seco de las hojas ("¡CHAS!")
		var tw_cerrar: Tween = create_tween()
		tw_cerrar.set_parallel(true)
		tw_cerrar.set_trans(Tween.TRANS_EXPO)
		tw_cerrar.set_ease(Tween.EASE_OUT)
		tw_cerrar.tween_property(tijeras_cine, "apertura_grados", 2.0, 0.07)
		tw_cerrar.tween_property(tijeras_cine, "intensidad_destello", 1.0, 0.05)
		await tw_cerrar.finished

		if not is_inside_tree():
			break

		_disparar_efecto_tijeretazo(pos_vestido, String(datos["texto"]), es_ultimo)

		if es_ultimo and vestido != null and is_instance_valid(vestido):
			# Si este corte deja el vestido al 0%, dejamos ver el impacto un instante antes del reinicio
			if vestido.integridad <= dano_tijeras:
				await get_tree().create_timer(0.28).timeout
			if is_inside_tree() and vestido != null and is_instance_valid(vestido):
				vestido.recibir_dano(dano_tijeras)
		else:
			await get_tree().create_timer(0.14).timeout

	if not is_inside_tree():
		return

	await get_tree().create_timer(0.22).timeout
	if not is_inside_tree():
		return

	# 4. Cierre suave de la cinemática y restauración de la partida
	if is_instance_valid(tijeras_cine):
		var tw_out: Tween = create_tween()
		tw_out.tween_property(tijeras_cine, "scale", Vector2.ZERO, 0.18)
		tw_out.tween_callback(tijeras_cine.queue_free)

	_cerrar_overlay_cinematica(capa_cine)

	var destino_cam_retorno: Vector2 = cam_pos_original
	if camara != null and is_instance_valid(camara):
		var tw_cam_out: Tween = create_tween()
		tw_cam_out.set_parallel(true)
		tw_cam_out.set_trans(Tween.TRANS_CUBIC)
		tw_cam_out.set_ease(Tween.EASE_IN_OUT)
		tw_cam_out.tween_property(camara, "global_position", destino_cam_retorno, 0.30)
		tw_cam_out.tween_property(camara, "zoom", cam_zoom_original, 0.30)
		await tw_cam_out.finished
		if is_instance_valid(camara) and camara.has_method("pausar_seguimiento"):
			camara.pausar_seguimiento(false)

	if not is_inside_tree():
		return

	_en_cinematica = false
	_tiempo_enfriamiento = tiempo_enfriamiento_corte
	_cambiar_a_regreso()

	if vestido != null and is_instance_valid(vestido) and vestido.integridad > 0:
		if devolver_al_inicio_tras_corte:
			var destino_respawn: Vector2 = punto_respawn_vestido.global_position if punto_respawn_vestido != null else vestido._posicion_inicio
			if vestido.has_method("reaparecer_en_inicio"):
				vestido.reaparecer_en_inicio(destino_respawn)
			else:
				vestido.global_position = destino_respawn
				vestido.puede_moverse = true
			if _hud_ref != null and _hud_ref.has_method("mostrar_aviso_flotante"):
				_hud_ref.mostrar_aviso_flotante(
					"✂️ ¡Vestido recortado! (-%d%%)" % dano_tijeras,
					"Has vuelto a la entrada de la tienda. ¡Esquiva el cono de visión de la modista!",
					Color(0.84, 0.22, 0.28, 1.0),
					3.8
				)
		else:
			vestido.puede_moverse = true
		_aplicar_parpadeo_escape_vestido()

	cinematica_tijeras_finalizada.emit()


func _disparar_efecto_tijeretazo(pos_impacto: Vector2, texto_onomatopeya: String, es_golpe_final: bool) -> void:
	GestorSFX.reproducir("tijeras", -1.5 if es_golpe_final else -3.0, randf_range(0.94, 1.12))
	if particulas_hilos != null:
		particulas_hilos.global_position = pos_impacto
		particulas_hilos.restart()

	if vestido != null and is_instance_valid(vestido):
		if vestido.has_method("_disparar_flash"):
			vestido._disparar_flash(Color(1.0, 0.32, 0.48, 1.0), 0.72, 0.16)
		if vestido.has_method("_disparar_rebote"):
			vestido._disparar_rebote(Vector2(1.16, 0.86), 0.15)

	# Texto flotante cómico ("¡Chas!")
	if get_tree().current_scene == null:
		return
	var nodo_txt := Node2D.new()
	nodo_txt.z_index = 25
	nodo_txt.global_position = pos_impacto + Vector2(randf_range(-18.0, 18.0), -34.0)

	var lbl := Label.new()
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	sf.font_weight = 800
	lbl.add_theme_font_override("font", sf)
	lbl.add_theme_font_size_override("font_size", 18 if es_golpe_final else 15)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88, 1.0) if not es_golpe_final else Color(1.0, 0.84, 0.36, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.32, 0.10, 0.20, 0.96))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.text = texto_onomatopeya
	lbl.position = Vector2(-60.0, -12.0)
	lbl.custom_minimum_size = Vector2(120.0, 24.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodo_txt.add_child(lbl)
	get_tree().current_scene.add_child(nodo_txt)

	var tw: Tween = nodo_txt.create_tween()
	tw.set_parallel(true)
	tw.tween_property(nodo_txt, "global_position:y", nodo_txt.global_position.y - 26.0, 0.45)
	tw.tween_property(nodo_txt, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(nodo_txt.queue_free)


func _aplicar_parpadeo_escape_vestido() -> void:
	if vestido == null or not is_instance_valid(vestido) or vestido.visual_vestido == null:
		return
	var tw: Tween = vestido.create_tween()
	for i in range(5):
		tw.tween_property(vestido.visual_vestido, "modulate:a", 0.52, 0.12)
		tw.tween_property(vestido.visual_vestido, "modulate:a", 1.0, 0.12)


func _crear_overlay_cinematica() -> CanvasLayer:
	var capa := CanvasLayer.new()
	capa.name = "CinematicaTijerasLayer"
	capa.layer = 5

	var barra_sup := ColorRect.new()
	barra_sup.name = "BarraSuperior"
	barra_sup.color = Color(0.15, 0.07, 0.12, 0.92)
	barra_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra_sup.offset_top = -56.0
	barra_sup.offset_bottom = 0.0
	capa.add_child(barra_sup)

	var barra_inf := ColorRect.new()
	barra_inf.name = "BarraInferior"
	barra_inf.color = Color(0.15, 0.07, 0.12, 0.92)
	barra_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra_inf.offset_top = 0.0
	barra_inf.offset_bottom = 56.0
	capa.add_child(barra_inf)

	var subtitulo := Label.new()
	subtitulo.name = "SubtituloCinematica"
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	sf.font_weight = 700
	subtitulo.add_theme_font_override("font", sf)
	subtitulo.add_theme_font_size_override("font_size", 18)
	subtitulo.add_theme_color_override("font_color", Color(1.0, 0.94, 0.86, 1.0))
	subtitulo.text = "✂️ ¡La modista atrapa el vestido con sus tijeras!"
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitulo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitulo.offset_top = -50.0
	subtitulo.offset_bottom = -6.0
	subtitulo.modulate.a = 0.0
	capa.add_child(subtitulo)

	var tw: Tween = capa.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(barra_sup, "offset_top", 0.0, 0.20)
	tw.tween_property(barra_sup, "offset_bottom", 52.0, 0.20)
	tw.tween_property(barra_inf, "offset_top", -52.0, 0.20)
	tw.tween_property(barra_inf, "offset_bottom", 0.0, 0.20)
	tw.tween_property(subtitulo, "modulate:a", 1.0, 0.22)

	return capa


func _cerrar_overlay_cinematica(capa: CanvasLayer) -> void:
	if capa == null or not is_instance_valid(capa):
		return
	var barra_sup: ColorRect = capa.get_node_or_null("BarraSuperior")
	var barra_inf: ColorRect = capa.get_node_or_null("BarraInferior")
	var subtitulo: Label = capa.get_node_or_null("SubtituloCinematica")

	var tw: Tween = capa.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_IN)
	if barra_sup != null:
		tw.tween_property(barra_sup, "offset_top", -56.0, 0.22)
		tw.tween_property(barra_sup, "offset_bottom", 0.0, 0.22)
	if barra_inf != null:
		tw.tween_property(barra_inf, "offset_top", 0.0, 0.22)
		tw.tween_property(barra_inf, "offset_bottom", 56.0, 0.22)
	if subtitulo != null:
		tw.tween_property(subtitulo, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(capa.queue_free)
