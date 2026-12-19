# SHIFT Dress — Game Jam "SHIFT" (UPM)

Videojuego indie 2D cenital (*top-down*) desarrollado en **Godot 4.7** para Windows PC basado en el tema **"SHIFT"** (*Shift Dress*). Controlas a un vestido que se desplaza pivotando en zig-zag sobre sus extremos y debe llegar intacto a cada maniquí sorteando obstáculos, enemigos con IA y acertijos desde una boutique de centro comercial hasta las cavernas subterráneas de tintes minerales.

---

## Recorrido Actual del Juego (4 Niveles + Cinemática)

1. **Nivel 1 — La Boutique Tutorial (`nivel_1.tscn`):** Escape del probador, charcos de barro, carrito de limpieza, *Easter Egg* del espejo dorado y puerta francesa desbloqueable.
2. **Nivel 2 — El Taller de la Modista (`nivel_2.tscn`):** Generación procedural coherente (maniquí, limpieza, puerta, jabones y charcos) y **IA Modista con Tijeras** (patrulla A↔B, cono de visión, persecución y secuencia cómica de 3 tijeretazos con musiquilla propia).
3. **Cinemática de Transición (`cinematica_ascensor_mina.tscn`):** Descenso en montacargas minero 16-bit de 80 metros desde la trastienda del taller hasta las Cavernas de Tintes.
4. **Nivel 3 — Galería de los Pinchos (`nivel_3.tscn`):** Bioma subterráneo procedural con pinchos/cristales amatista, charcos de lava burbujeante, barreño de lavado, frascos de agua mineral, portón minero y **IA Segurata con Linterna y Táser Eléctrico** (patrulla en circuito de 4 esquinas con barrido de linterna y ataque eléctrico telegrafiado).
5. **Nivel 4 — Santuario del Gólem Guardián (`nivel_4.tscn`):** Acertijo de los **4 Cristales Elementales** mediante 3 pergaminos con pistas, **Cofre de Invisibilidad (10s)**, daño visual por cortes en el vestido (`jugador/cortes/`) y **IA Gólem de Cristal Púrpura**.

---

## Estructura del Repositorio

```text
shift-dress/
├── README.md
├── LICENSE
├── .gitignore
├── docs/
│   ├── GDD_Inicial.md
│   ├── Evaluacion_y_Hoja_de_Ruta.md
│   ├── CHANGELOG_Nivel1.md
│   └── SHIFT GameJam.pdf
└── game/                                # Abrir game/project.godot en Godot 4.7
    ├── project.godot
    ├── assets/
    │   ├── audio/sfx/                   # 20 efectos de sonido (.wav) libres de derechos
    │   ├── shaders/                     # Contorno luminoso y destello de prenda
    │   └── textures/
    │       ├── comun/                   # Maniquí, limpieza, charco
    │       ├── jugador/                 # Vestido base, animaciones/ (4x3) y cortes/
    │       ├── cinematica_ascensor/     # Diorama vertical 16-bit y jaula de mina
    │       ├── nivel_1_boutique/
    │       ├── nivel_2_taller/          # Modista + mobiliario/ pastel
    │       ├── nivel_3_caverna/         # Suelo, paredes, pinchos, segurata y mobiliario/ (lava, barreño, portón...)
    │       └── nivel_4_santuario/       # Gólem, cristales, pergaminos, cofre y reja dorada
    ├── scenes/
    │   ├── levels/                      # nivel_1.tscn .. nivel_4.tscn
    │   ├── cinematics/                  # cinematica_ascensor_mina.tscn
    │   ├── enemies/                     # enemigo_tijeras.tscn, enemigo_taser.tscn
    │   ├── player/                      # vestido.tscn
    │   ├── interactables/               # charco, jabon, frasco_manantial, pinchos_caverna, puertas...
    │   └── ui/                          # burbuja_interaccion.tscn
    └── scripts/
        ├── audio/                       # gestor_sfx.gd
        ├── camera/                      # camara_habitaciones.gd
        ├── cinematics/                  # cinematica_ascensor_mina.gd
        ├── enemies/                     # enemigo_tijeras.gd, enemigo_taser.gd, enemigo_guardian.gd
        ├── interactables/               # charco, lava, pinchos, jabon, manantial, cofre, pista, puzzle_cristales...
        ├── levels/                      # nivel_1..3.gd, estado_partida.gd, generador_procedural*.gd
        ├── player/                      # vestido.gd, indicador_pivote.gd
        └── ui/                          # hud.gd, burbuja_interaccion.gd, pergamino_ui.gd
```

---

## Cómo Abrir y Ejecutar (Godot 4.7)

1. Clona o actualiza el repositorio (`git pull`).
2. Abre **Godot 4.7** → **Importar** → selecciona `shift-dress/game/project.godot`.
3. Pulsa **F5** para empezar desde el Nivel 1 (o **F6** dentro de cualquier escena individual para probarla directamente).

### Controles
- **Arriba (`W` / `↑`) + Izquierda/Derecha (`A`/`D` o `←`/`→`):** Girar sobre el pivote superior.
- **Abajo (`S` / `↓`) + Izquierda/Derecha (`A`/`D` o `←`/`→`):** Girar sobre el pivote inferior (desplazamiento en zig-zag).
- **`E`:** Interactuar (limpieza, barreño, maniquí, puertas, espejos, pergaminos, cristales y cofre).
- **`R`:** Reiniciar el nivel actual.
- **`F2` *(modo desarrollo)*:** Alternar entre movimiento Zig-Zag puro y movimiento libre clásico para pruebas rápidas.
