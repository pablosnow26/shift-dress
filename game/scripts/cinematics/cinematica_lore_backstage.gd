extends Node2D

## Interludio narrativo (Lore + Viaje) entre Nivel 4 (Portal) y Nivel 5 (Backstage).
## Muestra el viaje del Vestido descendiendo desde el vórtice del Portal hacia la penumbra
## de los bastidores del Teatro de la Gran Gala y presenta a Doña Clara (Abuela Aspiradora),
## manteniendo el formato editorial nítido del Capítulo IV (~13.8s, saltable).

const DURACION_TOTAL: float = 13.8

@export_file("*.tscn") var escena_destino: String = "res://scenes/levels/nivel_5.tscn"

const TEX_FONDO_PORTAL: Texture2D = preload("res://assets/textures/cinematica_portal/fondo_portal_gala.png")
const TEX_SUELO_BACK: Texture2D = preload("res://assets/textures/nivel_5_backstage/suelo_backstage_atlas_32.png")
const TEX_PARED_BACK: Texture2D = preload("res://assets/textures/nivel_5_backstage/pared_backstage_32.png")
const TEX_ALFOMBRA: Texture2D = preload("res://assets/textures/nivel_5_backstage/alfombra_backstage.png")
const TEX_SHEET_VESTIDO: Texture2D = preload("res://assets/textures/jugador/animaciones/vestido_sheet_100.png")
const SHADER_VESTIDO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")

const TEX_C_ROJO: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_rojo.png")
const TEX_C_VERDE: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_verde.png")
const TEX_C_AZUL: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_azul.png")
const TEX_C_MORADO: Texture2D = preload("res://assets/textures/nivel_4_santuario/cristal_morado.png")

const TEX_CALDERA: Texture2D = preload("res://assets/textures/nivel_5_backstage/caldera_vapor.png")
const TEX_PRENSA: Texture2D = preload("res://assets/textures/nivel_5_backstage/prensa_vapor.png")
const TEX_TOCADOR: Texture2D = preload("res://assets/textures/nivel_5_backstage/tocador_camerino.png")
const TEX_FOCO: Texture2D = preload("res://assets/textures/nivel_5_backstage/focos_teatro.png")
const TEX_BAUL: Texture2D = preload("res://assets/textures/nivel_5_backstage/baul_teatro.png")
const TEX_ABUELA: Texture2D = preload("res://assets/textures/nivel_5_backstage/abuela_aspiradora.png")

const CENTRO_PORTAL_SALIDA := Vector2(640.0, 165.0)
const POS_ATERRIZAJE := Vector2(415.0, 955.0)
const POS_ABUELA := Vector2(885.0, 955.0)
const Y_CAM_ARRIBA: float = 360.0
const Y_CAM_ABAJO: float = 1045.0

var _camara: Camera2D = null
var _cam_base: Vector2 = Vector2(640.0, Y_CAM_ARRIBA)
var _intensidad_temblor: float = 0.0
var _tiempo: float = 0.0

var _anillos_portal: Array[Node2D] = []
var _vestido: AnimatedSprite2D = null
var _estela_vestido: GPUParticles2D = null
var _cristales_viaje: Array[Sprite2D] = []

var _haz_foco: Polygon2D = null
var _luz_tocador: Sprite2D = null
var _luz_foco: Sprite2D = null
var _abuela_pivote: Node2D = null
var _abuela_sprite: Sprite2D = null
var _aura_abuela: Sprite2D = null
var _cono_abuela: Polygon2D = null
var _borde_cono_abuela: Line2D = null
var _burbuja_alerta: PanelContainer = null
var _est_burbuja: StyleBoxFlat = null
var _lbl_burbuja: Label = null

var _luces_pulsantes: Array[Dictionary] = []
var _lineas_ui: Array[Label] = []
var _flash_evento: ColorRect = null
var _telon: ColorRect = null

var _en_viaje: bool = true
var _abuela_despierta: bool = false
var _saltando: bool = false
var _en_transicion: bool = false


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	GestorMusica.reproducir("cine_ascensor", -10.5, 1.05)

	_construir_diorama_viaje()
	_construir_actores()
	_construir_ui_editorial()
	call_deferred("_reproducir_secuencia")


func _unhandled_input(event: InputEvent) -> void:
	if _en_transicion:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		_ir_al_backstage()


