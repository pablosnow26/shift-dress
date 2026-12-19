class_name Vestido
extends CharacterBody2D

signal integridad_cambiada(nueva_integridad: int)
signal estado_fuego_cambiado(ardiendo: bool)
signal vestido_destrozado()
signal salio_del_probador()
signal entrada_nivel_completada()

@export_group("Movimiento")
## Modo zig-zag puro (recomendación del profesor): el vestido solo avanza rotando sobre
## su pivote superior (Arriba) o inferior (Abajo), sin desplazamiento recto libre.
@export var solo_rotacion_zigzag: bool = true
@export var velocidad_avance: float = 200.0
@export var velocidad_rotacion: float = 5.2
@export var iniciar_en_probador: bool = true

@export_group("Texturas estáticas (Maniquí / Fallback)")
@export var textura_100: Texture2D
@export var textura_80: Texture2D
@export var textura_60: Texture2D
@export var textura_40: Texture2D
@export var textura_20: Texture2D

@export_group("Spritesheets animados 4x3 (AnimatedSprite2D)")
@export var sheet_100: Texture2D
@export var sheet_80: Texture2D
@export var sheet_60: Texture2D
@export var sheet_40: Texture2D
@export var sheet_20: Texture2D

@export_group("Animación Procedural Complementaria")
@export var amplitud_respiracion: float = 0.032
@export var velocidad_respiracion: float = 3.2
@export var amplitud_vaiven_movimiento: float = 0.06
@export var inclinacion_giro: float = 0.13
@export var radio_tutorial_probador: float = 95.0

@onready var punto_arriba: Marker2D = $PuntoArriba
@onready var punto_abajo: Marker2D = $PuntoAbajo
@onready var indicador_arriba: Node2D = get_node_or_null("PuntoArriba/IndicadorPivoteArriba")
@onready var indicador_abajo: Node2D = get_node_or_null("PuntoAbajo/IndicadorPivoteAbajo")

@onready var visual_vestido: Node2D = get_node_or_null("VisualVestido")
@onready var sprite_anim: AnimatedSprite2D = get_node_or_null("VisualVestido/AnimatedSprite2D")
@onready var halo: Sprite2D = get_node_or_null("VisualVestido/Halo")
@onready var sombra: Sprite2D = get_node_or_null("VisualVestido/Sombra")

@onready var particulas_movimiento: GPUParticles2D = get_node_or_null("ParticulasMovimiento")
@onready var particulas_barro: GPUParticles2D = get_node_or_null("ParticulasBarro")
@onready var particulas_limpieza: GPUParticles2D = get_node_or_null("ParticulasLimpieza")

var pivote_actual: Marker2D = null
var sentido_giro: float = 1.0
var integridad: int = 100
var puede_moverse: bool = true
var en_llamas: bool = false
var velocidad_real_estimada: Vector2 = Vector2.ZERO

var _posicion_inicio: Vector2 = Vector2.ZERO
var _pos_frame_anterior: Vector2 = Vector2.ZERO
var _posicion_inicio_registrada: bool = false
var _en_probador: bool = true
var _recordatorio_pivote_timer: float = 0.0
var _cooldown_sfx_tela: float = 0.0
var _timer_quemadura: float = 0.0
var _particulas_fuego: GPUParticles2D = null
var _particulas_vapor: GPUParticles2D = null
var _halo_fuego: Sprite2D = null

var _tiempo_anim: float = 0.0
var _en_movimiento: bool = false
var _rotando: bool = false
var _en_derrota: bool = false
var _direccion_visual: float = 0.0
var _offset_sacudida: Vector2 = Vector2.ZERO
var _escala_rebote: Vector2 = Vector2.ONE
var _tween_flash: Tween = null
var _tween_rebote: Tween = null


