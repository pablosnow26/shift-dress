# Documento de Diseño (GDD v0.5) — Proyecto *SHIFT* (Shift Dress)

> **Estado:** **Niveles 1 y 2 + Cinemática del Ascensor de Mina + Nivel 3 Base (Cavernas)** operativos y jugables en `shift-dress/game/`.  
> **Evento:** "SHIFT" Game Jam — ETSI Sistemas Informáticos (UPM)  
> **Motor, cámara y plataforma:** Godot Engine **4.7** (**2D cenital / top-down**, `1280x720`, `zoom = 0.95`) → Ejecutable compilado para **Windows PC**  
> **Presentación pública:** 22 de diciembre (5 min: *teaser* + *gameplay* en directo)

---

## 1. Requisitos Clave de la Game Jam ([SHIFT GameJam.pdf](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/shift-dress/docs/SHIFT%20GameJam.pdf))

- **Tema central:** `"SHIFT"` → **Shift Dress** (vestido de corte recto que el jugador controla directamente haciendo pivotes en zig-zag).
- **IA obligatoria:** Incorporada y jugable desde el **Nivel 2** (Modista con Tijeras: patrulla A→B, cono de visión con `RayCast2D`, persecución con `NavigationRegion2D` + *context steering*, alerta en HUD y ataque con tijeras).
- **Activos originales / libres de derechos:** Sprites, spritesheets animados, shaders y efectos de sonido (`.wav`) propios o sin copyright.
- **Entrega:** Proyecto comprimido de Godot + ejecutable compilado de Windows PC antes del 22 de diciembre.

---

## 2. Estado Actual Implementado (`shift-dress/game/`)

### Jugador (`vestido.tscn` + `vestido.gd`)
- **Movimiento Zig-Zag puro:** Rotación sobre `PuntoArriba` (`W`/`Arriba`) y `PuntoAbajo` (`S`/`Abajo`) con `A`/`D`/`Izquierda`/`Derecha` y comprobación de colisiones (`test_move` + respaldo de medio paso).
- **Comando de testeo (`F2`):** Alterna de forma persistente entre el movimiento **Zig-Zag puro** y el movimiento **libre clásico** para pruebas rápidas de desarrollo.
- **Animación real (`AnimatedSprite2D`):** 5 *spritesheets* animados `4×3` (`768×864`, 12 fotogramas por estado de suciedad: `idle`, `mover` y `rotar` para `100%`, `80%`, `60%`, `40%` y `20%`) en `assets/textures/vestido_anim/`.
- **Realce visual y feedback:** Sombra bajo el vestido, contorno blanco + brillo de prenda nueva en shader (`contorno_vestido.gdshader`, `resource_local_to_scene = true`), partículas GPU (`GPUParticles2D`) y marcadores de pivote parpadeantes en el probador.
- **Integridad y penalización (Opción A):** Si la integridad llega a `0%`, el nivel se recarga comenzando al **60%** hasta superarlo. Si el jugador ya vistió el maniquí y muere antes de salir por la puerta, se conserva el *checkpoint* (misma semilla procedural, maniquí vestido y puerta ya abierta).

### Nivel 1 — La Boutique Tutorial (`nivel_1.tscn`)
- Probador escalado (`1.32x`) con salida fluida y aparición animada de la barra de integridad compacta (degradado **verde → amarillo → naranja → rojo**).
- 3 charcos estratégicos (con aviso tutorial al acercarse al primero), estación de limpieza con burbuja `[E]`, maniquí objetivo, *Easter Egg* en el espejo dorado inferior izquierdo (giro 360° + insignia en victoria) y **puerta francesa de salida** (`PuertaSalida`) con desbloqueo y transición al Nivel 2.

### Nivel 2 — Taller de la Modista (`nivel_2.tscn`)
- **Conexión fluida puerta a puerta:** Entrada desde `PuertaEntrada` con desplazamiento de cámara y cierre automático de puerta (sin probador).
- **Mobiliario de taller pastel** (`assets/textures/taller/`): máquina de coser, biombo rosa, tocador, rollos de tela, percheros, sillón rosa y alfombra floral central.
- **Generación procedural coherente (`generador_procedural.gd`):** Coloca maniquí y estación de limpieza anclados a paredes en zonas distintas, puerta de salida en pared derecha o inferior, 2 pastillas de jabón artesanal (`jabon.tscn`, con tutorial la primera vez) y 4 charcos repartidos por cuadrantes respetando la alfombra central y comprobando colisiones físicas reales (`intersect_shape`).
- **Enemigo IA — La Modista (`enemigo_tijeras.tscn`):** Patrulla por la alfombra central, alerta en la parte superior central del HUD y secuencia cómica de 3 tijeretazos (`-50%` de integridad + vuelta a la entrada) con musiquilla traviesa dedicada (`sfx_atrapado_modista.wav`) y tijeretazos más expresivos.

