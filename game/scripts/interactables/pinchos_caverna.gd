extends Area2D

## Obstáculo de pinchos/estalagmitas de la Zona 2 (Cavernas de Tintes).
## Usa variantes 0..7 del spritesheet pinchos_caverna_32.png (4x2 tiles de 32x32).
## Las variantes 2 y 5 incluyen cristales amatista y emiten un halo violeta sutil.

const TEX_PINCHOS: Texture2D = preload("res://assets/textures/nivel_3_caverna/pinchos_caverna_32.png")

@export_range(0, 7) var variante: int = 2
@export var dano: int = 20
@export var tiempo_cooldown: float = 0.9
@export var empuje_rebote: float = 16.0
@export var escala_visual: Vector2 = Vector2(1.85, 1.85)

@onready var sprite: Sprite2D = $Sprite2D
@onready var halo_cristal: Sprite2D = get_node_or_null("HaloCristal")

var _en_cooldown: bool = false
var _tiempo: float = 0.0
var _tiene_cristal: bool = false


func _ready() -> void:
	_aplicar_variante_visual()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_crear_zona_aviso_tutorial()


func _process(delta: float) -> void:
	if _tiene_cristal and halo_cristal != null:
		_tiempo += delta
		var pulso: float = 0.88 + 0.14 * (0.5 + 0.5 * sin(_tiempo * 3.2 + position.x * 0.02))
		halo_cristal.scale = Vector2(pulso, pulso)


func _aplicar_variante_visual() -> void:
	if sprite == null:
		return
	var v: int = clampi(variante, 0, 7)
	var col: int = v % 4
	var fila: int = v / 4
	var atlas := AtlasTexture.new()
	atlas.atlas = TEX_PINCHOS
	atlas.region = Rect2(col * 32, fila * 32, 32, 32)
	sprite.texture = atlas
	sprite.scale = escala_visual

	_tiene_cristal = (v == 2 or v == 5)
	if halo_cristal != null:
		halo_cristal.visible = _tiene_cristal


func _crear_zona_aviso_tutorial() -> void:
	var zona := Area2D.new()
	zona.name = "ZonaAvisoPincho"
	zona.monitoring = true
	zona.monitorable = false
	var shape := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 108.0
	shape.shape = circ
	zona.add_child(shape)
	zona.body_entered.connect(_on_zona_aviso_entered)
	add_child(zona)


func _on_zona_aviso_entered(body: Node2D) -> void:
	if not body.has_method("recibir_dano"):
		return
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
	if hud != null and hud.has_method("mostrar_tutorial_pincho_una_vez"):
		hud.mostrar_tutorial_pincho_una_vez()


func _on_body_entered(body: Node2D) -> void:
	if _en_cooldown:
		return
	if not body.has_method("recibir_dano"):
		return

	_en_cooldown = true
	GestorSFX.reproducir("pincho", -2.5, randf_range(0.92, 1.10))
	body.recibir_dano(dano)
	for enemigo in get_tree().get_nodes_in_group("enemigos"):
		if enemigo.has_method("alertar_por_evento"):
			enemigo.alertar_por_evento(global_position, 340.0)

	# Pequeño retroceso seguro para que el pincho se sienta afilado sin atravesar paredes
	if body is CharacterBody2D and empuje_rebote > 0.0:
		var dir: Vector2 = (body.global_position - global_position)
		if dir.length_squared() < 1.0:
			dir = Vector2.LEFT
		var desplazamiento: Vector2 = dir.normalized() * empuje_rebote
		var cb := body as CharacterBody2D
		if not cb.test_move(cb.global_transform, desplazamiento):
			cb.global_position += desplazamiento

	# Sacudida breve del pincho al chocar
	if sprite != null:
		var esc_base: Vector2 = escala_visual
		var tw: Tween = create_tween()
		tw.tween_property(sprite, "scale", esc_base * Vector2(1.16, 0.84), 0.07)
		tw.tween_property(sprite, "scale", esc_base, 0.14)

	await get_tree().create_timer(tiempo_cooldown).timeout
	_en_cooldown = false
