extends Area2D

## Easter Egg del Nivel 5 (Backstage): El Tocador Estrella de Camerino.
## Al interactuar con [E], ilumina los focos de Hollywood, el vestido posa con una pirueta
## y registra el secreto (+250 pts en la Etiqueta de Alta Costura) más +10% de retoque si estaba tocado.

signal secreto_camerino_activado(integridad_vestido: int)

@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")
@onready var sprite_tocador: Sprite2D = get_node_or_null("../Sprite2D")
@onready var particulas_estrellas: GPUParticles2D = get_node_or_null("../ParticulasEstrellas")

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
	if body.is_in_group("vestido") or body.has_method("limpiar"):
		vestido = body
		if burbuja != null and not en_animacion:
			burbuja.establecer_cerca(true, "Retocarse" if not descubierto else "Posar en focos")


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
	GestorSFX.reproducir("espejo", -2.5, 1.08)
	var primera_vez: bool = not descubierto
	descubierto = true

	if burbuja != null:
		burbuja.establecer_cerca(false)
	if particulas_estrellas != null:
		particulas_estrellas.restart()

	if sprite_tocador != null:
		var tw_t: Tween = create_tween()
		tw_t.tween_property(sprite_tocador, "modulate", Color(1.30, 1.20, 0.96, 1.0), 0.20)
		tw_t.tween_property(sprite_tocador, "modulate", Color.WHITE, 0.50)

	if vestido != null:
		var visual: Node2D = vestido.get_node_or_null("VisualVestido")
		if visual != null:
			var rot_orig: float = visual.rotation
			var tw_g: Tween = create_tween()
			tw_g.set_trans(Tween.TRANS_BACK)
			tw_g.set_ease(Tween.EASE_OUT)
			tw_g.tween_property(visual, "rotation", rot_orig + TAU, 0.65)
			tw_g.tween_callback(func() -> void: visual.rotation = rot_orig)

		if primera_vez and "integridad" in vestido and int(vestido.integridad) < 100 and vestido.has_method("limpiar"):
			vestido.limpiar(10)

	var integridad: int = vestido.integridad if (vestido != null and "integridad" in vestido) else 100
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
	if hud != null:
		if primera_vez and hud.has_method("registrar_secreto"):
			hud.registrar_secreto("Camerino Estrella del Backstage")
		if hud.has_method("mostrar_aviso_flotante"):
			var msg: String = "Las bombillas del camerino realzan el vestido (+10% retoque y +250 pts)." if primera_vez else "¡Listo para deslumbrar bajo los focos de la Gran Gala!"
			hud.mostrar_aviso_flotante(
				"✦ Secreto del Backstage · Camerino Estrella" if primera_vez else "✦ Pose de Camerino",
				msg,
				Color(0.92, 0.70, 0.24, 1.0),
				4.8
			)

	secreto_camerino_activado.emit(integridad)

	await get_tree().create_timer(0.85).timeout
	en_animacion = false
	if vestido != null and burbuja != null:
		burbuja.establecer_cerca(true, "Posar en focos")
