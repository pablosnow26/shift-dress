extends Node2D

## Cinemática profesional de transición: Zona 1 (Taller de la Modista) -> Zona 2 (Cavernas de Tintes).
## Diorama vertical 16-bit en 3 paneles ilustrados + jaula pixel-art con reja animada,
## actuación expresiva del vestido, cámara cinematográfica, iluminación dinámica y audio sincronizado.

@export_file("*.tscn") var escena_destino: String = "res://scenes/levels/nivel_3.tscn"

const TEX_TRASTIENDA: Texture2D = preload("res://assets/textures/cinematica_ascensor/trastienda_taller_ascensor.png")
const TEX_POZO_MINA: Texture2D = preload("res://assets/textures/cinematica_ascensor/pozo_mina_cristales.png")
const TEX_LLEGADA_CAVERNA: Texture2D = preload("res://assets/textures/cinematica_ascensor/estacion_caverna_llegada.png")
const TEX_JAULA_MINA: Texture2D = preload("res://assets/textures/cinematica_ascensor/jaula_ascensor_mina.png")
const TEX_SHEET_VESTIDO: Texture2D = preload("res://assets/textures/jugador/animaciones/vestido_sheet_100.png")
const SHADER_VESTIDO: Shader = preload("res://assets/shaders/contorno_vestido.gdshader")

const X_POZO: float = 640.0
const Y_SUELO_TRASTIENDA: float = 520.0
const Y_JAULA_ARRIBA: float = 418.0
const Y_JAULA_ABAJO: float = 1940.0
const Y_CAM_ARRIBA: float = 360.0
const Y_CAM_ABAJO: float = 1800.0

var _camara: Camera2D = null
var _jaula: Node2D = null
var _sprite_jaula: Sprite2D = null
var _reja_frontal: Node2D = null
var _cable_nodo: Node2D = null
var _luz_farol_jaula: Sprite2D = null
var _vestido_cine: AnimatedSprite2D = null
var _burbuja_emocion: PanelContainer = null
var _label_emocion: Label = null
var _particulas_pozo: GPUParticles2D = null
var _particulas_aterrizaje: GPUParticles2D = null
var _luces_pulsantes: Array[Dictionary] = []

var _label_subtitulo: Label = null
var _label_profundidad: Label = null
var _estilo_profundidad: StyleBoxFlat = null
var _titulo_zona_box: VBoxContainer = null
var _telon: ColorRect = null

var _tiempo: float = 0.0
var _intensidad_temblor: float = 0.0
var _balanceo_jaula: float = 0.0
var _cam_base: Vector2 = Vector2(640.0, Y_CAM_ARRIBA)
var _apertura_reja: float = 0.12 # 0.12 = abierta recogida a un lado, 1.0 = cerrada
var _saltando: bool = false
var _transicion_en_curso: bool = false


func _ready() -> void:
	get_tree().paused = false
	GestorMusica.reproducir("cine_ascensor", -11.0, 1.15)
	_construir_diorama_vertical()
	_construir_jaula_y_vestido()
	_construir_particulas()
	_construir_ui_cinematografica()
	call_deferred("_reproducir_secuencia")


func _unhandled_input(event: InputEvent) -> void:
	if _transicion_en_curso:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"interactuar"):
		_saltar_a_nivel_3()


func _process(delta: float) -> void:
	_tiempo += delta

	# Oscilación orgánica de la jaula al descender
	if _jaula != null:
		var ang_sway: float = sin(_tiempo * 4.2) * _balanceo_jaula
		_jaula.rotation = ang_sway

	# Parpadeo suave de faroles y pulso mágico de cristales amatista
	for item in _luces_pulsantes:
		var sp: Sprite2D = item["nodo"] as Sprite2D
		if sp == null or not is_instance_valid(sp):
			continue
		var base_a: float = float(item["alpha"])
		var freq: float = float(item["freq"])
		var fase: float = float(item["fase"])
		var amp: float = float(item["amp"])
		sp.modulate.a = clampf(base_a + sin(_tiempo * freq + fase) * amp, 0.08, 1.0)

	if _cable_nodo != null:
		_cable_nodo.queue_redraw()
	if _reja_frontal != null:
		_reja_frontal.queue_redraw()

	# Cámara con micro-temblor mecánico durante arranque, descenso y aterrizaje
	if _camara != null:
		var shake := Vector2.ZERO
		if _intensidad_temblor > 0.01:
			shake = Vector2(
				sin(_tiempo * 51.0) * _intensidad_temblor,
				cos(_tiempo * 63.0) * _intensidad_temblor * 0.72
			)
		_camara.position = _cam_base + shake

	# Medidor de profundidad y cambio de color cálido -> amatista
	if _label_profundidad != null and _jaula != null:
		var t_prof: float = clampf((_jaula.position.y - Y_JAULA_ARRIBA) / (Y_JAULA_ABAJO - Y_JAULA_ARRIBA), 0.0, 1.0)
		var metros: int = int(round(t_prof * 80.0))
		if metros <= 0:
			_label_profundidad.text = "TRASTIENDA · 0 m"
		elif metros < 80:
			_label_profundidad.text = "DESCENDIENDO · -%d m" % metros
		else:
			_label_profundidad.text = "CAVERNAS DE TINTES · -80 m"

		if _estilo_profundidad != null:
			var col_calido := Color(0.86, 0.66, 0.36, 0.92)
			var col_amatista := Color(0.80, 0.46, 0.98, 0.95)
			_estilo_profundidad.border_color = col_calido.lerp(col_amatista, t_prof)