func _ready() -> void:
	add_to_group("vestido")
	if EstadoPartida.modo_dev_movimiento_libre:
		solo_rotacion_zigzag = false

	_construir_sprite_frames()

	var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	integridad = EstadoPartida.obtener_integridad_inicial(ruta_nivel)
	puede_moverse = true
	en_llamas = false
	_en_derrota = false
	_en_probador = iniciar_en_probador
	_pos_frame_anterior = global_position
	_reiniciar_estado_shader()
	actualizar_textura()
	integridad_cambiada.emit(integridad)
	estado_fuego_cambiado.emit(false)
	call_deferred("_registrar_posicion_inicio")


## Construye el SpriteFrames del AnimatedSprite2D a partir de los 5 spritesheets 4x3 (192x288 por frame)
func _construir_sprite_frames() -> void:
	if sprite_anim == null:
		return

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	var estados: Array[Dictionary] = [
		{"sufijo": "100", "sheet": sheet_100},
		{"sufijo": "80", "sheet": sheet_80},
		{"sufijo": "60", "sheet": sheet_60},
		{"sufijo": "40", "sheet": sheet_40},
		{"sufijo": "20", "sheet": sheet_20}
	]
	var filas: Array[Dictionary] = [
		{"nombre": "idle", "fila": 0, "fps": 5.5},
		{"nombre": "mover", "fila": 1, "fps": 9.5},
		{"nombre": "rotar", "fila": 2, "fps": 11.5}
	]

	for est: Dictionary in estados:
		var hoja: Texture2D = est["sheet"] as Texture2D
		if hoja == null:
			continue
		var fw: float = float(hoja.get_width()) / 4.0
		var fh: float = float(hoja.get_height()) / 3.0
		var suf: String = String(est["sufijo"])

		for f_info: Dictionary in filas:
			var anim_name: String = "%s_%s" % [String(f_info["nombre"]), suf]
			frames.add_animation(anim_name)
			frames.set_animation_speed(anim_name, float(f_info["fps"]))
			frames.set_animation_loop(anim_name, true)
			var fila_idx: int = int(f_info["fila"])
			for col in range(4):
				var atlas := AtlasTexture.new()
				atlas.atlas = hoja
				atlas.region = Rect2(col * fw, fila_idx * fh, fw, fh)
				frames.add_frame(anim_name, atlas)

	sprite_anim.sprite_frames = frames


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		EstadoPartida.modo_dev_movimiento_libre = not EstadoPartida.modo_dev_movimiento_libre
		solo_rotacion_zigzag = not EstadoPartida.modo_dev_movimiento_libre
		_recordatorio_pivote_timer = 0.0
		GestorSFX.reproducir("boton", -5.0, 1.1 if EstadoPartida.modo_dev_movimiento_libre else 0.92)
		var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			if EstadoPartida.modo_dev_movimiento_libre:
				hud.mostrar_aviso_flotante(
					"🛠️ Modo Testeo (Dev)",
					"Movimiento anterior activado (avance recto + pivotes). Pulsa [F2] para volver a Zig-Zag puro.",
					Color(0.28, 0.56, 0.78, 1.0),
					2.8
				)
			else:
				hud.mostrar_aviso_flotante(
					"✨ Modo Juego (Zig-Zag)",
					"Movimiento en zig-zag puro activado. Pulsa [F2] si necesitas el modo testeo.",
					Color(0.68, 0.42, 0.62, 1.0),
					2.4
				)


func _registrar_posicion_inicio() -> void:
	_posicion_inicio = global_position
	_posicion_inicio_registrada = true
	_actualizar_indicadores_pivote()


func iniciar_entrada_desde_puerta() -> void:
	iniciar_en_probador = false
	_en_probador = false
	puede_moverse = false
	velocity = Vector2.ZERO
	_actualizar_indicadores_pivote()


func finalizar_entrada_desde_puerta() -> void:
	_en_probador = false
	puede_moverse = true
	_posicion_inicio = global_position
	_posicion_inicio_registrada = true
	_actualizar_indicadores_pivote()
	entrada_nivel_completada.emit()


