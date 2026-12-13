class_name GeneradorProceduralCaverna
extends RefCounted

## Generador procedural coherente para Zona 2 (Nivel 3 — Las Cavernas de Tintes):
## - Ancla Maniquí y Barreño de Lavado contra muros/nichos rocosos en zonas separadas.
## - Si la esquina noreste queda libre, la decora con un pilar de cristal amatista luminoso.
## - Respeta el circuito central de patrulla del Segurata alrededor de la alfombra encantada.
## - Coloca 2 Frascos de Agua de Manantial persistentes (1 Oeste + 1 Este, respetando EstadoPartida)
##   y hasta 6 pinchos distribuidos por cuadrantes verificados con intersect_shape físico real.

const ESCENA_MANANTIAL: PackedScene = preload("res://scenes/interactables/frasco_manantial.tscn")
const TEX_PILAR_CRISTAL: Texture2D = preload("res://assets/textures/nivel_3_caverna/mobiliario/pilar_cristal.png")


static func aplicar_a_nivel(
	nivel: Node2D,
	pos_entrada: Vector2,
	maniqui: Node2D,
	limpieza: Node2D,
	puerta_salida: Node2D,
	contenedor_pinchos: Node2D,
	cantidad_jabones: int = 2,
	semilla: int = -1
) -> void:
	var rng := RandomNumberGenerator.new()
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()

	var espacio: PhysicsDirectSpaceState2D = nivel.get_world_2d().direct_space_state
	var excluidos_fisica: Array[RID] = _recoger_rids_dinamicos(maniqui, limpieza, puerta_salida)
	var puntos_ocupados: Array[Vector2] = [pos_entrada]
	var esquina_ne_ocupada: bool = false

	# 1. MANIQUÍ OBJETIVO (nicho rocoso lejano a la entrada del ascensor)
	var candidatos_maniqui: Array[Dictionary] = [
		{"pos": Vector2(1176.0, 126.0), "zona": "noreste"},
		{"pos": Vector2(1188.0, 365.0), "zona": "este_centro"},
		{"pos": Vector2(968.0, 616.0), "zona": "sureste"}
	]
	var maniqui_elegido: Dictionary = candidatos_maniqui[rng.randi_range(0, candidatos_maniqui.size() - 1)]
	var pos_maniqui: Vector2 = maniqui_elegido["pos"]
	var zona_maniqui: String = String(maniqui_elegido["zona"])
	if zona_maniqui == "noreste":
		esquina_ne_ocupada = true
	if maniqui != null:
		maniqui.global_position = pos_maniqui
	puntos_ocupados.append(pos_maniqui)

	# 2. PUERTA DE SALIDA (pared derecha o pared inferior, con distancia segura al maniquí)
	var candidatos_puerta: Array[Dictionary] = [
		{"pos": Vector2(1248.0, 505.0), "rot": 0.0, "dir": Vector2.RIGHT, "cam": Vector2(860.0, 360.0)},
		{"pos": Vector2(1248.0, 226.0), "rot": 0.0, "dir": Vector2.RIGHT, "cam": Vector2(860.0, 360.0)},
		{"pos": Vector2(315.0, 688.0), "rot": PI * 0.5, "dir": Vector2.DOWN, "cam": Vector2(640.0, 520.0)},
		{"pos": Vector2(775.0, 688.0), "rot": PI * 0.5, "dir": Vector2.DOWN, "cam": Vector2(640.0, 520.0)}
	]
	var puertas_validas: Array[Dictionary] = []
	for cand: Dictionary in candidatos_puerta:
		var pos_p: Vector2 = cand["pos"]
		if pos_p.distance_to(pos_maniqui) >= 145.0 and pos_p.distance_to(pos_entrada) >= 220.0:
			puertas_validas.append(cand)
	if puertas_validas.is_empty():
		puertas_validas = [candidatos_puerta[0]]

	var puerta_elegida: Dictionary = puertas_validas[rng.randi_range(0, puertas_validas.size() - 1)]
	if puerta_salida != null and puerta_salida.has_method("configurar_en_pared"):
		puerta_salida.configurar_en_pared(
			puerta_elegida["pos"],
			float(puerta_elegida["rot"]),
			puerta_elegida["dir"],
			puerta_elegida["cam"]
		)
	puntos_ocupados.append(puerta_elegida["pos"])

	# 3. ESTACIÓN DE LIMPIEZA (anclada en nicho distinto al maniquí)
	var candidatos_limpieza: Array[Dictionary] = [
		{"pos": Vector2(215.0, 108.0), "zona": "noroeste"},
		{"pos": Vector2(1176.0, 118.0), "zona": "noreste"},
		{"pos": Vector2(968.0, 616.0), "zona": "sureste"},
		{"pos": Vector2(1188.0, 365.0), "zona": "este_centro"}
	]
	var limpiezas_validas: Array[Dictionary] = []
	for cand: Dictionary in candidatos_limpieza:
		var p: Vector2 = cand["pos"]
		if String(cand["zona"]) != zona_maniqui and _esta_despejado(p, puntos_ocupados, 160.0):
			limpiezas_validas.append(cand)

	if not limpiezas_validas.is_empty() and limpieza != null:
		var limp_elegida: Dictionary = limpiezas_validas[rng.randi_range(0, limpiezas_validas.size() - 1)]
		var pos_limp: Vector2 = limp_elegida["pos"]
		if String(limp_elegida["zona"]) == "noreste":
			esquina_ne_ocupada = true
		limpieza.global_position = pos_limp
		puntos_ocupados.append(pos_limp)
	elif limpieza != null:
		puntos_ocupados.append(limpieza.global_position)

	# 4. RELLENO DECORATIVO COHERENTE: si la esquina noreste quedó vacía, colocamos un pilar de cristal
	if not esquina_ne_ocupada and _esta_despejado(Vector2(1174.0, 118.0), puntos_ocupados, 110.0):
		var pos_pilar := Vector2(1174.0, 118.0)
		_crear_pilar_relleno_ne(nivel, pos_pilar)
		puntos_ocupados.append(pos_pilar)

	# 5. FRASCOS DE AGUA DE MANANTIAL PERSISTENTES (1 mitad Oeste + 1 mitad Este)
	var zonas_manantial: Array = [
		[Vector2(185.0, 290.0), Vector2(440.0, 140.0), Vector2(265.0, 605.0), Vector2(430.0, 610.0)],
		[Vector2(860.0, 145.0), Vector2(1070.0, 240.0), Vector2(1065.0, 485.0), Vector2(855.0, 615.0)]
	]
	var contenedor_manantial := Node2D.new()
	contenedor_manantial.name = "ManantialesCaverna"
	nivel.add_child(contenedor_manantial)

	var ruta_nivel: String = nivel.scene_file_path
	var colocados_manantial: int = 0
	for z_idx in range(zonas_manantial.size()):
		if colocados_manantial >= cantidad_jabones:
			break
		var id_slot: String = "manantial_caverna_%d" % z_idx
		if EstadoPartida.es_jabon_consumido(ruta_nivel, id_slot):
			colocados_manantial += 1
			continue
		var cands: Array[Vector2] = []
		for v: Vector2 in zonas_manantial[z_idx]:
			cands.append(v)
		_barajar_vectores(cands, rng)
		for p: Vector2 in cands:
			if not _en_zona_circuito_central(p) and _esta_despejado(p, puntos_ocupados, 130.0) and _libre_de_obstaculos(espacio, p, 30.0, excluidos_fisica):
				var frasco: Node2D = ESCENA_MANANTIAL.instantiate()
				frasco.name = "FrascoManantial_%d" % (z_idx + 1)
				if "id_persistencia" in frasco:
					frasco.id_persistencia = id_slot
				frasco.position = p
				contenedor_manantial.add_child(frasco)
				puntos_ocupados.append(p)
				colocados_manantial += 1
				break

	# 6. PINCHOS Y CRISTALES REPARTIDOS EN 4 CUADRANTES (sin bloquear la alfombra ni el circuito del Segurata)
	if contenedor_pinchos != null:
		var cuadrantes_pinchos: Array = [
			[Vector2(215.0, 255.0), Vector2(445.0, 130.0), Vector2(175.0, 360.0)],   # Noroeste
			[Vector2(255.0, 585.0), Vector2(445.0, 605.0), Vector2(245.0, 435.0)],   # Suroeste
			[Vector2(875.0, 145.0), Vector2(1075.0, 225.0), Vector2(1095.0, 345.0)], # Noreste
			[Vector2(865.0, 605.0), Vector2(1065.0, 465.0), Vector2(1055.0, 575.0)], # Sureste
			[Vector2(395.0, 360.0), Vector2(255.0, 355.0), Vector2(415.0, 295.0)],   # Flanco Oeste
			[Vector2(890.0, 360.0), Vector2(1025.0, 360.0), Vector2(905.0, 290.0)]   # Flanco Este
		]

		var hijos_pincho: Array[Node2D] = []
		for hijo: Node in contenedor_pinchos.get_children():
			if hijo is Node2D:
				hijos_pincho.append(hijo as Node2D)

		for idx in range(hijos_pincho.size()):
			var pincho: Node2D = hijos_pincho[idx]
			var colocado: bool = false
			if idx < cuadrantes_pinchos.size():
				var cands: Array[Vector2] = []
				for v: Vector2 in cuadrantes_pinchos[idx]:
					cands.append(v)
				_barajar_vectores(cands, rng)
				for pos_p: Vector2 in cands:
					if not _en_zona_circuito_central(pos_p) and _esta_despejado(pos_p, puntos_ocupados, 128.0) and _libre_de_obstaculos(espacio, pos_p, 40.0, excluidos_fisica):
						pincho.global_position = pos_p
						pincho.show()
						if pincho is Area2D:
							(pincho as Area2D).set_deferred("monitoring", true)
						puntos_ocupados.append(pos_p)
						colocado = true
						break
			if not colocado:
				pincho.hide()
				if pincho is Area2D:
					(pincho as Area2D).set_deferred("monitoring", false)


