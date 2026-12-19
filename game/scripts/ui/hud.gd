extends CanvasLayer

## HUD principal de SHIFT Dress:
## - Barra de integridad progresiva (verde -> amarillo -> naranja -> rojo)
## - Alerta de estado de IA, indicador de fuego (Nivel 3) y cuenta atrás de invisibilidad 20s (Nivel 4)
## - Pantalla de Fin de Nivel rediseñada tipo Etiqueta de Alta Costura (rango S/A/B/C, estrellas,
##   vista previa del vestido, desglose de puntuación e insignia de secreto)
## - Menú de Pausa elegante con [Esc]

const ESCENA_MENU_PRINCIPAL: String = "res://scenes/menus/menu_principal.tscn"
const TEX_VESTIDO_FALLBACK: Texture2D = preload("res://assets/textures/jugador/Vestido lavanda con lazo y volantes.png")

## Colores progresivos de la barra de integridad (verde -> amarillo -> naranja -> rojo)
const COLOR_VERDE := Color(0.28, 0.72, 0.42, 1.0)
const COLOR_AMARILLO := Color(0.92, 0.76, 0.18, 1.0)
const COLOR_NARANJA := Color(0.92, 0.48, 0.16, 1.0)
const COLOR_ROJO := Color(0.84, 0.22, 0.24, 1.0)

const COLOR_TEXTO_NORMAL := Color(0.36, 0.18, 0.27, 1.0)
const COLOR_BORDE_TARJETA := Color(0.68, 0.48, 0.58, 0.92)
const COLOR_CREMA := Color(0.996, 0.962, 0.914, 1.0)
const COLOR_ORO := Color(0.92, 0.74, 0.32, 1.0)
const COLOR_LAVANDA := Color(0.76, 0.48, 0.98, 1.0)

const NOMBRES_NIVEL: Dictionary = {
	1: "La Boutique",
	2: "El Taller de la Modista",
	3: "Cavernas de Tintes",
	4: "Santuario del Gólem",
	5: "Backstage de la Gala"
}

@export var numero_nivel: int = 1
@export_file("*.tscn") var escena_siguiente_nivel: String = ""

@onready var vestido: Node2D = $"../Vestido"
@onready var panel_integridad: PanelContainer = $PanelIntegridad
@onready var titulo_integridad: Label = $PanelIntegridad/Margen/VBox/Cabecera/TituloIntegridad
@onready var valor_integridad: Label = $PanelIntegridad/Margen/VBox/Cabecera/ValorIntegridad
@onready var barra_integridad: ProgressBar = $PanelIntegridad/Margen/VBox/BarraIntegridad

@onready var aviso_flotante: PanelContainer = get_node_or_null("AvisoFlotante")
@onready var titulo_aviso: Label = get_node_or_null("AvisoFlotante/Margen/VBox/TituloAviso")
@onready var texto_aviso: Label = get_node_or_null("AvisoFlotante/Margen/VBox/TextoAviso")

@onready var panel_victoria: Panel = $Victoria
@onready var titulo_victoria: Label = $Victoria/Titulo
@onready var texto_puntuacion: Label = $Victoria/Puntuacion
@onready var insignia_secreto: PanelContainer = get_node_or_null("Victoria/InsigniaSecreto")
@onready var texto_secreto: Label = get_node_or_null("Victoria/InsigniaSecreto/Margen/TextoSecreto")
@onready var boton_siguiente: Button = $Victoria/SiguienteNivel
@onready var boton_reiniciar: Button = $Victoria/Reiniciar

var _fuente_bold: SystemFont = null
var _fuente_regular: SystemFont = null
var _fuente_serif_bold: SystemFont = null
var _fuente_serif_italic: SystemFont = null

var _estilo_tarjeta: StyleBoxFlat = null
var _estilo_fondo_barra: StyleBoxFlat = null
var _estilo_relleno_barra: StyleBoxFlat = null
var _estilo_aviso: StyleBoxFlat = null
var _estilo_alerta: StyleBoxFlat = null

var _panel_alerta: PanelContainer = null
var _etiqueta_alerta: Label = null
var _nivel_alerta_actual: int = -1
var _panel_fuego: PanelContainer = null
var _tiempo_pulso_fuego: float = 0.0

# Cuenta atrás de invisibilidad (Cofre Nivel 4 - 20s)
var _panel_invis: PanelContainer = null
var _estilo_invis: StyleBoxFlat = null
var _estilo_relleno_invis: StyleBoxFlat = null
var _lbl_tiempo_invis: Label = null
var _barra_invis: ProgressBar = null
var _invis_activa: bool = false
var _invis_duracion_total: float = 20.0
var _invis_restante: float = 0.0
var _tiempo_pulso_invis: float = 0.0

# Nueva UI de Fin de Nivel (Etiqueta Alta Costura) y Menú de Pausa
var _capa_victoria_couture: Control = null
var _victoria_mostrada: bool = false
var _capa_pausa: Control = null
var _lbl_musica_pausa: Label = null
var _ic_musica_pausa: IconoVectorial = null
var _en_transicion_escena: bool = false

var _integridad_actual: int = 100
var _integridad_final_registrada: int = -1
var _color_actual: Color = COLOR_VERDE
var _barra_mostrada: bool = false
var _tutorial_charco_mostrado: bool = false
var _tutorial_jabon_mostrado: bool = false
var _tutorial_manantial_mostrado: bool = false
var _tutorial_pincho_mostrado: bool = false
var _tutorial_lava_mostrado: bool = false
var _tutorial_enemigo_mostrado: bool = false
var _tutorial_segurata_mostrado: bool = false
var _tutorial_guardian_mostrado: bool = false
var _secreto_espejo_encontrado: bool = false
var _nombre_secreto_encontrado: String = ""

var _tween_barra: Tween = null
var _tween_color: Tween = null
var _tween_aviso: Tween = null
var _tiempo_pulso: float = 0.0
var _tiempo_pulso_alerta: float = 0.0
var _pos_base_panel: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel_victoria.hide()
	_pos_base_panel = panel_integridad.position

	_inicializar_fuentes()

	if boton_siguiente != null and not boton_siguiente.pressed.is_connected(_on_siguiente_nivel_pressed):
		boton_siguiente.pressed.connect(_on_siguiente_nivel_pressed)

	# La barra de integridad empieza oculta para lucir el probador y aparece con animación al salir
	panel_integridad.hide()
	panel_integridad.modulate.a = 0.0

	if aviso_flotante != null:
		aviso_flotante.hide()
		aviso_flotante.modulate.a = 0.0

	_configurar_estilos_boutique()
	_construir_menu_pausa()

	if vestido != null:
		_integridad_actual = vestido.integridad
		barra_integridad.value = float(_integridad_actual)
		_aplicar_color_inmediato(_integridad_actual)
		_actualizar_etiqueta_porcentaje(_integridad_actual)
		if vestido.has_signal("integridad_cambiada"):
			vestido.integridad_cambiada.connect(_on_integridad_cambiada)
		if vestido.has_signal("estado_fuego_cambiado"):
			vestido.estado_fuego_cambiado.connect(_on_estado_fuego_cambiado)
		if vestido.has_signal("salio_del_probador"):
			vestido.salio_del_probador.connect(mostrar_barra_integridad)
		if vestido.has_signal("entrada_nivel_completada"):
			vestido.entrada_nivel_completada.connect(mostrar_barra_integridad)


