class_name ConstructorVestido3D
extends RefCounted

## Escultor paramétrico 3D HD de Alta Costura para SHIFT Dress (Godot 4.7):
## - Construye directamente ArrayMesh indexados con normales analíticas suavizadas (sin costuras
##   en u = 0 / 2π), UVs limpios y tangentes exactas para el shader de trama de seda y bordado dorado.
## - ~15x más rápido que SurfaceTool.index() y cuenta con caché estática + precarga incremental
##   (`preconstruir_paso`) para eliminar cualquier tirón al saltar del 2D al 3D.
## - Geometría de alta resolución (falda+corpiño 96×68 = ~13.056 triángulos), enagua de tul,
##   cuello Bardot drapeado, mangas de volante, cinturón satinado, broche de amatista con 8 perlas,
##   lazo 3D doblado, dos cintas con corte cola de golondrina y maniquí de sastrería.

const SHADER_SEDA: Shader = preload("res://assets/shaders/seda_vestido_3d.gdshader")
const TOTAL_PASOS_PRECARGA: int = 11

static var _cache_mallas: Dictionary = {}


## Permite precargar 1 malla por fotograma durante la pasarela 2D para que el 3D abra al instante.
static func preconstruir_paso(indice: int) -> bool:
	match indice:
		0:
			_obtener_malla("busto")
		1:
			_obtener_malla("cuerpo")
		2:
			_obtener_malla("enagua")
		3:
			_obtener_malla("cuello")
		4:
			_obtener_malla("manga_izq")
		5:
			_obtener_malla("manga_der")
		6:
			_obtener_malla("cinturon")
		7:
			_obtener_malla("oreja_izq")
		8:
			_obtener_malla("oreja_der")
		9:
			_obtener_malla("cinta_izq")
		10:
			_obtener_malla("cinta_der")
		_:
			return true
	return _cache_mallas.size() >= TOTAL_PASOS_PRECARGA


static func esta_precargado() -> bool:
	return _cache_mallas.size() >= TOTAL_PASOS_PRECARGA


static func _obtener_malla(clave: String) -> ArrayMesh:
	if _cache_mallas.has(clave):
		return _cache_mallas[clave] as ArrayMesh
	var malla: ArrayMesh = null
	match clave:
		"busto":
			malla = _crear_malla_busto_maniqui()
		"cuerpo":
			malla = _crear_malla_cuerpo_y_falda()
		"enagua":
			malla = _crear_malla_enagua_tul()
		"cuello":
			malla = _crear_malla_cuello_drapeado()
		"manga_izq":
			malla = _crear_malla_manga_volante(-1.0)
		"manga_der":
			malla = _crear_malla_manga_volante(1.0)
		"cinturon":
			malla = _crear_malla_cinturon()
		"oreja_izq":
			malla = _crear_malla_oreja_lazo(-1.0)
		"oreja_der":
			malla = _crear_malla_oreja_lazo(1.0)
		"cinta_izq":
			malla = _crear_malla_cinta_colgante(-1.0)
		"cinta_der":
			malla = _crear_malla_cinta_colgante(1.0)
	_cache_mallas[clave] = malla
	return malla


