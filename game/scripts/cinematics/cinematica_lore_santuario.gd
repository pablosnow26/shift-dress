extends Node2D

## Interludio narrativo (Lore) entre Nivel 3 (Cavernas de Tintes) y Nivel 4 (Santuario del Gólem).
## Presenta la narrativa del Santuario junto al encendido secuencial de los 4 Cristales
## Elementales (con notas ascendentes y halos expansivos) y el despertar del Gólem de Amatista.

const DURACION_TOTAL_INTERLUDIO: float = 12.0

@export_file("*.tscn") var escena_destino: String = "res://scenes/levels/nivel_4.tscn"

const TEX_FONDO: Texture2D = preload("res://assets/textures/cinematica_ascensor/estacion_caverna_llegada.png")
const TEX_GOLEM: Texture2D = preload("res://assets/textures/nivel_4_santuario/Gólem de Cristal Púrpura.png")
const TEX_C_ROJO: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_rojo.png")
const TEX_C_VERDE: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_verde.png")
const TEX_C_AZUL: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_azul.png")
const TEX_C_MORADO: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_morado.png")

var _camara: Camera2D = null
var _aura_golem: Sprite2D = null
var _golem: Sprite2D = null
var _cristales: Array[Sprite2D] = []
var _halos_cristales: Array[Sprite2D] = []
var _colores_cristales: Array[Color] = []
var _cristal_encendido: Array[bool] = []
var _pos_base_cristales: Array[Vector2] = []
var _flash_despertar: ColorRect = null
var _telon: ColorRect = null
var _lineas_ui: Array[Label] = []

var _cam_base: Vector2 = Vector2(640.0, 360.0)
var _intensidad_temblor: float = 0.0
var _golem_despierto: bool = false
var _tiempo: float = 0.0
var _saltando: bool = false
var _en_transicion: bool = false


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	GestorMusica.reproducir("lore", -9.5, 1.10)
	_construir_escena_visual()
	_construir_ui_relato()
	call_deferred("_reproducir_interludio")


func _unhandled_input(event: InputEvent) -> void:
	if _en_transicion:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		_ir_a_santuario()


func _process(delta: float) -> void:
	_tiempo += delta
	if _golem != null:
		var amp_golem: float = 5.5 if _golem_despierto else 2.2
		_golem.position.y = 262.0 + sin(_tiempo * 1.9) * amp_golem
	if _aura_golem != null and _golem_despierto:
		var pulso_a: float = 1.0 + 0.06 * sin(_tiempo * 2.8)
		_aura_golem.scale = Vector2(4.4 * pulso_a, 4.4 * pulso_a)

	for i in range(_cristales.size()):
		var c: Sprite2D = _cristales[i]
		if c != null:
			var amp_c: float = 7.5 if _cristal_encendido[i] else 3.2
			var y_actual: float = _pos_base_cristales[i].y + sin(_tiempo * 2.5 + float(i) * 1.4) * amp_c
			c.position.y = y_actual
			if i < _halos_cristales.size() and _halos_cristales[i] != null:
				_halos_cristales[i].position.y = y_actual
				if _cristal_encendido[i]:
					_halos_cristales[i].modulate.a = 0.78 + 0.16 * sin(_tiempo * 3.4 + float(i) * 1.2)

	if _camara != null:
		var shake := Vector2.ZERO
		if _intensidad_temblor > 0.02:
			shake = Vector2(
				sin(_tiempo * 54.0) * _intensidad_temblor,
				cos(_tiempo * 63.0) * _intensidad_temblor * 0.74
			)
		_camara.position = _cam_base + shake


