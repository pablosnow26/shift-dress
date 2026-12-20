extends Node2D

## Nivel 4 — El Santuario de los Tintes Primordiales (Cámara del Gólem Guardián).
## Lore: Al excavar más hondo buscando la "Púrpura Eterna", la modista descubrió un antiguo
## santuario sellado custodiado por un Gólem de Amatista y un acertijo de 4 cristales elementales.
## - Estética diferenciada del Nivel 3: tintes zafiro-amatista, pilares de mármol lavanda rotados,
##   halos elementales bajo cada cristal (Rojo, Verde, Azul, Morado) y aura dorada en cofre y pistas.
## - IA adaptativa con Navigation Mesh horneada alrededor del laberinto ParedesPuzzle + visor F3.

@onready var suelo: TileMapLayer = get_node_or_null("Suelo")
@onready var paredes: TileMapLayer = get_node_or_null("Paredes")
@onready var vestido: Node2D = $Vestido
@onready var puerta_entrada: Node2D = get_node_or_null("PuertaEntrada")
@onready var spawn_entrada: Marker2D = $SpawnEntrada
@onready var camara: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUD
@onready var maniqui_area: Area2D = get_node_or_null("Maniqui/Area2D")
@onready var puerta_salida: Node2D = get_node_or_null("PuertaSalida")
@onready var destino_salida_camara: Marker2D = get_node_or_null("DestinoSalidaCamara")
@onready var region_navegacion: NavigationRegion2D = get_node_or_null("NavigationRegion2D")
@onready var ambiente_caverna: CanvasModulate = get_node_or_null("AmbienteCaverna")
@onready var enemigo_golem: Node2D = get_node_or_null("EnemigoGuardian")

const COLOR_AMBIENTE_GENERAL := Color(0.58, 0.52, 0.72, 1.0)
const COLOR_AMBIENTE_OSCURO := Color(0.24, 0.18, 0.35, 1.0)

var _luces_pulsantes: Array[Dictionary] = []
var _point_lights: Array[Dictionary] = []
var _luz_vestido: PointLight2D = null
var _luz_relleno_vestido: PointLight2D = null
var _tex_point_light: GradientTexture2D = null
var _tiempo_luz: float = 0.0


func _ready() -> void:
	GestorMusica.reproducir("santuario", -10.5, 0.95)
	_poblar_tilemaps_santuario()
	_construir_transicion_bordes_roca()
	_construir_iluminacion_santuario()

	# Si la reja de los 4 cristales ya se abrió en un intento anterior, la retiramos ANTES de hornear el NavMesh
	if EstadoPartida.es_puzzle_resuelto(scene_file_path) or EstadoPartida.tiene_meta_completada(scene_file_path):
		var puerta_puzzle: Node = get_node_or_null("PuertaPuzzle")
		if puerta_puzzle != null:
			remove_child(puerta_puzzle)
			puerta_puzzle.queue_free()

	_configurar_navegacion_santuario()
	PulidoVisualEscena.aplicar(self, "santuario")

	if puerta_salida != null:
		if destino_salida_camara != null:
			puerta_salida.destino_camara = destino_salida_camara
		if camara != null and camara.has_method("mover_a_habitacion"):
			puerta_salida.puerta_abierta.connect(camara.mover_a_habitacion)
		puerta_salida.salida_completada.connect(_on_salida_completada)

	if maniqui_area != null and maniqui_area.has_signal("meta_completada"):
		maniqui_area.meta_completada.connect(_on_meta_completada)

	if EstadoPartida.tiene_meta_completada(scene_file_path):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(scene_file_path)
		if maniqui_area != null and maniqui_area.has_method("restaurar_como_completado"):
			maniqui_area.restaurar_como_completado(datos_meta.get("textura", null))
		if puerta_salida != null and puerta_salida.has_method("desbloquear"):
			puerta_salida.desbloquear()

	call_deferred("_ejecutar_entrada_santuario")


