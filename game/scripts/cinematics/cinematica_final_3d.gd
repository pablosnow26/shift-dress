extends Node3D

## Gran Final 3D 360° de SHIFT Dress: El Escaparate de la Gran Gala.
## - Escenario teatral 3D en Forward+ con alfombra roja de terciopelo, cortinajes carmesí,
##   columnas doradas, guirnaldas de luces cálidas, pedestal giratorio de 3 niveles,
##   focos volumétricos 3D y confeti dorado/lavanda cayendo en 3D.
## - Modelo 3D esculpido del Shift Dress lavanda sobre el Maniquí Estrella (ConstructorVestido3D)
##   con shader de seda animada e iridiscencia "Púrpura Eterna" opcional.
##   Incluye ranura `@export var escena_modelo_glb: PackedScene` por si se desea sustituir
##   en cualquier momento por un modelo externo exportado desde Blender (.glb/.tscn).
## - Coreografía cinematográfica de 4 planos (detalle de pliegues, escote Bardot, contrapicado
##   épico y gran órbita 360°) que desemboca en modo interactivo 360° (ratón / flechas / zoom)
##   junto al Resumen de Campaña de Alta Costura.

@export var escena_modelo_glb: PackedScene = null

const SHADER_HAZ_FOCO: Shader = preload("res://assets/shaders/haz_foco_3d.gdshader")
const ESCENA_MENU: String = "res://scenes/menus/menu_principal.tscn"
const ESCENA_INICIO_HISTORIA: String = "res://scenes/cinematics/cinematica_intro_boutique.tscn"

const ALTURA_TOPE_PEDESTAL: float = 0.42
const COLOR_CREMA := Color(0.996, 0.968, 0.925, 1.0)
const COLOR_ORO := Color(0.96, 0.80, 0.44, 1.0)
const COLOR_CIRUELA := Color(0.24, 0.11, 0.24, 1.0)

const NOMBRES_NIVELES: Array[String] = [
	"Nivel 1 · La Boutique",
	"Nivel 2 · El Taller de la Modista",
	"Nivel 3 · Cavernas de Tintes",
	"Nivel 4 · Santuario del Gólem",
	"Nivel 5 · Backstage y Tintorería"
]

# Escenario 3D
var _camara: Camera3D = null
var _pedestal_giratorio: Node3D = null
var _pivote_vestido: Node3D = null
var _materiales_seda: Array[ShaderMaterial] = []
var _luz_clave: SpotLight3D = null
var _luz_rim: SpotLight3D = null
var _luz_fill: SpotLight3D = null
var _luz_pedestal: OmniLight3D = null
var _luz_flash_pub: OmniLight3D = null
var _haces_foco: Array[Dictionary] = []
var _materiales_haces: Array[ShaderMaterial] = []
var _confeti_3d: GPUParticles3D = null
var _chispas_3d: GPUParticles3D = null
var _halo_pedestal_mat: StandardMaterial3D = null

# Estado de cámara orbital (unifica coreografía + inspección libre 360°)
var _cam_yaw: float = -0.42
var _cam_pitch: float = 0.10
var _cam_dist: float = 2.45
var _cam_target_y: float = 1.25
var _cam_offset_x: float = 0.0
var _cam_fov: float = 38.0

var _yaw_objetivo: float = 0.28
var _pitch_objetivo: float = 0.19
var _dist_objetivo: float = 4.75
var _target_y_objetivo: float = 1.86
var _offset_x_objetivo: float = 1.26

# Control de coreografía e interacción
var _tiempo: float = 0.0
var _en_coreografia: bool = true
var _interactivo_activo: bool = false
var _arrastrando_raton: bool = false
var _panel_oculto: bool = false
var _modo_purpura: bool = false
var _tiene_secretos: bool = false
var _intensidad_purpura_actual: float = 0.0
var _transicion_en_curso: bool = false
var _id_secuencia: int = 0
var _timer_flash_pub: float = 1.1
var _tiempo_inactivo_rot: float = 0.0
var _tween_camara: Tween = null

# Interfaz 2D (CanvasLayer)
var _capa_ui: CanvasLayer = null
var _velo_entrada_editorial: Control = null
var _contenido_editorial: Control = null
var _telon: ColorRect = null
var _barra_sup: Control = null
var _barra_inf: Control = null
var _label_subtitulo: Label = null
var _lbl_saltar: Label = null
var _lbl_plano_badge: Label = null
var _panel_resumen: PanelContainer = null
var _barra_controles_3d: HBoxContainer = null
var _panel_ayuda_3d: PanelContainer = null
var _lbl_btn_panel: Label = null
var _lbl_btn_luz: Label = null
var _lbl_btn_musica: Label = null
var _ic_btn_musica: IconoVectorial = null

var _fuente_serif_bold: SystemFont = null
var _fuente_serif_italic: SystemFont = null
var _fuente_bold: SystemFont = null
var _fuente_reg: SystemFont = null


func _ready() -> void:
	get_tree().paused = false
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_4X
		vp.use_debanding = true
	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)

	var res_glob: Dictionary = EstadoPartida.obtener_resumen_global()
	_tiene_secretos = int(res_glob.get("secretos", 0)) > 0
	_intensidad_purpura_actual = 0.24 if _tiene_secretos else 0.0

	_inicializar_fuentes()
	_construir_entorno_teatro_3d()
	_construir_pedestal_y_vestido_3d()
	_construir_iluminacion_y_focos_3d()
	_construir_particulas_gala_3d()
	_construir_camara_3d()
	_construir_ui_overlay()

	_aplicar_camara_orbita()
	call_deferred("_iniciar_coreografia_3d")


func _process(delta: float) -> void:
	_tiempo += delta

	# Giro continuo elegante del pedestal y vestido (se frena ligeramente si el usuario arrastra)
	if _pedestal_giratorio != null:
		var vel_giro: float = 0.20 if not _arrastrando_raton else 0.05
		if _en_coreografia:
			vel_giro = 0.26
		_pedestal_giratorio.rotation.y += delta * vel_giro

	# Respiración sutil del halo dorado del pedestal
	if _halo_pedestal_mat != null:
		_halo_pedestal_mat.emission_energy_multiplier = 1.25 + 0.35 * sin(_tiempo * 2.6)

	# Vaivén teatral imperceptible de los haces de focos volumétricos
	for item in _haces_foco:
		var piv: Node3D = item["pivote"] as Node3D
		if piv != null and is_instance_valid(piv):
			piv.rotation.z = float(item["base_z"]) + sin(_tiempo * float(item["freq"]) + float(item["fase"])) * 0.032

	# Flashes fotográficos sutiles desde la platea
	_timer_flash_pub -= delta
	if _timer_flash_pub <= 0.0 and not _transicion_en_curso:
		_timer_flash_pub = randf_range(1.1, 2.6)
		_lanzar_flash_publico_3d()

	# Modo interactivo 360°: teclado + suavizado de órbita + giro automático si no se toca
	if _interactivo_activo and not _transicion_en_curso:
		var dx_key: float = 0.0
		var dy_key: float = 0.0
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
			dx_key -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			dx_key += 1.0
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
			dy_key += 1.0
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
			dy_key -= 1.0

		if absf(dx_key) > 0.01 or absf(dy_key) > 0.01:
			_yaw_objetivo += dx_key * delta * 1.65
			_pitch_objetivo = clampf(_pitch_objetivo + dy_key * delta * 1.10, -0.18, 0.66)
			_tiempo_inactivo_rot = 0.0
		elif not _arrastrando_raton:
			_tiempo_inactivo_rot += delta
			if _tiempo_inactivo_rot > 2.2:
				_yaw_objetivo += delta * 0.14

		var k: float = 1.0 - exp(-delta * 7.5)
		_cam_yaw = lerpf(_cam_yaw, _yaw_objetivo, k)
		_cam_pitch = lerpf(_cam_pitch, _pitch_objetivo, k)
		_cam_dist = lerpf(_cam_dist, _dist_objetivo, k)
		_cam_target_y = lerpf(_cam_target_y, _target_y_objetivo, k)
		_cam_offset_x = lerpf(_cam_offset_x, _offset_x_objetivo, k)

	_aplicar_camara_orbita()


func _unhandled_input(event: InputEvent) -> void:
	if _transicion_en_curso:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if kc == KEY_M:
			GestorMusica.alternar_silencio()
			_refrescar_boton_musica()
			get_viewport().set_input_as_handled()
			return
		if _en_coreografia:
			if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
				_finalizar_coreografia_a_interactivo(true)
				get_viewport().set_input_as_handled()
				return
		else:
			if kc == KEY_H:
				_alternar_panel_resumen()
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_L:
				_alternar_iluminacion_gala()
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_C:
				_repetir_coreografia_3d()
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_EQUAL or kc == KEY_KP_ADD:
				_dist_objetivo = clampf(_dist_objetivo - 0.35, 2.30, 6.20)
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_MINUS or kc == KEY_KP_SUBTRACT:
				_dist_objetivo = clampf(_dist_objetivo + 0.35, 2.30, 6.20)
				get_viewport().set_input_as_handled()
				return

	if not _interactivo_activo:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando_raton = mb.pressed
			if mb.pressed:
				_tiempo_inactivo_rot = 0.0
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_dist_objetivo = clampf(_dist_objetivo - 0.30, 2.30, 6.20)
			_tiempo_inactivo_rot = 0.0
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_dist_objetivo = clampf(_dist_objetivo + 0.30, 2.30, 6.20)
			_tiempo_inactivo_rot = 0.0
	elif event is InputEventMouseMotion and _arrastrando_raton:
		var mm := event as InputEventMouseMotion
		_yaw_objetivo -= mm.relative.x * 0.0085
		_pitch_objetivo = clampf(_pitch_objetivo + mm.relative.y * 0.0065, -0.18, 0.66)
		_tiempo_inactivo_rot = 0.0


