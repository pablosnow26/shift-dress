extends Node2D

## Nivel 3 — Zona 2: Las Cavernas de Tintes (Galería de los Pinchos).
## - Suelo empedrado (suelo_caverna_atlas_32.png) y paredes rocosas esculpidas (pared_caverna_32.png) en TileMapLayer.
## - Props 16-bit de caverna de tintes (geodas amatista, pilares con musgo, barriles de pigmento violeta,
##   faroles mineros con luz parpadeante, arco de entrada y alfombra encantada de patrulla).
## - Enemigo IA nuevo: Segurata con Linterna y Táser Eléctrico (EnemigoTaser) con malla de navegación.
## - Generación procedural coherente + persistencia de jabones/limpieza y checkpoint de maniquí.

@export var activar_generacion_procedural: bool = true
@export var cantidad_jabones_procedurales: int = 2

@onready var suelo: TileMapLayer = get_node_or_null("Suelo")
@onready var paredes: TileMapLayer = get_node_or_null("Paredes")
@onready var vestido: Node2D = $Vestido
@onready var puerta_entrada: Node2D = get_node_or_null("PuertaEntrada")
@onready var spawn_entrada: Marker2D = $SpawnEntrada
@onready var camara: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUD
@onready var maniqui: Node2D = get_node_or_null("Maniqui")
@onready var maniqui_area: Area2D = get_node_or_null("Maniqui/Area2D")
@onready var limpieza: Node2D = get_node_or_null("Limpieza")
@onready var contenedor_pinchos: Node2D = get_node_or_null("Pinchos")
@onready var puerta_salida: Node2D = get_node_or_null("PuertaSalida")
@onready var destino_salida_camara: Marker2D = get_node_or_null("DestinoSalidaCamara")
@onready var region_navegacion: NavigationRegion2D = get_node_or_null("NavigationRegion2D")
@onready var enemigo: Node = get_node_or_null("EnemigoTaser") if has_node("EnemigoTaser") else get_node_or_null("EnemigoGuardian")
@onready var punto_a: Marker2D = get_node_or_null("PuntoA")
@onready var punto_b: Marker2D = get_node_or_null("PuntoB")

var _luces_pulsantes: Array[Dictionary] = []
var _tiempo_luz: float = 0.0


func _ready() -> void:
	GestorMusica.reproducir("caverna", -10.5, 0.95)
	_poblar_tilemaps_caverna_si_vacios()
	_construir_transicion_bordes_roca()
	_construir_iluminacion_y_polvo_caverna()
	_construir_secreto_geoda_purpura()

	if puerta_entrada != null:
		puerta_entrada.modulate = Color(0.96, 0.94, 0.98, 1.0)

	if puerta_salida != null and destino_salida_camara != null:
		puerta_salida.destino_camara = destino_salida_camara

	# 1. Distribución procedural coherente ANTES de hornear la navegación
	if activar_generacion_procedural and spawn_entrada != null:
		var semilla_nivel: int = EstadoPartida.obtener_o_crear_semilla(scene_file_path)
		GeneradorProceduralCaverna.aplicar_a_nivel(
			self,
			spawn_entrada.global_position,
			maniqui,
			limpieza,
			puerta_salida,
			contenedor_pinchos,
			cantidad_jabones_procedurales,
			semilla_nivel
		)

	# 2. Hornear malla de navegación alrededor de geodas, pilares y barriles
	_configurar_navegacion_caverna()
	PulidoVisualEscena.aplicar(self, "caverna")

	if enemigo != null:
		if punto_a != null:
			enemigo.punto_a = punto_a
		if punto_b != null:
			enemigo.punto_b = punto_b

	if puerta_salida != null:
		if camara != null and camara.has_method("mover_a_habitacion"):
			puerta_salida.puerta_abierta.connect(camara.mover_a_habitacion)
		puerta_salida.salida_completada.connect(_on_salida_completada)

	if maniqui_area != null and maniqui_area.has_signal("meta_completada"):
		maniqui_area.meta_completada.connect(_on_meta_completada)

	# Restaurar checkpoint de maniquí si el jugador ya lo vistió antes de morir
	if EstadoPartida.tiene_meta_completada(scene_file_path):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(scene_file_path)
		if maniqui_area != null and maniqui_area.has_method("restaurar_como_completado"):
			maniqui_area.restaurar_como_completado(datos_meta.get("textura", null))
		if puerta_salida != null and puerta_salida.has_method("desbloquear"):
			puerta_salida.desbloquear()

	call_deferred("_ejecutar_entrada_desde_ascensor")


