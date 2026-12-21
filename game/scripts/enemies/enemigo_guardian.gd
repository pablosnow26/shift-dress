class_name EnemigoGuardian
extends CharacterBody2D

## Enemigo IA para la Zona 2 (Cavernas de Tintes): Gólem Guardián de Cristal (Nivel 4).
## - Patrulla A <-> B proyectando un haz de linterna real recortado por rocas y pilares.
## - Al ver al vestido, toca el silbato y lo persigue sorteando obstáculos (NavigationAgent2D + context steering).
## - Al acercarse a distancia de táser, carga durante 0.45s (telegrafiado con chispas para poder cubrirse tras un pilar)
##   y dispara un arco eléctrico que resta integridad (-35%) y paraliza brevemente al vestido.

signal estado_alerta_cambiado(nivel_alerta: int)

enum Estado {
	PATRULLA,
	INVESTIGANDO,
	PERSECUCION,
	CARGANDO,
	DESCARGANDO,
	REGRESANDO
}

@export_group("Patrulla en Circuito con Barrido")
@export var punto_a: Marker2D = null
@export var punto_b: Marker2D = null
@export var velocidad_patrulla: float = 96.0
@export var pausa_en_extremos: float = 1.05
@export var angulo_barrido_grados: float = 52.0

@export_group("Linterna y Persecución")
@export var velocidad_persecucion: float = 148.0
@export var velocidad_regreso: float = 110.0
@export var distancia_vision: float = 295.0
@export var angulo_vision_grados: float = 60.0
@export var radio_percepcion_cercana: float = 48.0
@export var tiempo_memoria_persecucion: float = 2.6
@export var tiempo_max_investigacion: float = 6.5
@export var tiempo_atasco_investigacion: float = 1.1
@export var radio_llegada_investigacion: float = 44.0

@export_group("Ataque Táser Eléctrico")
@export var distancia_taser: float = 132.0
@export var tiempo_carga_taser: float = 0.48
@export var dano_taser: int = 35
@export var duracion_aturdimiento: float = 0.65
@export var tiempo_enfriamiento_taser: float = 2.9

@onready var visual_enemigo: Node2D = $VisualEnemigo
@onready var sprite: Sprite2D = $VisualEnemigo/Sprite2D
@onready var halo_alerta: Sprite2D = get_node_or_null("VisualEnemigo/HaloAlerta")
@onready var sombra: Sprite2D = get_node_or_null("VisualEnemigo/Sombra")
@onready var cono_vision: Polygon2D = $ConoVision
@onready var borde_cono: Line2D = $BordeCono
@onready var nav_agent: NavigationAgent2D = get_node_or_null("NavigationAgent2D")
@onready var cartel_alerta: Node2D = get_node_or_null("CartelAlerta")
@onready var etiqueta_alerta_npc: Label = get_node_or_null("CartelAlerta/Fondo/Etiqueta")
@onready var fondo_alerta_npc: PanelContainer = get_node_or_null("CartelAlerta/Fondo")
@onready var particulas_chispas: GPUParticles2D = get_node_or_null("ParticulasChispas")

var estado_actual: Estado = Estado.PATRULLA
var vestido: Vestido = null

var _pos_a: Vector2 = Vector2.ZERO
var _pos_b: Vector2 = Vector2.ZERO
var _puntos_ruta: Array[Vector2] = []
var _indice_ruta: int = 0
var _patrulla_inicializada: bool = false
var _yendo_a_b: bool = true
var _temporizador_pausa: float = 0.0
var _angulo_base_barrido: float = 0.0

var _direccion_mirada: Vector2 = Vector2.DOWN
var _ultima_posicion_vista: Vector2 = Vector2.ZERO
var _tiempo_sin_ver: float = 0.0
var _tiempo_enfriamiento: float = 0.0
var _tiempo_carga: float = 0.0
var _tiempo_anim: float = 0.0
var _en_descarga: bool = false
var _puntos_investigacion: Array[Vector2] = []
var _pausa_investigacion: float = 0.0
var _tiempo_investigacion: float = 0.0
var _tiempo_sin_progreso_inv: float = 0.0
var _mejor_dist_inv: float = INF
var _objetivo_debug: Vector2 = Vector2.ZERO
var _ruta_nav_debug: PackedVector2Array = PackedVector2Array()

