extends CharacterBody2D
class_name EnemigoAspiradora

## Abuela costurera con aspiradora industrial del backstage:
## Patrulla, telegrafía al detectar (ALERTA_CARGA), persigue, succiona de forma esquivable
## y tras golpear sufre un atasco de filtro (ATASCADA) para no encadenar muertes injustas.

enum Estado { PATRULLA, ALERTA_CARGA, PERSECUCION, SUCCION, ATASCADA, BUSCANDO }

@export var velocidad_patrulla: float = 68.0
@export var velocidad_persecucion: float = 104.0
@export var rango_vision: float = 245.0
@export var angulo_vision_grados: float = 72.0
@export var rango_succion: float = 160.0
@export var fuerza_succion: float = 82.0
@export var rango_contacto_dano: float = 36.0
@export var dano_golpe: int = 20
@export var intervalo_dano: float = 2.4
@export var duracion_atasco: float = 2.2
@export var duracion_telegrafo: float = 0.45
@export var tiempo_busqueda: float = 3.0
@export var ruta_patrulla_node: NodePath

var estado_actual: Estado = Estado.PATRULLA
var _direccion_mirada: Vector2 = Vector2.RIGHT
var _angulo_visual_cono: float = 0.0
var _puntos_patrulla: PackedVector2Array = PackedVector2Array()
var _indice_patrulla: int = 0
var _timer_espera_patrulla: float = 0.0
var _ultima_pos_vista: Vector2 = Vector2.ZERO
var _timer_busqueda: float = 0.0
var _timer_telegrafo: float = 0.0
var _timer_atasco: float = 0.0
var _timer_cooldown_dano: float = 0.0
var _timer_sfx_aspiradora: float = 0.0
var _timer_recalculo_ruta: float = 0.0
var _ultimo_nivel_alerta_hud: int = -1
var _vestido: CharacterBody2D = null
var _hud: CanvasLayer = null

@onready var cono_vision: Polygon2D = $ConoVision
@onready var borde_cono: Line2D = $BordeCono
@onready var visual_enemigo: Node2D = $VisualEnemigo
@onready var halo_alerta: Polygon2D = $VisualEnemigo/HaloAlerta
@onready var sprite_enemigo: Sprite2D = $VisualEnemigo/Sprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var particulas_polvo: GPUParticles2D = get_node_or_null("ParticulasPolvo")
@onready var cartel_alerta: Node2D = $CartelAlerta
@onready var fondo_cartel: Polygon2D = $CartelAlerta/Fondo
@onready var etiqueta_alerta: Label = $CartelAlerta/Etiqueta


func _ready() -> void:
	add_to_group("enemigos")
	collision_layer = 4
	collision_mask = 1

	_cargar_ruta_patrulla()
	_buscar_referencias()
	_configurar_nav_agent()
	_configurar_aspecto_cono()
	_actualizar_cartel_estado()


func _physics_process(delta: float) -> void:
	if _vestido == null or not is_instance_valid(_vestido):
		_buscar_referencias()

	_timer_cooldown_dano = maxf(0.0, _timer_cooldown_dano - delta)
	_timer_sfx_aspiradora = maxf(0.0, _timer_sfx_aspiradora - delta)
	_timer_recalculo_ruta = maxf(0.0, _timer_recalculo_ruta - delta)

	if estado_actual == Estado.ATASCADA:
		_timer_atasco -= delta
		velocity = Vector2.ZERO
		if _timer_atasco <= 0.0:
			estado_actual = Estado.BUSCANDO
			_timer_busqueda = 2.0
		_actualizar_orientacion_y_visuales(delta)
		_notificar_hud()
		return

	var ve_vestido := _puede_ver_vestido()
	if ve_vestido and _vestido != null:
		_ultima_pos_vista = _vestido.global_position
		if estado_actual == Estado.PATRULLA or estado_actual == Estado.BUSCANDO:
			estado_actual = Estado.ALERTA_CARGA
			_timer_telegrafo = duracion_telegrafo
			_reproducir_sfx_aspiradora_si_toca()
		elif estado_actual != Estado.ALERTA_CARGA:
			var dist := global_position.distance_to(_vestido.global_position)
			estado_actual = Estado.SUCCION if dist <= rango_succion else Estado.PERSECUCION
	elif estado_actual == Estado.ALERTA_CARGA or estado_actual == Estado.PERSECUCION or estado_actual == Estado.SUCCION:
		estado_actual = Estado.BUSCANDO
		_timer_busqueda = tiempo_busqueda
		if nav_agent:
			nav_agent.target_position = _ultima_pos_vista

	match estado_actual:
		Estado.PATRULLA:
			_procesar_patrulla(delta)
		Estado.ALERTA_CARGA:
			_procesar_alerta_carga(delta)
		Estado.PERSECUCION:
			_procesar_persecucion(delta)
		Estado.SUCCION:
			_procesar_succion(delta)
		Estado.BUSCANDO:
			_procesar_busqueda(delta)

	_actualizar_orientacion_y_visuales(delta)
	_notificar_hud()


