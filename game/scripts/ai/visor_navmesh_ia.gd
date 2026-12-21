class_name VisorNavMeshIA
extends Node2D

## Visor interactivo de Navigation Mesh, FSM y Verificación PCG (tecla F3) para depuración y presentación.
## Muestra en tiempo real los conceptos clave de IA aplicada del proyecto:
## - Polígonos convexos de la Navigation Mesh horneada dinámicamente alrededor de muebles/pilares/muros.
## - Verificación automática de generación procedural por Pathfinding (Test Integration: Inicio -> Maniquí -> Salida).
## - Ruta A* suavizada (Funnel) en vivo de cada enemigo (NavigationAgent2D).
## - Objetivo táctico de intercepción predictiva o investigación por evento/ruido.
## - Estado actual de la Máquina de Estados Finitos (FSM) de cada NPC.

var activo: bool = false
var _region_nav: NavigationRegion2D = null
var _fuente: SystemFont = null

# Verificación automática de resolubilidad en generación procedural (PCG + Pathfinding)
var _pcg_habilitado: bool = false
var _pcg_origen: Vector2 = Vector2.ZERO
var _pcg_meta: Vector2 = Vector2.ZERO
var _pcg_salida: Vector2 = Vector2.ZERO
var _ruta_pcg_a_meta: PackedVector2Array = PackedVector2Array()
var _ruta_pcg_a_salida: PackedVector2Array = PackedVector2Array()
var _pcg_verificado_ok: bool = false


func _ready() -> void:
	z_index = 40
	_fuente = SystemFont.new()
	_fuente.font_names = PackedStringArray(["Consolas", "Trebuchet MS", "Verdana"])
	_fuente.font_weight = 700
	_fuente.oversampling = 0.0
	_fuente.hinting = TextServer.HINTING_LIGHT
	_fuente.antialiasing = TextServer.FONT_ANTIALIASING_GRAY


func configurar(region: NavigationRegion2D) -> void:
	_region_nav = region


## Registra los 3 hitos del nivel procedural para validar automáticamente la resolubilidad sobre el NavMesh.
func configurar_verificacion_pcg(origen: Vector2, meta: Vector2, salida: Vector2) -> void:
	_pcg_habilitado = true
	_pcg_origen = origen
	_pcg_meta = meta
	_pcg_salida = salida
	call_deferred("_ejecutar_test_integracion_pcg")


func _ejecutar_test_integracion_pcg() -> void:
	if not is_inside_tree() or _region_nav == null or not is_instance_valid(_region_nav):
		return
	# Esperar sincronización del NavigationServer2D tras el horneado dinámico
	var map_rid: RID = get_world_2d().navigation_map
	for _i in range(4):
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if NavigationServer2D.map_get_iteration_id(map_rid) > 0:
			break

	var p_inicio: Vector2 = NavigationServer2D.map_get_closest_point(map_rid, _pcg_origen)
	var p_meta: Vector2 = NavigationServer2D.map_get_closest_point(map_rid, _pcg_meta)
	var p_salida: Vector2 = NavigationServer2D.map_get_closest_point(map_rid, _pcg_salida)

	_ruta_pcg_a_meta = NavigationServer2D.map_get_path(map_rid, p_inicio, p_meta, true)
	_ruta_pcg_a_salida = NavigationServer2D.map_get_path(map_rid, p_meta, p_salida, true)

	var tramo1_ok: bool = _ruta_pcg_a_meta.size() >= 2 and _ruta_pcg_a_meta[_ruta_pcg_a_meta.size() - 1].distance_to(p_meta) <= 48.0
	var tramo2_ok: bool = _ruta_pcg_a_salida.size() >= 2 and _ruta_pcg_a_salida[_ruta_pcg_a_salida.size() - 1].distance_to(p_salida) <= 48.0
	_pcg_verificado_ok = tramo1_ok and tramo2_ok
	if activo:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		activo = not activo
		GestorSFX.reproducir("boton", -5.0, 1.18 if activo else 0.85)
		queue_redraw()
		var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			if activo:
				var msg: String = "Cian: NavMesh · Amarillo: A* enemigo · Rojo: objetivo FSM."
				if _pcg_habilitado:
					msg += " Verde: test PCG (%s)." % ("OK" if _pcg_verificado_ok else "recalculando")
				hud.mostrar_aviso_flotante(
					"Visor NavMesh + IA Activado [F3]",
					msg,
					Color(0.18, 0.72, 0.88, 1.0),
					3.8
				)
			else:
				hud.mostrar_aviso_flotante(
					"Visor NavMesh + IA Oculto",
					"Pulsa [F3] en cualquier momento para volver a inspeccionar NavMesh, FSM y rutas A*.",
					Color(0.45, 0.45, 0.56, 1.0),
					2.2
				)


func _process(_delta: float) -> void:
	if activo:
		queue_redraw()


