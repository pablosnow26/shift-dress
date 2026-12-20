extends Node2D

## Puerta de salida boutique:
## - Empieza bloqueada hasta que el jugador viste el maniquí.
## - Al desbloquearse, brilla con halo verde-dorado, partículas y bocadillo [E] Salir.
## - Al interactuar con [E], se abre, el vestido cruza el umbral y la cámara se desplaza suavemente.
signal puerta_abierta(destino_camara: Vector2)
signal salida_completada()

@export var accion_interactuar: StringName = &"interactuar"
@export var empieza_bloqueada: bool = true
@export var destino_camara: Marker2D = null
@export var es_fin_de_nivel: bool = true
@export var direccion_salida: Vector2 = Vector2.RIGHT
@export var texto_salir: String = "Salir de la tienda"
@export var color_luz_desbloqueada: Color = Color(1.0, 0.95, 0.72, 0.16)
@export var color_luz_abierta: Color = Color(1.0, 0.96, 0.78, 0.38)
@export var apertura_deslizante: bool = false

@onready var hoja_puerta: Node2D = $HojaPuerta
@onready var hoja_puerta_2: Node2D = get_node_or_null("HojaPuerta2")
@onready var halo_puerta: Sprite2D = get_node_or_null("HaloPuerta")
@onready var luz_exterior: Polygon2D = get_node_or_null("LuzExterior")
@onready var luz_estado: Polygon2D = get_node_or_null("LuzEstado")
@onready var particulas_salida: GPUParticles2D = get_node_or_null("ParticulasSalida")
@onready var colision_puerta: CollisionShape2D = $CuerpoPuerta/CollisionShape2D
@onready var zona_interaccion: Area2D = $ZonaInteraccion
@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")

var desbloqueada: bool = false
var esta_abierta: bool = false
var vestido_cerca: Node2D = null
var _tiempo: float = 0.0


func _ready() -> void:
	if not zona_interaccion.body_entered.is_connected(_on_zona_body_entered):
		zona_interaccion.body_entered.connect(_on_zona_body_entered)
	if not zona_interaccion.body_exited.is_connected(_on_zona_body_exited):
		zona_interaccion.body_exited.connect(_on_zona_body_exited)

	desbloqueada = not empieza_bloqueada
	_ajustar_orientacion_burbuja()
	_actualizar_estado_bloqueo(false)


## Mantiene la etiqueta [E] horizontal aunque la puerta se coloque rotada en la pared inferior
func configurar_en_pared(pos_pared: Vector2, rotacion_rad: float, dir_salida: Vector2, pos_camara_destino: Vector2) -> void:
	global_position = pos_pared
	rotation = rotacion_rad
	direccion_salida = dir_salida.normalized()
	if destino_camara != null:
		destino_camara.global_position = pos_camara_destino
	_ajustar_orientacion_burbuja()


func _ajustar_orientacion_burbuja() -> void:
	if burbuja == null:
		return
	burbuja.rotation = -rotation
	if direccion_salida.y > 0.5:
		# Puerta en pared inferior: etiqueta un poco más arriba hacia el interior de la tienda
		burbuja.position = Vector2(-58.0, 0.0)
	else:
		burbuja.position = Vector2(-50.0, -58.0)
	if "_pos_base" in burbuja:
		burbuja._pos_base = burbuja.position


func desbloquear() -> void:
	if desbloqueada:
		return
	desbloqueada = true
	GestorSFX.reproducir("puerta_desbloqueada", -3.5)
	_actualizar_estado_bloqueo(true)


func _actualizar_estado_bloqueo(con_animacion: bool) -> void:
	if desbloqueada:
		hoja_puerta.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if hoja_puerta_2 != null:
			hoja_puerta_2.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if halo_puerta != null:
			halo_puerta.show()
		if luz_exterior != null:
			luz_exterior.show()
			luz_exterior.color = color_luz_desbloqueada
		if luz_estado != null:
			luz_estado.color = Color(0.28, 0.85, 0.48, 1.0)
		if particulas_salida != null:
			particulas_salida.emitting = true
		if burbuja != null:
			burbuja.mostrar_siempre_tutorial = true
			burbuja.texto_lejos = "Salida"
			burbuja.establecer_cerca(vestido_cerca != null, texto_salir)
		if con_animacion:
			var tw: Tween = create_tween()
			tw.set_trans(Tween.TRANS_BACK)
			tw.set_ease(Tween.EASE_OUT)
			tw.tween_property(hoja_puerta, "scale", Vector2(1.16, 1.08), 0.18)
			tw.tween_property(hoja_puerta, "scale", Vector2.ONE, 0.25)
	else:
		hoja_puerta.modulate = Color(0.72, 0.66, 0.68, 0.95)
		if hoja_puerta_2 != null:
			hoja_puerta_2.modulate = Color(0.72, 0.66, 0.68, 0.95)
		if halo_puerta != null:
			halo_puerta.hide()
		if luz_exterior != null:
			luz_exterior.hide()
		if luz_estado != null:
			luz_estado.color = Color(0.82, 0.28, 0.28, 1.0)
		if particulas_salida != null:
			particulas_salida.emitting = false
		if burbuja != null:
			burbuja.mostrar_siempre_tutorial = false
			burbuja.establecer_cerca(false)