func _inicializar_fuentes() -> void:
	_fuente_bold = _crear_fuente_nitida(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"], 700, false)
	_fuente_regular = _crear_fuente_nitida(["Segoe UI", "Trebuchet MS", "Verdana"], 500, false)
	_fuente_serif_bold = _crear_fuente_nitida(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman"], 700, false)
	_fuente_serif_italic = _crear_fuente_nitida(["Palatino Linotype", "Georgia", "Book Antiqua", "Times New Roman"], 600, true)


func _crear_fuente_nitida(nombres: Array[String], peso: int, cursiva: bool) -> SystemFont:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(nombres)
	sf.font_weight = peso
	sf.font_italic = cursiva
	sf.oversampling = 0.0
	sf.hinting = TextServer.HINTING_LIGHT
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return sf


func _configurar_estilos_boutique() -> void:
	# Barra de integridad compacta
	titulo_integridad.add_theme_font_override("font", _fuente_bold)
	titulo_integridad.add_theme_font_size_override("font_size", 11)
	titulo_integridad.add_theme_color_override("font_color", COLOR_TEXTO_NORMAL)

	valor_integridad.add_theme_font_override("font", _fuente_bold)
	valor_integridad.add_theme_font_size_override("font_size", 12)

	_estilo_tarjeta = StyleBoxFlat.new()
	_estilo_tarjeta.bg_color = Color(1.0, 0.96, 0.91, 0.94)
	_estilo_tarjeta.border_color = COLOR_BORDE_TARJETA
	_estilo_tarjeta.set_border_width_all(2)
	_estilo_tarjeta.set_corner_radius_all(11)
	_estilo_tarjeta.shadow_color = Color(0.20, 0.10, 0.15, 0.24)
	_estilo_tarjeta.shadow_size = 5
	_estilo_tarjeta.shadow_offset = Vector2(0, 2)
	panel_integridad.add_theme_stylebox_override("panel", _estilo_tarjeta)

	_estilo_fondo_barra = StyleBoxFlat.new()
	_estilo_fondo_barra.bg_color = Color(0.89, 0.82, 0.78, 1.0)
	_estilo_fondo_barra.border_color = Color(0.76, 0.66, 0.63, 1.0)
	_estilo_fondo_barra.set_border_width_all(1)
	_estilo_fondo_barra.set_corner_radius_all(6)
	barra_integridad.add_theme_stylebox_override("background", _estilo_fondo_barra)

	_estilo_relleno_barra = StyleBoxFlat.new()
	_estilo_relleno_barra.bg_color = COLOR_VERDE
	_estilo_relleno_barra.border_color = COLOR_VERDE.lightened(0.28)
	_estilo_relleno_barra.border_width_top = 2
	_estilo_relleno_barra.set_corner_radius_all(6)
	barra_integridad.add_theme_stylebox_override("fill", _estilo_relleno_barra)

	# Banner flotante con letras claras para avisos/tutoriales
	if aviso_flotante != null:
		_estilo_aviso = StyleBoxFlat.new()
		_estilo_aviso.bg_color = Color(1.0, 0.96, 0.91, 0.96)
		_estilo_aviso.border_color = COLOR_BORDE_TARJETA
		_estilo_aviso.set_border_width_all(2)
		_estilo_aviso.set_corner_radius_all(14)
		_estilo_aviso.shadow_color = Color(0.20, 0.10, 0.15, 0.30)
		_estilo_aviso.shadow_size = 8
		_estilo_aviso.shadow_offset = Vector2(0, 3)
		aviso_flotante.add_theme_stylebox_override("panel", _estilo_aviso)

	if titulo_aviso != null:
		titulo_aviso.add_theme_font_override("font", _fuente_bold)
		titulo_aviso.add_theme_font_size_override("font_size", 17)
		titulo_aviso.add_theme_color_override("font_color", COLOR_TEXTO_NORMAL)

	if texto_aviso != null:
		texto_aviso.add_theme_font_override("font", _fuente_regular)
		texto_aviso.add_theme_font_size_override("font_size", 15)
		texto_aviso.add_theme_color_override("font_color", Color(0.42, 0.24, 0.32, 1.0))


## Animación de entrada suave al salir del probador (deslizamiento + fade + ligero rebote)
func mostrar_barra_integridad() -> void:
	if _barra_mostrada:
		return
	_barra_mostrada = true

	panel_integridad.show()
	panel_integridad.position = _pos_base_panel + Vector2(0, -18)
	panel_integridad.scale = Vector2(0.86, 0.86)
	panel_integridad.modulate.a = 0.0

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(panel_integridad, "position", _pos_base_panel, 0.48)
	tw.tween_property(panel_integridad, "scale", Vector2.ONE, 0.48)
	tw.tween_property(panel_integridad, "modulate:a", 1.0, 0.32)


func _process(delta: float) -> void:
	if _barra_mostrada and _integridad_actual <= 20 and _integridad_actual > 0 and _estilo_tarjeta != null:
		_tiempo_pulso += delta
		var pulso: float = 0.5 + 0.5 * sin(_tiempo_pulso * 7.5)
		_estilo_tarjeta.border_color = COLOR_BORDE_TARJETA.lerp(COLOR_ROJO, pulso)
	elif _estilo_tarjeta != null:
		_estilo_tarjeta.border_color = COLOR_BORDE_TARJETA

	if _panel_alerta != null and _panel_alerta.visible and _estilo_alerta != null and _nivel_alerta_actual >= 2:
		_tiempo_pulso_alerta += delta
		var pulso_alerta: float = 0.5 + 0.5 * sin(_tiempo_pulso_alerta * 9.0)
		_estilo_alerta.border_color = COLOR_ROJO.lerp(Color(1.0, 0.72, 0.25, 1.0), pulso_alerta * 0.45)

	if _panel_fuego != null and _panel_fuego.visible:
		_tiempo_pulso_fuego += delta
		var p_f: float = 0.84 + 0.16 * (0.5 + 0.5 * sin(_tiempo_pulso_fuego * 12.0))
		_panel_fuego.modulate = Color(1.0, p_f, p_f * 0.9, 1.0)

	# Cuenta atrás de invisibilidad sincronizada con la pausa (no se gasta leyendo pergaminos ni en pausa)
	if _invis_activa and not get_tree().paused:
		_invis_restante = maxf(0.0, _invis_restante - delta)
		_actualizar_visual_invisibilidad(delta)
		if _invis_restante <= 0.0:
			detener_contador_invisibilidad()


func _unhandled_input(event: InputEvent) -> void:
	if _en_transicion_escena:
		return
	if vestido != null and "_en_derrota" in vestido and bool(vestido._en_derrota):
		return

	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_M:
		var sil: bool = GestorMusica.alternar_silencio()
		_refrescar_boton_musica_pausa()
		if not _victoria_mostrada and (_capa_pausa == null or not _capa_pausa.visible):
			mostrar_aviso_flotante(
				"Música silenciada" if sil else "Música activada",
				"Pulsa [M] en cualquier momento para cambiar el volumen de la banda sonora.",
				COLOR_LAVANDA,
				2.0
			)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"ui_cancel") and not _victoria_mostrada:
		_alternar_pausa()
		get_viewport().set_input_as_handled()
		return

	var pulsa_reiniciar: bool = InputMap.has_action(&"reiniciar") and event.is_action_pressed(&"reiniciar")
	if pulsa_reiniciar and not _victoria_mostrada:
		_on_reiniciar_pressed()


# ==============================================================================
# CUENTA ATRÁS VISUAL DE INVISIBILIDAD (COFRE NIVEL 4 — 20s)
# ==============================================================================

func iniciar_contador_invisibilidad(duracion: float = 20.0) -> void:
	_invis_duracion_total = maxf(1.0, duracion)
	_invis_restante = _invis_duracion_total
	_invis_activa = true
	_tiempo_pulso_invis = 0.0

	if _panel_invis == null:
		_crear_panel_invisibilidad()

	var y_pos: float = 108.0 if (_panel_fuego != null and _panel_fuego.visible) else 68.0
	_panel_invis.position = Vector2(16.0, y_pos - 10.0)
	_panel_invis.modulate.a = 0.0
	_panel_invis.show()
	_actualizar_visual_invisibilidad(0.0)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel_invis, "position:y", y_pos, 0.34)
	tw.tween_property(_panel_invis, "modulate:a", 1.0, 0.24)


