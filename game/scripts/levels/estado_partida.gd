class_name EstadoPartida
extends RefCounted

## Estado persistente entre recargas de escena (sin necesidad de Autoload extra).
## Gestiona:
## - Toggle de desarrollador (F2) para movimiento libre vs. zig-zag puro.
## - Opción A de respawn: al morir (0%), reapareces en el mismo nivel al 60% de integridad.
## - Checkpoint de maniquí: si ya vestiste el maniquí antes de morir, al reaparecer
##   el maniquí sigue vestido y la puerta de salida permanece abierta para salir directo.

const INTEGRIDAD_RESPAWN_TRAS_MUERTE: int = 60
const PENALIZACION_POR_CAIDA_EXTRA: int = 75
const RUTA_GUARDADO_PROGRESO: String = "user://shift_dress_progreso.cfg"
const ORDEN_RANGOS: Dictionary = {"": 0, "C": 1, "B": 2, "A": 3, "S": 4}

static var modo_dev_movimiento_libre: bool = false
static var pendiente_iris_entrada: bool = false
static var _muertes_por_escena: Dictionary = {}
static var _meta_completada_por_escena: Dictionary = {} # ruta -> { "integridad": int, "textura": Texture2D }
static var _puzzle_resuelto_por_escena: Dictionary = {} # ruta -> bool (ej. reja de los 4 cristales del N4)
static var _semilla_procedural_por_escena: Dictionary = {}
static var _limpieza_usada_por_escena: Dictionary = {} # ruta -> bool
static var _jabones_consumidos_por_escena: Dictionary = {} # ruta -> Dictionary { id_jabon: true }
static var _progreso_niveles: Dictionary = {} # Progreso de la sesión actual (se reinicia al cerrar el juego)
static var _campana_actual: Dictionary = {} # Resultados reales de la partida/run en curso (Resumen Final)
static var _secretos_descubiertos: Dictionary = {} # numero_nivel -> true (se registra al instante de hallarlo)
static var _progreso_cargado: bool = false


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


static func registrar_puzzle_resuelto(ruta_escena: String) -> void:
	if ruta_escena == "":
		return
	_puzzle_resuelto_por_escena[ruta_escena] = true


static func es_puzzle_resuelto(ruta_escena: String) -> bool:
	return ruta_escena != "" and bool(_puzzle_resuelto_por_escena.get(ruta_escena, false))


static func limpiar_muertes(ruta_escena: String) -> void:
	if ruta_escena == "":
		return
	_muertes_por_escena.erase(ruta_escena)
	_meta_completada_por_escena.erase(ruta_escena)
	_puzzle_resuelto_por_escena.erase(ruta_escena)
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


static func reiniciar_estado_jugable() -> void:
	_muertes_por_escena.clear()
	_meta_completada_por_escena.clear()
	_puzzle_resuelto_por_escena.clear()
	_semilla_procedural_por_escena.clear()
	_limpieza_usada_por_escena.clear()
	_jabones_consumidos_por_escena.clear()
	_campana_actual.clear()
	_secretos_descubiertos.clear()


static func registrar_secreto_nivel(numero_nivel: int) -> void:
	_asegurar_progreso_cargado()
	if numero_nivel <= 0:
		return
	_secretos_descubiertos[numero_nivel] = true
	if _progreso_niveles.has(numero_nivel):
		_progreso_niveles[numero_nivel]["secreto"] = true
	else:
		_progreso_niveles[numero_nivel] = {
			"completado": false,
			"rango": "",
			"integridad": 0,
			"puntuacion": 0,
			"secreto": true,
			"intentos": 0
		}
	if _campana_actual.has(numero_nivel):
		_campana_actual[numero_nivel]["secreto"] = true


static func tiene_secreto_nivel(numero_nivel: int) -> bool:
	if bool(_secretos_descubiertos.get(numero_nivel, false)):
		return true
	if _progreso_niveles.has(numero_nivel) and bool(_progreso_niveles[numero_nivel].get("secreto", false)):
		return true
	return false


static func calcular_rango(integridad: int) -> String:
	if integridad >= 90:
		return "S"
	elif integridad >= 70:
		return "A"
	elif integridad >= 45:
		return "B"
	return "C"


static func calcular_estrellas(integridad: int) -> int:
	if integridad >= 90:
		return 3
	elif integridad >= 70:
		return 2
	elif integridad >= 45:
		return 1
	return 0


static func calcular_penalizacion_intentos(intentos: int) -> int:
	# 1.er intento: +150 pts | 2.º intento: margen sin resta | 3.er intento o más: -75 pts por cada caída extra
	return maxi(0, intentos - 2) * PENALIZACION_POR_CAIDA_EXTRA