# ==============================================================================
# 1. ESCENARIO TEATRAL 3D (ENTORNO, PASARELA, CORTINAJES, COLUMNAS Y GUIRNALDAS)
# ==============================================================================

func _construir_entorno_teatro_3d() -> void:
	# Entorno atmosférico ACES + Bloom sutil de Alta Costura
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.040, 0.015, 0.062)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.16, 0.34)
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.96
	env.ssao_enabled = true
	env.ssao_radius = 0.62
	env.ssao_intensity = 1.45
	env.ssao_power = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.40
	env.glow_strength = 0.82
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.28
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.04, 0.15)
	env.fog_density = 0.016
	world_env.environment = env
	add_child(world_env)

	var teatro := Node3D.new()
	teatro.name = "EscenarioGranGala3D"
	add_child(teatro)

	# Texturas procedurales HD de terciopelo y mármol para el escenario teatral
	var tex_terciopelo_norm := _crear_textura_ruido_normal(256, 0.18, 2.2)
	var tex_marmol_norm := _crear_textura_ruido_normal(256, 0.035, 1.1)

	# Materiales nobles del teatro
	var mat_suelo := StandardMaterial3D.new()
	mat_suelo.albedo_color = Color(0.082, 0.040, 0.112)
	mat_suelo.roughness = 0.15
	mat_suelo.metallic = 0.28
	mat_suelo.clearcoat_enabled = true
	mat_suelo.clearcoat = 0.55
	mat_suelo.clearcoat_roughness = 0.12
	mat_suelo.normal_enabled = true
	mat_suelo.normal_texture = tex_marmol_norm
	mat_suelo.normal_scale = 0.35
	mat_suelo.uv1_scale = Vector3(12.0, 12.0, 1.0)

	var mat_alfombra := StandardMaterial3D.new()
	mat_alfombra.albedo_color = Color(0.54, 0.055, 0.14)
	mat_alfombra.roughness = 0.86
	mat_alfombra.metallic = 0.02
	mat_alfombra.rim_enabled = true
	mat_alfombra.rim = 0.36
	mat_alfombra.rim_tint = 0.50
	mat_alfombra.normal_enabled = true
	mat_alfombra.normal_texture = tex_terciopelo_norm
	mat_alfombra.normal_scale = 0.45
	mat_alfombra.uv1_scale = Vector3(3.0, 14.0, 1.0)

	var mat_oro_teatro := StandardMaterial3D.new()
	mat_oro_teatro.albedo_color = Color(0.96, 0.78, 0.36)
	mat_oro_teatro.metallic = 0.90
	mat_oro_teatro.roughness = 0.20
	mat_oro_teatro.clearcoat_enabled = true
	mat_oro_teatro.clearcoat = 0.40
	mat_oro_teatro.emission_enabled = true
	mat_oro_teatro.emission = Color(0.92, 0.72, 0.30)
	mat_oro_teatro.emission_energy_multiplier = 0.12

	var mat_cortina_a := StandardMaterial3D.new()
	mat_cortina_a.albedo_color = Color(0.39, 0.045, 0.118)
	mat_cortina_a.roughness = 0.88
	mat_cortina_a.metallic = 0.04
	mat_cortina_a.rim_enabled = true
	mat_cortina_a.rim = 0.40
	mat_cortina_a.rim_tint = 0.55
	mat_cortina_a.normal_enabled = true
	mat_cortina_a.normal_texture = tex_terciopelo_norm
	mat_cortina_a.normal_scale = 0.38
	mat_cortina_a.uv1_scale = Vector3(2.0, 8.0, 1.0)

	var mat_cortina_b := StandardMaterial3D.new()
	mat_cortina_b.albedo_color = Color(0.28, 0.032, 0.092)
	mat_cortina_b.roughness = 0.90
	mat_cortina_b.metallic = 0.04
	mat_cortina_b.rim_enabled = true
	mat_cortina_b.rim = 0.34
	mat_cortina_b.rim_tint = 0.50
	mat_cortina_b.normal_enabled = true
	mat_cortina_b.normal_texture = tex_terciopelo_norm
	mat_cortina_b.normal_scale = 0.38
	mat_cortina_b.uv1_scale = Vector3(2.0, 8.0, 1.0)

	var mat_columna := StandardMaterial3D.new()
	mat_columna.albedo_color = Color(0.90, 0.82, 0.70)
	mat_columna.roughness = 0.42
	mat_columna.metallic = 0.12

	var mat_bombilla := StandardMaterial3D.new()
	mat_bombilla.albedo_color = Color(1.0, 0.94, 0.78)
	mat_bombilla.emission_enabled = true
	mat_bombilla.emission = Color(1.0, 0.88, 0.56)
	mat_bombilla.emission_energy_multiplier = 2.4
	mat_bombilla.roughness = 0.15

	# 1. Suelo pulido oscuro de salón
	var suelo := MeshInstance3D.new()
	var pl_s := PlaneMesh.new()
	pl_s.size = Vector2(36.0, 36.0)
	suelo.mesh = pl_s
	suelo.material_override = mat_suelo
	teatro.add_child(suelo)

	# 2. Alfombra roja real con doble ribete dorado + candilejas laterales
	var alfombra := MeshInstance3D.new()
	var bx_a := BoxMesh.new()
	bx_a.size = Vector3(2.8, 0.03, 14.0)
	alfombra.mesh = bx_a
	alfombra.position = Vector3(0.0, 0.015, 2.2)
	alfombra.material_override = mat_alfombra
	teatro.add_child(alfombra)

	for sx in [-1.0, 1.0]:
		var borde := MeshInstance3D.new()
		var bx_b := BoxMesh.new()
		bx_b.size = Vector3(0.11, 0.04, 14.0)
		borde.mesh = bx_b
		borde.position = Vector3(sx * 1.44, 0.02, 2.2)
		borde.material_override = mat_oro_teatro
		teatro.add_child(borde)

		for i in range(7):
			var z_f: float = 2.1 + float(i) * 1.05
			var bomb := MeshInstance3D.new()
			var esf := SphereMesh.new()
			esf.radius = 0.045
			esf.height = 0.065
			bomb.mesh = esf
			bomb.position = Vector3(sx * 1.56, 0.04, z_f)
			bomb.material_override = mat_bombilla
			teatro.add_child(bomb)

	# 3. Gran semicírculo de cortinajes plisados carmesí envolviendo la sala (360° fondo elegante)
	var num_pliegues: int = 32
	var radio_cortina: float = 7.4
	for i in range(num_pliegues):
		var ang: float = (float(i) / float(num_pliegues)) * TAU
		var r_pl: float = radio_cortina + (0.20 if i % 2 == 0 else -0.14)
		var cort := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.56
		cil.bottom_radius = 0.68
		cil.height = 8.4
		cil.radial_segments = 16
		cort.mesh = cil
		cort.position = Vector3(sin(ang) * r_pl, 4.1, cos(ang) * r_pl)
		cort.material_override = mat_cortina_a if i % 2 == 0 else mat_cortina_b
		teatro.add_child(cort)

	# Cenefa dorada perimetral sobre las cortinas
	var cenefa := MeshInstance3D.new()
	var tor_cen := TorusMesh.new()
	tor_cen.inner_radius = 6.75
	tor_cen.outer_radius = 7.25
	tor_cen.rings = 48
	cenefa.mesh = tor_cen
	cenefa.position = Vector3(0.0, 6.2, 0.0)
	cenefa.material_override = mat_oro_teatro
	teatro.add_child(cenefa)

	# 4. 8 Columnas clásicas doradas alrededor de la rotonda del teatro
	var num_cols: int = 8
	var radio_col: float = 6.2
	for i in range(num_cols):
		var ang: float = (float(i) + 0.5) * (TAU / float(num_cols))
		var pos_c := Vector3(sin(ang) * radio_col, 0.0, cos(ang) * radio_col)

		var pedestal_col := MeshInstance3D.new()
		var bx_p := BoxMesh.new()
		bx_p.size = Vector3(0.76, 0.65, 0.76)
		pedestal_col.mesh = bx_p
		pedestal_col.position = pos_c + Vector3(0.0, 0.325, 0.0)
		pedestal_col.rotation.y = ang
		pedestal_col.material_override = mat_oro_teatro
		teatro.add_child(pedestal_col)

		var fuste := MeshInstance3D.new()
		var cil_f := CylinderMesh.new()
		cil_f.top_radius = 0.24
		cil_f.bottom_radius = 0.29
		cil_f.height = 5.4
		cil_f.radial_segments = 18
		fuste.mesh = cil_f
		fuste.position = pos_c + Vector3(0.0, 3.35, 0.0)
		fuste.material_override = mat_columna
		teatro.add_child(fuste)

		var capitel := MeshInstance3D.new()
		var cil_cap := CylinderMesh.new()
		cil_cap.top_radius = 0.42
		cil_cap.bottom_radius = 0.25
		cil_cap.height = 0.46
		capitel.mesh = cil_cap
		capitel.position = pos_c + Vector3(0.0, 6.1, 0.0)
		capitel.material_override = mat_oro_teatro
		teatro.add_child(capitel)

	# 5. Guirnalda circular de luces cálidas de gala (generan suave halo dorado al girar 360°)
	var num_perlas: int = 40
	var radio_perlas: float = 5.55
	for i in range(num_perlas):
		var ang: float = (float(i) / float(num_perlas)) * TAU
		var caida: float = absf(sin(ang * 4.0)) * 0.62
		var perla := MeshInstance3D.new()
		var esf_p := SphereMesh.new()
		esf_p.radius = 0.055
		esf_p.height = 0.11
		perla.mesh = esf_p
		perla.position = Vector3(sin(ang) * radio_perlas, 4.95 - caida, cos(ang) * radio_perlas)
		perla.material_override = mat_bombilla
		teatro.add_child(perla)