static func _crear_pilar_relleno_ne(nivel: Node2D, pos: Vector2) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.name = "PilarCristalRellenoNE"
	cuerpo.position = pos

	var spr := Sprite2D.new()
	spr.texture = TEX_PILAR_CRISTAL
	spr.scale = Vector2(0.46, 0.46)
	cuerpo.add_child(spr)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44.0, 74.0)
	col.shape = rect
	cuerpo.add_child(col)

	nivel.add_child(cuerpo)


static func _en_zona_circuito_central(pos: Vector2) -> bool:
	return pos.x >= 470.0 and pos.x <= 830.0 and pos.y >= 165.0 and pos.y <= 565.0


static func _libre_de_obstaculos(espacio: PhysicsDirectSpaceState2D, pos: Vector2, radio: float, excluidos: Array[RID]) -> bool:
	if espacio == null:
		return true
	var shape := CircleShape2D.new()
	shape.radius = radio
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, pos)
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = excluidos
	return espacio.intersect_shape(query, 1).is_empty()


static func _recoger_rids_dinamicos(maniqui: Node2D, limpieza: Node2D, puerta_salida: Node2D) -> Array[RID]:
	var rids: Array[RID] = []
	for nodo: Node in [maniqui, limpieza, puerta_salida]:
		if nodo == null:
			continue
		if nodo is CollisionObject2D:
			rids.append((nodo as CollisionObject2D).get_rid())
		for hijo: Node in nodo.get_children():
			if hijo is CollisionObject2D:
				rids.append((hijo as CollisionObject2D).get_rid())
	return rids


static func _esta_despejado(punto: Vector2, ocupados: Array[Vector2], dist_min: float) -> bool:
	for otro: Vector2 in ocupados:
		if punto.distance_to(otro) < dist_min:
			return false
	return true


static func _barajar_vectores(lista: Array[Vector2], rng: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp
