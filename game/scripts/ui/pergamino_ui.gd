extends CanvasLayer

## Interfaz caligráfica de pergamino antiguo para los acertijos del Santuario (Nivel 4).
## Aplica tipografía serif caligráfica, ornamentos dorados, animación de despliegue y aviso estilizado.

@onready var fondo_oscuro: ColorRect = get_node_or_null("FondoOscuro")
@onready var pergamino: TextureRect = get_node_or_null("Pergamino")
@onready var etiqueta_acertijo: Label = get_node_or_null("Acertijo")
@onready var texto_cerrar: Label = get_node_or_null("TextoCerrar")

var _cabecera_ornamental: Label = null
var _linea_sup: ColorRect = null
var _linea_inf: ColorRect = null
var _pildora_cerrar: PanelContainer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_estilizar_pergamino()
	hide()


func _estilizar_pergamino() -> void:
	# Fuente caligráfica serif elegante con tinta sepia antigua y ligera sombra cálida
	var fuente_caligrafia := SystemFont.new()
	fuente_caligrafia.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "Book Antiqua", "Cambria", "Times New Roman"])
	fuente_caligrafia.font_italic = true
	fuente_caligrafia.font_weight = 600
	fuente_caligrafia.oversampling = 0.0
	fuente_caligrafia.hinting = TextServer.HINTING_LIGHT
	fuente_caligrafia.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO

	var fuente_titulo := SystemFont.new()
	fuente_titulo.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua"])
	fuente_titulo.font_weight = 700
	fuente_titulo.oversampling = 0.0
	fuente_titulo.hinting = TextServer.HINTING_LIGHT
	fuente_titulo.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO

	if fondo_oscuro != null:
		fondo_oscuro.color = Color(0.05, 0.02, 0.10, 0.72)

	if pergamino != null:
		# Centrado exacto en 1280x720 (relación 3:2 -> ~735x490 visibles con KEEP_ASPECT_CENTERED)
		pergamino.offset_left = -440.0
		pergamino.offset_right = 440.0
		pergamino.offset_top = -255.0
		pergamino.offset_bottom = 235.0
		pergamino.pivot_offset = Vector2(440.0, 245.0)

	if etiqueta_acertijo != null:
		# Encuadrado con precisión dentro de las filigranas del pergamino
		etiqueta_acertijo.offset_left = -196.0
		etiqueta_acertijo.offset_right = 196.0
		etiqueta_acertijo.offset_top = -58.0
		etiqueta_acertijo.offset_bottom = 72.0
		etiqueta_acertijo.add_theme_font_override("font", fuente_caligrafia)
		etiqueta_acertijo.add_theme_font_size_override("font_size", 26)
		etiqueta_acertijo.add_theme_color_override("font_color", Color(0.24, 0.11, 0.06, 1.0))
		etiqueta_acertijo.add_theme_color_override("font_shadow_color", Color(0.96, 0.88, 0.70, 0.62))
		etiqueta_acertijo.add_theme_constant_override("shadow_offset_x", 1)
		etiqueta_acertijo.add_theme_constant_override("shadow_offset_y", 1)
		etiqueta_acertijo.add_theme_constant_override("line_spacing", 8)

	# Cabecera ornamental + filetes sepia encuadrados entre las filigranas superior e inferior
	_cabecera_ornamental = Label.new()
	_cabecera_ornamental.set_anchors_preset(Control.PRESET_CENTER)
	_cabecera_ornamental.offset_left = -196.0
	_cabecera_ornamental.offset_right = 196.0
	_cabecera_ornamental.offset_top = -102.0
	_cabecera_ornamental.offset_bottom = -74.0
	_cabecera_ornamental.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cabecera_ornamental.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cabecera_ornamental.text = "✦  PERGAMINO DEL SANTUARIO  ✦"
	_cabecera_ornamental.add_theme_font_override("font", fuente_titulo)
	_cabecera_ornamental.add_theme_font_size_override("font_size", 14)
	_cabecera_ornamental.add_theme_color_override("font_color", Color(0.46, 0.22, 0.11, 0.94))
	add_child(_cabecera_ornamental)

	_linea_sup = ColorRect.new()
	_linea_sup.set_anchors_preset(Control.PRESET_CENTER)
	_linea_sup.offset_left = -132.0
	_linea_sup.offset_right = 132.0
	_linea_sup.offset_top = -70.0
	_linea_sup.offset_bottom = -68.0
	_linea_sup.color = Color(0.54, 0.30, 0.15, 0.52)
	add_child(_linea_sup)

	_linea_inf = ColorRect.new()
	_linea_inf.set_anchors_preset(Control.PRESET_CENTER)
	_linea_inf.offset_left = -132.0
	_linea_inf.offset_right = 132.0
	_linea_inf.offset_top = 76.0
	_linea_inf.offset_bottom = 78.0
	_linea_inf.color = Color(0.54, 0.30, 0.15, 0.52)
	add_child(_linea_inf)

	# Ocultar texto plano antiguo y sustituirlo por una píldora estilizada debajo del pergamino
	if texto_cerrar != null:
		texto_cerrar.hide()

	_pildora_cerrar = PanelContainer.new()
	_pildora_cerrar.set_anchors_preset(Control.PRESET_CENTER)
	_pildora_cerrar.offset_left = -128.0
	_pildora_cerrar.offset_right = 128.0
	_pildora_cerrar.offset_top = 248.0
	_pildora_cerrar.offset_bottom = 286.0
	var est_p := StyleBoxFlat.new()
	est_p.bg_color = Color(0.14, 0.08, 0.20, 0.92)
	est_p.border_color = Color(0.86, 0.68, 0.42, 0.92)
	est_p.set_border_width_all(2)
	est_p.set_corner_radius_all(12)
	_pildora_cerrar.add_theme_stylebox_override("panel", est_p)
	add_child(_pildora_cerrar)

	var lbl_p := Label.new()
	lbl_p.text = "[E]  Cerrar pergamino"
	lbl_p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_p.add_theme_font_override("font", fuente_titulo)
	lbl_p.add_theme_font_size_override("font_size", 14)
	lbl_p.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82, 1.0))
	_pildora_cerrar.add_child(lbl_p)


func abrir(texto: String) -> void:
	GestorSFX.reproducir("pergamino_abrir", -3.5)
	if etiqueta_acertijo != null:
		etiqueta_acertijo.text = "«%s»" % texto.strip_edges()
	show()
	get_tree().paused = true
	GestorMusica.establecer_atenuacion(true)

	# Animación suave de despliegue del pergamino + aparición sincronizada de la tinta
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	if pergamino != null:
		pergamino.scale = Vector2(0.86, 0.86)
		tw.tween_property(pergamino, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for ctrl in [etiqueta_acertijo, _cabecera_ornamental, _linea_sup, _linea_inf, _pildora_cerrar]:
		if ctrl != null:
			ctrl.modulate.a = 0.0
			tw.tween_property(ctrl, "modulate:a", 1.0, 0.22).set_delay(0.08)


func cerrar() -> void:
	GestorSFX.reproducir("pergamino_cerrar", -4.0)
	hide()
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var pulsa_cerrar: bool = event.is_action_pressed(&"ui_cancel") or (
		InputMap.has_action(&"interactuar") and event.is_action_pressed(&"interactuar")
	) or (
		event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E
	)
	if pulsa_cerrar:
		cerrar()
		get_viewport().set_input_as_handled()
