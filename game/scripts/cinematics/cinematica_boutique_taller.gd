extends Node2D

## Cinemática de transición entre Nivel 1 (La Boutique) y Nivel 2 (El Taller de la Modista).
## Usa un fondo ilustrado 16-bit de atelier de Alta Costura (contraste entre la luz dorada
## de la boutique y la penumbra carmesí del taller), coreografía en 4 actos (~8.9s, saltable):
## 1. Plano cálido en la puerta trasera: el vestido sale de la boutique hacia la alfombra del taller.
## 2. Sospecha ("?") rota por un doble tijeretazo metálico en primer plano con destello y temblor.
## 3. La Modista emerge de entre las cortinas carmesí barriendo el suelo con su cono de visión.
## 4. Respingo cómico ("!") del vestido y cartel editorial del Capítulo II sobre la pared oscura.

@export_file("*.tscn") var escena_destino: String = "res://scenes/levels/nivel_2.tscn"

const TEX_FONDO_ATELIER: Texture2D = preload("res://assets/textures/cinematica_taller/fondo_taller_modista.png")
const TEX_SHEET_VESTIDO: Texture2D = preload("res://assets/textures/jugador/animaciones/vestido_sheet_100.png")
const SHADER_VESTIDO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")
const TEX_MODISTA: Texture2D = preload("res://assets/textures/nivel_2_taller/modista_tijeras.png")

const COLOR_CREMA := Color(0.996, 0.968, 0.925, 1.0)
const COLOR_ORO := Color(0.96, 0.80, 0.44, 1.0)
const COLOR_CARMESI := Color(0.92, 0.24, 0.36, 1.0)

var _camara: Camera2D = null
var _fondo_atelier: Sprite2D = null
var _vestido: AnimatedSprite2D = null
var _modista_pivote: Node2D = null
var _modista_sprite: Sprite2D = null
var _tijeras_mano: TijerasVisual = null
var _cono_vision_pivote: Node2D = null
var _tijeras_primer_plano: TijerasVisual = null
var _burbuja_reaccion: PanelContainer = null
var _lbl_reaccion: Label = null
var _est_burbuja: StyleBoxFlat = null
var _luz_lampara: Sprite2D = null

var _luces_pulsantes: Array[Dictionary] = []
var _label_subtitulo: Label = null
var _panel_titulo: VBoxContainer = null
var _flash_corte: ColorRect = null
var _telon: ColorRect = null

var _fuente_serif: SystemFont = null
var _fuente_bold: SystemFont = null
var _fuente_reg: SystemFont = null

var _tiempo: float = 0.0
var _cam_base: Vector2 = Vector2(565.0, 362.0)
var _intensidad_temblor: float = 0.0
var _saltando: bool = false
var _en_transicion: bool = false


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	GestorMusica.reproducir("cine_taller", -10.0, 0.85)

	_inicializar_fuentes()
	_construir_escenario_atelier()
	_construir_actores()
	_construir_ui()
	call_deferred("_reproducir_secuencia")


func _unhandled_input(event: InputEvent) -> void:
	if _en_transicion:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		_ir_al_taller()


func _process(delta: float) -> void:
	_tiempo += delta
	for item in _luces_pulsantes:
		var sp: Sprite2D = item["nodo"] as Sprite2D
		if sp != null and is_instance_valid(sp):
			sp.modulate.a = clampf(
				float(item["alpha"]) + sin(_tiempo * float(item["freq"]) + float(item["fase"])) * float(item["amp"]),
				0.06,
				1.0
			)

	if _modista_sprite != null and _modista_pivote != null and _modista_pivote.modulate.a > 0.2:
		_modista_sprite.position.y = sin(_tiempo * 3.4) * 3.0

	if _camara != null:
		var shake := Vector2.ZERO
		if _intensidad_temblor > 0.02:
			shake = Vector2(
				sin(_tiempo * 58.0) * _intensidad_temblor,
				cos(_tiempo * 67.0) * _intensidad_temblor * 0.72
			)
		_camara.position = _cam_base + shake