func _construir_escena_visual() -> void:
	var vp_lore: Vector2 = get_viewport_rect().size
	var factor_cover: float = maxf(1.0, maxf(vp_lore.x / 1280.0, vp_lore.y / 720.0)) if vp_lore.y > 1.0 else 1.0
	_camara = Camera2D.new()
	_camara.position = _cam_base
	_camara.zoom = Vector2(1.0, 1.0) * factor_cover
	_camara.enabled = true
	add_child(_camara)

	# Fondo subterráneo oscurecido con profundidad índigo-amatista
	var bg := Sprite2D.new()
	bg.texture = TEX_FONDO
	bg.position = Vector2(640.0, 360.0)
	bg.modulate = Color(0.30, 0.22, 0.42, 1.0)
	bg.z_index = -10
	add_child(bg)

	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Aura violeta central detrás del Gólem (empieza dormida y estalla al despertar)
	_aura_golem = Sprite2D.new()
	_aura_golem.texture = _crear_radial(128, Color(0.76, 0.36, 1.0, 0.56))
	_aura_golem.position = Vector2(640.0, 262.0)
	_aura_golem.scale = Vector2(1.8, 1.8)
	_aura_golem.modulate.a = 0.16
	_aura_golem.z_index = -4
	_aura_golem.material = mat_add
	add_child(_aura_golem)

	# Gólem de Cristal Púrpura: comienza como silueta dormida y despierta tras el 4.º cristal
	_golem = Sprite2D.new()
	_golem.texture = TEX_GOLEM
	_golem.position = Vector2(640.0, 262.0)
	_golem.scale = Vector2(0.205, 0.205)
	_golem.modulate = Color(0.24, 0.16, 0.36, 0.52)
	_golem.z_index = 1
	add_child(_golem)

	# Los 4 Cristales Elementales: empiezan apagados y se encienden en secuencia con sonido ascendente
	var datos_cristales: Array[Dictionary] = [
		{"tex": TEX_C_ROJO, "pos": Vector2(390.0, 255.0), "col": Color(1.0, 0.36, 0.28, 0.62)},
		{"tex": TEX_C_VERDE, "pos": Vector2(495.0, 162.0), "col": Color(0.30, 0.96, 0.50, 0.62)},
		{"tex": TEX_C_AZUL, "pos": Vector2(785.0, 162.0), "col": Color(0.28, 0.78, 1.0, 0.62)},
		{"tex": TEX_C_MORADO, "pos": Vector2(890.0, 255.0), "col": Color(0.86, 0.44, 1.0, 0.66)}
	]
	for d in datos_cristales:
		var pos: Vector2 = d["pos"] as Vector2
		var col: Color = d["col"] as Color
		var halo := Sprite2D.new()
		halo.texture = _crear_radial(96, col)
		halo.position = pos
		halo.scale = Vector2(0.35, 0.35)
		halo.modulate.a = 0.0
		halo.material = mat_add
		halo.z_index = 0
		add_child(halo)
		_halos_cristales.append(halo)
		_colores_cristales.append(col)

		var sp := Sprite2D.new()
		sp.texture = d["tex"] as Texture2D
		sp.position = pos
		sp.scale = Vector2(0.105, 0.105)
		sp.modulate = Color(0.36, 0.36, 0.48, 0.78)
		sp.z_index = 2
		add_child(sp)
		_cristales.append(sp)
		_pos_base_cristales.append(pos)
		_cristal_encendido.append(false)

	# Partículas de polvo arcano dorado y amatista
	var polvo := GPUParticles2D.new()
	polvo.position = Vector2(640.0, 360.0)
	polvo.amount = 44
	polvo.lifetime = 3.6
	polvo.z_index = 3
	polvo.texture = _crear_radial(12, Color.WHITE)
	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(620.0, 340.0, 0.0)
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 32.0
	mat.initial_velocity_min = 12.0
	mat.initial_velocity_max = 32.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.25
	mat.scale_max = 0.72
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	grad.colors = PackedColorArray([Color(0.84, 0.52, 1.0, 0.0), Color(0.96, 0.84, 0.54, 0.65), Color(0.84, 0.52, 1.0, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	mat.color_ramp = gt
	polvo.process_material = mat
	add_child(polvo)


func _construir_ui_relato() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)

	# Destello amatista sutil al despertar el Gólem
	_flash_despertar = ColorRect.new()
	_flash_despertar.color = Color(0.84, 0.56, 1.0, 0.0)
	_flash_despertar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_despertar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_flash_despertar)

	# Caja de relato elegante y proporcionada en el tercio inferior
	var panel_texto := PanelContainer.new()
	panel_texto.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel_texto.offset_left = 175.0
	panel_texto.offset_right = -175.0
	panel_texto.offset_top = -232.0
	panel_texto.offset_bottom = -44.0
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.055, 0.028, 0.105, 0.92)
	est.border_color = Color(0.94, 0.78, 0.44, 0.72)
	est.border_width_top = 2
	est.border_width_bottom = 2
	est.border_width_left = 1
	est.border_width_right = 1
	est.set_corner_radius_all(14)
	est.corner_detail = 16
	est.anti_aliasing = true
	est.shadow_color = Color(0.01, 0.005, 0.04, 0.68)
	est.shadow_size = 18
	panel_texto.add_theme_stylebox_override("panel", est)
	capa.add_child(panel_texto)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 38)
	margen.add_theme_constant_override("margin_right", 38)
	margen.add_theme_constant_override("margin_top", 16)
	margen.add_theme_constant_override("margin_bottom", 16)
	panel_texto.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margen.add_child(vbox)

	var lbl_cap := Label.new()
	lbl_cap.text = "C A P Í T U L O   I V"
	lbl_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente_editorial(lbl_cap, 12, "eyebrow", Color(0.84, 0.72, 0.98, 0.92))
	vbox.add_child(lbl_cap)

	var cab := HBoxContainer.new()
	cab.alignment = BoxContainer.ALIGNMENT_CENTER
	cab.add_theme_constant_override("separation", 12)
	vbox.add_child(cab)

	cab.add_child(IconoVectorial.crear("rombo", 14.0, Color(0.96, 0.82, 0.46, 1.0)))
	var titulo := Label.new()
	titulo.text = "El Santuario de los Tintes Primordiales"
	_aplicar_fuente_editorial(titulo, 24, "titulo", Color(0.98, 0.85, 0.52, 1.0))
	cab.add_child(titulo)
	cab.add_child(IconoVectorial.crear("rombo", 14.0, Color(0.96, 0.82, 0.46, 1.0)))

	var cont_sep := CenterContainer.new()
	vbox.add_child(cont_sep)
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(460.0, 1.5)
	sep.color = Color(0.96, 0.82, 0.46, 0.38)
	cont_sep.add_child(sep)

	var textos: Array[String] = [
		"Al excavar más allá de las minas buscando el tinte definitivo —la Púrpura Eterna—,",
		"la modista descubrió una cámara ancestral sellada por un Gólem de Amatista.",
		"Ella jamás descifró los pergaminos de los 4 cristales... pero tú puedes abrir la reja sagrada."
	]
	for t in textos:
		var lbl := Label.new()
		lbl.text = t
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.modulate.a = 0.0
		_aplicar_fuente_editorial(lbl, 19, "cuerpo", Color(0.97, 0.96, 0.99, 1.0))
		lbl.add_theme_constant_override("line_spacing", 4)
		vbox.add_child(lbl)
		_lineas_ui.append(lbl)

	var lbl_saltar := Label.new()
	lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl_saltar.offset_left = -280.0
	lbl_saltar.offset_top = -32.0
	lbl_saltar.offset_right = -24.0
	lbl_saltar.offset_bottom = -8.0
	lbl_saltar.text = "[Espacio / E] Continuar"
	lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aplicar_fuente_editorial(lbl_saltar, 14, "eyebrow", Color(0.84, 0.78, 0.92, 0.84))
	capa.add_child(lbl_saltar)

	_telon = ColorRect.new()
	_telon.color = Color(0.05, 0.03, 0.10, 1.0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_telon)


