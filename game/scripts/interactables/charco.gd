extends Area2D

## Script único y reutilizable para todos los charcos del juego
@export var dano: int = 20
## Tiempo mínimo (segundos) antes de poder volver a dañar si el vestido roza el borde repetidamente
@export var cooldown_segundos: float = 0.8

var _ultimo_golpe_ms: int = -10000


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("recibir_dano"):
		return

	var ahora_ms: int = Time.get_ticks_msec()
	if ahora_ms - _ultimo_golpe_ms < int(cooldown_segundos * 1000.0):
		return

	_ultimo_golpe_ms = ahora_ms
	body.recibir_dano(dano)