func _inicializar_fuentes() -> void:
	_fuente_serif = _crear_fuente(["Georgia", "Palatino Linotype", "Book Antiqua", "Cambria"], 700)
	_fuente_bold = _crear_fuente(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"], 700)
	_fuente_reg = _crear_fuente(["Segoe UI", "Calibri", "Verdana"], 500)


func _crear_fuente(nombres: Array[String], peso: int) -> SystemFont:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(nombres)
	sf.font_weight = peso
	sf.font_italic = false
	sf.oversampling = 0.0
	sf.hinting = TextServer.HINTING_LIGHT
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return sf


func _construir_escenario_atelier() -> void:
	_camara = Camera2D.new()
	_camara.position = _cam_base
	_camara.zoom = Vector2(1.12, 1.12)
	_camara.enabled = true
	add_child(_camara)

	# Fondo 16-bit cohesivo del Taller de la Modista (1280x720)
	_fondo_atelier = Sprite2D.new()
	_fondo_atelier.texture = TEX_FONDO_ATELIER
	_fondo_atelier.centered = false
	var sz: Vector2 = TEX_FONDO_ATELIER.get_size()
	if sz.x > 0.0 and sz.y > 0.0:
		_fondo_atelier.scale = Vector2(1280.0 / sz.x, 720.0 / sz.y)
	_fondo_atelier.z_index = -10
	add_child(_fondo_atelier)

	# Contraste atmosférico vivo: rayo cálido de la Boutique (izq) y lámpara carmesí del Taller (der)
	_anadir_luz(Vector2(228.0, 390.0), Color(1.0, 0.90, 0.62, 1.0), 420.0, 0.28, 2.2, 0.04)
	_anadir_luz(Vector2(380.0, 515.0), Color(1.0, 0.86, 0.56, 1.0), 310.0, 0.16, 2.6, 0.03)
	_luz_lampara = _anadir_luz(Vector2(1042.0, 228.0), Color(1.0, 0.66, 0.44, 1.0), 440.0, 0.24, 3.8, 0.06)
	_anadir_luz(Vector2(920.0, 520.0), Color(0.96, 0.26, 0.42, 1.0), 390.0, 0.18, 3.4, 0.05)

	# Motas de polvo dorado flotando en el haz de luz que entra por la puerta de la boutique
	var polvo := GPUParticles2D.new()
	polvo.position = Vector2(360.0, 390.0)
	polvo.amount = 38
	polvo.lifetime = 4.0
	polvo.z_index = 4
	polvo.texture = _crear_radial(12, Color.WHITE)
	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(260.0, 210.0, 0.0)
	mat.direction = Vector3(0.35, -0.85, 0.0)
	mat.spread = 35.0
	mat.initial_velocity_min = 8.0
	mat.initial_velocity_max = 22.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.20
	mat.scale_max = 0.56
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.68, 0.0),
		Color(1.0, 0.90, 0.66, 0.62),
		Color(0.95, 0.68, 0.78, 0.0)
	])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	mat.color_ramp = gt
	polvo.process_material = mat
	add_child(polvo)