## ============================================================================
## DIORAMA VERTICAL EN 3 PANELES ILUSTRADOS PIXEL-ART (1280 x 2160)
## ============================================================================
func _construir_diorama_vertical() -> void:
	_camara = Camera2D.new()
	_camara.position = _cam_base
	_camara.zoom = Vector2(1.04, 1.04)
	_camara.enabled = true
	add_child(_camara)

	# Fondo negro-índigo de respaldo (evita bordes vacíos durante micro-temblor o zoom)
	var fondo_base := ColorRect.new()
	fondo_base.position = Vector2(-140.0, -140.0)
	fondo_base.size = Vector2(1560.0, 2480.0)
	fondo_base.color = Color(0.05, 0.03, 0.08, 1.0)
	fondo_base.z_index = -30
	add_child(fondo_base)

	# PANEL 1 (y = 0..720): Trastienda secreta del taller con polea y abertura del pozo
	# Ligero ajuste horizontal (-22 px) y escala (1.04x) para alinear el pozo exactamente a X = 640
	var sp_trastienda := Sprite2D.new()
	sp_trastienda.texture = TEX_TRASTIENDA
	sp_trastienda.centered = false
	sp_trastienda.position = Vector2(-24.0, 0.0)
	sp_trastienda.scale = Vector2(1.04, 1.01)
	sp_trastienda.z_index = -10
	add_child(sp_trastienda)

	# PANEL 2 (y = 720..1440): Pozo minero con faroles arriba y vetas amatista brillando abajo
	var sp_pozo := Sprite2D.new()
	sp_pozo.texture = TEX_POZO_MINA
	sp_pozo.centered = false
	sp_pozo.position = Vector2(0.0, 720.0)
	sp_pozo.z_index = -10
	add_child(sp_pozo)

	# PANEL 3 (y = 1440..2160): Estación subterránea de las Cavernas de Tintes
	var sp_caverna := Sprite2D.new()
	sp_caverna.texture = TEX_LLEGADA_CAVERNA
	sp_caverna.centered = false
	sp_caverna.position = Vector2(0.0, 1440.0)
	sp_caverna.z_index = -10
	add_child(sp_caverna)

	# Suavizadores de costura entre paneles (bandas de sombra rocosa sutiles en y=720 y y=1440)
	_crear_banda_transicion(720.0, Color(0.07, 0.04, 0.08, 0.88), 110.0)
	_crear_banda_transicion(1440.0, Color(0.09, 0.04, 0.14, 0.85), 110.0)

	# Iluminación atmosférica dinámica sobre faroles y vetas de cristal
	# Trastienda: haz de puerta soleada + lámparas cálidas
	_anadir_luz_dinamica(Vector2(105.0, 440.0), Color(1.0, 0.90, 0.62, 1.0), 340.0, 0.30, 1.6, 0.04)
	_anadir_luz_dinamica(Vector2(246.0, 265.0), Color(1.0, 0.82, 0.42, 1.0), 210.0, 0.34, 5.2, 0.06)
	_anadir_luz_dinamica(Vector2(980.0, 295.0), Color(1.0, 0.78, 0.38, 1.0), 200.0, 0.32, 4.7, 0.06)
	# Pozo: faroles superiores cálidos + vetas amatista inferiores
	_anadir_luz_dinamica(Vector2(280.0, 905.0), Color(1.0, 0.76, 0.34, 1.0), 230.0, 0.34, 6.0, 0.07)
	_anadir_luz_dinamica(Vector2(1000.0, 905.0), Color(1.0, 0.76, 0.34, 1.0), 230.0, 0.34, 5.5, 0.07)
	_anadir_luz_dinamica(Vector2(185.0, 1295.0), Color(0.84, 0.38, 1.0, 1.0), 310.0, 0.38, 2.8, 0.10)
	_anadir_luz_dinamica(Vector2(1110.0, 1295.0), Color(0.84, 0.38, 1.0, 1.0), 310.0, 0.38, 3.1, 0.10)
	# Caverna de llegada: cristales amatista + resplandor del túnel derecho
	_anadir_luz_dinamica(Vector2(150.0, 1740.0), Color(0.82, 0.40, 1.0, 1.0), 270.0, 0.34, 2.5, 0.08)
	_anadir_luz_dinamica(Vector2(1115.0, 1955.0), Color(0.84, 0.44, 1.0, 1.0), 420.0, 0.42, 2.2, 0.10)
	_anadir_luz_dinamica(Vector2(110.0, 1895.0), Color(1.0, 0.78, 0.38, 1.0), 220.0, 0.30, 5.8, 0.06)

	# Cable de acero dinámico desde la polea superior hasta la argolla de la jaula
	_cable_nodo = Node2D.new()
	_cable_nodo.z_index = 1
	_cable_nodo.draw.connect(_dibujar_cable)
	add_child(_cable_nodo)