func _process(delta: float) -> void:
	_tiempo_luz += delta
	for item in _luces_pulsantes:
		var sp: Sprite2D = item["nodo"] as Sprite2D
		if sp == null or not is_instance_valid(sp):
			continue
		sp.modulate.a = clampf(float(item["alpha"]) + sin(_tiempo_luz * float(item["freq"]) + float(item["fase"])) * float(item["amp"]), 0.08, 1.0)

	# Oscuridad dinámica ligada al zoom de la cámara: al acercar al vestido el resto se oscurece
	# y cobran protagonismo los puntos de luz reales (farolas, cristales, cofre, vestido y Gólem).
	var factor_cerca: float = 0.0
	if camara != null:
		factor_cerca = clampf((camara.zoom.x - 0.96) / 0.34, 0.0, 1.0)

	if ambiente_caverna != null:
		var color_obj: Color = COLOR_AMBIENTE_GENERAL.lerp(COLOR_AMBIENTE_OSCURO, factor_cerca)
		ambiente_caverna.color = ambiente_caverna.color.lerp(color_obj, minf(1.0, delta * 5.5))

	var escala_energia: float = lerpf(0.45, 0.92, factor_cerca)
	for pl_item in _point_lights:
		var pl: PointLight2D = pl_item["nodo"] as PointLight2D
		if pl == null or not is_instance_valid(pl):
			continue
		var e_base: float = float(pl_item["energia"])
		var pulso: float = sin(_tiempo_luz * float(pl_item["freq"]) + float(pl_item["fase"])) * float(pl_item["amp"])
		pl.energy = maxf(0.12, (e_base + pulso) * escala_energia)

	if _luz_vestido != null and is_instance_valid(_luz_vestido) and vestido != null:
		var invisible: bool = bool(vestido.get_meta("invisible", false))
		var e_vest: float = (0.55 if invisible else 0.78) * lerpf(0.40, 1.0, factor_cerca)
		var col_vest: Color = Color(0.66, 0.44, 0.96, 1.0) if invisible else Color(0.96, 0.86, 0.78, 1.0)
		_luz_vestido.energy = lerpf(_luz_vestido.energy, e_vest, minf(1.0, delta * 6.0))
		_luz_vestido.color = _luz_vestido.color.lerp(col_vest, minf(1.0, delta * 6.0))

	if _luz_relleno_vestido != null and is_instance_valid(_luz_relleno_vestido):
		# Compensa suavemente la penumbra sobre el propio vestido sin quemarlo jamás a blanco
		var e_rel: float = lerpf(0.32, 0.68, factor_cerca)
		_luz_relleno_vestido.energy = lerpf(_luz_relleno_vestido.energy, e_rel, minf(1.0, delta * 6.0))


func _poblar_tilemaps_santuario() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4042026
	if suelo != null and suelo.get_used_cells().is_empty():
		for x in range(40):
			for y in range(23):
				suelo.set_cell(Vector2i(x, y), 0, Vector2i(rng.randi_range(0, 3), rng.randi_range(0, 3)))
	if paredes != null and paredes.get_used_cells().is_empty():
		for x in range(40):
			paredes.set_cell(Vector2i(x, 0), 0, Vector2i(x % 4, 0))
			paredes.set_cell(Vector2i(x, 22), 0, Vector2i(x % 4, 3))
		for y in range(1, 22):
			paredes.set_cell(Vector2i(0, y), 0, Vector2i(0, y % 4))
			paredes.set_cell(Vector2i(39, y), 0, Vector2i(3, y % 4))


