# 01 — Ruta de Partida y Estructura del Proyecto en Godot 4

Este documento define la organización recomendada dentro de Godot 4 (2D cenital) y el orden paso a paso para sacar adelante el **Nivel 1 jugable** sin atascarse.

---

## 1. Estructura de Carpetas Recomendada en Godot (`res://`)

```text
res://
├── assets/
│   ├── sprites/
│   │   ├── vestido/          # Sprites y animaciones del Shift Dress (limpio, manchado, muy sucio)
│   │   ├── entorno/          # Suelo tienda, probador, estanterías, puerta, charco
│   │   ├── interactuables/   # Cepillo, lavadora, maniquí
│   │   └── ui/               # Iconos barra de suciedad, icono alerta NPC, botón interactuar
│   └── audio/                # (Fase posterior: música y SFX)
├── scenes/
│   ├── player/
│   │   └── vestido.tscn      # Escena del jugador (CharacterBody2D + pivotes + sprite)
│   ├── interactables/
│   │   ├── obstaculo_barro.tscn
│   │   ├── puerta.tscn
│   │   └── estacion_limpieza.tscn  # (Cepillo / Lavadora)
│   ├── levels/
│   │   └── nivel_01.tscn     # Primer nivel completo (probador -> estanterías -> barro -> puerta)
│   └── ui/
│       └── hud.tscn          # Barra de suciedad + (futuro) indicador de alerta NPC
├── scripts/
│   ├── player/
│   │   └── movimiento_vestido.gd
│   ├── interactables/
│   │   ├── obstaculo_barro.gd
│   │   ├── puerta.gd
│   │   └── estacion_limpieza.gd
│   ├── camera/
│   │   └── camara_habitaciones.gd
│   └── ui/
│       └── hud.gd
└── project.godot
```

---

## 2. Ruta de Trabajo Paso a Paso (Hito: Nivel 1 Jugable)

### Fase A — Base del Jugador (Día 1–2)
1. Crear la escena `vestido.tscn` con `movimiento_vestido.gd`.
2. Configurar los `Marker2D` (`PuntoArriba` y `PuntoAbajo`), `CollisionShape2D` y un sprite provisional (*placeholder* o primer arte del vestido).
3. Probar el movimiento en una sala vacía y **ajustar las colisiones al rotar** para que el vestido no atraviese paredes ni estanterías.

### Fase B — Montaje Espacial del Nivel 1 (Día 3–4)
4. Crear `nivel_01.tscn` con paredes de la tienda y un `TileMapLayer` (o sprites con `StaticBody2D`) para el **probador** y las **estanterías**.
5. Ajustar el **ancho de pasillos** según el tamaño real del vestido rotando (muy importante probarlo jugando).
6. Añadir la cámara 2D cenital (`Camera2D`) encuadrando la primera habitación.

### Fase C — Elementos Jugables del Nivel 1 (Día 5–6)
7. Crear `obstaculo_barro.tscn` (`Area2D`) que al detectar al vestido aumente la suciedad / reduzca la limpieza.
8. Crear `hud.tscn` (`CanvasLayer`) con la **barra de suciedad** conectada por señal al vestido.
9. Crear `puerta.tscn` (`Area2D` + indicador visual "Pulsa E") al final del recorrido.
10. Conectar la puerta para abrirse y desplazar la cámara a la siguiente sala (o mostrar pantalla de nivel completado en esta primera prueba).

### Fase D — Arte, Animaciones y Pulido del Nivel 1 (Día 7+)
11. Sustituir *placeholders* por el sprite final del vestido y sus estados de suciedad.
12. Añadir animaciones básicas (movimiento, rotación en pivotes, mancha, apertura de puerta).
13. (Opcional en Nivel 1 o inicio de Nivel 2) Probar el elemento interactivo de limpieza (cepillo / lavadora).

---

## 3. Arquitectura de Cámara por Habitaciones

Para la idea de **desplazar la cámara al inicio de cada nueva habitación al superar una puerta**:

```mermaid
flowchart LR
    A["Habitación 1\n(Probador + Estanterías + Charco)"] -->|"Vestido interactúa\ncon Puerta"| B["Puerta emite señal\npuerta_cruzada(nueva_pos_camara)"]
    B --> C["Camera2D ejecuta Tween\n(0.5s - 0.8s, EASE_IN_OUT)"]
    C --> D["Habitación 2\n(Nueva zona / Siguiente reto)"]
```

- Cada habitación tiene un `Marker2D` en su centro (p. ej., `CentroHabitacion1`, `CentroHabitacion2`).
- Al cruzar una puerta, la `Camera2D` se desplaza suavemente con un `create_tween()` hacia el `global_position` del centro de la nueva habitación.
- Ventaja: permite diseñar una tienda entera en una sola escena dividida en salas, o separar cada tienda del centro comercial en su propia escena `.tscn`.
