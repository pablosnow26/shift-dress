# SHIFT Dress — Prototipo (Game Jam "SHIFT" · UPM)

Videojuego 2D cenital (*top-down*) desarrollado en **Godot 4.7** para Windows PC basado en el tema **"SHIFT"** (*Shift Dress*). Controlas a un vestido que sale del probador de una boutique y debe llegar hasta el maniquí en las mejores condiciones posibles.

---

## Estructura del Repositorio

```text
shift-dress/
├── README.md                  # Esta guía
├── LICENSE
├── docs/                      # Documentación, bases de la Game Jam y bocetos
│   ├── GDD_Inicial.md         # Documento de diseño actualizado (v0.3)
│   ├── SHIFT GameJam.pdf      # Enunciado oficial y criterios de evaluación
│   ├── boceto_nivel_1.jpg
│   └── 01..04_*.md            # Guías modulares de arquitectura y diseño
└── game/                      # Proyecto de Godot 4.7 (abrir game/project.godot)
    ├── project.godot
    ├── assets/
    │   ├── textures/          # Sprites y texturas de la boutique y del vestido (5 estados)
    │   └── audio/             # (Próximamente: música y SFX)
    ├── scenes/
    │   ├── levels/nivel_1.tscn
    │   └── player/vestido.tscn
    └── scripts/
        ├── player/vestido.gd
        ├── interactables/     # charco.gd, estacion_limpieza.gd, maniqui.gd, puerta.gd
        ├── camera/camara_habitaciones.gd
        ├── levels/nivel_1.gd
        └── ui/hud.gd
```

---

## Cómo Probar la Versión Inicial en Godot

1. Abre **Godot 4.7** y selecciona **Importar** → elige `shift-dress/game/project.godot`.
2. Espera unos segundos a que Godot reimporte automáticamente las 23 texturas en `assets/textures/`.
3. Pulsa **F5** (la escena principal configurada es `res://scenes/levels/nivel_1.tscn`).

### Controles del Prototipo
- **Flecha Izquierda / Derecha:** Avanzar o retroceder el vestido en su dirección actual.
- **Flecha Arriba + Izquierda/Derecha:** Rotar el vestido sobre su **pivote superior** (`PuntoArriba`).
- **Flecha Abajo + Izquierda/Derecha:** Rotar el vestido sobre su **pivote inferior** (`PuntoAbajo`).
- **`E`:** Interactuar con la **estación de limpieza** (arriba a la derecha) o vestir el **maniquí** (al final de la tienda).
- **`R`:** Reiniciar el nivel rápidamente en cualquier momento.

---

## Qué se ha Organizado y Corregido en esta Versión Base

- **Proyecto único y limpio:** Se ha unificado el prototipo real con la documentación en `shift-dress/` eliminando el doble anidamiento `proyecto-videojuegos/proyecto-videojuegos/`.
- **Colisión al rotar corregida (`vestido.gd`):** `rotar_sobre_pivote()` ahora valida con `test_move()` antes de girar, evitando atravesar estanterías, percheros o paredes del probador.
- **Un solo script para todos los charcos (`charco.gd`):** Sustituye los 8 scripts duplicados (`charco_1.gd`..`charco_8.gd`) y añade un `cooldown_segundos` (0.8s) para evitar múltiples golpes seguidos al rozar un borde.
- **Limpieza y HUD mejorados (`estacion_limpieza.gd`, `hud.gd`):** Feedback visual cuando la estación de limpieza ya fue usada, sincronización del HUD por señales y reinicio rápido con `R` incluso en pantalla de victoria.
- **Base preparada para crecer:** Incluidos `puerta.gd` y `camara_habitaciones.gd` listos para puertas y transiciones entre habitaciones.
