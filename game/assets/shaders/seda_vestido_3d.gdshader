shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Shader de Seda y Bordado de Alta Costura HD para el Shift Dress 3D:
// - Vertex COLOR.r = peso de movimiento de tela (0 en cintura/corpiño -> 1 en bajo/mangas/cintas)
// - Vertex COLOR.g = oclusión escultórica de pliegues (0.42 en fondo -> 1.0 en cresta)
// - Vertex COLOR.b = máscara de ribete dorado de costura (escote, mangas, cinturón, bordes)
// - Vertex COLOR.a = máscara de franja bordada en el dobladillo de la falda (filigrana HD por UV)

uniform vec3 color_base : source_color = vec3(0.68, 0.31, 0.54);
uniform vec3 color_sombra : source_color = vec3(0.24, 0.07, 0.21);
uniform vec3 color_brillo_seda : source_color = vec3(0.90, 0.62, 0.80);
uniform vec3 color_oro : source_color = vec3(0.94, 0.76, 0.34);
uniform float rugosidad_seda : hint_range(0.12, 0.85) = 0.40;
uniform float amplitud_ondeo : hint_range(0.0, 0.08) = 0.022;
uniform float velocidad_ondeo : hint_range(0.0, 6.0) = 1.85;
uniform float intensidad_purpura_eterna : hint_range(0.0, 1.0) = 0.0;
uniform float brillo_emision_borde : hint_range(0.0, 0.6) = 0.04;
uniform float escala_trama_u : hint_range(20.0, 420.0) = 180.0;
uniform float escala_trama_v : hint_range(20.0, 420.0) = 210.0;

varying vec4 v_datos;
varying vec3 v_pos_local;

void vertex() {
	v_datos = COLOR;
	v_pos_local = VERTEX;

	// Ondeo orgánico sedoso en falda, enagua, volantes y cintas del lazo al girar el pedestal
	float peso_tela = COLOR.r;
	if (peso_tela > 0.001) {
		float ang = atan(VERTEX.z, VERTEX.x);
		float t = TIME * velocidad_ondeo;
		float ola1 = sin(ang * 5.0 + t * 1.35 - VERTEX.y * 4.4);
		float ola2 = cos(ang * 10.0 - t * 1.05 + VERTEX.y * 6.2);
		float desp = (ola1 * 0.66 + ola2 * 0.34) * amplitud_ondeo * peso_tela * peso_tela;
		vec3 dir_rad = normalize(vec3(VERTEX.x, 0.0, VERTEX.z) + vec3(0.0001, 0.0, 0.0001));
		VERTEX += dir_rad * desp;
		VERTEX.y += sin(ang * 6.0 + t * 1.55) * amplitud_ondeo * 0.32 * peso_tela;
	}
}

