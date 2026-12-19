extends Area2D

## Cofre mágico del Nivel 4: al abrirlo con [E] otorga invisibilidad temporal al vestido
## para esquivar el campo de visión del Gólem Guardián.

@export var textura_abierto: Texture2D
@export var duracion_invisibilidad: float = 20.0

@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")
@onready var sprite: Sprite2D = $Sprite2D
@onready var timer: Timer = $Timer

var abierto: bool = false
var cerca: bool = false
var jugador: Node2D = null
var _parpadeo_t: float = 0.0


func _ready() -> void:
	if timer != null:
		timer.wait_time = duracion_invisibilidad
		if not timer.timeout.is_connected(_terminar_invisibilidad):
			timer.timeout.connect(_terminar_invisibilidad)


func _process(delta: float) -> void:
	if not abierto or timer == null or timer.is_stopped() or not is_instance_valid(jugador):
		return
	# Aviso visual diegético en los últimos 3.5 segundos: el vestido parpadea suavemente
	if timer.time_left <= 3.5:
		_parpadeo_t += delta
		var pulso: float = 0.5 + 0.5 * sin(_parpadeo_t * 16.0)
		jugador.modulate.a = lerpf(0.28, 0.68, pulso)
	else:
		jugador.modulate.a = 0.32


func _physics_process(_delta: float) -> void:
	cerca = false
	for cuerpo in get_overlapping_bodies():
		if cuerpo.is_in_group("vestido") or cuerpo.name == "Vestido":
			cerca = true
			jugador = cuerpo
			break

	if burbuja != null:
		burbuja.establecer_cerca(cerca and not abierto, "Abrir cofre")


func _unhandled_input(event: InputEvent) -> void:
	if abierto or not cerca or jugador == null:
		return

	var pulsa_e: bool = (InputMap.has_action(&"interactuar") and event.is_action_pressed(&"interactuar")) or (
		event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E
	)
	if pulsa_e:
		abierto = true
		_parpadeo_t = 0.0
		if textura_abierto != null and sprite != null:
			sprite.texture = textura_abierto
		if burbuja != null:
			burbuja.desactivar()

		GestorSFX.reproducir("cofre_abrir", -2.5, 1.05)
		jugador.set_meta("invisible", true)
		jugador.modulate.a = 0.32
		if timer != null:
			timer.wait_time = duracion_invisibilidad
			timer.start()

		var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
		if hud != null:
			if hud.has_method("iniciar_contador_invisibilidad"):
				hud.iniciar_contador_invisibilidad(duracion_invisibilidad)
			if hud.has_method("mostrar_aviso_flotante"):
				hud.mostrar_aviso_flotante(
					"✨ ¡Capa de Invisibilidad (%ds)!" % int(duracion_invisibilidad),
					"El Gólem Guardián no podrá verte mientras seas translúcido. ¡Aprovecha para activar los cristales!",
					Color(0.68, 0.36, 0.92, 1.0),
					4.2
				)
		get_viewport().set_input_as_handled()


func _terminar_invisibilidad() -> void:
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
	if hud != null and hud.has_method("detener_contador_invisibilidad"):
		hud.detener_contador_invisibilidad()
	if is_instance_valid(jugador):
		GestorSFX.reproducir("invisibilidad_fin", -3.0)
		jugador.set_meta("invisible", false)
		jugador.modulate.a = 1.0
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			hud.mostrar_aviso_flotante(
				"👁️ Invisibilidad agotada",
				"Vuelves a ser visible para el Gólem Guardián.",
				Color(0.76, 0.44, 0.30, 1.0),
				2.8
			)
