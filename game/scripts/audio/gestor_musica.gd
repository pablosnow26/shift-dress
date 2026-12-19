class_name GestorMusica
extends Node

## Gestor persistente de banda sonora para SHIFT Dress (sin necesidad de Autoload).
## - Pistas dedicadas para Portada, Prólogo, Cinemáticas, Victoria, Persecución IA y cada zona jugable.
## - Variantes musicales por zona elegibles en directo desde el Estudio de Música.
## - Histéresis de persecución (sin cortes/reinicios bruscos), silencio automático durante ataques/cortes
##   y fanfarria de victoria que suena dos vueltas suaves y se desvanece para leer las puntuaciones.

const RUTA_PREFERENCIAS: String = "user://shift_dress_progreso.cfg"

const RUTAS_MUSICA: Dictionary = {
	# Portada (3 variantes)
	"menu_gala": "res://assets/audio/music/bgm_menu_gala.wav",
	"menu_vals": "res://assets/audio/music/bgm_menu.wav",
	"menu_clasica": "res://assets/audio/music/bgm_boutique_comp.wav",
	# Cinemáticas y transiciones
	"prologo": "res://assets/audio/music/bgm_prologo.wav",
	"cine_taller": "res://assets/audio/music/bgm_cinematica_comp.wav",
	"cine_ascensor": "res://assets/audio/music/bgm_cine_ascensor.wav",
	"cine_santuario": "res://assets/audio/music/bgm_cine_santuario.wav",
	"gala_final": "res://assets/audio/music/bgm_final_comp.wav",
	"final_3d": "res://assets/audio/music/bgm_final_3d_climax.wav",
	# Boutique / Taller — Niveles 1 y 2 (4 variantes)
	"boutique_swing": "res://assets/audio/music/bgm_boutique.wav",
	"boutique_bossa": "res://assets/audio/music/bgm_boutique_bossa.wav",
	"boutique_chip": "res://assets/audio/music/bgm_boutique_chip.wav",
	"boutique_clasica": "res://assets/audio/music/bgm_boutique_comp.wav",
	# Cavernas — Nivel 3 (3 variantes)
	"caverna_cristal": "res://assets/audio/music/bgm_caverna.wav",
	"caverna_synth": "res://assets/audio/music/bgm_caverna_synth.wav",
	"caverna_magica": "res://assets/audio/music/bgm_cavernas_comp.wav",
	# Santuario — Nivel 4 (3 variantes)
	"santuario_templo": "res://assets/audio/music/bgm_santuario.wav",
	"santuario_epico": "res://assets/audio/music/bgm_santuario_epico.wav",
	"santuario_caverna": "res://assets/audio/music/bgm_cavernas_comp.wav",
	# Backstage — Nivel 5 (3 variantes)
	"backstage_swing": "res://assets/audio/music/bgm_backstage.wav",
	"backstage_bossa": "res://assets/audio/music/bgm_boutique_bossa.wav",
	"backstage_clasica": "res://assets/audio/music/bgm_boutique_comp.wav",
	# Persecución IA (8 compases fluidos)
	"persecucion_boutique": "res://assets/audio/music/bgm_persecucion_boutique.wav",
	"persecucion_golem": "res://assets/audio/music/bgm_persecucion_golem.wav",
	# Victoria
	"victoria": "res://assets/audio/music/bgm_victoria.wav"
}