func _process(delta: float) -> void:
	if desbloqueada and not esta_abierta and halo_puerta != null:
		_tiempo += delta
		var pulso: float = 0.94 + 0.1 * sin(_tiempo * 3.4)
		halo_puerta.scale = Vector2(0.85 * pulso, 1.35 * pulso)


func _unhandled_input(event: InputEvent) -> void:
	if esta_abierta or vestido_cerca == null:
		return

	var pulsa_accion: bool = InputMap.has_action(accion_interactuar) and event.is_action_pressed(accion_interactuar)
	if not pulsa_accion:
		return

	if desbloqueada:
		abrir_y_salir(vestido_cerca)
	else:
		var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			hud.mostrar_aviso_flotante(
				"Puerta cerrada",
				"Primero coloca el vestido en el maniquí para abrir la salida de la tienda.",
				Color(0.68, 0.48, 0.58, 1.0),
				3.5
			)


func abrir_y_salir(vestido: Node2D) -> void:
	if esta_abierta:
		return

	esta_abierta = true
	GestorSFX.reproducir("puerta_abrir", -3.0)
	colision_puerta.set_deferred("disabled", true)
	if burbuja != null:
		burbuja.desactivar()
	if particulas_salida != null:
		particulas_salida.emitting = false

	# 1. Animación de apertura: abatible (boutique) o doble compuerta deslizante (cavernas cenital)
	var tw_puerta: Tween = create_tween()
	tw_puerta.set_parallel(true)
	tw_puerta.set_trans(Tween.TRANS_BACK)
	tw_puerta.set_ease(Tween.EASE_OUT)
	if apertura_deslizante:
		tw_puerta.tween_property(hoja_puerta, "position:y", hoja_puerta.position.y - 44.0, 0.42)
		if hoja_puerta_2 != null:
			tw_puerta.tween_property(hoja_puerta_2, "position:y", hoja_puerta_2.position.y + 44.0, 0.42)
	else:
		tw_puerta.tween_property(hoja_puerta, "rotation", -1.25, 0.35)
	if luz_exterior != null:
		tw_puerta.tween_property(luz_exterior, "color", color_luz_abierta, 0.35)

	# 2. Desplazar la cámara hacia la siguiente zona/habitación
	if destino_camara != null:
		puerta_abierta.emit(destino_camara.global_position)

	# 3. Hacer que el vestido cruce suavemente el umbral en la dirección de la puerta (derecha o abajo)
	if vestido != null:
		if "puede_moverse" in vestido:
			vestido.puede_moverse = false
		if vestido.has_method("apagar_fuego"):
			vestido.apagar_fuego()
		vestido.set_meta("invulnerable", true)
		var dir_norm: Vector2 = direccion_salida.normalized() if direccion_salida.length_squared() > 0.01 else Vector2.RIGHT
		var tw_vestido: Tween = create_tween()
		tw_vestido.set_parallel(true)
		tw_vestido.set_trans(Tween.TRANS_CUBIC)
		tw_vestido.set_ease(Tween.EASE_IN_OUT)
		tw_vestido.tween_property(vestido, "global_position", global_position + dir_norm * 85.0, 0.72)
		tw_vestido.tween_property(vestido, "modulate:a", 0.0, 0.65)
		await tw_vestido.finished
	else:
		await get_tree().create_timer(0.7).timeout

	if es_fin_de_nivel:
		salida_completada.emit()


func _on_zona_body_entered(body: Node2D) -> void:
	if esta_abierta or not body.is_in_group("vestido"):
		return
	vestido_cerca = body
	if burbuja != null:
		if desbloqueada:
			burbuja.establecer_cerca(true, texto_salir)
		else:
			burbuja.establecer_cerca(true, "Bloqueada (viste el maniquí)")


func _on_zona_body_exited(body: Node2D) -> void:
	if body == vestido_cerca:
		vestido_cerca = null
		if burbuja != null and not esta_abierta:
			burbuja.establecer_cerca(false)
