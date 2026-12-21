extends Node2D

## Cinemática Final de SHIFT Dress: La Gran Gala de Alta Costura.
## - Desfile del vestido por la alfombra roja bajo flashes fotográficos y ovación del público.
## - Pirueta bajo los focos y salto triunfal para coronar al Maniquí Estrella en el pedestal dorado.
## - Enlaza directamente (`escena_showcase_3d`) con el Escaparate 3D 360° tras la coronación.
## - Panel final de Alta Costura con el resumen real de `EstadoPartida` (4 niveles, rangos S/A/B/C,
##   estrellas, puntuación total y secretos descubiertos).

@export_file("*.tscn") var escena_showcase_3d: String = ""

const TEX_PASARELA: Texture2D = preload("res://assets/textures/cinematica_final/pasarela_gala_final.png")
const TEX_SHEET_VESTIDO: Texture2D = preload("res://assets/textures/jugador/animaciones/vestido_sheet_100.png")
const TEX_VESTIDO_FINAL: Texture2D = preload("res://assets/textures/jugador/Vestido lavanda con lazo y volantes.png")
const TEX_MANIQUI: Texture2D = preload("res://assets/textures/comun/maniqui.png")
const SHADER_VESTIDO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")

const ESCENA_MENU: String = "res://scenes/menus/menu_principal.tscn"
const ESCENA_INICIO_HISTORIA: String = "res://scenes/cinematics/cinematica_intro_boutique.tscn"

const COLOR_CREMA := Color(0.996, 0.968, 0.925, 1.0)
const COLOR_ORO := Color(0.95, 0.78, 0.40, 1.0)
const COLOR_CIRUELA := Color(0.26, 0.12, 0.24, 1.0)

const NOMBRES_NIVELES: Array[String] = [
	"Nivel 1 · La Boutique",
	"Nivel 2 · El Taller de la Modista",
	"Nivel 3 · Cavernas de Tintes",
	"Nivel 4 · Santuario del Gólem"
]

var _camara: Camera2D = null
var _vestido: AnimatedSprite2D = null
var _maniqui_estrella: Sprite2D = null
var _vestido_en_maniqui: Sprite2D = null
var _halo_coronacion: Sprite2D = null
var _burbuja_emocion: PanelContainer = null
var _confeti: GPUParticles2D = null
var _luces_pulsantes: Array[Dictionary] = []

var _label_subtitulo: Label = null
var _lbl_saltar: Label = null
var _panel_resumen: PanelContainer = null
var _flash_pantalla: ColorRect = null
var _capa_portada_3d: Control = null
var _telon: ColorRect = null
var _precarga_3d_iniciada: bool = false

var _fuente_serif_bold: SystemFont = null
var _fuente_serif_italic: SystemFont = null
var _fuente_bold: SystemFont = null
var _fuente_reg: SystemFont = null

var _tiempo: float = 0.0
var _secuencia_terminada: bool = false
var _transicion_en_curso: bool = false
var _coronado: bool = false
var _timer_flashes: float = 0.35


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	GestorMusica.reproducir("gala_final", -9.5, 0.90)

	_inicializar_fuentes()
	_construir_escenario_pasarela()
	_construir_actores()
	_construir_confeti()
	_construir_ui_final()
	_iniciar_precarga_3d_en_segundo_plano()
	call_deferred("_reproducir_gran_final")


func _unhandled_input(event: InputEvent) -> void:
	if _transicion_en_curso:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_M:
		GestorMusica.alternar_silencio()
		get_viewport().set_input_as_handled()
		return
	if _secuencia_terminada:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		if escena_showcase_3d != "" and ResourceLoader.exists(escena_showcase_3d):
			_transicionar_a_showcase_3d()
		else:
			_mostrar_panel_resumen()


func _process(delta: float) -> void:
	_tiempo += delta
	for item in _luces_pulsantes:
		var sp: Sprite2D = item["nodo"] as Sprite2D
		if sp != null and is_instance_valid(sp):
			sp.modulate.a = clampf(
				float(item["alpha"]) + sin(_tiempo * float(item["freq"]) + float(item["fase"])) * float(item["amp"]),
				0.08,
				1.0
			)

	if _coronado and _halo_coronacion != null and is_instance_valid(_halo_coronacion):
		var pulso: float = 1.0 + 0.08 * sin(_tiempo * 3.1)
		_halo_coronacion.scale = Vector2(3.6 * pulso, 4.1 * pulso)

	# Flashes fotográficos sutiles desde el público del teatro
	_timer_flashes -= delta
	if _timer_flashes <= 0.0 and not _transicion_en_curso:
		_timer_flashes = randf_range(0.50, 1.25)
		_lanzar_flash_camara()


