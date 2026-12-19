extends Area2D
class_name CintaTransportadora

## Cinta transportadora de backstage que desplaza suavemente al vestido sin modificar vestido.gd.

@export var direccion: Vector2 = Vector2.RIGHT
@export var velocidad_empuje: float = 115.0
@export var ancho_visual: float = 256.0
@export var alto_visual: float = 48.0
@export var activa: bool = true

var _fase_chevrons: float = 0.0
var _vestido_dentro: CharacterBody2D = null

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var colision: CollisionShape2D = get_node_or_null("CollisionShape2D")


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if colision and colision.shape is RectangleShape2D:
		var rect := colision.shape as RectangleShape2D
		rect.size = Vector2(maxf(32.0, ancho_visual - 8.0), maxf(24.0, alto_visual - 8.0))

	if sprite and sprite.texture:
		sprite.show_behind_parent = true
		var tex_size := sprite.texture.get_size()
		if tex_size.x > 0.0 and tex_size.y > 0.0:
			sprite.scale = Vector2(ancho_visual / tex_size.x, alto_visual / tex_size.y)

	queue_redraw()


func _physics_process(delta: float) -> void:
	if activa:
		_fase_chevrons = fmod(_fase_chevrons + delta * (velocidad_empuje * 0.55), 32.0)
		queue_redraw()

	if not activa or _vestido_dentro == null or not is_instance_valid(_vestido_dentro):
		return

	if bool(_vestido_dentro.get("_en_derrota")) or bool(_vestido_dentro.get("_en_probador")):
		return
	if _vestido_dentro.get("puede_moverse") == false:
		return

	var dir := _obtener_direccion_normalizada()
	var paso := dir * velocidad_empuje * delta
	_desplazar_vestido_seguro(_vestido_dentro, paso)


func _draw() -> void:
	var dir := _obtener_direccion_normalizada()
	var angulo := dir.angle()
	var half_w := ancho_visual * 0.5 - 18.0
	var espaciado := 32.0
	var color_chevron := Color(0.98, 0.85, 0.45, 0.72) if activa else Color(0.55, 0.52, 0.50, 0.35)

	draw_set_transform(Vector2.ZERO, angulo, Vector2.ONE)
	var x_ini := -half_w + _fase_chevrons
	while x_ini <= half_w:
		var p1 := Vector2(x_ini - 6.0, -9.0)
		var p2 := Vector2(x_ini + 5.0, 0.0)
		var p3 := Vector2(x_ini - 6.0, 9.0)
		draw_polyline(PackedVector2Array([p1, p2, p3]), color_chevron, 2.5, true)
		x_ini += espaciado
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _obtener_direccion_normalizada() -> Vector2:
	if direccion.length_squared() < 0.001:
		return Vector2.RIGHT
	return direccion.normalized()


func _desplazar_vestido_seguro(cuerpo: CharacterBody2D, paso: Vector2) -> void:
	if not cuerpo.test_move(cuerpo.global_transform, paso):
		cuerpo.global_position += paso
		return
	var paso_x := Vector2(paso.x, 0.0)
	if absf(paso_x.x) > 0.001 and not cuerpo.test_move(cuerpo.global_transform, paso_x):
		cuerpo.global_position += paso_x
	var paso_y := Vector2(0.0, paso.y)
	if absf(paso_y.y) > 0.001 and not cuerpo.test_move(cuerpo.global_transform, paso_y):
		cuerpo.global_position += paso_y


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.is_in_group("vestido"):
		_vestido_dentro = body as CharacterBody2D


func _on_body_exited(body: Node2D) -> void:
	if body == _vestido_dentro:
		_vestido_dentro = null