func detener_contador_invisibilidad() -> void:
	_invis_activa = false
	_invis_restante = 0.0
	if _panel_invis != null and _panel_invis.visible:
		var tw: Tween = create_tween()
		tw.tween_property(_panel_invis, "modulate:a", 0.0, 0.22)
		tw.tween_callback(_panel_invis.hide)


func _crear_panel_invisibilidad() -> void:
	_panel_invis = PanelContainer.new()
	_panel_invis.name = "PanelInvisibilidad"
	_panel_invis.custom_minimum_size = Vector2(196.0, 0.0)
	_panel_invis.position = Vector2(16.0, 68.0)

	_estilo_invis = StyleBoxFlat.new()
	_estilo_invis.bg_color = Color(0.14, 0.07, 0.24, 0.94)
	_estilo_invis.border_color = Color(0.78, 0.54, 1.0, 0.95)
	_estilo_invis.set_border_width_all(2)
	_estilo_invis.set_corner_radius_all(11)
	_estilo_invis.shadow_color = Color(0.05, 0.01, 0.12, 0.38)
	_estilo_invis.shadow_size = 6
	_estilo_invis.shadow_offset = Vector2(0, 2)
	_panel_invis.add_theme_stylebox_override("panel", _estilo_invis)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 11)
	m.add_theme_constant_override("margin_right", 11)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 7)
	_panel_invis.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	m.add_child(vb)

	var cab := HBoxContainer.new()
	vb.add_child(cab)

	var lbl_tit := Label.new()
	lbl_tit.text = "✨ INVISIBLE"
	lbl_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_tit.add_theme_font_override("font", _fuente_bold)
	lbl_tit.add_theme_font_size_override("font_size", 11)
	lbl_tit.add_theme_color_override("font_color", Color(0.88, 0.72, 1.0, 1.0))
	cab.add_child(lbl_tit)

	_lbl_tiempo_invis = Label.new()
	_lbl_tiempo_invis.text = "20.0 s"
	_lbl_tiempo_invis.add_theme_font_override("font", _fuente_bold)
	_lbl_tiempo_invis.add_theme_font_size_override("font_size", 13)
	_lbl_tiempo_invis.add_theme_color_override("font_color", COLOR_ORO)
	cab.add_child(_lbl_tiempo_invis)

	_barra_invis = ProgressBar.new()
	_barra_invis.custom_minimum_size = Vector2(0.0, 8.0)
	_barra_invis.show_percentage = false
	_barra_invis.min_value = 0.0
	_barra_invis.max_value = 100.0
	_barra_invis.value = 100.0

	var est_bg := StyleBoxFlat.new()
	est_bg.bg_color = Color(0.08, 0.04, 0.14, 1.0)
	est_bg.set_corner_radius_all(4)
	_barra_invis.add_theme_stylebox_override("background", est_bg)

	_estilo_relleno_invis = StyleBoxFlat.new()
	_estilo_relleno_invis.bg_color = COLOR_LAVANDA
	_estilo_relleno_invis.set_corner_radius_all(4)
	_barra_invis.add_theme_stylebox_override("fill", _estilo_relleno_invis)
	vb.add_child(_barra_invis)

	add_child(_panel_invis)


func _actualizar_visual_invisibilidad(delta: float) -> void:
	if _lbl_tiempo_invis == null or _barra_invis == null:
		return
	var ratio: float = clampf(_invis_restante / _invis_duracion_total, 0.0, 1.0)
	_barra_invis.value = ratio * 100.0
	_lbl_tiempo_invis.text = "%.1f s" % _invis_restante

	if _invis_restante <= 4.5:
		_tiempo_pulso_invis += delta
		var pulso: float = 0.5 + 0.5 * sin(_tiempo_pulso_invis * 12.0)
		var col_alerta: Color = COLOR_ORO.lerp(COLOR_NARANJA, pulso)
		if _estilo_relleno_invis != null:
			_estilo_relleno_invis.bg_color = col_alerta
		if _estilo_invis != null:
			_estilo_invis.border_color = col_alerta
		_lbl_tiempo_invis.add_theme_color_override("font_color", col_alerta.lightened(0.22))
	else:
		if _estilo_relleno_invis != null:
			_estilo_relleno_invis.bg_color = COLOR_LAVANDA
		if _estilo_invis != null:
			_estilo_invis.border_color = Color(0.78, 0.54, 1.0, 0.95)
		_lbl_tiempo_invis.add_theme_color_override("font_color", COLOR_ORO)


# ==============================================================================
# MENÚ DE PAUSA ([Esc])
# ==============================================================================

func _construir_menu_pausa() -> void:
	_capa_pausa = Control.new()
	_capa_pausa.name = "CapaPausa"
	_capa_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_pausa.visible = false
	add_child(_capa_pausa)

	var velo := ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.06, 0.03, 0.10, 0.72)
	_capa_pausa.add_child(velo)

	var tarjeta := PanelContainer.new()
	tarjeta.set_anchors_preset(Control.PRESET_CENTER)
	tarjeta.offset_left = -215.0
	tarjeta.offset_right = 215.0
	tarjeta.offset_top = -200.0
	tarjeta.offset_bottom = 200.0
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.13, 0.07, 0.18, 0.97)
	est.border_color = Color(0.92, 0.76, 0.42, 0.88)
	est.set_border_width_all(2)
	est.set_corner_radius_all(18)
	est.shadow_color = Color(0.02, 0.01, 0.05, 0.60)
	est.shadow_size = 18
	tarjeta.add_theme_stylebox_override("panel", est)
	_capa_pausa.add_child(tarjeta)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 22)
	tarjeta.add_child(m)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	var tit := Label.new()
	tit.text = "✦  PAUSA  ✦"
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_font_override("font", _fuente_serif_bold)
	tit.add_theme_font_size_override("font_size", 26)
	tit.add_theme_color_override("font_color", COLOR_ORO)
	vb.add_child(tit)

	var sub := Label.new()
	sub.text = "Nivel %d · %s" % [numero_nivel, str(NOMBRES_NIVEL.get(numero_nivel, "SHIFT Dress"))]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", _fuente_serif_italic)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.92, 0.86, 0.94, 0.84))
	vb.add_child(sub)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 2.0)
	sep.color = Color(0.92, 0.76, 0.42, 0.35)
	vb.add_child(sep)

	var btn_reanudar := _crear_boton_estilizado("Reanudar partida", true, 0.0, 46.0, "play")
	btn_reanudar.pressed.connect(_alternar_pausa)
	vb.add_child(btn_reanudar)

	var btn_musica := _crear_boton_estilizado("Música: Activada [M]", false, 0.0, 42.0, "nota")
	for h in btn_musica.get_children():
		if h is HBoxContainer:
			for c in h.get_children():
				if c is IconoVectorial:
					_ic_musica_pausa = c as IconoVectorial
				elif c is Label:
					_lbl_musica_pausa = c as Label
	btn_musica.pressed.connect(func() -> void:
		GestorMusica.alternar_silencio()
		GestorSFX.reproducir("boton", -7.0, 1.08)
		_refrescar_boton_musica_pausa()
	)
	vb.add_child(btn_musica)

	var btn_re := _crear_boton_estilizado("Reiniciar nivel", false, 0.0, 42.0, "reiniciar")
	btn_re.pressed.connect(_on_reiniciar_pressed)
	vb.add_child(btn_re)

	var btn_menu := _crear_boton_estilizado("Menú principal", false, 0.0, 42.0, "casa")
	btn_menu.pressed.connect(_volver_al_menu_principal)
	vb.add_child(btn_menu)

	var pie := Label.new()
	pie.text = "[M] Música  ·  [F2] Modo libre  ·  [F3] Visor NavMesh IA"
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pie.add_theme_font_override("font", _fuente_regular)
	pie.add_theme_font_size_override("font_size", 11)
	pie.add_theme_color_override("font_color", Color(0.84, 0.75, 0.88, 0.72))
	vb.add_child(pie)


