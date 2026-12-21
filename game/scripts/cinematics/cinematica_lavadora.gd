class_name CinematicaLavadora
extends CanvasLayer

## Mini-cinemática cómica de la Lavadora Boutique (~4.2s, saltable en cualquier instante).
## - Funciona tanto en modo overlay durante Niveles 1 y 2 (pausando enemigos y peligros de forma limpia)
##   como en modo escena independiente desde el Selector de Capítulos.
## - Anima el vestido girando dentro de la escotilla circular real (638, 378.5; radio 123px)
##   de fondo_lavadora_boutique.png: llenado de agua jabonosa, centrifugado turbo a 1200 RPM con
##   temblor cómico de la lavadora, espuma volando y revelación final impecable con "¡DING!".

signal cinematica_finalizada

const ESCENA_LAVADORA_RUTA: String = "res://scenes/cinematics/cinematica_lavadora.tscn"
const ESCENA_MENU_PRINCIPAL: String = "res://scenes/menus/menu_principal.tscn"

const TEX_FONDO_LAVADORA: Texture2D = preload("res://assets/textures/cinematica_lavadora/fondo_lavadora_boutique.png")
const TEX_VESTIDO_LIMPIO: Texture2D = preload("res://assets/textures/jugador/Vestido lavanda con lazo y volantes.png")
const TEX_VESTIDO_SUCIO_DEMO: Texture2D = preload("res://assets/textures/jugador/Vestido40.png")
const SHADER_VESTIDO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")

const CENTRO_ESCOTILLA := Vector2(638.0, 378.5)
const RADIO_ESCOTILLA: float = 123.0

const COLOR_CREMA := Color(0.996, 0.968, 0.925, 1.0)
const COLOR_ORO := Color(0.95, 0.78, 0.42, 1.0)
const COLOR_AGUA_CLARA := Color(0.56, 0.92, 0.98, 0.62)
const COLOR_AGUA_PROFUNDA := Color(0.32, 0.72, 0.88, 0.72)

var textura_antes: Texture2D = null
var textura_despues: Texture2D = null
var puntos_recuperados: int = 100
var modo_overlay: bool = false

var _raiz_escena: Node2D = null
var _tambor_clip: Polygon2D = null
var _aspas_tambor: Node2D = null
var _vestido_pivote: Node2D = null
var _vestido_interno: Sprite2D = null
var _agua_fondo: Polygon2D = null
var _agua_frente: Polygon2D = null
var _espuma_interna: Array[Sprite2D] = []
var _flash_tambor: Polygon2D = null
var _vestido_revelacion: Sprite2D = null
var _particulas_brillo: GPUParticles2D = null
var _particulas_burbujas_ext: GPUParticles2D = null

var _panel_estado: PanelContainer = null
var _est_panel_estado: StyleBoxFlat = null
var _lbl_programa: Label = null
var _lbl_rpm: Label = null
var _lbl_saltar: Label = null
var _flash_pantalla: ColorRect = null
var _telon: ColorRect = null

var _fuente_serif: SystemFont = null
var _fuente_bold: SystemFont = null
var _fuente_reg: SystemFont = null

var _tiempo: float = 0.0
var _vel_giro: float = 0.0
var _radio_orbita: float = 0.0
var _angulo_orbita: float = 0.0
var _nivel_agua: float = 0.0
var _intensidad_temblor: float = 0.0
var _rpm_actual: float = 0.0
var _escala_base_interno: float = 0.112
var _escala_objetivo_revelacion: float = 0.185
var _pausa_previa: bool = false
var _finalizando: bool = false


