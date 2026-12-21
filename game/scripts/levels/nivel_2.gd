extends Node2D

@export var activar_generacion_procedural: bool = true
@export var cantidad_jabones_procedurales: int = 2

@onready var vestido: Node2D = $Vestido
@onready var puerta_entrada: Node2D = get_node_or_null("PuertaEntrada")
@onready var spawn_entrada: Marker2D = $SpawnEntrada
@onready var camara: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUD
@onready var maniqui: Node2D = get_node_or_null("Maniqui")
@onready var maniqui_area: Area2D = get_node_or_null("Maniqui/Area2D")
@onready var limpieza: Node2D = get_node_or_null("Limpieza")
@onready var contenedor_charcos: Node2D = get_node_or_null("Charcos")
@onready var puerta_salida: Node2D = get_node_or_null("PuertaSalida")
@onready var destino_salida_camara: Marker2D = get_node_or_null("DestinoSalidaCamara")
@onready var region_navegacion: NavigationRegion2D = get_node_or_null("NavigationRegion2D")
@onready var enemigo: EnemigoTijeras = get_node_or_null("EnemigoTijeras")
@onready var punto_a: Marker2D = get_node_or_null("PuntoA")
@onready var punto_b: Marker2D = get_node_or_null("PuntoB")


func _ready() -> void:
	GestorMusica.reproducir("boutique", -10.5, 0.85)
	if puerta_salida != null and destino_salida_camara != null:
		puerta_salida.destino_camara = destino_salida_camara

	# 1. Aplicar distribución procedural ANTES de hornear la navegación
	# Si existe un checkpoint de maniquí completado, mantenemos la misma semilla del mapa
	if activar_generacion_procedural and spawn_entrada != null:
		var semilla_nivel: int = EstadoPartida.obtener_o_crear_semilla(scene_file_path)
		GeneradorProceduralNivel.aplicar_a_nivel(
			self,
			spawn_entrada.global_position,
			maniqui,
			limpieza,
			puerta_salida,
			contenedor_charcos,
			cantidad_jabones_procedurales,
			semilla_nivel
		)

	# 2. Hornear malla de navegación de la tienda tras colocar todos los elementos
	_configurar_navegacion_tienda()
	PulidoVisualEscena.aplicar(self, "taller")

	if enemigo != null:
		if punto_a != null:
			enemigo.punto_a = punto_a
		if punto_b != null:
			enemigo.punto_b = punto_b
		if spawn_entrada != null:
			enemigo.punto_respawn_vestido = spawn_entrada

	if puerta_salida != null:
		if camara != null and camara.has_method("mover_a_habitacion"):
			puerta_salida.puerta_abierta.connect(camara.mover_a_habitacion)
		puerta_salida.salida_completada.connect(_on_salida_completada)

	if maniqui_area != null and maniqui_area.has_signal("meta_completada"):
		maniqui_area.meta_completada.connect(_on_meta_completada)

	# Si el jugador ya había vestido el maniquí antes de morir, mantenerlo vestido y la puerta desbloqueada
	if EstadoPartida.tiene_meta_completada(scene_file_path):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(scene_file_path)
		if maniqui_area != null and maniqui_area.has_method("restaurar_como_completado"):
			maniqui_area.restaurar_como_completado(datos_meta.get("textura", null))
		if puerta_salida != null and puerta_salida.has_method("desbloquear"):
			puerta_salida.desbloquear()

	call_deferred("_ejecutar_entrada_desde_puerta")