var _estilo_cartel_npc: StyleBoxFlat = null
var _hud_ref: Node = null
var _linea_rayo: Line2D = null
var _linea_rayo_nucleo: Line2D = null


func _ready() -> void:
	add_to_group("enemigos")
	_configurar_cartel_alerta()
	_crear_lineas_rayo()
	call_deferred("_inicializar_referencias")


func _crear_lineas_rayo() -> void:
	_linea_rayo = Line2D.new()
	_linea_rayo.name = "RayoTaserExterior"
	_linea_rayo.width = 7.0
	_linea_rayo.default_color = Color(0.28, 0.88, 1.0, 0.92)
	_linea_rayo.z_index = 18
	_linea_rayo.visible = false
	add_child(_linea_rayo)

	_linea_rayo_nucleo = Line2D.new()
	_linea_rayo_nucleo.name = "RayoTaserNucleo"
	_linea_rayo_nucleo.width = 2.6
	_linea_rayo_nucleo.default_color = Color(1.0, 0.98, 0.72, 1.0)
	_linea_rayo_nucleo.z_index = 19
	_linea_rayo_nucleo.visible = false
	add_child(_linea_rayo_nucleo)


func _inicializar_referencias() -> void:
	_puntos_ruta.clear()
	var nodo_ruta: Node = get_node_or_null("../RutaPatrulla")
	if nodo_ruta != null:
		for hijo in nodo_ruta.get_children():
			if hijo is Marker2D:
				_puntos_ruta.append((hijo as Marker2D).global_position)

	if _puntos_ruta.is_empty():
		if punto_a == null:
			punto_a = get_node_or_null("../PuntoA") as Marker2D
		if punto_b == null:
			punto_b = get_node_or_null("../PuntoB") as Marker2D
		_pos_a = punto_a.global_position if punto_a != null else global_position + Vector2(0, -165)
		_pos_b = punto_b.global_position if punto_b != null else global_position + Vector2(0, 165)
		_puntos_ruta.append(_pos_a)
		_puntos_ruta.append(_pos_b)

	_indice_ruta = 0
	if _puntos_ruta.size() > 1 and global_position.distance_to(_puntos_ruta[0]) < 24.0:
		_indice_ruta = 1

	var dir_inicial: Vector2 = (_puntos_ruta[_indice_ruta] - global_position)
	if dir_inicial.length_squared() > 4.0:
		_direccion_mirada = dir_inicial.normalized()

	var nodo_vestido: Node = get_tree().get_first_node_in_group("vestido")
	if nodo_vestido is Vestido:
		vestido = nodo_vestido as Vestido
		if vestido.has_signal("entrada_nivel_completada") and not vestido.entrada_nivel_completada.is_connected(_on_vestido_listo):
			vestido.entrada_nivel_completada.connect(_on_vestido_listo)

	if get_tree().current_scene != null:
		_hud_ref = get_tree().current_scene.get_node_or_null("HUD")

	if nav_agent != null:
		nav_agent.path_desired_distance = 14.0
		nav_agent.target_desired_distance = 12.0

	_patrulla_inicializada = true
	_notificar_alerta_hud(0, "💎 Gólem Guardián: Patrullando")
	_actualizar_cartel_npc("", Color.TRANSPARENT, false)


func _on_vestido_listo() -> void:
	if _hud_ref != null and _hud_ref.has_method("mostrar_tutorial_guardian_una_vez"):
		_hud_ref.mostrar_tutorial_guardian_una_vez()
	_notificar_alerta_hud(0, "💎 Gólem Guardián: Patrullando")


func _configurar_cartel_alerta() -> void:
	if fondo_alerta_npc == null or etiqueta_alerta_npc == null:
		return
	_estilo_cartel_npc = StyleBoxFlat.new()
	_estilo_cartel_npc.bg_color = Color(0.16, 0.56, 0.88, 0.96)
	_estilo_cartel_npc.border_color = Color(1.0, 0.96, 0.72, 0.96)
	_estilo_cartel_npc.set_border_width_all(2)
	_estilo_cartel_npc.set_corner_radius_all(10)
	fondo_alerta_npc.add_theme_stylebox_override("panel", _estilo_cartel_npc)

	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	sf.font_weight = 800
	etiqueta_alerta_npc.add_theme_font_override("font", sf)
	etiqueta_alerta_npc.add_theme_font_size_override("font_size", 16)
	etiqueta_alerta_npc.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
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
		tw.tween_property(cartel_alerta, "scale", Vector2.ONE, 0.20)