func _construir_actores() -> void:
	# 1. El Vestido protagonista entrando por el umbral soleado de la Boutique hacia la alfombra
	_vestido = AnimatedSprite2D.new()
	_vestido.sprite_frames = _crear_sprite_frames_vestido()
	_vestido.scale = Vector2(0.42, 0.42)
	_vestido.position = Vector2(182.0, 448.0)
	_vestido.modulate.a = 0.0
	_vestido.z_index = 5
	var mat_v := ShaderMaterial.new()
	mat_v.shader = SHADER_VESTIDO
	mat_v.set_shader_parameter("color_outline", Color(1.0, 0.96, 0.84, 0.96))
	mat_v.set_shader_parameter("grosor_outline", 4.6)
	mat_v.set_shader_parameter("brillo_vestido", 1.14)
	mat_v.set_shader_parameter("saturacion_vestido", 1.16)
	mat_v.set_shader_parameter("intensidad_destello", 0.22)
	_vestido.material = mat_v
	_vestido.play("rotar")
	add_child(_vestido)

	var sombra_v := Sprite2D.new()
	sombra_v.texture = _crear_radial(48, Color(0.06, 0.02, 0.08, 0.52))
	sombra_v.position = Vector2(0.0, 110.0)
	sombra_v.scale = Vector2(2.3, 0.78)
	sombra_v.z_index = -1
	_vestido.add_child(sombra_v)

	# Burbuja cómica ("?" de curiosidad -> "!" de susto)
	_burbuja_reaccion = PanelContainer.new()
	_burbuja_reaccion.position = Vector2(-26.0, -214.0)
	_burbuja_reaccion.custom_minimum_size = Vector2(52.0, 52.0)
	_burbuja_reaccion.pivot_offset = Vector2(26.0, 26.0)
	_burbuja_reaccion.visible = false
	_burbuja_reaccion.z_index = 14
	_est_burbuja = StyleBoxFlat.new()
	_est_burbuja.bg_color = COLOR_CREMA
	_est_burbuja.border_color = COLOR_ORO
	_est_burbuja.set_border_width_all(3)
	_est_burbuja.set_corner_radius_all(26)
	_est_burbuja.shadow_color = Color(0.12, 0.02, 0.08, 0.45)
	_est_burbuja.shadow_size = 8
	_burbuja_reaccion.add_theme_stylebox_override("panel", _est_burbuja)
	_vestido.add_child(_burbuja_reaccion)

	_lbl_reaccion = Label.new()
	_lbl_reaccion.text = "?"
	_lbl_reaccion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_reaccion.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(_lbl_reaccion, 28, "bold", Color(0.54, 0.24, 0.68, 1.0), false)
	_burbuja_reaccion.add_child(_lbl_reaccion)

	# 2. La Modista emergiendo desde la zona de costura con sus tijeras y cono carmesí
	_modista_pivote = Node2D.new()
	_modista_pivote.position = Vector2(1075.0, 542.0)
	_modista_pivote.modulate = Color(0.24, 0.12, 0.18, 0.0)
	_modista_pivote.z_index = 6
	add_child(_modista_pivote)

	_cono_vision_pivote = Node2D.new()
	_cono_vision_pivote.position = Vector2(-26.0, -4.0)
	_cono_vision_pivote.rotation = deg_to_rad(-18.0)
	_cono_vision_pivote.modulate.a = 0.0
	_cono_vision_pivote.z_index = -1
	_modista_pivote.add_child(_cono_vision_pivote)

	var pts_cono := PackedVector2Array([Vector2.ZERO])
	var radio_cono: float = 375.0
	var semi_ang: float = deg_to_rad(24.0)
	for idx in range(21):
		var frac: float = float(idx) / 20.0
		var ang: float = PI + lerpf(-semi_ang, semi_ang, frac)
		pts_cono.append(Vector2(cos(ang), sin(ang)) * radio_cono)

	var cono := Polygon2D.new()
	cono.polygon = pts_cono
	cono.color = Color(0.96, 0.22, 0.34, 0.24)
	_cono_vision_pivote.add_child(cono)

	var borde := Line2D.new()
	var pts_borde := pts_cono.duplicate()
	pts_borde.append(Vector2.ZERO)
	borde.points = pts_borde
	borde.width = 2.4
	borde.default_color = Color(1.0, 0.42, 0.50, 0.62)
	_cono_vision_pivote.add_child(borde)

	var sombra_m := Sprite2D.new()
	sombra_m.texture = _crear_radial(64, Color(0.05, 0.01, 0.06, 0.56))
	sombra_m.position = Vector2(0.0, 62.0)
	sombra_m.scale = Vector2(2.0, 0.70)
	sombra_m.z_index = -1
	_modista_pivote.add_child(sombra_m)

	_modista_sprite = Sprite2D.new()
	_modista_sprite.texture = TEX_MODISTA
	_modista_sprite.scale = Vector2(0.70, 0.70)
	_modista_sprite.flip_h = true
	var mat_m := ShaderMaterial.new()
	mat_m.shader = SHADER_VESTIDO
	mat_m.set_shader_parameter("color_outline", Color(1.0, 0.42, 0.52, 0.94))
	mat_m.set_shader_parameter("grosor_outline", 3.6)
	mat_m.set_shader_parameter("brillo_vestido", 1.06)
	mat_m.set_shader_parameter("intensidad_destello", 0.10)
	_modista_sprite.material = mat_m
	_modista_pivote.add_child(_modista_sprite)

	_tijeras_mano = TijerasVisual.new()
	_tijeras_mano.position = Vector2(-58.0, 6.0)
	_tijeras_mano.rotation = PI + 0.14
	_tijeras_mano.scale = Vector2(0.88, 0.88)
	_tijeras_mano.apertura_grados = 32.0
	_tijeras_mano.z_index = 2
	_modista_pivote.add_child(_tijeras_mano)

	# 3. Tijeras gigantes de sastrería en primer plano para el doble corte dramático
	_tijeras_primer_plano = TijerasVisual.new()
	_tijeras_primer_plano.position = Vector2(1420.0, 345.0)
	_tijeras_primer_plano.rotation = PI - 0.12
	_tijeras_primer_plano.scale = Vector2(3.2, 3.2)
	_tijeras_primer_plano.apertura_grados = 50.0
	_tijeras_primer_plano.modulate.a = 0.0
	_tijeras_primer_plano.z_index = 12
	add_child(_tijeras_primer_plano)


