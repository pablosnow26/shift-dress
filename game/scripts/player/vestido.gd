class_name Vestido
extends CharacterBody2D

signal integridad_cambiada(nueva_integridad: int)
signal vestido_destrozado()

@export_group("Movimiento")
@export var velocidad_avance: float = 200.0
@export var velocidad_rotacion: float = 3.5

@export_group("Texturas por integridad")
@export var textura_100: Texture2D
@export var textura_80: Texture2D
@export var textura_60: Texture2D
@export var textura_40: Texture2D
@export var textura_20: Texture2D

@onready var punto_arriba: Marker2D = $PuntoArriba
@onready var punto_abajo: Marker2D = $PuntoAbajo
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

var pivote_actual: Marker2D = null
var sentido_giro: float = 1.0
var integridad: int = 100
var puede_moverse: bool = true


func _ready() -> void:
	add_to_group("vestido")
	actualizar_textura()
	integridad_cambiada.emit(integridad)


func _physics_process(delta: float) -> void:
	if not puede_moverse:
		velocity = Vector2.ZERO
		return

	var arriba: bool = Input.is_action_pressed("ui_up")
	var abajo: bool = Input.is_action_pressed("ui_down")
	var ambos_pulsados: bool = arriba and abajo
	var direccion: float = Input.get_axis("ui_left", "ui_right")

	if ambos_pulsados:
		pivote_actual = null
	elif arriba:
		pivote_actual = punto_arriba
		sentido_giro = -1.0
	elif abajo:
		pivote_actual = punto_abajo
		sentido_giro = 1.0
	else:
		pivote_actual = null

	if direccion != 0.0 and not ambos_pulsados:
		if pivote_actual != null:
			rotar_sobre_pivote(pivote_actual, velocidad_rotacion * sentido_giro * direccion * delta)
		else:
			velocity = transform.x * velocidad_avance * direccion
			move_and_slide()
	else:
		velocity = Vector2.ZERO


## Rota sobre el pivote activo comprobando colisiones para no atravesar paredes ni estanterías
func rotar_sobre_pivote(pivote: Marker2D, angulo: float) -> void:
	var pos_pivote: Vector2 = pivote.global_position
	var offset: Vector2 = global_position - pos_pivote
	var nueva_posicion: Vector2 = pos_pivote + offset.rotated(angulo)
	var nueva_rotacion: float = rotation + angulo

	var transform_destino: Transform2D = Transform2D(nueva_rotacion, nueva_posicion)
	if not test_move(transform_destino, Vector2.ZERO):
		global_position = nueva_posicion
		rotation = nueva_rotacion


func recibir_dano(cantidad: int) -> void:
	if cantidad <= 0 or integridad <= 0:
		return

	integridad = max(0, integridad - cantidad)
	actualizar_textura()
	integridad_cambiada.emit(integridad)

	if integridad == 0:
		puede_moverse = false
		vestido_destrozado.emit()
		get_tree().call_deferred("reload_current_scene")


func limpiar(cantidad: int) -> void:
	if cantidad <= 0:
		return

	integridad = min(100, integridad + cantidad)
	actualizar_textura()
	integridad_cambiada.emit(integridad)


func actualizar_textura() -> void:
	if sprite == null:
		return

	if integridad > 80:
		sprite.texture = textura_100
	elif integridad > 60:
		sprite.texture = textura_80
	elif integridad > 40:
		sprite.texture = textura_60
	elif integridad > 20:
		sprite.texture = textura_40
	else:
		sprite.texture = textura_20