func reaparecer_en_inicio(pos_destino: Vector2) -> void:
	global_position = pos_destino
	rotation = 0.0
	velocity = Vector2.ZERO
	puede_moverse = true
	if visual_vestido != null:
		visual_vestido.modulate.a = 1.0
	_disparar_rebote(Vector2(1.20, 0.85), 0.28)
	_actualizar_indicadores_pivote()


func _physics_process(delta: float) -> void:
	if delta > 0.0001:
		var vel_inst: Vector2 = (global_position - _pos_frame_anterior) / delta
		velocidad_real_estimada = velocidad_real_estimada.lerp(vel_inst, minf(1.0, delta * 10.0))
	_pos_frame_anterior = global_position

	if _recordatorio_pivote_timer > 0.0:
		_recordatorio_pivote_timer = maxf(0.0, _recordatorio_pivote_timer - delta)
	if _cooldown_sfx_tela > 0.0:
		_cooldown_sfx_tela = maxf(0.0, _cooldown_sfx_tela - delta)

	# Daño progresivo por quemadura de lava hasta apagarse en el barreño
	if en_llamas and integridad > 0 and puede_moverse:
		_timer_quemadura += delta
		if _halo_fuego != null:
			var pulso_f: float = 0.88 + 0.20 * (0.5 + 0.5 * sin(_tiempo_anim * 16.0))
			_halo_fuego.scale = Vector2(pulso_f, pulso_f * 1.15)
		if _timer_quemadura >= 1.85:
			_timer_quemadura = 0.0
			GestorSFX.reproducir("fuego", -7.5, randf_range(0.95, 1.15))
			recibir_dano(5, true)

	if _posicion_inicio_registrada and _en_probador:
		if global_position.distance_to(_posicion_inicio) > radio_tutorial_probador:
			_en_probador = false
			salio_del_probador.emit()
			entrada_nivel_completada.emit()

	if not puede_moverse:
		velocity = Vector2.ZERO
		_en_movimiento = false
		_rotando = false
		_actualizar_indicadores_pivote()
		_actualizar_animacion_sprite()
		_actualizar_animacion_procedural(delta)
		return

	var arriba: bool = Input.is_action_pressed("ui_up")
	var abajo: bool = Input.is_action_pressed("ui_down")
	var ambos_pulsados: bool = arriba and abajo
	var direccion: float = Input.get_axis("ui_left", "ui_right")

	if ambos_pulsados:
		pivote_actual = null
	elif arriba:
		pivote_actual = punto_arriba
		sentido_giro = -1.0
	elif abajo:
		pivote_actual = punto_abajo
		sentido_giro = 1.0
	else:
		pivote_actual = null

	_en_movimiento = false
	_rotando = false
	_direccion_visual = direccion

	if direccion != 0.0 and not ambos_pulsados:
		if pivote_actual != null:
			_en_movimiento = true
			_rotando = true
			var se_movio: bool = rotar_sobre_pivote(pivote_actual, velocidad_rotacion * sentido_giro * direccion * delta)
			if se_movio and _cooldown_sfx_tela <= 0.0:
				GestorSFX.reproducir("tela_giro", -14.0, randf_range(0.92, 1.14))
				_cooldown_sfx_tela = 0.27
		elif not solo_rotacion_zigzag:
			_en_movimiento = true
			velocity = transform.x * velocidad_avance * direccion
			move_and_slide()
			if _cooldown_sfx_tela <= 0.0:
				GestorSFX.reproducir("tela_giro", -16.0, randf_range(0.88, 1.05))
				_cooldown_sfx_tela = 0.30
		else:
			velocity = Vector2.ZERO
			_recordatorio_pivote_timer = 0.45
	else:
		velocity = Vector2.ZERO

	_actualizar_indicadores_pivote()
	_actualizar_animacion_sprite()
	_actualizar_animacion_procedural(delta)