# ==============================================================================
# 2. PEDESTAL GIRATORIO DE 3 NIVELES + SHIFT DRESS 3D + MANIQUÍ ESTRELLA
# ==============================================================================

func _construir_pedestal_y_vestido_3d() -> void:
	_pedestal_giratorio = Node3D.new()
	_pedestal_giratorio.name = "PedestalGiratorio3D"
	add_child(_pedestal_giratorio)

	var mat_terciopelo_ped := StandardMaterial3D.new()
	mat_terciopelo_ped.albedo_color = Color(0.28, 0.05, 0.16)
	mat_terciopelo_ped.roughness = 0.78
	mat_terciopelo_ped.metallic = 0.06

	var mat_laca_ped := StandardMaterial3D.new()
	mat_laca_ped.albedo_color = Color(0.11, 0.05, 0.16)
	mat_laca_ped.roughness = 0.14
	mat_laca_ped.metallic = 0.36

	var mat_oro_ped := StandardMaterial3D.new()
	mat_oro_ped.albedo_color = Color(0.98, 0.80, 0.38)
	mat_oro_ped.metallic = 0.90
	mat_oro_ped.roughness = 0.18
	mat_oro_ped.emission_enabled = true
	mat_oro_ped.emission = Color(0.96, 0.78, 0.34)
	mat_oro_ped.emission_energy_multiplier = 0.16

	_halo_pedestal_mat = StandardMaterial3D.new()
	_halo_pedestal_mat.albedo_color = Color(1.0, 0.94, 0.74)
	_halo_pedestal_mat.emission_enabled = true
	_halo_pedestal_mat.emission = Color(1.0, 0.84, 0.44)
	_halo_pedestal_mat.emission_energy_multiplier = 1.35
	_halo_pedestal_mat.roughness = 0.2

	# Nivel 1 del pedestal (escalón inferior ancho)
	var esc1 := MeshInstance3D.new()
	var c1 := CylinderMesh.new()
	c1.top_radius = 1.56
	c1.bottom_radius = 1.66
	c1.height = 0.14
	c1.radial_segments = 48
	esc1.mesh = c1
	esc1.position = Vector3(0.0, 0.07, 0.0)
	esc1.material_override = mat_terciopelo_ped
	_pedestal_giratorio.add_child(esc1)

	var aro1 := MeshInstance3D.new()
	var t1 := TorusMesh.new()
	t1.inner_radius = 1.51
	t1.outer_radius = 1.60
	t1.rings = 48
	aro1.mesh = t1
	aro1.position = Vector3(0.0, 0.14, 0.0)
	aro1.material_override = mat_oro_ped
	_pedestal_giratorio.add_child(aro1)

	# Nivel 2 del pedestal (tambor ciruela con 16 tachuelas luminosas doradas)
	var esc2 := MeshInstance3D.new()
	var c2 := CylinderMesh.new()
	c2.top_radius = 1.24
	c2.bottom_radius = 1.30
	c2.height = 0.15
	c2.radial_segments = 48
	esc2.mesh = c2
	esc2.position = Vector3(0.0, 0.215, 0.0)
	esc2.material_override = mat_laca_ped
	_pedestal_giratorio.add_child(esc2)

	for i in range(16):
		var a: float = (float(i) / 16.0) * TAU
		var per := MeshInstance3D.new()
		var ep := SphereMesh.new()
		ep.radius = 0.032
		ep.height = 0.064
		per.mesh = ep
		per.position = Vector3(cos(a) * 1.275, 0.215, sin(a) * 1.275)
		per.material_override = _halo_pedestal_mat
		_pedestal_giratorio.add_child(per)

	# Nivel 3 del pedestal (plato superior pulido en y = 0.42 + aro luminoso de gala)
	var esc3 := MeshInstance3D.new()
	var c3 := CylinderMesh.new()
	c3.top_radius = 1.02
	c3.bottom_radius = 1.06
	c3.height = 0.13
	c3.radial_segments = 48
	esc3.mesh = c3
	esc3.position = Vector3(0.0, 0.355, 0.0)
	esc3.material_override = mat_laca_ped
	_pedestal_giratorio.add_child(esc3)

	var aro_top := MeshInstance3D.new()
	var t_top := TorusMesh.new()
	t_top.inner_radius = 0.99
	t_top.outer_radius = 1.06
	t_top.rings = 64
	t_top.ring_segments = 20
	aro_top.mesh = t_top
	aro_top.position = Vector3(0.0, ALTURA_TOPE_PEDESTAL, 0.0)
	aro_top.material_override = _halo_pedestal_mat
	_pedestal_giratorio.add_child(aro_top)

	# Emblema de estrella dorada de 8 puntas incrustado en el plato pulido del pedestal
	for ie in range(4):
		var rayo := MeshInstance3D.new()
		var bx_r := BoxMesh.new()
		bx_r.size = Vector3(1.56 if ie % 2 == 0 else 1.24, 0.008, 0.065)
		rayo.mesh = bx_r
		rayo.position = Vector3(0.0, ALTURA_TOPE_PEDESTAL + 0.003, 0.0)
		rayo.rotation.y = float(ie) * (PI * 0.25)
		rayo.material_override = mat_oro_ped
		_pedestal_giratorio.add_child(rayo)

	# Pivote del Vestido + Maniquí Estrella montado exactamente sobre el tope del pedestal
	_pivote_vestido = Node3D.new()
	_pivote_vestido.name = "PivoteVestido3D"
	_pivote_vestido.position = Vector3(0.0, ALTURA_TOPE_PEDESTAL, 0.0)
	_pedestal_giratorio.add_child(_pivote_vestido)

	if escena_modelo_glb != null:
		var inst := escena_modelo_glb.instantiate()
		if inst is Node3D:
			_pivote_vestido.add_child(inst)
			return

	var conjunto: Dictionary = ConstructorVestido3D.construir_conjunto_completo()
	var raiz_vestido: Node3D = conjunto["raiz"] as Node3D
	_pivote_vestido.add_child(raiz_vestido)

	var mats: Array = conjunto.get("materiales_seda", [])
	for m in mats:
		if m is ShaderMaterial:
			var sm := m as ShaderMaterial
			sm.set_shader_parameter("intensidad_purpura_eterna", _intensidad_purpura_actual)
			_materiales_seda.append(sm)


# ==============================================================================
# 3. ILUMINACIÓN DE CINE (3 PUNTOS + UPLIGHT + 3 FOCOS VOLUMÉTRICOS 3D)
# ==============================================================================