func _refrescar_boton_musica_pausa() -> void:
	var sil: bool = GestorMusica.esta_silenciada()
	if _lbl_musica_pausa != null:
		_lbl_musica_pausa.text = "Música: Silenciada [M]" if sil else "Música: Activada [M]"
	if _ic_musica_pausa != null:
		_ic_musica_pausa.tipo = "nota_off" if sil else "nota"
		_ic_musica_pausa.queue_redraw()


func _alternar_pausa() -> void:
	if _capa_pausa == null or _victoria_mostrada:
		return
	var abrir: bool = not _capa_pausa.visible
	GestorSFX.reproducir("boton", -6.0, 1.06 if abrir else 0.92)
	_refrescar_boton_musica_pausa()
	_capa_pausa.visible = abrir
	get_tree().paused = abrir
	GestorMusica.establecer_atenuacion(abrir)


# ==============================================================================
# AVISOS TUTORIALES Y ALERTA DE ENEMIGOS
# ==============================================================================

func mostrar_tutorial_charco_una_vez() -> void:
	if _tutorial_charco_mostrado:
		return
	_tutorial_charco_mostrado = true
	mostrar_aviso_flotante(
		"¡Cuidado con los charcos!",
		"Manchar el vestido reduce su integridad y te dará menos puntos al final. ¡Si llega a 0% se arruinará!",
		Color(0.72, 0.44, 0.22, 1.0),
		6.0
	)


func registrar_secreto(nombre_secreto: String) -> void:
	_secreto_espejo_encontrado = true
	if nombre_secreto != "":
		_nombre_secreto_encontrado = nombre_secreto


func registrar_secreto_espejo() -> void:
	registrar_secreto("Espejo Mágico de la Boutique")


func mostrar_tutorial_jabon_una_vez() -> void:
	if _tutorial_jabon_mostrado:
		return
	_tutorial_jabon_mostrado = true
	mostrar_aviso_flotante(
		"🧼 ¡Pastilla de jabón!",
		"Pasa por encima cuando el vestido esté manchado para limpiarlo y recuperar +20% de integridad.",
		Color(0.24, 0.66, 0.76, 1.0),
		3.8
	)


func mostrar_tutorial_manantial_una_vez() -> void:
	if _tutorial_manantial_mostrado:
		return
	_tutorial_manantial_mostrado = true
	mostrar_aviso_flotante(
		"💧 ¡Agua de Manantial Mineral!",
		"Recoge estos frascos subterráneos para enjuagar el vestido y recuperar +20% de integridad.",
		Color(0.20, 0.74, 0.86, 1.0),
		4.2
	)


func mostrar_tutorial_lava_una_vez() -> void:
	if _tutorial_lava_mostrado:
		return
	_tutorial_lava_mostrado = true
	mostrar_aviso_flotante(
		"🔥 ¡Vestido en llamas!",
		"La lava te quema progresivamente. Las pócimas curan vida, pero SOLO el barreño de agua apaga el fuego.",
		Color(0.94, 0.42, 0.12, 1.0),
		6.2
	)


func _on_estado_fuego_cambiado(ardiendo: bool) -> void:
	if not ardiendo:
		if _panel_fuego != null:
			_panel_fuego.hide()
		return
	if _panel_fuego == null:
		_panel_fuego = PanelContainer.new()
		_panel_fuego.name = "PanelEstadoFuego"
		_panel_fuego.position = Vector2(16.0, 68.0)
		var est := StyleBoxFlat.new()
		est.bg_color = Color(0.88, 0.26, 0.08, 0.94)
		est.border_color = Color(1.0, 0.84, 0.34, 0.98)
		est.set_border_width_all(2)
		est.set_corner_radius_all(9)
		_panel_fuego.add_theme_stylebox_override("panel", est)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 10)
		m.add_theme_constant_override("margin_right", 10)
		m.add_theme_constant_override("margin_top", 4)
		m.add_theme_constant_override("margin_bottom", 4)
		_panel_fuego.add_child(m)
		var lbl := Label.new()
		lbl.add_theme_font_override("font", _fuente_bold)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.86, 1.0))
		lbl.text = "🔥 ¡EN LLAMAS! Ve al barreño"
		m.add_child(lbl)
		add_child(_panel_fuego)
	_panel_fuego.show()


func mostrar_tutorial_pincho_una_vez() -> void:
	if _tutorial_pincho_mostrado:
		return
	_tutorial_pincho_mostrado = true
	mostrar_aviso_flotante(
		"🪨 ¡Cuidado con los pinchos de caverna!",
		"Las estalagmitas afiladas rasgan el vestido (-20%) y te empujan hacia atrás. ¡Rodéalas con cuidado!",
		Color(0.68, 0.34, 0.86, 1.0),
		5.2
	)


func mostrar_aviso_respawn_penalizado(integridad_inicial: int, intento: int) -> void:
	mostrar_aviso_flotante(
		"¡Intento #%d! — Integridad inicial: %d%%" % [intento, integridad_inicial],
		"Tras perder, vuelves a empezar con el vestido tocado. ¡Aprovecha los jabones y la limpieza!",
		Color(0.90, 0.50, 0.16, 1.0),
		4.5
	)


func mostrar_tutorial_enemigo_una_vez() -> void:
	if _tutorial_enemigo_mostrado:
		return
	_tutorial_enemigo_mostrado = true
	mostrar_aviso_flotante(
		"✂️ ¡Cuidado con la modista!",
		"Patrulla la tienda con sus tijeras. ¡Si te atrapa perderás un 50% de integridad y volverás a la entrada!",
		Color(0.78, 0.26, 0.34, 1.0),
		6.0
	)


func mostrar_tutorial_segurata_una_vez() -> void:
	if _tutorial_segurata_mostrado:
		return
	_tutorial_segurata_mostrado = true
	mostrar_aviso_flotante(
		"⚡ ¡Segurata de las Cavernas!",
		"Vigila el túnel con su linterna y su táser eléctrico. ¡Cúbrete tras los pilares de roca cuando empiece a cargar!",
		Color(0.24, 0.62, 0.92, 1.0),
		6.2
	)


func mostrar_tutorial_guardian_una_vez() -> void:
	if _tutorial_guardian_mostrado:
		return
	_tutorial_guardian_mostrado = true
	mostrar_aviso_flotante(
		"💎 ¡Santuario del Gólem Guardián!",
		"Lee los pergaminos y despierta los 4 cristales en orden para abrir la reja. ¡El cofre te vuelve invisible 20s!",
		Color(0.68, 0.34, 0.92, 1.0),
		6.8
	)