func _inicializar_fuentes() -> void:
	_fuente_serif_bold = _crear_fuente(["Georgia", "Palatino Linotype", "Book Antiqua", "Cambria"], 700, false)
	_fuente_serif_italic = _crear_fuente(["Palatino Linotype", "Georgia", "Book Antiqua", "Cambria"], 600, true)
	_fuente_bold = _crear_fuente(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"], 700, false)
	_fuente_reg = _crear_fuente(["Segoe UI", "Calibri", "Verdana"], 500, false)


func _crear_fuente(nombres: Array[String], peso: int, cursiva: bool) -> SystemFont:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(nombres)
	sf.font_weight = peso
	sf.font_italic = cursiva
	sf.oversampling = 0.0
	sf.hinting = TextServer.HINTING_LIGHT
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return sf


func _construir_escenario_pasarela() -> void:
	var vp_gala: Vector2 = get_viewport_rect().size
	var factor_cover: float = maxf(1.0, maxf(vp_gala.x / 1280.0, vp_gala.y / 720.0)) if vp_gala.y > 1.0 else 1.0
	_camara = Camera2D.new()
	_camara.position = Vector2(640.0, 360.0)
	_camara.zoom = Vector2(1.02, 1.02) * factor_cover
	_camara.enabled = true
	add_child(_camara)

	var fondo := Sprite2D.new()
	fondo.texture = TEX_PASARELA
	fondo.centered = false
	var sz: Vector2 = TEX_PASARELA.get_size()
	if sz.x > 0.0 and sz.y > 0.0:
		fondo.scale = Vector2(1280.0 / sz.x, 720.0 / sz.y)
	fondo.z_index = -10
	add_child(fondo)

	# Focos teatrales pulsantes sobre la alfombra roja y el pedestal circular dorado
	_anadir_luz(Vector2(420.0, 515.0), Color(1.0, 0.90, 0.62, 1.0), 360.0, 0.24, 2.4, 0.05)
	_anadir_luz(Vector2(905.0, 465.0), Color(1.0, 0.94, 0.68, 1.0), 470.0, 0.42, 3.0, 0.09)
	_anadir_luz(Vector2(905.0, 290.0), Color(0.92, 0.72, 1.0, 1.0), 360.0, 0.22, 2.1, 0.06)


func _construir_actores() -> void:
	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Halo glorioso que se enciende alrededor del pedestal al coronar el Maniquí Estrella
	_halo_coronacion = Sprite2D.new()
	_halo_coronacion.texture = _crear_textura_radial(128, Color(1.0, 0.90, 0.50, 0.66))
	_halo_coronacion.position = Vector2(905.0, 448.0)
	_halo_coronacion.scale = Vector2(0.8, 0.8)
	_halo_coronacion.modulate.a = 0.0
	_halo_coronacion.material = mat_add
	_halo_coronacion.z_index = 3
	add_child(_halo_coronacion)

	# Maniquí Estrella esperando sobre el pedestal circular dorado
	_maniqui_estrella = Sprite2D.new()
	_maniqui_estrella.texture = TEX_MANIQUI
	_maniqui_estrella.position = Vector2(905.0, 452.0)
	_maniqui_estrella.scale = Vector2(0.92, 0.92)
	_maniqui_estrella.z_index = 4
	var mat_m := ShaderMaterial.new()
	mat_m.shader = SHADER_VESTIDO
	mat_m.set_shader_parameter("color_outline", Color(1.0, 0.92, 0.52, 0.98))
	mat_m.set_shader_parameter("grosor_outline", 3.5)
	mat_m.set_shader_parameter("brillo_vestido", 1.14)
	mat_m.set_shader_parameter("intensidad_destello", 0.22)
	_maniqui_estrella.material = mat_m
	add_child(_maniqui_estrella)

	# Vestido coronado sobre el Maniquí Estrella (revelado en el clímax)
	_vestido_en_maniqui = Sprite2D.new()
	_vestido_en_maniqui.texture = TEX_VESTIDO_FINAL
	_vestido_en_maniqui.position = Vector2(905.0, 444.0)
	_vestido_en_maniqui.scale = Vector2(0.088, 0.088)
	_vestido_en_maniqui.visible = false
	_vestido_en_maniqui.z_index = 6
	var mat_vm := ShaderMaterial.new()
	mat_vm.shader = SHADER_VESTIDO
	mat_vm.set_shader_parameter("color_outline", Color(1.0, 0.96, 0.78, 0.98))
	mat_vm.set_shader_parameter("grosor_outline", 5.2)
	mat_vm.set_shader_parameter("brillo_vestido", 1.16)
	mat_vm.set_shader_parameter("saturacion_vestido", 1.16)
	mat_vm.set_shader_parameter("intensidad_destello", 0.28)
	_vestido_en_maniqui.material = mat_vm
	add_child(_vestido_en_maniqui)

	# Vestido protagonista animado recorriendo la alfombra roja
	_vestido = AnimatedSprite2D.new()
	_vestido.sprite_frames = _crear_sprite_frames_vestido()
	_vestido.scale = Vector2(0.46, 0.46)
	_vestido.position = Vector2(85.0, 560.0)
	_vestido.z_index = 5
	var mat_v := ShaderMaterial.new()
	mat_v.shader = SHADER_VESTIDO
	mat_v.set_shader_parameter("color_outline", Color(1.0, 0.97, 0.85, 0.98))
	mat_v.set_shader_parameter("grosor_outline", 5.0)
	mat_v.set_shader_parameter("brillo_vestido", 1.15)
	mat_v.set_shader_parameter("saturacion_vestido", 1.18)
	mat_v.set_shader_parameter("intensidad_destello", 0.26)
	_vestido.material = mat_v
	_vestido.play("rotar")
	add_child(_vestido)

	var sombra := Sprite2D.new()
	sombra.texture = _crear_textura_radial(48, Color(0.08, 0.03, 0.10, 0.48))
	sombra.position = Vector2(0.0, 108.0)
	sombra.scale = Vector2(2.4, 0.85)
	sombra.z_index = -1
	_vestido.add_child(sombra)

	# Burbuja de estrella vectorial durante la pirueta en pasarela
	_burbuja_emocion = PanelContainer.new()
	_burbuja_emocion.position = Vector2(-26.0, -206.0)
	_burbuja_emocion.custom_minimum_size = Vector2(52.0, 52.0)
	_burbuja_emocion.pivot_offset = Vector2(26.0, 26.0)
	_burbuja_emocion.visible = false
	_burbuja_emocion.z_index = 12
	var est_em := StyleBoxFlat.new()
	est_em.bg_color = COLOR_CREMA
	est_em.border_color = COLOR_ORO
	est_em.set_border_width_all(3)
	est_em.set_corner_radius_all(26)
	_burbuja_emocion.add_theme_stylebox_override("panel", est_em)
	_vestido.add_child(_burbuja_emocion)

	var cen_em := CenterContainer.new()
	_burbuja_emocion.add_child(cen_em)
	cen_em.add_child(IconoVectorial.crear("estrella", 26.0, Color(0.86, 0.62, 0.14, 1.0)))


func _construir_confeti() -> void:
	_confeti = GPUParticles2D.new()
	_confeti.position = Vector2(640.0, -20.0)
	_confeti.emitting = false
	_confeti.amount = 96
	_confeti.lifetime = 4.4
	_confeti.texture = _crear_textura_radial(12, Color.WHITE)
	_confeti.z_index = 9
	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(640.0, 10.0, 0.0)
	mat.direction = Vector3(0.0, 1.0, 0.0)
	mat.spread = 28.0
	mat.initial_velocity_min = 90.0
	mat.initial_velocity_max = 210.0
	mat.gravity = Vector3(0.0, 48.0, 0.0)
	mat.scale_min = 0.45
	mat.scale_max = 1.05
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.70, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.88, 0.38, 1.0),
		Color(0.96, 0.58, 0.86, 1.0),
		Color(0.76, 0.60, 1.0, 0.92),
		Color(1.0, 0.96, 0.84, 0.0)
	])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	mat.color_ramp = gt
	_confeti.process_material = mat
	add_child(_confeti)