func _construir_iluminacion_y_focos_3d() -> void:
	var centro_vestido := Vector3(0.0, ALTURA_TOPE_PEDESTAL + 1.44, 0.0)

	# Foco principal cálido champán (calibrado PBR para colores lavanda ricos sin quemar a blanco)
	_luz_clave = SpotLight3D.new()
	_luz_clave.position = Vector3(2.8, 5.2, 3.9)
	_luz_clave.light_color = Color(1.0, 0.93, 0.82)
	_luz_clave.light_energy = 4.2
	_luz_clave.spot_range = 18.0
	_luz_clave.spot_angle = 34.0
	_luz_clave.spot_attenuation = 0.85
	_luz_clave.shadow_enabled = true
	_luz_clave.shadow_blur = 1.8
	_luz_clave.shadow_bias = 0.02
	_luz_clave.shadow_normal_bias = 0.75
	add_child(_luz_clave)
	_luz_clave.look_at(centro_vestido, Vector3.UP)

	# Contraluz lavanda-amatista (recorta los pliegues sin blanquear el tejido)
	_luz_rim = SpotLight3D.new()
	_luz_rim.position = Vector3(-2.7, 4.6, -3.4)
	_luz_rim.light_color = Color(0.84, 0.50, 1.0)
	_luz_rim.light_energy = 3.6
	_luz_rim.spot_range = 17.0
	_luz_rim.spot_angle = 38.0
	_luz_rim.spot_attenuation = 0.90
	add_child(_luz_rim)
	_luz_rim.look_at(centro_vestido, Vector3.UP)

	# Luz de relleno rosado-dorado frontal izquierda (preserva contraste profundo en los pliegues)
	_luz_fill = SpotLight3D.new()
	_luz_fill.position = Vector3(-3.4, 3.3, 2.8)
	_luz_fill.light_color = Color(0.98, 0.76, 0.74)
	_luz_fill.light_energy = 1.9
	_luz_fill.spot_range = 16.0
	_luz_fill.spot_angle = 44.0
	add_child(_luz_fill)
	_luz_fill.look_at(centro_vestido, Vector3.UP)

	# Contraluz dorada trasera derecha (equilibra al girar 360° a la espalda del vestido)
	var luz_espalda := SpotLight3D.new()
	luz_espalda.position = Vector3(3.1, 3.6, -2.9)
	luz_espalda.light_color = Color(1.0, 0.85, 0.62)
	luz_espalda.light_energy = 2.4
	luz_espalda.spot_range = 16.0
	luz_espalda.spot_angle = 42.0
	add_child(luz_espalda)
	luz_espalda.look_at(centro_vestido, Vector3.UP)

	# Uplight cálido sutil desde el pedestal hacia la enagua y el bordado del dobladillo
	_luz_pedestal = OmniLight3D.new()
	_luz_pedestal.position = Vector3(0.0, ALTURA_TOPE_PEDESTAL + 0.34, 0.65)
	_luz_pedestal.light_color = Color(1.0, 0.86, 0.64)
	_luz_pedestal.light_energy = 0.95
	_luz_pedestal.omni_range = 4.4
	add_child(_luz_pedestal)

	# Luz puntual para flashes fotográficos esporádicos de la audiencia
	_luz_flash_pub = OmniLight3D.new()
	_luz_flash_pub.position = Vector3(3.2, 2.0, 4.4)
	_luz_flash_pub.light_color = Color(1.0, 0.98, 0.92)
	_luz_flash_pub.light_energy = 0.0
	_luz_flash_pub.omni_range = 9.0
	add_child(_luz_flash_pub)

	# 3 Haces volumétricos de focos teatrales cayendo desde las alturas sobre el vestido
	_crear_haz_foco_3d(Vector3(-2.3, 6.4, -1.6), Vector3(0.1, 0.55, 0.1), Color(1.0, 0.88, 0.54), 0.13, 0.72, 0.0)
	_crear_haz_foco_3d(Vector3(2.4, 6.5, -1.4), Vector3(-0.1, 0.55, 0.15), Color(0.92, 0.64, 1.0), 0.11, 0.64, 2.1)
	_crear_haz_foco_3d(Vector3(0.0, 6.8, -2.5), Vector3(0.0, 0.45, 0.0), Color(1.0, 0.92, 0.68), 0.10, 0.52, 4.2)


func _crear_haz_foco_3d(origen: Vector3, destino: Vector3, color_luz: Color, intens: float, freq: float, fase: float) -> void:
	var pivote := Node3D.new()
	pivote.position = origen
	add_child(pivote)

	var dir_vec: Vector3 = destino - origen
	var largo: float = dir_vec.length()
	var dir: Vector3 = dir_vec / maxf(0.001, largo)

	var cono := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.12
	cil.bottom_radius = 1.65
	cil.height = largo
	cil.radial_segments = 28
	cil.rings = 10
	cil.cap_top = false
	cil.cap_bottom = false
	cono.mesh = cil
	cono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = SHADER_HAZ_FOCO
	mat.set_shader_parameter("color_haz", color_luz)
	mat.set_shader_parameter("intensidad", intens)
	cono.material_override = mat
	_materiales_haces.append(mat)

	# Alinear eje +Y del cono hacia el foco superior (-dir)
	var eje_y: Vector3 = -dir
	var ref: Vector3 = Vector3.FORWARD if absf(eje_y.dot(Vector3.FORWARD)) < 0.94 else Vector3.RIGHT
	var eje_x: Vector3 = ref.cross(eje_y).normalized()
	var eje_z: Vector3 = eje_x.cross(eje_y).normalized()
	cono.position = dir * (largo * 0.5)
	cono.basis = Basis(eje_x, eje_y, eje_z)
	pivote.add_child(cono)

	_haces_foco.append({
		"pivote": pivote,
		"base_z": pivote.rotation.z,
		"freq": freq,
		"fase": fase
	})


# ==============================================================================
# 4. CONFETI 3D Y CHISPAS DE ALTA COSTURA
# ==============================================================================

func _construir_particulas_gala_3d() -> void:
	# 1. Confeti 3D dorado, rosa y lavanda flotando por toda la escena
	_confeti_3d = GPUParticles3D.new()
	_confeti_3d.position = Vector3(0.0, 5.4, 0.0)
	_confeti_3d.amount = 110
	_confeti_3d.lifetime = 5.6
	_confeti_3d.preprocess = 2.4
	_confeti_3d.visibility_aabb = AABB(Vector3(-8.0, -6.0, -8.0), Vector3(16.0, 12.0, 16.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(4.2, 0.4, 4.2)
	pmat.direction = Vector3(0.0, -1.0, 0.0)
	pmat.spread = 32.0
	pmat.initial_velocity_min = 0.28
	pmat.initial_velocity_max = 0.78
	pmat.gravity = Vector3(0.0, -0.34, 0.0)
	pmat.angular_velocity_min = -180.0
	pmat.angular_velocity_max = 180.0
	pmat.angle_min = -180.0
	pmat.angle_max = 180.0
	pmat.particle_flag_rotate_y = true
	pmat.scale_min = 0.65
	pmat.scale_max = 1.25
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.34, 0.68, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.86, 0.36, 1.0),
		Color(0.96, 0.56, 0.84, 1.0),
		Color(0.76, 0.58, 1.0, 0.92),
		Color(1.0, 0.94, 0.72, 0.0)
	])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pmat.color_ramp = gt
	_confeti_3d.process_material = pmat

	var quad_c := QuadMesh.new()
	quad_c.size = Vector2(0.075, 0.042)
	var mat_c := StandardMaterial3D.new()
	mat_c.vertex_color_use_as_albedo = true
	mat_c.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_c.metallic = 0.55
	mat_c.roughness = 0.25
	mat_c.emission_enabled = true
	mat_c.emission = Color(1.0, 0.86, 0.58)
	mat_c.emission_energy_multiplier = 0.28
	quad_c.material = mat_c
	_confeti_3d.draw_pass_1 = quad_c
	add_child(_confeti_3d)

	# 2. Polvo de estrellas dorado ascendiendo suavemente alrededor del vestido
	_chispas_3d = GPUParticles3D.new()
	_chispas_3d.position = Vector3(0.0, ALTURA_TOPE_PEDESTAL + 0.15, 0.0)
	_chispas_3d.amount = 46
	_chispas_3d.lifetime = 3.6
	_chispas_3d.preprocess = 1.6
	_chispas_3d.visibility_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(8.0, 6.0, 8.0))

	var smat := ParticleProcessMaterial.new()
	smat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	smat.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	smat.emission_ring_height = 0.25
	smat.emission_ring_radius = 1.08
	smat.emission_ring_inner_radius = 0.58
	smat.direction = Vector3(0.0, 1.0, 0.0)
	smat.spread = 18.0
	smat.initial_velocity_min = 0.42
	smat.initial_velocity_max = 0.86
	smat.gravity = Vector3(0.0, 0.08, 0.0)
	smat.scale_min = 0.45
	smat.scale_max = 1.15
	var grad_s := Gradient.new()
	grad_s.offsets = PackedFloat32Array([0.0, 0.35, 0.80, 1.0])
	grad_s.colors = PackedColorArray([
		Color(1.0, 0.92, 0.62, 0.0),
		Color(1.0, 0.90, 0.54, 1.0),
		Color(0.92, 0.72, 1.0, 0.85),
		Color(1.0, 0.96, 0.84, 0.0)
	])
	var gt_s := GradientTexture1D.new()
	gt_s.gradient = grad_s
	smat.color_ramp = gt_s
	_chispas_3d.process_material = smat

	var esf_s := SphereMesh.new()
	esf_s.radius = 0.020
	esf_s.height = 0.040
	var mat_s := StandardMaterial3D.new()
	mat_s.vertex_color_use_as_albedo = true
	mat_s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	esf_s.material = mat_s
	_chispas_3d.draw_pass_1 = esf_s
	add_child(_chispas_3d)


# ==============================================================================
# 5. CÁMARA ORBITAL 360° Y COREOGRAFÍA DE 4 PLANOS DE DIRECTOR
# ==============================================================================

func _construir_camara_3d() -> void:
	_camara = Camera3D.new()
	_camara.name = "CamaraGala3D"
	_camara.fov = _cam_fov
	_camara.near = 0.08
	_camara.far = 85.0
	_camara.current = true
	add_child(_camara)


func _aplicar_camara_orbita() -> void:
	if _camara == null or not _camara.is_inside_tree():
		return
	var cp: float = cos(_cam_pitch)
	var sp: float = sin(_cam_pitch)
	var sy: float = sin(_cam_yaw)
	var cy: float = cos(_cam_yaw)

	var centro := Vector3(0.0, _cam_target_y, 0.0)
	var offset_esf := Vector3(sy * cp, sp, cy * cp) * _cam_dist

	# Vector derecha horizontal de la cámara: trasladar cámara y objetivo juntos desplaza el vestido
	# a la mitad derecha sin distorsión de perspectiva en ningún ángulo de los 360°
	var derecha := Vector3(cy, 0.0, -sy)
	var despl := derecha * (-_cam_offset_x)

	var pos_cam: Vector3 = centro + offset_esf + despl
	var objetivo: Vector3 = centro + despl
	_camara.position = pos_cam
	_camara.fov = _cam_fov
	if pos_cam.distance_squared_to(objetivo) > 0.001:
		_camara.look_at(objetivo, Vector3.UP)