func _process(delta: float) -> void:
	_tiempo_luz += delta
	for item in _luces_pulsantes:
		var sp: Sprite2D = item["nodo"] as Sprite2D
		if sp == null or not is_instance_valid(sp):
			continue
		sp.modulate.a = clampf(float(item["alpha"]) + sin(_tiempo_luz * float(item["freq"]) + float(item["fase"])) * float(item["amp"]), 0.08, 1.0)


## Rellena automáticamente el suelo empedrado y el perímetro de paredes rocosas si no han sido pintados a mano
func _poblar_tilemaps_caverna_si_vacios() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3032026

	if suelo != null and suelo.get_used_cells().is_empty():
		for x in range(40):
			for y in range(23):
				var tx: int = rng.randi_range(0, 3)
				var ty: int = rng.randi_range(0, 3)
				suelo.set_cell(Vector2i(x, y), 0, Vector2i(tx, ty))

	if paredes != null and paredes.get_used_cells().is_empty():
		for x in range(40):
			paredes.set_cell(Vector2i(x, 0), 0, Vector2i(x % 4, 0))
			paredes.set_cell(Vector2i(x, 22), 0, Vector2i(x % 4, 3))
		for y in range(1, 22):
			paredes.set_cell(Vector2i(0, y), 0, Vector2i(0, y % 4))
			paredes.set_cell(Vector2i(39, y), 0, Vector2i(3, y % 4))


## Suaviza la unión entre las paredes rocosas perimetrales y el suelo empedrado
## con sombras degradadas naturales y pequeñas piedras/cristales en el borde interior
func _construir_transicion_bordes_roca() -> void:
	var cont := Node2D.new()
	cont.name = "TransicionBordesCaverna"
	cont.z_index = 0
	add_child(cont)

	# 4 sombras interiores suaves difuminadas hacia el centro de la caverna
	var color_sombra := Color(0.18, 0.08, 0.14, 0.58)
	_crear_sombra_borde(cont, Vector2(640.0, 48.0), Vector2(1216.0, 34.0), 0.0, color_sombra)
	_crear_sombra_borde(cont, Vector2(640.0, 688.0), Vector2(1216.0, 34.0), PI, color_sombra)
	_crear_sombra_borde(cont, Vector2(48.0, 368.0), Vector2(656.0, 34.0), -PI * 0.5, color_sombra)
	_crear_sombra_borde(cont, Vector2(1232.0, 368.0), Vector2(656.0, 34.0), PI * 0.5, color_sombra)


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


## Añade luces cálidas parpadeantes en los faroles mineros, halos amatista en geodas y polvo brillante flotante
func _construir_iluminacion_y_polvo_caverna() -> void:
	# Halos cálidos en los 3 faroles mineros y en la boca del montacargas
	_crear_luz_dinamica(Vector2(78.0, 505.0), Color(1.0, 0.80, 0.42, 1.0), 230.0, 0.34, 5.2, 0.05)
	_crear_luz_dinamica(Vector2(178.0, 396.0), Color(1.0, 0.78, 0.36, 1.0), 220.0, 0.32, 6.1, 0.06)
	_crear_luz_dinamica(Vector2(640.0, 76.0), Color(1.0, 0.78, 0.36, 1.0), 220.0, 0.32, 5.6, 0.06)
	_crear_luz_dinamica(Vector2(640.0, 636.0), Color(1.0, 0.78, 0.36, 1.0), 220.0, 0.32, 6.4, 0.06)

	# Resplandores amatista mágicos sobre geodas y pilares de cristal
	_crear_luz_dinamica(Vector2(320.0, 220.0), Color(0.84, 0.40, 1.0, 1.0), 240.0, 0.30, 2.7, 0.07)
	_crear_luz_dinamica(Vector2(965.0, 220.0), Color(0.84, 0.40, 1.0, 1.0), 240.0, 0.30, 3.0, 0.07)
	_crear_luz_dinamica(Vector2(345.0, 515.0), Color(0.84, 0.40, 1.0, 1.0), 200.0, 0.28, 2.4, 0.06)
	_crear_luz_dinamica(Vector2(945.0, 505.0), Color(0.84, 0.40, 1.0, 1.0), 200.0, 0.28, 2.9, 0.06)

	# Partículas flotantes de polvo de amatista en la caverna
	var polvo := GPUParticles2D.new()
	polvo.name = "PolvoCristalesCaverna"
	polvo.position = Vector2(640.0, 360.0)
	polvo.amount = 34
	polvo.lifetime = 4.4
	polvo.z_index = 4

	var g_dot := Gradient.new()
	g_dot.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g_dot.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.58), Color(1, 1, 1, 0)])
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
	mat.direction = Vector3(0.18, -1.0, 0.0)
	mat.spread = 45.0
	mat.initial_velocity_min = 6.0
	mat.initial_velocity_max = 18.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.26
	mat.scale_max = 0.68
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(0.88, 0.56, 1.0, 0.0),
		Color(0.88, 0.56, 1.0, 0.52),
		Color(1.0, 0.88, 0.68, 0.0)
	])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	mat.color_ramp = gt
	polvo.process_material = mat
	add_child(polvo)