func _construir_ui_final() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)

	# Flash dorado al coronar el Maniquí Estrella
	_flash_pantalla = ColorRect.new()
	_flash_pantalla.color = Color(1.0, 0.96, 0.84, 0.0)
	_flash_pantalla.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_pantalla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_flash_pantalla)

	var barra_sup := ColorRect.new()
	barra_sup.color = Color(0.075, 0.03, 0.10, 0.92)
	barra_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra_sup.offset_bottom = 50.0
	capa.add_child(barra_sup)

	var fila_gala := HBoxContainer.new()
	fila_gala.set_anchors_preset(Control.PRESET_TOP_WIDE)
	fila_gala.offset_top = 8.0
	fila_gala.offset_bottom = 42.0
	fila_gala.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_gala.add_theme_constant_override("separation", 12)
	capa.add_child(fila_gala)

	fila_gala.add_child(IconoVectorial.crear("rombo", 12.0, COLOR_ORO))
	var lbl_gala := Label.new()
	lbl_gala.text = "GRAN GALA DE ALTA COSTURA · SHIFT DRESS"
	_aplicar_fuente(lbl_gala, 15, "bold", Color(0.98, 0.88, 0.62, 1.0))
	fila_gala.add_child(lbl_gala)
	fila_gala.add_child(IconoVectorial.crear("rombo", 12.0, COLOR_ORO))

	var barra_inf := ColorRect.new()
	barra_inf.color = Color(0.075, 0.03, 0.10, 0.94)
	barra_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra_inf.offset_top = -68.0
	capa.add_child(barra_inf)

	_label_subtitulo = Label.new()
	_label_subtitulo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_label_subtitulo.offset_top = -64.0
	_label_subtitulo.offset_bottom = -8.0
	_label_subtitulo.offset_left = 215.0
	_label_subtitulo.offset_right = -215.0
	_label_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_subtitulo.modulate.a = 0.0
	_aplicar_fuente(_label_subtitulo, 19, "reg", COLOR_CREMA)
	capa.add_child(_label_subtitulo)

	_lbl_saltar = Label.new()
	_lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lbl_saltar.offset_left = -245.0
	_lbl_saltar.offset_top = -46.0
	_lbl_saltar.offset_right = -24.0
	_lbl_saltar.offset_bottom = -18.0
	_lbl_saltar.text = "[Espacio / E] Ir al Final 3D" if (escena_showcase_3d != "" and ResourceLoader.exists(escena_showcase_3d)) else "[Espacio / E] Ver resumen"
	_lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_saltar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(_lbl_saltar, 14, "bold", Color(0.86, 0.78, 0.92, 0.86))
	capa.add_child(_lbl_saltar)

	_construir_panel_resumen(capa)

	# Portada clara champán-marfil de transición directa desde el teatro 2D
	_capa_portada_3d = Control.new()
	_capa_portada_3d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_portada_3d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_portada_3d.visible = false
	_capa_portada_3d.modulate.a = 0.0
	capa.add_child(_capa_portada_3d)

	var fondo_p3 := ColorRect.new()
	fondo_p3.color = Color(0.992, 0.962, 0.905, 1.0)
	fondo_p3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_portada_3d.add_child(fondo_p3)

	var marco_ext := Panel.new()
	marco_ext.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco_ext.offset_left = 36.0
	marco_ext.offset_top = 36.0
	marco_ext.offset_right = -36.0
	marco_ext.offset_bottom = -36.0
	var est_me := StyleBoxFlat.new()
	est_me.bg_color = Color(1.0, 0.985, 0.955, 0.45)
	est_me.border_color = Color(0.84, 0.65, 0.28, 0.72)
	est_me.set_border_width_all(2)
	est_me.set_corner_radius_all(18)
	marco_ext.add_theme_stylebox_override("panel", est_me)
	_capa_portada_3d.add_child(marco_ext)

	var marco_int := Panel.new()
	marco_int.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco_int.offset_left = 48.0
	marco_int.offset_top = 48.0
	marco_int.offset_right = -48.0
	marco_int.offset_bottom = -48.0
	var est_mi := StyleBoxFlat.new()
	est_mi.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	est_mi.border_color = Color(0.84, 0.65, 0.28, 0.36)
	est_mi.set_border_width_all(1)
	est_mi.set_corner_radius_all(12)
	marco_int.add_theme_stylebox_override("panel", est_mi)
	_capa_portada_3d.add_child(marco_int)

	var cen_p3 := CenterContainer.new()
	cen_p3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_portada_3d.add_child(cen_p3)

	var vb_p3 := VBoxContainer.new()
	vb_p3.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_p3.add_theme_constant_override("separation", 12)
	cen_p3.add_child(vb_p3)

	var fila_eye3 := HBoxContainer.new()
	fila_eye3.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_eye3.add_theme_constant_override("separation", 10)
	vb_p3.add_child(fila_eye3)
	fila_eye3.add_child(IconoVectorial.crear("rombo", 12.0, Color(0.76, 0.52, 0.14, 1.0)))
	var lbl_eye3 := Label.new()
	lbl_eye3.text = "CLÍMAX DE LA GRAN GALA  ·  ALTA COSTURA"
	_aplicar_fuente(lbl_eye3, 13, "bold", Color(0.68, 0.44, 0.12, 1.0), false)
	fila_eye3.add_child(lbl_eye3)
	fila_eye3.add_child(IconoVectorial.crear("rombo", 12.0, Color(0.76, 0.52, 0.14, 1.0)))

	var lbl_tit3 := Label.new()
	lbl_tit3.text = "SHIFT Dress · Exhibición 3D"
	lbl_tit3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(lbl_tit3, 44, "serif", Color(0.28, 0.11, 0.26, 1.0), false)
	vb_p3.add_child(lbl_tit3)

	var fila_div3 := HBoxContainer.new()
	fila_div3.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_div3.add_theme_constant_override("separation", 12)
	vb_p3.add_child(fila_div3)
	var lin_l := ColorRect.new()
	lin_l.custom_minimum_size = Vector2(120.0, 2.0)
	lin_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lin_l.color = Color(0.84, 0.64, 0.24, 0.78)
	fila_div3.add_child(lin_l)
	fila_div3.add_child(IconoVectorial.crear("estrella", 18.0, Color(0.84, 0.62, 0.18, 1.0)))
	var lin_r := ColorRect.new()
	lin_r.custom_minimum_size = Vector2(120.0, 2.0)
	lin_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lin_r.color = Color(0.84, 0.64, 0.24, 0.78)
	fila_div3.add_child(lin_r)

	var lbl_sub3 := Label.new()
	lbl_sub3.text = "«Los focos convergen en 360° sobre la obra maestra de la pasarela...»"
	lbl_sub3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(lbl_sub3, 19, "italic", Color(0.46, 0.26, 0.42, 0.95), false)
	vb_p3.add_child(lbl_sub3)

	_telon = ColorRect.new()
	_telon.color = Color(0.065, 0.024, 0.095, 1.0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_telon)


