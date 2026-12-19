# Evaluación del Juego y Hoja de Ruta de Pulido — *SHIFT Dress*

> **Fecha:** 19 de diciembre de 2026 *(recta final hacia la presentación del 22 de diciembre)*  
> **Enfoque:** Consolidar y llevar a calidad sobresaliente los **4 niveles existentes + cinemáticas + música + final 3D**, en lugar de abrir más niveles nuevos.

---

## 1. Radiografía de la Versión Actual Consolidada

*SHIFT Dress* ya es una experiencia completa de **4 niveles jugables + 1 cinemática 16-bit de transición**, con progresión clara de mecánicas, dos biomas bien diferenciados y 3 enemigos IA distintos:

- **Nivel 1 (La Boutique):** Tutorial fluido del movimiento zig-zag por pivotes, barra de integridad, charcos, carrito de limpieza, *Easter Egg* del espejo dorado y puerta de salida.
- **Nivel 2 (Taller de la Modista):** Generación procedural coherente + **IA Modista con Tijeras** (patrulla A↔B, persecución con navegación y secuencia cómica de 3 tijeretazos con musiquilla propia).
- **Cinemática Zona 1 → Zona 2:** Descenso en montacargas minero de 80 metros con diorama pixel-art en 3 paneles, actuación del vestido y audio sincronizado.
- **Nivel 3 (Cavernas de Tintes):** Bioma subterráneo procedural con pinchos amatista, charcos de lava burbujeante, barreño de lavado, frascos de agua mineral, portón minero y **IA Segurata con Linterna y Táser** (patrulla en circuito con barrido de linterna y disparo eléctrico telegrafiado).
- **Nivel 4 (Santuario del Gólem):** Acertijo de los 4 Cristales Elementales mediante pergaminos, Cofre de Invisibilidad (10s), vestidos rasgados/cortados y **IA Gólem de Cristal Púrpura**.

---

## 2. Evaluación Crítica (Visión de Jugador + Criterios Game Jam)

| Área | Nota actual | Puntos Fuertes | Mayor Margen de Mejora |
| :--- | :---: | :--- | :--- |
| **Mecánicas y Game Feel** | **8.2 / 10** | El movimiento en zig-zag tipo *I Am Bread* es único y memorable; las 3 IAs tienen identidad propia; la persistencia de consumibles al morir y el checkpoint del maniquí están muy bien resueltos. | El aprendizaje inicial del zig-zag puede frustrar los primeros 10 segundos si no hay un **micro-tutorial visual de teclas** en el probador; falta diferenciar mejor la cámara en algún nivel (ej. exploración con cámara dinámica/linterna en Nivel 3 o 4) y pulir el feedback de los cristales y la invisibilidad con un indicador visual de tiempo restante. |
| **Originalidad y Creatividad** | **9.0 / 10** | La reinterpretación de `"SHIFT"` como *Shift Dress* + narrativa del montacargas hacia minas de tintes + acertijo elemental + invisibilidad es brillante y destaca muchísimo en una Game Jam. | Falta el **remate memorable**: una **pantalla de inicio con identidad**, **cinemática de lavadora**, más **Easter Eggs** (uno por nivel coleccionable) y el **final épico en 3D (360° en pasarela/pedestal)** para cerrar el pitch con un "efecto wow". |
| **Visual y Cohesión Artística** | **7.8 / 10** | La cinemática del ascensor, el taller pastel y los props de caverna tienen gran personalidad; el vestido con *shader* y `AnimatedSprite2D` se lee muy bien. | Hay **mezcla de estilos/resoluciones** entre algunos sprites (sobre todo en Nivel 4: escalas `0.06`–`0.1` en pergaminos/cofre/gólem frente a pixel-art 16-bit), y la **UI de final de nivel (`Victoria`)** todavía parece una ventana funcional sencilla en lugar de una **etiqueta de alta costura / pasarela con nota (S/A/B/C), estrellas e iconos de secretos**. |
| **Audio y Atmósfera** | **6.5 / 10** | Los 20 SFX libres de derechos (especialmente la musiquilla cómica de la modista, el ascensor y el táser) dan mucha vida. | **Falta música de fondo adaptativa por zona** y un pequeño aumento de tensión durante persecuciones. Sin BSO, los momentos tranquilos pierden ritmo y cohesión emocional. |

---

## 3. Dirección Propuesta para Música, Cámara y Final 3D

### Música por Zona (sin copyright, sintetizada / generada a medida)
1. **Menú Principal y Nivel 1 (Boutique):** *French Boutique Electro-Swing / Lo-Fi Jazz suave* (acordeón ligero, pizzicato, ritmo travieso y elegante a ~108 BPM — recuerda a *Untitled Goose Game* mezclado con tienda parisina).
2. **Nivel 2 (Taller de la Modista):** Misma paleta boutique pero con **pulso más pícaro y sigiloso** (bajo caminante + pizzicato staccato que sube de intensidad cuando la Modista entra en alerta).
3. **Nivel 3 (Cavernas de Tintes):** *Subterranean Crystal Synth / Chiptune ambiental* (arpegios cristalinos tipo celesta/marimba sobre colchón profundo y percusión suave — vibra *Celeste / Stardew Valley Mines*).
4. **Nivel 4 (Santuario del Gólem):** *Místico-Épico con coro/órgano suave y arpa cristalina*, acelerando levemente al abrir el cofre o al ser perseguido.
5. **Final 3D (Pasarela):** *Fanfarria triunfal + tema boutique orquestal/glamouroso* sincronizado con los planos de cámara del vestido 3D.