func _crear_banda_transicion(y_centro: float, color_centro: Color, altura: float) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([
		Color(color_centro.r, color_centro.g, color_centro.b, 0.0),
		color_centro,
		Color(color_centro.r, color_centro.g, color_centro.b, 0.0)
	])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 32
	gt.height = 128
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)

	var sp := Sprite2D.new()
	sp.texture = gt
	sp.position = Vector2(640.0, y_centro)
	sp.scale = Vector2(1320.0 / 32.0, altura / 128.0)
	sp.z_index = -5
	add_child(sp)


func _dibujar_cable() -> void:
	if _jaula == null:
		return
	var y_polea: float = 126.0
	var y_argolla: float = _jaula.position.y - 122.0
	if y_argolla <= y_polea:
		return
	# Doble cable de acero con brillo metálico
	for dx in [-4.0, 4.0]:
		_cable_nodo.draw_line(Vector2(X_POZO + dx, y_polea), Vector2(X_POZO + dx, y_argolla), Color(0.18, 0.16, 0.22, 0.95), 4.0)
		_cable_nodo.draw_line(Vector2(X_POZO + dx - 1.0, y_polea), Vector2(X_POZO + dx - 1.0, y_argolla), Color(0.62, 0.58, 0.66, 0.72), 1.4)


## ============================================================================
## JAULA PIXEL-ART + VESTIDO ANIMADO EXPRESIVO + REJA METÁLICA FRONTAL
## ============================================================================
func _construir_jaula_y_vestido() -> void:
	_jaula = Node2D.new()
	_jaula.position = Vector2(X_POZO, Y_JAULA_ARRIBA)
	_jaula.z_index = 3
	add_child(_jaula)

	# Sprite pixel-art de la jaula del montacargas
	_sprite_jaula = Sprite2D.new()
	_sprite_jaula.texture = TEX_JAULA_MINA
	_sprite_jaula.scale = Vector2(0.84, 0.84)
	_sprite_jaula.z_index = 0
	_jaula.add_child(_sprite_jaula)

	# Halo cálido del farol interior de la jaula
	_luz_farol_jaula = _anadir_luz_dinamica(Vector2(0.0, -28.0), Color(1.0, 0.84, 0.44, 1.0), 270.0, 0.38, 6.5, 0.06, _jaula)
	_luz_farol_jaula.z_index = 1

	# Vestido animado real (AnimatedSprite2D con vestido_sheet_100.png + shader de brillo)
	_vestido_cine = AnimatedSprite2D.new()
	_vestido_cine.sprite_frames = _crear_sprite_frames_vestido()
	_vestido_cine.scale = Vector2(0.44, 0.44)
	_vestido_cine.position = Vector2(88.0, Y_SUELO_TRASTIENDA - 46.0)
	_vestido_cine.z_index = 5

	var mat_vestido := ShaderMaterial.new()
	mat_vestido.shader = SHADER_VESTIDO
	mat_vestido.set_shader_parameter("color_outline", Color(1.0, 0.97, 0.85, 0.96))
	mat_vestido.set_shader_parameter("grosor_outline", 5.0)
	mat_vestido.set_shader_parameter("brillo_vestido", 1.16)
	mat_vestido.set_shader_parameter("saturacion_vestido", 1.18)
	mat_vestido.set_shader_parameter("intensidad_destello", 0.25)
	_vestido_cine.material = mat_vestido
	_vestido_cine.play("idle")
	add_child(_vestido_cine)

	# Sombra suave bajo el vestido
	var sombra := Sprite2D.new()
	sombra.texture = _crear_textura_radial(48, Color(0.08, 0.04, 0.10, 0.48))
	sombra.position = Vector2(0.0, 108.0)
	sombra.scale = Vector2(2.4, 0.85)
	sombra.z_index = -1
	_vestido_cine.add_child(sombra)

	# Bocadillo expresivo (?, !) sobre el vestido para dar vida a la actuación
	_burbuja_emocion = PanelContainer.new()
	_burbuja_emocion.position = Vector2(-22.0, -198.0)
	_burbuja_emocion.custom_minimum_size = Vector2(44.0, 44.0)
	_burbuja_emocion.pivot_offset = Vector2(22.0, 22.0)
	_burbuja_emocion.visible = false
	_burbuja_emocion.z_index = 12
	var est_em := StyleBoxFlat.new()
	est_em.bg_color = Color(1.0, 0.97, 0.92, 0.97)
	est_em.border_color = Color(0.62, 0.34, 0.56, 1.0)
	est_em.set_border_width_all(3)
	est_em.set_corner_radius_all(20)
	est_em.shadow_color = Color(0.12, 0.04, 0.14, 0.35)
	est_em.shadow_size = 6
	_burbuja_emocion.add_theme_stylebox_override("panel", est_em)
	_vestido_cine.add_child(_burbuja_emocion)

	_label_emocion = Label.new()
	_label_emocion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_emocion.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(_label_emocion, 26, true, Color(0.46, 0.18, 0.36, 1.0))
	_burbuja_emocion.add_child(_label_emocion)

	# Reja extensible frontal de hierro forjado (delante del vestido dentro de la jaula)
	_reja_frontal = Node2D.new()
	_reja_frontal.z_index = 7
	_reja_frontal.draw.connect(_dibujar_reja_frontal)
	_jaula.add_child(_reja_frontal)


