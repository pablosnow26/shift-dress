extends Node2D

## Nivel 5 · Backstage & Tintorería de la Gran Gala.
## Escenario orgánico dividido en núcleos conectados por tuberías de latón (caldera -> prensas/vapor)
## y cableado eléctrico (consola de regidor -> focos), con recorrido vivo entre entrada y escenario.

const NUMERO_NIVEL: int = 5
const COLUMNAS_MAPA: int = 40
const FILAS_MAPA: int = 23

@onready var suelo: TileMapLayer = $Suelo
@onready var paredes: TileMapLayer = $Paredes
@onready var nav_region: NavigationRegion2D = $NavigationRegion2D
@onready var vestido: CharacterBody2D = $Vestido
@onready var camara: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUD
@onready var puerta_entrada: Node2D = $PuertaEntrada
@onready var spawn_entrada: Marker2D = $SpawnEntrada
@onready var maniqui_area: Area2D = $Maniqui/Area2D
@onready var puerta_salida: Node2D = $PuertaSalida
@onready var destino_salida_camara: Marker2D = $DestinoSalidaCamara


func _ready() -> void:
	GestorMusica.reproducir("backstage")

	_construir_tiles_backstage()
	_agregar_conectores_suelo_backstage()
	_agregar_apliques_luz_backstage()
	PulidoVisualEscena.aplicar(self, "backstage")

	if camara != null:
		camara.zoom = Vector2(0.95, 0.95)
		if "limites_tienda" in camara:
			camara.limites_tienda = Rect2i(0, 0, 1280, 720)

	if puerta_salida != null:
		if destino_salida_camara != null:
			puerta_salida.destino_camara = destino_salida_camara
		if camara != null and puerta_salida.has_signal("puerta_abierta"):
			puerta_salida.puerta_abierta.connect(camara.mover_a_habitacion)
		if hud != null and puerta_salida.has_signal("salida_completada") and hud.has_method("mostrar_victoria"):
			puerta_salida.salida_completada.connect(func() -> void: hud.mostrar_victoria())

	if maniqui_area != null and maniqui_area.has_signal("meta_completada"):
		maniqui_area.meta_completada.connect(_on_maniqui_meta_completada)

	_restaurar_checkpoints_si_aplica()
	call_deferred("_configurar_navegacion_backstage")
	_animar_entrada_desde_puerta()


func _construir_tiles_backstage() -> void:
	if suelo != null:
		suelo.clear()
		for y in range(1, FILAS_MAPA - 1):
			for x in range(1, COLUMNAS_MAPA - 1):
				var atlas_coord: Vector2i
				if x >= 33:
					# Ala VIP del escenario: alfombra carmesí continua con borde dorado junto al arco
					atlas_coord = Vector2i(2, 3) if x == 33 else Vector2i((x + y) % 2, 3)
				elif x >= 19 and x <= 31 and y >= 1 and y <= 5:
					# Zona Lavandería Norte-Este: pizarra ciruela y piedra cálida sobria
					atlas_coord = Vector2i((x + y) % 4, 2)
				elif x >= 19 and x <= 31 and y == 6:
					# Cenefa de latón separando lavandería de tarima
					atlas_coord = Vector2i(3, 3)
				else:
					# Tarima principal de nogal teatral
					atlas_coord = Vector2i((x * 3 + y) % 4, (x + y) % 2)
				suelo.set_cell(Vector2i(x, y), 0, atlas_coord)

	if paredes != null:
		paredes.clear()
		# Perímetro
		for x in range(COLUMNAS_MAPA):
			paredes.set_cell(Vector2i(x, 0), 0, Vector2i(x % 4, 0))
			paredes.set_cell(Vector2i(x, FILAS_MAPA - 1), 0, Vector2i(x % 4, 3))
		for y in range(1, FILAS_MAPA - 1):
			var coord_izq: Vector2i = Vector2i(y % 4, 1 if y % 3 == 0 else 3)
			var coord_der: Vector2i = Vector2i((y + 1) % 4, 1 if y % 3 == 0 else 3)
			paredes.set_cell(Vector2i(0, y), 0, coord_izq)
			paredes.set_cell(Vector2i(COLUMNAS_MAPA - 1, y), 0, coord_der)

		# Tabique sutil de camerino sur-oeste (x = 8, y = 16..21) creando rincón íntimo para el Tocador
		for y in range(16, FILAS_MAPA - 1):
			paredes.set_cell(Vector2i(8, y), 0, Vector2i(y % 4, 2 if y == 16 else 3))

		# Tabique divisor de la zona de lavandería (x = 18, y = 1..5)
		for y in range(1, 6):
			paredes.set_cell(Vector2i(18, y), 0, Vector2i(y % 4, 1 if y == 2 else 3))

		# Arco teatral con cortinaje carmesí hacia el Ala Escenario VIP (x = 32)
		for y in range(1, 8):
			paredes.set_cell(Vector2i(32, y), 0, Vector2i(y % 4, 2 if y >= 6 else 3))
		for y in range(15, FILAS_MAPA - 1):
			paredes.set_cell(Vector2i(32, y), 0, Vector2i(y % 4, 2 if y <= 16 else 3))


