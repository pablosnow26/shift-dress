class_name PulidoVisualEscena
extends RefCounted

## Eleva el acabado visual de cualquier nivel de SHIFT Dress sin alterar su geometría:
## 1. Bloom 2D HDR sutil (WorldEnvironment en modo BG_CANVAS) para luces, cristales, lava y brillos.
## 2. Viñeta cinematográfica suave adaptada al bioma (bajo el HUD en layer 0).
## 3. Atmósfera cálida de focos y motas de polvo dorado en Boutique y Taller (Niveles 1 y 2).
## 4. Filtrado LINEAR_WITH_MIPMAPS automático para sprites de alta resolución escalados hacia abajo.

const SHADER_VINETA: Shader = preload("res://assets/shaders/vineta_cinematografica.gdshader")


static func aplicar(escena: Node, tema: String = "boutique") -> void:
	if escena == null:
		return
	_anadir_bloom_2d(escena, tema)
	_anadir_vineta_cinematografica(escena, tema)
	if tema == "boutique" or tema == "taller" or tema == "backstage":
		_anadir_atmosfera_boutique(escena, tema)
	_optimizar_mipmaps_sprites(escena)
	_afilar_fuentes_escena(escena)


static func _anadir_bloom_2d(escena: Node, tema: String) -> void:
	if escena.get_node_or_null("EntornoBloom2D") != null:
		return

	var we := WorldEnvironment.new()
	we.name = "EntornoBloom2D"
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Umbral > 1.18 para que NINGÚN texto, bocadillo ni color blanco normal (1.0) se difumine con bloom
	env.glow_hdr_threshold = 1.18
	env.glow_hdr_scale = 1.5
	env.glow_strength = 0.78

	match tema:
		"caverna":
			env.glow_intensity = 0.34
			env.glow_bloom = 0.04
		"santuario":
			env.glow_intensity = 0.32
			env.glow_bloom = 0.03
		_:
			env.glow_intensity = 0.24
			env.glow_bloom = 0.025

	we.environment = env
	escena.add_child(we)


static func _anadir_vineta_cinematografica(escena: Node, tema: String) -> void:
	if escena.get_node_or_null("CapaVinetaVisual") != null:
		return

	var capa := CanvasLayer.new()
	capa.name = "CapaVinetaVisual"
	# Layer 0: sobre el mundo 2D pero estrictamente debajo de HUD y PergaminoUI (layer 1)
	capa.layer = 0

	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mat := ShaderMaterial.new()
	mat.shader = SHADER_VINETA
	match tema:
		"boutique":
			mat.set_shader_parameter("color_vineta", Color(0.16, 0.08, 0.11, 1.0))
			mat.set_shader_parameter("intensidad", 0.22)
			mat.set_shader_parameter("radio", 0.78)
			mat.set_shader_parameter("suavidad", 0.50)
		"taller":
			mat.set_shader_parameter("color_vineta", Color(0.15, 0.07, 0.13, 1.0))
			mat.set_shader_parameter("intensidad", 0.25)
			mat.set_shader_parameter("radio", 0.76)
			mat.set_shader_parameter("suavidad", 0.48)
		"backstage":
			mat.set_shader_parameter("color_vineta", Color(0.14, 0.05, 0.08, 1.0))
			mat.set_shader_parameter("intensidad", 0.24)
			mat.set_shader_parameter("radio", 0.76)
			mat.set_shader_parameter("suavidad", 0.48)
		"caverna":
			mat.set_shader_parameter("color_vineta", Color(0.06, 0.04, 0.11, 1.0))
			mat.set_shader_parameter("intensidad", 0.34)
			mat.set_shader_parameter("radio", 0.74)
			mat.set_shader_parameter("suavidad", 0.48)
		"santuario":
			mat.set_shader_parameter("color_vineta", Color(0.07, 0.03, 0.14, 1.0))
			mat.set_shader_parameter("intensidad", 0.36)
			mat.set_shader_parameter("radio", 0.72)
			mat.set_shader_parameter("suavidad", 0.48)
		_:
			mat.set_shader_parameter("color_vineta", Color(0.10, 0.05, 0.12, 1.0))
			mat.set_shader_parameter("intensidad", 0.24)

	rect.material = mat
	capa.add_child(rect)
	escena.add_child(capa)


static func _anadir_atmosfera_boutique(escena: Node, tema: String) -> void:
	if escena.get_node_or_null("AtmosferaBoutique") != null:
		return

	var raiz := Node2D.new()
	raiz.name = "AtmosferaBoutique"
	raiz.z_index = 9

	var mat_add := CanvasItemMaterial.new()
	mat_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Focos cálidos de escaparate que aportan profundidad sin restar visibilidad
	var focos: Array[Dictionary] = [
		{"pos": Vector2(210.0, 210.0), "esc": Vector2(3.6, 3.2), "col": Color(1.0, 0.90, 0.72, 0.14)},
		{"pos": Vector2(640.0, 350.0), "esc": Vector2(4.4, 3.6), "col": Color(1.0, 0.93, 0.80, 0.12)},
		{"pos": Vector2(1060.0, 260.0), "esc": Vector2(3.6, 3.4), "col": Color(0.98, 0.84, 0.96, 0.15)}
	]
	if tema == "taller":
		focos[2]["col"] = Color(1.0, 0.84, 0.74, 0.15)
	elif tema == "backstage":
		focos[0]["col"] = Color(1.0, 0.86, 0.62, 0.16)
		focos[1]["col"] = Color(0.96, 0.74, 0.82, 0.13)
		focos[2]["col"] = Color(1.0, 0.82, 0.56, 0.17)

	for f in focos:
		var sp := Sprite2D.new()
		sp.texture = _crear_radial(128, f["col"] as Color)
		sp.position = f["pos"] as Vector2
		sp.scale = f["esc"] as Vector2
		sp.material = mat_add
		raiz.add_child(sp)

	# Motas doradas muy suaves flotando en la luz de la tienda
	var motas := GPUParticles2D.new()
	motas.position = Vector2(640.0, 360.0)
	motas.amount = 26
	motas.lifetime = 4.8
	motas.z_index = 10
	motas.texture = _crear_radial(12, Color.WHITE)
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_disable_z = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(580.0, 310.0, 0.0)
	pm.direction = Vector3(0.25, -1.0, 0.0)
	pm.spread = 35.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 18.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.18
	pm.scale_max = 0.46
	var pg := Gradient.new()
	pg.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	pg.colors = PackedColorArray([
		Color(1.0, 0.92, 0.72, 0.0),
		Color(1.0, 0.94, 0.78, 0.42),
		Color(1.0, 0.90, 0.95, 0.0)
	])
	var pgt := GradientTexture1D.new()
	pgt.gradient = pg
	pm.color_ramp = pgt
	motas.process_material = pm
	raiz.add_child(motas)

	escena.add_child(raiz)


static func _optimizar_mipmaps_sprites(nodo: Node) -> void:
	if nodo is Sprite2D:
		var sp: Sprite2D = nodo as Sprite2D
		if sp.texture != null and sp.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
			var w: int = sp.texture.get_width()
			var h: int = sp.texture.get_height()
			var escala_max: float = maxf(absf(sp.scale.x), absf(sp.scale.y))
			if (w >= 384 or h >= 384) and escala_max < 0.85:
				sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for hijo in nodo.get_children():
		_optimizar_mipmaps_sprites(hijo)


## Asegura rasterizado nativo 1:1 HiDPI (auto-oversampling + subpixel auto + hinting ligero)
## evitando escalados fraccionales borrosos en pantallas 1080p/1440p/4K.
static func _afilar_fuentes_escena(nodo: Node) -> void:
	if nodo is Control:
		var ctrl: Control = nodo as Control
		if ctrl.has_theme_font_override("font"):
			var f: Font = ctrl.get_theme_font("font")
			if f is SystemFont:
				var sf: SystemFont = f as SystemFont
				sf.oversampling = 0.0
				sf.hinting = TextServer.HINTING_LIGHT
				sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	for hijo in nodo.get_children():
		_afilar_fuentes_escena(hijo)


static func _crear_radial(tam: int, col: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.30), Color(col.r, col.g, col.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = tam
	gt.height = tam
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	return gt
