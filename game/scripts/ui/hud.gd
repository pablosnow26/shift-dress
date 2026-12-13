extends CanvasLayer

## Colores progresivos de la barra de integridad (verde -> amarillo -> naranja -> rojo)
const COLOR_VERDE := Color(0.28, 0.72, 0.42, 1.0)
const COLOR_AMARILLO := Color(0.92, 0.76, 0.18, 1.0)
const COLOR_NARANJA := Color(0.92, 0.48, 0.16, 1.0)
const COLOR_ROJO := Color(0.84, 0.22, 0.24, 1.0)

const COLOR_TEXTO_NORMAL := Color(0.36, 0.18, 0.27, 1.0)
const COLOR_BORDE_TARJETA := Color(0.68, 0.48, 0.58, 0.92)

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

var _estilo_tarjeta: StyleBoxFlat = null
var _estilo_fondo_barra: StyleBoxFlat = null
var _estilo_relleno_barra: StyleBoxFlat = null
var _estilo_aviso: StyleBoxFlat = null
var _estilo_alerta: StyleBoxFlat = null

var _panel_alerta: PanelContainer = null
var _etiqueta_alerta: Label = null
var _nivel_alerta_actual: int = -1

var _integridad_actual: int = 100
var _integridad_final_registrada: int = -1
var _color_actual: Color = COLOR_VERDE
var _barra_mostrada: bool = false
var _tutorial_charco_mostrado: bool = false
var _tutorial_jabon_mostrado: bool = false
var _tutorial_manantial_mostrado: bool = false
var _tutorial_pincho_mostrado: bool = false
var _tutorial_enemigo_mostrado: bool = false
var _tutorial_segurata_mostrado: bool = false
var _secreto_espejo_encontrado: bool = false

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

	if boton_siguiente != null:
		var tiene_siguiente: bool = escena_siguiente_nivel != ""
		boton_siguiente.disabled = not tiene_siguiente
		if tiene_siguiente and escena_siguiente_nivel.contains("cinematica_ascensor"):
			boton_siguiente.text = "Bajar a las Cavernas"
		elif not tiene_siguiente and numero_nivel >= 3:
			boton_siguiente.text = "¡Demo completada!"
		elif not tiene_siguiente and numero_nivel >= 2:
			boton_siguiente.text = "¡Demo completada!"
		if not boton_siguiente.pressed.is_connected(_on_siguiente_nivel_pressed):
			boton_siguiente.pressed.connect(_on_siguiente_nivel_pressed)

	# La barra de integridad empieza oculta para lucir el probador y aparece con animación al salir
	panel_integridad.hide()
	panel_integridad.modulate.a = 0.0

	if aviso_flotante != null:
		aviso_flotante.hide()
		aviso_flotante.modulate.a = 0.0

	_configurar_estilos_boutique()

	if vestido != null:
		_integridad_actual = vestido.integridad
		barra_integridad.value = float(_integridad_actual)
		_aplicar_color_inmediato(_integridad_actual)
		_actualizar_etiqueta_porcentaje(_integridad_actual)
		if vestido.has_signal("integridad_cambiada"):
			vestido.integridad_cambiada.connect(_on_integridad_cambiada)
		if vestido.has_signal("salio_del_probador"):
			vestido.salio_del_probador.connect(mostrar_barra_integridad)
		if vestido.has_signal("entrada_nivel_completada"):
			vestido.entrada_nivel_completada.connect(mostrar_barra_integridad)


