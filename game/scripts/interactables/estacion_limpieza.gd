extends Area2D

## Estación de limpieza (cepillo / lavadora) que recupera integridad del vestido
@export var recuperacion: int = 20
@export var un_solo_uso: bool = true

var vestido: Node2D = null
var usado: bool = false

@onready var aviso: Label = $Label
@onready var sprite_estacion: Sprite2D = get_node_or_null("../Sprite2D")


func _ready() -> void:
	aviso.hide()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("limpiar") and not usado:
		vestido = body
		if vestido.integridad < 100:
			aviso.text = "Pulsa E para limpiar"
		else:
			aviso.text = "El vestido ya está limpio"
		aviso.show()


func _on_body_exited(body: Node2D) -> void:
	if body == vestido:
		vestido = null
		aviso.hide()


func _process(_delta: float) -> void:
	if vestido == null or usado:
		return

	if Input.is_action_just_pressed("interactuar"):
		if vestido.integridad < 100:
			vestido.limpiar(recuperacion)
			if un_solo_uso:
				usado = true
				aviso.hide()
				if sprite_estacion != null:
					sprite_estacion.modulate = Color(0.65, 0.65, 0.65, 0.85)
			else:
				aviso.text = "El vestido ya está limpio"
