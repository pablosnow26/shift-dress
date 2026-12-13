# SHIFT Dress — Prototipo Nivel 1 (Game Jam "SHIFT" · UPM)

Videojuego 2D cenital (*top-down*) desarrollado en **Godot 4.7** para Windows PC basado en el tema **"SHIFT"** (*Shift Dress*). Controlas a un vestido que sale del probador de una boutique y debe llegar hasta el maniquí en las mejores condiciones posibles para desbloquear la salida de la tienda.

---

## Estructura del Repositorio

```text
shift-dress/
├── README.md                  # Guía de instalación, controles y estructura
├── LICENSE
├── .gitignore                 # Ignora cachés (.godot/) y compilaciones (.exe)
├── docs/                      # Documentación, bases de la Game Jam y progreso
│   ├── GDD_Inicial.md         # Documento de diseño (GDD)
│   ├── CHANGELOG_Nivel1.md    # Resumen de mejoras y Quality of Life del Nivel 1
│   ├── SHIFT GameJam.pdf      # Enunciado oficial y criterios de evaluación
│   ├── boceto_nivel_1.jpg     # Boceto inicial del Nivel 1
│   ├── referencia_spritesheet_vestido.jpg
│   └── 01..04_*.md            # Guías modulares de diseño
└── game/                      # Proyecto de Godot 4.7 (abrir game/project.godot)
    ├── project.godot
    ├── assets/
    │   ├── textures/          # Sprites y texturas de la boutique y del vestido
    │   ├── shaders/           # Shader de contorno luminoso y destello
    │   └── audio/             # (Próximamente: música y SFX)
    ├── scenes/
    │   ├── levels/            # nivel_1.tscn (tutorial), nivel_2.tscn (IA Modista con Tijeras)
    │   ├── enemies/           # enemigo_tijeras.tscn
    │   ├── player/vestido.tscn
    │   ├── interactables/     # charco.tscn, puerta_salida.tscn
    │   └── ui/                # burbuja_interaccion.tscn
    └── scripts/
        ├── player/            # vestido.gd, indicador_pivote.gd
        ├── enemies/           # enemigo_tijeras.gd, tijeras_visual.gd
        ├── interactables/     # charco.gd, estacion_limpieza.gd, maniqui.gd, puerta.gd, espejo_secreto.gd
        ├── camera/            # camara_habitaciones.gd
        ├── levels/            # nivel_1.gd, nivel_2.gd
        └── ui/                # hud.gd, burbuja_interaccion.gd
```

---

## Cómo Abrir y Ejecutar el Proyecto (para el equipo)

1. Clona el repositorio:
   ```bash
   git clone https://github.com/pablosnow26/shift-dress.git
   ```
2. Abre **Godot 4.7** → pulsa **Importar** → selecciona el archivo:
   `shift-dress/game/project.godot`
3. Espera unos segundos a que Godot importe automáticamente las texturas en `assets/textures/`.
4. Pulsa **F5** para ejecutar el **Nivel 1** (`res://scenes/levels/nivel_1.tscn`).

---

## Controles

- **Flecha Izquierda / Derecha:** Avanzar o retroceder el vestido en su dirección actual.
- **Flecha Arriba + Izquierda/Derecha:** Rotar sobre el **pivote superior** (`PuntoArriba`).
- **Flecha Abajo + Izquierda/Derecha:** Rotar sobre el **pivote inferior** (`PuntoAbajo`).
- **`E`:** Interactuar (carrito de limpieza, maniquí, puerta de salida y secreto del espejo).
- **`R`:** Reiniciar el nivel rápidamente en cualquier momento.

---

## Seguimiento de Progreso

Consulta [docs/CHANGELOG_Nivel1.md](docs/CHANGELOG_Nivel1.md) para ver el detalle de todas las mejoras técnicas y de *Quality of Life* implementadas en el Nivel 1.
