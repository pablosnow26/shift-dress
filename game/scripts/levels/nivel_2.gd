extends Node2D

@onready var vestido: Node2D = $Vestido
@onready var spawn: Marker2D = $Probador/Spawn
@onready var camara: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUD
@onready var maniqui_area: Area2D = get_node_or_null("Maniqui/Area2D")
@onready var puerta_salida: Node2D = get_node_or_null("PuertaSalida")
@onready var destino_salida_camara: Marker2D = get_node_or_null("DestinoSalidaCamara")
@onready var region_navegacion: NavigationRegion2D = get_node_or_null("NavigationRegion2D")
@onready var enemigo: EnemigoTijeras = get_node_or_null("EnemigoTijeras")
@onready var punto_a: Marker2D = get_node_or_null("PuntoA")
@onready var punto_b: Marker2D = get_node_or_null("PuntoB")


func _ready() -> void:
	vestido.global_position = spawn.global_position

	_configurar_navegacion_tienda()

	if enemigo != null:
		if punto_a != null:
			enemigo.punto_a = punto_a
		if punto_b != null:
			enemigo.punto_b = punto_b

	if puerta_salida != null:
		if destino_salida_camara != null:
			puerta_salida.destino_camara = destino_salida_camara
		if camara != null and camara.has_method("mover_a_habitacion"):
			puerta_salida.puerta_abierta.connect(camara.mover_a_habitacion)
		puerta_salida.salida_completada.connect(_on_salida_completada)

	if maniqui_area != null and maniqui_area.has_signal("meta_completada"):
		maniqui_area.meta_completada.connect(_on_meta_completada)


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


func _on_meta_completada(_integridad_final: int) -> void:
	if puerta_salida != null and puerta_salida.has_method("desbloquear"):
		puerta_salida.desbloquear()


func _on_salida_completada() -> void:
	if hud != null and hud.has_method("mostrar_victoria"):
		hud.mostrar_victoria()
	get_tree().paused = true
