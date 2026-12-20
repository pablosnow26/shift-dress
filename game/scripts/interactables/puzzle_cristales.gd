extends Node2D

## Puzzle de los 4 Cristales Elementales del Nivel 4.
## Orden según los 3 pergaminos: Fuego (Rojo) -> Naturaleza (Verde) -> Agua (Azul) -> Magia (Morado).

var orden: Array[String] = [
	"CristalRojo",
	"CristalVerde",
	"CristalAzul",
	"CristalMorado"
]

var progreso: int = 0
var completado: bool = false


func _ready() -> void:
	var ruta: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
	if EstadoPartida.es_puzzle_resuelto(ruta) or EstadoPartida.tiene_meta_completada(ruta):
		completado = true
		progreso = orden.size()
		for cristal in get_children():
			var sp: Sprite2D = cristal.get_node_or_null("Sprite2D") as Sprite2D
			if sp != null:
				sp.modulate = Color(1.5, 1.5, 1.5, 1.0)
			var burbuja: Node = cristal.get_node_or_null("BurbujaInteraccion")
			if burbuja != null and burbuja.has_method("establecer_cerca"):
				burbuja.establecer_cerca(false)
		var escena: Node = get_parent()
		var puerta: Node = escena.get_node_or_null("PuertaPuzzle") if escena != null else null
		if puerta != null and is_instance_valid(puerta):
			puerta.queue_free()
		return
	reiniciar_cristales()


func _input(event: InputEvent) -> void:
	if completado or get_tree().paused:
		return

	var pulsa_e: bool = (InputMap.has_action(&"interactuar") and event.is_action_pressed(&"interactuar")) or (
		event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E
	)
	if pulsa_e:
		for cristal in get_children():
			if not (cristal is Area2D):
				continue
			for cuerpo in (cristal as Area2D).get_overlapping_bodies():
				if cuerpo.is_in_group("vestido") or cuerpo.name == "Vestido":
					activar_cristal(cristal)
					get_viewport().set_input_as_handled()
					return


func activar_cristal(cristal: Node) -> void:
	var hud: Node = get_tree().current_scene.get_node_or_null("HUD") if get_tree().current_scene != null else null

	if cristal.name == orden[progreso]:
		var sp: Sprite2D = cristal.get_node_or_null("Sprite2D") as Sprite2D
		if sp != null:
			sp.modulate = Color(1.5, 1.5, 1.5, 1.0)
		progreso += 1
		GestorSFX.reproducir("cristal_activar", -3.5, 0.88 + float(progreso) * 0.12)

		# Resonancia arcana: el Gólem Guardián detecta el cristal despertado y acude por NavMesh a investigarlo
		var pos_cristal: Vector2 = sp.global_position if sp != null else (cristal as Node2D).global_position
		for enemigo in get_tree().get_nodes_in_group("enemigos"):
			if enemigo.has_method("reaccionar_a_cristal"):
				enemigo.reaccionar_a_cristal(pos_cristal, progreso)
			elif enemigo.has_method("alertar_por_evento"):
				enemigo.alertar_por_evento(pos_cristal, 1400.0)

		if progreso == orden.size():
			completado = true
			var ruta_nivel: String = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
			EstadoPartida.registrar_puzzle_resuelto(ruta_nivel)
			_abrir_reja_con_paneo(hud)
		elif hud != null and hud.has_method("mostrar_aviso_flotante"):
			hud.mostrar_aviso_flotante(
				"✨ Cristal despertado (%d/4)" % progreso,
				"¡Orden correcto! Sigue despertando los cristales según las pistas de los pergaminos.",
				Color(0.56, 0.36, 0.90, 1.0),
				2.8
			)
	else:
		GestorSFX.reproducir("cristal_error", -2.5)
		reiniciar_cristales()
		if hud != null and hud.has_method("mostrar_aviso_flotante"):
			hud.mostrar_aviso_flotante(
				"🔮 Orden incorrecto",
				"Los cristales se han apagado. Revisa los pergaminos del santuario e inténtalo de nuevo.",
				Color(0.84, 0.28, 0.30, 1.0),
				3.6
			)


func reiniciar_cristales() -> void:
	progreso = 0
	for cristal in get_children():
		var sp: Sprite2D = cristal.get_node_or_null("Sprite2D") as Sprite2D
		if sp != null:
			sp.modulate = Color(0.6, 0.6, 0.6, 1.0)


