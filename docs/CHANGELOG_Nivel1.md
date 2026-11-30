# Resumen de Progreso y Mejoras de Quality of Life — Nivel 1 (v1.0)

Documento vivo para registrar la evolución del proyecto **SHIFT Dress** y tener a mano las mejoras técnicas, visuales y de experiencia de usuario (*Quality of Life*) incorporadas al prototipo inicial.

---

## 1. Organización y Arquitectura del Proyecto

- **Unificación en un único repositorio limpio (`shift-dress/`):**
  - Separación clara entre documentación (`docs/`) y proyecto de **Godot 4.7** (`game/`), eliminando carpetas duplicadas y el doble anidamiento inicial.
  - Organización modular de `res://` en `assets/textures/`, `assets/shaders/`, `scenes/` y `scripts/` por responsabilidad (`player`, `interactables`, `camera`, `levels`, `ui`).
- **Escenas y scripts reutilizables para futuros niveles:**
  - Unificación de los 8 scripts duplicados (`charco_1.gd`..`charco_8.gd`) en una sola escena modular **`charco.tscn` + `charco.gd`**.
  - Creación de **`burbuja_interaccion.tscn`** (bocadillo flotante `[E]` reutilizable con modo tutorial o por proximidad) y **`puerta_salida.tscn`** (puerta boutique desbloqueable con transición de cámara).
  - Preparación de **`camara_habitaciones.gd`** para desplazamientos suaves de cámara entre salas/niveles.

---

## 2. Jugabilidad, Física y Corrección de Bugs

- **Colisiones seguras al rotar (`vestido.gd`):** `rotar_sobre_pivote()` valida el destino con `test_move()` antes de girar, evitando atravesar paredes, estanterías o el probador.
- **Colisionador redondeado (`CapsuleShape2D`):** Sustituida la caja rectangular del vestido por una cápsula para que no se enganche en esquinas ni cortinas al pivotar.
- **Proporción equilibrada del Probador (`nivel_1.tscn`):** Escalado a `1.32×` en proporción al nuevo tamaño del vestido para mantener el reto inicial de salida sin resultar frustrante.
- **Equilibrio de obstáculos en Nivel 1:** Reducción de **8 a 4 charcos** colocados estratégicamente (salida del probador, pasillo superior, pasillo inferior y tramo limpieza→maniquí) con *cooldown* (`0.8s`) anti-daño múltiple instantáneo.
- **Reinicio limpio sin arrastrar suciedad ni *flash*:** Activado `resource_local_to_scene = true` en los `ShaderMaterial` y reinicio explícito del estado del vestido en `_ready()`.
- **Atajo de prueba rápida:** Tecla **`R`** para reiniciar el nivel en cualquier momento (incluso desde la pantalla de victoria pausada).

---

## 3. Realce Visual, Partículas (`GPUParticles2D`) y Animaciones

- **Destaque del vestido sobre el suelo de la boutique (`contorno_vestido.gdshader` + `vestido.tscn`):**
  - Contorno luminoso blanco-dorado con pulso sutil + sombra proyectada y halo cálido debajo.
  - **Destello diagonal de "vestido nuevo"** activo únicamente cuando la integridad está al **100%** (se apaga al mancharse y vuelve si recuperas el 100%).
  - **Animaciones procedurales (B1):** respiración en reposo (`idle`), vaivén y *squash & stretch* al moverse, inclinación dinámica al girar sobre pivotes, sacudida + flash al pisar barro y rebote al limpiarse.
  - Generado **spritesheet de referencia** (`docs/referencia_spritesheet_vestido.jpg`) para el futuro paso a `AnimatedSprite2D` (Opción B2).
- **Indicadores visuales de los 2 ejes de agarre (`indicador_pivote.gd`):**
  - Parpadeo suave automático en ambos pivotes mientras el vestido está dentro del probador (guía visual sin texto).
  - Puntos discretos al salir, que se iluminan en anillos dorados finos al mantener `Arriba` o `Abajo`.
- **Feedback con `GPUParticles2D`:** Estela sutil al moverse, salpicadura de barro al mancharse, burbujas al limpiarse, espuma sobre el carrito de limpieza, destellos dorados sobre el maniquí y partículas verde-doradas en la puerta desbloqueada.
- **Código de color para elementos interactivos:**
  - **Dorado** = Meta (Maniquí) y Secreto (Espejo).
  - **Celeste** = Utilidad (Estación de limpieza; se apaga y atenúa al gastarse).
  - **Verde-dorado** = Salida desbloqueada (Puerta boutique).

---

## 4. Interfaz (HUD), Tutorialización y Cierre del Nivel 1

- **Estética boutique unificada:** Tarjetas crema/marfil redondeadas con tinta ciruela y tipografía cuidada (`Trebuchet MS` / `Segoe UI`) en toda la interfaz (barra de integridad, etiquetas `[E]`, avisos flotantes y pantalla de victoria).
- **Barra de integridad compacta y dinámica (`hud.gd`):**
  - Oculta al inicio para lucir el probador y aparece con animación suave de *spawn* al salir de él.
  - Transición animada con `Tween` y cambio progresivo en 4 colores: **verde → amarillo → naranja → rojo** (con pulso crítico al `<= 20%` y ligera sacudida al recibir daño).
- **Tutorial contextual no intrusivo:**
  - Etiquetas flotantes `[E]` parpadeantes sobre la estación de limpieza y el maniquí.
  - Aviso flotante inferior al acercarse por primera vez a un charco explicando las consecuencias sobre integridad y puntuación.
- **Easter egg del espejo dorado (`espejo_secreto.gd`):** Secreto oculto en la esquina inferior izquierda (sin aviso lejano); al interactuar realiza una pirueta de 360°, lanza destellos, muestra un comentario adaptado a tu limpieza, añade la insignia **`✨ Secreto del espejo descubierto`** en la pantalla de victoria y deja lista la señal para una futura mini cinemática.
- **Cierre fluido del Nivel 1:** Vestir el maniquí muestra el aviso de completado **sin pausar**, desbloquea la **puerta francesa boutique** debajo de la meta (con felpudo, luz exterior y estado rojo→verde), y al pulsar `[E]` en la puerta el vestido cruza el umbral mientras la cámara se desplaza suavemente hacia la derecha antes de mostrar el resumen final.

---

## 5. Próximos Hitos Planificados

- [ ] **Nivel 2 + Inteligencia Artificial (requisito obligatorio de la Game Jam):** Primer NPC con patrulla A→B, cono de visión, persecución (`NavigationAgent2D`) e indicador de alerta en el HUD (Segurata con táser / Abuela con aspiradora / NPC con tijeras).
- [ ] **Transición real a `nivel_2.tscn`** activando el botón *Siguiente Nivel* y conectando la salida.
- [ ] **Pantalla de derrota** al llegar al 0% de integridad y **menú principal**.
- [ ] **Cinemática de lavadora**, paso del vestido a `AnimatedSprite2D`, música/SFX sin copyright y compilación Windows PC + *teaser*.
