extends Node2D

## Cinemática de transición entre el Nivel 4 (Santuario del Gólem) y la Gran Gala Final:
## "El Portal de la Púrpura Eterna".
## Explica narrativamente el salto desde las cavernas subterráneas (-80 m) hasta el escenario
## iluminado del Teatro de la Gran Gala SHIFT (~9.5s, saltable en cualquier momento):
## 1. El vestido llega a la cámara secreta del Portal Ancestral tras vencer al Santuario.
## 2. Los 4 Cristales Elementales encajan uno a uno en el arco dorado despertando el vórtice.
## 3. El portal se abre hacia las cortinas y focos de la Gran Gala y eleva al vestido en espiral
##    con un destello dorado que conecta directamente con el desfile en la alfombra roja.

@export_file("*.tscn") var escena_destino: String = "res://scenes/cinematics/cinematica_final.tscn"

const TEX_FONDO_PORTAL: Texture2D = preload("res://assets/textures/cinematica_portal/fondo_portal_gala.png")
const TEX_SHEET_VESTIDO: Texture2D = preload("res://assets/textures/jugador/animaciones/vestido_sheet_100.png")
const SHADER_VESTIDO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")
const TEX_C_ROJO: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_rojo.png")
const TEX_C_VERDE: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_verde.png")
const TEX_C_AZUL: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_azul.png")
const TEX_C_MORADO: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_morado.png")

const CENTRO_PORTAL := Vector2(838.0, 326.0)
const COLOR_CREMA := Color(0.996, 0.968, 0.925, 1.0)
const COLOR_ORO := Color(0.96, 0.80, 0.44, 1.0)

var _camara: Camera2D = null
var _vestido: AnimatedSprite2D = null
var _cristales: Array[Sprite2D] = []
var _pos_cristales_arco: Array[Vector2] = [
	Vector2(684.0, 354.0),
	Vector2(692.0, 218.0),
	Vector2(970.0, 188.0),
	Vector2(976.0, 354.0)
]
var _anillos_vortice: Array[Node2D] = []
var _brillo_portal: Sprite2D = null
var _particulas_vortice: GPUParticles2D = null
var _luces_pulsantes: Array[Dictionary] = []

var _label_subtitulo: Label = null
var _flash_portal: ColorRect = null
var _capa_transicion_gala: Control = null
var _telon: ColorRect = null

var _fuente_serif_bold: SystemFont = null
var _fuente_serif_italic: SystemFont = null
var _fuente_bold: SystemFont = null
var _fuente_reg: SystemFont = null

var _tiempo: float = 0.0
var _vel_vortice: float = 0.45
var _cam_base: Vector2 = Vector2(610.0, 368.0)
var _intensidad_temblor: float = 0.0
var _saltando: bool = false
var _en_transicion: bool = false


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	GestorMusica.reproducir("lore", -9.5, 0.85)

	_inicializar_fuentes()
	_construir_escenario_portal()
	_construir_actores()
	_construir_ui()
	call_deferred("_reproducir_secuencia")


func _unhandled_input(event: InputEvent) -> void:
	if _en_transicion:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_M:
		GestorMusica.alternar_silencio()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		_ir_a_la_gala()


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

	for i in range(_anillos_vortice.size()):
		var an: Node2D = _anillos_vortice[i]
		if is_instance_valid(an):
			var signo: float = 1.0 if (i % 2 == 0) else -1.0
			an.rotation += delta * _vel_vortice * (1.0 + float(i) * 0.42) * signo

	if _camara != null:
		var shake := Vector2.ZERO
		if _intensidad_temblor > 0.02:
			shake = Vector2(
				sin(_tiempo * 56.0) * _intensidad_temblor,
				cos(_tiempo * 64.0) * _intensidad_temblor * 0.72
			)
		_camara.position = _cam_base + shake


func _inicializar_fuentes() -> void:
	_fuente_serif_bold = _crear_fuente(["Georgia", "Palatino Linotype", "Book Antiqua", "Cambria"], 700, false)
	_fuente_serif_italic = _crear_fuente(["Palatino Linotype", "Georgia", "Book Antiqua", "Cambria"], 600, true)
	_fuente_bold = _crear_fuente(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"], 700, false)
	_fuente_reg = _crear_fuente(["Segoe UI", "Calibri", "Verdana"], 500, false)


func _crear_fuente(nombres: Array[String], peso: int, cursiva: bool = false) -> SystemFont:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(nombres)
	sf.font_weight = peso
	sf.font_italic = cursiva
	sf.oversampling = 0.0
	sf.hinting = TextServer.HINTING_LIGHT
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return sf


func _construir_escenario_portal() -> void:
	var vp_port: Vector2 = get_viewport_rect().size
	var factor_cover: float = maxf(1.0, maxf(vp_port.x / 1280.0, vp_port.y / 720.0)) if vp_port.y > 1.0 else 1.0
	_camara = Camera2D.new()
	_camara.position = _cam_base
	_camara.zoom = Vector2(1.06, 1.06) * factor_cover
	_camara.enabled = true
	add_child(_camara)

	var fondo := Sprite2D.new()
	fondo.texture = TEX_FONDO_PORTAL
	fondo.centered = false
	var sz: Vector2 = TEX_FONDO_PORTAL.get_size()
	if sz.x > 0.0 and sz.y > 0.0:
		fondo.scale = Vector2(1280.0 / sz.x, 720.0 / sz.y)
	fondo.z_index = -10
	add_child(fondo)

	# Faroles dorados parpadeantes de la cámara ancestral
	_anadir_luz(Vector2(228.0, 198.0), Color(1.0, 0.84, 0.44, 1.0), 260.0, 0.28, 4.4, 0.06)
	_anadir_luz(Vector2(566.0, 245.0), Color(1.0, 0.84, 0.44, 1.0), 230.0, 0.26, 5.1, 0.05)
	_anadir_luz(Vector2(1112.0, 200.0), Color(1.0, 0.84, 0.44, 1.0), 260.0, 0.28, 4.7, 0.06)

	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Resplandor central del vórtice dimensional (empieza dormido y estalla en violeta-dorado)
	_brillo_portal = Sprite2D.new()
	_brillo_portal.texture = _crear_radial(160, Color(0.96, 0.72, 1.0, 0.82))
	_brillo_portal.position = CENTRO_PORTAL
	_brillo_portal.scale = Vector2(0.7, 1.0)
	_brillo_portal.modulate.a = 0.14
	_brillo_portal.material = mat_add
	_brillo_portal.z_index = 1
	add_child(_brillo_portal)

	# 3 anillos concéntricos luminosos girando dentro del arco del portal
	var radios: Array[float] = [68.0, 96.0, 122.0]
	var colores_an: Array[Color] = [
		Color(1.0, 0.90, 0.56, 0.82),
		Color(0.86, 0.48, 1.0, 0.76),
		Color(0.56, 0.84, 1.0, 0.62)
	]
	for i in range(3):
		var cont_an := Node2D.new()
		cont_an.position = CENTRO_PORTAL
		cont_an.scale = Vector2(0.25, 0.32)
		cont_an.modulate.a = 0.0
		cont_an.z_index = 2
		add_child(cont_an)

		var lin := Line2D.new()
		var pts := PackedVector2Array()
		var r: float = radios[i]
		for k in range(34):
			var frac: float = float(k) / 33.0
			var ang: float = frac * TAU * 0.82 # arco abierto para notar el giro en espiral
			pts.append(Vector2(cos(ang) * r * 0.78, sin(ang) * r * 1.18))
		lin.points = pts
		lin.width = 4.2 - float(i) * 0.6
		lin.default_color = colores_an[i]
		lin.antialiased = true
		lin.material = mat_add
		cont_an.add_child(lin)
		_anillos_vortice.append(cont_an)

	# Chispas espirales absorbiéndose hacia el portal
	_particulas_vortice = GPUParticles2D.new()
	_particulas_vortice.position = CENTRO_PORTAL
	_particulas_vortice.emitting = false
	_particulas_vortice.amount = 54
	_particulas_vortice.lifetime = 1.65
	_particulas_vortice.texture = _crear_radial(14, Color.WHITE)
	_particulas_vortice.z_index = 4
	var mat_p := ParticleProcessMaterial.new()
	mat_p.particle_flag_disable_z = true
	mat_p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mat_p.emission_ring_radius = 128.0
	mat_p.emission_ring_inner_radius = 74.0
	mat_p.radial_velocity_min = -65.0
	mat_p.radial_velocity_max = -25.0
	mat_p.orbit_velocity_min = 0.45
	mat_p.orbit_velocity_max = 0.85
	mat_p.gravity = Vector3.ZERO
	mat_p.scale_min = 0.30
	mat_p.scale_max = 0.82
	var g_p := Gradient.new()
	g_p.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g_p.colors = PackedColorArray([
		Color(0.84, 0.46, 1.0, 0.0),
		Color(1.0, 0.90, 0.54, 0.92),
		Color(1.0, 0.98, 0.90, 0.0)
	])
	var gt_p := GradientTexture1D.new()
	gt_p.gradient = g_p
	mat_p.color_ramp = gt_p
	_particulas_vortice.process_material = mat_p
	add_child(_particulas_vortice)


func _construir_actores() -> void:
	# El Vestido protagonista entrando por la pasarela de piedra desde el Santuario
	_vestido = AnimatedSprite2D.new()
	_vestido.sprite_frames = _crear_sprite_frames_vestido()
	_vestido.scale = Vector2(0.45, 0.45)
	_vestido.position = Vector2(150.0, 560.0)
	_vestido.z_index = 6
	var mat_v := ShaderMaterial.new()
	mat_v.shader = SHADER_VESTIDO
	mat_v.set_shader_parameter("color_outline", Color(1.0, 0.96, 0.84, 0.98))
	mat_v.set_shader_parameter("grosor_outline", 4.8)
	mat_v.set_shader_parameter("brillo_vestido", 1.15)
	mat_v.set_shader_parameter("saturacion_vestido", 1.16)
	mat_v.set_shader_parameter("intensidad_destello", 0.25)
	_vestido.material = mat_v
	_vestido.play("rotar")
	add_child(_vestido)

	var sombra := Sprite2D.new()
	sombra.texture = _crear_radial(48, Color(0.05, 0.02, 0.10, 0.52))
	sombra.position = Vector2(0.0, 108.0)
	sombra.scale = Vector2(2.3, 0.78)
	sombra.z_index = -1
	_vestido.add_child(sombra)

	# Los 4 Cristales Elementales que acompañan al vestido para encender el Portal
	var texs: Array[Texture2D] = [TEX_C_ROJO, TEX_C_VERDE, TEX_C_AZUL, TEX_C_MORADO]
	for i in range(4):
		var c := Sprite2D.new()
		c.texture = texs[i]
		c.position = _vestido.position + Vector2(-40.0 + float(i) * 26.0, -76.0)
		c.scale = Vector2(0.055, 0.055)
		c.modulate.a = 0.0
		c.z_index = 7
		add_child(c)
		_cristales.append(c)


func _construir_ui() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)

	var barra_sup := ColorRect.new()
	barra_sup.color = Color(0.055, 0.025, 0.09, 0.90)
	barra_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra_sup.offset_bottom = 44.0
	capa.add_child(barra_sup)

	var fila_top := HBoxContainer.new()
	fila_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	fila_top.offset_top = 8.0
	fila_top.offset_bottom = 38.0
	fila_top.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_top.add_theme_constant_override("separation", 10)
	capa.add_child(fila_top)

	fila_top.add_child(IconoVectorial.crear("rombo", 11.0, COLOR_ORO))
	var lbl_top := Label.new()
	lbl_top.text = "EL PORTAL DE LA PÚRPURA ETERNA  ·  RUMBO A LA GRAN GALA"
	_aplicar_fuente(lbl_top, 14, "bold", Color(0.98, 0.88, 0.62, 1.0))
	fila_top.add_child(lbl_top)
	fila_top.add_child(IconoVectorial.crear("rombo", 11.0, COLOR_ORO))

	var barra_inf := ColorRect.new()
	barra_inf.color = Color(0.055, 0.025, 0.09, 0.94)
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

	var lbl_saltar := Label.new()
	lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl_saltar.offset_left = -230.0
	lbl_saltar.offset_top = -46.0
	lbl_saltar.offset_right = -24.0
	lbl_saltar.offset_bottom = -18.0
	lbl_saltar.text = "[Espacio / E] Saltar"
	lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_saltar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(lbl_saltar, 14, "bold", Color(0.86, 0.78, 0.92, 0.86))
	capa.add_child(lbl_saltar)

	# Destello dorado-lavanda final cubriendo toda la pantalla al cruzar hacia el teatro
	_flash_portal = ColorRect.new()
	_flash_portal.color = Color(1.0, 0.94, 0.80, 0.0)
	_flash_portal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_portal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_flash_portal)

	# Cortina teatral de transición elegante hacia la Gran Gala ("Acto Final")
	_capa_transicion_gala = Control.new()
	_capa_transicion_gala.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_transicion_gala.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_transicion_gala.modulate.a = 0.0
	capa.add_child(_capa_transicion_gala)

	var fondo_tr := ColorRect.new()
	fondo_tr.color = Color(0.065, 0.024, 0.095, 1.0)
	fondo_tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_transicion_gala.add_child(fondo_tr)

	var cen_tr := CenterContainer.new()
	cen_tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_transicion_gala.add_child(cen_tr)

	var vb_tr := VBoxContainer.new()
	vb_tr.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_tr.add_theme_constant_override("separation", 12)
	cen_tr.add_child(vb_tr)

	var fila_ey := HBoxContainer.new()
	fila_ey.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_ey.add_theme_constant_override("separation", 10)
	vb_tr.add_child(fila_ey)
	fila_ey.add_child(IconoVectorial.crear("rombo", 12.0, COLOR_ORO))
	var lbl_ey := Label.new()
	lbl_ey.text = "ACTO FINAL · DESDE LAS CAVERNAS A LA PASARELA"
	_aplicar_fuente(lbl_ey, 13, "bold", Color(0.95, 0.80, 0.44, 0.94))
	fila_ey.add_child(lbl_ey)
	fila_ey.add_child(IconoVectorial.crear("rombo", 12.0, COLOR_ORO))

	var lbl_tit_g := Label.new()
	lbl_tit_g.text = "La Gran Gala SHIFT"
	lbl_tit_g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tit_g.add_theme_font_override("font", _fuente_serif_bold)
	lbl_tit_g.add_theme_font_size_override("font_size", 46)
	lbl_tit_g.add_theme_color_override("font_color", COLOR_CREMA)
	lbl_tit_g.add_theme_color_override("font_shadow_color", Color(0.03, 0.01, 0.06, 0.92))
	lbl_tit_g.add_theme_constant_override("shadow_offset_y", 2)
	vb_tr.add_child(lbl_tit_g)

	var linea_g := ColorRect.new()
	linea_g.custom_minimum_size = Vector2(260.0, 2.0)
	linea_g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	linea_g.color = Color(0.96, 0.80, 0.44, 0.78)
	vb_tr.add_child(linea_g)

	var lbl_sub_g := Label.new()
	lbl_sub_g.text = "«Las luces del teatro se encienden... el desfile está a punto de comenzar.»"
	lbl_sub_g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub_g.add_theme_font_override("font", _fuente_serif_italic)
	lbl_sub_g.add_theme_font_size_override("font_size", 19)
	lbl_sub_g.add_theme_color_override("font_color", Color(0.92, 0.85, 0.96, 0.92))
	vb_tr.add_child(lbl_sub_g)

	_telon = ColorRect.new()
	_telon.color = Color(0.05, 0.03, 0.10, 1.0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_telon)


