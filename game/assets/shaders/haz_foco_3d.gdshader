shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Haz volumétrico suave de foco teatral 3D:
// Se difumina por ángulo Fresnel en los bordes y por altura (arriba y abajo)
// para evitar bordes geométricos duros y crear auténtica atmósfera de Gran Gala.

uniform vec3 color_haz : source_color = vec3(1.0, 0.88, 0.58);
uniform float intensidad : hint_range(0.0, 0.6) = 0.16;
uniform float velocidad_polvo : hint_range(0.0, 3.0) = 0.45;

void fragment() {
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float borde_suave = pow(ndv, 2.3);

	// UV.y = 0 en el foco superior, 1 en la base del cono sobre el escenario
	float fade_arriba = smoothstep(0.0, 0.24, UV.y);
	float fade_abajo = 1.0 - smoothstep(0.60, 1.0, UV.y);

	// Sutil variación atmosférica de polvo flotando dentro del haz
	float bruma = 0.88 + 0.12 * sin(UV.y * 14.0 - TIME * velocidad_polvo + UV.x * 12.56);

	float alpha_final = borde_suave * fade_arriba * fade_abajo * intensidad * bruma;
	ALBEDO = color_haz;
	ALPHA = clamp(alpha_final, 0.0, 0.42);
}
