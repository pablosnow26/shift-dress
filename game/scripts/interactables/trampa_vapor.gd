extends Area2D

## Rejilla de vapor rítmica de tintorería (Nivel 5):
## Alterna entre Reposo -> Aviso (parpadeo cálido) -> Activa (chorro de vapor que daña y empuja).

enum Fase {
	REPOSO,
	AVISO,
	ACTIVA
}

@export var dano: int = 15
@export var duracion_reposo: float = 2.2
@export var duracion_aviso: float = 0.95
@export var duracion_activa: float = 1.35
@export var desfase_inicial: float = 0.0
@export var cooldown_golpe: float = 1.05

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var particulas_vapor: GPUParticles2D = get_node_or_null("ParticulasVapor")
@onready var halo_aviso: Sprite2D = get_node_or_null("HaloAviso")

var _fase: Fase = Fase.REPOSO
var _timer: float = 0.0
var _ultimo_golpe_ms: int = -10000
var _tiempo_anim: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	_timer = duracion_reposo - fmod(maxf(0.0, desfase_inicial), duracion_reposo)
	_aplicar_visual_fase()


func _process(delta: float) -> void:
	_tiempo_anim += delta
	_timer -= delta

	if _timer <= 0.0:
		match _fase:
			Fase.REPOSO:
				_fase = Fase.AVISO
				_timer = duracion_aviso
			Fase.AVISO:
				_fase = Fase.ACTIVA
				_timer = duracion_activa
				GestorSFX.reproducir("vapor", -5.5, randf_range(0.94, 1.12))
			Fase.ACTIVA:
				_fase = Fase.REPOSO
				_timer = duracion_reposo
		_aplicar_visual_fase()

	if _fase == Fase.AVISO and halo_aviso != null:
		var pulso: float = 0.45 + 0.45 * sin(_tiempo_anim * 18.0)
		halo_aviso.modulate = Color(1.0, 0.72, 0.28, pulso)
	elif _fase == Fase.ACTIVA and sprite != null:
		sprite.position = Vector2(sin(_tiempo_anim * 44.0) * 1.2, 0.0)
	elif sprite != null:
		sprite.position = Vector2.ZERO


func _physics_process(_delta: float) -> void:
	if _fase != Fase.ACTIVA:
		return

	var ahora_ms: int = Time.get_ticks_msec()
	if ahora_ms - _ultimo_golpe_ms < int(cooldown_golpe * 1000.0):
		return

	for cuerpo in get_overlapping_bodies():
		if not cuerpo.has_method("recibir_dano"):
			continue
		if "puede_moverse" in cuerpo and not bool(cuerpo.puede_moverse):
			continue
		_ultimo_golpe_ms = ahora_ms
		cuerpo.recibir_dano(dano)

		# Pequeño empujón alejando del chorro de vapor
		if cuerpo is CharacterBody2D:
			var dir_out: Vector2 = ((cuerpo as Node2D).global_position - global_position).normalized()
			if dir_out.length_squared() < 0.05:
				dir_out = Vector2.UP
			var paso: Vector2 = dir_out * 18.0
			if not (cuerpo as CharacterBody2D).test_move((cuerpo as Node2D).global_transform, paso):
				(cuerpo as Node2D).global_position += paso
		break


func _aplicar_visual_fase() -> void:
	if particulas_vapor != null:
		particulas_vapor.emitting = (_fase == Fase.ACTIVA)
	if halo_aviso != null:
		halo_aviso.visible = (_fase == Fase.AVISO or _fase == Fase.ACTIVA)
		if _fase == Fase.ACTIVA:
			halo_aviso.modulate = Color(0.92, 0.96, 1.0, 0.55)
	if sprite != null:
		match _fase:
			Fase.REPOSO:
				sprite.modulate = Color.WHITE
			Fase.AVISO:
				sprite.modulate = Color(1.22, 1.02, 0.82, 1.0)
			Fase.ACTIVA:
				sprite.modulate = Color(1.15, 1.15, 1.22, 1.0)