func _crear_luz_dinamica(pos: Vector2, col: Color, diametro: float, alpha_base: float, freq: float, amp: float) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	g.colors = PackedColorArray([
		Color(col.r, col.g, col.b, 1.0),
		Color(col.r, col.g, col.b, 0.30),
		Color(col.r, col.g, col.b, 0.0)
	])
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
	_luces_pulsantes.append({
		"nodo": sp,
		"alpha": alpha_base,
		"freq": freq,
		"fase": randf() * TAU,
		"amp": amp
	})


## Añade el Easter Egg secreto de las Cavernas sobre la geoda amatista noroeste (La Púrpura Eterna)
func _construir_secreto_geoda_purpura() -> void:
	if get_node_or_null("GeodaSecreta") != null:
		return
	var spr_geoda: Sprite2D = get_node_or_null("MobiliarioCaverna/SpriteGeodaOeste") as Sprite2D
	var pos_geoda: Vector2 = spr_geoda.global_position if spr_geoda != null else Vector2(320.0, 220.0)
	var secreta := GeodaSecreta.new()
	secreta.name = "GeodaSecreta"
	secreta.position = pos_geoda
	secreta.sprite_geoda = spr_geoda
	add_child(secreta)


## Genera el polígono navegable de la caverna recortando geodas, pilares y barriles
func _configurar_navegacion_caverna() -> void:
	if region_navegacion == null:
		region_navegacion = NavigationRegion2D.new()
		region_navegacion.name = "NavigationRegion2D"
		add_child(region_navegacion)

	var nav_poly := NavigationPolygon.new()
	nav_poly.agent_radius = 20.0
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
	if activar_generacion_procedural and spawn_entrada != null and maniqui_area != null and puerta_salida != null:
		visor.configurar_verificacion_pcg(
			spawn_entrada.global_position,
			maniqui_area.global_position,
			puerta_salida.global_position
		)


## Entrada fluida desde la galería del montacargas en la pared izquierda
func _ejecutar_entrada_desde_ascensor() -> void:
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
	telon.color = Color(0.06, 0.03, 0.09, 1.0)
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

	var ruta: String = scene_file_path
	if EstadoPartida.tiene_meta_completada(ruta) and hud != null and hud.has_method("restaurar_checkpoint_meta"):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(ruta)
		hud.restaurar_checkpoint_meta(int(datos_meta.get("integridad", vestido.integridad)))
	elif EstadoPartida.tiene_penalizacion(ruta) and hud != null and hud.has_method("mostrar_aviso_respawn_penalizado"):
		hud.mostrar_aviso_respawn_penalizado(vestido.integridad, EstadoPartida.obtener_intentos(ruta))


func _on_meta_completada(_integridad_final: int) -> void:
	if puerta_salida != null and puerta_salida.has_method("desbloquear"):
		puerta_salida.desbloquear()


func _on_salida_completada() -> void:
	if hud != null and hud.has_method("mostrar_victoria"):
		hud.mostrar_victoria()
	get_tree().paused = true