func _configurar_estilos_boutique() -> void:
	var fuente_bold := SystemFont.new()
	fuente_bold.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	fuente_bold.font_weight = 700

	var fuente_regular := SystemFont.new()
	fuente_regular.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	fuente_regular.font_weight = 500

	# Barra de integridad compacta
	titulo_integridad.add_theme_font_override("font", fuente_bold)
	titulo_integridad.add_theme_font_size_override("font_size", 11)
	titulo_integridad.add_theme_color_override("font_color", COLOR_TEXTO_NORMAL)

	valor_integridad.add_theme_font_override("font", fuente_bold)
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

	# Banner flotante con letras ligeramente más grandes para mejor lectura (charcos, espejo, meta)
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
		titulo_aviso.add_theme_font_override("font", fuente_bold)
		titulo_aviso.add_theme_font_size_override("font_size", 17)
		titulo_aviso.add_theme_color_override("font_color", COLOR_TEXTO_NORMAL)

	if texto_aviso != null:
		texto_aviso.add_theme_font_override("font", fuente_regular)
		texto_aviso.add_theme_font_size_override("font_size", 15)
		texto_aviso.add_theme_color_override("font_color", Color(0.42, 0.24, 0.32, 1.0))

	# Tipografía boutique y estilo de insignia secreta en el panel Victoria
	if titulo_victoria != null:
		titulo_victoria.add_theme_font_override("font", fuente_bold)
	if texto_puntuacion != null:
		texto_puntuacion.add_theme_font_override("font", fuente_bold)
	if boton_siguiente != null:
		boton_siguiente.add_theme_font_override("font", fuente_bold)
		boton_siguiente.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95, 1.0))
		boton_siguiente.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
		boton_siguiente.add_theme_color_override("font_disabled_color", Color(0.55, 0.44, 0.50, 0.85))

		var estilo_sig_hover := StyleBoxFlat.new()
		estilo_sig_hover.bg_color = Color(0.74, 0.46, 0.60, 1.0)
		estilo_sig_hover.set_corner_radius_all(10)
		boton_siguiente.add_theme_stylebox_override("hover", estilo_sig_hover)

		var estilo_sig_pressed := StyleBoxFlat.new()
		estilo_sig_pressed.bg_color = Color(0.56, 0.33, 0.45, 1.0)
		estilo_sig_pressed.set_corner_radius_all(10)
		boton_siguiente.add_theme_stylebox_override("pressed", estilo_sig_pressed)

		var estilo_sig_disabled := StyleBoxFlat.new()
		estilo_sig_disabled.bg_color = Color(0.88, 0.82, 0.84, 0.85)
		estilo_sig_disabled.set_corner_radius_all(10)
		boton_siguiente.add_theme_stylebox_override("disabled", estilo_sig_disabled)
	if boton_reiniciar != null:
		boton_reiniciar.add_theme_font_override("font", fuente_bold)
	if insignia_secreto != null:
		var estilo_insignia := StyleBoxFlat.new()
		estilo_insignia.bg_color = Color(1.0, 0.95, 0.80, 0.95)
		estilo_insignia.border_color = Color(0.84, 0.61, 0.18, 0.9)
		estilo_insignia.set_border_width_all(2)
		estilo_insignia.set_corner_radius_all(12)
		insignia_secreto.add_theme_stylebox_override("panel", estilo_insignia)
	if texto_secreto != null:
		texto_secreto.add_theme_font_override("font", fuente_bold)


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


func _unhandled_input(event: InputEvent) -> void:
	var pulsa_reiniciar: bool = InputMap.has_action(&"reiniciar") and event.is_action_pressed(&"reiniciar")
	if pulsa_reiniciar:
		_on_reiniciar_pressed()


## Aviso tutorial único al acercarse por primera vez a un charco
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


func registrar_secreto_espejo() -> void:
	_secreto_espejo_encontrado = true


## Aviso tutorial único al acercarse por primera vez a una pastilla de jabón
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


## Aviso tutorial único al acercarse por primera vez a un frasco de agua de manantial (Nivel 3)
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


## Aviso tutorial único al acercarse por primera vez a los pinchos de la caverna (Nivel 3)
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


## Aviso al reaparecer tras haber muerto en el nivel (Opción A: 60% de integridad inicial)
func mostrar_aviso_respawn_penalizado(integridad_inicial: int, intento: int) -> void:
	mostrar_aviso_flotante(
		"¡Intento #%d! — Integridad inicial: %d%%" % [intento, integridad_inicial],
		"Tras perder, vuelves a empezar con el vestido tocado. ¡Aprovecha los jabones y la limpieza!",
		Color(0.90, 0.50, 0.16, 1.0),
		4.5
	)


## Aviso tutorial único en niveles con enemigo de tijeras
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


## Aviso tutorial único en la Zona 2 con el Segurata con Linterna y Táser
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