func _notificar_alerta_hud(nivel: int, texto_extra: String = "") -> void:
	estado_alerta_cambiado.emit(nivel)
	if _hud_ref != null and vestido != null and not vestido._en_probador and _hud_ref.has_method("actualizar_alerta_enemigo"):
		_hud_ref.actualizar_alerta_enemigo(nivel, texto_extra)


func _physics_process(delta: float) -> void:
	if not _patrulla_inicializada:
		return

	if _tiempo_enfriamiento > 0.0:
		_tiempo_enfriamiento = maxf(0.0, _tiempo_enfriamiento - delta)

	if _en_descarga or estado_actual == Estado.DESCARGANDO:
		velocity = Vector2.ZERO
		if vestido != null and is_instance_valid(vestido):
			_actualizar_geometria_rayo(vestido.global_position)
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
					_actualizar_cartel_npc("!", Color(0.90, 0.22, 0.26, 0.96), true)
					_notificar_alerta_hud(2, "💎 ¡EL GÓLEM TE HA VISTO!")
				else:
					_tiempo_sin_ver += delta
					_actualizar_cartel_npc("?", Color(0.90, 0.62, 0.14, 0.96), true)
					_notificar_alerta_hud(1, "💎 Gólem Guardián: Buscando...")

				var dist: float = global_position.distance_to(vestido.global_position)
				if dist <= distancia_taser and _tiempo_enfriamiento <= 0.0 and _tiene_linea_directa(vestido.global_position):
					_iniciar_carga_taser()
				elif _tiempo_sin_ver >= tiempo_memoria_persecucion:
					_iniciar_investigacion(_ultima_posicion_vista)
				else:
					var destino_caza: Vector2 = _calcular_punto_intercepcion() if ve_al_vestido else _ultima_posicion_vista
					_mover_hacia(destino_caza, velocidad_persecucion, delta)

		Estado.CARGANDO:
			velocity = Vector2.ZERO
			if vestido == null or not is_instance_valid(vestido) or vestido.integridad <= 0:
				_cancelar_carga()
				_cambiar_a_regreso()
			else:
				var dir_v: Vector2 = (vestido.global_position - global_position)
				if dir_v.length_squared() > 4.0:
					_direccion_mirada = dir_v.normalized()
				var sigue_a_tiro: bool = dir_v.length() <= distancia_taser + 28.0 and _tiene_linea_directa(vestido.global_position)
				if not sigue_a_tiro:
					# ¡El jugador se cubrió tras un pilar a tiempo!
					_cancelar_carga()
					estado_actual = Estado.PERSECUCION
					_ultima_posicion_vista = vestido.global_position
				else:
					_tiempo_carga += delta
					_actualizar_linea_apuntado(vestido.global_position)
					if _tiempo_carga >= tiempo_carga_taser:
						_disparar_taser()
						return

		Estado.REGRESANDO:
			if ve_al_vestido:
				_iniciar_persecucion()
			else:
				var destino_patrulla: Vector2 = _obtener_objetivo_patrulla()
				if global_position.distance_to(destino_patrulla) <= 18.0:
					estado_actual = Estado.PATRULLA
					_actualizar_cartel_npc("", Color.TRANSPARENT, false)
					_notificar_alerta_hud(0, "💎 Gólem Guardián: Patrullando")
				else:
					_mover_hacia(destino_patrulla, velocidad_regreso, delta)
					if _tiempo_enfriamiento <= 0.0:
						_notificar_alerta_hud(0, "💎 Gólem Guardián: Patrullando")

	_actualizar_cono_vision(ve_al_vestido)
	_actualizar_animacion_visual(delta, velocity.length_squared() > 25.0)


func _obtener_objetivo_patrulla() -> Vector2:
	if _puntos_ruta.is_empty():
		return global_position
	return _puntos_ruta[_indice_ruta % _puntos_ruta.size()]


