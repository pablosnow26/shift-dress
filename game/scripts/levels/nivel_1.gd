extends Node2D

@onready var vestido: Node2D = $Vestido
@onready var spawn: Marker2D = $Probador/Spawn
@onready var camara: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUD
@onready var maniqui_area: Area2D = get_node_or_null("Maniqui/Area2D")
@onready var puerta_salida: Node2D = get_node_or_null("PuertaSalida")
@onready var destino_salida_camara: Marker2D = get_node_or_null("DestinoSalidaCamara")


func _ready() -> void:
	vestido.global_position = spawn.global_position

	# Cámara cenital completa para ver toda la boutique de un vistazo
	if camara != null:
		camara.global_position = Vector2(640.0, 360.0)
		camara.zoom = Vector2(0.95, 0.95)

	if puerta_salida != null:
		if destino_salida_camara != null:
			puerta_salida.destino_camara = destino_salida_camara
		if camara != null and camara.has_method("mover_a_habitacion"):
			puerta_salida.puerta_abierta.connect(camara.mover_a_habitacion)
		puerta_salida.salida_completada.connect(_on_salida_completada)

	if maniqui_area != null and maniqui_area.has_signal("meta_completada"):
		maniqui_area.meta_completada.connect(_on_meta_completada)

	if EstadoPartida.tiene_meta_completada(scene_file_path):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(scene_file_path)
		if maniqui_area != null and maniqui_area.has_method("restaurar_como_completado"):
			maniqui_area.restaurar_como_completado(datos_meta.get("textura", null))
		if puerta_salida != null and puerta_salida.has_method("desbloquear"):
			puerta_salida.desbloquear()

	call_deferred("_verificar_estado_respawn")


func _verificar_estado_respawn() -> void:
	var ruta: String = scene_file_path
	if EstadoPartida.tiene_meta_completada(ruta) and hud != null:
		if hud.has_method("mostrar_barra_integridad"):
			hud.mostrar_barra_integridad()
		if hud.has_method("restaurar_checkpoint_meta"):
			var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(ruta)
			hud.restaurar_checkpoint_meta(int(datos_meta.get("integridad", vestido.integridad)))
	elif EstadoPartida.tiene_penalizacion(ruta) and hud != null:
		if hud.has_method("mostrar_barra_integridad"):
			hud.mostrar_barra_integridad()
		if hud.has_method("mostrar_aviso_respawn_penalizado"):
			hud.mostrar_aviso_respawn_penalizado(vestido.integridad, EstadoPartida.obtener_intentos(ruta))


func _on_meta_completada(_integridad_final: int) -> void:
	if puerta_salida != null and puerta_salida.has_method("desbloquear"):
		puerta_salida.desbloquear()


func _on_salida_completada() -> void:
	if hud != null and hud.has_method("mostrar_victoria"):
		hud.mostrar_victoria()
	get_tree().paused = true