func actualizar_alerta_enemigo(nivel_alerta: int, texto_personalizado: String = "") -> void:
	if _panel_alerta == null:
		_crear_panel_alerta()

	if _nivel_alerta_actual == nivel_alerta and texto_personalizado == "":
		return
	_nivel_alerta_actual = nivel_alerta

	if _victoria_mostrada:
		_panel_alerta.hide()
		GestorMusica.establecer_silencio_evento(false)
		GestorMusica.establecer_persecucion(false, "", true)
		return

	# Nivel 3 = ataque en curso (tijeras de la abuela, táser o golpe del Gólem):
	# cortamos la persecución y silenciamos la música al instante para que destaque solo el audio del golpe.
	if nivel_alerta >= 3:
		GestorMusica.establecer_persecucion(false, "", true)
		GestorMusica.establecer_silencio_evento(true)
	else:
		GestorMusica.establecer_silencio_evento(false)
		var clave_pers: String = "persecucion_golem" if numero_nivel == 4 else "persecucion_boutique"
		GestorMusica.establecer_persecucion(nivel_alerta == 2, clave_pers)

	_panel_alerta.show()
	var texto: String = texto_personalizado
	var color_borde: Color = COLOR_BORDE_TARJETA
	var color_texto: Color = COLOR_TEXTO_NORMAL

	match nivel_alerta:
		0:
			if texto == "":
				if numero_nivel == 5:
					texto = "🧹 Aspiradora: Patrullando"
				else:
					texto = "✂️ Modista: Patrullando"
			color_borde = Color(0.68, 0.48, 0.58, 0.92)
			color_texto = COLOR_TEXTO_NORMAL
		1:
			if texto == "":
				if numero_nivel == 5:
					texto = "[?] Aspiradora: Buscando..."
				else:
					texto = "[?] Modista: Buscando..."
			color_borde = COLOR_AMARILLO.darkened(0.1)
			color_texto = Color(0.58, 0.38, 0.08, 1.0)
		2:
			if texto == "":
				texto = "[!] ¡TE HA VISTO!"
			color_borde = COLOR_ROJO
			color_texto = COLOR_ROJO.darkened(0.12)
		3:
			if texto == "":
				texto = "✂️ ¡CORTANDO VESTIDO!"
			color_borde = Color(0.78, 0.16, 0.36, 1.0)
			color_texto = Color(0.68, 0.12, 0.30, 1.0)

	_etiqueta_alerta.text = texto
	_etiqueta_alerta.add_theme_color_override("font_color", color_texto)
	if _estilo_alerta != null:
		_estilo_alerta.border_color = color_borde


func _crear_panel_alerta() -> void:
	_panel_alerta = PanelContainer.new()
	_panel_alerta.name = "PanelAlertaNPC"
	_panel_alerta.anchors_preset = Control.PRESET_CENTER_TOP
	_panel_alerta.anchor_left = 0.5
	_panel_alerta.anchor_right = 0.5
	_panel_alerta.offset_left = -132.0
	_panel_alerta.offset_top = 12.0
	_panel_alerta.offset_right = 132.0
	_panel_alerta.offset_bottom = 48.0
	_panel_alerta.grow_horizontal = Control.GROW_DIRECTION_BOTH

	_estilo_alerta = StyleBoxFlat.new()
	_estilo_alerta.bg_color = Color(1.0, 0.96, 0.91, 0.95)
	_estilo_alerta.border_color = COLOR_BORDE_TARJETA
	_estilo_alerta.set_border_width_all(2)
	_estilo_alerta.set_corner_radius_all(11)
	_estilo_alerta.shadow_color = Color(0.20, 0.10, 0.15, 0.24)
	_estilo_alerta.shadow_size = 5
	_estilo_alerta.shadow_offset = Vector2(0, 2)
	_panel_alerta.add_theme_stylebox_override("panel", _estilo_alerta)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 14)
	margen.add_theme_constant_override("margin_right", 14)
	margen.add_theme_constant_override("margin_top", 6)
	margen.add_theme_constant_override("margin_bottom", 6)
	_panel_alerta.add_child(margen)

	_etiqueta_alerta = Label.new()
	_etiqueta_alerta.add_theme_font_override("font", _fuente_bold)
	_etiqueta_alerta.add_theme_font_size_override("font_size", 13)
	_etiqueta_alerta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta_alerta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	margen.add_child(_etiqueta_alerta)

	add_child(_panel_alerta)

	_panel_alerta.modulate.a = 0.0
	_panel_alerta.offset_top = -6.0
	_panel_alerta.offset_bottom = 30.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel_alerta, "offset_top", 12.0, 0.42)
	tw.tween_property(_panel_alerta, "offset_bottom", 48.0, 0.42)
	tw.tween_property(_panel_alerta, "modulate:a", 1.0, 0.30)


func restaurar_checkpoint_meta(integridad_guardada: int) -> void:
	_integridad_final_registrada = integridad_guardada
	mostrar_aviso_flotante(
		"¡Maniquí ya vestido! (%d%%) — Puerta abierta" % integridad_guardada,
		"Tu objetivo sigue guardado tras reaparecer. ¡Esquiva a la modista y sal directo por la puerta!",
		Color(0.24, 0.68, 0.40, 1.0),
		5.2
	)


func anunciar_meta_completada(integridad: int) -> void:
	_integridad_final_registrada = integridad
	mostrar_aviso_flotante(
		"¡Nivel %d completado! — Integridad: %d%%" % [numero_nivel, integridad],
		"¡La puerta de salida se ha desbloqueado! Acércate y pulsa [E] para salir.",
		Color(0.24, 0.68, 0.40, 1.0),
		7.0
	)


func mostrar_aviso_flotante(titulo: String, mensaje: String, color_borde: Color = COLOR_BORDE_TARJETA, duracion: float = 5.0) -> void:
	if aviso_flotante == null or titulo_aviso == null or texto_aviso == null:
		return

	titulo_aviso.text = titulo
	texto_aviso.text = mensaje
	if _estilo_aviso != null:
		_estilo_aviso.border_color = color_borde
	titulo_aviso.add_theme_color_override("font_color", color_borde.darkened(0.25))

	if _tween_aviso != null and _tween_aviso.is_running():
		_tween_aviso.kill()

	aviso_flotante.show()
	aviso_flotante.modulate.a = 0.0
	_tween_aviso = create_tween()
	_tween_aviso.tween_property(aviso_flotante, "modulate:a", 1.0, 0.25)
	_tween_aviso.tween_interval(duracion)
	_tween_aviso.tween_property(aviso_flotante, "modulate:a", 0.0, 0.45)
	_tween_aviso.tween_callback(aviso_flotante.hide)


func _on_integridad_cambiada(nueva_integridad: int) -> void:
	if not _barra_mostrada and nueva_integridad < 100:
		mostrar_barra_integridad()

	var recibio_dano: bool = nueva_integridad < _integridad_actual
	_integridad_actual = nueva_integridad
	_actualizar_etiqueta_porcentaje(nueva_integridad)

	if _tween_barra != null and _tween_barra.is_running():
		_tween_barra.kill()
	_tween_barra = create_tween()
	_tween_barra.set_trans(Tween.TRANS_CUBIC)
	_tween_barra.set_ease(Tween.EASE_OUT)
	_tween_barra.tween_property(barra_integridad, "value", float(nueva_integridad), 0.28)

	var color_objetivo: Color = _obtener_color_por_integridad(nueva_integridad)
	if _tween_color != null and _tween_color.is_running():
		_tween_color.kill()
	_tween_color = create_tween()
	_tween_color.tween_method(_aplicar_color_barra, _color_actual, color_objetivo, 0.28)

	if recibio_dano and _barra_mostrada:
		_sacudir_tarjeta()


func _obtener_color_por_integridad(valor: int) -> Color:
	if valor >= 80:
		return COLOR_VERDE
	elif valor >= 50:
		return COLOR_AMARILLO
	elif valor >= 25:
		return COLOR_NARANJA
	else:
		return COLOR_ROJO


func _aplicar_color_inmediato(valor: int) -> void:
	_aplicar_color_barra(_obtener_color_por_integridad(valor))


func _aplicar_color_barra(c: Color) -> void:
	_color_actual = c
	if _estilo_relleno_barra != null:
		_estilo_relleno_barra.bg_color = c
		_estilo_relleno_barra.border_color = c.lightened(0.28)
	valor_integridad.add_theme_color_override("font_color", c.darkened(0.22))


func _actualizar_etiqueta_porcentaje(valor: int) -> void:
	valor_integridad.text = "%d%%" % valor


func _sacudir_tarjeta() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(panel_integridad, "position", _pos_base_panel + Vector2(3, 0), 0.04)
	tw.tween_property(panel_integridad, "position", _pos_base_panel + Vector2(-3, 0), 0.04)
	tw.tween_property(panel_integridad, "position", _pos_base_panel + Vector2(2, 0), 0.04)
	tw.tween_property(panel_integridad, "position", _pos_base_panel, 0.04)