static func calcular_puntuacion(integridad: int, secreto_encontrado: bool, intentos: int) -> int:
	var base: int = clampi(integridad, 0, 100) * 10
	var bono_secreto: int = 250 if secreto_encontrado else 0
	var bono_impecable: int = 150 if intentos <= 1 else 0
	var penalizacion: int = calcular_penalizacion_intentos(intentos)
	return maxi(0, base + bono_secreto + bono_impecable - penalizacion)


static func _asegurar_progreso_cargado() -> void:
	# Las estadísticas y puntuaciones viven solo en memoria durante la sesión y se reinician al salir del juego.
	# Conservamos únicamente las preferencias de música de GestorMusica en disco.
	if _progreso_cargado:
		return
	_progreso_cargado = true
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_GUARDADO_PROGRESO) != OK:
		return
	var hubo_legado: bool = false
	for n in range(1, 5):
		var sec: String = "nivel_%d" % n
		if cfg.has_section(sec):
			cfg.erase_section(sec)
			hubo_legado = true
	if hubo_legado:
		cfg.save(RUTA_GUARDADO_PROGRESO)


static func registrar_victoria_nivel(numero_nivel: int, integridad: int, puntuacion: int, rango: String, secreto: bool, intentos: int = 1) -> void:
	_asegurar_progreso_cargado()
	if numero_nivel <= 0:
		return

	var secreto_final: bool = secreto or tiene_secreto_nivel(numero_nivel)
	if secreto_final:
		_secretos_descubiertos[numero_nivel] = true

	# 1. Guardamos el resultado REAL de la partida actual (para calcular medias y rangos exactos al final)
	var registro: Dictionary = {
		"completado": true,
		"rango": rango,
		"integridad": clampi(integridad, 0, 100),
		"puntuacion": maxi(0, puntuacion),
		"secreto": secreto_final,
		"intentos": maxi(1, intentos)
	}
	_campana_actual[numero_nivel] = registro

	# 2. Actualizamos el resumen de la sesión actual (sin persistir en disco al cerrar el juego)
	_progreso_niveles[numero_nivel] = registro.duplicate()


static func tiene_datos_campana_actual() -> bool:
	return not _campana_actual.is_empty()


## Devuelve los resultados de la partida en curso si se ha jugado algún nivel en esta sesión;
## en caso contrario (ej. vista previa directa desde el selector) usa el progreso guardado.
static func obtener_progreso_resumen_final(numero_nivel: int) -> Dictionary:
	if tiene_datos_campana_actual():
		if _campana_actual.has(numero_nivel):
			return _campana_actual[numero_nivel]
		return {
			"completado": false,
			"rango": "",
			"integridad": 0,
			"puntuacion": 0,
			"secreto": bool(_secretos_descubiertos.get(numero_nivel, false)),
			"intentos": 0
		}
	return obtener_progreso_nivel(numero_nivel)


static func obtener_resumen_final() -> Dictionary:
	var completados: int = 0
	var secretos: int = 0
	var puntuacion_total: int = 0
	for n in range(1, 5):
		var d: Dictionary = obtener_progreso_resumen_final(n)
		if bool(d.get("completado", false)):
			completados += 1
		if bool(d.get("secreto", false)):
			secretos += 1
		puntuacion_total += int(d.get("puntuacion", 0))
	return {
		"completados": completados,
		"total_niveles": 4,
		"secretos": secretos,
		"total_secretos": 2,
		"puntuacion_total": puntuacion_total,
		"es_campana_actual": tiene_datos_campana_actual()
	}


static func obtener_progreso_nivel(numero_nivel: int) -> Dictionary:
	_asegurar_progreso_cargado()
	if _progreso_niveles.has(numero_nivel):
		var d: Dictionary = (_progreso_niveles[numero_nivel] as Dictionary).duplicate()
		if bool(_secretos_descubiertos.get(numero_nivel, false)):
			d["secreto"] = true
		return d
	return {
		"completado": false,
		"rango": "",
		"integridad": 0,
		"puntuacion": 0,
		"secreto": bool(_secretos_descubiertos.get(numero_nivel, false))
	}


static func obtener_resumen_global() -> Dictionary:
	_asegurar_progreso_cargado()
	var completados: int = 0
	var secretos: int = 0
	var puntuacion_total: int = 0
	for n in range(1, 5):
		var d: Dictionary = obtener_progreso_nivel(n)
		if bool(d.get("completado", false)):
			completados += 1
		if bool(d.get("secreto", false)):
			secretos += 1
		puntuacion_total += int(d.get("puntuacion", 0))
	return {
		"completados": completados,
		"total_niveles": 4,
		"secretos": secretos,
		"total_secretos": 2,
		"puntuacion_total": puntuacion_total
	}