const VARIANTES_POR_ZONA: Dictionary = {
	"menu": [
		{"clave": "menu_gala", "nombre": "A · Gala Chic", "desc": "Luminoso de pasarela"},
		{"clave": "menu_vals", "nombre": "B · Vals Nocturno", "desc": "Vals 3/4 de caja de música"},
		{"clave": "menu_clasica", "nombre": "C · Salón Clásico", "desc": "Melodía cálida de salón"}
	],
	"boutique": [
		{"clave": "boutique_swing", "nombre": "A · Electro-Swing", "desc": "Clarinete y walking bass"},
		{"clave": "boutique_bossa", "nombre": "B · Bossa Nova", "desc": "Cálido y relajado"},
		{"clave": "boutique_chip", "nombre": "C · Retro 16-bit", "desc": "Indie clásico travieso"},
		{"clave": "boutique_clasica", "nombre": "D · Salón Boutique", "desc": "Acorde dulce de atelier"}
	],
	"caverna": [
		{"clave": "caverna_cristal", "nombre": "A · Eco Amatista", "desc": "Cristalino con eco"},
		{"clave": "caverna_synth", "nombre": "B · Mina Chispas", "desc": "Synth-groove rítmico"},
		{"clave": "caverna_magica", "nombre": "C · Bruma Subterránea", "desc": "Arpegio mineral envolvente"}
	],
	"santuario": [
		{"clave": "santuario_templo", "nombre": "A · Templo Frigio", "desc": "Místico con arpa"},
		{"clave": "santuario_epico", "nombre": "B · Rito Guardián", "desc": "Cuerdas épicas"},
		{"clave": "santuario_caverna", "nombre": "C · Ecos del Abismo", "desc": "Atmósfera arcana profunda"}
	],
	"backstage": [
		{"clave": "backstage_swing", "nombre": "A · Swing Bastidores", "desc": "Cabaret teatral enérgico"},
		{"clave": "backstage_bossa", "nombre": "B · Bossa Camerino", "desc": "Cálido entre focos"},
		{"clave": "backstage_clasica", "nombre": "C · Salón de Gala", "desc": "Antesala elegante"}
	]
}

const DB_SILENCIO: float = -48.0
const DB_ATENUACION_PAUSA: float = -7.5
const GRACIA_SALIDA_PERSECUCION: float = 1.65
const LOOP_BEGIN_SEGUNDOS: Dictionary = {
	"final_3d": 3.40
}

static var _instancia: GestorMusica = null
static var _cache_streams: Dictionary = {}
static var _preferencias_cargadas: bool = false
static var _preferencia_zona: Dictionary = {
	"menu": "menu_gala",
	"boutique": "boutique_swing",
	"caverna": "caverna_cristal",
	"santuario": "santuario_templo",
	"backstage": "backstage_swing"
}

var _deck_a: AudioStreamPlayer = null
var _deck_b: AudioStreamPlayer = null
var _deck_persecucion: AudioStreamPlayer = null
var _usando_a: bool = true

var _clave_actual: String = ""
var _volumen_base_db: float = -10.5
var _atenuada: bool = false
var _silenciada: bool = false
var _silencio_evento: bool = false
var _en_persecucion: bool = false
var _esperando_fin_persecucion: bool = false
var _gracia_restante: float = 0.0
var _clave_persecucion_actual: String = ""

var _tween_fade: Tween = null
var _tween_persecucion: Tween = null
var _tween_victoria_curva: Tween = null


static func _asegurar_preferencias() -> void:
	if _preferencias_cargadas:
		return
	_preferencias_cargadas = true
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_PREFERENCIAS) != OK:
		return
	for zona in _preferencia_zona.keys():
		var guardada: String = str(cfg.get_value("musica", zona, _preferencia_zona[zona]))
		if RUTAS_MUSICA.has(guardada):
			_preferencia_zona[zona] = guardada


static func _guardar_preferencias() -> void:
	var cfg := ConfigFile.new()
	cfg.load(RUTA_PREFERENCIAS)
	for zona in _preferencia_zona.keys():
		cfg.set_value("musica", zona, str(_preferencia_zona[zona]))
	cfg.save(RUTA_PREFERENCIAS)


static func obtener_variante_zona(zona: String) -> String:
	_asegurar_preferencias()
	if _preferencia_zona.has(zona):
		return str(_preferencia_zona[zona])
	return zona


static func seleccionar_variante_zona(zona: String, clave_pista: String, previsualizar: bool = true) -> void:
	_asegurar_preferencias()
	if not RUTAS_MUSICA.has(clave_pista):
		return
	if _preferencia_zona.has(zona):
		_preferencia_zona[zona] = clave_pista
		_guardar_preferencias()
	if previsualizar:
		reproducir(clave_pista, -10.0, 0.45)


static func _asegurar_instancia() -> GestorMusica:
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return null
	var tree: SceneTree = loop as SceneTree
	if tree.root == null:
		return null

	var existente: Node = tree.root.get_node_or_null("GestorMusicaGlobal")
	if existente is GestorMusica:
		_instancia = existente as GestorMusica
		return _instancia

	var nuevo := GestorMusica.new()
	nuevo.name = "GestorMusicaGlobal"
	nuevo.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.call_deferred("add_child", nuevo)
	_instancia = nuevo
	return nuevo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_asegurar_decks()


