# Evaluación del Juego y Hoja de Ruta de Pulido — *SHIFT Dress*

> **Fecha:** 19 de diciembre de 2026 *(Versión 1.0 consolidada — recta final hacia la presentación del 22 de diciembre)*  
> **Enfoque:** Consolidar y pulir al máximo los **4 niveles + 8 cinemáticas + Estudio de Música + Final 3D 360°** para el *pitch* y la entrega final.

---

## 1. Radiografía de la Versión Actual (v1.0)

*SHIFT Dress* es una campaña completa con **Portada de Pasarela, 4 niveles jugables, 8 escenas cinemáticas, 2 biomas diferenciados, 3 enemigos con IA sobre NavMesh A* y escaparate final 3D 360°**:

- **Portada y Estudio de Música (`menu_principal.tscn`):** Escenario de Gran Pasarela 2D con vestido animado, selector de los 8 capítulos/cinemáticas con rangos y secretos guardados (`user://shift_dress_progreso.cfg`), manual de controles y Estudio de Música para probar variantes (`A/B/C/D`) por zona.
- **Nivel 1 (La Boutique):** Prólogo (`cinematica_intro_boutique.tscn`), tutorial del movimiento zig-zag por pivotes, barra de integridad, charcos, carrito de limpieza, *Easter Egg* del espejo dorado y puerta de salida.
- **Nivel 2 (Taller de la Modista):** Transición (`cinematica_boutique_taller.tscn`), generación procedural coherente, mini-cinemática cómica de la **lavadora** (`cinematica_lavadora.tscn`) y **IA Modista con Tijeras** (patrulla A↔B, cono de visión, NavMesh A*, persecución predictiva y secuencia de 3 tijeretazos).
- **Cinemática Zona 1 → Zona 2 (`cinematica_ascensor_mina.tscn`):** Descenso en montacargas minero de 80 metros con diorama 16-bit y audio sincronizado.
- **Nivel 3 (Cavernas de Tintes):** Bioma subterráneo procedural con pinchos amatista, charcos de lava que incendian el vestido, barreño de lavado, frascos de agua mineral, *Easter Egg* de la geoda cantarina (`geoda_secreta.gd`), portón minero y **IA Segurata con Linterna y Táser** (patrulla en circuito con barrido de linterna y descarga eléctrica telegrafiada).
- **Nivel 4 (Santuario del Gólem):** Prólogo narrativo (`cinematica_lore_santuario.tscn`), cámara de exploración cercana con vista general `[Tab]`/`[V]`, iluminación dinámica con `PointLight2D`, acertijo de los 4 Cristales Elementales mediante 3 pergaminos, **Cofre de Invisibilidad (20s)** con contador visual en HUD, vestido con daño visual de cortes (`jugador/cortes/`) y **IA Gólem de Cristal Púrpura** (reacciona a la resonancia de los cristales).
- **Gran Gala y Final 3D (`cinematica_portal_gala.tscn`, `cinematica_final.tscn`, `cinematica_final_3d.tscn`):** Desfile 2D y escaparate 3D 360° interactivo esculpido paramétricamente (`constructor_vestido_3d.gd`) con resumen de campaña.

---

## 2. Estado de Implementación de la Hoja de Ruta

### Fase 1 — Identidad, Interfaz y Fluidez ✅
1. **Pantalla de Título / Menú Principal (`menu_principal.tscn`):** ✅ Implementada con vestido animado, selector de 8 capítulos/cinemáticas, resumen de progreso y guía de controles.
2. **Rediseño de la Interfaz de Final de Nivel (`Victoria`):** ✅ Implementada como *Etiqueta de Alta Costura* con rango (`S/A/B/C`), estrellas animadas, desglose de puntos, medalla de secreto y vista previa de la prenda.
3. **Micro-pulido de Nivel 1 y Nivel 4:** ✅ Implementado: contador visual de **20s de invisibilidad** en el HUD, paneo de cámara y partículas en `PuertaPuzzle`, y transición suave de derrota/respawn al 60% (`_ejecutar_transicion_derrota()` en `vestido.gd`).

### Fase 2 — Música, Cámara y Audio ✅
4. **Gestor de Música (`GestorMusica`) + Variantes por Zona + Estudio de Música:** ✅ Implementado con *crossfade* entre zonas, capa de persecución con histéresis, silencio automático en eventos y corrección de bucle para WAVs comprimidos (`wav.get_length() * wav.mix_rate`) + limpieza espectral de pistas de Niveles 3 y 4.
5. **Cámara de exploración cinematográfica en Nivel 4:** ✅ Implementada en `camara_habitaciones.gd` con seguimiento cercano, vista panorámica con `[Tab]`/`[V]` y paneos dramáticos a eventos.

### Fase 3 — Momentos Memorables (Factor "Wow" de la Jam) ✅
6. **Cinemática de la Lavadora (`cinematica_lavadora.tscn`):** ✅ Implementada como overlay interactivo al usar la estación de lavado y accesible desde el selector.
7. **Secretos / Easter Eggs:** ✅ Implementados en Boutique (`espejo_secreto.gd`) y Cavernas (`geoda_secreta.gd` con vals cristalino y baile del vestido), integrados en la puntuación y rangos.
8. **Cinemática Final 3D (`cinematica_final_3d.tscn`):** ✅ Implementada con modelo 3D paramétrico (`ConstructorVestido3D`), shader de seda, 4 planos de cámara, modo interactivo 360° y variante iridiscente *"Púrpura Eterna"*.

### Fase 4 — Cierre y Entrega (19–22 de Diciembre) ⏳
9. **Playtest completo de principio a fin** (sin `F2` y con `F2`), verificación en Godot del audio limpio en Niveles 3 y 4, y ajuste fino de volúmenes/dificultad.
10. **Exportación Windows PC (`.exe`)**, compresión del proyecto de Godot y grabación del *teaser* para los 5 minutos de presentación.

---

## 3. Posibles Mejoras Futuras (Post-Jam / Opcionales)

- **Diferenciar ataque visual/sonoro del Gólem (Nivel 4):** Sustituir el rayo cian y el SFX `"taser"` compartidos con el Segurata por un rayo amatista/dorado con sonido cristalino propio.
- **Control de volumen independiente (Música / SFX) y botón de reinicio de progreso** en el menú principal para demos en vivo.
- **Refactorización modular para futuros niveles:** Unificar la base común de IA (`EnemigoBase`) y la lógica compartida de niveles (`NivelBase` + subescenas `HUD`, `Maniqui`, `EstacionLimpieza`).
- **Combinación de suciedad y cortes en el vestido:** Requeriría capas transparentes separadas (p. ej. overlay de manchas sobre los spritesheets de cortes), ya que actualmente `vestido_sheet_*.png` y `vestido_sheet_cortes_*.png` son hojas independientes con siluetas distintas.