func _dibujar_reja_frontal() -> void:
	var ancho_max: float = 152.0
	var ancho_actual: float = ancho_max * clampf(_apertura_reja, 0.08, 1.0)
	var x_ini: float = -76.0
	var x_fin: float = x_ini + ancho_actual
	var y_sup: float = -54.0
	var y_inf: float = 104.0
	var pasos: int = 5

	var col_sombra := Color(0.10, 0.09, 0.14, 0.90)
	var col_hierro := Color(0.24, 0.22, 0.28, 0.94)
	var col_brillo := Color(0.56, 0.52, 0.60, 0.62)

	for i in range(pasos + 1):
		var x: float = lerpf(x_ini, x_fin, float(i) / float(pasos))
		_reja_frontal.draw_line(Vector2(x + 2.0, y_sup), Vector2(x + 2.0, y_inf), col_sombra, 3.6)
		_reja_frontal.draw_line(Vector2(x, y_sup), Vector2(x, y_inf), col_hierro, 3.2)
		_reja_frontal.draw_line(Vector2(x - 1.0, y_sup), Vector2(x - 1.0, y_inf), col_brillo, 1.0)
		if i < pasos:
			var x_sig: float = lerpf(x_ini, x_fin, float(i + 1) / float(pasos))
			for y_fila in [-44.0, -4.0, 36.0, 68.0]:
				var h_rombo: float = minf(36.0, y_inf - y_fila)
				_reja_frontal.draw_line(Vector2(x, y_fila), Vector2(x_sig, y_fila + h_rombo), col_hierro, 2.1)
				_reja_frontal.draw_line(Vector2(x_sig, y_fila), Vector2(x, y_fila + h_rombo), col_hierro, 2.1)

	# Carriles horizontales superior e inferior de la reja
	_reja_frontal.draw_line(Vector2(x_ini, y_sup), Vector2(x_fin, y_sup), col_hierro, 4.5)
	_reja_frontal.draw_line(Vector2(x_ini, y_inf), Vector2(x_fin, y_inf), col_hierro, 4.5)


func _crear_sprite_frames_vestido() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var anims: Array[Dictionary] = [
		{"nombre": "idle", "fila": 0, "fps": 5.0},
		{"nombre": "mover", "fila": 1, "fps": 9.0},
		{"nombre": "rotar", "fila": 2, "fps": 10.5}
	]
	for a in anims:
		var nom: String = String(a["nombre"])
		var fila: int = int(a["fila"])
		sf.add_animation(nom)
		sf.set_animation_speed(nom, float(a["fps"]))
		sf.set_animation_loop(nom, true)
		for col in range(4):
			var atlas := AtlasTexture.new()
			atlas.atlas = TEX_SHEET_VESTIDO
			atlas.region = Rect2(col * 192, fila * 288, 192, 288)
			sf.add_frame(nom, atlas)
	return sf


func _mostrar_emocion(simbolo: String, color_texto: Color, duracion: float = 0.75) -> void:
	if _burbuja_emocion == null or _label_emocion == null:
		return
	_label_emocion.text = simbolo
	_label_emocion.add_theme_color_override("font_color", color_texto)
	_burbuja_emocion.visible = true
	_burbuja_emocion.scale = Vector2(0.2, 0.2)
	_burbuja_emocion.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_burbuja_emocion, "scale", Vector2.ONE, 0.20)
	tw.tween_interval(duracion)
	tw.tween_property(_burbuja_emocion, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_burbuja_emocion):
			_burbuja_emocion.visible = false
	)