func _construir_panel_resumen(capa: CanvasLayer) -> void:
	# Tarjeta de Alta Costura situada a la izquierda para admirar el Maniquí Estrella coronado a la derecha
	_panel_resumen = PanelContainer.new()
	_panel_resumen.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_panel_resumen.offset_left = 54.0
	_panel_resumen.offset_top = -256.0
	_panel_resumen.offset_right = 636.0
	_panel_resumen.offset_bottom = 256.0
	_panel_resumen.pivot_offset = Vector2(291.0, 256.0)
	_panel_resumen.visible = false
	_panel_resumen.modulate.a = 0.0

	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.996, 0.966, 0.922, 0.97)
	est.border_color = Color(0.84, 0.64, 0.24, 0.98)
	est.set_border_width_all(3)
	est.set_corner_radius_all(20)
	est.corner_detail = 18
	est.anti_aliasing = true
	est.shadow_color = Color(0.08, 0.02, 0.14, 0.52)
	est.shadow_size = 20
	_panel_resumen.add_theme_stylebox_override("panel", est)
	capa.add_child(_panel_resumen)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 28)
	margen.add_theme_constant_override("margin_right", 28)
	margen.add_theme_constant_override("margin_top", 20)
	margen.add_theme_constant_override("margin_bottom", 20)
	_panel_resumen.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margen.add_child(vbox)

	# Recopilación real de progreso de la partida en curso desde EstadoPartida
	var resumen_global: Dictionary = EstadoPartida.obtener_resumen_final()
	var completados: int = int(resumen_global.get("completados", 0))
	var puntos_totales: int = int(resumen_global.get("puntuacion_total", 0))
	var suma_int: int = 0
	var niveles_data: Array[Dictionary] = []
	for n in range(1, 5):
		var d: Dictionary = EstadoPartida.obtener_progreso_resumen_final(n)
		niveles_data.append(d)
		if bool(d.get("completado", false)):
			suma_int += int(d.get("integridad", 0))

	var promedio: int = int(round(float(suma_int) / float(completados))) if completados > 0 else 100
	var rango_global: String = EstadoPartida.calcular_rango(promedio)
	var estrellas_global: int = EstadoPartida.calcular_estrellas(promedio)
	var veredicto_global: String = _obtener_veredicto_campana(rango_global, completados)

	# Cabecera editorial
	var fila_eye := HBoxContainer.new()
	fila_eye.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_eye.add_theme_constant_override("separation", 8)
	vbox.add_child(fila_eye)

	fila_eye.add_child(IconoVectorial.crear("rombo", 11.0, Color(0.76, 0.50, 0.14, 1.0)))
	var l_eyebrow := Label.new()
	l_eyebrow.text = "AVENTURA COMPLETADA · GALA DE ALTA COSTURA"
	_aplicar_fuente(l_eyebrow, 12, "bold", Color(0.72, 0.46, 0.12, 1.0), false)
	fila_eye.add_child(l_eyebrow)
	fila_eye.add_child(IconoVectorial.crear("rombo", 11.0, Color(0.76, 0.50, 0.14, 1.0)))

	var l_tit := Label.new()
	l_tit.text = "SHIFT Dress · Gran Final"
	l_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_tit, 30, "serif", COLOR_CIRUELA, false)
	vbox.add_child(l_tit)

	# Banner oscuro de Rango Global + 3 estrellas vectoriales
	var rango_panel := PanelContainer.new()
	var est_r := StyleBoxFlat.new()
	est_r.bg_color = Color(0.24, 0.11, 0.30, 1.0)
	est_r.border_color = COLOR_ORO
	est_r.set_border_width_all(2)
	est_r.set_corner_radius_all(14)
	rango_panel.add_theme_stylebox_override("panel", est_r)
	vbox.add_child(rango_panel)

	var rm := MarginContainer.new()
	rm.add_theme_constant_override("margin_left", 16)
	rm.add_theme_constant_override("margin_right", 16)
	rm.add_theme_constant_override("margin_top", 10)
	rm.add_theme_constant_override("margin_bottom", 10)
	rango_panel.add_child(rm)

	var hb_r := HBoxContainer.new()
	hb_r.add_theme_constant_override("separation", 14)
	hb_r.alignment = BoxContainer.ALIGNMENT_CENTER
	rm.add_child(hb_r)

	var vb_r_txt := VBoxContainer.new()
	vb_r_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_r_txt.add_theme_constant_override("separation", 2)
	hb_r.add_child(vb_r_txt)

	var l_rango := Label.new()
	if completados > 0:
		l_rango.text = "Rango Global %s  ·  %d%% de media" % [rango_global, promedio]
	else:
		l_rango.text = "Gala de Exhibición · Vista Previa"
	_aplicar_fuente(l_rango, 17, "bold", Color(1.0, 0.93, 0.68, 1.0), false)
	vb_r_txt.add_child(l_rango)

	var l_ver := Label.new()
	l_ver.text = "«%s»" % veredicto_global
	_aplicar_fuente(l_ver, 14, "italic", Color(0.94, 0.86, 0.98, 0.95), false)
	vb_r_txt.add_child(l_ver)

	var fila_est := HBoxContainer.new()
	fila_est.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_est.add_theme_constant_override("separation", 5)
	hb_r.add_child(fila_est)
	for i in range(3):
		var enc: bool = i < estrellas_global
		fila_est.add_child(IconoVectorial.crear(
			"estrella" if enc else "estrella_vacia",
			24.0,
			COLOR_ORO if enc else Color(0.56, 0.44, 0.62, 0.65)
		))

	# Caja de desglose por nivel
	var caja_niv := PanelContainer.new()
	var est_n := StyleBoxFlat.new()
	est_n.bg_color = Color(0.95, 0.90, 0.85, 0.96)
	est_n.border_color = Color(0.76, 0.62, 0.68, 0.58)
	est_n.set_border_width_all(1)
	est_n.set_corner_radius_all(12)
	est_n.content_margin_left = 14.0
	est_n.content_margin_right = 14.0
	est_n.content_margin_top = 10.0
	est_n.content_margin_bottom = 10.0
	caja_niv.add_theme_stylebox_override("panel", est_n)
	vbox.add_child(caja_niv)

	var lista_box := VBoxContainer.new()
	lista_box.add_theme_constant_override("separation", 6)
	caja_niv.add_child(lista_box)

	for i in range(4):
		var d: Dictionary = niveles_data[i]
		var comp: bool = bool(d.get("completado", false))
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)

		var l_nom := Label.new()
		l_nom.text = NOMBRES_NIVELES[i]
		l_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_aplicar_fuente(l_nom, 14, "reg", Color(0.32, 0.18, 0.28, 1.0), false)
		fila.add_child(l_nom)

		var l_val := Label.new()
		if comp:
			var rng: String = str(d.get("rango", "A"))
			var integ: int = int(d.get("integridad", 100))
			l_val.text = "%d%%  ·  Rango %s" % [integ, rng]
			_aplicar_fuente(l_val, 14, "bold", _obtener_color_rango(rng), false)
		else:
			l_val.text = "Sin registro"
			_aplicar_fuente(l_val, 13, "reg", Color(0.56, 0.44, 0.52, 0.90), false)
		fila.add_child(l_val)
		lista_box.add_child(fila)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.color = Color(0.68, 0.52, 0.60, 0.45)
	lista_box.add_child(sep)

	var fila_tot := HBoxContainer.new()
	var l_tot_k := Label.new()
	l_tot_k.text = "Puntuación acumulada (%d/4 niveles)" % completados
	l_tot_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aplicar_fuente(l_tot_k, 14, "bold", COLOR_CIRUELA, false)
	fila_tot.add_child(l_tot_k)

	var l_tot_v := Label.new()
	l_tot_v.text = "%d pts" % puntos_totales
	_aplicar_fuente(l_tot_v, 16, "serif", Color(0.46, 0.18, 0.42, 1.0), false)
	fila_tot.add_child(l_tot_v)
	lista_box.add_child(fila_tot)

	# Insignia de secretos descubiertos (Espejo de la Boutique N1 + Geoda de la Púrpura Eterna N3)
	var secretos_nombres: Array[String] = []
	if bool(niveles_data[0].get("secreto", false)):
		secretos_nombres.append("Espejo Boutique (N1)")
	if bool(niveles_data[2].get("secreto", false)):
		secretos_nombres.append("Geoda Púrpura Eterna (N3)")

	var fila_sec := HBoxContainer.new()
	fila_sec.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_sec.add_theme_constant_override("separation", 8)
	vbox.add_child(fila_sec)
	fila_sec.add_child(IconoVectorial.crear("estrella" if secretos_nombres.size() > 0 else "estrella_vacia", 17.0, Color(0.76, 0.52, 0.12, 1.0)))
	var l_sec := Label.new()
	if secretos_nombres.size() > 0:
		l_sec.text = "Secretos (%d/2): %s" % [secretos_nombres.size(), "  ·  ".join(secretos_nombres)]
	else:
		l_sec.text = "Secretos (0/2): busca el Espejo del N1 y la Geoda Cantarina del N3"
	_aplicar_fuente(l_sec, 13, "bold", Color(0.58, 0.36, 0.10, 1.0), false)
	fila_sec.add_child(l_sec)

	var l_cred := Label.new()
	l_cred.text = "Gracias por jugar a SHIFT Dress · Proyecto de Videojuegos e IA (UPM)"
	l_cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_cred, 12, "reg", Color(0.48, 0.34, 0.44, 0.90), false)
	vbox.add_child(l_cred)

	# Botones de acción Alta Costura
	var fila_btns := HBoxContainer.new()
	fila_btns.add_theme_constant_override("separation", 12)
	fila_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(fila_btns)

	var btn_rejugar := _crear_boton_couture("Jugar de nuevo", true, "reiniciar", 232.0)
	btn_rejugar.pressed.connect(_on_volver_a_jugar)
	fila_btns.add_child(btn_rejugar)

	var btn_menu := _crear_boton_couture("Menú Principal", false, "casa", 216.0)
	btn_menu.pressed.connect(_on_ir_menu)
	fila_btns.add_child(btn_menu)


