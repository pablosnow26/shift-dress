# SHIFT Dress — Game Jam "SHIFT" (UPM)

Videojuego indie 2D cenital (*top-down*) con cierre en pasarela **3D 360°** desarrollado en **Godot 4.7** para Windows PC basado en el tema **"SHIFT"** (*Shift Dress*). Controlas a un vestido que se desplaza pivotando en zig-zag sobre sus extremos y debe llegar intacto a cada maniquí sorteando obstáculos, trampas, enemigos con IA y acertijos desde una boutique de centro comercial hasta las cavernas subterráneas de tintes minerales.

---

## Recorrido Actual del Juego (Portada + 4 Niveles + Cinemáticas + Final 3D)

0. **Menú Principal (`menu_principal.tscn`):** Escenario de Gran Pasarela con vestido animado en vivo, selector completo de **8 capítulos/cinemáticas**, manual de controles y **Estudio de Música** para probar y elegir variantes de banda sonora por zona.
1. **Prólogo (`cinematica_intro_boutique.tscn`) → Nivel 1 — La Boutique (`nivel_1.tscn`):** Escape del probador, charcos de barro, carrito de limpieza, *Easter Egg* del espejo dorado y puerta francesa desbloqueable.
2. **Entrada al Taller (`cinematica_boutique_taller.tscn`) → Nivel 2 — El Taller de la Modista (`nivel_2.tscn`):** Generación procedural coherente (maniquí, lavadora boutique con mini-cinemática `cinematica_lavadora.tscn`, puerta, jabones y charcos) y **IA Modista con Tijeras** (patrulla A↔B, cono de visión, NavMesh A*, persecución predictiva y secuencia cómica de 3 tijeretazos).
3. **Descenso a -80m (`cinematica_ascensor_mina.tscn`) → Nivel 3 — Galería de los Pinchos (`nivel_3.tscn`):** Bioma subterráneo procedural con pinchos/cristales amatista, charcos de lava que prenden fuego al vestido, barreño de lavado, frascos de agua mineral, *Easter Egg* de la geoda cantarina (`geoda_secreta.gd`), portón minero y **IA Segurata con Linterna y Táser Eléctrico** (patrulla en circuito con barrido de linterna y ataque eléctrico telegrafiado).
4. **Lore del Santuario (`cinematica_lore_santuario.tscn`) → Nivel 4 — Santuario del Gólem Guardián (`nivel_4.tscn`):** Iluminación dinámica con `PointLight2D`, cámara de exploración cercana con vista general `[Tab]` / `[V]`, acertijo de los **4 Cristales Elementales** mediante 3 pergaminos con pistas, **Cofre de Invisibilidad (20s)**, daño visual por cortes en el vestido (`jugador/cortes/`) y **IA Gólem de Cristal Púrpura** (reacciona a la resonancia de los cristales).
5. **Portal Gala (`cinematica_portal_gala.tscn`) → Gran Gala y Final 3D (`cinematica_final.tscn` + `cinematica_final_3d.tscn`):** Desfile 2D y escaparate 3D 360° interactivo esculpido paramétricamente (`constructor_vestido_3d.gd`) con resumen completo de campaña, rangos (`S/A/B/C`) y secretos.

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
└── game/                                      # Abrir game/project.godot en Godot 4.7
    ├── project.godot
    ├── assets/
    │   ├── audio/
    │   │   ├── music/                         # 20 pistas BGM (.wav) por zona, cinemática y persecución
    │   │   └── sfx/                           # 40 efectos de sonido (.wav)
    │   ├── shaders/                           # Contorno 2D, seda 3D, foco 3D, viñeta y transición iris
    │   └── textures/
    │       ├── comun/                         # Maniquí, limpieza, lavadora, charco
    │       ├── jugador/                       # Vestido base, animaciones/ (4x3) y cortes/
    │       ├── cinematica_ascensor/           # Diorama vertical 16-bit y jaula de mina
    │       ├── cinematica_final/, cinematica_lavadora/, cinematica_portal/, cinematica_taller/
    │       ├── nivel_1_boutique/
    │       ├── nivel_2_taller/                # Modista + mobiliario/ pastel
    │       ├── nivel_3_caverna/               # Suelo, paredes, pinchos, segurata y mobiliario/
    │       └── nivel_4_santuario/             # Gólem, cristales, pergaminos, cofre y reja dorada
    ├── scenes/
    │   ├── menus/                             # menu_principal.tscn
    │   ├── levels/                            # nivel_1.tscn .. nivel_4.tscn
    │   ├── cinematics/                        # 8 escenas cinemáticas (intro, taller, lavadora, ascensor, lore, portal, final 2D y 3D)
    │   ├── enemies/                           # enemigo_tijeras.tscn, enemigo_taser.tscn
    │   ├── player/                            # vestido.tscn
    │   ├── props/                             # mesa_sastreria.tscn
    │   ├── interactables/                     # charco, jabon, frasco_manantial, pinchos_caverna, puertas...
    │   └── ui/                                # burbuja_interaccion.tscn
    └── scripts/
        ├── ai/                                # visor_navmesh_ia.gd
        ├── audio/                             # gestor_musica.gd, gestor_sfx.gd
        ├── camera/                            # camara_habitaciones.gd
        ├── cinematics/                        # Scripts de las 8 cinemáticas + constructor_vestido_3d.gd
        ├── effects/                           # pulido_visual_escena.gd
        ├── enemies/                           # enemigo_tijeras.gd, enemigo_taser.gd, enemigo_guardian.gd, tijeras_visual.gd
        ├── interactables/                     # charco, lava, pinchos, jabon, manantial, cofre, pista, puzzle_cristales, geoda_secreta...
        ├── levels/                            # nivel_1..4.gd, estado_partida.gd, generador_procedural*.gd
        ├── menus/                             # menu_principal.gd
        ├── player/                            # vestido.gd, indicador_pivote.gd
        └── ui/                                # hud.gd, burbuja_interaccion.gd, pergamino_ui.gd, icono_vectorial.gd
```

---

## Cómo Abrir y Ejecutar (Godot 4.7)

1. Clona o actualiza el repositorio (`git pull`).
2. Abre **Godot 4.7** → **Importar** → selecciona `shift-dress/game/project.godot`.
3. Pulsa **F5** para arrancar desde el **Menú Principal** (`res://scenes/menus/menu_principal.tscn`) o **F6** dentro de cualquier escena individual para probarla directamente.

### Controles
- **Arriba (`W` / `↑`) + Izquierda/Derecha (`A`/`D` o `←`/`→`):** Girar sobre el pivote superior.
- **Abajo (`S` / `↓`) + Izquierda/Derecha (`A`/`D` o `←`/`→`):** Girar sobre el pivote inferior (desplazamiento en zig-zag).
- **`E`:** Interactuar (limpieza, barreño, maniquí, puertas, espejos, geoda, pergaminos, cristales y cofre).
- **`Tab` / `V` *(Nivel 4)*:** Ver el mapa completo del Santuario (pausa el movimiento mientras observas).
- **`Esc`:** Menú de pausa.
- **`M`:** Silenciar/activar música de fondo.
- **`R`:** Reiniciar el nivel actual.
- **`F2` *(modo desarrollo)*:** Alternar entre movimiento Zig-Zag puro y movimiento libre clásico.
- **`F3` *(modo desarrollo)*:** Activar visor en vivo de Navigation Mesh, rutas A* y estados de IA.
