extends Control

## Pantalla de Título Híbrida de SHIFT Dress:
## Combina el escenario 16-bit de la Gran Pasarela de Gala (con el vestido animado y el maniquí
## estrella bajo los focos del pedestal dorado) con nuestra interfaz de Alta Costura,
## selector completo de capítulos/cinemáticas, guía de controles y Estudio de Música ampliado.

const ESCENA_INTRO_HISTORIA: String = "res://scenes/cinematics/cinematica_intro_boutique.tscn"
const SHADER_CONTORNO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")
const TEX_PASARELA: Texture2D = preload("res://assets/textures/cinematica_final/pasarela_gala_final.png")
const SHEET_VESTIDO_100: Texture2D = preload("res://assets/textures/jugador/animaciones/vestido_sheet_100.png")

const TEX_THUMB_N1: Texture2D = preload("res://assets/textures/comun/maniqui.png")
const TEX_THUMB_N2: Texture2D = preload("res://assets/textures/nivel_2_taller/modista_tijeras.png")
const TEX_THUMB_C_TALLER: Texture2D = preload("res://assets/textures/nivel_2_taller/mobiliario/mesa_maquina_coser.png")
const TEX_THUMB_C_ASC: Texture2D = preload("res://assets/textures/cinematica_ascensor/jaula_ascensor_mina.png")
const TEX_THUMB_N3: Texture2D = preload("res://assets/textures/nivel_3_caverna/mobiliario/barreno_caverna.png")
const TEX_THUMB_C_LORE: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_morado.png")
const TEX_THUMB_N4: Texture2D = preload("res://assets/textures/nivel_4_santuario/Gólem de Cristal Púrpura.png")
const TEX_THUMB_C_BACK: Texture2D = preload("res://assets/textures/nivel_5_backstage/focos_teatro.png")
const TEX_THUMB_N5: Texture2D = preload("res://assets/textures/nivel_5_backstage/abuela_aspiradora.png")

const COLOR_CREMA := Color(0.996, 0.968, 0.925, 1.0)
const COLOR_ORO := Color(0.95, 0.78, 0.42, 1.0)
const COLOR_LAVANDA := Color(0.87, 0.71, 1.0, 1.0)

var _fuente_serif_bold: SystemFont = null
var _fuente_serif_italic: SystemFont = null
var _fuente_ui_bold: SystemFont = null
var _fuente_ui_reg: SystemFont = null

var _vestido_anim: AnimatedSprite2D = null
var _halo_vestido: Sprite2D = null
var _pivote_sup: Node2D = null
var _pivote_inf: Node2D = null
var _foco_pedestal: Sprite2D = null

var _capa_modal_niveles: Control = null
var _capa_modal_controles: Control = null
var _capa_modal_musica: Control = null
var _botones_variante_musica: Dictionary = {}
var _btn_musica: Button = null
var _lbl_btn_musica: Label = null
var _ic_btn_musica: IconoVectorial = null
var _telon: ColorRect = null

var _tiempo: float = 0.0
var _en_transicion: bool = false


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	GestorMusica.reproducir("menu", -10.0, 0.85)
	_inicializar_fuentes()
	_construir_escenario_pasarela()
	_construir_interfaz_principal()
	_construir_barra_audio_superior()
	_construir_modal_selector_niveles()
	_construir_modal_controles()
	_construir_modal_estudio_musica()
	_construir_telon_entrada()


func _process(delta: float) -> void:
	_tiempo += delta
	if _vestido_anim != null:
		var onda: float = sin(_tiempo * 1.65)
		_vestido_anim.position.y = 392.0 + onda * -5.0
		_vestido_anim.rotation = sin(_tiempo * 0.95) * 0.032
		_vestido_anim.scale = Vector2(1.0 + onda * 0.014, 1.0 - onda * 0.010) * 1.02
	if _halo_vestido != null:
		var pulso: float = 0.95 + 0.07 * sin(_tiempo * 1.45)
		_halo_vestido.scale = Vector2(2.7 * pulso, 3.2 * pulso)
	if _pivote_sup != null and _pivote_inf != null:
		var fase_a: float = 0.5 + 0.5 * sin(_tiempo * 2.1)
		var fase_b: float = 0.5 + 0.5 * sin(_tiempo * 2.1 + PI)
		_pivote_sup.scale = Vector2.ONE * (0.92 + 0.18 * fase_a)
		_pivote_sup.modulate.a = 0.58 + 0.42 * fase_a
		_pivote_inf.scale = Vector2.ONE * (0.92 + 0.18 * fase_b)
		_pivote_inf.modulate.a = 0.58 + 0.42 * fase_b
	if _foco_pedestal != null:
		_foco_pedestal.modulate.a = 0.28 + 0.06 * sin(_tiempo * 1.3)


func _unhandled_input(event: InputEvent) -> void:
	if _en_transicion:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_M:
		_alternar_musica_menu()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel"):
		if (_capa_modal_niveles != null and _capa_modal_niveles.visible) or (_capa_modal_controles != null and _capa_modal_controles.visible) or (_capa_modal_musica != null and _capa_modal_musica.visible):
			_cerrar_modales()
			get_viewport().set_input_as_handled()


