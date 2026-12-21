extends Control

## Prólogo cinematográfico minimalista al iniciar una nueva partida:
## 1. Epígrafe de Alta Costura en francés con traducción sutil en el vacío negro.
## 2. Tres breves estrofas poéticas apareciendo y desvaneciéndose de una en una.
## 3. Aparición en foco del Shift Dress animado sobre "CAPÍTULO I · LA BOUTIQUE".
## 4. Cierre circular Iris con borde dorado que enlaza con la apertura desde el probador del Nivel 1.

const SHADER_CONTORNO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")
const SHADER_IRIS: Shader = preload("res://assets/shaders/transicion_iris.gdshader")
const SHEET_VESTIDO_100: Texture2D = preload("res://assets/textures/jugador/animaciones/vestido_sheet_100.png")

const COLOR_MARFIL := Color(0.985, 0.965, 0.935, 1.0)
const COLOR_ORO := Color(0.95, 0.78, 0.42, 1.0)
const COLOR_LAVANDA := Color(0.87, 0.72, 1.0, 1.0)
const COLOR_SUBTIL := Color(0.76, 0.68, 0.78, 0.86)

@export_file("*.tscn") var escena_destino: String = "res://scenes/levels/nivel_1.tscn"

var _fuente_cita: SystemFont = null
var _fuente_verso: SystemFont = null
var _fuente_titulo: SystemFont = null
var _fuente_ui: SystemFont = null

var _grupo_cita: VBoxContainer = null
var _linea_ornamento: ColorRect = null
var _lbl_cita_fr: Label = null
var _lbl_cita_es: Label = null
var _lbl_cita_autor: Label = null

var _lbl_verso: Label = null

var _escena_vestido: Control = null
var _foco_vertical: Sprite2D = null
var _halo_vestido: Sprite2D = null
var _vestido_anim: AnimatedSprite2D = null
var _chispas_vestido: GPUParticles2D = null
var _rotulo_capitulo: VBoxContainer = null

var _capa_iris: ColorRect = null
var _mat_iris: ShaderMaterial = null
var _telon_inicio: ColorRect = null

var _tiempo: float = 0.0
var _saltando: bool = false
var _en_transicion: bool = false


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.reproducir("prologo", -10.5, 0.90)
	_inicializar_fuentes()
	_construir_vacio_y_polvo()
	_construir_acto_cita()
	_construir_acto_versos()
	_construir_acto_vestido()
	_construir_ui_omitir_y_transiciones()
	call_deferred("_reproducir_secuencia")


func _process(delta: float) -> void:
	_tiempo += delta
	if _vestido_anim != null and _escena_vestido != null and _escena_vestido.visible:
		var onda: float = sin(_tiempo * 1.65)
		_vestido_anim.position.y = -32.0 + onda * -5.0
		_vestido_anim.rotation = sin(_tiempo * 0.95) * 0.025
	if _halo_vestido != null and _escena_vestido != null and _escena_vestido.visible:
		var p: float = 0.94 + 0.08 * sin(_tiempo * 1.5)
		_halo_vestido.scale = Vector2(2.8 * p, 3.4 * p)


func _unhandled_input(event: InputEvent) -> void:
	if _en_transicion:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		_saltando = true
		_transicionar_a_boutique(0.40)