func _crear_boton_couture(texto: String, primario: bool, icono: String, ancho: float) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(ancho, 46.0)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var bg_n: Color = Color(0.54, 0.26, 0.48, 1.0) if primario else Color(0.86, 0.78, 0.84, 1.0)
	var bg_h: Color = Color(0.66, 0.34, 0.58, 1.0) if primario else Color(0.92, 0.86, 0.90, 1.0)
	var bg_p: Color = Color(0.42, 0.18, 0.38, 1.0) if primario else Color(0.76, 0.66, 0.74, 1.0)
	var col_txt: Color = Color(1.0, 0.98, 0.95, 1.0) if primario else COLOR_CIRUELA

	for est_nom in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = bg_h if est_nom == "hover" else (bg_p if est_nom == "pressed" else bg_n)
		st.border_color = COLOR_ORO if (primario or est_nom == "hover") else Color(0.66, 0.50, 0.60, 0.75)
		st.set_border_width_all(2 if (primario or est_nom == "hover") else 1)
		st.set_corner_radius_all(12)
		btn.add_theme_stylebox_override(est_nom, st)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 9)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	hb.add_child(IconoVectorial.crear(icono, 17.0, COLOR_ORO if primario else col_txt))
	var lbl := Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aplicar_fuente(lbl, 16 if primario else 15, "bold", col_txt, false)
	hb.add_child(lbl)
	return btn


