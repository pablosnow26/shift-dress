extends Sprite2D

## Animación suave de levitación para los cristales elementales del Nivel 4.

var tiempo: float = 0.0
var posicion_inicial: Vector2 = Vector2.ZERO


func _ready() -> void:
	posicion_inicial = position
	tiempo = randf() * TAU


func _process(delta: float) -> void:
	tiempo += delta
	position.y = posicion_inicial.y + sin(tiempo * 2.5) * 5.0
	rotation = sin(tiempo * 1.8) * 0.04
