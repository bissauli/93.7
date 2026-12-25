shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// El mismo dibujo a dos tonos de Louise. En este modelo el color de vertice solo dice que tan escondido esta cada punto.
uniform sampler2D dibujo : source_color, hint_default_white, filter_linear_mipmap;
uniform vec3 tinta : source_color = vec3(1.0);
uniform bool plano = false;
uniform vec3 minimo : source_color = vec3(0.42, 0.44, 0.55);
uniform float palidez = 0.0; // enferma: la piel pierde el color
uniform bool sin_rubor = false;
uniform float fuerza = 1.0; // Menos de 1: se deshace en grano
uniform float sombra_sola = 0.0; // 1 = solo su silueta
uniform sampler2D papel : repeat_enable, filter_linear_mipmap, hint_default_black; // R lapiz, B grano
varying vec3 pliegue;
varying vec3 punto;
float mancha(vec3 p) { // el borde de la aguada no es recto
	return texture(papel, vec2(p.x + p.z, p.y) * 0.9).g - 0.42;
}
void vertex() {
	punto = VERTEX;
	pliegue = mix(vec3(0.72, 0.63, 0.76), vec3(1.0), smoothstep(0.30, 0.90, COLOR.r));
}
void fragment() {
	if (fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.98, 78.23))) * 43758.54) >= fuerza) { discard; }
	// Los trazos del rubor usan un cuadradito rojo aparte de la textura de la cara.
	if (sin_rubor && distance(UV, vec2(0.32, 0.376)) < 0.012) { discard; }
	vec3 piel = texture(dibujo, UV).rgb * tinta;
	float gris = dot(piel, vec3(0.3, 0.55, 0.15));
	piel = mix(piel, vec3(gris) * vec3(0.92, 0.94, 1.16), 0.45 * smoothstep(0.02, 0.25, max(piel.g, piel.b) - piel.r)); // azules y verdes, hacia la pizarra
	piel = mix(piel, vec3(gris) * vec3(1.02, 1.03, 1.08), palidez);
	piel *= 0.96 + 0.08 * texture(papel, vec2(punto.x + punto.z, punto.y) * 0.7).g;
	ALBEDO = mix(piel * pliegue, vec3(0.95, 0.74, 0.55), sombra_sola);
	EMISSION = ALBEDO * minimo * (plano ? 1.0 : 0.85);
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
void light() {
	float cae = dot(NORMAL, LIGHT) + mancha(punto) * 0.16;
	float lit = plano ? 1.0 : smoothstep(0.38, 0.48, cae);
	vec3 lila = vec3(0.70, 0.66, 0.84);
	vec3 tono = mix(lila, vec3(1.0), lit);
	vec3 piso = pow(minimo, vec3(2.2));
	DIFFUSE_LIGHT = min(DIFFUSE_LIGHT + LIGHT_COLOR * ATTENUATION / PI * tono, max(DIFFUSE_LIGHT, tono - piso));
}