## Rota sobre el pivote activo comprobando colisiones (con paso intermedio suave cerca de muebles)
func rotar_sobre_pivote(pivote: Marker2D, angulo: float) -> bool:
	var pos_pivote: Vector2 = pivote.global_position
	var offset: Vector2 = global_position - pos_pivote

	for factor: float in [1.0, 0.5]:
		var ang_prueba: float = angulo * factor
		var nueva_posicion: Vector2 = pos_pivote + offset.rotated(ang_prueba)
		var nueva_rotacion: float = rotation + ang_prueba
		var transform_destino: Transform2D = Transform2D(nueva_rotacion, nueva_posicion)
		if not test_move(transform_destino, Vector2.ZERO):
			global_position = nueva_posicion
			rotation = nueva_rotacion
			return true
	return false


func recibir_dano(cantidad: int, es_fuego: bool = false) -> void:
	if cantidad <= 0 or integridad <= 0:
		return

	integridad = max(0, integridad - cantidad)
	actualizar_textura()
	integridad_cambiada.emit(integridad)
	if es_fuego:
		_efecto_dano_fuego()
	else:
		_efecto_dano()

	if integridad == 0 and not _en_derrota:
		_en_derrota = true
		puede_moverse = false
		velocity = Vector2.ZERO
		en_llamas = false
		if _particulas_fuego != null:
			_particulas_fuego.emitting = false
		if _halo_fuego != null:
			_halo_fuego.hide()
		estado_fuego_cambiado.emit(false)
		var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
		EstadoPartida.registrar_muerte(ruta_nivel)
		GestorSFX.reproducir("vestido_derrota", -2.5)
		vestido_destrozado.emit()
		_ejecutar_transicion_derrota()