func _construir_transicion_bordes_roca() -> void:
	var cont := Node2D.new()
	cont.name = "TransicionBordesSantuario"
	cont.z_index = 0
	add_child(cont)
	var col := Color(0.12, 0.07, 0.22, 0.56)
	_crear_sombra_borde(cont, Vector2(640.0, 48.0), Vector2(1216.0, 34.0), 0.0, col)
	_crear_sombra_borde(cont, Vector2(640.0, 688.0), Vector2(1216.0, 34.0), PI, col)
	_crear_sombra_borde(cont, Vector2(48.0, 368.0), Vector2(656.0, 34.0), -PI * 0.5, col)
	_crear_sombra_borde(cont, Vector2(1232.0, 368.0), Vector2(656.0, 34.0), PI * 0.5, col)


func _crear_sombra_borde(padre: Node2D, pos: Vector2, tam: Vector2, rot: float, col: Color) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.35), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 16
	gt.height = 32
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	var sp := Sprite2D.new()
	sp.texture = gt
	sp.position = pos
	sp.rotation = rot
	sp.scale = Vector2(tam.x / 16.0, tam.y / 32.0)
	padre.add_child(sp)


## Iluminación completa del Santuario: farolas cálidas, halos de geodas/pilares,
## halos elementales bajo los 4 cristales y aura dorada en el cofre y pasaje.
func _construir_iluminacion_santuario() -> void:
	# Luces cálidas parpadeantes en las 3 farolas del Nivel 4 (posiciones exactas en MobiliarioCaverna + offset (17,17))
	_crear_luz_dinamica(Vector2(76.0, 505.0), Color(1.0, 0.82, 0.44, 1.0), 230.0, 0.34, 5.0, 0.05)
	_crear_luz_dinamica(Vector2(411.0, 652.0), Color(1.0, 0.80, 0.38, 1.0), 235.0, 0.36, 5.8, 0.06)
	_crear_luz_dinamica(Vector2(554.0, 57.0), Color(1.0, 0.80, 0.38, 1.0), 235.0, 0.36, 5.4, 0.06)
	_crear_luz_dinamica(Vector2(878.0, 658.0), Color(1.0, 0.80, 0.38, 1.0), 235.0, 0.36, 6.2, 0.06)

	# Halos amatista en el suelo bajo las geodas y pilares del Santuario
	_crear_luz_dinamica(Vector2(925.0, 152.0), Color(0.84, 0.42, 1.0, 1.0), 230.0, 0.30, 2.8, 0.06)
	_crear_luz_dinamica(Vector2(510.0, 611.0), Color(0.84, 0.42, 1.0, 1.0), 210.0, 0.28, 2.5, 0.06)
	_crear_luz_dinamica(Vector2(419.0, 81.0), Color(0.84, 0.42, 1.0, 1.0), 210.0, 0.28, 3.1, 0.06)

	# 4 Cristales Elementales (Rojo, Verde, Azul, Morado)
	_crear_luz_dinamica(Vector2(297.0, 108.0), Color(1.0, 0.30, 0.24, 1.0), 185.0, 0.38, 3.0, 0.08)
	_crear_luz_dinamica(Vector2(689.0, 652.0), Color(0.28, 0.94, 0.46, 1.0), 185.0, 0.38, 2.7, 0.08)
	_crear_luz_dinamica(Vector2(767.0, 96.0), Color(0.26, 0.72, 1.0, 1.0), 185.0, 0.38, 3.2, 0.08)
	_crear_luz_dinamica(Vector2(1067.0, 642.0), Color(0.84, 0.38, 1.0, 1.0), 185.0, 0.40, 2.9, 0.08)

	# Cofre mágico + reja dorada
	_crear_luz_dinamica(Vector2(84.0, 663.0), Color(1.0, 0.84, 0.34, 1.0), 175.0, 0.36, 4.2, 0.07)
	_crear_luz_dinamica(Vector2(1088.0, 240.0), Color(0.86, 0.56, 1.0, 1.0), 195.0, 0.32, 2.5, 0.06)

	# Puntos de luz reales (PointLight2D) que recortan la penumbra al acercar la cámara
	_construir_puntos_luz_reales()

	# Polvo arcano zafiro-dorado flotando por el Santuario
	var polvo := GPUParticles2D.new()
	polvo.name = "PolvoArcanoSantuario"
	polvo.position = Vector2(640.0, 360.0)
	polvo.amount = 36
	polvo.lifetime = 4.6
	polvo.z_index = 4
	var g_dot := Gradient.new()
	g_dot.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g_dot.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var tex_dot := GradientTexture2D.new()
	tex_dot.gradient = g_dot
	tex_dot.width = 10
	tex_dot.height = 10
	tex_dot.fill = GradientTexture2D.FILL_RADIAL
	tex_dot.fill_from = Vector2(0.5, 0.5)
	tex_dot.fill_to = Vector2(0.5, 0.0)
	polvo.texture = tex_dot

	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(580.0, 310.0, 0.0)
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 50.0
	mat.initial_velocity_min = 6.0
	mat.initial_velocity_max = 16.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.28
	mat.scale_max = 0.65
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	grad.colors = PackedColorArray([
		Color(0.54, 0.72, 1.0, 0.0),
		Color(0.76, 0.56, 1.0, 0.54),
		Color(1.0, 0.88, 0.54, 0.0)
	])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	mat.color_ramp = gt
	polvo.process_material = mat
	add_child(polvo)


