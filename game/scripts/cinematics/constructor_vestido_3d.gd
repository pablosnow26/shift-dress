@tool
class_name ConstructorVestido3D
extends RefCounted

## Escultor paramétrico 3D HD de Alta Costura para SHIFT Dress (Godot 4.7):
## - Geometría arquitectónica ultra-definida:
##   * Falda midi plisada 120×76 (~18.240 triángulos) con 12 pliegues marcados de arista definida,
##     dobladillo físico doblado hacia dentro y cenefa bordada en filigrana dorada.
##   * Corpiño entallado reloj de arena con 6 costuras princesa en relieve y escote corazón/barco.
##   * Cuello Bardot doble drapeado con ribete dorado superior e inferior.
##   * Mangas de volante de 4 pétalos festoneados claramente separadas de los hombros.
##   * Cinturón satinado de bordes definidos + nudo rectangular fruncido esculpido (no esférico)
##     + broche de amatista tallada con 8 perlas + lazo 3D con volumen hueco real + cintas con corte en V.
##   * Maniquí parisino de lino con costuras de sastrería doradas en 3D y patas barrocas curvas.
## - ArrayMesh indexado directo con normales analíticas sin costuras, UVs, tangentes y caché incremental.

const SHADER_SEDA: Shader = preload("res://assets/shaders/seda_vestido_3d.gdshader")
const TOTAL_PASOS_PRECARGA: int = 12

static var _cache_mallas: Dictionary = {}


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
			_obtener_malla("nudo")
		8:
			_obtener_malla("oreja_izq")
		9:
			_obtener_malla("oreja_der")
		10:
			_obtener_malla("cinta_izq")
		11:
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
		"nudo":
			malla = _crear_malla_nudo_lazo()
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

	# 1. Materiales PBR calibrados (lavanda orquídea saturada y nítida, cero sobreexposición)
	var mat_seda_principal := ShaderMaterial.new()
	mat_seda_principal.shader = SHADER_SEDA
	mat_seda_principal.set_shader_parameter("color_base", Color(0.66, 0.29, 0.52))
	mat_seda_principal.set_shader_parameter("color_sombra", Color(0.20, 0.05, 0.18))
	mat_seda_principal.set_shader_parameter("color_brillo_seda", Color(0.88, 0.60, 0.78))
	mat_seda_principal.set_shader_parameter("color_oro", Color(0.95, 0.77, 0.34))
	mat_seda_principal.set_shader_parameter("rugosidad_seda", 0.38)
	mat_seda_principal.set_shader_parameter("amplitud_ondeo", 0.018)
	mat_seda_principal.set_shader_parameter("brillo_emision_borde", 0.035)
	mat_seda_principal.set_shader_parameter("escala_trama_u", 220.0)
	mat_seda_principal.set_shader_parameter("escala_trama_v", 240.0)

	var mat_seda_lazo := ShaderMaterial.new()
	mat_seda_lazo.shader = SHADER_SEDA
	mat_seda_lazo.set_shader_parameter("color_base", Color(0.75, 0.37, 0.61))
	mat_seda_lazo.set_shader_parameter("color_sombra", Color(0.27, 0.08, 0.24))
	mat_seda_lazo.set_shader_parameter("color_brillo_seda", Color(0.93, 0.68, 0.85))
	mat_seda_lazo.set_shader_parameter("color_oro", Color(0.96, 0.78, 0.36))
	mat_seda_lazo.set_shader_parameter("rugosidad_seda", 0.32)
	mat_seda_lazo.set_shader_parameter("amplitud_ondeo", 0.013)
	mat_seda_lazo.set_shader_parameter("brillo_emision_borde", 0.045)
	mat_seda_lazo.set_shader_parameter("escala_trama_u", 160.0)
	mat_seda_lazo.set_shader_parameter("escala_trama_v", 180.0)

	var mat_oro := StandardMaterial3D.new()
	mat_oro.albedo_color = Color(0.96, 0.78, 0.36)
	mat_oro.metallic = 0.92
	mat_oro.roughness = 0.18
	mat_oro.clearcoat_enabled = true
	mat_oro.clearcoat = 0.45
	mat_oro.emission_enabled = true
	mat_oro.emission = Color(0.94, 0.75, 0.32)
	mat_oro.emission_energy_multiplier = 0.14

	var mat_perla := StandardMaterial3D.new()
	mat_perla.albedo_color = Color(0.98, 0.95, 0.88)
	mat_perla.metallic = 0.18
	mat_perla.roughness = 0.14
	mat_perla.clearcoat_enabled = true
	mat_perla.clearcoat = 0.85
	mat_perla.emission_enabled = true
	mat_perla.emission = Color(0.96, 0.91, 0.82)
	mat_perla.emission_energy_multiplier = 0.18

	var mat_amatista := StandardMaterial3D.new()
	mat_amatista.albedo_color = Color(0.68, 0.26, 0.98)
	mat_amatista.metallic = 0.28
	mat_amatista.roughness = 0.08
	mat_amatista.clearcoat_enabled = true
	mat_amatista.clearcoat = 1.0
	mat_amatista.emission_enabled = true
	mat_amatista.emission = Color(0.74, 0.32, 1.0)
	mat_amatista.emission_energy_multiplier = 0.65

	var mat_lino_maniqui := StandardMaterial3D.new()
	mat_lino_maniqui.albedo_color = Color(0.94, 0.88, 0.79)
	mat_lino_maniqui.roughness = 0.72
	mat_lino_maniqui.metallic = 0.03
	mat_lino_maniqui.rim_enabled = true
	mat_lino_maniqui.rim = 0.18
	mat_lino_maniqui.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mat_madera_caoba := StandardMaterial3D.new()
	mat_madera_caoba.albedo_color = Color(0.28, 0.12, 0.10)
	mat_madera_caoba.roughness = 0.26
	mat_madera_caoba.metallic = 0.12
	mat_madera_caoba.clearcoat_enabled = true
	mat_madera_caoba.clearcoat = 0.45

	# 2. Maniquí Parisino de Alta Costura (base en y = 0.0 sobre el pedestal)
	var maniqui := _construir_maniqui(mat_lino_maniqui, mat_oro, mat_madera_caoba, mat_perla)
	raiz.add_child(maniqui)

	# 3. Vestido Lavanda 3D HD con silueta escultórica definida (y = 0.54 .. 2.02)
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

	var grupo_lazo := _construir_lazo_y_cinturon(mat_seda_lazo, mat_oro, mat_perla, mat_amatista)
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

	# Mástil central torneado con anillos decorativos de latón
	var mastil := MeshInstance3D.new()
	var cil_m := CylinderMesh.new()
	cil_m.top_radius = 0.030
	cil_m.bottom_radius = 0.042
	cil_m.height = 1.56
	cil_m.radial_segments = 32
	mastil.mesh = cil_m
	mastil.position = Vector3(0.0, 0.90, 0.0)
	mastil.material_override = mat_oro
	n.add_child(mastil)

	var cubo_base := MeshInstance3D.new()
	var cil_b := CylinderMesh.new()
	cil_b.top_radius = 0.088
	cil_b.bottom_radius = 0.128
	cil_b.height = 0.24
	cil_b.radial_segments = 32
	cubo_base.mesh = cil_b
	cubo_base.position = Vector3(0.0, 0.25, 0.0)
	cubo_base.material_override = mat_madera
	n.add_child(cubo_base)

	var aro_base := MeshInstance3D.new()
	var tor_b := TorusMesh.new()
	tor_b.inner_radius = 0.078
	tor_b.outer_radius = 0.142
	tor_b.rings = 36
	tor_b.ring_segments = 18
	aro_base.mesh = tor_b
	aro_base.position = Vector3(0.0, 0.36, 0.0)
	aro_base.material_override = mat_oro
	n.add_child(aro_base)

	# 3 Patas barrocas cabriolé en curva S con remate de bola dorada
	for i in range(3):
		var ang: float = float(i) * (TAU / 3.0) + 0.52
		var piv_pata := Node3D.new()
		piv_pata.rotation.y = ang
		n.add_child(piv_pata)

		# Tramo superior arqueado + tramo inferior estilizado
		var pata_sup := MeshInstance3D.new()
		var cap1 := CapsuleMesh.new()
		cap1.radius = 0.034
		cap1.height = 0.24
		cap1.radial_segments = 24
		pata_sup.mesh = cap1
		pata_sup.position = Vector3(0.15, 0.22, 0.0)
		pata_sup.rotation.z = deg_to_rad(68.0)
		pata_sup.material_override = mat_madera
		piv_pata.add_child(pata_sup)

		var pata_inf := MeshInstance3D.new()
		var cap2 := CapsuleMesh.new()
		cap2.radius = 0.028
		cap2.height = 0.28
		cap2.radial_segments = 24
		pata_inf.mesh = cap2
		pata_inf.position = Vector3(0.28, 0.11, 0.0)
		pata_inf.rotation.z = deg_to_rad(36.0)
		pata_inf.material_override = mat_madera
		piv_pata.add_child(pata_inf)

		var rodilla_oro := MeshInstance3D.new()
		var tor_r := TorusMesh.new()
		tor_r.inner_radius = 0.024
		tor_r.outer_radius = 0.044
		tor_r.rings = 20
		rodilla_oro.mesh = tor_r
		rodilla_oro.position = Vector3(0.22, 0.185, 0.0)
		rodilla_oro.rotation.z = deg_to_rad(45.0)
		rodilla_oro.material_override = mat_oro
		piv_pata.add_child(rodilla_oro)

		var pie_oro := MeshInstance3D.new()
		var esf_p := SphereMesh.new()
		esf_p.radius = 0.044
		esf_p.height = 0.068
		esf_p.radial_segments = 24
		pie_oro.mesh = esf_p
		pie_oro.position = Vector3(0.355, 0.034, 0.0)
		pie_oro.material_override = mat_oro
		piv_pata.add_child(pie_oro)

	# Busto y cuello torneado en lino marfil con finas costuras doradas de taller parisino
	var busto := MeshInstance3D.new()
	busto.mesh = _obtener_malla("busto")
	busto.material_override = mat_lino
	n.add_child(busto)

	# Costura central vertical del maniquí (detalle clásico de sastrería)
	for sz in [-1.0, 1.0]:
		var cost := MeshInstance3D.new()
		var cil_c := CylinderMesh.new()
		cil_c.top_radius = 0.004
		cil_c.bottom_radius = 0.004
		cil_c.height = 0.34
		cost.mesh = cil_c
		cost.position = Vector3(0.0, 2.04, sz * 0.125)
		cost.rotation.x = sz * deg_to_rad(-16.0)
		cost.material_override = mat_oro
		n.add_child(cost)

	# Collarín dorado + 12 perlas + remate de copa dorada en la cima del maniquí
	var collarin := MeshInstance3D.new()
	var tor_c := TorusMesh.new()
	tor_c.inner_radius = 0.068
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
		ep.radius = 0.0125
		ep.height = 0.025
		ep.radial_segments = 14
		perl_c.mesh = ep
		perl_c.position = Vector3(cos(ap) * 0.106, 2.246, sin(ap) * 0.106)
		perl_c.material_override = mat_perla
		n.add_child(perl_c)

	var finial_base := MeshInstance3D.new()
	var cil_f := CylinderMesh.new()
	cil_f.top_radius = 0.036
	cil_f.bottom_radius = 0.092
	cil_f.height = 0.11
	cil_f.radial_segments = 32
	finial_base.mesh = cil_f
	finial_base.position = Vector3(0.0, 2.30, 0.0)
	finial_base.material_override = mat_oro
	n.add_child(finial_base)

	var finial_perla := MeshInstance3D.new()
	var esf_f := SphereMesh.new()
	esf_f.radius = 0.072
	esf_f.height = 0.168
	esf_f.radial_segments = 32
	esf_f.rings = 20
	finial_perla.mesh = esf_f
	finial_perla.position = Vector3(0.0, 2.415, 0.0)
	finial_perla.material_override = mat_oro
	n.add_child(finial_perla)

	return n


static func _crear_malla_busto_maniqui() -> ArrayMesh:
	var segs_u: int = 56
	var segs_v: int = 28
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
			rx = lerpf(0.28, 0.252, t)
			rz = lerpf(0.20, 0.162, t)
		elif v < 0.72:
			var t: float = (v - 0.45) / 0.27
			var s: float = t * t * (3.0 - 2.0 * t)
			rx = lerpf(0.252, 0.092, s)
			rz = lerpf(0.162, 0.088, s)
		else:
			var t: float = (v - 0.72) / 0.28
			rx = lerpf(0.092, 0.082, t)
			rz = lerpf(0.088, 0.082, t)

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


## Malla arquitectónica HD (120×76 = ~18.240 triángulos):
## 12 pliegues marcados de arista nítida + labio físico en el dobladillo + corpiño con 6 costuras princesa.
static func _crear_malla_cuerpo_y_falda() -> ArrayMesh:
	var segs_u: int = 120
	var segs_v: int = 76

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
				# --- FALDA MIDI ESCULTÓRICA CON 12 PLIEGUES MARCADOS Y DOBLADILLO FÍSICO ---
				var tf: float = v / 0.62
				# Pequeño labio interior en los 2 primeros anillos (tf < 0.03) para grosor real del bajo
				var es_labio: bool = tf < 0.028
				var tf_eff: float = 0.028 if es_labio else tf
				var caida: float = 1.0 - ((tf_eff - 0.028) / 0.972)
				caida = clampf(caida, 0.0, 1.0)
				var curva_campana: float = pow(caida, 1.06)

				var onda_bajo: float = sin(ang * 12.0) * 0.028 * pow(caida, 2.2)
				y_base = lerpf(0.54, 1.44, (tf_eff - 0.028) / 0.972) + onda_bajo
				if es_labio:
					var t_lab: float = 1.0 - (tf / 0.028) # 0 en el filo -> 1 doblado hacia dentro
					y_base += t_lab * 0.018

				rx = lerpf(0.198, 0.745, curva_campana)
				rz = lerpf(0.162, 0.655, curva_campana)
				if es_labio:
					var t_lab: float = 1.0 - (tf / 0.028)
					rx -= t_lab * 0.026
					rz -= t_lab * 0.026

				# Perfil de pliegue afilado tipo costura francesa (crestas definidas y valles hondos)
				var c12: float = cos(ang * 12.0)
				var cresta_definida: float = signf(c12) * pow(absf(c12), 0.68)
				var onda_sec: float = sin(ang * 6.0 + 0.45) * 0.14
				var forma_pl: float = cresta_definida * 0.86 + onda_sec
				var amp_pliegue: float = 0.098 * pow(caida, 1.20)
				pliegue = forma_pl * amp_pliegue

				peso_tela = pow(caida, 1.45)
				ao_pliegue = clampf(0.38 + 0.62 * (0.5 + 0.5 * forma_pl) * (0.28 + 0.72 * caida), 0.32, 1.0)

				# Ribete dorado nítido justo en el filo + franja bordada HD justo encima
				if tf >= 0.022 and tf <= 0.044:
					trim_oro = 1.0 - absf(tf - 0.033) / 0.011
				if tf >= 0.034 and tf <= 0.142:
					mask_bordado = smoothstep(0.034, 0.046, tf) * (1.0 - smoothstep(0.122, 0.142, tf))
			else:
				# --- CORPIÑO ENTALLADO RELOJ DE ARENA CON 6 COSTURAS PRINCESA EN RELIEVE ---
				var tb: float = (v - 0.62) / 0.38
				# Escote corazón estilizado en el frente (+Z) y espalda elegante (-Z)
				var frente: float = maxf(0.0, sin(ang))
				var curva_escote: float = -0.072 * pow(frente, 1.8) * pow(tb, 2.2) - 0.042 * pow(maxf(0.0, -sin(ang)), 1.6) * pow(tb, 2.0)
				y_base = lerpf(1.44, 1.965, tb) + curva_escote

				var seno_busto: float = sin(tb * PI * 0.86)
				rx = lerpf(0.198, 0.320, pow(tb, 0.76)) + seno_busto * 0.028
				rz = lerpf(0.162, 0.228, pow(tb, 0.84)) + seno_busto * 0.046
				rz += frente * sin(tb * PI) * 0.044

				# 6 costuras princesa bien definidas subiendo desde la cintura
				var s_princesa: float = exp(-pow(sin(ang * 3.0), 2.0) * 65.0) * sin(tb * PI)
				pliegue = s_princesa * 0.0075
				peso_tela = 0.0
				ao_pliegue = clampf(0.84 - s_princesa * 0.24 + 0.14 * (0.5 + 0.5 * cos(ang * 6.0)), 0.56, 1.0)
				if tb > 0.945:
					trim_oro = (tb - 0.945) / 0.055

			var x: float = cos(ang) * (rx + pliegue)
			var z: float = sin(ang) * (rz + pliegue)
			fila_p.append(Vector3(x, y_base, z))
			fila_c.append(Color(peso_tela, ao_pliegue, trim_oro, mask_bordado))
			fila_uv.append(Vector2(u, v))

		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Enagua interior de tul festoneado HD (84×18)