func _agregar_conectores_suelo_backstage() -> void:
	## Dibuja tuberías de vapor en el suelo (Caldera -> Rejillas/Prensas)
	## y cables de iluminación (Consola Regidor -> Focos) para cohesionar orgánicamente la sala.
	var capa := Node2D.new()
	capa.name = "ConectoresBackstage"
	capa.z_index = 0
	add_child(capa)
	move_child(capa, suelo.get_index() + 1)

	var rutas_tuberia: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(325, 195), Vector2(385, 195), Vector2(385, 285)]),
		PackedVector2Array([Vector2(385, 285), Vector2(465, 285), Vector2(465, 380)]),
		PackedVector2Array([Vector2(465, 380), Vector2(645, 380), Vector2(645, 365)]),
		PackedVector2Array([Vector2(645, 365), Vector2(795, 365), Vector2(795, 375)]),
		PackedVector2Array([Vector2(795, 375), Vector2(920, 375), Vector2(920, 455)])
	]
	for pts in rutas_tuberia:
		var sombra := Line2D.new()
		sombra.points = pts
		sombra.width = 7.0
		sombra.default_color = Color(0.24, 0.14, 0.12, 0.72)
		sombra.joint_mode = Line2D.LINE_JOINT_BEVEL
		capa.add_child(sombra)

		var tubo := Line2D.new()
		tubo.points = pts
		tubo.width = 4.0
		tubo.default_color = Color(0.76, 0.56, 0.24, 0.85)
		tubo.joint_mode = Line2D.LINE_JOINT_BEVEL
		capa.add_child(tubo)

	var rutas_cables: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(965, 315), Vector2(965, 255), Vector2(950, 225)]),
		PackedVector2Array([Vector2(965, 315), Vector2(1015, 315), Vector2(1015, 290), Vector2(1085, 290), Vector2(1085, 198)])
	]
	for pts_c in rutas_cables:
		var cable := Line2D.new()
		cable.points = pts_c
		cable.width = 3.5
		cable.default_color = Color(0.16, 0.10, 0.15, 0.82)
		cable.joint_mode = Line2D.LINE_JOINT_ROUND
		capa.add_child(cable)


func _agregar_apliques_luz_backstage() -> void:
	var contenedor := Node2D.new()
	contenedor.name = "ApliquesTeatro"
	contenedor.z_index = 1
	add_child(contenedor)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.88, 0.56, 0.32),
		Color(0.96, 0.62, 0.28, 0.13),
		Color(0.92, 0.45, 0.20, 0.0)
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 188
	tex.height = 188
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)

	var puntos_luz: Array[Vector2] = [
		Vector2(114.0, 560.0),  # Tocador camerino
		Vector2(325.0, 185.0),  # Caldera vapor
		Vector2(800.0, 96.0),   # Lavadora tintorería
		Vector2(645.0, 365.0),  # Hub central
		Vector2(955.0, 295.0),  # Zona regidor y foco
		Vector2(1152.0, 165.0)  # Maniquí VIP escenario
	]
	for p in puntos_luz:
		var halo := Sprite2D.new()
		halo.position = p
		halo.texture = tex
		halo.modulate = Color(1.0, 0.94, 0.82, 0.88)
		contenedor.add_child(halo)


