@tool
extends Node3D

## Vista previa ligera en tiempo real del Shift Dress 3D dentro del editor de Godot.
## Abre `res://scenes/cinematics/vestido_3d_preview.tscn` en la pestaña 3D del editor
## para inspeccionar el modelado paramétrico sin necesidad de ejecutar el juego.
## Los nodos generados no establecen `owner`, por lo que el archivo `.tscn` permanece ligero.

const ALTURA_PEDESTAL: float = 0.24

@export_range(-180.0, 180.0, 1.0) var rotacion_grados: float = 0.0:
	set(valor):
		rotacion_grados = valor
		if _pivote != null and is_instance_valid(_pivote):
			_pivote.rotation_degrees.y = rotacion_grados

@export var girar_automaticamente: bool = true
@export_range(0.0, 90.0, 1.0) var velocidad_giro: float = 18.0

@export var modo_purpura_eterna: bool = false:
	set(valor):
		modo_purpura_eterna = valor
		_aplicar_modo_seda()

@export var reconstruir_ahora: bool = false:
	set(valor):
		reconstruir_ahora = false
		if is_inside_tree():
			_construir_escena_preview()

var _contenedor: Node3D = null
var _pivote: Node3D = null
var _materiales_seda: Array[ShaderMaterial] = []


func _ready() -> void:
	_construir_escena_preview()


func _process(delta: float) -> void:
	if girar_automaticamente and _pivote != null and is_instance_valid(_pivote):
		_pivote.rotate_y(deg_to_rad(velocidad_giro) * delta)


func _construir_escena_preview() -> void:
	for hijo in get_children():
		if hijo.name == "_PreviewVestido3D":
			remove_child(hijo)
			hijo.queue_free()

	_materiales_seda.clear()
	_contenedor = Node3D.new()
	_contenedor.name = "_PreviewVestido3D"
	add_child(_contenedor)

	# 1. Entorno calibrado PBR (equivalente al Escaparate de la Gran Gala)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.025, 0.085)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.20, 0.38)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.96
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_strength = 0.48
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.28
	world_env.environment = env
	_contenedor.add_child(world_env)

	# 2. Pedestal circular ligero de atelier (mármol oscuro + aro dorado)
	var mat_ped := StandardMaterial3D.new()
	mat_ped.albedo_color = Color(0.14, 0.06, 0.14)
	mat_ped.roughness = 0.24
	mat_ped.metallic = 0.12

	var mat_oro := StandardMaterial3D.new()
	mat_oro.albedo_color = Color(0.95, 0.78, 0.36)
	mat_oro.metallic = 0.90
	mat_oro.roughness = 0.20

	var base := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 1.05
	cil.bottom_radius = 1.15
	cil.height = ALTURA_PEDESTAL
	cil.radial_segments = 48
	base.mesh = cil
	base.position = Vector3(0.0, ALTURA_PEDESTAL * 0.5, 0.0)
	base.material_override = mat_ped
	_contenedor.add_child(base)

	var aro := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.01
	tor.outer_radius = 1.08
	tor.rings = 48
	aro.mesh = tor
	aro.position = Vector3(0.0, ALTURA_PEDESTAL, 0.0)
	aro.material_override = mat_oro
	_contenedor.add_child(aro)

	# 3. Vestido + Maniquí Estrella (ConstructorVestido3D)
	_pivote = Node3D.new()
	_pivote.name = "PivoteVestido"
	_pivote.position = Vector3(0.0, ALTURA_PEDESTAL, 0.0)
	_pivote.rotation_degrees.y = rotacion_grados
	_contenedor.add_child(_pivote)

	var conjunto: Dictionary = ConstructorVestido3D.construir_conjunto_completo()
	var raiz_vestido: Node3D = conjunto.get("raiz", null) as Node3D
	if raiz_vestido != null:
		_pivote.add_child(raiz_vestido)

	var mats: Array = conjunto.get("materiales_seda", [])
	for m in mats:
		if m is ShaderMaterial:
			_materiales_seda.append(m as ShaderMaterial)
	_aplicar_modo_seda()

	# 4. Iluminación de estudio de 3 puntos (clave champán + contra lila + relleno suave)
	var centro := Vector3(0.0, ALTURA_PEDESTAL + 1.42, 0.0)

	var luz_clave := SpotLight3D.new()
	luz_clave.position = Vector3(2.8, 5.0, 3.8)
	luz_clave.light_color = Color(1.0, 0.93, 0.82)
	luz_clave.light_energy = 4.2
	luz_clave.spot_range = 16.0
	luz_clave.spot_angle = 36.0
	luz_clave.shadow_enabled = true
	_contenedor.add_child(luz_clave)
	luz_clave.look_at(centro, Vector3.UP)

	var luz_rim := SpotLight3D.new()
	luz_rim.position = Vector3(-2.7, 4.4, -3.3)
	luz_rim.light_color = Color(0.84, 0.56, 1.0)
	luz_rim.light_energy = 3.6
	luz_rim.spot_range = 16.0
	luz_rim.spot_angle = 40.0
	_contenedor.add_child(luz_rim)
	luz_rim.look_at(centro, Vector3.UP)

	var luz_fill := SpotLight3D.new()
	luz_fill.position = Vector3(-3.2, 2.5, 2.8)
	luz_fill.light_color = Color(0.96, 0.88, 1.0)
	luz_fill.light_energy = 1.9
	luz_fill.spot_range = 14.0
	luz_fill.spot_angle = 48.0
	_contenedor.add_child(luz_fill)
	luz_fill.look_at(centro, Vector3.UP)

	var luz_pedestal := OmniLight3D.new()
	luz_pedestal.position = Vector3(0.0, ALTURA_PEDESTAL + 0.36, 0.48)
	luz_pedestal.light_color = Color(1.0, 0.84, 0.48)
	luz_pedestal.light_energy = 1.15
	luz_pedestal.omni_range = 4.0
	_contenedor.add_child(luz_pedestal)

	# 5. Cámara encuadrada para probar también con F6 (Ejecutar escena actual)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.92, 3.95)
	cam.fov = 38.0
	_contenedor.add_child(cam)
	cam.look_at(Vector3(0.0, ALTURA_PEDESTAL + 1.32, 0.0), Vector3.UP)
	if not Engine.is_editor_hint():
		cam.current = true


func _aplicar_modo_seda() -> void:
	var val: float = 0.82 if modo_purpura_eterna else 0.0
	for sm in _materiales_seda:
		if sm != null:
			sm.set_shader_parameter("intensidad_purpura_eterna", val)