## Transición suave de derrota antes de recargar el nivel con respawn penalizado al 60%
func _ejecutar_transicion_derrota() -> void:
	GestorMusica.establecer_persecucion(false, "", true)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_atenuacion(true)

	if visual_vestido != null:
		var tw_v: Tween = create_tween()
		tw_v.set_parallel(true)
		tw_v.set_trans(Tween.TRANS_QUAD)
		tw_v.set_ease(Tween.EASE_OUT)
		tw_v.tween_property(visual_vestido, "scale", Vector2(0.80, 0.70), 0.34)
		tw_v.tween_property(visual_vestido, "rotation", 0.18, 0.34)
		tw_v.tween_property(visual_vestido, "modulate:a", 0.35, 0.34)

	var capa := CanvasLayer.new()
	capa.name = "CapaTransicionDerrota"
	capa.layer = 25
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa)

	var telon := ColorRect.new()
	telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	telon.color = Color(0.06, 0.03, 0.10, 0.0)
	telon.mouse_filter = Control.MOUSE_FILTER_STOP
	capa.add_child(telon)

	var tarjeta := PanelContainer.new()
	tarjeta.set_anchors_preset(Control.PRESET_CENTER)
	tarjeta.offset_left = -220.0
	tarjeta.offset_right = 220.0
	tarjeta.offset_top = -62.0
	tarjeta.offset_bottom = 62.0
	tarjeta.pivot_offset = Vector2(220.0, 62.0)
	tarjeta.modulate.a = 0.0
	tarjeta.scale = Vector2(0.86, 0.86)

	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.13, 0.06, 0.18, 0.96)
	est.border_color = Color(0.88, 0.30, 0.36, 0.95)
	est.set_border_width_all(2)
	est.set_corner_radius_all(16)
	est.shadow_color = Color(0.02, 0.01, 0.05, 0.65)
	est.shadow_size = 18
	tarjeta.add_theme_stylebox_override("panel", est)
	capa.add_child(tarjeta)

	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 24)
	margen.add_theme_constant_override("margin_right", 24)
	margen.add_theme_constant_override("margin_top", 16)
	margen.add_theme_constant_override("margin_bottom", 16)
	tarjeta.add_child(margen)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	margen.add_child(vb)

	var sf_tit := SystemFont.new()
	sf_tit.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman"])
	sf_tit.font_weight = 700
	var lbl_tit := Label.new()
	lbl_tit.text = "✦  ¡Vestido arruinado!  ✦"
	lbl_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tit.add_theme_font_override("font", sf_tit)
	lbl_tit.add_theme_font_size_override("font_size", 24)
	lbl_tit.add_theme_color_override("font_color", Color(1.0, 0.84, 0.86, 1.0))
	vb.add_child(lbl_tit)

	var sf_sub := SystemFont.new()
	sf_sub.font_names = PackedStringArray(["Segoe UI Semibold", "Trebuchet MS", "Verdana"])
	sf_sub.font_weight = 600
	var lbl_sub := Label.new()
	lbl_sub.text = "Reapareciendo en la entrada al %d%% de integridad..." % EstadoPartida.INTEGRIDAD_RESPAWN_TRAS_MUERTE
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_override("font", sf_sub)
	lbl_sub.add_theme_font_size_override("font_size", 14)
	lbl_sub.add_theme_color_override("font_color", Color(0.95, 0.86, 0.72, 0.94))
	vb.add_child(lbl_sub)

	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(telon, "color:a", 0.80, 0.36).set_trans(Tween.TRANS_SINE)
	tw.tween_property(tarjeta, "modulate:a", 1.0, 0.24).set_delay(0.10)
	tw.tween_property(tarjeta, "scale", Vector2.ONE, 0.32).set_delay(0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished

	if not is_inside_tree():
		return

	await get_tree().create_timer(0.55, true).timeout
	if not is_inside_tree():
		return

	var tw_fin := create_tween()
	tw_fin.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_fin.set_parallel(true)
	tw_fin.tween_property(telon, "color:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
	tw_fin.tween_property(tarjeta, "modulate:a", 0.0, 0.20)
	await tw_fin.finished

	if not is_inside_tree():
		return

	GestorMusica.establecer_atenuacion(false)
	GestorMusica.establecer_silencio_evento(false)
	GestorMusica.establecer_persecucion(false, "", true)
	get_tree().paused = false
	get_tree().reload_current_scene()


## Prende fuego al vestido (mecánica de lava): daño progresivo hasta meterse en el barreño
func aplicar_quemadura(dano_inicial: int = 10) -> void:
	if integridad <= 0:
		return
	_asegurar_efectos_fuego()
	var recien_prendido: bool = not en_llamas
	en_llamas = true
	_timer_quemadura = 0.0
	if _particulas_fuego != null:
		_particulas_fuego.emitting = true
	if _halo_fuego != null:
		_halo_fuego.show()
	GestorSFX.reproducir("fuego", -2.5, randf_range(0.92, 1.08))
	if recien_prendido:
		estado_fuego_cambiado.emit(true)
	if dano_inicial > 0:
		recibir_dano(dano_inicial, true)


## Apaga el fuego del vestido (solo en el barreño de agua, nunca con las pócimas)
func apagar_fuego() -> void:
	if not en_llamas:
		return
	en_llamas = false
	_timer_quemadura = 0.0
	if _particulas_fuego != null:
		_particulas_fuego.emitting = false
	if _halo_fuego != null:
		_halo_fuego.hide()
	if _particulas_vapor != null:
		_particulas_vapor.restart()
	GestorSFX.reproducir("apagar_fuego", -2.0)
	_disparar_flash(Color(0.75, 0.96, 1.0, 1.0), 0.85, 0.36)
	_disparar_rebote(Vector2(1.18, 1.18), 0.24)
	estado_fuego_cambiado.emit(false)


func _asegurar_efectos_fuego() -> void:
	if _particulas_fuego != null:
		return
	var g_dot := Gradient.new()
	g_dot.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	g_dot.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.78), Color(1, 1, 1, 0)])
	var tex_dot := GradientTexture2D.new()
	tex_dot.gradient = g_dot
	tex_dot.width = 16
	tex_dot.height = 16
	tex_dot.fill = GradientTexture2D.FILL_RADIAL
	tex_dot.fill_from = Vector2(0.5, 0.5)
	tex_dot.fill_to = Vector2(0.5, 0.0)

	# Halo cálido naranja-rojo parpadeante
	var g_halo := Gradient.new()
	g_halo.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g_halo.colors = PackedColorArray([Color(1.0, 0.56, 0.12, 0.58), Color(1.0, 0.24, 0.06, 0.22), Color(1.0, 0.24, 0.06, 0.0)])
	var tex_halo := GradientTexture2D.new()
	tex_halo.gradient = g_halo
	tex_halo.width = 96
	tex_halo.height = 96
	tex_halo.fill = GradientTexture2D.FILL_RADIAL
	tex_halo.fill_from = Vector2(0.5, 0.5)
	tex_halo.fill_to = Vector2(0.5, 0.0)
	_halo_fuego = Sprite2D.new()
	_halo_fuego.texture = tex_halo
	_halo_fuego.z_index = 2
	_halo_fuego.visible = false
	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo_fuego.material = mat_add
	add_child(_halo_fuego)

	# Partículas de llamas y brasas ascendentes
	_particulas_fuego = GPUParticles2D.new()
	_particulas_fuego.z_index = 4
	_particulas_fuego.emitting = false
	_particulas_fuego.amount = 22
	_particulas_fuego.lifetime = 0.48
	_particulas_fuego.texture = tex_dot
	var mat_f := ParticleProcessMaterial.new()
	mat_f.particle_flag_disable_z = true
	mat_f.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat_f.emission_sphere_radius = 16.0
	mat_f.direction = Vector3(0.0, -1.0, 0.0)
	mat_f.spread = 35.0
	mat_f.initial_velocity_min = 32.0
	mat_f.initial_velocity_max = 72.0
	mat_f.gravity = Vector3(0.0, -25.0, 0.0)
	mat_f.scale_min = 0.35
	mat_f.scale_max = 0.75
	var grad_f := Gradient.new()
	grad_f.offsets = PackedFloat32Array([0.0, 0.38, 0.78, 1.0])
	grad_f.colors = PackedColorArray([
		Color(1.0, 0.96, 0.52, 0.96),
		Color(1.0, 0.48, 0.10, 0.90),
		Color(0.84, 0.18, 0.08, 0.55),
		Color(0.22, 0.16, 0.18, 0.0)
	])
	var gt_f := GradientTexture1D.new()
	gt_f.gradient = grad_f
	mat_f.color_ramp = gt_f
	_particulas_fuego.process_material = mat_f
	add_child(_particulas_fuego)

	# Nube de vapor blanco al apagar el fuego en el barreño
	_particulas_vapor = GPUParticles2D.new()
	_particulas_vapor.z_index = 5
	_particulas_vapor.emitting = false
	_particulas_vapor.one_shot = true
	_particulas_vapor.explosiveness = 0.85
	_particulas_vapor.amount = 24
	_particulas_vapor.lifetime = 0.65
	_particulas_vapor.texture = tex_dot
	var mat_v := ParticleProcessMaterial.new()
	mat_v.particle_flag_disable_z = true
	mat_v.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat_v.emission_sphere_radius = 18.0
	mat_v.direction = Vector3(0.0, -1.0, 0.0)
	mat_v.spread = 180.0
	mat_v.initial_velocity_min = 28.0
	mat_v.initial_velocity_max = 78.0
	mat_v.gravity = Vector3(0.0, -18.0, 0.0)
	mat_v.scale_min = 0.45
	mat_v.scale_max = 1.05
	var grad_v := Gradient.new()
	grad_v.colors = PackedColorArray([Color(0.95, 0.99, 1.0, 0.88), Color(0.80, 0.92, 1.0, 0.0)])
	var gt_v := GradientTexture1D.new()
	gt_v.gradient = grad_v
	mat_v.color_ramp = gt_v
	_particulas_vapor.process_material = mat_v
	add_child(_particulas_vapor)