func _construir_ui() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)

	_flash_corte = ColorRect.new()
	_flash_corte.color = Color(1.0, 0.92, 0.94, 0.0)
	_flash_corte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_corte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_flash_corte)

	# Bandas cinematográficas finas (dejan ver toda la altura de la arquitectura del atelier)
	var barra_sup := ColorRect.new()
	barra_sup.color = Color(0.055, 0.025, 0.08, 0.92)
	barra_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra_sup.offset_bottom = 44.0
	capa.add_child(barra_sup)

	var linea_sup := ColorRect.new()
	linea_sup.color = Color(COLOR_ORO.r, COLOR_ORO.g, COLOR_ORO.b, 0.36)
	linea_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	linea_sup.offset_top = 43.0
	linea_sup.offset_bottom = 45.0
	capa.add_child(linea_sup)

	var barra_inf := ColorRect.new()
	barra_inf.color = Color(0.055, 0.025, 0.08, 0.94)
	barra_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra_inf.offset_top = -68.0
	capa.add_child(barra_inf)

	var linea_inf := ColorRect.new()
	linea_inf.color = Color(COLOR_ORO.r, COLOR_ORO.g, COLOR_ORO.b, 0.36)
	linea_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	linea_inf.offset_top = -68.0
	linea_inf.offset_bottom = -66.0
	capa.add_child(linea_inf)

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

	var lbl_saltar := Label.new()
	lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl_saltar.offset_left = -245.0
	lbl_saltar.offset_top = -44.0
	lbl_saltar.offset_right = -24.0
	lbl_saltar.offset_bottom = -16.0
	lbl_saltar.text = "[Espacio / E] Saltar"
	lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_saltar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(lbl_saltar, 14, "bold", Color(0.86, 0.78, 0.92, 0.84))
	capa.add_child(lbl_saltar)

	# Cartel editorial del Capítulo II centrado horizontalmente en la mitad superior de la pantalla
	_panel_titulo = VBoxContainer.new()
	_panel_titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel_titulo.offset_left = -380.0
	_panel_titulo.offset_top = 104.0
	_panel_titulo.offset_right = 380.0
	_panel_titulo.offset_bottom = 264.0
	_panel_titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel_titulo.add_theme_constant_override("separation", 7)
	_panel_titulo.modulate.a = 0.0
	capa.add_child(_panel_titulo)

	var l_eyebrow := Label.new()
	l_eyebrow.text = "C A P Í T U L O   I I   ·   Z O N A   1"
	l_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_eyebrow, 13, "bold", Color(0.98, 0.78, 0.84, 0.96))
	_panel_titulo.add_child(l_eyebrow)

	var cab_tit := HBoxContainer.new()
	cab_tit.alignment = BoxContainer.ALIGNMENT_CENTER
	cab_tit.add_theme_constant_override("separation", 12)
	_panel_titulo.add_child(cab_tit)

	cab_tit.add_child(IconoVectorial.crear("rombo", 13.0, COLOR_ORO))
	var l_tit := Label.new()
	l_tit.text = "El Taller de la Modista"
	_aplicar_fuente(l_tit, 36, "serif", COLOR_CREMA)
	l_tit.add_theme_color_override("font_shadow_color", Color(0.08, 0.02, 0.07, 0.96))
	l_tit.add_theme_constant_override("shadow_offset_y", 3)
	cab_tit.add_child(l_tit)
	cab_tit.add_child(IconoVectorial.crear("rombo", 13.0, COLOR_ORO))

	var cont_sep := CenterContainer.new()
	_panel_titulo.add_child(cont_sep)
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(330.0, 2.0)
	sep.color = Color(COLOR_ORO.r, COLOR_ORO.g, COLOR_ORO.b, 0.56)
	cont_sep.add_child(sep)

	var l_sub := Label.new()
	l_sub.text = "Nivel 2 · Esquiva sus tijeras y mantén impecable el tejido"
	l_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_sub, 16, "reg", Color(0.98, 0.86, 0.68, 0.98))
	_panel_titulo.add_child(l_sub)

	_telon = ColorRect.new()
	_telon.color = Color(0.05, 0.02, 0.08, 1.0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_telon)