func _inicializar_fuentes() -> void:
	_fuente_serif_bold = _crear_fuente_nitida(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman"], 700, false)
	_fuente_serif_italic = _crear_fuente_nitida(["Palatino Linotype", "Georgia", "Book Antiqua", "Times New Roman"], 700, true)
	_fuente_ui_bold = _crear_fuente_nitida(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"], 700, false)
	_fuente_ui_reg = _crear_fuente_nitida(["Segoe UI", "Trebuchet MS", "Verdana"], 500, false)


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


func _construir_escenario_pasarela() -> void:
	# 1. Fondo real de la Gran Pasarela de Gala 16-bit cubriendo todo el teatro
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = TEX_PASARELA
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.92, 0.87, 0.94, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Degradado sutil oscuro en la mitad izquierda para que la UI tenga lectura impecable
	# dejando completamente abierta y luminosa la pasarela y el pedestal dorado a la derecha
	var vela_izq := TextureRect.new()
	vela_izq.set_anchors_preset(Control.PRESET_FULL_RECT)
	vela_izq.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vela_izq.stretch_mode = TextureRect.STRETCH_SCALE
	vela_izq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g_v := Gradient.new()
	g_v.offsets = PackedFloat32Array([0.0, 0.46, 0.72, 1.0])
	g_v.colors = PackedColorArray([
		Color(0.08, 0.03, 0.12, 0.78),
		Color(0.09, 0.04, 0.13, 0.56),
		Color(0.08, 0.03, 0.12, 0.12),
		Color(0.06, 0.02, 0.10, 0.24)
	])
	var gt_v := GradientTexture2D.new()
	gt_v.gradient = g_v
	gt_v.width = 256
	gt_v.height = 16
	gt_v.fill_from = Vector2(0.0, 0.5)
	gt_v.fill_to = Vector2(1.0, 0.5)
	vela_izq.texture = gt_v
	add_child(vela_izq)

	# 2. Escena 2D viva sobre el pedestal dorado de la pasarela (lado derecho)
	var escena_2d := Node2D.new()
	add_child(escena_2d)

	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Foco dorado cálido cayendo sobre el pedestal circular de la pasarela
	_foco_pedestal = Sprite2D.new()
	_foco_pedestal.texture = _crear_radial(160, Color(1.0, 0.90, 0.62, 0.70))
	_foco_pedestal.position = Vector2(945.0, 395.0)
	_foco_pedestal.scale = Vector2(3.4, 3.8)
	_foco_pedestal.material = mat_add
	escena_2d.add_child(_foco_pedestal)

	# Maniquí Estrella esperando sobre el pedestal dorado (centro-derecha del disco)
	var maniqui := Sprite2D.new()
	maniqui.texture = TEX_THUMB_N1
	maniqui.position = Vector2(986.0, 446.0)
	maniqui.scale = Vector2(0.86, 0.86)
	var mat_m := ShaderMaterial.new()
	mat_m.shader = SHADER_CONTORNO
	mat_m.set_shader_parameter("color_outline", Color(1.0, 0.90, 0.48, 0.92))
	mat_m.set_shader_parameter("grosor_outline", 3.0)
	mat_m.set_shader_parameter("velocidad_pulso", 1.8)
	mat_m.set_shader_parameter("intensidad_pulso", 0.18)
	mat_m.set_shader_parameter("brillo_vestido", 1.12)
	mat_m.set_shader_parameter("saturacion_vestido", 1.10)
	mat_m.set_shader_parameter("intensidad_destello", 0.18)
	mat_m.set_shader_parameter("velocidad_destello", 0.4)
	mat_m.set_shader_parameter("color_flash", Color.WHITE)
	mat_m.set_shader_parameter("cantidad_flash", 0.0)
	maniqui.material = mat_m
	escena_2d.add_child(maniqui)

	# Sombra de contacto + Halo detrás del vestido protagonista sobre el pedestal dorado
	var sombra_v := Sprite2D.new()
	sombra_v.texture = _crear_radial(96, Color(0.05, 0.02, 0.08, 0.56))
	sombra_v.position = Vector2(842.0, 512.0)
	sombra_v.scale = Vector2(1.75, 0.42)
	escena_2d.add_child(sombra_v)

	_halo_vestido = Sprite2D.new()
	_halo_vestido.texture = _crear_radial(128, Color(0.96, 0.82, 1.0, 0.54))
	_halo_vestido.position = Vector2(842.0, 396.0)
	_halo_vestido.scale = Vector2(2.7, 3.2)
	_halo_vestido.material = mat_add
	escena_2d.add_child(_halo_vestido)

	# Shift Dress protagonista animado en ciclo fluido ida-y-vuelta sobre el pedestal
	_vestido_anim = AnimatedSprite2D.new()
	_vestido_anim.sprite_frames = _crear_frames_vestido()
	_vestido_anim.play("idle")
	_vestido_anim.position = Vector2(842.0, 392.0)
	_vestido_anim.scale = Vector2(1.02, 1.02)
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = SHADER_CONTORNO
	sh_mat.set_shader_parameter("color_outline", Color(1.0, 0.96, 0.88, 0.96))
	sh_mat.set_shader_parameter("grosor_outline", 3.2)
	sh_mat.set_shader_parameter("velocidad_pulso", 1.6)
	sh_mat.set_shader_parameter("intensidad_pulso", 0.18)
	sh_mat.set_shader_parameter("brillo_vestido", 1.15)
	sh_mat.set_shader_parameter("saturacion_vestido", 1.14)
	sh_mat.set_shader_parameter("intensidad_destello", 0.22)
	sh_mat.set_shader_parameter("velocidad_destello", 0.42)
	sh_mat.set_shader_parameter("color_flash", Color.WHITE)
	sh_mat.set_shader_parameter("cantidad_flash", 0.0)
	_vestido_anim.material = sh_mat
	escena_2d.add_child(_vestido_anim)

	# Flechas geométricas sutiles de pivote junto al vestido protagonista
	_pivote_sup = _crear_marcador_pivote(true, Vector2(842.0, 268.0), COLOR_ORO)
	escena_2d.add_child(_pivote_sup)
	_pivote_inf = _crear_marcador_pivote(false, Vector2(842.0, 514.0), COLOR_LAVANDA)
	escena_2d.add_child(_pivote_inf)

	# Partículas doradas y lavanda flotando por el teatro de la Gala
	var particulas := GPUParticles2D.new()
	particulas.position = Vector2(640.0, 360.0)
	particulas.amount = 44
	particulas.lifetime = 4.6
	particulas.texture = _crear_radial(14, Color.WHITE)
	var pmat := ParticleProcessMaterial.new()
	pmat.particle_flag_disable_z = true
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(620.0, 340.0, 0.0)
	pmat.direction = Vector3(0.0, -1.0, 0.0)
	pmat.spread = 28.0
	pmat.initial_velocity_min = 10.0
	pmat.initial_velocity_max = 26.0
	pmat.gravity = Vector3.ZERO
	pmat.scale_min = 0.22
	pmat.scale_max = 0.65
	var pg := Gradient.new()
	pg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	pg.colors = PackedColorArray([
		Color(1.0, 0.88, 0.54, 0.0),
		Color(1.0, 0.90, 0.66, 0.65),
		Color(0.88, 0.64, 1.0, 0.0)
	])
	var pgt := GradientTexture1D.new()
	pgt.gradient = pg
	pmat.color_ramp = pgt
	particulas.process_material = pmat
	escena_2d.add_child(particulas)


func _construir_interfaz_principal() -> void:
	# Tarjeta de Alta Costura translúcida a la izquierda (deja lucir toda la pasarela a la derecha)
	var panel_izq := PanelContainer.new()
	panel_izq.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel_izq.offset_left = 54.0
	panel_izq.offset_right = 594.0
	panel_izq.offset_top = -312.0
	panel_izq.offset_bottom = 294.0
	var est_p := StyleBoxFlat.new()
	est_p.bg_color = Color(0.11, 0.05, 0.16, 0.88)
	est_p.border_color = Color(0.95, 0.78, 0.42, 0.84)
	est_p.set_border_width_all(2)
	est_p.set_corner_radius_all(22)
	est_p.corner_detail = 20
	est_p.anti_aliasing = true
	est_p.shadow_color = Color(0.02, 0.01, 0.06, 0.62)
	est_p.shadow_size = 20
	panel_izq.add_theme_stylebox_override("panel", est_p)
	add_child(panel_izq)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 34)
	m.add_theme_constant_override("margin_right", 34)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 22)
	panel_izq.add_child(m)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 11)
	m.add_child(col)

	# Píldora superior de colección
	var cont_eyebrow := CenterContainer.new()
	col.add_child(cont_eyebrow)
	var pill_eye := PanelContainer.new()
	var est_eye := StyleBoxFlat.new()
	est_eye.bg_color = Color(0.24, 0.11, 0.28, 0.90)
	est_eye.border_color = Color(0.95, 0.78, 0.42, 0.74)
	est_eye.set_border_width_all(1)
	est_eye.set_corner_radius_all(16)
	est_eye.content_margin_left = 16.0
	est_eye.content_margin_right = 16.0
	est_eye.content_margin_top = 5.0
	est_eye.content_margin_bottom = 5.0
	pill_eye.add_theme_stylebox_override("panel", est_eye)
	cont_eyebrow.add_child(pill_eye)

	var hb_eye := HBoxContainer.new()
	hb_eye.add_theme_constant_override("separation", 9)
	pill_eye.add_child(hb_eye)
	hb_eye.add_child(IconoVectorial.crear("rombo", 12.0, COLOR_ORO))
	var lbl_eye := Label.new()
	lbl_eye.text = "GRAN GALA ALTA COSTURA · SHIFT"
	lbl_eye.add_theme_font_override("font", _fuente_ui_bold)
	lbl_eye.add_theme_font_size_override("font_size", 13)
	lbl_eye.add_theme_color_override("font_color", COLOR_ORO)
	hb_eye.add_child(lbl_eye)
	hb_eye.add_child(IconoVectorial.crear("rombo", 12.0, COLOR_ORO))

	# Logotipo SHIFT DRESS
	var caja_logo := VBoxContainer.new()
	caja_logo.add_theme_constant_override("separation", -8)
	col.add_child(caja_logo)

	var lbl_shift := Label.new()
	lbl_shift.text = "SHIFT"
	lbl_shift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_shift.add_theme_font_override("font", _fuente_serif_bold)
	lbl_shift.add_theme_font_size_override("font_size", 82)
	lbl_shift.add_theme_color_override("font_color", COLOR_CREMA)
	lbl_shift.add_theme_color_override("font_shadow_color", Color(0.38, 0.12, 0.30, 0.90))
	lbl_shift.add_theme_constant_override("shadow_offset_x", 0)
	lbl_shift.add_theme_constant_override("shadow_offset_y", 4)
	caja_logo.add_child(lbl_shift)

	var lbl_dress := Label.new()
	lbl_dress.text = "—  DRESS  —"
	lbl_dress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_dress.add_theme_font_override("font", _fuente_serif_italic)
	lbl_dress.add_theme_font_size_override("font_size", 40)
	lbl_dress.add_theme_color_override("font_color", COLOR_LAVANDA)
	lbl_dress.add_theme_color_override("font_shadow_color", Color(0.12, 0.04, 0.20, 0.92))
	lbl_dress.add_theme_constant_override("shadow_offset_x", 0)
	lbl_dress.add_theme_constant_override("shadow_offset_y", 3)
	caja_logo.add_child(lbl_dress)

	var lbl_sub := Label.new()
	lbl_sub.text = "Gira en zig-zag, esquiva peligros y brilla en la Gran Pasarela"
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.add_theme_font_override("font", _fuente_serif_italic)
	lbl_sub.add_theme_font_size_override("font_size", 17)
	lbl_sub.add_theme_color_override("font_color", Color(0.96, 0.90, 0.86, 0.92))
	col.add_child(lbl_sub)

	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0.0, 4.0)
	col.add_child(esp)

	# 4 Botones de navegación con iconos vectoriales
	var btn_jugar := _crear_boton_couture("JUGAR HISTORIA", "play", true, 0.0, 56.0)
	btn_jugar.pressed.connect(_on_jugar_historia)
	col.add_child(btn_jugar)

	var btn_niveles := _crear_boton_couture("SELECCIÓN DE CAPÍTULOS", "rombo", false, 0.0, 50.0)
	btn_niveles.pressed.connect(_abrir_modal_niveles)
	col.add_child(btn_niveles)

	var btn_controles := _crear_boton_couture("CÓMO JUGAR Y CONTROLES", "interrogacion", false, 0.0, 50.0)
	btn_controles.pressed.connect(_abrir_modal_controles)
	col.add_child(btn_controles)

	var wrap_salir := CenterContainer.new()
	col.add_child(wrap_salir)
	var btn_salir := _crear_boton_couture("SALIR AL ESCRITORIO", "cerrar", false, 260.0, 40.0, true)
	btn_salir.pressed.connect(_on_salir_pressed)
	wrap_salir.add_child(btn_salir)

	# Resumen de progreso guardado
	var resumen: Dictionary = EstadoPartida.obtener_resumen_global()
	var barra_prog := PanelContainer.new()
	var est_pr := StyleBoxFlat.new()
	est_pr.bg_color = Color(0.08, 0.04, 0.13, 0.78)
	est_pr.border_color = Color(0.78, 0.60, 0.90, 0.42)
	est_pr.set_border_width_all(1)
	est_pr.set_corner_radius_all(11)
	est_pr.content_margin_left = 14.0
	est_pr.content_margin_right = 14.0
	est_pr.content_margin_top = 7.0
	est_pr.content_margin_bottom = 7.0
	barra_prog.add_theme_stylebox_override("panel", est_pr)
	col.add_child(barra_prog)

	var lbl_prog := Label.new()
	lbl_prog.text = "Niveles: %d/%d   ·   Secretos: %d   ·   Puntos: %d" % [
		int(resumen.get("completados", 0)),
		int(resumen.get("total_niveles", 5)),
		int(resumen.get("secretos", 0)),
		int(resumen.get("puntuacion_total", 0))
	]
	lbl_prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_prog.add_theme_font_override("font", _fuente_ui_bold)
	lbl_prog.add_theme_font_size_override("font_size", 14)
	lbl_prog.add_theme_color_override("font_color", Color(0.95, 0.90, 0.97, 0.92))
	barra_prog.add_child(lbl_prog)

	# Pie de página elegante con leyenda de controles de pasarela
	var lbl_footer := Label.new()
	lbl_footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_footer.offset_top = -34.0
	lbl_footer.offset_bottom = -12.0
	lbl_footer.text = "SHIFT Dress · ETSI Sistemas Informáticos (UPM)   |   [Esc] Pausa  ·  [M] Música  ·  [F3] Visor NavMesh IA"
	lbl_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_footer.add_theme_font_override("font", _fuente_ui_bold)
	lbl_footer.add_theme_font_size_override("font_size", 12)
	lbl_footer.add_theme_color_override("font_color", Color(0.96, 0.92, 0.96, 0.80))
	lbl_footer.add_theme_color_override("font_shadow_color", Color(0.03, 0.01, 0.06, 0.92))
	lbl_footer.add_theme_constant_override("shadow_offset_y", 1)
	add_child(lbl_footer)


