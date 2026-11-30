shader_type canvas_item;

// Contorno luminoso + realce de brillo/saturación + destello suave diagonal.
// Compatible tanto con Sprite2D como con AnimatedSprite2D.
uniform vec4 color_outline : source_color = vec4(1.0, 0.97, 0.85, 0.95);
uniform float grosor_outline : hint_range(0.0, 64.0) = 26.0;
uniform float velocidad_pulso : hint_range(0.0, 10.0) = 3.0;
uniform float intensidad_pulso : hint_range(0.0, 0.5) = 0.18;

// Realce sutil para que el vestido destaque sobre el suelo crema/rosado
uniform float brillo_vestido : hint_range(0.5, 1.6) = 1.14;
uniform float saturacion_vestido : hint_range(0.5, 1.8) = 1.18;

// Brillo mágico suave que recorre el vestido periódicamente
uniform float intensidad_destello : hint_range(0.0, 0.6) = 0.22;
uniform float velocidad_destello : hint_range(0.0, 4.0) = 0.55;

// Flash temporal al recibir daño de barro o al limpiarse
uniform vec4 color_flash : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float cantidad_flash : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_modulate;

void vertex() {
	// Guardamos el modulate del nodo antes de que Godot multiplique COLOR por la textura
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 paso = TEXTURE_PIXEL_SIZE * grosor_outline;

	// Muestreo en 16 direcciones para un contorno nítido alrededor de la silueta
	float max_alpha = 0.0;
	for (int i = 0; i < 16; i++) {
		float ang = float(i) * 0.39269908; // 2*PI / 16
		vec2 dir = vec2(cos(ang), sin(ang));
		max_alpha = max(max_alpha, texture(TEXTURE, UV + dir * paso).a);
		max_alpha = max(max_alpha, texture(TEXTURE, UV + dir * paso * 0.55).a);
	}

	float pulso = 1.0 - intensidad_pulso + intensidad_pulso * (0.5 + 0.5 * sin(TIME * velocidad_pulso));
	float borde = clamp(max_alpha - tex.a, 0.0, 1.0);

	// 1. Realce de brillo y saturación sobre el vestido (sin oscurecerlo)
	vec3 rgb = tex.rgb;
	float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(vec3(luma), rgb, saturacion_vestido) * brillo_vestido;

	// 2. Destello diagonal suave periódico ("brillo inicial" que atrae la mirada)
	float ciclo = fract(TIME * velocidad_destello);
	float banda = 1.0 - smoothstep(0.0, 0.16, abs((UV.x + UV.y * 0.65) - (ciclo * 2.2 - 0.3)));
	rgb += vec3(1.0, 0.97, 0.90) * banda * intensidad_destello;

	// 3. Flash temporal (daño/limpieza)
	rgb = clamp(mix(rgb, color_flash.rgb, cantidad_flash), 0.0, 1.0);

	// Componer contorno luminoso detrás del vestido respetando el modulate del nodo
	vec4 resultado_vestido = vec4(rgb, tex.a);
	vec4 resultado_outline = vec4(color_outline.rgb, color_outline.a * borde * pulso);
	vec4 final_color = mix(resultado_outline, resultado_vestido, tex.a);

	COLOR = final_color * v_modulate;
}