func _efecto_dano_fuego() -> void:
	_disparar_flash(Color(1.0, 0.44, 0.10, 1.0), 0.78, 0.24)
	_disparar_rebote(Vector2(1.12, 0.90), 0.18)


func limpiar(cantidad: int) -> void:
	if cantidad <= 0:
		return

	integridad = min(100, integridad + cantidad)
	actualizar_textura()
	integridad_cambiada.emit(integridad)
	_efecto_limpieza()


## Devuelve la textura estática correspondiente a la integridad actual (para vestir el maniquí)
func obtener_textura_actual() -> Texture2D:
	if integridad > 80:
		return textura_100
	elif integridad > 60:
		return textura_80
	elif integridad > 40:
		return textura_60
	elif integridad > 20:
		return textura_40
	return textura_20


func _obtener_sufijo_integridad() -> String:
	if integridad > 80:
		return "100"
	elif integridad > 60:
		return "80"
	elif integridad > 40:
		return "60"
	elif integridad > 20:
		return "40"
	return "20"


func actualizar_textura() -> void:
	_actualizar_animacion_sprite()
	_actualizar_brillo_nuevo()


func _actualizar_animacion_sprite() -> void:
	if sprite_anim == null or sprite_anim.sprite_frames == null:
		return

	var base: String = "idle"
	if _rotando:
		base = "rotar"
	elif _en_movimiento:
		base = "mover"

	var objetivo: String = "%s_%s" % [base, _obtener_sufijo_integridad()]
	if sprite_anim.sprite_frames.has_animation(objetivo):
		if sprite_anim.animation != objetivo:
			var frame_previo: int = sprite_anim.frame
			var progreso_previo: float = sprite_anim.frame_progress
			sprite_anim.play(objetivo)
			sprite_anim.set_frame_and_progress(frame_previo % 4, progreso_previo)
		elif not sprite_anim.is_playing():
			sprite_anim.play(objetivo)