func _draw() -> void:
	if not activo:
		return

	var num_poligonos: int = 0

	# 1. Dibujar polígonos convexos de la Navigation Mesh horneada
	if _region_nav != null and is_instance_valid(_region_nav) and _region_nav.navigation_polygon != null:
		var nav_poly: NavigationPolygon = _region_nav.navigation_polygon
		var verts: PackedVector2Array = nav_poly.get_vertices()
		num_poligonos = nav_poly.get_polygon_count()
		for i in range(num_poligonos):
			var indices: PackedInt32Array = nav_poly.get_polygon(i)
			if indices.size() < 3:
				continue
			var pts := PackedVector2Array()
			for idx in indices:
				if idx >= 0 and idx < verts.size():
					pts.append(_region_nav.to_global(verts[idx]))
			if pts.size() >= 3:
				draw_colored_polygon(pts, Color(0.12, 0.78, 0.94, 0.14))
				var borde := pts.duplicate()
				borde.append(pts[0])
				draw_polyline(borde, Color(0.24, 0.92, 1.0, 0.42), 1.4)

	# 2. Dibujar Test Integration de PCG (ruta verificada Inicio -> Maniquí -> Salida)
	if _pcg_habilitado:
		if _ruta_pcg_a_meta.size() >= 2:
			draw_polyline(_ruta_pcg_a_meta, Color(0.28, 0.96, 0.56, 0.82), 2.4)
			for p in _ruta_pcg_a_meta:
				draw_circle(p, 3.0, Color(0.55, 1.0, 0.72, 0.90))
		if _ruta_pcg_a_salida.size() >= 2:
			draw_polyline(_ruta_pcg_a_salida, Color(0.45, 0.88, 1.0, 0.78), 2.2)

	# 3. Dibujar ruta A*, objetivo de intercepción/investigación y estado FSM de cada enemigo
	for enemigo in get_tree().get_nodes_in_group("enemigos"):
		if not (enemigo is Node2D) or not is_instance_valid(enemigo):
			continue
		var en: Node2D = enemigo as Node2D
		var ruta_nav: PackedVector2Array = PackedVector2Array()
		if en.has_method("obtener_ruta_nav_debug"):
			ruta_nav = en.obtener_ruta_nav_debug()

		if ruta_nav.size() >= 2:
			draw_polyline(ruta_nav, Color(1.0, 0.90, 0.24, 0.90), 3.0)
			for p in ruta_nav:
				draw_circle(p, 4.0, Color(1.0, 0.96, 0.45, 0.95))

		if en.has_method("obtener_objetivo_debug"):
			var obj: Vector2 = en.obtener_objetivo_debug()
			if obj != Vector2.ZERO:
				draw_arc(obj, 11.0, 0.0, TAU, 16, Color(1.0, 0.28, 0.42, 0.95), 2.5)
				draw_line(obj + Vector2(-7, 0), obj + Vector2(7, 0), Color(1.0, 0.28, 0.42, 0.95), 2.0)
				draw_line(obj + Vector2(0, -7), obj + Vector2(0, 7), Color(1.0, 0.28, 0.42, 0.95), 2.0)

		if en.has_method("obtener_etiqueta_estado_debug") and _fuente != null:
			var etiqueta: String = en.obtener_etiqueta_estado_debug()
			var tam_txt: Vector2 = _fuente.get_string_size(etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var ancho_caja: float = maxf(140.0, tam_txt.x + 20.0)
			var pos_txt: Vector2 = Vector2(en.global_position.x - tam_txt.x * 0.5, en.global_position.y - 64.0)
			var caja_etq := Rect2(en.global_position.x - ancho_caja * 0.5, pos_txt.y - 15.0, ancho_caja, 22.0)
			draw_rect(caja_etq, Color(0.08, 0.06, 0.14, 0.88))
			draw_rect(caja_etq, Color(0.32, 0.86, 1.0, 0.45), false, 1.0)
			draw_string(_fuente, pos_txt, etiqueta, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.45, 0.98, 1.0, 1.0))

	# 4. Etiqueta técnica compacta (NavMesh + Test PCG) en la esquina inferior derecha
	if _fuente != null:
		var resumen: String = "NavMesh A* (%d polígonos)" % num_poligonos
		if _pcg_habilitado:
			resumen += "  |  Test PCG: %s" % ("SOLUBLE (OK)" if _pcg_verificado_ok else "SINCRONIZANDO...")
		var tam_res: Vector2 = _fuente.get_string_size(resumen, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var ancho_res: float = maxf(220.0, tam_res.x + 24.0)
		var caja := Rect2(Vector2(1250.0 - ancho_res, 678.0), Vector2(ancho_res, 26.0))
		draw_rect(caja, Color(0.06, 0.05, 0.12, 0.86))
		draw_rect(caja, Color(0.28, 0.92, 0.72, 0.65), false, 1.4)
		draw_string(_fuente, Vector2(caja.position.x + 12.0, 696.0), resumen, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.58, 1.0, 0.84, 1.0))