func _crear_luz_dinamica(pos: Vector2, col: Color, diametro: float, alpha_base: float, freq: float, amp: float) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	g.colors = PackedColorArray([Color(col.r, col.g, col.b, 1.0), Color(col.r, col.g, col.b, 0.30), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 96
	gt.height = 96
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var sp := Sprite2D.new()
	sp.texture = gt
	sp.position = pos
	sp.scale = Vector2(diametro / 96.0, diametro / 96.0)
	sp.modulate.a = alpha_base
	sp.z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	add_child(sp)
	_luces_pulsantes.append({"nodo": sp, "alpha": alpha_base, "freq": freq, "fase": randf() * TAU, "amp": amp})


func _obtener_textura_point_light() -> GradientTexture2D:
	if _tex_point_light != null:
		return _tex_point_light
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.68),
		Color(1.0, 1.0, 1.0, 0.22),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	_tex_point_light = GradientTexture2D.new()
	_tex_point_light.gradient = g
	_tex_point_light.width = 256
	_tex_point_light.height = 256
	_tex_point_light.fill = GradientTexture2D.FILL_RADIAL
	_tex_point_light.fill_from = Vector2(0.5, 0.5)
	_tex_point_light.fill_to = Vector2(0.5, 0.0)
	return _tex_point_light


func _anadir_point_light(padre: Node, pos_local: Vector2, col: Color, escala: float, energia: float, freq: float = 4.0, amp: float = 0.08) -> PointLight2D:
	var pl := PointLight2D.new()
	pl.texture = _obtener_textura_point_light()
	pl.texture_scale = escala
	pl.color = col
	pl.energy = energia
	pl.blend_mode = Light2D.BLEND_MODE_ADD
	pl.range_item_cull_mask = 1
	pl.position = pos_local
	padre.add_child(pl)
	_point_lights.append({
		"nodo": pl,
		"energia": energia,
		"freq": freq,
		"amp": amp,
		"fase": randf() * TAU
	})
	return pl


func _establecer_mascara_luz_recursiva(nodo: Node, mascara: int) -> void:
	if nodo is CanvasItem:
		(nodo as CanvasItem).light_mask = mascara
	for hijo in nodo.get_children():
		_establecer_mascara_luz_recursiva(hijo, mascara)


func _construir_puntos_luz_reales() -> void:
	# 1. Separamos la máscara de luz del vestido (layer 2) para que la luz del suelo (layer 1)
	# ilumine el entorno SIN quemar jamás los colores lavanda del vestido.
	if vestido != null:
		var vis_v: Node = vestido.get_node_or_null("VisualVestido")
		if vis_v != null:
			_establecer_mascara_luz_recursiva(vis_v, 2)

		# Luz ambiental del entorno alrededor del vestido (solo afecta a suelo/muros/objetos en layer 1)
		_luz_vestido = PointLight2D.new()
		_luz_vestido.name = "LuzVestidoSantuario"
		_luz_vestido.texture = _obtener_textura_point_light()
		_luz_vestido.texture_scale = 1.65
		_luz_vestido.color = Color(0.96, 0.86, 0.78, 1.0)
		_luz_vestido.energy = 0.45
		_luz_vestido.blend_mode = Light2D.BLEND_MODE_ADD
		_luz_vestido.range_item_cull_mask = 1
		vestido.add_child(_luz_vestido)

		# Luz suave dedicada exclusivamente al propio vestido (layer 2) para mantener su color fiel y nítido
		_luz_relleno_vestido = PointLight2D.new()
		_luz_relleno_vestido.name = "LuzRellenoVestido"
		_luz_relleno_vestido.texture = _obtener_textura_point_light()
		_luz_relleno_vestido.texture_scale = 0.90
		_luz_relleno_vestido.color = Color(0.94, 0.90, 0.98, 1.0)
		_luz_relleno_vestido.energy = 0.42
		_luz_relleno_vestido.blend_mode = Light2D.BLEND_MODE_ADD
		_luz_relleno_vestido.range_item_cull_mask = 2
		vestido.add_child(_luz_relleno_vestido)

	# 2. Farolas cálidas del templo (islas doradas suaves y equilibradas)
	_anadir_point_light(self, Vector2(76.0, 505.0), Color(1.0, 0.78, 0.44, 1.0), 1.38, 0.84, 5.2, 0.08)
	_anadir_point_light(self, Vector2(411.0, 652.0), Color(1.0, 0.76, 0.40, 1.0), 1.48, 0.88, 6.0, 0.09)
	_anadir_point_light(self, Vector2(554.0, 57.0), Color(1.0, 0.76, 0.40, 1.0), 1.48, 0.88, 5.5, 0.09)
	_anadir_point_light(self, Vector2(878.0, 658.0), Color(1.0, 0.76, 0.40, 1.0), 1.48, 0.88, 6.3, 0.09)

	# 3. 4 Cristales Elementales (balizas de color nítidas en la penumbra)
	_anadir_point_light(self, Vector2(297.0, 108.0), Color(1.0, 0.34, 0.26, 1.0), 1.18, 0.78, 3.0, 0.09)
	_anadir_point_light(self, Vector2(689.0, 652.0), Color(0.28, 0.94, 0.48, 1.0), 1.18, 0.78, 2.7, 0.09)
	_anadir_point_light(self, Vector2(767.0, 96.0), Color(0.28, 0.72, 1.0, 1.0), 1.18, 0.78, 3.3, 0.09)
	_anadir_point_light(self, Vector2(1067.0, 642.0), Color(0.84, 0.42, 1.0, 1.0), 1.18, 0.80, 2.9, 0.09)

	# 4. Cofre mágico, Reja dorada y Maniquí final
	_anadir_point_light(self, Vector2(84.0, 663.0), Color(1.0, 0.84, 0.38, 1.0), 1.15, 0.78, 4.1, 0.08)
	_anadir_point_light(self, Vector2(1088.0, 240.0), Color(0.86, 0.56, 1.0, 1.0), 1.25, 0.74, 2.6, 0.08)
	var maniqui_nodo: Node2D = get_node_or_null("Maniqui") as Node2D
	if maniqui_nodo != null:
		_anadir_point_light(self, maniqui_nodo.global_position, Color(1.0, 0.88, 0.52, 1.0), 1.32, 0.82, 2.8, 0.07)

	# 5. Aura inquietante del Gólem moviéndose entre sombras
	if enemigo_golem != null:
		_anadir_point_light(enemigo_golem, Vector2.ZERO, Color(0.80, 0.34, 1.0, 1.0), 1.22, 0.84, 3.8, 0.10)


func _configurar_navegacion_santuario() -> void:
	if region_navegacion == null:
		region_navegacion = NavigationRegion2D.new()
		region_navegacion.name = "NavigationRegion2D"
		add_child(region_navegacion)

	var nav_poly := NavigationPolygon.new()
	nav_poly.agent_radius = 22.0
	nav_poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_poly.parsed_collision_mask = 1
	nav_poly.source_geometry_mode = NavigationPolygon.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_poly.add_outline(PackedVector2Array([
		Vector2(38.0, 38.0),
		Vector2(1242.0, 38.0),
		Vector2(1242.0, 694.0),
		Vector2(38.0, 694.0)
	]))
	var datos_geo := NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(nav_poly, datos_geo, self)
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, datos_geo)
	region_navegacion.navigation_polygon = nav_poly

	var visor := VisorNavMeshIA.new()
	visor.name = "VisorNavMeshIA"
	visor.configurar(region_navegacion)
	add_child(visor)