## ============================================================================
## PARTÍCULAS ATMOSFÉRICAS (PARALLAX DEL POZO + NUBE DE ATERRIZAJE)
## ============================================================================
func _construir_particulas() -> void:
	var tex_punto := _crear_textura_radial(14, Color.WHITE)

	# Motas de polvo y destellos de cristal amatista subiendo rápido durante el descenso
	_particulas_pozo = GPUParticles2D.new()
	_particulas_pozo.emitting = false
	_particulas_pozo.amount = 46
	_particulas_pozo.lifetime = 1.35
	_particulas_pozo.texture = tex_punto
	_particulas_pozo.z_index = 9
	var mat_pozo := ParticleProcessMaterial.new()
	mat_pozo.particle_flag_disable_z = true
	mat_pozo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat_pozo.emission_box_extents = Vector3(540.0, 260.0, 0.0)
	mat_pozo.direction = Vector3(0.0, -1.0, 0.0)
	mat_pozo.spread = 10.0
	mat_pozo.initial_velocity_min = 175.0
	mat_pozo.initial_velocity_max = 360.0
	mat_pozo.gravity = Vector3.ZERO
	mat_pozo.scale_min = 0.22
	mat_pozo.scale_max = 0.62
	var grad_p := Gradient.new()
	grad_p.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad_p.colors = PackedColorArray([
		Color(1.0, 0.92, 0.78, 0.0),
		Color(0.88, 0.56, 1.0, 0.72),
		Color(0.95, 0.85, 1.0, 0.0)
	])
	var gt_p := GradientTexture1D.new()
	gt_p.gradient = grad_p
	mat_pozo.color_ramp = gt_p
	_particulas_pozo.process_material = mat_pozo
	_jaula.add_child(_particulas_pozo)

	# Polvareda al aterrizar en la plataforma de la caverna
	_particulas_aterrizaje = GPUParticles2D.new()
	_particulas_aterrizaje.position = Vector2(0.0, 126.0)
	_particulas_aterrizaje.emitting = false
	_particulas_aterrizaje.one_shot = true
	_particulas_aterrizaje.explosiveness = 0.92
	_particulas_aterrizaje.amount = 30
	_particulas_aterrizaje.lifetime = 0.85
	_particulas_aterrizaje.texture = tex_punto
	_particulas_aterrizaje.z_index = 9
	var mat_at := ParticleProcessMaterial.new()
	mat_at.particle_flag_disable_z = true
	mat_at.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat_at.emission_box_extents = Vector3(110.0, 8.0, 0.0)
	mat_at.direction = Vector3(0.0, -1.0, 0.0)
	mat_at.spread = 80.0
	mat_at.initial_velocity_min = 55.0
	mat_at.initial_velocity_max = 155.0
	mat_at.gravity = Vector3(0.0, 110.0, 0.0)
	mat_at.scale_min = 0.40
	mat_at.scale_max = 0.95
	var grad_at := Gradient.new()
	grad_at.colors = PackedColorArray([Color(0.88, 0.74, 0.90, 0.80), Color(0.56, 0.36, 0.68, 0.0)])
	var gt_at := GradientTexture1D.new()
	gt_at.gradient = grad_at
	mat_at.color_ramp = gt_at
	_particulas_aterrizaje.process_material = mat_at
	_jaula.add_child(_particulas_aterrizaje)