### Transición Zona 1 → Zona 2 (`cinematica_ascensor_mina.tscn`)
- **Cinemática animada del montacargas minero (~9s, saltable con `Espacio`/`Enter`):** El vestido sale por la trastienda del taller, sube a la jaula metálica, se cierra la reja y desciende 80 metros por el pozo (con polea giratoria, rieles, indicador de profundidad, cambio de iluminación cálida → violeta amatista, partículas GPU y 3 SFX dedicados) hasta aterrizar en las Cavernas de Tintes.

### Nivel 3 Base — Galería de los Pinchos (`nivel_3.tscn`)
- **Bioma Cavernas:** Suelo empedrado con los 16 tiles de `suelo_caverna_atlas_32.png` (`TileMapLayer` editable en Godot), marco rocoso, pilares de roca, partículas de polvo de cristal y llegada desde el montacargas.
- **Nuevo obstáculo (`pinchos_caverna.tscn`):** Estalagmitas y cristales amatista de `pinchos_caverna_32.png` (8 variantes, halo violeta en las de cristal) que rasgan el vestido (`-20%`), aplican un retroceso táctil seguro y lanzan aviso tutorial.
- **Bucle jugable listo:** 2 jabones, estación de limpieza, maniquí y puerta de salida; preparado para añadir NPC de caverna y generación procedural en la siguiente iteración.

### Sistema de Audio — SFX (`gestor_sfx.gd`)
- 17 archivos `.wav` libres de derechos en `assets/audio/sfx/` (todos los interactuables de Zona 1, musiquilla cómica de captura de la modista, 3 SFX del ascensor de mina y sonido de pincho).
- *Pendiente para fase posterior:* música de fondo por bioma y audio de la cinemática de lavadora.

---

## 3. Narrativa / Lore y Progresión de Biomas

### Zona 1 — Centro Comercial / Moda (Niveles 1 y 2)
- **Nivel 1:** Boutique principal (escape del probador).
- **Nivel 2:** Taller privado de la Modista.

### Transición Zona 1 → Zona 2 (Lore Confirmado — Opción 2)
- **El Sótano Secreto de la Modista:** Al abrir la puerta de salida del Taller (Nivel 2), el vestido descubre que detrás de la trastienda se oculta un **montacargas / ascensor de mina industrial** que la modista utiliza para bajar a las cavernas subterráneas donde extrae **tintes minerales y cristales** para sus telas.
- **Cinemática de transición:** Secuencia corta en Godot donde el vestido sube a la jaula del ascensor de mina, se cierran las rejas metálicas y desciende con traqueteo, cambio progresivo de iluminación cálida → azul/violeta subterránea y partículas de polvo/cristales hasta llegar al Nivel 3.

### Zona 2 — Las Cavernas Subterráneas (Nivel 3+)
- **Nivel 3 (Cavernas):** Pendiente de recibir el diseño base del nivel para integrarlo tras la cinemática del ascensor de mina.

---

## 4. Hoja de Ruta Pendiente

- [x] **Transición Nivel 2 → Nivel 3:** Cinemática del ascensor de mina bajando desde la trastienda del taller a las cavernas.
- [ ] **Zona 2 (Nivel 3 — Cavernas):** Añadir NPC propio de la zona (Segurata con Táser / Abuela con Aspiradora / variante subterránea), generación procedural de caverna y props adicionales sobre la estructura base creada.
- [ ] **Cinemática de lavadora:** Evolucionar la estación de limpieza con una secuencia animada propia *(reservado para más adelante)*.
- [ ] **Música de fondo por bioma** (boutique/taller y cavernas, sin copyright).
- [ ] **Menú principal, pantalla de pausa y pantalla final del juego** (resumen de integridad y secretos de todos los niveles).
- [ ] **Exportación final para Windows PC (`.exe`), grabación de *teaser* y ensayo de presentación.**
