extends CanvasLayer

@onready var vestido: Node2D = $"../Vestido"
@onready var barra_integridad: ProgressBar = $ProgressBar
@onready var panel_victoria: Panel = $Victoria
@onready var texto_puntuacion: Label = $Victoria/Puntuacion
@onready var boton_siguiente: Button = $Victoria/SiguienteNivel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel_victoria.hide()
	boton_siguiente.disabled = true

	if vestido != null:
		barra_integridad.value = vestido.integridad
		if vestido.has_signal("integridad_cambiada"):
			vestido.integridad_cambiada.connect(_on_integridad_cambiada)


func _unhandled_input(event: InputEvent) -> void:
	var pulsa_reiniciar: bool = InputMap.has_action(&"reiniciar") and event.is_action_pressed(&"reiniciar")
	if pulsa_reiniciar:
		_on_reiniciar_pressed()


func _on_integridad_cambiada(nueva_integridad: int) -> void:
	barra_integridad.value = nueva_integridad


func mostrar_victoria(integridad: int) -> void:
	texto_puntuacion.text = "Integridad final: " + str(integridad) + "%"
	panel_victoria.show()


func _on_reiniciar_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
