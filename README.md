# SHIFT Dress — Game Jam «SHIFT» (ETSI Sistemas Informáticos · UPM)

Videojuego indie 2D cenital (*top-down*) con cierre cinematográfico en **3D**, desarrollado en **Godot 4.7** para Windows PC para la asignatura *Desarrollo de Videojuegos e Inteligencia Artificial* (tema **"SHIFT"** → *Shift Dress*).

Controlas a un vestido de alta costura sin cuerpo que se desplaza pivotando en zig-zag sobre sus extremos superior e inferior. Tu objetivo: escapar de un probador olvidado, atravesar cuatro escenarios llenos de obstáculos, enemigos con **Inteligencia Artificial basada en Navigation Mesh (A\*)** y acertijos, y llegar lo más intacto posible a la **Gran Gala Final**.

---

## Recorrido Completo del Juego (v1.0)

1. **Portada y Prólogo Cinematográfico:** Menú principal con selector de niveles, guía visual de controles, selector de estilos de banda sonora y prólogo narrativo animado.
2. **Nivel 1 — La Boutique (`nivel_1.tscn`):** Escape del probador, tutorial orgánico, charcos de barro, puesto de limpieza, *Easter Egg* del espejo dorado y puerta francesa desbloqueable.
3. **Cinemática de Transición (`cinematica_boutique_taller.tscn`):** Introducción nocturna al taller de la Modista.
4. **Nivel 2 — El Taller de la Modista (`nivel_2.tscn`):** Generación procedural coherente (maniquí, lavadora con cinemática propia que restaura al 100%, puerta, jabones y charcos) e **IA Modista con Tijeras** (patrulla, cono de visión, persecución por *NavMesh* y recorte del vestido).
5. **Cinemática del Montacargas (`cinematica_ascensor_mina.tscn`):** Descenso vertical 16-bit de 80 metros hacia las Cavernas de Tintes.
6. **Nivel 3 — Galería de los Pinchos (`nivel_3.tscn`):** Bioma subterráneo procedural con pinchos, lava que provoca quemadura progresiva (solo extinguible en el barreño), frascos de manantial, *Easter Egg* de la geoda musical e **IA Segurata con Linterna y Táser** usando *NavigationServer2D*.
7. **Cinemática del Santuario + Nivel 4 (`nivel_4.tscn`):** Acertijo de los **4 Cristales Elementales** con pergaminos de pistas, cámara cercana atmosférica con iluminación dinámica, **Cofre de Invisibilidad (20s)**, daño visual por cortes e **IA Gólem de Cristal Púrpura** con *Navigation Mesh (A\*)*.
8. **Cinemática del Portal → Gran Gala 2D → Clímax 3D (`cinematica_final_3d.tscn`):** Viaje a través del portal de gemas hacia el teatro de la Gran Gala y exhibición final del vestido modelado en **3D** con planos cinematográficos, cámara orbital 360° interactiva y valoración global de la partida (incluye además la escena ligera `scenes/cinematics/vestido_3d_preview.tscn` para inspeccionar el vestido 3D directamente en el editor).

---

## Inteligencia Artificial y Sistemas Destacados

- **Navigation Mesh (`NavigationRegion2D` + `NavigationAgent2D` + A\*):** Los enemigos calculan rutas dinámicas óptimas rodeando mobiliario, paredes y obstáculos generados proceduralmente en tiempo real, con estados de patrulla, sospecha, persecución y ataque telegrafiado.
- **Generación Procedural Coherente:** Los niveles 2 y 3 generan semillas válidas verificando distancias mínimas, zonas despejadas y conectividad navegable antes de construir la malla de navegación.
- **Sistema de Integridad y Puntuación:** Evaluación por nivel (estrellas y rango) basada en integridad final, número de intentos y secretos descubiertos.

---

## Estructura del Repositorio

```text
shift-dress/
├── README.md
├── LICENSE
├── .gitignore
├── docs/                                # Documentación de diseño (GDD, hoja de ruta, enunciado)
└── game/                                # Proyecto de Godot 4.7 (abrir game/project.godot)
    ├── project.godot
    ├── assets/
    │   ├── audio/                       # Música y efectos de sonido (.wav)
    │   ├── shaders/                     # Contorno luminoso y destellos de tela
    │   └── textures/                    # Sprites de jugador, enemigos, niveles y cinemáticas
    ├── scenes/                          # Escenas de menú, niveles, enemigos, cinemáticas y 3D
    └── scripts/                         # Lógica de juego, IA NavMesh, generación procedural y audio
```

---

## Cómo Abrir y Ejecutar (Godot 4.7)

1. Clona o actualiza el repositorio (`git pull`).
2. Abre **Godot 4.7** → **Importar** → selecciona `shift-dress/game/project.godot`.
3. Pulsa **F5** para iniciar el juego completo desde el menú principal (o **F6** dentro de una escena concreta para probarla directamente).

### Controles
- **Arriba (`W` / `↑`) + Izquierda/Derecha (`A`/`D` o `←`/`→`):** Rotar sobre el pivote superior.
- **Abajo (`S` / `↓`) + Izquierda/Derecha (`A`/`D` o `←`/`→`):** Rotar sobre el pivote inferior (desplazamiento en zig-zag).
- **`E`:** Interactuar (limpieza, lavadora, barreño, maniquí, puertas, espejos, geoda, pergaminos, cristales y cofre).
- **`V` / `Tab` *(Nivel 4)*:** Vista panorámica temporal del santuario (bloquea el movimiento mientras observas el mapa).
- **`R`:** Reiniciar el nivel actual.
- **`F2` *(modo desarrollo)*:** Alternar entre zig-zag puro y movimiento libre clásico para pruebas rápidas.