func _restaurar_checkpoints_si_aplica() -> void:
	var ruta: String = scene_file_path
	if EstadoPartida.pendiente_iris_entrada:
		EstadoPartida.pendiente_iris_entrada = false
	elif EstadoPartida.tiene_penalizacion(ruta) and hud != null and hud.has_method("mostrar_aviso_respawn_penalizado"):
		var integridad_actual: int = vestido.integridad if (vestido != null and "integridad" in vestido) else 100
		hud.mostrar_aviso_respawn_penalizado(integridad_actual, EstadoPartida.obtener_intentos(ruta))

	if EstadoPartida.tiene_meta_completada(ruta):
		var datos_meta: Dictionary = EstadoPartida.obtener_datos_meta(ruta)
		if maniqui_area != null and maniqui_area.has_method("restaurar_como_completado"):
			maniqui_area.restaurar_como_completado(datos_meta.get("textura", null))
		if puerta_salida != null and puerta_salida.has_method("desbloquear"):
			puerta_salida.desbloquear()
		if hud != null and hud.has_method("restaurar_checkpoint_meta"):
			hud.restaurar_checkpoint_meta(int(datos_meta.get("integridad", 100)))


func _configurar_navegacion_backstage() -> void:
	if nav_region == null:
		return

	var nav_poly := NavigationPolygon.new()
	nav_poly.agent_radius = 20.0
	nav_poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_poly.parsed_collision_mask = 1
	nav_poly.source_geometry_mode = NavigationPolygon.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_poly.add_outline(PackedVector2Array([
		Vector2(38.0, 38.0),
		Vector2(1242.0, 38.0),
		Vector2(1242.0, 682.0),
		Vector2(38.0, 682.0)
	]))

	var source_data := NavigationMeshSourceGeometryData2D.new()
	NavigationServer2D.parse_source_geometry_data(nav_poly, source_data, self)
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, source_data)
	nav_region.navigation_polygon = nav_poly

	var visor := VisorNavMeshIA.new()
	visor.name = "VisorNavMeshIA"
	visor.configurar(nav_region)
	add_child(visor)


func _animar_entrada_desde_puerta() -> void:
	if vestido == null or puerta_entrada == null or spawn_entrada == null:
		return

	if puerta_entrada.has_method("preparar_abierta"):
		puerta_entrada.preparar_abierta()
	if vestido.has_method("iniciar_entrada_desde_puerta"):
		vestido.iniciar_entrada_desde_puerta()

	vestido.global_position = puerta_entrada.global_position + Vector2(-10.0, 0.0)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(vestido, "global_position", spawn_entrada.global_position, 0.56)
	tw.tween_callback(func() -> void:
		if puerta_entrada != null and puerta_entrada.has_method("cerrar_puerta"):
			puerta_entrada.cerrar_puerta()
		if vestido != null and vestido.has_method("finalizar_entrada_desde_puerta"):
			vestido.finalizar_entrada_desde_puerta()
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			hud.mostrar_aviso_flotante(
				"✦ Backstage de la Gran Gala",
				"Ábrete paso entre calderas, cintas y bastidores, esquiva la aspiradora y viste el maniquí VIP.",
				Color(0.86, 0.34, 0.42, 1.0),
				4.8
			)
	)


func _on_maniqui_meta_completada(_integridad_final: int) -> void:
	if puerta_salida != null and puerta_salida.has_method("desbloquear"):
		puerta_salida.desbloquear()