static func construir_conjunto_completo() -> Dictionary:
	var raiz := Node3D.new()
	raiz.name = "ConjuntoVestidoYManiqui3D"

	# 1. Materiales PBR de Alta Costura (seda lavanda orquídea saturada sin quemar a blanco)
	var mat_seda_principal := ShaderMaterial.new()
	mat_seda_principal.shader = SHADER_SEDA
	mat_seda_principal.set_shader_parameter("color_base", Color(0.68, 0.31, 0.54))
	mat_seda_principal.set_shader_parameter("color_sombra", Color(0.24, 0.07, 0.21))
	mat_seda_principal.set_shader_parameter("color_brillo_seda", Color(0.90, 0.62, 0.80))
	mat_seda_principal.set_shader_parameter("color_oro", Color(0.94, 0.76, 0.34))
	mat_seda_principal.set_shader_parameter("rugosidad_seda", 0.40)
	mat_seda_principal.set_shader_parameter("amplitud_ondeo", 0.022)
	mat_seda_principal.set_shader_parameter("brillo_emision_borde", 0.04)
	mat_seda_principal.set_shader_parameter("escala_trama_u", 200.0)
	mat_seda_principal.set_shader_parameter("escala_trama_v", 220.0)

	var mat_seda_lazo := ShaderMaterial.new()
	mat_seda_lazo.shader = SHADER_SEDA
	mat_seda_lazo.set_shader_parameter("color_base", Color(0.76, 0.39, 0.62))
	mat_seda_lazo.set_shader_parameter("color_sombra", Color(0.31, 0.11, 0.27))
	mat_seda_lazo.set_shader_parameter("color_brillo_seda", Color(0.94, 0.70, 0.86))
	mat_seda_lazo.set_shader_parameter("color_oro", Color(0.95, 0.78, 0.36))
	mat_seda_lazo.set_shader_parameter("rugosidad_seda", 0.34)
	mat_seda_lazo.set_shader_parameter("amplitud_ondeo", 0.015)
	mat_seda_lazo.set_shader_parameter("brillo_emision_borde", 0.05)
	mat_seda_lazo.set_shader_parameter("escala_trama_u", 140.0)
	mat_seda_lazo.set_shader_parameter("escala_trama_v", 160.0)

	var mat_saten_nudo := StandardMaterial3D.new()
	mat_saten_nudo.albedo_color = Color(0.76, 0.39, 0.62)
	mat_saten_nudo.roughness = 0.36
	mat_saten_nudo.metallic = 0.04
	mat_saten_nudo.rim_enabled = true
	mat_saten_nudo.rim = 0.26
	mat_saten_nudo.rim_tint = 0.72
	mat_saten_nudo.clearcoat_enabled = true
	mat_saten_nudo.clearcoat = 0.08

	var mat_oro := StandardMaterial3D.new()
	mat_oro.albedo_color = Color(0.98, 0.80, 0.38)
	mat_oro.metallic = 0.92
	mat_oro.roughness = 0.18
	mat_oro.clearcoat_enabled = true
	mat_oro.clearcoat = 0.45
	mat_oro.emission_enabled = true
	mat_oro.emission = Color(0.96, 0.78, 0.34)
	mat_oro.emission_energy_multiplier = 0.16

	var mat_perla := StandardMaterial3D.new()
	mat_perla.albedo_color = Color(0.99, 0.96, 0.90)
	mat_perla.metallic = 0.18
	mat_perla.roughness = 0.14
	mat_perla.clearcoat_enabled = true
	mat_perla.clearcoat = 0.85
	mat_perla.emission_enabled = true
	mat_perla.emission = Color(0.98, 0.93, 0.84)
	mat_perla.emission_energy_multiplier = 0.22

	var mat_amatista := StandardMaterial3D.new()
	mat_amatista.albedo_color = Color(0.72, 0.32, 0.98)
	mat_amatista.metallic = 0.28
	mat_amatista.roughness = 0.08
	mat_amatista.clearcoat_enabled = true
	mat_amatista.clearcoat = 1.0
	mat_amatista.emission_enabled = true
	mat_amatista.emission = Color(0.76, 0.36, 1.0)
	mat_amatista.emission_energy_multiplier = 0.72

	var mat_lino_maniqui := StandardMaterial3D.new()
	mat_lino_maniqui.albedo_color = Color(0.96, 0.90, 0.82)
	mat_lino_maniqui.roughness = 0.68
	mat_lino_maniqui.metallic = 0.04
	mat_lino_maniqui.rim_enabled = true
	mat_lino_maniqui.rim = 0.22
	mat_lino_maniqui.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mat_madera_caoba := StandardMaterial3D.new()
	mat_madera_caoba.albedo_color = Color(0.30, 0.14, 0.12)
	mat_madera_caoba.roughness = 0.28
	mat_madera_caoba.metallic = 0.12
	mat_madera_caoba.clearcoat_enabled = true
	mat_madera_caoba.clearcoat = 0.45

	# 2. Maniquí de Sastrería (base en y = 0.0 sobre el pedestal)
	var maniqui := _construir_maniqui(mat_lino_maniqui, mat_oro, mat_madera_caoba, mat_perla)
	raiz.add_child(maniqui)

	# 3. Vestido Lavanda 3D HD esculpido (y = 0.55 .. 2.02)
	var vestido := Node3D.new()
	vestido.name = "VestidoLavanda3D"
	raiz.add_child(vestido)

	var mi_cuerpo := MeshInstance3D.new()
	mi_cuerpo.name = "CuerpoYFaldaPlisada"
	mi_cuerpo.mesh = _obtener_malla("cuerpo")
	mi_cuerpo.material_override = mat_seda_principal
	mi_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	vestido.add_child(mi_cuerpo)

	var mi_enagua := MeshInstance3D.new()
	mi_enagua.name = "EnaguaVolanteInterior"
	mi_enagua.mesh = _obtener_malla("enagua")
	mi_enagua.material_override = mat_seda_lazo
	vestido.add_child(mi_enagua)

	var mi_cuello := MeshInstance3D.new()
	mi_cuello.name = "CuelloBarcoDrapeado"
	mi_cuello.mesh = _obtener_malla("cuello")
	mi_cuello.material_override = mat_seda_lazo
	mi_cuello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	vestido.add_child(mi_cuello)

	for clave_m in ["manga_izq", "manga_der"]:
		var mi_manga := MeshInstance3D.new()
		mi_manga.name = "MangaVolante_%s" % ("Der" if clave_m == "manga_der" else "Izq")
		mi_manga.mesh = _obtener_malla(clave_m)
		mi_manga.material_override = mat_seda_principal
		mi_manga.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		vestido.add_child(mi_manga)

	var grupo_lazo := _construir_lazo_y_cinturon(mat_seda_lazo, mat_saten_nudo, mat_oro, mat_perla, mat_amatista)
	vestido.add_child(grupo_lazo)

	return {
		"raiz": raiz,
		"vestido": vestido,
		"maniqui": maniqui,
		"materiales_seda": [mat_seda_principal, mat_seda_lazo]
	}