func _reproducir_interludio() -> void:
	GestorSFX.reproducir("ascensor_campana", -3.0, 0.92)

	var tw_cam: Tween = create_tween()
	tw_cam.set_parallel(true)
	tw_cam.tween_property(_telon, "color:a", 0.0, 0.65)
	var fc_lore: float = maxf(1.0, maxf(get_viewport_rect().size.x / 1280.0, get_viewport_rect().size.y / 720.0)) if get_viewport_rect().size.y > 1.0 else 1.0
	tw_cam.tween_property(_camara, "zoom", Vector2(1.08, 1.08) * fc_lore, DURACION_TOTAL_INTERLUDIO).set_trans(Tween.TRANS_SINE)

	# Aparición secuencial pausada de las 3 líneas de lore para lectura cómoda
	for i in range(_lineas_ui.size()):
		var tw_l: Tween = create_tween()
		tw_l.tween_property(_lineas_ui[i], "modulate:a", 1.0, 0.80).set_delay(0.75 + float(i) * 2.35)

	# Encendido dramático y secuencial de los 4 Cristales Elementales (Rojo -> Verde -> Azul -> Morado)
	await get_tree().create_timer(1.10).timeout
	for i in range(_cristales.size()):
		if _saltando or not is_inside_tree():
			return
		_encender_cristal(i)
		await get_tree().create_timer(0.72).timeout

	if _saltando or not is_inside_tree():
		return

	# Despertar imponente del Gólem de Cristal Púrpura justo al encender el 4.º cristal
	await get_tree().create_timer(0.32).timeout
	if _saltando or not is_inside_tree():
		return
	_despertar_golem()

	# Tiempo restante de lectura cómoda hasta completar los ~12s
	var restante: float = maxf(2.4, DURACION_TOTAL_INTERLUDIO - 4.35)
	await get_tree().create_timer(restante).timeout
	if not _saltando and is_inside_tree():
		_ir_a_santuario()


