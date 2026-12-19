extends Area2D

## Estación de limpieza:
## - En Boutique/Taller (Niveles 1 y 2): Lavadora Boutique con mini-cinemática cómica de centrifugado.
## - En Cavernas/Santuario (Niveles 3 y 4): Barreño de agua de manantial (en Nivel 3 apaga fuego
##   incluso después de gastar la cura única, evitando bloqueos sin salida).
@export var recuperacion: int = 20
@export var un_solo_uso: bool = true
@export var apaga_fuego: bool = false
@export var usar_cinematica_lavadora: bool = false
@export var texto_interaccion: String = "Limpiar"
@export var sonido_limpieza: String = "limpieza"

var vestido: Node2D = null
var usado: bool = false
var _en_cinematica: bool = false
var _tiempo: float = 0.0

@onready var burbuja: Node2D = get_node_or_null("BurbujaInteraccion")
@onready var aviso_legacy: Label = get_node_or_null("Label")
@onready var sprite_estacion: Sprite2D = get_node_or_null("../Sprite2D")
@onready var halo_estacion: Sprite2D = get_node_or_null("../HaloLimpieza")
@onready var particulas_espuma: GPUParticles2D = get_node_or_null("../ParticulasEspuma")


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	if aviso_legacy != null:
		aviso_legacy.hide()
	if burbuja != null:
		burbuja.z_index = 15
		burbuja.establecer_cerca(false)
	var ruta_nivel: String = _obtener_ruta_nivel()
	if un_solo_uso and EstadoPartida.es_limpieza_usada(ruta_nivel):
		if apaga_fuego:
			_marcar_como_usado()
		else:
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


func _esta_vestido_ardiendo(v: Node2D) -> bool:
	return v != null and "en_llamas" in v and bool(v.en_llamas)


func _texto_actual_para_vestido(v: Node2D) -> String:
	var ardiendo: bool = apaga_fuego and _esta_vestido_ardiendo(v)
	if ardiendo and not usado:
		return "Apagar fuego (+%d%%)" % recuperacion
	elif ardiendo:
		return "Apagar fuego"
	elif not usado:
		if v.integridad >= 100:
			return "Ya está impecable"
		return "%s (100%%)" % texto_interaccion if recuperacion >= 100 else "%s (+%d%%)" % [texto_interaccion, recuperacion]
	return ""


func _on_body_entered(body: Node2D) -> void:
	if not (body.is_in_group("vestido") or body.has_method("limpiar")):
		return
	var puede_usar: bool = (not usado) or (apaga_fuego and _esta_vestido_ardiendo(body))
	vestido = body
	if puede_usar and not _en_cinematica:
		var texto: String = _texto_actual_para_vestido(vestido)
		if burbuja != null:
			burbuja._desactivado = false
			burbuja.establecer_cerca(true, texto)
		elif aviso_legacy != null:
			aviso_legacy.text = texto
			aviso_legacy.show()


func _on_body_exited(body: Node2D) -> void:
	if body == vestido:
		vestido = null
		if burbuja != null:
			if usado:
				burbuja.desactivar()
			else:
				burbuja.establecer_cerca(false)
		elif aviso_legacy != null:
			aviso_legacy.hide()


func _process(delta: float) -> void:
	if not usado and halo_estacion != null:
		_tiempo += delta
		var pulso: float = 0.94 + 0.08 * sin(_tiempo * 2.8)
		halo_estacion.scale = Vector2(1.15 * pulso, 1.15 * pulso)

	if vestido == null or _en_cinematica:
		return

	var ardiendo: bool = apaga_fuego and _esta_vestido_ardiendo(vestido)
	if usado and not ardiendo:
		return

	if ardiendo and burbuja != null and not burbuja.visible:
		burbuja._desactivado = false
		burbuja.establecer_cerca(true, _texto_actual_para_vestido(vestido))

	if Input.is_action_just_pressed("interactuar"):
		_ejecutar_interaccion(ardiendo)


func _ejecutar_interaccion(ardiendo: bool) -> void:
	var objetivo: Node2D = vestido
	if objetivo == null:
		return

	var hizo_algo: bool = false
	if ardiendo and objetivo.has_method("apagar_fuego"):
		objetivo.apagar_fuego()
		hizo_algo = true

	if not usado and objetivo.integridad < 100:
		if usar_cinematica_lavadora:
			_en_cinematica = true
			if burbuja != null:
				burbuja.establecer_cerca(false)
			var tex_antes: Texture2D = objetivo.obtener_textura_actual() if objetivo.has_method("obtener_textura_actual") else null
			var int_tras: int = mini(100, int(objetivo.integridad) + recuperacion)
			var tex_despues: Texture2D = _estimar_textura_post_lavado(objetivo, int_tras)
			var overlay: CinematicaLavadora = CinematicaLavadora.reproducir_overlay(get_tree(), tex_antes, tex_despues, recuperacion)
			if overlay != null:
				await overlay.cinematica_finalizada
			_en_cinematica = false
			if not is_inside_tree() or not is_instance_valid(objetivo):
				return
			objetivo.limpiar(recuperacion)
			hizo_algo = true
		else:
			objetivo.limpiar(recuperacion)
			if not ardiendo:
				GestorSFX.reproducir(sonido_limpieza, -3.0)
			hizo_algo = true

		if un_solo_uso:
			EstadoPartida.registrar_limpieza_usada(_obtener_ruta_nivel())
			_marcar_como_usado()

	if hizo_algo:
		if usado and burbuja != null:
			burbuja.desactivar()
		elif not usado and burbuja != null and is_instance_valid(objetivo):
			burbuja.establecer_texto_cerca(_texto_actual_para_vestido(objetivo))


func _estimar_textura_post_lavado(v: Node2D, integridad_nueva: int) -> Texture2D:
	if integridad_nueva >= 100 and "textura_100" in v and v.textura_100 != null:
		return v.textura_100 as Texture2D
	elif integridad_nueva >= 80 and "textura_80" in v and v.textura_80 != null:
		return v.textura_80 as Texture2D
	elif integridad_nueva >= 60 and "textura_60" in v and v.textura_60 != null:
		return v.textura_60 as Texture2D
	elif integridad_nueva >= 40 and "textura_40" in v and v.textura_40 != null:
		return v.textura_40 as Texture2D
	if v.has_method("obtener_textura_actual"):
		return v.obtener_textura_actual()
	return null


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
		sprite_estacion.modulate = Color(0.76, 0.78, 0.84, 0.90) if apaga_fuego else Color(0.68, 0.68, 0.68, 0.85)
		if sprite_estacion.material is ShaderMaterial:
			var mat: ShaderMaterial = sprite_estacion.material as ShaderMaterial
			mat.set_shader_parameter("grosor_outline", 1.2 if apaga_fuego else 0.0)
			mat.set_shader_parameter("intensidad_destello", 0.0)
			mat.set_shader_parameter("brillo_vestido", 1.0)