void fragment() {
	float ao_pliegue = clamp(v_datos.g, 0.32, 1.0);
	float mascara_ribete = clamp(v_datos.b, 0.0, 1.0);
	float mascara_bajo = clamp(v_datos.a, 0.0, 1.0);

	// Micro-trama diagonal de sarga de seda de Alta Costura (nítida a cualquier distancia)
	float fase_u = UV.x * escala_trama_u * 6.2831853;
	float fase_v = UV.y * escala_trama_v * 6.2831853;
	float hilo_diag_a = sin(fase_u + fase_v * 0.65);
	float hilo_diag_b = cos(fase_u * 0.5 - fase_v * 1.15);
	float micro_seda = (hilo_diag_a * 0.55 + hilo_diag_b * 0.45);

	// Perturbación analítica suave de la normal en espacio tangente para reflejos sedosos reales
	vec3 n_pert = normalize(
		NORMAL
		+ TANGENT * (hilo_diag_a * 0.022)
		+ BINORMAL * (hilo_diag_b * 0.018)
	);
	NORMAL = n_pert;

	// Fresnel sedoso sobre la normal perturbada
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = pow(max(0.0, 1.0 - ndv), 2.45);

	// Bordado de filigrana dorada y encaje geométrico en la cenefa del dobladillo (resolución infinita)
	float filigrana = 0.0;
	if (mascara_bajo > 0.01) {
		float rep_u = fract(UV.x * 30.0) - 0.5;
		float franja_v = clamp(UV.y / 0.075, 0.0, 1.0);
		// Doble pespunte dorado superior e inferior de la cenefa
		float linea_inf = 1.0 - smoothstep(0.0, 0.055, abs(franja_v - 0.14));
		float linea_sup = 1.0 - smoothstep(0.0, 0.050, abs(franja_v - 0.82));
		// Rombos entrelazados de alta costura entre las dos líneas
		float dist_rombo = abs(rep_u) * 1.55 + abs(franja_v - 0.48) * 1.45;
		float rombo_borde = 1.0 - smoothstep(0.0, 0.065, abs(dist_rombo - 0.42));
		// Pequeñas perlas doradas en el centro de cada rombo
		float d_perla = length(vec2(rep_u * 1.8, (franja_v - 0.48) * 2.1));
		float perla = 1.0 - smoothstep(0.11, 0.21, d_perla);
		float patron = clamp(max(max(linea_inf, linea_sup * 0.85), max(rombo_borde * 0.92, perla)), 0.0, 1.0);
		filigrana = patron * smoothstep(0.0, 0.25, mascara_bajo);
	}

	float mascara_oro_total = clamp(max(mascara_ribete, filigrana), 0.0, 1.0);

	// Color base rico y saturado (sin quemar a blanco bajo focos ACES)
	vec3 col_tela = mix(color_sombra, color_base, pow(ao_pliegue, 0.95));
	col_tela = mix(col_tela, color_brillo_seda, fresnel * 0.28 + max(0.0, micro_seda) * 0.045 * ao_pliegue);

	// Brillo iridiscente "Púrpura Eterna" (espectro amatista-zafiro-oro en ángulos rasantes)
	if (intensidad_purpura_eterna > 0.005) {
		float fase_iri = sin(v_pos_local.y * 6.5 + TIME * 1.35 + fresnel * 5.2 + UV.x * 12.56) * 0.5 + 0.5;
		vec3 col_iri = mix(vec3(0.62, 0.30, 0.96), vec3(0.36, 0.82, 0.96), fase_iri);
		col_iri = mix(col_iri, color_oro, fresnel * 0.48);
		col_tela = mix(col_tela, col_iri, intensidad_purpura_eterna * (0.26 + fresnel * 0.48));
	}

	vec3 albedo_final = mix(col_tela, color_oro, mascara_oro_total * 0.86);

	ALBEDO = albedo_final;
	ROUGHNESS = mix(clamp(rugosidad_seda - fresnel * 0.08 - micro_seda * 0.02, 0.22, 0.78), 0.20, mascara_oro_total);
	METALLIC = mix(0.04 + intensidad_purpura_eterna * 0.10, 0.86, mascara_oro_total);
	SPECULAR = 0.46;

	// Efecto físico de terciopelo/seda calibrado para preservar el tono lavanda sin deslumbrar
	RIM = mix(0.24, 0.14, mascara_oro_total);
	RIM_TINT = 0.72;
	CLEARCOAT = mix(0.05, 0.56, mascara_oro_total);
	CLEARCOAT_ROUGHNESS = mix(0.36, 0.16, mascara_oro_total);
	BACKLIGHT = mix(vec3(0.18, 0.07, 0.16), vec3(0.02), mascara_oro_total);

	// Emisión contenida: bordado dorado luminoso sin blanquear la seda
	vec3 emision_seda = color_brillo_seda * fresnel * brillo_emision_borde;
	vec3 emision_oro = color_oro * mascara_oro_total * 0.16;
	vec3 emision_iri = vec3(0.68, 0.36, 0.96) * fresnel * intensidad_purpura_eterna * 0.28;
	EMISSION = emision_seda + emision_oro + emision_iri;
}