## Lanza la cinemática como overlay pausando temporalmente la partida actual.
static func reproducir_overlay(
	arbol: SceneTree,
	tex_antes: Texture2D,
	tex_despues: Texture2D,
	recuperacion: int = 25
) -> CinematicaLavadora:
	var escena: PackedScene = load(ESCENA_LAVADORA_RUTA) as PackedScene
	if escena == null or arbol == null or arbol.current_scene == null:
		return null
	var inst: CinematicaLavadora = escena.instantiate() as CinematicaLavadora
	inst.modo_overlay = true
	inst.textura_antes = tex_antes if tex_antes != null else TEX_VESTIDO_SUCIO_DEMO
	inst.textura_despues = tex_despues if tex_despues != null else TEX_VESTIDO_LIMPIO
	inst.puntos_recuperados = recuperacion
	arbol.current_scene.add_child(inst)
	return inst


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS

	if textura_antes == null:
		textura_antes = TEX_VESTIDO_SUCIO_DEMO
	if textura_despues == null:
		textura_despues = TEX_VESTIDO_LIMPIO

	if modo_overlay:
		_pausa_previa = get_tree().paused
		get_tree().paused = true
		GestorMusica.establecer_atenuacion(true)
	else:
		get_tree().paused = false
		GestorMusica.establecer_atenuacion(false)
		GestorMusica.establecer_silencio_evento(false)
		GestorMusica.establecer_persecucion(false, "", true)
		GestorMusica.reproducir("boutique", -11.5, 0.65)

	_inicializar_fuentes()
	_construir_escenario_lavadora()
	_construir_ui()
	call_deferred("_reproducir_ciclo_lavado")


func _input(event: InputEvent) -> void:
	if _finalizando or _tiempo < 0.28:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		get_viewport().set_input_as_handled()
		_cerrar_cinematica()


func _process(delta: float) -> void:
	_tiempo += delta

	# 1. Rotación del tambor metálico y del vestido en órbita centrífuga
	if _aspas_tambor != null:
		_aspas_tambor.rotation += _vel_giro * 0.55 * delta

	if _vestido_pivote != null and _vestido_interno != null and _vestido_pivote.visible:
		_angulo_orbita += _vel_giro * delta
		_vestido_pivote.position = Vector2(
			cos(_angulo_orbita) * _radio_orbita,
			sin(_angulo_orbita) * _radio_orbita
		)
		_vestido_interno.rotation += _vel_giro * 1.45 * delta
		# Aplastamiento cómico cuando alcanza velocidad centrífuga
		var factor_centr: float = clampf(_vel_giro / 24.0, 0.0, 1.0)
		var pulso_sq: float = sin(_tiempo * 34.0) * 0.06 * factor_centr
		_vestido_interno.scale = Vector2(
			_escala_base_interno * (1.0 + factor_centr * 0.14 + pulso_sq),
			_escala_base_interno * (1.0 - factor_centr * 0.10 - pulso_sq)
		)

	# 2. Oleaje animado del agua jabonosa dentro del tambor
	_actualizar_olas_agua()

	# 3. Burbujas y espuma girando dentro de la escotilla
	for i in range(_espuma_interna.size()):
		var b: Sprite2D = _espuma_interna[i]
		if not is_instance_valid(b):
			continue
		var r_base: float = float(b.get_meta("radio", 72.0))
		var fase: float = float(b.get_meta("fase", 0.0))
		var mult: float = float(b.get_meta("mult", 1.0))
		var ang: float = fase + _angulo_orbita * mult + _tiempo * 1.4
		var r_actual: float = r_base * (0.72 + 0.28 * clampf(_vel_giro / 18.0, 0.0, 1.0))
		b.position = Vector2(cos(ang) * r_actual, sin(ang) * r_actual)
		b.modulate.a = clampf(_nivel_agua * 1.35, 0.0, 0.92)

	# 4. Sacudida y bote cómico de toda la lavadora en modo centrifugado turbo (centrado dinámico al viewport)
	if _raiz_escena != null:
		if _intensidad_temblor > 0.05:
			var dx: float = sin(_tiempo * 56.0) * _intensidad_temblor
			var dy: float = absf(sin(_tiempo * 28.0)) * -_intensidad_temblor * 0.85
			_actualizar_encuadre_viewport(Vector2(dx, dy))
			_raiz_escena.rotation = sin(_tiempo * 42.0) * (_intensidad_temblor * 0.0022)
		else:
			_actualizar_encuadre_viewport(Vector2.ZERO)
			_raiz_escena.rotation = 0.0

	if _lbl_rpm != null and _rpm_actual >= 0.0:
		_lbl_rpm.text = "%d RPM" % int(round(_rpm_actual))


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


