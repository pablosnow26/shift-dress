shader_type canvas_item;

uniform vec4 color_vineta : source_color = vec4(0.08, 0.04, 0.10, 1.0);
uniform float intensidad : hint_range(0.0, 0.8) = 0.26;
uniform float radio : hint_range(0.2, 1.2) = 0.72;
uniform float suavidad : hint_range(0.1, 0.9) = 0.48;

void fragment() {
	vec2 centrado = UV - vec2(0.5);
	// Ligero ajuste 16:9 para que el halo sea elíptico y armonioso en pantalla panorámica
	centrado.x *= 1.12;
	float dist = length(centrado) * 1.4142;
	float factor = smoothstep(radio - suavidad, radio + suavidad * 0.65, dist);
	COLOR = vec4(color_vineta.rgb, clamp(factor * intensidad, 0.0, 0.75));
}