## El brillo diagonal de "vestido nuevo" solo aparece cuando el vestido está al 100% limpio
func _actualizar_brillo_nuevo() -> void:
	if sprite_anim == null or not (sprite_anim.material is ShaderMaterial):
		return
	var mat: ShaderMaterial = sprite_anim.material as ShaderMaterial
	var esta_impecable: bool = integridad >= 100
	mat.set_shader_parameter("intensidad_destello", 0.22 if esta_impecable else 0.0)
	mat.set_shader_parameter("brillo_vestido", 1.14 if esta_impecable else 1.05)


func _reiniciar_estado_shader() -> void:
	if sprite_anim == null or not (sprite_anim.material is ShaderMaterial):
		return
	var mat: ShaderMaterial = sprite_anim.material as ShaderMaterial
	mat.set_shader_parameter("cantidad_flash", 0.0)
	mat.set_shader_parameter("color_flash", Color(1.0, 1.0, 1.0, 1.0))
	_actualizar_brillo_nuevo()


func _actualizar_indicadores_pivote() -> void:
	var mostrar_guia_pivotes: bool = _en_probador or _recordatorio_pivote_timer > 0.0
	if indicador_arriba != null:
		if indicador_arriba.has_method("establecer_modo_tutorial"):
			indicador_arriba.establecer_modo_tutorial(mostrar_guia_pivotes)
		if indicador_arriba.has_method("establecer_activo"):
			indicador_arriba.establecer_activo(pivote_actual == punto_arriba)
	if indicador_abajo != null:
		if indicador_abajo.has_method("establecer_modo_tutorial"):
			indicador_abajo.establecer_modo_tutorial(mostrar_guia_pivotes)
		if indicador_abajo.has_method("establecer_activo"):
			indicador_abajo.establecer_activo(pivote_actual == punto_abajo)