func _reproducir_gran_final() -> void:
	var tw_in: Tween = create_tween()
	tw_in.tween_property(_telon, "color:a", 0.0, 0.92).set_trans(Tween.TRANS_SINE)

	# ACTO 1: Desfile triunfal sobre la alfombra roja (ritmo pausado para leer cómodamente)
	_mostrar_subtitulo("Tras superar la boutique, el taller y las cavernas, el vestido llega a la Gran Gala SHIFT.")
	_vestido.play("rotar")

	var tw_waddle: Tween = create_tween()
	tw_waddle.set_loops(7)
	tw_waddle.tween_property(_vestido, "rotation", 0.14, 0.25)
	tw_waddle.tween_property(_vestido, "rotation", -0.14, 0.25)

	var tw_pasarela: Tween = create_tween()
	tw_pasarela.set_trans(Tween.TRANS_SINE)
	tw_pasarela.set_ease(Tween.EASE_IN_OUT)
	tw_pasarela.tween_property(_vestido, "position", Vector2(540.0, 520.0), 3.45)
	await tw_pasarela.finished
	if _secuencia_terminada or not is_inside_tree():
		return

	# ACTO 2: Pausa glamurosa y pirueta bajo flashes fotográficos
	tw_waddle.kill()
	_vestido.rotation = 0.0
	_vestido.play("idle")
	_mostrar_emocion(1.35)
	_mostrar_subtitulo("El teatro contiene la respiración mientras gira con elegancia bajo los focos...")
	GestorSFX.reproducir("espejo", -3.0)
	await get_tree().create_timer(0.65).timeout
	if _secuencia_terminada or not is_inside_tree():
		return

	var tw_pirueta: Tween = create_tween()
	tw_pirueta.set_trans(Tween.TRANS_BACK)
	tw_pirueta.set_ease(Tween.EASE_OUT)
	tw_pirueta.tween_property(_vestido, "rotation", TAU, 1.05)
	await tw_pirueta.finished
	_vestido.rotation = 0.0
	await get_tree().create_timer(0.75).timeout
	if _secuencia_terminada or not is_inside_tree():
		return

	# ACTO 3: Salto parabólico hacia el Maniquí Estrella sobre el pedestal dorado
	_vestido.play("mover")
	var tw_salto_x: Tween = create_tween()
	tw_salto_x.tween_property(_vestido, "position:x", 905.0, 1.18).set_trans(Tween.TRANS_SINE)
	var tw_salto_y: Tween = create_tween()
	tw_salto_y.tween_property(_vestido, "position:y", 374.0, 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_salto_y.tween_property(_vestido, "position:y", 448.0, 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw_salto_y.finished
	if _secuencia_terminada or not is_inside_tree():
		return

	# ACTO 4: Coronación del Maniquí Estrella y paso al Escaparate 3D 360°
	_coronar_maniqui_estrella()
	_mostrar_subtitulo("¡El vestido corona el Maniquí Estrella! La Gala SHIFT celebra su nueva obra maestra.")
	await get_tree().create_timer(3.25).timeout
	if _secuencia_terminada or not is_inside_tree():
		return

	if escena_showcase_3d != "" and ResourceLoader.exists(escena_showcase_3d):
		_transicionar_a_showcase_3d()
		return

	_mostrar_panel_resumen()


func _coronar_maniqui_estrella() -> void:
	if _coronado:
		return
	_coronado = true

	if _vestido != null:
		_vestido.visible = false
	if _vestido_en_maniqui != null:
		_vestido_en_maniqui.visible = true
		var esc_f: Vector2 = _vestido_en_maniqui.scale
		_vestido_en_maniqui.scale = esc_f * 1.36
		var tw_m: Tween = create_tween()
		tw_m.set_trans(Tween.TRANS_ELASTIC)
		tw_m.set_ease(Tween.EASE_OUT)
		tw_m.tween_property(_vestido_en_maniqui, "scale", esc_f, 0.68)

	if _halo_coronacion != null:
		var tw_h: Tween = create_tween()
		tw_h.set_parallel(true)
		tw_h.tween_property(_halo_coronacion, "modulate:a", 0.92, 0.45)
		tw_h.tween_property(_halo_coronacion, "scale", Vector2(3.6, 4.1), 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Onda dorada expansiva alrededor del pedestal
	var onda := Sprite2D.new()
	onda.texture = _crear_textura_radial(128, Color(1.0, 0.92, 0.56, 0.85))
	onda.position = Vector2(905.0, 448.0)
	onda.scale = Vector2(0.5, 0.5)
	onda.z_index = 7
	var mat_o := CanvasItemMaterial.new()
	mat_o.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	onda.material = mat_o
	add_child(onda)
	var tw_o: Tween = onda.create_tween()
	tw_o.set_parallel(true)
	tw_o.tween_property(onda, "scale", Vector2(5.2, 5.2), 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_o.tween_property(onda, "modulate:a", 0.0, 0.72)
	tw_o.chain().tween_callback(onda.queue_free)

	if _confeti != null:
		_confeti.emitting = true

	GestorSFX.reproducir("maniqui", -2.0)
	GestorSFX.reproducir("victoria", -2.0)

	if _flash_pantalla != null:
		_flash_pantalla.color.a = 0.62
		var tw_fl: Tween = create_tween()
		tw_fl.tween_property(_flash_pantalla, "color:a", 0.0, 0.58)

	if _camara != null:
		var tw_cam: Tween = create_tween()
		tw_cam.set_trans(Tween.TRANS_CUBIC)
		tw_cam.set_ease(Tween.EASE_OUT)
		var fc_cam: float = maxf(1.0, maxf(get_viewport_rect().size.x / 1280.0, get_viewport_rect().size.y / 720.0)) if get_viewport_rect().size.y > 1.0 else 1.0
		tw_cam.tween_property(_camara, "zoom", Vector2(1.07, 1.07) * fc_cam, 0.95)


func _mostrar_panel_resumen() -> void:
	if _secuencia_terminada:
		return
	_secuencia_terminada = true
	if not _coronado:
		_coronar_maniqui_estrella()
	if _lbl_saltar != null:
		_lbl_saltar.visible = false
	_mostrar_subtitulo("¡Enhorabuena! Has completado todos los escenarios de SHIFT Dress.")

	if _panel_resumen != null:
		_panel_resumen.visible = true
		_panel_resumen.scale = Vector2(0.92, 0.92)
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel_resumen, "modulate:a", 1.0, 0.45)
		tw.tween_property(_panel_resumen, "scale", Vector2.ONE, 0.45)


func _on_volver_a_jugar() -> void:
	if _transicion_en_curso:
		return
	_transicion_en_curso = true
	GestorSFX.reproducir("boton", -4.0, 1.05)
	EstadoPartida.reiniciar_estado_jugable()
	_cambiar_escena(ESCENA_INICIO_HISTORIA)


func _on_ir_menu() -> void:
	if _transicion_en_curso:
		return
	_transicion_en_curso = true
	GestorSFX.reproducir("boton", -4.5, 0.96)
	_cambiar_escena(ESCENA_MENU)


func _iniciar_precarga_3d_en_segundo_plano() -> void:
	if escena_showcase_3d == "" or not ResourceLoader.exists(escena_showcase_3d):
		return
	_precarga_3d_iniciada = true
	ResourceLoader.load_threaded_request(escena_showcase_3d)
	call_deferred("_precargar_mallas_vestido_incremental")


func _precargar_mallas_vestido_incremental() -> void:
	if ConstructorVestido3D.esta_precargado():
		return
	for i in range(ConstructorVestido3D.TOTAL_PASOS_PRECARGA):
		if not is_inside_tree() or _transicion_en_curso:
			return
		ConstructorVestido3D.preconstruir_paso(i)
		await get_tree().process_frame


func _transicionar_a_showcase_3d() -> void:
	if _transicion_en_curso:
		return
	_transicion_en_curso = true
	_secuencia_terminada = true

	# 1. Fundido directo desde el teatro 2D hacia la portada clara
	GestorMusica.detener(1.65)
	if _capa_portada_3d != null:
		_capa_portada_3d.visible = true
		_capa_portada_3d.modulate.a = 0.0
		var tw_claro: Tween = create_tween()
		tw_claro.tween_property(_capa_portada_3d, "modulate:a", 1.0, 0.68).set_trans(Tween.TRANS_SINE)
		await tw_claro.finished
		if not is_inside_tree():
			return

	# Aseguramos las 12 mallas 3D mientras el jugador lee la portada clara (~2.1 s)
	var t0_ms: int = Time.get_ticks_msec()
	if not ConstructorVestido3D.esta_precargado():
		for i in range(ConstructorVestido3D.TOTAL_PASOS_PRECARGA):
			ConstructorVestido3D.preconstruir_paso(i)
	if not is_inside_tree():
		return
	var trans_s: float = float(Time.get_ticks_msec() - t0_ms) / 1000.0
	var espera_portada: float = maxf(0.25, 2.05 - trans_s)
	await get_tree().create_timer(espera_portada).timeout
	if not is_inside_tree():
		return

	# 2. Fundido épico a NEGRO antes del cambio de escena (enmascara la carga D3D12 con máxima epicidad)
	GestorSFX.detener_todos()
	if _telon != null:
		_telon.color = Color(0.015, 0.008, 0.025, 0.0)
		var tw_negro: Tween = create_tween()
		tw_negro.tween_property(_telon, "color:a", 1.0, 0.78).set_trans(Tween.TRANS_SINE)
		await tw_negro.finished
	if not is_inside_tree():
		return

	if _precarga_3d_iniciada:
		var estado: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(escena_showcase_3d)
		var intentos: int = 0
		while estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS and intentos < 120 and is_inside_tree():
			await get_tree().process_frame
			estado = ResourceLoader.load_threaded_get_status(escena_showcase_3d)
			intentos += 1
		if is_inside_tree() and estado == ResourceLoader.THREAD_LOAD_LOADED:
			var escena_empaquetada: PackedScene = ResourceLoader.load_threaded_get(escena_showcase_3d) as PackedScene
			if escena_empaquetada != null:
				get_tree().change_scene_to_packed(escena_empaquetada)
				return

	if is_inside_tree() and ResourceLoader.exists(escena_showcase_3d):
		get_tree().change_scene_to_file(escena_showcase_3d)


func _cambiar_escena(ruta: String) -> void:
	_transicion_en_curso = true
	GestorSFX.detener_todos()
	_telon.color = Color(0.06, 0.03, 0.09, 0.0)
	var tw: Tween = create_tween()
	tw.tween_property(_telon, "color:a", 1.0, 0.42)
	await tw.finished
	if is_inside_tree() and ResourceLoader.exists(ruta):
		get_tree().change_scene_to_file(ruta)


func _lanzar_flash_camara() -> void:
	var sp := Sprite2D.new()
	sp.texture = _crear_textura_radial(44, Color(1.0, 0.98, 0.92, 1.0))
	sp.position = Vector2(randf_range(120.0, 1180.0), randf_range(615.0, 685.0))
	sp.scale = Vector2(0.4, 0.4)
	sp.z_index = 8
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	add_child(sp)
	var tw: Tween = sp.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "scale", Vector2(2.0, 2.0), 0.16)
	tw.tween_property(sp, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(sp.queue_free)


func _mostrar_subtitulo(texto: String) -> void:
	if _label_subtitulo == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(_label_subtitulo, "modulate:a", 0.0, 0.14)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_label_subtitulo):
			_label_subtitulo.text = texto
	)
	tw.tween_property(_label_subtitulo, "modulate:a", 1.0, 0.24)


func _mostrar_emocion(duracion: float = 0.85) -> void:
	if _burbuja_emocion == null:
		return
	_burbuja_emocion.visible = true
	_burbuja_emocion.scale = Vector2(0.2, 0.2)
	_burbuja_emocion.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_burbuja_emocion, "scale", Vector2.ONE, 0.20)
	tw.tween_interval(duracion)
	tw.tween_property(_burbuja_emocion, "modulate:a", 0.0, 0.20)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_burbuja_emocion):
			_burbuja_emocion.visible = false
	)


