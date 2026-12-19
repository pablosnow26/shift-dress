extends Area2D

## Script único y reutilizable para todos los charcos del juego
@export var dano: int = 20
## Tiempo mínimo (segundos) antes de poder volver a dañar si el vestido roza el borde repetidamente
@export var cooldown_segundos: float = 0.8
## Si es true, al acercarse por primera vez en el nivel muestra el aviso tutorial en el HUD
@export var activar_aviso_tutorial: bool = true

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var zona_aviso: Area2D = get_node_or_null("ZonaAvisoTutorial")

var _ultimo_golpe_ms: int = -10000
var _tween_chapoteo: Tween = null


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if zona_aviso != null and not zona_aviso.body_entered.is_connected(_on_zona_aviso_body_entered):
		zona_aviso.body_entered.connect(_on_zona_aviso_body_entered)


func _on_zona_aviso_body_entered(body: Node2D) -> void:
	if not activar_aviso_tutorial:
		return
	if not body.has_method("recibir_dano"):
		return

	var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
	if hud != null and hud.has_method("mostrar_tutorial_charco_una_vez"):
		hud.mostrar_tutorial_charco_una_vez()


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("recibir_dano"):
		return

	var ahora_ms: int = Time.get_ticks_msec()
	if ahora_ms - _ultimo_golpe_ms < int(cooldown_segundos * 1000.0):
		return

	_ultimo_golpe_ms = ahora_ms
	body.recibir_dano(dano)
	GestorSFX.reproducir("charco", -3.0, randf_range(0.92, 1.08))
	_animar_chapoteo()
	for enemigo in get_tree().get_nodes_in_group("enemigos"):
		if enemigo.has_method("alertar_por_evento"):
			enemigo.alertar_por_evento(global_position, 340.0)


## Pequeño efecto elástico sobre el charco al pisarlo
func _animar_chapoteo() -> void:
	if sprite == null:
		return
	if _tween_chapoteo != null and _tween_chapoteo.is_running():
		_tween_chapoteo.kill()
	sprite.scale = Vector2(1.12, 0.88)
	_tween_chapoteo = create_tween()
	_tween_chapoteo.set_trans(Tween.TRANS_ELASTIC)
	_tween_chapoteo.set_ease(Tween.EASE_OUT)
	_tween_chapoteo.tween_property(sprite, "scale", Vector2.ONE, 0.35)