func _iniciar_coreografia_3d(con_crescendo_intro: bool = true) -> void:
	_id_secuencia += 1
	var mi_id: int = _id_secuencia
	_en_coreografia = true
	_interactivo_activo = false
	_panel_oculto = false

	if _barra_controles_3d != null:
		_barra_controles_3d.visible = false
	if _panel_ayuda_3d != null:
		_panel_ayuda_3d.visible = false
	if _panel_resumen != null:
		_panel_resumen.visible = false
		_panel_resumen.modulate.a = 0.0
	if _lbl_saltar != null:
		_lbl_saltar.visible = true
	if _barra_inf != null:
		_barra_inf.visible = true
		_barra_inf.modulate.a = 1.0

	# Posicionamiento inicial del Plano 1 antes del warm-up silencioso de D3D12
	_cam_yaw = -0.44
	_cam_pitch = 0.08
	_cam_dist = 2.45
	_cam_target_y = 1.24
	_cam_offset_x = 0.0
	_cam_fov = 38.0
	_aplicar_camara_orbita()

	if con_crescendo_intro:
		# Garantizamos silencio limpio durante los 4 fotogramas de compilación D3D12 (cero tirones de audio)
		GestorMusica.detener(0.18)
		GestorSFX.detener_todos()
		if _velo_entrada_editorial != null:
			_velo_entrada_editorial.visible = true
			_velo_entrada_editorial.modulate.a = 1.0
		if _contenido_editorial != null:
			_contenido_editorial.modulate.a = 0.0

		for _f in range(4):
			await get_tree().process_frame
			if mi_id != _id_secuencia or not is_inside_tree():
				return

		# Ahora, con GPU y audio 100% estables, entra UNA sola vez la tarjeta editorial + el crescendo sinfónico
		GestorMusica.reproducir("final_3d", -7.5, 0.22)
		if _contenido_editorial != null:
			var tw_txt: Tween = create_tween()
			tw_txt.tween_property(_contenido_editorial, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)

		# Acompañamos el ascenso grave -> clímax (0.00s -> 3.40s) y disolvemos el velo justo al estallar la orquesta
		await get_tree().create_timer(3.15).timeout
		if mi_id != _id_secuencia or not _en_coreografia or not is_inside_tree():
			return

		if _velo_entrada_editorial != null:
			var tw_fl: Tween = create_tween()
			tw_fl.tween_property(_velo_entrada_editorial, "modulate:a", 0.0, 1.05).set_trans(Tween.TRANS_SINE)
			tw_fl.tween_callback(func() -> void:
				if is_instance_valid(_velo_entrada_editorial):
					_velo_entrada_editorial.visible = false
			)
	else:
		# Al pulsar "Planos [C]" repetimos la coreografía sin repetir la pantalla de transición ni cortar el himno
		if _velo_entrada_editorial != null:
			_velo_entrada_editorial.visible = false
		GestorMusica.reproducir("final_3d", -7.5, 0.35)

	# --- PLANO 1 (0.0 -> 2.9s): Travellin ascendente desde los 10 pliegues hasta el broche y lazo ---
	_actualizar_badge_plano("PLANO I · DETALLE DE SEDA, BORDADO Y BROCHE")
	_mostrar_subtitulo("Seda lavanda, bordado dorado y diez pliegues vivos forjados en cada prueba...")

	_tween_camara = create_tween()
	_tween_camara.set_parallel(true)
	_tween_camara.set_trans(Tween.TRANS_SINE)
	_tween_camara.set_ease(Tween.EASE_IN_OUT)
	_tween_camara.tween_property(self, "_cam_yaw", 0.28, 2.9)
	_tween_camara.tween_property(self, "_cam_pitch", 0.14, 2.9)
	_tween_camara.tween_property(self, "_cam_dist", 2.22, 2.9)
	_tween_camara.tween_property(self, "_cam_target_y", 1.88, 2.9)
	await _tween_camara.finished
	if mi_id != _id_secuencia or not _en_coreografia or not is_inside_tree():
		return

	# --- PLANO 2 (2.8 -> 5.5s): Escote Bardot drapeado, mangas de volante y remate dorado ---
	_actualizar_badge_plano("PLANO II · ESCOTE BARDOT Y VOLANTES")
	_mostrar_subtitulo("De un probador olvidado a coronar la Gran Gala de Alta Costura SHIFT...")
	_cam_yaw = 0.72
	_cam_pitch = 0.27
	_cam_dist = 2.38
	_cam_target_y = 2.32
	_cam_fov = 39.5
	_aplicar_camara_orbita()

	_tween_camara = create_tween()
	_tween_camara.set_parallel(true)
	_tween_camara.set_trans(Tween.TRANS_SINE)
	_tween_camara.set_ease(Tween.EASE_IN_OUT)
	_tween_camara.tween_property(self, "_cam_yaw", -0.82, 2.75)
	_tween_camara.tween_property(self, "_cam_pitch", 0.16, 2.75)
	_tween_camara.tween_property(self, "_cam_dist", 2.52, 2.75)
	_tween_camara.tween_property(self, "_cam_target_y", 2.12, 2.75)
	await _tween_camara.finished
	if mi_id != _id_secuencia or not _en_coreografia or not is_inside_tree():
		return

	# --- PLANO 3 (5.5 -> 8.2s): Contrapicado épico mirando hacia arriba bajo los focos y confeti ---
	_actualizar_badge_plano("PLANO III · CONTRAPICADO BAJO LOS FOCOS")
	_mostrar_subtitulo("¡Contempla tu obra maestra alzarse entre luces doradas y ovaciones!")
	GestorSFX.reproducir("espejo", -4.5)
	_cam_yaw = -1.95
	_cam_pitch = -0.10
	_cam_dist = 3.95
	_cam_target_y = 1.90
	_cam_fov = 46.0
	_aplicar_camara_orbita()

	_tween_camara = create_tween()
	_tween_camara.set_parallel(true)
	_tween_camara.set_trans(Tween.TRANS_CUBIC)
	_tween_camara.set_ease(Tween.EASE_IN_OUT)
	_tween_camara.tween_property(self, "_cam_yaw", -0.45, 2.75)
	_tween_camara.tween_property(self, "_cam_pitch", 0.14, 2.75)
	_tween_camara.tween_property(self, "_cam_dist", 4.35, 2.75)
	_tween_camara.tween_property(self, "_cam_fov", 42.5, 2.75)
	await _tween_camara.finished
	if mi_id != _id_secuencia or not _en_coreografia or not is_inside_tree():
		return

	# --- PLANO 4 (8.2 -> 11.4s): Gran órbita 360° triunfal asentándose junto al resumen ---
	_actualizar_badge_plano("PLANO IV · ÓRBITA TRIUNFAL 360°")
	_mostrar_subtitulo("SHIFT Dress · Ya puedes girar el vestido 360° con el ratón o las flechas.")
	_tween_camara = create_tween()
	_tween_camara.set_parallel(true)
	_tween_camara.set_trans(Tween.TRANS_CUBIC)
	_tween_camara.set_ease(Tween.EASE_OUT)
	_tween_camara.tween_property(self, "_cam_yaw", -0.45 + TAU + 0.68, 3.20)
	_tween_camara.tween_property(self, "_cam_pitch", 0.19, 3.20)
	_tween_camara.tween_property(self, "_cam_dist", 4.75, 3.20)
	_tween_camara.tween_property(self, "_cam_target_y", 1.86, 3.20)
	_tween_camara.tween_property(self, "_cam_offset_x", 1.26, 2.20).set_delay(1.00)
	_tween_camara.tween_property(self, "_cam_fov", 42.0, 2.40)
	await _tween_camara.finished
	if mi_id != _id_secuencia or not _en_coreografia or not is_inside_tree():
		return

	_finalizar_coreografia_a_interactivo(false)