func _obtener_color_rango(rango: String) -> Color:
	match rango:
		"S":
			return Color(0.76, 0.52, 0.08, 1.0)
		"A":
			return Color(0.50, 0.24, 0.72, 1.0)
		"B":
			return Color(0.16, 0.56, 0.36, 1.0)
		_:
			return Color(0.72, 0.34, 0.20, 1.0)


func _obtener_veredicto_campana(rango: String, completados: int) -> String:
	if completados <= 0:
		return "El vestido brilla en el pedestal dorado de la Gran Gala."
	match rango:
		"S":
			return "Obra Maestra de Alta Costura — Estrella de la Pasarela"
		"A":
			return "Elegancia Impecable — Ovación en Primera Fila"
		"B":
			return "Apto para Escaparate — Estilo con Carácter"
		_:
			return "Superviviente de Costura — Llegó contra todo pronóstico"


func _crear_sprite_frames_vestido() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var anims: Array[Dictionary] = [
		{"nombre": "idle", "fila": 0, "fps": 5.2, "orden": [0, 1, 2, 3, 2, 1]},
		{"nombre": "mover", "fila": 1, "fps": 9.0, "orden": [0, 1, 2, 3]},
		{"nombre": "rotar", "fila": 2, "fps": 10.2, "orden": [0, 1, 2, 3]}
	]
	for a in anims:
		var nom: String = String(a["nombre"])
		var fila: int = int(a["fila"])
		sf.add_animation(nom)
		sf.set_animation_speed(nom, float(a["fps"]))
		sf.set_animation_loop(nom, true)
		var orden: Array = a["orden"] as Array
		for col in orden:
			var atlas := AtlasTexture.new()
			atlas.atlas = TEX_SHEET_VESTIDO
			atlas.region = Rect2(int(col) * 192, fila * 288, 192, 288)
			sf.add_frame(nom, atlas)
	return sf


