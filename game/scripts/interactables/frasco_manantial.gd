extends Area2D

## Frasco de Agua de Manantial Mineral (pickup exclusivo de la Zona 2: Cavernas de Tintes).
## Sustituye a las pastillas de jabón del centro comercial, recupera +20% y persiste al morir.

@export var recuperacion: int = 20
@export var activar_aviso_tutorial: bool = true
@export var id_persistencia: String = ""

@onready var sprite: Sprite2D = $Sprite2D
@onready var halo: Sprite2D = get_node_or_null("HaloManantial")
@onready var zona_aviso: Area2D = get_node_or_null("ZonaAvisoTutorial")
@onready var particulas: GPUParticles2D = get_node_or_null("ParticulasAgua")

var _recogido: bool = false
var _tiempo: float = 0.0
var _pos_base_sprite: Vector2 = Vector2.ZERO


func _ready() -> void:
	var ruta_nivel: String = _obtener_ruta_nivel()
	var id_efectivo: String = _obtener_id_persistencia()
	if EstadoPartida.es_jabon_consumido(ruta_nivel, id_efectivo):
		queue_free()
		return
	if sprite != null:
		_pos_base_sprite = sprite.position
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if zona_aviso != null and not zona_aviso.body_entered.is_connected(_on_zona_aviso_body_entered):
		zona_aviso.body_entered.connect(_on_zona_aviso_body_entered)
	_tiempo = randf() * TAU


func _obtener_ruta_nivel() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""


func _obtener_id_persistencia() -> String:
	return id_persistencia if id_persistencia != "" else name


func _process(delta: float) -> void:
	if _recogido:
		return
	_tiempo += delta
	if sprite != null:
		sprite.position = _pos_base_sprite + Vector2(0.0, sin(_tiempo * 3.2) * 3.4)
		sprite.rotation = sin(_tiempo * 2.1) * 0.09
	if halo != null:
		var pulso: float = 0.90 + 0.14 * sin(_tiempo * 3.0)
		halo.scale = Vector2(0.86 * pulso, 0.86 * pulso)


func _on_zona_aviso_body_entered(body: Node2D) -> void:
	if _recogido or not activar_aviso_tutorial:
		return
	if not body.has_method("limpiar"):
		return
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
	if hud != null and hud.has_method("mostrar_tutorial_manantial_una_vez"):
		hud.mostrar_tutorial_manantial_una_vez()


func _on_body_entered(body: Node2D) -> void:
	if _recogido or not body.has_method("limpiar"):
		return
	if "integridad" in body and body.integridad >= 100:
		return

	_recogido = true
	EstadoPartida.registrar_jabon_consumido(_obtener_ruta_nivel(), _obtener_id_persistencia())
	set_deferred("monitoring", false)
	if zona_aviso != null:
		zona_aviso.set_deferred("monitoring", false)

	body.limpiar(recuperacion)
	GestorSFX.reproducir("manantial", -2.5, randf_range(0.95, 1.08))

	# Las pócimas de manantial curan integridad, pero NO apagan las llamas de lava
	if "en_llamas" in body and body.en_llamas:
		var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			hud.mostrar_aviso_flotante(
				"💧 +%d%% integridad — ¡Sigues en llamas!" % recuperacion,
				"La pócima te recupera tela, pero necesitas meterte en el barreño de agua para apagar el fuego.",
				Color(0.94, 0.46, 0.14, 1.0),
				4.2
			)

	if particulas != null:
		particulas.restart()
	if halo != null:
		halo.hide()
	if sprite != null:
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(sprite, "scale", Vector2.ZERO, 0.22)
		tw.tween_property(sprite, "modulate:a", 0.0, 0.22)

	await get_tree().create_timer(0.65).timeout
	if is_inside_tree():
		queue_free()