func _construir_barra_audio_superior() -> void:
	var barra_top := HBoxContainer.new()
	barra_top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	barra_top.offset_left = -394.0
	barra_top.offset_right = -28.0
	barra_top.offset_top = 22.0
	barra_top.offset_bottom = 60.0
	barra_top.alignment = BoxContainer.ALIGNMENT_END
	barra_top.add_theme_constant_override("separation", 10)
	add_child(barra_top)

	var btn_estudio := _crear_boton_barra_audio("Estudio de Música", "rombo", 184.0)
	btn_estudio.pressed.connect(_abrir_modal_musica)
	barra_top.add_child(btn_estudio)

	_btn_musica = _crear_boton_barra_audio("Música: ON [M]", "nota", 160.0)
	for h in _btn_musica.get_children():
		if h is HBoxContainer:
			for c in h.get_children():
				if c is IconoVectorial:
					_ic_btn_musica = c as IconoVectorial
				elif c is Label:
					_lbl_btn_musica = c as Label
	_btn_musica.pressed.connect(_alternar_musica_menu)
	barra_top.add_child(_btn_musica)
	_refrescar_boton_musica()


func _crear_boton_barra_audio(texto: String, icono: String, ancho: float) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = Vector2(ancho, 38.0)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for estado in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.26, 0.14, 0.32, 0.94) if estado == "hover" else Color(0.11, 0.05, 0.17, 0.88)
		st.border_color = COLOR_ORO if estado == "hover" else Color(0.95, 0.78, 0.42, 0.68)
		st.set_border_width_all(1)
		st.set_corner_radius_all(11)
		b.add_theme_stylebox_override(estado, st)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 7)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)

	hb.add_child(IconoVectorial.crear(icono, 16.0, COLOR_ORO))
	var lbl := Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", _fuente_ui_bold)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", COLOR_CREMA)
	hb.add_child(lbl)
	return b