# ==============================================================================
# PANTALLA DE FIN DE NIVEL — ETIQUETA DE ALTA COSTURA (RANGO S / A / B / C)
# ==============================================================================

func mostrar_victoria(integridad: int = -1) -> void:
	if _victoria_mostrada:
		return
	_victoria_mostrada = true
	_invis_activa = false

	if _capa_pausa != null:
		_capa_pausa.hide()
	if aviso_flotante != null:
		aviso_flotante.hide()
	if _panel_alerta != null:
		_panel_alerta.hide()
	if _panel_fuego != null:
		_panel_fuego.hide()
	if _panel_invis != null:
		_panel_invis.hide()
	if panel_victoria != null:
		panel_victoria.hide()

	var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(ruta_nivel)
	var intentos: int = EstadoPartida.obtener_intentos(ruta_nivel)

	var integridad_viva: int = vestido.integridad if (vestido != null and "integridad" in vestido) else _integridad_actual
	var valor_final: int = integridad
	if valor_final < 0:
		# Garantiza coherencia estricta entre la barra del HUD al cruzar la salida y las estrellas/rango
		if _integridad_final_registrada >= 0:
			valor_final = mini(_integridad_final_registrada, integridad_viva)
		else:
			valor_final = integridad_viva
	valor_final = clampi(valor_final, 0, 100)

	var tex_vestido: Texture2D = null
	if vestido != null and vestido.has_method("obtener_textura_actual"):
		tex_vestido = vestido.obtener_textura_actual()
	elif datos_meta.has("textura") and datos_meta["textura"] is Texture2D:
		tex_vestido = datos_meta["textura"] as Texture2D
	if tex_vestido == null:
		tex_vestido = TEX_VESTIDO_FALLBACK

	var rango: String = EstadoPartida.calcular_rango(valor_final)
	var estrellas: int = EstadoPartida.calcular_estrellas(valor_final)
	var puntuacion: int = EstadoPartida.calcular_puntuacion(valor_final, _secreto_espejo_encontrado, intentos)

	EstadoPartida.registrar_victoria_nivel(numero_nivel, valor_final, puntuacion, rango, _secreto_espejo_encontrado)
	EstadoPartida.limpiar_muertes(ruta_nivel)

	GestorSFX.reproducir("victoria", -2.5)
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.reproducir_victoria()
	_mostrar_etiqueta_victoria_couture(valor_final, rango, estrellas, puntuacion, intentos, tex_vestido)