func _procesar_patrulla(delta: float) -> void:
	if _puntos_ruta.is_empty():
		velocity = Vector2.ZERO
		return

	var objetivo: Vector2 = _obtener_objetivo_patrulla()
	if _temporizador_pausa > 0.0:
		_temporizador_pausa -= delta
		velocity = Vector2.ZERO
		# Barrido activo de linterna izquierda <-> derecha en cada esquina del circuito
		var progreso: float = 1.0 - clampf(_temporizador_pausa / maxf(0.01, pausa_en_extremos), 0.0, 1.0)
		var desvio: float = sin(progreso * TAU) * deg_to_rad(angulo_barrido_grados)
		var dir_barrido: Vector2 = Vector2.RIGHT.rotated(_angulo_base_barrido + desvio)
		_direccion_mirada = _direccion_mirada.slerp(dir_barrido, minf(1.0, delta * 9.0)).normalized()
		return

	if global_position.distance_to(objetivo) <= 16.0:
		_indice_ruta = (_indice_ruta + 1) % _puntos_ruta.size()
		_temporizador_pausa = pausa_en_extremos
		var siguiente: Vector2 = _obtener_objetivo_patrulla()
		var dir_sig: Vector2 = (siguiente - global_position)
		_angulo_base_barrido = dir_sig.angle() if dir_sig.length_squared() > 4.0 else _direccion_mirada.angle()
		velocity = Vector2.ZERO
		return

	_mover_hacia(objetivo, velocidad_patrulla, delta)


func _iniciar_persecucion() -> void:
	var recien: bool = estado_actual != Estado.PERSECUCION
	estado_actual = Estado.PERSECUCION
	_tiempo_sin_ver = 0.0
	if vestido != null:
		_ultima_posicion_vista = vestido.global_position
	_actualizar_cartel_npc("!", Color(0.90, 0.22, 0.26, 0.96), true)
	_notificar_alerta_hud(2, "💎 ¡EL GÓLEM TE HA VISTO!")

	if recien:
		GestorSFX.reproducir("golem_alerta", -2.2)
		if visual_enemigo != null:
			var tw: Tween = create_tween()
			tw.set_trans(Tween.TRANS_BACK)
			tw.set_ease(Tween.EASE_OUT)
			tw.tween_property(visual_enemigo, "scale", Vector2(1.16, 0.86), 0.09)
			tw.tween_property(visual_enemigo, "scale", Vector2.ONE, 0.16)


func _iniciar_carga_taser() -> void:
	estado_actual = Estado.CARGANDO
	_tiempo_carga = 0.0
	velocity = Vector2.ZERO
	_actualizar_cartel_npc("⚡", Color(0.18, 0.66, 0.94, 0.98), true)
	_notificar_alerta_hud(3, "🔮 ¡RAYO DE CRISTAL CARGANDO!")
	if particulas_chispas != null:
		particulas_chispas.emitting = true


func _cancelar_carga() -> void:
	_tiempo_carga = 0.0
	if _linea_rayo != null:
		_linea_rayo.visible = false
	if _linea_rayo_nucleo != null:
		_linea_rayo_nucleo.visible = false
	if particulas_chispas != null:
		particulas_chispas.emitting = false


func _actualizar_linea_apuntado(destino_global: Vector2) -> void:
	if _linea_rayo == null or _linea_rayo_nucleo == null:
		return
	var origen_local := Vector2(12.0 * (-1.0 if sprite.flip_h else 1.0), 4.0)
	var fin_local: Vector2 = to_local(destino_global)
	var t_c: float = clampf(_tiempo_carga / tiempo_carga_taser, 0.0, 1.0)
	_linea_rayo.visible = true
	_linea_rayo.width = 2.0 + t_c * 2.5
	_linea_rayo.default_color = Color(1.0, 0.90, 0.28, 0.35 + 0.45 * sin(_tiempo_anim * 36.0))
	_linea_rayo.points = PackedVector2Array([origen_local, fin_local])
	_linea_rayo_nucleo.visible = false