func _construir_modal_selector_niveles() -> void:
	_capa_modal_niveles = _crear_contenedor_modal()
	add_child(_capa_modal_niveles)

	var tarjeta := _crear_panel_modal(1140.0, 628.0)
	_capa_modal_niveles.add_child(tarjeta)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 28)
	margen.add_theme_constant_override("margin_right", 28)
	margen.add_theme_constant_override("margin_top", 22)
	margen.add_theme_constant_override("margin_bottom", 22)
	tarjeta.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margen.add_child(vbox)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	vbox.add_child(cab)

	cab.add_child(IconoVectorial.crear("rombo", 22.0, COLOR_ORO))
	var tit := Label.new()
	tit.text = "CAPÍTULOS Y CINEMÁTICAS"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_font_override("font", _fuente_serif_bold)
	tit.add_theme_font_size_override("font_size", 23)
	tit.add_theme_color_override("font_color", COLOR_ORO)
	cab.add_child(tit)

	var btn_lav := _crear_boton_couture("Lavadora", "play", false, 128.0, 40.0, true, 13)
	btn_lav.pressed.connect(func() -> void: _lanzar_escena("res://scenes/cinematics/cinematica_lavadora.tscn"))
	cab.add_child(btn_lav)

	var btn_portal := _crear_boton_couture("Portal Gala", "play", false, 138.0, 40.0, true, 13)
	btn_portal.pressed.connect(func() -> void: _lanzar_escena("res://scenes/cinematics/cinematica_portal_gala.tscn"))
	cab.add_child(btn_portal)

	var btn_3d := _crear_boton_couture("Final 3D", "estrella", true, 132.0, 40.0, true, 13)
	btn_3d.pressed.connect(func() -> void: _lanzar_escena("res://scenes/cinematics/cinematica_final_3d.tscn"))
	cab.add_child(btn_3d)

	var btn_x := _crear_boton_couture("Volver", "cerrar", false, 118.0, 40.0, true, 13)
	btn_x.pressed.connect(_cerrar_modales)
	cab.add_child(btn_x)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	var capitulos: Array[Dictionary] = [
		{
			"num": 1, "zona": "ZONA 1 · BOUTIQUE", "titulo": "Nivel 1 · La Boutique",
			"desc": "Probador, charcos, limpieza y espejo secreto.",
			"ruta": "res://scenes/levels/nivel_1.tscn", "thumb": TEX_THUMB_N1, "color": Color(0.88, 0.58, 0.72, 1.0)
		},
		{
			"num": 0, "zona": "CINEMÁTICA · ACTO II", "titulo": "Entrada al Taller",
			"desc": "Aparición de la Modista y sus tijeras.",
			"ruta": "res://scenes/cinematics/cinematica_boutique_taller.tscn", "thumb": TEX_THUMB_C_TALLER, "color": Color(0.95, 0.52, 0.62, 1.0)
		},
		{
			"num": 2, "zona": "ZONA 1 · TALLER", "titulo": "Nivel 2 · El Taller",
			"desc": "Lavadora boutique, jabones y Modista (IA).",
			"ruta": "res://scenes/levels/nivel_2.tscn", "thumb": TEX_THUMB_N2, "color": Color(0.94, 0.56, 0.62, 1.0)
		},
		{
			"num": 0, "zona": "CINEMÁTICA · MINA", "titulo": "Descenso a -80m",
			"desc": "Bajada en montacargas hacia las cavernas.",
			"ruta": "res://scenes/cinematics/cinematica_ascensor_mina.tscn", "thumb": TEX_THUMB_C_ASC, "color": Color(0.95, 0.78, 0.42, 1.0)
		},
		{
			"num": 3, "zona": "ZONA 2 · CAVERNAS", "titulo": "Nivel 3 · Cavernas",
			"desc": "Lava ardiente, geoda secreta y Segurata (IA).",
			"ruta": "res://scenes/levels/nivel_3.tscn", "thumb": TEX_THUMB_N3, "color": Color(0.48, 0.78, 0.98, 1.0)
		},
		{
			"num": 0, "zona": "CINEMÁTICA · LORE", "titulo": "Cap. IV · Santuario",
			"desc": "Los 4 cristales y el Gólem de Amatista.",
			"ruta": "res://scenes/cinematics/cinematica_lore_santuario.tscn", "thumb": TEX_THUMB_C_LORE, "color": Color(0.80, 0.56, 1.0, 1.0)
		},
		{
			"num": 4, "zona": "ZONA 2 · SANTUARIO", "titulo": "Nivel 4 · El Gólem",
			"desc": "Oscuridad, cristales, cofre 20s y Gólem (IA).",
			"ruta": "res://scenes/levels/nivel_4.tscn", "thumb": TEX_THUMB_N4, "color": Color(0.88, 0.52, 1.0, 1.0)
		},
		{
			"num": 0, "zona": "CINEMÁTICA · LORE", "titulo": "Cap. V · Bastidores",
			"desc": "Viaje desde el portal hasta la tintorería oculta.",
			"ruta": "res://scenes/cinematics/cinematica_lore_backstage.tscn", "thumb": TEX_THUMB_C_BACK, "color": Color(0.95, 0.72, 0.44, 1.0)
		},
		{
			"num": 5, "zona": "ZONA 3 · BACKSTAGE", "titulo": "Nivel 5 · Backstage",
			"desc": "Cintas, vapor rítmico, tocador secreto y Aspiradora.",
			"ruta": "res://scenes/levels/nivel_5.tscn", "thumb": TEX_THUMB_N5, "color": Color(0.92, 0.34, 0.44, 1.0)
		},
		{
			"num": 0, "zona": "GRAN FINAL · 2D + 3D", "titulo": "Gran Gala y Final 3D",
			"desc": "Desfile, coronación y Escaparate 3D 360°.",
			"ruta": "res://scenes/cinematics/cinematica_final.tscn", "thumb": TEX_PASARELA, "color": COLOR_ORO
		}
	]

	for cap in capitulos:
		grid.add_child(_crear_tarjeta_capitulo(cap))