static func _crear_malla_enagua_tul() -> ArrayMesh:
	var segs_u: int = 84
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
			var y: float = lerpf(0.495, 1.06, v) + sin(ang * 24.0) * 0.016 * pow(caida, 1.8)
			var r_base: float = lerpf(0.34, 0.65, caida)
			var pl: float = cos(ang * 24.0) * 0.034 * caida
			fila_p.append(Vector3(cos(ang) * (r_base + pl), y, sin(ang) * (r_base * 0.90 + pl)))
			var trim: float = 0.80 if v < 0.075 else 0.0
			fila_c.append(Color(pow(caida, 1.2), 0.70 + 0.30 * (0.5 + 0.5 * cos(ang * 24.0)), trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Cuello barco drapeado (Bardot) esculpido con doble borde nítido y caída corazón (96×24)
static func _crear_malla_cuello_drapeado() -> ArrayMesh:
	var segs_u: int = 96
	var segs_v: int = 24
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var perfil_doblez: float = pow(sin(v * PI), 0.65)
		var pliegue_h: float = sin(v * PI * 3.0) * 0.008 * perfil_doblez
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var ang: float = u * TAU
			var frente: float = maxf(0.0, sin(ang))
			var espalda: float = maxf(0.0, -sin(ang))
			var caida_escote: float = -0.082 * pow(frente, 1.45) - 0.056 * pow(espalda, 1.45)
			var y: float = lerpf(1.78, 2.02, v) + caida_escote * (0.50 + 0.50 * v)
			var rx: float = lerpf(0.368, 0.342, v) + perfil_doblez * 0.062 + pliegue_h
			var rz: float = lerpf(0.258, 0.232, v) + perfil_doblez * 0.050 + pliegue_h
			var pl_suave: float = cos(ang * 12.0) * 0.009 * perfil_doblez
			fila_p.append(Vector3(cos(ang) * (rx + pl_suave), y, sin(ang) * (rz + pl_suave)))
			var trim: float = 0.92 if (v < 0.075 or v > 0.93) else 0.0
			var ao: float = clampf(0.58 + 0.42 * perfil_doblez + pliegue_h * 12.0, 0.45, 1.0)
			fila_c.append(Color(0.14 * (1.0 - v), ao, trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Manga de volante de 4 pétalos festoneados claramente recortada sobre cada hombro (44×20)
static func _crear_malla_manga_volante(signo: float) -> ArrayMesh:
	var segs_u: int = 44
	var segs_v: int = 20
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
			var phi: float = lerpf(-PI * 0.50, PI * 0.50, u)
			# 4 pétalos definidos en el borde flotante del volante
			var petalo: float = sin(u * PI * 4.0)
			var onda_vol: float = (signf(petalo) * pow(absf(petalo), 0.72)) * 0.030 * pow(v, 1.15)
			var radio_h: float = lerpf(0.145, 0.275, pow(v, 0.92)) + onda_vol
			var x: float = signo * (lerpf(0.33, 0.545, pow(v, 0.88)) + cos(phi) * radio_h * 0.44)
			var z: float = sin(phi) * radio_h * 0.96
			var y: float = lerpf(1.945, 1.635, pow(v, 0.96)) + cos(phi) * 0.048 * (1.0 - v) + onda_vol * 0.55
			fila_p.append(Vector3(x, y, z))
			var trim: float = 0.92 if v > 0.91 else 0.0
			var ao: float = clampf(0.56 + 0.44 * (0.5 + 0.5 * petalo), 0.44, 1.0)
			fila_c.append(Color(v * 0.82, ao, trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, false, signo < 0.0)


## Cinturón + nudo rectangular esculpido + broche de amatista y perlas + lazo 3D definido + cintas en V
static func _construir_lazo_y_cinturon(mat_lazo: Material, mat_oro: Material, mat_perla: Material, mat_amatista: Material) -> Node3D:
	var g := Node3D.new()
	g.name = "CinturonYLazo3D"

	var mi_banda := MeshInstance3D.new()
	mi_banda.mesh = _obtener_malla("cinturon")
	mi_banda.material_override = mat_lazo
	g.add_child(mi_banda)

	# Nudo central rectangular fruncido esculpido en malla (aspecto real de cinta doblada, no bola)
	var mi_nudo := MeshInstance3D.new()
	mi_nudo.name = "NudoSatenEsculpido"
	mi_nudo.mesh = _obtener_malla("nudo")
	mi_nudo.position = Vector3(0.0, 1.442, 0.214)
	mi_nudo.material_override = mat_lazo
	mi_nudo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	g.add_child(mi_nudo)

	# Broche joya de Alta Costura montado sobre la cara frontal del nudo
	var broche_raiz := Node3D.new()
	broche_raiz.name = "BrocheAmatistaGala"
	broche_raiz.position = Vector3(0.0, 1.442, 0.268)
	g.add_child(broche_raiz)

	var engaste := MeshInstance3D.new()
	var tor_e := TorusMesh.new()
	tor_e.inner_radius = 0.020
	tor_e.outer_radius = 0.036
	tor_e.rings = 32
	tor_e.ring_segments = 18
	engaste.mesh = tor_e
	engaste.rotation.x = PI * 0.5
	engaste.material_override = mat_oro
	broche_raiz.add_child(engaste)

	var gema := MeshInstance3D.new()
	var cil_g := CylinderMesh.new()
	cil_g.top_radius = 0.014
	cil_g.bottom_radius = 0.025
	cil_g.height = 0.022
	cil_g.radial_segments = 8
	gema.mesh = cil_g
	gema.rotation.x = PI * 0.5
	gema.position = Vector3(0.0, 0.0, 0.009)
	gema.material_override = mat_amatista
	broche_raiz.add_child(gema)

	for i in range(8):
		var a: float = (float(i) / 8.0) * TAU
		var pr := MeshInstance3D.new()
		var ep := SphereMesh.new()
		ep.radius = 0.0085
		ep.height = 0.017
		ep.radial_segments = 14
		pr.mesh = ep
		pr.position = Vector3(cos(a) * 0.034, sin(a) * 0.038, 0.006)
		pr.material_override = mat_perla
		broche_raiz.add_child(pr)

	for clave_o in ["oreja_izq", "oreja_der"]:
		var oreja := MeshInstance3D.new()
		oreja.name = "OrejaLazo_%s" % ("Der" if clave_o == "oreja_der" else "Izq")
		oreja.mesh = _obtener_malla(clave_o)
		oreja.position = Vector3(0.0, 1.442, 0.214)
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
	var segs_u: int = 80
	var segs_v: int = 14
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var y: float = lerpf(1.384, 1.502, v)
		var perfil: float = pow(sin(v * PI), 0.55)
		var abom: float = perfil * 0.022
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u: float = float(iu) / float(segs_u)
			var ang: float = u * TAU
			fila_p.append(Vector3(cos(ang) * (0.214 + abom), y, sin(ang) * (0.178 + abom)))
			var trim: float = 0.94 if (v < 0.12 or v > 0.88) else 0.0
			fila_c.append(Color(0.0, 0.68 + 0.32 * perfil, trim, 0.0))
			fila_uv.append(Vector2(u, v))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, true, false)


## Nudo central rectangular de satén fruncido (bordes nítidos, cara frontal plana para el broche)
static func _crear_malla_nudo_lazo() -> ArrayMesh:
	var segs_u: int = 24
	var segs_v: int = 16
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v01: float = float(iv) / float(segs_v)
		var v: float = v01 * 2.0 - 1.0 # -1 abajo -> +1 arriba
		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u01: float = float(iu) / float(segs_u)
			var u: float = u01 * 2.0 - 1.0 # -1 izquierda -> +1 derecha
			# Ligeramente ceñido en el centro vertical y abombado con esquinas definidas
			var ancho_x: float = lerpf(0.048, 0.056, absf(v))
			var alto_y: float = 0.068
			var x: float = u * ancho_x
			var y: float = v * alto_y
			var z: float = 0.046 * pow(maxf(0.0, 1.0 - pow(absf(u), 3.2)), 0.45) * pow(maxf(0.0, 1.0 - pow(absf(v), 3.6)), 0.40)
			# Sutiles frunces verticales en el nudo
			z += cos(u * PI * 3.0) * 0.004 * (1.0 - v * v)
			fila_p.append(Vector3(x, y, z))
			var trim: float = 0.88 if absf(u) > 0.86 else 0.0
			var ao: float = clampf(0.68 + 0.32 * (1.0 - 0.4 * u * u - 0.3 * v * v), 0.50, 1.0)
			fila_c.append(Color(0.0, ao, trim, 0.0))
			fila_uv.append(Vector2(u01, v01))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, false, false)


## Oreja de lazo 3D arquitectónica con volumen hueco real, doblez central marcado y bordes nítidos (40×18)
static func _crear_malla_oreja_lazo(signo: float) -> ArrayMesh:
	var segs_t: int = 40
	var segs_w: int = 18
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for it in range(segs_t + 1):
		var t: float = float(it) / float(segs_t)
		var ang_bucle: float = t * TAU
		var s: float = sin(ang_bucle * 0.5) # 0 en el nudo -> 1 en el extremo externo de la lazada
		# Ancho de cinta acampanado con aristas definidas
		var ancho: float = lerpf(0.026, 0.122, pow(s, 0.66))
		var cx: float = signo * (0.026 + 0.225 * pow(s, 0.80))
		var cy: float = -0.068 * s + cos(ang_bucle) * 0.032 * s
		# Profundidad real de bucle abierto (cara delantera en +z, cara trasera pegada hacia el vestido)
		var cz: float = 0.024 + sin(ang_bucle) * 0.064 * s + 0.036 * s

		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iw in range(segs_w + 1):
			var u: float = float(iw) / float(segs_w)
			var w: float = u * 2.0 - 1.0
			# Pliegue central nítido de cinta fruncida + bordes planos firmes
			var curv: float = (1.0 - pow(absf(w), 2.4)) * 0.018 * s - exp(-w * w * 18.0) * 0.014 * s
			var p := Vector3(cx, cy + w * ancho * 0.90, cz + curv)
			fila_p.append(p)
			var trim: float = 0.92 if absf(w) > 0.89 else 0.0
			var sombra_int: float = 0.46 if sin(ang_bucle) < 0.0 else 1.0
			var ao: float = clampf((0.72 + 0.28 * (1.0 - exp(-w * w * 14.0))) * sombra_int, 0.34, 1.0)
			fila_c.append(Color(s * 0.28, ao, trim, 0.0))
			fila_uv.append(Vector2(t, u))
		pos_grid.append(fila_p)
		col_grid.append(fila_c)
		uv_grid.append(fila_uv)

	return _construir_malla_rejilla(pos_grid, col_grid, uv_grid, false, signo < 0.0)


## Cintas largas frontales con auténtico corte en V (cola de golondrina) y ribete dorado (32×14)
static func _crear_malla_cinta_colgante(signo: float) -> ArrayMesh:
	var segs_v: int = 32
	var segs_u: int = 14
	var pos_grid: Array[Array] = []
	var col_grid: Array[Array] = []
	var uv_grid: Array[Array] = []

	for iv in range(segs_v + 1):
		var v: float = float(iv) / float(segs_v)
		var ancho: float = lerpf(0.036, 0.094, pow(v, 0.82))
		var cx: float = signo * lerpf(0.026, 0.112, v)
		var cy: float = lerpf(1.41, 0.82, v)
		var cz: float = lerpf(0.242, 0.605, pow(v, 1.04)) + sin(v * PI) * 0.032

		var fila_p: Array[Vector3] = []
		var fila_c: Array[Color] = []
		var fila_uv: Array[Vector2] = []
		for iu in range(segs_u + 1):
			var u01: float = float(iu) / float(segs_u)
			var u: float = u01 * 2.0 - 1.0
			# Corte en V pronunciado de cola de golondrina al final de la cinta
			var muesca_v: float = (1.0 - absf(u)) * 0.068 * pow(v, 4.2)
			var y_corte: float = cy + muesca_v
			var x: float = cx + u * ancho
			var z: float = cz - absf(u) * 0.010
			fila_p.append(Vector3(x, y_corte, z))
			var trim: float = 0.90 if (absf(u) > 0.87 or v > 0.955) else 0.0
			fila_c.append(Color(pow(v, 1.2) * 0.82, 0.72 + 0.28 * (1.0 - u * u), trim, 0.0))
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