func _encender_cristal(idx: int) -> void:
	if idx < 0 or idx >= _cristales.size():
		return
	_cristal_encendido[idx] = true
	GestorSFX.reproducir("cristal_activar", -3.6, 0.88 + float(idx) * 0.14)

	var sp: Sprite2D = _cristales[idx]
	var halo: Sprite2D = _halos_cristales[idx]
	var col: Color = _colores_cristales[idx]

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "modulate", Color(1.55, 1.55, 1.65, 1.0), 0.18).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(sp, "scale", Vector2(0.145, 0.145), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(halo, "modulate:a", 0.90, 0.26)
	tw.tween_property(halo, "scale", Vector2(1.85, 1.85), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var tw_asentar: Tween = create_tween()
	tw_asentar.set_parallel(true)
	tw_asentar.tween_property(sp, "modulate", Color(1.10, 1.10, 1.14, 1.0), 0.42).set_delay(0.22)
	tw_asentar.tween_property(sp, "scale", Vector2(0.130, 0.130), 0.36).set_delay(0.24)

	# Onda de luz radial breve al activarse cada cristal
	var onda := Sprite2D.new()
	onda.texture = _crear_radial(96, Color(col.r, col.g, col.b, 0.85))
	onda.position = sp.position
	onda.scale = Vector2(0.45, 0.45)
	onda.z_index = 4
	var mat_o := CanvasItemMaterial.new()
	mat_o.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	onda.material = mat_o
	add_child(onda)
	var tw_o: Tween = onda.create_tween()
	tw_o.set_parallel(true)
	tw_o.tween_property(onda, "scale", Vector2(2.8, 2.8), 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_o.tween_property(onda, "modulate:a", 0.0, 0.48)
	tw_o.chain().tween_callback(onda.queue_free)


func _despertar_golem() -> void:
	_golem_despierto = true
	GestorSFX.reproducir("golem_alerta", -2.2)
	_intensidad_temblor = 5.4

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "_intensidad_temblor", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_golem, "modulate", Color(1.06, 1.0, 1.12, 1.0), 0.52).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_golem, "scale", Vector2(0.252, 0.252), 0.56).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_aura_golem, "modulate:a", 1.0, 0.48)
	tw.tween_property(_aura_golem, "scale", Vector2(4.4, 4.4), 0.58).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _flash_despertar != null:
		_flash_despertar.color.a = 0.24
		var tw_fl: Tween = create_tween()
		tw_fl.tween_property(_flash_despertar, "color:a", 0.0, 0.52)


func _ir_a_santuario() -> void:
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


func _aplicar_fuente_editorial(lbl: Label, tam: int, rol: String, col: Color) -> void:
	var sf := SystemFont.new()
	match rol:
		"titulo":
			sf.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Cambria"])
			sf.font_weight = 700
		"eyebrow":
			sf.font_names = PackedStringArray(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI"])
			sf.font_weight = 700
		_:
			sf.font_names = PackedStringArray(["Segoe UI", "Calibri", "Candara", "Verdana"])
			sf.font_weight = 500
	sf.font_italic = false
	sf.oversampling = 0.0
	sf.hinting = TextServer.HINTING_LIGHT
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	lbl.add_theme_font_override("font", sf)
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.06, 0.92))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