func _buscar_referencias() -> void:
	var jugadores := get_tree().get_nodes_in_group("vestido")
	if jugadores.size() > 0 and jugadores[0] is CharacterBody2D:
		_vestido = jugadores[0] as CharacterBody2D
	var huds := get_tree().get_nodes_in_group("hud")
	if huds.size() > 0 and huds[0] is CanvasLayer:
		_hud = huds[0] as CanvasLayer
	elif get_parent() and get_parent().has_node("HUD"):
		_hud = get_parent().get_node("HUD") as CanvasLayer


func _cargar_ruta_patrulla() -> void:
	_puntos_patrulla.clear()
	if not ruta_patrulla_node.is_empty() and has_node(ruta_patrulla_node):
		var nodo := get_node(ruta_patrulla_node)
		if nodo is Line2D:
			var l := nodo as Line2D
			for p in l.points:
				_puntos_patrulla.append(l.to_global(p))
			l.visible = false
		else:
			for hijo in nodo.get_children():
				if hijo is Node2D:
					_puntos_patrulla.append((hijo as Node2D).global_position)

	if _puntos_patrulla.is_empty():
		_puntos_patrulla.append(global_position)
		_puntos_patrulla.append(global_position + Vector2(200.0, 0.0))


func _configurar_nav_agent() -> void:
	if not nav_agent:
		return
	nav_agent.path_desired_distance = 18.0
	nav_agent.target_desired_distance = 22.0
	nav_agent.avoidance_enabled = false


func _configurar_aspecto_cono() -> void:
	var medio_rad := deg_to_rad(angulo_vision_grados * 0.5)
	var pts := PackedVector2Array([Vector2.ZERO])
	var borde := PackedVector2Array([Vector2.ZERO])
	var pasos := 18
	for i in range(pasos + 1):
		var t := float(i) / float(pasos)
		var ang := lerpf(-medio_rad, medio_rad, t)
		var p := Vector2(cos(ang), sin(ang)) * rango_vision
		pts.append(p)
		borde.append(p)
	borde.append(Vector2.ZERO)

	if cono_vision:
		cono_vision.polygon = pts
	if borde_cono:
		borde_cono.points = borde