## ============================================================================
## INTERFAZ CINEMATOGRÁFICA (VIÑETA + BANDAS DEGRADADAS + SUBTÍTULOS + TÍTULO)
## ============================================================================
func _construir_ui_cinematografica() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)

	# Viñeta perimetral suave para aspecto cinematográfico
	var vig_grad := Gradient.new()
	vig_grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	vig_grad.colors = PackedColorArray([
		Color(0.05, 0.02, 0.08, 0.0),
		Color(0.05, 0.02, 0.08, 0.06),
		Color(0.04, 0.02, 0.07, 0.62)
	])
	var vig_tex := GradientTexture2D.new()
	vig_tex.gradient = vig_grad
	vig_tex.width = 256
	vig_tex.height = 144
	vig_tex.fill = GradientTexture2D.FILL_RADIAL
	vig_tex.fill_from = Vector2(0.5, 0.5)
	vig_tex.fill_to = Vector2(0.5, 0.0)
	var vig_rect := TextureRect.new()
	vig_rect.texture = vig_tex
	vig_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig_rect.stretch_mode = TextureRect.STRETCH_SCALE
	vig_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(vig_rect)

	# Bandas cinematográficas elegantes (más finas y estilizadas)
	var barra_sup := ColorRect.new()
	barra_sup.color = Color(0.06, 0.03, 0.09, 0.94)
	barra_sup.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra_sup.offset_bottom = 54.0
	capa.add_child(barra_sup)

	var barra_inf := ColorRect.new()
	barra_inf.color = Color(0.06, 0.03, 0.09, 0.94)
	barra_inf.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra_inf.offset_top = -66.0
	capa.add_child(barra_inf)

	# Medidor de profundidad estilizado arriba a la derecha
	var panel_prof := PanelContainer.new()
	panel_prof.position = Vector2(968.0, 9.0)
	panel_prof.custom_minimum_size = Vector2(292.0, 36.0)
	_estilo_profundidad = StyleBoxFlat.new()
	_estilo_profundidad.bg_color = Color(0.14, 0.08, 0.19, 0.92)
	_estilo_profundidad.border_color = Color(0.86, 0.66, 0.36, 0.92)
	_estilo_profundidad.set_border_width_all(2)
	_estilo_profundidad.set_corner_radius_all(10)
	panel_prof.add_theme_stylebox_override("panel", _estilo_profundidad)
	capa.add_child(panel_prof)

	_label_profundidad = Label.new()
	_label_profundidad.text = "TRASTIENDA · 0 m"
	_label_profundidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_profundidad.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aplicar_fuente(_label_profundidad, 13, true, Color(0.98, 0.92, 0.88, 1.0))
	panel_prof.add_child(_label_profundidad)

	# Subtítulo narrativo centrado en la banda inferior
	_label_subtitulo = Label.new()
	_label_subtitulo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_label_subtitulo.offset_top = -60.0
	_label_subtitulo.offset_bottom = -12.0
	_label_subtitulo.offset_left = 140.0
	_label_subtitulo.offset_right = -210.0
	_label_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_subtitulo.modulate.a = 0.0
	_aplicar_fuente(_label_subtitulo, 19, true, Color(1.0, 0.96, 0.90, 1.0))
	capa.add_child(_label_subtitulo)

	# Indicador discreto de saltar
	var lbl_saltar := Label.new()
	lbl_saltar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lbl_saltar.offset_left = -210.0
	lbl_saltar.offset_top = -43.0
	lbl_saltar.offset_right = -20.0
	lbl_saltar.offset_bottom = -17.0
	lbl_saltar.text = "[Espacio] Saltar >>"
	lbl_saltar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aplicar_fuente(lbl_saltar, 13, false, Color(0.76, 0.68, 0.86, 0.82))
	capa.add_child(lbl_saltar)

	# Cartel central elegante de Zona 2 (aparece al aterrizar en las Cavernas)
	_titulo_zona_box = VBoxContainer.new()
	_titulo_zona_box.set_anchors_preset(Control.PRESET_CENTER)
	_titulo_zona_box.offset_left = -380.0
	_titulo_zona_box.offset_top = -98.0
	_titulo_zona_box.offset_right = 380.0
	_titulo_zona_box.offset_bottom = 86.0
	_titulo_zona_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_titulo_zona_box.modulate.a = 0.0
	capa.add_child(_titulo_zona_box)

	var l_zona := Label.new()
	l_zona.text = "— ZONA 2 —"
	l_zona.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_zona, 17, true, Color(0.88, 0.64, 1.0, 1.0))
	l_zona.add_theme_color_override("font_outline_color", Color(0.14, 0.04, 0.22, 0.95))
	l_zona.add_theme_constant_override("outline_size", 5)
	_titulo_zona_box.add_child(l_zona)

	var l_nombre := Label.new()
	l_nombre.text = "LAS CAVERNAS DE TINTES"
	l_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_nombre, 42, true, Color(1.0, 0.96, 0.92, 1.0))
	l_nombre.add_theme_color_override("font_outline_color", Color(0.18, 0.05, 0.30, 0.98))
	l_nombre.add_theme_constant_override("outline_size", 9)
	_titulo_zona_box.add_child(l_nombre)

	var l_sub := Label.new()
	l_sub.text = "Nivel 3 · Galería de los Pinchos"
	l_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aplicar_fuente(l_sub, 19, true, Color(0.98, 0.84, 0.64, 1.0))
	l_sub.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.20, 0.95))
	l_sub.add_theme_constant_override("outline_size", 5)
	_titulo_zona_box.add_child(l_sub)

	# Telón para fade-in / fade-out
	_telon = ColorRect.new()
	_telon.color = Color(0.06, 0.03, 0.09, 1.0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_telon)