func _crear_tarjeta_capitulo(cap: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0.0, 198.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var acento: Color = cap["color"] as Color
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.16, 0.09, 0.22, 0.96)
	est.border_color = Color(acento.r, acento.g, acento.b, 0.68)
	est.set_border_width_all(2)
	est.set_corner_radius_all(14)
	est.content_margin_left = 12.0
	est.content_margin_right = 12.0
	est.content_margin_top = 10.0
	est.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", est)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var fila_top := HBoxContainer.new()
	fila_top.add_theme_constant_override("separation", 5)
	vbox.add_child(fila_top)

	var lbl_zona := Label.new()
	lbl_zona.text = str(cap["zona"])
	lbl_zona.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_zona.add_theme_font_override("font", _fuente_ui_bold)
	lbl_zona.add_theme_font_size_override("font_size", 11)
	lbl_zona.add_theme_color_override("font_color", acento)
	fila_top.add_child(lbl_zona)

	var num: int = int(cap["num"])
	if num > 0:
		var prog: Dictionary = EstadoPartida.obtener_progreso_nivel(num)
		if bool(prog.get("completado", false)):
			var badge := Label.new()
			badge.text = "%s · %d%%" % [str(prog.get("rango", "C")), int(prog.get("integridad", 0))]
			badge.add_theme_font_override("font", _fuente_ui_bold)
			badge.add_theme_font_size_override("font_size", 12)
			badge.add_theme_color_override("font_color", COLOR_ORO)
			fila_top.add_child(badge)
			if bool(prog.get("secreto", false)):
				fila_top.add_child(IconoVectorial.crear("estrella", 14.0, COLOR_ORO))

	var fila_mid := HBoxContainer.new()
	fila_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila_mid.add_theme_constant_override("separation", 10)
	vbox.add_child(fila_mid)

	var marco_img := PanelContainer.new()
	marco_img.custom_minimum_size = Vector2(62.0, 62.0)
	var est_img := StyleBoxFlat.new()
	est_img.bg_color = Color(0.09, 0.05, 0.14, 0.94)
	est_img.border_color = Color(acento.r, acento.g, acento.b, 0.50)
	est_img.set_border_width_all(1)
	est_img.set_corner_radius_all(10)
	est_img.set_content_margin_all(5.0)
	marco_img.add_theme_stylebox_override("panel", est_img)
	fila_mid.add_child(marco_img)

	var thumb := TextureRect.new()
	thumb.texture = cap["thumb"] as Texture2D
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco_img.add_child(thumb)

	var col_txt := VBoxContainer.new()
	col_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_txt.add_theme_constant_override("separation", 3)
	fila_mid.add_child(col_txt)

	var lbl_tit := Label.new()
	lbl_tit.text = str(cap["titulo"])
	lbl_tit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_tit.add_theme_font_override("font", _fuente_serif_bold)
	lbl_tit.add_theme_font_size_override("font_size", 15)
	lbl_tit.add_theme_color_override("font_color", COLOR_CREMA)
	col_txt.add_child(lbl_tit)

	var lbl_desc := Label.new()
	lbl_desc.text = str(cap["desc"])
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_override("font", _fuente_ui_reg)
	lbl_desc.add_theme_font_size_override("font_size", 13)
	lbl_desc.add_theme_color_override("font_color", Color(0.92, 0.86, 0.94, 0.92))
	col_txt.add_child(lbl_desc)

	var ruta_escena: String = str(cap["ruta"])
	var texto_btn: String = "Jugar" if num > 0 else "Ver escena"
	var btn := _crear_boton_couture(texto_btn, "play", num > 0, 0.0, 36.0, false, 14)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(func() -> void: _lanzar_escena(ruta_escena))
	vbox.add_child(btn)

	return card


func _construir_modal_controles() -> void:
	_capa_modal_controles = _crear_contenedor_modal()
	add_child(_capa_modal_controles)

	var tarjeta := _crear_panel_modal(1060.0, 616.0)
	_capa_modal_controles.add_child(tarjeta)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 34)
	margen.add_theme_constant_override("margin_right", 34)
	margen.add_theme_constant_override("margin_top", 26)
	margen.add_theme_constant_override("margin_bottom", 26)
	tarjeta.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margen.add_child(vbox)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	vbox.add_child(cab)

	cab.add_child(IconoVectorial.crear("rombo", 22.0, COLOR_ORO))
	var tit := Label.new()
	tit.text = "MANUAL DE ALTA COSTURA Y CONTROLES"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_font_override("font", _fuente_serif_bold)
	tit.add_theme_font_size_override("font_size", 26)
	tit.add_theme_color_override("font_color", COLOR_ORO)
	cab.add_child(tit)

	var btn_x := _crear_boton_couture("Volver", "cerrar", false, 144.0, 42.0, true)
	btn_x.pressed.connect(_cerrar_modales)
	cab.add_child(btn_x)

	var columnas := HBoxContainer.new()
	columnas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columnas.add_theme_constant_override("separation", 28)
	vbox.add_child(columnas)

	var col_izq := VBoxContainer.new()
	col_izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_izq.add_theme_constant_override("separation", 13)
	columnas.add_child(col_izq)

	var sub_izq := Label.new()
	sub_izq.text = "MOVIMIENTO EN ZIG-ZAG Y ACCIONES"
	sub_izq.add_theme_font_override("font", _fuente_ui_bold)
	sub_izq.add_theme_font_size_override("font_size", 16)
	sub_izq.add_theme_color_override("font_color", COLOR_LAVANDA)
	col_izq.add_child(sub_izq)

	col_izq.add_child(_crear_fila_teclas_iconos(["flecha_arriba", "flecha_abajo"], "Sujetar pivote superior (hombro) o inferior (dobladillo)."))
	col_izq.add_child(_crear_fila_teclas_iconos(["flecha_izq", "flecha_der"], "Girar sobre el pivote activo para avanzar en zig-zag."))
	col_izq.add_child(_crear_fila_tecla_texto("E", "Interactuar: limpiar vestido, vestir maniquí, puertas, pergaminos, cristales y cofre."))
	col_izq.add_child(_crear_fila_tecla_texto("Tab / V", "En el Nivel 4: consultar el mapa completo del Santuario (detiene movimiento)."))
	col_izq.add_child(_crear_fila_tecla_texto("R / Esc", "Reiniciar nivel rápidamente / Menú de pausa y control de música [M]."))

	var col_der := VBoxContainer.new()
	col_der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_der.add_theme_constant_override("separation", 14)
	columnas.add_child(col_der)

	var sub_der := Label.new()
	sub_der.text = "REGLAS DE PASARELA Y ENEMIGOS (IA)"
	sub_der.add_theme_font_override("font", _fuente_ui_bold)
	sub_der.add_theme_font_size_override("font_size", 16)
	sub_der.add_theme_color_override("font_color", COLOR_LAVANDA)
	col_der.add_child(sub_der)

	col_der.add_child(_crear_bloque_consejo(
		"estrella",
		"Integridad y Rango S / A / B / C",
		"Llega limpio a cada maniquí y cruza la salida con alta integridad (90%+ = Rango S y 3 estrellas). ¡Busca secretos ocultos para sumar +250 pts!",
		COLOR_ORO
	))
	col_der.add_child(_crear_bloque_consejo(
		"llama",
		"Obstáculos y Remedios",
		"Jabones y manantiales curan +20%. Si pisas lava en las cavernas arderás poco a poco: ¡solo el barreño de agua apaga las llamas!",
		Color(0.98, 0.58, 0.28, 1.0)
	))
	col_der.add_child(_crear_bloque_consejo(
		"ia",
		"Atajos de Demo e Inteligencia Artificial",
		"[F2] Alternar movimiento libre de testeo.\n[F3] Activar visor NavMesh A* en tiempo real (polígonos, rutas y estados de IA).",
		Color(0.42, 0.92, 0.82, 1.0)
	))