func _actualizar_geometria_rayo(destino_global: Vector2) -> void:
	if _linea_rayo == null or _linea_rayo_nucleo == null:
		return
	var origen_local := Vector2(14.0 * (-1.0 if sprite.flip_h else 1.0), 4.0)
	var fin_local: Vector2 = to_local(destino_global)
	var segmentos: int = 8
	var pts := PackedVector2Array()
	var dir: Vector2 = (fin_local - origen_local)
	var perp: Vector2 = dir.normalized().orthogonal() if dir.length_squared() > 1.0 else Vector2.UP
	pts.append(origen_local)
	for i in range(1, segmentos):
		var frac: float = float(i) / float(segmentos)
		var base_p: Vector2 = origen_local.lerp(fin_local, frac)
		var jitter: float = randf_range(-11.0, 11.0)
		pts.append(base_p + perp * jitter)
	pts.append(fin_local)

	_linea_rayo.visible = true
	_linea_rayo.width = 8.0
	_linea_rayo.default_color = Color(0.24, 0.88, 1.0, 0.94)
	_linea_rayo.points = pts

	_linea_rayo_nucleo.visible = true
	_linea_rayo_nucleo.width = 3.0
	_linea_rayo_nucleo.default_color = Color(1.0, 0.98, 0.72, 1.0)
	_linea_rayo_nucleo.points = pts


func _disparar_taser() -> void:
	if _en_descarga or vestido == null or not is_instance_valid(vestido):
		return

	_en_descarga = true
	estado_actual = Estado.DESCARGANDO
	velocity = Vector2.ZERO
	vestido.puede_moverse = false
	vestido.velocity = Vector2.ZERO

	_actualizar_cartel_npc("⚡!", Color(0.14, 0.74, 0.98, 1.0), true)
	_notificar_alerta_hud(3, "🔮 ¡IMPACTO DE CRISTAL!")
	GestorSFX.reproducir("taser", -2.0)

	if particulas_chispas != null:
		particulas_chispas.global_position = vestido.global_position
		particulas_chispas.emitting = true

	# Texto cómico flotante
	_crear_texto_shock(vestido.global_position, "⚡ ¡BZZZT! (-%d%%)" % dano_taser)

	# Vibración eléctrica y flash cian/amarillo en el vestido
	if vestido.has_method("_disparar_flash"):
		vestido._disparar_flash(Color(0.32, 0.95, 1.0, 1.0), 0.85, 0.48)
	var pos_base_vis: Vector2 = vestido.visual_vestido.position if vestido.visual_vestido != null else Vector2.ZERO
	if vestido.visual_vestido != null:
		var tw_vib: Tween = vestido.create_tween()
		for i in range(6):
			var signo: float = 1.0 if i % 2 == 0 else -1.0
			tw_vib.tween_property(vestido.visual_vestido, "position", pos_base_vis + Vector2(5.0 * signo, -2.0 * signo), 0.05)
		tw_vib.tween_property(vestido.visual_vestido, "position", pos_base_vis, 0.06)

	await get_tree().create_timer(0.42).timeout
	if not is_inside_tree():
		return

	if vestido != null and is_instance_valid(vestido):
		# Empuje seguro alejando un poco el vestido tras la descarga
		var dir_empuje: Vector2 = (vestido.global_position - global_position).normalized()
		if dir_empuje.length_squared() > 0.1 and not vestido.test_move(vestido.global_transform, dir_empuje * 22.0):
			vestido.global_position += dir_empuje * 22.0
		vestido.recibir_dano(dano_taser)

	await get_tree().create_timer(maxf(0.15, duracion_aturdimiento - 0.42)).timeout
	if not is_inside_tree():
		return

	_cancelar_carga()
	if particulas_chispas != null:
		particulas_chispas.position = Vector2.ZERO

	_en_descarga = false
	_tiempo_enfriamiento = tiempo_enfriamiento_taser
	_cambiar_a_regreso()

	if vestido != null and is_instance_valid(vestido) and vestido.integridad > 0:
		vestido.puede_moverse = true
		if vestido.visual_vestido != null:
			var tw_esc: Tween = vestido.create_tween()
			for i in range(5):
				tw_esc.tween_property(vestido.visual_vestido, "modulate:a", 0.55, 0.11)
				tw_esc.tween_property(vestido.visual_vestido, "modulate:a", 1.0, 0.11)