func _reproducir_secuencia() -> void:
	var tw_in: Tween = create_tween()
	tw_in.tween_property(_telon, "color:a", 0.0, 0.55)

	# ACTO 1: El vestido cruza el umbral soleado desde la Boutique y baja hacia la alfombra del taller
	GestorSFX.reproducir("puerta_abrir", -5.0, 1.04)
	_mostrar_subtitulo("Tras cruzar la puerta trasera de la Boutique, el vestido se adentra en el silencioso Taller...")

	var tw_cam1: Tween = create_tween()
	tw_cam1.set_parallel(true)
	tw_cam1.set_trans(Tween.TRANS_SINE)
	tw_cam1.set_ease(Tween.EASE_IN_OUT)
	tw_cam1.tween_property(self, "_cam_base", Vector2(640.0, 360.0), 2.20)
	tw_cam1.tween_property(_camara, "zoom", Vector2(1.03, 1.03), 2.20)

	var tw_paso: Tween = create_tween()
	tw_paso.set_parallel(true)
	tw_paso.tween_property(_vestido, "modulate:a", 1.0, 0.40)
	tw_paso.tween_property(_vestido, "position", Vector2(455.0, 560.0), 2.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_paso.tween_property(_vestido, "scale", Vector2(0.47, 0.47), 2.10).set_trans(Tween.TRANS_SINE)

	var tw_bal: Tween = create_tween()
	tw_bal.set_loops(5)
	tw_bal.tween_property(_vestido, "rotation", 0.11, 0.21)
	tw_bal.tween_property(_vestido, "rotation", -0.11, 0.21)
	await tw_paso.finished
	tw_bal.kill()
	_vestido.rotation = 0.0
	_vestido.play("idle")
	if _saltando or not is_inside_tree():
		return

	# ACTO 2: Curiosidad ("?") rota de golpe por el doble tijeretazo en primer plano
	_mostrar_reaccion("?", COLOR_ORO, Color(0.46, 0.22, 0.62, 1.0), 0.75)
	_mostrar_subtitulo("El silencio se rompe con un chasquido metálico detrás de las cortinas...")
	await get_tree().create_timer(0.48).timeout
	if _saltando or not is_inside_tree():
		return

	# Oscurecimiento sutil dramático y foco sobre la zona de costura
	if _fondo_atelier != null:
		create_tween().tween_property(_fondo_atelier, "modulate", Color(0.86, 0.78, 0.86, 1.0), 0.45)

	var tw_tj_in: Tween = create_tween()
	tw_tj_in.set_parallel(true)
	tw_tj_in.tween_property(_tijeras_primer_plano, "position", Vector2(815.0, 352.0), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_tj_in.tween_property(_tijeras_primer_plano, "modulate:a", 0.96, 0.20)
	await tw_tj_in.finished
	if _saltando or not is_inside_tree():
		return

	for snip in range(2):
		if _saltando or not is_inside_tree():
			return
		GestorSFX.reproducir("tijeras", -1.8, 1.0 + float(snip) * 0.13)
		var tw_corte: Tween = create_tween()
		tw_corte.tween_property(_tijeras_primer_plano, "apertura_grados", 3.0, 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw_corte.tween_callback(func() -> void:
			if is_instance_valid(_tijeras_primer_plano):
				_tijeras_primer_plano.intensidad_destello = 1.0
			_intensidad_temblor = 3.2
			create_tween().tween_property(self, "_intensidad_temblor", 0.0, 0.20)
			if is_instance_valid(_flash_corte):
				_flash_corte.color.a = 0.28
				create_tween().tween_property(_flash_corte, "color:a", 0.0, 0.20)
		)
		tw_corte.tween_property(_tijeras_primer_plano, "intensidad_destello", 0.0, 0.18)
		if snip == 0:
			tw_corte.tween_property(_tijeras_primer_plano, "apertura_grados", 44.0, 0.15)
		await tw_corte.finished

	if _saltando or not is_inside_tree():
		return

	var tw_tj_out: Tween = create_tween()
	tw_tj_out.set_parallel(true)
	tw_tj_out.tween_property(_tijeras_primer_plano, "modulate:a", 0.0, 0.28)
	tw_tj_out.tween_property(_tijeras_primer_plano, "position:x", 990.0, 0.28)

	# ACTO 3: La Modista emerge de entre las cortinas y barre la alfombra con su cono carmesí
	var tw_mod: Tween = create_tween()
	tw_mod.set_parallel(true)
	tw_mod.tween_property(_modista_pivote, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.58)
	tw_mod.tween_property(_modista_pivote, "position:x", 855.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_mod.tween_property(_cono_vision_pivote, "modulate:a", 1.0, 0.55).set_delay(0.26)
	tw_mod.tween_property(_cono_vision_pivote, "rotation", deg_to_rad(5.0), 1.05).set_delay(0.32).set_trans(Tween.TRANS_SINE)
	tw_mod.tween_property(_camara, "zoom", Vector2(1.07, 1.07), 0.85).set_trans(Tween.TRANS_CUBIC)
	await get_tree().create_timer(0.46).timeout
	if _saltando or not is_inside_tree():
		return

	# Respingo cómico del vestido + chasquido en mano de la Modista
	GestorSFX.reproducir("alerta_modista", -2.4)
	_intensidad_temblor = 4.6
	create_tween().tween_property(self, "_intensidad_temblor", 0.0, 0.50)

	var tw_tm: Tween = create_tween()
	tw_tm.tween_property(_tijeras_mano, "apertura_grados", 6.0, 0.12)
	tw_tm.tween_property(_tijeras_mano, "apertura_grados", 34.0, 0.16)

	_mostrar_reaccion("!", COLOR_CARMESI, COLOR_CARMESI, 1.45)
	_mostrar_subtitulo("¡La Modista patrulla el taller! Evita su cono de visión y aprovecha jabones y lavadora.")

	var tw_salto: Tween = create_tween()
	tw_salto.set_parallel(true)
	tw_salto.tween_property(_vestido, "position:x", 365.0, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw_arco_y: Tween = create_tween()
	tw_arco_y.tween_property(_vestido, "position:y", 520.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_arco_y.tween_property(_vestido, "position:y", 560.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var tw_squash: Tween = create_tween()
	tw_squash.tween_property(_vestido, "scale", Vector2(0.53, 0.41), 0.10)
	tw_squash.tween_property(_vestido, "scale", Vector2(0.47, 0.47), 0.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(0.85).timeout
	if _saltando or not is_inside_tree():
		return

	# ACTO 4: Cartel del Capítulo II en el espacio libre superior sobre la pared del taller
	var tw_tit: Tween = create_tween()
	tw_tit.tween_property(_panel_titulo, "modulate:a", 1.0, 0.65)
	await get_tree().create_timer(2.85).timeout
	if not _saltando and is_inside_tree():
		_ir_al_taller()


func _mostrar_reaccion(simbolo: String, borde: Color, color_txt: Color, duracion: float) -> void:
	if _burbuja_reaccion == null or _lbl_reaccion == null:
		return
	_lbl_reaccion.text = simbolo
	_lbl_reaccion.add_theme_color_override("font_color", color_txt)
	if _est_burbuja != null:
		_est_burbuja.border_color = borde
	_burbuja_reaccion.visible = true
	_burbuja_reaccion.scale = Vector2(0.2, 0.2)
	_burbuja_reaccion.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_burbuja_reaccion, "scale", Vector2.ONE, 0.20)
	tw.tween_interval(duracion)
	tw.tween_property(_burbuja_reaccion, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_burbuja_reaccion):
			_burbuja_reaccion.visible = false
	)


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


func _ir_al_taller() -> void:
	if _en_transicion:
		return
	_saltando = true
	_en_transicion = true
	GestorSFX.detener_todos()
	var tw: Tween = create_tween()
	tw.tween_property(_telon, "color:a", 1.0, 0.42)
	await tw.finished
	if is_inside_tree() and escena_destino != "" and ResourceLoader.exists(escena_destino):
		EstadoPartida.limpiar_muertes(escena_destino)
		get_tree().change_scene_to_file(escena_destino)


func _anadir_luz(pos: Vector2, color_luz: Color, diametro: float, alpha_base: float, freq: float, amp: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _crear_radial(96, color_luz)
	sp.position = pos
	sp.scale = Vector2(diametro / 96.0, diametro / 96.0)
	sp.modulate.a = alpha_base
	sp.z_index = -2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	add_child(sp)
	_luces_pulsantes.append({"nodo": sp, "alpha": alpha_base, "freq": freq, "fase": randf() * TAU, "amp": amp})
	return sp


func _crear_sprite_frames_vestido() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var anims: Array[Dictionary] = [
		{"nombre": "idle", "fila": 0, "fps": 5.2, "orden": [0, 1, 2, 3, 2, 1]},
		{"nombre": "mover", "fila": 1, "fps": 8.5, "orden": [0, 1, 2, 3]},
		{"nombre": "rotar", "fila": 2, "fps": 9.5, "orden": [0, 1, 2, 3]}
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


func _crear_radial(tam: int, col: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.30), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	return gt


func _aplicar_fuente(lbl: Label, tam: int, rol: String, col: Color, con_sombra: bool = true) -> void:
	match rol:
		"serif":
			lbl.add_theme_font_override("font", _fuente_serif)
		"bold":
			lbl.add_theme_font_override("font", _fuente_bold)
		_:
			lbl.add_theme_font_override("font", _fuente_reg)
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", col)
	if con_sombra:
		lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.01, 0.05, 0.92))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