func _process(delta: float) -> void:
	# Histéresis suave para que el tema de persecución no parpadee ni se reinicie si la IA duda un instante
	if _esperando_fin_persecucion:
		_gracia_restante -= delta
		if _gracia_restante <= 0.0:
			_esperando_fin_persecucion = false
			_aplicar_persecucion(false, _clave_persecucion_actual)


func _asegurar_decks() -> void:
	if _deck_a == null:
		_deck_a = AudioStreamPlayer.new()
		_deck_a.name = "DeckA"
		_deck_a.volume_db = DB_SILENCIO
		add_child(_deck_a)
	if _deck_b == null:
		_deck_b = AudioStreamPlayer.new()
		_deck_b.name = "DeckB"
		_deck_b.volume_db = DB_SILENCIO
		add_child(_deck_b)
	if _deck_persecucion == null:
		_deck_persecucion = AudioStreamPlayer.new()
		_deck_persecucion.name = "DeckPersecucion"
		_deck_persecucion.volume_db = DB_SILENCIO
		add_child(_deck_persecucion)


static func _obtener_stream_bucle(clave: String) -> AudioStream:
	if _cache_streams.has(clave):
		return _cache_streams[clave] as AudioStream
	if not RUTAS_MUSICA.has(clave):
		return null
	var ruta: String = str(RUTAS_MUSICA[clave])
	if not ResourceLoader.exists(ruta):
		return null
	var stream: Resource = ResourceLoader.load(ruta)
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		var total_muestras: int = 0
		if wav.mix_rate > 0 and wav.get_length() > 0.0:
			total_muestras = int(round(wav.get_length() * float(wav.mix_rate)))
		else:
			var bytes_por_muestra: int = 4 if wav.stereo else 2
			total_muestras = int(wav.data.size() / bytes_por_muestra)
		wav.loop_begin = 0
		if LOOP_BEGIN_SEGUNDOS.has(clave) and wav.mix_rate > 0:
			var inicio_bucle: int = int(round(float(LOOP_BEGIN_SEGUNDOS[clave]) * float(wav.mix_rate)))
			if inicio_bucle > 0 and inicio_bucle < total_muestras - 1024:
				wav.loop_begin = inicio_bucle
		if total_muestras > 1:
			wav.loop_end = total_muestras
		_cache_streams[clave] = wav
		return wav
	if stream is AudioStream:
		_cache_streams[clave] = stream
		return stream as AudioStream
	return null


static func reproducir(clave_o_zona: String, volumen_db: float = -10.5, duracion_crossfade: float = 0.85) -> void:
	_asegurar_preferencias()
	var clave_final: String = obtener_variante_zona(clave_o_zona) if _preferencia_zona.has(clave_o_zona) else clave_o_zona
	var gestor: GestorMusica = _asegurar_instancia()
	if gestor == null:
		return
	if not gestor.is_inside_tree():
		gestor.call_deferred("_reproducir_interno", clave_final, volumen_db, duracion_crossfade)
	else:
		gestor._reproducir_interno(clave_final, volumen_db, duracion_crossfade)


## Reproduce la música de victoria con dos vueltas agradables (la segunda mucho más suave)
## y luego se desvanece en silencio para leer las puntuaciones sin resultar pesada.
static func reproducir_victoria() -> void:
	var gestor: GestorMusica = _asegurar_instancia()
	if gestor == null:
		return
	if not gestor.is_inside_tree():
		gestor.call_deferred("_reproducir_victoria_interno")
	else:
		gestor._reproducir_victoria_interno()


static func detener(duracion_fade: float = 0.65) -> void:
	if _instancia == null or not is_instance_valid(_instancia):
		return
	_instancia._detener_interno(duracion_fade)


static func establecer_atenuacion(activa: bool) -> void:
	if _instancia == null or not is_instance_valid(_instancia):
		return
	_instancia._establecer_atenuacion_interno(activa)


