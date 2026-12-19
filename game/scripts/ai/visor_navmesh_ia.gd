class_name VisorNavMeshIA
extends Node2D

## Visor interactivo de Navigation Mesh e IA (tecla F3) para depuración y presentación de la Game Jam.
## Muestra en tiempo real:
## - Polígonos de la Navigation Mesh horneada dinámicamente alrededor de muebles/pilares/muros.
## - Ruta A* actual de cada enemigo (NavigationAgent2D).
## - Punto objetivo de intercepción predictiva o investigación por ruido/cristal.
## - Estado actual de la máquina de estados (PATRULLA / INVESTIGANDO / INTERCEPTANDO / CARGANDO).

var activo: bool = false
var _region_nav: NavigationRegion2D = null
var _fuente: SystemFont = null


func _ready() -> void:
	z_index = 40
	_fuente = SystemFont.new()
	_fuente.font_names = PackedStringArray(["Consolas", "Trebuchet MS", "Verdana"])
	_fuente.font_weight = 700


func configurar(region: NavigationRegion2D) -> void:
	_region_nav = region


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		activo = not activo
		GestorSFX.reproducir("boton", -5.0, 1.18 if activo else 0.85)
		queue_redraw()
		var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			if activo:
				hud.mostrar_aviso_flotante(
					"🧠 Visor NavMesh + IA Activado [F3]",
					"Cian: malla navegable horneada · Amarillo: ruta A* en vivo · Rojo: intercepción/investigación.",
					Color(0.18, 0.72, 0.88, 1.0),
					3.5
				)
			else:
				hud.mostrar_aviso_flotante(
					"🧠 Visor NavMesh + IA Oculto",
					"Pulsa [F3] en cualquier momento para volver a inspeccionar las rutas A* de la IA.",
					Color(0.45, 0.45, 0.56, 1.0),
					2.2
				)


func _process(_delta: float) -> void:
	if activo:
		queue_redraw()


func _draw() -> void:
	if not activo:
		return

	# 1. Dibujar polígonos de la Navigation Mesh horneada
	if _region_nav != null and is_instance_valid(_region_nav) and _region_nav.navigation_polygon != null:
		var nav_poly: NavigationPolygon = _region_nav.navigation_polygon
		var verts: PackedVector2Array = nav_poly.get_vertices()
		var poly_count: int = nav_poly.get_polygon_count()
		for i in range(poly_count):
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

	# 2. Dibujar ruta A*, objetivo de intercepción/investigación y estado FSM de cada enemigo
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
			var pos_txt: Vector2 = en.global_position + Vector2(-84.0, -64.0)
			draw_rect(Rect2(pos_txt + Vector2(-6, -15), Vector2(180, 22)), Color(0.08, 0.06, 0.14, 0.85))
			draw_string(_fuente, pos_txt, etiqueta, HORIZONTAL_ALIGNMENT_LEFT, 172.0, 12, Color(0.45, 0.98, 1.0, 1.0))