func _inicializar_fuentes() -> void:
	_fuente_cita = _crear_fuente(["Palatino Linotype", "Georgia", "Book Antiqua", "Times New Roman"], 600, true)
	_fuente_verso = _crear_fuente(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman"], 500, false)
	_fuente_titulo = _crear_fuente(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman"], 700, false)
	_fuente_ui = _crear_fuente(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI"], 600, false)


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


func _construir_vacio_y_polvo() -> void:
	# Fondo negro-obsidiana minimalista
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.025, 0.015, 0.040, 1.0)
	add_child(fondo)

	# Motas diminutas plateadas/doradas flotando con extrema calma
	var polvo := GPUParticles2D.new()
	polvo.position = Vector2(640.0, 360.0)
	polvo.amount = 24
	polvo.lifetime = 6.2
	polvo.texture = _crear_radial(10, Color.WHITE)
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_disable_z = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(600.0, 340.0, 0.0)
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 22.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 14.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.16
	pm.scale_max = 0.42
	var pg := Gradient.new()
	pg.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	pg.colors = PackedColorArray([
		Color(0.95, 0.88, 0.72, 0.0),
		Color(0.95, 0.88, 0.74, 0.34),
		Color(0.84, 0.68, 1.0, 0.0)
	])
	var pgt := GradientTexture1D.new()
	pgt.gradient = pg
	pm.color_ramp = pgt
	polvo.process_material = pm
	add_child(polvo)


func _construir_acto_cita() -> void:
	_grupo_cita = VBoxContainer.new()
	_grupo_cita.set_anchors_preset(Control.PRESET_CENTER)
	_grupo_cita.offset_left = -520.0
	_grupo_cita.offset_right = 520.0
	_grupo_cita.offset_top = -140.0
	_grupo_cita.offset_bottom = 140.0
	_grupo_cita.alignment = BoxContainer.ALIGNMENT_CENTER
	_grupo_cita.add_theme_constant_override("separation", 16)
	add_child(_grupo_cita)

	_lbl_cita_fr = Label.new()
	_lbl_cita_fr.text = "«La mode passe, le style reste.»"
	_lbl_cita_fr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_cita_fr.modulate.a = 0.0
	_lbl_cita_fr.add_theme_font_override("font", _fuente_cita)
	_lbl_cita_fr.add_theme_font_size_override("font_size", 40)
	_lbl_cita_fr.add_theme_color_override("font_color", COLOR_MARFIL)
	_grupo_cita.add_child(_lbl_cita_fr)

	# Filigrana horizontal minimalista con rombo central
	var fila_orn := HBoxContainer.new()
	fila_orn.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_orn.add_theme_constant_override("separation", 14)
	_grupo_cita.add_child(fila_orn)

	_linea_ornamento = ColorRect.new()
	_linea_ornamento.custom_minimum_size = Vector2(360.0, 1.5)
	_linea_ornamento.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_linea_ornamento.pivot_offset = Vector2(180.0, 0.75)
	_linea_ornamento.scale = Vector2(0.0, 1.0)
	_linea_ornamento.color = Color(0.95, 0.78, 0.42, 0.68)
	fila_orn.add_child(_linea_ornamento)

	_lbl_cita_es = Label.new()
	_lbl_cita_es.text = "«La moda pasa; el estilo permanece.»"
	_lbl_cita_es.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_cita_es.modulate.a = 0.0
	_lbl_cita_es.add_theme_font_override("font", _fuente_verso)
	_lbl_cita_es.add_theme_font_size_override("font_size", 21)
	_lbl_cita_es.add_theme_color_override("font_color", COLOR_ORO)
	_grupo_cita.add_child(_lbl_cita_es)

	_lbl_cita_autor = Label.new()
	_lbl_cita_autor.text = "— Máxima de la Alta Costura"
	_lbl_cita_autor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_cita_autor.modulate.a = 0.0
	_lbl_cita_autor.add_theme_font_override("font", _fuente_cita)
	_lbl_cita_autor.add_theme_font_size_override("font_size", 16)
	_lbl_cita_autor.add_theme_color_override("font_color", COLOR_SUBTIL)
	_grupo_cita.add_child(_lbl_cita_autor)


func _construir_acto_versos() -> void:
	_lbl_verso = Label.new()
	_lbl_verso.set_anchors_preset(Control.PRESET_CENTER)
	_lbl_verso.offset_left = -520.0
	_lbl_verso.offset_right = 520.0
	_lbl_verso.offset_top = -110.0
	_lbl_verso.offset_bottom = 110.0
	_lbl_verso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_verso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_verso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_verso.modulate.a = 0.0
	_lbl_verso.add_theme_font_override("font", _fuente_verso)
	_lbl_verso.add_theme_font_size_override("font_size", 30)
	_lbl_verso.add_theme_color_override("font_color", COLOR_MARFIL)
	_lbl_verso.add_theme_constant_override("line_spacing", 14)
	add_child(_lbl_verso)


func _construir_acto_vestido() -> void:
	_escena_vestido = Control.new()
	_escena_vestido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_escena_vestido.visible = false
	_escena_vestido.modulate.a = 0.0
	add_child(_escena_vestido)

	var centro_2d := Control.new()
	centro_2d.set_anchors_preset(Control.PRESET_CENTER)
	_escena_vestido.add_child(centro_2d)

	var raiz := Node2D.new()
	centro_2d.add_child(raiz)

	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Haz vertical de foco iluminando el vestido en medio de la oscuridad
	_foco_vertical = Sprite2D.new()
	_foco_vertical.texture = _crear_radial(160, Color(1.0, 0.88, 0.62, 0.36))
	_foco_vertical.position = Vector2(0.0, -70.0)
	_foco_vertical.scale = Vector2(2.2, 5.2)
	_foco_vertical.material = mat_add
	raiz.add_child(_foco_vertical)

	_halo_vestido = Sprite2D.new()
	_halo_vestido.texture = _crear_radial(128, Color(0.88, 0.64, 1.0, 0.56))
	_halo_vestido.position = Vector2(0.0, -32.0)
	_halo_vestido.scale = Vector2(2.8, 3.4)
	_halo_vestido.material = mat_add
	raiz.add_child(_halo_vestido)

	# Vestido animado real con ciclo ping-pong fluido y contorno luminoso
	_vestido_anim = AnimatedSprite2D.new()
	_vestido_anim.sprite_frames = _crear_frames_vestido_fluido()
	_vestido_anim.play("idle")
	_vestido_anim.position = Vector2(0.0, -32.0)
	_vestido_anim.scale = Vector2(0.88, 0.88)
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = SHADER_CONTORNO
	sh_mat.set_shader_parameter("color_outline", Color(1.0, 0.96, 0.88, 0.95))
	sh_mat.set_shader_parameter("grosor_outline", 3.0)
	sh_mat.set_shader_parameter("velocidad_pulso", 2.0)
	sh_mat.set_shader_parameter("intensidad_pulso", 0.22)
	sh_mat.set_shader_parameter("brillo_vestido", 1.18)
	sh_mat.set_shader_parameter("saturacion_vestido", 1.14)
	sh_mat.set_shader_parameter("intensidad_destello", 0.28)
	sh_mat.set_shader_parameter("velocidad_destello", 0.55)
	sh_mat.set_shader_parameter("color_flash", Color.WHITE)
	sh_mat.set_shader_parameter("cantidad_flash", 0.0)
	_vestido_anim.material = sh_mat
	raiz.add_child(_vestido_anim)

	# Chispas ascendentes alrededor del vestido recién despierto
	_chispas_vestido = GPUParticles2D.new()
	_chispas_vestido.position = Vector2(0.0, -24.0)
	_chispas_vestido.amount = 28
	_chispas_vestido.lifetime = 2.4
	_chispas_vestido.emitting = false
	_chispas_vestido.texture = _crear_radial(14, Color.WHITE)
	var cp := ParticleProcessMaterial.new()
	cp.particle_flag_disable_z = true
	cp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 95.0
	cp.direction = Vector3(0.0, -1.0, 0.0)
	cp.spread = 35.0
	cp.initial_velocity_min = 18.0
	cp.initial_velocity_max = 46.0
	cp.gravity = Vector3.ZERO
	cp.scale_min = 0.20
	cp.scale_max = 0.58
	var cg := Gradient.new()
	cg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	cg.colors = PackedColorArray([
		Color(0.95, 0.80, 0.44, 0.0),
		Color(1.0, 0.92, 0.72, 0.85),
		Color(0.86, 0.60, 1.0, 0.0)
	])
	var cgt := GradientTexture1D.new()
	cgt.gradient = cg
	cp.color_ramp = cgt
	_chispas_vestido.process_material = cp
	raiz.add_child(_chispas_vestido)

	# Rótulo minimalista debajo del vestido: CAPÍTULO I · LA BOUTIQUE
	_rotulo_capitulo = VBoxContainer.new()
	_rotulo_capitulo.set_anchors_preset(Control.PRESET_CENTER)
	_rotulo_capitulo.offset_left = -360.0
	_rotulo_capitulo.offset_right = 360.0
	_rotulo_capitulo.offset_top = 152.0
	_rotulo_capitulo.offset_bottom = 248.0
	_rotulo_capitulo.alignment = BoxContainer.ALIGNMENT_CENTER
	_rotulo_capitulo.add_theme_constant_override("separation", 8)
	_rotulo_capitulo.modulate.a = 0.0
	_escena_vestido.add_child(_rotulo_capitulo)

	var fila_cap := HBoxContainer.new()
	fila_cap.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_cap.add_theme_constant_override("separation", 14)
	_rotulo_capitulo.add_child(fila_cap)

	fila_cap.add_child(IconoVectorial.crear("rombo", 14.0, COLOR_ORO))
	var lbl_cap := Label.new()
	lbl_cap.text = "CAPÍTULO I  ·  LA BOUTIQUE"
	lbl_cap.add_theme_font_override("font", _fuente_titulo)
	lbl_cap.add_theme_font_size_override("font_size", 24)
	lbl_cap.add_theme_color_override("font_color", COLOR_ORO)
	fila_cap.add_child(lbl_cap)
	fila_cap.add_child(IconoVectorial.crear("rombo", 14.0, COLOR_ORO))

	var lbl_lugar := Label.new()
	lbl_lugar.text = "El Probador · Medianoche"
	lbl_lugar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_lugar.add_theme_font_override("font", _fuente_cita)
	lbl_lugar.add_theme_font_size_override("font_size", 18)
	lbl_lugar.add_theme_color_override("font_color", COLOR_SUBTIL)
	_rotulo_capitulo.add_child(lbl_lugar)


func _construir_ui_omitir_y_transiciones() -> void:
	# Aviso muy discreto en esquina inferior derecha para no romper el ambiente minimalista
	var pie := HBoxContainer.new()
	pie.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pie.offset_left = -280.0
	pie.offset_right = -28.0
	pie.offset_top = -42.0
	pie.offset_bottom = -16.0
	pie.alignment = BoxContainer.ALIGNMENT_END
	pie.add_theme_constant_override("separation", 7)
	add_child(pie)

	var lbl_omitir := Label.new()
	lbl_omitir.text = "[Espacio] Omitir"
	lbl_omitir.add_theme_font_override("font", _fuente_ui)
	lbl_omitir.add_theme_font_size_override("font_size", 14)
	lbl_omitir.add_theme_color_override("font_color", Color(0.76, 0.70, 0.80, 0.45))
	pie.add_child(lbl_omitir)
	pie.add_child(IconoVectorial.crear("flecha_der", 13.0, Color(0.95, 0.78, 0.42, 0.48)))

	# Capa de transición circular Iris con filigrana dorada (inicialmente abierta fuera de pantalla)
	_capa_iris = ColorRect.new()
	_capa_iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat_iris = ShaderMaterial.new()
	_mat_iris.shader = SHADER_IRIS
	_mat_iris.set_shader_parameter("centro_uv", Vector2(0.5, 0.46))
	_mat_iris.set_shader_parameter("radio", 1.55)
	_mat_iris.set_shader_parameter("suavidad", 0.035)
	var vp_iris: Vector2 = get_viewport_rect().size
	var ratio_iris: float = (vp_iris.x / vp_iris.y) if vp_iris.y > 1.0 else (1280.0 / 720.0)
	_mat_iris.set_shader_parameter("aspecto", ratio_iris)
	_capa_iris.material = _mat_iris
	add_child(_capa_iris)

	# Telón negro absoluto inicial
	_telon_inicio = ColorRect.new()
	_telon_inicio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon_inicio.color = Color(0.0, 0.0, 0.0, 1.0)
	_telon_inicio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_telon_inicio)


func _reproducir_secuencia() -> void:
	# 1. Fundido desde negro absoluto
	var tw_ini := create_tween()
	tw_ini.tween_property(_telon_inicio, "color:a", 0.0, 0.85)
	await _esperar(0.65)
	if _saltando or not is_inside_tree():
		return

	# --- ACTO I: CITA DE ALTA COSTURA EN FRANCÉS ---
	var tw_cita := create_tween()
	tw_cita.set_parallel(true)
	tw_cita.tween_property(_lbl_cita_fr, "modulate:a", 1.0, 1.05)
	tw_cita.tween_property(_linea_ornamento, "scale:x", 1.0, 1.05).set_delay(0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_cita.tween_property(_lbl_cita_es, "modulate:a", 1.0, 0.90).set_delay(0.85)
	tw_cita.tween_property(_lbl_cita_autor, "modulate:a", 1.0, 0.80).set_delay(1.25)

	await _esperar(4.3)
	if _saltando or not is_inside_tree():
		return

	var tw_cita_out := create_tween()
	tw_cita_out.tween_property(_grupo_cita, "modulate:a", 0.0, 0.80)
	await _esperar(1.05)
	if _saltando or not is_inside_tree():
		return
	_grupo_cita.hide()

	# --- ACTO II: VERSOS POÉTICOS UNO A UNO EN LA OSCURIDAD ---
	var estrofas: Array[Dictionary] = [
		{
			"texto": "Cae la medianoche sobre el centro comercial.\nLas persianas descienden. Los focos se apagan.",
			"color": COLOR_MARFIL,
			"espera": 2.45
		},
		{
			"texto": "Pero en la penumbra silenciosa del probador,\nuna sola prenda se niega a esperar colgada.",
			"color": COLOR_MARFIL,
			"espera": 2.45
		},
		{
			"texto": "Baila en zig-zag. Mantente impecable.\nEl maniquí aguarda al final de la pasarela.",
			"color": COLOR_LAVANDA,
			"espera": 2.60
		}
	]

	for est in estrofas:
		_lbl_verso.text = str(est["texto"])
		_lbl_verso.add_theme_color_override("font_color", est["color"] as Color)
		_lbl_verso.modulate.a = 0.0
		var tw_in := create_tween()
		tw_in.tween_property(_lbl_verso, "modulate:a", 1.0, 0.80)
		await _esperar(0.80 + float(est["espera"]))
		if _saltando or not is_inside_tree():
			return

		var tw_out := create_tween()
		tw_out.tween_property(_lbl_verso, "modulate:a", 0.0, 0.68)
		await _esperar(0.95)
		if _saltando or not is_inside_tree():
			return

	# --- ACTO III: APARICIÓN EN FOCO DEL SHIFT DRESS ANIMADO ---
	_escena_vestido.show()
	_chispas_vestido.emitting = true
	GestorSFX.reproducir("espejo", -4.5, 0.96)

	var tw_v := create_tween()
	tw_v.set_parallel(true)
	tw_v.tween_property(_escena_vestido, "modulate:a", 1.0, 1.05)
	tw_v.tween_property(_vestido_anim, "scale", Vector2(1.16, 1.16), 1.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_v.tween_property(_rotulo_capitulo, "modulate:a", 1.0, 0.90).set_delay(0.55)

	await _esperar(3.1)
	if _saltando or not is_inside_tree():
		return

	# --- ACTO IV: TRANSICIÓN CONTINUA EN FUNDIDO SUAVE HACIA EL PROBADOR DEL NIVEL 1 ---
	_transicionar_a_boutique(0.72)


func _esperar(segundos: float) -> void:
	var restante: float = segundos
	while restante > 0.0 and not _saltando and is_inside_tree():
		await get_tree().process_frame
		restante -= get_process_delta_time()


func _transicionar_a_boutique(duracion: float) -> void:
	if _en_transicion:
		return
	_en_transicion = true
	_saltando = true
	_telon_inicio.color = Color(0.025, 0.015, 0.040, 0.0)
	_telon_inicio.mouse_filter = Control.MOUSE_FILTER_STOP
	GestorSFX.reproducir("tela_giro", -5.5, 0.92)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_telon_inicio, "color:a", 1.0, duracion)
	if _escena_vestido != null and _escena_vestido.visible and _vestido_anim != null:
		tw.tween_property(_vestido_anim, "scale", Vector2(1.24, 1.24), duracion)
	await tw.finished

	if is_inside_tree() and escena_destino != "" and ResourceLoader.exists(escena_destino):
		EstadoPartida.limpiar_muertes(escena_destino)
		EstadoPartida.pendiente_iris_entrada = true
		get_tree().change_scene_to_file(escena_destino)


func _crear_frames_vestido_fluido() -> SpriteFrames:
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


func _crear_radial(tam: int, col: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.25), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	return gt
