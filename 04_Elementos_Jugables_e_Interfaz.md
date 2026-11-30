# 04 — Elementos Jugables, Interfaz y Plan de NPCs

Especificación de los componentes interactivos reutilizables en Godot y de la interfaz de usuario, separando lo que entra en el **Nivel 1** de lo que se incorporará en niveles posteriores.

---

## 1. Elementos Jugables

### A. Obstáculo de Suciedad (`obstaculo_barro.tscn`) — *Nivel 1*
- **Nodo base:** `Area2D` + `Sprite2D` + `CollisionShape2D` + `Timer` (cooldown de daño).
- **Funcionamiento:**
  - Al entrar el vestido (`body_entered`), llama a `body.ensuciar(cantidad)` (p. ej., `+25` de suciedad).
  - Mientras el vestido permanezca encima, aplica suciedad periódicamente (p. ej., cada `0.8s`) o una única vez por contacto, para que sea justo y legible.

### B. Puerta Interactuable (`puerta.tscn`) — *Nivel 1*
- **Nodo base:** `Node2D` (o `StaticBody2D` para la hoja cerrada) + `Area2D` (zona de interacción) + `Label`/`Sprite2D` (indicador `"E"`).
- **Funcionamiento:**
  - Cuando el vestido entra en la zona, muestra el icono/texto de interacción.
  - Al pulsar la acción `"interactuar"` (`E` o `Espacio`):
    1. Desactiva la colisión de la puerta cerrada y reproduce animación de apertura.
    2. Emite una señal `puerta_abierta(destino)` que avisa a la cámara para desplazarse a la siguiente habitación (o al gestor de nivel para completarlo).

### C. Estación de Limpieza (`estacion_limpieza.tscn`) — *Nivel 1 (opcional) / Nivel 2+*
- **Variantes pensadas:**
  - **Cepillo:** Limpieza rápida en el sitio (recupera un porcentaje parcial de limpieza al interactuar).
  - **Lavadora:** Limpieza completa (deja la suciedad al `0%`) acompañada de una **cinemática de lavadora**:
    - El vestido entra en el tambor, se bloquea brevemente el control (1.5–2.5s), se reproduce una animación cómica del vestido dando vueltas con espuma/burbujas y sale reluciente.

### D. Maniquí Objetivo (`maniqui.tscn`) — *Meta de tienda*
- Punto final de la tienda donde el vestido se coloca para cerrar el nivel y calcular la **puntuación final según el porcentaje de limpieza**.

---

## 2. Interfaz de Usuario (HUD — `hud.tscn`)

```text
+-------------------------------------------------------------------+
|  [Icono Vestido]  SUCIEDAD: [███░░░░░░░] 30%                      |
|                                               [!] ALERTA NPC      |
|                                              (solo niveles con IA)|
|                                                                   |
|                                                                   |
|                                                                   |
|                                       (Aviso contextual: [E] Abrir)|
+-------------------------------------------------------------------+
```

- **Barra de suciedad (`ProgressBar` / `TextureProgressBar`):** Visible desde el Nivel 1. Cambia de color según el nivel de suciedad (verde/blanco → amarillo → marrón/rojo).
- **Indicador de alerta NPC:** Oculto en el Nivel 1; en niveles con IA muestra el estado del enemigo (sin alerta / sospecha `?` / detectado `!`).
- **Música y SFX:** Reservados para una fase posterior (cuando la jugabilidad base esté cerrada).

---

## 3. Catálogo de NPCs para Niveles Posteriores (Requisito de IA)

Todos compartirán una base común de IA en Godot (patrulla de punto A a punto B + cono de visión `Area2D`/`RayCast2D` + persecución con `NavigationAgent2D`), diferenciándose en su ataque/peligro:

| Nivel previsto | NPC | Herramienta / Mecánica al acercarse | Efecto sobre el vestido |
| :--- | :--- | :--- | :--- |
| **Nivel 2** | **Segurata** | **Táser** | Alcanza/electrocuta al vestido (paraliza, quema/ensucia gravemente o derrota). |
| **Nivel 3** | **Abuela** | **Aspiradora** | Atrae/succiona al vestido hacia ella, dificultando el movimiento con los pivotes. |
| **Nivel 4** | **NPC con Tijeras** | **Tijeras** | Se acerca persiguiendo al vestido y lo **corta por la mitad** (derrota instantánea muy visual). |