### Cámara Dinámica en uno de los Niveles (Sensación de Descubrimiento)
- **Propuesta ideal → Nivel 4 (Santuario del Gólem)** *(o modo opcional/progresivo en Nivel 3)*:
  - En los Niveles 1 y 2 la cámara cenital completa (`zoom = 0.95`) es perfecta porque te deja leer el puzle espacial y el mapa procedural.
  - En el **Nivel 4 (que NO es procedural y tiene salas separadas por `ParedesPuzzle` + 3 pergaminos + cofre escondido)**, una **cámara cercana con seguimiento suave (`zoom ~ 1.35`) + suave viñeta/niebla de exploración** encaja como anillo al dedo: vas descubriendo cada cámara del santuario, los pergaminos y al Gólem poco a poco, y al resolver el acertijo de los 4 cristales la cámara hace un **paneo dramático hacia la reja dorada** mientras se abre, y al vestir el maniquí hace un *zoom-out* revelando todo el santuario.

### Cinemática Final en 3D (¡100% Viable en Godot 4.7!)
- Godot 4.7 permite abrir directamente una escena **`Node3D`** (`cinematica_final_3d.tscn`) al completar el Nivel 4:
  - **Vestido 3D elegante sobre maniquí/pedestal de pasarela** (construido con malla 3D esculpida / curvas de revolución + lazo, volantes, textura satinada lavanda que refleja tu **integridad media final** — impecable y brillante si sacaste S/A, con parches graciosos si llegaste muy tocado).
  - **Iluminación de estudio de moda:** 3 focos `SpotLight3D` cálidos/violetas, suelo reflectante oscuro, lluvia de confeti/destellos dorados `GPUParticles3D`.
  - **Montaje multicámara de 4 planos (~10–12s):**
    1. Plano detalle rasante subiendo desde el bajo del vestido.
    2. Plano medio girando sobre el lazo y el busto con destello de luz.
    3. **Plano orbital 360° épico** rodeando la pasarela completa mientras suena la fanfarria.
    4. Plano héroe final con **Resumen Global de la Partida** (integridad media, nota final S/A/B/C, secretos encontrados `X/4` y botón *Volver al Menú*).

---

## 4. Hoja de Ruta Priorizada (Recta Final hacia el 22 de Diciembre)

### Fase 1 — Identidad, Interfaz y Fluidez (Impacto inmediato en demo)
1. **Pantalla de Título / Menú Principal** (`menu_principal.tscn`): logo *SHIFT Dress*, vestido animado en vivo, botones *Jugar*, *Selector de Nivel* (vital para enseñar cualquier nivel al instante en el pitch de 5 minutos) y *Controles*.
2. **Rediseño de la Interfaz de Final de Nivel (`Victoria`)**: estilo **etiqueta de alta costura / pasarela** con rango (**S / A / B / C**), estrellas animadas, medalla de secreto del nivel, vista previa del vestido con el estado con el que llegó y transiciones limpias.
3. **Micro-pulido de Nivel 1 y Nivel 4**: recordatorio visual de teclas en el probador, barra/contador visual de los **10s de invisibilidad** del cofre en el Nivel 4 y mejora visual de la desaparición de `PuertaPuzzle` (partículas + cámara).

### Fase 2 — Música y Atmósfera Viva
4. **Gestor de Música (`GestorMusica`) + 4 temas en bucle** (Boutique, Taller, Cavernas/Santuario, Fanfarria Final) con *crossfade* suave entre escenas y capa/modulación de tensión en persecuciones.
5. **Cámara de exploración cinematográfica en Nivel 4** (seguimiento cercano suave + paneo a la reja dorada al resolver los cristales + *zoom-out* al completar).

### Fase 3 — Momentos Memorables (Factor "Wow" de la Jam)
6. **Cinemática de la Lavadora** (breve secuencia cómica de ~2.5s al usar la estación de lavado: el vestido entra al tambor, gira dando vueltas con espuma y sale reluciente y centrifugado).
7. **Easter Eggs en todos los niveles (colección 4/4):**
   - Nivel 1: Espejo dorado *(ya implementado)*.
   - Nivel 2: Maniquí/boceto secreto o caja de música escondida en el taller.
   - Nivel 3: Geoda secreta que tiñe momentáneamente de destellos arcoíris/amatista al vestido.
   - Nivel 4: Reliquia escondida / trono del Gólem tras resolver el acertijo sin fallos.
8. **Cinemática Final 3D (`cinematica_final_3d.tscn`):** pasarela iluminada, vestido 3D con múltiples planos + 360° épico y tarjeta de resumen final.

### Fase 4 — Cierre y Entrega (21–22 de Diciembre)
9. **Playtest completo de principio a fin** (sin `F2` y con `F2`), ajuste fino de dificultad y volúmenes.
10. **Exportación Windows PC (`.exe`)**, compresión del proyecto de Godot y grabación del *teaser* para los 5 minutos de presentación.
