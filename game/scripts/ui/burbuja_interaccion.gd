extends Node2D

## Bocadillo flotante con estética boutique (crema cálido + tinta ciruela + tecla [E] con relieve)
@export var tecla: String = "E"
@export var texto_cerca: String = "Interactuar"
@export var texto_lejos: String = ""
@export var color_acento: Color = Color(0.86, 0.64, 0.22, 1.0)
@export var color_fondo: Color = Color(1.0, 0.96, 0.91, 0.96)
@export var color_texto: Color = Color(0.36, 0.18, 0.27, 1.0)
@export var mostrar_siempre_tutorial: bool = true
@export var fuente_personalizada: Font = null

@onready var contenedor: PanelContainer = $Contenedor
@onready var fondo_tecla: PanelContainer = $Contenedor/Margen/Fila/FondoTecla
@onready var etiqueta_tecla: Label = $Contenedor/Margen/Fila/FondoTecla/MargenTecla/EtiquetaTecla
@onready var etiqueta_accion: Label = $Contenedor/Margen/Fila/EtiquetaAccion

var _cerca: bool = false
var _desactivado: bool = false
var _tiempo: float = 0.0
var _pos_base: Vector2 = Vector2.ZERO
var _estilo_caja: StyleBoxFlat = null
var _estilo_tecla: StyleBoxFlat = null


func _ready() -> void:
	_pos_base = position
	_configurar_estilos()
	etiqueta_tecla.text = tecla
	_actualizar_estado_visual()


func _configurar_estilos() -> void:
	# Aislar los bocadillos de PointLight2D y CanvasModulate para que el texto sea siempre súper nítido
	# y nunca se queme ni se oscurezca en niveles oscuros como las cavernas o el Santuario.
	var mat_sin_luz := CanvasItemMaterial.new()
	mat_sin_luz.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_aplicar_material_sin_luz(self, mat_sin_luz)

	# Tipografía nativa HD (auto-oversampling 1:1 con hinting ligero y subpixel auto)
	var fuente_tecla: Font = fuente_personalizada
	var fuente_texto: Font = fuente_personalizada
	if fuente_personalizada == null:
		var sf_tecla: SystemFont = SystemFont.new()
		sf_tecla.font_names = PackedStringArray(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"])
		sf_tecla.font_weight = 700
		sf_tecla.oversampling = 0.0
		sf_tecla.hinting = TextServer.HINTING_LIGHT
		sf_tecla.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		fuente_tecla = sf_tecla

		var sf_texto: SystemFont = SystemFont.new()
		sf_texto.font_names = PackedStringArray(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"])
		sf_texto.font_weight = 600
		sf_texto.oversampling = 0.0
		sf_texto.hinting = TextServer.HINTING_LIGHT
		sf_texto.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		fuente_texto = sf_texto

	etiqueta_tecla.add_theme_font_override("font", fuente_tecla)
	etiqueta_tecla.add_theme_font_size_override("font_size", 13)
	etiqueta_tecla.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95, 1.0))

	etiqueta_accion.add_theme_font_override("font", fuente_texto)
	etiqueta_accion.add_theme_font_size_override("font_size", 13)
	etiqueta_accion.add_theme_color_override("font_color", color_texto)

	# Etiqueta estilo tarjeta boutique en crema cálido con borde acentuado
	_estilo_caja = StyleBoxFlat.new()
	_estilo_caja.bg_color = color_fondo
	_estilo_caja.border_color = color_acento
	_estilo_caja.set_border_width_all(2)
	_estilo_caja.set_corner_radius_all(12)
	_estilo_caja.shadow_color = Color(0.22, 0.10, 0.16, 0.28)
	_estilo_caja.shadow_size = 5
	_estilo_caja.shadow_offset = Vector2(0, 2)
	contenedor.add_theme_stylebox_override("panel", _estilo_caja)

	# Tecla [E] con efecto de botoncito con ligero relieve inferior
	_estilo_tecla = StyleBoxFlat.new()
	_estilo_tecla.bg_color = color_acento
	_estilo_tecla.border_color = color_acento.darkened(0.24)
	_estilo_tecla.border_width_bottom = 3
	_estilo_tecla.border_width_left = 1
	_estilo_tecla.border_width_right = 1
	_estilo_tecla.border_width_top = 1
	_estilo_tecla.set_corner_radius_all(6)
	fondo_tecla.add_theme_stylebox_override("panel", _estilo_tecla)


func _aplicar_material_sin_luz(nodo: Node, mat: CanvasItemMaterial) -> void:
	if nodo is CanvasItem:
		(nodo as CanvasItem).material = mat
		(nodo as CanvasItem).light_mask = 0
	for hijo in nodo.get_children():
		_aplicar_material_sin_luz(hijo, mat)


func establecer_cerca(esta_cerca: bool, texto_personalizado: String = "") -> void:
	_cerca = esta_cerca
	if texto_personalizado != "":
		texto_cerca = texto_personalizado
	_actualizar_estado_visual()


func establecer_texto_cerca(nuevo_texto: String) -> void:
	texto_cerca = nuevo_texto
	_actualizar_estado_visual()


func desactivar() -> void:
	_desactivado = true
	visible = false


func _actualizar_estado_visual() -> void:
	if _desactivado:
		visible = false
		return

	if _cerca:
		visible = true
		etiqueta_accion.text = texto_cerca
		etiqueta_accion.visible = texto_cerca != ""
		fondo_tecla.visible = true
		modulate.a = 1.0
	elif mostrar_siempre_tutorial:
		visible = true
		etiqueta_accion.text = texto_lejos
		etiqueta_accion.visible = texto_lejos != ""
		fondo_tecla.visible = true
	else:
		visible = false

	call_deferred("_centrar_contenedor")


func _centrar_contenedor() -> void:
	if contenedor == null:
		return
	contenedor.reset_size()
	var tam: Vector2 = contenedor.get_combined_minimum_size()
	contenedor.position = Vector2(-tam.x * 0.5, -tam.y)


func _process(delta: float) -> void:
	if not visible or _desactivado:
		return

	_tiempo += delta
	var bob: float = sin(_tiempo * 3.6) * 3.5
	position = _pos_base + Vector2(0.0, bob)

	if _cerca:
		scale = scale.lerp(Vector2(1.08, 1.08), minf(1.0, delta * 12.0))
		modulate.a = 1.0
		if _estilo_tecla != null:
			var pulso_luz: float = 0.08 * (0.5 + 0.5 * sin(_tiempo * 7.0))
			_estilo_tecla.bg_color = color_acento.lightened(pulso_luz)
	else:
		scale = scale.lerp(Vector2(0.95, 0.95), minf(1.0, delta * 10.0))
		var parpadeo: float = 0.62 + 0.38 * (0.5 + 0.5 * sin(_tiempo * 4.5))
		modulate.a = parpadeo
		if _estilo_tecla != null:
			_estilo_tecla.bg_color = color_acento
