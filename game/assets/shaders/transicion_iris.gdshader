shader_type canvas_item;

uniform vec2 centro_uv = vec2(0.5, 0.5);
uniform float radio : hint_range(0.0, 1.6) = 1.5;
uniform float suavidad : hint_range(0.005, 0.15) = 0.032;
uniform float aspecto = 1.7778;
uniform vec4 color_fondo : source_color = vec4(0.025, 0.015, 0.04, 1.0);
uniform vec4 color_aro : source_color = vec4(0.95, 0.78, 0.42, 0.92);

void fragment() {
	vec2 d = UV - centro_uv;
	d.x *= aspecto;
	float dist = length(d);

	// Máscara oscura exterior del iris circular
	float mascara = smoothstep(radio - suavidad, radio + suavidad, dist);

	// Sutil filigrana dorada justo en el borde del foco circular mientras se abre o cierra
	float delta_r = (dist - radio) / max(suavidad * 0.72, 0.004);
	float borde = exp(-(delta_r * delta_r));
	float mostrar_aro = smoothstep(0.015, 0.06, radio) * (1.0 - smoothstep(1.25, 1.48, radio));

	vec3 col = mix(color_fondo.rgb, color_aro.rgb, borde * mostrar_aro * 0.85);
	float alpha = clamp(max(mascara, borde * mostrar_aro * color_aro.a), 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