## Silencia de inmediato toda la música durante un evento sonoro protagonista (ej. tijeras de la abuela o táser)
static func establecer_silencio_evento(activo: bool) -> void:
	var gestor: GestorMusica = _asegurar_instancia()
	if gestor == null:
		return
	if not gestor.is_inside_tree():
		gestor.call_deferred("_establecer_silencio_evento_interno", activo)
	else:
		gestor._establecer_silencio_evento_interno(activo)


static func establecer_persecucion(activa: bool, clave_persecucion: String = "persecucion_boutique", inmediato: bool = false) -> void:
	var gestor: GestorMusica = _asegurar_instancia()
	if gestor == null:
		return
	if not gestor.is_inside_tree():
		gestor.call_deferred("_solicitar_persecucion_interno", activa, clave_persecucion, inmediato)
	else:
		gestor._solicitar_persecucion_interno(activa, clave_persecucion, inmediato)


static func alternar_silencio() -> bool:
	var gestor: GestorMusica = _asegurar_instancia()
	if gestor == null:
		return false
	gestor._silenciada = not gestor._silenciada
	gestor._actualizar_volumen_activo(0.20)
	return gestor._silenciada


static func esta_silenciada() -> bool:
	if _instancia == null or not is_instance_valid(_instancia):
		return false
	return _instancia._silenciada


func _obtener_volumen_objetivo() -> float:
	if _silenciada or _silencio_evento or _en_persecucion:
		return DB_SILENCIO
	return _volumen_base_db + (DB_ATENUACION_PAUSA if _atenuada else 0.0)


func _obtener_volumen_persecucion() -> float:
	if _silenciada or _silencio_evento or not _en_persecucion:
		return DB_SILENCIO
	return -9.5 + (DB_ATENUACION_PAUSA if _atenuada else 0.0)


func _cancelar_curva_victoria() -> void:
	if _tween_victoria_curva != null and _tween_victoria_curva.is_running():
		_tween_victoria_curva.kill()
	_tween_victoria_curva = null


func _reproducir_victoria_interno() -> void:
	_silencio_evento = false
	_esperando_fin_persecucion = false
	if _en_persecucion:
		_aplicar_persecucion(false, _clave_persecucion_actual)

	_reproducir_interno("victoria", -11.5, 0.55)
	_cancelar_curva_victoria()

	# 1.ª vuelta festiva (~7.8 s) -> baja suavemente para la 2.ª vuelta (-19.5 dB, ~6.2 s) -> fundido a silencio (3 s)
	_tween_victoria_curva = create_tween()
	_tween_victoria_curva.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_victoria_curva.tween_interval(7.8)
	_tween_victoria_curva.tween_callback(func() -> void:
		if _clave_actual == "victoria":
			_volumen_base_db = -19.5
			_actualizar_volumen_activo(1.4)
	)
	_tween_victoria_curva.tween_interval(6.4)
	_tween_victoria_curva.tween_callback(func() -> void:
		if _clave_actual == "victoria":
			_detener_interno(2.8)
	)


func _reproducir_interno(clave: String, volumen_db: float, duracion_crossfade: float) -> void:
	_asegurar_decks()
	_cancelar_curva_victoria()
	_silencio_evento = false
	_esperando_fin_persecucion = false
	if _en_persecucion:
		_aplicar_persecucion(false, _clave_persecucion_actual)

	var activo: AudioStreamPlayer = _deck_a if _usando_a else _deck_b
	var entrante: AudioStreamPlayer = _deck_b if _usando_a else _deck_a

	_volumen_base_db = volumen_db

	if _clave_actual == clave and activo.playing:
		_actualizar_volumen_activo(maxf(0.25, duracion_crossfade * 0.5))
		return

	var stream: AudioStream = _obtener_stream_bucle(clave)
	if stream == null:
		return

	_clave_actual = clave
	_usando_a = not _usando_a

	entrante.stop()
	entrante.stream = stream
	entrante.volume_db = DB_SILENCIO
	entrante.play()

	if _tween_fade != null and _tween_fade.is_running():
		_tween_fade.kill()

	var vol_dest: float = _obtener_volumen_objetivo()
	_tween_fade = create_tween()
	_tween_fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_fade.set_parallel(true)
	_tween_fade.tween_property(entrante, "volume_db", vol_dest, maxf(0.12, duracion_crossfade))
	if activo.playing:
		_tween_fade.tween_property(activo, "volume_db", DB_SILENCIO, maxf(0.12, duracion_crossfade))
		_tween_fade.chain().tween_callback(activo.stop)