func _construir_escenario_lavadora() -> void:
	# Fondo de seguridad en bordes al sacudirse la lavadora
	var respaldo := ColorRect.new()
	respaldo.set_anchors_preset(Control.PRESET_FULL_RECT)
	respaldo.color = Color(0.95, 0.84, 0.78, 1.0)
	add_child(respaldo)

	# Contenedor pivoteado en el centro del viewport (cubre pantalla completa en cualquier proporción)
	_raiz_escena = Node2D.new()
	add_child(_raiz_escena)
	_actualizar_encuadre_viewport(Vector2.ZERO)

	var fondo := Sprite2D.new()
	fondo.texture = TEX_FONDO_LAVADORA
	fondo.centered = true
	var sz: Vector2 = TEX_FONDO_LAVADORA.get_size()
	if sz.x > 0.0 and sz.y > 0.0:
		fondo.scale = Vector2(1280.0 / sz.x, 720.0 / sz.y)
	fondo.z_index = 0
	_raiz_escena.add_child(fondo)

	# Interior circular del tambor (todo contenido matemáticamente dentro del radio de la escotilla)
	var pos_esc_local := CENTRO_ESCOTILLA - Vector2(640.0, 360.0)
	_tambor_clip = Polygon2D.new()
	_tambor_clip.position = pos_esc_local
	_tambor_clip.polygon = _crear_circulo(RADIO_ESCOTILLA, 56)
	_tambor_clip.color = Color(0.11, 0.17, 0.28, 1.0)
	_tambor_clip.antialiased = true
	_tambor_clip.z_index = 2
	_raiz_escena.add_child(_tambor_clip)

	# Interior metálico del tambor con 3 palas radiales giratorias
	var anillo_fondo := Polygon2D.new()
	anillo_fondo.polygon = _crear_circulo(66.0, 32)
	anillo_fondo.color = Color(0.16, 0.24, 0.38, 1.0)
	_tambor_clip.add_child(anillo_fondo)

	# Aspas radiales metálicas del tambor estrictamente dentro del radio circular
	_aspas_tambor = Node2D.new()
	_tambor_clip.add_child(_aspas_tambor)
	for k in range(3):
		var pala := Polygon2D.new()
		pala.rotation = float(k) * (TAU / 3.0)
		pala.polygon = PackedVector2Array([
			Vector2(56.0, -9.0),
			Vector2(118.0, -14.0),
			Vector2(118.0, 14.0),
			Vector2(56.0, 9.0)
		])
		pala.color = Color(0.24, 0.34, 0.50, 0.85)
		_aspas_tambor.add_child(pala)

	# Capa de agua trasera (polígono circular exacto, jamás sobresale de la escotilla)
	_agua_fondo = Polygon2D.new()
	_agua_fondo.color = COLOR_AGUA_PROFUNDA
	_agua_fondo.antialiased = true
	_agua_fondo.z_index = 1
	_tambor_clip.add_child(_agua_fondo)

	# Vestido dentro del tambor (comienza dentro de la escotilla apareciendo al entrar)
	_vestido_pivote = Node2D.new()
	_vestido_pivote.position = Vector2(0.0, 26.0)
	_vestido_pivote.scale = Vector2(0.22, 0.22)
	_vestido_pivote.modulate.a = 0.0
	_vestido_pivote.z_index = 2
	_tambor_clip.add_child(_vestido_pivote)

	_vestido_interno = Sprite2D.new()
	_vestido_interno.texture = textura_antes
	_escala_base_interno = _escala_para_altura(textura_antes, 126.0)
	_vestido_interno.scale = Vector2(_escala_base_interno, _escala_base_interno)
	_vestido_pivote.add_child(_vestido_interno)

	# Capa de agua delantera + espuma jabonosa flotante (estrictamente dentro del círculo)
	_agua_frente = Polygon2D.new()
	_agua_frente.color = COLOR_AGUA_CLARA
	_agua_frente.antialiased = true
	_agua_frente.z_index = 3
	_tambor_clip.add_child(_agua_frente)

	var tex_burbuja: GradientTexture2D = _crear_burbuja(26)
	for i in range(18):
		var sp_b := Sprite2D.new()
		sp_b.texture = tex_burbuja
		var esc_b: float = randf_range(0.45, 1.15)
		sp_b.scale = Vector2(esc_b, esc_b)
		sp_b.modulate = Color(0.92, 0.98, 1.0, 0.0)
		sp_b.set_meta("radio", randf_range(28.0, 96.0))
		sp_b.set_meta("fase", float(i) * (TAU / 18.0))
		sp_b.set_meta("mult", randf_range(0.75, 1.35))
		sp_b.z_index = 4
		_tambor_clip.add_child(sp_b)
		_espuma_interna.append(sp_b)

	# Destello mágico dentro del cristal al quedar limpio
	_flash_tambor = Polygon2D.new()
	_flash_tambor.polygon = _crear_circulo(RADIO_ESCOTILLA + 2.0, 48)
	_flash_tambor.color = Color(0.88, 0.98, 1.0, 0.0)
	_flash_tambor.z_index = 5
	_tambor_clip.add_child(_flash_tambor)

	# Reflejo curvo del cristal de la escotilla (por encima del contenido interno)
	var reflejo := Polygon2D.new()
	reflejo.position = pos_esc_local
	reflejo.polygon = PackedVector2Array([
		Vector2(-86.0, -68.0),
		Vector2(-52.0, -96.0),
		Vector2(-12.0, -104.0),
		Vector2(-24.0, -76.0),
		Vector2(-60.0, -52.0),
		Vector2(-82.0, -24.0)
	])
	reflejo.color = Color(1.0, 1.0, 1.0, 0.24)
	reflejo.antialiased = true
	reflejo.z_index = 6
	_raiz_escena.add_child(reflejo)

	# Pompas de jabón escapando fuera de la lavadora durante el centrifugado turbo
	_particulas_burbujas_ext = GPUParticles2D.new()
	_particulas_burbujas_ext.position = pos_esc_local
	_particulas_burbujas_ext.emitting = false
	_particulas_burbujas_ext.amount = 28
	_particulas_burbujas_ext.lifetime = 1.6
	_particulas_burbujas_ext.texture = tex_burbuja
	_particulas_burbujas_ext.z_index = 8
	var mat_b := ParticleProcessMaterial.new()
	mat_b.particle_flag_disable_z = true
	mat_b.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mat_b.emission_ring_radius = 132.0
	mat_b.emission_ring_inner_radius = 112.0
	mat_b.direction = Vector3(0.0, -1.0, 0.0)
	mat_b.spread = 180.0
	mat_b.initial_velocity_min = 45.0
	mat_b.initial_velocity_max = 115.0
	mat_b.gravity = Vector3(0.0, -45.0, 0.0)
	mat_b.scale_min = 0.45
	mat_b.scale_max = 1.15
	_particulas_burbujas_ext.process_material = mat_b
	_raiz_escena.add_child(_particulas_burbujas_ext)

	# Vestido limpio saltando hacia fuera en el clímax "¡DING!"
	_vestido_revelacion = Sprite2D.new()
	_vestido_revelacion.texture = textura_despues
	_escala_objetivo_revelacion = _escala_para_altura(textura_despues, 248.0)
	_vestido_revelacion.position = pos_esc_local
	_vestido_revelacion.scale = Vector2(0.04, 0.04)
	_vestido_revelacion.visible = false
	_vestido_revelacion.z_index = 14
	var mat_rv := ShaderMaterial.new()
	mat_rv.shader = SHADER_VESTIDO
	mat_rv.set_shader_parameter("color_outline", Color(1.0, 0.96, 0.72, 0.98))
	mat_rv.set_shader_parameter("grosor_outline", 6.0)
	mat_rv.set_shader_parameter("brillo_vestido", 1.16)
	mat_rv.set_shader_parameter("saturacion_vestido", 1.16)
	mat_rv.set_shader_parameter("intensidad_destello", 0.35)
	_vestido_revelacion.material = mat_rv
	_raiz_escena.add_child(_vestido_revelacion)

	# Estallido de chispas doradas y celestes al salir impecable
	_particulas_brillo = GPUParticles2D.new()
	_particulas_brillo.position = pos_esc_local
	_particulas_brillo.emitting = false
	_particulas_brillo.one_shot = true
	_particulas_brillo.explosiveness = 0.92
	_particulas_brillo.amount = 42
	_particulas_brillo.lifetime = 1.15
	_particulas_brillo.texture = _crear_radial(16, Color.WHITE)
	_particulas_brillo.z_index = 13
	var mat_st := ParticleProcessMaterial.new()
	mat_st.particle_flag_disable_z = true
	mat_st.direction = Vector3(0.0, -1.0, 0.0)
	mat_st.spread = 180.0
	mat_st.initial_velocity_min = 120.0
	mat_st.initial_velocity_max = 290.0
	mat_st.gravity = Vector3(0.0, 90.0, 0.0)
	mat_st.scale_min = 0.45
	mat_st.scale_max = 1.25
	var g_st := Gradient.new()
	g_st.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g_st.colors = PackedColorArray([
		Color(1.0, 0.96, 0.65, 1.0),
		Color(0.64, 0.96, 1.0, 0.95),
		Color(0.92, 0.72, 1.0, 0.0)
	])
	var gt_st := GradientTexture1D.new()
	gt_st.gradient = g_st
	mat_st.color_ramp = gt_st
	_particulas_brillo.process_material = mat_st
	_raiz_escena.add_child(_particulas_brillo)


