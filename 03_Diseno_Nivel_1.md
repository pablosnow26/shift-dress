# 03 — Diseño del Nivel 1 (Prototipo / Tutorial)

El objetivo del Nivel 1 es validar que **el movimiento del vestido es divertido**, que las colisiones con estanterías funcionan bien, que el obstáculo ensucia el vestido correctamente y que la interacción con la puerta cierra el bucle del nivel. **En este nivel no hay NPCs.**

---

## 1. Elementos del Nivel 1

1. **Probador (Zona de inicio / Spawn):**
   - Ubicado en el extremo izquierdo (o inferior izquierdo) de la habitación.
   - Cortina o marco abierto por donde sale el vestido hacia la tienda.
2. **Estanterías (Obstáculos sólidos / `StaticBody2D`):**
   - Forman un recorrido sencillo en forma de "S" o pasillo con 2–3 giros suaves.
   - Obligan al jugador a usar tanto el avance recto como los **dos pivotes** (`PuntoArriba` y `PuntoAbajo`) para girar sin chocar.
   - **Regla de oro de escala:** Dejar un ancho de pasillo de al menos **1.6x a 2x el largo del vestido** para que rotar sea cómodo en el primer nivel.
3. **1 Obstáculo de Suciedad (Charco de barro / derrame):**
   - Colocado estratégicamente en un pasillo o curva para que el jugador tenga que **rotar bien** si quiere esquivarlo.
   - Si lo pisa, mancha el vestido y sube la barra de suciedad (con un pequeño *cooldown* para que no la llene al 100% en un solo frame).
4. **Puerta Interactuable (Final de la habitación):**
   - Situada al extremo opuesto del probador.
   - Cuando el vestido se acerca a su zona (`Area2D`), aparece un aviso visual (ej. `"Pulsa E"`).
   - Al interactuar, la puerta se abre y la **cámara se desplaza** a la siguiente sala (o finaliza la demo del Nivel 1 mostrando la puntuación según la limpieza).

---

## 2. Esquema de Planta (Vista Cenital 2D)

```text
+-------------------------------------------------------------------+
|  [PROBADOR]             |                  |                      |
|   (Inicio)              |   ESTANTERÍA 1   |                      |
|    [Vestido] --->       |                  |      +----------+    |
|                         +------------------+      |  CHARCO  |    |
|                                                   | (Barro)  |    |
|   +------------------+                            +----------+    |
|   |   ESTANTERÍA 2   |                                            |
|   |                  |         +------------------+               |
|   +------------------+         |   ESTANTERÍA 3   |         [PUERTA]
|                                |                  |          (Fin /
|                                |                  |        Interactuar)
+-------------------------------------------------------------------+
```

> **Boceto visual:** Ver [boceto_nivel_1.jpg](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/docs/boceto_nivel_1.jpg) para una referencia ilustrada de esta estructura en vista cenital 2D.

---

## 3. Flujo de Prueba del Nivel 1 (Criterios de "Hecho")

Consideraremos el Nivel 1 listo para pasar al siguiente hito cuando se cumpla todo esto:
- [ ] El vestido aparece dentro del probador y puede salir sin atascarse.
- [ ] El vestido puede avanzar y girar sobre `PuntoArriba` y `PuntoAbajo` sin atravesar las estanterías.
- [ ] Al tocar el charco de barro, sube la barra de suciedad en el HUD y el vestido da feedback visual.
- [ ] Si el jugador rodea el charco con cuidado, llega a la puerta con 0% de suciedad.
- [ ] Al acercarse a la puerta y pulsar la tecla de interacción (`E` / `Espacio`), la puerta se abre y dispara la transición de cámara o fin de nivel.