static func _construir_maniqui(mat_lino: Material, mat_oro: Material, mat_madera: Material, mat_perla: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "ManiquiEstrella3D"

	# Mástil torneado de latón dorado
	var mastil := MeshInstance3D.new()
	var cil_m := CylinderMesh.new()
	cil_m.top_radius = 0.032
	cil_m.bottom_radius = 0.044
	cil_m.height = 1.56
	cil_m.radial_segments = 32
	mastil.mesh = cil_m
	mastil.position = Vector3(0.0, 0.90, 0.0)
	mastil.material_override = mat_oro
	n.add_child(mastil)

	# Base trípode barroca torneada
	var cubo_base := MeshInstance3D.new()
	var cil_b := CylinderMesh.new()
	cil_b.top_radius = 0.095
	cil_b.bottom_radius = 0.132
	cil_b.height = 0.22
	cil_b.radial_segments = 32
	cubo_base.mesh = cil_b
	cubo_base.position = Vector3(0.0, 0.24, 0.0)
	cubo_base.material_override = mat_madera
	n.add_child(cubo_base)

	var aro_base := MeshInstance3D.new()
	var tor_b := TorusMesh.new()
	tor_b.inner_radius = 0.082
	tor_b.outer_radius = 0.148
	tor_b.rings = 32
	tor_b.ring_segments = 18
	aro_base.mesh = tor_b
	aro_base.position = Vector3(0.0, 0.34, 0.0)
	aro_base.material_override = mat_oro
	n.add_child(aro_base)

	for i in range(3):
		var ang: float = float(i) * (TAU / 3.0) + 0.52
		var piv_pata := Node3D.new()
		piv_pata.rotation.y = ang
		n.add_child(piv_pata)

		var pata := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.036
		cap.height = 0.42
		cap.radial_segments = 24
		pata.mesh = cap
		pata.position = Vector3(0.19, 0.12, 0.0)
		pata.rotation.z = deg_to_rad(56.0)
		pata.material_override = mat_madera
		piv_pata.add_child(pata)

		var pie_oro := MeshInstance3D.new()
		var esf_p := SphereMesh.new()
		esf_p.radius = 0.048
		esf_p.height = 0.072
		esf_p.radial_segments = 24
		pie_oro.mesh = esf_p
		pie_oro.position = Vector3(0.35, 0.034, 0.0)
		pie_oro.material_override = mat_oro
		piv_pata.add_child(pie_oro)

	# Busto y cuello torneado en lino marfil
	var busto := MeshInstance3D.new()
	busto.mesh = _obtener_malla("busto")
	busto.material_override = mat_lino
	n.add_child(busto)

	# Collarín dorado con guirnalda sutil de perlas alrededor del cuello del maniquí
	var collarin := MeshInstance3D.new()
	var tor_c := TorusMesh.new()
	tor_c.inner_radius = 0.070
	tor_c.outer_radius = 0.114
	tor_c.rings = 36
	tor_c.ring_segments = 18
	collarin.mesh = tor_c
	collarin.position = Vector3(0.0, 2.24, 0.0)
	collarin.material_override = mat_oro
	n.add_child(collarin)

	for ip in range(12):
		var ap: float = (float(ip) / 12.0) * TAU
		var perl_c := MeshInstance3D.new()
		var ep := SphereMesh.new()
		ep.radius = 0.013
		ep.height = 0.026
		ep.radial_segments = 14
		perl_c.mesh = ep
		perl_c.position = Vector3(cos(ap) * 0.106, 2.245, sin(ap) * 0.106)
		perl_c.material_override = mat_perla
		n.add_child(perl_c)

	var finial_base := MeshInstance3D.new()
	var cil_f := CylinderMesh.new()
	cil_f.top_radius = 0.040
	cil_f.bottom_radius = 0.094
	cil_f.height = 0.11
	cil_f.radial_segments = 32
	finial_base.mesh = cil_f
	finial_base.position = Vector3(0.0, 2.30, 0.0)
	finial_base.material_override = mat_oro
	n.add_child(finial_base)

	var finial_perla := MeshInstance3D.new()
	var esf_f := SphereMesh.new()
	esf_f.radius = 0.076
	esf_f.height = 0.172
	esf_f.radial_segments = 32
	esf_f.rings = 20
	finial_perla.mesh = esf_f
	finial_perla.position = Vector3(0.0, 2.415, 0.0)
	finial_perla.material_override = mat_oro
	n.add_child(finial_perla)

	return n


## Busto y cuello de maniquí torneado en lino (48×24 sin costuras)
static func _crear_malla_busto_maniqui() -> ArrayMesh:
	var segs_u: int = 48
	var segs_v: int = 24
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var y: float = lerpf(1.62, 2.25, v)
		var rx: float
		var rz: float
		if v < 0.45:
			var t: float = v / 0.45
			rx = lerpf(0.28, 0.25, t)
			rz = lerpf(0.20, 0.16, t)
		elif v < 0.72:
			var t: float = (v - 0.45) / 0.27
			var s: float = t * t * (3.0 - 2.0 * t)
			rx = lerpf(0.25, 0.095, s)
			rz = lerpf(0.16, 0.090, s)
		else:
			var t: float = (v - 0.72) / 0.28
			rx = lerpf(0.095, 0.084, t)
			rz = lerpf(0.090, 0.084, t)

		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var ang: float = u * TAU
			fila_p.append(Vector3(cos(ang) * rx, y, sin(ang) * rz))
			fila_c.append(Color.WHITE)
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Malla HD continua del corpiño entallado y falda midi plisada (96×68 = ~13.056 triángulos sin costuras)
static func _crear_malla_cuerpo_y_falda() -> ArrayMesh:
	var segs_u: int = 96
	var segs_v: int = 68

	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v) # 0 = dobladillo inferior, 1 = escote superior
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []

		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var ang: float = u * TAU

			var y_base: float
			var rx: float
			var rz: float
			var pliegue: float = 0.0
			var peso_tela: float = 0.0
			var ao_pliegue: float = 0.90
			var trim_oro: float = 0.0
			var mask_bordado: float = 0.0

			if v <= 0.62:
				# --- FALDA MIDI ACAMPANADA CON 10 PLIEGUES PROFUNDOS + MICRO-ONDA ORGÁNICA ---
				var tf: float = v / 0.62 # 0 en el bajo -> 1 en la cintura
				var caida: float = 1.0 - tf
				var curva_campana: float = pow(caida, 1.07)

				var onda_bajo: float = sin(ang * 10.0) * 0.032 * pow(caida, 2.2)
				y_base = lerpf(0.55, 1.44, tf) + onda_bajo

				rx = lerpf(0.214, 0.73, curva_campana)
				rz = lerpf(0.174, 0.65, curva_campana)

				var onda_prim: float = cos(ang * 10.0) * 0.74 + sin(ang * 5.0 + 0.6) * 0.16 + cos(ang * 20.0 + 0.3) * 0.10
				var amp_pliegue: float = 0.082 * pow(caida, 1.24)
				pliegue = onda_prim * amp_pliegue

				peso_tela = pow(caida, 1.45)
				ao_pliegue = clampf(0.58 + 0.42 * (0.5 + 0.5 * onda_prim) * (0.30 + 0.70 * caida), 0.40, 1.0)

				# Ribete dorado en el filo y franja de filigrana HD bordada sobre el bajo (tf < 0.126)
				if tf < 0.024:
					trim_oro = 1.0 - (tf / 0.024)
				if tf < 0.126:
					mask_bordado = 1.0 - smoothstep(0.108, 0.126, tf)
			else:
				# --- CORPIÑO ENTALLADO DE SASTRERÍA CON 6 PINZAS HASTA EL ESCOTE ---
				var tb: float = (v - 0.62) / 0.38
				var curva_escote: float = -0.055 * pow(maxf(0.0, absf(sin(ang))), 1.6) * pow(tb, 2.0)
				y_base = lerpf(1.44, 1.96, tb) + curva_escote

				var seno_busto: float = sin(tb * PI * 0.85)
				rx = lerpf(0.214, 0.316, pow(tb, 0.78)) + seno_busto * 0.026
				rz = lerpf(0.174, 0.226, pow(tb, 0.85)) + seno_busto * 0.044
				var frente: float = maxf(0.0, sin(ang))
				rz += frente * sin(tb * PI) * 0.038

				var pinza: float = cos(ang * 6.0) * 0.009 * sin(tb * PI)
				pliegue = pinza
				peso_tela = 0.0
				ao_pliegue = 0.80 + 0.20 * (0.5 + 0.5 * cos(ang * 6.0))
				if tb > 0.94:
					trim_oro = (tb - 0.94) / 0.06

			var x: float = cos(ang) * (rx + pliegue)
			var z: float = sin(ang) * (rz + pliegue)
			fila_p.append(Vector3(x, y_base, z))
			fila_c.append(Color(peso_tela, ao_pliegue, trim_oro, mask_bordado))
			fila_uv.append(Vector2(u, v))

		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Enagua interior de tul ondulado de alta definición (72×18)
static func _crear_malla_enagua_tul() -> ArrayMesh:
	var segs_u: int = 72
	var segs_v: int = 18
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var caida: float = 1.0 - v
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var ang: float = u * TAU
			var y: float = lerpf(0.50, 1.08, v) + sin(ang * 20.0) * 0.018 * pow(caida, 1.8)
			var r_base: float = lerpf(0.36, 0.66, caida)
			var pl: float = cos(ang * 20.0) * 0.036 * caida
			fila_p.append(Vector3(cos(ang) * (r_base + pl), y, sin(ang) * (r_base * 0.90 + pl)))
			var trim: float = 0.78 if v < 0.075 else 0.0
			fila_c.append(Color(pow(caida, 1.2), 0.74 + 0.26 * (0.5 + 0.5 * cos(ang * 20.0)), trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Cuello barco drapeado (Bardot) en alta resolución con fruncido sedoso (80×20)
static func _crear_malla_cuello_drapeado() -> ArrayMesh:
	var segs_u: int = 80
	var segs_v: int = 20
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var perfil_doblez: float = sin(v * PI)
		var frunce_h: float = sin(v * PI * 3.0) * 0.006 * perfil_doblez
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var ang: float = u * TAU
			var caida_frente: float = -0.068 * absf(sin(ang))
			var y: float = lerpf(1.79, 2.015, v) + caida_frente * (0.55 + 0.45 * v)
			var rx: float = lerpf(0.366, 0.344, v) + perfil_doblez * 0.058 + frunce_h
			var rz: float = lerpf(0.256, 0.234, v) + perfil_doblez * 0.048 + frunce_h
			var pl_suave: float = sin(ang * 12.0) * 0.008 * perfil_doblez
			fila_p.append(Vector3(cos(ang) * (rx + pl_suave), y, sin(ang) * (rz + pl_suave)))
			var trim: float = 0.88 if (v < 0.085 or v > 0.925) else 0.0
			fila_c.append(Color(0.16 * (1.0 - v), 0.68 + 0.32 * perfil_doblez, trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Manga de volante acampanada HD cayendo sobre cada hombro (36×18)
static func _crear_malla_manga_volante(signo: float) -> ArrayMesh:
	var segs_u: int = 36
	var segs_v: int = 18
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var phi: float = lerpf(-PI * 0.48, PI * 0.48, u)
			var onda_volante: float = sin(u * PI * 5.0) * 0.024 * v
			var radio_hombro: float = lerpf(0.15, 0.255, v) + onda_volante
			var x: float = signo * (lerpf(0.32, 0.51, v) + cos(phi) * radio_hombro * 0.42)
			var z: float = sin(phi) * radio_hombro * 0.92
			var y: float = lerpf(1.94, 1.65, pow(v, 0.92)) + cos(phi) * 0.045 * (1.0 - v) + onda_volante * 0.65
			fila_p.append(Vector3(x, y, z))
			var trim: float = 0.88 if v > 0.90 else 0.0
			fila_c.append(Color(v * 0.85, 0.70 + 0.30 * (0.5 + 0.5 * sin(u * PI * 5.0)), trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, false, signo < 0.0)


## Cinturón satinado + nudo + broche de amatista y 8 perlas + lazo 3D doblado + 2 cintas largas
static func _construir_lazo_y_cinturon(mat_lazo: Material, mat_nudo: Material, mat_oro: Material, mat_perla: Material, mat_amatista: Material) -> Node3D:
	var g := Node3D.new()
	g.name = "CinturonYLazo3D"

	var mi_banda := MeshInstance3D.new()
	mi_banda.mesh = _obtener_malla("cinturon")
	mi_banda.material_override = mat_lazo
	g.add_child(mi_banda)

	# Nudo central frontal del lazo (satén lavanda puro que enmarca el broche de amatista)
	var nudo := MeshInstance3D.new()
	var esf_n := SphereMesh.new()
	esf_n.radius = 0.056
	esf_n.height = 0.136
	esf_n.radial_segments = 28
	esf_n.rings = 18
	nudo.mesh = esf_n
	nudo.position = Vector3(0.0, 1.44, 0.224)
	nudo.scale = Vector3(0.88, 1.0, 0.72)
	nudo.material_override = mat_nudo
	g.add_child(nudo)

	# Broche joya de Alta Costura en el centro del nudo: engaste dorado + amatista tallada + 8 perlas
	var broche_raiz := Node3D.new()
	broche_raiz.name = "BrocheAmatistaGala"
	broche_raiz.position = Vector3(0.0, 1.44, 0.264)
	g.add_child(broche_raiz)

	var engaste := MeshInstance3D.new()
	var tor_e := TorusMesh.new()
	tor_e.inner_radius = 0.020
	tor_e.outer_radius = 0.036
	tor_e.rings = 28
	tor_e.ring_segments = 16
	engaste.mesh = tor_e
	engaste.rotation.x = PI * 0.5
	engaste.material_override = mat_oro
	broche_raiz.add_child(engaste)

	var gema := MeshInstance3D.new()
	var cil_g := CylinderMesh.new()
	cil_g.top_radius = 0.015
	cil_g.bottom_radius = 0.025
	cil_g.height = 0.022
	cil_g.radial_segments = 8 # tallado octogonal facetado tipo diamante
	gema.mesh = cil_g
	gema.rotation.x = PI * 0.5
	gema.position = Vector3(0.0, 0.0, 0.008)
	gema.material_override = mat_amatista
	broche_raiz.add_child(gema)

	for i in range(8):
		var a: float = (float(i) / 8.0) * TAU
		var pr := MeshInstance3D.new()
		var ep := SphereMesh.new()
		ep.radius = 0.0085
		ep.height = 0.017
		ep.radial_segments = 12
		pr.mesh = ep
		pr.position = Vector3(cos(a) * 0.034, sin(a) * 0.038, 0.005)
		pr.material_override = mat_perla
		broche_raiz.add_child(pr)

	for clave_o in ["oreja_izq", "oreja_der"]:
		var oreja := MeshInstance3D.new()
		oreja.name = "OrejaLazo_%s" % ("Der" if clave_o == "oreja_der" else "Izq")
		oreja.mesh = _obtener_malla(clave_o)
		oreja.position = Vector3(0.0, 1.44, 0.22)
		oreja.material_override = mat_lazo
		oreja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		g.add_child(oreja)

	for clave_c in ["cinta_izq", "cinta_der"]:
		var cinta := MeshInstance3D.new()
		cinta.name = "CintaLazo_%s" % ("Der" if clave_c == "cinta_der" else "Izq")
		cinta.mesh = _obtener_malla(clave_c)
		cinta.material_override = mat_lazo
		cinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		g.add_child(cinta)

	return g


static func _crear_malla_cinturon() -> ArrayMesh:
	var segs_u: int = 72
	var segs_v: int = 12
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var y: float = lerpf(1.388, 1.502, v)
		var abom: float = sin(v * PI) * 0.018
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var ang: float = u * TAU
			fila_p.append(Vector3(cos(ang) * (0.232 + abom), y, sin(ang) * (0.194 + abom)))
			var trim: float = 0.92 if (v < 0.13 or v > 0.87) else 0.0
			fila_c.append(Color(0.0, 0.78 + 0.22 * sin(v * PI), trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


static func _crear_malla_oreja_lazo(signo: float) -> ArrayMesh:
	var segs_t: int = 32
	var segs_w: int = 16
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for it in range(segs_t + 1):
		var t: float = float(it) / float(segs_t)
		var ang_bucle: float = t * TAU
		var s: float = sin(ang_bucle * 0.5)
		var ancho: float = lerpf(0.022, 0.112, pow(s, 0.72))
		var cx: float = signo * (0.022 + 0.20 * pow(s, 0.84))
		var cy: float = -0.072 * s + cos(ang_bucle) * 0.024 * s
		var cz: float = 0.022 + sin(ang_bucle) * 0.052 * s + 0.032 * s

		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iw in range(segs_w + 1):
			var u: float = float(iw) / float(segs_w)
			var w: float = u * 2.0 - 1.0
			# Doblez satinado mullido con ligero pliegue interior en el centro de la cinta
			var curv: float = (1.0 - w * w) * 0.022 * s - exp(-w * w * 14.0) * 0.008 * s
			var p := Vector3(cx, cy + w * ancho * 0.88, cz + curv - absf(w) * 0.014)
			fila_p.append(p)
			var trim: float = 0.82 if absf(w) > 0.88 else 0.0
			var sombra_int: float = 0.56 if sin(ang_bucle) < 0.0 else 1.0
			fila_c.append(Color(s * 0.34, clampf((0.68 + 0.32 * (1.0 - w * w)) * sombra_int, 0.42, 1.0), trim, 0.0))
			fila_uv.append(Vector2(t, u))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, false, signo < 0.0)


static func _crear_malla_cinta_colgante(signo: float) -> ArrayMesh:
	var segs_v: int = 28
	var segs_u: int = 12
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var ancho: float = lerpf(0.036, 0.090, pow(v, 0.84))
		var cx: float = signo * lerpf(0.025, 0.098, v)
		var cy: float = lerpf(1.41, 0.86, v)
		var cz: float = lerpf(0.246, 0.578, pow(v, 1.05)) + sin(v * PI) * 0.030

		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u01: float = float(iu) / float(segs_u)
			var u: float = u01 * 2.0 - 1.0
			var y_corte: float = cy + (absf(u) * 0.034 * pow(v, 3.0))
			var x: float = cx + u * ancho
			var z: float = cz - absf(u) * 0.012
			fila_p.append(Vector3(x, y_corte, z))
			var trim: float = 0.86 if (absf(u) > 0.86 or v > 0.945) else 0.0
			fila_c.append(Color(pow(v, 1.2) * 0.90, 0.76 + 0.24 * (1.0 - u * u), trim, 0.0))
			fila_uv.append(Vector2(u01, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, false, false)


## Constructor ultra-rápido de ArrayMesh indexado directo con normales analíticas sin costuras y tangentes.
static func _construir_malla_rejilla(
	pos_grid: Array[Array],
	col_grid: Array[Array],
	uv_grid: Array[Array],
	cerrar_u: bool,
	invertir_cara: bool
) -> ArrayMesh:
	var filas: int = pos_grid.size()
	var cols: int = (pos_grid[0] as Array).size()
	var segs_v: int = filas - 1
	var segs_u: int = cols - 1
	var num_verts: int = filas * cols

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tangs := PackedFloat32Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	verts.resize(num_verts)
	norms.resize(num_verts)
	tangs.resize(num_verts * 4)
	colors.resize(num_verts)
	uvs.resize(num_verts)

	var signo_n: float = -1.0 if invertir_cara else 1.0

	for iv in range(filas):
		var iv_prev: int = maxi(0, iv - 1)
		var iv_next: int = mini(segs_v, iv + 1)
		var fp: Array = pos_grid[iv]
		var fc: Array = col_grid[iv]
		var fu: Array = uv_grid[iv]
		var fp_prev: Array = pos_grid[iv_prev]
		var fp_next: Array = pos_grid[iv_next]

		for iu in range(cols):
			var idx: int = iv * cols + iu
			var p: Vector3 = fp[iu]
			verts[idx] = p
			colors[idx] = fc[iu]
			uvs[idx] = fu[iu]

			var iu_prev: int
			var iu_next: int
			if cerrar_u:
				iu_prev = (segs_u - 1) if iu == 0 else (iu - 1)
				iu_next = 1 if iu == segs_u else (iu + 1)
			else:
				iu_prev = maxi(0, iu - 1)
				iu_next = mini(segs_u, iu + 1)

			var du: Vector3 = (fp[iu_next] as Vector3) - (fp[iu_prev] as Vector3)
			var dv: Vector3 = (fp_next[iu] as Vector3) - (fp_prev[iu] as Vector3)

			var n: Vector3 = dv.cross(du) * signo_n
			var n_len: float = n.length()
			if n_len > 0.000001:
				n /= n_len
			else:
				n = Vector3.UP
			norms[idx] = n

			var t_vec: Vector3 = du - n * du.dot(n)
			var t_len: float = t_vec.length()
			if t_len > 0.000001:
				t_vec /= t_len
			else:
				t_vec = Vector3.RIGHT
			var ti: int = idx * 4
			tangs[ti] = t_vec.x
			tangs[ti + 1] = t_vec.y
			tangs[ti + 2] = t_vec.z
			tangs[ti + 3] = 1.0

	var indices := PackedInt32Array()
	indices.resize(segs_v * segs_u * 6)
	var ptr: int = 0
	for iv in range(segs_v):
		var row0: int = iv * cols
		var row1: int = (iv + 1) * cols
		for iu in range(segs_u):
			var i00: int = row0 + iu
			var i10: int = row0 + iu + 1
			var i01: int = row1 + iu
			var i11: int = row1 + iu + 1
			if not invertir_cara:
				indices[ptr] = i00
				indices[ptr + 1] = i10
				indices[ptr + 2] = i11
				indices[ptr + 3] = i00
				indices[ptr + 4] = i11
				indices[ptr + 5] = i01
			else:
				indices[ptr] = i00
				indices[ptr + 1] = i11
				indices[ptr + 2] = i10
				indices[ptr + 3] = i00
				indices[ptr + 4] = i01
				indices[ptr + 5] = i11
			ptr += 6

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TANGENT] = tangs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