func _physics_process(_delta: float) -> void:
	for cristal in get_children():
		if not (cristal is Area2D):
			continue
		var cerca: bool = false
		for cuerpo in (cristal as Area2D).get_overlapping_bodies():
			if cuerpo.is_in_group("vestido") or cuerpo.name == "Vestido":
				cerca = true
				break

		var burbuja: Node = cristal.get_node_or_null("BurbujaInteraccion")
		if burbuja != null and burbuja.has_method("establecer_cerca"):
			var activado: bool = orden.find(str(cristal.name)) < progreso
			burbuja.establecer_cerca(cerca and not activado and not completado, "Activar cristal")


func _abrir_reja_con_paneo(hud: Node) -> void:
	var escena: Node = get_parent()
	var puerta: Node2D = escena.get_node_or_null("PuertaPuzzle") as Node2D
	var camara: Node = escena.get_node_or_null("Camera2D")
	var vestido: Node = escena.get_node_or_null("Vestido")

	if hud != null and hud.has_method("mostrar_aviso_flotante"):
		hud.mostrar_aviso_flotante(
			"💎 ¡Acertijo resuelto! (4/4)",
			"La reja dorada del santuario se desbloquea. ¡El camino al maniquí está libre!",
			Color(0.24, 0.72, 0.44, 1.0),
			5.8
		)

	if puerta == null:
		GestorSFX.reproducir("puerta_desbloqueada", -2.0)
		return

	var sp_reja: Sprite2D = puerta.get_node_or_null("Sprite2D") as Sprite2D
	var pos_reja: Vector2 = sp_reja.global_position if sp_reja != null else Vector2(1088.0, 240.0)

	# Desactivamos la colisión de inmediato y congelamos brevemente al vestido para disfrutar el paneo
	var col_reja: CollisionShape2D = puerta.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col_reja != null:
		col_reja.set_deferred("disabled", true)
	if vestido != null and "puede_moverse" in vestido:
		vestido.puede_moverse = false

	var revelar_reja := func() -> void:
		GestorSFX.reproducir("reja_magica", -1.5)
		GestorSFX.reproducir("puerta_desbloqueada", -3.0)
		_lanzar_chispas_reja(escena, pos_reja)
		if is_instance_valid(puerta):
			var tw_r: Tween = puerta.create_tween()
			if sp_reja != null:
				var x_base: float = sp_reja.position.x
				tw_r.tween_property(sp_reja, "position:x", x_base + 5.0, 0.05)
				tw_r.tween_property(sp_reja, "position:x", x_base - 5.0, 0.05)
				tw_r.tween_property(sp_reja, "position:x", x_base, 0.05)
				tw_r.tween_property(sp_reja, "modulate", Color(1.8, 1.5, 2.0, 1.0), 0.16)
				tw_r.set_parallel(true)
				tw_r.tween_property(sp_reja, "position:y", sp_reja.position.y - 34.0, 0.52).set_trans(Tween.TRANS_CUBIC)
				tw_r.tween_property(sp_reja, "modulate:a", 0.0, 0.48)
				tw_r.chain().tween_callback(puerta.queue_free)
			else:
				puerta.queue_free()

	if camara != null and camara.has_method("enfocar_evento_cinematico"):
		await camara.enfocar_evento_cinematico(pos_reja, 1.45, 0.65, 0.95, revelar_reja)
	else:
		revelar_reja.call()

	if is_instance_valid(vestido) and "puede_moverse" in vestido:
		vestido.puede_moverse = true


func _lanzar_chispas_reja(escena: Node, pos: Vector2) -> void:
	if escena == null:
		return
	var p := GPUParticles2D.new()
	p.global_position = pos
	p.z_index = 12
	p.amount = 36
	p.one_shot = true
	p.explosiveness = 0.85
	p.lifetime = 0.95
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.95, 0.72, 1.0), Color(0.86, 0.54, 1.0, 0.85), Color(0.70, 0.36, 1.0, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_disable_z = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(58.0, 14.0, 0.0)
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 36.0
	pm.initial_velocity_max = 125.0
	pm.gravity = Vector3(0.0, 40.0, 0.0)
	pm.scale_min = 3.0
	pm.scale_max = 6.5
	pm.color_ramp = gt
	p.process_material = pm
	escena.add_child(p)
	p.emitting = true
	escena.get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)