func _ejecutar_entrada_santuario() -> void:
	if vestido == null or spawn_entrada == null:
		return

	var pos_final_camara := Vector2(640.0, 360.0)
	var pos_inicio_camara := Vector2(420.0, 360.0)
	var pos_umbral: Vector2 = puerta_entrada.global_position + Vector2(-42.0, 0.0) if puerta_entrada != null else spawn_entrada.global_position + Vector2(-90.0, 0.0)

	if vestido.has_method("iniciar_entrada_desde_puerta"):
		vestido.iniciar_entrada_desde_puerta()
	vestido.global_position = pos_umbral
	vestido.rotation = 0.0
	vestido.modulate.a = 0.0

	if puerta_entrada != null and puerta_entrada.has_method("preparar_abierta"):
		puerta_entrada.preparar_abierta()

	if camara != null:
		camara.global_position = pos_inicio_camara
		camara.zoom = Vector2(0.95, 0.95)

	var capa_telon := CanvasLayer.new()
	capa_telon.layer = 10
	var telon := ColorRect.new()
	telon.color = Color(0.05, 0.03, 0.11, 1.0)
	telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_telon.add_child(telon)
	add_child(capa_telon)

	var tw_telon: Tween = capa_telon.create_tween()
	tw_telon.tween_property(telon, "color:a", 0.0, 0.35)
	tw_telon.tween_callback(capa_telon.queue_free)

	var tw_entrada: Tween = create_tween()
	tw_entrada.set_parallel(true)
	tw_entrada.set_trans(Tween.TRANS_CUBIC)
	tw_entrada.set_ease(Tween.EASE_OUT)
	if camara != null:
		tw_entrada.tween_property(camara, "global_position", pos_final_camara, 0.80)
	tw_entrada.tween_property(vestido, "global_position", spawn_entrada.global_position, 0.78)
	tw_entrada.tween_property(vestido, "modulate:a", 1.0, 0.38)
	await tw_entrada.finished

	if not is_inside_tree():
		return

	if puerta_entrada != null and puerta_entrada.has_method("cerrar_puerta"):
		puerta_entrada.cerrar_puerta()

	if vestido.has_method("finalizar_entrada_desde_puerta"):
		vestido.finalizar_entrada_desde_puerta()

	# Puerta narrativa (Lore): explica el Santuario y el Gólem conectándolo con la mina de tintes
	var ruta: String = scene_file_path
	if EstadoPartida.tiene_meta_completada(ruta) and hud != null and hud.has_method("restaurar_checkpoint_meta"):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(ruta)
		hud.restaurar_checkpoint_meta(int(datos_meta.get("integridad", vestido.integridad)))
	elif EstadoPartida.es_puzzle_resuelto(ruta) and EstadoPartida.tiene_penalizacion(ruta) and hud != null and hud.has_method("mostrar_aviso_flotante"):
		var int_act: int = EstadoPartida.obtener_intentos(ruta)
		var pen: int = EstadoPartida.calcular_penalizacion_intentos(int_act)
		var extra_pen: String = (" (-%d pts)" % pen) if pen > 0 else ""
		hud.mostrar_aviso_flotante(
			"💎 Reja abierta · Intento #%d (%d%%)%s" % [int_act, vestido.integridad, extra_pen],
			"Los 4 cristales siguen activos y la reja permanece abierta. ¡Corre directo al maniquí!",
			Color(0.32, 0.76, 0.56, 1.0),
			5.4
		)
	elif EstadoPartida.tiene_penalizacion(ruta) and hud != null and hud.has_method("mostrar_aviso_respawn_penalizado"):
		hud.mostrar_aviso_respawn_penalizado(vestido.integridad, EstadoPartida.obtener_intentos(ruta))
	elif hud != null and hud.has_method("mostrar_aviso_flotante"):
		hud.mostrar_aviso_flotante(
			"💎 Santuario de los Tintes Primordiales",
			"Descifra los 3 pergaminos, despierta los 4 cristales y aprovecha el cofre (20s). Mantén [Tab] para ver todo el templo.",
			Color(0.62, 0.38, 0.96, 1.0),
			7.2
		)

	# Tras un breve vistazo general del Santuario, activamos la cámara dinámica de exploración cercana
	_crear_indicador_camara_exploracion()
	await get_tree().create_timer(0.85).timeout
	if is_inside_tree() and camara != null and camara.has_method("activar_modo_exploracion") and not EstadoPartida.tiene_meta_completada(ruta):
		camara.activar_modo_exploracion(vestido, 1.32, 0.95)