func _construir_modal_estudio_musica() -> void:
	_capa_modal_musica = _crear_contenedor_modal()
	add_child(_capa_modal_musica)

	var tarjeta := _crear_panel_modal(1120.0, 628.0)
	_capa_modal_musica.add_child(tarjeta)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 30)
	margen.add_theme_constant_override("margin_right", 30)
	margen.add_theme_constant_override("margin_top", 22)
	margen.add_theme_constant_override("margin_bottom", 22)
	tarjeta.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margen.add_child(vbox)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	vbox.add_child(cab)

	cab.add_child(IconoVectorial.crear("nota", 24.0, COLOR_ORO))
	var tit := Label.new()
	tit.text = "ESTUDIO DE MÚSICA · PRUEBA Y ELIGE TU BANDA SONORA"
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_font_override("font", _fuente_serif_bold)
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_color", COLOR_ORO)
	cab.add_child(tit)

	var btn_x := _crear_boton_couture("Guardar y volver", "cerrar", false, 184.0, 40.0, true)
	btn_x.pressed.connect(_cerrar_modales)
	cab.add_child(btn_x)

	var sub := Label.new()
	sub.text = "Prueba todos los estilos de la banda sonora oficial. Haz clic en tu tema preferido para escucharlo y guardarlo por zona."
	sub.add_theme_font_override("font", _fuente_ui_reg)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.92, 0.86, 0.94, 0.90))
	vbox.add_child(sub)

	var zonas: Array[Dictionary] = [
		{"id": "menu", "titulo": "PORTADA", "color": COLOR_ORO},
		{"id": "boutique", "titulo": "NIVELES 1–2 · BOUTIQUE Y TALLER", "color": Color(0.94, 0.60, 0.74, 1.0)},
		{"id": "caverna", "titulo": "NIVEL 3 · CAVERNAS DE TINTES", "color": Color(0.50, 0.80, 1.0, 1.0)},
		{"id": "santuario", "titulo": "NIVEL 4 · SANTUARIO DEL GÓLEM", "color": COLOR_LAVANDA},
		{"id": "backstage", "titulo": "NIVEL 5 · BACKSTAGE DE LA GALA", "color": Color(0.92, 0.34, 0.44, 1.0)}
	]

	var scroll_zonas := ScrollContainer.new()
	scroll_zonas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_zonas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll_zonas)

	var vbox_zonas := VBoxContainer.new()
	vbox_zonas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_zonas.add_theme_constant_override("separation", 10)
	scroll_zonas.add_child(vbox_zonas)

	for z in zonas:
		var zona_id: String = str(z["id"])
		var fila := PanelContainer.new()
		var est := StyleBoxFlat.new()
		est.bg_color = Color(0.15, 0.08, 0.21, 0.92)
		est.border_color = Color((z["color"] as Color).r, (z["color"] as Color).g, (z["color"] as Color).b, 0.48)
		est.border_width_left = 4
		est.border_width_top = 1
		est.border_width_right = 1
		est.border_width_bottom = 1
		est.set_corner_radius_all(12)
		est.content_margin_left = 14.0
		est.content_margin_right = 14.0
		est.content_margin_top = 9.0
		est.content_margin_bottom = 9.0
		fila.add_theme_stylebox_override("panel", est)
		vbox_zonas.add_child(fila)

		var vb_f := VBoxContainer.new()
		vb_f.add_theme_constant_override("separation", 7)
		fila.add_child(vb_f)

		var l_z := Label.new()
		l_z.text = str(z["titulo"])
		l_z.add_theme_font_override("font", _fuente_ui_bold)
		l_z.add_theme_font_size_override("font_size", 13)
		l_z.add_theme_color_override("font_color", z["color"] as Color)
		vb_f.add_child(l_z)

		var hb_ops := HBoxContainer.new()
		hb_ops.add_theme_constant_override("separation", 10)
		vb_f.add_child(hb_ops)

		var lista_var: Array = GestorMusica.VARIANTES_POR_ZONA.get(zona_id, [])
		for v in lista_var:
			var clave_v: String = str(v["clave"])
			var b_op := Button.new()
			b_op.text = "%s\n%s" % [str(v["nombre"]), str(v["desc"])]
			b_op.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_op.custom_minimum_size = Vector2(0.0, 50.0)
			b_op.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b_op.add_theme_font_override("font", _fuente_ui_bold)
			b_op.add_theme_font_size_override("font_size", 12)
			b_op.pressed.connect(func() -> void:
				GestorMusica.seleccionar_variante_zona(zona_id, clave_v, true)
				_refrescar_botones_estudio_musica()
			)
			hb_ops.add_child(b_op)
			_botones_variante_musica[clave_v] = b_op

	# Fila extra: Cinemáticas, Persecución y Gran Gala Final
	var hb_cines := HBoxContainer.new()
	hb_cines.add_theme_constant_override("separation", 8)
	vbox.add_child(hb_cines)

	for cine_info in [
		{"clave": "prologo", "txt": "Prólogo"},
		{"clave": "cine_taller", "txt": "Cine Taller"},
		{"clave": "cine_ascensor", "txt": "Ascensor"},
		{"clave": "cine_santuario", "txt": "Lore N4"},
		{"clave": "persecucion_boutique", "txt": "Fuga Boutique"},
		{"clave": "persecucion_golem", "txt": "Fuga Gólem"},
		{"clave": "gala_final", "txt": "Gala Final"}
	]:
		var cl: String = str(cine_info["clave"])
		var bc := _crear_boton_couture(str(cine_info["txt"]), "play", false, 0.0, 36.0, true, 12)
		bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bc.pressed.connect(func() -> void: GestorMusica.reproducir(cl, -9.5, 0.35))
		hb_cines.add_child(bc)

	_refrescar_botones_estudio_musica()


