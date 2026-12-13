extends Area2D

## Al interactuar con el maniquí se guarda el checkpoint del objetivo en EstadoPartida,
## aparece el aviso de nivel completado SIN pausar y se desbloquea la puerta de salida.
## Si el jugador muere después (ej. por la modista), el maniquí se restaura ya vestido.
signal meta_completada(integridad_final: int)

var vestido: Node2D = null
var completado: bool = false
var _tiempo: float = 0.0

@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")
@onready var aviso_legacy: Label = get_node_or_null("Label")
@onready var vestido_puesto: Sprite2D = $"../VestidoPuesto"
@onready var halo_maniqui: Sprite2D = get_node_or_null("../HaloManiqui")
@onready var particulas_meta: GPUParticles2D = get_node_or_null("../ParticulasMeta")


func _ready() -> void:
	if aviso_legacy != null:
		aviso_legacy.hide()
	vestido_puesto.hide()
	if burbuja != null:
		burbuja.establecer_cerca(false)


## Restaura visual y lógicamente el maniquí ya completado tras un respawn con checkpoint
func restaurar_como_completado(textura_guardada: Texture2D = null) -> void:
	completado = true
	if textura_guardada != null:
		vestido_puesto.texture = textura_guardada
	vestido_puesto.show()
	vestido_puesto.modulate = Color(1.0, 0.98, 0.92, 0.92)
	if burbuja != null:
		burbuja.desactivar()
	if aviso_legacy != null:
		aviso_legacy.hide()
	if particulas_meta != null:
		particulas_meta.emitting = false
	if halo_maniqui != null:
		halo_maniqui.hide()


func _on_body_entered(body: Node2D) -> void:
	if completado:
		return
	if body.has_method("limpiar"):
		vestido = body
		if burbuja != null:
			burbuja.establecer_cerca(true, "Vestir maniquí")
		elif aviso_legacy != null:
			aviso_legacy.show()


func _on_body_exited(body: Node2D) -> void:
	if body == vestido:
		vestido = null
		if burbuja != null:
			burbuja.establecer_cerca(false)
		elif aviso_legacy != null:
			aviso_legacy.hide()


func _process(delta: float) -> void:
	if not completado and halo_maniqui != null:
		_tiempo += delta
		var pulso: float = 0.94 + 0.1 * sin(_tiempo * 3.0)
		halo_maniqui.scale = Vector2(0.95 * pulso, 1.35 * pulso)

	if completado or vestido == null:
		return

	if Input.is_action_just_pressed("interactuar"):
		completado = true

		var textura_actual: Texture2D = null
		if vestido.has_method("obtener_textura_actual"):
			textura_actual = vestido.obtener_textura_actual()
		else:
			var sprite_vestido: Sprite2D = vestido.get_node_or_null("VisualVestido/Sprite2D")
			if sprite_vestido != null:
				textura_actual = sprite_vestido.texture

		if textura_actual != null:
			vestido_puesto.texture = textura_actual
		vestido_puesto.show()
		vestido_puesto.modulate = Color(1.0, 0.98, 0.92, 0.92)
		if burbuja != null:
			burbuja.desactivar()
		if aviso_legacy != null:
			aviso_legacy.hide()
		if particulas_meta != null:
			particulas_meta.emitting = false
		if halo_maniqui != null:
			halo_maniqui.hide()

		var escala_final: Vector2 = vestido_puesto.scale
		vestido_puesto.scale = escala_final * 1.25
		var tw: Tween = create_tween()
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(vestido_puesto, "scale", escala_final, 0.35)

		var integridad_final: int = vestido.integridad if "integridad" in vestido else 100
		GestorSFX.reproducir("maniqui", -2.5)
		var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
		EstadoPartida.registrar_meta_completada(ruta_nivel, integridad_final, textura_actual)

		var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
		if hud != null and hud.has_method("anunciar_meta_completada"):
			hud.anunciar_meta_completada(integridad_final)

		meta_completada.emit(integridad_final)