## Transición fluida de llegada al Nivel 2 manteniendo la cámara cenital completa (0.95)
## para que el jugador vea de un vistazo todos los elementos procedurales y a la modista.
func _ejecutar_entrada_desde_puerta() -> void:
	if vestido == null or spawn_entrada == null:
		return

	var pos_final_camara := Vector2(640.0, 360.0)
	var pos_inicio_camara := Vector2(420.0, 360.0)
	var pos_umbral: Vector2 = puerta_entrada.global_position + Vector2(-42.0, 0.0) if puerta_entrada != null else spawn_entrada.global_position + Vector2(-90.0, 0.0)

	if vestido.has_method("iniciar_entrada_desde_puerta"):
		vestido.iniciar_entrada_desde_puerta()
	vestido.global_position = pos_umbral
	vestido.rotation = 0.0
	vestido.modulate.a = 0.0

	if puerta_entrada != null and puerta_entrada.has_method("preparar_abierta"):
		puerta_entrada.preparar_abierta()

	if camara != null:
		camara.global_position = pos_inicio_camara
		camara.zoom = Vector2(0.95, 0.95)

	var capa_telon := CanvasLayer.new()
	capa_telon.layer = 10
	var telon := ColorRect.new()
	telon.color = Color(0.145, 0.110, 0.094, 1.0)
	telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_telon.add_child(telon)
	add_child(capa_telon)

	var tw_telon: Tween = capa_telon.create_tween()
	tw_telon.tween_property(telon, "color:a", 0.0, 0.28)
	tw_telon.tween_callback(capa_telon.queue_free)

	var tw_entrada: Tween = create_tween()
	tw_entrada.set_parallel(true)
	tw_entrada.set_trans(Tween.TRANS_CUBIC)
	tw_entrada.set_ease(Tween.EASE_OUT)
	if camara != null:
		tw_entrada.tween_property(camara, "global_position", pos_final_camara, 0.78)
	tw_entrada.tween_property(vestido, "global_position", spawn_entrada.global_position, 0.76)
	tw_entrada.tween_property(vestido, "modulate:a", 1.0, 0.36)
	await tw_entrada.finished

	if not is_inside_tree():
		return

	if puerta_entrada != null and puerta_entrada.has_method("cerrar_puerta"):
		puerta_entrada.cerrar_puerta()

	if vestido.has_method("finalizar_entrada_desde_puerta"):
		vestido.finalizar_entrada_desde_puerta()

	# Si ya había vestido el maniquí (checkpoint), priorizar ese aviso; si no, mostrar aviso de respawn al 60%
	var ruta: String = scene_file_path
	if EstadoPartida.tiene_meta_completada(ruta) and hud != null and hud.has_method("restaurar_checkpoint_meta"):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(ruta)
		hud.restaurar_checkpoint_meta(int(datos_meta.get("integridad", vestido.integridad)))
	elif EstadoPartida.tiene_penalizacion(ruta) and hud != null and hud.has_method("mostrar_aviso_respawn_penalizado"):
		hud.mostrar_aviso_respawn_penalizado(vestido.integridad, EstadoPartida.obtener_intentos(ruta))


## Genera automáticamente el polígono navegable de la tienda recortando todos los muebles sólidos
func _configurar_navegacion_tienda() -> void:
	if region_navegacion == null:
		region_navegacion = NavigationRegion2D.new()
		region_navegacion.name = "NavigationRegion2D"
		add_child(region_navegacion)

	var nav_poly := NavigationPolygon.new()
	nav_poly.agent_radius = 20.0
	nav_poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_poly.parsed_collision_mask = 1
	nav_poly.source_geometry_mode = NavigationPolygon.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_poly.add_outline(PackedVector2Array([
		Vector2(36.0, 36.0),
		Vector2(1244.0, 36.0),
		Vector2(1244.0, 700.0),
		Vector2(36.0, 700.0)
	]))

	var datos_geometria := NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(nav_poly, datos_geometria, self)
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, datos_geometria)
	region_navegacion.navigation_polygon = nav_poly

	var visor := VisorNavMeshIA.new()
	visor.name = "VisorNavMeshIA"
	visor.configurar(region_navegacion)
	add_child(visor)
	if activar_generacion_procedural and spawn_entrada != null and maniqui_area != null and puerta_salida != null:
		visor.configurar_verificacion_pcg(
			spawn_entrada.global_position,
			maniqui_area.global_position,
			puerta_salida.global_position
		)


func _on_meta_completada(_integridad_final: int) -> void:
	if puerta_salida != null and puerta_salida.has_method("desbloquear"):
		puerta_salida.desbloquear()


func _on_salida_completada() -> void:
	if hud != null and hud.has_method("mostrar_victoria"):
		hud.mostrar_victoria()
	get_tree().paused = true