func _finalizar_coreografia_a_interactivo(inmediato: bool) -> void:
	if not _en_coreografia and _interactivo_activo:
		return
	_en_coreografia = false
	_interactivo_activo = true
	_tiempo_inactivo_rot = 0.0

	if _tween_camara != null and _tween_camara.is_valid():
		_tween_camara.kill()

	# Si el jugador saltó durante el velo editorial / crescendo, disolver el velo y asegurar el himno 3D
	if _velo_entrada_editorial != null and _velo_entrada_editorial.visible:
		var tw_v: Tween = create_tween()
		tw_v.tween_property(_velo_entrada_editorial, "modulate:a", 0.0, 0.35)
		tw_v.tween_callback(func() -> void:
			if is_instance_valid(_velo_entrada_editorial):
				_velo_entrada_editorial.visible = false
		)
	GestorMusica.reproducir("final_3d", -7.5, 0.35)

	_cam_yaw = wrapf(_cam_yaw, -PI, PI)
	_yaw_objetivo = 0.24 if inmediato else _cam_yaw
	_pitch_objetivo = 0.19
	_dist_objetivo = 4.75
	_target_y_objetivo = 1.86
	_offset_x_objetivo = 1.26
	_cam_fov = 42.0

	_actualizar_badge_plano("ESCAPARATE 3D INTERACTIVO · 360°")

	if _lbl_saltar != null:
		_lbl_saltar.visible = false
	if _barra_inf != null:
		var tw_b: Tween = create_tween()
		tw_b.tween_property(_barra_inf, "modulate:a", 0.0, 0.35)
		tw_b.tween_callback(func() -> void: _barra_inf.visible = false)

	if _barra_controles_3d != null:
		_barra_controles_3d.visible = true
		_barra_controles_3d.modulate.a = 0.0
		var tw_c: Tween = create_tween()
		tw_c.tween_property(_barra_controles_3d, "modulate:a", 1.0, 0.42)

	if _panel_ayuda_3d != null:
		_panel_ayuda_3d.visible = true
		_panel_ayuda_3d.modulate.a = 0.0
		var tw_a: Tween = create_tween()
		tw_a.tween_property(_panel_ayuda_3d, "modulate:a", 1.0, 0.45)

	if _panel_resumen != null:
		_panel_resumen.visible = true
		_panel_resumen.scale = Vector2(0.93, 0.93)
		var tw_p: Tween = create_tween()
		tw_p.set_parallel(true)
		tw_p.set_trans(Tween.TRANS_BACK)
		tw_p.set_ease(Tween.EASE_OUT)
		tw_p.tween_property(_panel_resumen, "modulate:a", 1.0, 0.48)
		tw_p.tween_property(_panel_resumen, "scale", Vector2.ONE, 0.48)


# ==============================================================================
# 6. CONTROLES INTERACTIVOS DEL ESCAPARATE 3D (OCULTAR UI / LUZ / REPETIR)
# ==============================================================================

func _alternar_panel_resumen() -> void:
	if not _interactivo_activo or _panel_resumen == null:
		return
	_panel_oculto = not _panel_oculto
	GestorSFX.reproducir("boton", -5.5, 1.08 if _panel_oculto else 0.96)

	if _lbl_btn_panel != null:
		_lbl_btn_panel.text = "Ver Resumen [H]" if _panel_oculto else "Solo Vestido 3D [H]"

	# Al ocultar el resumen, el vestido se desliza suavemente al centro de la pantalla en primer plano
	_offset_x_objetivo = 0.0 if _panel_oculto else 1.26
	_dist_objetivo = 4.20 if _panel_oculto else 4.75
	if _panel_ayuda_3d != null:
		_panel_ayuda_3d.offset_left = 340.0 if _panel_oculto else 626.0
		_panel_ayuda_3d.offset_right = -340.0 if _panel_oculto else -24.0

	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	if _panel_oculto:
		tw.tween_property(_panel_resumen, "modulate:a", 0.0, 0.28)
		tw.tween_callback(func() -> void: _panel_resumen.visible = false)
	else:
		_panel_resumen.visible = true
		tw.tween_property(_panel_resumen, "modulate:a", 1.0, 0.34)


func _alternar_iluminacion_gala() -> void:
	if not _interactivo_activo:
		return
	_modo_purpura = not _modo_purpura
	GestorSFX.reproducir("cristal_activar" if _modo_purpura else "espejo", -4.5, 1.06 if _modo_purpura else 0.98)

	if _lbl_btn_luz != null:
		_lbl_btn_luz.text = "Luz: Gala Dorada [L]" if _modo_purpura else "Luz: Púrpura Eterna [L]"

	var target_iri: float = 1.0 if _modo_purpura else (0.24 if _tiene_secretos else 0.0)
	var col_clave: Color = Color(0.84, 0.72, 1.0) if _modo_purpura else Color(1.0, 0.94, 0.80)
	var col_rim: Color = Color(0.38, 0.92, 1.0) if _modo_purpura else Color(0.88, 0.56, 1.0)
	var col_fill: Color = Color(0.96, 0.54, 0.94) if _modo_purpura else Color(1.0, 0.82, 0.72)
	var col_ped: Color = Color(0.76, 0.44, 1.0) if _modo_purpura else Color(1.0, 0.88, 0.66)
	var col_haz_a: Color = Color(0.68, 0.42, 1.0) if _modo_purpura else Color(1.0, 0.88, 0.54)
	var col_haz_b: Color = Color(0.36, 0.88, 1.0) if _modo_purpura else Color(0.92, 0.64, 1.0)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_SINE)
	if _luz_clave != null:
		tw.tween_property(_luz_clave, "light_color", col_clave, 0.65)
	if _luz_rim != null:
		tw.tween_property(_luz_rim, "light_color", col_rim, 0.65)
	if _luz_fill != null:
		tw.tween_property(_luz_fill, "light_color", col_fill, 0.65)
	if _luz_pedestal != null:
		tw.tween_property(_luz_pedestal, "light_color", col_ped, 0.65)
	if _halo_pedestal_mat != null:
		tw.tween_property(_halo_pedestal_mat, "emission", Color(0.76, 0.42, 1.0) if _modo_purpura else Color(1.0, 0.84, 0.44), 0.65)

	tw.tween_method(_aplicar_purpura_seda, _intensidad_purpura_actual, target_iri, 0.75)

	for i in range(_materiales_haces.size()):
		var hm: ShaderMaterial = _materiales_haces[i]
		var dest_c: Color = col_haz_b if i == 1 else col_haz_a
		hm.set_shader_parameter("color_haz", dest_c)


func _aplicar_purpura_seda(valor: float) -> void:
	_intensidad_purpura_actual = valor
	for sm in _materiales_seda:
		if sm != null:
			sm.set_shader_parameter("intensidad_purpura_eterna", valor)


func _repetir_coreografia_3d() -> void:
	if _transicion_en_curso:
		return
	GestorSFX.reproducir("boton", -4.5, 1.05)
	if _lbl_btn_panel != null:
		_lbl_btn_panel.text = "Solo Vestido 3D [H]"
	if _panel_ayuda_3d != null:
		_panel_ayuda_3d.offset_left = 626.0
		_panel_ayuda_3d.offset_right = -24.0
	_iniciar_coreografia_3d(false)


func _lanzar_flash_publico_3d() -> void:
	if _luz_flash_pub == null:
		return
	var ang: float = randf_range(-1.3, 1.3)
	_luz_flash_pub.position = Vector3(sin(ang) * 4.4, randf_range(1.2, 2.5), cos(ang) * 4.4)
	_luz_flash_pub.light_energy = 2.2
	var tw: Tween = create_tween()
	tw.tween_property(_luz_flash_pub, "light_energy", 0.0, 0.22)


# ==============================================================================
# 7. INTERFAZ 2D DE ALTA COSTURA (CABECERA, SUBTÍTULOS, TOOLBAR 3D Y RESUMEN)
# ==============================================================================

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


