extends Area2D

## Charco de lava burbujeante para el Nivel 3:
## Al pisarlo, el vestido recibe un daño inicial (-10%) y SE PRENDE FUEGO, perdiendo integridad
## progresivamente hasta sumergirse en el barreño de agua. Las pócimas curan vida pero NO apagan el fuego.

@export var dano_inicial: int = 10
@export var tiempo_cooldown: float = 1.15
@export var intervalo_burbuja: float = 7.5

@onready var charco_sprite: Sprite2D = get_node_or_null("Charco")
@onready var bola: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

var _en_cooldown: bool = false


func _ready() -> void:
	if charco_sprite != null:
		charco_sprite.show()
	if bola != null:
		bola.stop()
		bola.hide()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	_iniciar_ciclo_burbujas()


func _iniciar_ciclo_burbujas() -> void:
	if bola == null:
		return
	await get_tree().create_timer(randf_range(1.0, intervalo_burbuja), false).timeout
	while is_inside_tree():
		if not is_instance_valid(bola):
			break
		bola.frame = 0
		bola.show()
		bola.play("bola")
		await bola.animation_finished
		if not is_inside_tree() or not is_instance_valid(bola):
			break
		bola.hide()
		bola.stop()
		await get_tree().create_timer(intervalo_burbuja, false).timeout


func _on_body_entered(body: Node2D) -> void:
	if _en_cooldown or not body.has_method("recibir_dano"):
		return
	_en_cooldown = true

	if body.has_method("aplicar_quemadura"):
		GestorSFX.reproducir("lava", -3.5)
		body.aplicar_quemadura(dano_inicial)
	else:
		GestorSFX.reproducir("fuego", -2.5)
		body.recibir_dano(dano_inicial)

	# Aviso tutorial en el HUD la primera vez que pisas lava
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
	if hud != null and hud.has_method("mostrar_tutorial_lava_una_vez"):
		hud.mostrar_tutorial_lava_una_vez()

	# Alertar por sonido/ruido a los enemigos cercanos (percepción acústica IA)
	for enemigo in get_tree().get_nodes_in_group("enemigos"):
		if enemigo.has_method("alertar_por_evento"):
			enemigo.alertar_por_evento(global_position, 360.0)

	await get_tree().create_timer(tiempo_cooldown).timeout
	_en_cooldown = false
