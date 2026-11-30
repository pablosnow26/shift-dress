extends Node2D

## Preparado para puertas entre habitaciones (transición de cámara) o salida de tienda
signal puerta_abierta(destino_camara: Vector2)
signal nivel_completado()

@export var accion_interactuar: StringName = &"interactuar"
@export var es_fin_de_nivel: bool = false
@export var destino_camara: Marker2D = null

@onready var colision_puerta: CollisionShape2D = $CuerpoPuerta/CollisionShape2D
@onready var zona_interaccion: Area2D = $ZonaInteraccion
@onready var aviso_interactuar: Label = $AvisoInteractuar
@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

var vestido_cerca: Node2D = null
var esta_abierta: bool = false


func _ready() -> void:
	aviso_interactuar.visible = false
	zona_interaccion.body_entered.connect(_on_zona_body_entered)
	zona_interaccion.body_exited.connect(_on_zona_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if esta_abierta or vestido_cerca == null:
		return

	var pulsa_accion: bool = InputMap.has_action(accion_interactuar) and event.is_action_pressed(accion_interactuar)
	if pulsa_accion:
		abrir()


func abrir() -> void:
	if esta_abierta:
		return

	esta_abierta = true
	aviso_interactuar.visible = false
	colision_puerta.set_deferred("disabled", true)

	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("abrir"):
		sprite.play("abrir")

	if destino_camara != null:
		puerta_abierta.emit(destino_camara.global_position)

	if es_fin_de_nivel:
		nivel_completado.emit()


func _on_zona_body_entered(body: Node2D) -> void:
	if body.is_in_group("vestido") and not esta_abierta:
		vestido_cerca = body
		aviso_interactuar.visible = true


func _on_zona_body_exited(body: Node2D) -> void:
	if body == vestido_cerca:
		vestido_cerca = null
		aviso_interactuar.visible = false
