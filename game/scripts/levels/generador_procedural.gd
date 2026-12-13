class_name GeneradorProceduralNivel
extends RefCounted

## Generador procedural con coherencia arquitectónica para niveles 2+:
## - Maniquí y Estación de Limpieza SOLO en huecos anclados contra paredes/esquinas (nunca flotando en pasillos).
## - Si la esquina noreste queda libre, se decora automáticamente con un sillón boutique para evitar vacíos.
## - La alfombra floral central de patrulla (x = 590..710) se mantiene SIEMPRE limpia de charcos y jabones.
## - Jabones (1 Oeste + 1 Este) y charcos (repartidos en 4 cuadrantes) verificados con intersect_shape real.

const ESCENA_JABON: PackedScene = preload("res://scenes/interactables/jabon.tscn")
const TEX_SILLON_ROSA: Texture2D = preload("res://assets/textures/nivel_2_taller/mobiliario/sillon_rosa.png")

const BASE_MANIQUI := Vector2(1212.0, 375.0)
const BASE_LIMPIEZA := Vector2(1187.0, 88.0)

# Franja reservada para la alfombra floral de patrulla de la modista (sin charcos ni jabones encima)
const ALFOMBRA_MIN_X: float = 588.0
const ALFOMBRA_MAX_X: float = 712.0