func _construir_ui_overlay() -> void:
	_capa_ui = CanvasLayer.new()
	_capa_ui.layer = 10
	add_child(_capa_ui)

	# 1. Banda superior editorial
	_barra_sup = ColorRect.new()
	_barra_sup.color = Color(0.065, 0.024, 0.095, 0.88)
	_barra_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_barra_sup.offset_bottom = 52.0
	_capa_ui.add_child(_barra_sup)

	var fila_sup := HBoxContainer.new()
	fila_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	fila_sup.offset_left = 24.0
	fila_sup.offset_right = -24.0
	fila_sup.offset_top = 8.0
	fila_sup.offset_bottom = 44.0
	fila_sup.add_theme_constant_override("separation", 10)
	_capa_ui.add_child(fila_sup)

	fila_sup.add_child(IconoVectorial.crear("estrella", 16.0, COLOR_ORO))
	var lbl_tit_sup := Label.new()
	lbl_tit_sup.text = "SHIFT DRESS · GRAN FINAL 3D"
	_aplicar_fuente(lbl_tit_sup, 15, "bold", Color(0.99, 0.89, 0.62, 1.0))
	fila_sup.add_child(lbl_tit_sup)

	var sep_v := Label.new()
	sep_v.text = "·"
	_aplicar_fuente(sep_v, 16, "bold", Color(0.76, 0.60, 0.82, 0.72), false)
	fila_sup.add_child(sep_v)

	_lbl_plano_badge = Label.new()
	_lbl_plano_badge.text = "PLANO I · DETALLE DE SEDA Y LAZO"
	_lbl_plano_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aplicar_fuente(_lbl_plano_badge, 13, "bold", Color(0.92, 0.84, 0.96, 0.90), false)
	fila_sup.add_child(_lbl_plano_badge)

	# Botonera interactiva 3D (se desbloquea al terminar la coreografía)
	_barra_controles_3d = HBoxContainer.new()
	_barra_controles_3d.visible = false
	_barra_controles_3d.add_theme_constant_override("separation", 8)
	fila_sup.add_child(_barra_controles_3d)

	var btn_luz := _crear_boton_toolbar("Luz: Púrpura Eterna [L]", "rombo", 184.0)
	_lbl_btn_luz = _extraer_label_boton(btn_luz)
	btn_luz.pressed.connect(_alternar_iluminacion_gala)
	_barra_controles_3d.add_child(btn_luz)

	var btn_panel := _crear_boton_toolbar("Solo Vestido 3D [H]", "estrella", 166.0)
	_lbl_btn_panel = _extraer_label_boton(btn_panel)
	btn_panel.pressed.connect(_alternar_panel_resumen)
	_barra_controles_3d.add_child(btn_panel)

	var btn_rep := _crear_boton_toolbar("Planos [C]", "play", 108.0)
	btn_rep.pressed.connect(_repetir_coreografia_3d)
	_barra_controles_3d.add_child(btn_rep)

	var btn_mus := _crear_boton_toolbar("Música [M]", "nota", 112.0)
	_lbl_btn_musica = _extraer_label_boton(btn_mus)
	_ic_btn_musica = _extraer_icono_boton(btn_mus)
	btn_mus.pressed.connect(func() -> void:
		GestorMusica.alternar_silencio()
		GestorSFX.reproducir("boton", -6.5, 1.06)
		_refrescar_boton_musica()
	)
	_barra_controles_3d.add_child(btn_mus)
	_refrescar_boton_musica()

	# 2. Banda inferior de subtítulos cinematográficos (centrada)
	_barra_inf = ColorRect.new()
	_barra_inf.color = Color(0.065, 0.024, 0.095, 0.90)
	_barra_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_barra_inf.offset_top = -66.0
	_capa_ui.add_child(_barra_inf)

	_label_subtitulo = Label.new()
	_label_subtitulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label_subtitulo.offset_top = 4.0
	_label_subtitulo.offset_bottom = -6.0
	_label_subtitulo.offset_left = 215.0
	_label_subtitulo.offset_right = -215.0
	_label_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_subtitulo.modulate.a = 0.0
	_aplicar_fuente(_label_subtitulo, 19, "reg", COLOR_CREMA)
	_barra_inf.add_child(_label_subtitulo)

	_lbl_saltar = Label.new()
	_lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lbl_saltar.offset_left = -248.0
	_lbl_saltar.offset_top = -46.0
	_lbl_saltar.offset_right = -22.0
	_lbl_saltar.offset_bottom = -18.0
	_lbl_saltar.text = "[Espacio / E] Modo libre 360°"
	_lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_saltar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(_lbl_saltar, 13, "bold", Color(0.88, 0.80, 0.94, 0.88))
	_capa_ui.add_child(_lbl_saltar)

	# 3. Pastilla inferior elegante con guía de cámara 360° (visible en modo interactivo)
	_panel_ayuda_3d = PanelContainer.new()
	_panel_ayuda_3d.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel_ayuda_3d.offset_left = 626.0
	_panel_ayuda_3d.offset_right = -24.0
	_panel_ayuda_3d.offset_top = -48.0
	_panel_ayuda_3d.offset_bottom = -14.0
	_panel_ayuda_3d.visible = false
	var est_ay := StyleBoxFlat.new()
	est_ay.bg_color = Color(0.08, 0.03, 0.12, 0.82)
	est_ay.border_color = Color(0.95, 0.78, 0.42, 0.56)
	est_ay.set_border_width_all(1)
	est_ay.set_corner_radius_all(12)
	est_ay.content_margin_left = 14.0
	est_ay.content_margin_right = 14.0
	est_ay.content_margin_top = 4.0
	est_ay.content_margin_bottom = 4.0
	_panel_ayuda_3d.add_theme_stylebox_override("panel", est_ay)
	_capa_ui.add_child(_panel_ayuda_3d)

	var lbl_ay := Label.new()
	lbl_ay.text = "Arrastra con el ratón o flechas para rotar 360°  ·  Rueda: Zoom"
	lbl_ay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_ay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(lbl_ay, 13, "bold", Color(0.98, 0.92, 0.82, 0.94), false)
	_panel_ayuda_3d.add_child(lbl_ay)

	# 4. Tarjeta izquierda de Resumen de Campaña (Alta Costura)
	_construir_panel_resumen(_capa_ui)

	# 5. Velo editorial único claro champán-marfil (el texto entra suavemente tras el warm-up)
	_velo_entrada_editorial = Control.new()
	_velo_entrada_editorial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo_entrada_editorial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_ui.add_child(_velo_entrada_editorial)

	var fondo_ve := ColorRect.new()
	fondo_ve.color = Color(0.992, 0.962, 0.905, 1.0)
	fondo_ve.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo_entrada_editorial.add_child(fondo_ve)

	_contenido_editorial = Control.new()
	_contenido_editorial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_contenido_editorial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenido_editorial.modulate.a = 0.0
	_velo_entrada_editorial.add_child(_contenido_editorial)

	var marco_ve_ext := Panel.new()
	marco_ve_ext.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco_ve_ext.offset_left = 36.0
	marco_ve_ext.offset_top = 36.0
	marco_ve_ext.offset_right = -36.0
	marco_ve_ext.offset_bottom = -36.0
	var est_mve := StyleBoxFlat.new()
	est_mve.bg_color = Color(1.0, 0.985, 0.955, 0.45)
	est_mve.border_color = Color(0.84, 0.65, 0.28, 0.72)
	est_mve.set_border_width_all(2)
	est_mve.set_corner_radius_all(18)
	marco_ve_ext.add_theme_stylebox_override("panel", est_mve)
	_contenido_editorial.add_child(marco_ve_ext)

	var marco_ve_int := Panel.new()
	marco_ve_int.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco_ve_int.offset_left = 48.0
	marco_ve_int.offset_top = 48.0
	marco_ve_int.offset_right = -48.0
	marco_ve_int.offset_bottom = -48.0
	var est_mvi := StyleBoxFlat.new()
	est_mvi.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	est_mvi.border_color = Color(0.84, 0.65, 0.28, 0.36)
	est_mvi.set_border_width_all(1)
	est_mvi.set_corner_radius_all(12)
	marco_ve_int.add_theme_stylebox_override("panel", est_mvi)
	_contenido_editorial.add_child(marco_ve_int)

	var cen_ve := CenterContainer.new()
	cen_ve.set_anchors_preset(Control.PRESET_FULL_RECT)
	_contenido_editorial.add_child(cen_ve)

	var vb_ve := VBoxContainer.new()
	vb_ve.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_ve.add_theme_constant_override("separation", 12)
	cen_ve.add_child(vb_ve)

	var fila_ve_e := HBoxContainer.new()
	fila_ve_e.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_ve_e.add_theme_constant_override("separation", 10)
	vb_ve.add_child(fila_ve_e)
	fila_ve_e.add_child(IconoVectorial.crear("rombo", 12.0, Color(0.76, 0.52, 0.14, 1.0)))
	var lbl_ve_e := Label.new()
	lbl_ve_e.text = "CLÍMAX DE LA GRAN GALA  ·  ALTA COSTURA"
	_aplicar_fuente(lbl_ve_e, 13, "bold", Color(0.68, 0.44, 0.12, 1.0), false)
	fila_ve_e.add_child(lbl_ve_e)
	fila_ve_e.add_child(IconoVectorial.crear("rombo", 12.0, Color(0.76, 0.52, 0.14, 1.0)))

	var lbl_ve_t := Label.new()
	lbl_ve_t.text = "SHIFT Dress · Exhibición 3D"
	lbl_ve_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(lbl_ve_t, 44, "serif", Color(0.28, 0.11, 0.26, 1.0), false)
	vb_ve.add_child(lbl_ve_t)

	var fila_ve_d := HBoxContainer.new()
	fila_ve_d.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_ve_d.add_theme_constant_override("separation", 12)
	vb_ve.add_child(fila_ve_d)
	var lin_vl := ColorRect.new()
	lin_vl.custom_minimum_size = Vector2(120.0, 2.0)
	lin_vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lin_vl.color = Color(0.84, 0.64, 0.24, 0.78)
	fila_ve_d.add_child(lin_vl)
	fila_ve_d.add_child(IconoVectorial.crear("estrella", 18.0, Color(0.84, 0.62, 0.18, 1.0)))
	var lin_vr := ColorRect.new()
	lin_vr.custom_minimum_size = Vector2(120.0, 2.0)
	lin_vr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lin_vr.color = Color(0.84, 0.64, 0.24, 0.78)
	fila_ve_d.add_child(lin_vr)

	var lbl_ve_s := Label.new()
	lbl_ve_s.text = "«Los focos convergen en 360° sobre la obra maestra de la pasarela...»"
	lbl_ve_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(lbl_ve_s, 19, "italic", Color(0.46, 0.26, 0.42, 0.95), false)
	vb_ve.add_child(lbl_ve_s)

	_telon = ColorRect.new()
	_telon.color = Color(0.05, 0.02, 0.08, 0.0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_ui.add_child(_telon)


func _construir_panel_resumen(capa: CanvasLayer) -> void:
	_panel_resumen = PanelContainer.new()
	_panel_resumen.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_panel_resumen.offset_left = 40.0
	_panel_resumen.offset_top = -256.0
	_panel_resumen.offset_right = 602.0
	_panel_resumen.offset_bottom = 278.0
	_panel_resumen.pivot_offset = Vector2(281.0, 267.0)
	_panel_resumen.visible = false
	_panel_resumen.modulate.a = 0.0

	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.996, 0.966, 0.922, 0.96)
	est.border_color = Color(0.86, 0.66, 0.26, 0.98)
	est.set_border_width_all(3)
	est.set_corner_radius_all(20)
	est.corner_detail = 18
	est.anti_aliasing = true
	est.shadow_color = Color(0.06, 0.02, 0.12, 0.56)
	est.shadow_size = 22
	_panel_resumen.add_theme_stylebox_override("panel", est)
	capa.add_child(_panel_resumen)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 26)
	margen.add_theme_constant_override("margin_right", 26)
	margen.add_theme_constant_override("margin_top", 20)
	margen.add_theme_constant_override("margin_bottom", 20)
	_panel_resumen.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margen.add_child(vbox)

	var resumen_global: Dictionary = EstadoPartida.obtener_resumen_global()
	var completados: int = int(resumen_global.get("completados", 0))
	var puntos_totales: int = int(resumen_global.get("puntuacion_total", 0))
	var suma_int: int = 0
	var niveles_data: Array[Dictionary] = []
	for n in range(1, 6):
		var d: Dictionary = EstadoPartida.obtener_progreso_nivel(n)
		niveles_data.append(d)
		if bool(d.get("completado", false)):
			suma_int += int(d.get("integridad", 0))

	var promedio: int = int(round(float(suma_int) / float(completados))) if completados > 0 else 100
	var rango_global: String = EstadoPartida.calcular_rango(promedio)
	var estrellas_global: int = EstadoPartida.calcular_estrellas(promedio)
	var veredicto_global: String = _obtener_veredicto_campana(rango_global, completados)

	var fila_eye := HBoxContainer.new()
	fila_eye.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_eye.add_theme_constant_override("separation", 8)
	vbox.add_child(fila_eye)

	fila_eye.add_child(IconoVectorial.crear("rombo", 11.0, Color(0.76, 0.50, 0.14, 1.0)))
	var l_eyebrow := Label.new()
	l_eyebrow.text = "OBRA MAESTRA DE LA GALA · EXHIBICIÓN 3D"
	_aplicar_fuente(l_eyebrow, 12, "bold", Color(0.72, 0.46, 0.12, 1.0), false)
	fila_eye.add_child(l_eyebrow)
	fila_eye.add_child(IconoVectorial.crear("rombo", 11.0, Color(0.76, 0.50, 0.14, 1.0)))

	var l_tit := Label.new()
	l_tit.text = "SHIFT Dress · Gran Final"
	l_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_tit, 29, "serif", COLOR_CIRUELA, false)
	vbox.add_child(l_tit)

	# Banner de Rango Global + 3 estrellas vectoriales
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
	hb_r.add_theme_constant_override("separation", 12)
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
		l_rango.text = "Escaparate 3D · Vista de Gala"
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
			23.0,
			COLOR_ORO if enc else Color(0.56, 0.44, 0.62, 0.65)
		))

	# Desglose de los 4 niveles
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

	for i in range(5):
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
	l_tot_k.text = "Puntuación acumulada (%d/5 niveles)" % completados
	l_tot_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aplicar_fuente(l_tot_k, 14, "bold", COLOR_CIRUELA, false)
	fila_tot.add_child(l_tot_k)

	var l_tot_v := Label.new()
	l_tot_v.text = "%d pts" % puntos_totales
	_aplicar_fuente(l_tot_v, 16, "serif", Color(0.46, 0.18, 0.42, 1.0), false)
	fila_tot.add_child(l_tot_v)
	lista_box.add_child(fila_tot)

	# Secretos descubiertos (Espejo N1 + Geoda N3 + Camerino N5)
	var secretos_nombres: Array[String] = []
	if bool(niveles_data[0].get("secreto", false)):
		secretos_nombres.append("Espejo Boutique (N1)")
	if bool(niveles_data[2].get("secreto", false)):
		secretos_nombres.append("Geoda Púrpura Eterna (N3)")
	if bool(niveles_data[4].get("secreto", false)):
		secretos_nombres.append("Camerino Estrella (N5)")

	var fila_sec := HBoxContainer.new()
	fila_sec.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_sec.add_theme_constant_override("separation", 8)
	vbox.add_child(fila_sec)
	fila_sec.add_child(IconoVectorial.crear(
		"estrella" if secretos_nombres.size() > 0 else "estrella_vacia",
		17.0,
		Color(0.76, 0.52, 0.12, 1.0)
	))
	var l_sec := Label.new()
	if secretos_nombres.size() > 0:
		l_sec.text = "Secretos (%d/3): %s" % [secretos_nombres.size(), "  ·  ".join(secretos_nombres)]
	else:
		l_sec.text = "Secretos (0/3): busca el Espejo N1, la Geoda N3 y el Tocador N5"
	_aplicar_fuente(l_sec, 13, "bold", Color(0.58, 0.36, 0.10, 1.0), false)
	fila_sec.add_child(l_sec)

	var l_cred := Label.new()
	l_cred.text = "Gracias por jugar a SHIFT Dress · ETSI Sistemas Informáticos (UPM)"
	l_cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_cred, 12, "reg", Color(0.48, 0.34, 0.44, 0.90), false)
	vbox.add_child(l_cred)

	# Botones principales
	var fila_btns := HBoxContainer.new()
	fila_btns.add_theme_constant_override("separation", 12)
	fila_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(fila_btns)

	var btn_rejugar := _crear_boton_couture("Jugar de nuevo", true, "reiniciar", 224.0)
	btn_rejugar.pressed.connect(_on_volver_a_jugar)
	fila_btns.add_child(btn_rejugar)

	var btn_menu := _crear_boton_couture("Menú Principal", false, "casa", 210.0)
	btn_menu.pressed.connect(_on_ir_menu)
	fila_btns.add_child(btn_menu)