func _crear_indicador_camara_exploracion() -> void:
	if hud == null or hud.get_node_or_null("InsigniaVistaGeneral") != null:
		return
	var p := PanelContainer.new()
	p.name = "InsigniaVistaGeneral"
	p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	p.offset_left = 16.0
	p.offset_right = 336.0
	p.offset_top = -48.0
	p.offset_bottom = -14.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.11, 0.06, 0.19, 0.86)
	est.border_color = Color(0.76, 0.56, 0.98, 0.68)
	est.set_border_width_all(1)
	est.set_corner_radius_all(10)
	est.content_margin_left = 12.0
	est.content_margin_right = 12.0
	est.content_margin_top = 5.0
	est.content_margin_bottom = 5.0
	p.add_theme_stylebox_override("panel", est)

	var lbl := Label.new()
	lbl.text = "[Tab] / [V] Ver mapa (detiene movimiento)"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Segoe UI Semibold", "Trebuchet MS", "Segoe UI"])
	sf.font_weight = 700
	sf.hinting = TextServer.HINTING_LIGHT
	lbl.add_theme_font_override("font", sf)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.98, 0.94))
	p.add_child(lbl)
	hud.add_child(p)

	if camara != null and camara.has_signal("vista_mapa_cambiada"):
		camara.vista_mapa_cambiada.connect(func(activa: bool) -> void:
			if not is_instance_valid(lbl) or not is_instance_valid(est):
				return
			if activa:
				lbl.text = "VISTA DEL MAPA — Suelta [Tab] o pulsa [V] para moverte"
				lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54, 1.0))
				est.border_color = Color(0.95, 0.78, 0.42, 0.92)
			else:
				lbl.text = "[Tab] / [V] Ver mapa (detiene movimiento)"
				lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.98, 0.94))
				est.border_color = Color(0.76, 0.56, 0.98, 0.68)
		)


func _on_meta_completada(_integridad_final: int) -> void:
	if puerta_salida != null and puerta_salida.has_method("desbloquear"):
		puerta_salida.desbloquear()
	if camara != null and camara.has_method("abrir_plano_general"):
		camara.abrir_plano_general(0.90)


func _on_salida_completada() -> void:
	if hud != null and hud.has_method("mostrar_victoria"):
		hud.mostrar_victoria()
	get_tree().paused = true
