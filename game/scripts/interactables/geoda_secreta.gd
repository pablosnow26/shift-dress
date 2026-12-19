class_name GeodaSecreta
extends Area2D

## Easter Egg secreto del Nivel 3 (Cavernas de Tintes): La Geoda Cantarina de la Púrpura Eterna.
## - Se camufla con un sutil destello dorado-amatista sobre la geoda noroeste de la caverna.
## - Al pulsar [E], silencia momentáneamente la música subterránea para tocar su propia melodía
##   exclusiva de vals cristalino (~4.6s, `sfx_melodia_geoda.wav`) mientras el vestido baila al
##   compás (vaivén de vals, doble pirueta aérea, cambio cromático iridiscente "SHIFT" y reverencia).
## - La primera vez otorga +15% de brillo al tejido (si estaba dañado) y registra el secreto
##   (+250 pts e insignia dorada en la Etiqueta de Alta Costura y la Gran Gala Final).

signal secreto_geoda_activado

const ESCENA_BURBUJA: PackedScene = preload("res://scenes/ui/burbuja_interaccion.tscn")

var sprite_geoda: Sprite2D = null
var _burbuja: Node2D = null
var _particulas_sutiles: GPUParticles2D = null
var _particulas_estallido: GPUParticles2D = null
var _vestido: Node2D = null

var _descubierto: bool = false
var _en_animacion: bool = false
var _tiempo: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false

	var col := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 86.0
	col.shape = circ
	add_child(col)

	_construir_efectos_visuales()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	if _en_animacion:
		GestorMusica.establecer_silencio_evento(false)


func _construir_efectos_visuales() -> void:
	var tex_punto: GradientTexture2D = _crear_radial(14, Color.WHITE)

	# Pequeño destello dorado-amatista intermitente para recompensar a jugadores observadores
	_particulas_sutiles = GPUParticles2D.new()
	_particulas_sutiles.amount = 6
	_particulas_sutiles.lifetime = 1.9
	_particulas_sutiles.texture = tex_punto
	_particulas_sutiles.z_index = 4
	var mat_s := ParticleProcessMaterial.new()
	mat_s.particle_flag_disable_z = true
	mat_s.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat_s.emission_sphere_radius = 28.0
	mat_s.direction = Vector3(0.0, -1.0, 0.0)
	mat_s.spread = 40.0
	mat_s.initial_velocity_min = 8.0
	mat_s.initial_velocity_max = 18.0
	mat_s.gravity = Vector3.ZERO
	mat_s.scale_min = 0.25
	mat_s.scale_max = 0.55
	var g_s := Gradient.new()
	g_s.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g_s.colors = PackedColorArray([
		Color(1.0, 0.90, 0.46, 0.0),
		Color(1.0, 0.88, 0.52, 0.85),
		Color(0.84, 0.46, 1.0, 0.0)
	])
	var gt_s := GradientTexture1D.new()
	gt_s.gradient = g_s
	mat_s.color_ramp = gt_s
	_particulas_sutiles.process_material = mat_s
	add_child(_particulas_sutiles)

	# Estallido musical iridiscente sincronizado con el baile
	_particulas_estallido = GPUParticles2D.new()
	_particulas_estallido.emitting = false
	_particulas_estallido.one_shot = true
	_particulas_estallido.explosiveness = 0.88
	_particulas_estallido.amount = 34
	_particulas_estallido.lifetime = 1.25
	_particulas_estallido.texture = tex_punto
	_particulas_estallido.z_index = 8
	var mat_e := ParticleProcessMaterial.new()
	mat_e.particle_flag_disable_z = true
	mat_e.direction = Vector3(0.0, -1.0, 0.0)
	mat_e.spread = 180.0
	mat_e.initial_velocity_min = 50.0
	mat_e.initial_velocity_max = 145.0
	mat_e.gravity = Vector3(0.0, -14.0, 0.0)
	mat_e.scale_min = 0.35
	mat_e.scale_max = 0.88
	var g_e := Gradient.new()
	g_e.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	g_e.colors = PackedColorArray([
		Color(1.0, 0.94, 0.54, 1.0),
		Color(0.92, 0.52, 1.0, 0.95),
		Color(0.46, 0.90, 1.0, 0.85),
		Color(1.0, 0.85, 1.0, 0.0)
	])
	var gt_e := GradientTexture1D.new()
	gt_e.gradient = g_e
	mat_e.color_ramp = gt_e
	_particulas_estallido.process_material = mat_e
	add_child(_particulas_estallido)

	if ESCENA_BURBUJA != null:
		_burbuja = ESCENA_BURBUJA.instantiate() as Node2D
		_burbuja.position = Vector2(0.0, -56.0)
		_burbuja.z_index = 16
		_burbuja.mostrar_siempre_tutorial = false
		_burbuja.color_acento = Color(0.84, 0.56, 0.98, 1.0)
		add_child(_burbuja)
		_burbuja.establecer_cerca(false)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("vestido") or body.has_method("limpiar"):
		_vestido = body
		if _burbuja != null and not _en_animacion:
			_burbuja.establecer_cerca(true, "Escuchar geoda" if not _descubierto else "Bailar otra vez")


