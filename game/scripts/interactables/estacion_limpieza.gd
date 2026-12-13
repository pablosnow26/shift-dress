extends Area2D

## Estación de limpieza (carrito / cepillo / lavadora) que recupera integridad del vestido
@export var recuperacion: int = 20
@export var un_solo_uso: bool = true
@export var texto_interaccion: String = "Limpiar"
@export var sonido_limpieza: String = "limpieza"

var vestido: Node2D = null
var usado: bool = false
var _tiempo: float = 0.0

@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")
@onready var aviso_legacy: Label = get_node_or_null("Label")
@onready var sprite_estacion: Sprite2D = get_node_or_null("../Sprite2D")
@onready var halo_estacion: Sprite2D = get_node_or_null("../HaloLimpieza")
@onready var particulas_espuma: GPUParticles2D = get_node_or_null("../ParticulasEspuma")


func _ready() -> void:
	if aviso_legacy != null:
		aviso_legacy.hide()
	if burbuja != null:
		burbuja.establecer_cerca(false)
	var ruta_nivel: String = _obtener_ruta_nivel()
	if un_solo_uso and EstadoPartida.es_limpieza_usada(ruta_nivel):
		_ocultar_por_consumo_previo()


func _obtener_ruta_nivel() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""


func _ocultar_por_consumo_previo() -> void:
	usado = true
	set_deferred("monitoring", false)
	if burbuja != null:
		burbuja.desactivar()
	if aviso_legacy != null:
		aviso_legacy.hide()
	var padre: Node = get_parent()
	if padre is Node2D:
		(padre as Node2D).hide()
		for hijo in padre.get_children():
			if hijo is CollisionShape2D:
				(hijo as CollisionShape2D).set_deferred("disabled", true)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("limpiar") and not usado:
		vestido = body
		var texto: String = "%s (+%d%%)" % [texto_interaccion, recuperacion] if vestido.integridad < 100 else "Ya está limpio"
		if burbuja != null:
			burbuja.establecer_cerca(true, texto)
		elif aviso_legacy != null:
			aviso_legacy.text = texto
			aviso_legacy.show()


func _on_body_exited(body: Node2D) -> void:
	if body == vestido:
		vestido = null
		if burbuja != null:
			burbuja.establecer_cerca(false)
		elif aviso_legacy != null:
			aviso_legacy.hide()


func _process(delta: float) -> void:
	# Pulso suave en el halo celeste mientras la estación esté disponible
	if not usado and halo_estacion != null:
		_tiempo += delta
		var pulso: float = 0.94 + 0.08 * sin(_tiempo * 2.8)
		halo_estacion.scale = Vector2(1.15 * pulso, 1.15 * pulso)

	if vestido == null or usado:
		return

	if Input.is_action_just_pressed("interactuar"):
		if vestido.integridad < 100:
			vestido.limpiar(recuperacion)
			GestorSFX.reproducir(sonido_limpieza, -3.0)
			if un_solo_uso:
				EstadoPartida.registrar_limpieza_usada(_obtener_ruta_nivel())
				_marcar_como_usado()
			else:
				var texto: String = "%s (+%d%%)" % [texto_interaccion, recuperacion] if vestido.integridad < 100 else "Ya está limpio"
				if burbuja != null:
					burbuja.establecer_texto_cerca(texto)


func _marcar_como_usado() -> void:
	usado = true
	if burbuja != null:
		burbuja.desactivar()
	if aviso_legacy != null:
		aviso_legacy.hide()
	if halo_estacion != null:
		halo_estacion.hide()
	if particulas_espuma != null:
		particulas_espuma.emitting = false
	if sprite_estacion != null:
		sprite_estacion.modulate = Color(0.68, 0.68, 0.68, 0.85)
		if sprite_estacion.material is ShaderMaterial:
			var mat: ShaderMaterial = sprite_estacion.material as ShaderMaterial
			mat.set_shader_parameter("grosor_outline", 0.0)
			mat.set_shader_parameter("intensidad_destello", 0.0)
			mat.set_shader_parameter("brillo_vestido", 1.0)