func _reproducir_secuencia() -> void:
	var tw_in: Tween = create_tween()
	tw_in.tween_property(_telon, "color:a", 0.0, 0.85)

	# ACTO 1: El vestido avanza con calma hacia el arco dorado ancestral (ritmo pausado de lectura)
	_mostrar_subtitulo("Más allá de la última cámara del Santuario aguarda el Portal de la Púrpura Eterna...")

	var tw_cam1: Tween = create_tween()
	tw_cam1.set_parallel(true)
	tw_cam1.set_trans(Tween.TRANS_SINE)
	tw_cam1.set_ease(Tween.EASE_IN_OUT)
	tw_cam1.tween_property(self, "_cam_base", Vector2(675.0, 355.0), 3.45)
	var fc_cam1: float = maxf(1.0, maxf(get_viewport_rect().size.x / 1280.0, get_viewport_rect().size.y / 720.0)) if get_viewport_rect().size.y > 1.0 else 1.0
	tw_cam1.tween_property(_camara, "zoom", Vector2(1.03, 1.03) * fc_cam1, 3.45)

	var tw_waddle: Tween = create_tween()
	tw_waddle.set_loops(7)
	tw_waddle.tween_property(_vestido, "rotation", 0.12, 0.25)
	tw_waddle.tween_property(_vestido, "rotation", -0.12, 0.25)

	var tw_paso: Tween = create_tween()
	tw_paso.set_trans(Tween.TRANS_SINE)
	tw_paso.set_ease(Tween.EASE_IN_OUT)
	tw_paso.tween_property(_vestido, "position", Vector2(565.0, 508.0), 3.35)
	await tw_paso.finished
	tw_waddle.kill()
	_vestido.rotation = 0.0
	_vestido.play("idle")
	if _saltando or not is_inside_tree():
		return
	await get_tree().create_timer(0.85).timeout
	if _saltando or not is_inside_tree():
		return

	# ACTO 2: Los 4 Cristales Elementales se elevan y encajan uno a uno con cadencia solemne
	_mostrar_subtitulo("Los cuatro cristales responden a tu paso y encienden el umbral hacia la superficie.")
	for i in range(_cristales.size()):
		if _saltando or not is_inside_tree():
			return
		var c: Sprite2D = _cristales[i]
		c.position = _vestido.position + Vector2(0.0, -54.0)
		GestorSFX.reproducir("cristal_activar", -3.0, 0.88 + float(i) * 0.14)
		var tw_c: Tween = create_tween()
		tw_c.set_parallel(true)
		tw_c.tween_property(c, "modulate:a", 1.0, 0.24)
		tw_c.tween_property(c, "position", _pos_cristales_arco[i], 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_c.tween_property(c, "scale", Vector2(0.090, 0.090), 0.58).set_trans(Tween.TRANS_BACK)
		await get_tree().create_timer(0.62).timeout

	if _saltando or not is_inside_tree():
		return
	await get_tree().create_timer(1.10).timeout
	if _saltando or not is_inside_tree():
		return

	# ACTO 3: Ignición majestuosa del vórtice dorado-violeta hacia el Teatro de la Gran Gala
	GestorSFX.reproducir("reja_magica", -2.2, 1.02)
	GestorSFX.reproducir("secreto_caverna", -3.0)
	_intensidad_temblor = 5.2
	create_tween().tween_property(self, "_intensidad_temblor", 0.0, 1.05)
	if _particulas_vortice != null:
		_particulas_vortice.emitting = true

	var tw_vort: Tween = create_tween()
	tw_vort.set_parallel(true)
	tw_vort.tween_property(self, "_vel_vortice", 3.4, 1.65).set_trans(Tween.TRANS_CUBIC)
	tw_vort.tween_property(_brillo_portal, "modulate:a", 0.96, 1.05)
	tw_vort.tween_property(_brillo_portal, "scale", Vector2(2.6, 3.2), 1.15).set_trans(Tween.TRANS_BACK)
	for i in range(_anillos_vortice.size()):
		tw_vort.tween_property(_anillos_vortice[i], "modulate:a", 0.92, 0.62).set_delay(float(i) * 0.14)
		tw_vort.tween_property(_anillos_vortice[i], "scale", Vector2.ONE, 0.80).set_delay(float(i) * 0.14).set_trans(Tween.TRANS_BACK)

	_mostrar_subtitulo("¡Un destello dorado atraviesa la tierra y eleva al vestido directo al Teatro de la Gran Gala!")
	await get_tree().create_timer(2.65).timeout
	if _saltando or not is_inside_tree():
		return

	# ACTO 4: Ascenso en espiral hacia el corazón del portal + fundido dorado + intertítulo teatral
	_vestido.play("mover")
	GestorSFX.reproducir("espejo", -2.2, 1.06)
	var tw_salto: Tween = create_tween()
	tw_salto.set_parallel(true)
	tw_salto.tween_property(_vestido, "position", CENTRO_PORTAL, 1.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_salto.tween_property(_vestido, "rotation", TAU * 2.0, 1.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_salto.tween_property(_vestido, "scale", Vector2(0.06, 0.06), 1.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var fc_salto: float = maxf(1.0, maxf(get_viewport_rect().size.x / 1280.0, get_viewport_rect().size.y / 720.0)) if get_viewport_rect().size.y > 1.0 else 1.0
	tw_salto.tween_property(_camara, "zoom", Vector2(1.24, 1.24) * fc_salto, 1.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_salto.tween_property(self, "_cam_base", CENTRO_PORTAL, 1.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_salto.tween_property(_flash_portal, "color:a", 1.0, 0.85).set_delay(1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw_salto.finished
	if _saltando or not is_inside_tree():
		return

	# Cortina de transición elegante "Acto Final · La Gran Gala SHIFT" fundiendo hacia el escenario
	if _capa_transicion_gala != null:
		var tw_tr: Tween = create_tween()
		tw_tr.tween_property(_capa_transicion_gala, "modulate:a", 1.0, 0.70).set_trans(Tween.TRANS_SINE)
		await tw_tr.finished
		if _saltando or not is_inside_tree():
			return
		await get_tree().create_timer(3.55).timeout
		if _saltando or not is_inside_tree():
			return

	if not _saltando and is_inside_tree():
		_ir_a_la_gala(true)


func _ir_a_la_gala(desde_cortina: bool = false) -> void:
	if _en_transicion:
		return
	_saltando = true
	_en_transicion = true
	GestorSFX.detener_todos()
	_telon.color = Color(0.065, 0.024, 0.095, 0.0)
	var dur: float = 0.52 if desde_cortina else 0.42
	var tw: Tween = create_tween()
	tw.tween_property(_telon, "color:a", 1.0, dur).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if is_inside_tree() and escena_destino != "" and ResourceLoader.exists(escena_destino):
		get_tree().change_scene_to_file(escena_destino)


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


func _anadir_luz(pos: Vector2, color_luz: Color, diametro: float, alpha_base: float, freq: float, amp: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _crear_radial(96, color_luz)
	sp.position = pos
	sp.scale = Vector2(diametro / 96.0, diametro / 96.0)
	sp.modulate.a = alpha_base
	sp.z_index = -1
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
		{"nombre": "mover", "fila": 1, "fps": 9.0, "orden": [0, 1, 2, 3]},
		{"nombre": "rotar", "fila": 2, "fps": 10.0, "orden": [0, 1, 2, 3]}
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
	g.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.30), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	return gt


func _aplicar_fuente(lbl: Label, tam: int, rol: String, col: Color) -> void:
	lbl.add_theme_font_override("font", _fuente_bold if rol == "bold" else _fuente_reg)
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.01, 0.06, 0.92))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
