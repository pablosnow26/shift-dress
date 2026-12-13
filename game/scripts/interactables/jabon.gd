extends Area2D

## Pastilla de jabón artesanal boutique (aparece de forma procedural en niveles 2+).
## Muestra un breve aviso tutorial al acercarse por primera vez y limpia +20% al tocarla.
@export var recuperacion: int = 20
@export var activar_aviso_tutorial: bool = true
@export var id_persistencia: String = ""

@onready var visual: Node2D = $VisualJabon
@onready var halo: Sprite2D = get_node_or_null("HaloJabon")
@onready var burbuja_1: Node2D = get_node_or_null("VisualJabon/BurbujaFlotante1")
@onready var burbuja_2: Node2D = get_node_or_null("VisualJabon/BurbujaFlotante2")
@onready var zona_aviso: Area2D = get_node_or_null("ZonaAvisoTutorial")
@onready var particulas: GPUParticles2D = get_node_or_null("ParticulasEspuma")

var _recogido: bool = false
var _tiempo: float = 0.0


func _ready() -> void:
	var ruta_nivel: String = _obtener_ruta_nivel()
	var id_efectivo: String = _obtener_id_persistencia()
	if EstadoPartida.es_jabon_consumido(ruta_nivel, id_efectivo):
		queue_free()
		return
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
	if visual != null:
		visual.position.y = sin(_tiempo * 3.4) * 3.0
		visual.rotation = sin(_tiempo * 2.0) * 0.10
	if halo != null:
		var pulso: float = 0.92 + 0.1 * sin(_tiempo * 3.0)
		halo.scale = Vector2(0.82 * pulso, 0.82 * pulso)
	if burbuja_1 != null:
		burbuja_1.position.y = -13.0 + sin(_tiempo * 4.5) * 2.5
	if burbuja_2 != null:
		burbuja_2.position.y = -9.0 + cos(_tiempo * 4.0) * 2.2


func _on_zona_aviso_body_entered(body: Node2D) -> void:
	if _recogido or not activar_aviso_tutorial:
		return
	if not body.has_method("limpiar"):
		return
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD")
	if hud != null and hud.has_method("mostrar_tutorial_jabon_una_vez"):
		hud.mostrar_tutorial_jabon_una_vez()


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
	GestorSFX.reproducir("jabon", -3.0, randf_range(0.96, 1.08))

	if particulas != null:
		particulas.restart()
	if halo != null:
		halo.hide()
	if visual != null:
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(visual, "scale", Vector2.ZERO, 0.22)
		tw.tween_property(visual, "modulate:a", 0.0, 0.22)

	await get_tree().create_timer(0.65).timeout
	if is_inside_tree():
		queue_free()
