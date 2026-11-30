# Documento de Diseño Inicial (GDD v0.2) — Proyecto *SHIFT* (Shift Dress)

> **Estado:** Borrador en evolución (Sesión 1–2: Definición y preparación del Nivel 1)  
> **Evento:** "SHIFT" Game Jam — ETSI Sistemas Informáticos (UPM)  
> **Motor, cámara y plataforma:** Godot Engine 4 (**2D cenital / top-down**) → Ejecutable compilado para **Windows PC**

---

## 1. Resumen de Requisitos de la Game Jam

Basado en las bases del enunciado ([SHIFT GameJam.pdf](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/SHIFT%20GameJam.pdf)):

- **Tema central:** `"SHIFT"`.
- **Duración:** 6 semanas, estructuradas en 3 sesiones de proyecto:
  1. **Sesión 1:** Definición del juego y planificación (Game Design Document).
  2. **Sesión 2:** Programación del prototipo.
  3. **Sesión 3:** Desarrollo del *gameplay* principal.
- **Requisito de IA:** Incorporar **al menos un elemento de Inteligencia Artificial** que impacte en el *gameplay* o la narrativa.
- **Formato de entrega:** Proyecto comprimido de **Godot** + ejecutable compilado para **Windows PC** (entregado antes de la presentación pública).
- **Presentación (22 de diciembre):** 5 minutos por equipo, incluyendo un **teaser** con las características clave y una **demostración de gameplay en directo**.
- **Evaluación:**
  - *Profesor (hasta 10 puntos):* Complejidad específica de la implementación.
  - *Votación entre equipos (+0.5 a +1.5 puntos extra al Top 3):* Creatividad y atractivo de la presentación.
- **Recursos:** Todo el contenido debe ser original y libre de copyright (se recomienda el uso de contenido generado por IA para arte/música si hace falta).

---

## 2. Concepto Central y Relación con el Tema *"SHIFT"*

El juego se basa en un giro creativo y humorístico del tema: **Shift Dress** (el clásico vestido de corte recto).

- **Protagonista:** El jugador controla directamente a un **vestido** (*shift dress*) en **2D cenital (*top-down*)** inspirado en el humor físico de *I Am Bread*.
- **Objetivo principal:** Recorrer distintas habitaciones/tiendas de un centro comercial saliendo desde un **probador**, sorteando obstáculos y NPCs, interactuando con puertas y elementos de la tienda hasta colocarse en el **maniquí objetivo** en las mejores condiciones posibles.
- **Sistema de puntuación:** Cuanto más limpio e intacto llegue el vestido al objetivo, mayor será la puntuación obtenida.

---

## 3. Mecánicas Confirmadas

### 3.1. Movimiento del Vestido (Doble Eje de Pivote)
Ya cuenta con un primer prototipo en [movimiento_vestido.gd](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/movimiento_vestido.gd):
- Avance y retroceso lineal a lo largo del eje local del vestido (`ui_left` / `ui_right`).
- **Dos puntos de pivote (`Marker2D`):** `$PuntoArriba` (`ui_up`) y `$PuntoAbajo` (`ui_down`).
- Al mantener pulsado uno de los dos pivotes junto con la dirección horizontal, el vestido **rota sobre ese pivote**, permitiendo girar en pasillos estrechos y rodear estanterías.

### 3.2. Suciedad, Limpieza y Obstáculos
- **Barra de suciedad / vida:** El vestido se ensucia o daña al tocar obstáculos del suelo (como un **charco de barro**).
- **Elementos interactivos de limpieza:** Objetos en el mapa (como un **cepillo** o una **lavadora**) con los que el vestido puede interactuar para recuperar limpieza/vida.
- **Cinemática de lavadora:** Pequeña secuencia visual/animada cuando el vestido entra en la lavadora para limpiarse (prevista como toque cómico y distintivo).

### 3.3. Puertas, Habitaciones y Cámara 2D Cenital
- **Cámara 2D cenital (*top-down*).**
- **Transición por habitaciones:** Al interactuar y cruzar una **puerta**, la cámara se desplaza al inicio de la siguiente habitación/zona (transición suave con `Tween` o cambio de sala).

### 3.4. Inteligencia Artificial (NPCs por Nivel)
A partir de los niveles posteriores al tutorial, cada nivel puede introducir un NPC con patrulla (punto A → punto B), campo de visión y comportamiento de persecución/ataque temático:
1. **Nivel con Segurata:** Equipado con un **táser**.
2. **Nivel con Abuela:** Equipada con una **aspiradora**.
3. **Nivel con NPC con Tijeras:** Al detectar el vestido, **se acerca hasta él y lo corta por la mitad** (en lugar de disparar a distancia como en un juego convencional).

### 3.5. Interfaz y Audio
- **HUD previsto:** Barra de suciedad del vestido + indicador de alerta del NPC (cuando haya NPCs en el nivel).
- **Música y efectos de sonido:** Se definirán más adelante una vez el primer nivel sea jugable.

---

## 4. Foco Inmediato: Prototipo del Nivel 1

Antes de añadir NPCs, música o múltiples tiendas, el primer objetivo es construir y validar un **Nivel 1 completo y jugable**:
- **Inicio:** Salir desde un **probador**.
- **Entorno:** **Estanterías** que delimitan el recorrido y ponen a prueba la rotación con doble eje.
- **Obstáculo:** **1 obstáculo** de suciedad (p. ej., charco de barro) conectado a la barra de suciedad.
- **Sin NPC:** Permite al jugador aprender los controles con calma.
- **Final del nivel:** **Interactuar con la puerta** al final de la sala (desplazando la cámara o pasando a la siguiente sala/fin del nivel).

---

## 5. Documentación Modular del Proyecto

Para trabajar cada área por separado, la documentación inicial se ha dividido en:
1. [01_Ruta_y_Estructura_Godot.md](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/docs/01_Ruta_y_Estructura_Godot.md) — Estructura de carpetas en Godot, arquitectura de escenas y ruta paso a paso para el Nivel 1.
2. [02_Vestido_Movimiento_y_Animaciones.md](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/docs/02_Vestido_Movimiento_y_Animaciones.md) — Análisis de `movimiento_vestido.gd`, nodos del jugador, colisiones al rotar, sprites y animaciones.
3. [03_Diseno_Nivel_1.md](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/docs/03_Diseno_Nivel_1.md) — Diseño espacial del Nivel 1 (probador, estanterías, 1 obstáculo, puerta) y transición de cámara.
4. [04_Elementos_Jugables_e_Interfaz.md](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/docs/04_Elementos_Jugables_e_Interfaz.md) — Especificación de puerta, charco, limpieza/lavadora, HUD (suciedad + alerta NPC) y diseño futuro de los 3 NPCs.