func _anadir_luz(pos: Vector2, color_luz: Color, diametro: float, alpha_base: float, freq: float, amp: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _crear_textura_radial(96, color_luz)
	sp.position = pos
	sp.scale = Vector2(diametro / 96.0, diametro / 96.0)
	sp.modulate.a = alpha_base
	sp.z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	add_child(sp)
	_luces_pulsantes.append({"nodo": sp, "alpha": alpha_base, "freq": freq, "fase": randf() * TAU, "amp": amp})
	return sp


func _crear_textura_radial(tam: int, color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	g.colors = PackedColorArray([
		Color(color.r, color.g, color.b, color.a),
		Color(color.r, color.g, color.b, color.a * 0.32),
		Color(color.r, color.g, color.b, 0.0)
	])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	return gt


func _aplicar_fuente(lbl: Label, tam: int, rol: String, color: Color, con_sombra: bool = true) -> void:
	match rol:
		"serif":
			lbl.add_theme_font_override("font", _fuente_serif_bold)
		"italic":
			lbl.add_theme_font_override("font", _fuente_serif_italic)
		"bold":
			lbl.add_theme_font_override("font", _fuente_bold)
		_:
			lbl.add_theme_font_override("font", _fuente_reg)
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", color)
	if con_sombra:
		lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.01, 0.06, 0.90))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