func _construir_ui() -> void:
	_flash_pantalla = ColorRect.new()
	_flash_pantalla.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_pantalla.color = Color(0.94, 0.98, 1.0, 0.0)
	_flash_pantalla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_pantalla)

	# Tarjeta flotante superior estilo etiqueta de lavandería de Alta Costura
	_panel_estado = PanelContainer.new()
	_panel_estado.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel_estado.offset_left = -290.0
	_panel_estado.offset_top = 18.0
	_panel_estado.offset_right = 290.0
	_panel_estado.offset_bottom = 86.0
	_est_panel_estado = StyleBoxFlat.new()
	_est_panel_estado.bg_color = Color(0.14, 0.07, 0.20, 0.94)
	_est_panel_estado.border_color = COLOR_ORO
	_est_panel_estado.set_border_width_all(2)
	_est_panel_estado.set_corner_radius_all(14)
	_est_panel_estado.shadow_color = Color(0.05, 0.02, 0.09, 0.46)
	_est_panel_estado.shadow_size = 12
	_panel_estado.add_theme_stylebox_override("panel", _est_panel_estado)
	add_child(_panel_estado)

	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 20)
	mg.add_theme_constant_override("margin_right", 20)
	mg.add_theme_constant_override("margin_top", 8)
	mg.add_theme_constant_override("margin_bottom", 8)
	_panel_estado.add_child(mg)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mg.add_child(hb)

	hb.add_child(IconoVectorial.crear("estrella", 20.0, COLOR_ORO))

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	_lbl_programa = Label.new()
	_lbl_programa.text = "LAVANDERÍA BOUTIQUE · PROGRAMA DELICADO"
	_lbl_programa.add_theme_font_override("font", _fuente_bold)
	_lbl_programa.add_theme_font_size_override("font_size", 15)
	_lbl_programa.add_theme_color_override("font_color", COLOR_CREMA)
	vb.add_child(_lbl_programa)

	var lbl_sub := Label.new()
	lbl_sub.text = "Tratamiento de seda lavanda con espuma de alta costura"
	lbl_sub.add_theme_font_override("font", _fuente_reg)
	lbl_sub.add_theme_font_size_override("font_size", 12)
	lbl_sub.add_theme_color_override("font_color", Color(0.88, 0.82, 0.94, 0.90))
	vb.add_child(lbl_sub)

	var badge_rpm := PanelContainer.new()
	var est_rpm := StyleBoxFlat.new()
	est_rpm.bg_color = Color(0.24, 0.14, 0.34, 1.0)
	est_rpm.border_color = Color(0.62, 0.94, 1.0, 0.85)
	est_rpm.set_border_width_all(1)
	est_rpm.set_corner_radius_all(9)
	est_rpm.content_margin_left = 10.0
	est_rpm.content_margin_right = 10.0
	est_rpm.content_margin_top = 4.0
	est_rpm.content_margin_bottom = 4.0
	badge_rpm.add_theme_stylebox_override("panel", est_rpm)
	hb.add_child(badge_rpm)

	_lbl_rpm = Label.new()
	_lbl_rpm.text = "0 RPM"
	_lbl_rpm.custom_minimum_size = Vector2(76.0, 0.0)
	_lbl_rpm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_rpm.add_theme_font_override("font", _fuente_bold)
	_lbl_rpm.add_theme_font_size_override("font_size", 14)
	_lbl_rpm.add_theme_color_override("font_color", Color(0.72, 0.96, 1.0, 1.0))
	badge_rpm.add_child(_lbl_rpm)

	_lbl_saltar = Label.new()
	_lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lbl_saltar.offset_left = -265.0
	_lbl_saltar.offset_top = -42.0
	_lbl_saltar.offset_right = -22.0
	_lbl_saltar.offset_bottom = -14.0
	_lbl_saltar.text = "[Espacio / E] Saltar lavado"
	_lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_saltar.add_theme_font_override("font", _fuente_bold)
	_lbl_saltar.add_theme_font_size_override("font_size", 14)
	_lbl_saltar.add_theme_color_override("font_color", Color(0.26, 0.14, 0.24, 0.90))
	add_child(_lbl_saltar)

	_telon = ColorRect.new()
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.color = Color(0.10, 0.05, 0.15, 1.0)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_telon)