## Crea o actualiza la tarjeta superior derecha de estado del enemigo (solo en niveles con IA)
func actualizar_alerta_enemigo(nivel_alerta: int, texto_personalizado: String = "") -> void:
	if _panel_alerta == null:
		_crear_panel_alerta()

	if _nivel_alerta_actual == nivel_alerta and texto_personalizado == "":
		return
	_nivel_alerta_actual = nivel_alerta

	if panel_victoria.visible:
		_panel_alerta.hide()
		return

	_panel_alerta.show()
	var texto: String = texto_personalizado
	var color_borde: Color = COLOR_BORDE_TARJETA
	var color_texto: Color = COLOR_TEXTO_NORMAL

	match nivel_alerta:
		0:
			if texto == "":
				texto = "✂️ Modista: Patrullando"
			color_borde = Color(0.68, 0.48, 0.58, 0.92)
			color_texto = COLOR_TEXTO_NORMAL
		1:
			if texto == "":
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
	# Centrado arriba para no solaparse ni con Integridad (arriba-izq) ni con Limpieza (arriba-der)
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
	var fuente_bold := SystemFont.new()
	fuente_bold.font_names = PackedStringArray(["Trebuchet MS", "Segoe UI", "Verdana"])
	fuente_bold.font_weight = 700
	_etiqueta_alerta.add_theme_font_override("font", fuente_bold)
	_etiqueta_alerta.add_theme_font_size_override("font_size", 13)
	_etiqueta_alerta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta_alerta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	margen.add_child(_etiqueta_alerta)

	add_child(_panel_alerta)

	# Animación sutil de aparición acorde a la barra de integridad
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


## Restaura el estado del HUD cuando el jugador reaparece con el maniquí ya completado (checkpoint)
func restaurar_checkpoint_meta(integridad_guardada: int) -> void:
	_integridad_final_registrada = integridad_guardada
	mostrar_aviso_flotante(
		"¡Maniquí ya vestido! (%d%%) — Puerta abierta" % integridad_guardada,
		"Tu objetivo sigue guardado tras reaparecer. ¡Esquiva a la modista y sal directo por la puerta!",
		Color(0.24, 0.68, 0.40, 1.0),
		5.2
	)


## Aviso no pausante al vestir el maniquí: celebra el hito y dirige al jugador a la puerta de salida
func anunciar_meta_completada(integridad: int) -> void:
	_integridad_final_registrada = integridad
	mostrar_aviso_flotante(
		"¡Nivel %d completado! — Integridad: %d%%" % [numero_nivel, integridad],
		"¡La puerta de salida debajo del maniquí se ha desbloqueado! Acércate y pulsa [E] para salir.",
		Color(0.24, 0.68, 0.40, 1.0),
		7.0
	)


## Banner boutique reutilizable en la parte inferior (no pausa ni tapa al jugador)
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


func mostrar_victoria(integridad: int = -1) -> void:
	if aviso_flotante != null:
		aviso_flotante.hide()
	if _panel_alerta != null:
		_panel_alerta.hide()
	var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	EstadoPartida.limpiar_muertes(ruta_nivel)
	if titulo_victoria != null:
		titulo_victoria.text = "¡Nivel %d completado!" % numero_nivel
	var valor_final: int = integridad if integridad >= 0 else (_integridad_final_registrada if _integridad_final_registrada >= 0 else _integridad_actual)
	texto_puntuacion.text = "Integridad final: " + str(valor_final) + "%"
	if insignia_secreto != null:
		insignia_secreto.visible = _secreto_espejo_encontrado
	GestorSFX.reproducir("victoria", -2.5)
	panel_victoria.show()


func _on_siguiente_nivel_pressed() -> void:
	if escena_siguiente_nivel == "" or not ResourceLoader.exists(escena_siguiente_nivel):
		return
	GestorSFX.reproducir("boton", -4.0, 1.05)
	if boton_siguiente != null:
		boton_siguiente.disabled = true
	EstadoPartida.limpiar_muertes(escena_siguiente_nivel)

	# Transición suave tipo telón boutique hacia la puerta de entrada del siguiente nivel
	var telon := ColorRect.new()
	telon.color = Color(0.145, 0.110, 0.094, 0.0)
	telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	telon.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(telon)

	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(telon, "color:a", 1.0, 0.25)
	await tw.finished

	get_tree().paused = false
	get_tree().change_scene_to_file(escena_siguiente_nivel)


func _on_reiniciar_pressed() -> void:
	GestorSFX.reproducir("boton", -5.0, 0.95)
	var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	if ruta_nivel != "" and not EstadoPartida.tiene_meta_completada(ruta_nivel):
		EstadoPartida._semilla_procedural_por_escena.erase(ruta_nivel)
	get_tree().paused = false
	get_tree().reload_current_scene()