func _crear_texto_shock(pos: Vector2, texto: String) -> void:
	if get_tree().current_scene == null:
		return
	var nodo := Node2D.new()
	nodo.z_index = 25
	nodo.global_position = pos + Vector2(0.0, -38.0)

	var lbl := Label.new()
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	sf.font_weight = 800
	lbl.add_theme_font_override("font", sf)
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.98, 1.0, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.24, 0.44, 0.98))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.text = texto
	lbl.position = Vector2(-80.0, -12.0)
	lbl.custom_minimum_size = Vector2(160.0, 26.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodo.add_child(lbl)
	get_tree().current_scene.add_child(nodo)

	var tw: Tween = nodo.create_tween()
	tw.set_parallel(true)
	tw.tween_property(nodo, "global_position:y", nodo.global_position.y - 28.0, 0.65)
	tw.tween_property(nodo, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(nodo.queue_free)


func _cambiar_a_regreso() -> void:
	estado_actual = Estado.REGRESANDO
	if not _puntos_ruta.is_empty():
		var mejor_idx: int = 0
		var mejor_dist: float = INF
		for i in range(_puntos_ruta.size()):
			var d: float = global_position.distance_to(_puntos_ruta[i])
			if d < mejor_dist:
				mejor_dist = d
				mejor_idx = i
		_indice_ruta = mejor_idx
	_actualizar_cartel_npc("", Color.TRANSPARENT, false)
	_notificar_alerta_hud(1 if _tiempo_enfriamiento > 0.0 else 0, "💎 Gólem Guardián: Recargando..." if _tiempo_enfriamiento > 0.0 else "💎 Gólem Guardián: Patrullando")


## IA adaptativa del Santuario: al despertar un cristal elemental, el Gólem siente su resonancia
## y calcula una ruta A* sobre el NavMesh a través del laberinto para acudir a esa cámara.
func reaccionar_a_cristal(pos_cristal: Vector2, cristales_activos: int) -> void:
	velocidad_patrulla = 80.0 + float(cristales_activos) * 8.0
	velocidad_persecucion = 122.0 + float(cristales_activos) * 10.0
	if _en_descarga or estado_actual == Estado.PERSECUCION or estado_actual == Estado.CARGANDO:
		return
	_iniciar_investigacion(pos_cristal, "💎 ¡El Gólem acude al cristal!")


func alertar_por_evento(pos_evento: Vector2, radio_oido: float = 420.0) -> void:
	if _en_descarga or estado_actual == Estado.PERSECUCION or estado_actual == Estado.CARGANDO or estado_actual == Estado.DESCARGANDO:
		return
	if global_position.distance_to(pos_evento) > radio_oido:
		return
	_iniciar_investigacion(pos_evento)


func _iniciar_investigacion(centro: Vector2, texto_hud: String = "💎 Gólem: Investigando...") -> void:
	estado_actual = Estado.INVESTIGANDO
	_pausa_investigacion = 0.0
	_tiempo_investigacion = 0.0
	_tiempo_sin_progreso_inv = 0.0
	_mejor_dist_inv = INF
	_puntos_investigacion.clear()

	var centro_nav: Vector2 = _ajustar_a_navmesh(centro)
	_puntos_investigacion.append(centro_nav)
	for ang_deg in [-60.0, 60.0]:
		var dir_flanco: Vector2 = _direccion_mirada.rotated(deg_to_rad(ang_deg))
		var flanco_nav: Vector2 = _ajustar_a_navmesh(centro_nav + dir_flanco * 95.0)
		if flanco_nav.distance_to(centro_nav) >= 28.0 and _hay_linea_entre(centro_nav, flanco_nav):
			_puntos_investigacion.append(flanco_nav)
	_actualizar_cartel_npc("?", Color(0.66, 0.28, 0.90, 0.96), true)
	_notificar_alerta_hud(1, texto_hud)


func _avanzar_punto_investigacion(pausa: float) -> void:
	if not _puntos_investigacion.is_empty():
		_puntos_investigacion.remove_at(0)
	_pausa_investigacion = pausa
	_tiempo_sin_progreso_inv = 0.0
	_mejor_dist_inv = INF
	velocity = Vector2.ZERO


func _procesar_investigacion(delta: float) -> void:
	_tiempo_investigacion += delta
	if _tiempo_investigacion >= tiempo_max_investigacion or _puntos_investigacion.is_empty():
		_cambiar_a_regreso()
		return
	if _pausa_investigacion > 0.0:
		_pausa_investigacion -= delta
		velocity = Vector2.ZERO
		_direccion_mirada = _direccion_mirada.rotated(sin(_tiempo_anim * 4.8) * delta * 2.8).normalized()
		return

	var objetivo: Vector2 = _puntos_investigacion[0]
	var dist_obj: float = global_position.distance_to(objetivo)
	var nav_terminado: bool = (
		nav_agent != null
		and nav_agent.target_position.distance_to(objetivo) <= 20.0
		and nav_agent.is_navigation_finished()
	)
	if dist_obj <= radio_llegada_investigacion or (nav_terminado and dist_obj <= radio_llegada_investigacion + 16.0):
		_avanzar_punto_investigacion(0.80)
		return

	if dist_obj < _mejor_dist_inv - 4.0:
		_mejor_dist_inv = dist_obj
		_tiempo_sin_progreso_inv = 0.0
	else:
		_tiempo_sin_progreso_inv += delta
		if _tiempo_sin_progreso_inv >= tiempo_atasco_investigacion:
			_avanzar_punto_investigacion(0.45)
			return

	_mover_hacia(objetivo, velocidad_regreso * 1.10, delta)


func _calcular_punto_intercepcion() -> Vector2:
	if vestido == null or not is_instance_valid(vestido):
		return _ultima_posicion_vista
	var dist: float = global_position.distance_to(vestido.global_position)
	if dist < 90.0:
		return vestido.global_position
	var vel_v: Vector2 = vestido.velocidad_real_estimada if "velocidad_real_estimada" in vestido else Vector2.ZERO
	var t_adelanto: float = clampf(dist / maxf(80.0, velocidad_persecucion) * 0.45, 0.0, 0.50)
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
		Estado.PATRULLA: return "GOLEM: PATRULLA (NavMesh)"
		Estado.INVESTIGANDO: return "GOLEM: RASTREO CRISTAL (A*)"
		Estado.PERSECUCION: return "GOLEM: INTERCEPTANDO (A*)"
		Estado.CARGANDO: return "GOLEM: CARGANDO RAYO"
		Estado.DESCARGANDO: return "GOLEM: IMPACTO"
		Estado.REGRESANDO: return "GOLEM: REGRESANDO (A*)"
	return "GOLEM"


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

	var dir_base: Vector2 = (punto_guia - global_position).normalized()
	var dir_final: Vector2 = _aplicar_evasion_obstaculos(dir_base)
	_direccion_mirada = _direccion_mirada.slerp(dir_final, minf(1.0, delta * 9.5)).normalized()
	velocity = dir_final * velocidad
	move_and_slide()


func _hay_linea_entre(desde: Vector2, hasta: Vector2) -> bool:
	var espacio: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(desde, hasta, 1)
	var excluidos: Array[RID] = [get_rid()]
	if vestido != null and is_instance_valid(vestido):
		excluidos.append(vestido.get_rid())
	q.exclude = excluidos
	return espacio.intersect_ray(q).is_empty()


func _tiene_linea_directa(destino: Vector2) -> bool:
	return _hay_linea_entre(global_position, destino)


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
	var q_frente := PhysicsRayQueryParameters2D.create(global_position, global_position + dir_objetivo * 44.0, 1)
	q_frente.exclude = excluidos
	if espacio.intersect_ray(q_frente).is_empty():
		return dir_objetivo

	var mejor_dir: Vector2 = dir_objetivo
	var mejor_punt: float = -999.0
	for i in range(16):
		var ang: float = float(i) * (TAU / 16.0)
		var cand: Vector2 = Vector2.RIGHT.rotated(ang)
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + cand * 50.0, 1)
		q.exclude = excluidos
		var hit: Dictionary = espacio.intersect_ray(q)
		var despeje: float = 1.0
		if not hit.is_empty():
			despeje = global_position.distance_to(hit["position"]) / 50.0 - 1.2
		var punt: float = cand.dot(dir_objetivo) + despeje * 1.35
		if punt > mejor_punt:
			mejor_punt = punt
			mejor_dir = cand
	return mejor_dir.normalized()


func _puede_ver_vestido() -> bool:
	if _tiempo_enfriamiento > 0.0 or _en_descarga:
		return false
	if vestido == null or not is_instance_valid(vestido):
		return false
	if vestido.get_meta("invisible", false):
		return false
	if vestido.integridad <= 0 or not vestido.puede_moverse or vestido._en_probador:
		return false

	var al_vestido: Vector2 = vestido.global_position - global_position
	var dist: float = al_vestido.length()
	if dist > distancia_vision or dist < 0.001:
		return false
	var dentro_ang: bool = absf(_direccion_mirada.angle_to(al_vestido / dist)) <= deg_to_rad(angulo_vision_grados * 0.5)
	if not dentro_ang and dist > radio_percepcion_cercana:
		return false
	return _tiene_linea_directa(vestido.global_position)


func _actualizar_cono_vision(viendo_vestido: bool) -> void:
	if cono_vision == null:
		return

	var rayos: int = 20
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
		var pb := puntos.duplicate()
		pb.append(Vector2.ZERO)
		borde_cono.points = pb

	# Haz de linterna cálida en patrulla -> azul-eléctrico al cargar táser -> rojo en persecución
	if _tiempo_enfriamiento > 0.0:
		cono_vision.color = Color(0.68, 0.72, 0.84, 0.10)
		if borde_cono != null:
			borde_cono.default_color = Color(0.68, 0.72, 0.84, 0.22)
	elif estado_actual == Estado.CARGANDO:
		var p_el: float = 0.28 + 0.12 * sin(_tiempo_anim * 28.0)
		cono_vision.color = Color(0.24, 0.84, 1.0, p_el)
		if borde_cono != null:
			borde_cono.default_color = Color(0.62, 0.96, 1.0, 0.72)
	elif estado_actual == Estado.PERSECUCION and viendo_vestido:
		var pulso: float = 0.24 + 0.08 * (0.5 + 0.5 * sin(_tiempo_anim * 10.0))
		cono_vision.color = Color(0.95, 0.26, 0.28, pulso)
		if borde_cono != null:
			borde_cono.default_color = Color(1.0, 0.36, 0.36, 0.58)
	elif estado_actual == Estado.PERSECUCION:
		cono_vision.color = Color(0.96, 0.66, 0.22, 0.22)
		if borde_cono != null:
			borde_cono.default_color = Color(0.96, 0.66, 0.22, 0.45)
	else:
		# Haz de linterna luminoso destacando en la caverna
		cono_vision.color = Color(1.0, 0.94, 0.62, 0.24)
		if borde_cono != null:
			borde_cono.default_color = Color(1.0, 0.88, 0.46, 0.46)


func _actualizar_animacion_visual(delta: float, en_marcha: bool) -> void:
	_tiempo_anim += delta

	visual_enemigo.position = Vector2.ZERO
	visual_enemigo.rotation = 0.0

	if absf(velocity.x) > 0.1:
		sprite.flip_h = velocity.x < 0.0

	if absf(_direccion_mirada.x) > 0.15:
		sprite.flip_h = _direccion_mirada.x < 0.0

	if estado_actual == Estado.CARGANDO:
		visual_enemigo.position = Vector2(sin(_tiempo_anim * 50.0) * 2.0, -2.0)
		visual_enemigo.rotation = 0.0
	elif en_marcha:
		var freq: float = 13.5 if estado_actual == Estado.PERSECUCION else 8.8
		var onda: float = sin(_tiempo_anim * freq)
		visual_enemigo.position = Vector2(0.0, -absf(onda) * 3.0)
		visual_enemigo.rotation = onda * 0.05
	else:
		visual_enemigo.position = Vector2(0.0, sin(_tiempo_anim * 2.8) * -1.1)
		visual_enemigo.rotation = lerpf(visual_enemigo.rotation, 0.0, minf(1.0, delta * 10.0))

	if sombra != null:
		sombra.position = Vector2(0.0, 22.0) - visual_enemigo.position * 0.5
	if halo_alerta != null:
		if estado_actual == Estado.CARGANDO or estado_actual == Estado.DESCARGANDO:
			halo_alerta.modulate = Color(0.28, 0.90, 1.0, 0.65)
		elif estado_actual == Estado.PERSECUCION:
			halo_alerta.modulate = Color(0.96, 0.28, 0.30, 0.50)
		else:
			halo_alerta.modulate = Color(1.0, 0.86, 0.46, 0.32)
