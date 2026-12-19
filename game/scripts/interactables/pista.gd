extends Area2D

## Pergamino con pista del acertijo de cristales en el Nivel 4.

@export_multiline var acertijo: String = ""

@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")

var cerca: bool = false


func _physics_process(_delta: float) -> void:
	cerca = false
	for cuerpo in get_overlapping_bodies():
		if cuerpo.is_in_group("vestido") or cuerpo.name == "Vestido":
			cerca = true
			break
	if burbuja != null:
		burbuja.establecer_cerca(cerca, "Leer pista")


func _unhandled_input(event: InputEvent) -> void:
	if not cerca:
		return
	var pulsa_e: bool = (InputMap.has_action(&"interactuar") and event.is_action_pressed(&"interactuar")) or (
		event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E
	)
	if pulsa_e:
		var pergamino: Node = get_tree().current_scene.get_node_or_null("PergaminoUI") if get_tree().current_scene != null else null
		if pergamino != null and pergamino.has_method("abrir"):
			GestorSFX.reproducir("boton", -5.0, 1.08)
			pergamino.abrir(acertijo)
			get_viewport().set_input_as_handled()