func _crear_fila_teclas_iconos(iconos: Array[String], descripcion: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)

	var grupo_teclas := HBoxContainer.new()
	grupo_teclas.custom_minimum_size = Vector2(124.0, 48.0)
	grupo_teclas.alignment = BoxContainer.ALIGNMENT_CENTER
	grupo_teclas.add_theme_constant_override("separation", 8)
	fila.add_child(grupo_teclas)

	for tipo_ic in iconos:
		var cap := _crear_tecla_base(56.0, 48.0)
		cap.add_child(IconoVectorial.crear(tipo_ic, 24.0, COLOR_CREMA))
		grupo_teclas.add_child(cap)

	var lbl_d := Label.new()
	lbl_d.text = descripcion
	lbl_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_d.add_theme_font_override("font", _fuente_ui_reg)
	lbl_d.add_theme_font_size_override("font_size", 16)
	lbl_d.add_theme_color_override("font_color", Color(0.96, 0.92, 0.97, 0.96))
	fila.add_child(lbl_d)
	return fila


func _crear_fila_tecla_texto(tecla: String, descripcion: String) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)

	var cont_cap := CenterContainer.new()
	cont_cap.custom_minimum_size = Vector2(124.0, 48.0)
	fila.add_child(cont_cap)

	var cap := _crear_tecla_base(106.0 if tecla.length() > 3 else (84.0 if tecla.length() > 1 else 58.0), 48.0)
	cont_cap.add_child(cap)

	var lbl_k := Label.new()
	lbl_k.text = tecla
	lbl_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_k.add_theme_font_override("font", _fuente_ui_bold)
	lbl_k.add_theme_font_size_override("font_size", 16 if tecla.length() > 3 else 18)
	lbl_k.add_theme_color_override("font_color", COLOR_CREMA)
	cap.add_child(lbl_k)

	var lbl_d := Label.new()
	lbl_d.text = descripcion
	lbl_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_d.add_theme_font_override("font", _fuente_ui_reg)
	lbl_d.add_theme_font_size_override("font_size", 16)
	lbl_d.add_theme_color_override("font_color", Color(0.96, 0.92, 0.97, 0.96))
	fila.add_child(lbl_d)
	return fila


func _crear_tecla_base(ancho: float, alto: float) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.custom_minimum_size = Vector2(ancho, alto)
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.26, 0.14, 0.32, 1.0)
	est.border_color = COLOR_ORO
	est.set_border_width_all(2)
	est.border_width_bottom = 5
	est.set_corner_radius_all(10)
	cap.add_theme_stylebox_override("panel", est)
	return cap


func _crear_bloque_consejo(icono_tipo: String, titulo: String, cuerpo: String, acento: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.15, 0.08, 0.21, 0.94)
	est.border_color = Color(acento.r, acento.g, acento.b, 0.62)
	est.border_width_left = 5
	est.border_width_top = 1
	est.border_width_right = 1
	est.border_width_bottom = 1
	est.set_corner_radius_all(12)
	est.content_margin_left = 16.0
	est.content_margin_right = 16.0
	est.content_margin_top = 14.0
	est.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", est)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 10)
	vb.add_child(cab)

	cab.add_child(IconoVectorial.crear(icono_tipo, 22.0, acento))
	var l1 := Label.new()
	l1.text = titulo
	l1.add_theme_font_override("font", _fuente_ui_bold)
	l1.add_theme_font_size_override("font_size", 17)
	l1.add_theme_color_override("font_color", acento)
	cab.add_child(l1)

	var l2 := Label.new()
	l2.text = cuerpo
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.add_theme_font_override("font", _fuente_ui_reg)
	l2.add_theme_font_size_override("font_size", 15)
	l2.add_theme_color_override("font_color", Color(0.94, 0.90, 0.96, 0.94))
	vb.add_child(l2)
	return panel


func _crear_contenedor_modal() -> Control:
	var capa := Control.new()
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.visible = false
	var velo := ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.05, 0.02, 0.09, 0.84)
	capa.add_child(velo)
	return capa


func _crear_panel_modal(ancho: float, alto: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -ancho * 0.5
	p.offset_right = ancho * 0.5
	p.offset_top = -alto * 0.5
	p.offset_bottom = alto * 0.5
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.11, 0.06, 0.16, 0.98)
	est.border_color = Color(0.95, 0.78, 0.42, 0.88)
	est.set_border_width_all(2)
	est.set_corner_radius_all(20)
	est.corner_detail = 20
	est.anti_aliasing = true
	est.shadow_color = Color(0.02, 0.01, 0.05, 0.68)
	est.shadow_size = 22
	p.add_theme_stylebox_override("panel", est)
	return p


func _crear_boton_couture(texto: String, icono_tipo: String, primario: bool, ancho: float, alto: float, discreto: bool = false, tam_fuente_custom: int = -1) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(ancho, alto)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var bg_norm: Color = Color(0.62, 0.30, 0.52, 1.0) if primario else (Color(0.18, 0.10, 0.23, 0.84) if discreto else Color(0.24, 0.13, 0.29, 0.95))
	var bg_hov: Color = Color(0.75, 0.39, 0.62, 1.0) if primario else Color(0.36, 0.20, 0.42, 0.98)
	var bg_prs: Color = Color(0.48, 0.22, 0.40, 1.0) if primario else Color(0.18, 0.09, 0.22, 1.0)
	var borde: Color = COLOR_ORO if primario else (Color(0.76, 0.60, 0.80, 0.48) if discreto else Color(0.90, 0.74, 0.44, 0.76))

	for estado in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = bg_hov if estado == "hover" else (bg_prs if estado == "pressed" else bg_norm)
		st.border_color = COLOR_ORO if (estado == "hover" or estado == "focus") else borde
		st.set_border_width_all(2 if (primario or estado == "hover") else 1)
		st.set_corner_radius_all(13)
		if primario:
			st.shadow_color = Color(0.08, 0.02, 0.10, 0.48)
			st.shadow_size = 9
			st.shadow_offset = Vector2(0, 3)
		btn.add_theme_stylebox_override(estado, st)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hbox)

	var tam_txt: int = tam_fuente_custom if tam_fuente_custom > 0 else (19 if primario else (14 if discreto else 17))
	if icono_tipo != "":
		var col_ic: Color = COLOR_ORO if (primario or not discreto) else Color(0.88, 0.78, 0.90, 0.90)
		var tam_ic: float = 19.0 if primario else (14.0 if discreto else 17.0)
		hbox.add_child(IconoVectorial.crear(icono_tipo, tam_ic, col_ic))

	var lbl := Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", _fuente_ui_bold)
	lbl.add_theme_font_size_override("font_size", tam_txt)
	lbl.add_theme_color_override("font_color", COLOR_CREMA)
	lbl.add_theme_color_override("font_shadow_color", Color(0.08, 0.02, 0.10, 0.65))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	hbox.add_child(lbl)

	btn.mouse_entered.connect(func() -> void: GestorSFX.reproducir("boton", -14.0, 1.24))
	return btn