func _process(delta: float) -> void:
	_tiempo += delta

	for i in range(_anillos_portal.size()):
		var a: Node2D = _anillos_portal[i]
		if a != null:
			a.rotation += delta * (1.2 + float(i) * 0.45) * (-1.0 if i % 2 == 1 else 1.0)

	for item in _luces_pulsantes:
		var sp: Sprite2D = item["nodo"] as Sprite2D
		if sp != null and is_instance_valid(sp):
			sp.modulate.a = clampf(
				float(item["alpha"]) + sin(_tiempo * float(item["freq"]) + float(item["fase"])) * float(item["amp"]),
				0.04,
				1.0
			)

	if _en_viaje and _vestido != null and _cristales_viaje.size() > 0:
		for i in range(_cristales_viaje.size()):
			var cr: Sprite2D = _cristales_viaje[i]
			if cr != null:
				var ang: float = _tiempo * 3.8 + float(i) * (TAU / 4.0)
				cr.position = _vestido.position + Vector2(cos(ang) * 58.0, sin(ang) * 32.0 - 12.0)

	if _abuela_sprite != null and _abuela_despierta:
		_abuela_sprite.position.y = -6.0 + sin(_tiempo * 3.2) * 2.4

	if _camara != null:
		var shake := Vector2.ZERO
		if _intensidad_temblor > 0.02:
			shake = Vector2(
				sin(_tiempo * 54.0) * _intensidad_temblor,
				cos(_tiempo * 63.0) * _intensidad_temblor * 0.72
			)
		_camara.position = _cam_base + shake


