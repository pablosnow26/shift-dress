# 02 — El Vestido: Movimiento, Sprite y Animaciones

Documento de especificación del jugador (*Shift Dress*) basado en el script actual [movimiento_vestido.gd](file:///d:/Usuario/Pablo/Universidad/2026%20-%202027/Desarrollo%20de%20Videojuegos%20e%20Inteligencia%20Artificial/Proyecto/movimiento_vestido.gd).

---

## 1. Árbol de Nodos de `vestido.tscn`

```text
Vestido (CharacterBody2D)          ← Script: movimiento_vestido.gd
├── AnimatedSprite2D               ← Sprite y animaciones del vestido
├── CollisionShape2D               ← Cápsula o rectángulo redondeado ajustado a la silueta
├── PuntoArriba (Marker2D)         ← Pivote superior (zona de hombros/tirantes)
├── PuntoAbajo (Marker2D)          ← Pivote inferior (zona del bajo del vestido)
├── IndicadorPivote (Sprite2D)     ← (Opcional) Pequeño destello/icono que muestra qué pivote está activo
└── AreaInteraccion (Area2D)       ← Detecta puertas, charcos y estaciones de limpieza
    └── CollisionShape2D
```

---

## 2. Análisis del Script Actual (`movimiento_vestido.gd`)

### Cómo funciona ahora
- **Avance/Retroceso:** `ui_left` / `ui_right` mueve el vestido a lo largo de su eje local `transform.x` a `200 px/s` usando `move_and_slide()`.
- **Pivote superior (`ui_up`):** Fija `$PuntoArriba` y gira en sentido `-1.0` a `3.5 rad/s` al combinarlo con izquierda/derecha.
- **Pivote inferior (`ui_down`):** Fija `$PuntoAbajo` y gira en sentido `+1.0` a `3.5 rad/s` al combinarlo con izquierda/derecha.
- **Seguridad:** Si se pulsan `ui_up` y `ui_down` a la vez, se bloquea el giro/avance para evitar comportamientos erráticos.

### Punto técnico importante a corregir para las estanterías
En las líneas 38–42 de `movimiento_vestido.gd`:
```gdscript
func rotar_sobre_pivote(pivote: Marker2D, angulo: float) -> void:
	var pos_pivote: Vector2 = pivote.global_position
	var offset: Vector2 = global_position - pos_pivote
	global_position = pos_pivote + offset.rotated(angulo)
	rotation += angulo
```
Al modificar `global_position` y `rotation` directamente, **el motor de físicas no frena al vestido si gira contra una estantería o pared** (podría atravesarla o quedarse atascado).

**Solución recomendada en Godot 4:**
Antes de aplicar la rotación, calcular el desplazamiento `var movimiento = nueva_pos - global_position` y comprobar con `test_move(transform, movimiento)` (o guardar `pos_anterior`/`rot_anterior` y revertir si `test_move` detecta colisión). Así el vestido chocará limpiamente contra las estanterías incluso al rotar.

---

## 3. Sistema de Suciedad en el Vestido

Conviene añadir al script del vestido (o a un nodo hijo `ComponenteEstado`):
- `var suciedad: float = 0.0` (rango `0.0` = impecable a `100.0` = totalmente manchado/destrozado).
- Señales:
  - `signal suciedad_cambiada(valor_actual: float, valor_maximo: float)` → actualiza la barra del HUD.
  - `signal vestido_destrozado()` → dispara el reinicio o pantalla de derrota si llega al 100%.
- Métodos públicos:
  - `ensuciar(cantidad: float)`
  - `limpiar(cantidad: float)`

---

## 4. Diseño del Sprite y Lista de Animaciones

Al ser cámara **2D cenital**, el vestido se verá desde arriba (plano sobre el suelo o ligeramente abombado con sombra debajo para dar volumen).

### Variantes visuales según suciedad (feedback inmediato)
1. **Estado Limpio (0% – 33% suciedad):** Color base vivo y nítido.
2. **Estado Manchado (34% – 66% suciedad):** Primeras salpicaduras de barro/polvo en la tela.
3. **Estado Muy Sucio (67% – 99% suciedad):** Tela claramente embarrada/desgastada (aviso visual de peligro).

### Animaciones mínimas para el Nivel 1
| Animación | Cuándo se reproduce | Notas de diseño |
| :--- | :--- | :--- |
| `idle` | Vestido quieto | Ligera respiración/ondulación suave de la tela (2–4 frames). |
| `mover` | Avanzando/retrocediendo sin pivote | Pequeño vaivén de los bordes del vestido al deslizarse. |
| `rotar_arriba` | Girando sobre `PuntoArriba` | El bajo del vestido se abre ligeramente por inercia. |
| `rotar_abajo` | Girando sobre `PuntoAbajo` | Los hombros/cuello acompañan el giro. |
| `manchar` | Al tocar el charco de barro | Breve destello/sacudida + cambio de estado visual. |
| `lavadora` *(futura)* | Al usar la lavadora | Giro rápido + burbujas/espuma para la cinemática. |