func _crear_frames_vestido() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 5.2)
	sf.set_animation_loop("idle", true)
	for col in [0, 1, 2, 3, 2, 1]:
		var atlas := AtlasTexture.new()
		atlas.atlas = SHEET_VESTIDO_100
		atlas.region = Rect2(float(col) * 192.0, 0.0, 192.0, 288.0)
		sf.add_frame("idle", atlas)
	return sf


func _crear_marcador_pivote(es_arriba: bool, pos: Vector2, col: Color) -> Node2D:
	var n := Node2D.new()
	n.position = pos

	var halo := Polygon2D.new()
	halo.color = Color(col.r, col.g, col.b, 0.28)
	halo.antialiased = true
	halo.polygon = _crear_elipse(17.0, 17.0, 44)
	n.add_child(halo)

	var anillo := Line2D.new()
	anillo.width = 2.2
	anillo.antialiased = true
	anillo.joint_mode = Line2D.LINE_JOINT_ROUND
	anillo.default_color = col
	var pts_r := _crear_elipse(13.5, 13.5, 44)
	pts_r.append(pts_r[0])
	anillo.points = pts_r
	n.add_child(anillo)

	var flecha := Polygon2D.new()
	flecha.color = COLOR_CREMA
	flecha.antialiased = true
	if es_arriba:
		flecha.polygon = PackedVector2Array([
			Vector2(0.0, -7.5), Vector2(6.8, 0.8), Vector2(2.6, 0.8),
			Vector2(2.6, 7.0), Vector2(-2.6, 7.0), Vector2(-2.6, 0.8), Vector2(-6.8, 0.8)
		])
	else:
		flecha.polygon = PackedVector2Array([
			Vector2(0.0, 7.5), Vector2(6.8, -0.8), Vector2(2.6, -0.8),
			Vector2(2.6, -7.0), Vector2(-2.6, -7.0), Vector2(-2.6, -0.8), Vector2(-6.8, -0.8)
		])
	n.add_child(flecha)
	return n


func _construir_telon_entrada() -> void:
	_telon = ColorRect.new()
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.color = Color(0.06, 0.03, 0.09, 1.0)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_telon)
	create_tween().tween_property(_telon, "color:a", 0.0, 0.55)


func _on_jugar_historia() -> void:
	EstadoPartida.reiniciar_estado_jugable()
	_lanzar_escena(ESCENA_INTRO_HISTORIA)


func _abrir_modal_niveles() -> void:
	GestorSFX.reproducir("boton", -5.0, 1.06)
	_capa_modal_controles.hide()
	_capa_modal_musica.hide()
	_capa_modal_niveles.show()
	_capa_modal_niveles.modulate.a = 0.0
	create_tween().tween_property(_capa_modal_niveles, "modulate:a", 1.0, 0.20)


func _abrir_modal_controles() -> void:
	GestorSFX.reproducir("boton", -5.0, 1.02)
	_capa_modal_niveles.hide()
	_capa_modal_musica.hide()
	_capa_modal_controles.show()
	_capa_modal_controles.modulate.a = 0.0
	create_tween().tween_property(_capa_modal_controles, "modulate:a", 1.0, 0.20)


func _abrir_modal_musica() -> void:
	GestorSFX.reproducir("boton", -5.0, 1.08)
	_capa_modal_niveles.hide()
	_capa_modal_controles.hide()
	_refrescar_botones_estudio_musica()
	_capa_modal_musica.show()
	_capa_modal_musica.modulate.a = 0.0
	create_tween().tween_property(_capa_modal_musica, "modulate:a", 1.0, 0.20)


func _cerrar_modales() -> void:
	GestorSFX.reproducir("boton", -7.0, 0.90)
	var estaba_en_musica: bool = _capa_modal_musica != null and _capa_modal_musica.visible
	if _capa_modal_niveles != null:
		_capa_modal_niveles.hide()
	if _capa_modal_controles != null:
		_capa_modal_controles.hide()
	if _capa_modal_musica != null:
		_capa_modal_musica.hide()
	if estaba_en_musica:
		GestorMusica.reproducir("menu", -10.0, 0.65)


func _refrescar_botones_estudio_musica() -> void:
	var activas: Array[String] = [
		GestorMusica.obtener_variante_zona("menu"),
		GestorMusica.obtener_variante_zona("boutique"),
		GestorMusica.obtener_variante_zona("caverna"),
		GestorMusica.obtener_variante_zona("santuario")
	]
	for clave_v in _botones_variante_musica.keys():
		var b: Button = _botones_variante_musica[clave_v] as Button
		if b == null:
			continue
		var seleccionada: bool = activas.has(str(clave_v))
		b.add_theme_color_override("font_color", Color.WHITE if seleccionada else Color(0.88, 0.84, 0.92, 0.90))
		for est_n in ["normal", "hover", "pressed", "focus"]:
			var st := StyleBoxFlat.new()
			if seleccionada:
				st.bg_color = Color(0.58, 0.28, 0.50, 1.0)
				st.border_color = COLOR_ORO
				st.set_border_width_all(2)
			else:
				st.bg_color = Color(0.28, 0.16, 0.34, 0.95) if est_n == "hover" else Color(0.20, 0.11, 0.26, 0.92)
				st.border_color = COLOR_ORO if est_n == "hover" else Color(0.64, 0.50, 0.72, 0.45)
				st.set_border_width_all(1)
			st.set_corner_radius_all(10)
			b.add_theme_stylebox_override(est_n, st)


func _alternar_musica_menu() -> void:
	GestorMusica.alternar_silencio()
	GestorSFX.reproducir("boton", -7.0, 1.12)
	_refrescar_boton_musica()


func _refrescar_boton_musica() -> void:
	var sil: bool = GestorMusica.esta_silenciada()
	if _lbl_btn_musica != null:
		_lbl_btn_musica.text = "Música: OFF [M]" if sil else "Música: ON [M]"
	if _ic_btn_musica != null:
		_ic_btn_musica.tipo = "nota_off" if sil else "nota"
		_ic_btn_musica.queue_redraw()


func _lanzar_escena(ruta: String) -> void:
	if _en_transicion or ruta == "" or not ResourceLoader.exists(ruta):
		return
	_en_transicion = true
	GestorSFX.reproducir("puerta_abrir", -4.0, 1.08)
	EstadoPartida.limpiar_muertes(ruta)
	_telon.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw: Tween = create_tween()
	tw.tween_property(_telon, "color:a", 1.0, 0.42)
	await tw.finished
	if is_inside_tree():
		get_tree().change_scene_to_file(ruta)


func _on_salir_pressed() -> void:
	GestorSFX.reproducir("boton", -5.0, 0.86)
	get_tree().quit()


func _crear_radial(tam: int, col: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.28), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	return gt


func _crear_elipse(rx: float, ry: float, lados: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(lados):
		var ang: float = TAU * float(i) / float(lados)
		pts.append(Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts
