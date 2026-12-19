class_name GestorSFX
extends RefCounted

## Gestor centralizado de efectos de sonido (SFX) para SHIFT Dress.
## No requiere Autoload: crea automáticamente un pool ligero de AudioStreamPlayer en el árbol raíz,
## con process_mode ALWAYS para funcionar también en pausas, menús y cinemáticas.

const RUTAS_SFX: Dictionary = {
	"tela_giro": "res://assets/audio/sfx/sfx_tela_giro.wav",
	"charco": "res://assets/audio/sfx/sfx_charco.wav",
	"limpieza": "res://assets/audio/sfx/sfx_limpieza.wav",
	"jabon": "res://assets/audio/sfx/sfx_jabon.wav",
	"manantial": "res://assets/audio/sfx/sfx_manantial.wav",
	"maniqui": "res://assets/audio/sfx/sfx_maniqui.wav",
	"puerta_desbloqueada": "res://assets/audio/sfx/sfx_puerta_desbloqueada.wav",
	"puerta_abrir": "res://assets/audio/sfx/sfx_puerta_abrir.wav",
	"espejo": "res://assets/audio/sfx/sfx_espejo.wav",
	"alerta_modista": "res://assets/audio/sfx/sfx_alerta_modista.wav",
	"tijeras": "res://assets/audio/sfx/sfx_tijeras.wav",
	"atrapado_modista": "res://assets/audio/sfx/sfx_atrapado_modista.wav",
	"alerta_segurata": "res://assets/audio/sfx/sfx_alerta_segurata.wav",
	"taser": "res://assets/audio/sfx/sfx_taser.wav",
	"ascensor_reja": "res://assets/audio/sfx/sfx_ascensor_reja.wav",
	"ascensor_bajada": "res://assets/audio/sfx/sfx_ascensor_bajada.wav",
	"ascensor_campana": "res://assets/audio/sfx/sfx_ascensor_campana.wav",
	"pincho": "res://assets/audio/sfx/sfx_pincho.wav",
	"fuego": "res://assets/audio/sfx/sfx_fuego.wav",
	"apagar_fuego": "res://assets/audio/sfx/sfx_apagar_fuego.wav",
	"victoria": "res://assets/audio/sfx/sfx_victoria.wav",
	"boton": "res://assets/audio/sfx/sfx_boton.wav",
	"pergamino_abrir": "res://assets/audio/sfx/sfx_pergamino_abrir.wav",
	"pergamino_cerrar": "res://assets/audio/sfx/sfx_pergamino_cerrar.wav",
	"cristal_activar": "res://assets/audio/sfx/sfx_cristal_activar.wav",
	"cristal_error": "res://assets/audio/sfx/sfx_cristal_error.wav",
	"reja_magica": "res://assets/audio/sfx/sfx_reja_magica.wav",
	"cofre_abrir": "res://assets/audio/sfx/sfx_cofre_abrir.wav",
	"invisibilidad_fin": "res://assets/audio/sfx/sfx_invisibilidad_fin.wav",
	"lava": "res://assets/audio/sfx/sfx_lava.wav",
	"puerta_bloqueada": "res://assets/audio/sfx/sfx_puerta_bloqueada.wav",
	"golem_alerta": "res://assets/audio/sfx/sfx_golem_alerta.wav",
	"vestido_derrota": "res://assets/audio/sfx/sfx_vestido_derrota.wav",
	"aplausos_final": "res://assets/audio/sfx/sfx_aplausos_final.wav",
	"lavadora_puerta": "res://assets/audio/sfx/sfx_lavadora_puerta.wav",
	"lavadora_centrifugado": "res://assets/audio/sfx/sfx_lavadora_centrifugado.wav",
	"lavadora_ding": "res://assets/audio/sfx/sfx_lavadora_ding.wav",
	"secreto_caverna": "res://assets/audio/sfx/sfx_secreto_caverna.wav",
	"melodia_geoda": "res://assets/audio/sfx/sfx_melodia_geoda.wav",
	"crescendo_gala_3d": "res://assets/audio/sfx/sfx_crescendo_gala_3d.wav",
	"vapor": "res://assets/audio/sfx/sfx_vapor.wav",
	"aspiradora": "res://assets/audio/sfx/sfx_aspiradora.wav"
}

const POOL_SIZE: int = 10

static var _cache_streams: Dictionary = {}
static var _pool: Array[AudioStreamPlayer] = []
static var _indice_pool: int = 0
static var _contenedor: Node = null


static func reproducir(nombre: String, volumen_db: float = -4.0, pitch: float = 1.0) -> void:
	if not RUTAS_SFX.has(nombre):
		return

	var stream: AudioStream = _obtener_stream(nombre)
	if stream == null:
		return

	_asegurar_pool()
	if _pool.is_empty():
		return

	var reproductor: AudioStreamPlayer = _pool[_indice_pool]
	_indice_pool = (_indice_pool + 1) % _pool.size()
	if not is_instance_valid(reproductor):
		return

	reproductor.stream = stream
	reproductor.volume_db = volumen_db
	reproductor.pitch_scale = clampf(pitch, 0.5, 2.0)
	if reproductor.is_inside_tree():
		reproductor.play()
	else:
		reproductor.call_deferred("play")


static func detener_todos() -> void:
	for reproductor in _pool:
		if is_instance_valid(reproductor) and reproductor.playing:
			reproductor.stop()


static func _obtener_stream(nombre: String) -> AudioStream:
	if _cache_streams.has(nombre):
		return _cache_streams[nombre] as AudioStream
	var ruta: String = String(RUTAS_SFX[nombre])
	if not ResourceLoader.exists(ruta):
		return null
	var res: Resource = load(ruta)
	if res is AudioStream:
		_cache_streams[nombre] = res
		return res as AudioStream
	return null


static func _asegurar_pool() -> void:
	if _contenedor != null and is_instance_valid(_contenedor) and not _pool.is_empty():
		return

	var main_loop: MainLoop = Engine.get_main_loop()
	if not (main_loop is SceneTree):
		return
	var root: Window = (main_loop as SceneTree).root
	if root == null:
		return

	_pool.clear()
	_contenedor = Node.new()
	_contenedor.name = "GestorSFXPool"
	_contenedor.process_mode = Node.PROCESS_MODE_ALWAYS
	root.call_deferred("add_child", _contenedor)

	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SFX_%d" % i
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		_contenedor.add_child(player)
		_pool.append(player)