## ============================================================================
## DIRECCIÓN Y COREOGRAFÍA DE LA CINEMÁTICA (~10.5 SEGUNDOS)
## ============================================================================
func _reproducir_secuencia() -> void:
	# Apertura suave del telón
	var tw_in: Tween = create_tween()
	tw_in.tween_property(_telon, "color:a", 0.0, 0.55)

	# ACTO 1: El vestido entra por la puerta soleada y descubre el montacargas
	_mostrar_subtitulo("Tras la trastienda del taller se esconde un pasadizo secreto...")
	_vestido_cine.play("rotar")

	var tw_waddle: Tween = create_tween()
	tw_waddle.set_trans(Tween.TRANS_SINE)
	tw_waddle.set_ease(Tween.EASE_IN_OUT)
	tw_waddle.tween_property(_vestido_cine, "rotation", 0.15, 0.26)
	tw_waddle.tween_property(_vestido_cine, "rotation", -0.15, 0.28)
	tw_waddle.tween_property(_vestido_cine, "rotation", 0.13, 0.28)
	tw_waddle.tween_property(_vestido_cine, "rotation", -0.12, 0.28)
	tw_waddle.tween_property(_vestido_cine, "rotation", 0.0, 0.22)

	var tw_camina: Tween = create_tween()
	tw_camina.set_trans(Tween.TRANS_SINE)
	tw_camina.set_ease(Tween.EASE_IN_OUT)
	tw_camina.tween_property(_vestido_cine, "position:x", 455.0, 1.35)
	await tw_camina.finished
	if _saltando or not is_inside_tree():
		return

	# Pausa curiosa frente al pozo ("?") antes de saltar dentro de la jaula
	_vestido_cine.play("idle")
	_mostrar_emocion("?", Color(0.42, 0.22, 0.58, 1.0), 0.55)
	await get_tree().create_timer(0.55).timeout
	if _saltando or not is_inside_tree():
		return

	# Saltito parabólico alegre entrando a la jaula
	_vestido_cine.play("mover")
	var y_suelo_v: float = _vestido_cine.position.y
	var tw_salto_x: Tween = create_tween()
	tw_salto_x.set_trans(Tween.TRANS_SINE)
	tw_salto_x.set_ease(Tween.EASE_IN_OUT)
	tw_salto_x.tween_property(_vestido_cine, "position:x", X_POZO, 0.56)

	var tw_salto_y: Tween = create_tween()
	tw_salto_y.tween_property(_vestido_cine, "position:y", y_suelo_v - 36.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_salto_y.tween_property(_vestido_cine, "position:y", Y_JAULA_ARRIBA + 44.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw_salto_y.finished
	if _saltando or not is_inside_tree():
		return

	# Anclamos el vestido dentro de la jaula (detrás de la reja frontal z=7)
	_vestido_cine.reparent(_jaula, true)
	_vestido_cine.z_index = 4
	_vestido_cine.position = Vector2(0.0, 44.0)
	_vestido_cine.rotation = 0.0
	_vestido_cine.play("idle")

	# ACTO 2: Zoom cinematográfico + cierre seco de la reja + susto simpático ("!")
	_mostrar_subtitulo("El montacargas minero de la modista se pone en marcha...")
	GestorSFX.reproducir("ascensor_reja", -2.5)

	var tw_reja: Tween = create_tween()
	tw_reja.set_parallel(true)
	tw_reja.tween_property(self, "_apertura_reja", 1.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw_reja.tween_property(_camara, "zoom", Vector2(1.14, 1.14), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_reja.finished
	if _saltando or not is_inside_tree():
		return

	# Pequeño salto de susto del vestido + sacudida de arranque
	_mostrar_emocion("!", Color(0.84, 0.20, 0.30, 1.0), 0.65)
	var tw_susto: Tween = create_tween()
	tw_susto.tween_property(_vestido_cine, "scale", Vector2(0.50, 0.38), 0.09)
	tw_susto.tween_property(_vestido_cine, "scale", Vector2(0.41, 0.48), 0.12)
	tw_susto.tween_property(_vestido_cine, "scale", Vector2(0.44, 0.44), 0.14)
	_intensidad_temblor = 5.5
	await get_tree().create_timer(0.32).timeout
	if _saltando or not is_inside_tree():
		return

	# ACTO 3: Descenso por el pozo de piedra hacia las vetas de cristales amatista
	GestorSFX.reproducir("ascensor_bajada", -2.8)
	_particulas_pozo.emitting = true
	_vestido_cine.play("mover")

	var tw_bajada: Tween = create_tween()
	tw_bajada.set_parallel(true)
	tw_bajada.set_trans(Tween.TRANS_SINE)
	tw_bajada.set_ease(Tween.EASE_IN_OUT)
	tw_bajada.tween_property(_jaula, "position:y", Y_JAULA_ABAJO, 4.45)
	tw_bajada.tween_property(self, "_cam_base:y", Y_CAM_ABAJO, 4.45)
	tw_bajada.tween_property(self, "_intensidad_temblor", 1.8, 0.50)
	tw_bajada.tween_property(self, "_balanceo_jaula", 0.016, 0.60)

	get_tree().create_timer(1.85).timeout.connect(func() -> void:
		if is_inside_tree() and not _saltando:
			_mostrar_subtitulo("Bajo el centro comercial extrae cristales amatista y tintes minerales para sus telas.")
	)

	await tw_bajada.finished
	if _saltando or not is_inside_tree():
		return

	# ACTO 4: Aterrizaje amortiguado + zoom-out panorámico revelando las Cavernas de Tintes
	_particulas_pozo.emitting = false
	_balanceo_jaula = 0.0
	_jaula.rotation = 0.0
	_particulas_aterrizaje.restart()
	_intensidad_temblor = 6.2
	GestorSFX.reproducir("ascensor_campana", -1.8)

	# Rebote sutil de la jaula al tocar la plataforma
	var tw_aterriza: Tween = create_tween()
	tw_aterriza.set_parallel(true)
	tw_aterriza.tween_property(self, "_intensidad_temblor", 0.0, 0.36)
	tw_aterriza.tween_property(_camara, "zoom", Vector2(1.0, 1.0), 0.90).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var tw_rebote_jaula: Tween = create_tween()
	tw_rebote_jaula.tween_property(_jaula, "position:y", Y_JAULA_ABAJO + 7.0, 0.08)
	tw_rebote_jaula.tween_property(_jaula, "position:y", Y_JAULA_ABAJO, 0.22).set_trans(Tween.TRANS_BOUNCE)
	await tw_rebote_jaula.finished
	if _saltando or not is_inside_tree():
		return

	# Se abre la reja metálica
	var tw_abrir: Tween = create_tween()
	tw_abrir.set_trans(Tween.TRANS_CUBIC)
	tw_abrir.set_ease(Tween.EASE_OUT)
	tw_abrir.tween_property(self, "_apertura_reja", 0.12, 0.44)
	await tw_abrir.finished
	if _saltando or not is_inside_tree():
		return

	_mostrar_subtitulo("¡Bienvenida a la Zona 2: Las Cavernas de Tintes!")

	# El vestido sale de la jaula hacia el túnel iluminado de la derecha mientras emerge el título
	_vestido_cine.reparent(self, true)
	_vestido_cine.z_index = 6
	_vestido_cine.play("rotar")

	var tw_waddle_out: Tween = create_tween()
	tw_waddle_out.set_loops(4)
	tw_waddle_out.tween_property(_vestido_cine, "rotation", 0.14, 0.22)
	tw_waddle_out.tween_property(_vestido_cine, "rotation", -0.14, 0.22)

	var tw_salida: Tween = create_tween()
	tw_salida.set_parallel(true)
	tw_salida.tween_property(_vestido_cine, "position", Vector2(1100.0, 1988.0), 2.15).set_trans(Tween.TRANS_SINE)
	tw_salida.tween_property(_vestido_cine, "scale", Vector2(0.32, 0.32), 2.15)
	tw_salida.tween_property(_vestido_cine, "modulate:a", 0.0, 0.65).set_delay(1.50)
	tw_salida.tween_property(_titulo_zona_box, "modulate:a", 1.0, 0.72)
	await tw_salida.finished
	if _saltando or not is_inside_tree():
		return

	await get_tree().create_timer(0.85).timeout
	if not _saltando and is_inside_tree():
		_saltar_a_nivel_3()


func _mostrar_subtitulo(texto: String) -> void:
	if _label_subtitulo == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(_label_subtitulo, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_label_subtitulo):
			_label_subtitulo.text = texto
	)
	tw.tween_property(_label_subtitulo, "modulate:a", 1.0, 0.25)


func _saltar_a_nivel_3() -> void:
	if _transicion_en_curso:
		return
	_saltando = true
	_transicion_en_curso = true
	GestorSFX.detener_todos()

	var tw: Tween = create_tween()
	tw.tween_property(_telon, "color:a", 1.0, 0.42)
	await tw.finished
	if not is_inside_tree():
		return

	if escena_destino != "" and ResourceLoader.exists(escena_destino):
		EstadoPartida.limpiar_muertes(escena_destino)
		get_tree().change_scene_to_file(escena_destino)


## ============================================================================
## UTILIDADES VISUALES
## ============================================================================
func _anadir_luz_dinamica(pos: Vector2, color_luz: Color, diametro: float, alpha_base: float, freq: float, amp: float, padre: Node = null) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _crear_textura_radial(96, color_luz)
	sp.position = pos
	sp.scale = Vector2(diametro / 96.0, diametro / 96.0)
	sp.modulate.a = alpha_base
	sp.z_index = -2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	var destino: Node = padre if padre != null else self
	destino.add_child(sp)
	_luces_pulsantes.append({
		"nodo": sp,
		"alpha": alpha_base,
		"freq": freq,
		"fase": randf() * TAU,
		"amp": amp
	})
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


func _aplicar_fuente(lbl: Label, tam: int, negrita: bool, color: Color) -> void:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI", "Verdana"])
	sf.font_weight = 800 if negrita else 500
	sf.oversampling = 0.0
	sf.hinting = TextServer.HINTING_LIGHT
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	lbl.add_theme_font_override("font", sf)
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", color)