func _crear_boton_toolbar(texto: String, icono: String, ancho: float) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(ancho, 34.0)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for est_nom in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.30, 0.14, 0.38, 0.94) if est_nom == "hover" else Color(0.14, 0.06, 0.20, 0.88)
		st.border_color = COLOR_ORO if est_nom == "hover" else Color(0.95, 0.78, 0.42, 0.65)
		st.set_border_width_all(1)
		st.set_corner_radius_all(10)
		btn.add_theme_stylebox_override(est_nom, st)

	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	hb.add_child(IconoVectorial.crear(icono, 14.0, COLOR_ORO))
	var lbl := Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aplicar_fuente(lbl, 12, "bold", COLOR_CREMA, false)
	hb.add_child(lbl)
	return btn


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


func _extraer_label_boton(btn: Button) -> Label:
	for h in btn.get_children():
		if h is HBoxContainer:
			for c in h.get_children():
				if c is Label:
					return c as Label
	return null


func _extraer_icono_boton(btn: Button) -> IconoVectorial:
	for h in btn.get_children():
		if h is HBoxContainer:
			for c in h.get_children():
				if c is IconoVectorial:
					return c as IconoVectorial
	return null


func _refrescar_boton_musica() -> void:
	var sil: bool = GestorMusica.esta_silenciada()
	if _lbl_btn_musica != null:
		_lbl_btn_musica.text = "Sin sonido" if sil else "Música [M]"
	if _ic_btn_musica != null:
		_ic_btn_musica.tipo = "nota_off" if sil else "nota"
		_ic_btn_musica.queue_redraw()


func _actualizar_badge_plano(texto: String) -> void:
	if _lbl_plano_badge != null:
		_lbl_plano_badge.text = texto


func _mostrar_subtitulo(texto: String) -> void:
	if _label_subtitulo == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(_label_subtitulo, "modulate:a", 0.0, 0.16)
	tw.tween_callback(func() -> void: _label_subtitulo.text = texto)
	tw.tween_property(_label_subtitulo, "modulate:a", 1.0, 0.30)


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


func _cambiar_escena(ruta: String) -> void:
	_transicion_en_curso = true
	GestorSFX.detener_todos()
	var tw: Tween = create_tween()
	tw.tween_property(_telon, "color:a", 1.0, 0.45)
	await tw.finished
	if is_inside_tree() and ResourceLoader.exists(ruta):
		get_tree().change_scene_to_file(ruta)


func _aplicar_fuente(lbl: Label, tam: int, estilo: String, col: Color, sombra: bool = true) -> void:
	match estilo:
		"serif":
			lbl.add_theme_font_override("font", _fuente_serif_bold)
		"italic":
			lbl.add_theme_font_override("font", _fuente_serif_italic)
		"bold":
			lbl.add_theme_font_override("font", _fuente_bold)
		_:
			lbl.add_theme_font_override("font", _fuente_reg)
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", col)
	if sombra:
		lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.01, 0.06, 0.92))
		lbl.add_theme_constant_override("shadow_offset_y", 2)


func _obtener_veredicto_campana(rango: String, completados: int) -> String:
	if completados <= 0:
		return "Obra maestra esculpida para la Gran Gala SHIFT"
	match rango:
		"S":
			return "Leyenda absoluta de la Alta Costura SHIFT"
		"A":
			return "Elegancia impecable de pasarela internacional"
		"B":
			return "Triunfo con cicatrices heroicas de aventura"
		_:
			return "Superviviente indomable hasta la Gran Gala"


func _obtener_color_rango(rango: String) -> Color:
	match rango:
		"S":
			return Color(0.76, 0.50, 0.08, 1.0)
		"A":
			return Color(0.18, 0.56, 0.34, 1.0)
		"B":
			return Color(0.74, 0.44, 0.10, 1.0)
		_:
			return Color(0.68, 0.22, 0.24, 1.0)


func _crear_textura_ruido_normal(tam: int, frecuencia: float, fuerza: float) -> NoiseTexture2D:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = frecuencia
	ruido.fractal_octaves = 3
	var nt := NoiseTexture2D.new()
	nt.width = tam
	nt.height = tam
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = fuerza
	nt.noise = ruido
	return nt
