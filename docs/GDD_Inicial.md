# Documento de Diseño (GDD v0.3) — Proyecto *SHIFT* (Shift Dress)

> **Estado:** Prototipo inicial del Nivel 1 operativo y organizado en `shift-dress/game/`  
> **Evento:** "SHIFT" Game Jam — ETSI Sistemas Informáticos (UPM)  
> **Motor, cámara y plataforma:** Godot Engine **4.7** (**2D cenital / top-down**, `1280x720`) → Ejecutable compilado para **Windows PC**  
> **Presentación pública:** 22 de diciembre (5 min: *teaser* + *gameplay* en directo)

---

## 1. Requisitos Clave de la Game Jam ([SHIFT GameJam.pdf](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/shift-dress/docs/SHIFT%20GameJam.pdf))

- **Tema central:** `"SHIFT"` → **Shift Dress** (vestido de corte recto que el jugador controla directamente).
- **IA obligatoria:** Incorporar **al menos un elemento de Inteligencia Artificial** que impacte en el *gameplay* o la narrativa *(pendiente de implementar — prioridad alta para Nivel 2+)*.
- **Entrega:** Proyecto comprimido de Godot + ejecutable compilado de Windows PC antes del 22 de diciembre.
- **Evaluación:** Complejidad de implementación (profesor, hasta 10 pts) + creatividad y atractivo de la presentación (votación entre equipos, +0.5 a +1.5 pts extra).

---

## 2. Estado Actual del Prototipo (`game/scenes/levels/nivel_1.tscn`)

Lo que **ya funciona y es jugable** en la versión inicial organizada:
- **Ambientación de boutique 2D cenital:** Suelo y paredes en `TileMapLayer` (con colisiones en paredes), probador con `Spawn`, estanterías horizontales, percheros verticales, mesa central, plantas, banco, caja registradora y espejos.
- **Jugador (`vestido.tscn` + `vestido.gd`):**
  - Movimiento lineal (`Izquierda`/`Derecha`) + rotación por doble pivote (`PuntoArriba` con `Arriba`, `PuntoAbajo` con `Abajo`) con comprobación de colisiones (`test_move`).
  - Sistema de **Integridad (100% → 0%)** con **5 texturas progresivas** (`100`, `80`, `60`, `40`, `20`). Si llega a 0%, reinicia el nivel.
- **Obstáculos (`charco.gd`):** 8 charcos en el mapa con script único reutilizable y *cooldown* de 0.8s para evitar daño múltiple instantáneo al rozar bordes.
- **Estación de limpieza (`estacion_limpieza.gd`):** Interactuable con `E`, recupera +20% de integridad (1 uso, con feedback visual al agotarse).
- **Objetivo (`maniqui.gd`):** Interactuar con `E` junto al maniquí coloca el vestido encima conservando su textura de suciedad actual, pausa el juego y abre la pantalla de victoria.
- **HUD (`hud.gd`):** Barra de integridad en tiempo real (por señal), panel de victoria con porcentaje final y botones de *Volver a jugar* / *Siguiente Nivel* (deshabilitado temporalmente), además de reinicio rápido con `R`.

---

## 3. Hoja de Ruta: Qué Corregir y Añadir a Continuación

### Prioridad 1 — Refinamiento del Nivel 1 (Feedback de Playtest)
- [ ] **Reducir charcos en el Nivel 1:** Bajar de 8 charcos a una cantidad más equilibrada para un nivel tutorial (p. ej., 3–4 charcos estratégicos).
- [ ] **Visibilidad del vestido y del maniquí final:** Hacer que ambos destaquen claramente sobre el fondo de la tienda (contorno/halo sutil, sombra bajo el vestido, ligero pulso/brillo o marcador visual en el maniquí objetivo).
- [ ] **Animaciones del vestido (`AnimatedSprite2D`):** Preparar un *spritesheet* para pasar de `Sprite2D` estático a `AnimatedSprite2D` (movimiento, giro en pivotes, daño/mancha y estados de integridad).
- [ ] **Rediseño de la barra de integridad (HUD):** Estética más cuidada (marco/estilo boutique) y degradado de color según porcentaje restante: **verde → amarillo → naranja → rojo**.
- [ ] **Señalización tutorial de interactuables (limpieza y maniquí):** Mostrar un **bocadillo (*bubble*) flotante con `[E]` parpadeando** encima de la estación de limpieza y del maniquí en el Nivel 1 para que el jugador identifique al instante con qué puede interactuar.
- [ ] **Pantalla/feedback de derrota:** Cuando `integridad == 0`, mostrar brevemente un panel de *"Vestido arruinado"* antes de reiniciar (en lugar de recargar la escena en seco).
- [ ] **Convertir obstáculos y muebles repetidos en subescenas (`.tscn`):** Extraer `charco.tscn`, `estacion_limpieza.tscn`, `maniqui.tscn` y `estanteria.tscn` para montar los niveles 2, 3 y 4 mucho más rápido.
- [ ] **Optimizar tamaño de texturas PNG:** Varias imágenes de `assets/textures/` pesan 1.2–1.6 MB (el vestido está escalado a `0.045`). Redimensionarlas más adelante hará el repo y el `.exe` mucho más ligeros y nítidos.

### Prioridad 2 — Inteligencia Artificial (Requisito Obligatorio de la Jam)
Base común de IA (Máquina de Estados: **Patrulla A→B** → **Sospecha/Detección con cono de visión `Area2D` + `RayCast2D`** → **Persecución con `NavigationAgent2D`** → **Ataque**) + **indicador de alerta en el HUD**:
- [ ] **Nivel 2 — Segurata con Táser:** Patrulla la tienda y electrocuta/paraliza o daña al vestido al alcanzarlo.
- [ ] **Nivel 3 — Abuela con Aspiradora:** Atrae/succiona al vestido hacia ella dificultando el giro sobre pivotes.
- [ ] **Nivel 4 — NPC con Tijeras:** Al detectar el vestido, se acerca persiguiéndolo y **lo corta por la mitad** (derrota inmediata muy visual).

### Prioridad 3 — Mecánicas Diferenciales y Progresión
- [ ] **Puertas y transición de cámara entre habitaciones:** Integrar `puerta.gd` y `camara_habitaciones.gd` (ya incluidos en `game/scripts/`) para tiendas con varias salas o conectar niveles (`SiguienteNivel` habilitado).
- [ ] **Cinemática de lavadora:** Evolucionar la estación de limpieza en una lavadora con pequeña secuencia animada al introducir el vestido.
- [ ] **Animaciones del vestido (`AnimatedSprite2D`):** Ondulación/movimiento, giro en pivotes y feedback de golpe/limpieza.

### Prioridad 4 — Cierre, Audio y Presentación (Antes del 22 de diciembre)
- [ ] **Menú principal, pausa y final del juego** (resumen de puntuación total de todas las tiendas).
- [ ] **Música de centro comercial y SFX** (sin copyright / generados con IA: chapoteo, lavado, alerta NPC, tijeras, victoria).
- [ ] **Compilación ejecutable Windows PC + grabación del *teaser* + ensayo de demo en vivo.**
