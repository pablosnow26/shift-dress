extends Area2D

var vestido: Node2D = null
var completado: bool = false

@onready var aviso: Label = $Label
@onready var vestido_puesto: Sprite2D = $"../VestidoPuesto"


func _ready() -> void:
	aviso.hide()
	vestido_puesto.hide()


func _on_body_entered(body: Node2D) -> void:
	if completado:
		return
	if body.has_method("limpiar"):
		vestido = body
		aviso.show()


func _on_body_exited(body: Node2D) -> void:
	if body == vestido:
		vestido = null
		aviso.hide()


func _process(_delta: float) -> void:
	if completado or vestido == null:
		return

	if Input.is_action_just_pressed("interactuar"):
		completado = true
		var sprite_vestido: Sprite2D = vestido.get_node_or_null("Sprite2D")
		if sprite_vestido != null:
			vestido_puesto.texture = sprite_vestido.texture
		vestido_puesto.show()
		vestido.hide()
		aviso.hide()

		var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
		if hud != null and hud.has_method("mostrar_victoria"):
			hud.mostrar_victoria(vestido.integridad)
		get_tree().paused = true
