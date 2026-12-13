class_name EstadoPartida
extends RefCounted

## Estado persistente entre recargas de escena (sin necesidad de Autoload extra).
## Gestiona:
## - Toggle de desarrollador (F2) para movimiento libre vs. zig-zag puro.
## - Opción A de respawn: al morir (0%), reapareces en el mismo nivel al 60% de integridad.
## - Checkpoint de maniquí: si ya vestiste el maniquí antes de morir, al reaparecer
##   el maniquí sigue vestido y la puerta de salida permanece abierta para salir directo.

const INTEGRIDAD_RESPAWN_TRAS_MUERTE: int = 60

static var modo_dev_movimiento_libre: bool = false
static var _muertes_por_escena: Dictionary = {}
static var _meta_completada_por_escena: Dictionary = {} # ruta -> { "integridad": int, "textura": Texture2D }
static var _semilla_procedural_por_escena: Dictionary = {}
static var _limpieza_usada_por_escena: Dictionary = {} # ruta -> bool
static var _jabones_consumidos_por_escena: Dictionary = {} # ruta -> Dictionary { id_jabon: true }


static func registrar_muerte(ruta_escena: String) -> void:
	if ruta_escena == "":
		return
	var previas: int = int(_muertes_por_escena.get(ruta_escena, 0))
	_muertes_por_escena[ruta_escena] = previas + 1
	# Si mueres ANTES de completar el maniquí, limpiamos la semilla para que el siguiente intento baraje el mapa
	if not tiene_meta_completada(ruta_escena) and _semilla_procedural_por_escena.has(ruta_escena):
		_semilla_procedural_por_escena.erase(ruta_escena)


static func registrar_meta_completada(ruta_escena: String, integridad_final: int, textura_vestido: Texture2D = null) -> void:
	if ruta_escena == "":
		return
	_meta_completada_por_escena[ruta_escena] = {
		"integridad": integridad_final,
		"textura": textura_vestido
	}


static func tiene_meta_completada(ruta_escena: String) -> bool:
	return ruta_escena != "" and _meta_completada_por_escena.has(ruta_escena)


static func obtener_datos_meta(ruta_escena: String) -> Dictionary:
	if tiene_meta_completada(ruta_escena):
		return _meta_completada_por_escena[ruta_escena]
	return {}


static func obtener_o_crear_semilla(ruta_escena: String) -> int:
	if ruta_escena != "" and _semilla_procedural_por_escena.has(ruta_escena):
		return int(_semilla_procedural_por_escena[ruta_escena])
	var nueva_semilla: int = int(Time.get_ticks_usec()) ^ randi()
	if ruta_escena != "":
		_semilla_procedural_por_escena[ruta_escena] = nueva_semilla
	return nueva_semilla


static func registrar_limpieza_usada(ruta_escena: String) -> void:
	if ruta_escena == "":
		return
	_limpieza_usada_por_escena[ruta_escena] = true


static func es_limpieza_usada(ruta_escena: String) -> bool:
	return ruta_escena != "" and bool(_limpieza_usada_por_escena.get(ruta_escena, false))


static func registrar_jabon_consumido(ruta_escena: String, id_jabon: String) -> void:
	if ruta_escena == "" or id_jabon == "":
		return
	if not _jabones_consumidos_por_escena.has(ruta_escena):
		_jabones_consumidos_por_escena[ruta_escena] = {}
	var mapa: Dictionary = _jabones_consumidos_por_escena[ruta_escena]
	mapa[id_jabon] = true


static func es_jabon_consumido(ruta_escena: String, id_jabon: String) -> bool:
	if ruta_escena == "" or id_jabon == "":
		return false
	if not _jabones_consumidos_por_escena.has(ruta_escena):
		return false
	var mapa: Dictionary = _jabones_consumidos_por_escena[ruta_escena]
	return bool(mapa.get(id_jabon, false))


static func limpiar_muertes(ruta_escena: String) -> void:
	if ruta_escena == "":
		return
	_muertes_por_escena.erase(ruta_escena)
	_meta_completada_por_escena.erase(ruta_escena)
	_semilla_procedural_por_escena.erase(ruta_escena)
	_limpieza_usada_por_escena.erase(ruta_escena)
	_jabones_consumidos_por_escena.erase(ruta_escena)


static func tiene_penalizacion(ruta_escena: String) -> bool:
	return int(_muertes_por_escena.get(ruta_escena, 0)) > 0


static func obtener_intentos(ruta_escena: String) -> int:
	return int(_muertes_por_escena.get(ruta_escena, 0)) + 1


static func obtener_integridad_inicial(ruta_escena: String) -> int:
	if tiene_penalizacion(ruta_escena):
		return INTEGRIDAD_RESPAWN_TRAS_MUERTE
	return 100