func _reproducir_ciclo_lavado() -> void:
	# Entrada rápida con fade
	var tw_in: Tween = _crear_tween_pausa()
	tw_in.tween_property(_telon, "color:a", 0.0, 0.26)

	# FASE 1: El vestido entra dentro del tambor y ¡CLACK! se cierra la escotilla
	var tw_ent: Tween = _crear_tween_pausa()
	tw_ent.set_parallel(true)
	tw_ent.tween_property(_vestido_pivote, "position", Vector2.ZERO, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_ent.tween_property(_vestido_pivote, "scale", Vector2.ONE, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_ent.tween_property(_vestido_pivote, "modulate:a", 1.0, 0.30)
	await tw_ent.finished
	if _finalizando or not is_inside_tree():
		return

	GestorSFX.reproducir("lavadora_puerta", -2.0)
	await _esperar(0.32)
	if _finalizando or not is_inside_tree():
		return

	# FASE 2: Llenado de agua espumosa e inicio suave del tambor
	GestorSFX.reproducir("lavadora_centrifugado", -3.0)
	var tw_f2: Tween = _crear_tween_pausa()
	tw_f2.set_parallel(true)
	tw_f2.tween_property(self, "_nivel_agua", 0.58, 0.95).set_trans(Tween.TRANS_SINE)
	tw_f2.tween_property(self, "_vel_giro", 6.8, 0.95)
	tw_f2.tween_property(self, "_radio_orbita", 30.0, 0.95)
	tw_f2.tween_property(self, "_rpm_actual", 380.0, 0.95)
	tw_f2.tween_property(self, "_intensidad_temblor", 2.4, 0.95)
	await _esperar(1.12)
	if _finalizando or not is_inside_tree():
		return

	# FASE 3: ¡CENTRIFUGADO TURBO 1200 RPM! (la lavadora bota y salen pompas por los bordes)
	_lbl_programa.text = "¡CENTRIFUGADO TURBO · QUITA-MANCHAS PRO!"
	_lbl_programa.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	_est_panel_estado.border_color = Color(0.56, 0.94, 1.0, 1.0)
	if _particulas_burbujas_ext != null:
		_particulas_burbujas_ext.emitting = true

	var tw_turbo: Tween = _crear_tween_pausa()
	tw_turbo.set_parallel(true)
	tw_turbo.tween_property(self, "_vel_giro", 25.0, 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw_turbo.tween_property(self, "_radio_orbita", 44.0, 1.05)
	tw_turbo.tween_property(self, "_rpm_actual", 1200.0, 1.05)
	tw_turbo.tween_property(self, "_intensidad_temblor", 8.5, 1.05)
	await _esperar(1.65)
	if _finalizando or not is_inside_tree():
		return

	# Cambio mágico a la textura limpia con destello celeste dentro del cristal
	_vestido_interno.texture = textura_despues
	_escala_base_interno = _escala_para_altura(textura_despues, 126.0)
	if _flash_tambor != null:
		_flash_tambor.color.a = 0.72
		_crear_tween_pausa().tween_property(_flash_tambor, "color:a", 0.0, 0.48)

	# Frenado suave y vaciado del agua
	var tw_freno: Tween = _crear_tween_pausa()
	tw_freno.set_parallel(true)
	tw_freno.tween_property(self, "_vel_giro", 0.0, 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_freno.tween_property(self, "_radio_orbita", 0.0, 0.88)
	tw_freno.tween_property(self, "_rpm_actual", 0.0, 0.88)
	tw_freno.tween_property(self, "_nivel_agua", 0.0, 0.80)
	tw_freno.tween_property(self, "_intensidad_temblor", 0.0, 0.72)
	await _esperar(0.95)
	if _finalizando or not is_inside_tree():
		return

	if _particulas_burbujas_ext != null:
		_particulas_burbujas_ext.emitting = false

	# FASE 4: ¡DING! El vestido sale reluciente y perfumado
	GestorSFX.reproducir("lavadora_ding", -1.8)
	GestorSFX.reproducir("limpieza", -4.5, 1.12)
	if puntos_recuperados >= 100:
		_lbl_programa.text = "¡IMPECABLE Y PERFUMADO! (100% INTEGRIDAD)"
	else:
		_lbl_programa.text = "¡IMPECABLE Y PERFUMADO! (+%d%% INTEGRIDAD)" % puntos_recuperados
	_lbl_programa.add_theme_color_override("font_color", Color(0.74, 1.0, 0.78, 1.0))
	_est_panel_estado.border_color = COLOR_ORO

	_vestido_pivote.visible = false
	_vestido_revelacion.visible = true
	_vestido_revelacion.scale = Vector2(0.05, 0.05)
	_vestido_revelacion.rotation = -0.25

	if _particulas_brillo != null:
		_particulas_brillo.restart()
	if _flash_pantalla != null:
		_flash_pantalla.color.a = 0.45
		_crear_tween_pausa().tween_property(_flash_pantalla, "color:a", 0.0, 0.48)

	var tw_pop: Tween = _crear_tween_pausa()
	tw_pop.set_parallel(true)
	tw_pop.tween_property(_vestido_revelacion, "scale", Vector2(_escala_objetivo_revelacion, _escala_objetivo_revelacion), 0.62).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw_pop.tween_property(_vestido_revelacion, "rotation", 0.0, 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await _esperar(0.62)
	if _finalizando or not is_inside_tree():
		return

	# Balanceo alegre del vestido recién lavado antes de volver al juego
	var tw_baila := _crear_tween_pausa()
	tw_baila.tween_property(_vestido_revelacion, "rotation", 0.09, 0.28).set_trans(Tween.TRANS_SINE)
	tw_baila.tween_property(_vestido_revelacion, "rotation", -0.09, 0.34).set_trans(Tween.TRANS_SINE)
	tw_baila.tween_property(_vestido_revelacion, "rotation", 0.05, 0.28).set_trans(Tween.TRANS_SINE)
	tw_baila.tween_property(_vestido_revelacion, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_SINE)

	await _esperar(1.24)
	if not _finalizando and is_inside_tree():
		_cerrar_cinematica()


func _cerrar_cinematica() -> void:
	if _finalizando:
		return
	_finalizando = true
	GestorSFX.detener_todos()

	var tw_out: Tween = _crear_tween_pausa()
	tw_out.tween_property(_telon, "color:a", 1.0, 0.28)
	await tw_out.finished

	if modo_overlay:
		GestorMusica.establecer_atenuacion(false)
		if is_inside_tree():
			get_tree().paused = _pausa_previa
		cinematica_finalizada.emit()
		queue_free()
	else:
		cinematica_finalizada.emit()
		if is_inside_tree() and ResourceLoader.exists(ESCENA_MENU_PRINCIPAL):
			get_tree().change_scene_to_file(ESCENA_MENU_PRINCIPAL)


func _actualizar_olas_agua() -> void:
	if _agua_fondo == null or _agua_frente == null:
		return
	if _nivel_agua <= 0.015:
		_agua_fondo.visible = false
		_agua_frente.visible = false
		return
	_agua_fondo.visible = true
	_agua_frente.visible = true
	var r_agua: float = RADIO_ESCOTILLA - 2.0
	var y_base: float = lerpf(r_agua - 4.0, -r_agua * 0.18, clampf(_nivel_agua, 0.0, 1.0))
	var amp: float = 5.0 + clampf(_vel_giro * 0.42, 0.0, 11.0)
	_agua_fondo.polygon = _construir_poligono_ola_circular(r_agua, y_base - 5.0, amp * 0.80, _tiempo * 6.5 + 1.4)
	_agua_frente.polygon = _construir_poligono_ola_circular(r_agua, y_base, amp, _tiempo * 8.2)


## Construye un polígono de agua con superficie ondulada recortado MATEMÁTICAMENTE al círculo interior
## de la escotilla (x² + y² <= radio²), imposible de sobresalir jamás por fuera del aro metálico.
func _construir_poligono_ola_circular(radio: float, y_superficie: float, amplitud: float, fase: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var y_c: float = clampf(y_superficie, -radio + 8.0, radio - 4.0)
	var half_w: float = sqrt(maxf(0.0, radio * radio - y_c * y_c))
	if half_w < 4.0:
		return pts

	# 1. Superficie ondulada de izquierda (-half_w) a derecha (+half_w), suavizada en los extremos al aro
	var pasos_ola: int = 28
	for i in range(pasos_ola + 1):
		var frac: float = float(i) / float(pasos_ola)
		var x: float = lerpf(-half_w, half_w, frac)
		var envolvente_bordes: float = sin(frac * PI)
		var y_max_circ: float = sqrt(maxf(0.0, radio * radio - x * x)) - 1.0
		var y_ola: float = clampf(y_c + sin(frac * TAU * 1.6 + fase) * amplitud * envolvente_bordes, -y_max_circ, y_max_circ)
		pts.append(Vector2(x, y_ola))

	# 2. Arco circular inferior exacto de derecha (ang_der) a izquierda (ang_izq) pasando por +PI/2 (abajo)
	var ang_der: float = atan2(y_c, half_w)
	var ang_izq: float = PI - ang_der
	var pasos_arco: int = 32
	for j in range(1, pasos_arco):
		var frac_a: float = float(j) / float(pasos_arco)
		var ang: float = lerpf(ang_der, ang_izq, frac_a)
		pts.append(Vector2(cos(ang) * radio, sin(ang) * radio))

	return pts


func _actualizar_encuadre_viewport(offset_temblor: Vector2 = Vector2.ZERO) -> void:
	if _raiz_escena == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)
	var esc: float = maxf(vp.x / 1280.0, vp.y / 720.0) * 1.04
	_raiz_escena.scale = Vector2(esc, esc)
	_raiz_escena.position = vp * 0.5 + offset_temblor * esc


func _crear_tween_pausa() -> Tween:
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return tw


func _escala_para_altura(tex: Texture2D, alto_px: float) -> float:
	if tex == null:
		return 0.12
	var h: float = tex.get_size().y
	if h <= 1.0:
		return 0.12
	return alto_px / h


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, false, true).timeout


func _crear_circulo(radio: float, lados: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(lados):
		var a: float = (float(i) / float(lados)) * TAU
		pts.append(Vector2(cos(a) * radio, sin(a) * radio))
	return pts


func _crear_burbuja(tam: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.58, 0.84, 1.0])
	g.colors = PackedColorArray([
		Color(0.84, 0.98, 1.0, 0.34),
		Color(0.76, 0.94, 1.0, 0.52),
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.42, 0.40)
	gt.fill_to = Vector2(0.50, 0.0)
	return gt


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