func _on_body_exited(body: Node2D) -> void:
	if body == _vestido:
		_vestido = null
		if _burbuja != null:
			_burbuja.establecer_cerca(false)


func _process(delta: float) -> void:
	_tiempo += delta
	if sprite_geoda != null and is_instance_valid(sprite_geoda) and not _en_animacion:
		var pulso: float = 0.5 + 0.5 * sin(_tiempo * 2.6)
		var tinte_base: Color = Color(1.06, 0.96, 1.14, 1.0) if _descubierto else Color.WHITE.lerp(Color(1.12, 0.98, 1.18, 1.0), pulso * 0.65)
		sprite_geoda.modulate = tinte_base

	if _vestido == null or _en_animacion:
		return

	if Input.is_action_just_pressed("interactuar"):
		_activar_secreto()


func _activar_secreto() -> void:
	_en_animacion = true
	var primera_vez: bool = not _descubierto
	_descubierto = true
	var bailarin: Node2D = _vestido

	if _burbuja != null:
		_burbuja.establecer_cerca(false)

	# Silenciamos la música de la caverna durante el vals de la geoda para que brille su melodía propia
	GestorMusica.establecer_silencio_evento(true)
	GestorSFX.reproducir("melodia_geoda", -1.5)

	# Protegemos al vestido del movimiento y de los enemigos mientras dura el baile secreto
	var invis_previa: bool = false
	if is_instance_valid(bailarin):
		if "puede_moverse" in bailarin:
			bailarin.puede_moverse = false
		invis_previa = bool(bailarin.get_meta("invisible", false))
		bailarin.set_meta("invisible", true)

	# Aviso y registro del secreto en el HUD
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
	if hud != null:
		if primera_vez:
			if hud.has_method("registrar_secreto"):
				hud.registrar_secreto("Geoda de la Púrpura Eterna")
			elif hud.has_method("registrar_secreto_espejo"):
				hud.registrar_secreto_espejo()
		if hud.has_method("mostrar_aviso_flotante"):
			if primera_vez:
				hud.mostrar_aviso_flotante(
					"✦ Secreto de las Cavernas · ¡Vals de la Púrpura Eterna!",
					"La geoda entona una melodía cristalina única y el vestido baila en reflejos iridiscentes (+15% brillo y +250 pts).",
					Color(0.74, 0.42, 0.98, 1.0),
					5.5
				)
			else:
				hud.mostrar_aviso_flotante(
					"✦ Vals de la Púrpura Eterna",
					"Los cristales vuelven a cantar su vals mágico mientras el vestido baila al compás.",
					Color(0.74, 0.42, 0.98, 1.0),
					4.5
				)

	secreto_geoda_activado.emit()

	# --- COREOGRAFÍA DE BAILE DE 4.55s SINCRONIZADA CON EL VALS CRISTALINO ---
	_emitir_onda_cristal(Color(0.96, 0.72, 1.0, 0.72), 3.4)
	if _particulas_estallido != null:
		_particulas_estallido.restart()
	_pulsar_geoda_al_compas()

	var visual: Node2D = bailarin.get_node_or_null("VisualVestido") if is_instance_valid(bailarin) else null
	var pos_v_orig: Vector2 = visual.position if visual != null else Vector2.ZERO
	var rot_v_orig: float = visual.rotation if visual != null else 0.0
	var esc_v_orig: Vector2 = visual.scale if visual != null else Vector2.ONE
	var anim_sprite: AnimatedSprite2D = bailarin.get_node_or_null("VisualVestido/AnimatedSprite2D") as AnimatedSprite2D if is_instance_valid(bailarin) else null
	if anim_sprite != null and anim_sprite.sprite_frames != null:
		for cand_anim in ["rotar_100", "mover_100", "rotar_80", "rotar_60"]:
			if anim_sprite.sprite_frames.has_animation(cand_anim):
				anim_sprite.play(cand_anim)
				break

	if visual != null:
		# Cambio cromático iridiscente "SHIFT" durante todo el baile (4.5s)
		var tw_col: Tween = create_tween()
		tw_col.tween_property(visual, "modulate", Color(1.0, 0.88, 0.50, 1.0), 0.70)
		tw_col.tween_property(visual, "modulate", Color(0.50, 0.94, 1.0, 1.0), 0.75)
		tw_col.tween_property(visual, "modulate", Color(0.95, 0.54, 1.0, 1.0), 0.85)
		tw_col.tween_property(visual, "modulate", Color(1.0, 0.74, 0.90, 1.0), 0.80)
		tw_col.tween_property(visual, "modulate", Color(1.0, 0.94, 0.64, 1.0), 0.70)
		tw_col.tween_property(visual, "modulate", Color.WHITE, 0.65)

		# COMPASES 1–2 (0.0s – 1.40s): Vals balanceado con saltitos alegres al compás
		var tw_vals: Tween = create_tween()
		for paso in range(4):
			var signo: float = 1.0 if (paso % 2 == 0) else -1.0
			tw_vals.tween_property(visual, "rotation", rot_v_orig + 0.28 * signo, 0.17).set_trans(Tween.TRANS_SINE)
			tw_vals.parallel().tween_property(visual, "position:y", pos_v_orig.y - 14.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw_vals.parallel().tween_property(visual, "scale", esc_v_orig * Vector2(0.94, 1.08), 0.17)
			tw_vals.tween_property(visual, "position:y", pos_v_orig.y, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_vals.parallel().tween_property(visual, "scale", esc_v_orig * Vector2(1.06, 0.94), 0.17)
		await tw_vals.finished
		if not is_inside_tree() or not is_instance_valid(visual):
			_restaurar_tras_baile(bailarin, invis_previa)
			return

		# COMPASES 3–4 (1.40s – 3.00s): Elevación y doble pirueta luminosa (720°)
		_emitir_onda_cristal(Color(0.54, 0.92, 1.0, 0.72), 3.8)
		if _particulas_estallido != null:
			_particulas_estallido.restart()
		var tw_pir: Tween = create_tween()
		tw_pir.set_parallel(true)
		tw_pir.tween_property(visual, "position:y", pos_v_orig.y - 22.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_pir.tween_property(visual, "scale", esc_v_orig * 1.14, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_pir.tween_property(visual, "rotation", rot_v_orig + TAU * 2.0, 1.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw_pir.chain().set_parallel(true)
		tw_pir.tween_property(visual, "position:y", pos_v_orig.y, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_pir.tween_property(visual, "scale", esc_v_orig, 0.28)
		await tw_pir.finished
		if not is_inside_tree() or not is_instance_valid(visual):
			_restaurar_tras_baile(bailarin, invis_previa)
			return
		visual.rotation = rot_v_orig

		# COMPASES 5–6 (3.00s – 4.55s): Paso final elegante y reverencia de gala
		_emitir_onda_cristal(Color(1.0, 0.90, 0.54, 0.76), 4.2)
		if _particulas_estallido != null:
			_particulas_estallido.restart()
		var tw_fin: Tween = create_tween()
		tw_fin.tween_property(visual, "rotation", rot_v_orig - 0.22, 0.34).set_trans(Tween.TRANS_SINE)
		tw_fin.parallel().tween_property(visual, "position:y", pos_v_orig.y - 10.0, 0.34)
		tw_fin.tween_property(visual, "rotation", rot_v_orig + 0.22, 0.38).set_trans(Tween.TRANS_SINE)
		tw_fin.parallel().tween_property(visual, "position:y", pos_v_orig.y, 0.38)
		# Reverencia final al acorde de cierre
		tw_fin.tween_property(visual, "rotation", rot_v_orig, 0.22)
		tw_fin.parallel().tween_property(visual, "scale", esc_v_orig * Vector2(1.16, 0.84), 0.22).set_trans(Tween.TRANS_QUAD)
		tw_fin.tween_property(visual, "scale", esc_v_orig, 0.38).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		await tw_fin.finished
	else:
		await get_tree().create_timer(4.4).timeout

	if not is_inside_tree():
		GestorMusica.establecer_silencio_evento(false)
		return

	# Recompensa única al finalizar el baile: la Púrpura Eterna pule +15% de integridad si estaba tocado
	if primera_vez and is_instance_valid(bailarin) and "integridad" in bailarin and int(bailarin.integridad) < 100 and bailarin.has_method("limpiar"):
		bailarin.limpiar(15)

	if is_instance_valid(visual):
		visual.position = pos_v_orig
		visual.rotation = rot_v_orig
		visual.scale = esc_v_orig
		visual.modulate = Color.WHITE

	_restaurar_tras_baile(bailarin, invis_previa)


func _restaurar_tras_baile(bailarin: Node2D, invis_previa: bool) -> void:
	GestorMusica.establecer_silencio_evento(false)
	if is_instance_valid(bailarin):
		if "puede_moverse" in bailarin:
			bailarin.puede_moverse = true
		bailarin.set_meta("invisible", invis_previa)
	_en_animacion = false
	if is_instance_valid(_vestido) and _burbuja != null:
		_burbuja.establecer_cerca(true, "Bailar otra vez")


func _pulsar_geoda_al_compas() -> void:
	if sprite_geoda == null or not is_instance_valid(sprite_geoda):
		return
	var esc_orig: Vector2 = sprite_geoda.scale
	var tw_g: Tween = create_tween()
	tw_g.set_loops(6)
	tw_g.tween_property(sprite_geoda, "modulate", Color(1.38, 1.12, 1.48, 1.0), 0.34).set_trans(Tween.TRANS_SINE)
	tw_g.parallel().tween_property(sprite_geoda, "scale", esc_orig * 1.09, 0.34).set_trans(Tween.TRANS_SINE)
	tw_g.tween_property(sprite_geoda, "modulate", Color(1.06, 0.96, 1.14, 1.0), 0.38).set_trans(Tween.TRANS_SINE)
	tw_g.parallel().tween_property(sprite_geoda, "scale", esc_orig, 0.38).set_trans(Tween.TRANS_SINE)


func _emitir_onda_cristal(col: Color, escala_final: float) -> void:
	var onda := Sprite2D.new()
	onda.texture = _crear_radial(128, col)
	onda.scale = Vector2(0.4, 0.4)
	onda.z_index = 6
	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	onda.material = mat_add
	add_child(onda)
	var tw_onda: Tween = onda.create_tween()
	tw_onda.set_parallel(true)
	tw_onda.tween_property(onda, "scale", Vector2(escala_final, escala_final), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_onda.tween_property(onda, "modulate:a", 0.0, 0.85)
	tw_onda.chain().tween_callback(onda.queue_free)


func _crear_radial(tam: int, col: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.32), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	return gt