func _actualizar_animacion_procedural(delta: float) -> void:
	_tiempo_anim += delta

	if particulas_movimiento != null:
		particulas_movimiento.emitting = _en_movimiento

	if visual_vestido == null:
		return

	var escala_objetivo: Vector2 = Vector2.ONE
	var rot_visual_objetivo: float = 0.0
	var desplazamiento_flote: Vector2 = Vector2.ZERO

	if _rotando:
		var onda_giro: float = sin(_tiempo_anim * 14.0) * 0.035
		escala_objetivo = Vector2(1.05 + onda_giro, 0.96 - onda_giro * 0.5)
		rot_visual_objetivo = -sentido_giro * _direccion_visual * inclinacion_giro
	elif _en_movimiento:
		var onda_mov: float = sin(_tiempo_anim * 12.0)
		escala_objetivo = Vector2(1.0 + amplitud_vaiven_movimiento * onda_mov, 1.0 - amplitud_vaiven_movimiento * 0.5 * onda_mov)
		rot_visual_objetivo = onda_mov * 0.06
		desplazamiento_flote = Vector2(0.0, abs(onda_mov) * -2.2)
	else:
		var onda_idle: float = sin(_tiempo_anim * velocidad_respiracion)
		escala_objetivo = Vector2(1.0 + amplitud_respiracion * onda_idle, 1.0 - amplitud_respiracion * 0.6 * onda_idle)
		desplazamiento_flote = Vector2(0.0, onda_idle * -1.4)

	visual_vestido.scale = visual_vestido.scale.lerp(escala_objetivo * _escala_rebote, minf(1.0, delta * 14.0))
	visual_vestido.rotation = lerpf(visual_vestido.rotation, rot_visual_objetivo, minf(1.0, delta * 12.0))
	visual_vestido.position = desplazamiento_flote + _offset_sacudida

	if halo != null:
		var pulso_halo: float = 0.94 + 0.1 * sin(_tiempo_anim * 2.8)
		halo.scale = Vector2(1.02 * pulso_halo, 1.28 * pulso_halo)

	if sombra != null:
		sombra.position = Vector2(2.0, 11.0) - desplazamiento_flote * 0.6


func _efecto_dano() -> void:
	if particulas_barro != null:
		particulas_barro.restart()

	_disparar_flash(Color(0.55, 0.25, 0.12, 1.0), 0.75, 0.28)
	_disparar_rebote(Vector2(1.18, 0.84), 0.22)

	var tween_shake: Tween = create_tween()
	tween_shake.tween_property(self, "_offset_sacudida", Vector2(5, -3), 0.04)
	tween_shake.tween_property(self, "_offset_sacudida", Vector2(-5, 3), 0.04)
	tween_shake.tween_property(self, "_offset_sacudida", Vector2(3, 2), 0.04)
	tween_shake.tween_property(self, "_offset_sacudida", Vector2.ZERO, 0.05)


func _efecto_limpieza() -> void:
	if particulas_limpieza != null:
		particulas_limpieza.restart()

	_disparar_flash(Color(0.85, 0.98, 1.0, 1.0), 0.85, 0.35)
	_disparar_rebote(Vector2(1.22, 1.22), 0.28)


func _disparar_flash(color: Color, intensidad: float, duracion: float) -> void:
	if sprite_anim == null or not (sprite_anim.material is ShaderMaterial):
		return
	var mat: ShaderMaterial = sprite_anim.material as ShaderMaterial
	mat.set_shader_parameter("color_flash", color)
	mat.set_shader_parameter("cantidad_flash", intensidad)

	if _tween_flash != null and _tween_flash.is_running():
		_tween_flash.kill()
	_tween_flash = create_tween()
	_tween_flash.tween_method(
		func(v: float) -> void: mat.set_shader_parameter("cantidad_flash", v),
		intensidad,
		0.0,
		duracion
	)


func _disparar_rebote(escala_pico: Vector2, duracion: float) -> void:
	if _tween_rebote != null and _tween_rebote.is_running():
		_tween_rebote.kill()
	_escala_rebote = escala_pico
	_tween_rebote = create_tween()
	_tween_rebote.set_trans(Tween.TRANS_BACK)
	_tween_rebote.set_ease(Tween.EASE_OUT)
	_tween_rebote.tween_property(self, "_escala_rebote", Vector2.ONE, duracion)