func _mostrar_etiqueta_victoria_couture(integridad_final: int, rango: String, estrellas: int, puntuacion: int, intentos: int, tex_vestido: Texture2D) -> void:
	if _capa_victoria_couture != null and is_instance_valid(_capa_victoria_couture):
		_capa_victoria_couture.queue_free()

	var color_rango: Color = _obtener_color_rango(rango)
	var veredicto: String = _obtener_veredicto_rango(rango)
	var nombre_cap: String = str(NOMBRES_NIVEL.get(numero_nivel, "Pasarela SHIFT"))

	_capa_victoria_couture = Control.new()
	_capa_victoria_couture.name = "VictoriaAltaCostura"
	_capa_victoria_couture.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_capa_victoria_couture)

	var velo := ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.07, 0.03, 0.11, 0.74)
	_capa_victoria_couture.add_child(velo)

	# Tarjeta principal estilo Etiqueta de Alta Costura (Crema marfil + doble ribete dorado/ciruela)
	var tarjeta := PanelContainer.new()
	tarjeta.set_anchors_preset(Control.PRESET_CENTER)
	tarjeta.offset_left = -355.0
	tarjeta.offset_right = 355.0
	tarjeta.offset_top = -246.0
	tarjeta.offset_bottom = 246.0
	tarjeta.pivot_offset = Vector2(355.0, 246.0)

	var est_card := StyleBoxFlat.new()
	est_card.bg_color = COLOR_CREMA
	est_card.border_color = color_rango
	est_card.set_border_width_all(4)
	est_card.set_corner_radius_all(22)
	est_card.shadow_color = Color(0.04, 0.01, 0.08, 0.56)
	est_card.shadow_size = 22
	est_card.shadow_offset = Vector2(0, 8)
	tarjeta.add_theme_stylebox_override("panel", est_card)
	_capa_victoria_couture.add_child(tarjeta)

	var m_ext := MarginContainer.new()
	m_ext.add_theme_constant_override("margin_left", 28)
	m_ext.add_theme_constant_override("margin_right", 28)
	m_ext.add_theme_constant_override("margin_top", 20)
	m_ext.add_theme_constant_override("margin_bottom", 22)
	tarjeta.add_child(m_ext)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	m_ext.add_child(vbox)

	# Cabecera con ojal dorado de etiqueta textil
	var lbl_eyebrow := Label.new()
	lbl_eyebrow.text = "✦  ETIQUETA DE ALTA COSTURA · NIVEL %d  ✦" % numero_nivel
	lbl_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_eyebrow.add_theme_font_override("font", _fuente_bold)
	lbl_eyebrow.add_theme_font_size_override("font_size", 12)
	lbl_eyebrow.add_theme_color_override("font_color", color_rango.darkened(0.22))
	vbox.add_child(lbl_eyebrow)

	var lbl_tit := Label.new()
	lbl_tit.text = "¡%s Completado!" % nombre_cap
	lbl_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tit.add_theme_font_override("font", _fuente_serif_bold)
	lbl_tit.add_theme_font_size_override("font_size", 30)
	lbl_tit.add_theme_color_override("font_color", Color(0.26, 0.12, 0.22, 1.0))
	vbox.add_child(lbl_tit)

	var sep_top := ColorRect.new()
	sep_top.custom_minimum_size = Vector2(0.0, 2.0)
	sep_top.color = Color(color_rango.r, color_rango.g, color_rango.b, 0.45)
	vbox.add_child(sep_top)

	# Cuerpo en dos columnas: Escaparate del vestido (izq) + Rango y desglose (der)
	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 22)
	vbox.add_child(cuerpo)

	# --- COLUMNA IZQUIERDA: Medallón con vista previa real del vestido + 3 estrellas ---
	var col_izq := VBoxContainer.new()
	col_izq.custom_minimum_size = Vector2(184.0, 0.0)
	col_izq.alignment = BoxContainer.ALIGNMENT_CENTER
	col_izq.add_theme_constant_override("separation", 10)
	cuerpo.add_child(col_izq)

	var marco_vestido := PanelContainer.new()
	marco_vestido.custom_minimum_size = Vector2(178.0, 198.0)
	var est_mv := StyleBoxFlat.new()
	est_mv.bg_color = Color(0.18, 0.09, 0.22, 0.96)
	est_mv.border_color = COLOR_ORO
	est_mv.set_border_width_all(3)
	est_mv.set_corner_radius_all(18)
	est_mv.set_content_margin_all(14.0)
	marco_vestido.add_theme_stylebox_override("panel", est_mv)
	col_izq.add_child(marco_vestido)

	var preview_vest := TextureRect.new()
	preview_vest.texture = tex_vestido
	preview_vest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_vest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco_vestido.add_child(preview_vest)

	# 3 estrellas vectoriales animadas
	var fila_estrellas := HBoxContainer.new()
	fila_estrellas.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_estrellas.add_theme_constant_override("separation", 10)
	col_izq.add_child(fila_estrellas)

	var nodos_estrellas: Array[Control] = []
	for i in range(3):
		var encendida: bool = i < estrellas
		var ic_s: IconoVectorial = IconoVectorial.crear(
			"estrella" if encendida else "estrella_vacia",
			34.0,
			COLOR_ORO.darkened(0.04) if encendida else Color(0.50, 0.44, 0.48, 1.0)
		)
		ic_s.pivot_offset = Vector2(17.0, 17.0)
		fila_estrellas.add_child(ic_s)
		if encendida:
			nodos_estrellas.append(ic_s)

	# --- COLUMNA DERECHA: Integridad + Sello de Rango S/A/B/C + Desglose de puntos ---
	var col_der := VBoxContainer.new()
	col_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_der.alignment = BoxContainer.ALIGNMENT_CENTER
	col_der.add_theme_constant_override("separation", 10)
	cuerpo.add_child(col_der)

	var fila_resumen := HBoxContainer.new()
	fila_resumen.add_theme_constant_override("separation", 14)
	col_der.add_child(fila_resumen)

	var caja_int := VBoxContainer.new()
	caja_int.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja_int.alignment = BoxContainer.ALIGNMENT_CENTER
	caja_int.add_theme_constant_override("separation", 2)
	fila_resumen.add_child(caja_int)

	var lbl_int_tit := Label.new()
	lbl_int_tit.text = "ESTADO DE LA PRENDA"
	lbl_int_tit.add_theme_font_override("font", _fuente_bold)
	lbl_int_tit.add_theme_font_size_override("font_size", 11)
	lbl_int_tit.add_theme_color_override("font_color", Color(0.54, 0.36, 0.46, 1.0))
	caja_int.add_child(lbl_int_tit)

	var lbl_int_num := Label.new()
	lbl_int_num.text = "0%"
	lbl_int_num.add_theme_font_override("font", _fuente_serif_bold)
	lbl_int_num.add_theme_font_size_override("font_size", 40)
	lbl_int_num.add_theme_color_override("font_color", _obtener_color_por_integridad(integridad_final).darkened(0.14))
	caja_int.add_child(lbl_int_num)

	var lbl_vered := Label.new()
	lbl_vered.text = "«%s»" % veredicto
	lbl_vered.add_theme_font_override("font", _fuente_serif_italic)
	lbl_vered.add_theme_font_size_override("font_size", 15)
	lbl_vered.add_theme_color_override("font_color", Color(0.34, 0.18, 0.28, 1.0))
	caja_int.add_child(lbl_vered)

	# Sello lacrado circular con letra de Rango (S / A / B / C)
	var sello_rango := PanelContainer.new()
	sello_rango.custom_minimum_size = Vector2(88.0, 88.0)
	sello_rango.pivot_offset = Vector2(44.0, 44.0)
	var est_sello := StyleBoxFlat.new()
	est_sello.bg_color = color_rango
	est_sello.border_color = Color(1.0, 0.96, 0.86, 0.95)
	est_sello.set_border_width_all(4)
	est_sello.set_corner_radius_all(44)
	est_sello.shadow_color = Color(0.12, 0.04, 0.14, 0.36)
	est_sello.shadow_size = 8
	sello_rango.add_theme_stylebox_override("panel", est_sello)
	fila_resumen.add_child(sello_rango)

	var vb_sello := VBoxContainer.new()
	vb_sello.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_sello.add_theme_constant_override("separation", -6)
	sello_rango.add_child(vb_sello)

	var lbl_r_sub := Label.new()
	lbl_r_sub.text = "RANGO"
	lbl_r_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_r_sub.add_theme_font_override("font", _fuente_bold)
	lbl_r_sub.add_theme_font_size_override("font_size", 10)
	lbl_r_sub.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90, 0.92))
	vb_sello.add_child(lbl_r_sub)

	var lbl_r_letra := Label.new()
	lbl_r_letra.text = rango
	lbl_r_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_r_letra.add_theme_font_override("font", _fuente_serif_bold)
	lbl_r_letra.add_theme_font_size_override("font_size", 42)
	lbl_r_letra.add_theme_color_override("font_color", Color.WHITE)
	vb_sello.add_child(lbl_r_letra)

	# Caja de desglose de puntuación
	var caja_pts := PanelContainer.new()
	var est_pts := StyleBoxFlat.new()
	est_pts.bg_color = Color(0.95, 0.90, 0.85, 0.95)
	est_pts.border_color = Color(0.76, 0.62, 0.68, 0.60)
	est_pts.set_border_width_all(1)
	est_pts.set_corner_radius_all(12)
	est_pts.content_margin_left = 14.0
	est_pts.content_margin_right = 14.0
	est_pts.content_margin_top = 10.0
	est_pts.content_margin_bottom = 10.0
	caja_pts.add_theme_stylebox_override("panel", est_pts)
	col_der.add_child(caja_pts)

	var vb_pts := VBoxContainer.new()
	vb_pts.add_theme_constant_override("separation", 4)
	caja_pts.add_child(vb_pts)

	vb_pts.add_child(_crear_fila_desglose("Calidad del tejido (%d%%)" % integridad_final, "+%d pts" % (integridad_final * 10), false))
	var bono_imp: int = 150 if intentos <= 1 else 0
	var txt_imp: String = "Sin caídas (1.er intento)" if intentos <= 1 else "Completado en %d intentos" % intentos
	vb_pts.add_child(_crear_fila_desglose(txt_imp, "+%d pts" % bono_imp if bono_imp > 0 else "0 pts", false))

	if _secreto_espejo_encontrado:
		vb_pts.add_child(_crear_fila_desglose("★ Secreto descubierto", "+250 pts", false, Color(0.66, 0.42, 0.06, 1.0)))

	var sep_pts := ColorRect.new()
	sep_pts.custom_minimum_size = Vector2(0.0, 1.0)
	sep_pts.color = Color(0.68, 0.52, 0.60, 0.45)
	vb_pts.add_child(sep_pts)

	vb_pts.add_child(_crear_fila_desglose("PUNTUACIÓN TOTAL", "%d pts" % puntuacion, true, Color(0.32, 0.14, 0.28, 1.0)))

	# Insignia dorada de secreto si se descubrió el Easter Egg
	if _secreto_espejo_encontrado:
		var badge_sec := PanelContainer.new()
		var est_sec := StyleBoxFlat.new()
		est_sec.bg_color = Color(1.0, 0.94, 0.76, 0.98)
		est_sec.border_color = Color(0.84, 0.60, 0.16, 0.95)
		est_sec.set_border_width_all(2)
		est_sec.set_corner_radius_all(10)
		est_sec.content_margin_left = 12.0
		est_sec.content_margin_right = 12.0
		est_sec.content_margin_top = 5.0
		est_sec.content_margin_bottom = 5.0
		badge_sec.add_theme_stylebox_override("panel", est_sec)
		col_der.add_child(badge_sec)

		var lbl_sec := Label.new()
		var nombre_badge: String = _nombre_secreto_encontrado if _nombre_secreto_encontrado != "" else "Secreto Oculto del Nivel"
		lbl_sec.text = "★  SECRETO ENCONTRADO · %s" % nombre_badge
		lbl_sec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_sec.add_theme_font_override("font", _fuente_bold)
		lbl_sec.add_theme_font_size_override("font_size", 12)
		lbl_sec.add_theme_color_override("font_color", Color(0.54, 0.34, 0.06, 1.0))
		badge_sec.add_child(lbl_sec)

	# --- BARRA DE BOTONES INFERIOR ---
	var fila_btns := HBoxContainer.new()
	fila_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_btns.add_theme_constant_override("separation", 12)
	vbox.add_child(fila_btns)

	var tiene_siguiente: bool = escena_siguiente_nivel != "" and ResourceLoader.exists(escena_siguiente_nivel)
	var texto_cta: String = "Siguiente nivel"
	var ic_cta: String = "flecha_der"
	if tiene_siguiente and escena_siguiente_nivel.contains("cinematica_boutique_taller"):
		texto_cta = "Ir al Taller de la Modista"
	elif tiene_siguiente and escena_siguiente_nivel.contains("cinematica_ascensor"):
		texto_cta = "Bajar a las Cavernas"
	elif tiene_siguiente and (escena_siguiente_nivel.contains("nivel_4") or escena_siguiente_nivel.contains("lore_santuario")):
		texto_cta = "Entrar al Santuario"
	elif tiene_siguiente and escena_siguiente_nivel.contains("cinematica_portal_gala"):
		texto_cta = "Cruzar el Portal a la Gala"
		ic_cta = "estrella"
	elif tiene_siguiente and escena_siguiente_nivel.contains("cinematica_final"):
		texto_cta = "Ir a la Gran Gala Final"
		ic_cta = "estrella"
	elif not tiene_siguiente:
		texto_cta = "Volver al Menú Principal"
		ic_cta = "estrella"

	var btn_cta := _crear_boton_estilizado(texto_cta, true, 256.0, 46.0, ic_cta)
	if tiene_siguiente:
		btn_cta.pressed.connect(_on_siguiente_nivel_pressed)
	else:
		btn_cta.pressed.connect(_volver_al_menu_principal)
	fila_btns.add_child(btn_cta)

	var btn_rep := _crear_boton_estilizado("Repetir", false, 146.0, 46.0, "reiniciar")
	btn_rep.pressed.connect(_on_reiniciar_pressed)
	fila_btns.add_child(btn_rep)

	if tiene_siguiente:
		var btn_m := _crear_boton_estilizado("Menú", false, 134.0, 46.0, "casa")
		btn_m.pressed.connect(_volver_al_menu_principal)
		fila_btns.add_child(btn_m)

	# --- ANIMACIONES COREOGRAFIADAS DE LA ETIQUETA ---
	velo.modulate.a = 0.0
	tarjeta.modulate.a = 0.0
	tarjeta.scale = Vector2(0.86, 0.86)
	sello_rango.modulate.a = 0.0
	sello_rango.scale = Vector2(2.1, 2.1)
	for st in nodos_estrellas:
		st.scale = Vector2.ZERO

	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(velo, "modulate:a", 1.0, 0.28)
	tw.tween_property(tarjeta, "modulate:a", 1.0, 0.28)
	tw.tween_property(tarjeta, "scale", Vector2.ONE, 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Conteo animado del porcentaje de integridad (0% -> integridad_final%)
	tw.tween_method(
		func(v: float) -> void: lbl_int_num.text = "%d%%" % int(round(v)),
		0.0,
		float(integridad_final),
		0.65
	).set_delay(0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Estampado del sello de Rango S/A/B/C
	tw.tween_property(sello_rango, "modulate:a", 1.0, 0.16).set_delay(0.46)
	tw.tween_property(sello_rango, "scale", Vector2.ONE, 0.36).set_delay(0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Estrellas encendiéndose en cascada
	for idx in range(nodos_estrellas.size()):
		tw.tween_property(nodos_estrellas[idx], "scale", Vector2.ONE, 0.30).set_delay(0.32 + float(idx) * 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _crear_fila_desglose(etiqueta: String, valor: String, es_total: bool, color_val: Color = Color(0.38, 0.20, 0.30, 1.0)) -> HBoxContainer:
	var fila := HBoxContainer.new()
	var l_izq := Label.new()
	l_izq.text = etiqueta
	l_izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_izq.add_theme_font_override("font", _fuente_bold if es_total else _fuente_regular)
	l_izq.add_theme_font_size_override("font_size", 15 if es_total else 13)
	l_izq.add_theme_color_override("font_color", Color(0.28, 0.14, 0.22, 1.0) if es_total else Color(0.44, 0.26, 0.34, 1.0))
	fila.add_child(l_izq)

	var l_der := Label.new()
	l_der.text = valor
	l_der.add_theme_font_override("font", _fuente_serif_bold if es_total else _fuente_bold)
	l_der.add_theme_font_size_override("font_size", 17 if es_total else 13)
	l_der.add_theme_color_override("font_color", color_val)
	fila.add_child(l_der)
	return fila


func _obtener_color_rango(rango: String) -> Color:
	match rango:
		"S":
			return Color(0.86, 0.64, 0.14, 1.0)
		"A":
			return Color(0.56, 0.30, 0.78, 1.0)
		"B":
			return Color(0.20, 0.62, 0.44, 1.0)
		_:
			return Color(0.76, 0.38, 0.22, 1.0)


func _obtener_veredicto_rango(rango: String) -> String:
	match rango:
		"S":
			return "¡Obra Maestra de Pasarela!"
		"A":
			return "Corte Impecable"
		"B":
			return "Apto para Escaparate"
		_:
			return "Superviviente de Costura"


func _crear_boton_estilizado(texto: String, primario: bool, ancho: float = 0.0, alto: float = 44.0, icono_tipo: String = "") -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(ancho, alto)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var bg_n: Color = Color(0.56, 0.28, 0.50, 1.0) if primario else Color(0.86, 0.78, 0.84, 1.0)
	var bg_h: Color = Color(0.68, 0.36, 0.60, 1.0) if primario else Color(0.92, 0.85, 0.90, 1.0)
	var bg_p: Color = Color(0.44, 0.20, 0.40, 1.0) if primario else Color(0.76, 0.66, 0.74, 1.0)
	var col_txt: Color = Color(1.0, 0.98, 0.95, 1.0) if primario else Color(0.26, 0.12, 0.22, 1.0)

	for est_nom in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = bg_h if est_nom == "hover" else (bg_p if est_nom == "pressed" else bg_n)
		st.border_color = COLOR_ORO if (primario or est_nom == "hover") else Color(0.66, 0.50, 0.60, 0.72)
		st.set_border_width_all(2 if (primario or est_nom == "hover") else 1)
		st.set_corner_radius_all(12)
		btn.add_theme_stylebox_override(est_nom, st)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 9)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	if icono_tipo != "":
		var col_ic: Color = COLOR_ORO if primario else col_txt
		hb.add_child(IconoVectorial.crear(icono_tipo, 17.0, col_ic))

	var lbl := Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", _fuente_bold)
	lbl.add_theme_font_size_override("font_size", 16 if primario else 15)
	lbl.add_theme_color_override("font_color", col_txt)
	hb.add_child(lbl)

	return btn


# ==============================================================================
# NAVEGACIÓN ENTRE ESCENAS
# ==============================================================================

func _transicionar_a(ruta_destino: String) -> void:
	if _en_transicion_escena or ruta_destino == "" or not ResourceLoader.exists(ruta_destino):
		return
	_en_transicion_escena = true

	var telon := ColorRect.new()
	telon.color = Color(0.11, 0.06, 0.15, 0.0)
	telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	telon.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(telon)

	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(telon, "color:a", 1.0, 0.26)
	await tw.finished

	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	get_tree().change_scene_to_file(ruta_destino)


func _on_siguiente_nivel_pressed() -> void:
	if escena_siguiente_nivel == "" or not ResourceLoader.exists(escena_siguiente_nivel):
		return
	GestorSFX.reproducir("boton", -4.0, 1.05)
	if boton_siguiente != null:
		boton_siguiente.disabled = true
	EstadoPartida.limpiar_muertes(escena_siguiente_nivel)
	_transicionar_a(escena_siguiente_nivel)


func _volver_al_menu_principal() -> void:
	GestorSFX.reproducir("boton", -4.5, 0.96)
	_transicionar_a(ESCENA_MENU_PRINCIPAL)


func _on_reiniciar_pressed() -> void:
	if _en_transicion_escena:
		return
	GestorSFX.reproducir("boton", -5.0, 0.95)
	var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	if ruta_nivel != "" and not EstadoPartida.tiene_meta_completada(ruta_nivel):
		EstadoPartida._semilla_procedural_por_escena.erase(ruta_nivel)
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	get_tree().reload_current_scene()