func _puede_ver_vestido() -> bool:
	if _vestido == null or not is_instance_valid(_vestido):
		return false
	if bool(_vestido.get("_en_derrota")) or bool(_vestido.get("_en_probador")):
		return false

	var hacia := _vestido.global_position - global_position
	var dist := hacia.length()
	if dist > rango_vision:
		return false
	if dist > 42.0:
		var ang := absf(_direccion_mirada.angle_to(hacia.normalized()))
		if ang > deg_to_rad(angulo_vision_grados * 0.5):
			return false

	var query := PhysicsRayQueryParameters2D.create(global_position, _vestido.global_position, 1)
	query.exclude = [self.get_rid(), _vestido.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _procesar_patrulla(delta: float) -> void:
	if _puntos_patrulla.is_empty():
		velocity = Vector2.ZERO
		return
	if _timer_espera_patrulla > 0.0:
		_timer_espera_patrulla -= delta
		velocity = Vector2.ZERO
		return

	var destino := _puntos_patrulla[_indice_patrulla]
	if global_position.distance_to(destino) <= 18.0:
		_indice_patrulla = (_indice_patrulla + 1) % _puntos_patrulla.size()
		_timer_espera_patrulla = 0.65
		velocity = Vector2.ZERO
		return

	_mover_hacia(destino, velocidad_patrulla)


func _procesar_alerta_carga(delta: float) -> void:
	velocity = Vector2.ZERO
	if _vestido != null:
		var dir := (_vestido.global_position - global_position).normalized()
		if dir.length_squared() > 0.01:
			_direccion_mirada = dir
	_timer_telegrafo -= delta
	if _timer_telegrafo <= 0.0:
		estado_actual = Estado.PERSECUCION


func _procesar_persecucion(_delta: float) -> void:
	if _vestido == null:
		return
	_mover_hacia(_vestido.global_position, velocidad_persecucion)
	_reproducir_sfx_aspiradora_si_toca()


func _procesar_succion(delta: float) -> void:
	if _vestido == null:
		return
	_reproducir_sfx_aspiradora_si_toca()

	var hacia := _vestido.global_position - global_position
	var dist := hacia.length()
	if dist > 4.0:
		_direccion_mirada = hacia.normalized()

	if dist > rango_contacto_dano * 0.9:
		_mover_hacia(_vestido.global_position, velocidad_persecucion * 0.72)
	else:
		velocity = Vector2.ZERO

	# Atracción moderada y siempre esquivable caminando o usando cintas/prensas
	if _vestido.get("puede_moverse") != false:
		var dir_pull := (global_position - _vestido.global_position).normalized()
		var factor_cercania := clampf(1.10 - (dist / maxf(1.0, rango_succion)) * 0.45, 0.45, 1.10)
		var paso := dir_pull * fuerza_succion * factor_cercania * delta
		_aplicar_desplazamiento_vestido(paso)

	# Daño único + atasco obligatorio para que la aspiradora nunca mate de golpe
	if dist <= rango_contacto_dano and _timer_cooldown_dano <= 0.0:
		_timer_cooldown_dano = intervalo_dano
		if _vestido.has_method("recibir_dano"):
			_vestido.recibir_dano(dano_golpe)
		var dir_escape := (_vestido.global_position - global_position).normalized()
		if dir_escape.length_squared() < 0.05:
			dir_escape = -_direccion_mirada
		_aplicar_desplazamiento_vestido(dir_escape * 28.0)
		estado_actual = Estado.ATASCADA
		_timer_atasco = duracion_atasco
		velocity = Vector2.ZERO


func _procesar_busqueda(delta: float) -> void:
	_timer_busqueda -= delta
	if _timer_busqueda <= 0.0 or global_position.distance_to(_ultima_pos_vista) <= 22.0:
		estado_actual = Estado.PATRULLA
		return
	_mover_hacia(_ultima_pos_vista, velocidad_patrulla * 1.05)


func _mover_hacia(destino: Vector2, velocidad: float) -> void:
	var objetivo_inmediato := destino
	if nav_agent and not NavigationServer2D.map_get_regions(nav_agent.get_navigation_map()).is_empty():
		if _timer_recalculo_ruta <= 0.0:
			nav_agent.target_position = destino
			_timer_recalculo_ruta = 0.16
		if not nav_agent.is_navigation_finished():
			objetivo_inmediato = nav_agent.get_next_path_position()

	var dir := objetivo_inmediato - global_position
	if dir.length_squared() < 4.0:
		velocity = Vector2.ZERO
		return
	dir = dir.normalized()
	_direccion_mirada = dir
	velocity = dir * velocidad
	move_and_slide()


func _aplicar_desplazamiento_vestido(paso: Vector2) -> void:
	if _vestido == null:
		return
	if not _vestido.test_move(_vestido.global_transform, paso):
		_vestido.global_position += paso
		return
	var px := Vector2(paso.x, 0.0)
	if absf(px.x) > 0.001 and not _vestido.test_move(_vestido.global_transform, px):
		_vestido.global_position += px
	var py := Vector2(0.0, paso.y)
	if absf(py.y) > 0.001 and not _vestido.test_move(_vestido.global_transform, py):
		_vestido.global_position += py


func _reproducir_sfx_aspiradora_si_toca() -> void:
	if _timer_sfx_aspiradora <= 0.0:
		_timer_sfx_aspiradora = 0.72
		if has_node("/root/GestorSFX"):
			get_node("/root/GestorSFX").reproducir("aspiradora", -6.0, randf_range(0.92, 1.06))


func _actualizar_orientacion_y_visuales(delta: float) -> void:
	_angulo_visual_cono = lerp_angle(_angulo_visual_cono, _direccion_mirada.angle(), clampf(delta * 10.0, 0.0, 1.0))
	if cono_vision:
		cono_vision.rotation = _angulo_visual_cono
	if borde_cono:
		borde_cono.rotation = _angulo_visual_cono

	if sprite_enemigo and absf(_direccion_mirada.x) > 0.12:
		sprite_enemigo.flip_h = _direccion_mirada.x < 0.0

	if particulas_polvo:
		particulas_polvo.emitting = (estado_actual == Estado.PERSECUCION or estado_actual == Estado.SUCCION)
		particulas_polvo.rotation = _angulo_visual_cono

	var color_cono: Color
	var color_borde: Color
	match estado_actual:
		Estado.SUCCION:
			color_cono = Color(0.95, 0.25, 0.28, 0.28)
			color_borde = Color(1.0, 0.42, 0.36, 0.85)
		Estado.PERSECUCION, Estado.ALERTA_CARGA:
			color_cono = Color(0.96, 0.56, 0.18, 0.24)
			color_borde = Color(1.0, 0.72, 0.28, 0.76)
		Estado.ATASCADA:
			color_cono = Color(0.65, 0.65, 0.72, 0.10)
			color_borde = Color(0.75, 0.75, 0.82, 0.35)
		Estado.BUSCANDO:
			color_cono = Color(0.95, 0.84, 0.30, 0.20)
			color_borde = Color(1.0, 0.90, 0.45, 0.62)
		_:
			color_cono = Color(0.86, 0.76, 0.56, 0.15)
			color_borde = Color(0.95, 0.86, 0.65, 0.42)

	if cono_vision:
		cono_vision.color = color_cono
	if borde_cono:
		borde_cono.default_color = color_borde
	if halo_alerta:
		halo_alerta.visible = (estado_actual == Estado.PERSECUCION or estado_actual == Estado.SUCCION or estado_actual == Estado.ALERTA_CARGA)
		halo_alerta.color = Color(1.0, 0.32, 0.28, 0.34 if estado_actual == Estado.SUCCION else 0.20)

	_actualizar_cartel_estado()


func _actualizar_cartel_estado() -> void:
	if not cartel_alerta or not etiqueta_alerta:
		return
	match estado_actual:
		Estado.SUCCION:
			cartel_alerta.visible = true
			etiqueta_alerta.text = "SUCCION"
			if fondo_cartel:
				fondo_cartel.color = Color(0.75, 0.14, 0.18, 0.92)
		Estado.ALERTA_CARGA:
			cartel_alerta.visible = true
			etiqueta_alerta.text = "!"
			if fondo_cartel:
				fondo_cartel.color = Color(0.90, 0.58, 0.14, 0.94)
		Estado.PERSECUCION:
			cartel_alerta.visible = true
			etiqueta_alerta.text = "!"
			if fondo_cartel:
				fondo_cartel.color = Color(0.82, 0.42, 0.12, 0.92)
		Estado.ATASCADA:
			cartel_alerta.visible = true
			etiqueta_alerta.text = "ATASCADA"
			if fondo_cartel:
				fondo_cartel.color = Color(0.38, 0.42, 0.52, 0.92)
		Estado.BUSCANDO:
			cartel_alerta.visible = true
			etiqueta_alerta.text = "?"
			if fondo_cartel:
				fondo_cartel.color = Color(0.55, 0.48, 0.16, 0.88)
		_:
			cartel_alerta.visible = false


func _notificar_hud() -> void:
	var nivel := 0
	var texto := ""
	match estado_actual:
		Estado.SUCCION:
			nivel = 2
			texto = "¡SUCCION DE ASPIRADORA!"
		Estado.PERSECUCION, Estado.ALERTA_CARGA:
			nivel = 2
			texto = "¡ABUELA ASPIRADORA!"
		Estado.ATASCADA:
			nivel = 1
			texto = "Aspiradora atascada..."
		Estado.BUSCANDO:
			nivel = 1
			texto = "Revisando bastidores..."
		_:
			nivel = 0
			texto = "🧹 Aspiradora: Patrullando"

	if nivel == _ultimo_nivel_alerta_hud and nivel == 0 and _ultimo_nivel_alerta_hud != -1:
		return
	_ultimo_nivel_alerta_hud = nivel

	if _hud and _hud.has_method("actualizar_alerta_enemigo"):
		_hud.actualizar_alerta_enemigo(nivel, texto)


func obtener_ruta_nav_debug() -> PackedVector2Array:
	if nav_agent:
		return nav_agent.get_current_navigation_path()
	return PackedVector2Array()


func obtener_objetivo_debug() -> Vector2:
	if nav_agent:
		return nav_agent.target_position
	return global_position


func obtener_etiqueta_estado_debug() -> String:
	match estado_actual:
		Estado.PATRULLA:
			return "Aspiradora · Patrulla"
		Estado.ALERTA_CARGA:
			return "Aspiradora · Alerta"
		Estado.PERSECUCION:
			return "Aspiradora · Persiguiendo"
		Estado.SUCCION:
			return "Aspiradora · Succionando"
		Estado.ATASCADA:
			return "Aspiradora · Atascada"
		Estado.BUSCANDO:
			return "Aspiradora · Buscando"
	return "Aspiradora"