func _detener_interno(duracion_fade: float) -> void:
	_asegurar_decks()
	_cancelar_curva_victoria()
	_clave_actual = ""
	_esperando_fin_persecucion = false
	_en_persecucion = false
	if _tween_fade != null and _tween_fade.is_running():
		_tween_fade.kill()
	_tween_fade = create_tween()
	_tween_fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_fade.set_parallel(true)
	for d in [_deck_a, _deck_b, _deck_persecucion]:
		if d.playing:
			_tween_fade.tween_property(d, "volume_db", DB_SILENCIO, maxf(0.1, duracion_fade))
	_tween_fade.chain().tween_callback(func() -> void:
		_deck_a.stop()
		_deck_b.stop()
		_deck_persecucion.stop()
	)


func _establecer_atenuacion_interno(activa: bool) -> void:
	if _atenuada == activa:
		return
	_atenuada = activa
	_actualizar_volumen_activo(0.28)


func _establecer_silencio_evento_interno(activo: bool) -> void:
	if _silencio_evento == activo:
		return
	_silencio_evento = activo
	# Corte ultrarrápido (0.09s) al empezar tijeras/táser; regreso suave (0.55s) al terminar
	_actualizar_volumen_activo(0.09 if activo else 0.55)


func _solicitar_persecucion_interno(activa: bool, clave_persecucion: String, inmediato: bool) -> void:
	if activa:
		_esperando_fin_persecucion = false
		_gracia_restante = 0.0
		_aplicar_persecucion(true, clave_persecucion)
	else:
		if inmediato or not _en_persecucion:
			_esperando_fin_persecucion = false
			_aplicar_persecucion(false, clave_persecucion)
		else:
			_esperando_fin_persecucion = true
			_gracia_restante = GRACIA_SALIDA_PERSECUCION


func _aplicar_persecucion(activa: bool, clave_persecucion: String) -> void:
	_asegurar_decks()
	if activa == _en_persecucion and (not activa or clave_persecucion == _clave_persecucion_actual):
		return
	_en_persecucion = activa

	if _tween_persecucion != null and _tween_persecucion.is_running():
		_tween_persecucion.kill()

	var activo: AudioStreamPlayer = _deck_a if _usando_a else _deck_b
	_tween_persecucion = create_tween()
	_tween_persecucion.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_persecucion.set_parallel(true)

	if activa:
		_clave_persecucion_actual = clave_persecucion
		var stream_p: AudioStream = _obtener_stream_bucle(clave_persecucion)
		if stream_p != null:
			if _deck_persecucion.stream != stream_p or not _deck_persecucion.playing:
				_deck_persecucion.stop()
				_deck_persecucion.stream = stream_p
				_deck_persecucion.volume_db = DB_SILENCIO
				_deck_persecucion.play()
			_tween_persecucion.tween_property(_deck_persecucion, "volume_db", _obtener_volumen_persecucion(), 0.25)
		if activo.playing:
			_tween_persecucion.tween_property(activo, "volume_db", DB_SILENCIO, 0.28)
	else:
		if _deck_persecucion.playing:
			_tween_persecucion.tween_property(_deck_persecucion, "volume_db", DB_SILENCIO, 0.78)
			_tween_persecucion.chain().tween_callback(func() -> void:
				if not _en_persecucion:
					_deck_persecucion.stop()
			)
		if activo.playing:
			_tween_persecucion.tween_property(activo, "volume_db", _obtener_volumen_objetivo(), 0.90)


func _actualizar_volumen_activo(duracion: float) -> void:
	_asegurar_decks()
	var activo: AudioStreamPlayer = _deck_a if _usando_a else _deck_b
	if _tween_fade != null and _tween_fade.is_running():
		_tween_fade.kill()
	_tween_fade = create_tween()
	_tween_fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_fade.set_parallel(true)
	if activo.playing:
		_tween_fade.tween_property(activo, "volume_db", _obtener_volumen_objetivo(), maxf(0.06, duracion))
	if _deck_persecucion.playing:
		_tween_fade.tween_property(_deck_persecucion, "volume_db", _obtener_volumen_persecucion(), maxf(0.06, duracion))
