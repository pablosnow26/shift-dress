extends Area2D

## Easter egg del espejo dorado (esquina inferior izquierda).
## Preparado con señal para conectar en el futuro una mini cinemática de unos segundos.
signal secreto_espejo_activado(integridad_vestido: int)

@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")
@onready var sprite_espejo: Sprite2D = get_node_or_null("../Sprite2D")
@onready var particulas_espejo: GPUParticles2D = get_node_or_null("../ParticulasEspejo")

var vestido: Node2D = null
var en_animacion: bool = false
var descubierto: bool = false


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	if burbuja != null:
		burbuja.mostrar_siempre_tutorial = false
		burbuja.establecer_cerca(false)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("limpiar"):
		vestido = body
		if burbuja != null and not en_animacion:
			burbuja.establecer_cerca(true, "Mirarse" if not descubierto else "Posar otra vez")


func _on_body_exited(body: Node2D) -> void:
	if body == vestido:
		vestido = null
		if burbuja != null:
			burbuja.establecer_cerca(false)


func _process(_delta: float) -> void:
	if vestido == null or en_animacion:
		return

	if Input.is_action_just_pressed("interactuar"):
		_activar_secreto()


func _activar_secreto() -> void:
	en_animacion = true
	GestorSFX.reproducir("espejo", -3.0)
	var primera_vez: bool = not descubierto
	descubierto = true

	if burbuja != null:
		burbuja.establecer_cerca(false)

	if particulas_espejo != null:
		particulas_espejo.restart()

	# Pequeño destello/pulso sobre el espejo dorado
	if sprite_espejo != null:
		var tw_espejo: Tween = create_tween()
		tw_espejo.tween_property(sprite_espejo, "modulate", Color(1.25, 1.18, 0.95, 1.0), 0.18)
		tw_espejo.tween_property(sprite_espejo, "modulate", Color.WHITE, 0.45)

	# Pequeña pirueta presumida del vestido frente al espejo (sin mover su colisión)
	var visual: Node2D = vestido.get_node_or_null("VisualVestido")
	if visual != null:
		var rot_original: float = visual.rotation
		var tw_giro: Tween = create_tween()
		tw_giro.set_trans(Tween.TRANS_BACK)
		tw_giro.set_ease(Tween.EASE_OUT)
		tw_giro.tween_property(visual, "rotation", rot_original + TAU, 0.65)
		tw_giro.tween_callback(func() -> void: visual.rotation = rot_original)

	# Mensaje secreto adaptado al estado actual del vestido
	var integridad: int = vestido.integridad if "integridad" in vestido else 100
	var titulo: String = "✨ Secreto del Espejo" if primera_vez else "✨ Reflejo Mágico"
	var mensaje: String = ""
	if integridad >= 100:
		mensaje = "«Espejito, espejito...» ¡Impecable! Este vestido nació para la pasarela."
	elif integridad >= 60:
		mensaje = "«Un poco de barro no quita el glamour... pero un lavado le sentaría genial.»"
	else:
		mensaje = "«¡Uy! Mejor pasa por el carrito de limpieza antes de subir al maniquí.»"

	var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
	if hud != null:
		if hud.has_method("registrar_secreto_espejo"):
			hud.registrar_secreto_espejo()
		if hud.has_method("mostrar_aviso_flotante"):
			hud.mostrar_aviso_flotante(titulo, mensaje, Color(0.84, 0.61, 0.18, 1.0), 5.0)

	secreto_espejo_activado.emit(integridad)

	await get_tree().create_timer(0.8).timeout
	en_animacion = false
	if vestido != null and burbuja != null:
		burbuja.establecer_cerca(true, "Posar otra vez")