static func aplicar_a_nivel(
	nivel: Node2D,
	pos_entrada: Vector2,
	maniqui: Node2D,
	limpieza: Node2D,
	puerta_salida: Node2D,
	contenedor_charcos: Node2D,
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

	# 1. MANIQUÍ OBJETIVO (anclado en pared/esquina lejana de la entrada)
	var candidatos_maniqui: Array[Dictionary] = [
		{"pos": Vector2(1208.0, 378.0), "zona": "este_centro"},  # Contra pared derecha centro
		{"pos": Vector2(1176.0, 114.0), "zona": "noreste"},      # Esquina noreste
		{"pos": Vector2(948.0, 624.0), "zona": "sureste"}        # Contra pared sur, junto al mostrador
	]
	var maniqui_elegido: Dictionary = candidatos_maniqui[rng.randi_range(0, candidatos_maniqui.size() - 1)]
	var pos_maniqui: Vector2 = maniqui_elegido["pos"]
	var zona_maniqui: String = String(maniqui_elegido["zona"])
	if zona_maniqui == "noreste":
		esquina_ne_ocupada = true
	if maniqui != null:
		maniqui.global_position = pos_maniqui - BASE_MANIQUI
	puntos_ocupados.append(pos_maniqui)

	# 2. PUERTA DE SALIDA (pared derecha o pared inferior, respetando distancia al maniquí y muebles)
	var candidatos_puerta: Array[Dictionary] = [
		{"pos": Vector2(1248.0, 505.0), "rot": 0.0, "dir": Vector2.RIGHT, "cam": Vector2(860.0, 360.0), "zona": "este_sur"},
		{"pos": Vector2(1248.0, 232.0), "rot": 0.0, "dir": Vector2.RIGHT, "cam": Vector2(860.0, 360.0), "zona": "este_norte"},
		{"pos": Vector2(280.0, 688.0), "rot": PI * 0.5, "dir": Vector2.DOWN, "cam": Vector2(640.0, 520.0), "zona": "sur_oeste"},
		{"pos": Vector2(650.0, 688.0), "rot": PI * 0.5, "dir": Vector2.DOWN, "cam": Vector2(640.0, 520.0), "zona": "sur_centro"}
	]
	var puertas_validas: Array[Dictionary] = []
	for cand: Dictionary in candidatos_puerta:
		var pos_p: Vector2 = cand["pos"]
		if pos_p.distance_to(pos_maniqui) >= 140.0 and pos_p.distance_to(pos_entrada) >= 220.0:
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

	# 3. ESTACIÓN DE LIMPIEZA (siempre anclada contra pared/esquina, en zona distinta al maniquí)
	var candidatos_limpieza: Array[Dictionary] = [
		{"pos": Vector2(1178.0, 96.0), "zona": "noreste"},       # Esquina noreste contra pared
		{"pos": Vector2(284.0, 94.0), "zona": "noroeste"},       # Contra pared superior entre muebles
		{"pos": Vector2(948.0, 622.0), "zona": "sureste"},       # Contra pared inferior junto al mostrador
		{"pos": Vector2(1196.0, 376.0), "zona": "este_centro"}   # Contra pared derecha centro
	]
	var limpiezas_validas: Array[Dictionary] = []
	for cand: Dictionary in candidatos_limpieza:
		var p: Vector2 = cand["pos"]
		if String(cand["zona"]) != zona_maniqui and _esta_despejado(p, puntos_ocupados, 155.0):
			limpiezas_validas.append(cand)

	if not limpiezas_validas.is_empty() and limpieza != null:
		var limp_elegida: Dictionary = limpiezas_validas[rng.randi_range(0, limpiezas_validas.size() - 1)]
		var pos_limp: Vector2 = limp_elegida["pos"]
		if String(limp_elegida["zona"]) == "noreste":
			esquina_ne_ocupada = true
		limpieza.global_position = pos_limp - BASE_LIMPIEZA
		puntos_ocupados.append(pos_limp)
	elif limpieza != null:
		esquina_ne_ocupada = true
		puntos_ocupados.append(BASE_LIMPIEZA)

	# 4. RELLENO DECORATIVO COHERENTE: si la esquina noreste quedó vacía, colocamos el sillón rosa boutique
	if not esquina_ne_ocupada and _esta_despejado(Vector2(1176.0, 108.0), puntos_ocupados, 110.0):
		var pos_sillon := Vector2(1176.0, 108.0)
		_crear_sillon_decorativo(nivel, pos_sillon)
		puntos_ocupados.append(pos_sillon)

	# 5. PASTILLAS DE JABÓN (1 en mitad Oeste + 1 en mitad Este, nunca sobre la alfombra central)
	var zonas_jabon: Array = [
		[Vector2(150.0, 250.0), Vector2(365.0, 225.0), Vector2(455.0, 455.0), Vector2(245.0, 565.0)],
		[Vector2(760.0, 375.0), Vector2(1055.0, 215.0), Vector2(1035.0, 470.0), Vector2(860.0, 112.0)]
	]
	var contenedor_jabones := Node2D.new()
	contenedor_jabones.name = "JabonesProcedurales"
	nivel.add_child(contenedor_jabones)

	var ruta_nivel: String = nivel.scene_file_path
	var colocados_jabon: int = 0
	for z_idx in range(zonas_jabon.size()):
		if colocados_jabon >= cantidad_jabones:
			break
		var id_slot: String = "jabon_zona_%d" % z_idx
		if EstadoPartida.es_jabon_consumido(ruta_nivel, id_slot):
			colocados_jabon += 1
			continue
		var lista_zona: Array[Vector2] = []
		for v: Vector2 in zonas_jabon[z_idx]:
			lista_zona.append(v)
		_barajar_vectores(lista_zona, rng)
		for p: Vector2 in lista_zona:
			if not _en_alfombra_central(p) and _esta_despejado(p, puntos_ocupados, 130.0) and _libre_de_muebles(espacio, p, 30.0, excluidos_fisica):
				var jabon: Node2D = ESCENA_JABON.instantiate()
				jabon.name = "JabonProcedural_%d" % (z_idx + 1)
				if "id_persistencia" in jabon:
					jabon.id_persistencia = id_slot
				jabon.position = p
				contenedor_jabones.add_child(jabon)
				puntos_ocupados.append(p)
				colocados_jabon += 1
				break

	# 6. CHARCOS REPARTIDOS EN 4 CUADRANTES (siempre fuera de la alfombra floral central y sin pisar muebles)
	if contenedor_charcos != null:
		var cuadrantes_charco: Array = [
			[Vector2(215.0, 235.0), Vector2(365.0, 235.0), Vector2(170.0, 355.0)],   # Noroeste
			[Vector2(305.0, 555.0), Vector2(445.0, 520.0), Vector2(495.0, 435.0)],   # Suroeste
			[Vector2(535.0, 165.0), Vector2(855.0, 118.0), Vector2(1055.0, 200.0)],  # Norte-Este
			[Vector2(765.0, 375.0), Vector2(1030.0, 455.0), Vector2(855.0, 625.0)]   # Sur-Este
		]

		var hijos_charco: Array[Node2D] = []
		for hijo: Node in contenedor_charcos.get_children():
			if hijo is Node2D:
				hijos_charco.append(hijo as Node2D)

		for idx in range(hijos_charco.size()):
			var charco: Node2D = hijos_charco[idx]
			var colocado: bool = false
			if idx < cuadrantes_charco.size():
				var cands: Array[Vector2] = []
				for v: Vector2 in cuadrantes_charco[idx]:
					cands.append(v)
				_barajar_vectores(cands, rng)
				for pos_c: Vector2 in cands:
					if not _en_alfombra_central(pos_c) and _esta_despejado(pos_c, puntos_ocupados, 135.0) and _libre_de_muebles(espacio, pos_c, 42.0, excluidos_fisica):
						charco.global_position = pos_c
						charco.show()
						if charco is Area2D:
							(charco as Area2D).set_deferred("monitoring", true)
						puntos_ocupados.append(pos_c)
						colocado = true
						break
			if not colocado:
				charco.hide()
				if charco is Area2D:
					(charco as Area2D).set_deferred("monitoring", false)


static func _crear_sillon_decorativo(nivel: Node2D, pos: Vector2) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.name = "SillonRellenoNE"
	cuerpo.position = pos

	var spr := Sprite2D.new()
	spr.texture = TEX_SILLON_ROSA
	spr.scale = Vector2(0.56, 0.56)
	cuerpo.add_child(spr)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(68.0, 80.0)
	col.shape = rect
	cuerpo.add_child(col)

	nivel.add_child(cuerpo)


static func _en_alfombra_central(pos: Vector2) -> bool:
	return pos.x >= ALFOMBRA_MIN_X and pos.x <= ALFOMBRA_MAX_X and pos.y >= 115.0 and pos.y <= 595.0


static func _libre_de_muebles(espacio: PhysicsDirectSpaceState2D, pos: Vector2, radio: float, excluidos: Array[RID]) -> bool:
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