func _construir_diorama_viaje() -> void:
	_camara = Camera2D.new()
	_camara.position = _cam_base
	_camara.zoom = Vector2(1.04, 1.04)
	_camara.enabled = true
	add_child(_camara)

	# 1) Mitad superior (y = 0 .. 760): Bóveda dimensional del Portal
	var fondo_sup := Sprite2D.new()
	fondo_sup.texture = TEX_FONDO_PORTAL
	fondo_sup.centered = false
	var sz: Vector2 = TEX_FONDO_PORTAL.get_size()
	if sz.x > 0.0 and sz.y > 0.0:
		fondo_sup.scale = Vector2(1280.0 / sz.x, 760.0 / sz.y)
	fondo_sup.modulate = Color(0.46, 0.34, 0.64, 1.0)
	fondo_sup.z_index = -10
	add_child(fondo_sup)

	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Haz vertical dorado-violeta por donde viaja el vestido desde el portal al backstage
	var haz_viaje := Polygon2D.new()
	haz_viaje.polygon = PackedVector2Array([
		Vector2(540.0, 140.0), Vector2(740.0, 140.0),
		Vector2(530.0, 990.0), Vector2(300.0, 990.0)
	])
	haz_viaje.color = Color(0.78, 0.56, 1.0, 0.14)
	haz_viaje.material = mat_add
	haz_viaje.z_index = -4
	add_child(haz_viaje)

	# Anillos del vórtice de salida arriba
	for i in range(3):
		var cont := Node2D.new()
		cont.position = CENTRO_PORTAL_SALIDA
		cont.z_index = -2
		add_child(cont)
		var lin := Line2D.new()
		var pts := PackedVector2Array()
		var r: float = 52.0 + float(i) * 26.0
		for k in range(30):
			var ang: float = (float(k) / 29.0) * TAU * 0.80
			pts.append(Vector2(cos(ang) * r * 1.15, sin(ang) * r * 0.68))
		lin.points = pts
		lin.width = 3.8 - float(i) * 0.6
		lin.default_color = Color(1.0, 0.86, 0.48, 0.85) if i == 0 else Color(0.84, 0.48, 1.0, 0.72)
		lin.antialiased = true
		lin.material = mat_add
		cont.add_child(lin)
		_anillos_portal.append(cont)

	# Chispas flotantes del túnel dimensional
	var chispas_tunel := GPUParticles2D.new()
	chispas_tunel.position = Vector2(540.0, 480.0)
	chispas_tunel.amount = 42
	chispas_tunel.lifetime = 2.6
	chispas_tunel.texture = _crear_radial(14, Color.WHITE)
	chispas_tunel.z_index = -1
	var mat_t := ParticleProcessMaterial.new()
	mat_t.particle_flag_disable_z = true
	mat_t.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat_t.emission_box_extents = Vector3(240.0, 320.0, 1.0)
	mat_t.direction = Vector3(0.0, -1.0, 0.0)
	mat_t.initial_velocity_min = 24.0
	mat_t.initial_velocity_max = 64.0
	mat_t.gravity = Vector3.ZERO
	mat_t.scale_min = 0.28
	mat_t.scale_max = 0.72
	var g_t := Gradient.new()
	g_t.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g_t.colors = PackedColorArray([Color(0.86, 0.56, 1.0, 0.0), Color(1.0, 0.88, 0.52, 0.82), Color(1.0, 0.96, 0.88, 0.0)])
	var gt_t := GradientTexture1D.new()
	gt_t.gradient = g_t
	mat_t.color_ramp = gt_t
	chispas_tunel.process_material = mat_t
	add_child(chispas_tunel)

	# 2) Mitad inferior (y = 720 .. 1440): Escenario de Backstage en penumbra
	var suelo_oscuro := ColorRect.new()
	suelo_oscuro.position = Vector2(0.0, 720.0)
	suelo_oscuro.size = Vector2(1280.0, 720.0)
	suelo_oscuro.color = Color(0.11, 0.06, 0.10, 1.0)
	suelo_oscuro.z_index = -12
	add_child(suelo_oscuro)

	var suelo_tile := TileMapLayer.new()
	var ts_s := TileSet.new()
	ts_s.tile_size = Vector2i(32, 32)
	var src_s := TileSetAtlasSource.new()
	src_s.texture = TEX_SUELO_BACK
	src_s.texture_region_size = Vector2i(32, 32)
	for sy in range(4):
		for sx in range(4):
			src_s.create_tile(Vector2i(sx, sy))
	ts_s.add_source(src_s)
	suelo_tile.tile_set = ts_s
	suelo_tile.modulate = Color(0.56, 0.48, 0.54, 1.0)
	suelo_tile.z_index = -9
	add_child(suelo_tile)
	for ty in range(25, 45):
		for tx in range(0, 40):
			suelo_tile.set_cell(Vector2i(tx, ty), 0, Vector2i((tx * 3 + ty) % 4, (tx + ty) % 2))

	var pared_tile := TileMapLayer.new()
	var ts_p := TileSet.new()
	ts_p.tile_size = Vector2i(32, 32)
	var src_p := TileSetAtlasSource.new()
	src_p.texture = TEX_PARED_BACK
	src_p.texture_region_size = Vector2i(32, 32)
	for py in range(4):
		for px_i in range(4):
			src_p.create_tile(Vector2i(px_i, py))
	ts_p.add_source(src_p)
	pared_tile.tile_set = ts_p
	pared_tile.modulate = Color(0.64, 0.54, 0.62, 1.0)
	pared_tile.z_index = -8
	add_child(pared_tile)
	for tx in range(0, 40):
		pared_tile.set_cell(Vector2i(tx, 23), 0, Vector2i(tx % 4, 0))
		pared_tile.set_cell(Vector2i(tx, 24), 0, Vector2i(tx % 4, 1 if tx % 5 == 0 else 3))

	# Transición suave oscura entre las bóvedas del portal y el techo del backstage
	var banda_corte := Polygon2D.new()
	banda_corte.polygon = PackedVector2Array([
		Vector2(0.0, 680.0), Vector2(1280.0, 680.0),
		Vector2(1280.0, 775.0), Vector2(0.0, 775.0)
	])
	banda_corte.color = Color(0.07, 0.03, 0.08, 0.78)
	banda_corte.z_index = -7
	add_child(banda_corte)

	# Alfombra central de aterrizaje (escala uniforme)
	var alf := Sprite2D.new()
	alf.texture = TEX_ALFOMBRA
	alf.position = POS_ATERRIZAJE + Vector2(20.0, 22.0)
	alf.scale = Vector2(1.05, 1.05)
	alf.modulate = Color(0.84, 0.76, 0.80, 1.0)
	alf.z_index = -6
	add_child(alf)

	# Decorado silueteado de bastidores
	var decorados: Array[Dictionary] = [
		{"tex": TEX_TOCADOR, "pos": Vector2(148.0, 910.0), "esc": Vector2(0.36, 0.36), "col": Color(0.45, 0.38, 0.48, 0.92)},
		{"tex": TEX_CALDERA, "pos": Vector2(265.0, 845.0), "esc": Vector2(0.40, 0.40), "col": Color(0.46, 0.40, 0.46, 0.92)},
		{"tex": TEX_PRENSA, "pos": Vector2(560.0, 855.0), "esc": Vector2(0.36, 0.36), "col": Color(0.48, 0.40, 0.46, 0.92)},
		{"tex": TEX_BAUL, "pos": Vector2(1085.0, 950.0), "esc": Vector2(0.34, 0.34), "col": Color(0.44, 0.36, 0.44, 0.94)},
		{"tex": TEX_FOCO, "pos": Vector2(975.0, 835.0), "esc": Vector2(0.36, 0.36), "col": Color(0.55, 0.46, 0.50, 0.95)}
	]
	for dec in decorados:
		var sp := Sprite2D.new()
		sp.texture = dec["tex"] as Texture2D
		sp.position = dec["pos"] as Vector2
		sp.scale = dec["esc"] as Vector2
		sp.modulate = dec["col"] as Color
		sp.z_index = -3
		add_child(sp)

	# Luces dormidas que despiertan tras el aterrizaje
	_luz_tocador = _anadir_luz(Vector2(148.0, 885.0), Color(1.0, 0.84, 0.46, 0.85), 220.0, 0.04, 4.2, 0.02)
	_luz_foco = _anadir_luz(Vector2(960.0, 815.0), Color(1.0, 0.82, 0.42, 0.90), 250.0, 0.04, 5.0, 0.02)

	_haz_foco = Polygon2D.new()
	_haz_foco.polygon = PackedVector2Array([
		Vector2(955.0, 800.0), Vector2(465.0, 910.0), Vector2(560.0, 1020.0)
	])
	_haz_foco.color = Color(1.0, 0.86, 0.52, 0.0)
	_haz_foco.material = mat_add
	_haz_foco.z_index = -2
	add_child(_haz_foco)


func _construir_actores() -> void:
	# Vestido viajero con halo y estela
	_vestido = AnimatedSprite2D.new()
	_vestido.sprite_frames = _crear_sprite_frames_vestido()
	_vestido.position = CENTRO_PORTAL_SALIDA
	_vestido.scale = Vector2(0.08, 0.08)
	_vestido.z_index = 6
	var mat_v := ShaderMaterial.new()
	mat_v.shader = SHADER_VESTIDO
	mat_v.set_shader_parameter("color_outline", Color(1.0, 0.96, 0.84, 0.98))
	mat_v.set_shader_parameter("grosor_outline", 4.6)
	mat_v.set_shader_parameter("brillo_vestido", 1.14)
	mat_v.set_shader_parameter("saturacion_vestido", 1.14)
	mat_v.set_shader_parameter("intensidad_destello", 0.24)
	_vestido.material = mat_v
	_vestido.play("rotar")
	add_child(_vestido)

	var sombra_v := Sprite2D.new()
	sombra_v.texture = _crear_radial(48, Color(0.04, 0.02, 0.08, 0.45))
	sombra_v.position = Vector2(0.0, 106.0)
	sombra_v.scale = Vector2(2.2, 0.75)
	sombra_v.z_index = -1
	_vestido.add_child(sombra_v)

	# Estela de chispas del viaje
	_estela_vestido = GPUParticles2D.new()
	_estela_vestido.amount = 28
	_estela_vestido.lifetime = 0.75
	_estela_vestido.texture = _crear_radial(14, Color.WHITE)
	_estela_vestido.z_index = 5
	var mat_e := ParticleProcessMaterial.new()
	mat_e.particle_flag_disable_z = true
	mat_e.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat_e.emission_sphere_radius = 18.0
	mat_e.direction = Vector3(0.0, -1.0, 0.0)
	mat_e.spread = 45.0
	mat_e.initial_velocity_min = 16.0
	mat_e.initial_velocity_max = 46.0
	mat_e.gravity = Vector3.ZERO
	mat_e.scale_min = 0.35
	mat_e.scale_max = 0.85
	var g_e := Gradient.new()
	g_e.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g_e.colors = PackedColorArray([Color(1.0, 0.92, 0.62, 0.95), Color(0.84, 0.48, 1.0, 0.68), Color(0.84, 0.48, 1.0, 0.0)])
	var gt_e := GradientTexture1D.new()
	gt_e.gradient = g_e
	mat_e.color_ramp = gt_e
	_estela_vestido.process_material = mat_e
	_vestido.add_child(_estela_vestido)

	# Los 4 cristales escoltando el descenso inicial antes de desvanecerse
	for tex_c in [TEX_C_ROJO, TEX_C_VERDE, TEX_C_AZUL, TEX_C_MORADO]:
		var cr := Sprite2D.new()
		cr.texture = tex_c
		cr.scale = Vector2(0.075, 0.075)
		cr.modulate.a = 0.88
		cr.z_index = 7
		add_child(cr)
		_cristales_viaje.append(cr)

	# Doña Clara (Abuela Aspiradora) dormida en la penumbra derecha
	_abuela_pivote = Node2D.new()
	_abuela_pivote.position = POS_ABUELA
	_abuela_pivote.z_index = 5
	add_child(_abuela_pivote)

	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_aura_abuela = Sprite2D.new()
	_aura_abuela.texture = _crear_radial(128, Color(0.96, 0.34, 0.38, 0.62))
	_aura_abuela.scale = Vector2(1.4, 1.4)
	_aura_abuela.modulate.a = 0.0
	_aura_abuela.material = mat_add
	_abuela_pivote.add_child(_aura_abuela)

	var pts_cono := PackedVector2Array([Vector2.ZERO])
	var pts_borde := PackedVector2Array([Vector2.ZERO])
	for i in range(17):
		var a: float = lerpf(deg_to_rad(148.0), deg_to_rad(212.0), float(i) / 16.0)
		var p: Vector2 = Vector2(cos(a), sin(a)) * 270.0
		pts_cono.append(p)
		pts_borde.append(p)
	pts_borde.append(Vector2.ZERO)

	_cono_abuela = Polygon2D.new()
	_cono_abuela.polygon = pts_cono
	_cono_abuela.color = Color(0.96, 0.30, 0.32, 0.24)
	_cono_abuela.modulate.a = 0.0
	_cono_abuela.z_index = -1
	_abuela_pivote.add_child(_cono_abuela)

	_borde_cono_abuela = Line2D.new()
	_borde_cono_abuela.points = pts_borde
	_borde_cono_abuela.width = 2.0
	_borde_cono_abuela.default_color = Color(1.0, 0.45, 0.40, 0.72)
	_borde_cono_abuela.modulate.a = 0.0
	_abuela_pivote.add_child(_borde_cono_abuela)

	_abuela_sprite = Sprite2D.new()
	_abuela_sprite.texture = TEX_ABUELA
	_abuela_sprite.flip_h = true
	_abuela_sprite.position = Vector2(0.0, -6.0)
	_abuela_sprite.scale = Vector2(0.28, 0.28)
	_abuela_sprite.modulate = Color(0.20, 0.14, 0.22, 0.70)
	_abuela_pivote.add_child(_abuela_sprite)


func _construir_ui_editorial() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)

	_flash_evento = ColorRect.new()
	_flash_evento.color = Color(1.0, 0.88, 0.56, 0.0)
	_flash_evento.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_evento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_flash_evento)

	# Burbuja cómica "!" en espacio del mundo justo encima del vestido al sobresaltarse
	_burbuja_alerta = PanelContainer.new()
	_burbuja_alerta.visible = false
	_burbuja_alerta.z_index = 20
	_burbuja_alerta.position = POS_ATERRIZAJE + Vector2(-58.0, -118.0)
	_est_burbuja = StyleBoxFlat.new()
	_est_burbuja.bg_color = Color(0.98, 0.94, 0.96, 0.96)
	_est_burbuja.border_color = Color(0.86, 0.22, 0.34, 1.0)
	_est_burbuja.set_border_width_all(2)
	_est_burbuja.set_corner_radius_all(12)
	_est_burbuja.content_margin_left = 12.0
	_est_burbuja.content_margin_right = 12.0
	_est_burbuja.content_margin_top = 4.0
	_est_burbuja.content_margin_bottom = 4.0
	_burbuja_alerta.add_theme_stylebox_override("panel", _est_burbuja)
	add_child(_burbuja_alerta)

	_lbl_burbuja = Label.new()
	_lbl_burbuja.text = "!"
	_aplicar_fuente_editorial(_lbl_burbuja, 20, "titulo", Color(0.86, 0.22, 0.34, 1.0))
	_burbuja_alerta.add_child(_lbl_burbuja)

	# Caja de lore editorial en el tercio inferior (idéntica al estilo de Capítulo IV)
	var panel_texto := PanelContainer.new()
	panel_texto.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel_texto.offset_left = 165.0
	panel_texto.offset_right = -165.0
	panel_texto.offset_top = -232.0
	panel_texto.offset_bottom = -42.0
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.055, 0.028, 0.105, 0.92)
	est.border_color = Color(0.94, 0.78, 0.44, 0.74)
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
	lbl_cap.text = "C A P Í T U L O   V"
	lbl_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente_editorial(lbl_cap, 12, "eyebrow", Color(0.96, 0.76, 0.80, 0.94))
	vbox.add_child(lbl_cap)

	var cab := HBoxContainer.new()
	cab.alignment = BoxContainer.ALIGNMENT_CENTER
	cab.add_theme_constant_override("separation", 12)
	vbox.add_child(cab)

	cab.add_child(IconoVectorial.crear("rombo", 14.0, Color(0.96, 0.82, 0.46, 1.0)))
	var titulo := Label.new()
	titulo.text = "Detrás del Telón de la Gran Gala"
	_aplicar_fuente_editorial(titulo, 24, "titulo", Color(0.98, 0.85, 0.52, 1.0))
	cab.add_child(titulo)
	cab.add_child(IconoVectorial.crear("rombo", 14.0, Color(0.96, 0.82, 0.46, 1.0)))

	var cont_sep := CenterContainer.new()
	vbox.add_child(cont_sep)
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(470.0, 1.5)
	sep.color = Color(0.96, 0.82, 0.46, 0.38)
	cont_sep.add_child(sep)

	var textos: Array[String] = [
		"El vórtice de la Púrpura Eterna eleva al vestido desde las cavernas hasta las vigas del Gran Teatro.",
		"Aún lejos de la pasarela, aterriza en la antigua tintorería y calderas ocultas tras los camerinos.",
		"Aquí vigila Doña Clara, sastrera jefe de bastidores: ¡si su aspiradora atrapa un hilo, adiós al desfile!"
	]
	for t in textos:
		var lbl := Label.new()
		lbl.text = t
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.modulate.a = 0.0
		_aplicar_fuente_editorial(lbl, 18, "cuerpo", Color(0.97, 0.96, 0.99, 1.0))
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
	_aplicar_fuente_editorial(lbl_saltar, 14, "eyebrow", Color(0.88, 0.78, 0.90, 0.86))
	capa.add_child(lbl_saltar)

	_telon = ColorRect.new()
	_telon.color = Color(0.05, 0.03, 0.10, 1.0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_telon)


func _reproducir_secuencia() -> void:
	GestorSFX.reproducir("reja_magica", -3.8, 1.08)

	# Fade-in + inicio del viaje descendente por el umbral del Portal
	var tw_in := create_tween()
	tw_in.tween_property(_telon, "color:a", 0.0, 0.65)

	# Aparición secuencial pausada de las 3 líneas de lore
	for i in range(_lineas_ui.size()):
		var tw_l := create_tween()
		tw_l.tween_property(_lineas_ui[i], "modulate:a", 1.0, 0.80).set_delay(0.75 + float(i) * 3.45)

	# ACTO 1: Viaje del Vestido desde el Portal superior hacia los bastidores
	var tw_viaje := create_tween()
	tw_viaje.set_parallel(true)
	tw_viaje.tween_property(self, "_cam_base:y", Y_CAM_ABAJO, 4.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_viaje.tween_property(_camara, "zoom", Vector2(1.02, 1.02), 4.45).set_trans(Tween.TRANS_SINE)
	tw_viaje.tween_property(_vestido, "scale", Vector2(0.47, 0.47), 1.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_viaje.tween_property(_vestido, "position:y", POS_ATERRIZAJE.y, 4.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	var tw_curva_x := create_tween()
	tw_curva_x.tween_property(_vestido, "position:x", 510.0, 2.15).set_trans(Tween.TRANS_SINE)
	tw_curva_x.tween_property(_vestido, "position:x", POS_ATERRIZAJE.x, 2.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(2.85).timeout
	if _saltando or not is_inside_tree():
		return
	for cr in _cristales_viaje:
		create_tween().tween_property(cr, "modulate:a", 0.0, 0.85)

	await get_tree().create_timer(1.65).timeout
	if _saltando or not is_inside_tree():
		return

	# ACTO 2: Aterrizaje en el backstage + encendido de luces y vapor
	_en_viaje = false
	_vestido.play("idle")
	if _estela_vestido != null:
		_estela_vestido.emitting = false
	GestorSFX.reproducir("cristal_activar", -3.0, 1.05)
	GestorSFX.reproducir("vapor", -7.0, 0.96)
	_intensidad_temblor = 3.0
	create_tween().tween_property(self, "_intensidad_temblor", 0.0, 0.35)

	var tw_sq := create_tween()
	tw_sq.tween_property(_vestido, "scale", Vector2(0.54, 0.40), 0.12)
	tw_sq.tween_property(_vestido, "scale", Vector2(0.47, 0.47), 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	_emitir_onda(POS_ATERRIZAJE + Vector2(0.0, 42.0), Color(1.0, 0.88, 0.52, 0.85))
	if _haz_foco != null:
		create_tween().tween_property(_haz_foco, "color:a", 0.18, 0.75)
	if _luz_tocador != null:
		create_tween().tween_property(_luz_tocador, "modulate:a", 0.48, 0.65)
	if _luz_foco != null:
		create_tween().tween_property(_luz_foco, "modulate:a", 0.54, 0.65)

	await get_tree().create_timer(3.25).timeout
	if _saltando or not is_inside_tree():
		return

	# ACTO 3: Despertar de Doña Clara (Abuela Aspiradora) en la penumbra
	_despertar_abuela()

	var restante: float = maxf(2.6, DURACION_TOTAL - 8.5)
	await get_tree().create_timer(restante).timeout
	if not _saltando and is_inside_tree():
		_ir_al_backstage()


func _despertar_abuela() -> void:
	_abuela_despierta = true
	GestorSFX.reproducir("aspiradora", -3.0, 0.94)
	_intensidad_temblor = 4.6

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "_intensidad_temblor", 0.0, 0.65)
	tw.tween_property(_abuela_sprite, "modulate", Color(1.05, 0.98, 1.0, 1.0), 0.48)
	tw.tween_property(_abuela_sprite, "scale", Vector2(0.32, 0.32), 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_aura_abuela, "modulate:a", 0.90, 0.45)
	tw.tween_property(_cono_abuela, "modulate:a", 1.0, 0.52).set_delay(0.18)
	tw.tween_property(_borde_cono_abuela, "modulate:a", 1.0, 0.52).set_delay(0.18)
	tw.tween_property(_camara, "zoom", Vector2(1.06, 1.06), 0.85).set_trans(Tween.TRANS_SINE)

	if _flash_evento != null:
		_flash_evento.color = Color(0.96, 0.32, 0.38, 0.22)
		create_tween().tween_property(_flash_evento, "color:a", 0.0, 0.45)

	# Respingo cómico del vestido con burbuja "!"
	if _burbuja_alerta != null:
		_burbuja_alerta.visible = true
		_burbuja_alerta.scale = Vector2(0.25, 0.25)
		create_tween().tween_property(_burbuja_alerta, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK)
	var tw_jump := create_tween()
	tw_jump.tween_property(_vestido, "position:x", POS_ATERRIZAJE.x - 42.0, 0.28).set_trans(Tween.TRANS_BACK)


func _emitir_onda(pos: Vector2, col: Color) -> void:
	var onda := Sprite2D.new()
	onda.texture = _crear_radial(96, col)
	onda.position = pos
	onda.scale = Vector2(0.45, 0.28)
	onda.z_index = 4
	var mat_o := CanvasItemMaterial.new()
	mat_o.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	onda.material = mat_o
	add_child(onda)
	var tw_o := onda.create_tween()
	tw_o.set_parallel(true)
	tw_o.tween_property(onda, "scale", Vector2(3.2, 1.9), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_o.tween_property(onda, "modulate:a", 0.0, 0.55)
	tw_o.chain().tween_callback(onda.queue_free)


func _ir_al_backstage() -> void:
	if _en_transicion:
		return
	_saltando = true
	_en_transicion = true
	GestorSFX.detener_todos()
	var tw := create_tween()
	tw.tween_property(_telon, "color:a", 1.0, 0.45)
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
